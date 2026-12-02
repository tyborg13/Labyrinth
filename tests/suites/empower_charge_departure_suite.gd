extends RefCounted

# Live Quick Wits must distinguish a surviving identical card from a fresh draw.
const CARD: String = "kwtest_empower_time"
const FILLER: String = "kwtest_filler"
const FIXTURE_SEED: int = 60307
const CASES: Array = [
	{"name": "uncharged departure before charged survivor", "hand": [CARD, CARD], "charged": [1], "discard": 0, "draw": [FILLER], "flags": [true, false]},
	{"name": "charged departure before uncharged survivor", "hand": [CARD, CARD], "charged": [0], "discard": 0, "draw": [FILLER], "flags": [false, false]},
	{"name": "charged last copy departs", "hand": [CARD, CARD], "charged": [1], "discard": 1, "draw": [FILLER], "flags": [false, false]},
	{"name": "charged survivor and fresh identical draw", "hand": [CARD, CARD], "charged": [0, 1], "discard": 0, "draw": [CARD], "flags": [true, false]},
	{"name": "immediate identical redraw", "hand": [CARD], "charged": [0], "discard": 0, "draw": [CARD], "flags": [false]},
	{"name": "immediate reshuffle and redraw", "hand": [CARD], "charged": [0], "discard": 0, "draw": [], "flags": [false], "cycles": 1},
]

const ACTION_TIMEOUT_MSEC: int = 10000

static func wait_for_idle(tree: SceneTree, scene: Node, expect: Callable) -> void:
	var deadline: int = Time.get_ticks_msec() + ACTION_TIMEOUT_MSEC
	while bool(scene.get("_animation_lock")) or int(scene.get("_drag_card_index")) >= 0:
		if Time.get_ticks_msec() >= deadline:
			expect.call(false, "The live card/skill gesture settles within its test timeout")
			return
		await tree.process_frame
	await tree.process_frame
	await tree.process_frame
