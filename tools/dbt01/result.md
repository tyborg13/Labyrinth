# dbt-01 — demo boundary save goldens

**Save regression found:** None. Release `797cce21e` writes and reads identical full-run Variant bytes. Repair produces the same bytes both directly from that run and after loading the checkpoint. The changed fields below come from approved release changes. The UTC achievement timestamp is intentionally live in the game and is now a fixed prior-achievement input in the post-dragon test fixture.

## 1. Untouched release reproduction

`codex/dbt-01`, `codex/release` and the requested base resolved to `797cce21e78b01e7f0d93c6c7e9e8e3b11b0c397` at the start. The first run exited 1 and logged `DEMO BOUNDARY TEST RESULT: FAIL (300 assertions)`.

| Golden | Failing assertion |
| --- | --- |
| `profile` | Full new profile bytes match the before-change golden |
| `new_run` | Full new run bytes match the release golden |
| `resumed_run` | Full resumed run bytes match the release golden |
| `saved_profile_json` | Full saved profile JSON bytes match the original store golden |
| `resumed_profile` | Full resumed profile Variant bytes match the original store golden |
| `new_run` after disk round-trip | Full run round-trips with identical bytes |
| `resumed_run` after disk round-trip | Full save resume keeps golden bytes |
| `continued` | Full dragon reward/Continue bytes match the release golden |
| `next_section` | Full section transition bytes match the release golden |

Untouched engine log: `/private/tmp/labyrinth-godot-home/dbt-01-1796404427565186000-22099/godot.log`.

## 2–3. Bisect and attribution

Reproduced all seven old hashes at their pin commit, `5c9097a17`, including the duplicate assertions through disk. Evaluated staged historical revisions with the Godot task runner, using each revision's full-golden fixture calls. The worktree and Git refs stayed in place. Compared each decoded capture with the preceding one and checked the bounded changes with `git log -S`, `git log -L` and commit diffs. The merge IDs in the table identify when each change reached release. Source commits are shown where useful. The first parent of `e93d2c820` still had the older `skill_ids` and run skill-state shape. The merge brought in `5c9097a17`'s pinned `skill_ranks` shape and the later Moltshard fields. The table attributes the delta from the matching skill-branch pin.

| Golden | Release commit | Decoded change | Approved |
| --- | --- | --- | --- |
| `profile`, `saved_profile_json`, `resumed_profile` | `18d71c845` (org-01, `984590406`, `0541de74e`) | Adds `unlocked_starter_decks: ["steel"]` and `starter_deck_history_version: 1`. JSON reload carries the version as a float, consistent with the existing JSON parser. | Yes |
| `profile`, `saved_profile_json`, `resumed_profile` | `46126250f` (ach-01a, `c45b74a62`, `5f9621e1e`) | Adds the empty `achievements_earned` dictionary and `achievements_retroactive_v1: true`. | Yes |
| `new_run`, `resumed_run`, `continued`, `next_section` | `e93d2c820` (emb-01, `9f011329e`, integrated via `7cf50383d`) | Adds `moltshard_award_uses_run_id: true`. After the Section I dragon, adds `undelivered_moltshard_award_id: "run:0:seed:2902:first_boss_moltshard"`. | Yes |
| `new_run`, `resumed_run`, `continued`, `next_section` | `ebf2543ac` (txt-57, `fea6cbf1f`) | Inserts `basics:umbra_depth` in `grimoire_unlocked` and `progression.grimoire_unlocked`. Each grows from 59 to 60 entries. | Yes |
| `new_run`, `resumed_run`, `continued`, `next_section` | `18d71c845` (org-01, `984590406`, `0541de74e`) | Adds `starter_deck: "steel"` and the two profile deck fields under `progression`. In `new_run`, `attuned_magic_cards` comes from the deck's untyped array with the same four card IDs; resume already normalized that array. After the dragon, adds `"fire"` to the unlocked decks, records `starter_deck_unlock_runs.fire: "run:0:seed:2902"`, and advances `progression_revision` from 1 to 2. | Yes |
| `new_run`, `resumed_run`, `continued`, `next_section` | `46126250f` (ach-01a, `c45b74a62`, `5f9621e1e`) | Adds the two achievement profile fields under `progression`. The dragon outcome records `ACH_SLAY_VYRAKETH` at current UTC and adds its `achievement_analytics_receipts` row. | Yes |
| `new_run` round-trip, `resumed_run` disk resume | Same commits as their direct goldens | No independent change. At the base, each is byte-for-byte equal to its corresponding direct golden. | Yes |

`5c9097a17` is the skill-branch pin, so the release first parent of `e93d2c820` (`9d60b5015`) still has the earlier `skill_ids` and skill-state shape. The merge brings in the already-pinned `skill_ranks` shape along with the additional Moltshard fields listed above. Both sides of `18d71c845` and `46126250f` were sampled. The patch 16 control `06eee49c2`, run-01 merge `32caca26f` and Daily Descent merge `9c9473963` produced the same nine captured hashes. The existing fixture stayed on the six-section graph with legacy layout revision 8 when run-01 landed. The normal fixture enters no seed code and starts no Daily attempt. The later `38e831905` and `797cce21e` post-dragon captures differed from `46126250f` solely in `$.progression.achievements_earned.ACH_SLAY_VYRAKETH`, which changed with the wall clock between runs.

The routing section now seeds the prior award with the production achievement evaluator and fixes its UTC value before calling `finish_combat`. This moves the existing receipt earlier in the embedded dictionary's insertion order and changes its timestamp. All fields of the actual Continue and next-section outputs, including the award, receipt, field order and types, are hashed as emitted. The fresh-profile, new-run and resume captures still use the original unearned profile inputs.

## 4–5. Failure diagnostics and scope

`tests/demo_boundary_reference.json` stores all seven decoded reference values via Godot's `JSON.from_native` representation. It retains the original profile JSON string and preserves Variant types and dictionary order. The test reads it only after a mismatch, then reports the first differing path and both hashes. A byte-only change with equal decoded content reports the root. The seven exact SHA-256 pins and the original assertion count are retained. Production files, profile schema and save format received no edits.

## Headless proof

All engine invocations used `python3 tools/godot_task_runner.py --task-id dbt-01 --stream -- godot --headless --path . --script <script>` (with the staged project path for historical runs). Logs and data paths below are relative to this worktree.

| Check | Exact result | Evidence |
| --- | --- | --- |
| `tests/demo_boundary_test.gd` | `DEMO BOUNDARY TEST RESULT: PASS (300 assertions)` | `.godot/dbt01/boundary-full.log` |
| Same with `LABYRINTH_DEMO=1` | `DEMO BOUNDARY TEST RESULT: PASS (300 assertions)` | `.godot/dbt01/boundary-demo-flag.log` |
| Selected main-body checks | `SAVE NEIGHBORS ASSERTIONS: 54` and `TEST RESULT: PASS` | `.godot/dbt01/save-neighbors.log` |
| `tests/save_resume_boundary_test.gd` | `TEST RESULT: PASS — committed save/resume boundary matrix` | `.godot/dbt01/save_resume_boundary.log` |
| `tests/save_failure_recovery_test.gd` | `QA145 PASS cases=3` | `.godot/dbt01/save_failure_recovery.log` |
| `tests/chronicle_test.gd` (calls `ChronicleSuite.run`) | `CHRONICLE TEST RESULT: PASS` | `.godot/dbt01/chronicle.log` |
| `tests/departed_run_cleanup_test.gd` | `DEPARTED CLEANUP RESULT: {"cases":3,"draining_at_menu":true,"errors":[],"native":false,"orphans":0}` | `.godot/dbt01/departed_run_cleanup.log` |
| `tests/main_menu_resume_test.gd` | `TEST RESULT: PASS — main menu resume safety` | `.godot/dbt01/main_menu_resume.log` |
| `tests/surface_save_migration_test.gd` | `Surface migration checks: PASS` | `.godot/dbt01/surface_save_migration.log` |
| Decoded fixture integrity | `DBT01 REFERENCES 7 fixtures, 0 failures` | `.godot/dbt01/check-installed-reference.log` |
| Mismatch probe on a scratch test copy | `DEMO BOUNDARY TEST RESULT: FAIL (300 assertions)` with `$.guided_combat_tutorial.status` and `$.embers` in the two mismatch diagnostics | `.godot/dbt01/mutation-json-and-variant.log` |
| Python default group, serial | `Ran 202 tests in 72.328s` and `OK` | `.godot/dbt01/python-default.log` |
| Rules text lint in the Python default group | `PASS: Rules text lint (13 existing hits)` | `.godot/dbt01/python-default.log` |

The Python command was `python3 tools/run_python_suite.py --shards 1 --output-dir "$PWD/.godot/dbt01/python-default"`. It selected 25 default modules and exited 0. Its optional learned-duration cache write under Git metadata was denied by the sandbox.

The selected main-body checks were `_test_missed_equipment_resolution_and_persistence`, `_test_progression_save_and_purchase` and `_test_run_state_save_and_load`. The standalone neighbours above are registered in `tests/headless_test_programs.json`.

The requested QA168 scripts are absent from `797cce21e`. The proof used their verbatim copies from `95c35b99a` in the local staging area. `legacy_source.gd` ran against the patch 16 tested revision `06eee49c2` and printed `QA168 SOURCE COMPLETE failures=0`. `legacy_continue.gd` ran against the task project, once for each case, and printed:

```text
QA168 CONTINUE mid-I failures=0
QA168 CONTINUE mid-III failures=0
QA168 CONTINUE campfire failures=0
QA168 CONTINUE dragon failures=0
QA168 CONTINUE preview-natural failures=0
QA168 CONTINUE preview-roster failures=0
QA168 CONTINUE returning failures=0
```

The source and Continue logs are `.godot/dbt01/legacy-source.log` and `.godot/dbt01/legacy-<case>.log`. Checkpoints are under `.godot/dbt01/patch16-saves/` and resulting `receipt.jsonl` files are under `.godot/dbt01/legacy/<case>/`.

## Chosen defaults

- `FIXTURE_PRIOR_ACHIEVEMENT_UTC` is `2026-12-04T00:00:00Z`, a fixed test-only prior award date. The award ID `ACH_SLAY_VYRAKETH` comes from the existing seed's first boss and the release achievement catalog.

## Open

The neighbouring save and menu programs passed with existing headless engine diagnostics, including the sandbox certificate lookup and menu warmup after scene teardown. See their logs for the deliberate save-failure cases. No design placeholders or renderer captures apply to this unit.
