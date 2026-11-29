# drr-11 round 1

The socket disc reads `root_radius_raw` from each view in `tail_path.json`. The proof projects each sampled tail texel centre back to its bone's bind coordinates and measures the distance from the joint in raw painting pixels. The root always counts as air. The rest of the tail retains the existing planted-part rule. The separately painted socket and paw rules are inherited.

| View | Approved root pixels at rest | Approved floor pixels at rest | Approved pixels outside at rest | Blockout rest | Blockout clips |
| --- | ---: | ---: | ---: | --- | --- |
| Front | 470 | 2,200 | 494 | PASS, 3.236315 px minimum margin | PASS |
| Rear | 503 | 2,251 | 1,383 | PASS, 5.369969 px minimum margin | PASS |

Both blockout paths have zero outside paw pixels. Walk and death retain their exemptions. Disabling the root disc for the front guide's headless sweep reproduces the 53 outside pixels at rest. The full authored roar sweep measured a peak of 105 outside pixels with the disc disabled. Both fell to zero with the owner's disc enabled.

## Files changed

- `tools/drr11/tail_path.json` adds `root_radius_raw: 75` to both entries. Every owner-supplied point matches HEAD.
- `tools/drr11/measure.py` classifies the root and shares the same contact report between guides and installer candidates.
- `tools/drr11/guide.py` prints the approved root count, the blockout clip rows and the combined verdict.
- `tools/drr11/install_tail.py` supplies the same raw registration to the staged candidate measurement.
- `tools/drr11/result_1.md` records the proof.

The changes are uncommitted. No new design placeholders or defaults were needed. The native launcher and masked composite recipe are the round 0 versions.

## Artifacts

- Front [guide](../../output/drr11/round-1/guide_front.png), [blockout](../../output/drr11/round-1/blockout_front.png), [mask](../../output/drr11/round-1/edit_mask_front.png), [clip log](../../output/drr11/round-1/guide-front-verified.log) and [installer log](../../output/drr11/round-1/install-front.log)
- Rear [guide](../../output/drr11/round-1/guide_rear.png), [blockout](../../output/drr11/round-1/blockout_rear.png), [mask](../../output/drr11/round-1/edit_mask_rear.png), [clip log](../../output/drr11/round-1/guide-rear-verified.log) and [installer log](../../output/drr11/round-1/install-rear.log)

## Commands

Run from `/Users/borgerding/workspace/Labyrinth.worktrees/drr-11`.

```sh
round="$PWD/output/drr11/round-1"
tools/drr11/headless.sh --geometry-only "$round"
for view in front rear; do
    /usr/bin/time -p env PYTHONDONTWRITEBYTECODE=1 python3 tools/drr11/guide.py "$view" --geometry "$round/geometry.json" --out "$round"
done
for view in front rear; do
    PYTHONDONTWRITEBYTECODE=1 python3 -u tools/drr11/install_tail.py --view "$view" --edit "$round/blockout_$view.png" --dry-run --out "$round/install-$view"
done
PYTHONDONTWRITEBYTECODE=1 python3 tests/test_art_identity_gate.py
LABYRINTH_TASK_ID=drr-11 PYTHONDONTWRITEBYTECODE=1 python3 -m unittest tests.test_approved_content_manifest
python3 tools/godot_task_runner.py --task-id drr-11 --stream -- godot --headless --path . --script tools/drr01/focused.gd
LABYRINTH_TASK_ID=drr-11 PYTHONDONTWRITEBYTECODE=1 python3 tools/run_python_suite.py --changed-since HEAD --shards 1 --output-dir "$round/python-default"
```

Both installer dry runs used the round 0 geometry cache at `output/drr11/geometry.json`. The fresh headless geometry was byte-identical to the cache. The verified guide runs took 4.59 s front and 4.46 s rear.

## Open items

The approved tail paint still exceeds the inset in both rests. The installer rehearsals use grey blockouts and software rest previews. The owner-supplied paint and native rebake remain pending.

## Observed proof

### Front guide

```text
DRR11 CHAIN front raw_to_screen=[0.254828828,0.000000000,876.832118502;0.000000000,0.254843032,237.962594639]
DRR11 ROOT front radius_raw=75 root_px=470
DRR11 TAIL_NOW front rest floor_px=2200 outside_px=494 max_outside_px=494 air_px=695
DRR11 BLOCKOUT front floor_px=1616 outside_px=0 min_margin_px=3.236315 PASS air_px=701
DRR11 EDIT_BOX front box=[340,865,1029,1126]
DRR11 BLOCKOUT_CLIP front death frames=40 tail_floor_px=38560 outside_px=626 max_outside_px=34 worst=tail_socket@25 EXEMPT air_px=63051
DRR11 BLOCKOUT_CLIP front hit frames=23 tail_floor_px=37192 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=16348
DRR11 BLOCKOUT_CLIP front idle frames=121 tail_floor_px=196464 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=85792
DRR11 BLOCKOUT_CLIP front lance frames=56 tail_floor_px=90496 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=39256
DRR11 BLOCKOUT_CLIP front mantle frames=30 tail_floor_px=48480 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=21030
DRR11 BLOCKOUT_CLIP front rest frames=1 tail_floor_px=1616 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=701
DRR11 BLOCKOUT_CLIP front roar frames=115 tail_floor_px=186665 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=81481
DRR11 BLOCKOUT_CLIP front storm frames=37 tail_floor_px=59792 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=25937
DRR11 BLOCKOUT_CLIP front talon frames=35 tail_floor_px=56560 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=24535
DRR11 BLOCKOUT_CLIP front walk frames=51 tail_floor_px=82695 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT air_px=36359
DRR11 PAWS front outside_px=0
DRR11 BLOCKOUT_CLIPS front PASS
real 4.59
user 4.04
sys 0.19
```

### Rear guide

```text
DRR11 CHAIN rear raw_to_screen=[0.219902243,0.000000000,871.439941466;0.000000000,0.220349989,285.734045827]
DRR11 ROOT rear radius_raw=75 root_px=503
DRR11 TAIL_NOW rear rest floor_px=2251 outside_px=1383 max_outside_px=1383 air_px=705
DRR11 BLOCKOUT rear floor_px=1965 outside_px=0 min_margin_px=5.369969 PASS air_px=706
DRR11 EDIT_BOX rear box=[233,748,983,1168]
DRR11 BLOCKOUT_CLIP rear death frames=40 tail_floor_px=29526 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT air_px=76700
DRR11 BLOCKOUT_CLIP rear hit frames=23 tail_floor_px=45560 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=16294
DRR11 BLOCKOUT_CLIP rear idle frames=121 tail_floor_px=238415 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=85035
DRR11 BLOCKOUT_CLIP rear lance frames=56 tail_floor_px=110040 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=39536
DRR11 BLOCKOUT_CLIP rear mantle frames=30 tail_floor_px=58950 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=21180
DRR11 BLOCKOUT_CLIP rear rest frames=1 tail_floor_px=1965 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=706
DRR11 BLOCKOUT_CLIP rear roar frames=115 tail_floor_px=227231 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=80908
DRR11 BLOCKOUT_CLIP rear storm frames=37 tail_floor_px=72705 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=26122
DRR11 BLOCKOUT_CLIP rear talon frames=35 tail_floor_px=68775 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=24710
DRR11 BLOCKOUT_CLIP rear walk frames=51 tail_floor_px=101208 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT air_px=36113
DRR11 PAWS rear outside_px=0
DRR11 BLOCKOUT_CLIPS rear PASS
real 4.46
user 3.51
sys 0.19
```

### Shared rule and geometry checks

```text
DRR01 FIGHT DRY RUN rest_front PASS frames=1
DRR11 OWNER_PATHS PASS unchanged_points=2
DRR11 ROOT_REGRESSION front rest_outside=53->0 roar_peak_outside=105->0 PASS
DRR11 STAGED_REPLAY front PASS
DRR11 STAGED_REPLAY rear PASS
```

<details>
<summary>Front installer dry-run receipts</summary>

```text
DRR11 CANDIDATE /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/round-1/install-front
DRR11 OUTSIDE_EDIT changed_px=0
ART IDENTITY REPLAY: PASS /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/round-1/install-front/project/spec/art_identity/adoptions/iskaldra/front/kit.json
DRR11 REGISTERED front tail_polygons=97 protected_border_px=28
DRR01 SOURCE front bbox=(20, 22, 237, 245) owned=13 rigid=17 meshes=4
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
DRR11 FOOTPRINT front death frames=40 tail_floor_px=38103 outside_px=528 max_outside_px=28 worst=tail_socket@25 EXEMPT air_px=62365
DRR11 FOOTPRINT front hit frames=23 tail_floor_px=37213 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=15748
DRR11 FOOTPRINT front idle frames=121 tail_floor_px=196581 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=82089
DRR11 FOOTPRINT front lance frames=56 tail_floor_px=90552 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=37744
DRR11 FOOTPRINT front mantle frames=30 tail_floor_px=48510 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=20220
DRR11 FOOTPRINT front rest frames=1 tail_floor_px=1617 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=674
DRR11 FOOTPRINT front roar frames=115 tail_floor_px=186771 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=77947
DRR11 FOOTPRINT front storm frames=37 tail_floor_px=59829 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=24938
DRR11 FOOTPRINT front talon frames=35 tail_floor_px=56595 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=23590
DRR11 FOOTPRINT front walk frames=51 tail_floor_px=82739 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT air_px=34886
DRR11 PAWS front outside_px=0
DRR01 death front frames=40 budget=PASS tears=0
DRR01 hit front frames=23 budget=PASS tears=0
DRR01 idle front frames=121 budget=PASS tears=0
DRR01 lance front frames=56 budget=PASS tears=0
DRR01 mantle front frames=30 budget=PASS tears=0
DRR01 rest front frames=1 budget=PASS tears=0
DRR01 roar front frames=115 budget=PASS tears=0
DRR01 storm front frames=37 budget=PASS tears=0
DRR01 talon front frames=35 budget=PASS tears=0
DRR01 walk front frames=51 budget=PASS tears=0
DRR11 REST front check PASS
DRR11 REST front software_preview=PASS native=PENDING
RECORDED-RESTS 2 file(s)
CHECK-OK
DRR11 SHADOW PASS entries=1 cache=updated
DRR11 SHEET front /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/round-1/install-front/review_front.png
DRR11 BLOCKOUT_INSTALL front PASS
```

</details>

<details>
<summary>Rear installer dry-run receipts</summary>

```text
DRR11 CANDIDATE /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/round-1/install-rear
DRR11 OUTSIDE_EDIT changed_px=0
ART IDENTITY REPLAY: PASS /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/round-1/install-rear/project/spec/art_identity/adoptions/iskaldra/rear/kit.json
DRR11 REGISTERED rear tail_polygons=120 protected_border_px=56
DRR01 SOURCE rear bbox=(33, 16, 223, 235) owned=13 rigid=18 meshes=4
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
DRR11 FOOTPRINT rear death frames=40 tail_floor_px=29423 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT air_px=76242
DRR11 FOOTPRINT rear hit frames=23 tail_floor_px=45381 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=16230
DRR11 FOOTPRINT rear idle frames=121 tail_floor_px=237489 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=84626
DRR11 FOOTPRINT rear lance frames=56 tail_floor_px=109592 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=39200
DRR11 FOOTPRINT rear mantle frames=30 tail_floor_px=58710 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=21000
DRR11 FOOTPRINT rear rest frames=1 tail_floor_px=1957 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=700
DRR11 FOOTPRINT rear roar frames=115 tail_floor_px=226245 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=80689
DRR11 FOOTPRINT rear storm frames=37 tail_floor_px=72409 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=25900
DRR11 FOOTPRINT rear talon frames=35 tail_floor_px=68495 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=24500
DRR11 FOOTPRINT rear walk frames=51 tail_floor_px=100799 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT air_px=36019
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
DRR11 SHEET rear /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/round-1/install-rear/review_rear.png
DRR11 BLOCKOUT_INSTALL rear PASS
```

</details>

### Focused checks

The first approved-content run reached the existing 30-second pack timeout while checks were running in parallel. The manifest passed when rerun by itself. The test and its timeout stayed at the checked-in values. [First manifest attempt](../../output/drr11/round-1/approved-manifest.log) · [Manifest retry](../../output/drr11/round-1/approved-manifest-retry.log) · [Art gate](../../output/drr11/round-1/art-gate.log) · [Focused Godot](../../output/drr11/round-1/focused.log)

```text
Ran 112 tests in 315.993s
OK
error: command timed out after 30 seconds.
Ran 1 test in 41.879s
FAILED (failures=1)
Ran 1 test in 34.360s
OK
DRR01 FOCUSED GODOT PASS failures=0
```

### Python default group

The only failure was `test_killing_runner_mid_godot_test_leaves_no_godot_child`. The isolated retry failed on the same five-second startup assertion. A separate headless probe with the same minimal SceneTree wrote its startup marker after 10.267 s and the runner handled SIGTERM. The test and runner files match HEAD. The suite's optional timing-cache write was denied by the read-only Git metadata sandbox. [Default group](../../output/drr11/round-1/python-default.log) · [Isolated retry](../../output/drr11/round-1/runner-test-retry.log) · [Startup diagnostic](../../output/drr11/round-1/runner-startup-diagnostic.log)

```sh
LABYRINTH_TASK_ID=drr-11 PYTHONDONTWRITEBYTECODE=1 python3 -m unittest tests.test_godot_task_runner.GodotTaskRunnerTests.test_killing_runner_mid_godot_test_leaves_no_godot_child
```

```text
INPUT GROUP default: always run
SELECTED MODULES: 23 of 59
SHARD 1 COMPLETE: 196 tests; 192.225s
PASS: Rules text lint (16 existing hits)
FAIL: test_killing_runner_mid_godot_test_leaves_no_godot_child (test_godot_task_runner.GodotTaskRunnerTests)
AssertionError: False is not true : Child did not start
Ran 196 tests in 193.163s
FAILED (failures=1)
Ran 1 test in 5.204s
FAILED (failures=1)
DRR11 RUNNER_STARTUP_DIAGNOSTIC ready=True elapsed_s=10.267 test_deadline_s=5
DRR11 RUNNER_STARTUP_DIAGNOSTIC runner_exit=143
```
