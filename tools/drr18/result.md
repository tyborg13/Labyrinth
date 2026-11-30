# drr-18 · Noctyrax's rear fight rig

The approved diagonal rear is staged on Noctyrax's production rig and in the
editable [v04 case](../../experiments/cutouts/noctyrax/v04). The final adoption
replay printed `DRR18 PASS clips=9`. The work remains uncommitted. Native
readback and the owner's board verdict are pending.

## Acceptance

| Requirement | Implemented and verified |
| --- | --- |
| 1. Decisions 1–8 and promotion | Forked v03 to v04. The preserved 22-joint graph carries the new rear with 29 parts and 12 meshes. The staged production closure, board registration, texture shadow, rear HUD and intent coverage use the new bind. All nine authored clips pass the frame audit. Both reflections fit all four soles. The native rest still needs readback. |
| 2. Art identity | The owner raw and tone step replay to the director's exact preview pixels. The [gate sheet](../../spec/art_identity/adoptions/noctyrax/rear/review.png), [board-scale sheet](../../spec/art_identity/adoptions/noctyrax/rear/board_review.png) and [metric record](../../spec/art_identity/adoptions/noctyrax/rear/review.json) show the height exception and passing rear consistency. The live registry tracks the staged pixels. The [kit candidate](../../spec/art_identity/adoptions/noctyrax/rear/candidate_entries.json) is ready for native bindings and a verdict. The protected front still passes its drr-12 certificate. |
| 3. Replay | `adopt.py <raw png> [--tone <json>] [--registration <json>]` builds and audits the rear from source to production staging. `adopt_native.sh` claims a fresh directory, captures the native rest, records the rear receipt, rebuilds the cache, checks density, re-pins and runs the package test. Its headless rehearsal passed. The combined density checker issue is recorded below. |
| 4. Compatibility and lints | New typed GDScript arrays use explicit declarations with typed appends or the existing typed assignment pattern. The art gate ran 113 tests and the UI identity lint ran 25 tests, both `OK`. Windows execution is pending. |

## Decisions

1. The posted rear draws 198 source px. The posted comparison used a 197 px
   front, and the certified release front actually draws 161 source px.
   At equal scale the release ratio would be 1.229814. The brief's cap
   therefore makes the rear ratio `1.10 × 161 / 198 = 0.894444444444` and
   its art scale 1.663666667. The new floor anchor is
   `(127.898034, 199.022775)`. Each complete sole contact fits the 3 px
   inset in both reflections. The existing action bounds contain the sweep.
2. The source keeps its 255×255 frame, size 175×198 and placement [41,48].
   The gate reduces it at K=4. The exact-source density partition preserves
   all decoded bind pixels. The density grid is 0.84 at the rear scale.
   Source files, opaque hidden donors and mesh UVs come from the one
   supplied painting.
3. The rump, haunches and tail sit at lower left. The neck and head run
   away toward the upper right. The rear stance pairs swap side roles
   relative to the front motions, and every claw maintains its painted basis.
4. The 22 v03 joint IDs and parent edges remain. Head, wing panels and tips,
   four claws and tail blade are rigid. The torso and visible neck plates are
   rigid. The leg fields, collar overlaps and tail deform between their
   registered pivots. The initial full rear claw lift and death buckle folded
   painted foreleg faces. The claw reach control is capped to 58% of the
   unretargeted rear excursion, at a 12.76 source px maximum preparation lift.
   Death caps body buckle at 12 source px against the short rear foreleg
   sockets. The resulting rotations and signed bends fit the table below.
   Clip times and result boundaries are the v03 values.
5. The board adds a lookup for dragons with production rear rests. Loading,
   HUD clearance, coverage and shadows use that route. Noctyrax is its first
   entry.
6. The rear reuses idle 2.4 s, walk 0.85 s with 65% stance, claw 1.1 s,
   breath/coil 1.2 s, eclipse 1.6 s, entry roar 1.9 s, hit 0.36 s and death
   0.64232 s. The rear idle bob scales the current front bob by 1.55 from
   the two torso masks. The rear nominal stride is 13.873489 source px.
   Live walk fits complete cycles to board travel under the existing combat
   scheduler. A headless rear tile step sampled 11 support frames with
   0.000122 screen px maximum drift. The opening roar keeps its existing
   front route and the authored roar sweep covers the rear. The death
   reaction starts from the last submitted pose.
7. The rear contact axis spans the farthest painted sole pair. The contact
   capsule has half-width 33.443192 source px and alpha 0.62. It uses the
   existing root submission at the actor centre. The rear texture-shadow
   cache was regenerated, and the other 66 entries matched the base.
8. The existing umbral wisps use 610 rear candidate emission cells across
   six active paint surfaces, versus 410 front cells. Every sampled active
   clip emitted from painted rear texels. Death and reduced motion keep
   their existing FX shutdown. The live turn observed wisps on each view.

## Board surfaces

| Surface | Source and proof |
| --- | --- |
| Live board and both rear reflections | The persistent Noctyrax viewport submits the v04 rear rig and its registered rectangle. Both rear reflections were sampled in the live depth-24 encounter. |
| Reduced-motion rest | The same rear rig submits its bind pose. The focused check exercises all four facings. |
| HUD clearance and coverage | The new rear rest projects through the live rear rectangle, including scale and reflection. The expanded intent and silhouette probes agree on current width. |
| Ground-contact capsule | The rear entry in ActorPresentation extends between the measured sole contacts and follows the board root. |
| Texture shadow | The rear cache entry supplies the silhouette. Mirroring the source before projection preserves the original light direction. Both meshes bind the rear digest and differ under reflection. |
| Death dissolve | The existing dissolve takes the same persistent rear viewport. Reaction blending starts from the actual last joint transforms. |
| Intent-chip soles | The existing intent placement loader reads the four production `claw_*` parts and uses the rear rectangle for their projection. The owner-feet and threats suites pass. |
| Destination preview | The existing actor-key lookup borrows the same persistent directional renderer for the destination witness. |
| Movement echo | Enemy move-preview sprites draw that borrowed texture and registered rear rectangle, with the existing echo tint. |
| Glow and wisps | The unchanged FX layer samples the rear rig's active Sprite2D/mesh surfaces while board art uses its existing particle composite. |

## Board code ranges

All ranges refer to `scripts/combat_board_view.gd` in this worktree.

| Lines | Change |
| --- | --- |
| 330–334 | Add the production rear rest table and remove Noctyrax's legacy shoulder override. |
| 12216–12222, 12225–12228 | Get the active rear from the table and project the corresponding rest for HUD clearance. |
| 16150–16155 | Load the table's two rests and queue the rear shadow source. |
| 16787–16788, 16838–16841 | Apply rear scale around the registered root for the rig and the rear rest coverage query. |
| 17410–17411, 17422, 17424–17425, 17435, 17446, 17454–17468 | Select the rear rest, draw rectangle and shadow origin before shadow submission. |
| 17513–17514, 17620, 17624–17628, 17637–17639 | Partition shadow caches by reflection and reflect rear silhouette geometry before projection. |

## Evidence

- [CPU contact sheet](sheets/rear_fight_size.png) at the measured fight scale and [4× join crops](sheets/rear_joins_4x.png) for neck, both wing roots and tail root. Each crop uses the corresponding channel's deepest sampled bend. [Frame measurements](../../output/drr18/audit.json)
- [Headless adoption and pose proof](../../output/drr18/adopt.log), [live branch geometry](../../output/drr18/live-branch.json) and [release geometry](../../output/drr18/live-release.json). They share the same verified depth-24 encounter state. The authored front comparison covers 689 samples against the release sampler and checks the front paint/layout bytes. The native pixel comparison covers both reflections in the owner campaign.
- [Fight rehearsal](../../output/drr18/rehearsal-verified) contains the take receipts and contract check. A first rehearsal used a turn origin that started on the rear. The corrected adjacent route starts front, turns rear, and returns front through viewport input. All 11 contract receipts use the same encounter save hash. The native launcher rejected the occupied witness directory.

## Joint budgets

Maximum absolute local rotation in degrees on each sampled clip. Each frame also checks painted mesh winding, socket adjacency, signed limb bend and canvas bounds.

| Joint | Limit | idle | walk | claw | breath | coil | eclipse | roar | hit | death |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| body | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| neck | 18.33 | 0.00 | 0.00 | 3.44 | 11.46 | 6.88 | 9.17 | 15.35 | 3.68 | 10.31 |
| head | 6.88 | 0.00 | 0.00 | 0.00 | 6.88 | 0.00 | 4.58 | 5.84 | 0.00 | 2.58 |
| wing_far | 13.75 | 0.00 | 0.00 | 0.00 | 3.44 | 5.73 | 6.30 | 11.20 | 2.55 | 6.30 |
| wing_far_tip | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| wing_near | 13.18 | 0.00 | 0.00 | 3.72 | 4.01 | 7.45 | 7.45 | 11.69 | 3.11 | 7.45 |
| wing_near_tip | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| tail | 1.72 | 0.00 | 0.00 | 0.00 | 0.00 | 1.72 | 0.00 | 0.00 | 0.00 | 0.00 |
| tail_mid | 4.01 | 0.00 | 2.00 | 0.00 | 0.00 | 4.01 | 3.44 | 0.00 | 0.00 | 0.00 |
| tail_tip | 5.73 | 0.00 | 0.00 | 0.00 | 0.00 | 5.73 | 0.00 | 0.00 | 0.00 | 0.00 |
| upper_fore_near | 90.00 | 0.07 | 17.24 | 14.02 | 4.51 | 0.00 | 0.15 | 2.51 | 6.59 | 4.76 |
| lower_fore_near | 90.00 | 2.32 | 12.02 | 33.64 | 3.54 | 8.39 | 5.45 | 5.06 | 2.17 | 38.88 |
| claw_fore_near | 90.00 | 2.41 | 21.74 | 22.99 | 2.67 | 8.05 | 5.72 | 6.86 | 8.59 | 28.50 |
| upper_fore_far | 90.00 | 1.08 | 16.64 | 8.23 | 6.43 | 3.10 | 2.71 | 1.31 | 6.14 | 16.64 |
| lower_fore_far | 90.00 | 2.35 | 11.31 | 3.42 | 3.42 | 7.95 | 5.50 | 5.43 | 2.40 | 34.13 |
| claw_fore_far | 90.00 | 1.32 | 20.05 | 6.25 | 3.46 | 4.42 | 3.12 | 4.70 | 8.46 | 13.70 |
| upper_hind_near | 90.00 | 0.79 | 13.03 | 6.13 | 4.49 | 2.28 | 2.00 | 0.86 | 4.03 | 11.36 |
| lower_hind_near | 90.00 | 0.47 | 9.22 | 1.26 | 0.47 | 1.67 | 1.14 | 1.10 | 0.85 | 7.83 |
| claw_hind_near | 90.00 | 0.29 | 8.60 | 4.98 | 3.86 | 0.82 | 0.70 | 1.62 | 5.02 | 7.06 |
| upper_hind_far | 90.00 | 2.00 | 9.38 | 7.02 | 6.53 | 5.74 | 5.02 | 3.84 | 3.30 | 23.43 |
| lower_hind_far | 90.00 | 1.31 | 24.78 | 0.69 | 0.83 | 4.19 | 3.14 | 3.46 | 3.51 | 14.29 |
| claw_hind_far | 90.00 | 0.63 | 23.38 | 7.70 | 5.53 | 2.08 | 1.48 | 2.00 | 7.03 | 16.74 |

## Proof lines

```text
DRR18 TONE pixel_sha256=372b4675457a68038ff8e5723c2239cb5dedbe5aa884b4483aa5a3ec13944421
DRR18 PROCESS pixel_sha256=9c1ccf907dc7c5d1132b0baa2197aa9a835e6019e6d7209312e2fab39e36c3bc MATCH
ART IDENTITY REPLAY: PASS /Users/borgerding/workspace/Labyrinth.worktrees/drr-18/spec/art_identity/adoptions/noctyrax/rear/kit.json
DRR18 BUILD joints=22 parts=29 meshes=12 stride_px=13.873489 body_ratio=1.550000 scale_ratio=0.894444
DRR18 REGISTRATION anchor=(127.898034, 199.022775) height=151.022775 half_width=33.443192
DRR18 PINS UPDATED rear
DRR18 ART front height=161 INFO
DRR18 ART front width=162 INFO
DRR18 ART front height_drawn=299.46000000000004 EXCEPT
DRR18 ART front symmetry=0.5966444740346205 PASS
DRR18 ART front thin_abs=0.010539657127609847 PASS
DRR18 ART front thin_rel=0.04882929757854715 PASS
DRR18 ART front feature_px=5.197192589351563 PASS
DRR18 ART front regions=555 INFO
DRR18 ART front chroma=0.047426625910186634 PASS
DRR18 ART front value=0.16337634737705367 PASS
DRR18 ART front edge_light_share=0.0931899641577061 EXCEPT
DRR18 ART front orphan_share=0.05590020679074111 INFO
DRR18 ART front run_length=3.0813977389516958 INFO
DRR18 ART front lateral_axis=21.25050550713324 PASS
DRR18 ART front art_scale=1.86 INFO
DRR18 ART rear height=198 INFO
DRR18 ART rear width=175 INFO
DRR18 ART rear height_drawn=329.40600000000006 EXCEPT
DRR18 ART rear symmetry=0.5284529828109201 PASS
DRR18 ART rear thin_abs=0.006761039509824651 PASS
DRR18 ART rear thin_rel=0.033805197549123145 PASS
DRR18 ART rear feature_px=5.76822396694725 PASS
DRR18 ART rear regions=569 INFO
DRR18 ART rear chroma=0.054933031737943436 PASS
DRR18 ART rear value=0.17097182320213106 PASS
DRR18 ART rear edge_light_share=0.0338409475465313 PASS
DRR18 ART rear orphan_share=0.12972744559476018 INFO
DRR18 ART rear run_length=2.8349805330937405 INFO
DRR18 ART rear lateral_axis=1.7114800642630854 INFO
DRR18 ART rear art_scale=1.663666666666667 INFO
DRR18 ART rear_consistency chroma_delta=0.005346007781996967 PASS
DRR18 ART rear_consistency value_delta=0.005640613654753629 PASS
ART IDENTITY SHEET: /Users/borgerding/workspace/Labyrinth.worktrees/drr-18/spec/art_identity/adoptions/noctyrax/rear/review.png
ART IDENTITY SHEET: /Users/borgerding/workspace/Labyrinth.worktrees/drr-18/spec/art_identity/adoptions/noctyrax/rear/review.png
DRR18 STAGE rear_parts=29 orphan_share=0.129727 mode=clean grid=0.84 partition=exact_source
DRR18 SHADOW SCOPE PASS unchanged_entries=66
DRR18 SHADOW STAGED REST PASS entries=1
DRR18 FIGHT DRY RUN rest_back PASS frames=1
CUTOUT_WORKFLOW_EDITABLE_CHECK: PASS (820 loaded pose samples; pixel parity requires native rendering)
DRR18 CASE parity_error=0.000000 walk_max_plant_drift=0.000055 fixed_plant_error=0.000043 minimum_supports=2 front_samples=689
DRR18 LIVE HEADLESS task fight_views=4
DRR18 LIVE HEADLESS release fight_views=4
DRR18 OTHERS unchanged=true units=43
DRR18 FRONT LIVE unchanged=true reflections=2
DRR18 REAR HUD reflection=l coverage_w=151.600 art_w=151.600 gap_rear=-176.000 gap_front=-176.000 PASS
DRR18 REAR SHADOW reflection=l cached=true source=res://assets/units/noctyrax_cutout/rear/rest.png PASS
DRR18 REAR HUD reflection=r coverage_w=151.601 art_w=151.601 gap_rear=-176.000 gap_front=-176.000 PASS
DRR18 REAR SHADOW reflection=r cached=true source=res://assets/units/noctyrax_cutout/rear/rest.png PASS
DRR18 REAR SHADOW reflections_distinct=true PASS
DRR18 SIZE drawn_height_ratio=1.100000 soles_inside=4/4 PASS
DRR18 breath rear frames=73 budget=PASS tears=0
DRR18 claw rear frames=67 budget=PASS tears=0
DRR18 coil rear frames=73 budget=PASS tears=0
DRR18 death rear frames=41 budget=PASS tears=0
DRR18 eclipse rear frames=97 budget=PASS tears=0
DRR18 hit rear frames=24 budget=PASS tears=0
DRR18 idle rear frames=145 budget=PASS tears=0
DRR18 rest rear frames=1 budget=PASS tears=0
DRR18 roar rear frames=116 budget=PASS tears=0
DRR18 walk rear frames=52 budget=PASS tears=0
DRR18 walk-limit rear frames=41 budget=PASS tears=0
DRR18 FOOTPRINT rear breath frames=146 outside_px=0 worst=-@0 PASS
DRR18 FOOTPRINT rear claw frames=134 outside_px=0 worst=-@0 PASS
DRR18 FOOTPRINT rear coil frames=146 outside_px=0 worst=-@0 PASS
DRR18 FOOTPRINT rear death frames=82 outside_px=0 worst=-@0 EXEMPT
DRR18 FOOTPRINT rear eclipse frames=194 outside_px=0 worst=-@0 PASS
DRR18 FOOTPRINT rear hit frames=48 outside_px=0 worst=-@0 PASS
DRR18 FOOTPRINT rear idle frames=290 outside_px=0 worst=-@0 PASS
DRR18 FOOTPRINT rear rest frames=2 outside_px=0 worst=-@0 PASS
DRR18 FOOTPRINT rear roar frames=232 outside_px=0 worst=-@0 PASS
DRR18 FOOTPRINT rear walk frames=104 outside_px=0 worst=-@0 EXEMPT
DRR18 HUD rear mirrored_radius=91.601966 top=-157.508718 bottom=58.477225 PASS
DRR18 RIGID max_basis_error=0.000001 PASS
DRR18 FX rear emitters=610 parts=head,neck,socket_wing_far,torso,wing_far,wing_near front emitters=410
DRR18 FX BIRTHS breath=23/0 claw=22/0 coil=23/0 death=0/0 eclipse=31/0 hit=19/0 idle=37/0 rest=0/0 roar=34/0 walk=22/0 PASS
DRR18 FRONT unchanged=true differing_frames=0
DRR18 CPU SHEET tools/drr18/sheets/rear_fight_size.png
DRR18 CPU SHEET tools/drr18/sheets/rear_joins_4x.png
DRR18 PASS clips=9
DRR18 REST DRY RUN PASS views=1
DRR18 SHADOW DRY RUN PASS entries=1
rest rebake needed: assets/units/noctyrax_cutout/front/rest.png: rig part pixels changed since recorded rebake
rest rebake needed: assets/units/noctyrax_cutout/rear/rest.png: rest pixels changed since recorded rebake
DRR18 DENSITY paint=PASS front_certificate=UNCHANGED rear_binding=STAGED
DRR18 DENSITY combined_checker=FAIL (shared part digest spans both facings)
DRR18 ADOPTION DRY RUN PASS (rear rig, shadow extraction and approved content)
DRR18 CONTRACT takes=11 mismatches=0 PASS
DRR18 FIGHT DRY RUN breath PASS frames=89
DRR18 FIGHT DRY RUN claw PASS frames=90
DRR18 FIGHT DRY RUN coil PASS frames=89
DRR18 FIGHT DRY RUN death PASS frames=83
DRR18 FIGHT DRY RUN eclipse PASS frames=82
DRR18 FIGHT DRY RUN hit PASS frames=23
DRR18 FIGHT DRY RUN idle_rear PASS frames=240
DRR18 FIGHT DRY RUN rest_back PASS frames=1
DRR18 FIGHT DRY RUN rest_front PASS frames=1
DRR18 TURN front,rear,front PASS fx={ "front": 76, "rear": 60 }
DRR18 FIGHT DRY RUN turn PASS frames=246
DRR18 LIVE WALK support_samples=11 max_plant_drift=0.000122 travel_per_cycle=20.797056 stride=13.518086
DRR18 FIGHT DRY RUN walk_rear PASS frames=11
```

## Focused checks

| Check | Observed result |
| --- | --- |
| Structural case validation | `"ok": true`, `"errors": []` and 6,829 rear mesh vertices. |
| Editable headless preview | `CUTOUT_WORKFLOW_EDITABLE_CHECK: PASS (820 loaded pose samples; pixel parity requires native rendering)`. |
| Noctyrax and cutout, dragon and enemy scopes | `DRR18 FOCUSED GODOT PASS checks=3367 failures=0`. Covers directional rest, death entry, presentation, dragon boss and pressure, Vyraketh cutout, render gate and enemy surface suites. [Log](../../output/drr18/focused.log) |
| Authored workflow tests | `Ran 16 tests in 2.081s`, `OK`. [Log](../../output/drr18/cutout-workflow-tests.log) |
| Approved asset pins and packaged rig | `Ran 1 test in 48.798s`, `OK`, from the native adoption rehearsal. |
| Art identity tests | `Ran 113 tests in 468.713s`, `OK`. The scoped strict check printed `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)`. [Test](../../output/drr18/art-lint.log) · [Scoped check](../../output/drr18/art-check-noctyrax.log) |
| UI identity lint | `Ran 25 tests in 15.041s`, `OK`. [Log](../../output/drr18/ui-lint.log) |
| Threats at rest | `THREATS AT REST TEST RESULT: PASS (15386 assertions; includes compass suite)`. [Log](../../output/drr18/threats_at_rest_test.log) |
| Intent-chip owner feet | `PT15 OWNER FEET RESULT: PASS (55 assertions; 0 failures)`. [Log](../../output/drr18/pt15_01_owner_feet_check.log) |
| Body FX witness | `DFX-03 WITNESS: FAIL` on branch and release, both at `DFX-02 CHECK FAILED: Legacy cell maps are byte-identical`. Their emitted legacy map files match one another byte-for-byte. The drr-18 rear birth checks pass for each active clip. [Branch](../../output/drr18/dfx.log) · [Release](../../output/drr18/dfx-release.log) |
| Density | All parts derive from their registered sources. The combined checker reports the protected front part digest and the staged rear pixel digest, as shown above. |

The first Python default group selected 23 of 59 modules and printed
`Ran 196 tests in 60.577s`, `FAILED (failures=1)`. The isolated runner
cancellation test had timed out waiting for its child to start. Retesting
that case on its own printed `Ran 1 test in 2.280s`, `OK`.
The one-shard retry printed `Ran 196 tests in 174.489s`,
`FAILED (failures=1)` at the same startup assertion. Both group runs
also reported permission denial when saving the shared Git timing cache.
The guarded runner module reproduced the startup assertion on both task
and release.

```text
DRR18 RUNNER MODULE branch: tests=15 failures=1 errors=0
DRR18 RUNNER MODULE release: tests=15 failures=1 errors=0
```

[Release module result](../../output/drr18/runner-release.json) · [First run](../../output/drr18/python-default.log) · [Isolated retry](../../output/drr18/default-retry.log) · [One-shard run](../../output/drr18/python-default-serial.log)

The headless depth-24 fight also logged `Missing icon texture: light` on
both release and task. The renderer and geometry receipts completed.

## Proof for the design owner

Run the native rest adoption, then the matched campaign. The campaign uses
the depth-24 encounter in room `24,0`, 1920×1080, 100% UI scale and
`LABYRINTH_CEL_LOOK=all`. It captures stills, 3× rest crops, every specified
fight take and paired MovieWriter A/V. It writes the release on the left.
The campaign ends with the case `render` and `verify-render`. The
probe injects events into the viewport.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-18 && tools/drr18/adopt_native.sh "$PWD/output/drr18/director-adoption"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-18 && tools/drr18/native.sh ../release "$PWD/output/drr18/director-native"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-18 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-18 --run-id drr18-owner-encounter --manifest "$PWD/output/drr18/owner-encounter.json" --scenario dragon --dragon-id noctyrax --dragon-case encounter --dragon-depth 24 --launch
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-18 && python3 tools/visual_probe_runner.py tests/noctyrax_cutout_asset_probe.gd --task-id drr-18 --no-headless --display-driver macos --audio-driver Dummy --expect-size 512x512 --expect-size 255x255 --timeout 120 --result-manifest "$PWD/output/drr18/noctyrax-asset-probe.json"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-18 && python3 tools/visual_probe_runner.py tests/noctyrax_cutout_gameplay_probe.gd --task-id drr-18 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 --timeout 180 --result-manifest "$PWD/output/drr18/noctyrax-gameplay-probe.json"
```

The historical Noctyrax asset probe compares production with v01. The
campaign's v04 case render and release comparison provide current renderer
evidence. The historical gameplay and roster probes use
`Input.warp_mouse`. The paired campaign supplies the viewport-only input
proof for this unit. The optional roster and board-density renderer checks use
the same task runner.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-18 && python3 tools/visual_probe_runner.py tests/enemy_cutout_roster_gameplay_probe.gd --task-id drr-18 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 --timeout 180
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-18 && python3 tools/visual_probe_runner.py tests/enemy_cutout_roster_aoe_probe.gd --task-id drr-18 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 --timeout 180
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-18 && python3 tools/visual_probe_runner.py tests/board_density_probe.gd --task-id drr-18 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 --timeout 120
```

## Chosen defaults

- The proof samples at 60 Hz. It uses a 600-frame fight wait, 12-frame
  scene settle, 60-frame hold on each turn view and FX seed 16 from the
  precedent. The selected proof-only positions, isolated queue times and
  one-HP death witness are named in `fight.gd`.
- CPU sheets use a fixed 284×250 proof window and five named
  witness phases. Each join window is 36 source pixels with 4× nearest
  magnification. Geometry uses 0.001 px for rigid/support and HUD projection
  comparisons, 0.01 px for emitter-to-texel comparisons, and one pixel of
  seam quantization tolerance.
- The rear replay defaults to the provided `tone_t1.json` and the saved
  anatomy registration. A replacement may supply either file explicitly.
- The native runner allows 120 seconds for a fight capture and 180 seconds
  for the front comparison. The branch rehearsals use isolated runner homes
  and fresh fixture IDs.

## TODO_DESIGN and open issues

- `TODO_DESIGN_noctyrax_rear_owner_verdict` and
  `TODO_DESIGN_noctyrax_rear_judge` remain in the kit candidate. The
  pre-existing source judge and the pending fight-rig verdict cover different
  evidence. The rear registry entry tracks staged pixel inventory until the
  native rest and board verdict are available.
- The native renderer, editable reel, movie/audio, and native front pixel
  comparison require the design owner's macOS window session.
- The density CLI currently shares a part digest across both facings. Its
  combined `--check --only noctyrax` fails when a new rear changes the
  digest held by the protected front certificate. Native recording calls
  the same `record_rests` operation scoped to the rear. The script checks
  all painted part derivatives, the rear-only native receipt and the original
  front certificate, then reports the combined check separately.
- The height exception records the explicit 2×2 boss cap, 329.406 at board
  art scale versus the general large-creature band of 226–255. The common-scale
  CLI sheet visibly reports the failure at 368.28, and the board-scale sheet
  records the actual per-view scale and exception. Rear consistency passes.

## Files changed

- `experiments/cutouts/noctyrax/v04/` and the production Noctyrax
  `rear/`, `rear.json`, motion sampler and renderer.
- Noctyrax's rear profile/contact and the table-driven rear route in
  `scripts/actor_presentation.gd` and `scripts/combat_board_view.gd`.
- Noctyrax's rear density sources and records, one rear entry in
  `assets/generated/unit_shadow_cache.res`, rear approved asset pins,
  the rear kit and provenance and the staged art registry row.
- `spec/noctyrax_cutout_runtime.md` and all adoption, proof, source
  reference and evidence files under `tools/drr18/`.
