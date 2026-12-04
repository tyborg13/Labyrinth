extends RefCounted

# The five travel kinds describe a threat area. "none" marks intents with no
# attack area and board-wide effects with no single landing zone: no connector.
# Only "shot" and "leap" draw connectors, and only outside the source's own 2x2 footprint.
const NONE := "none"
const TRAVEL_KINDS: Array[String] = ["shot", "leap", "charge", "melee", "self", NONE]

const KINDS: Dictionary = {
	# thr2_mock.INTENT_KIND owns these nine overrides, including approach actions.
	"needle": "shot",
	"broken_rhythm": "shot",
	"spark_dart": "shot",
	"connector": "shot",
	"executioners_fall": "leap",
	"crushing_rush": "charge",
	"bite": "melee",
	"rime_talon": "melee",
	"shatterstorm": "self",

	# Ranged actions deliver from the firing position, including after repositioning.
	"dust_bolt": "shot",
	"siphon": "shot",
	"pelt": "shot",
	"darting_pelt": "shot",
	"chain_reel": "shot", # pull.range 3 moves the target.
	"manacle_pin": "shot",
	"spore_mark": "shot",
	"spear_cast": "shot",
	"frost_pin": "shot",
	"faultline": "shot", # terrain_burst.radius and ranged.range both reach away.
	"skyhook": "shot",
	"crystal_mantle": "shot",
	"storm_claw": "shot",
	"tempest_breath": "shot",
	"call_wisps": "shot",
	"veil_needle": "shot",
	"static_lash": "shot",
	"blinding_arc": "shot",
	"hookwind": "shot",
	"mourning_hook": "shot",
	"recover": "shot",
	"staff_bolt": "shot",
	"rime_bolt": "shot",
	"gust_bolt": "shot",
	"arc_bolt": "shot",
	"echo": "shot",
	"shade_bolt": "shot",
	"lash_of_thorns": "shot",
	"scatter_shot": "shot",

	# Directed patterns and remote marks deliver away from the caster.
	"stonewake": "shot", # committed_shape line, range 4.
	"bedrock_breath": "shot", # committed_shape line, range 4.
	"kindle_ground": "shot", # cinder_marks.placement band and ranged.range 4.
	"cinderfall": "shot", # committed_shape fan, range 3.
	"night_coil": "shot", # committed_shape line, range 3.
	"starless_breath": "shot", # committed_shape fan, range 4.
	"skybreak": "shot", # lightning_strikes.placement scatter.
	"raking_flame": "shot", # surface.guardian_shape broken_line, range 4.
	"lay_the_choir": "shot", # surface.guardian_shape connector, range 5.
	"groundsplit": "shot", # terrain_burst.range 2, anchored at the Outcrop.
	"icefall": "shot", # icefall_mark.range 5.
	"icefall_land": "shot", # icefall_land uses the remote mark.
	"discharge": "shot", # chain_discharge.first_range 4.
	"thornwall": "shot", # upheaval_mark.pattern line_between.
	"lob_slag": "shot", # lob_mark.max_range 6.
	"slag_lands": "shot", # lob_land uses the remote mark.
	"refraction": "shot", # aoe.pattern_line 4, oriented toward the target.

	# Path movement into striking range, or a strike swept along the route.
	"skitter_strike": "charge",
	"lunge": "charge",
	"dust_advance": "charge",
	"rush": "charge",
	"marching_blow": "charge",
	"smolder_slide": "charge",
	"spatter": "charge",
	"cudgel_press": "charge",
	"saw_jab": "charge",
	"glass_lunge": "charge", # move_toward and forward aoe.pattern.
	"spear_advance": "charge",
	"worldspine_claw": "charge", # move_toward and adjacent committed_shape crescent.
	"razor_dive": "charge", # committed_shape swept_path.
	"void_claw": "charge",
	"hooked_sweep": "charge", # move_toward and close guardian_shape sweep.
	"rime_trail": "charge",
	"harrowing_pounce": "charge",
	"frostbite": "charge",
	"razor_pinion": "charge", # move_toward and close guardian_shape sweep.
	"grave_dive": "charge",
	"last_procession": "charge",
	"circle": "charge",
	"peck": "charge",
	"brace": "charge", # Stoneback Mite has move_toward and melee. Mortar only blocks.
	"grasp": "charge",
	"drift": "charge",
	"arc_jab": "charge",
	"slash": "charge",
	"gnaw": "charge",
	"scuttle": "charge",
	"dive": "charge", # committed_shape swept_path.
	"talon_rake": "charge",
	"closing_shade": "charge",

	"ambush": "melee", # melee.range 1 with no movement.
	"fade": "leap", # veil_blink.destination behind_hero.
	"burrow": "leap", # burrow.mark hero_tile, the subsequent emergence site.
	"erupt": "leap", # Resurfaces on the Burrow mark.

	# Surrounding patterns are anchored to the caster, including after movement.
	"cinder_bloom": "self", # aoe.range 0, four surrounding offsets.
	"crushing_step": "self", # aoe.range 0, four surrounding offsets.
	"bile_burst": "self", # aoe.range 0, surrounding offsets.
	"hollow_gale": "self", # committed_shape ring.
	"eye_of_storm": "self", # committed_shape ring, minimum_range 2.
	"whiteout_lance": "self", # committed_shape cross, arms from all four sides.

	"coil": NONE, # move_toward, block.
	"ward_chant": NONE, # move_toward, block.
	"retreat_step": NONE, # move_away, block.
	"bulwark": NONE, # guard_ally.
	"slag_shell": NONE, # block.
	"ooze_advance": NONE, # move_toward only.
	"hiss_back": NONE, # move_away, block.
	"pustule_shell": NONE, # stoneskin.
	"shale_advance": NONE, # move_toward only.
	"iron_guard": NONE, # move_toward, block.
	"triage_suture": NONE, # move_toward, heal_ally.
	"field_brace": NONE, # move_toward, guard_ally.
	"refract_guard": NONE, # move_away, block.
	"shroudstep": NONE, # move_away only.
	"peal": NONE, # move_toward only. Peal is a battlefield beat.
	"call_the_spark": NONE, # summon_minions.
	"upheaval": NONE, # move_toward only. Upheaval is a battlefield beat.
	"snuff": NONE, # summon_minions or move_toward with snuff_brazier.
	"withdraw": NONE, # move_away, block.
	"still_air": NONE, # block.
	"kindle": NONE, # kindle.
	"scurry": NONE, # move_away only.
	"charge": NONE, # gain_charge.
	"recede": NONE, # move_away only.
	"root_mend": NONE, # heal_ally.
	"crystal_guard": NONE, # guard_ally.
	"advance": NONE, # move_toward only.
	"hover": NONE, # move_away, block.

	"call_the_wind": NONE, # call_wind.direction applies board-wide.
	"last_eclipse": "shot", # umbra_eclipse damages remote eclipsed tiles; the arc names the dragon.
	"crownfire": "shot", # detonate_cinders remotely, then move_toward and melee.
	"cinder_maw": "shot", # move_toward and melee, then remote cinder_marks.
}
