# fim-01 implementation and proof

The implementation is uncommitted in `codex/fim-01`. The director supplied the dialogue, lesson voice and portrait source.

## Acceptance

1. New profiles receive the five-line first meeting after the awakening and Umbra checks. A completed final line and dialogue close mark the profile and checkpoint. Opening the section map uses the existing flow. The previous dialogue lines and the lesson rule copy match the release source. All 24 authored phases use the supplied voice and painted bust in the heading. The unvoiced Umbra and legacy table are intact.
2. The existing dialogue input test covers fresh data, old disk saves at counters 0 and 3, an early close, a close on the incomplete final line, the completed final line, a profile reload, and the next descent.
3. UI identity lint passed. The production diff adds no typed-array assignments, style boxes, or color literals.

## Headless proof

```text
FIM01 DIALOGUE first_run=emaciated_first_meeting later_run=room_0_0_emaciated_man old_profile_run_counter3=room_0_0_emaciated_man PASS
FIM01 VOICE phases=24 wrapped_max_lines=2 widest_card_px=430 PASS
FIM01 RULES_TEXT unchanged=true
FIM01 PASS
```

The rules check removes only the added `voice` lines and compares the entire catalog byte-for-byte with release `0f0f74df9`.

| Phase | Wrapped lines | Card at 100% |
|---|---:|---:|
| `select_player` | 2 | 430x231 |
| `choose_move` | 2 | 430x231 |
| `floor_loot` | 2 | 430x231 |
| `inspect_enemy` | 2 | 430x231 |
| `confirm_enemy_intent` | 2 | 430x231 |
| `card_plays` | 2 | 430x231 |
| `select_card_for_cancel` | 2 | 430x231 |
| `cancel_card_preview` | 2 | 430x231 |
| `select_first_card` | 1 | 430x224 |
| `select_first_target` | 1 | 430x224 |
| `finish_first_card` | 1 | 430x224 |
| `first_play_spent` | 1 | 430x224 |
| `select_kill_card` | 1 | 430x224 |
| `select_kill_target` | 1 | 430x224 |
| `finish_kill_card` | 1 | 430x224 |
| `kill_refund` | 2 | 430x231 |
| `select_refund_card` | 2 | 430x231 |
| `finish_refund_card` | 2 | 430x231 |
| `turn_clock` | 2 | 430x247 |
| `pass_turn` | 2 | 430x231 |
| `core_complete` | 1 | 430x224 |
| `choose_reward` | 2 | 430x231 |
| `choose_path` | 2 | 430x231 |
| `complete` | 2 | 430x231 |

## Focused checks

All Godot commands use `python3 tools/godot_task_runner.py --task-id fim-01 --stream -- godot --headless --path . --script` from the task worktree.

| Check | Observed result |
|---|---|
| `tests/contextual_combat_tutorial_test.gd` | `CONTEXTUAL COMBAT TUTORIAL TEST: PASS` |
| `tests/guided_combat_tutorial_integration_test.gd` | `GUIDED COMBAT TUTORIAL INTEGRATION TEST: PASS` |
| `tests/combat_hud_dialogue_input_test.gd` | `COMBAT HUD DIALOGUE INPUT TEST: PASS` |
| Full tutorial logic probe with a headless frame fence | `GUIDED COMBAT TUTORIAL PROBE: PASS` |
| `tests/contextual_combat_tutorial_probe.gd -- --path-only --logic-only` | `UI-25 PATH PROBE: PASS (full, 1920x1080, 100%; logic only; no captures)` |
| Viewport route, headless rehearsal | `FIM01 ROUTE PASS live_voiced_phases=22 first_meeting_lines=5` |
| Second descent on the rehearsal profile | `FIM01 RETURNING PASS run_counter=2 dialogue=room_0_0_emaciated_man` |
| `python3 tests/test_ui_identity_lint.py` | `Ran 25 tests in 28.309s`, `OK` |
| `python3 tools/ui_identity_lint.py check` | `PASS: UI identity lint (1386 sites within baseline + exceptions)` |
| Changed scripts against release | `FIM01 UI_COUNTS nonincreasing=true files=5`, `FIM01 TYPED_ARRAY new_review_candidates=0 files=5` |
| `python3 tests/test_rules_text_lint.py` | `Ran 3 tests in 0.052s`, `OK`, `PASS: Rules text lint (16 existing hits)` |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 140.518s`, `FAILED (failures=4)` |

The direct full tutorial probe stalled waiting for frame presentation and exited with `error: command timed out after 300 seconds.` The `tools/fim01/tutorial_probe_headless.gd` wrapper supplies the frame fence and runs the same assertions. One rehearsal of the wrapper reported a retained resource at exit. Several Godot processes reported the sandbox macOS CA lookup error.

The route rehearsal receipt is `.godot/fim01/rehearsal-first/route.json`. Its 27 witnesses comprise five dialogue lines and 22 live callouts. The rehearsal emitted dummy-renderer RID and resource cleanup warnings at exit.

Python command and evidence directory:

```sh
python3 tools/run_python_suite.py --shards 4 --changed-since codex/release --output-dir .godot/fim01/python
```

- `test_approved_content_manifest.ApprovedContentManifestTests.test_approved_content` hit the 30-second Godot pack smoke timeout.
- `test_godot_sidecars.GodotSidecarRepositoryTests.test_tracked_sources_have_sidecars_and_sidecars_have_sources` found two missing sidecars already absent at the release SHA, `tools/qa149/fixtures.gd.uid` and `tools/qa149/growth_probe.gd.uid`.
- `test_godot_task_runner.GodotTaskRunnerTests.test_killing_runner_mid_godot_test_leaves_no_godot_child` reported `Child did not start`.
- `test_program_suite_runner.ProgramSuiteRunnerTests.test_real_parent_failure_and_timeout_fail_whole_run_and_name_child` with `child='hung_child'` reached the outer 15-second timeout.
- The runner could not update the shared timing cache because the Git metadata is read-only.

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fim-01 && tools/fim01/native.sh "$PWD" "$PWD/.godot/fim01/native"
```

Use an empty output directory. The command discovers the clean release worktree by its pinned SHA. Set `FIM01_RELEASE_WORKTREE` if that checkout is outside the registered worktrees. It uses the visual probe runner, 1920×1080 at 100% UI scale, the production cel look, and isolated user profiles. Input enters through the viewport. Map clicks wait for eligibility and actual GUI hover ownership.

Expected outputs under `.godot/fim01/native/`:

- `first-meeting-and-tutorial.mp4` with stereo game audio and a continuous main-menu-to-completion segment.
- `route/dialogue-1.png` through `route/dialogue-5.png`, and `returning/returning-1.png` from the same profile's next run. The second take opens the saved profile in a fresh process after the first take ends at tutorial completion.
- `route/phase-*.png` with the live lessons at 1920×1080, `voiced-cards/` with the card crops at 1×, and `contact-sheet.png`.
- `headings/heading-*-3x.png` and `release/heading-*-3x.png` for the three matching heading crops.
- The geometry and proof manifests sit beside their captures. The two attack finish phases can be consumed in the same action as targeting. When a live frame is unavailable, the sheet uses the corresponding production callout captured by the standalone heading probe.

The renderer, movie encoding and native stills are pending the director's run because the implementation sandbox has no window server.

The existing tutorial probe can also produce its focused renderer evidence:

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fim-01 && LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py tests/contextual_combat_tutorial_probe.gd --task-id fim-01 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 --proof-contract tests/contextual_combat_tutorial_probe_contract.json --timeout 180 --result-manifest .godot/fim01/tutorial-probe-native.json
```

## Files changed

- `scripts/dialogue_engine.gd`, `scripts/progression_store.gd`, `scripts/run_scene.gd`
- `scripts/contextual_combat_tutorial.gd`, `scripts/contextual_combat_prompt.gd`
- `tests/combat_hud_dialogue_input_test.gd`
- `tools/fim01/headless.py`, `tools/fim01/heading_probe.gd`, `tools/fim01/tutorial_probe_headless.gd` and the two Godot UID sidecars
- `tools/fim01/native.sh`, `tools/fim01/native.py`, `tools/fim01/movie_godot.sh`, `tools/fim01/native_route.gd` and its Godot UID sidecar
- `tools/fim01/route-proof.json`, `tools/fim01/returning-proof.json`, `tools/fim01/heading-proof.json`, `tools/fim01/release-proof.json` and this report

## TODO_DESIGN

None. The longest authored lines fit in two lines at the required size.

## Chosen defaults

- Capture uses seed 1, the first eligible visible combat room, the existing capture combat policy, and the available reward recovery or first offered card.
- Native proof records at 30 fps with a one-second proof dwell on lesson cards. The dialogue dwell is the specified 1.5 seconds after reveal. The proof waits six frames for UI layout and allows 3,600 frames for readiness. The visual runner budgets 60 seconds for startup and 900 seconds per capture.
- The contact sheet uses four columns with an eight-pixel gap. Movie encoding uses the repository's 48 kHz stereo convention.
