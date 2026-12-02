# fel-71 · Hero defeat playback

The hero enters the authored fall on the first displayed lethal impact. The board keeps the fallen cutout opaque on the lethal tile, and the recap waits for at least 0.35 s of the final pose. The worktree remains uncommitted.

## Confirmed cause

On base `3632f2492`, `scripts/run_scene.gd:26383` submits attack contact through the death-hold presenter. `scripts/run_scene.gd:24566` pins its `death_progress` to zero. `scripts/cutout_context.gd:73–83` selects the `death` clip, but derives its phase from that same held progress. The renderer therefore selects `death` at contact and keeps showing the preceding pose. When the blocking defeat sequence starts, `scripts/run_scene.gd:24503–24536` drives the clip from the shared cleanup clock. `scripts/combat_board_view.gd:17176–17179` fades the body, and the empty submission at `scripts/run_scene.gd:24539` retires it before the recap.

The diagnostic fixture uses the production Lightning Wisp's `blinding_arc` (Capacitor Arc), a four-point lethal hit conducted through Electrified ground that applies Shock. The per-frame traces record the actual cutout renderer's shown clip/phase, the board's body draw eligibility and tint alpha, and the displayed tile and Health. The baseline trace confirms that the clip can move late before the body disappears.

- [Before trace and check output](check_before.txt)
- [After trace and check output](check_after.txt)

## Lethal paths and acceptance

Each row uses the production resolver and an instantiated RunScene. The proof drives Pass, board movement, or card selection/confirmation. The fixture and resolver evidence are in [cases.gd](cases.gd) and the check logs. Run events outside combat clamp Health to at least one in `scripts/event_rules.gd:221`.

| Check | Route through the scene |
| --- | --- |
| `capacitor_arc` | Pass at 4 Health to Lightning Wisp. Electrified connects the hit and the resolver reports Shock 1. |
| `melee` | Pass at 1 Health to adjacent Crawler Lunge. |
| `area` | Pass to Ashen Reaver's authored Hooked Sweep. |
| `zekarion_storm` | Pass on Electrified with 4 Health. Overload's ranged hit leaves the hero alive and its Lightning Storm beat kills. |
| `iskaldra_frostbite` | End the turn on Ice. Iskaldra declares Rime Talon out of melee reach and the attached Frostbite beat kills. |
| `room_frostbite` | Pass on Ice at 1 Health in a room with the authored Frostbite rule. |
| `fire_entry` | Move from stone onto Fire at 1 Health. |
| `fire_start` | Pass with the next activation belonging to the hero and Fire already underfoot. |
| `trap` | Move directly onto an armed Fire trap at 1 Health. |
| `collision` | Pass beside a wall. The Crawler fixture isolates a zero-damage melee packet with Push 2, so the wall Collision is lethal. |
| `health_cost` | Confirm Thorn Crown Pact at 1 Health. The resolver records `card_health_cost`. |
| `fatigue` | Pass with an empty draw pile and a card in discard. The next hero activation deals lethal Fatigue. |
| `last_enemy_burst` | Target the last Crawler with Cinder Second's Fire Burst. The last enemy and hero both die and the outcome remains defeat. |
| `enemy_death_burst` | Kill the last Ember Tick with Quick Stab from the adjacent tile. Its deferred death Burst kills the hero and the outcome remains defeat. |
| `reduced_motion` | Repeat Capacitor Arc with Reduced Motion enabled. The first shown pose is phase 1. |
| `nonlethal` | Pass at 12 Health in the Wisp fixture. Actual Health loss still shows `hit`, with a living hero and no recap. |

1. The first zero-Health board submission selects `death` at phase 0. Live motion uses the existing 41-frame specification and its authored 0.64232 s duration. The checker samples every process frame through the transition.
2. The retained draw descriptor locks the tile and uses fully opaque tint. The recap waits for the remainder of the 0.35 s hold only when the ordinary playback would finish earlier. The existing recap, death-site marker, camera, and music entry points still own their presentation.
3. Popup, status, Health-bar, sound and enemy dissolve clocks stay in the existing paths. The original shared death progress still drives the Health-bar retirement. The nonlethal and simultaneous-death cases exercise their production outcomes. The existing transition tests also check terminal save clearing.
4. The existing cutout, reaction blending, and gear carry supply all poses. Native gear inspection is pending.
5. GDScript parser proof is headless. New typed arrays use typed declarations with their default empty value. List literals assigned by the fixture scripts use untyped arrays.

## Diff

- `scripts/hero_loss_playback.gd` owns the defeat pose, the authored clock, and the minimum hold.
- `scripts/run_scene.gd` installs the pose after resolving displayed damage and Burst state. It gates the three combat exits and releases the retained body at recap takeover.
- `scripts/combat_board_view.gd` advances the existing cutout viewport and keeps the retained hero tint opaque. The meteor badge function is untouched.
- `tests/run_end_recap_probe.gd` samples the live clip at its early, middle, and final poses. It previously pinned the clip to the shared cleanup progress.
- `tools/fel71/` contains the matrix, fixtures, focused suite driver, native capture kit, and the results.

During a fall, each process frame advances the existing protagonist viewport by one pose update. It stops at phase 1. The hold uses the retained board presentation, with no extra full board submissions. Outside defeat, the common render hook only checks the displayed hero's Health.

## Reproduce the headless check

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-71 && python3 tools/godot_task_runner.py --task-id fel-71 --stream -- godot --headless --max-fps 60 --path . --script tools/fel71/check.gd -- --quiet
```

Use `--case capacitor_arc,fire_entry` after the final `--` for selected fixtures. Before evidence used the same check and assets with the three production scripts read from `3632f2492` into a temporary local project view. That view used the same task runner and a separate `--path`.

## Proof for the design owner

Run this from a desktop session. The director's storm recipe runs for three rounds against the release worktree and this worktree. The additional branch capture enters Fire through the production movement UI. All use the cel look at 1920×1080 and 100% UI scale.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-71 && bash tools/fel71/capture.sh /Users/borgerding/workspace/Labyrinth.worktrees/release /private/tmp/labyrinth_codex/fel71-native
```

The expected output is `storm_release.mp4`, `storm_fel71.mp4`, `fire/fire.mp4`, each matching 10 fps `frame_*.png` sequence, and `storm_release_strip.png`, `storm_fel71_strip.png`, and `fire_strip.png`. The Fire proof contract verifies `fire/fire_impact.png`, `fire/fire_fallen.png`, and `fire/fire_recap.png`. The kit prints the actual gear signature in `fire/fire_capture.log`. To inspect a particular equipment combination, supply an approved `slot=item,slot=item` string and a fresh output directory to the same Fire runner.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-71 && python3 tools/fel71/native_fire.py /private/tmp/labyrinth_codex/fel71-native-gear "$GEAR_LOADOUT"
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-71 && python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy tests/run_end_recap_probe.gd --task-id fel-71 --expect-size 1920x1080 -- --resolution=1920x1080
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-71 && python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy tests/death_transition_probe.gd --task-id fel-71 --expect-size 1920x1080
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-71 && python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy tests/defeat_cleanup_overlap_probe.gd --task-id fel-71 --expect-size 1920x1080
```

No native paths above have been captured in this sandbox. The FFmpeg crop pipeline was exercised against the supplied storm recording and reported `FEL71 CROP SMOKE: 35 frames, strip=True`.

## Chosen defaults

The headless fixture uses seed 83, an 11×11 room, an adjacent Crawler/Wisp anchor at (4, 6), hero anchor (3, 6), 24 max Health, 25 default enemy Health, and the case-specific staging recorded in `cases.gd`. The proof uses a 15 s case limit, 0.05 timing/phase tolerance with observed boundary-frame gaps, and a 60 fps headless cap. The native cutter records at 60 fps and samples the final 3.5 s at 10 fps per the brief. Capture-only defaults are a 480×384 crop, the Fire tile's (240, 270) foot offset, the (400, 162) storm crop origin, a 1 s lead, a 0.8 s tail, and a 180 s runner limit. The existing recap probe uses a 2 s sampling deadline.

## TODO_DESIGN placeholders

None.

## Verification output

The same 16-case check exited 1 on the base and 0 on the branch. All 15 lethal cases failed on the base and passed on the branch. The nonlethal case passed on both.

| Capacitor Arc sample | Base | Branch |
| --- | --- | --- |
| First shown zero Health | Frame 000, `death` phase 0, opaque | Frame 000, `death` phase 0, opaque |
| First advancing phase | Frame 052 at 0.9816 s, phase 0.10753 | Frame 002 at 0.0373 s, phase 0.03836 |
| First sampled final pose | Frame 096 at 1.7128 s | Frame 033 at 0.6735 s |
| Body before recap | First invisible at frame 120 at 2.1129 s | Opaque through frame 132 at 2.3253 s. Recap after a 1.7264 s sampled hold. |

The bounded sampling measurements include process-frame scheduling gaps. A separate Fire-only run sampled the entry final pose at 0.6631 s and the turn-start final pose at 0.6535 s. The full matrix recorded a longer boundary frame in its Fire turn-start sample and still verified the authored phase clock and the final-pose hold.

Focused Godot output from the task runner and the rules lint follows. The complete case-level lines are in the before and after logs above.

```text
DEATH TRANSITION TEST: PASS (6 cases)
TURN ORDER LIFETIME TEST: PASS
ANIMATION STATE SUBMISSION TEST: PASS
SHARED TILE MOVEMENT TEST: PASS
PLAYER DEFEAT CONTINUITY: PASS
RR46 MIXED DEATH CLOCKS: PASS (12 blocking/overlap cases; three speeds; 12 authored event crossings)
RUN END RECAP TEST RESULT: PASS
COMBAT MUSIC INTEGRATION TEST: PASS
BOS01 RULE SCENE RESULT: PASS (170 checks, 0 failures)
TEST RESULT: PASS
FIX-12 TEST RESULT: PASS (32 checks, 0 failures)
TEST RESULT: PASS board surface presentation
HERO FACING TEST: PASS (76 checks)
OPENING BOON RECOVERY TEST RESULT: PASS
TEST RESULT: PASS — committed save/resume boundary matrix
FEL71 FOCUSED COMBAT OUTCOME FEEDBACK: PASS
FEL71 FOCUSED BATTLEFIELD RULES: PASS
FEL71 FOCUSED BOARD SURFACES: PASS
FEL71 FOCUSED FORCED MOVEMENT: PASS
FEL71 FOCUSED ENEMY ACTION CLOCK: PASS
FEL71 FOCUSED FIX-14 RULES: PASS
PASS: Rules text lint (15 existing hits)
FEL71 PARSER scripts/run_scene.gd exit=0
FEL71 PARSER scripts/hero_loss_playback.gd exit=0
FEL71 PARSER scripts/combat_board_view.gd exit=0
FEL71 PARSER tools/fel71/check.gd exit=0
FEL71 PARSER tools/fel71/cases.gd exit=0
FEL71 PARSER tools/fel71/capture_fire.gd exit=0
FEL71 PARSER tools/fel71/focused.gd exit=0
FEL71 PARSER tests/run_end_recap_probe.gd exit=0
```

The bare `TEST RESULT: PASS` above is `tests/burst_rules_test.gd`. Capture shell syntax, Python AST parsing, proof JSON parsing, and `git diff --check` also exited 0.

## Open issues

- Native capture and visual gear inspection await a desktop run. There are no visually verified broken item IDs or broken-fall frame paths to report.
- The focused combat-motion timing suite emitted `FEL71 FOCUSED COMBAT MOTION TIMING: FAIL` and `FEL71 FOCUSED CHECKS: FAIL (8 failures)` on both sides. The same four assertions failed in ordinary and Reduced Motion for card-play reward timing and the Ice-to-Fire surface overwrite. Both logs are under `/private/tmp/labyrinth_codex/` as `fel71-focused-final.log` and `fel71-focused-baseline-final.log`.
- The stock `tests/combat_feel_test.gd` timed out after 300 seconds in headless mode. With a logical post-draw boundary, the base and branch emitted the same four assertions for the hit-stop, white flash, ground overlap, and enemy dissolve integration. The branch attempt timed out after 300 seconds, and the base comparison used a 60-second bound and also timed out. Logs are `/private/tmp/labyrinth_codex/fel71-feel-focus.log` and `/private/tmp/labyrinth_codex/fel71-feel-baseline.log`.
- The final death transition run printed `ERROR: Attempt to disconnect a nonexistent connection` for a `frame_pre_draw` listener during teardown. Its six-case summary still reported PASS.

## Round 1

1. **Health-bar retirement.** In the round-0 branch, `scripts/run_scene.gd:25677` ran defeat cleanup inside the movement action. The outer movement commit at `scripts/run_scene.gd:23199` ran cleanup again on the same before/after states. The second invocation rendered a new descriptor starting at zero progress, restoring the bar after the first fade. The Fire trace records a zero-to-one rise, including round-0 frame 101 at 1.8158 s in the focused reproduction. The defeat controller now retains the maximum submitted fade progress across both calls. Paths without a shared cleanup pass, including some area hits, turn-start Fire, and turn-start Fatigue, retire the bar at handoff with the existing alpha curve and fallback frame clock. Only the HUD redraws for this fallback. The native storm's ordinary bar timeline still comes from its existing death descriptors.
2. **Quick Wits.** Base `3632f2492` reproduces `mode=combat combat_hp=0` with no rendered death pose or recap. The base skill commit at `scripts/run_scene.gd:14785` stores the result with `set_combat_state`; the draw at `scripts/combat_engine.gd:8301` can reduce Health to zero. A lethal Quick Wits commit now takes the existing terminal checkpoint path, shows Fatigue at the failed replacement draw, and runs the normal defeat handoff. The skill sweep found no second lethal ordinary-refresh commit. Encore transfers a card already in discard. Rehearsed Escape, Makeshift Tool, Ghost Stride, and Carry the Guard arm flags. Surface skills place or relocate ground without applying entry damage. Card and Empower Health costs, draws from cards, conventional activation draws, and movement onto hazards already use the card, turn, or movement resolution paths. Relic draws default to their Health-safe draw path, and the data sweep found no authored unsafe draw override.
3. **Refresh ownership.** The deferred pointer callback at `scripts/run_scene.gd:3883` could read pre-action Health through the round-0 `_board_display_state` at line 19086. That living snapshot bypassed the defeat presenter. While a defeat is active, ordinary stage refreshes preserve the submitted board, and later playback frames retain the lethal hero snapshot if an older living snapshot is supplied. The test switches the actual input router from controller to pointer 150 ms into the final-pose hold. The lifecycle test also issues a full UI refresh during the hold and verifies that it cannot open the recap early.
4. **Board departure.** Pose submission skips unavailable boards while the clock completes. Both a removed board and a freed board reached the live defeat recap in the lifecycle probe.
5. **Cancellation.** Each terminal caller carries the defeat generation from its action. The wait returns false after reset or scene departure; callers return before adopting the old result. The mounted-scene replacement probe loads seed 84 while the old Fire defeat is held and checks that it stays installed.
6. **Last Door.** The old living reset checked the combat snapshot, which Last Door empties when returning to a room. The controller now retires on that exit. The player sees the lethal hit, the fall, and the final pose, then the previous chamber with the hero alive at 1 Health and the existing Last Door notice. There is no SLAIN recap for that route.
7. **Continue.** The previous recovery loop at `scripts/run_scene.gd:31131–31227` advanced and committed the restored activation, then refreshed the terminal UI. Compact checkpoint replay now keeps the killing activation receipt in memory and plays its resolved impact before applying the lethal checkpoint. Older serialized per-action checkpoints use the existing hero-loss presentation from the saved state delta. Both formats retain the original checkpoint format and outcome.
8. **Recap proof.** The probe checks an absolute phase error of at most 0.035 against 0.20 and 0.60 and requires the exact final pose. The windowed sampler reads the phase on the captured draw. A snap directly to 1.0 fails the first two samples.

| Added check | Fixture and result expectation |
| --- | --- |
| `quick_wits` | At 1 Health, use Quick Wits with an empty draw pile. Discarding the selected card supplies the reshuffle and lethal Fatigue. Check the lethal number, hold, and recap. |
| `pointer_refresh` | Repeat Fire entry, switch to pointer during the final hold, and check zero Health, one visible body, and a single bar fade through the stage refresh. |
| `continued_checkpoint` | Save and reload the compact enemy-phase marker with a lethal Crawler activation queued. Check the replayed lethal number, hold, and recap. |
| `continued_legacy_checkpoint` | Save and reload the same activation using serialized action checkpoints. Check the lethal loss, hold, and recap. |
| `last_door` | Spend the fixture's Defiance charges and schedule a lethal Crawler hit in a connected room. Check the fall, then the living retreat with a retired defeat controller. |

The base Fire trace retains the **Movement** caption on both the last drawn body sample and the empty-board samples before the recap. The round-1 change preserves it. Minimized windows and visually hidden boards continue on the existing animation clock.

The desktop capture command above is unchanged. The Fire wrapper accepts an existing result manifest on rerun, and its proof contract still requires `fire_impact.png`, `fire_fallen.png`, and `fire_recap.png`. The supplied round-0 native captures were inspected and the round-1 native output awaits the director. [Capture kit](capture.sh)

Round-1 proof-only defaults are a 150 ms pointer switch inside the hold, a 0.10 phase board-removal sample, a seed-84 replacement run, a 1.25 s replacement observation, an 8 s lifecycle deadline, and the 0.035 early/mid recap phase tolerance. The fallback bar fade uses the existing curve and animation data. There are no new design placeholders.


### Round-1 verification

The same 21-case matrix ran against the original base, the committed round-0 implementation, and the round-1 worktree. The per-frame records include displayed clip, phase, body alpha, Health-bar alpha, Health, tile, and caption. The final check requires a real decline, no later alpha rise, and zero alpha before takeover. The native Fire defect and the review regressions fail on the round-0 implementation.

- [Original base 3632f2492](round1_base.txt) recorded 1 PASS, 20 FAIL, process exit 1.
- [Before round 1 at 09780aa6c](round1_before.txt) recorded 11 PASS, 10 FAIL, process exit 1.
- [After round 1](round1_after.txt) recorded 21 PASS, 0 FAIL, process exit 0.

The focused Godot proof used the task runner. Exact result lines from the final lifecycle, recap, transition, and related regression runs follow.

```text
FEL71 BOARD DETACHED PASS recap=true
FEL71 BOARD FREED PASS recap=true
FEL71 DEFEAT RESET PASS replaced=true refresh_respected_hold=true seed=84 recap=false
FEL71 DEFEAT LIFECYCLE: PASS
PROCESS tools/fel71/lifecycle.gd exit=0
RECAP PLAYER DEATH target_phase=0.20 shown_phase=0.1853 tolerance=0.035
RECAP PLAYER DEATH target_phase=0.60 shown_phase=0.5731 tolerance=0.035
RECAP PLAYER DEATH target_phase=1.00 shown_phase=1.0000 tolerance=0.000
RUN END RECAP: PASS
PROCESS tests/run_end_recap_probe.gd exit=0
DEATH TRANSITION TEST: PASS (6 cases)
PROCESS tests/death_transition_test.gd exit=0
PLAYER DEFEAT CONTINUITY: PASS
RR46 MIXED DEATH CLOCKS: PASS (12 blocking/overlap cases; three speeds; 12 authored event crossings)
COMBAT MUSIC INTEGRATION TEST: PASS
RUN END RECAP TEST RESULT: PASS
OPENING BOON RECOVERY TEST RESULT: PASS
TEST RESULT: PASS — committed save/resume boundary matrix
PASS: Rules text lint (15 existing hits)
FEL71 PARSER scripts/run_scene.gd exit=0
FEL71 PARSER scripts/hero_loss_playback.gd exit=0
FEL71 PARSER scripts/combat_board_view.gd exit=0
FEL71 PARSER tools/fel71/cases.gd exit=0
FEL71 PARSER tools/fel71/check.gd exit=0
FEL71 PARSER tools/fel71/lifecycle.gd exit=0
FEL71 PARSER tools/fel71/capture_fire.gd exit=0
FEL71 PARSER tests/run_end_recap_probe.gd exit=0
```

The already failing focused motion suite repeated `FEL71 FOCUSED COMBAT MOTION TIMING: FAIL` and `FEL71 FOCUSED CHECKS: FAIL (8 failures)`. Its combat outcome, battlefield, surface, forced movement, enemy action clock, and FIX-14 checks passed. The known standalone combat-feel run again timed out in headless mode, this round at 60 seconds. The additional skill UI test emitted `SKILL UI TEST: FAIL (24)` on both original base and branch, with the same diagnostic categories and run-dependent Encore durations. The scripts' existing assertions were retained. Logs are under `/private/tmp/labyrinth_codex/` with prefix `fel71-r1-`.

`bash -n tools/fel71/capture.sh`, the Python AST check for the Fire wrapper, and `git diff --check` passed. The native Fire probe and its three required still paths are unchanged. Native round-1 frame review remains with the director.

## Round 2

1. **Frostbite reset.** On `1c098eb2a`, the enemy-round continuation at `scripts/run_scene.gd:25760` resumed after the rule beat with its original `scheduled_state`. It then combined that state with the newly loaded `_run_state` to build and persist a checkpoint at lines 25806–25816. Line 25848 replaced the new combat snapshot before the old defeat-generation check at line 25937. A mounted load now advances the run generation and retires the old playback and checkpoint reservation. The enemy round tests that generation before resuming work across every suspension boundary. The new check waits for lethal Frostbite, installs a replacement combat, waits for the old Pass to return, flushes the save writer, and compares the checkpoint file and serialized `_combat_state` byte for byte.
2. **Freed board during a card.** `_adopt_hero_card` releases aim only when the board is valid. A deferred stage submission also checks board availability. Crown Pact can finish settling and open the recap when the board is freed mid-fall.
3. **Boardless settlement.** `_refresh_ui` invokes the same guarded defeat-loss settlement as the normal header refresh before opening a boardless recap. The profile write failure fixture leaves the terminal checkpoint available for the retry. After the retry, the recap shows 31 lost Embers, the saved recovery marker holds 31, and the profile records the completed loss. A second refresh leaves the profile unchanged.
4. **Legacy push onto Fire.** The synthesized loss uses the resolved checkpoint's player and facing. The fall and recap both resolve to `(2, 6)` in the new push case. Before the fix the body was pinned to `(3, 6)`.
5. **Continue queue inspection.** Continue borrows the first usable stored entry for its lethal check. The checkpoint consumer keeps the existing queue ownership and copy. The additional queue-wide duplicate used for inspection is gone.
6. **Recap probe deadline.** The native phase sampler observes the last completed draw and polls on process frames against the existing two-second wall-clock deadline. Each still retains the round-one phase assertion, including an exact final pose. A stopped draw loop now fails the probe within the existing bound.

### Generation guards by await site

| Path | Guarded suspensions |
| --- | --- |
| Pass and enemy round | Pass resolution; activation-end battlefield rule; locked hand cache; post-draw boundaries for lock feedback, checkpoint preparation, first simulation, first activation budget and playback; first enemy and hero loss feedback and defeat cleanup; per-activation playback; pacing handoff; pickup, victory cleanup, missed equipment and victory animation; reward durability; Last Door and terminal hold; turn-start Fire and Fatigue, hand draw, reward reveal, and terminal refresh. Departure checks are followed by the same generation check before the next operation. |
| Enemy step playback and battlefield rules | Intent and pacing waits, movement, attack and action animation, hero loss and Burst feedback, rule and surface effects, and defeat/order cleanup. Rule playback checks again before adopting its displayed after-state. The pacing scope also stops pending handoff, dependency, and action timing waits when invalidated. |
| Health-cost and other card resolution | Locked hand cache; staged card motion and pile handoff; primary and Echo action resolution; pile-completion frame/departure waits; Health-cost popup; enemy-loss feedback; order and defeat cleanup; hold and departure; victory cleanup, reward animation and handoff; auto-Pass before the tutorial refresh. |
| Movement and surface damage | Selected movement or illusion path; enemy-loss feedback and defeat cleanup; hold and departure; victory cleanup, reward animation, and natural playback retirement. The action-step inner waits also check before publishing a popup, surface result, or resolved frame. |
| Quick Wits and Fatigue | Discard flight; departure; Fatigue feedback; defeat cleanup; hold and departure before the terminal checkpoint is adopted; the ordinary Quick Wits draw before completing the skill UI. The Fatigue and Fire popup helpers check before rendering their settled state. |
| Continue | Frame-post-draw, departure, and the lethal checkpoint presenter before consuming or persisting the next checkpoint. The presenter checks after replayed activation playback, synthesized loss and defeat feedback, the hold, and departure. |
| Shared terminal presentation | Sampled attack and defeat frames, number contact and popup timeline waits, defeat preparation, pickup sequence, and sliced refresh before subsequent draws or UI adoption. The async reward persistence helper checks before processing the write result. |

The capture command in **Proof for the design owner** is unchanged. The Fire kit still calls for `fire_impact.png`, `fire_fallen.png`, and `fire_recap.png`. No native capture ran in this sandbox. There are no new visual gear findings or design placeholders. The new headless fixtures use seed 85 for the replacement run, a 0.10 fall phase for removal, a phase below 0.50 for the Frostbite reset, an eight-second observation bound, a 31-Ember loss, and a Fire tile at `(2, 6)`.

The added runtime checks compare integers when a suspended playback job wakes, including ordinary combat. The fall gains no new frame submissions or allocations. The resolved legacy pose is selected once during a lethal Continue.

### Round-2 verification

All four new cases ran against the round-one runtime on `1c098eb2a` before the fix. The existing 21 cases ran unchanged in the final matrix.

```bash
python3 tools/godot_task_runner.py --task-id fel-71 --stream -- godot --headless --max-fps 60 --path . --script tools/fel71/check.gd -- --case reset_mid_frostbite,boardless_defeat_retry,board_freed_health_cost,legacy_push_fire
python3 tools/godot_task_runner.py --task-id fel-71 --stream -- godot --headless --max-fps 60 --path . --script tools/fel71/check.gd -- --quiet
```

- [Before on round-one HEAD](round2_before.txt) contains each baseline failure and the script error from the freed-board case.
- [After round two](round2_after.txt) lists every path and its exact check output. All 25 passed. The expected injected persistence error appears in the settlement case. The matrix exited 0 without a script error.

The focused headless results follow. The recap samples report the observed phase for each requested still.

```text
DEATH TRANSITION TEST: PASS (6 cases)
PLAYER DEFEAT CONTINUITY: PASS
RR46 MIXED DEATH CLOCKS: PASS (12 blocking/overlap cases; three speeds; 12 authored event crossings)
FEL71 DEFEAT LIFECYCLE: PASS
COMBAT MUSIC INTEGRATION TEST: PASS
RUN END RECAP TEST RESULT: PASS
RECAP PLAYER DEATH target_phase=0.20 shown_phase=0.1825 tolerance=0.035
RECAP PLAYER DEATH target_phase=0.60 shown_phase=0.5729 tolerance=0.035
RECAP PLAYER DEATH target_phase=1.00 shown_phase=1.0000 tolerance=0.000
RUN END RECAP: PASS
TEST RESULT: PASS — committed save/resume boundary matrix
TEST RESULT: PASS — main menu resume safety
PERF03 DEFERRED PERSISTENCE RESULT: PASS (0 failures)
BOS01 RULE SCENE RESULT: PASS (170 checks, 0 failures)
BOS01 RULES TEST RESULT: PASS (421 checks, 0 failures)
BRS02 FOCUSED RESULT: PASS (442 checks; 0 failures)
PASS: Rules text lint (15 existing hits)
FEL71 PARSER scripts/run_scene.gd exit=0
FEL71 PARSER scripts/combat_pacing.gd exit=0
FEL71 PARSER scripts/run_persistence.gd exit=0
FEL71 PARSER scripts/battlefield_rules/playback.gd exit=0
FEL71 PARSER scripts/hero_loss_playback.gd exit=0
FEL71 PARSER tools/fel71/check.gd exit=0
FEL71 PARSER tools/fel71/round2_cases.gd exit=0
FEL71 PARSER tests/run_end_recap_probe.gd exit=0
```

Focused logs and the full frame trace are in `/private/tmp/labyrinth_codex/` under the `fel71-r2-` prefix. The recap probe ran headlessly. The round-zero `frame_pre_draw` teardown diagnostic reappeared in the death-transition test, which exited 0. The save/resume test also exited 0 and emitted headless teardown resource diagnostics. No full suites were run.

## Round 3

1. **One lethal result.** On `53b863563`, `scripts/run_scene.gd:25943` finished lethal Frostbite to prepare the first checkpoint. The call at line 26087 used that finished run as the base and reached `finish_combat` again. This added the room's 8 Embers a second time or evaluated Last Door after its charge was consumed. The run engine now recognizes a finished defeat and a matching Last Door combat receipt. Checkpoint preparation returns the already-finished state before staging analytics or invoking `finish_combat`. Enemy playback keeps the first completed snapshot and its save outcome, so a failed write retries that snapshot and a successful write can be reused. Defeat music reads the outcome through a side-effect-free query.
2. **Reward ownership.** On the baseline, the shared reveal at `scripts/run_scene.gd:15887` resumed after the sliced refresh and reached the finish at line 15906. The finish cleared the replacement reward's pending state and lock and wrote `reward_intro_complete`. Loaded rewards, enemy rounds, cards, and movement now pass the initiating load generation into the reveal. The reveal, sliced refresh, victory and reward animation, and reward persistence all stop before their next mutation if that generation is stale.
3. **Card ownership.** `_load_run_state` clears the hand animation slot, pending card-play receipt, and old reward/refresh bookkeeping. Replacing a run during Crown Pact's fall restores every card in the replacement hand. Quitting emits zero stale `card_played` rows.
4. **Burst ownership.** The Burst tail receives the generation of the enemy activation or Meteorfall landing. Its first feedback await and shared defeat cleanup both honor it before rendering or changing state. The fixture pauses the Burst tail at its feedback boundary using an actual lethal Ember Tick journal. The old continuation finishes without rendering a lethal snapshot or starting a fall on the replacement board.
5. **Final-pose hold.** The controller waits for `RenderingServer.frame_post_draw` after submitting phase 1.0. It checks the visible board and cutout snapshot before starting the existing 350 ms hold. A detached board can finish immediately and a 500 ms wall-clock fallback keeps headless and suspended draws bounded. The headless check withholds its logical draw signal for three frames after phase 1.0, then emits a draw receipt. The hold remains unstarted until that receipt. Native pixel proof remains with the director.
6. **Queue consumption.** Continue pops the first valid entry from its owned queue and transfers the unplayed tail into the next in-memory checkpoint. The played snapshot flows through ordinary checkpoint preparation. The persistence boundary still takes its independent save snapshot. The fixture checks that the original queue lost the first entry in place and that the saved tail is intact.

### Round-3 await ownership

| Shared helper and location | Await sites and guard |
| --- | --- |
| `_play_loaded_reward_intro`, `_play_post_combat_victory`, and `_play_reward_reveal` in `scripts/run_scene.gd` | Loaded victory return before deciding the next reward step. Victory-sequence return before releasing aim. Sliced UI refresh, both departure checks, and reveal completion before building the reveal or completing the intro. All use the initiating `_run_load_generation`. The synchronous intro finish checks the token before unlocking or saving. |
| `_refresh_ui_for_run`, `_refresh_reward_relic_bar_in_tree`, and `_reconcile_reward_skill_analytics_in_tree` in `scripts/run_scene.gd` | Relic refresh, departure, and frame-slice boundaries. Nested reconciliation checks the same load generation after the outbox persistence, departure wait, and acknowledgment persistence. Stale work cannot publish the relic UI or clear the new run's reconciliation flag. |
| `persist_reward_in_tree` in `scripts/run_persistence.gd` | Writer flush before publishing its result or touching the held-checkpoint status. It uses the caller's load generation. |
| `play_victory` and `play_reward_reveal` in `scripts/post_combat_reward_sequence.gd` | Victory layout, reduced-motion hold, normal unfurl, settle, hold, and fade. Reward layout and reveal-tween completion. The caller's bound validity predicate checks the load generation. A running stale reveal tween stops before its next process step. |
| `finish_resolved_slice` in `scripts/enemy_mechanics/burst_playback.gd` and `animate` in `scripts/meteorfall_landing_view.gd` | Enemy loss feedback and defeat cleanup before Burst-tail adoption. Meteorfall strike before cleanup, and cleanup before forwarding to the Burst tail. Both use the activation's load generation. |
| `_animate_turn_order_and_defeats_for_run` and `_animate_defeats_for_run` in `scripts/run_scene.gd` | The shared cleanup checks the passed load generation at entry and across the existing Warband, overlap, rail, sampled defeat, and prep waits. The Burst caller passes its original value all the way through. |
| `Defeat._advance` in `scripts/hero_loss_playback.gd` | The impact frame and advancing pose frames use the defeat controller's own generation. The final draw callback and bounded process-frame wait also use that defeat generation, so a reset cannot stamp the replacement controller. |

The original 25 check cases are unchanged. The new fixture defaults are replacement seed 86, an 8 s case deadline, a 31+8 Ember wallet, and three withheld logical draws. The final draw fallback is a named 500 ms wall-clock bound for an unavailable renderer. There are no new design placeholders. The fix adds no defeat pose submissions. Only active hero defeat playback subscribes to the post-draw receipt.

The native capture command in **Proof for the design owner** and the Fire contract are unchanged. The Fire kit still expects `fire_impact.png`, `fire_fallen.png`, and `fire_recap.png`. No native stills or new gear findings were produced in this sandbox.

### Round-3 verification

All seven new cases failed against `53b863563`. In the Last Door fixture, the first write is a run-checkpoint write because a successful retreat is room mode and has no terminal profile write. The other Frostbite fixture fails the initial terminal profile write. [Baseline case output](round3_before.txt)

The final branch matrix passed **32/32** with process exit 0. [Every case and its result](round3_after.txt)

```bash
python3 tools/godot_task_runner.py --task-id fel-71 --stream -- godot --headless --max-fps 60 --path . --script tools/fel71/check.gd -- --case frostbite_retry,frostbite_last_door_retry,reward_reveal_reset,lethal_card_reset,burst_cleanup_reset,final_pose_draw,continue_consumes_queue
python3 tools/godot_task_runner.py --task-id fel-71 --stream -- godot --headless --max-fps 60 --path . --script tools/fel71/check.gd -- --quiet
```

The focused Godot proof used the same task runner. Exact summaries follow.

```text
DEATH TRANSITION TEST: PASS (6 cases)
PLAYER DEFEAT CONTINUITY: PASS
RR46 MIXED DEATH CLOCKS: PASS (12 blocking/overlap cases; three speeds; 12 authored event crossings)
COMBAT MUSIC INTEGRATION TEST: PASS
RUN END RECAP TEST RESULT: PASS
RECAP PLAYER DEATH target_phase=0.20 shown_phase=0.1843 tolerance=0.035
RECAP PLAYER DEATH target_phase=0.60 shown_phase=0.5794 tolerance=0.035
RECAP PLAYER DEATH target_phase=1.00 shown_phase=1.0000 tolerance=0.000
RUN END RECAP: PASS
FEL71 DEFEAT LIFECYCLE: PASS
TEST RESULT: PASS — committed save/resume boundary matrix
PERF03 DEFERRED PERSISTENCE RESULT: PASS (0 failures)
TEST RESULT: PASS — main menu resume safety
Dragon rewards, gifts, wallet recovery and relic hooks passed.
Dragon reward feedback logic: PASS
DECK ELEMENT REWARDS: 0 failures
TEST RESULT: PASS
PROCESS tests/deferred_skill_analytics_test.gd --simulate-draw exit=0
QA145 ENEMY_PLAYBACK cancelled=true queues_pending=true adopted=true input_ok=true enemy_actions=3 expected=3
PROCESS tests/save_failure_recovery_test.gd --enemy-playback exit=0
BOS01 RULE SCENE RESULT: PASS (170 checks, 0 failures)
PASS: Rules text lint (15 existing hits)
FEL71 PARSER scripts/run_engine.gd exit=0
FEL71 PARSER scripts/run_scene.gd exit=0
FEL71 PARSER scripts/run_persistence.gd exit=0
FEL71 PARSER scripts/enemy_mechanics/burst_playback.gd exit=0
FEL71 PARSER scripts/meteorfall_landing_view.gd exit=0
FEL71 PARSER scripts/post_combat_reward_sequence.gd exit=0
FEL71 PARSER scripts/hero_loss_playback.gd exit=0
FEL71 PARSER tools/fel71/check.gd exit=0
FEL71 PARSER tools/fel71/round3_cases.gd exit=0
```

The default deferred-skill analytics invocation reported `Timed out waiting for native rendered frames; use a real renderer, not --headless.` with zero assertions run. Its supported `--simulate-draw` invocation completed 84 checks with no errors. The final matrix reported the expected checkpoint-write failures for fault injection and a Godot teardown resource diagnostic even though it exited 0. The logs and full per-frame matrix trace are under `/private/tmp/labyrinth_codex/` with prefix `fel71-r3-`. No full suites ran.
