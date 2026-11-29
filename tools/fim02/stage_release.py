"""Mirror the proof project with exact release versions of changed paths."""

from pathlib import Path
import subprocess
import sys


RELEASE = "0f0f74df9"
ROOT = Path(__file__).resolve().parents[2]
DESTINATION = Path(sys.argv[1]).resolve()
PROOF = Path("tools/fim02")


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT)


changed = {
    Path(name.decode())
    for name in (
        git("diff", "--no-renames", "--name-only", "-z", RELEASE, "--")
        + git("ls-files", "--exclude-standard", "--others", "-z")
    ).split(b"\0")
    if name
}
changed = {path for path in changed if PROOF not in path.parents}


def mirror(path):
    source = ROOT / path
    target = DESTINATION / path
    if path in changed:
        blob = subprocess.run(
            ["git", "show", f"{RELEASE}:{path.as_posix()}"],
            cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, check=False,
        )
        if blob.returncode == 0:
            target.write_bytes(blob.stdout)
    elif any(path in child.parents for child in changed):
        target.mkdir()
        children = {child.relative_to(ROOT) for child in source.iterdir()}
        children.update(path / child.parts[len(path.parts)] for child in changed if path in child.parents)
        for child in sorted(children):
            mirror(child)
    else:
        target.symlink_to(source)


for item in ROOT.iterdir():
    if not item.name.startswith(".") and item.name not in ("output", "override.cfg"):
        mirror(Path(item.name))
cache = DESTINATION / ".godot"
cache.mkdir()
for name in ("imported", "global_script_class_cache.cfg", "uid_cache.bin", "extension_list.cfg"):
    (cache / name).symlink_to(ROOT / ".godot" / name)
