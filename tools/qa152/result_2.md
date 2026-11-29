# QA-152 feedback round 2

Implemented on `codex/qa-152` over `cc8ee08df`. Changes are uncommitted. Headless logs are in `.godot/qa152-feedback2/`.

## 1. Forecast warmup cancellation during a draw

[run_scene.gd:19591](../../scripts/run_scene.gd#L19591) wakes a suspended waiter even when Godot already detached its one-shot draw connection. The [draw request](../../scripts/run_scene.gd#L19614) uses one callable bound to the current generation and checks the connection before attaching it. The [resume callback](../../scripts/run_scene.gd#L19672) rejects callbacks from cancelled generations before checking the shared per-frame guard.

The [baseline probe](../../.godot/qa152-feedback2/warm-base.log) reproduced the stranded waiter and the connection error.

```text
QA152 WARM after_cancel_draws_stopped active=false waiters=1 callbacks=1 cursor_empty=true
ERROR: Signal 'frame_post_draw' is already connected to given callable 'Control(run_scene.gd)::_resume_pass_preview_cache_warm' in that object.
QA152 WARM cancel_replace waiters=2 callbacks=1 cursor_empty=true
QA152 WARM RESULT: FAIL (3 failures)
```

The [worktree probe](../../.godot/qa152-feedback2/warm.log) exited 0 with no connection errors. It counted connections on the wake signal while competing listeners cancelled or replaced the warmup in the same draw emission. It also cancelled a pending enemy turn after the final draw.

```text
QA152 WARM after_cancel_pulse active=false waiters=0 callbacks=0 cursor_empty=true
QA152 WARM after_cancel_draws_stopped active=false waiters=0 callbacks=0 cursor_empty=true
QA152 WARM cancel_replace waiters=1 callbacks=1 cursor_empty=true
QA152 WARM same_frame max_slices=1 duplicate_slices=0 pending=true published=true
QA152 WARM replacement_completed active=false waiters=0 callbacks=0 cursor_empty=true
QA152 WARM draws_stopped pending_before_cancel=true
QA152 WARM cancelled_without_draws active=false waiters=0 callbacks=0 cursor_empty=true
QA152 WARM RESULT: PASS (0 failures)
```

## 2. Encore Cancel refreshes Undo

[run_scene.gd:14645](../../scripts/run_scene.gd#L14645) routes Encore's discard-picker Cancel through the synchronous modal refresh, after the selection clears and the scrim hides. The probe samples immediately after delivering `ui_cancel`, before any queued layout work.

```text
QA152 ENCORE first_live_frame modal=false visible=true usable=true sync_refreshes=0
QA152 ENCORE RESULT: FAIL (1 failures)
QA152 ENCORE first_live_frame modal=false visible=true usable=true sync_refreshes=1
QA152 ENCORE RESULT: PASS (0 failures)
```

[Baseline probe](../../.godot/qa152-feedback2/encore-base.log) · [Worktree probe](../../.godot/qa152-feedback2/encore.log).

## 3. Require a live turn ID in the legacy control

[lifetime.gd:63](lifetime.gd#L63) requires a live turn ID from the current forecast generation at both legacy teardown boundaries. The [legacy witness patch](legacy_turn_witness.patch) instruments the archived patch 6 coroutine after its real resolver slice, storing only the generation and object ID. [leak.py:55](leak.py#L55) requires a nonzero signed ID in each ordered legacy record. The witness patch was applied only to the ignored historical project.

```text
QA152 LEAK legacy_cursor_local run=1 stage=before_resume turn_id=-9223371014249891776
QA152 LEAK legacy_cursor_local run=1 stage=after_resume turn_id=-9223370805390332367
QA152 LEAK markers=2
QA152 LEAK RESULT: PASS
```

The forced legacy miss still emitted both exit markers from the first teardown. It exited 1 and named the missing post-resume witness.

```text
QA152 LEAK pending_turn_missing run=1 stage=after_resume frames=120
QA152 LEAK markers=2
QA152 LEAK RESULT: FAIL
```

```text
QA152 LEAK pending_turn run=1 stage=before_resume turn_pending=true
QA152 LEAK pending_turn run=1 stage=after_resume turn_pending=true
QA152 LEAK pending_turn run=2 stage=before_resume turn_pending=true
QA152 LEAK pending_turn run=2 stage=after_resume turn_pending=true
QA152 LEAK pending_turn run=3 stage=before_resume turn_pending=true
QA152 LEAK pending_turn run=3 stage=after_resume turn_pending=true
QA152 LEAK_GROWTH runs=3 delta=0
QA152 LEAK markers=0
QA152 LEAK RESULT: PASS
```

Each worktree sample recorded `retired_objects_live=0`. Delta measures retired forecast objects. The process-wide count is also logged. [Legacy control](../../.godot/qa152-feedback2/legacy.log) · [Forced legacy miss](../../.godot/qa152-feedback2/legacy-miss.log) · [Three-run replay](../../.godot/qa152-feedback2/growth.log).

## Regression checks

| Check | Exact result |
| --- | --- |
| Undo | `QA152 UNDO RESULT: PASS (0 failures)`. [Log](../../.godot/qa152-feedback2/undo.log) |
| Pause and resize | `QA152 UNDO MODAL RESULT: PASS (0 failures)`. [Log](../../.godot/qa152-feedback2/undo-menu.log) |
| Committed forecast free | `QA152 FORECAST retired case=free scene=true engine=false turn=false rng=false` and `QA152 FORECAST RESULT: PASS case=free`. [Log](../../.godot/qa152-feedback2/committed-free.log) |
| Save and Quit | `QA152 FORECAST title_loaded=true saved=true` and `QA152 FORECAST RESULT: PASS case=save_quit`. [Log](../../.godot/qa152-feedback2/save-quit.log) |
| Window close | `QA152 FORECAST window_exit case=window_close saved=true`. Exit 0 with zero leak markers. [Log](../../.godot/qa152-feedback2/window-close.log) |
| Next-turn window close | `QA152 FORECAST window_exit case=turn_warm_window_close saved=true`. Exit 0 with zero leak markers. [Log](../../.godot/qa152-feedback2/turn-warm-window-close.log) |
| Movement Undo suite | `MOVEMENT UNDO RESULT: 0 failures`. The existing ObjectDB warning still appeared. [Log](../../.godot/qa152-feedback2/movement-test.log) |
| Combat HUD buttons | `COMBAT HUD BUTTONS TEST: PASS`. [Log](../../.godot/qa152-feedback2/dock-test.log) |
| Pre-battle semantics | `PRE-BATTLE SEMANTICS TEST: PASS` and `TEST RESULT: PASS`. [Log](../../.godot/qa152-feedback2/prebattle-test.log) |
| UI identity | `Ran 25 tests in 5.365s` and `OK`. [Log](../../.godot/qa152-feedback2/ui-identity.log) |
| Rules text | `PASS: Rules text lint (16 existing hits)`. [Log](../../.godot/qa152-feedback2/rules-text.log) |

## Reproduction commands

The baseline is an archive of `cc8ee08df` with the task import cache and copies of the two probes under `.godot/qa152-review2-base/`. The legacy control is a copy of the existing patch 6 archive under `.godot/qa152-review2-legacy/`. Apply the witness patch once to a fresh legacy copy. Use fresh wrapper output directories.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-152
cp tools/qa152/{warm_overlap,encore_cancel}.gd .godot/qa152-review2-base/tools/qa152/
python3 tools/godot_task_runner.py --project .godot/qa152-review2-base --task-id qa-152 --stream -- godot --headless --verbose --fixed-fps 120 --path . --script tools/qa152/warm_overlap.gd
python3 tools/godot_task_runner.py --project .godot/qa152-review2-base --task-id qa-152 --stream -- godot --headless --fixed-fps 120 --path . --script tools/qa152/encore_cancel.gd
python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --verbose --fixed-fps 120 --path . --script tools/qa152/warm_overlap.gd
python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --fixed-fps 120 --path . --script tools/qa152/encore_cancel.gd

patch -d .godot/qa152-review2-legacy -p1 < tools/qa152/legacy_turn_witness.patch
cp tools/qa152/{lifetime,forecast_witness}.gd .godot/qa152-review2-legacy/tools/qa152/
python3 tools/qa152/leak.py --project .godot/qa152-review2-legacy --output-dir .godot/qa152-feedback2/legacy --expect-markers 2
python3 tools/qa152/leak.py --project .godot/qa152-review2-legacy --output-dir .godot/qa152-feedback2/legacy-miss --expect-markers 2 --force-miss
python3 tools/qa152/leak.py --runs 3 --output-dir .godot/qa152-feedback2/growth

python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --fixed-fps 120 --path . --script tools/qa152/undo.gd
python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --fixed-fps 120 --path . --script tools/qa152/undo_menu_resize.gd
python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --verbose --fixed-fps 120 --path . --script tools/qa152/committed_lifetime.gd
QA152_DEPARTURE=save_quit python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --verbose --fixed-fps 120 --path . --script tools/qa152/committed_lifetime.gd
QA152_DEPARTURE=window_close python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --verbose --fixed-fps 120 --path . --script tools/qa152/committed_lifetime.gd
QA152_DEPARTURE=turn_warm_window_close python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --verbose --fixed-fps 120 --path . --script tools/qa152/committed_lifetime.gd
python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --path . --script tests/movement_undo_test.gd
python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --path . --script tests/combat_hud_buttons_test.gd
python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --path . --script tests/pre_battle_semantics_test.gd
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
```

## Chosen defaults

- The overlap probe waits four process frames with no draw pulses and allows at most 60 process frames for a warmup witness. It counts two draw pulses in each sampled process frame.
- The legacy control uses the existing 120-frame pending-turn budget and the same proof-only slice timing as the worktree control. Its witness metadata contains only the active query generation and turn instance ID.
- No `TODO_DESIGN` placeholders were needed.
