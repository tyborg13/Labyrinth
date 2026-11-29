# drr-08 · Vaeloryx grounded front

The editable v03 case and production paths contain the approved grounded front.
The risk tier is high. Native rebake, renderer captures and art certification remain pending.
All changes are uncommitted.

## Numbered requirements

| Requirement | Implementation and evidence |
| --- | --- |
| 1 · Editable case and baseline | Forked `experiments/cutouts/vaeloryx/feedback_v02` with `tools/cutout_workflow.py fork`. The runtime spec and `production_promotion.json` identify the feedback revision lineage. The fork's original joint registrations agree with the drr-03 production layouts. The historical promotion hashes describe pre-density paint. Of 35 records, 23 still match the untouched density source files and none match the later production PNG encodings. The v03 study retains the fork's rear provenance and copies the current shipped rear layout and paint into its editable runtime. Started from `c4cf6836a`. |
| 2 · Production closure | Staged the subject's front layout, 25 paint parts, 10 meshes, front rest, portrait, catalog still, source density records, cache entry and pins. Layouts and assets remain addressable by their normal production paths. The working rest is a CPU composition of the density-treated bind pose. |
| 3 · Protected scope | No changes to either production rear asset path, other dragons, game data, wind/Gust code, Grimoire copy, map emblem, sounds, or the held body-effect designation. The three integration edits outside the Vaeloryx runtime directory touch only his floor-registration row, his resolved-walk pose submission and his front strike attachment. Shared clock, combat, save and analytics paths continue to own their existing results. |
| 4 · Mixed topology | Front 23, rear 15. The four paw sets, head/jaw, two continuous wing bones/membranes and tail tip retain a rigid basis. Wing-tip guides follow their respective rigid membranes. Skin fields bend the legs, neck and tail using registered paint. The hidden overlaps are crops of existing opaque paint. All 550 rear pose samples matched the baseline, and the production rear layout, PNG and import bytes matched the drr-03 worktree. No additional joint was needed. |
| 5 · Ground registration and size | Four separate perspective sole landmarks register at a mean of `(119.953947, 225.011766)` on the existing half-tile centre. The standard ground shadow uses the regenerated front cache entry and foot point. Art scale `1.82 → 1.82` and art offset `8 → 8`. The staged registration is 254 px at 2× against a 255 px 2× reference, ratio `0.996078`. Real board projected drawn height in the depth-4 take is 116.397 screen px. The two-times viewing enlargement is used for the registration comparison, per the inherited director decision. See the spill lines below. |
| 6 · Motion and anchors | All nine clips load and passed geometry checks. The awake and reduced-motion paths retain the existing selection/reflection policy. The rooted walk runs diagonal 64% supports and closes on the registered soles. Dive uses the moving near foreclaw rake. Gale and pull remain on the original player-tile wind delivery and shared result boundary. Guard holds its folded pose on the guard presentation input. The current Eye of the Storm emits attacks and no block, so the encounter take submits the guard presentation separately on the live board. See `TODO_DESIGN_guard_live_routing`. Front death uses the current submitted pose for the dissolve. |
| 7 · Cel accents | The source-bound front head replay preserves the brightest found eye and horn tip before and after the cel bake. The rest's sampled wing-hole rim shifted by ΔE 22.532. This is reported for the director. |
| 8 · Surfaces | The catalog still is a byte-for-byte copy of the staged front rest. The drr-01 portrait builder crops the head at `(73, 191)` with an 87 px source window and 128 px nearest-neighbour output. The 65 px head spans roughly three quarters of the crop. Focus and pixel digest are recorded with the derivatives. See the surface list below. |

## Source and art gate

The protected raw was retained byte for byte under the adoption record.
`art_identity_gate.py process` uses `K=4`, effective factor 4.8984375
and fit scale 1.0. The registered source alpha bounds are `(39,119)–(217,246)`.
The cited `nofang_fight_size.png` available in the owner checkout has five
columns. The six-front showcase supplies the same 2× scale and the single
Vaeloryx raw. At its 418 px cell size the showcase subject spans 255 px
with the 0.5 alpha threshold. The body-height multiplier for authored idle
rise and walk lift is `127/215`.

The density treatment uses front grid 0.82, mode `clean`. The existing
source-partition operation protects the owner-painted head texels through
the cleanup. The rest retains their teal eye and horn pixels, along with
the wing alpha and holes. Blink, jaw opening and a tip hinge that could
reshape a membrane were unnecessary.

- [Review sheet](../../spec/art_identity/adoptions/vaeloryx/front/review.png)
  and [all measured checks](../../spec/art_identity/adoptions/vaeloryx/front/review.json).
- Front drawn height is 231.14 source-scale px. The 226–255 band covers
  single-tile enemies. The registry stages the 2×2 scope exception.
- Front edge-light share is 0.259228 against ≤0.08. The brief protects the
  painted silhouette highlights, including the horn and claw edges.
- The shipped rear exceeds the height, thin-relative-detail and value
  bands at 389.48, 0.163438 and 0.556456. Rear consistency chroma and value
  deltas are 0.098924 and 0.178014. The review sheet retains these failures
  for the front/rear pair.
- [Candidate adoption and catalog derivative](../../spec/art_identity/adoptions/vaeloryx/front/candidate_entries.json)
  are staged. The portrait has a [separate crop record](../../spec/art_identity/adoptions/vaeloryx/front/derivatives.json)
  with `recorded_outside_gate_input_digest_and_crop` per the director's
  drr-06 decision. The active inventory still uses its staged legacy rows.
- Raw replay produced `ART IDENTITY REPLAY: PASS`. The inventory produced
  `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)`.

## Motion and surface routing

The editable idle and walk are 2.0 s and 0.70 s. Two whole planted cycles
fit each resolved tile in the depth-4 rehearsal. The per-cycle travel is
38.021286 source px, with a 24.333623 px stance stride and 3.544186 px
maximum swing lift. The live arrival cadence carries forward from drr-03.
The walk receives the resolved segment vector, including reflection.

Dive keeps its 0.80 s authored clip and 42% contact. Gale and pull each
use a 1.0 s gesture with the authored release at phase 0.50. In play,
that pose aligns to the shared area's existing 0.52 result boundary,
and the settled pose holds through the last 0.10 s of the shared area
presentation. The shared ribbon route, result scheduling and Gust remain
in place. The 0.48 s front guard holds its end pose if presented on a block
timeline. Roar retains its 1.90 s timing and gather/hold phases, and hit
its existing 0.36 s clock. Front death freezes the pose for the common
dissolve. The rear retains the earlier reaction sampler.

| Surface or consumer | Runtime source |
| --- | --- |
| Combat board, opening roar, live facing, reduced motion, destination previews and movement echoes | The persistent Vaeloryx directional rig and its neutral art. |
| Board contact shadow, obstruction geometry, HP and intent, boss bar | Grounded front rest and the four-sole floor registration. The boss bar has no additional body painting. |
| Death dissolve | Frozen front rig texture with the existing dissolve. |
| Turn-order rail, landing strip, initiative forecast and killer recap | Dedicated rebuilt portrait. |
| Pre-battle lineup, foe inspection and pinned dossier | Live front or the rebuilt catalog still as the static fallback. |
| Grimoire list and detail page | Rebuilt catalog still through the existing enemy art path. |
| Razor Dive strike | `enemy_strike_points.gd` is the external joint-name consumer. Front rake tracks `claw_fore_near` and `lower_fore_near`. Rear retains `claw_near` and `arm_near` with the same authored point. |
| Hollow Gale, Skyhook and Gust | Existing player-tile and floor routing. The registered maw follows the new head. |
| Map, legend, Chronicle and boss door | Existing map emblem. |

## Headless geometry and footprint

```text
DRR08 SUPPORT max_plant_drift=0.000065 rigid_error=0.000000 tail_idle_travel=2.000000 wing_tip_idle_travel=1.658188 walk_terminal_error=0.000000 static_support_error=0.000043 min_contacts=2
DRR08 PRODUCTION POSES max_basis_or_origin_error=0.000000 rear_samples=550
DRR08 death front frames=41 budget=PASS tears=0
DRR08 dive front frames=50 budget=PASS tears=0
DRR08 gale front frames=62 budget=PASS tears=0
DRR08 guard front frames=31 budget=PASS tears=0
DRR08 hit front frames=24 budget=PASS tears=0
DRR08 idle front frames=121 budget=PASS tears=0
DRR08 pull front frames=62 budget=PASS tears=0
DRR08 roar front frames=116 budget=PASS tears=0
DRR08 walk front frames=43 budget=PASS tears=0
DRR08 REGISTRATION normalized=254/255 at sheet 2x projected_board_height=116.397px
DRR08 ANCHORS dive=82.000,235.000 gale=40.000,215.000 pull=42.000,215.000 on_body=true
DRR08 SIZE front_height_ratio=0.996078 rear_vs_front=1.685039 PASS
DRR08 TOPOLOGY front_joints=23 rear_joints=15 rear_unchanged=true
DRR08 REAR unchanged=true differing_frames=0
DRR08 PASS clips=9
DRR08 FOOTPRINT death front spill_px=0 worst=-@0
DRR08 FOOTPRINT dive front spill_px=0 worst=-@0
DRR08 FOOTPRINT gale front spill_px=0 worst=-@0
DRR08 FOOTPRINT guard front spill_px=0 worst=-@0
DRR08 FOOTPRINT hit front spill_px=0 worst=-@0
DRR08 FOOTPRINT idle front spill_px=0 worst=-@0
DRR08 FOOTPRINT pull front spill_px=0 worst=-@0
DRR08 FOOTPRINT roar front spill_px=0 worst=-@0
DRR08 FOOTPRINT walk front spill_px=0 worst=-@0
DRR08 FOOTPRINT death rear spill_px=468 worst=claw_near@11
DRR08 FOOTPRINT dive rear spill_px=642 worst=claw_near@48
DRR08 FOOTPRINT gale rear spill_px=508 worst=claw_near@11
DRR08 FOOTPRINT guard rear spill_px=473 worst=claw_near@30
DRR08 FOOTPRINT hit rear spill_px=461 worst=claw_near@5
DRR08 FOOTPRINT idle rear spill_px=471 worst=claw_near@95
DRR08 FOOTPRINT pull rear spill_px=478 worst=claw_near@61
DRR08 FOOTPRINT roar rear spill_px=479 worst=claw_near@108
DRR08 FOOTPRINT walk rear spill_px=530 worst=claw_near@36
DRR08 CEL accent=rest_eye orig=(92, 205, 162) cel=(92, 205, 162) shift=0.000
DRR08 CEL accent=rest_horn_tip orig=(64, 121, 167) cel=(64, 121, 167) shift=0.000
DRR08 CEL accent=rest_wing_hole_rim orig=(54, 79, 62) cel=(27, 34, 33) shift=22.532 FLAG>12
DRR08 CEL accent=head_eye orig=(92, 205, 162) cel=(92, 205, 162) shift=0.000
DRR08 CEL accent=head_horn_tip orig=(64, 121, 167) cel=(64, 121, 167) shift=0.000
```

Front local rotations, in degrees. Signed bend, painted mesh triangle
winding, attachment proximity and fixed-canvas bounds were also measured.

| Joint | Budget | idle | walk | dive | gale | pull | guard | roar | hit | death |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `root` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `body` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `neck` | 18.33 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 11.40 | 0.00 | 0.00 |
| `head` | 6.88 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 6.88 | 0.00 | 0.00 |
| `wing_far` | 13.18 | 1.30 | 1.30 | 5.72 | 6.87 | 6.87 | 5.16 | 6.88 | 3.39 | 0.00 |
| `wing_far_tip` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `wing_near` | 13.75 | 1.22 | 1.22 | 6.87 | 8.02 | 8.02 | 6.30 | 7.54 | 3.67 | 0.00 |
| `wing_near_tip` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `tail` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `tail_mid` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `tail_tip` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `upper_fore_near` | 90.00 | 0.82 | 44.34 | 4.80 | 5.38 | 6.73 | 0.00 | 2.05 | 6.08 | 0.00 |
| `lower_fore_near` | 90.00 | 1.83 | 19.34 | 10.86 | 0.80 | 0.15 | 0.00 | 7.84 | 4.00 | 0.00 |
| `claw_fore_near` | 90.00 | 1.00 | 35.87 | 6.15 | 4.58 | 6.73 | 0.00 | 5.78 | 2.05 | 0.00 |
| `upper_fore_far` | 90.00 | 1.96 | 8.28 | 55.73 | 3.07 | 6.09 | 0.00 | 9.68 | 0.70 | 0.00 |
| `lower_fore_far` | 90.00 | 0.24 | 3.71 | 1.89 | 0.76 | 1.10 | 0.00 | 0.81 | 1.01 | 0.00 |
| `claw_fore_far` | 90.00 | 1.70 | 6.75 | 44.17 | 3.75 | 7.59 | 0.00 | 8.48 | 0.30 | 0.00 |
| `upper_hind_near` | 90.00 | 1.20 | 44.71 | 7.43 | 4.56 | 4.97 | 0.00 | 3.89 | 6.09 | 0.00 |
| `lower_hind_near` | 90.00 | 0.06 | 0.53 | 0.58 | 0.13 | 0.18 | 0.00 | 0.27 | 0.01 | 0.00 |
| `claw_hind_near` | 90.00 | 1.13 | 35.65 | 7.57 | 4.83 | 4.97 | 0.00 | 3.37 | 6.07 | 0.00 |
| `upper_hind_far` | 90.00 | 0.00 | 83.45 | 29.39 | 15.42 | 19.68 | 0.00 | 5.86 | 12.22 | 0.00 |
| `lower_hind_far` | 90.00 | 1.09 | 8.07 | 13.14 | 0.22 | 1.53 | 0.00 | 3.78 | 1.96 | 0.00 |
| `claw_hind_far` | 90.00 | 1.09 | 78.58 | 18.92 | 15.47 | 16.79 | 0.00 | 3.85 | 12.85 | 0.00 |

Spill is a measurement of the painted claw projections, including the
old airborne rear. The restored front tail has no ground-contact part.

## Headless results and receipts

| Check | Observed result |
| --- | --- |
| Authoring case | `ok: true`, front 23 joints / 25 parts / 10 meshes, rear 15 joints / 13 parts / 9 meshes. `CUTOUT_WORKFLOW_EDITABLE_CHECK: PASS (1082 loaded pose samples; pixel parity requires native rendering)`. [Preview](../../output/drr08/preview_final.log) |
| Geometry and rear parity | `DRR08 PASS clips=9` after 550 samples per view. [Receipt](../../output/drr08/geometry.log) and [pose tables](../../output/drr08/geometry/pose_audit.json). |
| Matched fight and surfaces | `DRR08 MATCHED FIGHT RECEIPTS PASS takes=10` and `DRR08 SURFACES DRY RUN PASS (fight, pre_battle, grimoire, recap; 1920x1080; UI scale 100%)`. Live walk printed `DRR08 LIVE WALK support_samples=33 max_plant_drift=0.000136 travel_per_cycle=38.021286 stride=24.333623`. [Matched takes](../../output/drr08/fight_final.log) · [Walk](../../output/drr08/fight-final/branch/walk_front/runner.log) |
| Fixture | `"verified": true` for the depth-4 encounter and pre-battle state. Encounter room `4,0`. [Encounter](../../output/drr08/fight-final/encounter-fixture.json) · [Pre-battle](../../output/drr08/fight-final/pre_battle-fixture.json) |
| Shadow cache | `DRR08 SHADOW STAGED REST PASS entries=1`. `DRR08 SHADOW SCOPE PASS unchanged_entries=64`. [Stage](../../output/drr08/shadow-stage.log) · [Scope](../../output/drr08/shadow_scope.log) |
| Native adoption rehearsal | `DRR08 REST DRY RUN PASS views=1`, `DRR08 SHADOW DRY RUN PASS entries=1`, `DRR08 PORTRAIT VERIFY PASS focus=(73, 191)`, `DRR08 ADOPTION DRY RUN PASS (rig, shadow extraction and staged portrait)`. [Receipt](../../output/drr08/adopt_final.log) |
| Focused Godot suites | `DRR08 FOCUSED GODOT FAIL failures=1` on both worktrees, with `Grimoire preserves the approved lore: enemy:iskaldra`. [Branch](../../output/drr08/focused_final.log) · [Baseline](../../output/drr08/baseline.log) |
| Legacy Vaeloryx gameplay logic | `VAELORYX GAMEPLAY PROBE: FAIL` on both worktrees, with identical 33 assertion lines, including the historical Eye of the Storm guard trigger. [Branch](../../output/drr08/vaeloryx_logic.log) · [Baseline](../../output/drr08/vaeloryx_logic_base.log) |
| Turn-order portraits | `TURN ORDER STILL PORTRAITS: PASS (6 identities + Unknown Presence; rail + landing strip; 30 processed frames)` and `TURN ORDER PORTRAITS SEMANTICS: FAIL` on both worktrees. The same five unrelated pixel assertions and distinctness assertion failed. [Branch](../../output/drr08/turn-order.log) · [Baseline](../../output/drr08/portraits_base.log) |
| Board density | `rest rebake needed: assets/units/vaeloryx_cutout/front/rest.png: rest pixels changed since recorded rebake` and `rest rebake needed: assets/units/vaeloryx_cutout/rear/rest.png: rig part pixels changed since recorded rebake`. The rear bytes match. The rest records bind the combined part digest and require the native adoption command. [Receipt](../../output/drr08/density_final.log) |
| Cutout workflow | `Ran 16 tests in 0.918s` and `OK`. [Receipt](../../output/drr08/cutout.log) |
| Art identity | `Ran 111 tests in 81.203s` and `OK`. [Receipt](../../output/drr08/art.log) |
| UI identity | `Ran 25 tests in 5.336s` and `OK`. [Receipt](../../output/drr08/ui.log) |
| Rules text lint | `Ran 3 tests in 0.064s`, `OK` and `PASS: Rules text lint (16 existing hits)`. [Receipt](../../output/drr08/rules.log) |
| Approved-content pins and package | An initial concurrent run printed `error: command timed out after 30 seconds.` and `FAILED (failures=1)`. The isolated rerun printed `Ran 1 test in 15.702s` and `OK`. The default group also passed this module. [Initial](../../output/drr08/approved.log) · [Rerun](../../output/drr08/approved_retry.log) |
| Python default | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 33.567s`, `OK`. The optional timing-cache write was denied in shared Git metadata. [Receipt](../../output/drr08/default.log) · [Isolation audit](../../output/drr08/python-default/isolation-audit.md) |

The legacy gameplay and portrait probes preserve their original assertions.
Asset probes that compare decoded native pixels are part of the director's
native pass. Neither full suite was run.

## Reproduce headlessly

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-08
drr08_base=/Users/borgerding/workspace/Labyrinth.worktrees/drr-03
tools/drr08/native.sh --dry-run "$drr08_base" "$PWD/output/drr08/fight-final"
tools/drr08/headless.sh "$drr08_base" "$PWD/output/drr08/geometry" "$PWD/output/drr08/fight-final/branch/rest_front/take.json"
tools/drr08/adopt_native.sh --dry-run
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-08 --stream -- godot --headless --path . --script tools/cutout_pipeline/preview.gd -- --case "$PWD/experiments/cutouts/vaeloryx/v03/cutout.json" --check-only
python3 tools/godot_task_runner.py --task-id drr-08 --stream -- godot --headless --path . --script tools/drr08/focused.gd
python3 tools/godot_task_runner.py --task-id drr-08 --stream -- godot --headless --fixed-fps 60 --path . --script tests/vaeloryx_cutout_gameplay_probe.gd -- --logic-only
python3 tools/godot_task_runner.py --task-id drr-08 --stream -- godot --headless --path . --script tests/turn_order_portraits_probe.gd -- --semantics-only
python3 tools/art_identity_gate.py check --kit spec/art_identity/adoptions/vaeloryx/front/kit.pending.json
python3 tools/art_identity_gate.py check --id vaeloryx
OPENBLAS_NUM_THREADS=1 python3 tools/drr08/cel_accents.py "$PWD/output/drr08"
OPENBLAS_NUM_THREADS=1 python3 tests/test_art_identity_gate.py
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
python3 tools/process_board_density.py --check --only vaeloryx
python3 -m unittest tests.test_cutout_workflow.CutoutWorkflowTests
LABYRINTH_TASK_ID=drr-08 LABYRINTH_CEL_LOOK=off python3 -m unittest -v tests.test_approved_content_manifest
python3 tools/run_python_suite.py --shards 4 --audit-only --output-dir "$PWD/output/drr08/python-audit"
LABYRINTH_TASK_ID=drr-08 LABYRINTH_CEL_LOOK=off GIT_OPTIONAL_LOCKS=0 python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$PWD/output/drr08/python-default"
```

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-08 && tools/drr08/adopt_native.sh "$PWD/output/drr08/adoption"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-08 && tools/drr08/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/drr-03 "$PWD/output/drr08/native"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-08 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-08 --run-id drr08-owner-inspection --manifest "$PWD/output/drr08/owner-inspection.json" --launch --scenario dragon --dragon-id vaeloryx --dragon-depth 4 --dragon-case encounter
```

The launchers use 1920×1080 at 100% UI scale, the real renderer and viewport
input. The native comparison uses MovieWriter audio and pairs drr-03 on the
left with drr-08 on the right. Expected paths under `output/drr08` include:

- `adoption/rests.json` and `adoption/cel_accents.json`.
- `native/{release,branch}/rest_front/rest_front_{1x,3x}.png` including the hero.
- `native/{release,branch}/surfaces/{turn_order,pre_battle,grimoire}_{1x,3x}.png`
  with the corresponding renderer manifests.
- `native/*_release_left_branch_right.mp4` and `native/*_contact_sheet_3x.png`.
- `native/rear_differences.json` for decoded rear-pixel hashes in both reflections.
- `native/editable-reel/videos/cutout_review.mp4`, saved scenes and
  `native/editable-reel/contact-sheets/*_3x.png`. The launcher runs the maintained
  `cutout_workflow.py render` and `verify-render` commands for the v03 case.

## Files changed

- `experiments/cutouts/vaeloryx/v03/`, the editable case and source records.
- `assets/units/vaeloryx_cutout/front.json` and `front/`, production front.
- `scripts/vaeloryx_cutout/{motion,front_motion,front_support,renderer}.gd` and
  new script sidecars. Vaeloryx-only integration in
  `scripts/{actor_presentation,enemy_strike_points,run_scene}.gd`.
- `assets/art/portraits/vaeloryx.png`, `assets/art/enemies/vaeloryx.png`, and
  the Vaeloryx front entry in `assets/generated/unit_shadow_cache.res`.
- Vaeloryx density records and source PNGs under `spec/assets/board_pixel_density/`,
  inventory and adoption records under `spec/art_identity/`, and his entries
  in `tests/approved_asset_pins.json`.
- `spec/vaeloryx_cutout_runtime.md` and authoring, adoption and proof tools
  under `tools/drr08/`.

## Chosen defaults and open issues

- The isolated proof uses 60 Hz samples, a 0.001 source-px geometry tolerance
  and 0.2 screen-px walk drift limit. The three sole rows, 3 px footprint inset
  and 4 px floor-contact threshold follow drr-05.
- The depth-4 take uses boss origin `(4,3)`, hero `(4,7)` in the front still,
  `(4,8)` for the walk, `(4,6)` for the wind attacks and `(4,5)` for adjacent
  takes. Hit and death use Quick Stab. The death take starts at 1 HP. A 10 s
  witness window and 512×512 rig canvas follow the preceding adoption.
- `TODO_DESIGN_guard_live_routing` records the Eye of the Storm resolver
  mismatch. The authored guard is ready and the native comparison includes
  the guard pose on the real board.
- Native rest and density certification, rear decoded-pixel comparison,
  editable renderer replay, audio/video and the owning art decision require
  the design owner's window-server pass. The art-gate brightness exception
  and the cel rim shift remain recorded.
