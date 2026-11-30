# fel-38 implementation and proof

Risk tier is high. The changes are uncommitted on `codex/fel-38` at `9dedbe17e`. The native launchers compare the branch with `../fel-37` at `9dedbe17e`. The full launcher also retains the feature-off timing control at `../release` (`beeec56ef`).

| Decision | Implementation and evidence |
| --- | --- |
| 1. Preserve appearance and cadence | The fresh modeled rest comparison matched all 90 takes. All 33,284 archived clip poses matched when reclassified with the branch classifier. The existing visibility, fade, and draw-order witnesses passed. The native alternating-opening probe checks the mask on the very frame a new source pose is drawn. Native parity and cadence are pending. |
| 2. Remove the 3D host | `RimHoleMasks` is a plain Node. Live cache misses first submit a non-presenting 2D draw for the body viewports and their dragon display composites. The ordinary board draw follows the main RenderingDevice callback. Static jobs need no viewport draw. Jobs and retirements are ordered on the render-server queue, with the existing reusable batch slots, scratch buffers, 32-byte push constants, and 4,096-step walk budget. The source scan and the live fight-tree scan passed. |
| 3. Match Compatibility coverage | The production software painter applies unconditional fragment alpha multipliers from float uniforms and follows the inherited or explicit texture repeat mode with shifted UVs. It addresses each tap independently for nearest and bilinear sampling. The ring opens at opacity `0.60` and the repeat-enabled mesh matches the unshifted ring at a one-texture-width offset. |
| 4. Invalidate on shader coverage inputs | Shader declarations supply regular, instance, and default-texture uniforms. A cached dependency analysis follows writes and controlling branches from fragment alpha, vertex position, UV, point size, and discard. It tracks component reads and conservatively retains declared uniforms for syntax outside the analysis. Iskaldra's RGB writes and their controlling glow inputs never reach alpha, so changing the shipped glow across 60 samples builds zero masks. The instance and default-texture overrides each trigger one build. |
| 5. Reuse Compatibility output | Each source owns one `ImageTexture` and updates its pixels in place. A changed pose can write that same texture 2,999 times across 3,000 samples. The headless dummy backend ignores texture updates, so its proof path also mirrors the current pixels into the dummy image. |
| 6. Gate native archives | Short, full, and standalone census archives have explicit required log paths. Empty files fail along with absent files. The full and short gate includes the fixture log. Standalone census consumes replay records and has no fixture-generation log. The gate strips terminal escapes and reports the exact known shutdown message and origin from the feature-off idle runs as pre-existing. Both native launchers apply the gate before comparing. All 11 archive controls passed. |

Godot 4.6.1 queues render-thread callables outside the viewport draw loop. The extra 2D submission makes live alpha available before compute and leaves other scene viewports' pending updates for the ordinary draw. The output uses the engine's `Texture2DRD` binding. [Render-server draw order](https://raw.githubusercontent.com/godotengine/godot/4.6.1-stable/servers/rendering/rendering_server_default.cpp) · [Texture2DRD documentation](https://docs.godotengine.org/en/4.6/classes/class_texture2drd.html) · [Godot compute texture demo](https://godotengine.org/asset-library/asset/2764) · [Default-texture uniform handling](https://github.com/godotengine/godot/blob/4.6.1-stable/scene/resources/shader.cpp#L141-L168)

## Files changed

- `scripts/board_occlusion_alpha.gd`, `scripts/board_occlusion_sources.gd`, and `scripts/board_occlusion_silhouettes.gd` for render scheduling, coverage, texture reuse, and the cache node type.
- `tools/fel37/{native.sh,census.sh,headless.sh,proof.py}` for the reference pin, task-runner isolation, archive checks, and matched mean timing.
- `tools/fel37/{revision1.gd,revision2.gd,phases.gd,stamp_cost.gd}` for the plain cache node and render-thread batch witnesses.
- `tools/fel38/{coverage.gd,gate_archive.py,same_frame.gd,same_frame_contract.json,result.md}` for the requested witnesses and handoff.

## Headless proof

The paired regression witness ran through the task runner on both projects. Branch exit was zero. The reference failed all seven checks.

```text
FEL38 COMPAT_OPACITY before=1.0 opening=0.0 oracle=0.0 PASS
FEL38 STAMP_INSTANCE rebuilds=1 PASS
FEL38 STAMP_DEFAULT_TEXTURE rebuilds=1 PASS
FEL38 COMPAT_TEXTURES distinct=1 frames=3000 rebuilds=2999 PASS
FEL38 COMPAT_WRAP wrapped_hole=1.0 expected=1 PASS
FEL38 GLOW_RGB builds=0 samples=60 materials=2 stamp_revisions=0 PASS
FEL38 NO_3D tree_hits=0 source_hits=0 PASS
FEL38 GATE_ARCHIVE cases=11 PASS
FEL38 SAME_FRAME headless_fixture=ready
```

Reference results were `opening=1.0`, `rebuilds=0` for both uniform changes, `distinct=3000`, `wrapped_hole=0.0`, `builds=60` for glow, `source_hits=11`, and `FEL38 GATE_ARCHIVE cases=11 FAIL`. The archive witness also checked a clean archive, the matched pre-existing shutdown error, a mismatched origin, missing idle and census runner logs, a fixture error, a missing short fixture log, and standalone census failures. An archived native short run from `9dedbe17e` was rejected with `FEL37 NATIVE_ERRORS side=branch count=8 missing=0 preexisting=0 FAIL`.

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
FEL37 SHADER shader_loop_max=0 PASS
FEL37 PUSH_CONSTANTS shader_bytes=32 host_bytes=32 dispatch_sites=1 PASS
FEL37 TOPOLOGY exhaustive_3x3=512 seeded_13x17=500 changed=0
FEL37 EXTERIOR_WITNESS steps=4905 reference_budget=4096 kept=1 PASS
FEL37 BUDGET regions=3834 exhausted_samples=0 mismatches=0 PASS
FEL37 BUDGET_ORACLE_WITNESS exhausted_samples=4825 kept=true
```

All 68 `FEL36 HOLES` lines ended in `after=0`. All 309 `FEL36 CLIP` lines ended in `rim_px_in_holes=0`. Rest rasters were generated fresh on each project. Clip body rasters came from the existing fel-37 matched archive and the branch regenerated their hole masks. [Full model log](/private/tmp/labyrinth_codex/fel-38/model.log) · [Rest manifest](/private/tmp/labyrinth_codex/fel-38/model/rest/rest-proof.json)

```text
FEL37 BATCH deferred_alive=true reused=true PASS
FEL37 COMPAT_RASTER gap_open=true PASS
FEL37 BUDGET_WITNESS sample=(2,3) kept=true PASS
FEL37 STAMP undo_fade rebuilds=2 stale=0 PASS
FEL37 LIFETIME static_after_room=0 PASS
FEL37 COMPAT_RASTER sprite_gap_open=true mesh_gap_open=true PASS
FEL37 COMPAT_FILTER fractional mismatches=0 PASS
FEL37 STAMP hidden_bone rebuilds=2 stale=0 PASS
FEL37 STAMP shader_param rebuilds=2 stale=0 PASS
FEL37 RETIRE queued_job stale_free=0 PASS
FEL37 RETIRE bound_rim stale_free=0 PASS
FEL37 PHASE_ROSTER units=45 stepped=19 longest=bile_bloomer max_cycle=28
FEL37 PHASES_SCOPE stock_stepped=0 exercised_stepped=28 other_builds_60f=164 warmup_frames=336
FEL37 PHASES max_cycle=28 retained=28 steady_builds_60f=0 PASS
FEL37 COUNTS held_idle frames=60 atlas_updates=0 hole_mask_builds=0 shader_loop_max=0
FEL37 COUNTS vaeloryx_depth4 frames=60 atlas_updates=0 hole_mask_builds=159 shader_loop_max=0
FEL37 VISIBILITY samples=50 changed=0
REG gear_stamp_changed=true zoom_changed_rect=true zoom_reused_stamp=true illusion_has_own_texture=true preview_has_team_rim=false
REG atlas_regions_2_sprites_3_builds=2
SAVE_QUIT start builds=21 connected=true
SAVE_QUIT title=true cache_alive=false callback_connected=false
FEL37 STAMP_COST side=reference case=vaeloryx_depth4 frames=60 actors=3 avg_usec=570.05 p50_usec=554 p95_usec=707
FEL37 STAMP_COST side=branch case=vaeloryx_depth4 frames=60 actors=3 avg_usec=616.02 p50_usec=604 p95_usec=726
```

The stamp timing covers headless CPU work for three source stamps. The measured branch mean was about 46 µs higher. The native idle budget covers the full frame.

```text
FEL13 FOCUSED PASS checks=42 failures=0
FEL02 FOCUSED PASS checks=122 failures=0
RD02 FOCUSED: PASS (5472 checks, 0 failures)
TEST RESULT: PASS board surface presentation
FEL35 MOTION clip_frames=240 live_frames=12 fade_frames=8 depth=1 self_excluded=1 moving_cover=pass death=pass PASS
FEL35 F33_FOREGROUND_MOVING dots_on_front_body_px=0
FEL35 F33_HOVER_DIM alpha_floor=0.300 alpha_dots=0.300 equal=true
FEL35 R2_THROW blocker_order=paint rim_above_airborne=true dots_above_rim=true
FEL35 R2_DISSOLVE blocker_retired_at_frame=0 dissolve_start=0 checker_px_after=0 evidence=shader-count
FEL35 R2_ATLAS held_pose_updates_per_120_frames=1
FEL35 R2_ATLAS_PADDING overlap=true binding=false
ENEMY INTENT TOP EDGE PROBE: PASS
```

UI identity lint reported `Ran 25 tests in 7.088s` and `OK`. Rules text lint reported `Ran 3 tests in 0.087s` and `OK`. The Python default group selected 23 of 59 modules and reported `Ran 196 tests in 29.874s` and `OK`. Its first pass, concurrent with clip replay, reported three program-runner assertion failures after the parent process timed out. The isolated 42-test runner module passed on both projects, and the default group passed after clip replay finished. The optional timing-cache write to read-only Git metadata was denied. Full suites were outside this round. [Final default-group log](/private/tmp/labyrinth_codex/fel-38/python-default-final.log)

The following findings reproduced on the untouched `9dedbe17e` project. The sources and assertions are unchanged.

- Fel-33 motion exited 1 with `ERROR: FEL33 MOTION effect-only action must hide the actor without rebuilding the prop checker`.
- Combat-board projection exited 1 with parent-signature parse errors for `_draw_contact_pool` and `_draw_iso_ground_shadow`, followed by `COMBAT BOARD PROJECTION TEST: FAIL (1 errors)`.
- The legacy RD02 silhouette proof exited 1 because the script references missing `OBJECT_ON` and `OBJECT_OFF` constants.
- Show-all intent exited 1 with `ERROR: Show-all proof should exercise an enemy health bar beneath another enemy's contextual intent layer` and `ERROR: Show-all proof should visibly expose the active intent control and shortcut`.
- RD02 exited zero. Both project logs contain `SHADER ERROR: Expected a positive integer constant.` and exit-resource diagnostics. The headless runs also reported the sandbox's `get_system_ca_certificates` diagnostic.

## Reproduction

Run from the prepared worktree. Use new output directories for additional archives.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-38
out=/private/tmp/labyrinth_codex/fel-38
previous=/private/tmp/labyrinth_codex/fel37-review-proof
lab=/private/tmp/labyrinth_codex/fel-37
r=(python3 tools/godot_task_runner.py --task-id fel-38 --stream -- godot --headless --fixed-fps 60)
mkdir -p "$out"
LABYRINTH_CEL_LOOK=all "${r[@]}" --path . --script "$PWD/tools/fel38/coverage.gd"
LABYRINTH_CEL_LOOK=all "${r[@]}" --path ../fel-37 --script "$PWD/tools/fel38/coverage.gd"
"${r[@]}" --path . --script tools/fel38/same_frame.gd
python3 tools/fel38/gate_archive.py
python3 tools/fel38/gate_archive.py --proof ../fel-37/tools/fel37/proof.py
python3 tools/fel37/proof.py native-errors "$lab/result3-native-short" --archive-mode short

FEL37_CLIP_REFERENCE="$lab/clip-proof" FEL37_CLIP_RASTERS="$lab/clip-final" \
  tools/fel37/headless.sh ../fel-37 "$out/model"
python3 tools/fel37/proof.py shader
python3 tools/fel37/proof.py topology "$lab/../fel-36/final/clips-e/noctyrax/front/eclipse/0018.png"
python3 tools/fel37/budget.py compare "$lab/feedback1/budget-regions" "$previous/budget-witness.png"
"${r[@]}" --path . --script tools/fel37/revision1.gd -- "$previous/budget-witness.png"
"${r[@]}" --path . --script tools/fel37/revision2.gd

tools/fel37/native.sh ../release "$out/native-short-dry" --short --dry-run
tools/fel37/native.sh ../release "$out/native-full-dry" --dry-run
fixture="$(python3 tools/fel36/native_media.py fixture "$out/native-full-dry/fixture.log")"
LABYRINTH_CEL_LOOK=all "${r[@]}" --path . --script tools/fel37/counts.gd -- "$fixture" 0
LABYRINTH_CEL_LOOK=all "${r[@]}" --path . --script tools/fel37/phases.gd -- "$fixture"
for side in reference branch; do
  project=.
  if [[ "$side" == reference ]]; then project=../fel-37; fi
  LABYRINTH_CEL_LOOK=all "${r[@]}" --path "$project" --script "$PWD/tools/fel37/stamp_cost.gd" -- "$fixture" "$side"
done
sed 's|/private/tmp/labyrinth_codex/rd-02|/private/tmp/labyrinth_codex/fel-38/silhouette-proof|' \
  tools/rd02/silhouette_proof.gd > "$out/silhouette-proof.gd"
"${r[@]}" --path . --script "$out/silhouette-proof.gd"
for script in registration visibility save_quit; do
  sed 's/: SubViewport/: Node/g' "$previous/$script.gd" > "$out/$script.gd"
  LABYRINTH_CEL_LOOK=all "${r[@]}" --path . --script "$out/$script.gd" -- "$fixture"
done
FEL13_MODE=focused "${r[@]}" --path . --script tools/fel13/session.gd
for script in tools/fel02/focused.gd tools/rd02/focused_checks.gd tests/board_surface_presentation_test.gd \
  tools/fel33/motion.gd tools/fel35/motion.gd tools/fel35/review.gd tools/fel35/review_2.gd \
  tests/combat_board_projection_test.gd tests/enemy_intent_top_edge_probe.gd; do
  "${r[@]}" --path . --script "$script"
done
LABYRINTH_INTENT_PROBE_STATE=show_all "${r[@]}" --path . --script tests/enemy_intent_top_edge_probe.gd
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
GIT_OPTIONAL_LOCKS=0 GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.fsmonitor GIT_CONFIG_VALUE_0=false \
  python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$out/python-default-final"
```

The two native dry archives finished with exit zero.

```text
FEL37 NATIVE DRY idle_sides=0 idle_frames=0 rest_sides=2 gallery_per_side=4 PASS
FEL37 NATIVE DRY idle_sides=3 idle_frames=240 rest_sides=2 gallery_per_side=68 PASS
```

[Short dry archive](/private/tmp/labyrinth_codex/fel-38/native-short-dry.log) · [Full dry archive](/private/tmp/labyrinth_codex/fel-38/native-full-dry.log) · [Verified depth-4 fixture manifest](/private/tmp/labyrinth_codex/fel-38/native-full-dry/vaeloryx-fixture.json)

## Proof for the design owner

Run in a window-server session. Both launchers default to `../fel-37` and validate the reference commit. The one-frame probe captures the first open and closed samples at 1920×1080 and checks the sampled texel every presented frame.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-38 && \
  tools/fel37/native.sh ../release /private/tmp/labyrinth_codex/fel-38/native-short --short

cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-38 && \
  tools/fel37/native.sh ../release /private/tmp/labyrinth_codex/fel-38/native-full

cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-38 && \
  python3 tools/visual_probe_runner.py tools/fel38/same_frame.gd --task-id fel-38 --no-headless \
    --display-driver macos --audio-driver Dummy --rendering-method mobile --rendering-driver metal \
    --expect-size 1920x1080 --proof-contract tools/fel38/same_frame_contract.json \
    --result-manifest /private/tmp/labyrinth_codex/fel-38/same-frame-metal.json

cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-38 && \
  python3 tools/visual_probe_runner.py tools/fel38/same_frame.gd --task-id fel-38 --no-headless \
    --display-driver macos --audio-driver Dummy --rendering-method gl_compatibility --rendering-driver opengl3_angle \
    --expect-size 1920x1080 --proof-contract tools/fel38/same_frame_contract.json \
    --result-manifest /private/tmp/labyrinth_codex/fel-38/same-frame-compatibility.json
```

For the interleaved idle runs, the full launcher has already generated the fixture and built the cel assets. Use the same feature-off, reference, and candidate order from the brief.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-38 && (
  out=/private/tmp/labyrinth_codex/fel-38
  fixture="$(python3 tools/fel36/native_media.py fixture "$out/native-full/fixture.log")" || exit 1
  export LABYRINTH_CEL_LOOK=all LABYRINTH_PROBE_WINDOW=1
  take=0
  for side in base reference branch branch reference base; do
    take=$((take+1))
    case "$side" in
      base) project=../release ;;
      reference) project=../fel-37 ;;
      branch) project=. ;;
    esac
    folder="$out/idle-timing/$take-$side"
    mkdir -p "$folder"
    export FEL35_MOTION_OUT="$folder"
    python3 tools/visual_probe_runner.py tools/fel37/encounter.gd --project "$project" --task-id fel-38 \
      --no-headless --display-driver macos --audio-driver Dummy --attempts 1 --timeout 240 \
      --godot "$PWD/tools/fel35/movie_godot.sh" --expect-size 1920x1080 \
      --proof-contract "$PWD/tools/fel37/idle_contract.json" --result-manifest "$folder/manifest.json" \
      -- "$fixture" "$folder/times.json" > "$folder/runner.log" 2>&1
    printf 'IDLE %s %s exit=%s\n' "$take" "$side" "$?"
  done
)
```

The short launcher records gallery and rest takes under `native-short/{reference,branch}`. The full launcher records gallery, rest, idle, and census takes under `native-full`. Each main archive has `fixture.log`. Paired captures go under `comparison/` when the archive clears the error gate. The alternating-frame PNGs are `fel38-mask-closed.png` and `fel38-mask-open.png` in each visual runner home. The result manifests report their absolute paths.

## Chosen defaults

- The native scheduling witness uses a synthetic 9×9 ring and 12 alternating poses. Its debug image starts at `(240, 240)` with a 32× zoom. It captures the first two poses.
- The headless coverage fixture uses the review's 9×9 ring and alternates the reuse witness by one texel. Iskaldra's existing asynchronous bake gets up to 300 headless process frames, with a 10 ms pause when its worker is pending.
- The native archive witness uses isolated temporary directories and synthetic log text. All probe capture and log paths are outside gameplay data.

## TODO_DESIGN and open issues

No `TODO_DESIGN` placeholders were needed. The historical `.codex/tasks/briefs/fel-37.md` was absent in both worktrees. The checked-in fel-37 report and the supplied review and task brief were available.

Actual Metal and Compatibility rendering, same-frame GPU ordering, and interleaved idle timing remain open. The live-cache path adds one non-presenting submission on changed live inputs. The idle run must confirm the cost against the 21.65–22.06 ms reference means. Separate render-thread mode is unverified. Godot can defer its post-draw signal in that mode, while the shipped project uses the default rendering thread model.

The pinned reference has historically logged the native 3D/canvas uniform mismatch. If it repeats, the strict archive gate reports those reference errors and blocks comparison even if the candidate's logs are clean. The reference and candidate captures and raw timing files remain available in the archive.
