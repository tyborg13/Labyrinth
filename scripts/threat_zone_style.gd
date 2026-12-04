extends RefCounted
## Direction A at 1920×1080 and the board's default zoom.
const Palette = preload("res://scripts/ui_palette.gd")

const DARKEN := 0.16
const FILL_ALPHA := 0.31
const LARGE_FILL_REDUCTION := 0.06
const LARGE_FILL_START_TILES := 6
const LARGE_FILL_SPAN_TILES := 26.0
const HATCH_PERIOD_PX := 9.0
const HATCH_DUTY := 0.42
const HATCH_ALPHA_OFFSET := 0.01
const INNER_BAND_DEPTH_PX := 6.0
const INNER_BAND_ALPHA := 0.45
const RIM_WIDTH_PX := 2.6
const RIM_ALPHA := 1.0
const GLOW_WIDTHS_PX := Vector3(2.0, 4.0, 7.0)
const GLOW_ALPHAS := Vector3(0.26, 0.16, 0.08)
const KEYLINE_WIDTH_PX := 4.0
const KEYLINE_ALPHA := 0.75

const SOCKET_SCALE := 0.64
const SOCKET_ALPHA := 0.62
const SOCKET_SOFT_EDGE_PX := 0.6
const SOCKET_RING_WIDTH_PX := 1.6
const SOCKET_RING_ALPHA := 0.85
const SOCKET_ICON_PX := 26.0
const SOCKET_NOT_DUE_ALPHA := 0.62
const ICON_NOT_DUE_ALPHA := 0.70

const DIM_ALPHA := 0.30
const ISOLATION_SECONDS := 0.12

const RULE_TINTS := {
	"frostbite": Palette.RULE_FROST,
	"wildfire": Palette.RULE_FIRE,
	"lightning_storm": Palette.RULE_STORM,
	"upheaval": Palette.RULE_EARTH,
	"gust": Palette.BATTLEFIELD_RULE,
	"shadowstep": Palette.BATTLEFIELD_RULE,
}

static func fill_alpha(tiles: int) -> float:
	return FILL_ALPHA - LARGE_FILL_REDUCTION * clampf((tiles - LARGE_FILL_START_TILES) / LARGE_FILL_SPAN_TILES, 0.0, 1.0)

static func rule_tint(rule: String) -> Color:
	return RULE_TINTS.get(rule, Palette.BATTLEFIELD_RULE)
