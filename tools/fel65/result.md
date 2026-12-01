# fel-65 · Pickup and breakable occlusion

The work is in the prepared `codex/fel-65` worktree, based on release `c2e7774fcd36eebb32389360b63ba0b10354c218`.

## Acceptance

1. Ground and lifted pickups, including equipment, items, dropped Embers and death-site Embers, use the retained silhouette pass. The white rim and board-anchored checker are clipped to later opaque props and front bodies. The pickup's normal painter still draws the ordinary art.
2. Terrain with positive Health and `max_hp > 0` gets the same pass in gold. The same terrain still registers as a blocker. A destruction submission hides an existing rim immediately. Procedural terrain samples the opaque facets the board actually paints, and ice pillars use their existing Iskaldra texture and fit.
3. The source collection excludes invisible tiles. A submitted visibility change immediately hides a retained object rim on a dark tile. The rim and checker sample the same blocker opacity, and a focused terrain subject also fades with its normal painter.
4. Traps, floor surfaces, boss marks, danger and attack tiles and exits use the existing art painters. Measured trap output matches release. A body alone produces a trap rim. A pillar produces the trap's own art checker as well.
5. Object registration, geometry and coverage use the existing submission and pose invalidation paths. The idle check compares coverage builds, CPU mask builds and the retained atlas reference. Real-time frame timings are part of the director's native proof.
6. New typed arrays use explicit typed storage. The UI and rules-text lint receipts are below.

## Changed functions

- `scripts/board_occlusion_sources.gd` · `collect` and `destroying_terrain_keys` identify terrain that has entered its destruction animation. `_add_object` tags pickups and eligible live terrain for the silhouette pass, while only traps request the legacy object-art checker. `drawing` can use a region of the prepared procedural prop atlas for an object silhouette.
- `scripts/board_occlusion_silhouettes.gd` · `_collect_sources`, `sync_coverage` and `_register_object_rims` register object targets by their existing painter order. `submission_changed` and `_hide_removed_object_rims` retire newly hidden or destroyed subjects immediately. They invalidate on a change to the set of IDs being destroyed, so changing only a destruction frame does not request a rebuild.
- `scripts/board_occlusion_silhouettes.gd` · `_object_coverage` measures the union of later standing masks and front bodies. `_rim_bodies` includes new targets when deciding whether to request existing actor pose coverage. `_sync_rims` uses the existing thresholds, retained rows and fade. `team_color` and `_update_fill` apply the approved RGB and alpha. `_hidden_object_outline` derives the object shader from the existing unit shader and clips the rim by the same blocker samples as the checker. The original shader resource remains byte-identical.
- `scripts/board_occlusion_silhouettes.gd` · `_fill_sources` and `_build_fill_atlas` give procedural breakables a region of the already packed standing atlas.
- `scripts/combat_board_view.gd` · `_draw_content_show_through_object` remains the trap art painter. The ordinary pickup and terrain painters are unchanged.
- `tools/fel65/` · `probe.gd` and its UID load and stage the seeded fight, count retained output, exercise the fade and capture or time the same walk. `capture.sh`, `windowed_proof.json`, `perf.sh` and `report.py` validate and assemble native comparisons and summarize six timing takes.

## Constants and cache behavior

| Setting | Value |
| --- | --- |
| `PICKUP_XRAY_COLOR` | `Palette.TEXT` · `#efe3c8` |
| `BREAKABLE_XRAY_COLOR` | `Palette.GOLD` · `#c9a25e` |
| `OBJECT_ALPHA` | 0.70 rim alpha for both |
| `PICKUP_XRAY_CHECKER_ALPHA` | 0.50 |
| `BREAKABLE_XRAY_CHECKER_ALPHA` | 0.60 |
| Existing coverage and fade | 0.30 to enter, below 0.22 to leave, 0.15 s fade |

Static sprite occupancy is reused by texture, region and pose key through `Alpha.prepare`. Coverage results are keyed by target and blocker geometry. Structural submissions and affected pose changes recompute the relevant coverage. A fade adjusts retained uniforms and sprite alpha. Procedural subject regions reference the existing standing atlas storage. Object ink reuses the existing actor action masks and live body viewport atlas. New subjects can add consumers to that atlas, including on attack frames. There is no object-specific texture upload or readback path. Native allocation and throughput costs still need the real-time pass.

## Chosen defaults

- The probe resumes the checked-in seed-8 fight `04-s0-seed8-0--3_2-t5` from the fel-13 fixture inventory. It stages the subject at `(4, 2)`, the test blocker at `(5, 3)`, the hero at `(1, 4)` and relocates the original subject-tile Arc Thrall to `(4, 1)`. For the pillar cases, the walking Arc Thrall is parked at `(6, 2)`.
- The proof uses Ward Kite, Nail Bomb, six Embers, a 3-Health crate and an 8-damage Fire trap as fixture data. It tests the nine requested cases plus death-site Embers, trap art behind a pillar, and a destruction entry while a live crate is still present in the submitted state.
- The probe waits up to 600 frames to mount, allows 16 settle frames per case and 0.35 s for each focus state. The headless take uses 60 fixed presentation frames per second.
- The Arc Thrall uses its production movement pose between `(3, 3)` and `(7, 3)`. Each take has 128 frames, 16-frame holds and a capture every fourth frame. Crops use 12 px of padding and 3× nearest-neighbor scaling. Each arm times eight walks per subject. The frame statistics use nearest rank.
- The visual runner has a 180 s execution allowance for loading the game, 12 stills and 64 motion frames. The 1920×1080 still contract samples `[384, 216, 1152, 648]` with minimum luminance range 24 and standard deviation 4.

## TODO_DESIGN

None.

## Proof for the design owner

The windowed commands require the prepared cel-look output in both worktrees. They run at 1920×1080 and 100% UI scale. The worktree uses an existing saved fight, so the native proof has no inspection-fixture generation dependency.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-65 && sh tools/fel65/capture.sh ../release "/private/tmp/labyrinth_codex/fel65-windowed-$(date +%s)"
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-65 && sh tools/fel65/perf.sh ../release .
```

The capture folder gets `release/` and `branch/` with full-size stills and `visual.json` receipts, `*-pair.png`, `*-pair-3x.png`, and `{item,crate}_enemy-motion-strip.png`. Release is on the left of each pair. Timing output includes raw frame JSON, per-fight and aggregate p50/p99/p99.9/max per arm, and branch-minus-release deltas for each A/B, B/A, A/B pair.

## Headless commands

Run from `/Users/borgerding/workspace/Labyrinth.worktrees/fel-65`.

```sh
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id fel-65 --stream -- godot --headless --fixed-fps 60 --path ../release --script "$PWD/tools/fel65/probe.gd" -- --release
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id fel-65 --stream -- godot --headless --fixed-fps 60 --path . --script tools/fel65/probe.gd
python3 tools/godot_task_runner.py --task-id fel-65 --stream -- godot --headless --path . --script tools/fel02/focused.gd
FEL13_MODE=focused python3 tools/godot_task_runner.py --task-id fel-65 --stream -- godot --headless --path . --script tools/fel13/session.gd
FEL13_MODE=focused python3 tools/godot_task_runner.py --task-id fel-65 --stream -- godot --headless --path ../release --script tools/fel13/session.gd
python3 tools/godot_task_runner.py --task-id fel-65 --stream -- godot --headless --path . --script tools/rd02/focused_checks.gd
python3 tools/godot_task_runner.py --task-id fel-65 --stream -- godot --headless --path . --script tools/rd02/silhouette_proof.gd
python3 tools/godot_task_runner.py --task-id fel-65 --stream -- godot --headless --path ../release --script tools/rd02/silhouette_proof.gd
python3 tests/test_ui_identity_lint.py
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir /private/tmp/labyrinth_codex/fel65-python-default
```

The fel-63 regression reuses the verified production Noctyrax save at depth 24. To reproduce with fresh output, set `fel65_receipts` to a new writable directory.

```sh
mkdir "$fel65_receipts"
python3 tools/inspection_fixture.py --task-id fel-65 --run-id "fel-65-fel63-$(date +%s)" --manifest "$fel65_receipts/fixture.json" --scenario dragon --dragon-id noctyrax --dragon-depth 24 --dragon-case encounter --seed 159224
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id fel-65 --stream -- godot --headless --path ../release --script tools/fel63/probe.gd -- --manifest "$fel65_receipts/fixture.json" --out "$fel65_receipts/release" --baseline "$fel65_receipts/release.json" --release
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id fel-65 --stream -- godot --headless --path . --script tools/fel63/probe.gd -- --manifest "$fel65_receipts/fixture.json" --out "$fel65_receipts/branch" --baseline "$fel65_receipts/release.json"
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id fel-65 --stream -- godot --headless --path . --script tools/fel63/probe.gd -- --manifest "$fel65_receipts/fixture.json" --out "$fel65_receipts/branch-inputs" --baseline "$fel65_receipts/branch.json" --release
```

## Observed results

Headless Godot uses the dummy renderer. The fel-65 counts are board-space pixel centers inferred from retained draw inputs, occupancy and checker phase. The native stills provide framebuffer proof.

### Release

```text
FEL65 gear_enemy subject=equipment occluder=enemy hidden_px=809 art_px_shown=0 rim_px=135 checker_px=0 color=#efe3c8 PASS
FEL65 item_enemy subject=item occluder=enemy hidden_px=798 art_px_shown=0 rim_px=272 checker_px=0 color=#efe3c8 PASS
FEL65 embers_enemy subject=dropped_embers occluder=enemy hidden_px=751 art_px_shown=0 rim_px=261 checker_px=0 color=#efe3c8 PASS
FEL65 pickup_pillar subject=item occluder=pillar hidden_px=1443 art_px_shown=679 rim_px=552 checker_px=0 color=#efe3c8 PASS
FEL65 crate_enemy subject=wooden_crate occluder=enemy hidden_px=3534 art_px_shown=0 rim_px=0 checker_px=0 color=none PASS
FEL65 crate_pillar subject=wooden_crate occluder=pillar hidden_px=5938 art_px_shown=0 rim_px=0 checker_px=0 color=none PASS
FEL65 pickup_umbra subject=item occluder=enemy hidden_px=0 art_px_shown=0 rim_px=0 checker_px=0 color=none PASS
FEL65 trap_enemy subject=trap occluder=enemy hidden_px=2677 art_px_shown=0 rim_px=365 checker_px=0 color=#efe3c8 PASS
FEL65 crate_dead subject=wooden_crate occluder=enemy hidden_px=0 art_px_shown=0 rim_px=0 checker_px=0 color=none PASS
FEL65 death_site_enemy subject=death_site occluder=enemy hidden_px=751 art_px_shown=0 rim_px=261 checker_px=0 color=#efe3c8 PASS
FEL65 trap_pillar subject=trap occluder=pillar hidden_px=3689 art_px_shown=1776 rim_px=662 checker_px=0 color=#efe3c8 PASS
FEL65 crate_destroying subject=wooden_crate occluder=enemy hidden_px=3534 art_px_shown=0 rim_px=0 checker_px=0 color=none PASS
FEL65 WALK case=item_enemy frames=128 min=0.000 max=1.000 last=0.000 fade_step=true PASS
FEL65 WALK case=crate_enemy frames=128 min=0.000 max=0.000 last=0.000 fade_step=true PASS
FEL65 PASS cases=12
```

### Branch

```text
FEL65 gear_enemy subject=equipment occluder=enemy hidden_px=861 art_px_shown=0 rim_px=140 checker_px=432 color=#efe3c8 PASS
FEL65 item_enemy subject=item occluder=enemy hidden_px=845 art_px_shown=0 rim_px=281 checker_px=420 color=#efe3c8 PASS
FEL65 embers_enemy subject=dropped_embers occluder=enemy hidden_px=751 art_px_shown=0 rim_px=261 checker_px=377 color=#efe3c8 PASS
FEL65 pickup_pillar subject=item occluder=pillar hidden_px=1462 art_px_shown=0 rim_px=592 checker_px=731 color=#efe3c8 PASS
FEL65 crate_enemy subject=wooden_crate occluder=enemy hidden_px=3534 art_px_shown=0 rim_px=219 checker_px=1767 color=#c9a25e PASS
FEL65 RETIRE synchronous=true PASS
FEL65 crate_pillar subject=wooden_crate occluder=pillar hidden_px=5938 art_px_shown=0 rim_px=516 checker_px=2968 color=#c9a25e PASS
FEL65 FOCUS mouse=0.30 controller=0.30 unfocused=1.00 idle_masks_reused=true PASS
FEL65 pickup_umbra subject=item occluder=enemy hidden_px=0 art_px_shown=0 rim_px=0 checker_px=0 color=none PASS
FEL65 trap_enemy subject=trap occluder=enemy hidden_px=2677 art_px_shown=0 rim_px=365 checker_px=0 color=#efe3c8 PASS
FEL65 crate_dead subject=wooden_crate occluder=enemy hidden_px=0 art_px_shown=0 rim_px=0 checker_px=0 color=none PASS
FEL65 death_site_enemy subject=death_site occluder=enemy hidden_px=751 art_px_shown=0 rim_px=261 checker_px=377 color=#efe3c8 PASS
FEL65 trap_pillar subject=trap occluder=pillar hidden_px=3689 art_px_shown=1776 rim_px=662 checker_px=0 color=#efe3c8 PASS
FEL65 crate_destroying subject=wooden_crate occluder=enemy hidden_px=3534 art_px_shown=0 rim_px=0 checker_px=0 color=none PASS
FEL65 WALK case=item_enemy frames=128 min=0.000 max=0.889 last=0.000 fade_step=true PASS
FEL65 WALK case=crate_enemy frames=128 min=0.000 max=1.000 last=0.000 fade_step=true PASS
FEL65 PASS cases=12
```

### Noctyrax regression

```text
FEL63 COVER brazier=(3, 2) coverage=0.961084 on=true color=#ffb096 target=true
FEL63 COVER brazier=(5, 6) coverage=0.000000 on=false color=#ffe4a0 target=true
FEL63 TETHER end_to_silhouette_px=0.000
FEL63 STAGE hero=(3, 3) boss=(4, 3) pose={ "art": "noctyrax_cutout_v01", "facing": "rear", "mirrored": true, "clip": "idle", "phase": 0.22619047619048, "active": true, "travel_per_cycle": 0.0, "rig_count": 2, "texture_id": -9223371202339266331 } brazier=(3, 2) endpoint=(1020.737, 410.0153)
FEL63 INK rim_alpha=0.85 fill_alpha=0.75 front_bodies=2 unit_shader=true prop_texture=true PASS
FEL63 WALK frames=150 fade_in=true fade_out=true fade_step_matches=true
FEL63 DIFF first_frame=0
FEL63 UNCOVERED frames=56 diff=28 FAIL
FEL63 COST sync_usec_median=1834 release=2008
FEL63 STATE lit->threatened->unlit colors=#ffe4a0,#ffb096,#bbb4cd same_frame_as_plate=true PASS
FEL63 MASK reuse_across_states=true PASS
FEL65 FEL63_LEGACY frames=56 mismatches=0 added_gold_crate_draws=28 PASS
```

The production fel-63 probe compares the whole late layer on frames with uncovered braziers. Its two JSON witnesses have the same 56 frame keys. Comparing ordered legacy draw inputs by the shader fingerprints present on release gives zero differences. The 28 extra branch draws all use the new shader, the wooden crate texture and the approved gold with rim alpha 0.70.

### Focused checks

| Check | Observed result |
| --- | --- |
| fel-02 | `FEL02 FOCUSED PASS checks=137 failures=0` |
| fel-13 on release | `FEL13 FOCUSED PASS checks=50 failures=0` |
| fel-13 on fel-65 | `FEL13 FOCUSED FAIL checks=50 failures=1` · `FEL13 ASSERT death-site Embers use the pickup checker and rim` |
| rd-02 focused | `RD02 FOCUSED: PASS (5472 checks, 0 failures)` |
| rd-02 silhouette proof on both worktrees | `Parse Error: Cannot find member "OBJECT_ON"` and `Parse Error: Cannot find member "OBJECT_OFF"` |
| UI identity | `Ran 25 tests in 18.229s` · `OK` |
| Python default group | `SELECTED MODULES: 23 of 59` · `Ran 196 tests in 28.243s` · `OK` |
| Rules text lint within the default group | `PASS: Rules text lint (16 existing hits)` |
| Shell, JSON and whitespace validation | `sh -n`, `python3 -m json.tool` and `git diff --check` completed successfully |
| Crop geometry and timing report with controlled inputs | `FEL65 REPORT SMOKE PASS` |

Raw receipts are in `/private/tmp/labyrinth_codex/fel65-*.log`. The two Noctyrax parity inputs are `fel65-fel63-baseline.json` and `fel65-fel63-branch-inputs.json` in the same directory. Python shard receipts are under `fel65-python-default/`.

## Open issues

- Native captures and real-time performance pairs await the director's macOS window-server run. Capture paths above are planned outputs.
- The fel-13 assertion checks the retired art painter for death-site Embers. The new probe verifies those Embers in the white silhouette pass. The existing assertion was left in its owning test.
- The standalone rd-02 silhouette proof references removed constants on release as well as on fel-65. The focused rd-02 suites ran and emitted shutdown resource diagnostics.
- The fel-63 run emitted the existing `Missing icon texture: light` diagnostic on both revisions. Godot also emitted a macOS system CA diagnostic in headless launches. The Python default runner could not write its optional timing cache under read-only Git metadata.

## Round 1

### Native walk

The director's approved stills and partial walk are in `/private/tmp/labyrinth_codex/fel65-windowed-1796085613/`. The failed take ended with:

```text
FEL65 WALK case=item_enemy frames=128 min=0.000 max=0.889 last=0.000 fade_step=false FAIL
CAPTURE EXIT 1
```

The walk manually called `_advance_rims`, then used `set_process(false)` before yielding. A clock-driven board redraw can still reach `_request_render_layer_redraw` → `invalidate_pose` and call `set_process(true)`. Action-mask preparation can wake the node through `_wake_preparation` as well. If a wake reaches the node before its next process tick, `_process` applies the real delta on top of the manual step. The sampled frames also used a separate post-draw wait to read the image and another through `_frame`. In normal gameplay the process loop has a single `_advance_rims(delta)` call. The submission and redraw hooks update coverage or request a tick.

The capture disables node processing for the entire walk, beginning after the initial settle. Each native iteration advances the fade once at the existing `1/60` s interval, waits for one `frame_post_draw`, logs the rendered alpha, and reads back every fourth frame. The normal node mode is restored at the end. The probe keeps the original `delta / FADE_SECONDS + 0.00001` step limit. Native captures emit `FEL65 WALK_STEP case=<c> frame=<n> alpha=<a> delta=<s>` for all 128 frames per walk. The dry run deliberately invokes the preparation wake and checks that the node stays unable to process and the alpha holds until the next manual step. Perf mode keeps the normal processing path.

### Movement cost

The standing cache in `board_occlusion_silhouettes.gd` reuses each subject's standing footprint and shortlist of later props across actor-only submissions. For lifted loot it caches the shortlist over the approved bob range, then filters that shortlist against the same two current draw rectangles used in round 0. This preserves the visible outline and coverage gates. Stationary terrain and ground pickups reuse their exact standing rows. Structural, layout, visibility, prop and atlas changes invalidate the cache. Actor painter order is still read from the retained scene canvas.

| Work on a moving sample | What changes and when |
| --- | --- |
| Source registration | The existing positional invalidation still collects the ordered source descriptors and runs `Alpha.prepare`. The new object pass maps the current source index to its cached standing registration and refreshes the bobbed rect and opaque bounds for lifted items. Both dry-run branch walks saw one standing registration over 128 syncs. |
| Subject and prop occupancy | The existing texture and region cache supplies the item’s 24×24 bitmap from its 96×96 texture and the crate’s 38×47 bitmap from its 149×188 texture. Each reused one bitmap for the whole walk. The standing atlas reference stayed the same in each walk, at 350×350 for the item and 389×540 for the crate. |
| Actor occupancy and coverage | `_rim_bodies` checks the moving actor against nearby targets and requests the existing mask on a new submitted pose stamp. Each arm processed 97 action stamps per walk with a 128×128 occupancy grid. The item walk loaded the Arc Thrall's 64×64 front rest occupancy once on both arms. The crate walk had no rest-mask builds. `_object_coverage` evaluates the union against changed body geometry through the existing coverage cache. This can change within one tile. |
| Live mask and shader rows | When a subject is covered, the existing body atlas can take a 512×512 slot for the Arc Thrall, in a 514×514 viewport in these fixtures. It samples new live poses into that slot. A rim binds one body row of three `vec4` uniforms in these walks, and updates its alpha and any changed live transform. The release fixture had no late body-atlas slot for the moving actor during these samples. |

The first-round tail measurements remain the native baseline. This round measures cache reuse and dimensions headlessly. `perf.sh` is unchanged and the real-time latency delta remains for the director's rerun.

### Focused test change

The fel-13 death-site assertion now checks an active white rim, checker opacity and the board grid on the silhouette material. It also checks that no art entry exists. The other checks are unchanged.

```text
FEL13 ASSERT death-site Embers use the pickup checker and rim
FEL13 FOCUSED FAIL checks=50 failures=1
FEL13 FOCUSED PASS checks=50 failures=0
```

### Round 1 receipts

Release

```text
FEL65 DRY_WALK case=item_enemy frames=128 wake_blocked=true
FEL65 WALK_WORK case=item_enemy syncs=128 standing_registrations=0 rest_builds=1 action_builds=97 subject_texture=(96, 96) subject_mask=(24, 24) action_masks=[(128, 128)] body_slots=[] body_atlases=[] max_body_rows=0 PASS
FEL65 WALK_CACHE case=item_enemy subject_masks=1 standing_atlas=[(350, 350)] new_rest=["res://assets/units/arc_thrall_cutout/humanoid_v2/front/rest.png (64, 64)"]
FEL65 WALK case=item_enemy frames=128 min=0.000 max=1.000 last=0.000 fade_step=true PASS
FEL65 DRY_WALK case=crate_enemy frames=128 wake_blocked=true
FEL65 WALK_WORK case=crate_enemy syncs=128 standing_registrations=0 rest_builds=0 action_builds=97 subject_texture=(149, 188) subject_mask=(38, 47) action_masks=[(128, 128)] body_slots=[] body_atlases=[] max_body_rows=0 PASS
FEL65 WALK_CACHE case=crate_enemy subject_masks=1 standing_atlas=[(389, 540)] new_rest=[]
FEL65 WALK case=crate_enemy frames=128 min=0.000 max=0.000 last=0.000 fade_step=true PASS
FEL65 PASS cases=12
```

Branch

```text
FEL65 DRY_WALK case=item_enemy frames=128 wake_blocked=true
FEL65 WALK_WORK case=item_enemy syncs=128 standing_registrations=1 rest_builds=1 action_builds=97 subject_texture=(96, 96) subject_mask=(24, 24) action_masks=[(128, 128)] body_slots=[(512, 512)] body_atlases=[(514, 514)] max_body_rows=1 PASS
FEL65 WALK_CACHE case=item_enemy subject_masks=1 standing_atlas=[(350, 350)] new_rest=["res://assets/units/arc_thrall_cutout/humanoid_v2/front/rest.png (64, 64)"]
FEL65 WALK case=item_enemy frames=128 min=0.000 max=0.889 last=0.000 fade_step=true PASS
FEL65 DRY_WALK case=crate_enemy frames=128 wake_blocked=true
FEL65 WALK_WORK case=crate_enemy syncs=128 standing_registrations=1 rest_builds=0 action_builds=97 subject_texture=(149, 188) subject_mask=(38, 47) action_masks=[(128, 128)] body_slots=[(512, 512)] body_atlases=[(514, 514)] max_body_rows=1 PASS
FEL65 WALK_CACHE case=crate_enemy subject_masks=1 standing_atlas=[(389, 540)] new_rest=[]
FEL65 WALK case=crate_enemy frames=128 min=0.000 max=1.000 last=0.000 fade_step=true PASS
FEL65 PASS cases=12
```

| Check | Observed result |
| --- | --- |
| Paired capture dry run | `FEL65 CAPTURE DRY_RUN PASS output=/private/tmp/labyrinth_codex/fel65-r1-capture-dry-1796086463` |
| fel-02 | `FEL02 FOCUSED PASS checks=137 failures=0` |
| rd-02 focused | `RD02 FOCUSED: PASS (5472 checks, 0 failures)` |
| Standalone rd-02 silhouette | `Parse Error: Cannot find member "OBJECT_ON"` and `Parse Error: Cannot find member "OBJECT_OFF"`, also reproduced on release in the first round |
| fel-63 | `FEL63 INK rim_alpha=0.85 fill_alpha=0.75 front_bodies=2 unit_shader=true prop_texture=true PASS` · `FEL63 WALK frames=150 fade_in=true fade_out=true fade_step_matches=true` · `FEL63 UNCOVERED frames=56 diff=28 FAIL` |
| fel-63 legacy draw input comparison | `FEL65 FEL63_LEGACY frames=56 mismatches=0 added_gold_crate_draws=28 PASS` |
| UI identity | `Ran 25 tests in 5.950s` · `OK` |
| Python default | `SELECTED MODULES: 23 of 59` · `Ran 196 tests in 32.051s` · `OK` |
| Rules text lint within the default group | `PASS: Rules text lint (16 existing hits)` |

The unmodified fel-63 whole-layer comparison still counts the 28 new gold crate draws. Its ink, fade, colour transitions, and cache checks passed. Round 1 logs are `/private/tmp/labyrinth_codex/fel65-r1-*.log`. The dry-run output has one headless log per arm. Neither corrected native walk strip was captured in this sandbox.

### Round 1 commands

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-65 && sh tools/fel65/capture.sh ../release "/private/tmp/labyrinth_codex/fel65-windowed-$(date +%s)"
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-65 && sh tools/fel65/perf.sh ../release .
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-65 && sh tools/fel65/capture.sh ../release "/private/tmp/labyrinth_codex/fel65-r1-capture-dry-$(date +%s)" --dry-run
```

No new design values or `TODO_DESIGN` fields were needed. The walk diagnostic uses the existing 60 Hz proof step. The director's two-argument native capture command is unchanged.
