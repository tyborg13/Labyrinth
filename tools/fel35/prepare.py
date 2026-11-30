"""Stage the fel-33 replay with matched fel-35 observers on either revision."""
import importlib.util
import json
from pathlib import Path
import sys

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("fel33_prepare", HERE.parent / "fel33/prepare.py")
prior = importlib.util.module_from_spec(spec)
spec.loader.exec_module(prior)


def main():
    prior.main()
    folder = Path(sys.argv[2])
    manifest_path = folder / "pack.json"
    manifest = json.loads(manifest_path.read_text())

    def stage(path, source):
        name = path.replace("/", "__")
        (folder / name).write_text(source)
        manifest[name] = "res://" + path

    if "--timing" in sys.argv:
        for name in ("timing.gd", "timing_section.gd"):
            stage("tools/fel35/" + name, (HERE / name).read_text())
        path = "scripts/combat_board_view.gd"
        board = (folder / path.replace("/", "__")).read_text()
        old = 'preload("res://tools/fel31/timing_section.gd").watch(_render_layer_kind)'
        new = 'preload("res://tools/fel35/timing_section.gd").watch()'
        if board.count(old) != 1:
            raise ValueError("fel-33 timing pack is missing its retained draw hook")
        stage(path, board.replace(old, new))
    else:
        name = "tools__fel30__descent.gd"
        source = (folder / name).read_text()
        source = source.replace("res://tools/fel33/observation.gd", "res://tools/fel35/observation.gd")
        settled = '\t\t\tprint("FEL33 SETTLED side=%s key=%s frames=%d" % [OS.get_environment("FEL31_SIDE"), key, row["waited_frames"]])'
        source = prior.legacy.census.replace(source, settled, '''\t\t\tif row.has("waited_frames"):
				print("FEL35 SETTLED side=%s key=%s frames=%d" % [OS.get_environment("FEL31_SIDE"), key, row["waited_frames"]])
			else:
				print("FEL35 CAPTURE side=%s key=%s" % [OS.get_environment("FEL31_SIDE"), key])''')
        source = prior.legacy.census.replace(source, 'filename if _native else filename.get_basename() + ".json"',
                                             'filename if _native else filename + ".json"')
        source = source.replace("not selection is Array or selection.is_empty()", "not selection is Array")
        source = source.replace("expected_tiles", "expected_units")
        source = source.replace("missing expected attack geometry", "missing expected hidden unit or rim")
        target = "\tvar evidence: Dictionary = _fel31.observe(scene, key, _output)"
        bulk = source.rindex(target)
        source = source[:bulk] + '''\tif not selection.is_empty():
		var path: String = _output.path_join("%02d-%s.png" % [int(selection["rank"]), key])
		if not _fel31.native_geometry(scene, selection, path):
			_fail("missing expected hidden unit at " + key)
			_end_override = "capture error"
			return
		row["settled_capture"] = true
''' + source[bulk:]
        stage("tools/fel30/descent.gd", source)
        stage("tools/fel35/observation.gd", (HERE / "observation.gd").read_text())
    manifest_path.write_text(json.dumps(manifest))


if __name__ == "__main__":
    main()
