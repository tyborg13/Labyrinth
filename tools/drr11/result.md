# drr-11 Iskaldra tail repaint tools

Medium-risk boss art tooling. The implementation is uncommitted on `codex/drr-11` at base `dc4820ebf`. Both synthetic edits ran in scratch trees under `output/drr11/final/`.

## Acceptance

| Step | Result |
| --- | --- |
| 1. Measure the approved paint | The affine includes the exact integer BOX dimensions and crop offsets, the rear's nearest-neighbour registration, and the production rest bind, 1.78 art scale and board camera. The front rest has 540 outside pixels and the rear has 1,383. The real-encounter headless rest takes independently reproduced both counts. |
| 2. Draw the guide and blockout | The rear guide shows the 4-tile diamond, 3 px inset, current ownership and filled seed. The blockout keeps the stump and places the flat grey tail over green removal paint. The seeded rear path follows today's tail. The owner supplies the curled path in the same data file. A cached rear iteration took 1.23 s. |
| 3. Derive the edit region | The rear edit box is `[233,748,635,1168]` in half-open raw coordinates. The mask is the old/new union dilated by 3 raw px. The current seed still projects outside the inset by 1,137 screen pixels at rest. |
| 4. Stage a masked edit | The gate replays the byte-bound mask and edit in the approved processing frame. The installer traces ownership on the registered grid, runs the drr-01 case builder and cutout validator, stages through drr-01, and checks density, pins, the shadow entry and adoption bindings. The grey candidate changed zero raw pixels outside the mask. All 39 non-tail textures had `mean_abs=0`, and no paw pixels crossed the inset in required rear clips. The pose audit recorded `budget=PASS tears=0` in all ten clips. Walk and death are reported as exempt. Airborne tail pixels are counted separately. Dry runs load the staged rig and write a software rest preview. An install runs the native rest probe before recording native density results and promoting the changes. |
| 5. Prove the installer | `DRR11 IDENTITY PASS` confirms byte identity across the original adoption, case, staging and density outputs. `DRR11 BLOCKOUT_INSTALL rear FAIL` is the measured containment result for the grey seed after successful staging and validation. |

## Artifacts

- [Rear guide](../../output/drr11/final/guide_rear.png), [blockout](../../output/drr11/final/blockout_rear.png), [binary mask](../../output/drr11/final/edit_mask_rear.png), and [box](../../output/drr11/final/edit_box_rear.json)
- [Grey candidate art-gate sheet](../../output/drr11/final/blockout-install/review_rear.png) and [pose audit](../../output/drr11/final/blockout-install/pose_audit.json)
- [Headless fixture](../../output/drr11/final/fixture.json), [pose and board geometry](../../output/drr11/final/geometry.json), and [full proof log](../../output/drr11/final.log)
- [Headless encounter take log](../../output/drr11/native-rehearsal.log) and [crop packer rehearsal](../../output/drr11/crop-rehearsal/) using the retained drr-05 Option A stills

## Headless commands

Run from `/Users/borgerding/workspace/Labyrinth.worktrees/drr-11`. Use a fresh output directory for another installer proof.

```sh
tools/drr11/headless.sh "$PWD/output/drr11/final"
tools/drr11/native.sh . "$PWD/output/drr11/native-rehearsal" --dry-run
/usr/bin/time -p env PYTHONDONTWRITEBYTECODE=1 python3 tools/drr11/guide.py rear --out output/drr11/guide-timing
PYTHONDONTWRITEBYTECODE=1 python3 tests/test_art_identity_gate.py
LABYRINTH_TASK_ID=drr-11 PYTHONDONTWRITEBYTECODE=1 python3 -m unittest tests.test_approved_content_manifest
python3 tools/godot_task_runner.py --task-id drr-11 --stream -- godot --headless --path . --script tools/drr01/focused.gd
LABYRINTH_TASK_ID=drr-11 PYTHONDONTWRITEBYTECODE=1 python3 tools/run_python_suite.py --changed-since HEAD --shards 1 --output-dir "$PWD/output/drr11/python-default"
PYTHONDONTWRITEBYTECODE=1 python3 tests/test_rules_text_lint.py
```

`python3 tools/drr11/guide.py rear` uses `output/drr11/geometry.json` and writes beside it. It captures geometry once if the file is missing. Each point in `tail_path.json` is `[raw_x, raw_y, full_width]` in the painting's pixels, running from the socket to the tip. Use `--geometry` and `--out` to select other evidence paths.

## Proof for the design owner

For the approved edit, set `edit` to the full-size PNG's path. The installer performs the native rest rebake and prints the review sheet path. An optional `--review` JSON carries the owner approval, the judge receipt and the metric exceptions for the art gate.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-11 && python3 tools/drr11/install_tail.py --view rear --edit "$edit"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-11 && tools/drr11/native.sh "$PWD/../drr-05" "$PWD/output/drr11/native"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-11 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-11 --run-id drr-11-inspection --manifest "$PWD/output/drr11/inspection.json" --scenario dragon --dragon-id iskaldra --dragon-case encounter --dragon-depth 4 --launch
```

The native launcher generates its own verified depth-4 encounter, captures at 1920×1080 and 100% UI scale with `LABYRINTH_CEL_LOOK=all`, and writes matched A/V underneath `output/drr11/native/`. Each rest directory under `{release,branch}/rest_{front,back}/` contains the full frame, the 1× and 3× crops and a separate `*_3x_footprint.png`. The footprint overlay is one yellow pixel wide at the exported 3× resolution.

## Files changed

- `tools/drr11/guide.py`, `measure.py` and `tail_path.json`
- `tools/drr11/install_tail.py`, `rebuild.py`, `rebake.gd`, `rebake.gd.uid` and `rebake_contract.json`
- `tools/drr11/headless.sh`, `native.sh`, `native_pack.py`, `rest_contract.json` and this report
- `tools/art_identity_gate.py`, `spec/visual_identity_gate.md` and `tests/test_art_identity_gate.py`

## Chosen defaults

- The guide uses yellow for the outer diamond, cyan for the inset and white for the old ownership outline. The blockout colours follow the brief. The trace uses the supplied painting as its seed.
- The region trace recovers the raw fringe up to one registered sampling cell. The installer allows two registered cells for reduction-filter edge coverage and preserves the existing body pixels at the tail boundary.
- Native rest takes use the inherited drr-05 60-frame hold. Proof crops include 8 px of context around the witness and diamond. The runner uses the drr-05 MovieWriter timeout of 120 s. The rest contracts use luma range and standard deviation floors of 12 and 2 in the encounter region, and 20 and 5 for the isolated 255×255 rebake.

## Open issues

- `TODO_DESIGN_front_tail` records the front rest spill of 540 screen pixels. A front path and paint are pending. A future changed front rest will also need a provenance decision for the protected catalog still and portrait, which currently derive from the approved front rest.
- `TODO_DESIGN_tail_art_gate_review` marks the candidate adoption until the owner supplies the new paint's review receipt.
- The owner still needs to supply the curled rear paint and run the native rebake and encounter captures. This sandbox has no window-server access.
- The Python group passed. Its optional timing-cache update was denied by the read-only Git metadata sandbox. The headless runner also logged macOS certificate lookup and some inherited fight shutdown diagnostics. The commands completed with the test results below.

## Observed headless receipts

<details>
<summary>Installer, registration, footprint and rig output</summary>

```text
DRR01 FIGHT DRY RUN rest_front PASS frames=1
DRR11 CHAIN front raw_to_screen=[0.254828828,0.000000000,876.832118502;0.000000000,0.254843032,237.962594639]
DRR11 TAIL_NOW front rest floor_px=2670 outside_px=540 max_outside_px=540 air_px=610
TODO_DESIGN_front_tail floor_px=2670 outside_px=540 max_outside_px=540
DRR11 CHAIN rear raw_to_screen=[0.219902243,0.000000000,871.439941466;0.000000000,0.220349989,285.734045827]
DRR11 TAIL_NOW rear rest floor_px=2754 outside_px=1383 max_outside_px=1383 air_px=691
DRR11 BLOCKOUT rear floor_px=2383 outside_px=1137 min_margin_px=-27.723837 FAIL air_px=691
DRR11 EDIT_BOX rear box=[233,748,635,1168]
DRR11 CANDIDATE /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/final/identity
DRR11 OUTSIDE_EDIT changed_px=0
ART IDENTITY REPLAY: PASS /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/final/identity/project/spec/art_identity/adoptions/iskaldra/rear/kit.json
DRR01 SOURCE rear bbox=(33, 16, 223, 246) owned=13 rigid=18 meshes=4
DRR11 PARTS_UNCHANGED head mean_abs=0 view=front
DRR11 PARTS_UNCHANGED wing_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED wing_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED talon_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED talon_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED arm_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED arm_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED foot_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED leg_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED foot_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED leg_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED torso mean_abs=0 view=front
DRR11 PARTS_UNCHANGED neck_socket mean_abs=0 view=front
DRR11 PARTS_UNCHANGED wing_socket_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED wing_socket_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED arm_socket_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED arm_socket_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED hip_fill_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED hip_fill_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED head mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED wing_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED wing_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED talon_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED talon_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED arm_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED arm_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED foot_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED leg_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED foot_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED leg_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED torso mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED neck_socket mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED wing_socket_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED wing_socket_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED arm_socket_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED arm_socket_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED hip_fill_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED hip_fill_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED pelvic_bridge mean_abs=0 view=rear
DRR11 FOOTPRINT rear death frames=40 tail_floor_px=40924 outside_px=21105 max_outside_px=1469 worst=tail@13 EXEMPT air_px=82917
DRR11 FOOTPRINT rear hit frames=23 tail_floor_px=62618 outside_px=32677 max_outside_px=1484 worst=tail@6 FAIL air_px=15969
DRR11 FOOTPRINT rear idle frames=121 tail_floor_px=329449 outside_px=160709 max_outside_px=1384 worst=tail@3 FAIL air_px=83276
DRR11 FOOTPRINT rear lance frames=56 tail_floor_px=154224 outside_px=77448 max_outside_px=1383 worst=tail@0 FAIL air_px=38696
DRR11 FOOTPRINT rear mantle frames=30 tail_floor_px=82620 outside_px=41490 max_outside_px=1383 worst=tail@0 FAIL air_px=20730
DRR11 FOOTPRINT rear rest frames=1 tail_floor_px=2754 outside_px=1383 max_outside_px=1383 worst=tail@0 FAIL air_px=691
DRR11 FOOTPRINT rear roar frames=115 tail_floor_px=313786 outside_px=142918 max_outside_px=1444 worst=tail@25 FAIL air_px=79463
DRR11 FOOTPRINT rear storm frames=37 tail_floor_px=101898 outside_px=51171 max_outside_px=1383 worst=tail@0 FAIL air_px=25567
DRR11 FOOTPRINT rear talon frames=35 tail_floor_px=96390 outside_px=48405 max_outside_px=1383 worst=tail@0 FAIL air_px=24185
DRR11 FOOTPRINT rear walk frames=51 tail_floor_px=138824 outside_px=66902 max_outside_px=1397 worst=tail@49 EXEMPT air_px=35412
DRR11 PAWS rear outside_px=0
DRR01 death rear frames=40 budget=PASS tears=0
DRR01 hit rear frames=23 budget=PASS tears=0
DRR01 idle rear frames=121 budget=PASS tears=0
DRR01 lance rear frames=56 budget=PASS tears=0
DRR01 mantle rear frames=30 budget=PASS tears=0
DRR01 rest rear frames=1 budget=PASS tears=0
DRR01 roar rear frames=115 budget=PASS tears=0
DRR01 storm rear frames=37 budget=PASS tears=0
DRR01 talon rear frames=35 budget=PASS tears=0
DRR01 walk rear frames=51 budget=PASS tears=0
DRR11 REST rear check PASS
RECORDED-RESTS 2 file(s)
CHECK-OK
DRR11 SHADOW PASS entries=1 cache=identical
DRR11 IDENTITY PASS
DRR11 CANDIDATE /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/final/blockout-install
DRR11 OUTSIDE_EDIT changed_px=0
ART IDENTITY REPLAY: PASS /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/final/blockout-install/project/spec/art_identity/adoptions/iskaldra/rear/kit.json
DRR11 REGISTERED rear tail_polygons=1 protected_border_px=37
DRR01 SOURCE rear bbox=(33, 16, 223, 244) owned=13 rigid=18 meshes=4
DRR11 PARTS_UNCHANGED head mean_abs=0 view=front
DRR11 PARTS_UNCHANGED wing_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED wing_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED talon_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED talon_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED arm_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED arm_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED foot_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED leg_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED foot_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED leg_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED torso mean_abs=0 view=front
DRR11 PARTS_UNCHANGED neck_socket mean_abs=0 view=front
DRR11 PARTS_UNCHANGED wing_socket_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED wing_socket_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED arm_socket_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED arm_socket_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED hip_fill_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED hip_fill_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED head mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED wing_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED wing_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED talon_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED talon_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED arm_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED arm_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED foot_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED leg_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED foot_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED leg_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED torso mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED neck_socket mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED wing_socket_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED wing_socket_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED arm_socket_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED arm_socket_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED hip_fill_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED hip_fill_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED pelvic_bridge mean_abs=0 view=rear
DRR11 FOOTPRINT rear death frames=40 tail_floor_px=35319 outside_px=17281 max_outside_px=1193 worst=tail@14 EXEMPT air_px=73164
DRR11 FOOTPRINT rear hit frames=23 tail_floor_px=54020 outside_px=26676 max_outside_px=1200 worst=tail@2 FAIL air_px=15553
DRR11 FOOTPRINT rear idle frames=121 tail_floor_px=284340 outside_px=132855 max_outside_px=1142 worst=tail@12 FAIL air_px=81157
DRR11 FOOTPRINT rear lance frames=56 tail_floor_px=132888 outside_px=63672 max_outside_px=1137 worst=tail@0 FAIL air_px=37632
DRR11 FOOTPRINT rear mantle frames=30 tail_floor_px=71190 outside_px=34110 max_outside_px=1137 worst=tail@0 FAIL air_px=20160
DRR11 FOOTPRINT rear rest frames=1 tail_floor_px=2373 outside_px=1137 max_outside_px=1137 worst=tail@0 FAIL air_px=672
DRR11 FOOTPRINT rear roar frames=115 tail_floor_px=270055 outside_px=116976 max_outside_px=1193 worst=tail@23 FAIL air_px=77174
DRR11 FOOTPRINT rear storm frames=37 tail_floor_px=87801 outside_px=42069 max_outside_px=1137 worst=tail@0 FAIL air_px=24864
DRR11 FOOTPRINT rear talon frames=35 tail_floor_px=83055 outside_px=39795 max_outside_px=1137 worst=tail@0 FAIL air_px=23520
DRR11 FOOTPRINT rear walk frames=51 tail_floor_px=119474 outside_px=54850 max_outside_px=1143 worst=tail@26 EXEMPT air_px=34475
DRR11 PAWS rear outside_px=0
DRR01 death rear frames=40 budget=PASS tears=0
DRR01 hit rear frames=23 budget=PASS tears=0
DRR01 idle rear frames=121 budget=PASS tears=0
DRR01 lance rear frames=56 budget=PASS tears=0
DRR01 mantle rear frames=30 budget=PASS tears=0
DRR01 rest rear frames=1 budget=PASS tears=0
DRR01 roar rear frames=115 budget=PASS tears=0
DRR01 storm rear frames=37 budget=PASS tears=0
DRR01 talon rear frames=35 budget=PASS tears=0
DRR01 walk rear frames=51 budget=PASS tears=0
DRR11 REST rear check PASS
DRR11 REST rear software_preview=PASS native=PENDING
RECORDED-RESTS 2 file(s)
CHECK-OK
DRR11 SHADOW PASS entries=1 cache=identical
DRR11 SHEET rear /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/final/blockout-install/review_rear.png
DRR11 BLOCKOUT_INSTALL rear FAIL
DRR11 READY tools=4
```

</details>

### Focused checks

```text
Ran 112 tests in 163.442s
OK
Ran 1 test in 13.127s
OK
DRR01 FOCUSED GODOT PASS failures=0
INPUT GROUP default: always run
SELECTED MODULES: 23 of 59
SHARD 1 COMPLETE: 196 tests; 100.849s
Ran 196 tests in 101.306s
OK
Ran 3 tests in 0.138s
OK
PASS: Rules text lint (16 existing hits)
DRR11 CROP_REHEARSAL rest_back 1x=282x255 3x=846x765 yellow_px=1561 PASS
DRR11 CROP_REHEARSAL rest_front 1x=282x274 3x=846x822 yellow_px=1561 PASS
DRR11 NATIVE rest_back lacks its measured Iskaldra witness
DRR11 CANDIDATE_REPLAY rear PASS
DRR11 SOURCE_CHECK python=5 json=3 PASS
real 1.23
```

- [Art gate](../../output/drr11/art-gate.log) and [approved-content manifest](../../output/drr11/approved-manifest.log)
- [Focused Godot](../../output/drr11/focused.log), [Python default group](../../output/drr11/python-default.log) and [rules text lint](../../output/drr11/rules-text.log)
- [Guide timing](../../output/drr11/guide-timing.log)

### Headless encounter rehearsal

All twelve Godot takes wrote Iskaldra witnesses, including the 240-frame idle. The shell was edited while that run was active, and the original process exited 127 after the last take. The final launcher replayed the saved fixture and all twelve take receipts and exited 0. [Engine log](../../output/drr11/native-rehearsal.log) · [Launcher replay](../../output/drr11/launcher-replay.log)

```text
DRR01 FIGHT DRY RUN rest_back PASS frames=60
DRR11 TAKE rest_back iskaldra_frames=60 HEADLESS PASS
DRR01 FIGHT DRY RUN rest_front PASS frames=60
DRR11 TAKE rest_front iskaldra_frames=60 HEADLESS PASS
DRR01 FIGHT DRY RUN idle PASS frames=240
DRR11 TAKE idle iskaldra_frames=240 HEADLESS PASS
DRR01 FIGHT DRY RUN walk_front PASS frames=23
DRR11 TAKE walk_front iskaldra_frames=23 HEADLESS PASS
DRR01 FIGHT DRY RUN walk_rear PASS frames=12
DRR11 TAKE walk_rear iskaldra_frames=12 HEADLESS PASS
DRR01 FIGHT DRY RUN lance PASS frames=88
DRR11 TAKE lance iskaldra_frames=88 HEADLESS PASS
DRR01 FIGHT DRY RUN storm PASS frames=88
DRR11 TAKE storm iskaldra_frames=88 HEADLESS PASS
DRR01 FIGHT DRY RUN mantle PASS frames=59
DRR11 TAKE mantle iskaldra_frames=59 HEADLESS PASS
DRR01 FIGHT DRY RUN talon PASS frames=46
DRR11 TAKE talon iskaldra_frames=46 HEADLESS PASS
DRR01 FIGHT DRY RUN roar PASS frames=114
DRR11 TAKE roar iskaldra_frames=114 HEADLESS PASS
DRR01 FIGHT DRY RUN hit PASS frames=26
DRR11 TAKE hit iskaldra_frames=26 HEADLESS PASS
DRR01 FIGHT DRY RUN death PASS frames=87
DRR11 TAKE death iskaldra_frames=87 HEADLESS PASS
tools/drr11/native.sh: line 64: pack.py: command not found
```
