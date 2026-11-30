"""Compose a scratch copy of the baseline and the pinned drr-08 revision."""
import shutil
import subprocess
import sys
from pathlib import Path

PIN = "4a9285410"
ROOT = Path(__file__).resolve().parents[2]
RIM_FILES = (
    "scripts/board_unit_team_outlines.gd",
    "scripts/board_occlusion_silhouettes.gd",
    "scripts/board_occlusion_silhouettes.gdshader",
)


def git(base, *args):
    return subprocess.check_output(["git", "-C", str(base), *args])


def prepare(base, out, gallery=False):
    out.mkdir(parents=True, exist_ok=True)
    revision = git(base, "rev-parse", PIN).decode().strip()
    ancestor = git(base, "merge-base", "HEAD", revision).decode().strip()
    old_paths = set(git(base, "diff", "--name-only", "-z", ancestor, "HEAD").split(b"\0"))
    paths = git(base, "diff", "--name-only", "-z", ancestor, revision).split(b"\0")
    tree = set(git(base, "ls-tree", "-r", "--name-only", "-z", revision).split(b"\0"))
    baseline = out / "base-project"
    branch = out / "branch-project"
    for dest in (baseline, branch):
        if dest.exists():
            raise SystemExit(f"Scratch project already exists: {dest}")
    baseline.mkdir()
    # APFS clones keep the imported project affordable. The shared Git metadata
    # and old captures are outside the scratch project.
    items = [p for p in base.iterdir() if p.name not in {".git", "output", "playtest"}]
    subprocess.run(["cp", "-cR", *items, baseline], check=True)
    if gallery:
        gallery_base = out / "gallery-project"
        subprocess.run(["cp", "-cR", baseline, gallery_base], check=True)
        shutil.copytree(ROOT / "tools/fel36", gallery_base / "tools/fel36", dirs_exist_ok=True)
    for path in paths:
        if not path:
            continue
        name = path.decode()
        target = baseline / name
        if path not in tree:
            target.unlink(missing_ok=True)
            continue
        theirs = git(base, "show", f"{revision}:{name}")
        if path in old_paths:
            ours = git(base, "show", f"HEAD:{name}")
            before = git(base, "show", f"{ancestor}:{name}")
            inputs = [out / f"merge-{side}" for side in ("ours", "ancestor", "theirs")]
            for file, data in zip(inputs, (ours, before, theirs)):
                file.write_bytes(data)
            merged = subprocess.run(["git", "merge-file", "-p", *inputs], capture_output=True)
            if merged.returncode:
                (out / "merge-conflict.txt").write_bytes(merged.stdout + merged.stderr)
                raise SystemExit(f"Resolve scratch conflict in {name}; see {out / 'merge-conflict.txt'}")
            theirs = merged.stdout
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(theirs)
    # Keep both takes on the exact same art revision.
    subprocess.run(["cp", "-cR", baseline, branch], check=True)
    for name in RIM_FILES:
        shutil.copyfile(ROOT / name, branch / name)
    shutil.copytree(ROOT / "tools/fel36", branch / "tools/fel36", dirs_exist_ok=True)
    shutil.copytree(ROOT / "tools/fel36", baseline / "tools/fel36", dirs_exist_ok=True)
    print(f"FEL36 SCRATCH base={git(base, 'rev-parse', 'HEAD').decode().strip()} drr={revision} path={out}")


if __name__ == "__main__":
    prepare(Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve(), "--gallery" in sys.argv[3:])
