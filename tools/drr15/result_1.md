# drr-15 round 1 · Zekarion back-6

The owner approved the back-6 painting for rigging on November 29, 2026.
The back-6 rear is staged in v04 and on the production rig. The native
comparison base is release `4f1ced177`. All round 1 changes are uncommitted.

All nine authored clips and the rest pass the shoulder-root, joint-budget
and painted-join checks. At the requested 1:1 scale, two paw masks cross
the 3 px footprint inset. The overall adoption check therefore reports
`DRR15 FAIL clips=9`. The approved scale and centroid are in the staged rig.

## Source and registration

- The copied raw SHA-256 is
  `2e1f2e342b4ca1d08b71abcd16074bdcba70b2890a3a248ef76247fe9e10b154`.
  The new plate measures 221 × 206 at placement [18, 40]. Its gate
  preview replays exactly. Each processed rear texel remains one source
  texel at registration.
- Decoded back-5 and back-6 RGB differs outside the wings. In raw crop
  [560, 175, 885, 355] the head and horn foreground changed at 27,072 of
  27,086 union foreground pixels. The lower body and paws crop
  [285, 741, 850, 1095] changed at 102,041 of 102,124. The tail crop
  [170, 950, 295, 1140] changed at 9,279 of 9,288. The foreground
  comparison uses a 100-byte dominant-green cutoff. The processed lower
  body aligns most closely at x −2, y 0, with 5,071 RGBA pixel differences
  in its [36, 151, 168, 240] crop even after that translation.
- `registration_wings_b.json` rechecks all regions against the new plate.
  The shoulder pivots are `wing_near` (118, 116), from the old
  (121, 132), and `wing_far` (129, 118), from (112, 126). The left near
  wing's arm and membrane stay together. The right wing's inner edge
  ends against the neck and draws below it. Both socket caps use opaque
  texels copied from the same painting.
- The retained torso, head, jaw, neck, leg and tail marks, maw and strike
  points, and both horn-tip regions follow the measured x −2 registration
  with their y coordinates held. The neck and torso ownership polygons
  follow the new shoulder silhouette. The exposed upper part of the
  right foreleg and its underpaint were re-cut where the new wing
  uncovers them. The neck-base cap now spans the new collar overlap.
  The paws and tail were re-segmented against the translated boundaries.
- The count remains 22 joints. The front and the nine authored clip
  timings carry over. The new idle body-height ratio is 1.283614 and
  the rear stride is 21.555365 source px. The walk keeps diagonal
  supports and the 64% stance. The cached front texture shadow follows
  the Tharokh decision. The rear texture-shadow TODO is closed. The
  rear paws drive the 0.62-alpha contact capsule and the rear rest
  has its own regenerated cache entry.

[Raw and director references](ref/) ·
[Art-gate review sheet](../../spec/art_identity/adoptions/zekarion/rear/review.png) ·
[All art metrics and exception reasons](../../spec/art_identity/adoptions/zekarion/rear/review.json) ·
[Pending certification](../../spec/art_identity/adoptions/zekarion/rear/candidate_entries.json).

## Wing and floor proof

The headless audit samples the Godot pose transforms at 60 Hz. It
inverse-rasterizes the rigid shoulder paint and checks the local
connection to torso or neck, including the copied socket cap. The
far-wing and cap layers sit under the neck, and the neck covers a 3×3
source-texel core at the far pivot in every sample. The native
campaign remains the review for the actual rendered contours and
exposed cuts.

At the locked scale, `claw_near` and `foot_far` cross the 3 px inset.
The projected rest witness colors the escaped screen-pixel centres
red. The other paw masks clear the inset in both reflections. Frame 0
has 387 near foreclaw pixels and 29 far hind-foot pixels outside the
inset before reflection. With reflection the counts are 396 and 32.
The deepest spill is 17.523 screen px outside the inset.
[Rest frame 0](../../output/drr15/round1/TODO_DESIGN_zekarion_rear_size_rest.png).

### Adoption receipt

```text
DRR15 PROCESS pixel_sha256=ebaef81f9594c8251e4ac871481c8485b389591805f56ee6325e8b8d5155d0cc MATCH
MATCH raw_sha256 2e1f2e342b4ca1d08b71abcd16074bdcba70b2890a3a248ef76247fe9e10b154
MATCH pixel_sha256 ebaef81f9594c8251e4ac871481c8485b389591805f56ee6325e8b8d5155d0cc
ART IDENTITY REPLAY: PASS /Users/borgerding/workspace/Labyrinth.worktrees/drr-15/spec/art_identity/adoptions/zekarion/rear/kit.json
DRR15 SIZE drawn_height_ratio=1.329032 sole_extent_rear_vs_front=0.758333,1.474138 soles_inside=2/4 FAIL
DRR15 CENTROID offset_px=0.000000
DRR15 BUILD joints=22 parts=24 meshes=11 stride_px=21.555365 body_ratio=1.283614 jaw=rides_head
DRR15 FRONT BINDING staged certified receipt preserved
DRR15 REGISTRATION anchor=(113.737434, 199.687286) height=159.687286 half_width=30.136155
DRR15 PINS UPDATED rear
ART IDENTITY SHEET: /Users/borgerding/workspace/Labyrinth.worktrees/drr-15/spec/art_identity/adoptions/zekarion/rear/review.png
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
DRR15 ART rear height_drawn=609.76 FAIL
DRR15 ART rear symmetry=0.4954088498377266 PASS
DRR15 ART rear thin_abs=0.017215189873417747 PASS
DRR15 ART rear thin_rel=0.0964556962025317 PASS
DRR15 ART rear feature_px=5.259378711004781 PASS
DRR15 ART rear regions=714 INFO
DRR15 ART rear chroma=0.03805291635641598 PASS
DRR15 ART rear value=0.2619766707371556 PASS
DRR15 ART rear edge_light_share=0.182896379525593 FAIL
DRR15 ART rear orphan_share=0.0804091346397286 INFO
DRR15 ART rear run_length=2.491484798788949 INFO
DRR15 ART rear lateral_axis=5.105959223254643 INFO
DRR15 ART rear art_scale=2.96 INFO
DRR15 ART rear fit_scale=None INFO
DRR15 ART preview height=206 INFO
DRR15 ART preview width=221 INFO
DRR15 ART preview height_drawn=609.76 FAIL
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
DRR15 ART preview art_scale=2.96 INFO
DRR15 ART preview fit_scale=1.0 INFO
DRR15 ART rear_consistency chroma_delta=0.0021342197469294485 PASS
DRR15 ART rear_consistency value_delta=0.00148975596927714 PASS
DRR15 STAGE rear_parts=24 orphan_share=0.210188 mode=clean grid=0.51
DRR15 SHADOW STAGED REST PASS entries=1
DRR15 CASE parity_error=0.000061 walk_max_plant_drift=0.000078 minimum_supports=2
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
DRR15 FOOTPRINT rear breath frames=158 outside_px=66676 worst=claw_near@0 FAIL
DRR15 SIZE WITNESS breath claw_near@0 reflected=true path=output/drr15/round1/TODO_DESIGN_zekarion_rear_size_breath.png
DRR15 FOOTPRINT rear call frames=134 outside_px=56548 worst=claw_near@0 FAIL
DRR15 SIZE WITNESS call claw_near@0 reflected=true path=output/drr15/round1/TODO_DESIGN_zekarion_rear_size_call.png
DRR15 FOOTPRINT rear charge frames=134 outside_px=56548 worst=claw_near@0 FAIL
DRR15 SIZE WITNESS charge claw_near@0 reflected=true path=output/drr15/round1/TODO_DESIGN_zekarion_rear_size_charge.png
DRR15 FOOTPRINT rear claw frames=110 outside_px=47641 worst=claw_near@0 FAIL
DRR15 SIZE WITNESS claw claw_near@0 reflected=true path=output/drr15/round1/TODO_DESIGN_zekarion_rear_size_claw.png
DRR15 FOOTPRINT rear death frames=82 outside_px=34604 worst=claw_near@0 EXEMPT
DRR15 FOOTPRINT rear hit frames=48 outside_px=20256 worst=claw_near@0 FAIL
DRR15 SIZE WITNESS hit claw_near@0 reflected=true path=output/drr15/round1/TODO_DESIGN_zekarion_rear_size_hit.png
DRR15 FOOTPRINT rear idle frames=218 outside_px=91996 worst=claw_near@0 FAIL
DRR15 SIZE WITNESS idle claw_near@0 reflected=true path=output/drr15/round1/TODO_DESIGN_zekarion_rear_size_idle.png
DRR15 FOOTPRINT rear rest frames=2 outside_px=844 worst=claw_near@0 FAIL
DRR15 SIZE WITNESS rest claw_near@0 reflected=true path=output/drr15/round1/TODO_DESIGN_zekarion_rear_size_rest.png
DRR15 FOOTPRINT rear roar frames=230 outside_px=97060 worst=claw_near@0 FAIL
DRR15 SIZE WITNESS roar claw_near@0 reflected=true path=output/drr15/round1/TODO_DESIGN_zekarion_rear_size_roar.png
DRR15 FOOTPRINT rear walk frames=118 outside_px=20844 worst=claw_near@49 EXEMPT
DRR15 HUD rear mirrored_radius=128.319546 top=-162.585397 bottom=57.190918 PASS
DRR15 RIGID max_basis_error=0.000001 PASS
DRR15 FX rear glow_px=23 front glow_px=8 parts=head
DRR15 FX HORN TIPS coverage=[11, 12] PASS
DRR15 FX ANCHORS breath=3024 call=2924 charge=2931 claw=1383 death=1142 hit=526 idle=3259 rest=0 roar=3252 walk=1849
DRR15 FRONT unchanged=true differing_frames=0
DRR15 OTHERS unchanged=true
DRR15 CLIP TIMING unchanged=true clips=9
DRR15 RIG PASS clips=9
DRR15 FAIL clips=9
```

The art-gate sheet reports the height and edge-light failures with
their values and reasons. The rear's chroma and value consistency
checks pass. The palette key still selects only the two rear horn tips.
The staged density records bind the rear source and its treated parts.
Native readback will bind the rest PNG to the combined part digest.

The merged tree's front density receipt carried the round-0 combined
parts digest while the release front certificate carried its earlier
digest. Staging restores the certified receipt until native readback.
The native adoption script then refreshes the combined digest in the
front registry and candidate receipts after the density recording.
The front PNG, registered source, kit, review sheet and verdict fields
are preserved. A temporary rehearsal verified that the synchronization
changes only the combined digest.

### Matched encounter rehearsal

The fixture verified a depth-20 encounter in room `20,0`. Both projects
used the same save and viewport input. The 12 release takes and 12 branch
takes matched in initial save and combat-state digests, output size,
UI scale and frame clock. Walk, turn and attack boundaries match their
corresponding base takes. The true-renderer capture and audio remain
for the owner.

```text
DRR15 FIGHT DRY RUN rest_front frames=1 facing=front fx_frames=0
DRR15 FIGHT DRY RUN rest_front frames=1 facing=front fx_frames=0
DRR15 FIGHT DRY RUN rest_back frames=1 facing=rear fx_frames=0
DRR15 FIGHT DRY RUN rest_back frames=1 facing=rear fx_frames=0
DRR15 FIGHT DRY RUN idle_rear frames=240 facing=rear fx_frames=63
DRR15 FIGHT DRY RUN idle_rear frames=240 facing=rear fx_frames=75
DRR15 FIGHT DRY RUN walk_rear frames=12 facing=rear fx_frames=0
DRR15 LIVE WALK rear planted_samples=20 max_plant_drift_px=0.000183
DRR15 FIGHT DRY RUN walk_rear frames=12 facing=rear fx_frames=0
DRR15 TURN front,rear,front PASS fx={ "rear": 8, "front": 29 }
DRR15 TURN front,rear,front PASS fx={ "rear": 22, "front": 22 }
DRR15 FIGHT DRY RUN storm_claw frames=88 facing=rear fx_frames=40
DRR15 FIGHT DRY RUN storm_claw frames=88 facing=rear fx_frames=48
DRR15 FIGHT DRY RUN authored_claw frames=54 facing=rear fx_frames=27
DRR15 FIGHT DRY RUN authored_claw frames=54 facing=rear fx_frames=28
DRR15 FIGHT DRY RUN tempest_breath frames=88 facing=rear fx_frames=29
DRR15 FIGHT DRY RUN tempest_breath frames=88 facing=rear fx_frames=48
DRR15 FIGHT DRY RUN skybreak frames=88 facing=rear fx_frames=25
DRR15 FIGHT DRY RUN skybreak frames=88 facing=rear fx_frames=48
DRR15 FIGHT DRY RUN call_wisps frames=59 facing=rear fx_frames=18
DRR15 FIGHT DRY RUN call_wisps frames=59 facing=rear fx_frames=30
DRR15 FIGHT DRY RUN hit frames=23 facing=rear fx_frames=11
DRR15 FIGHT DRY RUN hit frames=23 facing=rear fx_frames=11
DRR15 FIGHT DRY RUN death frames=83 facing=rear fx_frames=0
DRR15 FIGHT DRY RUN death frames=83 facing=rear fx_frames=0
DRR15 MATCHED rest_front base_frames=1 branch_frames=1 PASS
DRR15 MATCHED rest_back base_frames=1 branch_frames=1 PASS
DRR15 MATCHED idle_rear base_frames=240 branch_frames=240 PASS
DRR15 MATCHED walk_rear base_frames=12 branch_frames=12 PASS
DRR15 MATCHED turn base_frames=174 branch_frames=174 PASS
DRR15 MATCHED storm_claw base_frames=88 branch_frames=88 PASS
DRR15 MATCHED authored_claw base_frames=54 branch_frames=54 PASS
DRR15 MATCHED tempest_breath base_frames=88 branch_frames=88 PASS
DRR15 MATCHED skybreak base_frames=88 branch_frames=88 PASS
DRR15 MATCHED call_wisps base_frames=59 branch_frames=59 PASS
DRR15 MATCHED hit base_frames=23 branch_frames=23 PASS
DRR15 MATCHED death base_frames=83 branch_frames=83 PASS
```

### Peak absolute local joint angles in degrees

| Joint | Budget | idle | walk | claw | breath | charge | call | roar | hit | death |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `root` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `torso` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `neck` | 18.33 | 0.00 | 2.00 | 3.44 | 10.31 | 17.19 | 5.73 | 17.83 | 3.96 | 12.61 |
| `head` | 6.88 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 6.88 | 0.00 | 2.58 |
| `jaw` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `wing_far` | 13.75 | 0.00 | 2.57 | 5.73 | 4.58 | 10.31 | 13.75 | 13.75 | 3.11 | 8.59 |
| `wing_near` | 13.18 | 0.00 | 2.00 | 2.86 | 3.44 | 9.17 | 13.18 | 13.18 | 2.55 | 6.30 |
| `upper_far` | 90.00 | 2.21 | 21.67 | 36.25 | 5.19 | 5.53 | 3.54 | 1.19 | 2.65 | 24.01 |
| `lower_far` | 90.00 | 4.34 | 22.54 | 57.11 | 3.67 | 10.34 | 6.81 | 6.03 | 3.41 | 42.33 |
| `claw_far` | 90.00 | 2.22 | 29.62 | 38.24 | 3.49 | 5.42 | 3.51 | 4.62 | 5.84 | 19.47 |
| `upper_near` | 90.00 | 0.76 | 36.50 | 7.63 | 5.61 | 1.88 | 1.21 | 3.63 | 7.30 | 0.37 |
| `lower_near` | 90.00 | 2.35 | 15.49 | 6.74 | 5.54 | 5.48 | 3.66 | 2.18 | 1.43 | 43.78 |
| `claw_near` | 90.00 | 3.20 | 27.53 | 1.81 | 3.77 | 7.84 | 5.08 | 5.69 | 5.90 | 27.94 |
| `thigh_far` | 90.00 | 1.37 | 14.64 | 0.00 | 0.00 | 0.00 | 0.00 | 1.08 | 0.00 | 0.00 |
| `shin_far` | 90.00 | 1.18 | 34.56 | 0.00 | 0.00 | 0.00 | 0.00 | 2.89 | 0.00 | 0.00 |
| `foot_far` | 90.00 | 0.17 | 32.16 | 0.00 | 0.00 | 0.00 | 0.00 | 1.87 | 0.00 | 0.00 |
| `thigh_near` | 90.00 | 0.93 | 13.88 | 0.00 | 0.00 | 0.00 | 0.00 | 0.14 | 0.00 | 0.00 |
| `shin_near` | 90.00 | 1.34 | 12.81 | 0.00 | 0.00 | 0.00 | 0.00 | 2.08 | 0.00 | 0.00 |
| `foot_near` | 90.00 | 0.43 | 14.33 | 0.00 | 0.00 | 0.00 | 0.00 | 1.99 | 0.00 | 0.00 |
| `tail_base` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `tail_mid` | 2.01 | 0.00 | 2.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `tail_tip` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |

## Focused checks

| Check | Observed result |
| --- | --- |
| Zekarion case and production rig | `"ok": true` · `"errors": []`. `CUTOUT_WORKFLOW_EDITABLE_CHECK: PASS (1046 loaded pose samples; pixel parity requires native rendering)`. Rear has 8479 mesh vertices. |
| Cutout workflow Python | `Ran 16 tests in 0.706s` · `OK`. [Log](../../output/drr15/round1/cutout-workflow.log) |
| Dragon and enemy cutout focus | `DRR07 FOCUSED GODOT PASS failures=0` · `DRR13 FOCUSED GODOT PASS checks=2927 failures=0`. The Zekarion asset probe pins v01, so the v04 production/authoring pose sweep supplies the current comparison. The retained gameplay and density capture probes require native pixel readback. |
| Body FX and cache | `DRR15 FX rear glow_px=23 front glow_px=8 parts=head` · `DRR15 FX HORN TIPS coverage=[11, 12] PASS` · `DRR15 SHADOW SCOPE PASS unchanged_entries=67`. [Cache log](../../output/drr15/round1/shadow-scope.log) |
| Threats and owner feet | `THREATS AT REST TEST RESULT: PASS (15731 assertions; includes compass suite)` · `PT15 OWNER FEET RESULT: PASS (55 assertions; 0 failures)`. [Threats](../../output/drr15/round1/threats.log) · [Owner feet](../../output/drr15/round1/feet.log) |
| Board density | `rest rebake needed: assets/units/zekarion_cutout/front/rest.png: rig part pixels changed since recorded rebake` and `rest rebake needed: assets/units/zekarion_cutout/rear/rest.png: rest pixels changed since recorded rebake`. These are the two expected pending native-rest bindings. [Adoption rehearsal](../../output/drr15/round1/adopt-dry.log) |
| Native adoption rehearsal and approved pins | `DRR15 REST DRY RUN PASS views=1` · `DRR15 SHADOW DRY RUN PASS entries=1` · `Ran 1 test in 11.965s` · `OK` · `DRR15 ADOPTION DRY RUN PASS (rear rig, shadow extraction and approved content)`. [Log](../../output/drr15/round1/adopt-dry.log) |
| Art identity | `Ran 113 tests in 85.792s` · `OK`. The first run reported two front-assembly assertion failures from the merged density receipt, and the final run passed after the binding repair. [Final log](../../output/drr15/round1/art-lint-final.log) |
| UI identity | `Ran 25 tests in 4.193s` · `OK`. [Log](../../output/drr15/round1/ui-lint.log) |
| Rules text | `PASS: Rules text lint (16 existing hits)`. [Log](../../output/drr15/round1/rules-lint.log) |
| Python default | `Ran 196 tests in 32.634s` · `OK`. The previous seven-UID failure is resolved on the merged base. The optional timing cache was denied a write in shared Git metadata. [Log](../../output/drr15/round1/python-default.log) |

[Exact adoption command log](../../output/drr15/round1/adopt-final.log) ·
[Pose and footprint audit JSON](../../output/drr15/audit.json) ·
[Encounter rehearsal output](../../output/drr15/round1/fight/).

## Reproduce headless

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-15
LABYRINTH_CEL_LOOK=off OPENBLAS_NUM_THREADS=1 python3 tools/drr15/adopt.py tools/drr15/ref/zekarion_rear_raw.png --registration tools/drr15/registration_wings_b.json
tools/drr15/adopt_native.sh --dry-run
tools/drr15/native.sh --dry-run /Users/borgerding/workspace/Labyrinth.worktrees/release "$PWD/output/drr15/round1/fight"
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-15 --stream -- godot --headless --path . --script tools/cutout_pipeline/preview.gd -- --case "$PWD/experiments/cutouts/zekarion/v04/cutout.json" --check-only
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-15 --stream -- godot --headless --path . --script tools/drr07/focused.gd
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-15 --stream -- godot --headless --path . --script tools/drr13/focused.gd
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-15 --stream -- godot --headless --path . --script tests/threats_at_rest_test.gd
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-15 --stream -- godot --headless --path . --script tests/pt15_01_owner_feet_check.gd
LABYRINTH_TASK_ID=drr-15 LABYRINTH_CEL_LOOK=off python3 -m unittest tests.test_cutout_workflow.CutoutWorkflowTests
OPENBLAS_NUM_THREADS=1 python3 tests/test_art_identity_gate.py
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
LABYRINTH_TASK_ID=drr-15 LABYRINTH_CEL_LOOK=off GIT_OPTIONAL_LOCKS=0 python3 tools/run_python_suite.py --shards 4 --output-dir "$PWD/output/drr15/round1/python-default"
```

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-15 && tools/drr15/adopt_native.sh "$PWD/output/drr15/round1/owner-adoption"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-15 && tools/drr15/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/release "$PWD/output/drr15/round1/native"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-15 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-15 --run-id drr15-r1-owner --manifest "$PWD/output/drr15/round1/owner-inspection.json" --launch --scenario dragon --dragon-id zekarion --dragon-case encounter --dragon-depth 20
```

The native launchers provide the rear rest bake, base-left and branch-right
stills and audio/video pairs, and the 3× authored rear contact sheets.
The paired board campaign is 1920×1080 at 100% UI scale and uses viewport
input. Expected output paths are `output/drr15/round1/owner-adoption/rests.json`,
`output/drr15/round1/native/*_release_left_branch_right.mp4`, and
`output/drr15/round1/native/editable-reel/rear-contact-sheets/*_3x.png`.
The standalone windowed test commands from round 0 still target the
same current branch runtime. [Round 0 probe commands](result.md#proof-for-the-design-owner).

## Files changed

- `tools/drr15/` now carries the protected back-6 inputs, the new
  registration, the 1:1 replay, the wing and floor witness checks, the
  release dry-run pairing, and the native front-receipt synchronization.
- `experiments/cutouts/zekarion/v04/`, `assets/units/zekarion_cutout/rear/`,
  and `assets/units/zekarion_cutout/rear.json` carry the new paint,
  ownership, rest and rig.
- `scripts/actor_presentation.gd` carries the rear anchor, height and
  capsule. The existing action bounds passed for the wider painting.
- Zekarion's board-density records, rear cache and pins were replayed.
  His rear art-identity adoption and registry row bind the new source.
  The staged front density record keeps its certified combined hash
  until native readback.
- `spec/zekarion_cutout_runtime.md` records the round 1 changes.
  No round 1 clip code or shared shadow routing changed.

## Chosen defaults and remaining design items

The shoulder contact audit uses a 10-source-pixel neighborhood, an
alpha threshold of 128 and a 3×3 neck-coverage sample at the far pivot.
The encounter keeps the prior depth-20, 60 Hz and FX seed 15 proof setup.

- `TODO_DESIGN_zekarion_rear_size`. The near foreclaw and far hind foot
  cross the inset at the locked scale. The result includes per-clip
  failing frames and both reflections were measured.
- `TODO_DESIGN_zekarion_rear_owner_verdict`. The painting is approved.
  The board clips await the owner's verdict.
- `TODO_DESIGN_zekarion_rear_judge`. Native board review and certification
  remain pending.
