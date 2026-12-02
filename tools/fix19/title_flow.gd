extends RefCounted
## Title harness for the QA163 files whose original helper was not included.

const TIMEOUT_MSEC := 12000

static func wait_for_scene(tree: SceneTree, scene_file: String) -> Node:
	var deadline: int = Time.get_ticks_msec() + TIMEOUT_MSEC
	while Time.get_ticks_msec() < deadline:
		var scene: Node = tree.current_scene
		if is_instance_valid(scene) and scene.scene_file_path.get_file() == scene_file:
			return scene
		await tree.process_frame
	return null

static func continue_from_title(tree: SceneTree, title: Node) -> bool:
	var deadline: int = Time.get_ticks_msec() + TIMEOUT_MSEC
	while is_instance_valid(title) and tree.current_scene == title and Time.get_ticks_msec() < deadline:
		var button: BaseButton = title.get("continue_button") as BaseButton
		if is_instance_valid(button) and not button.disabled and button.is_visible_in_tree():
			button.pressed.emit()
			return true
		await tree.process_frame
	return false
