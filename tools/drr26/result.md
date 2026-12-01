# DRR-26 · Vaeloryx rear far hind leg

> Rounds 0 and 1 are superseded by the owner’s 2026-11-30 vaeloryx-rear-leg verdict. Round 2 is the current implementation.

Implemented in the uncommitted `codex/drr-26` worktree at director-data HEAD
`94ab2e9a3`. The comparison baseline is `fcc7d025d`. Risk tier is high.

The four rear far-hind paint layers are gone. The strict clip pixel criterion
remains open. Removing the leg exposes retained paint in some poses, and the
CPU Skyhook proof found small newly enclosed transparent pixels. The specified
retained paint, joints and motion are intact.

## Release integration

`10f7b126b` and the task share ancestor `7c0cfeb40`. The write-tree merge
calculation hit `error: unable to create temporary file: Operation not permitted`
and `fatal: failure to merge`. The release integration was then prepared as
ordinary file changes with the read-only three-way comparison, `git apply`
for the nonoverlapping files and `git merge-file -p --diff3` for
`scripts/combat_board_view.gd`. The shared script merged cleanly. The other
134 incoming paths match release byte for byte. The release delta has zero
generated-record paths, so no generated conflict required a resolution.
The pre-existing non-Vaeloryx records on the task branch were preserved.
Git HEAD, index and branch metadata retain their initial state.

```text
DRR26 MERGE release=10f7b126b conflicts=0 resolved=[]
DRR26 RELEASE FILES identical=134/134 three_way=scripts/combat_board_view.gd PASS
```

## Design decisions implemented

1. **Painting.** The third gate step replays the protected edit and binary mask
   at `[233, 781, 447, 1010]` in the original processing frame. The raw
   digest matches and the processed PNG has zero differing pixels against
   the director's reference. The director's processed digest is SHA-256 of
   the plain RGBA bytes. The gate wraps the same pixels with a format marker
   and dimensions and records `de3df164f7f6ab65ac8d52992d83661676d70ecb4f22ccdd1d981337806717d3`.
   The receipt, kit version, adoption entry and review sheet bind the replay.
2. **Rig parts.** Removed `hind_far`, `claw_hind_far`, `socket_hind_far`
   and `socket_claw_hind_far` and the mesh replacements for the first and
   third. The remaining 25 parts and meshes are identical to drr-22. The
   density partition and registered source use the surviving assembly.
   [Per-part digest table](part_digests.md)
3. **Bones.** The 23-joint graph still includes `upper_hind_far`,
   `lower_hind_far` and `claw_hind_far`. The pose sampler returns identical
   transforms against both layouts. The clip table and motion scripts retain
   their original bytes.
4. **Contact.** Both far hind contact fields use (131.766, 209.544). The
   capsule was derived with the existing four-contact recipe. The layout
   keeps the authored floor anchor, with the exception recorded where the
   staging tool would otherwise derive it from the contacts.
5. **Rest and records.** The staged rear rest changed 714 exclusively far-leg
   pixels and retained its bounding rectangle. Rear paint records and pins
   were updated. The texture-shadow resource has one shared rear entry for
   both reflections. The production path read the refreshed entry in each
   reflection. The front certificate, rest receipt and cache entry retain
   their original bytes. The native launcher installs and records the
   rear rest after verifying it against the staged assembly.

## Numbered acceptance criteria

1. **Rear clip frames · Fail.** The CPU comparator uses the same transforms
   and layers in both assemblies, removes the four specified layers, compares
   RGBA and checks for newly enclosed transparency. It sampled 1,193 frames.
   Nineteen of the 22 clip/reflection pairs failed. Revealing retained paint
   at shared pixels violates the exclusive-paint requirement. Skyhook also
   reveals enclosed transparency in each reflection. Satisfying the strict
   condition would require a change to the approved paint or the acceptance
   criterion. The turn probe records the rear frame of the immediate facing
   swap. The authored rear roar is checked by the pose sampler, while production
   roar selects the front. Grounded death freezes the previously submitted pose,
   which the focused harness checks.
2. **Size and registration · Pass.** The live board measurement checks all four
   facing/reflection pairs. The baseline projection uses the same protected
   draw dimensions, scale and alignment and the original raster bounds and
   floor anchors. Measured height is 163.084 screen px front and 179.283 rear.
   Projected logical and padded draw rect deltas and sole shift are zero.
3. **Planted gait · Pass.** RunScene performed one- and two-tile walks in
   both rear reflections. All three painted feet furnished repeated stance
   samples. Maximum drift is 0.000244 screen px on the left and 0.000153 on the
   right. Each segment ended on a whole support cycle.
4. **Typed arrays · Pass by source inspection.** New GDScript uses explicitly
   typed temporaries or typed declarations. The relevant scripts loaded in
   Godot 4.6.1 on macOS. Windows execution is pending.

[Rest CPU sheet](sheet_rest.png) · [Clip CPU sheet](sheet_clips.png) · [Art gate review sheet](../../spec/art_identity/adoptions/vaeloryx/rear/review.png)

## Chosen defaults

- CPU proof uses a 360×300 cell with floor point (180, 218), nearest-neighbor
  sampling, and each reflection's measured depth-4 fight size. Rest zoom
  is 4× native source size. The clips sheet selects the peak displacement
  of the old far hind paw relative to its hip.
- The authored sample count is the larger of the authored frame count and
  60 Hz, including both endpoints. Walk and turn frames come from the
  headless RunScene trace. Size tolerance is 1 screen px and the inherited
  planted-cycle tolerance is 0.001.
- The native launcher retains drr-22's depth-4 encounter, eight walk
  witnesses and release size references. Internal probe saves and output
  paths use the task runner's isolated directories.

## Design placeholders and open issues

- No new `TODO_DESIGN_*` placeholders. The existing candidate retains
  `TODO_DESIGN_vaeloryx_rear_owner_verdict` and
  `TODO_DESIGN_vaeloryx_rear_judge` for the director's inspection.
- Strict clip pixel exclusivity and the Skyhook gap criterion failed in CPU
  proof. The surviving paint and motion supply no authorized way to fill
  those gaps.
- Native 255×255 rest proof, the formal density rest receipt and the
  1920×1080 fight captures await the director. The art gate check passed
  with the staged rear entry in its existing legacy status.
- The Python default group checks tracked Godot sidecars and does not see
  the uncommitted `.gdignore` covering the director PNG. The same checker
  passed when supplied the intended file inventory. The initial parallel
  run also hit transient runner startup and manifest timeouts. The
  single-shard rerun reproduced only the tracked-sidecar failure.

## Proof for the design owner

Run the native rear rebake before the matched capture. The rebake
checks pixel parity, installs the rear rest, runs `--record-rests`,
refreshes the shadow copy and adoption bindings, and checks density and the
art gate. The paired launcher uses the clean drr-22 base and the release
reference worktree and validates all frames at 1920×1080 and 100% UI scale.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-26 && sh tools/drr26/adopt_native.sh "$PWD/output/drr26/native-rebake"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-26 && sh tools/drr26/native.sh "$PWD/output/drr26/native" --base-checkout ../drr-22 --release-checkout ../release
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-26 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-26 --run-id drr26-owner-encounter --manifest "$PWD/output/drr26/owner-encounter.json" --scenario dragon --dragon-id vaeloryx --dragon-case encounter --dragon-depth 4 --launch
```

The rebake manifest is `output/drr26/native-rebake/rests.json`. The fight
launcher writes per-view `base-*` and `task-*` folders and comparison PNGs in
`output/drr26/native/`. No native images were produced in this sandbox.

## Files changed

- `assets/units/vaeloryx_cutout/rear.json` records the paint removal,
  hidden contact and staged rest hash. `assets/units/vaeloryx_cutout/rear/rest.png`
  is the staged rear render. The four removed parts listed above and each
  matching `.png.import` were deleted from that directory.
- `scripts/actor_presentation.gd` updates the rear ground capsule.
  `assets/generated/unit_shadow_cache.res` binds the staged rear texture.
- Under `spec/art_identity/adoptions/vaeloryx/rear/`, `kit.json` appends the
  erase, `source.md` records provenance, and `processed.png` and
  `processed.json` record the gate replay. `candidate_entries.json`,
  `review.png` and `review.json` bind the rear proof.
  `source_partition_mask.png` records the retained paint, and
  `spec/art_identity/registry.json` updates the rear inventory entry.
- `spec/assets/board_pixel_density/registry.json` and `outputs.json` record
  rear paint and protect the historical front receipt. Under
  `spec/assets/board_pixel_density/sources/assets/units/vaeloryx_cutout/rear/`,
  `rest.png` records the retained source. The four removed parts and each
  matching `.png.import` were deleted from that directory.
- `tests/approved_asset_pins.json` updates the approved-content inventory
  and the rear file and image pins. `spec/vaeloryx_cutout_runtime.md` records
  the decision and floor anchor.
- Under `tools/drr26/`, `source.py` replays the gate, `rear.py` stages
  the rig and records, and `adoption.py` refreshes the rear review and pins.
  `focused.gd`, `poses.gd` and `live.gd` run the headless cutout, motion
  and board checks. `raster.py` and `proof.py` produce `part_digests.md`,
  `sheet_rest.png` and `sheet_clips.png`. `adopt_native.sh`,
  `rebake.gd`, `rebake_contract.json` and `shadow.gd` prepare the native
  rest and its records. `native.sh`, `native.gd` and `witnesses.py`
  capture and validate the paired fights. `.gdignore` and
  `director/.gdignore` exclude the proof material from Godot import.
  `result.md` is this record.

### Incoming release inventory

These are the paths brought in by step 0. The shared board script combines
release's fel changes with the existing dragon presentation. The other
release scripts, test updates and retained proof tools were copied exactly
from the release delta.

<details>
<summary>135 release paths</summary>

```text
M	scripts/action_icon_library.gd
M	scripts/board_occlusion_silhouettes.gd
A	scripts/collision_marker_edge_group.gd
A	scripts/collision_marker_edge_group.gd.uid
A	scripts/collision_marker_placement.gd
A	scripts/collision_marker_placement.gd.uid
M	scripts/combat_board_view.gd
M	scripts/combat_engine.gd
M	scripts/combat_hand_budget.gd
M	scripts/combat_hud_right_column.gd
M	scripts/enemy_mechanics/capacitor_view.gd
M	scripts/enemy_mechanics/lob_view.gd
M	scripts/grimoire_creature_page.gd
M	scripts/grimoire_library.gd
M	scripts/hand_fan_container.gd
M	scripts/known_move_text.gd
M	scripts/mark_badge_groups.gd
M	scripts/pre_battle_inspection_view.gd
M	scripts/run_scene.gd
M	tests/enc04_forecast_test.gd
M	tests/enc04_lob_playback.gd
M	tests/heirloom_notification_test.gd
M	tests/run_tests.gd
A	tools/fel48/compare.py
A	tools/fel48/crops.gd
A	tools/fel48/crops.gd.uid
A	tools/fel48/native.gd
A	tools/fel48/native.gd.uid
A	tools/fel48/native.sh
A	tools/fel48/proof_contract.json
A	tools/fel48/result.md
A	tools/fel48/table.gd
A	tools/fel48/table.gd.uid
A	tools/fel48/table.sh
A	tools/fel49/native-proof.json
A	tools/fel49/notice.gd
A	tools/fel49/notice.gd.uid
A	tools/fel49/parity.gd
A	tools/fel49/parity.gd.uid
A	tools/fel49/parity.py
A	tools/fel49/result.md
A	tools/fel50/catalogue.gd
A	tools/fel50/catalogue.gd.uid
A	tools/fel50/focused.gd
A	tools/fel50/focused.gd.uid
A	tools/fel50/native_contract.json
A	tools/fel50/result.md
A	tools/fel50/snare.gd
A	tools/fel50/snare.gd.uid
A	tools/fel53/capture.gd
A	tools/fel53/capture.gd.uid
A	tools/fel53/capture_contract.json
A	tools/fel53/card_geometry.gd
A	tools/fel53/card_geometry.gd.uid
A	tools/fel53/chain_probe.gd
A	tools/fel53/chain_probe.gd.uid
A	tools/fel53/handoff_probe.gd
A	tools/fel53/handoff_probe.gd.uid
A	tools/fel53/measure.gd
A	tools/fel53/measure.gd.uid
A	tools/fel53/result.md
A	tools/fel54/result.md
A	tools/fel54/sample_rail.gd
A	tools/fel54/sample_rail.gd.uid
A	tools/fel56/compare_fights.py
A	tools/fel56/fight_probe.gd
A	tools/fel56/fight_probe.gd.uid
A	tools/fel56/observe_scene.gd
A	tools/fel56/observe_scene.gd.uid
A	tools/fel56/proof_contract.json
A	tools/fel57/action_capture_contract.json
A	tools/fel57/draw_outcome_fixture.gd
A	tools/fel57/draw_outcome_fixture.gd.uid
A	tools/fel57/regression_probe.gd
A	tools/fel57/regression_probe.gd.uid
A	tools/fel57/resize_draw_capture_contract.json
A	tools/fel57/resize_draw_victory_capture_contract.json
A	tools/fel57/round_one_probe.gd
A	tools/fel57/round_one_probe.gd.uid
A	tools/fel57/round_three_probe.gd
A	tools/fel57/round_three_probe.gd.uid
A	tools/fel57/round_two_probe.gd
A	tools/fel57/round_two_probe.gd.uid
A	tools/fel58/card_preview_contract.json
A	tools/fel58/focused_suites.gd
A	tools/fel58/focused_suites.gd.uid
A	tools/fel58/forced_movement_preview_probe.gd
A	tools/fel58/forced_movement_preview_probe.gd.uid
A	tools/fel58/marker_proof.gd
A	tools/fel58/marker_proof.gd.uid
A	tools/fel58/opposing_gusts_contract.json
A	tools/fel58/reduced_wind_probe.gd
A	tools/fel58/reduced_wind_probe.gd.uid
A	tools/fel58/round_one_probe.gd
A	tools/fel58/round_one_probe.gd.uid
A	tools/fel58/round_two_probe.gd
A	tools/fel58/round_two_probe.gd.uid
A	tools/fel58/shared_edge_contract.json
A	tools/fel58/wind_probe.gd
A	tools/fel58/wind_probe.gd.uid
A	tools/fel58/wind_rest_contract.json
A	tools/fel59/capture_contract.json
A	tools/fel59/focused_hud.gd
A	tools/fel59/focused_hud.gd.uid
A	tools/fel59/paint_trace.gd
A	tools/fel59/paint_trace.gd.uid
A	tools/fel59/prove.py
A	tools/fel59/prove_review.py
A	tools/fel59/replay.gd
A	tools/fel59/replay.gd.uid
A	tools/fel59/review_replay.gd
A	tools/fel59/review_replay.gd.uid
A	tools/fel59/verify_trace.py
A	tools/fel60/badge_capture.gd
A	tools/fel60/badge_capture.gd.uid
A	tools/fel60/compare.py
A	tools/fel60/fire_trace.gd
A	tools/fel60/fire_trace.gd.uid
A	tools/fel60/focused_suites.gd
A	tools/fel60/focused_suites.gd.uid
A	tools/fel60/probe.gd
A	tools/fel60/probe.gd.uid
A	tools/fel60/proof_contract.json
A	tools/fel61/evidence.gd
A	tools/fel61/evidence.gd.uid
A	tools/fel61/focused.gd
A	tools/fel61/focused.gd.uid
A	tools/fel61/probe.gd
A	tools/fel61/probe.gd.uid
A	tools/fel61/probe_combat.gd
A	tools/fel61/probe_combat.gd.uid
A	tools/fel61/proof.json
A	tools/fel61/round_one.gd
A	tools/fel61/round_one.gd.uid
A	tools/fel61/verify.py
```

</details>

## Headless proof lines

The CPU clip counts are summed across frames. A changed pixel with retained
paint beneath the old leg counts toward `changed_px_outside_far_leg`.
`holes` counts newly transparent pixels disconnected from the exterior by
four-neighbor connectivity. The detail lines report the one-based sampled
frames that contain those pixels.

```text
DRR26 ERASE raw=b1a813126d9ecb84a35bafb13e0c5e778c1743c0fef7bf6724e282927498b8f2 raw_match=true processed_match=true
DRR26 CONTACT far_hind=(65.931,210.377) -> (131.766,209.544) capsule=[from=(178.633333, 189.033333) to=(65.930769, 210.376923) half_width=32.084547] -> [from=(178.633333, 189.033333) to=(126.760870, 223.369565) half_width=16.766080] floor_anchor_shift=0 PASS
DRR26 REVIEW sheet=spec/art_identity/adoptions/vaeloryx/rear/review.png rear_height=356.019231 catalog_gate_height=392.700000 native_rest_bound=false
DRR26 PINS updated=Vaeloryx_rear
DRR26 REST DRY RUN PASS views=1
DRR26 PARTS removed=4 unchanged=25/25 PASS
DRR26 PROTECTED files=219 front_and_other_records=unchanged PASS
DRR26 SIZE facing=front reflection=l drawn_h old=163.084 new=163.084 soles_shift=0.000000 PASS
DRR26 SIZE facing=front reflection=r drawn_h old=163.084 new=163.084 soles_shift=0.000000 PASS
DRR26 SIZE facing=rear reflection=l drawn_h old=179.283 new=179.283 soles_shift=0.000000 PASS
DRR26 SIZE facing=rear reflection=r drawn_h old=179.283 new=179.283 soles_shift=0.000000 PASS
DRR26 WALK reflection=l tiles=1 max_planted_drift=0.000244 PASS
DRR26 WALK reflection=l tiles=2 max_planted_drift=0.000244 PASS
DRR26 WALK reflection=r tiles=1 max_planted_drift=0.000153 PASS
DRR26 WALK reflection=r tiles=2 max_planted_drift=0.000153 PASS
DRR26 REST PIXELS changed_px_outside_far_leg=0 holes=0 PASS
DRR26 CLIP clip=idle reflection=l frames=121 changed_px_outside_far_leg=107 holes=0 FAIL
DRR26 CLIP DETAIL clip=idle reflection=l revealed_retained_px=107 changed_px_without_removed_paint=0 hole_frames=-
DRR26 CLIP clip=idle reflection=r frames=121 changed_px_outside_far_leg=107 holes=0 FAIL
DRR26 CLIP DETAIL clip=idle reflection=r revealed_retained_px=107 changed_px_without_removed_paint=0 hole_frames=-
DRR26 CLIP clip=turn reflection=l frames=1 changed_px_outside_far_leg=2 holes=0 FAIL
DRR26 CLIP DETAIL clip=turn reflection=l revealed_retained_px=2 changed_px_without_removed_paint=0 hole_frames=-
DRR26 CLIP clip=turn reflection=r frames=1 changed_px_outside_far_leg=0 holes=0 PASS
DRR26 CLIP clip=walk_1 reflection=l frames=30 changed_px_outside_far_leg=162 holes=0 FAIL
DRR26 CLIP DETAIL clip=walk_1 reflection=l revealed_retained_px=162 changed_px_without_removed_paint=0 hole_frames=-
DRR26 CLIP clip=walk_1 reflection=r frames=29 changed_px_outside_far_leg=159 holes=0 FAIL
DRR26 CLIP DETAIL clip=walk_1 reflection=r revealed_retained_px=159 changed_px_without_removed_paint=0 hole_frames=-
DRR26 CLIP clip=walk_2 reflection=l frames=59 changed_px_outside_far_leg=321 holes=0 FAIL
DRR26 CLIP DETAIL clip=walk_2 reflection=l revealed_retained_px=321 changed_px_without_removed_paint=0 hole_frames=-
DRR26 CLIP clip=walk_2 reflection=r frames=59 changed_px_outside_far_leg=321 holes=0 FAIL
DRR26 CLIP DETAIL clip=walk_2 reflection=r revealed_retained_px=321 changed_px_without_removed_paint=0 hole_frames=-
DRR26 CLIP clip=dive reflection=l frames=50 changed_px_outside_far_leg=131 holes=0 FAIL
DRR26 CLIP DETAIL clip=dive reflection=l revealed_retained_px=131 changed_px_without_removed_paint=0 hole_frames=-
DRR26 CLIP clip=dive reflection=r frames=50 changed_px_outside_far_leg=131 holes=0 FAIL
DRR26 CLIP DETAIL clip=dive reflection=r revealed_retained_px=131 changed_px_without_removed_paint=0 hole_frames=-
DRR26 CLIP clip=gale reflection=l frames=62 changed_px_outside_far_leg=43 holes=0 FAIL
DRR26 CLIP DETAIL clip=gale reflection=l revealed_retained_px=43 changed_px_without_removed_paint=0 hole_frames=-
DRR26 CLIP clip=gale reflection=r frames=62 changed_px_outside_far_leg=43 holes=0 FAIL
DRR26 CLIP DETAIL clip=gale reflection=r revealed_retained_px=43 changed_px_without_removed_paint=0 hole_frames=-
DRR26 CLIP clip=pull reflection=l frames=62 changed_px_outside_far_leg=125 holes=10 FAIL
DRR26 CLIP DETAIL clip=pull reflection=l revealed_retained_px=125 changed_px_without_removed_paint=0 hole_frames=29,43,44,45,46,47
DRR26 CLIP clip=pull reflection=r frames=62 changed_px_outside_far_leg=125 holes=10 FAIL
DRR26 CLIP DETAIL clip=pull reflection=r revealed_retained_px=125 changed_px_without_removed_paint=0 hole_frames=29,43,44,45,46,47
DRR26 CLIP clip=guard reflection=l frames=31 changed_px_outside_far_leg=23 holes=0 FAIL
DRR26 CLIP DETAIL clip=guard reflection=l revealed_retained_px=23 changed_px_without_removed_paint=0 hole_frames=-
DRR26 CLIP clip=guard reflection=r frames=31 changed_px_outside_far_leg=23 holes=0 FAIL
DRR26 CLIP DETAIL clip=guard reflection=r revealed_retained_px=23 changed_px_without_removed_paint=0 hole_frames=-
DRR26 CLIP clip=roar reflection=l frames=116 changed_px_outside_far_leg=200 holes=0 FAIL
DRR26 CLIP DETAIL clip=roar reflection=l revealed_retained_px=200 changed_px_without_removed_paint=0 hole_frames=-
DRR26 CLIP clip=roar reflection=r frames=116 changed_px_outside_far_leg=200 holes=0 FAIL
DRR26 CLIP DETAIL clip=roar reflection=r revealed_retained_px=200 changed_px_without_removed_paint=0 hole_frames=-
DRR26 CLIP clip=hit reflection=l frames=24 changed_px_outside_far_leg=18 holes=0 FAIL
DRR26 CLIP DETAIL clip=hit reflection=l revealed_retained_px=18 changed_px_without_removed_paint=0 hole_frames=-
DRR26 CLIP clip=hit reflection=r frames=24 changed_px_outside_far_leg=18 holes=0 FAIL
DRR26 CLIP DETAIL clip=hit reflection=r revealed_retained_px=18 changed_px_without_removed_paint=0 hole_frames=-
DRR26 CLIP clip=death reflection=l frames=41 changed_px_outside_far_leg=0 holes=0 PASS
DRR26 CLIP clip=death reflection=r frames=41 changed_px_outside_far_leg=0 holes=0 PASS
DRR26 CPU SHEETS tools/drr26/sheet_rest.png tools/drr26/sheet_clips.png
DRR26 POSES authored_clips=9 unchanged=all PASS
DRR26 SHADOW SCOPE PASS unchanged_entries=69
DRR26 SHADOW STAGED REST PASS entries=1
DRR26 STRIKE tested both reflections and front trail parity
DRR26 FOCUSED GODOT PASS checks=224 failures=0
DRR26 LIVE receipt=/tmp/drr26-proof/live.json
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=front_r images=10 PASS
DRR22 FOOT WALK WITNESS view=rear_l frames=8
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=rear_l images=10 PASS
DRR22 FOOT WALK WITNESS view=rear_r frames=8
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=rear_r images=10 PASS
DRR22 CAPTURE DRY RUN dragon=vaeloryx view=front_l images=10 PASS
DRR26 SIDECARS intended_inventory=PASS
```

| Check | Observed result |
| --- | --- |
| Focused Vaeloryx headless suite | `DRR26 FOCUSED GODOT PASS checks=224 failures=0` |
| Density `--check --only vaeloryx` | Exit 1. `rest rebake needed: assets/units/vaeloryx_cutout/rear/rest.png: rest pixels changed since recorded rebake` |
| Approved-content manifest and pack | First run `Ran 1 test in 49.991s`, `FAILED (failures=1)` with the helper's 30-second timeout. Retry `Ran 1 test in 13.124s`, `OK`. |
| Art identity | `Ran 113 tests in 197.462s`, `OK`. Strict replay reported `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)`. |
| Python default, first run | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 127.519s`, `FAILED (failures=4)`. Manifest timeout, two runner startup tests, and tracked sidecar. |
| Python default, single-shard retry | `ISOLATION AUDIT: 59 modules`, `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 76.580s`, `FAILED (failures=1)`. Only `Missing tracked Godot sidecars (1):` for `tools/drr26/director/rear_leg_erase_processed_expected.png.import`. The intended inventory includes the new ignore marker. Both runs were unable to update the optional shared-Git timing cache. |
| Rules text lint within default | `PASS: Rules text lint (16 existing hits)` |
| Verified depth-4 headless fixture | `Inspection fixture saved.` Manifest `/tmp/drr26-proof/fixture.json` has `"verified": true`. |
| Headless native probe rehearsal | All four task-facing runs reported ten 1920×1080 image slots. The rear rebake dry run loaded one rear rig. Native captures are pending. |
| Diff hygiene | `git diff --check` exited 0. |

The CPU probes use the repository task runner. The standalone proof can be
recreated from the current worktree with a fresh output directory.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-26
proof_dir=$(mktemp -d /tmp/drr26-proof.XXXXXX)
git show fcc7d025d:assets/units/vaeloryx_cutout/rear.json > "$proof_dir/old-layout.json"
export LABYRINTH_CEL_LOOK=off PYTHONDONTWRITEBYTECODE=1
python3 tools/inspection_fixture.py --task-id drr-26 --run-id "drr26-proof-$$" --manifest "$proof_dir/fixture.json" --scenario dragon --dragon-id vaeloryx --dragon-case encounter --dragon-depth 4 > "$proof_dir/fixture.log" 2>&1
fixture=$(python3 tools/drr01/finalize_fight.py --fixture-log "$proof_dir/fixture.log")
python3 tools/godot_task_runner.py --task-id drr-26 --stream -- godot --headless --path . --script tools/drr26/poses.gd -- "$proof_dir/old-layout.json" "$proof_dir/poses.json"
python3 tools/godot_task_runner.py --task-id drr-26 --stream -- godot --headless --fixed-fps 60 --path . --script tools/drr26/live.gd -- --fixture "$fixture" --take-result "$proof_dir/live.json"
python3 tools/drr26/proof.py "$proof_dir/poses.json" "$proof_dir/live.json"
```

Headless receipts and logs are in `/tmp/drr26-proof/`. The CPU sheets and
part digests are saved deliverables in this directory. The clip proof
exits 1 after writing those sheets when the strict criterion fails.

## Round 1

> Superseded by the owner’s vaeloryx-rear-leg verdict. The text below records the previous work.

The 18 director edits are installed in the named texture owners. The rest,
including the two cleared stray pixels, is pixel-identical to
`rear_rest_seam_target.png`. The silhouette check reports zero unoutlined
pixels at rest and across all 1,193 sampled clip frames. Additional
motion-only outline edits were unnecessary. The three edited PNGs retain
their dimensions. All 22 other retained parts match their drr-22 digests.
[Part counts and digests](part_digests.md#round-1)

The enclosed Pull holes remain at frames 29 and 43–47 in each reflection.
All ten occurrences in each reflection map to the same three torso pixels
in rest coordinates, (82,169), (82,170) and (83,169). The allowed layers
have zero hidden-at-rest fill candidates there. Tail, tail socket and
tail-tip coverage misses all of those texels in the affected frames. The near
hind crop starts at x=108, outside the edit box. Extending the torso using
adjacent paint closed the holes in an in-memory control and changed three
approved rest pixels. That fill was rejected. The installed files keep
the director's exact rest target.

The pixel comparison isolates the accepted round-0 removal, including
revealed retained paint reported in the detail lines. It verifies that
every subsequent image difference comes from an edited texel or one of
the two clears. Contact and capsule values were checked against the
round-0 layout and production table. Size and planted drift were
measured again on the live board. No GDScript was changed.

[Rest crop sheet](sheet_rest.png) · [Clip crop sheet](sheet_clips.png)

### Files changed

- `assets/units/vaeloryx_cutout/rear/{torso,tail,socket_tail}.png` carry
  the 18 edits. `rear/rest.png` is the recomposed target and
  `rear.json` binds its hash. The same four PNGs under
  `spec/assets/board_pixel_density/sources/assets/units/vaeloryx_cutout/rear/`
  provide registered density sources.
- `spec/assets/board_pixel_density/{registry,outputs}.json` bind the
  edited rear paint and partition with the existing processing settings.
  The registered rest's measured orphan share reflects the new pixels.
  `assets/generated/unit_shadow_cache.res` refreshes only the rear entry.
  `tests/approved_asset_pins.json` binds the updated approved-content
  layout and rasters.
- `spec/art_identity/adoptions/vaeloryx/rear/{candidate_entries.json,review.json,review.png,source_partition_mask.png}`
  and `spec/art_identity/registry.json` update the rear review and
  inventory. The director images, gate recipe and front record were preserved.
- Under `tools/drr26/`, `seam.py`, `seam_stage.py`, `seam_frames.py`
  and `seam_proof.py` apply and verify the exact edits. `raster.py`
  exposes the texture coordinates selected by the CPU raster.
  `proof.py` shares hole coordinates and supports verification from a
  read-only reference checkout. `adoption.py` checks the native rest
  against the director's target. `adopt_native.sh` preserves the prior
  shadow cache for the scoped comparison.
- `tools/drr26/{part_digests.md,sheet_rest.png,sheet_clips.png,result.md}`
  contain the round-1 evidence and handoff.

### Chosen defaults

The seam proof uses a 7×7 square dilation and four-connected silhouette
and hole tests. The clip contact sheet uses 8× nearest-neighbor crops
with 4 screen pixels of padding. Where multiple new frames tie for worst
seam count, the sheet uses the frame with the highest round-0 count and
then the earliest sample. The two requested Pull frames are included in
each reflection. No new design placeholders were introduced.

### Proof lines

```text
DRR26 SEAM round0=fd77e9460 clip=rest reflection=l edge_px=53 unoutlined=16 FAIL
DRR26 CONTACT far_hind=(65.931,210.377) -> (131.766,209.544) capsule=[from=(178.633333, 189.033333) to=(65.930769, 210.376923) half_width=32.084547] -> [from=(178.633333, 189.033333) to=(126.760870, 223.369565) half_width=16.766080] floor_anchor_shift=0 PASS
DRR26 REST TARGET match=true changed_vs_round0=18
DRR26 REST PIXELS changed_px_unexplained=0 holes=0 PASS
DRR26 SEAM clip=rest reflection=l frames=1 edge_px=53 max_unoutlined=0 PASS
DRR26 SEAM clip=rest reflection=r frames=1 edge_px=53 max_unoutlined=0 PASS
DRR26 PARTS removed=4 edited=socket_tail,tail,torso unchanged=22/25
DRR26 SIZE facing=front reflection=l drawn_h old=163.084 new=163.084 soles_shift=0.000000 PASS
DRR26 SIZE facing=front reflection=r drawn_h old=163.084 new=163.084 soles_shift=0.000000 PASS
DRR26 SIZE facing=rear reflection=l drawn_h old=179.283 new=179.283 soles_shift=0.000000 PASS
DRR26 SIZE facing=rear reflection=r drawn_h old=179.283 new=179.283 soles_shift=0.000000 PASS
DRR26 WALK reflection=l tiles=1 max_planted_drift=0.000244 PASS
DRR26 WALK reflection=l tiles=2 max_planted_drift=0.000244 PASS
DRR26 WALK reflection=r tiles=1 max_planted_drift=0.000153 PASS
DRR26 WALK reflection=r tiles=2 max_planted_drift=0.000153 PASS
DRR26 CLIP clip=idle reflection=l frames=121 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=idle reflection=l revealed_retained_px=107 hole_frames=-
DRR26 SEAM clip=idle reflection=l frames=121 edge_px=7615 max_unoutlined=0 PASS
DRR26 CLIP clip=idle reflection=r frames=121 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=idle reflection=r revealed_retained_px=107 hole_frames=-
DRR26 SEAM clip=idle reflection=r frames=121 edge_px=7615 max_unoutlined=0 PASS
DRR26 CLIP clip=turn reflection=l frames=1 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=turn reflection=l revealed_retained_px=2 hole_frames=-
DRR26 SEAM clip=turn reflection=l frames=1 edge_px=62 max_unoutlined=0 PASS
DRR26 CLIP clip=turn reflection=r frames=1 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=turn reflection=r revealed_retained_px=0 hole_frames=-
DRR26 SEAM clip=turn reflection=r frames=1 edge_px=62 max_unoutlined=0 PASS
DRR26 CLIP clip=walk_1 reflection=l frames=30 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=walk_1 reflection=l revealed_retained_px=162 hole_frames=-
DRR26 SEAM clip=walk_1 reflection=l frames=30 edge_px=1856 max_unoutlined=0 PASS
DRR26 CLIP clip=walk_1 reflection=r frames=29 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=walk_1 reflection=r revealed_retained_px=159 hole_frames=-
DRR26 SEAM clip=walk_1 reflection=r frames=29 edge_px=1797 max_unoutlined=0 PASS
DRR26 CLIP clip=walk_2 reflection=l frames=59 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=walk_2 reflection=l revealed_retained_px=321 hole_frames=-
DRR26 SEAM clip=walk_2 reflection=l frames=59 edge_px=3653 max_unoutlined=0 PASS
DRR26 CLIP clip=walk_2 reflection=r frames=59 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=walk_2 reflection=r revealed_retained_px=321 hole_frames=-
DRR26 SEAM clip=walk_2 reflection=r frames=59 edge_px=3653 max_unoutlined=0 PASS
DRR26 CLIP clip=dive reflection=l frames=50 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=dive reflection=l revealed_retained_px=131 hole_frames=-
DRR26 SEAM clip=dive reflection=l frames=50 edge_px=3044 max_unoutlined=0 PASS
DRR26 CLIP clip=dive reflection=r frames=50 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=dive reflection=r revealed_retained_px=131 hole_frames=-
DRR26 SEAM clip=dive reflection=r frames=50 edge_px=3044 max_unoutlined=0 PASS
DRR26 CLIP clip=gale reflection=l frames=62 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=gale reflection=l revealed_retained_px=43 hole_frames=-
DRR26 SEAM clip=gale reflection=l frames=62 edge_px=3945 max_unoutlined=0 PASS
DRR26 CLIP clip=gale reflection=r frames=62 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=gale reflection=r revealed_retained_px=43 hole_frames=-
DRR26 SEAM clip=gale reflection=r frames=62 edge_px=3945 max_unoutlined=0 PASS
DRR26 CLIP clip=pull reflection=l frames=62 changed_px_unexplained=0 holes=10 FAIL
DRR26 CLIP DETAIL clip=pull reflection=l revealed_retained_px=125 hole_frames=29,43,44,45,46,47
DRR26 HOLE SOURCE clip=pull reflection=l texels=[('torso', 82, 169), ('torso', 82, 170), ('torso', 83, 169)] hidden_fill_candidates=0
DRR26 SEAM clip=pull reflection=l frames=62 edge_px=3748 max_unoutlined=0 PASS
DRR26 CLIP clip=pull reflection=r frames=62 changed_px_unexplained=0 holes=10 FAIL
DRR26 CLIP DETAIL clip=pull reflection=r revealed_retained_px=125 hole_frames=29,43,44,45,46,47
DRR26 HOLE SOURCE clip=pull reflection=r texels=[('torso', 82, 169), ('torso', 82, 170), ('torso', 83, 169)] hidden_fill_candidates=0
DRR26 SEAM clip=pull reflection=r frames=62 edge_px=3748 max_unoutlined=0 PASS
DRR26 CLIP clip=guard reflection=l frames=31 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=guard reflection=l revealed_retained_px=23 hole_frames=-
DRR26 SEAM clip=guard reflection=l frames=31 edge_px=1846 max_unoutlined=0 PASS
DRR26 CLIP clip=guard reflection=r frames=31 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=guard reflection=r revealed_retained_px=23 hole_frames=-
DRR26 SEAM clip=guard reflection=r frames=31 edge_px=1846 max_unoutlined=0 PASS
DRR26 CLIP clip=roar reflection=l frames=116 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=roar reflection=l revealed_retained_px=200 hole_frames=-
DRR26 SEAM clip=roar reflection=l frames=116 edge_px=7831 max_unoutlined=0 PASS
DRR26 CLIP clip=roar reflection=r frames=116 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=roar reflection=r revealed_retained_px=200 hole_frames=-
DRR26 SEAM clip=roar reflection=r frames=116 edge_px=7831 max_unoutlined=0 PASS
DRR26 CLIP clip=hit reflection=l frames=24 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=hit reflection=l revealed_retained_px=18 hole_frames=-
DRR26 SEAM clip=hit reflection=l frames=24 edge_px=1587 max_unoutlined=0 PASS
DRR26 CLIP clip=hit reflection=r frames=24 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=hit reflection=r revealed_retained_px=18 hole_frames=-
DRR26 SEAM clip=hit reflection=r frames=24 edge_px=1587 max_unoutlined=0 PASS
DRR26 CLIP clip=death reflection=l frames=41 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=death reflection=l revealed_retained_px=0 hole_frames=-
DRR26 SEAM clip=death reflection=l frames=41 edge_px=2542 max_unoutlined=0 PASS
DRR26 CLIP clip=death reflection=r frames=41 changed_px_unexplained=0 holes=0 PASS
DRR26 CLIP DETAIL clip=death reflection=r revealed_retained_px=0 hole_frames=-
DRR26 SEAM clip=death reflection=r frames=41 edge_px=2542 max_unoutlined=0 PASS
DRR26 SEAM total frames=1193 edge_px=75399 max_unoutlined=0 PASS
DRR26 CPU SHEETS tools/drr26/sheet_rest.png tools/drr26/sheet_clips.png
DRR26 HOLE CONTROL reflection=l frames=6 holes=0 target_changed_px=3 rejected=true
DRR26 HOLE CONTROL reflection=r frames=6 holes=0 target_changed_px=3 rejected=true
DRR26 REST DRY RUN PASS views=1
DRR26 LIVE receipt=/tmp/drr26-r1/live.json
DRR26 POSES authored_clips=9 unchanged=all PASS
DRR26 STRIKE tested both reflections and front trail parity
DRR26 FOCUSED GODOT PASS checks=224 failures=0
DRR26 REVIEW sheet=spec/art_identity/adoptions/vaeloryx/rear/review.png rear_height=356.019231 catalog_gate_height=392.700000 native_rest_bound=false
DRR26 PINS updated=Vaeloryx_rear
DRR26 SHADOW SCOPE PASS unchanged_entries=69
DRR26 SHADOW STAGED REST PASS entries=1
PASS assets/art/enemies/vaeloryx.png (kit; derived copy)
PASS assets/units/vaeloryx_cutout/front/rest.png (kit; kit_version adopted_source; certified front and portrait)
PASS assets/units/vaeloryx_cutout/rear/rest.png (legacy)
ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)
rest rebake needed: assets/units/vaeloryx_cutout/rear/rest.png: rest pixels changed since recorded rebake
DRR26 PYTHON PARSE PASS scripts=7
```

Art identity test suite

```text
Ran 113 tests in 158.979s

OK
```

Approved-content manifest and pack smoke

```text
Ran 1 test in 22.806s

OK
```

### Native re-recording

Re-run the scoped native rebake to verify the 255×255 rest against the
exact target and record the new rear part digest, native rest pixel hash,
rear shadow source hash and cache entry, adoption assembly and approved
asset pins. The density check currently reports a stale native rear
receipt. The headless run verified loader setup only.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-26 && sh tools/drr26/adopt_native.sh "$PWD/output/drr26/native-rebake-r1"
```

The native manifest path is `output/drr26/native-rebake-r1/rests.json`.
Round-1 headless logs and pose receipts are in `/tmp/drr26-r1/`.
The strict clip proof exits 1 for the two Pull witnesses. No Git
commands were run and no windowed probes were attempted.

## Round 2

> The open motion gates below are superseded by the Round 3 corrected-rest investigation. Round 2 remains the installed rig.

The owner's vaeloryx-rear-leg verdict supersedes the far-hind treatment.
Round 2 hides the far fore leg in the rear view and uses the restored
drr-22 hind leg. The implementation started from the director's
`eedb0c245` worktree. No Git commands or native windowed runs were used.

### Implementation and acceptance

1. **Painting and ownership.** Step 3 replays the director's masked far fore
   erase in the preserved processing frame. The raw digest, decoded
   processed RGBA and gate digest all match. The new provenance and rear
   adoption records bind that replay. The target maps all 66 prescribed
   pixels to their stated owners.
2. **Parts and clips.** The four far fore parts and their skin, import,
   partition, density and pin entries are removed. The four restored far hind
   PNGs match `fcc7d025d`. The 23-joint graph, walking pose traces, clips and
   authored clocks match the existing rig. All sampled differences are
   explained under the spill and edited-texel comparison.
   [Per-part counts and digests](part_digests.md#round-2)
3. **Exact rest and hidden repairs.** The rest has all 65 outlines and the
   isolated torso clear. Twelve eligible `socket_fore_near` outline pixels
   appear at silhouette edges in motion and remain covered at rest. This is
   the fallback layer needed to bring affected Pull frames within the seam
   limit. Three adjacent torso fills are covered at rest. They remove 32
   sampled hole pixels without newly enclosing any other old paint in the
   matched proof. Neither fallback claw socket nor any other texture was
   edited. No PNG grew.
4. **Remaining clip failures.** The rest has no holes and zero unoutlined
   pixels. The clip seam peak is 11 against the allowance of 2. The holes
   total is 17,000 pixel occurrences across frames, including repeated
   positions in both reflections. Frame 20 of left idle has a detected hole
   pixel at (218,169) with no permitted hidden fill in the existing layer
   footprints. Frame 8 of left two-tile walk has three unoutlined near-fore
   pixels whose visible paint and immediate neighbors offer no authorized
   darkening or hidden fill. The exact rest, current crop placement and
   protected motion were preserved. The clip gates remain open.
5. **Registration and records.** The hidden fore sole uses the file's
   original floats and the hind pair's far-minus-near separation. The
   capsule uses the established recipe. The floor anchor and other sole
   values are unchanged. Four facing/reflection measurements matched for
   size and sole registration. Planted drift on the near fore, near hind
   and far hind feet peaked at 0.000246 screen px. The scoped check found
   the front and other units' records unchanged. Staged rear records and
   shared rear shadow were refreshed.
6. **Typed arrays.** The new painted-feet list is explicitly typed. The
   focused scripts loaded on macOS Godot 4.6.1. Windows execution remains
   pending.

[Rest sheet](sheet_rest.png) · [Clip sheet](sheet_clips.png)

### Files changed

- `assets/units/vaeloryx_cutout/rear.json` and `rear/rest.png` record the
  fore removal, hidden contact and exact staged rest.
  `rear/{claw_fore_near,fore_near,socket_fore_near,torso,wing_near}.png`
  hold the authorized rest and motion edits. The four removed fore PNGs
  and their import sidecars were deleted.
- `scripts/actor_presentation.gd` updates the Vaeloryx rear capsule.
  `assets/generated/unit_shadow_cache.res` updates the rear rest entry
  used by both reflections.
- Under `spec/art_identity/adoptions/vaeloryx/rear/`, `kit.json`, `source.md`,
  `processed.png` and `processed.json` record the erase.
  `candidate_entries.json`, `review.json` and `review.png` refresh the rear
  review, and `source_partition_mask.png` registers the retained paint.
  `spec/art_identity/registry.json` updates the rear inventory entry.
- `spec/assets/board_pixel_density/{registry,outputs}.json` replace the stale
  rear bindings. Under
  `spec/assets/board_pixel_density/sources/assets/units/vaeloryx_cutout/rear/`,
  the edited PNGs and rest mirror production, and the removed PNGs and their
  sidecars are deleted.
- `tests/approved_asset_pins.json` refreshes rear approved-content pins.
  `spec/vaeloryx_cutout_runtime.md` replaces the superseded note.
- Under `tools/drr26/`, `source.py`, `rear.py`, `seam.py`,
  `seam_stage.py` and `motion_edits.json` replay and apply the fore treatment.
  `proof.py`, `seam_frames.py`, `seam_proof.py`, `live.gd` and
  `focused.gd` verify the new scope. `adopt_native.sh`, `adoption.py`,
  `rebake.gd`, `shadow.gd`, `native.sh`, `native.gd` and
  `witnesses.py` use the fore proof and rest bindings.
  `sheet_rest.png`, `sheet_clips.png`, `part_digests.md` and this report
  carry the round-2 evidence.

### Chosen defaults

Proof uses drr-22's depth-4 projection, a three-pixel square dilation,
four-connected edge and hole tests, and nearest-neighbor 8× crops with
4 screen pixels of padding. For each requested clip, the witness uses
the largest displacement of the old far fore paw relative to the hip.
Hidden adjacent donors are taken in the established four-neighbor order.
The trial fill controls rejected any addition that newly enclosed old
paint in another sampled frame. No new design placeholders were added.
The rear adoption's existing owner and judge placeholders remain.

### Proof lines

```text
DRR26R2 ERASE raw=6a65df1ce17cd7df861b28782f62b09d6f011c01ab4f5edb5212b2a6df3ad166 raw_match=true processed_match=true
DRR26R2 SEAM unedited clip=rest reflection=l edge_px=91 unoutlined=31 FAIL
DRR26R2 CONTACT far_fore=(178.633,189.033) -> (112.798,189.866) capsule=[from=(178.633333, 189.033333) to=(65.930769, 210.376923) half_width=32.084547] -> [from=(173.628205, 202.858974) to=(65.930769, 210.376923) half_width=25.197111] floor_anchor_shift=0 PASS
DRR26R2 REST TARGET match=true changed_vs_unedited=66
DRR26R2 REST PIXELS changed_px_unexplained=0 holes=0 PASS
DRR26R2 SEAM clip=rest reflection=l frames=1 edge_px=90 max_unoutlined=0 PASS
DRR26R2 SEAM clip=rest reflection=r frames=1 edge_px=90 max_unoutlined=0 PASS
DRR26R2 PARTS removed=4 edited=claw_fore_near,fore_near,socket_fore_near,torso,wing_near unchanged=20/25
DRR26R2 HIND hind_far,claw_hind_far,socket_hind_far,socket_claw_hind_far digests == fcc7d025d
DRR26R2 SIZE facing=front reflection=l drawn_h old=163.084 new=163.084 soles_shift=0.000000 PASS
DRR26R2 SIZE facing=front reflection=r drawn_h old=163.084 new=163.084 soles_shift=0.000000 PASS
DRR26R2 SIZE facing=rear reflection=l drawn_h old=179.283 new=179.283 soles_shift=0.000000 PASS
DRR26R2 SIZE facing=rear reflection=r drawn_h old=179.283 new=179.283 soles_shift=0.000000 PASS
DRR26R2 WALK reflection=l tiles=1 max_planted_drift=0.000244 PASS
DRR26R2 WALK reflection=l tiles=2 max_planted_drift=0.000246 PASS
DRR26R2 WALK reflection=r tiles=1 max_planted_drift=0.000153 PASS
DRR26R2 WALK reflection=r tiles=2 max_planted_drift=0.000153 PASS
DRR26R2 CLIP clip=idle reflection=l frames=121 changed_px_unexplained=0 holes=873 FAIL
DRR26R2 CLIP DETAIL clip=idle reflection=l revealed_retained_px=0 hole_frames=4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61,62,63,64,65,66,67,68,69,70,71,72,73,74,75,76,77,78,79,80,81,82,83,84,85,86,87,88,89,90,91,92,93,94,95,96,97,98,99,100,101,102,103,104,105,106,107,108,109,110,111,112,113,114,115
DRR26R2 SEAM clip=idle reflection=l frames=121 edge_px=12992 max_unoutlined=2 failing_frames=0 PASS
DRR26R2 CLIP clip=idle reflection=r frames=121 changed_px_unexplained=0 holes=873 FAIL
DRR26R2 CLIP DETAIL clip=idle reflection=r revealed_retained_px=0 hole_frames=4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61,62,63,64,65,66,67,68,69,70,71,72,73,74,75,76,77,78,79,80,81,82,83,84,85,86,87,88,89,90,91,92,93,94,95,96,97,98,99,100,101,102,103,104,105,106,107,108,109,110,111,112,113,114,115
DRR26R2 SEAM clip=idle reflection=r frames=121 edge_px=12992 max_unoutlined=2 failing_frames=0 PASS
DRR26R2 CLIP clip=turn reflection=l frames=1 changed_px_unexplained=0 holes=2 FAIL
DRR26R2 CLIP DETAIL clip=turn reflection=l revealed_retained_px=0 hole_frames=1
DRR26R2 SEAM clip=turn reflection=l frames=1 edge_px=104 max_unoutlined=0 failing_frames=0 PASS
DRR26R2 CLIP clip=turn reflection=r frames=1 changed_px_unexplained=0 holes=0 PASS
DRR26R2 CLIP DETAIL clip=turn reflection=r revealed_retained_px=0 hole_frames=-
DRR26R2 SEAM clip=turn reflection=r frames=1 edge_px=103 max_unoutlined=0 failing_frames=0 PASS
DRR26R2 CLIP clip=walk_1 reflection=l frames=30 changed_px_unexplained=0 holes=502 FAIL
DRR26R2 CLIP DETAIL clip=walk_1 reflection=l revealed_retained_px=40 hole_frames=1,2,3,4,5,6,7,8,9,10,11,12,13,14,16,17,18,19,20,21,22,23,24,25,26,27,28,29
DRR26R2 SEAM clip=walk_1 reflection=l frames=30 edge_px=3882 max_unoutlined=11 failing_frames=24 FAIL
DRR26R2 CLIP clip=walk_1 reflection=r frames=29 changed_px_unexplained=0 holes=476 FAIL
DRR26R2 CLIP DETAIL clip=walk_1 reflection=r revealed_retained_px=40 hole_frames=1,2,3,4,5,6,7,8,9,10,11,12,13,15,16,17,18,19,20,21,22,23,24,25,26,27,28
DRR26R2 SEAM clip=walk_1 reflection=r frames=29 edge_px=3774 max_unoutlined=11 failing_frames=23 FAIL
DRR26R2 CLIP clip=walk_2 reflection=l frames=59 changed_px_unexplained=0 holes=978 FAIL
DRR26R2 CLIP DETAIL clip=walk_2 reflection=l revealed_retained_px=80 hole_frames=1,2,3,4,5,6,7,8,9,10,11,12,13,15,16,17,18,19,20,21,22,23,24,25,26,27,28,30,31,32,33,34,35,36,37,38,39,40,41,42,43,45,46,47,48,49,50,51,52,53,54,55,56,57,58
DRR26R2 SEAM clip=walk_2 reflection=l frames=59 edge_px=7656 max_unoutlined=11 failing_frames=47 FAIL
DRR26R2 CLIP clip=walk_2 reflection=r frames=59 changed_px_unexplained=0 holes=978 FAIL
DRR26R2 CLIP DETAIL clip=walk_2 reflection=r revealed_retained_px=80 hole_frames=1,2,3,4,5,6,7,8,9,10,11,12,13,15,16,17,18,19,20,21,22,23,24,25,26,27,28,30,31,32,33,34,35,36,37,38,39,40,41,42,43,45,46,47,48,49,50,51,52,53,54,55,56,57,58
DRR26R2 SEAM clip=walk_2 reflection=r frames=59 edge_px=7656 max_unoutlined=11 failing_frames=47 FAIL
DRR26R2 CLIP clip=dive reflection=l frames=50 changed_px_unexplained=0 holes=635 FAIL
DRR26R2 CLIP DETAIL clip=dive reflection=l revealed_retained_px=5 hole_frames=2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36
DRR26R2 SEAM clip=dive reflection=l frames=50 edge_px=6173 max_unoutlined=9 failing_frames=25 FAIL
DRR26R2 CLIP clip=dive reflection=r frames=50 changed_px_unexplained=0 holes=635 FAIL
DRR26R2 CLIP DETAIL clip=dive reflection=r revealed_retained_px=5 hole_frames=2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36
DRR26R2 SEAM clip=dive reflection=r frames=50 edge_px=6173 max_unoutlined=9 failing_frames=25 FAIL
DRR26R2 CLIP clip=gale reflection=l frames=62 changed_px_unexplained=0 holes=1231 FAIL
DRR26R2 CLIP DETAIL clip=gale reflection=l revealed_retained_px=0 hole_frames=3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60
DRR26R2 SEAM clip=gale reflection=l frames=62 edge_px=7026 max_unoutlined=4 failing_frames=4 FAIL
DRR26R2 CLIP clip=gale reflection=r frames=62 changed_px_unexplained=0 holes=1231 FAIL
DRR26R2 CLIP DETAIL clip=gale reflection=r revealed_retained_px=0 hole_frames=3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60
DRR26R2 SEAM clip=gale reflection=r frames=62 edge_px=7026 max_unoutlined=4 failing_frames=4 FAIL
DRR26R2 CLIP clip=pull reflection=l frames=62 changed_px_unexplained=0 holes=1014 FAIL
DRR26R2 CLIP DETAIL clip=pull reflection=l revealed_retained_px=0 hole_frames=3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60
DRR26R2 SEAM clip=pull reflection=l frames=62 edge_px=6891 max_unoutlined=5 failing_frames=26 FAIL
DRR26R2 CLIP clip=pull reflection=r frames=62 changed_px_unexplained=0 holes=1014 FAIL
DRR26R2 CLIP DETAIL clip=pull reflection=r revealed_retained_px=0 hole_frames=3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60
DRR26R2 SEAM clip=pull reflection=r frames=62 edge_px=6891 max_unoutlined=5 failing_frames=26 FAIL
DRR26R2 CLIP clip=guard reflection=l frames=31 changed_px_unexplained=0 holes=680 FAIL
DRR26R2 CLIP DETAIL clip=guard reflection=l revealed_retained_px=0 hole_frames=2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31
DRR26R2 SEAM clip=guard reflection=l frames=31 edge_px=3463 max_unoutlined=0 failing_frames=0 PASS
DRR26R2 CLIP clip=guard reflection=r frames=31 changed_px_unexplained=0 holes=680 FAIL
DRR26R2 CLIP DETAIL clip=guard reflection=r revealed_retained_px=0 hole_frames=2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31
DRR26R2 SEAM clip=guard reflection=r frames=31 edge_px=3463 max_unoutlined=0 failing_frames=0 PASS
DRR26R2 CLIP clip=roar reflection=l frames=116 changed_px_unexplained=0 holes=2172 FAIL
DRR26R2 CLIP DETAIL clip=roar reflection=l revealed_retained_px=0 hole_frames=5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61,62,63,64,65,66,67,68,69,70,71,72,73,74,75,76,77,78,79,80,81,82,83,84,85,86,87,88,89,90,91,92,93,94,95,96,97,98,99,100,101,102,103,104,105,106,107,108,109,110,111,112,113
DRR26R2 SEAM clip=roar reflection=l frames=116 edge_px=13598 max_unoutlined=3 failing_frames=66 FAIL
DRR26R2 CLIP clip=roar reflection=r frames=116 changed_px_unexplained=0 holes=2172 FAIL
DRR26R2 CLIP DETAIL clip=roar reflection=r revealed_retained_px=0 hole_frames=5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61,62,63,64,65,66,67,68,69,70,71,72,73,74,75,76,77,78,79,80,81,82,83,84,85,86,87,88,89,90,91,92,93,94,95,96,97,98,99,100,101,102,103,104,105,106,107,108,109,110,111,112,113
DRR26R2 SEAM clip=roar reflection=r frames=116 edge_px=13598 max_unoutlined=3 failing_frames=66 FAIL
DRR26R2 CLIP clip=hit reflection=l frames=24 changed_px_unexplained=0 holes=427 FAIL
DRR26R2 CLIP DETAIL clip=hit reflection=l revealed_retained_px=0 hole_frames=2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22
DRR26R2 SEAM clip=hit reflection=l frames=24 edge_px=2770 max_unoutlined=2 failing_frames=0 PASS
DRR26R2 CLIP clip=hit reflection=r frames=24 changed_px_unexplained=0 holes=427 FAIL
DRR26R2 CLIP DETAIL clip=hit reflection=r revealed_retained_px=0 hole_frames=2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22
DRR26R2 SEAM clip=hit reflection=r frames=24 edge_px=2770 max_unoutlined=2 failing_frames=0 PASS
DRR26R2 CLIP clip=death reflection=l frames=41 changed_px_unexplained=0 holes=0 PASS
DRR26R2 CLIP DETAIL clip=death reflection=l revealed_retained_px=0 hole_frames=-
DRR26R2 SEAM clip=death reflection=l frames=41 edge_px=4223 max_unoutlined=0 failing_frames=0 PASS
DRR26R2 CLIP clip=death reflection=r frames=41 changed_px_unexplained=0 holes=0 PASS
DRR26R2 CLIP DETAIL clip=death reflection=r revealed_retained_px=0 hole_frames=-
DRR26R2 SEAM clip=death reflection=r frames=41 edge_px=4223 max_unoutlined=0 failing_frames=0 PASS
DRR26R2 SEAM total frames=1193 edge_px=137447 max_unoutlined=11 FAIL
DRR26R2 HOLES total=17000
DRR26R2 CPU SHEETS tools/drr26/sheet_rest.png tools/drr26/sheet_clips.png
DRR26R2 HOLE WITNESS clip=idle reflection=l frame=20 screen_px=(218, 169) hidden_fill_candidates=0
DRR26R2 SEAM WITNESS clip=walk_2 reflection=l frame=8 unrepairable=3 pixels=[(212, 177, 'fore_near'), (213, 178, 'fore_near'), (214, 178, 'fore_near')]
DRR26R2 WALK POSES earlier_receipt_match=true reflected_routes=4
DRR26R2 REST DRY RUN PASS views=1
DRR26R2 STRIKE tested both reflections and front trail parity
DRR26R2 FOCUSED GODOT PASS checks=224 failures=0
DRR26 POSES authored_clips=9 unchanged=all PASS
DRR26R2 SHADOW SCOPE PASS unchanged_entries=69
DRR26R2 SHADOW STAGED REST PASS entries=1
DRR26R2 REVIEW sheet=spec/art_identity/adoptions/vaeloryx/rear/review.png rear_height=356.019231 catalog_gate_height=392.700000 native_rest_bound=false
DRR26R2 PINS updated=Vaeloryx_rear
DRR26R2 LIVE receipt=/tmp/drr26-r2/live.json
DRR26R2 PROTECTED files=132 front_and_other_records=unchanged PASS
rest rebake needed: assets/units/vaeloryx_cutout/rear/rest.png: rest pixels changed since recorded rebake
ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)
```

### Native re-recording

Run the native rear rebake before fight captures. It verifies the
255×255 rest against the exact director target, records the rear part
and native rest digest, rebuilds the rear shadow entry, and refreshes
the rear adoption assembly, review and approved asset pins. It then
checks density and the art gate. The current headless density check
reports a stale native rear rest receipt, with the edited paint
derivations matching.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-26 && sh tools/drr26/adopt_native.sh "$PWD/output/drr26/native-rebake-r2"
```

The native manifest is `output/drr26/native-rebake-r2/rests.json`.
Headless receipts and logs are in `/tmp/drr26-r2/`.

### Focused test results

The approved-content manifest and pack smoke passed inside the default
selection. The test runner selected the 20 default modules that do
not require Git. `test_godot_sidecars`, `test_python_suite_runner`
and `test_python_suite_runner_feedback` were omitted to honor the
no-Git instruction. The ordinary suite worker and isolation audit ran.

```text
ISOLATION AUDIT: 59 modules
INPUT GROUP default: 20 of 23 modules under no-Git constraint
GIT-DEPENDENT MODULES OMITTED: test_godot_sidecars, test_python_suite_runner, test_python_suite_runner_feedback
MODULE test_approved_content_manifest: 40.050s
PASS: Rules text lint (16 existing hits)
Ran 148 tests in 134.276s

FAILED (failures=1)
```

The default failure was
`test_killing_runner_mid_godot_test_leaves_no_godot_child` with
`AssertionError: False is not true : Child did not start`.

```text
Ran 113 tests in 140.859s

OK
```

The 113-test result is from `tests/test_art_identity_gate.py`. The
focused rig passed 224 checks. Density exited 1 for the stale native
rest receipt. No full Godot suite ran.

The single failing default test passed when run by itself. The updated
native capture script also passed the headless parser check.

```text
Ran 1 test in 2.174s

OK
DRR26R2 NATIVE PROBE PARSE exit=0
```

## Round 3

Stopped at the director's fallback condition. The 86 owner-local edits
compose the corrected target pixel for pixel in memory. The production
textures, motion recipe, records, sheets and native launcher retain their
round-2 state.

The feasibility check used the accepted round-2 pose receipts and the
same four-connected hole measurement in both reflections. It allowed
every transparent texel that could be reached by iterative four-neighbor
growth from existing paint while staying inside its part crop, the edit
box and the new target's covered rest area. This upper bound ignores the
outside-old-silhouette cap, so an unreachable position cannot be rescued
by that allowance.

The corrected target has 2,607 enclosed hole-pixel occurrences across the
1,193 sampled frames. Torso growth could structurally reach 327 of
them. The other 2,280 occur in 72 one- and two-tile walk frames. For every
one, all triangle samples resolve to exactly one torso texel whose
required rest alpha is zero. The socket crop supplies no triangle sample
at any of those positions. Adding opacity can cover an enclosed pixel.
It cannot reconnect the enclosed background to the exterior, so those
pixels must each be covered to satisfy the existing hole check.

[All unreachable positions](round3_unreachable_holes.csv) lists the
one-based clip frame, reflection, proof-canvas pixel and corresponding
torso rest coordinate. The first witness is left one-tile walk frame 4.
Proof pixel (215,166) requires torso rest texel (166,162), which the new
target requires to be transparent.

### Proof lines

```text
DRR26R3 REST TARGET match=true sha=d7360433b907cf857c1d124fd1de32974c6d7e86bd543842623a4e1ecf6f66f7 scope=in_memory
DRR26R3 FILL CANDIDATES part=torso rest_hidden_connected=1808
DRR26R3 FILL CANDIDATES part=socket_fore_near rest_hidden_connected=0
DRR26R3 FILL REACH clip=idle reflection=l frames=121 holes=45 torso=45 socket_only=0 unreachable=0
DRR26R3 FILL REACH clip=idle reflection=r frames=121 holes=45 torso=45 socket_only=0 unreachable=0
DRR26R3 FILL REACH clip=turn reflection=l frames=1 holes=0 torso=0 socket_only=0 unreachable=0
DRR26R3 FILL REACH clip=turn reflection=r frames=1 holes=0 torso=0 socket_only=0 unreachable=0
DRR26R3 FILL REACH clip=walk_1 reflection=l frames=30 holes=388 torso=8 socket_only=0 unreachable=380
DRR26R3 FILL REACH clip=walk_1 reflection=r frames=29 holes=385 torso=5 socket_only=0 unreachable=380
DRR26R3 FILL REACH clip=walk_2 reflection=l frames=59 holes=773 torso=13 socket_only=0 unreachable=760
DRR26R3 FILL REACH clip=walk_2 reflection=r frames=59 holes=773 torso=13 socket_only=0 unreachable=760
DRR26R3 FILL REACH clip=dive reflection=l frames=50 holes=26 torso=26 socket_only=0 unreachable=0
DRR26R3 FILL REACH clip=dive reflection=r frames=50 holes=26 torso=26 socket_only=0 unreachable=0
DRR26R3 FILL REACH clip=gale reflection=l frames=62 holes=5 torso=5 socket_only=0 unreachable=0
DRR26R3 FILL REACH clip=gale reflection=r frames=62 holes=5 torso=5 socket_only=0 unreachable=0
DRR26R3 FILL REACH clip=pull reflection=l frames=62 holes=32 torso=32 socket_only=0 unreachable=0
DRR26R3 FILL REACH clip=pull reflection=r frames=62 holes=32 torso=32 socket_only=0 unreachable=0
DRR26R3 FILL REACH clip=guard reflection=l frames=31 holes=0 torso=0 socket_only=0 unreachable=0
DRR26R3 FILL REACH clip=guard reflection=r frames=31 holes=0 torso=0 socket_only=0 unreachable=0
DRR26R3 FILL REACH clip=roar reflection=l frames=116 holes=36 torso=36 socket_only=0 unreachable=0
DRR26R3 FILL REACH clip=roar reflection=r frames=116 holes=36 torso=36 socket_only=0 unreachable=0
DRR26R3 FILL REACH clip=hit reflection=l frames=24 holes=0 torso=0 socket_only=0 unreachable=0
DRR26R3 FILL REACH clip=hit reflection=r frames=24 holes=0 torso=0 socket_only=0 unreachable=0
DRR26R3 FILL REACH clip=death reflection=l frames=41 holes=0 torso=0 socket_only=0 unreachable=0
DRR26R3 FILL REACH clip=death reflection=r frames=41 holes=0 torso=0 socket_only=0 unreachable=0
DRR26R3 FILL REACH total=2607 torso=327 socket_only=0 unreachable=2280
DRR26R3 FILL BLOCKED positions=2280 frames=72 torso_rest_alpha=0 socket_outside_crop=true FAIL
DRR26R3 FILL WITNESS clip=walk_1 reflection=l frame=4 screen_px=(215,166) torso_rest_px=(166,162) rest_target_alpha=0 socket_outside_crop=true
```

Changed files are this report and `round3_unreachable_holes.csv`.
The blocked fill condition was reached before the seam pass, production
staging, focused suites or native rebake updates. No Git commands were
run.

## drr-27

Implemented in the working files on `codex/drr-27` at `134499b10`. The
rest target passes. The clip proof reports 493 remaining tear pixels
and a peak of 11 unoutlined seam pixels. This section supersedes the
Round 3 fill result.

### Release integration

The task's Git restrictions keep the branch and index at their original
state. The working-file integration uses the common ancestor
`10f7b126b`. The one overlapping file, `scripts/combat_board_view.gd`,
merged cleanly using `git merge-file -p --diff3`. The other 44 incoming
files match `c2e7774fc` byte for byte. No generated record changed in the
incoming release delta. The art identity, density, pins and shadow
checks verified the other units against release. No Git merge metadata
or commit was created.

### Numbered decisions

1. **Rest target.** All 86 edits replayed in their specified owners.
   The installed RGBA matches `d7360433b907cf857c1d124fd1de32974c6d7e86bd543842623a4e1ecf6f66f7`.
   The unchanged fore and claw edits were already present in Round 2.
   Both reflections are shown at fight size and 4×.
   [Rest sheet](sheet_rest.png)
2. **Open floor and tears.** The same four-neighbour enclosure measure
   now considers samples from every retained part. The scan found
   2,088 open-floor pixels and 519 tears before fill. At 192 of the
   Round 3 CSV positions, the torso samples background at rest while
   `fore_near` also samples a covered rest position. Those 192
   positions classify as tears; no open-floor positions were added.
   The 14 hidden torso texels repair 26 tear occurrences across the
   sample, with no new tears or detached islands. Growth took 13 waves,
   used the established donor order and peaked at two screen pixels
   outside the old silhouette per frame. Of the remaining 493
   occurrences, 192 require torso texels that must stay transparent
   at rest, 192 require texels that individually spill four screen
   pixels in some frames, and 109 had budget-compliant growth attempts
   rejected for enclosing new tears. The socket mesh supplies no
   sample at any remaining tear.
   [Floor difference](drr27_open_floor_diff.csv) · [Tear positions](drr27_tears.csv) · [Fill blockers](drr27_fill_blockers.csv) · [Tear crops](sheet_tears.png) · [Matched clip sheet](sheet_clips.png)
3. **Seams.** The post-fill pass includes the edges of open-floor
   pockets. It applied 12 hidden outlines and counted 26 visible rest
   texels that would need outlining. One of those texels 8-touches a
   target outline. The visible total exceeds the cap of 12, so zero
   visible outlines were applied. The final measure peaks at 11
   unoutlined pixels and exceeds two in 381 of 1,193 clip samples.
   The CSV lists owning part, rest coordinate, old RGBA, adjacency and
   every affected frame. The crop sheet marks the first sampled witness
   for each unresolved edge texel.
   [Seam candidates](drr27_seam_candidates.csv) · [Seam crops](sheet_seams.png)
4. **Round 2 motion edits.** Kept the torso fill at (149,182) and ten
   `socket_fore_near` outlines. Dropped torso fills (149,181) and
   (149,183) and socket outlines (147,171) and (162,160). The other
   two hidden outlines are on the new torso fill. The per-edit proof
   lines below list the full disposition.
5. **Limits and registration.** The part digests, extents and rest
   edit-box check passed. The far fore paint remains absent and the
   original far hind layers have their `fcc7d025d` digests. The layout
   proof matches the rear offsets, z indices, skin meshes, bones,
   pivots, contact and floor anchor against the accepted layout.
   Authored and live walk transforms match the durable Round 3
   receipts. All four facing measurements and all four planted gait
   measurements passed.
   [Part digests](part_digests.md#drr-27)
6. **Records.** The staged rest, rear density source and paint
   derivation records, art identity review, shadow resource and pins
   bind the new production files. `adopt_native.sh` records the true
   255×255 rear rest after the exact RGBA check, updates the layout's
   rest hash, runs `--record-rests --only vaeloryx`, rebuilds the rear
   texture-shadow entry shared by both reflections, and refreshes the
   rear art identity assembly and the approved-content manifest
   `tests/approved_asset_pins.json`. It checks the scoped density and
   art records and runs the manifest smoke test.

### Proof for the design owner

Run the native rear rebake before the 1920×1080, 100% UI-scale fight
capture. Use fresh output directories.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-27 && sh tools/drr26/adopt_native.sh "$PWD/output/drr27/native-rebake"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-27 && sh tools/drr26/native.sh "$PWD/output/drr27/native" --base-checkout ../drr-22 --release-checkout ../release
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-27 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-27 --run-id drr27-owner-encounter --manifest "$PWD/output/drr27/owner-encounter.json" --scenario dragon --dragon-id vaeloryx --dragon-case encounter --dragon-depth 4 --launch
```

The native rest manifest will be `output/drr27/native-rebake/rests.json`.
The fight launcher writes `*-manifest.json`, per-facing capture
folders and comparison sheets under `output/drr27/native/`. The
headless encounter was generated and verified for the live probe
under `output/drr27/headless-encounter.json`. The windowed commands
are pending because this worker has no macOS window-server access.

The plan can be regenerated with
`python3 tools/drr26/seam_stage.py --plan output/drr27/plan-replay`.
It uses the two compressed Round 3 receipts included here. The sampled
clips and classifications are checked against the staged parts with
`python3 tools/drr26/seam_proof.py output/drr27/poses.json output/drr27/live.json`.
The proof exits 1 while any measured tears or over-limit seams remain.

### Chosen defaults

- CPU proof retained the 360×300 fight-size canvas, anchor at
  (180,218), depth-4 projection, 60 Hz authored sampling and
  nearest-neighbour resampling. Matched clips use four screen pixels
  of crop padding. Marked tear and seam witnesses use eight screen
  pixels of padding and up to eight crops per row. These are proof
  presentation values.
- The fill planner prioritizes texels covering more sampled tears.
  Routes prefer less spill, then fewer texels, with the existing
  donor order for ties. It rejects growth that creates a new tear.
- The capture proof treats a captured Razor Dive contact frame as
  sufficient when the subsequent callout outlasts the inherited
  600-frame proof wait. The front-left and rear-right dry runs reached
  contact and reported the trailing callout timeout. The wait is
  local to the proof; the production action clock is unchanged.

### Design placeholders and open issues

- Existing `TODO_DESIGN_vaeloryx_rear_owner_verdict` and
  `TODO_DESIGN_vaeloryx_rear_judge` remain. No new placeholders.
- The documented tear and seam thresholds remain open. The exact sets
  and marked crops above are the handoff for the director's decision.
- The focused density check reports the previous native rear rest
  receipt as stale. The native rebake and validation still need a
  windowed owner run.
- Godot emitted the macOS certificate warning during headless
  launch. The probe's trailing-callout timeout can emit an ObjectDB
  leak warning at exit, after retaining the captured contact receipt.

### Files changed

- `assets/units/vaeloryx_cutout/rear.json` records the staged rest
  hash. The production `rear/{rest,torso,wing_near,socket_fore_near}.png`
  carry the corrected rest, hidden fill and outlines.
- `assets/generated/unit_shadow_cache.res` refreshes Vaeloryx's
  shared rear shadow. `tests/approved_asset_pins.json` repins the
  approved-content file and image entries.
- Under `spec/art_identity/adoptions/vaeloryx/rear/`, the
  `source_partition_mask.png`, `candidate_entries.json`,
  `review.json` and `review.png` bind the corrected staged rear.
  `spec/art_identity/registry.json` updates the rear inventory entry.
- `spec/assets/board_pixel_density/{registry,outputs}.json` bind
  the staged paint. The four matching PNGs in
  `spec/assets/board_pixel_density/sources/assets/units/vaeloryx_cutout/rear/`
  reproduce production paint and the registered rest.
- `spec/vaeloryx_cutout_runtime.md` records how the rear proof
  distinguishes open floor from tears.
- In `tools/drr26/`, `fill.py`, `outline.py`, `seam_stage.py`
  and `drr27_repairs.json` calculate, record and stage the repair.
  `seam.py` checks director ownership, `seam_frames.py`
  classifies the full sample stack, and `source.py` verifies the
  existing erase replay.
- `tools/drr26/{proof.py,seam_proof.py,proof_sheets.py,rear.py}`
  check hole, seam, part, registration and gait constraints and build
  the CPU proofs. `part_digests.md`, `drr27_*.csv`,
  `sheet_{rest,clips,tears,seams}.png` and this report carry the
  results. `round3_{live,poses}.json.gz` retain the sample receipts.
- `tools/drr26/{focused,live,poses,rebake,shadow}.gd` report the
  task's focused Godot results. `adopt_native.sh` and
  `adoption.py` stage and record the rear. `native.{sh,gd}` and
  `witnesses.py` run and validate the matched captures.
- The incoming release files follow at the end of this section.

### Focused proof lines

```text
DRR27 MERGE release=c2e7774fc conflicts=0 resolved=[]
DRR27 RELEASE FILES identical=44/44 three_way=scripts/combat_board_view.gd PASS
DRR27 RELEASE RECORD path=spec/art_identity/registry.json other_units_match=true PASS
DRR27 RELEASE RECORD path=spec/assets/board_pixel_density/registry.json other_units_match=true PASS
DRR27 RELEASE RECORD path=spec/assets/board_pixel_density/outputs.json other_units_match=true PASS
DRR27 RELEASE RECORD path=tests/approved_asset_pins.json other_units_match=true PASS
DRR27 PROTECTED design_inputs=3 byte_identical=true PASS
DRR27 FLOOR RECLASSIFIED fore_near=192
DRR27 ERASE raw=6a65df1ce17cd7df861b28782f62b09d6f011c01ab4f5edb5212b2a6df3ad166 raw_match=true processed_match=true
DRR27 BEFORE FILL tears=519 open_floor=2088
DRR27 FILL PLAN part=torso required=11 covered=2 selected=14 outside_max=2
DRR27 FILL PLAN part=socket_fore_near required=0 covered=0 selected=0 outside_max=2
DRR27 OUTLINE PLAN hidden=12 previous_retained=10 visible_eligible=1 visible_ineligible=25 visible_applied=0
DRR27 POSES authored_clips=9 unchanged=all PASS
DRR27 LIVE receipt=/Users/borgerding/workspace/Labyrinth.worktrees/drr-27/output/drr27/live.json
DRR27 CONTACT far_fore=(178.633,189.033) -> (112.798,189.866) capsule=[from=(178.633333, 189.033333) to=(65.930769, 210.376923) half_width=32.084547] -> [from=(173.628205, 202.858974) to=(65.930769, 210.376923) half_width=25.197111] floor_anchor_shift=0 PASS
DRR27 POSES authored_and_walk_frames_match_r3=true PASS
DRR27 REST TARGET match=true sha=d7360433b907cf857c1d124fd1de32974c6d7e86bd543842623a4e1ecf6f66f7
DRR27 SEAM clip=rest reflection=l frames=1 edge_px=64 max_unoutlined=0 failing_frames=0 max_unoutlined<=2 PASS
DRR27 SEAM clip=rest reflection=r frames=1 edge_px=64 max_unoutlined=0 failing_frames=0 max_unoutlined<=2 PASS
DRR27 PARTS removed=4 edited=claw_fore_near,fore_near,socket_fore_near,torso,wing_near unchanged=20/25
DRR27 HIND hind_far,claw_hind_far,socket_hind_far,socket_claw_hind_far digests == fcc7d025d
DRR27 SIZE facing=front reflection=l drawn_h old=163.084 new=163.084 soles_shift=0.000000 PASS
DRR27 SIZE facing=front reflection=r drawn_h old=163.084 new=163.084 soles_shift=0.000000 PASS
DRR27 SIZE facing=rear reflection=l drawn_h old=179.283 new=179.283 soles_shift=0.000000 PASS
DRR27 SIZE facing=rear reflection=r drawn_h old=179.283 new=179.283 soles_shift=0.000000 PASS
DRR27 WALK reflection=l tiles=1 max_planted_drift=0.000244 PASS
DRR27 WALK reflection=l tiles=2 max_planted_drift=0.000246 PASS
DRR27 WALK reflection=r tiles=1 max_planted_drift=0.000153 PASS
DRR27 WALK reflection=r tiles=2 max_planted_drift=0.000153 PASS
DRR27 ROUND2 EDIT part=socket_fore_near x=144 y=165 op=outline kept=true
DRR27 ROUND2 EDIT part=socket_fore_near x=144 y=166 op=outline kept=true
DRR27 ROUND2 EDIT part=socket_fore_near x=144 y=167 op=outline kept=true
DRR27 ROUND2 EDIT part=socket_fore_near x=144 y=168 op=outline kept=true
DRR27 ROUND2 EDIT part=socket_fore_near x=144 y=169 op=outline kept=true
DRR27 ROUND2 EDIT part=socket_fore_near x=144 y=170 op=outline kept=true
DRR27 ROUND2 EDIT part=socket_fore_near x=144 y=171 op=outline kept=true
DRR27 ROUND2 EDIT part=socket_fore_near x=145 y=171 op=outline kept=true
DRR27 ROUND2 EDIT part=socket_fore_near x=147 y=171 op=outline kept=false
DRR27 ROUND2 EDIT part=socket_fore_near x=148 y=171 op=outline kept=true
DRR27 ROUND2 EDIT part=socket_fore_near x=162 y=159 op=outline kept=true
DRR27 ROUND2 EDIT part=socket_fore_near x=162 y=160 op=outline kept=false
DRR27 ROUND2 EDIT part=torso x=149 y=181 op=fill kept=false
DRR27 ROUND2 EDIT part=torso x=149 y=182 op=fill kept=true
DRR27 ROUND2 EDIT part=torso x=149 y=183 op=fill kept=false
DRR27 CLIP clip=idle reflection=l frames=121 changed_px_unexplained=0 tears=45 open_floor=0 FAIL
DRR27 SEAM clip=idle reflection=l frames=121 edge_px=9172 max_unoutlined=2 failing_frames=0 max_unoutlined<=2 PASS
DRR27 CLIP clip=idle reflection=r frames=121 changed_px_unexplained=0 tears=45 open_floor=0 FAIL
DRR27 SEAM clip=idle reflection=r frames=121 edge_px=9172 max_unoutlined=2 failing_frames=0 max_unoutlined<=2 PASS
DRR27 CLIP clip=turn reflection=l frames=1 changed_px_unexplained=0 tears=0 open_floor=0 PASS
DRR27 SEAM clip=turn reflection=l frames=1 edge_px=72 max_unoutlined=0 failing_frames=0 max_unoutlined<=2 PASS
DRR27 CLIP clip=turn reflection=r frames=1 changed_px_unexplained=0 tears=0 open_floor=0 PASS
DRR27 SEAM clip=turn reflection=r frames=1 edge_px=72 max_unoutlined=0 failing_frames=0 max_unoutlined<=2 PASS
DRR27 CLIP clip=walk_1 reflection=l frames=30 changed_px_unexplained=0 tears=40 open_floor=348 FAIL
DRR27 SEAM clip=walk_1 reflection=l frames=30 edge_px=3384 max_unoutlined=11 failing_frames=24 limit=2 FAIL
DRR27 CLIP clip=walk_1 reflection=r frames=29 changed_px_unexplained=0 tears=37 open_floor=348 FAIL
DRR27 SEAM clip=walk_1 reflection=r frames=29 edge_px=3306 max_unoutlined=11 failing_frames=23 limit=2 FAIL
DRR27 CLIP clip=walk_2 reflection=l frames=59 changed_px_unexplained=0 tears=77 open_floor=696 FAIL
DRR27 SEAM clip=walk_2 reflection=l frames=59 edge_px=6690 max_unoutlined=11 failing_frames=47 limit=2 FAIL
DRR27 CLIP clip=walk_2 reflection=r frames=59 changed_px_unexplained=0 tears=77 open_floor=696 FAIL
DRR27 SEAM clip=walk_2 reflection=r frames=59 edge_px=6690 max_unoutlined=11 failing_frames=47 limit=2 FAIL
DRR27 CLIP clip=dive reflection=l frames=50 changed_px_unexplained=0 tears=22 open_floor=0 FAIL
DRR27 SEAM clip=dive reflection=l frames=50 edge_px=4777 max_unoutlined=9 failing_frames=25 limit=2 FAIL
DRR27 CLIP clip=dive reflection=r frames=50 changed_px_unexplained=0 tears=22 open_floor=0 FAIL
DRR27 SEAM clip=dive reflection=r frames=50 edge_px=4777 max_unoutlined=9 failing_frames=25 limit=2 FAIL
DRR27 CLIP clip=gale reflection=l frames=62 changed_px_unexplained=0 tears=5 open_floor=0 FAIL
DRR27 SEAM clip=gale reflection=l frames=62 edge_px=5150 max_unoutlined=4 failing_frames=4 limit=2 FAIL
DRR27 CLIP clip=gale reflection=r frames=62 changed_px_unexplained=0 tears=5 open_floor=0 FAIL
DRR27 SEAM clip=gale reflection=r frames=62 edge_px=5150 max_unoutlined=4 failing_frames=4 limit=2 FAIL
DRR27 CLIP clip=pull reflection=l frames=62 changed_px_unexplained=0 tears=32 open_floor=0 FAIL
DRR27 SEAM clip=pull reflection=l frames=62 edge_px=4846 max_unoutlined=6 failing_frames=25 limit=2 FAIL
DRR27 CLIP clip=pull reflection=r frames=62 changed_px_unexplained=0 tears=32 open_floor=0 FAIL
DRR27 SEAM clip=pull reflection=r frames=62 edge_px=4846 max_unoutlined=6 failing_frames=25 limit=2 FAIL
DRR27 CLIP clip=guard reflection=l frames=31 changed_px_unexplained=0 tears=0 open_floor=0 PASS
DRR27 SEAM clip=guard reflection=l frames=31 edge_px=2378 max_unoutlined=0 failing_frames=0 max_unoutlined<=2 PASS
DRR27 CLIP clip=guard reflection=r frames=31 changed_px_unexplained=0 tears=0 open_floor=0 PASS
DRR27 SEAM clip=guard reflection=r frames=31 edge_px=2378 max_unoutlined=0 failing_frames=0 max_unoutlined<=2 PASS
DRR27 CLIP clip=roar reflection=l frames=116 changed_px_unexplained=0 tears=27 open_floor=0 FAIL
DRR27 SEAM clip=roar reflection=l frames=116 edge_px=10614 max_unoutlined=3 failing_frames=66 limit=2 FAIL
DRR27 CLIP clip=roar reflection=r frames=116 changed_px_unexplained=0 tears=27 open_floor=0 FAIL
DRR27 SEAM clip=roar reflection=r frames=116 edge_px=10614 max_unoutlined=3 failing_frames=66 limit=2 FAIL
DRR27 CLIP clip=hit reflection=l frames=24 changed_px_unexplained=0 tears=0 open_floor=0 PASS
DRR27 SEAM clip=hit reflection=l frames=24 edge_px=2042 max_unoutlined=2 failing_frames=0 max_unoutlined<=2 PASS
DRR27 CLIP clip=hit reflection=r frames=24 changed_px_unexplained=0 tears=0 open_floor=0 PASS
DRR27 SEAM clip=hit reflection=r frames=24 edge_px=2042 max_unoutlined=2 failing_frames=0 max_unoutlined<=2 PASS
DRR27 CLIP clip=death reflection=l frames=41 changed_px_unexplained=0 tears=0 open_floor=0 PASS
DRR27 SEAM clip=death reflection=l frames=41 edge_px=2952 max_unoutlined=0 failing_frames=0 max_unoutlined<=2 PASS
DRR27 CLIP clip=death reflection=r frames=41 changed_px_unexplained=0 tears=0 open_floor=0 PASS
DRR27 SEAM clip=death reflection=r frames=41 edge_px=2952 max_unoutlined=0 failing_frames=0 max_unoutlined<=2 PASS
DRR27 SEAM total frames=1193 edge_px=104076 max_unoutlined=11 failing_frames=381 limit=2 FAIL
DRR27 FILL part=torso painted=14 growth_steps=13 hidden_at_rest=true outside_old_max_per_frame=2
DRR27 HOLES tears=493 open_floor=2088 open_floor_matches_r3=false
DRR27 FLOOR DIFF added=0 missing=192
DRR27 CPU SHEETS tools/drr26/sheet_rest.png tools/drr26/sheet_clips.png tools/drr26/sheet_tears.png tools/drr26/sheet_seams.png
DRR27 REST DRY RUN PASS views=1
DRR27 STRIKE tested both reflections and front trail parity
DRR27 FOCUSED GODOT PASS checks=224 failures=0
DRR27 SHADOW SCOPE PASS unchanged_entries=69
DRR27 SHADOW DRY RUN PASS entries=1
DRR27 REVIEW sheet=spec/art_identity/adoptions/vaeloryx/rear/review.png rear_height=356.019231 catalog_gate_height=392.700000 native_rest_bound=false
DRR27 PINS updated=Vaeloryx_rear
DRR27 STRIKE playback wait expired view=front_l phases={ "walk": 0.93333333333333, "idle": 1.0, "dive": 0.97916666666667 } step=intent_callout
DRR27 CAPTURE DRY RUN dragon=vaeloryx view=front_l images=10 PASS
DRR27 CAPTURE DRY RUN dragon=vaeloryx view=front_r images=10 PASS
DRR27 FOOT WALK WITNESS view=rear_l frames=8
DRR27 CAPTURE DRY RUN dragon=vaeloryx view=rear_l images=10 PASS
DRR27 FOOT WALK WITNESS view=rear_r frames=8
DRR27 STRIKE playback wait expired view=rear_r phases={ "walk": 0.93333333333333, "idle": 1.0, "dive": 0.97916666666667 } step=intent_callout
DRR27 CAPTURE DRY RUN dragon=vaeloryx view=rear_r images=10 PASS
DRR27 SAFE FILL initial_tears=519 repaired=26 new_tears=0 remaining=493 PASS
DRR27 FILL FALLBACK part=socket_fore_near painted=0 outside_mesh_at_all_remaining_tears=true
DRR27 SEAM DECISION visible_needed=26 cap=12 visible_applied=0
```

### Incoming release paths

<details>
<summary>45 paths</summary>

```text
M	scripts/board_aim_focus.gd
M	scripts/board_layer_slices.gd
M	scripts/board_occlusion_alpha.gd
M	scripts/board_occlusion_silhouettes.gd
M	scripts/board_occlusion_sources.gd
M	scripts/board_redraw_trace.gd
M	scripts/combat_board_view.gd
M	scripts/intent_callout_layout.gd
M	scripts/intent_callouts.gd
M	scripts/run_scene.gd
M	tests/enemy_no_action_test.gd
M	tests/fixtures/intent_chip_proof_board.gd
M	tests/helpers/enemy_no_action_hud_observer.gd
M	tests/helpers/fix_11_callout_clock_suite.gd
M	tests/suites/board_status_plates_suite.gd
M	tests/suites/intent_chip_placement_suite.gd
M	tests/suites/threats_at_rest_suite.gd
M	tests/threats_at_rest_test.gd
M	tools/fel10/inventory.py
A	tools/fel55/board_frames.gd
A	tools/fel55/board_frames.gd.uid
A	tools/fel55/cancel.gd
A	tools/fel55/cancel.gd.uid
A	tools/fel55/caption_pixels.gd
A	tools/fel55/caption_pixels.gd.uid
A	tools/fel55/compare.py
A	tools/fel55/compare_board_frames.py
A	tools/fel55/fixtures.json
A	tools/fel55/pair.gd
A	tools/fel55/pair.gd.uid
A	tools/fel55/pair_proof.json
A	tools/fel55/proof.json
A	tools/fel55/result.md
A	tools/fel55/run_sample.py
A	tools/fel55/sample.gd
A	tools/fel55/sample.gd.uid
A	tools/fel63/probe.gd
A	tools/fel63/probe.gd.uid
A	tools/fel63/result.md
A	tools/fel63/windowed.sh
A	tools/fel63/windowed_proof.json
M	tools/gfix33/verify.gd
M	tools/rd03/aim_focus_proof.gd
M	tools/rd07/board_ui_proof.gd
M	tools/rd08/integration_proof.gd
```

</details>

### Focused test results

The final default-group run selected all 23 declared default modules.
The focused Godot checks, art identity suite, approved-content smoke
and rules-text lint also ran individually. No full Godot or full
Python suite ran.

```text
ISOLATION AUDIT: 59 modules
INPUT GROUP default: 23 of 59 modules
SHARD 1 COMPLETE: 196 tests; 64.816s
Ran 196 tests in 65.032s

OK
```

```text
Ran 113 tests in 91.882s

OK
```

```text
Ran 1 test in 11.110s

OK
```

```text
Ran 3 tests in 0.054s

OK
PASS: Rules text lint (16 existing hits)
```

```text
ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)
rest rebake needed: assets/units/vaeloryx_cutout/rear/rest.png: rest pixels changed since recorded rebake
```

The CPU proof and density check exited 1 for the open tear and seam
thresholds and pending native rest receipt, respectively. The regenerated
repair recipe and both design-review CSVs matched the delivered files
byte for byte. Headless logs and capture receipts are under
`output/drr27/`. The probe did not generate headless substitute PNGs
for the pending native captures.
