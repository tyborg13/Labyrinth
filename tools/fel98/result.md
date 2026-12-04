# fel-98 implementation result

Medium-risk board presentation change on `codex/fel-98`, based on `e444c1a8b`. The working-tree changes are uncommitted.

## Acceptance

1. The connector allowlist contains only `shot` and `leap`. The renderer skips a part anchored inside its source's own 2×2 footprint. Removed floor-arrow, radial and footprint chevron builders, connector canvases, tile clipping, and the associated draw submissions.
2. The arc origin, landing, tessellation, palette passes, hidden-source clipping, source alpha, transit masking and contextual transitions use the existing code. The matched census serializes each ordered air batch's commands, vertices, colors, triangle indices, alpha, and arc-host position and compares their SHA-256 hashes. The source groups still invalidate the shared bake when a ground threat changes, which keeps the airborne origin in sync with the source pose. Normal-motion samples include the production fade at its midpoint and end.
3. Visible live single-target attacks omit floor paint independently of their connector. Hidden single-target attacks keep the floor unless their airborne coverage provides an arc. Area, announced and fixed coverage and Pass contacts keep their existing paint rules. The matched census compares floor alphas, owners, per-owner alphas, contours, rule coverage and Lob centers.
4. The purple movement preview stays on the existing input path. The census compares projected movement paths and isolation keys. The interaction probe checks Cudgel Press’s walking preview on Crooked Hall, and capture cases 08 and 13 check the recorded paths.
5. Badges, intent rings and labels, Health forecasts, turn order, tile pulse, saves and analytics use the existing presentation and state paths. The interaction check compares the live badge payload through hover, and the census compares the pulse's floor coverage input.
6. Deleted `threat_connector_floor.gd`, its sidecar and the unused `MELEE_*`, `CHARGE_*`, `RADIAL_*`, `CHEVRON_*` and `GROUND_*` style constants. The travel table change is a header comment. The shared scene-tile publisher in `board_threat_isolation.gd:291` still calls the empty compatibility hook `place_floor`. Removing that call would touch a file outside the unit's ownership.
7. The table below records the changed assertions. The threats-at-rest suite and the full Godot suite contained no floor-connector part-count assertion to replace.

## Files

| Files | Change |
|---|---|
| `scripts/board_threat_connectors.gd`, `threat_connector_style.gd`, `threat_connector_floor.gd` and its UID, `threat_tiles.gd`, `threat_intent_kinds.gd` | Remove floor geometry and separate floor eligibility from connector eligibility. |
| `tools/fel89/connector_probe.gd`, `connector_arc_sweep.gd`, `connector_final_cases.gd`, `connector_review_cases.gd`, `connector_cost_probe.gd` | Replace floor connector assertions and continue testing the retained arcs and draw budget. |
| `tools/fel90/connectors.gd`, `tools/fel93/cost_check.gd`, `tools/fel94/{single_target_check,interaction_check}.gd`, `tools/fel95/{context_check,input_check}.gd` | Update the live census reader and the paint, cost and interaction proofs. |
| `tools/fel98/census.gd`, `compare_census.py`, `frame_cost.gd`, `capture.gd`, the three Godot UIDs, `capture_cases.json`, `capture_contract.json`, `result.md` | Matched census comparison, ranked native capture cases, and handoff. |

### Changed assertions

| Assertion | Base expectation | Result expectation |
|---|---|---|
| fel-89 reference part count and kind | First and second references have Shatterstorm radial parts. The third has a melee part. The sixth has a charge part. | The first three retain their exact Spitter arcs. The sixth has zero parts. The other two reference maps are unchanged. |
| fel-89 focused alpha | The owner of a focused connector receives full alpha, including Iskaldra's radial connector. | The same two Spitter arcs have the same focused and resting alpha. Focusing Iskaldra leaves no connector and keeps the existing enemy selection. |
| fel-89 hidden ground and cache clear | No floor slots for the hidden ground source, and no parts or slots after clearing paint. | No named floor canvases in the live tree, and no parts after clearing paint. |
| fel-89 floor layer order and coverage | Charge spans multiple tile hosts, each behind its tile and before its props. Every visited host exercises the tile-slice plan. | The real scene-tile plan exists, and Charge owns zero parts and zero tile canvases. Arc host depth is asserted as before. |
| fel-89 held Shatterstorm | An erased, changed or legacy intent ID still results in a single self part on the held tiles. | Each held tile keeps its floor paint and the source has zero parts or floor canvases. Held Thornwall keeps the exact shot expectation. |
| fel-89 own-footprint target and fitted sweep | Own-footprint flight resolves to `self`, draws a floor part, and emits no arc. | It resolves to the empty connector kind and emits zero parts, canvases, or arc commands. The sweep skips the same landing positions when sampling arc geometry. |
| fel-89 pushed Kindle Ground | One floor chevron per covered tile, pointing out at the quarter-tile offset, with clipped geometry in each tile canvas. | Each tile keeps its area paint with zero floor canvases. Any surviving part is an arc for a different connected part. |
| fel-89 footprint sweep | Every connected subset at every 2×2 origin submits floor geometry for all five attack travel kinds. | The same five kinds and subsets are visited. Each produces zero parts and zero air commands. |
| fel-89 self-ring sweep | Each surrounding tile draws at least one chevron. Cinder Bloom draws four. | Every location and Cinder Bloom draw zero connectors. |
| fel-89 public overlap | Both the radial source and the Lob Slag source own connectors. | The two reverse-hover owners stay selected. The one connector is Lob Slag's shot to the recorded mark. |
| fel-89 and fel-93 crowded cost | Three arcs, no cached floor slots, and the existing draw and geometry budgets. | Three arcs and zero live floor canvases with the same budgets. |
| fel-89 and fel-93 animated idle | Active floor slots and hero pulse exercise the idle loop, with zero new submissions for both. | Shatterstorm area paint keeps the hero pulse active. There are zero floor canvases or submissions. The existing idle, HUD animation and arc submission assertions remain. |
| fel-90 census connector measurement | Counts both clipped ground cores and airborne cores. | Counts airborne cores and keeps arc centerline and clipping calculations. The archived observations remain read-only. |
| fel-94 single-target replay | Omit a square when a connector shape owns the target. | Omit a square for a visible live attacker or a hidden attack with an arc. All retained parts are airborne, and no floor canvas exists. Area, retained geometry, connector membership and pulse checks still run. |
| fel-94 interaction | Check the floor, raw reverse hover and geometry through focus and visibility changes. | Retain those assertions and additionally require Manacle Pin's arc only, with the walking hover path present and no new projected red square. |
| fel-95 context and input | Check each retained connector's contextual alpha, including a case 05 ground connector for the input witness. | Require airborne parts everywhere. The case 05 input fixture uses an airborne presentation for the same attack actions and cards so the exact pointer, rail, keyboard, fade and playback assertions still exercise an arc. |

## Census and frame cost

The previous native-tape directory was absent. The proof regenerates the 20 ladder tapes and the 12-fight fixture tape from the archived collector revision `a8bb6ea3f9851467ac2fd645bdfdbb65fc7fba01`, with that revision's score calculation and bot policy. Each replay checks archived turn IDs, fight names and depths. The base renderer and current renderer read the same regenerated native Variants. Comparison against the preserved fel-95 output reported `FEL98 ARCHIVED FLOOR PASS turns=1694 changed_rows=0` and `FEL98 ARCHIVED SOURCE FACTS PASS turns=1694 differences=0`. Case 08 uses the exact archived case bundle from the transitions clip.

The first paired run found eight reduced-motion arc samples with stale geometry at `s15-f09-t02`, The Broken Rime. Changes to the ground-threat inputs had triggered a fresh Needle arc bake on the base. The result keeps those source groups in the bake's invalidation inputs, and only dispatches `shot` and `leap` groups to the renderer. The focused base/result trace after the correction reported `FEL98 BROKEN RIME ARC REGRESSION PASS turns=2 traced_contexts=12 differences=0`.

`FEL98 CENSUS PASS tapes=21 turns=1694 contexts=83259 floor_parts=0 arc_differences=0 floor_differences=0 changed_floor_turns=0 path_or_isolation_differences=0`

Zero census rows changed floor paint. There are no differing row IDs to report.

The settled headless frame-cost probe counts nonzero-alpha retained connector triangle-array commands through the board pointer receiver. The counts exclude terrain, UI, and purple path draw commands.

| Recorded board | Rest | Enemy hover | Details |
|---|---:|---|---:|
| Case 02, Bleak Sanctum, four owners on the same tile | 0 → 0 | Skitter Strike 5 → 0. The two lightning wisps and Acolyte each stay at 3. Harrier stays at 0. | 14 → 9 |
| Case 08, Shattered Sanctum | 0 → 0 | Skitter Strike 12 → 0. Lunge 18 → 0. Harrier stays at 0. | 30 → 0 |

Both revisions reported `FEL98 FRAME COST WITNESS PASS cases=2` in `frame-cost-final-{base,result}.log`.

To recompute the summary from the saved task-local logs:

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-98 &&
  python3 tools/fel98/compare_census.py     --base .godot/fel98-proof/base --result .godot/fel98-proof/result-final
```

## Headless proof

Logs are in `.godot/fel98-proof/`. The suite and probe status lines below come from those logs.

| Check | Result |
|---|---|
| fel-89 connector | `FEL89 CONNECTOR PROBE: PASS (0 failures)` |
| fel-89 cost | `FEL89 COST PROBE: PASS` |
| fel-89 arc sweep | `FEL89 D1 GEOMETRY: PASS (0 failures)` |
| fel-93 cost | `FEL93 COST PASS same_commands=true within_triangle_budget=true hover_reused=true` |
| fel-94 single-target | `FEL94 REPLAY TOTAL PASS tapes=21 turns=1694 failures=0` |
| fel-94 interaction | `FEL94 INTERACTION PASS failures=0` |
| fel-95 context | `FEL95 CONTEXT PASS input=seed-08.bin states=50 enemy_foci=92 destinations=308 safe=107 hit=201 failures=0`. The matched census ran the same checks in both motion modes. `FEL95 CONTEXT TOTAL PASS tapes=21 states=1694 enemy_foci=6602 destinations=21828 safe=9098 hit=12730 failures=0`. |
| fel-95 input | `FEL95 INPUT PASS failures=0` |
| fel-78 focused | `FEL78 FOCUSED PASS: 998 checks, 0 failures` |
| Threats at rest | `THREATS AT REST TEST RESULT: PASS (15301 assertions; includes compass suite)` |
| Python default group, serial | `INPUT GROUP default: always run`, `SELECTED MODULES: 25 of 61`, `Ran 202 tests in 178.215s`, `FAILED (failures=2)`. Both failures reproduced against the base. |
| UI identity lint | `Ran 25 tests in 6.575s`, `OK` |
| Rules text lint | `Ran 5 tests in 27.738s`, `OK`, `PASS: Rules text lint (13 existing hits)` |
| New script sidecars | `FEL98 PROSPECTIVE GODOT SIDECARS PASS` |
| Capture semantic dry run | `FEL98 CAPTURE PASS cases=3 scenes=22 view=1920x1080 ui_scale=1.0 dry_run=true` |

## Chosen defaults

- The initial paired replays used four workers per stream. The final result replay and native tape collection each used eight, with an output file per tape. The 900-second runner limit follows the archived collector's allowance for its longest seed.
- The ordinary-motion census uses two half-duration steps of the production tween. The native capture borrows the fel-95 settling margin and its board-region thresholds.
- The case 05 input fixture uses `WITNESS_SHOT_INTENT = "manacle_pin"` as a display-only fixture ID on the focused source. Its actual recorded attack actions, targets and hand stay intact.
- Capture case numbers 13 and 14 extend the archived twelve-case index. All selected movement witnesses are legal one-step destinations in the recorded state.

## Proof for the design owner

- **(a), case 08, Shattered Sanctum.** `s08-f02-t01`, shown as Shuttered Sanctum in the original tape metadata. Same Skitter Strike and Lunge board as the fel-95 clip. The hit is `(5, 1)` and the safe tile is `(3, 1)`.
- **(b), first-ranked mixed case and next clip, case 13, Quiet Spine.** `s01-f06-t01`. Lunge supplies a four-tile purple path and Pelt supplies the sole airborne arc. The one-step hit at `(1, 3)` shows Pelt's arc. The one-step safe destination `(1, 5)` clears it. Fevered Vault and Hollow Hall are reserve mixed witnesses from the census, with more enemies than Quiet Spine.
- **(c), first-ranked self-area case, case 14, The Rime Tyrant's Court.** `fixture-iskaldra-t02`. Iskaldra's Shatterstorm supplies the floor paint with one visible attacker, a one-step hit `(2, 3)` and a one-step safe destination `(1, 2)`. The Hollow Gale is a reserve witness, with additional enemy activity on the corresponding hit/safe turn.
- **(d), dragon own-footprint candidate.** The base census recorded 367 dragon turns and zero airborne parts routed to an own-footprint connector. The synthetic pushed Vyraketh case in fel-89 checks that the marked tiles retain their area paint and lose their chevrons.

The native command writes the 22 named PNGs in `.godot/fel98-proof/window/` and validates the 1920×1080 contract. The probe uses 100% UI scale and covers rest, each visible enemy, hero hover, hit and safe movement, and Details for every selected case.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-98 &&
  LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py tools/fel98/capture.gd \
    --task-id fel-98 --no-headless --display-driver macos --audio-driver Dummy \
    --timeout 90 --expect-size 1920x1080 --proof-contract tools/fel98/capture_contract.json \
    --result-manifest "$PWD/.godot/fel98-proof/window.json" -- \
    --case-numbers 8,13,14 --tapes "$PWD/.godot/fel98-proof/tapes" \
    --output "$PWD/.godot/fel98-proof/window"
```

## Open

- The default Python group reported two failures that also reproduced in the base-focused rerun. The runner cancellation test reported `AssertionError: False is not true : Child did not start`. The glossary test expected “One journey through 6 sections, each ending in a dragon.” and received the 4-section definition. See `python-default.log` and `python-focused-{base,result}.log`. Updating the shared timing cache also returned `[Errno 1] Operation not permitted`.
- Native captures and inspection require the design owner's macOS window session. The dry run wrote no PNGs.
- `tools/fel93/result.md` is absent from the base. The arc origin and cost context came from the preserved fel-94 and fel-95 reports and the fel-93 probe.
- The compatibility hook noted under rule 6 has one caller in a shared file outside this unit's ownership.

No `TODO_DESIGN` placeholders were needed.

## Round 1 · legacy enemy ranged curve

Round 1 is uncommitted on top of `711d978a3`. Quiet Spine case 13 reproduced the thin tan curve beneath Pelt's red dashed arc during enemy hover and Details. The duplicate came from the old enemy intent renderer.

### Acceptance and changed files

1. `scripts/combat_board_view.gd` removes the enemy intent effect builder and the enemy branch of the depth painter. Explicit enemy-owned effects also fail the shared player-preview visibility check. `scripts/board_scene_tile_preparation.gd` supplies only player illusion echoes to `_draw_isolated_arrow`. `scripts/board_preview_redraws.gd` and the board's depth-tile collector no longer reserve an enemy attack's target tile for a curve.
2. The player curve painter, its three polyline passes, and the segmented hand arrow keep their existing rendering and inputs. The player-side caller inventory is below.
3. The same 1,694 native turns are replayed against the round 0 base fingerprints from `e444c1a8b`. The round 1 draw trace compares the curve-enabled round 0 commit with the result. The existing movement path, floor paint, and threat arc inputs stay on their normal code paths.
4. The census records each sampled enemy and context where the old painter supplied a curve and the source had no visible fel-93 arc core. The counts and witnesses are below.
5. The changed test expectations are listed below. Native player pixel comparisons in the ownership probe still run in windowed mode. Its headless mode exercises the same card and echo callers and checks the submitted curve geometry and suppression.

`tools/fel98/{curve_census.gd,curve_draw_capture.gd,curve_instrumentation.py}`, the two script UIDs, and the updated `compare_census.py` supply the matched draw proof. The census instruments a scratch copy of the board script. For each recorded context it dispatches the published scene/effect draw operations or their unsliced depth painter. The capture hook calls `RenderingServer.canvas_item_add_polyline` on a detached CanvasItem RID at each of the old painter's three submissions. Enemy-owner tags in the old effect payload exist only in that scratch copy. The reported draw count treats those three submissions as one curve.

### Player curve callers

| Caller | Preserved path |
|---|---|
| `_draw_ranged_projectile_effect` | The effect overlay's preview ranged and distant force paths, including player ranged, Push/Pull, and Doppelganger-origin previews. The elemental depth-effect entry also calls this helper and already gates it to resolution effects. |
| `_draw_aoe_cast_preview` | Player AoE cast path from the card-preview effect overlay. |
| `_draw_illusion_echo_depth_pass` | The existing echo loop from the former mixed scene depth painter. It uses the original source and target anchors and the same target-tile placement in the unsliced world and scene-tile paths. |
| `_draw_isolated_arrow` | Retained scene-slice path for `illusion_echo_previews`, including the illusion relic's player echoes. It still receives the original echo payload and calls the same anchor and drawing helpers. |

The hand's segmented aim arrow owns player aim through the existing flag. It does not call the board curve painter.

### Changed assertion expectations

| Assertion | Before | Round 1 |
|---|---|---|
| Enemy intent suite, stationary and moving ranged | A stationary enemy's ribbon starts at its tile. A moving enemy's ribbon starts at its preview destination. | Both cases retain their original attack origin, target, path and destination-echo checks. Both publish zero legacy curve operations, and the stationary target allocates zero legacy depth tiles. |
| Enemy intent suite, curve geometry | The enemy-derived payload witnesses the legacy curve samples, apex, widths, opacity, anchors, absence of ribbon body/arrowhead/material, and target depth. | The same geometry assertions witness a player illusion echo. Its retained operation and scene depth are asserted explicitly. |
| Enemy intent suite, redirected and elemental ranged | The old ribbon ends on the resolved actor or terrain target and inherits the enemy element. | The existing forecast target and element assertions remain. Direct, terrain-directed, and elemental enemies publish zero legacy curve operations. |
| Enemy intent native probe | The old curve reaches the planned trap, inherits the Lightning Wisp's element, occupies its target depth, spans the diagonal example, and uses the stationary or post-move origin. | The corresponding projected target, element and origin checks remain. Each witness checks for zero legacy target-depth curve operations. |
| Frame equivalence | The full-redraw command oracle included the old enemy curve when enumerating path and echo commands. | The enemy contributes zero curve commands and its target alone causes zero curve redraw. A player echo still contributes one command on the same destination layer. Selective-vs-full redraw and stale-path assertions remain. |
| FX-32 painter check | Resolution painters are absent and the ranged painter still contains the preview curve call. | The existing assertion remains. The source check additionally rejects both old enemy-only dispatch symbols. |
| Player aim ownership | Acolyte hover retains the legacy curve. The player's hand-arrow preview suppresses a board curve and a positive control shows the curve. | Acolyte hover keeps its dashed threat arc and submits zero legacy curve operations. Player assertions remain. The headless positive controls check player curve geometry, enemy playback suppression, and identical retained/fallback echo points. |

`tools/fel10/inventory.py` inventories the shared player-capable trajectory painter and has no enemy-curve count assertion.

### Census and proof

`FEL98 CENSUS PASS tapes=21 turns=1694 contexts=83259 floor_parts=0 arc_differences=0 floor_differences=0 changed_floor_turns=0 path_or_isolation_differences=0 enemy_curve_draws=0`

`FEL98 LEGACY CURVES draws=6756 without_arc_enemy_states=84 without_arc_enemy_turns=9`

The 84 curve-only samples belong to nine distinct attacker-turns. All nine attackers were visible and classified as shots. Eight were later actions and one was a canceled action. The result removes the legacy curve in all 84 samples. On Quiet Spine, Pelt’s legacy curve went from one to zero during hover and Details in both motion modes. Its dashed arc matched the base.

| Tape | Turn | Unit | Intent | Sampled state |
|---|---|---|---|---|
| `seed-04.bin` | `s04-f01-t01` | Bile Bloomer `enemy_1` | Spore Mark | Enemy focus, reduced motion, later action |
| `seed-05.bin` | `s05-f04-t01` | Rime Spitter `enemy_5` | Needle | Enemy focus, reduced motion, later action |
| `seed-13.bin` | `s13-f03-t01` | Harrier `enemy_3` | Pelt | Enemy focus, reduced motion, canceled action |
| `fixtures.bin` | `fixture-storm_cantor-t06` | Lightning Wisp `enemy_4` | Static Lash | Enemy focus, reduced motion, later action |
| `fixtures.bin` | `fixture-noctyrax-t01` | Veilbound Acolyte `enemy_2` | Veil Needle | Enemy focus, reduced motion, later action |

Logs and per-context draw counts are in `.godot/fel98-proof/round1/`. The same comparator also passed against the immediate pre-removal revision in `census-round0-comparison.log`.

| Check | Observed result |
|---|---|
| Threats at rest | `THREATS AT REST TEST RESULT: PASS (15301 assertions; includes compass suite)` |
| fel-89 connector | `FEL89 CONNECTOR PROBE: PASS (0 failures)` |
| fel-94 interaction | `FEL94 INTERACTION PASS failures=0` |
| fel-95 context | `FEL95 CONTEXT PASS input=seed-01.bin states=128 enemy_foci=245 destinations=584 safe=295 hit=289 failures=0` |
| fel-95 input | `FEL95 INPUT PASS failures=0` |
| Enemy intent preview suite | `FEL98 ENEMY SUITE PASS assertions=44 failures=0` |
| Card drag/play suite through `tools/ux11/focused.gd` | `UX11 FOCUSED ASSERTIONS: 1832`, `TEST RESULT: PASS` |
| Player aim ownership | `PLAYER AIM CURVE OWNERSHIP PROBE: PASS` |
| Frame-equivalence command subsection | `FEL98 PERF-PATHS SUITE PASS assertions=298 failures=0` |
| FX-32 painter check | `FX-32 PAINTER CHECK: PASS (14 checks, 0 failures)` |
| Capture dry run | `FEL98 CAPTURE PASS cases=3 scenes=22 view=1920x1080 ui_scale=1.0 dry_run=true` |
| UI identity lint | `Ran 25 tests in 8.161s`, `OK` |
| Rules text lint | `Ran 5 tests in 13.633s`, `OK`, `PASS: Rules text lint (13 existing hits)` |
| Serial Python default group | `SELECTED MODULES: 25 of 61`, `Ran 202 tests in 128.037s`, `FAILED (failures=2)` |

### Open and chosen defaults

The full performance equivalence harness also ran against the pre-removal source. Both revisions report the `_make_custom_tooltip(String, Dictionary = <default>) -> Object` override signature mismatch in `tests/perf/profiled_combat_board.gd:36` and the same two existing path-routing failures. The edited command-equivalence subsection ran independently from the unchanged reference dependency and passed. The standalone drag harness missed ten pointer/arrow assertions, and the repository's initialized UX11 fixture passed on both revisions.

The serial Python default group reproduced the two round 0 failures. The runner cancellation fixture reports `Child did not start` and the glossary contract expects six sections where the saved copy says four. The shared timing cache remains read-only.

The design owner reruns the case 8, 13 and 14 native capture and clip. The dry run emits no PNGs. Its command and contract are the same as in round 0. The headless player proof also leaves the native pixel comparisons available for a windowed run.

The capture replay uses the existing 21 native tapes with 1,694 turns and the same motion samples, with six scratch workers per revision. The scratch draw auditor uses one detached CanvasItem per sample. No `TODO_DESIGN` placeholders were needed.
