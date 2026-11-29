# QA-152 results

The patch 7 candidate changes are uncommitted. Headless logs and replay artifacts are under `.godot/qa152-proof/`.

## 1. Undo on the first usable frame

FEL-22 commit `752b522a3` moved walk adoption into the playback-ready callback. That callback records the walk and unlocks input before deferred action-dock placement runs. Undo's visibility was refreshed by placement even though availability already read the committed walk and the live input gate. Patch 5 adopted the walk at the end of playback and the qa-151 patch 5 witness already showed Undo at its first live sample.

The movement-meter state refresh now synchronizes Undo in the same call stack as input unlock. Deferred placement still handles geometry. The consecutive-action probe also found a second FEL-22 ordering issue. If Z arrived during trailing playback, Undo changed the history's expected snapshot before settling playback. Settling could refresh the dock while the host still held the post-walk snapshot and discard the remaining history. The button now settles playback with the current history and then takes the undo snapshot.

Seed `151201`, Crawler fixture from qa-151 decision 3. The probe samples the lock edge and every observed locked frame. It presses Z as soon as the second walk becomes usable.

| Check | Patch 6 | Worktree |
| --- | --- | --- |
| Empty history at (4, 4) | hidden, unusable | hidden, unusable |
| First live frame at (4, 5) | hidden, usable | visible, usable |
| Second walk at (4, 6) | hidden, usable | visible, usable |
| First undo back to (4, 5) | hidden, unusable | visible, usable |
| Final undo back to (4, 4) | action did not start | hidden, unusable |

```text
QA152 UNDO first_live_frame visible=false usable=true case=first_walk meter=true tile=(4, 5) expected=true
QA152 UNDO first_live_frame visible=false usable=true case=second_walk meter=true tile=(4, 6) expected=true
QA152 UNDO RESULT: FAIL (4 failures)
```

```text
QA152 UNDO empty_history visible=false usable=false case=empty_history meter=true tile=(4, 4) expected=false
QA152 UNDO locked_hidden=true case=first_walk
QA152 UNDO first_live_frame visible=true usable=true case=first_walk meter=true tile=(4, 5) expected=true
QA152 UNDO locked_hidden=true case=second_walk
QA152 UNDO first_live_frame visible=true usable=true case=second_walk meter=true tile=(4, 6) expected=true
QA152 UNDO locked_hidden=true case=first_undo
QA152 UNDO first_live_frame visible=true usable=true case=first_undo meter=true tile=(4, 5) expected=true
QA152 UNDO locked_hidden=true case=last_undo
QA152 UNDO first_live_frame visible=false usable=false case=last_undo meter=true tile=(4, 4) expected=false
QA152 UNDO RESULT: PASS (0 failures)
```

Logs [patch 6](../../.godot/qa152-proof/undo-patch6.log) and [worktree](../../.godot/qa152-proof/undo-branch.log).

## 2. Exit leak

The shortest reproducer found is the first dossier Continue in seed `151101` at room `(1, 1)`. It uses the six intro clicks and room choice from qa-151 decisions 432–438, resumes the saved dossier, then retires the resumed scene while the opening forecast has a sliced enemy turn pending. The full patch 6 demo pair reproduced both markers at decision 708. A 30-decision prefix and one victory followed by the terminal title reload were clean.

The [verbose attribution run](../../.godot/qa152-proof/attribution.log) matched the resumed scene's `HeroFacingCombat` ID and the pending opening forecast's `CombatEngine.EnemyTurn` and `RandomNumberGenerator` IDs to the objects printed by Godot at exit. The forecast was in its roll phase. The signed IDs printed by GDScript correspond to unsigned IDs `9223373058151032995` for the resumed engine, `9223373265165102135` for the turn and `9223373265181877114` for the RNG. The engine was still live eight frames after its scene was freed. Its planning queries retained their route heap, and the engine retained its three preview memos. The forecast's accepted callback wraps the battlefield-rule callback, which captures the engine.

Godot's verbose exit listed a `GDScriptNativeClass`, `GDScript` instances, the scripted `RefCounted` instances and the RNG. These were the seven named resources in the [untouched patch 6 short replay](../../.godot/qa152-proof/final-replay-patch6/godot.log).

- `scripts/combat_preview_memo.gd`
- `scripts/pass_forecast_statuses.gd`
- `scripts/battlefield_rules/committed.gd`
- `scripts/enemy_route_heap.gd`
- `scripts/enemy_planning_queries.gd`
- `scripts/combat_engine.gd`
- `scripts/hero_facing_combat.gd`

The suspended `OpeningQueryPreparation._prepare_forecast` kept the cursor in a coroutine local across `process_frame`. FEL-27 moved when opening preparation is scheduled on the dossier path. On the reproduced teardown, invalidating the generation left the suspended cursor alive after its scene was gone. The preparation owner now holds the cursor and releases it when committed-hand queries are invalidated, including at teardown and run replacement. Normal completion releases the cursor after building the report from it. Existing generation checks still prevent stale forecasts from publishing.

```text
QA152 LEAK sample=1 retired_objects_live=6 objects=4874
WARNING: ObjectDB instances leaked at exit (run with --verbose for details).
ERROR: 7 resources still in use at exit.
QA152 LEAK markers=2
```

```text
QA152 LEAK teardown turn_pending=true
QA152 LEAK sample=1 retired_objects_live=0 objects=4871
QA152 LEAK replay_complete runs=1
QA152 LEAK markers=0
QA152 LEAK RESULT: PASS
```

```text
QA152 LEAK sample=1 retired_objects_live=0 objects=4874
QA152 LEAK sample=2 retired_objects_live=0 objects=4875
QA152 LEAK sample=3 retired_objects_live=0 objects=4898
QA152 LEAK_GROWTH runs=3 delta=0
QA152 LEAK replay_complete runs=3
QA152 LEAK markers=0
QA152 LEAK RESULT: PASS
```

Each growth cycle retired a fresh run and its resumed scene. The probe confirmed an enemy turn pending at all three resumed-scene teardowns. The live count follows retired preparation, engine, query, heap, memo, turn, and RNG instance IDs. The process-wide ObjectDB count is printed separately and varied across those boundaries.

Logs [short replay](../../.godot/qa152-proof/final-replay-branch/godot.log) and [three-run replay](../../.godot/qa152-proof/final-growth-branch/godot.log).

## Focused checks

| Check | Exact result | Log |
| --- | --- | --- |
| Movement Undo | `MOVEMENT UNDO RESULT: 0 failures` | [movement-undo-test.log](../../.godot/qa152-proof/movement-undo-test.log) |
| Combat HUD buttons | `COMBAT HUD BUTTONS TEST: PASS` | [dock-test.log](../../.godot/qa152-proof/dock-test.log) |
| Run score and Rise Again | `RUN SCORE TEST RESULT: PASS` | [run-score-test.log](../../.godot/qa152-proof/run-score-test.log) |
| Pre-battle semantics | `PRE-BATTLE SEMANTICS TEST: PASS` and `TEST RESULT: PASS` | [pre-battle-test.log](../../.godot/qa152-proof/pre-battle-test.log) |
| UI identity | `Ran 25 tests in 6.797s` and `OK` | [ui-identity.log](../../.godot/qa152-proof/ui-identity.log) |
| Rules text | `PASS: Rules text lint (16 existing hits)` | [rules-text.log](../../.godot/qa152-proof/rules-text.log) |

The movement and run-score test fixtures emit distinct exit diagnostics on both the worktree and patch 6. The movement fixture logs the ObjectDB marker alone. The run-score fixture logs controller-modal await errors, the ObjectDB marker, and one retained resource, `scripts/run_scene.gd`. [Movement patch 6](../../.godot/qa152-proof/movement-undo-patch6.log) · [Run-score patch 6](../../.godot/qa152-proof/run-score-patch6.log).

## Commands

The patch 6 control is a local archive under the ignored `.godot/` folder. The commands below assume an imported task checkout and fresh output directories.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-152
mkdir -p .godot/qa152-patch6
git archive beeec56ef -- addons assets data fonts scenes scripts shaders themes tools tests project.godot export_presets.cfg | tar -xf - -C .godot/qa152-patch6
mkdir -p .godot/qa152-patch6/.godot .godot/qa152-patch6/tools/qa152
cp -cR .godot/imported .godot/global_script_class_cache.cfg .godot/uid_cache.bin .godot/qa152-patch6/.godot/
cp tools/qa152/undo.gd .godot/qa152-patch6/tools/qa152-undo.gd
cp tools/qa152/lifetime.gd .godot/qa152-patch6/tools/qa152/

python3 tools/godot_task_runner.py --project .godot/qa152-patch6 --task-id qa-152 --stream -- godot --headless --fixed-fps 120 --path . --script tools/qa152-undo.gd
python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --fixed-fps 120 --path . --script tools/qa152/undo.gd
python3 tools/qa152/leak.py --project .godot/qa152-patch6 --output-dir .godot/qa152-proof/final-replay-patch6 --expect-markers 2
python3 tools/qa152/leak.py --output-dir .godot/qa152-proof/final-replay-branch
python3 tools/qa152/leak.py --runs 3 --output-dir .godot/qa152-proof/final-growth-branch

python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --path . --script tests/movement_undo_test.gd
python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --path . --script tests/combat_hud_buttons_test.gd
python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --path . --script tests/run_score_test.gd
python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --path . --script tests/pre_battle_semantics_test.gd
python3 tools/godot_task_runner.py --project .godot/qa152-patch6 --task-id qa-152 --stream -- godot --headless --path . --script tests/movement_undo_test.gd
python3 tools/godot_task_runner.py --project .godot/qa152-patch6 --task-id qa-152 --stream -- godot --headless --verbose --path . --script tests/run_score_test.gd
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
```

### Campaign controls and additional replay

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-152
LABYRINTH_CEL_LOOK=off LABYRINTH_DEMO=1 python3 tools/godot_task_runner.py --project .godot/qa152-patch6 --task-id qa-152 --timeout 1150 --stream -- godot --headless --verbose --fixed-fps 120 --path . --script tools/run_hunt.gd -- --seed 151101 --output-dir "$PWD/.godot/qa152-proof/demo-patch6" --no-embrace true --demo true
LABYRINTH_CEL_LOOK=off LABYRINTH_DEMO=1 python3 tools/godot_task_runner.py --project .godot/qa152-patch6 --task-id qa-152 --stream -- godot --headless --verbose --fixed-fps 120 --path . --script tools/run_hunt.gd -- --seed 151101 --output-dir "$PWD/.godot/qa152-proof/leak-patch6-30" --no-embrace true --demo true --stop-after 30
LABYRINTH_CEL_LOOK=off LABYRINTH_DEMO=1 python3 tools/godot_task_runner.py --project .godot/qa152-patch6 --task-id qa-152 --timeout 750 --stream -- godot --headless --verbose --fixed-fps 120 --path . --script tools/run_hunt.gd -- --seed 151101 --output-dir "$PWD/.godot/qa152-proof/leak-patch6-one" --no-embrace true --demo true --profile-runs 1
LABYRINTH_CEL_LOOK=off LABYRINTH_DEMO=1 python3 tools/godot_task_runner.py --task-id qa-152 --timeout 1150 --stream -- godot --headless --verbose --fixed-fps 120 --path . --script tools/run_hunt.gd -- --seed 151101 --output-dir "$PWD/.godot/qa152-proof/demo-branch" --no-embrace true --demo true
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id qa-152 --timeout 2900 --stream -- godot --headless --verbose --fixed-fps 120 --path . --script tools/run_hunt.gd -- --seed 141010 --output-dir "$PWD/.godot/qa152-proof/full-branch" --no-embrace true
```

- Patch 6 demo pair printed `RUN HUNT: seed=151101 outcome=victory decisions=708`, followed by both exit markers. The shorter controls printed `RUN HUNT: seed=151101 outcome=replay_point decisions=30` and `RUN HUNT: seed=151101 outcome=victory decisions=431` with zero markers. [Pair](../../.godot/qa152-proof/demo-patch6.log) · [Prefix](../../.godot/qa152-proof/leak-patch6-30.log) · [One victory](../../.godot/qa152-proof/leak-patch6-one.log).
- The worktree demo pair printed `RUN HUNT: seed=151101 outcome=victory decisions=739` with zero markers. Both runs won. The first used the terminal title reload and the second used Rise Again. Both installed a new Section I run. [Log](../../.godot/qa152-proof/demo-branch.log) · [Summary](../../.godot/qa152-proof/demo-branch/summary.json).
- The worktree full-descent bot diverged from the recorded route early on and printed `RUN HUNT: seed=141010 outcome=fight_limit decisions=537`. It reached the 400-decision limit in the first section's Umbral Snare fight. That exit had zero markers. A full-descent victory on the worktree remains unverified. [Full-descent log](../../.godot/qa152-proof/full-branch.log).

## Proof for the design owner

The native probe is ready for a windowed run at 1920×1080 and 100% UI scale. Windowed proof was unavailable in the sandbox.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-152 && python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy tools/qa152/undo.gd --task-id qa-152 --expect-size 1920x1080 --proof-contract tools/qa152/undo_contract.json --result-manifest .godot/qa152-proof/undo-native.json
```

The probe writes five PNGs to its isolated `user://probes/qa152_undo/` directory and the runner records their absolute paths in the manifest. The captures cover empty history, the two first-live walks, the first-live undo with history left, and the final undo with empty history.

## Files changed

- `scripts/run_scene.gd` synchronizes Undo beside movement-meter state and cancels the opening forecast with committed-hand queries.
- `scripts/movement_undo_button.gd` settles trailing playback before taking the undo snapshot.
- `scripts/opening_query_preparation.gd` owns and releases the pending forecast cursor.
- `tools/qa152/undo.gd` checks input-frame parity and captures the native HUD states.
- `tools/qa152/undo_contract.json` declares the five required captures and uses the existing Undo probe's image regions and thresholds.
- `tools/qa152/lifetime.gd` replays dossier Continue and counts retired objects.
- `tools/qa152/leak.py` invokes the task runner and checks replay completion, retention, and the two engine markers.
- `tools/qa152/result.md` records the implementation and evidence.

## TODO_DESIGN placeholders

None.

## Chosen defaults

- Undo probe uses the qa-151 fixture's 120 FPS headless clock, 4× time scale, 50 stable frames for setup, and 7,200-frame watchdog. Its extra reversible walk goes to `(4, 6)`.
- Lifetime probe uses a fresh dismissed-tutorial profile, the recorded six intro clicks and room `(1, 1)`, and a 1,500-frame watchdog. It inherits the hunt's eight-frame settle, 8× headless time scale, and proof-only 9,999 Health. The wrapper samples one or three runs at 120 FPS.
- Campaign controls use the qa-151 pair and full-descent timeouts. The one-victory control has a 750-second timeout.

## Open issues

The visual captures and full-descent victory replay are pending. The separate movement and run-score test exit diagnostics described above also remain.
