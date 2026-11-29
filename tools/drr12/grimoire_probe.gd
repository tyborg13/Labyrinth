extends SceneTree

const Grimoire = preload("res://scripts/grimoire_panel.gd")
const CelLook = preload("res://scripts/cel_look.gd")
const Data = preload("res://scripts/game_data.gd")

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var before: Script = load(args[0]) as Script if args.size() in [1, 2] else null
	if before == null:
		push_error("Supply the baseline grimoire_panel.gd")
		quit(1)
		return
	if args.size() == 2:
		_use_available_variants(args[1])
	var needs_alias: bool = CelLook.mode != "off"
	var compared: int = 0
	for id: String in Data.enemies():
		var entry: Dictionary = {"enemy_id": id}
		var source: String = str(Data.enemy_def(id).get("art_path", ""))
		if source.is_empty():
			continue
		var old: Texture2D = before.entry_icon(entry, Callable())
		var current: Texture2D = Grimoire.entry_icon(entry, Callable())
		if not _identical(old, current):
			push_error("Grimoire pixels or source metadata changed: " + id)
			quit(1)
			return
		if id == "vyraketh" and needs_alias:
			var alias: String = CelLook.variant_path(source + ".grimoire")
			var expected := Image.new()
			if alias.is_empty() or expected.load_png_from_buffer(FileAccess.get_file_as_bytes(alias)) != OK \
					or not _same_pixels(current.get_image(), expected):
				push_error("Grimoire did not use the generated alias")
				quit(1)
				return
		compared += 1
	print("DRR12 GRIMOIRE vyraketh identical=1 mode=%s catalog_entries=%d" % [CelLook.mode, compared])
	quit()


func _use_available_variants(inventory_path: String) -> void:
	# The probe can exercise the actual generated celpng before the full
	# generated manifest is available. Keep these assignments inside the probe.
	var inventory: Array = JSON.parse_string(FileAccess.get_file_as_string(inventory_path))
	for entry: Dictionary in inventory[0]:
		var path: String = entry["path"]
		if FileAccess.file_exists("res://cel_look_variants/" + path + ".celpng"):
			CelLook._files[path] = entry["scope"]


func _identical(old: Texture2D, current: Texture2D) -> bool:
	if old == null or current == null:
		return old == current
	return old.get_meta("asset_source_path", "") == current.get_meta("asset_source_path", "") \
		and _same_pixels(old.get_image(), current.get_image())


func _same_pixels(a: Image, b: Image) -> bool:
	if a == null or b == null:
		return false
	a.convert(Image.FORMAT_RGBA8)
	b.convert(Image.FORMAT_RGBA8)
	return a.get_size() == b.get_size() and a.get_data() == b.get_data()
