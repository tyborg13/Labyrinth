# fel-38 feedback 2

The changes are uncommitted on `codex/fel-38` at `1f5f73658`. The safe-thread path still uses the existing non-presenting source draw followed by compute and the ordinary visible draw. The director's Metal and Compatibility runs and idle timings apply to `1f5f73658`.

## Fixes and focused proof

| Fix | Implementation | Proof |
| --- | --- | --- |
| 1. Separate-thread shutdown | `scripts/board_occlusion_sources.gd:915` selects the backend once using the configured model and `RenderingServer.is_on_render_thread()`. Non-safe modes choose software before any call to `call_on_render_thread`. When Godot omits the setting after consuming a CLI override, startup uses the safe default and still checks the actual thread. | Both separate-thread probes exited 0 with `nested_draw_callbacks=0 PASS` and no `handle_crash`. `FEL38 SAFE simulated_rd=true compute=true PASS`. `FEL38 CRASH_REPORTS before=15 after=15 new=0`. |
| 2. Stable TIME eligibility | `scripts/board_occlusion_sources.gd:553` watches installed materials and shaders, including hidden rig parts. It refreshes eligibility on attachment and material or shader changes. The warning remains scoped to a source and shader. | `FEL38 TIME_FLAP initial=true suppressed=true toggles=6 rebuilds=0 xray_frames=0 swap=true edit=true PASS`. The old code rebuilt five times and recreated the x-ray on three sampled frames. |
| 3. Detached viewport restore | `scripts/board_occlusion_sources.gd:873` stores the mode alongside a weak viewport reference. Restoration at `scripts/board_occlusion_sources.gd:1278` uses the weak reference after the draw, including for a surviving detached viewport. | `FEL38 DETACHED removed=true outside=4 reattached=4 PASS`. The old server mode stayed 0. The existing freed-viewport control also passed. |
| 4. Undersized source retry | `scripts/board_occlusion_sources.gd:1215` removes dependent jobs and clears their queued revisions when a source or its display cannot draw. | `FEL38 SKIPPED_SIZE undersized_writes=0 undersized_draws=0 queued=-1 completed=-1 restored_writes=1 restored_draws=1 size_reads=[2,3,4] PASS`. The old code recorded a write while undersized and had no draw after the server-only resize. |
| 5. Include and opacity analysis | `scripts/board_occlusion_alpha.gd:203` uses the engine's expanded code where available and follows ShaderInclude resources under the dummy renderer. A shader change invalidates its analysis. `scripts/board_occlusion_alpha.gd:313` removes paired enclosing parentheses and recognizes either alpha swizzle. | `FEL38 SHADER_INCLUDE time=true edit=true restored=true opacity_forms=4 PASS`. The old code missed the include and all four opacity forms. |
| 6. Gate evidence | `tools/fel37/proof.py:88` limits shutdown matching to the full launcher's expected feature-off control log. A short archive has no eligible base log. `tools/fel37/native.sh:26` rejects descendants of the feature-on fel-37 and fel-38 commits and requires a fresh output directory. | `FEL38 GATE_ARCHIVE case=short-stale-base exit=1 expected=1 PASS`. The old gate returned 0. The old launcher accepted the candidate as base in a short dry run. The new launcher rejected that base and the pinned reference with `FEL38 NATIVE_BASE feature_off=false`. The qa-151 dry run exited 0. |
| 7. Idle caches | `scripts/board_occlusion_sources.gd:571` resolves the display at attachment. `scripts/board_occlusion_alpha.gd:170` shares analysis per Shader. `scripts/board_occlusion_sources.gd:1199` and `:1250` cache valid sizes until the viewport emits a size change or is re-tracked. An undersized observation is checked again on retry. | Settled display lookups and size reads fell to zero in all three fixtures. Active Iskaldra's shader-code reads fell from one per frame to zero. The size witness verified one read on resize and another on re-tracking. |

The item 2–5 probes exited 1 using the three occlusion scripts from `1f5f73658` and 0 on the candidate. The stale-evidence case also failed against the old proof script. [Focused logs](/private/tmp/labyrinth_codex/fel-38/feedback2) · [Before crash inventory](/private/tmp/labyrinth_codex/fel-38/feedback2/crash-before.txt) · [After crash inventory](/private/tmp/labyrinth_codex/fel-38/feedback2/crash-after.txt)

## Idle measurements

The profiles ran 240 settled samples per side at fixed 60 Hz in temporary projects. The queue used a successful model pass. The measured size-selection time ends before the renderer draw. Size reads are checks that would enter the native target-format query path. These are headless CPU timings.

| Fixture | Display lookups/frame | Shader-code reads/frame | TIME visits/frame | Live requests/frame | Size reads/frame | Mean refresh µs/frame | Mean size selection µs/frame | Pre-draw p50 µs |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Vaeloryx depth 4 | 5.696 → 0 | 0 → 0 | 0 → 0 | 2.696 → 2.696 | 2.696 → 0 | 542.383 → 522.425 | 3.329 → 1.808 | 702 → 687 |
| Crowded normal fight | 13.812 → 0 | 0 → 0 | 0 → 0 | 2.812 → 2.812 | 2.812 → 0 | 3355.908 → 4473.658 | 12.375 → 8.300 | 20588 → 24833 |
| Iskaldra active | 4.683 → 0 | 1 → 0 | 2 → 0 | 1.683 → 1.688 | 2.683 → 0 | 370.517 → 393.425 | 2.337 → 1.708 | 483 → 487 |

All six runs reported zero coverage rebuilds during sampling. The queues reported 647 and 647 builds for Vaeloryx, 675 and 675 for the crowd, and 404 and 405 for Iskaldra. [Exact profiling lines](/private/tmp/labyrinth_codex/fel-38/feedback2/idle.log)

Reversing the run order for the crowded fight reproduced the call counts. In that pair the mean refresh went from 3104.400 to 2900.062 µs per frame, mean size selection from 11.379 to 6.275 µs per frame, and pre-draw p50 from 19024 to 18818 µs. The refresh timing changed direction between pairs. [Before log](/private/tmp/labyrinth_codex/fel-38/feedback2/idle/before-crowd-reverse.log) · [After log](/private/tmp/labyrinth_codex/fel-38/feedback2/idle/after-crowd-reverse.log)

## Regression and archive evidence

```text
FEL38 THREAD model=separate setting=2 gpu=false software=true nested_draw_callbacks=0 PASS
FEL38 THREAD model=separate setting=1 gpu=false software=true nested_draw_callbacks=0 PASS
FEL38 SAFE simulated_rd=true compute=true PASS
FEL38 CRASH_REPORTS before=15 after=15 new=0
FEL38 GATE_ARCHIVE cases=17 PASS
FEL37 NATIVE_ERRORS side=reference count=8 missing=0 preexisting=0 REPORT
FEL37 NATIVE_ERRORS side=branch count=0 missing=0 preexisting=0 PASS
FEL37 NATIVE_PIXELS takes=5 changed=0 comparison=/private/tmp/labyrinth_codex/fel-38/feedback2/pinned-replay/comparison
FEL38 GATE_REPLAY reference_errors=8 branch_errors=0 comparison_exit=0 PASS
FEL37 NATIVE DRY idle_sides=0 idle_frames=0 rest_sides=2 gallery_per_side=4 PASS
FEL38 SAME_FRAME headless_fixture=ready
FEL38 TIME_CENSUS units=45 live_renderers=45 shaders=3 coverage_time=[] PASS
FEL37 SHADER shader_loop_max=0 PASS
FEL37 PUSH_CONSTANTS shader_bytes=32 host_bytes=32 dispatch_sites=1 PASS
```

The prior time, stamp, compatibility, modes, and retry probes, fel-37's revision 1 and revision 2 probes, and the existing fel-38 coverage probe all exited 0. The headless runs emitted the sandbox's `get_system_ca_certificates` diagnostic. The native comparison replays the director's earlier archive. Fresh windowed parity and native idle timing for these changes are pending. No full suite ran. [Pinned diff and diagnostics](/private/tmp/labyrinth_codex/fel-38/feedback2/pinned-replay/comparison)

## Reproduction

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-38
out="$(mktemp -d /private/tmp/labyrinth_codex/fel-38/r2-check.XXXXXX)"
r=(python3 tools/godot_task_runner.py --task-id fel-38 --stream -- godot --headless)
for probe in thread thread-override; do
  "${r[@]}" --render-thread separate --path . --script tools/fel38/feedback.gd -- "$probe"
done
for probe in safe time-flap detached size shader; do
  "${r[@]}" --fixed-fps 60 --render-thread safe --path . --script tools/fel38/feedback2.gd -- "$probe"
done
python3 tools/fel38/idle_profile.py "$out/baseline" --baseline-only
for probe in time-flap detached size shader; do
  "${r[@]}" --fixed-fps 60 --path "$out/baseline" --script "$PWD/tools/fel38/feedback2.gd" -- "$probe"
done
python3 tools/fel38/idle_profile.py "$out/idle" --fixture /private/tmp/labyrinth_codex/fel38-review2/fixture
python3 tools/fel38/gate_archive.py
python3 tools/fel38/gate_archive.py --proof "$out/baseline/tools/fel37/proof.py"
python3 tools/fel38/gate_archive.py --pinned-captures /private/tmp/labyrinth_codex/fel-38/native-short2 --replay-out "$out/pinned-replay"
python3 tools/fel37/proof.py shader
tools/fel37/native.sh ../qa-151 "$out/native-short-dry" --short --dry-run
for probe in time stamp compat modes retry; do
  "${r[@]}" --path . --script tools/fel38/feedback.gd -- "$probe"
done
for probe in tools/fel37/{revision1,revision2}.gd tools/fel38/{coverage,time_census}.gd; do
  "${r[@]}" --path . --script "$probe"
done
"${r[@]}" --path . --script tools/fel38/same_frame.gd
```

## Chosen defaults

- The idle probe uses the reviewer's 13-actor layout and depth-4 fixture, 120 warm-up frames, 12 queue-model warm-up frames, and 240 measured frames. Iskaldra uses the gallery rig with the shipped glow active.
- The resize witness supplies a dummy 1×9 physical target size. The safe-thread witness simulates RD availability. The synthetic include and opacity inputs are restricted to the proof.
- No player-facing defaults or `TODO_DESIGN` placeholders were added.

## Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-38 && \
  tools/fel37/native.sh ../qa-151 /private/tmp/labyrinth_codex/fel-38/feedback2/native-short --short

python3 tools/visual_probe_runner.py tools/fel38/same_frame.gd --task-id fel-38 --no-headless \
  --display-driver macos --audio-driver Dummy --rendering-method mobile --rendering-driver metal \
  --expect-size 1920x1080 --proof-contract tools/fel38/same_frame_contract.json \
  --result-manifest /private/tmp/labyrinth_codex/fel-38/feedback2/same-frame-metal.json

python3 tools/visual_probe_runner.py tools/fel38/same_frame.gd --task-id fel-38 --no-headless \
  --display-driver macos --audio-driver Dummy --rendering-method gl_compatibility --rendering-driver opengl3_angle \
  --expect-size 1920x1080 --proof-contract tools/fel38/same_frame_contract.json \
  --result-manifest /private/tmp/labyrinth_codex/fel-38/feedback2/same-frame-compatibility.json
```

The short launcher writes gallery and rest manifests under the chosen archive.
