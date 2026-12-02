# emb-01 wallet persistence

## Fix round 3

| Reproduction | `9f2ac5715` | Fixed |
| --- | --- | --- |
| Save and Quit writes the profile, its checkpoint write tears, then 64 later awards sync before Draw Strength | 66 shards, one gain row | 65 shards, one gain row, original award ID retained |
| A release fight with a saved random ID replays a kill whose legacy award and outbox had already committed | Two shards, two gain rows | One shard and one gain row under the legacy key |
| Continue with profile repair blocked and the only legacy award in the checkpoint, then Draw Strength | Zero shards, one gain row | One shard and one gain row |
| A newer synced profile omits the pending award, then Save and Quit and Abandon | Zero shards, zero gain rows | One shard and one gain row |

- `scripts/progression_store.gd` preserves all `moltshard_award_ids` and keeps the starting-relic gift ledger at 64 entries. Full and field-only saves fold in the saved checkpoint's grant and matching outbox entry inside the disk transaction. The wallet still derives its debit or credit from the held balance and patches its owned profile fields.
- `scripts/run_engine.gd` stamps the scheme when creating a run and carries the pending grant and its gain receipt through profile replacement. A checkpoint without the stamp keeps the released identity even with a saved random run ID. Reconciliation migrates a legacy award that exists only in the checkpoint into the undelivered marker.
- `scripts/run_scene.gd` and `scripts/run_persistence.gd` carry the same award and event through reward, repair, outbox, departure and terminal boundaries. Checkpoint acknowledgement follows proof that the profile write delivered the ID. A pending gain reaches JSONL only after the grant is durable.
- `spec/save_persistence.md` and `spec/analytics.md` document the versioned identity and delivery rules. The economic, display and input rules are unchanged.

All five changed GDScripts passed `--check-only`. Godot ran headlessly through `tools/godot_task_runner.py --task-id emb-01 --stream`. The final baseline ran the same proof with the four runtime scripts loaded from `9f2ac5715` in a scratch project inside the worktree. Logs are under `.godot/emb01-round3/`.

| Check | Observed result | Log |
| --- | --- | --- |
| Round-three regressions on `9f2ac5715` | `EMB01 CHECK FAIL checks=52 failures=6` | `baseline-repro.log` |
| `tools/emb01/check.gd`, including all prior rounds | `EMB01 CHECK PASS checks=364 failures=0` | `check.log` |
| `tools/skl01/check.gd` | `SKL01 CHECK PASS checks=1194 failures=0` | `skl01.log` |
| `tests/dragon_rewards_test.gd` | `Dragon rewards, gifts, wallet recovery and relic hooks passed.` | `dragon-rewards.log` |
| `tests/dragon_wallet_ack_test.gd` | `DRAGON WALLET ACK TEST: PASS (120 checks)` | `wallet-ack.log` |
| `tools/dfx02/focused.gd` | `DFX-02 FOCUSED: 2226 checks, 0 failures` | `dfx02.log` |
| `tests/save_resume_boundary_test.gd` | `TEST RESULT: PASS — committed save/resume boundary matrix` | `save-resume.log` |
| `tests/skill_progression_analytics_test.gd` | `TEST RESULT: PASS` | `skill-analytics.log` |
| Python default group, `--changed-since 9f2ac5715` | `Ran 199 tests in 32.864s`, `OK` | `python.log` |

The proof uses a synthetic saved analytics ID and 64 simulated later awards, matching the review reproductions. It discards the interrupted Save and Quit process's queued checkpoint retry before Continue. There are no new design placeholders, full-suite runs, or windowed captures. Whole-profile cloud races unrelated to award delivery remain out of scope.

## Fix round 2

On `064f7ebab`, the eviction regression had 65 shards after the exchange (expected 64) and 66 after Draw Strength (expected 65). The cloned runs produced one shard and one award event. The legacy fixture retained one shard and left its pending marker on disk.

The checkpoint now carries `undelivered_moltshard_award_id` only for an unconfirmed grant. A successful reward profile write clears the marker before the reward checkpoint is published. A wallet commit consumes only that marker, records the delivered award ID in its existing wallet receipt, and clears the marker when applying the receipt. Continue can clear it after a torn wallet write even without the capped award ledger. The patched eviction cases finish at 64 and 65 shards, respectively, with one award row each. The cloned runs produce two shards and two award rows. The legacy fixture replays the dragon with one shard and clears its pending marker.

### Award ID readers and writers

| Path | Behavior |
| --- | --- |
| `scripts/progression_store.gd:1656`, `scripts/run_engine.gd:1283` | Build the award ID from the saved unique analytics run ID used for completions. Use `run:N:seed:S` when the checkpoint has no saved unique ID or Continue minted the ID. The boss award records the ID as pending only if it grants a shard. |
| `scripts/run_scene.gd:29146`, `:32992` | Stage the first-dragon analytics row from the checkpoint's award ID. A successful reward write acknowledges the same ID in the checkpoint. |
| `scripts/run_scene.gd:30077`, `scripts/progression_store.gd:1473`, `scripts/run_engine.gd:1969` | The wallet patch reads the checkpoint marker, reuses existing award-ID deduplication, and stages the delivered ID with the held-wallet receipt. Applying that receipt clears the matching marker. |
| `scripts/progression_store.gd:1661`, `scripts/run_engine.gd:1985`, `scripts/run_scene.gd:29441`, `:30998`, `:32995`, `scripts/run_persistence.gd:306` | Continue, checkpoint writes, and departure can acknowledge delivery using a matching receipt already known to be on disk. A missing award ID alone never creates a pending grant. |
| `tools/dragon_boss_inspection.gd:103` | The deeper-dragon fixture uses the same identity helper for its simulated prior award. |
| `scripts/progression_store.gd:216`, `:1897`, `scripts/analytics_store.gd:294` | The ledger normalizer, Awakening eligibility, and analytics deduplication already treat IDs as opaque strings. No parser or migration needs to rewrite legacy award keys. |

### Verification

All six changed GDScripts passed `--check-only`. Each runtime check used the `emb-01` headless task runner. Logs are under `.godot/emb01-round2/`.

| Check | Observed result | Log |
| --- | --- | --- |
| Round-two regressions on `064f7ebab` | `EMB01 CHECK FAIL checks=52 failures=7` | `baseline.log` |
| `tools/emb01/check.gd` | `EMB01 CHECK PASS checks=311 failures=0` | `check.log` |
| `tools/skl01/check.gd` | `SKL01 CHECK PASS checks=1194 failures=0` | `skl01.log` |
| `tests/dragon_wallet_ack_test.gd` | `DRAGON WALLET ACK TEST: PASS (120 checks)` | `wallet-ack.log` |
| `tools/dfx02/focused.gd` | `DFX-02 FOCUSED: 2226 checks, 0 failures` | `dfx02.log` |
| `tests/skill_progression_analytics_test.gd` | `TEST RESULT: PASS` | `skill-analytics.log` |
| `tools/skl01/focused.gd -- --progression`, including `tests/suites/skill_run_suite.gd` | `SKL01 FOCUSED --progression PASS assertions=65 failures=0` | `skill-run.log` |
| `tests/save_resume_boundary_test.gd` | `TEST RESULT: PASS — committed save/resume boundary matrix` | `save-resume.log` |
| Python default group, `--changed-since 064f7ebab` | `Ran 199 tests in 34.032s`, `OK` | `python.log` |

`tests/dragon_rewards_test.gd` exited 1 before and after the fix with the same three wallet recovery assertions at lines 276, 280 and 286. They expect the former 50-Ember level-2 cost. The authored cost is 40. The assertions were left as written. See `dragon-rewards-baseline.log` and `dragon-rewards.log`.

Chosen fixture defaults are the clone IDs `emb01_clone_a` and `emb01_clone_b` and synthetic later awards up to the existing ledger limit. There are no new design placeholders or renderer captures. Whole-profile cloud races outside the wallet commits remain out of scope.

## Fix round 1

The new `tools/emb01/check.gd -- --round1-cases` regressions ran on `ad87684f9` before the fix. They reproduced an exchange that could not use its pending shard, a Draw Strength purchase that erased its pending shard, a 24-HP event logged as 3 HP, and three acknowledgement override parse errors.

1. Both wallet transactions replay the current run's first-dragon award against the profile inside `save_profile_fields()`. The award ID deduplicates the grant, including after the shard has been spent. The headless probe blocks both the production dragon award and profile acknowledgement writes, then restores writes before each wallet action. Draw Strength retains one shard. The exchange spends the recovered shard once. The receipt and one award analytics row survive Continue in both cases, with the bank still at 20.
2. Legacy profile migration uses the outbox event's existing `combat_unit_scale` marker. Current receipts retain their natural combat units even under an older profile schema. The probe stages 24 HP in a schema-5 profile, blocks the first JSONL append and checkpoint write, then verifies one JSONL row reporting 24 HP on both Continues.
3. All three test overrides accept and forward `wallet_commit`. The wallet and exchange presentation tests now expect the authored level cost and check the bank separately from the durable held balance. The acknowledgement-failure path verifies that replay delivers each wallet event exactly once.

Each Godot check used the `emb-01` task runner with `--headless`. All seven changed GDScripts passed `--check-only` before their runtime checks. The deferred analytics test used `--simulate-draw`. Logs are under `.godot/emb01-round1/`.

| Check | Observed result | Log |
| --- | --- | --- |
| Round-one regressions on `ad87684f9` | `EMB01 CHECK FAIL checks=92 failures=16` | `baseline.log` |
| `tools/emb01/check.gd` | `EMB01 CHECK PASS checks=247 failures=0` | `check.log` |
| `tools/skl01/check.gd` | `SKL01 CHECK PASS checks=1194 failures=0` | `skl01.log` |
| `tests/dragon_wallet_ack_test.gd` | `DRAGON WALLET ACK TEST: PASS (120 checks)` | `wallet-ack.log` |
| Exchange fixture through `tools/dfx02/focused.gd` | `DFX-02 SUITE Dragon exchange presentation: 2226 cumulative checks, 0 cumulative failures` | `exchange.log` |
| `tests/deferred_skill_analytics_test.gd -- --simulate-draw` | `TEST RESULT: PASS` (84 checks, zero errors) | `deferred-analytics.log` |
| `tests/save_resume_boundary_test.gd` | `TEST RESULT: PASS — committed save/resume boundary matrix` | `save-resume-boundary.log` |
| Python default group, `--changed-since ad87684f9` | `Ran 199 tests in 27.960s`, `OK` | `python.log` |

The new headless fixture starts with zero shards, resolves the authored depth-4 dragon, and stages the return trip using the acknowledged checkpoint's progression. The legacy fixture installs schema 5 after Continue so the real wallet handler writes into an older profile. There are no new design placeholders or renderer captures. Whole-profile cloud races outside the wallet commits remain out of scope.

## Initial implementation

## Acceptance

1. On `codex/skl-01` at `85bcfa35a`, the headless driver entered each fixture by pressing the production title Continue button. The entrance trade changed 80 held and 20 banked to 330 held and 330 banked. Draw Strength changed 280 held and 20 banked to 240 held and 240 banked. A trade after a cloud profile arrived replaced bank 91, level 3, Reaver’s Edge rank 2, and revision 11 with bank 330, level 1, empty ranks, and revision 2. `_sync_progression_from_run()` creates a live progression view whose `embers` field represents held currency. Both handlers previously passed that view through `transact_run_wallet()` and saved the entire candidate as the standalone profile.
2. The trade now leaves 330 held and 20 banked. Draw Strength leaves 240 held and 20 banked at the authored cost of 40. The probe checks shards, level, ranks, free skill points, revision, receipt balance and sequence, the analytics payload, and single event delivery. Save and Quit and a new Continue preserve both wallets after each transaction.
3. Both actions derive a field patch using `save_profile_fields()` inside its serialized disk transaction. The patch carries level or Moltshards, the revision, the wallet receipt, and its analytics outbox entry. The wallet’s analytics acknowledgement also patches its own fields against disk. A cloud profile retains its bank, level, ranks and unrelated fields through a trade. If a cloud level changes the Draw Strength quote, the first attempt spends nothing and the Hearth refreshes to the current quote. A fresh attempt purchases one level at that quote while preserving the cloud bank and ranks. Two unreadable-profile cases compare the profile and checkpoint byte-for-byte and verify the existing `save_failed` event. Two torn-checkpoint cases recover the exact held balance on Continue. Draw Strength also recovers its undelivered analytics outbox entry. The second Continue confirms each receipt and event are applied once.
4. Embrace writes the held total of 330, records terminal withdrawal, and clears the resumable run. Calling Embrace again leaves the written profile byte-for-byte identical. Abandoning after a trade clears the wallet and records 330 for recovery. The existing resume suite also passes its interrupted defeat settlement check.
5. The wallet writer audit follows below. The retired card-mod handler now uses the bank-aware profile source and returns when its purchase adapter makes no change.

## Wallet writer audit

| Path | Disposition |
| --- | --- |
| Run wallet projection, `scripts/run_scene.gd:34310` | Correct as a live view. It puts held Embers in `_progression` for display and affordability. The standalone profile must be written through a bank-aware path. |
| Entry trade and both level purchase routes, `scripts/run_scene.gd:30040`, `:30100`, `scripts/progression_store.gd:1441`, `:1467`, `:1608` | Fixed. The pure wallet calculation still accepts a run-wallet view. The stand-alone profile patch never includes that temporary `embers` value. Draw Strength in both the entrance and Hearth uses the same commit path. |
| Receipt replay and analytics, `scripts/run_engine.gd:1965`, `scripts/run_scene.gd:30072`, `:32977`, `scripts/progression_store.gd:1489` | Correct. Replay takes the held amount from `receipt.balance` and checks the sequence. Wallet acknowledgement patches the outbox and any new completion bookkeeping. The generic acknowledgement path still uses its existing bank-aware profile snapshot. |
| Skill learn and reset, `scripts/run_scene.gd:30703`, `:30844`, `:30958` | Bank handling is correct. Both start from `_authoritative_profile_progression()`, which restores the disk bank when the active progression is newer. Their whole-profile cloud race is outside this unit. |
| Retired card-mod purchase, `scripts/run_scene.gd:32702`, `scripts/progression_store.gd:2028` | Fixed a dormant writer. The handler could save the live held-wallet projection even when the retired purchase was a no-op. It now uses the bank-aware profile source and skips the no-op. |
| Hearth Linger and leave, `scripts/run_scene.gd:28099`, `:28106` | Correct. They write a run checkpoint. Hearth dialogue flags at `scripts/run_scene.gd:6544` patch their own fields. |
| Event and vendor wallets, `scripts/event_rules.gd:229`, `scripts/run_engine.gd:1424`, `:1667`, `:1723`, `scripts/run_scene.gd:28313`, `:28357`, `:35233` | Correct. Gains and spending change the run wallet and go through checkpoint persistence. |
| Opening Boon, `scripts/opening_boon_rules.gd:210`, `scripts/opening_boon_flow.gd:182` | The Ember grant updates held currency. The separate heirloom/profile write uses embedded progression. It is a whole-profile write and remains outside this unit. |
| Embrace, `scripts/run_scene.gd:28050`, `scripts/opening_boon_recovery.gd:63` | Correct. The terminal write sets the bank to the held total. The existing terminal checkpoint can replay the settled bank if the profile write was interrupted. |
| Victory, defeat, abandonment and Return to Title, `scripts/run_scene.gd:28882`, `:29473`, `:29503`, `:29515`, `:29653`, `:34509`, `scripts/progression_store.gd:2002`, `scripts/opening_boon_recovery.gd:92` | Correct under existing terminal rules. Victory settles carry, and an already-settled result reuses its bank. Defeat and abandonment clear currency and record the held loss for recovery. Return to Title persists the terminal progression. |
| Explicit save, Save and Quit, OS close, and active run replacement, `scripts/run_scene.gd:29554`, `:29597`, `:29641`, `scripts/run_persistence.gd:294`, `:306`, `scripts/opening_boon_recovery.gd:78` | Bank handling is correct. The active checkpoint retains held currency and the profile candidate takes its bank from disk. These separate read and full-write paths still have their existing cloud race. |
| Profile repair and other room receipts, `scripts/run_scene.gd:29208`, `:30931`, `:30958`, `:30982`, `:34336`, `:34353` | Bank handling is correct. Awards and progression repair use the bank-aware profile source. Tutorial and Grimoire receipts patch their own fields. |
| New descent and legacy bank refund, `scripts/run_scene.gd:9754`, `:9814`, `scripts/run_engine.gd:134`, `scripts/progression_store.gd:423` | Correct. A new run initializes held currency from the bank. The legacy upgrade migration adds a refund to the existing progression balance, with no live wallet input. |

## Verification

Each Godot check used `python3 tools/godot_task_runner.py --task-id emb-01 --stream -- godot --headless --path . --script <script>`.

| Check | Observed result | Log |
| --- | --- | --- |
| `tools/emb01/check.gd -- --baseline-cases` on `85bcfa35a` | `EMB01 CHECK FAIL checks=65 failures=8` | `.godot/emb01-baseline.log` |
| `tools/emb01/check.gd` | `EMB01 CHECK PASS checks=195 failures=0` | `.godot/emb01-check.log` |
| `tests/main_menu_resume_test.gd` | `TEST RESULT: PASS — main menu resume safety` | `.godot/emb01-resume.log` |
| `tools/skl01/check.gd` | `SKL01 CHECK PASS checks=1194 failures=0` | `.godot/emb01-skl01.log` |
| `tools/skl01/focused.gd -- --progression` | `SKL01 FOCUSED --progression PASS assertions=65 failures=0` | `.godot/emb01-skl01-progression.log` |
| `python3 tools/run_python_suite.py --shards 4 --changed-since 85bcfa35a --output-dir .godot/emb01-python` | `Ran 199 tests in 27.816s`, `OK` | `.godot/emb01-python.log` |
| `python3 tests/test_rules_text_lint.py` | `PASS: Rules text lint (15 existing hits)` | `.godot/emb01-rules-text.log` |
| Headless `ResourceUID` generation | `EMB01 UID generated` | `tools/emb01/check.gd.uid` |
| `git diff --check` | Exit 0 |  |

The induced checkpoint and analytics failures emit expected errors during the torn-write cases. The resume suite emits the existing deferred Grimoire warmup warning at `scripts/main_menu.gd:1222`. The Python runner finished successfully and could not update its timing cache under the read-only Git directory.

## Chosen defaults

The headless driver uses a 30-second scene handoff deadline, a three-frame title warmup, reduced motion, and isolated `user://emb01_*` saves and analytics. Its newer cloud profile has 91 banked, level 3, Reaver’s Edge rank 2, and revision 11. The cloud Draw Strength fixture starts with 400 held so it can afford the higher authored quote. The base cases use the brief’s amounts and the skl-01 seed 81 and Hearth coordinate `(0, 2)`.

## Proof for the design owner

This is a save-only change. There are no renderer captures or windowed proof commands. The two full suites remain part of the owner’s merge verification.

`TODO_DESIGN` placeholders: none. Remaining scope: the pre-existing cloud race in whole-profile paths outside the two wallet transactions.
