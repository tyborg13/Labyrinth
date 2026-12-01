extends RefCounted
## Watch actual draw submissions from the reason overlay.

const Callouts = preload("res://scripts/intent_callouts.gd")

static func verify(scene: Control, state: Dictionary, settle_frames: int, expect: Callable) -> void:
	var tree: SceneTree = scene.get_tree()
	var board: Control = scene.get_node("BoardUnderlay/CombatBoard")
	var seen: Array[Dictionary]
	var completed: Dictionary = {"done": false}
	_play(scene, state, completed)
	var overlay: Control = Callouts.overlay(scene)
	overlay.reason_drawn.connect(func(layout: Dictionary) -> void: seen.append(layout))
	for _frame: int in range(settle_frames): await tree.process_frame
	expect.call(not seen.is_empty() and seen[0]["entry"]["text"] == "Redirected", "Actual Redirected text draw was observed")
	expect.call(overlay.get_parent() == board.get_parent() and overlay.get_index() > board.get_index()
		and overlay.z_index == RenderingServer.CANVAS_ITEM_Z_MAX and not overlay.z_as_relative, "Reason draws above the board HUD and effects")
	var underlay: CanvasLayer = overlay.get_parent()
	var ui: CanvasLayer = scene.get_node("UiLayer")
	expect.call(underlay.layer < ui.layer and overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE, "UI chrome stays above the mouse-transparent reason")
	expect.call(board.presentation.get("intent_callouts", []).is_empty(), "The board receives no reason draw submission")
	while not completed["done"]: await tree.process_frame
	expect.call(not overlay.visible and overlay.layout.is_empty(), "Expired callout clears its draw owner")

static func _play(scene: Control, state: Dictionary, completed: Dictionary) -> void:
	await Callouts.play(scene, state, {"actor_key": "enemy_1", "text": "Redirected"})
	completed["done"] = true
