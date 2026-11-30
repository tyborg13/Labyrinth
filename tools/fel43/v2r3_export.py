"""Run the export-smoke bootstrap with an additional packed CPU-image census."""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import export_smoke

PROBE = '''
func _cpu_images() -> void:
	var alpha: Script = load("res://scripts/board_occlusion_alpha.gd")
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://cel_look_variants/manifest.json"))
	var paths: Array = manifest["files"].keys()
	paths.sort()
	var covered: int
	var with_raw: int
	var import_fallbacks: PackedStringArray
	for relative: String in paths:
		if not relative.begins_with("assets/units/"): continue
		var path: String = "res://" + relative
		var image: Image = alpha.SourceImages.decode(path)
		if image == null or image.is_empty():
			push_error("EXPORT_SMOKE missing CPU unit image " + path)
			failures += 1
			continue
		covered += 1
		if FileAccess.file_exists(path): with_raw += 1
		elif ResourceLoader.exists(path) and alpha.SourceImages.decode(path, true) == null:
			import_fallbacks.append(path)
	var loader: Script = load("res://scripts/asset_loader.gd")
	var hero: Texture2D = loader.load_texture_source_first("res://assets/units/protagonist_cutout/rear/head.png")
	var reference: Image = hero.get_image()
	var cpu: Image = alpha.cpu_texture_source(hero)
	if cpu == null or cpu.get_data() != reference.get_data():
		push_error("EXPORT_SMOKE exported hero source differs from the renderer texture")
		failures += 1
	for path: String in import_fallbacks: print("FEL43 EXPORT_OFF_FALLBACK " + path)
	print("FEL43 EXPORT_CPU unit_paths=%d raw=%d off_import_fallbacks=%d failures=%d" %
		[covered, with_raw, import_fallbacks.size(), failures])
'''

export_smoke.TASK_ID = "fel-43"
marker = chr(9) + 'print("EXPORT_SMOKE_LOADED'
export_smoke.PACK_PROBE = export_smoke.PACK_PROBE.replace(marker, chr(9) + "_cpu_images()" + chr(10) + marker, 1) + PROBE

if __name__ == "__main__":
    raise SystemExit(export_smoke.main())
