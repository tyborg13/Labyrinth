# drr-13 Tharokh size feedback

## Requirements

1. **Front size.** The enemy definition supplies the approved 2.35 base
   scale. The live board rectangle carries it through the floor anchor,
   padded cutout draw, strike projection, inspection bounds, HUD, shadows,
   pillar occlusion and death dissolve. The action envelope reserves the
   measured width of the front at the largest point of the turn. Combat
   targeting and ground hover still use the approved two-by-two footprint.
2. **Rear size.** `REAR_BOARD_SCALE` applies 1.15 about the registered
   floor anchor in both rear orientations. The resulting rear scale is
   2.7025. The facing change still occurs at the end of hero movement.
   The factor blends over that move's final segment, reaching the new
   scale at the facing swap. The rear body, HUD, strike landmarks,
   inspection bounds and both shadows use the current factor. The
   reduced-motion path directly presents the selected rest.
3. **Board fit.** The depth-8 Worldspine Vault and 320 generated
   starts cover all 16 boundary door masks, four entrance directions and
   five possible Tharokh gate depths. At 1920×1080 and 100% UI scale, the
   complete reflected action envelope clears the frame and boss bar at the
   encounter camera. The separate frame check covers the painted pixels
   of every sampled pose. There were zero collisions.
4. **Windows typed arrays.** New typed arrays use explicit declarations
   and typed append or assign operations. The production-only manifest
   smoke loaded the packed runtime. Windows execution was outside the
   available host.

The walk keeps the 1.78 timing reference and fits full gait cycles to the
captured tile travel at the current facing scale. The sampled landing
phase is unchanged at both zoom limits. The art gate records 2.35 and the
approved height-band exception without changing the dated verdicts or
assembly bindings. The density audit confirmed that the new calibration
produces the existing shipped pixels.

## Headless evidence

The two heights are in board units relative to hero source scale, the
same convention as the director's measurement. The view lines show the
actual projected height and width at the fixture's camera fit. The width
measurement intersects the baked rest alpha with the part masks and
excludes the tail and mace.

```text
DRR13 ENVELOPE front frames=644 mirrored_radius=132.997 top=-166.846 bottom=29.634 PASS
DRR13 ENVELOPE rear frames=644 mirrored_radius=113.223 top=-140.440 bottom=61.524 PASS
DRR13 SIZE VIEW front mirrored=false root_error_px=0.000000 hud_height_px=165.561 body_width_px=215.056 PASS
DRR13 SIZE VIEW rear mirrored=false root_error_px=0.000000 hud_height_px=153.915 body_width_px=234.159 PASS
DRR13 SIZE VIEW rear mirrored=true root_error_px=0.000000 hud_height_px=153.915 body_width_px=234.159 PASS
DRR13 SIZE art_scale=2.35 rear_factor=1.15 front_h_board=340.119 rear_h_board=316.195 rear_body_w_over_front=1.088830 PASS
DRR13 FIT worldspine_depth8 frame_margin_px=151.495 boss_bar_gap_px=166.512 PASS
DRR13 FIT layouts=321 min_frame_margin_px=151.495 min_boss_bar_gap_px=166.512 collisions=0 PASS
DRR13 SUPPORT max_plant_drift=0.000060 rigid_error=0.000000 mace_error=0.000015 walk_terminal_error=0.000000 min_contacts=3
DRR13 SIZE PARITY only_enemy_change=tharokh.art_scale paint_and_case_unchanged=true PASS
DRR13 SIZE REST PAIR state_sha256=7a76fe47b671d8e3b048fd393da147e9b06df12ae2aebe20bdd317e36230394c camera_equal=true PASS
```

### Strike and walk

```text
DRR13 R1 PACE zekarion front frames=33 old_frames=33 duration_s=0.183348 old_duration_s=0.183348 PASS
DRR13 R1 WALK zekarion front zoom_at=0.545455 zoom_ratio=0.800000 arrival=0.000000 no_zoom_arrival=0.000000 plant_drift_px=0.000136 plant_samples=12 PASS
DRR13 R1 WALK zekarion front zoom_at=0.545455 zoom_ratio=1.400000 arrival=0.000000 no_zoom_arrival=0.000000 plant_drift_px=0.000136 plant_samples=12 PASS
DRR13 R1 PACE zekarion rear frames=33 old_frames=33 duration_s=0.183348 old_duration_s=0.183348 PASS
DRR13 R1 WALK zekarion rear zoom_at=0.545454 zoom_ratio=0.800000 arrival=0.467559 no_zoom_arrival=0.467559 plant_drift_px=0.000173 plant_samples=12 PASS
DRR13 R1 WALK zekarion rear zoom_at=0.545454 zoom_ratio=1.400000 arrival=0.467559 no_zoom_arrival=0.467559 plant_drift_px=0.000173 plant_samples=12 PASS
DRR13 ROUND1 MOTION zekarion PASS
DRR13 R1 STRIKE front contact=0.420000 origin_px=(1005.058899,534.717407) swinging=claw_fore_near distance_px=0.000000 planted_px=40.869553 live_error_px=0.000061 PASS
DRR13 R1 STRIKE rear contact=0.420000 origin_px=(1063.434814,469.152527) swinging=claw_fore_far distance_px=0.000000 planted_px=8.193331 live_error_px=0.000000 PASS
DRR13 R1 STRIKE mirrored_rear contact=0.420000 origin_px=(977.076843,469.152527) swinging=claw_fore_far distance_px=0.000000 planted_px=8.193392 live_error_px=0.000000 PASS
DRR13 R1 PACE tharokh front frames=39 old_frames=39 duration_s=0.183339 old_duration_s=0.183339 PASS
DRR13 R1 WALK tharokh front zoom_at=0.564103 zoom_ratio=0.800000 arrival=0.000000 no_zoom_arrival=0.000000 plant_drift_px=0.000136 plant_samples=12 PASS
DRR13 R1 WALK tharokh front zoom_at=0.564103 zoom_ratio=1.400000 arrival=0.000000 no_zoom_arrival=0.000000 plant_drift_px=0.000136 plant_samples=12 PASS
DRR13 R1 PACE tharokh rear frames=39 old_frames=39 duration_s=0.183339 old_duration_s=0.183339 PASS
DRR13 R1 WALK tharokh rear zoom_at=0.564102 zoom_ratio=0.800000 arrival=0.000000 no_zoom_arrival=0.000000 plant_drift_px=0.000136 plant_samples=12 PASS
DRR13 R1 WALK tharokh rear zoom_at=0.564102 zoom_ratio=1.400000 arrival=0.000000 no_zoom_arrival=0.000000 plant_drift_px=0.000136 plant_samples=12 PASS
DRR13 R1 PACE tharokh mirrored_rear frames=39 old_frames=39 duration_s=0.183339 old_duration_s=0.183339 PASS
DRR13 R1 WALK tharokh mirrored_rear zoom_at=0.564103 zoom_ratio=0.800000 arrival=0.000000 no_zoom_arrival=0.000000 plant_drift_px=0.000126 plant_samples=12 PASS
DRR13 R1 WALK tharokh mirrored_rear zoom_at=0.564103 zoom_ratio=1.400000 arrival=0.000000 no_zoom_arrival=0.000000 plant_drift_px=0.000126 plant_samples=12 PASS
DRR13 ROUND1 MOTION tharokh PASS
```

### Depth-8 fight rehearsal

```text
DRR13 FIGHT DRY RUN rest_front facing=front frames=1 grit_frames=0
DRR13 REST CAMERA rest_front tile_zero=(960.0, 261.9761) tile_one=(960.0, 322.2319)
DRR09 FIGHT tharokh DRY RUN rest_front PASS frames=1
DRR13 FIGHT DRY RUN rest_back facing=rear frames=1 grit_frames=0
DRR13 REST CAMERA rest_back tile_zero=(960.0, 261.9761) tile_one=(960.0, 322.2319)
DRR09 FIGHT tharokh DRY RUN rest_back PASS frames=1
DRR13 TURN SIZE rear from=1.000000 to=1.150000 intermediate_frames=30 facing_switch_step=0.000000 PASS
DRR13 TURN SIZE front from=1.150000 to=1.000000 intermediate_frames=30 facing_switch_step=0.000000 PASS
DRR13 TURN front,rear,front PASS
DRR09 FIGHT tharokh DRY RUN turn PASS frames=170
DRR13 FIGHT DRY RUN claw facing=rear frames=86 grit_frames=86
DRR09 FIGHT tharokh DRY RUN claw PASS frames=86
DRR13 LIVE WALK rear frames=12 max_plant_drift_px=0.000173
DRR13 FIGHT DRY RUN walk_rear facing=rear frames=12 grit_frames=12
DRR09 FIGHT tharokh DRY RUN walk_rear PASS frames=12
```

The drr-12 encounter probe checks depth 20. The initial depth-8 attempt
reported `DRR12 ENCOUNTER FAIL tharokh Expected the verified encounter for tharokh`.
A verified depth-20 fixture resolved the setup mismatch.

```text
DRR12 ENCOUNTER tharokh standing clip=idle phase=0.138889 DRY RUN
DRR12 ENCOUNTER tharokh walk clip=walk phase=0.782608 DRY RUN
DRR12 ENCOUNTER tharokh attack clip=claw phase=0.500000 DRY RUN
DRR12 ENCOUNTER zekarion standing clip=idle phase=0.185185 DRY RUN
DRR12 ENCOUNTER zekarion walk clip=walk phase=0.900000 DRY RUN
DRR12 ENCOUNTER zekarion attack clip=claw phase=0.500000 DRY RUN
```

### Focused results

| Check | Observed result |
| --- | --- |
| [Godot focused suites](../../output/drr13/feedback2/focused.log) | `DRR13 FOCUSED GODOT PASS checks=2927 failures=0` |
| [Strict art gate](../../output/drr13/feedback2/gate-registry.log) | `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)` |
| [Tharokh scoped art gate](../../output/drr13/feedback2/gate-tharokh.log) | `PASS assets/units/tharokh_cutout/rear/rest.png (kit; kit_version adopted_source)` |
| [drr-12 certification](../../output/drr13/feedback2/audit-drr12.log) | `DRR12 CERTIFIED fronts=6 legacy=0 judge_pass=6` |
| [Art identity tests](../../output/drr13/feedback2/art-gate-test.log) | `Ran 112 tests in 88.926s`, `OK` |
| [Approved content manifest](../../output/drr13/feedback2/manifest.log) | `Ran 1 test in 10.243s`, `OK` |
| [Python default group](../../output/drr13/feedback2/python-default-final.log) | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 32.354s`, `OK` |
| [UI identity lint](../../output/drr13/feedback2/ui-lint.log) | `Ran 25 tests in 5.998s`, `OK` |
| [Tharokh density records](../../output/drr13/feedback2/density.log) | `CHECK-OK` |
| Proof script syntax and whitespace | `DRR13 PROOF PYTHON SYNTAX PASS`. The shell syntax and Git whitespace checks exited 0. |

The optional Python timing-cache write was denied by the read-only Git
sandbox. Godot emitted the host certificate-store warning. The check
results above are the final runs. The first manifest run exposed the
isolated class-cache dependency and the superseded scale pin. The
implementation now preloads the data script explicitly, and the pin
records the approved scale.

## Reproduction

Run from the drr-13 worktree. The fixture commands below use the same
verified depth-8 setup as the native capture mode. Zekarion uses the
verified depth-20 fixture from round 1.

```sh
export LABYRINTH_TASK_ID=drr-13 LABYRINTH_CEL_LOOK=off OPENBLAS_NUM_THREADS=1
export GIT_OPTIONAL_LOCKS=0 PYTHONDONTWRITEBYTECODE=1
r="$PWD/output/drr13/feedback2"
mkdir -p "$r/tharokh" "$r/tharokh-20"
python3 tools/inspection_fixture.py --task-id drr-13 --run-id drr13-f2-tharokh \
    --manifest "$r/tharokh/fixture.json" --scenario dragon --dragon-id tharokh \
    --dragon-depth 8 --dragon-case encounter > "$r/tharokh/fixture.log" 2>&1
fixture=$(python3 tools/drr01/finalize_fight.py --fixture-log "$r/tharokh/fixture.log")
python3 tools/godot_task_runner.py --task-id drr-13 --stream -- godot --headless \
    --path . --resolution 1920x1080 --script tools/drr13/size_proof.gd -- --fixture "$fixture"
git show HEAD:scripts/tharokh_cutout/motion.gd > "$r/baseline_motion.gd"
python3 tools/godot_task_runner.py --task-id drr-13 --stream -- godot --headless \
    --path . --script tools/drr13/sample.gd -- "$r/poses.json" "$r/baseline_motion.gd"
python3 tools/drr13/size_envelope.py "$r/poses.json"
python3 tools/inspection_fixture.py --task-id drr-13 --run-id drr13-f2-tharokh-20 \
    --manifest "$r/tharokh-20/fixture.json" --scenario dragon --dragon-id tharokh \
    --dragon-depth 20 --dragon-case encounter > "$r/tharokh-20/fixture.log" 2>&1
for d in tharokh zekarion; do
    f="$r/tharokh/fixture.log"
    if [ "$d" = zekarion ]; then f=output/drr13/round1/zekarion/fixture.log; fi
    fixture=$(python3 tools/drr01/finalize_fight.py --fixture-log "$f")
    python3 tools/godot_task_runner.py --task-id drr-13 --stream -- godot --headless \
        --fixed-fps 60 --path . --script tools/drr13/round1_motion.gd -- \
        --dragon "$d" --fixture "$fixture" --size-feedback
    if [ "$d" = tharokh ]; then
        fixture=$(python3 tools/drr01/finalize_fight.py --fixture-log "$r/tharokh-20/fixture.log")
    fi
    python3 tools/godot_task_runner.py --task-id drr-13 --stream -- godot --headless \
        --fixed-fps 60 --path . --script tools/drr12/encounter.gd -- \
        --dragon "$d" --fixture "$fixture" --dry-run
done
tools/drr13/native.sh --size-feedback-dry-run "$r/fight-final"
tools/drr13/native.sh --size-feedback-dry-run "$r/walk" walk_rear
python3 tools/godot_task_runner.py --task-id drr-13 --stream -- godot --headless \
    --path . --script tools/drr13/focused.gd
python3 tools/art_identity_gate.py check --strict > "$r/gate-registry.log" 2>&1
for d in iskaldra tharokh noctyrax vyraketh zekarion vaeloryx; do
    python3 tools/art_identity_gate.py check --strict --id "$d" > "$r/gate-$d.log" 2>&1
done
python3 tools/drr12/audit.py "$r" --certify-only
python3 tests/test_art_identity_gate.py
python3 tests/test_ui_identity_lint.py
python3 -m unittest -v tests.test_approved_content_manifest
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$r/python-default-final"
python3 tools/process_board_density.py --check --only tharokh
sh -n tools/drr13/native.sh
git --no-optional-locks diff --check
```

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-13
tools/drr13/native.sh --size-feedback "$PWD/output/drr13/feedback2/native"
```

The command mounts the depth-8 encounter, records both rests with the
hero, then records the turn and rear claw using the real renderer and
MovieWriter audio. It uses viewport input, 1920×1080, 100% UI scale and
`LABYRINTH_CEL_LOOK=all`. Both rests use the same verified fixture and camera
projection. The stills use the existing drr-13 rest setup. The posted
inbox image was unavailable as a local reference for direct comparison.

Output paths relative to `output/drr13/feedback2/native` are
`tharokh_front_left_rear_right.png`, `turn/capture.avi` and
`claw/capture.avi`. The native renderer remains for the director to run.

## Chosen defaults and open issues

- Proof only. The floor and HUD geometry comparison uses 0.001 px
  tolerance. The camera match uses the resolved centers of tiles
  `Vector2i.ZERO` and `Vector2i.ONE`. The walk changes zoom on the
  first observed sample at or after halfway.
- No new `TODO_DESIGN` placeholders. Headless fit found no
  `TODO_DESIGN_THAROKH_FIT` candidates. Native visual inspection is pending.

## Files changed

- `data/enemies.json`
- `scripts/actor_presentation.gd`
- `scripts/combat_board_view.gd`
- `scripts/run_scene.gd`
- `scripts/tharokh_cutout/renderer.gd`
- `spec/art_identity/adoptions/tharokh/front/candidate_entries.json`
- `spec/art_identity/adoptions/tharokh/rear/candidate_entries.json`
- `spec/art_identity/registry.json`
- `spec/assets/board_pixel_density/outputs.json`
- `spec/assets/board_pixel_density/registry.json`
- `spec/assets/board_pixel_density/report.md`
- `spec/tharokh_cutout_runtime.md`
- `tests/approved_asset_pins.json`
- `tools/drr13/fight.gd`
- `tools/drr13/finalize.py`
- `tools/drr13/native.sh`
- `tools/drr13/result_2.md`
- `tools/drr13/round1_motion.gd`
- `tools/drr13/size_envelope.py`
- `tools/drr13/size_proof.gd`
- `tools/drr13/size_proof.gd.uid`
