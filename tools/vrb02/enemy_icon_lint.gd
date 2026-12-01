extends "res://tools/vrb02/probe.gd"
## The board, compact badge, inspection and Grimoire resolvers must all reject
## old action art. Actual painted board markers have a separate identity.
const RETIRED_ART: Dictionary = {
	"surface": "surface", "surface_consume": "surface_consume",
	"surface_relocate": "surface_relocate", "retreat": "retreat",
	"consume": "consume", "cleanse": "cleanse", "skate": "skate",
	"fireproof": "fireproof", "surface_convert": "surface_convert",
	"all_enemies": "all_enemies", "illusion_swap": "illusion_swap",
	"health_cost": "health_cost", "lightning_strikes": "lightning_strikes",
	"raise_terrain": "raise_terrain", "terrain_burst": "terrain_burst",
	"cinder_marks": "cinder_marks", "detonate_cinders": "detonate_cinders",
	"gale_force": "gale_force", "guard_ally": "guard_ally", "heal_ally": "heal_ally",
	"turns": "turns", "detonate": "detonate", "discharge": "discharge",
	"shatter_illusion": "shatter_illusion", "quicken": "quicken", "next_attack": "next_attack",
}
var _rejected: Dictionary = {}


func _run() -> void:
	_enemies()
	for id: String in _rejected:
		print("FAIL: retired enemy art ", id)
	print("VRB02 ENEMY ART %s intents=%d" % ["PASS" if _rejected.is_empty() else "FAIL", _counts["intents"]])
	quit(0 if _rejected.is_empty() else 1)


func _icon(surface: String, id: String, key: String) -> void:
	var path: String = key if key.begins_with("res://") else Icons.icon_path(key)
	var filename: String = path.get_file().get_basename()
	# These two filenames are the explicitly reassigned paintings.
	if (filename == "raise_terrain" and key in ["outcrop", path]) or (filename == "consume" and key in ["item", path]):
		return
	if RETIRED_ART.has(key) or RETIRED_ART.has(filename):
		_rejected["%s %s %s" % [surface, id, key]] = true
