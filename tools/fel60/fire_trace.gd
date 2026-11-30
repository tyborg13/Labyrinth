extends "res://spec/peer_benchmark/director_tools/real_fight_clip_probe.gd"

const Lob = preload("res://scripts/enemy_mechanics/lob_view.gd")
const SCOUT_ROUNDS: int = 3

func _sample_frames() -> void:
	for round_index: int in range(SCOUT_ROUNDS):
		_capture_scene.call("_on_pass_turn_pressed")
		var idle: int = 0
		for frame: int in range(CLIP_SETTLE_LIMIT_FRAMES):
			await process_frame
			# The director clip waits for idle before pressing Pass again.
			idle = 0 if bool(_capture_scene.get("_animation_lock")) else idle + 1
			var hero: Vector2i = _capture_board.combat_state.get("player", {}).get("pos", Vector2i(-1, -1))
			var marks: Dictionary = Lob.floor_marks(_capture_board)
			if bool(marks.get(hero, {}).get("center", false)):
				var rendered: Array[Vector2i] = _capture_board._rendered_tiles_in_draw_order()
				for tile: Vector2i in marks:
					if CapturePaths.manhattan(tile, hero) != 1 or rendered.has(tile): continue
					var cell: String = CapturePaths.tile_id(_capture_board.combat_state["grid"], tile)
					print("FEL60 FIRE replay_round=%d hero=%s arm=%s cell=%s" % [round_index + 1, hero, tile, cell])
					_manifest["fire_boundary"] = {"round": round_index + 1, "hero": _tile_json(hero), "arm": _tile_json(tile), "cell": cell}
					return
			if idle >= CLIP_IDLE_FRAMES: break
	print("FEL60 FIRE no boundary Lob found in %d Pass rounds" % SCOUT_ROUNDS)
