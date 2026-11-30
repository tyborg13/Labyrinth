# drr-15 round 2

## 1. Rear scale and contact

Back-6 still registers to the four-sole centroid at source
`(113.737434, 199.687286)`. The board switches to rear art scale
`2.3088` with the painting, including for the rear rest silhouette,
intent-chip soles, body effects, and death dissolve. Ground contact
projects the same source capsule through the smaller board rect. Its
source half-width is `30.136155` px and its scaled half-width is
`23.506201` in units of the prior rear projection. The shared textured
shadow still uses the front rest. The rear density record now measures
at art scale `2.3088` with grid `0.65`.

Every factor from `0.83` through `0.78` fails the rest mask check, so
the prescribed fallback is `0.78`. Drawn height is `1.036645` times
the front, beneath the `1.10` limit. The art gate's absolute large band
is `226–255`. Its live rear measurement is `475.6128`, and the
front's approved scale gives `458.8`. The supplied factor range
cannot reach that band. The review retains the failed height check.

The footprint audit checks complete paw texels against the 3 px inset
in both reflections. During walk it samples the live gait and uses the
authored stance flags. Death is exempt from the size result. At the
fallback, three paws clear the inset. The near foreclaw reaches
`17.580324` screen px past the inset on walk frame 25 in the
unreflected view. Each other paw has zero spill.
[Rest witness](../../output/drr15/round2/spill_rest.png) ·
[Walk witness](../../output/drr15/round2/spill_walk.png).

## 2. Lavender patch and original paint

The opaque lavender came from the flat floor arrow for the **resolving
enemy movement path**. Its graded polygons use `ENEMY_PATH_PREVIEW_COLOR`
(`#b78cff`). The arrow shows through the gap in the rear silhouette.
The matching saved pose's rigid parts and skinned joins are transparent
at the violet pixels. Zekarion's rear resolving walk erases that
presentation's `path_tiles` entry before submission. The front walk,
tactical route forecasts and movement audio retain their existing paths.
[Round 1 witness](../../output/drr15/round1/director/walk_rear_violet_patch.png) ·
[Native frame paired with the projected body mask](../../output/drr15/round2/recovery_034.png).

The flat audit also caught small opaque regions on the wings and legs
where density cleanup reduced the source's luma variation. The density
partition now binds the registered back-6 alpha mask and preserves its
exact RGB texels through production staging. It uses the same hidden
paint donors, mesh weights, shoulder pivots and motion. No paint was
added. The proof samples fully opaque regions of at least 12 source
pixels with luma standard deviation below 2, then compares their
corresponding texels to the gate-processed approved raw. The ribbon
check independently inspects the board presentation and old path
geometry.

## Implementation and records

- `scripts/actor_presentation.gd`, `scripts/combat_board_view.gd`,
  `scripts/zekarion_cutout/renderer.gd` apply the rear-only scale and
  compensate the live walk stride for the scaled source pixels.
- `scripts/run_scene.gd` delegates Zekarion's movement presentation
  to `scripts/zekarion_cutout/action.gd`, which suppresses only the
  rear resolving ribbon.
- `tools/drr15/adopt.py`, `stage.py`, `sizing.py`, `sample.gd`,
  `geometry.gd`, `proof.py`, `flat_audit.py`, `fight.gd` replay
  and measure the change.
- Zekarion's production `assets/units/zekarion_cutout/rear/` parts and
  rest, its `rear.json` rest binding, the single rear cache entry in
  `assets/generated/unit_shadow_cache.res`, his density partitions,
  approved pins, and rear art-identity records are staged. The front
  rest receipt will refresh its combined assembly hash after the
  native rear readback.
- `spec/visual_identity_gate.md` records the standing dragon rear size
  rule. `spec/zekarion_cutout_runtime.md` records Zekarion's runtime
  behavior. `tools/drr15/design_pending.json` tracks the open items.

The stage retains the gate's front/rear sheet and its common-scale
reference row. The companion review JSON records the actual per-facing
board art scales, all measured checks, the rear-consistency results,
and the reasons for failures. The real-size comparison belongs to the
depth-20 native capture.
[Art gate sheet](../../spec/art_identity/adoptions/zekarion/rear/review.png) ·
[Measurements](../../spec/art_identity/adoptions/zekarion/rear/review.json).

## Chosen defaults

The existing fixture uses depth 20, a 1920×1080 viewport, 100% UI scale,
60 Hz sampling, and FX seed 15. The ribbon probe samples two screen
pixel centers from the recorded walk. The raster proof uses Rec. 709
luma, nearest texel sampling at pixel centers, 4-neighbor regions, and
the production rig's 512 px canvas with 128 px padding.

## Open items

- `TODO_DESIGN_zekarion_rear_spill`. The prescribed minimum scale
  holds the centroid, and the near foreclaw still crosses the inset.
- `TODO_DESIGN_zekarion_rear_height_band`. The relative height passes.
  The absolute band and approved scale range are incompatible.
- `TODO_DESIGN_zekarion_rear_owner_verdict` and
  `TODO_DESIGN_zekarion_rear_judge`. Native readback, board inspection
  and art-gate certification are pending.

Density validation asks for a native readback of the restored rear paint
and an update to the combined front/rear parts digest. The staging script
keeps the prior native receipts until the owner runs the adoption command.

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-15
tools/drr15/adopt_native.sh "$PWD/output/drr15/round2/owner-adoption"
tools/drr15/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/drrbase-4f1 "$PWD/output/drr15/round2/native"
```

The first command rebakes and records the native rear rest, refreshes
the cache and pins, and verifies approved content. The second records
the paired fight and audio, real-scale stills, 3× key-pose sheets and
front pixel parity. Expected paths include
`output/drr15/round2/owner-adoption/rests.json`,
`output/drr15/round2/native/walk_rear_release_left_branch_right.mp4`,
and `output/drr15/round2/native/walk_rear_contact_sheet_3x.png`.


## Joint budgets

Each row gives the joint closest to its positive rotation limit. The
full receipt includes all 22 joint budgets and measurements, the
per-frame socket checks, and the wing-root results.
[Full joint-budget and wing receipt](../../output/drr15/round2/audit.json).

| Clip | Closest joint | Used degrees | Limit degrees | Tears |
| --- | --- | ---: | ---: | ---: |
| breath | tail_mid | 0.000000 | 2.005352 | 0 |
| call | wing_near | 13.178030 | 13.178029 | 0 |
| charge | neck | 17.188734 | 18.334649 | 0 |
| claw | tail_mid | 0.000000 | 2.005352 | 0 |
| death | tail_mid | 0.000000 | 2.005352 | 0 |
| hit | tail_mid | 0.000000 | 2.005352 | 0 |
| idle | tail_mid | 0.000000 | 2.005352 | 0 |
| rest | tail_mid | 0.000000 | 2.005352 | 0 |
| roar | head | 6.875495 | 6.875494 | 0 |
| walk | tail_mid | 2.004917 | 2.005352 | 0 |


## Headless replay

```sh
LABYRINTH_CEL_LOOK=off OPENBLAS_NUM_THREADS=1 python3 tools/drr15/adopt.py tools/drr15/ref/zekarion_rear_raw.png --registration tools/drr15/registration_wings_b.json
```

The replay validated the editable case with zero errors. It returned 1
because the near foreclaw still crosses the inset at the minimum
allowed factor. The live ribbon check, all nine rig checks, and the
flat-region sweep passed. [Complete replay log](../../output/drr15/round2/replay.log) ·
[Scale and paw-spill receipt](../../output/drr15/registration_fit.json) ·
[Live walk receipt](../../output/drr15/round2/walk.json).

```text
DRR15 PROCESS pixel_sha256=ebaef81f9594c8251e4ac871481c8485b389591805f56ee6325e8b8d5155d0cc MATCH
ART IDENTITY REPLAY: PASS /Users/borgerding/workspace/Labyrinth.worktrees/drr-15/spec/art_identity/adoptions/zekarion/rear/kit.json
DRR15 CENTROID offset_px=0.000000
DRR15 BUILD joints=22 parts=24 meshes=11 stride_px=21.555365 body_ratio=1.283614 jaw=rides_head
DRR15 SCALE CANDIDATE factor=0.83 drawn_height_ratio=1.103097 rest_soles_inside=3/4
DRR15 SCALE CANDIDATE factor=0.82 drawn_height_ratio=1.089806 rest_soles_inside=3/4
DRR15 SCALE CANDIDATE factor=0.81 drawn_height_ratio=1.076516 rest_soles_inside=3/4
DRR15 SCALE CANDIDATE factor=0.80 drawn_height_ratio=1.063226 rest_soles_inside=3/4
DRR15 SCALE CANDIDATE factor=0.79 drawn_height_ratio=1.049935 rest_soles_inside=3/4
DRR15 SCALE CANDIDATE factor=0.78 drawn_height_ratio=1.036645 rest_soles_inside=3/4
DRR15 FRONT BINDING staged certified receipt preserved
DRR15 REGISTRATION anchor=(113.737434, 199.687286) height=159.687286 half_width=30.136155 board_half_width=23.506201
DRR15 PINS UPDATED rear
DRR15 ART front height=155 INFO
DRR15 ART front width=155 INFO
DRR15 ART front height_drawn=458.8 FAIL
DRR15 ART front symmetry=0.544732104054138 PASS
DRR15 ART front thin_abs=0.025862068965517238 PASS
DRR15 ART front thin_rel=0.12284482758620685 FAIL
DRR15 ART front feature_px=4.90839155857677 PASS
DRR15 ART front regions=520 INFO
DRR15 ART front chroma=0.03733503618561089 PASS
DRR15 ART front value=0.26290385552049683 PASS
DRR15 ART front edge_light_share=0.2914798206278027 FAIL
DRR15 ART front orphan_share=0.10584291187739464 INFO
DRR15 ART front run_length=2.343872778297474 INFO
DRR15 ART front lateral_axis=16.448117726535 PASS
DRR15 ART front art_scale=2.96 INFO
DRR15 ART front fit_scale=None INFO
DRR15 ART rear height=206 INFO
DRR15 ART rear width=221 INFO
DRR15 ART rear height_drawn=475.61280000000005 FAIL
DRR15 ART rear symmetry=0.4954088498377266 PASS
DRR15 ART rear thin_abs=0.017215189873417747 PASS
DRR15 ART rear thin_rel=0.0964556962025317 PASS
DRR15 ART rear feature_px=5.350064336603542 PASS
DRR15 ART rear regions=690 INFO
DRR15 ART rear chroma=0.037914122611069745 PASS
DRR15 ART rear value=0.260330791362621 PASS
DRR15 ART rear edge_light_share=0.182896379525593 FAIL
DRR15 ART rear orphan_share=0.2101878576130437 INFO
DRR15 ART rear run_length=2.0010131712259374 INFO
DRR15 ART rear lateral_axis=5.105959223254643 INFO
DRR15 ART rear art_scale=2.3088 INFO
DRR15 ART rear fit_scale=None INFO
DRR15 ART preview height=206 INFO
DRR15 ART preview width=221 INFO
DRR15 ART preview height_drawn=475.61280000000005 FAIL
DRR15 ART preview symmetry=0.4954088498377266 PASS
DRR15 ART preview thin_abs=0.017215189873417747 PASS
DRR15 ART preview thin_rel=0.0964556962025317 PASS
DRR15 ART preview feature_px=5.350064336603542 PASS
DRR15 ART preview regions=690 INFO
DRR15 ART preview chroma=0.037914122611069745 PASS
DRR15 ART preview value=0.260330791362621 PASS
DRR15 ART preview edge_light_share=0.182896379525593 FAIL
DRR15 ART preview orphan_share=0.2101878576130437 INFO
DRR15 ART preview run_length=2.0010131712259374 INFO
DRR15 ART preview lateral_axis=None INFO
DRR15 ART preview art_scale=2.3088 INFO
DRR15 ART preview fit_scale=1.0 INFO
DRR15 ART rear_consistency chroma_delta=0.0017275068157001153 PASS
DRR15 ART rear_consistency value_delta=0.00015861063297706313 PASS
DRR15 STAGE rear_parts=24 orphan_share=0.210188 mode=clean grid=0.65
DRR15 SHADOW STAGED REST PASS entries=1
DRR15 CASE parity_error=0.000061 walk_max_plant_drift=0.000078 minimum_supports=2
DRR15 LIVE WALK rear planted_samples=20 max_plant_drift_px=0.000136
DRR15 WALK RIBBON original_witnesses=2/2 rear_ribbon_frames=0/12 PASS
DRR15 FIGHT DRY RUN walk_rear frames=12 facing=rear fx_frames=4
DRR15 breath rear frames=79 budget=PASS tears=0
DRR15 call rear frames=67 budget=PASS tears=0
DRR15 charge rear frames=67 budget=PASS tears=0
DRR15 claw rear frames=55 budget=PASS tears=0
DRR15 death rear frames=41 budget=PASS tears=0
DRR15 hit rear frames=24 budget=PASS tears=0
DRR15 idle rear frames=109 budget=PASS tears=0
DRR15 rest rear frames=1 budget=PASS tears=0
DRR15 roar rear frames=115 budget=PASS tears=0
DRR15 walk rear frames=59 budget=PASS tears=0
DRR15 WINGS breath frames=79 root_gap_px=0 far_root_behind_neck=true PASS
DRR15 WINGS call frames=67 root_gap_px=0 far_root_behind_neck=true PASS
DRR15 WINGS charge frames=67 root_gap_px=0 far_root_behind_neck=true PASS
DRR15 WINGS claw frames=55 root_gap_px=0 far_root_behind_neck=true PASS
DRR15 WINGS death frames=41 root_gap_px=0 far_root_behind_neck=true PASS
DRR15 WINGS hit frames=24 root_gap_px=0 far_root_behind_neck=true PASS
DRR15 WINGS idle frames=109 root_gap_px=0 far_root_behind_neck=true PASS
DRR15 WINGS rest frames=1 root_gap_px=0 far_root_behind_neck=true PASS
DRR15 WINGS roar frames=115 root_gap_px=0 far_root_behind_neck=true PASS
DRR15 WINGS walk frames=59 root_gap_px=0 far_root_behind_neck=true PASS
DRR15 FOOTPRINT rear breath frames=158 outside_px=7268 worst=claw_near@68 FAIL
DRR15 SIZE WITNESS breath claw_near@68 reflected=false path=output/drr15/round2/spill_breath.png
DRR15 FOOTPRINT rear call frames=134 outside_px=6164 worst=claw_near@26 FAIL
DRR15 SIZE WITNESS call claw_near@26 reflected=false path=output/drr15/round2/spill_call.png
DRR15 FOOTPRINT rear charge frames=134 outside_px=6164 worst=claw_near@3 FAIL
DRR15 SIZE WITNESS charge claw_near@3 reflected=false path=output/drr15/round2/spill_charge.png
DRR15 FOOTPRINT rear claw frames=110 outside_px=5060 worst=claw_near@53 FAIL
DRR15 SIZE WITNESS claw claw_near@53 reflected=false path=output/drr15/round2/spill_claw.png
DRR15 FOOTPRINT rear death frames=82 outside_px=3772 worst=claw_near@19 EXEMPT
DRR15 FOOTPRINT rear hit frames=48 outside_px=2208 worst=claw_near@6 FAIL
DRR15 SIZE WITNESS hit claw_near@6 reflected=false path=output/drr15/round2/spill_hit.png
DRR15 FOOTPRINT rear idle frames=218 outside_px=10028 worst=claw_near@14 FAIL
DRR15 SIZE WITNESS idle claw_near@14 reflected=false path=output/drr15/round2/spill_idle.png
DRR15 FOOTPRINT rear rest frames=2 outside_px=92 worst=claw_near@0 FAIL
DRR15 SIZE WITNESS rest claw_near@0 reflected=false path=output/drr15/round2/spill_rest.png
DRR15 FOOTPRINT rear roar frames=230 outside_px=10580 worst=claw_near@99 FAIL
DRR15 SIZE WITNESS roar claw_near@99 reflected=false path=output/drr15/round2/spill_roar.png
DRR15 FOOTPRINT rear walk frames=118 outside_px=12309 worst=claw_near@25 FAIL
DRR15 SIZE WITNESS walk claw_near@25 reflected=false path=output/drr15/round2/spill_walk.png
DRR15 SIZE drawn_height_ratio=1.036645 factor=0.78 soles_inside=3/4 FAIL
TODO_DESIGN_zekarion_rear_spill claw_far deepest_px=0.000000 -
TODO_DESIGN_zekarion_rear_spill claw_near deepest_px=17.580324 walk@25 reflected=false
TODO_DESIGN_zekarion_rear_spill foot_far deepest_px=0.000000 -
TODO_DESIGN_zekarion_rear_spill foot_near deepest_px=0.000000 -
DRR15 BOARD rear_factor=0.780000 walk_travel_source_px=29.971727 centroid_error_px=0.000000 PASS
DRR15 FLAT frames=617 regions=0 PASS
DRR15 HUD rear mirrored_radius=128.319546 top=-162.585397 bottom=57.190918 PASS
DRR15 RIGID max_basis_error=0.000001 PASS
DRR15 FX rear glow_px=25 front glow_px=8 parts=head
DRR15 FX HORN TIPS coverage=[12, 13] PASS
DRR15 FX ANCHORS breath=3024 call=2924 charge=2931 claw=1383 death=1142 hit=526 idle=3259 rest=0 roar=3252 walk=1849
DRR15 FRONT unchanged=true differing_frames=0
DRR15 OTHERS unchanged=true
DRR15 CLIP TIMING unchanged=true clips=9
DRR15 RIG PASS clips=9
DRR15 FAIL clips=9
```

## Focused checks

| Check | Final result |
| --- | --- |
| Dragon cutout | `DRR07 FOCUSED GODOT PASS failures=0`. [Log](../../output/drr15/round2/focused/tools-drr07-focused-final.log) |
| Dragon and enemy roster | `DRR13 FOCUSED GODOT PASS checks=2927 failures=0`. [Log](../../output/drr15/round2/focused/tools-drr13-focused-final.log) |
| Threats at rest | `THREATS AT REST TEST RESULT: PASS (15731 assertions; includes compass suite)`. [Log](../../output/drr15/round2/focused/tests-threats_at_rest_test-final.log) |
| Owner feet | `PT15 OWNER FEET RESULT: PASS (55 assertions; 0 failures)`. [Log](../../output/drr15/round2/focused/tests-pt15_01_owner_feet_check-final.log) |
| Rear cache scope | `DRR15 SHADOW SCOPE PASS unchanged_entries=67`. [Log](../../output/drr15/round2/focused/shadow-scope.log) |
| Density | `rest rebake needed: assets/units/zekarion_cutout/front/rest.png: rig part pixels changed since recorded rebake` and `rest rebake needed: assets/units/zekarion_cutout/rear/rest.png: rest pixels changed since recorded rebake`. [Log](../../output/drr15/round2/focused/density-final.log) |
| Python default and approved pins | `Ran 196 tests in 26.679s` and `OK`. [Final log](../../output/drr15/round2/focused/python-default-final.log) |

The first Python default attempt overlapped the headless probes and
reported runner and approved-content timeouts. The isolated retry
passed all 196 tests. Both attempts reported a denied optional Git
timing-cache write. [First attempt](../../output/drr15/round2/focused/python-default.log).

```sh
export LABYRINTH_CEL_LOOK=off OPENBLAS_NUM_THREADS=1
python3 tools/godot_task_runner.py --task-id drr-15 --stream -- godot --headless --path . --script tools/drr07/focused.gd
python3 tools/godot_task_runner.py --task-id drr-15 --stream -- godot --headless --path . --script tools/drr13/focused.gd
python3 tools/godot_task_runner.py --task-id drr-15 --stream -- godot --headless --path . --script tests/threats_at_rest_test.gd
python3 tools/godot_task_runner.py --task-id drr-15 --stream -- godot --headless --path . --script tests/pt15_01_owner_feet_check.gd
python3 tools/godot_task_runner.py --task-id drr-15 --stream -- godot --headless --path . --script output/drr15/shadow_scope.gd -- "$PWD/output/drr15/round1/baseline_shadow.res"
python3 tools/process_board_density.py --check --only zekarion
LABYRINTH_TASK_ID=drr-15 GIT_OPTIONAL_LOCKS=0 python3 tools/run_python_suite.py --shards 4 --output-dir "$PWD/output/drr15/round2/python-default-final"
```
