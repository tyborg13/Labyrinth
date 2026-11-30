"""Read the content planes before the dummy GPU drops their pixel data."""

from pathlib import Path
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
import smoke_probe

def main():
    smoke_probe.SCRATCH.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="content-mask-", dir=smoke_probe.SCRATCH) as scratch:
        project = Path(scratch) / "project"
        smoke_probe.mount(project, smoke_probe.ROOT)
        script = project / smoke_probe.SILHOUETTES
        marker = "\tvar mask := Texture2DArray.new()\n"
        script.write_text(smoke_probe.replace_once(script.read_text(), marker,
            '\tEngine.get_main_loop().set_meta("fel43_content_planes", planes)\n' + marker))
        return subprocess.call([sys.executable, "tools/godot_task_runner.py", "--task-id",
            "fel-43", "--stream", "--", "godot", "--headless", "--path", str(project),
            "--script", "res://tools/fel43/v3r1_content_mask.gd"], cwd=project)


if __name__ == "__main__":
    raise SystemExit(main())
