# Hitch census v3 — frame-boundary timing

`trace.gd` is the tools-only observer. Schema 3 now includes `timing_version: 3`;
older schema-3 files without that marker retain their original, invalid peak
monitor attribution and are treated like schemas 1/2 by the reducer.

## Signal boundaries

The observer connects `SceneTree.physics_frame` and `process_frame` in
`_enter_tree`, before gameplay scene creation. Existing autoload listeners can
precede it; these are **signal timestamp boundaries**, not exclusive CPU timers.
Native samples contain absolute integer microseconds:

- `previous_post_draw_us`: preceding sample boundary (null on the first sample).
- `first_physics_frame_us`: first physics signal after that draw, null if absent.
- `process_frame_us`, `pre_draw_us`, `post_draw_us`: this frame's signals.

The derived wall intervals are `pre_process_ms` (previous post-draw to first
physics, or process when no physics step ran), `physics_wall_ms` (first physics
to process, or zero without a step), `process_wall_ms` (process to pre-draw),
and `draw_wall_ms` (pre-draw to post-draw). Input flushing, resumed draw
continuations and frame delay generally sit in pre_process. The first partial
native frame has no complete main-thread split.

`monitor_process_peak_ms` and `monitor_physics_peak_ms` preserve the Godot
TIME_PROCESS/TIME_PHYSICS_PROCESS rolling peaks as diagnostics. They are never
used as per-frame bucket inputs. Render viewport timers, SubViewport candidate
counts and memory deltas retain their original meaning.

After one explicitly marked startup partial sample (`complete_interval=false`),
headless samples run from one process signal to the next. The partial sample
retains startup events without charging them to the first full process interval. A last-priority
observer Node `_process` callback supplies `process_end_us`, so headless
`process_wall_ms` is process signal → end of ordinary Node `_process` dispatch.
It excludes later deferred/message-queue work. Draw/pre_process/physics buckets
are unavailable headlessly. No native timing is invented.

## Phase and bucket contracts

Scene phase maps are emitted only when `phase_frame == frame` natively or
`phase_frame == frame - 1` headlessly. Stale maps become `{}` in both sampler
and reader, including old trace schemas. Completed hook spans are drained into
the current interval and stamped with its matching phase ID; a separate
`hitch_phase_times_us` column retains that subset for inspection.

The reducer uses process/physics/pre_process/draw wall intervals. Recorded
integer driver spans are intersected with each interval; only the driver time
actually inside a bucket is removed from it, then shown separately as driver.
Game latency remains raw boundary interval minus known driver CPU. Old schemas
have **n/a** for these buckets and the explicit warning
“rolling-peak monitors: not frame-accurate”. No remainder is inferred from peaks.

Named rows retain top-five load paths and post_draw/input phases over frames
strictly >50 game ms. “Explained pre_process” is the per-frame capped estimate
`min(pre_process, (load + post_draw + input)/1000)`, averaged over eligible
frames. Timers overlap, including work outside pre_process; this is not an
exclusive causal decomposition. Per-frame `OBJECT_RESOURCE_COUNT` deltas are
reported as an unattributed-load proxy; positive changes and frees are both
retained, and net counts do not represent physical load operations.

## Production hook boundary

Only these six production files differ: `asset_loader.gd`,
`performance_telemetry.gd`, `run_scene.gd`, `encounter_asset_preparation.gd`,
`room_asset_preparation.gd`, and `run_end_preparation.gd`.
Each instrumented script caches the environment gate. On the enabled branch,
a tiny local getter reaches the sink through `/root/PerformanceTelemetry`;
there is no new preload dependency, nor a helper inside export-excluded tools/.
Rules, engine scripts, rigs, migrations and all other production files have
been restored to HEAD; `.gd` script loads are no longer instrumented.

Hooks do nothing beyond a cached boolean check when LABYRINTH_HITCH_TRACE is
not 1. AssetLoader hooks cover texture/image loading and creation, including
source texture publication. Audio/font loads are not hooked. Load events hold
inclusive count/µs and Godot cache residency at entry (not proof a source-first
call used that cache). Post-draw/input scopes release before the next await
or return. Empty preparation draw-wait wrappers have no work to time; caller
and recap shaping/raster helpers own their useful continuation spans. The
pre-draw hand-pointer callback remains labelled in the post_draw family.
Exact labels and all modified production lines appear in `result.md`.

## Whole-driver coverage settings

Whole runs default to starting Health **9,999** and no Embrace, abandonment,
save/quit, return-to-menu or other voluntary terminal controls, using
run_hunt_policy's existing filter. Overrides are `--starting-health` and
`--allow-voluntary-ends` (driver forms use `--starting-health=<n>`).
These settings affect only census whole runs. The recorded `legal_forward_attack_first_v6`
coverage policy prioritizes offered attacks that hit and focuses the lowest-Health
offered enemy target, advances toward enemies and forward map steps, starts
offered fights directly, and plays defensive/targetless cards when needed to
cycle the hand. Required treasure interactions precede blocked travel, and
exit/leader objectives take precedence over incidental targets. It uses inherited
random choices elsewhere. An unchanged room transition is tried once before
other offered UI/actions are serviced; the attempt set resets after UI use or
a room change. It changes only tool decisions,
never combat/animation speed or gameplay rules. Combat speed is **normal** and
Engine.time_scale is **1.0**. Each fight has run_hunt's **400-decision** limit;
reaching it produces a `fight_limit` receipt rather than silently continuing.
`run.json`, the trace header, the receipt and report header record these values.
Coverage records each visited zero-based section index.

## Redraw observation (perf-109)

With `LABYRINTH_HITCH_TRACE=1`, the observer scans existing CanvasItems and
connects newly added ones to `draw`. Connections use script resource paths,
otherwise `builtin:<class>`; `instance:` events now use that same script-first
key (rather than preferring a scene path). No production code changes.
Schema 3 adds `redraw_version: 1` in the header and these row columns:

- `redraws`: exact draw signal counts per key, including empty dictionaries.
  Repeated `queue_redraw()` requests coalesce; these are executed redraws.
- `redraw_ms_estimate`: per-key signal-gap milliseconds, excluding recorder
  callback time. A pending gap closes at the next draw, known driver phase
  start, pre_draw, or process-frame boundary, whichever is observed first.
- `redraw_span_ms`: first-to-last signal span, zero for zero/one signal.
  Across multiple flushes in a frame this includes intervening work and observer
  callbacks; it is a coverage estimate, not exclusive redraw CPU time.
- `redraw_polygons`: per-key summed `vertices` (`polygon.size()`) and
  `internal_polygons` (`polygons.size()`) for Polygon2D signals.
- `redraw_frame`: same rule as `phase_frame` (native frame, headless frame−1).
  The reader discards stale redraw fields, independently of phase maps.

Godot runs native `NOTIFICATION_DRAW`, emits `draw`, then calls script `_draw()`.
The gap method charges each node's native `NOTIFICATION_DRAW` work to the
**previous key**. Polygon2D nodes are redrawn by the engine, so their triangulation
is charged to whatever drew before them. The vertex/internal-polygon counts
exist to expose that workload independently of misleading time ownership.
The first node's native notification precedes the first timestamp; the final
gap may include unrelated deferred work up to its closing boundary. The
production phase maps contain durations only, so their starts cannot close a
gap without new production instrumentation, which this unit forbids. Driver
starts are available retrospectively and close a pending gap only when the
start follows its timestamp. These estimates never claim exact per-class CPU.

The run receipt's `trace` summary includes `redraw_totals` and
`redraw_frames_with_redraw`, accumulated once per sampled frame (including
loading). An unfinished, unsampled tail is excluded, just like phase rows.
Recorder/lifecycle/startup-scan costs join observer accounting. Disabled traces
connect no CanvasItem signals and scan nothing. Summaries report measured
callback µs/frame, not total native observer slowdown; native A/B calibration
is still needed for that.

The report's **Redraw** section compares strict >50 / >100 game-ms frames with
ordinary frames (<= each threshold), separately per profile/cache and excluding
loading. It shows top estimated ms/count keys, per-key and overall mean counts,
frames-with-redraw, Polygon2D totals, and summed spans. Older traces are
unmeasured rather than zero. The named catalog adds mean >50 `redraw_span_ms`.
Inclusive phase durations expose neither nesting nor interval endpoints. The
remainder therefore uses the **largest non-input/non-resume phase** as a
conservative outermost proxy, capped by process, and floors each frame before
and after subtracting the span. It cannot reconstruct the union of disjoint
outermost phases, nor separate overlap with redraw work. Report JSON names
both remainders as estimates. `resume_phase_frames` cheaply counts frames with
existing `post_draw:` / `await:` phase labels; repeated resumes of one label
are aggregated by production timers and cannot be counted individually here.

## Headless proof

### Quick census

The quick collector runs one seed-7 demo primer and forks its warmed HOME
before measuring the same route on normal and background QoS. Both demo takes
stop after the live Tharokh fight or at eight minutes each. A fresh normal-QoS
take replays only the existing seed-83 Tharokh tour stop and verifies its three
rounds, activations, and intents. The tour has a 210-second cap. Quick
collection and report generation share a wall-clock deadline with time set
aside for process cleanup. Prepare the project copy once before starting the
timed collection. The collector takes no GUI lease.

If a blocked frame prevents a measured demo from reaching its in-engine
deadline, the runner stops it and the catalog labels its validated prefix
`runner_time_limit`. A tour still requires a complete playback receipt.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/cen-02 &&
quick_native=$(mktemp -d /private/tmp/labyrinth_codex/cen-02-native.XXXXXX) &&
python3 tools/hitch_census/census.py prepare --task-id cen-02 --output "$quick_native" --import-cache .godot &&
tools/hitch_census/census_quick.sh --output "$quick_native"
```

The native take retains the census's Deck viewport, input, and observer settings.
The report under `catalog/` opens with host-load samples and named-hitch tables.
The report marks all numeric results as **under load** when any measured take
sees another Godot process, at least one logical core's worth of external CPU
use, or a one-minute load average at least as high as the logical CPU count.
The JSON retains the observed process IDs, unavailable-process counts and sample
windows. CPU shares cover the host's total logical CPU capacity. Classification
applies to the collected sample windows.

Headless workflow proof can reuse the current worktree's imported cache. It
executes the same take plan and QoS commands with process intervals in place of
draw intervals and paces the stand-in at the project's physics tick rate.
`--seconds` can shorten the demo cap for this proof. Headless catalogs have an
explicit timing-basis label. The ordinary reducer excludes headless takes
unless stand-in reduction is explicitly requested.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/cen-02 &&
quick_proof=$(mktemp -d /private/tmp/labyrinth_codex/cen-02-quick.XXXXXX) &&
tools/hitch_census/census_quick.sh --headless-standin --seconds 24 --output "$quick_proof"
```

Compare a collection with an earlier catalog by hitch identity, cache and QoS.
Use the old `report.json` or its containing directory as the comparison input.
Add `--headless-standin` when reducing a quick headless collection.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/cen-02 &&
python3 tools/hitch_census/report.py "$quick_native/runs" --output "$quick_native/comparison" --compare "$old_catalog"
```

### Full tour

The tour replays the v6 fixture set. Pass runs three live rounds each for
Lightning Storm, Gust, Tharokh and Craghide. The driver checks activation deltas,
checks the boss intent IDs before each Pass, and verifies the final Difficulty
table tier. The receipt records each completed stop. A missing stop, a coverage
mismatch or a timeout exits non-zero. The reducer prints fixture coverage from
receipts, including headless runs, and excludes incomplete tours from timing
statistics.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/cen-01 &&
tour_proof=$(mktemp -d /private/tmp/labyrinth_codex/cen-01.XXXXXX) &&
LABYRINTH_HITCH_TRACE=1 LABYRINTH_CEL_LOOK=all SteamDeck=1 LABYRINTH_DEMO=0 LABYRINTH_PROBE_WINDOW=1 python3 tools/godot_task_runner.py --task-id cen-01 --timeout 480 --stream -- godot --headless --path . --script tools/hitch_census/driver.gd -- --headless-smoke --driver=tour --seed=83 --seconds=420 --output="$tour_proof/runs/tour" &&
python3 tools/hitch_census/report.py "$tour_proof" --output "$tour_proof/catalog"
```

Use `--seconds=5` with a fresh output directory to check the incomplete-tour
exit and missing-stop diagnostics.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/perf-109 && python3 tools/hitch_census/test_report.py
cd /Users/borgerding/workspace/Labyrinth.worktrees/perf-109 && LABYRINTH_HITCH_TRACE=1 python3 tools/godot_task_runner.py --task-id perf-109 --stream -- godot --headless --path . --script tools/hitch_census/observer_check.gd -- --output=/private/tmp/labyrinth_codex/perf-109/observer-on
cd /Users/borgerding/workspace/Labyrinth.worktrees/perf-109 && LABYRINTH_HITCH_TRACE=0 python3 tools/godot_task_runner.py --task-id perf-109 --stream -- godot --headless --path . --script tools/hitch_census/observer_check.gd -- --output=/private/tmp/labyrinth_codex/perf-109/observer-off
cd /Users/borgerding/workspace/Labyrinth.worktrees/perf-109 && LABYRINTH_HITCH_TRACE=1 python3 tools/godot_task_runner.py --task-id perf-109 --stream -- godot --headless --path . --script tools/hitch_census/hook_check.gd
cd /Users/borgerding/workspace/Labyrinth.worktrees/perf-109 && LABYRINTH_HITCH_TRACE=0 python3 tools/godot_task_runner.py --task-id perf-109 --stream -- godot --headless --path . --script tools/hitch_census/hook_check.gd
cd /Users/borgerding/workspace/Labyrinth.worktrees/perf-109 && LABYRINTH_HITCH_TRACE=1 python3 tools/godot_task_runner.py --task-id perf-109 --stream -- godot --headless --path . --script tools/hitch_census/headless_whole.gd -- --driver=whole --seed=84 --stop-after=3 --seconds=20 --output=/private/tmp/labyrinth_codex/perf-109/whole-smoke
cd /Users/borgerding/workspace/Labyrinth.worktrees/perf-109 && python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir /private/tmp/labyrinth_codex/perf-109/python-default
```

The adapter is copied from perf-107, with its diagnostic prefix changed and the existing
`headless_smoke` flag enabled to retain run metadata for the report.
Fresh worktrees require the project's intentional headless import bootstrap
before the whole-driver smoke. Synthetic draw signals are not renderer proof;
headless traces remain excluded from the native catalog. Report fixtures test
the rendered Markdown and native aggregation separately. No full suites.

## Proof for the design owner (not run here)

For one native tour take with the v6 measurement settings (seed 83, cold,
normal profile, 1280×800 backing pixels, 115% UI scale), use a fresh output
directory. The collector writes the trace, viewport and receipt under `runs/`
and generates the report under `catalog/`.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/cen-01 &&
tour_native=/private/tmp/labyrinth_codex/cen-01-native &&
python3 tools/hitch_census/census.py prepare --task-id cen-01 --output "$tour_native" --import-cache .godot &&
python3 tools/hitch_census/census.py run --task-id cen-01 --output "$tour_native" --drivers tour --seed 83 --cache cold --profiles normal --seconds 420 --tag cen-01
```

These commands prepare a fresh immutable copy and run **two native takes**:
seed 84, normal profile, one 240-second cold primer and one 240-second warm
measurement. The primer is retained but excluded from gameplay statistics.
Inherited census load remains 1280×800 Deck pixels, 115% UI scale, cel look all,
normal combat speed, time scale 1, no FPS cap/vsync.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/perf-109 && python3 tools/hitch_census/census.py prepare --output /private/tmp/labyrinth_codex/perf-109/native --import-cache /Users/borgerding/workspace/Labyrinth.worktrees/perf-109/.godot
cd /Users/borgerding/workspace/Labyrinth.worktrees/perf-109 && python3 tools/hitch_census/census.py run --output /private/tmp/labyrinth_codex/perf-109/native --drivers whole --seed 84 --seeds 1 --cache warm --profiles normal --seconds 240 --tag redraw --disk-cap-gb 10
cd /Users/borgerding/workspace/Labyrinth.worktrees/perf-109 && python3 tools/hitch_census/report.py /private/tmp/labyrinth_codex/perf-109/native --output /private/tmp/labyrinth_codex/perf-109/native/catalog
```

Optional existing screenshot proof, separate from census measurement:

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/perf-109 && LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --project /private/tmp/labyrinth_codex/perf-109/native/project --task-id perf-109 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 --proof-contract tools/hitch_census/proof.json --result-manifest /private/tmp/labyrinth_codex/perf-109/visual-proof.json tools/hitch_census/probe.gd -- --output=/private/tmp/labyrinth_codex/perf-109/visual-proof
```

No inspection_fixture.py command applies: no playable presentation changed.

## First-session Metal census

`census.py first-session` runs the normal seed-7 controller route twice, then
the full seed-83 fixture tour. The demo stops at the end of the Tharokh fight
or its 480-second cap. The tour has 420 seconds. The first demo and the tour
each get a signed APFS clone with a unique bundle ID and a new runner HOME.
The warm demo reuses the first demo's exact executable, HOME and runner ID.
Each take still starts with fresh isolated progression and settings files.
The three-take invocation has a 30-minute wall budget, including termination.

Run from an imported macOS worktree. The census borrows imported resources
through the perf-173 overlay, uses 1920×1080 backing pixels at 100% UI scale,
and takes no screenshots or video. Use a new output path for each invocation.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/perf-174 &&
DT="$PWD/spec/peer_benchmark/director_tools" &&
C="${C:-$HOME/.claude/skills/orchestrate-codex/scripts/codex_unit.py}" &&
sh "$DT/wait_owner_idle.sh" &&
python3 "$C" locked -- python3 tools/hitch_census/census.py first-session \
  --fresh-metal-bundle --task-id perf-174 \
  --output "/private/tmp/labyrinth_codex/perf-174/native-$(date -u +%Y%m%dT%H%M%SZ)"
```

Use `--headless-standin` for a route and bundle dry run. Headless intervals
exercise the beat and visibility markers and the catalog, with zero native
pipeline counts. The dry run shortens only the driver's reading pauses.
The route comparison uses committed actions from the takes' isolated
analytics files. Driver attempts remain available in the receipt.
On a machine with a renderer, `run --fresh-metal-bundle
--drivers demo tour --profiles normal` also supports individual native
campaign takes. Each driver/profile pair uses one clone and a matching
cold/warm pair uses the same HOME. The mode accepts at most three pairs.

`first-session.md` shows the beat totals in route order, an aligned demo
comparison, and the visible first-use frames over 100 ms. `first-session.json`
retains run and route receipts, the raw interval and census timing split for
every frame over 50 ms, shader draw candidates with observed command and
target details, texture payloads, and prewarm phases and cancellation events.
The renderer reports the number of canvas compilations without per-pipeline
IDs. Use same-frame shader draw records and cache names together when
investigating a row. A shader-cache addition belongs to the interval between
inventory snapshots, which can span a beat. The file names appear in the beat
record and, when sampled with a frame, in the frame record. Headless receipts
keep both unknown visibility and unavailable timing buckets explicit.

To rebuild the ordinary three-take catalog from its receipts:

```sh
python3 tools/hitch_census/report.py "$OUT" --first-session --output "$OUT"
```

### perf-174b covered-time comparison

`--covered-ab` runs cold candidate and release demo arms at both 1.0 s and
6.0 s. Use `--title-dwells QUICK LONG` to set those two dwells. The release arm uses the branch merge base with `codex/release`. The candidate
tour and both warm demo arms use 6.0 s. Each warm demo reuses its own long-dwell
cold arm's bundle and HOME. The seven-take run has a 60-minute wall budget and
removes each runner HOME after its catalog is written.

The cold comparison uses a 1,800 ms covered-time target. The warm comparison
allows the candidate up to 100 ms more total covered time than release.
The `warm_covered_ab` receipt and its report table include loading, door, total,
and longest covered frame for both arms. A headless stand-in checks the harness
and route receipts. Native Metal provides the renderer timing and pipeline counts.

Release baseline recipes keep their covered preparation. Optional covered draws
share a once-per-process 1,500 ms admission allowance. The worker reserves each estimate and settles against the full paid
presentation interval. Post-ready prewarm waits share that allowance and end
within 1,000 ms plus any in-flight draw overrun. The loading accounting line
shows billed draws, setup, waits and the signed remainder.

### perf-174c residual first-use catalog

These are the 13 visible rows in the native-1203q director extract for
release `2cbb5355c`. Times are whole game frame / draw interval in ms. A
cache file identifies shader code and the canvas counter identifies how many
pipelines compiled. Neither identifies an individual draw command. The
headless draw witnesses compare actual `Shader` object identity and sample
commands with the production factories, controls and the tour's Zekarion
fixture. The same-process IDs are in `first_use_shapes.log`.

Targets below are `O` for `transparent_bg=false` and `A` for
`transparent_bg=true`. Both had MSAA off, HDR off and viewport filter enum 1
in this census. Blend is `blend_mix` except for the additive coverage row.

| Take / frame / beat | Game / draw ms | Live Shader object, draw and target | Cause and recipe evidence |
|---|---:|---|---|
| Demo 4290 · pre-battle open (1,1) | 740.297 / 710.891 | `TurnOrderPortraitCoverage.coverage_shader()`, solid polygon, `blend_add`, A | `not_admitted`. The existing coverage recipe matches. It follows the difficulty table in the residual title order. |
| Demo 489 · traverse (0,0) | 471.996 / 351.079 | `BoardOcclusionSilhouettes.content_shader(CombatPacing.impact_flash_shader(CombatArtTreatment.SHADER))`, solid polygon and widened AA polyline, O | `not_admitted`. The masked exit fill and ring borrow this exact object. The Floor child has a separate masked source Shader. |
| Demo 21879 · event open (0,-1) | 467.526 / 433.796 | `EventRewardSeparation.silhouette_shader()`, untextured rect, A | `sample_miss` for event hover silhouette. The preview recipe now loads its factory and matches the standalone preview target. One further pipeline is unattributed. |
| Demo 25201 · combat play (1,2) | 433.621 / 399.630 | `BoardOcclusionUnitAttacks.Ink`, widened hard and AA polylines, O | `not_admitted` for the probable source. `Attack_2_3` submits the only newly observed command on the frame. Occluded enemy attack outline matches both live stroke shapes. The cache file alone does not establish which stroke compiled. |
| Demo 4747 · begin combat (1,1) | 408.856 / 283.913 | `BoardOcclusionSilhouettes.content_attack_shader()`, solid polygon and widened hard/AA polylines, O. TeamOutline also draws `board_occlusion_silhouettes.gdshader` as a texture rect, O. | `not_admitted`. Occluded tile attack marker and board unit occlusion and team ink cover both candidates. The interval has one canvas count and two cache additions. |
| Tour 4751 · event open (0,-1) | 333.401 / 314.726 | `EventRewardSeparation.silhouette_shader()`, untextured rect, A | `sample_miss` for the same event hover sample. One further pipeline is unattributed. |
| Demo 42788 · event open (0,3) | 283.954 / 226.193 | `EventRewardSeparation.pool_shader()`, untextured rect, O. The visible silhouette uses `silhouette_shader()` with the same shape and target. | `sample_miss`. The factory now loads on title idle for both opaque recipes. The pool's cache file identifies the single compile. |
| Tour 3307 · boss begin (4,0) | 246.447 / 245.000 | `DragonBodyFx.GlowShader`, Zekarion Sprite2D texture rect, A | `not_admitted`. The headless production fixture binds the Shader to the sprite in its own viewport. The warm demo first wrote `eebaefa6` on the sprite sample at frame 458. Both dragon samples use the isolated rig target. |
| Demo 19672 · traverse (1,1) | 225.813 / 225.277 | `graftwright_type.gdshader`, bitmap glyph quads with outline, O | `not_admitted`. The headless label and shaded room and shop label sample share the Shader and bitmap outline path. |
| Demo 5465 · begin combat (1,1) | 159.426 / 103.909 | `TargetedTileHighlight.ShaderSource`, untextured rect, O | `not_admitted`. The board targeting ink sample matches the decal. |
| Demo 37022 · traverse (-2,1) | 231.736 / 20.914 | `MagicPurgeOverlay.BurnShader` on PurgeCardComposite, texture rect, O | `sample_miss`. The composite samples the transparent card view but draws to the opaque root. Its recipe warms only that pipeline. |
| Demo 40200 · scavenger open (3,0) | 154.912 / 15.170 | `ScavengerSignage.ink_shader()`, bitmap glyph quads without outline, O | `not_admitted`. Scavenger title ink matches the wares title. |
| Tour 283 · difficulty table open | 202.352 / 14.173 | Canvas default material, per-vertex colour polygon, widened AA polyline, AA line, O | `not_admitted`. Opening DepthDialog cancelled title idle with 36 recipes pending. Difficulty table canvas now leads the added title queue because the dialog closes that window. |

The focus probe reported `PERF174C SIGNATURES: PASS matched=16 failures=0`
for the identified or probable commands. It also reported `initial_miss=true
loaded=true drawn=true` for section map fog, section transition text band,
event reward pool, event reward silhouette, event result edge, event hover
silhouette, card action context glow, and campfire card purge composite.
Past the initial miss, the title worker uses the loaded game resource, and
loading or room entry can still borrow it. Late or cancelled preparation
does not extend the join deadline. The two last-mentioned process-heavy
screens and the purge composite are covered only at the pipeline level.

The second pipeline on frames 21879 and 4751 remains unclassified. Neither
trace exposes a second shader/command identity or separate cost. The entire
draw intervals, 433.796 and 314.726 ms, are upper bounds. The title baseline
occupied nearly the full long-dwell opportunity in the source run
(demo frames 363–374, tour 270–282). Its earlier placement and the paid
cover order and allowance are preserved. The residual title order gives the
ranked signatures the remaining free submissions. Lower-ranked signatures
can still miss their window if the measured title and covered budget expire.
The draw costs at risk are listed per row above. Native confirmation is
required before crediting any row as eliminated.

#### Fix round 1

Release `e5ffc8b9c` drew its pre-battle panel and acquisition samples under
the short-dwell cover. The long dwell also reached the hidden object
silhouette at title and the outer rim, panel icon, team ink and targeting
under cover. In the round-0 short take, three resumed optional samples at
frames 1124–1126 ran ahead of pending baseline work. Resumed added samples
now rejoin at their original rank. The release opening recipes and map
band precede the paid new-run tail.

The opening shader trace maps `665f082b` to section transition text band,
`4d12c392` to hidden object silhouette, `966f2cb4` to panel icon treatment,
and `ef0f82e8` to outer rim edge silhouette. The map band had one compile
and a 12.294 ms draw on tour frame 1456. Difficulty table stays first among
the added title recipes since it can draw before a run loads. The other
identified fix-list recipes are eligible under a new-run cover. Their
private Shader references and target settings are sufficient to build them
without encounter state. The new-run tail skips recipes whose estimate
does not fit the allowance and tries the next affordable recipe. The
1,500 ms shared allowance and the reveal join still bound completion.

Of the 15 native-1203q rows audited, atmosphere additive particles returns
to the 470 ms fallback (tour frame 399, zero compiles). Section map routes
moves from demo frame 310 (zero compiles) to tour frame 271 (two compiles,
9.512 ms). The other 13 retain their receipts. Seven additional estimates
come from the round-0 native receipts. The provenance fixture includes
compile counts, commands or submitted recipes, and draw times. A missing
measured row warns once. The 6 intentional fallback names are explicit
in the cost table.

#### Fix round 2

In `native-r1-20261204T104158Z` at the 1.0 s dwell, `loading/prepare` took
10,923.721 ms on r1 and 9,255.085 ms on release. Frames with preparation work
accounted for +1,678.657 ms. Frames without preparation work accounted for
−10.021 ms. The later billed join wait differed by 48.911 ms and billed
draws by 40.109 ms. The excess was in preparation frames, led by renderer
draws. R1 frame 998 drew the dialogue portrait, ground contact shadow
fallback and tile contact burst in 1,353.6 ms. Release frame 1141 drew the
portrait and two board polygons in 740.9 ms. The smaller round-0 singleton
estimates let the original loader stack cold variants in the same draw.

Normal New Run loading uses the release queue and its batching estimates.
Title baseline batching also uses those estimates. Title retries retain
their rank, and their pending loads still transfer to the collector on
departure. The generic paid New Run tail from round 1 is removed.

A separate, one-time New Run preparation window follows the normal join.
It uses the first-use order below and stops at the first unavailable or
unaffordable draw. The numbers are the game frame intervals in the native
r1 receipt. The keys in `fixtures/native-first-run-keys.json` retain the
shader source, command, blend and all four canvas target fields.

| Order | Recipe | Demo dwell | Frame | Estimate |
|---:|---|---:|---:|---:|
| 1 | Masked exit fill and ring | 1.0 s | 1199 | 574.551 ms |
| 2 | Turn-order portrait coverage | 1.0 s | 15512 | 890.265 ms |
| 3 | Board targeting ink | 6.0 s | 19188 | 358.973 ms |
| 4 | Event hover silhouette | 1.0 s | 70496 | 523.345 ms |
| 5 | Occluded enemy attack outline | 1.0 s | 80394 | 513.053 ms |

The baseline floor recipe masks the unmodified art shader. The exit
painter masks the impact-flash derivative, which the census tags
`inline:701cd6e8…`. Its solid polygon and antialiased polyline draw together
with the live Shader object. The portrait coverage uses an additive solid
polygon on the transparent target with MSAA disabled. At both recorded
dwells the first two draws model 1,464.816 ms, leaving too little for
targeting. The 1,500 ms deadline gates every submission. A renderer draw
already in flight is indivisible. The census reports the observed
`first_run_extra_ms` separately from the baseline wait.

Godot exposes no per-key Metal pipeline-cache query here. A local completion
receipt checks the engine, graphics profile, build, target keys and persisted
CanvasShaderRD artifacts before skipping repeat work. The warm model uses
zero added work. The window also skips signatures already acknowledged
by the title or normal loader in the current process.

The first-frames probe re-hits a visible help control before capturing
`first-begin`. This resolves the cursor after the Begin button disappears,
using normal input on both arms.

For the native perf-174c A/B, pin the shipping arm and cold covered-time gate.

~~~sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/perf-174c &&
python3 tools/hitch_census/census.py first-session --task-id perf-174c \
  --fresh-metal-bundle \
  --covered-ab --title-dwells 1.0 6.0 --baseline-rev e5ffc8b9c \
  --covered-budget-ms 1500 --seconds 900 \
  --output "/private/tmp/labyrinth_codex/perf-174c/native-$(date -u +%Y%m%dT%H%M%SZ)"
~~~

### Historical round 3 freeze ranking and capture clocks

The covered A/B requests **6.0 seconds on the first interactive title** for
the candidate demo, warm control and release demo. The driver records both
the requested dwell and the actual input-frame time. The tour uses the same
dwell before opening the difficulty table. The catalog carries the
`native-1203f` release ranking, the recipe witnesses found in the new run,
and the attributed draw time. Title draws are excluded from paid cover
time. The aggregate comparison uses measured loading and door game time.

The scheduler uses a 700 ms estimate for admitting additional work to one
frame, with three pipeline slots as the upper bound. The initial singleton
estimate comes from the roughly 470 ms pipelines at frame 317. The prewarm
worker measures native elapsed draw time and pipeline count at completion.
A slow observed batch can raise the estimate for later frames. Additional
cover draws share a 1,600 ms reservation across the loading and room-entry
workers, leaving 400 ms for variance and live work against the 2,000 ms
A/B allowance. Release's original covered board samples keep their normal
preparation window. The native A/B remains the source of truth for the cap
and allowance, since a submitted renderer draw cannot be interrupted.

The masked exit keeps the board's exact white-flash Shader RID. The sample
uses its own ShaderMaterial, draw item, and texture on a separate viewport.
The isolation probe compares exit-node state, both materials and their
shader parameters, and the cursor after every phase. The first-frame
capture uses the same clock for retained exit-ring commands built before
reveal and the first visible draw. The loading cursor bearing uses the
capture cue's clock instead of the phase accumulated across earlier
loading states. Both clocks apply equally to release and candidate in the
capture overlay. All pixels of the original five semantic frame cues are
still compared.

At frame 26530, `2d80a270` decodes to the same multiplier shader as
`PixelContactShadow`. Release frame 327 shows its texture-rect contact
pool and colour-mesh footprint on the opaque board target, both in
blend-multiply. These two shapes are in the ranked queue. The 163 ms
first-room silhouette allocation remains a texture-upload row.

### Historical round 2 covered-time comparison

Add `--covered-ab` to `first-session` to run the candidate demo cold and
warm, the candidate tour cold, then the release demo cold. The release
overlay reads the changed shipping scripts from Git at `f9bda86f3` and
borrows the unchanged project imports. Both demo arms use the same seed,
cap, and requested title dwell. The release checkout is outside this path.
The comparison reports the loading and door sums, title idle, the worst
covered frame, and wall time from Begin through the end of the first
reveal. Title idle is excluded from the 2,000 ms allowance. The report also
keeps per-beat cover time and the list of observed covered frames over
1,250 ms. Each bundle's runner HOME is removed after its catalog is written.

| Native-1203e row | Evidence and placement |
|---|---|
| First room, 509 | `9d5ebcff` contains the white-flash art branch. `a5da19aa`, warmed at 349, is the separate floor shader. The exit draws a solid polygon and widened AA polylines with the shared masked art shader in blend-mix on the opaque board target. Both shapes are in first-room prep. |
| Pre-battle, 4306 | `d78af0f2` has the RGB coverage flag. The live turn-order mask raster is an additive solid polygon on the transparent no-MSAA coverage viewport. The recipe was outside new-run loading and the short entry window could finish before it ran. It now precedes the first fight on title idle or loading. |
| Begin, 4757 | `1dd5ffb9` matches the TeamOutline texture rect, blend-mix on the opaque board target. The recipe moves from entry to first-fight prep. |
| Begin, 5486 | `fb28f219` matches the targeting decal's untextured rect on the opaque board target, blend-mix. The recipe moves from entry to first-fight prep. |
| Difficulty table, 257 | The receipt shows 187 ms in process, 14 ms in draw, no cache addition, and no unacknowledged title-idle recipe. It cannot identify the pipeline. Panel opening now stops the title worker before constructing controls, and the worker rechecks the title before drawing. The overlay records the panel's own draw shapes separately. |
| Boss, 3277 | `eebaefa6` matches the dragon body glow shader. The rig binds it in blend-mix to textured sprites or polygons in its transparent no-MSAA maquette viewport. Its samples are selected from the destination's boss and enabled glow data. The ledger discards workers whose owning scene has exited. |

The queue reserves at most three pipeline slots, charging multiple slots
for compound canvas commands. The floor and mask variants are separate
draw batches. The loading worker also stays paused through live board and
staged UI construction. At 431 in the demo and 388 in the tour, one recipe
draw coincided with four live pipelines during construction. The shared
trail glint and composite now have earlier slots. Native timing decides
whether the remaining live work fits the 1,250 ms limit.

Removed the duplicate enemy shadow dissolve sample, whose live effect
already submits during board construction, and the speculative board cel
primitive during opening, which had no independent warm opening draw
witness in the census. The legacy turn-order clip is retained for the
actual fallback path.

### Round 1 attribution

Use the game-time columns for thresholds. Bot work is still available in
`known_driver_us`. First-use evidence is a compile, a cache addition, or a
first-observed texture payload of at least 1,000,000 bytes. Re-uploads retain
their creating sites. The warm time is the visible game-time maximum for the
corresponding beat occurrence. Fixture setup is retained for inspection and
excluded from the tour's reveal measurements.

The original `native-1203d` receipt predates cover opacity and all-frame
game-time sampling. It can be reduced again for known driver time and
attribution. It has no complete cover totals and the original cover labels
cannot be checked against the node retroactively. The round 1 receipt
records the cover witness and totals for all frames. Room entry uses the
existing board and room HUD dip, where the backdrop and top bar remain on
screen. This is recorded as `room_dip`. A visible modal over the dipped
board keeps its visible classification.

The post-fight draw-only spike in room (1,1), frame 19710, added
`fec46ce23b182f09a87373bedcda0ccab94efd8a`. The compressed Metal stage code
uses `m_line_height` and `m_glyph_position` and matches
`res://scripts/graftwright_type.gdshader`. Its glyph draw is now sampled
under the loading cover. Keep `unattributed` for an unmatched compile and use
this cache match as separate evidence. The count supplies no pipeline ID.

| Demo row | Work moved or prepared |
|---|---|
| (a) first room and map | Load the board mask and card render recipes before reveal. Sample the section map text band against the main canvas format. |
| (b) first pre-battle | Sample panel finish, acquisition burst and the two sprite rim shaders on loading. |
| (c) first Begin | Sample the masked attack marker with its polygon and polyline commands on loading. |
| (d) post-fight traversal | Sample the Graftwright shader with a glyph draw on loading, before the first reward. |
| (e) events | Sample the pool, silhouette and edge shaders, including the transparent silhouette target. |
| (f) later room entry | Gate wisp, trail, electric and mask recipes on actual board opacity and modal scope. |
| (g) first enemy attack | Sample the occluded attack outline with the threat tile polyline operation. |
| (h) campfire traversal | Sample card burn in the campfire entry phase. Leave the repeated occlusion upload on its existing path. |
| (i) scavenger | Sample the glyph banner and panel shaders. The warm remainder remains in the catalog. |

Submissions use the existing presentation windows. A pending batch is
cancelled at reveal and remains eligible for its next applicable cover.
The current implementation adds no wait solely to drain that queue.
Metal timing is required to determine whether the available covered frames
are enough for every route and whether the added work fits both limits.

In room (-2,1), the accepted door action at frame 38367 precedes four
re-uploads at 38368–38371, costing about 228, 131, 126 and 199 ms of game
time. The opening animation swaps the door source texture each step. The
eight approved door frames have distinct alpha buffers, and that buffer
feeds the occlusion coverage and mask. Reusing a texture across those
frames could change silhouettes. Frames 37221 and 37333 cost 155 and 170 ms
after campfire and map activity. Their receipt identifies the upload call
sites, including a smaller atlas allocation, and contains no source-pixel
hashes to prove equality. All six are left on the existing path. A later
design could separate the invariant prop atlas from the animated door
coverage, preserve draw order, and reuse only exact geometry and pixel
matches. See `combat_board_view.gd`'s door source frame and
`board_occlusion_sources.gd`'s blocker source extraction.

### Godot 4.6.1 shader baker

1. The baker requires RenderingDevice. It enumerates embedded shader
   variants and asks each exported Material for its native shader version.
   Canvas ShaderMaterial exposes that version, including for a material
   whose source is an external `.gdshader`. The resource walk does not
   execute GDScript. A bare shader bound only at runtime and a shader
   generated by `Shader.new()` and a code assignment do not supply a
   version during export. An identical version collected elsewhere can
   still produce a cache hit. [Export activation and variants](https://github.com/godotengine/godot/blob/4.6.1-stable/editor/export/shader_baker_export_plugin.cpp#L49-L61),
   [export material walk](https://github.com/godotengine/godot/blob/4.6.1-stable/editor/export/shader_baker_export_plugin.cpp#L249-L325),
   [Canvas native shader version](https://github.com/godotengine/godot/blob/4.6.1-stable/servers/rendering/renderer_rd/renderer_canvas_render_rd.cpp#L1500-L1504).
2. The baker packages compiled shader versions under the ShaderRD cache
   path. Runtime lookup checks the user cache and then the packaged cache.
   A compatible packaged hit skips stage compilation and the corresponding
   user cache write. Metal can package MSL and optionally a metallib.
   D3D12 uses its own target container. Render pipeline creation still
   specializes the stages and calls the driver for the draw state and
   attachment format. The bake can save shader-stage work in the frame
   that also creates a pipeline. The measured saving depends on the
   packaged shader and driver. [Export cache write](https://github.com/godotengine/godot/blob/4.6.1-stable/editor/export/shader_baker_export_plugin.cpp#L197-L206),
   [stage conversion](https://github.com/godotengine/godot/blob/4.6.1-stable/editor/export/shader_baker_export_plugin.cpp#L377-L400),
   [runtime lookup and compile](https://github.com/godotengine/godot/blob/4.6.1-stable/servers/rendering/renderer_rd/shader_rd.cpp#L365-L416),
   [runtime write and compile dispatch](https://github.com/godotengine/godot/blob/4.6.1-stable/servers/rendering/renderer_rd/shader_rd.cpp#L472-L522),
   [Metal container](https://github.com/godotengine/godot/blob/4.6.1-stable/drivers/metal/rendering_shader_container_metal.mm#L519-L591),
   [D3D12 container selection](https://github.com/godotengine/godot/blob/4.6.1-stable/editor/shader/shader_baker/shader_baker_export_plugin_platform_d3d12.cpp#L34-L47),
   [Metal pipeline creation](https://github.com/godotengine/godot/blob/4.6.1-stable/drivers/metal/rendering_device_driver_metal.mm#L1969-L1989),
   [D3D12 pipeline creation](https://github.com/godotengine/godot/blob/4.6.1-stable/drivers/d3d12/rendering_device_driver_d3d12.cpp#L4834-L4861).
3. The shared pipeline map can schedule creation on a worker. Canvas RD
   uses one specialization iteration and asks the map to wait, so the first
   canvas draw blocks until that pipeline is available. The Canvas path
   has no asynchronous first-draw fallback in this version.
   [Canvas pipeline lookup](https://github.com/godotengine/godot/blob/4.6.1-stable/servers/rendering/renderer_rd/renderer_canvas_render_rd.cpp#L438-L465),
   [pipeline worker and wait](https://github.com/godotengine/godot/blob/4.6.1-stable/servers/rendering/renderer_rd/pipeline_hash_map_rd.h#L130-L181).

The editor-binary census cannot test the exported cache. Export two
otherwise identical builds with the baker toggled, give each a fresh user
directory and platform driver cache, and run the same native route at the
same settings. Compare packaged cache hits, new user shader-cache files,
canvas pipeline counts and game-time frames. Separate the CPU shader-stage
time from pipeline creation. A decrease in cache files can occur with the
same canvas pipeline count. Keep runtime-generated masks as a separate
case.
