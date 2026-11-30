# drr-23 Noctyrax board size

The 2.79 candidate is implemented in the worktree and remains uncommitted. The original board
framing puts the front walk envelope 0.195 px into the boss header
reservation at tile (2, 1). The existing room fitter clears that envelope
by changing the tile width and origin. This moves the painted soles
10.503–13.343 screen px and changes the live placement of all 44 comparison
actors in the rehearsal. The source sizes grow by 1.50× and the fitted
screen heights grow by 1.439×.

## Decisions and requirements

| Item | Result |
| --- | --- |
| Decision 1 · Size and registration | Front `art_scale` is 2.79. The existing rear multiplier `0.894444444444` and drawn-height ratio `1.100000` are preserved. The candidate front is 224.430 px tall beside the 106.921 px hero. The chosen `art_offset_y` is **10**, the base value. The registered cutout path positions the front at its fitted bind root and the rear at its painted sole centroid. The old front fitted root was already 6.496 screen px from the measured sole centroid. Absolute sole placement fails the 1 px limit under the existing refit. |
| Decision 2 · Derived geometry | Sampled 1,380 production poses across both facings and all 10 clips, reflected around the production registration. The source action rectangle changes from `Rect2(-156, -192, 312, 263)` to `Rect2(-103, -142, 206, 195)`. The existing 8 px margin stays in the room fitter. The board already projects the draw rectangle, intent contour, HUD clearance, shadows, contact capsule, destination echo, body-part effects and dissolve through the live body rectangle. The headless geometry receipt checks the HUD and shadow projections. The focused cutout run checks reduced-motion facings and death entry. Real-renderer confirmation of the claw trail and other visual effects is pending. |
| Decision 3 · Planted travel | Whole gait cycles pass on each tile segment in all eight facing and distance combinations. Maximum stance drift across the matrix is 0.000252 px before and 0.000246 px after. The renderer uses Tharokh's existing scale compensation pattern to retain Noctyrax's baseline path timing and keep the authored clip clock. |
| Decision 4 · Encounter fit | The production roster and boss-depth resolver identify the depth-24 Noctyrax encounter, The Last Eclipse. The rehearsal starts at (4, 3) and covers 32 connected legal origins including the start. Temporary unit blockers are omitted from the reachability union so it includes origins available after the hero and attendants move. The sampled envelope at the original framing reaches y=151.805 against the y=152.000 header limit. At the refitted framing the worst top is y=175.532. `TODO_DESIGN_FIT` is open. |
| Decision 5 · Density | The registry records 2.79 front and 2.4955 rear. The original paint treatment and source-pixel measurements remain in use. The table below reports art-pixel sizes in the refitted rehearsal and relative to the hero. |
| Requirement 1 · Pins and pixels | Updated the enemy art pin and both density scale records. Re-extracted both source-relative texture shadows. Both geometry and source fingerprints matched the existing cache, so the cache resource stays byte-identical. Decoded RGBA matched `af6667140` for all 304 Noctyrax PNGs, including the portrait and protected stills. The art-identity height certificate is a separate open result below. |
| Requirement 2 · Other actor placement | Extended the drr-18 exact parity receipt to include the hero, HUD rectangles and live shadow geometry. The refitted encounter differs for all 44 comparison actors. A 1 px acolyte draw-rect mutation was caught against a duplicate of the base receipt. The profile, contact and source shadow inventories for other actors matched. |
| Requirement 3 · Windows typed arrays | GDScript probes use typed declarations with appends or typed `assign`. Windows execution was outside this rehearsal. |

The fitted front registration comes from the drr-09 footprint fit. The
painted centroids used in the proof are `(110.009615, 231.391739)` front
and `(127.898034, 199.022775)` rear. They are the averages of the bottom
three nontransparent rows of each rigid claw part. The approved front bind
root is `(109.073945, 224.749977)`. This distinction is reflected in the
final measurements.

## Proof lines

### Bounds, sizes, fit, parity and gait

```text
DRR23 ACTION union=[-103, -142, 206, 195] view_clips=20 pose_samples=1380
DRR18 LIVE HEADLESS task fight_views=4
DRR18 LIVE HEADLESS task fight_views=4
DRR23 PINS enemies.noctyrax.art_scale 1.86 -> 2.79
DRR23 PINS enemies.noctyrax.art_offset_y 10 -> 10
DRR23 PINS approved_asset_pins.enemy_art.noctyrax.art_scale 1.86 -> 2.79
DRR23 PINS density.noctyrax.r 1.86 -> 2.79
DRR23 PINS density.noctyrax.rear.art_scale 1.663666666666667 -> 2.4955
DRR23 PIXELS unchanged=304/304
DRR23 SIZE facing=front reflection=l scale=2.79000 drawn_h=224.430 hero_h=106.921 ratio_to_hero=2.0990 soles_shift=13.186 FAIL
DRR23 LIVE SCALE view=front_l expected=1.500000 actual=1.439282
DRR23 SOLE view=front_l error_from_footprint_old=6.496204px new=9.349890px FAIL
DRR23 SIZE facing=front reflection=r scale=2.79000 drawn_h=224.430 hero_h=106.921 ratio_to_hero=2.0990 soles_shift=13.343 FAIL
DRR23 LIVE SCALE view=front_r expected=1.500000 actual=1.439282
DRR23 SOLE view=front_r error_from_footprint_old=6.496199px new=9.349898px FAIL
DRR23 SIZE facing=rear reflection=l scale=2.49550 drawn_h=246.873 hero_h=106.921 ratio_to_hero=2.3089 soles_shift=10.503 FAIL
DRR23 LIVE SCALE view=rear_l expected=1.500000 actual=1.439283
DRR23 SOLE view=rear_l error_from_footprint_old=0.000036px new=0.000064px PASS
DRR23 SIZE facing=rear reflection=r scale=2.49550 drawn_h=246.873 hero_h=106.921 ratio_to_hero=2.3089 soles_shift=10.503 FAIL
DRR23 LIVE SCALE view=rear_r expected=1.500000 actual=1.439283
DRR23 SOLE view=rear_r error_from_footprint_old=0.000006px new=0.000040px PASS
DRR23 REAR RATIO drawn_rear/drawn_front=1.100000 PASS reflection=l
DRR23 REAR RATIO drawn_rear/drawn_front=1.100000 PASS reflection=r
DRR23 BOUNDS facing=front rect=(-190.8988, -263.6134, 381.7977, 320.3205) -> (-286.3483, -395.4200, 572.6965, 480.4808)
DRR23 BOUNDS facing=rear rect=(-153.3251, -262.9720, 306.6503, 361.1886) -> (-229.9877, -394.4580, 459.9754, 541.7829)
DRR23 BOUNDS source_union=[-156.0, -192.0, 312.0, 263.0] -> [-103.0, -142.0, 206.0, 195.0] PASS
DRR23 DERIVED view=front_l clearance_base=PASS clearance_candidate=PASS intent_w=340.000 coverage_w=224.430 shadow=PASS
DRR23 DERIVED view=front_r clearance_base=FAIL clearance_candidate=FAIL intent_w=307.000 coverage_w=224.430 shadow=PASS
DRR23 DERIVED view=rear_l clearance_base=PASS clearance_candidate=PASS intent_w=340.000 coverage_w=218.196 shadow=PASS
DRR23 DERIVED view=rear_r clearance_base=PASS clearance_candidate=PASS intent_w=340.000 coverage_w=218.196 shadow=PASS
DRR23 FIT encounter=noctyrax_depth_24 worst_top=151.805 limit=152.000 FAIL
DRR23 FIT AUTO encounter=noctyrax_depth_24 worst_top=175.532 limit=152.000 tiles=32 PASS
TODO_DESIGN_FIT encounter=noctyrax_depth_24 tile=(2, 1) view=front_l clip=walk overlap=0.195px at baseline framing
DRR23 FRAME origin=[960.0, 228.79052734375] -> [960.0, 249.40084838867188] tile_width=128.913750 -> 123.695530
DRR23 PARITY others=DIFF units=44 changed=44
DRR23 PARITY mutation=acolyte/front_l/rect.x+1px detected=true PASS
DRR23 WALK facing=front reflection=l tiles=1 max_planted_drift_old=0.000126 new=0.000153 PASS
DRR23 WALK facing=front reflection=l tiles=2 max_planted_drift_old=0.000183 new=0.000153 PASS
DRR23 WALK facing=front reflection=r tiles=1 max_planted_drift_old=0.000183 new=0.000244 PASS
DRR23 WALK facing=front reflection=r tiles=2 max_planted_drift_old=0.000183 new=0.000244 PASS
DRR23 WALK facing=rear reflection=l tiles=1 max_planted_drift_old=0.000136 new=0.000153 PASS
DRR23 WALK facing=rear reflection=l tiles=2 max_planted_drift_old=0.000252 new=0.000246 PASS
DRR23 WALK facing=rear reflection=r tiles=1 max_planted_drift_old=0.000136 new=0.000164 PASS
DRR23 WALK facing=rear reflection=r tiles=2 max_planted_drift_old=0.000136 new=0.000164 PASS
```

### Both cache extractions

```text
DRR23 PINS shadow front geometry=b216e4760f75b43b01d1a81089afc8ede84c54c974846cc5942202f14fb6b21c -> b216e4760f75b43b01d1a81089afc8ede84c54c974846cc5942202f14fb6b21c source=9295d45cd1e77d5d0f930cf9f306b0619fd3a21e6b0c520f55315cd38b096064 -> 9295d45cd1e77d5d0f930cf9f306b0619fd3a21e6b0c520f55315cd38b096064
DRR23 PINS shadow rear geometry=10b3a07de90b941109c4aa7507e52db6148c835068032bda240fc077556eda4d -> 10b3a07de90b941109c4aa7507e52db6148c835068032bda240fc077556eda4d source=8d8bfa9b244f3b530864ba4ef8f9b7c334b71cf00276b426456c2dcb6530dd52 -> 8d8bfa9b244f3b530864ba4ef8f9b7c334b71cf00276b426456c2dcb6530dd52
DRR23 SHADOW rebuilt=2 changed=false PASS
```

### Native rehearsal receipts and output directory guard

```text
DRR23 CAPTURE DRY dragon=noctyrax images=13 walks=8 PASS
DRR23 CAPTURE DRY dragon=noctyrax images=13 walks=8 PASS
DRR23 CAPTURE DRY dragon=tharokh images=1 walks=0 PASS
DRR23 NATIVE CONTRACT DRY images=27 PASS
DRR23 native output is nonempty: /Users/borgerding/workspace/Labyrinth.worktrees/drr-23/output/drr23/native-dry-verified
```

### Screen pixels per art pixel

| Actor | Front scale relative to hero | Rehearsal front screen px / art px |
| --- | ---: | ---: |
| Player | 1.000 | 0.4996 |
| Vyraketh | 1.760 | 0.8794 |
| Tharokh | 2.350 | 1.1741 |
| Iskaldra | 1.780 | 0.8893 |
| Vaeloryx | 1.820 | 0.9093 |
| Zekarion | 2.960 | 1.4789 |
| Noctyrax | 2.790 | 1.3940 |

## Focused tests

| Check | Exact result |
| --- | --- |
| drr-18 focused Godot scopes | `DRR18 FOCUSED GODOT PASS checks=3367 failures=0` |
| Intent owner-feet | `PT15 OWNER FEET RESULT: PASS (55 assertions; 0 failures)` |
| Threats at rest and intent compass | `THREATS AT REST TEST RESULT: PASS (15386 assertions; includes compass suite)` |
| `python3 tools/process_board_density.py --check --only noctyrax` | `CHECK-OK` |
| `python3 -m unittest tests.test_approved_content_manifest` | `Ran 1 test in 12.092s`, `OK` |
| `python3 tests/test_art_identity_gate.py` on the base before the scale edit | `Ran 113 tests in 134.119s`, `OK` |
| `python3 tests/test_art_identity_gate.py` with the new scale | `Ran 113 tests in 75.498s`, `FAILED (failures=1)` |
| `python3 tests/test_ui_identity_lint.py` | `Ran 25 tests in 6.580s`, `OK` |
| `python3 tests/test_rules_text_lint.py` | `Ran 3 tests in 0.071s`, `OK`, `PASS: Rules text lint (16 existing hits)` |
| `tools/run_python_suite.py --shards 4 --changed-since af6667140` | `Ran 196 tests in 27.104s`, `OK`. The default group selected 23 modules. The sandbox denied the optional write to the shared timing cache. |

The art-identity test's failing line is
`FAIL assets/units/noctyrax_cutout/front/rest.png: height_drawn=449.19 outside [226, 255]`.
The approved front exception certifies exactly 299.46000000000004 at
the previous scale. The scale-derived check exits 1 for the measured
geometry failures. Logs and JSON are under [output/drr23](../../output/drr23).
The fixture generator and verifier completed for Noctyrax and Tharokh.
The headless Noctyrax runs logged the baseline `Missing icon texture: light`
message.

## Proof for the design owner

Run this in a macOS window session. The script validates the base HEAD,
reuses the same verified encounter state for branch and base, then captures
with cel look and normal motion into an exact 1920×1080 SubViewport at 100%
UI scale. It records four rests, the rear claw near contact and eight
frames from one rear tile step on each side. The release fixture supplies
one Tharokh reference with the hero adjacent. The capture contract requires
every PNG, verifies dimensions and records each SHA-256. The script writes
`front-base-left-branch-right.png`, `rear-base-left-branch-right.png`
and `walk-base-left-branch-right.png` in the chosen output directory,
with source frames under `base/`, `branch/` and `release/`.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-23 && tools/drr23/native.sh "$PWD/output/drr23/owner-native" --base-checkout ../drr-18 --release-checkout ../release
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-23 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-23 --run-id drr23-owner-encounter --manifest "$PWD/output/drr23/owner-encounter.json" --scenario dragon --dragon-id noctyrax --dragon-case encounter --dragon-depth 24 --launch
```

The matched headless rehearsal wrote 27 planned frame receipts in
[output/drr23/native-dry-framing](../../output/drr23/native-dry-framing).
Native image paths and digests are pending the windowed run. The rests
and their recorded density bindings are current, as verified by
`CHECK-OK`. Rest rebake and `--record-rests` are unnecessary for this
scale change.

The headless fit, size and placement receipts can be reproduced with
these commands after replacing `output/drr23/recheck` with a fresh output
directory as needed.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-23
out="$PWD/output/drr23/recheck"
tools/drr23/native.sh "$out" --base-checkout ../drr-18 --release-checkout ../release --dry-run
python3 tools/godot_task_runner.py --task-id drr-23 --stream -- godot --headless --path . --script tools/drr23/sample_bounds.gd -- "$out/poses.json"
python3 tools/drr23/bounds.py "$out/poses.json" "$out/bounds.json"
fixture=$(python3 tools/drr18/finalize_fight.py --fixture-log "$out/noctyrax-fixture.log")
for side in base branch; do
    project=.
    if [ "$side" = base ]; then project=../drr-18; fi
    LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --project "$project" --task-id drr-23 --timeout 120 --stream -- godot --headless --fixed-fps 60 --path . --script "$PWD/tools/drr23/geometry.gd" -- --dry-run --fixture "$fixture" --take-result "$out/$side-live.json" --geometry "$out/$side-geometry.json" --bounds "$out/bounds.json"
done
python3 tools/drr23/verify.py "$out" --captures "$out"
```

## Files changed

| File | Change |
| --- | --- |
| `data/enemies.json` | Noctyrax's front scale. |
| `scripts/actor_presentation.gd` | Noctyrax's sampled source action envelope. |
| `scripts/noctyrax_cutout/renderer.gd` | Keeps the approved path timing as the art scale changes. |
| `tests/approved_asset_pins.json` | Noctyrax's approved enemy art scale. |
| `spec/assets/board_pixel_density/registry.json` | Noctyrax's relative front and rear draw scales. |
| `spec/assets/board_pixel_density/report.md` | Updates the two Noctyrax rows from the registered art. |
| `spec/noctyrax_cutout_runtime.md` | Dated registration, timing, bounds and fit note. |
| `tools/drr23/sample_bounds.gd`, `sample_bounds.gd.uid`, `bounds.py` | Production transform sampling and CPU painted-texel bounds. |
| `tools/drr23/geometry.gd`, `geometry.gd.uid`, `verify.py` | Live size, fit, HUD, shadow, roster parity, pin, pixel and drift receipts. |
| `tools/drr23/shadow.gd`, `shadow.gd.uid` | Scoped replay of the source shadow extractor. |
| `tools/drr23/capture.gd`, `capture.gd.uid`, `fixed_godot.sh`, `native.sh`, `native_receipts.py` | Matched capture setup, runner contract, receipt checks and frame sheets. |
| `tools/drr23/result.md` | Implementation and proof record. |

## Chosen defaults

- The proof samples at 60 Hz with the drr-09 half-source-pixel raster
  allowance. Relative scale comparisons use 0.00001 and the independent
  footprint-centroid check uses 0.001 px.
- The matched capture uses the production boss start (4, 3), an adjacent
  hero on the requested facing, rear-left for the claw and walk strip,
  normalized claw phase 0.50 as the earliest contact witness, and eight
  evenly spaced travel thresholds. Tharokh uses the depth-4 encounter.
- The proof waits up to 600 fixed frames for encounter readiness and action
  samples. The visual runner uses a 120-second timeout. Gait endpoint and
  cycle-count comparisons use 0.002 and sample comparisons use 0.0001.

## Open issues and TODO_DESIGN

- `TODO_DESIGN_FIT` — The original depth-24 framing breaches the header
  reservation by 0.195 px at (2, 1). The existing fit yields a different
  board projection and the required other-unit placement parity fails.
- `TODO_DESIGN_SOLES` — The base front's fitted pivot and the painted
  centroid are different. Holding the old painted sole point and placing
  that centroid at the footprint centre require separate decisions. The
  candidate uses the approved fitted pivot.
- `TODO_DESIGN_HEIGHT_CERTIFICATE` — The live art-identity lint reads the
  new 449.19 px front height and requires an updated approval record.
- Reflected front HUD clearance mismatches the painted rectangle on both
  the base and candidate. Rear clearance and shadow extraction pass.
- The actual cel-look size ladder, claw-trail read and walk frames require
  the native captures. No macOS window-server calls were made here.

## Round 1

Front scale 2.93 produces a 231.461 px body against a 105.002 px hero, or
2.2043×. The rear is 254.607 px with the 1.100000 height ratio. The
established registrations, vertical offset 10 and clip clock carry
through round 1. The 1,380-pose re-derivation yields the same source
action rectangle as round 0. Both cached texture shadow extractions
match their existing source records. Decoded pixels match for 304/304 PNGs.

### Acceptance results

1. **Size, pins and shadows pass.** The front render and density pins move
   from 2.79 to 2.93. The rear density moves from 2.4955 to
   2.6207222222222226 using the existing multiplier. `ACTION_BOUNDS`
   remains `Rect2(-103, -142, 206, 195)` in source units. The proof
   prints both scale-dependent projections.
2. **Production refit passes.** The body envelope and expanded intent
   are checked at all 32 reachable origins in all four views. The
   worst top is y=175.893 at (2, 1) and the header ends at y=152.000.
   The fitted width shrinks by 5.770% against `af6667140`.
   The full authored roster probe measures 1,230 cases, including
   1,073 regular entries with their distinct token/cap rosters, 94
   legacy selections, 51 enabled special cases, six bosses and six
   guardians. The probe uses representative production grids and compares
   tile width, origin and every projected tile exactly. The source-scope
   check confirms that the production fitter and all other enemy rows
   match the base across other generated layouts. The Last Eclipse is
   the sole Noctyrax encounter. The hero and both veilbound acolytes match
   in board-space anchors, draw and shadow geometry. Literal HUD parity
   differs because the production health bars and clearance are fixed
   in screen pixels. The acolyte bar is 138 px in both runs, or
   1.070483 → 1.136037 tiles. The 1 px mutation is caught.
3. **Sole centroid passes for all views.** The front centroid is
   0.079381 tile from the footprint centre and all four claws pass.
   Both rear centroids stay at the footprint centre. In each rear
   reflection, seven painted texel centres from the near foreclaw's
   bottom three rows fall beyond the 2×2 footprint. Both rear footprint
   checks therefore record 3/4. The approved scale and rear registration
   are applied in these measurements.
4. **Height certificate passes.** The gate measured 471.73 for the
   front and the supplied `noctyrax-back-rig` exception is in the
   certified adoption candidate and its live registry row. The rear
   legacy record measures 518.903 at the new effective scale. Its
   active legacy path checks decoded pixels and has no height band.
5. **`TODO_DESIGN_HUD_REFLECT`.** The shared front clearance query uses
   the neutral rest rectangle for the reflected view, placing its left edge
   36.661 px too far right on the base and 54.418 px too far right at
   2.93. The actual intent is on screen, with width 307 px on the left
   versus 340 px in the right-hand staggered layout, but its line
   rectangles cover 3,266 painted texel centres on the base and 2,055
   at 2.93. The native script explicitly expands the HUD in the
   reflected-front rest take so the actual text and icon overlap can
   be inspected.

### Round-1 proof lines

```text
DRR23 ART HEIGHT front scale=2.930000000000 height_drawn=471.730000
DRR23 ART HEIGHT rear scale=2.620722222222 height_drawn=518.903000
DRR23 ACTION union=[-103, -142, 206, 195] view_clips=20 pose_samples=1380
DRR18 LIVE HEADLESS task fight_views=4
DRR18 LIVE HEADLESS task fight_views=4
DRR23 FRAME SAMPLES encounters=1230 distinct_fit_inputs=985
DRR23 FRAME SAMPLES encounters=1230 distinct_fit_inputs=985
DRR23 PINS enemies.noctyrax.art_scale 2.79 -> 2.93
DRR23 PINS enemies.noctyrax.art_offset_y 10 -> 10
DRR23 PINS approved_asset_pins.enemy_art.noctyrax.art_scale 2.79 -> 2.93
DRR23 PINS density.noctyrax.r 2.79 -> 2.93
DRR23 PINS density.noctyrax.rear.art_scale 2.4955 -> 2.6207222222222226
DRR23 PIXELS unchanged=304/304
DRR23 SIZE facing=front reflection=l scale=2.93000 drawn_h=231.461 hero_h=105.002 ratio_to_hero=2.2043 PASS
DRR23 LIVE SCALE view=front_l expected=1.484369 actual=1.484370
DRR23 SOLES facing=front reflection=l centroid_from_footprint_old=0.050392 new=0.079381 feet_in_footprint=4/4 PASS
DRR23 SIZE facing=front reflection=r scale=2.93000 drawn_h=231.461 hero_h=105.002 ratio_to_hero=2.2043 PASS
DRR23 LIVE SCALE view=front_r expected=1.484369 actual=1.484370
DRR23 SOLES facing=front reflection=r centroid_from_footprint_old=0.050392 new=0.079381 feet_in_footprint=4/4 PASS
DRR23 SIZE facing=rear reflection=l scale=2.62072 drawn_h=254.607 hero_h=105.002 ratio_to_hero=2.4248 PASS
DRR23 LIVE SCALE view=rear_l expected=1.484369 actual=1.484370
DRR23 SOLES facing=rear reflection=l centroid_from_footprint_old=0.000000 new=0.000000 feet_in_footprint=3/4 FAIL
DRR23 SOLE SPILL facing=rear reflection=l paw=claw_fore_near art_texel_centres=7
DRR23 SIZE facing=rear reflection=r scale=2.62072 drawn_h=254.607 hero_h=105.002 ratio_to_hero=2.4248 PASS
DRR23 LIVE SCALE view=rear_r expected=1.484369 actual=1.484370
DRR23 SOLES facing=rear reflection=r centroid_from_footprint_old=0.000000 new=0.000000 feet_in_footprint=3/4 FAIL
DRR23 SOLE SPILL facing=rear reflection=r paw=claw_fore_near art_texel_centres=7
DRR23 REAR RATIO drawn_rear/drawn_front=1.100000 PASS reflection=l
DRR23 REAR RATIO drawn_rear/drawn_front=1.100000 PASS reflection=r
DRR23 BOUNDS facing=front rect=(-190.8988, -263.6134, 381.7977, 320.3205) -> (-300.7170, -415.2619, 601.4340, 504.5909)
DRR23 BOUNDS facing=rear rect=(-153.3251, -262.9720, 306.6503, 361.1886) -> (-241.5283, -414.2516, 483.0566, 568.9692)
DRR23 BOUNDS source_union=[-156.0, -192.0, 312.0, 263.0] -> [-103.0, -142.0, 206.0, 195.0] PASS
DRR23 DERIVED view=front_l clearance_base=PASS clearance_candidate=PASS intent_w=340.000 coverage_w=231.461 shadow=PASS
DRR23 DERIVED view=front_r clearance_base=FAIL clearance_candidate=FAIL intent_w=307.000 coverage_w=231.461 shadow=PASS
DRR23 DERIVED view=rear_l clearance_base=PASS clearance_candidate=PASS intent_w=307.000 coverage_w=225.031 shadow=PASS
DRR23 DERIVED view=rear_r clearance_base=PASS clearance_candidate=PASS intent_w=340.000 coverage_w=225.031 shadow=PASS
DRR23 HUD REFLECT base clearance_x=960.337 expected_x=923.676 dx=36.661 intent_w_l=340.000 intent_w_r=307.000 painted_texel_centres_under_lines=3266 onscreen=true
DRR23 HUD REFLECT branch clearance_x=927.497 expected_x=873.079 dx=54.418 intent_w_l=340.000 intent_w_r=307.000 painted_texel_centres_under_lines=2055 onscreen=true
TODO_DESIGN_HUD_REFLECT shared_front_clearance_uses_neutral_rest
DRR23 FIT encounter=noctyrax_depth_24 worst_top=175.893 limit=152.000 PASS
DRR23 FIT WITNESS tiles=32 at=(2, 1) view=front_l clip=walk violations=0
DRR23 FRAME origin=[960.0, 228.79052734375] -> [960.0, 258.171630859375] tile_width=128.913750 -> 121.474907 shrink=5.770%
DRR23 PARITY others_board_space=DIFF units=3
DRR23 PARITY DIFF actor=enemy_2 field=health_bar
DRR23 PARITY DIFF actor=enemy_2 field=hud_clear
DRR23 PARITY DIFF actor=enemy_3 field=health_bar
DRR23 PARITY DIFF actor=enemy_3 field=hud_clear
DRR23 PARITY DIFF actor=player field=health_bar
DRR23 PARITY DIFF actor=player field=hud_clear
DRR23 BODY PARITY anchors_draw_shadow=MATCH units=3
DRR23 HUD SCALE actor=enemy_2 width_px=138.000->138.000 width_tiles=1.070483->1.136037
DRR23 HUD SCALE actor=enemy_3 width_px=138.000->138.000 width_tiles=1.070483->1.136037
DRR23 HUD SCALE actor=player width_px=142.000->142.000 width_tiles=1.101512->1.168966
DRR23 PARITY mutation=enemy_2/front_l/rect.x+1px detected=true PASS
DRR23 PARITY catalog_rows=44 sampled_views=4
DRR23 WALK facing=front reflection=l tiles=1 max_planted_drift_old=0.000126 new=0.000136 PASS
DRR23 WALK facing=front reflection=l tiles=2 max_planted_drift_old=0.000183 new=0.000136 PASS
DRR23 WALK facing=front reflection=r tiles=1 max_planted_drift_old=0.000183 new=0.000244 PASS
DRR23 WALK facing=front reflection=r tiles=2 max_planted_drift_old=0.000183 new=0.000244 PASS
DRR23 WALK facing=rear reflection=l tiles=1 max_planted_drift_old=0.000136 new=0.000220 PASS
DRR23 WALK facing=rear reflection=l tiles=2 max_planted_drift_old=0.000252 new=0.000220 PASS
DRR23 WALK facing=rear reflection=r tiles=1 max_planted_drift_old=0.000136 new=0.000193 PASS
DRR23 WALK facing=rear reflection=r tiles=2 max_planted_drift_old=0.000136 new=0.000193 PASS
DRR23 FRAME PARITY encounters=1229 identical=1229/1229
DRR23 FRAME CONTAINS_NOCTYRAX encounter=boss/noctyrax name=The Last Eclipse
DRR23 FRAME SCOPE changed_enemy_rows=noctyrax shared_fitter_projection=PASS
DRR23 ARTGATE exceptions=front[height_drawn=471.730000@noctyrax-back-rig,edge_light_share=0.093190@dragon-fangs] rear=legacy test=PASS
DRR23 PINS shadow front geometry=b216e4760f75b43b01d1a81089afc8ede84c54c974846cc5942202f14fb6b21c -> b216e4760f75b43b01d1a81089afc8ede84c54c974846cc5942202f14fb6b21c source=9295d45cd1e77d5d0f930cf9f306b0619fd3a21e6b0c520f55315cd38b096064 -> 9295d45cd1e77d5d0f930cf9f306b0619fd3a21e6b0c520f55315cd38b096064
DRR23 PINS shadow rear geometry=10b3a07de90b941109c4aa7507e52db6148c835068032bda240fc077556eda4d -> 10b3a07de90b941109c4aa7507e52db6148c835068032bda240fc077556eda4d source=8d8bfa9b244f3b530864ba4ef8f9b7c334b71cf00276b426456c2dcb6530dd52 -> 8d8bfa9b244f3b530864ba4ef8f9b7c334b71cf00276b426456c2dcb6530dd52
DRR23 SHADOW rebuilt=2 changed=false PASS
DRR23 CAPTURE DRY dragon=noctyrax images=13 walks=8 PASS
DRR23 CAPTURE DRY dragon=noctyrax images=13 walks=8 PASS
DRR23 CAPTURE DRY dragon=tharokh images=1 walks=0 PASS
DRR23 NATIVE CONTRACT DRY images=27 PASS
DRR23 native output is nonempty: /Users/borgerding/workspace/Labyrinth.worktrees/drr-23/output/drr23/round1/native-dry
```

### Round-1 screen pixels per art pixel

| Actor | Front scale relative to hero | Rehearsal front screen px / art px |
| --- | ---: | ---: |
| Player | 1.000 | 0.4907 |
| Vyraketh | 1.760 | 0.8636 |
| Tharokh | 2.350 | 1.1531 |
| Iskaldra | 1.780 | 0.8734 |
| Vaeloryx | 1.820 | 0.8930 |
| Zekarion | 2.960 | 1.4524 |
| Noctyrax | 2.930 | 1.4376 |

### Round-1 focused tests

| Check | Observed result |
| --- | --- |
| drr-18 focused Godot | `DRR18 FOCUSED GODOT PASS checks=3367 failures=0` |
| Intent owner-feet | `PT15 OWNER FEET RESULT: PASS (55 assertions; 0 failures)` |
| Threats at rest | `THREATS AT REST TEST RESULT: PASS (15386 assertions; includes compass suite)` |
| Density `--check --only noctyrax` | `CHECK-OK` |
| Approved content manifest | `Ran 1 test in 16.980s`, `OK` |
| Art identity | `Ran 113 tests in 89.124s`, `OK` |
| UI identity lint | `Ran 25 tests in 6.600s`, `OK` |
| Python default group | `Ran 196 tests in 32.403s`, `OK`. 23 modules selected. The optional shared timing-cache write was denied. |
| Matched native rehearsal | `DRR23 NATIVE CONTRACT DRY images=27 PASS` |
| Combined proof comparator | Exit 1 for rear footprint spill and fixed-pixel HUD geometry under literal board-space parity. |

### Round-1 changed files

| File | Change |
| --- | --- |
| `data/enemies.json` | Front draw scale 2.93. |
| `tests/approved_asset_pins.json` | Noctyrax enemy art scale pin. |
| `spec/assets/board_pixel_density/registry.json`, `report.md` | Front and rear relative scale records and their regenerated report rows. |
| `spec/art_identity/adoptions/noctyrax/front/candidate_entries.json`, `spec/art_identity/registry.json` | Certified front height and exception plus current rear legacy scale and height. |
| `spec/noctyrax_cutout_runtime.md` | Round-1 scale and refit outcomes. |
| `tools/drr23/height_certificate.py` | Scoped measurement and adoption of the certified candidate row. |
| `tools/drr23/bounds.py` | Retains each claw's bottom three painted rows in the geometry receipt. |
| `tools/drr23/geometry.gd`, `verify.py` | Production footprint outline, expanded intent geometry, real fight roster parity, exact catalog framing comparison and updated proof output. |
| `tools/drr23/encounter_frames.gd`, `encounter_frames.gd.uid` | Enumerates the authored rosters and samples the production framing function. |
| `tools/drr23/capture.gd` | Expands the boss intent at rest and verifies it exists in every Noctyrax view. |
| `tools/drr23/result.md` | Appends the round-1 evidence. |

### Round-1 chosen proof defaults

The framing catalog uses seed 7262026, one ordinary grid and one boss grid
from the existing room generator, and the 1920×1080 detached framing
rectangles. Board-space float comparisons allow 0.00001 tile. The sole
check projects the painted texel centres against the convex hull of the
four actual footprint tile polygons. The HUD diagnosis counts source
texel centres under live intent line rectangles. The real-renderer
capture supplies the final text and icon appearance.

### Round-1 proof for the design owner

The receipts are under [output/drr23/round1](../../output/drr23/round1).
The headless rehearsal verified 27 planned frames. Windowed capture
will place the original 1920×1080 frames, digest lines and matched sheets
under `output/drr23/round1/owner-native`.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-23 && tools/drr23/native.sh "$PWD/output/drr23/round1/owner-native" --base-checkout ../drr-18 --release-checkout ../release
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-23 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-23 --run-id drr23-r1-owner-encounter --manifest "$PWD/output/drr23/round1/owner-encounter.json" --scenario dragon --dragon-id noctyrax --dragon-case encounter --dragon-depth 24 --launch
```

## Round 2

Resolved the working files for the merge of `93bf6a28c` into
`094924bbb`. The pre-existing unmerged index entries are preserved for
the owner. The incoming content was already staged when this round
started.

### Conflicts and changes

| File and hunk | Resolution |
| --- | --- |
| `scripts/actor_presentation.gd` · `PROFILES` and `facing_scale_factor` | Kept the Noctyrax rear registration and 0.894444444444 ratio, Vyraketh's registration, release's Zekarion profile and Tharokh's renderer scale. The scale helper accepts both `rear_scale_factor` and `rear_scale_ratio`. |
| `scripts/combat_board_view.gd` · `_enemy_hud_actor_clear_rect`, both rear branches | Kept generic rear-rest bounds, Zekarion's explicit rear HUD path and the legacy rear shoulder. Applied the exact hud-05 script change to the generic front clearance tail. Vyraketh's scoped front path retains the same rectangle in all four views. |
| `scripts/combat_board_view.gd` · `_unit_draw_rect_for_center` and `_unit_draw_rect_for_texture` | Applied generic rear scale in the baked rear texture rect exactly once. Kept Zekarion's explicit rear-rest texture path and its separate live rect, plus Tharokh's renderer-derived scale. |
| `scripts/combat_board_view.gd` · `_draw_unit_shadow` and `_unit_shadow_draw_geometry` | Kept the single rear renderer/mirror lookup and the shared silhouette-reflection path. |
| `scripts/combat_board_view.gd` · `DRAGONS_WITH_PRODUCTION_REAR_REST` and `_ensure_unit_assets_for_type` | Removed the automatically combined duplicate declaration and loader. One table and loader serve both production rear rigs and queue each rear shadow. |
| `assets/generated/unit_shadow_cache.res` | Started from the `93bf6a28c` cache. Copied the generator's two Noctyrax rest entries and source fingerprints from scratch output. The saved binary was reloaded and all 67 remaining entries were compared byte for byte. |
| `spec/art_identity/adoptions/noctyrax/rear/candidate_entries.json` · `assembly` and `exceptions` | Updated the parts digest from `27cd68c0350ba654443db9fb7e5a9f1a8308ea4043b2f773dedc037e608585c6` to `18bc554794a704852a91b46ac356f4cfd9d831dd5244c129f06ef64c710f11ea` and the measured height from 329.406 to 518.903. The candidate remains inactive. |
| `tools/drr23/merge_shadow.gd` and `.gd.uid` | Added the two-entry cache rebuild and verification tool and its Godot UID. |
| `tools/drr23/compare_round2.py` | Added the reference comparison and overlap witness. |
| `tools/drr23/result.md` | Appended this section. |

The merge presented these three conflicted files. The declaration audit
returned zero duplicates in each script. Existing typed arrays retain
their assignments.
Noctyrax's scale remains 2.93 with offset 10 and his PNGs match
`094924bbb`. The Last Eclipse retains the accepted 5.77% board pullback
and the previously measured seven rear foreclaw texel centres outside
the footprint. The probe rechecked all 32 origins and found the same
worst top edge of y=175.893, 23.893 px below the header.

The live probes compared Noctyrax to `094924bbb`, Vyraketh to
`93bf6a28c`, and Tharokh, Iskaldra, Vaeloryx and Zekarion to
`4936e0cae`. Each pose receipt covers the draw scale and rect,
registration anchors, framing, texture and contact shadows, HUD
clearance, boss bar and production caption geometry. All five generic
reflected-front clearances follow `62bd62bde`, including Zekarion's
unchanged value. For Noctyrax, the raw hud-05 rectangle uses the smaller
release scale. The 2.93 reference projects its reflected alpha bounds
about the registered root on the fitted board. The merged rectangle
matches that projection. The expanded HUD witness measures overlap
with the union of the individual intent line rectangles. The remaining
27 texel centres fall within that union with the exact hud-05 logic.

### Proof lines

```text
DRR23 PARSE scripts/combat_board_view.gd exit=0 PASS
DRR23 DECLARATIONS scripts/actor_presentation.gd duplicates=0 PASS
DRR23 DECLARATIONS scripts/combat_board_view.gd duplicates=0 PASS
DRR23 GIT unmerged_index=UNCHANGED PASS
DRR23 WHITESPACE PASS
DRR23 ART noctyrax_png_files=UNCHANGED PASS
DRR23 FIT encounter=noctyrax_depth_24 worst_top=175.893 limit=152.000 PASS
DRR23 FIT WITNESS tiles=32 at=(2, 1) view=front_l clip=walk violations=0
DRR23 SOLE SPILL facing=rear reflection=l paw=claw_fore_near art_texel_centres=7
DRR23 SOLE SPILL facing=rear reflection=r paw=claw_fore_near art_texel_centres=7
DRR23 SHADOW entries=69 noctyrax=REBUILT others_identical=67/67 PASS
DRR23 ASSEMBLY noctyrax rear parts=18bc554794a704852a91b46ac356f4cfd9d831dd5244c129f06ef64c710f11ea height_drawn=518.903 PASS
DRR23 PARITY dragon=noctyrax view=front reflection=l MATCH
DRR23 PARITY dragon=noctyrax view=front reflection=r DIFF hud-05=[P: (923.6764, 347.2672), S: (164.9005, 163.9319)] hud-05_at_2.93=[873.079345703125, 296.2108154296875, 240.8983154296875, 239.46063232421875] merged=[P: (873.0793, 296.2108), S: (240.8983, 239.4606)] fields=clearance allowed=hud-05
DRR23 PARITY dragon=noctyrax view=rear reflection=l MATCH
DRR23 PARITY dragon=noctyrax view=rear reflection=r MATCH
DRR23 PARITY dragon=vyraketh view=front reflection=l MATCH
DRR23 PARITY dragon=vyraketh view=front reflection=r MATCH
DRR23 PARITY dragon=vyraketh view=rear reflection=l MATCH
DRR23 PARITY dragon=vyraketh view=rear reflection=r MATCH
DRR23 PARITY dragon=tharokh view=front reflection=l MATCH
DRR23 PARITY dragon=tharokh view=front reflection=r DIFF hud-05=[P: (883.3901, 333.4386), S: (235.6389, 203.6094)] merged=[P: (883.3901, 333.4386), S: (235.6389, 203.6094)] fields=clearance allowed=hud-05
DRR23 PARITY dragon=tharokh view=rear reflection=l MATCH
DRR23 PARITY dragon=tharokh view=rear reflection=r MATCH
DRR23 PARITY dragon=iskaldra view=front reflection=l MATCH
DRR23 PARITY dragon=iskaldra view=front reflection=r DIFF hud-05=[P: (903.5274, 309.1413), S: (211.1816, 214.9268)] merged=[P: (903.5274, 309.1413), S: (211.1816, 214.9268)] fields=clearance allowed=hud-05
DRR23 PARITY dragon=iskaldra view=rear reflection=l MATCH
DRR23 PARITY dragon=iskaldra view=rear reflection=r MATCH
DRR23 PARITY dragon=vaeloryx view=front reflection=l MATCH
DRR23 PARITY dragon=vaeloryx view=front reflection=r DIFF hud-05=[P: (929.3923, 393.7263), S: (171.139, 124.397)] merged=[P: (929.3923, 393.7263), S: (171.139, 124.397)] fields=clearance allowed=hud-05
DRR23 PARITY dragon=vaeloryx view=rear reflection=l MATCH
DRR23 PARITY dragon=vaeloryx view=rear reflection=r MATCH
DRR23 PARITY dragon=zekarion view=front reflection=l MATCH
DRR23 PARITY dragon=zekarion view=front reflection=r MATCH hud-05=[P: (927.8412, 333.9652), S: (211.0175, 211.0175)] merged=[P: (927.8412, 333.9652), S: (211.0175, 211.0175)]
DRR23 PARITY dragon=zekarion view=rear reflection=l MATCH
DRR23 PARITY dragon=zekarion view=rear reflection=r MATCH
DRR23 HUD_REFLECT noctyrax reflected_front painted_texels_under_intent before=2055 after=27
```


### Test results

| Check | Observed result |
| --- | --- |
| Godot script parse | `--check-only` exit code 0. |
| Focused actor presentation and board layout | `RD02 FOCUSED: PASS (5472 checks, 0 failures)`. As on the recorded release proof, Godot printed the shot FX shader diagnostic `SHADER ERROR: Expected a positive integer constant.` and shutdown resource warnings. |
| Art identity | `Ran 113 tests in 115.551s` · `OK`. |
| Approved-content manifest | `Ran 1 test in 17.667s` · `OK` on the isolated retry. The first run timed out at 30 seconds in the headless pack smoke test during the parallel parity batch. |
| Full board density | `CHECK-OK`. |
| UI identity | `Ran 25 tests in 17.589s` · `OK`. |
| Python default group, four shards during parity | `SELECTED MODULES: 23 of 59` · `Ran 196 tests in 183.723s` · `FAILED (failures=8, errors=1)`. |
| Python default group, four-shard retry | `Ran 196 tests in 160.567s` · `FAILED (failures=6, errors=3)`. |
| Python default group, serial retry | `Ran 196 tests in 209.695s` · `FAILED (failures=2)`. |
| Program log ordering, isolated in the worktree | `Ran 1 test in 15.860s` and `Ran 1 test in 16.039s` · both `FAILED (failures=1)` at the 15-second limit. |
| Program log ordering, isolated project controls | Pre-merge source `Ran 1 test in 4.611s` · `OK`. Merged source `Ran 1 test in 5.176s` · `OK`. |

The serial run still hit the 30-second approved-content pack smoke
timeout and the 15-second
`test_real_parent_prints_whole_logs_in_manifest_order` timeout. The
approved-content test passed in isolation. The log-order test passed
with both source revisions in separate scratch project roots containing
the same imported assets, class cache and UID cache. The ordinary
worktree invocation still timed out. The parallel failures also
included child-start and demo export timeouts. The sandbox denied the
optional shared timing-cache update. The three default-group logs are
`python-default-first.log`, `python-default.log` and
`python-default-serial.log` in the Round 2 output directory.

The probes exited 0. The old hud-05 Noctyrax reference logged its
`Missing icon texture: light` diagnostic while mounting the fight. Both
reference and merged receipts contain all four views. The generator
reported `entries=69 sources=69`.

### Commands

Run from the drr-23 worktree. The exact headless receipt commands are
below. Logs, the probe launch helper, the Git-read-only parent project
materializer, the cached action-bounds input and before/after receipts
are under [output/drr23](../../output/drr23). The parent project copies
changed source blobs from `094924bbb` and links unchanged files from the
current worktree. The six saved encounters are the verified fixtures
from drr-24 round 2. All references use the same respective save and
1920×1080, 100% UI geometry.

```sh
out="$PWD/output/drr23/round2"
git ls-files -u > "$out/index-before.txt"

python3 tools/godot_task_runner.py --task-id drr-23 --stream -- godot \
  --headless --path . --check-only --script scripts/combat_board_view.gd
git show 93bf6a28c:assets/generated/unit_shadow_cache.res > "$out/drr24-shadow.res"
python3 tools/godot_task_runner.py --task-id drr-23 --stream -- godot \
  --headless --path . --script tools/generate_unit_shadow_cache.gd -- --output "$out/generated-shadow.res"
python3 tools/godot_task_runner.py --task-id drr-23 --stream -- godot \
  --headless --path . --script tools/drr23/merge_shadow.gd -- "$out/drr24-shadow.res" "$out/generated-shadow.res"
python3 tools/godot_task_runner.py --task-id drr-23 --stream -- godot \
  --headless --path . --script output/drr23/make_uids.gd -- tools/drr23/merge_shadow.gd

python3 "$out/parent_project.py"
probe="$out/parity_runs.sh"
for dragon in vyraketh tharokh vaeloryx iskaldra zekarion noctyrax; do
  "$probe" merged "$PWD" "$dragon"
done
"$probe" parent "$out/noctyrax-parent" noctyrax
"$probe" parent "$(cd ../drr-24 && pwd)" vyraketh
for dragon in tharokh vaeloryx iskaldra zekarion; do
  "$probe" parent "$(cd ../release && pwd)" "$dragon"
done
for dragon in noctyrax tharokh vaeloryx iskaldra zekarion; do
  "$probe" hud "$(cd ../hud-05 && pwd)" "$dragon"
done
# parity_runs.sh calls the following command for its receipt name, project and dragon.
# LABYRINTH_TASK_ID=drr-23 LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py \
#   --project "$project" --task-id drr-23 --stream -- godot --headless --fixed-fps 60 \
#   --path "$project" --script "$PWD/tools/drr24/merge_parity.gd" -- --dragon "$dragon" \
#   --fixture "$(cat "../drr-24/output/drr24/round2/$dragon-fixture.path")" \
#   --take-result "$out/$side-$dragon.json"

fixture="$(cat ../drr-24/output/drr24/round2/noctyrax-fixture.path)"
for side in parent merged; do
  project="$PWD"
  if [ "$side" = parent ]; then project="$out/noctyrax-parent"; fi
  LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --project "$project" \
    --task-id drr-23 --stream -- godot --headless --fixed-fps 60 --path "$project" \
    --script "$PWD/tools/drr23/geometry.gd" -- --dry-run --fixture "$fixture" \
    --take-result "$out/$side-hud-live.json" --geometry "$out/$side-hud-geometry.json" \
    --bounds "$PWD/output/drr23/round1/bounds.json"
done
python3 tools/drr23/compare_round2.py "$out"

PYTHONPATH=tools python3 - <<'PY'
from pathlib import Path
import art_identity_gate as gate

root = Path.cwd()
kit = root / "spec/art_identity/adoptions/noctyrax/rear/kit.json"
row, = gate.read_json(kit.with_name("candidate_entries.json"))
failures = gate.validate_adoption(row, gate.read_json(kit), kit, root)
if failures:
    raise SystemExit("\n".join(failures))
registry = gate.read_json(root / "spec/art_identity/registry.json")
active, = (entry for entry in registry["entries"] if entry["path"] == row["path"])
height = gate.measure(root / row["path"], active["art_scale"], row["kind"], row["anatomy"])["height_drawn"]
assert height == row["exceptions"][0]["value"]
print(f"DRR23 ASSEMBLY noctyrax rear parts={row['assembly']['density_parts_pixel_sha256']} height_drawn={height:.3f} PASS")
PY

python3 tools/godot_task_runner.py --task-id drr-23 --stream -- godot \
  --headless --path . --script tools/rd02/focused_checks.gd
python3 tests/test_art_identity_gate.py
LABYRINTH_TASK_ID=drr-23 python3 -m unittest tests.test_approved_content_manifest
LABYRINTH_TASK_ID=drr-23 python3 -m unittest \
  tests.test_program_suite_runner.ProgramSuiteRunnerTests.test_real_parent_prints_whole_logs_in_manifest_order
# The two scratch controls call the same test with its project path overridden.
for project in "$out/noctyrax-parent" "$out/merged-project"; do
  LABYRINTH_TASK_ID=drr-23 python3 - "$project" <<'PY'
from pathlib import Path
import sys
import unittest
from tests import test_program_suite_runner as tests

project = Path(sys.argv[1])
tests.ROOT = project
tests.RUNNER = project / "tools/program_suite_runner.py"
case = tests.ProgramSuiteRunnerTests("test_real_parent_prints_whole_logs_in_manifest_order")
raise SystemExit(not unittest.TextTestRunner(verbosity=1).run(unittest.TestSuite([case])).wasSuccessful())
PY
done
python3 tools/process_board_density.py --check
python3 tests/test_ui_identity_lint.py
LABYRINTH_TASK_ID=drr-23 python3 tools/run_python_suite.py --shards 4 \
  --changed-since HEAD --output-dir "$out/python-default"
LABYRINTH_TASK_ID=drr-23 python3 tools/run_python_suite.py --shards 4 \
  --changed-since HEAD --output-dir "$out/python-default-retry"
LABYRINTH_TASK_ID=drr-23 python3 tools/run_python_suite.py --shards 1 \
  --changed-since HEAD --output-dir "$out/python-default-serial"
git diff --check
git ls-files -u | cmp - "$out/index-before.txt"
git diff --quiet 094924bbb -- assets/units/noctyrax_cutout assets/art/enemies/noctyrax.png
```

### Proof for the design owner

The windowed capture remains the existing contract. It includes the
reflected front at rest with the expanded intent visible. Round 2
executed the headless proof only.

```sh
tools/drr23/native.sh "$PWD/output/drr23/round2-owner-native" \
  --base-checkout ../drr-18 --release-checkout ../release
```

The capture writes the per-image receipts and comparison sheets in
`output/drr23/round2-owner-native`.

### Chosen defaults and open items

The only new tolerance is 0.0005 px for comparing the GDScript rect
string to the unrounded Noctyrax witness. The remaining reference fields
compare exactly. No `TODO_DESIGN_*` fields were added. The round-1
`TODO_DESIGN_HUD_REFLECT` is addressed by hud-05, with the 27 residual
texel centres recorded above. The inactive rear candidate's existing
approval and judge fields remain as recorded.
