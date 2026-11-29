# drr-07 implementation report

Zekarion’s approved fang-edited front is staged in the editable v03 case and
the production rig. The branch remains uncommitted. The headless geometry and
production-pose comparisons passed. Native rendering and rest certification
are pending.

## Brief requirements

| Requirement | Result |
| --- | --- |
| 1. Protected source | Replayed the two byte-identical 1254×1254 RGB raws with a `raw_steps` composite at `[170,725,305,860]`. The art gate keyed and reduced the composite. The bright blue eye and pale horn tips remain in the original painted shapes and colours through the source registration. |
| 2. Editable case | Forked `experiments/cutouts/zekarion/feedback_v02` to `v03` with `cutout_workflow.py fork`. The runtime specification, the 2026-09-27 promotion notes and the case's production-file hashes identify the baseline. The worktree started at `c4cf6836a`. The v03 rear retains the forked case assets. |
| 3. Production closure | Promoted the registered front layout, paint, meshes and working rest. Updated the front floor profile, production shadow cache, density sources and part records, art-gate inventory and staged pins. The rest carries native certification forward through `adopt_native.sh`. |
| 4. Protected scope | Compared 636 protected files with drr-03, including the rear, other dragon assets, Lightning Wisps, body-FX code/data, map emblem and encounter data. The held body effect and existing catalog `art_path` remain in use. |
| 5. Placement and spill | The 155 px registration is 0.993590 of the sheet's 156 art px. The live rehearsal projects 155.573 screen px against the sheet's 312 px viewing height, ratio 0.498630. The director's inherited decision keeps 1.92 at this viewing mismatch. The four-sole mean `(114.397493,233.162260)` aligns with the existing half-tile centre. The catalog offset stays 18 px. Spill is reported per clip below. |
| 6. Rig | Both views retain all 22 production joint IDs. The front has separate rigid horns/skull, mandible, two continuous rigid wing membranes, four rigid paws and a rigid tail tip. Six meshes blend the four legs, neck and a three-joint tail. Concealed overlap uses opaque pixels from the same composite. The authored maw `(53,175)` and claw strike `(99,242)` are bound to the moving head and near foreclaw. |
| 7. Motion | The edited case retains idle 1.80 s, walk 0.96 s, claw 0.90 s at 0.42, breath 1.30 s at 4/30 and 8/30, charge 1.10 s at 0.38, call 1.10 s at 0.50, and inherited roar, hit and frozen death. The front uses `155/240` of the authored idle bob and walk distances. Live travel keeps the inherited clock with whole front cycles per tile. Existing live result and reveal routing carries over. |
| 8. Rear | Production rear layout, PNG and import bytes match drr-03. All 616 sampled rear poses match. Rear-to-front alpha-height ratio is `232/155 = 1.496774` in the shipped renders. The native launcher compares decoded rear pixels in both reflections. |
| 9. Surfaces | The staged rest is the live catalog still and existing static fallback. The dedicated portrait was rebuilt with the drr-01 crop approach at focus `(78,157)`, 66 px source window, nearest expansion to 128 px. The 55×50 painted head fits both horns, the eye and jaw within the crop. |
| 10. Proof | Headless pose, adoption and matched real-encounter rehearsals use the task runner. Native `adopt_native.sh` and `native.sh` follow the drr-06 launchers. They cover fresh rest, density, shadows, pins, matched audiovisual takes, surfaces, rear comparison and editable rendering. |
| 11. Report | This file records the promotion, test results, commands, captures and pending owner work. |

### Inherited drr-04 acceptance

1. The promoted front reconstructs the approved bind and keeps the current
   action routes, rest consumers and rear. The pose proof covers all nine
   clips. The literal screen-size comparison reports the expected failure
   under the owner’s viewing-scale decision.
2. The [art-gate review sheet](../../spec/art_identity/adoptions/zekarion/front/review.png)
   and [complete metric record](../../spec/art_identity/adoptions/zekarion/front/review.json)
   include the protected rear comparison and every failed value. The
   [derivative record](../../spec/art_identity/adoptions/zekarion/front/derivatives.json)
   binds the reused catalog resource and the scaled portrait crop. The
   [candidate kit entries](../../spec/art_identity/adoptions/zekarion/front/candidate_entries.json)
   await the native bake and sheet decision.
3. The adoption rehearsal passed production-rig loading, shadow extraction
   and portrait replay. The native script captures and checks the exact rest
   alpha, installs the bake, records density, refreshes the one shadow entry,
   checks the result, rebuilds the portrait, updates pins and runs the
   approved-content package test.
4. Added typed arrays use explicit declarations and assignments. Validation
   and both identity lints ran. Windows execution remains unverified.

### Surfacing and routing

| Surface | Art or placement source |
| --- | --- |
| Board, four facings, opening roar, walking, motion echoes, hit and reduced motion | Persistent directional renderer and front/rear rest bakes. |
| Board shadow, targeting bounds and obstruction | Front rest, front-only floor registration and the regenerated front shadow entry. |
| Boss health bar, intent and Health overlay | Existing shared UI anchored to the Zekarion body profile. |
| Turn-order rail, landing strip, initiative forecast and defeat recap | The rebuilt dedicated portrait. |
| Pre-battle lineup | Live front rig with existing catalog fallback. |
| Pre-battle inspection and pinned dossier | The catalog directly references the registered front rest. |
| Grimoire enemy entry and list | The same catalog rest. |
| Death dissolve | Existing frozen directional rig texture. |
| Attacks | Maw and claw landmarks follow their respective bones. Current live route uses Storm Lash's ranged action and Overload's ground action. The authored claw is exercised separately in the same encounter. |
| Map node, legend and door emblem | Existing dedicated map icon. |

### Art-gate exceptions and comparisons

| Check | Measured | Band | Reason |
| --- | ---: | ---: | --- |
| Front drawn height | 297.600000 | 226–255 | Single-tile band. Zekarion occupies 2×2 at the owner’s retained scale. |
| Front edge-light share | 0.291480 | ≤0.060000 | The owner protected the painted silhouette highlights. |
| Front thin relative detail | 0.122845 | ≤0.120000 | The protected tattered wings and long tail are retained. `TODO_DESIGN_art_identity_thin_rel` records the pending metric exception. |
| Rear drawn height | 433.920000 | 226–255 | Existing rear at its shipped scale. |
| Front/rear chroma delta | 0.133811 | ≤0.030000 | The blue/lightning-painted rear is the shipped comparison until the new rear arrives. |

## Pose and floor proof

The headless sampler compares the case and production Bone2D transforms. The
software audit checks all paint-bearing triangles for winding, fixed-canvas
bounds, signed leg bends and contact between the parts of each seam. Native
texture interpolation, visible seams and save/reload pixel identity are in
the owner's renderer commands.

```text
DRR07 SUPPORT max_plant_drift=0.000062 rigid_error=0.000000 blade_error=0.000000 walk_terminal_error=0.000000 min_contacts=2
DRR07 PRODUCTION POSES max_basis_or_origin_error=0.000000 rear_samples=616
DRR07 breath front frames=79 budget=PASS tears=0
DRR07 call front frames=67 budget=PASS tears=0
DRR07 charge front frames=67 budget=PASS tears=0
DRR07 claw front frames=55 budget=PASS tears=0
DRR07 death front frames=41 budget=PASS tears=0
DRR07 hit front frames=24 budget=PASS tears=0
DRR07 idle front frames=109 budget=PASS tears=0
DRR07 roar front frames=115 budget=PASS tears=0
DRR07 walk front frames=59 budget=PASS tears=0
DRR07 REGISTRATION sheet_ratio=0.993590 projected_height=155.573px sheet_height=312px
DRR07 ANCHORS breath=47.832,181.971 claw=71.405,244.676 on_body=true
DRR07 SIZE front_height_ratio=0.498630 rear_vs_front=1.496774 FAIL
DRR07 REAR unchanged=true differing_frames=0
DRR07 PASS clips=9
```

[Pose samples and audit](../../output/drr07/geometry-final) · [Structural validation](../../output/drr07/validate.log)

### Peak absolute local joint angles in degrees

| Joint | Budget | breath | call | charge | claw | death | hit | idle | roar | walk |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `root` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `torso` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `neck` | 18.33 | 10.31 | 5.73 | 17.19 | 3.44 | 12.61 | 3.96 | 0.00 | 17.83 | 2.00 |
| `head` | 6.88 | 0.00 | 0.00 | 0.00 | 0.00 | 2.58 | 0.00 | 0.00 | 6.88 | 0.00 |
| `jaw` | 16.04 | 13.75 | 14.32 | 11.46 | 0.00 | 0.00 | 0.00 | 0.00 | 16.04 | 0.00 |
| `wing_far` | 13.18 | 3.44 | 13.18 | 9.17 | 2.86 | 6.30 | 2.55 | 0.00 | 13.18 | 2.00 |
| `wing_near` | 13.75 | 4.58 | 13.75 | 10.31 | 5.73 | 8.59 | 3.11 | 0.00 | 13.75 | 2.57 |
| `upper_far` | 90.00 | 6.84 | 0.00 | 0.00 | 9.09 | 18.34 | 6.45 | 0.00 | 2.37 | 58.74 |
| `lower_far` | 90.00 | 5.22 | 2.64 | 3.93 | 6.39 | 60.29 | 0.12 | 0.89 | 2.27 | 45.19 |
| `claw_far` | 90.00 | 3.69 | 2.81 | 4.33 | 2.99 | 23.34 | 6.27 | 0.91 | 4.53 | 40.11 |
| `upper_near` | 90.00 | 5.12 | 2.66 | 4.17 | 46.39 | 27.45 | 2.52 | 0.85 | 0.72 | 35.17 |
| `lower_near` | 90.00 | 3.35 | 4.32 | 6.58 | 58.03 | 42.16 | 2.70 | 1.42 | 4.14 | 20.83 |
| `claw_near` | 90.00 | 2.90 | 1.84 | 2.86 | 32.37 | 12.92 | 5.07 | 0.59 | 3.28 | 6.93 |
| `thigh_far` | 90.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 1.72 | 3.11 | 53.57 |
| `shin_far` | 90.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 3.24 | 9.35 | 44.08 |
| `foot_far` | 90.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 1.52 | 6.20 | 6.83 |
| `thigh_near` | 90.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 1.30 | 2.52 | 24.48 |
| `shin_near` | 90.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.62 | 3.01 | 12.27 |
| `foot_near` | 90.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.66 | 0.50 | 35.30 |
| `tail_base` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `tail_mid` | 2.01 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 2.00 |
| `tail_tip` | 2.01 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 2.00 |

### Floor-contact spill

The depth-20 board projection supplies the 2×2 diamond and registration.
This uses drr-05's 3 px signed inset, inverse screen-pixel mask sampling and
4 px floor tolerance. The full painted mask of each planted paw, or each tail
part whose underside meets its rest height, contributes to the peak unique
pixel count over both reflections. The rear result includes the shipped tail
part under that same mask convention. Spill did not drive any pose or
registration change. [Per-frame and reflected counts](../../output/drr07/geometry-final/footprint.json)

```text
DRR07 FOOTPRINT breath front spill_px=0 worst=-@0
DRR07 FOOTPRINT call front spill_px=0 worst=-@0
DRR07 FOOTPRINT charge front spill_px=0 worst=-@0
DRR07 FOOTPRINT claw front spill_px=0 worst=-@0
DRR07 FOOTPRINT death front spill_px=0 worst=-@0
DRR07 FOOTPRINT hit front spill_px=0 worst=-@0
DRR07 FOOTPRINT idle front spill_px=0 worst=-@0
DRR07 FOOTPRINT roar front spill_px=0 worst=-@0
DRR07 FOOTPRINT walk front spill_px=0 worst=-@0
DRR07 FOOTPRINT breath rear spill_px=3607 worst=tail@78
DRR07 FOOTPRINT call rear spill_px=3607 worst=tail@66
DRR07 FOOTPRINT charge rear spill_px=3607 worst=tail@66
DRR07 FOOTPRINT claw rear spill_px=3607 worst=tail@54
DRR07 FOOTPRINT death rear spill_px=3607 worst=tail@40
DRR07 FOOTPRINT hit rear spill_px=3607 worst=tail@23
DRR07 FOOTPRINT idle rear spill_px=3620 worst=tail@96
DRR07 FOOTPRINT roar rear spill_px=3927 worst=tail@20
DRR07 FOOTPRINT walk rear spill_px=3910 worst=tail@48
```

## Matched depth-20 encounter rehearsal

The inspection fixture verifier accepted room `20,0` with Zekarion and two
Lightning Wisps. Both comparison sides started from run digest
`077c4d5d0666d3dfe9f84edd6831599797c91f85525e3b89af1f42c37a3793b4`.
The input-driven attack, walk, hit and death takes isolate the boss in the
same room. The authored claw take samples the retained animation on the
board using the original 0.42 contact mapping. It produces no combat outcome.

| Take | drr-03 frames | drr-07 frames |
| --- | ---: | ---: |
| Roar | 114 | 114 |
| Idle | 240 | 240 |
| Front rest with hero | 1 | 1 |
| Walk toward the camera | 12 | 12 |
| Storm Lash (`storm_claw`) | 88 | 88 |
| Overload (`tempest_breath`) | 88 | 88 |
| Skybreak | 88 | 88 |
| Call Wisps | 59 | 59 |
| Authored claw | 54 | 54 |
| Hit | 26 | 26 |
| Death | 83 | 83 |

The first walk fixture started inside ranged reach, so both sides stayed
idle before attacking. The corrected fixture puts the hero at `(4,8)`
and triggers a real approach. The final comparison printed
`DRR07 MATCHED FIGHT RECEIPTS PASS takes=11` and
`DRR07 SURFACES DRY RUN PASS (fight, pre_battle, grimoire, recap; 1920x1080; UI scale 100%)`.
Its headless support receipt printed
`DRR07 LIVE WALK support_samples=12 max_plant_drift=0.000126`.
[Headless rehearsal and receipts](../../output/drr07/fight-final) ·
[Initial walk witness](../../output/drr07/fight-rehearsal/branch/walk_front/runner.log)

## Test and probe results

| Check | Observed result |
| --- | --- |
| Protected files and pins | `DRR07 PROTECTED PASS files=636 other_density_entries_identical=true` and `DRR07 APPROVED PINS PASS (inventory, digests, image bounds and sheets)`. [Log](../../output/drr07/protected.log) |
| Godot sidecars | `DRR07 SIDECARS PASS files=270 new_script_uids=10`. The check includes untracked unit files. |
| Protected composite | `ART IDENTITY REPLAY: PASS` and byte-identical processed PNG replay. [Source log](../../output/drr07/source.log) |
| Case structure and painted bind | `"ok": true` and `"errors": []`. `DRR07 REGISTERED BIND PIXELS PASS parts=26 meshes=6`. [Validation](../../output/drr07/validate.log) |
| Editable case load | `CUTOUT_WORKFLOW_EDITABLE_CHECK: PASS (1046 loaded pose samples; pixel parity requires native rendering)`. [Log](../../output/drr07/editable.log) |
| Focused Godot | `DRR07 FOCUSED GODOT FAIL failures=1` on both drr-07 and drr-03. The actor-presentation, dragon-boss, dragon-pressure and cutout-render-gate driver reports the same inherited `Grimoire preserves the approved lore: enemy:iskaldra`. [Branch](../../output/drr07/focused.log) · [Baseline](../../output/drr07/focused-baseline.log) |
| Cutout workflow | `Ran 16 tests in 0.737s` · `OK`. [Log](../../output/drr07/cutout-workflow.log) |
| Art identity | `Ran 111 tests in 91.047s` · `OK`. [Log](../../output/drr07/art-identity.log) |
| UI identity | `Ran 25 tests in 3.858s` · `OK`. [Log](../../output/drr07/ui-identity.log) |
| Rules-text lint | `Ran 3 tests in 0.052s` · `OK` · `PASS: Rules text lint (16 existing hits)`. [Log](../../output/drr07/rules.log) |
| Working art inventory | `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)`. This checks the staged legacy binding. [Log](../../output/drr07/gate-inventory.log) |
| Board density | `rest rebake needed: assets/units/zekarion_cutout/front/rest.png: rest pixels changed since recorded rebake` and `rest rebake needed: assets/units/zekarion_cutout/rear/rest.png: rig part pixels changed since recorded rebake`. Both rest records bind the combined part digest. The rear files match the baseline. [Log](../../output/drr07/density.log) |
| Approved-content package | `Ran 1 test in 14.970s` · `OK`. [Log](../../output/drr07/approved-content.log) |
| Turn-order portraits | `TURN ORDER STILL PORTRAITS: PASS (6 identities + Unknown Presence; rail + landing strip; 30 processed frames)`. `TURN ORDER PORTRAITS SEMANTICS: FAIL` on both worktrees, with the same five unrelated portrait-pixel assertions and one distinctness assertion. [Branch](../../output/drr07/turn-order.log) · [Baseline](../../output/drr07/turn-order-baseline.log) |
| Shadow cache | `DRR07 SHADOW STAGED REST PASS entries=1` · `DRR07 SHADOW SCOPE PASS unchanged_entries=64`. [Stage](../../output/drr07/shadow-stage.log) · [Scope](../../output/drr07/shadow-scope.log) |
| Native adoption rehearsal | `DRR07 REST DRY RUN PASS views=1` · `DRR07 SHADOW DRY RUN PASS entries=1` · `DRR07 PORTRAIT VERIFY PASS focus=(78, 157)` · `DRR07 ADOPTION DRY RUN PASS (rig, shadow extraction and staged portrait)`. [Log](../../output/drr07/adopt-dry.log) |
| Python default | `SELECTED MODULES: 23 of 59` · `Ran 196 tests in 31.391s` · `OK`. The optional timing cache write was denied in shared Git metadata. [Group](../../output/drr07/python-default.log) · [Isolation audit](../../output/drr07/python-audit/isolation-audit.md) |

The retained `tests/zekarion_cutout_asset_probe.gd` targets v01. The
retained gameplay and roster probes require native renderer readback.
This unit supplies the v03 editable renderer and matched encounter
launchers. Both project-wide test suites were deferred to the merge
workflow specified in the brief.

### Reproduce headless

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-07
drr07_base=/Users/borgerding/workspace/Labyrinth.worktrees/drr-03
tools/drr07/native.sh --dry-run "$drr07_base" "$PWD/output/drr07/fight-final"
tools/drr07/headless.sh "$drr07_base" "$PWD/output/drr07/geometry-final" "$PWD/output/drr07/fight-final/branch/rest_front/take.json"
tools/drr07/adopt_native.sh --dry-run
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-07 --stream -- godot --headless --path . --script tools/cutout_pipeline/preview.gd -- --case "$PWD/experiments/cutouts/zekarion/v03/cutout.json" --check-only
python3 tools/godot_task_runner.py --task-id drr-07 --stream -- godot --headless --path . --script tools/drr07/focused.gd
python3 tools/godot_task_runner.py --task-id drr-07 --project "$drr07_base" --stream -- godot --headless --path "$drr07_base" --script "$PWD/tools/drr07/focused.gd"
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-07 --stream -- godot --headless --path . --script tests/turn_order_portraits_probe.gd -- --semantics-only
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-07 --project "$drr07_base" --stream -- godot --headless --path "$drr07_base" --script tests/turn_order_portraits_probe.gd -- --semantics-only
python3 tools/art_identity_gate.py check --kit spec/art_identity/adoptions/zekarion/front/kit.pending.json
python3 tools/art_identity_gate.py check --id zekarion
OPENBLAS_NUM_THREADS=1 python3 tests/test_art_identity_gate.py
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
python3 tools/process_board_density.py --check --only zekarion
python3 -m unittest tests.test_cutout_workflow.CutoutWorkflowTests
LABYRINTH_TASK_ID=drr-07 LABYRINTH_CEL_LOOK=off python3 -m unittest -v tests.test_approved_content_manifest
python3 tools/run_python_suite.py --shards 4 --audit-only --output-dir "$PWD/output/drr07/python-audit"
LABYRINTH_TASK_ID=drr-07 LABYRINTH_CEL_LOOK=off GIT_OPTIONAL_LOCKS=0 python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$PWD/output/drr07/python-default"
```

### Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-07 && tools/drr07/adopt_native.sh "$PWD/output/drr07/adoption"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-07 && tools/drr07/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/drr-03 "$PWD/output/drr07/native"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-07 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-07 --run-id drr07-owner-inspection --manifest "$PWD/output/drr07/owner-inspection.json" --launch --scenario dragon --dragon-id zekarion --dragon-depth 20 --dragon-case encounter
```

The native launcher uses a 1920×1080 viewport at 100% UI scale,
`LABYRINTH_CEL_LOOK=all`, and MovieWriter audio. It drives recorded input
through the viewport and pairs drr-03 on the left with drr-07 on the right.
The expected native output under `output/drr07/native` includes:

- `{release,branch}/rest_front/rest_front_{1x,3x}.png` with the hero and boss.
- `{release,branch}/surfaces/manifest.json` with the board and turn order,
  pre-battle, Grimoire and recap images.
- `*_release_left_branch_right.mp4` and `*_contact_sheet_3x.png` for the
  animated takes.
- `rear_differences.json` for decoded rear frames in both reflections.
- `editable-reel/videos/cutout_review.mp4`, saved scenes, render manifest
  and `editable-reel/contact-sheets/*_3x.png` for nine authored clips.
- `output/drr07/adoption/rests.json` binds the native 255×255 front rest.

The native launcher runs these editable-render steps internally:

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-07 && LABYRINTH_CEL_LOOK=all python3 tools/cutout_workflow.py render experiments/cutouts/zekarion/v03 --task-id drr-07 --output "$PWD/output/drr07/native/editable-reel"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-07 && python3 tools/cutout_workflow.py verify-render experiments/cutouts/zekarion/v03 --output "$PWD/output/drr07/native/editable-reel"
```

## Files changed

- `experiments/cutouts/zekarion/v03/` — editable case, registered paint,
  ownership, meshes, sampler, clips and forked rear.
- `assets/units/zekarion_cutout/front.json` and `front/` — production
  front. `scripts/zekarion_cutout/{motion,renderer}.gd` — front motion
  retarget. `scripts/actor_presentation.gd` — Zekarion's front floor profile.
- `assets/art/portraits/zekarion.png` and Zekarion's front entry in
  `assets/generated/unit_shadow_cache.res`. The catalog continues to load
  `assets/units/zekarion_cutout/front/rest.png`.
- Zekarion's front entries and source images in
  `spec/assets/board_pixel_density/`, art records under
  `spec/art_identity/` and asset pins in `tests/approved_asset_pins.json`.
- `spec/zekarion_cutout_runtime.md` and `tools/drr07/`.

## Chosen defaults

- Proof uses 60 Hz sampling, a 0.001 source-px tolerance for pose/rigid/plant
  checks and a 0.2 screen-px live drift limit. The floor witness inherits
  the drr-05 inset and tolerance. Three bottom painted rows measure the soles.
- The native fixture uses depth 20. Proof positions use boss `(4,3)` and
  hero `(4,7)` for the front still, `(4,8)` for the walk, `(4,6)` for spells
  and `(4,5)` for adjacent takes. The rear witness uses `(4,1)`. Quick Stab
  triggers hit/death. The death take starts the boss at 1 HP.
- Scratch captures stay under `output/drr07`. The fight probe inherits a
  10 s observation window. Native rest and reel use a fixed 512×512 rig
  canvas.

## Design placeholders and open issues

- `TODO_DESIGN_art_identity_thin_rel` records the measured gate exception.
  Art certification remains pending the native sheet decision.
- `TODO_DESIGN_live_socket_routing` records the gap between legacy authored
  clip names and today's live presentation routes. The authored anchors
  resolve on the new anatomy. The encounter uses the inherited routing.
- The literal 2× viewing-sheet comparison is outside ±3%. The normalized
  six-to-one art registration is within ±3% under the director's prior
  decision to retain the shared scale.
- Native rest, final density recording, editable save/reload pixel parity,
  decoded rear parity, board captures and audio still require a window
  server. The art-gate record and proof scripts are staged for that pass.

## Director decisions and native judgement (2026-11-28)

- `TODO_DESIGN_art_identity_thin_rel`: exception granted (approved tattered wings and tail; painting protected).
- `TODO_DESIGN_live_socket_routing`: keep the inherited live routes (Storm Lash ranged, Overload ground), as release.
- Natives judged OK (`tools/drr07/adopt_native.sh` then `tools/drr07/native.sh` vs drr-03): DRR07 MATCHED FIGHT
  RECEIPTS PASS takes=11, every FIGHT NATIVE take PASS, SURFACES NATIVE PASS, REAR unchanged (differing_frames=0),
  live walk max_plant_drift 0.000126. On the 1080p board the new front stands about 1.4x the hero, like Tharokh and
  Noctyrax's new fronts; the SIZE line's 0.9936 registration is the 1x-vs-2x sheet compare. Paws stay inside the
  footprint; storm claw, breath, skybreak and walk show no tears and the neck plates hold. The adoption run's rebakes
  (rest, portrait, shadow cache, pins, candidate entries) are committed with this record.

## Director decisions on review 60127f1fc (2026-11-28)

- P2 art gate legacy, not a certified kit: deferred to drr-10 (certify every new dragon front as a kit bound to the
  dated owner verdicts and sheet digests).
- P3 stale zekarion entry in `tools/build_turn_order_assets.gd`: deferred to drr-10 (per-entry window and resize in the
  shared builder, same recipe as `tools/drr07/build_portrait.gd`: focus (78,157), HEAD_WINDOW 66, nearest to 128).
- P2 rest installer accepts stale RGB, P3 shadow dry run accepts an old entry, P3 walk proof ignores the support
  flag: declined. Director-run tools only; the installed rest, shadow entry and walk were checked natively.
