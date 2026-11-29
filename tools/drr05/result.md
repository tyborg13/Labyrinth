# drr-05 Iskaldra floor contact

[Round 2 production fit and rest stills](#round-2-walk-and-death-exempt) ·
[Round 1 fit](#round-1-free-anchor-options)

**BLOCKER_footprint.** The rear resting tail cannot fit inside the inset at
1.62 with the measured tail budget and level soles. The worktree contains the
four-paw floor registration and the prescribed contact capsule at the existing
1.78 scale. The rear rest has more spill after centering. This is a partial
implementation in `codex/drr-05`, based on `c4cf6836a`, with all changes
uncommitted.

## Decisions

| Decision | Result |
| --- | --- |
| 1. Centre the four paws | The front anchor is `(115.734761, 213.170886)`. The rear anchor is `(141.127290, 191.125771)`. The rest HUD landmarks remain source y=22 and y=16. Heights are 191.170886 and 175.125771. The live sampled action envelope is `Rect2(-143, -194, 286, 259)` before the existing 8 px margin. |
| 2. Keep the contact paint inside | Failed. Headless rest spill is 533 → 229 front and 547 → 1,011 rear, in screen pixels. The rear tail is the primary blocker. |
| 3. Follow the ordered pose and scale options | Centring alone fails. The only tail joint has a 0° budget. A geometric upper bound on all four paws' reach rules out containment with level soles, even with arbitrary rotations of every limb segment. The 1.62 trial still has 43 front and 543 rear outside pixels at rest. No tail or limb pose was selected. |
| 4. Ground contact | Added the root-following capsule in both views. The axes join the farthest-apart paws. Half-widths are 24.161150 front and 32.827875 rear in source pixels. Alpha is 0.62. The neutral texture shadow still submits at the footprint centre. Native luminance determines whether a separate texture-foot adjustment is needed. |
| 5. Preserve the approved presentation | The rest registration changes only the root origin and the inverse child translation implied by the existing absolute joint positions. Paint, articulation, clip keys, motion timings, stride, FX, portrait, team outline and shared board code are byte-identical to the base. Held idle metadata is checked separately below. |

```text
DRR05 STEP a
DRR05 STEP b
DRR05 STEP c
DRR05 STEP d
DRR05 SCALE 1.78
```

The proof-only scale trial reported `DRR05 SCALE 1.62`, or 0.91011236 of
production size, with the finite
walk distance recalculated in source pixels. No joints changed angle. The
root bind positions changed in the two layouts, so there are no
`DRR05 POSE` angle lines.

The bound uses the existing triangle lengths from shoulder or hip to each
paw. For each inset edge it projects the maximum possible sole contact toward
that edge and averages the four maxima. A paw's contribution includes every
eligible texel in its bottom three rows and accounts for the angle sampling
interval. The flat-rest proof permits a full 4 screen px span across the
original painted sole. The tail witness is an opaque 2×2 texel block. The
bound deducts the worst screen-pixel grid offset before reporting spill. This
leaves the rear tail at least 5.896385 screen px outside one edge at rest, even
under the most favorable permitted scale and after relaxing all angle budgets
for the paws. The unchanged tail joint is the binding part.

## Proof 1 and 8 · ground darkening and native takes

The baseline geometry was recorded before production edits. The projected
texture-shadow polygons already span the paw field around the centre, with
some of the higher paws above the projected texture shadow. These are
geometric visibility counts against the alpha silhouette before the team rim
and the floor lighting. Actual floor luminance and the hero and whelp
thresholds require the native renderer.

The native contract captures the same tile with its retained actor body layer
visible and hidden. It measures the 6 px band beyond the bottom three paw
rows, excluding the actor silhouette and outline. It also captures the
texture shadow with the new capsule suppressed in the proof layer alone.
The script prints the specified `DRR05 FLOAT`, `DRR05 CONTACT` and
`DRR05 NATIVE` lines and records individual hero and whelp values.

No native session ran in this sandbox. The headless contact rehearsals
exercise both rest facings, the retained body layer, both hero feet and all
four whelp paws. They cannot grade luminance or provide native captures.

## Proof 2 and 3 · footprint and registration

Both layouts put `tail` on the floor at rest. `tail_socket` is held up at
the pelvis in both rests. The probe compares the underside of `tail` to
its resting position and evaluates `tail_socket` against the paw floor
height each frame. Both use the 4 px tolerance. The regular paw set is
`foot_near`, `foot_far`, `talon_near` and `talon_far`. Walk samples use
the existing planted-hind-sole witness. The authored action sweep
conservatively counts both forepaws because the clips do not expose a
per-paw contact flag. The rear rest blocker is independent of action contact
classification.

The sweeps use the board's footprint polygon and the production skeleton's
world transforms. They rasterize the approved opaque part masks at screen
pixel centres. Headless live-take receipts sample the actual scheduled poses
from the fight, including the one- and two-tile walks. They measure puppet
geometry before shader compositing and impact shake. The recomputed bounds changed the
measured fight tile width from 129.960 to 130.229 screen px.

Each cell gives total outside pixels and the peak on one frame.

| View | Clip | Release total / peak | Branch total / peak | Trial 1.62 total / peak |
| --- | --- | ---: | ---: | ---: |
| front | rest | 533 / 533 | 229 / 229 | 43 / 43 |
| front | idle | 65,115 / 554 | 30,750 / 284 | 6,025 / 57 |
| front | walk | 926 / 37 | 12,063 / 486 | 5,226 / 374 |
| front | lance | 30,404 / 556 | 12,884 / 234 | 2,408 / 43 |
| front | storm | 20,044 / 550 | 8,196 / 288 | 1,591 / 43 |
| front | mantle | 16,194 / 553 | 6,476 / 229 | 1,290 / 43 |
| front | talon | 22,069 / 980 | 8,353 / 327 | 1,572 / 81 |
| front | roar | 62,056 / 562 | 37,768 / 383 | 7,904 / 88 |
| front | hit | 12,161 / 535 | 5,619 / 273 | 1,140 / 59 |
| front | death | 19,284 / 572 | 3,478 / 259 | 389 / 43 |
| rear | rest | 547 / 547 | 1,011 / 1,011 | 543 / 543 |
| rear | idle | 66,803 / 577 | 116,624 / 1,015 | 62,723 / 544 |
| rear | walk | 0 / 0 | 53,127 / 1,353 | 29,328 / 848 |
| rear | lance | 30,834 / 584 | 56,616 / 1,011 | 30,408 / 543 |
| rear | storm | 19,934 / 577 | 37,407 / 1,011 | 20,091 / 543 |
| rear | mantle | 16,070 / 556 | 30,330 / 1,011 | 16,290 / 543 |
| rear | talon | 19,163 / 591 | 39,924 / 1,378 | 21,931 / 839 |
| rear | roar | 64,889 / 597 | 100,115 / 1,150 | 51,706 / 666 |
| rear | hit | 11,811 / 560 | 25,174 / 1,187 | 14,603 / 744 |
| rear | death | 17,419 / 561 | 16,030 / 1,167 | 9,218 / 737 |

## Proof 4 through 7 · rig, asset and focused checks

The production pose audit uses the same rotation limits and seam checks
as drr-01. The old audit's ancillary front/rear anchor-height ratio is
`0.916069 FAIL` after the requested centroid change. The painted silhouette
height ratio remains `1.026786 PASS`. The stride witnesses and all joint
budgets have their own receipts below.

Both retained rest bakes were recorded through the density tool.
The regenerated shadow entry and its source fingerprint match the current
cache exactly. The native rest rebake and adoption still require the owner
command below. Only the two layout byte pins and Iskaldra's registration
record changed in the approved manifest.

The five held takes have headless fixture and pose receipts. The A/B
`mean_abs=0` assertion runs with the native capture.

## Exact commands

The commands below are from the task worktree.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-05
python3 tools/output_gdignore.py
LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-05 --run-id drr-05-encounter --manifest "$PWD/output/drr05/fixture.json" --scenario dragon --dragon-id iskaldra --dragon-case encounter --dragon-depth 4

tools/drr05/headless.sh ../drr-03 "$PWD/output/drr05/release/live" output/drr05/fixture.log
tools/drr05/headless.sh . "$PWD/output/drr05/branch/live" output/drr05/fixture.log
tools/drr05/headless.sh ../drr-03 "$PWD/output/drr05/release/native-dry" output/drr05/fixture.log contact_front contact_back
tools/drr05/headless.sh . "$PWD/output/drr05/branch/native-dry" output/drr05/fixture.log contact_front contact_back

tools/drr05/headless.sh ../drr-03 "$PWD/output/drr05/release" output/drr05/fixture.log geometry
tools/drr05/headless.sh . "$PWD/output/drr05/branch" output/drr05/fixture.log geometry
tools/drr05/headless.sh . "$PWD/output/drr05/scale-floor" output/drr05/fixture.log geometry_162
for side in release branch scale-floor; do
    bundle="output/drr05/$side"
    python3 tools/drr05/footprint.py "$bundle/geometry.json" --dragon iskaldra --side "$side" --report "$bundle/footprint.json"
done
python3 tools/drr05/footprint.py output/drr05/release/geometry.json --centered --dragon iskaldra --side step-a --report output/drr05/step-a.json
python3 tools/drr05/reach_bound.py output/drr05/release/geometry.json --dragon iskaldra
for side in release branch; do
    python3 tools/drr05/native_metrics.py "output/drr05/$side/geometry.json" --dragon iskaldra --shadow-projection "$side"
    python3 tools/drr05/footprint.py --live "output/drr05/$side/live/"*.json --dragon iskaldra --side "$side" --report "output/drr05/$side/live-footprint.json"
done

python3 tools/godot_task_runner.py --task-id drr-05 --stream -- godot --headless --path . --script tools/drr01/sample_poses.gd -- "$PWD/output/drr05/release/poses.json"
python3 tools/drr01/audit_poses.py output/drr05/release
python3 -c 'import json; from pathlib import Path; p=Path("output/drr05/branch"); (p/"poses.json").write_text(json.dumps(json.loads((p/"geometry.json").read_text())["geometry"]["poses"]))'
python3 tools/drr01/audit_poses.py output/drr05/branch --production
python3 tools/drr01/stage_assets.py register-bounds --manifest output/drr05/branch/pose_audit.json
python3 tools/drr01/stage_assets.py repin
LABYRINTH_TASK_ID=drr-05 tools/drr01/adopt_native.sh --dry-run
python3 tools/process_board_density.py --record-rests --only iskaldra
python3 tools/process_board_density.py --check --only iskaldra
python3 tools/godot_task_runner.py --task-id drr-05 --stream -- godot --headless --path . --script tools/drr01/shadow.gd -- --dry-run

LABYRINTH_TASK_ID=drr-05 tools/drr01/native.sh --dry-run "$PWD/output/drr05/held" --takes held
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id drr-05 --stream -- godot --headless --fixed-fps 60 --path ../drr-03 --script "$PWD/tools/drr01/held.gd" -- "$PWD/output/drr05/held/held-fixtures.txt" "$PWD/output/drr05/release/held-bounds.json"

python3 tools/godot_task_runner.py --task-id drr-05 --stream -- godot --headless --path . --script tools/drr01/focused.gd
python3 tests/test_art_identity_gate.py
LABYRINTH_TASK_ID=drr-05 python3 -m unittest tests.test_approved_content_manifest
LABYRINTH_TASK_ID=drr-05 python3 tools/run_python_suite.py --shards 4 --output-dir "$PWD/output/drr05/python-default"
LABYRINTH_TASK_ID=drr-05 python3 tools/run_python_suite.py --shards 1 --output-dir "$PWD/output/drr05/python-default-isolated"
LABYRINTH_TASK_ID=drr-05 python3 tools/run_python_suite.py --root "$PWD/../drr-03" --shards 1 --output-dir "$PWD/output/drr05/python-default-release"
python3 tests/test_rules_text_lint.py

pkg="$PWD/output/drr05/approved-pack-smoke"
mkdir -p "$pkg"
python3 tools/godot_task_runner.py --task-id drr-05 --timeout 180 --stream -- godot --headless --path . --script tests/helpers/approved_content_smoke.gd -- --pack "$pkg/approved.pck"
printf '%s\n' 'config_version=5' > "$pkg/project.godot"
python3 tools/godot_task_runner.py --project "$pkg" --task-id drr-05 --timeout 180 --stream -- godot --headless --path "$pkg" --main-pack "$pkg/approved.pck" --script res://tests/helpers/approved_content_smoke.gd
```

The footprint analyzers return 1 when a contact mask leaves the inset and
still write the receipts. The baseline geometry and focused checks were
recorded in drr-05 before the production data changed. The paired live and
contact rehearsals open the pinned drr-03 project for the left side.

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-05 && tools/drr05/native.sh "$PWD/../drr-03" "$PWD/output/drr05/native"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-05 && LABYRINTH_TASK_ID=drr-05 tools/drr01/adopt_native.sh "$PWD/output/drr05/adoption"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-05 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-05 --run-id drr-05-inspection --manifest "$PWD/output/drr05/inspection.json" --scenario dragon --dragon-id iskaldra --dragon-case encounter --dragon-depth 4 --launch
```

The native launcher writes real-fight A/V files to
`output/drr05/native/*_release_left_branch_right.mp4`. The rest stills
and PNG-only yellow outlines are under
`output/drr05/native/{release,branch}/rest_{front,back}/` as
`*_1x.png`, `*_3x.png` and `*_3x_footprint.png`. The same directories
contain take metadata, visual contracts and native alpha masks. The held
pixel comparison is `output/drr05/native/held_pixel_differences.json`.
A failing containment, darkening or held threshold exits nonzero after
the comparisons have been written.

## Files changed

- `scripts/actor_presentation.gd`
- `assets/units/iskaldra_cutout/front.json` and `rear.json`
- `tests/approved_asset_pins.json`
- `tools/drr01/adopt_native.sh`, `audit_poses.py`, `fight.gd`,
  `finalize_fight.py`, `native.sh`, `shadow.gd` and `stage_assets.py`
- `tools/drr05/contact.gd`, `contact.gd.uid`, `contact_contract.json`,
  `footprint.py`, `geometry.gd`, `geometry.gd.uid`, `headless.sh`,
  `native.sh`, `native_metrics.py`, `reach_bound.py` and this report

## Chosen defaults and open issues

- Proof-only rests hold for 60 MovieWriter frames. The whelp reference is
  enemy ID 905 at tile `(2, 4)` with 1 HP in the same fight renderer.
- The supplemental walk sweep uses 48 intervals and the exact two
  stance boundaries. The reach bound uses 0.1° angle intervals.
  The native floor band excludes 3 px around the composited silhouette for
  the existing team rim. These settings apply to evidence only.
- `TODO_DESIGN_action_forepaw_contact` records the absent action contact
  witness in the proof JSON. The registration and capsule have complete
  data.
- `BLOCKER_footprint`, native luminance, held pixel equality and native
  rebake remain open. The referenced `.codex/tasks/briefs/drr-01.md` is
  absent in both worktrees. The drr-01 implementation report, live sources
  and all eight historical reference stills were available and inspected.

## Observed receipts

### Baseline and branch shadow geometry

```text
DRR05 SHADOW PROJECTION release front texture_shadow_rect=(877,482,338,43) paws_rect=(891,454,166,44) shadow_unoccluded_px=5507
DRR05 SHADOW PROJECTION release rear texture_shadow_rect=(877,482,338,43) paws_rect=(976,443,161,51) shadow_unoccluded_px=6164
DRR05 SHADOW PROJECTION branch front texture_shadow_rect=(877,481,339,44) paws_rect=(935,453,166,45) shadow_unoccluded_px=5080
DRR05 SHADOW PROJECTION branch rear texture_shadow_rect=(877,481,339,44) paws_rect=(935,457,162,50) shadow_unoccluded_px=6607
```

### Registration and all authored frames

```text
DRR05 CENTRE front support_centroid_offset_px=(-44.164083,-0.774714)
DRR05 CAPSULE front anchor=(115.734761,213.170886) from=(178.836842,220.489474) to=(35.518868,201.122642) half_width=24.161150
DRR05 FOOTPRINT release front death frames=40 outside_px=19284 max_outside_px=572 worst=talon_far@2 FAIL
DRR05 FOOTPRINT release front hit frames=23 outside_px=12161 max_outside_px=535 worst=talon_far@1 FAIL
DRR05 FOOTPRINT release front idle frames=121 outside_px=65115 max_outside_px=554 worst=talon_far@31 FAIL
DRR05 FOOTPRINT release front lance frames=56 outside_px=30404 max_outside_px=556 worst=talon_far@48 FAIL
DRR05 FOOTPRINT release front mantle frames=30 outside_px=16194 max_outside_px=553 worst=talon_far@3 FAIL
DRR05 FOOTPRINT release front rest frames=1 outside_px=533 max_outside_px=533 worst=talon_far@0 FAIL
DRR05 FOOTPRINT release front roar frames=115 outside_px=62056 max_outside_px=562 worst=talon_far@15 FAIL
DRR05 FOOTPRINT release front storm frames=37 outside_px=20044 max_outside_px=550 worst=talon_far@10 FAIL
DRR05 FOOTPRINT release front talon frames=35 outside_px=22069 max_outside_px=980 worst=talon_far@31 FAIL
DRR05 FOOTPRINT release front walk frames=51 outside_px=926 max_outside_px=37 worst=tail@47 FAIL
DRR05 CENTRE rear support_centroid_offset_px=(40.589157,-14.112283)
DRR05 CAPSULE rear anchor=(141.127290,191.125771) from=(64.029412,200.617647) to=(203.318182,176.393939) half_width=32.827875
DRR05 FOOTPRINT release rear death frames=40 outside_px=17419 max_outside_px=561 worst=talon_far@2 FAIL
DRR05 FOOTPRINT release rear hit frames=23 outside_px=11811 max_outside_px=560 worst=talon_far@18 FAIL
DRR05 FOOTPRINT release rear idle frames=121 outside_px=66803 max_outside_px=577 worst=talon_far@27 FAIL
DRR05 FOOTPRINT release rear lance frames=56 outside_px=30834 max_outside_px=584 worst=talon_far@38 FAIL
DRR05 FOOTPRINT release rear mantle frames=30 outside_px=16070 max_outside_px=556 worst=talon_far@4 FAIL
DRR05 FOOTPRINT release rear rest frames=1 outside_px=547 max_outside_px=547 worst=talon_far@0 FAIL
DRR05 FOOTPRINT release rear roar frames=115 outside_px=64889 max_outside_px=597 worst=talon_far@92 FAIL
DRR05 FOOTPRINT release rear storm frames=37 outside_px=19934 max_outside_px=577 worst=talon_far@16 FAIL
DRR05 FOOTPRINT release rear talon frames=35 outside_px=19163 max_outside_px=591 worst=talon_far@28 FAIL
DRR05 FOOTPRINT release rear walk frames=51 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 CENTRE front support_centroid_offset_px=(-0.000003,0.000003)
DRR05 CAPSULE front anchor=(115.734761,213.170886) from=(178.836842,220.489474) to=(35.518868,201.122642) half_width=24.161150
DRR05 FOOTPRINT branch front death frames=40 outside_px=3478 max_outside_px=259 worst=tail@14 FAIL
DRR05 FOOTPRINT branch front hit frames=23 outside_px=5619 max_outside_px=273 worst=tail@3 FAIL
DRR05 FOOTPRINT branch front idle frames=121 outside_px=30750 max_outside_px=284 worst=tail@56 FAIL
DRR05 FOOTPRINT branch front lance frames=56 outside_px=12884 max_outside_px=234 worst=tail@0 FAIL
DRR05 FOOTPRINT branch front mantle frames=30 outside_px=6476 max_outside_px=229 worst=tail@0 FAIL
DRR05 FOOTPRINT branch front rest frames=1 outside_px=229 max_outside_px=229 worst=tail@0 FAIL
DRR05 FOOTPRINT branch front roar frames=115 outside_px=37768 max_outside_px=383 worst=tail@18 FAIL
DRR05 FOOTPRINT branch front storm frames=37 outside_px=8196 max_outside_px=288 worst=tail@0 FAIL
DRR05 FOOTPRINT branch front talon frames=35 outside_px=8353 max_outside_px=327 worst=tail@0 FAIL
DRR05 FOOTPRINT branch front walk frames=51 outside_px=12063 max_outside_px=486 worst=foot_near@33 FAIL
DRR05 CENTRE rear support_centroid_offset_px=(0.000001,-0.000007)
DRR05 CAPSULE rear anchor=(141.127290,191.125771) from=(64.029412,200.617647) to=(203.318182,176.393939) half_width=32.827875
DRR05 FOOTPRINT branch rear death frames=40 outside_px=16030 max_outside_px=1167 worst=tail@14 FAIL
DRR05 FOOTPRINT branch rear hit frames=23 outside_px=25174 max_outside_px=1187 worst=tail@3 FAIL
DRR05 FOOTPRINT branch rear idle frames=121 outside_px=116624 max_outside_px=1015 worst=tail@13 FAIL
DRR05 FOOTPRINT branch rear lance frames=56 outside_px=56616 max_outside_px=1011 worst=tail@0 FAIL
DRR05 FOOTPRINT branch rear mantle frames=30 outside_px=30330 max_outside_px=1011 worst=tail@0 FAIL
DRR05 FOOTPRINT branch rear rest frames=1 outside_px=1011 max_outside_px=1011 worst=tail@0 FAIL
DRR05 FOOTPRINT branch rear roar frames=115 outside_px=100115 max_outside_px=1150 worst=tail@22 FAIL
DRR05 FOOTPRINT branch rear storm frames=37 outside_px=37407 max_outside_px=1011 worst=tail@0 FAIL
DRR05 FOOTPRINT branch rear talon frames=35 outside_px=39924 max_outside_px=1378 worst=tail@0 FAIL
DRR05 FOOTPRINT branch rear walk frames=51 outside_px=53127 max_outside_px=1353 worst=tail@23 FAIL
DRR05 CENTRE front support_centroid_offset_px=(-0.000003,0.000002)
DRR05 CAPSULE front anchor=(115.734761,213.170886) from=(178.836842,220.489474) to=(35.518868,201.122642) half_width=24.161150
DRR05 FOOTPRINT scale-floor front death frames=40 outside_px=389 max_outside_px=43 worst=tail@0 FAIL
DRR05 FOOTPRINT scale-floor front hit frames=23 outside_px=1140 max_outside_px=59 worst=tail@3 FAIL
DRR05 FOOTPRINT scale-floor front idle frames=121 outside_px=6025 max_outside_px=57 worst=tail@43 FAIL
DRR05 FOOTPRINT scale-floor front lance frames=56 outside_px=2408 max_outside_px=43 worst=tail@0 FAIL
DRR05 FOOTPRINT scale-floor front mantle frames=30 outside_px=1290 max_outside_px=43 worst=tail@0 FAIL
DRR05 FOOTPRINT scale-floor front rest frames=1 outside_px=43 max_outside_px=43 worst=tail@0 FAIL
DRR05 FOOTPRINT scale-floor front roar frames=115 outside_px=7904 max_outside_px=88 worst=tail@31 FAIL
DRR05 FOOTPRINT scale-floor front storm frames=37 outside_px=1591 max_outside_px=43 worst=tail@0 FAIL
DRR05 FOOTPRINT scale-floor front talon frames=35 outside_px=1572 max_outside_px=81 worst=tail@0 FAIL
DRR05 FOOTPRINT scale-floor front walk frames=51 outside_px=5226 max_outside_px=374 worst=foot_near@33 FAIL
DRR05 CENTRE rear support_centroid_offset_px=(0.000001,-0.000006)
DRR05 CAPSULE rear anchor=(141.127290,191.125771) from=(64.029412,200.617647) to=(203.318182,176.393939) half_width=32.827875
DRR05 FOOTPRINT scale-floor rear death frames=40 outside_px=9218 max_outside_px=737 worst=tail@14 FAIL
DRR05 FOOTPRINT scale-floor rear hit frames=23 outside_px=14603 max_outside_px=744 worst=tail@3 FAIL
DRR05 FOOTPRINT scale-floor rear idle frames=121 outside_px=62723 max_outside_px=544 worst=tail@7 FAIL
DRR05 FOOTPRINT scale-floor rear lance frames=56 outside_px=30408 max_outside_px=543 worst=tail@0 FAIL
DRR05 FOOTPRINT scale-floor rear mantle frames=30 outside_px=16290 max_outside_px=543 worst=tail@0 FAIL
DRR05 FOOTPRINT scale-floor rear rest frames=1 outside_px=543 max_outside_px=543 worst=tail@0 FAIL
DRR05 FOOTPRINT scale-floor rear roar frames=115 outside_px=51706 max_outside_px=666 worst=tail@23 FAIL
DRR05 FOOTPRINT scale-floor rear storm frames=37 outside_px=20091 max_outside_px=543 worst=tail@0 FAIL
DRR05 FOOTPRINT scale-floor rear talon frames=35 outside_px=21931 max_outside_px=839 worst=tail@0 FAIL
DRR05 FOOTPRINT scale-floor rear walk frames=51 outside_px=29328 max_outside_px=848 worst=tail@50 FAIL
```

### Step a on the baseline camera

```text
DRR05 CENTRE front support_centroid_offset_px=(0.000000,0.000000)
DRR05 CAPSULE front anchor=(115.734761,213.170886) from=(178.836842,220.489474) to=(35.518868,201.122642) half_width=24.161150
DRR05 FOOTPRINT step-a front death frames=40 outside_px=3803 max_outside_px=270 worst=tail@14 FAIL
DRR05 FOOTPRINT step-a front hit frames=23 outside_px=6255 max_outside_px=297 worst=tail@3 FAIL
DRR05 FOOTPRINT step-a front idle frames=121 outside_px=32563 max_outside_px=287 worst=tail@0 FAIL
DRR05 FOOTPRINT step-a front lance frames=56 outside_px=14207 max_outside_px=258 worst=tail@0 FAIL
DRR05 FOOTPRINT step-a front mantle frames=30 outside_px=7233 max_outside_px=258 worst=tail@0 FAIL
DRR05 FOOTPRINT step-a front rest frames=1 outside_px=258 max_outside_px=258 worst=tail@0 FAIL
DRR05 FOOTPRINT step-a front roar frames=115 outside_px=38419 max_outside_px=384 worst=tail@23 FAIL
DRR05 FOOTPRINT step-a front storm frames=37 outside_px=9158 max_outside_px=309 worst=tail@0 FAIL
DRR05 FOOTPRINT step-a front talon frames=35 outside_px=9253 max_outside_px=354 worst=tail@0 FAIL
DRR05 FOOTPRINT step-a front walk frames=51 outside_px=12512 max_outside_px=514 worst=foot_near@33 FAIL
DRR05 CENTRE rear support_centroid_offset_px=(0.000000,0.000000)
DRR05 CAPSULE rear anchor=(141.127290,191.125771) from=(64.029412,200.617647) to=(203.318182,176.393939) half_width=32.827875
DRR05 FOOTPRINT step-a rear death frames=40 outside_px=16288 max_outside_px=1207 worst=tail@14 FAIL
DRR05 FOOTPRINT step-a rear hit frames=23 outside_px=25566 max_outside_px=1230 worst=tail@3 FAIL
DRR05 FOOTPRINT step-a rear idle frames=121 outside_px=118837 max_outside_px=1014 worst=tail@0 FAIL
DRR05 FOOTPRINT step-a rear lance frames=56 outside_px=56784 max_outside_px=1014 worst=tail@0 FAIL
DRR05 FOOTPRINT step-a rear mantle frames=30 outside_px=30420 max_outside_px=1014 worst=tail@0 FAIL
DRR05 FOOTPRINT step-a rear rest frames=1 outside_px=1014 max_outside_px=1014 worst=tail@0 FAIL
DRR05 FOOTPRINT step-a rear roar frames=115 outside_px=101977 max_outside_px=1148 worst=tail@25 FAIL
DRR05 FOOTPRINT step-a rear storm frames=37 outside_px=37518 max_outside_px=1014 worst=tail@0 FAIL
DRR05 FOOTPRINT step-a rear talon frames=35 outside_px=40058 max_outside_px=1379 worst=tail@0 FAIL
DRR05 FOOTPRINT step-a rear walk frames=51 outside_px=53196 max_outside_px=1362 worst=tail@50 FAIL
```

### Footprint reach bound

```text
DRR05 NO_BOUND front rest tail@0 edge=1 scale=1.62 centroid_upper=254.863167 centroid_required=239.064984 underside_delta_px=0.000000 guaranteed_outside_edge_px=-14.676032 model=flat-rest
DRR05 NO_BOUND front death tail@14 edge=1 scale=1.62 centroid_upper=268.474234 centroid_required=242.693081 underside_delta_px=3.790192 guaranteed_outside_edge_px=-23.165533 model=unbounded-paw-angle
DRR05 BLOCKER_footprint rear rest tail@0 edge=2 scale=1.62 centroid_upper=117.079405 centroid_required=125.472731 underside_delta_px=0.000000 guaranteed_outside_edge_px=5.896385 model=flat-rest
DRR05 BLOCKER_footprint rear hit tail@3 edge=2 scale=1.62 centroid_upper=127.124731 centroid_required=129.517906 underside_delta_px=2.797419 guaranteed_outside_edge_px=0.793867 model=unbounded-paw-angle
```

### Pose budget and seam audit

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
DRR01 SIZE front_height_ratio=DIRECTOR_CONFIRMED rear_vs_front=1.026786 PASS
DRR01 PASS clips=9 failed_clip_views=0
DRR01 death front frames=40 budget=PASS tears=0
DRR01 hit front frames=23 budget=PASS tears=0
DRR01 idle front frames=121 budget=PASS tears=0
DRR01 lance front frames=56 budget=PASS tears=0
DRR01 mantle front frames=30 budget=PASS tears=0
DRR01 rest front frames=1 budget=PASS tears=0
DRR01 roar front frames=115 budget=PASS tears=0
DRR01 storm front frames=37 budget=PASS tears=0
DRR01 talon front frames=35 budget=PASS tears=0
DRR01 walk front frames=51 budget=PASS tears=0
DRR01 death rear frames=40 budget=PASS tears=0
DRR01 hit rear frames=23 budget=PASS tears=0
DRR01 idle rear frames=121 budget=PASS tears=0
DRR01 lance rear frames=56 budget=PASS tears=0
DRR01 mantle rear frames=30 budget=PASS tears=0
DRR01 rest rear frames=1 budget=PASS tears=0
DRR01 roar rear frames=115 budget=PASS tears=0
DRR01 storm rear frames=37 budget=PASS tears=0
DRR01 talon rear frames=35 budget=PASS tears=0
DRR01 walk rear frames=51 budget=PASS tears=0
DRR01 BOUNDS mirrored_from_floor=-143,-194,143,65
DRR01 FLOOR rear_vs_front=0.916069 FAIL
DRR01 SIZE front_height_ratio=DIRECTOR_CONFIRMED rear_vs_front=1.026786 PASS
DRR01 PASS clips=10 failed_clip_views=0
```

### Headless rest, shadow, density and changed pins

```text
DRR01 REST DRY RUN PASS views=2
DRR01 SHADOW DRY RUN PASS entries=1
DRR01 ADOPTION DRY RUN PASS (production rigs and shadow extraction; native writes skipped)
DRR01 SHADOW DRY RUN PASS entries=1 cache=identical
RECORDED-RESTS 2 file(s)
CHECK-OK
DRR01 ISKALDRA PIN assets/units/iskaldra_cutout/front.json 1ba898690dd233c07a52c35911d592869a8d64b4 -> 6e152e20397f05e4aec101ab1c3e1f34482146fa
DRR01 ISKALDRA PIN assets/units/iskaldra_cutout/rear.json a6fa2cae0bee00c2cc47f4f010ec6f309f35381a -> 0ac1a2466a025da584a88baa3fa53e824f82340e
DRR01 ISKALDRA ASSET PINS UPDATED
```

### Held fixture receipts

```text
DRR01 HELD IDLE vyraketh PASS time=0.75s phase=0.375000
DRR01 HELD IDLE zekarion PASS time=0.75s phase=0.416667
DRR01 HELD IDLE tharokh PASS time=0.75s phase=0.312500
DRR01 HELD IDLE noctyrax PASS time=0.75s phase=0.312500
DRR01 HELD IDLE vaeloryx PASS time=0.75s phase=0.375000
DRR01 HELD IDLE vyraketh PASS time=0.75s phase=0.375000
DRR01 HELD IDLE zekarion PASS time=0.75s phase=0.416667
DRR01 HELD IDLE tharokh PASS time=0.75s phase=0.312500
DRR01 HELD IDLE noctyrax PASS time=0.75s phase=0.312500
DRR01 HELD IDLE vaeloryx PASS time=0.75s phase=0.375000
```

```text
DRR05 HELD HEADLESS metadata_byte_identical=PASS dragons=5
```

### Live schedule and stride witnesses

The first paired wrapper processes ended with a shell EOF after I edited
their receipt filter while they were running. All per-take Godot runs
wrote their receipts. The completed wrapper passed its rest rehearsal.

Release

```text
DRR01 FIGHT DRY RUN death PASS frames=87
DRR01 FIGHT DRY RUN hit PASS frames=26
DRR01 FIGHT DRY RUN idle PASS frames=240
DRR01 FIGHT DRY RUN lance PASS frames=88
DRR01 FIGHT DRY RUN mantle PASS frames=59
DRR01 FIGHT DRY RUN rest_back PASS frames=1
DRR01 FIGHT DRY RUN rest_front PASS frames=1
DRR01 FIGHT DRY RUN roar PASS frames=114
DRR01 FIGHT DRY RUN storm PASS frames=88
DRR01 STRIDE walk_front tiles=1 strides=1 samples=12 max_plant_slide_px=0.000122 phase_error=0.000000 idle_bind=PASS
DRR01 STRIDE walk_front tiles=2 strides=2 samples=23 max_plant_slide_px=0.000136 phase_error=0.000000 idle_bind=PASS
DRR01 FIGHT DRY RUN walk_front PASS frames=35
DRR01 STRIDE walk_rear tiles=1 strides=1 samples=12 max_plant_slide_px=0.000126 phase_error=0.000001 idle_bind=PASS
DRR01 STRIDE walk_rear tiles=2 strides=2 samples=23 max_plant_slide_px=0.000126 phase_error=0.000001 idle_bind=PASS
DRR01 FIGHT DRY RUN walk_rear PASS frames=35
DRR01 FIGHT DRY RUN talon PASS frames=46
DRR01 FIGHT DRY RUN walk_front PASS frames=23
DRR01 FIGHT DRY RUN walk_rear PASS frames=12
DRR05 FOOTPRINT release front death frames=87 outside_px=23522 max_outside_px=322 worst=talon_far@39 FAIL
DRR05 FOOTPRINT release front hit frames=26 outside_px=7656 max_outside_px=302 worst=talon_far@17 FAIL
DRR05 FOOTPRINT release rear idle frames=240 outside_px=132968 max_outside_px=579 worst=talon_far@194 FAIL
DRR05 FOOTPRINT release rear lance frames=88 outside_px=48888 max_outside_px=584 worst=talon_far@53 FAIL
DRR05 FOOTPRINT release front mantle frames=59 outside_px=31870 max_outside_px=556 worst=talon_far@52 FAIL
DRR05 FOOTPRINT release rear rest_back frames=1 outside_px=547 max_outside_px=547 worst=talon_far@0 FAIL
DRR05 FOOTPRINT release front rest_front frames=1 outside_px=533 max_outside_px=533 worst=talon_far@0 FAIL
DRR05 FOOTPRINT release front roar frames=114 outside_px=61523 max_outside_px=562 worst=talon_far@91 FAIL
DRR05 FOOTPRINT release rear storm frames=88 outside_px=47663 max_outside_px=576 worst=talon_far@33 FAIL
DRR05 FOOTPRINT release front stride_front-1-tiles frames=12 outside_px=240 max_outside_px=28 worst=tail@11 FAIL
DRR05 FOOTPRINT release front stride_front-2-tiles frames=23 outside_px=440 max_outside_px=28 worst=tail@16 FAIL
DRR05 FOOTPRINT release rear stride_rear-1-tiles frames=12 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT release rear stride_rear-2-tiles frames=23 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT release front talon frames=46 outside_px=29741 max_outside_px=888 worst=talon_far@14 FAIL
DRR05 FOOTPRINT release front walk_front frames=23 outside_px=432 max_outside_px=28 worst=tail@17 FAIL
DRR05 FOOTPRINT release rear walk_rear frames=12 outside_px=0 max_outside_px=0 worst=-@0 PASS
```

Branch

```text
DRR01 FIGHT DRY RUN death PASS frames=87
DRR01 FIGHT DRY RUN hit PASS frames=26
DRR01 FIGHT DRY RUN idle PASS frames=240
DRR01 FIGHT DRY RUN lance PASS frames=88
DRR01 FIGHT DRY RUN mantle PASS frames=59
DRR01 FIGHT DRY RUN rest_back PASS frames=1
DRR01 FIGHT DRY RUN rest_front PASS frames=1
DRR01 FIGHT DRY RUN roar PASS frames=114
DRR01 FIGHT DRY RUN storm PASS frames=88
DRR01 STRIDE walk_front tiles=1 strides=1 samples=12 max_plant_slide_px=0.000068 phase_error=0.000000 idle_bind=PASS
DRR01 STRIDE walk_front tiles=2 strides=2 samples=23 max_plant_slide_px=0.000086 phase_error=0.000000 idle_bind=PASS
DRR01 FIGHT DRY RUN walk_front PASS frames=35
DRR01 STRIDE walk_rear tiles=1 strides=1 samples=12 max_plant_slide_px=0.000092 phase_error=0.000001 idle_bind=PASS
DRR01 STRIDE walk_rear tiles=2 strides=2 samples=23 max_plant_slide_px=0.000122 phase_error=0.000001 idle_bind=PASS
DRR01 FIGHT DRY RUN walk_rear PASS frames=35
DRR01 FIGHT DRY RUN talon PASS frames=46
DRR01 FIGHT DRY RUN walk_front PASS frames=23
DRR01 FIGHT DRY RUN walk_rear PASS frames=12
DRR05 FOOTPRINT branch front death frames=87 outside_px=8022 max_outside_px=221 worst=tail@41 FAIL
DRR05 FOOTPRINT branch front hit frames=26 outside_px=5022 max_outside_px=205 worst=tail@9 FAIL
DRR05 FOOTPRINT branch rear idle frames=240 outside_px=234378 max_outside_px=1028 worst=tail@234 FAIL
DRR05 FOOTPRINT branch rear lance frames=88 outside_px=88968 max_outside_px=1011 worst=tail@87 FAIL
DRR05 FOOTPRINT branch front mantle frames=59 outside_px=12715 max_outside_px=229 worst=tail@58 FAIL
DRR05 FOOTPRINT branch rear rest_back frames=1 outside_px=1011 max_outside_px=1011 worst=tail@0 FAIL
DRR05 FOOTPRINT branch front rest_front frames=1 outside_px=229 max_outside_px=229 worst=tail@0 FAIL
DRR05 FOOTPRINT branch front roar frames=114 outside_px=37539 max_outside_px=383 worst=tail@18 FAIL
DRR05 FOOTPRINT branch rear storm frames=88 outside_px=88968 max_outside_px=1011 worst=tail@87 FAIL
DRR05 FOOTPRINT branch front stride_front-1-tiles frames=12 outside_px=2879 max_outside_px=490 worst=foot_near@6 FAIL
DRR05 FOOTPRINT branch front stride_front-2-tiles frames=23 outside_px=5562 max_outside_px=494 worst=foot_near@17 FAIL
DRR05 FOOTPRINT branch rear stride_rear-1-tiles frames=12 outside_px=12498 max_outside_px=1319 worst=tail@11 FAIL
DRR05 FOOTPRINT branch rear stride_rear-2-tiles frames=23 outside_px=24183 max_outside_px=1340 worst=tail@4 FAIL
DRR05 FOOTPRINT branch front talon frames=46 outside_px=11135 max_outside_px=281 worst=tail@45 FAIL
DRR05 FOOTPRINT branch front walk_front frames=23 outside_px=5562 max_outside_px=494 worst=foot_near@18 FAIL
DRR05 FOOTPRINT branch rear walk_rear frames=12 outside_px=12507 max_outside_px=1319 worst=tail@0 FAIL
```

### Contact rehearsal, pose preservation and media packaging

```text
DRR05 CONTACT REHEARSAL release front dragon=4 hero=2 whelp=4
DRR05 CONTACT REHEARSAL release rear dragon=4 hero=2 whelp=4
DRR05 CONTACT REHEARSAL branch front dragon=4 hero=2 whelp=4
DRR05 CONTACT REHEARSAL branch rear dragon=4 hero=2 whelp=4
DRR05 REST BASIS front max_non_root_delta=0.00000000
DRR05 REST BASIS rear max_non_root_delta=0.00000000
DRR05 PRESERVATION front max_non_root_transform_delta=0.00006104
DRR05 PRESERVATION rear max_non_root_transform_delta=0.00003052
DRR05 REST CROP RECT PASS
DRR01 FIGHT MOVIE output/drr05/packer-smoke/rest_front_release_left_branch_right.mp4
stream|codec_type=video|width=3840|height=1080
stream|codec_type=audio
```

The packaging smoke uses the retained drr-01 AVI inputs. Fresh drr-05
native captures are pending.

### Focused tests and initial default-group receipts

```text
Release
DRR01 FOCUSED GODOT PASS failures=0
Ran 111 tests in 133.826s
OK
Ran 1 test in 31.622s
OK
Branch
DRR01 FOCUSED GODOT PASS failures=0
Ran 111 tests in 283.385s
OK
error: command timed out after 30 seconds.
Ran 1 test in 97.606s
FAILED (failures=1)
error: command timed out after 30 seconds.
Ran 1 test in 45.850s
FAILED (failures=1)
Ran 3 tests in 0.106s
OK
PASS: Rules text lint (16 existing hits)
SELECTED MODULES: 23 of 59
FAIL: test_parent_pipe_eof_cancels_active_package_stage (test_program_suite_runner.ProgramSuiteRunnerTests)
ERROR: test_real_fixture_stages_initialize_namespaces_and_run_complete_contracts (test_program_suite_runner.ProgramSuiteRunnerTests)
FAIL: test_approved_content (test_approved_content_manifest.ApprovedContentManifestTests)
FAIL: test_killing_runner_mid_godot_test_leaves_no_godot_child (test_godot_task_runner.GodotTaskRunnerTests)
FAIL: test_timeout_kills_a_term_ignoring_descendant (test_godot_task_runner.GodotTaskRunnerTests)
Ran 196 tests in 126.586s
FAILED (failures=4, errors=1)
PYTHON SUITE WALL: 126.586s; results: /Users/borgerding/workspace/Labyrinth.worktrees/drr-05/output/drr05/python-default
```

The timed-out manifest checks reached the pack/runtime branch after the
pin and animated-sheet assertions. Running its build and load commands
directly with the task runner completed in both stages. The test's
30-second deadline and assertions are preserved.

```text
APPROVED CONTENT SMOKE: PASS
APPROVED CONTENT SMOKE: PASS
```

The build and load logs are in `output/drr05/approved-pack-smoke/`. The
verified fight fixture is `output/drr05/fixture.json`.

### Serial Python default-group receipts

Branch

```text
SELECTED MODULES: 23 of 59
FAIL: test_approved_content (test_approved_content_manifest.ApprovedContentManifestTests)
FAIL: test_killing_runner_mid_godot_test_leaves_no_godot_child (test_godot_task_runner.GodotTaskRunnerTests)
Ran 196 tests in 402.598s
FAILED (failures=2)
```

Release

```text
SELECTED MODULES: 23 of 59
FAIL: test_approved_content (test_approved_content_manifest.ApprovedContentManifestTests)
FAIL: test_killing_runner_mid_godot_test_leaves_no_godot_child (test_godot_task_runner.GodotTaskRunnerTests)
FAIL: test_real_parent_failure_and_timeout_fail_whole_run_and_name_child (test_program_suite_runner.ProgramSuiteRunnerTests) (child='deliberate_failure')
FAIL: test_real_parent_failure_and_timeout_fail_whole_run_and_name_child (test_program_suite_runner.ProgramSuiteRunnerTests) (child='hung_child')
FAIL: test_real_parent_prints_whole_logs_in_manifest_order (test_program_suite_runner.ProgramSuiteRunnerTests)
ERROR: test_real_fixture_stages_initialize_namespaces_and_run_complete_contracts (test_program_suite_runner.ProgramSuiteRunnerTests)
Ran 196 tests in 379.218s
FAILED (failures=5, errors=1)
```

Both branch rerun failures also occurred on the pinned drr-03 baseline. The
package stage exceeded the test's fixed deadline, and the cancellation
test's Godot child did not start before its assertion. The baseline also
reported program-runner failures. The isolated branch retry had no
program-runner failures. The sandbox denied the optional learned timings
write in Git metadata. The full logs are in the corresponding
`output/drr05/{branch,release}/python-default*.log` files.

## Round 1 · Free anchor options

Production uses A at 1.78. The tail and tail socket are airborne for the
contact audit. All measured non-walk poses pass, including the rests, idle
and the actions other than death. Both views still miss during the near
hind paw's planted walk phase. Option B includes the floor-contact tail
and has zero passing scales among the 39 tested. The native comparison
uses the failing 1.40 endpoint for B.

I treated the walk exception in A as specific to walking. The unrestricted
max-min fit put 118 rear forepaw pixels outside at rest while improving
the rear walk margin to −18.789 px. The production fit retains the brief's
rest, idle and action containment and maximizes the minimum margin among
anchors that satisfy those constraints and the 10 px centroid limit.

| Option | Scale | Front minimum | Rear minimum | Binding sample |
| --- | ---: | ---: | ---: | --- |
| A | 1.78 | −11.607 px | −32.353 px | `foot_near@33`, walk phase 0.66 in both views |
| B trial | 1.40 | −3.369 px | −9.056 px | `foot_near@33`, walk phase 0.66 in both views |

The fit evaluates the full opaque source texel area against the four
inset edges. The paired per-clip counts use screen-pixel centres. For
option B, an opaque 2×2 block in the planted near hind paw certifies an
outside screen pixel even with the full 10 px of root movement in the
most favorable direction. Across the tested scales, the strongest view
at each scale guarantees at least 7.396 px of spill. Shrinking the
art preserves the same screen-space planted displacement along the
resolved tile step. The direct 1.40 Godot sweep agreed with the
rescaled-sole model to within 0.000077 px.

The forepaw audit compares each action pose's bottom three painted rows
with that forepaw's rest floor projection. More than 4 screen px above
that reference removes the forepaw from the contact set. This resolves
the round-zero placeholder. Death stays in the per-clip counts with
`EXEMPT` and has no influence on the fit or the scale search.

The capsule retains the original endpoints, half-widths and alpha. The
front source anchor and HUD height are `(119.538631, 203.191263)` and
181.191263 px. The rear source anchor and height are
`(142.829635, 187.721081)` and 171.721081 px. The new action envelope
is `Rect2(-144, -184, 288, 252)` before the existing margin. The
measured encounter camera and tile projection are identical to round zero.

The runtime scale lives on `ActorPresentation.PROFILES`. `GameData`
resolves it into the existing catalog field for board, framing, lineup,
and other readers. The initial default-group run detected the catalog
compatibility gap. The final catalog loader restores that field from the
profile. The art-identity reader consumes the same authored scale.
The density registry's derivation now points to the profile and retains
its existing calibration. The two approved layout pins reflect the new
root registrations.

### Native stills

Run from the task worktree on a machine with the native renderer.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-05 && tools/drr05/native.sh --options "$PWD/output/drr05/round1/native"
```

The launcher captures A front, A rear, B front, and B rear in the same
mounted fight with Iskaldra as the only board actor and the camera
locked to the same tiles. It writes four untouched `*_1920x1080.png`
frames, eight `*_{1,3}x.png` crops with the 1 px `#e8c84a` line,
and four `{front,rear}_A_left_B_right_{1,3}x.png` comparisons. The
3×3 tile neighbourhood adds a row and column behind the footprint.
All four crops share the same bounds, including any headroom required
by the painted silhouettes. The alternative profile and catalog scale
are loaded into the proof process only. The production worktree uses A.

The dry rehearsal confirmed both facings and scales, one board actor
and an identical camera for all four stills. The PNG packer rehearsal
used the retained drr-01 screenshots to verify cropping, color and
side-by-side composition. Fresh captures require the owner command.

### Headless reproduction

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-05
r="$PWD/output/drr05/round1"
tools/drr05/headless.sh . "$r/final-camera" output/drr05/fixture.log geometry
tools/drr05/headless.sh . "$r/final-live" output/drr05/fixture.log walk_front walk_rear stride_front stride_rear
tools/drr05/headless.sh . "$r/live" output/drr05/fixture.log talon hit
tools/drr05/native.sh --options-dry-run "$r/native-dry-final"
set --
for original in output/drr05/branch/live/*.json; do
    name=${original##*/}
    take="$original"
    if [ -s "$r/final-live/$name" ]; then
        take="$r/final-live/$name"
    elif [ -s "$r/live/$name" ]; then
        take="$r/live/$name"
    fi
    set -- "$@" "$take"
done
python3 tools/drr05/fit_options.py "$r/final-camera/geometry.json" --live-geometry output/drr05/branch/geometry.json \
    --live "$@" --dragon iskaldra --report "$r/final-fit.json" --options-out "$r/recomputed-options.json"
python3 tools/godot_task_runner.py --task-id drr-05 --stream -- godot --headless --path . --script tools/drr01/focused.gd
python3 tools/drr01/audit_poses.py "$r" --production
python3 tests/test_art_identity_gate.py
LABYRINTH_TASK_ID=drr-05 python3 tools/run_python_suite.py --shards 1 --output-dir "$r/python-default-final"
```

The sampled sweep uses the final runtime rig in both views. Live walk
samples are from final production. Live hit and talon samples were
recaptured during the fit and are normalized back to the rig's source
coordinates. The other live action samples reuse the round-zero
schedule with the same camera and unchanged non-root pose data.

### Round 1 files

- Production profile and catalog scale in `scripts/actor_presentation.gd`,
  `scripts/game_data.gd`, and `data/enemies.json`.
- Iskaldra's bind-root layouts and the two corresponding approved pins.
- Density scale provenance in `spec/assets/board_pixel_density/registry.json`
  and scale metadata wiring in `tools/art_identity_gate.py`.
- Native stills and scale sweep in `tools/drr05/`. Updated shared proof
  hooks in `tools/drr01/fight.gd` and profile preservation in
  `tools/drr01/stage_assets.py`.

### Round 1 fit and footprint receipts

```text
DRR05 FIT option=A scale=1.78 view=front min_margin_px=-11.606959 worst=foot_near@33 FAIL
DRR05 ANCHOR option=A front source=[119.538631, 203.191263] centroid_distance_px=9.999900 take=walk
DRR05 FIT option=A scale=1.78 view=rear min_margin_px=-32.352602 worst=foot_near@33 FAIL
DRR05 ANCHOR option=A rear source=[142.829635, 187.721081] centroid_distance_px=3.564160 take=walk
DRR05 FIT option=A scale=1.78 view=overall min_margin_px=-32.352602 worst=foot_near@33 FAIL
DRR05 FOOTPRINT option=A front death frames=40 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR05 FOOTPRINT option=A front hit frames=23 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front idle frames=121 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front lance frames=56 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front mantle frames=30 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front rest frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front roar frames=115 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front storm frames=37 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front talon frames=35 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front walk frames=51 outside_px=973 max_outside_px=208 worst=foot_near@33 FAIL
DRR05 FOOTPRINT option=A front live-death frames=87 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR05 FOOTPRINT option=A front live-hit frames=26 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front live-mantle frames=59 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front live-rest_front frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front live-roar frames=114 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front live-stride_front-1-tiles frames=12 outside_px=267 max_outside_px=208 worst=foot_near@6 FAIL
DRR05 FOOTPRINT option=A front live-stride_front-2-tiles frames=23 outside_px=562 max_outside_px=216 worst=foot_near@17 FAIL
DRR05 FOOTPRINT option=A front live-talon frames=46 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front live-walk_front frames=23 outside_px=562 max_outside_px=216 worst=foot_near@18 FAIL
DRR05 FOOTPRINT option=A rear death frames=40 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR05 FOOTPRINT option=A rear hit frames=23 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear idle frames=121 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear lance frames=56 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear mantle frames=30 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear rest frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear roar frames=115 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear storm frames=37 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear talon frames=35 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear walk frames=51 outside_px=6519 max_outside_px=352 worst=foot_near@33 FAIL
DRR05 FOOTPRINT option=A rear live-idle frames=240 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear live-lance frames=88 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear live-rest_back frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear live-storm frames=88 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear live-stride_rear-1-tiles frames=12 outside_px=1536 max_outside_px=352 worst=foot_near@6 FAIL
DRR05 FOOTPRINT option=A rear live-stride_rear-2-tiles frames=23 outside_px=3053 max_outside_px=352 worst=foot_near@17 FAIL
DRR05 FOOTPRINT option=A rear live-walk_rear frames=12 outside_px=1536 max_outside_px=352 worst=foot_near@7 FAIL
DRR05 FIT option=B scale=1.40 view=front min_margin_px=-3.368495 worst=foot_near@33 FAIL
DRR05 ANCHOR option=B front source=[121.807408, 201.025592] centroid_distance_px=9.999900 take=walk
DRR05 FIT option=B scale=1.40 view=rear min_margin_px=-9.055821 worst=foot_near@33 FAIL
DRR05 ANCHOR option=B rear source=[135.054642, 203.271065] centroid_distance_px=9.999900 take=walk
DRR05 FIT option=B scale=1.40 view=overall min_margin_px=-9.055821 worst=foot_near@33 FAIL
DRR05 FOOTPRINT option=B front death frames=40 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR05 FOOTPRINT option=B front hit frames=23 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front idle frames=121 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front lance frames=56 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front mantle frames=30 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front rest frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front roar frames=115 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front storm frames=37 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front talon frames=35 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front walk frames=51 outside_px=46 max_outside_px=23 worst=foot_near@33 FAIL
DRR05 FOOTPRINT option=B front live-death frames=87 outside_px=44 max_outside_px=18 worst=tail@43 EXEMPT
DRR05 FOOTPRINT option=B front live-hit frames=26 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front live-mantle frames=59 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front live-rest_front frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front live-roar frames=114 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front live-stride_front-1-tiles frames=12 outside_px=23 max_outside_px=23 worst=foot_near@6 FAIL
DRR05 FOOTPRINT option=B front live-stride_front-2-tiles frames=23 outside_px=45 max_outside_px=23 worst=foot_near@6 FAIL
DRR05 FOOTPRINT option=B front live-talon frames=46 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front live-walk_front frames=23 outside_px=45 max_outside_px=23 worst=foot_near@7 FAIL
DRR05 FOOTPRINT option=B rear death frames=40 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR05 FOOTPRINT option=B rear hit frames=23 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear idle frames=121 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear lance frames=56 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear mantle frames=30 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear rest frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear roar frames=115 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear storm frames=37 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear talon frames=35 outside_px=29 max_outside_px=29 worst=talon_far@29 FAIL
DRR05 FOOTPRINT option=B rear walk frames=51 outside_px=363 max_outside_px=102 worst=foot_near@33 FAIL
DRR05 FOOTPRINT option=B rear live-idle frames=240 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear live-lance frames=88 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear live-rest_back frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear live-storm frames=88 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear live-stride_rear-1-tiles frames=12 outside_px=112 max_outside_px=102 worst=foot_near@6 FAIL
DRR05 FOOTPRINT option=B rear live-stride_rear-2-tiles frames=23 outside_px=245 max_outside_px=118 worst=foot_near@6 FAIL
DRR05 FOOTPRINT option=B rear live-walk_rear frames=12 outside_px=112 max_outside_px=102 worst=foot_near@7 FAIL
DRR05 SCALE SEARCH option=B tested=39 passing=0 minimum_guaranteed_spill_px=7.396874
```

### Round 1 rig, stills, and suite receipts

```text
focused-final.log
DRR01 FOCUSED GODOT PASS failures=0
pose-audit-final.log
DRR01 death front frames=40 budget=PASS tears=0
DRR01 hit front frames=23 budget=PASS tears=0
DRR01 idle front frames=121 budget=PASS tears=0
DRR01 lance front frames=56 budget=PASS tears=0
DRR01 mantle front frames=30 budget=PASS tears=0
DRR01 rest front frames=1 budget=PASS tears=0
DRR01 roar front frames=115 budget=PASS tears=0
DRR01 storm front frames=37 budget=PASS tears=0
DRR01 talon front frames=35 budget=PASS tears=0
DRR01 walk front frames=51 budget=PASS tears=0
DRR01 death rear frames=40 budget=PASS tears=0
DRR01 hit rear frames=23 budget=PASS tears=0
DRR01 idle rear frames=121 budget=PASS tears=0
DRR01 lance rear frames=56 budget=PASS tears=0
DRR01 mantle rear frames=30 budget=PASS tears=0
DRR01 rest rear frames=1 budget=PASS tears=0
DRR01 roar rear frames=115 budget=PASS tears=0
DRR01 storm rear frames=37 budget=PASS tears=0
DRR01 talon rear frames=35 budget=PASS tears=0
DRR01 walk rear frames=51 budget=PASS tears=0
DRR01 BOUNDS mirrored_from_floor=-144,-184,144,68
DRR01 FLOOR rear_vs_front=0.947734 FAIL
DRR01 SIZE front_height_ratio=DIRECTOR_CONFIRMED rear_vs_front=1.026786 PASS
DRR01 PASS clips=10 failed_clip_views=0
final-live.log
DRR01 FIGHT DRY RUN walk_front PASS frames=23
DRR01 FIGHT DRY RUN walk_rear PASS frames=12
DRR01 STRIDE walk_front tiles=1 strides=1 samples=12 max_plant_slide_px=0.000086 phase_error=0.000000 idle_bind=PASS
DRR01 STRIDE walk_front tiles=2 strides=2 samples=23 max_plant_slide_px=0.000086 phase_error=0.000000 idle_bind=PASS
DRR01 FIGHT DRY RUN walk_front PASS frames=35
DRR01 STRIDE walk_rear tiles=1 strides=1 samples=12 max_plant_slide_px=0.000153 phase_error=0.000001 idle_bind=PASS
DRR01 STRIDE walk_rear tiles=2 strides=2 samples=23 max_plant_slide_px=0.000153 phase_error=0.000001 idle_bind=PASS
DRR01 FIGHT DRY RUN walk_rear PASS frames=35
native-dry-final.log
DRR05 STILL A front scale=1.78 same_camera=PASS actors=1
DRR05 STILL A rear scale=1.78 same_camera=PASS actors=1
DRR05 STILL B front scale=1.40 same_camera=PASS actors=1
DRR05 STILL B rear scale=1.40 same_camera=PASS actors=1
DRR01 FIGHT DRY RUN rest_front PASS frames=4
art.log
Ran 111 tests in 81.235s
OK
python-default-final.log
SELECTED MODULES: 23 of 59
FAIL: test_approved_content (test_approved_content_manifest.ApprovedContentManifestTests)
error: command timed out after 30 seconds.
Ran 196 tests in 104.180s
FAILED (failures=1)
DRR05 WALK SCALE CHECK front scale=1.40 max_model_error_px=0.000077 PASS
DRR05 WALK SCALE CHECK rear scale=1.40 max_model_error_px=0.000056 PASS
DRR05 STILL PACK REHEARSAL PASS originals=4 crops=8 comparisons=4
DRR05 ROUND 1 INVENTORY PASS
```

The legacy floor-height ratio reports `0.947734 FAIL`. Its earlier
centroid requirement was superseded by the free-anchor fit. Joint
budgets, seams, and the painted height ratio pass. Maximum final
planted-sole drift is 0.000153 px.

The two round-zero default-group failures were
`test_approved_content_manifest.ApprovedContentManifestTests.test_approved_content`
and `test_godot_task_runner.GodotTaskRunnerTests.test_killing_runner_mid_godot_test_leaves_no_godot_child`.
The final round-one run reproduced the 30-second package deadline.
The runner cancellation test passed in that run.

The direct production-only pack build and load passed with the task
runner. The approved-content test's 30-second deadline is preserved.

```text
APPROVED CONTENT SMOKE: PASS
APPROVED CONTENT SMOKE: PASS
```

The temporary pack was removed after the load. Its receipts are in
`output/drr05/round1/approved-pack/{build,load}.log`.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-05
pack="$PWD/output/drr05/round1/approved-pack"
mkdir -p "$pack"
python3 tools/godot_task_runner.py --task-id drr-05 --timeout 180 --stream -- godot --headless --path . --script tests/helpers/approved_content_smoke.gd -- --pack "$pack/approved.pck"
printf '%s\n' 'config_version=5' > "$pack/project.godot"
python3 tools/godot_task_runner.py --project "$pack" --task-id drr-05 --timeout 180 --stream -- godot --headless --path "$pack" --main-pack "$pack/approved.pck" --script res://tests/helpers/approved_content_smoke.gd
```

The proof allows 0.0001 screen px of storage slack for six-decimal
anchor coordinates. The still witness waits three draw frames after a
view change. These numerical and capture settings are proof defaults.

## Round 2 walk and death exempt

Production uses Option A at 1.78. Rest, idle and every sampled
non-exempt action have zero outside pixels in both views. Walk and
death retain per-clip counts with `EXEMPT` on simulated and live traces.

| Production view | Root anchor in source px | Centroid distance in screen px | HUD height in source px |
| --- | --- | ---: | ---: |
| Front | `(111.415795, 204.532954)` | 9.042518 | 182.532954 |
| Rear | `(144.282995, 184.814361)` | 6.607025 | 168.814361 |

The fit constrains the Euclidean centroid distance to 10 screen px.
The HUD uses the same source landmarks at y=22 and y=16. The
recomputed mirrored action envelope is `Rect2(-146, -186, 292, 257)`.
The only changed rig coordinates are the root bind positions. The
ground-contact capsule is byte-identical to round 1.

Option B includes `tail` when its underside is within 4 screen px of
the floor. In both rests, `tail` is the only floor-contact tail part.
All 39 scales from 1.78 through 1.40 were fitted. At the
proof-only 1.40 fallback, the rear view's binding sample is
`talon_far@29` at −1.236789 px, with two outside screen pixels. The rear
hit also spills eight tail pixels across the take, with a peak of four
at frame 4. Both rests rasterize with zero outside pixels.

The fit uses newly sampled production animation geometry from the 1920×1080
fight and retained live traces, with the trace anchors normalized to the source
rig. The fit data produced with the final production anchor matches the staged
fit data byte for byte.

### Footprint and fit receipts

```text
DRR05 FIT option=A scale=1.78 view=front min_margin_px=2.277791 worst=foot_near@5 PASS
DRR05 ANCHOR option=A front source=[111.415795, 204.532954] centroid_distance_px=9.042518 take=live-hit
DRR05 FIT option=A scale=1.78 view=rear min_margin_px=3.042965 worst=talon_far@30 PASS
DRR05 ANCHOR option=A rear source=[144.282995, 184.814361] centroid_distance_px=6.607025 take=talon
DRR05 FIT option=A scale=1.78 view=overall min_margin_px=2.277791 worst=foot_near@5 PASS
DRR05 FOOTPRINT option=A front death frames=40 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR05 FOOTPRINT option=A front hit frames=23 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front idle frames=121 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front lance frames=56 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front mantle frames=30 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front rest frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front roar frames=115 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front storm frames=37 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front talon frames=35 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front walk frames=51 outside_px=2029 max_outside_px=306 worst=foot_near@33 EXEMPT
DRR05 FOOTPRINT option=A front live-death frames=87 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR05 FOOTPRINT option=A front live-hit frames=26 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front live-mantle frames=59 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front live-rest_front frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front live-roar frames=114 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front live-stride_front-1-tiles frames=12 outside_px=530 max_outside_px=306 worst=foot_near@6 EXEMPT
DRR05 FOOTPRINT option=A front live-stride_front-2-tiles frames=23 outside_px=1074 max_outside_px=308 worst=foot_near@17 EXEMPT
DRR05 FOOTPRINT option=A front live-talon frames=46 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A front live-walk_front frames=23 outside_px=1074 max_outside_px=308 worst=foot_near@18 EXEMPT
DRR05 FOOTPRINT option=A rear death frames=40 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR05 FOOTPRINT option=A rear hit frames=23 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear idle frames=121 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear lance frames=56 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear mantle frames=30 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear rest frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear roar frames=115 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear storm frames=37 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear talon frames=35 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear walk frames=51 outside_px=7118 max_outside_px=342 worst=foot_near@33 EXEMPT
DRR05 FOOTPRINT option=A rear live-idle frames=240 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear live-lance frames=88 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear live-rest_back frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear live-storm frames=88 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=A rear live-stride_rear-1-tiles frames=12 outside_px=1663 max_outside_px=342 worst=foot_near@6 EXEMPT
DRR05 FOOTPRINT option=A rear live-stride_rear-2-tiles frames=23 outside_px=3345 max_outside_px=342 worst=foot_near@17 EXEMPT
DRR05 FOOTPRINT option=A rear live-walk_rear frames=12 outside_px=1663 max_outside_px=342 worst=foot_near@7 EXEMPT
DRR05 FIT option=B scale=1.40 view=front min_margin_px=4.823170 worst=talon_far@21 PASS
DRR05 ANCHOR option=B front source=[126.022655, 208.768486] centroid_distance_px=8.240864 take=live-hit
DRR05 FIT option=B scale=1.40 view=rear min_margin_px=-1.236789 worst=talon_far@29 FAIL
DRR05 ANCHOR option=B rear source=[136.439889, 200.500571] centroid_distance_px=7.718798 take=talon
DRR05 FIT option=B scale=1.40 view=overall min_margin_px=-1.236789 worst=talon_far@29 FAIL
DRR05 FOOTPRINT option=B front death frames=40 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR05 FOOTPRINT option=B front hit frames=23 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front idle frames=121 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front lance frames=56 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front mantle frames=30 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front rest frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front roar frames=115 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front storm frames=37 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front talon frames=35 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front walk frames=51 outside_px=270 max_outside_px=87 worst=foot_near@33 EXEMPT
DRR05 FOOTPRINT option=B front live-death frames=87 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR05 FOOTPRINT option=B front live-hit frames=26 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front live-mantle frames=59 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front live-rest_front frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front live-roar frames=114 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front live-stride_front-1-tiles frames=12 outside_px=87 max_outside_px=87 worst=foot_near@6 EXEMPT
DRR05 FOOTPRINT option=B front live-stride_front-2-tiles frames=23 outside_px=181 max_outside_px=91 worst=foot_near@17 EXEMPT
DRR05 FOOTPRINT option=B front live-talon frames=46 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B front live-walk_front frames=23 outside_px=181 max_outside_px=91 worst=foot_near@18 EXEMPT
DRR05 FOOTPRINT option=B rear death frames=40 outside_px=4 max_outside_px=4 worst=tail@15 EXEMPT
DRR05 FOOTPRINT option=B rear hit frames=23 outside_px=8 max_outside_px=4 worst=tail@4 FAIL
DRR05 FOOTPRINT option=B rear idle frames=121 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear lance frames=56 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear mantle frames=30 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear rest frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear roar frames=115 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear storm frames=37 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear talon frames=35 outside_px=2 max_outside_px=2 worst=talon_far@29 FAIL
DRR05 FOOTPRINT option=B rear walk frames=51 outside_px=624 max_outside_px=143 worst=foot_near@33 EXEMPT
DRR05 FOOTPRINT option=B rear live-idle frames=240 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear live-lance frames=88 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear live-rest_back frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear live-storm frames=88 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=B rear live-stride_rear-1-tiles frames=12 outside_px=175 max_outside_px=143 worst=foot_near@6 EXEMPT
DRR05 FOOTPRINT option=B rear live-stride_rear-2-tiles frames=23 outside_px=382 max_outside_px=162 worst=foot_near@6 EXEMPT
DRR05 FOOTPRINT option=B rear live-walk_rear frames=12 outside_px=175 max_outside_px=143 worst=foot_near@7 EXEMPT
DRR05 SCALE SEARCH option=B tested=39 passing=0
DRR05 ROUND 2 INVENTORY PASS exempt_rows=22 B_trials=39 capsule=unchanged
```

### Changed files

- `assets/units/iskaldra_cutout/front.json` and `rear.json` store the new root anchors.
- `scripts/actor_presentation.gd` applies those anchors and the recomputed HUD heights and action bounds.
- `tests/approved_asset_pins.json` records the updated layout hashes and profile coordinates.
- `tools/drr05/fit_options.py` shares the walk and death exemptions between fitting and reporting.
- `tools/drr05/options.json` supplies the verified A profile and the 1.40 B fallback to the stills probe.
- `tools/drr05/native.sh`, `rest_options.gd`, and `pack_rest_options.py` collect the four matched views and label the failing trial.
- `tools/drr05/result.md` records the round 2 proof.

```text
DRR01 ISKALDRA PIN assets/units/iskaldra_cutout/front.json f8e6550d1767f08ab9a8130d3425afdbf096ecfb -> d48f78919faf187ee45822e2c53b1d8980f54c45
DRR01 ISKALDRA PIN assets/units/iskaldra_cutout/rear.json 44c975afcde49c1ebc851adfe2fddb210437f117 -> 732063148219dbdfcf861f29d287ff71301515ee
DRR01 ISKALDRA ASSET PINS UPDATED
```

### Reproduction commands

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-05
r="$PWD/output/drr05/round2"
tools/drr05/headless.sh . "$r/camera" output/drr05/fixture.log geometry
set --
for take in output/drr05/branch/live/*.json; do
    name=${take##*/}
    for dir in output/drr05/round1/live output/drr05/round1/final-live; do
        if [ -s "$dir/$name" ]; then take="$dir/$name"; fi
    done
    set -- "$@" "$take"
done
PYTHONDONTWRITEBYTECODE=1 python3 tools/drr05/fit_options.py "$r/camera/geometry.json" \
    --live-geometry output/drr05/branch/geometry.json --live "$@" --dragon iskaldra \
    --report "$r/fit.json" --options-out "$r/refit-options.json"
python3 tools/drr05/stage_option_a.py "$r/fit.json"
cmp tools/drr05/options.json "$r/refit-options.json"
python3 tools/godot_task_runner.py --task-id drr-05 --stream -- godot --headless --path . --script tools/drr01/focused.gd
python3 -c 'import json, pathlib, sys; root = pathlib.Path(sys.argv[1]); (root / "poses.json").write_text(json.dumps(json.loads((root / "camera/geometry.json").read_text())["geometry"]["poses"]))' "$r"
python3 tools/drr01/audit_poses.py "$r" --production
python3 tests/test_art_identity_gate.py
LABYRINTH_TASK_ID=drr-05 PYTHONDONTWRITEBYTECODE=1 python3 tools/run_python_suite.py \
    --changed-since HEAD --shards 1 --output-dir "$r/python-default"
tools/drr05/native.sh --options-dry-run "$r/native-dry"
```

### Native proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-05
tools/drr05/native.sh --options "$PWD/output/drr05/round2/native"
```

The command builds and verifies its own encounter fixture and writes four
unoutlined 1920×1080 frames, eight outlined 1× and 3× crops, and four
side-by-side comparisons. The failing trial carries `B_FAIL` in the
output names. The camera and tile stay fixed across each view and option.
The windowed capture remains for the design owner. The headless dry run
verifies framing and chosen profiles. The packer rehearsal uses the
retained drr-01 frames to check output sizing and naming.

### Test receipts

```text
DRR01 FIGHT DRY RUN rest_front PASS frames=1
DRR01 FOCUSED GODOT PASS failures=0
DRR01 death front frames=40 budget=PASS tears=0
DRR01 hit front frames=23 budget=PASS tears=0
DRR01 idle front frames=121 budget=PASS tears=0
DRR01 lance front frames=56 budget=PASS tears=0
DRR01 mantle front frames=30 budget=PASS tears=0
DRR01 rest front frames=1 budget=PASS tears=0
DRR01 roar front frames=115 budget=PASS tears=0
DRR01 storm front frames=37 budget=PASS tears=0
DRR01 talon front frames=35 budget=PASS tears=0
DRR01 walk front frames=51 budget=PASS tears=0
DRR01 death rear frames=40 budget=PASS tears=0
DRR01 hit rear frames=23 budget=PASS tears=0
DRR01 idle rear frames=121 budget=PASS tears=0
DRR01 lance rear frames=56 budget=PASS tears=0
DRR01 mantle rear frames=30 budget=PASS tears=0
DRR01 rest rear frames=1 budget=PASS tears=0
DRR01 roar rear frames=115 budget=PASS tears=0
DRR01 storm rear frames=37 budget=PASS tears=0
DRR01 talon rear frames=35 budget=PASS tears=0
DRR01 walk rear frames=51 budget=PASS tears=0
DRR01 BOUNDS mirrored_from_floor=-146,-186,146,71
DRR01 FLOOR rear_vs_front=0.924843 FAIL
DRR01 SIZE front_height_ratio=DIRECTOR_CONFIRMED rear_vs_front=1.026786 PASS
DRR01 PASS clips=10 failed_clip_views=0
DRR05 STILL A front scale=1.78 fit=PASS same_camera=PASS actors=1
DRR05 STILL A rear scale=1.78 fit=PASS same_camera=PASS actors=1
DRR05 STILL B front scale=1.40 fit=FAIL same_camera=PASS actors=1
DRR05 STILL B rear scale=1.40 fit=FAIL same_camera=PASS actors=1
DRR01 FIGHT DRY RUN rest_front PASS frames=4
DRR05 STILL PACK rows=4 crop=(829,311,1222,551) option_B=FAIL
DRR05 STILL PACK REHEARSAL PASS originals=4 crops=8 comparisons=4
Ran 111 tests in 225.818s
OK
SELECTED MODULES: 23 of 59
SHARD 1 COMPLETE: 196 tests; 75.635s
MODULE test_approved_content_manifest: 14.722s
Ran 196 tests in 76.058s
OK
```

The audit's old floor-height ratio check reports `0.924843 FAIL` with the
free anchors. All 20 clip/view budget and seam checks pass, and the painted
height ratio remains 1.026786. The Python default group is required because
the approved-content check reads the changed profile, layouts and pin file.
The approved-content pack completed within its 30-second deadline on this run.
The test logs and JSON receipts are under `output/drr05/round2/`.

The default native destination is `output/drr05/round2/native`. The fit
uses the existing six-decimal coordinates and 0.0001 screen px storage
slack. Round 2 adds no design placeholders.
