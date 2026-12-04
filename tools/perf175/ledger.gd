extends RefCounted
## Instrumented only in the disposable timing project. Spans are inclusive.
static var active: bool
static var pending: Array[Dictionary]
static var builds: Array[Dictionary]
static var trigger: Dictionary
static var last_keys: Dictionary

class Scope:
	extends RefCounted
	var row: Dictionary
	var target: Array[Dictionary]

	func _init(rows: Array[Dictionary], name: String, site: String) -> void:
		target = rows
		row = {"name": name, "site": site, "start_us": Time.get_ticks_usec()}

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			row["us"] = Time.get_ticks_usec() - int(row["start_us"])
			target.append(row)

static func begin(label: String, site: String) -> RefCounted:
	return Scope.new(pending, label, site) if active else null

static func upload(image: Image, site: String) -> ImageTexture:
	var scope := begin("ImageTexture.create_from_image", site)
	return ImageTexture.create_from_image(image)

static func note_trigger(room: Variant, presentation: Dictionary, site: String) -> void:
	if not active: return
	trigger = {"room": str(room), "door": presentation.get("door_opening", {}).get("frame", -1), "site": site}

static func note_build(room: Variant, assets: Dictionary) -> void:
	# Keep signatures across unmeasured setup and measured intervals. Describe
	# deltas only during a case, without retaining references to the asset keys.
	var keys: Dictionary = {}
	for key: Array in assets:
		var asset: Dictionary = assets[key]
		var label: String
		if asset.has("kind"):
			label = str(key)
		else:
			var texture: Texture2D = asset["texture"]
			label = "%s size=%s region=%s" % [texture.resource_path, texture.get_size(), asset["region"]]
			if texture.resource_path.is_empty():
				label = "%s id=%d" % [label, texture.get_instance_id()]
		keys[label] = true
	if active:
		var row: Dictionary = trigger.duplicate()
		row.merge({"room": str(room), "start_us": Time.get_ticks_usec(),
			"added": _difference(keys, last_keys), "removed": _difference(last_keys, keys),
			"asset_count": keys.size(), "order_changed": keys.keys() != last_keys.keys()}, true)
		builds.append(row)
	last_keys = keys

static func _difference(keys: Dictionary, previous: Dictionary) -> Array:
	return keys.keys().filter(func(key: String) -> bool: return not previous.has(key))

static func drain() -> Dictionary:
	var result: Dictionary = {"spans": pending.duplicate(), "builds": builds.duplicate()}
	pending.clear()
	builds.clear()
	return result
