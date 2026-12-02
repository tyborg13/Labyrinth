# QA-163 · Demo patch 15 whole-run hunt

Candidate `ff5d818eb` on `codex/qa-163`, compared with patch 14 `4e2d05020`. Six demo runs across five fresh seeds reached four demo end panels and two defeat recaps. Both full-game replays of seed 16302 ended in victory. Two diagnostics appeared only on the candidate. Immediate scene destruction during reward reveal invoked a freed lambda, and fallback Lob Slag submitted a second arc. The staged macOS demo passed the pack audit and release smoke.

## Findings in player encounter order

| Rank | Finding and minimal reproduction | Patch 14 |
| --- | --- | --- |
| 1 | **Full plans still paint an attack compass for a Shocked foe.** Use the turn-1 Slag Mortar with a stored Lob Slag mark and Shock 1. Turn on DETAILS to open every full plan. The production paint query still selects the attack compass. The rest badge cancels the strike, its number is blank, and both red and damage stay absent. Arc Thrall’s Arc Jab and Noctyrax’s Last Eclipse show the same stale attack compass. [Candidate](/private/tmp/labyrinth_codex/qa-163/status-candidate.log) · [Patch 14](/private/tmp/labyrinth_codex/qa-163/status-patch14.log) | Same compass. Patch 14 also retained some cancelled attack numbers. |
| 2 | **An already-active Gust still pushes on a Shocked Herald’s turn.** In `shock.gd`, start Gale Herald’s Call the Wind on the turn-1 open board, let its first push move the hero from `(5, 5)` to `(5, 4)`, then Shock the Herald before Still Air. The next activation displays the active Gust and resolves Block, then moves the hero to `(5, 3)`. Pass reports SAFE for Health. The brief says Shock stops forced movement. A fresh Call the Wind while Shocked produces no Gust or push. [Candidate](/private/tmp/labyrinth_codex/qa-163/status-candidate.log) · [Patch 14](/private/tmp/labyrinth_codex/qa-163/status-patch14.log) | Same push and forecast. |
| 3 | **Freeing the run scene during reward reveal leaves callbacks behind.** Run `departure.gd` with its default fixture, seed 16310, room `(1, -1)`, at the first partial-alpha frame of the reward banner after victory. Immediate scene destruction produced `ERROR: Lambda capture at index 0 was freed. Passed "null" instead.` and `ERROR: Resumed function '_refresh_controller_modal_after_layout()' after await, but class instance is gone. At script: res://scripts/run_scene.gd:3940`. The existing `fel73` reveal-scene-exit check also emitted both. This reproduction directly frees the scene. See the quit and resume table for the player’s Save & Quit path. [Candidate](/private/tmp/labyrinth_codex/qa-163/departure-candidate.log) · [Patch 14](/private/tmp/labyrinth_codex/qa-163/departure-patch14.log) | The controller coroutine and the same four exit RID counts reproduce. The freed-lambda error appeared only on the candidate. |
| 4 | **Fallback Lob Slag submits a second projectile arc.** Run `impact_tail.gd`, seed 83, first Slag Lands after the turn-1 declaration. The probe temporarily disables the cutout action adapter to reach the existing fallback. Patch 15's submitted effect clock drops from `1.0000` to `0.1667` at sample 56 and reaches the end twice. The candidate dispatch calls the Bramble adapter after the Lob adapter on this path. Ground continuity checks still showed Fire at contact and through the dissolve. Native pixels remain pending. [Candidate](/private/tmp/labyrinth_codex/qa-163/impact-tail-candidate.log) · [Patch 14](/private/tmp/labyrinth_codex/qa-163/impact-tail-patch14.log) | One arc, one completion, and no reset with the same fallback. |
| 5 | **The Hourglass Splinter glossary warns about a tall-viewport overflow.** Seed 16302, decision 862, leaving the Section III Scavenger at `(10, -4)` for `(10, 0)`. The treasure reveal logged a `1920×1920` viewport and a row at `y=1964`. Run `relic_hover.gd -- --overflow-geometry` for the matched hover at fixture decision 1. Both retests at the target `1920×1080` printed `overflow=false`. [Campaign](/private/tmp/labyrinth_codex/qa-163/growth-full-16302/seed-016302/godot.log:916) · [Matched candidate](/private/tmp/labyrinth_codex/qa-163/relic-overflow-candidate.log) · [Matched patch 14](/private/tmp/labyrinth_codex/qa-163/relic-overflow-patch14.log) | Same warning on the natural route at decision 822 and on the matched fixture, with the same clean target-size control. |
| 6 | **Noctyrax’s brazier marker requests a missing icon.** Load seed 16310, Section VI, depth 24, and render the starting encounter before any decisions. `_draw_noctyrax_brazier_markers` requests `light`, and `_draw_keyword_icon` emits `ERROR: Missing icon texture: light`. The arena and fight loaded on both complete natural routes. Framebuffer appearance remains open. [Candidate](/private/tmp/labyrinth_codex/qa-163/final-growth_tour-candidate.log) · [Patch 14](/private/tmp/labyrinth_codex/qa-163/final-growth_tour-patch14.log) | Same missing icon at encounter entry. |

The direct macOS demo export, before any player session, exits with `Export failed: Refusing export with stale cel variants: input stamp differs`. The omitted `tools/cel_look.json` override drops `assets/art/enemies/vyraketh.png.grimoire` from staging. The same stamp comparison at each revision gives **3,144 source entries, 3,143 staging entries**, and the same two differing stamps. I used an exact Git archive with the verified cel cache and the export wrapper’s `--project` path. The staged export and smoke completed. [Direct log](/private/tmp/labyrinth_codex/qa-163/export/export.log) · [Candidate stamp](/private/tmp/labyrinth_codex/qa-163/export-stamp-candidate.json) · [Patch 14 stamp](/private/tmp/labyrinth_codex/qa-163/export-stamp-patch14.json)

Lob Slag also suppresses the **declaration** when Shock precedes it, so there are no marks to hold. Both revisions do this. The candidate changes the tooltip to the Shock line. The brief asks setup to resolve and separately describes waiting stored marks. The declaration schedules the attack and does no damage at declaration, so this is an open scope question for the design owner. A stored Lob Slag landing behaved as specified. [Candidate declaration and controls](/private/tmp/labyrinth_codex/qa-163/status-candidate.log)

### Runtime diagnostics

- Patch 14’s natural route also warned on Witchglass Carapace at decision 2201 after leaving `(22, -18)`. The same `1920×1920`, `y=1964` hover with `relic_hover.gd -- --witchglass --overflow-geometry` produced the exact warning on both builds. [Patch 14 route](/private/tmp/labyrinth_codex/qa-163/growth-natural-patch14/seed-016302/godot.log:2315) · [Candidate fixture](/private/tmp/labyrinth_codex/qa-163/witchglass-candidate.log) · [Patch 14 fixture](/private/tmp/labyrinth_codex/qa-163/witchglass-patch14.log)
- Both revisions emit `ERROR: Condition "ret != noErr" is true. Returning: ""` at `get_system_ca_certificates`, `platform/macos/os_macos.mm:1014`, at startup before decision 1. The same diagnostic appeared in the release template. Local scenarios and the pack load proceeded. [Candidate](/private/tmp/labyrinth_codex/qa-163/status-candidate.log:12) · [Patch 14](/private/tmp/labyrinth_codex/qa-163/status-patch14.log:11) · [Release](/private/tmp/labyrinth_codex/qa-163/export-staged/smoke/launch.log:2)
- The focused save probes intentionally make write destinations unusable. The emitted `enemy_round_complete`, `player_activation_finished`, and `explicit_save` persistence errors matched the injection points. Recovery, settling, and one-time loss receipts passed. The explicit free fixture reported 19 dummy texture RIDs, 55 shaped text RIDs, two font RIDs, and six font linked-variation RIDs on both revisions. Successful reward Save & Quit and Continue emitted 25 and 58 for the first two classes, with the same two font counts, on both revisions. The longer injected-failure suite emitted 27 and 70, with the same font counts. [Defeat retries](/private/tmp/labyrinth_codex/qa-163/focused/fel71.log:2275) · [Reward retries](/private/tmp/labyrinth_codex/qa-163/focused/fel73.log:14) · [Teardown pair](/private/tmp/labyrinth_codex/qa-163/departure-patch14.log:18) · [Successful quit exit](/private/tmp/labyrinth_codex/qa-163/reward-quit-candidate.log:16)
- The opening probe’s unpaced fixed-FPS rehearsal exhausted its frame budget in `MenuRunTransition` on both revisions. A paced headless run reached all 22 phases. Two initial death-fixture issues were in the QA setup, a fixture without an Umbra dictionary and a synthetic room missing from the resume map. The corrected tests used a full combat layout and a real checkpoint room. [Unpaced candidate](/private/tmp/labyrinth_codex/qa-163/opening-candidate.log) · [Unpaced patch 14](/private/tmp/labyrinth_codex/qa-163/opening-patch14.log) · [Paced completion](/private/tmp/labyrinth_codex/qa-163/opening-paced.log) · [Corrected death tests](/private/tmp/labyrinth_codex/qa-163/death-retry.log)

## 1. Shock

Normal and Shocked activations used matching production arenas, rosters, tiers, and authored intents. The witness stages the hero in contact for the small Lightning enemies and frees a helper slot in the summon cases. The authored Skybolt cast applied Shock to seven eligible foes, and Zekarion took 8 while keeping Shock at zero. The latest traces include red contact and reach tiles, intent rows, tooltip, compass descriptors, bound outlines, Pass entries, resolver steps and resulting Health. All 76 activation samples matched their scheduled Pass result for Health. The full-plan compass exception is finding 1. Each staged turn starts at turn 1. Follow-up rows replay the next rolled or held intent.

| Unit, seed and depth | Case | Promised | Landed | Errors |
| --- | --- | --- | --- | --- |
| Hero, seed 16311 depth 19 | Arc Jab into next hero turn | The jab is 3 damage and 1 Shock | 24 → 21 Health and Shock 1, then the active hero restriction | None |
| Hero, same opening hand and supplementary cards | Attacks and mixed records | Seven blocked, seven usable with original Card Play budget | Waning Pulse, Whirlwind Slash, Sidestep Slash, Dull Bolt, Pale Spark, Quick Stab and Chain Lock blocked. Patch Up healed 3, Guarded Step moved and gave 5 Block, Brace gave 6 Block, Caltrops placed Rubble, Changing Winds swapped with the Illusion, Shadow Step blinked and drew, and Smelling Salts lifted the restriction. | None |
| Arc Thrall, seed 16311 depth 19 | Arc Bolt / Arc Jab | Normal red tile and −3. Shock suppresses the damage warning and shows SAFE. | 3 damage each normally, none under Shock. Movement still resolved in the out-of-range control. | Finding 1 |
| Storm Capacitor, seed 16311 depth 17 | Charge / Discharge | Charge still showed. The Discharge arc and −6 disappeared under Shock. | Charge rose to 1. Discharge dealt 6 normally, zero while Shocked. The separate reset spent the stored charge in both controls. An authored Skybolt also grounded the Capacitor immediately, taking Charge from 3 to 2 before the next activation. | None |
| Lightning Wisp, seed 16310 depth 2 | Spark Dart, Static Lash and Blinding Arc | Melee/ranged suppressed under Shock. Static Lash still listed Electrified setup. | Spark Dart and Static Lash dealt 2 and 3 in contact, zero under Shock. Movement and the separate surface setup still resolved. | None |
| Storm Cantor, seed 16310 depth 2 | Peal, Broken Rhythm, Lay the Choir, Call the Spark | Peal lost Lightning Storm’s damage row and bound outlines. Separate movement, setup and summon remained. | Peal moved and dealt 4 normally, moved alone while Shocked. Broken Rhythm’s hit was suppressed. Call the Spark added a living Wisp through Shock. | None |
| Zekarion, seed 16310 depth 4 | Skybreak, Storm Claw, Tempest Breath and Call Wisps | Authored Shock immunity. Ordinary attack and bound previews remained active. | Skybolt dealt 8 with zero Shock. Normal contact, ranged, and Lightning Storm beats agreed with the scheduled Pass Health checks. | None |
| Noctyrax, seed 16310 depth 24 | Last Eclipse plus the other authored attacks | Last Eclipse suppressed damage warnings and still described the separate summon. | Normal Last Eclipse dealt 8. Shock skipped the 8 and added a living Acolyte. Night Coil, Void Claw and Starless Breath also suppressed attack delivery. | Findings 1 and 6. |
| Slag Mortar, open-board fixture | Shock, Freeze and Petrify on a stored Lob | Red, damage row and marked-tile tooltip suppressed while held. Next unheld activation showed five marked tiles, 5 centre damage and Fire. | The five marks survived all three skips. Next unheld activation dealt 5 at the centre and laid Fire. Pass and live through hero start agreed, including the separate Fire damage. | Finding 1 |
| Gale Herald, open-board fixture | Fresh Call and already-active Gust | Fresh Call suppressed. Active Gust remained and the Health forecast was SAFE. | Fresh Call did not move the hero. Existing Gust pushed one tile on the Shocked owner’s activation. | Finding 2 |

`QA163 SHOCK COMPLETE rooms=6/6` on both revisions. `SHK-01 WITNESS: 0 failures`. The broader focused group printed `SHK-01 FOCUSED: 44057 checks, 19 failures`, the layout failures already identified in the brief. The rules lint printed `Ran 5 tests in 4.977s`, `OK`, `PASS: Rules text lint (15 existing hits)`, and `VRB02 ENEMY ART PASS intents=137`. [Candidate trace](/private/tmp/labyrinth_codex/qa-163/status-candidate.log) · [Patch 14 trace](/private/tmp/labyrinth_codex/qa-163/status-patch14.log) · [Focused witness](/private/tmp/labyrinth_codex/qa-163/focused/shk01.log) · [Unstaged-position control](/private/tmp/labyrinth_codex/qa-163/shock.log) · [Related suites](/private/tmp/labyrinth_codex/qa-163/focused/shk01-integration.log) · [Rules lint](/private/tmp/labyrinth_codex/qa-163/focused/rules-lint.log)

## 2. Defeat and interrupted saves

The times are headless wall-clock samples. First lethal board submission and fall start matched within the sampled frame in all eight rows below. All began at phase 0 and reached the final pose before a single recap opening, with a further 650 ms observation window. Native contact pose and facing are pending.

| Cause, fixture seed 83 | Phase | Fall duration / hold before recap | Errors |
| --- | --- | --- | --- |
| Crawler melee | Enemy | 662 / 1,525 ms, front, `(3, 6)` | None |
| Lightning Wisp ranged | Enemy | 671 / 1,683 ms, front, `(3, 6)` | None |
| Ember Tick Burst after a hero card kill | Hero | 667 / 383 ms, front, `(3, 6)` | None |
| Fire already on the hero tile | Hero turn start | 662 / 380 ms, front, `(3, 6)` | None |
| Thorn Crown Pact Health cost | Hero card | 669 / 1,041 ms, front, `(3, 6)` | None |
| Deferred Death playback of a real resolved Burst receipt | Enemy presentation adapter | 652 / 1,145 ms, front, `(3, 6)` | None |
| Existing Wind pushes hero into Fire | Enemy | 659 / 915 ms, rear, `(6, 5)` | None |
| Save & Quit, Continue, then lethal Crawler melee | Enemy | 662 / 1,517 ms, front, `(3, 6)` | None |
| Separately staged legacy push into Fire | Enemy | Resolver tile, fall tile and recap tile all `(2, 6)` | None |

The main `fel71` witness exited 0, including `FEL71 continued_checkpoint PASS`, `FEL71 continued_legacy_checkpoint PASS`, and `FEL71 final_pose_draw PASS`. The final run printed `QA163 DEATH COMPLETE cases=8 failures=0`. [Fall timeline](/private/tmp/labyrinth_codex/qa-163/death-final.log) · [Wind and title Continue](/private/tmp/labyrinth_codex/qa-163/death-retry.log) · [Legacy and recovery cases](/private/tmp/labyrinth_codex/qa-163/focused/fel71.log)

| Quit or resume case | Result |
| --- | --- |
| Hero Shock plus stored Lob Slag, actual Save & Quit and Continue | `left=true`, `pressed_continue=true`, `restored=true`, validated save retained Shock 1 on both units, active hero restriction, and all five marks. Resumed Mortar skipped the held landing. |
| Successful Save & Quit during reward reveal | `QA163 REWARD CONTINUE mode=reward cards=3 durable=true same_offer=true` on both revisions. The forced-free callback diagnostic did not appear on this path. [Candidate](/private/tmp/labyrinth_codex/qa-163/reward-quit-candidate.log) · [Patch 14](/private/tmp/labyrinth_codex/qa-163/reward-quit-patch14.log) |
| Failed Save & Quit during reward hold, step race, sliced refresh and reveal tween | Recovered, settled, and durable in all four. Exactly one intro write and a usable reward choice in each. |
| Continue during owned combat checkpoint work | `CONTINUE same_queue=true saved_tail=true`. The other queue witness printed `consumed_in_place=true persisted_tail=true`. The continued lethal slices each reached a recap. |
| Deferred Death and Wind cleanup after a run reset | `BURST cascade finished=true stale_render=false fall=false` and `BURST wind finished=true stale_render=false fall=false`. Replacement scene held its own state. |
| Finalized demo defeat and victory reloads | Chronicle and terminal receipts remained consistent. The terminal post-checks loaded fresh Section I rooms with no repeated fight end. |

`FEL73 CHECKS: 7/7`. The reward-reveal teardown still produced the diagnostics in finding 3. [Lifecycle](/private/tmp/labyrinth_codex/qa-163/focused/fel73.log) · [Shock checkpoint](/private/tmp/labyrinth_codex/qa-163/status-candidate.log) · [Terminal demo receipts](/private/tmp/labyrinth_codex/qa-163/demo-paired/report.md)

## 3. Impact ground and Card Play chips

| Case | Headless result |
| --- | --- |
| Slag lands on empty marks | 5 contact tiles, 38 samples, 0 missing. Incoming Fire and the outgoing Ice transition both submitted. |
| Icefall lands on empty marks | 3 tiles, 40 samples, 0 missing. |
| Lob Slag and Icefall under the hero or other units | Original contact checks each passed with 0 missing. Lethal Lob installed Fire once. Icefall’s skipped-frame path submitted one puff and a landed stamp. |
| Footprint with a lethal Ember Tick Burst | Lob Slag and Icefall each had 68 dissolve samples with 0 missing and correct Burst order. The centre and secondary Mite witnesses passed. |
| Fallback Lob playback | Two arc clocks on the candidate, one on patch 14. See finding 4. |
| Normal hit, Refraction, Meteorfall, Continue | One chip at the credited tile for each receipt. The continued Meteorfall case matched the persisted journal. |
| Ember Tick Burst chain | Two Bursts, one credited tile `(5, 4)`, one chip there. The secondary defeat granted zero Card Plays and showed zero chips. |
| Summoned or concealed enemy, reduced motion, and Pass during a chip | Zero for the summoned enemy, concealed behavior passed, and the lifetime and visibility checks passed. |

`FEL72 CHECK RESULT: PASS failures=0 baseline=false`, `QA163 IMPACT COMPLETE cases=4 failures=0`, and `FEL74 RESULT: PASS (0 failures)`. The additional chain printed `QA163 CHIP CHAIN bursts=2 expected={ (5, 4): 1 } observed=[(5, 4)] matched=true`. [Ground fixture](/private/tmp/labyrinth_codex/qa-163/impact-final.log) · [Ground regression checks](/private/tmp/labyrinth_codex/qa-163/focused/fel72.log) · [Chip checks](/private/tmp/labyrinth_codex/qa-163/focused/fel74.log) · [Burst chain](/private/tmp/labyrinth_codex/qa-163/chip_chain.log)

## 4. Demo runs

| Seed and profile | Configuration | Terminal evidence |
| --- | --- | --- |
| 16301, run 1 | Fresh profile, `--profile-runs 2` | Section I full end panel, recap visible, decision 362. |
| 16301, run 2 | Same profile after Rise Again | Section I full end panel, recap visible, decision 653. Process completed at decision 654. |
| 16302 | Fresh profile, one run | Section I full end panel, recap visible, decision 263. |
| 16303 | Fresh profile, `--defeat-after-hearth` | Hearth reached, defeat recap and links panel, decision 117. |
| 16304 | Fresh profile with reduced motion throughout | Section I full end panel, recap visible, reduced motion true, decision 358. |
| 1 | Title Start on a fresh profile, five first-meeting lines, map intro and all 22 lessons. Same checkpoint continued with normal Health. | Defeat recap before Hearth, decision 29 of the continuation. |

Every campaign used `--demo --no-embrace`. Each ended in Section I. The terminal checks briefly initiated later runs to validate the restart and Chronicle. The runs in the table are the six played to an end. [Paired](/private/tmp/labyrinth_codex/qa-163/demo-paired/report.md) · [Seed 16302](/private/tmp/labyrinth_codex/qa-163/demo-fresh/report.md) · [Defeat](/private/tmp/labyrinth_codex/qa-163/demo-defeat/report.md) · [Reduced motion](/private/tmp/labyrinth_codex/qa-163/demo-reduced/report.md) · [Guided opening](/private/tmp/labyrinth_codex/qa-163/opening-paced.log) · [Same-profile continuation](/private/tmp/labyrinth_codex/qa-163/demo-guided/report.md)

The guided route printed `QA159 OPENING COMPLETE case=guided phases=22`. The other process outcomes were `RUN HUNT: seed=16301 outcome=victory decisions=654`, `RUN HUNT: seed=16302 outcome=victory decisions=263`, `RUN HUNT: seed=16303 outcome=defeat decisions=117`, `RUN HUNT: seed=16304 outcome=victory decisions=358`, and `RUN HUNT: seed=1 outcome=defeat decisions=29`.

The audit covered 3,078 analytics events across the five profiles. All six end outcomes matched, each of 23 combat starts had an end, and there were no duplicate event IDs, idempotency keys, or combat-end receipts in those logs. The guided run included both its tutorial combat and its second combat. Save and reward receipts stayed consistent in the tested cuts. [Analytics audit output](/private/tmp/labyrinth_codex/qa-163/analytics-audit.jsonl)

## 5. Growth

The six-section tour used one production RunScene and seed 16310. QA-160 tooling was absent from this checkout, so it uses the available QA-144 counters. It loaded each section entry and authored dragon encounter, took one normal Pass, then drove the fight to reward using a staged lethal resolver operation. Node counts are from Godot’s object monitor. Trail layers and trail targets use the same census as QA-144. The values below are ordered section entry / dragon entry / dragon exit.

| Section and dragon | Nodes | Trail layers / targets | Tile Burst slots | Self Burst slots | Shot slots |
| --- | --- | --- | --- | --- | --- |
| I, Zekarion | 2,131 / 3,382 / 3,249 | 53 / 50 / 51 | 0 / 0 / 0 | 0 / 0 / 0 | 6 / 6 / 6 |
| II, Tharokh | 2,700 / 3,565 / 3,262 | 53 / 50 / 51 | 0 / 0 / 0 | 0 / 0 / 0 | 6 / 6 / 6 |
| III, Vyraketh | 2,958 / 3,431 / 3,379 | 53 / 50 / 51 | 0 / 0 / 0 | 0 / 0 / 0 | 6 / 6 / 6 |
| IV, Vaeloryx | 3,076 / 3,563 / 3,388 | 53 / 50 / 51 | 0 / 0 / 0 | 0 / 0 / 0 | 6 / 6 / 6 |
| V, Iskaldra | 3,059 / 3,628 / 3,439 | 53 / 50 / 51 | 0 / 0 / 0 | 0 / 0 / 0 | 6 / 6 / 6 |
| VI, Noctyrax | 3,054 / 3,598 / 3,436 | 53 / 50 / 50 | 0 / 0 / 0 | 0 / 0 / 0 | 6 / 6 / 6 |

All 18 headless samples reported zero texture bytes. The native memory totals remain open. Section-entry pools stayed flat, and section-entry nodes leveled off after Section IV in this tour. Dragon exit samples showed 20–30 transient orphans. The next section entry showed zero in every observed transition. This tour measures staged transitions with one Pass per boss. [Tour, `QA163 GROWTH COMPLETE sections=6 failures=0`](/private/tmp/labyrinth_codex/qa-163/final-growth_tour-candidate.log)

The exploratory seed 16301 exhausted the hunt policy’s 400-decision fight budget at decision 541 in the Section I Umbral Snare at `(3, 3)`. Its driver kept choosing legal moves, cards and Passes while pursuing enemies. A separate full run on seed 16302 won after 2,600 decisions and gave natural boundaries for each section. [Seed 16301](/private/tmp/labyrinth_codex/qa-163/growth-full/report.md) · [Seed 16302](/private/tmp/labyrinth_codex/qa-163/growth-full-16302/report.md)

| Section and dragon on seed 16302 | Candidate decisions at entry / pre-fight / post-fight | Candidate nodes at those boundaries | Patch 14 nodes at those boundaries |
| --- | --- | --- | --- |
| I, Vyraketh | 0 / 260 / 317 | 1,968 / 3,465 / 3,350 | 1,968 / 3,465 / 3,344 |
| II, Zekarion | 318 / 646 / 716 | 3,251 / 3,290 / 2,964 | 3,245 / 3,351 / 3,100 |
| III, Tharokh | 717 / 1,021 / 1,110 | 2,840 / 3,427 / 3,022 | 2,984 / 3,581 / 3,179 |
| IV, Vaeloryx | 1,111 / 1,500 / 1,558 | 2,873 / 3,316 / 3,051 | 3,033 / 3,511 / 3,220 |
| V, Iskaldra | 1,559 / 1,931 / 2,022 | 2,942 / 3,283 / 2,963 | 3,071 / 3,892 / 3,610 |
| VI, Noctyrax | 2,023 / 2,507 / 2,599 | 2,808 / 3,386 / 2,942 | 3,444 / 3,899 / 3,681 |

Natural section and dragon boundaries had the same trail, Burst and shot pools as the staged table. Natural texture bytes also read zero. The hunt emitted `tree_nodes grew more than 25% from section 0 to section 5 (1968 -> 2808)` at decision 2023. The Section II entry was the largest entry sample, and every later entry was below it. The matched staged patch 14 tour went from 2,370 to 2,722 entry nodes. The candidate’s matched tour went from 2,131 to 3,054. The node-type replay found 64–66 Viewports in candidate section entries, 65–66 in patch 14, and zero entry orphans on both. On the candidate the largest node-category gains from Section I were Control, Label and TextureRect. Its CombatBoardView-script nodes rose by 100 from Section II to VI in the staged replay. Those staged counts vary with the loaded room and reward layout. The natural patch 14 replay reproduced the warning at decision 2063, with `1968 -> 3444`. The candidate shows a 42.7% rise from the cold first entry, versus 75.0% in the patch 14 replay. The room, reward and UI generation differ across section entries. The two replays reproduced the count threshold with stable measured effect pools. GPU memory and the cause of individual retained nodes remain open. [Natural trace](/private/tmp/labyrinth_codex/qa-163/growth-full-16302/seed-016302/trace.jsonl) · [Patch 14 staged tour](/private/tmp/labyrinth_codex/qa-163/growth-all-patch14.log) · [Candidate node types](/private/tmp/labyrinth_codex/qa-163/growth-types-candidate.log) · [Patch 14 node types](/private/tmp/labyrinth_codex/qa-163/growth-types-patch14.log) · [Patch 14 natural trace](/private/tmp/labyrinth_codex/qa-163/growth-natural-patch14/seed-016302/trace.jsonl)

`RUN HUNT: seed=16302 outcome=victory decisions=2600`. The full run’s 7,201 analytics events included 35 combat starts, 35 matching ends, 35 reward offers, one victory receipt, and zero duplicates across the audited identifiers. The Noctyrax marker error recurred at decision 2507 on this route. Patch 14 won at decision 2444 with 33 matching combat starts and ends, 33 reward offers, one victory receipt, and zero duplicates across 6,409 analytics events. Its Noctyrax marker error occurred at decision 2378. [Analytics](/private/tmp/labyrinth_codex/qa-163/analytics-full.jsonl) · [Noctyrax marker](/private/tmp/labyrinth_codex/qa-163/growth-full-16302/seed-016302/godot.log:2626) · [Patch 14 full route](/private/tmp/labyrinth_codex/qa-163/growth-natural-patch14/seed-016302/godot.log) · [Patch 14 analytics](/private/tmp/labyrinth_codex/qa-163/analytics-full-patch14.jsonl)

## 6. Export

| Check | Result |
| --- | --- |
| Direct `tools/export_game.py`, Steam Demo macOS | Exit 1, `Export failed: Refusing export with stale cel variants: input stamp differs`. Same staging input mismatch demonstrated on patch 14. |
| Staged exact `ff5d818eb` production demo package | `QA163 STAGED EXPORT exit=0` and `CEL_PACK_TEST paths=3144 failures=0`. |
| Production PCK index and class identifier scan | 11,085 entries. 39 data JSONs matched the exact commit. 619 data texture references resolved. 840 compiled scripts and 96 class registrations, with zero unresolved class candidates. |
| Native release runtime, headless | `QA163 EXPORT DATA json=39/39 textures=1350/1350 raw_images=6/6 demo=true`. All included imported textures were loaded, including sheets. |
| Export smoke | `EXPORT_SMOKE_LOADED scripts=837 scenes=9`, `EXPORT_SMOKE RESULT: PASS (81.21 seconds)`, `QA163 RELEASE SMOKE exit=0`. Editor-only scripts and scenes were listed separately. |
| Disk cleanup | The production ZIP, extracted PCK, smoke app and temporary export sources were removed. Logs and inventories remain. |

[Pack index](/private/tmp/labyrinth_codex/qa-163/export-staged/pack-index.json) · [Export log](/private/tmp/labyrinth_codex/qa-163/export-staged/export.log) · [Smoke summary](/private/tmp/labyrinth_codex/qa-163/export-staged.log) · [Release runtime log](/private/tmp/labyrinth_codex/qa-163/export-staged/smoke/launch.log)

## Reproduction commands

The full-route comparison uses `--seed 16302 --no-embrace` with the game’s combat, map and reward handlers. The candidate command is recorded with its output. [Candidate command](/private/tmp/labyrinth_codex/qa-163/growth-full-16302/seed-016302/command.json) · [Baseline launcher](/private/tmp/labyrinth_codex/qa-163/growth-natural-patch14/seed-016302/godot.log:6)

Run from the task worktree. Use a fresh output directory for each repeated campaign, capture or profile. For comparisons, stage the baseline once with `python3 -B tools/qa163/baseline.py /private/tmp/labyrinth_codex/qa-163/baseline`, or use the retained snapshot. Pass its absolute path to both `--project` and Godot’s `--path`. The helper archives tracked patch 14 sources and copies the local import cache for headless asset loads. The archived project has no Git metadata, so the natural patch 14 comparison used the same GDScript driver directly through the task runner. The Python wrapper requires a Git provenance lookup.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-163
out=/private/tmp/labyrinth_codex/qa-163
QA163_OUTPUT="$out/repro-shock" LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id qa-163 --stream -- godot --headless --max-fps 60 --path . --script tools/qa163/shock.gd
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id qa-163 --stream -- godot --headless --max-fps 60 --path . --script tools/qa163/departure.gd
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id qa-163 --stream -- godot --headless --max-fps 60 --path . --script tools/qa163/departure.gd -- --save-quit
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id qa-163 --stream -- godot --headless --max-fps 60 --path . --script tools/qa163/growth_tour.gd -- --section 6
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id qa-163 --stream -- godot --headless --max-fps 60 --path . --script tools/qa163/relic_hover.gd -- --overflow-geometry
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id qa-163 --stream -- godot --headless --max-fps 60 --path . --script tools/qa163/impact_tail.gd
python3 -B tools/qa163/export_candidate.py --output-dir "$out/repro-export"
```

The headless inspection checks both printed `Inspection fixture verified.` The combat manifest includes Patch Up, Guarded Step and Quick Stab. The dragon manifest is the actual depth-4 Zekarion encounter. [Combat manifest](/private/tmp/labyrinth_codex/qa-163/combat-fixture.json) · [Dragon manifest](/private/tmp/labyrinth_codex/qa-163/dragon-fixture.json)

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-163
out=/private/tmp/labyrinth_codex/qa-163
LABYRINTH_CEL_LOOK=off python3 tools/inspection_fixture.py --task-id qa-163 --run-id qa163-combat --manifest "$out/combat-fixture.json" --scenario combat --seed 16310 --hand patch_up,guarded_step,quick_stab
LABYRINTH_CEL_LOOK=off python3 tools/inspection_fixture.py --task-id qa-163 --run-id qa163-dragon --manifest "$out/dragon-fixture.json" --scenario dragon --seed 16310 --dragon-id zekarion --dragon-depth 4
```

## Proof for the design owner

These commands invoke `tools/visual_probe_runner.py` at 1920×1080 and 100% UI scale. Each writes a fresh proof contract, result manifest and PNGs in its specified folder. Native captures are pending because the sandbox has no macOS window-server access.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-163
out=/private/tmp/labyrinth_codex/qa-163
python3 -B tools/qa163/native_proof.py shock --output-dir "$out/windowed-shock"
python3 -B tools/qa163/native_proof.py deaths --output-dir "$out/windowed-deaths"
python3 -B tools/qa163/native_proof.py impacts --output-dir "$out/windowed-impacts"
python3 -B tools/qa163/native_proof.py fallback --output-dir "$out/windowed-fallback"
python3 -B tools/qa163/native_proof.py chips --output-dir "$out/windowed-chips"
python3 -B tools/qa163/native_proof.py opening --output-dir "$out/windowed-opening"
python3 -B tools/qa163/native_proof.py growth --output-dir "$out/windowed-growth"
```

Native pending checks are the Shocked owner’s full-plan glyph, fall pose continuity, visible ground through the dissolve, the fallback Lob arc, chip placement during the real draw, the Noctyrax brazier marker, and GPU texture totals. The proof commands use the Dummy audio driver. Audible overlap remains open.

## Files and defaults

- `shock.gd`, `storm_rooms.gd` and `title_flow.gd` sample the production resolver, presentation queries, and the title checkpoint flow.
- `death_paths.gd` and `departure.gd` stage lethal impacts and reward departure. `impact_coverage.gd`, `impact_tail.gd` and `chip_chain.gd` observe ground, fallback playback and Card Play receipts.
- `campaign.gd`, `growth_tour.gd`, `analytics_audit.py` and `native_proof.py` drive the campaigns, census, analytics checks and renderer handoff. `relic_hover.gd` replays the warning at matched geometry.
- `baseline.py`, `export_candidate.py`, `export_stamp.py`, `pack_audit.py` and `pack_inventory.gd.in` reproduce the baseline and export evidence. All project additions are under `tools/qa163/` and are uncommitted.
- **Chosen defaults.** Fresh seeds 16301–16304, authored opening seed 1, storm scan from seed 16310 for 16 seeds, and fixture seed 83 inherited from the existing death and impact kits. Fixtures stage initiative, contact positions, one open summon slot, masks, low Health for defeat, high Health for exploration and a synthetic Wind or Deferred Death handoff where indicated. The guided run uses game Health. The Storm controls use 99 sight radius, an 8-Health heal gap, a 3-Health test Illusion, 2 prepared Charge, one status turn, and a 16-Health survival floor for the authored Skybolt control. Growth uses 9,999 Health, one actual Pass per boss, 12 layout frames, and a 24-second settle guard. The death witness waits 15 seconds per fixture and watches for 0.65 seconds beyond recap. Capture defaults use the standard viewport, 12-second scene waits, a 90-second startup guard, and a 40-point luma range for validation. These values are confined to QA.
- **Design placeholders.** None.
- **Suite scope.** Focused checks and probes only. `ISOLATION AUDIT: 59 modules` from `--shards 4 --audit-only`. Neither full suite ran. [Audit](/private/tmp/labyrinth_codex/qa-163/python-audit/isolation-audit.md)
