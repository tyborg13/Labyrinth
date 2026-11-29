#!/usr/bin/env python3
"""Use the QA-141 census proof contract with a real GPU and disposable sources."""
import argparse
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
RUNTIME_PATHS = ("addons", "assets", "data", "fonts", "scenes", "scripts", "shaders",
                 "themes", "tools/run_hunt.gd", "tools/run_hunt_policy.gd", "project.godot")
NATIVE_TIMEOUT_SECONDS = 2400
NATIVE_STARTUP_SECONDS = 120
SEED = 141010


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path, required=True)
    output = parser.parse_args().output_dir.resolve()
    output.mkdir(parents=True, exist_ok=False)
    with tempfile.TemporaryDirectory(prefix="native-growth-", dir=output) as temp:
        project = Path(temp)
        with subprocess.Popen(["git", "archive", "c234028b2", "--", *RUNTIME_PATHS],
                              cwd=ROOT, stdout=subprocess.PIPE) as archive:
            subprocess.run(["tar", "-x", "-C", str(project)], stdin=archive.stdout, check=True)
            archive.stdout.close()
            if archive.wait():
                raise RuntimeError("Could not extract candidate for native census")
        subprocess.run(["cp", "-cR", str(ROOT / ".godot"), str(project / ".godot")], check=True)
        shutil.copytree(ROOT / "tools/qa144", project / "tools/qa144")
        driver = project / "tools/run_hunt.gd"
        source = driver.read_text()
        start = source.index('\tif DisplayServer.get_name() != "headless":\n')
        end = source.index('\tDirAccess.make_dir_recursive_absolute', start)
        source = source[:start] + source[end:]
        source = source.replace("\tprocess_frame.connect(_headless_draw_boundary)",
            '\tif DisplayServer.get_name() == "headless": process_frame.connect(_headless_draw_boundary)')
        driver.write_text(source)
        return subprocess.run([sys.executable, str(ROOT / "tools/visual_probe_runner.py"),
            "--project", str(project), "--no-headless", "--display-driver", "macos", "--audio-driver",
            "Dummy", str(project / "tools/qa144/native_growth.gd"), "--task-id", "qa-144",
            "--timeout", str(NATIVE_TIMEOUT_SECONDS), "--startup-timeout", str(NATIVE_STARTUP_SECONDS),
            "--expect-size", "1920x1080", "--proof-contract", str(ROOT / "tools/qa144/growth_contract.json"),
            "--result-manifest", str(output / "proof.json"), "--", "--seed", str(SEED),
            "--no-embrace", "true", "--output-dir", str(output)], cwd=ROOT, check=False).returncode


if __name__ == "__main__":
    raise SystemExit(main())
