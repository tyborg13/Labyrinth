extends RefCounted

const FPS := 60
const SIZE := Vector2i(1920, 1080)
const FIXTURE_ROOT := "res://tools/fel01/fixtures"
const HAND_SIZES := [3, 5, 7, 10]
const BASIC := ["sweep", "select-aim", "drag", "untargeted"]
const DRY_FIGHT := "02"
const DRY_SIZE := 7
const FIXTURES := {
	"02": "02-s0-seed12-0-1_3-t7",
	"05": "05-s2-seed1-2-9_-7-t2",
	"07": "07-s4-seed1-4-19_-19-t4",
	"12": "12-s1-seed1-1-7_-3-t3",
}
# Each size takes a prefix. Attack, self and area are present even at size three.
const DECK_PREFIXES := {
	"02": ["dull_bolt", "patch_up", "whirlwind_slash", "shadow_step", "guarded_step", "quick_stab", "hamstring_shot", "brace", "waning_pulse", "bloody_lunge"],
	"05": ["dull_bolt", "patch_up", "whirlwind_slash", "quick_stab", "guarded_step", "waning_pulse", "sidestep_slash", "brace", "hamstring_shot", "shadow_step"],
	"07": ["dull_bolt", "patch_up", "whirlwind_slash", "quick_stab", "guarded_step", "brace", "sidestep_slash", "pale_spark", "hamstring_shot", "shadow_step"],
	"12": ["pale_spark", "patch_up", "whirlwind_slash", "shadow_step", "quick_stab", "guarded_step", "waning_pulse", "brace", "hamstring_shot", "dull_bolt"],
}
const GREYED_PASS_COUNT_02 := 2
const GREYED_WALK_07 := Vector2i(2, 3)
const TODO_DESIGN_GREYED_CARD_FIGHT_02 := "No greyed card was observed after the planned two-Pass setup."


static func matrix() -> Array[Dictionary]:
	var cases: Array[Dictionary]
	for fight: String in FIXTURES:
		for size: int in HAND_SIZES:
			var interactions: Array[String]
			interactions.assign(BASIC)
			if size in [5, 10]: interactions.append("turn-edges")
			if size == 7: interactions.append("controller")
			for interaction: String in interactions:
				cases.append({"fight": fight, "fixture": FIXTURES[fight], "size": size, "interaction": interaction})
	return cases


static func hand_for(fight: String, size: int, original: Array) -> Array[String]:
	var cards: Array[String]
	cards.assign(original if original.size() == size else DECK_PREFIXES[fight].slice(0, size))
	return cards
