"""Claim reviews for the schema-2 skill plate and ranked combat hooks."""

PLATE = "Skill tree detail plate (schema 2, absent from txt46's earlier Skill rows)"
GROUND_POPOVER = "combat board ground pop-up and contextual card keyword pop-up"
CHIP_DIALS = {"conductor": "Chain", "granite": "Stoneskin", "lamplight": "Light"}
GROUND_DIALS = {"kindling": "Fire", "bitter_cold": "Ice", "battering_wind": "Collision"}
SKILL_HOOK = "scripts/combat_skill_rules.gd"
LIBRARY = "scripts/skill_tree_library.gd"
COMBAT = "scripts/combat_engine.gd"

DIALS = {
    "reavers_edge": (
        f"{COMBAT}:3372, {COMBAT}:3393",
        ["The bonus is for Melee attack actions.", "The target is an enemy.", "Illusion echoes do not inherit the bonus."],
        "+{n} damage",
    ),
    "kindling": (
        "scripts/rite_rules.gd:142, scripts/combat_engine.gd:11711",
        ["The target is an enemy.", "Fire contact applies the bonus to enemy-owned and player-owned Fire."],
        "+{n} damage",
    ),
    "conductor": (
        f"{COMBAT}:3377, {COMBAT}:11938",
        ["Only player Chain gets the added reach.", "A payload without Chain does not gain Chain."],
        "+{n} tiles of reach between links",
    ),
    "battering_wind": (
        f"{SKILL_HOOK}:77, {SKILL_HOOK}:84, scripts/forced_relic_rules.gd:131",
        ["The bonus is limited to hero-owned forced collisions.", "The amount is per tile of movement that was blocked."],
        "+{n} damage per unmoved tile",
    ),
    "granite": (
        f"{COMBAT}:3383, scripts/rite_rules.gd:189",
        ["The owner gains the bonus when gaining positive Stoneskin."],
        "{n} more Stoneskin",
    ),
    "lamplight": (
        f"{COMBAT}:5271, {COMBAT}:6766",
        ["The increased radius belongs to player-owned Light.", "Light coverage uses tile distance from its source."],
        "+{n} tiles of reach",
    ),
    "bitter_cold": (
        "scripts/ice_contact_rules.gd:18, scripts/ice_contact_rules.gd:22",
        ["The bonus applies to enemies.", "Ice contact sets a minimum Expose, preserving a higher existing amount."],
        "+{n} to the Ice Expose amount",
    ),
}

EFFECTS = {
    "slow_burn": ("fuel", f"{COMBAT}:12123, {COMBAT}:12138, {COMBAT}:12145", [
        "The trigger is the hero's Burst that uses Fire as fuel.",
        "The existing Fire fuel is preserved.",
    ]),
    "firestorm": ("death_spread", f"{SKILL_HOOK}:62, {SKILL_HOOK}:109, {COMBAT}:4919", [
        "An enemy must die while on Fire.", "The hero's tile is excluded.",
        "Propagation uses side adjacency to the enemy footprint and excludes diagonals.",
    ]),
    "live_ground": ("relays", f"{SKILL_HOOK}:177, {COMBAT}:11938, {COMBAT}:11954", [
        "The trigger is player Chain with positive reach.",
        "Electrified, Fire, Ice and Rubble are relay ground. Ordinary floor is not.",
    ]),
    "thunderhead": ("activation", f"{SKILL_HOOK}:183, {SKILL_HOOK}:194, {SKILL_HOOK}:205", [
        "The timing is the start of the hero's turn.",
        "Eligible targets are enemies on Electrified ground.",
        "The payload is 3 damage per eligible enemy.",
    ]),
    "off_balance": ("participants", f"{SKILL_HOOK}:142, scripts/card_keyword_rules.gd:208", [
        "Hero-owned collisions trigger the effect.",
        "The moving enemy and each enemy blocker are eligible.",
        "The hook applies Stagger 4 before the usual Stagger resistance and turn cap.",
    ]),
    "stormwall": ("activation", f"{SKILL_HOOK}:225, {SKILL_HOOK}:240", [
        "The Push happens at the start of the hero's turn.",
        "The target is a side-adjacent enemy.",
        "The Push requests 1 tile.",
    ]),
    "rockfall": ("raised_terrain", f"{COMBAT}:5158, {SKILL_HOOK}:164", [
        "The trigger is destruction of an Outcrop raised by the hero.",
        "The target area consists of side-adjacent enemies.",
        "The damage payload is 5.",
    ]),
    "living_rock": ("stoneskin", f"{SKILL_HOOK}:137, scripts/retaliate_rules.gd:58", [
        "Positive Stoneskin is the condition.",
        "The skill contributes Retaliate 3.",
    ]),
    "afterimage": ("first_blink", f"{COMBAT}:1398, {SKILL_HOOK}:53, {SKILL_HOOK}:118", [
        "The first Blink per turn triggers the skill.",
        "The ordinary origin tile gets the Illusion.",
        "The created Illusion has 2 Health.",
    ]),
    "dawn": ("light_kills", f"{COMBAT}:6766, {SKILL_HOOK}:101, {SKILL_HOOK}:109", [
        "An enemy death in Light triggers the skill even without a hero card kill.",
        "Only the first qualifying death per turn triggers it.",
        "The skill draws 1 immediately.",
    ]),
    "creeping_frost": ("hit_classes", f"{SKILL_HOOK}:87, {SKILL_HOOK}:93, {COMBAT}:4867, {COMBAT}:4926", [
        "The enemy must be on Ice when the qualifying hit is checked.",
        "A hit including a lethal hit can place Ice on side-adjacent tiles.",
        "The hero's tile and diagonal tiles are excluded.",
    ]),
    "deep_winter": ("contact", f"{SKILL_HOOK}:128, scripts/ice_contact_rules.gd:54", [
        "Enemy entry contact with Ice triggers Immobilize. Start-turn contact alone does not.",
        "The effect is Immobilize.",
    ]),
}


def add_skills(audit, catalog):
    for id, skill in catalog["skills"].items():
        audit.owner(id, skill["name"], "Skill")
        rendered = [line.replace("   ", " ") for line in audit.proof["SURFACE"][id]]
        audit.claim(id, "Plate text: " + " / ".join(rendered), "scripts/skill_tree_plate.gd:71, scripts/skill_tree_library.gd:74",
                    f"{id} plate")
        if id in DIALS:
            evidence, clauses, amount = DIALS[id]
            for clause in clauses:
                audit.claim(id, clause, evidence, f"{id} rank1")
            for rank in range(1, 4):
                audit.claim(id, f"Rank {rank}: {amount.format(n=rank)}.", evidence, f"{id} rank{rank}")
                if id in CHIP_DIALS:
                    audit.claim(id, f"Rank {rank} projects the {CHIP_DIALS[id]} bonus into the combat card chip.",
                                "scripts/card_display_overrides.gd:225", f"skill_chips rank{rank}")
                elif id in GROUND_DIALS:
                    topic = GROUND_DIALS[id]
                    index = ("Fire", "Ice", "Collision").index(topic)
                    copy = audit.case_value[f"skill_chips ground_rank{rank}"][index]
                    audit.claim(id, f"Rank {rank} contextual {topic} pop-up: “{copy}”", "scripts/glossary.gd:99",
                                f"skill_chips ground_rank{rank}")
        else:
            case, evidence, clauses = EFFECTS[id]
            for clause in clauses:
                audit.claim(id, clause, evidence, f"{id} {case}")
    _findings(audit)
    _tree(audit, catalog)


def _findings(audit):
    audit.claim("kindling", "Timing of “Fire deals +N damage.”", "scripts/rite_rules.gd:142",
                "kindling rank1", "VAGUE", "Compare enemy Fire entry, enemy turn start and a Burst using Fire as fuel.",
                "The bonus applies to Fire contact damage at entry and turn start.", PLATE)
    audit.claim("battering_wind", "Who owns “Your Collisions.”", f"{SKILL_HOOK}:77, {SKILL_HOOK}:84",
                "battering_wind rank1", "VAGUE", "Compare the same two-tile collision produced by the hero and a non-player source.",
                "Only hero-owned forced movement gets the extra damage.", f"{PLATE}, contextual Collision card keyword pop-up")
    audit.claim("firestorm", "Every adjacent tile except the hero's receives Fire.", f"{SKILL_HOOK}:62, scripts/board_surface_rules.gd:89",
                "firestorm death_spread", "FALSE", "Kill an enemy on Fire next to a wall and keep the hero adjacent.",
                "Fire reaches the two eligible side tiles and skips both the wall and the hero.", PLATE)
    audit.claim("live_ground", "“Any ground” resolves to a relay set.", f"{SKILL_HOOK}:177, {COMBAT}:11944",
                "live_ground relays", "VAGUE", "Compare Chain's relay query on Rubble and bare traversable floor.",
                "The relay set is Electrified, Fire, Ice and Rubble, and bare floor does not relay.", PLATE)
    audit.claim("thunderhead", "At the start of every qualifying turn the skill deals damage.", f"{SKILL_HOOK}:194, scripts/shock_rules.gd:41",
                "thunderhead activation", "FALSE", "Start a Shock-restricted hero activation with an enemy on Electrified ground.",
                "The skill deals 3 normally and deals zero on the Shock-restricted activation.", PLATE)
    audit.claim("afterimage", "The first Blink leaves a new Illusion 2 at the origin.", f"{SKILL_HOOK}:14, {SKILL_HOOK}:118",
                "afterimage compass_swap", "FALSE", "With Glassway Compass, make the first Blink of the turn onto a 4-Health Illusion.",
                "The existing 4-Health Illusion returns to the origin and the new 2-Health Illusion is skipped.", PLATE)
    audit.claim("creeping_frost", "“Whenever you hit” identifies which hit classes spread Ice.", f"{SKILL_HOOK}:87, {COMBAT}:4860",
                "creeping_frost hit_classes, creeping_frost miss_and_reflect", "VAGUE",
                "Compare a positive hit fully absorbed by Block, a zero-damage payload, a kill, an out-of-range shot, a Glacial Mirror bounce, an Illusion echo and Retaliate.",
                "A blocked positive hit, killing hit and hero Retaliate spread Ice, while misses, zero payloads, reflection and echoes leave Ice unchanged.", PLATE)
    audit.claim("bitter_cold", "“Ice gives enemies” omits the contact timing and minimum.",
                "scripts/ice_contact_rules.gd:18, scripts/ice_contact_rules.gd:22", "bitter_cold rank1", "VAGUE",
                "Let a crawler enter Ice at rank 1 and then start its turn on that tile.",
                "Entry sets Expose to at least 3, and the next start keeps an existing 3.", PLATE)


def _tree(audit, catalog):
    entries = {
        "points_per_level": ("Gain 1 skill point for each level gained after Level 1.", f"{LIBRARY}:92, scripts/progression_store.gd:1613", "gate"),
        "twist_needs_dial_ranks": ("Needs 1 rank of Kindling. The same 1-rank gate applies on each path.", f"{LIBRARY}:126, {LIBRARY}:130", "gate"),
        "mastery_needs_dial_ranks": ("Needs all 3 ranks of Kindling. The same 3-rank gate applies on each path.", f"{LIBRARY}:137", "gate"),
        "mastery_needs_twist": ("Needs Slow Burn. The gate is the corresponding Twist on each path.", f"{LIBRARY}:139", "gate"),
        "mastery_needs_points_spent": ("Needs 8 points spent (7 so far). The spent threshold is checked before buying the Mastery.", f"{LIBRARY}:141", "gate"),
        "masteries_per_build": ("ONE PER BUILD. You already have a Mastery. Reset to change it.", f"{LIBRARY}:104, {LIBRARY}:134, scripts/skill_tree_plate.gd:78", "gate"),
        "reset_cost_moltshards": ("Reset costs 1 Moltshard and refunds the build's spent points.", "scripts/skill_tree_plate.gd:246, scripts/progression_store.gd:2047", "payment"),
        "demo_masteries_locked": ("Full game. Demo builds lock the Mastery tier.", f"{LIBRARY}:110, scripts/demo_build.gd:5", "build"),
    }
    for id in catalog["rules"]:
        audit.owner(id, id.replace("_", " ").capitalize(), "Skill rule")
        claim, evidence, case = entries[id]
        audit.claim(id, claim, evidence, f"{id} {case}")
    for path in catalog["paths"]:
        id = f"path_{path['id']}"
        audit.owner(id, f"{path['name']} path", "Skill path")
        audit.claim(id, f"The screen uses the path name {path['name']}. Authored style sentence absent from the plate: “{path['style']}”",
                    "scripts/skill_tree_library.gd:43, scripts/skill_tree_view.gd:79, scripts/skill_tree_plate.gd:79",
                    f"{id} plate_heading")
