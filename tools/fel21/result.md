# Hero action input-lock census method

This census reuses the five fel-01 saves, ten fel-19 action plans and the fel-19 Continue, input, outcome and numeric-fade witnesses. The back-to-back pair shares a Continue and a hero activation. Settings are Normal Combat speed, Reduced motion off, 100% UI scale and cel look all. Godot 4.6.1 ran headless.

`prepare.py` generates the probe under `.work/`. It copies the production RunScene script and the relevant awaited helpers. It adds markers immediately before and after each selected source await and at lock assignments, then attaches the copied script to the same production scene using fel-19's probe subclass and Continue fixture. The markers use original file locations and retain the original await expressions and signals. The driver also generates a fixed-60 control that uses the original fel-19 RunScene probe. Production sources and the fel-01 and fel-19 files are read-only inputs.

- Each await start records its caller and the source line. Signal waits record the emitter and name. Timers record their remaining seconds at entry. Frame loops also record individual process boundaries. The report groups consecutive waits at the same site and in the same invocation.
- The gate is the last top-level await that suspended across process frames before that action's lock clear. Subsequent synchronous calls and cleanup can run before the assignment. The report shows that gap and the separate gap from the assignment to accepted input.
- Fork markers follow the pile flight, hand capture, rail and reward coroutines. A fork contributes to the lock path during a recorded join. For example, a rail tween can start during a board death and finish before the lock path reaches the rail join. Its playback time is still in the timeline.
- The two dying actions used the legacy timed board animation at [run_scene.gd:23177](../../scripts/run_scene.gd#L23177). The alternate sampler at [death_sequence.gd:62](../../scripts/maquette_cutout_runtime/death_sequence.gd#L62) returns a completion signal for its callback-driven schedule. Neither take reached that alternate branch. The native hand cache's draw wait is also skipped by the capture method's headless guard. [locked_hand_render_cache.gd:28](../../scripts/locked_hand_render_cache.gd#L28)
- The probe samples scene state before attempting each next input. It records changes in cutout poses and submitted sprite frames, actor positions, dissolved bodies, board effects, alpha-positive popups, rail and hand controls, camera state, and the caption. Retained drawing keys qualify the owning node path where the effect has no node of its own. Known visual tweens are recorded by live handle and associated with their driver and target path. Headless submission sampling covers CPU-visible state. Shader-only and GPU particle motion are outside this witness.
- Dead time is a span of at least 100 ms with no tracked state change from the final numeric fade to accepted input. Actor idle motion counts. A stationary visible caption or body does not restart the stillness interval. The final sample precedes the accepted gesture, so next-action motion is excluded.

## Proof for the design owner

Run from the prepared worktree. The first replay uses the original fel-19 command shape. The second isolates the effect of the fixed frame setting with the original fel-19 probe. The third records the fel-21 attribution.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-21 && python3 tools/fel21/prepare.py
LABYRINTH_CEL_LOOK=all FEL19_HEADLESS_JSON=res://tools/fel21/.work/fel19-live.json python3 tools/godot_task_runner.py --task-id fel-21 --stream -- godot --headless --path . --script tools/fel19/census.gd > tools/fel21/.work/fel19-live.log 2>&1
LABYRINTH_CEL_LOOK=all FEL19_HEADLESS_JSON=res://tools/fel21/.work/fel19-fixed.json python3 tools/godot_task_runner.py --task-id fel-21 --stream -- godot --headless --fixed-fps 60 --path . --script tools/fel21/.work/control.gd > tools/fel21/.work/fel19-fixed.log 2>&1
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id fel-21 --stream -- godot --headless --fixed-fps 60 --path . --script tools/fel21/.work/census.gd > tools/fel21/.work/census.log 2>&1
python3 tools/fel21/report.py
python3 tests/test_rules_text_lint.py
```

The full trace and per-frame data are in [timeline.json](.work/timeline.json). Original source sites are in [sites.json](.work/sites.json). The reports and controls are under [tools/fel21](.). Native renderer proof and a playable inspection fixture are not applicable to this census.

## Chosen defaults

- Fixed replay uses a 60 fps engine delta and a wall-time pacer with 16.67 ms slots. The pacer leaves the production wall and presentation clocks in place. With load, individual frames can miss a slot.
- The inherited driver settles for 0.35 s headless and gives Continue and the next accepted input 15 s per take. The runner uses its standard 300 s timeout. The report uses the requested 100 ms dead-time threshold and a 16.67 ms comparison tolerance.

## Agreement with fel-19

All times and differences below are milliseconds. The two replay columns use the original fel-19 probe. The report validator compared all ten fixture IDs, cards, resolved outcomes and accepted-input witnesses across all three runs. All matched.

| Action | Published ready | Live replay ready | Fixed-60 control ready | fel-21 ready | Δ ready | Δ confirm-to-fade | Δ fade-to-ready | Within one frame |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| 4 | 2446.2 | 2407.0 | 2472.5 | 2548.3 | +102.1 | +95.6 | +6.5 | No |
| 8a | 1226.4 | 1232.3 | 1246.1 | 1258.5 | +32.1 | +16.4 | +15.7 | No |
| 8b | 1867.2 | 1873.3 | 2154.9 | 1950.0 | +82.8 | +84.5 | -1.8 | No |
| 2 | 1689.0 | 1635.8 | 1745.8 | 1724.5 | +35.5 | +62.0 | -26.5 | No |
| 6 | 1773.8 | 1802.2 | 1871.0 | 1836.0 | +62.2 | +42.3 | +19.9 | No |
| 5 | 1207.8 | 1216.0 | 1290.3 | 1279.4 | +71.6 | +41.0 | +30.6 | No |
| 7a | 1245.6 | 1212.8 | 1265.0 | 1233.4 | -12.2 | -28.4 | +16.2 | Yes |
| 7b | 2795.8 | 2742.3 | 2788.3 | 2750.1 | -45.7 | -29.7 | -16.0 | No |
| 1 | 1554.8 | 1510.2 | 1611.4 | 1614.4 | +59.6 | +53.0 | +6.6 | No |
| 3 | 1185.9 | 1123.8 | 1177.4 | 1191.1 | +5.2 | +54.6 | -49.4 | Yes |

**2/10** matched the published fel-19 result within 16.67 ms.

The published run did not fix the engine delta. Its timer and tween boundaries, the wall-clock presentation deadlines, and dispatch at the next draw boundary can land on different frames. Running the original probe under its original command shape reproduced the actions and already differed by more than one frame for seven input-ready times. Running that probe with the fixed delta and wall pacer also produced differences. The two controls show that the published wall times vary with scheduling even without the fel-21 markers. The fel-21 scene-state sampler took a median of 0.438 ms and a maximum of 1.507 ms per presentation frame.

- The largest differences before the fade were the killing blow and the back-to-back follow-up. For the killing blow, the first simulated draw was at 111.6 ms and contact was 77.4 ms later than published. Its final fade arrived 95.6 ms later and the remaining tail differed by 6.5 ms. The follow-up entered its final fade 84.5 ms later and its tail differed by −1.8 ms.
- The fixed-60 control had an additional follow-up delay. Its floating-feedback span after the attack took 162.7 ms, versus 69.8 ms in the attributed take. It also reached the end of board defeat playback at 1996.3 ms while the rail still ran to 2063.7 ms. In the attributed take the rail ended at 1842.5 ms and board defeat playback ended at 1868.2 ms. The control waited for the rail after board playback ended. The attributed take finished the rail during board playback.
- The ranged and melee deltas were concentrated before fade. The movement card and self card also had longer post-fade spans. The four-tile walk reached both the fade and acceptance earlier. The opener's small delays before and after fade added up to 32.1 ms. The table gives each phase's contribution. Published fel-19 data does not include individual await markers or frame intervals, so an exact source-level attribution of each historical delta is unavailable.

## Verified results

The headless run captured 1,204 await entries and 359 presentation samples in the tails. Across those samples every running tween was associated with a presentation target or an audio handle. No sampled interval of 100 ms or longer stayed unchanged.

```text
FEL21 ACTION 4 tail_ms=1456 dead_ms=0 gate=_animate_turn_order_alongside_defeats
FEL21 ACTION 8a tail_ms=571 dead_ms=0 gate=_animate_turn_order_alongside_defeats
FEL21 ACTION 8b tail_ms=1045 dead_ms=0 gate=_animate_player_card_resolution
FEL21 ACTION 2 tail_ms=591 dead_ms=0 gate=_animate_turn_order_alongside_defeats
FEL21 ACTION 6 tail_ms=566 dead_ms=0 gate=_animate_turn_order_alongside_defeats
FEL21 ACTION 5 tail_ms=581 dead_ms=0 gate=_animate_turn_order_alongside_defeats
FEL21 ACTION 7a tail_ms=227 dead_ms=0 gate=_animate_player_action_step
FEL21 ACTION 7b tail_ms=200 dead_ms=0 gate=_animate_player_action_step
FEL21 ACTION 1 tail_ms=598 dead_ms=0 gate=_animate_turn_order_alongside_defeats
FEL21 ACTION 3 tail_ms=297 dead_ms=0 gate=_animate_player_card_resolution
FEL21 CENSUS DONE actions=10
FEL21 REPORT PASS actions=10 outcomes=10
FEL19 CENSUS DONE actions=10 flagged=10
PASS: Rules text lint (16 existing hits)
Ran 3 tests in 0.095s
OK
```

Both fel-19 controls printed the same completion line. All three Godot runs exited successfully after the macOS `get_system_ca_certificates` diagnostic. Logs are [census.log](.work/census.log), [fel19-live.log](.work/fel19-live.log) and [fel19-fixed.log](.work/fel19-fixed.log).
