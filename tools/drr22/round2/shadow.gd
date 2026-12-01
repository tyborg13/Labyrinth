extends SceneTree
## Replace only Vaeloryx's entries in the release cache using generator output.

const Cache = preload("res://scripts/unit_shadow_cache_resource.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3:
		_fail("Supply release, generated and destination cache paths")
		return
	var release: Cache = load(args[0]) as Cache
	var generated: Cache = load(args[1]) as Cache
	if release == null or generated == null or release.schema_version != generated.schema_version or release.extraction_signature != generated.extraction_signature:
		_fail("Both caches must use the same schema and extraction signature")
		return
	var merged := Cache.new()
	merged.schema_version = release.schema_version
	merged.extraction_signature = release.extraction_signature
	merged.entries = _replace_vaeloryx(release.entries, generated.entries)
	merged.source_sha256 = _replace_vaeloryx(release.source_sha256, generated.source_sha256)
	for facing: String in ["front", "rear"]:
		var rest := "res://assets/units/vaeloryx_cutout/%s/rest.png" % facing
		if not merged.entries.has(rest) or merged.source_sha256.get(rest) != FileAccess.get_sha256(rest):
			_fail("Missing current Vaeloryx " + facing + " shadow")
			return
	if ResourceSaver.save(merged, args[2], ResourceSaver.FLAG_COMPRESS) != OK:
		_fail("Could not save the merged cache")
		return
	var written: Cache = ResourceLoader.load(args[2], "", ResourceLoader.CACHE_MODE_IGNORE) as Cache
	var expected_other := _filter(release.entries, false)
	var other := _filter(written.entries, false)
	if (other != expected_other or _filter(written.source_sha256, false) != _filter(release.source_sha256, false)
			or _filter(written.entries, true) != _filter(generated.entries, true)
			or _filter(written.source_sha256, true) != _filter(generated.source_sha256, true)):
		_fail("Read-back differs from the release or regenerated entries")
		return
	print("DRR22 SHADOW entries=%d vaeloryx=REBUILT others_identical=%d/%d PASS" % [
		written.entries.size(), other.size(), expected_other.size()])
	quit()

func _filter(rows: Dictionary, vaeloryx: bool) -> Dictionary:
	var result: Dictionary = {}
	for path: String in rows:
		if ("/vaeloryx_cutout/" in path or path.begins_with("res://assets/art/enemies/vaeloryx")) == vaeloryx:
			result[path] = rows[path]
	return result

func _replace_vaeloryx(old: Dictionary, rebuilt: Dictionary) -> Dictionary:
	var result := _filter(old, false)
	result.merge(_filter(rebuilt, true))
	return result

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
