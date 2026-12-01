# qa-161 save-failure recovery

Base `a49a7e844` on `codex/release`. Implementation is uncommitted on `codex/qa-161`. Risk tier is low.

## 1. Cause and deterministic repro

On the base, `tests/save_failure_recovery_test.gd:113–122` recognized a successful reward retry from the tooltip and the durable reward value, then immediately started the departure case. That predicate establishes completion of a particular checkpoint. The writer can still have other work, as `scripts/ordered_background_writer.gd:104–105,160–182` shows. The departure case called `make_dir_absolute` on the same `.tmp` the next checkpoint could already own as a file (`tests/save_failure_recovery_test.gd:198,734–740` on the base and `scripts/progression_store.gd:876–886,908`). The directory creation failed. Once the worker promoted the file, the fixture's subsequent blocker removal failed too. The probe uses the existing `temporary_started` transaction callback and a semaphore to force that exact sequence after a real retry has landed. The release log did not record which transaction held the path.

Base, exit 1 ([log](../../.godot/qa161/repro-base.log))

```text
QA161 HANDOFF newer_write_active=true temp_file=true
QA145 BACKGROUND_RETRY saved=true notice_cleared=true
QA145 CHECK FAILED: block the checkpoint temp file
QA145 CHECK FAILED: restore checkpoint writes
QA145 SAVE_QUIT failed_stays=false input_ok=false retry_leaves=false analytics_dupes=0
QA145 FAIL cases=2
```

Working tree, exit 0 ([log](../../.godot/qa161/repro-fixed.log))

```text
QA161 HANDOFF newer_write_active=true temp_file=true
QA145 BACKGROUND_RETRY saved=true notice_cleared=true
QA145 SAVE_QUIT failed_stays=true input_ok=true retry_leaves=true analytics_dupes=0
QA145 PASS cases=3
```

## 2. Production write ordering

The game can submit a newer checkpoint while an earlier one is active. The actual disk writes are serialized. `scripts/progression_store.gd:808–825,855–858` sends checkpoint snapshots through the ordered writer. `scripts/ordered_background_writer.gd:73–90,125–135` waits for the active attempt before dispatching the next. The shared disk worker schedules one FIFO drain under its mutex and executes transactions in order (`scripts/persistence_disk_worker.gd:73–81,109–118`). Save and Quit drains pending checkpoints in `scripts/run_persistence.gd:235–250` and waits for the explicit departure checkpoint in `scripts/run_persistence.gd:312–313,354–356` before the title transition in `scripts/run_scene.gd:31369–31379`.

The headless `--save-and-quit` probe holds a checkpoint's temporary file open, queues a newer boundary, and presses the real Save and Quit button with an even newer state. The run stays open with the previous disk value while the worker is held. It then reaches an input-ready title with the newest value durable and the checkpoint writer idle. Both invocations exited 0 with the same witness. [Base log](../../.godot/qa161/game-order-base.log) · [Working-tree log](../../.godot/qa161/game-order-fixed.log)

```text
QA161 GAME_ORDER waited=true title=true idle=true previous=37 boundary=44 newest=51 disk=51 PASS
```

## 3–4. Fixture change and assertion coverage

- `tests/save_failure_recovery_test.gd` waits for the checkpoint writer's pending state to clear and the relevant temporary path to be absent before creating a blocker. The active checkpoint remains in the writer's pending queue until its result is collected. Profile transactions go directly through the shared disk FIFO, so their blocker joins that FIFO and checks the path without advancing gameplay between the intended playback slices. The fixture settles the writers across case boundaries.
- The existing scenario checks, blocker creation and removal checks, input paths, and analytics assertions remain in place. A setup error returns before the scenario can act against an unowned blocker path.
- `tools/qa161/repro.gd` holds a production transaction for both probes. `tools/qa161/load.gd` supplies headless CPU load.

## Test results

Each focused invocation used a separate runner home. [Logs](../../.godot/qa161/)

```text
alone-1 exit=0 QA145 PASS cases=3
alone-2 exit=0 QA145 PASS cases=3
alone-3 exit=0 QA145 PASS cases=3
alone-4 exit=0 QA145 PASS cases=3
alone-5 exit=0 QA145 PASS cases=3
```

The three load processes each reported `QA161 LOAD READY workers=3` before the loaded runs and stayed active across each run. They all exited 0 after the stop file appeared.

```text
loaded-1 exit=0 QA145 PASS cases=3
loaded-2 exit=0 QA145 PASS cases=3
loaded-3 exit=0 QA145 PASS cases=3
loaded-4 exit=0 QA145 PASS cases=3
loaded-5 exit=0 QA145 PASS cases=3
load-1 exit=0 QA161 LOAD DONE workers=3 checksum=1410170880
load-2 exit=0 QA161 LOAD DONE workers=3 checksum=1569914880
load-3 exit=0 QA161 LOAD DONE workers=3 checksum=1113554944
```

Parser checks through the task runner and the requested rules-text lint

```text
tests/save_failure_recovery_test.gd parser exit=0
tools/qa161/repro.gd parser exit=0
tools/qa161/load.gd parser exit=0
PASS: Rules text lint (16 existing hits)
```

The alternate entry points also exited 0.

```text
round-two exit=0
QA145 RECAP_MENU_CLICK reached=true retry_leaves=true
QA145 TITLE_LOAD_FAILURE attempted=true saved=true stayed=true guard_released=true watchdog_disarmed=true input_ok=true quiet=true
round-four exit=0
QA145R4 PASS findings=3
enemy-playback exit=0
QA145 ENEMY_PLAYBACK cancelled=true queues_pending=true adopted=true input_ok=true enemy_actions=3 expected=3
close-during-title exit=0
QA145 CLOSE_DURING_TITLE guarded=true title_changed=false drained=true extra_saves=0 PASS
```

The successful headless runs include the injected save and title errors. Headless shutdown also emits the existing dummy renderer resource diagnostics on the base and working tree.

## Commands

```zsh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-161 && mkdir -p .godot/qa161
export LABYRINTH_GODOT_HOME_KEEP=1
qa161_godot() {
  python3 tools/godot_task_runner.py --task-id qa-161 --stream -- godot --headless --path . "$@"
}

# Before editing the fixture.
qa161_godot --script tools/qa161/repro.gd > .godot/qa161/repro-base.log 2>&1
qa161_godot --script tools/qa161/repro.gd -- --save-and-quit > .godot/qa161/game-order-base.log 2>&1

# After editing the fixture.
qa161_godot --check-only --script tests/save_failure_recovery_test.gd > .godot/qa161/parser-save_failure_recovery_test.log 2>&1
qa161_godot --check-only --script tools/qa161/repro.gd > .godot/qa161/parser-repro.log 2>&1
qa161_godot --script tools/qa161/repro.gd > .godot/qa161/repro-fixed.log 2>&1
qa161_godot --script tools/qa161/repro.gd -- --save-and-quit > .godot/qa161/game-order-fixed.log 2>&1
python3 tests/test_rules_text_lint.py > .godot/qa161/rules-text-lint.log 2>&1

for qa161_run in {1..5}; do
  qa161_godot --script tests/save_failure_recovery_test.gd > ".godot/qa161/alone-${qa161_run}.log" 2>&1
done

qa161_godot --check-only --script tools/qa161/load.gd > .godot/qa161/parser-load.log 2>&1
qa161_stop="$PWD/.godot/qa161/load-stop-$$"
trap ': > "$qa161_stop"' EXIT
qa161_pids=()
for qa161_worker in {1..3}; do
  qa161_godot --script tools/qa161/load.gd -- "$qa161_stop" > ".godot/qa161/load-${qa161_worker}.log" 2>&1 &
  qa161_pids+=("$!")
done
qa161_deadline=$((SECONDS + 30))
for qa161_worker in {1..3}; do
  qa161_log=".godot/qa161/load-${qa161_worker}.log"
  until rg -q '^QA161 LOAD READY workers=3$' "$qa161_log"; do
    if (( SECONDS >= qa161_deadline )) || ! kill -0 "${qa161_pids[$qa161_worker]}"; then cat "$qa161_log"; exit 1; fi
    sleep 1
  done
done
for qa161_run in {1..5}; do
  for qa161_pid in "${qa161_pids[@]}"; do kill -0 "$qa161_pid" || exit 1; done
  qa161_godot --script tests/save_failure_recovery_test.gd > ".godot/qa161/loaded-${qa161_run}.log" 2>&1
  for qa161_pid in "${qa161_pids[@]}"; do kill -0 "$qa161_pid" || exit 1; done
done
: > "$qa161_stop"
for qa161_worker in {1..3}; do
  wait "${qa161_pids[$qa161_worker]}"
done

for qa161_case in round-two round-four enemy-playback close-during-title; do
  qa161_godot --script tests/save_failure_recovery_test.gd -- "--$qa161_case" > ".godot/qa161/${qa161_case}.log" 2>&1
done
```

## Chosen defaults

The load script uses three workers per process, 65,536 iterations between stop checks, a checksum multiplier of 1,664,525, and a 31-bit checksum mask. The load driver polls readiness once per second with a 30-second startup deadline. The repro reuses the QA145 fixture's existing embers increment and condition-wait deadline. There are no `TODO_DESIGN` placeholders.

## Proof for the design owner

The recovery and ordering proofs are headless. For native inspection, the existing QA145 probe and proof contract capture the six existing views at 1920×1080 and 100% UI scale. No capture was produced in this sandbox.

```zsh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-161 && \
export QA145_CAPTURE_DIR="$(mktemp -d "$PWD/.godot/qa161-native.XXXXXX")" && \
python3 tools/visual_probe_runner.py tests/save_failure_recovery_test.gd --task-id qa-161 --no-headless --display-driver macos --audio-driver Dummy --timeout 150 --expect-size 1920x1080 --proof-contract tools/qa145/proof_contract.json --result-manifest "$QA145_CAPTURE_DIR/proof.json" -- --capture-only
```

## Open issues

The archived gate log has no transaction trace for the occupied `.tmp`. The probe establishes the failure mechanism and reproduces both errors. The read-only `parallel_task.py status` reported `contract_ready: false` with empty acceptance and proof lists. The brief supplied the working contract for this implementation.
