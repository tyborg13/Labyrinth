#!/usr/bin/env python3
"""Audit the real demo PCK index, then run the repo smoke in a demo release."""
import argparse
from collections import Counter
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import re
import shutil
import struct
import tempfile
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
CANDIDATE = "c234028b2"
EXPORT_PATHS = ("addons", "assets", "data", "fonts", "scenes", "scripts", "shaders",
                "themes", "tools", "project.godot", "export_presets.cfg",
                "spec/peer_benchmark/staged/cel-01")
IDENTIFIER_XOR = 0xB6
PCK_RELATIVE_OFFSETS = 2
TEXTURE_IMPORT = re.compile(rb'^type="(?:CompressedTexture2D|CompressedTexture2DArray|Texture2D)"$', re.M)
CLASS_DECL = re.compile(r'^class_name\s+(\w+)', re.M)
REGISTRATION = re.compile(r'"class": &"([^"]+)"[^}]*?"path": "res://([^"]+)"', re.S)
TEXTURE_REFERENCE = re.compile(r"res://assets/[^\s\"']+\.(?:png|webp|jpg|jpeg|svg)$", re.I)


def git_bytes(revision, path):
    return subprocess.check_output(["git", "show", f"{revision}:{path}"], cwd=ROOT)


def read_index(stream):
    """Godot 4.6 raw PCK v3, with an unencrypted directory and relative offsets."""
    magic, version, _, _, _, flags, base, directory = struct.unpack("<4s5I2Q", stream.read(40))
    if magic != b"GDPC" or version != 3 or flags != PCK_RELATIVE_OFFSETS:
        raise ValueError("Expected unencrypted Godot 4.6 PCK v3 with relative file offsets")
    stream.seek(directory)
    count, = struct.unpack("<I", stream.read(4))
    index = {}
    for _ in range(count):
        size, = struct.unpack("<I", stream.read(4))
        path = stream.read(size).rstrip(b"\0").decode().removeprefix("res://")
        offset, length, _, entry_flags = struct.unpack("<QQ16sI", stream.read(36))
        if entry_flags:
            raise ValueError(f"Unsupported entry flags {entry_flags} for {path}")
        index[path] = (base + offset, length)
    return index


def read_entry(stream, index, path):
    offset, length = index[path]
    stream.seek(offset)
    return stream.read(length)


def identifiers(payload):
    """Read the identifier table of uncompressed GDScript token buffer v101."""
    magic, version, unpacked_size, count = struct.unpack_from("<4s3I", payload)
    if (magic, version, unpacked_size) != (b"GDSC", 101, 0):
        raise ValueError("Expected uncompressed GDScript token buffer v101")
    position = 28
    names = set()
    for _ in range(count):
        length, = struct.unpack_from("<I", payload, position)
        position += 4
        size = length * 4
        encoded = payload[position:position + size]
        if len(encoded) != size:
            raise ValueError("Truncated GDScript identifier table")
        names.add(bytes(value ^ IDENTIFIER_XOR for value in encoded).decode("utf-32-le"))
        position += size
    return names


def strings(value):
    if isinstance(value, str):
        yield value
    elif isinstance(value, list):
        for item in value:
            yield from strings(item)
    elif isinstance(value, dict):
        for item in value.values():
            yield from strings(item)


def audit(pack, output):
    source_paths = subprocess.check_output(
        ["git", "ls-tree", "-r", "--name-only", CANDIDATE, "scripts", "addons", "data"],
        cwd=ROOT, text=True).splitlines()
    data = {path: git_bytes(CANDIDATE, path) for path in source_paths if path.endswith(".json") and path.startswith("data/")}
    classes = {}
    for path in source_paths:
        if not path.endswith(".gd"):
            continue
        match = CLASS_DECL.search((ROOT / path).read_text(encoding="utf-8-sig"))
        if match:
            classes[match[1]] = path
    with pack.open("rb") as stream:
        index = read_index(stream)
        json_hashes = {
            "res://" + path: hashlib.sha256(content).hexdigest()
            for path, content in sorted(data.items())
        }
        absent_or_changed = [path for path, content in data.items()
                             if path not in index or read_entry(stream, index, path) != content]
        for content in data.values():
            json.loads(content)
        textures = sorted(
            "res://" + path.removesuffix(".import") for path in index
            if path.startswith("assets/") and path.endswith(".import")
            and TEXTURE_IMPORT.search(read_entry(stream, index, path))
        )
        referenced = sorted({value for content in data.values() for value in strings(json.loads(content))
                             if TEXTURE_REFERENCE.fullmatch(value)})
        raw_images = sorted(path for path in referenced if path.removeprefix("res://") in index)
        unresolved_data = sorted(set(referenced) - set(textures) - set(raw_images))
        cache = read_entry(stream, index, ".godot/global_script_class_cache.cfg").decode()
        registrations = dict(REGISTRATION.findall(cache))
        expected_scripts = [path for path in index if path.endswith(".gdc")]
        compiled_names = {path: identifiers(read_entry(stream, index, path)) for path in expected_scripts}
        users = Counter(name for names in compiled_names.values() for name in names if name in classes)
        unresolved = {
            name: {"declared": classes[name], "registered": registrations.get(name),
                   "uses": [path for path, names in compiled_names.items() if name in names]}
            for name in sorted(users)
            if registrations.get(name) != classes[name] or classes[name].removesuffix(".gd") + ".gdc" not in index
        }
        tooltip = compiled_names["scripts/board_tile_tooltip.gdc"]
        if "tile_id" not in tooltip or "Paths" not in tooltip:
            raise ValueError("Tooltip token positive control did not resolve")
        if "PathUtils" not in compiled_names["scripts/path_utils.gdc"]:
            raise ValueError("PathUtils definition positive control did not resolve")
        report = {"pack_entries": len(index), "data_json": len(data), "data_absent_or_changed": absent_or_changed,
                  "texture_imports": len(textures), "raw_data_images": len(raw_images), "data_texture_references": len(referenced),
                  "unresolved_data_references": unresolved_data, "compiled_scripts": len(expected_scripts),
                  "registered_classes": len(registrations), "known_class_identifiers_used": len(users),
                  "unresolved_class_candidates": unresolved}
    inventory = {"data": json_hashes, "textures": textures, "raw_images": raw_images}
    (output / "inventory.json").write_text(json.dumps(inventory, indent=2) + "\n")
    (output / "pack-index.json").write_text(json.dumps(report, indent=2) + "\n")
    print("QA144 PACK INDEX " + json.dumps(report), flush=True)
    return report


def smoke(output):
    smoke_path = ROOT / "tools/export_smoke.py"
    spec = importlib.util.spec_from_file_location("qa144_repo_export_smoke", smoke_path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    output = output.resolve()
    inventory = json.loads((output / "inventory.json").read_text())
    check = Path(__file__).with_name("pack_inventory.gd.in").read_text()
    check = check.replace("__QA144_DATA__", json.dumps(inventory["data"]))
    check = check.replace("__QA144_TEXTURES__", json.dumps(inventory["textures"]))
    check = check.replace("__QA144_RAW_IMAGES__", json.dumps(inventory["raw_images"]))
    module.NATIVE_EXPORTS["Steam Demo macOS"] = module.NATIVE_EXPORTS["Steam macOS"]
    module.TASK_ID = "qa-144"
    module.PACK_PROBE = module.PACK_PROBE.replace(
        '\t_collect("res://")', '\t_check_qa144_inventory()\n\t_collect("res://")', 1) + check
    with tempfile.TemporaryDirectory(prefix="smoke-source-", dir=output) as directory:
        project = Path(directory)
        with subprocess.Popen(["git", "archive", CANDIDATE, "--", *EXPORT_PATHS], cwd=ROOT, stdout=subprocess.PIPE) as archive:
            subprocess.run(["tar", "-x", "-C", str(project)], stdin=archive.stdout, check=True)
            archive.stdout.close()
            if archive.wait():
                raise RuntimeError("Could not extract candidate for export smoke")
        # The first export validated this generated cache. The smoke still
        # runs cel_look build --if-stale against the archived inputs.
        cache = ROOT / "cel_look_variants"
        if (cache / "manifest.json").is_file():
            shutil.copytree(cache, project / cache.name)
        stamp = subprocess.check_output(["git", "show", "-s", "--format=%cs", CANDIDATE], cwd=ROOT, text=True).strip()
        os.environ["LABYRINTH_BUILD_COMMIT"] = CANDIDATE
        os.environ["LABYRINTH_BUILD_DATE"] = stamp
        return module.main(["--preset", "Steam Demo macOS", "--project", str(project),
                            "--output-dir", str(output / "smoke")])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pack", type=Path, required=True)
    parser.add_argument("--output-dir", type=Path, required=True)
    parser.add_argument("--smoke", action="store_true")
    args = parser.parse_args()
    args.output_dir.mkdir(parents=True, exist_ok=True)
    report = audit(args.pack, args.output_dir)
    if args.smoke:
        return smoke(args.output_dir)
    return int(bool(report["data_absent_or_changed"] or report["unresolved_data_references"]
                    or report["unresolved_class_candidates"]))


if __name__ == "__main__":
    sys.exit(main())
