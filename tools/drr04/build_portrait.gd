extends "res://tools/build_turn_order_assets.gd"

const FRONT := "res://assets/units/noctyrax_cutout/front/rest.png"
const PORTRAIT := "res://assets/art/portraits/noctyrax.png"
const FOCUS := Vector2i(80, 137)
# The new head spans 56 × 41 source px. A 66 px window reproduces the
# reference head share while fitting both horns and the jaw in the rail band.
const HEAD_WINDOW: int = 66

func _initialize() -> void:
	var config: Dictionary = {"key": "noctyrax", "source": FRONT, "out": PORTRAIT, "focus": FOCUS}
	var verify: bool = OS.get_cmdline_user_args().has("--verify-only")
	var valid: bool = _verify_portrait(config) if verify else _build_portrait(config)
	print("DRR04 PORTRAIT %s %s focus=%s" % ["VERIFY" if verify else "BUILD", "PASS" if valid else "FAIL", FOCUS])
	quit(0 if valid else 1)

func _portrait_image(config: Dictionary) -> Image:
	var portrait: Image = super._portrait_image(config)
	if portrait == null:
		return null
	var inset: int = (PORTRAIT_SIZE - HEAD_WINDOW) / 2
	var framed: Image = portrait.get_region(Rect2i(inset, inset, HEAD_WINDOW, HEAD_WINDOW))
	framed.resize(PORTRAIT_SIZE, PORTRAIT_SIZE, Image.INTERPOLATE_NEAREST)
	return framed
