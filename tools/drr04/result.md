# drr-04 implementation report

Noctyrax’s approved fang-edited front is staged in production and in the
editable v03 case. The depth-24 board projection misses the required fight-size
height. Native captures, rest certification and the final kit registration
remain open. The worktree is uncommitted.

## Requirements

| Requirement | Result |
| --- | --- |
| 1. Implement and promote decisions 1–7 | Staged the front closure, motion retarget, rest-derived surfaces, shadow and portrait. The screen-size acceptance criterion fails at the existing board scale. The live walk uses the inherited movement clock. The current shadow tile-burst path bypasses the maw source effects. |
| 2. Art gate review and derivatives | Replayed both protected raws. The [sheet](../../spec/art_identity/adoptions/noctyrax/front/review.png) and [metric record](../../spec/art_identity/adoptions/noctyrax/front/review.json) keep every failed check. The [candidate kit entries](../../spec/art_identity/adoptions/noctyrax/front/candidate_entries.json) bind the front and both derivatives. The live verified inventory carries the staged legacy bindings pending native certification. |
| 3. Native adoption and dry-run | `adopt_native.sh` captures the native front rest, installs it, records density, refreshes the single front shadow entry, verifies density, rebuilds the portrait, re-pins and runs the approved-content package test. Its headless rest, shadow and portrait rehearsal passed. |
| 4. Typed arrays and lints | New typed arrays are populated through declared typed locals and explicit appends. The macOS headless runtime parsed those changes. Windows execution remains unverified. Lint results are below. |

## Decisions 1–7

1. The approved after-cell silhouette measures 329 screen pixels high. Gate K=4
   gives effective reduction 4.8984375 before the whole-canvas nearest-neighbor
   registration at six raw pixels per art pixel. The 161 px source silhouette
   corresponds to 322 px at the sheet’s 2× conversion, a ratio of 0.978723.
   At the measured depth-24 board fit, the 255 px logical body draws at
   246.973 screen pixels. The staged silhouette therefore projects to 155.932
   screen pixels, ratio 0.473957. At this fit it would take about 340 source
   pixels to meet 329 screen pixels. The 255 px front closure cannot supply
   that height through registration alone, and the shared `art_scale` of 1.86
   also scales the protected rear. The new sole average `(110.25, 230.5)`
   supplies the front floor point on the existing 2×2 centre. The catalog’s
   10 px offset value is preserved. The tail blade’s painted contact is
   `(132, 244)`.
2. Protected composite rectangle `[180, 578, 396, 716]`, green-key processing
   and whole-image placement replay. No paint was generated. The cutout bind
   reconstructs the registered master exactly. Density derives `clean` for the
   front. Native assembly certification remains pending.
3. All 22 named joints retain their hierarchy. The front registers four sole
   landmarks, the tail blade and the muzzle. The same full membrane owns
   each violet edge and its rigid wing bones. Separate rigid paint carries
   the head, claws and tail blade. Seven meshes deform the four legs, the
   neck overlap and the tail. Hidden sockets use opaque pixels from the
   approved painting. The software geometry audit measures seams, paint-bearing
   mesh winding, signed bends and fixed-canvas bounds. A native frame audit
   remains necessary for contour and exposed-paint review.
4. The editable case retains idle 2.4 s, walk 0.85 s, claw 1.1 s,
   breath/coil 1.2 s, Eclipse 1.6 s, arrival roar 1.9 s, hit 0.36 s and
   death 0.64232 s. The preview maps claw release to 42%, breath launch and
   impact to 18% and 66%, and coil/Eclipse to 38%. The front uses `1.5 ×
   161/244` px idle bob with fixed claws and blade. The editable walk uses
   `40 × 161/244` px stride at 65% support. Live locomotion retains the
   inherited 0.68 s legacy distance conversion and fits complete front cycles
   per tile to preserve planted entry and stop. The moving head landmark feeds the existing board anchor function. Starless
   Breath and Last Eclipse take the shadow tile-burst path, which returns before
   the source-drawing branch. The new anchor is available for both effects. The inherited
   shared battle pacing and effect clocks remain in production.
5. Production rear PNGs and layout match drr-01 bytes, and 688 pose samples
   match exactly. The full-alpha body height ratio is `244/161 = 1.515528`.
   The native launcher compares decoded pixels for both reflections and every
   clip against drr-01.
6. The body effect remains under `held_until_new_painting`.
7. The catalog still copies the front rest byte-for-byte. The 128 px portrait
   uses the drr-01 builder with focus `(80, 137)` and a 66 px nearest-neighbor
   source window. The registered 56×41 head fills about 109×80 output pixels.
   Both horns and the jaw fall within the head crop. The framing matches Iskaldra’s head width share, with a shorter vertical span from Noctyrax’s crouched head profile. The current gate has no
   scaled portrait replay operation, so the candidate records the protected
   input digest and exact crop separately.

## Surface audit

| Surface | Source or routing |
| --- | --- |
| Board, arrival, movement echo, reactions and reduced motion | Persistent directional cutout renderer and directional rest. |
| Board shadow | Static rest; the selected front cache entry was regenerated from the staged rest and will refresh after the native bake. |
| Boss bar, Health and intent | Existing UI identity with HUD height anchored to the new front floor profile. |
| Turn-order rail, landing strip, initiative forecast and defeat recap | Dedicated rebuilt portrait. |
| Pre-battle lineup | Live front rig and catalog still fallback. |
| Pre-battle inspection and pinned dossier | Catalog still via the existing Noctyrax `art_path`. |
| Grimoire enemy entry and list | Catalog still through the same `art_path`. |
| Death dissolve | Existing frozen-facing live rig and dissolve. |
| Brazier callout avoidance and tethers | Existing tile-centred callouts and tether targets. Actor obstruction geometry uses the front rect and rest. |
| Breath/Eclipse source | Registered front muzzle on the moving head. The retained shadow tile-burst route bypasses source drawing. |
| Map boss node, legend and door emblem | Existing map icon. |

## Art-gate exceptions

| Check | Measured | Band | Reason |
| --- | ---: | ---: | --- |
| Front drawn height | 299.46 | 226–255 | The band is for single-tile units. Noctyrax occupies 2×2. This is the gate’s source-height × art-scale metric. |
| Front edge-light share | 0.093190 | ≤0.060000 | The approved horn and claw pixels sit on the silhouette. The source approval protects those pixels. |
| Rear drawn height | 446.40 | 226–255 | Existing rear at its shipped scale. |

## Headless proof

- The protected rear, map emblem, body FX and enemy definition matched drr-01 byte for byte. The 60-path check also confirmed that the other actors’ art and density registry entries match.
- [Source replay](../../output/drr04/source.log) printed `ART IDENTITY REPLAY: PASS`.
- [Structural validation](../../output/drr04/validate.log) printed `"ok": true` and `"errors": []`. The front has 22 joints, 19 parts, seven meshes and 2,982 vertices. The editable rear has 22 joints, 17 parts and six meshes.
- [Editable check](../../output/drr04/editable.log) printed `CUTOUT_WORKFLOW_EDITABLE_CHECK: PASS (820 loaded pose samples; pixel parity requires native rendering)`.
- [Geometry logs](../../output/drr04/sample.log), [audit](../../output/drr04/audit.log) and [joint table data](../../output/drr04/pose_audit.json) cover the fixed-canvas, rigidity, support, signed bend, contact and rear checks.
- [Shadow staging](../../output/drr04/shadow-stage.log) printed `DRR04 SHADOW STAGED REST PASS entries=1`.
- [Adoption rehearsal](../../output/drr04/adopt-dry.log) printed `DRR04 REST DRY RUN PASS views=1`, `DRR04 SHADOW DRY RUN PASS entries=1`, `DRR04 PORTRAIT VERIFY PASS focus=(80, 137)` and `DRR04 ADOPTION DRY RUN PASS (rig, shadow extraction and staged portrait)`.

```text
DRR04 SUPPORT max_plant_drift=0.000065 rigid_error=0.000000 blade_error=0.000000 walk_terminal_error=0.000000 min_contacts=2
DRR04 breath front frames=73 budget=PASS tears=0
DRR04 claw front frames=67 budget=PASS tears=0
DRR04 coil front frames=73 budget=PASS tears=0
DRR04 death front frames=41 budget=PASS tears=0
DRR04 eclipse front frames=97 budget=PASS tears=0
DRR04 hit front frames=24 budget=PASS tears=0
DRR04 idle front frames=145 budget=PASS tears=0
DRR04 roar front frames=116 budget=PASS tears=0
DRR04 walk front frames=52 budget=PASS tears=0
DRR04 REGISTRATION sheet_ratio=0.978723 projected_height=155.932px sheet_height=329px
DRR04 ANCHORS breath=53.078,157.736 eclipse=62.911,144.639 on_body=true
DRR04 SIZE front_height_ratio=0.473957 rear_vs_front=1.515528 FAIL
DRR04 REAR unchanged=true differing_frames=0
DRR04 FAIL clips=9
```

### Peak absolute local angles in degrees

| Joint | Budget | breath | claw | coil | death | eclipse | hit | idle | roar | walk |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `body` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `neck` | 15.47 | 11.46 | 3.44 | 6.88 | 10.31 | 9.17 | 3.68 | 0.00 | 15.35 | 0.00 |
| `head` | 6.88 | 6.88 | 0.00 | 0.00 | 2.58 | 4.58 | 0.00 | 0.00 | 5.84 | 0.00 |
| `wing_far` | 11.23 | 3.44 | 0.00 | 5.73 | 6.30 | 6.30 | 2.55 | 0.00 | 11.20 | 0.00 |
| `wing_far_tip` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `wing_near` | 11.75 | 4.01 | 3.72 | 7.45 | 7.45 | 7.45 | 3.11 | 0.00 | 11.69 | 0.00 |
| `wing_near_tip` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `tail` | 1.72 | 0.00 | 0.00 | 1.72 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `tail_mid` | 4.01 | 0.00 | 0.00 | 4.01 | 0.00 | 3.44 | 0.00 | 0.00 | 0.00 | 2.00 |
| `tail_tip` | 5.73 | 0.00 | 0.00 | 5.73 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `upper_fore_near` | 90.00 | 2.08 | 10.32 | 0.39 | 3.12 | 0.24 | 2.43 | 0.09 | 0.79 | 32.50 |
| `lower_fore_near` | 90.00 | 1.79 | 21.72 | 2.65 | 12.18 | 2.07 | 0.20 | 0.81 | 1.73 | 25.28 |
| `claw_fore_near` | 90.00 | 0.74 | 10.99 | 2.16 | 7.36 | 1.91 | 2.62 | 0.73 | 2.27 | 13.56 |
| `upper_fore_far` | 90.00 | 0.78 | 0.83 | 2.23 | 7.23 | 2.00 | 2.91 | 0.76 | 2.38 | 5.53 |
| `lower_fore_far` | 90.00 | 2.10 | 3.06 | 3.20 | 13.34 | 2.60 | 0.44 | 1.00 | 2.17 | 13.56 |
| `claw_fore_far` | 90.00 | 2.43 | 3.90 | 0.98 | 6.86 | 0.62 | 2.53 | 0.25 | 0.65 | 15.61 |
| `upper_hind_near` | 90.00 | 3.63 | 3.99 | 2.98 | 13.30 | 2.76 | 1.79 | 1.06 | 2.07 | 29.54 |
| `lower_hind_near` | 90.00 | 0.39 | 0.25 | 1.82 | 7.05 | 1.53 | 1.63 | 0.60 | 1.71 | 7.42 |
| `claw_hind_near` | 90.00 | 3.29 | 4.25 | 1.32 | 9.03 | 1.10 | 3.50 | 0.44 | 0.88 | 21.28 |
| `upper_hind_far` | 90.00 | 3.84 | 4.04 | 1.48 | 7.90 | 1.55 | 3.58 | 0.60 | 0.78 | 37.15 |
| `lower_hind_far` | 90.00 | 0.42 | 1.27 | 2.95 | 14.58 | 1.97 | 2.05 | 0.78 | 2.17 | 3.14 |
| `claw_hind_far` | 90.00 | 4.18 | 5.27 | 4.48 | 21.97 | 3.44 | 1.69 | 1.37 | 2.73 | 35.15 |

### Saved depth-24 rehearsal

The fixture verifier accepted room `24,0` with Noctyrax and two Veilbound
Acolytes. Both comparison sides use the same verified fixture and capture
adjustments. The attack takes isolate Noctyrax and set the existing intent.
The input driver sends Pass, card and tile events through the viewport.
The proof camera uses 1920×1080 and 100% UI scale. Per-take receipts and the
fixture manifest are in [fight-dry](../../output/drr04/fight-dry).

```text
DRR04 FIGHT DRY RUN rest_front PASS frames=1
DRR04 FIGHT DRY RUN walk_front PASS frames=22
DRR04 FIGHT DRY RUN claw PASS frames=90
DRR04 FIGHT DRY RUN breath PASS frames=89
DRR04 FIGHT DRY RUN coil PASS frames=89
DRR04 FIGHT DRY RUN eclipse PASS frames=82
DRR04 FIGHT DRY RUN hit PASS frames=26
DRR04 FIGHT DRY RUN death PASS frames=83
DRR04 FIGHT DRY RUN idle PASS frames=240
DRR04 FIGHT DRY RUN roar PASS frames=114
DRR04 SURFACE pre_battle PASS
DRR04 SURFACE fight PASS
DRR04 SURFACE grimoire PASS
DRR04 SURFACE recap PASS
DRR04 SURFACES DRY RUN PASS (fight, pre_battle, grimoire, recap; 1920x1080; UI scale 100%)
DRR04 LIVE WALK support_samples=22 max_plant_drift=0.000136
```

### Focused checks

| Check | Exact result |
| --- | --- |
| Art identity lint | `Ran 111 tests in 362.616s` · `OK`. [Log](../../output/drr04/art-identity.log) |
| Noctyrax art inventory | `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)`. [Log](../../output/drr04/gate-inventory.log) |
| UI identity lint | `Ran 25 tests in 9.189s` · `OK`. [Log](../../output/drr04/ui-identity.log) |
| Rules text lint | `Ran 3 tests in 0.175s` · `OK` · `PASS: Rules text lint (16 existing hits)`. [Log](../../output/drr04/rules.log) |
| Focused Godot suites | `DRR04 FOCUSED GODOT PASS failures=0` (actor presentation, dragon bosses, cutout and render gates). [Log](../../output/drr04/focused.log) |
| Cutout workflow class | `Ran 16 tests in 6.700s` · `OK`. The module’s separate cel export class is outside this focused invocation. [Log](../../output/drr04/cutout-workflow.log) |
| Turn-order portraits | `TURN ORDER STILL PORTRAITS: PASS (6 identities + Unknown Presence; rail + landing strip; 30 processed frames)`. `TURN ORDER PORTRAITS SEMANTICS: FAIL` on branch and drr-01 with the same six unrelated rail assertions. [Branch](../../output/drr04/turn-order.log) · [Baseline](../../output/drr04/turn-order-baseline.log) |
| Board density | `rest rebake needed: assets/units/noctyrax_cutout/front/rest.png: rest pixels changed since recorded rebake` and `rest rebake needed: assets/units/noctyrax_cutout/rear/rest.png: rig part pixels changed since recorded rebake`. The rear record binds the digest of both views’ parts. [Log](../../output/drr04/density.log) |
| Approved asset pins | `DRR04 APPROVED PINS PASS (inventory, digests, image bounds and sheets)`, using the Python checks from the manifest test. |
| Approved-content test | First invocation `Ran 1 test in 60.017s` · `FAILED (failures=1)`, with the packaged runtime timing out. Isolated retry `Ran 1 test in 35.635s` · `FAILED (failures=1)`, with pack creation timing out. Task-ID retry `Ran 1 test in 59.667s` · `FAILED (failures=1)`, with the packaged runtime timing out. [First](../../output/drr04/approved-content.log) · [Retry](../../output/drr04/approved-content-retry.log) · [Task-ID retry](../../output/drr04/approved-content-task-retry.log) |
| Production-only pack rehearsal | Pack creation and mounted runtime each printed `APPROVED CONTENT SMOKE: PASS` through the task runner with a 90 s allowance. The manifest wrapper’s 30 s limits remain in place. [Create](../../output/drr04/package-rehearsal/create.log) · [Runtime](../../output/drr04/package-rehearsal/runtime.log) |
| Python default | `SELECTED MODULES: 23 of 59` · `Ran 196 tests in 127.178s` · `FAILED (failures=2)`. The failures are the approved-content timeout and the Godot runner child-start check. Re-running the runner module alone printed `Ran 15 tests in 17.719s` · `FAILED (failures=1)` with `Child did not start`. The timing-cache write to shared Git metadata was denied. [Group](../../output/drr04/python-default.log) · [Runner retry](../../output/drr04/godot-task-runner-retry.log) · [Audit](../../output/drr04/python-audit/isolation-audit.md) |

The historical standalone board density consumer command returned `Can't load script: tests/board_density_consumer_test.gd`. The test file is absent from this checkout. The focused density CLI above checks the live registry.
The violet mask thresholds from the showcase selected 104 pixels on the far
wing, 98 on the near wing and four in the eye. The source ownership places all
those pixels on their rigid owners.

### Reproduce the headless and focused checks

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-04
python3 tools/cutout_workflow.py fork experiments/cutouts/noctyrax/feedback_v02 --character noctyrax --output experiments/cutouts/noctyrax/v03
python3 tools/drr04/process_source.py
python3 tools/drr04/build_case.py
python3 tools/cutout_workflow.py validate experiments/cutouts/noctyrax/v03
python3 tools/godot_task_runner.py --task-id drr-04 --stream -- godot --headless --path . --script tools/cutout_pipeline/preview.gd -- --case "$PWD/experiments/cutouts/noctyrax/v03/cutout.json" --check-only
git show d4b8ee6d6:scripts/noctyrax_cutout/motion.gd > output/drr04/baseline_motion.gd
python3 tools/godot_task_runner.py --task-id drr-04 --stream -- godot --headless --path . --script tools/drr04/sample_poses.gd -- "$PWD/output/drr04/poses.json" "$PWD/output/drr04/baseline_motion.gd"
tools/drr04/native.sh --dry-run ../drr-01 "$PWD/output/drr04/feedback-1-headless"
python3 tools/drr04/audit_poses.py --baseline ../drr-01 --board-take output/drr04/feedback-1-headless/branch/rest_front/take.json
tools/drr04/adopt_native.sh --dry-run
python3 tools/godot_task_runner.py --task-id drr-04 --stream -- godot --headless --path . --script tools/drr04/focused.gd
python3 tools/godot_task_runner.py --task-id drr-04 --stream -- godot --headless --path . --script tests/turn_order_portraits_probe.gd -- --semantics-only
python3 tools/godot_task_runner.py --task-id drr-04 --stream -- godot --headless --path ../drr-01 --script tests/turn_order_portraits_probe.gd -- --semantics-only
python3 tools/process_board_density.py --check --only noctyrax
python3 tools/art_identity_gate.py check --id noctyrax
python3 tests/test_art_identity_gate.py
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
python3 -m unittest tests.test_cutout_workflow.CutoutWorkflowTests
python3 -m unittest -v tests.test_approved_content_manifest
LABYRINTH_TASK_ID=drr-04 python3 -m unittest -v tests.test_approved_content_manifest
python3 -m unittest -v tests.test_godot_task_runner
python3 tools/run_python_suite.py --shards 4 --audit-only --output-dir "$PWD/output/drr04/python-audit"
python3 tools/run_python_suite.py --shards 4 --output-dir "$PWD/output/drr04/python-default"
```

The fork command is for fresh authoring only. The case already exists in this worktree.

The package smoke can also be rehearsed directly with the same existing
helper. The 90 s command limit accommodates the 743 MiB pack and leaves the
manifest test’s built-in limit intact.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-04
mkdir -p output/drr04/package-rehearsal
printf '%s\n' 'config_version=5' > output/drr04/package-rehearsal/project.godot
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-04 --timeout 90 --stream -- godot --headless --path . --script tests/helpers/approved_content_smoke.gd -- --pack "$PWD/output/drr04/package-rehearsal/approved.pck"
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --project "$PWD/output/drr04/package-rehearsal" --task-id drr-04 --timeout 90 --stream -- godot --headless --path "$PWD/output/drr04/package-rehearsal" --main-pack "$PWD/output/drr04/package-rehearsal/approved.pck" --script res://tests/helpers/approved_content_smoke.gd
```


### Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-04 && tools/drr04/adopt_native.sh "$PWD/output/drr04/adoption"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-04 && tools/drr04/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/drr-01 "$PWD/output/drr04/native"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-04 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-04 --run-id drr04-owner-inspection --manifest "$PWD/output/drr04/owner-inspection.json" --launch --scenario dragon --dragon-id noctyrax --dragon-depth 24 --dragon-case encounter
```

The launcher runs both renderer captures with `LABYRINTH_CEL_LOOK=all` and
MovieWriter audio. It writes the side-by-side A/V under
`output/drr04/native/*_release_left_branch_right.mp4`, the board rest with the hero at 1× and in the 3× crop at
`{release,branch}/rest_front/rest_front_{1x,3x}.png`, the UI surface sheet,
the rear digest comparison and the 3× key-pose sheets. The editable reel
command inside the launcher is

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-04 && python3 tools/cutout_workflow.py render experiments/cutouts/noctyrax/v03 --task-id drr-04 --output "$PWD/output/drr04/native/editable-reel"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-04 && python3 tools/cutout_workflow.py verify-render experiments/cutouts/noctyrax/v03 --output "$PWD/output/drr04/native/editable-reel"
```

The legacy Noctyrax asset probe still compares to the historical v01 and
therefore cannot certify v03. The gameplay and roster probes require renderer
readback and use OS pointer warps. The unit launcher uses viewport input per
the brief. Native captures and audio are pending.

## Files changed

- Editable case `experiments/cutouts/noctyrax/v03/` with the fork, registered source, ownership, meshes, front PNGs, motion sampler and sidecars.
- Production `assets/units/noctyrax_cutout/front.json`, `front/` and `scripts/noctyrax_cutout/{motion,renderer}.gd`.
- The front floor point and height in Noctyrax’s `scripts/actor_presentation.gd` profile.
- `assets/art/enemies/noctyrax.png`, `assets/art/portraits/noctyrax.png` and Noctyrax’s front entry in `assets/generated/unit_shadow_cache.res`.
- Noctyrax’s front sources, entries and staged records in `spec/assets/board_pixel_density/`, and `tests/approved_asset_pins.json`.
- `spec/art_identity/adoptions/noctyrax/front/`, Noctyrax front and catalog inventory in `spec/art_identity/registry.json`, and the dated entry in `spec/noctyrax_cutout_runtime.md`.
- `tools/drr04/` authoring, adoption, test and native proof tooling.

## TODO_DESIGN and open issues

- `TODO_DESIGN_front_board_scale` records the front-only scale dependency. The measured board ratio is 0.473957. Current front registration uses the approved sheet’s art-pixel conversion.
- `TODO_DESIGN_front_walk_clock` records the editable 0.85 s timing and the inherited live clock. The native director comparison can confirm whether the live clock needs a separate direction-specific change.
- `TODO_DESIGN_maw_fx_routing` records the early return to shadow tile burst delivery. A visible breath plume and Eclipse gathering still need a source route to the registered maw.
- `TODO_DESIGN_portrait_derivative_registration` records the gate’s missing nearest-neighbor portrait crop operation.
- The native rest, density recording, rear pixel parity, A/V captures, pose contacts and independent sheet verdict remain with the design owner.

## Chosen defaults

- Proof runs at 60 fps. The encounter capture uses a 10 s witness wait and 12 frames of scene settle. The separate pack rehearsal uses a 90 s timeout per stage.
- The depth-24 capture uses proof-only positions, enemy queue times and 1 HP for the death take. The exact values are named in `fight.gd`.
- Evidence crops use nearest-neighbor 3× magnification. Pose geometry uses a 0.001 source-pixel rigid/support tolerance and the preceding adoption’s right-angle maximum for projected limbs.

## Feedback round 1 · Fight driver compatibility (2026-11-28)

The director's native run passed adoption, surfaces and rear pixel comparison.
The fight driver failed during script loading against drr-01, whose
`walk_foot_state` takes four arguments. The driver now uses those four. The
support check reads the contact flag and cycle phase from the sampler and
measures the live bones after the renderer has applied travel. This round
changed only `fight.gd`, `native.sh` and this report.

The launcher dry-run now takes the baseline path and rehearses the same saved
depth-24 encounter in both projects. All 10 scheduled takes and both optional
rear takes passed on both sides. All 12 pairs have matching fixture and
combat-state hashes and valid witness metadata. The branch walk printed
`DRR04 LIVE WALK support_samples=22 max_plant_drift=0.000136`.
Shell syntax passed. [Dry-run logs](../../output/drr04/feedback-1-headless/)

```text
DRR04 PAIRED HEADLESS PASS takes=12 runs=24 script_errors=0
```

| Take | drr-01 frames | drr-04 frames |
| --- | ---: | ---: |
| `roar` | 114 | 114 |
| `idle` | 240 | 240 |
| `rest_front` | 1 | 1 |
| `walk_front` | 22 | 22 |
| `claw` | 90 | 90 |
| `breath` | 89 | 89 |
| `coil` | 89 | 89 |
| `eclipse` | 82 | 82 |
| `hit` | 26 | 26 |
| `death` | 83 | 83 |
| `rest_back` | 1 | 1 |
| `walk_rear` | 11 | 11 |

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-04 && tools/drr04/native.sh --dry-run /Users/borgerding/workspace/Labyrinth.worktrees/drr-01 "$PWD/output/drr04/feedback-1-headless"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-04 && tools/drr04/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/drr-01 "$PWD/output/drr04/native-feedback-1"
```

The second command is the director's renderer rerun. It uses a fresh output
directory alongside the earlier partial capture.
