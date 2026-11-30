# fel-53 proof

The round-0 preferred overlap is 0.20 at every hand size. Round 1 keeps that resting pose and limits hover and focus to the same HUD columns used by the resting fit. Each side keeps a common horizontal correction. The outer raised card moves inward when needed, and its inner neighbours take the same correction subject to the opposite column. The existing scale, lift, z order and animation still supply the pose.

## Proof for the design owner

The round-3 strip starts a mouse drag on the first card of the seven-card combat hand. `--drag-chain 1` moves the held pointer into board targeting one render after pickup and writes `drag_chain_1_00.png` through `drag_chain_1_07.png`. The three runs use the same capture script and combat fixture. Use an existing detached checkout at `5aca0aeb5` or create one with the command below. The fixture preparation command follows this block.

```sh
fel53_branch=/Users/borgerding/workspace/Labyrinth.worktrees/fel-53
fel53_release=/Users/borgerding/workspace/Labyrinth.worktrees/release
fel53_proof=/private/tmp/labyrinth_codex/fel-53
fel53_r2="$fel53_proof/round-2"
git -C "$fel53_branch" worktree add --detach "$fel53_r2" 5aca0aeb5

fel53_native_chain() (
    cd "$1" || exit
    LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py "$fel53_branch/tools/fel53/capture.gd" --task-id fel-53 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 --min-images 8 --result-manifest "$fel53_proof/r3-chain-native-$2.json" -- --fixtures "$fel53_proof" --biome tharokh --drag-chain 1 --output "$fel53_proof/r3-chain-native-$2"
)
fel53_native_chain "$fel53_release" release
fel53_native_chain "$fel53_r2" round-2
fel53_native_chain "$fel53_branch" round-3
```

These commands use the same verified combat save for both captures. Low Sweep's card ID is `hamstring_shot`. Quick Stab is the eighth card. Use fresh output directories and manifests for a second capture pass.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-53 && mkdir -p /private/tmp/labyrinth_codex/fel-53 && python3 tools/inspection_fixture.py --task-id fel-53 --run-id fel-53-normal --manifest /private/tmp/labyrinth_codex/fel-53/normal.json --scenario combat --seed 91 --biome tharokh --enemy-types cinder_ooze,ember_tick,ember_tick,craghide,stoneback_mite --enemy-positions 2:2,4:2,5:3,2:4,5:5 --player-position 3:5 --hand bloody_lunge,sidestep_slash,waning_pulse,guarded_step,buffet,shadow_step,hamstring_shot,quick_stab > /private/tmp/labyrinth_codex/fel-53/normal-fixture.log 2>&1
```

Release capture at `4936e0cae`.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/release && LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py /Users/borgerding/workspace/Labyrinth.worktrees/fel-53/tools/fel53/capture.gd --task-id fel-53 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 --proof-contract /Users/borgerding/workspace/Labyrinth.worktrees/fel-53/tools/fel53/capture_contract.json --result-manifest /private/tmp/labyrinth_codex/fel-53/r2-native-release.json -- --fixtures /private/tmp/labyrinth_codex/fel-53 --biome tharokh --output /private/tmp/labyrinth_codex/fel-53/r2-native-release
```

Branch capture.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-53 && LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py tools/fel53/capture.gd --task-id fel-53 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 --proof-contract tools/fel53/capture_contract.json --result-manifest /private/tmp/labyrinth_codex/fel-53/r2-native-branch.json -- --fixtures /private/tmp/labyrinth_codex/fel-53 --biome tharokh --output /private/tmp/labyrinth_codex/fel-53/r2-native-branch
```

Both commands expect `rest_5.png`, `rest_6.png`, `rest_7.png`, `rest_8.png`, `hover_7_first.png`, `hover_7_middle.png`, and `hover_7_last.png` in their respective output directories. The headless dry runs exercise the saved combat, the named hands and all three pointer-driven emphasis states. PNG creation requires the owner's window server.

For the drag-start strip, pass a zero-based card index from 0 to 6. The example uses index 0, the review case. The mouse press starts the real drag and the probe writes one PNG per render, from `drag_start_0_00.png` through `drag_start_0_05.png`.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-53 && LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py tools/fel53/capture.gd --task-id fel-53 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 --min-images 6 --result-manifest /private/tmp/labyrinth_codex/fel-53/r2-native-drag-0.json -- --fixtures /private/tmp/labyrinth_codex/fel-53 --biome tharokh --drag-start 0 --output /private/tmp/labyrinth_codex/fel-53/r2-native-drag-0
```

The rest/hover and drag modes both passed their headless dry runs. The native round-2 strip remains to be captured. The existing native focus and material probes can also run through the visual runner.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-53 && python3 tools/visual_probe_runner.py tests/hand_card_focus_probe.gd --task-id fel-53 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-53 && python3 tools/visual_probe_runner.py tests/premium_card_material_probe.gd --task-id fel-53 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080
```

## Round 3 acceptance

The HUD handoff starts from each surviving slot's last drawn horizontal center. A refit replaces that origin, and the ordinary spread or reflow supplies the other pose components. The drag source keeps its round-1 path. Reduced Motion clears the HUD handoff and snaps the pending spread on the next layout.

The chain probe uses the review's live seven-card encounter and exercises it with 6, 7 and 8 cards. It samples at fixed 60 FPS across five sequences and five tick spacings. The resize widens the 1920×1080 viewport to 2000×1080. The scorer checks horizontal travel against the cubic step for each surviving card. An added card has no prior drawn pose. The source comparison measures all four corners of the proxy before targeting and of the restored slot afterward. The probe also checks that processing has stopped after every chain.

```text
FEL53 CHAIN cards=7 seq=fit k=1 first_frame_jump=38.31->0.00 max_step_over_ease=38.31->0.00
FEL53 SOURCE_SLOT k=1 max_diff_vs_r1=0.00
FEL53 SOURCE_SLOT k=2 max_diff_vs_r1=0.00
FEL53 SOURCE_SLOT k=3 max_diff_vs_r1=0.00
FEL53 REDUCED mid_handoff_offset=0.00 process_after=false
FEL53 CHAIN CHECK cases=75 PASS
```

The largest excess in the 75 round-3 cases was under 0.002 px. All first-frame jumps rounded to 0.00 px. [Full chain comparison](/private/tmp/labyrinth_codex/fel-53/r3-chain-comparison.log)

The reference reports use the same probe with runtime files from round 2 (`5aca0aeb5`) and round 1 (`4bbf9b4ec`). The round-1 reference uses `--source-only`.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-53
fel53_proof=/private/tmp/labyrinth_codex/fel-53
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id fel-53 --stream -- godot --headless --fixed-fps 60 --path . --script tools/fel53/chain_probe.gd -- --report "$fel53_proof/r3-chain.json" --compare "$fel53_proof/r3-r2.json" --source-reference "$fel53_proof/r3-r1-source.json"
cmp "$fel53_proof/r2-hover.json" "$fel53_proof/r3-hover.json"
```

| Entry point | Observed result |
| --- | --- |
| `tools/fel53/handoff_probe.gd` | `FEL53 HANDOFF cases=13 dock_homes=32 PASS`. All 13 initial jumps were 0.00 px. Peak steps stayed at or below release. All 12 deal-to-empty dock checks passed. |
| `tools/fel53/measure.gd` | `FEL53 MEASURE 1920x1080 rest=24 PASS`. The report is byte-identical to round 2, including all 208 hover and focus cases and five `HOVER_SMALL identical=PASS` results. |
| `tests/card_draw_hand_flow_test.gd` | `CARD DRAW HAND FLOW TEST RESULT: PASS` |
| `tests/suites/full_scene_card_drag_program.gd` | `MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253`, `TEST RESULT: PASS` |
| `python3 tests/test_ui_identity_lint.py` | `Ran 25 tests in 4.945s`, `OK` |
| `python3 tools/qa105/typed_array_scan.py --base 4936e0cae` | `TYPED ARRAY SCAN: 8 scripts; 0 new; 6 pre-existing` |
| `capture.gd --drag-chain 1 --dry-run` | `FEL53 CAPTURE DRY RUN states=8 PASS` on release, round 2 and round 3 |
| `capture.gd --dry-run` and `capture.gd --drag-start 0 --dry-run` | `FEL53 CAPTURE DRY RUN states=7 PASS` and `FEL53 CAPTURE DRY RUN states=6 PASS` on round 3 |

The live focus check returned `FEL53 FOCUS_SYNC switch_to_pointer=false switch_to_controller=true empty_hand=false pass_first_locked_frame=false`. The rerun reproduced all 32 dock homes. [Drag, focus and dock trace](/private/tmp/labyrinth_codex/fel-53/r3-handoff.log) [Desktop geometry trace](/private/tmp/labyrinth_codex/fel-53/r3-hover.log)

## Round 2 acceptance

- **Drag handoff.** The existing spread and HUD correction share the last drawn origin at the instant fit ownership changes. The extra horizontal offset uses the existing 0.12-second spread ease. Card aim and movement aim also measured 0.00 px on the horizontal handoff frame.
- **Drag proof.** All 12 starts and the cancellation rounded to 0.00 px on the first frame. The round-1 first-card mouse jump reproduced at 55.57 px and is gone. The peak over the full gesture was at or below the release run for every case. The mouse starts measured up to 4.89 px per frame, controller starts matched release at 21.69 px, and mouse cancellation went from 20.24 to 3.15 px. The probe samples each non-dragged card's center in screen pixels. The controller cases enter real controller focus and invoke the same drag-start handler for comparison. [All 13 release-to-branch traces](/private/tmp/labyrinth_codex/fel-53/r2-handoff.log)
- **Lifecycle.** `FEL53 FOCUS_SYNC switch_to_pointer=false switch_to_controller=true empty_hand=false pass_first_locked_frame=false`. The fan asks the RunScene for the live focus state.
- **Dock.** All 32 deal homes were measured in real combat. The drawn normal six-card meter and Pass homes were x=24.00 and x=1638.00 on both builds. The underlying hand-relative anchor reproduced **73.65 → 32.00 px**, with envelope width **1198.70 → 1282.00 px**. The shown Objective owns the drawn meter x in that fixture. Every 6-, 7-, and 8-card deal held the same four dock rects down to zero cards in all four HUDs. [All 32 DOCK_HOME lines and 12 stillness checks](/private/tmp/labyrinth_codex/fel-53/r2-handoff.log)
- **Unchanged geometry.** All 24 desktop REST rows, all 208 hover/focus rows, and the small-hand and dock geometry match the saved round-1 data exactly. The Deck rest report also matches. All five `FEL53 HOVER_SMALL` checks still report `identical=PASS`. [Desktop REST and HOVER traces](/private/tmp/labyrinth_codex/fel-53/r2-hover.log)

Round-2 headless commands use the existing fixture directory. `r2-release.json` comes from the same handoff probe with the three release production files temporarily restored in the task worktree.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-53 && LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id fel-53 --stream -- godot --headless --fixed-fps 60 --path . --script tools/fel53/handoff_probe.gd -- --fixtures /private/tmp/labyrinth_codex/fel-53 --report /private/tmp/labyrinth_codex/fel-53/r2-handoff.json --compare /private/tmp/labyrinth_codex/fel-53/r2-release.json
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-53 && LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id fel-53 --stream -- godot --headless --fixed-fps 60 --path . --script tools/fel53/measure.gd -- --fixtures /private/tmp/labyrinth_codex/fel-53 --report /private/tmp/labyrinth_codex/fel-53/r2-hover.json --compare /private/tmp/labyrinth_codex/fel-53/r1-release.json --round-zero /private/tmp/labyrinth_codex/fel-53/r1-branch-final.json
```

### Round 2 focused checks

| Entry point | Observed result |
| --- | --- |
| `tools/fel53/handoff_probe.gd` | `FEL53 HANDOFF cases=13 dock_homes=32 PASS` |
| `tools/fel53/measure.gd` | `FEL53 MEASURE 1920x1080 rest=24 PASS`, `FEL53 DOCK hand 7->0 still=PASS` |
| `tools/fel53/measure.gd --deck` | `FEL53 MEASURE 1280x800 rest=4 PASS` |
| `tests/card_draw_hand_flow_test.gd` | `CARD DRAW HAND FLOW TEST RESULT: PASS` |
| `tests/suites/full_scene_card_drag_program.gd` | `MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253`, `TEST RESULT: PASS` |
| `python3 tests/test_ui_identity_lint.py` | `Ran 25 tests in 4.563s`, `OK` |
| `python3 tools/qa105/typed_array_scan.py --base 4936e0cae` | `TYPED ARRAY SCAN: 7 scripts; 0 new; 6 pre-existing` |
| Same typed-array scan with `--ref HEAD` | `TYPED ARRAY SCAN: 6 scripts; 6 new; 6 pre-existing` on the existing round-1 commit, `4bbf9b4ec`. Re-run against HEAD after the owner commits the round-2 patch. |
| Standard capture dry run | `FEL53 CAPTURE DRY RUN states=7 PASS` on release and branch |
| Drag capture dry run | `FEL53 CAPTURE DRY RUN states=6 PASS` for branch indices 0, 3, and 6 and release index 0 |

The drag proof uses the existing normal encounter and 60 fixed FPS. The strip moves the synthetic pointer by twice the existing drag threshold. No design placeholders or new tuning values were needed. The patch is uncommitted.

## Round 1 headless geometry

The probe uses the same verified `RunScene` saves from round 0. The four HUDs are the seed-91 normal encounter, Earth Warband with **Defeat the Thornmother**, Craghide with the battlefield rule, and Vyraketh with the boss bar. Measurements use a 1920×1080 window at 100% UI scale and fixed 60 FPS. Steam Deck rest is a separate 1280×800 measurement at 100% UI scale.

The probe samples every frame of entry and card-to-card motion for 208 mouse and controller cases. Each line shows the smallest horizontal clearance from either HUD edge across the transition and the signed settled shift of the outer neighbour on each side. Zero shift means there is no neighbour on that side or the neighbour stayed at rest. The probe measures painted frame and Time watch bounds, including the watch shadow. It checks the original 24 resting rows against the round-0 JSON and the normal-fight small-hand transforms at every index against release `4936e0cae`. The dock probe compares all four rects throughout the seven-to-zero shrink.

The release data was captured in the task worktree with the three release production scripts temporarily restored for the measurement. The branch comparison uses `r1-release.json` and the saved round-0 `desktop-branch.json`. The logs and JSON are in `/private/tmp/labyrinth_codex/fel-53/`.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-53 && LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id fel-53 --stream -- godot --headless --fixed-fps 60 --path . --script tools/fel53/measure.gd -- --fixtures /private/tmp/labyrinth_codex/fel-53 --report /private/tmp/labyrinth_codex/fel-53/r1-branch-final.json --compare /private/tmp/labyrinth_codex/fel-53/r1-release.json --round-zero /private/tmp/labyrinth_codex/fel-53/desktop-branch.json
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-53 && LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id fel-53 --stream -- godot --headless --fixed-fps 60 --path . --script tools/fel53/measure.gd -- --deck --fixtures /private/tmp/labyrinth_codex/fel-53 --report /private/tmp/labyrinth_codex/fel-53/r1-deck-final.json --compare /private/tmp/labyrinth_codex/fel-53/deck-release.json --round-zero /private/tmp/labyrinth_codex/fel-53/deck-branch.json
```

## Round 1 acceptance

1. All 208 hover and focus cases have `overlaps_hud=0` and at least 16 px of clearance on each side. The narrowest gap rounded to 17.00 px. The Time watch and the ready-wave expansion are included.
2. The existing neighbour shift runs through the same animation and is capped independently on each side. The measured `shift_left` and `shift_right` values for every index are in [r1-branch-final.log](/private/tmp/labyrinth_codex/fel-53/r1-branch-final.log).
3. The leftmost and rightmost raised cards translate inward when needed. The inner group can follow within the opposite HUD limit. The card's scale, rotation, lift, and z order use the existing emphasis pose. A card already raised during a ready wave retains clearance when its own rect changes.
4. All five normal-fight `FEL53 HOVER_SMALL` comparisons matched release. A five-card controller focus in the wide Objective fixture already crossed the Objective edge in release by 17.57 px at its tightest point. That fixture now clamps to preserve clearance. All 24 desktop rest rows and four Deck rest rows match round 0. The normal seven-card rest stride remains 166.40 px with zero covered rules cards.
5. `FEL53 DOCK hand 7->0 still=PASS`. The original aiming, drag and action-slide code paths supply the poses for those states. The focused hand-flow check passes the seven-card controller clearance assertion that failed in round 0.

| HUD | Mouse minimum left / right | Controller minimum left / right |
| --- | --- | --- |
| Normal | 17.00 / 23.96 px | 35.43 / 138.45 px |
| Objective | 17.00 / 23.96 px | 17.00 / 23.96 px |
| Guardian | 17.00 / 23.96 px | 17.00 / 23.96 px |
| Dragon | 17.00 / 23.96 px | 17.00 / 23.96 px |

## Round 1 focused checks

All Godot runs used the task runner. The headless capture commands on both builds emitted `FEL53 CAPTURE DRY RUN states=7 PASS`.

| Entry point | Observed result |
| --- | --- |
| `tools/fel53/measure.gd` desktop | `FEL53 MEASURE 1920x1080 rest=24 PASS` |
| `tools/fel53/measure.gd --deck` | `FEL53 MEASURE 1280x800 rest=4 PASS` |
| Ready wave while card 0 is hovered | `FEL53 READY_WAVE count=7 index=0 left_clear=17.00 right_clear=25.04 PASS` |
| `tests/card_draw_hand_flow_test.gd` | `HUD REVIEW SHRINKING FAN: held=1372.00 widest=1372.00 stable=true draw_cap=9`, `CARD DRAW HAND FLOW TEST RESULT: PASS` |
| `tests/resting_hand_budget_probe.gd` | `RESTING HAND BUDGET PASS: 48/48 states (after, 1920x1080, 100%)` |
| `tests/resting_hand_budget_probe.gd --deck` | `RESTING HAND BUDGET PASS: 48/48 states (after, 1280x800, 115%)` |
| `tests/resting_hand_budget_probe.gd --overlap` | `HAND OVERLAP PASS: 24/24 hands at 1920x1080, 100%` |
| `tests/resting_hand_budget_probe.gd --deal-cost` | `SIX-CARD DEAL PASS: all six proxies landed` |
| `tests/resting_hand_budget_probe.gd --deck --interaction` | `HAND INTERACTION PASS: 2/2 encounters at 1280x800, 115%` |
| `tests/suites/full_scene_choices_program.gd` | `MAIN DOMAIN ASSERTIONS full_scene_choices_program: 774`, `TEST RESULT: PASS` |
| `tests/suites/full_scene_card_drag_program.gd` | `MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253`, `TEST RESULT: PASS` |
| `tests/suites/full_scene_empower_feedback_program.gd` | `MAIN DOMAIN ASSERTIONS full_scene_empower_feedback_program: 173`, `TEST RESULT: PASS` |
| `tests/guided_combat_tutorial_integration_test.gd` | `GUIDED COMBAT TUTORIAL INTEGRATION TEST: PASS` |
| `tests/card_legibility_test.gd --fixed-contexts` | `CARD LEGIBILITY TEST RESULT: PASS (3 definitions, 7 contexts, 21 samples, 294 checks, 0 failures)` |
| `python3 tests/test_ui_identity_lint.py` | `Ran 25 tests in 5.106s`, `OK` |
| `python3 tests/test_rules_text_lint.py` | `PASS: Rules text lint (16 existing hits)` |

### Release-baseline headless failures

| Entry point | Observed result |
| --- | --- |
| `tests/resting_hand_budget_probe.gd --deck --reflow` | `RESTING HAND REFLOW FAIL: staged draw, close slide, edge hover, HUD changes, and resize during aim/drag`. Same five assertion messages as release. |
| `tests/combat_hand_flanks_probe.gd` | `ERROR: normal pass/meter proof should build all dock controls` |
| `tests/steam_deck_compat_probe.gd` | `ERROR: Focused controller hand hand [P: (274.0, 583.448), S: (955.0, 347.104)] must stay clear of PassPreviewChip [P: (1221.0, 729.0), S: (270.0, 100.0)]` |
| `tests/card_draw_hand_flow_probe.gd` | `ERROR: Start should uncover the combat room` and the same seven opening-hand and objective-reveal assertions as release. |
| `tests/player_movement_visual_probe.gd` | Same movement-count and controller-cancel assertions as release, followed by `error: command timed out after 60 seconds.` The 60-second cap bounds the known headless wait. |

## Round 1 chosen defaults

- The headless sweep uses zero-based card indices. The controller fixture uses the Xbox input family. Capture motions enter the actual pointer path at the first, middle, and last cards' resting centers.
- The ready-wave proof samples 25 frames at fixed 60 FPS. The existing settle floor and cap are 16 and 180 frames.
- The extra capture regions cover the left and right cards. They use the existing luma thresholds.

No production design values or TODO placeholders were added. Changes are uncommitted.
