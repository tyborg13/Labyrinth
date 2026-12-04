extends RefCounted

# Shared "Ember & Umbra" colour tokens. Warm ink harmonises with the torch-lit
# board; gold marks what can be touched; violet is reserved for the Umbra.

# Card-face pattern ink, also used by rules and move tooltips.
const PATTERN_ORIGIN_FILL: Color = Color("e9dcc6")
const PATTERN_ORIGIN_BORDER: Color = Color("5a493b")
const PATTERN_HIT_FILL: Color = Color("d95f4a")
const PATTERN_HIT_BORDER: Color = Color("7b2f25")
# Sentence card faces (pla-03): the card title ink, and the target chip's plate
# in the nameplate's colours (dark border, tan rim, light fill, sampled from it).
const CARD_TITLE_INK: Color = Color("39271b")
const CARD_CHIP_BORDER: Color = Color("392415")
const CARD_CHIP_RIM: Color = Color("af8356")
const CARD_CHIP_FILL: Color = Color("d3b693")

const INK_0 := Color("0b0908")
const INK_1 := Color("15110e")
const INK_2 := Color("1f1813")
const INK_3 := Color("2a2119")
const LINE := Color("3a2f25")

# Creature threat connectors and zone paint.
const THREAT_FILL := Color8(196, 44, 34)
const THREAT_RIM := Color8(255, 104, 78)
const THREAT_GLOW := Color8(255, 74, 44)
const THREAT_INK := Color8(20, 13, 10)

const RULE_FROST := Color8(150, 214, 255)
const RULE_FIRE := Color8(255, 156, 70)
const RULE_STORM := Color8(196, 170, 255)
const RULE_EARTH := Color8(214, 176, 120)

# Director-authored comparison well and divider from the equip prompt mockup.
const EQUIP_PROMPT_RULE := Color("2b241d")
const EQUIP_PROMPT_TILE := Color("12100c")
const EQUIP_PROMPT_TILE_EDGE := Color("342c22")

const GOLD_DIM := Color("7c6240")
const GOLD := Color("c9a25e")
const GOLD_BRIGHT := Color("f0cf8a")
const EMBER := Color("e8893a")
const EMBER_DEEP := Color("7a3f14")

const TEXT := Color("efe3c8")
const TEXT_2 := Color("b5a58a")
const TEXT_3 := Color("7f7262")
const TEXT_OUTLINE := Color("0a0706")

const PARCHMENT_FIELD := Color("e2ca98")
const PARCHMENT_FIELD_FOCUS := Color("ead7aa")
const PARCHMENT_FIELD_BORDER := Color(0.42, 0.26, 0.12, 0.62)
const PARCHMENT_FIELD_FOCUS_BORDER := Color("9a632f")
const PARCHMENT_FIELD_SHADOW := Color(0.24, 0.13, 0.06, 0.22)
const PARCHMENT_FIELD_TEXT := Color("3b2818")
const PARCHMENT_FIELD_PLACEHOLDER := Color(0.30, 0.21, 0.13, 0.72)
const PARCHMENT_FIELD_CARET := Color("70431f")
const PARCHMENT_FIELD_SELECTION := Color(0.54, 0.32, 0.14, 0.34)

const DANGER := Color("c7453b")
const DANGER_BRIGHT := Color("ef6a5a")
const BATTLEFIELD_RULE := Color("e9dcc6")
const ALLY := Color("5cc0a8")
const UMBRA := Color("9a7cf0")
# The two billow colours the board paints the Umbra with: its deep violet-black
# and the violet that rolls through it.
const UMBRA_DEEP := Color(0.018, 0.006, 0.042)
const UMBRA_VIOLET := Color(0.165, 0.048, 0.235)
const STEEL := Color("8fb3d9")
# The forecast's unknown and repeat ink (PASS panel ×2 rows, rail ×2 badge,
# compact-disc ×2 pip).
const FORECAST_UNKNOWN := Color("c89be3")
const SUCCESS := Color("8fcf7d")

# Authored event transaction tones.
const EVENT_COST := Color("e07a6c")
const EVENT_GAIN := Color("e9cf8f")
const EVENT_BANE := Color("c58cf0")
const EVENT_BLESSING := Color("f2d27a")

# Existing equipment/card preview tones, shared without changing their colour.
const PREVIEW_TITLE := Color("fff0ce")
const PREVIEW_OUTLINE := Color("1d1510")
const PREVIEW_META := Color("d7c6aa")
const PREVIEW_LOCKED := Color("d8a06a")
const PREVIEW_INK := Color(0.085, 0.060, 0.045, 0.96)
const PREVIEW_SHADOW := Color(0.008, 0.006, 0.009, 0.34)

# Existing enemy intent title contours, also used by bare board notices.
const BOARD_TITLE_FILL := Color("fff0cf")
const BOARD_TITLE_OUTLINE := Color(0.035, 0.022, 0.025, 0.98)
const BOARD_TITLE_SHADOW := Color(0.015, 0.01, 0.015, 0.82)

# Director-authored dialogue v3 inks (spec/design/dialogue_v3/mockup.py).
const DIALOGUE_BAND := Color("1e1611")
const DIALOGUE_UNDER := Color("6a4428")
const DIALOGUE_NAME_INK := Color("6b5232")
const DIALOGUE_CHOICE_PRIMARY := Color("7a3d16")
const DIALOGUE_CHOICE_SECONDARY := Color("3a2a1e")

# Director-authored dialogue v4 portrait panel (spec/design/dialogue_v4/).
const DIALOGUE_PORTRAIT_FILL := Color("16100c")
const DIALOGUE_PORTRAIT_WASH := Color("5a3a22")
const DIALOGUE_PORTRAIT_TEXTURE := Color("2c2016")
const DIALOGUE_PORTRAIT_RIM := Color("9a7444")
