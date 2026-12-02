extends RefCounted
## Frame-local observations from the presented fight. No effect is injected.
const Steel = preload("res://tools/fel76/steel_stamps.gd")
const Comparison = preload("res://tools/fel76/comparison.gd")
const Fx = preload("res://scripts/attack_fx_library.gd")
const FloatText = preload("res://scripts/floating_combat_text.gd")
const IntentBadges = preload("res://scripts/intent_badges.gd")
const Facing = preload("res://scripts/enemy_cutout_facing.gd")
const Trail = preload("res://scripts/strike_trail_fx.gd")
const SIZE := Vector2i(1920, 1080)
const CROP := Vector2i(480, 360)
const LEAD := 8
const FIRST_OFFSET := -6
const LAST_OFFSET := 14
const STRIP_STEP := 2
const POST_ROLL := 30

var board: Control
var recipe: Dictionary
var output: String
var dry: bool
var mode: String
var directory: String
var done: bool
var failure: String
var last_effect: Dictionary
var frames: Array[Dictionary]
var contact: Dictionary
var crop: Rect2i
var local_frame: int = -1
var pending: Array[Dictionary]
var _observed_strike: bool
var _collect_pixels: bool
var _pixel_packets: Array[Dictionary]

func begin(view: Control, setup: Dictionary, dest: String, headless: bool, pass_name: String) -> void:
	board = view
	recipe = setup
	output = dest
	dry = headless
	_collect_pixels = dry and OS.get_environment("FEL76_PERF_CORPUS") == "1"
	mode = pass_name
	directory = output.path_join(recipe["id"])
	if mode != Comparison.FULL: directory = directory.path_join(mode)
	if not dry and DirAccess.make_dir_recursive_absolute(directory) != OK:
		failure = "could not create the frame directory"
		done = true
	if dry: board.get_tree().process_frame.connect(_sample)
	else: RenderingServer.frame_post_draw.connect(_sample)

func stop() -> void:
	if dry: board.get_tree().process_frame.disconnect(_sample)
	else: RenderingServer.frame_post_draw.disconnect(_sample)

func _sample() -> void:
	if done or not is_instance_valid(board): return
	local_frame += 1
	var shown: Dictionary = board.get("presentation")
	var effect: Dictionary = shown.get("effect", {})
	var trail_effect: Dictionary = shown.get("strike_trail_effect", effect)
	var matching: bool = _matches(trail_effect)
	var impact: bool = _matches(effect)
	if matching: _observed_strike = true
	# A retained draw can linger after its effect descriptor is cleared.
	# A different attack descriptor always starts a separate observation.
	var lingering: bool = not dry and _observed_strike and trail_effect.is_empty()
	var progress: float = float(shown.get("effect_progress", 0.0))
	var trail_progress: float = float(shown.get("strike_trail_progress", progress))
	if not effect.is_empty() and not effect.get("preview", false): last_effect = effect
	var frame := {"frame": local_frame, "draw_frame": Engine.get_frames_drawn(),
		"matching": matching, "effect_progress": progress if impact else -1.0,
		"trail_progress": trail_progress if matching else -1.0,
		"impact": shown.get("impact_actor_keys", []), "submitted": _trail_painters(_collect_pixels) if matching or lingering else []}
	if not dry:
		var camera: Transform2D = board.get_global_transform_with_canvas()
		frame["canvas"] = [camera.origin.x, camera.origin.y, camera.x.x, camera.y.y]
	var target_tile: Vector2i = recipe["hero"] if recipe.has("intent") else recipe["tile"]
	if matching or _observed_strike:
		if not Steel.active(board, target_tile).is_empty():
			frame["submitted"].append({"shape": "steel floor crescent"})
		var target: Dictionary = Trail.target_body(board, target_tile)
		var knee_y: Variant = target.get("knee_y")
		if not dry:
			# Displacement can move a target away from the recipe tile on its
			# contact frame. Read the sampled cutoff from the actual painter.
			for painter: Dictionary in frame["submitted"]:
				if painter.get("knee_y") != null:
					knee_y = painter["knee_y"]
					break
		if knee_y != null:
			var screen: Transform2D = board.get_viewport().get_final_transform() * board.get_global_transform_with_canvas()
			frame["knee_y"] = (screen * Vector2(0, knee_y)).y
	frames.append(frame)
	var is_contact: bool = contact.is_empty() and impact and progress >= Fx.feedback_start_progress(effect) - 0.0001
	if is_contact:
		contact = _contact(effect)
		if not failure.is_empty():
			done = true
			return
		crop = _crop_center(contact)
		if not dry: contact["nearby_floor_tiles"] = _tile_geometry(crop)
	if not dry:
		if matching or not contact.is_empty(): frame["objects"] = _object_rects(shown)
		_capture_frame(frame, is_contact)
	if not contact.is_empty():
		var offset: int = local_frame - int(contact["contact_frame"])
		# Continue through the fade and feedback, including hit-stop holds.
		if offset >= POST_ROLL and not matching and frame["submitted"].is_empty(): done = true

func _matches(effect: Dictionary) -> bool:
	if effect.is_empty() or effect.get("preview", false): return false
	if recipe.has("intent"):
		return effect.get("actor_key") == "enemy_1" and effect.get("intent_id") == recipe["intent"] and effect.get("kind") in ["melee", "aoe"]
	if recipe.has("echo"): return effect.get("illusion_echo", false)
	return effect.get("protagonist_melee", false) and effect.get("protagonist_weapon_motion") == recipe["motion"] and effect.get("element", "none") == recipe["element"]

func _trail_painters(collect_pixels: bool = false) -> Array:
	var result: Array = []
	for layer: Control in board.call("_retained_render_layers"):
		var light: Node2D = layer.get("_strike_trail_layer")
		if not is_instance_valid(light) or (light.get("_batches") as Array).is_empty(): continue
		var resolved: Dictionary = layer.get("_enemy_strike_trail").resolved
		var batches: Array = light.get("_batches")
		if collect_pixels:
			var pixels: Node2D = light.get("_pixels")
			_pixel_packets.append({"batches": batches, "cells": pixels.transform.affine_inverse(),
				"screen": light.get_viewport().get_final_transform() * light.get_global_transform_with_canvas(),
				"grid": pixels.get("_grid"), "ramp": light.get("_ramp_id"),
				"frame": local_frame, "layer": str(layer.name)})
		result.append({"layer": str(layer.name), "revision": int(light.get("drawn_submission_revision")),
			"target_anchor": resolved.get("target_anchor", false), "kind": str(resolved.get("kind", "")),
			"shape": str(batches[0].get("shape", "")), "alpha": batches[0].get("alpha", 0.0),
			"visual_progress": resolved.get("visual_progress"), "knee_y": batches[0].get("knee_y")})
	return result

func _contact(effect: Dictionary) -> Dictionary:
	var state: Dictionary = board.get("combat_state")
	var source_key: String = "enemy_1" if recipe.has("intent") else "player"
	var target_key: String = "player" if recipe.has("intent") else "enemy_1"
	var source: Dictionary = _actor(state, source_key)
	if recipe.has("echo"):
		for illusion: Dictionary in state.get("illusions", []):
			if illusion["pos"] != effect["from"]: continue
			source_key = "illusion_%s" % illusion["id"]
			source = illusion.duplicate()
			source.merge({"type": "player", "key": source_key, "role": "illusion"}, true)
	var target: Dictionary = _actor(state, target_key)
	var delta: Vector2i = effect.get("action_direction", (target["pos"] as Vector2i) - (source["pos"] as Vector2i))
	if recipe.has("intent"):
		delta = preload("res://scripts/enemy_strike_points.gd").direction(effect, source, target["pos"])
	var renderer: Node = board.call("unit_cutout_renderer", source)
	var facing: Dictionary = Facing.direction_for_delta(delta)
	var has_rendered_facing: bool = not recipe.has("echo") and is_instance_valid(renderer)
	if has_rendered_facing:
		facing = {"facing": renderer.get("facing"), "mirrored": renderer.get("mirrored")}
	var source_rect: Rect2 = _body(source)
	var target_rect: Rect2 = _body(target)
	var kind: String = recipe.get("kind", "")
	if recipe.has("echo"): kind = "arc"
	elif recipe.has("motion"): kind = Trail.motion_settings(recipe["motion"])["kind"]
	var shown: Dictionary = board.get("presentation")
	var biome: String = shown.get("biome_id", "")
	if biome != recipe["biome"]:
		failure = "presented biome %s, expected %s" % [biome, recipe["biome"]]
	var row := {"strike_id": recipe["id"], "group": recipe["group"], "biome": biome,
		"actor_key": source_key, "attacker_id": recipe["enemy"] if recipe.has("intent") else source_key,
		"target_key": target_key, "kind": kind, "motion": recipe.get("motion", ""),
		"card": recipe.get("card", ""), "gear": recipe.get("gear", ""), "intent": recipe.get("intent", ""),
		"element": effect.get("element", "none"), "facing": facing["facing"], "mirror": "right" if facing["mirrored"] else "left",
		"facing_source": "rendered rig" if has_rendered_facing else "attack direction",
		"contact_frame": local_frame, "contact_draw_frame": Engine.get_frames_drawn() if not dry else -1,
		"attacker_rect": rect_json(source_rect), "target_rect": rect_json(target_rect),
		"target_tile": [target["pos"].x, target["pos"].y],
		"umbra": str(shown.get("umbra_stage", state.get("umbra", {}).get("stage", "clear"))), "illuminate": recipe.get("illuminate", ""),
		"reduced_motion": shown.get("reduced_motion", false), "expected_shared_trail": not recipe.get("reduced", false) and kind != "bespoke",
		"occluder": recipe.get("occluder", ""), "contact_painters": _trail_painters(),
		"enemy_result_loss": int(effect.get("amount", 0)) if effect.has("guardian_board_after")
			else int(effect.get("hp_loss", 0)) + int(effect.get("block_loss", 0)) + int(effect.get("stoneskin_loss", 0))}
	if recipe.has("occluder"): row["occluder_rect"] = rect_json(_body(_actor(state, recipe["occluder"])))
	if recipe.has("umbra") and row["umbra"] != recipe["umbra"]:
		failure = "expected %s Umbra, saw %s" % [recipe["umbra"], row["umbra"]]
	row["target_anchor"] = (row["contact_painters"] as Array).any(func(painter: Dictionary) -> bool: return painter["target_anchor"])
	if recipe["id"] == "cantor-streak" and not row["target_anchor"]:
		failure = "Storm Cantor contact did not resolve to the target anchor"
	row["object_rects"] = _object_rects(shown)
	row["hit_flash"] = shown.get("combat_feel_flash", {})
	return row

func _actor(state: Dictionary, key: String) -> Dictionary:
	var unit: Dictionary = (state["player"] as Dictionary).duplicate(false)
	if key == "player":
		unit.merge({"type": "player", "key": key, "role": "player"}, true)
		return unit
	for enemy: Dictionary in state["enemies"]:
		if key == "enemy_%d" % enemy["id"]:
			unit = enemy.duplicate(false)
			unit.merge({"key": key, "role": "enemy"}, true)
			return unit
	return {}

func _body(unit: Dictionary) -> Rect2:
	return board.get_global_transform_with_canvas() * Rect2(board.call("_unit_draw_rect", unit))

func _crop_center(row: Dictionary) -> Rect2i:
	var a: Array = row["attacker_rect"]
	var b: Array = row["target_rect"]
	var mid := (Vector2(a[0] + a[2] * 0.5, a[1] + a[3] * 0.5) + Vector2(b[0] + b[2] * 0.5, b[1] + b[3] * 0.5)) * 0.5
	var corner := Vector2i((mid - Vector2(CROP) * 0.5).round()).clamp(Vector2i.ZERO, SIZE - CROP)
	return Rect2i(corner, CROP)

func _tile_geometry(region: Rect2i) -> Array:
	var polygons: Array = []
	var screen: Transform2D = board.get_global_transform_with_canvas()
	for tile: Vector2i in board.call("_rendered_tiles_in_draw_order"):
		var diamond: PackedVector2Array = board.call("_tile_polygon", tile)
		if diamond.size() < 4: continue
		diamond.resize(4)
		var points: Array = []
		for point: Vector2 in diamond:
			point = screen * point
			points.append([point.x, point.y])
		var center: Vector2 = screen * Vector2(board.call("_tile_center", tile))
		if Rect2(region).grow(CROP.y * 0.25).has_point(center): polygons.append(points)
	return polygons

func _object_rects(shown: Dictionary) -> Dictionary:
	var bodies: Dictionary = {}
	for unit: Dictionary in board.call("_visible_units"):
		bodies[unit["key"]] = rect_json(_body(unit))
	var bars: Dictionary = {}
	var chips: Dictionary = {}
	var transform: Transform2D = board.get_global_transform_with_canvas()
	for entry: Dictionary in board.get("_hud_layout_entries_cache"):
		var key: String = entry.get("actor_key", "")
		var bar: Rect2 = entry.get("health_rect", Rect2())
		var chip: Rect2 = entry.get("layout", {}).get("intent_rect", Rect2())
		if bar.has_area(): bars[key] = rect_json(transform * bar)
		if chip.has_area(): chips[key] = rect_json(transform * chip)
	var badges: Array = shown.get("threats_at_rest", {}).get("badges", [])
	if not badges.is_empty():
		for badge: Dictionary in IntentBadges.layouts(board, badges):
			chips[str(badge["key"])] = rect_json(transform * Rect2(badge["rect"]))
	var effects: Control = board.get("_effects_render_layer")
	var numbers: Array = []
	if is_instance_valid(effects):
		for popup: Dictionary in effects.get("_floating_text_last_layout"):
			if not popup.has("origin") or not FloatText.is_damage_entry(popup.get("entry", {})): continue
			var box: Rect2 = popup.get("natural_rect", Rect2())
			if not box.has_area(): continue
			var origin: Vector2 = popup["origin"]
			var layout_offset: Vector2 = popup.get("layout_offset", Vector2.ZERO)
			var placed := Rect2(origin + layout_offset, box.size * float(popup.get("font_scale", 1.0)))
			numbers.append(rect_json(transform * placed))
	return {"bodies": bodies, "health_bars": bars, "intent_chips": chips,
		"damage_numbers": numbers, "flash_actor_keys": shown.get("combat_feel_flash_actor_keys", [])}

func _capture_frame(frame: Dictionary, is_contact: bool) -> void:
	var offset: int = local_frame - int(contact.get("contact_frame", local_frame))
	if not contact.is_empty() and offset > LAST_OFFSET and frame["submitted"].is_empty() and not recipe.get("reduced", false): return
	var image: Image = board.get_tree().root.get_texture().get_image()
	if image == null or image.get_size() != SIZE:
		failure = "native root framebuffer is not 1920x1080"
		done = true
		return
	if contact.is_empty():
		pending.append({"frame": frame, "image": image})
		# Keep the lead plus any earlier frame that submitted a trail. Blank
		# lead-in frames cannot contribute to a visibility measurement.
		while pending.size() > -FIRST_OFFSET:
			var oldest: Dictionary = pending[0]["frame"]
			if not oldest["submitted"].is_empty(): break
			pending.pop_front()
		return
	if is_contact:
		if mode == Comparison.FULL:
			var path: String = directory.path_join(recipe["id"] + "-contact.png")
			if image.save_png(path) != OK:
				failure = "could not save contact frame"
				done = true
				return
			print(path)
		for earlier: Dictionary in pending:
			_save_crop(earlier["image"], earlier["frame"])
		pending.clear()
	_save_crop(image, frame)

func _save_crop(image: Image, frame: Dictionary) -> void:
	var offset: int = int(frame["frame"]) - int(contact["contact_frame"])
	var filename: String = "frame-%+04d.png" % offset
	var path: String = directory.path_join(filename)
	if image.get_region(crop).save_png(path) != OK:
		failure = "could not save crop at offset %d" % offset
		done = true
	else:
		frame["image"] = path.trim_prefix(output + "/")

func finish() -> Dictionary:
	if contact.is_empty(): return {}
	if int(contact["contact_frame"]) < -FIRST_OFFSET:
		failure = "contact did not have the requested six-frame lead"
		return {}
	var first: Variant = null
	var last: Variant = null
	for frame: Dictionary in frames:
		if frame["submitted"].is_empty(): continue
		if first == null: first = frame["frame"]
		last = frame["frame"]
	var id: String = recipe["id"]
	if _collect_pixels:
		var packets := FileAccess.open(output.path_join(id + "-pixels.bin"), FileAccess.WRITE)
		if packets == null:
			failure = "could not write the pixel corpus"
			return {}
		packets.store_var(_pixel_packets)
		packets.close()
	contact.merge({"crop_box": rect_json(Rect2(crop)), "first_submitted_frame": first, "last_submitted_frame": last,
		"first_draw_frame": null, "last_draw_frame": null, "frames": frames,
		"contact_image": "" if dry else "%s/%s-contact.png" % [id, id],
		"strip_image": "" if dry else "%s/strip.png" % id})
	var samples: Array[int]
	for offset: int in range(FIRST_OFFSET, LAST_OFFSET + 1, STRIP_STEP):
		samples.append(int(contact["contact_frame"]) + offset)
	contact["strip_frames"] = samples
	return contact

static func rect_json(rect: Rect2) -> Array:
	return [rect.position.x, rect.position.y, rect.size.x, rect.size.y]

static func write_json(path: String, value: Variant) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(value, "\t"))
	return true
