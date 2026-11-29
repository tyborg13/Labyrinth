"""Stage a pinned revision and share its imported assets for the plate probe."""

import argparse
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
RELEASE = "a03df82c79e215738bf29750e180bf410f51743f"


def git(*args: str) -> bytes:
    return subprocess.check_output(["git", *args], cwd=ROOT)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--revision", default=RELEASE)
    requested = parser.parse_args().revision
    revision = git("rev-parse", "--verify", "--end-of-options", f"{requested}^{{commit}}").decode().strip()
    output = ROOT / "output" / "fel41"
    output.mkdir(parents=True, exist_ok=True)
    stage = Path(tempfile.mkdtemp(prefix="release-", dir=output))
    (stage / ".gdignore").touch()

    changed = set(os.fsdecode(path) for path in git("diff", "--name-only", "-z", revision).split(b"\0") if path)
    for raw in git("ls-tree", "-r", "--name-only", "-z", revision).split(b"\0"):
        if not raw:
            continue
        path = os.fsdecode(raw)
        if path.startswith((".", "tools/fel41/")):
            continue
        target = stage / path
        target.parent.mkdir(parents=True, exist_ok=True)
        if path in changed:
            target.write_bytes(git("show", f"{revision}:{path}"))
        else:
            target.symlink_to(ROOT / path)
    (stage / "tools" / "fel41").symlink_to(ROOT / "tools" / "fel41", target_is_directory=True)
    cel_look = ROOT / "cel_look_variants"
    if cel_look.is_dir():
        (stage / cel_look.name).symlink_to(cel_look, target_is_directory=True)

    cache = stage / ".godot"
    cache.mkdir()
    for name in ("imported", "global_script_class_cache.cfg", "uid_cache.bin", "extension_list.cfg"):
        source = ROOT / ".godot" / name
        if source.exists():
            (cache / name).symlink_to(source)
    print(stage)


if __name__ == "__main__":
    main()
