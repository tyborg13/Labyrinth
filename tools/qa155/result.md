# qa-155 render checks

Implemented on `codex/qa-155` at release base `54403a00f`. All changes are uncommitted. The unit changes test and proof files only.

## Acceptance

1. The [draw observer](../../tests/helpers/board_projection_draw_observer.gd) now accepts and forwards `multiplier: PixelContactShadow = null` on both overrides, matching grd-08 (`4cb295221`). The original projection test compiles and passes.
2. The legacy assertion is in [FEL33 motion](../fel33/motion.gd#L58), a separate probe from the projection test. It reproduced with `action ink=1.0 coverage_build_delta=0`. Commit `b74481d01` (fel-35 r1) removed effect-metadata suppression and made the [live renderer clip](../../scripts/board_occlusion_unit_attacks.gd#L315) decisive. The board [presents the Warden motion](../../scripts/combat_board_view.gd#L1495) and [invalidates coverage when a motion changes the pose set](../../scripts/board_occlusion_silhouettes.gd#L328). A real clip gave `action ink=0.0 coverage_build_delta=1`. The counter measures the whole [coverage sync](../../scripts/board_occlusion_silhouettes.gd#L373). The [prop checker retains a matching mask signature](../../scripts/board_occlusion_silhouettes.gd#L1299), and fel-43 commit `28768e793` added reuse from the mask history when the signature changes. The owned [FEL33 action probe](fel33_action.gd) replaces the legacy assertion for this task. It observes the Warden checker disappear and return while two visible pillar checker canvases, their parents, materials, mask textures and grid bindings remain the same. The historical probe file is outside the unit’s ownership.
3. [FEL02](../fel02/focused.gd) checks the shader’s bound `fill_count`, selects the same uniform or texture path as the shader, validates the data shape, and retains the opacity, alpha-multiplier and mask-retention checks. [FEL13](../fel13/focused.gd) verifies the bound path flag against the larger of the subject and blocker counts, then validates the selected data and reads the pillar reveal multiplier. Both call the production binders in cases at `UNIFORM_ROWS` and `UNIFORM_ROWS + 1`.
4. In a scratch project under `.godot/qa155-scratch/mutation`, both production binders were changed from `<= UNIFORM_ROWS` to `< UNIFORM_ROWS`. This sent exactly 16 rows through the wrong path. Both focused programs exited 1 with the specific cutoff diagnostic shown below. The live worktree's product files were untouched.

## Headless commands

Run from the task worktree. Logs are in `/private/tmp/labyrinth_codex/qa-155/`. The Python runner also wrote its summary and shard logs to `/private/tmp/labyrinth_codex/qa-155/python-default/`.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-155
python3 tools/godot_task_runner.py --task-id qa-155 --stream -- godot --headless --fixed-fps 60 --path . --script tests/combat_board_projection_test.gd
python3 tools/godot_task_runner.py --task-id qa-155 --stream -- godot --headless --fixed-fps 60 --path . --script tools/fel02/focused.gd
python3 tools/godot_task_runner.py --task-id qa-155 --stream -- godot --headless --path . --script tools/fel02/focused.gd
FEL13_MODE=focused python3 tools/godot_task_runner.py --task-id qa-155 --stream -- godot --headless --fixed-fps 60 --path . --script tools/fel13/session.gd
python3 tools/godot_task_runner.py --task-id qa-155 --stream -- godot --headless --fixed-fps 60 --path . --script tools/fel33/motion.gd
python3 tools/godot_task_runner.py --task-id qa-155 --stream -- godot --headless --fixed-fps 60 --path . --script "$PWD/.godot/qa155-scratch/fel33_effect_only.gd"
python3 tools/godot_task_runner.py --task-id qa-155 --stream -- godot --headless --fixed-fps 60 --path . --script "$PWD/.godot/qa155-scratch/fel33_real_clip.gd"
python3 tools/godot_task_runner.py --task-id qa-155 --stream -- godot --headless --fixed-fps 60 --path . --script tools/qa155/fel33_action.gd
python3 tests/test_godot_sidecars.py
python3 tests/test_rules_text_lint.py
python3 tools/run_python_suite.py --shards 4 --changed-since 54403a00f --output-dir /private/tmp/labyrinth_codex/qa-155/python-default
```

| Check | Observed result |
| --- | --- |
| Projection | `COMBAT BOARD PROJECTION TEST: PASS` |
| FEL02, fixed 60 fps | `FEL02 FOCUSED PASS checks=137 failures=0` |
| FEL02, real time | `FEL02 FOCUSED PASS checks=137 failures=0` |
| FEL13 | `FEL13 FOCUSED PASS checks=50 failures=0` |
| Legacy FEL33 motion | `ERROR: FEL33 MOTION effect-only action must hide the actor without rebuilding the prop checker` |
| Legacy effect diagnostic | `QA155 FEL33 action ink=1.0 coverage_build_delta=0` |
| Real clip diagnostic | `QA155 FEL33 action ink=0.0 coverage_build_delta=1` |
| FEL33 action successor | `QA155 FEL33 ACTION PASS actor_hidden=1 actor_restored=1 prop_checkers_retained=2` |
| Godot sidecars | `Ran 19 tests in 5.884s` / `OK` |
| Rules text | `Ran 3 tests in 0.087s` / `OK` / `PASS: Rules text lint (16 existing hits)` |
| Python default group | `INPUT GROUP default: always run` / `SELECTED MODULES: 23 of 59` / `Ran 196 tests in 28.045s` / `OK` |

The new probe’s Godot-generated UID was also checked by adding the unstaged probe and sidecar to the repository sidecar inventory in memory. Both proof contracts loaded and accepted the required filenames and dimensions using fixture metadata.

### Negative control

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-155
python3 tools/godot_task_runner.py --task-id qa-155 --stream -- godot --headless --fixed-fps 60 --path .godot/qa155-scratch/mutation --script res://tools/fel02/focused.gd
FEL13_MODE=focused python3 tools/godot_task_runner.py --task-id qa-155 --stream -- godot --headless --fixed-fps 60 --path .godot/qa155-scratch/mutation --script res://tools/fel13/session.gd
```

```text
FEL02 cutoff binds fill_objects_values for 16 rows
FEL02 cutoff preserves all 16 rim opacity rows
FEL02 FOCUSED FAIL checks=137 failures=2
FEL13 ASSERT checker selects the correct path for 16 factor rows
FEL13 FOCUSED FAIL checks=50 failures=1
```

## Proof for the design owner

These real-renderer commands require a macOS window server. Capture manifests record absolute PNG paths from each isolated `user://` directory. Projection writes to `user://probes/combat_board_projection/`. FEL33 writes `action-before.png`, `action-during.png` and `action-after.png` to `user://probes/qa155_fel33_action/`. Both contracts require all three captures at 1920×1080. The scripts use 100% scale. The unit has no playable save fixture.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-155 && \
  python3 tools/visual_probe_runner.py --task-id qa-155 --no-headless --display-driver macos --audio-driver Dummy \
    --expect-size 1920x1080 --proof-contract tools/qa155/projection_proof.json \
    --result-manifest /private/tmp/labyrinth_codex/qa-155/projection-native.json tests/combat_board_projection_test.gd
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-155 && \
  python3 tools/visual_probe_runner.py --task-id qa-155 --no-headless --display-driver macos --audio-driver Dummy \
    --expect-size 1920x1080 --proof-contract tools/qa155/fel33_action_proof.json \
    --result-manifest /private/tmp/labyrinth_codex/qa-155/fel33-action-native.json tools/qa155/fel33_action.gd
```

## Chosen defaults

- The inherited FEL33 board fixture gains a pillar at `CHECKER_PILLAR_TILE = (4, 3)`. The probe samples `ACTION_PHASE = 0.5` after `ACTION_SETTLE_FRAMES = 2` and caps native capture at `NATIVE_CAPTURE_FPS = 60`.
- Synthetic FEL02 opacity rows increase from `1 / count` to `1`. The FEL13 cutoff fixture repeats the real pillar blocker and reads the last column at each width.

## Noticed

- FEL13 reports `ERROR: Missing icon texture: light` while drawing the release [Noctyrax brazier marker](../../scripts/combat_board_view.gd#L7160). The focused run exits 0. The icon diagnostic also appears in the scratch run.
- Godot logs a macOS system CA lookup diagnostic in this sandbox. The Python suite passed and reported that it could not update the learned timing cache inside the read-only Git directory.

## Open issues

There are no `TODO_DESIGN` placeholders. Native capture and visual inspection remain with the design owner.
