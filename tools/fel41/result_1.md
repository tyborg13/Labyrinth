# fel-41 feedback 1

The worktree is on `codex/fel-41` at review revision `1720eff4d9b093a81d1d7ca775e05d1cb3c58cdc`. The fixes are uncommitted.

## Fixes

1. [run_scene.gd:22983](../../scripts/run_scene.gd#L22983) snapshots the card's published aim before finishing the previous action's trailing beats. [review_cases.gd:15](review_cases.gd#L15) confirms Quick Stab using pointer input while Brace still owns trailing playback. The Crawler drops to alpha `0.000` on the reviewed revision and stays at or above its `0.417` confirm alpha until impact with the fix. I checked [`_commit_player_movement`](../../scripts/run_scene.gd#L22875). The walk selection requires no selected card, and [`BoardPlateAim.affected`](../../scripts/board_plate_aim.gd#L8) publishes an empty aim in that mode. Move cards use the corrected card path.
2. [run_scene.gd:15643](../../scripts/run_scene.gd#L15643) keeps the aim committed while Victory runs and releases it with the existing change hold on successful handoff. An interrupted Victory still clears without a hold. [review_cases.gd:66](review_cases.gd#L66) plays Shadow Step onto a reachable exit. On the branch, the hero's plate remains at `1.000` through the banner, receives a `1.200` s hold, then fades to `0.000` on the visible board.
3. [plates.gd:261](plates.gd#L261) requires an empty committed set at the first unlocked frame of every nonempty case. [plates.gd:291](plates.gd#L291) names the case and retained keys on failure. The two new cases check at their respective handoffs. The reviewer mutation appends `player` after Shadow Step's normal release. It runs only in a staged project and is rejected by the strengthened probe.

## Chosen defaults

The reproductions reuse the review's three aim warmup frames and 1-HP Crawler in clear Umbra. The victory probe chooses the first reachable exit in objective order. They reuse the original probe's fixture seed, 60 fps headless sampling, one-frame tolerance and 20 s playback watchdog. No player-facing values or `TODO_DESIGN` placeholders were added.

## Evidence

### Reviewed revision

```text
FEL41 TRAILING_POINTER trailing=true committed=false confirm_alpha=0.417 min_alpha_until_hit=0.000 hit=true FAIL
FEL41 VICTORY_EXIT min_alpha_through_banner=0.000 release_hold_s=0.000 fade_after_s=0.000 final_alpha=0.000 board_visible=true FAIL
FEL41 FAIL cases=2
```

[Baseline log](/private/tmp/labyrinth_codex/fel41-r1-review-base.log)

### Fixed branch, targeted run

```text
FEL41 TRAILING_POINTER trailing=true committed=true confirm_alpha=0.417 min_alpha_until_hit=0.417 hit=true PASS
FEL41 VICTORY_EXIT min_alpha_through_banner=1.000 release_hold_s=1.200 fade_after_s=1.217 final_alpha=0.000 board_visible=true PASS
FEL41 PASS cases=2
```

[Targeted branch log](/private/tmp/labyrinth_codex/fel41-r1-review-branch.log)

### Full branch probe

```text
FEL41 NO_NEW_PLATES cases=14 PASS
FEL41 CLEAR undo=PASS abort=PASS reselect=PASS combat_end=PASS exit=PASS
FEL41 ROOM_CHANGE PASS
FEL41 PASS cases=16
```

[Log](/private/tmp/labyrinth_codex/fel41-r1-full.log) · [14-case frame trace](/private/tmp/labyrinth_codex/fel41-r1-full.json)

### Temporary Shadow Step mutation

```text
FEL41 LEAK case=shadow_step committed=["player"] FAIL
FEL41 PLATES case=shadow_step keys=1 confirm_alpha=1.000 min_alpha_until_release=1.000 faded_frames=0 release_hold_s=1.200 FAIL
FEL41 LEAK case=victory_exit committed=["player"] FAIL
FEL41 FAIL cases=16
```

[Log](/private/tmp/labyrinth_codex/fel41-r1-mutation.log) · [14-case frame trace](/private/tmp/labyrinth_codex/fel41-r1-mutation.json)

### Focused checks

| Target | Observed result |
| --- | --- |
| `tests/movement_undo_test.gd` | `MOVEMENT UNDO RESULT: 0 failures` |
| `tests/card_buff_playback_test.gd` on the branch | `CARD BUFF PLAYBACK TEST RESULT: FAIL (181 checks, 29 failures)` |
| `tests/card_buff_playback_test.gd` on `a03df82c7` | `CARD BUFF PLAYBACK TEST RESULT: FAIL (181 checks, 29 failures)` |
| `python3 tests/test_ui_identity_lint.py` | `Ran 25 tests in 5.401s` and `OK` |

The card buff test hits a null `action_banner` in both revisions. Its assertions were preserved. The headless logs also contain the macOS certificate diagnostic and Godot cleanup diagnostics. [Movement undo](/private/tmp/labyrinth_codex/fel41-r1-movement-undo.log) · [Card buff on branch](/private/tmp/labyrinth_codex/fel41-r1-card-buff.log) · [Card buff on release](/private/tmp/labyrinth_codex/fel41-r1-card-buff-release.log) · [UI identity](/private/tmp/labyrinth_codex/fel41-r1-ui.log)

### Reproduce

Use `tools/fel41/release_project.py --revision 1720eff4d` to stage the reviewed sources under ignored `output/fel41`. The staged project uses the current probe files. The first command is expected to exit 1.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-41 &&
review_project="$(python3 tools/fel41/release_project.py --revision 1720eff4d)" &&
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id fel-41 --stream -- godot \
  --headless --path "$review_project" --fixed-fps 60 --script tools/fel41/plates.gd -- --review-only
```

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-41 &&
LABYRINTH_CEL_LOOK=all FEL41_RELEASE_TRACE=/private/tmp/labyrinth_codex/fel41-release-cel.json \
  FEL41_TRACE=/private/tmp/labyrinth_codex/fel41-r1-full.json \
  python3 tools/godot_task_runner.py --task-id fel-41 --stream -- godot \
  --headless --path . --fixed-fps 60 --script tools/fel41/plates.gd
```

The focused Godot tests ran individually through the same task runner. This round uses headless proof.
