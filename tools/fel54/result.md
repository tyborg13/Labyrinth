# fel-54 — Details clearance above Pass

## Cause

`FEL54 CAUSE RunScene._refresh_boss_health_overlay() writes a 44 px minimum height into TurnOrderHeaderHost after CombatHudRightColumn.layout() budgets a zero-height host.`

The release sample shows an unchanged 732 px fit budget and Pass art top at y=870. The rail moved from y=82 to y=126 when the VBox sorted the 44 px spacer. In the eight-entry case, Details ended at y=901. Slot offsets within the rail still matched the eight-entry plan. The observed shift came from the header spacer, and the pitch changes across different entry counts follow the existing fit rules.

## Acceptance

1. **Details clearance.** The rail owns its header host size throughout playback. The frame sampler reads the Pass art host and Details canvas rects on every combat frame of both three-round fixtures. It counts the defeat screen separately, after the combat HUD goes away.
2. **Stable free span.** `CombatHudRightColumn.layout()` reserves the top of the authored Pass chip above the pile dock. The sampler compares slot targets in canvas space, including the gap before slot zero, against the rest plan for each entry count. Individual insertion and reflow tweens retain their ordinary motion.
3. **Same rest geometry.** The matrix compares the rail, its slots, Details and Pass across entry counts 1–12 in normal, Objective, Guardian and dragon HUDs. The native recordings are the remaining pixel check.
4. **Same motion.** The tween paths, durations, and sequencing are unchanged. The animation probe covers production Pass Fire defeat as well as turn consumption, reflow, defeat and Reduced Motion.

## Files

- `scripts/combat_hud_right_column.gd` — derive the fit boundary from the authored Pass dock.
- `scripts/run_scene.gd` — remove the competing header-host write in `_refresh_boss_health_overlay()` and its unused constant. This is the only changed RunScene function.
- `tools/fel54/sample_rail.gd` — headless geometry sampler using the existing real-fight clip setup and production Continue and Pass paths.
- `tools/fel54/result.md` — evidence and handoff.

## Chosen defaults

- Fight sampling uses a 60 FPS cap so wall-clock playback can progress in headless Godot. The rest-only matrix uses fixed 60 FPS.
- The sampler compares slot targets to a 0.001 px numeric tolerance and waits three process frames after each rest matrix layout. The gap check uses the full 12 px threshold.
- The rest matrix uses the existing Guardian and dragon inspection defaults. It repeats the fixture's live rail entries to reach the requested counts. The combat fixtures use the brief's exact seed, actors and tiles and the clip's existing hold and settling cadence.

No `TODO_DESIGN` placeholders.

## Frame proof

```text
FEL54 FRAMES fixture=t3melee total=1499 details_under_pass=327->0 min_gap=-31.000000->13.000000 spread_frames=327->0
FEL54 DOCK still=PASS fixture=t3melee
FEL54 FRAMES fixture=t3mix total=1367 details_under_pass=314->0 min_gap=-31.000000->13.000000 spread_frames=314->0
FEL54 DOCK still=PASS fixture=t3mix
FEL54 REST identical=PASS variants=4 cases=48
```

The release captures sampled 1,475 combat frames for t3melee and 1,318 for t3mix. Both runs reproduced the defect on release and both branch runs completed the same three Pass rounds with the same outcome. Each release and branch fight and the branch rest matrix printed `REAL FIGHT CAPTURE VALIDATION: PASS`. The four fight manifests record the same Pass, pile, Card Plays, Movement and Objective rects on every combat frame. The saved matrix matches exactly across all 48 cases.

The captures are headless geometry manifests and logs under `.godot/fel54/release/` and `.godot/fel54/branch/`. Each directory has `t3melee.json`, `t3mix.json` and `rest.json`. The sampler uses the existing clip fixture setup unchanged. Both requested fixture flag sets run unchanged on the branch.

## Focused checks

The Godot checks used the task runner. The log and trace paths below are relative to this worktree.

| Check | Result line |
| --- | --- |
| `tests/turn_order_animation_probe.gd` | `TURN ORDER ANIMATION PROBE RESULT: PASS` |
| `tests/pass_preview_probe.gd` | `TEST RESULT: PASS` |
| `tests/threats_at_rest_test.gd` | `THREATS AT REST TEST RESULT: PASS (15386 assertions; includes compass suite)` |
| `tests/card_draw_hand_flow_test.gd -- --turn-start-hud-only` | `TURN START HUD TEST RESULT: PASS`. Normal and exhausted handoffs both reported `hidden=[] moved=[]`. |
| `tests/turn_clock_hud_probe.gd` | `TURN CLOCK HUD PROBE RESULT: PASS` |
| `tests/combat_hud_badges_test.gd` | `COMBAT HUD BADGES TEST: PASS` |
| `python3 tests/test_ui_identity_lint.py` | `Ran 25 tests in 4.061s`, `OK` |
| `python3 tests/test_rules_text_lint.py` | `PASS: Rules text lint (16 existing hits)`, `Ran 3 tests in 0.094s`, `OK` |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 29.122s`, `OK` |

The Python command was `python3 tools/run_python_suite.py --shards 4 --changed-since 4936e0cae --output-dir .godot/fel54/python-branch`. See `.godot/fel54/python-branch.log` and `.godot/fel54/python-branch/summary.json`. The runner reported a permission error updating its optional shared Git timing cache after the tests passed.

The following additional probes produced the same failures on release and the branch. Their assertions were left as-is.

- `tests/turn_order_projection_probe.gd` — `ERROR: No selectable playable card available for turn order projection probe.`
- `tests/turn_order_portraits_probe.gd -- --semantics-only` — `TURN ORDER PORTRAITS SEMANTICS: FAIL`. Five rebuilt portrait pixel checks failed.
- `tests/combat_objective_probe.gd` — `COMBAT OBJECTIVE PROBE HEADLESS RESULT: FAIL`. The Kill the Leader chip, utility-lane placement and Reach Exit reward checks failed. The probe also called `_active_door_tiles_for_board` without both arguments.

Focused Godot logs are under `.godot/fel54/branch-checks/` and the corresponding baseline logs are under `.godot/fel54/release-checks/`.

## Proof for the design owner

Native pixel capture remains with the design owner. These commands use the existing clip tool and its visual runner at 1920×1080 with 100% UI scale. Each recording gets a fresh directory and a release or task label.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-54 && (
  fel54_clips="$(mktemp -d /private/tmp/labyrinth_codex/fel54-native.XXXXXX)" || exit
  fel54_tool="$PWD/spec/peer_benchmark/director_tools/real_fight_clip.py"
  fel54_lock="/Users/borgerding/.claude/skills/orchestrate-codex/scripts/codex_unit.py"
  for fel54_worktree in /Users/borgerding/workspace/Labyrinth.worktrees/release "$PWD"; do
    fel54_label="${fel54_worktree##*/}"
    python3 "$fel54_lock" locked -- python3 "$fel54_tool" "$fel54_worktree" "$fel54_clips/t3melee-$fel54_label.mp4" 3 -- \
      --seed 83 --enemy-types warden,warden,crawler,crawler,harrier \
      --enemy-positions 2:4,4:4,3:3,5:3,4:1 --player-position 3:6 || exit
    python3 "$fel54_lock" locked -- python3 "$fel54_tool" "$fel54_worktree" "$fel54_clips/t3mix-$fel54_label.mp4" 3 -- \
      --seed 83 --enemy-types slag_mortar,warden,acolyte,grave_surgeon,crawler \
      --enemy-positions 2:3,4:3,5:4,3:1,6:2 --player-position 3:5 || exit
  done
  echo "$fel54_clips"
)
```

The task helper reported an empty stored task contract. The brief supplied the low-risk acceptance and proof contract used here. The worktree changes remain uncommitted.
