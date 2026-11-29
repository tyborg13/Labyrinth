# drr-13 · Tharokh rear adoption

The approved rear is staged in the editable v04 case and on the production
rig. All changes are uncommitted. This report covers the authoring bake and
a headless rehearsal of the depth-8 encounter. The director's native rebake,
fight capture and visual judgment are pending.

## Requirements

| Requirement | Result |
| --- | --- |
| 1. Implement and promote decisions 1–8 | The rear rig, editable case, rest, rear registration, capsule, shadow cache and grit entry are installed. Nine authored clips passed the sampled geometry checks. Directional texture-shadow routing remains a shared-code limitation described below. |
| 2. Art gate | The [review sheet](../../spec/art_identity/adoptions/tharokh/rear/review.png) compares the new rear with the production front at 1.78. [Review data](../../spec/art_identity/adoptions/tharokh/rear/review.json) records every value and limit, including failures and rear consistency. [Candidate kit entry](../../spec/art_identity/adoptions/tharokh/rear/candidate_entries.json) awaits the final native rest and dated judgment. |
| 3. Native adoption | [adopt_native.sh](adopt_native.sh) verifies and installs the rear bake, records density, refreshes the rear shadow entry, checks density, re-pins, runs the packaged manifest test and refreshes the sheet. The headless rehearsal loaded the rear rig, extracted its shadow and passed the staged manifest once. |
| 4. Typed arrays and lints | No new untyped assignments to `Array[T]`. The UI and rules-text lints passed. The art-identity suite reproduced two tests that fail on drr-12 because existing dragon-front entries require dated judge verdicts. The staged rear inventory check passed. Windows execution remains unverified. |

## Decisions and surfaces

1. The registered painting is 187×171 source pixels. The front is 199×171, so both are 304.38 art pixels high at scale 1.78. The rear anchor is the measured four-paw centroid at `(133.954401, 192.001113)`. Its projected floor is the same 2×2 footprint centre. The approved rear pose places the spire peak 117.001113 source px above that anchor, compared with 144.731668 for the front. The wrapped mace extends below the contacts. The ±3% check uses the entire drawn silhouette as specified. Every required sample has zero outside paw pixels in the 3 px inset. The tail counts are reported separately.
2. The raw SHA-256 is `81c192ae18751918bfcfec8f798ccb5aaee656cc2cbcbdfd01f51419881e3dea`. One key, BOX reduction and gate palette match produced exactly the director's preview. One whole-painting nearest-neighbor registration matches front height. The untreated ownership reconstructs the registered RGBA exactly. The rear density rule measured 0.130036 orphan share and selected native `clean` at grid 0.79. The provisional rest composites those treated parts at bind pose. The native step checks the complete alpha against the registered source.
3. The approved visible orientation is preserved. The head and horns point upper-right and the tail wraps down-left. The near and far limbs are projected on opposite sides of the inherited walk order and strike. No per-foot flips or image warps are applied.
4. There are 20 joints, four sole landmarks, 22 parts and seven meshes. The skull and both horns, wings, claws and mace are rigid. The torso owns both spires and the amber crack. The rear tail base follows the rump while the mesh spans to the fixed mace. The four projected legs and neck use skinned blends. Sockets reuse pixels from the same registered painting beneath their original resting covers. Geometry checks cover all sampled painted triangles, attachment adjacency, bend side and joint budgets. Final native frames remain the visual seam and exposed-cut check.
5. All nine authored durations and clip names carry forward. The 2.4 s idle holds the legs and resting tail. The 1.12 s authored walk uses the front's 76% support windows on the opposite projected sides. Live tile travel fits whole cycles using the inherited combat clock. The far-side strike uses a measured rear/front fore-chain reach ratio of 0.694746. The claw contact is still 0.42. The rear breath muzzle is `(185, 114)` in registered source pixels and follows the rigid head. The authored breath release is still 0.30. Reduced motion selects the directional rest. Live opening roar remains front-facing. The rear roar is included in the editable reel.
6. The rear ground capsule runs from `(186.221311, 169.336066)` to `(67.322222, 214.033333)` with half-width 22.694817 and alpha 0.62. The shared per-rig root transform reflects and moves it with the actor. The cache updates one entry and preserves the other 66 decoded entries and source hashes.
7. The Tharokh FX object moved unchanged into `dragons`. Grit uses the existing per-view lower-edge pools and rig transforms. Reduced motion suppresses particles, and death retains the existing FX shutdown. `TODO_DESIGN_tharokh_fx_key` is reserved for a future approved rear glow. The approved entry has glow disabled.
8. Directional surfaces are listed below.

| Surface | Production route |
| --- | --- |
| Combat board and retained actor layers | Active facing selects the new production rear rig for idle, travel, attacks and reactions. Movement previews and the display composite use that actor texture. |
| Reduced motion | The directional rig uses the new rear rest pose. |
| Ground shadow | The ground-contact capsule uses the new rear paws. The rear texture shadow cache is rebuilt from the new rear rest. The shared combat-board textured shadow currently selects the neutral front rest through `_unit_hud_anchor_texture`. A facing-specific textured shadow would require a change to the shared shadow routing excluded by this brief. |
| Death dissolve | The death reaction retains the last facing and uses the same persistent rig texture. A rear death therefore uses the new parts. |
| HUD clearance and rest dimensions | The board can use the rear height and floor anchor from the per-rig profile. The named portrait, catalog still, Grimoire and map emblem remain front-derived. |

## Art-identity exceptions

| View and check | Value | Band | Reason |
| --- | ---: | ---: | --- |
| Front height | 304.38 | 226–255 | The approved front at 1.78 already exceeds the standard large-height band. |
| Rear height | 304.38 | 226–255 | The brief requires the rear to match the approved front at 1.78. |
| Front edge light share | 0.072300 | ≤0.06 | Pale horn and claw outline pixels are part of the approved front. |
| Rear edge light share | 0.086874 | ≤0.06 | Horns, spires and claws retain their approved silhouette pixels. |
| Rear consistency, chroma delta | 0.000944 | ≤0.03 | PASS |
| Rear consistency, value delta | 0.000841 | ≤0.03 | PASS |

The sheet is staged against the treated bind composite. The adoption script
regenerates it from the certified native rest. The candidate keeps the
`TODO_DESIGN_judge_tharokh_rear` marker until the director supplies a dated
verdict bound to that sheet.

## Headless geometry

[Godot sample log](../../output/drr13/sample.log) ·
[Audit log](../../output/drr13/audit.log) ·
[Every frame and joint](../../output/drr13/audit.json) ·
[Paint ownership](../../output/drr13/ownership.png)

```text
DRR13 SUPPORT max_plant_drift=0.000060 rigid_error=0.000000 mace_error=0.000015 walk_terminal_error=0.000000 min_contacts=3
DRR13 FOOTPRINT rear brace frames=49 outside_px=0 worst=-@0 PASS
DRR13 TAIL rear brace outside_px=29596
DRR13 FOOTPRINT rear breath frames=67 outside_px=0 worst=-@0 PASS
DRR13 TAIL rear breath outside_px=40468
DRR13 FOOTPRINT rear claw frames=64 outside_px=0 worst=-@0 PASS
DRR13 TAIL rear claw outside_px=38656
DRR13 FOOTPRINT rear death frames=41 outside_px=0 worst=-@0 EXEMPT
DRR13 TAIL rear death outside_px=24764
DRR13 FOOTPRINT rear faultline frames=67 outside_px=0 worst=-@0 PASS
DRR13 TAIL rear faultline outside_px=40468
DRR13 FOOTPRINT rear hit frames=24 outside_px=0 worst=-@0 PASS
DRR13 TAIL rear hit outside_px=14496
DRR13 FOOTPRINT rear idle frames=145 outside_px=0 worst=-@0 PASS
DRR13 TAIL rear idle outside_px=87580
DRR13 FOOTPRINT rear rest frames=2 outside_px=0 worst=-@0 PASS
DRR13 TAIL rear rest outside_px=1208
DRR13 FOOTPRINT rear roar frames=116 outside_px=0 worst=-@0 PASS
DRR13 TAIL rear roar outside_px=70064
DRR13 FOOTPRINT rear walk frames=69 outside_px=93 worst=claw_fore_near@49 EXEMPT
DRR13 TAIL rear walk outside_px=41758
DRR13 brace rear frames=49 budget=PASS tears=0
DRR13 breath rear frames=67 budget=PASS tears=0
DRR13 claw rear frames=64 budget=PASS tears=0
DRR13 death rear frames=41 budget=PASS tears=0
DRR13 faultline rear frames=67 budget=PASS tears=0
DRR13 hit rear frames=24 budget=PASS tears=0
DRR13 idle rear frames=145 budget=PASS tears=0
DRR13 rest rear frames=2 budget=PASS tears=0
DRR13 roar rear frames=116 budget=PASS tears=0
DRR13 walk rear frames=69 budget=PASS tears=0
DRR13 SIZE rear_vs_front=1.000000 PASS
DRR13 FRONT unchanged=true differing_frames=0
DRR13 OTHERS unchanged=true
DRR13 PASS clips=9
```

### Maximum local joint rotation in degrees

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
| `upper_fore_near` | 90.00 | 5.80 | 4.40 | 7.33 | 16.15 | 5.80 | 5.82 | 0.00 | 3.57 | 32.33 |
| `lower_fore_near` | 90.00 | 25.96 | 14.81 | 9.48 | 63.58 | 25.96 | 9.94 | 0.00 | 10.73 | 22.96 |
| `claw_fore_near` | 90.00 | 22.69 | 12.48 | 11.76 | 51.99 | 22.69 | 4.45 | 0.00 | 6.11 | 42.14 |
| `upper_fore_far` | 90.00 | 3.13 | 3.53 | 25.43 | 8.23 | 10.71 | 4.20 | 0.00 | 2.54 | 26.79 |
| `lower_fore_far` | 90.00 | 9.44 | 5.32 | 59.65 | 28.43 | 27.43 | 4.26 | 0.00 | 3.77 | 7.32 |
| `claw_fore_far` | 90.00 | 7.08 | 3.73 | 67.10 | 27.33 | 23.25 | 0.02 | 0.00 | 1.18 | 16.14 |
| `upper_hind_near` | 90.00 | 4.53 | 2.67 | 4.15 | 11.54 | 4.53 | 3.66 | 0.00 | 3.67 | 19.95 |
| `lower_hind_near` | 90.00 | 8.51 | 5.00 | 2.21 | 21.67 | 8.51 | 3.62 | 0.00 | 5.41 | 11.93 |
| `claw_hind_near` | 90.00 | 4.26 | 2.41 | 5.16 | 12.50 | 4.26 | 0.05 | 0.00 | 1.67 | 8.20 |
| `upper_hind_far` | 90.00 | 1.47 | 2.89 | 6.49 | 3.87 | 3.01 | 2.17 | 0.00 | 0.91 | 50.05 |
| `lower_hind_far` | 90.00 | 3.93 | 2.20 | 2.71 | 12.31 | 3.93 | 2.61 | 0.00 | 2.44 | 19.72 |
| `claw_hind_far` | 90.00 | 5.37 | 3.06 | 4.75 | 15.44 | 5.37 | 0.31 | 0.00 | 2.53 | 55.09 |

## Encounter rehearsal

The verified fixture uses depth 8, room `8,0`. Both releases use the same
initial and proof-adjusted state hashes for each take. The movement and
attacks use viewport events. A separate board take submits the authored
brace presentation because the current Stonewake resolver uses an area
attack and selects `claw`. The presentation-only brace take does not
simulate a terrain result. The front-only live opening roar policy remains
inherited.

[Encounter manifest](../../output/drr13/fight-dry/fixture.json) ·
[Rehearsal log](../../output/drr13/fight-dry.log) ·
[One- and two-tile receipts](../../output/drr13/stride/take.json)

```text
DRR13 FIGHT DRY RUN rest_front facing=front frames=1 grit_frames=0
DRR09 FIGHT tharokh DRY RUN rest_front PASS frames=1
DRR13 FIGHT DRY RUN rest_back facing=rear frames=1 grit_frames=0
DRR09 FIGHT tharokh DRY RUN rest_back PASS frames=1
DRR13 FIGHT DRY RUN idle_front facing=front frames=240 grit_frames=170
DRR09 FIGHT tharokh DRY RUN idle_front PASS frames=240
DRR13 FIGHT DRY RUN idle_rear facing=rear frames=240 grit_frames=173
DRR09 FIGHT tharokh DRY RUN idle_rear PASS frames=240
DRR13 LIVE WALK rear frames=12 max_plant_drift_px=0.000126
DRR13 FIGHT DRY RUN walk_rear facing=rear frames=12 grit_frames=2
DRR09 FIGHT tharokh DRY RUN walk_rear PASS frames=12
DRR13 TURN front,rear,front PASS
DRR09 FIGHT tharokh DRY RUN turn PASS frames=170
DRR13 FIGHT DRY RUN claw facing=rear frames=86 grit_frames=86
DRR09 FIGHT tharokh DRY RUN claw PASS frames=86
DRR13 FIGHT DRY RUN brace facing=rear frames=48 grit_frames=30
DRR09 FIGHT tharokh DRY RUN brace PASS frames=48
DRR13 FIGHT DRY RUN breath facing=rear frames=89 grit_frames=89
DRR09 FIGHT tharokh DRY RUN breath PASS frames=89
DRR13 FIGHT DRY RUN stonewake facing=rear frames=84 grit_frames=70
DRR09 FIGHT tharokh DRY RUN stonewake PASS frames=84
DRR13 FIGHT DRY RUN faultline facing=rear frames=86 grit_frames=86
DRR09 FIGHT tharokh DRY RUN faultline PASS frames=86
DRR13 FIGHT DRY RUN hit facing=rear frames=26 grit_frames=26
DRR09 FIGHT tharokh DRY RUN hit PASS frames=26
DRR13 FIGHT DRY RUN death facing=rear frames=87 grit_frames=0
DRR09 FIGHT tharokh DRY RUN death PASS frames=87
DRR09 STRIDE tharokh rear tiles=1 max_plant_slide_px=0.000126 idle_bind=PASS PASS
DRR09 STRIDE tharokh rear tiles=2 max_plant_slide_px=0.000136 idle_bind=PASS PASS
DRR09 FIGHT tharokh DRY RUN walk_rear PASS frames=35
```

## Focused checks

| Check | Observed result |
| --- | --- |
| [Gate process and replay](../../output/drr13/build.log) | `ART IDENTITY REPLAY: PASS`. Processed preview pixels match the director copy. `DRR13 BUILD rear height=171 joints=20 meshes=7 exact_ownership=true`. |
| [Case validation](../../output/drr13/validate.log) | `"ok": true`, `"errors": []`. Rear has 1,959 vertices. |
| [Editable scene and sample reload](../../output/drr13/editable-check.log) | `CUTOUT_WORKFLOW_EDITABLE_CHECK: PASS (804 loaded pose samples; pixel parity requires native rendering)` |
| [Cutout workflow focused class](../../output/drr13/workflow-tests.log) | `Ran 16 tests in 3.430s`, `OK` |
| [Focused Godot suites](../../output/drr13/focused.log) | `DRR13 FOCUSED GODOT FAIL checks=2927 failures=1`. The existing Zekarion pace assertion reported `zekarion travels within the player-baseline pace band`. Its renderer, scale, test and player baseline inputs match drr-12. |
| [Cutout, dragon attachment, enemy roster, density and front parity probe parsing](../../output/drr13/parser.log) | The eight scripts listed below completed `--check-only` with exit 0. The existing gameplay probes use OS pointer warps and native texture readback. The drr-13 encounter rehearsal exercises the affected actor with viewport input. |
| [Dragon body FX](../../output/drr13/body-fx/witness.log) | `DFX-03 MAP CAPTURE: PASS`, `DFX-03 REGRESSION: 2880 frames byte-identical`, `DFX-03 WITNESS: PASS`. The deterministic maps compare two local captures of the three unchanged legacy profiles. Tharokh's existing source tests counted 248 front and 184 rear lower-edge anchors. Live means were 19.871 in both views against 19.800 expected. |
| [Density check](../../output/drr13/density.log) | The rear rest awaits native rebake. The whole-rig digest changes when its rear parts change, so the front rest record also awaits re-recording. No paint or calibration errors were emitted. |
| [Rear cache and parity](../../output/drr13/shadow-parity.log) | `DRR13 SHADOW REAR UPDATED PASS entries=1`, `DRR13 SHADOW ROWS unchanged_except_rear=true rows=67` |
| [Rear inventory](../../output/drr13/art-inventory.log) | `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)` for the staged rear row. |
| [Art identity lint](../../output/drr13/art-lint.log) | `Ran 112 tests in 212.858s`, `FAILED (failures=2)`. The failures are `test_certified_zekarion_rejects_tampered_evidence` and `test_committed_registry_has_no_pending_warnings_even_in_strict_mode`. [The same two tests on drr-12](../../output/drr13/art-lint-baseline.log) printed `Ran 2 tests in 32.218s`, `FAILED (failures=2)`. Both registry runs reported five missing existing front verdicts. |
| [UI identity lint](../../output/drr13/ui-lint.log) | `Ran 25 tests in 22.357s`, `OK` |
| [Rules-text lint](../../output/drr13/rules-lint.log) | `Ran 3 tests in 0.481s`, `OK`, `PASS: Rules text lint (16 existing hits)` |
| [Native adoption rehearsal](../../output/drr13/adopt-dry.log) | `DRR13 REST DRY RUN PASS views=1`, `DRR13 SHADOW DRY RUN PASS entries=1`, `Ran 1 test in 34.600s`, `OK`, `DRR13 ADOPTION DRY RUN PASS (rear rig, cache extraction and staged pins)`. |
| [Python default group](../../output/drr13/python-default.log) | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 118.273s`, `FAILED (failures=3)`. The package helper exceeded its 30-second deadline, the cancellation test reported `Child did not start`, and the tracked-only sidecar check could not see the new `.gdignore` for the three director PNGs. The timing cache write to Git metadata was denied. |
| [Sidecar inventory with new files included](../../output/drr13/sidecar-inventory.log) | `DRR13 TRACKED-PLUS-NEW GODOT SIDECARS PASS` |
| [Packaged manifest isolated retry](../../output/drr13/pack-final.log) | `Ran 1 test in 40.782s`, `OK`. The preceding retry printed `error: command timed out after 30 seconds.` |
| [Cancellation retry](../../output/drr13/runner-retry.log) | `Ran 1 test in 5.129s`, `FAILED (failures=1)`, `Child did not start` |

```text
rest rebake needed: assets/units/tharokh_cutout/front/rest.png: rig part pixels changed since recorded rebake
rest rebake needed: assets/units/tharokh_cutout/rear/rest.png: rest pixels changed since recorded rebake
```

## Commands used for headless proof

Run from the drr-13 worktree. Logs and receipts are under `output/drr13/`.

```sh
export LABYRINTH_TASK_ID=drr-13 PYTHONDONTWRITEBYTECODE=1
r="$PWD/output/drr13"
mkdir -p "$r"
python3 tools/drr13/build.py
python3 tools/drr13/stage.py stage
python3 tools/drr13/stage.py repin
python3 tools/godot_task_runner.py --task-id drr-13 --stream -- godot --headless --path . --script tools/drr13/shadow.gd
python3 tools/cutout_workflow.py validate experiments/cutouts/tharokh/v04
python3 tools/godot_task_runner.py --task-id drr-13 --stream -- godot --headless --path . --script tools/cutout_pipeline/preview.gd -- --case "$PWD/experiments/cutouts/tharokh/v04/cutout.json" --check-only
git show 82eaf1b89:scripts/tharokh_cutout/motion.gd > "$r/baseline_motion.gd"
python3 tools/godot_task_runner.py --task-id drr-13 --stream -- godot --headless --path . --script tools/drr13/sample.gd -- "$r/poses.json" res://output/drr13/baseline_motion.gd
python3 tools/inspection_fixture.py --task-id drr-13 --run-id drr13-encounter --manifest "$r/fixture.json" --scenario dragon --dragon-id tharokh --dragon-depth 8 --dragon-case encounter > "$r/fixture.log" 2>&1
save=$(python3 tools/drr13/finalize.py fixture "$r")
mkdir -p "$r/geometry"
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-13 --stream -- godot --headless --fixed-fps 60 --path . --script tools/drr09/fight.gd -- --dry-run --fixture "$save" --dragon tharokh --take geometry --take-result "$r/geometry/take.json" --geometry
python3 tools/drr13/audit.py
tools/drr13/native.sh --dry-run "$r/fight-dry"
save=$(python3 tools/drr13/finalize.py fixture "$r/fight-dry")
mkdir -p "$r/stride"
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-13 --stream -- godot --headless --fixed-fps 60 --path . --script tools/drr13/fight.gd -- --dry-run --stride-check --dragon tharokh --take walk_rear --fixture "$save" --take-result "$r/stride/take.json"
tools/drr13/adopt_native.sh --dry-run
python3 tools/godot_task_runner.py --task-id drr-13 --stream -- godot --headless --path . --script tools/drr13/focused.gd
for p in tests/tharokh_cutout_asset_probe.gd tests/tharokh_cutout_gameplay_probe.gd tests/dragon_attachment_asset_probe.gd tests/enemy_cutout_roster_gameplay_probe.gd tests/enemy_cutout_roster_aoe_probe.gd tests/board_density_probe.gd tests/dragon_shadow_visible_source_probe.gd tools/drr13/front_frames.gd; do
    python3 tools/godot_task_runner.py --task-id drr-13 --stream -- godot --headless --path . --check-only --script "$p"
done
mkdir -p "$r/body-fx"
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-13 --stream -- godot --headless --path . --script tools/dfx03/regression.gd -- "$r/body-fx/legacy.cells"
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-13 --stream -- godot --headless --path . --script tools/dfx03/witness.gd -- "$r/body-fx" "$r/body-fx/legacy.cells"
python3 tools/process_board_density.py --check --only tharokh
python3 tools/art_identity_gate.py check --id assets/units/tharokh_cutout/rear/rest.png --strict
python3 -m unittest -v tests.test_cutout_workflow.CutoutWorkflowTests
python3 -m unittest -v tests.test_approved_content_manifest
python3 -m unittest -v tests.test_godot_task_runner.GodotTaskRunnerTests.test_killing_runner_mid_godot_test_leaves_no_godot_child
python3 tests/test_art_identity_gate.py
python3 ../drr-12/tests/test_art_identity_gate.py GateTests.test_certified_zekarion_rejects_tampered_evidence GateTests.test_committed_registry_has_no_pending_warnings_even_in_strict_mode
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$r/python-default"
```

## Proof for the design owner

Native capture requires the macOS window server. Run the adoption before the
paired capture. The launcher verifies drr-12 at `82eaf1b89` and uses a single
depth-8 encounter with per-take state parity. It records renderer video and
audio at 1920×1080 and 100% UI scale with `LABYRINTH_CEL_LOOK=all`.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-13 && tools/drr13/adopt_native.sh "$PWD/output/drr13/adoption"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-13 && tools/drr13/native.sh ../drr-12 "$PWD/output/drr13/native"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-13 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-13 --run-id drr13-owner-encounter --manifest "$PWD/output/drr13/owner-encounter.json" --scenario dragon --dragon-id tharokh --dragon-depth 8 --dragon-case encounter --launch
```

The launcher also runs the native case render and replay verification.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-13 && LABYRINTH_CEL_LOOK=all python3 tools/cutout_workflow.py render experiments/cutouts/tharokh/v04 --task-id drr-13 --output "$PWD/output/drr13/editable-reel"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-13 && python3 tools/cutout_workflow.py verify-render experiments/cutouts/tharokh/v04 --output "$PWD/output/drr13/editable-reel"
```

Expected outputs are the [rear bake manifest](../../output/drr13/adoption/rests.json),
[paired board capture directory](../../output/drr13/native/),
1× and 3× rest sheets, paired clips with audio, raw front pixel receipts,
and [rear clip sheets](../../output/drr13/native/editable-reel/rear-contact-sheets/).
The top rest row is the front and the bottom row is the rear. All paired
sheets and movies place drr-12 on the left. The editable 3× rear contact
strips show preparation, contact, recovery and deepest bend in that order.
The contract validates raw mirrored and unmirrored front frames separately
from the live front, where the brief enables grit.

## Chosen defaults

- The depth-8 fixture follows drr-02. Position, isolated hand, enemy schedule and HP adjustments are proof-only fields in `fight.gd` or the inherited capture fixture. The two turn destinations are `(4,5)` and `(3,5)`.
- The headless audit uses a minimum 60 Hz sample rate and the existing one-texel join tolerance. The proof uses the depth-8 board camera as mounted by the fixture.
- The turn witness holds 24 frames at the start and 36 after each movement. The renderer launchers inherit the 60 Hz MovieWriter clock and use 120- and 180-second capture windows. Crop enlargement is 3× nearest-neighbor.

## Files changed

- Editable case `experiments/cutouts/tharokh/v04/`, including `cutout.json`, rear-only sampler additions in `motion.gd`, `layouts/rear_v04.json`, `recipes/rear_v04_skin.json`, `source/rear_v04_registered.png`, `source/rear_v04_ownership.json` and `assets/rear_v04/*.png`.
- Production `assets/units/tharokh_cutout/rear.json` and `rear/` PNGs and new import sidecars, `scripts/tharokh_cutout/motion.gd`, `scripts/tharokh_cutout/renderer.gd`, the two rear fields in `scripts/actor_presentation.gd`, and `data/dragon_body_fx.json`.
- `assets/generated/unit_shadow_cache.res`, the Tharokh rear rows in `spec/assets/board_pixel_density/{registry.json,outputs.json,report.md}`, the matching rear source PNGs and sidecars, and the rear filenames and registration in `tests/approved_asset_pins.json`.
- `spec/art_identity/registry.json`, the new `spec/art_identity/adoptions/tharokh/rear/` kit, raw, processing and review records, and the dated section in `spec/tharokh_cutout_runtime.md`.
- `tools/drr13/` build, registration, promotion, audit, rebake, focused and capture tools, contracts, script UIDs, and report. The new `ref/.gdignore` covers the three protected reference PNGs without editing them.

## Open issues

- The director's native bake, captures and dated art judgment remain pending.
- `TODO_DESIGN_judge_tharokh_rear` in the candidate entry records the pending judgment. `TODO_DESIGN_tharokh_fx_key` is only relevant if a future approved glow is requested. The staged effect is particle-only.
- The shared textured-shadow routing, stale density rest bindings and inherited focused/default failures are documented above. No missing donor crop remained in the final sampled mesh audit.
