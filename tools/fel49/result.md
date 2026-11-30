# fel-49 notice box proof

Changes are uncommitted on `codex/fel-49`. The release control is `8cdd8bc50` in the sibling `release` worktree.

## Changed files

| File | Change |
| --- | --- |
| [`scripts/combat_engine.gd`](../../scripts/combat_engine.gd) | Removed the hero's coordinate log writes and formatted Card Play gains. |
| [`scripts/grimoire_library.gd`](../../scripts/grimoire_library.gd) | Retired the stored notice and erased the legacy field during normalization. |
| [`scripts/run_scene.gd`](../../scripts/run_scene.gd) | Removed the Grimoire append and fallback from `_log_text`. |
| [`tests/run_tests.gd`](../../tests/run_tests.gd) | Asserts that a multi-entry unlock leaves the retired field absent. |
| [`tests/heirloom_notification_test.gd`](../../tests/heirloom_notification_test.gd) | Verifies the discovery and queue retirement during interrupted Continue with an ordinary queued notice. |
| [`notice.gd`](notice.gd), [`parity.gd`](parity.gd), and their `.gd.uid` files | RunScene fixtures for text, badges, legacy saves, renderer captures, and 12 notice timelines. |
| [`parity.py`](parity.py) and [`native-proof.json`](native-proof.json) | Timeline comparator and 1920×1080 capture contract. |
| `result.md` | Proof and reproduction commands. |

## Acceptance criteria

1. **Movement.** The hero completes a two-tile walk and a two-tile Blink in RunScene. The box retains the ordinary opening and Block lines and adds neither coordinate message. The change applies to new actions. Existing combat history in saved fights is preserved.
2. **Card Play text.** Crank Reload and Gathering Rhythm produce `Gained 1 Card Play.` and `Gained 2 Card Plays.` through their normal card and board handlers.
3. **Grimoire.** `unlock_entries` still records unlocked and unread entries. Both room and combat discoveries produce the expected badge count and persistent unread receipts. Closing the Grimoire clears the badge. The legacy field is verified on disk before resuming room and combat checkpoints, then absent from the resumed state and notice box. Discovery sync still checks `has_notice`. New normalized states keep it false, and any old field reaching sync can only trigger normalization through the existing receipt-change check. The helper `notice_for_added_entries` stays for its existing authoring-tool callers.
4. **Ordinary notices.** The production notice queue and timer paths follow release. The comparator samples label text, effective overlay opacity, and the black section-transition layers at 20 Hz. For the ordinary release reference, the relevant entries are already known. Release appends discovery text before trimming combat history, so filtering strings after capture could not recover ordinary lines that the discovery displaced. The branch fixture receives the new entries at the scenario boundaries. The destination-save case blocks the temporary checkpoint file only after Continue commits the reward claim.

Analytics was checked against [the event specification](../../spec/analytics.md) and the production event writers. Movement and card-play events use structured action and state values. The notice text and retired Grimoire field are outside those payloads.

## Release parity

```text
FEL49 PARITY scenario=gear_victory other_lines=MATCH grimoire_shown=false PASS
FEL49 PARITY scenario=idle_block other_lines=MATCH grimoire_shown=false PASS
FEL49 PARITY scenario=opening_block other_lines=MATCH grimoire_shown=false PASS
FEL49 PARITY scenario=room_notice_change other_lines=MATCH grimoire_shown=false PASS
FEL49 PARITY scenario=slow_reveal other_lines=MATCH grimoire_shown=false PASS
FEL49 PARITY scenario=continue_entered other_lines=MATCH grimoire_shown=false PASS
FEL49 PARITY scenario=debug_boss other_lines=MATCH grimoire_shown=false PASS
FEL49 PARITY scenario=cancelled_fade other_lines=MATCH grimoire_shown=false PASS
FEL49 PARITY scenario=death_before_slot other_lines=MATCH grimoire_shown=false PASS
FEL49 PARITY scenario=waiting_merge other_lines=MATCH grimoire_shown=false PASS
FEL49 PARITY scenario=dragon_reward_continue other_lines=MATCH grimoire_shown=false PASS
FEL49 PARITY scenario=destination_save_failure other_lines=MATCH grimoire_shown=false PASS
```

Both successful runs retained `Found Cracked Lantern.` when Continue started the section cover. In the forced failure, both runs showed the fully uncovered retry warning at 2.90 seconds on the proof clock. The test observed the cleared boss room on disk while the failure was active. Both Godot processes and the comparator exited 0. The raw traces are in `/private/tmp/labyrinth_codex/fel49/release.log` and `/private/tmp/labyrinth_codex/fel49/branch.log`. The comparator output is in `/private/tmp/labyrinth_codex/fel49/parity.log`.

## Live RunScene proof

```text
FEL49 TEXT case=move text="Entered Notice Proof.|Gained 6 Block." PASS
FEL49 TEXT case=blink text="Entered Notice Proof.|Gained 6 Block." PASS
FEL49 TEXT case=card_plays_1 text="Gained 6 Block.|Gained 1 Card Play." PASS
FEL49 TEXT case=card_plays_2 text="Gained 1 Card Play.|Gained 2 Card Plays." PASS
FEL49 BADGE added=4 unread=4 box_has_grimoire=false PASS
FEL49 BADGE added=1 unread=1 box_has_grimoire=false PASS
FEL49 SAVE legacy_notice_loaded_shown=false PASS
```

## Focused tests

| Check | Exact result | Log in `/private/tmp/labyrinth_codex/fel49/` |
| --- | --- | --- |
| Heirloom notifications | `HEIRLOOM NOTIFICATION INTERRUPTED LOAD CHECKS: PASS`, `HEIRLOOM NOTIFICATION TEST RESULT: PASS`, `TEST RESULT: PASS` | `heirloom.log` |
| Grimoire in the focused Flurry retirement group | `FLURRY RETIREMENT TEST RESULT: PASS (8653 checks, 0 failures)` | `grimoire.log` |
| Python default group | `INPUT GROUP default: always run`, `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 32.093s`, `OK` | `python.log` |
| Rules text lint | `Ran 3 tests in 0.403s`, `OK`, `PASS: Rules text lint (16 existing hits)` | `rules.log` |
| UI identity lint | `Ran 25 tests in 43.295s`, `OK` | `ui.log` |
| Sidecar inventory including the new uncommitted files and JSON capture geometry | `FEL49 SIDECARS AND NATIVE CONTRACT: PASS` | Static validation |
| Patch whitespace | `git diff --check` exited 0 | Static validation |

## Reproduce headless proof

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-49
proof_dir=/private/tmp/labyrinth_codex/fel49
mkdir -p "$proof_dir"

git -C ../release rev-parse --short=9 HEAD
python3 tools/godot_task_runner.py --task-id fel-49 --stream -- godot --headless \
  --path ../release --fixed-fps 20 --script "$PWD/tools/fel49/notice.gd" -- \
  --baseline --parity "$PWD/tools/fel49/parity.gd" > "$proof_dir/release.log" 2>&1
python3 tools/godot_task_runner.py --task-id fel-49 --stream -- godot --headless \
  --path . --fixed-fps 20 --script tools/fel49/notice.gd -- \
  --parity "$PWD/tools/fel49/parity.gd" > "$proof_dir/branch.log" 2>&1
python3 tools/fel49/parity.py "$proof_dir/release.log" "$proof_dir/branch.log"
python3 tools/godot_task_runner.py --task-id fel-49 --stream -- godot --headless \
  --path . --fixed-fps 20 --script tools/fel49/notice.gd > "$proof_dir/text.log" 2>&1
python3 tools/godot_task_runner.py --task-id fel-49 --stream -- godot --headless \
  --path . --script tests/heirloom_notification_test.gd > "$proof_dir/heirloom.log" 2>&1
python3 tools/godot_task_runner.py --task-id fel-49 --stream -- godot --headless \
  --path . --script tests/flurry_retirement_test.gd > "$proof_dir/grimoire.log" 2>&1
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD \
  --output-dir "$proof_dir/python" > "$proof_dir/python.log" 2>&1
python3 tests/test_rules_text_lint.py > "$proof_dir/rules.log" 2>&1
python3 tests/test_ui_identity_lint.py > "$proof_dir/ui.log" 2>&1
git --no-optional-locks diff --check
```

## Proof for the design owner

The windowed commands await a host with macOS WindowServer access. The two focused PNGs will be at `/private/tmp/labyrinth_codex/fel49-native/room_discovery.png` and `/private/tmp/labyrinth_codex/fel49-native/combat_discovery.png`, with `visual-proof.json` beside them. The capture contract uses 1920×1080 at 100% UI scale.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-49 && \
  LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py tools/fel49/notice.gd \
  --task-id fel-49 --no-headless --display-driver macos --audio-driver Dummy \
  --attempts 1 --timeout 90 --expect-size 1920x1080 \
  --proof-contract tools/fel49/native-proof.json \
  --result-manifest /private/tmp/labyrinth_codex/fel49-native/visual-proof.json \
  -- --native /private/tmp/labyrinth_codex/fel49-native
```

The native smoke route can also be recorded on the pinned release and compared against fel-49.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/release && \
  LABYRINTH_CEL_LOOK=all python3 tools/smoke_recording/record.py \
  --out /private/tmp/labyrinth_codex/fel49-smoke-release
```

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-49 && \
  LABYRINTH_CEL_LOOK=all python3 tools/smoke_recording/record.py \
  --out /private/tmp/labyrinth_codex/fel49-smoke-branch \
  --compare /private/tmp/labyrinth_codex/fel49-smoke-release
```

## TODO_DESIGN placeholders

None.

## Chosen defaults

- Reused fel-47's proof seed `126065`, 64-seed search limit, 10×9 test board, 100 fixture Health, eight-play budget, four-card hand, three-card draw pile, and test-only actor and target tiles. The dragon cases reuse the section transition suite's first-dragon reward fixture.
- The fixed clock is 20 Hz. Proof samples at 0.5 and 3.5 seconds, uses a 4-second room cover, and slows a room fade to one-tenth speed for opacity sampling. The gear animation gets a 5-second teardown ceiling. All fixtures use isolated save and profile paths.
- The focused native command uses a 90-second timeout. Its image contract checks whole-frame luminance range and standard deviation to catch blank frames.

## Open issues

- Native PNGs and smoke recordings await the design owner's windowed run.
- Historical authoring probes that expect the retired notice include `tools/gfix32/verify.gd`, `tools/fel46/notice.gd`, and `tools/fel27/observations.gd`. Their old notice assertions and metrics are outside this unit.
- The passing Python group reported `Cannot update untracked timing cache` because shared Git metadata is read-only.

## Director review round (Codex review `/private/tmp/labyrinth_codex/review/fel-49-7d431c6c5.md`)

- P2 (discoveries change ordinary notice timing): accepted as intended. On release the appended Grimoire line makes the
  queue time the message again and pushes the previous line out of the two-line window; without it the box behaves as
  release does on a run with no discoveries, which is the parity control.
- P3 (historical probes `tools/gfix32/verify.gd`, `tools/pol60/capture.gd`, `tools/fel46/notice.gd`,
  `tools/fel27/observations.gd` expect the retired line): accepted as stale authoring tools.
- P3 (heirloom assertion sampled too early): fixed. The interrupted-load assertion also checks `_log_text()`.
  - fel-49: `HEIRLOOM NOTIFICATION TEST RESULT: PASS` (`/private/tmp/labyrinth_codex/fel49-heirloom-r2.log`).
  - release `8cdd8bc50` `run_scene.gd` + `grimoire_library.gd` restored: `TEST RESULT: FAIL Grimoire discovery leaves
    no queued, painted or formatted notice` (`/private/tmp/labyrinth_codex/fel49-heirloom-release-writer.log`).
- Native: `/private/tmp/labyrinth_codex/fel49-native` 2 screenshots validated, TEXT/BADGE/SAVE lines PASS.
