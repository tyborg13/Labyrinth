extends SceneTree

const Dragon = preload("res://scripts/dragon_presentation.gd")
const Faces = preload("res://scripts/card_face_spec.gd")

var _checks: int = 0
var _failures: int = 0

func _initialize() -> void:
	_check_wind_attribution("razor_dive", "aoe", "dive")
	_check_wind_attribution("hollow_gale", "aoe", "gale")
	_check_wind_attribution("eye_of_storm", "aoe", "gale")
	_check_wind_attribution("skyhook", "ranged", "pull")

	var spec := {"sentence": [{"term": "item", "word": "", "number": null}]}
	_expect(Faces.validate("qa167_item", spec).is_empty(), "registered icon-only term")
	spec.sentence[0].term = "qa167_missing_icon"
	_expect(not Faces.validate("qa167_item", spec).is_empty(), "unregistered blank term")
	spec.sentence[0] = {"term": "item", "word": ""}
	_expect(not Faces.validate("qa167_item", spec).is_empty(), "icon-only term still needs its number field")

	print("QA167 FOCUSED: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)

func _check_wind_attribution(intent: String, kind: String, clip: String) -> void:
	var attack := {"enemy_type": "vaeloryx", "intent_id": intent, "kind": kind, "action_type": kind}
	var gust := {"enemy_type": "vaeloryx", "intent_id": intent, "kind": "push", "action_type": "wind_push"}
	_expect(Dragon.clip(attack) == clip, intent + " keeps its attack clip")
	_expect(Dragon.profile(gust).is_empty(), intent + " attribution does not replay the attack during Gust")

func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error(label)
