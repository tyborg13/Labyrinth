"""Reviewed selections from the semantic census, with citations into that census."""
from __future__ import annotations

from dataclasses import dataclass


@dataclass(frozen=True)
class Finding:
    ids: str
    text: str
    rule: str
    reason: str
    comparison: tuple[str, str] | None = None
    surfaces: str = ".*"


MOVEMENT = ("pilgrim_boots", "Gain 1 Movement each turn.")
MOVE_VERB = ("tailwind_fletching", "Your Air Push and Pull deal 1 more damage and move targets 1 tile farther.")
RITE = ("rite", "This card's effect lasts for the rest of combat, and this card Exhausts.")
CHAIN = ("keyword:chain", "Lightning cards also hit through connected Electrified tiles.")
TAILWINDS = r"(?:magick:)?rite_of_tailwinds"
OMEN_SURFACES = r"Grimoire|Event choice preview|Event result|Status tooltip"


FINDINGS = {
    "Unteached terms": [
        Finding(TAILWINDS, "extra independent Movement", "R25 · Movement",
                "“independent” names an implementation distinction with no player definition.", MOVEMENT),
        Finding("resonant_clapper", "Empty relays and conduction-only hits", "R25 · Ground",
                "“Empty relays” and “conduction-only hits” ask the player to distinguish two hit types the rules never name."),
        Finding("stormroad_coil", "with normal Range on each leg", "R25 · Ground",
                "“Leg” is used as a rules unit for segments of this attack. The Chain definition only teaches tiles as relays."),
        Finding("coalheart_crucible", "conducts hits", "R21, R25 · Ground",
                "“Conducts” is used as an engine verb for routing damage through ground.", CHAIN),
        Finding("keyword:shock", "Chain and conducted hits", "R25 · Ground",
                "“Conducted hits” names a class of hit without defining the class."),
        Finding("combat:board", "occupancy and terrain rules", "R25 · Unit, Tile, Terrain",
                "“Occupancy” names a targeting condition in engine terms."),
        Finding("combat:turn_clock", "acting unit's turn delay", "R25 · Next turn",
                "“Turn delay” sounds like a second resource beside Time.",
                ("time", "Spending Time makes your next turn come later.")),
        Finding("board_pickup", "when the fight ends", "R25 · Whole fight",
                "The gear pickup expires at combat end. “Fight” is a second name for combat."),
        Finding(".*", r"\b[2-4] fights\b", "R25 · Whole fight",
                "The timed effect counts combats. “Fights” changes the unit name.",
                surfaces=OMEN_SURFACES),
        Finding(".*", "normal combat gets one more enemy", "R6, R25 · Receiving a term",
                "“Normal combat” supplies no eligibility definition for the added enemy.",
                surfaces="Grimoire|Event choice preview|Status tooltip"),
        Finding("dawnbrand|skill_dawnbrand", "direct attack each turn", "R25 · Damage",
                "“Direct attack” names a class. The skill leaves the player to infer which hits qualify."),
        Finding("iskaldra/shatterstorm|enemy:iskaldra", "removes all Crystal Mantle", "R11, R25 · Each/all",
                "The summary groups the layers as an unqualified 'all'.",
                ("combat:crystal_armor", "Each layer extends Iskaldra's Shatterstorm by 1 tile, and Shatterstorm breaks the remaining layers.")),
        Finding("slag_mortar/lob_slag", "each Marked tile around you", "R14, R24 · Adjacency, Area",
                "“Around you” blurs the area shown by the pattern. It can be read as only the adjacent tiles."),
        Finding("enemy:warden", "everything beside it", "R11, R14 · Each/all, Adjacency",
                "“Everything beside it” replaces the defined affected set with an imprecise phrase."),
        Finding("enemy:iskaldra", "Frostbite hurts each unit standing on Ice", "R21, R25 · Damage",
                "“Hurts” replaces the game’s damage verb.",
                ("frostbite", "On each Frostbite beat, each unit on Ice takes X damage.")),
        Finding("enemy:bile_bloomer", "leaves Rubble around it", "R14, R24 · Adjacency, Area",
                "“Around” leaves the affected tiles unstated."),
        Finding("enemy:cinder_ooze", "soaks up nearby flames", "R14, R21, R25 · Ground",
                "“Nearby flames” obscures which Fire tiles the move affects."),
        Finding("enemy:vyraketh", "tiles around them", "R14, R24 · Adjacency, Area",
                "“Around” obscures the Wildfire spread geometry.",
                ("vyraketh", "On each Wildfire beat, when Vyraketh breathes, each Fire tile spreads to each adjacent tile.")),
        Finding("changelings_rattle", "suffers Stagger 3", "R21, R25 · Receiving a term",
                "“Suffers” replaces the game's receiving verb."),
        Finding("widow_thread", "attacks apply", "R21, R25 · Receiving a term",
                "“Apply” replaces the game's receiving verb for Expose."),
        Finding("flint_edge", "under the target", "R25 · Target, Tile",
                "“Under the target” describes the tile by position instead of naming the target's tile."),
        Finding("enemy:harrier", "spear from range", "R21, R25 · Damage",
                "“Punch through Block” hides the defence interaction behind figurative copy.",
                ("pierce", "Damage from this attack ignores Block and Stoneskin.")),
    ],
    "Keyword case errors": [
        Finding(TAILWINDS, "Push and Pull Move targets", "R7, R21 · Move",
                "“Move” is a plain verb in this clause. Push and Pull are the named mechanics.", MOVE_VERB),
        Finding("omen:leaden_limbs|hoarfrost_spring/bathe|drowned_chapel/wade|glass_lake/break",
                r"has 1 less ⟦icon:move⟧", "R7 · Move vs. Movement",
                "The icon represents the Move action, but this rule reduces the Movement resource.", MOVEMENT),
        Finding("glassway_compass", "with that illusion", "R7 · Illusion",
                "Both nouns name the same Illusion unit, but only the first is a game term.",
                ("keyword:illusion", "Mirror Feint places an Illusion adjacent to an enemy.")),
        Finding("keyword:illusion", "Empty Husk swaps you", "R7 · Swap",
                "This is the Swap action, used with a lowercase inflection.",
                ("glassway_compass", "to Swap with that illusion"), surfaces="Grimoire"),
    ],
    "Template drift": [
        Finding(TAILWINDS, "extra independent Movement", "R25 · Movement",
                "The base grant matches Pilgrim Boots’ per-turn Movement grant.", MOVEMENT),
        Finding(".*", "Rite: Exhaust. Lasts for the rest of this combat.", "R16 · Whole fight",
                "The badge restates the universal Rite rule in a different construction.", RITE,
                surfaces="Active Rite chip"),
        Finding(r"(?:magick:|[^/]+/[^/]+/)?cyclone_seal", r"Pull 3 each enemy", "R15 · Push/Pull origin",
                "The face puts the distance before the target. The same card's pop-up uses the target-first order.",
                ("cyclone_seal/pull", "Pull each enemy within 3 tiles of the tile 3 tiles toward that tile.")),
        Finding(r"(?:magick:|[^/]+/[^/]+/)?dust_devil", r"Push 2 each enemy", "R15 · Push/Pull origin",
                "The face puts the distance before the target. The same card's pop-up uses the target-first order.",
                ("dust_devil/push", "Push each enemy within 1 tile of the tile 2 tiles away from that tile.")),
        Finding("keyword:chain", "Lightning cards also hit through connected Electrified tiles.", "R25 · Ground",
                "This shorthand repeats the Electrified effect without naming the originating hit or the visible target set.",
                ("keyword:surface_electrified", "A Lightning card's hit on an Electrified tile also hits each visible enemy on connected Electrified tiles.")),
        Finding("graftwright/intro", "offering won't survive my needle", "R21, R25 · Removing things",
                "The intro describes destruction of the donor as a metaphor. The bench states the same consequence directly.",
                ("graftwright/armor", "WILL BE DESTROYED")),
        Finding("keyword:time", "unused Card Plays adds 5 Time\.$", "R16 · Next turn",
                "The short Wait restatement omits which turn the extra Time affects.",
                ("wait", "Each of your first 2 unused Card Plays adds 5 Time to your next turn.")),
    ],
}


CLEARED = [
    ("push", "Move the target X tiles", "Sentence-initial plain verb and the guide’s explicit Push/Pull origin."),
    ("element_air", "Air cards Push, Pull and move units.", "Definition-template example distinguishes named actions from ordinary motion."),
    ("movement", "Tiles you can walk each turn for free.", "The resource has its own glossary entry."),
    ("pilgrim_boots", "Moving without attacking", "Ordinary verb for movement in the condition."),
    ("tailwind_fletching", "and move targets 1 tile farther.", "Ordinary verb after the named actions."),
    ("beaconrunner_spurs", "during a Move refunds 1 Movement", "Action and resource each have a distinct meaning."),
    ("element_lightning", "spread through Electrified tiles", "Plain-language propagation with the named ground."),
    ("keyword:chain", "Electrified tiles as relays", "The definition teaches the base relay metaphor."),
    ("keyword:retaliate", "Retaliate triggers once per enemy attack.", "“Triggers” is a verb here."),
    ("keyword:move", "Ground and traps trigger on entry.", "“Trigger” is a verb here."),
    ("iskaldra/half_health", "after every second Iskaldra turn", "Timed frequency rather than an affected set."),
    ("tinkers_cart/body", "TAKE ONE, LEAVE ONE", "The sign describes the trade in ordinary English."),
    ("graftwright/armor", "Leather Roll", "Equipment name rather than an RNG term."),
    ("keyword:health", "Terrain breaks at 0 Health.", "Plain verb and named resource."),
    ("keyword:immobilize", "can't Move, Blink or Swap", "Names the three disabled actions."),
    ("keyword:draw", "cards you will draw", "Ordinary verb in an explanation of the printed Draw chip."),
    ("combat:outcrops", "blocks movement and line of sight", "Ordinary movement rather than the player's budget."),
    ("keyword:stagger", "takes up to 6 Stagger per turn", "The limit uses a named term and an ordinary timing phrase."),
    ("keyword:blink", "Move to a visible open tile", "Sentence-initial ordinary verb in the approved definition."),
    ("thunder_relay", "can swap the first and last enemies", "Ordinary exchange of two enemies rather than the player’s Swap action."),
    ("smelling_salts", "Move 2.", "Text-only item row keeps the named action capitalized."),
    ("combat:umbra", "within its range", "Ordinary noun for Light’s extent rather than the Range stat."),
    ("glassway_compass", "Move and Blink can end", "Names two distinct eligible actions and preserves a real choice."),
    ("combat:area_force", "The source is you or the tile the card names.", "R15 explicitly teaches this use of “source.”"),
]
