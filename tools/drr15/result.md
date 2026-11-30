# drr-15 · Zekarion rear candidate

The `zekarion-back-5` painting is staged on the editable v04 and production
rear rigs in the uncommitted `codex/drr-15` worktree. The verified encounter
is room `20,0` at depth 20. Native readback, audio and the owner's verdict
are pending.

## Requirements

| Requirement | Result |
| --- | --- |
| 1. Implement decisions 1–8 and promote the rear | The editable and production rigs use the new rear with 22 joints, 24 parts and 11 skinned meshes. All nine clips pass the headless joint-budget and seam audit, and all required floor-contact clips have zero out-of-inset plant pixels. Decision 1's two sole extents remain outside the ±5% bands. Decision 8's texture-shadow routing is blocked by the shared code boundary. |
| 2. Art gate | The processed pixels reproduce the director's SHA-256. The gate sheet and per-metric review report show the production front and rear, the rear's chroma and value consistency passes, and the failed height and edge-light bands. The candidate entry awaits the owner's verdict and a native judge result. |
| 3. Replayable adoption | `adopt.py <raw png>` replays processing, fitting, semantic ownership, skinning, production staging, pins, rear cache and headless proof. It exits 1 on the unmet sole-extent criterion. A new painting with different anatomy can supply a replacement `--registration` data file. `adopt_native.sh` contains the native rest → density records → cache → density check → re-pin → approved-content sequence. |
| 4. Typed arrays and lints | New typed arrays use declarations with appended values or existing typed helpers. Art identity and UI identity both passed. The rules-text ratchet stayed at 16 existing hits. The worktree retains the seven inherited tracked sidecar failures reported by Python's default group. |

## Decisions and surfaces

1. **Size.** Uniform nearest-neighbour registration uses the actual depth-20
   board projection. The rear retains scale 2.96 and measures 142 × 163 drawn
   source pixels against 155 × 155 on the front. The root is 1.289298 screen px
   from the four-sole centroid. At rest and through the required clips,
   the four planted paw masks stay inside the 3 px inset in both reflections.
   The pair of projected sole spans is 60.0% and 112.1% of the front. A
   uniform scale cannot close that gap along both axes. The fitted rear
   keeps the painted projection and paw directions, with no per-turn
   runtime scale transition.
2. **Pixels.** The gate uses K=4 and the director's approved front palette
   match. It replays the supplied PNG digest on the 255×255 gate canvas.
   The case retains an exact RGBA partition of its registered master.
   Production uses the existing per-part density `clean` treatment at
   grid 0.51 with unchanged alpha. The production rest is a staged
   assembled bind pending native readback.
3. **Turn.** The submitted paintings use the existing four-way board facing
   policy. Rear-side leg and wing landmarks are registered to the painted
   view, and the mirrored front strike side routes to rear `claw_far`.
4. **Rig.** The rigid head includes both horns and the crest. The wing
   membranes, dorsal plate groups, paws and tail tip each follow a rigid
   basis. The visible plates follow the torso and neck. The concealed
   collar bends through skin weights. The three-joint tail blends through
   the mesh into the rigid tip. The rear has one visible jaw line, so
   the `jaw` joint travels with the head. The foreleg with the hidden
   upper section uses overlapping source paint from the registered master.
5. **Motion.** The v04 clip table matches v03, including roar, hit and death.
   Foreleg strike and collapse distances are retargeted by the measured
   leg reach ratio of 0.578467. The coordinated bob uses body-height ratio
   0.955218. Rear nominal stride is 16.438103 source px at 64% stance, with
   complete diagonal cycles on the existing board distance clock. The
   board still applies the inherited live action routes and result
   boundaries. The authored claw is sampled on the real board separately
   from the real Storm Lash activation. The authored opening roar remains
   front-facing in combat. Its rear pose is included in the editable sweep.
6. **Ground contact.** The rear capsule runs from (147.844828, 160.086207)
   to (84.704082, 184.193878), with half-width 24.737322 and alpha 0.62.
   Its entry rides the root. The rear cache entry is rebuilt from the rear
   bind. The live texture shadow continues to use the front asset through
   `CombatBoardView._unit_hud_anchor_texture`.
7. **Body effect.** The existing source bake keyed 14 rear pixels, seven
   on each horn tip and all on `head`. Eight front pixels keyed. In the
   pose sweep the production FX layer schedules from the sampled rear
   rig. The actual dissolve keeps its shipped arc shutdown.
8. **Surfaces.** The live board body, both rear reflections, destination
   echo, reduced-motion rear rest, facing-specific HUD height, intent-chip
   silhouette and paw obstacles, rear ground-contact capsule, and death
   collapse and dissolve use the new rear. The shared cached texture
   shadow still selects the front rest. The HUD action rectangle already
   encloses all sampled rear bounds. The catalog, portrait and emblem
   remain front-derived.

## Art gate

[Gate review sheet](../../spec/art_identity/adoptions/zekarion/rear/review.png) ·
[Check values and exception reasons](../../spec/art_identity/adoptions/zekarion/rear/review.json) ·
[Pending adoption record](../../spec/art_identity/adoptions/zekarion/rear/candidate_entries.json).

The gate's fixed lineup crops the upper reaches of the 2.96-scale boss
in the row comparisons. The lower landmark panels retain both bodies.
The native board campaign supplies the complete board framing. The
processed preview reports edge light 0.202446 (outside its band),
orphan share 0.182685 (unbanded) and thin relative 0.104775 (inside its
band). The shipped-paint staging reports rear edge light 0.322409 and
drawn height 482.48 (outside their bands). Protected silhouette accents
and four-tile registration explain the exceptions. Both rear consistency
deltas pass.

## Headless proof lines

The audit samples authored phases and checks skinned face winding, paw
and limb joins and bend direction. It tests both floor reflections with
the complete painted paws. Windowed frame pixels and editable-scene
save/reload parity are covered by the native script.

```text
DRR15 PROCESS pixel_sha256=6d010be3b4ec33d975ff44c71f367c81f074e15e813a3074a61c3d784cbebc55 MATCH
DRR15 SIZE sole_extent_rear_vs_front=0.600000,1.120690 drawn_height_ratio=1.051613 FAIL
DRR15 CENTROID offset_px=1.289298
DRR15 BUILD joints=22 parts=24 meshes=11 stride_px=16.438103 body_ratio=0.955218 jaw=rides_head
DRR15 REGISTRATION anchor=(118.090465, 172.304171) height=126.304171 half_width=24.737322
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
DRR15 ART rear height=163 INFO
DRR15 ART rear width=142 INFO
DRR15 ART rear height_drawn=482.48 FAIL
DRR15 ART rear symmetry=0.47392369618480923 PASS
DRR15 ART rear thin_abs=0.030671351248694356 PASS
DRR15 ART rear thin_rel=0.11366441933339666 PASS
DRR15 ART rear feature_px=4.738581832417373 PASS
DRR15 ART rear regions=469 INFO
DRR15 ART rear chroma=0.03577337496578729 PASS
DRR15 ART rear value=0.2606412313971263 PASS
DRR15 ART rear edge_light_share=0.3224092116917626 FAIL
DRR15 ART rear orphan_share=0.09828126483714747 INFO
DRR15 ART rear run_length=2.398861047835991 INFO
DRR15 ART rear lateral_axis=6.615726712645429 INFO
DRR15 ART rear art_scale=2.96 INFO
DRR15 ART rear fit_scale=None INFO
DRR15 ART preview height=214 INFO
DRR15 ART preview width=187 INFO
DRR15 ART preview height_drawn=633.4399999999999 FAIL
DRR15 ART preview symmetry=0.47259803723597593 PASS
DRR15 ART preview thin_abs=0.017051373430560846 PASS
DRR15 ART preview thin_rel=0.10477548111190305 PASS
DRR15 ART preview feature_px=5.550596510432156 PASS
DRR15 ART preview regions=592 INFO
DRR15 ART preview chroma=0.03593054744788425 PASS
DRR15 ART preview value=0.2607046256190946 PASS
DRR15 ART preview edge_light_share=0.20244565217391305 FAIL
DRR15 ART preview orphan_share=0.1826854542463951 INFO
DRR15 ART preview run_length=2.235171568627451 INFO
DRR15 ART preview lateral_axis=None INFO
DRR15 ART preview art_scale=2.96 INFO
DRR15 ART preview fit_scale=1.0 INFO
DRR15 ART rear_consistency chroma_delta=0.0016714839875412967 PASS
DRR15 ART rear_consistency value_delta=0.0004809192591006539 PASS
DRR15 STAGE rear_parts=24 orphan_share=0.209952 mode=clean grid=0.51
DRR15 SHADOW STAGED REST PASS entries=1
DRR15 CASE parity_error=0.000061 walk_max_plant_drift=0.000082 minimum_supports=2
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
DRR15 FOOTPRINT rear breath frames=158 outside_px=0 worst=-@0 PASS
DRR15 FOOTPRINT rear call frames=134 outside_px=0 worst=-@0 PASS
DRR15 FOOTPRINT rear charge frames=134 outside_px=0 worst=-@0 PASS
DRR15 FOOTPRINT rear claw frames=110 outside_px=0 worst=-@0 PASS
DRR15 FOOTPRINT rear death frames=82 outside_px=0 worst=-@0 EXEMPT
DRR15 FOOTPRINT rear hit frames=48 outside_px=0 worst=-@0 PASS
DRR15 FOOTPRINT rear idle frames=218 outside_px=0 worst=-@0 PASS
DRR15 FOOTPRINT rear rest frames=2 outside_px=0 worst=-@0 PASS
DRR15 FOOTPRINT rear roar frames=230 outside_px=0 worst=-@0 PASS
DRR15 FOOTPRINT rear walk frames=118 outside_px=1134 worst=claw_near@45 EXEMPT
DRR15 HUD rear mirrored_radius=84.050012 top=-130.528805 bottom=44.872831 PASS
DRR15 RIGID max_basis_error=0.000001 PASS
DRR15 FX rear glow_px=14 front glow_px=8 parts=head
DRR15 FX HORN TIPS coverage=[7, 7] PASS
DRR15 FX ANCHORS breath=2857 call=2746 charge=2750 claw=1283 death=1057 hit=740 idle=3010 rest=0 roar=3025 walk=1763
DRR15 FRONT unchanged=true differing_frames=0
DRR15 OTHERS unchanged=true
DRR15 FAIL clips=9
```

The overall line is `DRR15 FAIL clips=9` because the sole-span criterion
failed. All sampled clip budgets, painted joins, required floor cases,
rigid bases, head FX coverage and protected-input comparisons passed.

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
| `upper_far` | 90.00 | 2.01 | 20.32 | 32.68 | 6.84 | 6.62 | 4.26 | 1.13 | 4.18 | 22.91 |
| `lower_far` | 90.00 | 4.18 | 19.78 | 56.27 | 5.10 | 12.75 | 8.55 | 7.62 | 3.40 | 43.21 |
| `claw_far` | 90.00 | 2.27 | 30.12 | 37.96 | 4.42 | 7.29 | 4.76 | 6.08 | 7.29 | 20.14 |
| `upper_near` | 90.00 | 0.90 | 34.31 | 10.14 | 7.40 | 2.92 | 1.89 | 4.69 | 9.00 | 1.61 |
| `lower_near` | 90.00 | 2.36 | 12.22 | 9.02 | 7.50 | 7.05 | 4.77 | 3.89 | 0.57 | 46.10 |
| `claw_near` | 90.00 | 3.33 | 27.64 | 2.36 | 5.51 | 10.48 | 6.92 | 8.34 | 8.47 | 31.38 |
| `thigh_far` | 90.00 | 1.34 | 14.39 | 0.00 | 0.00 | 0.00 | 0.00 | 1.46 | 0.00 | 0.00 |
| `shin_far` | 90.00 | 1.11 | 33.66 | 0.00 | 0.00 | 0.00 | 0.00 | 3.76 | 0.00 | 0.00 |
| `foot_far` | 90.00 | 0.22 | 31.57 | 0.00 | 0.00 | 0.00 | 0.00 | 2.39 | 0.00 | 0.00 |
| `thigh_near` | 90.00 | 0.96 | 13.42 | 0.00 | 0.00 | 0.00 | 0.00 | 0.29 | 0.00 | 0.00 |
| `shin_near` | 90.00 | 1.37 | 12.40 | 0.00 | 0.00 | 0.00 | 0.00 | 2.90 | 0.00 | 0.00 |
| `foot_near` | 90.00 | 0.42 | 14.28 | 0.00 | 0.00 | 0.00 | 0.00 | 2.63 | 0.00 | 0.00 |
| `tail_base` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `tail_mid` | 2.01 | 0.00 | 2.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `tail_tip` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |

### Encounter rehearsal

The depth-20 fixture verified before the scripts mounted RunScene. Walk,
hit, death, the turn and the real intent activations used viewport input.
The proof-only setup chose the hero and boss tiles and suppressed other
enemy turns. The fixture, take receipts and logs are under
[`output/drr15/fight-final/`](../../output/drr15/fight-final).

```text
DRR15 FIGHT DRY RUN rest_front frames=1 facing=front fx_frames=0
DRR15 FIGHT DRY RUN rest_back frames=1 facing=rear fx_frames=0
DRR15 FIGHT DRY RUN idle_rear frames=240 facing=rear fx_frames=85
DRR15 LIVE WALK rear planted_samples=20 max_plant_drift_px=0.000136
DRR15 FIGHT DRY RUN walk_rear frames=12 facing=rear fx_frames=4
DRR15 TURN front,rear,front PASS fx={ "rear": 22, "front": 29 }
DRR15 FIGHT DRY RUN storm_claw frames=88 facing=rear fx_frames=48
DRR15 FIGHT DRY RUN authored_claw frames=54 facing=rear fx_frames=28
DRR15 FIGHT DRY RUN tempest_breath frames=88 facing=rear fx_frames=48
DRR15 FIGHT DRY RUN skybreak frames=88 facing=rear fx_frames=48
DRR15 FIGHT DRY RUN call_wisps frames=59 facing=rear fx_frames=42
DRR15 FIGHT DRY RUN hit frames=23 facing=rear fx_frames=10
DRR15 FIGHT DRY RUN death frames=83 facing=rear fx_frames=0
```

The base walk and turn ran with the same fixture and probe. The saved
state and combat-state digests matched, as did the 12-frame walk and
174-frame turn. [Walk](../../output/drr15/fight-baseline/walk_rear/runner.log) · [Turn](../../output/drr15/fight-baseline/turn/runner.log). The real ground-pattern routes and the authored
skeleton clips are both included. The death receipt captures the rear
through the 83-frame sequence with its existing FX shutdown.

## Tests and probes

| Check | Observed result |
| --- | --- |
| Case structure | `"ok": true` · `"errors": []` · rear 22 joints, 24 parts, 11 meshes, 4932 vertices. [Log](../../output/drr15/adopt-verified.log) |
| Maintained cutout preview, headless | `CUTOUT_WORKFLOW_EDITABLE_CHECK: PASS (1046 loaded pose samples; pixel parity requires native rendering)`. [Log](../../output/drr15/editable-final.log) |
| Focused Godot | `DRR07 FOCUSED GODOT PASS failures=0`. Actor presentation, dragon boss and pressure mechanics and cutout render gate. [Log](../../output/drr15/focused-final.log) |
| Dragon and roster runtime | The authored/production parity sweep and packaged approved-content smoke ran headless. The retained Zekarion gameplay and enemy roster gameplay probes read rendered pixels and are listed in the native commands below. The older Zekarion asset probe pins v01. The v04 sweep replaces that reference for this unit. |
| Threats at rest | `THREATS AT REST TEST RESULT: PASS (15731 assertions; includes compass suite)`. [Log](../../output/drr15/threats.log) |
| Owner feet | `PT15 SOLE CACHE: 20 warm layouts; clips=0 projections=0 source_scans=0` · `PT15 OWNER FEET RESULT: PASS (55 assertions; 0 failures)`. [Log](../../output/drr15/owner_feet.log) |
| Art identity | `Ran 113 tests in 82.850s` · `OK`. [Log](../../output/drr15/art-lint.log) |
| UI identity | `Ran 25 tests in 4.309s` · `OK`. [Log](../../output/drr15/ui-lint.log) |
| Rules text | `Ran 3 tests in 0.070s` · `OK` · `PASS: Rules text lint (16 existing hits)`. [Log](../../output/drr15/rules-lint.log) |
| Shadow cache scope | `DRR15 SHADOW SCOPE PASS unchanged_entries=67`. Staged rear entry matches the rest source digest. [Log](../../output/drr15/shadow-scope.log) |
| Board density | `rest rebake needed: assets/units/zekarion_cutout/front/rest.png: rig part pixels changed since recorded rebake` and `rest rebake needed: assets/units/zekarion_cutout/rear/rest.png: rest pixels changed since recorded rebake`. Both view records bind the combined part digest. The front rest PNG itself matches the base. [Log](../../output/drr15/adopt-dry-final.log) |
| Native adoption rehearsal | `DRR15 REST DRY RUN PASS views=1` · `DRR15 SHADOW DRY RUN PASS entries=1` · `DRR15 ADOPTION DRY RUN PASS (rear rig, shadow extraction and approved content)`. [Log](../../output/drr15/adopt-dry-final.log) |
| Approved content | `Ran 1 test in 10.612s` · `OK` in the final adoption rehearsal. [Log](../../output/drr15/adopt-dry-final.log) |
| Python isolation and default group | `ISOLATION AUDIT: 59 modules` · `SELECTED MODULES: 23 of 59` · `Ran 196 tests in 28.053s` · `FAILED (failures=1)`. The one failure reports seven missing tracked UIDs in `tools/gfix58/` and `tools/qa152/`. The unchanged base reproduces the same seven. The timing cache write was denied by read-only Git metadata. [Default](../../output/drr15/python-default.log) · [Base verification](../../output/drr15/sidecars-base.log) |
| Owned sidecars | `DRR15 OWNED SIDECARS PASS files=263`. This check includes untracked drr-15 files. |

### Headless reproduction

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-15
LABYRINTH_CEL_LOOK=off OPENBLAS_NUM_THREADS=1 python3 tools/drr15/adopt.py tools/drr15/ref/zekarion_rear_raw.png
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-15 --stream -- godot --headless --path . --script tools/cutout_pipeline/preview.gd -- --case "$PWD/experiments/cutouts/zekarion/v04/cutout.json" --check-only
tools/drr15/native.sh --dry-run "$PWD/output/drr15/fight-final"
tools/drr15/adopt_native.sh --dry-run
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-15 --stream -- godot --headless --path . --script tools/drr07/focused.gd
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-15 --stream -- godot --headless --path . --script tests/threats_at_rest_test.gd
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-15 --stream -- godot --headless --path . --script tests/pt15_01_owner_feet_check.gd
OPENBLAS_NUM_THREADS=1 python3 tests/test_art_identity_gate.py
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
python3 tools/run_python_suite.py --shards 4 --audit-only --output-dir "$PWD/output/drr15/python-audit"
LABYRINTH_TASK_ID=drr-15 LABYRINTH_CEL_LOOK=off GIT_OPTIONAL_LOCKS=0 python3 tools/run_python_suite.py --shards 4 --output-dir "$PWD/output/drr15/python-default"
```

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-15 && tools/drr15/adopt_native.sh "$PWD/output/drr15/owner-adoption"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-15 && tools/drr15/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/release "$PWD/output/drr15/native"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-15 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-15 --run-id drr15-owner-inspection --manifest "$PWD/output/drr15/owner-inspection.json" --launch --scenario dragon --dragon-id zekarion --dragon-case encounter --dragon-depth 20
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-15 && LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py tests/zekarion_cutout_gameplay_probe.gd --task-id drr-15 --no-headless --display-driver macos --audio-driver Dummy --timeout 180 --expect-size 1920x1080 --result-manifest "$PWD/output/drr15/zekarion-gameplay.json"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-15 && LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py tests/enemy_cutout_roster_gameplay_probe.gd --task-id drr-15 --no-headless --display-driver macos --audio-driver Dummy --timeout 300 --expect-size 1920x1080 --result-manifest "$PWD/output/drr15/roster-gameplay.json"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-15 && LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py tests/board_density_probe.gd --task-id drr-15 --no-headless --display-driver macos --audio-driver Dummy --timeout 120 --expect-size 1920x1080 --result-manifest "$PWD/output/drr15/board-density.json" -- --label drr15
```

The capture launcher uses 1920×1080 at 100% UI scale with
`LABYRINTH_CEL_LOOK=all` and records MovieWriter audio. It pairs the
unchanged `3448acd9c` worktree on the left with drr-15 on the right.
The live input uses viewport events. Expected paths under
`output/drr15/native` include `rests_{1x,3x}_front_top_rear_bottom.png`,
`*_release_left_branch_right.mp4`, `*_contact_sheet_3x.png`,
`{release,branch}/front-parity/pixels.json` and
`editable-reel/rear-contact-sheets/*_3x.png`. The editable reel runs
`cutout_workflow.py render` and `verify-render` internally. The adoption
manifest is `output/drr15/owner-adoption/rests.json`.

## Files changed

- `experiments/cutouts/zekarion/v04/`. Editable case, registered rear
  master, ownership and skin recipes, rig and matching front closure.
- `assets/units/zekarion_cutout/rear.json` and `rear/`. Production layout,
  rear parts and staged rest.
- `scripts/zekarion_cutout/{motion,renderer}.gd` and
  `scripts/actor_presentation.gd`. Rear retarget, socket and registration.
- `assets/generated/unit_shadow_cache.res`, Zekarion's rear records and
  sources under `spec/assets/board_pixel_density/`, and his rear pins in
  `tests/approved_asset_pins.json`.
- `spec/art_identity/registry.json` and the new
  `spec/art_identity/adoptions/zekarion/rear/` receipt, raw replay inputs,
  sheet, checks and pending certification.
- `spec/zekarion_cutout_runtime.md` and `tools/drr15/`. Runtime history,
  adopted inputs, tools, proof contracts and report.

## Chosen defaults

- Depth 20 for encounter proof, 60 Hz audit sampling and a 0.001
  source-pixel/basis tolerance. The walk witness uses a 0.2 px live
  support-drift limit from drr-07.
- The proof RNG uses seed 15. Four-second idle is captured at 240 frames.
  Turn proof holds each view for 36 frames. The hero and boss proof
  positions are named in `fight.gd`. These are probe inputs.
- Pose contact witnesses sample the existing authored phase keys. The 3×
  editable crop uses an eight-source-pixel margin for all four poses.

## Design placeholders and open issues

- `TODO_DESIGN_zekarion_rear_sole_extent`. The selected painted stance
  cannot match both front sole spans within ±5% with a uniform fit.
- `TODO_DESIGN_zekarion_rear_texture_shadow`. The rear cache entry and
  capsule are ready. The shared draw still selects the front texture
  shadow and a facing-based switch requires scope approval.
- `TODO_DESIGN_zekarion_rear_owner_verdict` and
  `TODO_DESIGN_zekarion_rear_judge`. The candidate adoption still needs
  the native review and owner verdict. No certification or publication
  has taken place.
- The headless seam audit uses a one-pixel sampling tolerance. Actual
  outline continuity, native rest parity and decoded front-frame equality
  are for the director's windowed run. The gate records all metric failures.
