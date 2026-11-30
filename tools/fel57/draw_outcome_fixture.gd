extends RefCounted

const Surface = preload("res://scripts/board_surface_rules.gd")
const DragFixture = preload("res://tests/suites/card_drag_play_suite.gd")
const ENEMY_TILE := Vector2i(3, 4)
const SEED: int = 93291
const WAIT_FRAMES: int = 10000
const HAND: Array[String] = Array(["bone_dart", "quick_stab", "sidestep_slash", "thunderline", "patch_up"], TYPE_STRING, "", null)

static func open_victory(tree: SceneTree, check: Callable) -> Control:
	var scene: Control = await DragFixture._live_instance(tree, check, HAND.front(), ENEMY_TILE, SEED)
	prepare(scene, true, HAND)
	return scene

static func prepare(scene: Node, victory: bool, start_hand: Array[String]) -> void:
	var hand: Array[String] = start_hand.duplicate()
	hand[0] = "cinder_second" if victory else "daybreak"
	var combat: Dictionary = scene.get("_combat_state")
	var draw: Array[String]
	if victory:
		combat["enemies"][0]["hp"] = 1
		Surface.place(combat, ENEMY_TILE, "fire")
		draw.assign(["defend", "waning_pulse", "guarded_step"])
	else:
		combat["player"]["hp"] = 1
		combat["defiance_remaining"] = 0
		var discard: Array[String]
		discard.assign(["defend", "waning_pulse", "guarded_step"])
		combat["deck"]["discard"] = discard
		draw.assign(["defend"])
	combat["deck"]["draw"] = draw
	combat["deck"]["hand"] = hand
	scene._mark_combat_preview_state_changed()
	scene._refresh_ui()

static func play(scene: Node) -> void:
	await scene._on_card_pressed(0)
	var targets: Array = scene.get("_pending_target_tiles")
	if not scene._pending_card_requires_confirmation() and not targets.is_empty():
		await scene._on_board_tile_clicked(ENEMY_TILE if targets.has(ENEMY_TILE) else targets[0])
	await scene._on_confirm_card_play_pressed()
