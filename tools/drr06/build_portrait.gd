extends "res://tools/build_turn_order_assets.gd"

const FRONT := "res://assets/units/vyraketh_cutout/front/rest.png"
const PORTRAIT := "res://assets/art/portraits/vyraketh.png"
const FOCUS := Vector2i(72, 141)
# The painted head and jaw fit inside the reference portrait’s head share.
const HEAD_WINDOW: int = 82

func _initialize() -> void:
	var config: Dictionary = {"key": "vyraketh", "source": FRONT, "out": PORTRAIT, "focus": FOCUS}
	var verify: bool = OS.get_cmdline_user_args().has("--verify-only")
	var valid: bool = _verify_portrait(config) if verify else _build_portrait(config)
	print("DRR06 PORTRAIT %s %s focus=%s" % ["VERIFY" if verify else "BUILD", "PASS" if valid else "FAIL", FOCUS])
	quit(0 if valid else 1)

func _portrait_image(config: Dictionary) -> Image:
	var portrait: Image = super._portrait_image(config)
	if portrait == null:
		return null
	var inset: int = (PORTRAIT_SIZE - HEAD_WINDOW) / 2
	var framed: Image = portrait.get_region(Rect2i(inset, inset, HEAD_WINDOW, HEAD_WINDOW))
	framed.resize(PORTRAIT_SIZE, PORTRAIT_SIZE, Image.INTERPOLATE_NEAREST)
	return framed
