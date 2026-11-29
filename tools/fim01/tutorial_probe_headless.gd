extends "res://tests/contextual_combat_tutorial_probe.gd"

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	await super._initialize()
