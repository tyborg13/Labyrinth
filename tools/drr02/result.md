# drr-02 implementation report

Tharokh’s approved front is staged on the production rig and in the editable v04 case. All changes are uncommitted. The renderer handoff covers the final rest, shadow, comparative A/V and native rear pixel parity.

## Acceptance

| Requirement | Result |
| --- | --- |
| 1. Implement and promote decisions 1–7 | The front parts, layout, sampler, floor profile, staged rest, portrait and catalog still are in production paths. The case starts from `feedback_seams_v03`. Native inspection and rebake remain pending. |
| 2. Art identity review and derivative records | The protected raw composite replays through the gate. The [review sheet](../../spec/art_identity/adoptions/tharokh/front/review.png) and [every measured check](../../spec/art_identity/adoptions/tharokh/front/review.json) retain the failures. The [candidate entries](../../spec/art_identity/adoptions/tharokh/front/candidate_entries.json) bind both derivatives. Native certification remains pending. The current gate supports the catalog copy and requires a tooling change for the scaled portrait. |
| 3. Native adoption | [adopt_native.sh](adopt_native.sh) runs the renderer rest bake, records density, updates the single Tharokh shadow entry, checks density, rebuilds the portrait from the final rest, re-pins content and runs the packaged smoke. The script’s headless rehearsal passed. |
| 4. Windows-compatible arrays and identity lints | The new typed arrays use explicit typed construction or assignment. Godot parsed and executed the affected paths on macOS. The art and UI identity suites passed. Windows execution remains unverified. |

### Decisions 1–7

1. The front is 171 source pixels tall. The lower Tharokh cell is 344 screen pixels tall, equivalent to 172 art pixels under the director’s conversion. At 1.78 the ratio is 0.994186, within ±3%. The reference has no hero cell, so the headless comparison uses the documented conversion at the shared art scale. The board still uses the 2×2 footprint and centres it at half a tile. The four sole landmarks average to `(104.5, 229.75)`. The mace has a separate painted floor landmark.
2. The recorded raw steps paste `[36, 850, 256, 990]` and run the green key and BOX reduction. The gate’s factor 4 meets its target-height band. One nearest-neighbor whole-image registration matches the six-raw-px sheet scale. The density registry records the front’s `clean` treatment. Ownership reproduces every registered bind pixel before density processing. Native rest adoption is pending.
3. The existing 20 joints and four sole IDs are registered to the new anatomy. The rigid head owns the horns and jaw, the wings and claws keep independent rigid transforms, and `tail_tip` owns the mace. The torso owns the mossed spires and ochre crack. Four leg meshes, a two-ended neck blend and the proximal tail blend join those pieces. Hidden sockets use only the registered painting’s own pixels. The geometric audit found zero final mesh inversions or disconnected joins at sampled phases.
4. The nine clips carry over, including roar, hit and death. `idle` uses 2.4 s and a `1.2 × 171/241` source-pixel bob with legs and mace fixed. The editable walk keeps the 1.12 s authored cycle, the `36 × 171/241` source-pixel nominal stride and the inherited 76% support windows. Whole front cycles fit each resolved tile on the existing live movement clock. The live baseline uses a separate 0.66 s distance-to-time conversion for its 60 px stride, so the editable duration and live tile schedule remain distinct. Claw contact stays at 0.42 and breath release at 0.30. The breath path picks up the new `muzzle` at `(34, 200)` through the existing head transform. The current Stonewake action is `aoe` and selects `claw`. The native fight script captures that action and the case reel covers the authored `brace`, which the game still selects for `raise_terrain` presentation. Facing selection, reflection and reduced-motion routing remain shared.
5. The rear paint, rig, floor profile and rest match the drr-01 baseline bytes. All 642 sampled rear transforms match. The full-alpha rear/front height ratio is `231/171 = 1.350877`. The native launcher compares decoded rear pixels, both direct and reflected, against drr-01.
6. The effect remains in `held_until_new_painting`. `data/dragon_body_fx.json` and its runtime scripts match the baseline bytes.
7. The catalog still is a byte-for-byte copy of the staged rest. The 128 px portrait uses the drr-01 builder with focus `(58, 180)` and a 72 px nearest-neighbor source window. The 58×53 head becomes approximately 103×94 px, compared with 105×98 px for Iskaldra’s source head. Both horns and the jaw fit the rail’s middle band. The existing gate verifier assumes an unscaled 128 px window. The candidate record retains the exact operation and pixel digests pending support for that crop. The map emblem matches the baseline bytes.

### Surface audit

| Surface | Production routing and verification |
| --- | --- |
| Combat board, retained layers and movement preview | Persistent Tharokh rig and existing facing/reflection policy. The front points to v04. |
| Reduced motion | The renderer selects the same directional art and requests `rest`. Front rest was observed in the headless fight rehearsal. |
| Ground shadow | Static front rest via the existing shadow source. The headless extractor passed. Its cache entry refresh is part of native adoption. |
| Enemy name, Health, intent and boss bar | The front floor registration and painted height feed HUD anchoring. The boss bar uses the shared frame, name and status UI. |
| Turn-order rail, landing strip and initiative forecast | Dedicated Tharokh portrait. The live rail mounted it in the fight surface check. |
| Pre-battle and foe inspection | Live actor and catalog still fallback through the same Tharokh definition. The pre-battle dossier mounted its live renderer. |
| Grimoire enemy page | The Tharokh catalog still. The headless surface check found the matching texture and page. |
| Death dissolve | The existing persistent rig texture and frozen facing. The fight rehearsal observed the death clip and its recovery. |
| Defeat recap | The turn-order portrait is also the killer portrait. The surface rehearsal exercised this route. |
| Map boss emblem | `assets/art/icons/map/boss_tharokh.png` remains the existing dedicated emblem. |

## Art-gate exceptions

| Check | Value | Limit | Reason |
| --- | ---: | ---: | --- |
| Front drawn height | 304.3800 | 226–255 | The brief specifies 1.78 and the approved fight-size silhouette. |
| Front edge-light share | 0.072300 | 0.060000 | The protected paint has pale horn and claw pixels at its outline. |
| Rear drawn height | 400.5000 | 226–255 | The image is the original rear at its shipped scale. |
| Front/rear chroma delta | 0.030736 | 0.030000 | The front is paired with the original rear until the rear unit. |

The production registry carries staged inventory bindings. The native kit entries need the director’s exact-sheet approval. The candidate file preserves that status, the raw replay kit, processing and assembly bindings, and the portrait recipe.

## Headless results

- `ART IDENTITY REPLAY: PASS`. Both retained raws replayed to the same composite and processed PNG. [Log](../../output/drr02/source.log)
- `DRR02 REGISTERED BIND PIXELS PASS (19 layers, including hidden sockets)`. The composited source-space bind equals the registered gate derivative byte for byte.
- `cutout_workflow.py validate` returned `"ok": true` and `"errors": []`. Front has 20 joints, 19 parts, six meshes and 2,940 vertices. Rear has 20 joints, 18 parts, twelve meshes and 8,472 vertices. [Log](../../output/drr02/validate.log)
- `CUTOUT_WORKFLOW_EDITABLE_CHECK: PASS (804 loaded pose samples; pixel parity requires native rendering)`. This covers the editable scene, phase samples and reload transforms. The maintained `render` command needs the window server for pixels, full-canvas bounds and timed reel. [Log](../../output/drr02/editable-check.log)
- `DRR02 FOCUSED GODOT PASS failures=0`. Ran the actor presentation and travel profile, dragon boss, Vyraketh cutout and cutout render gate suites. The windowed legacy Tharokh and enemy roster probes require image readback, and the gameplay probes warp the OS pointer. The depth-8 viewport rehearsal covers Tharokh’s live actions, rest, UI surfaces and death. [Log](../../output/drr02/focused.log)
- The focused workflow class printed `Ran 16 tests in 2.065s`, `OK`. The broader workflow module printed `Ran 20 tests in 314.337s`, `FAILED (failures=1)`. Its synthetic cel export pack omits `res://scripts/room_import_image.gd`, which the inherited AssetLoader preloads. The probe then times out. The diagnostic fixture and AssetLoader match HEAD. [Focused workflow](../../output/drr02/cutout-focus.log) · [Broader workflow](../../output/drr02/cutout-workflow-tests.log)
- `DRR02 ADOPTION DRY RUN PASS (rig, shadow extraction and staged portrait)`. It printed `DRR02 REST DRY RUN PASS views=1`, `DRR02 SHADOW DRY RUN PASS entries=1` and `DRR02 PORTRAIT VERIFY PASS focus=(58, 180)`. [Log](../../output/drr02/adopt-dry.log)
- Focused density check printed `rest rebake needed: assets/units/tharokh_cutout/front/rest.png: rest pixels changed since recorded rebake` and `rest rebake needed: assets/units/tharokh_cutout/rear/rest.png: rig part pixels changed since recorded rebake`. The latter record binds the whole rig’s part digest, which includes the front. No part or calibration failures were reported. [Log](../../output/drr02/density.log)
- Approved content and PCK on the focused retry printed `Ran 1 test in 11.193s`, `OK`. The first focused run timed out in the existing 30-second helper. [Retry](../../output/drr02/approved-content-retry.log) · [First attempt](../../output/drr02/approved-content.log)
- Art identity printed `Ran 111 tests in 281.013s`, `OK`. The staged Tharokh inventory printed `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)`. [Art lint](../../output/drr02/art-identity.log) · [Inventory](../../output/drr02/gate-tharokh.log)
- UI identity printed `Ran 25 tests in 13.708s`, `OK`. Rules text printed `Ran 3 tests in 0.155s`, `OK` and `PASS: Rules text lint (16 existing hits)`. [UI lint](../../output/drr02/ui-identity.log) · [Rules lint](../../output/drr02/rules-text.log)
- Turn order printed `TURN ORDER STILL PORTRAITS: PASS (6 identities + Unknown Presence; rail + landing strip; 30 processed frames)` and `TURN ORDER PORTRAITS SEMANTICS: FAIL`. The branch and drr-01 both reported the same six checks for unrelated portrait pixels and visibility. Tharokh’s portrait builder and surface check passed. [Branch log](../../output/drr02/turn-order.log) · [drr-01 log](../../output/drr02/turn-order-baseline.log)
- Python default selected 23 of 59 modules. `Ran 196 tests in 96.135s`, `FAILED (failures=2)`. The packaged smoke helper timed out and `test_killing_runner_mid_godot_test_leaves_no_godot_child` reported `Child did not start`. The runner also reported a denied timing-cache write to shared Git metadata. The affected cleanup test passed on its individual retry with `Ran 1 test in 2.493s`, `OK`. [Default group](../../output/drr02/python-default.log) · [Isolation audit](../../output/drr02/python-audit/isolation-audit.md)

### Real encounter rehearsal

The fixture verifier accepted depth 8, room `8,0`. The encounter state SHA-256 is `7a76fe47b671d8e3b048fd393da147e9b06df12ae2aebe20bdd317e36230394c`. Both native comparison sides use the same verified saves and the same proof-only state adjustments. The dry runs exercised the 60 Hz capture clock and viewport-injected input. The following receipts contain state and pose observations.

```text
DRR02 FIGHT DRY RUN roar PASS frames=114
DRR02 FIGHT DRY RUN idle PASS frames=240
DRR02 FIGHT DRY RUN rest_front PASS frames=1
DRR02 LIVE WALK support_samples=23 max_plant_drift=0.000136
DRR02 FIGHT DRY RUN walk_front PASS frames=23
DRR02 FIGHT DRY RUN claw PASS frames=86
DRR02 FIGHT DRY RUN breath PASS frames=89
DRR02 FIGHT DRY RUN stonewake PASS frames=84
DRR02 FIGHT DRY RUN faultline PASS frames=86
DRR02 FIGHT DRY RUN hit PASS frames=26
DRR02 FIGHT DRY RUN death PASS frames=87
DRR02 SURFACE pre_battle PASS
DRR02 SURFACE fight PASS
DRR02 SURFACE grimoire PASS
DRR02 SURFACE recap PASS
DRR02 SURFACES DRY RUN PASS (fight, pre_battle, grimoire, recap; 1920x1080; UI scale 100%)
```

The original `brace` take recorded `did not observe brace for brace (saw ["idle", "claw", "walk", "none"])`. This exposed the Stonewake routing discrepancy. The later `stonewake` take captured the current live action. [Fixture and take receipts](../../output/drr02/fight-dry/) · [Stonewake](../../output/drr02/fight-dry/stonewake/runner.log) · [Live foot registration](../../output/drr02/fight-dry/live-walk/runner.log)

### Geometry audit

The software audit projects actual Godot bone matrices and paint-bearing triangles. Its checks cover finite canvas extents, mesh winding, signed knee bends and adjacent texels at declared attachment seams. Renderer pixels and visible seam judgment remain part of the native proof. [Sampling log](../../output/drr02/sample.log) · [Per-frame audit](../../output/drr02/pose_audit.json) · [Ownership map](../../output/drr02/ownership.png)

```text
DRR02 SUPPORT max_plant_drift=0.000072 rigid_error=0.000001 mace_error=0.000015 walk_terminal_error=0.000000 min_contacts=3
DRR02 brace front frames=49 budget=PASS tears=0
DRR02 breath front frames=67 budget=PASS tears=0
DRR02 claw front frames=64 budget=PASS tears=0
DRR02 death front frames=41 budget=PASS tears=0
DRR02 faultline front frames=67 budget=PASS tears=0
DRR02 hit front frames=24 budget=PASS tears=0
DRR02 idle front frames=145 budget=PASS tears=0
DRR02 roar front frames=116 budget=PASS tears=0
DRR02 walk front frames=69 budget=PASS tears=0
DRR02 SIZE front_height_ratio=0.994186 rear_vs_front=1.350877 PASS
DRR02 REAR unchanged=true differing_frames=0
DRR02 PASS clips=9
```

#### Maximum local rotation in degrees

| Joint | Budget | brace | breath | claw | death | faultline | hit | idle | roar | walk |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `root` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `torso` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `neck` | 18.33 | 0.00 | 0.00 | 0.00 | 3.44 | 0.00 | 0.00 | 0.00 | 18.27 | 0.00 |
| `head` | 6.88 | 0.00 | 4.58 | 0.00 | 2.01 | 0.00 | 1.42 | 0.00 | 6.88 | 0.00 |
| `wing_near` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `wing_far` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `tail_base` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `tail_tip` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `upper_fore_near` | 90.00 | 2.43 | 2.21 | 26.86 | 6.14 | 11.75 | 1.25 | 0.00 | 1.19 | 30.32 |
| `lower_fore_near` | 90.00 | 6.51 | 3.79 | 54.27 | 17.33 | 29.19 | 0.56 | 0.00 | 4.39 | 17.89 |
| `claw_fore_near` | 90.00 | 3.98 | 2.31 | 19.39 | 10.73 | 15.92 | 1.79 | 0.00 | 3.28 | 21.07 |
| `upper_fore_far` | 90.00 | 5.19 | 3.04 | 1.92 | 13.75 | 5.19 | 2.60 | 0.00 | 5.36 | 10.64 |
| `lower_fore_far` | 90.00 | 5.27 | 2.99 | 14.02 | 15.20 | 5.27 | 0.98 | 0.00 | 1.68 | 23.80 |
| `claw_fore_far` | 90.00 | 9.76 | 5.81 | 9.42 | 23.40 | 9.76 | 1.63 | 0.00 | 7.17 | 10.17 |
| `upper_hind_near` | 90.00 | 3.09 | 2.16 | 9.18 | 8.07 | 3.09 | 1.16 | 0.00 | 1.42 | 25.38 |
| `lower_hind_near` | 90.00 | 4.38 | 2.48 | 3.54 | 13.10 | 4.38 | 3.03 | 0.00 | 2.86 | 10.11 |
| `claw_hind_near` | 90.00 | 1.31 | 4.24 | 7.19 | 6.12 | 3.12 | 4.20 | 0.00 | 1.83 | 21.64 |
| `upper_hind_far` | 90.00 | 5.21 | 3.06 | 2.48 | 13.56 | 5.21 | 2.10 | 0.00 | 6.28 | 40.50 |
| `lower_hind_far` | 90.00 | 16.63 | 8.72 | 13.52 | 63.86 | 16.63 | 4.20 | 0.00 | 4.13 | 41.40 |
| `claw_hind_far` | 90.00 | 22.33 | 12.24 | 13.89 | 55.91 | 22.33 | 6.20 | 0.00 | 9.01 | 70.55 |

## Exact commands

Run from `/Users/borgerding/workspace/Labyrinth.worktrees/drr-02`.

```sh
python3 tools/cutout_workflow.py fork experiments/cutouts/tharokh/feedback_seams_v03 --output experiments/cutouts/tharokh/v04 --character tharokh
python3 tools/drr02/process_source.py
python3 tools/drr02/build_case.py
python3 tools/drr02/stage_assets.py stage
python3 tools/godot_task_runner.py --task-id drr-02 --stream -- godot --headless --path . --script tools/drr02/build_portrait.gd
python3 tools/drr02/stage_assets.py repin
python3 tools/drr02/stage_assets.py art-records
python3 tools/art_identity_gate.py check --id tharokh --strict
python3 tools/cutout_workflow.py validate experiments/cutouts/tharokh/v04
mkdir -p output/drr02
git show HEAD:scripts/tharokh_cutout/motion.gd > output/drr02/baseline_motion.gd
python3 tools/godot_task_runner.py --task-id drr-02 --stream -- godot --headless --path . --script tools/drr02/sample_poses.gd -- "$PWD/output/drr02/poses.json" res://output/drr02/baseline_motion.gd
python3 tools/drr02/audit_poses.py "$PWD/output/drr02"
python3 tools/godot_task_runner.py --task-id drr-02 --stream -- godot --headless --path . --script tools/cutout_pipeline/preview.gd -- --case "$PWD/experiments/cutouts/tharokh/v04/cutout.json" --check-only
python3 tools/godot_task_runner.py --task-id drr-02 --stream -- godot --headless --path . --script tools/drr02/focused.gd
LABYRINTH_TASK_ID=drr-02 python3 -m unittest -v tests.test_cutout_workflow
LABYRINTH_TASK_ID=drr-02 python3 -m unittest -v tests.test_cutout_workflow.CutoutWorkflowTests
python3 tools/godot_task_runner.py --task-id drr-02 --stream -- godot --headless --path . --script tests/turn_order_portraits_probe.gd -- --semantics-only
python3 tools/godot_task_runner.py --task-id drr-02 --stream -- godot --headless --path /Users/borgerding/workspace/Labyrinth.worktrees/drr-01 --script tests/turn_order_portraits_probe.gd -- --semantics-only
python3 tools/godot_task_runner.py --task-id drr-02 --stream -- godot --headless --path . --check-only --script tools/drr02/rear_frames.gd
python3 tools/process_board_density.py --check --only tharokh
LABYRINTH_TASK_ID=drr-02 python3 -m unittest -v tests.test_approved_content_manifest
python3 tests/test_art_identity_gate.py
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --audit-only --output-dir "$PWD/output/drr02/python-audit"
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$PWD/output/drr02/python-default"
python3 -m unittest -v tests.test_godot_task_runner.GodotTaskRunnerTests.test_killing_runner_mid_godot_test_leaves_no_godot_child
tools/drr02/adopt_native.sh --dry-run
tools/drr02/native.sh --dry-run "$PWD/output/drr02/fight-dry"
```

The final dry-run launcher defaults to `stonewake` where the initial rehearsal used `brace`. The isolated final take ran with the same encounter state and these commands.

```sh
fixture=$(python3 tools/drr01/finalize_fight.py output/drr02/fight-dry/encounter-fixture.log --fixture-log)
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id drr-02 --stream -- godot --headless --fixed-fps 60 --path . --script tools/drr02/fight.gd -- --dry-run --take stonewake --fixture "$fixture" --take-result "$PWD/output/drr02/fight-dry/stonewake/take.json"
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id drr-02 --stream -- godot --headless --fixed-fps 60 --path . --script tools/drr02/fight.gd -- --dry-run --take walk_front --fixture "$fixture" --take-result "$PWD/output/drr02/fight-dry/live-walk/take.json"
```

### Proof for the design owner

The adoption and capture scripts run in order. Native fight captures use 1920×1080, 100% UI scale and `LABYRINTH_CEL_LOOK=all`. MovieWriter captures audio. The comparator pairs the videos with drr-01 on the left and drr-02 on the right and packs their audio into left and right channels.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-02 && tools/drr02/adopt_native.sh "$PWD/output/drr02/native-adoption"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-02 && tools/drr02/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/drr-01 "$PWD/output/drr02/native"
```

The capture launcher builds its encounter and pre-battle saves at depth 8. This independently launches the encounter for inspection.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-02 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-02 --run-id drr02-director-inspection --manifest "$PWD/output/drr02/director-fixture.json" --launch --scenario dragon --dragon-id tharokh --dragon-depth 8 --dragon-case encounter
```

| Native artifact | Expected path |
| --- | --- |
| Rest result and 255×255 witness | `output/drr02/native-adoption/rests.json` links the renderer PNG |
| Front rest at 1× and 3× | `output/drr02/native/{release,branch}/rest_front/rest_front_{1x,3x}.png` |
| Turn-order rail, pre-battle, Grimoire and recap | `output/drr02/native/surfaces_release_left_branch_right.png` and both `surfaces/manifest.json` files |
| A/V and 3× gameplay contact sheets | `output/drr02/native/*_release_left_branch_right.mp4` and `*_contact_sheet_3x.png` |
| Native rear frame diff | `output/drr02/native/rear_differences.json` and both `rear/digests.json` files |
| Editable scenes, fixed-canvas frames and timed reel | `output/drr02/native/editable-reel/`, including `videos/cutout_review.mp4` and `render_manifest.json` |
| Every authored front clip, including brace | `output/drr02/native/editable-reel/contact-sheets/*_3x.png` and `index.json` |

The candidate records are refreshed from the native rest by `adopt_native.sh`. The art gate entry writer can bind that sheet to a dated director record with its SHA-256 using `python3 tools/drr02/stage_assets.py art-records --judge <record.json>`. It activates the front rest and supported catalog derivative. The scaled portrait recipe stays with the adoption records until the shared gate supports it.

## Files changed

- `experiments/cutouts/tharokh/v04/` holds the fork, front registered source, editable ownership and skin fields, clip manifest, copied rear comparison closure and front motion.
- `assets/units/tharokh_cutout/front.json` and `assets/units/tharokh_cutout/front/` hold the promoted layout, cut pieces, staged bind rest and raw-keep sidecar for the new mace piece.
- `scripts/tharokh_cutout/motion.gd` and `renderer.gd` retarget the front pose and map its support cycle to the existing travel clock. The Tharokh front-only row in `scripts/actor_presentation.gd` supplies the registered floor and HUD height.
- `assets/art/enemies/tharokh.png` and `assets/art/portraits/tharokh.png` hold the rebuilt still and portrait.
- `spec/assets/board_pixel_density/registry.json`, `outputs.json` and `sources/assets/units/tharokh_cutout/front/` carry Tharokh’s adopted originals, calibration and part digests. `tests/approved_asset_pins.json` carries the Tharokh pins.
- `spec/art_identity/adoptions/tharokh/front/` holds the retained protected inputs, composite kit, processing receipt, review sheet, measurement file and candidate records. `spec/art_identity/registry.json` carries the staged pixel bindings. `spec/tharokh_cutout_runtime.md` adds the dated adoption entry.
- `tools/drr02/` holds the source and registration builders, native adoption and capture scripts, proof contracts, sample and comparison tools, focused suite driver and this report.

## Chosen defaults

- Proof uses the inherited 60 Hz recording clock, 600-frame readiness bound, 12-frame fight settle and 0.5 s surface settle. The case audit samples both endpoints at a minimum of 60 Hz, with a 0.001 source-pixel transform tolerance and one source pixel of pose-geometry seam quantization. The live walk witness uses the legacy probe’s 0.2 board-pixel drift limit.
- Rehearsal pins the boss origin at `(4, 3)` and uses hero positions `(4, 7)`, `(4, 6)`, `(4, 5)` and `(4, 1)` for distinct views and reaches. The proof-only next-turn values are 1 for Tharokh and 100 for other enemies. Quick Stab uses the existing card and the death take starts at 1 boss Health. The Faultline witness seeds the existing fx18 spire fixture.
- The contact strips use an 8 source-pixel common crop margin and nearest-neighbor 3× enlargement. Native launcher timeouts reuse the capture runner’s startup watchdog and allow 120 s per live take and 180 s for the full rear frame sequence.

## Placeholders and open issues

- `TODO_DESIGN_hero_reference` records the missing hero cell on the approved sheet. The native board provides the actual hero comparison.
- `TODO_DESIGN_portrait_derivative_registration` identifies the art gate’s lack of a nearest-neighbor portrait derivative operation.
- The native bake, refreshed shadow cache, renderer contact sheets, A/V and exact rear pixels still need a macOS window server. Headless images and audio were unavailable. Native certification stays pending.
- The live game’s Stonewake action currently selects `claw`. The `brace` reel demonstrates the retained clip. The live walk retains the inherited board clock, distinct from the editable 1.12 s authoring clock.
