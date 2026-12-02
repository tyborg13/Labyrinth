extends RefCounted

const Shutdown = preload("res://scripts/application_shutdown.gd")
const Store = preload("res://scripts/progression_store.gd")

var _offset: int = 0
var _frame: int = -1
var _window_close: bool = false

func _init() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--frame-offset="): _offset = int(argument.get_slice("=", 1))
		if argument == "--window-close": _window_close = true

func reached(scene: Node, alpha: float) -> bool:
	if not bool(scene.get("_reward_reveal_pending")) or bool(scene.get("_frame_sliced_ui_refresh_active")): return false
	if _frame < 0 and (alpha <= 0.0 or alpha >= 1.0): return false
	_frame += 1
	if _frame != _offset: return false
	print("FIX19 REVEAL sample=%d banner_alpha=%.3f window_close=%s" % [_frame, alpha, _window_close])
	return true

func request_window_close(tree: SceneTree, scene: Node) -> bool:
	if not _window_close: return false
	var offered: Array = scene.get("_run_state").get("pending_reward", {}).get("cards", []).duplicate()
	var stopped: Callable = func() -> void:
		var cards: Array = Store.load_checkpoint_for_resume().get("pending_reward", {}).get("cards", [])
		print("FIX19 WINDOW CLOSE drained=%s same_offer=%s" % [
			Shutdown.quit_requested(tree), not offered.is_empty() and offered == cards,
		])
	tree.root.tree_exiting.connect(stopped, CONNECT_ONE_SHOT)
	Shutdown.install(tree.root)
	tree.root.close_requested.emit()
	return true
