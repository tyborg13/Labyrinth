"""Check the two-parent DRR-22 file merge and its board parity receipts."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[3]
ANCESTOR = "b92fa3f94b03effef1f2348aa793c121a7095971"
VAELORYX = "2b91c032e56e8b22ae9f0760411d6a73d084b0d9"
RELEASE = "4936e0cae611d431f2a51d631c38c2431dc3e925"
RUNTIME_CONFLICTS = ("scripts/actor_presentation.gd", "scripts/combat_board_view.gd")
SHADOW = "assets/generated/unit_shadow_cache.res"
REPORT = "spec/assets/board_pixel_density/report.md"
MANIFESTS = {
    "spec/art_identity/registry.json": "path",
    "spec/assets/board_pixel_density/registry.json": "id",
    "spec/assets/board_pixel_density/outputs.json": None,
    "tests/approved_asset_pins.json": None,
}
DRAGONS = ("vaeloryx", "zekarion", "tharokh", "vyraketh", "iskaldra", "noctyrax")
VIEWS = ("front_l", "front_r", "rear_l", "rear_r")
MISSING = object()


def git(*args):
    return subprocess.check_output(["git", "-C", str(ROOT), *args])


def paths_diff(old, new):
    return set(filter(None, git("diff", "--name-only", "--no-renames", "-z", old, new).decode().split("\0")))


def read(path):
    return json.loads(path.read_text())


def tree(revision):
    rows = {}
    for line in git("ls-tree", "-rz", revision).split(b"\0"):
        if line:
            metadata, path = line.split(b"\t", 1)
            mode, kind, oid = metadata.decode().split()
            if kind != "blob":
                raise ValueError(f"Unhandled tree entry {path!r}")
            rows[path.decode()] = mode, oid
    return rows


def file_value(path):
    path = ROOT / path
    if not path.exists():
        return None
    content = path.read_bytes()
    mode = "100755" if path.stat().st_mode & 0o100 else "100644"
    if path.is_symlink():
        mode = "120000"
        content = path.readlink().as_posix().encode()
    return mode, hashlib.sha1(f"blob {len(content)}\0".encode() + content).hexdigest()


def three_way(ancestor, ours, theirs):
    if ours == theirs or theirs == ancestor:
        return ours
    if ours == ancestor:
        return theirs
    if all(isinstance(item, dict) for item in (ancestor, ours, theirs)):
        result = {}
        for key in ancestor.keys() | ours.keys() | theirs.keys():
            entry = three_way(ancestor.get(key, MISSING), ours.get(key, MISSING), theirs.get(key, MISSING))
            if entry is not MISSING:
                result[key] = entry
        return result
    raise ValueError(f"Conflicting record: {ours!r} versus {theirs!r}")


def normalize_manifest(data, list_key):
    if list_key is not None:
        keyed = {row[list_key]: row for row in data["entries"]}
        if len(keyed) != len(data["entries"]):
            raise ValueError(f"Duplicate manifest {list_key}")
        data["entries"] = keyed
    return data


def check_files():
    ours_paths, release_paths = paths_diff(ANCESTOR, VAELORYX), paths_diff(ANCESTOR, RELEASE)
    ordinary = (ours_paths | release_paths) - {*RUNTIME_CONFLICTS, SHADOW, REPORT, *MANIFESTS}
    ours, release = tree(VAELORYX), tree(RELEASE)
    bad = [path for path in sorted(ordinary)
           if file_value(path) != (ours if path in ours_paths else release).get(path)]
    if bad:
        raise ValueError("Resolved files differ from their owning parent:\n" + "\n".join(bad))
    for path, key in MANIFESTS.items():
        records = [normalize_manifest(json.loads(git("show", f"{revision}:{path}")), key)
                   for revision in (ANCESTOR, VAELORYX, RELEASE)]
        if normalize_manifest(read(ROOT / path), key) != three_way(*records):
            raise ValueError(f"Merged registry differs from the parent records in {path}")
    for path in RUNTIME_CONFLICTS:
        text = (ROOT / path).read_text()
        names = re.findall(r"^(?:static )?(?:func|const|var) (\w+)", text, re.M)
        if re.search(r"^(?:<<<<<<<|\|\|\|\|\|\|\||=======|>>>>>>>)", text, re.M):
            raise ValueError(f"Unresolved conflict in {path}")
        if any(count > 1 for count in Counter(names).values()):
            raise ValueError(f"Duplicate top-level declaration in {path}")
    print(f"DRR22 MERGE exact_parent_files={len(ordinary)} records={len(MANIFESTS)} "
          f"duplicate_declarations=0 PASS")


def check_receipts(directory):
    vaeloryx, release, merged = (read(directory / f"{name}.json") for name in ("vaeloryx", "release", "merged"))
    if not all(set(rows) == set(DRAGONS) for rows in (vaeloryx, release, merged)):
        raise ValueError("Incomplete dragon roster")
    passed = True
    for dragon in DRAGONS:
        baseline = vaeloryx if dragon == "vaeloryx" else release
        if set(baseline[dragon]) != set(merged[dragon]) or set(merged[dragon]) != set(VIEWS):
            raise ValueError(f"Incomplete views for {dragon}")
        for view in VIEWS:
            facing, reflection = view.split("_")
            old, new = baseline[dragon][view], merged[dragon][view]
            match = old == new
            passed &= match
            print(f"DRR22 PARITY dragon={dragon} view={facing} reflection={reflection} {'MATCH' if match else 'DIFF'}")
            for field in sorted(old.keys() | new.keys()):
                if old.get(field) != new.get(field):
                    print(f"  {field}: {old.get(field)!r} -> {new.get(field)!r}")
    return passed


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    args = parser.parse_args()
    check_files()
    raise SystemExit(0 if check_receipts(args.directory) else 1)


if __name__ == "__main__":
    main()
