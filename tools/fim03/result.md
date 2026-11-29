# FIM-03 feedback round 3

The reward or treasure screen keeps its scrim while the equip comparison is eligible to follow. The equip prompt takes over on the same rendered frame at the source's full color and alpha, then eases to its own over 0.25 s with sine ease-out. The current selection scrim starts at 0.62 and the prompt settles at 0.64. Matching colors hold steady. Reduced motion carries the same dim into the 0.15 s panel fade.

The existing card flight and relic delivery run to completion. Reward content that previously disappeared fades over 0.15 s on the handoff path. Treasure offers keep their immediate close, and the legacy dragon reward keeps its existing content fade. A close without queued gear follows its existing path. If another overlay intervenes or the gate lasts 1.0 s, the held dim is released and the prompt uses its normal reveal from zero. The handoff and the panel both use the unscaled `PresentationClock`.

The live post-combat VICTORY overlay contains only a label. The headless victory case supplies a dim to that overlay and exercises its actual close hook and transfer. In the generated run, the reward screen supplies the dim.

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fim-03
tools/fim03/native.sh "$PWD" /private/tmp/labyrinth_codex/fim-03/native-r3
```

The 1920×1080, 100% UI-scale command retains the earlier stills, motion strips and audio recordings. It also writes these under `native-r3/`.

| Output | Contents |
| --- | --- |
| `a/handoff_reward.json` | Frame indices for the last reward frame, the first prompt frame, and input-live. Includes the panel rectangle in recording coordinates. |
| `a/handoff_reward_strip.png` | The handoff in reading order at 8 fps, starting at the last reward frame. |
| `a/run.log` | `FIM03 HANDOFF LUMA max_rise=<n> PASS` if the maximum rise from any earlier frame through input-live, measured outside the panel, is at most 1.0. Every recorded frame in that range is measured. |
| `a/open_strip.png`, `a-reduced/open_strip.png`, `e/handoff_strip.png` | Normal and reduced open samples, and the two-piece handoff. |
| `a/recording.avi`, `c/recording.avi` | Real-fight and Scavenger recordings with pointer travel, reading holds, tooltips and mixed audio. |

The sandbox ran the headless proof and native dry-runs. Fresh render, mixed audio and the r3 luma verdict require the director's windowed capture. On the r2 AVI the luma checker rejected the known flash and accepted a separate steady interval.

```text
FIM03 HANDOFF LUMA max_rise=3.930 FAIL
FIM03 HANDOFF LUMA max_rise=0.000 PASS
```

The r2 regression strip is at `/private/tmp/labyrinth_codex/fim-03/r3-baseline/handoff_reward_strip.png`.

## Test commands

```sh
python3 tools/godot_task_runner.py --task-id fim-03 --stream -- godot --headless --fixed-fps 60 --path . --script tools/fim03/headless.gd
python3 tools/godot_task_runner.py --task-id fim-03 --stream -- godot --headless --path . --script tests/gear_02_rules_test.gd
tools/fim03/native.sh --dry-run "$PWD" /private/tmp/labyrinth_codex/fim-03/native-r3-dry
python3 tests/test_ui_identity_lint.py
python3 tools/ui_identity_lint.py check
LABYRINTH_TASK_ID=fim-03 python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir /private/tmp/labyrinth_codex/fim-03/python-r3-default
```

The native dry-run logs are under `/private/tmp/labyrinth_codex/fim-03/native-r3-dry/`.

```text
FIM03 REAL_RUN seed=2 room=(1, 1) gear=gale_cloak slot=armor
FIM03 HANDOFF FRAMES reward=7291 prompt=7292 input_live=7678
FIM03 NATIVE a dry-run PASS
FIM03 NATIVE b dry-run PASS
FIM03 NATIVE c dry-run PASS
FIM03 NATIVE d dry-run PASS
FIM03 NATIVE e dry-run PASS
FIM03 NATIVE a-reduced dry-run PASS
GEAR-02 RULES: PASS (570 checks, 0 failures)
PASS: UI identity lint (1386 sites within baseline + exceptions)
Ran 25 tests in 4.412s
OK
```

The first Python default run reported `FAILED (failures=2)`. The approved-content runtime reached its 30 s limit and the Godot runner child missed its startup deadline. The same default-group command run alone, with output at `/private/tmp/labyrinth_codex/fim-03/python-r3-default-retry`, reported:

```text
SELECTED MODULES: 23 of 59
Ran 196 tests in 27.588s
OK
```

The sandbox denied the Python timing-cache write to Git metadata. No full suite ran.

## Headless results

```text
FIM03 EMPTY_SLOT auto_equipped=true panel=false PASS
FIM03 ORDER pieces=2 second_compares_to_first=true PASS
FIM03 INPUT focus=equip escape=keep tab=moves PASS
FIM03 KEEP pack_new=true PASS
FIM03 OPEN fight=after_rewards scavenger=after_effect event=after_outcome PASS
FIM03 LAYOUT two_card w=1160 h=716 weapon w=1380 h=646 trinket_1v2 PASS
FIM03 CONTINUE pending_prompt=false pack_new=true PASS
FIM03 ANALYTICS equip_prompt=4 equipment_equipped=3 PASS
FIM03 EQUIP state_equal_to_drag=true PASS
FIM03 SHOP_LEAVE prompt_after_leave=true PASS
FIM03 OPEN backdrop_a@0.00/0.25 panel_a@0.08/0.38 scale@0.08/0.38 rise@0.16/0.46 input_live@0.46 PASS
FIM03 CLOSE panel_a@0.00/0.18 scale@0.00/0.18 backdrop_a@0.00/0.20 commit@0.00 PASS
FIM03 CHAIN backdrop_min=0.64 PASS
FIM03 SHOP_CHAIN backdrop_min=0.64 after_purchase_effect=true PASS
FIM03 REDUCED open=0.15 close=0.12 scale=none rise=none input_live@0.15 PASS
FIM03 TIMESCALE factors=0.25,4.0 open_seconds=0.460,0.460 close_seconds=0.201,0.202 PASS
FIM03 MOTION_DEPARTURE opening_save_quit=clear closing_reload=clear PASS
FIM03 HANDOFF source=reward backdrop_start=0.62 backdrop_end=0.64 PASS
FIM03 HANDOFF REWARD_CARD backdrop_start=0.62 backdrop_end=0.64 PASS
FIM03 HANDOFF source=treasure backdrop_start=0.62 backdrop_end=0.64 PASS
FIM03 HANDOFF source=victory backdrop_start=0.62 backdrop_end=0.64 PASS
FIM03 HANDOFF REDUCED source=reward backdrop_start=0.62 backdrop_end=0.64 input_live@0.15 PASS
FIM03 HANDOFF EXPIRED backdrop_start=0.00 PASS
FIM03 HANDOFF INTERRUPTED backdrop_start=0.00 PASS
FIM03 HANDOFF NO_PROMPT reward_close=unchanged PASS
FIM03 PASS
```

The engine emitted a macOS certificate lookup diagnostic and the native dry-runs included dummy-renderer diagnostics at exit. The proof commands exited successfully.

## Files changed in round 3

- `scripts/equip_prompt_dim_handoff.gd` and UID retain, release and transfer the closing scrim.
- `scripts/run_scene.gd`, `scripts/choice_refresh.gd` and `scripts/post_combat_reward_sequence.gd` connect reward, treasure and victory lifecycles to the handoff.
- `scripts/equip_prompt_queue.gd` and `scripts/equip_prompt_panel.gd` carry the source color into the reveal.
- `tools/fim03/handoff_checks.gd` and UID, `headless.gd`, `native.gd`, `motion_strip.gd`, `native.sh` and `verify_handoff.py` exercise the handoff and validate the recording.
- `tools/fim03/result.md` records proof and commands.

## Chosen defaults and open issues

The frame strip uses 480×270 thumbnails, in line with the earlier motion strips. The proof fixture uses Ward-Kite, Iron Lung and Quick Stab. No `TODO_DESIGN_*` placeholders were added. All changes are uncommitted.

# fim-04

1. The prompt carries the original dim rectangle at its existing draw position. It brings the rest of the viewport from zero to 0.64 over 0.25 s with sine ease-out, or over 0.15 s linearly with Reduced Motion. The inherited region keeps its draw position through chained comparisons.
2. A mouse choice needs a live press and release in the same comparison. A double-click flag on either event invalidates the choice. Key and controller presses must be new after input goes live. Held inputs carry over until release, and keyboard echoes cannot choose.
3. The prompt frame enables mouse interaction when input goes live, including incoming card hover and keyword tooltips.
4. The order check and native two-piece capture store the first prompt's instance ID before the choice and wait using that ID.
5. The isolated normal-heal fixture called Heal while the startup dialogue was logically closed but still in its visual fade. The hand-over correctly cancelled for a visible dialogue, so the fixture now waits for the dialogue to hide before it claims the reward.

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fim-04 && tools/fim03/native.sh "$PWD" /private/tmp/labyrinth_codex/fim-04/native
```

The command uses `tools/visual_probe_runner.py` for the 1920×1080, 100% UI-scale capture. Recording (a) writes `a/recording.avi`, `a/handoff_reward.json`, `a/handoff_reward_strip.png` and `a/run.log` below the destination. The JSON records the HUD rectangle from the last reward frame. The log reports `FIM04 HUD_LUMA max_step_share=<n> PASS` if the steepest consecutive-frame drop is at most 30% of the total HUD drop. The existing `FIM03 HANDOFF LUMA` check runs on the same recording.

The renderer capture and its luma verdict are pending the design owner's windowed run.

## Headless proof

```sh
python3 tools/godot_task_runner.py --task-id fim-04 --stream -- godot --headless --fixed-fps 60 --path . --script tools/fim03/headless.gd
```

The runner exited 0. Log at `/private/tmp/labyrinth-godot-home/fim-04-1795911869406126000-53189/godot.log`.

```text
FIM03 EMPTY_SLOT auto_equipped=true panel=false PASS
FIM03 ORDER pieces=2 second_compares_to_first=true PASS
FIM03 INPUT focus=equip escape=keep tab=moves PASS
FIM03 KEEP pack_new=true PASS
FIM03 OPEN fight=after_rewards scavenger=after_effect event=after_outcome PASS
FIM03 LAYOUT two_card w=1160 h=716 weapon w=1380 h=646 trinket_1v2 PASS
FIM03 CONTINUE pending_prompt=false pack_new=true PASS
FIM03 ANALYTICS equip_prompt=4 equipment_equipped=3 PASS
FIM03 EQUIP state_equal_to_drag=true PASS
FIM03 SHOP_LEAVE prompt_after_leave=true PASS
FIM03 OPEN backdrop_a@0.00/0.25 panel_a@0.08/0.38 scale@0.08/0.38 rise@0.16/0.46 input_live@0.46 PASS
FIM03 CLOSE panel_a@0.00/0.18 scale@0.00/0.18 backdrop_a@0.00/0.20 commit@0.00 PASS
FIM03 CHAIN backdrop_min=0.64 PASS
FIM03 SHOP_CHAIN backdrop_min=0.64 after_purchase_effect=true PASS
FIM03 REDUCED open=0.15 close=0.12 scale=none rise=none input_live@0.15 PASS
FIM03 TIMESCALE factors=0.25,4.0 open_seconds=0.465,0.461 close_seconds=0.206,0.204 PASS
FIM03 MOTION_DEPARTURE opening_save_quit=clear closing_reload=clear PASS
FIM04 DOUBLE_CLICK reduced=false equipped=1 PASS
FIM04 DOUBLE_CLICK reduced=true equipped=1 PASS
FIM04 HELD_KEY equipped=1 PASS
FIM04 HELD_CONTROLLER equipped=1 PASS
FIM04 HOVER_BEFORE_LIVE tooltips=0 PASS
FIM04 HUD_BAND source=reward start_alpha=0 end_alpha=0.64 duration=0.25 PASS
FIM03 HANDOFF source=reward backdrop_start=0.62 backdrop_end=0.64 PASS
FIM04 NORMAL_HEAL PASS
FIM04 HUD_BAND source=reward start_alpha=0 end_alpha=0.64 duration=0.25 PASS
FIM03 HANDOFF REWARD_CARD backdrop_start=0.62 backdrop_end=0.64 PASS
FIM04 HUD_BAND source=treasure start_alpha=0 end_alpha=0.64 duration=0.25 PASS
FIM03 HANDOFF source=treasure backdrop_start=0.62 backdrop_end=0.64 PASS
FIM04 HUD_BAND source=victory start_alpha=0 end_alpha=0.64 duration=0.25 PASS
FIM03 HANDOFF source=victory backdrop_start=0.62 backdrop_end=0.64 PASS
FIM04 HUD_BAND source=reward start_alpha=0 end_alpha=0.64 reduced=true duration=0.15 PASS
FIM03 HANDOFF REDUCED source=reward backdrop_start=0.62 backdrop_end=0.64 input_live@0.15 PASS
FIM04 HUD_BAND source=treasure start_alpha=0 end_alpha=0.64 reduced=true duration=0.15 PASS
FIM04 HUD_BAND source=victory start_alpha=0 end_alpha=0.64 reduced=true duration=0.15 PASS
FIM03 HANDOFF EXPIRED backdrop_start=0.00 PASS
FIM03 HANDOFF INTERRUPTED backdrop_start=0.00 PASS
FIM03 HANDOFF NO_PROMPT reward_close=unchanged PASS
FIM03 PASS
```

## Additional verification

```sh
python3 tools/godot_task_runner.py --task-id fim-04 --stream -- godot --headless --fixed-fps 60 --path . --script tools/fim03/headless.gd -- --handoff-only
tools/fim03/native.sh --dry-run "$PWD" /private/tmp/labyrinth_codex/fim-04/native-dry
python3 tests/test_ui_identity_lint.py
python3 tools/ui_identity_lint.py check
python3 tests/test_rules_text_lint.py
```

The isolated replay reproduced both baseline hand-over assertions with the dialogue still visible. With the fixture wait in place it exited 0 and printed `FIM04 NORMAL_HEAL PASS`. The isolated log is at `/private/tmp/labyrinth-godot-home/fim-04-1795912236442829000-55577/godot.log`. The native dry-run logs are below `/private/tmp/labyrinth_codex/fim-04/native-dry/`. The engine emitted a macOS certificate lookup diagnostic and dummy-renderer shutdown diagnostics during dry-runs.

```text
FIM03 REAL_RUN seed=2 room=(1, 1) gear=gale_cloak slot=armor
FIM03 HANDOFF FRAMES reward=2794 prompt=2795 input_live=2849
FIM03 NATIVE a dry-run PASS
FIM03 NATIVE b dry-run PASS
FIM03 NATIVE c dry-run PASS
FIM03 NATIVE d dry-run PASS
FIM03 NATIVE e dry-run PASS
FIM03 NATIVE a-reduced dry-run PASS
Ran 25 tests in 13.093s
OK
PASS: UI identity lint (1386 sites within baseline + exceptions)
PASS: Rules text lint (16 existing hits)
Ran 3 tests in 0.223s
OK
```

The luma checker accepted the gradual synthetic AVI and rejected the abrupt synthetic AVI as expected. Both clips, their annotations and their strips are below `/private/tmp/labyrinth_codex/fim-04/hud-checker/`.

```text
FIM03 HANDOFF LUMA max_rise=0.000 PASS
FIM04 HUD_LUMA max_step_share=0.250 PASS
FIM03 HANDOFF LUMA max_rise=0.000 PASS
FIM04 HUD_LUMA max_step_share=1.000 FAIL
```

```sh
python3 tools/godot_task_runner.py --task-id fim-04 --stream -- godot --headless --path . --script tests/gear_02_rules_test.gd
python3 tools/godot_task_runner.py --task-id fim-04 --timeout 600 --stream -- godot --headless --path . --script tests/gear_02_rules_test.gd
LABYRINTH_TASK_ID=fim-04 python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir /private/tmp/labyrinth_codex/fim-04/python-default
LABYRINTH_TASK_ID=fim-04 python3 tools/run_python_suite.py --shards 1 --changed-since HEAD --output-dir /private/tmp/labyrinth_codex/fim-04/python-default-retry
LABYRINTH_TASK_ID=fim-04 python3 tools/run_python_suite.py --shards 1 --pattern test_godot_task_runner.py --output-dir /private/tmp/labyrinth_codex/fim-04/python-runner-isolated
```

The first gear-rules command printed `error: command timed out after 300 seconds.` before reaching its assertion summary. The fim-03 review recorded the same timeout on the base revision. The first Python default-group pass selected 23 of 59 modules and reported the same two timing failures recorded by fim-03. The approved-content smoke run reached its 30-second limit and the Godot runner's synthetic child missed its startup deadline.

```text
Ran 196 tests in 107.177s
FAILED (failures=2)
```

The initial Python results are below `/private/tmp/labyrinth_codex/fim-04/python-default/`.

The gear-rules retry exited 0. The single-shard Python retry passed approved content and again hit the runner test's five-second startup deadline (`AssertionError: False is not true : Child did not start`). The gear log is at `/private/tmp/labyrinth-godot-home/fim-04-1795912326507286000-56897/godot.log` and the Python retry results are below `/private/tmp/labyrinth_codex/fim-04/python-default-retry/`. The sandbox denied both Python timing-cache writes to Git metadata.

```text
GEAR-02 RULES: PASS (570 checks, 0 failures)
Ran 196 tests in 230.102s
FAILED (failures=1)
```

The runner module reproduced the same five-second startup failure in isolation. Results are below `/private/tmp/labyrinth_codex/fim-04/python-runner-isolated/`.

```text
Ran 15 tests in 17.184s
FAILED (failures=1)
```

## Files changed

- `scripts/equip_prompt_dim_handoff.gd`, `scripts/equip_prompt_queue.gd` and `scripts/equip_prompt_panel.gd` transfer the source dim, fade the uncovered region and gate input and hover.
- `tools/fim03/headless.gd`, `tools/fim03/session.gd`, `tools/fim03/handoff_checks.gd` and `tools/fim03/motion_checks.gd` exercise the hand-over and input regressions.
- `tools/fim03/native.gd`, `tools/fim03/native.sh`, `tools/fim03/motion_strip.gd` and `tools/fim03/verify_handoff.py` annotate and measure the native recording.
- `tools/fim03/result.md` records the results and capture command.

## Chosen defaults and open issues

The checks use the existing Ward-Kite and Chain Guard fixtures and inject the OS double-click flag after the second comparison goes live, independent of the host's double-click interval. The victory check supplies a scrim to the existing label-only victory overlay. The inherited-alpha proof uses ten evenly spaced checkpoints. The synthetic luma check uses 64×48 clips with five frames each. The gear-rules retry uses a 600-second timeout for its 200 seeded runs. The Python retry uses one shard to reduce contention. The brief's separate round-three feedback file was absent from this worktree. The existing fim-03 result and the review supplied the baseline.

No `TODO_DESIGN_*` placeholders were needed. Changes are uncommitted.
