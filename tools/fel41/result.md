# fel-41 plate visibility proof

Worktree `codex/fel-41` is based on release `a03df82c79e215738bf29750e180bf410f51743f`. The changes are uncommitted.

## Decisions

| Decision | Implementation | Proof |
| --- | --- | --- |
| 1. Preserve the aim at confirmation | [board_plate_visibility.gd:50](../../scripts/board_plate_visibility.gd#L50) snapshots the last published aim keys for visible actors. The card hook is `_play_player_card` [run_scene.gd:22983](../../scripts/run_scene.gd#L22983). The walk hook is `_commit_player_movement` [run_scene.gd:22903](../../scripts/run_scene.gd#L22903). | `FEL41 PLATES` reports zero fading frames on the branch. `fade_in` starts at 0.139 and reaches 1.0. Pointer board signals, drag release, number-key input, and controller accept exercise the production routes. The HUD button test covers P and the number-key guards. |
| 2. Release when input returns | `_adopt_hero_card` [run_scene.gd:23134](../../scripts/run_scene.gd#L23134) and `_adopt_hero_movement` [run_scene.gd:22955](../../scripts/run_scene.gd#L22955) release the commitment. [board_plate_visibility.gd:60](../../scripts/board_plate_visibility.gd#L60) applies the existing change hold as a floor. Its refresh drops dead or departed actors at [board_plate_visibility.gd:140](../../scripts/board_plate_visibility.gd#L140). | `FEL41 PLATES` reports 1.200 s for each nonempty release. The probe checks the actual timer against the larger of the previous timer and `CHANGE_HOLD`. Frames retain the full timer when a damage ghost lasts longer. `FEL41 CLEAR combat_end=PASS` covers lethal playback. |
| 3. Keep inspection independent | [board_plate_visibility.gd:138](../../scripts/board_plate_visibility.gd#L138) computes inspection from existing sources. The commitment enters the target expression at [board_plate_visibility.gd:145](../../scripts/board_plate_visibility.gd#L145). | Each nonempty `FEL41 PLATES` case checks that committed keys never count as inspected during playback. |
| 4. Draw the live plate | [board_plate_visibility.gd:145](../../scripts/board_plate_visibility.gd#L145) changes the visibility target. The preview writers at [run_scene.gd:18157](../../scripts/run_scene.gd#L18157) and [run_scene.gd:27524](../../scripts/run_scene.gd#L27524) retain their existing inputs. | The probe checks the committed Block, buff, HP loss, or destination at handoff [plates.gd:274](plates.gd#L274). The headless health-ghost and boss health preview checks pass. |
| 5. Use the same rule across actors and settings | [board_plate_visibility.gd:54](../../scripts/board_plate_visibility.gd#L54) uses the board's existing actor roster, including terrain with Health. The clock and settings use the existing paths. | `FEL41 PLATES` covers hero, enemy, two-target aimed AoE, reduced motion and Always. The roster path is common to summons, illusions and terrain. |
| 6. Clear on interrupted and completed actions | [run_scene.gd:22812](../../scripts/run_scene.gd#L22812) clears during abandonment and exit. [run_scene.gd:23039](../../scripts/run_scene.gd#L23039) and [run_scene.gd:25629](../../scripts/run_scene.gd#L25629) cover interrupted card playback. [run_scene.gd:15625](../../scripts/run_scene.gd#L15625) clears for victory presentation. [board_plate_visibility.gd:69](../../scripts/board_plate_visibility.gd#L69) resets on board scope changes. Undo and reselect run after the input handoff has already released the keys. | `FEL41 CLEAR undo=PASS abort=PASS reselect=PASS combat_end=PASS exit=PASS` and `FEL41 ROOM_CHANGE PASS`. Reselect runs while the prior hero playback still owns trailing visuals. |
| 7. Reveal no extra plates | [board_plate_visibility.gd:50](../../scripts/board_plate_visibility.gd#L50) intersects the published aim with the visible roster. [plates.gd:295](plates.gd#L295) compares outside-aim target and alpha transitions to the release trace within one presentation frame. | `FEL41 NO_NEW_PLATES cases=14 PASS`. Plain walk and Whirlwind Slash publish empty aim sets in these fixtures on both versions. Nail Bomb supplies a two-key aimed AoE case. |

## Chosen defaults

The probe uses the inspection fixture's seed `7262026` with a Crawler at 6:4 for neutral cases and Quick Stab and Brace as spare cards. The free destination is 4:3. Nail Bomb centers on 5:5. Undo uses clear Umbra and the first reversible cardinal neighbor in up, left, down, right order. The combat-end case gives the Crawler 1 HP.

Headless sampling runs at 60 fps with one frame of tolerance and 0.00001 alpha sampling precision. Fixture readiness and action handoff have 15 s and 20 s watchdogs. Optional native capture samples the settled aim, playback after the existing `FADE_OUT` interval, and input handoff. These are probe-only values.

## Headless results

Per-frame traces include every board plate's alpha, target, hold and inspection state. Logs and traces are local.

- [Implementation log](/private/tmp/labyrinth_codex/fel41-implementation-final.log) and [implementation trace](/private/tmp/labyrinth_codex/fel41-implementation-final.json)
- [Release log](/private/tmp/labyrinth_codex/fel41-release-cel.log) and [release trace](/private/tmp/labyrinth_codex/fel41-release-cel.json)

### Release at a03df82c7

```text
FEL41 PLATES case=brace keys=1 confirm_alpha=1.000 min_alpha_until_release=0.000 faded_frames=24 release_hold_s=0.900 FAIL
FEL41 PLATES case=whetstone keys=1 confirm_alpha=1.000 min_alpha_until_release=0.000 faded_frames=24 release_hold_s=0.900 FAIL
FEL41 PLATES case=quick_stab keys=1 confirm_alpha=1.000 min_alpha_until_release=0.000 faded_frames=12 release_hold_s=1.200 FAIL
FEL41 PLATES case=pale_spark keys=1 confirm_alpha=1.000 min_alpha_until_release=0.000 faded_frames=12 release_hold_s=1.200 FAIL
FEL41 PLATES case=whirlwind_slash keys=0 confirm_alpha=0.000 min_alpha_until_release=0.000 faded_frames=0 release_hold_s=0.000 PASS
FEL41 PLATES case=shadow_step keys=1 confirm_alpha=1.000 min_alpha_until_release=0.000 faded_frames=12 release_hold_s=0.000 FAIL
FEL41 PLATES case=walk keys=0 confirm_alpha=0.000 min_alpha_until_release=0.000 faded_frames=0 release_hold_s=0.000 PASS
FEL41 PLATES case=keyboard keys=1 confirm_alpha=1.000 min_alpha_until_release=0.000 faded_frames=24 release_hold_s=0.900 FAIL
FEL41 PLATES case=controller keys=1 confirm_alpha=1.000 min_alpha_until_release=0.000 faded_frames=24 release_hold_s=0.900 FAIL
FEL41 PLATES case=drag keys=1 confirm_alpha=1.000 min_alpha_until_release=0.000 faded_frames=12 release_hold_s=1.200 FAIL
FEL41 PLATES case=reduced_motion keys=1 confirm_alpha=1.000 min_alpha_until_release=0.000 faded_frames=12 release_hold_s=1.200 FAIL
FEL41 PLATES case=fade_in keys=1 confirm_alpha=0.139 min_alpha_until_release=0.000 faded_frames=14 release_hold_s=0.900 FAIL
FEL41 PLATES case=always keys=1 confirm_alpha=1.000 min_alpha_until_release=1.000 faded_frames=0 release_hold_s=1.200 PASS
FEL41 PLATES case=aimed_aoe keys=2 confirm_alpha=1.000 min_alpha_until_release=0.000 faded_frames=12 release_hold_s=1.200 FAIL
FEL41 FAIL cases=14
```

### Implementation

```text
FEL41 PLATES case=brace keys=1 confirm_alpha=1.000 min_alpha_until_release=1.000 faded_frames=0 release_hold_s=1.200 PASS
FEL41 PLATES case=whetstone keys=1 confirm_alpha=1.000 min_alpha_until_release=1.000 faded_frames=0 release_hold_s=1.200 PASS
FEL41 PLATES case=quick_stab keys=1 confirm_alpha=1.000 min_alpha_until_release=1.000 faded_frames=0 release_hold_s=1.200 PASS
FEL41 PLATES case=pale_spark keys=1 confirm_alpha=1.000 min_alpha_until_release=1.000 faded_frames=0 release_hold_s=1.200 PASS
FEL41 PLATES case=whirlwind_slash keys=0 confirm_alpha=0.000 min_alpha_until_release=0.000 faded_frames=0 release_hold_s=0.000 PASS
FEL41 PLATES case=shadow_step keys=1 confirm_alpha=1.000 min_alpha_until_release=1.000 faded_frames=0 release_hold_s=1.200 PASS
FEL41 PLATES case=walk keys=0 confirm_alpha=0.000 min_alpha_until_release=0.000 faded_frames=0 release_hold_s=0.000 PASS
FEL41 PLATES case=keyboard keys=1 confirm_alpha=1.000 min_alpha_until_release=1.000 faded_frames=0 release_hold_s=1.200 PASS
FEL41 PLATES case=controller keys=1 confirm_alpha=1.000 min_alpha_until_release=1.000 faded_frames=0 release_hold_s=1.200 PASS
FEL41 PLATES case=drag keys=1 confirm_alpha=1.000 min_alpha_until_release=1.000 faded_frames=0 release_hold_s=1.200 PASS
FEL41 PLATES case=reduced_motion keys=1 confirm_alpha=1.000 min_alpha_until_release=1.000 faded_frames=0 release_hold_s=1.200 PASS
FEL41 PLATES case=fade_in keys=1 confirm_alpha=0.139 min_alpha_until_release=0.139 faded_frames=0 release_hold_s=1.200 PASS
FEL41 PLATES case=always keys=1 confirm_alpha=1.000 min_alpha_until_release=1.000 faded_frames=0 release_hold_s=1.200 PASS
FEL41 PLATES case=aimed_aoe keys=2 confirm_alpha=1.000 min_alpha_until_release=1.000 faded_frames=0 release_hold_s=1.200 PASS
FEL41 NO_NEW_PLATES cases=14 PASS
FEL41 CLEAR undo=PASS abort=PASS reselect=PASS combat_end=PASS exit=PASS
FEL41 ROOM_CHANGE PASS
FEL41 PASS cases=14
```

### Focused checks

| Command target | Observed result |
| --- | --- |
| `tests/board_status_plates_test.gd` | `BOARD STATUS PLATES TEST RESULT: PASS (28624 assertions; 0 failures)` |
| `tests/health_ghost_probe.gd -- --verify-only` | `HEALTH GHOST PROBE HEADLESS SEMANTICS: PASS` |
| `tests/boss_health_preview_test.gd` | `BOSS HEALTH PREVIEW TEST: PASS (0 failures)` |
| `tests/movement_undo_test.gd` | `MOVEMENT UNDO RESULT: 0 failures` |
| `tests/combat_hud_buttons_test.gd` | `COMBAT HUD BUTTONS TEST: PASS` |
| `tests/card_draw_hand_flow_test.gd` | `CARD DRAW HAND FLOW TEST RESULT: PASS` |
| `tests/suites/full_scene_card_drag_program.gd` | `MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253` and `TEST RESULT: PASS` |
| `tests/card_buff_playback_test.gd` | `CARD BUFF PLAYBACK TEST RESULT: FAIL (181 checks, 29 failures)` on both the branch and release. The detached test calls `_animate_player_action_step` with a null `action_banner`. |
| `python3 tests/test_ui_identity_lint.py` | `Ran 25 tests in 6.007s` and `OK` |
| `python3 tests/test_rules_text_lint.py` | `PASS: Rules text lint (16 existing hits)` |
| `python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir /private/tmp/labyrinth_codex/fel41-python` | `INPUT GROUP default: always run`, `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 31.037s`, and `OK` |

Godot targets ran through `python3 tools/godot_task_runner.py --task-id fel-41 --stream -- godot --headless --path . --script <target>`. The matching card-buff failure is in the [branch log](/private/tmp/labyrinth_codex/fel41-card-play.log) and [release log](/private/tmp/labyrinth_codex/fel41-card-play-release.log). The Python default group completed despite a sandbox denial writing its learned timing cache under the shared Git directory.

### Reproduce the headless comparison

The release command's expected exit is 1 because it reproduces the blink. The staging helper reads the pinned release and writes a fresh proof project under ignored `output/fel41`.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-41 &&
release_project="$(python3 tools/fel41/release_project.py)" &&
FEL41_BASELINE=1 LABYRINTH_CEL_LOOK=all FEL41_TRACE="$PWD/output/fel41/release.json" \
  python3 tools/godot_task_runner.py --task-id fel-41 --stream -- godot \
  --headless --path "$release_project" --fixed-fps 60 --script tools/fel41/plates.gd
```

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-41 &&
LABYRINTH_CEL_LOOK=all FEL41_RELEASE_TRACE="$PWD/output/fel41/release.json" \
  FEL41_TRACE="$PWD/output/fel41/implementation.json" \
  python3 tools/godot_task_runner.py --task-id fel-41 --stream -- godot \
  --headless --path . --fixed-fps 60 --script tools/fel41/plates.gd
```

## Proof for the design owner

Native captures are pending. This command writes twelve 1920×1080 PNGs at 100% UI scale, the frame trace, and the validation manifest to a fresh `output/fel41/native-*` directory.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-41 &&
mkdir -p output/fel41 &&
proof_dir="$(mktemp -d "$PWD/output/fel41/native-XXXXXX")" &&
LABYRINTH_CEL_LOOK=all FEL41_CAPTURE_DIR="$proof_dir" FEL41_TRACE="$proof_dir/frames.json" \
  python3 tools/visual_probe_runner.py tools/fel41/plates.gd --task-id fel-41 \
  --no-headless --display-driver macos --audio-driver Dummy \
  --rendering-method mobile --rendering-driver metal --timeout 120 \
  --expect-size 1920x1080 --proof-contract tools/fel41/proof_contract.json \
  --result-manifest "$proof_dir/manifest.json"
```

## Open issues

- The card-buff playback regression above reproduces on the pinned release. The plate probe uses a mounted RunScene and confirms Brace and Whetstone through their normal paths.
- Godot's sandboxed macOS certificate lookup emits `ret != noErr`. The cleanup probe also reports ObjectDB and renderer resource diagnostics at process exit. See the implementation log for exact diagnostics.
- Native renderer inspection is pending with the design owner.
- No `TODO_DESIGN` placeholders were needed.
