extends RefCounted
## Diagnostic sheet only. The lineup paints from the original cell textures.
const Fx = preload("res://scripts/dragon_body_fx/layer.gd")
const Painting = preload("res://tools/dfx03/showcase/painting.gd")
const Source = preload("res://scripts/dragon_body_fx/source.gd")
const Surface = preload("res://scripts/dragon_body_fx/surface.gd")
const Pools = preload("res://scripts/dragon_body_fx/pools.gd")
const KEY_INK := Color.MAGENTA
const POOL_INKS: Dictionary = {
	"key": Color("#ffd44d"),
	"upper_edge": Color("#47d6f4"),
	"lower_edge": Color("#ff9447"),
	"inside": Color("#77e088"),
	"key+upper_edge": Color("#f8ef78"),
}
const COVERAGE_LIMIT: float = 0.4

static func write(out: String, config: Dictionary, paintings: Dictionary) -> bool:
	var side: int = config["cell"]
	var scale: int = config["screen_px_per_art_px"]
	var background := Color(config["background"])
	var report: Dictionary
	var columns: int = 2
	var rows: Array[Array]
	for dragon: String in config["order"]:
		var painting: Painting = paintings[dragon]
		var fx: Fx = painting.fx
		var surface: Surface = fx.frames["front"]["surfaces"][0]
		var part: Source.Part = surface.part
		var flat: Image = _flat_cell(out.path_join("cells/" + dragon + ".png"), background, side)
		var dark: Image = _darken(flat)
		var body: int = _body_pixels(part)
		if body == 0: return false
		var key: Dictionary = _counts(part.keys.size(), part.keys.size(), body)
		key["panel"] = 2
		var glow: Dictionary = fx.definition_data.get("glow", {})
		key["visible_glow"] = Source.shows_glow(glow)
		var panels: Array[Image] = [flat, _overlay(dark, part, part.keys, KEY_INK, scale)]
		var pools: Dictionary
		var choices: Array[Pools] = fx.frames["front"]["pools"]
		for index: int in fx.systems.size():
			var system: Fx.ParticleSystem = fx.systems[index]
			pools[system.config["name"]] = _pools(system.config, choices[index], panels, dark, part, body, scale)
		report[dragon] = {"row": rows.size() + 1, "body": body, "key": key, "pools": pools, "seed": fx.rng.seed}
		rows.append(panels)
		columns = maxi(columns, panels.size())
		print("DFX-03 SHOWCASE KEY %s %s" % [dragon, JSON.stringify(report[dragon])])
	var sheet := Image.create_empty(columns * side, rows.size() * side, false, Image.FORMAT_RGBA8)
	sheet.fill(background)
	for row: int in rows.size():
		for column: int in rows[row].size():
			sheet.blit_rect(rows[row][column], Rect2i(0, 0, side, side), Vector2i(column, row) * side)
	var sheet_path: String = out.path_join("key_sheet.png")
	if sheet.save_png(sheet_path) != OK: return false
	print(sheet_path)
	var path: String = out.path_join("key_report.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(report, "\t"))
	var status: Error = file.get_error()
	file.close()
	print(path)
	return status == OK

static func _pools(config: Dictionary, pools: Pools, panels: Array[Image], dark: Image, part: Source.Part, body: int, scale: int) -> Dictionary:
	var source: Dictionary = config.get("source", {"inside": 1.0} if config["type"] == "arc" else {})
	var combined: bool = str(source.get("key")) == "by_count" or str(source.get("upper_edge")) == "by_count"
	var by_name: Dictionary = {"key": pools.key, "upper_edge": pools.edge, "lower_edge": pools.lower_edge, "inside": pools.inside}
	var report: Dictionary
	for name: String in by_name:
		var joined: bool = combined and name == "key"
		if (combined and name == "upper_edge") or (not source.has(name) and not joined): continue
		var label: String = "key+upper_edge" if joined else name
		var unique: Dictionary
		var entries: int = 0
		for pool: Pools.Pool in by_name[name]:
			entries += pool.cells.size()
			for index: int in pool.cells: unique[index] = true
		var ink: Color = POOL_INKS[label]
		var cells := PackedInt32Array(unique.keys())
		report[label] = _counts(entries, cells.size(), body)
		report[label].merge({"panel": panels.size() + 1, "color": "#" + ink.to_html(false)})
		if joined:
			var keyed: int = part.spawn_keys.size() if source.has("key") else 0
			report[label]["component_entries"] = {"key": keyed, "upper_edge": entries - keyed}
		panels.append(_overlay(dark, part, cells, ink, scale))
	return report

static func _counts(entries: int, unique: int, body: int) -> Dictionary:
	var share: float = float(unique) / body
	var flag: String = "empty" if entries == 0 else "over 40%" if share > COVERAGE_LIMIT else ""
	return {"entries": entries, "cells": unique, "body_share": share, "flag": flag}

static func _body_pixels(part: Source.Part) -> int:
	var image: Image = Source.original_image(part.path)
	image.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = image.get_data()
	var count: int = 0
	for index: int in range(3, data.size(), 4):
		if data[index] > Source.OPAQUE_ALPHA_BYTE: count += 1
	return count

static func _flat_cell(path: String, background: Color, side: int) -> Image:
	var image: Image = Image.load_from_file(path)
	image.convert(Image.FORMAT_RGBA8)
	var flat := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	flat.fill(background)
	flat.blend_rect(image, Rect2i(0, 0, side, side), Vector2i.ZERO)
	return flat

static func _darken(image: Image) -> Image:
	var data: PackedByteArray = image.get_data()
	@warning_ignore("integer_division")
	for offset: int in range(0, data.size(), 4):
		data[offset] = data[offset] / 2
		data[offset + 1] = data[offset + 1] / 2
		data[offset + 2] = data[offset + 2] / 2
	return Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data)

static func _overlay(dark: Image, part: Source.Part, cells: PackedInt32Array, ink: Color, scale: int) -> Image:
	var image: Image = dark.duplicate()
	for index: int in cells:
		image.fill_rect(Rect2i(part.cell(index) * scale, Vector2i.ONE * scale), ink)
	return image
