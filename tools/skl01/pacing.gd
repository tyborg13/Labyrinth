extends "res://tools/run_hunt.gd"

var _visits: Dictionary = {}

func _tick() -> void:
	if not finished and not busy and is_instance_valid(scene):
		var run: Dictionary = scene.get("_run_state")
		if str(run.get("mode", "")) == "campfire":
			var key: String = "%s:%s" % [scene._run_engine.run_result_id(run), str(run.get("current_room", ""))]
			if not _visits.has(key):
				_visits[key] = true
				print("SKL01_CAMPFIRE ", JSON.stringify({
					"seed": hunt_seed, "room": str(run.get("current_room", "")),
					"embers": scene._run_engine.held_embers(run)
				}))
	super._tick()
