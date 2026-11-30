# fel-35 round 1 · fel-33 review fixes

Round 1 is uncommitted on `codex/fel-35` at `03296d901`.

| Finding | Implementation |
| --- | --- |
| 1. Preview | Motion membership comes from the rendered clip or submitted displacement. A preview's `effect` and focus roster leave committed dotted outlines active. |
| 2. Hit recovery | The overlay watches active clips after the cutout update and refreshes its own geometry when a clip returns to rest. The focused Lancer case recovered with the board submission and prop coverage build count held constant. |
| 3. Procedural props | The dot stencil reads the resolved prop masks that the occlusion manager already prepares. The witness samples Worldspine facets and the active opening-door frame. |
| 4. Dark origin | The source collector admits drawn dark-origin actors to the attack stencil using the visible roster. The explicit Umbra actor clip still excludes a clipped actor. |
| 5. Foreground motion | Live moving and dissolving bodies occupy zero-strength stencil rows in painter order. A dissolve uses its existing effect material and UV registration. |
| 6. Hover | Dots use the same floor owners and the same transition method as the floor. The test compares every tween frame and the settled multiplier. |
| 7. Return fade | Geometry and strength-ramp textures are retained during interpolation. The shader gets a clock uniform for the fade. |

The focused probe compares real board submissions on fel-33 and the branch. Its headless procedural and foreground pixel counts are stencil witnesses. The native review take also samples the live body-mask viewport.

```text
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

The upload count covers the fade after the return boundary binds the rest rows. [Baseline log](/private/tmp/labyrinth_codex/fel-35/round1/review-base-final.log) · [Branch log](/private/tmp/labyrinth_codex/fel-35/round1/review-final.log)

## Files changed

- `scripts/board_occlusion_unit_attacks.gd` and `.gdshader` handle live clip recovery, blocker depth, floor owner opacity and retained fade ramps.
- `scripts/board_occlusion_sources.gd` supplies dark-origin actors to the stencil and copies live and dissolve alpha into the mask viewport.
- `scripts/board_occlusion_silhouettes.gd` forwards resolved prop masks and live pose invalidations.
- `tools/fel35/headless.sh`, `observation.gd`, `prepare.py` and `proof.py` check the full census and selected still geometry in the same replay and rerun the fel-33 gate against its verified baseline observations.
- `tools/fel35/native.sh` adds `--review`. `review.gd`, `review.gd.uid` and `review_contract.json` contain the focused fixtures and eight-still proof contract.
- `tools/fel35/result_1.md` records the handoff.

## Paired census

The final branch replay used the same six seed transcripts and paired against the recorded fel-33 side from this round. It checked the 29 native capture positions during the replay. The prop-rim tally counts active rims with sampled opaque prop coverage. A padded rectangle can intersect a pillar without hiding any opaque subject pixels. The outline comparison found one review-covered stencil difference at tile (4, 1) in `30002-04-06-player_turn-00`. The drawn dragon with a dark origin now contributes its mask there. The comparison required the same floor paint operations wherever both sides retained the outline.

```text
FEL35 HIDDEN_UNIT behind=unit before=12 after=0
FEL35 HIDDEN_UNIT behind=dragon before=2 after=0
FEL35 HIDDEN_UNIT behind=prop before=0 after=0
FEL35 HIDDEN_UNIT behind=mixed before=97 after=0
FEL35 PROP_RIMS unchanged=320 changed=0
FEL35 OUTLINES unchanged=85 changed=0
FEL35 UNCHANGED moments=250 changed=0
FEL35 SAME_REVISION_PHASE_CONTROLS moments=0
FEL35 F33_OUTLINE_REVIEW_CASES 1
FEL35 SETTLED CAPTURES base=29 branch=29 PASS
FEL35 FIXTURE key=30005-04-02-player_turn-00 busy=[4, 5, 2] path=/private/tmp/labyrinth_codex/fel-35/round1/census-final/branch/4/timing.bin
FEL35 PASS cases=350
```

The original fel-33 gate compared the final replay with its recorded fel-31 baseline. Independent controls reproduced two retained mask phase differences. [Final census log](/private/tmp/labyrinth_codex/fel-35/round1/census-final.log) · [Headless capture geometry](/private/tmp/labyrinth_codex/fel-35/round1/census-final/) · [fel-33 parity log](/private/tmp/labyrinth_codex/fel-35/round1/fel33-final.log)

```text
FEL33 HIDDEN_ATTACK cause=unit before=33 after=0 cause=dragon before=38 after=0 PASS
FEL33 PROP_UNCHANGED open_before=76 open_after=76 unit_tile_before=31 unit_tile_after=31 unrestored_before=0 unrestored_after=0 PASS
FEL33 UNCHANGED moments=301 differing=0 PASS
FEL33 REPLAY_PHASE_DIFFERENCES moments=50
FEL33 SAME_REVISION_PHASE_CONTROLS moments=2
FEL33 FIXTURE key=30002-04-03-player_turn-00 windows=6 path=/private/tmp/labyrinth_codex/fel-35/round1/census-final/branch/0/max-unit-windows.bin
FEL33 PASS cases=350
```

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-35
proof=/private/tmp/labyrinth_codex/fel-35/round1
legacy=/private/tmp/labyrinth_codex/fel-33
tools/fel35/headless.sh ../fel-33 "$proof/census"
FEL35_REUSE_BASELINE="$proof/census" tools/fel35/headless.sh ../fel-33 "$proof/census-final"
FEL35_CONTROL_KEYS="$proof/fel33-control-keys.json" FEL35_REUSE_BASELINE="$legacy/phase-controls" \
  tools/fel35/headless.sh ../fel-33 "$proof/phase-controls"
python3 tools/fel35/proof.py fel33 "$proof/census-final" "$legacy/census-verified" "$proof/fel33-final" \
  --controls "$proof/phase-merged" --baseline-controls "$proof/phase-merged"
```

## Focused checks

```text
FEL13 FOCUSED PASS checks=42 failures=0
FEL02 FOCUSED PASS checks=122 failures=0
RD02 FOCUSED: PASS (5472 checks, 0 failures)
TEST RESULT: PASS board surface presentation
FEL35 MOTION clip_frames=240 live_frames=12 fade_frames=8 depth=1 self_excluded=1 moving_cover=pass death=pass PASS
FEL26 EDGE off P3 edge_texels=0 PASS
PASS: Rules text lint (16 existing hits)
FEL35 SIDECARS resources=6 PASS
FEL35 ROUND1 SHELL PYTHON AND NATIVE CONTRACT PASS
```

UI identity lint printed `Ran 25 tests in 5.568s` and `OK`. The two legacy P3 edge failures match the fel-33 baseline numbers from round 0. The rd-02 focused assertions passed with the existing empty-palette diagnostic. [Focused logs](/private/tmp/labyrinth_codex/fel-35/round1/)

```text
FEL26 EDGE COUNTS 4 expected 6
FEL26 EDGE window P3 edge_texels=3210 FAIL
FEL26 EDGE always P3 edge_texels=4024 FAIL
```

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-35
proof=/private/tmp/labyrinth_codex/fel-35/round1
run=(python3 tools/godot_task_runner.py --task-id fel-35 --stream -- godot)
FEL35_REVIEW_BASELINE=1 "${run[@]}" --headless --fixed-fps 60 --path ../fel-33 \
  --script "$PWD/tools/fel35/review.gd" | tee "$proof/review-base-final.log"
FEL35_PREVIEW_BEFORE=1 FEL35_FADE_BEFORE=9 \
  "${run[@]}" --headless --fixed-fps 60 --path . --script tools/fel35/review.gd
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
tools/fel35/native.sh ../fel-33 "$proof/native-plan" --dry-run
```

## Python default group

All three attempts selected 23 of 59 modules. The initial four-shard run recorded six failures and one error while the census was active. The four-shard retry and the serial run each had one failure. The runner cancellation test could not observe its Godot child starting before the test deadline. The isolated runner module reproduced the same assertion on fel-33 and on this branch. [Initial log](/private/tmp/labyrinth_codex/fel-35/round1/python-default.log) · [Four-shard retry](/private/tmp/labyrinth_codex/fel-35/round1/python-default-final.log) · [Serial log](/private/tmp/labyrinth_codex/fel-35/round1/python-default-serial.log) · [Isolated baseline](/private/tmp/labyrinth_codex/fel-35/round1/python-runner-base.log) · [Isolated branch](/private/tmp/labyrinth_codex/fel-35/round1/python-runner-branch.log)

```text
Ran 196 tests in 169.611s
FAILED (failures=6, errors=1)
Ran 196 tests in 87.154s
FAILED (failures=1)
Ran 196 tests in 193.728s
FAILED (failures=1)
FAIL: test_killing_runner_mid_godot_test_leaves_no_godot_child (test_godot_task_runner.GodotTaskRunnerTests)
AssertionError: False is not true : Child did not start
Ran 15 tests in 17.318s
FAILED (failures=1)
Ran 15 tests in 17.665s
FAILED (failures=1)
```

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-35
proof=/private/tmp/labyrinth_codex/fel-35/round1
export GIT_OPTIONAL_LOCKS=0 GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.fsmonitor GIT_CONFIG_VALUE_0=false
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$proof/python-default"
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$proof/python-default-final"
python3 tools/run_python_suite.py --shards 1 --changed-since HEAD --output-dir "$proof/python-default-serial"
python3 tools/run_python_suite.py --root ../fel-33 --shards 1 --changed-since HEAD \
  --pattern test_godot_task_runner.py --output-dir "$proof/python-runner-base"
python3 tools/run_python_suite.py --root . --shards 1 --changed-since HEAD \
  --pattern test_godot_task_runner.py --output-dir "$proof/python-runner-branch"
```

## Board draw timing

The timing fixture was the busiest recorded moment, `30005-04-02-player_turn-00`. The repeat after the census measured 600 frames per side in three interleaved pairs. The paired median passed the +0.10 ms budget. The third pair measured +0.640 ms. All six idle samples had zero coverage rebuilds. An earlier timing attempt overlapped the replay and was stopped after its first pair measured 78.502 ms on fel-33 and 71.956 ms on this branch. [Final timing log](/private/tmp/labyrinth_codex/fel-35/round1/perf-final.log) · [Individual samples](/private/tmp/labyrinth_codex/fel-35/round1/perf-final/)

```text
FEL35 PERF pair=1 board_draw_ms before=26.133 after=25.836 delta=-0.297 idle=0/0
FEL35 PERF pair=2 board_draw_ms before=25.789 after=25.795 delta=+0.006 idle=0/0
FEL35 PERF pair=3 board_draw_ms before=25.333 after=25.973 delta=+0.640 idle=0/0
FEL35 PERF board_draw_ms before=25.789 after=25.795 delta=+0.006 PASS
```

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-35
proof=/private/tmp/labyrinth_codex/fel-35/round1
tools/fel35/perf.sh ../fel-33 "$(cat "$proof/census-final/timing-fixture.txt")" "$proof/perf-final"
```

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-35 && \
  tools/fel35/native.sh ../fel-33 /private/tmp/labyrinth_codex/fel-35/round1/native-review --review

cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-35 && \
  tools/fel35/native.sh ../fel-33 /private/tmp/labyrinth_codex/fel-35/round1/native-owner
```

The review command writes eight 1920×1080 stills under `native-review/review/` and its proof manifest under `native-review/`. The full native command writes the 29 matched real-fight still pairs, 1× and 3× crops, and `native-owner/motion/walk.avi`. Both use the real renderer, 100% UI scale and `LABYRINTH_CEL_LOOK=all`. Native captures and GPU timing remain pending because the sandbox has no window server.

## Chosen defaults

The review fixture uses a 9×9 board, 20 HP, 60 fps, 16-frame settles and a 120-frame recovery limit. Its normalized sample phases are 0.05 for the hit, 0.65 for the opening door, 0.50 for the walk and 0.22 for the dissolve. The review take uses the existing 240-second native motion timeout. The census and benchmark retain round 0's proof settings.

No `TODO_DESIGN` placeholders were needed.
