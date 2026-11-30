# fel-35 · Unit occlusion rims

Implementation is uncommitted on `codex/fel-35`, based on `3733d417c`.

| Decision | Implementation |
| --- | --- |
| 1. Which units | The existing 30% on and 22% off gates apply to the union of later prop and body rest masks. The live checker uses only later body entries. It excludes the subject by actor key and never samples HUD. |
| 2. What shows | The existing x-ray material takes live body alpha as another source for the same checker grid. Props and bodies share one fill and one rim. The occluding body is drawn by its original painter. |
| 3. Order | The rim remains above the foreground board pass and below the fel-33 dotted outlines, effects and HUD. It retains the existing prop edge clip. |
| 4. Motion | The retained rim follows the live draw texture and rectangle. Its body mask rows follow the covering units' live textures and geometry. An active body rim stays with a dying actor and uses the same fade envelope as the existing team outline. |
| 5. Scope | Floor content uses its standing-prop gate. The implementation is confined to rim compositing and proof tools. |

## Files

- `scripts/board_occlusion_silhouettes.gd` binds the later body masks to retained rims and retires them after a fade.
- `scripts/board_occlusion_sources.gd` provides the live body-mask viewport and uses the existing actor fade input.
- `scripts/board_occlusion_silhouettes.gdshader` combines prop and body alpha inside the existing rim material.
- `tools/fel35/` adds the replay, census and timing probes, the native launcher, the capture roster and contracts, the crop and walk probes, and their GDScript UID sidecars.

## Headless census and performance

The fel-33 harness replayed the original six seeds in both worktrees and matched the full moment roster. The observer measures frontmost rest-mask coverage, then witnesses the submitted checker rows, placement, and grid. The hidden-unit counts represent cases with coverage at or above the on threshold whose body checker is missing. Prop-only cases already have their rim. Parity compares prop rim inputs, committed dotted-outline inputs and retained attack masks. Idle trap and pickup animation phases use independent clocks.

```text
FEL35 HIDDEN_UNIT behind=unit before=12 after=0
FEL35 HIDDEN_UNIT behind=dragon before=2 after=0
FEL35 HIDDEN_UNIT behind=prop before=0 after=0
FEL35 HIDDEN_UNIT behind=mixed before=97 after=0
FEL35 PROP_RIMS unchanged=333 changed=0
FEL35 OUTLINES unchanged=85 changed=0
FEL35 UNCHANGED moments=252 changed=0
FEL35 SAME_REVISION_PHASE_CONTROLS moments=0
FEL35 FIXTURE key=30005-04-02-player_turn-00 busy=[4, 5, 2] path=/private/tmp/labyrinth_codex/fel-35/census-final/branch/4/timing.bin
FEL35 PASS cases=350
```

The busiest moment had four active unit rims, including two with body coverage, alongside five bodies and two content windows. Each timing sample measured 600 headless board redraws, including redraw submission, occlusion processing and retained draw callbacks. The paired median delta was +0.066 ms. Pair 3 exceeded +0.10 ms. Idle coverage rebuilds were zero in all six samples. GPU work requires a native renderer.

```text
FEL35 PERF pair=1 board_draw_ms before=7.854 after=7.920 delta=+0.066 idle=0/0
FEL35 PERF pair=2 board_draw_ms before=11.597 after=11.465 delta=-0.132 idle=0/0
FEL35 PERF pair=3 board_draw_ms before=13.051 after=13.380 delta=+0.329 idle=0/0
FEL35 PERF board_draw_ms before=7.854 after=7.920 delta=+0.066 PASS
```

The first replay logged 335 unchanged prop-rim observations and 250 moments with no body-hidden unit. Both runs used independent presentation clocks, and the two worktrees agreed within each run. [Final census log](/private/tmp/labyrinth_codex/fel-35/census-final.log) · [First census log](/private/tmp/labyrinth_codex/fel-35/census-run.log) · [Timing logs](/private/tmp/labyrinth_codex/fel-35/perf) · [Timing summary](/private/tmp/labyrinth_codex/fel-35/perf-summary.log)

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-35
proof=/private/tmp/labyrinth_codex/fel-35
tools/fel35/headless.sh ../fel-33 "$proof/census-final"
tools/fel35/perf.sh ../fel-33 "$(cat "$proof/census-run/timing-fixture.txt")" "$proof/perf"
tools/fel35/native.sh ../fel-33 "$proof/native-headless" --headless
```

## Focused checks

```text
FEL13 FOCUSED PASS checks=42 failures=0
FEL02 FOCUSED PASS checks=122 failures=0
RD02 FOCUSED: PASS (5472 checks, 0 failures)
TEST RESULT: PASS board surface presentation
FEL33 MOTION hidden_frames=24 action_hidden=1 action_rebuilds=0 fade_in=1 fade_out=1 own_tile_excluded=1 depth=1 PASS
FEL35 MOTION clip_frames=240 live_frames=12 fade_frames=8 depth=1 self_excluded=1 moving_cover=pass death=pass PASS
FEL26 EDGE off P3 edge_texels=0 PASS
PASS: Rules text lint (16 existing hits)
FEL35 SIDECARS resources=5 PASS
FEL35 SHELL AND PYTHON SYNTAX PASS
FEL35 NATIVE PLAN frames=29 units=32 size=1920x1080 PASS
FEL35 SETTLED CAPTURES base=29 branch=29 PASS
FEL35 NATIVE frames=1 crops=2 path=/private/tmp/labyrinth_codex/fel-35/crop-smoke/comparison PASS
```

UI identity lint printed `Ran 25 tests in 7.030s` and `OK`. The Python default group printed `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 35.363s` and `OK`. It could not update the optional timing cache in read-only Git metadata. The crop smoke used the saved fel-30 frame for both halves and checked the paired 1× and 3× paths. No full suite ran. Git diff whitespace checks passed. [Focused logs](/private/tmp/labyrinth_codex/fel-35/) · [Crop smoke](/private/tmp/labyrinth_codex/fel-35/crop-smoke/comparison)

The selected headless replay completed seeds 30001–30004 in the launcher. Seeds 30005 and 30006 completed in independent one-seed runs using the same packs and transcript. The merged evidence verifies every capture key and expected actor on both worktrees. [Settled geometry and summary](/private/tmp/labyrinth_codex/fel-35/native-geometry-verified/) · [Single-seed runner logs](/private/tmp/labyrinth_codex/fel-35/native-split/)

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-35
run=(python3 tools/godot_task_runner.py --task-id fel-35 --stream -- godot)
FEL13_MODE=focused "${run[@]}" --headless --path . --script tools/fel13/session.gd
for script in tools/fel02/focused.gd tools/rd02/focused_checks.gd tests/board_surface_presentation_test.gd tools/fel33/motion.gd; do
  "${run[@]}" --headless --path . --script "$script"
done
"${run[@]}" --headless --fixed-fps 60 --path . --script tools/fel35/motion.gd
for project in . ../fel-33; do
  for mode in off window always; do
    FEL26_PARITY=1 FEL26_AUDIT=1 FEL13_FIXTURE=P3 FEL13_MODE=dry FEL13_SIDE=branch LABYRINTH_OCCLUDER_EDGE="$mode" \
      "${run[@]}" --headless --path "$project" --script res://tools/fel13/session.gd
  done
  "${run[@]}" --headless --path "$project" --script res://tests/combat_board_projection_test.gd
  "${run[@]}" --headless --path "$project" --script res://tools/rd02/silhouette_proof.gd
done
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
GIT_OPTIONAL_LOCKS=0 GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.fsmonitor GIT_CONFIG_VALUE_0=false \
  python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir /private/tmp/labyrinth_codex/fel-35/python-default
```

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-35 && \
  tools/fel35/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/fel-33 \
  /private/tmp/labyrinth_codex/fel-35/native-owner
```

The launcher uses the visual probe runner at 1920×1080, 100% UI scale and `LABYRINTH_CEL_LOOK=all`. It replays 29 settled census player turns with 32 expected hidden units. The branch probe uses a frozen renderer readback to require changed checker pixels for each expected unit. It also verifies the frame after restoring the checker. The launcher writes `native-owner/{base,branch}-frames/`, `native-owner/comparison/` for baseline-left pairs and aligned 1× and 3× crops, and `native-owner/motion/walk.avi` for the four-second Crawler walk past the Gaoler. The windowed captures and visual judgment are pending.

## Chosen defaults

- The replay inherits fel-30's six seeds, 60 fps simulation, 4× headless presentation, normal-speed native presentation, and fel-33's window-edge comparison setting. Two consecutive ready frames are required within 300 frames. The replay launcher allows an hour for the seeded descents.
- The native roster uses the matched, threshold-qualified settled player turns. The headless census also covers transient enemy actions. Crops use 12 pixels of context.
- The motion proof uses a 9×9 board, 20 HP per actor, a 90-frame lead-in, a 12-frame walk and a 138-frame hold at 60 fps. It checks death at normalized phase 0.5, tests a covering-body pose offset of 8% of the tile width and allows 240 seconds for capture.
- Timing selects the player-turn moment with the most active unit rims, then breaks ties by body count and content-window count. It uses 60 setup frames, 600 idle frames, three paired 600-frame samples, 50-frame alternating batches and a 120-second pair barrier.

No `TODO_DESIGN` placeholders were needed.

## Open issues

These legacy results reproduced on both this worktree and the fel-33 baseline. The projection test has stale shadow-method overrides. The rd-02 silhouette script references removed constants. The rd-02 focused assertions passed and logged an existing empty palette shader diagnostic.

```text
FEL26 EDGE COUNTS 4 expected 6
FEL26 EDGE window P3 edge_texels=3210 FAIL
FEL26 EDGE always P3 edge_texels=4024 FAIL
COMBAT BOARD PROJECTION TEST: FAIL (1 errors)
SCRIPT ERROR: Parse Error: Cannot find member "OBJECT_ON" in base "res://scripts/board_occlusion_silhouettes.gd".
SCRIPT ERROR: Parse Error: Cannot find member "OBJECT_OFF" in base "res://scripts/board_occlusion_silhouettes.gd".
```
