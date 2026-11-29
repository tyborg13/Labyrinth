# qa-153 verification

## Round 0

The headless comparison used the same probe files and Godot 4.6.1 on the release snapshot `162b95345` and the task worktree. All four release probes returned 1 and all four task probes returned 0. The design owner verified all four windowed captures on `679032a18`.

## 1. Hollow Mimic Retaliate

- Cause. The inner status layout cache omitted the unit's Retaliate state.
- Fix. Add the existing `retaliate` dictionary to `_source_inputs()`.
- Proof. Submit the real Echo action snapshots to the board and read the cached badge. Seed the granted state on a fresh board and submit the real enemy turn-start clear. This measures grant and clear independently.

```text
QA153 CASE1 FAIL resolver=[0, 3, 0] prepared=0->0 seeded_clear=3->3
QA153 CASE1 PASS resolver=[0, 3, 0] prepared=0->3 seeded_clear=3->0
```

## 2. Glacial Mirror Reflect

- Cause. HUD layout and its submission trigger projected Light Expose alone from the enemy threat previews.
- Fix. Include per-enemy `reflect_return_damage` in the same projection used for exact source equality, rebuild and repaint.
- Proof. With all enemy intents open, hover legal movement destinations `(3, 4)` and `(3, 1)` and read the casting mirror's projected damage and prepared row.

```text
QA153 CASE2 FAIL projected=4->0 prepared=4->4
QA153 CASE2 PASS projected=4->0 prepared=4->0
```

## 3. Quick Stab in the Draw pile

- Cause. The retained card display context and pile definition signature omitted `guardian_braziers`.
- Fix. Add `guardian_braziers` to `CardDisplayState.FIELDS`.
- Proof. In Last Light seed 83, move to `(3, 7)` and resolve Wick Shade 1's Snuff on brazier 2. Reopen the Draw pile after Snuff and check the visible rows of the same pooled Quick Stab widget.

```text
QA153 CASE3 FAIL producer=Pierce 6 -> Melee 6 draw=Melee 6 -> Melee 6 pooled=true key_changed=false
QA153 CASE3 PASS producer=Pierce 6 -> Melee 6 draw=Pierce 6 -> Melee 6 pooled=true key_changed=true
```

## 4. Crawler repeat pip during Frost Nova drag

- Cause. The targetless drag's post-play summary could replace the committed-rest Pass marks for the same combat revision.
- Fix. Return false from `_pass_preview_source_is_rest()` during an active drag-play forecast.
- Proof. Use the real drag handlers to enter and leave the board. The simulated Frost Nova removes the Crawler from the drag forecast. The living Crawler's committed danger and repeat pip remain valid throughout the drag.

```text
QA153 CASE4 FAIL disc[danger,repeats,cancelled,threat]=[true, 2, false, true] -> [true, 0, false, true] -> [true, 2, false, true] drag_activations=0 rest_kept=false
QA153 CASE4 PASS disc[danger,repeats,cancelled,threat]=[true, 2, false, true] -> [true, 2, false, true] -> [true, 2, false, true] drag_activations=0 rest_kept=true
```

## Headless commands

The baseline was exported with `git archive 162b95345` to `/private/tmp/labyrinth_codex/qa-153/base`. Its imported assets, class and UID caches were copied from the prepared worktree at the same revision. The probes were byte-compared across both copies. The baseline snapshot was removed after verification. Logs and benchmark JSON are in `/private/tmp/labyrinth_codex/qa-153/logs/`.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-153
qa_base=/private/tmp/labyrinth_codex/qa-153/base
for qa_case in 1 2 3 4; do
  python3 tools/godot_task_runner.py --task-id qa-153 --project "$qa_base" --stream -- godot --headless --path "$qa_base" --script "tools/qa153/case${qa_case}.gd"
  python3 tools/godot_task_runner.py --task-id qa-153 --stream -- godot --headless --path . --script "tools/qa153/case${qa_case}.gd"
done
for qa_project in "$qa_base" . "$qa_base" .; do
  python3 tools/godot_task_runner.py --task-id qa-153 --project "$qa_project" --stream -- godot --headless --path "$qa_project" --script tests/status_plates_performance_probe.gd -- --perf
done
for qa_suite in board_status_plates_test card_display_overrides_test pass_preview_probe; do
  python3 tools/godot_task_runner.py --task-id qa-153 --stream -- godot --headless --path . --script "tests/$qa_suite.gd"
done
python3 tools/godot_task_runner.py --task-id qa-153 --project "$qa_base" --stream -- godot --headless --path "$qa_base" --script tests/card_display_overrides_test.gd
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
```

## HUD draw cost

| Run order | Revision | Samples | p50 (µs) | p95 (µs) |
| --- | --- | ---: | ---: | ---: |
| 1 | Release | 200 | 2546 | 3178 |
| 2 | Task | 200 | 1032 | 1197 |
| 3 | Release | 200 | 2626 | 3508 |
| 4 | Task | 200 | 2605 | 3404 |
| 5 | Round 1 task | 200 | 1090 | 1667 |

Each run exited 0 with `STATUS PERFORMANCE PROBE RESULT: PASS` and `STATUS MOVEMENT PROBE RESULT: PASS`. The round 1 draw sample was within the range of the two round 0 branch runs. Run-to-run variation limits conclusions about speed.

## Focused results

- `BOARD STATUS PLATES TEST RESULT: PASS (28624 assertions; 0 failures)`
- `CARD DISPLAY OVERRIDES TEST RESULT: PASS (16744 checks, 0 failures)` on both revisions.
- Pass forecast printed `PASS PREVIEW CAPTURES: skipped (headless)` and `TEST RESULT: PASS`.
- UI identity lint printed `Ran 25 tests in 4.131s` and `OK`.
- Rules text lint printed `Ran 3 tests in 0.049s`, `OK` and `PASS: Rules text lint (16 existing hits)`.
- The visual runner's contract validator accepted both documented paths at 1920×1080 for each case using synthetic image metadata.

## Round 0 files and changed lines

| File | Lines |
| --- | --- |
| `scripts/board_status_layout_cache.gd` | 287 |
| `scripts/combat_board_view.gd` | 3888–3889, 3902, 4043, 10783, 10786–10789, 10823 |
| `scripts/card_display_state.gd` | 11 |
| `scripts/run_scene.gd` | 15095 |
| `tools/qa153/probe.gd` | 1–90 |
| `tools/qa153/case1.gd` | 1–63 |
| `tools/qa153/case2.gd` | 1–50 |
| `tools/qa153/case3.gd` | 1–70 |
| `tools/qa153/case4.gd` | 1–68 |
| `tools/qa153/case1.json`, `case2.json`, `case3.json`, `case4.json` | 1–8 each |
| `tools/qa153/result.md` | Initial report |

## TODO_DESIGN placeholders

None.

## Chosen defaults

- The shared proof harness waits `SETTLE_FRAMES = 8` after scene transitions. It pins reduced motion, always-visible board health, mute audio and a windowed 1920×1080 viewport at 100% UI scale for the proof. Test profile, saves and captures are task-local.
- Encounter IDs, tiles, seeds, draw contents, Crawler Health and the off-board drag coordinate follow the diagnosis fixtures. The probes declare these as fixture inputs and use the existing game definitions and resolvers.

## Proof for the design owner

Round 0 windowed proof passed in the design owner's macOS session. These commands reproduce the four pairs of captures at the reference size.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-153 && for qa_case in 1 2 3 4; do
  python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy "tools/qa153/case${qa_case}.gd" --task-id qa-153 --expect-size 1920x1080 --proof-contract "tools/qa153/case${qa_case}.json"
done
```

Each run prints an absolute capture path under its isolated home. The table lists paths relative to `user://probes/qa153/`.

| Case | Captures |
| --- | --- |
| 1 | `case1-granted.png`, `case1-cleared.png` |
| 2 | `case2-reflect.png`, `case2-cleared.png` |
| 3 | `case3-lit.png`, `case3-snuffed.png` |
| 4 | `case4-rest.png`, `case4-drag.png` |

## Open issues

- Godot reported the macOS certificate lookup diagnostic on both revisions. The card display suite reported an exit-time resource warning on both revisions, and the release's Case 3 probe reported the same warning.

## Round 1

Round 1 is uncommitted on `codex/qa-153` at `679032a18`.

### 5. Slagmaster Lob Slag

- Cause. The HUD layout key omitted resolved Lob action rows. Raising an Outcrop can change the second cross without changing the Slagmaster's intent or order badge.
- Fix. Include the existing Lob row resolver's exact tokens for each expanded Lob intent. Compare the previous layout's tokens with the refreshed layout's tokens to queue a HUD redraw. The tokens include the cross diagrams, resolved damage, surface information and tooltip copy.
- Proof. With Show All Enemy Intents active, play Raise Stone at `(7, 7)` through the card-press, tile-hover and tile-click handlers. The probe verifies the player-owned Outcrop, equal order badges and the live and prepared cross counts after the stage resubmits.

```text
QA153 CASE5 FAIL live=2->1 prepared=2->2 order_unchanged=true raised_outcrop=true expanded=true
QA153 CASE5 PASS live=2->1 prepared=2->1 order_unchanged=true raised_outcrop=true expanded=true
```

The HUD layout source also includes `enemy_stagger_limits` from `threats_at_rest`. The existing `threats_at_rest` submission change already requests layout and redraw work.

### Round 1 checks

- Cases 1–4 repeated their earlier `PASS` lines on the task branch. Case 5 exited 1 on `162b95345` and 0 with the fix. The release snapshot was byte-checked and removed after verification.
- `BOARD STATUS PLATES TEST RESULT: PASS (28624 assertions; 0 failures)`
- `CARD DISPLAY OVERRIDES TEST RESULT: PASS (16744 checks, 0 failures)`
- Pass forecast printed `PASS PREVIEW CAPTURES: skipped (headless)` and `TEST RESULT: PASS`.
- UI identity lint printed `Ran 25 tests in 4.234s` and `OK`.
- Rules text lint printed `Ran 3 tests in 0.057s`, `OK` and `PASS: Rules text lint (16 existing hits)`.
- `QA153 CASE5 CAPTURE CONTRACT PASS (2 named paths at 1920x1080)` using synthetic image metadata.
- `git diff --check` exited 0.

The macOS certificate diagnostic and card display suite exit-time resource warning recurred. Round 1 logs and the benchmark JSON are in `/private/tmp/labyrinth_codex/qa-153/round1-logs/`.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-153
qa_base=/private/tmp/labyrinth_codex/qa-153/base-round1
python3 tools/godot_task_runner.py --task-id qa-153 --project "$qa_base" --stream -- godot --headless --path "$qa_base" --script tools/qa153/case5.gd
for qa_case in 1 2 3 4 5; do
  python3 tools/godot_task_runner.py --task-id qa-153 --stream -- godot --headless --path . --script "tools/qa153/case${qa_case}.gd"
done
for qa_suite in board_status_plates_test card_display_overrides_test pass_preview_probe; do
  python3 tools/godot_task_runner.py --task-id qa-153 --stream -- godot --headless --path . --script "tests/$qa_suite.gd"
done
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
python3 tools/godot_task_runner.py --task-id qa-153 --stream -- godot --headless --path . --script tests/status_plates_performance_probe.gd -- --perf
git diff --check
```

### Round 1 files and changed lines

| File | Lines |
| --- | --- |
| `scripts/combat_board_view.gd` | 3889, 4044–4045, 10794–10804, 10810, 10838, 10841–10842 |
| `tools/qa153/case5.gd` | 1–87 |
| `tools/qa153/case5.json` | 1–8 |
| `tools/qa153/result.md` | 3–5, 81, 83, 94, 108, 121, 141–207 |

### Chosen defaults

Case 5 reuses the review fixture's run seed `84301`, barrage side `1`, enemy queue delay `13` and `0.3` seconds of stage settling. The queue delay keeps both order-badge snapshots equal. The probe inherits the round 0 capture settings. There are no `TODO_DESIGN` placeholders.

### Case 5 windowed proof

The design owner verified both captures on `ed9eb4f7b`. The contract expects `user://probes/qa153/case5-before.png` and `user://probes/qa153/case5-after.png` at 1920×1080 and 100% UI scale.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-153 && python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy tools/qa153/case5.gd --task-id qa-153 --expect-size 1920x1080 --proof-contract tools/qa153/case5.json
```

## Round 2

Round 2 is uncommitted on `codex/qa-153` at `ed9eb4f7b`. The native Case 5 pair shows the missing-texture square to the left of Lob Slag's damage value.

- `lob_mark` uses the Ranged icon for its damage token. The resolved value, neutral tone and detail tooltip remain intact.
- `meteor_marks` uses Ranged for its printed damage and retains the Cinder Marks copy merge.
- Damaging `convert_surface` chooses its delivery through `CardArea.attack_type(action)` and falls back to Ranged. The generic `aoe` action already routes its intermediate damage token through `CardArea.tokens` before returning its row. The surface-bonus path uses the same normalization. `lob_mark` returns its completed row earlier, which exposed the retired icon directly.
- The board reports `Missing icon texture: <key>` once per key per Godot process and preserves the existing fallback rectangles and tooltip registration. A temporary diagnostic drew two synthetic missing keys on two boards and observed exactly one log per key.

### Icon sweep

The sweep uses the same keyword texture inventory and loader as the board. It checks the nested token output for enemy, Guardian, dragon and summon intents and card actions, including Guardian overrides, card keyword variants and legacy starters. It exercises enemy options and card damage projection options. Pattern and text tokens take their dedicated paint paths.

```text
QA153 ICON_SWEEP MISS key=aoe source=slag_mortar/lob_slag#0 action=lob_mark
QA153 ICON_SWEEP misses=1 actions=757
QA153 ICON_SWEEP misses=0 actions=757
QA153 MISSING ICON DEDUP PASS (one log per key across two boards)
```

The release sweep exited 1. The branch sweep exited 0. There are no `TODO_DESIGN_icon_<key>` entries.

### Round 2 checks

- Cases 1–5 passed headless and repeated their earlier result lines.
- `QA153 METEORFALL PASS resting=true details=true ranged_damage=true`
- Tooltip consistency ran through `FLURRY RETIREMENT TEST RESULT: PASS (8653 checks, 0 failures)`.
- `THREATS AT REST TEST RESULT: PASS (15731 assertions; includes compass suite)`
- `card_mechanics_surfaces_suite.gd: 255 checks, 0 failures`
- `MRK01 MARKED TEST: PASS (69 checks, 0 failures)`
- Icon identity policy printed `Ran 10 tests in 11.755s` and `OK`.
- UI identity lint printed `Ran 25 tests in 47.956s` and `OK`.
- Rules text lint printed `Ran 3 tests in 1.258s`, `OK` and `PASS: Rules text lint (16 existing hits)`.
- `git diff --check` exited 0.

The requested suites emitted zero `Missing icon texture` diagnostics. The separate logger check emits two intentional synthetic errors.

The surface-suite wrapper printed `TRN-01 RULES RESULT: FAIL (2253 checks, 4 failures)`. All four failures came from the Worldspine feedback suite. They reproduced in isolation on release `162b95345`, which printed `TRN-01 RULES RESULT: FAIL (14 checks, 4 failures)`. The failures concern the Tick's lethal pulse and resulting player loss in live play and Pass, plus the two cast orders for Rite of the Mountain and Worldspine. The exit-time resource warning in threats at rest and the macOS certificate diagnostic also appeared. Logs are in `/private/tmp/labyrinth_codex/qa-153/round2-logs/`.

### Round 2 commands

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-153
qa_base=/private/tmp/labyrinth_codex/qa-153/base-round2
python3 tools/godot_task_runner.py --task-id qa-153 --project "$qa_base" --stream -- godot --headless --path "$qa_base" --script tools/qa153/icon_sweep.gd
python3 tools/godot_task_runner.py --task-id qa-153 --stream -- godot --headless --path . --script tools/qa153/icon_sweep.gd
for qa_case in 1 2 3 4 5; do
  python3 tools/godot_task_runner.py --task-id qa-153 --stream -- godot --headless --path . --script "tools/qa153/case${qa_case}.gd"
done
python3 tools/godot_task_runner.py --task-id qa-153 --stream -- godot --headless --path . --script tools/qa153/meteorfall_probe.gd
for qa_suite in flurry_retirement_test threats_at_rest_test worldspine_rules_test mrk01_marked_test; do
  python3 tools/godot_task_runner.py --task-id qa-153 --stream -- godot --headless --path . --script "tests/$qa_suite.gd"
done
python3 tools/godot_task_runner.py --task-id qa-153 --project "$qa_base" --stream -- godot --headless --path "$qa_base" --script tests/worldspine_rules_test.gd -- --feedback-only
python3 tests/test_icon_identity_policy.py
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
git diff --check
```

The temporary release copy came from `git archive 162b95345`. Its production sources and the identical sweep script were byte-checked before the copy was removed.

### Round 2 files and changed lines

| File | Lines |
| --- | --- |
| `scripts/action_icon_library.gd` | 1317, 1485–1486, 1507 |
| `scripts/combat_board_view.gd` | 755, 12444–12446 |
| `tools/qa153/icon_sweep.gd` | 1–110 |
| `tools/qa153/meteorfall_probe.gd` | 1–37 |
| `tools/qa153/meteorfall_probe.json` | 1–7 |
| `tools/qa153/result.md` | 203, 208–295 |

### Chosen defaults

The sweep uses a neutral card display state. Summon previews use the authored arrival count and exercise the positive Card Play forecast option. The Meteorfall capture uses the existing depth-4 Vyraketh inspection defaults and the inherited QA153 frame settings.

### Proof for the design owner

The existing Case 5 contract expects `case5-before.png` and `case5-after.png`. The Meteorfall probe loads Vyraketh's production encounter at depth 4 through the existing dragon inspection builder, keeps the game at rest, and enables Details. Its contract expects `meteorfall-at-rest.png`. All three are under `user://probes/qa153/` in the runners' isolated homes at 1920×1080 and 100% UI scale. The runners print the absolute paths.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-153 && python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy tools/qa153/case5.gd --task-id qa-153 --expect-size 1920x1080 --proof-contract tools/qa153/case5.json
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-153 && python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy tools/qa153/meteorfall_probe.gd --task-id qa-153 --expect-size 1920x1080 --proof-contract tools/qa153/meteorfall_probe.json
```

The capture contracts passed validation with synthetic image metadata. The round 2 renderer captures await the design owner's window-server session.
