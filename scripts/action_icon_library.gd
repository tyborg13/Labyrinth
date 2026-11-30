extends RefCounted
class_name ActionIconLibrary

const AssetLoader = preload("res://scripts/asset_loader.gd")
const ElementData = preload("res://scripts/element_data.gd")
const PanelText = preload("res://scripts/card_panel_text.gd")
const Glossary = preload("res://scripts/glossary.gd")
const PatternText = preload("res://scripts/pattern_text.gd")
const CardArea = preload("res://scripts/card_area_presentation.gd")

const ICON_ROOT: String = "res://assets/art/icons"
const SKILL_ICON_ROOT: String = "res://assets/art/skills"
const CONTEXTUAL_ART: Array = ["surface_consume", "quicken", "next_attack"]

# Icon identity and legacy labels only. Glossary owns names and definitions.
const KEYWORDS: Dictionary = {
	"marked": {"label": "Marked", "path": "%s/marked.png" % ICON_ROOT},
	"reflect": {"label": "Reflect", "path": "%s/reflect.png" % ICON_ROOT},
	"flying": {"label": "Flying", "path": "%s/flying.png" % ICON_ROOT},
	"lob": {"label": "Lob Slag", "path": "%s/lob.png" % ICON_ROOT},
	"charge": {"label": "Charge", "path": "%s/charge.png" % ICON_ROOT},
	"icefall": {"label": "Icefall", "path": "%s/icefall.png" % ICON_ROOT},
	"wind": {"label": "Wind", "path": "%s/wind.png" % ICON_ROOT},
	"wildfire": {"label": "Wildfire", "path": "%s/wildfire.png" % ICON_ROOT},
	"frostbite": {"label": "Frostbite", "path": "%s/frostbite.png" % ICON_ROOT},
	"lightning_storm": {"label": "Lightning Storm", "path": "%s/lightning_storm.png" % ICON_ROOT},
	"upheaval": {"label": "Upheaval", "path": "%s/upheaval.png" % ICON_ROOT},
	"shadowstep": {"label": "Shadowstep", "path": "%s/shadowstep.png" % ICON_ROOT},
	"burrow": {"label": "Burrow", "path": "%s/burrow.png" % ICON_ROOT},
	"erupt": {"label": "Erupt", "path": "%s/erupt.png" % ICON_ROOT},
	"splits": {"label": "Splits", "path": "%s/splits.png" % ICON_ROOT},
	"burst": {"label": "Burst", "path": "%s/burst.png" % ICON_ROOT},
	"surface": {"label": "Shape Ground", "path": "%s/surface.png" % ICON_ROOT},
	"surface_fire": {"label": "Fire", "path": "%s/surface_fire.png" % ICON_ROOT},
	"surface_ice": {"label": "Ice", "path": "%s/surface_ice.png" % ICON_ROOT},
	"surface_electrified": {"label": "Electrified", "path": "%s/surface_electrified.png" % ICON_ROOT},
	"surface_rubble": {"label": "Rubble", "path": "%s/surface_rubble.png" % ICON_ROOT},
	"detonate": {"label": "Burst", "path": "%s/detonate.png" % ICON_ROOT},
	"surface_consume": {"label": "", "path": "%s/surface_consume.png" % ICON_ROOT},
	"surface_relocate": {"label": "Relocate Ground", "path": "%s/surface_relocate.png" % ICON_ROOT},
	"melee": {
		"label": "Melee",
		"path": "%s/melee.png" % ICON_ROOT
	},
	"ranged": {
		"label": "Ranged",
		"path": "%s/ranged.png" % ICON_ROOT
	},
	"pierce": {
		"label": "Pierce",
		"path": "%s/pierce.png" % ICON_ROOT
	},
	"move": {
		"label": "Move",
		"path": "%s/move.png" % ICON_ROOT
	},
	"retreat": {
		"label": "Retreat",
		"path": "%s/retreat.png" % ICON_ROOT
	},
	"blink": {
		"label": "Blink",
		"path": "%s/blink.png" % ICON_ROOT
	},
	"range": {
		"label": "Range",
		"path": "%s/range.png" % ICON_ROOT
	},
	"block": {
		"label": "Block",
		"path": "%s/block.png" % ICON_ROOT
	},
	"stoneskin": {
		"label": "Stoneskin",
		"path": "%s/stoneskin.png" % ICON_ROOT
	},
	"heal": {
		"label": "Heal",
		"path": "%s/heal.png" % ICON_ROOT
	},
	"draw": {
		"label": "Draw",
		"path": "%s/draw.png" % ICON_ROOT
	},
	"card_play": {
		"label": "Card Play",
		"path": "%s/card_play.png" % ICON_ROOT
	},
	"flurry": {
		"label": "Flurry",
		"path": "%s/flurry.png" % ICON_ROOT
	},
	"follow_up": {"label": "Follow-up", "path": "%s/follow_up.png" % ICON_ROOT},
	"empower": {"label": "Empower", "path": "%s/empower.png" % ICON_ROOT},
	"stagger": {"label": "Stagger", "path": "%s/stagger.png" % ICON_ROOT},
	"time": {
		"label": "Time",
		"path": "%s/time.png" % ICON_ROOT
	},
	# Existing progression identities also serve their Grimoire keyword topics.
	"skill_point": {"label": "Skill Point", "path": "%s/skill_point.png" % ICON_ROOT},
	"moltshard": {"label": "Moltshards", "path": "%s/moltshard.png" % ICON_ROOT},
	"illusion": {
		"label": "Illusion",
		"path": "%s/illusion.png" % ICON_ROOT
	},
	"illuminate": {
		"label": "Light",
		"path": "%s/illuminate.png" % ICON_ROOT
	},
	"vision": {
		"label": "Vision",
		"path": "%s/vision.png" % ICON_ROOT
	},
	"eclipse": {
		"label": "Eclipse",
		"path": "%s/eclipse.svg" % ICON_ROOT
	},
	"expose": {
		"label": "Expose",
		"path": "%s/expose.png" % ICON_ROOT
	},
	"exhaust": {
		"label": "Exhaust",
		"path": "%s/exhaust.png" % ICON_ROOT
	},
	"consume": {
		"label": "Consume",
		"path": "%s/consume.png" % ICON_ROOT
	},
	"retaliate": {"label": "Retaliate", "path": "%s/retaliate.png" % ICON_ROOT},
	"quicken": {"label": "", "path": "%s/quicken.png" % ICON_ROOT},
	"rite": {"label": "Rite", "path": "%s/rite.png" % ICON_ROOT},
	"next_attack": {
		"label": "",
		"path": "%s/next_attack.png" % ICON_ROOT
	},
	# Wave-4 maneuver family (spec/card_mechanics_maneuver.md).
	"swap": {"label": "Swap", "path": "%s/swap.png" % ICON_ROOT},
	"cleanse": {"label": "Cleanse", "path": "%s/cleanse.png" % ICON_ROOT},
	"skate": {"label": "Skate", "path": "%s/skate.png" % ICON_ROOT},
	"anchored": {"label": "Anchored", "path": "%s/anchored.png" % ICON_ROOT},
	"fireproof": {"label": "Fireproof", "path": "%s/fireproof.png" % ICON_ROOT},
	# Wave-4 surface family (spec/card_mechanics_surfaces.md).
	"surface_convert": {"label": "Convert Ground", "path": "%s/surface_convert.png" % ICON_ROOT},
	"discharge": {"label": "Discharge", "path": "%s/discharge.png" % ICON_ROOT},
	"all_enemies": {"label": "Sweeping Strike", "path": "%s/all_enemies.png" % ICON_ROOT},
	# Wave-4 illusion family (spec/card_mechanics_illusions_terrain.md).
	"illusion_swap": {"label": "Swap Illusion", "path": "%s/illusion_swap.png" % ICON_ROOT},
	"shatter_illusion": {"label": "Burst", "path": "%s/shatter_illusion.png" % ICON_ROOT},
	"shock": {
		"label": "Shock",
		"path": "%s/shock.png" % ICON_ROOT
	},
	"immobilize": {
		"label": "Immobilize",
		"path": "%s/immobilize.png" % ICON_ROOT
	},
	"chain": {
		"label": "Chain",
		"path": "%s/chain.png" % ICON_ROOT
	},
	"push": {
		"label": "Push",
		"path": "%s/push.png" % ICON_ROOT
	},
	"pull": {
		"label": "Pull",
		"path": "%s/pull.png" % ICON_ROOT
	},
	"collision": {
		"label": "Collision",
		"path": "%s/collision.png" % ICON_ROOT
	},
	"health": {
		"label": "Health",
		"path": "%s/health.png" % ICON_ROOT
	},
	"health_cost": {
		"label": "Health Cost",
		"path": "%s/health_cost.png" % ICON_ROOT
	},
	"lightning_strikes": {
		"label": "Lightning Strikes",
		"path": "%s/lightning_strikes.png" % ICON_ROOT
	},
	"summon_minions": {
		"label": "Summon",
		"path": "%s/summon_minions.png" % ICON_ROOT
	},
	"raise_terrain": {
		"label": "Raise Terrain",
		"path": "%s/raise_terrain.png" % ICON_ROOT
	},
	"terrain_burst": {
		"label": "Groundsplit",
		"path": "%s/terrain_burst.png" % ICON_ROOT
	},
	"cinder_marks": {
		"label": "Cinder Marks",
		"path": "%s/cinder_marks.png" % ICON_ROOT
	},
	"detonate_cinders": {
		"label": "Crownfire",
		"path": "%s/detonate_cinders.png" % ICON_ROOT
	},
	"gale_force": {
		"label": "Hollow Gale",
		"path": "%s/gale_force.png" % ICON_ROOT
	},
	"frost_armor": {
		"label": "Crystal Mantle",
		"path": "%s/frost_armor.png" % ICON_ROOT
	},
	"guard_ally": {
		"label": "Guard Ally",
		"path": "%s/guard_ally.png" % ICON_ROOT
	},
	"heal_ally": {
		"label": "Heal Ally",
		"path": "%s/heal_ally.png" % ICON_ROOT
	},
	"umbra_eclipse": {
		"label": "Last Eclipse",
		"path": "%s/umbra_eclipse.png" % ICON_ROOT
	},
	"ember": {
		"label": "Embers",
		"path": "%s/ember.png" % ICON_ROOT
	},
	"run": {
		"label": "The Run",
		"path": "%s/run.png" % ICON_ROOT
	},
	"map_rooms": {
		"label": "Map and Rooms",
		"path": "%s/map_rooms.png" % ICON_ROOT,
		"toolbar_path": "%s/ui/map_toolbar.svg" % ICON_ROOT
	},
	"loadout": {
		"label": "Character",
		"path": "%s/loadout.png" % ICON_ROOT
	},
	"rewards": {
		"label": "Rewards",
		"path": "%s/rewards.png" % ICON_ROOT
	},
	"relics": {
		"label": "Relics",
		"path": "%s/relics.png" % ICON_ROOT
	},
	"combat_board": {
		"label": "Combat Board",
		"path": "%s/combat_board.png" % ICON_ROOT
	},
	"turn_clock": {
		"label": "Turn Clock",
		"path": "%s/turn_clock.png" % ICON_ROOT
	},
	"health_defense": {
		"label": "Health and Defenses",
		"path": "%s/health_defense.png" % ICON_ROOT
	},
	"defiance": {
		"label": "Defiance",
		"path": "%s/defiance.png" % ICON_ROOT
	},
	"targeting": {
		"label": "Targeting",
		"path": "%s/targeting.png" % ICON_ROOT
	},
	"fatigue": {
		"label": "Fatigue",
		"path": "%s/fatigue.png" % ICON_ROOT
	},
	"traps": {
		"label": "Traps",
		"path": "%s/traps.png" % ICON_ROOT
	},
	"umbra": {
		"label": "The Umbra",
		"path": "%s/umbra.png" % ICON_ROOT
	},
	"element_fire": {
		"label": "Fire",
		"path": "%s/element_fire.png" % ICON_ROOT
	},
	"element_ice": {
		"label": "Ice",
		"path": "%s/element_ice.png" % ICON_ROOT
	},
	"element_lightning": {
		"label": "Lightning",
		"path": "%s/element_lightning.png" % ICON_ROOT
	},
	"element_air": {
		"label": "Air",
		"path": "%s/element_air.png" % ICON_ROOT
	},
	"element_earth": {
		"label": "Earth",
		"path": "%s/element_earth.png" % ICON_ROOT
	}
}

# Reference art for the boss entry without a live glossary keyword.
const GRIMOIRE_ICONS: Dictionary = {
	"worldspines": {
		"label": "Worldspines",
		"path": "%s/worldspines.png" % ICON_ROOT
	}
}

const SKILL_ICONS: Dictionary = {
	"skill_quick_wits": {"label": "Quick Wits", "path": "%s/quick_wits.png" % SKILL_ICON_ROOT},
	"skill_measured_breath": {"label": "Measured Breath", "path": "%s/measured_breath.png" % SKILL_ICON_ROOT},
	"skill_ghost_stride": {"label": "Ghost Stride", "path": "%s/ghost_stride.png" % SKILL_ICON_ROOT},
	"skill_discerning_eye": {"label": "Discerning Eye", "path": "%s/discerning_eye.png" % SKILL_ICON_ROOT},
	"skill_long_dawn": {"label": "Long Dawn", "path": "%s/long_dawn.png" % SKILL_ICON_ROOT},
	"skill_sunpath": {"label": "Sunpath", "path": "%s/sunpath.png" % SKILL_ICON_ROOT},
	"skill_witchlight": {"label": "Witchlight", "path": "%s/witchlight.png" % SKILL_ICON_ROOT},
	"skill_dawnbrand": {"label": "Dawnbrand", "path": "%s/dawnbrand.png" % SKILL_ICON_ROOT},
	"skill_afterglow": {"label": "Afterglow", "path": "%s/afterglow.png" % SKILL_ICON_ROOT},
	"skill_open_sky": {"label": "Open Sky", "path": "%s/open_sky.png" % SKILL_ICON_ROOT},
	"skill_rehearsed_escape": {"label": "Rehearsed Escape", "path": "%s/rehearsed_escape.png" % SKILL_ICON_ROOT},
	"skill_makeshift_tool": {"label": "Makeshift Tool", "path": "%s/makeshift_tool.png" % SKILL_ICON_ROOT},
	"skill_carry_the_guard": {"label": "Carry the Guard", "path": "%s/carry_the_guard.png" % SKILL_ICON_ROOT},
	"skill_pain_remembers": {"label": "Pain Remembers", "path": "%s/pain_remembers.png" % SKILL_ICON_ROOT},
	"skill_sure_footed": {"label": "Sure-Footed", "path": "%s/sure_footed.png" % SKILL_ICON_ROOT},
	"skill_afterimage": {"label": "Afterimage", "path": "%s/afterimage.png" % SKILL_ICON_ROOT},
	"skill_deferred_choice": {"label": "Deferred Choice", "path": "%s/deferred_choice.png" % SKILL_ICON_ROOT},
	"skill_salvager": {"label": "Salvager", "path": "%s/salvager.png" % SKILL_ICON_ROOT},
	"skill_borrowed_time": {"label": "Borrowed Time", "path": "%s/borrowed_time.png" % SKILL_ICON_ROOT},
	"skill_last_reserve": {"label": "Last Reserve", "path": "%s/last_reserve.png" % SKILL_ICON_ROOT},
	"skill_plunderers_step": {"label": "Plunderer's Step", "path": "%s/plunderers_step.png" % SKILL_ICON_ROOT},
	"skill_prismatic_instinct": {"label": "Prismatic Instinct", "path": "%s/prismatic_instinct.png" % SKILL_ICON_ROOT},
	"skill_curators_patience": {"label": "Curator's Patience", "path": "%s/curators_patience.png" % SKILL_ICON_ROOT},
	"skill_living_shadow": {"label": "Living Shadow", "path": "%s/living_shadow.png" % SKILL_ICON_ROOT},
	"skill_true_bearing": {"label": "True Bearing", "path": "%s/true_bearing.png" % SKILL_ICON_ROOT},
	"skill_encore": {"label": "Encore", "path": "%s/encore.png" % SKILL_ICON_ROOT},
	"skill_open_arsenal": {"label": "Open Arsenal", "path": "%s/open_arsenal.png" % SKILL_ICON_ROOT},
	"skill_confluence": {"label": "Confluence", "path": "%s/confluence.png" % SKILL_ICON_ROOT},
	"skill_last_door": {"label": "Last Door", "path": "%s/last_door.png" % SKILL_ICON_ROOT},
}

## Action names may share an icon only when players experience them as the exact
## same concept. Keep this dictionary parseable by tests/test_icon_identity_policy.py.
# Move identities survive retirement of their separate glossary keywords.
# Marked alone is the learnable primitive; moves retain their own identities.
const LOB_NEXT_TURN: String = "On this enemy's next turn, this enemy hits each Marked tile around you and leaves Fire."
const MARKED_MOVE_DESCRIPTIONS: Dictionary = {
	"icefall": "@pattern(icefall:hero) This enemy hits each Marked tile on this enemy’s next turn, then leaves Ice.",
	"lob": "@pattern(cross:hero) " + LOB_NEXT_TURN,
	"burrow": "You can't choose a Burrowed enemy as a target, and Gust doesn't move a Burrowed enemy.",
	"erupt": "This enemy emerges on the Marked tile or the nearest open tile.",
}
const LOB_TWO_CROSS_DESCRIPTION: String = "@pattern(cross:hero) @pattern(cross) " + LOB_NEXT_TURN
const FADE_DESCRIPTION: String = "This enemy Blinks behind you, or to an empty tile adjacent to you, then Ambushes on this enemy's next turn."
const ENEMY_AREA_DAMAGE: String = "Deal %d damage in this attack's area."
const ENEMY_AREA_RANGE: String = "How far this attack reaches, in tiles, counted without diagonals."
const ENEMY_LIGHTNING_RELAY: String = "Deal %d damage to a target within Range and line of sight, or to a target on Electrified tiles connected to one in Range and line of sight."
const ENEMY_MARKED_IMPACT: String = "Hits each Marked tile."
const ENEMY_FIXED_PUSH: String = "Move each unit hit %s the way this attack travels, causing a Collision if blocked."
const ENEMY_FIXED_PULL: String = "Move each unit hit %s back toward where this attack started, causing a Collision if blocked."
const ENEMY_GUARD_CLEAR: String = "Removes Fire, Ice and Electrified under the guarded unit."

const ACTION_ICON_ALIASES: Dictionary = {
	"upheaval_mark": "upheaval",
	"lob_mark": "lob",
	"lob_land": "lob",
	"gain_charge": "charge",
	"chain_discharge": "charge",
	"reset_charge": "charge",
	"icefall_mark": "icefall",
	"icefall_land": "icefall",
	"call_wind": "wind",
	"veil_blink": "blink",
	"burrow": "burrow",
	"erupt": "erupt",
	# Burst (pla-04): one verb and one icon for every destroy-it-to-hit-around-it
	# effect; Kindle grows an enemy's death Burst.
	"kindle": "burst",
	# Wave-4 surface family (spec/card_mechanics_surfaces.md). Wards are the
	# Shape Ground action placed under each adjacent enemy.
	"all_enemies": "all_enemies",
	"surface": "surface",
	"surface_adjacent_enemies": "surface",
	"convert_surface": "surface_convert",
	"detonate": "burst",
	"consume_surface": "surface_consume",
	"discharge": "burst",
	"surface_relocate": "surface_relocate",
	"blink": "blink",
	"block": "block",
	# Rockburst and Worldbreak Burst terrain (pla-04).
	"burst_terrain": "burst",
	"card_play": "card_play",
	"cinder_marks": "cinder_marks",
	# The Meteorfall card marks tiles exactly like the dragon's Meteorfall.
	"meteor_marks": "cinder_marks",
	"consume": "consume",
	"detonate_cinders": "detonate_cinders",
	"destroy_illusion": "burst",
	"draw": "draw",
	"exhaust": "exhaust",
	"frost_armor": "frost_armor",
	"gale_force": "gale_force",
	"guard_ally": "guard_ally",
	"heal": "heal",
	"heal_ally": "heal_ally",
	"heal_self": "heal",
	"health_cost": "health_cost",
	"illuminate": "illuminate",
	"illusion": "illusion",
	"illusion_swap": "illusion_swap",
	"lightning_strikes": "lightning_strikes",
	"melee": "melee",
	"move": "move",
	"move_away": "retreat",
	"move_toward": "move",
	"outcrop": "raise_terrain",
	"next_attack": "next_attack",
	"pull": "pull",
	"push": "push",
	"quicken": "quicken",
	"raise_terrain": "raise_terrain",
	"ranged": "ranged",
	"retaliate": "retaliate",
	"rite": "rite",
	"stoneskin": "stoneskin",
	"summon_minions": "summon_minions",
	"terrain_burst": "terrain_burst",
	"umbra_eclipse": "umbra_eclipse",
	"vision": "vision",
	# Wave-4 family B (spec/card_mechanics_maneuver.md). Exact concepts:
	# force_area is Push (or Pull, see action_icon_key) on an area; mantle is
	# Crystal Mantle; convert_block_to_stoneskin is a Stoneskin gain.
	"force_area": "push",
	"mantle": "frost_armor",
	"convert_block_to_stoneskin": "stoneskin",
	"swap": "swap",
	"cleanse": "cleanse",
	"stagger": "stagger",
}

## `self_flag` has no single identity: each flag resolves here, for card rows,
## action steps and the player's status badges alike. `no_move` (Rooted: you
## can't Move, Blink or Swap) is the exact Immobilize concept. Keep this dictionary
## parseable by tests/test_icon_identity_policy.py.
const SELF_FLAG_ICON_KEYS: Dictionary = {
	"ice_skate": "skate",
	"no_move": "immobilize",
	"anchored": "anchored",
	"fire_immune_turn": "fireproof",
}

const CARD_ROLE_EMBLEM_PATHS: Dictionary = {
	"attack_melee": "res://assets/art/ui/card_role_emblems/role_attack_melee.png",
	"attack_ranged": "res://assets/art/ui/card_role_emblems/role_attack_ranged.png",
	"block": "res://assets/art/ui/card_role_emblems/role_block.png",
	"illusion": "res://assets/art/ui/card_role_emblems/role_illusion.png",
	"mobility": "res://assets/art/ui/card_role_emblems/role_mobility.png",
}

static func all_icon_keys() -> Array:
	var result: Array = KEYWORDS.keys()
	# Keep dormant rendering available to synthetic fixtures, out of live inventories.
	result.erase("flurry")
	result.append_array(SKILL_ICONS.keys())
	return result

static func action_icon_key(action: Dictionary) -> String:
	if action.has("glossary_key"): return str(action["glossary_key"])
	var action_type: String = str(action.get("type", ""))
	if action_type == "aoe" or (action_type == "surface" and action.has("guardian_shape")):
		return CardArea.attack_type(action)
	if action_type == "force_area" and int(action.get("pull", 0)) > 0 and int(action.get("push", 0)) <= 0:
		return "pull"
	# Faultline Bursts its Worldspines (pla-04); Groundsplit keeps its own icon.
	if action_type == "terrain_burst" and str(action.get("guardian_kind", "")).is_empty() and bool(action.get("consume_terrain", true)):
		return "burst"
	if action_type == "self_flag":
		return str(SELF_FLAG_ICON_KEYS.get(str(action.get("flag", "")), ""))
	return str(ACTION_ICON_ALIASES.get(action_type, ""))

## Outcrop kinds that are thrown at enemies rather than raised as cover.
const OFFENSIVE_OUTCROP_KINDS: Array = ["powder_keg"]
## Self flags that defend in place; the others (Skate, Fireproof) are movement stances.
const DEFENSIVE_SELF_FLAGS: Array = ["no_move", "anchored"]

## One watermark per card. Primary roles win in the order ranged attack, melee
## attack, block, illusion, mobility. Setup riders (Next Attack, Cleanse, wards,
## Quicken, Detonate by the attack range rule, a Stoneskin/Block-paying ground
## consume) choose a role only when the card has no primary role, so Capacitor
## stays a shield, Smelling Salts stays a boot and Cinder Second stays a shield
## while Magma Vent and Immolation read as attacks.
static func card_role_emblem_key(card: Dictionary) -> String:
	var authored_role: String = str(card.get("role_emblem", ""))
	if CARD_ROLE_EMBLEM_PATHS.has(authored_role):
		return authored_role
	var has_melee_attack: bool = false
	var has_ranged_attack: bool = false
	var has_block: bool = false
	var has_illusion: bool = false
	var has_mobility: bool = false
	var setup_attack: bool = false
	var setup_ranged_attack: bool = false
	var setup_block: bool = false
	var setup_mobility: bool = false
	for action_var: Variant in card.get("actions", []):
		if typeof(action_var) != TYPE_DICTIONARY:
			continue
		var action: Dictionary = action_var as Dictionary
		var action_type: String = str(action.get("type", ""))
		if action_type == "outcrop" and str(action.get("kind", "")) in OFFENSIVE_OUTCROP_KINDS:
			action_type = "offensive_outcrop"
		# A follow-up at the previous target (a Burst's push, Rockburst's Burst)
		# shares the targeting action's role.
		if str(action.get("target", "")) == "previous_target" and action_type in ["force_area", "burst_terrain"]:
			continue
		match action_type:
			"ranged", "all_enemies":
				has_ranged_attack = true
			"melee", "terrain_burst":
				has_melee_attack = true
			"aoe", "push", "pull", "lightning_strikes", "cinder_marks", "gale_force", "umbra_eclipse", "burst_terrain", "destroy_illusion", "meteor_marks", "discharge", "convert_surface", "force_area", "stagger", "offensive_outcrop":
				if int(action.get("range", 0)) > 1:
					has_ranged_attack = true
				else:
					has_melee_attack = true
			"block", "guard_ally", "stoneskin", "frost_armor", "raise_terrain", "outcrop", "mantle", "retaliate", "convert_block_to_stoneskin":
				has_block = true
			"illusion", "illusion_swap":
				has_illusion = true
			"move", "move_toward", "move_away", "blink", "swap":
				has_mobility = true
			"self_flag":
				if str(action.get("flag", "")) in DEFENSIVE_SELF_FLAGS:
					has_block = true
				else:
					has_mobility = true
			"next_attack":
				setup_attack = true
			"detonate":
				if int(action.get("range", 0)) > 1:
					setup_ranged_attack = true
				else:
					setup_attack = true
			"consume_surface":
				for reward_var: Variant in action.get("rewards", []):
					if typeof(reward_var) == TYPE_DICTIONARY and str((reward_var as Dictionary).get("type", "")) in ["block", "stoneskin"]:
						setup_block = true
			"cleanse", "surface_adjacent_enemies":
				setup_block = true
			"quicken":
				setup_mobility = true
	if has_ranged_attack:
		return "attack_ranged"
	if has_melee_attack:
		return "attack_melee"
	if has_block:
		return "block"
	if has_illusion:
		return "illusion"
	if has_mobility:
		return "mobility"
	if setup_ranged_attack:
		return "attack_ranged"
	if setup_attack:
		return "attack_melee"
	if setup_block:
		return "block"
	if setup_mobility:
		return "mobility"
	return ""

static func card_role_emblem_path(card: Dictionary) -> String:
	return str(CARD_ROLE_EMBLEM_PATHS.get(card_role_emblem_key(card), ""))

static func icon_path(icon_key: String) -> String:
	var definition: Dictionary = GRIMOIRE_ICONS.get(icon_key, _icon_definition(icon_key))
	return str(definition.get("path", ""))

static func icon_texture(icon_key: String, presentation: String = "default") -> Texture2D:
	# Toolbar variants belong to the same audited identity as their detailed art.
	var path: String = icon_path(icon_key)
	if presentation == "toolbar":
		path = str(_icon_definition(icon_key).get("toolbar_path", path))
	return AssetLoader.load_texture(path)

static func label(icon_key: String) -> String:
	if icon_key in CONTEXTUAL_ART: return ""
	if MARKED_MOVE_DESCRIPTIONS.has(icon_key): return str(_icon_definition(icon_key)["label"])
	return Glossary.name_for(icon_key, str(_icon_definition(icon_key).get("label", icon_key.capitalize())))

static func description(icon_key: String, amount: Variant = null) -> String:
	if icon_key in CONTEXTUAL_ART: return ""
	# Dormant engine/test support only; Flurry has no shipped card or glossary topic.
	if icon_key == "flurry": return "Repeat this card once per Card Play left, spending them all."
	if MARKED_MOVE_DESCRIPTIONS.has(icon_key): return str(MARKED_MOVE_DESCRIPTIONS[icon_key])
	return Glossary.definition(icon_key, label(icon_key), amount)

static func _icon_definition(icon_key: String) -> Dictionary:
	if KEYWORDS.has(icon_key):
		return KEYWORDS.get(icon_key, {}) as Dictionary
	return SKILL_ICONS.get(icon_key, {}) as Dictionary

static func tooltip(icon_key: String, amount: Variant = null) -> String:
	var text: String = label(icon_key)
	var detail: String = description(icon_key, amount)
	if text.is_empty(): return detail
	return text if detail.is_empty() else "%s\n%s" % [text, detail]

static func tooltip_entries_for_rows(
	rows: Array,
	leading_icon_keys: Array = []
) -> Array[Dictionary]:
	var entries: Array[Dictionary]
	var seen: Dictionary = {}
	var cleanse_statuses: Array = []
	var has_sweeping_damage: bool = false
	var has_light_placement: bool = false
	for row_var: Variant in rows:
		if typeof(row_var) == TYPE_ARRAY:
			for token_var: Variant in row_var:
				if typeof(token_var) == TYPE_DICTIONARY:
					cleanse_statuses.append_array(token_var.get("cleanse_statuses", []))
					if token_var.get("icon") == "all_enemies" and token_var.has("damage_target_tooltip") and bool(token_var.get("card_keyword", true)):
						has_sweeping_damage = true
					if token_var.get("icon") == "illuminate" and typeof(_tooltip_amount(token_var)) in [TYPE_INT, TYPE_FLOAT] and bool(token_var.get("card_keyword", true)):
						has_light_placement = true
	for icon_key_var: Variant in leading_icon_keys:
		var leading_icon_key: String = str(icon_key_var)
		if cleanse_statuses.has(leading_icon_key):
			continue
		if leading_icon_key == "all_enemies" and has_sweeping_damage:
			continue
		_append_tooltip_entry(entries, seen, leading_icon_key, tooltip(leading_icon_key))
	for row_var: Variant in rows:
		if typeof(row_var) != TYPE_ARRAY:
			continue
		for token_var: Variant in row_var as Array:
			if typeof(token_var) != TYPE_DICTIONARY:
				continue
			var token: Dictionary = (token_var as Dictionary).duplicate()
			if not bool(token.get("card_keyword", true)): continue
			if str(token.get("kind", "")) == "aoe_pattern": continue
			var term: String = str(token.get("card_term", ""))
			if term.is_empty():
				term = str(token.get("glossary_key", token.get("icon", "")))
			if cleanse_statuses.has(term):
				continue
			if str(token.get("kind", "")) == "surface_condition":
				if token.get("panel_id") == "only_light" and has_light_placement:
					continue
				var surface_key: String = str(token.get("icon", "surface"))
				var keyword_condition: bool = token.has("state_condition") or token.has("scale_bonus") or str(token.get("panel_id", "")) in ["retaliate_illusion_reflect", "illusion_nearby"]
				_append_tooltip_entry(entries, seen, surface_key, token_tooltip(token, true, false) if keyword_condition else tooltip(surface_key), term, str(token.get("card_title", "")), str(token.get("diagram_tooltip", "")), _tooltip_amount(token))
				continue
			if str(token.get("kind", "")) in ["text", "rules_text"]:
				continue
			var icon_key: String = str(token.get("icon", ""))
			# Placement detail stays available to shared intent tokens. Card ground
			# panels use the glossary, except the authored conversion sentence.
			var card_tip: String = token_tooltip(token, true, false)
			if icon_key == "all_enemies" and has_sweeping_damage and card_tip == tooltip(icon_key):
				continue
			if token.has("surface") and str(token.get("panel_id", "")) != "ice_to_electrified":
				var ground_token: Dictionary = token.duplicate()
				ground_token["tooltip"] = tooltip(icon_key)
				card_tip = token_tooltip(ground_token, false, false)
			_append_tooltip_entry(entries, seen, icon_key, card_tip, term, str(token.get("card_title", "")), str(token.get("diagram_tooltip", "")), _tooltip_amount(token))
	return entries

static func _append_tooltip_entry(
	entries: Array[Dictionary],
	seen: Dictionary,
	icon_key: String,
	tooltip_text: String,
	glossary_key: String = "",
	title_override: String = "",
	diagram_tooltip: String = "",
	amount: Variant = null
) -> void:
	var normalized_tooltip: String = tooltip_text.strip_edges()
	if normalized_tooltip.is_empty():
		normalized_tooltip = tooltip(icon_key)
	var parts: PackedStringArray = normalized_tooltip.split("\nModified by:\n", true, 1)
	var base_tooltip: String = parts[0]
	if diagram_tooltip.is_empty():
		var display: String = PatternText.display_rules(base_tooltip)
		if display != base_tooltip: diagram_tooltip = display
	var semantic_key: String = "%s\u001f%s" % [glossary_key if not glossary_key.is_empty() else icon_key, base_tooltip]
	if icon_key.is_empty():
		return
	if not seen.has(semantic_key):
		var texture: Texture2D = icon_texture(icon_key)
		if texture == null:
			return
		seen[semantic_key] = entries.size()
		entries.append({
			"icon": icon_key,
			"texture": texture,
			"tooltip": Glossary.fill_amount(base_tooltip, amount),
			"semantic_key": semantic_key,
		})
	# Preserve the first position, but collect every distinct modifier line even
	# when the first occurrence was plain (e.g. a printed keyword bonus).
	var entry: Dictionary = entries[int(seen[semantic_key])]
	var previous_parts: PackedStringArray = str(entry["tooltip"]).split("\nModified by:\n", true, 1)
	var modifier_lines := PackedStringArray()
	if previous_parts.size() > 1:
		modifier_lines = previous_parts[1].split("\n", false)
	if parts.size() > 1:
		for line: String in parts[1].split("\n", false):
			if not modifier_lines.has(line):
				modifier_lines.append(line)
	var final_tooltip: String = Glossary.fill_amount(previous_parts[0], amount)
	if not modifier_lines.is_empty():
		final_tooltip = "%s\nModified by:\n%s" % [final_tooltip, "\n".join(modifier_lines)]
	var copy: Dictionary = _tooltip_entry_copy(glossary_key if not glossary_key.is_empty() else icon_key, final_tooltip, title_override)
	entry["glossary_key"] = glossary_key if not glossary_key.is_empty() else icon_key
	entry["title"] = str(copy.get("title", label(icon_key)))
	entry["description"] = str(copy.get("description", ""))
	if not diagram_tooltip.is_empty():
		var diagram: String = str(entry.get("display_description", "")).get_slice("\nModified by:\n", 0)
		if diagram.is_empty():
			diagram = _tooltip_entry_copy(glossary_key if not glossary_key.is_empty() else icon_key, diagram_tooltip, title_override)["description"]
		entry["display_description"] = Glossary.fill_amount(diagram, amount) + ("\nModified by:\n" + "\n".join(modifier_lines) if not modifier_lines.is_empty() else "")
	entry["tooltip"] = final_tooltip

static func _tooltip_entry_copy(icon_key: String, tooltip_text: String, title_override: String = "") -> Dictionary:
	var default_title: String = title_override if not title_override.is_empty() else label(icon_key)
	var lines: PackedStringArray = tooltip_text.split("\n", false)
	var body_start: int = 0
	var title_text: String = default_title
	if not lines.is_empty():
		var first_line: String = lines[0].strip_edges()
		var first_lower: String = first_line.to_lower()
		var default_lower: String = default_title.to_lower()
		if first_lower == default_lower:
			title_text = first_line
			body_start = 1
	var body_lines := PackedStringArray()
	for index: int in range(body_start, lines.size()):
		var body_line: String = lines[index].strip_edges()
		if not body_line.is_empty():
			body_lines.append(body_line)
	return {
		"title": title_text,
		"description": "\n".join(body_lines),
	}

static func token_tooltip(token: Dictionary, card_panel: bool = false, fill_amount: bool = true) -> String:
	if str(token.get("kind", "")) == "aoe_pattern" and not bool(token.get("pattern_has_detail", false)): return ""
	var icon_key: String = str(token.get("icon", ""))
	var text: String = ""
	if token.has("damage_target_tooltip"):
		text = "%s\n%s" % [label(icon_key), token["damage_target_tooltip"]]
	elif card_panel and token.has("card_tooltip"):
		text = str(token["card_tooltip"])
	elif token.has("tooltip"):
		text = str(token["tooltip"])
	elif not icon_key.is_empty():
		text = tooltip(icon_key)
	if fill_amount: text = Glossary.fill_amount(text, _tooltip_amount(token))
	var modifier_lines: PackedStringArray = _modifier_tooltip_lines(token)
	if modifier_lines.is_empty():
		return text
	return "%s\nModified by:\n%s" % [text, "\n".join(modifier_lines)]

static func _tooltip_amount(token: Dictionary) -> Variant:
	var amount: Variant = token.get("tooltip_amount", token.get("value"))
	if token.get("icon") == "health_cost" and amount is String:
		return str(amount).trim_prefix("−").trim_prefix("-")
	return amount

static func token_value_text(token: Dictionary) -> String:
	if not token.has("value"):
		return ""
	var value: Variant = token.get("value", "")
	if value == null or typeof(value) == TYPE_BOOL:
		return ""  # Flag riders show their icon only, never "true".
	return str(int(value)).replace("-", "−") if typeof(value) in [TYPE_INT, TYPE_FLOAT] else str(value)

static func move_title_replaces_token_word(title: String, token: Dictionary) -> bool:
	var value: Variant = token.get("value")
	if not value is String: return false
	var word: String = value.strip_edges()
	return (
		not word.is_empty()
		and word.nocasecmp_to(title.strip_edges()) == 0
		and str(token.get("kind", "")) not in ["text", "aoe_pattern"]
		and not icon_path(str(token.get("icon", ""))).is_empty()
	)

static func token_for(icon_key: String, value: Variant = null, tone: String = "neutral", tooltip_override: Variant = "", modifiers: Array = [], base_value: Variant = null) -> Dictionary:
	var token: Dictionary = {
		"icon": icon_key,
		"tone": tone
	}
	if value != null:
		token["value"] = value
	if typeof(tooltip_override) == TYPE_DICTIONARY:
		token.merge(tooltip_override)
	elif not str(tooltip_override).is_empty():
		token["tooltip"] = str(tooltip_override)
	if not modifiers.is_empty():
		token["modifiers"] = modifiers.duplicate(true)
		token["modified"] = true
		if base_value != null:
			token["base_value"] = base_value
	return token

static func duration_token(value: Variant) -> Dictionary:
	var token: Dictionary = token_for("time", value, "neutral", tooltip("turns"))
	token["glossary_key"] = "turns"
	return token

static func text_token(text: String, tone: String = "neutral", tooltip_override: Variant = "") -> Dictionary:
	var token: Dictionary = {
		"kind": "text",
		"value": text,
		"tone": tone
	}
	if typeof(tooltip_override) == TYPE_DICTIONARY:
		token.merge(tooltip_override)
	elif not str(tooltip_override).is_empty():
		token["tooltip"] = str(tooltip_override)
	return token

static func element_icon_key(element_id: String) -> String:
	return "element_%s" % str(element_id)

static func icon_text_token(icon_key: String, text: String, tooltip_override: Variant = "") -> Dictionary:
	var token: Dictionary = token_for(icon_key, text, "neutral", tooltip_override)
	# Keep authored text intact in summaries as well as beside the icon.
	# Otherwise a caption such as "Burrow" becomes "Burrow Burrow" in plain text.
	token["plain_text"] = text
	return token

static func token_is_modified(token: Dictionary) -> bool:
	return bool(token.get("modified", false)) or not (token.get("modifiers", []) as Array).is_empty()

static func _token_for_action_field(action: Dictionary, icon_key: String, field: String, value: Variant = null, tone: String = "neutral", tooltip_override: Variant = "", base_value: Variant = null, extra_modifiers: Array = []) -> Dictionary:
	var modifiers: Array = _action_modifiers_for_field(action, field)
	for modifier_var: Variant in extra_modifiers:
		if typeof(modifier_var) == TYPE_DICTIONARY:
			modifiers.append((modifier_var as Dictionary).duplicate(true))
	var resolved_base_value: Variant = base_value
	if resolved_base_value == null and value != null and not modifiers.is_empty() and typeof(value) in [TYPE_INT, TYPE_FLOAT]:
		resolved_base_value = int(value) - _modifier_amount_total(modifiers)
	var resolved_tone: String = tone
	if resolved_tone == "neutral" and resolved_base_value != null and value != null and typeof(value) in [TYPE_INT, TYPE_FLOAT] and typeof(resolved_base_value) in [TYPE_INT, TYPE_FLOAT]:
		resolved_tone = _value_tone(int(value), int(resolved_base_value))
	var token: Dictionary = token_for(icon_key, value, resolved_tone, tooltip_override, modifiers, resolved_base_value)
	if not field.is_empty():
		token["field"] = field
	return token

static func _action_modifiers_for_field(action: Dictionary, field: String) -> Array:
	var modifiers: Array = []
	if typeof(action.get("_modifiers", {})) != TYPE_DICTIONARY:
		return modifiers
	var modifiers_by_field: Dictionary = action.get("_modifiers", {}) as Dictionary
	var modifier_keys: Array = ["_action"]
	if field != "_action":
		modifier_keys.append(field)
	for key: String in modifier_keys:
		if key.is_empty():
			continue
		if typeof(modifiers_by_field.get(key, [])) != TYPE_ARRAY:
			continue
		for modifier_var: Variant in modifiers_by_field.get(key, []):
			if typeof(modifier_var) == TYPE_DICTIONARY:
				modifiers.append((modifier_var as Dictionary).duplicate(true))
	return modifiers

static func _option_modifiers_for_field(options: Dictionary, field: String) -> Array:
	var modifiers: Array = []
	var field_key: String = "%s_modifiers" % field
	if typeof(options.get(field_key, [])) == TYPE_ARRAY:
		for modifier_var: Variant in options.get(field_key, []):
			if typeof(modifier_var) == TYPE_DICTIONARY:
				modifiers.append((modifier_var as Dictionary).duplicate(true))
	if typeof(options.get("modifiers_by_field", {})) == TYPE_DICTIONARY:
		var by_field: Dictionary = options.get("modifiers_by_field", {}) as Dictionary
		if typeof(by_field.get(field, [])) == TYPE_ARRAY:
			for modifier_var: Variant in by_field.get(field, []):
				if typeof(modifier_var) == TYPE_DICTIONARY:
					modifiers.append((modifier_var as Dictionary).duplicate(true))
	return modifiers

static func _modifier_amount_total(modifiers: Array) -> int:
	var total: int = 0
	for modifier_var: Variant in modifiers:
		if typeof(modifier_var) != TYPE_DICTIONARY:
			continue
		total += int((modifier_var as Dictionary).get("amount", 0))
	return total

static func _modifier_tooltip_lines(token: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = []
	for modifier_var: Variant in token.get("modifiers", []):
		if typeof(modifier_var) != TYPE_DICTIONARY:
			continue
		var modifier: Dictionary = modifier_var
		var source: String = str(modifier.get("source", "Modifier"))
		var label_text: String = str(modifier.get("label", ""))
		if label_text.is_empty() and int(modifier.get("amount", 0)) != 0:
			label_text = ("%+d" % int(modifier.get("amount", 0))).replace("-", "−")
		var detail: String = str(modifier.get("detail", ""))
		var line: String = source
		if not label_text.is_empty():
			line = "%s %s" % [line, label_text]
		if not detail.is_empty():
			line = "%s · %s" % [line, detail]
		lines.append(line)
	return lines

static func rows_for_actions(actions: Array, options_by_index: Array = [], card: Dictionary = {}) -> Array:
	var rows: Array = []
	var previous_action_row_index: int = -1
	for index: int in range(actions.size()):
		if typeof(actions[index]) != TYPE_DICTIONARY:
			continue
		var action: Dictionary = actions[index] as Dictionary
		var options: Dictionary = {}
		if index < options_by_index.size() and typeof(options_by_index[index]) == TYPE_DICTIONARY:
			options = options_by_index[index]
		var row: Array = tokens_for_action(action, options)
		if not card.is_empty(): row = CardArea.tokens(row, action, actions, true)
		previous_action_row_index = append_action_row(rows, action, row, previous_action_row_index)
		var guardian_row: Array = tokens_for_guardian_rule(action)
		if not guardian_row.is_empty(): rows.append(guardian_row)
		var bonus_row: Array = tokens_for_surface_bonus(action)
		if not card.is_empty(): bonus_row = CardArea.tokens(bonus_row, action, actions)
		if not bonus_row.is_empty():
			rows.append(bonus_row)
		var riders: Array = keyword_rider_rows(action)
		if not card.is_empty():
			for rider_index: int in range(riders.size()): riders[rider_index] = CardArea.tokens(riders[rider_index], action, actions)
		rows.append_array(riders)
	return rows

static func append_action_row(rows: Array, action: Dictionary, row: Array, previous_action_row_index: int = -1) -> int:
	if row.is_empty():
		return previous_action_row_index
	if (bool(action.get("reuse_previous_target", false)) or str(action.get("target", "")) == "previous_target") and previous_action_row_index >= 0 and previous_action_row_index < rows.size():
		var shared_row: Array = (rows[previous_action_row_index] as Array).duplicate(true)
		for token_var: Variant in row:
			if typeof(token_var) == TYPE_DICTIONARY and _duplicates_shared_target_token(shared_row, token_var as Dictionary):
				continue
			shared_row.append(token_var)
		for token_index: int in range(shared_row.size()):
			if typeof(shared_row[token_index]) != TYPE_DICTIONARY:
				continue
			var token: Dictionary = (shared_row[token_index] as Dictionary).duplicate(true)
			token["keep_row_together"] = true
			shared_row[token_index] = token
		rows[previous_action_row_index] = shared_row
		return previous_action_row_index
	rows.append(row)
	return rows.size() - 1

static func _duplicates_shared_target_token(row: Array, candidate: Dictionary) -> bool:
	for existing_var: Variant in row:
		if typeof(existing_var) != TYPE_DICTIONARY:
			continue
		var existing: Dictionary = existing_var
		if str(candidate.get("icon", "")) == "range" and str(existing.get("icon", "")) == "range" and existing.get("value", null) == candidate.get("value", null):
			return true
		if str(candidate.get("kind", "")) == "aoe_pattern" and str(existing.get("kind", "")) == "aoe_pattern" and _same_pattern(candidate.get("pattern", []), existing.get("pattern", [])):
			return true
	return false

static func _same_pattern(left: Array, right: Array) -> bool:
	if left.size() != right.size():
		return false
	for offset: Variant in left:
		if not right.has(offset):
			return false
	return true

static func rows_for_card(card: Dictionary, options_by_index: Array = []) -> Array:
	var rows: Array = cost_rows_for_card(card)
	rows.append_array(rows_for_actions(card.get("actions", []), options_by_index, card))
	rows.append_array(keyword_rows_for_card(card))
	rows.append_array(rules_text_rows_for_card(card))
	return CardArea.patterns(rows)

# Card-level Follow-up / Empower segments: keyword icon, Empower cost, then the
# bonus. `state` marks a segment active when its bonus is already in the rows.
static func keyword_rows_for_card(card: Dictionary, state: Dictionary = {}, project: Callable = Callable()) -> Array:
	var rows: Array = []
	var printed: Array = card.get("actions", []) as Array
	var follow_up: Variant = card.get("follow_up", null)
	if typeof(follow_up) == TYPE_DICTIONARY and not (follow_up as Dictionary).is_empty():
		var active: bool = bool(state.get("follow_up", false))
		var row: Array = [token_for("follow_up", "✓" if active else null, "bonus" if active else "neutral", PanelText.copy("follow_up", {"active": " · active" if active else ""}))]
		row[0]["keyword_segment"] = "follow_up"
		row[0]["active"] = active
		row.append_array(tokens_for_keyword_bonus(printed, follow_up as Dictionary, "bonus" if active else "condition"))
		rows.append(row)
	var empower: Variant = card.get("empower", null)
	if typeof(empower) == TYPE_DICTIONARY and not (empower as Dictionary).is_empty():
		var active: bool = bool(state.get("empowered", false))
		var tone: String = "bonus" if active else "condition"
		var spec: Dictionary = preload("res://scripts/card_empower_panel.gd").projected_spec(card, empower, project, bool(state.get("follow_up", false)))
		var bonus_tokens: Array = tokens_for_keyword_bonus(printed, spec, tone)
		var row: Array = [token_for("empower", "✓" if active else null, "bonus" if active else "neutral", empower_copy(card, active, spec, bonus_tokens))]
		row[0]["keyword_segment"] = "empower"
		row[0]["active"] = active
		var cost: Dictionary = (empower as Dictionary).get("cost", {}) as Dictionary
		if bool(cost.get("exhaust", false)):
			row.append(token_for("exhaust", null, "neutral", PanelText.copy("unchanged_empower_cost_exhaust_this_card")))
		if int(cost.get("health", 0)) > 0:
			row.append(token_for("health_cost", "−%d" % int(cost.get("health", 0)), "neutral", PanelText.copy("empower_health", {"n": int(cost.get("health", 0))})))
		if int(cost.get("time", 0)) > 0:
			row.append(token_for("time", "+%d" % int(cost.get("time", 0)), "neutral", PanelText.copy("empower_time", {"n": int(cost.get("time", 0))})))
		row.append_array(bonus_tokens)
		rows.append(row)
	return rows

static func empower_copy(card: Dictionary, active: bool = false, spec: Dictionary = {}, bonus_tokens: Array = []) -> Dictionary:
	if spec.is_empty(): spec = card.get("empower", {})
	var cost: String = preload("res://scripts/card_keyword_rules.gd").empower_cost_label(spec.get("cost", {}))
	var values: Dictionary = {"active": " · active" if active else ""}
	if cost.is_empty():
		return PanelText.copy("empower", values)
	var bonus: String = preload("res://scripts/card_empower_panel.gd").bonus_copy(card, spec)
	if bool(spec.get("repeat_first", false)):
		bonus = str(PanelText.copy("unchanged_empower_repeat_this_card_s_first_action")["card_tooltip"]).trim_suffix(".")
	elif bonus.is_empty():
		if bonus_tokens.is_empty():
			bonus_tokens = tokens_for_keyword_bonus(card.get("actions", []), spec)
		var parts := PackedStringArray()
		for token: Dictionary in bonus_tokens:
			var icon: String = str(token.get("icon", ""))
			var amount: String = token_value_text(token)
			if amount.is_valid_int() and icon in ["melee", "ranged", "aoe", "burst", "pierce"]:
				parts.append("%+d damage" % int(amount))
			elif amount.is_valid_int() and icon in ["push", "pull"]:
				parts.append("%s %s" % [label(icon), PanelText.tiles(int(amount))])
			else:
				parts.append(plain_text_for_tokens([token]))
		bonus = PanelText.join_names(parts)
	if bonus.is_empty():
		return PanelText.copy("empower", values)
	values.merge({"cost": cost, "bonus": bonus})
	return PanelText.copy("empower_for", values)

static func tokens_for_keyword_bonus(printed_actions: Array, spec: Dictionary, tone: String = "condition") -> Array:
	var tokens: Array = []
	if bool(spec.get("repeat_first", false)) and not printed_actions.is_empty() and typeof(printed_actions[0]) == TYPE_DICTIONARY:
		# Show the repeat as the first action's own tokens, as appended actions are.
		for token_var: Variant in CardArea.tokens(tokens_for_action(printed_actions[0] as Dictionary), printed_actions[0], printed_actions, true):
			var token: Dictionary = (token_var as Dictionary).duplicate(true)
			if str(token.get("tone", "neutral")) == "neutral":
				token["tone"] = tone
			token.merge(PanelText.copy("unchanged_empower_repeat_this_card_s_first_action"))
			tokens.append(token)
	for mod_var: Variant in spec.get("mods", []):
		if typeof(mod_var) != TYPE_DICTIONARY:
			continue
		var mod: Dictionary = mod_var
		var index: int = int(mod.get("action", -1))
		var action: Dictionary = printed_actions[index] as Dictionary if index >= 0 and index < printed_actions.size() and typeof(printed_actions[index]) == TYPE_DICTIONARY else {}
		var added: Dictionary = mod.get("add", {}) as Dictionary
		for field_var: Variant in added.keys():
			var field: String = str(field_var)
			tokens.append(token_for(_keyword_field_icon(action, field), ("%+d" % int(added[field_var])).replace("-", "−"), tone))
		var assigned: Dictionary = mod.get("set", {}) as Dictionary
		for field_var: Variant in assigned.keys():
			var field: String = str(field_var)
			var value: Variant = assigned[field_var]
			match field:
				"pattern":
					var pattern_token: Dictionary = _aoe_pattern_token({"pattern": value, "range": int(action.get("range", 0))})
					pattern_token["tone"] = tone
					tokens.append(pattern_token)
				"surface":
					tokens.append(surface_token(str(value)))
				_:
					if typeof(value) == TYPE_BOOL:
						if bool(value):
							tokens.append(token_for(_keyword_field_icon(action, field), null, tone))
					elif typeof(value) in [TYPE_INT, TYPE_FLOAT]:
						# JSON numbers load as floats; card chips print whole numbers.
						tokens.append(token_for(_keyword_field_icon(action, field), str(int(value)), tone))
					else:
						tokens.append(token_for(_keyword_field_icon(action, field), str(value), tone))
	for appended_var: Variant in spec.get("append", []):
		if typeof(appended_var) != TYPE_DICTIONARY:
			continue
		for token_var: Variant in CardArea.tokens(tokens_for_action(appended_var as Dictionary), appended_var, printed_actions, true):
			var token: Dictionary = (token_var as Dictionary).duplicate(true)
			if str(token.get("tone", "neutral")) == "neutral":
				token["tone"] = tone
			tokens.append(token)
	return tokens

static func _keyword_field_icon(action: Dictionary, field: String) -> String:
	match field:
		"damage":
			if str(action.get("type", "")) in ["aoe", "convert_surface", "discharge", "meteor_marks", "destroy_illusion", "burst_terrain"]:
				return CardArea.attack_type(action)
			return _damage_icon_for_action(action, _damage_bonus_fallback_icon(action))
		"amount":
			var action_key: String = action_icon_key(action)
			return action_key if not action_key.is_empty() else "range"
		"health":
			return "illusion" if str(action.get("type", "")) == "illusion" else "health"
	return field if KEYWORDS.has(field) else action_icon_key(action)

# Per-hit rider rows: target state bonuses
# and scale bonuses (per Stoneskin or tile moved this turn).
static func keyword_rider_rows(action: Dictionary) -> Array:
	var rows: Array = []
	var bonuses: Variant = action.get("state_bonus", [])
	if typeof(bonuses) == TYPE_ARRAY:
		for bonus_var: Variant in bonuses:
			if typeof(bonus_var) != TYPE_DICTIONARY:
				continue
			var bonus: Dictionary = bonus_var
			var row: Array = [state_condition_token(str(bonus.get("state", "")))]
			if int(bonus.get("damage", 0)) != 0:
				row.append(token_for(_damage_icon_for_action(action, _damage_bonus_fallback_icon(action)), ("%+d" % int(bonus.get("damage", 0))).replace("-", "−"), "condition"))
			if int(bonus.get("stagger", 0)) != 0:
				row.append(token_for("stagger", ("%+d" % int(bonus.get("stagger", 0))).replace("-", "−"), "condition"))
			rows.append(row)
	var scale: Variant = action.get("scale_bonus", {})
	if typeof(scale) == TYPE_DICTIONARY and not (scale as Dictionary).is_empty():
		rows.append([scale_bonus_token(action)])
	rows.append_array(surface_family_rider_rows(action))
	for index: int in range(rows.size()): rows[index] = CardArea.tokens(rows[index], action)
	return rows

## Wave-4 surface-family riders (spec/card_mechanics_surfaces.md): consume,
## on_result rewards.
static func surface_family_rider_rows(action: Dictionary) -> Array:
	var rows: Array = []
	var consume: Variant = action.get("consume", null)
	if typeof(consume) == TYPE_DICTIONARY and not str((consume as Dictionary).get("surface", "")).is_empty():
		var spec: Dictionary = consume
		var kind: String = str(spec.get("surface", ""))
		var required: bool = bool(spec.get("required", false))
		var per_hit: bool = bool(spec.get("per_hit", false))
		var condition: Dictionary = surface_condition_token({"surface": kind, "subject": "target", "present": true})
		if required:
			condition["prefix"] = "Only Target on"
			condition["value"] = "Only Target on %s:" % label(surface_icon_key(kind))
			condition["tooltip"] = "Only Target on %s\nThis attack can only target an enemy standing on %s." % [label(surface_icon_key(kind)), label(surface_icon_key(kind))]
		elif per_hit:
			condition["prefix"] = "Each hit on"
			condition["value"] = "Each hit on %s:" % label(surface_icon_key(kind))
		var row: Array = [condition]
		var bonus: int = int(spec.get("bonus_damage", 0))
		if bonus != 0:
			row.append(token_for(_damage_icon_for_action(action, _damage_bonus_fallback_icon(action)), ("%+d" % bonus).replace("-", "−"), "condition"))
		var where: String = "on each tile in the area" if str(action.get("type", "")) == "aoe" else "on each hit enemy's tile" if per_hit else "on the target's tile"
		row.append(token_for("surface_consume", null, "neutral", PanelText.copy("remove_ground", {"ground": label(surface_icon_key(kind)), "where": where})))
		rows.append(row)
	var result: Variant = action.get("on_result", null)
	if typeof(result) == TYPE_DICTIONARY and not (result as Dictionary).is_empty():
		var when: String = str((result as Dictionary).get("when", ""))
		var result_text: String = "on Ice:" if when == "on_ice" else "if the hit kills:" if when == "killed" else "if %s:" % when
		var result_tooltip: String = "If the target stood on Ice when hit, also:" if when == "on_ice" else "If this hit defeats the target, also (on top of the usual Card Play for a kill):"
		var result_row: Array = [text_token(result_text, "neutral", result_tooltip)]
		for reward_var: Variant in (result as Dictionary).get("rewards", []):
			if typeof(reward_var) != TYPE_DICTIONARY:
				continue
			for token_var: Variant in tokens_for_action(reward_var as Dictionary):
				var token: Dictionary = (token_var as Dictionary).duplicate(true)
				token["tone"] = "condition"
				result_row.append(token)
		rows.append(result_row)
	return rows

# `prefix` is the compact card-face label beside the condition icon, short
# enough to keep the condition and its bonus on one hand-card row; `text` keeps
# the full condition for plain-text summaries, and `tooltip` the exact rule.
const STATE_CONDITION_COPY: Dictionary = {
	"light": {"icon": "illuminate", "prefix": "in", "text": "if Target in Light:", "panel": "if_in_light"},
	"exposed": {"icon": "expose", "prefix": "vs", "text": "if the target is already Exposed:", "panel": "if_exposed"},
	"immobilized": {"icon": "immobilize", "prefix": "vs", "text": "if Target Immobilized:", "panel": "if_immobilized"},
	"staggered": {"icon": "stagger", "prefix": "vs", "text": "if Target Staggered:", "panel": "if_staggered"},
	"shocked": {"icon": "shock", "prefix": "vs", "text": "if Target Shocked:", "panel": "if_shocked"},
	"half_hp": {"icon": "health", "prefix": "≤½", "text": "if target at half Health:", "panel": "if_half_health"},
}

static func state_condition_token(condition: String) -> Dictionary:
	var copy: Dictionary = STATE_CONDITION_COPY.get(condition, {"icon": "targeting", "prefix": "vs", "tooltip": condition}) as Dictionary
	var token: Dictionary = text_token(str(copy.get("text", "if %s:" % condition)), "neutral", PanelText.copy(str(copy["panel"])) if copy.has("panel") else str(copy.get("tooltip", "")))
	token["kind"] = "surface_condition"
	token["icon"] = str(copy.get("icon", "targeting"))
	token["prefix"] = str(copy.get("prefix", "if"))
	token["suffix"] = ":"
	token["state_condition"] = condition
	return token

static func scale_bonus_token(action: Dictionary) -> Dictionary:
	var scale: Dictionary = action.get("scale_bonus", {}) as Dictionary
	var per: String = str(scale.get("per", ""))
	var icon: String = "stoneskin" if per == "stoneskin" else "move"
	var suffix: String = ("%+d each (max %d)" % [int(scale.get("damage", 1)), int(scale.get("max", 0))]).replace("-", "−")
	var detail: String = "Stoneskin you have" if per == "stoneskin" else "tile you moved this turn"
	var token: Dictionary = text_token("%s %s" % [label(icon), suffix], "neutral", PanelText.copy("stoneskin_scaling" if per == "stoneskin" else "move_scaling", {"d": int(scale.get("damage", 1)), "detail": detail, "n": int(scale.get("max", 0))}))
	token["kind"] = "surface_condition"
	token["icon"] = icon
	token["prefix"] = ""
	token["suffix"] = suffix
	token["scale_bonus"] = scale.duplicate(true)
	return token
static func card_is_rite(card: Dictionary) -> bool:
	return typeof(card.get("rite", null)) == TYPE_DICTIONARY and not (card["rite"] as Dictionary).is_empty()

## Complete rules text for a card ("Rite:" already means Exhaust); a Rite's
## health cost is appended. Tooltips and plain-text surfaces use this.
static func card_rules_text(card: Dictionary) -> String:
	var text: String = str(card.get("description", ""))
	var health_cost: int = int(card.get("health_cost", 0))
	if card_is_rite(card) and health_cost > 0 and not text.to_lower().contains("health"):
		text = "%s Health cost %d." % [text.strip_edges(), health_cost]
	return text

## A Rite's card face: the cost row (labelled `rite` keyword and health cost)
## carries the Rite label and the cost, so the rules text below starts at the effect.
static func rite_face_rules_text(card: Dictionary) -> String:
	var text: String = str(card.get("description", "")).strip_edges()
	var rite_start: int = text.to_lower().find("rite:")
	if rite_start < 0:
		rite_start = text.find("Rite.")
	if rite_start >= 0:
		text = text.substr(rite_start + 5).strip_edges()
	elif text.begins_with("Rite ("):
		var prefix_end: int = text.find("):")
		if prefix_end >= 0:
			text = text.substr(prefix_end + 2).strip_edges()
	if not text.is_empty():
		text = text.substr(0, 1).to_upper() + text.substr(1)
	text = PatternText.display_rules(text)
	# Keep the last two words together so a short tail such as "draw 1." or
	# "(minimum 1)." never wraps onto a line of its own.
	var last_space: int = text.rfind(" ")
	if last_space > 0:
		text = text.substr(0, last_space) + "\u00a0" + text.substr(last_space + 1)
	return text

static func rite_label_token() -> Dictionary:
	# Condition-style keyword label: the unfamiliar Rite icon is named beside it.
	var token: Dictionary = text_token(label("rite"), "neutral", tooltip("rite"))
	token["kind"] = "surface_condition"
	token["icon"] = "rite"
	token["prefix"] = ""
	token["suffix"] = label("rite")
	token["keyword_label"] = "rite"
	return token

static func rules_text_token(text: String) -> Dictionary:
	var token: Dictionary = text_token(text)
	token["kind"] = "rules_text"
	return token

## Rows after the cost row for a card whose effect is rules text (a Rite).
static func rules_text_rows_for_card(card: Dictionary) -> Array:
	if not card_is_rite(card):
		return []
	var text: String = rite_face_rules_text(card)
	return [[rules_text_token(text)]] if not text.is_empty() else []

static func cost_rows_for_card(card: Dictionary) -> Array:
	var row: Array = []
	if card_is_rite(card):
		row.append(rite_label_token())
	elif bool(card.get("burn", false)):
		row.append(token_for("exhaust", "", "neutral", PanelText.copy("item_once_per_combat") if bool(card.get("_item_once_per_combat", false)) else ""))
	if bool(card.get("consume_on_play", false)):
		row.append(token_for("consume"))
	if bool(card.get("flurry", false)):
		row.append(token_for("flurry"))
	var health_cost: int = int(card.get("health_cost", 0))
	if health_cost > 0:
		row.append(token_for("health_cost", "−%d" % health_cost))
	return [row] if not row.is_empty() else []

# Lob.presentation_action supplies the same resolved values as the landing
# preview. Formatting must never substitute the base enemy damage.
static func lob_text(action: Dictionary) -> String:
	var name: String = "Lob Slag" if str(action.get("type", "")) == "lob_land" else "Lob Slag next turn"
	return "%s · %d / %d" % [name, int(action["center_damage"]), int(action["arm_damage"])]

static func lob_pattern(action: Dictionary, mark_hero: bool = true) -> String:
	var first: String = PatternText.diagram("cross", 0, "hero" if mark_hero else "")
	return first + " " + PatternText.diagram("cross") if int(action.get("lob_cross_count", 1)) > 1 else first

static func lob_diagram_text(action: Dictionary) -> String:
	var count: int = int(action.get("lob_cross_count", 1))
	var center: int = int(action["center_damage"])
	var arm: int = int(action["arm_damage"])
	var detail: String = "Deal %d damage on each central tile and %d damage on each adjacent tile, then leave Fire." % [center, arm] if count > 1 else "Deal %d damage on the central tile and %d damage on each adjacent tile, then leave Fire." % [center, arm]
	if str(action.get("type", "")) == "lob_land":
		return "%s %s" % [lob_pattern(action, false), detail]
	return "%s This enemy Marks tiles%s. On this enemy's next turn, this enemy will %s" % [lob_pattern(action), " on your tile and 2 tiles away" if count > 1 else " on your tile", detail.left(1).to_lower() + detail.substr(1)]

static func marked_move_text(action: Dictionary) -> String:
	match str(action.get("type", "")):
		"lob_mark":
			return LOB_TWO_CROSS_DESCRIPTION if int(action.get("lob_cross_count", 1)) > 1 else description("lob")
		"lob_land": return lob_diagram_text(action)
		"icefall_land": return "Marked tiles take the hit and turn to Ice."
	return description(action_icon_key(action))

static func tokens_for_action(action: Dictionary, options: Dictionary = {}) -> Array:
	var action_type: String = str(action.get("type", ""))
	var tokens: Array = []
	var enemy: bool = str(options.get("actor_kind", "")) == "enemy"
	var razor_dive: bool = enemy and _is_razor_dive(action)
	if preload("res://scripts/boss_area_rules.gd").marked(action) or action_type == "erupt" or razor_dive:
		tokens.append(token_for("marked"))
	match action_type:
		"upheaval_mark":
			tokens.append(token_for("upheaval", int(action["health"])))
		"lob_mark":
			var damage: Array = [int(action["center_damage"]), int(action["arm_damage"])]
			var detail: String = ("Deal %d damage on each central tile and %d damage on each adjacent tile." if int(action.get("lob_cross_count", 1)) > 1 else "Deal %d damage on the central tile and %d damage on each adjacent tile.") % damage
			tokens = _lob_pattern_tokens(action, true)
			tokens.append_array([token_for("marked"), token_for("ranged", damage[0], "neutral", detail), surface_token(str(action["surface"]))])
			return tokens
		"lob_land":
			tokens = _lob_pattern_tokens(action, false)
			tokens.append(token_for("lob", int(action["center_damage"]), "neutral", marked_move_text(action)))
			# Text-only surfaces need the resolved arm damage as well as the badge.
			tokens.back()["plain_text"] = lob_text(action)
			return tokens
		"icefall_mark":
			tokens.push_front(_marked_pattern("icefall", true))
			tokens.append(token_for("icefall", int(action.get("impact_damage", 5))))
			tokens.append(token_for("range", int(action.get("range", 5))))
		"icefall_land":
			tokens.append(token_for("icefall", int(action.get("damage", 5)), "neutral", marked_move_text(action)))
		"call_wind":
			tokens.append(token_for("wind", int(action.get("rounds", 2))))
			var wind_push: int = int(action.get("push", 1))
			tokens.append(token_for("push", wind_push, "neutral", "Gust Pushes units %s downwind." % PanelText.tiles(wind_push)))
		"veil_blink":
			tokens.append(_token_for_action_field(action, "blink", "range", int(action.get("range", 4))))
			tokens.back()["tooltip"] = FADE_DESCRIPTION
		"burrow":
			tokens.append(icon_text_token(action_icon_key(action), "Burrow", tooltip("burrow")))
		"erupt":
			var erupt_push: int = int(action.get("push", 1))
			var erupt_tokens: Array = [token_for("erupt", int(action.get("damage", 0))),
				token_for("push", erupt_push, "neutral", "Pushes each unit adjacent to this enemy %s away and moves any unit on its tile aside." % PanelText.tiles(erupt_push)),
				surface_token(str(action.get("surface", "rubble")))]
			# The combat Burrow view uses these tokens without the guardian riders.
			_append_self_expose(erupt_tokens, action)
			return erupt_tokens
		"kindle":
			tokens.append(icon_text_token(action_icon_key(action), "Burst +%d" % int(action.get("amount", 0)), "This enemy's Burst deals %d more damage." % int(action.get("amount", 0))))
		"cost":
			if bool(action.get("exhaust", false)):
				tokens.append(token_for("exhaust"))
			var health_cost: int = int(action.get("health", action.get("health_cost", 0)))
			if health_cost > 0:
				tokens.append(token_for("health_cost", "−%d" % health_cost))
		"exhaust":
			tokens.append(token_for("exhaust"))
		"consume":
			tokens.append(token_for("consume"))
		"health_cost":
			var health_cost: int = int(action.get("amount", action.get("health", 0)))
			if health_cost > 0:
				tokens.append(token_for("health_cost", "−%d" % health_cost))
		"move", "move_toward":
			tokens.append(_token_for_action_field(action, "move", "range", int(action.get("range", 0))))
		"move_away":
			tokens.append(_token_for_action_field(action, "retreat", "range", int(action.get("range", 0))))
		"blink":
			tokens.append(_token_for_action_field(action, "blink", "range", int(action.get("range", 0))))
			if int(action.get("range_in_light", 0)) > 0:
				tokens.append(state_condition_token("light"))
				tokens.append(_token_for_action_field(action, "range", "range_in_light", int(action["range_in_light"])))
		"melee":
			_append_damage_token(tokens, _damage_icon_for_action(action, "melee"), action, options)
			if int(action.get("range", 0)) > 1:
				tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0))))
			_append_keyword_tokens(tokens, action)
		"ranged":
			# A zero-damage throw (Throwing Net) only carries statuses, like a
			# zero-damage area: no 0 damage chip unless something adds damage.
			if int(action.get("damage", 0)) > 0 or int(options.get("final_damage", 0)) > 0:
				_append_damage_token(tokens, _damage_icon_for_action(action, "ranged"), action, options)
			if bool(action.get("ignore_los", false)):
				var unlimited: bool = int(action.get("range", 0)) >= 99
				tokens.append(_token_for_action_field(action, "range", "range", "∞" if unlimited else int(action.get("range", 0)), "neutral", PanelText.copy("range_unlimited" if unlimited else "range_ignore_los")))
			else:
				tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0))))
			if bool(action.get("also_hits_near_illusions", false)):
				tokens.append(_labelled_icon_token("illusion", "+ adjacent to", "", PanelText.copy("illusion_nearby")))
			_append_keyword_tokens(tokens, action)
			if bool(action.get("shock_all_hits", false)):
				for token_index: int in range(tokens.size()):
					if str((tokens[token_index] as Dictionary).get("icon", "")) == "shock":
						(tokens[token_index] as Dictionary).merge(PanelText.copy("shock_all_hits"))
		"aoe":
			# A facing-aimed area starts on an adjacent tile, like a melee strike:
			# the pattern token carries its reach, so no range chip is shown.
			var aims_facing: bool = str(action.get("aim", "")) == "facing"
			# A zero-damage area (Caltrops) is a status/ground placement, like a
			# zero-damage push: it shows no damage chip unless something adds damage.
			if int(action.get("damage", 0)) > 0 or int(options.get("final_damage", 0)) > 0:
				# The aim tile needs range/LOS; the area hit also reaches unseen foes.
				_append_damage_token(tokens, _damage_icon_for_action(action, "aoe"), action, options)
			if int(action.get("range", 0)) > 0 and not aims_facing and not razor_dive:
				tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0))))
			if str(action.get("committed_shape", action.get("guardian_shape", ""))).is_empty():
				tokens.append(_aoe_pattern_token(action, enemy))
			_append_keyword_tokens(tokens, action)
		"push":
			_append_optional_hit_token(tokens, action, options)
			if int(action.get("range", 0)) > 1:
				tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0))))
			_append_keyword_tokens(tokens, action)
			# Authored sideways force (Crosswind) may push in any open direction.
			var push_tooltip: Variant = PanelText.copy("title_sentence_push_any", {"n": int(action.get("amount", 0))}) if bool(action.get("_allow_sideways_force", false)) else ""
			tokens.append(_token_for_action_field(action, "push", "amount", int(action.get("amount", 0)), "neutral", push_tooltip))
		"pull":
			_append_optional_hit_token(tokens, action, options)
			if int(action.get("range", 0)) > 1:
				tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0))))
			_append_keyword_tokens(tokens, action)
			tokens.append(_token_for_action_field(action, "pull", "amount", int(action.get("amount", 0))))
		"surface":
			tokens.append(surface_token(str(action.get("surface", ""))))
			if int(action.get("range", 0)) > 0:
				tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0))))
			if (action.get("pattern", []) as Array).size() > 1:
				tokens.append(_aoe_pattern_token(action))
		"detonate":
			# Burst N: a follow-up names its condition ("On Fire:"); a standalone
			# Burst names the ground it destroys.
			var fuel: String = str(action.get("_detonate_surface", action.get("detonate_surface", "fire")))
			if not fuel.is_empty():
				if str(action.get("target", "")) == "previous_target" or bool(action.get("after_attack", false)):
					tokens.append(burst_condition_token(fuel, "hits" if str(action.get("sources", "")) == "hits" else "tiles" if (action.get("pattern", []) as Array).size() > 1 else "target"))
				else:
					tokens.append(surface_token(fuel, _panel_line("burst_ground")))
			_append_damage_token(tokens, "burst", action, options)
			if bool(action.get("pierce", false)):
				tokens.append(_token_for_action_field(action, "pierce", "pierce"))
			if int(action.get("range", 0)) > 0:
				tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0))))
			if (action.get("pattern", []) as Array).size() > 1 and str(action.get("target", "")) != "previous_target" and not bool(action.get("after_attack", false)):
				tokens.append(_aoe_pattern_token(action))
			_append_keyword_tokens(tokens, action)
			if not str(action.get("leave_surface", "")).is_empty():
				tokens.append(surface_token(str(action.get("leave_surface", "")), _panel_line("burst_leaves_ground" if str(action.get("leave_surface_on", "")) == "tiles_hit" else "burst_leaves_ground_destroyed")))
			if bool(action.get("spare_player", false)):
				tokens.append(text_token("spares you", "neutral", PanelText.copy("burst_spares_you")))
		"consume_surface":
			var removed_ground: String = str(action.get("surface", ""))
			var removal_where: String = "in the area" if not (action.get("pattern", []) as Array).is_empty() else "on the tile"
			tokens.append(token_for("surface_consume", null, "neutral", PanelText.copy("remove_ground", {"ground": label(surface_icon_key(removed_ground)), "where": removal_where})))
			tokens.append(surface_token(removed_ground))
			for reward_var: Variant in action.get("rewards", []):
				if typeof(reward_var) == TYPE_DICTIONARY:
					var reward: Dictionary = reward_var
					if reward.has("base_amount"):
						tokens.push_front(token_for(action_icon_key(reward), int(reward["base_amount"])))
					tokens.append_array(tokens_for_action(reward))
					if bool(reward.get("per_tile", false)):
						var cap: int = int(reward.get("max", 0))
						var cap_detail: String = " (maximum %d%s)" % [cap, " total" if reward.has("base_amount") else ""] if cap > 0 else ""
						tokens.append(text_token("per tile" + (", max %d" % cap if cap > 0 else ""), "neutral", "Gains this for each tile removed%s." % cap_detail))
		"surface_adjacent_enemies":
			var self_too: bool = bool(action.get("include_self", false))
			var adjacent_detail: String = "Leaves this ground under each adjacent enemy%s." % (" and on your tile" if self_too else "")
			tokens.append(surface_token(str(action.get("surface", "")), adjacent_detail))
			tokens.append(CardArea.orthogonal_neighbors(text_token("adjacent + you" if self_too else "adjacent", "neutral", adjacent_detail), self_too))
		"convert_surface":
			var from_kind: String = str(action.get("surface", "ice"))
			var to_kind: String = str(action.get("to", "electrified"))
			var source_optional: bool = bool(action.get("source_optional", false))
			var convert_detail: String
			if source_optional:
				convert_detail = "Leave Electrified on the tile. On Ice: also leave Electrified on each connected Ice tile."
			else:
				convert_detail = "Turns %s tile%s into %s." % [Glossary.with_article(label(surface_icon_key(from_kind))), (" and every %s tile connected to it" % label(surface_icon_key(from_kind))) if bool(action.get("connected", false)) else "", label(surface_icon_key(to_kind))]
				var from_token: Dictionary = surface_token(from_kind, convert_detail)
				from_token.merge(PanelText.copy("ice_to_electrified", {"legacy": str(from_token.get("tooltip", ""))}))
				tokens.append(from_token)
				tokens.append(text_token("→", "neutral", convert_detail))
			tokens.append(surface_token(to_kind, convert_detail))
			if int(action.get("damage", 0)) > 0 or int(options.get("final_damage", 0)) > 0:
				var delivery: String = CardArea.attack_type(action)
				_append_damage_token(tokens, "ranged" if delivery.is_empty() else delivery, action, options)
			var range_tip: Dictionary = PanelText.copy("unchanged_choose_a_tile_within_this_range") if source_optional else PanelText.copy("range_ice", {"ground": label(surface_icon_key(from_kind))})
			tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0)), "neutral", range_tip))
			_append_keyword_tokens(tokens, action)
		"discharge":
			tokens.append(surface_token("electrified", _panel_line("burst_connected_electrified")))
			_append_damage_token(tokens, "burst", action, options)
			tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0)), "neutral", PanelText.copy("range_electrified")))
			_append_keyword_tokens(tokens, action)
		"all_enemies":
			var selector: String = str(action.get("selector", ""))
			tokens.append(token_for("all_enemies") if selector == "visible" else selector_token(selector))
			if int(action.get("damage", 0)) > 0 or int(options.get("final_damage", 0)) > 0:
				_append_damage_token(tokens, "all_enemies", action, options)
			if int(action.get("range", 0)) > 0:
				tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0)), "neutral", PanelText.copy("range_all")))
			_append_keyword_tokens(tokens, action)
		"meteor_marks":
			var meteor_surface: String = str(action.get("surface", ""))
			var marks_copy: Dictionary = PanelText.copy("meteorfall", {"n": int(options.get("final_damage", action.get("damage", 0)))})
			tokens.append(token_for("cinder_marks", null, "neutral", marks_copy))
			_append_damage_token(tokens, "ranged", action, options)
			# Keep the printed damage chip. Its damage belongs to Cinder Marks.
			var mark_damage: Dictionary = tokens.back()
			mark_damage.merge(marks_copy)
			mark_damage["tooltip"] = marks_copy["card_tooltip"]
			mark_damage["card_keyword"] = false
			tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0)), "neutral", PanelText.copy("range_meteor")))
			if (action.get("pattern", []) as Array).size() > 1:
				tokens.append(_aoe_pattern_token(action))
			if not meteor_surface.is_empty():
				tokens.append(surface_token(meteor_surface, "When Meteorfall lands, leave the shown ground on each Marked tile."))
		"surface_relocate":
			tokens.append(token_for("surface_relocate"))
			if int(action.get("range", 0)) > 0:
				tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0))))
		"block", "guard_ally":
			tokens.append(_token_for_action_field(action, "block", "amount", int(action.get("amount", 0))))
		"stoneskin":
			tokens.append(_token_for_action_field(action, "stoneskin", "amount", int(action.get("amount", 0))))
		"heal", "heal_self", "heal_ally":
			tokens.append(_token_for_action_field(action, "heal", "amount", int(action.get("amount", 0))))
		"draw":
			tokens.append(_token_for_action_field(action, "draw", "amount", int(action.get("amount", 0))))
		"card_play":
			tokens.append(_token_for_action_field(action, "card_play", "amount", int(action.get("amount", 0))))
		"illusion":
			tokens.append(_token_for_action_field(action, "illusion", "health", int(action.get("health", action.get("amount", 0)))))
			_append_illusion_placement_tokens(tokens, action)
			_append_illusion_trait_tokens(tokens, action)
		"illusion_swap":
			tokens.append(token_for("illusion_swap", null, "neutral", PanelText.copy("swap_illusion", {"range": "" if int(action.get("range", 0)) >= 20 else " within range %d" % int(action.get("range", 0))})))
			if int(action.get("range", 0)) < 20:
				tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0)), "neutral", PanelText.copy("unchanged_swap_range")))
			else:
				tokens.append(text_token("any illusion", "neutral", PanelText.copy("unchanged_any_of_your_illusions_on_the_board")))
			if bool(action.get("transfer_block", false)):
				tokens.append(token_for("block", "→", "neutral", PanelText.copy("illusion_block")))
		"destroy_illusion":
			var any_tile: bool = bool(action.get("any_tile", false))
			if any_tile:
				tokens.append(text_token("On one of your illusions:", "neutral", PanelText.copy("burst_illusion_condition")))
			_append_damage_token(tokens, "burst", action, options)
			tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0)), "neutral", PanelText.copy("unchanged_choose_a_tile_within_this_range" if any_tile else "title_sentence_range_illusion")))
			_append_illuminate_rider_tokens(tokens, action)
		"burst_terrain":
			var owned_only: bool = bool(action.get("owned_outcrop_only", false))
			if str(action.get("target", "")) == "previous_target":
				tokens.append(text_token("On an Outcrop or crate:", "neutral", PanelText.copy("burst_terrain_condition")))
			var burst_action: Dictionary = action.duplicate(false)
			burst_action["damage"] = int(action.get("line_damage", action.get("damage", 0))) if owned_only else int(action.get("damage", 0))
			_append_damage_token(tokens, "burst", burst_action, options)
			if owned_only:
				tokens.append(text_token("Outcrop you raised", "neutral", PanelText.copy("burst_outcrop_you_raised")))
			if int(action.get("stagger", 0)) > 0:
				tokens.append(_token_for_action_field(action, "stagger", "stagger", int(action.get("stagger", 0))))
			if int(action.get("range", 0)) > 1:
				tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0)), "neutral", PanelText.copy("title_sentence_range_terrain")))
			if not str(action.get("leave_surface", "")).is_empty():
				tokens.append(surface_token(str(action.get("leave_surface", "")), _panel_line("burst_leaves_ground" if str(action.get("leave_surface_on", "")) == "tiles_hit" else "burst_leaves_ground_destroyed")))
			if bool(action.get("spare_player", false)):
				tokens.append(text_token("spares you", "neutral", PanelText.copy("burst_spares_you")))
		"illuminate":
			var light_range: int = int(action.get("range", 0))
			tokens.append(_token_for_action_field(action, "illuminate", "radius", int(action.get("radius", action.get("amount", 1))), "neutral", PanelText.copy("title_sentence_light" if light_range > 0 else "title_sentence_light_self", {"r": int(action.get("radius", action.get("amount", 1)))})))
			# Range-0 Light is created on the hero's own tile; no placement chip.
			if light_range > 0:
				tokens.append(_token_for_action_field(action, "range", "range", light_range, "neutral", PanelText.copy("range_light")))
		"vision":
			var duration: int = int(action.get("duration", 1))
			var vision: Dictionary = token_for("vision")
			if duration >= 0: vision["tooltip_amount"] = duration
			tokens.append(vision)
			tokens.append(duration_token("∞" if duration < 0 else duration))
		"lightning_strikes":
			_append_damage_token(tokens, "ranged", action, options)
			tokens.append(_enemy_count_cap_token("lightning_strikes", int(action.get("count", 0)),
				"This enemy hits each Marked tile." if enemy else "This enemy hits random tiles."))
			_append_keyword_tokens(tokens, action)
		"summon_minions":
			var minion_name: String = str(preload("res://scripts/game_data.gd").enemy_def(str(action.get("minion_type", "lightning_wisp"))).get("name", "Backup"))
			var count: int = int(action.get("count", 1))
			var summon_text: String = "This enemy adds %s to combat." % minion_name
			if bool(options.get("granted_card_play", false)):
				summon_text += "\n" + preload("res://scripts/summon_card_play_rules.gd").TOOLTIP
			# pla-02: a live intent shows what its forecast says arrives; a full
			# limit or no free tile reads blocked, like the resolved step.
			if options.has("summon_arrivals"): count = int(options["summon_arrivals"])
			if count <= 0:
				tokens.append(token_for("summon_minions", null, "neutral", summon_text + "\nNo enemies arrive."))
				tokens.append(text_token("Summon blocked", "penalty"))
			else:
				tokens.append(token_for("summon_minions", null, "neutral", summon_text))
				tokens.append(text_token(("%d × " % count if count > 1 else "") + minion_name))
		"outcrop":
			var outcrop_kind: String = str(action.get("kind", ""))
			var raise_tooltip: Variant = PanelText.copy("raise_outcrop")
			var range_panel: String = "range_outcrop"
			if outcrop_kind == "powder_keg":
				raise_tooltip = PanelText.copy("raise_keg")
				range_panel = "range_keg"
			elif bool(action.get("around_target", false)):
				raise_tooltip = PanelText.copy("raise_outcrop_around_target")
				range_panel = "range_outcrop_around_target"
			tokens.append(_token_for_action_field(action, "raise_terrain", "health", int(action.get("health", 0)), "neutral", raise_tooltip))
			tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0)), "neutral", PanelText.copy(range_panel)))
			if (action.get("pattern", []) as Array).size() > 1:
				tokens.append(_aoe_pattern_token(action))
			if outcrop_kind == "powder_keg":
				tokens.append(token_for("burst", int(action.get("burst_damage", 0)), "warning", PanelText.copy("keg_burst", {"n": int(action.get("burst_damage", 0))})))
		"raise_terrain":
			tokens.append(_token_for_action_field(action, "raise_terrain", "count", int(action.get("count", 0)), "neutral", "This enemy raises terrain in the shown area."))
			tokens.append(_token_for_action_field(action, "health", "health", int(action.get("health", 0)), "neutral", "Health of each terrain piece."))
		"terrain_burst":
			if str(action.get("guardian_kind", "")) == "crag_outcrop":
				_append_damage_token(tokens, "melee", action, options)
				var reach: int = int(action.get("range", 1))
				tokens.append(text_token("Within %d tiles of each Outcrop" % reach, "warning",
					ENEMY_MARKED_IMPACT))
			elif bool(action.get("consume_terrain",true)):
				# Faultline Bursts each surviving Worldspine (pla-04).
				_append_damage_token(tokens, "burst", action, options)
				tokens.append(text_token("each Worldspine", "warning", "This enemy Bursts each surviving Worldspine."))
			else:
				_append_damage_token(tokens, "melee", action, options)
				tokens.append(text_token("Spire pulse", "warning", "This enemy hits tiles within %d tiles of surviving Worldspines. The Worldspines stay in place." % int(action.get("radius",1))))
		"cinder_marks":
			tokens.append(_enemy_count_cap_token("cinder_marks", int(action.get("count", 0)),
				"This enemy leaves Fire on each Marked tile."))
			if int(action.get("damage", 0)) > 0: _append_damage_token(tokens, "ranged", action, options)
			_append_keyword_tokens(tokens, action)
		"detonate_cinders":
			tokens.append(_token_for_action_field(action, "detonate_cinders", "damage", int(action.get("damage", 0)), "warning", "This enemy Bursts the Fire on each tile from this enemy's last Cinder Marks."))
		"gale_force":
			_append_damage_token(tokens, "ranged", action, options)
			tokens.append(_token_for_action_field(action, "push", "amount", int(action.get("amount", 0))))
		"frost_armor":
			tokens.append(_token_for_action_field(action,"frost_armor","amount",int(action.get("amount",0)),"neutral",description("frost_armor")))
		"umbra_eclipse":
			_append_damage_token(tokens, "ranged", action, options)
			# The resolver clamps the cast counter to 1 and the turn-start tick
			# decrements it before the player acts. Count only upcoming turns.
			var player_turns: int = maxi(1, int(action.get("duration", 2))) - 1
			if player_turns > 0:
				var eclipse_copy: String = description("umbra_eclipse", player_turns)
				tokens.append(_token_for_action_field(action, "eclipse", "duration", player_turns, "neutral", eclipse_copy))
			else:
				tokens.append(token_for("eclipse", null, "neutral", label("eclipse")))
		"retaliate":
			_append_retaliate_tokens(tokens, action, options)
		"quicken":
			var amount: int = int(action.get("amount", 0))
			var token: Dictionary = _token_for_action_field(action, "quicken", "amount", amount, "neutral", PanelText.copy("quicken", {"n": amount}))
			token["face_values"] = {"quicken_amount": amount}
			tokens.append(token)
		"next_attack":
			_append_next_attack_tokens(tokens, action)
		"force_area", "swap", "self_flag", "cleanse", "convert_block_to_stoneskin", "mantle", "stagger":
			_append_maneuver_tokens(tokens, action)
	if action_type in ["move", "blink", "push", "pull", "aoe"]:
		_append_maneuver_rider_tokens(tokens, action)
	if int(action.get("outcrop_health", 0)) > 0:
		tokens.append(token_for("raise_terrain", int(action["outcrop_health"]), "neutral", PanelText.copy("unchanged_raises_an_outcrop_with_this_much_hp_at_an_empty_ground_target")))
	if action_type not in ["surface", "consume_surface", "surface_adjacent_enemies", "convert_surface", "meteor_marks"] and not str(action.get("surface", "")).is_empty():
		tokens.append(surface_token(str(action.get("surface", "")), "Leaves this ground along your path." if bool(action.get("surface_path", false)) else "Leaves this ground in the affected area."))
		if bool(action.get("surface_path", false)): tokens.append(text_token("trail"))
		elif action.has("surface_tiles_limit"): tokens.append(text_token("%d nearest tile%s" % [int(action["surface_tiles_limit"]), "" if int(action["surface_tiles_limit"]) == 1 else "s"], "neutral", PanelText.copy("unchanged_places_ground_on_the_nearest_affected_tiles_beginning_at_the_dragon")))
		if action.has("surface_pattern") and not _same_pattern(action.get("surface_pattern", []), action.get("pattern", [])):
			# surface_follows_facing patterns are authored from the struck tile
			# facing away from you, like a facing-aimed area.
			tokens.append(_aoe_pattern_token({"pattern": action.get("surface_pattern", []), "range": int(action.get("range", 0)), "aim": "facing" if bool(action.get("surface_follows_facing", false)) else str(action.get("aim", ""))}))
	if action_type in ["move", "move_toward", "move_away", "blink", "melee", "ranged", "aoe", "push", "pull"]:
		_append_illuminate_rider_tokens(tokens, action)
	if not str(action.get("clear_surface", "")).is_empty():
		var ground_name: String = label(surface_icon_key(str(action["clear_surface"])))
		var clear_copy: Variant
		if enemy:
			clear_copy = ENEMY_GUARD_CLEAR if action_type == "guard_ally" else "Removes %s under this enemy." % ground_name
		else:
			clear_copy = PanelText.copy("expend_beneath_you", {"ground": ground_name})
		tokens.append(token_for("surface_consume", null, "neutral", clear_copy))
	var requirement: Dictionary = action.get("requires_surface", {}) as Dictionary
	if not requirement.is_empty():
		tokens.push_front(surface_condition_token(requirement))
	var guardian_placement: bool = enemy and action_type == "surface" and action.has("guardian_shape")
	var row: Array = CardArea.tokens(tokens, action, [], not guardian_placement)
	if enemy:
		_apply_enemy_move_tooltips(row, action)
	return row

static func _enemy_count_cap_token(icon: String, count: int, detail: String) -> Dictionary:
	var token: Dictionary = icon_text_token(icon, "Up to %d %s" % [count, label(icon)], detail)
	token["tooltip_amount"] = count
	return token

static func _apply_enemy_move_tooltips(row: Array, action: Dictionary) -> void:
	var type: String = str(action.get("type", ""))
	var committed_shape: String = str(action.get("committed_shape", ""))
	var shape: String = str(action.get("committed_shape", action.get("guardian_shape", "")))
	var area: bool = type in ["aoe", "cinder_marks", "lightning_strikes", "umbra_eclipse", "gale_force", "terrain_burst"] or (type == "ranged" and not shape.is_empty())
	# Catalog moves lack a committed vector. Only infer it where commitment supplies one.
	var fixed_force: bool = action.has("force_direction") or committed_shape in preload("res://scripts/guardian_combat_rules.gd").DIRECTIONAL_SHAPES
	var relay: bool = type == "ranged" and str(action.get("element", "")) == "lightning"
	var reach: int = int(action.get("range", 1))
	for token: Dictionary in row:
		var icon: String = str(token.get("icon", ""))
		var amount: int = int(token.get("value", 0))
		if icon in ["melee", "ranged"] and amount > 0:
			if area:
				token["tooltip"] = ENEMY_AREA_DAMAGE % amount
			elif relay and icon == "ranged":
				token["tooltip"] = label(icon) + "\n" + ENEMY_LIGHTNING_RELAY % amount
			elif icon == "melee" and type in ["melee", "push", "pull"]:
				var detail: String = "Deal %d damage to a target within Range." if reach > 1 else "Deal %d damage to an adjacent target."
				token["tooltip"] = detail % amount
		elif icon == "range" and not shape.is_empty() and shape != "swept_path" and (area or (type == "surface" and shape == "broken_line")):
			token["tooltip"] = ENEMY_AREA_RANGE
		elif fixed_force and icon in ["push", "pull"] and amount > 0:
			var detail: String = ENEMY_FIXED_PUSH if icon == "push" else ENEMY_FIXED_PULL
			token["tooltip"] = detail % PanelText.tiles(amount)

const SELECTOR_COPY: Dictionary = {
	"on_fire": {"icon": "surface_fire", "prefix": "Each on", "panel": "only_fire"},
	"on_ice": {"icon": "surface_ice", "prefix": "Each on", "panel": "only_ice"},
	"in_light": {"icon": "illuminate", "prefix": "Each in", "panel": "only_light"},
	"on_electrified": {"icon": "surface_electrified", "prefix": "Each on", "panel": "only_electrified"},
}

## all_enemies selector: "Each on [Fire]:" etc. Rendered like a surface condition.
static func selector_token(selector: String) -> Dictionary:
	var copy: Dictionary = SELECTOR_COPY.get(selector, {"icon": "all_enemies", "prefix": "Each", "tooltip": "Each matching enemy you can see."}) as Dictionary
	var text: String = "%s %s:" % [str(copy.get("prefix", "Each")), label(str(copy.get("icon", "all_enemies")))]
	var token: Dictionary = text_token(text, "neutral", PanelText.copy(str(copy["panel"])) if copy.has("panel") else str(copy.get("tooltip", "")))
	token["kind"] = "surface_condition"
	token["icon"] = str(copy.get("icon", "all_enemies"))
	token["prefix"] = str(copy.get("prefix", "Each"))
	token["suffix"] = ":"
	token["state_condition"] = selector
	return token


const SELF_FLAG_TEXT: Dictionary = {
	"ice_skate": ["Skate", "skate"],
	"no_move": ["Immobilize", "immobilize_turn"],
	"anchored": ["Anchored", "anchored_turn"],
	"fire_immune_turn": ["Fireproof", "fireproof"],
}
const CLEANSE_STATUS_LABELS: Dictionary = {"immobilize": "Immobilize", "shock": "Shock"}

## Wave-4 family B action rows (spec/card_mechanics_maneuver.md).
static func _append_maneuver_tokens(tokens: Array, action: Dictionary) -> void:
	match str(action.get("type", "")):
		"force_area":
			var pulling: bool = int(action.get("pull", 0)) > 0 and int(action.get("push", 0)) <= 0
			var amount: int = int(action.get("pull" if pulling else "push", 0))
			var on_target: bool = str(action.get("center", "self")) == "target"
			var radius: int = int(action.get("radius", 1))
			var where: String = "the chosen tile" if on_target else "you"
			var diagram: String = PatternText.diagram("hollow_diamond", radius, "origin")
			var direction: String = "toward" if pulling else "away from"
			var force: String = "Pull" if pulling else "Push"
			var distance: String = PanelText.tiles(amount)
			var diagram_verb: String = "%s each enemy on these tiles %s %s %s." % [force, distance, direction, where]
			var verb: String = "%s each enemy within %s of %s %s %s %s." % [force, PanelText.tiles(radius), where, distance, direction, where]
			if not str(action.get("consume_center", "")).is_empty():
				tokens.append(token_for("surface_consume", null, "neutral", PanelText.copy("unchanged_expends_this_ground_on_the_chosen_tile_first")))
				tokens.append(surface_token(str(action.get("consume_center", ""))))
			if on_target and str(action.get("target", "")) != "previous_target":
				tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0)), "neutral", PanelText.copy("unchanged_choose_a_tile_within_this_range")))
			tokens.append(_token_for_action_field(action, "pull" if pulling else "push", "pull" if pulling else "push", amount, "neutral", PanelText.copy("title_sentence_pull_area" if pulling else "title_sentence_push_area_target" if on_target else "title_sentence_push_area", {"r": radius, "n": amount, "verb": verb})))
			tokens.append(pattern_detail(text_token("within %d" % radius, "neutral", {"tooltip": verb, "diagram_tooltip": diagram + " " + diagram_verb}), "hollow_diamond", "origin", radius))
			if int(action.get("expose", 0)) > 0:
				tokens.append(_token_for_action_field(action, "expose", "expose", int(action.get("expose", 0))))
		"swap":
			tokens.append(token_for("swap", null, "neutral", PanelText.copy("swap")))
			tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0))))
		"self_flag":
			var flag: String = str(action.get("flag", ""))
			var text: Array = SELF_FLAG_TEXT.get(flag, [flag.capitalize(), flag.capitalize()]) as Array
			var flag_icon: String = action_icon_key(action)
			tokens.append(token_for(flag_icon, null, "neutral", PanelText.copy(str(text[1]))) if not flag_icon.is_empty() else text_token(str(text[0]), "neutral", PanelText.copy(str(text[1]))))
		"cleanse":
			var names: PackedStringArray = PackedStringArray()
			for status_var: Variant in action.get("statuses", []):
				names.append(str(CLEANSE_STATUS_LABELS.get(str(status_var), str(status_var).capitalize())))
			var detail: Dictionary = PanelText.copy("cleanse", {"statuses": PanelText.join_names(names), "old_statuses": ", ".join(names)})
			var cleanse_token: Dictionary = token_for("cleanse", null, "neutral", detail)
			cleanse_token["cleanse_statuses"] = action.get("statuses", []).duplicate()
			tokens.append(cleanse_token)
			for status_var: Variant in action.get("statuses", []):
				var key: String = str(status_var)
				if KEYWORDS.has(key):
					var status_token: Dictionary = token_for(key, null, "neutral", detail)
					status_token["card_term"] = key
					tokens.append(status_token)
		"convert_block_to_stoneskin":
			tokens.append(token_for("block", null, "neutral", PanelText.copy("block_to_stoneskin")))
			tokens.append(text_token("→", "neutral", PanelText.copy("block_to_stoneskin")))
			tokens.append(token_for("stoneskin", null, "neutral", PanelText.copy("block_to_stoneskin", {}, "stoneskin")))
		"mantle":
			tokens.append(_token_for_action_field(action, "frost_armor", "amount", int(action.get("amount", 0)), "neutral", PanelText.copy("crystal_mantle")))
		"stagger":
			# pla-06: the former Petrify card, "Stagger N" an enemy within range.
			tokens.append(_token_for_action_field(action, "stagger", "stagger", int(action.get("stagger", 0))))
			tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0))))

static func _append_maneuver_rider_tokens(tokens: Array, action: Dictionary) -> void:
	if str(action.get("force_mode", "")) == "from_center":
		tokens.append(text_token("from center", "neutral", "Pushes each enemy away from the pattern's center."))
	if bool(action.get("straight_line", false)):
		tokens.append(text_token("straight line", "neutral", PanelText.copy("unchanged_move_along_one_clear_straight_line")))
	if not str(action.get("trail_surface", "")).is_empty():
		var moving_self: bool = str(action.get("type", "")) == "move"
		tokens.append(surface_token(str(action.get("trail_surface", "")), "Leaves this ground on each tile you leave." if moving_self else "Leaves this ground on each tile the target passes through."))
		tokens.append(text_token("trail"))
	if not str(action.get("origin_surface", "")).is_empty():
		tokens.append(surface_token(str(action.get("origin_surface", "")), "Leaves this ground on the tile you started on."))
		tokens.append(text_token("start tile"))
	if int(action.get("block_per_tile", 0)) > 0:
		tokens.append(token_for("block", int(action.get("block_per_tile", 0)), "neutral", PanelText.copy("unchanged_gain_this_much_block_for_each_tile_you_move")))
		tokens.append(text_token("per tile"))
	var trail_light: Variant = action.get("trail_light", null)
	if typeof(trail_light) == TYPE_DICTIONARY:
		tokens.append(token_for("illuminate", int((trail_light as Dictionary).get("radius", 1)), "neutral", PanelText.copy("light_trail", {"r": int((trail_light as Dictionary).get("radius", 1))})))
	if bool(action.get("destination_requires_light", false)):
		tokens.append(text_token("into Light", "neutral", PanelText.copy("unchanged_the_destination_must_be_in_light")))
	var adjacent_to: Array = action.get("destination_adjacent_to", []) as Array
	if not adjacent_to.is_empty():
		tokens.append(text_token("adjacent to enemy or terrain" if adjacent_to.has("terrain") else "adjacent to an enemy", "neutral", PanelText.copy("unchanged_the_destination_must_be_next_to_an_enemy_outcrop_or_crate") if adjacent_to.has("terrain") else "The destination must be adjacent to an enemy."))
	if int(action.get("illusion_at_origin", 0)) > 0:
		tokens.append(token_for("illusion", int(action.get("illusion_at_origin", 0)), "neutral", PanelText.copy("unchanged_leaves_an_illusion_with_this_much_health_where_you_stood")))
	var started: Variant = action.get("if_started_on_surface", null)
	if typeof(started) == TYPE_DICTIONARY:
		var surface_kind: String = str((started as Dictionary).get("surface", ""))
		var condition: Dictionary = text_token("if started on %s:" % label(surface_icon_key(surface_kind)), "neutral", "Applies if you started this turn on %s." % label(surface_icon_key(surface_kind)))
		tokens.append(condition)
		for reward_var: Variant in (started as Dictionary).get("rewards", []):
			if typeof(reward_var) == TYPE_DICTIONARY:
				tokens.append_array(tokens_for_action(reward_var as Dictionary))
	var lonely: Variant = action.get("if_no_adjacent_enemies", null)
	if typeof(lonely) == TYPE_ARRAY and not (lonely as Array).is_empty():
		tokens.append(text_token("if no enemy adjacent:", "neutral", PanelText.copy("unchanged_applies_if_no_enemy_is_next_to_you_after_the_blink")))
		for reward_var: Variant in lonely as Array:
			if typeof(reward_var) == TYPE_DICTIONARY:
				tokens.append_array(tokens_for_action(reward_var as Dictionary))

static func _append_illusion_placement_tokens(tokens: Array, action: Dictionary) -> void:
	match str(action.get("place", "")):
		"ring_around_self":
			tokens.append(pattern_detail(text_token("each adjacent tile", "neutral", PanelText.copy("unchanged_creates_one_illusion_on_each_empty_tile_next_to_you_up_to_four")), "neighbors", "origin"))
		"adjacent_to_enemy":
			tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0)), "neutral", PanelText.copy("unchanged_choose_an_enemy_within_this_range")))
			tokens.append(text_token("adjacent to enemy", "neutral", PanelText.copy("unchanged_the_illusion_appears_on_the_free_tile_next_to_the_chosen_enemy_that_is_nearest_you")))
			if int(action.get("expose_adjacent", 0)) > 0:
				tokens.append(token_for("expose", int(action.get("expose_adjacent", 0)), "neutral", PanelText.copy("expose", {"n": int(action.get("expose_adjacent", 0))})))
		_:
			tokens.append(_token_for_action_field(action, "range", "range", int(action.get("range", 0)), "neutral", PanelText.copy("range_illusion")))
	var ring_surface: String = str(action.get("surface_ring", ""))
	if not ring_surface.is_empty():
		tokens.append(surface_token(ring_surface, "Leave this ground on each empty tile adjacent to the Illusion."))
		tokens.append(pattern_detail(text_token("adjacent to the Illusion", "neutral", PanelText.copy("unchanged_each_empty_tile_next_to_the_illusion")), "neighbors", "origin"))

static func _append_illusion_trait_tokens(tokens: Array, action: Dictionary) -> void:
	var on_damaged: Dictionary = action.get("on_damaged", {}) as Dictionary if typeof(action.get("on_damaged", null)) == TYPE_DICTIONARY else {}
	if not on_damaged.is_empty():
		var shock_text: String = " and gain Shock" if int(on_damaged.get("shock", 0)) > 0 else ""
		tokens.append(token_for("retaliate", int(on_damaged.get("damage", 0)), "neutral", PanelText.copy("retaliate_illusion", {"n": int(on_damaged.get("damage", 0)), "suffix2": shock_text})))
		if int(on_damaged.get("shock", 0)) > 0:
			tokens.append(token_for("shock", null, "neutral", PanelText.copy("unchanged_enemies_that_damage_this_illusion_are_shocked")))
	if bool(action.get("reflect", false)):
		tokens.append(_labelled_icon_token("retaliate", "", "Reflect", PanelText.copy("retaliate_illusion_reflect")))
	if bool(action.get("ranged_origin", false)):
		tokens.append(token_for("ranged", null, "neutral", PanelText.copy("unchanged_while_this_illusion_lives_your_ranged_attacks_may_fire_from_its_tile")))

static func _append_retaliate_tokens(tokens: Array, action: Dictionary, options: Dictionary = {}) -> void:
	var amount: int = int(action.get("amount", 0))
	var riders: PackedStringArray = []
	if int(action.get("shock", 0)) > 0:
		riders.append("Shock")
	if int(action.get("push", 0)) > 0:
		riders.append("Push %s" % PanelText.tiles(int(action.get("push", 0))))
	var shown_amount: Variant = amount if amount > 0 else null
	var detail: Dictionary = PanelText.copy("retaliate_melee_damage_riders" if amount > 0 and not riders.is_empty() else "retaliate_melee_damage" if amount > 0 else "retaliate_melee_riders", {"n": amount, "riders": ", ".join(riders)})
	if str(options.get("actor_kind", "")) == "enemy":
		detail["tooltip"] = "When you hit this enemy from an adjacent tile, you take %d damage." % amount
		detail["card_tooltip"] = detail["tooltip"]
	tokens.append(_token_for_action_field(action, "retaliate", "amount", shown_amount, "neutral", detail))
	if int(action.get("shock", 0)) > 0:
		tokens.append(_token_for_action_field(action, "shock", "shock", int(action.get("shock", 0))))
	if int(action.get("push", 0)) > 0:
		tokens.append(_token_for_action_field(action, "push", "push", int(action.get("push", 0))))

static func _append_next_attack_tokens(tokens: Array, action: Dictionary) -> void:
	var element_id: String = str(action.get("element", ""))
	var damage: int = int(action.get("damage", 0))
	var chain: int = int(action.get("chain", 0))
	var per_tile: Dictionary = action.get("per_tile_moved", {}) as Dictionary if typeof(action.get("per_tile_moved", null)) == TYPE_DICTIONARY else {}
	var tooltip_text: String = PanelText.next_attack_sentence(damage, bool(action.get("pierce", false)), chain, element_id, per_tile)
	var panel_id: String = "next_attack_move" if not per_tile.is_empty() else "next_attack_pierce" if bool(action.get("pierce", false)) else "next_attack_chain" if chain > 0 else "next_attack_damage"
	var next_copy: Dictionary = PanelText.copy(panel_id, {"sentence": tooltip_text, "legacy": tooltip_text})
	var token: Dictionary = _token_for_action_field(action, "next_attack", "damage", damage, "neutral", next_copy)
	if damage > 0:
		token["value"] = "+%d" % damage
	else:
		token.erase("value")
	var face_values: Dictionary = {}
	if action.has("damage"):
		face_values["next_attack_damage"] = damage
	if not per_tile.is_empty():
		face_values["next_attack_per_tile_damage"] = int(per_tile.get("damage", 1))
		face_values["next_attack_per_tile_max"] = int(per_tile.get("max", 0))
	token["face_values"] = face_values
	tokens.append(token)
	if not per_tile.is_empty():
		# Headlong: the bonus scales with tiles moved, so the row says so
		# ("Move +1 each (max 4)") instead of showing only the cap.
		var suffix: String = ("%+d each (max %d)" % [int(per_tile.get("damage", 1)), int(per_tile.get("max", 0))]).replace("-", "−")
		var per_token: Dictionary = text_token("%s %s" % [label("move"), suffix], "neutral", tooltip_text)
		per_token["kind"] = "surface_condition"
		per_token["icon"] = "move"
		per_token["prefix"] = ""
		per_token["suffix"] = suffix
		per_token["card_tooltip"] = tooltip("move")
		per_token["card_title"] = label("move")
		per_token["card_term"] = "move"
		per_token["face_numeric_caption"] = true
		tokens.append(per_token)
	if ElementData.is_elemental(element_id):
		tokens.append(token_for(element_icon_key(element_id), null, "neutral", PanelText.copy("next_attack_element", {"element": element_id.capitalize()})))
	if bool(action.get("pierce", false)):
		tokens.append(token_for("pierce", null, "neutral", PanelText.copy("next_attack_pierce", {"legacy": tooltip_text}, "pierce")))
	if int(action.get("chain", 0)) > 0:
		tokens.append(_token_for_action_field(action, "chain", "chain", chain, "neutral", PanelText.copy("next_attack_chain", {"legacy": tooltip_text}, "chain")))

## An icon with a short label before or after it ("+ adjacent to [illusion]",
## "[retaliate] Reflect"), laid out like a condition label.
static func _labelled_icon_token(icon_key: String, prefix: String, suffix: String, tooltip_text: Variant) -> Dictionary:
	var token: Dictionary = text_token(("%s %s %s" % [prefix, label(icon_key), suffix]).strip_edges(), "neutral", tooltip_text)
	token["kind"] = "surface_condition"
	token["icon"] = icon_key
	token["prefix"] = prefix
	token["suffix"] = suffix
	return token

static func _bonus_token(icon_key: String, amount: int, tooltip_text: String) -> Dictionary:
	return token_for(icon_key, "+%d" % amount, "neutral", tooltip_text)

static func _damage_bonus_fallback_icon(action: Dictionary) -> String:
	match str(action.get("type", "")):
		"ranged":
			return "ranged"
		"all_enemies":
			return "all_enemies"
		"convert_surface", "discharge", "meteor_marks":
			return "aoe"
		"aoe":
			return "aoe"
		"detonate":
			return "detonate"
		_:
			return "melee"

static func plain_text_for_tokens(tokens: Array, include_diagrams: bool = false) -> String:
	var parts: PackedStringArray = []
	for token_var: Variant in tokens:
		if typeof(token_var) != TYPE_DICTIONARY:
			continue
		var token: Dictionary = token_var
		if include_diagrams and token.has("diagram_markup"):
			parts.append(str(token["diagram_markup"]))
			continue
		if token.has("plain_text"):
			if not str(token["plain_text"]).is_empty(): parts.append(str(token["plain_text"]))
			continue
		if str(token.get("kind", "")) == "aoe_pattern":
			parts.append("Area")
			continue
		if str(token.get("kind", "")) in ["text", "surface_condition", "rules_text"]:
			parts.append(token_value_text(token))
			continue
		var value_text: String = token_value_text(token)
		var title: String = label(str(token.get("icon", "")))
		if title.is_empty():
			var contextual_copy: String = str(token.get("card_tooltip", token.get("tooltip", "")))
			if not contextual_copy.is_empty(): parts.append(contextual_copy)
		else:
			parts.append(title if value_text.is_empty() else "%s %s" % [title, value_text])
	return " · ".join(parts)

static func plain_text_for_rows(rows: Array, include_diagrams: bool = false) -> String:
	var lines: PackedStringArray = []
	for row_var: Variant in rows:
		if typeof(row_var) != TYPE_ARRAY:
			continue
		lines.append(plain_text_for_tokens(row_var as Array, include_diagrams))
	return "\n".join(lines)

static func _append_damage_token(tokens: Array, icon_key: String, action: Dictionary, options: Dictionary) -> void:
	var base_damage: int = int(action.get("damage", 0))
	var final_damage: int = int(options.get("final_damage", base_damage))
	var tone_base_damage: int = int(options.get("tone_base_damage", base_damage))
	var copy: Variant = ""
	if icon_key == "ranged" and str(action.get("type", "")) == "ranged" and bool(action.get("ignore_los", false)):
		copy = PanelText.copy("ranged_ignore_los", {"n": final_damage})
	var token: Dictionary = _token_for_action_field(
		action,
		icon_key,
		"damage",
		final_damage,
		_damage_tone(final_damage, tone_base_damage),
		copy,
		tone_base_damage,
		_option_modifiers_for_field(options, "damage")
	)
	var target: String = _damage_hover_target(action)
	if not target.is_empty():
		token["damage_target_tooltip"] = "Deal %d damage to %s." % [final_damage, target]
	tokens.append(token)

static func _damage_hover_target(action: Dictionary) -> String:
	var kind: String = str(action.get("type", ""))
	if kind == "all_enemies" and int(action.get("range", 0)) <= 0:
		match str(action.get("selector", "")):
			"visible": return "each enemy you can see"
			"on_ice": return "each enemy you can see on Ice"
	# An area or Burst can inherit an origin without hitting the previous target.
	if kind in ["melee", "ranged", "push", "pull"] and action.get("target") == "previous_target":
		return "the target"
	return ""

static func _damage_icon_for_action(action: Dictionary, fallback_icon: String) -> String:
	if action.has("glossary_key"): return str(action["glossary_key"])
	return "pierce" if bool(action.get("pierce", false)) else fallback_icon

static func _append_optional_hit_token(tokens: Array, action: Dictionary, options: Dictionary) -> void:
	if int(action.get("damage", 0)) <= 0:
		return
	_append_damage_token(tokens, _damage_icon_for_action(action, "melee"), action, options)

static func pattern_detail(detail: Dictionary, shape: String, origin: String = "", extent: int = 0) -> Dictionary:
	var token: Dictionary = _aoe_pattern_token({"pattern": PatternText.offsets(shape, extent), "range": 0 if not origin.is_empty() else 1})
	token["plain_text"] = token_value_text(detail)
	token["diagram_markup"] = PatternText.diagram(shape, extent, origin)
	token["pattern_has_detail"] = true
	token.merge(detail)
	return token

static func _marked_pattern(shape: String, hero: bool) -> Dictionary:
	var token: Dictionary = _aoe_pattern_token({"pattern": PatternText.offsets(shape), "range": 1})
	token["mark_affected_origin"] = hero
	token["diagram_markup"] = PatternText.diagram(shape, 0, "hero" if hero else "")
	token["plain_text"] = ""
	return token

static func _lob_pattern_tokens(action: Dictionary, hero: bool) -> Array:
	var tokens: Array = [_marked_pattern("cross", hero)]
	if int(action.get("lob_cross_count", 1)) > 1: tokens.append(_marked_pattern("cross", false))
	return tokens

static func _aoe_pattern_token(action: Dictionary, enemy: bool = false) -> Dictionary:
	if str(action.get("aim", "")) == "facing":
		# Facing patterns are authored from the chosen adjacent tile at (0, 0),
		# facing +x. Draw them from the hero so the card shows the real reach.
		var from_hero: Array = []
		for offset_var: Variant in action.get("pattern", []):
			if typeof(offset_var) == TYPE_ARRAY and (offset_var as Array).size() >= 2:
				from_hero.append([int((offset_var as Array)[0]) + 1, int((offset_var as Array)[1])])
		return {
			"kind": "aoe_pattern",
			"icon": "aoe_pattern",
			"pattern": from_hero,
			"show_origin": true,
			"card_keyword": false, "tooltip": "", "card_tooltip": "",
		}
	var pattern: Array = action.get("pattern", [])
	if enemy and pattern.is_empty():
		pattern = []
		for distance: int in range(1, int(action.get("pattern_line", 0)) + 1):
			pattern.append([distance, 0])
	return {
		"kind": "aoe_pattern",
		"icon": "aoe_pattern",
		"pattern": pattern,
		"show_origin": int(action.get("range", 0)) <= 0,
		"card_keyword": false, "tooltip": "", "card_tooltip": "",
	}

static func _append_keyword_tokens(tokens: Array, action: Dictionary) -> void:
	if int(action.get("expose", 0)) > 0:
		tokens.append(_token_for_action_field(action, "expose", "expose", int(action.get("expose", 0))))
	if int(action.get("shock", 0)) > 0:
		tokens.append(_token_for_action_field(action, "shock", "shock", int(action.get("shock", 0))))
	if bool(action.get("immobilize", false)):
		tokens.append(_token_for_action_field(action, "immobilize", "immobilize"))
	if int(action.get("chain", 0)) > 0:
		tokens.append(_token_for_action_field(action, "chain", "chain", int(action.get("chain", 0))))
	if int(action.get("stagger", 0)) > 0:
		tokens.append(_token_for_action_field(action, "stagger", "stagger", int(action.get("stagger", 0))))
	if int(action.get("push", 0)) > 0:
		tokens.append(_token_for_action_field(action, "push", "push", int(action.get("push", 0))))
	if int(action.get("pull", 0)) > 0:
		tokens.append(_token_for_action_field(action, "pull", "pull", int(action.get("pull", 0))))

static func _append_illuminate_rider_tokens(tokens: Array, action: Dictionary) -> void:
	var radius: int = int(action.get("illuminate_radius", 0))
	if radius <= 0:
		return
	var action_type: String = str(action.get("type", ""))
	var radius_tooltip: Variant = PanelText.copy("light_target", {"r": radius})
	if action_type in ["move", "move_toward", "move_away", "blink"]:
		radius_tooltip = PanelText.copy("light_land", {"r": radius})
	tokens.append(_token_for_action_field(
		action,
		"illuminate",
		"illuminate_radius",
		radius,
		"neutral",
		radius_tooltip
	))
	(tokens[tokens.size() - 1] as Dictionary)["row_group"] = "light"

static func _action_element(action: Dictionary) -> String:
	var element_id: String = str(action.get("element", action.get("_card_element", ElementData.NONE)))
	return element_id if ElementData.is_elemental(element_id) else ElementData.NONE

static func _damage_tone(final_damage: int, base_damage: int) -> String:
	return _value_tone(final_damage, base_damage)

static func _value_tone(final_value: int, base_value: int) -> String:
	if final_value > base_value:
		return "bonus"
	if final_value < base_value:
		return "penalty"
	return "neutral"

static func surface_icon_key(kind: String) -> String:
	return "surface_%s" % kind if kind in ["fire", "ice", "electrified", "rubble"] else "surface"

static func surface_token(kind: String, detail: String = "") -> Dictionary:
	var key: String = surface_icon_key(kind)
	var token: Dictionary = token_for(key, null, "neutral", tooltip(key) + ("\n" + detail if not detail.is_empty() else ""))
	token["surface"] = kind
	return token

## A Burst card panel line as a plain tooltip string (surface token details).
static func _panel_line(key: String) -> String:
	return str(PanelText.copy(key).get("tooltip", ""))

## A follow-up Burst's condition: "On [Fire]:" (the target), "Each [Fire] tile
## hit:" (an area) or "Each enemy hit on [Fire]:" (every hit of a Chain).
static func burst_condition_token(kind: String, mode: String) -> Dictionary:
	var token: Dictionary = surface_condition_token({"surface": kind, "subject": "target", "present": true})
	var ground: String = label(surface_icon_key(kind))
	match mode:
		"tiles":
			token["prefix"] = "Each"
			token["suffix"] = " tile hit:"
			token["value"] = "Each %s tile hit:" % ground
		"hits":
			token["prefix"] = "Each enemy hit on"
			token["suffix"] = ":"
			token["value"] = "Each enemy hit on %s:" % ground
		_:
			token["prefix"] = "On"
			token["suffix"] = ":"
			token["value"] = "On %s:" % ground
	token["tooltip"] = _panel_line("burst_on_ground").format({"ground": ground})
	return token

static func surface_condition_token(condition: Dictionary) -> Dictionary:
	var kind: String = str(condition.get("surface", ""))
	var subject: String = str(condition.get("subject", "target"))
	if subject == "conducted" and kind.is_empty():
		return text_token("Conducted hits:", "neutral", PanelText.copy("unchanged_applies_only_to_hits_carried_by_a_conductive_connection"))
	var placement: String = "on" if bool(condition.get("present", true)) else "off"
	var prefix: String = "if" if subject in ["consumed", "conducted"] else "%s %s" % ["if" if subject == "player" else "Target", placement]
	var suffix: String = "Removed:" if subject == "consumed" else "used:" if subject == "conducted" else ":"
	var condition_text: String = ("%s %s %s" % [prefix, label(surface_icon_key(kind)), suffix]).replace(" :", ":")
	var token: Dictionary = text_token(condition_text, "neutral", condition_text)
	token["kind"] = "surface_condition"
	token["icon"] = surface_icon_key(kind)
	# The face identifies the player's tile; target conditions keep their compact
	# "on [Fire]:" label. Plain text and tooltips retain the full condition above.
	token["prefix"] = "you %s" % placement if subject == "player" else placement if subject == "target" else prefix
	token["suffix"] = suffix
	token["surface_condition"] = condition.duplicate(true)
	return token

static func tokens_for_surface_bonus(action: Dictionary) -> Array:
	var bonus: Dictionary = action.get("surface_bonus", {}) as Dictionary
	if bonus.is_empty(): return []
	var tokens: Array = [surface_condition_token(bonus)]
	for key: String in ["damage", "amount", "shock", "push", "pull", "chain", "stagger"]:
		var amount: int = int(bonus.get(key, 0))
		if amount == 0: continue
		# The bonus chip repeats the attack's own damage icon (melee, ranged, Pierce).
		var icon: String = _damage_icon_for_action(action, _damage_bonus_fallback_icon(action)) if key == "damage" else action_icon_key(action) if key == "amount" else key
		# pla-06: "On Ice: also Stagger 6" adds a rider the hit doesn't print, so
		# it reads as its own amount rather than a "+" on a missing base.
		var shown: String = str(amount) if key == "stagger" and int(action.get("stagger", 0)) == 0 else ("%+d" % amount).replace("-", "−")
		var token: Dictionary = token_for(icon, shown, "condition")
		if key == "damage":
			token["face_values"] = {"surface_bonus_damage": amount}
		if key == "damage" and amount > 0 and str(action.get("type", "")) == "all_enemies" and not _damage_hover_target(action).is_empty() \
				and bonus.get("subject") == "target" and bool(bonus.get("present", true)):
			token["damage_target_tooltip"] = "On %s: %s damage." % [label(str(tokens[0]["icon"])), shown]
			# The focus column already includes the ground condition and base hit.
			token["card_keyword"] = false
		tokens.append(token)
	return CardArea.tokens(tokens, action)

static func _is_razor_dive(action: Dictionary) -> bool:
	return str(action.get("committed_shape", "")) == "swept_path" and action.has("pattern_footprint")

static func tokens_for_guardian_rule(action: Dictionary) -> Array:
	var row: Array = []
	var shape: String = str(action.get("committed_shape", action.get("guardian_shape", "")))
	if shape == "ring":
		var low: int = int(action.get("minimum_range",1))
		var high: int = int(action.get("range",1))
		var ring: String = "ring_%d" % low
		var ring_detail: Dictionary = text_token("Ring %d–%d" % [low, high] if low != high else "Ring %d" % high, "warning", PatternText.diagram(ring, high))
		row.append(pattern_detail(ring_detail, ring, "", high))
		if action.has("range_status"):
			row.append(text_token("· Mantle fuels range", "warning", "Range grows by 1 for each Crystal Mantle layer when this attack is marked."))
		_append_brazier_rule(row,action)
		return row
	if shape == "swept_path":
		if not _is_razor_dive(action):
			var reach: int = int(action.get("range", 1))
			row.append(text_token("Within %s of this enemy's path" % PanelText.tiles(reach), "warning", ENEMY_MARKED_IMPACT))
		_append_brazier_rule(row,action)
		return row
	if shape == "surface_snapshot":
		row.append(surface_token(str(action.get("snapshot_surface","electrified"))))
		var radius: int = int(action.get("snapshot_radius",0))
		var label: String = "Marked tiles"
		if action.has("consume_surface"): label += " · Removed"
		var detail: String = "Hits surviving marked ground. Replacing marked ground removes its area; later ground is not added."
		if radius > 0:
			var area: String = "cross" if radius == 1 else "diamond"
			var affected: String = PatternText.diagram(area, radius)
			var chip: Dictionary = pattern_detail(text_token("", "warning", affected + " Hits these tiles at surviving marked ground. Replacing marked ground removes its area; later ground is not added."), area, "", radius)
			row.push_front(chip)
		row.append(text_token(label, "warning", detail))
		_append_brazier_rule(row,action)
		return row
	if shape == "trail_snapshot":
		row.append(text_token("Dive wake", "warning", "Hits the marked wake left by the actual Dive. It stays fixed when the dragon moves."))
		return row
	if shape == "refuge":
		row.append(text_token("Shadow sweep", "warning", "Hits the marked ground. Light blocks darkness, but this sweep can still hit."))
		return row
	if shape == "cross":
		var reach: int = int(action.get("range", 3))
		var detail: Dictionary = text_token("Cross %d" % reach, "warning", PatternText.diagram("body_cross", reach) + " Leaves Ice on the marked ground.")
		row.append(pattern_detail(detail, "body_cross", "", reach))
		return row
	if action.has("pattern_footprint") and not shape.is_empty():
		var pattern: Array = []
		var reach: int = int(action.get("range", 1))
		for distance: int in range(1, reach + 1):
			var flank: int = maxi(distance - 1, int(action.get("pattern_min_flank",0))) if shape == "fan" else 1 if shape == "crescent" else int(action.get("pattern_flank", 0))
			for lane: int in range(-flank, 2 + flank): pattern.append([lane, -distance])
		if shape == "crescent":
			for row_index: int in [0, 1]:
				pattern.append([-1, row_index])
				pattern.append([2, row_index])
		row.append(_aoe_pattern_token({"pattern": pattern, "range": 0}))
		_append_brazier_rule(row,action)
		return row
	match shape:
		"line", "broken_line", "sweep":
			var pattern: Array = []
			var width: int = int(action.get("guardian_width",3 if shape=="sweep" else 1))
			for side: int in range(-width/2,width/2+1):
				for distance: int in range(1,int(action.get("guardian_length",action.get("range",1)))+1):
					if shape!="broken_line" or distance!=2: pattern.append([side,-distance])
			row.append(_aoe_pattern_token({"pattern":pattern,"range":0}))
		"connector":
			var count: int = int(action.get("guardian_count", 1))
			var detail: String = "Lays Electrified tiles toward this enemy's target." if bool(action.get("guardian_fill_count", false)) \
				else "Lays a line of up to %d Electrified tiles toward the target." % count
			row.append(text_token("Up to %d tiles" % count, "warning", detail))
		"conductor":
			row.append(surface_token("electrified"))
			row.append(text_token("Connected network", "warning", "Origin: the marked conductor."))
	if str(action.get("type", "")) != "erupt":
		_append_self_expose(row, action)
	for field: String in ["trail_surface","terminal_surface"]:
		if action.has(field):
			row.append(surface_token(str(action[field])))
			row.append(text_token("Trail" if field=="trail_surface" else "At lane end"))
	_append_brazier_rule(row,action)
	return row

static func _append_self_expose(row: Array, action: Dictionary) -> void:
	var amount: int = int(action.get("self_expose", 0))
	if amount > 0:
		row.append(text_token("Self:"))
		row.append(token_for("expose", amount))

static func _append_brazier_rule(row: Array, action: Dictionary) -> void:
	if bool(action.get("snuff_brazier",false)):
		var eclipse: bool = str(action.get("type", "")) == "umbra_eclipse"
		var label: String = "Snuff before hit" if eclipse else "Snuff brazier"
		var detail: String = "Puts out the Marked brazier." if not eclipse and action.has("committed_shape") else brazier_rule_tooltip(action)
		row.append(text_token(label if row.is_empty() else "· " + label, "warning", detail))

static func brazier_rule_tooltip(action: Dictionary) -> String:
	# Saved first-revision Eclipse still snuffs immediately before its damage.
	# Dispatch on the verb so it cannot inherit the Guardian's recovery rule.
	if str(action.get("type",""))=="umbra_eclipse":
		return "Last Eclipse extinguishes the Marked brazier before dealing damage."
	if action.has("committed_shape"):
		return "Night Coil puts out the Marked brazier. Enter that brazier's tile to relight the brazier before Eclipse."
	if preload("res://scripts/enemy_mechanics/snuff.gd").handles(action):
		return PatternText.display_rules("Enter the brazier's tile to relight the brazier and restore Light 2.")
	if str(action.get("type", "")) == "summon_minions" and str(action.get("minion_type", "")) == "wick_shade" and bool(action.get("snuff_brazier", false)):
		return "Lasts until Last Procession, including a skipped turn."
	return ""
