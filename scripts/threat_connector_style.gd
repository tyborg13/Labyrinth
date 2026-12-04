extends RefCounted

const CONNECTOR_KINDS := ["shot", "leap"]

const MAX_PARTS := 4
const ISOLATION_SECONDS := 0.12
const ZONE_DIM_ALPHA := 0.30
const ISOLATED_OUT_ALPHA := 0.0
const FOCUSED_ALPHA := 1.0

const ARC_START_TILE_HEIGHT := 0.75
const ARC_FOOTPRINT_LIFT := 0.35
const ARC_DISTANCE_LIFT := 0.30
const ARC_CONTROL_LIFT_PX := 26.0
const ARC_STEEP_ANGLE_DEGREES := 35.0

# Arc origin (fel-93)
const ARC_ORIGIN_HEAD_GAP_PX := 10.0
const ARC_ORIGIN_LEAN := 0.22
const ARC_LAND_HEAD_GAP_PX := 8.0
const ARC_ORIGIN_FADE_PX := 70.0
const ARC_ORIGIN_FADE_FLOOR := 0.30

# Bound the arc-length lookup by the control polygon's screen length.
const ARC_SAMPLE_SPACING_PX := 7.5
const ARC_MIN_SAMPLES := 40
const ARC_MAX_SAMPLES := 600
const DASH_STROKE_SEGMENTS := 3
const DASH_TRIM_STEPS := 8
const DASH_MIN_TRIMMED_PX := 4.0
const DASH_MAX_BREAK_PX := 25.0
const DASH_LENGTH_PX := 13.0
const DASH_GAP_PX := 6.0
const DASH_GAP_TOLERANCE_PX := 1.0
const DASH_START_PX := 4.0
const DASH_HEAD_GAP_PX := 1.0
const DASH_POLYGON_CLEARANCE_PX := 1.0
const DASH_START_WIDTH_PX := 2.4
const DASH_END_WIDTH_PX := 6.0
const ARC_HEAD_LENGTH_PX := 15.0
const ARC_HEAD_HALF_WIDTH_PX := 8.5
const ARC_HEAD_NOTCH := 0.72
const HIDDEN_RAMP_START := 0.12
const HIDDEN_RAMP_SPAN := 0.40

# Each widening is the total change in width. Passes are [width in px, alpha].
const ARC_KEYLINE := [2.0, 0.85]
const ARC_GLOW := [[2.0, 0.22], [4.0, 0.14], [7.0, 0.07]]
const ARC_CORE_ALPHA := 1.0

static func inside_large_footprint(bounds: Rect2, target: Vector2) -> bool:
	return bounds.size == Vector2(2.0, 2.0) and bounds.has_point(target)
