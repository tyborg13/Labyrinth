# QA-146 hand pointer ownership

## Round 4

Baseline `0dcb2f60b` and the working tree ran the same headless viewport repro.

1. **Release during animation.** RunScene observes button-up before GUI dispatch so the press ends even when the original widget can no longer receive input. Disabling or hiding the pressed widget cancels it. An unheld mouse move cannot start its drag. In the baseline, a press survived Patch Up’s number-key play and triggered a drag with the button up. In the working tree the release cleared it and the next click reached its own card.
2. **Rested recheck.** A moving pointer arms one hover recheck at the end of the glide. The picker uses the drawn layout and keeps the approved vacated strip if the pointer is still inside it over empty space. A queued relayout that finishes during a press keeps its recheck until release. The two-card fixture cleared Patch Up’s lift after the fan drew empty space under the parked point. The held-relayout fixture toggled Overclock’s seal on release and then cleared the lift.
3. **Empower badge.** Seal picking includes the existing badge’s rounded painted bounds alongside the ring texture and socket center. The visible seal takes the press at that pixel, including when it paints over a highlighted face. With Empower bound to F12, the badge toggled the selected Overclock and started zero plays. Transparent card-frame corners retain the existing face rectangle, per the declined P3.
4. **Duplicate cards.** Combat tracks a hand UID from each entry through its departure, including draws, plays, Quick Wits, recalls, pickups, and scripted hand setup. Saved deck metadata is additive. A legacy hand acquires UIDs on first use. Same-UID widgets can keep capture through a rebuild. A removed UID loses it, even when the remaining card has the same face. The repro removed the left Overclock through the combat engine and replayed body and seal presses on both copies.

The existing retained-hand test directly installs synthetic snapshots. Those snapshots now supply explicit UIDs in the intended survivor order. All assertions are unchanged.

### Files changed

- Pointer capture, painted picking and the rest signal. [card_widget.gd](../../scripts/card_widget.gd) · [hand_fan_container.gd](../../scripts/hand_fan_container.gd) · [run_scene.gd](../../scripts/run_scene.gd)
- Instance UIDs, card entry and departure, and widget retention. [combat_hand_instances.gd](../../scripts/combat_hand_instances.gd) · [UID sidecar](../../scripts/combat_hand_instances.gd.uid) · [combat_engine.gd](../../scripts/combat_engine.gd) · [battlefield_item_rules.gd](../../scripts/battlefield_item_rules.gd) · [defense_relic_rules.gd](../../scripts/defense_relic_rules.gd) · [guided_combat_scenario.gd](../../scripts/guided_combat_scenario.gd) · [retained_hand_refresh.gd](../../scripts/retained_hand_refresh.gd)
- Existing fixture and QA tooling. [card_draw_hand_flow_test.gd](../../tests/card_draw_hand_flow_test.gd) · [probe.gd](probe.gd) · [prove.py](prove.py) · [result.md](result.md)
- Ignored one-off repro and comparison. [repro.gd](captures/round4/repro.gd) · [compare.py](captures/round4/compare.py)

### Headless proof

[Comparison log](captures/round4/comparison.log) · [Baseline trace](captures/round4/before/round4.json) · [Working-tree trace](captures/round4/after/round4.json) · [Round 3 regression](captures/round4/r3/round3.json) · [Round 2 regression](captures/round4/round2-fixtures/round2.json) · [Transfer sweep](captures/round4/controls/cut-control.jsonl) · [Reduced-motion frames](captures/round4/reduced/sweep/trace.json) · [Headless movie replay](captures/round4/movie-smoke/movie.json)

```text
QA146R4 BASELINE STUCK_PRESS released=false next_press_ok=true drag_without_button=true FAIL
QA146R4 STUCK_PRESS released=true next_press_ok=true drag_without_button=false PASS
QA146R4 BASELINE SETTLE_RECHECK lifted_after_settle=patch_up FAIL
QA146R4 SETTLE_RECHECK lifted_after_settle=none PASS
QA146R4 BASELINE BADGE_PRESS target=body played=true FAIL
QA146R4 BADGE_PRESS target=seal played=false PASS
QA146R4 BASELINE DUPLICATE_COPY left_removed=wrong right_kept=lost FAIL
QA146R4 DUPLICATE_COPY left_removed=dropped right_kept=kept PASS
QA146R4 PASS findings=4
QA146R3 PASS findings=4
QA146 REPRO activated=whirlwind_slash drawn=pale_spark FAIL
QA146 REPRO activated=pale_spark drawn=pale_spark PASS
QA146 TRANSFER differing=0/28 release=20/28
QA146 HOLD SUMMARY cases=49 failures=0
QA146 REDUCED 05/5 sweep frames=1262 PASS
QA146 MOVIE SMOKE branch clicked_drawn=patch_up played=patch_up
QA146 R2 body-press release=activated_0 branch=activated_1 PASS
QA146 R2 lowering-draw release=early_3+smooth_true branch=early_0+smooth_true PASS
QA146 R2 seal-press release=still_toggle_1+move_toggle_1 branch=still_toggle_1+move_toggle_0 PASS
QA146 R2 time-watch release=dull_bolt branch=patch_up PASS
QA146 R2 vacated-strip release=changes_179+click_0 branch=changes_0+click_1 PASS
```

The hold probe records the fan’s settle signal and permits at most one change, at the first settled frame. Thirty-seven cases kept the immediate motion owner. These twelve resolved once at rest. [All hold lines](captures/round4/holds-comparison.log) · [Per-frame hold data](captures/holds.jxv892m7/holds-branch/holds.json)

```text
QA146 HOLD 0-to-1-right_edge changes=1 settled_ms=100 PASS
QA146 HOLD 1-to-2-right_edge changes=1 settled_ms=100 PASS
QA146 HOLD 2-to-3-right_edge changes=1 settled_ms=100 PASS
QA146 HOLD 3-to-4-right_edge changes=1 settled_ms=100 PASS
QA146 HOLD 4-to-5-right_edge changes=1 settled_ms=100 PASS
QA146 HOLD 5-to-6-right_edge changes=1 settled_ms=100 PASS
QA146 HOLD 6-to-5-left_edge changes=1 settled_ms=100 PASS
QA146 HOLD 5-to-4-left_edge changes=1 settled_ms=100 PASS
QA146 HOLD 4-to-3-left_edge changes=1 settled_ms=100 PASS
QA146 HOLD 3-to-2-left_edge changes=1 settled_ms=100 PASS
QA146 HOLD 2-to-1-left_edge changes=1 settled_ms=100 PASS
QA146 HOLD 1-to-0-left_edge changes=1 settled_ms=100 PASS
```

| Check | Exact result |
| --- | --- |
| Hand flow and hov-01 | `CARD DRAW HAND FLOW TEST RESULT: PASS`. [Final log](captures/round4/hand-flow-final.log) · [Hovered frames](captures/round4/hand-pointer/hover_frames.jsonl) |
| Live card drag | `MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253`, `TEST RESULT: PASS`. [Log](captures/round4/full_scene_card_drag_program.log) |
| Controller hand focus and board framing | `COMBAT BOARD NAVIGATION TEST: PASS`. [Log](captures/round4/combat_board_navigation_test.log) |
| Card drag, Empower and tooltips | `QA146 FOCUSED COMPONENT ASSERTIONS: 457`, `TEST RESULT: PASS`. [Log](captures/round4/focused_components.log) |
| Combat hand layout and click selection | `MAIN DOMAIN ASSERTIONS full_scene_choices_program: 774`, `TEST RESULT: PASS`. [Log](captures/round4/full_scene_choices_program.log) |
| UI identity | `Ran 25 tests in 9.797s`, `OK`. [Log](captures/round4/ui-lint.log) |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 37.044s`, `OK`. The initial concurrent run timed out waiting for the runner test’s child process and the isolated retry passed. [Final log](captures/round4/python-default-final.log) · [Initial log](captures/round4/python-default.log) |

No Windows typed-array assignments were added. The Round 2 runner retained its existing headless teardown warning while all five assertions passed. [Round 2 runner log](captures/round4/round2-fixtures/runner.log)

### Headless commands

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-146
proof="$PWD/tools/qa146/captures/round4"
run60() {
    python3 tools/godot_task_runner.py --task-id qa-146 --stream -- \
        godot --headless --fixed-fps 60 --path . --script "$1"
}
FEL24_RELEASE_COMMIT=0dcb2f60b tools/fel24/stage_release.sh "$proof/baseline-project"
FEL18_DRY_RUN=1 FEL18_CAPTURE_DIR="$proof/before" FEL18_FIGHT=05 FEL18_HAND_SIZE=5 \
    LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --project "$proof/baseline-project" \
    --task-id qa-146 --stream -- godot --headless --fixed-fps 60 --path . --script "$proof/repro.gd"
FEL18_DRY_RUN=1 FEL18_CAPTURE_DIR="$proof/after" FEL18_FIGHT=05 FEL18_HAND_SIZE=5 \
    LABYRINTH_CEL_LOOK=off run60 "$proof/repro.gd"
FEL18_DRY_RUN=1 FEL18_CAPTURE_DIR="$proof/r3" FEL18_FIGHT=12 FEL18_HAND_SIZE=10 \
    LABYRINTH_CEL_LOOK=off run60 "$PWD/tools/qa146/captures/round3/repro.gd"
FEL18_DRY_RUN=1 FEL18_CAPTURE_DIR="$proof/round2-fixtures" FEL18_FIGHT=05 FEL18_HAND_SIZE=5 \
    LABYRINTH_CEL_LOOK=off run60 tools/qa146/round2.gd
LABYRINTH_DEMO=1 QA146_REPRO=1 QA144_CASE=hover QA144_CUT=control QA144_OUTPUT="$proof/controls" \
    python3 tools/godot_task_runner.py --task-id qa-146 --stream -- \
    godot --headless --fixed-fps 120 --path . --script tools/qa144/resume_probe.gd
python3 -B -u tools/qa146/prove.py holds
FEL18_DRY_RUN=1 FEL18_CAPTURE_DIR="$proof/reduced" FEL18_FIGHT=05 FEL18_HAND_SIZE=5 \
    FEL18_INTERACTIONS=sweep FEL18_REDUCED_MOTION=1 FEL18_POINTER_SWEEP_ONLY=1 FEL18_FIXED_DRAG_TAIL=1 \
    FEL18_REPLAY_DIR="$PWD/tools/qa146/captures/matrix.jjta7qd4/reduced-release" \
    LABYRINTH_CEL_LOOK=off run60 tools/fel18/probe.gd
FEL18_DRY_RUN=1 FEL18_CAPTURE_DIR="$proof/movie-smoke" FEL18_MOVIE=1 FEL18_FIGHT=05 FEL18_HAND_SIZE=5 \
    FEL18_REDUCED_MOTION=0 LABYRINTH_CEL_LOOK=all QA146_MOVIE_SIDE=branch \
    QA146_MOVIE_REPLAY="$PWD/tools/qa146/captures/movie.4rjug2/release/movie.json" run60 tools/qa146/movie.gd
python3 -B "$proof/compare.py"
HOV_01_PROOF_DIR="$proof/hand-pointer" run60 tests/card_draw_hand_flow_test.gd
for script in tests/suites/full_scene_card_drag_program.gd tests/combat_board_navigation_test.gd \
              tools/qa146/captures/focused_components.gd tests/suites/full_scene_choices_program.gd; do
    run60 "$script"
done
python3 -B tests/test_ui_identity_lint.py
python3 -B tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$proof/python-default-final"
git diff --check
```

The headless import produced the new script’s UID sidecar. The runtime repros and focused tests supplied the parser and behavior checks. [Import log](captures/round4/import.log)

### Chosen defaults

The Round 4 fixture used fight 05, five cards, and 48-frame waits for the hand. It allowed 144 frames for the Patch Up play and up to 360 for the badge misclick to finish any play. The two-card proof used the specified 4 px edge inset and a 180 px fixture-only relayout offset. The badge sample used 33% width and 85% height, and the unheld motion sample moved 14 px to the right. The synthetic duplicate UID values are fixture-only.

### Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-146 && bash tools/qa146/movie.sh
```

The headless rehearsal still played Patch Up in the approved take. A parked pointer can now change the lift once at the settled boundary, and the visible seal badge acts as part of the seal. The command records the 1920×1080, 100% UI-scale movie under `tools/qa146/captures/movie.*/`.

### Open issues

Fresh native footage is pending the design owner's run. Round 4 added no `TODO_DESIGN` placeholders. The work is uncommitted.

## Round 3

Round 3 starts at `f84b40df1`. The four repros ran against that revision before the production edits and against the working tree afterward.

1. **Keep the vacated strip.** The highlighted face and its vacated strip get the press. The existing Round 2 fixture still expects the vacated strip to activate the held card and recorded `changes_0+click_1`. When the press is elsewhere, the topmost painted card surface wins, including the Time watch and the seal.
2. **Hold the lift while the pointer is parked.** The fan no longer re-picks hover on card motion. A new pointer position can change the lift. Hov-01 still suspends hover for a replacement hand and resolves once in the rested layout. With the reviewer's ten-card geometry, card 4 held the lift for all 48 samples after the pointer stopped.
3. **Keep the press through motion.** A captured press pins the existing highlight and keeps an offered seal visible if it was already shown. The button-up below the threshold activates the original body or toggles the original seal. A threshold crossing starts the same card's drag. The uncharged seal fixture toggled after its bounds moved away, and a separate drag gesture started on slot 1.
4. **Treat retained body and seal presses the same.** The retained widget carries both press types through the hand rebuild. Rebinding that same widget to another card clears both press types. The replay checked one activation for the retained body, one toggle for the retained seal, and zero for both rebound gestures. A pool reset clears the press position and seal visibility hold as well.
5. **Pick the opaque seal.** The seal samples the existing ring texture's alpha and includes its separately painted center. A click at the transparent lower-left corner reached the card face and emitted zero seal toggles.

The focused Empower test initially caught a missing keyword stack on returning from the seal to the same hovered card. The seal-leave path now restores that stack for the current card without transferring lift. Existing card and Empower activation emitters handle the captured gestures. The diff introduces no typed-array assignments or player-facing defaults.

Changed [card_widget.gd](../../scripts/card_widget.gd), [hand_fan_container.gd](../../scripts/hand_fan_container.gd), [run_scene.gd](../../scripts/run_scene.gd), the existing hold [probe](probe.gd) and [comparison driver](prove.py), and this report. The one-off Round 3 [repro](captures/round3/repro.gd) and [comparison](captures/round3/compare.py) live with the ignored captures. The Round 2 fixture and existing test assertions stayed intact.

### Headless proof

[Exact comparison log](captures/round3/comparison.log) · [Baseline trace](captures/round3/before/round3.json) · [Working-tree trace](captures/round3/after/round3.json) · [Round 2 fixtures](captures/round3/round2-fixtures/round2.json) · [QA-144 click and transfer trace](captures/round3/controls/cut-control.jsonl) · [Reduced-motion frames](captures/round3/reduced/sweep/trace.json)

```text
QA146R3 2-stationary-glide before=2_to_[3,2,3,2,3,2,3,2,3,2,3,2,3,2] after=2_to_[3] PASS
QA146R3 3-uncharged-seal before=hover_-1+visible_0+toggle_0 after=hover_1+visible_1+toggle_1 PASS
QA146R3 4-rebuild before=retained_body_0+seal_1+replaced_body_0+seal_0 after=retained_body_1+seal_1+replaced_body_0+seal_0 PASS
QA146R3 5-transparent-corner before=body_0+seal_1 after=body_1+seal_0 PASS
QA146R3 PASS findings=4
QA146 R2 body-press release=activated_0 branch=activated_1 PASS
QA146 R2 lowering-draw release=early_3+smooth_true branch=early_0+smooth_true PASS
QA146 R2 seal-press release=still_toggle_1+move_toggle_1 branch=still_toggle_1+move_toggle_0 PASS
QA146 R2 time-watch release=dull_bolt branch=patch_up PASS
QA146 R2 vacated-strip release=changes_179+click_0 branch=changes_0+click_1 PASS
QA146 R2 BOTTOM branch frames=180 lower_steps=0 lift_changes_after_settle=0
QA146 REPRO activated=whirlwind_slash drawn=pale_spark FAIL
QA146 REPRO activated=pale_spark drawn=pale_spark PASS
QA146 TRANSFER differing=0/28 release=20/28
QA146 REDUCED 05/5 sweep frames=1262 PASS
```

The stationary-glide trace uses zero-based slots. The reviewer’s cards 3 and 4 are slots 2 and 3. On the baseline the hover went back to slot 2 at the third parked frame and continued alternating. The working tree held slot 3. The 49 hold cases measure from the immediate owner after the final pointer movement.

<details>
<summary>Hold proof lines</summary>

[Hold comparison log](captures/round3/holds-comparison.log) · [Working-tree hold frames](captures/holds.tmul448p/holds-branch/holds.json)

```text
QA146 HOLD 0-to-1-centre changes=0 settled_ms=0 PASS
QA146 HOLD 0-to-1-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 0-to-1-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 0-to-1-screen_bottom changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-2-centre changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-2-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-2-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-2-screen_bottom changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-3-centre changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-3-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-3-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-3-screen_bottom changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-4-centre changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-4-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-4-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-4-screen_bottom changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-5-centre changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-5-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-5-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-5-screen_bottom changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-6-centre changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-6-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-6-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-6-screen_bottom changes=0 settled_ms=0 PASS
QA146 HOLD 6-to-5-centre changes=0 settled_ms=0 PASS
QA146 HOLD 6-to-5-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 6-to-5-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 6-to-5-screen_bottom changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-4-centre changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-4-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-4-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-4-screen_bottom changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-3-centre changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-3-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-3-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-3-screen_bottom changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-2-centre changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-2-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-2-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-2-screen_bottom changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-1-centre changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-1-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-1-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-1-screen_bottom changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-0-centre changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-0-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-0-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-0-screen_bottom changes=0 settled_ms=0 PASS
QA146 HOLD jump-0-to-4-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD SUMMARY cases=49 failures=0
```

</details>

| Check | Exact result |
| --- | --- |
| Hand flow including `tests/hand_pointer_cases.gd` | `CARD DRAW HAND FLOW TEST RESULT: PASS`. [Log](captures/round3/hand-flow-verified.log) · [Hovered frames](captures/round3/hand-pointer/hover_frames.jsonl) |
| Combat hand layout and click selection | `MAIN DOMAIN ASSERTIONS full_scene_choices_program: 774`, `TEST RESULT: PASS`. [Log](captures/round3/full_scene_choices_program.log) |
| Live card drag | `MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253`, `TEST RESULT: PASS`. [Log](captures/round3/full_scene_card_drag_program.log) |
| Live Empower, tooltips and drag components | `QA146 FOCUSED COMPONENT ASSERTIONS: 457`, `TEST RESULT: PASS`. [Final log](captures/round3/focused_components-final.log) · [Initial tooltip failure](captures/round3/focused_components.log) |
| Controller hand focus and board framing | `COMBAT BOARD NAVIGATION TEST: PASS`. [Log](captures/round3/combat_board_navigation_test.log) |
| Normal and reduced combat motion | `COMBAT MOTION TIMING TEST RESULT: PASS`. [Log](captures/round3/combat_motion_timing_test.log) |
| UI identity | `Ran 25 tests in 6.412s`, `OK`. [Log](captures/round3/ui-lint.log) |
| Rules text lint | `Ran 3 tests in 0.117s`, `OK`, `PASS: Rules text lint (16 existing hits)`. [Log](captures/round3/rules-lint.log) |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 34.171s`, `OK`. [Log](captures/round3/python-default.log) |
| Headless movie replay | `QA146 MOVIE SMOKE branch clicked_drawn=patch_up played=patch_up`. [Log](captures/round3/movie-smoke/runner.log) · [Gesture trace](captures/round3/movie-smoke/movie.json) |

### Headless commands

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-146
proof="$PWD/tools/qa146/captures/round3"
run60() {
    python3 tools/godot_task_runner.py --task-id qa-146 --stream -- \
        godot --headless --fixed-fps 60 --path . --script "$1"
}
# Before production edits use side=before. After production edits use side=after.
side=after
FEL18_DRY_RUN=1 FEL18_CAPTURE_DIR="$proof/$side" FEL18_FIGHT=12 FEL18_HAND_SIZE=10 \
    LABYRINTH_CEL_LOOK=off run60 "$proof/repro.gd"
FEL18_DRY_RUN=1 FEL18_CAPTURE_DIR="$proof/round2-fixtures" FEL18_FIGHT=05 FEL18_HAND_SIZE=5 \
    LABYRINTH_CEL_LOOK=off run60 tools/qa146/round2.gd
LABYRINTH_DEMO=1 QA146_REPRO=1 QA144_CASE=hover QA144_CUT=control QA144_OUTPUT="$proof/controls" \
    python3 tools/godot_task_runner.py --task-id qa-146 --stream -- \
    godot --headless --fixed-fps 120 --path . --script tools/qa144/resume_probe.gd
python3 -B -u tools/qa146/prove.py holds
FEL18_DRY_RUN=1 FEL18_CAPTURE_DIR="$proof/reduced" FEL18_FIGHT=05 FEL18_HAND_SIZE=5 \
    FEL18_INTERACTIONS=sweep FEL18_REDUCED_MOTION=1 FEL18_POINTER_SWEEP_ONLY=1 FEL18_FIXED_DRAG_TAIL=1 \
    FEL18_REPLAY_DIR="$PWD/tools/qa146/captures/matrix.jjta7qd4/reduced-release" \
    LABYRINTH_CEL_LOOK=off run60 tools/fel18/probe.gd
python3 -B "$proof/compare.py"
HOV_01_PROOF_DIR="$proof/hand-pointer" run60 tests/card_draw_hand_flow_test.gd
for script in tests/suites/full_scene_choices_program.gd tests/suites/full_scene_card_drag_program.gd \
              tools/qa146/captures/focused_components.gd tests/combat_board_navigation_test.gd \
              tests/combat_motion_timing_test.gd; do
    run60 "$script"
done
python3 -B tests/test_ui_identity_lint.py
python3 -B tests/test_rules_text_lint.py
python3 -B tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$proof/python-default"
FEL18_DRY_RUN=1 FEL18_CAPTURE_DIR="$proof/movie-smoke" FEL18_MOVIE=1 FEL18_FIGHT=05 FEL18_HAND_SIZE=5 \
    FEL18_REDUCED_MOTION=0 LABYRINTH_CEL_LOOK=all QA146_MOVIE_SIDE=branch \
    QA146_MOVIE_REPLAY="$PWD/tools/qa146/captures/movie.W8qZ83/release/movie.json" run60 tools/qa146/movie.gd
git diff --check
```

### Chosen defaults

The repro reopens fight 12 and trims the hand to two cards for the seal and rebuild cases. It inherits the 48-frame settling interval from the existing Round 2 probe. The body entry samples are at 25% and 75% width and half height. The seal samples are the center, 96% width at half height for the rim, and 3% width and 97% height for the transparent corner. The drag proof moves 12 viewport pixels to the right. The ten-card dimensions, gap and pointer offset come from the review.

### Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-146 && bash tools/qa146/movie.sh
```

The command captures the approved fight at 1920×1080, 100% UI scale and 60 fps. The output directory is `tools/qa146/captures/movie.*/`. The headless rehearsal still plays Patch Up. In a native replay the lift can stay on its last pointer-selected card across a glide where Round 2 could transfer it. In the seal cases, the held seal can stay visible longer and its drag starts when the pointer crosses the existing threshold.

### Open issues

Fresh native footage is pending the design owner's run. No `TODO_DESIGN` placeholders were needed. The work is uncommitted.

## Round 2

1. A replacement hand waits for any retained lowering pose as well as its layout motion and ready wave. The retained pose follows its existing curve and lands before hover resumes. The draw repro recorded three frames where Round 1 resumed hover before the old card landed, and zero on this branch.
2. When the pointer is over an empty part of the currently hovered card's resting face, the hover and click stay with that card. Painted surfaces have priority over this strip. The 180-frame bottom-edge hold recorded zero emphasis changes after entry and clicked the held card.
3. The card chosen at mouse-down owns a stationary release even after a close slide moves it away. The captured gesture measures displacement in viewport space against the existing 10-pixel threshold. Moving that far while holding a card still starts its drag.
4. The same displacement rule governs seal activation. A stationary press toggled a seal after it slid away, and a 52.36-pixel pointer move cancelled it. A card-body press released over the charged seal activated the card alone. Keyboard and controller activation keep their existing Button route.
5. The picker compares the card face, seal and painted Time watch at their existing z values and tree order. The watch uses the painted face's texture bounds and alpha. The picker skips card transforms whose surfaces cannot beat the current winner, and the board click guard shares the same pick. In the handoff repro, the watch above Dull Bolt activated Patch Up.

Production files changed are [hand_fan_container.gd](../../scripts/hand_fan_container.gd), [card_widget.gd](../../scripts/card_widget.gd) and [run_scene.gd](../../scripts/run_scene.gd). Proof files changed are [round2.gd](round2.gd), [round2.gd.uid](round2.gd.uid), [prove.py](prove.py), the fel-18 [observer](../fel18/observe.gd), the QA-144 [hover observer](../qa144/hover_watch.gd) and this report. The game assertions stayed unchanged.

### Round 2 edge comparisons

[Pinned Round 1 and branch traces](captures/round2.ia8xr7mr/) · [Comparison log](captures/round2-final/edge-comparison.log)

```text
QA146 R2 body-press release=activated_0 branch=activated_1 PASS
QA146 R2 lowering-draw release=early_3+smooth_true branch=early_0+smooth_true PASS
QA146 R2 seal-press release=still_toggle_1+move_toggle_1 branch=still_toggle_1+move_toggle_0 PASS
QA146 R2 time-watch release=dull_bolt branch=patch_up PASS
QA146 R2 vacated-strip release=changes_179+click_0 branch=changes_0+click_1 PASS
```

```text
QA146 R2 BOTTOM release frames=180 lower_steps=89 lift_changes_after_settle=168
QA146 R2 BOTTOM branch frames=180 lower_steps=0 lift_changes_after_settle=0
```

### Chosen defaults

The fixtures use fight 05 with five cards. Setup poses settle for 48 frames. The draw case lets slot 2 begin lowering before the hand changes. The one-card hold retains the first card and uses the requested 6-pixel bottom inset. The click fixtures use an 84-pixel translation through the production close slide, a trailing-edge inset of 4 pixels, and three frames for each press and motion interval. The body-to-seal crossing waits eight frames. The seal fixture uses Overclock. The watch fixture samples the central dial at 0.35, 0.50 and 0.65 of each axis over eight frames of the handoff. The bottom-edge proof allows the first 12 frames for entry and uses a scale tolerance of 0.0001. Round 2 added no gameplay defaults or `TODO_DESIGN` placeholders.

### Round 2 regression results

| Check | Exact result |
| --- | --- |
| Hov-01 through the full hand-flow test | `CARD DRAW HAND FLOW TEST RESULT: PASS`, including the unchanged `middle_play` and `mid_turn_draw` cases. [Test log](captures/round2-final/hand-flow.log) · [Frame records](captures/round2-final/hand-pointer/hover_frames.jsonl) |
| QA-144 repro | `QA146 REPRO activated=pale_spark drawn=pale_spark PASS`. [Runner log](captures/round2-final/repro.log) · [JSONL](captures/round2-final/controls-final/cut-control.jsonl) |
| Transfer sweep | `QA146 TRANSFER differing=0/28 release=20/28`. The release counter comes from the pinned demo release recording. [Summary](captures/round2-final/transfer.log) |
| Eight sweep and drag paths | All eight `QA146 IDENTITY` and `QA146 PINGPONG` lines passed on the branch across 8,136 frames. Each had zero mismatches and zero trades. All four detectors passed. `QA146 REDUCED 05/5 sweep frames=1262 PASS`. [Exact results](captures/round2-final/matrix.log) · [Frame traces](captures/matrix.0pd_h1cu/) |
| Still-pointer holds | `QA146 HOLD SUMMARY cases=49 failures=0`. [Case results](captures/round2-final/holds-summary.log) · [Individual outcomes](captures/round2-final/holds-verified/identity.json) · [Frame traces](captures/round2-final/holds-verified/holds.json) |
| Combat layout and click selection | `MAIN DOMAIN ASSERTIONS full_scene_choices_program: 774`, `TEST RESULT: PASS`. [Log](captures/round2-final/choices.log) |
| Live card drag | `MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253`, `TEST RESULT: PASS`. [Log](captures/round2-final/drag.log) |
| Live Empower and drag logic | `QA146 FOCUSED COMPONENT ASSERTIONS: 457`, `TEST RESULT: PASS`. [Log](captures/round2-final/components.log) |
| UI identity and rules text | `Ran 25 tests in 4.530s`, `OK`. `Ran 3 tests in 0.062s`, `OK`, `PASS: Rules text lint (16 existing hits)`. [UI identity](captures/round2-final/ui-lint.log) · [Rules text](captures/round2-final/rules-lint.log) |
| Python default | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 31.715s`, `OK`. [Log](captures/round2-final/python-default.log) |

<details>
<summary>Sweep and drag results</summary>

```text
QA146 SIDE 02/3 release
QA146 IDENTITY 02/3 sweep frames=1090 mismatches=0 PASS
QA146 PINGPONG 02/3 sweep trades=0 PASS
QA146 IDENTITY 02/3 drag frames=758 mismatches=39 FAIL
QA146 PINGPONG 02/3 drag trades=0 PASS
QA146 SIDE 02/3 branch
QA146 IDENTITY 02/3 sweep frames=1090 mismatches=0 PASS
QA146 PINGPONG 02/3 sweep trades=0 PASS
QA146 IDENTITY 02/3 drag frames=758 mismatches=0 PASS
QA146 PINGPONG 02/3 drag trades=0 PASS
QA146 DETECTOR 02/3 release={'order flip': {'handoff': 10, 'rest_return': 2, 'other': 0}, 'simultaneous hover lifts': 92} branch={'order flip': {'handoff': 10, 'rest_return': 2, 'other': 0}, 'simultaneous hover lifts': 92} PASS
QA146 SIDE 05/5 release
QA146 IDENTITY 05/5 sweep frames=1262 mismatches=0 PASS
QA146 PINGPONG 05/5 sweep trades=0 PASS
QA146 IDENTITY 05/5 drag frames=758 mismatches=39 FAIL
QA146 PINGPONG 05/5 drag trades=0 PASS
QA146 SIDE 05/5 branch
QA146 IDENTITY 05/5 sweep frames=1262 mismatches=0 PASS
QA146 PINGPONG 05/5 sweep trades=0 PASS
QA146 IDENTITY 05/5 drag frames=758 mismatches=0 PASS
QA146 PINGPONG 05/5 drag trades=0 PASS
QA146 DETECTOR 05/5 release={'order flip': {'handoff': 22, 'rest_return': 6, 'other': 0}, 'simultaneous hover lifts': 180} branch={'order flip': {'handoff': 22, 'rest_return': 6, 'other': 0}, 'simultaneous hover lifts': 180} PASS
QA146 SIDE 07/7 release
QA146 IDENTITY 07/7 sweep frames=1346 mismatches=4 FAIL
QA146 PINGPONG 07/7 sweep trades=0 PASS
QA146 IDENTITY 07/7 drag frames=758 mismatches=39 FAIL
QA146 PINGPONG 07/7 drag trades=0 PASS
QA146 SIDE 07/7 branch
QA146 IDENTITY 07/7 sweep frames=1346 mismatches=0 PASS
QA146 PINGPONG 07/7 sweep trades=0 PASS
QA146 IDENTITY 07/7 drag frames=758 mismatches=0 PASS
QA146 PINGPONG 07/7 drag trades=0 PASS
QA146 DETECTOR 07/7 release={'order flip': {'handoff': 34, 'rest_return': 10, 'other': 0}, 'simultaneous hover lifts': 248} branch={'order flip': {'handoff': 34, 'rest_return': 10, 'other': 0}, 'simultaneous hover lifts': 248} PASS
QA146 SIDE 12/10 release
QA146 IDENTITY 12/10 sweep frames=1406 mismatches=12 FAIL
QA146 PINGPONG 12/10 sweep trades=0 PASS
QA146 IDENTITY 12/10 drag frames=758 mismatches=39 FAIL
QA146 PINGPONG 12/10 drag trades=0 PASS
QA146 SIDE 12/10 branch
QA146 IDENTITY 12/10 sweep frames=1406 mismatches=0 PASS
QA146 PINGPONG 12/10 sweep trades=0 PASS
QA146 IDENTITY 12/10 drag frames=758 mismatches=0 PASS
QA146 PINGPONG 12/10 drag trades=0 PASS
QA146 DETECTOR 12/10 release={'order flip': {'handoff': 52, 'rest_return': 16, 'other': 0}, 'simultaneous hover lifts': 336} branch={'order flip': {'handoff': 52, 'rest_return': 16, 'other': 0}, 'simultaneous hover lifts': 336} PASS
QA146 REDUCED 05/5 sweep frames=1262 PASS
```

</details>

<details>
<summary>Still-pointer hold results</summary>

```text
QA146 HOLD 0-to-1-centre changes=0 settled_ms=0 PASS
QA146 HOLD 0-to-1-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 0-to-1-right_edge changes=1 settled_ms=0 PASS
QA146 HOLD 0-to-1-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 1-to-2-centre changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-2-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-2-right_edge changes=1 settled_ms=0 PASS
QA146 HOLD 1-to-2-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 2-to-3-centre changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-3-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-3-right_edge changes=1 settled_ms=0 PASS
QA146 HOLD 2-to-3-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 3-to-4-centre changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-4-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-4-right_edge changes=1 settled_ms=0 PASS
QA146 HOLD 3-to-4-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 4-to-5-centre changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-5-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-5-right_edge changes=1 settled_ms=0 PASS
QA146 HOLD 4-to-5-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 5-to-6-centre changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-6-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-6-right_edge changes=1 settled_ms=0 PASS
QA146 HOLD 5-to-6-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 6-to-5-centre changes=0 settled_ms=0 PASS
QA146 HOLD 6-to-5-left_edge changes=1 settled_ms=0 PASS
QA146 HOLD 6-to-5-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 6-to-5-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 5-to-4-centre changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-4-left_edge changes=1 settled_ms=0 PASS
QA146 HOLD 5-to-4-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-4-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 4-to-3-centre changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-3-left_edge changes=1 settled_ms=0 PASS
QA146 HOLD 4-to-3-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-3-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 3-to-2-centre changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-2-left_edge changes=1 settled_ms=0 PASS
QA146 HOLD 3-to-2-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-2-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 2-to-1-centre changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-1-left_edge changes=1 settled_ms=0 PASS
QA146 HOLD 2-to-1-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-1-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 1-to-0-centre changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-0-left_edge changes=1 settled_ms=0 PASS
QA146 HOLD 1-to-0-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-0-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD jump-0-to-4-right_edge changes=1 settled_ms=0 PASS
QA146 HOLD SUMMARY cases=49 failures=0
```

</details>

### Round 2 paired timing

The ten-card sweep ran release/branch, branch/release and release/branch against the pinned demo release used for the earlier timings. The initial fan layout comparisons passed. The second setup sample exceeded the observed release spread by 0.153 µs/frame.

[Initial timing log](captures/round2/perf.log) · [Pair metrics and traces](captures/perf.2i8a62_0/)

```text
QA146 PERF tween pair=1 release=20.112 branch=19.229 spread=1.546 us/frame PASS
QA146 PERF tween pair=2 release=18.566 branch=20.265 spread=1.546 us/frame FAIL
QA146 PERF tween pair=3 release=18.733 branch=19.460 spread=1.546 us/frame PASS
QA146 PERF MEDIAN tween release=18.733 branch=19.460 us/frame
QA146 PERF layout pair=1 release=55.740 branch=41.350 spread=3.493 us/frame PASS
QA146 PERF layout pair=2 release=52.247 branch=44.285 spread=3.493 us/frame PASS
QA146 PERF layout pair=3 release=52.362 branch=45.267 spread=3.493 us/frame PASS
QA146 PERF MEDIAN layout release=52.362 branch=44.285 us/frame
```

The repeat before picker culling recorded the same workload in every sample. Each release sample had 832 layout calls, each branch sample had 616, and all six had 168 setup calls. The measured branch costs varied substantially across those samples. [Repeat timing log](captures/round2/perf-repeat.log) · [Pair metrics and traces](captures/perf.w0e79xsn/)

```text
QA146 PERF tween pair=1 release=20.829 branch=28.654 spread=3.083 us/frame FAIL
QA146 PERF tween pair=2 release=21.875 branch=49.547 spread=3.083 us/frame FAIL
QA146 PERF tween pair=3 release=18.792 branch=70.298 spread=3.083 us/frame FAIL
QA146 PERF MEDIAN tween release=20.829 branch=49.547 us/frame
QA146 PERF layout pair=1 release=56.262 branch=63.969 spread=8.759 us/frame PASS
QA146 PERF layout pair=2 release=61.329 branch=94.888 spread=8.759 us/frame FAIL
QA146 PERF layout pair=3 release=52.570 branch=157.474 spread=8.759 us/frame FAIL
QA146 PERF MEDIAN layout release=56.262 branch=94.888 us/frame
```

After picker culling, all three final pairs passed the observed-spread rule in both phases. The first pair ran slower on both sides than the subsequent pairs. The medians were 19.582 versus 20.658 µs/frame for hover setup and 54.863 versus 46.756 µs/frame for fan layout. [Final timing log](captures/round2-final/perf.log) · [Pair metrics and traces](captures/perf.2r_4inaa/)

```text
QA146 PERF tween pair=1 release=44.280 branch=63.464 spread=25.134 us/frame PASS
QA146 PERF tween pair=2 release=19.147 branch=20.658 spread=25.134 us/frame PASS
QA146 PERF tween pair=3 release=19.582 branch=19.246 spread=25.134 us/frame PASS
QA146 PERF MEDIAN tween release=19.582 branch=20.658 us/frame
QA146 PERF layout pair=1 release=148.742 branch=137.151 spread=95.841 us/frame PASS
QA146 PERF layout pair=2 release=52.901 branch=46.756 spread=95.841 us/frame PASS
QA146 PERF layout pair=3 release=54.863 branch=41.799 spread=95.841 us/frame PASS
QA146 PERF MEDIAN layout release=54.863 branch=46.756 us/frame
```

### Round 2 commands

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-146
proof="$PWD/tools/qa146/captures/round2-final"
python3 -B -u tools/qa146/prove.py round2
python3 -B -u tools/qa146/prove.py matrix --release-recordings tools/qa146/captures/matrix.jjta7qd4
python3 -B -u tools/qa146/prove.py perf
LABYRINTH_DEMO=1 QA146_REPRO=1 QA144_CASE=hover QA144_CUT=control QA144_OUTPUT="$proof/controls-final" \
    python3 tools/godot_task_runner.py --task-id qa-146 --stream -- \
    godot --headless --fixed-fps 120 --path . --script tools/qa144/resume_probe.gd
QA146_IDENTITY=1 QA146_HOLDS=1 FEL18_DRY_RUN=1 FEL18_CAPTURE_DIR="$proof/holds-verified" \
    FEL18_FIGHT=07 FEL18_HAND_SIZE=7 LABYRINTH_CEL_LOOK=off \
    python3 tools/godot_task_runner.py --task-id qa-146 --stream -- \
    godot --headless --fixed-fps 60 --path . --script tools/qa146/probe.gd
HOV_01_PROOF_DIR="$proof/hand-pointer" \
    python3 tools/godot_task_runner.py --task-id qa-146 --stream -- \
    godot --headless --fixed-fps 60 --path . --script tests/card_draw_hand_flow_test.gd
for script in tests/suites/full_scene_choices_program.gd tests/suites/full_scene_card_drag_program.gd \
              "$PWD/tools/qa146/captures/focused_components.gd"; do
    python3 tools/godot_task_runner.py --task-id qa-146 --stream -- \
        godot --headless --fixed-fps 60 --path . --script "$script"
done
python3 -B tests/test_ui_identity_lint.py
python3 -B tests/test_rules_text_lint.py
python3 -B tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$proof/python-default"
git diff --check
```

The regression driver includes the transfer and hold trace comparisons and runs the commands above through their named runners. The initial hold comparison hit a Python import-name collision after the recording succeeded. The corrected comparison passed against those same captured frames. The matrix was run directly after the driver exited before starting that step. [Driver](captures/round2-final/check.sh) · [Combined run log](captures/round2-final/check.log) · [Corrected hold comparison](captures/round2-final/holds-summary.log) · [Standalone matrix log](captures/round2-final/matrix.log)

### Round 2 native proof

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-146 && tools/qa146/movie.sh
```

## Round 1

- Restored hov-01 in [run_scene.gd](../../scripts/run_scene.gd). A replacement hand clears pointer emphasis and holds it through the fan slide, deferred fit and any active ready wave. The ready wave temporarily raises a card's paint order after the fan slots reach their positions. When the layout rests, the resolver queries the topmost drawn card once at the last received pointer position. Ordinary hover glides and spread eases keep resolving as they move.
- The relayout hold applies to hover. The viewport click during a real, unlocked close slide activated Pale Spark with no hovered or emphasized slot before the click.
- Godot's headless import generated the eight missing sidecars in an isolated project. Copied only those eight into `tools/qa144/` and left them untracked. The repository test reads Git's tracked inventory and therefore still reports them as missing. The same guard passed when run against that inventory plus the generated sidecars, without editing the test or the Git index.

### Round 1 results

| Check | Result |
| --- | --- |
| Hov-01 through the full hand-flow test | `CARD DRAW HAND FLOW TEST RESULT: PASS`. The `middle_play` and `mid_turn_draw` assertions stayed unchanged. [Test log](captures/round1/hand-flow-verified.log) · [Per-frame records](captures/round1/hand-pointer-verified/hover_frames.jsonl) |
| Exact click repro | `QA146 REPRO activated=pale_spark drawn=pale_spark PASS`. [Runner log](captures/round1/controls-final/runner.log) · [JSONL](captures/round1/controls-final/cut-control.jsonl) |
| Transfer | `QA146 TRANSFER differing=0/28 release=20/28`. The release count comes from the pinned Round 0 recording. [Summary](captures/round1/summary.log) |
| Click during unlocked close slide | `QA146 RELAYOUT CLICK drawn=pale_spark activated=pale_spark hover=-1 lift=-1 PASS`. [Runner log](captures/round1/relayout-click-final/runner.log) · [Probe](captures/round1/relayout_click.gd) |
| Sweep and drag recordings | All eight branch paths recorded zero mismatches and zero A→B→A trades across 8,136 frames. All four detector comparisons passed. `QA146 REDUCED 05/5 sweep frames=1262 PASS`. [Exact results](captures/round1/matrix-final.log) · [Branch frame traces](captures/matrix.5s4tfsiv/) |
| Still-pointer holds | `QA146 HOLD SUMMARY cases=49 failures=0`. [Individual results](captures/round1/summary.log) · [Hold traces](captures/round1/holds-final/holds.json) · [Identity and trade counts](captures/round1/holds-final/identity.json) |
| Combat layout and click selection | `MAIN DOMAIN ASSERTIONS full_scene_choices_program: 774`, `TEST RESULT: PASS`. [Log](captures/round1/full_scene_choices_program-final.log) |
| Live drag | `MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253`, `TEST RESULT: PASS`. [Log](captures/round1/full_scene_card_drag_program-final.log) |
| Drag logic and live Empower seal suites | `QA146 FOCUSED COMPONENT ASSERTIONS: 457`, `TEST RESULT: PASS`. [Log](captures/round1/focused_components-final.log) |
| UI identity and rules text | `Ran 25 tests in 43.122s`, `OK`. `Ran 3 tests in 1.269s`, `OK`, `PASS: Rules text lint (16 existing hits)`. [UI identity](captures/round1/ui-lint.log) · [Rules text](captures/round1/rules-lint.log) |
| Python default | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 28.250s`, `FAILED (failures=1)`. The sole failure is the tracked-sidecar check. `QA146 SIDECAR INVENTORY generated=8 tracked=0 PASS` from the separate inventory check. [Python log](captures/round1/python-default.log) · [Inventory check](captures/round1/generated-sidecars.log) |

At turn start the parked pointer had zero early hovers across seven sliding frames and settled on slot 2. Mid-turn draw also settled on slot 2. Middle play had zero early hovers across 17 sliding frames and settled on slot 1. Deselect kept its immediate hover and normal enter ease. [Frame summary](captures/round1/summary.log)

The standalone headless `--hover-only` invocation reported `HAND POINTER TEST RESULT: FAIL` on the branch and pinned release, including the same startup layout assertions. The full hand-flow invocation above is the passing witness for the unchanged pointer cases. [Branch shortcut log](captures/round1/hand-pointer-ready-wave.log) · [Release shortcut log](captures/round1/hand-pointer-release-shortcut.log)

### Round 1 files and commands

The runtime edit is in [run_scene.gd](../../scripts/run_scene.gd). The generated sidecars are [campaign](../qa144/campaign.gd.uid), [control_observer](../qa144/control_observer.gd.uid), [fixture](../qa144/fixture.gd.uid), [growth](../qa144/growth.gd.uid), [hover_watch](../qa144/hover_watch.gd.uid), [native_growth](../qa144/native_growth.gd.uid), [resume_probe](../qa144/resume_probe.gd.uid) and [victory_watch](../qa144/victory_watch.gd.uid). The [import log](captures/round1/import.log) records the successful headless import. Round 1 added no gameplay defaults or `TODO_DESIGN` placeholders.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-146
proof="$PWD/tools/qa146/captures/round1"
metadata="$proof/import-project"
cp -cR tools/qa146/captures/release "$metadata"
cp tools/qa144/*.gd "$metadata/tools/qa144/"
python3 tools/godot_task_runner.py --project "$metadata" --task-id qa-146 --timeout 1800 --stream -- \
    godot --headless --path . --import
cp "$metadata"/tools/qa144/*.gd.uid tools/qa144/

HOV_01_PROOF_DIR="$proof/hand-pointer-verified" \
    python3 tools/godot_task_runner.py --task-id qa-146 --stream -- \
    godot --headless --fixed-fps 60 --path . --script tests/card_draw_hand_flow_test.gd
python3 -B -u tools/qa146/prove.py matrix --release-recordings tools/qa146/captures/matrix.jjta7qd4
LABYRINTH_DEMO=1 QA146_REPRO=1 QA144_CASE=hover QA144_CUT=control QA144_OUTPUT="$proof/controls-final" \
    python3 tools/godot_task_runner.py --task-id qa-146 --stream -- \
    godot --headless --fixed-fps 120 --path . --script tools/qa144/resume_probe.gd
LABYRINTH_DEMO=1 QA146_REPRO=1 QA144_CASE=hover QA144_CUT=control QA144_OUTPUT="$proof/relayout-click-final" \
    python3 tools/godot_task_runner.py --task-id qa-146 --stream -- \
    godot --headless --fixed-fps 120 --path . --script "$proof/relayout_click.gd"
QA146_IDENTITY=1 QA146_HOLDS=1 FEL18_DRY_RUN=1 FEL18_CAPTURE_DIR="$proof/holds-final" \
    FEL18_FIGHT=07 FEL18_HAND_SIZE=7 LABYRINTH_CEL_LOOK=off \
    python3 tools/godot_task_runner.py --task-id qa-146 --stream -- \
    godot --headless --fixed-fps 60 --path . --script tools/qa146/probe.gd

for script in tests/suites/full_scene_choices_program.gd tests/suites/full_scene_card_drag_program.gd \
              "$PWD/tools/qa146/captures/focused_components.gd"; do
    python3 tools/godot_task_runner.py --task-id qa-146 --stream -- \
        godot --headless --fixed-fps 60 --path . --script "$script"
done
python3 -B tests/test_ui_identity_lint.py
python3 -B tests/test_rules_text_lint.py
python3 -B tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$proof/python-default"
git diff --exit-code -- tests/hand_pointer_cases.gd
git diff --check
```

### Round 1 native proof

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-146 && tools/qa146/movie.sh
```

## Round 0 requirements

1. Card bodies, Empower seals and clicks resolve against the live viewport transforms and fan draw order. Drag distance is measured from the viewport press position and converted through the current card basis. A still pointer gets a new owner when the fan applies a moving layout. The viewport refreshes its widget hover feedback on ownership changes. The query uses the Empower seal’s own paint priority where its surface overlaps a card body. Board targeting, drag ownership and controller focus keep their existing guards.
2. The sweep, drag and hold comparisons check ownership from the renderer-facing quadrilaterals. The trace analysis checks for an A→B→A return within 300 ms on a still or monotone leg.
3. The fan requests a pointer check when it applies an animation step. A synchronous layout requested inside an action leaves its pointer check to the subsequent sort or animation step. The snap that restores the hand after a drag schedules one layout check with motion enabled. A retained hover with the same drawn target schedules a new sort only if there is a spread ease to apply. The proof measures hand hover setup and fan layout including the motion callbacks.
4. The changed GDScript uses typed declarations and appends for the added arrays. Godot parsed and exercised those paths on macOS. Windows execution is pending.

### Removed state

Removed the per-slot hit transform, hit center and hit z, the point remapping helper, and the input-specific card and seal transforms. The formerly input-only neighbour slide no longer starts during an ordinary animated hand-off.

The single-card spread index, strength, scale, lift and easing state still supply the snapped pose, reduced-motion layout and the neighbour spread when a snapped pose interrupts an active slide. The prior spread snapshot decides when that ease needs to restart. The flag that suppresses a second translation while a glide already supplies it still allows the existing size, rotation and tint interpolation during an overlapping slide. The retained state supplies only the drawn layout.

## Files changed

| Files | Work |
| --- | --- |
| [hand_fan_container.gd](../../scripts/hand_fan_container.gd) | Drawn geometry query, motion callback and removal of the duplicate per-card pose |
| [card_widget.gd](../../scripts/card_widget.gd) | Card body and seal hit tests, click ownership and drag threshold |
| [run_scene.gd](../../scripts/run_scene.gd) | Geometry-based hover updates during fan movement |
| [hover_watch.gd](../qa144/hover_watch.gd), [resume_probe.gd](../qa144/resume_probe.gd) | Original seven-card observer and fixed-coordinate QA-146 replay |
| [observe.gd](../fel18/observe.gd), [probe.gd](../fel18/probe.gd) | Pose witness fields and a probe extension point |
| [prove.py](../fel24/prove.py), [stage_release.sh](../fel24/stage_release.sh) | Reusable release pin, runner parameters and phase timing |
| [prove.py](prove.py), [probe.gd](probe.gd), [probe.gd.uid](probe.gd.uid) | Matched headless comparisons and hold fixture |
| [movie.sh](movie.sh), [movie.gd](movie.gd), [movie.gd.uid](movie.gd.uid), [movie_contract.json](movie_contract.json) | Native click take and proof contract |
| [.gitignore](.gitignore), [result.md](result.md) | Local captures and this report |

## Commands

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-146
python3 -B -u tools/qa146/prove.py controls
python3 -B -u tools/qa146/prove.py matrix
python3 -B -u tools/qa146/prove.py matrix --release-recordings tools/qa146/captures/matrix.jjta7qd4
python3 -B -u tools/qa146/prove.py holds
python3 -B -u tools/qa146/prove.py movie-smoke
python3 -B -u tools/qa146/prove.py perf
python3 -B tests/test_ui_identity_lint.py
python3 -B tests/test_rules_text_lint.py
python3 -B tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir tools/qa146/captures/python-default
bash -n tools/qa146/movie.sh tools/fel24/stage_release.sh
git diff --check
```

The paired driver stages release `e20cebc1918fffd0b686dce084dc69cd68259dc1` through the fel-24 release archive helper and clones it for the branch. Only the three changed production scripts are replaced. The drivers run the pinned 60 Hz presentation clock in both headless matrix projects and the original 120 Hz clock for the QA-144 fixture. Each uses the Godot task runner with `--task-id qa-146 --stream`.

The focused checks ran in the task worktree and in the [pinned release snapshot](captures/release/). The temporary [components launcher](captures/focused_components.gd) invokes the existing card drag and live card keyword suites, including the Empower seal, tooltip, charge, departure and sound cases.

```bash
for project in "$PWD/tools/qa146/captures/release" "$PWD"; do
    for script in tests/card_draw_hand_flow_test.gd \
                  tests/suites/full_scene_choices_program.gd \
                  tests/suites/full_scene_card_drag_program.gd \
                  tests/hand_card_focus_probe.gd; do
        python3 tools/godot_task_runner.py --project "$project" --task-id qa-146 --stream -- \
            godot --headless --fixed-fps 60 --path . --script "$script"
    done
    components="$PWD/tools/qa146/captures/focused_components.gd"
    if [[ "$project" != "$PWD" ]]; then components="$project/focused_components.gd"; fi
    python3 tools/godot_task_runner.py --project "$project" --task-id qa-146 --stream -- \
        godot --headless --fixed-fps 60 --path . --script "$components"
done
```

### Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-146 && tools/qa146/movie.sh
```

The command runs one take per side, through the visual probe runner with the macOS display driver. It records fight 05 with five cards at 1920×1080, 100% UI scale and 60 fps, with audio and the full cel look. The branch reuses release's sweep frame and click coordinates. Each take retains the three frames before the click and the three frames after it. The native command prints `QA146 NATIVE <side> clicked_drawn=<id> played=<id>`. Its output directory under `tools/qa146/captures/movie.*/` contains `release.mp4`, `branch.mp4`, `side-by-side.mp4` with release on the left, two 2× nearest-neighbor hand strips and both visual proof manifests. Native proof awaits the design owner's run.

## TODO_DESIGN placeholders

None added.

## Chosen defaults

- The headless matrix runs two matched case jobs at a time. Pointer replay preserves the fel-18 paths, two sweep speeds, both sweep directions, both vertical offsets and all four drag cases. The reduced-motion pose comparison retains fel-24’s 0.00025 numeric tolerance and exact hover order.
- Holds use fight 07. The starting neighbour settles for 20 frames. Edge cases sample the midpoint of the named card edge at the specified inset. The screen-bottom case keeps the card's current center x. The jump endpoint is on slot 4's drawn rect and the frontmost card there can be a different slot.
- The native witness searches a 20×20 grid of outgoing-card points for a playable release mismatch after the 1→2 hand-off. It saves three frames on each side of the click and reuses the same endpoint on the branch. It confirms a targeted selection at the last legal visible tile and a targetless selection at the selected card. The renderer timeout and luminance witness use the fel-24 settings.
- Performance uses the range of the three release measurements as the observed timing spread for each phase.

## Focused checks

| Check | Release | Branch | Logs |
| --- | --- | --- | --- |
| Hand draw, fan, hover and close layout | `CARD DRAW HAND FLOW TEST RESULT: PASS` | `CARD DRAW HAND FLOW TEST RESULT: FAIL` | [Release](captures/focused/release-card_draw_hand_flow_test.log), [branch](captures/focused/optimized-card_draw_hand_flow_test.log) |
| Combat hand layout and click selection | `MAIN DOMAIN ASSERTIONS full_scene_choices_program: 774`, `TEST RESULT: PASS` | `MAIN DOMAIN ASSERTIONS full_scene_choices_program: 774`, `TEST RESULT: PASS` | [Release](captures/focused/release-full_scene_choices_program.log), [branch](captures/focused/final-source-full_scene_choices_program.log) |
| Live card drag | `MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253`, `TEST RESULT: PASS` | `MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253`, `TEST RESULT: PASS` | [Release](captures/focused/release-full_scene_card_drag_program.log), [branch](captures/focused/final-source-full_scene_card_drag_program.log) |
| Drag logic and live Empower seal suites | `QA146 FOCUSED COMPONENT ASSERTIONS: 457`, `TEST RESULT: PASS` | `QA146 FOCUSED COMPONENT ASSERTIONS: 457`, `TEST RESULT: PASS` | [Release](captures/focused/release-focused_components.log), [branch](captures/focused/final-source-focused_components.log) |
| UI identity | | `Ran 25 tests in 6.285s`, `OK` | [Log](captures/ui-lint.log) |
| Rules text | | `Ran 3 tests in 0.087s`, `OK`, `PASS: Rules text lint (16 existing hits)` | [Log](captures/rules-lint.log) |
| Python default group | | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 34.591s`, `FAILED (failures=1)` | [Log](captures/python-default.log) |
| Cel look and proof syntax | | `CEL_STATUS current`, `QA146 proof syntax PASS`. Shell syntax and `git diff --check` exited 0. | |

## Open issues recorded in Round 0

- The hand-flow suite retains `ERROR: middle_play must not hover or lift a card before the relayout rests`. QA-146 requests geometry-based hover during that relayout. It also retains `ERROR: mid_turn_draw should resolve hover to the rested layout (expected 2, got 1)`. The test's witness chooses later siblings in overlaps. Slot 1 is the live raised owner in the trace. Both assertions are unchanged.
- The Python default group fails `test_tracked_sources_have_sidecars_and_sidecars_have_sources` with `Missing tracked Godot sidecars (8)`. All eight files are under `tools/qa144/` and their sidecars are absent from the director-data commit at HEAD. The timing-cache write also reports `[Errno 1] Operation not permitted` in the shared Git directory.
- The focus probe reports `ERROR: Hand-card focus proof must run with a real display renderer` and `TEST RESULT: FAIL` on the headless release and branch. The resting hand budget probe requires six verified inspection manifests with available saves. Those inputs were unavailable. The combat hand layout suite exercised the headless layout path. [Release focus log](captures/focused/release-hand_card_focus_probe.log) · [Branch focus log](captures/focused/branch-hand_card_focus_probe.log)
- The historical fel-18 capture directory referenced by the fel-24 brief was unavailable. Native QA-146 frames and MP4s await the design owner's command. The headless movie rehearsal covers the viewport gesture and actual play on both sides.

## Headless proof

The branch activated the drawn card at the fixed QA-144 repro point. All eight branch sweep and drag recordings passed identity and ping-pong checks across 8,136 frames. The detector found zero scale pops and isolated steps, and the four order-flip totals matched release. Reduced-motion poses and hover order matched. The 49 holds completed with at most one ownership change each, on the first sampled hold frame.

### Fixed-coordinate repro and transfer sweep

[Release and branch JSONL traces](captures/controls.teoh5ryg/) · [Comparison log](captures/controls-optimized.log)

```text
QA146 SIDE controls release
QA146 REPRO activated=whirlwind_slash drawn=pale_spark FAIL
QA146 SIDE controls branch
QA146 REPRO activated=pale_spark drawn=pale_spark PASS
QA146 TRANSFER differing=0/28 release=20/28
```

### Frame identity, ping-pong, detector and reduced motion

[Branch frame traces, identity reports and detector findings](captures/matrix.bx8ztdfr/) · [Comparison log](captures/matrix-optimized.log) · [Pinned release traces](captures/matrix.jjta7qd4/)

```text
QA146 SIDE 02/3 release
QA146 IDENTITY 02/3 sweep frames=1090 mismatches=0 PASS
QA146 PINGPONG 02/3 sweep trades=0 PASS
QA146 IDENTITY 02/3 drag frames=758 mismatches=39 FAIL
QA146 PINGPONG 02/3 drag trades=0 PASS
QA146 SIDE 02/3 branch
QA146 IDENTITY 02/3 sweep frames=1090 mismatches=0 PASS
QA146 PINGPONG 02/3 sweep trades=0 PASS
QA146 IDENTITY 02/3 drag frames=758 mismatches=0 PASS
QA146 PINGPONG 02/3 drag trades=0 PASS
QA146 DETECTOR 02/3 release={'order flip': {'handoff': 10, 'rest_return': 2, 'other': 0}, 'simultaneous hover lifts': 92} branch={'order flip': {'handoff': 10, 'rest_return': 2, 'other': 0}, 'simultaneous hover lifts': 92} PASS
QA146 SIDE 05/5 release
QA146 IDENTITY 05/5 sweep frames=1262 mismatches=0 PASS
QA146 PINGPONG 05/5 sweep trades=0 PASS
QA146 IDENTITY 05/5 drag frames=758 mismatches=39 FAIL
QA146 PINGPONG 05/5 drag trades=0 PASS
QA146 SIDE 05/5 branch
QA146 IDENTITY 05/5 sweep frames=1262 mismatches=0 PASS
QA146 PINGPONG 05/5 sweep trades=0 PASS
QA146 IDENTITY 05/5 drag frames=758 mismatches=0 PASS
QA146 PINGPONG 05/5 drag trades=0 PASS
QA146 DETECTOR 05/5 release={'order flip': {'handoff': 22, 'rest_return': 6, 'other': 0}, 'simultaneous hover lifts': 180} branch={'order flip': {'handoff': 22, 'rest_return': 6, 'other': 0}, 'simultaneous hover lifts': 180} PASS
QA146 SIDE 07/7 release
QA146 IDENTITY 07/7 sweep frames=1346 mismatches=4 FAIL
QA146 PINGPONG 07/7 sweep trades=0 PASS
QA146 IDENTITY 07/7 drag frames=758 mismatches=39 FAIL
QA146 PINGPONG 07/7 drag trades=0 PASS
QA146 SIDE 07/7 branch
QA146 IDENTITY 07/7 sweep frames=1346 mismatches=0 PASS
QA146 PINGPONG 07/7 sweep trades=0 PASS
QA146 IDENTITY 07/7 drag frames=758 mismatches=0 PASS
QA146 PINGPONG 07/7 drag trades=0 PASS
QA146 DETECTOR 07/7 release={'order flip': {'handoff': 34, 'rest_return': 10, 'other': 0}, 'simultaneous hover lifts': 248} branch={'order flip': {'handoff': 34, 'rest_return': 10, 'other': 0}, 'simultaneous hover lifts': 248} PASS
QA146 SIDE 12/10 release
QA146 IDENTITY 12/10 sweep frames=1406 mismatches=12 FAIL
QA146 PINGPONG 12/10 sweep trades=0 PASS
QA146 IDENTITY 12/10 drag frames=758 mismatches=39 FAIL
QA146 PINGPONG 12/10 drag trades=0 PASS
QA146 SIDE 12/10 branch
QA146 IDENTITY 12/10 sweep frames=1406 mismatches=0 PASS
QA146 PINGPONG 12/10 sweep trades=0 PASS
QA146 IDENTITY 12/10 drag frames=758 mismatches=0 PASS
QA146 PINGPONG 12/10 drag trades=0 PASS
QA146 DETECTOR 12/10 release={'order flip': {'handoff': 52, 'rest_return': 16, 'other': 0}, 'simultaneous hover lifts': 336} branch={'order flip': {'handoff': 52, 'rest_return': 16, 'other': 0}, 'simultaneous hover lifts': 336} PASS
QA146 REDUCED 05/5 sweep frames=1262 PASS
QA146 PUBLIC EMPHASIS frames=8136 mismatches=0
```

### Still-pointer holds

[Hold traces and identity reports](captures/holds.fvt3gvwv/) · [Comparison log](captures/holds-optimized.log)

```text
FEL18 HAND 07/7 --hand dull_bolt,patch_up,whirlwind_slash,quick_stab,guarded_step,brace,sidestep_slash
QA146 SIDE holds release
QA146 HOLD 0-to-1-centre changes=0 settled_ms=0 PASS
QA146 HOLD 0-to-1-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 0-to-1-right_edge changes=0 settled_ms=0 FAIL
QA146 HOLD 0-to-1-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 1-to-2-centre changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-2-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-2-right_edge changes=0 settled_ms=0 FAIL
QA146 HOLD 1-to-2-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 2-to-3-centre changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-3-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-3-right_edge changes=0 settled_ms=0 FAIL
QA146 HOLD 2-to-3-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 3-to-4-centre changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-4-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-4-right_edge changes=0 settled_ms=0 FAIL
QA146 HOLD 3-to-4-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 4-to-5-centre changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-5-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-5-right_edge changes=0 settled_ms=0 FAIL
QA146 HOLD 4-to-5-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 5-to-6-centre changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-6-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-6-right_edge changes=0 settled_ms=0 FAIL
QA146 HOLD 5-to-6-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 6-to-5-centre changes=0 settled_ms=0 PASS
QA146 HOLD 6-to-5-left_edge changes=0 settled_ms=0 FAIL
QA146 HOLD 6-to-5-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 6-to-5-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 5-to-4-centre changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-4-left_edge changes=0 settled_ms=0 FAIL
QA146 HOLD 5-to-4-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-4-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 4-to-3-centre changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-3-left_edge changes=0 settled_ms=0 FAIL
QA146 HOLD 4-to-3-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-3-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 3-to-2-centre changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-2-left_edge changes=0 settled_ms=0 FAIL
QA146 HOLD 3-to-2-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-2-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 2-to-1-centre changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-1-left_edge changes=0 settled_ms=0 FAIL
QA146 HOLD 2-to-1-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-1-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 1-to-0-centre changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-0-left_edge changes=0 settled_ms=0 FAIL
QA146 HOLD 1-to-0-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-0-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD jump-0-to-4-right_edge changes=1 settled_ms=0 PASS
FEL18 HAND 07/7 --hand dull_bolt,patch_up,whirlwind_slash,quick_stab,guarded_step,brace,sidestep_slash
QA146 SIDE holds branch
QA146 HOLD 0-to-1-centre changes=0 settled_ms=0 PASS
QA146 HOLD 0-to-1-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 0-to-1-right_edge changes=1 settled_ms=0 PASS
QA146 HOLD 0-to-1-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 1-to-2-centre changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-2-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-2-right_edge changes=1 settled_ms=0 PASS
QA146 HOLD 1-to-2-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 2-to-3-centre changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-3-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-3-right_edge changes=1 settled_ms=0 PASS
QA146 HOLD 2-to-3-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 3-to-4-centre changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-4-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-4-right_edge changes=1 settled_ms=0 PASS
QA146 HOLD 3-to-4-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 4-to-5-centre changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-5-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-5-right_edge changes=1 settled_ms=0 PASS
QA146 HOLD 4-to-5-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 5-to-6-centre changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-6-left_edge changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-6-right_edge changes=1 settled_ms=0 PASS
QA146 HOLD 5-to-6-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 6-to-5-centre changes=0 settled_ms=0 PASS
QA146 HOLD 6-to-5-left_edge changes=1 settled_ms=0 PASS
QA146 HOLD 6-to-5-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 6-to-5-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 5-to-4-centre changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-4-left_edge changes=1 settled_ms=0 PASS
QA146 HOLD 5-to-4-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 5-to-4-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 4-to-3-centre changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-3-left_edge changes=1 settled_ms=0 PASS
QA146 HOLD 4-to-3-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 4-to-3-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 3-to-2-centre changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-2-left_edge changes=1 settled_ms=0 PASS
QA146 HOLD 3-to-2-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 3-to-2-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 2-to-1-centre changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-1-left_edge changes=1 settled_ms=0 PASS
QA146 HOLD 2-to-1-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 2-to-1-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD 1-to-0-centre changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-0-left_edge changes=1 settled_ms=0 PASS
QA146 HOLD 1-to-0-right_edge changes=0 settled_ms=0 PASS
QA146 HOLD 1-to-0-screen_bottom changes=1 settled_ms=0 PASS
QA146 HOLD jump-0-to-4-right_edge changes=1 settled_ms=0 PASS
QA146 HOLD SUMMARY cases=49 max_changes=1 latest_ms=0 failures=0
```

### Movie gesture rehearsal

[Headless movie witness and runner logs](captures/movie-smoke.wmi6na3t/) · [Comparison log](captures/movie-smoke-optimized.log)

```text
QA146 MOVIE SMOKE release clicked_drawn=patch_up played=dull_bolt
QA146 MOVIE SMOKE branch clicked_drawn=patch_up played=patch_up
```

### Ten-card sweep timing

Each run sampled 1,406 frames, in release/branch, branch/release and release/branch order. The `tween` phase is `hand_hover_tween_setup`. Branch fan layout calls fell from 832 to 616 per sweep. The 12/10 sweep before and after the setup optimization matched for per-frame poses and hover.

#### Before removing redundant setup

[Pair metrics and traces](captures/perf.9h8t3cth/) · [Comparison log](captures/perf-final-source.log)

```text
QA146 PERF tween pair=1 release=19.951 branch=21.967 spread=1.493 us/frame FAIL
QA146 PERF tween pair=2 release=19.622 branch=33.755 spread=1.493 us/frame FAIL
QA146 PERF tween pair=3 release=18.458 branch=20.427 spread=1.493 us/frame FAIL
QA146 PERF MEDIAN tween release=19.622 branch=21.967 us/frame
QA146 PERF layout pair=1 release=59.533 branch=54.135 spread=8.097 us/frame PASS
QA146 PERF layout pair=2 release=56.957 branch=76.528 spread=8.097 us/frame FAIL
QA146 PERF layout pair=3 release=51.435 branch=49.598 spread=8.097 us/frame PASS
QA146 PERF MEDIAN layout release=56.957 branch=54.135 us/frame
```

#### After removing redundant setup

[Pair metrics and traces](captures/perf.mhilzm_e/) · [Comparison log](captures/perf-optimized.log)

```text
QA146 PERF tween pair=1 release=41.274 branch=47.269 spread=13.232 us/frame PASS
QA146 PERF tween pair=2 release=36.020 branch=181.850 spread=13.232 us/frame FAIL
QA146 PERF tween pair=3 release=28.042 branch=23.363 spread=13.232 us/frame PASS
QA146 PERF MEDIAN tween release=36.020 branch=47.269 us/frame
QA146 PERF layout pair=1 release=121.989 branch=108.375 spread=44.506 us/frame PASS
QA146 PERF layout pair=2 release=113.300 branch=478.634 spread=44.506 us/frame FAIL
QA146 PERF layout pair=3 release=77.482 branch=49.986 spread=44.506 us/frame PASS
QA146 PERF MEDIAN layout release=113.300 branch=108.375 us/frame
```

In the optimized run, branch pair 2 took several times longer than either other branch sample with the same 616 layout calls and 168 setup calls. The test retains this failed pair and records a separate repeat.

#### Repeat on the optimized branch

All six phase comparisons stayed within the observed release spread on the repeat. Median fan layout time fell from 96.164 to 84.501 µs per frame. Median hover setup rose from 31.825 to 38.582 µs per frame. The paired wall-time samples varied across runs.

[Pair metrics and traces](captures/perf.8sxkdenr/) · [Comparison log](captures/perf-optimized-repeat.log)

```text
QA146 PERF tween pair=1 release=42.046 branch=39.040 spread=18.339 us/frame PASS
QA146 PERF tween pair=2 release=31.825 branch=38.582 spread=18.339 us/frame PASS
QA146 PERF tween pair=3 release=23.706 branch=23.391 spread=18.339 us/frame PASS
QA146 PERF MEDIAN tween release=31.825 branch=38.582 us/frame
QA146 PERF layout pair=1 release=118.057 branch=84.501 spread=48.265 us/frame PASS
QA146 PERF layout pair=2 release=96.164 branch=90.465 spread=48.265 us/frame PASS
QA146 PERF layout pair=3 release=69.792 branch=48.467 spread=48.265 us/frame PASS
QA146 PERF MEDIAN layout release=96.164 branch=84.501 us/frame
```
