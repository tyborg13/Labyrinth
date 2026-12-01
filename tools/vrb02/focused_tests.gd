extends SceneTree

const SUITES := [
	"pre_battle_ui", "tooltip_consistency", "glossary_coverage", "card_pool_overhaul",
	"card_mechanics_surfaces", "card_playability_summary", "card_keywords_w3",
	"illusion_terrain", "fix_03", "dragon_feedback1", "enemy_intent_compass",
	"maneuver", "card_keywords", "relic_u8", "battlefield_rules",
]
var _suite: String
var _checks: int
var _failures: int


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var requested: PackedStringArray = OS.get_cmdline_user_args()
	var total: int = 0
	for name: String in SUITES:
		if not requested.is_empty() and not requested.has(name):
			continue
		_suite = name
		_checks = 0
		_failures = 0
		var suite: Script = load("res://tests/suites/%s_suite.gd" % name)
		await suite.run(_expect)
		total += _failures
		print("VRB02 FOCUSED %s checks=%d failures=%d" % [name, _checks, _failures])
	quit(0 if total == 0 else 1)


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		print("VRB02 FOCUSED FAILURE %s %s" % [_suite, message])
