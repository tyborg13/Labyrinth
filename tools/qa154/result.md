# QA-154 AREA02 truth audit

All five findings are class (c), stale audit expectations. The changes are confined to audit tooling and its proof scripts.

## Findings

| Failure | Cause | Audit correction and proof |
| --- | --- | --- |
| Prior, seed 2, clock 301 | Since `b03efbc55`, the Gloam Stalker's Blink uses the hero's visible facing. The forecast and live combat update it after direct hits, while the release audit's base engine does not. The Stalker landed at `(1, 3)` in live combat and `(1, 5)` in the old observer. The different occupancy changed whether the Veilbound Acolyte hit for 4. | Replay the sampled state with the production facing adapter for the committed Pass comparison. The witness checks Health loss and final HP against live combat and records the old observer's result. `QA154 prior seed=2 clock=301 PASS forecast=56/9601 live=56/9601 legacy=52/9605` |
| Prior, seed 6, clock 430 | The same facing discrepancy landed the Stalker at `(7, 5)` in live combat and `(5, 5)` in the old observer. The Veilbound Acolyte again hit for 4 only in live combat. | Same correction. `QA154 prior seed=6 clock=430 PASS forecast=53/9442 live=53/9442 legacy=49/9446` |
| Snare Shadow, seed 5, clock 0 | The rule says each hidden enemy Blinks up to 2 tiles toward the hero. Since `bd2f2f823`, a landing must be strictly closer. The old oracle accepted the Gaoler's move from `(7, 3)` to `(7, 4)`, increasing its distance from 7 to 8. | Apply the strict distance check in the independent oracle. `QA154 snare_shadow-5-0 legacy=[(7, 4)] corrected=[] committed_moves=[]` |
| Noctyrax, seed 1, clock 170 | The rule says each hidden Veilbound Acolyte Blinks up to 3 tiles toward the hero on Void Claw. The old oracle accepted `(4, 5)` from `(3, 4)` at the same distance of 3. | Same correction. `QA154 noctyrax-1-170 legacy=[(4, 5)] corrected=[] committed_moves=[]` |
| Lob tooltip, `(4, 3)` centre and `(5, 3)` arm fixtures | Commit `2d766d929` changed the wording to central and adjacent tile clauses. | Assert each corresponding exact clause with its amount independently measured from damage in the committed turn. `CHK01 AUDIT: 123 displayed numbers checked, 0 mismatches, 0 setup failures` |

The production references are [the facing adapter](../../scripts/hero_facing_combat.gd#L52), [the Stalker landing calculation](../../scripts/enemy_mechanics/stalker.gd#L22), [the Shadowstep distance check](../../scripts/battlefield_rules/shadowstep.gd#L29), and [the Lob tooltip formatter](../../scripts/action_icon_library.gd#L1286).

## Changed files

- [tools/atk13/rule_audit.gd](../atk13/rule_audit.gd#L11) lines 11, 34–41, 62–92, 109–119, 152, and 271. Compare Pass against the live engine on the same sampled states, keep the historical beat sampler for count comparisons, emit a repro for each future Pass mismatch, and call the corrected Shadowstep oracle.
- [tests/tier_number_audit.gd](../../tests/tier_number_audit.gd#L326) lines 326–328. Assert the current Lob damage clauses.
- [tools/qa154/shadowstep_truth.gd](shadowstep_truth.gd) lines 1–41 and [UID](shadowstep_truth.gd.uid). Independent Shadowstep oracle.
- [tools/qa154/prior_witness.gd](prior_witness.gd) lines 1–87 and [UID](prior_witness.gd.uid). Temporary diagnostic for the exact release clocks.
- [tools/qa154/result.md](result.md). Findings and verification.

## Proof

Logs and JSON are under `/private/tmp/labyrinth_codex/qa-154/`. There are no renderer captures for this audit-only change.

| Check | Result | Evidence |
| --- | --- | --- |
| Release AREA02 audit | `AREA02 TRUTH: FAIL (26 instances; 4 mismatches; 2 Cantor/Bell Tender inclusion witnesses)` | `baseline-full-area02.log`, `baseline-full/truth.json`, `baseline-full/repro/` |
| Branch AREA02 audit | `AREA02 TRUTH: PASS (26 instances; 0 mismatches; 2 Cantor/Bell Tender inclusion witnesses)` | `branch-area02.log`, `branch/truth.json` |
| AREA02 coverage comparison | `QA154 AREA02 COVERAGE: PASS (26 instances; only the three expected mismatch counters changed)` | `coverage.log` |
| Release tier audit | `CHK01 AUDIT: 123 displayed numbers checked, 2 mismatches, 0 setup failures` | `baseline-tier.log` |
| Branch tier audit | `CHK01 AUDIT: 123 displayed numbers checked, 0 mismatches, 0 setup failures` | `branch-tier.log` |
| Prior clocks | `QA154 prior seed=2 clock=301 PASS forecast=56/9601 live=56/9601 legacy=52/9605` and `QA154 prior seed=6 clock=430 PASS forecast=53/9442 live=53/9442 legacy=49/9446` | `prior-witness-final.log` |
| Shadowstep repros | `QA154 snare_shadow-5-0 legacy=[(7, 4)] corrected=[] committed_moves=[]` and `QA154 noctyrax-1-170 legacy=[(4, 5)] corrected=[] committed_moves=[]` | `shadowstep-detail-final.log` |
| Pass forecast | `PTF08 FOCUSED RESULT: PASS (761 assertions, 0 failures)` | `pass-focused.log` |
| Threats at rest | `THREATS AT REST TEST RESULT: PASS (15731 assertions; includes compass suite)` | `threats.log` |
| Pre-battle semantics | `PRE-BATTLE SEMANTICS TEST: FAIL` and `TEST RESULT: FAIL` | `pre-battle.log` |
| Rules text lint | `PASS: Rules text lint (16 existing hits)` | `rules-lint.log` |

Both AREA02 runs sampled 1,668 Passes and 2,033 beats. The coverage changes were Prior's forecast mismatches from 2 to 0 and each Shadowstep instance's beat mismatches from 1 to 0. The live oracle also logged 4 more realized Health loss on two Prior Passes already marked unknown (seed 1 at clock 43 and seed 6 at clock 645).

The pre-battle run reported four `ERROR: On-board Lob uses ordered tokens and resolved centre damage` failures. Its test, helper and production inputs match the release revision. [Failing assertion](../../tests/helpers/int06_lob_inspection_cases.gd#L62)

Run from the QA-154 worktree.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-154
proof=/private/tmp/labyrinth_codex/qa-154

# Release audit, run before editing on the original 3448acd9c sources.
python3 tools/godot_task_runner.py --task-id qa-154 --timeout 2400 --stream -- godot --headless --path . --script tools/atk13/rule_audit.gd -- --output "$proof/baseline-full/truth.json"

# Branch audit.
python3 tools/godot_task_runner.py --task-id qa-154 --timeout 2400 --stream -- godot --headless --path . --script tools/atk13/rule_audit.gd -- --output "$proof/branch/truth.json"
python3 "$proof/compare_area02.py"

python3 tools/godot_task_runner.py --task-id qa-154 --stream -- godot --headless --path . --script tools/qa154/prior_witness.gd
python3 tools/godot_task_runner.py --task-id qa-154 --stream -- godot --headless --path . --script "$proof/proof_bootstrap.gd" -- /private/tmp/labyrinth_codex/area-02/repro
python3 tools/godot_task_runner.py --task-id qa-154 --stream -- godot --headless --path . --script tests/tier_number_audit.gd
python3 tools/godot_task_runner.py --task-id qa-154 --stream -- godot --headless --path . --script tools/ptf08/focused_tests.gd
python3 tools/godot_task_runner.py --task-id qa-154 --stream -- godot --headless --path . --script tests/threats_at_rest_test.gd
python3 tools/godot_task_runner.py --task-id qa-154 --stream -- godot --headless --path . --script tests/pre_battle_semantics_test.gd
python3 tests/test_rules_text_lint.py
```

The sandbox denied `git worktree add --detach /private/tmp/labyrinth_codex/qa-154/release 3448acd9c` with `Operation not permitted` on the common Git metadata. The original audit ran in the prepared worktree at the exact release HEAD before source edits. The denied command created no detached checkout to remove. The initial run reached the runner's default 300-second cap. The full audit uses the same 2,400-second cap as the existing release audit run.

## TODO_DESIGN

None. Production forecast, red, and rules match the audited states.

## Chosen defaults

No new fixture values, gameplay tuning, or visual settings. Reused the AREA02 sampler and the brief's two Prior clocks. Used the established 2,400-second audit cap and task-local scratch output paths.

## Proof for the design owner

All requested cases are audit corrections. No class (a) case requires a windowed command or capture.
