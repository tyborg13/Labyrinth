# QA-150 release regression proof

The hand accepts its first routed pointer motion normally when setup starts without a parked pointer. A pending replacement-hand check survives the input lock, deferred fit, and final fan motion, then samples the last routed point against the resting card faces. The ready wave can keep playing during this check. A GUI hover refresh also requires the viewport's cached point to match that routed point. A native window exit clears only window-owned pointer state.

The existing keyboard and controller routes still toggle their card and play the cue synchronously. The mouse cue assertion labels the release frame that its helper already sampled. SPX07 drops the two hand UID fields from its frozen fixture and retains hash `2902166017`.

## Root causes

The instrumented release run logs routed points, logical hover, readiness and toggle callbacks. The release gate and owner reruns give the original assertion text. [Empower trace](captures/baseline-empower.log) · [Hand trace](captures/baseline-hand.log) · [Release gate](/private/tmp/labyrinth_codex/qa146-regression/gate_0f0f74df9_godot.log) · [Owner Empower rerun](/private/tmp/labyrinth_codex/qa146-regression/p5re2_full_scene_empower_feedback_program.log)

```text
QA150 CAUSE mouse / reduced=false: routed input changes the charge Initial hover resolved at f17. The f19 seal sample was still in motion and the f24 down hit the body. The only seal release callback was f37, charging on the second attempt.
QA150 CAUSE mouse / reduced=false: exactly charge then uncharge, with no extra cues The skipped first seal toggle left the observed sequence [card.select, empower.charge, card.select].
QA150 CAUSE mouse / reduced=true: routed input changes the charge Initial hover resolved at f131. The f133 seal sample preceded the rest of the hand layout motion. The f138 down hit the body. The only seal release callback was f151, charging on the second attempt.
QA150 CAUSE mouse / reduced=true: exactly charge then uncharge, with no extra cues The skipped first seal toggle left the observed sequence [card.select, empower.charge, card.select].
QA150 CAUSE keyboard: toggle sound starts on the input frame The initial replacement recheck suppressed routed motion before the first E press. The toggle route had no hovered card and never requested its cue for that press.
QA150 CAUSE keyboard / reduced=false: routed input changes the charge The f52 motion arrived with the recheck queued. Hover was acquired at f64, after the first press. The second press at f69 charged slot 0.
QA150 CAUSE keyboard / reduced=false: exactly charge then uncharge, with no extra cues The only keyboard cue was empower.charge after the second press at f69.
QA150 CAUSE keyboard / reduced=true: routed input changes the charge The f166 motion arrived with the recheck queued. Hover was acquired at f179, after the first press. The second press at f183 charged slot 0.
QA150 CAUSE keyboard / reduced=true: exactly charge then uncharge, with no extra cues The only keyboard cue was empower.charge after the second press at f183.
QA150 CAUSE The isolated SubViewport displays the same real offered tooltip Initial motion at f1146 was held by the replacement recheck. The seal sample at f1149 was made before hover first resolved at f1150, and the seal moved away as the card rose.
QA150 CAUSE Desktop mouse motion cannot change the captured hover or drawn cursor The same early sample never acquired the seal as recorded_hover, a required part of the assertion. The baseline trace still logged desktop_input_isolated=true.
QA150 CAUSE turn_start should resolve hover to the rested layout (expected 2, got -1) At f780 the resolver had the routed point (959.4, 901.432) and a hit on the outgoing geometry. It cleared the wait while lock=true. The rested layout then had no recheck. A separate 240 Hz diagnostic also showed the ready wave holding a settled, unlocked check for 96 frames.
QA150 CAUSE mid_turn_draw should resolve hover to the rested layout (expected 2, got -1) The f1332 glide had hover 1. Replacement retired it and the one-shot recheck could strand itself on a fit or slide. The ready-wave gate could also outlast the rest observation. Skipping that gate while sampling the wave raised slot 1 instead of the rested slot 2, so the replacement now samples the face before its ready-wave offset and z bonus.
QA150 CAUSE Late objective-content arrival should still precede opening-card motion The objective tween finishes and launches the deal in the same frame when a frame step crosses the remaining content interval. At f85 a 0.40 s travel step advanced content 0.000 to 1.000 and proxies 0 to 5.
QA150 CAUSE Reviewer's unequal locked-wind states retain hash 2902166017 The frozen state hash includes the deck. qa-146 added hand_uids and next_hand_uid, so both snapshots gained fields absent from the collision.
```

The intermediate load runs and readiness trace captured both the skipped recheck and the transient ready-wave owner. [First load run](captures/loaded.log) · [Readiness trace](captures/readiness.log) · [Transient slot 1](captures/loaded-final/hand_flow-1.log)

The opening-entry coroutine and objective tween are identical at `1e56b4fbf` and the release base. Local `master` also awaits the intro and immediately starts the deal. The injected-step repro exercises this independent timing issue without changing the hand-flow assertions or opening presentation. [Timing repro](captures/objective_timing.gd) · [Timing log](captures/objective-timing.log) · [Original intermittent failure](/private/tmp/labyrinth_codex/qa146-regression/p5re_card_draw_hand_flow_test.log)

## Headless proof

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-150
python3 -B -u tools/qa150/suites.py tools/qa150/captures/verified-suites
QA146_TASK_ID=qa-150 python3 -B -u tools/qa146/prove.py round4
QA146_TASK_ID=qa-150 python3 -B -u tools/qa146/prove.py current-controls
python3 -B tests/test_ui_identity_lint.py
python3 -B tests/test_rules_text_lint.py
python3 -B tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir tools/qa150/captures/python-default
```

The suites driver uses two workers and runs each suite five times through the Godot task runner, with the normal release test clock. The full Godot and Python suites are reserved for merge.

### Concurrent release suites

```text
QA150 SUITES empower=5/5 hand_flow=5/5 warband=5/5 PASS
MAIN DOMAIN ASSERTIONS full_scene_empower_feedback_program: 173
EMPOWER TOOLTIP ISOLATED offered=true charged=true desktop_input_isolated=true
TEST RESULT: PASS
CARD DRAW HAND FLOW TEST RESULT: PASS
SPX07 WIND COLLISION RESULT: hash=2902166017; hero (2,3) -> (8,8) -> (2,3); locked direction invalidates
Warband UI semantics: 0 failures
```

All five hand traces ended with slot 2 hovered for both turn start and mid-turn draw. [Repeat driver log](captures/verified-suites.log) · [Release suite logs and hover traces](captures/verified-suites/)

`QA150 PASS` covers the three release suites, qa-146 preservation, the qa-144 observer, and UI identity. The Python default group's separate result is below. [Headless proof lines](captures/proof.log)

### Preservation and identity

```text
QA146R4 STUCK_PRESS captured=true released_during_play=true released=true number_played=true next_press_ok=true drag_without_button=false PASS
QA146R4 SETTLE_RECHECK moving_owner=1 rested_owner=-1 PASS
QA146R4 BADGE_PRESS target=EmpowerSeal armed=true charged_on_press=false charged_on_release=true played=false PASS
QA146R4 DUPLICATE_COPY left_captured=true left_dropped=true right_captured=true right_retained=true right_toggled=true PASS
QA146R4 PASS findings=4
QA150 QA146 findings=4 PASS
QA146 REPRO activated=pale_spark drawn=pale_spark
QA150 QA144 hit_eq_drawn=28/28 PASS
QA150 UI IDENTITY scripts/card_widget.gd R1=2->2 R2=39->39 R3=0->0 R4=0->0 R5=0->0 R6=0->0
QA150 UI IDENTITY scripts/hand_fan_container.gd R1=0->0 R2=0->0 R3=0->0 R4=0->0 R5=0->0 R6=0->0
QA150 UI IDENTITY scripts/run_scene.gd R1=32->32 R2=397->397 R3=1->1 R4=0->0 R5=0->0 R6=0->0
```

[QA-146 driver log](captures/release-round4.log) · [QA-144 driver log](captures/release-controls.log) · [UI count comparison](captures/ui-counts-final.log)

### Affected focused checks

| Program | Observed result |
| --- | --- |
| Card drag | `MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253`, `TEST RESULT: PASS`. [Log](captures/full_scene_card_drag_program-final.log) |
| Board navigation | `COMBAT BOARD NAVIGATION TEST: PASS`. [Log](captures/combat_board_navigation_test-final.log) |
| Combat motion timing | `COMBAT MOTION TIMING TEST RESULT: PASS`. [Log](captures/combat_motion_timing_test-final.log) |
| Choices and hand layout | `MAIN DOMAIN ASSERTIONS full_scene_choices_program: 774`, `TEST RESULT: PASS`. [Log](captures/full_scene_choices_program-final.log) |
| Controls core and Empower mechanics | `MAIN DOMAIN ASSERTIONS full_scene_controls_program: 216`, `TEST RESULT: PASS`. [Log](captures/full_scene_controls_program-final.log) |

The focused programs ran through `python3 tools/godot_task_runner.py --task-id qa-150 --stream -- godot --headless --fixed-fps 60 --path . --script ...`. The controls program used `-- --controls-core-only` because the release suites driver runs its Empower feedback partition separately.

### Lints and Python group

| Check | Observed result |
| --- | --- |
| UI identity | `Ran 25 tests in 5.858s`, `OK`. [Log](captures/release-ui-identity.log) |
| Rules text | `Ran 3 tests in 1.878s`, `OK`, `PASS: Rules text lint (16 existing hits)`. [Log](captures/rules-text.log) |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 70.935s`, `FAILED (failures=1)`. The release base tracks two QA-149 scripts without their UID sidecars. Both sidecars were already untracked at intake. [Log](captures/python-default.log) |

No typed-array assignment was changed in production. The new fixture arrays use typed declarations and `assign()`. This was checked by source inspection.

## Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-150 && QA146_TASK_ID=qa-150 bash tools/qa146/movie.sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-150 && bash tools/qa150/native.sh "$PWD" "$PWD/tools/qa150/captures/native"
```

The first command records the Patch Up click comparison in `tools/qa146/captures/movie.*/`. The second stages fight 05 and parks the viewport pointer over Overclock as its lift starts. It records three same-frame keyboard toggles with audio in `empower.mp4`, four full-resolution samples, a 10 fps sampling strip `empower-strip.png` and an `empower.json` frame trace. Both take commands use the native visual runner at 1920×1080 and 100% UI scale. Native capture is pending access to the macOS window server.

The headless rehearsals recorded the same Patch Up click and all three keyboard presses. [Pinned release replay](captures/movie-smoke/release/movie.json) · [Current Patch Up replay](captures/movie-smoke/branch-final/movie.json) · [Keyboard replay](captures/release-native-smoke/empower.json)

```text
QA146 MOVIE SMOKE release clicked_drawn=patch_up played=dull_bolt
QA146 MOVIE SMOKE branch clicked_drawn=patch_up played=patch_up
QA150 KEYBOARD press=1 frame=107 charged=true cue=empower.charge
QA150 KEYBOARD press=2 frame=113 charged=false cue=empower.uncharge
QA150 KEYBOARD press=3 frame=119 charged=true cue=empower.charge
QA150 NATIVE SMOKE keyboard=3/3 same_frame_sound=3/3 strip_fps=10 PASS
```

## Files changed

- Runtime hover readiness, viewport-local GUI refresh, and resting face inputs for replacement-hand picks. [Run scene](../../scripts/run_scene.gd) · [Hand fan](../../scripts/hand_fan_container.gd) · [Card widget](../../scripts/card_widget.gd)
- Release-frame mouse cue label and the frozen SPX07 fixture. [Empower SFX suite](../../tests/suites/empower_sfx_suite.gd) · [SPX07 fixture](../../tests/helpers/spx07_cache_ownership_cases.gd)
- Current-checkout preservation and transfer proof, and task-local native movie routing. [QA-146 driver](../qa146/prove.py) · [Round 4 probe](../qa146/round4.gd) · [UID](../qa146/round4.gd.uid) · [Movie command](../qa146/movie.sh)
- Concurrent repeat driver, native keyboard probe and proof contract. [Suites](suites.py) · [Probe](native.gd) · [UID](native.gd.uid) · [Command](native.sh) · [Contract](native_contract.json)

## Chosen defaults

The preservation probe reuses fight 05 and its five-card hand, a 48-frame settle, the 4 px edge inset, Overclock, and F12 for the badge sample. Proof-only geometry uses a 180 px offset and an unheld 14 px motion. The badge sample is at 33% width and 85% height. The number-key case holds slot 0, plays Patch Up, and allows 5 seconds for the play and unlock.

The native keyboard take uses Overclock in the middle slot of the same fight. The audio take runs at the existing 60 fps movie clock and the strip samples every sixth frame. The native runner allows 240 seconds for MovieWriter capture. The separate opening timing repro uses an injected 0.40 s tween step.

## TODO_DESIGN placeholders

None added.

## Open issues

- Native captures and inspection are pending the design owner's run.
- The Python default group is blocked by the release base's untracked `tools/qa149/fixtures.gd.uid` and `tools/qa149/growth_probe.gd.uid`.
- A sufficiently long objective-travel frame can still make content arrival and card launch observable together. The existing opening sequence owns that timing.
