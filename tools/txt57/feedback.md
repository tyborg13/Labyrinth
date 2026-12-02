# txt-57 feedback 1 · Truth batch 3

The original report and transcript are the baseline at `22117e0e5`. The feedback probe reruns every audit group. The event and purchase rules keep their existing amounts.

## Scavenger and Forge

| Iron Cleaver, first Scavenger room with Debt | Before quote | After quote | Charged before and after | Witness |
| --- | --- | --- | --- | --- |
| Depth 0 | 100 | 150 | 150 | `scavenger_prices d0_debttrue` |
| Depth 16 | 110 | 165 | 165 | `scavenger_prices d16_debttrue` |

Both test cases inspect the offer price tag, Buy label, one-Ember shortfall tooltip and disabled Buy state, then fund the displayed amount and transact. Shelf retention now includes the quoted price in its signature so an unchanged affordability flag cannot retain a stale price tag.

Before, an empty Forge pool already showed “Gain 40 Embers.” as plain text and showed the Health loss. The gain now has Ember resource metadata and an exact amount. The choice keeps the Training Sword and uses the fallback result. Depth 0 still costs 3 Health and Depth 20 still costs 4.

- `abandoned_forge/weapon empty_reforge_pool_d0`: `["Gain 40 Embers.","ember",40,"Lose 3 @icon(health).","training_sword",40,3,"The anvil remembers the work, but nothing new comes out of the quench. You sell the scrap for Embers. Your hands come out burnt."]`
- `abandoned_forge/weapon empty_reforge_pool_d20`: `["Gain 40 Embers.","ember",40,"Lose 4 @icon(health).","training_sword",40,4,"The anvil remembers the work, but nothing new comes out of the quench. You sell the scrap for Embers. Your hands come out burnt."]`
- `abandoned_forge/weapon same_rarity`: `["iron_cleaver","common","The anvil remembers the work. A new weapon comes out of the quench. Your hands come out burnt."]`

## Event, omen and gear text

| Owner | Before | After | Witness |
| --- | --- | --- | --- |
| `abandoned_forge/weapon` | The anvil remembers the work. Your weapon comes out of the quench better than it went in. Your hands come out burnt. | The anvil remembers the work. A new weapon comes out of the quench. Your hands come out burnt. | `same_rarity` |
| Forge empty-pool result | Same result as a successful reforge. | The anvil remembers the work, but nothing new comes out of the quench. You sell the scrap for Embers. Your hands come out burnt. | `abandoned_forge/weapon empty_reforge_pool_d0` and `empty_reforge_pool_d20` |
| `whispering_well/drink` | It tastes of iron and cold stone. Your wounds close. The voices do not stop. | It tastes of iron and cold stone, and warmth spreads through you. The voices do not stop. | `full_health` |
| `hoarfrost_spring/bathe` | The cold closes your wounds and settles into your joints. | The cold water bites, then settles into your joints. | `full_health` |
| `drowned_chapel/wash` | The wounds close. The chapel is darker when you look up, and so is everywhere after it. | The water is cold and still. The chapel is darker when you look up, and the dark follows you. | `full_health; deepening_dark duration` |
| `tinkers_cart/trade` | You put yours on the shelf and take the better one. It seems fair, and that worries you. | You put yours on the shelf and take one of the tinker's. It seems fair, and that worries you. | `depth0, depth20` |
| `last_expedition/stay` | You stay until it is over. You leave with nothing in your hands, and you walk faster than you came. | You stay until it is over. You leave with nothing in your hands, and your blood runs quick. | `depth0, depth20; quickened_blood effect` |
| hunted | Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. | Each normal combat starts with 1 more enemy, or its enemies have +20% Health when no enemy fits. | `hunted roster` |
| deepening_dark | The @icon(umbra) is one stage deeper in each combat. | The @icon(umbra) starts each combat 1 stage deeper, up to Heart. | `deepening_dark effect` |
| Gear pickup | Step on it to claim. It crumbles when the fight ends. | Enter this gear's tile to claim it. It crumbles when the fight ends. | `gear_shared pickup` |

The three full-Health event receipts still show 0 Health restored and now carry the revised narratives. Deepening Dark moved Clear to Fringe at creation, preserved Heart, and remained at Fringe on the next turn. The only reader of the stage-delta effect is the combat-start hook. Hunted's normal room gained 1 enemy and its full-room fixture held 5 enemies at 72 Health each from 60. Walking and Blink both claimed the gear.

The brief provided six replacement result lines, one new fallback result line, and two omen descriptions. Those are the supplied copy changes.

## Depth picker

| Depth | Before | After | Witness |
| --- | --- | --- | --- |
| 1 | Guardians stand on more routes. | Guardians stand on more routes. | `depth_01 modifier`, `picker`, `copy_numbers` |
| 2 | Enemies strike harder. | Enemies deal +1 damage. | `depth_02 modifier`, `picker`, `copy_numbers` |
| 3 | Guardians strike harder. | Guardians and their followers deal +2 damage. | `depth_03 modifier`, `picker`, `copy_numbers` |
| 4 | Dragons strike harder. | Dragons deal +2 damage. | `depth_04 modifier`, `picker`, `copy_numbers` |
| 5 | The Ember Hearth restores less. | The Ember Hearth restores 1 less Health. | `depth_05 modifier`, `picker`, `copy_numbers` |
| 6 | You begin each run wounded. | You begin each run at 85% Health. | `depth_06 modifier`, `picker`, `copy_numbers` |
| 7 | Enemies are hardier. | Enemies have +10% Health. | `depth_07 modifier`, `picker`, `copy_numbers` |
| 8 | Guardians are hardier. | Guardians and their followers have +10% Health. | `depth_08 modifier`, `picker`, `copy_numbers` |
| 9 | Dragons are hardier. | Dragons have +8% Health. | `depth_09 modifier`, `picker`, `copy_numbers` |
| 10 | You begin each run Hunted. | You begin each run Hunted. | `depth_10 modifier`, `picker`, `copy_numbers` |
| 11 | The Umbra presses closer. | From Section II, your sight through the Umbra reaches 1 tile less. | `depth_11 modifier`, `picker`, `copy_numbers` |
| 12 | Rare spells are offered less often. | Rare spells are offered less often. | `depth_12 modifier`, `picker`, `copy_numbers` |
| 13 | Dragons yield fewer Embers. | Dragons give 25% fewer Embers. | `depth_13 modifier`, `picker`, `copy_numbers` |
| 14 | Your body is frailer. | You begin each run with 2 less max Health. | `depth_14 modifier`, `picker`, `copy_numbers` |
| 15 | Events demand more. | Events cost +1 Health, +1 max Health and +25% Embers. | `depth_15 modifier`, `picker`, `copy_numbers` |
| 16 | The Scavenger charges more. | The Scavenger's wares cost +10%. | `depth_16 modifier`, `picker`, `copy_numbers` |
| 17 | Enemies act sooner. | Enemies act sooner. | `depth_17 modifier`, `picker`, `copy_numbers` |
| 18 | Fatigue bites deeper. | Fatigue costs +1 Health. | `depth_18 modifier`, `picker`, `copy_numbers` |
| 19 | Guardians bring another follower. | Guardians bring another follower. | `depth_19 modifier`, `picker`, `copy_numbers` |
| 20 | Noctyrax wakes enraged. | Noctyrax has +25% Health and deals +2 damage. | `depth_20 modifier`, `picker`, `copy_numbers` |

The picker reads the catalog text directly. The probe compares digits in each displayed line with its modifier data, and derives the Section II marker from the zero-based section threshold.

- Depth 12 held. The full-pool Rare share falls from 8/29 to 7/26. The enhanced reward's Rare-or-higher fallback uses the same rarity function without Common, so its Rare share rises from 8/19 to 7/14. See `depth_12 enhanced_reward_floor` and `run_engine.gd:2641`.
- Depth 17 held. The engine reduces base initiative by 1. The intent still costs 4, and a late crawler that skips its action reschedules at the same 4-Time floor. See `depth_17 turn_floor`.
- Depth 19 held. The original audit probe's capped-roster control adds a Rime Whelp candidate, then the cap trims it and the final roster stays at 5. That control uses a synthetic already-full Guardian roster. See `depth_19 modifier`.
- The Hearth grants 6 Health before Depth 5 and 5 at Depth 5. At Depth 16 the 25-Ember ware costs 30 and the separate 50-Ember purge fee stays at 50. Fatigue costs 2, 3, 4 over the first three reshuffles before Depth 18 and 3, 4, 5 at Depth 18.

## Grimoire and skill findings

| Entry | Before | Added copy | Witness |
| --- | --- | --- | --- |
| Shock | No turn-start skill line. | Thunderhead and Stormwall do nothing on a turn you start Shocked. | `thunderhead activation`, `stormwall activation`, `stormwall status_gates` |
| Umbra Depth | No page. | Each Umbra Depth keeps the lines of every Depth below it. | `depth_20 picker` and cumulative modifier reads |
| Umbra Depth | No page. | Lines for enemies don't cover Guardians, their followers or dragons, which have their own lines. | `depth_02 modifier`, `depth_03 modifier`, `depth_04 modifier` |
| Umbra Depth | No page. | Health bonuses round up, and Ember costs round up to a multiple of 5. | `depth_07 modifier`, `depth_09 modifier`, `depth_15 modifier`, `depth_16 modifier` |
| Umbra Depth | No page. | Clear rooms and the Eclipse keep their sight. | `depth_11 modifier` |

- The Stormwall audit fixture previously created the battle with Stormwall already learned. Its opening hook had already pushed the enemy before the test applied Shock. The corrected case injects the rank after creation, then compares the two branches. The normal case moves the enemy to (6, 4) and the Shock branch leaves it at (5, 4). The status cases also cover Freeze and Petrify.
- The Illusion line was held. Mirror Feint places the first Illusion at (5, 3), then uses (6, 4) when (5, 3) is occupied. Waxen Effigy also selects among free tiles. Direct card targets and Hall of Mirrors filter occupied tiles, and both Blink-origin creators and Afterimage skip a duplicate Illusion at the origin. Glassway Compass exchanges positions with an existing Illusion. See `illusion mirror_feint_redirect` and `afterimage compass_swap`.
- Firestorm's skipped tile is the interior wall at (5, 3) on the 10×10 fixture. It is in bounds and impassable. Firestorm copy remains unchanged. See `firestorm death_spread`.
- The summoned-enemy Grimoire line was held. A summoned Guardian follower is classified as Guardian first and takes the Guardian Health and damage modifiers. See `depth_19 summoned_guardian_bonus`.
- The minimum-Time Grimoire line was held with the Depth 17 rewrite. The live scheduler floors the combined delay at 4 while the intent cost can be 0.
- `TODO_DESIGN_umbra_depth_icon` records that the Depth picker has no icon to reuse. The Grimoire uses its existing fallback book icon.
- The rules lint recognizes the exact owner-approved cumulative Depth sentence in this entry. The baseline file and the general pronoun and vocabulary checks stay intact.

## Proof for the design owner

Run the capture bundle at 1920×1080 and 100% UI scale from the worktree.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/txt-57 && python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy --task-id txt-57 --expect-size 1920x1080 --proof-contract tools/txt57/capture_feedback_contract.json tools/txt57/capture_feedback.gd
```

Output is under `user://txt57-truth-batch-3` in the visual runner's isolated home. The bundle captures the picker, both Debt quotes, the Forge preview and result, and all three Grimoire pages. The capture probe's headless geometry flags some multiline Depth rows extending past the existing 30 px pitch. Inspect the Depth 20 image before landing the copy.

Chosen proof defaults are seed 57, a one-Ember shop shortfall, reduced-motion views, and the existing audit's combat board and Health fixtures.

## Headless verification

```text
TXT57 PROBE DONE 596 cases
TXT57 SCAVENGER SUITE 5848 checks, 0 failures
TXT57 GRIMOIRE SUITE 33 checks, 0 failures
Event rules suite: 0 failures
Event preview equals result: 37500 choices; 50 seeds × 3 depths × fresh/exhausted; 4650 substitutions
Event preview matrix suite: 0 failures
Event feedback suite: 0 failures
Event view fit: 332 pages, 45 events × fresh/rich states
Event view suite: 0 failures
GLOSSARY TEST RESULT: PASS (5794 checks, 0 failures)
TXT57 CAPTURE SURFACES 0 failures
Ran 25 tests in 4.921s
OK
PASS: Rules text lint (13 existing hits)
Ran 200 tests in 28.231s
FAILED (failures=1)
INPUT GROUP TIME default: 24 modules; 82.276 module-seconds; 28.035s maximum attributed shard work
```

The sole final Python default-group failure was the tracked-sidecar check. It reads the Git index and flagged eight audit scripts from the existing commit. The eight corresponding sidecars and two new probe sidecars are present in the uncommitted worktree. The sandbox keeps Git metadata read-only.

## Feedback 2

At 1920×1080, the panel is 860 px at Depth 1 and 1328 px at Depth 20. The headless check measured every row at every selection from Depth 1 through Depth 20. All fit on a single row at the existing font size. Selected Depths 11 and 15 use some spare width from the other column so the NEW badge fits under the 1360 px cap. The gap stays 40 px and the panel, title, score and footer stay centered.

| Owner | Previous line | Shipped line | Probe evidence |
| --- | --- | --- | --- |
| Depth 11 | From Section II, your sight through the Umbra reaches 1 tile less. | From Section II, your sight in the Umbra reaches 1 tile less. | `modifier [4,3,4,4]` measures before Section II, after the reduction, in Clear rooms and in the Eclipse. |
| Depth 12 | Rare spells are offered less often. | Epic and Legendary spells are offered less often. | Epic and Legendary shares fall from 6/29 to 4/26 and 5/29 to 3/26 in the full pool, and from 6/19 to 4/14 and 5/19 to 3/14 in the enhanced pool. |
| Depth 19 | Guardians bring another follower. | Guardians bring 1 more follower when one fits. | `follower_space [3,2]` counts enemies with room and with the placement blocked, starting from two. |
| Umbra Depth | Summon line absent. | Summoned enemies other than a Guardian's followers gain no Depth bonuses. | `summons_and_icon` finds five body lines and the `umbra` icon. The ordinary summon has 41 Health and +0 damage. `summoned_guardian_bonus` reports 46 Health and +2 damage for the Guardian follower. |

Depth 17 still reads “Enemies act sooner.” The minimum-Time and Illusion lines remain out. The approved `umbra` icon resolves `TODO_DESIGN_umbra_depth_icon`.

Use the native command above for both picker images. Depth 20 is `01_depth_picker.png` and Depth 1 is `01_depth_picker_depth_1.png`. The other seven captures remain in the same bundle. The headless capture probe verified the fixtures and geometry.

```text
TXT57 CASE depth_01 picker_base_width 860.0
TXT57 DEPTH 20 PANEL WIDTH 1328.0
TXT57 PROBE DONE 90 cases
New Descent headless probe validation: 0 failures
TXT57 CAPTURE SURFACES 0 failures
PASS: Rules text lint (13 existing hits)
Ran 25 tests in 4.381s
OK
Ran 200 tests in 27.971s
OK
```

The Python default group ran after all ten Godot sidecars were present in the index. It passed all 200 tests. The runner could not update its optional timing cache in the read-only shared Git metadata.
