# DRR-22 · Vaeloryx board scale

Implemented uncommitted on `codex/drr-22`, based on `1f55fcfbf9be950315c343c4d7491ea38bf5528e`. High risk. The headless geometry and rehearsal checks passed. The real-renderer inspection and the art gate's existing height ceiling are open.

## Design decisions

1. **Size.** The catalog front scale is **2.55**. The rear draws at **2.311813186813186**, using the original `1.65 / 1.82` ratio. The depth-4 rest measures 163.084 px front and 179.283 px rear. The matched fixture's hero reference rest measures 108.773 px, giving 1.499× and 1.648×. Against the 95 px hero height from the director's reel, the same front height is 1.717×. The largest paired sole shift is 0.000031 px. `art_offset_y` stays **8** because registered art places its painted soles from the source-space anchor.
2. **Derived presentation.** Both facings and reflections are included in the sampled action envelope. The top of the reservation retains the existing projected headroom, including the normal 8-source-pixel margin. Matched depth-4 board placement is exact. Vaeloryx's intent clearance now uses the live rectangle and current reflection for the front as well as the rear. The contour and chip solvers use the existing geometry paths. Both texture shadow extractions match the shipped source cache. The contact capsules, movement previews, strike projection and dissolve already consume board draw rectangles. The headless checks exercise both rake reflections, rear reduced-motion rest, Hollow Gale, Skyhook and death. The 255×255 stills and turn-order portrait are covered by the pixel proof.
3. **Walk.** The scheduler retains the original screen-space cadence. The renderer converts actual tile displacement into the resized source canvas and fits a whole number of cycles at each segment. The live RunScene traces measured a maximum planted drift of 0.000244 px on the base and 0.000252 px on this unit.
4. **Fit.** The dragon boss order places Vaeloryx at depths 4, 8, 12, 16 or 20 in The Hollow Gale. The verified rehearsal for each gate covers all 32 connected legal 2×2 origins. Each gate has 128 envelope checks and 112 legal hero approaches with real intent and chip placement. The worst top edge was y=206. The boss bar and action banner end at y=152 and y=194 respectively. The overlapping horizontal span determined the per-witness limit in the receipt. No screen or header intersections were found.
5. **Density.** The screen scale of each Vaeloryx art pixel increased by 2.55/1.82, or 1.401099×. The per-dragon and hero table below includes the nominal density values and their depth-4 board projection. Grid processing settings and both native rest bindings still describe the existing approved art.

## Numbered requirements

1. **Pins.** Updated Vaeloryx's catalog scale pin, density `r` and recorded rear scale. Recomputed both shadow sources and verified equality to their cached entries. The cache file retained its digest because it stores source silhouettes and the board projects their meshes at the draw scale. Decoded RGBA dimensions and digests match the base for all 412 covered PNGs, including production paint, stills, portraits, density sources, and retained Vaeloryx references.
2. **Parity.** DRR-17's comparator matched 176 exact samples spanning 43 other enemy types and the hero, including draw rectangles, anchors, HUD clearance and shadow geometry. It rejected the live Lightning Wisp rectangle with a +1 px mutation and accepted the original receipt again.
3. **Typed arrays.** The added probes use explicitly typed temporaries for typed arrays. Godot loaded the probes through the task runner. Windows execution remains pending.

## Headless receipts

[Paired geometry, fit, pins and pixel log](../../output/drr22/headless/verification.log) · [Base receipt](../../output/drr22/headless/base.json) · [Task receipt](../../output/drr22/headless/task.json) · [Action sample envelope](../../output/drr22/headless/bounds.json)

```text
DRR22 ACTION SAMPLES facings=2 clips=10 PASS
DRR22 ACTION ENVELOPE {"front": [-101.0, -118.0, 202.0, 150.0], "rear": [-113.0, -128.0, 226.0, 172.0], "neutral_union": [-102.5, -118.0, 205.0, 158.0]}
DRR16 STRIKE tested both reflections and front trail parity
DRR22 PINS shadow_cache/front ade2da5475a2115e52a759742a1feeddeb40b25b4fcd05f82d2fa8ec1bf153d6 -> ade2da5475a2115e52a759742a1feeddeb40b25b4fcd05f82d2fa8ec1bf153d6 PASS
DRR22 PINS shadow_cache/rear c47c3d75c663280af414aaaf415e2fcaf3d2f357f21b8ef8ff19b6f8cda3f4a2 -> c47c3d75c663280af414aaaf415e2fcaf3d2f357f21b8ef8ff19b6f8cda3f4a2 PASS
DRR16 FOCUSED GODOT PASS checks=3535 failures=0
DRR22 SIZE facing=front reflection=l scale=2.550000 drawn_h=163.084 hero_h=108.773 ratio_to_hero=1.499306 soles_shift=0.000031 PASS
DRR22 LIVE SURFACES facing=front reflection=l coverage_w=228.574 clearance_y=354.755 intent_y=368.755 shadow=res://assets/units/vaeloryx_cutout/front/rest.png PASS
DRR22 WALK facing=front reflection=l tiles=1 max_planted_drift_old=0.000183 new=0.000193 PASS
DRR22 WALK facing=front reflection=l tiles=2 max_planted_drift_old=0.000183 new=0.000193 PASS
DRR22 SIZE facing=front reflection=r scale=2.550000 drawn_h=163.084 hero_h=108.773 ratio_to_hero=1.499306 soles_shift=0.000031 PASS
DRR22 LIVE SURFACES facing=front reflection=r coverage_w=228.574 clearance_y=354.755 intent_y=368.755 shadow=res://assets/units/vaeloryx_cutout/front/rest.png PASS
DRR22 WALK facing=front reflection=r tiles=1 max_planted_drift_old=0.000173 new=0.000252 PASS
DRR22 WALK facing=front reflection=r tiles=2 max_planted_drift_old=0.000244 new=0.000252 PASS
DRR22 SIZE facing=rear reflection=l scale=2.311813 drawn_h=179.283 hero_h=108.773 ratio_to_hero=1.648237 soles_shift=0.000000 PASS
DRR22 LIVE SURFACES facing=rear reflection=l coverage_w=234.000 clearance_y=357.097 intent_y=371.097 shadow=res://assets/units/vaeloryx_cutout/rear/rest.png PASS
DRR22 WALK facing=rear reflection=l tiles=1 max_planted_drift_old=0.000136 new=0.000244 PASS
DRR22 WALK facing=rear reflection=l tiles=2 max_planted_drift_old=0.000136 new=0.000244 PASS
DRR22 SIZE facing=rear reflection=r scale=2.311813 drawn_h=179.283 hero_h=108.773 ratio_to_hero=1.648237 soles_shift=0.000000 PASS
DRR22 LIVE SURFACES facing=rear reflection=r coverage_w=234.000 clearance_y=357.097 intent_y=371.097 shadow=res://assets/units/vaeloryx_cutout/rear/rest.png PASS
DRR22 WALK facing=rear reflection=r tiles=1 max_planted_drift_old=0.000136 new=0.000183 PASS
DRR22 WALK facing=rear reflection=r tiles=2 max_planted_drift_old=0.000136 new=0.000220 PASS
DRR22 REAR RATIO drawn_rear/drawn_front=1.099333 PASS
DRR17 REAR SHADOW reflection=l source=res://assets/units/vaeloryx_cutout/rear/rest.png PASS
DRR17 REAR SHADOW reflection=r source=res://assets/units/vaeloryx_cutout/rear/rest.png PASS
DRR17 OTHERS unchanged=true enemies=44/44 samples=176/176 PASS
DRR17 OTHERS unchanged=false enemies=44/44 samples=176/176 FAIL
DRR17 OTHERS differences=lightning_wisp/rear_r
DRR17 OTHERS unchanged=true enemies=44/44 samples=176/176 PASS
DRR22 PARITY others=MATCH
DRR22 PARITY MUTATION delta=1.000000px rejected=true restored=true PASS
DRR22 PARITY shared_profiles=36 shared_contacts=6 shared_cache=67 PASS
DRR22 FIT encounter=vaeloryx_depth_4 worst_top=206.000 limit=152.000 PASS
DRR22 FIT COVERAGE encounter=vaeloryx_depth_4 tile=(4, 1) origins=32 body=128 hud=112/112 chips=112/112 header_bottom=194.000
DRR22 FIT encounter=vaeloryx_depth_8 worst_top=206.000 limit=152.000 PASS
DRR22 FIT COVERAGE encounter=vaeloryx_depth_8 tile=(3, 5) origins=32 body=128 hud=112/112 chips=112/112 header_bottom=194.000
DRR22 FIT encounter=vaeloryx_depth_12 worst_top=206.000 limit=152.000 PASS
DRR22 FIT COVERAGE encounter=vaeloryx_depth_12 tile=(4, 1) origins=32 body=128 hud=112/112 chips=112/112 header_bottom=194.000
DRR22 FIT encounter=vaeloryx_depth_16 worst_top=206.000 limit=152.000 PASS
DRR22 FIT COVERAGE encounter=vaeloryx_depth_16 tile=(3, 5) origins=32 body=128 hud=112/112 chips=112/112 header_bottom=194.000
DRR22 FIT encounter=vaeloryx_depth_20 worst_top=206.000 limit=152.000 PASS
DRR22 FIT COVERAGE encounter=vaeloryx_depth_20 tile=(4, 1) origins=32 body=128 hud=112/112 chips=112/112 header_bottom=194.000
DRR22 BOUNDS facing=front rect=(-92.567668,-108.148365,185.135336,137.476735) -> (-129.696443,-151.526538,259.392886,192.618480)
DRR22 BOUNDS facing=rear rect=(-93.892086,-106.355637,187.784172,142.915388) -> (-131.552045,-149.014706,263.104090,200.238511)
DRR22 BOUNDS ACTION_BOUNDS source_rect=(-128.500000,-217.000000,257.000000,260.000000) -> (-102.500000,-152.588235,205.000000,192.588235)
DRR22 PINS data/enemies.json:vaeloryx.art_scale 1.82 -> 2.55
DRR22 PINS data/enemies.json:vaeloryx.art_offset_y 8 -> 8
DRR22 PINS tests/approved_asset_pins.json:vaeloryx.art_scale 1.82 -> 2.55
DRR22 PINS board_pixel_density:vaeloryx.r 1.82 -> 2.55
DRR22 PINS board_pixel_density:vaeloryx.facings.rear.art_scale 1.65 -> 2.311813186813186
DRR22 PINS shadow_cache.res:sha256 df8c4077b109155713561c92e88cdc0f4fc29f027dd1244f894ed905ff96f28c -> df8c4077b109155713561c92e88cdc0f4fc29f027dd1244f894ed905ff96f28c
Dragon or hero | px per art px at registered scale | px per art px in depth-4 fight
tharokh | 2.350 | 1.183408
vyraketh | 1.760 | 0.886297
vaeloryx | 2.550 | 1.284123
iskaldra | 1.780 | 0.896368
noctyrax | 1.860 | 0.936655
zekarion | 1.920 | 0.966869
player | 1.000 | 0.503578
DRR22 PIXELS unchanged=412/412
PT15 OWNER FEET RESULT: PASS (55 assertions; 0 failures)
INTENT CHIP SWEEP: 150 fixtures; maximum distance 23.767 px
THREATS AT REST TEST RESULT: PASS (15386 assertions; includes compass suite)
DRR16 FIGHT DRY RUN gale PASS frames=89
DRR16 FIGHT DRY RUN pull PASS frames=88
DRR16 FIGHT DRY RUN death PASS frames=87
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=front_l images=10 PASS
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=front_l images=10 PASS
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=front_r images=10 PASS
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=front_r images=10 PASS
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=rear_l images=10 PASS
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=rear_l images=10 PASS
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=rear_r images=10 PASS
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=rear_r images=10 PASS
DRR22 CAPTURE DRY RUN dragon=noctyrax view=front_l images=1 PASS
DRR22 CAPTURE DRY RUN dragon=zekarion view=front_l images=1 PASS
DRR22 CAPTURE CONTRACT DRY RUN paired=4 branch_frames=40 release_frames=2 PASS
DRR22 CAPTURE NONEMPTY exit=1 PASS
DRR22 CAPTURE MISSING IMAGE rejected=true PASS
DRR22 CAPTURE WRONG SIZE rejected=true PASS
```

The `DRR17 OTHERS … FAIL` line is the one-pixel negative control. The Gale, Skyhook and death dry runs also emitted the harness's `WARNING: ObjectDB instances leaked at exit (run with --verbose for details).` The action, fit and capture probes produced headless receipts without images.

| Check | Observed result |
| --- | --- |
| Density, base and task | `CHECK-OK` on both. [Base](../../output/drr22/headless/density-base.log) · [Task](../../output/drr22/headless/density.log) |
| Intent contour and chip sweep | `INTENT CHIP SWEEP: 150 fixtures; maximum distance 23.767 px`, `THREATS AT REST TEST RESULT: PASS (15386 assertions; includes compass suite)`. [Log](../../output/drr22/headless/intent-final.log) |
| Approved asset manifest and production pack | `Ran 1 test in 11.385s`, `OK`. [Log](../../output/drr22/headless/manifest.log) |
| Art identity | `Ran 113 tests in 80.122s`, `FAILED (failures=1)`. The strict registry check reports `FAIL assets/units/vaeloryx_cutout/front/rest.png: height_drawn=323.84999999999997 outside [226, 255]`. [Log](../../output/drr22/headless/art.log) |
| UI identity lint | `Ran 25 tests in 6.996s`, `OK`. [Log](../../output/drr22/headless/ui-final.log) |
| Rules text lint | `Ran 3 tests in 0.066s`, `OK`, `PASS: Rules text lint (16 existing hits)`. [Log](../../output/drr22/headless/rules.log) |
| Python isolation audit | `ISOLATION AUDIT: 59 modules`. [Audit](../../output/drr22/headless/python-audit/isolation-audit.md) |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 101.660s`, `OK`. [Log](../../output/drr22/headless/python-default.log) |

The default group exited 0. Its optional timing-cache write was denied under the shared read-only Git directory.

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-22 && sh tools/drr22/native.sh "$PWD/output/drr22/native" --base-checkout ../drr-17 --release-checkout ../release
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-22 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-22 --run-id drr22-owner-encounter --manifest "$PWD/output/drr22/owner-encounter.json" --scenario dragon --dragon-id vaeloryx --dragon-case encounter --dragon-depth 4 --launch
```

The launcher prepares the same verified Vaeloryx fight for base and task, and prepares Noctyrax and Zekarion in the release checkout. It refreshes the ignored compiled cel-look cache if stale. It uses the real renderer and saves the SubViewport at 1920×1080 and 100% with normal motion. Native rest rebake and `--record-rests` are unnecessary for this scale change.

Under `output/drr22/native/`, each `base-<view>/` and `task-<view>/` contains `rest.png`, `razor_dive.png` and `walk_01.png` through `walk_08.png`. The root contains `<view>_base_left_task_right.png` and `<view>_walk_base_left_task_right.png` for all four views, and `release_noctyrax_left_zekarion_right.png`. The launcher writes SHA-256 lines for the PNG and decoded RGBA of every capture. Native capture paths are pending. The sandbox dry run verified all 80 paired dimensions and both release witnesses without producing any screenshots. [Dry-run log](../../output/drr22/headless/native-dry.log)

## Files changed

- `data/enemies.json` sets Vaeloryx's scale.
- `scripts/actor_presentation.gd` sets the Vaeloryx action reservation from the sampled envelopes and existing headroom.
- `scripts/combat_board_view.gd` projects Vaeloryx's HUD clearance in the facing and reflection the rig submits.
- `scripts/vaeloryx_cutout/renderer.gd` keeps the same tile cadence by converting the scheduler distance into the resized source space.
- `spec/assets/board_pixel_density/registry.json` and `tests/approved_asset_pins.json` record the new scale.
- `spec/vaeloryx_cutout_runtime.md` records the runtime contract.
- `tools/drr22/bounds.py`, `pose_samples.gd`, `placement.gd`, `fit.gd`, `focused.gd` and `verify.py` sample the rig and compare the live geometry, fit, pins and pixel receipts.
- `tools/drr22/native.sh`, `native.gd` and `witnesses.py` produce and check the renderer evidence. The five `.gd.uid` files identify the new Godot scripts. `tools/drr22/result.md` records this handoff.

## Chosen defaults

- Headless poses sample at the authored count or 60 Hz, whichever is denser, with the authored gait stride and maximum fitted strides on the two unreflected board slopes. The bounds round outward to include half-texel edges. The existing 8-source-pixel framing margin remains in production.
- The walk probe follows the four board axes from the encounter start and keeps the hero clear of the swept footprint. The fit probe uses the closest legal hero tile for each approach and enables the existing full-plan display. Allies and the hero can move out of the reachable-origin search.
- Native rest uses the production bind pose at normal motion settings. The eight walk witnesses use equal fractions of a legal one-tile approach, with the hero adjacent to the destination. The proof supplies the held sweep's presentation heading for each of the four Razor Dive witnesses. It uses real resolver steps and the authored contact threshold.
- Witnesses retain the existing 60 Hz proof clock, deterministic body-effect seed, DRR-17 luma region and 120-second visual-runner timeout. The default Python group uses one shard to reduce subprocess contention.

## Open issues and design placeholders

- `TODO_DESIGN_ART_GATE_VAELORYX_HEIGHT`. The requested scale puts the front at 323.85 px in the art gate's normalized units, above the existing 255 px ceiling. This needs a design-owner decision on the out-of-scope gate or registry.
- Native rendering and the director's visual inspection remain pending. No `TODO_DESIGN_FIT` was triggered and no runtime design placeholders were added.

## Round 1 · Rear left hind paw

The changes are uncommitted over director data `36f4eaf01`. The paint and layout comparison uses round 0 at `7f55e1d3f`. The `codex/drr-24` ref contained its protected inputs and no committed recut tooling when checked. This round reuses the existing Vaeloryx adoption and rear rig tools.

1. **Height exception.** The certified front candidate and registry entry carry the requested exact measured exception for 323.84999999999997, approved by `vaeloryx-head-rig`. The rear candidate and inventory include the rear's 356.019231 runtime measurement and the 392.7 value used when the gate applies catalog scale to rig rests. The rear keeps its legacy inventory status until native inspection. The front PNGs, kit, review sheet and portrait retain their original bytes. The band and gate code are unchanged.
2. **Rear left hind paw.**
   - **Raw composite.** The gate applies a second `composite_region` to the existing head result in its preserved processing frame. The mask and edit match the director's file digests. The edit and expected output match their decoded digests. The composite has zero changes outside the raw mask, and the processed plate has zero differing pixels from the director's expected plate. The [rear provenance receipt](../../spec/art_identity/adoptions/vaeloryx/rear/source.md) records the ankle-anchored shear and green cleanup.
   - **Re-cut.** The transformed mask supplies the new visible left hind shin and paw, with two overlap pieces rebuilt on the shared skin field. Protected visible parts retain priority where the plate overlaps them, including the tail. The other 25 parts are byte-identical in production, the editable case and the density sources. The [per-part digest table](round1/part_digests.md) lists both decoded SHA-256 values for every rear part.
   - **Joint and contacts.** The ankle moved from `[68,201]` to `[64,202]`, at the new painted shin-to-paw crease. The other 22 joints and the authored clip table and action clocks are unchanged. Recomputing the painted-sole centroid gives `[136.238294,206.409699]`. The live footprint anchor stayed on the same screen point in both reflections. The CPU proof sampled 637 frames across the rest and nine rear clips. It checked the direction of three opaque toe landmarks, continuous hip and ankle joins, absence of mesh folds or doubled paint outside the ankle cap, and zero claw–tail overlap at rest. No clip required a rotation clamp.
   - **Rest and capture.** The 255×255 rear staging rest and shadow entry reproduce from the CPU composition. The native launcher runs the rear-only rest capture and `--record-rests --only vaeloryx` before the 1920×1080 fight captures. Both native rear walk strips have eight ankle-tracked crop positions. A CPU audit of the dry-run poses found at least one unobscured toe landmark in every strip frame. The full rear painting can naturally obscure some toe tips during travel.

[Rear adoption sheet](../../spec/art_identity/adoptions/vaeloryx/rear/review.png) · [Fight-size CPU contact sheet](round1/rear_fight_contact.png) · [4× walk crop](round1/crops/walk.png) · [4× rest crop](round1/crops/rest.png)

### Round 1 evidence

```text
DRR22 FOOT registration ankle=[64, 202] sole=(65.930769, 210.376923) floor=(136.238294, 206.409699) capsule_radius=32.084547
DRR22 FOOT DENSITY paint=29 verified native_rest_receipt=pending
DRR22 FOOT composite=a232c84b9391c94deb95a9c0e359a1b435565940fc01237c21ee79a9088caa38 processed_match=true parts_changed=claw_hind_far,hind_far,socket_claw_hind_far,socket_hind_far parts_unchanged=25/25
DRR22 FOOT PROTECTED front_pngs=28 other_joints=22 clips=unchanged PASS
DRR22 FOOT REVIEW sheet=spec/art_identity/adoptions/vaeloryx/rear/review.png rear_height=356.019231 catalog_gate_height=392.700000 native_rest_bound=false
DRR22 FOOT PINS updated=Vaeloryx_rear
ART IDENTITY REPLAY: PASS spec/art_identity/adoptions/vaeloryx/rear/kit.json
ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)
DRR10 TAMPER removed_candidate_record FAIL_AS_EXPECTED
DRR10 TAMPER missing_candidate_file FAIL_AS_EXPECTED
DRR10 TAMPER stale_portrait FAIL_AS_EXPECTED
DRR10 TAMPER wrong_crop FAIL_AS_EXPECTED
DRR10 TAMPER missing_verdict_id FAIL_AS_EXPECTED
DRR22 ARTGATE exceptions=front.height_drawn:323.85,rear.height_drawn:356.019231,rear.catalog_height_drawn:392.70 test=PASS
DRR16 SHADOW SCOPE PASS unchanged_entries=67
DRR16 SHADOW STAGED REST PASS entries=1
DRR16 STRIKE tested both reflections and front trail parity
DRR22 PINS shadow_cache/front ade2da5475a2115e52a759742a1feeddeb40b25b4fcd05f82d2fa8ec1bf153d6 -> ade2da5475a2115e52a759742a1feeddeb40b25b4fcd05f82d2fa8ec1bf153d6 PASS
DRR22 PINS shadow_cache/rear fdd5e2b42437631ed8d0a9fcafa788dfb71c538c33f15cf1a2543e77ee7ae4fb -> fdd5e2b42437631ed8d0a9fcafa788dfb71c538c33f15cf1a2543e77ee7ae4fb PASS
DRR16 FOCUSED GODOT PASS checks=3535 failures=0
DRR16 REST DRY RUN PASS views=1
DRR22 ACTION SAMPLES facings=2 clips=10 PASS
DRR22 ACTION ENVELOPE {"front": [-101.0, -118.0, 202.0, 150.0], "rear": [-113.0, -128.0, 226.0, 172.0], "neutral_union": [-102.5, -118.0, 205.0, 158.0]}
DRR22 FOOT composite=a232c84b9391c94deb95a9c0e359a1b435565940fc01237c21ee79a9088caa38 processed_match=true parts_changed=claw_hind_far,hind_far,socket_claw_hind_far,socket_hind_far parts_unchanged=25/25
DRR22 FOOT PROTECTED front_pngs=28 other_joints=22 clips=unchanged PASS
DRR22 FOOT PLACEMENT other_actors=176/176 action_envelope=MATCH
DRR22 FOOT PLACEMENT view=rear_l sole_shift=0.000000px rear_front_ratio=1.099334 max_drift=0.000246px PASS
DRR22 FOOT PLACEMENT view=rear_r sole_shift=0.000000px rear_front_ratio=1.099334 max_drift=0.000153px PASS
DRR22 FOOT clip=rest frames=1 toes_right=1/1 seams=0 claw_tail_overlap_rest=0 PASS
DRR22 FOOT ROTATION clip=rest peak_rad=0.000000 frame=1 crop=/Users/borgerding/workspace/Labyrinth.worktrees/drr-22/tools/drr22/round1/crops/rest.png
DRR22 FOOT clip=idle frames=121 toes_right=121/121 seams=0 claw_tail_overlap_rest=0 PASS
DRR22 FOOT ROTATION clip=idle peak_rad=0.000503 frame=61 crop=/Users/borgerding/workspace/Labyrinth.worktrees/drr-22/tools/drr22/round1/crops/idle.png
DRR22 FOOT clip=walk frames=129 toes_right=129/129 seams=0 claw_tail_overlap_rest=0 PASS
DRR22 FOOT ROTATION clip=walk peak_rad=0.025018 frame=53 crop=/Users/borgerding/workspace/Labyrinth.worktrees/drr-22/tools/drr22/round1/crops/walk.png
DRR22 FOOT clip=dive frames=50 toes_right=50/50 seams=0 claw_tail_overlap_rest=0 PASS
DRR22 FOOT ROTATION clip=dive peak_rad=0.005502 frame=27 crop=/Users/borgerding/workspace/Labyrinth.worktrees/drr-22/tools/drr22/round1/crops/dive.png
DRR22 FOOT clip=gale frames=62 toes_right=62/62 seams=0 claw_tail_overlap_rest=0 PASS
DRR22 FOOT ROTATION clip=gale peak_rad=0.001805 frame=25 crop=/Users/borgerding/workspace/Labyrinth.worktrees/drr-22/tools/drr22/round1/crops/gale.png
DRR22 FOOT clip=pull frames=62 toes_right=62/62 seams=0 claw_tail_overlap_rest=0 PASS
DRR22 FOOT ROTATION clip=pull peak_rad=0.002096 frame=32 crop=/Users/borgerding/workspace/Labyrinth.worktrees/drr-22/tools/drr22/round1/crops/pull.png
DRR22 FOOT clip=guard frames=31 toes_right=31/31 seams=0 claw_tail_overlap_rest=0 PASS
DRR22 FOOT ROTATION clip=guard peak_rad=0.000000 frame=1 crop=/Users/borgerding/workspace/Labyrinth.worktrees/drr-22/tools/drr22/round1/crops/guard.png
DRR22 FOOT clip=roar frames=116 toes_right=116/116 seams=0 claw_tail_overlap_rest=0 PASS
DRR22 FOOT ROTATION clip=roar peak_rad=0.001874 frame=33 crop=/Users/borgerding/workspace/Labyrinth.worktrees/drr-22/tools/drr22/round1/crops/roar.png
DRR22 FOOT clip=hit frames=24 toes_right=24/24 seams=0 claw_tail_overlap_rest=0 PASS
DRR22 FOOT ROTATION clip=hit peak_rad=0.002314 frame=5 crop=/Users/borgerding/workspace/Labyrinth.worktrees/drr-22/tools/drr22/round1/crops/hit.png
DRR22 FOOT clip=death frames=41 toes_right=41/41 seams=0 claw_tail_overlap_rest=0 PASS
DRR22 FOOT ROTATION clip=death peak_rad=0.000000 frame=1 crop=/Users/borgerding/workspace/Labyrinth.worktrees/drr-22/tools/drr22/round1/crops/death.png
DRR22 FOOT SHEET path=/Users/borgerding/workspace/Labyrinth.worktrees/drr-22/tools/drr22/round1/rear_fight_contact.png screen_px_per_art_px=1.164177
DRR22 FOOT STRIP view=rear_l frames=8 visible_toe_markers=2,1,1,3,2,1,1,3 PASS
DRR22 FOOT STRIP view=rear_r frames=8 visible_toe_markers=2,1,1,3,2,1,1,3 PASS
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=front_l images=10 PASS
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=front_l images=10 PASS
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=front_r images=10 PASS
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=front_r images=10 PASS
DRR22 FOOT WALK WITNESS view=rear_l frames=8
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=rear_l images=10 PASS
DRR22 FOOT WALK WITNESS view=rear_l frames=8
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=rear_l images=10 PASS
DRR22 FOOT WALK WITNESS view=rear_r frames=8
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=rear_r images=10 PASS
DRR22 FOOT WALK WITNESS view=rear_r frames=8
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=rear_r images=10 PASS
DRR22 CAPTURE DRY RUN dragon=noctyrax view=front_l images=1 PASS
DRR22 CAPTURE DRY RUN dragon=zekarion view=front_l images=1 PASS
DRR22 FOOT NATIVE WALK DRY RUN view=rear_l frames=8 PASS
DRR22 FOOT NATIVE WALK DRY RUN view=rear_r frames=8 PASS
DRR22 CAPTURE CONTRACT DRY RUN paired=4 branch_frames=40 release_frames=2 PASS
DRR22 SIDECARS intended_inventory=PASS
```

| Check | Observed result |
| --- | --- |
| Art identity | `Ran 113 tests in 90.156s`, `OK`. [Log](../../output/drr22/round1/art.log) |
| Approved content manifest | `Ran 1 test in 15.897s`, `OK`. [Log](../../output/drr22/round1/manifest.log) |
| Focused Godot | `DRR16 FOCUSED GODOT PASS checks=3535 failures=0`. [Log](../../output/drr22/round1/focused.log) |
| Density | Exit 1. `rest rebake needed: assets/units/vaeloryx_cutout/front/rest.png: rig part pixels changed since recorded rebake` and `rest rebake needed: assets/units/vaeloryx_cutout/rear/rest.png: rest pixels changed since recorded rebake`. All 29 rear paint derivations matched. Both rest receipts bind the whole rig. The launcher refreshes the front receipt's shared part digest while retaining its existing raster. [Log](../../output/drr22/round1/density.log) |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 67.646s`, `FAILED (failures=1)`. The tracked-only sidecar check flagged the director's expected PNG at HEAD. The reference folder now has an uncommitted `.gdignore` and the test's checker accepted the intended inventory including that marker. [Default log](../../output/drr22/round1/python-default.log) · [Intended inventory check](../../output/drr22/round1/sidecars-intended.log) |
| Matched native launcher | `DRR22 CAPTURE CONTRACT DRY RUN paired=4 branch_frames=40 release_frames=2 PASS`. The native rear rebake rig also loaded in its separate dry run. [Fight launcher log](../../output/drr22/round1/native-dry.log) · [Rear rebake dry run](../../output/drr22/round1/rest-dry.log) |

### Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-22 && sh tools/drr22/native.sh "$PWD/output/drr22/round1/native" --base-checkout ../drr-17 --release-checkout ../release
```

The first stage of this command uses `tools/drr22/adopt_native.sh` to capture the true 255×255 rear, verify registered alpha, install it, run `--record-rests --only vaeloryx`, refresh the rear shadow and adoption bindings, and check density. The fight stage then writes the four matched captures and sheets documented in round 0. The additional 4× native crop strips are `output/drr22/round1/native/task_rear_l_left_hind_walk.png` and `output/drr22/round1/native/task_rear_r_left_hind_walk.png`.

To run the rebake stage on its own, use a fresh destination.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-22 && sh tools/drr22/adopt_native.sh "$PWD/output/drr22/round1/native-rebake"
```

### Round 1 changed files

- `assets/units/vaeloryx_cutout/rear.json` and `rear/{claw_hind_far,hind_far,socket_claw_hind_far,socket_hind_far,rest}.png` carry the registered rear.
- `experiments/cutouts/vaeloryx/v04/` mirrors those four parts and the rest in `assets/rear/`, updates `layouts/rear.json` and `cutout.json`, and adds `source/rear_drr22_foot.json`, `source/rear_drr22_registered.png` and its import sidecar.
- `scripts/actor_presentation.gd` updates Vaeloryx's rear registration and ground capsule. `assets/generated/unit_shadow_cache.res` updates its staged rear entry. `tests/approved_asset_pins.json` binds the changed rear.
- `spec/art_identity/adoptions/vaeloryx/front/candidate_entries.json` records the height exception. The rear adoption updates `candidate_entries.json`, `kit.json`, `processed.json`, `processed.png`, `review.json`, `review.png`, `source.md` and `source_partition_mask.png`. `spec/art_identity/registry.json` updates both Vaeloryx view entries.
- `spec/assets/board_pixel_density/{registry,outputs}.json` bind the updated rear partition. The Vaeloryx density sources mirror the four changed PNGs and the new registered rest. `spec/vaeloryx_cutout_runtime.md` records the new joint, proof and rebake order.
- `tools/drr22/round1/` adds source replay, registration, recut, adoption and CPU proof tools, the digest table, the fight-size contact sheet and ten 4× crops. `tools/drr22/{adopt_native.sh,native.sh,native.gd,witnesses.py}` add the native rebake and walk crops. `tools/drr22/director/.gdignore` marks the protected expected PNG as a tool reference. `tools/drr22/result.md` appends this round.

### Round 1 chosen defaults and open issues

- The CPU proof reuses the 60 Hz pose sampler and the measured 1.164177 screen px per art px in the depth-4 fight. The labeled cells are 360×320 and the 4× crops select each clip's maximum knee rotation. Native foot crops use a 30 screen px radius and 4× nearest-neighbour enlargement. These values affect proof output only.
- `TODO_DESIGN_ART_GATE_VAELORYX_HEIGHT` is resolved. The existing rear owner and judge placeholders remain pending native inspection. No new runtime design placeholders or pose clamps were needed.
- Native rendering, density rest recording, and screenshot digests are pending. The default group's tracked sidecar check will recognize the marker once the owner includes it in the commit.

## Round 2 · Release integration

Prepared the merged files for Vaeloryx `2b91c032e` and release `4936e0cae` using their common ancestor `b92fa3f94`. The branch remains at `2b91c032e`. The sandbox denied Git's `ORIG_HEAD.lock` before it could write the merge metadata. The ordinary file updates and all conflict resolutions are present in this worktree. No merge commit was created.

| Conflict | Resolution |
| --- | --- |
| `scripts/actor_presentation.gd:93` | Retained both dragon profiles and contact shapes. The shared facing helper reads `rear_scale_factor` or `rear_scale_ratio` once. The `facing_scale_ratio` wrapper keeps Vaeloryx's gait and proof callers compatible. |
| `scripts/combat_board_view.gd:12240` | Retained Zekarion's rear contour and clearance and Vaeloryx's facing-aware clearance. Both use their own registered rear rest paths. |
| `scripts/combat_board_view.gd:16818` | Applied the chosen profile scale once on the live body. Tharokh retains its renderer-supplied scale. Zekarion's separate explicit rear-rest texture path retains release behavior. |
| `assets/generated/unit_shadow_cache.res` | Started with release's cache and applied Vaeloryx-only rows and source hashes from the project generator. Read-back compared all other entries and their hashes with release. |

The text merge combined the four shared art identity, density and pin records without conflict markers. The record verifier checked those four merges against both parents and checked the shared scripts for duplicate top-level declarations. The duplicate `DRAGONS_WITH_PRODUCTION_REAR_REST` from the later combined review did not occur in these two tips. The density report now lists Vaeloryx at **2.550000 front** and **2.311813 rear** and uses the current processing records in those two rows.

### Proof

The parity probe mounts the production board at 1920×1080 with the same legal origins, reduced-motion rests and expanded intents for each side. It measures the draw scale, body and padded draw rectangles, board and source anchors, HUD and intent clearance, silhouette shadow and contact mesh. Vaeloryx is compared to `2b91c032e` and the other five dragons to `4936e0cae`. All changed ordinary files matched their owning parent, including the incoming Zekarion art.

```text
DRR22 PARITY RECEIPT actors=6 samples=24
DRR22 PARITY RECEIPT actors=6 samples=24
DRR22 PARITY RECEIPT actors=6 samples=24
UNIT SHADOW CACHE GENERATED: /Users/borgerding/workspace/Labyrinth.worktrees/drr-22/output/drr22/round2/generated-shadow.res entries=69 sources=69
DRR22 SHADOW entries=69 vaeloryx=REBUILT others_identical=67/67 PASS
DRR22 MERGE exact_parent_files=711 records=4 duplicate_declarations=0 PASS
DRR22 PARITY dragon=vaeloryx view=front reflection=l MATCH
DRR22 PARITY dragon=vaeloryx view=front reflection=r MATCH
DRR22 PARITY dragon=vaeloryx view=rear reflection=l MATCH
DRR22 PARITY dragon=vaeloryx view=rear reflection=r MATCH
DRR22 PARITY dragon=zekarion view=front reflection=l MATCH
DRR22 PARITY dragon=zekarion view=front reflection=r MATCH
DRR22 PARITY dragon=zekarion view=rear reflection=l MATCH
DRR22 PARITY dragon=zekarion view=rear reflection=r MATCH
DRR22 PARITY dragon=tharokh view=front reflection=l MATCH
DRR22 PARITY dragon=tharokh view=front reflection=r MATCH
DRR22 PARITY dragon=tharokh view=rear reflection=l MATCH
DRR22 PARITY dragon=tharokh view=rear reflection=r MATCH
DRR22 PARITY dragon=vyraketh view=front reflection=l MATCH
DRR22 PARITY dragon=vyraketh view=front reflection=r MATCH
DRR22 PARITY dragon=vyraketh view=rear reflection=l MATCH
DRR22 PARITY dragon=vyraketh view=rear reflection=r MATCH
DRR22 PARITY dragon=iskaldra view=front reflection=l MATCH
DRR22 PARITY dragon=iskaldra view=front reflection=r MATCH
DRR22 PARITY dragon=iskaldra view=rear reflection=l MATCH
DRR22 PARITY dragon=iskaldra view=rear reflection=r MATCH
DRR22 PARITY dragon=noctyrax view=front reflection=l MATCH
DRR22 PARITY dragon=noctyrax view=front reflection=r MATCH
DRR22 PARITY dragon=noctyrax view=rear reflection=l MATCH
DRR22 PARITY dragon=noctyrax view=rear reflection=r MATCH
DRR22 PINS shadow_cache/front ade2da5475a2115e52a759742a1feeddeb40b25b4fcd05f82d2fa8ec1bf153d6 -> ade2da5475a2115e52a759742a1feeddeb40b25b4fcd05f82d2fa8ec1bf153d6 PASS
DRR22 PINS shadow_cache/rear fdd5e2b42437631ed8d0a9fcafa788dfb71c538c33f15cf1a2543e77ee7ae4fb -> fdd5e2b42437631ed8d0a9fcafa788dfb71c538c33f15cf1a2543e77ee7ae4fb PASS
DRR16 FOCUSED GODOT PASS checks=4505 failures=0
DRR22 MERGE RECORDING PREFLIGHT PASS
DRR22 RELEASE BOARD LAYOUT failures=0
```

The script parser command exited 0 using `--check-only`. The runner bootstrapped imports for the incoming assets before the parse. The focused Godot harness exited 0 with 4,505 passing checks. Its teardown reported 37 leaked CanvasItem RIDs and three retained resources. The same teardown diagnostics reproduced in release's isolated board-layout suite. [Parse log](../../output/drr22/round2/parse.log) · [Focused log](../../output/drr22/round2/focused.log) · [Release layout log](../../output/drr22/round2/release-layout.log)

- Full density reported `CHECK-OK`. [Log](../../output/drr22/round2/density.log)
- Art identity reported `Ran 113 tests in 87.495s` and `OK`. [Log](../../output/drr22/round2/art.log)
- The Python default group reported `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 67.777s` and `OK`. Its optional timing-cache write was denied under the shared Git directory. [Log](../../output/drr22/round2/python-default.log)
- Approved content reported `Ran 1 test in 14.123s` and `OK`. [Log](../../output/drr22/round2/manifest.log)
- The rear scale and HUD conflict resolutions retain the existing typed array declarations. The new proof scripts append values to typed temporaries where needed. Windows execution remains pending.

### Exact commands

Run from the drr-22 worktree. The first command was attempted and returned 128 with `fatal: update_ref failed for ref 'ORIG_HEAD'` and `ORIG_HEAD.lock': Operation not permitted`. In the sandbox, the nonoverlapping release patch was applied with `git apply`. Each overlapping text file was combined with `git merge-file -p --diff3 -L drr-22 -L ancestor -L release` using the three committed inputs. The binary was rebuilt by the two shadow commands below.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-22
git -c core.fsmonitor=false merge --no-commit --no-ff codex/release

export LABYRINTH_CEL_LOOK=off
proof_dir="$PWD/output/drr22/round2"
probe="$PWD/tools/drr22/round2/parity.gd"
# The Vaeloryx command was run before applying release files, at 2b91c032e.
python3 tools/godot_task_runner.py --task-id drr-22 --stream -- godot --headless --path . --script "$probe" -- "$proof_dir/vaeloryx.json"
python3 tools/godot_task_runner.py --project ../release --task-id drr-22 --stream -- godot --headless --path . --script "$probe" -- "$proof_dir/release.json"

python3 tools/godot_task_runner.py --task-id drr-22 --stream -- godot --headless --path . --check-only --script tests/run_tests.gd
git show 4936e0cae:assets/generated/unit_shadow_cache.res > "$proof_dir/release-shadow.res"
python3 tools/godot_task_runner.py --task-id drr-22 --stream -- godot --headless --path . --script tools/generate_unit_shadow_cache.gd -- --output "$proof_dir/generated-shadow.res"
python3 tools/godot_task_runner.py --task-id drr-22 --stream -- godot --headless --path . --script tools/drr22/round2/shadow.gd -- "$proof_dir/release-shadow.res" "$proof_dir/generated-shadow.res" res://assets/generated/unit_shadow_cache.res
python3 tools/godot_task_runner.py --task-id drr-22 --stream -- godot --headless --path . --script "$probe" -- "$proof_dir/merged.json"
python3 tools/drr22/round2/verify.py "$proof_dir"
python3 tools/godot_task_runner.py --project ../release --task-id drr-22 --stream -- godot --headless --path . --script "$proof_dir/layout-only.gd"
python3 tools/godot_task_runner.py --task-id drr-22 --stream -- godot --headless --path . --script tools/drr22/round2/focused.gd
python3 tests/test_art_identity_gate.py
python3 -m unittest tests.test_approved_content_manifest
python3 tools/process_board_density.py --check
python3 tools/run_python_suite.py --shards 1 --changed-since HEAD --output-dir "$proof_dir/python-default"
git --no-optional-locks -c core.fsmonitor=false diff --check
sh "$proof_dir/record-merge.sh" --check
```

### Record the merge with Git write access

The worktree's prepared files have been verified. The local recording helper checks both tips and the pending file updates, backs up the resolutions, runs the requested standard Git merge, and installs and stages the verified resolutions. Its read-only preflight passed. The recording step requires Git write access and leaves the merge uncommitted.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-22
sh output/drr22/round2/record-merge.sh --record
```

## Round 3

Resolved the working copies for the merge of `7c0cfeb40` into
`c4743afbd`. The index and merge parents are still as the owner left
them. This round leaves Vaeloryx's size, rear-foot art and scoped HUD
clearance at `c4743afbd`. The other five dragons use the incoming
profiles and HUD placement. The proof compared the board scale, body
rect, registered anchors, silhouette and contact shadows, intent
clearance, boss bar, and production action-caption geometry in all four
views of each dragon. In Vaeloryx's mirrored front, the union of the
expanded contour's line rectangles covers zero painted texel centres
in both trees.

### Conflicts and files

| File and original conflict marker | Resolution |
| --- | --- |
| `scripts/actor_presentation.gd:74` | Kept the incoming Vyraketh profile and the current Vaeloryx profile. The incoming Noctyrax and Zekarion profiles stand as recorded. Vaeloryx's contact and action bounds remain from the current parent. |
| `scripts/actor_presentation.gd:105` | Kept the Vaeloryx gait alias. The shared function accepts both `rear_scale_factor` and `rear_scale_ratio`. |
| `scripts/combat_board_view.gd:17467` | Kept the incoming production rear renderer lookup for texture shadows and registered Vaeloryx in the same rear-rest table as Noctyrax and Vyraketh. |
| `scripts/combat_board_view.gd:17484` | Kept the common rear draw rect and mirror flag. The rear texture rect applies the facing scale once. Zekarion's separate path and Tharokh's renderer scale remain in use. |
| `scripts/combat_board_view.gd:17514` | Kept the footprint-centred production rear shadow origin. |
| `scripts/combat_board_view.gd:17526` | Kept the generic rear shadow texture and rect helpers. A single rest table and asset loader cover all three registered dragons. Vaeloryx's scoped HUD branch has priority for both facings. Zekarion's rear HUD, Vyraketh's front HUD, and hud-05's generic mirrored-front clearance stay in place. |
| `assets/generated/unit_shadow_cache.res` | Loaded the `7c0cfeb40` cache, overlaid generator output for Vaeloryx only, and reloaded the saved cache to compare entry data and source fingerprints. |
| `tools/drr22/round3/parity.gd` and `parity.gd.uid` | Reuse drr-24's live receipt probe as drr-23 did. Read the pre-merge Vaeloryx rear shadow and measure the expanded mirrored-front intent overlap. |
| `tools/drr22/round3/compare.py` | Compare exact receipt fields and require coverage of every facing and reflection. |
| `tools/drr22/round3/parent_project.py` | Use drr-23's Git-read-only parent materialization approach for the `c4743afbd` runtime. |
| `tools/drr22/result.md` | Record Round 3. |

The three conflicted files listed above were the complete conflict set.
The merged runtime has one `DRAGONS_WITH_PRODUCTION_REAR_REST`
declaration. The actor and board edits preserve Windows typed-array
assignments. The file audit compared the untouched merge paths byte for
byte to their owning parent and checked the combined records in the
enemy, art identity, density and approved-content JSON files. The
density report already carries each parent's intended rows.

### Proof lines

```text
DRR22 PARSE scripts/combat_board_view.gd exit=0 PASS
DRR22 WHITESPACE PASS
DRR22 GIT unmerged_index=UNCHANGED PASS
DRR22 MERGE exact_parent_files=1217 records=5 duplicate_declarations=0 PASS
DRR22 DECLARATIONS scripts/actor_presentation.gd duplicates=0 PASS
DRR22 DECLARATIONS scripts/combat_board_view.gd duplicates=0 PASS
DRR22 P2 noctyrax_fitter_and_rig=IDENTICAL_TO_7c0cfeb40 PASS
UNIT SHADOW CACHE GENERATED: /Users/borgerding/workspace/Labyrinth.worktrees/drr-22/output/drr22/round3/generated-shadow.res entries=70 sources=70
DRR22 SHADOW entries=70 vaeloryx=REBUILT others_identical=68/68 PASS
DRR22 PARITY dragon=vaeloryx view=front reflection=l MATCH
DRR22 PARITY dragon=vaeloryx view=front reflection=r MATCH painted_texels_under_intent_before=0 after=0
DRR22 PARITY dragon=vaeloryx view=rear reflection=l MATCH
DRR22 PARITY dragon=vaeloryx view=rear reflection=r MATCH
DRR22 PARITY dragon=noctyrax view=front reflection=l MATCH
DRR22 PARITY dragon=noctyrax view=front reflection=r MATCH
DRR22 PARITY dragon=noctyrax view=rear reflection=l MATCH
DRR22 PARITY dragon=noctyrax view=rear reflection=r MATCH
DRR22 PARITY dragon=vyraketh view=front reflection=l MATCH
DRR22 PARITY dragon=vyraketh view=front reflection=r MATCH
DRR22 PARITY dragon=vyraketh view=rear reflection=l MATCH
DRR22 PARITY dragon=vyraketh view=rear reflection=r MATCH
DRR22 PARITY dragon=zekarion view=front reflection=l MATCH
DRR22 PARITY dragon=zekarion view=front reflection=r MATCH
DRR22 PARITY dragon=zekarion view=rear reflection=l MATCH
DRR22 PARITY dragon=zekarion view=rear reflection=r MATCH
DRR22 PARITY dragon=tharokh view=front reflection=l MATCH
DRR22 PARITY dragon=tharokh view=front reflection=r MATCH
DRR22 PARITY dragon=tharokh view=rear reflection=l MATCH
DRR22 PARITY dragon=tharokh view=rear reflection=r MATCH
DRR22 PARITY dragon=iskaldra view=front reflection=l MATCH
DRR22 PARITY dragon=iskaldra view=front reflection=r MATCH
DRR22 PARITY dragon=iskaldra view=rear reflection=l MATCH
DRR22 PARITY dragon=iskaldra view=rear reflection=r MATCH
DRR22 P2 encounter=noctyrax_depth_24 tile_width=121.474907 pullback=5.770% PASS
DRR22 FIT encounter=noctyrax_depth_24 worst_top=175.893 limit=152.000 tiles=32 PASS
DRR22 P2 dragon=noctyrax view=rear reflection=l paw=claw_fore_near art_texel_centres=7 PASS
DRR22 P2 dragon=noctyrax view=rear reflection=r paw=claw_fore_near art_texel_centres=7 PASS
DRR18 LIVE HEADLESS task fight_views=4
```

| Check | Observed result |
| --- | --- |
| Focused Godot actor presentation and board layout | `RD02 FOCUSED: PASS (5472 checks, 0 failures)` |
| Art identity | `Ran 113 tests in 97.813s` · `OK` |
| Approved-content manifest | `Ran 1 test in 16.586s` · `OK` |
| Board density | `CHECK-OK` |

The first parse and generator commands encountered `Class
"CombatBoardView" hides a global script class.` The ignored local class
cache pointed to a round 2 scratch copy. The corrected mapping and
`output/.gdignore` are local setup. The parse then exited 0 and the
generator produced 70 entries. The focused suite logged the previously
recorded shader diagnostic `SHADER ERROR: Expected a positive integer
constant.` and shutdown resource warnings. Both Noctyrax live
comparisons logged `Missing icon texture: light` and exited 0 with
matching receipts. The checks also logged the sandbox's macOS system
certificate diagnostic. The art identity test logged NumPy and Pillow
warnings and completed successfully.

Logs and parent/merged JSON receipts are under
[`output/drr22/round3`](../../output/drr22/round3). There are no
windowed captures for this round. The accepted 5.770% pullback and
both seven-texel rear foreclaw witnesses were remeasured. The owner
still needs to stage the three resolved working files when recording
the merge.

### Chosen defaults and design placeholders

No new defaults or `TODO_DESIGN_*` placeholders. The probe uses the
existing drr-24 saved fight fixtures at 1920×1080 and 100% UI scale
with drr-23's headless renderer settings.

### Commands

From the drr-22 worktree. The two class-cache lines repair local
setup only if it still contains the stale mapping. The UID command
used the small runner script retained in Round 0's output.

```sh
out="$PWD/output/drr22/round3"
mkdir -p "$out"
git ls-files -u > "$out/index-before.txt"
touch output/.gdignore
python3 - <<'PY'
from pathlib import Path
cache = Path(".godot/global_script_class_cache.cfg")
wrong = "res://output/drr22/round2/resolved-for-recording/scripts/combat_board_view.gd"
cache.write_text(cache.read_text().replace(wrong, "res://scripts/combat_board_view.gd"))
PY

python3 tools/godot_task_runner.py --task-id drr-22 --stream -- godot \
  --headless --path . --check-only --script scripts/combat_board_view.gd
git show 7c0cfeb40:assets/generated/unit_shadow_cache.res > "$out/drr23-shadow.res"
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-22 --stream -- godot \
  --headless --path . --script tools/generate_unit_shadow_cache.gd -- --output "$out/generated-shadow.res"
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-22 --stream -- godot \
  --headless --path . --script tools/drr22/round2/shadow.gd -- \
  "$out/drr23-shadow.res" "$out/generated-shadow.res" res://assets/generated/unit_shadow_cache.res

python3 tools/godot_task_runner.py --task-id drr-22 --stream -- godot \
  --headless --path . --script tools/rd02/focused_checks.gd
python3 tests/test_art_identity_gate.py
LABYRINTH_TASK_ID=drr-22 python3 -m unittest tests.test_approved_content_manifest
python3 tools/process_board_density.py --check

python3 tools/drr22/round3/parent_project.py "$out/vaeloryx-parent"
python3 tools/godot_task_runner.py --task-id drr-22 --stream -- godot \
  --headless --path . --script output/drr22/headless/make_uids.gd -- tools/drr22/round3/parity.gd
incoming="$(cd ../drr-23 && pwd)"
test "$(git -C "$incoming" rev-parse --short HEAD)" = 7c0cfeb40
git -C "$incoming" diff --quiet 7c0cfeb40 --
for side in merged parent; do
  for dragon in vaeloryx noctyrax vyraketh zekarion tharokh iskaldra; do
    project=.
    if [ "$side" = parent ]; then
      project="$incoming"
      if [ "$dragon" = vaeloryx ]; then project="$out/vaeloryx-parent"; fi
    fi
    fixture="$(cat "../drr-24/output/drr24/round2/$dragon-fixture.path")"
    LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-22 --stream -- godot \
      --headless --fixed-fps 60 --path "$project" --script "$PWD/tools/drr22/round3/parity.gd" -- \
      --dragon "$dragon" --fixture "$fixture" --take-result "$out/$side-$dragon.json" \
      > "$out/$side-$dragon.log" 2>&1
  done
done
python3 tools/drr22/round3/compare.py "$out"

fixture="$(cat ../drr-24/output/drr24/round2/noctyrax-fixture.path)"
bounds="$PWD/../drr-23/output/drr23/round1/bounds.json"
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-22 --stream -- godot \
  --headless --fixed-fps 60 --path . --script "$PWD/tools/drr23/geometry.gd" -- --dry-run \
  --fixture "$fixture" --take-result "$out/noctyrax-fit-live.json" \
  --geometry "$out/noctyrax-fit-geometry.json" --bounds "$bounds" > "$out/noctyrax-fit.log" 2>&1
PYTHONPATH=tools/drr23 python3 - <<'PY'
from pathlib import Path
from verify import inside_outline, project_source, read

work = Path("output/drr22/round3")
reference = Path("../drr-23/output/drr23/round1")
parent = read(Path("../drr-23/output/drr23/round2/merged-hud-geometry.json"))
geometry = read(work / "noctyrax-fit-geometry.json")
bounds = read(reference / "bounds.json")
fight = read(work / "noctyrax-fit-live.json")["fight"]
width = geometry["frame"]["width"]
before = read(reference / "base-geometry.json")["frame"]["width"]
shrink = 100 * (1 - width / before)
assert geometry["frame"] == parent["frame"] and f"{shrink:.3f}" == "5.770"
print(f"DRR22 P2 encounter=noctyrax_depth_24 tile_width={width:.6f} pullback={shrink:.3f}% PASS")
fit = geometry["fit"]
assert fit == parent["fit"] and not fit["violations"] and fit["worst_top"] >= fit["limit"]
print(f"DRR22 FIT encounter=noctyrax_depth_24 worst_top={fit['worst_top']:.3f} limit={fit['limit']:.3f} tiles={fit['tiles']} PASS")
feet = bounds["paw_rows"]["rear"]
for reflection in ("l", "r"):
    row = fight[f"rear_{reflection}"]
    spill = {paw: sum(not inside_outline(project_source(point, row, reflection == "r"), row["footprint"], width)
                     for point in points) for paw, points in feet.items()}
    assert {paw: count for paw, count in spill.items() if count} == {"claw_fore_near": 7}
    print(f"DRR22 P2 dragon=noctyrax view=rear reflection={reflection} paw=claw_fore_near art_texel_centres=7 PASS")
PY

python3 - <<'PY'
from collections import Counter
from pathlib import Path
import re
import runpy

audit = runpy.run_path("tools/drr22/round2/verify.py")
check = audit["check_files"]
base = audit["git"]("merge-base", "c4743afbd", "7c0cfeb40").decode().strip()
check.__globals__.update(ANCESTOR=base, VAELORYX="c4743afbd", RELEASE="7c0cfeb40")
audit["MANIFESTS"]["data/enemies.json"] = None
check()
for file in audit["RUNTIME_CONFLICTS"]:
    names = re.findall(r"^(?:static )?(?:func|const|var) (\w+)", Path(file).read_text(), re.M)
    duplicates = sorted(name for name, count in Counter(names).items() if count > 1)
    assert not duplicates, duplicates
    print(f"DRR22 DECLARATIONS {file} duplicates=0 PASS")
board = Path("scripts/combat_board_view.gd").read_text()
assert board.count("const DRAGONS_WITH_PRODUCTION_REAR_REST :=") == 1

git = audit["git"]
assert not git("diff", "--name-only", "7c0cfeb40", "--", "scripts/board_framing.gd",
               "assets/units/noctyrax_cutout", "scripts/noctyrax_cutout")
print("DRR22 P2 noctyrax_fitter_and_rig=IDENTICAL_TO_7c0cfeb40 PASS")
PY
git diff --check
git ls-files -u | cmp - "$out/index-before.txt"
test "$(git rev-parse --short HEAD)" = c4743afbd
test "$(git rev-parse --short MERGE_HEAD)" = 7c0cfeb40
```
