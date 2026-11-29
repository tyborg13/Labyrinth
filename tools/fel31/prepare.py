"""Package matching fel-30 replay hooks and fel-31 observations for either project."""
import argparse
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "tools/fel30"))
import prepare as census


def replay_source():
    source = (ROOT / "tools/fel30/descent.gd").read_text()
    replace = census.replace
    source = replace(source, "const SIZE :=", 'const Fel31 = preload("res://tools/fel31/observation.gd")\nvar _fel31 := Fel31.new()\n\nconst SIZE :=')
    source = replace(source, '\tif _native:\n\t\tif not _load_replay():\n\t\t\t_fail("cannot load native replay log or capture selection")\n\t\t\treturn\n',
                     '\tif not _load_replay():\n\t\t_fail("cannot load fel-31 replay data")\n\t\treturn\n\tif _native:\n')
    source = replace(source, '\t\tif _native and not _transcript.has(seed): continue', '\t\tif not _transcript.has(seed): continue')
    source = replace(source, '\t\tif not _native and _seed_start == 0 and seed >= SEEDS[3] and _rare_seen.size() == RARE.size(): break\n', '')
    source = replace(source, '\t\tvar reason: String = await _play()\n',
                     '\t\tvar reason: String = await _play()\n'
                     '\t\tif reason == "recap":\n'
                     '\t\t\t# Give the recap its deferred focus and death-site callbacks before retiring its scene.\n'
                     '\t\t\tfor frame: int in SETUP_FRAMES: await RenderingServer.frame_post_draw\n')
    source = replace(source, '\t\tif _native and _seed_actions !=',
                     '\t\tif reason == "capture error": return\n'
                     '\t\tif reason != "selected complete" and _seed_actions !=')
    source = replace(source, 'var input: Dictionary = _route.next(_tree.current_scene) if not _native else _replay_input(source)', 'var input: Dictionary = _replay_input(source)')
    for call in (
        '_observe_combat(scene)',
        '_sample(scene, "player_turn", turn, {})',
        '_sample(scene, "enemy_action", int(step.get("turn", _combat_turn)), step)',
    ):
        source = replace(source, call, "await " + call)
    source = replace(source, '\tif _native and not _wanted.is_empty():',
                     '\tif _selected_only() and not _wanted.is_empty():')
    source = replace(source, '\t\tif scene != null: await _observe_combat(scene)\n',
                     '\t\tif scene != null: await _observe_combat(scene)\n'
                     '\t\tif not _end_override.is_empty(): return _end_override\n'
                     '\t\tif _selected_only() and not _seed_has_selected_moments(): return "selected complete"\n')
    start = source.index('\tif _native:\n', source.index('func _sample'))
    end = source.index('\n\nfunc _load_replay', start)
    source = source[:start] + '''	var selected_only: bool = _selected_only()
	var selection: Dictionary = _wanted.get(key, {})
	if selected_only and selection.is_empty(): return
	if kind == "player_turn":
		var settled: Dictionary = await _fel31.settle(scene, turn, selection.get("expected_tiles", []))
		if not settled["ready"]:
			_fail("settling %s after %d frames: %s; missing tiles %s" % [key, settled["frames"], settled["reason"], str(settled["missing"])])
			_end_override = "capture error"
			return
		row["waited_frames"] = settled["frames"]
	if selected_only:
		if selection.get("identity", false):
			var output: String = _output.path_join(key)
			if not _fel31.native_parity(scene, output):
				_fail("pixel identity failed at " + key)
				_end_override = "capture error"
				return
			_capture[key] = output
			_wanted.erase(key)
		else:
			_capture_frame(scene, key, selection)
			if _wanted.has(key): return
			print("FEL31 SETTLED side=%s key=%s frames=%d" % [OS.get_environment("FEL31_SIDE"), key, row["waited_frames"]])
		row["frame"] = _capture[key]
		_write(_moment_file, row)
		return
	var evidence: Dictionary = _fel31.observe(scene, key, _output)
	if evidence.is_empty():
		_fail("missing board evidence at " + key)
		_end_override = "capture error"
		return
	row.merge(evidence)
	_write(_moment_file, row)
''' + source[end:]
    source = replace(source, 'func _load_replay() -> bool:\n', '''func _selected_only() -> bool:
	return _native or OS.get_environment("FEL31_SELECTED") == "1"


func _seed_has_selected_moments() -> bool:
	for selection: Dictionary in _wanted.values():
		if int(selection["seed"]) == _seed: return true
	return false


func _load_replay() -> bool:
''')
    start = source.index('\tvar rank: int', source.index('func _capture_frame'))
    end = source.index('\n\nfunc _write', start)
    source = source[:start] + '''	var rank: int = int(selected["rank"])
	var filename: String = _output.path_join("%02d-%s.png" % [rank, key])
	if not _fel31.native_geometry(scene, selected, filename):
		_fail("missing expected attack geometry at " + key)
		_end_override = "capture error"
		return
	if _native:
		var image: Image = _tree.root.get_texture().get_image()
		if image == null or image.get_size() != SIZE or image.save_png(filename) != OK:
			_fail("cannot save 1920x1080 frame at " + key)
			_end_override = "capture error"
			return
		print(filename)
	_capture[key] = filename if _native else filename.get_basename() + ".json"
	_wanted.erase(key)
''' + source[end:]
    return source


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--timing", action="store_true")
    parser.add_argument("--parity-base", type=Path)
    args = parser.parse_args()
    project = args.project.resolve()
    target = args.output.resolve()
    target.mkdir(parents=True, exist_ok=True)
    manifest = {}

    def stage(path, contents):
        name = path.replace("/", "__")
        (target / name).write_text(contents)
        manifest[name] = "res://" + path

    # Use matching resolver hooks and the original submitted telegraph probes on
    # both revisions. The baseline project does not carry the fel-30 tools.
    for script in ("board_occlusion_sources.gd", "board_occlusion_alpha.gd"):
        source = (project / "scripts" / script).read_text()
        if script == "board_occlusion_sources.gd" and not args.timing and "func attack_only_stone(" not in source:
            current = (ROOT / "scripts" / script).read_text()
            start = current.index("static func attack_only_stone(")
            end = current.index("\nstatic func opening_door_mask", start)
            source += "\n" + current[start:end]
        stage("scripts/" + script, source)
    if args.timing:
        for script in ("board_occlusion_silhouettes.gd", "board_layer_slices.gd"):
            stage("scripts/" + script, (project / "scripts" / script).read_text())
        board = (project / "scripts/combat_board_view.gd").read_text()
        draw = "func _draw() -> void:\n"
        section = '\tvar _fel31_stamp = preload("res://tools/fel31/timing_section.gd").watch(_render_layer_kind)\n'
        stage("scripts/combat_board_view.gd", census.replace(board, draw, draw + section))
    else:
        census.ROOT = project
        for path, source in census.scripts():
            if path == "board_layer_slices.gd":
                window = source.find("static func threat_window_operations(")
                if window >= 0:
                    end = source.index("\n\n", window)
                    paint = source[window:end].replace("_threat_fill_operations(board, paint, tile)",
                                                         "_threat_fill_operations(board, paint, board._render_layer_tile)")
                    source = source[:window] + paint + source[end:]
            stage("scripts/" + path, source)
    (target / "project.godot").write_bytes((project / "project.godot").read_bytes())
    manifest["project.godot"] = "res://project.godot"
    for tool in ("fel30", "fel31"):
        for path in sorted((ROOT / "tools" / tool).glob("*.gd")):
            if path.name != "pack.gd":
                stage(path.relative_to(ROOT).as_posix(), path.read_text())
    if not args.timing:
        stage("tools/fel30/descent.gd", replay_source())
    if args.parity_base:
        source = (args.parity_base / "scripts/board_occlusion_silhouettes.gd").read_text()
        sections = []
        for name in ("CONTENT_MASK_CODE", "CONTENT_FRAGMENT_START", "CONTENT_FRAGMENT_END"):
            match = re.search(rf'^const {name} (?::=|=) """\n.*?^"""', source, re.M | re.S)
            if not match:
                raise ValueError(f"baseline shader section {name} missing")
            sections.append(match.group())
        stage("tools/fel31/parity_baseline.gd", "extends RefCounted\n" + "\n".join(sections) + "\n")
    (target / "pack.json").write_text(json.dumps(manifest))


if __name__ == "__main__":
    main()
