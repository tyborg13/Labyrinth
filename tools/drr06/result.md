# drr-06 implementation report

Vyraketh’s approved fang-edited front is staged in production and in editable
case v04. The front matches the approved sheet’s raw-to-art density within 1%.
It projects at 180.531 screen pixels in the verified board layout against
392 on the approved sheet. The real-board size criterion remains open.
This worktree contains the uncommitted implementation.

## Requirements

| Requirement | Result |
| --- | --- |
| 1. Implement and promote decisions 1–7 | Staged the registered front, 21-joint rig, all nine clips, portrait, catalog, front floor registration, shadow and pins. Headless poses pass the sampled joint-budget, fixed-canvas, support, rigidity and attachment checks. The board height and exposed neck paint still need resolution. Native certification is pending. |
| 2. Art gate review and kit derivatives | Replayed the exact raw composite. The [review sheet](../../spec/art_identity/adoptions/vyraketh/front/review.png), [check values](../../spec/art_identity/adoptions/vyraketh/front/review.json) and [candidate entries](../../spec/art_identity/adoptions/vyraketh/front/candidate_entries.json) record the front, rear comparison, catalog copy and scaled portrait. The adopted-kit registry still uses staged legacy inventory rows while native certification and scaled-crop replay are pending. |
| 3. Native adoption script and dry run | `adopt_native.sh` runs native rest rebake, scoped density recording, shadow cache extraction, density check, portrait rebuild, pins, candidate records and the approved-content manifest test. Its headless rehearsal passed for the rig, shadow extraction and portrait verification. |
| 4. Typed arrays and lints | Typed arrays use declared temporaries, explicit appends and `assign`. The modified scripts passed the macOS headless checks. The art and UI identity gates passed and the rules-text ratchet retained its 16 existing hits. Windows runtime execution is pending. |

## Decisions and integration

1. The art gate processed the original and edit at `[132, 704, 312, 826]`
   with K=4 and effective reduction 4.8984375. Whole-paint registration uses
   six raw pixels per art pixel. The new 195 px silhouette corresponds to
   390 px at the sheet’s 2× conversion for a sheet ratio of 0.994898. The
   depth-4 board fits the 255 px logical rect to 236.079 screen pixels.
   The projected front is 180.531 px, ratio 0.460538. The existing 1.76
   catalog scale also drives the protected rear. The new front floor point
   is the average of the four painted soles at `(107.023681, 220.218653)`
   on the existing half-tile centre of the 2×2 footprint. The catalog’s
   14 px art offset stays in place. The spade’s ground witness is `(148, 244)`.
2. The fork is `feedback_seams_v03`, which the promotion record identifies
   as the source of today’s front and rear attachment layouts. The raw
   inputs and fang edit were copied byte-for-byte. Source segmentation
   reconstructed the registered bind image exactly. The density pipeline
   classified the front as `clean` at grid 0.72. The ember cracks stay in
   registered chest paint. The renderer needs to certify the assembled rest.
3. All 21 joint names and parent links are present. The four rigid paws,
   wing membranes, head, jaw and spade use single transforms. Skinned leg,
   socket, neck and tail regions use approved pixels. The new maw point
   `(46, 164)` is tracked by the head in the existing board source resolver.
   Software witness inspection identifies an exposed crown/neck join during
   head extension. The numeric seam audit establishes connected join
   witnesses and mesh orientation. Native contour review remains pending.
4. The case retains the 2.0 s idle and 0.90 s authoring crawl. Its 1.35 px
   bob, 48 px stride, 5.5 px lift and 66.667 px travel are scaled by
   `195/234`. The front uses 1.125 px bob, 40 px stride, 4.583 px lift,
   72% stance and 55.556 px authored travel per cycle. The existing live
   0.72 s distance clock drives the tile path. The front fits complete
   cycles to a tile with a measured 39.317 px travel per cycle in this
   fixture. Entry and loop-end claws return to bind. The existing attack,
   hit, death and arrival boundaries, reflection and reduced-motion paths
   remain. The maw proof records each action’s phase 0.55 source position.
   Cinderfall and Crownfire route through fire tile bursts. Cinder Maw uses
   the existing physical marks. Kindle keeps the meteor presentation and
   its existing source resolver.
5. The production rear PNGs, layout and shared catalog scale match drr-03.
   All 610 sampled rear poses matched the baseline sampler. Its native
   decoded-pixel comparison covers both reflections and remains pending.
   The source-alpha height ratio is `214/195 = 1.097436`.
6. The body effect remains under `held_until_new_painting`. The protected
   rear, body-effect entry, map emblem, encounter data, and Grimoire copy
   matched drr-03 bytes.
7. The catalog still copies the front rest byte-for-byte. The drr-01
   portrait builder frames the head, horns and jaw with focus `(72, 141)`
   and an 82 px nearest-neighbor source window for a 128 px output. The
   66 px painted head fills about 103 px of the output width.

### Surface audit

| Surface | Existing route with the staged front |
| --- | --- |
| Board, opening roar, movement preview/echo, facing, hit, reduced motion | Persistent cutout renderer and its directional rest. |
| Death and dissolve | Frozen directional pose and existing dissolve. |
| Board shadow | Vyraketh front-rest cache entry. |
| Health and intent, boss bar and actor obstruction | Front floor registration and rest-derived size. |
| Turn-order rail, landing strip, initiative forecast and defeat recap | Dedicated portrait. |
| Pre-battle lineup, inspection and pinned dossier | Live front and regenerated catalog still fallback. |
| Grimoire list and entry | Regenerated catalog still through the existing enemy art path. |
| Dragon spell source | New front muzzle on the head bone. The existing physical and fire tile effect routing is preserved. |
| Map boss node, legend, Chronicle and boss door | Existing separate emblem. |
| Section backdrop, battlefield Cinder Marks and reward | Existing independent art and board effects. |

### Art gate exceptions

| Check | Value | Band | Reason |
| --- | ---: | --- | --- |
| Front drawn height | 343.2 | 226–255 | The art-gate band describes one tile. Vyraketh has an approved 2×2 fight-size reference. This metric is registered alpha height × catalog scale. |
| Rear drawn height | 376.64 | 226–255 | The shipped rear stays at its original scale. |
| Rear consistency chroma delta | 0.098635 | ≤0.03 | The new front is paired with the earlier rear until the rear adoption. |

## Proof

The headless geometry checks measure posed transforms, painted mesh winding,
support, join proximity and bounds. The [software witnesses](../../output/drr06/software-poses.png)
show selected poses. The [neck witness crop](../../output/drr06/TODO_DESIGN_paint_neck_attachment.png)
shows the open visual issue. Screenshots, edit-save pixel parity and MovieWriter
audio require the native runs below.

```text
DRR06 SUPPORT max_plant_drift=0.000089 rigid_error=0.000000 blade_error=0.000000 walk_terminal_error=0.000015 min_contacts=2
DRR06 cinderfall front frames=67 budget=PASS tears=0
DRR06 crownfire front frames=67 budget=PASS tears=0
DRR06 death front frames=41 budget=PASS tears=0
DRR06 hit front frames=24 budget=PASS tears=0
DRR06 idle front frames=121 budget=PASS tears=0
DRR06 kindle front frames=67 budget=PASS tears=0
DRR06 maw front frames=52 budget=PASS tears=0
DRR06 roar front frames=116 budget=PASS tears=0
DRR06 walk front frames=55 budget=PASS tears=0
DRR06 REGISTRATION sheet_ratio=0.994898 projected_height=180.531px sheet_height=392px
DRR06 ANCHORS maw=26.621,173.690 kindle=46.000,158.167 crownfire=46.000,163.000 cinderfall=32.584,174.042 on_body=true
DRR06 SIZE front_height_ratio=0.460538 rear_vs_front=1.097436 FAIL
DRR06 REAR unchanged=true differing_frames=0
DRR06 FAIL clips=9
```

### Peak absolute local joint angles in degrees

| Joint | Budget | cinderfall | crownfire | death | hit | idle | kindle | maw | roar | walk |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `root` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `body` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `neck` | 18.33 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 18.27 | 0.00 |
| `head` | 6.88 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 6.88 | 0.00 |
| `jaw` | 24.64 | 24.64 | 12.56 | 0.00 | 0.00 | 0.00 | 17.12 | 20.63 | 16.04 | 0.00 |
| `wing_near` | 13.75 | 3.15 | 8.59 | 5.73 | 2.54 | 0.00 | 6.88 | 2.58 | 13.75 | 0.00 |
| `wing_far` | 13.18 | 3.15 | 8.59 | 5.73 | 2.54 | 0.00 | 6.88 | 2.58 | 13.18 | 0.00 |
| `tail` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `tail_tip` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `fore_far` | 90.00 | 1.38 | 1.27 | 9.11 | 1.96 | 0.00 | 1.38 | 0.69 | 3.05 | 14.26 |
| `bend_fore_far` | 90.00 | 0.49 | 0.44 | 3.62 | 0.61 | 0.00 | 0.49 | 0.81 | 0.29 | 20.00 |
| `claw_fore_far` | 90.00 | 0.97 | 0.94 | 6.98 | 2.53 | 0.00 | 0.93 | 1.25 | 2.61 | 40.14 |
| `fore_near` | 90.00 | 1.60 | 0.48 | 3.67 | 2.80 | 0.00 | 0.53 | 1.87 | 0.65 | 30.18 |
| `bend_fore_near` | 90.00 | 1.73 | 1.54 | 13.40 | 0.94 | 0.00 | 1.73 | 1.50 | 2.41 | 17.02 |
| `claw_fore_near` | 90.00 | 1.15 | 1.05 | 7.90 | 1.83 | 0.00 | 1.15 | 0.57 | 2.51 | 5.60 |
| `hind_near` | 90.00 | 2.96 | 1.33 | 9.20 | 4.97 | 0.00 | 1.33 | 2.72 | 1.40 | 39.72 |
| `bend_hind_near` | 90.00 | 0.46 | 0.15 | 0.32 | 0.84 | 0.00 | 0.15 | 0.03 | 0.20 | 3.76 |
| `claw_hind_near` | 90.00 | 2.47 | 1.18 | 11.22 | 4.17 | 0.00 | 1.33 | 2.73 | 1.19 | 26.88 |
| `hind_far` | 90.00 | 1.23 | 1.20 | 8.05 | 2.59 | 0.00 | 1.23 | 0.97 | 3.14 | 53.21 |
| `bend_hind_far` | 90.00 | 0.83 | 0.64 | 5.56 | 1.17 | 0.00 | 0.72 | 0.93 | 0.95 | 36.06 |
| `claw_hind_far` | 90.00 | 1.94 | 1.83 | 12.97 | 1.38 | 0.00 | 1.94 | 0.96 | 4.08 | 54.15 |

### Floor-contact spill

The report uses the depth-4 board’s 2×2 diamond, a 3 px inset, inverse
sampling of painted paw masks and the floor-resting tail underside. The
count is peak unique outside pixels across sampled frames and both reflections.
The [per-frame counts](../../output/drr06/final/footprint.json) include each reflection.

```text
DRR06 FOOTPRINT cinderfall front spill_px=0 worst=-@0
DRR06 FOOTPRINT crownfire front spill_px=0 worst=-@0
DRR06 FOOTPRINT death front spill_px=0 worst=-@0
DRR06 FOOTPRINT hit front spill_px=0 worst=-@0
DRR06 FOOTPRINT idle front spill_px=0 worst=-@0
DRR06 FOOTPRINT kindle front spill_px=0 worst=-@0
DRR06 FOOTPRINT maw front spill_px=0 worst=-@0
DRR06 FOOTPRINT roar front spill_px=0 worst=-@0
DRR06 FOOTPRINT walk front spill_px=0 worst=-@0
DRR06 FOOTPRINT cinderfall rear spill_px=123 worst=claw_hind_far@66
DRR06 FOOTPRINT crownfire rear spill_px=123 worst=claw_hind_far@66
DRR06 FOOTPRINT death rear spill_px=123 worst=claw_hind_far@40
DRR06 FOOTPRINT hit rear spill_px=123 worst=claw_hind_far@23
DRR06 FOOTPRINT idle rear spill_px=123 worst=claw_hind_far@120
DRR06 FOOTPRINT kindle rear spill_px=123 worst=claw_hind_far@66
DRR06 FOOTPRINT maw rear spill_px=123 worst=claw_hind_far@51
DRR06 FOOTPRINT roar rear spill_px=156 worst=claw_hind_far@115
DRR06 FOOTPRINT walk rear spill_px=458 worst=claw_hind_far@38
```

### Matched depth-4 encounter rehearsal

The verifier accepted The Cinder Crown room `4,0` containing Vyraketh and
a Cinder Droplet. Both comparison sides started from the same saved state.
Attack and reaction takes isolate the boss in that room. The capture driver
feeds Pass, card activation and tile clicks through the viewport.

| Take | drr-03 frames | drr-06 frames |
| --- | ---: | ---: |
| Roar | 114 | 114 |
| Idle | 240 | 240 |
| Front rest | 1 | 1 |
| Walk toward the camera | 23 | 23 |
| Cinder Maw | 70 | 70 |
| Kindle Ground | 88 | 88 |
| Crownfire | 82 | 82 |
| Cinderfall | 88 | 88 |
| Hit | 26 | 26 |
| Death | 87 | 87 |

`DRR06 MATCHED FIGHT RECEIPTS PASS takes=9` checks both state hashes, frame
counts and viewport properties for the nine animated takes.
`DRR06 LIVE WALK support_samples=23 max_plant_drift=0.000086` in the
branch take. `DRR06 SURFACES DRY RUN PASS (fight, pre_battle, grimoire, recap;
1920x1080; UI scale 100%)` verified the four entry points. The renderer
readbacks and audio tracks are pending. [Fixtures and matched take receipts](../../output/drr06/fight-rehearsal) · [Rest and surface receipts](../../output/drr06/rehearsal).

### Focused test results

| Check | Observed result |
| --- | --- |
| Protected inputs | `DRR06 PROTECTED PASS files=476 other_density_entries_identical=true`. [Log](../../output/drr06/protected.log) |
| Source and bind | `ART IDENTITY REPLAY: PASS` and `DRR06 REGISTERED BIND PIXELS PASS parts=25 meshes=10`. [Raw replay](../../output/drr06/source-replay-final.log) |
| Case validation | `"ok": true` and `"errors": []`. Both views have 21 joints. The front has 25 parts and ten meshes. [Log](../../output/drr06/headless-final.log) |
| Focused Godot | `DRR06 FOCUSED GODOT PASS failures=0` for actor presentation, dragon bosses, Vyraketh cutout and cutout render gates. The Vyraketh idle assertion covers the brief’s body-height ratio. [Log](../../output/drr06/focused-staged.log) |
| Editable case load | `CUTOUT_WORKFLOW_EDITABLE_CHECK: PASS (868 loaded pose samples; pixel parity requires native rendering)`. [Log](../../output/drr06/editable-final.log) |
| Cutout workflow test class | `Ran 16 tests in 13.765s` · `OK`. [Log](../../output/drr06/cutout-workflow.log) |
| Art identity lint | `Ran 111 tests in 85.335s` · `OK`. The first run recorded two strict inventory errors for the pending derivative rows. The pending kit now has an explicit filename separate from certified adoption kits. [First](../../output/drr06/art-identity.log) · [Final](../../output/drr06/art-identity-final.log) |
| UI identity lint | `Ran 25 tests in 60.934s` · `OK`. [Log](../../output/drr06/ui-identity.log) |
| Rules-text lint | `Ran 3 tests in 0.580s` · `OK` · `PASS: Rules text lint (16 existing hits)`. [Log](../../output/drr06/rules.log) |
| Art inventory | `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)` for staged legacy entries. [Log](../../output/drr06/gate-inventory.log) |
| Board density | `rest rebake needed: assets/units/vyraketh_cutout/front/rest.png: rest pixels changed since recorded rebake` and `rest rebake needed: assets/units/vyraketh_cutout/rear/rest.png: rig part pixels changed since recorded rebake`. Each rest record binds the combined part digest. The production rear bytes match drr-03. [Log](../../output/drr06/density-final.log) |
| Approved-content manifest | `Ran 1 test in 13.004s` · `OK`. [Log](../../output/drr06/approved-content-final.log) |
| Pins | `DRR06 APPROVED PINS PASS (inventory, digests, image bounds and sheets)`. [Log](../../output/drr06/pins-final.log) |
| Portraits | `TURN ORDER STILL PORTRAITS: PASS (6 identities + Unknown Presence; rail + landing strip; 30 processed frames)` and `TURN ORDER PORTRAITS SEMANTICS: FAIL` on both worktrees. The same five unrelated portrait pixel expectations and distinctness assertion fail in both. [Branch](../../output/drr06/turn-order.log) · [Baseline](../../output/drr06/turn-order-baseline.log) |
| Native adoption rehearsal | `DRR06 REST DRY RUN PASS views=1`, `DRR06 SHADOW STAGED REST PASS entries=1`, `DRR06 SHADOW DRY RUN PASS entries=1`, `DRR06 PORTRAIT VERIFY PASS focus=(72, 141)`, `DRR06 ADOPTION DRY RUN PASS (rig, shadow extraction and staged portrait)`. [Stage](../../output/drr06/shadow-stage.log) · [Rehearsal](../../output/drr06/adopt-dry.log) |
| Python default | `SELECTED MODULES: 23 of 59` · `Ran 196 tests in 99.036s` · `FAILED (failures=2)`. Both failures are program-suite runner timeouts. Its isolated retry printed `Ran 42 tests in 31.611s` · `OK`. The timing-cache write to shared Git metadata was denied. [Group](../../output/drr06/python-default.log) · [Retry](../../output/drr06/program-suite-runner-retry.log) · [Isolation audit](../../output/drr06/python-audit/isolation-audit.md) |

The retained Vyraketh asset probe targets its historical v01 layouts.
The roster gameplay and AoE probes require native renderer readback.
This unit’s native launcher covers the scoped real fight using viewport
input. The headless receipt covers action routing and the focused suites.

### Reproduce headless

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-06
drr06_base=/Users/borgerding/workspace/Labyrinth.worktrees/drr-03
tools/drr06/native.sh --dry-run "$drr06_base" "$PWD/output/drr06/rehearsal" rest_front
tools/drr06/native.sh --dry-run "$drr06_base" "$PWD/output/drr06/fight-rehearsal" roar idle walk_front maw kindle crownfire cinderfall hit death
tools/drr06/headless.sh "$drr06_base" "$PWD/output/drr06/final" "$PWD/output/drr06/rehearsal/branch/rest_front/take.json"
tools/drr06/adopt_native.sh --dry-run
python3 tools/godot_task_runner.py --task-id drr-06 --stream -- godot --headless --path . --script tools/cutout_pipeline/preview.gd -- --case "$PWD/experiments/cutouts/vyraketh/v04/cutout.json" --check-only
python3 tools/godot_task_runner.py --task-id drr-06 --stream -- godot --headless --path . --script tools/drr06/focused.gd
python3 tools/godot_task_runner.py --task-id drr-06 --stream -- godot --headless --path . --script tests/turn_order_portraits_probe.gd -- --semantics-only
python3 tools/godot_task_runner.py --task-id drr-06 --project "$drr06_base" --stream -- godot --headless --path "$drr06_base" --script tests/turn_order_portraits_probe.gd -- --semantics-only
python3 tools/art_identity_gate.py check --kit spec/art_identity/adoptions/vyraketh/front/kit.pending.json
python3 tools/art_identity_gate.py check --id vyraketh
OPENBLAS_NUM_THREADS=1 python3 tests/test_art_identity_gate.py
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
python3 tools/process_board_density.py --check --only vyraketh
python3 -m unittest tests.test_cutout_workflow.CutoutWorkflowTests
LABYRINTH_TASK_ID=drr-06 LABYRINTH_CEL_LOOK=off python3 -m unittest -v tests.test_approved_content_manifest
python3 tools/run_python_suite.py --shards 4 --audit-only --output-dir "$PWD/output/drr06/python-audit"
LABYRINTH_TASK_ID=drr-06 LABYRINTH_CEL_LOOK=off python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$PWD/output/drr06/python-default"
LABYRINTH_TASK_ID=drr-06 LABYRINTH_CEL_LOOK=off python3 -m unittest -v tests.test_program_suite_runner
```

### Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-06 && tools/drr06/adopt_native.sh "$PWD/output/drr06/adoption"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-06 && tools/drr06/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/drr-03 "$PWD/output/drr06/native"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-06 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-06 --run-id drr06-owner-inspection --manifest "$PWD/output/drr06/owner-inspection.json" --launch --scenario dragon --dragon-id vyraketh --dragon-depth 4 --dragon-case encounter
```

The launcher captures at 1920×1080 with UI scale 100%, `LABYRINTH_CEL_LOOK=all`
and MovieWriter audio. The baseline is on the left. Expected native paths
under `output/drr06/native` include:

- `{release,branch}/rest_front/rest_front_{1x,3x}.png` with the hero.
- `{release,branch}/surfaces/manifest.json` with the board and rail,
  pre-battle, Grimoire and recap images.
- `*_release_left_branch_right.mp4` for the nine animated takes, with audio.
- `*_contact_sheet_3x.png` and `editable-reel/contact-sheets/*_3x.png`.
- `rear_differences.json` for the decoded rear-frame comparison.
- `editable-reel/videos/cutout_review.mp4`, saved editable scenes and
  manifest for fixed bounds, timed playback and pixel parity.

The launcher runs these editable case renderer commands internally.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-06 && LABYRINTH_CEL_LOOK=all python3 tools/cutout_workflow.py render experiments/cutouts/vyraketh/v04 --task-id drr-06 --output "$PWD/output/drr06/native/editable-reel"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-06 && python3 tools/cutout_workflow.py verify-render experiments/cutouts/vyraketh/v04 --output "$PWD/output/drr06/native/editable-reel"
```

## Files changed

- `experiments/cutouts/vyraketh/v04/` stores the fork, registered source,
  ownership, meshes, front parts, sampler and inherited rear case.
- `assets/units/vyraketh_cutout/front.json` and `front/` stage the
  production front. `scripts/vyraketh_cutout/{motion,renderer}.gd` retarget
  the front. The Vyraketh front entry in `scripts/actor_presentation.gd`
  registers the new floor.
- `assets/art/enemies/vyraketh.png`, `assets/art/portraits/vyraketh.png`,
  and Vyraketh’s front entry in `assets/generated/unit_shadow_cache.res`.
- Vyraketh’s front density sources and records under
  `spec/assets/board_pixel_density/`, its asset pins in
  `tests/approved_asset_pins.json`, and the scaled-bob assertion in
  `tests/suites/vyraketh_cutout_suite.gd`.
- Vyraketh’s art identity inventory and pending kit in
  `spec/art_identity/`, and the dated staging section in
  `spec/vyraketh_cutout_runtime.md`.
- `tools/drr06/` holds the authoring, adoption, footprint and capture tools.

## Chosen defaults

- Proof uses 60 Hz sampling, a 0.001 source-px numeric tolerance, and a
  0.2 screen-px live support comparison tolerance. The 3 px footprint
  inset and three sole rows follow drr-05.
- The fixture is depth 4. Isolated take positions are boss `(4,3)`, hero
  `(4,7)` for front travel, `(4,6)` for spell takes and `(4,5)` for
  adjacent hit, death and bite. The off-camera-facing witness uses
  `(4,1)`. Quick Stab drives hit and death, with 1 HP for the latter.
- Scratch output is under `output/drr06`. The viewport proof driver uses
  a 10 s action-observation window.

## Design placeholders and open issues

- `TODO_DESIGN_front_board_scale`. The shared catalog scale binds both
  facings. The front needs a front-only board projection to reach the
  requested fight-size height while preserving the shipped rear.
- `TODO_DESIGN_paint_neck_attachment`. The forward head extension
  exposes the crown/neck join in the software witness. The approved
  view supplies no separate paint for the exposed side. [Crop](../../output/drr06/TODO_DESIGN_paint_neck_attachment.png)
- `TODO_DESIGN_front_walk_clock`. The editable cycle is 0.90 s. Live
  movement continues on the inherited clock with per-tile planted cycles.
- `TODO_DESIGN_maw_fx_routing`. The new maw anchor is available. The
  inherited physical and fire tile-effect routes retain their delivery.
- `TODO_DESIGN_portrait_derivative_registration`. Scaled portrait replay
  needs a supported art gate operation before the candidate kit rows can
  be certified.
- Native rest rebake, density recording, rear pixel parity, editable
  round-trip render, capture audio, board proof and sheet inspection
  remain pending with the design owner.

## Director decisions (2026-11-28)

- `front_board_scale`: keep the shared catalog scale for both facings; no front-only projection. The front's
  fight size goes to the owner with the in-game item, the same way as Zekarion (drr-07).
- `paint_neck_attachment`: judged in the native cel capture (`output/drr06/native-cel`). The crown/neck join holds in
  the maw and roar poses at fight size; no paint change.
- `front_walk_clock`: keep the inherited live clock with per-tile planted cycles, as drr-07.
- `maw_fx_routing`: keep the inherited physical and fire routes. Effect anchoring to the new maw comes with the dragon
  effect pass once the new back is in, front and back together.
- `portrait_derivative_registration`: deferred to drr-10, which certifies every new dragon front as a kit and moves
  the shared portrait builder to per-entry windows.

## Round 1

### Changes

1. The radius-2 override applies to Vyraketh’s front rig and matching catalog
   still. His turn-order portrait and legacy sheets use the inherited cel
   settings. The Grimoire loads an inherited-look alias baked from the same
   catalog source. The alias keeps the catalog source identity and falls back
   to the original asset when the cel cache is unavailable.
2. The native launcher builds each side from that checkout. Its release
   build prints the line below before invoking the baseline tool. Owner
   windowed capture is pending.

   ```text
   DRR06 NATIVE_BASELINE_CEL config=/Users/borgerding/workspace/Labyrinth.worktrees/drr-03/tools/cel_look.json
   ```

3. Cel settings validate the override container and each override entry
   before the builder checks or changes the cache. An invalid entry is
   dropped with one key-specific warning. The build and export checks
   share the same inherited settings.
4. The walk probe measures each planted sole in screen pixels against
   its first observed frame of stance. A take exits nonzero on zero
   support samples or drift over 0.2 px. Both sides retain their own
   walk sampler. Legacy layouts provide the rigid support pivot when a
   named sole is unavailable.

### Walk proof

Both sides ran headless with the same saved depth-4 encounter at 60 Hz.
The scratch negative controls remove support samples and inject 0.06 px
of additional drift per frame, respectively. Both controls exited 1.

```text
DRR06 WALK branch stances=19 max_stance_drift_px=0.000136 PASS
DRR06 WALK release stances=10 max_stance_drift_px=0.000136 PASS
DRR06 WALK no-samples stances=0 max_stance_drift_px=0.000000 FAIL
DRR06 WALK slow-drift stances=19 max_stance_drift_px=0.239990 FAIL
```

[Branch](../../output/drr06/round1/walk-branch.log) ·
[Release](../../output/drr06/round1/walk-release.log) ·
[Zero support](../../output/drr06/round1/walk-no-samples.log) ·
[Gradual drift](../../output/drr06/round1/walk-slow-drift.log)

### Files changed

- `tools/cel_look.py` validates overrides and bakes alias entries from
  their shared source.
- `tools/cel_look_inventory.py` scopes the front look and registers
  the Grimoire alias. `tools/cel_look_state.py` includes the alias’s
  actual source in cache verification.
- `scripts/grimoire_panel.gd` resolves Vyraketh’s inherited-look still.
- `tools/drr06/native.sh` uses each checkout’s builder and labels the
  takes. `tools/drr06/fight.gd` measures stance drift and fails invalid
  takes.
- `tools/drr06/result.md` records this round’s receipts.

### Focused checks

| Check | Observed result |
| --- | --- |
| `tools/drr01/focused.gd` through the Godot task runner | `DRR01 FOCUSED GODOT PASS failures=0`. [Log](../../output/drr06/round1/focused.log) |
| `python3 tests/test_art_identity_gate.py` | `Ran 111 tests in 135.958s` · `OK`. [Log](../../output/drr06/round1/art-identity.log) |
| `python3 -m unittest tests.test_approved_content_manifest` | `Ran 1 test in 13.756s` · `OK`. [Log](../../output/drr06/round1/approved-content.log) |
| Python default via `tools/run_python_suite.py --shards 4 --changed-since HEAD` | `SELECTED MODULES: 23 of 59` · `Ran 196 tests in 40.765s` · `OK`. [Log](../../output/drr06/round1/python-default.log) |
| `python3 tests/test_ui_identity_lint.py` | `Ran 25 tests in 36.588s` · `OK`. [Log](../../output/drr06/round1/ui-identity.log) |

### Malformed override proof

The headless builder ran from a throwaway copy of the cache and a separate
JSON file for each invalid value. The null case rebuilt the full 3,092-entry
manifest. Each later case resolved to the same inherited settings and kept
that manifest current. Every case emitted one warning naming `vyraketh/front`.
All 3,091 shared variants in the inherited cache matched the same-source
baseline bytes.

```text
DRR06 CEL_BAD null inherited PASS
DRR06 CEL_BAD string inherited PASS
DRR06 CEL_BAD radius-0 inherited PASS
DRR06 CEL_BAD radius-negative inherited PASS
DRR06 CEL_BAD radius-fractional inherited PASS
DRR06 CEL_INHERITED bytes_match=3091 manifest=3092
```

[Malformed-config proof](../../output/drr06/round1/cel-malformed.log)

### Cel scope proof

The drr-03 builder at `c4cf6836a` and the branch builder baked the same
branch sources to separate scratch directories. The comparison checked
the common variants’ encoded bytes. The extra Grimoire alias exactly
reproduced the baseline bake of the shared catalog still.

```text
DRR06 CEL_SCOPE portrait changed_px=0 front_rest changed_px=14579
DRR06 CEL_OTHERS changed=0
DRR06 CEL_GRIMOIRE default_still byte_identical=true sources=3091
DRR06 CEL_GRIMOIRE runtime_default_still PASS
```

The headless Grimoire probe booted with the complete branch cache and
loaded the inherited still through the production entry icon.
[Cel comparison](../../output/drr06/round1/cel-compare.log) ·
[Grimoire runtime proof](../../output/drr06/round1/grimoire-cel-final.log)

### Owner native comparison

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-06 && tools/drr06/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/drr-03 "$PWD/output/drr06/native-round1"
```
