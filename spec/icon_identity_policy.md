# Player-facing Icon Identity Policy

Every distinct player-facing concept owns a distinct icon. This includes named abilities and skills, relics, equipment, action keywords, statuses, resources, and future icon-bearing content families.

## Required identity rules

- One concept may reuse its own icon everywhere that same concept appears. For example, the Chilled condition should remain visually consistent on units and rules detail.
- Two different concepts may not resolve to the same icon path or to byte-identical copied assets. A renamed file, recolor, badge overlay, or generic category symbol does not establish a new identity.
- Named abilities may use a keyword inside their artwork, but each ability still needs a purpose-built composition and silhouette. Ability data must not point directly at a generic keyword icon.
- Relics and equipment each require their own purpose-built icon asset. Placeholder and category icons are not shippable identity art.
- Distinct keyword keys require distinct assets unless the keys are aliases for the exact same player-facing concept and the alias is explicitly documented in data and in the test exception list.
- Action types and grimoire topics must resolve through the central `ActionIconLibrary` registry. A direct-path fallback, a procedural substitute, or consumer-local remapping can otherwise bypass the identity audit and is prohibited.
- A presentation variant for the same concept stays in its central registry and
  uniqueness audit. `map_rooms.toolbar_path` is the folded line-art map used by
  the utility toolbar; its detailed Grimoire art keeps the default path.
- Combat objectives must resolve through the central `CombatObjectiveRules` registry so their preview, live HUD, board markers, and tooltips share one audited purpose-built identity.
- Icons must remain distinguishable by silhouette at their smallest shipped display size; hue alone is not identity.
- New icon-bearing collections must join `tests/test_icon_identity_policy.py` in the same change that introduces the collection.

## Current exact-concept aliases

- int-09: the Ember Hoarder’s "Slip Away" rule panel uses its own map emblem (`assets/art/icons/map/ember_hoarder.png`). Both identify the same Hoarder encounter. The data-backed rule-panel collection and this sole alias are audited in `test_distinct_player_facing_concepts_own_distinct_assets`.

- `move` and `move_toward` are both the player-facing Move action.
- `veil_blink` (Fade) uses `blink`: it is the existing Blink action.
- `heal` and `heal_self` are both the player-facing Heal action.
- Outcrop uses the existing Raise Terrain painting. Both `outcrop` and `raise_terrain` actions resolve to `outcrop`.
- Burst uses `burst` for `detonate`, `discharge`, `destroy_illusion`, `burst_terrain`, `terrain_burst` and `detonate_cinders`. Kindle grows an enemy's death Burst.
- Move covers `move_away` and `move_toward`. Guard Ally and Heal Ally actions use Block and Heal with the target shown by the intent.
- `force_area` (Gale Ward, Vortex, Cyclone Seal and other area forces) is the player-facing Push applied to every enemy in an area; `ActionIcons.action_icon_key` returns the Pull icon when the area pulls.
- `mantle` (player Crystal Mantle cards) and `frost_armor` (Iskaldra's intent) are the same Crystal Mantle layers.
- `convert_block_to_stoneskin` (Shrug Off) is a Stoneskin gain paid for with Block.
- `meteor_marks`, `cinder_marks` and `lightning_strikes` use Marked for rules presentation. The Meteorfall board marker keeps its authored painting.
- `self_flag` has no single icon. `ActionIconLibrary.SELF_FLAG_ICON_KEYS` resolves the player's stance badges: `ice_skate` → Skate, `anchored` → Anchored, `fire_immune_turn` → Fireproof. `no_move` (Rooted: you can't Move, Blink or Swap) is the exact Immobilize concept and uses the Immobilize icon; the test lists it in `ALLOWED_EXACT_SELF_FLAG_ALIASES`.

## vrb-02 keyword identities

| Presented concept | Central key | Retained painting |
| --- | --- | --- |
| Outcrop | `outcrop` | `raise_terrain.png` |
| Item | `item` | `consume.png` |
| Health loss | `health` | `health.png` |
| Marked | `marked` | `marked.png` |
| Meteorfall board marker | `MARKER_ART["meteorfall"]` | `cinder_marks.png` |

Hollow Gale uses Push and Swap Illusion uses Swap. The old keyword paintings
remain provenance assets. The four persistent chips for Skate, Fireproof,
Quicken and Next Attack retain their paintings and use plain-sentence help.
Plain-sentence actions have no standalone glossary or action icon. A card
may still show the ordinary icons for the component effects named in its
sentence. Item faces keep the Consume marker and item help uses Item.

## Pending purpose-built icons

EN01 uses the approved distinct `burrow`, `erupt` and `burst` paintings.
Burrow intent and Burrowed status share `burrow`; Erupt intent and delayed mark
share `erupt`; Kindle intent, Kindled state and the Bursts badge share `burst`.
These are the director-approved identities for each mechanic.

A future action type that must ship before its art may borrow an icon
only through `PENDING_ICON_PLACEHOLDER_ALIASES` in the test, with a row here
naming the needed key and the borrowed one.

The 19 skill tree identities are purpose-built, with masters in `assets/_masters/skl-06/`.

## Acceptance proof

- Run `python3 tests/test_icon_identity_policy.py` to reject missing files, shared paths, copied bytes, generic skill-icon keys, incomplete action/grimoire inventories, consumer-local fallbacks, and undocumented aliases.
- Inspect a native-size contact sheet and the real UI surface. Automated uniqueness cannot prove that two different images still read differently at 20–32 pixels.
- Document any intentional alias as a narrow exception naming both identifiers and why players experience them as one concept. There are no blanket family/category exceptions.

Elemental starter decks use their existing element icon in the picker, recap,
and Chronicle. Steel uses the Reaver’s Edge medallion. The starter deck
catalog is audited with the existing element and skill identities.

Element identity (`element_fire`, `element_ice`, `element_lightning`, `element_air`, `element_earth`) is distinct from a persistent surface (`surface_fire`, `surface_ice`, `surface_electrified`, `surface_rubble`). Chilled, Freeze, Detonate, surface relocation and surface consumption also have purpose-built, separate silhouettes. An element icon never stands in for its ground effect.

## Section enemies E1 (en-02)

`icefall_mark` and `icefall_land` share the director-approved `icefall` identity: marking and resolving one delayed icicle strike. `call_wind` and the Wind HUD chip share the director-approved `wind` identity. No borrowed icons. Sources and hashes: `spec/peer_benchmark/staged/enemies/raw_sha256.txt`.

## Section enemies E2 (en-05)

The permanent Reflect badge uses only `reflect`;
the permanent Flying badge uses only `flying`. Their unchanged approved raw
paintings are verified against `peer_benchmark/staged/enemies/raw_sha256.txt`,
keyed and fitted with the current Blink icon padding. Refraction uses Melee/Pierce, and Talon Rake/Hover retain existing action identities.

## Section enemies E2 (en-04)

The former Bramble identity was retired in el-02 (see below). `lob_mark` and `lob_land` share the approved `lob` painting because
marking and landing are one delayed Lob Slag concept. Both paintings are
independent of Meteorfall and Icefall; hashes are recorded additively under
`spec/assets/enemies/`. No generic or temporary icon aliases were added.
## EN06 section enemy identities

| Concept / actions | Identity | Approved source |
| --- | --- | --- |
| Charge intent, Charge badge, gain/reset charge | `charge` | `raw_art/icons/charge.png` |
| Discharge chain | `chain` | Existing Chain painting; explicitly shared by the unit brief |

mim-01 retires the `mirror` keyword registration and glossary/grimoire topic.
Echo uses the existing ranged/shadow and Retaliate identities. Archived icon
paintings remain provenance assets and are no longer registered.

## Battlefield rules (el-02)

Wildfire, Frostbite, Lightning Storm, Upheaval and Shadowstep use their five
purpose-built paintings under `assets/art/icons/`. They are byte-identical to
`peer_benchmark/staged/element_rules/icons/`, with SHA-256 checks bound to that
folder's `provenance.json`. Gust retains `wind`, the same renamed concept.
Thornwall's marking action uses Upheaval. The Thrall uses the existing delayed-hit presentation. Bramble, Ice Pillar and Tether have no glossary or icon
registry identity. Historical PNG files are not registered or reused.

## sta-01 retired identities

Veiled and the bespoke Dive action are retired. `veil` and `dive` are absent
from the central registry, glossary and Grimoire keyword inventory. Their
historical PNGs remain untouched and unregistered. Fade uses Blink; Dive uses
the existing Move, AoE and Push identities. Flying retains `flying`.

## mrk-01 — retired keywords, preserved moves

`icefall`, `lob`, `burrow` and `erupt` no longer own glossary or Grimoire
keyword pages. Their names/action verbs alias `marked`, the one delayed-hit
keyword. Their existing central registry paths remain as **move and marker
identities**, since the approved brief explicitly preserves those paintings.
Marked owns the approved `assets/art/icons/marked.png` painting as a separate
identity from those unchanged moves.
No asset is removed, copied, repainted or reused for Marked. The original
Icefall mark/land and Lob mark/land exact-action alias groups remain unchanged.
`tests/test_icon_identity_policy.py` verifies retirement of the four keyword
pages, preservation of the move paths and the real Marked painting path.

## flu-01 dormant Flurry

Flurry has no shipped card, glossary row or Grimoire topic and is excluded from
`ActionIconLibrary.all_icon_keys()`. The existing icon path, width handling and
original tooltip copy remain available only for synthetic engine/UI fixtures;
no asset is added, removed or repainted. Sawtooth Rake retains the save ID and
approved art path `sawtooth_flurry`.

## txt-02: area geometry

Area Attack has no glossary, keyword registry or Grimoire topic. The engine
`aoe` action retains its rules and resolves to the existing Melee/Ranged
identities for presentation, using aim/range and enemy-centered shapes. Red
pattern previews draw their tiles directly. Historical `aoe.png` remains
unregistered as provenance.
