#!/usr/bin/env python3
"""Materialize the pre-merge Vaeloryx project from Git without writing metadata."""

import argparse
from pathlib import Path
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[3]
REVISION = "c4743afbd"
PROBE_SOURCES = ("tools/drr24/merge_parity.gd", "tools/drr24/capture.gd")


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT)


def materialize(target):
    target.mkdir()
    changes = {}
    for path in git("diff", "--name-only", "--no-renames", "-z", REVISION, "--").split(b"\0"):
        if path:
            node = changes
            for name in Path(path.decode()).parts:
                node = node.setdefault(name, {})
    for path in PROBE_SOURCES:
        node = changes
        for name in Path(path).parts:
            node = node.setdefault(name, {})

    def copy_tree(relative, changed):
        tree = f"{REVISION}:{relative}" if relative.parts else REVISION
        for record in git("ls-tree", "-z", tree).split(b"\0"):
            if not record:
                continue
            metadata, raw_name = record.split(b"\t", 1)
            mode, kind, oid = metadata.decode().split()
            name = raw_name.decode()
            path = relative / name
            destination = target / path
            if name not in changed and (ROOT / path).exists():
                destination.symlink_to(ROOT / path, target_is_directory=kind == "tree")
            elif kind == "tree":
                destination.mkdir()
                copy_tree(path, changed.get(name, {}))
            elif mode == "120000":
                destination.symlink_to(git("cat-file", "blob", oid).decode())
            else:
                destination.write_bytes(git("cat-file", "blob", oid))

    copy_tree(Path(), changes)
    for path in PROBE_SOURCES:
        destination = target / path
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.symlink_to(ROOT / path)
    cache = target / ".godot"
    cache.mkdir()
    (cache / "imported").symlink_to(ROOT / ".godot/imported", target_is_directory=True)
    for name in ("global_script_class_cache.cfg", "uid_cache.bin"):
        shutil.copyfile(ROOT / ".godot" / name, cache / name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    materialize(parser.parse_args().directory.resolve())
