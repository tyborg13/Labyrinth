# fel-37 implementation and proof

## Result 2

Uncommitted on `codex/fel-37` at `59095a312`. The rest and clip corpus uses the approved appearance reference `de76d25b0`. The feature-off native timing control remains `beeec56ef`. This round ran the focused headless probes.

| Review requirement | Implementation |
| --- | --- |
| 1. Compatibility raster | Sprite quads and every mesh triangle use the same screen-space top-left inclusion rule. Shared edges evaluate from the same endpoint in both primitives. UV alpha sampling follows the effective node, inherited CanvasItem, or viewport filter. The action-coverage raster retains its existing sampling. |
| 2. Raster stamp | Each visible skinned polygon records the referenced bones, including hidden bones. Each distinct bone transform and rest pose is read once per source refresh. The shader uniform names and default textures are cached per shader layout, and current material overrides are read on refresh. Null materials take the ordinary fast path. |
| 3. Native gate | The gate scans runner logs recursively from the feature-off control, reference, candidate, and both census sides. It strips ANSI sequences before testing the line prefix. Native comparisons run after the gate. |
| 4. Retirement | The cache clears each shader binding before requesting retirement, including if the source viewport or rim has already disappeared. Eviction retains the output until its last tracked material switches. The compositor drains queued writes before retiring outputs, and RenderingDevice retains the physical resources through GPU completion. |
| 5. Stepped idle | Cache capacity comes from the shipped renderer's authored idle duration and its existing 10 Hz presentation step. The census measures distinct raster stamps for each combat unit, including all six dragons, and checks front, rear and mirrored stepped poses. |

### Files changed

- `scripts/board_occlusion_alpha.gd` for raster sampling and render-thread retirement.
- `scripts/board_occlusion_sources.gd` for raster stamps, material binding lifetime and phased cache sizing.
- `tools/fel37/{native.sh,census.sh,proof.py}` for the native log gate and comparison ordering.
- `tools/fel37/{revision2.gd,phases.gd,stamp_cost.gd}` and UID sidecars for the focused probes, plus this report.

### Headless witnesses

```text
FEL37 COMPAT_RASTER sprite_gap_open=true mesh_gap_open=true PASS
FEL37 COMPAT_FILTER fractional mismatches=0 PASS
FEL37 STAMP hidden_bone rebuilds=2 stale=0 PASS
FEL37 STAMP shader_param rebuilds=2 stale=0 PASS
FEL37 RETIRE queued_job stale_free=0 PASS
FEL37 RETIRE bound_rim stale_free=0 PASS
```

The shader-parameter witness analytically applies the test shader's opacity multiplier to an independent software mask. Its two rebuilds exercise the production stamp and scheduling path. The retirement witnesses cover an actual rim with a freed viewport and simulated render callbacks with a pending write, respectively.

```text
FEL37 PHASE_ROSTER units=45 stepped=19 longest=bile_bloomer max_cycle=28
FEL37 PHASES_SCOPE stock_stepped=0 exercised_stepped=28 other_builds_60f=164 warmup_frames=336
FEL37 PHASES max_cycle=28 retained=28 steady_builds_60f=0 PASS
```

The stock Vaeloryx encounter has three active continuous idle renderers and no stepped source. The proof adds Bile Bloomer, the largest shipped stepped cycle, to the depth-4 board as a debug-only mask consumer. Over the final 60 frames the stepped cache rebuilt zero masks and the continuously changing stock sources rebuilt 164. The unmodified encounter's ordinary count probe is recorded separately below.

```text
FEL37 COUNTS held_idle frames=60 atlas_updates=0 hole_mask_builds=0 shader_loop_max=0
FEL37 COUNTS melee_uncovered frames=30 atlas_updates=0 hole_mask_builds=47 shader_loop_max=0
FEL37 COUNTS behind_dragon frames=60 atlas_updates=60 hole_mask_builds=162 shader_loop_max=0
FEL37 COUNTS melee frames=30 atlas_updates=30 hole_mask_builds=76 shader_loop_max=0
FEL37 COUNTS lunge frames=30 atlas_updates=30 hole_mask_builds=77 shader_loop_max=0
FEL37 COUNTS vaeloryx_depth4 frames=60 atlas_updates=0 hole_mask_builds=159 shader_loop_max=0
```

The following matched headless CPU measurement includes the three distinct live raster inputs of visible rims, from the same saved encounter and 60 Hz probe. It times stamp collection and comparison after 30 warm-up frames.

```text
FEL37 STAMP_COST side=reviewed case=vaeloryx_depth4 frames=60 actors=3 avg_usec=1814.00 p50_usec=1917 p95_usec=2168
FEL37 STAMP_COST side=candidate case=vaeloryx_depth4 frames=60 actors=3 avg_usec=1870.98 p50_usec=1977 p95_usec=2161
```

### Appearance and regression checks

The fresh candidate rest outputs and the replayed clip masks compare source rasters and modeled rims. Native pixel proof remains pending.

```text
FEL36 OUTER_RIM unchanged=593971 changed=0
FEL36 UNCHANGED units=4 changed=0
FEL37 PIXELS takes=90 changed=0 scope=modeled_rest galleries=68
FEL37 CLIP_PIXELS frames=3960 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=4180 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=4480 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=5144 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=4674 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=5400 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=5446 changed=0 scope=modeled
```

All 33,284 clip frames matched. All 309 `FEL36 CLIP` lines reported `rim_px_in_holes=0`. The complete output is in `clip-replay.log` and the per-batch proof logs.

```text
FEL37 SHADER shader_loop_max=0 PASS
FEL37 PUSH_CONSTANTS shader_bytes=32 host_bytes=32 dispatch_sites=1 PASS
FEL37 TOPOLOGY exhaustive_3x3=512 seeded_13x17=500 changed=0
FEL37 EXTERIOR_WITNESS steps=4905 reference_budget=4096 kept=1 PASS
FEL37 BATCH deferred_alive=true reused=true PASS
FEL37 COMPAT_RASTER gap_open=true PASS
FEL37 BUDGET_WITNESS sample=(2,3) kept=true PASS
FEL37 STAMP undo_fade rebuilds=2 stale=0 PASS
FEL37 LIFETIME static_after_room=0 PASS
FEL37 BUDGET regions=3834 exhausted_samples=0 mismatches=0 PASS
FEL37 BUDGET_ORACLE_WITNESS exhausted_samples=4825 kept=true
```

The budget corpus compare used the pinned Result 1 rasters and masks. The fresh synthetic witness exercised the current classifier again.

```text
FEL37 VISIBILITY samples=50 changed=0
FEL35 MOTION clip_frames=240 live_frames=12 fade_frames=8 depth=1 self_excluded=1 moving_cover=pass death=pass PASS
FEL35 F33_PREVIEW hidden_before=0 after=0
FEL35 F33_HIT_REST lancer outline_restored=true frames=36
FEL35 F33_FADE texture_uploads_per_fade=0 -> 0
FEL35 F33_PROCEDURAL wrong_px=0
FEL35 F33_DARK_ORIGIN covered_outline_drawn=true
FEL35 F33_FOREGROUND_MOVING dots_on_front_body_px=0
FEL35 F33_HOVER_DIM alpha_floor=0.300 alpha_dots=0.300 equal=true
FEL35 R2_THROW blocker_order=paint rim_above_airborne=true dots_above_rim=true
FEL35 R2_LUNGE rise_on=true fall_off=true
FEL35 R2_DISSOLVE blocker_retired_at_frame=0 dissolve_start=0 checker_px_after=0 evidence=shader-count
FEL35 R2_AIM checker_alpha_equal=true
FEL35 R2_ATLAS held_pose_updates_per_120_frames=1
FEL35 R2_ATLAS_PADDING overlap=true binding=false
REG gear_stamp_changed=true zoom_changed_rect=true zoom_reused_stamp=true illusion_has_own_texture=true preview_has_team_rim=false
REG atlas_regions_2_sprites_3_builds=2
SAVE_QUIT start builds=21 connected=true
SAVE_QUIT title=true cache_alive=false callback_connected=false
ENEMY INTENT TOP EDGE PROBE: PASS
ERROR: Show-all proof should exercise an enemy health bar beneath another enemy's contextual intent layer
ERROR: Show-all proof should visibly expose the active intent control and shortcut
Ran 25 tests in 16.858s
OK
```

The compact intent probe passed. The show-all probe reproduced the two assertions recorded on the review's reference. Its renderer comparison remains open. The Save and Quit probe reached the title and detached the mask cache. The default Python group and full suites were outside this focused round.

### Native log-gate controls

```text
clean
FEL37 NATIVE_ERRORS side=base count=0 PASS
FEL37 NATIVE_ERRORS side=reference count=0 PASS
FEL37 NATIVE_ERRORS side=branch count=0 PASS
exit=0
metal-dispatch
FEL37 NATIVE_ERRORS side=base count=0 PASS
FEL37 NATIVE_ERRORS side=reference count=0 PASS
FEL37 NATIVE_ERRORS side=branch count=1 FAIL
exit=1
branch-render-error
FEL37 NATIVE_ERRORS side=base count=0 PASS
FEL37 NATIVE_ERRORS side=reference count=0 PASS
FEL37 NATIVE_ERRORS side=branch count=1 FAIL
exit=1
census-render-error
FEL37 NATIVE_ERRORS side=base count=0 PASS
FEL37 NATIVE_ERRORS side=reference count=1 FAIL
FEL37 NATIVE_ERRORS side=branch count=0 PASS
exit=1
timing-control-error
FEL37 NATIVE_ERRORS side=base count=1 FAIL
FEL37 NATIVE_ERRORS side=reference count=0 PASS
FEL37 NATIVE_ERRORS side=branch count=0 PASS
exit=1
colored-render-error
FEL37 NATIVE_ERRORS side=base count=0 PASS
FEL37 NATIVE_ERRORS side=reference count=0 PASS
FEL37 NATIVE_ERRORS side=branch count=1 FAIL
exit=1
```

All six cases used existing logs. The clean archive exited 0 and all five injections exited 1. The sandbox ran no windowed or native command in Result 2.

### Reproduction commands

Logs and generated proof outputs are under `/private/tmp/labyrinth_codex/fel-37/feedback2`. Use fresh output folders when replaying the list.

```bash
lab=/private/tmp/labyrinth_codex/fel-37
review=/private/tmp/labyrinth_codex/fel37-review2
previous=/private/tmp/labyrinth_codex/fel37-review-proof
out="$lab/feedback2"
fixture="$(python3 tools/fel36/native_media.py fixture "$lab/feedback1/native-full/fixture.log")"
r=(python3 tools/godot_task_runner.py --task-id fel-37 --stream -- godot --headless --fixed-fps 60)
"${r[@]}" --path . --script tools/fel37/revision2.gd
"${r[@]}" --path . --script tools/fel37/revision1.gd -- "$previous/budget-witness.png"
LABYRINTH_CEL_LOOK=all "${r[@]}" --path . --script tools/fel37/counts.gd -- "$fixture" 0
LABYRINTH_CEL_LOOK=all "${r[@]}" --path . --script tools/fel37/phases.gd -- "$fixture"
LABYRINTH_CEL_LOOK=all "${r[@]}" --path "$review/59095a312" --script "$PWD/tools/fel37/stamp_cost.gd" -- "$fixture" reviewed
LABYRINTH_CEL_LOOK=all "${r[@]}" --path . --script "$PWD/tools/fel37/stamp_cost.gd" -- "$fixture" candidate

mkdir -p "$out/rest"
ln -s "$lab/feedback1/headless/rest/base" "$out/rest/base"
LABYRINTH_CEL_LOOK=off "${r[@]}" --path . --script tools/fel36/pose_dump.gd -- "$out/rest/branch" rest
python3 tools/godot_task_runner.py --task-id fel-37 --stream -- godot --headless --path . --script tools/fel37/masks.gd -- "$out/rest/branch" rest
python3 tools/fel37/proof.py rest "$out/rest" tools/fel36/roster.json
FEL37_CLIP_REFERENCE="$lab/clip-proof" FEL37_CLIP_RASTERS="$lab/clip-final" \
  tools/fel37/headless.sh ../p6bis "$out/clip-replay" --clips
python3 tools/fel37/proof.py shader
python3 tools/fel37/proof.py topology "$lab/../fel-36/final/clips-e/noctyrax/front/eclipse/0018.png"
python3 tools/fel37/budget.py compare "$lab/feedback1/budget-regions" "$previous/budget-witness.png"

for script in tools/fel35/motion.gd tools/fel35/review.gd tools/fel35/review_2.gd tests/enemy_intent_top_edge_probe.gd; do
  "${r[@]}" --path . --script "$script"
done
LABYRINTH_INTENT_PROBE_STATE=show_all "${r[@]}" --path . --script tests/enemy_intent_top_edge_probe.gd
"${r[@]}" --path . --script "$previous/visibility.gd"
"${r[@]}" --path . --script "$previous/registration.gd"
"${r[@]}" --path . --script "$previous/save_quit.gd" -- "$fixture"
python3 tests/test_ui_identity_lint.py
for case in clean metal-dispatch branch-render-error census-render-error timing-control-error colored-render-error; do
  python3 tools/fel37/proof.py native-errors "$review/gate-injection/$case"
done
```

### Proof for the design owner

Run the short comparison first. It saves paired stills and 3× crops under `result2-native-short/comparison`, then reports `FEL37 NATIVE_PIXELS takes=5 changed=<n>`. The full launcher includes all gallery and census takes and compares frame timing with the feature-off control.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-37
proof=/private/tmp/labyrinth_codex/fel-37
FEL37_REFERENCE_WORKTREE=../p6bis tools/fel37/native.sh ../release "$proof/result2-native-short" --short
FEL37_REFERENCE_WORKTREE=../p6bis tools/fel37/native.sh ../release "$proof/result2-native-full"
```

### Chosen defaults and open issues

- The stamp benchmark warms for 30 frames and measures 60 frames at 60 Hz. The stepped proof warms for two shipped idle cycles and measures the following 60 frames.
- The focused compatibility and lifecycle tests use the review's ring, mesh and viewport fixtures. No `TODO_DESIGN` placeholders are needed.
- Native Metal dispatch, real-renderer pixel parity, compatibility renderer parity, and native frame timing remain open. The isolated CPU stamp numbers do not measure full frame cost.

## Result 1

The review fixes are uncommitted on `codex/fel-37`, based on `96c256572`. The appearance reference is `de76d25b0` and the feature-off timing control is `beeec56ef`.

| Review requirement | Change |
| --- | --- |
| 1. Metal push constants | The shader ends its block with an explicit 32-bit field at offset 28. The host initializes and reuses a 32-byte block. The single guarded submission path supplies the entire block on all compute stages. The native launcher scans both sides' runner logs, including their census logs, and exits nonzero on engine errors. |
| 2. Undo Move opacity | The mask uses the private viewport's raster inputs. The stamp includes node and part opacity, visibility, transforms, texture and region state, flips, and skinned geometry. A stable source is sampled once for all its rims per frame. |
| 3. Exhaustion | The build labels four-connected open spans and records each enclosed component's boundary length. A conservative bound certifies short walks. Ambiguous texels run the original charged steps during the mask build and retain the rim when the budget expires. |
| 4. Compatibility seam | The software path paints each sprite quad once under the screen-space top-left fill rule. The alpha at a shared diagonal enters the blend once. |
| 5. Static mask lifetime | The cache retains at most 64 static masks, ordered by last use. It retires masks for textures with no visible rim consumer and clears static masks on room changes and when the board leaves combat framing. |
| Mask hot path | Pose collection uses reusable comparison buffers. Draw jobs, queue slots and push constants reuse storage after warm-up. Cache misses can allocate retained state, and the compatibility backend can allocate when a changed raster needs a new CPU mask. |

### Files changed in Result 1

- `scripts/board_occlusion_alpha.gd` contains the compute layout, budget classifier, compatibility raster and dispatch buffers.
- `scripts/board_occlusion_sources.gd` contains the raster-input tracker, mask cache and renderer scheduling.
- `scripts/board_occlusion_silhouettes.gd` retires static masks at the scene boundaries.
- `tools/fel37/{budget.py,regions.gd,regions.gd.uid,masks.gd,revision1.gd,revision1.gd.uid}` contain the budget census, mask dumps and focused witnesses.
- `tools/fel37/{census.sh,encounter.gd,headless.sh,native.sh,proof.py,short_roster.json,result.md}` contain the native gate, five-take dry run and comparisons, and this evidence.

### Evidence and commands

Logs and generated inputs are under `/private/tmp/labyrinth_codex/fel-37/feedback1`.

```text
FEL37 SHADER shader_loop_max=0 PASS
FEL37 PUSH_CONSTANTS shader_bytes=32 host_bytes=32 dispatch_sites=1 PASS
FEL37 BATCH deferred_alive=true reused=true PASS
FEL37 COMPAT_RASTER gap_open=true PASS
FEL37 BUDGET_WITNESS sample=(2,3) kept=true PASS
FEL37 STAMP undo_fade rebuilds=2 stale=0 PASS
FEL37 LIFETIME static_after_room=0 PASS
FEL37 TOPOLOGY exhaustive_3x3=512 seeded_13x17=500 changed=0
FEL37 EXTERIOR_WITNESS steps=4905 reference_budget=4096 kept=1 PASS
FEL37 COUNTS held_idle frames=60 atlas_updates=0 hole_mask_builds=0 shader_loop_max=0
FEL37 CPU held_idle rim_syncs=0 action_rasters=0
FEL37 COUNTS melee_uncovered frames=30 atlas_updates=0 hole_mask_builds=47 shader_loop_max=0
FEL37 CPU melee_uncovered rim_syncs=30 action_rasters=0
FEL37 COUNTS behind_dragon frames=60 atlas_updates=60 hole_mask_builds=162 shader_loop_max=0
FEL37 CPU behind_dragon rim_syncs=0 action_rasters=0
FEL37 COUNTS melee frames=30 atlas_updates=30 hole_mask_builds=76 shader_loop_max=0
FEL37 CPU melee rim_syncs=30 action_rasters=30
FEL37 COUNTS lunge frames=30 atlas_updates=30 hole_mask_builds=77 shader_loop_max=0
FEL37 CPU lunge rim_syncs=30 action_rasters=30
FEL37 COUNTS vaeloryx_depth4 frames=60 atlas_updates=0 hole_mask_builds=159 shader_loop_max=0
FEL37 CPU vaeloryx_depth4 rim_syncs=0 action_rasters=0
```

The static witness verified that the 65th atlas frame evicted the least recently used frame, that the 64 successive textures retired as their rim changed sources, and that the room transition left no cache entries.

The rest comparison used fresh software body rasters from both revisions. It matched all 68 approved gallery views and the complete 90-view rest catalog under the reference walk. The clip replay reuses the previous paired body-raster corpus. It runs the revised classifier on the candidate inputs and checks every pose against the pinned reference.

<details>
<summary>All rest hole lines</summary>

```text
FEL36 HOLES acolyte front rest holes=1 rim_px_in_holes before=0 after=0
FEL36 HOLES arc_thrall rear rest holes=1 rim_px_in_holes before=0 after=0
FEL36 HOLES ash_hound front rest holes=5 rim_px_in_holes before=22 after=0
FEL36 HOLES ash_hound rear rest holes=5 rim_px_in_holes before=4 after=0
FEL36 HOLES ashen_reaver front rest holes=1 rim_px_in_holes before=33 after=0
FEL36 HOLES ashen_reaver rear rest holes=1 rim_px_in_holes before=0 after=0
FEL36 HOLES bell_tender front rest holes=3 rim_px_in_holes before=73 after=0
FEL36 HOLES bell_tender rear rest holes=6 rim_px_in_holes before=52 after=0
FEL36 HOLES bile_bloomer rear rest holes=2 rim_px_in_holes before=8 after=0
FEL36 HOLES briar_weaver front rest holes=5 rim_px_in_holes before=11 after=0
FEL36 HOLES briar_weaver rear rest holes=5 rim_px_in_holes before=4 after=0
FEL36 HOLES chainbound_gaoler front rest holes=5 rim_px_in_holes before=19 after=0
FEL36 HOLES chainbound_gaoler rear rest holes=5 rim_px_in_holes before=33 after=0
FEL36 HOLES cinder_droplet front rest holes=13 rim_px_in_holes before=10 after=0
FEL36 HOLES cinder_droplet rear rest holes=10 rim_px_in_holes before=3 after=0
FEL36 HOLES cinder_ooze rear rest holes=1 rim_px_in_holes before=4 after=0
FEL36 HOLES craghide front rest holes=3 rim_px_in_holes before=5 after=0
FEL36 HOLES ember_hoarder front rest holes=6 rim_px_in_holes before=41 after=0
FEL36 HOLES ember_hoarder rear rest holes=2 rim_px_in_holes before=111 after=0
FEL36 HOLES ember_tick front rest holes=6 rim_px_in_holes before=41 after=0
FEL36 HOLES ember_tick rear rest holes=2 rim_px_in_holes before=111 after=0
FEL36 HOLES frostglass_lancer front rest holes=2 rim_px_in_holes before=391 after=0
FEL36 HOLES frostglass_lancer rear rest holes=1 rim_px_in_holes before=173 after=0
FEL36 HOLES gale_herald rear rest holes=10 rim_px_in_holes before=79 after=0
FEL36 HOLES gallows_roc front rest holes=6 rim_px_in_holes before=9 after=0
FEL36 HOLES gallows_roc rear rest holes=10 rim_px_in_holes before=13 after=0
FEL36 HOLES glacial_mirror rear rest holes=5 rim_px_in_holes before=5 after=0
FEL36 HOLES gloam_stalker front rest holes=2 rim_px_in_holes before=111 after=0
FEL36 HOLES gloam_stalker rear rest holes=1 rim_px_in_holes before=15 after=0
FEL36 HOLES grave_surgeon front rest holes=2 rim_px_in_holes before=103 after=0
FEL36 HOLES grave_surgeon rear rest holes=2 rim_px_in_holes before=29 after=0
FEL36 HOLES gust_shrike rear rest holes=1 rim_px_in_holes before=7 after=0
FEL36 HOLES harrier rear rest holes=25 rim_px_in_holes before=115 after=0
FEL36 HOLES hoarfrost_seer front rest holes=8 rim_px_in_holes before=181 after=0
FEL36 HOLES hoarfrost_seer rear rest holes=10 rim_px_in_holes before=242 after=0
FEL36 HOLES hollow_mimic front rest holes=4 rim_px_in_holes before=250 after=0
FEL36 HOLES hollow_mimic rear rest holes=6 rim_px_in_holes before=185 after=0
FEL36 HOLES iskaldra front rest holes=6 rim_px_in_holes before=471 after=0
FEL36 HOLES iskaldra rear rest holes=1 rim_px_in_holes before=259 after=0
FEL36 HOLES last_lamplighter front rest holes=3 rim_px_in_holes before=161 after=0
FEL36 HOLES last_lamplighter rear rest holes=5 rim_px_in_holes before=178 after=0
FEL36 HOLES noctyrax front rest holes=7 rim_px_in_holes before=2718 after=0
FEL36 HOLES noctyrax rear rest holes=22 rim_px_in_holes before=5522 after=0
FEL36 HOLES player front rest holes=7 rim_px_in_holes before=16 after=0
FEL36 HOLES player rear rest holes=1 rim_px_in_holes before=1 after=0
FEL36 HOLES rime_spitter rear rest holes=1 rim_px_in_holes before=1 after=0
FEL36 HOLES rime_whelp front rest holes=1 rim_px_in_holes before=1 after=0
FEL36 HOLES rime_whelp rear rest holes=2 rim_px_in_holes before=18 after=0
FEL36 HOLES rimejaw front rest holes=1 rim_px_in_holes before=253 after=0
FEL36 HOLES rimejaw rear rest holes=5 rim_px_in_holes before=122 after=0
FEL36 HOLES roc_fledgling front rest holes=6 rim_px_in_holes before=5 after=0
FEL36 HOLES roc_fledgling rear rest holes=6 rim_px_in_holes before=3 after=0
FEL36 HOLES slag_mortar front rest holes=2 rim_px_in_holes before=148 after=0
FEL36 HOLES stoneback_mite rear rest holes=2 rim_px_in_holes before=2 after=0
FEL36 HOLES storm_cantor front rest holes=6 rim_px_in_holes before=501 after=0
FEL36 HOLES storm_cantor rear rest holes=6 rim_px_in_holes before=121 after=0
FEL36 HOLES tharokh front rest holes=7 rim_px_in_holes before=966 after=0
FEL36 HOLES tharokh rear rest holes=8 rim_px_in_holes before=3078 after=0
FEL36 HOLES vaeloryx front rest holes=22 rim_px_in_holes before=4162 after=0
FEL36 HOLES vaeloryx rear rest holes=56 rim_px_in_holes before=1470 after=0
FEL36 HOLES veilbound_acolyte rear rest holes=2 rim_px_in_holes before=2 after=0
FEL36 HOLES vyraketh front rest holes=18 rim_px_in_holes before=1551 after=0
FEL36 HOLES vyraketh rear rest holes=5 rim_px_in_holes before=19 after=0
FEL36 HOLES warden rear rest holes=3 rim_px_in_holes before=14 after=0
FEL36 HOLES wick_shade front rest holes=6 rim_px_in_holes before=230 after=0
FEL36 HOLES wick_shade rear rest holes=3 rim_px_in_holes before=6 after=0
FEL36 HOLES zekarion front rest holes=54 rim_px_in_holes before=2718 after=0
FEL36 HOLES zekarion rear rest holes=46 rim_px_in_holes before=2561 after=0
```

</details>

```text
FEL36 OUTER_RIM unchanged=593971 changed=0
FEL36 UNCHANGED units=4 changed=0
FEL37 PIXELS takes=90 changed=0 scope=modeled_rest galleries=68
```

All 33,284 clip frames matched with the revised software masks. All 309 clip result lines reported zero rim pixels in holes.

```text
FEL37 CLIP_PIXELS frames=4674 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=4180 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=4480 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=5144 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=5400 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=5446 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=3960 changed=0 scope=modeled
```

<details>
<summary>All clip result lines</summary>

```text
FEL36 CLIP acolyte death frames=122 rim_px_in_holes=0
FEL36 CLIP acolyte dust_bolt frames=146 rim_px_in_holes=0
FEL36 CLIP acolyte hit frames=62 rim_px_in_holes=0
FEL36 CLIP acolyte idle frames=218 rim_px_in_holes=0
FEL36 CLIP acolyte siphon frames=146 rim_px_in_holes=0
FEL36 CLIP acolyte walk frames=60 rim_px_in_holes=0
FEL36 CLIP arc_thrall death frames=182 rim_px_in_holes=0
FEL36 CLIP arc_thrall hit frames=62 rim_px_in_holes=0
FEL36 CLIP arc_thrall idle frames=104 rim_px_in_holes=0
FEL36 CLIP arc_thrall jab frames=86 rim_px_in_holes=0
FEL36 CLIP arc_thrall move frames=62 rim_px_in_holes=0
FEL36 CLIP arc_thrall tether frames=146 rim_px_in_holes=0
FEL36 CLIP ash_hound brace frames=74 rim_px_in_holes=0
FEL36 CLIP ash_hound cast frames=74 rim_px_in_holes=0
FEL36 CLIP ash_hound death frames=122 rim_px_in_holes=0
FEL36 CLIP ash_hound hit frames=62 rim_px_in_holes=0
FEL36 CLIP ash_hound idle frames=194 rim_px_in_holes=0
FEL36 CLIP ash_hound strike frames=74 rim_px_in_holes=0
FEL36 CLIP ash_hound walk frames=38 rim_px_in_holes=0
FEL36 CLIP ashen_reaver challenge frames=182 rim_px_in_holes=0
FEL36 CLIP ashen_reaver death frames=194 rim_px_in_holes=0
FEL36 CLIP ashen_reaver fall frames=158 rim_px_in_holes=0
FEL36 CLIP ashen_reaver hit frames=62 rim_px_in_holes=0
FEL36 CLIP ashen_reaver idle frames=104 rim_px_in_holes=0
FEL36 CLIP ashen_reaver move frames=42 rim_px_in_holes=0
FEL36 CLIP ashen_reaver rake frames=122 rim_px_in_holes=0
FEL36 CLIP ashen_reaver sweep frames=116 rim_px_in_holes=0
FEL36 CLIP bell_tender brace frames=74 rim_px_in_holes=0
FEL36 CLIP bell_tender cast frames=74 rim_px_in_holes=0
FEL36 CLIP bell_tender death frames=122 rim_px_in_holes=0
FEL36 CLIP bell_tender hit frames=62 rim_px_in_holes=0
FEL36 CLIP bell_tender idle frames=194 rim_px_in_holes=0
FEL36 CLIP bell_tender strike frames=74 rim_px_in_holes=0
FEL36 CLIP bell_tender walk frames=38 rim_px_in_holes=0
FEL36 CLIP bile_bloomer burst frames=122 rim_px_in_holes=0
FEL36 CLIP bile_bloomer death frames=158 rim_px_in_holes=0
FEL36 CLIP bile_bloomer hit frames=74 rim_px_in_holes=0
FEL36 CLIP bile_bloomer idle frames=338 rim_px_in_holes=0
FEL36 CLIP bile_bloomer move frames=110 rim_px_in_holes=0
FEL36 CLIP bile_bloomer shell frames=122 rim_px_in_holes=0
FEL36 CLIP bile_bloomer shot frames=98 rim_px_in_holes=0
FEL36 CLIP briar_weaver death frames=182 rim_px_in_holes=0
FEL36 CLIP briar_weaver hit frames=62 rim_px_in_holes=0
FEL36 CLIP briar_weaver idle frames=104 rim_px_in_holes=0
FEL36 CLIP briar_weaver lash frames=92 rim_px_in_holes=0
FEL36 CLIP briar_weaver mend frames=122 rim_px_in_holes=0
FEL36 CLIP briar_weaver move frames=52 rim_px_in_holes=0
FEL36 CLIP briar_weaver thornwall frames=134 rim_px_in_holes=0
FEL36 CLIP chainbound_gaoler death frames=194 rim_px_in_holes=0
FEL36 CLIP chainbound_gaoler guard frames=110 rim_px_in_holes=0
FEL36 CLIP chainbound_gaoler hit frames=62 rim_px_in_holes=0
FEL36 CLIP chainbound_gaoler idle frames=104 rim_px_in_holes=0
FEL36 CLIP chainbound_gaoler move frames=42 rim_px_in_holes=0
FEL36 CLIP chainbound_gaoler pin frames=98 rim_px_in_holes=0
FEL36 CLIP chainbound_gaoler press frames=104 rim_px_in_holes=0
FEL36 CLIP chainbound_gaoler reel frames=134 rim_px_in_holes=0
FEL36 CLIP cinder_droplet attack frames=74 rim_px_in_holes=0
FEL36 CLIP cinder_droplet death frames=122 rim_px_in_holes=0
FEL36 CLIP cinder_droplet hit frames=62 rim_px_in_holes=0
FEL36 CLIP cinder_droplet idle frames=182 rim_px_in_holes=0
FEL36 CLIP cinder_droplet retreat frames=74 rim_px_in_holes=0
FEL36 CLIP cinder_droplet walk frames=36 rim_px_in_holes=0
FEL36 CLIP cinder_ooze attack frames=86 rim_px_in_holes=0
FEL36 CLIP cinder_ooze bloom frames=98 rim_px_in_holes=0
FEL36 CLIP cinder_ooze death frames=122 rim_px_in_holes=0
FEL36 CLIP cinder_ooze hit frames=62 rim_px_in_holes=0
FEL36 CLIP cinder_ooze idle frames=218 rim_px_in_holes=0
FEL36 CLIP cinder_ooze walk frames=48 rim_px_in_holes=0
FEL36 CLIP craghide brace frames=74 rim_px_in_holes=0
FEL36 CLIP craghide cast frames=74 rim_px_in_holes=0
FEL36 CLIP craghide challenge frames=182 rim_px_in_holes=0
FEL36 CLIP craghide death frames=122 rim_px_in_holes=0
FEL36 CLIP craghide hit frames=62 rim_px_in_holes=0
FEL36 CLIP craghide idle frames=194 rim_px_in_holes=0
FEL36 CLIP craghide strike frames=74 rim_px_in_holes=0
FEL36 CLIP craghide walk frames=42 rim_px_in_holes=0
FEL36 CLIP ember_hoarder bite frames=74 rim_px_in_holes=0
FEL36 CLIP ember_hoarder death frames=110 rim_px_in_holes=0
FEL36 CLIP ember_hoarder hit frames=62 rim_px_in_holes=0
FEL36 CLIP ember_hoarder idle frames=134 rim_px_in_holes=0
FEL36 CLIP ember_hoarder kindle frames=110 rim_px_in_holes=0
FEL36 CLIP ember_hoarder move frames=86 rim_px_in_holes=0
FEL36 CLIP ember_tick bite frames=74 rim_px_in_holes=0
FEL36 CLIP ember_tick death frames=110 rim_px_in_holes=0
FEL36 CLIP ember_tick hit frames=62 rim_px_in_holes=0
FEL36 CLIP ember_tick idle frames=134 rim_px_in_holes=0
FEL36 CLIP ember_tick kindle frames=110 rim_px_in_holes=0
FEL36 CLIP ember_tick move frames=86 rim_px_in_holes=0
FEL36 CLIP frostglass_lancer cast frames=116 rim_px_in_holes=0
FEL36 CLIP frostglass_lancer death frames=194 rim_px_in_holes=0
FEL36 CLIP frostglass_lancer guard frames=110 rim_px_in_holes=0
FEL36 CLIP frostglass_lancer hit frames=62 rim_px_in_holes=0
FEL36 CLIP frostglass_lancer idle frames=104 rim_px_in_holes=0
FEL36 CLIP frostglass_lancer jab frames=74 rim_px_in_holes=0
FEL36 CLIP frostglass_lancer lunge frames=134 rim_px_in_holes=0
FEL36 CLIP frostglass_lancer move frames=42 rim_px_in_holes=0
FEL36 CLIP frostglass_lancer pin frames=146 rim_px_in_holes=0
FEL36 CLIP gale_herald call_the_wind frames=146 rim_px_in_holes=0
FEL36 CLIP gale_herald death frames=182 rim_px_in_holes=0
FEL36 CLIP gale_herald gust_bolt frames=98 rim_px_in_holes=0
FEL36 CLIP gale_herald hit frames=62 rim_px_in_holes=0
FEL36 CLIP gale_herald idle frames=104 rim_px_in_holes=0
FEL36 CLIP gale_herald move frames=62 rim_px_in_holes=0
FEL36 CLIP gale_herald still_air frames=110 rim_px_in_holes=0
FEL36 CLIP gallows_roc brace frames=74 rim_px_in_holes=0
FEL36 CLIP gallows_roc cast frames=74 rim_px_in_holes=0
FEL36 CLIP gallows_roc challenge frames=182 rim_px_in_holes=0
FEL36 CLIP gallows_roc death frames=122 rim_px_in_holes=0
FEL36 CLIP gallows_roc hit frames=62 rim_px_in_holes=0
FEL36 CLIP gallows_roc idle frames=194 rim_px_in_holes=0
FEL36 CLIP gallows_roc strike frames=74 rim_px_in_holes=0
FEL36 CLIP gallows_roc walk frames=42 rim_px_in_holes=0
FEL36 CLIP glacial_mirror death frames=182 rim_px_in_holes=0
FEL36 CLIP glacial_mirror guard frames=110 rim_px_in_holes=0
FEL36 CLIP glacial_mirror hit frames=62 rim_px_in_holes=0
FEL36 CLIP glacial_mirror idle frames=104 rim_px_in_holes=0
FEL36 CLIP glacial_mirror move frames=62 rim_px_in_holes=0
FEL36 CLIP glacial_mirror refraction frames=134 rim_px_in_holes=0
FEL36 CLIP gloam_stalker ambush frames=86 rim_px_in_holes=0
FEL36 CLIP gloam_stalker death frames=170 rim_px_in_holes=0
FEL36 CLIP gloam_stalker fade frames=98 rim_px_in_holes=0
FEL36 CLIP gloam_stalker hit frames=62 rim_px_in_holes=0
FEL36 CLIP gloam_stalker idle frames=104 rim_px_in_holes=0
FEL36 CLIP gloam_stalker move frames=62 rim_px_in_holes=0
FEL36 CLIP gloam_stalker slash frames=98 rim_px_in_holes=0
FEL36 CLIP grave_surgeon attack frames=86 rim_px_in_holes=0
FEL36 CLIP grave_surgeon death frames=122 rim_px_in_holes=0
FEL36 CLIP grave_surgeon hit frames=62 rim_px_in_holes=0
FEL36 CLIP grave_surgeon idle frames=218 rim_px_in_holes=0
FEL36 CLIP grave_surgeon treat frames=86 rim_px_in_holes=0
FEL36 CLIP grave_surgeon walk frames=56 rim_px_in_holes=0
FEL36 CLIP grave_surgeon ward frames=86 rim_px_in_holes=0
FEL36 CLIP gust_shrike death frames=122 rim_px_in_holes=0
FEL36 CLIP gust_shrike dive frames=122 rim_px_in_holes=0
FEL36 CLIP gust_shrike hit frames=122 rim_px_in_holes=0
FEL36 CLIP gust_shrike hover frames=122 rim_px_in_holes=0
FEL36 CLIP gust_shrike idle frames=290 rim_px_in_holes=0
FEL36 CLIP gust_shrike move frames=122 rim_px_in_holes=0
FEL36 CLIP gust_shrike talon_rake frames=122 rim_px_in_holes=0
FEL36 CLIP harrier attack frames=80 rim_px_in_holes=0
FEL36 CLIP harrier cast frames=80 rim_px_in_holes=0
FEL36 CLIP harrier death frames=122 rim_px_in_holes=0
FEL36 CLIP harrier hit frames=62 rim_px_in_holes=0
FEL36 CLIP harrier idle frames=176 rim_px_in_holes=0
FEL36 CLIP harrier retreat frames=80 rim_px_in_holes=0
FEL36 CLIP harrier walk frames=48 rim_px_in_holes=0
FEL36 CLIP hoarfrost_seer bolt frames=104 rim_px_in_holes=0
FEL36 CLIP hoarfrost_seer death frames=206 rim_px_in_holes=0
FEL36 CLIP hoarfrost_seer hit frames=62 rim_px_in_holes=0
FEL36 CLIP hoarfrost_seer idle frames=104 rim_px_in_holes=0
FEL36 CLIP hoarfrost_seer land frames=98 rim_px_in_holes=0
FEL36 CLIP hoarfrost_seer mark frames=158 rim_px_in_holes=0
FEL36 CLIP hoarfrost_seer move frames=42 rim_px_in_holes=0
FEL36 CLIP hoarfrost_seer ward frames=110 rim_px_in_holes=0
FEL36 CLIP hollow_mimic block frames=98 rim_px_in_holes=0
FEL36 CLIP hollow_mimic bolt frames=98 rim_px_in_holes=0
FEL36 CLIP hollow_mimic death frames=170 rim_px_in_holes=0
FEL36 CLIP hollow_mimic hit frames=62 rim_px_in_holes=0
FEL36 CLIP hollow_mimic idle frames=104 rim_px_in_holes=0
FEL36 CLIP hollow_mimic mirror frames=110 rim_px_in_holes=0
FEL36 CLIP hollow_mimic move frames=98 rim_px_in_holes=0
FEL36 CLIP iskaldra death frames=122 rim_px_in_holes=0
FEL36 CLIP iskaldra hit frames=62 rim_px_in_holes=0
FEL36 CLIP iskaldra idle frames=242 rim_px_in_holes=0
FEL36 CLIP iskaldra lance frames=122 rim_px_in_holes=0
FEL36 CLIP iskaldra mantle frames=122 rim_px_in_holes=0
FEL36 CLIP iskaldra roar frames=122 rim_px_in_holes=0
FEL36 CLIP iskaldra storm frames=122 rim_px_in_holes=0
FEL36 CLIP iskaldra talon frames=122 rim_px_in_holes=0
FEL36 CLIP iskaldra walk frames=98 rim_px_in_holes=0
FEL36 CLIP last_lamplighter challenge frames=182 rim_px_in_holes=0
FEL36 CLIP last_lamplighter death frames=194 rim_px_in_holes=0
FEL36 CLIP last_lamplighter hit frames=62 rim_px_in_holes=0
FEL36 CLIP last_lamplighter idle frames=104 rim_px_in_holes=0
FEL36 CLIP last_lamplighter last_procession frames=134 rim_px_in_holes=0
FEL36 CLIP last_lamplighter mourning_hook frames=110 rim_px_in_holes=0
FEL36 CLIP last_lamplighter move frames=42 rim_px_in_holes=0
FEL36 CLIP last_lamplighter snuff frames=110 rim_px_in_holes=0
FEL36 CLIP noctyrax breath frames=122 rim_px_in_holes=0
FEL36 CLIP noctyrax claw frames=122 rim_px_in_holes=0
FEL36 CLIP noctyrax coil frames=122 rim_px_in_holes=0
FEL36 CLIP noctyrax death frames=122 rim_px_in_holes=0
FEL36 CLIP noctyrax eclipse frames=122 rim_px_in_holes=0
FEL36 CLIP noctyrax hit frames=62 rim_px_in_holes=0
FEL36 CLIP noctyrax idle frames=290 rim_px_in_holes=0
FEL36 CLIP noctyrax roar frames=122 rim_px_in_holes=0
FEL36 CLIP noctyrax walk frames=84 rim_px_in_holes=0
FEL36 CLIP player attack frames=162 rim_px_in_holes=0
FEL36 CLIP player attack_heavy frames=90 rim_px_in_holes=0
FEL36 CLIP player attack_lash frames=60 rim_px_in_holes=0
FEL36 CLIP player attack_stab frames=50 rim_px_in_holes=0
FEL36 CLIP player attack_thrust frames=70 rim_px_in_holes=0
FEL36 CLIP player block frames=52 rim_px_in_holes=0
FEL36 CLIP player block_shield frames=52 rim_px_in_holes=0
FEL36 CLIP player cast frames=114 rim_px_in_holes=0
FEL36 CLIP player death frames=84 rim_px_in_holes=0
FEL36 CLIP player hit frames=52 rim_px_in_holes=0
FEL36 CLIP player idle frames=104 rim_px_in_holes=0
FEL36 CLIP player shoot frames=74 rim_px_in_holes=0
FEL36 CLIP player shoot_bow frames=74 rim_px_in_holes=0
FEL36 CLIP player shoot_repeater frames=74 rim_px_in_holes=0
FEL36 CLIP player walk frames=82 rim_px_in_holes=0
FEL36 CLIP rime_spitter brace frames=74 rim_px_in_holes=0
FEL36 CLIP rime_spitter cast frames=74 rim_px_in_holes=0
FEL36 CLIP rime_spitter death frames=122 rim_px_in_holes=0
FEL36 CLIP rime_spitter hit frames=62 rim_px_in_holes=0
FEL36 CLIP rime_spitter idle frames=194 rim_px_in_holes=0
FEL36 CLIP rime_spitter strike frames=74 rim_px_in_holes=0
FEL36 CLIP rime_spitter walk frames=38 rim_px_in_holes=0
FEL36 CLIP rime_whelp brace frames=74 rim_px_in_holes=0
FEL36 CLIP rime_whelp cast frames=74 rim_px_in_holes=0
FEL36 CLIP rime_whelp death frames=122 rim_px_in_holes=0
FEL36 CLIP rime_whelp hit frames=62 rim_px_in_holes=0
FEL36 CLIP rime_whelp idle frames=194 rim_px_in_holes=0
FEL36 CLIP rime_whelp strike frames=74 rim_px_in_holes=0
FEL36 CLIP rime_whelp walk frames=38 rim_px_in_holes=0
FEL36 CLIP rimejaw brace frames=74 rim_px_in_holes=0
FEL36 CLIP rimejaw cast frames=74 rim_px_in_holes=0
FEL36 CLIP rimejaw challenge frames=182 rim_px_in_holes=0
FEL36 CLIP rimejaw death frames=122 rim_px_in_holes=0
FEL36 CLIP rimejaw hit frames=62 rim_px_in_holes=0
FEL36 CLIP rimejaw idle frames=194 rim_px_in_holes=0
FEL36 CLIP rimejaw strike frames=74 rim_px_in_holes=0
FEL36 CLIP rimejaw walk frames=42 rim_px_in_holes=0
FEL36 CLIP roc_fledgling brace frames=74 rim_px_in_holes=0
FEL36 CLIP roc_fledgling cast frames=74 rim_px_in_holes=0
FEL36 CLIP roc_fledgling death frames=122 rim_px_in_holes=0
FEL36 CLIP roc_fledgling hit frames=62 rim_px_in_holes=0
FEL36 CLIP roc_fledgling idle frames=194 rim_px_in_holes=0
FEL36 CLIP roc_fledgling strike frames=74 rim_px_in_holes=0
FEL36 CLIP roc_fledgling walk frames=36 rim_px_in_holes=0
FEL36 CLIP slag_mortar brace frames=110 rim_px_in_holes=0
FEL36 CLIP slag_mortar death frames=182 rim_px_in_holes=0
FEL36 CLIP slag_mortar hit frames=62 rim_px_in_holes=0
FEL36 CLIP slag_mortar idle frames=104 rim_px_in_holes=0
FEL36 CLIP slag_mortar land frames=74 rim_px_in_holes=0
FEL36 CLIP slag_mortar lob frames=146 rim_px_in_holes=0
FEL36 CLIP slag_mortar move frames=42 rim_px_in_holes=0
FEL36 CLIP slag_mortar scatter frames=98 rim_px_in_holes=0
FEL36 CLIP stoneback_mite brace frames=74 rim_px_in_holes=0
FEL36 CLIP stoneback_mite cast frames=74 rim_px_in_holes=0
FEL36 CLIP stoneback_mite death frames=122 rim_px_in_holes=0
FEL36 CLIP stoneback_mite hit frames=62 rim_px_in_holes=0
FEL36 CLIP stoneback_mite idle frames=194 rim_px_in_holes=0
FEL36 CLIP stoneback_mite strike frames=74 rim_px_in_holes=0
FEL36 CLIP stoneback_mite walk frames=36 rim_px_in_holes=0
FEL36 CLIP storm_cantor broken_rhythm frames=116 rim_px_in_holes=0
FEL36 CLIP storm_cantor call_the_spark frames=122 rim_px_in_holes=0
FEL36 CLIP storm_cantor challenge frames=182 rim_px_in_holes=0
FEL36 CLIP storm_cantor death frames=218 rim_px_in_holes=0
FEL36 CLIP storm_cantor hit frames=62 rim_px_in_holes=0
FEL36 CLIP storm_cantor idle frames=104 rim_px_in_holes=0
FEL36 CLIP storm_cantor lay_the_choir frames=122 rim_px_in_holes=0
FEL36 CLIP storm_cantor move frames=52 rim_px_in_holes=0
FEL36 CLIP storm_cantor peal frames=146 rim_px_in_holes=0
FEL36 CLIP tharokh brace frames=128 rim_px_in_holes=0
FEL36 CLIP tharokh breath frames=128 rim_px_in_holes=0
FEL36 CLIP tharokh claw frames=128 rim_px_in_holes=0
FEL36 CLIP tharokh death frames=122 rim_px_in_holes=0
FEL36 CLIP tharokh faultline frames=128 rim_px_in_holes=0
FEL36 CLIP tharokh hit frames=62 rim_px_in_holes=0
FEL36 CLIP tharokh idle frames=290 rim_px_in_holes=0
FEL36 CLIP tharokh roar frames=128 rim_px_in_holes=0
FEL36 CLIP tharokh walk frames=82 rim_px_in_holes=0
FEL36 CLIP vaeloryx death frames=122 rim_px_in_holes=0
FEL36 CLIP vaeloryx dive frames=98 rim_px_in_holes=0
FEL36 CLIP vaeloryx gale frames=122 rim_px_in_holes=0
FEL36 CLIP vaeloryx guard frames=60 rim_px_in_holes=0
FEL36 CLIP vaeloryx hit frames=62 rim_px_in_holes=0
FEL36 CLIP vaeloryx idle frames=242 rim_px_in_holes=0
FEL36 CLIP vaeloryx pull frames=122 rim_px_in_holes=0
FEL36 CLIP vaeloryx roar frames=122 rim_px_in_holes=0
FEL36 CLIP vaeloryx walk frames=86 rim_px_in_holes=0
FEL36 CLIP veilbound_acolyte attack frames=74 rim_px_in_holes=0
FEL36 CLIP veilbound_acolyte cast frames=110 rim_px_in_holes=0
FEL36 CLIP veilbound_acolyte death frames=122 rim_px_in_holes=0
FEL36 CLIP veilbound_acolyte hit frames=62 rim_px_in_holes=0
FEL36 CLIP veilbound_acolyte idle frames=218 rim_px_in_holes=0
FEL36 CLIP veilbound_acolyte walk frames=60 rim_px_in_holes=0
FEL36 CLIP vyraketh cinderfall frames=122 rim_px_in_holes=0
FEL36 CLIP vyraketh crownfire frames=116 rim_px_in_holes=0
FEL36 CLIP vyraketh death frames=122 rim_px_in_holes=0
FEL36 CLIP vyraketh hit frames=62 rim_px_in_holes=0
FEL36 CLIP vyraketh idle frames=242 rim_px_in_holes=0
FEL36 CLIP vyraketh kindle frames=84 rim_px_in_holes=0
FEL36 CLIP vyraketh maw frames=104 rim_px_in_holes=0
FEL36 CLIP vyraketh roar frames=122 rim_px_in_holes=0
FEL36 CLIP vyraketh walk frames=90 rim_px_in_holes=0
FEL36 CLIP warden attack frames=110 rim_px_in_holes=0
FEL36 CLIP warden death frames=122 rim_px_in_holes=0
FEL36 CLIP warden hit frames=62 rim_px_in_holes=0
FEL36 CLIP warden idle frames=194 rim_px_in_holes=0
FEL36 CLIP warden walk frames=78 rim_px_in_holes=0
FEL36 CLIP wick_shade brace frames=74 rim_px_in_holes=0
FEL36 CLIP wick_shade cast frames=74 rim_px_in_holes=0
FEL36 CLIP wick_shade death frames=122 rim_px_in_holes=0
FEL36 CLIP wick_shade hit frames=62 rim_px_in_holes=0
FEL36 CLIP wick_shade idle frames=194 rim_px_in_holes=0
FEL36 CLIP wick_shade strike frames=74 rim_px_in_holes=0
FEL36 CLIP wick_shade walk frames=38 rim_px_in_holes=0
FEL36 CLIP zekarion breath frames=110 rim_px_in_holes=0
FEL36 CLIP zekarion call frames=110 rim_px_in_holes=0
FEL36 CLIP zekarion charge frames=110 rim_px_in_holes=0
FEL36 CLIP zekarion claw frames=110 rim_px_in_holes=0
FEL36 CLIP zekarion death frames=122 rim_px_in_holes=0
FEL36 CLIP zekarion hit frames=62 rim_px_in_holes=0
FEL36 CLIP zekarion idle frames=218 rim_px_in_holes=0
FEL36 CLIP zekarion roar frames=110 rim_px_in_holes=0
FEL36 CLIP zekarion walk frames=94 rim_px_in_holes=0
```

</details>

Both prepare-script census replays used the pinned reference inputs. The fel-35 observer recorded 64 differing rim rows, including one row labelled `player_turn`. All attack-outline and team-outline rows matched. The differing player-turn row, `30002-04-02-player_turn-00`, retained the same blocker and coverage, with a different rim gate and a different draw rectangle for Cinder Droplet. The headless run supplies submission inputs. Real-renderer census parity remains open.

```text
FEL37 CENSUS_INPUTS fel33 takes=350 changed=0 settled=172 settled_changed=0
FEL37 CENSUS_INPUTS fel35 takes=350 changed=64 settled=172 settled_changed=1
```

An isolated rerun of seed 30002 reproduced the reference rim gate, alpha and bounds at the player-turn sample. Other rim rows still differed across the seed replay.

```text
FEL37 CENSUS_RECHECK key=30002-04-02-player_turn-00 rim_match=true seed_takes=52 seed_changed=8
```

The budget census covered shipped body and rig-part assets, runtime stills and sheet regions, all 720 body samples from the 240-frame Vaeloryx trace, and front and rear views of every dragon encounter. Noctyrax appears at depth 24 in production. The 14 oversized raw sheets were addressed by their runtime frame rectangles where used. The manifest records every included path. The reported exhaustion count is for enclosed samples, where exhaustion can change a rim. The separate 4,905-step exterior witness verifies that outside exhaustion also keeps the rim.

```text
FEL37 BUDGET_SOURCE boss=iskaldra depth=4 views=2
FEL37 BUDGET_SOURCE boss=noctyrax depth=24 views=2
FEL37 BUDGET_SOURCE boss=tharokh depth=4 views=2
FEL37 BUDGET_SOURCE boss=vaeloryx depth=4 views=2
FEL37 BUDGET_SOURCE boss=vyraketh depth=4 views=2
FEL37 BUDGET_SOURCE boss=zekarion depth=4 views=2
FEL37 BUDGET_INPUTS regions=3834 distinct=3129 runtime=62 rest=90 depth4=720 boss_views=12 separate_source_sheets=14
FEL37 SOFTWARE_MASK mode=budget takes=3129
FEL37 BUDGET regions=3834 exhausted_samples=0 mismatches=0 PASS
FEL37 BUDGET_ORACLE_WITNESS exhausted_samples=4825 kept=true
```

#### Focused checks

```text
FEL13 FOCUSED PASS checks=42 failures=0
FEL02 FOCUSED PASS checks=122 failures=0
RD02 FOCUSED: PASS (5472 checks, 0 failures)
TEST RESULT: PASS board surface presentation
FEL35 MOTION clip_frames=240 live_frames=12 fade_frames=8 depth=1 self_excluded=1 moving_cover=pass death=pass PASS
FEL35 R2_THROW blocker_order=paint rim_above_airborne=true dots_above_rim=true
FEL35 R2_LUNGE rise_on=true fall_off=true
FEL35 R2_DISSOLVE blocker_retired_at_frame=0 dissolve_start=0 checker_px_after=0 evidence=shader-count
FEL35 R2_AIM checker_alpha_equal=true
FEL35 R2_ATLAS held_pose_updates_per_120_frames=1
FEL35 R2_ATLAS_PADDING overlap=true binding=false
Ran 25 tests in 32.263s
OK
PASS: Rules text lint (16 existing hits)
```

The fel-33 motion and board-projection probes reproduced failures recorded at the initial handoff. Their assertions were left intact.

```text
ERROR: FEL33 MOTION effect-only action must hide the actor without rebuilding the prop checker
COMBAT BOARD PROJECTION TEST: FAIL (1 errors)
```

The default Python group ran three times. The overlapping runs hit startup timeouts. With one shard and the rendering probes stopped, 195 of 196 tests passed. The remaining runner startup assertion reproduced in the same focused worker on both the reference and the current branch. The optional Git timing cache update was denied by the sandbox. The full suites did not run.

```text
SELECTED MODULES: 23 of 59
Ran 196 tests in 170.037s
FAILED (failures=5, errors=1)

SELECTED MODULES: 23 of 59
Ran 196 tests in 130.513s
FAILED (failures=2)

SELECTED MODULES: 23 of 59
Ran 196 tests in 214.251s
FAILED (failures=1)

FEL37 PYTHON_RUNNER side=reference tests=15 failures=1 errors=0
test_killing_runner_mid_godot_test_leaves_no_godot_child (test_godot_task_runner.GodotTaskRunnerTests) AssertionError: False is not true : Child did not start
FEL37 PYTHON_RUNNER side=branch tests=15 failures=1 errors=0
test_killing_runner_mid_godot_test_leaves_no_godot_child (test_godot_task_runner.GodotTaskRunnerTests) AssertionError: False is not true : Child did not start
```

#### Native launcher checks

The full and short dry runs completed their headless take plans. The scanner counted the macOS certificate error once per headless runner log and the launchers exited nonzero.

```text
FEL37 NATIVE_ERRORS side=reference count=3 FAIL
FEL37 NATIVE_ERRORS side=branch count=3 FAIL
FEL37 NATIVE DRY idle_sides=3 idle_frames=240 rest_sides=2 gallery_per_side=68 PASS
FEL37 NATIVE_ERRORS side=reference count=2 FAIL
FEL37 NATIVE_ERRORS side=branch count=2 FAIL
FEL37 NATIVE DRY idle_sides=0 idle_frames=0 rest_sides=2 gallery_per_side=4 PASS
```

The gate passed the clean log fixture and rejected the previous native logs. The reference error was an import-only shutdown diagnostic. The branch included the 32-byte push-constant error. The saved-capture comparator detected changes in all five archived control takes. Its paired images and crops are under `native-short-archive/comparison`.

```text
FEL37 NATIVE_ERRORS side=reference count=0 PASS
FEL37 NATIVE_ERRORS side=branch count=0 PASS
FEL37 NATIVE_ERRORS side=reference count=1 FAIL
FEL37 NATIVE_ERRORS side=branch count=8052 FAIL
FEL37 NATIVE_PIXELS takes=5 changed=5 comparison=/private/tmp/labyrinth_codex/fel-37/feedback1/native-short-archive/comparison
```

#### Commands

```bash
lab=/private/tmp/labyrinth_codex/fel-37
out="$lab/feedback1"
witness=/private/tmp/labyrinth_codex/fel37-review-proof/budget-witness.png
run=(python3 tools/godot_task_runner.py --task-id fel-37 --stream -- godot)

python3 tools/fel37/proof.py shader
python3 tools/fel37/proof.py topology "$lab/../fel-36/final/clips-e/noctyrax/front/eclipse/0018.png"
"${run[@]}" --headless --path . --script tools/fel37/revision1.gd -- "$witness"
FEL37_CLIP_REFERENCE="$lab/clip-proof" tools/fel37/headless.sh ../p6bis "$out/headless"
FEL37_CLIP_REFERENCE="$lab/clip-proof" FEL37_CLIP_RASTERS="$lab/clip-final" \
  tools/fel37/headless.sh ../p6bis "$out/clip-replay" --clips

FEL37_CENSUS_VARIANTS=33 FEL37_CENSUS_BASE_CACHE="$lab/census" \
  tools/fel37/census.sh ../p6bis "$out/census33"
FEL37_CENSUS_VARIANTS=35 FEL37_SYNC_CLOCK=1 FEL37_CENSUS_BASE_CACHE="$lab/census35-clock" \
  tools/fel37/census.sh ../p6bis "$out/census35"

census="$out/census35/fel35"
target="$out/census35-target"
python3 tools/fel35/prepare.py . "$target/pack"
python3 tools/fel37/prepare.py clock "$target/pack" "$PWD"
"${run[@]}" --headless --path . --script tools/fel31/pack.gd -- "$target/pack"
FEL30_REPLAY="$census/inputs.jsonl" FEL30_SELECTION="$census/selection.json" \
  FEL30_SEED_START=1 FEL30_SEED_LIMIT=1 FEL30_OUTPUT="$target" FEL31_SIDE=branch \
  LABYRINTH_CEL_LOOK=all LABYRINTH_OCCLUDER_EDGE=window LABYRINTH_PROBE_WINDOW=1 \
  "${run[@]}" --headless --fixed-fps 60 --path . --main-pack "$target/pack/probe.pck" \
  --script res://tools/fel30/census.gd

tools/fel37/native.sh ../release "$out/native-full" --dry-run
tools/fel37/native.sh ../release "$out/native-short" --short --dry-run
fixture="$(python3 tools/fel36/native_media.py fixture "$out/native-full/fixture.log")"
LABYRINTH_CEL_LOOK=all "${run[@]}" --headless --fixed-fps 60 --path . --script tools/fel37/counts.gd -- "$fixture" 0
LABYRINTH_CEL_LOOK=all "${run[@]}" --headless --fixed-fps 60 --path . --script tools/fel36/native_probe.gd -- walk-metrics "$fixture" "$out/depth4/takes.json"
LABYRINTH_CEL_LOOK=all "${run[@]}" --headless --path . --script tools/fel37/regions.gd -- "$out/runtime-regions"
python3 tools/fel37/budget.py prepare "$out/budget-regions" "$out/runtime-regions" "$out/headless/rest/branch" "$out/depth4/masks" "$out/dragons"
"${run[@]}" --headless --path . --script tools/fel37/masks.gd -- "$out/budget-regions" budget
python3 tools/fel37/budget.py compare "$out/budget-regions" "$witness"

FEL13_MODE=focused "${run[@]}" --headless --fixed-fps 60 --path . --script tools/fel13/session.gd
for script in tools/fel02/focused.gd tools/rd02/focused_checks.gd tests/board_surface_presentation_test.gd tools/fel33/motion.gd tools/fel35/motion.gd tools/fel35/review_2.gd tests/combat_board_projection_test.gd; do
  "${run[@]}" --headless --fixed-fps 60 --path . --script "$script"
done
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$out/python-default"
GIT_OPTIONAL_LOCKS=0 GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.fsmonitor GIT_CONFIG_VALUE_0=false \
  python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$out/python-default-repeat"
GIT_OPTIONAL_LOCKS=0 GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.fsmonitor GIT_CONFIG_VALUE_0=false \
  python3 tools/run_python_suite.py --shards 1 --changed-since HEAD --output-dir "$out/python-default-isolated"
for side in reference branch; do
  project=.
  if [[ "$side" == reference ]]; then project=../p6bis; fi
  python3 tools/python_suite_worker.py --root "$project" --modules "$out/runner-module.json" \
    --suite-modules "$out/python-default-isolated/suite-modules.json" --invocation-id "fel37-runner-$side" \
    --output "$out/runner-module-$side.json"
done
python3 tools/fel37/proof.py native-errors "$lab/native-d1"
python3 tools/fel37/proof.py native-errors "$out/gate-clean"
python3 tools/fel37/proof.py native-short "$out/native-short-archive" tools/fel37/short_roster.json
```

The first headless launcher finished the fresh rest pair before switching clip work to the archived input replay. The verified dragon inputs were generated with the following commands. The depth-4 runs used the existing fixture-path helper. For Noctyrax, the path came from the matching successful generator and verifier rows in its fixture log.

```bash
for boss in tharokh vyraketh vaeloryx iskaldra zekarion noctyrax; do
  depth=4
  if [[ "$boss" == noctyrax ]]; then depth=24; fi
  python3 tools/inspection_fixture.py --task-id fel-37 --run-id "fel37-feedback1-$boss" \
    --manifest "$out/dragons/$boss-fixture.json" --scenario dragon --dragon-id "$boss" \
    --dragon-depth "$depth" --dragon-case encounter > "$out/dragons/$boss-fixture.log" 2>&1
  if [[ "$boss" == noctyrax ]]; then
    fixture="$(sed -n 's/^  save: //p' "$out/dragons/$boss-fixture.log")"
    fixture="$(dirname "$fixture")"
  else
    fixture="$(python3 tools/fel36/native_media.py fixture "$out/dragons/$boss-fixture.log")"
  fi
  LABYRINTH_CEL_LOOK=all "${run[@]}" --headless --fixed-fps 60 --path . \
    --script tools/fel37/regions.gd -- "$out/dragons" "$fixture" "$boss" "$depth"
done
```

### Proof for the design owner

Run from the fel-37 worktree. The launcher verifies the baseline, prepares the depth-4 Vaeloryx inspection fixture, and uses the 1920×1080 proof contracts with 100% UI scale.

```bash
proof=/private/tmp/labyrinth_codex/fel-37
FEL37_REFERENCE_WORKTREE=../p6bis tools/fel37/native.sh ../release "$proof/result1-native-short" --short
FEL37_REFERENCE_WORKTREE=../p6bis tools/fel37/native.sh ../release "$proof/result1-native-full"
```

The short comparison writes paired PNG stills and native 3× crops to `result1-native-short/comparison`. The full comparison also writes the prepare-script census pairings under `result1-native-full/census/fel{33,35}/comparison`. The full launcher records the idle timing samples in each side's `idle/times.json`. Start with the five-take check before recording the interleaved CAP09 smoke routes documented below.

### TODO_DESIGN placeholders

None.

### Chosen defaults

- The five-take proof uses Vaeloryx at depth 4 and four views from the approved gallery roster. Ash Hound front, Bile Bloomer rear, Noctyrax front and Vaeloryx rear.
- The lifetime witness uses 65 two-texel atlas frames to exercise eviction order and 64 successive 16×16 textures to exercise retirement. These are headless fixtures.

### Open issues

- The fel-35 headless census has transient rim-input differences. The one differing player-turn sample matched in the isolated replay.
- The default Python group's remaining runner startup failure also reproduced on the reference.
- Native Metal dispatch, pixel parity and timing remain to be measured on a machine with a window server. The archived native comparison below is a negative control from the reviewed revision.
- The strict native log gate also rejects the headless sandbox's macOS certificate error. The dry launcher reached every planned take on both sides and reported nonzero once it scanned those errors.

## Initial implementation and proof

The implementation is uncommitted in `codex/fel-37`. The design reference is `de76d25b0`. The feature-off timing control is `beeec56ef`.

## Acceptance criteria

| Decision | Implementation and evidence |
| --- | --- |
| 1. Preserve the look | The existing sample rings, source alpha, checker, draw order, opacities and fades remain the inputs to the rim and outline materials. The headless rest model matched the reference for all 90 views, including the 68 gallery takes. Native pixel equivalence is pending. |
| 2. Eliminate fragment searches | The rim shader does one nearest hole-mask lookup. Existing ring loops have fixed lengths and body and prop row loops use scene entry counts. `FEL37 SHADER shader_loop_max=0 PASS`. |
| 3. Cache silhouette work | Static textures cache per source texture and atlas region. Stepped idle cutouts cache recurring render stamps. Continuous cutouts reuse one output texture and rebuild on a changed paint stamp. Team and x-ray rims share the same mask. The production compute pass samples the live rig texture in the render graph before the board renders. No production hole-mask job reads pixels back to the CPU. |
| 4. Gate work on visible consumers | Body atlases coalesce requests at the draw boundary and skip requests with no visible consumers. Dotted-attack masks are staged only for retained outlines with a possible settled painter. Action-rim CPU rasterization first checks whether the live draw bounds can meet another eligible body. The held probe reported zero atlas updates, mask builds, rim resyncs and action rasters in 60 measured frames. An isolated melee clip made zero atlas requests and zero action rasters. It still ran the reference rim coverage polling pass on each clip frame to preserve the fade cadence. |
| 5. Preserve the largest-bodies behavior | Four-connected row runs are joined by rank in bounded band merges. At the 1,024-texel per-axis capacity, each root lookup is bounded by 20 links. Outside runs stay outside irrespective of the shape's path length. Unsupported extents keep the rim sample. The 4,905-step Noctyrax exterior witness kept its rim, and the depth-4 Vaeloryx fixture verified and ran through all three builds headlessly. |

The approved measurements identify the fragment walk as the idle and targeting bottleneck. The animation audit found two additional sources of work in the code. The reference action path rasterizes every eligible action actor before checking for another body. The attack path stages live atlas copies even when a tile cannot draw dots. The counters exercise those paths and their dependency gates. Renderer timing is required to attribute the remaining Movie Maker animation difference and to verify the frame budget.

The production pass uses the Mobile compositor's pre-opaque callback in a private 2×2 viewport. The viewport dependency keeps the raw source ahead of the mask, and preserves the existing dragon effect display dependency. For a renderer without a rendering device, the compatibility path can build a mask from available CPU source pixels and the existing software cutout raster. The production GPU pass and the compatibility fallback's native pixel parity require a display run. [Godot compositor callback](https://docs.godotengine.org/en/stable/classes/class_compositoreffect.html) · [Godot viewport ordering](https://raw.githubusercontent.com/godotengine/godot/4.6/servers/rendering/renderer_viewport.cpp) · [Mobile callback order](https://raw.githubusercontent.com/godotengine/godot/4.6/servers/rendering/renderer_rd/forward_mobile/render_forward_mobile.cpp)

## Files changed

- `scripts/board_occlusion_alpha.gd` implements the bounded compute pass and the CPU source-image mask path, and counts relevant action rasters.
- `scripts/board_occlusion_sources.gd` schedules shared masks and manages their render dependencies, cache and lifetime. Body atlas requests are coalesced and checked against their consumers.
- `scripts/board_occlusion_silhouettes.gd` limits action raster work by painter order and prospective overlap, and binds shared masks to x-ray rims.
- `scripts/board_occlusion_silhouettes.gdshader` replaces the fragment walk with a hole-mask texel lookup.
- `scripts/board_occlusion_unit_attacks.gd` scopes live atlas copies, action completion watches and per-frame fade writes to relevant attack outlines.
- `scripts/board_unit_team_outlines.gd` registers team rims with the shared mask cache.
- `tools/fel37/` contains the count, timing and software mask probes, launchers, contracts, comparison tools, UID sidecars and this report.

## Focused checks

```text
FEL13 FOCUSED PASS checks=42 failures=0
FEL02 FOCUSED PASS checks=122 failures=0
RD02 FOCUSED: PASS (5472 checks, 0 failures)
TEST RESULT: PASS board surface presentation
FEL35 MOTION clip_frames=240 live_frames=12 fade_frames=8 depth=1 self_excluded=1 moving_cover=pass death=pass PASS
FEL26 EDGE off P3 edge_texels=0 PASS
FEL35 R2_THROW blocker_order=paint rim_above_airborne=true dots_above_rim=true
FEL35 R2_LUNGE rise_on=true fall_off=true
FEL35 R2_DISSOLVE blocker_retired_at_frame=0 dissolve_start=0 checker_px_after=0 evidence=shader-count
FEL35 R2_AIM checker_alpha_equal=true
FEL35 R2_ATLAS held_pose_updates_per_120_frames=1
FEL35 R2_ATLAS_PADDING overlap=true binding=false
PASS: Rules text lint (16 existing hits)
Ran 25 tests in 4.940s
OK
SELECTED MODULES: 23 of 59
Ran 196 tests in 41.197s
OK
```

The Python runner could not update its optional timing cache in read-only Git metadata. Focused logs are under `/private/tmp/labyrinth_codex/fel-37/focused` and `python-verified`. The full suites did not run.

The following failures reproduced on `de76d25b0`.

```text
ERROR: FEL33 MOTION effect-only action must hide the actor without rebuilding the prop checker
FEL26 EDGE COUNTS 4 expected 6
FEL26 EDGE window P3 edge_texels=3210 FAIL
FEL26 EDGE always P3 edge_texels=4024 FAIL
COMBAT BOARD PROJECTION TEST: FAIL (1 errors)
SCRIPT ERROR: Parse Error: Cannot find member "OBJECT_ON" in base "res://scripts/board_occlusion_silhouettes.gd".
SCRIPT ERROR: Parse Error: Cannot find member "OBJECT_OFF" in base "res://scripts/board_occlusion_silhouettes.gd".
```

## Headless render evidence

The dummy renderer supplies pose submission and scheduling information. The rest oracle uses the reference's 4,096-step rule on software body rasters and compares that result with both the software mask and the compute merge model. The gallery roster and the complete rest catalog are covered by the same 90 takes.

```text
FEL37 SHADER shader_loop_max=0 PASS
FEL37 TOPOLOGY exhaustive_3x3=512 seeded_13x17=500 changed=0
FEL37 EXTERIOR_WITNESS steps=4905 reference_budget=4096 kept=1 PASS
FEL37 COUNTS held_idle frames=60 atlas_updates=0 hole_mask_builds=0 shader_loop_max=0
FEL37 CPU held_idle rim_syncs=0 action_rasters=0
FEL37 COUNTS melee_uncovered frames=30 atlas_updates=0 hole_mask_builds=60 shader_loop_max=0
FEL37 CPU melee_uncovered rim_syncs=30 action_rasters=0
FEL37 COUNTS behind_dragon frames=60 atlas_updates=60 hole_mask_builds=180 shader_loop_max=0
FEL37 CPU behind_dragon rim_syncs=0 action_rasters=0
FEL37 COUNTS melee frames=30 atlas_updates=30 hole_mask_builds=90 shader_loop_max=0
FEL37 CPU melee rim_syncs=30 action_rasters=30
FEL37 COUNTS lunge frames=30 atlas_updates=30 hole_mask_builds=90 shader_loop_max=0
FEL37 CPU lunge rim_syncs=30 action_rasters=30
FEL37 COUNTS vaeloryx_depth4 frames=60 atlas_updates=0 hole_mask_builds=180 shader_loop_max=0
FEL37 CPU vaeloryx_depth4 rim_syncs=0 action_rasters=0
FEL36 OUTER_RIM unchanged=593971 changed=0
FEL36 UNCHANGED units=4 changed=0
FEL37 PIXELS takes=90 changed=0 scope=modeled_rest galleries=68
```

<details>
<summary>Rest hole lines</summary>

```text
FEL36 HOLES acolyte front rest holes=1 rim_px_in_holes before=0 after=0
FEL36 HOLES arc_thrall rear rest holes=1 rim_px_in_holes before=0 after=0
FEL36 HOLES ash_hound front rest holes=5 rim_px_in_holes before=22 after=0
FEL36 HOLES ash_hound rear rest holes=5 rim_px_in_holes before=4 after=0
FEL36 HOLES ashen_reaver front rest holes=1 rim_px_in_holes before=33 after=0
FEL36 HOLES ashen_reaver rear rest holes=1 rim_px_in_holes before=0 after=0
FEL36 HOLES bell_tender front rest holes=3 rim_px_in_holes before=73 after=0
FEL36 HOLES bell_tender rear rest holes=6 rim_px_in_holes before=52 after=0
FEL36 HOLES bile_bloomer rear rest holes=2 rim_px_in_holes before=8 after=0
FEL36 HOLES briar_weaver front rest holes=5 rim_px_in_holes before=11 after=0
FEL36 HOLES briar_weaver rear rest holes=5 rim_px_in_holes before=4 after=0
FEL36 HOLES chainbound_gaoler front rest holes=5 rim_px_in_holes before=19 after=0
FEL36 HOLES chainbound_gaoler rear rest holes=5 rim_px_in_holes before=33 after=0
FEL36 HOLES cinder_droplet front rest holes=13 rim_px_in_holes before=10 after=0
FEL36 HOLES cinder_droplet rear rest holes=10 rim_px_in_holes before=3 after=0
FEL36 HOLES cinder_ooze rear rest holes=1 rim_px_in_holes before=4 after=0
FEL36 HOLES craghide front rest holes=3 rim_px_in_holes before=5 after=0
FEL36 HOLES ember_hoarder front rest holes=6 rim_px_in_holes before=41 after=0
FEL36 HOLES ember_hoarder rear rest holes=2 rim_px_in_holes before=111 after=0
FEL36 HOLES ember_tick front rest holes=6 rim_px_in_holes before=41 after=0
FEL36 HOLES ember_tick rear rest holes=2 rim_px_in_holes before=111 after=0
FEL36 HOLES frostglass_lancer front rest holes=2 rim_px_in_holes before=391 after=0
FEL36 HOLES frostglass_lancer rear rest holes=1 rim_px_in_holes before=173 after=0
FEL36 HOLES gale_herald rear rest holes=10 rim_px_in_holes before=79 after=0
FEL36 HOLES gallows_roc front rest holes=6 rim_px_in_holes before=9 after=0
FEL36 HOLES gallows_roc rear rest holes=10 rim_px_in_holes before=13 after=0
FEL36 HOLES glacial_mirror rear rest holes=5 rim_px_in_holes before=5 after=0
FEL36 HOLES gloam_stalker front rest holes=2 rim_px_in_holes before=111 after=0
FEL36 HOLES gloam_stalker rear rest holes=1 rim_px_in_holes before=15 after=0
FEL36 HOLES grave_surgeon front rest holes=2 rim_px_in_holes before=103 after=0
FEL36 HOLES grave_surgeon rear rest holes=2 rim_px_in_holes before=29 after=0
FEL36 HOLES gust_shrike rear rest holes=1 rim_px_in_holes before=7 after=0
FEL36 HOLES harrier rear rest holes=25 rim_px_in_holes before=115 after=0
FEL36 HOLES hoarfrost_seer front rest holes=8 rim_px_in_holes before=181 after=0
FEL36 HOLES hoarfrost_seer rear rest holes=10 rim_px_in_holes before=242 after=0
FEL36 HOLES hollow_mimic front rest holes=4 rim_px_in_holes before=250 after=0
FEL36 HOLES hollow_mimic rear rest holes=6 rim_px_in_holes before=185 after=0
FEL36 HOLES iskaldra front rest holes=6 rim_px_in_holes before=471 after=0
FEL36 HOLES iskaldra rear rest holes=1 rim_px_in_holes before=259 after=0
FEL36 HOLES last_lamplighter front rest holes=3 rim_px_in_holes before=161 after=0
FEL36 HOLES last_lamplighter rear rest holes=5 rim_px_in_holes before=178 after=0
FEL36 HOLES noctyrax front rest holes=7 rim_px_in_holes before=2718 after=0
FEL36 HOLES noctyrax rear rest holes=22 rim_px_in_holes before=5522 after=0
FEL36 HOLES player front rest holes=7 rim_px_in_holes before=16 after=0
FEL36 HOLES player rear rest holes=1 rim_px_in_holes before=1 after=0
FEL36 HOLES rime_spitter rear rest holes=1 rim_px_in_holes before=1 after=0
FEL36 HOLES rime_whelp front rest holes=1 rim_px_in_holes before=1 after=0
FEL36 HOLES rime_whelp rear rest holes=2 rim_px_in_holes before=18 after=0
FEL36 HOLES rimejaw front rest holes=1 rim_px_in_holes before=253 after=0
FEL36 HOLES rimejaw rear rest holes=5 rim_px_in_holes before=122 after=0
FEL36 HOLES roc_fledgling front rest holes=6 rim_px_in_holes before=5 after=0
FEL36 HOLES roc_fledgling rear rest holes=6 rim_px_in_holes before=3 after=0
FEL36 HOLES slag_mortar front rest holes=2 rim_px_in_holes before=148 after=0
FEL36 HOLES stoneback_mite rear rest holes=2 rim_px_in_holes before=2 after=0
FEL36 HOLES storm_cantor front rest holes=6 rim_px_in_holes before=501 after=0
FEL36 HOLES storm_cantor rear rest holes=6 rim_px_in_holes before=121 after=0
FEL36 HOLES tharokh front rest holes=7 rim_px_in_holes before=966 after=0
FEL36 HOLES tharokh rear rest holes=8 rim_px_in_holes before=3078 after=0
FEL36 HOLES vaeloryx front rest holes=22 rim_px_in_holes before=4162 after=0
FEL36 HOLES vaeloryx rear rest holes=56 rim_px_in_holes before=1470 after=0
FEL36 HOLES veilbound_acolyte rear rest holes=2 rim_px_in_holes before=2 after=0
FEL36 HOLES vyraketh front rest holes=18 rim_px_in_holes before=1551 after=0
FEL36 HOLES vyraketh rear rest holes=5 rim_px_in_holes before=19 after=0
FEL36 HOLES warden rear rest holes=3 rim_px_in_holes before=14 after=0
FEL36 HOLES wick_shade front rest holes=6 rim_px_in_holes before=230 after=0
FEL36 HOLES wick_shade rear rest holes=3 rim_px_in_holes before=6 after=0
FEL36 HOLES zekarion front rest holes=54 rim_px_in_holes before=2718 after=0
FEL36 HOLES zekarion rear rest holes=46 rim_px_in_holes before=2561 after=0
```

</details>

The body rasters, generated masks and oracle logs are in `/private/tmp/labyrinth_codex/fel-37/rest`. The counter log is `counts-cadence.log`. The crop-and-byte-comparison smoke used one saved fel-30 frame as both inputs.

```text
FEL37 MEDIA_SMOKE pairs=1 crops=1 changed=0 path=/private/tmp/labyrinth_codex/fel-37/media-smoke PASS
```

The matched clip corpus covered both views of 41 subjects across 309 clip reports and 33,284 frames. The reference and candidate software rasters matched. Every enclosed sample agreed with the old walk within its reference budget.

```text
FEL37 CLIP_PIXELS frames=33284 changed=0 scope=modeled
FEL37 CENSUS_INPUTS fel33 takes=350 changed=0 settled=172 settled_changed=0
FEL37 CENSUS_INPUTS fel35 takes=350 changed=35 settled=172 settled_changed=0
```

The initial fel-33 observer matched all 350 submitted states. The fel-35 observer matched all settled player turns and attack-outline inputs. The early candidate had 35 transient rim-input differences. A fixed-clock replay had 25, and differences appeared at 24 of those moments when replaying the same revision. The remaining moment was `30001-04-03-enemy_action-01`. The rim gate, coverage, draw bounds and blocker count matched. The reference fade alpha was 0.444444444444444 and the early candidate's was 0.888888888888889 at that observation.

A targeted replay traced every step around that action. Two diagnostic candidates restored the reference sampling cadence. One retained the cheaper raster selection and the other restored the entire legacy action path. Both matched the reference fade at the selected action boundary. The production change in this worktree uses the first variant.

```text
FEL37 CENSUS_INPUTS fel35 takes=350 changed=25 settled=172 settled_changed=0
FEL37 PHASE_CONTROL matched=350 fixed_clock_changed=25 same_revision_changed=50 overlap=24
FEL37 FADE_COMPARE variant=base alpha=0.888888888888889 gate=0.714916151809356
FEL37 FADE_COMPARE variant=branch alpha=1.0 gate=0.714916151809356
FEL37 FADE_COMPARE variant=polling alpha=0.888888888888889 gate=0.714916151809356
FEL37 FADE_COMPARE variant=legacy alpha=0.888888888888889 gate=0.714916151809356
```

The final fel-33 replay matched all 350 submitted states. The final fixed-clock fel-35 replay matched the selected fade at alpha 0.444444444444444, matched all settled turns and attack-outline inputs, and reported 40 transient rim-input differences across the replay.

```text
FEL37 CENSUS_INPUTS fel33 takes=350 changed=0 settled=172 settled_changed=0
FEL37 CENSUS_INPUTS fel35 takes=350 changed=40 settled=172 settled_changed=0
```

The final traces and differences are under `census33-cadence/fel33` and `census35-cadence/fel35`. The initial and fixed-clock inputs are in each replay's `fel35/different-inputs.json`. The targeted traces and pose inputs are under `/private/tmp/labyrinth_codex/fel-37/fade-control`. These are retained-input comparisons. Whole-frame census pixel parity is a native gate.

<details>
<summary>All clip lines</summary>

```text
FEL36 CLIP acolyte death frames=122 rim_px_in_holes=0
FEL36 CLIP acolyte dust_bolt frames=146 rim_px_in_holes=0
FEL36 CLIP acolyte hit frames=62 rim_px_in_holes=0
FEL36 CLIP acolyte idle frames=218 rim_px_in_holes=0
FEL36 CLIP acolyte siphon frames=146 rim_px_in_holes=0
FEL36 CLIP acolyte walk frames=60 rim_px_in_holes=0
FEL36 CLIP arc_thrall death frames=182 rim_px_in_holes=0
FEL36 CLIP arc_thrall hit frames=62 rim_px_in_holes=0
FEL36 CLIP arc_thrall idle frames=104 rim_px_in_holes=0
FEL36 CLIP arc_thrall jab frames=86 rim_px_in_holes=0
FEL36 CLIP arc_thrall move frames=62 rim_px_in_holes=0
FEL36 CLIP arc_thrall tether frames=146 rim_px_in_holes=0
FEL36 CLIP ash_hound brace frames=74 rim_px_in_holes=0
FEL36 CLIP ash_hound cast frames=74 rim_px_in_holes=0
FEL36 CLIP ash_hound death frames=122 rim_px_in_holes=0
FEL36 CLIP ash_hound hit frames=62 rim_px_in_holes=0
FEL36 CLIP ash_hound idle frames=194 rim_px_in_holes=0
FEL36 CLIP ash_hound strike frames=74 rim_px_in_holes=0
FEL36 CLIP ash_hound walk frames=38 rim_px_in_holes=0
FEL36 CLIP ashen_reaver challenge frames=182 rim_px_in_holes=0
FEL36 CLIP ashen_reaver death frames=194 rim_px_in_holes=0
FEL36 CLIP ashen_reaver fall frames=158 rim_px_in_holes=0
FEL36 CLIP ashen_reaver hit frames=62 rim_px_in_holes=0
FEL36 CLIP ashen_reaver idle frames=104 rim_px_in_holes=0
FEL36 CLIP ashen_reaver move frames=42 rim_px_in_holes=0
FEL36 CLIP ashen_reaver rake frames=122 rim_px_in_holes=0
FEL36 CLIP ashen_reaver sweep frames=116 rim_px_in_holes=0
FEL36 CLIP bell_tender brace frames=74 rim_px_in_holes=0
FEL36 CLIP bell_tender cast frames=74 rim_px_in_holes=0
FEL36 CLIP bell_tender death frames=122 rim_px_in_holes=0
FEL36 CLIP bell_tender hit frames=62 rim_px_in_holes=0
FEL36 CLIP bell_tender idle frames=194 rim_px_in_holes=0
FEL36 CLIP bell_tender strike frames=74 rim_px_in_holes=0
FEL36 CLIP bell_tender walk frames=38 rim_px_in_holes=0
FEL36 CLIP bile_bloomer burst frames=122 rim_px_in_holes=0
FEL36 CLIP bile_bloomer death frames=158 rim_px_in_holes=0
FEL36 CLIP bile_bloomer hit frames=74 rim_px_in_holes=0
FEL36 CLIP bile_bloomer idle frames=338 rim_px_in_holes=0
FEL36 CLIP bile_bloomer move frames=110 rim_px_in_holes=0
FEL36 CLIP bile_bloomer shell frames=122 rim_px_in_holes=0
FEL36 CLIP bile_bloomer shot frames=98 rim_px_in_holes=0
FEL36 CLIP briar_weaver death frames=182 rim_px_in_holes=0
FEL36 CLIP briar_weaver hit frames=62 rim_px_in_holes=0
FEL36 CLIP briar_weaver idle frames=104 rim_px_in_holes=0
FEL36 CLIP briar_weaver lash frames=92 rim_px_in_holes=0
FEL36 CLIP briar_weaver mend frames=122 rim_px_in_holes=0
FEL36 CLIP briar_weaver move frames=52 rim_px_in_holes=0
FEL36 CLIP briar_weaver thornwall frames=134 rim_px_in_holes=0
FEL36 CLIP chainbound_gaoler death frames=194 rim_px_in_holes=0
FEL36 CLIP chainbound_gaoler guard frames=110 rim_px_in_holes=0
FEL36 CLIP chainbound_gaoler hit frames=62 rim_px_in_holes=0
FEL36 CLIP chainbound_gaoler idle frames=104 rim_px_in_holes=0
FEL36 CLIP chainbound_gaoler move frames=42 rim_px_in_holes=0
FEL36 CLIP chainbound_gaoler pin frames=98 rim_px_in_holes=0
FEL36 CLIP chainbound_gaoler press frames=104 rim_px_in_holes=0
FEL36 CLIP chainbound_gaoler reel frames=134 rim_px_in_holes=0
FEL36 CLIP cinder_droplet attack frames=74 rim_px_in_holes=0
FEL36 CLIP cinder_droplet death frames=122 rim_px_in_holes=0
FEL36 CLIP cinder_droplet hit frames=62 rim_px_in_holes=0
FEL36 CLIP cinder_droplet idle frames=182 rim_px_in_holes=0
FEL36 CLIP cinder_droplet retreat frames=74 rim_px_in_holes=0
FEL36 CLIP cinder_droplet walk frames=36 rim_px_in_holes=0
FEL36 CLIP cinder_ooze attack frames=86 rim_px_in_holes=0
FEL36 CLIP cinder_ooze bloom frames=98 rim_px_in_holes=0
FEL36 CLIP cinder_ooze death frames=122 rim_px_in_holes=0
FEL36 CLIP cinder_ooze hit frames=62 rim_px_in_holes=0
FEL36 CLIP cinder_ooze idle frames=218 rim_px_in_holes=0
FEL36 CLIP cinder_ooze walk frames=48 rim_px_in_holes=0
FEL36 CLIP craghide brace frames=74 rim_px_in_holes=0
FEL36 CLIP craghide cast frames=74 rim_px_in_holes=0
FEL36 CLIP craghide challenge frames=182 rim_px_in_holes=0
FEL36 CLIP craghide death frames=122 rim_px_in_holes=0
FEL36 CLIP craghide hit frames=62 rim_px_in_holes=0
FEL36 CLIP craghide idle frames=194 rim_px_in_holes=0
FEL36 CLIP craghide strike frames=74 rim_px_in_holes=0
FEL36 CLIP craghide walk frames=42 rim_px_in_holes=0
FEL36 CLIP ember_hoarder bite frames=74 rim_px_in_holes=0
FEL36 CLIP ember_hoarder death frames=110 rim_px_in_holes=0
FEL36 CLIP ember_hoarder hit frames=62 rim_px_in_holes=0
FEL36 CLIP ember_hoarder idle frames=134 rim_px_in_holes=0
FEL36 CLIP ember_hoarder kindle frames=110 rim_px_in_holes=0
FEL36 CLIP ember_hoarder move frames=86 rim_px_in_holes=0
FEL36 CLIP ember_tick bite frames=74 rim_px_in_holes=0
FEL36 CLIP ember_tick death frames=110 rim_px_in_holes=0
FEL36 CLIP ember_tick hit frames=62 rim_px_in_holes=0
FEL36 CLIP ember_tick idle frames=134 rim_px_in_holes=0
FEL36 CLIP ember_tick kindle frames=110 rim_px_in_holes=0
FEL36 CLIP ember_tick move frames=86 rim_px_in_holes=0
FEL36 CLIP frostglass_lancer cast frames=116 rim_px_in_holes=0
FEL36 CLIP frostglass_lancer death frames=194 rim_px_in_holes=0
FEL36 CLIP frostglass_lancer guard frames=110 rim_px_in_holes=0
FEL36 CLIP frostglass_lancer hit frames=62 rim_px_in_holes=0
FEL36 CLIP frostglass_lancer idle frames=104 rim_px_in_holes=0
FEL36 CLIP frostglass_lancer jab frames=74 rim_px_in_holes=0
FEL36 CLIP frostglass_lancer lunge frames=134 rim_px_in_holes=0
FEL36 CLIP frostglass_lancer move frames=42 rim_px_in_holes=0
FEL36 CLIP frostglass_lancer pin frames=146 rim_px_in_holes=0
FEL36 CLIP gale_herald call_the_wind frames=146 rim_px_in_holes=0
FEL36 CLIP gale_herald death frames=182 rim_px_in_holes=0
FEL36 CLIP gale_herald gust_bolt frames=98 rim_px_in_holes=0
FEL36 CLIP gale_herald hit frames=62 rim_px_in_holes=0
FEL36 CLIP gale_herald idle frames=104 rim_px_in_holes=0
FEL36 CLIP gale_herald move frames=62 rim_px_in_holes=0
FEL36 CLIP gale_herald still_air frames=110 rim_px_in_holes=0
FEL36 CLIP gallows_roc brace frames=74 rim_px_in_holes=0
FEL36 CLIP gallows_roc cast frames=74 rim_px_in_holes=0
FEL36 CLIP gallows_roc challenge frames=182 rim_px_in_holes=0
FEL36 CLIP gallows_roc death frames=122 rim_px_in_holes=0
FEL36 CLIP gallows_roc hit frames=62 rim_px_in_holes=0
FEL36 CLIP gallows_roc idle frames=194 rim_px_in_holes=0
FEL36 CLIP gallows_roc strike frames=74 rim_px_in_holes=0
FEL36 CLIP gallows_roc walk frames=42 rim_px_in_holes=0
FEL36 CLIP glacial_mirror death frames=182 rim_px_in_holes=0
FEL36 CLIP glacial_mirror guard frames=110 rim_px_in_holes=0
FEL36 CLIP glacial_mirror hit frames=62 rim_px_in_holes=0
FEL36 CLIP glacial_mirror idle frames=104 rim_px_in_holes=0
FEL36 CLIP glacial_mirror move frames=62 rim_px_in_holes=0
FEL36 CLIP glacial_mirror refraction frames=134 rim_px_in_holes=0
FEL36 CLIP gloam_stalker ambush frames=86 rim_px_in_holes=0
FEL36 CLIP gloam_stalker death frames=170 rim_px_in_holes=0
FEL36 CLIP gloam_stalker fade frames=98 rim_px_in_holes=0
FEL36 CLIP gloam_stalker hit frames=62 rim_px_in_holes=0
FEL36 CLIP gloam_stalker idle frames=104 rim_px_in_holes=0
FEL36 CLIP gloam_stalker move frames=62 rim_px_in_holes=0
FEL36 CLIP gloam_stalker slash frames=98 rim_px_in_holes=0
FEL36 CLIP grave_surgeon attack frames=86 rim_px_in_holes=0
FEL36 CLIP grave_surgeon death frames=122 rim_px_in_holes=0
FEL36 CLIP grave_surgeon hit frames=62 rim_px_in_holes=0
FEL36 CLIP grave_surgeon idle frames=218 rim_px_in_holes=0
FEL36 CLIP grave_surgeon treat frames=86 rim_px_in_holes=0
FEL36 CLIP grave_surgeon walk frames=56 rim_px_in_holes=0
FEL36 CLIP grave_surgeon ward frames=86 rim_px_in_holes=0
FEL36 CLIP gust_shrike death frames=122 rim_px_in_holes=0
FEL36 CLIP gust_shrike dive frames=122 rim_px_in_holes=0
FEL36 CLIP gust_shrike hit frames=122 rim_px_in_holes=0
FEL36 CLIP gust_shrike hover frames=122 rim_px_in_holes=0
FEL36 CLIP gust_shrike idle frames=290 rim_px_in_holes=0
FEL36 CLIP gust_shrike move frames=122 rim_px_in_holes=0
FEL36 CLIP gust_shrike talon_rake frames=122 rim_px_in_holes=0
FEL36 CLIP harrier attack frames=80 rim_px_in_holes=0
FEL36 CLIP harrier cast frames=80 rim_px_in_holes=0
FEL36 CLIP harrier death frames=122 rim_px_in_holes=0
FEL36 CLIP harrier hit frames=62 rim_px_in_holes=0
FEL36 CLIP harrier idle frames=176 rim_px_in_holes=0
FEL36 CLIP harrier retreat frames=80 rim_px_in_holes=0
FEL36 CLIP harrier walk frames=48 rim_px_in_holes=0
FEL36 CLIP hoarfrost_seer bolt frames=104 rim_px_in_holes=0
FEL36 CLIP hoarfrost_seer death frames=206 rim_px_in_holes=0
FEL36 CLIP hoarfrost_seer hit frames=62 rim_px_in_holes=0
FEL36 CLIP hoarfrost_seer idle frames=104 rim_px_in_holes=0
FEL36 CLIP hoarfrost_seer land frames=98 rim_px_in_holes=0
FEL36 CLIP hoarfrost_seer mark frames=158 rim_px_in_holes=0
FEL36 CLIP hoarfrost_seer move frames=42 rim_px_in_holes=0
FEL36 CLIP hoarfrost_seer ward frames=110 rim_px_in_holes=0
FEL36 CLIP hollow_mimic block frames=98 rim_px_in_holes=0
FEL36 CLIP hollow_mimic bolt frames=98 rim_px_in_holes=0
FEL36 CLIP hollow_mimic death frames=170 rim_px_in_holes=0
FEL36 CLIP hollow_mimic hit frames=62 rim_px_in_holes=0
FEL36 CLIP hollow_mimic idle frames=104 rim_px_in_holes=0
FEL36 CLIP hollow_mimic mirror frames=110 rim_px_in_holes=0
FEL36 CLIP hollow_mimic move frames=98 rim_px_in_holes=0
FEL36 CLIP iskaldra death frames=122 rim_px_in_holes=0
FEL36 CLIP iskaldra hit frames=62 rim_px_in_holes=0
FEL36 CLIP iskaldra idle frames=242 rim_px_in_holes=0
FEL36 CLIP iskaldra lance frames=122 rim_px_in_holes=0
FEL36 CLIP iskaldra mantle frames=122 rim_px_in_holes=0
FEL36 CLIP iskaldra roar frames=122 rim_px_in_holes=0
FEL36 CLIP iskaldra storm frames=122 rim_px_in_holes=0
FEL36 CLIP iskaldra talon frames=122 rim_px_in_holes=0
FEL36 CLIP iskaldra walk frames=98 rim_px_in_holes=0
FEL36 CLIP last_lamplighter challenge frames=182 rim_px_in_holes=0
FEL36 CLIP last_lamplighter death frames=194 rim_px_in_holes=0
FEL36 CLIP last_lamplighter hit frames=62 rim_px_in_holes=0
FEL36 CLIP last_lamplighter idle frames=104 rim_px_in_holes=0
FEL36 CLIP last_lamplighter last_procession frames=134 rim_px_in_holes=0
FEL36 CLIP last_lamplighter mourning_hook frames=110 rim_px_in_holes=0
FEL36 CLIP last_lamplighter move frames=42 rim_px_in_holes=0
FEL36 CLIP last_lamplighter snuff frames=110 rim_px_in_holes=0
FEL36 CLIP noctyrax breath frames=122 rim_px_in_holes=0
FEL36 CLIP noctyrax claw frames=122 rim_px_in_holes=0
FEL36 CLIP noctyrax coil frames=122 rim_px_in_holes=0
FEL36 CLIP noctyrax death frames=122 rim_px_in_holes=0
FEL36 CLIP noctyrax eclipse frames=122 rim_px_in_holes=0
FEL36 CLIP noctyrax hit frames=62 rim_px_in_holes=0
FEL36 CLIP noctyrax idle frames=290 rim_px_in_holes=0
FEL36 CLIP noctyrax roar frames=122 rim_px_in_holes=0
FEL36 CLIP noctyrax walk frames=84 rim_px_in_holes=0
FEL36 CLIP player attack frames=162 rim_px_in_holes=0
FEL36 CLIP player attack_heavy frames=90 rim_px_in_holes=0
FEL36 CLIP player attack_lash frames=60 rim_px_in_holes=0
FEL36 CLIP player attack_stab frames=50 rim_px_in_holes=0
FEL36 CLIP player attack_thrust frames=70 rim_px_in_holes=0
FEL36 CLIP player block frames=52 rim_px_in_holes=0
FEL36 CLIP player block_shield frames=52 rim_px_in_holes=0
FEL36 CLIP player cast frames=114 rim_px_in_holes=0
FEL36 CLIP player death frames=84 rim_px_in_holes=0
FEL36 CLIP player hit frames=52 rim_px_in_holes=0
FEL36 CLIP player idle frames=104 rim_px_in_holes=0
FEL36 CLIP player shoot frames=74 rim_px_in_holes=0
FEL36 CLIP player shoot_bow frames=74 rim_px_in_holes=0
FEL36 CLIP player shoot_repeater frames=74 rim_px_in_holes=0
FEL36 CLIP player walk frames=82 rim_px_in_holes=0
FEL36 CLIP rime_spitter brace frames=74 rim_px_in_holes=0
FEL36 CLIP rime_spitter cast frames=74 rim_px_in_holes=0
FEL36 CLIP rime_spitter death frames=122 rim_px_in_holes=0
FEL36 CLIP rime_spitter hit frames=62 rim_px_in_holes=0
FEL36 CLIP rime_spitter idle frames=194 rim_px_in_holes=0
FEL36 CLIP rime_spitter strike frames=74 rim_px_in_holes=0
FEL36 CLIP rime_spitter walk frames=38 rim_px_in_holes=0
FEL36 CLIP rime_whelp brace frames=74 rim_px_in_holes=0
FEL36 CLIP rime_whelp cast frames=74 rim_px_in_holes=0
FEL36 CLIP rime_whelp death frames=122 rim_px_in_holes=0
FEL36 CLIP rime_whelp hit frames=62 rim_px_in_holes=0
FEL36 CLIP rime_whelp idle frames=194 rim_px_in_holes=0
FEL36 CLIP rime_whelp strike frames=74 rim_px_in_holes=0
FEL36 CLIP rime_whelp walk frames=38 rim_px_in_holes=0
FEL36 CLIP rimejaw brace frames=74 rim_px_in_holes=0
FEL36 CLIP rimejaw cast frames=74 rim_px_in_holes=0
FEL36 CLIP rimejaw challenge frames=182 rim_px_in_holes=0
FEL36 CLIP rimejaw death frames=122 rim_px_in_holes=0
FEL36 CLIP rimejaw hit frames=62 rim_px_in_holes=0
FEL36 CLIP rimejaw idle frames=194 rim_px_in_holes=0
FEL36 CLIP rimejaw strike frames=74 rim_px_in_holes=0
FEL36 CLIP rimejaw walk frames=42 rim_px_in_holes=0
FEL36 CLIP roc_fledgling brace frames=74 rim_px_in_holes=0
FEL36 CLIP roc_fledgling cast frames=74 rim_px_in_holes=0
FEL36 CLIP roc_fledgling death frames=122 rim_px_in_holes=0
FEL36 CLIP roc_fledgling hit frames=62 rim_px_in_holes=0
FEL36 CLIP roc_fledgling idle frames=194 rim_px_in_holes=0
FEL36 CLIP roc_fledgling strike frames=74 rim_px_in_holes=0
FEL36 CLIP roc_fledgling walk frames=36 rim_px_in_holes=0
FEL36 CLIP slag_mortar brace frames=110 rim_px_in_holes=0
FEL36 CLIP slag_mortar death frames=182 rim_px_in_holes=0
FEL36 CLIP slag_mortar hit frames=62 rim_px_in_holes=0
FEL36 CLIP slag_mortar idle frames=104 rim_px_in_holes=0
FEL36 CLIP slag_mortar land frames=74 rim_px_in_holes=0
FEL36 CLIP slag_mortar lob frames=146 rim_px_in_holes=0
FEL36 CLIP slag_mortar move frames=42 rim_px_in_holes=0
FEL36 CLIP slag_mortar scatter frames=98 rim_px_in_holes=0
FEL36 CLIP stoneback_mite brace frames=74 rim_px_in_holes=0
FEL36 CLIP stoneback_mite cast frames=74 rim_px_in_holes=0
FEL36 CLIP stoneback_mite death frames=122 rim_px_in_holes=0
FEL36 CLIP stoneback_mite hit frames=62 rim_px_in_holes=0
FEL36 CLIP stoneback_mite idle frames=194 rim_px_in_holes=0
FEL36 CLIP stoneback_mite strike frames=74 rim_px_in_holes=0
FEL36 CLIP stoneback_mite walk frames=36 rim_px_in_holes=0
FEL36 CLIP storm_cantor broken_rhythm frames=116 rim_px_in_holes=0
FEL36 CLIP storm_cantor call_the_spark frames=122 rim_px_in_holes=0
FEL36 CLIP storm_cantor challenge frames=182 rim_px_in_holes=0
FEL36 CLIP storm_cantor death frames=218 rim_px_in_holes=0
FEL36 CLIP storm_cantor hit frames=62 rim_px_in_holes=0
FEL36 CLIP storm_cantor idle frames=104 rim_px_in_holes=0
FEL36 CLIP storm_cantor lay_the_choir frames=122 rim_px_in_holes=0
FEL36 CLIP storm_cantor move frames=52 rim_px_in_holes=0
FEL36 CLIP storm_cantor peal frames=146 rim_px_in_holes=0
FEL36 CLIP tharokh brace frames=128 rim_px_in_holes=0
FEL36 CLIP tharokh breath frames=128 rim_px_in_holes=0
FEL36 CLIP tharokh claw frames=128 rim_px_in_holes=0
FEL36 CLIP tharokh death frames=122 rim_px_in_holes=0
FEL36 CLIP tharokh faultline frames=128 rim_px_in_holes=0
FEL36 CLIP tharokh hit frames=62 rim_px_in_holes=0
FEL36 CLIP tharokh idle frames=290 rim_px_in_holes=0
FEL36 CLIP tharokh roar frames=128 rim_px_in_holes=0
FEL36 CLIP tharokh walk frames=82 rim_px_in_holes=0
FEL36 CLIP vaeloryx death frames=122 rim_px_in_holes=0
FEL36 CLIP vaeloryx dive frames=98 rim_px_in_holes=0
FEL36 CLIP vaeloryx gale frames=122 rim_px_in_holes=0
FEL36 CLIP vaeloryx guard frames=60 rim_px_in_holes=0
FEL36 CLIP vaeloryx hit frames=62 rim_px_in_holes=0
FEL36 CLIP vaeloryx idle frames=242 rim_px_in_holes=0
FEL36 CLIP vaeloryx pull frames=122 rim_px_in_holes=0
FEL36 CLIP vaeloryx roar frames=122 rim_px_in_holes=0
FEL36 CLIP vaeloryx walk frames=86 rim_px_in_holes=0
FEL36 CLIP veilbound_acolyte attack frames=74 rim_px_in_holes=0
FEL36 CLIP veilbound_acolyte cast frames=110 rim_px_in_holes=0
FEL36 CLIP veilbound_acolyte death frames=122 rim_px_in_holes=0
FEL36 CLIP veilbound_acolyte hit frames=62 rim_px_in_holes=0
FEL36 CLIP veilbound_acolyte idle frames=218 rim_px_in_holes=0
FEL36 CLIP veilbound_acolyte walk frames=60 rim_px_in_holes=0
FEL36 CLIP vyraketh cinderfall frames=122 rim_px_in_holes=0
FEL36 CLIP vyraketh crownfire frames=116 rim_px_in_holes=0
FEL36 CLIP vyraketh death frames=122 rim_px_in_holes=0
FEL36 CLIP vyraketh hit frames=62 rim_px_in_holes=0
FEL36 CLIP vyraketh idle frames=242 rim_px_in_holes=0
FEL36 CLIP vyraketh kindle frames=84 rim_px_in_holes=0
FEL36 CLIP vyraketh maw frames=104 rim_px_in_holes=0
FEL36 CLIP vyraketh roar frames=122 rim_px_in_holes=0
FEL36 CLIP vyraketh walk frames=90 rim_px_in_holes=0
FEL36 CLIP warden attack frames=110 rim_px_in_holes=0
FEL36 CLIP warden death frames=122 rim_px_in_holes=0
FEL36 CLIP warden hit frames=62 rim_px_in_holes=0
FEL36 CLIP warden idle frames=194 rim_px_in_holes=0
FEL36 CLIP warden walk frames=78 rim_px_in_holes=0
FEL36 CLIP wick_shade brace frames=74 rim_px_in_holes=0
FEL36 CLIP wick_shade cast frames=74 rim_px_in_holes=0
FEL36 CLIP wick_shade death frames=122 rim_px_in_holes=0
FEL36 CLIP wick_shade hit frames=62 rim_px_in_holes=0
FEL36 CLIP wick_shade idle frames=194 rim_px_in_holes=0
FEL36 CLIP wick_shade strike frames=74 rim_px_in_holes=0
FEL36 CLIP wick_shade walk frames=38 rim_px_in_holes=0
FEL36 CLIP zekarion breath frames=110 rim_px_in_holes=0
FEL36 CLIP zekarion call frames=110 rim_px_in_holes=0
FEL36 CLIP zekarion charge frames=110 rim_px_in_holes=0
FEL36 CLIP zekarion claw frames=110 rim_px_in_holes=0
FEL36 CLIP zekarion death frames=122 rim_px_in_holes=0
FEL36 CLIP zekarion hit frames=62 rim_px_in_holes=0
FEL36 CLIP zekarion idle frames=218 rim_px_in_holes=0
FEL36 CLIP zekarion roar frames=110 rim_px_in_holes=0
FEL36 CLIP zekarion walk frames=94 rim_px_in_holes=0
```

</details>

The clip rasters and per-batch logs are under `/private/tmp/labyrinth_codex/fel-37/clip-final`. The headless replays and input comparisons are under `census33-verified`, `census35-verified` and `census35-clock`.

## Reproduction

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-37
proof=/private/tmp/labyrinth_codex/fel-37
run=(python3 tools/godot_task_runner.py --task-id fel-37 --stream -- godot)

tools/fel37/headless.sh ../p6bis "$proof/headless-repeat"
tools/fel37/census.sh ../p6bis "$proof/census-repeat"
FEL37_CENSUS_VARIANTS=35 FEL37_SYNC_CLOCK=1 tools/fel37/census.sh ../p6bis "$proof/census-clock-repeat"
tools/fel37/native.sh ../release "$proof/native-dry-repeat" --dry-run
fixture="$(python3 tools/fel36/native_media.py fixture "$proof/native-dry-repeat/fixture.log")"
python3 tools/fel37/proof.py shader
"${run[@]}" --headless --fixed-fps 60 --path . --script tools/fel37/counts.gd -- "$fixture" 0
python3 tools/fel37/proof.py topology "$proof/../fel-36/final/clips-e/noctyrax/front/eclipse/0018.png"

FEL13_MODE=focused "${run[@]}" --headless --path . --script tools/fel13/session.gd
for script in tools/fel02/focused.gd tools/rd02/focused_checks.gd tests/board_surface_presentation_test.gd tools/fel33/motion.gd tools/fel35/motion.gd tools/fel35/review_2.gd; do
  "${run[@]}" --headless --fixed-fps 60 --path . --script "$script"
done
for project in . ../p6bis; do
  for mode in off window always; do
    FEL26_PARITY=1 FEL26_AUDIT=1 FEL13_FIXTURE=P3 FEL13_MODE=dry FEL13_SIDE=branch LABYRINTH_OCCLUDER_EDGE="$mode" \
      "${run[@]}" --headless --path "$project" --script res://tools/fel13/session.gd
  done
  "${run[@]}" --headless --path "$project" --script res://tests/combat_board_projection_test.gd
  "${run[@]}" --headless --path "$project" --script res://tools/rd02/silhouette_proof.gd
done
"${run[@]}" --headless --fixed-fps 60 --path ../p6bis --script res://tools/fel33/motion.gd
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
GIT_OPTIONAL_LOCKS=0 GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.fsmonitor GIT_CONFIG_VALUE_0=false \
  python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$proof/python-default-repeat"
```

## Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-37 && \
  tools/fel37/native.sh ../release /private/tmp/labyrinth_codex/fel-37/native-owner
```

The launcher uses `tools/visual_probe_runner.py` at 1920×1080, 100% UI scale, and `LABYRINTH_CEL_LOOK=all`. It prepares and verifies a depth-4 Vaeloryx encounter, records the three native idle timings, and pairs the approved gallery, depth-4 rest and both census capture rosters against `de76d25b0`. It writes timings under `native-owner/{base,reference,branch}/idle/`, the gallery and encounter pairs to `native-owner/comparison/`, and the census pairs to `native-owner/census/{fel33,fel35}/comparison/`. Each pair includes a full frame and 3× crops. Pixel gates compare decoded RGBA bytes.

To launch the same encounter interactively, use the generated fixture's `launch_command`, or run the following command.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-37 && \
  python3 tools/inspection_fixture.py --task-id fel-37 --run-id fel37-vaeloryx-inspect \
    --manifest /private/tmp/labyrinth_codex/fel-37/vaeloryx-inspect.json --launch \
    --scenario dragon --dragon-id vaeloryx --dragon-depth 4 --dragon-case encounter
```

The interleaved CAP09 route commands use fresh output directories.

```bash
proof=/private/tmp/labyrinth_codex/fel-37
(cd /Users/borgerding/workspace/Labyrinth.worktrees/release && python3 tools/smoke_recording/record.py --out "$proof/smoke-off-1")
(cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-37 && python3 tools/smoke_recording/record.py --out "$proof/smoke-branch-1" --compare "$proof/smoke-off-1")
(cd /Users/borgerding/workspace/Labyrinth.worktrees/release && python3 tools/smoke_recording/record.py --out "$proof/smoke-off-2")
(cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-37 && python3 tools/smoke_recording/record.py --out "$proof/smoke-branch-2" --compare "$proof/smoke-off-2")
```

```text
Inspection fixture verified.
FEL37 NATIVE DRY idle_sides=3 idle_frames=240 rest_sides=2 gallery_per_side=68 PASS
```

Dry evidence, command lines and capture rosters are under `/private/tmp/labyrinth_codex/fel-37/native-plan-verified`. The sandbox has no window server. The launchers were dry-run headlessly. Real renderer output, the p50 and p99 gates, the CAP09 cohort gates and independent visual inspection are pending.

## Chosen defaults

- Debug fixtures use fel-35's board dimensions, actor positions and HP. The isolated test uses fel-36's gallery board. Counters settle for 16 frames, then sample 60 idle frames or 30 action phases at 60 Hz. The Vaeloryx controls use the depth-4 saved encounter.
- The native timing probe samples 239 rendered frame intervals after a 60-frame warm-up. It inherits the 240-frame Movie Maker duration, allows 600 frames to settle the encounter and rejects intervals of 500 ms or more as invalid delivery. PNG readback follows timing. The native probes use the existing 240-second fixture and 3,600-second census timeouts.
- Paired still proof uses fixed 60 Hz presentation time and deterministic dragon particle seeds derived from seed 37 and the actor renderer name. Proof crops retain 12 source pixels of context and upscale by nearest neighbor. The model topology probe inherits the exhaustive 3×3 grid test and uses seed 37 for 500 larger grids.
- The renderer's internal cache holds 32 stepped idle rasters per live source. Compute supports up to 1,024 texels per axis, uses 128 lanes with eight texels per lane, and merges local bands of 256 rows.

## Open issues

- Reference action polling is retained to keep fade timing. Uncovered actions can still run the CPU rim coverage pass. Their action rasters and atlas requests stayed at zero in the isolated melee probe.
- Native shader execution, whole-frame pixel parity and the frame-time targets require the design owner's windowed run. Dummy-renderer output describes submitted state and software models.
- `parallel_task.py status` showed empty task-contract metadata in this worktree. The acceptance record above follows the supplied high-risk brief. The owner owns contract metadata, Git writes and review.
- No `TODO_DESIGN` placeholders were needed.
