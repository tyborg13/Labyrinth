# Resolved cut list

| ID | Display name | Fate | What replaces it |
| --- | --- | --- | --- |
| `charge` | Charge | condition on the source | Storm Capacitor's own trait |
| `burst` | Bursts | merge into Burst | Burst and the unit's death trait |
| `surface` | Shape Ground | plain sentence | Name the ground and placement in a sentence |
| `chilled` | Chilled | cut | Ice gives Expose 2 |
| `detonate` | Detonate | merge into Burst | Burst |
| `surface_consume` | Expend | merge into Burst | Burst for damage. Remove for costs and cleanup |
| `surface_relocate` | Relocate Ground | plain sentence | Move a ground tile in plain text |
| `retreat` | Retreat | merge into Move | Move with direction shown by the intent arrow |
| `truesight` | Truesight | merge into Vision | Vision |
| `dispel_umbra` | Dispel Umbra | cut | Light on Phoenix Ember. Otherwise retire the action |
| `eclipse` | Eclipse | condition on the source | Umbra stage indicator |
| `bleed` | Bleed | cut | Expose on player cards. Enemy rider becomes damage |
| `sunder` | Sunder | cut | Pierce. Enemy rider becomes damage |
| `consume` | Consume | condition on the source | Item rule. Ledger preserves the face marker Consume |
| `quicken` | Quicken | plain sentence | Describe the next card's Time discount |
| `next_attack` | Next Attack | plain sentence | Describe the next attack's damage bonus |
| `petrify` | Petrify | merge into Stagger | Stagger |
| `cleanse` | Cleanse | plain sentence | Describe which statuses are removed |
| `skate` | Skate | plain sentence | Describe the movement and Ice stance |
| `fireproof` | Fireproof | plain sentence | Describe immunity to Fire this turn |
| `surface_convert` | Convert Ground | plain sentence | Describe what the ground becomes |
| `discharge` | Discharge | merge into Burst | Burst an Electrified network |
| `all_enemies` | Sweeping Strike | plain sentence | Describe each eligible enemy |
| `illusion_swap` | Swap Illusion | merge into Swap | Swap with an illusion as the target |
| `shatter_illusion` | Shatter Illusion | merge into Burst | Burst an illusion |
| `freeze` | Freeze | merge into Stagger | Stagger on affected cards and Expose from Ice contact |
| `health_cost` | Health Cost | merge into Health | Lose Health |
| `lightning_strikes` | Lightning Strikes | merge into Marked | Marked. The mark shows Electrified |
| `raise_terrain` | Raise Terrain | merge into Outcrop | Outcrop |
| `terrain_burst` | Terrain Burst | merge into Burst | Burst the terrain |
| `cinder_marks` | Cinder Marks | merge into Marked | Marked. The mark shows Fire |
| `detonate_cinders` | Crownfire | merge into Burst | Burst. Crownfire remains an intent name |
| `gale_force` | Hollow Gale | condition on the source | Push. Hollow Gale remains an intent name |
| `frost_armor` | Crystal Mantle | merge into Block (enemy) / plain sentence (card) | Block in ledger. Director keeps Iskaldra's Frost Armor for now. Player copy describes blocked hits |
| `guard_ally` | Guard Ally | merge into Block | Block with the ally shown |
| `heal_ally` | Heal Ally | merge into Heal | Heal with the ally shown |
| `umbra_eclipse` | Last Eclipse | condition on the source | Move-specific copy. Last Eclipse remains an intent name |
| `radiance` | Radiance | cut | Light branch presentation. Remove the Radiance label |
| `turns` | Turns | plain sentence | State the duration in the sentence |
| `tether` | Tether | cut (enemy simplification) | Lightning Strikes telegraph. Later consolidated under Marked |
| `mirror` | Mirror | cut (enemy simplification) | Echo uses existing Ranged and Retaliate identities |
| `veiled` | Veiled | cut (enemy simplification) | Fade uses Blink |
| `dive` | Dive | cut (enemy simplification) | Move, area preview and Push. Move names may remain |
| `marked` | Marked | merged (enemy simplification). Kept as the shared term in the later ledger | Marked for delayed hits. The current shared word and art are approved |


The list resolves 39 non-keep ledger entries and five enemy simplification entries. The pla-08 decisions for Dispel Umbra, Radiance and Truesight overlap the ledger. The later director rulings retain Iskaldra’s boss-only Frost Armor for now and use authored Stagger on former Freeze cards. The icon policy also explicitly preserves the Burrow, Erupt, Icefall and Lob paintings as move and marker identities. The current shared Marked and Burst paintings are the approved merged identities.

Audit baseline: `codex/vrb-02` at `c2e7774fc`. The vrb-01 brief and result were both absent from this checkout. I used the peer benchmark ledger, its later director rulings, the approved hover mock sheet, the release vocabulary and the icon identity policy.

## Most visible findings

1. **Grave Surgeon · Field Brace.** The expanded board intent row draws `surface_consume` while its help describes removing ground. The engine removes elemental ground from the guarded target’s footprint after granting Block. The Bestiary and creature page also show the old `guard_ally` art for this same move.
2. **Frostglass Lancer · Refract Guard.** The same crystal painting sits on the intent row for clearing Ice. Cinder Patch repeats the painting on a player-card face and its keyword panel. Cinderweave Mail exposes that card in gear inspection.
3. **Quicken and Next Attack.** The current wording can describe the Time discount and next hit in plain sentences while the hero’s active-buff chips still show both old paintings.
4. **Enemy support and retreat.** Triage Suture, Bulwark and similar moves carry `heal_ally` or `guard_ally` art on compact intent badges and in inspection. Retreat still appears on movement rows and in tooltip headings, including Bone Harrier’s Retreat Step.
5. **Cold Mirror · Crystal Mantle.** The relic’s hover shows the old `frost_armor` painting and says Crystal Mantle. This relic still converts Block into layers on the player. The later director deferral applies to Iskaldra’s boss mechanic.
6. **Iskaldra · Shatterstorm.** The intent spends `frost_armor` and expands range from those layers. Crystal Mantle is visible on the buff chip and in the log. The director deferred this replacement.
7. **The Dynamo · Warband Order.** The pre-battle order and leader hover still say “When the Dynamo discharges”. The active Lightning Storm sentence already names Arc Lash.
8. **Board Meteorfall · Grimoire Crownfire.** Meteorfall’s tile tooltip still supplies the `cinder_marks` painting. The Grimoire’s Meteorfall and Crownfire page uses the old `detonate` painting even though its explanation uses Burst.
9. **Makeshift Tool · Quartermaster’s Ledger.** Makeshift Tool explicitly places the Consume painting in its tooltip. Quartermaster’s Ledger still names Consume and its relic hover expands a separate Consume panel. The ledger preserves the item-face marker and moves the rule into Item.
10. **Health Cost and Raise Terrain.** Reprise and other common card surfaces still draw `health_cost`, and Iron Lung uses that painting inline. Geode, Plant Pavise and gear previews still show `raise_terrain` for creating an Outcrop.

## Counts

`audit.csv` contains **908 rows** across **46 surfaces**. There are 220 word-only rows, 271 icon-only rows, 256 with both and 161 hidden-mechanic rows. Reachability is yes for 899, unsure for 8 and no for 1. A row identifies a surface, a source and a cut entry. Alternate authored fields and execution paths get separate rows. The same source can appear in several player interfaces. These counts include approved names, fiction, intentional retained art and mechanics that already present an approved replacement. The notes mark those cases.

The probe counts a word hit and each distinct art key separately for a surface and source ID. The CSV combines them as `both` when the same cut entry occurs in both forms. The CSV also adds source-traced routes and mechanics. Grimoire link rows record which discovery sources can expose an entry.

| Surface | Rows |
| --- | ---: |
| `bestiary-moves` | 37 |
| `bestiary-threat-tags` | 23 |
| `board-intent-badge` | 22 |
| `board-mark` | 4 |
| `board-tile-tooltip` | 6 |
| `boss-room-name` | 2 |
| `card-face` | 31 |
| `card-inline-tooltip` | 9 |
| `card-keywords` | 32 |
| `combat-log` | 7 |
| `enemy-action-caption` | 5 |
| `enemy-intent-row` | 27 |
| `enemy-intent-tooltip` | 17 |
| `enemy-move-name` | 9 |
| `enemy-name` | 3 |
| `equipment-hover` | 17 |
| `event-body` | 4 |
| `event-choice` | 1 |
| `event-preview` | 22 |
| `event-result` | 6 |
| `glossary` | 28 |
| `grimoire-card-link` | 149 |
| `grimoire-creature` | 35 |
| `grimoire-creature-trait` | 1 |
| `grimoire-enemy-link` | 39 |
| `grimoire-page` | 71 |
| `item-face` | 25 |
| `item-keywords` | 27 |
| `mechanic-cards` | 103 |
| `mechanic-enemies` | 33 |
| `mechanic-relics` | 18 |
| `mechanic-skills` | 1 |
| `mechanic-special-encounters` | 2 |
| `merchant-card-hover` | 15 |
| `merchant-gear-hover` | 17 |
| `merchant-item-hover` | 27 |
| `omen-hover` | 1 |
| `pass-forecast` | 3 |
| `relic-description` | 7 |
| `relic-hover` | 7 |
| `skill-branch` | 1 |
| `skill-tooltip` | 1 |
| `special-encounter-rule` | 1 |
| `status-chip` | 7 |
| `turn-order` | 4 |
| `umbra-indicator` | 1 |
| battlefield-rule HUD | 0 |
| opening-boon text | 0 |
| settings/help | 0 |

| Cut entry | Rows |
| --- | ---: |
| `charge` | 18 |
| `burst` | 0 |
| `surface` | 134 |
| `chilled` | 4 |
| `detonate` | 20 |
| `surface_consume` | 21 |
| `surface_relocate` | 5 |
| `retreat` | 65 |
| `truesight` | 0 |
| `dispel_umbra` | 0 |
| `eclipse` | 12 |
| `bleed` | 3 |
| `sunder` | 1 |
| `consume` | 167 |
| `quicken` | 18 |
| `next_attack` | 9 |
| `petrify` | 8 |
| `cleanse` | 11 |
| `skate` | 10 |
| `fireproof` | 9 |
| `surface_convert` | 4 |
| `discharge` | 10 |
| `all_enemies` | 13 |
| `illusion_swap` | 8 |
| `shatter_illusion` | 1 |
| `freeze` | 7 |
| `health_cost` | 56 |
| `lightning_strikes` | 13 |
| `raise_terrain` | 45 |
| `terrain_burst` | 12 |
| `cinder_marks` | 20 |
| `detonate_cinders` | 13 |
| `gale_force` | 15 |
| `frost_armor` | 30 |
| `guard_ally` | 21 |
| `heal_ally` | 15 |
| `umbra_eclipse` | 15 |
| `radiance` | 1 |
| `turns` | 12 |
| `tether` | 4 |
| `mirror` | 34 |
| `veiled` | 0 |
| `dive` | 13 |
| `marked` | 31 |


## Coverage and limits

- **Enemy and encounter presentation.** The probe walked 44 enemy definitions and 137 authored intents, including Guardians, all six dragons and delayed follow-ups. It called the board intent row and tooltip builders for all 137. The tooltip builder supplied content for 127. It also exercised the Bestiary move and threat tags, creature move and trait producers, the turn-order slot and overflow text, and 26 battlefield rule instances. Hovering an enemy’s rail slot opens the shared board intent detail.
- **Cards and rewards.** The probe checked 281 live non-item cards, 24 items, 72 gear definitions, 100 live relics, 11 omens, 29 live skills, 10 opening boons and all 128 choices in 45 events. The merchant preview pass covered the full stock pools available to the fixture, which contained 126 spells, 71 gear pieces and 24 items. It also checked the retirement flags for four card IDs, 12 relic IDs and one skill ID. Event reward picks, restrictions and generated text use the deterministic fixture. Possible random outcomes reuse the audited content builders.
- **Board and reference surfaces.** The probe checked the actual buff badge builders, the Umbra stage label, representative ground, terrain and trap tooltip stacks, the Meteorfall mark tooltip, 125 glossary entries, 387 Grimoire entries and the discovery associations. Static evidence covers the other delayed marks, Noctyrax’s brazier copy, the Dynamo order, legacy forecast branches, combat log copy and execution fields. The equipment and card builders are shared by merchant, pickup and inspection panel routes. Merchant receipt text uses the same item names as the offers.
- **Retired statuses and names.** Current authored actions do not supply Bleed, Sunder, Chilled, Freeze, Petrify, Truesight, Dispel Umbra, bespoke Dive, Veiled, Mirror or old Tether mechanics. Freeze and Petrify branches can still accept legacy values in some forecast or caption code. The old Freeze, Petrify, Chilled and Truesight paintings had no emitted icon hit. The eight unsure rows identify legacy paths or retained saved text whose display was not demonstrated from a migrated save. The Radiance header is explicitly hidden. Glacial Mirror, Quickened Blood, The Frozen Champion and similar names are flagged as names or fiction.
- **Rules and help.** The current battlefield-rule HUD copy and the settings/help copy turned up no cut-entry hit in the checked routes. The Dynamo order is separate authored encounter copy. Source scanning is used for traces such as resolved combat log messages and old save fields. The headless probe verifies the builders and texture resolution. Pointer hit testing, layout, masking and accessibility behavior on a running renderer were outside this audit.

## What the rules-text lint leaves uncovered

- It scans recognized JSON copy and icon registry `label` strings using a small cut vocabulary. It turns `@icon(...)` and patterns into inert markers and checks visible `@term` and `@kw` words. It does not resolve icon paths, compare reused paintings, evaluate face chips or scan painted token rows.
- It can read recognized authored enemy copy fields. It does not walk actual intent actions, generated summaries, `known_summary` fields, move names, ally support routes, marks, Bestiary threat tags or the turn-order builders.
- It scans recognized relic description fields. It does not build interpolated relic panels, expand glossary panels, inspect skill and status chips, build event rewards/receipts or follow Grimoire discovery IDs into their entries. The proper-name mask also exempts matching card, relic and enemy names from vocabulary checks.
- The general vocabulary catches wording such as “dispel”. The dedicated cut-vocabulary regex covers only Expend, Quicken, capitalized Next Attack, Detonate, Shatter Illusion, Truesight, Chilled, Sunder and Frost Armor. It cannot infer cut mechanics from `clear_surface`, `consume_status`, `range_status`, or the behavior of an internal action alias.

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/vrb-02 && python3 tests/test_rules_text_lint.py
python3 tools/godot_task_runner.py --task-id vrb-02 --stream -- godot --headless --path . --script tools/vrb02/probe.gd -- --records > tools/vrb02/.probe-output.log 2>&1
python3 tools/vrb02/build_audit.py tools/vrb02/.probe-output.log
python3 tools/vrb02/build_audit.py --check tools/vrb02/.probe-output.log
```

Run the Godot command without `-- --records` for the human-readable stream of `VRB02 HIT` lines. The extra records include evidence and the rasterized copy of the approved Eclipse SVG used to build the sheet. The temporary log was removed after verification.

Observed result lines

```text
PASS: Rules text lint (16 existing hits)
Hits by rule: sentence_start=1, pronoun=11, hedge=0, semicolon=2, spaced_dash=0, article=0, vocabulary=2, cut_vocabulary=0
VRB02 TOTAL hits=980 surfaces=35
PASS: VRB02 audit rows=908 cut_entries=44 distinct_icons=31 sheet=1600x6817
```

The lint ran three tests and returned `OK`. The Godot command exited 0 without script errors. Godot emitted a macOS CA-certificate enumeration message during headless startup. The verified capture is `tools/vrb02/sheet.png`, a contact sheet assembled from approved in-repo art. The brief specifies headless coverage and this static sheet. There is no windowed command or inspection fixture for this audit.

## Chosen defaults

- Probe-only inputs use the existing event fixture (seed 421), boon seed 421, and a seed 41027 open 9×9 combat fixture. The hero stands at (4, 4) with 24 Health and the representative enemy/tile is at (1, 1). Status and trap amount is 2, and the illustrative keg is 2 Health with 3 damage. The tethered-light tooltip radius is 2.
- The sheet uses a 24 px specimen and a 96 px nearest-neighbor enlargement, a 1600 px canvas width, 15 px repo fonts with medium body weight and neutral audit-only panels. Use IDs wrap to keep the full set of traced routes on each painting’s row.

## Open issues

Player reachability remains unverified for the eight legacy cases in the CSV. Random event outcomes outside the chosen fixture were reviewed by the shared content routes. The audit contains no design placeholders and makes no game, data, test, lint, save or analytics changes.
