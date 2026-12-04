# qa-171 | Combat motion timing

**Classification**. All four release failures came from a stale fixture. The patch changes the test only. No game regression was found in the two effects under test.

## Release observations

The original standalone test on `2954cbe7b` exited `1` with `COMBAT MOTION TIMING TEST RESULT: FAIL`. A second run added diagnostics to the original comparisons and reproduced the same eight failures. Each row below was observed in both Normal and Reduced Motion.

| Original assertion | Observed | Expected |
| --- | --- | --- |
| A multi-kill must expose its final card-play budget immediately, without counting each kill serially | Override `-1`, HUD `1 Card Play` | Override `4`, corresponding to the aggregate reward of `+3` |
| The aggregate card-play reward must retain its exact total after feedback | Override `-1`, HUD `1 Card Play` | Override `4` |
| Ground feedback must settle on the exact committed surface state | `{}` | `{"3,4": {"elemental": "fire", "elemental_source": {"laid_player_activation": 1}}}` |
| Timeout waiting for Ice overwrite; old Ice breaks while new Fire is shown | `done=false`, `saw_break=true`, `break_without_fire=true`, settled element `""` | `done=true`, `saw_break=true`, `break_without_fire=false`, settled element `fire` |

[Original release log](/private/tmp/labyrinth-godot-home/qa-171-1796412025826396000-56865/godot.log) · [Release log with values](/private/tmp/labyrinth-godot-home/qa-171-1796412084956580000-57668/godot.log) · [Release playback trace](/private/tmp/labyrinth-godot-home/qa-171-1796412408109215000-60850/godot.log)

## Bisect

The last recorded pass I found was qa-150 on the `--fixed-fps 60` invocation. I reproduced that pass on qa-150's `068a7af40` branch commit. The qa-150 release merge `ac29e0c30` failed with both the default clock and `--fixed-fps 60`. The later fel-80 merge and its first parent already failed with the brief's default clock. I bisected release history and then the fel-22 feature commits in task-local snapshots of Git blobs. Each run used the original assertions with diagnostic text and the existing import cache. The task's branch and Git metadata stayed untouched.

| Revision | Card Play assertions | Surface assertions |
| --- | --- | --- |
| `423df88c3`, release parent of the fel-22 merge | Pass | Pass |
| `afe87db56`, fel-22 merge | Both fail in both modes | Both fail in both modes |
| `8438550eb`, parent of the initial fel-22 implementation | Pass | Pass |
| `752b522a3`, initial fel-22 implementation | Pass | Both fail in both modes |
| `ec4ad562e`, fel-22 follow-up | Both fail in both modes | Both fail in both modes |
| `2954cbe7b`, brief base | Both fail in both modes | Both fail in both modes |

| Assertion | First failing feature commit | What changed | Approved in base |
| --- | --- | --- | --- |
| Immediate aggregate Card Play count | `ec4ad562e` | Adoption clears the temporary reward counts. A trailing reward can still pulse the meter while the adopted combat state owns its budget. The synthetic receipts from the next fixture arrived while the preceding Stone Plate playback still owned the stage. | Yes, merged in `afe87db56` |
| Exact Card Play count after feedback | `ec4ad562e` | The ready-playback reward path leaves the committed count authoritative through the pulse and settle. The previous card's committed budget never included the fixture's three synthetic rewards. | Yes, merged in `afe87db56` |
| Exact settled ground | `752b522a3` | Input opens before trailing playback retires. `_render_board_state` overlays trailing feedback on the adopted stage, whose surface map still belongs to Stone Plate when the test starts a separate Fire animation. | Yes, merged in `afe87db56` |
| Ice breaks while Fire appears and the overwrite completes | `752b522a3` | The old stage showed the Ice break event over its bare tile. The fixture started the overwrite inside the preceding card's playback scope and hit its watchdog as that scope retired. After the regular next-commit cleanup, the same overwrite completes and shows Fire during the break in both modes. | Yes, merged in `afe87db56`. The simultaneous break and placement contract dates to `3161974ec`. |

The history search followed the suite files and used `git log -L` on reward playback, the Card Play meter and surface rendering, plus `git log -S` for the ready-playback branches and `break_surface`. The base trace found a ready playback with an empty stage surface map after the card, after the reward, and after the first Fire feedback in both modes. The pacing clock advanced while the overwrite watchdog expired.

[QA-150 branch pass](/private/tmp/labyrinth-godot-home/qa-171-1796412569864603000-61015/godot.log) · [Release parent pass](/private/tmp/labyrinth-godot-home/qa-171-1796412333189198000-60666/godot.log) · [Fel-22 merge](/private/tmp/labyrinth-godot-home/qa-171-1796412344646248000-60679/godot.log) · [Feature parent pass](/private/tmp/labyrinth-godot-home/qa-171-1796412376432100000-60730/godot.log) · [Initial fel-22 failures](/private/tmp/labyrinth-godot-home/qa-171-1796412388552200000-60832/godot.log) · [Fel-22 follow-up failures](/private/tmp/labyrinth-godot-home/qa-171-1796412418567857000-60876/godot.log)

## Implementation and proof

The preceding card still exercises normal input and the overlap of the card pile flight and its consequence. The independent reward and surface cases start after the same playback cleanup used by a new commit. The reward case checks the exact HUD label immediately, throughout feedback, and at settlement. The ground case checks the full committed surface map after placement, displays the starting Ice, requires `fire` on every sampled Ice break frame, and checks the exact surface map after replacement. Both motion passes and the existing deadlines are retained.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-171 && python3 tools/godot_task_runner.py --task-id qa-171 --stream -- godot --headless --path . --script res://tests/combat_motion_timing_test.gd
```

`COMBAT MOTION TIMING TEST RESULT: PASS` with 0 `SCRIPT ERROR` lines. [Focused log](/private/tmp/labyrinth-godot-home/qa-171-1796412588338407000-61052/godot.log)

The serial Python default group ran with `python3 -B tools/run_python_suite.py --shards 1 --changed-since HEAD`. It reported `SELECTED MODULES: 25 of 61`, `Ran 202 tests in 71.541s`, `OK`, and `PASS: Rules text lint (13 existing hits)`. The read-only Git sandbox denied the optional timing cache update. [Python log](/private/tmp/labyrinth_codex/qa171-python.NikH0f/shard-1-output.log) · [Summary](/private/tmp/labyrinth_codex/qa171-python.NikH0f/summary.json)

## Open

The neighboring suites surfaced existing failures outside qa-171. Their assertions and fixtures are untouched.

| Check | Observed result |
| --- | --- |
| Action pacing and enemy action clocks via `res://tools/fel74/check.gd -- --focused-suites` | `COMBAT ACTION PACING SUITE: complete`. The Unaligned Dive assertions reached `FEL74 RESULT: FAIL (46 failures)` on the task and `FEL74 RESULT: FAIL (47 failures)` on `2954cbe7b`. Both runs report repeated frames and incorrect approach speed in Reduced Motion across all three Combat speeds. [Task log](/private/tmp/labyrinth-godot-home/qa-171-1796412505699745000-60970/godot.log) · [Base log](/private/tmp/labyrinth-godot-home/qa-171-1796412606260005000-61072/godot.log) |
| Enemy action clock standalone via `res://tests/sta01_presentation_test.gd` | `STA01 PRESENTATION: FAIL (752 checks; 46 failures; headless clocks only)`. All failures were the same Unaligned Dive assertions. [Log](/private/tmp/labyrinth-godot-home/qa-171-1796412662356979000-61127/godot.log) |
| Combat Feel standalone via `res://tests/combat_feel_test.gd` | `error: command timed out after 300 seconds.` Exit `124`. [Log](/private/tmp/labyrinth-godot-home/qa-171-1796412362233266000-60709/godot.log) |
| Combat Feel via the fallback `res://tools/fel71/focused.gd -- --feel` | Both task and base logged the same six assertions before stalling. `MOVIE FLOAT CLOCK: movie=true frames=87 expected=29 +/-1`. The other assertions cover movie time scale, damage hit-stop, the first white flash, overlapping ground, and the dissolve pose. The stalled task fallback was interrupted after logging the failures. The base run ended with `error: command timed out after 60 seconds.` [Task log](/private/tmp/labyrinth-godot-home/qa-171-1796412585993254000-61047/godot.log) · [Base log](/private/tmp/labyrinth-godot-home/qa-171-1796412679858574000-61141/godot.log) |

## Chosen defaults

`SURFACE_TILE` names the fixture's existing `(3, 4)` tile. The fallback Combat Feel comparison on the release base used a 60-second runner cap after observing the stall on the task. No `TODO_DESIGN` placeholders.

## Proof for the design owner

The brief calls for headless proof. There are no windowed commands, captures, or inspection fixture for this test-only patch.
