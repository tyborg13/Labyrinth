# dsk-01 proof

Medium-risk tooling change on `codex/dsk-01`. The fixture root was `/private/tmp/labyrinth_codex/dsk-01/proof-sn_m6wfg/homes`. All runs used temporary roots under `/private/tmp/labyrinth_codex/dsk-01/`. Changes are uncommitted.

## Acceptance

1. Both automatic name formats qualify. Descriptor-relative traversal checks mtimes throughout each home and skips symlinks. The proof removed the two aged automatic homes and preserved both recent-mtime homes, the explicit ID, both marker cases, the stamped explicit ID, the outside symlink and its target, and the regular file.
2. `inspection_fixture.py --launch` creates `.keep` before calling the interactive runner. The proof asserted the file was present at the launch call with subprocesses stubbed. The existing inspection test module also passed.
3. Each runner attempts the sweep before making its home. Two overlapping runner invocations printed one sweep line. A held lock suppressed a sweep with an expired stamp, an immediate follow-up honored the ten-minute window, and a deliberately invalid stamp printed a diagnostic while Godot still exited successfully.
4. The proof observed the required summary and verified that `LABYRINTH_GODOT_HOME_KEEP=1` suppressed both deletion and stamp creation.
5. The runner section in `spec/development_workflow.md` documents eligibility, retention, locking, output, and the opt-out.

## Headless proof

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/dsk-01 && python3 tools/dsk01/prove.py
```

```text
DSK01 OPT_OUT sweeps=0 PASS
DSK01 LOCK_HELD sweeps=0 PASS
DSK01 CONCURRENT sweeps=1
GODOT HOME SWEEP root=/private/tmp/labyrinth_codex/dsk-01/proof-sn_m6wfg/homes removed=2 freed_mb=1 kept=4 skipped_recent=4
DSK01 RUNNER task HOME=/private/tmp/labyrinth_codex/dsk-01/proof-sn_m6wfg/homes/dsk-01-1795864922646286000-78569 PASS
DSK01 RUNNER visual HOME=/private/tmp/labyrinth_codex/dsk-01/proof-sn_m6wfg/homes/dsk-01-1795864923231363000-78570-smoke-1 PASS
DSK01 CASE old-task-1795774918760501000-78351 removed PASS
DSK01 CASE old-visual-1795774918760501000-78351-smoke-1 removed PASS
DSK01 CASE recent-file-1795774918760501000-78351 kept PASS
DSK01 CASE recent-directory-1795774918760501000-78351 kept PASS
DSK01 CASE dsk-01-explicit kept PASS
DSK01 CASE marked-1795774918760501000-78351 kept PASS
DSK01 CASE nested-marked-1795774918760501000-78351 kept PASS
DSK01 CASE explicit-1795774918760501000-78351 kept PASS
DSK01 CASE symlink-1795774918760501000-78351 kept PASS
DSK01 CASE regular-1795774918760501000-78351 kept PASS
DSK01 PASS cases=10
DSK01 RATE_LIMIT sweeps=0 PASS
DSK01 VISUAL_SWEEP removed=1 PASS
DSK01 SWEEP_FAILURE runner_exit=0 PASS
DSK01 INSPECTION marker=/private/tmp/labyrinth_codex/dsk-01/proof-sn_m6wfg/homes/dsk-01-human-inspection/.keep PASS (windowed launch stubbed)
```

The individual runner logs (`task.log`, `visual.log`, `visual-only.log`, `rate-limit.log`, `fault.log`) and `visual.json` are in the fixture directory above `homes`. The headless visual-runner smoke printed `Validated 0 screenshot(s):`.

## Existing checks

The Python checks used a temporary `sitecustomize.py` outside the repository to redirect invocations that omit `--godot-home-root`. Explicit test roots still took precedence. The Python default group includes `test_godot_task_runner` and `test_rules_text_lint`.

| Check | Result | Log under `/private/tmp/labyrinth_codex/dsk-01/` |
| --- | --- | --- |
| `tools/run_python_suite.py --shards 4` | `Ran 196 tests in 38.458s` / `OK` | `python-default.log` |
| `tools/run_python_suite.py --shards 4 --on-demand tools --pattern test_visual_probe_runner.py` | `Ran 17 tests in 1.618s` / `OK` | `python-visual.log` |
| `tools/run_python_suite.py --shards 4 --on-demand tools --pattern test_inspection_fixture.py` | `Ran 12 tests in 35.537s` / `OK` | `python-inspection.log` |

The rules-text test printed `PASS: Rules text lint (16 existing hits)`. `python3 tools/output_gdignore.py --check` and `git diff --check` exited 0.

## Chosen defaults

- Proof uses 25-hour-old homes, an 11-minute-old expired stamp, a 1 MiB payload, and a 45-second subprocess timeout. The recent-file and recent-directory fixtures use the brief's one-hour mtime.
- `freed_mb` reports whole MiB of logical regular-file sizes from homes successfully removed. `kept` counts ordinary explicit-ID directories and marked homes. `skipped_recent` counts eligible-looking homes with recent mtimes or a changed top-level directory during scanning.

## Proof for the design owner

The required proof is headless. For an interactive check of the inspection marker, use a separate fixture root on the owner Mac.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/dsk-01 && python3 tools/inspection_fixture.py --task-id dsk-01 --run-id dsk-01-owner-inspection --godot-home-root /private/tmp/labyrinth_codex/dsk-01/owner-homes --manifest /private/tmp/labyrinth_codex/dsk-01/owner-inspection.json --scenario start --launch
test -f /private/tmp/labyrinth_codex/dsk-01/owner-homes/dsk-01-owner-inspection/.keep
```

## Open issues

- Hosts without descriptor-relative traversal and locking, including Windows, log that the sweep is unavailable and continue the run.
- An older explicit ID that exactly imitates an automatic name and has no `.keep` is indistinguishable from an automatic home by its name alone. An explicit launch through the updated runner marks this case for subsequent sweeps.
- The existing cold visual import bootstrap calls the task runner with its default home root. This proof warmed the fixture project through the task runner with an explicit fixture root before invoking the visual runner.
- The Python default group could not update its optional timing cache under the read-only common Git directory. The test result was `OK`.
- The task status helper reported `contract_ready: false` with empty acceptance and proof entries. This implementation used the unit brief for acceptance and proof.

There are no `TODO_DESIGN` placeholders.

## Round 1

Applied the eight accepted fixes on top of `a0fc36f13`. The six-hour cutoff and early exit for recent homes are preserved. All sweeps ran in fixture roots. The Python checks opted out of sweeping and redirected implicit home roots to `/private/tmp/labyrinth_codex/dsk-01/round1-python-homes/`.

1. Both runners hold the shared `.active` lock until wrapper exit. The sweep takes a nonblocking exclusive lock before removing an aged home and counts lock contention as recent. Both seven-hour-old live homes survived, then both were removed after exit.
2. The scan and marker writer accept `.keep` entries of every type and letter case. A directory, uppercase file, and dangling marker symlink all retained their homes.
3. The task and visual runners pass their resolved root to cold import. A stub captured the forwarded flag on the child command.
4. The visual runner sweeps before acquiring the GUI lease. Each sweep checks a 20-second monotonic deadline between filesystem operations. The interrupted proof reported one completed removal and resumed the remaining work after stamp expiry. A separate check interrupted deletion inside one home and verified that the next sweep finished it.
5. The keep-marker write reports permission errors and continues the launch. An explicit stamped home at mode `0333` still launched real headless Godot.
6. Inspection resolves the marker and manifest root relative to the project's child working directory. The stubbed launch verified the same root when the wrapper started from a separate directory.
7. A future-dated nonempty stamp was treated as expired and an eligible home was removed.
8. Error and summary reporting both tolerated closed pipes. The proof ran one real headless launch with stderr closed and another with stdout closed. Both exited 0.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/dsk-01 && LABYRINTH_GODOT_HOME_KEEP=1 python3 tools/dsk01/prove.py
```

```text
DSK01 PROOF /private/tmp/labyrinth_codex/dsk-01/proof-cwc65kpz
DSK01 CONCURRENT sweeps=1
GODOT HOME SWEEP root=/private/tmp/labyrinth_codex/dsk-01/proof-cwc65kpz/homes removed=2 freed_mb=1 kept=4 skipped_recent=4
DSK01 PASS cases=10
DSK01 RATE_LIMIT sweeps=0 PASS
DSK01 RELATIVE_INSPECTION child_root=1 PASS
DSK01 CASE live-active kept PASS
DSK01 CASE keep-dir kept PASS
DSK01 CASE keep-upper kept PASS
DSK01 CASE aged-7h removed PASS
DSK01 CASE keep-link kept PASS
DSK01 ACTIVE released_removed=2 PASS
DSK01 BUDGET removed=1 budget_exhausted=1 PASS
DSK01 IMPORT_ROOT forwarded=1 PASS
DSK01 MARK_FAILURE runner_exit=0 PASS
DSK01 FUTURE_STAMP swept=1 PASS
DSK01 BROKEN_PIPE runner_exit=0 PASS
```

The complete output is in `/private/tmp/labyrinth_codex/dsk-01/proof-round1-final.log`. Runner logs and the headless visual result manifest are under `proof-cwc65kpz/`. The independent partial-budget and lease-order checks returned `DSK01 PARTIAL_BUDGET resumed_removed=1 PASS` and `DSK01 GUI_LEASE sweep_before_lease=1 PASS`. There were no screenshots or windowed runs.

| Check | Final result | Log under `/private/tmp/labyrinth_codex/dsk-01/` |
| --- | --- | --- |
| Python default group | `Ran 196 tests in 29.094s` / `OK` | `round1-final-python-default.log` |
| Visual runner | `Ran 17 tests in 1.337s` / `OK` | `round1-final-python-visual.log` |
| Inspection fixture | `Ran 12 tests in 24.190s` / `OK` | `round1-final-python-inspection.log` |

Rules text again printed `PASS: Rules text lint (16 existing hits)`. `python3 tools/output_gdignore.py --check` and `git diff --check` exited 0. The optional shared Python timing cache remained read-only.

The budget proof uses a 0.5-second `LABYRINTH_GODOT_HOME_SWEEP_BUDGET_SECONDS` override, a controlled clock, and three aged homes. Its live wait polls every 50 ms, and the future-stamp fixture uses a one-hour clock offset. The budget is cooperative at filesystem operation boundaries. The existing POSIX locking and traversal requirement still applies. There are no `TODO_DESIGN` placeholders.
