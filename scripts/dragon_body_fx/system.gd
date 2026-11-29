extends RefCounted
## A Poisson clock per system. Births read the current painted pose, and all
## particle coordinates thereafter are in board space.
const Source = preload("res://scripts/dragon_body_fx/source.gd")
const Surface = preload("res://scripts/dragon_body_fx/surface.gd")
const Pools = preload("res://scripts/dragon_body_fx/pools.gd")
const Arcs = preload("res://scripts/dragon_body_fx/arcs.gd")
const Streaks = preload("res://scripts/dragon_body_fx/streaks.gd")
const LICK_PRE_ROLL: float = 1.0
const ARC_OPENING: float = 0.2
const DITHER_PHASE_SCALE: float = 10.0

var config: Dictionary
var kind: String
var alive: Array[Dictionary]
var _next: float
var _ramp: Array[Color]
var _colors: Dictionary

func _init(data: Dictionary) -> void:
	config = data
	kind = config["type"]
	for color: String in config.get("ramp", []): _ramp.append(Color(color))
	for symbol: String in config.get("colors", {}): _colors[symbol] = Color(config["colors"][symbol])
	for field: String in ["core", "core_late", "tip", "halo", "head", "body", "tail"]:
		if config.has(field): _colors[field] = Color(config[field])
	if kind == "arc": _colors["halo"].a = float(config["halo_alpha"])
	reset()

func reset() -> void:
	alive.clear()
	_next = float(config.get("start_at", _reference_start()))

func _reference_start() -> float:
	match kind:
		"mote":
			var life: Array = config["life"]
			return -(float(life[0]) + float(life[1])) / 2.0 if config["ramp_steps"] == "halves" else -float(life[1])
		"lick": return -LICK_PRE_ROLL
		"arc": return ARC_OPENING
	return 0.0

func expire(time: float) -> int:
	for i: int in range(alive.size() - 1, -1, -1):
		if time >= float(alive[i]["end"]): alive.remove_at(i)
	return alive.size()

func schedule(time: float, pools: Pools, placement: Transform2D, rng: RandomNumberGenerator, space: int, direction: float) -> int:
	var rate: float = config["rate"]
	if rate <= 0.0: return 0
	var spawned: int = 0
	while _next < time:
		var birth: float = _next
		_next += -log(1.0 - clampf(rng.randf(), 0.0000001, 0.9999999)) / rate
		var life: float = _life(rng)
		if birth + life <= time or spawned >= space: continue
		var point: Array = pools.sample(rng)
		if point.is_empty(): continue
		var surface: Surface = point[0]
		var cell: Vector2i = surface.part.cell(point[1])
		var pose: Dictionary = surface.pose()
		var position: Vector2 = surface.canvas_point(cell, pose)
		var particle: Dictionary = {"at": birth, "life": life, "end": birth + life, "origin": placement * position}
		match kind:
			"mote":
				var rise: Array = config["rise"]
				var drift: float = config["drift"]
				particle.merge({"rise": rng.randf_range(rise[0], rise[1]), "drift": rng.randf_range(-drift, drift),
					"phase": rng.randf_range(0.0, TAU), "big": rng.randf() < float(config["big_share"])})
			"lick":
				particle["frame"] = rng.randi_range(0, config["frames"].size() - 1)
			"arc":
				particle.merge({"surface": surface, "start_cell": Vector2(cell), "pose": pose, "placement": placement,
					"heading": rng.randf_range(0.0, TAU), "seed": rng.randi(), "branch": rng.randf() < float(config["branch_share"]),
					"jit": -1, "cells": {}})
			"streak":
				var travel: Array = config["travel"]
				particle["travel"] = rng.randf_range(travel[0], travel[1])
				particle["direction"] = int(direction)
		alive.append(particle)
		spawned += 1
	return spawned

func _life(rng: RandomNumberGenerator) -> float:
	var life: Variant = config["life"]
	return rng.randf_range(life[0], life[1]) if life is Array else float(life)

func flash(time: float) -> float:
	if kind != "arc": return 0.0
	var result: float = 0.0
	for particle: Dictionary in alive:
		var u: float = (time - float(particle["at"])) / float(particle["life"])
		result = maxf(result, 1.0 - maxf(0.0, (u - 0.5) * 2.0))
	return result

func plot(cells: Dictionary, time: float, tick: int, step: Vector2) -> void:
	for particle: Dictionary in alive:
		var age: float = time - float(particle["at"])
		var u: float = age / float(particle["life"])
		var origin := Vector2(particle["origin"]) / step
		match kind:
			"mote": _mote(cells, particle, origin, u, time, tick)
			"lick": _lick(cells, particle, Vector2i(origin.round()), u, time)
			"arc": _arc(cells, particle, step, u, age, tick)
			"glint": _glint(cells, Vector2i(origin.round()), u)
			"streak": Streaks.plot(cells, config, _colors, particle, origin, u, tick)

func _mote(cells: Dictionary, p: Dictionary, origin: Vector2, u: float, time: float, tick: int) -> void:
	var phase: float = p["phase"]
	if u > float(config["fade_from"]) and ((tick + int(phase * DITHER_PHASE_SCALE)) & 1) != 0: return
	var sway: float = float(config["sway"]) * sin(phase + TAU * time / float(config["sway_period"]))
	var y: float = float(p["rise"]) * (1.0 - pow(1.0 - u, float(config["rise_ease"])))
	var cell := Vector2i((origin + Vector2(float(p["drift"]) * u + sway, -y)).round())
	var index: int = mini(_ramp.size() - 1, int(u * (4 if config["ramp_steps"] == "quarters" else 2)))
	var tail: Color = _ramp[mini(_ramp.size() - 1, index + 1)]
	var trailing: Vector2i = Vector2i.UP if float(p["rise"]) < 0.0 else Vector2i.DOWN
	cells[cell] = _ramp[index]
	if p["big"] and u < float(config["big_until"]):
		cells[cell + Vector2i.RIGHT] = _ramp[index]
		cells[cell - trailing] = _ramp[index]
		cells[cell + Vector2i.RIGHT - trailing] = _ramp[index]
		cells[cell + trailing] = tail
		cells[cell + Vector2i.RIGHT + trailing] = tail
	elif u < float(config["tail_until"]):
		cells[cell + trailing] = tail

func _lick(cells: Dictionary, p: Dictionary, origin: Vector2i, u: float, time: float) -> void:
	var frames: Array = config["frames"]
	var pattern: Array = frames[posmod(int(p["frame"]) + int(time * float(config["fps"])), frames.size())]
	var full: float = config["full_until"]
	var shown: int = pattern.size()
	if u >= full:
		shown = maxi(int(config["min_rows"]), int(pattern.size() * (1.0 - inverse_lerp(full, 1.0, u))))
	var bottom: String = pattern[-1]
	@warning_ignore("integer_division")
	var left: int = origin.x - bottom.length() / 2
	for row: int in range(pattern.size() - shown, pattern.size()):
		var line: String = pattern[row]
		for column: int in line.length():
			var symbol: String = line[column]
			if _colors.has(symbol):
				cells[Vector2i(left + column, origin.y + row + 1 - pattern.size())] = _colors[symbol]

func _arc(cells: Dictionary, p: Dictionary, step: Vector2, u: float, age: float, tick: int) -> void:
	var jit: int = int(age / float(config["rejitter"]))
	if jit != int(p["jit"]):
		p["jit"] = jit
		p["cells"] = Arcs.cells(p, config, jit)
	var path: Dictionary
	for point: Vector2 in p["cells"]:
		path[Vector2i((point / step).round())] = true
	for cell: Vector2i in path:
		for direction: Vector2i in Source.CARDINAL:
			var halo: Vector2i = cell + direction
			if ((halo.x + halo.y + tick) & 1) == 0 and not cells.has(halo):
				cells[halo] = _colors["halo"]
	var core: Color = _colors["core"] if u < float(config["core_until"]) else _colors["core_late"]
	for cell: Vector2i in path: cells[cell] = core

func _glint(cells: Dictionary, origin: Vector2i, u: float) -> void:
	var steps: Array = config["radius_steps"]
	var radius: int = steps[mini(steps.size() - 1, int(u * steps.size()))]
	cells[origin] = _colors["core"]
	for distance: int in range(1, radius + 1):
		var color: Color = _colors["tip"] if distance == radius else _colors["core"]
		for axis: Vector2i in Source.CARDINAL: cells[origin + axis * distance] = color
