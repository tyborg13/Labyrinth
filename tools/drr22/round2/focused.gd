extends "../focused.gd"
## The actor presentation suite runs in the inherited harness.

func _check_rear() -> void:
	preload("res://tests/suites/combat_board_layout_suite.gd").run(_expect)
	super._check_rear()
