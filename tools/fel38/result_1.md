# fel-38 feedback 1

The fixes are uncommitted on `codex/fel-38` at `0169e48af`. The safe-thread path still submits the live inputs with the existing non-presenting draw. The director's native measurements apply to `0169e48af`. That run reported five identical takes, zero same-frame mismatches on Metal and Compatibility, zero branch errors, and branch idle means of 21.07 and 21.33 ms.

## Fixes and witnesses

| Fix | Implementation | Witness |
| --- | --- | --- |
| 1. Thread model | `scripts/board_occlusion_sources.gd:839` selects the backend and logs it once at the first cache startup. Only setting 1 with an inline render thread can use compute. The one-time thread check also covers the engine's command-line override. `scripts/board_occlusion_sources.gd:1125` guards the offscreen draw. Compatibility handles the masks on other thread models. | `FEL38 THREAD model=separate setting=2 gpu=false software=true nested_draw_callbacks=0 PASS`. Setting 1 with the engine's separate override also reported zero callbacks and exited zero. |
| 2. TIME alpha | `scripts/board_occlusion_sources.gd:333` excludes timed coverage from the body show-through roster. `scripts/board_occlusion_sources.gd:732` logs once per source and shader. `scripts/board_occlusion_sources.gd:992` skips the mask and signals runtime eligibility changes. `scripts/board_occlusion_silhouettes.gd:355`, `:726`, and `:893` retire the x-ray and refresh the body and dotted-outline contributors while retaining ordinary body occlusion. | `FEL38 TIME rgb_kept=true holes_suppressed=true builds=0 board_legacy=true PASS`. |
| 3. Stamp inputs | `scripts/board_occlusion_alpha.gd:150` accepts the Godot precision modifiers and array extents before or after the name. `scripts/board_occlusion_alpha.gd:307` retains all lanes for indexed reads. The stamp compares complete array values. `scripts/board_occlusion_sources.gd:684` invalidates coverage globals on every sample. There are no tracked global writers in the shipped rim sources. | `FEL38 STAMP_FORMS precision=1 indexed=1 prefix_array=1 suffix_array=1 global=2 PASS`. |
| 4. Compatibility parity | `scripts/board_occlusion_alpha.gd:270` recognizes both operand orders of the equivalent alpha assignment, including the ALPHA forms. `scripts/board_occlusion_alpha.gd:417` uses the engine's scaled UV transform for the Compatibility mask. The legacy action raster retains its original UV behavior. | `FEL38 COMPAT_FORMS open=[1, 1, 1, 1, 1, 1] uv_mismatches=0 PASS`. |
| 5. Mode restoration | `scripts/board_occlusion_sources.gd:1125` leaves undersized targets unarmed, explicitly restores disabled sources, and checks the viewport registry again before restoring a RID. `scripts/board_occlusion_sources.gd:1166` reads the native render target size when available because Godot clamps the SubViewport size property. | `FEL38 MODES during=[[0, 1, 0]] restored=[0, 0, 1] freed_removed=true PASS`. The reference logged `ERROR: Parameter "viewport" is null.`. |
| 6. Failed compute | `scripts/board_occlusion_sources.gd:1006` prepares the pipeline once before selecting a backend and uses software immediately on failure. `scripts/board_occlusion_sources.gd:1028` checks the queued and completed revisions separately. `scripts/board_occlusion_alpha.gd:1215` advances completion only after a build submits and clears the queued revision so a missing source texture can retry. | `FEL38 COMPUTE_RETRY transient=[attempts=2 lookup=2 writes=1 prepares=1 software=false] pipeline=[attempts=1 lookup=0 writes=0 prepares=1 software=true] PASS`. |
| 7. Native gate | `tools/fel37/proof.py:79` strips ANSI styling, detects `SHADER ERROR:`, and requires an exact same-take base shutdown diagnostic with the same origin. Reference-only diagnostics go into `comparison/native-errors.json` and comparison continues. `tools/fel37/native.sh:20` keeps the reference runner diagnostic separate and `:26` accepts descendants of `beeec56ef`. `tools/fel37/census.sh:57` applies the corresponding policy to its reference side. | `FEL38 GATE_ARCHIVE cases=16 PASS`. The pinned reference replay reported `FEL38 GATE_REPLAY reference_errors=8 branch_errors=0 comparison_exit=0 PASS`. |

All six runtime probes exited 1 on `0169e48af` and zero on the candidate. The baseline proof project uses the three occlusion scripts copied from `0169e48af` and links the unchanged assets and dependencies from this worktree. The review's prepared project had dangling asset links, so the controls use the task-local overlay. [Runtime and gate logs](/private/tmp/labyrinth_codex/fel-38/feedback1)

## TIME census

The census instantiates the authored player and enemy renderers, inspects both facings and auxiliary body viewports, and includes the shader Iskaldra's asynchronous body bake installs. It reported the following lines.

```text
FEL38 TIME_SHADER res://assets/units/frostglass_lancer_cutout/shaft_segment.gdshader:frostglass_lancer
FEL38 TIME_SHADER res://scripts/dragon_body_fx/display.gdshader:iskaldra
FEL38 TIME_SHADER res://shaders/dragon_body_glow.gdshader:iskaldra
FEL38 TIME_CENSUS units=45 live_renderers=45 shaders=3 coverage_time=[] PASS
```

## Gate replay and regressions

```text
FEL38 GATE_ARCHIVE case=csi-script-error exit=1 expected=1 PASS
FEL38 GATE_ARCHIVE case=shader-error exit=1 expected=1 PASS
FEL38 GATE_ARCHIVE case=unbased-shutdown exit=1 expected=1 PASS
FEL38 GATE_ARCHIVE case=wrong-take-shutdown exit=1 expected=1 PASS
FEL38 GATE_ARCHIVE case=reference-only-error exit=0 expected=0 PASS
FEL37 NATIVE_ERRORS side=reference count=8 missing=0 preexisting=0 REPORT
FEL37 NATIVE_ERRORS side=branch count=0 missing=0 preexisting=0 PASS
FEL37 NATIVE_PIXELS takes=5 changed=0 comparison=/private/tmp/labyrinth_codex/fel-38/feedback1/pinned-replay/comparison
FEL38 GATE_REPLAY reference_errors=8 branch_errors=0 comparison_exit=0 PASS
```

The original gate accepted the injected shader error and unbased shutdown, rejected reference-only errors, and blocked the pinned capture comparison. The new comparison uses the existing director captures. [Archived pixel comparison](/private/tmp/labyrinth_codex/fel-38/feedback1/pinned-replay/comparison/changed-takes.json) · [Separate branch and reference diagnostic report](/private/tmp/labyrinth_codex/fel-38/feedback1/pinned-replay/comparison/native-errors.json)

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
FEL37 SHADER shader_loop_max=0 PASS
FEL37 PUSH_CONSTANTS shader_bytes=32 host_bytes=32 dispatch_sites=1 PASS
FEL38 COMPAT_OPACITY before=1.0 opening=0.0 oracle=0.0 PASS
FEL38 STAMP_INSTANCE rebuilds=1 PASS
FEL38 STAMP_DEFAULT_TEXTURE rebuilds=1 PASS
FEL38 COMPAT_TEXTURES distinct=1 frames=3000 rebuilds=2999 PASS
FEL38 COMPAT_WRAP wrapped_hole=1.0 expected=1 PASS
FEL38 GLOW_RGB builds=0 samples=60 materials=2 stamp_revisions=0 PASS
FEL38 NO_3D tree_hits=0 source_hits=0 PASS
FEL37 COUNTS held_idle frames=60 atlas_updates=0 hole_mask_builds=0 shader_loop_max=0
FEL37 COUNTS vaeloryx_depth4 frames=60 atlas_updates=0 hole_mask_builds=159 shader_loop_max=0
FEL37 PHASES max_cycle=28 retained=28 steady_builds_60f=0 PASS
FEL37 NATIVE DRY idle_sides=0 idle_frames=0 rest_sides=2 gallery_per_side=4 PASS
FEL38 SAME_FRAME headless_fixture=ready
```

The short dry run used the qa-151 base at `afa3f8daf` with `beeec56ef` as its ancestor. The new fixture manifest was written under `feedback1/native-short-dry-final`. The same-frame dry run verified fixture startup. Headless runs emitted the existing macOS certificate diagnostic. Native pixel parity and idle cost for the current uncommitted fixes remain unmeasured. No full suite ran.

## Reproduction

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-38
out=/private/tmp/labyrinth_codex/fel-38/feedback1
r=(python3 tools/godot_task_runner.py --task-id fel-38 --stream -- godot --headless)
for probe in thread thread-override; do
  "${r[@]}" --render-thread separate --path . --script tools/fel38/feedback.gd -- "$probe"
done
for probe in time stamp compat modes retry; do
  "${r[@]}" --fixed-fps 60 --path . --script tools/fel38/feedback.gd -- "$probe"
done
for probe in thread time stamp compat modes retry; do
  flags=()
  if [[ "$probe" == thread ]]; then flags=(--render-thread separate); fi
  "${r[@]}" --fixed-fps 60 "${flags[@]}" --path "$out/baseline" --script "$PWD/tools/fel38/feedback.gd" -- "$probe"
done
LABYRINTH_CEL_LOOK=all "${r[@]}" --fixed-fps 60 --path . --script tools/fel38/time_census.gd
LABYRINTH_CEL_LOOK=all "${r[@]}" --fixed-fps 60 --path . --script tools/fel38/coverage.gd
"${r[@]}" --fixed-fps 60 --path . --script tools/fel37/revision1.gd -- /private/tmp/labyrinth_codex/fel37-review-proof/budget-witness.png
"${r[@]}" --fixed-fps 60 --path . --script tools/fel37/revision2.gd
python3 tools/fel37/proof.py shader
python3 tools/fel38/gate_archive.py
python3 tools/fel38/gate_archive.py --pinned-captures /private/tmp/labyrinth_codex/fel-38/native-short2 --replay-out "$out/pinned-replay"
tools/fel37/native.sh ../qa-151 "$out/native-short-dry-final" --short --dry-run
"${r[@]}" --path . --script tools/fel38/same_frame.gd
fixture="$(python3 tools/fel36/native_media.py fixture "$out/native-short-dry-final/fixture.log")"
LABYRINTH_CEL_LOOK=all "${r[@]}" --fixed-fps 60 --path . --script tools/fel37/counts.gd -- "$fixture" 0
LABYRINTH_CEL_LOOK=all "${r[@]}" --fixed-fps 60 --path . --script tools/fel37/phases.gd -- "$fixture"
```

## Chosen defaults

- The headless failure pass returns an unavailable RD texture on the first lookup and succeeds on the second. The pipeline-failure control rejects its only preparation attempt.
- The viewport probe reports the physical 1×9 target size through a headless adapter because the dummy renderer has no RD texture format. It still frees a real suspended viewport from a frame-drawn callback.
- The non-safe render models use the Compatibility backend for both live and static mask jobs. No player-facing defaults or TODO_DESIGN placeholders were added.

## Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-38 && \
  tools/fel37/native.sh ../qa-151 /private/tmp/labyrinth_codex/fel-38/feedback1/native-short --short
```

The gallery and rest manifests list the new captures. The windowed Metal and Compatibility same-frame commands remain in [the original handoff](result.md).
