# drr-08 round 1 · Review fixes

Reviewed baseline `4a9285410`. Changes remain uncommitted on `codex/drr-08`.

## Decisions and implementation

1. Vaeloryx’s gait now uses the source-space travel cached with each segment’s
   frame count. The live board recomputes endpoints for the camera projection.
   The zoom proof runs the production movement method for one front-facing tile
   in the verified depth-4 room and injects one wheel notch through its viewport.
2. Removed the CPU rest’s front density output record. The existing check treats
   an absent record as requiring a native rebake. Staging the front invalidates
   that record again. `native_rebake.sh` takes a fresh validated windowed capture,
   records only the front against the full rig’s paint digest, then updates the
   catalog, shadow, portrait and derivative receipts. `adopt_native.sh` forwards
   older callers to the same command.
3. The maintained silhouette probe compares production to v03. Headless mode
   checks the loaded rigs’ bind-pose alpha and v03’s copied rear rest against
   the shipped rear baseline. Native mode still compares the posed canvas and
   checks the shipped rear’s exact renderer readback.
4. Removed the historical attachment repair from the editable v03 closure. The
   current mesh recipe assigns a 0.001 neck influence to the 21 fully body-bound
   vertices in the requested band. The remaining weights, all clip curves, the
   bind pose and painted assets carry forward. The original fork provenance
   still records the v02 source digest.
5. Regenerated Vaeloryx’s density summary rows and production-file list from the
   registry. All other sections retain their prior text.

The shared art-gate classification and portrait-window work remain with drr-10.
The team-rim work remains with fel-36.

## Proof receipts

```text
DRR08 ZOOM_WALK notches=1 cycles_per_tile_before=2 after=2 max_phase_jump=0.066667
DRR08 LIVE WALK support_samples=33 max_plant_drift=0.000136 travel_per_cycle=38.021286 stride=24.333623
DRR08 DENSITY vaeloryx front state=pending_native check=rebake_required
DRR08 NECK_WEIGHTS vertices=357 on_neck=357 on_body_only=0
DRR08 REPORT missing=0
VAELORYX FEEDBACK ASSET PROBE: PASS (headless rest alpha, v03 and shipped rests)
DRR08 REST DRY RUN PASS views=1
DRR08 SHADOW DRY RUN PASS entries=1
DRR08 PORTRAIT VERIFY PASS focus=(73, 191)
DRR08 NATIVE REBAKE DRY RUN PASS (rig, shadow extraction and staged portrait)
DRR08 KEEP pixels_and_clips=unchanged neck_vertices_adjusted=21
```

The verified fixture is at depth 4 in room `4,0`. Zoom changed from 1.0 to
1.1 at 30% of the 30-frame tile. The normal phase advance is 2/30.
[Zoom log](../../output/drr08/round1/zoom_walk_final.log) ·
[Zoom receipt](../../output/drr08/round1/zoom_walk.json) ·
[Regular walk](../../output/drr08/round1/walk.log) ·
[Fixture](../../output/drr08/round1/fixture.json)

The density check exited 1 with the expected pending-native diagnostic.
`rest rebake needed: assets/units/vaeloryx_cutout/front/rest.png: no rebake record; run --record-rests after native rebake`.
The neck witness regenerated the production mesh from the current case recipe.

| Focused check | Result |
| --- | --- |
| Cutout geometry | `DRR08 PASS clips=9`. `DRR08 REAR unchanged=true differing_frames=0`. [Log](../../output/drr08/round1/geometry.log) |
| Editable preview | `CUTOUT_WORKFLOW_EDITABLE_CHECK: PASS (1082 loaded pose samples; pixel parity requires native rendering)`. [Log](../../output/drr08/round1/preview.log) |
| Cutout Python tests | `Ran 16 tests in 15.553s` and `OK`. [Log](../../output/drr08/round1/case_tests.log) |
| Focused Godot | `DRR08 FOCUSED GODOT FAIL failures=1` with the existing drr-03 Iskaldra lore assertion. [Log](../../output/drr08/round1/focused.log) |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 161.778s`, `FAILED (failures=4)`. Approved-content pack creation hit its 30 s timeout, two program-runner cases hit their 15 s timeouts, and the Godot-runner child-start check timed out. [Log](../../output/drr08/round1/python-default.log) |
| Approved-content module rerun | `Ran 1 test in 33.151s` and `FAILED (failures=1)`. Pack creation again hit the module's 30 s watchdog. [Log](../../output/drr08/round1/test_approved_content_manifest-retry.log) |
| Program-runner module rerun | `Ran 42 tests in 116.605s` and `FAILED (failures=1)`. Both original failure/timeout subcases passed. The separate log-order case hit its 15 s watchdog. [Log](../../output/drr08/round1/test_program_suite_runner-retry.log) |
| Godot-runner module rerun | `Ran 15 tests in 16.611s` and `FAILED (failures=1)`. The child-start check again reported `Child did not start`. [Log](../../output/drr08/round1/test_godot_task_runner-retry.log) |
| Standalone package smoke | Pack creation and packaged runtime each printed `APPROVED CONTENT SMOKE: PASS` within the runner’s normal 300 s limit. The Python module’s 30 s watchdog remains in effect. [Create](../../output/drr08/round1/pack-create.log) · [Load](../../output/drr08/round1/pack-load.log) |
| Density, recipe, and inventory | [Receipt](../../output/drr08/round1/verify.log) |
| Silhouette and adoption | [Silhouette](../../output/drr08/round1/silhouette_final.log) · [Dry-run log](../../output/drr08/round1/native_dry.log) |

## Reproduce headlessly

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-08
mkdir -p output/drr08/round1
python3 tools/inspection_fixture.py --task-id drr-08 --run-id drr08-round1-walk --manifest "$PWD/output/drr08/round1/fixture.json" --scenario dragon --dragon-id vaeloryx --dragon-depth 4 --dragon-case encounter
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-08 --stream -- godot --headless --fixed-fps 60 --path . --script tools/drr08/zoom_walk.gd -- --dry-run --take walk_front --fixture '/private/tmp/labyrinth-godot-home/drr08-round1-walk/Library/Application Support/Escape the Umbra Parallel drr08-round1-walk' --take-result "$PWD/output/drr08/round1/zoom_walk.json"
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-08 --stream -- godot --headless --fixed-fps 60 --path . --script tools/drr08/fight.gd -- --dry-run --take walk_front --fixture '/private/tmp/labyrinth-godot-home/drr08-round1-walk/Library/Application Support/Escape the Umbra Parallel drr08-round1-walk' --take-result "$PWD/output/drr08/round1/walk.json"
python3 tools/drr08/stage_assets.py repin
PYTHONDONTWRITEBYTECODE=1 python3 tools/drr08/verify_round1.py --update-report
tools/drr08/native_rebake.sh --dry-run
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-08 --stream -- godot --headless --path . --script tests/vaeloryx_feedback_asset_probe.gd
tools/drr08/headless.sh /Users/borgerding/workspace/Labyrinth.worktrees/drr-03 "$PWD/output/drr08/round1/geometry" "$PWD/output/drr08/fight-final/branch/rest_front/take.json"
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-08 --stream -- godot --headless --path . --script tools/cutout_pipeline/preview.gd -- --case "$PWD/experiments/cutouts/vaeloryx/v03/cutout.json" --check-only
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-08 --stream -- godot --headless --path . --script tools/drr08/focused.gd
python3 -m unittest tests.test_cutout_workflow.CutoutWorkflowTests
LABYRINTH_TASK_ID=drr-08 LABYRINTH_CEL_LOOK=off GIT_OPTIONAL_LOCKS=0 python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$PWD/output/drr08/round1/python-default"
LABYRINTH_TASK_ID=drr-08 LABYRINTH_CEL_LOOK=off python3 -m unittest -v tests.test_approved_content_manifest
LABYRINTH_TASK_ID=drr-08 LABYRINTH_CEL_LOOK=off python3 -m unittest -v tests.test_program_suite_runner
LABYRINTH_TASK_ID=drr-08 LABYRINTH_CEL_LOOK=off python3 -m unittest -v tests.test_godot_task_runner
```

The standalone package check ran the two existing smoke stages with a
temporary output directory and the runner’s standard timeout.

```sh
drr_pack_dir=$(mktemp -d "$PWD/output/drr08/round1/package.XXXXXX")
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-08 --stream -- godot --headless --path . --script tests/helpers/approved_content_smoke.gd -- --pack "$drr_pack_dir/approved.pck"
printf 'config_version=5\n' > "$drr_pack_dir/project.godot"
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-08 --stream --project "$drr_pack_dir" -- godot --headless --path "$drr_pack_dir" --main-pack "$drr_pack_dir/approved.pck" --script res://tests/helpers/approved_content_smoke.gd
```

The default group also reported a denied optional timing-cache write under the
shared Git metadata. The focused Godot failure matches the previous drr-03
receipt, `Grimoire preserves the approved lore: enemy:iskaldra`.

## Dev Mac

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-08 && tools/drr08/native_rebake.sh
```

The launcher writes its capture manifest to `output/drr08/adoption/rests.json`.
The round-1 native capture remains pending.

## Files changed

- `scripts/run_scene.gd`
- `assets/units/vaeloryx_cutout/front.json` and `tests/approved_asset_pins.json`
- `experiments/cutouts/vaeloryx/v03/{cutout.json,baseline.sha256.json,layouts/front.json}`
  and the removal of `repair_attachments.py`
- `spec/assets/board_pixel_density/{outputs.json,report.md}`
- `tests/vaeloryx_feedback_asset_probe.gd`
- `tools/drr08/{adopt_native.sh,native_rebake.sh,stage_assets.py,build_case.py,verify_round1.py,zoom_walk.gd,zoom_walk.gd.uid,result_1.md}`
