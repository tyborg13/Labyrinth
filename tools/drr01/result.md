# drr-01 implementation report

The v03 case and both live production rigs use the approved paintings. The
native rest bakes, shadow cache refresh, art-identity certification and A/V
capture remain open. This worktree has no macOS window-server access. All
changes are uncommitted.

## Acceptance

| Brief requirement | Result |
| --- | --- |
| **1. Implement decisions 1–7 and promote the case** | Forked `feedback_v02` via `cutout_workflow.py fork`. Staged all 43 rig parts, the two production layouts, the Iskaldra sampler, the floor and action envelope records, the density sources, the Iskaldra glow key and the staged asset pins. Native bakes and the shadow cache refresh are pending. |
| **2. Art gate review sheets, metrics and exceptions** | [Front review sheet](../../spec/art_identity/adoptions/iskaldra/front/review.png), [rear review sheet](../../spec/art_identity/adoptions/iskaldra/rear/review.png), [every metric and exception](../../spec/art_identity/adoptions/iskaldra/review.json). The sheets cover the candidate source registration, native-size board layout and cel treatment. The measured draw heights exceed the normal large-creature band at the specified boss scale. Front `edge_light_share` is 0.068060 against a 0.060000 limit. The exception records retain those failures and link them to the protected paint and specified scale. Rear chroma and value deltas pass. The shipped rest registry continues to bind the legacy rests until native adoption. |
| **3. Native adoption script** | [adopt_native.sh](adopt_native.sh) captures both production rests through the renderer, checks their alpha against the registered paint, records density, refreshes Iskaldra's front shadow cache entry, checks density, re-pins Iskaldra and runs `tests.test_approved_content_manifest`. The headless rehearsal loaded both production rigs and exercised the shadow extractor. |
| **4. Windows arrays and identity lints** | New GDScript keeps typed arrays explicit. Godot 4.6.1 parsed and exercised the scripts in headless probes. The art-identity lint and UI-identity ratchet passed. Windows execution is pending. |

### Decisions 1–7

1. **Size and placement.** Production uses the existing 2×2 footprint and 1.78
   draw scale. The support midpoint uses both hind soles in each view. The four
   painted floor contacts have separate landmarks. The new alpha bounds measure
   224 px front and 230 px rear. Measured heights above the support midpoint are
   192.000 and 190.229 px. The approved sheet's edited Iskaldra cell is 275
   screen pixels high and contains no hero. The reference hero-relative height
   is unresolved.
2. **Pixels.** The gate performed the green key and BOX density reduction.
   The rear's full painting was fitted with a single nearest-neighbor
   registration. The board density tool calibrated both untouched registrations
   and processed all 43 parts. The native bakes are pending.
3. **True turn.** The rear uses the approved 180° paint-over. Its near
   foreclaw and hind leg represent the front far side, with the inverse mapping
   on its far side. Foot paint retains its distinct orientation in each view.
4. **Rig.** Both views keep all 17 joint IDs and four skinned meshes. The
   explicit ownership reproduces the registered source byte for byte at bind.
   Concealed sockets and hip-fill parts use pixels from their own painting.
   The rear far cuff uses a broader blend across the painted join. Both knee
   chains retain their signed bend and rigid paw basis through the clips.
5. **Motion.** The case carries all nine clips, including roar, hit and death.
   The coordinated 2.0 s idle bob scales by 224/239 from the baseline painted
   height. The audited walk starts and stops on the bind contacts and cancels
   root travel for planted soles. The editable walk lasts 0.8 s per cycle.
   Runtime keeps the existing board velocity while fitting an integer number
   of cycles to a segment. The authored maw socket follows the registered head
   with the existing launch phase. The live effect, result and dissolve clocks
   continue through their existing callers.
6. **Body effect.** The Iskaldra entry uses hue 0.50–0.58, saturation 0.35+
   and value 0.70+. dfx-03 binds keyed glints and upper-edge motes to the new
   part and mesh surfaces. Its reduced-motion path uses steady glints and
   clears its moving particles. The dfx-03 Iskaldra rehearsal exercised both
   settings.
7. **Surfaces.** The routing audit below separates rig consumers from dedicated
   catalog and encounter artwork.

### Surface audit

| Surface | Source and status |
| --- | --- |
| Board, all four directions, including reduced motion | New front/rear layouts and persistent live rig textures. Existing action and reflection rules select the view. |
| Board movement echoes and retained passes | The same persistent actor texture. |
| HUD and occlusion bounds | The live view's Iskaldra support and painted-height profile, with the measured action envelope for room fit. |
| Shadow | Front baked rest through the existing shadow source path. Native rebake and Iskaldra cache update are pending. |
| Enemy death | The persistent rig texture and frozen facing are the existing dissolve input. The shader and dissolve routing are untouched. |
| Turn order and initiative projections | Dedicated `assets/art/portraits/iskaldra.png`. |
| Boss bar | Shared dragon health frame, name and status interface. It has no Iskaldra body texture. |
| Pre-battle encounter and foe inspection | Separate `assets/art/enemies/iskaldra.png` via the enemy catalog `art_path`. |
| Grimoire enemy page | The same separate catalog art. |
| Map boss marker and trophy | `assets/art/icons/map/boss_iskaldra.png` and the Winter’s Hour relic icon `assets/art/relics/winters_hour.png`. |

## Headless receipts

- `cutout_workflow.py validate` returned `"ok": true` and `"errors": []`.
  Front has 17 joints, 21 parts, 4 meshes and 3,654 vertices. Rear has 17
  joints, 22 parts, 4 meshes and 4,594 vertices.
- `DRR01 FOCUSED GODOT PASS failures=0`. Ran existing actor presentation,
  dragon boss, Vyraketh cutout and cutout render-gate suites through the focused
  driver.
- `DFX-03 DRY RUN iskaldra: PASS`. The take recorded 120 idle samples, 37 attack
  samples and contact at recorded frame 137.
  [Take](../../output/drr01/body-fx/take.json)
- Approved-content pin and PCK smoke `Ran 1 test in 26.790s`, `OK`.
- Art identity `Ran 111 tests in 390.467s`, `OK`.
- UI identity `Ran 25 tests in 7.286s`, `OK`.
- Rules text `Ran 3 tests in 0.073s`, `OK`. `PASS: Rules text lint (16 existing hits)`.
- Front source `ART IDENTITY REPLAY: PASS`. Both bound raw inputs replayed the
  composite and the processed PNG byte for byte.
- Adoption `DRR01 REST DRY RUN PASS views=2`,
  `DRR01 SHADOW DRY RUN PASS entries=1`,
  `DRR01 ADOPTION DRY RUN PASS (production rigs and shadow extraction; native writes skipped)`.
- The density check found exactly two stale rest bindings, each with
  `rig part pixels changed since recorded rebake`. All registered part
  densities and pixels passed.
- Python default `Ran 196 tests in 113.732s`, `FAILED (failures=4)`.
  Three program-suite cases reached their 15-second outer timeout (exit 124).
  The fourth failure reports inherited missing tracked UIDs in
  `tools/dfx03/showcase` for `key_report.gd`, `painting.gd` and
  `showcase.gd`. The timing-cache write was denied in the shared Git metadata.
  [Default group log](../../output/drr01/python-default.log)
- A depth-4 real encounter saved and independently verified the run-state SHA
  `5ee08045da3accb97e568f79695b0c8f9e51f7562af94e180c10bbc6f95e1575`.
  [Fixture](../../output/drr01/fixture.json)

### Encounter rehearsal

All 12 takes passed with the project's headless 60 Hz capture clock. These
are gameplay observations, with no renderer frames or audio.

```text
DRR01 FIGHT DRY RUN roar PASS frames=114
DRR01 FIGHT DRY RUN idle PASS frames=240
DRR01 FIGHT DRY RUN rest_front PASS frames=1
DRR01 FIGHT DRY RUN rest_back PASS frames=1
DRR01 FIGHT DRY RUN walk_front PASS frames=23
DRR01 FIGHT DRY RUN walk_rear PASS frames=12
DRR01 FIGHT DRY RUN talon PASS frames=46
DRR01 FIGHT DRY RUN lance PASS frames=88
DRR01 FIGHT DRY RUN storm PASS frames=88
DRR01 FIGHT DRY RUN mantle PASS frames=59
DRR01 FIGHT DRY RUN hit PASS frames=26
DRR01 FIGHT DRY RUN death PASS frames=87
```

[Per-take logs and state digests](../../output/drr01/fight-final/)

### Geometry proof

The software audit projects texture ownership and every paint-bearing mesh
triangle from the actual headless Godot Bone2D transforms. It checks canvas
bounds, triangle orientation, noninverting knee bends and connected joins.
A one-pixel texel center tolerance accounts for raster quantization in the join
check. Native interpolation and pixel save/reload are still renderer proof.
The finite stride was measured from both live walk rehearsals.

```text
DRR01 SUPPORT max_source_px_error=0.000055 plant_drift=0.000055 rigid_error=0.000000
DRR01 death front frames=40 budget=PASS tears=0
DRR01 hit front frames=23 budget=PASS tears=0
DRR01 idle front frames=121 budget=PASS tears=0
DRR01 lance front frames=56 budget=PASS tears=0
DRR01 mantle front frames=30 budget=PASS tears=0
DRR01 roar front frames=115 budget=PASS tears=0
DRR01 storm front frames=37 budget=PASS tears=0
DRR01 talon front frames=35 budget=PASS tears=0
DRR01 walk front frames=49 budget=PASS tears=0
DRR01 death rear frames=40 budget=PASS tears=0
DRR01 hit rear frames=23 budget=PASS tears=0
DRR01 idle rear frames=121 budget=PASS tears=0
DRR01 lance rear frames=56 budget=PASS tears=0
DRR01 mantle rear frames=30 budget=PASS tears=0
DRR01 roar rear frames=115 budget=PASS tears=0
DRR01 storm rear frames=37 budget=PASS tears=0
DRR01 talon rear frames=35 budget=PASS tears=0
DRR01 walk rear frames=49 budget=PASS tears=0
DRR01 BOUNDS mirrored_from_floor=-147,-196,147,50
DRR01 FLOOR rear_vs_front=0.990776 PASS
DRR01 SIZE front_height_ratio=UNVERIFIED rear_vs_front=1.026786 FAIL
DRR01 PASS clips=9 failed_clip_views=0
DRR01 SUPPORT max_source_px_error=0.000053 plant_drift=0.000078 rigid_error=0.000000
DRR01 walk front frames=49 budget=PASS tears=0
DRR01 walk rear frames=49 budget=PASS tears=0
DRR01 BOUNDS mirrored_from_floor=-146,-195,146,40
DRR01 FLOOR rear_vs_front=0.990776 PASS
DRR01 SIZE front_height_ratio=UNVERIFIED rear_vs_front=1.026786 FAIL
DRR01 PASS clips=1 failed_clip_views=0
```

#### Front maximum local rotation in degrees

| Joint | Budget | death | hit | idle | lance | mantle | roar | storm | talon | walk |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| root | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| pelvis | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| torso | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| head | 20.05 | 6.30 | 3.08 | 0.00 | 3.43 | 0.00 | 18.19 | 0.00 | 1.97 | 0.00 |
| wing_near | 13.75 | 6.88 | 2.24 | 0.00 | 2.58 | 3.15 | 13.75 | 8.01 | 0.00 | 0.00 |
| wing_far | 13.18 | 6.88 | 2.24 | 0.00 | 2.58 | 3.15 | 13.18 | 8.01 | 0.00 | 0.00 |
| arm_near | 38.96 | 4.58 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 7.44 | 38.22 | 4.87 |
| talon_near | 9.17 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 9.12 | 0.00 |
| arm_far | 38.96 | 3.44 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 7.44 | 0.00 | 3.72 |
| talon_far | 9.17 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| hip_near | 90.00 | 10.44 | 3.33 | 1.43 | 0.00 | 0.00 | 2.53 | 0.00 | 0.00 | 44.52 |
| knee_near | 90.00 | 8.44 | 0.48 | 0.98 | 0.00 | 0.00 | 2.45 | 0.00 | 0.00 | 12.93 |
| foot_near | 90.00 | 3.92 | 3.86 | 0.42 | 0.00 | 0.00 | 1.44 | 0.00 | 0.00 | 44.98 |
| hip_far | 90.00 | 10.52 | 4.65 | 1.37 | 0.00 | 0.00 | 2.02 | 0.00 | 0.00 | 49.36 |
| knee_far | 90.00 | 4.04 | 0.16 | 0.39 | 0.00 | 0.00 | 0.93 | 0.00 | 0.00 | 17.23 |
| foot_far | 90.00 | 9.80 | 4.88 | 0.93 | 0.00 | 0.00 | 1.24 | 0.00 | 0.00 | 34.58 |
| tail | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |

#### Rear maximum local rotation in degrees

| Joint | Budget | death | hit | idle | lance | mantle | roar | storm | talon | walk |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| root | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| pelvis | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| torso | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| head | 20.05 | 6.30 | 3.08 | 0.00 | 3.43 | 0.00 | 18.19 | 0.00 | 1.97 | 0.00 |
| wing_near | 13.75 | 6.88 | 2.24 | 0.00 | 2.58 | 3.15 | 13.75 | 8.01 | 0.00 | 0.00 |
| wing_far | 13.18 | 6.88 | 2.24 | 0.00 | 2.58 | 3.15 | 13.18 | 8.01 | 0.00 | 0.00 |
| arm_near | 38.96 | 4.58 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 7.44 | 0.00 | 4.87 |
| talon_near | 9.17 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| arm_far | 38.96 | 3.44 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 7.44 | 38.22 | 3.72 |
| talon_far | 9.17 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 9.12 | 0.00 |
| hip_near | 90.00 | 10.80 | 0.27 | 1.51 | 0.00 | 0.00 | 2.92 | 0.00 | 0.00 | 2.89 |
| knee_near | 90.00 | 0.60 | 0.24 | 0.07 | 0.00 | 0.00 | 0.19 | 0.00 | 0.00 | 6.56 |
| foot_near | 90.00 | 12.27 | 0.53 | 1.56 | 0.00 | 0.00 | 2.98 | 0.00 | 0.00 | 9.51 |
| hip_far | 90.00 | 4.41 | 2.50 | 0.61 | 0.00 | 0.00 | 0.97 | 0.00 | 0.00 | 45.12 |
| knee_far | 90.00 | 3.97 | 1.03 | 0.43 | 0.00 | 0.00 | 1.05 | 0.00 | 0.00 | 19.16 |
| foot_far | 90.00 | 1.49 | 3.71 | 0.16 | 0.00 | 0.00 | 1.67 | 0.00 | 0.00 | 54.46 |
| tail | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |

## Exact commands

Run in `/Users/borgerding/workspace/Labyrinth.worktrees/drr-01`.

```sh
python3 tools/cutout_workflow.py fork experiments/cutouts/iskaldra/feedback_v02 --output experiments/cutouts/iskaldra/v03 --character iskaldra
python3 tools/drr01/process_sources.py
python3 tools/drr01/build_case.py
python3 tools/cutout_workflow.py validate experiments/cutouts/iskaldra/v03
python3 tools/drr01/stage_assets.py stage
python3 tools/godot_task_runner.py --task-id drr-01 --stream -- godot --headless --path . --script tools/drr01/sample_poses.gd -- "$PWD/output/drr01/poses.json"
python3 tools/drr01/audit_poses.py output/drr01
python3 tools/drr01/stage_assets.py register-bounds --manifest output/drr01/pose_audit.json
python3 tools/godot_task_runner.py --task-id drr-01 --stream -- godot --headless --path . --script tools/drr01/sample_poses.gd -- "$PWD/output/drr01/finite-walk/poses.json" 77.7513687467408
python3 tools/drr01/audit_poses.py output/drr01/finite-walk
python3 tools/drr01/review_sheets.py
python3 tools/art_identity_gate.py check --kit spec/art_identity/adoptions/iskaldra/front/kit.json
python3 tools/process_board_density.py --check --only iskaldra
tools/drr01/adopt_native.sh --dry-run
tools/drr01/native.sh --dry-run output/drr01/fight-final
python3 tools/godot_task_runner.py --task-id drr-01 --stream -- godot --headless --path . --script tools/drr01/focused.gd
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id drr-01 --stream -- godot --headless --fixed-fps 60 --path . --script tools/dfx03/native_capture.gd -- --dry-run --dragon iskaldra --out "$PWD/output/drr01/body-fx"
LABYRINTH_TASK_ID=drr-01 python3 -m unittest -v tests.test_approved_content_manifest
python3 tests/test_art_identity_gate.py
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
python3 tools/run_python_suite.py --shards 4 --output-dir "$PWD/output/drr01/python-default"
```

### Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-01 && tools/drr01/adopt_native.sh "$PWD/output/drr01/adoption"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-01 && tools/drr01/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/release "$PWD/output/drr01/native"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-01 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-01 --run-id drr-01-encounter --manifest "$PWD/output/drr01/fixture.json" --scenario dragon --dragon-id iskaldra --dragon-case encounter --dragon-depth 4 --launch
```

The native launcher runs the real encounter at 1920×1080, 100% UI scale and
cel look `all`. Release and branch load the same verified depth-4 save and
compare a combat-state digest for every take. Proof fixtures isolate individual
beats in that room. Input events are injected into the game viewport. The
opening uses the existing combat-entry presentation. MovieWriter records
the board and audio. The packer checks both tracks, places release on the left,
branch on the right and writes the 3× nearest-neighbor key-pose sheets. The
launcher also runs the editable `cutout_workflow.py render` and
`verify-render` proof.

Expected paths are `output/drr01/adoption/rests.json`,
`output/drr01/native/{release,branch}/rest_*/rest_*_{1x,3x}.png`,
`output/drr01/native/*_release_left_branch_right.mp4`,
`output/drr01/native/*_contact_sheet_3x.png` and
`output/drr01/native/editable-reel/`.

The affected existing visual probes also require the native runner.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-01
for probe in iskaldra_cutout_asset_probe iskaldra_cutout_gameplay_probe enemy_cutout_roster_gameplay_probe enemy_cutout_roster_aoe_probe board_density_probe contextual_cutout_gameplay_probe; do
    python3 tools/visual_probe_runner.py "tests/$probe.gd" --task-id drr-01 --no-headless --display-driver macos --audio-driver Dummy
done
```

The historical Iskaldra asset probe loads the v01 reference case and asserts
pixel parity with that revision. The historical gameplay probe also embeds
older enemy outcomes. The drr-01 case and fight probes target the replacement
rig and current resolver.

## Files changed

- `experiments/cutouts/iskaldra/v03/` contains the editable case, annotations,
  ownership, poses, source reference rests and Godot sidecars.
- `assets/units/iskaldra_cutout/` contains the new front/rear layouts and 43
  treated part PNGs.
- `scripts/iskaldra_cutout/{motion,renderer}.gd` and the Iskaldra-only rows of
  `scripts/actor_presentation.gd` carry forward the action sampler, travel
  cadence, placement and measured action envelope.
- `data/dragon_body_fx.json` changes the three approved Iskaldra HSV fields.
- `spec/assets/board_pixel_density/{registry,outputs}.json` and
  `sources/assets/units/iskaldra_cutout/` retain Iskaldra's density calibration
  and source parts.
- `spec/art_identity/adoptions/iskaldra/` contains raw bindings, gate artifacts,
  measurements and sheets. `spec/iskaldra_cutout_runtime.md` describes the new
  anatomy.
- `tests/approved_asset_pins.json` updates only staged Iskaldra files and
  registration. `tools/drr01/` contains the adoption and proof programs.
  Generated logs and evidence are under `output/drr01/`.

## TODO_DESIGN and open issues

- `TODO_DESIGN_hero_reference` records the missing hero in the approved sheet.
  The real-board hero-relative ±3% criterion remains unverified.
- `TODO_DESIGN_walk_clock` records the conflict between a fixed 0.8 s live
  cycle and preserving board pace on fitted segments. The editable clip and
  nominal cycle are 0.8 s. Applied movement retains the inherited board pace.
- No missing-paint placeholder remains after the final sampled geometry pass.
  Native motion, the audio movies, save/reload pixel parity and the timed reel
  still need the windowed runs.
- Native rest adoption changes two art-identity pixel bindings. The independent
  review and replacement of their legacy registry records require the
  director's gate evidence. The supplied raws and staged part pins are bound
  separately in this change.

## Chosen defaults

The proof uses depth 4, the first elemental dragon gate, and the inspection
tool's default seed selection. The debug takes use named tile positions,
initiative, lethal HP and a Quick Stab hand to isolate beats in the same room.
The proof samples at 60 Hz, waits up to 600 frames for a beat and uses 3×
nearest-neighbor crops. The joint audit uses the inherited rigid gesture maxima,
a 90° outer articulation limit for projected chains and separate reversal and
join checks. These settings are confined to proof.

## Round 2

The director approved the native fight height at `art_scale` 1.78. The case
notes record that decision and the one-stride-per-tile decision. Both
placeholders are resolved. The diffs against `eb28eb893` are empty for the
production rests and rig assets, shadow cache, density outputs, approved
asset pins and enemy catalog.

### Walk

Each finite Iskaldra move samples phase 0–1 over the corresponding tile's
existing root motion and source-space distance. The movement frame budget
and combat pacing still supply the time. The final sample carries phase 1
through the renderer, and idle starts from the same bind pose.

The original front capture covers two tiles in 23 video frames. The rear
capture covers one tile in 12. These durations were reproduced in the
headless encounter. The selected replays reported two front endpoints
and one rear endpoint, each at phase 1. The focused witness ran both
one-tile and two-tile paths in each view on the actual RunScene enemy clock.
It projected each planted hind sole through the board drawing transform
at 1920×1080 and compared successive samples within contact. It also
checked that the last walk pose and first idle pose share the facing,
reflection and bone transforms.

```text
DRR01 STRIDE walk_front tiles=1 strides=1 samples=12 max_plant_slide_px=0.000122 phase_error=0.000000 idle_bind=PASS
DRR01 STRIDE walk_front tiles=2 strides=2 samples=23 max_plant_slide_px=0.000136 phase_error=0.000000 idle_bind=PASS
DRR01 STRIDE walk_rear tiles=1 strides=1 samples=12 max_plant_slide_px=0.000126 phase_error=0.000001 idle_bind=PASS
DRR01 STRIDE walk_rear tiles=2 strides=2 samples=23 max_plant_slide_px=0.000126 phase_error=0.000001 idle_bind=PASS
DRR01 FIGHT DRY RUN walk_front PASS frames=23
DRR01 FIGHT DRY RUN walk_rear PASS frames=12
```

[Stride witness and selected encounter logs](../../output/drr01/round2/)

### Editable reel

The original native Godot log starts with
`The function signature doesn't match the parent`. The study board overrides
`_draw_unit_shadow` without the production board's optional
`PixelContactShadow` argument. That compile failure broke `Board.new()` before
the viewer created its selectors and status label. Later calls saw null
selectors and never applied the requested live frame. The saved animation
was compared against a stale live pose, and the support checker also read
that stale pose. The failure affected the viewer setup before it encountered
any Iskaldra-specific anatomy.

The study board now forwards the shadow argument. The preview checks
initialization before sampling. Its headless mode saves both editable
scenes, reloads them directly from disk and compares all 994 keyed poses
with the live bone state. It also runs the existing rigid-basis,
foot-target and planted-support checks across the timelines, with the
same thresholds and the same two hind supports. The native comparison
still checks the full RGBA buffer byte-for-byte at the saved key time.
The native reel and `verify-render` require a windowed run.

```text
CUTOUT_WORKFLOW_EDITABLE_CHECK: PASS (994 loaded pose samples; pixel parity requires native rendering)
DRR01 SIZE front_height_ratio=DIRECTOR_CONFIRMED rear_vs_front=1.026786 PASS
DRR01 PASS clips=9 failed_clip_views=0
```

### Art registry

The two Iskaldra rest rows are now kit records with the director's exact
verdict and owner approval text. They bind the raw inputs, adopted kit
metadata, source receipt, replayed processed paint, review sheet,
registered density source, assembly part digest and native rest.
The gate replays both inputs and checks the new adoption records in
addition to the existing metric, approval and exception checks.
The front's composite and both gate reductions are recorded. The gate
applied no palette or outline post-steps. The rear registration fit,
density treatment and native bakes are bound in the assembly receipt.
Both sheets now show the native rests. The exception entries retain the
recorded height and front edge-light readings. Only the two Iskaldra
rest records changed in the registry.

- `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)`
- `ART IDENTITY REPLAY: PASS` for both jobs
- `Ran 111 tests in 122.450s` and `OK` for `test_art_identity_gate.py`

### Focused checks

- `cutout_workflow.py validate` returned `"ok": true`, with 17 joints
  and four meshes in each view.
- `DRR01 FOCUSED GODOT PASS failures=0` for the actor roster and
  presentation, dragon boss, Vyraketh rig, and shared render-gate checks.
- `CHECK-OK` for `process_board_density.py --check --only iskaldra`.
- `DFX-03 DRY RUN iskaldra: PASS` with 120 idle samples, 37 attack
  samples, and contact at frame 137.
- The approved-content smoke checks the production asset pins and
  production-only pack/rig load. The first run under concurrent proof
  reached the pack subprocess's fixed 30-second timeout. The isolated
  manifest retry reported `Ran 1 test in 10.676s` and `OK`.
  [Approved content](../../output/drr01/round2/asset-pins-isolated.log)

- Python default reported `Ran 196 tests in 96.166s` and reported
  `FAILED (failures=2)`. The pack subprocess hit its 30-second timeout,
  and the runner cleanup test reported `Child did not start`. The runner
  retry in isolation reported `Ran 1 test in 2.092s` and `OK`.
  [Default group](../../output/drr01/round2/python-default.log)
  [Runner retry](../../output/drr01/round2/runner-child-isolated.log)
- The cutout workflow module reported `Ran 20 tests in 322.010s` and reported
  `FAILED (failures=1)`. Its existing miniature cel-pack test leaves out
  `room_import_image.gd`, which the existing asset loader preloads. The
  fixture and loader are byte-identical to the baseline.
  [Cutout workflow test](../../output/drr01/round2/cutout-workflow.log)

### Reproduce headless

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-01
python3 tools/cutout_workflow.py validate experiments/cutouts/iskaldra/v03
python3 tools/drr01/process_sources.py
python3 tools/art_identity_gate.py check --strict
python3 tests/test_art_identity_gate.py
python3 tests/test_cutout_workflow.py
python3 tools/process_board_density.py --check --only iskaldra
python3 -m unittest -v tests.test_approved_content_manifest
python3 tools/run_python_suite.py --shards 4 --output-dir "$PWD/output/drr01/round2/python-default"
python3 tools/godot_task_runner.py --task-id drr-01 --stream -- godot --headless --path . --script tools/drr01/focused.gd
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id drr-01 --stream -- godot --headless --fixed-fps 60 --path . --script tools/dfx03/native_capture.gd -- --dry-run --dragon iskaldra --out "$PWD/output/drr01/round2/body-fx"
tools/drr01/native.sh --dry-run output/drr01/round2/selected-final --takes walk_front walk_rear editable_reel
mkdir -p output/drr01/round2
python3 tools/godot_task_runner.py --task-id drr-01 --stream -- godot --headless --path . --script tools/drr01/sample_poses.gd -- "$PWD/output/drr01/round2/poses.json"
python3 tools/drr01/audit_poses.py output/drr01/round2
fixture=$(python3 tools/drr01/finalize_fight.py --fixture-log output/drr01/round2/selected-final/fixture.log)
for view in front rear; do
    LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id drr-01 --stream -- godot --headless --fixed-fps 60 --path . --script tools/drr01/fight.gd -- --dry-run --stride-check --take "walk_$view" --fixture "$fixture" --take-result "$PWD/output/drr01/round2/stride-$view.json"
done
```

### Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-01 && tools/drr01/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/release "$PWD/output/drr01/round2/native" --takes walk_front walk_rear editable_reel
```

The A/V comparisons and contact sheets go in `output/drr01/round2/native/`.
The reel and verification bundle go in its `editable-reel/` subdirectory.
The launcher runs both `render` and `verify-render` for that directory.
The legacy roster and board-density capture probes still require a window.

## Round 3 · Iskaldra portrait and catalog still

1. **Turn order.** Rebuilt only `assets/art/portraits/iskaldra.png` with the
   portrait builder. The new focus is `Vector2i(76, 92)` on the approved
   255×255 front rest. The 128×128 source portrait feeds the rail's existing
   128×96 band and the other portrait consumers listed below.
2. **Catalog still.** `assets/art/enemies/iskaldra.png` is a byte-for-byte
   copy of the 255×255 front rest. `cmp` exited 0. The existing `art_path`
   serves the new pixels with the same catalog key.
3. **Legacy sheets.** A search of scripts, data and scenes found no direct
   runtime references to either legacy sheet. The board's Iskaldra branch
   loads the cutout rest and returns before the dynamic `"%s_idle"` loader.
   The dossier's live actor resolves the Iskaldra cutout renderer and skips
   its legacy-frame fallback. The dynamic `"%s_death"` loader only runs
   for the player. Iskaldra's death uses the live rig texture and
   the common dissolve. The cel build inventories the old sheets as files
   without adding a runtime consumer.
4. **Registry and pins.** The still and portrait are kit derivatives of the
   round 2 front rest. They inherit the front adoption's job and approval
   evidence. The gate checks the source digest and independently reproduces
   the exact copy or crop. It reports zero warnings and zero skipped
   replays. Updated the PNG digests and alpha bounds for those two files.
5. **Surface routing** is recorded below. All consumers of either of the
   two replaced PNGs now resolve the antlered dragon.

| Surface | Iskaldra source | Result |
| --- | --- | --- |
| Combat board, direction changes, reduced motion and movement echoes | Live front/rear rig or directional rest, through `combat_board_view.gd`. | Antlered dragon. |
| Board shadow and enemy death | Rest-derived shadow cache and live rig dissolve silhouette. | Antlered dragon. |
| Turn-order rail, landing strip and forecast portraits | `turn_order_portraits.gd`, `turn_order_slots.gd` and `turn_order_landing_strip.gd` resolve the dedicated portrait. | Rebuilt antlered portrait. |
| Pre-battle foes lineup | `pre_battle_view.gd` mounts `LiveActor` with the front cutout. The catalog still supplies its layout and static fallback. | Antlered live rig and fallback. |
| Pre-battle inspect and pinned dossier | `pre_battle_inspection_view.gd` loads the enemy still from `art_path`. | Antlered still. |
| Enemy Health/intent, hover and boss bar | Board and rail Health indicators, name and status bars, shared status/action icons and intent rules. The rail row's face uses the dedicated portrait above. | No additional body art. |
| Grimoire/bestiary enemy page and list | `grimoire_panel.gd` loads the enemy still from `art_path` via `entry_icon`. | Antlered still. |
| Run-end recap | `run_end_recap_overlay.gd` uses the rail portrait for the killer on defeat, including its direct-path fallback. Slain dragon names in the score ledger are text. | Antlered killer portrait. |
| Boss opening | `dragon_arrival.gd` applies the roar to the live board rig. | Antlered dragon. |
| Map boss node, map legend, boss-door medallion and Chronicle route | `room_icon_library.gd` provides the separate `assets/art/icons/map/boss_iskaldra.png` emblem. | The older crystal-dragon design remains on the emblem. |
| Iskaldra section/arena background and Winter’s Hour reward | Icy landscape and dedicated relic art. | No Iskaldra portrait or body. |

### Headless proof

- `TURN ORDER ASSETS: PASS (build; iskaldra)` and
  `TURN ORDER ASSETS: PASS (verify; iskaldra)`.
  [4× nearest-neighbor portrait comparison](../../output/drr01/round3/portraits.png)
- `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)`.
  The strict Iskaldra check returned the same summary. Art identity module:
  `Ran 111 tests in 90.475s`, `OK`.
  [Registry check](../../output/drr01/round3/art-gate.log)
- Approved asset pins and packaged content smoke:
  `Ran 1 test in 18.057s`, `OK`.
  [Manifest log](../../output/drr01/round3/approved-content.log)
- `TURN ORDER STILL PORTRAITS: PASS (6 identities + Unknown Presence; rail + landing strip; 30 processed frames)`.
  The outer `TURN ORDER PORTRAITS SEMANTICS: FAIL` was reproduced with the
  round 2 PNGs and builder restored temporarily. Both runs reported the
  same five other enemies missing byte-identical slot pixels. The probe
  does not fixture Iskaldra in that comparison. Its assertions were kept.
  [Round 3 probe](../../output/drr01/round3/rail-tests.log)
  [Round 2 baseline probe](../../output/drr01/round3/rail-baseline.log)
- `DRR01 FOCUSED GODOT PASS failures=0`.
  [Dragon cutout suites](../../output/drr01/round3/dragon-focused.log)
- The selected `surfaces` dry run exited 0. It checked the actual Iskaldra rail
  texture, live pre-battle renderer, still on the selected Grimoire page and
  killer portrait in the production recap.
  [Surface proof log](../../output/drr01/round3/surfaces-headless.log)

  ```text
  DRR01 SURFACE pre_battle PASS
  DRR01 SURFACE fight PASS
  DRR01 SURFACE grimoire PASS
  DRR01 SURFACE recap PASS
  DRR01 SURFACES DRY RUN PASS (fight, pre_battle, grimoire, recap; 1920x1080; UI scale 100%)
  ```

- UI identity `Ran 25 tests in 5.095s`, `OK`.
  [UI identity log](../../output/drr01/round3/ui-identity.log)
- Python default selected 23 of 59 modules and reported `Ran 196 tests in 30.654s`,
  `OK`. The runner could not write the optional Git timing cache in the
  read-only metadata directory.
  [Default group](../../output/drr01/round3/python-default.log)

```sh
python3 tools/godot_task_runner.py --task-id drr-01 --stream -- godot --headless --path . --script tools/build_turn_order_assets.gd -- --only iskaldra
python3 tools/godot_task_runner.py --task-id drr-01 --stream -- godot --headless --path . --script tools/build_turn_order_assets.gd -- --verify-only --only iskaldra
cmp assets/art/enemies/iskaldra.png assets/units/iskaldra_cutout/front/rest.png
python3 tools/godot_task_runner.py --task-id drr-01 --stream -- godot --headless --path . --script tests/turn_order_portraits_probe.gd -- --semantics-only
python3 tools/godot_task_runner.py --task-id drr-01 --stream -- godot --headless --path . --script tools/drr01/focused.gd
python3 tools/art_identity_gate.py check
python3 tools/art_identity_gate.py check --id iskaldra --strict
python3 tests/test_art_identity_gate.py
python3 -m unittest tests.test_approved_content_manifest
python3 tests/test_ui_identity_lint.py
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$PWD/output/drr01/round3/python-default"
tools/drr01/native.sh --dry-run "$PWD/output/drr01/round3/surfaces-headless" --takes surfaces
```

### Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-01
tools/drr01/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/release "$PWD/output/drr01/round3/native" --takes surfaces
```

Both takes use the same verified depth-4 inspection saves from
`tools/inspection_fixture.py`, with `--dragon-case encounter` and
`--dragon-case pre_battle`. The native runner builds the cel variants
for both worktrees, sets `LABYRINTH_CEL_LOOK=all` and captures at
1920×1080 and 100% UI scale. The combined output is
`output/drr01/round3/native/surfaces_release_left_branch_right.png`.
Rows are the fight with the rail, pre-battle, Grimoire and defeat recap.
Release is on the left. The native captures are for the director to run.

### Changed files and chosen defaults

- Art and builder: `assets/art/portraits/iskaldra.png`,
  `assets/art/enemies/iskaldra.png`, `tools/build_turn_order_assets.gd`.
- Art registration and pins: `spec/art_identity/registry.json`,
  `spec/visual_identity_gate.md`, `tools/art_identity_gate.py`,
  `tests/approved_asset_pins.json`.
- Proof and report: `tools/drr01/native.sh`, `tools/drr01/finalize_fight.py`,
  `tools/drr01/surfaces.gd` and its UID, `tools/drr01/surfaces_contract.json`,
  and this report.
- Proof only: default inspection seed at depth 4, a 600-frame readiness
  bound, a 0.5 s settle, and a staged defeat by Iskaldra using the hero's
  remaining Health for the killer damage receipt.

### Open issues

- `iskaldra_idle.png` and `iskaldra_death.png` are unused legacy source sheets
  and are still in the repository.
- The map, boss-door and Chronicle emblem retains the separate crystal-dragon
  art. No replacement emblem was specified for this unit.

## Round 4 · Map emblem, held effects and Grimoire lore

1. **Map emblem.** Installed the director's approved 288×288 RGB file byte
   for byte at `assets/art/icons/map/boss_iskaldra.png`. The section map node
   and legend, boss-door medallion and Chronicle route already resolve that
   path. The prompt registry records both prompts, the raw path in both path
   fields and the provenance receipt. The approved content pin records the
   new blob. A `.gdignore` marks the director's duplicate in
   `tools/drr01/emblem/` as source material.
2. **Body effects.** Only Iskaldra remains in `dragons`, with its round 3
   data unchanged. Vyraketh, Zekarion, Tharokh, Noctyrax and Vaeloryx retain
   their exact entries and order in `held_until_new_painting`. The runtime
   definition and mount functions are unchanged. The dfx proof tools
   resolve both keys and enable selected held entries only in their own
   process when testing live effects. The showcase uses both keys directly
   for its paintings and key report.
3. **Grimoire.** Replaced Iskaldra's first lore paragraph with the supplied
   antler line. The Crystal Mantle paragraph is byte-identical to round 3.
   A headless smoke check selected Iskaldra in the production Grimoire and
   compared both displayed paragraphs with the expected text.

### Headless results

| Check | Observed result |
| --- | --- |
| Emblem `cmp` | Exit 0. SHA-256 `4e95cd13d00764538beb8b6b11f0c2447f52f79502eb5bb690349443c5bdbb04` matches the director's receipt. |
| Icon identity | `Ran 10 tests in 0.125s`, `OK`. [Log](../../output/drr01/round4/icon-policy.log) |
| Approved content pins and packaged smoke | `Ran 1 test in 20.786s`, `OK`. [Log](../../output/drr01/round4/approved-content.log) |
| Strict art gate | `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)`. [Log](../../output/drr01/round4/art-gate.log) |
| Production effect mounts | `DRR01 FX HELD PASS`. [Log](../../output/drr01/round4/fx-held.log) |
| DFX-03 particles and source coverage | `DFX-03 REGRESSION: 2880 frames byte-identical` against round 3 effective data. `DFX-03 WITNESS: PASS`. [Log](../../output/drr01/round4/fx-witness.log) · [Coverage report](../../output/drr01/round4/fx-witness/witness.json) |
| DFX-03 six-painting showcase and key report | `DFX-03 SHOWCASE DRY RUN: PASS (360 idle frames at 30 fps; Zekarion arc glow 0.360000..0.900000; reduced particles=0)`. [Log](../../output/drr01/round4/showcase-task.log) · [Key report](../dfx03/showcase/captures/dry-run.huwjAZ/key_report.json) |
| DFX-02 held preview | `DFX-02 DRY RUN vyraketh: PASS`. It sampled 120 idle frames and 37 attack frames. [Log](../../output/drr01/round4/dfx02-preview.log) |
| Rules text | `Ran 3 tests in 0.072s`, `OK`. `PASS: Rules text lint (16 existing hits)`. [Log](../../output/drr01/round4/rules-text.log) |
| Iskaldra Grimoire page | `DRR01 GRIMOIRE ISKALDRA PASS (approved lore and unchanged Crystal Mantle)`, exit 0. Godot reported two resources still in use at exit. [Log](../../output/drr01/round4/grimoire-content.log) |
| Focused dragon suites | `DRR01 FOCUSED GODOT PASS failures=0`. [Log](../../output/drr01/round4/dragon-focused.log) |
| UI identity | `Ran 25 tests in 7.952s`, `OK`. [Log](../../output/drr01/round4/ui-identity.log) |
| Python default group | 23 of 59 modules selected. `Ran 196 tests in 28.130s`, `FAILED (failures=1)`. Its Git-index check flags the director-data PNG as missing a sidecar. The added `.gdignore` will exclude the source copy when tracked. The unchanged validator passed against the combined tracked and pending inventory: `DRR01 SIDECARS WITH PENDING FILES PASS`. [Default group](../../output/drr01/round4/python-default.log) |
| Map and held capture rehearsal | Both worktrees passed the headless map, door and Chronicle checks. The held fixtures and sampled poses match byte for byte between worktrees. The comparator also returned zero mean and max for identical input screenshots in an isolated self-check. [Branch](../../output/drr01/round4/native-dry.log) · [Release map](../../output/drr01/round4/map-release-headless.log) · [Release held](../../output/drr01/round4/held-release-headless.log) |

```text
DRR01 FX vyraketh body_fx=false DragonBodyFx=false
DRR01 FX zekarion body_fx=false DragonBodyFx=false
DRR01 FX tharokh body_fx=false DragonBodyFx=false
DRR01 FX noctyrax body_fx=false DragonBodyFx=false
DRR01 FX vaeloryx body_fx=false DragonBodyFx=false
DRR01 FX iskaldra body_fx=true DragonBodyFx=true
DRR01 FX HELD PASS
DRR01 MAP boss_door PASS
DRR01 MAP section_map PASS
DRR01 MAP chronicle PASS
DRR01 MAP DRY RUN PASS
DRR01 HELD IDLE vyraketh PASS time=0.75s phase=0.375000
DRR01 HELD IDLE zekarion PASS time=0.75s phase=0.416667
DRR01 HELD IDLE tharokh PASS time=0.75s phase=0.312500
DRR01 HELD IDLE noctyrax PASS time=0.75s phase=0.312500
DRR01 HELD IDLE vaeloryx PASS time=0.75s phase=0.375000
```

### Reproduce headless

```sh
cmp tools/drr01/emblem/boss_iskaldra.png assets/art/icons/map/boss_iskaldra.png
python3 tests/test_icon_identity_policy.py
python3 -m unittest tests.test_approved_content_manifest
python3 tools/art_identity_gate.py check --strict
python3 tests/test_rules_text_lint.py
python3 tests/test_ui_identity_lint.py
python3 tools/godot_task_runner.py --task-id drr-01 --stream -- godot --headless --path . --script tools/drr01/held.gd -- --check-fx
python3 tools/godot_task_runner.py --task-id drr-01 --stream -- godot --headless --path . --script "$PWD/output/drr01/round4/fx_baseline.gd" -- "$PWD/output/drr01/round4/fx-before.cells"
python3 tools/godot_task_runner.py --task-id drr-01 --stream -- godot --headless --path . --script tools/dfx03/witness.gd -- "$PWD/output/drr01/round4/fx-witness" "$PWD/output/drr01/round4/fx-before.cells"
python3 tools/godot_task_runner.py --task-id drr-01 --stream -- godot --headless --fixed-fps 30 --path . --script tools/dfx03/showcase/showcase.gd -- "$PWD/tools/dfx03/showcase/captures/dry-run.huwjAZ" --dry-run
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id drr-01 --stream -- godot --headless --fixed-fps 60 --path . --script tools/dfx02/native_capture.gd -- --dry-run --dragon vyraketh --out "$PWD/output/drr01/round4/dfx02-vyraketh"
python3 tools/godot_task_runner.py --task-id drr-01 --stream -- godot --headless --path . --script tools/drr01/focused.gd
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$PWD/output/drr01/round4/python-default"
tools/drr01/native.sh --dry-run "$PWD/output/drr01/round4/native-dry" --takes map held
```

### Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-01
tools/drr01/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/release "$PWD/output/drr01/round4/native" --takes map held
```

The map take uses the verified depth-4 Iskaldra pre-battle inspection save.
It opens the preceding room using its production exit to the boss, scrolls
the map to the boss node and legend, then opens a Chronicle record from the
same fixture. The held take uses verified encounters at depths 4, 20, 8, 24
and 16 in the order above. Each production renderer is fixed at 0.75 seconds
into idle. The postprocessor checks matching fixture hashes and pose metadata,
then reports mean and max absolute RGB channel differences, on a 0–255
scale, inside the union of the two rendered dragon bounds.

Both takes use 1920×1080, 100% UI scale and `LABYRINTH_CEL_LOOK=all`.
Release is on the left of `map_release_left_branch_right.png` and
`held_release_left_branch_right.png`. The per-dragon measurements go to
`held_pixel_differences.json` in the same output directory. Native screenshots
and pixel results await the director's run.

### Changed files and chosen defaults

- Production assets and data include `assets/art/icons/map/boss_iskaldra.png`,
  `data/dragon_body_fx.json`, `data/grimoire.json`,
  `spec/section_map_ui_art_prompts.json` and `tests/approved_asset_pins.json`.
- Source-only marker at `tools/drr01/emblem/.gdignore`. The director's
  production copy, prompts and provenance under that directory are intact.
- DFX proofs include `tools/dfx02/approved_fx.gd` and its UID,
  `tools/dfx02/native_capture.gd`, `tools/dfx02/witness.gd`,
  `tools/dfx03/native_capture.gd`, `tools/dfx03/regression.gd`,
  `tools/dfx03/witness.gd` and `tools/dfx03/showcase/painting.gd`.
- Native takes and comparison include `tools/drr01/map.gd`,
  `tools/drr01/held.gd`, their UIDs and contracts,
  `tools/drr01/native.sh`, `tools/drr01/finalize_fight.py` and this report.
- Proof-only settings include 0.75 seconds into idle, three frames for
  texture updates, a 600-frame readiness bound, a 0.5-second settle and
  November 27 as the staged Chronicle record date.

### Open issues

- The default suite's tracked-only sidecar check can see the new source
  marker after the director commits it. The prospective inventory already
  passes the same check.
- Native map and held measurements are still pending. No
  `TODO_DESIGN` placeholders were added.

### Files changed in Round 2

- `scripts/iskaldra_cutout/{action,renderer}.gd` and the Iskaldra walk
  presentation branch in `scripts/run_scene.gd`.
- `tools/cutout_pipeline/{board,preview}.gd` for viewer initialization,
  real saved-scene reload and headless verification.
- `tools/art_identity_gate.py`, the two records in
  `spec/art_identity/registry.json`, and the receipts, kit metadata and
  review artifacts in `spec/art_identity/adoptions/iskaldra/`.
- `tools/drr01/{audit_poses.py,fight.gd,native.sh,process_sources.py,review_sheets.py}`
  for focused verification and replay.
- The case notes and configuration under `experiments/cutouts/iskaldra/v03/`,
  `spec/iskaldra_cutout_runtime.md`, `spec/visual_identity_gate.md`,
  and this report.
