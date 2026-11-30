extends SceneTree
## Install only the regenerated Noctyrax entries over an exact release cache.

const Cache = preload("res://scripts/unit_shadow_cache_resource.gd")
const RESTS := ["res://assets/units/noctyrax_cutout/front/rest.png",
	"res://assets/units/noctyrax_cutout/rear/rest.png"]
const OUTPUT := "res://assets/generated/unit_shadow_cache.res"

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 2:
		_fail("expected release and generated cache paths")
		return
	var release: Cache = load(args[0]) as Cache
	var generated: Cache = load(args[1]) as Cache
	if release == null or generated == null or generated.schema_version != release.schema_version or generated.extraction_signature != release.extraction_signature:
		_fail("could not load compatible caches")
		return
	var merged: Cache = release.duplicate(true) as Cache
	for path: String in RESTS:
		if not generated.entries.has(path) or str(generated.source_sha256.get(path, "")) != FileAccess.get_sha256(path):
			_fail("missing generated entry or incorrect source fingerprint for " + path)
			return
		merged.entries[path] = generated.entries[path]
		merged.source_sha256[path] = generated.source_sha256[path]
	if ResourceSaver.save(merged, OUTPUT, ResourceSaver.FLAG_COMPRESS) != OK:
		_fail("could not write rebuilt cache")
		return

	var recorded: Cache = ResourceLoader.load(OUTPUT, "", ResourceLoader.CACHE_MODE_IGNORE) as Cache
	if recorded == null or recorded.schema_version != release.schema_version or recorded.extraction_signature != release.extraction_signature:
		_fail("rebuilt cache header differs from release")
		return
	var others: int = 0
	for key: String in release.entries:
		if key not in RESTS and recorded.entries.has(key) and var_to_bytes(recorded.entries[key]) == var_to_bytes(release.entries[key]):
			others += 1
	for source: String in release.source_sha256:
		if source not in RESTS and recorded.source_sha256.get(source) != release.source_sha256[source]:
			_fail("release source fingerprint differs: " + source)
			return
	for path: String in RESTS:
		if var_to_bytes(recorded.entries.get(path)) != var_to_bytes(generated.entries[path]) or recorded.source_sha256.get(path) != generated.source_sha256[path]:
			_fail("rebuilt entry differs from generator output: " + path)
			return
	var count: int = release.entries.size()
	for path: String in RESTS:
		count -= int(release.entries.has(path))
	if others != count or recorded.entries.size() != count + RESTS.size() or recorded.source_sha256.size() != merged.source_sha256.size():
		_fail("release entry inventory differs")
		return
	print("DRR23 SHADOW entries=%d noctyrax=REBUILT others_identical=%d/%d PASS" % [recorded.entries.size(), others, count])
	quit()

func _fail(message: String) -> void:
	push_error("DRR23 SHADOW FAIL: " + message)
	quit(1)
