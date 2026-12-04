extends RefCounted
## The optional first-run window starts after the release preparation join.
## The normal loading queue and its spend never borrow from this allowance.

const Warm = preload("res://scripts/canvas_pipeline_prewarm.gd")
const Recipes = preload("res://scripts/canvas_pipeline_recipes.gd")
const Sample = preload("res://scripts/canvas_pipeline_sample.gd")
const EXTRA_COVER_USEC := 1500000
const RECEIPT_PATH := "user://canvas_first_run_prewarm.cfg"
const CANVAS_SHADER_CACHE := "user://shader_cache/CanvasShaderRD"
const HEADLESS_PROOF_META := &"labyrinth_first_run_canvas_headless_proof"
const ATTEMPTED_META := &"labyrinth_first_run_canvas_attempted"

static func plan(source: Viewport, warmed: Dictionary, cached: bool) -> Array[Dictionary]:
	var ready: Array[Dictionary]
	if cached: return ready
	var remaining := EXTRA_COVER_USEC - Warm.DEADLINE_FRAME_GUARD_USEC
	var failed: Dictionary = source.get_meta(Warm.FAILED_META, {})
	for recipe: Dictionary in Recipes.first_run_recipes():
		if recipe.get("smoothing_off", false) and not Warm.uses_portrait_coverage(source): continue
		var key := Warm._key(source, recipe)
		if warmed.has(key): continue
		if recipe["draw"] == "masked_exit" and _exit_is_warmed(source, warmed): continue
		var estimate := Recipes.first_run_usec(recipe)
		if estimate <= 0 or estimate > remaining or estimate > Warm.MAX_ATOMIC_DRAW_USEC: break
		if int(failed.get(key, 0)) >= 2 or not Sample.dependencies_cached(recipe): break
		ready.append(recipe)
		remaining -= estimate
	return ready

static func prepare_for(owner: Node, allowed: Callable, alive: Callable) -> int:
	var tree := owner.get_tree()
	var root := tree.root
	var headless := DisplayServer.get_name() == "headless"
	if root.has_meta(ATTEMPTED_META) or (headless and not root.has_meta(HEADLESS_PROOF_META)): return 0
	if RenderingServer.get_current_rendering_method() == "gl_compatibility" and not headless: return 0
	var started := Time.get_ticks_usec()
	var source := owner.get_viewport()
	var profile := _profile(source)
	root.set_meta(ATTEMPTED_META, true)
	if _cache_receipt_is_current(profile): return 0
	var warmed: Dictionary = source.get_meta(Warm.WARMED_META, {})
	var recipes := plan(source, warmed, false)
	if recipes.is_empty(): return 0
	var cache_before := _canvas_cache_files()
	var deadline := started + EXTRA_COVER_USEC
	Warm.start(owner, Recipes.Phase.FIRST_RUN_COVER, false, allowed, "", "", Callable(), recipes, deadline)
	while Time.get_ticks_usec() < deadline and owner.has_node(Warm.NODE_NAME):
		await tree.process_frame
		if not bool(alive.call()): return 0
	Warm.stop(owner)
	if not headless and _completed_all(source, recipes):
		_save_cache_receipt(profile, cache_before)
	return Time.get_ticks_usec() - started

static func _exit_is_warmed(source: Viewport, warmed: Dictionary) -> bool:
	for name: String in Recipes.FIRST_RUN_EXIT_COMPONENTS:
		if not warmed.has(Warm._key(source, {"name": name})): return false
	return true

static func _completed_all(source: Viewport, recipes: Array[Dictionary]) -> bool:
	# A window cut short writes no receipt, so the next first New Run finishes it.
	var warmed: Dictionary = source.get_meta(Warm.WARMED_META, {})
	for recipe: Dictionary in recipes:
		if not warmed.has(Warm._key(source, recipe)): return false
	return true

static func _profile(source: Viewport) -> String:
	var executable := OS.get_executable_path()
	var values: Array = [Engine.get_version_info().get("hash"), RenderingServer.get_current_rendering_method(),
		RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name(),
		RenderingServer.get_video_adapter_api_version(), ProjectSettings.get_setting("application/config/version", ""),
		FileAccess.get_modified_time(executable), Recipes.cost_data().get("first_run_estimates")]
	for directory: String in [executable.get_base_dir(), executable.get_base_dir().path_join("../Resources")]:
		for file: String in DirAccess.get_files_at(directory):
			if file.get_extension() == "pck":
				values.append([file, FileAccess.get_modified_time(directory.path_join(file))])
	for recipe: Dictionary in Recipes.first_run_recipes():
		values.append(Warm._key(source, recipe))
		for path: String in Sample.dependencies(recipe):
			if FileAccess.file_exists(path): values.append(FileAccess.get_modified_time(path))
	for path: String in ["res://scripts/combat_pacing.gd", "res://scripts/canvas_pipeline_geometry.gd"]:
		if FileAccess.file_exists(path): values.append(FileAccess.get_modified_time(path))
	return JSON.stringify(values).sha256_text()

static func _canvas_cache_files() -> Dictionary:
	var files: Dictionary
	if not DirAccess.dir_exists_absolute(CANVAS_SHADER_CACHE): return files
	for group: String in DirAccess.get_directories_at(CANVAS_SHADER_CACHE):
		for file: String in DirAccess.get_files_at(CANVAS_SHADER_CACHE.path_join(group)):
			if file.get_extension() == "cache":
				var path := CANVAS_SHADER_CACHE.path_join(group).path_join(file)
				files[path] = FileAccess.get_modified_time(path)
	return files

static func _cache_receipt_is_current(profile: String) -> bool:
	var receipt := ConfigFile.new()
	if receipt.load(RECEIPT_PATH) != OK or not receipt.has_section_key("canvas", profile): return false
	var files: Variant = receipt.get_value("canvas", profile)
	if not files is Dictionary or files.is_empty(): return false
	for path: String in files:
		if not path.begins_with(CANVAS_SHADER_CACHE + "/") or not FileAccess.file_exists(path): return false
		if FileAccess.get_modified_time(path) != files[path]: return false
	return true

static func _save_cache_receipt(profile: String, previous: Dictionary) -> void:
	# Godot does not expose per-key PSO cache queries. Witness the persisted
	# CanvasShaderRD artifacts written during the private first-run draws.
	var files := _canvas_cache_files()
	var written := files.duplicate()
	for path: String in files.keys():
		if previous.get(path) == files[path]: written.erase(path)
	# Already cached: nothing new was written, so witness the whole cache instead.
	if written.is_empty(): written = files
	if written.is_empty(): return
	files = written
	var receipt := ConfigFile.new()
	receipt.set_value("canvas", profile, files)
	receipt.save(RECEIPT_PATH)
