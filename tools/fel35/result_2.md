# fel-35 round 2

Applied the six accepted findings from the `03296d901` review on `codex/fel-35`. The changes are uncommitted.

| Finding | Implementation and proof |
| --- | --- |
| 1. Knockback | The rim gate and checker use the retained body canvas’s z and tree order. During flight, unit rims and the passes above them share the airborne z plane in their existing tree order. The throw probe uses the production displacement path and finds an airborne blocker whose tile paints earlier than the grounded subject’s tile. |
| 2. Lunge | The rim gate measures the rig’s visible sprites and skinned meshes at the existing occupancy scale during attacks, lunges and hit reactions. Idle and breathing use the stable rest masks. A prop-only rim retains its established rest gate. The Crawler probe crosses 30% and then 22% during the same authored clip. |
| 3. Dissolve | The first death submission retires the body’s checker rows and starts the dying subject’s own rim fade. An uncovered rear rim uses the existing fade. The headless probe checks the retirement frame and the submitted shader row count. The native probe also reads the checker pixels. The dotted warning still uses the dissolving foreground body to clip dots. |
| 4. Aim | A body row uses reveal and death opacity. The outline multiplier applies to the rim subject. The focus probe darkens the same foreground body’s RGB and observes unchanged checker alpha. |
| 5. Atlas | Occupied cells narrowed by the existing rim reach determine which body pairs need a row. The atlas requests one update when a contributing pose, texture, material or slot changes. Normal and reduced-motion holds use the same path. The padding probe checks that overlapping texture rectangles can leave the atlas binding empty. |
| 6. Census | The headless replay records submitted bindings. The native census disables the body checker one subject at a time, counts changed framebuffer pixels in the subject’s crop, and verifies the restored framebuffer against its initial readback. A selected subject with no checker pixels fails the probe. |

## Files changed

- `scripts/board_occlusion_alpha.gd` adds live rig occupancy and caches opaque-cell contact.
- `scripts/board_occlusion_silhouettes.gd` handles the unit gate, body ordering, airborne layer placement, death retirement and blocker opacity.
- `scripts/board_occlusion_sources.gd` supplies pose stamps and schedules atlas updates.
- `scripts/board_occlusion_unit_attacks.gd` keeps airborne stencil rows in front of grounded rows.
- `tools/fel35/observation.gd`, `proof.py` and `native.sh` record bindings and run the native checker census.
- `tools/fel35/review.gd`, `review_2.gd`, `review_2.gd.uid`, `review_2_contract.json` and `motion.gd` contain the focused probes and the seven-capture contract.
- `tools/fel35/result_2.md` records the handoff.

## Focused probes

```text
FEL35 R2_THROW blocker_order=paint rim_above_airborne=true dots_above_rim=true
FEL35 R2_LUNGE rise_on=true fall_off=true
FEL35 R2_DISSOLVE blocker_retired_at_frame=0 dissolve_start=0 checker_px_after=0 evidence=shader-count
FEL35 R2_AIM checker_alpha_equal=true
FEL35 R2_ATLAS held_pose_updates_per_120_frames=1
FEL35 R2_ATLAS_PADDING overlap=true binding=false
FEL35 F33_PREVIEW_BASELINE hidden=1
FEL35 F33_FADE_BASELINE uploads=9
FEL35 F33_PREVIEW hidden_before=1 after=0
FEL35 F33_HIT_REST lancer outline_restored=true frames=36
FEL35 F33_FADE texture_uploads_per_fade=9 -> 0
FEL35 F33_PROCEDURAL wrong_px=0
FEL35 F33_DARK_ORIGIN covered_outline_drawn=true
FEL35 F33_FOREGROUND_MOVING dots_on_front_body_px=0
FEL35 F33_HOVER_DIM alpha_floor=0.300 alpha_dots=0.300 equal=true
```

[Round 2 probe log](/private/tmp/labyrinth_codex/fel-35/round2/review2-verified.log) · [Round 1 probe log](/private/tmp/labyrinth_codex/fel-35/round2/review-final.log) · [fel-33 baseline probe log](/private/tmp/labyrinth_codex/fel-35/round2/review-baseline.log)

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-35
proof=/private/tmp/labyrinth_codex/fel-35/round2
run=(python3 tools/godot_task_runner.py --task-id fel-35 --stream -- godot)
export LABYRINTH_CEL_LOOK=all LABYRINTH_OCCLUDER_EDGE=window
FEL35_REVIEW_BASELINE=1 "${run[@]}" --headless --fixed-fps 60 --path ../fel-33 \
  --script "$PWD/tools/fel35/review.gd"
FEL35_PREVIEW_BEFORE=1 FEL35_FADE_BEFORE=9 "${run[@]}" --headless --fixed-fps 60 \
  --path . --script tools/fel35/review.gd
"${run[@]}" --headless --fixed-fps 60 --path . --script tools/fel35/review_2.gd
FEL13_MODE=focused "${run[@]}" --headless --path . --script tools/fel13/session.gd
for script in tools/fel02/focused.gd tools/rd02/focused_checks.gd tests/board_surface_presentation_test.gd tools/fel35/motion.gd; do
  "${run[@]}" --headless --fixed-fps 60 --path . --script "$script"
done
for mode in off window always; do
  FEL26_PARITY=1 FEL26_AUDIT=1 FEL13_FIXTURE=P3 FEL13_MODE=dry FEL13_SIDE=branch LABYRINTH_OCCLUDER_EDGE="$mode" \
    "${run[@]}" --headless --path . --script tools/fel13/session.gd
done
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
"${run[@]}" --headless --path . --script /private/tmp/labyrinth_codex/fel-35/write-sidecars.gd
bash -n tools/fel35/native.sh tools/fel35/headless.sh
tools/fel35/native.sh ../fel-33 "$proof/native-plan" --dry-run
git diff --check
```

## Focused test results

```text
FEL13 FOCUSED PASS checks=42 failures=0
FEL02 FOCUSED PASS checks=122 failures=0
RD02 FOCUSED: PASS (5472 checks, 0 failures)
TEST RESULT: PASS board surface presentation
FEL35 MOTION clip_frames=240 live_frames=12 fade_frames=8 depth=1 self_excluded=1 moving_cover=pass death=pass PASS
FEL26 EDGE off P3 edge_texels=0 PASS
FEL26 EDGE COUNTS 4 expected 6
FEL26 EDGE window P3 edge_texels=3210 FAIL
FEL26 EDGE COUNTS 4 expected 6
FEL26 EDGE always P3 edge_texels=4024 FAIL
FEL35 SIDECARS resources=7 PASS
FEL35 R2 PROOF CONTRACT 7 captures PASS
```

UI identity lint printed `Ran 25 tests in 27.794s` and `OK`. Rules text lint printed `Ran 3 tests in 0.444s`, `OK` and `PASS: Rules text lint (16 existing hits)`. The shell syntax and whitespace checks passed. The FEL13 and FEL02 focused checks also passed after the prop-only gate fix. The existing FEL26 P3 edge count mismatches reproduced in `window` and `always` modes. [Focused logs](/private/tmp/labyrinth_codex/fel-35/round2/)

## Census and timing

The six seed transcripts completed across 350 paired moments and all 29 settled capture setups. The body cases had no missing submitted bindings. The native raster roster contains 111 subject moments across 97 capture frames. `readback=unavailable` marks the missing native evidence. The 29 settled checks here exercised the capture geometry headless.

```text
FEL35 INPUTS mode=headless moments=350 selected=29
FEL35 HIDDEN_UNIT behind=unit before=12 after=unverified unbound=0
FEL35 HIDDEN_UNIT behind=dragon before=2 after=unverified unbound=0
FEL35 HIDDEN_UNIT behind=prop before=0 after=0 evidence=gate
FEL35 HIDDEN_UNIT behind=mixed before=97 after=unverified unbound=0
FEL35 PROP_RIMS unchanged=320 changed=0
FEL35 OUTLINES unchanged=85 changed=0
FEL35 UNCHANGED moments=252 changed=0
FEL35 SAME_REVISION_PHASE_CONTROLS moments=0
FEL35 F33_OUTLINE_REVIEW_CASES 1
FEL35 SETTLED CAPTURES base=29 branch=29 PASS
FEL35 R2_CENSUS restored_by_pixels=0 bindings=127 readback=unavailable
FEL35 FIXTURE key=30005-04-02-player_turn-00 busy=[4, 5, 2] path=/private/tmp/labyrinth_codex/fel-35/round2/verified/branch/4/timing.bin
FEL35 PASS cases=350
FEL35 INPUTS mode=pixels moments=350 selected=97
```

The original fel-33 gate also passed against its recorded fel-31 baseline with the same independent phase controls.

```text
FEL33 HIDDEN_ATTACK cause=unit before=33 after=0 cause=dragon before=38 after=0 PASS
FEL33 PROP_UNCHANGED open_before=76 open_after=76 unit_tile_before=31 unit_tile_after=31 unrestored_before=0 unrestored_after=0 PASS
FEL33 UNCHANGED moments=301 differing=0 PASS
FEL33 REPLAY_PHASE_DIFFERENCES moments=50
FEL33 SAME_REVISION_PHASE_CONTROLS moments=2
FEL33 FIXTURE key=30002-04-03-player_turn-00 windows=6 path=/private/tmp/labyrinth_codex/fel-35/round2/verified/branch/0/max-unit-windows.bin
FEL33 PASS cases=350
```

[Replay log](/private/tmp/labyrinth_codex/fel-35/round2/verified.log) · [Headless capture data and native rosters](/private/tmp/labyrinth_codex/fel-35/round2/verified/) · [fel-33 gate log](/private/tmp/labyrinth_codex/fel-35/round2/fel33.log)

```sh
proof=/private/tmp/labyrinth_codex/fel-35/round2
prior=/private/tmp/labyrinth_codex/fel-35/round1
legacy=/private/tmp/labyrinth_codex/fel-33
FEL35_REUSE_BASELINE="$prior/census" tools/fel35/headless.sh ../fel-33 "$proof/verified"
python3 tools/fel35/proof.py fel33 "$proof/verified" "$legacy/census-verified" "$proof/fel33" \
  --controls "$prior/phase-merged" --baseline-controls "$prior/phase-merged"
mkdir -p "$proof/native-pixel-plan"
FEL35_CENSUS="$proof/verified" python3 tools/fel35/proof.py inputs \
  /private/tmp/labyrinth_codex/fel-30 "$proof/native-pixel-plan" pixels
tools/fel35/perf.sh ../fel-33 "$(cat "$proof/verified/timing-fixture.txt")" "$proof/perf"
```

The first timing run used three interleaved pairs of 600 fixed-rate frames per side on the busiest recorded board. All six idle samples had zero coverage rebuilds.

```text
FEL35 PERF pair=1 board_draw_ms before=26.220 after=26.804 delta=+0.584 idle=0/0
FEL35 PERF pair=2 board_draw_ms before=25.442 after=25.733 delta=+0.291 idle=0/0
FEL35 PERF pair=3 board_draw_ms before=25.014 after=25.047 delta=+0.033 idle=0/0
FEL35 PERF board_draw_ms before=25.442 after=25.733 delta=+0.291 FAIL
```

[First timing log](/private/tmp/labyrinth_codex/fel-35/round2/perf.log) · [First timing samples](/private/tmp/labyrinth_codex/fel-35/round2/perf/)

The isolated repeat used the same fixture and sampling plan. Its paired median passed the +0.10 ms budget. The first run exceeded the budget by 0.191 ms. The absolute frame times varied across runs.

```text
FEL35 PERF pair=1 board_draw_ms before=46.589 after=46.303 delta=-0.286 idle=0/0
FEL35 PERF pair=2 board_draw_ms before=10.801 after=10.685 delta=-0.116 idle=0/0
FEL35 PERF pair=3 board_draw_ms before=10.773 after=10.714 delta=-0.059 idle=0/0
FEL35 PERF board_draw_ms before=10.801 after=10.685 delta=-0.116 PASS
```

[Repeat timing log](/private/tmp/labyrinth_codex/fel-35/round2/perf-repeat.log) · [Repeat timing samples](/private/tmp/labyrinth_codex/fel-35/round2/perf-repeat/)

```sh
proof=/private/tmp/labyrinth_codex/fel-35/round2
tools/fel35/perf.sh ../fel-33 "$(cat "$proof/verified/timing-fixture.txt")" "$proof/perf-repeat"
```

## Python default group

The suite selected 23 of 59 modules and ran 196 tests. The runner cancellation test reproduced the `Child did not start` failure recorded on both fel-33 and the round 1 branch. The suite also reported the read-only Git timing cache.

```text
SELECTED MODULES: 23 of 59
FAIL: test_killing_runner_mid_godot_test_leaves_no_godot_child (test_godot_task_runner.GodotTaskRunnerTests)
AssertionError: False is not true : Child did not start
Ran 196 tests in 89.677s
FAILED (failures=1)
```

[Default group log](/private/tmp/labyrinth_codex/fel-35/round2/python-default.log) · [Isolation audit](/private/tmp/labyrinth_codex/fel-35/round2/python-default/isolation-audit.md) · [Round 1 baseline reproduction](/private/tmp/labyrinth_codex/fel-35/round1/python-runner-base.log)

```sh
proof=/private/tmp/labyrinth_codex/fel-35/round2
export GIT_OPTIONAL_LOCKS=0 GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.fsmonitor GIT_CONFIG_VALUE_0=false
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$proof/python-default"
```

## Proof for the design owner

The sandbox has no macOS window-server access. The following runs produce native readbacks at 1920×1080 and 100% UI scale with `LABYRINTH_CEL_LOOK=all`. The commands write the image paths and a manifest for each take.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-35
proof=/private/tmp/labyrinth_codex/fel-35/round2
tools/fel35/native.sh ../fel-33 "$proof/native-r2" --round2
tools/fel35/native.sh ../fel-33 "$proof/native-r1" --review
FEL35_CENSUS="$proof/verified" tools/fel35/native.sh ../fel-33 "$proof/native-pixels" --pixels
FEL35_CENSUS="$proof/verified" tools/fel35/native.sh ../fel-33 "$proof/native-pairs"
```

- `native-r2/review/` has the throw, lunge, dissolve and aim stills.
- `native-r1/review/` has the round 1 dotted-outline stills.
- `native-pixels/branch-frames/` has the pixel census stills and per-subject `checker_pixels` records.
- `native-pairs/` has baseline-left and branch-right comparisons, 1× and 3× crops, and the four-second `motion/walk.avi`.

## TODO_DESIGN

None.

## Chosen defaults

The focused fixture uses the existing 1920×1080, 60 fps harness and 16-frame settle. It places the rear and front units at (4, 4) and (5, 5). It samples a Warden throw from (3, 4) to (5, 4) in 24 steps. The lunge uses a Cinder Droplet as the subject and samples 16 steps with the production contact fraction of 0.42. Fixture placement searches within 56 board-local pixels in four-pixel increments. The padded-body fixture offsets the spare Crawler by 0.75 of the hidden subject’s padded height. The atlas holds run for 120 frames per motion setting.

## Open issues

The native checker census, review stills and walk clip require the design owner’s windowed runner.
