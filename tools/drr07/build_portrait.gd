extends "res://tools/build_turn_order_assets.gd"

func _initialize() -> void:
	var config: Dictionary = portrait_config("zekarion")
	var verify: bool = OS.get_cmdline_user_args().has("--verify-only")
	var valid: bool = _verify_portrait(config) if verify else _build_portrait(config)
	print("DRR07 PORTRAIT %s %s focus=%s" % ["VERIFY" if verify else "BUILD", "PASS" if valid else "FAIL", config["focus"]])
	quit(0 if valid else 1)
