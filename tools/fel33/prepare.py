"""Stage the fel-31 diagnostic replay with a fel-33 unit coverage observer."""
import argparse
import importlib.util
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("fel31_prepare", ROOT / "tools/fel31/prepare.py")
legacy = importlib.util.module_from_spec(spec)
spec.loader.exec_module(legacy)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--timing", action="store_true")
    args = parser.parse_args()
    sys.argv = [sys.argv[0], str(args.project), str(args.output)]
    if args.timing:
        sys.argv.append("--timing")
    legacy.main()
    folder = args.output
    manifest_path = folder / "pack.json"
    manifest = json.loads(manifest_path.read_text())

    def stage(path, source):
        name = path.replace("/", "__")
        (folder / name).write_text(source)
        manifest[name] = "res://" + path

    for filename in ("board_occlusion_unit_attacks.gd", "board_occlusion_unit_attacks.gdshader"):
        path = args.project / "scripts" / filename
        if path.is_file():
            stage("scripts/" + filename, path.read_text())

    if args.timing:
        path = "tools/fel33/timing.gd"
        stage(path, (ROOT / path).read_text())
    else:
        script = legacy.replay_source().replace("res://tools/fel31/observation.gd", "res://tools/fel33/observation.gd")
        script = legacy.census.replace(script, '''if selected_only:
		if selection.get("identity", false):''', '''if selected_only:
		if selection.get("phase_control", false):
			var evidence: Dictionary = _fel31.observe(scene, key, _output)
			if evidence.is_empty():
				_fail("missing phase control at " + key)
				_end_override = "capture error"
				return
			row.merge(evidence)
			_write(_moment_file, row)
			_wanted.erase(key)
			return
		if selection.get("identity", false):''')
        stage("tools/fel30/descent.gd", script.replace("FEL31 SETTLED", "FEL33 SETTLED"))
        stage("tools/fel33/observation.gd", (ROOT / "tools/fel33/observation.gd").read_text())
    manifest_path.write_text(json.dumps(manifest))


if __name__ == "__main__":
    main()
