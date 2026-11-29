# DRR-03 implementation report

Base `d4b8ee6d6` on `codex/drr-01`. Implementation remains uncommitted in `codex/drr-03`. All six changes use the existing effect data, rig inputs and art records.

## Acceptance

| Finding | Implementation and proof |
| --- | --- |
| 1. Teardown while baking | The mount reads one original `Image` per source path on the main thread. The worker receives images and CPU data. Its bake has no texture load or readback. The standalone Godot 4.6.1 release-template probes use a Steam Demo Linux PCK with a `CompressedTexture2D` and no raw PNG at runtime. The drr-01 completed-bake control frees normally. The pending-bake reproduction stops inside `renderer.free()`. The fixed pack covers the completed control, immediate pending free and 20 randomized pending frees. |
| 2. Late reduced-motion bind | Binding glow materials requests one body viewport update. The first rest frame is acknowledged before the bake binds in the probe. Both trees bind two materials with glow `0.46875`. The viewport changes from disabled on drr-01 to update-once on the branch, with no further request on the next steady frame. |
| 3. Rear rest as a copy | The `copy` operation requires the selected actor's declared catalog `art_path`. The in-memory rear-rest substitution is rejected as an unsupported derivative path. |
| 4. Scoped derivative check | Selecting a kit derivative also validates its canonical front rest, deduplicated by path. A strict catalog-still check rejects the front-rest record with its judge removed. The in-memory tamper probe preserves the real registry and image files. |
| 5. Held dragons | Only the mounted FX node processes the effect after the pose update. The board checks the live definitions before its extra renderer lookup. For each held dragon, 600 simulated draws went from 600 FX ticks, 600 extra lookups and 600 dispatches to zero of each. The mounted clock probe also verifies that the effect follows the owning renderer's process state. |
| 6. Repeated particle submission | Identical cells and placement reuse the current canvas commands. The seeded 600-frame idle records 12 repeated submissions on drr-01 and zero on the branch. The probe also verifies that the same cells resubmit when moved and clear on disable. Glow updates continue through the rig viewport. |

```text
DRR03 1 before=timeout_exit_124 after=free_17913us_stress_20of20_max_440944us PASS
DRR03 2 before=disabled_0.46875 after=update_once_0.46875 PASS
DRR03 3 before=accepted after=rejected PASS
DRR03 4 before=accepted after=rejected PASS
DRR03 5 before=600_ticks_600_lookups_600_dispatches_each after=0_ticks_0_lookups_0_dispatches_each PASS
DRR03 6 before=12/600_reissues after=0/600_reissues PASS
DRR03 PASS cases=6
```

[Baseline pending-free events](../../output/drr03/pack-final/before/pending.events) · [Fixed immediate free](../../output/drr03/pack-final/after/pending.log) · [Fixed 20-free loop](../../output/drr03/pack-final/after/stress-serial.log) · [Tamper results](../../output/drr03/after/art-tamper.log) · [Held counters](../../output/drr03/after/held.log) · [Reduced-motion and idle counters](../../output/drr03/after/runtime.log)

The fixed pack also returned from all 20 frees in the concurrent trial. Two frees in that run exceeded the probe's 1-second bound, with a maximum of 1.516 s. The serial rerun of the same pack met the bound in all 20 frees. [Concurrent trial](../../output/drr03/pack-final/after/stress.log)

## Focused checks

| Check | Observed result |
| --- | --- |
| Dragon body FX witness | `DFX-03 REGRESSION: 2880 frames byte-identical` and `DFX-03 WITNESS: PASS`. The additional all-six-dragon cell maps passed on each tree and `cmp` returned 0 for all 5,760 frames. [Witness log](../../output/drr03/after/body-fx.log) · [All-six map log](../../output/drr03/after/dfx03.log) |
| Dragon cutouts | `DRR01 FOCUSED GODOT PASS failures=0`. [Log](../../output/drr03/after/dragon-cutouts.log) |
| Art identity | `Ran 111 tests in 371.077s` and `OK`. [Log](../../output/drr03/after/art-gate.log) |
| Strict Iskaldra | `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)`. [Log](../../output/drr03/after/strict.log) |
| Approved asset pins and production pack smoke | Standalone rerun `Ran 1 test in 35.802s` and `OK`. [Log](../../output/drr03/after/pins-serial.log) |
| Rules text | `Ran 3 tests in 0.461s` and `OK`. [Log](../../output/drr03/after/rules-text.log) |
| Python isolation audit | `ISOLATION AUDIT: 59 modules`. No test modules were added. [Log](../../output/drr03/python-audit.log) |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 105.545s`, `FAILED (failures=2)`. The approved-content pack builder reached its 30-second timeout, and the runner-cancellation test reported `Child did not start`. The selector stalled on repository-wide Git inspection with `--changed-since HEAD`. The audited `--all-groups` plan selected only the default group. The runner's optional timing-cache write was denied by the sandbox. [Log](../../output/drr03/python-default.log) |

The isolated baseline runner-cancellation test emitted the same `Child did not start` failure, with `Ran 1 test in 5.064s` and `FAILED (failures=1)`. [Baseline log](../../output/drr03/before/runner-start.log)

## Reproduce headlessly

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-03
tools/drr03/export.sh ../drr-01 "$PWD/output/drr03/replay-pack-before" before
tools/drr03/export.sh . "$PWD/output/drr03/replay-pack-after"
for probe in runtime held; do
    python3 tools/godot_task_runner.py --task-id drr-03 --stream --project "$PWD/../drr-01" -- \
        godot --headless --path "$PWD/../drr-01" --script "$PWD/tools/drr03/$probe.gd" -- --before
    python3 tools/godot_task_runner.py --task-id drr-03 --stream -- \
        godot --headless --path . --script "tools/drr03/$probe.gd"
done
python3 tools/drr03/art_tamper.py ../drr-01 .
tools/drr03/native.sh ../drr-01 "$PWD/output/drr03/replay-look" --dry-run
```

## Fixed-time look

The same verified depth-4 fight fixture ran on both trees. The CPU render inputs match at idle 0.0, 0.75 and 1.5 seconds and at the reduced-motion rest. This comparison covers pose, bone transforms, glow level, glow-mask bytes and ordered particle rectangles and colours. Reduced motion is sampled after the steady glow has been applied on both trees. Finding 2 separately checks the late-bind timing.

```text
DRR03 look rest_reduced changed_input_fields=[] different_rgba_pixels=native-pending
DRR03 look idle_0 changed_input_fields=[] different_rgba_pixels=native-pending
DRR03 look idle_075 changed_input_fields=[] different_rgba_pixels=native-pending
DRR03 look idle_150 changed_input_fields=[] different_rgba_pixels=native-pending
```

[Fixture manifest](../../output/drr03/look-headless/fixture.json) · [Comparison](../../output/drr03/look-headless/look_differences.json) · [Rehearsal log](../../output/drr03/look-headless.log)

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-03 && tools/drr03/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/drr-01 "$PWD/output/drr03/native"
```

The script runs the following fixture command from the drr-03 worktree, with a unique run ID and the supplied output directory.

```sh
python3 tools/inspection_fixture.py --task-id drr-03 --run-id "drr-03-look-$$" --manifest "$PWD/output/drr03/native/fixture.json" --scenario dragon --dragon-id iskaldra --dragon-case encounter --dragon-depth 4
```

It calls `tools/visual_probe_runner.py` for the rest and idle contracts on both worktrees at 1920×1080, 100% UI scale, and `LABYRINTH_CEL_LOOK=all`. The full-fight comparison is `output/drr03/native/fight_drr01_left_drr03_right.png`. Individual captures are under `before/{rest,idle}` and `after/{rest,idle}`. `look_differences.json` reports exact differences in Iskaldra's body composite, with a per-sample delta PNG if any pixels differ. The macOS 4.6.1 release template ran the separate teardown proof headlessly.

## Files changed

- `scripts/dragon_body_fx/{layer,renderer,source}.gd` and the body-FX hooks in `scripts/combat_board_view.gd` and the six dragon cutout renderers.
- `tools/art_identity_gate.py` for derivative path and parent validation.
- `tools/drr03/` for the in-memory tamper probe, runtime probes, minimal export project and runner, native captures and contracts, comparison tool and this report.

## TODO_DESIGN placeholders

None.

## Chosen defaults

- Proof seed 42, 60 Hz, 600 idle and held samples, a 10-second runtime bind deadline, and a 512×512 synthetic body placement with 64-pixel proof tiles.
- Release-pack stress uses one copied Iskaldra head for the minimal case and 32 instances for each of 20 fresh bakes. Seeded delays range from 0 to 20 ms, with a 1-second free-time assertion and a 12-second process timeout.
- The capture reuses the depth-4 inspection fixture, inherited 600-frame mount bound and 1920×1080 proof surface. It advances idle at 60 Hz and waits three presentation frames per still. The snapshot and at-rest files use the same fixture on both sides.

## Open issues

Native RGBA comparison is pending a windowed run. The headless output comparison above covers all four requested sample times.

## Round 1

The initial measurement used the earlier 4.6.1 macOS release binary with a rebuilt Steam Demo Linux probe pack containing the production Iskaldra renderer and both complete facings. The earlier teardown pack contained one head texture. The compressed lane uses imported textures in the staged probe to exercise `ResourceLoader` and `get_image()`. The raw lane retains the shipped `importer="keep"` sidecars and verified that all 43 source PNGs were present in that pack. Timers live only in the staged proof copies.

| Pack lane | Round 0 FX setup and reads | Round 1 FX setup and reads |
| --- | --- | --- |
| Compressed fallback | `DRR03 MOUNT reads=43 total_ms=19.900 max_read_ms=1.937`. One mount frame. FX setup took 22.037 ms. | `DRR03 MOUNT reads=43 total_ms=4.871 max_read_ms=0.278 max_frame_ms=2.583 PASS`. Zero reads in setup and three read frames. FX setup took 0.715 ms. |
| Shipped raw import settings | `DRR03 MOUNT reads=43 total_ms=6.829 max_read_ms=0.415`. One mount frame. FX setup took 7.881 ms. | `DRR03 MOUNT reads=43 total_ms=3.176 max_read_ms=0.233 max_frame_ms=2.332 PASS`. Zero reads in setup and two read frames. FX setup took 0.545 ms. |

`total_ms` sums original-image calls. `max_frame_ms` includes FX setup and the complete read or dispatch spans in each frame. The raw control also logged total cold renderer construction of 48.385 ms before and 17.452 ms after. That includes rig construction and texture preparation outside this change. The headless timing excludes native GPU readback latency.

[Compressed before](../../output/drr03/round1/mount-before-compressed.log) · [Compressed after](../../output/drr03/round1/mount-final-compressed.log) · [Raw before](../../output/drr03/round1/mount-before-raw.log) · [Raw after](../../output/drr03/round1/mount-final-raw.log)

### Implementation

- `scripts/dragon_body_fx/bake_inputs.gd` queues the unique original paths for each shared cache entry. The mounted layer acquires images in `_process` with a 2 ms budget and starts at least one read per frame. It estimates the next read using the slowest observed read. An individual synchronous read can outlast the budget.
- `layer.gd` and `source.gd` hand off the completed CPU inputs once. The last owner discards an unfinished acquisition immediately. Once dispatched, the renderer can reap a CPU-only worker. `bind_when_ready()` returns false while either phase is pending.
- `tools/art_identity_gate.py` follows the derivative's declared parent path during selection. A scoped portrait tamper that declares the rear rest now also rejects that rest's missing judge. The existing derivative policy still requires front-rest pixels for the currently approved copy and portrait operations.
- Proof updates are in `tools/drr03/`. The round-zero FX draw, glow redraw, and held-dragon code remains as approved. No `TODO_DESIGN` placeholders were added.

### Finding replay

```text
DRR03 1 before=timeout_exit_124 after=20_read_frees_max_2696us_20_bake_frees_max_66296us PASS
DRR03 2 before=disabled_0.46875 after=update_once_0.46875 PASS
DRR03 3 before=accepted after=rejected PASS
DRR03 4 before=accepted after=rejected PASS
DRR03 5 before=600_ticks_600_lookups_600_dispatches_each after=0_ticks_0_lookups_0_dispatches_each PASS
DRR03 6 before=12/600_reissues after=0/600_reissues PASS
DRR03 PASS cases=6
```

The immediate pending-bake free also completed in 3.268 ms. Each of the 20 read-phase frees observed a partially read cache entry and `task=-1`. Each fresh mount acquired a new cache entry. [Baseline hang](../../output/drr03/round1/baseline-teardown.log) · [Read frees](../../output/drr03/round1/read-teardown-final.log) · [Bake frees](../../output/drr03/round1/bake-teardown-final.log)

The declared-parent probe reported `DRR03 declared_parent before=skipped after=checked PASS`. [Strict tamper cases](../../output/drr03/round1/art-tamper.log) · [Runtime before](../../output/drr03/round1/runtime-before.log) · [Runtime after](../../output/drr03/round1/runtime-after.log) · [Held before](../../output/drr03/round1/held-before.log) · [Held after](../../output/drr03/round1/held-after.log)

### Focused checks

- `DFX-03 MAP CAPTURE: PASS`. All 5,760 frames of six-dragon particle maps were byte-identical to drr-01. [Map log](../../output/drr03/round1/body-fx-maps.log)
- `DFX-03 REGRESSION: 2880 frames byte-identical` and `DFX-03 WITNESS: PASS`. The historical witness checks the private worker ID immediately after mounting. The copies under `output/drr03/round1/witness-scripts` wait through both phases using `bind_when_ready()` and keep all assertions. [Witness log](../../output/drr03/round1/body-fx.log)
- `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)` for Iskaldra. [Strict log](../../output/drr03/round1/art-strict.log)
- Art identity suite reported `Ran 111 tests in 95.960s` and `OK`. [Art identity log](../../output/drr03/round1/art-gate.log)
- Approved asset pins and pack smoke reported `Ran 1 test in 17.850s` and `OK`. [Approved pins log](../../output/drr03/round1/pins.log)
- The fixed-time fight rehearsal again reported `changed_input_fields=[]` at idle 0.0, 0.75 and 1.5 seconds and at the steady reduced-motion rest. [Rehearsal log](../../output/drr03/round1/look-headless.log) · [Comparison](../../output/drr03/round1/look-headless/look_differences.json)

### Native mount measurement

Run both commands from the prepared worktree. The first uses the preserved round-zero measurement sources. Both stage the demo assets and use `tools/export_game.py --preset 'Steam Demo macOS'` to export a diagnostic app with the real Iskaldra renderer. The second checks the 4 ms threshold.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-03
DRR03_MOUNT_BASELINE="$PWD/output/drr03/round1/mount-before-raw/project" \
  tools/drr03/mount.sh "$PWD/output/drr03/round1/native-before" demo
tools/drr03/mount.sh "$PWD/output/drr03/round1/native-after" demo --sliced
```

The windowed measurement and native RGBA comparison remain open. The native capture command above still applies. The mount probe uses a 10-second bind deadline and a 30-second process timeout. The acquisition teardown probe uses seed 42 to select targets from the first 16 reads in 20 fresh mounts, with a 1-second free-time bound.

## Round 2

The baseline is the design owner's `86e792b5b` commit. The look rehearsal uses an archived copy of its sources and the local import cache. The owner's earlier native proof reported zero differing RGBA pixels and, on the demo export, zero mount-frame reads with a 2.317 ms peak FX preparation frame.

| Review finding | Before | After |
| --- | --- | --- |
| 1. Pending reattach | The old cache entry reported ready with no bound facings. The particle canvas failed to return. | The layer releases one cache reference on exit and reacquires on entry. A sole acquisition restarts, and a surviving owner's acquisition is reused. Both facings bind before readiness. Re-entry restores the particle canvas, render callback and viewport dependency. The probe completed 120 full-motion FX ticks and preserved the running state through a second detach and reattach. |
| 2. Strict provenance | Missing portrait and changed catalog still relabelled as legacy both passed. | Strict mode derives the required paths from the adoption kits and enemy catalog. It requires an actor-owned kit derivative at both paths, checks the expected operation and its registered parent, and rejects both tamper cases. The genuine records pass. |
| 3. Mount-frame reads | Eight reads landed in the frame that mounted from a `process_frame` continuation. | The entry records its creation frame and defers its first slice. The probe samples at the next frame signal and reports zero reads during the entire mount frame. |
| 4. Queued deletion | The queued renderer and layer each performed the last read, dispatched a worker and reaped its bake. | Both bypass acquisition. The probes observed zero reads, no dispatch and no wait. |
| 5. Cold DFX witness | The worker-ID predicate skipped the wait while source images were still pending. | The checked-in witness polls `bind_when_ready()` within its existing limit and measures the actual bind call. The inherited DFX-03 cold run passes. |

```text
DRR03 REATTACH reads=1 fresh=false ready_on_entry=true bound=false display=false ticks=0 kept_state=false FAIL
DRR03 REATTACH reads=1 fresh=true ready_on_entry=false bound=true display=true ticks=120 kept_state=true PASS
DRR03 REATTACH reads=1 fresh=false ready_on_entry=false bound=true display=true ticks=120 kept_state=true PASS
DRR03 ADOPTION clean before=accepted after=accepted PASS
DRR03 ADOPTION missing_portrait before=accepted after=rejected PASS
DRR03 ADOPTION legacy_catalog before=accepted after=rejected PASS
DRR03 MOUNT_FRAME_READS=8
DRR03 MOUNT_FRAME_READS=0
DRR03 MOUNT reads=43 total_ms=10.767 max_read_ms=0.751 max_frame_ms=2.067 PASS
DRR03 QUEUED_DELETE target=renderer reads=1 dispatch=true waited=true FAIL
DRR03 QUEUED_DELETE target=renderer reads=0 dispatch=false waited=false PASS
DRR03 QUEUED_DELETE target=layer reads=1 dispatch=true waited=true FAIL
DRR03 QUEUED_DELETE target=layer reads=0 dispatch=false waited=false PASS
DFX-03 WITNESS: FAIL
DFX-03 WITNESS: PASS
```

[Reattach before](../../output/drr03/round2/reattach-before.log) · [Reattach after](../../output/drr03/round2/reattach-after.log) · [Shared owner](../../output/drr03/round2/reattach-shared.log) · [In-memory tamper checks](../../output/drr03/round2/adoption.log) · [Mount before](../../output/drr03/round2/mount-before.log) · [Mount after](../../output/drr03/round2/mount-after.log) · [Queued renderer](../../output/drr03/round2/queued-renderer-after.log) · [Queued layer](../../output/drr03/round2/queued-layer-after.log) · [Cold witness before](../../output/drr03/round2/witness-before.log) · [Cold witness after](../../output/drr03/round2/witness-after.log)

### Round 2 focused checks and look

- The fixed-time headless rehearsal against the archived commit reported `changed_input_fields=[]` at idle 0.0, 0.75 and 1.5 seconds and at the steady reduced-motion rest. The comparison covers pose, bone transforms, glow-mask bytes, material level and ordered particle rectangles and colours. Godot's headless backend yielded no rendered RGBA captures, so its receipt says `different_rgba_pixels=native-pending`. [Look log](../../output/drr03/round2/look-headless.log) · [Comparison](../../output/drr03/round2/look-headless/look_differences.json)
- The unmodified DFX-03 assertion suite reported `DFX-03 REGRESSION: 2880 frames byte-identical` and `DFX-03 WITNESS: PASS`. The six-dragon regression reported `DFX-03 MAP CAPTURE: PASS` and all 5,760 cell maps matched the previous round byte for byte. [Witness](../../output/drr03/round2/witness-after.log) · [All-six maps](../../output/drr03/round2/body-fx.log)
- The direct DFX-02 run reached all three cold bindings and timed out during its final 7,200-tick sample. The DFX-03 witness uses the same readiness loop and completed. [Direct DFX-02 baseline](../../output/drr03/round2/dfx02-before.log) · [Direct DFX-02 after](../../output/drr03/round2/dfx02-after.log)
- The outline probe passed all six rest-alpha and live binding checks. Its seeded foreground pillar assertion failed, and the same assertion reproduced when run alone on the archived baseline. [Outline](../../output/drr03/round2/outline.log) · [Baseline pillar case](../../output/drr03/round2/pillar-before.log)
- The release-template teardown pack again completed the immediate pending free and all 20 randomized pending-bake frees. It reported `DRR03 pack frees=20 pending=20 max_free_us=99278 PASS`. [Pack teardown](../../output/drr03/round2/bake-teardown-retry.log)
- Strict Iskaldra reported `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)`. The round-zero and round-one strict tamper probes also still pass. [Strict](../../output/drr03/round2/art-strict.log) · [Prior tamper cases](../../output/drr03/round2/prior-art-tamper.log)
- The art identity suite reported `Ran 111 tests in 416.333s` and `OK` on the lower-thread retry. The first run was interrupted during committed-source recolouring. [Art identity suite](../../output/drr03/round2/art-gate-retry.log)
- UI identity lint reported `Ran 25 tests in 24.200s` and `OK`. [UI identity](../../output/drr03/round2/ui-identity.log)
- The Python default-group audit selected 23 of 59 modules. The run reported `Ran 196 tests in 190.234s` and `FAILED (failures=7, errors=2)`. The failures and errors were one approved-content pack timeout, two runner child-start failures, and six program-runner startup or timeout outcomes. Both child-start failures reproduced in a targeted run on the archived baseline. Two representative program-runner failures and the pack timeout also repeated in targeted runs on the updated tree. The optional Git timing-cache write was denied. [Default group](../../output/drr03/round2/python-default.log) · [Baseline child-start retry](../../output/drr03/round2/runner-baseline-retry.log) · [Program-runner retry](../../output/drr03/round2/program-runner-retry.log) · [Pack retry](../../output/drr03/round2/pins-retry.log)

### Proof for the design owner

The first command compares against the retained `86e792b5b` project snapshot at 1920×1080, 100% UI scale and `LABYRINTH_CEL_LOOK=all`. It writes the full-fight sheet, per-sample PNGs, and `look_differences.json` under `output/drr03/round2/native-look`. The other commands export the baseline and fixed mount probes through the `Steam Demo macOS` preset. The fixed probe checks the whole mount frame and the 4 ms bound.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-03
tools/drr03/native.sh "$PWD/output/drr03/round2/baseline-86e792b5b" "$PWD/output/drr03/round2/native-look"
DRR03_MOUNT_BASELINE="$PWD/output/drr03/round2/mount-before/project" \
  tools/drr03/mount.sh "$PWD/output/drr03/round2/native-mount-before" demo
tools/drr03/mount.sh "$PWD/output/drr03/round2/native-mount-after" demo --sliced
```

### Round 2 files and defaults

Changes are limited to `scripts/dragon_body_fx/{bake_inputs,display,layer,renderer}.gd`, derivative validation in `tools/art_identity_gate.py`, the readiness loop in `tools/dfx02/witness.gd` and the probes and report under `tools/drr03/`. The lifetime proof uses seed 42, 120 fixed 60 Hz ticks, a 10-second readiness deadline and the existing 2 ms estimator value to observe a one-read partial acquisition. There are no `TODO_DESIGN` placeholders.
