# fel-24 hand hover glide

## Implementation and acceptance

1. Each hand slot owns its rendered emphasis and can rise or lower from its current pose. The active card draws first in z priority, followed by cards lowering in reverse order of departure, then the resting fan. The fan sums the current side contributions in one pass. The 0.13-second hover, 0.12-second spread, 0.18-second close, and 0.08-second drag transitions use cubic ease-out. The drag proxy keeps its grab point under the viewport pointer as its pose changes. A targeted cancel eases the live slot, and a pre-board cancel eases the proxy to the hand slot.
2. Hit testing retains the release fan's geometry and z priority independently of the rendered poses. Card bodies, the drag threshold, and the overhanging Empower seal read the same hit geometry. The release and branch probes replay identical viewport motion, button, and cancel inputs. The tables below record the hover sequence and detector results.
3. The implementation uses typed locals for typed arrays and keeps the fan layout linear in the number of slots. The benchmark below measures the existing hover setup phase and fan layout in the three requested release/branch pairs. Windows execution was unavailable.

## Proof commands

Run from the task worktree.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-24
python3 -B -u tools/fel24/prove.py matrix
python3 -B -u tools/fel24/prove.py perf
python3 -u tools/fel24/prove.py movie-smoke
python3 -B tools/fel24/movie.py "$PWD/tools/fel24/captures/media-smoke"
python3 tools/godot_task_runner.py --task-id fel-24 --stream -- godot --headless --fixed-fps 60 --path . --script tests/card_draw_hand_flow_test.gd
python3 tools/godot_task_runner.py --task-id fel-24 --stream -- godot --headless --path . --script tests/suites/full_scene_choices_program.gd
python3 tools/godot_task_runner.py --task-id fel-24 --stream -- godot --headless --path . --script tests/suites/full_scene_card_drag_program.gd
python3 tools/godot_task_runner.py --project "$PWD/tools/fel24/captures/release" --task-id fel-24 --stream -- godot --headless --path . --script tests/suites/full_scene_card_drag_program.gd
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$PWD/tools/fel24/captures/python-default-final"
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$PWD/tools/fel24/captures/python-default-retry"
python3 tools/cel_look.py status
bash -n tools/fel24/movie.sh tools/fel24/stage_release.sh
git diff --check
```

The comparison runs the fel-18 probe on snapshots of `3124de009` and of the three task runtime files. Both headless snapshots enable the existing movie presentation clock at 60 Hz. The benchmark adds identical instrumentation around `_apply_layout()` in the snapshots. The task runner command for each headless take is:

```bash
python3 tools/godot_task_runner.py --project "$project" --task-id fel-24 --stream -- godot --headless --fixed-fps 60 --path . --script tools/fel18/probe.gd
```

### Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-24 && tools/fel24/movie.sh
```

The script runs the visual probe runner once per project with the pinned release and current branch in fight 05 with five cards, cel look enabled, and viewport-only pointer input. The MovieWriter captures 1920×1080 at 60 fps and writes audio. Each take captures six full-resolution samples at the first hand-off for the proof contract. Output under `tools/fel24/captures/movie.*/` includes `release.mp4`, `branch.mp4`, `side-by-side.mp4` with release on the left and selectable audio from both, and `release-handoff.png` and `branch-handoff.png` at 2× nearest-neighbor scale. The owner runs and inspects the native capture. The sandbox provided headless execution only.

## Files changed

| Files | Work |
|---|---|
| [hand_fan_container.gd](../../scripts/hand_fan_container.gd) | Per-slot pose, spread, release hit geometry, and draw priority |
| [run_scene.gd](../../scripts/run_scene.gd) | Drag pose, grab-point tracking, and return |
| [card_widget.gd](../../scripts/card_widget.gd) | Body and Empower seal hit geometry |
| [gestures.gd](../fel18/gestures.gd), [observe.gd](../fel18/observe.gd), [probe.gd](../fel18/probe.gd) | Viewport movie gesture, hover index, playback, and sampling |
| [prove.py](prove.py), [stage_release.sh](stage_release.sh) | Headless comparison, pinned release snapshot, and performance pairs |
| [movie.sh](movie.sh), [movie.py](movie.py), [movie_contract.json](movie_contract.json), [.gitignore](.gitignore) | Native proof, media assembly, and ignored captures |
| [result.md](result.md) | Commands, results, and open issues |

## TODO_DESIGN placeholders

None added.

## Chosen defaults

- The headless replay samples 480 frames after the existing play-release lead frame and keeps the fel-18 pointer sweep. The greyed-card setup subcase is outside the sweep and drag proof.
- The reduced-motion comparison uses 0.00025 tolerance for floating-point geometry and exact equality for hover indices and draw order.
- The movie uses a 32 px in-hand sideways drag. It retains fel-18's lead and trailing frames and strip crop padding. Each native take has a 240-second runner budget. The full-resolution witness checks the 1040×390 hand region starting at (440, 680), with a minimum luminance range of 45 and standard deviation of 8.
- Media outputs share one crop from the union of both six-frame samples. Release audio is the default comparison track.

## Results

### Pointer ownership and detector

All eight recorded pointer paths matched frame for frame. The reduced-motion sweep had zero quad-coordinate difference. The hovered slot had the greatest draw order in all 1,960 hovered sweep frames. The detector recorded zero returns to a departed card. The largest grab-point drift across 116 detached drag samples was 0.00011 local px. [Pose witness](captures/pose-witness.log)

| Fight / hand size | Sweep frames | Drag frames | Scale pops, release → branch | Isolated steps, release → branch | Order flips, release → branch |
|---|---:|---:|---:|---:|---:|
| 02/3 | 1,090 | 758 | 39 → 0 | 1 → 0 | 15 → 15 |
| 05/5 | 1,262 | 758 | 71 → 0 | 1 → 0 | 31 → 31 |
| 07/7 | 1,346 | 758 | 103 → 0 | 1 → 0 | 47 → 47 |
| 12/10 | 1,406 | 758 | 148 → 0 | 3 → 0 | 71 → 71 |

The detector calls any relative paint-order change between overlapping moving cards an order flip. Promoting the new hover immediately and returning a lowered card to its fan z both produce these hits. The gate retains the existing detector rule and reports `FEL24 HAND GLIDE FAIL cases=9`. Simultaneous hover lifts record the requested overlap between rising and lowering poses.

The comparison writes `sweep/trace.json`, `drag/trace.json`, `findings.json` and `runner.log` per version and case under [matrix.9468dswj](captures/matrix.9468dswj/). The final 02/3 branch rerecording is under [branch-02-3-final](captures/matrix.9468dswj/branch-02-3-final/). The exclusion lines include only position hits from the dragged pointer-follow card or the play flight.

### Focused checks

| Check | Exact result |
|---|---|
| Hand fan, hover, draw, and close layout | `CARD DRAW HAND FLOW TEST RESULT: PASS` |
| Combat hand layout and click selection | `MAIN DOMAIN ASSERTIONS full_scene_choices_program: 774`, `TEST RESULT: PASS` |
| Drag on release | `MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253`, `TEST RESULT: PASS` |
| Drag on branch | `MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 252`, `TEST RESULT: FAIL (1 failure(s))` |
| UI identity | `Ran 25 tests in 18.125s`, `OK` |
| Rules text | `PASS: Rules text lint (16 existing hits)` |
| Python default group, retry | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 41.738s`, `OK` |
| Headless movie gestures, release and branch | `FEL24 MOVIE PASS frames=257 strip=6` on each side |
| Media assembly and stream validation with synthetic inputs | `FEL24 MOVIE MEDIA PASS` |
| Cel look assets | `CEL_STATUS current` |
| Shell syntax and whitespace | Both commands exited 0 |

The branch drag suite reported `ERROR: The snapback transition should remain visible until it reaches the hand`. The test checks for an active proxy after 0.11 seconds. The task requires a return of 0.08 seconds. The existing assertion was left in place. [Drag log](captures/card-drag-final.log) · [Release drag log](captures/card-drag-release.log)

A Python default rerun concurrently with several Godot jobs initially returned `FAILED (failures=1)` and `AssertionError: False is not true : Child did not start` in `test_killing_runner_mid_godot_test_leaves_no_godot_child`. The next run passed all 196 tests. The runner also reported `[Errno 1] Operation not permitted` when updating its shared Git timing cache. Test results and the isolation audit were written inside the task worktree. [Initial log](captures/python-default-final.log) · [Retry log](captures/python-default-retry.log)

[Hand-flow log](captures/hand-flow-final.log) · [Hand layout log](captures/hand-layout.log) · [Lints](captures/lints.log) · [Movie gesture log](captures/movie-smoke.log)

The headless runs generated geometry and gesture witnesses. Native gameplay frames and MP4s await the owner's movie command.

### Ten-card sweep performance

The pairs ran release/branch, branch/release, then release/branch. Each sample covered the same 1,406 frames in fight 12 with ten cards. The table gives medians of the per-run time per sampled frame and time per phase call.

| Phase | Release µs/frame | Branch µs/frame | Release µs/call | Branch µs/call |
|---|---:|---:|---:|---:|
| `hand_hover_tween_setup` | 40.858 | 38.930 | 341.940 | 325.804 |
| Fan layout | 121.933 | 115.565 | 235.492 | 195.293 |

Both median phase costs decreased. The branch made 832 layout calls per sweep, and release made 728. [Performance log](captures/perf.log) · [Pair metrics and traces](captures/perf.ejrmyi8c/)

### Proof lines

#### Replay, detector, and reduced motion

```text
FEL24 output /Users/borgerding/workspace/Labyrinth.worktrees/fel-24/tools/fel24/captures/matrix.9468dswj
FEL18 HAND 02/3 --hand dull_bolt,patch_up,whirlwind_slash
FEL18 CASE 02/3 sweep frames=1090 events=40 issues=0
FEL18 CASE 02/3 drag frames=758 events=16 issues=0
FEL18 DRY PASS cases=76
FEL18 HAND 02/3 --hand dull_bolt,patch_up,whirlwind_slash
FEL18 CASE 02/3 sweep frames=1090 events=40 issues=0
FEL18 CASE 02/3 drag frames=758 events=16 issues=0
FEL18 DRY PASS cases=76
FEL24 HOVER SEQUENCE 02/3 sweep frames=1090 identical PASS
FEL24 HOVER SEQUENCE 02/3 drag frames=758 identical PASS
FEL24 EXCLUDED 02/3 release {('position pop', 'dragged card pointer-follow (including takeover on board entry)'): 24, ('position pop', 'play flight'): 11}
FEL24 EXCLUDED 02/3 branch {('position pop', 'dragged card pointer-follow (including takeover on board entry)'): 24, ('position pop', 'play flight'): 11}
FEL24 DETECTOR 02/3 release={'isolated step': 1, 'order flip': 15, 'position pop': 34, 'scale pop': 39} branch={'order flip': 15, 'simultaneous hover lifts': 92} FAIL
FEL18 HAND 05/5 --hand dull_bolt,patch_up,whirlwind_slash,quick_stab,guarded_step
FEL18 CASE 05/5 sweep frames=1262 events=56 issues=0
FEL18 CASE 05/5 drag frames=758 events=16 issues=0
FEL18 DRY PASS cases=76
FEL18 HAND 05/5 --hand dull_bolt,patch_up,whirlwind_slash,quick_stab,guarded_step
FEL18 CASE 05/5 sweep frames=1262 events=56 issues=0
FEL18 CASE 05/5 drag frames=758 events=16 issues=0
FEL18 DRY PASS cases=76
FEL24 HOVER SEQUENCE 05/5 sweep frames=1262 identical PASS
FEL24 HOVER SEQUENCE 05/5 drag frames=758 identical PASS
FEL24 EXCLUDED 05/5 release {('position pop', 'dragged card pointer-follow (including takeover on board entry)'): 24, ('position pop', 'play flight'): 14}
FEL24 EXCLUDED 05/5 branch {('position pop', 'dragged card pointer-follow (including takeover on board entry)'): 24, ('position pop', 'play flight'): 14}
FEL24 DETECTOR 05/5 release={'isolated step': 1, 'order flip': 31, 'position pop': 66, 'scale pop': 71} branch={'order flip': 31, 'simultaneous hover lifts': 180} FAIL
FEL18 HAND 07/7 --hand dull_bolt,patch_up,whirlwind_slash,quick_stab,guarded_step,brace,sidestep_slash
FEL18 CASE 07/7 sweep frames=1346 events=72 issues=0
FEL18 CASE 07/7 drag frames=758 events=16 issues=0
FEL18 DRY PASS cases=76
FEL18 HAND 07/7 --hand dull_bolt,patch_up,whirlwind_slash,quick_stab,guarded_step,brace,sidestep_slash
FEL18 CASE 07/7 sweep frames=1346 events=72 issues=0
FEL18 CASE 07/7 drag frames=758 events=16 issues=0
FEL18 DRY PASS cases=76
FEL24 HOVER SEQUENCE 07/7 sweep frames=1346 identical PASS
FEL24 HOVER SEQUENCE 07/7 drag frames=758 identical PASS
FEL24 EXCLUDED 07/7 release {('position pop', 'dragged card pointer-follow (including takeover on board entry)'): 32, ('position pop', 'play flight'): 16}
FEL24 EXCLUDED 07/7 branch {('position pop', 'dragged card pointer-follow (including takeover on board entry)'): 32, ('position pop', 'play flight'): 16}
FEL24 DETECTOR 07/7 release={'isolated step': 1, 'order flip': 47, 'position pop': 98, 'scale pop': 103} branch={'order flip': 47, 'simultaneous hover lifts': 248} FAIL
FEL18 HAND 12/10 --hand pale_spark,patch_up,whirlwind_slash,shadow_step,quick_stab,guarded_step,waning_pulse,brace,hamstring_shot,dull_bolt
FEL18 CASE 12/10 sweep frames=1406 events=96 issues=0
FEL18 CASE 12/10 drag frames=758 events=16 issues=0
FEL18 DRY PASS cases=76
FEL18 HAND 12/10 --hand pale_spark,patch_up,whirlwind_slash,shadow_step,quick_stab,guarded_step,waning_pulse,brace,hamstring_shot,dull_bolt
FEL18 CASE 12/10 sweep frames=1406 events=96 issues=0
FEL18 CASE 12/10 drag frames=758 events=16 issues=0
FEL18 DRY PASS cases=76
FEL24 HOVER SEQUENCE 12/10 sweep frames=1406 identical PASS
FEL24 HOVER SEQUENCE 12/10 drag frames=758 identical PASS
FEL24 EXCLUDED 12/10 release {('position pop', 'dragged card pointer-follow (including takeover on board entry)'): 4, ('position pop', 'play flight'): 18}
FEL24 EXCLUDED 12/10 branch {('position pop', 'dragged card pointer-follow (including takeover on board entry)'): 4, ('position pop', 'play flight'): 18}
FEL24 DETECTOR 12/10 release={'isolated step': 3, 'order flip': 71, 'position pop': 144, 'scale pop': 148} branch={'order flip': 71, 'simultaneous hover lifts': 336} FAIL
FEL18 HAND 05/5 --hand dull_bolt,patch_up,whirlwind_slash,quick_stab,guarded_step
FEL18 CASE 05/5 sweep frames=1262 events=56 issues=0
FEL18 DRY PASS cases=76
FEL18 HAND 05/5 --hand dull_bolt,patch_up,whirlwind_slash,quick_stab,guarded_step
FEL18 CASE 05/5 sweep frames=1262 events=56 issues=0
FEL18 DRY PASS cases=76
FEL24 REDUCED MOTION 05/5 sweep frames=1262 identical PASS
FEL24 HAND GLIDE FAIL cases=9
```

#### Final 02/3 branch rerecording

```text
FEL18 HAND 02/3 --hand dull_bolt,patch_up,whirlwind_slash
FEL18 CASE 02/3 sweep frames=1090 events=40 issues=0
FEL18 CASE 02/3 drag frames=758 events=16 issues=0
FEL18 DRY PASS cases=76
FEL24 HOVER SEQUENCE 02/3 sweep frames=1090 identical PASS
FEL24 HOVER SEQUENCE 02/3 drag frames=758 identical PASS
FEL24 EXCLUDED 02/3 release {('position pop', 'dragged card pointer-follow (including takeover on board entry)'): 24, ('position pop', 'play flight'): 11}
FEL24 EXCLUDED 02/3 branch {('position pop', 'dragged card pointer-follow (including takeover on board entry)'): 24, ('position pop', 'play flight'): 11}
FEL24 DETECTOR 02/3 release={'isolated step': 1, 'order flip': 15, 'position pop': 34, 'scale pop': 39} branch={'order flip': 15, 'simultaneous hover lifts': 92} FAIL
```

#### Performance pairs

```text
FEL24 output /Users/borgerding/workspace/Labyrinth.worktrees/fel-24/tools/fel24/captures/perf.ejrmyi8c
FEL18 HAND 12/10 --hand pale_spark,patch_up,whirlwind_slash,shadow_step,quick_stab,guarded_step,waning_pulse,brace,hamstring_shot,dull_bolt
FEL18 CASE 12/10 sweep frames=1406 events=96 issues=0
FEL18 DRY PASS cases=76
FEL24 PERF pair=1 release {'frames': 1406, 'layout': 171438, 'layout_calls': 728, 'tween': 57446, 'tween_calls': 168}
FEL18 HAND 12/10 --hand pale_spark,patch_up,whirlwind_slash,shadow_step,quick_stab,guarded_step,waning_pulse,brace,hamstring_shot,dull_bolt
FEL18 CASE 12/10 sweep frames=1406 events=96 issues=0
FEL18 DRY PASS cases=76
FEL24 PERF pair=1 branch {'frames': 1406, 'layout': 171903, 'layout_calls': 832, 'tween': 54735, 'tween_calls': 168}
FEL18 HAND 12/10 --hand pale_spark,patch_up,whirlwind_slash,shadow_step,quick_stab,guarded_step,waning_pulse,brace,hamstring_shot,dull_bolt
FEL18 CASE 12/10 sweep frames=1406 events=96 issues=0
FEL18 DRY PASS cases=76
FEL24 PERF pair=2 branch {'frames': 1406, 'layout': 162484, 'layout_calls': 832, 'tween': 57673, 'tween_calls': 168}
FEL18 HAND 12/10 --hand pale_spark,patch_up,whirlwind_slash,shadow_step,quick_stab,guarded_step,waning_pulse,brace,hamstring_shot,dull_bolt
FEL18 CASE 12/10 sweep frames=1406 events=96 issues=0
FEL18 DRY PASS cases=76
FEL24 PERF pair=2 release {'frames': 1406, 'layout': 176220, 'layout_calls': 728, 'tween': 66899, 'tween_calls': 168}
FEL18 HAND 12/10 --hand pale_spark,patch_up,whirlwind_slash,shadow_step,quick_stab,guarded_step,waning_pulse,brace,hamstring_shot,dull_bolt
FEL18 CASE 12/10 sweep frames=1406 events=96 issues=0
FEL18 DRY PASS cases=76
FEL24 PERF pair=3 release {'frames': 1406, 'layout': 165661, 'layout_calls': 728, 'tween': 53278, 'tween_calls': 168}
FEL18 HAND 12/10 --hand pale_spark,patch_up,whirlwind_slash,shadow_step,quick_stab,guarded_step,waning_pulse,brace,hamstring_shot,dull_bolt
FEL18 CASE 12/10 sweep frames=1406 events=96 issues=0
FEL18 DRY PASS cases=76
FEL24 PERF pair=3 branch {'frames': 1406, 'layout': 162228, 'layout_calls': 832, 'tween': 54422, 'tween_calls': 168}
FEL24 PERF MEDIAN release tween 40.858 us/frame 341.940 us/call
FEL24 PERF MEDIAN release layout 121.933 us/frame 235.492 us/call
FEL24 PERF MEDIAN branch tween 38.930 us/frame 325.804 us/call
FEL24 PERF MEDIAN branch layout 115.565 us/frame 195.293 us/call
```

#### Headless movie gestures

```text
FEL24 output /Users/borgerding/workspace/Labyrinth.worktrees/fel-24/tools/fel24/captures/movie-smoke.yl97ej7f
FEL18 HAND 05/5 --hand dull_bolt,patch_up,whirlwind_slash,quick_stab,guarded_step
FEL24 MOVIE PASS frames=257 strip=6
FEL18 HAND 05/5 --hand dull_bolt,patch_up,whirlwind_slash,quick_stab,guarded_step
FEL24 MOVIE PASS frames=257 strip=6
```

#### Additional pose witnesses

```text
FEL24 POSE WITNESS 02/3 top_owner=304/304 departed_returns=0 drag_follow_frames=24 max_grab_drift=0.00011 local_px
FEL24 POSE WITNESS 05/5 top_owner=476/476 departed_returns=0 drag_follow_frames=24 max_grab_drift=0.00008 local_px
FEL24 POSE WITNESS 07/7 top_owner=560/560 departed_returns=0 drag_follow_frames=32 max_grab_drift=0.00006 local_px
FEL24 POSE WITNESS 12/10 top_owner=620/620 departed_returns=0 drag_follow_frames=36 max_grab_drift=0.00006 local_px
FEL24 REDUCED MOTION MAX QUAD DELTA 0.00000000 px
```

#### Media assembly

```text
FEL24 MOVIE MEDIA PASS /Users/borgerding/workspace/Labyrinth.worktrees/fel-24/tools/fel24/captures/media-smoke
```

## Open issues

- The required painter order and the raw zero-order-flip threshold conflict on overlapping cards. The detector reports the raw hits.
- The existing drag test still expects a proxy at 0.11 seconds, after the brief's 0.08-second return ends.
- Native playback, actual audio, and the renderer proof images await the design owner's run.

## Feedback 1

The release snapback uses `CARD_SNAPBACK_SECONDS = 0.16` and the existing sine ease-in-out proxy animation to `_drag_card_cancel_rect`. Cancel stops drag-start interpolation at the current pose. A live card raised for board targeting becomes the return proxy at its current transform, and its targeting feedback clears on cancel input. The hidden hand slot settles during the flight. Controller and other synchronous teardown paths still use their existing cleanup.

The detector reads the exact pair tracked by fel-18. `handoff` requires the incoming hover to gain z and take the top position. `rest_return` requires the former front card to reach resting scale and fan z, either from a raised live slot or from the cancel proxy. `handoff` takes precedence when promotion and return occur on the same pair in the same frame. Other reversals count as `other`. Simultaneous lifts are counted in the report.

This round updated [run_scene.gd](../../scripts/run_scene.gd), [hand_fan_container.gd](../../scripts/hand_fan_container.gd), [observe.gd](../fel18/observe.gd), [measure.py](../fel18/measure.py), [prove.py](prove.py), and this report. Existing test assertions were retained. No new design defaults or `TODO_DESIGN` placeholders were needed.

### Feedback 1 proof commands

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-24
python3 -B -u tools/fel24/prove.py matrix
python3 tools/godot_task_runner.py --task-id fel-24 --stream -- godot --headless --path . --script tests/suites/full_scene_card_drag_program.gd
python3 tools/godot_task_runner.py --task-id fel-24 --stream -- godot --headless --fixed-fps 60 --path . --script tests/card_draw_hand_flow_test.gd
python3 tools/godot_task_runner.py --task-id fel-24 --stream -- godot --headless --path . --script tests/suites/full_scene_choices_program.gd
python3 tests/test_ui_identity_lint.py
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$PWD/tools/fel24/captures/feedback1-python-default"
git diff --check
```

Native capture remains the director's run of `tools/fel24/movie.sh`.

### Feedback 1 results

The eight sweep and drag traces matched release frame for frame. The branch recorded zero scale pops, isolated steps, and position pops after the declared exclusions. Each of the three 02/3 cancel inputs produced a visible snapback proxy, cleared the aim, and landed back in the hand. [Replay traces](captures/matrix.90ynsstm/) · [Snapback witness](captures/feedback1-snapback-witness.log)

| Fight / hand | Handoff, release → branch | Rest return, release → branch | Other, release → branch | Simultaneous lifts, release → branch |
|---|---:|---:|---:|---:|
| 02/3 | 10 → 10 | 5 → 2 | 0 → 0 | 0 → 92 |
| 05/5 | 22 → 22 | 9 → 6 | 0 → 0 | 0 → 180 |
| 07/7 | 34 → 34 | 13 → 10 | 0 → 0 | 0 → 248 |
| 12/10 | 52 → 52 | 19 → 16 | 0 → 0 | 0 → 336 |

| Check | Observed result |
|---|---|
| Drag suite | `MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253`, `TEST RESULT: PASS` |
| Hand flow | `CARD DRAW HAND FLOW TEST RESULT: PASS` |
| Hand layout | `MAIN DOMAIN ASSERTIONS full_scene_choices_program: 774`, `TEST RESULT: PASS` |
| UI identity | `Ran 25 tests in 7.045s`, `OK` |
| Python default group after the detector change | `Ran 196 tests in 40.722s`, `OK` |
| Focused classifier examples | `FEL24 ORDER CLASSIFIER PASS cases=4` |
| Whitespace and existing drag assertions | Both Git checks exited 0 |

[Drag suite](captures/feedback1-drag-suite-final.log) · [Hand flow](captures/feedback1-hand-flow.log) · [Hand layout](captures/feedback1-hand-layout.log) · [UI identity](captures/feedback1-ui-identity.log) · [Python default group](captures/feedback1-python-default.log)

#### Feedback 1 proof lines

```text
FEL24 output /Users/borgerding/workspace/Labyrinth.worktrees/fel-24/tools/fel24/captures/matrix.90ynsstm
FEL24 HOVER SEQUENCE 02/3 sweep frames=1090 identical PASS
FEL24 HOVER SEQUENCE 02/3 drag frames=758 identical PASS
FEL24 EXCLUDED 02/3 release {('position pop', 'dragged card pointer-follow (including takeover on board entry)'): 24, ('position pop', 'play flight'): 11}
FEL24 EXCLUDED 02/3 branch {('position pop', 'dragged card pointer-follow (including takeover on board entry)'): 24, ('position pop', 'play flight'): 11}
FEL24 DETECTOR 02/3 release={'isolated step': 1, 'order flip': {'handoff': 10, 'rest_return': 5, 'other': 0}, 'position pop': 34, 'scale pop': 39, 'simultaneous hover lifts': 0} branch={'order flip': {'handoff': 10, 'rest_return': 2, 'other': 0}, 'simultaneous hover lifts': 92} PASS
FEL24 HOVER SEQUENCE 05/5 sweep frames=1262 identical PASS
FEL24 HOVER SEQUENCE 05/5 drag frames=758 identical PASS
FEL24 EXCLUDED 05/5 release {('position pop', 'dragged card pointer-follow (including takeover on board entry)'): 24, ('position pop', 'play flight'): 14}
FEL24 EXCLUDED 05/5 branch {('position pop', 'dragged card pointer-follow (including takeover on board entry)'): 24, ('position pop', 'play flight'): 14}
FEL24 DETECTOR 05/5 release={'isolated step': 1, 'order flip': {'handoff': 22, 'rest_return': 9, 'other': 0}, 'position pop': 66, 'scale pop': 71, 'simultaneous hover lifts': 0} branch={'order flip': {'handoff': 22, 'rest_return': 6, 'other': 0}, 'simultaneous hover lifts': 180} PASS
FEL24 HOVER SEQUENCE 07/7 sweep frames=1346 identical PASS
FEL24 HOVER SEQUENCE 07/7 drag frames=758 identical PASS
FEL24 EXCLUDED 07/7 release {('position pop', 'dragged card pointer-follow (including takeover on board entry)'): 32, ('position pop', 'play flight'): 16}
FEL24 EXCLUDED 07/7 branch {('position pop', 'dragged card pointer-follow (including takeover on board entry)'): 32, ('position pop', 'play flight'): 16}
FEL24 DETECTOR 07/7 release={'isolated step': 1, 'order flip': {'handoff': 34, 'rest_return': 13, 'other': 0}, 'position pop': 98, 'scale pop': 103, 'simultaneous hover lifts': 0} branch={'order flip': {'handoff': 34, 'rest_return': 10, 'other': 0}, 'simultaneous hover lifts': 248} PASS
FEL24 HOVER SEQUENCE 12/10 sweep frames=1406 identical PASS
FEL24 HOVER SEQUENCE 12/10 drag frames=758 identical PASS
FEL24 EXCLUDED 12/10 release {('position pop', 'dragged card pointer-follow (including takeover on board entry)'): 4, ('position pop', 'play flight'): 18}
FEL24 EXCLUDED 12/10 branch {('position pop', 'dragged card pointer-follow (including takeover on board entry)'): 4, ('position pop', 'play flight'): 18}
FEL24 DETECTOR 12/10 release={'isolated step': 3, 'order flip': {'handoff': 52, 'rest_return': 19, 'other': 0}, 'position pop': 144, 'scale pop': 148, 'simultaneous hover lifts': 0} branch={'order flip': {'handoff': 52, 'rest_return': 16, 'other': 0}, 'simultaneous hover lifts': 336} PASS
FEL24 REDUCED MOTION 05/5 sweep frames=1262 identical PASS
FEL24 HAND GLIDE PASS cases=9
FEL24 SNAPBACK 02/3 hand-release proxy_frames=9 aim_cleared=1 landed=1 PASS
FEL24 SNAPBACK 02/3 right-click proxy_frames=9 aim_cleared=1 landed=1 PASS
FEL24 SNAPBACK 02/3 escape proxy_frames=9 aim_cleared=1 landed=1 PASS
FEL24 FINAL DETECTOR RECHECK PASS cases=9
```

[Matrix runner log](captures/feedback1-matrix.log)
