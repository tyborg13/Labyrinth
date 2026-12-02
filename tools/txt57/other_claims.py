"""Claim reviews for opening boons, omens, Depths and services."""

BOON = "scripts/opening_boon_rules.gd"
OMEN = "scripts/omen_rules.gd"
DEPTH = "scripts/depth_rules.gd"
RUN = "scripts/run_engine.gd"

BOONS = {
    "elemental_gift": ("spells", f"{BOON}:59, {BOON}:105, {BOON}:165", [
        "The secondary choice adds 1 spell.",
        "The roll contains 3 distinct spells.",
        "Each offer belongs to the named element and rare reward-spell pool.",
    ]),
    "armory": ("gear", f"{BOON}:72, {BOON}:118, {BOON}:181", [
        "The named rare piece replaces the named equipped starter in the same slot.",
        "The displaced starter is removed from ownership, without moving it to the pack.",
    ]),
    "heirloom": ("gear", f"{BOON}:39, {BOON}:181, scripts/progression_store.gd:2103", [
        "The chosen heirloom is the saved base piece.",
        "The piece starts equipped in its native slot and consumes the saved heirloom.",
    ]),
    "purge": ("removal", f"{BOON}:149, {BOON}:167, {BOON}:196", [
        "The choice removes exactly 2 starter spell instances.",
        "Only starter spells currently in the deck can be selected for removal.",
    ]),
    "focus": ("spells", f"{BOON}:105, {BOON}:149, {BOON}:196", [
        "The roll is for one eligible element.",
        "Each of the 4 replacement spells is common and belongs to that element.",
        "The 4 starters in the resolved offer are removed before the roll enters the deck.",
    ]),
    "vitality": ("health", f"{BOON}:202", [
        "Max Health increases by 6.",
        "Current Health also rises by 6, as permitted by the new maximum.",
    ]),
    "trinket": ("relic_health", f"{BOON}:83, {BOON}:127, {BOON}:205", [
        "The named common relic is awarded. Owned and exclusive relics are excluded from the roll.",
    ]),
    "blood_price": ("spells", f"{BOON}:114, {BOON}:165, {BOON}:176", [
        "The chosen bargain loses 5 max Health.",
        "The secondary choice adds exactly 1 spell.",
        "The roll contains 5 distinct rare reward spells.",
    ]),
    "pawned_light": ("relic_health", f"{BOON}:83, {BOON}:127, {BOON}:205", [
        "The named rare relic is awarded before the Health reset.",
        "The target is half of the resulting max Health.",
    ]),
    "debt": ("surcharge", f"{BOON}:209, {BOON}:219, {BOON}:226, {RUN}:1651", [
        "The boon gives 120 Embers.",
        "The surcharge attaches to the first Scavenger room.",
        "Purchase and purge prices charge 50% more rounded up to a whole Ember.",
        "Subsequent Scavenger rooms retain their ordinary prices.",
    ]),
}

BOON_CARD = "Opening Boon offer card"
BOON_SECONDARY = "Opening Boon secondary choice"
PICKER = "New Descent Depth modifier list (absent from txt46)"


def add_boons(audit, catalog):
    for id, spec in catalog["boons"].items():
        audit.owner(id, spec["name"], "Boon")
        case, evidence, claims = BOONS[id]
        audit.claim(id, f"Resolved offer sample: “{audit.proof['BOON'][id]}”", "scripts/opening_boon_card.gd:94, scripts/opening_boon_rules.gd:264",
                    f"{id} chosen")
        for claim in claims:
            audit.claim(id, claim, evidence, f"{id} {case}")
    audit.claim("pawned_light", "“Half Health” leaves the reference value and rounding implicit.", f"{BOON}:205",
                "pawned_light wounded_start, pawned_light relic_health", "VAGUE",
                "Select Pawned Light at a wounded Depth 6 opening with current Health 21 and max Health 24.",
                "Current Health becomes 12, and the controlled odd-max fixture confirms upward rounding.", BOON_CARD)
    dialogue = {
        "offer": ("Introduces the pending choice.", "scripts/opening_boon_flow.gd:36", ""),
        "taken": ("Acknowledges an accepted offer.", "scripts/opening_boon_flow.gd:70", "vitality chosen"),
        "declined": ("A declined offer applies no boon.", f"{BOON}:158, {BOON}:212", "boon_decline choice"),
        "decline": ("Resolves the offer without taking a boon.", "scripts/opening_boon_overlay.gd:115", "boon_decline choice"),
        "heirloom_prompt": ("The saved base piece can return on a later descent as an Heirloom offer.",
                            f"{BOON}:39, {BOON}:249", "heirloom gear"),
        "leave_nothing": ("Does not save a newly selected piece.",
                          f"{BOON}:249, scripts/progression_store.gd:2095", ""),
        "heirloom_confirmation": ("Confirms the stored base piece.", f"{BOON}:249, scripts/dialogue_engine.gd:154", "heirloom gear"),
        "back": ("Returns to the offer before selecting a spell.", "scripts/opening_boon_overlay.gd:164", ""),
    }
    for id, text in catalog["dialogue"].items():
        key = f"dialogue_{id}"
        audit.owner(key, f"Boon dialogue · {id.replace('_', ' ')}", "Boon dialogue")
        claim, evidence, case = dialogue[id]
        actual = audit.proof["DIALOGUE"].get(id, text)
        audit.claim(key, f"“{actual}” · {claim}", evidence, case)


OMENS = {
    "ember_ward": ("effect", f"{OMEN}:73", ["At combat start, give the hero 6 Block."]),
    "stone_vow": ("effect", f"{OMEN}:73", ["At combat start, give the hero 4 Stoneskin."]),
    "quickened_blood": ("effect", f"{OMEN}:94", ["Only the first hero turn gains the bonus.", "The bonus is 1 Card Play."]),
    "lantern_sight": ("effect", f"{OMEN}:77, scripts/combat_engine.gd:5311", ["The hero starts with Vision.", "Vision ticks down from 3 on hero activations."]),
    "ember_tithe": ("effect", f"{OMEN}:123, scripts/combat_engine.gd:4911", ["Enemy Ember drops are the target.", "The drop multiplier is 150% and the final amount rounds half up."]),
    "hunted": ("roster", "scripts/run_engine.gd:2354, scripts/room_generator.gd:366, scripts/difficulty_tier_rules.gd:85", [
        "The effect applies to normal combat rooms.", "Adds 1 enemy where an eligible tile is free.",
        "At the starting roster cap of 5, extra Health substitutes for the enemy.",
        "The substitution is 20% more Health rounded up.",
    ]),
    "dread": ("effect", f"{OMEN}:73", ["At combat start, give the hero 3 Expose."]),
    "leaden_limbs": ("effect", f"{OMEN}:100, {OMEN}:119", ["The reduction is restricted to the first turn.", "The reduction is 1 Movement with a zero floor."]),
    "kindled": ("effect", f"{OMEN}:82", ["At combat start, the hero begins on Fire where Fire placement is permitted."]),
    "deepening_dark": ("effect", f"{OMEN}:86", ["On room creation it adjusts the starting Umbra stage.", "Below Heart the base stage advances 1 stage."]),
    "tithe_of_ash": ("effect", f"{OMEN}:123, scripts/combat_engine.gd:4911", ["Enemy Ember drops are the target.", "The drop multiplier is 50% and the final amount rounds half up."]),
}


def add_omens(audit, catalog, inline):
    for id, spec in catalog.items():
        audit.owner(id, spec["name"], "Omen")
        case, evidence, claims = OMENS[id]
        description = audit.proof["OMEN"][id].splitlines()[2]
        audit.claim(id, f"Badge and preview wording: “{inline(description)}”", "scripts/omen_badges.gd:70, scripts/event_rules.gd:523",
                    f"{id} {case}")
        for claim in claims:
            audit.claim(id, claim, evidence, f"{id} {case}")
        audit.claim(id, f"Duration is {spec['fights']} completed combats.",
                    f"{OMEN}:21, {OMEN}:38, {RUN}:1243", f"{id} duration")
    audit.claim("ember_ward", "Remaining duration survives checkpoint load and reacquisition refreshes to 3.",
                f"{OMEN}:21, scripts/progression_store.gd:842, scripts/progression_store.gd:663", "omens save_continue")
    omen_surfaces = lambda id: audit.census_surfaces("omen:" + id, "Event choice preview", "event result's duration row", "room and combat omen badges")
    audit.claim("deepening_dark", "The Umbra is one stage deeper in each combat.", f"{OMEN}:86",
                "deepening_dark effect", "FALSE", "Enter a combat whose starting Umbra is already Heart with Deepening Dark active.",
                "The stage stays Heart because the omen cannot deepen it to Eclipse.", omen_surfaces("deepening_dark"))
    audit.claim("hunted", "“Normal combat” and “if it can't” leave the substitution gate implicit.",
                "scripts/run_engine.gd:2354, scripts/room_generator.gd:366", "hunted roster", "VAGUE",
                "Compare an ordinary room at the 5-enemy cap with a Guardian room.",
                "The ordinary room gets the Health substitute, and the Guardian room gets neither an enemy nor the substitute.",
                omen_surfaces("hunted"))
    audit.claim("hunted", "“One more”; “gets”; “it can't”; semicolon.",
                "scripts/game_data.gd:135, scripts/room_generator.gd:386", "hunted roster", "VAGUE",
                "Inspect the Hunted tooltip in an ordinary room with 2 starters and legal space.",
                "The roster gains 1 enemy, and the line uses a number word, an outside-vocabulary verb and non-template phrasing.",
                omen_surfaces("hunted"))
    for id, wording in [("deepening_dark", "one stage"), ("leaden_limbs", "less Movement")]:
        audit.claim(id, f"“{wording}” is outside the number or effect vocabulary.",
                    OMENS[id][1], f"{id} effect", "VAGUE",
                    "Inspect the omen after acquiring it and enter an eligible normal combat.",
                    "The code applies the signed integer from the catalog at the combat opening.",
                    omen_surfaces(id))


DEPTHS = {
    1: ("The guardian node-pick weight multiplies by 1.6.", f"{DEPTH}:43, scripts/section_map_graph.gd:238"),
    2: ("Regular enemies add 1 damage to positive damage actions. Summons do not get the regular-enemy bonus.", f"{DEPTH}:46, {DEPTH}:69"),
    3: ("The Guardian category adds 2 damage and includes Guardian helpers.", f"{DEPTH}:46, {DEPTH}:62"),
    4: ("Dragon damage gains 2.", f"{DEPTH}:46, {DEPTH}:62"),
    5: ("The Hearth's healing decreases from 6 to 5 before missing-Health caps.", f"{DEPTH}:94, {RUN}:1796"),
    6: ("Run-start current Health is 85% of max Health, rounded up.", f"{DEPTH}:91, {RUN}:184"),
    7: ("Regular enemies start at 110% of ordinary max Health, rounded up, excluding summons.", f"{DEPTH}:46, {DEPTH}:52"),
    8: ("Guardians and their helpers get 110% max Health, rounded up.", f"{DEPTH}:46, {DEPTH}:52"),
    9: ("Dragons get 108% max Health, rounded up.", f"{DEPTH}:46, {DEPTH}:52"),
    10: ("A new run starts with Hunted for 2 combats.", f"{RUN}:221, {OMEN}:21"),
    11: ("Umbra sight loses 1 tile in Sections II–VI, with a floor of 1 and Clear/Eclipse exceptions.", f"{DEPTH}:83, scripts/combat_engine.gd:349"),
    12: ("Standard rarity-roll weights become 12/7/4/3 for common/rare/epic/legendary. The ordinary full-pool Rare share changes from 8/29 to 7/26.", f"{DEPTH}:97, {RUN}:2738"),
    13: ("Dragon death and victory Embers total 75% of the adjusted base, with half-up rounding.", f"{DEPTH}:100, {RUN}:1309"),
    14: ("Run-start max Health decreases by 2.", f"{DEPTH}:88, {RUN}:131"),
    15: ("Event Health and max Health costs increase by 1 and Ember costs scale to 125%, rounded up to a multiple of 5. Positive gains stay the same.", f"{DEPTH}:111, {DEPTH}:118"),
    16: ("Scavenger stock buys scale to 110%, rounded up to a multiple of 5. Spell purge keeps its separate fee.", f"{DEPTH}:114, {RUN}:1425, {RUN}:1651"),
    17: ("Regular enemy initiative drops by 1 with a floor of 3.", f"{DEPTH}:77"),
    18: ("Fatigue's base damage increases by 1.", "scripts/combat_engine.gd:670"),
    19: ("Guardian layout generation attempts to add 1 helper of the selected type to an eligible tile.", "scripts/room_generator.gd:326, scripts/room_generator.gd:336"),
    20: ("Noctyrax adds 25% Health after the shared dragon scaling and rounding, and 2 damage atop the earlier 2.", f"{DEPTH}:52, {DEPTH}:62"),
}

DEPTH_FINDINGS = {
    1: ("“More routes” leaves the probability and possible count unclear.",
        "Select Depth 1 and compare the Guardian weight with Depth 0.",
        "The route generator uses a 1.6× Guardian weight rather than a fixed extra node count."),
    2: ("“Enemies strike harder” leaves the class and damage amount implicit.",
        "Compare a crawler's positive-damage action and a summoned enemy at Depth 2.",
        "The crawler gets +1 damage while the summon gets zero bonus."),
    3: ("“Guardians strike harder” leaves the damage amount and helpers implicit.",
        "Generate a Guardian helper at Depth 3.",
        "The helper receives the same +2 damage as the Guardian."),
    4: ("“Dragons strike harder” leaves the amount and affected action types implicit.",
        "Compare a dragon attack at Depths 3 and 4.",
        "The positive damage payload receives +2."),
    5: ("“Restores less” leaves the Health delta implicit.",
        "Compare the Linger quote at Depths 0 and 5 with enough Health missing.",
        "The same choice grants 6 at Depth 0 and 5 at Depth 5."),
    6: ("“Wounded” does not identify the starting current Health.",
        "Use a 41 max Health start at Depth 6.",
        "Current Health starts at 35 because 85% rounds up."),
    7: ("“Hardier” does not name Health or the covered enemy class.",
        "Compare a natural crawler and a summon with base 41 Health at Depth 7.",
        "The natural crawler gets 46 Health and the summon stays at 41."),
    8: ("“Hardier” omits Health, the amount and Guardian helpers.",
        "Generate a Guardian helper with base 41 Health at Depth 8.",
        "The helper's Health changes to 46."),
    9: ("“Hardier” omits Health and the amount.",
        "Compare a dragon's 41 base Health at Depths 8 and 9.",
        "The final Health changes from 41 to 45."),
    11: ("“The Umbra presses closer” leaves sight and section timing implicit.",
         "Compare Heart in Sections I and II at Depth 11 with base radius 4.",
         "Radius is 4 in Section I and 3 in Section II."),
    12: ("“Offered less often” leaves the reward source and weight unclear.",
         "Compare the ordinary four-rarity pool with the Depth 12 pool.",
         "Rare drops from 8/29 to 7/26 in a full random reward pool, and the ordinary rarity weight function supplies the change."),
    13: ("“Fewer Embers” omits multiplier and rounding.",
         "Compare a 10-Ember dragon death and 5-Ember victory component at Depth 13.",
         "The death yields 8 and the victory pays 3 so the total is the once-rounded 75% of 15."),
    14: ("“Your body is frailer” does not identify max Health or the amount.",
         "Compare a 41 max Health start at Depths 13 and 14.",
         "The run starts with max Health 39 at Depth 14."),
    15: ("“Events demand more” leaves cost types and increases implicit.",
         "Compare a 5-Health cost, 2-max-Health cost and 25-Ember cost at Depth 15.",
         "They become 6 Health, 3 max Health and 35 Embers in that order."),
    16: ("“Charges more” leaves the affected service and increase implicit.",
         "Compare a 25-Ember stock purchase and the initial spell purge at Depth 16.",
         "The purchase becomes 30 and the purge remains 50."),
    17: ("“Act sooner” leaves the class, initiative delta and cap implicit.",
         "Compare regular base initiative 6 and 3 and Guardian helper base initiative 6.",
         "They become 5, 3 and 6 in that order."),
    18: ("“Fatigue bites deeper” leaves the damage amount implicit.",
         "Compare fatigue base damage before and at Depth 18.",
         "Starting fatigue damage increases from 2 to 3."),
    19: ("“Another follower” leaves placement and starting roster limits implicit.",
         "Exercise a Guardian layout that has already reached the starter cap.",
         "The generator adds a helper candidate and the cap can trim that candidate before combat."),
    20: ("“Enraged” does not identify which stats or amounts change.",
         "Compare Noctyrax and Iskaldra with 41 base Health at Depth 20.",
         "Noctyrax starts at 57 Health and has a total +4 damage modifier, while Iskaldra starts at 45 Health."),
}


def add_depths(audit, catalog):
    for row in catalog["levels"]:
        level = row["depth"]
        id = f"depth_{level:02}"
        audit.owner(id, f"Depth {level}", "Depth")
        claim, evidence = DEPTHS[level]
        audit.claim(id, f"“{row['text']}” · {claim}", evidence, f"{id} modifier, {id} picker")
        if level in DEPTH_FINDINGS:
            claim, setup, actual = DEPTH_FINDINGS[level]
            audit.claim(id, claim, evidence, f"{id} modifier", "VAGUE", setup, actual, PICKER)
    audit.owner("depth_score", "Depth score bonus", "Depth summary")
    audit.claim("depth_score", "The picker and summary award 5% extra score per Depth, rounded half up.",
                f"{DEPTH}:139, scripts/new_descent_panel.gd:199, scripts/run_score_rules.gd:143", "depth_score bonus")


def add_services(audit):
    evidence = "scripts/run_engine.gd:1651, scripts/run_engine.gd:1662, scripts/scavenger_shop_view.gd:1269"
    audit.owner("scavenger_prices", "Scavenger stock and prices", "Service")
    for category, prices in {"gear": [100, 240, 360, 540], "magic": [50, 175, 265, 400], "item": [25, 40, 60, 90]}.items():
        for tier, price in zip(("common", "rare", "epic", "legendary"), prices):
            if tier == "legendary" and category == "item":
                # Zero live stock candidates currently use that table entry.
                continue
            audit.claim("scavenger_prices", f"Base quote for {tier} {category} is {price} Embers.", evidence,
                        "scavenger_prices price_table")
    audit.claim("scavenger_prices", "Sell value is 35% of base price rounded, min 1 for priced stock.", evidence, "scavenger_prices d0_debtfalse")
    audit.claim("scavenger_prices", "The amount quoted is the amount paid.", evidence,
                "scavenger_prices d0_debttrue, scavenger_prices d16_debttrue", "FALSE",
                "Buy the Iron Cleaver on the first Scavenger visit with Debt.",
                "The shop projects no surcharge and settles 150% of its ordinary depth-adjusted price.",
                audit.census_surfaces("iron_cleaver", "Scavenger shelf price tag", "Scavenger Buy action and affordability tooltip",
                                      "Opening Boon Debt copy explains the actual surcharge"))
    audit.owner("scavenger_purge", "Scavenger purge", "Service")
    for claim in ("The first purge costs 50 Embers.", "Each prior paid purge adds 25 Embers.", "The paid action removes 1 selected spell."):
        audit.claim("scavenger_purge", claim, f"{RUN}:1425, {RUN}:1436", "scavenger_purge prices_and_payment")
    audit.owner("scavenger_dialogue", "Scavenger dialogue", "Service")
    audit.claim("scavenger_dialogue", "The greeting mentions cards, steel and bottled items, which the stock can contain.",
                "scripts/dialogue_engine.gd:35, scripts/run_engine.gd:2880", "scavenger_prices price_table")
    entries = {
        "hearth_linger": ("Linger", "Heal, continue. The chip gives the actual recoverable amount (6 at Depth 0, 5 at Depth 5 in the wounded fixture).",
                          "scripts/run_scene.gd:15265, scripts/run_engine.gd:1799", "depth0, hearth_linger depth5"),
        "hearth_purge": ("Purge", "Remove 1 spell without spending Embers and continue.",
                         "scripts/run_scene.gd:15285, scripts/run_engine.gd:1436", "free_remove"),
        "hearth_embrace": ("Embrace", "Bank the amount shown from held Embers and end the run.",
                           "scripts/run_scene.gd:15271, scripts/run_scene.gd:28603", "wallet_quote"),
        "hearth_strength": ("Draw Strength", "Spend the quoted level cost, gain a level and +1 Skill Point, and continue.",
                            "scripts/run_scene.gd:15273, scripts/run_scene.gd:30712, scripts/run_engine.gd:2002", "level_quote"),
        "warband": ("Warband", "The successful bounty uses the enhanced 1.5× Ember pool. The Captain's spoils are an equipment drop.",
                    "scripts/run_engine.gd:1281, scripts/special_encounter_library.gd:54, scripts/special_encounter_library.gd:71", "reward_profile"),
        "umbral_snare": ("Umbral Snare", "Normal combat reward, plus 6 Embers per open door. Doors are counted at escape.",
                        "scripts/special_encounter_library.gd:50, scripts/snare_room_rules.gd:177", "exit_bonus"),
        "ember_hoarder": ("Ember Hoarder", "The reward line fills in the actual bonus from the hoard, 7 in the fixture.",
                         "scripts/run_engine.gd:1286, scripts/hoarder_room_rules.gd:204", "hoard"),
        "last_light": ("Last Light", "At dawn the healing gives 2 Health per lit brazier up to 6, then caps at missing Health.",
                       "scripts/last_light_rules.gd:105, scripts/last_light_rules.gd:113, scripts/run_engine.gd:1362", "dawn_bonus"),
    }
    for id, (title, claim, evidence, case) in entries.items():
        audit.owner(id, title, "Service")
        audit.claim(id, claim, evidence, f"{id} {case}")
