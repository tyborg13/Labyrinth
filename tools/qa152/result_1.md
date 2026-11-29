# QA-152 feedback round 1

Implemented in the `codex/qa-152` worktree based on `2af5973f9`. Changes are uncommitted. Headless logs are in `.godot/qa152-feedback1/`.

## 1. Cancel both forecast owners at teardown

[Committed-action forecast](../../scripts/stage_hover_refresh.gd#L184) stores the sliced cursor on `StageHoverRefresh`. [Committed-hand cancellation](../../scripts/run_scene.gd#L19284) invalidates the generation and clears both committed and opening cursors. [Scene exit](../../scripts/run_scene.gd#L4304) reaches that cancellation.

[Next-turn warmup](../../scripts/run_scene.gd#L19581) stores its cursor on the scene and drops it on replacement, invalidation, completion, and exit. The window-close probe also exposed a suspended draw await when no more draws arrived. The warmer now disconnects its one-shot draw callback and wakes the suspended job on cancellation. It uses the same per-frame gate as the shared handoff and path preparation.

| Probe | Exact result |
| --- | --- |
| Direct free on `2af5973f9` | `QA152 FORECAST retired case=free scene=true engine=true turn=true rng=true` and `QA152 FORECAST RESULT: FAIL case=free`. Exit 1. [Log](../../.godot/qa152-feedback1/committed-free-base.log) |
| Direct free on the worktree | `QA152 FORECAST retired case=free scene=true engine=false turn=false rng=false` and `QA152 FORECAST RESULT: PASS case=free`. Sampled 12 frames after free. [Log](../../.godot/qa152-feedback1/committed-free-final.log) |
| Save and Quit | `QA152 FORECAST retired case=save_quit scene=true engine=false turn=false rng=false`, `QA152 FORECAST title_loaded=true saved=true` and `QA152 FORECAST RESULT: PASS case=save_quit`. [Log](../../.godot/qa152-feedback1/committed-save-quit-final.log) |
| Window close during a walk forecast | `QA152 FORECAST pending case=window_close locked=true` and `QA152 FORECAST window_exit case=window_close saved=true`. Exit 0 with zero leak markers. [Log](../../.godot/qa152-feedback1/committed-window-close-final.log) |
| Window close during next-turn warmup | `QA152 FORECAST pending case=turn_warm_window_close locked=false` and `QA152 FORECAST window_exit case=turn_warm_window_close saved=true`. Exit 0 with zero leak markers after draw pulses stopped. [Log](../../.godot/qa152-feedback1/turn-warm-window-close-verified.log) |
| Next-turn warmup finishes normally | `QA152 TURN WARM completion pending=true published=true cursor_empty=true draw_disconnected=true`. [Log](../../.godot/qa152-feedback1/turn-warm-complete-verified.log) |

The direct-free comparison uses an archive of `2af5973f9` and an observation-only hook that records IDs from the old coroutine-local cursor. The original headless Crawler Pass fixture did not reach the next-turn warmer. The [adapted proof](committed_lifetime.gd#L80) builds the next player turn with the production combat resolver, installs that state, and schedules the production warmer with a cold cache. The window-close probe then dispatches the production window-close signal while the cursor holds an enemy turn.

## 2. Keep Undo stable under a modal

[Movement Undo](../../scripts/movement_undo_button.gd#L78) separates the offer from the modal input gate. During a modal, the visibility refresh leaves the last dock state in place. [Modal close](../../scripts/run_scene.gd#L3847) refreshes Undo synchronously after restoring interaction.

With undo history, the worktree matched each of the 12 Pause frames, all 12 resize frames, and the first live check after close. With empty history, Undo remained hidden. Check lines from the [worktree probe](../../.godot/qa152-feedback1/undo-menu.log) are below. The same probe exited 1 on [`2af5973f9`](../../.godot/qa152-feedback1/undo-menu-base.log) with `QA152 UNDO MODAL RESULT: FAIL (4 failures)` and `QA152 UNDO MODAL first_live_frame visible=false usable=true expected=true`.

```text
QA152 UNDO MODAL case=paused expected_visible=true matched=12/12
QA152 UNDO MODAL case=paused_after_resize expected_visible=true matched=12/12
QA152 UNDO MODAL first_live_frame visible=true usable=true expected=true
QA152 UNDO MODAL case=paused expected_visible=false matched=12/12
QA152 UNDO MODAL case=paused_after_resize expected_visible=false matched=12/12
QA152 UNDO MODAL first_live_frame visible=false usable=false expected=false
QA152 UNDO MODAL RESULT: PASS (0 failures)
QA152 UNDO RESULT: PASS (0 failures)
```

[Original Undo regression log](../../.godot/qa152-feedback1/undo-final.log).

## 3. Require a pending turn before every teardown

The [lifetime probe](lifetime.gd#L62) restarts the real dossier forecast and waits at most 120 frames for an enemy turn before each pre-resume and post-resume teardown. The [wrapper](leak.py#L53) requires the complete ordered set of witnesses. The explicit historical patch 6 control still checks for the two exit markers on the old implementation whose cursor has no observable owner field.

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

Each sample reported `retired_objects_live=0`. Delta measures retired forecast objects. The process-wide count also appears in the log. The forced miss deliberately withheld the post-resume forecast and exited 1.

```text
QA152 LEAK pending_turn_missing run=1 stage=after_resume frames=120
QA152 LEAK RESULT: FAIL
```

[Three runs](../../.godot/qa152-feedback1/growth-final.log) · [Forced miss](../../.godot/qa152-feedback1/forced-miss-final.log) · [Historical patch 6 control](../../.godot/qa152-feedback1/legacy-control.log).

## Focused checks

| Check | Result |
| --- | --- |
| Movement Undo | `MOVEMENT UNDO RESULT: 0 failures`. [Log](../../.godot/qa152-feedback1/movement-test-verified.log) |
| Combat HUD buttons | `COMBAT HUD BUTTONS TEST: PASS`. [Log](../../.godot/qa152-feedback1/dock-test-verified.log) |
| Pre-battle semantics | `PRE-BATTLE SEMANTICS TEST: PASS` and `TEST RESULT: PASS`. [Log](../../.godot/qa152-feedback1/pre-battle-test-final.log) |
| UI identity | `Ran 25 tests in 5.969s` and `OK`. [Log](../../.godot/qa152-feedback1/ui-identity.log) |
| Rules text | `PASS: Rules text lint (16 existing hits)`. [Log](../../.godot/qa152-feedback1/rules-text.log) |

The movement suite still logs its existing ObjectDB warning after the zero-failure result. The focused departure probes for this round had zero exit markers. [Movement comparison from round 0](../../.godot/qa152-proof/movement-undo-patch6.log).

## Reproduction commands

For the baseline commands, `.godot/qa152-review1-base` contains the archive, import cache, copied probes, and the [ID-only hook](../../.godot/qa152-review1-base/scripts/stage_hover_refresh.gd). Use fresh output directories for the leak wrapper.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-152
python3 tools/godot_task_runner.py --project .godot/qa152-review1-base --task-id qa-152 --stream -- godot --headless --verbose --fixed-fps 120 --path . --script tools/qa152/committed_lifetime.gd
python3 tools/godot_task_runner.py --project .godot/qa152-review1-base --task-id qa-152 --stream -- godot --headless --fixed-fps 120 --path . --script tools/qa152/undo_menu_resize.gd
python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --verbose --fixed-fps 120 --path . --script tools/qa152/committed_lifetime.gd
QA152_DEPARTURE=save_quit python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --verbose --fixed-fps 120 --path . --script tools/qa152/committed_lifetime.gd
QA152_DEPARTURE=window_close python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --verbose --fixed-fps 120 --path . --script tools/qa152/committed_lifetime.gd
QA152_DEPARTURE=turn_warm_window_close python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --verbose --fixed-fps 120 --path . --script tools/qa152/committed_lifetime.gd
python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --fixed-fps 120 --path . --script .godot/qa152-feedback1/turn_warm_complete.gd
python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --fixed-fps 120 --path . --script tools/qa152/undo_menu_resize.gd
python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --fixed-fps 120 --path . --script tools/qa152/undo.gd
python3 tools/qa152/leak.py --runs 3 --output-dir .godot/qa152-feedback1/growth-final
python3 tools/qa152/leak.py --runs 3 --force-miss --output-dir .godot/qa152-feedback1/forced-miss-final
python3 tools/qa152/leak.py --project .godot/qa152-patch6 --output-dir .godot/qa152-feedback1/legacy-control --expect-markers 2
python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --path . --script tests/movement_undo_test.gd
python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --path . --script tests/combat_hud_buttons_test.gd
python3 tools/godot_task_runner.py --task-id qa-152 --stream -- godot --headless --path . --script tests/pre_battle_semantics_test.gd
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
```

## Chosen defaults

- The [proof-only timing sink](forecast_witness.gd) spends one existing engine slice budget at enemy-turn setup. This leaves a real turn pending for the next sample without changing gameplay rules.
- The lifecycle probe uses 120 frames to find a turn, 12 frames to inspect direct retirement, and a 600-frame managed departure watchdog. Its next-turn case disables simulated draw pulses on close.
- The Pause probe uses 12 samples per state and a one-pixel horizontal fixture resize. The consecutive-run wrapper uses the original seed and 120 FPS clock.
- No `TODO_DESIGN` placeholders were needed.
