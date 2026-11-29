# fel-22 hero input readiness

Hero input opens at the last numeric fade onset. An action with no number opens input after its last action beat. RunScene adopts the previously persisted combat checkpoint and updates the hand, card-play meter and turn order while the existing presentation continues. A forecast settles the rail. A committing input completes earlier playback before starting the next action.

## Requirements

1. Card plays and movement use the same readiness scope. The existing combat pacing overlay retains ordinary death dissolves, and the card popup timeline carries fading numbers. The scope completes tracked hand motion, pile flight, timers and Burst effects on committing input. The uninterrupted presentation keeps its original settle gap.
2. The interactive stage reads the committed combat state while retaining the old action's visual effects. Defeated rail portraits can finish dissolving with pointer, focus and tooltip interaction retired. Aim, target validation and forecasts use the committed combat state.
3. The same analytics calls emit the same payloads in the same order. No action payload field measures the animation or the input lock. `run_stats.run_seconds` still samples at the original checkpoint write boundary. The ordinary event timestamps reflect the earlier live-state adoption.
4. Card and movement checkpoint writes follow the existing format and resolved-state path. The census hashes the actual save file at input readiness. The fixture holds accumulated run play time fixed across independent Continues.

The fight-ending kill, Warband break, guided lesson and automatic pass use the original blocking path. Auto-pass proceeds through the existing exhausted-turn sequence.

## Headless census

Release tails use fel-21's published measurements. Branch tails are the time from the sampled fade submission to readiness in the same fixed simulation frame. Milliseconds are rounded to match the console output. The savings compare those reported tails.

| Action | Release tail (ms) | Branch tail (ms) | Saving (ms) | Branch tail (frames) |
|---|---:|---:|---:|---:|
| 4 Killing blow | 1456 | 0 | 1456 | 0 |
| 8a Back-to-back opener | 571 | 3 | 568 | 0 |
| 8b Back-to-back follow-up | 1045 | 0 | 1045 | 0 |
| 2 Ranged | 591 | 0 | 591 | 0 |
| 6 Movement card | 566 | 0 | 566 | 0 |
| 5 Self card | 581 | 0 | 581 | 0 |
| 7a One-tile walk | 227 | 0 | 227 | 0 |
| 7b Four-tile walk | 200 | 0 | 200 | 0 |
| 1 Melee | 598 | 0 | 598 | 0 |
| 3 Area attack | 297 | 0 | 297 | 0 |

The fixed A/B matched first feedback and the recorded beat starts within one simulation frame for all ten cases. All ten actual checkpoint hashes matched. Release and the original fel-22 base share the same tracked `scripts/`, `scenes/` and `data/` at `3124de009` and `8438550eb`. The headless control disables the hero scope through the probe host to exercise that legacy gate. The native movie driver uses a release archive.

```text
FEL22 CENSUS DONE takes=10 failures=0
FEL22 PARITY DONE actions=10 failures=0 checkpoint_matches=10
FEL22 ACTION 4 tail_ms=4 release_tail_ms=1456
FEL22 CENSUS DONE takes=1 failures=0
```

The last two lines are the reduced-motion witness. The matching frame count was zero. See [branch timeline](.work/branch/timeline.json), [control timeline](.work/baseline/timeline.json) and [reduced-motion timeline](.work/reduced/timeline.json).

## Interrupt and aim witnesses

Each cell checks the resolved follow-up combat state by serialized SHA-256, the committed rail, cleared death silhouettes and expired popups. The two aim runs left the current popup samples intact. Case 4's death reached frame 27 naturally, with the rail settled for the forecast. Case 1 left the melee feedback playing while aiming.

| Action | +0 ms | +150 ms | +400 ms |
|---|---|---|---|
| 4 | PASS | PASS | PASS |
| 8a | PASS | PASS | PASS |
| 8b | PASS | PASS | PASS |
| 2 | PASS | PASS | PASS |
| 6 | PASS | PASS | PASS |
| 5 | PASS | PASS | PASS |
| 7a | PASS | PASS | PASS |
| 7b | PASS | PASS | PASS |
| 1 | PASS | PASS | PASS |
| 3 | PASS | PASS | PASS |

```text
FEL22 MATRIX DONE takes=30 failures=0
FEL22 AIM 4 PASS
FEL22 AIM 1 PASS
FEL22 AIM DONE takes=2 failures=0
```

The final matrix emitted thirty pass lines with zero script errors or warnings. See the [matrix log](.work/final/matrix.log), [interrupt timeline](.work/final/matrix/timeline.json) and [aim timeline](.work/aim-forecast/aim/timeline.json).

## Blocking exceptions and focused checks

| Exception | Control frame | Branch frame | Endpoint |
|---|---:|---:|---|
| Fight-ending kill | 287 | 287 | Reward |
| Warband break | 311 | 311 | Reward |
| Guided tutorial | 98 | 98 | First play lesson |
| Auto-pass | 72 | 72 | Enemy round start |

```text
FEL22 EXCEPTIONS DONE checks=4 failures=0
FEL22 FOCUSED input checks=61 failures=0
FEL22 FOCUSED input+pacing checks=2099 failures=0
FEL22 FOCUSED rail checks=934 failures=0
TEST RESULT: PASS — committed save/resume boundary matrix
MOVEMENT UNDO RESULT: 0 failures
Ran 25 tests in 36.302s
OK
PASS: Rules text lint (16 existing hits)
FEL22 MOVIE DRY RUN PASS release=3124de009fcb03810ed9e367958c0fa4b54b0a41 actions=4,8a,1 takes=eager,patient fps=60
```

See the [exception log](.work/exception-check.log), [exception witness](.work/exception-check/exceptions/exceptions.json), [focused pacing log](.work/pacing-input-clean.log), [rail log](.work/rail.log), [save/resume log](.work/save-resume-final.log) and [movement undo log](.work/movement-undo.log). The exception, save/resume and undo runs printed Godot resource cleanup diagnostics at exit. The save/resume witness also exercises intentional storage failures.

## Files

- `scripts/run_scene.gd` and `scripts/hero_action_playback.gd` implement state adoption, input entry points, presentation ownership and interruption.
- `scripts/combat_pacing.gd`, `scripts/combat_playback_samples.gd` and `scripts/maquette_cutout_runtime/death_sequence.gd` retain and retire existing death and feedback samples.
- `scripts/turn_order_slots.gd` retires defeated portrait interactions. `scripts/hand_fan_container.gd`, `scripts/card_consumption_effect.gd` and `scripts/ember_reward_feedback.gd` expose existing animation completion paths to the hero action scope.
- `scripts/movement_undo_button.gd` completes the previous walk's trailing playback before applying an accepted undo.
- `tools/fel22/` contains the census, interrupt, aim, exception, focused and movie drivers with their Godot sidecars and capture contract.

## Headless commands

Run from `/Users/borgerding/workspace/Labyrinth.worktrees/fel-22`.

```bash
bash tools/fel22/headless.sh census
bash tools/fel22/headless.sh matrix
bash tools/fel22/headless.sh aim
bash tools/fel22/headless.sh exceptions
FEL22_PROOF_ROOT="$PWD/tools/fel22/.work/final" bash tools/fel22/headless.sh matrix
FEL22_PROOF_ROOT="$PWD/tools/fel22/.work/aim-forecast" bash tools/fel22/headless.sh aim
FEL22_PROOF_ROOT="$PWD/tools/fel22/.work/launcher-check" FEL22_ACTION=4 bash tools/fel22/headless.sh census
FEL22_PROOF_ROOT="$PWD/tools/fel22/.work/exception-check" bash tools/fel22/headless.sh exceptions
python3 tools/godot_task_runner.py --task-id fel-22 --stream -- godot --headless --path . --script tools/fel22/focused.gd
python3 tools/godot_task_runner.py --task-id fel-22 --timeout 480 --stream -- godot --headless --path . --script tools/fel22/focused.gd
python3 tools/godot_task_runner.py --task-id fel-22 --stream -- godot --headless --path . --script tools/fel22/focused.gd -- --rail
python3 tools/godot_task_runner.py --task-id fel-22 --stream -- godot --headless --path . --script tests/save_resume_boundary_test.gd
python3 tools/godot_task_runner.py --task-id fel-22 --stream -- godot --headless --path . --script tests/movement_undo_test.gd
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --audit-only --output-dir tools/fel22/.work/python-audit
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir tools/fel22/.work/python-default
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir tools/fel22/.work/python-default-final
python3 tests/test_godot_task_runner.py GodotTaskRunnerTests.test_killing_runner_mid_godot_test_leaves_no_godot_child
python3 tests/test_approved_content_manifest.py
bash tools/fel22/movie.sh --dry-run
```

The reduced-motion killing blow uses the same census driver.

```bash
LABYRINTH_CEL_LOOK=all FEL22_MODE=census FEL22_ACTION=4 FEL22_REDUCED=1 FEL22_OUTPUT="$PWD/tools/fel22/.work/reduced" python3 tools/godot_task_runner.py --task-id fel-22 --stream -- godot --headless --path . --fixed-fps 60 --script tools/fel22/census.gd
```

## Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-22 && bash tools/fel19/native.sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-22 && bash tools/fel22/movie.sh
```

The first command emits its native capture directory under `tools/fel19/captures/`. Check each measured tail against 50 ms and confirm zero still runs. The second emits six paired 1920×1080-per-side MP4s under `tools/fel22/.work/native.*/`, with release on the left and branch on the right. Each retains both audio tracks. The killing blow, continuous back-to-back pair and fixture 12 melee have an eager take and a two-second patient take. The release clips use the pinned `3124de009` source. Window-server access is unavailable in this sandbox.

## Chosen defaults

- The hero scope advances tracked tweens by up to 60 seconds when finishing them synchronously. This is an internal completion step.
- The headless A/B uses a 60 fps simulation clock for presentation and hit-stop. The frame pacer and Continue structure come from fel-19 and fel-21. The maximum witness budget is 900 simulation frames. The 40-Continue matrix has a 1,800-second runner timeout.
- Fixture 12's melee aim take replaces a spare hand card with a second Quick Stab so the surviving target can be aimed at. The auto-pass witness stages one play and zero Movement. The Warband witness uses the shipped command, retreat and break fields.
- The fixture follow-up driver uses the first legal target when a planned follow-up card supplies no target tile. It uses the existing keyboard Pass binding when the plan supplies no follow-up card.

No `TODO_DESIGN_*` placeholders were needed.

## Open issues

- Native captures, visual review, the ≤50 ms native tail check and the zero-still-run check await the design owner's windowed session.
- The Python default group audited 59 modules and selected 23. The final run printed `Ran 196 tests in 104.084s` and `FAILED (failures=3)`. The approved-content Godot smoke timed out inside the group, then passed in isolation with `Ran 1 test in 50.823s` and `OK`. Ten expected Godot sidecars for existing fel-19/fel-21 scripts are missing from the tracked base. The runner cancellation test reported `Child did not start` in the group and on isolated retry. The timing-history writer encountered read-only Git metadata. See the [default group log](.work/python-default-final.log), [approved-content retry](.work/approved-content-retry.log) and [cancellation retry](.work/runner-retry.log).

## Feedback 1 — committed presentation state

Reviewed baseline `752b522a3`. The input-ready point, authored clocks, save format and analytics call sites stay in place.

### Root causes and fixes

1. The Burst FIFO advanced only when a death frame submitted. An interrupt could skip that submission, so the next action sampled the outgoing journal's pre-Burst durability. Interrupt and natural retirement now advance the cursor to the full committed journal and discard cached snapshots. Interrupted death playback cannot reopen the journal.
2. The death refund computed a presentation budget after adoption had already cleared the payment adjustment. It then installed that budget over the committed Card Plays meter. Adoption and retirement clear the temporary budget, and a refund after adoption can pulse and cue without writing counts. Ember feedback uses the same boundary.
3. A sampled sequence retained a callable that captured the sampler itself. The scene also lacked an exit path for the hero scope and its suspended continuations. The scope owns its samplers and waits. The sampler uses a bound method for its frame subscription and a weak link back to the scope. On departure the scope disconnects those subscriptions and unwinds suspended callers without rendering or cueing. The scene invalidates its rail writer and clears the old scope on tree exit, combat replacement and leaving combat.
4. Burn was already reflected in the sound router at adoption. The trailing action step then routed the pre-payment deck through it again. After adoption, all trailing deck updates use the committed deck while contact and death effects keep their authored sound clocks. Retirement settles the sound router's comparison baseline.
5. The dissolving portrait kept its enemy key for rendering. Controller candidate enumeration treated the key as sufficient even after the portrait's pointer interactions had been retired. Enumeration now uses the same committed actor predicate as pointer hover and inspection.

### Trailing-beat audit

| Beat or presentation state | Committing interrupt | Natural overlap and read-only input | Combat departure or scene exit |
| --- | --- | --- | --- |
| Floating numbers, resource pop-ups and push-contact text | Close the popup timeline and remove its overlays. Contact and cue identity does not carry into the next action. | The existing popup timeline owns fade and contact identity. Aim and inspection use the committed snapshot. | Unwind the wait and clear popup, companion and contact state. |
| Post-action settle, frame waits and delayed draw requests | Complete the existing waits synchronously. Draw requests use the committed revision once. | Existing clocks run to their authored completion. The router reads the draw revision monotonically. | Unsubscribe timers and frame signals. Unwinding the draw wait suppresses its cue. |
| Turn-order reflow and portrait dissolve | Invalidate the old rail writer and settle the visible entries to the committed order. | The rail keeps its motion. A forecast settles the rail alone before drawing. Controller and pointer interaction exclude a defeated portrait at adoption. | Invalidate the writer before unwinding, kill its tweens and clear its cached presentation. |
| Retained and sampled death, Burst and terrain destruction | Close the Burst journal at the committed cursor, discard cached durability and remove death and terrain overlays. | Death and terrain animate on the original clocks. Their effects and cues retain their own samples. The interactive board and HUD read committed HP, Block, status, terrain and visibility. | Disconnect and release sampled playback. Clear retained deaths, surfaces, contact state and the local Burst cursor. |
| Card flight and Burn or consume visuals | Finish proxy tweens and release the proxies. Pile counts and deck contents come from committed state. | Existing flight and consume visuals continue while the committed hand and piles accept input. The same committed deck feeds sound to avoid a duplicate exhaust. | Unwind proxy waits and kill outstanding tweens. The departing scene removes the proxies, or a live scene releases them during combat cleanup. |
| Staged draw and hand-close slide | Finish proxy motion and the close slide, then reveal the committed hand. | The staged proxies and slide can finish with the same card layout while the committed hand owns navigation and selection. | Clear staged hand bookkeeping and the slide when retaining the scene. Scene teardown releases their controls. |
| Card Plays and Ember feedback | Finish pulses, clear temporary counters and refresh from committed state. | Authored labels, pulses and reward cues continue. Old snapshots can no longer rewrite a number or budget after adoption. | Unwind reward waits and kill tracked label and pulse tweens. Restore surviving controls to their baseline. |
| Ground feedback, actor pose, tile stamps and pickup effects | End the old render scope, clear active stamps and settle the board and HUD from the committed snapshot. Inventory is already committed. | Movement and pickup cosmetics finish on their clocks over the committed interactive board. Forecast HUD uses the current interactive presentation. | Clear contact, transit and acquisition state. Release detached FX or discard them with the scene. |

### Changed files

- `scripts/run_scene.gd` — committed meters and audio, hero playback retirement and abandonment, and rail and board handoff.
- `scripts/hero_action_playback.gd` and `scripts/combat_playback_samples.gd` — scoped wait and sampler lifetime.
- `scripts/enemy_mechanics/burst_playback.gd` — terminal cursor reconciliation.
- `scripts/turn_order_slots.gd` — committed controller candidates.
- `scripts/ember_reward_feedback.gd` and `scripts/umbra_movement_view.gd` — register gain motion and collision waits with the hero scope.
- `tools/fel22/result.md` — feedback implementation and proof. The focused reproduction lives in the ignored proof directory. This round adds no permanent test.

### Proof commands

```sh
export LABYRINTH_CEL_LOOK=all
export FEL22_PROOF_ROOT="$PWD/tools/fel22/.work/feedback1/final"
FEL22_FEEDBACK_SIDE=before python3 tools/godot_task_runner.py --task-id fel-22 --timeout 480 --stream -- godot --headless --path . --fixed-fps 60 --script tools/fel22/.work/feedback1/probe.gd
FEL22_FEEDBACK_SIDE=after python3 tools/godot_task_runner.py --task-id fel-22 --timeout 480 --stream -- godot --headless --path . --fixed-fps 60 --script tools/fel22/.work/feedback1/probe.gd
FEL22_FEEDBACK_SIDE=live FEL22_DEFECT=3 FEL22_LIVE_EXIT=1 python3 tools/godot_task_runner.py --task-id fel-22 --timeout 180 --stream -- godot --headless --path . --fixed-fps 60 --script tools/fel22/.work/feedback1/probe.gd
bash tools/fel22/headless.sh census
bash tools/fel22/headless.sh matrix
bash tools/fel22/headless.sh aim
bash tools/fel22/headless.sh exceptions
python3 tools/godot_task_runner.py --task-id fel-22 --timeout 480 --stream -- godot --headless --path . --script tools/fel22/focused.gd
python3 tools/godot_task_runner.py --task-id fel-22 --stream -- godot --headless --path . --script tools/fel22/focused.gd -- --rail
python3 tools/godot_task_runner.py --task-id fel-22 --stream -- godot --headless --path . --script tests/save_resume_boundary_test.gd
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir tools/fel22/.work/feedback1/final/python-default
```

The `before` command ran on the untouched worktree. It is kept here to reproduce the baseline when run on that revision. The probe registers a test-only sampler with a one-second deadline so the teardown checks can observe a pending sample at every offset.

### Focused defect witnesses

The baseline Burst failure reproduces at +0 ms. At +150 and +400 ms the old Burst has already advanced far enough to avoid the stale snapshot in this fixture. The other four defects reproduce at each offset.

```text
FEL22 FIX 1 before=FAIL after=PASS
FEL22 FIX 2 before=FAIL after=PASS
FEL22 FIX 3 before=FAIL after=PASS
FEL22 FIX 4 before=FAIL after=PASS
FEL22 FIX 5 before=FAIL after=PASS
```

```text
FEL22 PROBE 1 before at_ms=0 FAIL displayed=13 engine=5 frame=38
FEL22 PROBE 1 before at_ms=150 PASS
FEL22 PROBE 1 before at_ms=400 PASS
FEL22 PROBE 2 before at_ms=0 FAIL meter=3 engine=2
FEL22 PROBE 2 before at_ms=150 FAIL meter=3 engine=2
FEL22 PROBE 2 before at_ms=400 FAIL meter=3 engine=2
FEL22 PROBE 3 before at_ms=0 FAIL sampler_alive=true scope_alive=true
FEL22 PROBE 3 before at_ms=150 FAIL sampler_alive=true scope_alive=true
FEL22 PROBE 3 before at_ms=400 FAIL sampler_alive=true scope_alive=true
FEL22 PROBE 4 before at_ms=0 FAIL exhaust_requests=2
FEL22 PROBE 4 before at_ms=150 FAIL exhaust_requests=2
FEL22 PROBE 4 before at_ms=400 FAIL exhaust_requests=2
FEL22 PROBE 5 before at_ms=0 FAIL defeated actor remained a candidate
FEL22 PROBE 5 before at_ms=150 FAIL defeated actor remained a candidate
FEL22 PROBE 5 before at_ms=400 FAIL defeated actor remained a candidate
FEL22 PROBES before failures=13
```

```text
FEL22 PROBE 1 after at_ms=0 PASS
FEL22 PROBE 1 after at_ms=150 PASS
FEL22 PROBE 1 after at_ms=400 PASS
FEL22 PROBE 2 after at_ms=0 PASS
FEL22 PROBE 2 after at_ms=150 PASS
FEL22 PROBE 2 after at_ms=400 PASS
FEL22 PROBE 3 after at_ms=0 PASS
FEL22 PROBE 3 after at_ms=150 PASS
FEL22 PROBE 3 after at_ms=400 PASS
FEL22 PROBE 4 after at_ms=0 PASS
FEL22 PROBE 4 after at_ms=150 PASS
FEL22 PROBE 4 after at_ms=400 PASS
FEL22 PROBE 5 after at_ms=0 PASS
FEL22 PROBE 5 after at_ms=150 PASS
FEL22 PROBE 5 after at_ms=400 PASS
FEL22 PROBES after failures=0
```

```text
FEL22 PROBE 3 live at_ms=0 PASS
FEL22 PROBE 3 live at_ms=150 PASS
FEL22 PROBE 3 live at_ms=400 PASS
FEL22 PROBES live failures=0
```

See the [baseline log](.work/feedback1/before.log), [fixed probe log](.work/feedback1/final/aftermath-proof.log) and [live combat exit log](.work/feedback1/final/live-proof.log). The extra live-exit take printed an ObjectDB warning for one preparation coroutine. The verbose run listed no leaked hero scope or sampler, and both instance IDs were invalid at all three offsets.

### Census, parity and unchanged paths

The branch measured a 0 ms tail for all ten actions. Authored first feedback and beat starts stayed within one fixed-60-fps frame, with byte-identical checkpoints in all ten comparisons.

```text
FEL22 ACTION 4 tail_ms=0 release_tail_ms=1456
FEL22 ACTION 8a tail_ms=0 release_tail_ms=571
FEL22 ACTION 8b tail_ms=0 release_tail_ms=1045
FEL22 ACTION 2 tail_ms=0 release_tail_ms=591
FEL22 ACTION 6 tail_ms=0 release_tail_ms=566
FEL22 ACTION 5 tail_ms=0 release_tail_ms=581
FEL22 ACTION 7a tail_ms=0 release_tail_ms=227
FEL22 ACTION 7b tail_ms=0 release_tail_ms=200
FEL22 ACTION 1 tail_ms=0 release_tail_ms=598
FEL22 ACTION 3 tail_ms=0 release_tail_ms=297
FEL22 CENSUS DONE takes=10 failures=0 output=/Users/borgerding/workspace/Labyrinth.worktrees/fel-22/tools/fel22/.work/feedback1/final/branch/timeline.json
FEL22 PARITY 4 PASS
FEL22 PARITY 8a PASS
FEL22 PARITY 8b PASS
FEL22 PARITY 2 PASS
FEL22 PARITY 6 PASS
FEL22 PARITY 5 PASS
FEL22 PARITY 7a PASS
FEL22 PARITY 7b PASS
FEL22 PARITY 1 PASS
FEL22 PARITY 3 PASS
FEL22 PARITY DONE actions=10 failures=0 checkpoint_matches=10
```

```text
FEL22 AIM 4 PASS
FEL22 AIM 1 PASS
FEL22 AIM DONE takes=2 failures=0 output=/Users/borgerding/workspace/Labyrinth.worktrees/fel-22/tools/fel22/.work/feedback1/final/aim/timeline.json
```

```text
FEL22 EXCEPTION victory PASS release_frame=287 branch_frame=287 release=reward branch=reward
FEL22 EXCEPTION warband PASS release_frame=311 branch_frame=311 release=reward branch=reward
FEL22 EXCEPTION tutorial PASS release_frame=98 branch_frame=98 release=first_play_spent branch=first_play_spent
FEL22 EXCEPTION auto PASS release_frame=72 branch_frame=72 release=enemy round started after natural aftermath branch=enemy round started after natural aftermath
FEL22 EXCEPTIONS DONE checks=4 failures=0
```

Headless traces are in [baseline](.work/feedback1/final/baseline/timeline.json), [branch](.work/feedback1/final/branch/timeline.json), [aim](.work/feedback1/final/aim/timeline.json) and [exceptions](.work/feedback1/final/exceptions/exceptions.json). No native captures were run in this round.

### Focused suites and save/resume

```text
focused
FEL22 FOCUSED input checks=61 failures=0
COMBAT ACTION PACING SUITE: complete
COMBAT PACING REGRESSION SUITE: complete
FEL22 FOCUSED input+pacing checks=3622 failures=0
rail
TURN ORDER STILL PORTRAITS: PASS (6 identities + Unknown Presence; rail + landing strip; 30 processed frames)
FEL22 FOCUSED rail checks=934 failures=0
save
TEST RESULT: PASS — committed save/resume boundary matrix
ui
Ran 25 tests in 10.389s
OK
text
Ran 3 tests in 0.092s
OK
PASS: Rules text lint (16 existing hits)
Hits by rule: sentence_start=1, pronoun=11, hedge=0, semicolon=2, spaced_dash=0, article=0, vocabulary=2, cut_vocabulary=0
python
INPUT GROUP default: always run
INPUT GROUP default: no change filter; run everything
INPUT GROUP default: no change filter; run everything
INPUT GROUP default: no change filter; run everything
Ran 196 tests in 53.324s
FAILED (failures=2)
INPUT GROUP TIME default: 23 modules; 154.739 module-seconds; 53.023s maximum attributed shard work
```

The Python failures are present in the base. The sidecar test reports ten missing tracked fel-19/fel-21 UIDs, and the runner cancellation test reports `Child did not start`. The existing save/resume and exception runners printed engine cleanup diagnostics, and the save witness exercised intentional storage failures. The isolated macOS runners reported a system certificate diagnostic at startup. The focused defect run emitted no script errors or warnings.

See the [pacing and input log](.work/feedback1/final/focused-proof.log), [rail log](.work/feedback1/final/rail-proof.log), [save log](.work/feedback1/final/save-proof.log) and [Python default log](.work/feedback1/final/python-proof.log). No full suite ran.

### Teardown while the card still holds input

These six supplemental takes start the offset clock when the scope first appears, before the input-ready point. They use the same ObjectDB checks for scene exit and for leaving combat in the live scene.

```sh
LABYRINTH_CEL_LOOK=all FEL22_FEEDBACK_SIDE=pre_ready FEL22_DEFECT=3 FEL22_PRE_READY_EXIT=1 python3 tools/godot_task_runner.py --task-id fel-22 --timeout 180 --stream -- godot --headless --path . --fixed-fps 60 --script tools/fel22/.work/feedback1/probe.gd
LABYRINTH_CEL_LOOK=all FEL22_FEEDBACK_SIDE=pre_ready_live FEL22_DEFECT=3 FEL22_PRE_READY_EXIT=1 FEL22_LIVE_EXIT=1 python3 tools/godot_task_runner.py --task-id fel-22 --timeout 180 --stream -- godot --headless --path . --fixed-fps 60 --script tools/fel22/.work/feedback1/probe.gd
```

```text
FEL22 PROBE 3 pre_ready at_ms=0 PASS
FEL22 PROBE 3 pre_ready at_ms=150 PASS
FEL22 PROBE 3 pre_ready at_ms=400 PASS
FEL22 PROBES pre_ready failures=0
FEL22 PROBE 3 pre_ready_live at_ms=0 PASS
FEL22 PROBE 3 pre_ready_live at_ms=150 PASS
FEL22 PROBE 3 pre_ready_live at_ms=400 PASS
FEL22 PROBES pre_ready_live failures=0
```

### Interrupt matrix

Each next action matched its uninterrupted serialized combat state and checkpoint. Each rail was committed, with no lingering deaths or pop-ups. The matrix emitted zero script errors or warnings.

```text
FEL22 INTERRUPT 4 at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 4 at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 4 at_ms=400 PASS state rail death popups
FEL22 INTERRUPT 8a at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 8a at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 8a at_ms=400 PASS state rail death popups
FEL22 INTERRUPT 8b at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 8b at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 8b at_ms=400 PASS state rail death popups
FEL22 INTERRUPT 2 at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 2 at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 2 at_ms=400 PASS state rail death popups
FEL22 INTERRUPT 6 at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 6 at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 6 at_ms=400 PASS state rail death popups
FEL22 INTERRUPT 5 at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 5 at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 5 at_ms=400 PASS state rail death popups
FEL22 INTERRUPT 7a at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 7a at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 7a at_ms=400 PASS state rail death popups
FEL22 INTERRUPT 7b at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 7b at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 7b at_ms=400 PASS state rail death popups
FEL22 INTERRUPT 1 at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 1 at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 1 at_ms=400 PASS state rail death popups
FEL22 INTERRUPT 3 at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 3 at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 3 at_ms=400 PASS state rail death popups
FEL22 MATRIX DONE takes=30 failures=0 output=/Users/borgerding/workspace/Labyrinth.worktrees/fel-22/tools/fel22/.work/feedback1/final/matrix/timeline.json
```

See the [matrix trace](.work/feedback1/final/matrix/timeline.json) and [matrix log](.work/feedback1/final/matrix-proof.log).

### Defaults and open issues

The only new chosen default is the focused probe’s one-second debug sample deadline. There are no `TODO_DESIGN_` placeholders. Native captures are deferred to the design owner. The Python failures and engine diagnostics are recorded above.

## Feedback 2 — patch 5 integration

The inputs are `codex/fel-22` at `5877d1fc4` and `codex/release` at `1e56b4fbf`. The sandbox rejected `git merge --no-ff --no-commit codex/release` before it could write the merge state.

```text
fatal: update_ref failed for ref 'ORIG_HEAD': cannot lock ref 'ORIG_HEAD': Unable to create '/Users/borgerding/workspace/Labyrinth/.git/worktrees/fel-22/ORIG_HEAD.lock': Operation not permitted
```

The eight conflicts were reproduced with read-only, file-level merging. The release archive plus the combined fel-22 files is in [the proof project](.work/patch5/project/). The archived file inventory uses both merge bases, `3124de009` and `dd988754e`, whose changes from their common ancestor are disjoint. The two shared scripts outside RunScene combine automatically. The hand container's click resolution and hover geometry use the release code without a manual edit.

| Conflict in `scripts/run_scene.gd` | Resolution |
| --- | --- |
| 9743 · Run load | Invoke both `_abandon_hero_playback()` and `_controller_dpad.stop_dpad()`. Tree exit also stops both. |
| 22472 · Move resolution | Keep the scoped abandonment and readiness boundary. Compute release's post-combat board before the death await, using the already resolved move outcome. |
| 22610 · Card flight and resolution | Keep the interruptible departure lead. Surround the single card-resolution call with release's settled combat snapshot and clear it immediately afterward. Keep the single pile-completion wait and draw-SFX drain on the original fel-22 tail. With no hero scope, the pile completion remains blocking. |
| 22648 · Card outcome and terminal board | Keep fel-22's readiness guard and release's post-combat board snapshot before aftermath. Evaluate the outcome from the same committed state used as the settled playback snapshot. Terminal results never create a hero scope. |
| 23636 · Sampled frames | Keep release's enemy number-contact wait and clock rebase. The hero-only finish can jump to the terminal frame. |
| 24016 · End of card playback | Keep release's last-kill settle bypass and fel-22's interruptible settle elsewhere. Keep fel-22's remaining-step check so compound cards and echoes arm only on the final beat. |
| 27151 · Board submission | Retain fel-22's committed interactive board and trailing overlays. Wrap both board submission paths with release's hitch tracing. |
| 29423 · Pickup FX | Keep release's pickup trail and reward beam. Track their tweens in the hero scope and make the retract wait interruptible. An uninterrupted pickup still holds its icon through the retract. |

The merged drag proof exposed an empty-hand controller handoff. Early adoption could show the analog cursor while board focus was still active. Confirm then returned focus to the hand, but the empty-hand branch skipped hiding the cursor and clearing the board focus. The RunScene resolution clears both in that branch. The pointer and hover paths are unchanged.

Once the worktree's Git metadata is writable, apply the tested RunScene resolution to the actual uncommitted merge. The first command is expected to stop on the reported conflicts.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-22
git merge --no-ff --no-commit codex/release
cp tools/fel22/.work/patch5/run_scene/resolved.gd scripts/run_scene.gd
git add scripts/run_scene.gd tools/fel22/movie.sh tools/fel22/result.md
git diff --name-only --diff-filter=U
git rev-parse --verify MERGE_HEAD
```

The native movie command uses the commit from the sibling release worktree. It archives that commit into the capture directory with an independent import cache.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-22
bash tools/fel22/movie.sh --release-worktree ../release
```

```text
FEL22 MOVIE DRY RUN PASS release=1e56b4fbfa4aa5640401969d2bcdcf89cbeed22f actions=4,8a,1 takes=eager,patient fps=60
```

### Headless proof commands

```sh
proof="$PWD/tools/fel22/.work/patch5"
project="$proof/project"
release="$proof/release-reference"
runner=(python3 tools/godot_task_runner.py --task-id fel-22 --stream)
"${runner[@]}" --timeout 420 -- godot --headless --path "$project" --import
FEL22_PROOF_ROOT="$proof/logs/fel22-census" bash "$project/tools/fel22/headless.sh" census
FEL22_PROOF_ROOT="$proof/logs/fel22-matrix" bash "$project/tools/fel22/headless.sh" matrix
FEL22_PROOF_ROOT="$proof/logs/fel22-exceptions" bash "$project/tools/fel22/headless.sh" exceptions
"${runner[@]}" -- godot --headless --path "$project" --script res://tests/save_resume_boundary_test.gd
"${runner[@]}" --timeout 480 -- godot --headless --path "$project" --script res://tools/fel22/focused.gd
"${runner[@]}" -- godot --headless --path "$project" --script res://tools/fel22/focused.gd -- --rail
"${runner[@]}" -- godot --headless --path "$project" --script res://tests/suites/full_scene_card_drag_program.gd
"${runner[@]}" -- godot --headless --path "$release" --script res://tests/suites/full_scene_card_drag_program.gd
"${runner[@]}" -- godot --headless --path "$project" --script res://tools/pol85/repeat_probe.gd
FEL28_CASE=shadow FEL28_OUTPUT="$proof/logs/fel28-shadow" "${runner[@]}" -- godot --headless --path "$project" --script res://tools/fel28/probe.gd
FEL28_CASE=shadow FEL28_OUTPUT="$proof/logs/fel28-release-shadow" "${runner[@]}" -- godot --headless --path "$release" --script res://tools/fel28/probe.gd
FEL28_REVIEW_CASE=turn_start_final FEL28_OUTPUT="$proof/logs/fel28-turn-start" "${runner[@]}" -- godot --headless --path "$project" --script res://tools/fel28/review_regressions.gd
LABYRINTH_CEL_LOOK=all FEL22_FEEDBACK_SIDE=patch5 FEL22_DEFECT=4 "${runner[@]}" -- godot --headless --path "$project" --fixed-fps 60 --script res://tools/fel22/.work/patch5_feedback_probe.gd
(cd "$project" && python3 tests/test_ui_identity_lint.py && python3 tests/test_rules_text_lint.py)
(cd "$project" && PYTHONDONTWRITEBYTECODE=1 python3 tools/run_python_suite.py --changed-since HEAD --shards 4 --output-dir "$proof/logs/python-merge")
(cd "$release" && PYTHONDONTWRITEBYTECODE=1 python3 tools/run_python_suite.py --changed-since HEAD --shards 4 --output-dir "$proof/logs/python-release")
```

### Focused and integration results

```text
FEL22 EXCEPTION victory PASS release_frame=289 branch_frame=290 release=reward branch=reward
FEL22 EXCEPTION warband PASS release_frame=313 branch_frame=313 release=reward branch=reward
FEL22 EXCEPTION tutorial PASS release_frame=98 branch_frame=98 release=first_play_spent branch=first_play_spent
FEL22 EXCEPTION auto PASS release_frame=72 branch_frame=72 release=enemy round started after natural aftermath branch=enemy round started after natural aftermath
FEL22 EXCEPTIONS DONE checks=4 failures=0
FEL22 AIM 4 PASS
FEL22 AIM 1 PASS
FEL22 AIM DONE takes=2 failures=0 output=/Users/borgerding/workspace/Labyrinth.worktrees/fel-22/tools/fel22/.work/patch5/logs/fel22-aim/aim/timeline.json
TEST RESULT: PASS — committed save/resume boundary matrix
FEL22 FOCUSED input checks=61 failures=0
COMBAT ACTION PACING SUITE: complete
COMBAT PACING REGRESSION SUITE: complete
FEL22 FOCUSED input+pacing checks=3240 failures=0
TURN ORDER STILL PORTRAITS: PASS (6 identities + Unknown Presence; rail + landing strip; 30 processed frames)
FEL22 FOCUSED rail checks=934 failures=0
FEL28 shadow fixture before=1 after=1 PASS
FEL28 shadow rail_reflow before=0 after=0 PASS
FEL28 shadow death_to_victory_frames before=4 after=2 PASS
FEL28 shadow prepared_during_victory before=1 after=1 PASS
FEL28 TURN_START_FINAL rail_reflow=0 PASS
POL85 DPAD REPEAT PASS targets=179
FEL22 PROBE 4 patch5 at_ms=0 PASS
FEL22 PROBE 4 patch5 at_ms=150 PASS
FEL22 PROBE 4 patch5 at_ms=400 PASS
FEL22 PROBES patch5 failures=0
FEL22 FOCUS arrow=false cursor=false region=hand focused=true intent=-1 selected=-1 lock=false hand=[]
TEST RESULT: PASS
Ran 25 tests in 92.847s
OK
Ran 3 tests in 2.098s
OK
PASS: Rules text lint (16 existing hits)
FEL22 SIDECAR INVENTORY release PASS
FEL22 SIDECAR INVENTORY merged PASS
```

The [proof logs](.work/patch5/logs/) include the exact task-runner output and traces. The macOS certificate diagnostic is present in both candidate and release runs. The save and victory tools also report engine cleanup diagnostics. The two executable source copies of the resolution have SHA-256 `aba0ce634f31559151a120cb486a5c2eecde84558702208ce85a8054ddb06c1e`.

### Drag proof

The unmodified drag suite ran 253 assertions on the release reference and the final candidate. The initial candidate failed the empty-hand controller assertion, and the first post-fix rerun timed out under concurrent proof load. The focused trace and the later full drag run both passed.

```text
release-drag
MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253
TEST RESULT: PASS
drag
MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253
ERROR: Controller card resolution should clear the shared arrow and return focus to the hand
TEST RESULT: FAIL (1 failure(s))
focus-trace-final
FEL22 FOCUS arrow=false cursor=false region=hand focused=true intent=-1 selected=-1 lock=false hand=[]
TEST RESULT: PASS
drag-quiet
MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253
TEST RESULT: PASS
```

The last run used the same test entry point with task-runner `--timeout 480`. See the [final drag log](.work/patch5/logs/drag-quiet.log) and [release drag log](.work/patch5/logs/release-drag.log).

### Final census and parity

Both controls used the prepared release cel-look assets. The final candidate retained a 0 ms input-ready tail in each case. First feedback and the tracked beat starts matched within a frame.

```text
FEL22 ACTION 4 tail_ms=0 release_tail_ms=1456
FEL22 ACTION 8a tail_ms=0 release_tail_ms=571
FEL22 ACTION 8b tail_ms=0 release_tail_ms=1045
FEL22 ACTION 2 tail_ms=0 release_tail_ms=591
FEL22 ACTION 6 tail_ms=0 release_tail_ms=566
FEL22 ACTION 5 tail_ms=0 release_tail_ms=581
FEL22 ACTION 7a tail_ms=0 release_tail_ms=227
FEL22 ACTION 7b tail_ms=0 release_tail_ms=200
FEL22 ACTION 1 tail_ms=0 release_tail_ms=598
FEL22 ACTION 3 tail_ms=0 release_tail_ms=297
FEL22 CENSUS DONE takes=10 failures=0 output=/Users/borgerding/workspace/Labyrinth.worktrees/fel-22/tools/fel22/.work/patch5/logs/fel22-census-final/branch/timeline.json
FEL22 PARITY 4 PASS
FEL22 PARITY 8a PASS
FEL22 PARITY 8b PASS
FEL22 PARITY 2 PASS
FEL22 PARITY 6 PASS
FEL22 PARITY 5 PASS
FEL22 PARITY 7a PASS
FEL22 PARITY 7b PASS
FEL22 PARITY 1 PASS
FEL22 PARITY 3 PASS
FEL22 PARITY DONE actions=10 failures=0 checkpoint_matches=10
```

See the [final census log](.work/patch5/logs/census-final.log), [control timeline](.work/patch5/logs/fel22-census-final/baseline/timeline.json) and [candidate timeline](.work/patch5/logs/fel22-census-final/branch/timeline.json).

### Final interrupt matrix

The merged candidate passed all 30 state-hash, rail, death and pop-up checks with zero script errors or warnings.

```text
FEL22 INTERRUPT 4 at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 4 at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 4 at_ms=400 PASS state rail death popups
FEL22 INTERRUPT 8a at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 8a at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 8a at_ms=400 PASS state rail death popups
FEL22 INTERRUPT 8b at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 8b at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 8b at_ms=400 PASS state rail death popups
FEL22 INTERRUPT 2 at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 2 at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 2 at_ms=400 PASS state rail death popups
FEL22 INTERRUPT 6 at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 6 at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 6 at_ms=400 PASS state rail death popups
FEL22 INTERRUPT 5 at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 5 at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 5 at_ms=400 PASS state rail death popups
FEL22 INTERRUPT 7a at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 7a at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 7a at_ms=400 PASS state rail death popups
FEL22 INTERRUPT 7b at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 7b at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 7b at_ms=400 PASS state rail death popups
FEL22 INTERRUPT 1 at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 1 at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 1 at_ms=400 PASS state rail death popups
FEL22 INTERRUPT 3 at_ms=0 PASS state rail death popups
FEL22 INTERRUPT 3 at_ms=150 PASS state rail death popups
FEL22 INTERRUPT 3 at_ms=400 PASS state rail death popups
FEL22 MATRIX DONE takes=30 failures=0 output=/Users/borgerding/workspace/Labyrinth.worktrees/fel-22/tools/fel22/.work/patch5/logs/fel22-matrix-final/matrix/timeline.json
```

See the [final matrix log](.work/patch5/logs/matrix-final.log) and [timeline](.work/patch5/logs/fel22-matrix-final/matrix/timeline.json).

### Headless import

The first two 420-second attempts timed out while scanning the archive and updating scan actions. The cache audit found 41 generated CSV translation artifacts omitted by the Git archive. The final attempt copied those existing files from the clean release worktree, matched the release import-source timestamps and reused its filesystem index.

```sh
python3 tools/godot_task_runner.py --task-id fel-22 --timeout 900 --stream -- godot --headless --path "$project" --import
python3 tools/godot_task_runner.py --task-id fel-22 --stream -- godot --headless --path "$project" --check-only --script res://scripts/run_scene.gd
```

```text
FEL22 IMPORT CACHE restored_translations=41
FEL22 IMPORT CACHE CURRENT
FEL22 IMPORT exit=0 script_errors=0
```

The direct RunScene parser check also exited 0. See the [import log](.work/patch5/logs/import-warm.log), [cache recovery](.work/patch5/logs/import-cache-recovery.log) and [parser log](.work/patch5/logs/parser.log).

### Python default group

The release reference passed all 196 tests. The candidate’s four-shard runs hit timeouts in the approved-content pack, program-suite subprocess and cancellation checks, and one shard-feedback timing check. The most recent four-shard run reported only the 30-second approved-content pack timeout. The same 23 default modules passed with one shard after import finished. No assertion or test timeout was changed. Neither completed reference run nor the passing candidate run reported a test failure. Both reported the read-only Git timing-cache diagnostic.

```sh
(cd "$project" && PYTHONDONTWRITEBYTECODE=1 python3 tools/run_python_suite.py --changed-since HEAD --shards 1 --output-dir "$proof/logs/python-serial")
```

```text
release-python
INPUT GROUP default: always run
SELECTED MODULES: 23 of 59
INPUT GROUP default: no change filter; run everything
SELECTED MODULES: 1 of 1
INPUT GROUP default: no change filter; run everything
SELECTED MODULES: 1 of 1
INPUT GROUP default: no change filter; run everything
SELECTED MODULES: 1 of 1
Ran 196 tests in 46.517s
OK
python-post-import
INPUT GROUP default: always run
SELECTED MODULES: 23 of 59
INPUT GROUP default: no change filter; run everything
SELECTED MODULES: 1 of 1
INPUT GROUP default: no change filter; run everything
SELECTED MODULES: 1 of 1
INPUT GROUP default: no change filter; run everything
SELECTED MODULES: 1 of 1
Ran 196 tests in 86.231s
FAILED (failures=1)
OK
python-serial
INPUT GROUP default: always run
SELECTED MODULES: 23 of 59
INPUT GROUP default: no change filter; run everything
SELECTED MODULES: 1 of 1
INPUT GROUP default: no change filter; run everything
SELECTED MODULES: 1 of 1
INPUT GROUP default: no change filter; run everything
SELECTED MODULES: 1 of 1
Ran 196 tests in 101.395s
OK
```

See the [release default group](.work/patch5/logs/release-python.log), [four-shard timeout](.work/patch5/logs/python-post-import.log) and [passing candidate default group](.work/patch5/logs/python-serial.log). No full suite or native capture ran.

## Feedback 3 — newer input owns focus

Built on `9a4a2eb15`. The controller's hand and board Confirm handlers now capture the combat input revision before awaiting the action. Both continuations check that revision before changing focus. Pointer motion and accepted focus activity, presses including repeat and Confirm, and movement from a held stick advance the revision. A release, an idle cursor refresh and playback frames leave it alone. The pickup's original trail and retract still finish on their own clocks.

The pickup probe used input readiness as its observation deadline. It now watches for the trail and then for the associated trail, icon or reduced-motion receipt to leave the tree, with a bounded wait. The controller route checks a stationary take and a second take that holds D-pad right during the retract. The second take checks the immediate tile change, the visible cursor and board focus after the trail, and one further repeat step from the same hold.

The changed files are `scripts/run_scene.gd`, `tests/item_pickup_probe.gd` and this report. The 12-second pickup observation bound preserves the probe's existing timeout. The additional repeat witness has a 1.5-second test-only deadline. No design placeholders were needed.

```sh
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id fel-22 --stream -- godot --headless --path . --fixed-fps 60 --script tests/item_pickup_probe.gd -- --controller-hand-only
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id fel-22 --stream -- godot --headless --path . --fixed-fps 60 --script tests/item_pickup_probe.gd
python3 tools/godot_task_runner.py --task-id fel-22 --timeout 480 --stream -- godot --headless --path . --script tools/fel22/focused.gd
python3 tools/godot_task_runner.py --task-id fel-22 --stream -- godot --headless --path . --script tools/fel22/focused.gd -- --rail
python3 tools/godot_task_runner.py --task-id fel-22 --stream -- godot --headless --path . --script tests/save_resume_boundary_test.gd
FEL22_PROOF_ROOT="$PWD/tools/fel22/.work/feedback3" bash tools/fel22/headless.sh exceptions
python3 tools/godot_task_runner.py --task-id fel-22 --stream -- godot --headless --path . --script tools/pol85/repeat_probe.gd
python3 tools/godot_task_runner.py --task-id fel-22 --timeout 480 --stream -- godot --headless --path . --script tests/suites/full_scene_card_drag_program.gd
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
PYTHONDONTWRITEBYTECODE=1 python3 tools/run_python_suite.py --changed-since HEAD --shards 1 --output-dir tools/fel22/.work/feedback3/python-default
```

Native proof for the design owner remains the existing movie command.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-22 && bash tools/fel22/movie.sh --release-worktree ../release
```

### Headless results

The before take used the final focused probe with the RunScene source from `9a4a2eb15`. It observed the moved cursor during the retract before the old Confirm returned focus to the hand. The stationary take is included in both runs.

[pickup-repro-before-final log](.work/feedback3/pickup-repro-before-final.log)

```text
ITEM PICKUP CONTROLLER RETRACT: FAIL
ERROR: Finishing the pickup keeps the moved board cursor visible and the hand unfocused
ERROR: The held D-pad moves the board cursor again after the trail finishes
ITEM PICKUP PROBE: FAIL
```

[pickup-repro-after-final log](.work/feedback3/pickup-repro-after-final.log)

```text
ITEM PICKUP CONTROLLER RETRACT: PASS
ITEM PICKUP PROBE: PASS
```

[focused log](.work/feedback3/focused.log)

```text
FEL22 FOCUSED input checks=61 failures=0
COMBAT ACTION PACING SUITE: complete
COMBAT PACING REGRESSION SUITE: complete
FEL22 FOCUSED input+pacing checks=2865 failures=0
```

[rail log](.work/feedback3/rail.log)

```text
TURN ORDER STILL PORTRAITS: PASS (6 identities + Unknown Presence; rail + landing strip; 30 processed frames)
FEL22 FOCUSED rail checks=934 failures=0
```

[exceptions log](.work/feedback3/exceptions.log)

```text
FEL22 EXCEPTION victory PASS release_frame=286 branch_frame=286 release=reward branch=reward
FEL22 EXCEPTION warband PASS release_frame=313 branch_frame=313 release=reward branch=reward
FEL22 EXCEPTION tutorial PASS release_frame=98 branch_frame=98 release=first_play_spent branch=first_play_spent
FEL22 EXCEPTION auto PASS release_frame=72 branch_frame=72 release=enemy round started after natural aftermath branch=enemy round started after natural aftermath
FEL22 EXCEPTIONS DONE checks=4 failures=0
```

[save log](.work/feedback3/save.log)

```text
TEST RESULT: PASS — committed save/resume boundary matrix
```

[dpad log](.work/feedback3/dpad.log)

```text
POL85 DPAD REPEAT PASS targets=179
```

[drag log](.work/feedback3/drag.log)

```text
MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253
TEST RESULT: PASS
```

[ui log](.work/feedback3/ui.log)

```text
Ran 25 tests in 5.277s
OK
```

[text log](.work/feedback3/text.log)

```text
Ran 3 tests in 1.777s
OK
PASS: Rules text lint (16 existing hits)
```

[python-default log](.work/feedback3/python-default.log)

```text
INPUT GROUP default: always run
SELECTED MODULES: 23 of 59
OK
INPUT GROUP default: no change filter; run everything
SELECTED MODULES: 1 of 1
INPUT GROUP default: no change filter; run everything
SELECTED MODULES: 1 of 1
INPUT GROUP default: no change filter; run everything
SELECTED MODULES: 1 of 1
Ran 196 tests in 94.184s
OK
```

The Python runner reported the read-only timing-cache diagnostic after passing. The task-local Godot startup reported the macOS certificate diagnostic. The exception, save and drag probes emitted engine cleanup diagnostics. The save witness also injects storage failures. No native or full project suite ran.

The complete pickup probe still fails six headless inspection assertions reproduced with the original RunScene and probe from `9a4a2eb15`. One is `Pointer can hit the actual floating pickup` and five are `Controller inspection keeps the selected pickup identity`. The final complete probe passes the retract witness and reports no failure for the normal controller hand return, pickup transfers, reduced-motion receipts or movement-card hand. See the [baseline complete probe](.work/feedback3/pickup-full-before.log) and [final complete probe](.work/feedback3/pickup-full-final.log).

## Round 4

1. The combat input revision follows accepted navigation and actions, actual cursor movement, pointer activity at the router threshold or handoff, and reachable native GUI traversal. A programmatic focus grab does not advance it. The awaited hand and board Confirm continuations still restore focus when newer input left no usable hand, control or cursor.
2. Prismatic Instinct captures the input revision before surface playback. Its deferred return to Abilities checks that revision when it runs. The same guard covers Quick Wits and Encore after their card motion. An open Abilities popover retains the user's current control or restores the same skill tile after its controls rebuild.
3. Controller layout refresh captures the input revision when queued. It still refreshes the target and geometry after newer input, keeping the stick's virtual position.
4. A D-pad repeat reacquires a replaced Turn Clock portrait by actor before choosing the next portrait. Removal of the actor still ends that hold.
5. The pickup probe waits for the cues to leave the tree, then restores the existing 12-second input-unlock assertion. An injected stuck lock fails the assertion.

Changed files are `scripts/run_scene.gd`, `scripts/contextual_combat_prompt.gd`, `tests/item_pickup_probe.gd` and this report. The Windows typed-array audit found no new typed-array assignments. The repro scripts and logs live in the ignored [Round 4 proof directory](.work/round4/). No design placeholders were needed.

### Focus callback audit

- The hand and board Confirm continuations check revision and whether newer input acquired usable focus. Room door and NPC routes return from their awaits without a combat focus continuation.
- Surface placement, instant skill commits, Quick Wits, Encore and skill selection cancel check the revision for the deferred Abilities return. Skill choice initial and return focus, Abilities palette initial and restored focus, hand skill selection and discard-pile selection also check it.
- Controller hand layout and modal layout callbacks retain newer cursor coordinates. Modal focus recovery, opening the map and guided focus preparation check the queued revision. The guided lesson entered by a card or move uses the action's captured revision for its deferred prompt focus. The selected-card forecast callback presents previews and does not request GUI focus.
- Turn Clock and board candidate focus are synchronous during navigation and recovery. Reward reveal, room dialogue, merchant trade and Character skill-tree setup have their own screen focus paths.

### Before and after

The baseline repro loaded RunScene and the pickup probe copied from `67d916a0e`. The candidate replay used the same gestures and witnesses. The rail comparison triggers production rail reconciliation on the repeat tick. A second take uses a real non-final Quick Stab kill and delivers the repeat on the first tick after the surviving portrait detaches. The shadow Umbral Snare take observed the bomb's floor tile becoming hidden as auto-Pass reduced the radius from three tiles to two. With the 1 px mouse sample, the baseline stayed in the board region with its analog cursor hidden. The candidate returned to the hand. A separate retract take removed the focus and cursor, then injected a wheel press that advanced the revision without acquiring focus. The hand return still ran. Native Tab reached a real neighboring button and advanced the revision. An unbound key left it alone.

```text
FEL22R4 input before=<axis=board,mouse=board,programmatic_delta=1> after=<axis=hand,mouse=hand,programmatic_delta=0> PASS
FEL22R4 surface before=<confirm_lock=true,opened_during_lock=true,behind_popover=1,focus=SkillSigil,in_popover=false> after=<confirm_lock=true,opened_during_lock=true,behind_popover=0,focus=SkillStatusTile_prismatic_instinct,in_popover=true> PASS
FEL22R4 layout before=<selected=1,same_tile=true,tick_moved=true,retained=false,delta=(-4.333313, 0.0)> after=<selected=1,same_tile=true,tick_moved=true,retained=true,delta=(0.0, 0.0)> PASS
FEL22R4 rail before=<held_before=true,detached=true,same_actor_replacement=true,held_after=false,advanced=false> after=<held_before=true,detached=true,same_actor_replacement=true,held_after=true,advanced=true> PASS
FEL22R4 unlock before=<caught_stuck=false> after=<caught_stuck=true> PASS
FEL22R4 PASS findings=5
R4 EXTRA rail killed=true,animated=true,held_before=true,detached=true,same_actor_replacement=true,held_after=false,previous=enemy:enemy_2,current=enemy:enemy_2
R4 EXTRA rail killed=true,animated=true,held_before=true,detached=true,same_actor_replacement=true,held_after=true,previous=enemy:enemy_2,current=player:player
R4 EXTRA fallback injected=true,noted=true,no_new_focus=true,region=hand
R4 EXTRA gui unbound_key_ignored=true,tab_noted=true,tab_focused_neighbor=true
```

[Baseline raw log](.work/round4/before.log) · [Candidate raw log](.work/round4/after.log) · [Comparison](.work/round4/comparison.log) · [Live kill baseline](.work/round4/live-rail-before.log) · [Live kill candidate](.work/round4/live-rail-after.log) · [Snare baseline](.work/round4/snare-before.log) · [Snare candidate](.work/round4/snare-after.log) · [Focus fallback and GUI input](.work/round4/fallback.log)

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-22 && LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id fel-22 --stream -- godot --headless --path . --fixed-fps 60 --script tools/fel22/.work/round4/repro_before.gd -- --baseline > tools/fel22/.work/round4/before.log 2>&1
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-22 && LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id fel-22 --stream -- godot --headless --path . --fixed-fps 60 --script tools/fel22/.work/round4/repro.gd > tools/fel22/.work/round4/after.log 2>&1
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-22 && python3 tools/fel22/.work/round4/compare.py
```

### Focused checks

| Check | Observed result | Log |
|---|---|---|
| Input and pacing | `FEL22 FOCUSED input checks=61 failures=0` / `COMBAT ACTION PACING SUITE: complete` / `COMBAT PACING REGRESSION SUITE: complete` / `FEL22 FOCUSED input+pacing checks=2786 failures=0` | [Pacing](.work/round4/pacing.log) |
| Turn Clock | `TURN ORDER STILL PORTRAITS: PASS (6 identities + Unknown Presence; rail + landing strip; 30 processed frames)` / `FEL22 FOCUSED rail checks=934 failures=0` | [Rail](.work/round4/rail.log) |
| Save and resume | `TEST RESULT: PASS — committed save/resume boundary matrix` | [Save](.work/round4/save.log) |
| Movement undo | `MOVEMENT UNDO RESULT: 0 failures` | [Undo](.work/round4/movement.log) |
| Controller pickup | `ITEM PICKUP CONTROLLER RETRACT: PASS` / `ITEM PICKUP PROBE: PASS` | [Controller pickup](.work/round4/pickup-hand.log) |
| Complete pickup | `ITEM PICKUP CONTROLLER RETRACT: PASS` / `ITEM PICKUP PROBE: FAIL` | [Complete pickup](.work/round4/pickup-full.log) |
| D-pad repeat | `POL85 DPAD REPEAT PASS targets=179` | [Repeat](.work/round4/dpad.log) |
| Card drag and controller focus | `MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253` / `TEST RESULT: PASS` | [Drag](.work/round4/drag-final.log) |
| Controller combat sweep | `CARD MODE SWEEP: 742 combat frames checked` / `CONTROLLER SCREEN SWEEP: PASS (0 findings)` | [Combat sweep](.work/round4/sweep-combat-final.log), [report](.work/round4/sweep_combat.json) |
| Controller tutorial sweep | `CONTROLLER SCREEN SWEEP: PASS (0 findings)` | [Tutorial sweep](.work/round4/sweep-tutorial-navigation.log), [report](.work/round4/sweep_tutorial_navigation.json) |
| Grimoire focus return | `GRIMOIRE SEARCH PROBE RESULT: PASS` | [Grimoire](.work/round4/grimoire.log) |
| UI identity lint | `Ran 25 tests in 4.562s` / `OK` | [UI lint](.work/round4/ui-lint.log) |
| Rules text lint | `Ran 3 tests in 0.062s` / `OK` / `PASS: Rules text lint (16 existing hits)` | [Rules text](.work/round4/rules-text.log) |

```text
FEL22 EXCEPTION victory PASS release_frame=287 branch_frame=286 release=reward branch=reward
FEL22 EXCEPTION warband PASS release_frame=315 branch_frame=314 release=reward branch=reward
FEL22 EXCEPTION tutorial PASS release_frame=98 branch_frame=98 release=first_play_spent branch=first_play_spent
FEL22 EXCEPTION auto PASS release_frame=72 branch_frame=72 release=enemy round started after natural aftermath branch=enemy round started after natural aftermath
FEL22 EXCEPTIONS DONE checks=4 failures=0
```

The [exception log](.work/round4/exceptions.log) and [timing JSON](.work/round4/exceptions/exceptions.json) record the blocking witnesses. The controller-only and full pickup runs emitted their isolated `item_pickup_proof_1920x1080_v4` directories in the logs. Native images are pending.

The complete headless pickup probe repeated the six round 3 inspection failures. One was `Pointer can hit the actual floating pickup` and five were `Controller inspection keeps the selected pickup identity`. The transfers, retract checks and unlock assertions emitted no failures. The extra targeting check printed `INT03 TARGETING PROBE: FAIL (8 states; headless semantics only)` on both revisions, with the same six state failures. The skill UI test is intended for a renderer. Its headless invocation printed `SKILL UI TEST: FAIL (23)` on both revisions. These runs also reported macOS certificate and Godot cleanup diagnostics. The save matrix deliberately injects storage errors. [Targeting baseline](.work/round4/targeting-before.log) · [Targeting candidate](.work/round4/targeting.log) · [Skill UI baseline](.work/round4/skills-before.log) · [Skill UI candidate](.work/round4/skills.log)

The default Python group used one shard. The sole failure was `test_killing_runner_mid_godot_test_leaves_no_godot_child` with `AssertionError: False is not true : Child did not start`. Round 0 recorded the same failure. The isolated retry failed at the same assertion. The suite also reported a read-only Git timing-cache write. [Python default](.work/round4/python-default.log) · [Isolated retry](.work/round4/python-runner-retry.log)

```text
INPUT GROUP default: always run
SELECTED MODULES: 23 of 59
Ran 196 tests in 151.963s
FAILED (failures=1)
Ran 1 test in 5.131s
FAILED (failures=1)
```

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-22 && PYTHONDONTWRITEBYTECODE=1 python3 tools/run_python_suite.py --changed-since HEAD --shards 1 --output-dir tools/fel22/.work/round4/python-default
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-22 && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=tests python3 -m unittest test_godot_task_runner.GodotTaskRunnerTests.test_killing_runner_mid_godot_test_leaves_no_godot_child
```

### Proof for the design owner

The round 3 movie command is unchanged. The visible differences should be confined to the affected inputs. Abilities keeps the popover focus during placement, one-tick stick movement survives the layout refresh, a held D-pad keeps moving on the rebuilt Turn Clock, and ignored motion no longer prevents the usual hand return. A player who waits during the movie takes sees the existing beats.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-22 && bash tools/fel22/movie.sh --release-worktree ../release
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-22 && LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy --timeout 120 --expect-size 1920x1080 --proof-contract tests/proof_contracts/hand_card_focus.json --result-manifest tools/fel22/.work/round4/hand-focus-native.json tests/hand_card_focus_probe.gd --task-id fel-22
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-22 && LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy --timeout 120 --expect-size 1920x1080 --result-manifest tools/fel22/.work/round4/pickup-native.json tests/item_pickup_probe.gd --task-id fel-22
```

The movie driver prints its capture directory under `tools/fel22/.work/native.*/`. The renderer probes write their capture paths into the manifests. The sandbox has no window server.

### Chosen defaults

The local repro uses an inherited 60 fps frame pacer, a 270-frame witness bound, a 0.5 left-stick sample and inherited pickup and rail fixtures. The 0.43 right-stick sample and 1 px mouse delta are the review cases. The 12-second pickup deadline is inherited. The native probe runner commands allow 120 seconds per probe. No player-facing values were chosen.

## Round 4 fix round (R5)

The six review cases reproduced locally on `58ccf2121` before editing. Combat navigation and the input router share an activity predicate. An accepted stick sample claims the revision before physics. An ignored axis or idle bumper leaves both the revision and the pointer handoff alone. The drag cancellation route uses its existing activity threshold. Neutral samples still clear the controller stick without claiming input.

Late focus requests check the current focus scope and the input revision. Combat popovers keep native focus inside their controls. When newer input has a usable endpoint, the older continuation leaves it alone. An empty hand returns to the hero tile while Movement or an ability remains and focuses Pass when neither remains. The existing drag assertion now checks the hero-tile return required by this round.

Implementation files are `scripts/controller_navigation.gd`, `scripts/input_router.gd`, `scripts/run_scene.gd`, `scripts/grimoire_panel.gd` and `scripts/modal_menu_focus.gd`. The changed assertion is in `tests/suites/card_drag_play_suite.gd`. The static typed-array audit found no new Windows hazards.

### Review repros

The [baseline races](.work/round5/races-before.log) and [baseline edges](.work/round5/edges-before.log) use the review fixtures on the unchanged checkout. The candidate uses [races](.work/round5/races-final.log), [an isolated stick take](.work/round5/stick-final.log), and [edges](.work/round5/edges-final.log). The combined candidate replay reused a scene after Pass and missed the Quick Stab ready-tail observation. The isolated take reached that window and injected the same sample before completing playback and advancing physics.

```text
FEL22R5 1 PASS Tab stayed inside Abilities and focused ActivateSelectedSkill
FEL22R5 2 PASS the last bomb returned to the hero tile in normal and reduced motion, and an empty turn focused Pass
FEL22R5 3 PASS left-stick X 0.70 advanced the revision before physics and the old Confirm kept board focus
FEL22R5 4 PASS the Wait/Pass post-draw callback left the newer Tab focus on EnemyIntentToggle
FEL22R5 5 PASS idle RB left the revision unchanged and the old Confirm returned to the hand
FEL22R5 6 PASS right-stick X 0.43 left pointer modality active after the real mouse handoff
FEL22R4 PASS findings=5
```

Commands below run from the fel-22 worktree. Each Godot command uses `python3 tools/godot_task_runner.py --task-id fel-22 --stream -- godot --headless --path .` as its prefix. The replay scripts are scratch files under `.work/`, so the repository gains no new permanent test.

| Witness | Arguments after the prefix |
|---|---|
| Six baseline cases | `--fixed-fps 60 --script tools/fel22/.work/round5/races.gd`, then `--fixed-fps 60 --script tools/fel22/.work/round5/edges.gd` at `58ccf2121` |
| Candidate Tab and Pass | `--fixed-fps 60 --script tools/fel22/.work/round5/races_debug.gd -- --skip-stick` |
| Candidate stick timing | `--fixed-fps 60 --script tools/fel22/.work/round5/races_debug.gd -- --stick-only` |
| Candidate empty hand, bumper and handoff | `--fixed-fps 60 --script tools/fel22/.work/round5/edges.gd` |
| Rule B scopes | `--fixed-fps 60 --script tools/fel22/.work/round5/focus_sweep.gd` and `--fixed-fps 60 --script tools/fel22/.work/round5/focus_extra.gd` |
| Round 4 replay | `--fixed-fps 60 --script tools/fel22/.work/round4/repro.gd` |

These replay and sweep commands use `LABYRINTH_CEL_LOOK=all`. The [comparison script](.work/round5/compare.py) checks the recorded state and focus endpoints before printing the result lines.

### Focus audit and Rule B sweep

- **Cards and movement pickups.** Hand and board Confirm, controller aim cancel and Empower refresh, targeting layout, and movement pickup returns share the late-focus and usable-endpoint checks. Card flights and item pickup cues have no independent focus grab.
- **Wait/Pass.** The post-draw refresh uses the revision from controller Pass. The guided completion prompt uses the same input revision for the tutorial phase it opens.
- **Skills.** Surface placement, instant skills, Quick Wits, Encore, selection cancel, the hand and discard selectors, and the skill-choice and Abilities open and return callbacks use the scoped focus checks. The Character tree and reset callbacks check the active scope. Abilities repairs a rebuilt focus owner within the popover.
- **Other combat popovers and layouts.** Hand layout, modal layout, map, Grimoire and pause preserve newer valid focus. Their controller or keyboard focus remains within the active combat popover. The existing noncombat room and section-map navigation routes retain their repeat behavior.
- **Event and pre-battle.** The event presents its choice and result controls synchronously. Result beat completion leaves that focus in place, and dismissal recovers the current screen after the fade. Pre-battle entry seeds its preferred control only when the dossier lacks an owner. The opening-hand completion checks the combat endpoint after input unlocks. Guided completion preserves the lesson's own focus.

The sweep ran production actions and printed the final visible control or cursor at each path. `hand_card_N` is the visible card with logical controller hand focus. [Core sweep](.work/round5/focus_sweep-delivery.log) · [Character and guided sweep](.work/round5/focus_extra-delivery.log)

```text
FEL22R5 B card-hand-confirm-and-layout PASS focus=none cursor=targeting scope=combat_or_room reached=true
FEL22R5 B card-board-confirm PASS focus=hand_card_1 cursor=none scope=combat_or_room reached=true
FEL22R5 B card-aim-cancel PASS focus=none cursor=board scope=combat_or_room reached=true
FEL22R5 B item-pickup-movement-confirm PASS focus=hand_card_2 cursor=none scope=combat_or_room reached=true
FEL22R5 B last-item-confirm PASS focus=none cursor=board scope=combat_or_room reached=true
FEL22R5 B empty-hand-no-actions-pass PASS focus=PassPreviewChip cursor=board scope=combat_or_room reached=true
FEL22R5 B wait-pass-post-draw PASS focus=none cursor=board scope=combat_or_room reached=true
FEL22R5 B quick-wits-selection-focus PASS focus=SkillHandSelectionCard_0 cursor=none scope=combat_or_room reached=true
FEL22R5 B quick-wits-after-card-motion PASS focus=SkillSigil cursor=board scope=combat_or_room reached=true
FEL22R5 B encore-discard-pile-focus PASS focus=@Button@1602 cursor=none scope=PileScrim reached=true
FEL22R5 B encore-after-card-motion PASS focus=SkillSigil cursor=board scope=combat_or_room reached=true
FEL22R5 B instant-skill-return PASS focus=SkillSigil cursor=board scope=combat_or_room reached=true
FEL22R5 B surface-placement-return PASS focus=SkillSigil cursor=none scope=combat_or_room reached=true
FEL22R5 B surface-selection-cancel PASS focus=SkillSigil cursor=board scope=combat_or_room reached=true
FEL22R5 B skill-choice-open PASS focus=CancelSkillChoice cursor=none scope=SkillChoiceScrim reached=true
FEL22R5 B skill-choice-return PASS focus=SkillSigil cursor=board scope=combat_or_room reached=true
FEL22R5 B abilities-open-tab-and-layout PASS focus=SkillStatusTile_encore cursor=none scope=SkillStatusScrim reached=true
FEL22R5 B abilities-close PASS focus=SkillSigil cursor=board scope=combat_or_room reached=true
FEL22R5 B pile-open PASS focus=CloseButton cursor=none scope=PileScrim reached=true
FEL22R5 B pile-close PASS focus=none cursor=board scope=combat_or_room reached=true
FEL22R5 B grimoire-open PASS focus=@Button@1755 cursor=none scope=GrimoireScrim reached=true
FEL22R5 B grimoire-close PASS focus=none cursor=board scope=combat_or_room reached=true
FEL22R5 B pause-open PASS focus=@Button@315 cursor=none scope=MenuScrim reached=true
FEL22R5 B pause-close PASS focus=none cursor=board scope=combat_or_room reached=true
FEL22R5 B map-open PASS focus=Room_n1_1 cursor=none scope=LargeMapScrim reached=true
FEL22R5 B map-close PASS focus=none cursor=board scope=combat_or_room reached=true
FEL22R5 B pre-battle-entry PASS focus=PreBattleEquipButton cursor=none scope=PreBattleScrim reached=true
FEL22R5 B pre-battle-opening-hand PASS focus=none cursor=board scope=combat_or_room reached=true
FEL22R5 B event-choice-ready PASS focus=Choice1 cursor=none scope=EventView reached=true
FEL22R5 B event-result-continuation PASS focus=EventContinue cursor=none scope=EventView reached=true
FEL22R5 B event-dismiss-and-reward-focus PASS focus=CardWidget cursor=none scope=RelicChoiceOverlay reached=true
FEL22R5 B SWEEP paths=31 failures=0
FEL22R5 B character-skill-tree-focus PASS focus=CharacterEquipmentTab cursor=none scope=CardUpgradeScrim reached=true
FEL22R5 B character-skill-tree-close PASS focus=hand_card_0 cursor=none scope=combat_or_room reached=true
FEL22R5 B guided-card-lesson-confirm PASS focus=@Button@470 cursor=board scope=ContextualCombatPromptHost reached=true
FEL22R5 B SWEEP paths=3 failures=0
```

### Regression checks

| Check | Observed result | Log |
|---|---|---|
| Godot parser | `--check-only --script scripts/run_scene.gd` exited 0 | [Parser](.work/round5/parser.log) |
| Default-timing D-pad repeat | `POL85 DPAD REPEAT PASS targets=179` | [Repeat](.work/round5/dpad-delivery.log) |
| Input and pacing | `FEL22 FOCUSED input checks=61 failures=0` and `FEL22 FOCUSED input+pacing checks=2117 failures=0` | [Pacing](.work/round5/pacing.log) |
| Turn Clock | `FEL22 FOCUSED rail checks=934 failures=0` | [Rail](.work/round5/rail.log) |
| Save/resume | `TEST RESULT: PASS — committed save/resume boundary matrix` | [Save](.work/round5/save.log) |
| Movement undo | `MOVEMENT UNDO RESULT: 0 failures` | [Undo](.work/round5/movement.log) |
| Controller pickup | `ITEM PICKUP CONTROLLER RETRACT: PASS` and `ITEM PICKUP PROBE: PASS` | [Controller pickup](.work/round5/pickup-hand.log) |
| Complete pickup | `ITEM PICKUP CONTROLLER RETRACT: PASS` and `ITEM PICKUP PROBE: FAIL` | [Complete pickup](.work/round5/pickup-full.log) |
| Card drag and controller focus | `MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 253` and `TEST RESULT: PASS` | [Drag](.work/round5/drag-final.log) |
| Combat controller sweep | `CARD MODE SWEEP: 1178 combat frames checked` and `CONTROLLER SCREEN SWEEP: PASS (0 findings)` | [Combat](.work/round5/sweep-combat.log) |
| Tutorial controller sweep | `CONTROLLER SCREEN SWEEP: PASS (0 findings)` | [Tutorial](.work/round5/sweep-tutorial.log) |
| Grimoire focus return | `GRIMOIRE SEARCH PROBE RESULT: PASS` | [Grimoire](.work/round5/grimoire-final.log) |
| UI identity lint | `Ran 25 tests in 25.353s` and `OK` | [UI lint](.work/round5/ui-lint.log) |
| Rules text lint | `Ran 3 tests in 0.283s`, `OK`, and `PASS: Rules text lint (16 existing hits)` | [Rules text](.work/round5/rules-text.log) |

```text
FEL22 EXCEPTION victory PASS release_frame=286 branch_frame=286 release=reward branch=reward
FEL22 EXCEPTION warband PASS release_frame=314 branch_frame=313 release=reward branch=reward
FEL22 EXCEPTION tutorial PASS release_frame=98 branch_frame=98 release=first_play_spent branch=first_play_spent
FEL22 EXCEPTION auto PASS release_frame=72 branch_frame=72 release=enemy round started after natural aftermath branch=enemy round started after natural aftermath
FEL22 EXCEPTIONS DONE checks=4 failures=0
```

The [exception timing JSON](.work/round5/exceptions/exceptions.json) records the four boundary witnesses. The complete pickup probe repeated the six known headless inspection failures from Round 4. Its transfers, controller retract, and restored unlock assertion emitted no failures. The pickup logs print the isolated `item_pickup_proof_1920x1080_v4` paths. Godot reported macOS certificate diagnostics and some probes reported cleanup diagnostics.

The first serial default Python group printed `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 206.449s`, and `FAILED (failures=2)`. The content pack reached its existing 30-second limit during concurrent engine runs. The runner cancellation test reported `Child did not start`. In isolation, content printed `Ran 1 test in 12.221s` and `OK`, and cancellation printed `Ran 1 test in 2.210s` and `OK`. The default run also reported a read-only Git timing-cache write. [Default group](.work/round5/python-default.log) · [Content retry](.work/round5/python-content-retry.log) · [Cancellation retry](.work/round5/python-runner-retry.log)

The serial group rerun without concurrent engine probes printed `INPUT GROUP default: always run`, `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 67.243s`, and `OK`. It also encountered the read-only timing-cache diagnostic. [Default group rerun](.work/round5/python-default-final.log)

### Proof for the design owner

Use the [same three windowed commands](result.md#proof-for-the-design-owner-1) from Round 4. They emit 1920×1080 movie and probe evidence at 100% UI scale. The visible changes are the focus and cursor outcomes listed in the repros. Windowed proof remains pending because the sandbox has no window server.

### Chosen defaults

The local sweep uses the reviewer’s 60 fps pace and a 480-frame readiness bound. It observes the endpoint after six settling frames and reuses the existing 0.3-second event settle. The existing drag and navigation thresholds remain the source for their respective input paths. No design placeholders were needed.
