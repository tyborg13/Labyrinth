extends RefCounted

const Fx = preload("res://scripts/dragon_body_fx/layer.gd")
const System = preload("res://scripts/dragon_body_fx/system.gd")
const Streaks = preload("res://scripts/dragon_body_fx/streaks.gd")
const TEST_ORIGIN := Vector2(64, 64)
const GRIT_SAMPLES: Array[float] = [0.0, 0.24, 0.55, 0.76]
const SWEEP_STEPS: int = 180

static func falling_grit(config: Dictionary, check: Callable) -> void:
	var system := System.new(config)
	var rise: Array = config["rise"]
	var life: Array = config["life"]
	var mean_life: float = (float(life[0]) + float(life[1])) * 0.5
	var particle: Dictionary = {"origin": TEST_ORIGIN, "rise": rise[0], "big": false, "drift": 0.0,
		"at": 0.0, "life": mean_life, "phase": 0.0}
	system.alive.append(particle)
	for big: bool in [false, true]:
		particle["big"] = big
		var last: int = int(TEST_ORIGIN.y) - 1
		for u: float in GRIT_SAMPLES:
			var displacement: float = -float(rise[0]) * (1.0 - pow(1.0 - u, float(config["rise_ease"])))
			var mote := Vector2i(int(TEST_ORIGIN.x), roundi(TEST_ORIGIN.y + displacement))
			check.call(mote.y > last, "Falling grit moves down")
			last = mote.y
			var ramp: Array = config["ramp"]
			var ramp_index: int = floori(u * ramp.size())
			var body := Color(ramp[ramp_index])
			var tail := Color(ramp[mini(ramp_index + 1, ramp.size() - 1)])
			var expected: Dictionary = {mote: body}
			if big and u < float(config["big_until"]):
				expected[mote + Vector2i.RIGHT] = body
				expected[mote + Vector2i.DOWN] = body
				expected[mote + Vector2i.ONE] = body
				expected[mote + Vector2i.UP] = tail
				expected[mote + Vector2i(1, -1)] = tail
			elif u < float(config["tail_until"]):
				expected[mote + Vector2i.UP] = tail
			var cells: Dictionary
			system.plot(cells, u * mean_life, 0, Vector2.ONE)
			check.call(cells == expected, "Falling grit plots the body and upper tail at u=%.2f, big=%s" % [u, big])

static func streak_raster(config: Dictionary, check: Callable) -> void:
	var system := System.new(config)
	var origin: Vector2 = TEST_ORIGIN
	var life: float = config["life"]
	var particle: Dictionary = {"origin": origin, "at": 0.0, "life": life}
	system.alive.append(particle)
	var saw_corner: bool = false
	var valid: bool = true
	for direction: int in [-1, 1]:
		particle["direction"] = direction
		for travel: float in config["travel"]:
			particle["travel"] = travel
			for frame: int in SWEEP_STEPS:
				var u: float = float(frame) / SWEEP_STEPS
				var length: int = config["length"]
				var grow: float = config["grow_until"]
				var shrink: float = config["shrink_from"]
				var fraction: float = minf(1.0, minf(u / grow, (1.0 - u) / (1.0 - shrink)))
				var expected_count: int = maxi(1, roundi(length * fraction))
				var count: int = Streaks.length_at(config, u)
				var stroke: Array[Vector2i] = Streaks.path(origin, direction, travel, config["bow"], u, count)
				var expected_head := Vector2i(roundi(origin.x + direction * travel * u),
					roundi(origin.y - float(config["bow"]) * sin(PI * u)))
				valid = valid and stroke.size() == expected_count and stroke[0] == expected_head
				for index: int in range(1, stroke.size()):
					var step: Vector2i = stroke[index] - stroke[index - 1]
					valid = valid and absi(step.x) + absi(step.y) == 1 and step.x * direction <= 0
					saw_corner = saw_corner or step.y != 0
				for tick: int in [0, 1]:
					var cells: Dictionary
					system.plot(cells, u * life, tick, Vector2.ONE)
					var expected: Dictionary = {expected_head: Color(config["head"])}
					for index: int in range(1, stroke.size()):
						var cell: Vector2i = stroke[index]
						if index <= int(config["body_cells"]):
							expected[cell] = Color(config["body"])
						elif ((cell.x + cell.y + tick) & 1) == 0:
							expected[cell] = Color(config["tail"])
					valid = valid and cells == expected
	check.call(valid and saw_corner, "Streak sweeps follow growth, hold, shrink, bow, 4-connected corners, leading colour and tail parity")

static func streak_facing(fx: Fx, normal: Vector2i, tick: float, seed_value: int, check: Callable) -> void:
	var renderer: Node = fx.renderer
	var system: System = fx.systems[0]
	var config: Dictionary = system.config
	var travel: Array = config["travel"]
	var expected: int = 1 if normal == Vector2i.DOWN else -1
	fx.rng.seed = seed_value
	fx.reset_particles()
	renderer.present({"clip": "idle", "direction": normal}, false)
	fx.on_board_frame(tick)
	if not check.call(not system.alive.is_empty(), "Wind births a streak on the rig"): return
	var born: Dictionary = system.alive[0]
	var origin: Vector2 = born["origin"]
	check.call(int(born["direction"]) == expected, "Wind travels away from the head in " + renderer.facing)
	check.call(float(born["travel"]) >= float(travel[0]) and float(born["travel"]) <= float(travel[1]), "Wind travel is within director range")
	var mirrored := Vector2i(normal.y, 0)
	renderer.present({"clip": "idle", "direction": mirrored}, false)
	fx.on_board_frame(tick)
	check.call(system.alive.has(born) and int(born["direction"]) == expected and born["origin"] == origin,
		"An existing streak holds its board-space direction and origin as the rig mirrors")
	fx.rng.seed = seed_value
	fx.reset_particles()
	fx.on_board_frame(tick)
	check.call(not system.alive.is_empty() and int(system.alive[0]["direction"]) == -expected, "A mirrored birth reverses wind direction")
	renderer.present({"clip": "idle", "direction": normal}, false)
