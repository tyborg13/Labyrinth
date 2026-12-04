#!/usr/bin/env python3
"""Developer-facing card scoring heuristic for balance exploration.

This tool intentionally lives outside the gameplay runtime. It gives the team a
stable, reviewable baseline for valuing cards in "health saved equivalent"
terms without coupling the live game to the balance model.

Current encounter assumptions that shape the coefficients but are not directly
scored here: legacy runs contain six four-depth sequences with 3/4/5
standard-enemy density before each boss gate. Section-map table fights use the
minimum of depth-band tier and section fight-number tier (1-2:1, 3-4:2, 5+:3),
with post-expansion tier ceilings 3/5/5 and fight-number caps 3/3/4/5/5/5
(the final fight cap continues for later fights). Tutorial, special, Guardian and resolved
mystery fights count; bosses do not. Intrinsic card coefficients are unchanged.
Revision 9 ends at Noctyrax at depth 16 after three of the five shuffled
elemental dragons. Older runs use all five and end at depth 24. Boss health, primary attacks and support use completed-sequence scaling;
the six battlefield rules retain their authored dials. Lateral rooms
remain deck-building route choices, but a guaranteed outward route appears after
three visited rooms at the current depth when no outward route is otherwise
available. The local combat band is wider: depth 1 enemies have 85% HP, depth 2
uses base stats, and depth 3 enemies have 112% HP. Standard depths share the same normal-room roster
eligibility; depth controls stats and bounds the fight-number tier instead of gating enemy types.
The first combat remains a kill-all tutorial. Standard rooms in layout revision 6+ always use kill-all. Revisions 3–5 retain
the seeded 50/25/25 mix of kill-all, kill-leader, and reach-exit objectives;
survive is temporarily out of rotation but retains saved-encounter support;
boss rooms always use kill-leader without generic leader stat scaling.
Survival targets initiative 42/46/50 by local depth with one reinforcement every
16 time; reach-exit rooms add 1/2/2 enemies and three crates while favoring
control intents and blocking routes. These objective-dependent pressures are
reported as analytics cohorts rather than baked into every card's intrinsic
coefficient: movement and control matter more for exits, AOE matters more for
reinforcement density, and execute damage matters most against leaders.
Each player activation also grants a shared two-tile movement pool that can be
split before, between, or after printed card plays without spending a play or
initiative Time. Because it is turn-shared rather than card-owned, this tool
reports that positioning resource but does not add it to every card's intrinsic
reach or movement value.
Cinder Oozes join fire rooms and split into summoned, rewardless Cinder
Droplets rather than extra ember or death-card-play payouts. Frostglass Lancers
join ice rooms as precision three-tile line-thrust enemies with a one-tile approach that can move sideways
to set up a lane. Chainbound Gaolers join air rooms as mid-slow
pull/immobilize control anchors without stacking with wardens in their seeded
compositions. Grave surgeons join frontline pools as low-damage support enemies
that heal or guard the most injured/threatened nearby enemy on the same support
scaling curve as enemy block/healing. Warden Bulwark grants its scaled Block to
every other living enemy but not the Warden, making focus fire, Pierce,
and broad damage especially valuable in Warden compositions without changing
their intrinsic coefficients. Shale bloomers join earth rooms as Rubble and Expose controllers. Generic enemies keep their printed intent actions
instead of being rewritten to match the room element. Eight enemy intent attacks gain one point of immediate damage (pla-07).
Normal enemies refresh intents through explicit frontliner, artillery,
skirmisher, protector, controller, or support profiles. Tactically dead options
such as stationary out-of-range shots, irrelevant retreats, unavailable heals,
and distant defensive turns are rejected; seeded weighted variation remains
only among near-best legal choices. Supports prioritize injured or threatened
allies and hold a legal back-line support position, while protectors guard an
exposed squad and otherwise advance to screen it. This increases realized enemy
pressure and support reliability relative to full-list weighted roulette but
does not change any printed card coefficient.
Revealed enemy execution is deterministic: advancing attack intents stop at the
first reachable attack-enabling tile with safe paths breaking equal-length
ties; retreat attacks preserve their follow-up, attackless retreats maximize
safe separation, and equal-distance player-side target ties prefer illusions.
Future-turn route scoring treats destructible terrain as finite clearing time,
allied congestion as a current hard blocker while crediting open current-turn
detours, and traps as high-cost but traversable when no safe route exists. It
compares true total cost before open-prefix length and uses strongest immediate
progress to break equal-cost route ties, delaying detours until a blocker is
actually near instead of producing an early U-shaped movement.
Conservative threat unions are supplemented by the exact current route,
destination, and projected attack, including action-denying statuses and
deterministic lightning-strike tiles.
Later sequences keep the local curve while raising
enemy HP by factors 1.00/1.08/1.24/1.32 in revision 9. Damaging intents add
0/1/2/2 and support adds 0/0/1/2. Six-section runs retain the 8% per-section
steps and damage 0/1/1/2/2/3 and support 0/0/1/1/2/2. Zekarion's 2x2 footprint makes printed reach feel larger. Its
Overload keeps a live shot 3 and fires Lightning Storm 6 (7 at half Health), Chain 0, across the live Electrified field. Storm Lash retains its live shot and
Electrified fuel without the former charge pulse. All six dragons use one
source-owned battlefield rule, replacing their bespoke secondary riders.
Vyraketh spreads Fire, Tharokh raises guarded Outcrops, Iskaldra hits Ice,
Vaeloryx turns its Gust clockwise, and Noctyrax Blinks hidden Acolytes. Four
finite regular lieutenant rosters (one Droplet, two Grubs, two Spitters, one
Shrike) complement the unchanged Wisp/Acolyte rosters and existing summon intents. These are encounter assumptions,
not intrinsic card coefficients or guaranteed trophy/prepared-board uptime. Large
enemies use actor-level targeting: one legal visible footprint tile makes the
whole footprint clickable, but the action still counts as one target and one
hit for scoring.
Elemental rooms seed 2-3 single-use traps. Direct damage only hits the
center occupant; center and four cardinal neighbors receive Fire, Ice, Rubble or Electrified.
Air traps push cardinal neighbors outward. Shared permanent surfaces replace
intensity: Fire deals 2 on entry and 3 on actor start; Ice Exposes 2 a unit on
entry or eligible actor start. Cards with "On Ice: also Stagger 6" delay
eligible targets by 6. Rubble costs 2 to leave with a
fresh-allowance minimum-progress rule. Electrified supports immediate cardinal
component discharge and optional intrinsic Chain relays. Setup is finite geometry,
not permanent uptime. The scorer values expected useful contact, connectivity,
placement constraints and consumed fuel separately; no relics or prebuilt board
are assumed. First-sequence trap damage remains 6/7/8 at depths 1/2/3 and 5 in
first-boss rooms. Revision 9 section bonuses are 0/1/2/2, with
0/1/1/2/2/3 retained on older layouts.
Combat and boss rooms scatter 0/1/2 consumable item cards at
15/65/20 percent, spacing them away from equipment and each other. A free item
slot grants the pickup to hand (or the top of draw at the seven-card hand cap);
full item slots store it only in reserve. Pickup access is encounter context,
not an intrinsic draw or tempo bonus. Equipment drop eligibility/rates are
unchanged. Combat rooms scatter 5-7 low-HP boxes/crates across eligible
passable floor tiles, including edge-band tiles when connectivity stays intact.
Those crates block movement without blocking line of sight and take damage from
area effects and deterministic lightning strikes; trap wakes do not directly damage them. The
existing AOE tile multiplier represents that conditional clearing upside rather
than adding a layout-independent terrain coefficient.
Enemies killed by a card add a bonus card play for the turn, so large damage and
broad damage get a small execute-tempo premium.
Player flow assumes 2 cards per turn, 2 draw per turn, and a 7-card max hand;
the scorer values printed draw without simulating current hand occupancy.
Permanent progression uses qualitative skills and leaves player base initiative
fixed at 9. Every fourth character level grants one bounded Defiance charge,
through five charges at level 20; each charge restores 25% maximum health after
otherwise-lethal damage and does not refill within a run. The scorer uses a
no-skill, no-Defiance reference profile; skill and Defiance effects remain
separate cohort dimensions in local analytics instead of changing intrinsic
printed-card coefficients.
"""

from __future__ import annotations

import argparse
import json
from dataclasses import asdict, dataclass
from pathlib import Path
from typing import Any


REPO_ROOT = Path(__file__).resolve().parent.parent
BALANCE_REVISION = "pla_rollout_2026_11"
DEFAULT_CARDS_PATH = REPO_ROOT / "data" / "cards.json"
DEFAULT_EQUIPMENT_PATH = REPO_ROOT / "data" / "equipment.json"

DEPTHS_PER_SEQUENCE = 4
FOUR_SECTION_REVISION = 9
DEFAULT_SEQUENCES_PER_RUN = 4
LEGACY_SEQUENCES_PER_RUN = 6
PLAYER_BASE_INITIATIVE = 9
BASE_CARDS_PER_TURN = 2
BASE_DRAW_PER_TURN = 2
BASE_PLAYER_MOVEMENT = 2
MAX_HAND_SIZE = 7
COMBAT_OBJECTIVE_WEIGHTS_PERCENT = {
    "kill_all": 100,
    "kill_leader": 0,
    "survive": 0,
    "reach_exit": 0,
}
SURVIVAL_TARGET_CLOCK_BY_LOCAL_DEPTH = [42, 46, 50]
SURVIVAL_REINFORCEMENT_INTERVAL = 16
REACH_EXIT_EXTRA_ENEMIES_BY_LOCAL_DEPTH = [1, 2, 2]
REACH_EXIT_TERRAIN_BONUS = 3
SKILL_SCORE_PROFILE = "no_skills"
ENEMY_HP_SCALE_PER_SEQUENCE = 0.08
ENEMY_HP_FLAT_BONUS_PER_SEQUENCE = 0
ENEMY_DAMAGE_BONUS_BY_SEQUENCE = [0, 1, 1, 2, 2, 3]
ENEMY_SUPPORT_BONUS_BY_SEQUENCE = [0, 0, 1, 1, 2, 2]
DEFIANCE_LEVEL_INTERVAL = 4
DEFIANCE_MAX_CHARGES = 5
DEFIANCE_RESTORE_FRACTION = 0.25
ELEMENTS = {"fire", "ice", "lightning", "air", "earth"}
SOURCE_FILTERS = (
    "all",
    "reward-pool",
    "elemental-reward",
    "neutral-reward",
    "equipment",
    "item",
    "starter",
)

BOSS_ENCOUNTER_ROLES = {
    "zekarion": "HP62; two Wisps and capped Call Wisps; Skybreak5 on nine separated scatter tiles; cycle Skybreak, Storm Lash, Call Wisps, Skybreak, Overload; Storm Lash4; Overload shot3 plus Lightning Storm damage5 Chain1, Chain2 at half Health",
    "tharokh": "HP72; two finite Burrow Grubs; Stonewake damage6, Claw damage15, Bedrock damage10; guarded source-owned length5 health4 Upheaval every second hero turn, each hero turn at half Health; radius1 consuming Faultline8 plus shot4",
    "vyraketh": "HP52; one finite Cinder Droplet; Cinder Maw8, Breath6; seven-cell Fire renewal; Wildfire spreads all on Breath, every second source turn at half Health; Crownfire detonates only remembered marks",
    "vaeloryx": "HP50; one finite Gust Shrike; live Skyhook4, swept Dive7, ring Gale6 Push1 and Eye8/bite4; clockwise Gust after each source turn, Push1 then Push2 at half Health; no recorded wake",
    "iskaldra": "two finite Rime Spitters; Mantle, Shatter and crossed Ice; Frostbite3 on Talon, every second source turn at half Health; Mantle absorbs the hit and extends Shatterstorm",
    "noctyrax": "HP64, Void Claw10; two Acolytes and capped Last Eclipse replacement; snuff, darkness, braziers and live pursuit; Void Claw Blinks hidden Acolytes3; no half-Health change or player-anchored sweeps",
}

# Director-authored section regulars. Context only: no intrinsic card coefficient changes.
SECTION_ENEMY_ROSTER = {
    "burrow_grub": {"keyword": "marked", "section": "earth", "hp": 12, "initiative": 10, "reward_embers": 10,
                    "first_weighted_cadence": 14.6, "repeat_weighted_cadence": 14.75,
                    "reach": "Gnaw Move 2 + melee 3; Burrow marks hero tile, forced Erupt 6",
                    "support": "Erupt displaces center, pushes cardinal neighbors, leaves Rubble, self-Expose 2; no exit leaves center in place and surfaces nearby",
                    "counterplay": "leave the mark, place an enemy on it, punish self-Expose"},
    "ember_tick": {"section": "fire", "hp": 6, "initiative": 8, "reward_embers": 6,
                   "first_weighted_cadence": 12.0, "repeat_weighted_cadence": 12.0,
                   "reach": "Scuttle Move 3 and melee 2. The death Burst deals 4 on the source tile and four orthogonal neighbors.",
                   "support": "Kindle adds 2 until death, max bonus 4; death leaves Fire; breadth-first chains",
                   "counterplay": "kill at range, push beside allies, block burst damage"},
}

ENEMY_TACTICAL_ROLES = {
    "frontliner": "close distance and convert reachable attacks",
    "artillery": "hold useful range and establish legal shots",
    "skirmisher": "kite at close range and advance only to establish pressure",
    "protector": "guard exposed allies or advance to screen the back line",
    "controller": "establish range for control and pressure actions",
    "support": "heal or guard relevant allies and avoid unnecessary melee pursuit",
}


GUARDIAN_ASSUMPTIONS = {
    "map": "one optional named Guardian on a route, replacing another fight in the section budget",
    "roster": "one 30–66 HP bespoke leader plus one or two initial 4–6 HP helpers; all have 1x1 footprints",
    "clock": "Guardians initiative 9–12 plus Time 4–7; Cantor 11, Roc 9; Guardian Tender/Fledgling 12, Wisp 19; other helpers 8–10 plus Time 4–6; ordinary Wisp remains 7 plus 4",
    "telegraphs": "authored directional patterns hold orientation and relative approach; displacement and surviving interrupted approaches reanchor their footprint; ordinary attacks use live targets; skipped slots advance",
    "cohort_pressure": "initial helpers are finite; only authored Call the Spark and Snuff renew Wisps/Shades within their data-authored living-kind caps, paying one Card Play per successful summon; helpers advance on each intent and prefer complementary safe flanks; summons avoid the acting Guardian destination and its attack tiles, prefer valid reservations, and relocate occupied reservations within summon range",
    "ground_pressure": "each Guardian installs data-authored beat cadence and dials; Reaver adds Fire after empty sword strikes; Cantor/Tender extend a shared network and Peal fires Lightning Storm; Rimejaw's Frostbite Staggers occupants of Ice by 6; Roc is Anchored; Craghide raises owned 2-HP Outcrops counted by Groundsplit; only hidden Wick Shades Shadowstep",
    "director_tuning": "feedback 3 plus owner area-02 storm update: Rimejaw HP 34/Pounce 6; Cantor HP 66/Choir 6 fresh linked tiles when legal space permits/Broken Rhythm 11/Wisp cap 2/Peal 4 Chain 0/Guardian Tender Staff Bolt 4 (ordinary 3); Lamplighter HP 30/Procession 6/one initial Shade/Shade cap 1/Hook 3/Guardian Shade melee 1; ordinary Shade melee 2; enemy intents have no intrinsic player-card score",
    "scaling": "ordinary local HP factors and completed-section HP/damage/support curves; no generic leader multiplier",
    "rewards": "six exclusive run-long trophies; original non-summoned helpers grant one player-card defeat play; all summoned replacements and original Wisps/Shades grant none; helpers grant zero Embers",
    "geometry": "shared outcrops block movement and attack sight; Craghide guards floor routes at marking time; held marks use only the live placement and immovable-occupant exceptions; player outcrops may block routes and normal obstacle-clearing AI applies",
    "beat_geometry": "rule beats use the live board, including foes-turn ground changes; Gust pushes live occupants in its installed direction including after a Call that turn; Upheaval guards routes at marking time and skips only impassable terrain, traps, guardian braziers and immovable units at rise; rule red shows the present; all four rule storms have Chain 0; intrinsic card scores unchanged",
    "ground_targeting": "surface-producing attacks admit legal empty floor; a preceding attack can share Fire ground with previous-target Detonate; damage still requires an occupant and no extra fuel is assumed",
    "card_score_policy": "optional encounter cohort and owned-relic synergies are excluded from intrinsic printed-card scores",
    "trophy_curves": {
        "ashen_brand": "D * (1 + .25 * (maximum overlapping crosses - 1)), round once halves up; one hit per actor",
        "resonant_clapper": "D * (1 + .25 * enemy hop), round once halves up; native heads start at zero and empty relays/conduction do not advance it",
        "winters_spur": "one base Move per straight Ice segment; corners and leaving Ice restart cost, Rubble surcharge remains",
        "galehook_talon": "up to N * F enemy-steps for N contiguous collinear enemies and printed force F; blocked/contact-interrupted groups stop together",
        "cragbound_gauntlet": "ranged Earth spells create one 3-HP outcrop at an empty chosen center; no separate Move or Stoneskin cost; occupied targets stay ordinary spell hits",
        "procession_lantern": "existing Illusion movement consumes the same independent Move as the hero; no added HP, vision, or card target",
    },
}


def encounter_assumptions(run: dict[str, Any] | None = None) -> dict[str, Any]:
    """Read the section count from a run snapshot or Chronicle/analytics record."""
    if run is None:
        sections_total = DEFAULT_SEQUENCES_PER_RUN
    elif run.get("map_sections"):
        sections_total = len(run["map_sections"])
    elif "sections_total" in run:
        sections_total = int(run["sections_total"])
    elif int(run.get("section_map_layout_revision", 0)) >= FOUR_SECTION_REVISION:
        sections_total = DEFAULT_SEQUENCES_PER_RUN
    else:
        sections_total = LEGACY_SEQUENCES_PER_RUN
    return {
        "cloudstep_loop_crd11": {
            "card": "Time2 Blink3 then draw1; Follow-up appends Card Play1 after a prior card finishes this turn",
            "coefficient_policy": "unchanged; shared Follow-up 0.55 share includes Card Play and draw/play synergies",
            "legacy_support": "if_no_adjacent_enemies remains for maneuver, relic_u5 and heuristic maneuver fixtures; no production card uses it",
        },
        "reward_balance_crd14": {
            "revision": "crd14_cards_v1",
            "stoke": "Time4 damage5 on visible Fire occupants",
            "hurricane_palm": "Time3 damage4 Push3",
            "venom_claw": "Time3 damage8, unchanged Rubble",
            "tremor": "Time4 damage4 Stagger2; unchanged Empower +2 Time for Stagger4",
            "grounding": "Time2 Stoneskin3 per Electrified tile removed, maximum9",
            "dust_devil": "Time3 Expose4, unchanged Push2 and Rubble fuel",
            "stonefist": "Time3 damage6, unchanged Stoneskin scaling and cap6",
            "thunderclap": "Time4 damage5, unchanged Push1 and Electrify self",
            "magma_vent": "Time5 damage7, unchanged Rubble fuel and Fire",
            "vortex": "Time4, unchanged Pull2 radius2",
            "cyclone_seal": "Time7 second-action damage9, unchanged Pull3 radius3 and Exhaust",
            "rite_of_the_storm": "Time5 turn-start Electrified pulse damage3",
            "rite_of_the_pyre": "Time3, unchanged Fire bonus2",
            "coefficient_policy": "unchanged; existing action fields score directly",
        },
        "equipment_balance_crd03": {
            "revision": "crd03_gear_v1",
            "rimebite_hatchet": "Rime Hack Time3 damage7; Frozen Bite Time2 damage5, On Ice: Stagger6 and rewards Card Play1 then draw1; Shatter Swing Time4 damage10 splash6",
            "grave_greatsword": "Grave Cleave Time4 damage8; Blood Price Time5 damage14, unchanged Empower; Tombsplitter Time6 damage14",
            "quarrymail": "Quarry Plating Time3 Stoneskin6; Shrug Off Block3 before conversion, unchanged draw1",
            "glacial_bulwark": "Hoarfrost Wall Time3 Block8; Cold Shoulder Time2 damage6 Push2",
            "cloudstep_sandals": "Cloudstep Loop Time2 draw1 after Blink, unchanged conditional Card Play1; Zephyr Feint Time3 Block4",
            "worldroot_greaves": "Worldroot Stride Time4 Stoneskin6 plus3 on existing Rubble; Rooted Kick Time3 damage8",
            "coefficient_policy": "unchanged; existing action fields score directly",
        },
        "magic_deck_context": {"ownership": "all owned magic enters deck; no slot cap", "starting_deck_cards": 16, "intrinsic_scores_depend_on_deck_size": False, "purge": "changes draw frequency only; analyze by deck composition and purge source/price"},
        "summon_card_plays": {"plays_per_successful_move": 1, "timing": "next hero activation", "stacking_cap": None, "excluded": ["zero arrivals", "death_spawn", "survive reinforcements", "summon_origin=guardian_replacement"], "restrictions": "Frozen forfeits plays normally", "intrinsic_card_score": False},
        "section_table_scaling": {
            "tier": "min(depth-band tier, section fight-number tier)",
            "fight_number_tiers": {"1-2": 1, "3-4": 2, "5+": 3},
            "tier_max_units": {"1": 3, "2": 5, "3": 5},
            "fight_max_units": {"1": 3, "2": 3, "3": 4, "4": 5, "5": 5, "6": 5},
            "unit_cap": "min(global max_units, tier ceiling, fight cap); later fights use the final fight cap",
            "counted": ["standard", "guided tutorial", "special", "guardian", "resolved mystery combat"],
            "excluded": ["boss"],
            "enemy_stats": "normal depth scaling unchanged; generated objective/kind, Guardian and boss dials freeze data/difficulty_tiers.json for starters and arrivals",
            "starting_cap": {"non_summoned": 5, "removed_starter_health_factor": 1.2, "order": "existing tail order; protected objective units retained; compensation before tier Health"},
            "hunted_full_room": "ceil(final starter Health × 1.2) after trim compensation, tier scaling and derived Health",
            "intrinsic_card_coefficients": "unchanged",
        },
        "depths_per_sequence": DEPTHS_PER_SEQUENCE,
        "sequences_per_run": sections_total,
        "randomized_elemental_bosses": sections_total - 1,
        "final_boss_depth": DEPTHS_PER_SEQUENCE * sections_total,
        "boss_encounter_roles": BOSS_ENCOUNTER_ROLES,
        "section_enemy_roster": SECTION_ENEMY_ROSTER,
        "dragon_feedback_rules": {
            "winters_hourglass": "first Ice card per activation banks 3 Time, cap 3; non-Ice cards spend only needed reserve to minimum Time 1; persists within combat; free Borrowed Time preserves it; excluded from intrinsic scores",
            "stormroad_coil": "one visible Electrified relay for single-target ranged attacks; normal range and LOS on both legs, visible target, direct contact preferred; at most twice printed range before intrinsic Chain; excluded from intrinsic scores",
            "summon_reaction": "newly summoned helpers cannot activate before the next already-scheduled player activation",
            "ice_lance": "two-layer Mantle precedes immediate Shatter; Whiteout replaces its previous crossed two-wide range-3 Ice trail; Talon pursues up to three steps, then Frostbite hits Ice for3; at half Health the beat follows every second source turn",
            "braziers": "Night Coil snuffs the nearest refuge; arrival relights and removes darkness damage; player-anchored sweeps are removed; Void Claw Shadowstep Blinks only hidden Veilbound Acolytes3; no automatic cleanup",
            "pressure": "director feedback1 tunes base HP, primary damage and boss-only helper counts from matched 50-run ladders; normal repeat intervals unchanged; all six open at clock12; one element rule replaces bespoke riders; one finite Cinder Droplet/Gust Shrike and two finite Burrow Grubs/Rime Spitters use the existing dragon slots; Wisps/Acolytes and existing summon intents remain; only the five elemental dragons switch at half Health",
            "earth_cycle": "Stonewake lane damage6/range4, Claw crescent damage15, Bedrock lane damage10; Upheaval source-owned Outcrops length5 health4; Faultline Bursts only the source stone for 8 in a cross, then live shot4; no paired raise or Claw/Breath pulses",
            "earth_approach": "line_between marks use the shared floor-connectivity and two whole-body-exit guard; preserve_owned_terrain spares Tharokh stone from lane damage and retains sight through it; player and foreign Outcrops remain ordinary blockers; excluded from intrinsic card scores",
            "worldheart": "at most 2 leftover Block becomes Stoneskin per turn; half-gain adjacent pulse remains capped at 4",
            "gust_step": "Move 1 then range-2 Pull 2 / damage 3, one enemy shortcut; movement-only ground selection remains available",
        },
        "guardian_encounters": GUARDIAN_ASSUMPTIONS,
        "card_targeting": "one board decision, automatic riders and one-click movement approaches; push/pull targets are legal within maximum range when they deal damage, move the target or collide; force value still assumes useful space",
        "forced_movement": "straight cardinal lines only (default longer axis, Rotate picks the other); a stopped line deals 2 collision damage per lost tile to the target and its blocker (walls take none); non-direct, Block/Stoneskin absorb; distance relics add collision damage",
        "push_surface_placement": "a Push action's surface is placed at the target's final tile after displacement, including Collision-shortened travel; a target killed before moving keeps its occupied tile; ordinary bounded surface value, no guaranteed extra contact",
        "large_enemy_targeting": "one legal visible footprint tile makes the actor's full footprint clickable; still one target and one hit",
        "enemy_tactical_ai": {
            "roles": ENEMY_TACTICAL_ROLES,
            "selection": "reject tactically dead intents, then retain seeded weighted variation among near-best legal choices",
            "fallback": "when no immediately useful option remains, retain an available authored intent at printed Time; blocked/out-of-range Briar Weaver Lash stays visible with a cancelled attack badge instead of an empty intent",
            "path_tie_break": "true total cost first; equal routes prefer strongest immediate current-activation progress",
            "score_policy": "raises realized encounter pressure without changing intrinsic printed-card coefficients",
        },
        "section_enemies_e1_en02": {
            "source": "spec/peer_benchmark/staged/enemies/wave_e1.json",
            "hoarfrost_seer": {"keyword": "marked", "hp": 12, "initiative": 12, "embers": 11, "initial_cycle": 17.0, "repeat_cycle": 12 + (3 * (6 + 4) + 2 * 4 + 4) / (3 * 2 + 2 + 1), "mark_range": 5, "mark_tiles": 3, "damage_per_tile": 5, "landing_ground": "ice"},
            "gale_herald": {"hp": 14, "initiative": 13, "embers": 11, "weighted_cycle": 13 + (3 * 6 + 2 * 4 + 5) / 6, "wind_enemy_turn_boundaries": 2, "push": 1, "hazard_scan": 3, "order": "farthest downwind first", "source_death": "immediate cancellation", "protection": "Anchored only; no source, rank or construct exemption"},
            "friendly_fire": "existing rewards; no player-card bonus for enemy kills",
            "end_enemy_turn_order": "wind pushes, then terrain lifetimes",
            "spawns": "director adds encounter groups after merge",
        },
        "en05_enemies": {
            "source": "spec/peer_benchmark/staged/enemies/wave_e2.json",
            "glacial_mirror": {"hp": 20, "base_initiative": 15, "reward_embers": 13, "weighted_cycle": 15 + (3 * 6 + 2 * 5 + 5) / 6,
                               "reflect": "once per Mirror per damaging attack from a non-adjacent origin, including echoes, area, Chain and damaging Push or Pull; adjacent hits, pure status and movement, surfaces, battlefield rules, Bursts and selector strikes land",
                               "refraction": "Four cardinal tiles toward the hero. Refraction deals 4 damage and Staggers targets on Ice by 6. A bounce returns damage and riders to the caster. Friendly fire uses ordinary death rewards.",
                               "crystal_guard": "6 Block to adjacent ally with least Block, self only without adjacent ally", "construct": True},
            "gust_shrike": {"hp": 9, "base_initiative": 9, "reward_embers": 8, "weighted_cycle": 9 + (3 * 5 + 2 * 4 + 4) / 6,
                            "flying": "ignores surface/trap contact and costs; ordinary terrain blocks its route and landing; normal Push",
                            "dive": "Move Toward4 then shared swept_path AoE4 Air Push1; held actual route, shared one-tile reach; hero/illusions take damage, shared Push away from source includes hero; allied enemies block movement without side pushes"},
            "spawns": "director adds ice_mirror and air_shrikes after merge",
            "intrinsic_card_coefficients": "unchanged; positional matchup is encounter context",
        },
        "section_enemies_e2_en04": {
            "source": "spec/peer_benchmark/staged/enemies/wave_e2.json",
            "briar_weaver": {"hp": 14, "initiative": 12, "embers": 11,
                "weighted_cycle": 12 + (3 * 6 + 2 * 5 + 5) / 6,
                "thornwall": "three perpendicular front tiles; marks occupied tiles; next source turn uses Upheaval to raise health-3 Outcrops with displacement",
                "lash": "4 Earth damage at range 3", "root_mend": "most missing HP among other living allies within 3; heal 4 capped at max; otherwise Lash",
                "counterplay": "leave the marks before the rise or destroy Outcrops"},
            "slag_mortar": {"keyword": "marked", "hp": 18, "initiative": 14, "embers": 13,
                "override_source": "data/enemies.json (enc-03)",
                "lob_weight": 4, "ranged_initial_cycle": 20,
                "ranged_repeat_cycle": 14 + (6 + 4) / 2,
                "close_cycle": 19, "lob_range": [2, 6], "tiles": "fixed centre plus four board orthogonals, clipped only off-board; ignores LOS",
                "landing": "5 centre / 3 arms fire, once per unit at highest intersected value; Fire on legal surface tiles",
                "brace": "adjacent only, Block 6", "scatter": "adjacent only, ranged 3 + Push 1",
                "counterplay": "leave cross; push enemies into it; dive mortar"},
            "selection": "seeded authored weights after illegal actions removed; landing weight zero, forced until resolved",
            "spawns": "design owner adds earth_weaver/fire_mortar after merge",
            "card_coefficients": "unchanged",
        },
        "en06_enemies": {
            "source": "spec/peer_benchmark/staged/enemies/wave_e2.json",
            "storm_capacitor": {"hp": 22, "initiative": 16, "embers": 13, "cycle": (3 * (16 + 4) + (16 + 5)) / 4,
                                "charge": "persistent 0..3; three Charge activations then Discharge; becoming Shocked removes one, and Charge still resolves during Shock",
                                "discharge": "nearest hero/enemy within Manhattan 4; every tie: hero, lowest current HP, tile y, tile x; nearest side-adjacent unstruck target; 6/5/4/3 damage; ordinary friendly-fire rewards",
                                "movement": "immobile; force and wind anchored"},
            "hollow_mimic": {"source": "spec/enemies/hollow_mimic.md (mim-01)", "hp": 14, "initiative": 12, "embers": 11, "authored_weighted_cycle": 12 + (3 * 6 + 2 * 4 + 4) / 6,
                             "echo": "3 shadow, range 4, then Retaliate 3 until own next turn; melee or adjacent hero attack once per attack; Block and Stoneskin absorb; Expose adds; distant ranged or area avoid",
                             "shade_bolt": "4 shadow, range 4", "recede": "Move away 2; no Block"},
            "spawns": "director adds the authored lightning/shadow encounter groups after merge",
            "card_coefficients": "unchanged; positional exposure and kill order are encounter context",
        },
        "en03_enemies": {
            "arc_thrall": {"hp": 10, "base_initiative": 11, "reward_embers": 9, "weighted_cycle": 15.6,
                          "arc_bolt": "Time 5, weight 3; Move 2 + ranged lightning 3, range 3; existing Electrified rider on the target tile; no pairing constraint",
                          "damage_progression": "ordinary ranged local-depth scaling followed by unchanged DepthRules modifiers",
                          "arc_jab": "Move 2 + melee 3 + Shock 1"},
            "gloam_stalker": {"hp": 11, "base_initiative": 10, "reward_embers": 10, "weighted_cycle_including_forced_ambush": 14.75,
                              "fade": "Blink <=4 behind the hero's visible facing, with a legal adjacent fallback; no status, normal targeting and body during wind-up",
                              "ambush": "forced following Fade; re-Blink if needed; melee 7; impossible strike falls back to Slash",
                              "slash": "Move 2 + melee 4"},
            "encounters": "Encounter tables are unchanged; no intrinsic card coefficient change",
        },
        "pla07_enemy_hits": {
            "intent_ids": ["skitter_strike", "pelt", "worldspine_claw", "razor_dive",
                           "grave_dive", "crushing_rush", "lash_of_thorns", "talon_rake"],
            "damage_delta": 1,
            "pressure_policy": "one landed hit on the hero, using damage and defense-bypass coefficients",
        },
        "warden_bulwark": "grants scaled Block to every other living enemy and never to the acting Warden",
        "player_flow": {
            "base_initiative": PLAYER_BASE_INITIATIVE,
            "cards_per_turn": BASE_CARDS_PER_TURN,
            "draw_per_turn": BASE_DRAW_PER_TURN,
            "independent_movement_per_turn": BASE_PLAYER_MOVEMENT,
            "movement_timing": "may be split before, between, or after printed card plays without spending a play or initiative Time",
            "movement_score_policy": "turn-shared positioning context; do not add it to every card's intrinsic reach or movement value",
            "max_hand_size": MAX_HAND_SIZE,
        },
        "combat_objectives": {
            "first_combat": "kill_all",
            "later_combat_weights_percent": COMBAT_OBJECTIVE_WEIGHTS_PERCENT,
            "layout_revision": "6+; earlier revisions retain their seeded objective mix",
            "warband": {
                "objective": "kill_leader",
                "roster": "biome captain plus first 3/4/5 ordered escorts at local tier 1/2/3 before five-starter cap; trim last tier-3 escort and grant remaining starters x1.2 Health before tier dials",
                "captain_hp_multiplier": 1.25,
                "captain_stoneskin_by_tier": [2, 3, 4],
                "captain_start_distance": [5, 7],
                "escort_entry_distance_min": 3,
                "escort_placement": "outside ordinary entry halo; reachable screen satisfies Manhattan shortest-path equality; other escorts within Manhattan range 3 of captain",
                "placement_fallback": "20 seeded rerolls, then deterministic; relax escort clustering before entry safety or clearing blockers; entry safety never relaxes",
                "command": "living captain grants followers within Manhattan range 2 +1 on every damaging action",
                "keep_distance": "one tile before normal intent when player within 2; immobile captain skips",
                "break": "surviving followers flee without death effects or individual drops",
                "score_policy": "objective-specific encounter context; intrinsic coefficients unchanged",
            },
            "ember_hoarder": {
                "objective": "kill_leader, then kill_all once it slips away",
                "roster": "Ember Hoarder plus 4 Ember Ticks at every tier, Warband captain back-line placement",
                "hoarder_hp": "3x the room's scaled Ember Tick Health; no Stoneskin",
                "hoarder_intents": "Kindle (Ember Tick, weight 1) and Scurry (move_away 2, Time 4, weight 2); no attack",
                "keep_distance": "Warband captain step: one tile before its intent when the player is within 2",
                "slips_away_after_player_turns_by_tier": [5, 4, 4],
                "escape": "silent Sealbinder dissolve: no death burst, Embers or kill credit; fight continues as Defeat All with standard rewards",
                "catch": "wins at once; brood scatter by the Warband break; the Hoarder's own death burst fires",
                "catch_reward": "shared special bonus plus hoard_embers: one standard fight's Embers (the starting roster's reward_embers)",
                "score_policy": "objective-specific encounter context; intrinsic coefficients unchanged",
            },
            "boss_objective": "kill_leader_with_authored_boss_stats",
            "survival_target_clock_by_local_depth": SURVIVAL_TARGET_CLOCK_BY_LOCAL_DEPTH,
            "survival_reinforcement_interval": SURVIVAL_REINFORCEMENT_INTERVAL,
            "reach_exit_extra_enemies_by_local_depth": REACH_EXIT_EXTRA_ENEMIES_BY_LOCAL_DEPTH,
            "reach_exit_terrain_bonus": REACH_EXIT_TERRAIN_BONUS,
            "score_policy": "keep intrinsic coefficients neutral; compare movement, control, AOE, and execute results by objective_type analytics cohort",
        },
        "qualitative_progression": {
            "score_profile": SKILL_SCORE_PROFILE,
            "cohort_field": "progression_skills",
            "ranked_cohort_field": "progression_skill_ranks",
            "trigger_cohort_event": "skill_triggered",
            "coefficient_policy": "exclude skill effects from intrinsic printed-card scores",
            "defiance": {
                "level_interval": DEFIANCE_LEVEL_INTERVAL,
                "max_charges": DEFIANCE_MAX_CHARGES,
                "restore_fraction": DEFIANCE_RESTORE_FRACTION,
                "score_policy": "exclude Defiance from intrinsic printed-card scores",
            },
        },
        "board_surfaces": {
            "rules_version": 5,
            "balance_revision": BALANCE_REVISION,
            "shared_hazards": True,
            "fire_entry_damage": 2,
            "fire_start_damage": 3,
            "ice_expose_timing": "Actual entry or eligible actor activation start",
            "ice_expose": 2,
            "ice_card_stagger": "On Ice: also Stagger 6 printed per card; dragons take half",
            "stagger_cap": "6 Time per hero or enemy between turns across sources. Printed-card scores value uncapped delay.",
            "rubble_exit_cost": 2,
            "lightning": "reusable cardinal connected-ground conduction; Chain retains printed jump reach; hero Lightning cards conduct through and consume Stormcoal Fire",
            "trap_shape": "center-only direct damage; center and cardinal ground; Air cardinal push only",
            "score_policy": "bounded expected contact and useful geometry, with setup availability and fuel opportunity cost",
        },
        "sequence_scaling": {
            "enemy_hp_multiplier_per_completed_sequence": ENEMY_HP_SCALE_PER_SEQUENCE,
            "enemy_hp_flat_per_completed_sequence": ENEMY_HP_FLAT_BONUS_PER_SEQUENCE,
            "enemy_damage_bonus_by_sequence": ENEMY_DAMAGE_BONUS_BY_SEQUENCE,
            "enemy_support_bonus_by_sequence": ENEMY_SUPPORT_BONUS_BY_SEQUENCE,
        },
    }


@dataclass(frozen=True)
class HeuristicWeights:
    damage_per_point: float = 0.45
    execute_per_point_sq: float = 0.012
    block_per_point: float = 0.25
    stoneskin_per_point: float = 0.40
    heal_per_point: float = 0.90
    draw_per_point: float = 0.85
    card_play_per_point: float = 0.75
    flurry_expected_plays: int = 2
    flurry_saved_card_value: float = 0.85
    flurry_saved_time_payment_value: float = 0.75
    flurry_retargeting_value: float = 0.25
    flurry_extra_play_penalty: float = 0.55
    surface_fire_per_tile: float = 0.84
    surface_ice_per_tile: float = 0.60
    surface_rubble_per_tile: float = 0.44
    surface_electrified_per_tile: float = 0.45
    surface_extra_tile_retention: float = 0.45
    surface_effective_tile_cap: float = 4.0
    surface_connection_value: float = 0.18
    surface_setup_availability: float = 0.50
    lightning_network_availability: float = 0.35
    lightning_extra_occupants: float = 0.55
    surface_fuel_cost_per_tile: float = 0.35
    repeated_consumption_availability: float = 0.35
    detonate_shared_hazard_cost: float = 0.45
    # One source: its own unit plus 0.35 from its four neighbors.
    # Extra useful fuel tiles add 0.30 expected targets each.
    burst_cross_targets: float = 1.35
    burst_extra_source_targets: float = 0.30
    burst_max_targets: float = 2.50
    displacement_hazard_value_per_tile: float = 0.24
    # Collision: 2 damage per lost tile to target and blocker, available on
    # roughly a third of forced-movement plays, at damage weight (~0.30/tile).
    collision_value_per_tile: float = 0.30
    kill_card_play_value: float = 0.45
    illusion_health_per_point: float = 0.48
    illusion_range_per_tile: float = 0.12
    # Player-raised outcrops: breakable cover and route denial, not guaranteed
    # prevented damage. Half the time an outcrop lands where it absorbs a hit
    # or blocks a lane; extra pattern tiles use surface-style retention.
    outcrop_health_per_point: float = 0.90
    outcrop_availability: float = 0.50
    illuminate_radius_per_tile: float = 0.55
    illuminate_duration_per_activation: float = 0.25
    illuminate_range_per_tile: float = 0.06
    vision_per_activation: float = 1.40
    light_expose: int = 2
    light_exposed_targets_per_activation: float = 0.50
    light_reference_radius: int = 2
    umbra_relevance: float = 0.75
    pure_move_per_tile: float = 0.25
    pure_blink_per_tile: float = 0.33
    attack_move_followthrough_per_tile: float = 0.08
    attack_blink_followthrough_per_tile: float = 0.12
    health_cost_per_point: float = 1.00
    burn_card_penalty: float = 0.55
    burn_card_draw_offset_per_card: float = 0.18
    aoe_base_target_multiplier: float = 1.20
    aoe_extra_tile_multiplier: float = 0.10
    aoe_rotatable_orientation_bonus: float = 0.05
    chain_extra_targets: float = 0.45
    pierce_value: float = 0.75
    expose_value_per_point: float = 0.32
    # Attack-only share of the old non-movement denial (tools/shk01/rescore.py).
    shock_value: float = 2.25
    immobilize_value: float = 1.7
    push_value_per_tile: float = 0.28
    pull_value_per_tile: float = 0.14
    directed_force_bonus_per_tile: float = 0.03
    move_pull_bonus_per_tile: float = 0.08
    attack_move_synergy: float = 0.40
    attack_defense_synergy: float = 0.25
    attack_status_synergy: float = 0.25
    draw_synergy: float = 0.25
    card_play_synergy: float = 0.20
    draw_card_play_synergy: float = 0.40
    move_push_pull_synergy: float = 0.20
    move_defense_synergy: float = 0.40
    illusion_move_synergy: float = 0.30
    illusion_before_move_synergy: float = 0.25
    baseline_card_time: float = 5.0
    # Calibrated against early enemy first/repeat cycles of roughly 11-20 initiative.
    time_delta_value: float = 0.45
    # Card keywords (spec/card_keywords.md). Stagger delays one enemy turn; it is
    # priced below Time (0.45/pt) because it moves one enemy, not every actor.
    stagger_value_per_point: float = 0.30
    state_bonus_light_availability: float = 0.40
    state_bonus_availability: float = 0.30
    state_bonus_half_hp_availability: float = 0.45
    scale_stoneskin_expected_points: float = 2.5
    scale_tiles_moved_expected_independent: float = 1.5
    follow_up_bonus_share: float = 0.55
    empower_bonus_share: float = 0.50
    empower_time_cost_per_point: float = 0.45
    empower_health_cost_per_point: float = 1.00
    empower_exhaust_cost: float = 0.55
    # Wave-3 keywords (spec/card_keywords_wave3.md). Retaliate already folds in
    # the chance that an enemy strikes you in melee before your next turn.
    retaliate_per_point: float = 0.35
    retaliate_shock_value: float = 0.90
    retaliate_push_per_tile: float = 0.20
    quicken_per_time: float = 0.40
    next_attack_damage_per_point: float = 0.40
    next_attack_pierce_value: float = 0.60
    next_attack_chain_per_hop: float = 0.45
    next_attack_tiles_moved_expected_bonus: float = 1.0
    # Rites: per-activation estimates over the remaining combat.
    rite_remaining_activations: float = 3.0
    rite_fire_hits_per_activation: float = 0.60
    rite_fire_contacts_avoided_per_activation: float = 0.50
    rite_on_surface_availability: float = 0.50
    # An Ice card that adds Stagger can trigger a Rite reward.
    rite_ice_staggers_per_activation: float = 0.50
    rite_pulse_targets_per_activation: float = 0.80
    rite_discounted_cards_per_activation: float = 2.0
    rite_discount_availability: float = 0.80
    rite_forced_moves_per_activation: float = 0.60
    rite_lit_attacks_per_activation: float = 0.50
    # Wave-4 family B (spec/card_mechanics_maneuver.md). Area forces price each
    # expected displaced enemy like a keyword Push/Pull without Rotate's
    # directed bonus; expected targets grow with radius.
    force_area_base_targets: float = 0.60
    force_area_targets_per_radius: float = 0.45
    force_area_max_targets: float = 2.50
    # A self-centered area is live when an enemy is that close: radius 1 is
    # about as available as a melee shove, radius 3 nearly always is.
    force_area_self_base_availability: float = 0.45
    force_area_self_availability_per_radius: float = 0.15
    force_area_self_max_availability: float = 0.95
    swap_per_range_tile: float = 0.25
    swap_enemy_reposition_value: float = 0.60
    skate_flag_value: float = 0.45
    rooted_flag_penalty: float = 0.50
    anchored_flag_value: float = 0.60
    fireproof_flag_value: float = 0.50
    cleanse_value_per_status: float = 0.35
    convert_expected_block: float = 4.0
    # A layer cancels one whole direct hit (~6 damage) after Block and lasts
    # until broken, so it is priced above 6 Block.
    mantle_per_layer: float = 1.60
    move_trail_tile_share: float = 0.67
    started_on_surface_availability: float = 0.25
    straight_line_mobility_factor: float = 0.75
    light_destination_factor: float = 0.60
    adjacent_destination_factor: float = 0.85
    trail_light_extra_tile_retention: float = 0.35
    no_adjacent_reward_availability: float = 0.60
    # Wave-4 surface family (spec/card_mechanics_surfaces.md).
    adjacent_enemies_expected: float = 0.90
    convert_expected_tiles: float = 2.0
    convert_targets: float = 1.20
    convert_single_tile_targets: float = 1.0
    discharge_expected_network_tiles: float = 2.0
    # Union of the crosses in a typical two-tile network.
    discharge_targets: float = 1.60
    per_tile_expected_tiles: float = 2.0
    # On-Ice rewards require a target standing on Ice when hit.
    on_result_on_ice_availability: float = 0.30
    on_result_kill_availability: float = 0.35
    selector_visible_targets: float = 2.0
    selector_on_fire_targets: float = 0.90
    selector_on_ice_targets: float = 0.80
    selector_in_light_targets: float = 1.00
    selector_on_electrified_targets: float = 0.80
    selector_prepared_bonus: float = 0.20
    selector_range_factor: float = 0.85
    ignore_los_playability_bonus: float = 0.08
    meteor_hit_rate: float = 0.55
    # Wave-4 illusion and terrain families (spec/card_mechanics_illusions_terrain.md).
    # A charged decoy pays off only when an enemy actually damages it.
    illusion_retort_trigger_chance: float = 0.55
    illusion_reflect_expected_hit: float = 3.0
    illusion_ring_expected_tiles: float = 2.5
    illusion_adjacent_placement_value: float = 0.60
    illusion_surface_ring_retention: float = 0.60
    ranged_origin_value: float = 1.60
    illusion_on_board_availability: float = 0.55
    illusion_swap_expected_tiles: float = 3.0
    transfer_block_expected_points: float = 4.0
    destroy_illusion_expected_targets: float = 1.40
    refraction_expected_extra_targets: float = 0.60
    burst_terrain_availability: float = 0.70
    burst_terrain_expected_targets: float = 1.30
    owned_outcrop_availability: float = 0.40
    burst_line_expected_targets: float = 1.50
    powder_keg_detonation_chance: float = 0.45
    powder_keg_expected_targets: float = 1.40


@dataclass
class ScoreBreakdown:
    offense: float = 0.0
    control: float = 0.0
    defense: float = 0.0
    flow: float = 0.0
    surfaces: float = 0.0
    surface_fuel_cost: float = 0.0
    mobility: float = 0.0
    radiance: float = 0.0
    synergy: float = 0.0
    health_cost: float = 0.0
    burn_card_penalty: float = 0.0
    flurry_compression_bonus: float = 0.0
    flurry_commitment_penalty: float = 0.0
    tempo: float = 0.0
    follow_up: float = 0.0
    empower: float = 0.0
    rite: float = 0.0
    total: float = 0.0


def melee_playability(total_reach: int) -> float:
    if total_reach <= 1:
        return 0.35
    if total_reach == 2:
        return 0.55
    if total_reach == 3:
        return 0.72
    if total_reach == 4:
        return 0.86
    return 0.95


def ranged_playability(base_range: int) -> float:
    # Structural legality anchors from reach_playability_probe.gd (48 rooms,
    # 1,570 unoccupied anchors in Clear): .334/.656/.827/.920/.966/.981/.989.
    # Rounded design factors, not empirical hit rates. Shared movement is not
    # granted to each card; fog and setup are evaluated separately in playtests.
    factors = (0.35, 0.65, 0.83, 0.92, 0.96, 0.98, 0.99)
    return factors[min(7, max(1, base_range)) - 1]


def playability_for_attack(action_type: str, total_reach: int, base_range: int) -> float:
    if action_type == "melee" or (action_type == "aoe" and base_range <= 0):
        return melee_playability(total_reach)
    if action_type in {"ranged", "aoe", "push", "pull"}:
        return ranged_playability(base_range)
    return 1.0


def aoe_pattern_tile_count(action: dict[str, Any]) -> int:
    pattern = action.get("pattern", [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1]])
    if not isinstance(pattern, list):
        return 1
    unique_offsets: set[tuple[int, int]] = set()
    for offset in pattern:
        if isinstance(offset, (list, tuple)) and len(offset) >= 2:
            unique_offsets.add((int(offset[0]), int(offset[1])))
        elif isinstance(offset, dict):
            unique_offsets.add((int(offset.get("x", 0)), int(offset.get("y", 0))))
    return max(1, len(unique_offsets))


def target_multiplier(action: dict[str, Any], weights: HeuristicWeights) -> float:
    multiplier = 1.0
    if int(action.get("chain", 0)) > 0:
        multiplier += weights.chain_extra_targets
    if str(action.get("type", "")) == "aoe":
        tile_count = aoe_pattern_tile_count(action)
        multiplier *= weights.aoe_base_target_multiplier + max(0, tile_count - 1) * weights.aoe_extra_tile_multiplier
        if bool(action.get("rotate", True)) and tile_count > 1:
            multiplier += weights.aoe_rotatable_orientation_bonus
    return multiplier


def immediate_damage_value(damage: int, playability: float, targets: float, weights: HeuristicWeights) -> float:
    base_value = (damage * weights.damage_per_point + damage * damage * weights.execute_per_point_sq) * playability * targets
    kill_proxy = max(0.0, min(0.85, (damage - 5) / 14.0)) * playability * min(1.45, targets)
    return base_value + kill_proxy * weights.kill_card_play_value


def enemy_hit_pressure(action: dict[str, Any], weights: HeuristicWeights) -> float:
    """Score one aimed enemy hit before scaling, without player-card rewards."""
    damage = int(action.get("damage", 0)) * weights.damage_per_point
    return damage + (weights.pierce_value if action.get("pierce") else 0.0)


def surface_kind(value: Any) -> str:
    return {"earth": "rubble", "lightning": "electrified"}.get(str(value), str(value))


def surface_footprint(action: dict[str, Any]) -> set[tuple[int, int]]:
    if bool(action.get("surface_path", False)):
        return {(i, 0) for i in range(max(1, int(action.get("range", 0)) + 1))}
    pattern = action.get("surface_pattern", action.get("pattern", [[0, 0]]))
    return {(int(v[0]), int(v[1])) for v in pattern if isinstance(v, (list, tuple)) and len(v) >= 2} or {(0, 0)}


def surface_value(action: dict[str, Any], weights: HeuristicWeights) -> float:
    kind = surface_kind(action.get("surface", ""))
    coefficient = getattr(weights, f"surface_{kind}_per_tile", 0.0)
    footprint = surface_footprint(action)
    effective_tiles = min(weights.surface_effective_tile_cap, 1 + max(0, len(footprint) - 1) * weights.surface_extra_tile_retention)
    # Cardinal edges are useful wiring. Diagonals and spaced dots are not a
    # connected network, and extra branches have sharply bounded value.
    edges = sum((x + dx, y + dy) in footprint for x, y in footprint for dx, dy in [(1, 0), (0, 1)])
    connections = min(3, edges) * weights.surface_connection_value if kind == "electrified" else 0.0
    return coefficient * effective_tiles + connections


def surface_availability(condition: dict[str, Any], prepared: set[str], weights: HeuristicWeights) -> float:
    if not condition:
        return 1.0
    kind = surface_kind(condition.get("surface", ""))
    if condition.get("subject") in {"consumed", "conducted"}:
        return 1.0  # Its enclosing consumption action already pays availability.
    base = weights.surface_setup_availability
    if not bool(condition.get("present", True)):
        return 1.0 - base
    if kind in prepared:
        return 0.80  # Earlier painting is available, but target/footprint must overlap.
    return base


def state_bonus_availability(state: str, weights: HeuristicWeights) -> float:
    return {
        "light": weights.state_bonus_light_availability,
        "exposed": weights.state_bonus_availability,
        "immobilized": weights.state_bonus_availability,
        "staggered": weights.state_bonus_availability,
        "shocked": weights.state_bonus_availability,
        "half_hp": weights.state_bonus_half_hp_availability,
    }.get(state, 0.0)


def expected_scale_bonus(scale_bonus: dict[str, Any], card_move_tiles: float, weights: HeuristicWeights) -> float:
    per = str(scale_bonus.get("per", ""))
    if per == "stoneskin":
        expected = weights.scale_stoneskin_expected_points
    elif per == "tiles_moved":
        expected = weights.scale_tiles_moved_expected_independent + card_move_tiles
    else:
        expected = 0.0
    expected *= int(scale_bonus.get("damage", 1))
    if "max" in scale_bonus:
        expected = min(float(int(scale_bonus.get("max", 0))), expected)
    return max(0.0, expected)


def apply_keyword_mods(actions: list[dict[str, Any]], spec: dict[str, Any]) -> list[dict[str, Any]]:
    """Mirror scripts/card_keyword_rules.gd: add increments, set overrides, append extras."""
    result = [dict(action) for action in actions]
    for mod in spec.get("mods", []) or []:
        index = int(mod.get("action", -1))
        if not 0 <= index < len(actions):
            continue
        action = result[index]
        for field, amount in (mod.get("add", {}) or {}).items():
            action[field] = int(action.get(field, 0)) + int(amount)
        for field, value in (mod.get("set", {}) or {}).items():
            action[field] = value
    result.extend(dict(action) for action in spec.get("append", []) or [])
    return result


def keyword_bonus_value(card_id: str, card: dict[str, Any], spec: dict[str, Any], weights: HeuristicWeights) -> float:
    base = {key: value for key, value in card.items() if key not in {"follow_up", "empower"}}
    boosted = dict(base)
    boosted["actions"] = apply_keyword_mods(list(base.get("actions", [])), spec)
    return score_card(card_id + ":keyword_bonus", boosted, weights).total - score_card(card_id + ":keyword_base", base, weights).total


def empower_cost_value(cost: dict[str, Any], weights: HeuristicWeights) -> float:
    value = int(cost.get("time", 0)) * weights.empower_time_cost_per_point
    value += int(cost.get("health", 0)) * weights.empower_health_cost_per_point
    if bool(cost.get("exhaust", False)):
        value += weights.empower_exhaust_cost
    return value


def illusion_extra_value(action: dict[str, Any], weights: HeuristicWeights) -> dict[str, float]:
    """Wave-4 illusion options beyond the base health/range decoy value."""
    out = {"offense": 0.0, "control": 0.0, "defense": 0.0, "surfaces": 0.0}
    health = int(action.get("health", action.get("amount", 0)))
    place = str(action.get("place", ""))
    if place == "ring_around_self":
        out["defense"] += health * weights.illusion_health_per_point * (weights.illusion_ring_expected_tiles - 1.0)
    elif place == "adjacent_to_enemy":
        out["control"] += weights.illusion_adjacent_placement_value
        out["control"] += int(action.get("expose_adjacent", 0)) * weights.expose_value_per_point
    ring = surface_kind(action.get("surface_ring", ""))
    if ring:
        ring_action = {"surface": ring, "surface_pattern": [[0, -1], [1, 0], [0, 1], [-1, 0]]}
        out["surfaces"] += surface_value(ring_action, weights) * weights.illusion_surface_ring_retention
    retort = action.get("on_damaged", {}) or {}
    if retort:
        out["offense"] += immediate_damage_value(int(retort.get("damage", 0)), weights.illusion_retort_trigger_chance, 1.0, weights)
        out["control"] += int(retort.get("shock", 0)) * weights.shock_value * weights.illusion_retort_trigger_chance
    if bool(action.get("reflect", False)):
        reflected = min(float(health), weights.illusion_reflect_expected_hit)
        out["offense"] += reflected * weights.damage_per_point * weights.illusion_retort_trigger_chance
    if bool(action.get("ranged_origin", False)):
        out["control"] += weights.ranged_origin_value
    return out


def retaliate_value(action: dict[str, Any], weights: HeuristicWeights) -> tuple[float, float]:
    """(offense, control) for one Retaliate or Rite thorns payload."""
    offense = int(action.get("amount", action.get("damage", 0))) * weights.retaliate_per_point
    control = (weights.retaliate_shock_value if int(action.get("shock", 0)) > 0 else 0.0)
    control += int(action.get("push", 0)) * weights.retaliate_push_per_tile
    return offense, control


def next_attack_value(action: dict[str, Any], move_tiles: float, weights: HeuristicWeights) -> float:
    damage = float(int(action.get("damage", 0)))
    per_tile = action.get("per_tile_moved", {})
    if isinstance(per_tile, dict) and per_tile:
        expected_tiles = move_tiles + weights.next_attack_tiles_moved_expected_bonus
        damage += min(float(int(per_tile.get("max", 0))), expected_tiles * int(per_tile.get("damage", 1)))
    value = damage * weights.next_attack_damage_per_point
    if bool(action.get("pierce", False)):
        value += weights.next_attack_pierce_value
    value += int(action.get("chain", 0)) * weights.next_attack_chain_per_hop
    return value


def light_value(radius: int, weights: HeuristicWeights, placement_range: int = 0) -> float:
    turns = weights.rite_remaining_activations
    sight = radius * weights.illuminate_radius_per_tile + turns * weights.illuminate_duration_per_activation
    sight += placement_range * weights.illuminate_range_per_tile
    targets = weights.light_exposed_targets_per_activation * min(1.0, radius / weights.light_reference_radius)
    exposure = turns * targets * weights.light_expose * weights.expose_value_per_point
    return sight * weights.umbra_relevance + exposure


def vision_value(duration: int, weights: HeuristicWeights) -> float:
    turns = weights.rite_remaining_activations if duration < 0 else max(0, duration)
    return turns * weights.vision_per_activation * weights.umbra_relevance


def rite_effect_value(effect: dict[str, Any], weights: HeuristicWeights) -> float:
    """Expected value of one Rite effect over the assumed remaining activations."""
    turns = weights.rite_remaining_activations
    kind = str(effect.get("type", ""))
    if kind == "surface_damage_bonus":
        return int(effect.get("amount", 0)) * weights.damage_per_point * weights.rite_fire_hits_per_activation * turns
    if kind == "surface_immunity":
        return 3 * weights.stoneskin_per_point * weights.rite_fire_contacts_avoided_per_activation * turns
    if kind in {"turn_start_on_surface", "turn_start_reward", "status_applied_reward"}:
        reward = 0.0
        for item in effect.get("rewards", []):
            amount = int(item.get("amount", 0))
            reward += amount * {"stoneskin": weights.stoneskin_per_point, "block": weights.block_per_point, "draw": weights.draw_per_point, "heal": weights.heal_per_point, "card_play": weights.card_play_per_point}.get(str(item.get("type", "")), 0.0)
        availability = {"turn_start_on_surface": weights.rite_on_surface_availability, "status_applied_reward": weights.rite_ice_staggers_per_activation}.get(kind, 1.0)
        return reward * availability * turns
    if kind in {"turn_start_surface_pulse", "turn_start_outcrop_pulse"}:
        return int(effect.get("damage", 0)) * weights.damage_per_point * weights.rite_pulse_targets_per_activation * turns
    if kind == "card_time_discount":
        return int(effect.get("amount", 0)) * weights.time_delta_value * weights.rite_discounted_cards_per_activation * turns * weights.rite_discount_availability
    if kind == "independent_movement_bonus":
        return int(effect.get("amount", 0)) * weights.pure_move_per_tile * turns
    if kind == "forced_movement_bonus":
        return int(effect.get("amount", 0)) * weights.push_value_per_tile * weights.rite_forced_moves_per_activation * turns
    if kind == "player_light_aura":
        return light_value(int(effect.get("radius", 0)), weights)
    if kind == "target_state_action_mod":
        added = effect.get("add", {})
        damage = int(added.get("damage", 0)) if isinstance(added, dict) else int(effect.get("amount", 0))
        return damage * weights.damage_per_point * weights.rite_lit_attacks_per_activation * turns
    if kind == "thorns":
        offense, control = retaliate_value(effect, weights)
        return (offense + control) * turns
    return 0.0


def force_area_targets(action: dict[str, Any], weights: HeuristicWeights) -> float:
    radius = max(0, int(action.get("radius", 1)))
    return min(weights.force_area_max_targets, weights.force_area_base_targets + weights.force_area_targets_per_radius * radius)


def force_area_value(action: dict[str, Any], weights: HeuristicWeights) -> tuple[float, float]:
    """(control, fuel cost) of a `force_area` action."""
    on_target = str(action.get("center", "self")) == "target"
    radius = max(0, int(action.get("radius", 1)))
    self_availability = min(weights.force_area_self_max_availability, weights.force_area_self_base_availability + weights.force_area_self_availability_per_radius * radius)
    playability = ranged_playability(int(action.get("range", 0))) if on_target else self_availability
    targets = force_area_targets(action, weights)
    control = 0.0
    push = int(action.get("push", 0))
    pull = int(action.get("pull", 0))
    shared = weights.displacement_hazard_value_per_tile + weights.collision_value_per_tile
    if push > 0:
        control += push * (weights.push_value_per_tile + shared) * targets * playability
    elif pull > 0:
        control += pull * (weights.pull_value_per_tile + shared) * targets * playability
    control += int(action.get("expose", 0)) * weights.expose_value_per_point * targets * playability
    fuel = 0.0
    consume = surface_kind(action.get("consume_center", ""))
    if consume:
        availability = weights.surface_setup_availability
        control *= availability
        fuel = weights.surface_fuel_cost_per_tile * availability
    return control, fuel


def self_flag_value(flag: str, weights: HeuristicWeights) -> tuple[str, float]:
    """(breakdown field, value) of a `self_flag` action."""
    return {
        "ice_skate": ("mobility", weights.skate_flag_value),
        "no_move": ("mobility", -weights.rooted_flag_penalty),
        "anchored": ("defense", weights.anchored_flag_value),
        "fire_immune_turn": ("defense", weights.fireproof_flag_value),
    }.get(flag, ("defense", 0.0))


def trail_surface_value(surface: str, tiles: float, weights: HeuristicWeights) -> float:
    per_tile = {
        "fire": weights.surface_fire_per_tile,
        "ice": weights.surface_ice_per_tile,
        "rubble": weights.surface_rubble_per_tile,
        "electrified": weights.surface_electrified_per_tile,
    }.get(surface, 0.0)
    if tiles <= 0 or per_tile <= 0:
        return 0.0
    effective = 1 + max(0.0, min(weights.surface_effective_tile_cap, tiles) - 1) * weights.surface_extra_tile_retention
    return per_tile * effective * weights.surface_setup_availability


WAVE4_OWN_SURFACE_TYPES = {"surface_adjacent_enemies", "convert_surface", "meteor_marks"}


def reward_actions_value(card_id: str, rewards: list[dict[str, Any]], weights: HeuristicWeights) -> float:
    """Board-independent value of a reward list (no Time, synergy or flurry terms)."""
    reward = score_card(card_id + ":reward", {"actions": rewards, "time": weights.baseline_card_time}, weights)
    return reward.offense + reward.control + reward.defense + reward.flow + reward.surfaces + reward.mobility + reward.radiance


def selector_expected_targets(action: dict[str, Any], prepared: set[str], weights: HeuristicWeights) -> float:
    selector = str(action.get("selector", ""))
    targets = getattr(weights, f"selector_{selector}_targets", 0.0)
    painted = {"on_fire": "fire", "on_electrified": "electrified", "on_ice": "ice"}.get(selector, "")
    if painted and painted in prepared:
        targets += weights.selector_prepared_bonus
    if int(action.get("range", 0)) > 0:
        targets *= weights.selector_range_factor
    return targets


def score_card(card_id: str, card: dict[str, Any], weights: HeuristicWeights) -> ScoreBreakdown:
    breakdown = ScoreBreakdown()
    actions = card.get("actions", [])
    card_element = str(card.get("element", "none"))
    prepared: set[str] = set()
    previous_attack_playability = 0.60
    # pla-04: a Burst at a melee target's tile always covers your own tile.
    previous_attack_adjacent = False
    # Extra Flurry copies can find different fuel, but cannot reuse consumed
    # ground. Track only payoffs lacking an earlier explicit painter.
    fuel_limited: dict[str, float] = {}

    def add_fuel_limited(field: str, value: float, surface: str) -> None:
        if surface not in prepared:
            fuel_limited[field] = fuel_limited.get(field, 0.0) + value

    pre_attack_reach = 0
    move_tiles = 0.0
    blink_tiles = 0.0
    draw_amount = 0
    has_attack = False
    has_move = False
    has_defense = False
    has_draw = False
    has_card_play = False
    has_illusion = False
    illusion_before_move = False
    has_status = False
    has_push_pull = False

    for action in actions:
        action_type = str(action.get("type", ""))
        action_scale = surface_availability(action.get("requires_surface", {}), prepared, weights)
        consume = action.get("consume", {}) if isinstance(action.get("consume", {}), dict) else {}
        if consume and bool(consume.get("required", False)):
            # Legal only against an enemy already standing on the surface.
            action_scale *= surface_availability({"surface": consume.get("surface", "")}, prepared, weights)
        action_element = str(action.get("element", action.get("_card_element", card_element)))
        surface = surface_kind(action.get("surface", ""))
        if surface and action_type != "consume_surface" and action_type not in WAVE4_OWN_SURFACE_TYPES:
            placement = ranged_playability(int(action.get("range", 0))) if int(action.get("range", 0)) > 0 else 0.60
            breakdown.surfaces += surface_value(action, weights) * action_scale * placement

        if action_type == "surface":
            prepared.add(surface)
            continue
        if action_type == "consume_surface":
            availability = surface_availability({"surface": surface}, prepared, weights)
            rewards = []
            baseline_rewards = []
            expected_tiles = max(1, int(action.get("min_consumed", 1)))
            for raw_reward in action.get("rewards", []):
                reward_action = dict(raw_reward)
                if bool(reward_action.get("per_tile", False)):
                    base = int(reward_action.get("base_amount", 0))
                    expected = base + int(reward_action.get("amount", 0)) * weights.per_tile_expected_tiles
                    if "max" in reward_action:
                        cap = int(reward_action["max"])
                        base = min(base, cap)
                        expected = min(cap, expected)
                    if base and int(action.get("min_consumed", 1)) == 0:
                        baseline_rewards.append(dict(reward_action, amount=base))
                        expected -= base
                    reward_action["amount"] = expected
                    expected_tiles = max(expected_tiles, weights.per_tile_expected_tiles)
                rewards.append(reward_action)
            reward_card = {"actions": rewards, "element": card_element, "time": weights.baseline_card_time}
            reward = score_card(card_id + ":surface_reward", reward_card, weights)
            baseline = score_card(card_id + ":surface_baseline", dict(reward_card, actions=baseline_rewards), weights) if baseline_rewards else ScoreBreakdown()
            for field in ("offense", "control", "defense", "flow", "surfaces", "mobility", "radiance", "synergy"):
                value = getattr(reward, field) * availability
                setattr(breakdown, field, getattr(breakdown, field) + getattr(baseline, field) + value)
                add_fuel_limited(field, value, surface)
            cost = expected_tiles * weights.surface_fuel_cost_per_tile * availability
            breakdown.surface_fuel_cost += cost
            add_fuel_limited("surface_fuel_cost", cost, surface)
            prepared.discard(surface)
            continue
        if action_type == "detonate":
            # Burst: destroy the fuel, then hit every unit in its cross (you
            # included unless spare_player). A follow-up inherits its attack's
            # reach; a Burst at a melee target or around you always hits you.
            fuel_kind = surface_kind(action.get("detonate_surface", "fire"))
            availability = surface_availability({"surface": fuel_kind}, prepared, weights)
            follow_up = action.get("target") == "previous_target"
            if str(action.get("sources", "")) == "hits":
                fuel = 1.25
            else:
                fuel = min(2.5, 1 + (len(surface_footprint(action)) - 1) * 0.25)
            targets = min(weights.burst_max_targets, weights.burst_cross_targets + (fuel - 1) * weights.burst_extra_source_targets)
            playability = ranged_playability(int(action.get("range", 0))) if int(action.get("range", 0)) > 0 else 0.60
            if follow_up:
                playability = previous_attack_playability
            elif int(action.get("range", 0)) > 0:
                previous_attack_playability = playability
            damage = int(action.get("damage", 6))
            payoff = immediate_damage_value(damage, playability, targets, weights) * availability
            around_you = int(action.get("range", 0)) <= 0 and not follow_up and all(
                abs(int(offset[0])) <= 1 and abs(int(offset[1])) <= 1 for offset in action.get("pattern", [[0, 0]]))
            always_self = not bool(action.get("spare_player", False)) and ((follow_up and previous_attack_adjacent) or around_you)
            if bool(action.get("spare_player", False)):
                hazard = 0.0
            elif always_self:
                # The Burst lands on you: its damage as a Health cost.
                hazard = damage * weights.health_cost_per_point * playability
            else:
                hazard = weights.detonate_shared_hazard_cost
            cost = (fuel * weights.surface_fuel_cost_per_tile + hazard) * availability
            breakdown.offense += payoff
            breakdown.surface_fuel_cost += cost
            add_fuel_limited("offense", payoff, fuel_kind)
            add_fuel_limited("surface_fuel_cost", cost, fuel_kind)
            prepared.discard(fuel_kind)
            leave = surface_kind(action.get("leave_surface", ""))
            if leave:
                # The destroyed tile, or every tile the Burst hits ("tiles_hit").
                pattern = [[x, y] for y in (-1, 0, 1) for x in (-1, 0, 1)] if action.get("leave_surface_on") == "tiles_hit" else [[0, 0]]
                breakdown.surfaces += surface_value({"surface": leave, "pattern": pattern}, weights) * availability
                prepared.add(leave)
            has_attack = True
            continue

        if action_type == "surface_adjacent_enemies":
            expected = weights.adjacent_enemies_expected + (1.0 if bool(action.get("include_self", False)) else 0.0)
            coefficient = getattr(weights, f"surface_{surface}_per_tile", 0.0)
            effective = expected if expected <= 1.0 else 1.0 + (expected - 1.0) * weights.surface_extra_tile_retention
            breakdown.surfaces += coefficient * min(weights.surface_effective_tile_cap, effective) * action_scale
            if surface:
                prepared.add(surface)
            continue

        if action_type == "convert_surface":
            source_kind = surface_kind(action.get("surface", "ice"))
            result_kind = surface_kind(action.get("to", "electrified"))
            availability = surface_availability({"surface": source_kind}, prepared, weights) * action_scale
            playability = ranged_playability(int(action.get("range", 0)))
            damage = int(action.get("damage", 0))
            targets = weights.convert_targets * availability
            offense = immediate_damage_value(damage, playability, weights.convert_targets, weights) * availability
            surfaces = surface_value({"surface": result_kind, "pattern": [[0, 0], [1, 0]]}, weights) * availability
            if action.get("source_optional", False):
                targets += weights.convert_single_tile_targets * (action_scale - availability)
                offense += immediate_damage_value(damage, playability, weights.convert_single_tile_targets, weights) * (action_scale - availability)
                surfaces += surface_value({"surface": result_kind}, weights) * (action_scale - availability)
            breakdown.offense += offense
            breakdown.control += int(action.get("shock", 0)) * weights.shock_value * playability * targets
            breakdown.surfaces += surfaces
            breakdown.surface_fuel_cost += weights.convert_expected_tiles * weights.surface_fuel_cost_per_tile * availability
            prepared.discard(source_kind)
            prepared.add(result_kind)
            has_status = has_status or int(action.get("shock", 0)) > 0
            continue

        if action_type == "discharge":
            availability = surface_availability({"surface": "electrified"}, prepared, weights) * action_scale
            playability = ranged_playability(int(action.get("range", 0)))
            payoff = immediate_damage_value(int(action.get("damage", 0)), playability, weights.discharge_targets, weights) * availability
            # pla-04: the network Bursts, so you may stand in it too.
            cost = (weights.discharge_expected_network_tiles * weights.surface_fuel_cost_per_tile + weights.detonate_shared_hazard_cost) * availability
            breakdown.offense += payoff
            breakdown.surface_fuel_cost += cost
            add_fuel_limited("offense", payoff, "electrified")
            add_fuel_limited("surface_fuel_cost", cost, "electrified")
            prepared.discard("electrified")
            continue

        if action_type == "all_enemies":
            targets = selector_expected_targets(action, prepared, weights)
            damage = int(action.get("damage", 0))
            breakdown.offense += immediate_damage_value(damage, 1.0, targets, weights) * action_scale
            bonus = action.get("surface_bonus", {})
            if bonus.get("subject") == "target" and bonus.get("damage", 0):
                surface_selector = {"fire": "on_fire", "electrified": "on_electrified"}.get(surface_kind(bonus.get("surface")))
                on_surface = targets * surface_availability(dict(bonus, present=True), prepared, weights)
                if surface_selector:
                    on_surface = min(targets, selector_expected_targets(dict(action, selector=surface_selector), prepared, weights))
                bonus_targets = on_surface if bonus.get("present", True) else targets - on_surface
                total = immediate_damage_value(damage + int(bonus["damage"]), 1.0, bonus_targets, weights)
                base = immediate_damage_value(damage, 1.0, bonus_targets, weights)
                breakdown.offense += (total - base) * action_scale
            breakdown.control += int(action.get("expose", 0)) * weights.expose_value_per_point * targets * action_scale
            # pla-06: White Silence prints its own Stagger for each enemy on Ice.
            breakdown.control += int(action.get("stagger", 0)) * weights.stagger_value_per_point * targets * action_scale
            has_status = has_status or int(action.get("expose", 0)) > 0 or int(action.get("stagger", 0)) > 0
            continue

        if action_type == "meteor_marks":
            playability = ranged_playability(int(action.get("range", 0))) * weights.meteor_hit_rate
            targets = target_multiplier(dict(action, type="aoe"), weights)
            breakdown.offense += immediate_damage_value(int(action.get("damage", 0)), playability, targets, weights) * action_scale
            if surface:
                breakdown.surfaces += surface_value(action, weights) * action_scale
                prepared.add(surface)
            continue

        illuminate_radius = max(0, int(action.get("illuminate_radius", 0)))
        if illuminate_radius > 0:
            breakdown.radiance += light_value(illuminate_radius, weights) * action_scale

        if action_type == "move":
            if has_illusion:
                illusion_before_move = True
            move_range = int(action.get("range", 0))
            # Joust now uses an ordinary Move; the line discount remains for
            # the maneuver and Glassway/Vault regression fixtures.
            line_factor = weights.straight_line_mobility_factor if bool(action.get("straight_line", False)) else 1.0
            move_tiles += move_range * action_scale * line_factor
            pre_attack_reach += int(round(move_range * action_scale * line_factor))
            has_move = True
            expected_tiles = move_range * weights.move_trail_tile_share
            trail = surface_kind(action.get("trail_surface", ""))
            if trail:
                breakdown.surfaces += trail_surface_value(trail, expected_tiles, weights) * action_scale
                prepared.add(trail)
            origin = surface_kind(action.get("origin_surface", ""))
            if origin:
                breakdown.surfaces += trail_surface_value(origin, 1, weights) * action_scale
                prepared.add(origin)
            if int(action.get("block_per_tile", 0)) > 0:
                breakdown.defense += int(action.get("block_per_tile", 0)) * expected_tiles * weights.block_per_point * action_scale
                has_defense = True
            started = action.get("if_started_on_surface")
            if isinstance(started, dict):
                reward = score_card(card_id + ":started_on", {"actions": started.get("rewards", []), "element": card_element, "time": weights.baseline_card_time}, weights)
                for field in ("offense", "control", "defense", "flow", "mobility"):
                    setattr(breakdown, field, getattr(breakdown, field) + getattr(reward, field) * weights.started_on_surface_availability)
            trail_light = action.get("trail_light")
            if isinstance(trail_light, dict):
                radius = max(1, int(trail_light.get("radius", 1)))
                retained_tiles = 1 + max(0.0, expected_tiles - 1) * weights.trail_light_extra_tile_retention
                breakdown.radiance += light_value(radius, weights) * retained_tiles * action_scale
            if surface:
                prepared.add(surface)
            continue

        if action_type == "blink":
            if has_illusion:
                illusion_before_move = True
            blink_factor = 1.0
            if bool(action.get("destination_requires_light", False)):
                blink_factor *= weights.light_destination_factor
            if action.get("destination_adjacent_to"):
                blink_factor *= weights.adjacent_destination_factor
            blink_range = int(action.get("range", 0))
            lit_extension = max(0, int(action.get("range_in_light", 0)) - blink_range)
            effective_range = blink_range + lit_extension * weights.light_destination_factor
            blink_tiles += effective_range * action_scale * blink_factor
            pre_attack_reach += int(round((effective_range + 1) * action_scale))
            has_move = True
            if int(action.get("illusion_at_origin", 0)) > 0:
                breakdown.defense += int(action.get("illusion_at_origin", 0)) * weights.illusion_health_per_point * action_scale
                has_illusion = True
                has_defense = True
            lonely = action.get("if_no_adjacent_enemies")
            if isinstance(lonely, list) and lonely:
                reward = score_card(card_id + ":no_adjacent", {"actions": lonely, "element": card_element, "time": weights.baseline_card_time}, weights)
                breakdown.flow += reward.flow * weights.no_adjacent_reward_availability
                breakdown.defense += reward.defense * weights.no_adjacent_reward_availability
            if surface:
                prepared.add(surface)
            continue

        if action_type == "force_area":
            control, fuel = force_area_value(action, weights)
            if action.get("target") == "previous_target":
                # Dust Devil: centred on the tile its Burst chose.
                control *= previous_attack_playability
            breakdown.control += control * action_scale
            breakdown.surface_fuel_cost += fuel * action_scale
            if int(action.get("expose", 0)) > 0:
                has_status = True
            has_push_pull = True
            consumed = surface_kind(action.get("consume_center", ""))
            if consumed:
                prepared.discard(consumed)
            continue

        if action_type == "swap":
            reach = int(action.get("range", 1))
            breakdown.mobility += reach * weights.swap_per_range_tile * action_scale
            breakdown.control += weights.swap_enemy_reposition_value * ranged_playability(reach) * action_scale
            has_move = True
            continue

        if action_type == "self_flag":
            field, value = self_flag_value(str(action.get("flag", "")), weights)
            setattr(breakdown, field, getattr(breakdown, field) + value * action_scale)
            if field == "defense" and value > 0:
                has_defense = True
            continue

        if action_type == "cleanse":
            breakdown.defense += len(action.get("statuses", []) or []) * weights.cleanse_value_per_status * action_scale
            continue

        if action_type == "convert_block_to_stoneskin":
            breakdown.defense += weights.convert_expected_block * (weights.stoneskin_per_point - weights.block_per_point) * action_scale
            has_defense = True
            continue

        if action_type == "mantle":
            breakdown.defense += int(action.get("amount", 0)) * weights.mantle_per_layer * action_scale
            has_defense = True
            continue

        if action_type == "stagger":
            # A targeted Stagger uses the printed range.
            playability = ranged_playability(int(action.get("range", 1)))
            breakdown.control += int(action.get("stagger", 0)) * weights.stagger_value_per_point * playability * action_scale
            has_status = True
            continue

        if action_type in {"melee", "ranged", "aoe", "push", "pull"}:
            has_attack = True
            base_range = int(action.get("range", 1))
            effective_reach = pre_attack_reach + (1 if action_type == "aoe" and base_range <= 0 else base_range)
            playability = playability_for_attack(action_type, effective_reach, base_range)
            if bool(action.get("ignore_los", False)):
                playability = min(1.0, playability + weights.ignore_los_playability_bonus)
            previous_attack_playability = playability
            previous_attack_adjacent = action_type == "melee" and base_range <= 1
            targets = target_multiplier(action, weights)
            damage = int(action.get("damage", 0))

            base_damage_value = immediate_damage_value(damage, playability, targets, weights)
            breakdown.offense += base_damage_value * action_scale

            if bool(action.get("pierce", False)) and damage > 0:
                breakdown.offense += weights.pierce_value * playability * targets * action_scale

            expose = int(action.get("expose", 0))
            if expose > 0:
                breakdown.control += expose * weights.expose_value_per_point * playability * targets * action_scale
                has_status = True


            shock = int(action.get("shock", 0))
            if shock > 0:
                breakdown.control += weights.shock_value * shock * playability * targets * action_scale
                has_status = True

            if bool(action.get("immobilize", False)):
                breakdown.control += weights.immobilize_value * playability * targets * action_scale
                has_status = True

            stagger = int(action.get("stagger", 0))
            if stagger > 0:
                breakdown.control += stagger * weights.stagger_value_per_point * playability * targets * action_scale
                has_status = True

            for state_bonus in action.get("state_bonus", []) or []:
                availability = state_bonus_availability(str(state_bonus.get("state", "")), weights) * action_scale
                bonus_damage = int(state_bonus.get("damage", 0))
                if bonus_damage:
                    breakdown.offense += max(0.0, immediate_damage_value(damage + bonus_damage, playability, targets, weights) - base_damage_value) * availability
                breakdown.control += int(state_bonus.get("stagger", 0)) * weights.stagger_value_per_point * playability * targets * availability

            if consume:
                consume_kind = surface_kind(consume.get("surface", ""))
                required = bool(consume.get("required", False))
                availability = 1.0 if required else surface_availability({"surface": consume_kind}, prepared, weights)
                bonus_damage = int(consume.get("bonus_damage", 0))
                if bonus_damage:
                    breakdown.offense += max(0.0, immediate_damage_value(damage + bonus_damage, playability, targets, weights) - base_damage_value) * availability * action_scale
                breakdown.surface_fuel_cost += weights.surface_fuel_cost_per_tile * availability * action_scale
                prepared.discard(consume_kind)

            on_result = action.get("on_result", {}) or {}
            if on_result:
                availability = weights.on_result_on_ice_availability if str(on_result.get("when", "")) == "on_ice" else weights.on_result_kill_availability
                breakdown.flow += reward_actions_value(card_id, list(on_result.get("rewards", [])), weights) * availability * playability * action_scale


            scale_bonus = action.get("scale_bonus", {}) or {}
            if scale_bonus:
                expected = expected_scale_bonus(scale_bonus, move_tiles + blink_tiles, weights)
                breakdown.offense += max(0.0, immediate_damage_value(damage + expected, playability, targets, weights) - base_damage_value) * action_scale

            push = int(action.get("push", 0))
            if action_type == "push":
                push += int(action.get("amount", 0))
            if push > 0:
                breakdown.control += push * (weights.push_value_per_tile + weights.directed_force_bonus_per_tile + weights.displacement_hazard_value_per_tile + weights.collision_value_per_tile) * playability * targets * action_scale
                has_push_pull = True
            forced_tiles = max(push, int(action.get("pull", 0)) + (int(action.get("amount", 0)) if action_type == "pull" else 0))
            trail = surface_kind(action.get("trail_surface", ""))
            if trail and forced_tiles > 0:
                breakdown.surfaces += trail_surface_value(trail, forced_tiles, weights) * playability * action_scale

            pull = int(action.get("pull", 0))
            if action_type == "pull":
                pull += int(action.get("amount", 0))
            if pull > 0:
                pull_value = weights.pull_value_per_tile + weights.directed_force_bonus_per_tile + weights.displacement_hazard_value_per_tile + weights.collision_value_per_tile
                if has_move:
                    pull_value += weights.move_pull_bonus_per_tile
                breakdown.control += pull * pull_value * playability * targets * action_scale
                has_push_pull = True

            if bool(action.get("also_hits_near_illusions", False)) and damage > 0:
                breakdown.offense += immediate_damage_value(damage, playability, weights.refraction_expected_extra_targets, weights) * action_scale
            if action_element == "lightning" and damage > 0:
                extra = weights.lightning_extra_occupants * weights.lightning_network_availability
                if int(action.get("chain", 0)) > 0:
                    extra *= 0.5  # One union of targets, not an extra Chain per discharge hit.
                conduction_value = immediate_damage_value(damage, playability, extra, weights) * action_scale
                breakdown.offense += conduction_value
            bonus = action.get("surface_bonus", {})
            if bonus:
                availability = surface_availability(bonus, prepared, weights) * action_scale
                if bonus.get("subject") == "conducted":
                    availability *= weights.lightning_network_availability + (0.20 if "electrified" in prepared else 0.0)
                bonus_damage = int(bonus.get("damage", 0))
                damage_value = max(0.0, immediate_damage_value(damage + bonus_damage, playability, targets, weights) - base_damage_value) * availability
                shock_value = int(bonus.get("shock", 0)) * weights.shock_value * playability * targets * availability
                # pla-06: "On Ice: also Stagger N" (the Ice under the target is the setup).
                stagger_value = int(bonus.get("stagger", 0)) * weights.stagger_value_per_point * playability * targets * availability
                breakdown.offense += damage_value
                breakdown.control += shock_value + stagger_value
                if stagger_value > 0:
                    has_status = True
                breakdown.control += int(bonus.get("amount", 0)) * weights.push_value_per_tile * playability * targets * availability if action_type in {"push", "pull"} else 0
            if surface:
                prepared.add(surface)

            continue

        if action_type == "block":
            # Hotfoot shares Polar Guard's current-position surface bonus.
            breakdown.defense += int(action.get("amount", 0)) * weights.block_per_point * action_scale
            breakdown.defense += int(action.get("surface_bonus", {}).get("amount", 0)) * weights.block_per_point * surface_availability(action.get("surface_bonus", {}), prepared, weights)
            has_defense = True
            continue

        if action_type == "stoneskin":
            breakdown.defense += int(action.get("amount", 0)) * weights.stoneskin_per_point * action_scale
            breakdown.defense += int(action.get("surface_bonus", {}).get("amount", 0)) * weights.stoneskin_per_point * surface_availability(action.get("surface_bonus", {}), prepared, weights)
            has_defense = True
            continue

        if action_type == "heal":
            breakdown.defense += int(action.get("amount", 0)) * weights.heal_per_point * action_scale
            has_defense = True
            continue

        if action_type == "draw":
            draw = int(action.get("amount", 0))
            draw_amount += draw
            breakdown.flow += draw * weights.draw_per_point * action_scale
            has_draw = True
            continue

        if action_type == "card_play":
            card_plays = int(action.get("amount", 0))
            breakdown.flow += card_plays * weights.card_play_per_point * action_scale
            has_card_play = True
            continue

        if action_type == "outcrop":
            pattern = action.get("pattern", [])
            tiles = len(pattern) if isinstance(pattern, list) and pattern else 1
            effective_tiles = 1 + max(0, tiles - 1) * weights.surface_extra_tile_retention
            breakdown.defense += (
                int(action.get("health", 3)) * weights.outcrop_health_per_point * weights.outcrop_availability * effective_tiles * action_scale
            )
            kind = str(action.get("kind", ""))
            if kind == "powder_keg":
                # A bomb anyone can set off: burst on the keg and its neighbors.
                breakdown.offense += immediate_damage_value(int(action.get("burst_damage", 0)), weights.powder_keg_detonation_chance, weights.powder_keg_expected_targets, weights) * action_scale
                has_attack = True
            has_defense = True
            continue

        if action_type == "illusion":
            health = int(action.get("health", action.get("amount", 0)))
            breakdown.defense += health * weights.illusion_health_per_point * action_scale
            breakdown.control += int(action.get("range", 0)) * weights.illusion_range_per_tile * action_scale
            for field, value in illusion_extra_value(action, weights).items():
                setattr(breakdown, field, getattr(breakdown, field) + value * action_scale)
            has_illusion = True
            has_defense = True
            continue

        if action_type == "illusion_swap":
            # A blink to one of your illusions (when one is on the board), plus Block moved onto it.
            availability = weights.illusion_on_board_availability * action_scale
            tiles = min(float(int(action.get("range", 0))), weights.illusion_swap_expected_tiles)
            breakdown.mobility += tiles * weights.pure_blink_per_tile * availability
            if bool(action.get("transfer_block", False)):
                breakdown.defense += weights.transfer_block_expected_points * weights.illusion_health_per_point * availability
            has_move = True
            continue

        if action_type == "destroy_illusion":
            # Burst one of your illusions (its cross, you included).
            # Shattered Reflection's any_tile Light happens without one too.
            availability = weights.illusion_on_board_availability * action_scale
            breakdown.offense += immediate_damage_value(int(action.get("damage", 0)), availability, weights.burst_cross_targets, weights)
            breakdown.surface_fuel_cost += weights.detonate_shared_hazard_cost * availability
            has_attack = True
            continue

        if action_type == "burst_terrain":
            # Burst a terrain piece (its cross, you included). Worldbreak's
            # Outcrop is next to you, so its Burst always hits you; Rockburst's
            # follow-up Bursts only when its attack targeted an Outcrop or crate.
            owned_only = bool(action.get("owned_outcrop_only", False))
            follow_up = action.get("target") == "previous_target"
            availability = (weights.owned_outcrop_availability if owned_only else weights.burst_terrain_availability) * action_scale
            if follow_up:
                availability *= previous_attack_playability
            targets = weights.burst_cross_targets
            damage = int(action.get("line_damage", action.get("damage", 0))) if owned_only else int(action.get("damage", 0))
            breakdown.offense += immediate_damage_value(damage, availability, targets, weights)
            if bool(action.get("spare_player", False)):
                pass
            elif owned_only and int(action.get("range", 1)) <= 1:
                # Charged with the other Burst hazards (health_cost is the card's own).
                breakdown.surface_fuel_cost += damage * weights.health_cost_per_point * availability
            else:
                breakdown.surface_fuel_cost += weights.detonate_shared_hazard_cost * availability
            stagger = int(action.get("stagger", 0))
            if stagger > 0:
                breakdown.control += stagger * weights.stagger_value_per_point * availability * targets
                has_status = True
            leave = surface_kind(action.get("leave_surface", ""))
            if leave:
                pattern = [[x, y] for y in (-1, 0, 1) for x in (-1, 0, 1)] if action.get("leave_surface_on") == "tiles_hit" else [[0, 0]]
                breakdown.surfaces += surface_value({"surface": leave, "pattern": pattern}, weights) * availability
                prepared.add(leave)
            has_attack = True
            if surface:
                prepared.add(surface)
            continue

        if action_type == "illuminate":
            radius = max(1, int(action.get("radius", action.get("amount", 1))))
            placement_range = int(action.get("range", 0))
            breakdown.radiance += light_value(radius, weights, placement_range) * action_scale
            continue

        if action_type == "vision":
            breakdown.radiance += vision_value(int(action.get("duration", 1)), weights) * action_scale
            continue

        if action_type == "retaliate":
            offense, control = retaliate_value(action, weights)
            breakdown.offense += offense * action_scale
            breakdown.control += control * action_scale
            has_defense = True
            continue

        if action_type == "quicken":
            breakdown.tempo += int(action.get("amount", 0)) * weights.quicken_per_time * action_scale
            continue

        if action_type == "next_attack":
            breakdown.offense += next_attack_value(action, move_tiles + blink_tiles, weights) * action_scale
            continue

    if has_attack:
        breakdown.mobility += move_tiles * weights.attack_move_followthrough_per_tile
        breakdown.mobility += blink_tiles * weights.attack_blink_followthrough_per_tile
    else:
        breakdown.mobility += move_tiles * weights.pure_move_per_tile
        breakdown.mobility += blink_tiles * weights.pure_blink_per_tile

    if has_move and has_attack:
        breakdown.synergy += weights.attack_move_synergy
    if has_attack and has_defense:
        breakdown.synergy += weights.attack_defense_synergy
    if has_attack and has_status:
        breakdown.synergy += weights.attack_status_synergy
    if has_draw and (has_attack or has_move):
        breakdown.synergy += weights.draw_synergy
    if has_card_play and (has_attack or has_move or has_defense):
        breakdown.synergy += weights.card_play_synergy
    if has_draw and has_card_play:
        breakdown.synergy += weights.draw_card_play_synergy
    if has_move and has_push_pull:
        breakdown.synergy += weights.move_push_pull_synergy
    if has_move and has_defense and not has_attack:
        breakdown.synergy += weights.move_defense_synergy
    if has_move and has_illusion:
        breakdown.synergy += weights.illusion_move_synergy
    if illusion_before_move:
        breakdown.synergy += weights.illusion_before_move_synergy

    flurry_multiplier = weights.flurry_expected_plays if bool(card.get("flurry", False)) else 1
    if flurry_multiplier > 1:
        for field in (
            "offense",
            "control",
            "defense",
            "flow",
            "mobility",
            "synergy",
        ):
            setattr(breakdown, field, getattr(breakdown, field) * flurry_multiplier)
        breakdown.surfaces *= 1.0 + 0.35 * (flurry_multiplier - 1)
        breakdown.surface_fuel_cost *= flurry_multiplier
        extra_copies = flurry_multiplier - 1
        for field, value in fuel_limited.items():
            if field == "surfaces":
                # Surface reward repeats already use reduced placement credit.
                continue
            correction = value * extra_copies * (1.0 - weights.repeated_consumption_availability)
            setattr(breakdown, field, getattr(breakdown, field) - correction)
        breakdown.flurry_compression_bonus = extra_copies * (
            weights.flurry_saved_card_value
            + weights.flurry_saved_time_payment_value
            + weights.flurry_retargeting_value
        )
        breakdown.flurry_commitment_penalty = (flurry_multiplier - 1) * weights.flurry_extra_play_penalty

    breakdown.health_cost = int(card.get("health_cost", 0)) * weights.health_cost_per_point * flurry_multiplier
    if bool(card.get("burn", False)):
        breakdown.burn_card_penalty = max(
            0.0,
            weights.burn_card_penalty - draw_amount * weights.burn_card_draw_offset_per_card,
        )
    card_time = max(1, min(10, int(card.get("time", weights.baseline_card_time))))
    breakdown.tempo += (weights.baseline_card_time - card_time) * weights.time_delta_value
    rite = card.get("rite", {})
    if isinstance(rite, dict):
        breakdown.rite = sum(rite_effect_value(effect, weights) for effect in rite.get("effects", []) if isinstance(effect, dict))

    if isinstance(card.get("follow_up"), dict):
        bonus = keyword_bonus_value(card_id, card, card["follow_up"], weights)
        breakdown.follow_up = weights.follow_up_bonus_share * max(0.0, bonus)
    if isinstance(card.get("empower"), dict):
        bonus = keyword_bonus_value(card_id, card, card["empower"], weights)
        cost = empower_cost_value(card["empower"].get("cost", {}), weights)
        breakdown.empower = weights.empower_bonus_share * max(0.0, bonus - cost)

    breakdown.total = round(
        breakdown.offense
        + breakdown.control
        + breakdown.defense
        + breakdown.flow
        + breakdown.surfaces
        + breakdown.mobility
        + breakdown.radiance
        + breakdown.synergy
        + breakdown.tempo
        + breakdown.rite
        + breakdown.flurry_compression_bonus
        + breakdown.follow_up
        + breakdown.empower
        - breakdown.surface_fuel_cost
        - breakdown.health_cost
        - breakdown.burn_card_penalty
        - breakdown.flurry_commitment_penalty,
        4,
    )
    return breakdown


def load_cards(cards_path: Path) -> dict[str, Any]:
    with cards_path.open("r", encoding="utf-8") as handle:
        data = json.load(handle)
    if not isinstance(data, dict):
        raise ValueError(f"Expected dictionary JSON in {cards_path}")
    return data


def equipment_card_sources(equipment_path: Path) -> dict[str, list[str]]:
    with equipment_path.open("r", encoding="utf-8") as handle:
        equipment = json.load(handle)
    if not isinstance(equipment, dict):
        raise ValueError(f"Expected dictionary JSON in {equipment_path}")

    sources: dict[str, list[str]] = {}
    for equipment_id, item in equipment.items():
        if not isinstance(item, dict):
            continue
        cards = item.get("cards", [])
        if not isinstance(cards, list):
            continue
        for card_id in cards:
            sources.setdefault(str(card_id), []).append(str(equipment_id))
    for equipment_ids in sources.values():
        equipment_ids.sort()
    return sources


def card_source_metadata(card_id: str, card: dict[str, Any], equipment_sources: dict[str, list[str]]) -> dict[str, Any]:
    equipment_ids = equipment_sources.get(card_id, [])
    is_equipment_granted = len(equipment_ids) > 0
    is_item = bool(card.get("item", False))
    consume_on_play = bool(card.get("consume_on_play", False))
    is_starter = bool(card.get("starter", False)) or str(card.get("rarity", "")) == "starter"
    is_equipment = is_equipment_granted and not is_item and not is_starter
    is_reward_pool = not bool(card.get("retired", False)) and bool(card.get("reward_pool", True)) and not is_equipment_granted and not is_item and not is_starter
    element = str(card.get("element", "none"))
    is_elemental_reward = is_reward_pool and element in ELEMENTS
    is_neutral_reward = is_reward_pool and not is_elemental_reward

    source_tags: list[str] = []
    if is_reward_pool:
        source_tags.append("reward-pool")
    if is_elemental_reward:
        source_tags.append("elemental-reward")
    if is_neutral_reward:
        source_tags.append("neutral-reward")
    if is_equipment:
        source_tags.append("equipment")
    if is_item:
        source_tags.append("item")
    if consume_on_play:
        source_tags.append("consumable")
    if is_starter:
        source_tags.append("starter")
    if not source_tags:
        source_tags.append("off-pool")

    return {
        "source_tags": source_tags,
        "is_reward_pool": is_reward_pool,
        "is_elemental_reward": is_elemental_reward,
        "is_neutral_reward": is_neutral_reward,
        "is_equipment": is_equipment,
        "is_equipment_granted": is_equipment_granted,
        "is_item": is_item,
        "consume_on_play": consume_on_play,
        "is_starter": is_starter,
        "equipment_ids": list(equipment_ids),
    }


def scored_rows(
    cards: dict[str, Any],
    weights: HeuristicWeights,
    equipment_sources: dict[str, list[str]],
) -> list[dict[str, Any]]:
    rows: list[dict[str, Any]] = []
    for card_id, card in cards.items():
        breakdown = score_card(card_id, card, weights)
        source_metadata = card_source_metadata(card_id, card, equipment_sources)
        rows.append(
            {
                "card_id": card_id,
                "name": card.get("name", card_id),
                "rarity": card.get("rarity", "common"),
                "element": card.get("element", "none"),
                "burn": bool(card.get("burn", False)),
                "flurry": bool(card.get("flurry", False)),
                "consume_on_play": bool(card.get("consume_on_play", False)),
                "health_cost": int(card.get("health_cost", 0)),
                "rules_version": 5,
                "balance_revision": BALANCE_REVISION,
                "retired": bool(card.get("retired", False)),
                "time": int(card.get("time", weights.baseline_card_time)),
                "description": card.get("description", ""),
                "score": breakdown.total,
                "breakdown": asdict(breakdown),
                **source_metadata,
            }
        )
    rows.sort(key=lambda row: (-row["score"], row["name"], row["card_id"]))
    return rows


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--cards-path",
        type=Path,
        default=DEFAULT_CARDS_PATH,
        help="Path to a cards JSON file. Defaults to data/cards.json.",
    )
    parser.add_argument(
        "--equipment-path",
        type=Path,
        default=DEFAULT_EQUIPMENT_PATH,
        help="Path to equipment JSON for card source annotation. Defaults to data/equipment.json.",
    )
    parser.add_argument("--run-context", type=Path, help="Run snapshot or Chronicle record JSON for --show-assumptions.")
    parser.add_argument(
        "--card-id",
        help="Show only one card by id.",
    )
    parser.add_argument(
        "--show-breakdown",
        action="store_true",
        help="Include heuristic component breakdowns in text output.",
    )
    parser.add_argument(
        "--json",
        action="store_true",
        help="Emit JSON instead of a text table.",
    )
    parser.add_argument(
        "--show-assumptions",
        action="store_true",
        help="Emit the encounter assumptions behind the coefficients as JSON and exit.",
    )
    parser.add_argument(
        "--limit",
        type=int,
        default=0,
        help="Limit the number of returned cards after sorting. 0 means all cards.",
    )
    parser.add_argument(
        "--show-source",
        action="store_true",
        help="Include card source tags in text output. Source tags are always present in JSON output.",
    )
    source_group = parser.add_mutually_exclusive_group()
    source_group.add_argument(
        "--source",
        dest="source_filter",
        choices=SOURCE_FILTERS,
        help="Filter cards by source view.",
    )
    source_group.add_argument(
        "--reward-pool",
        "--normal-rewards",
        dest="source_filter",
        action="store_const",
        const="reward-pool",
        help="Only normal card rewards: reward_pool cards excluding equipment and starters.",
    )
    source_group.add_argument(
        "--elemental-rewards",
        "--elemental-reward",
        dest="source_filter",
        action="store_const",
        const="elemental-reward",
        help="Only elemental cards from the normal reward pool.",
    )
    source_group.add_argument(
        "--neutral-rewards",
        "--neutral-reward",
        dest="source_filter",
        action="store_const",
        const="neutral-reward",
        help="Only neutral cards from the normal reward pool.",
    )
    source_group.add_argument(
        "--equipment",
        dest="source_filter",
        action="store_const",
        const="equipment",
        help="Only equipment-only cards, excluding starters granted by starting gear.",
    )
    source_group.add_argument(
        "--items",
        "--item",
        dest="source_filter",
        action="store_const",
        const="item",
        help="Only consumable item cards found in combat or sold by the Scavenger.",
    )
    source_group.add_argument(
        "--starters",
        "--starter",
        dest="source_filter",
        action="store_const",
        const="starter",
        help="Only starter cards, using starter metadata or legacy starter rarity.",
    )
    parser.set_defaults(source_filter="all")
    return parser


def select_rows(rows: list[dict[str, Any]], args: argparse.Namespace) -> list[dict[str, Any]]:
    selected = rows
    source_filter = str(args.source_filter)
    if source_filter != "all":
        selected = [row for row in selected if bool(row[f"is_{source_filter.replace('-', '_')}"])]
    if args.card_id:
        selected = [row for row in rows if row["card_id"] == args.card_id]
        if source_filter != "all":
            selected = [row for row in selected if bool(row[f"is_{source_filter.replace('-', '_')}"])]
    if args.limit > 0:
        selected = selected[: args.limit]
    return selected


def print_text(rows: list[dict[str, Any]], show_breakdown: bool, show_source: bool) -> None:
    for index, row in enumerate(rows, start=1):
        tag_bits = []
        if row["element"] != "none":
            tag_bits.append(str(row["element"]))
        tag_bits.append(str(row["rarity"]))
        if show_source:
            tag_bits.append("source=" + "/".join(str(tag) for tag in row["source_tags"]))
        if row["burn"]:
            tag_bits.append("exhaust-card")
        if row["flurry"]:
            tag_bits.append("flurry")
        if row["health_cost"] > 0:
            tag_bits.append(f"hp-cost={row['health_cost']}")
        tag_bits.append(f"time={row['time']}")
        tags = ", ".join(tag_bits)
        print(f"{index:>2}. {row['score']:>5.2f}  {row['card_id']}  {row['name']}  [{tags}]")
        print(f"    {row['description']}")
        if show_breakdown:
            breakdown = row["breakdown"]
            print(
                "    "
                + ", ".join(
                    [
                        f"offense={breakdown['offense']:.2f}",
                        f"control={breakdown['control']:.2f}",
                        f"defense={breakdown['defense']:.2f}",
                        f"flow={breakdown['flow']:.2f}",
                        f"surfaces={breakdown['surfaces']:.2f}",
                        f"surface_fuel={breakdown['surface_fuel_cost']:.2f}",
                        f"mobility={breakdown['mobility']:.2f}",
                        f"radiance={breakdown['radiance']:.2f}",
                        f"synergy={breakdown['synergy']:.2f}",
                        f"tempo={breakdown['tempo']:.2f}",
                        f"health_cost={breakdown['health_cost']:.2f}",
                        f"exhaust_penalty={breakdown['burn_card_penalty']:.2f}",
                        f"flurry_compression={breakdown['flurry_compression_bonus']:.2f}",
                        f"flurry_commitment={breakdown['flurry_commitment_penalty']:.2f}",
                        f"follow_up={breakdown['follow_up']:.2f}",
                        f"empower={breakdown['empower']:.2f}",
                        f"rite={breakdown['rite']:.2f}",
                    ]
                )
            )


def main() -> int:
    args = build_parser().parse_args()
    if args.show_assumptions:
        run = json.loads(args.run_context.read_text()) if args.run_context else None
        print(json.dumps(encounter_assumptions(run), indent=2))
        return 0
    cards = load_cards(args.cards_path)
    equipment_sources = equipment_card_sources(args.equipment_path)
    weights = HeuristicWeights()
    all_rows = scored_rows(cards, weights, equipment_sources)
    rows = select_rows(all_rows, args)

    if args.card_id and not any(row["card_id"] == args.card_id for row in all_rows):
        raise SystemExit(f"Unknown card id: {args.card_id}")

    if args.json:
        print(json.dumps(rows, indent=2))
    else:
        print_text(rows, args.show_breakdown, args.show_source or args.source_filter != "all")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
