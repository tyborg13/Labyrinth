# skl-01 implementation and proof

## Fix round 3

Reviewed `a18019e6b`. Both protected data files match `b0f60b7aa`. Save and Quit, starting-relic gifts, level purchases, terminal settlement, and the existing progression-repair writer retain their release transaction paths. Their profile saves retain the disk-owned migration ticket when it is pending.

| Finding | Status | Change and focused proof |
| --- | --- | --- |
| 1. A field patch can create a default profile after a bad read | **FIXED** | [progression_store.gd:494](../../scripts/progression_store.gd#L494) requires a readable live profile or backup in the transaction. `_test_profile_patch_requires_existing_profile` verifies no creation for a missing file, byte equality for malformed JSON, and bank, ranks and unrelated-field retention when a backup is readable. |
| 2. Run receipts overwrite newer permanent progression | **FIXED** for the skl-01 writers. **PRE-EXISTING** release cloud overwrite reproduced below. | [run_scene.gd:30918](../../scripts/run_scene.gd#L30918) replaces the run-synced writer with a tutorial receipt patch derived from disk. The Umbra marker and dialogue handlers patch their own fields at [run_scene.gd:34312](../../scripts/run_scene.gd#L34312) and [run_scene.gd:6516](../../scripts/run_scene.gd#L6516). `_test_tutorial_receipt_preserves_newer_profile` keeps 20 banked, level 3 and rank 2 while advancing the receipt revision from 11 to 12. The room does not adopt that newer revision. |
| 3. Moltshard exchange and Draw Strength bank held Embers | **PRE-EXISTING** | The release reproductions below cover both transactions. Their existing call sites remain at [run_scene.gd:30040](../../scripts/run_scene.gd#L30040), [run_scene.gd:30086](../../scripts/run_scene.gd#L30086) and [progression_store.gd:1441](../../scripts/progression_store.gd#L1441). |
| 4. Save and Quit can restore or drop the ticket | **FIXED** | [progression_store.gd:533](../../scripts/progression_store.gd#L533) reads ticket ownership from disk. [progression_store.gd:747](../../scripts/progression_store.gd#L747) and [progression_store.gd:821](../../scripts/progression_store.gd#L821) strip the ticket on checkpoint load and encode. [run_persistence.gd:303](../../scripts/run_persistence.gd#L303) omits it from the departure snapshot. `_test_notice_waits_for_boon_and_departure` tests a pending ticket and an acknowledged ticket injected into an old checkpoint, with actual Continue and Save and Quit. |
| 5. A departing room or Opening Boon can consume the toast | **FIXED** | [run_notification_queue.gd:194](../../scripts/run_notification_queue.gd#L194) defers paint and confirmation. [run_scene.gd:9729](../../scripts/run_scene.gd#L9729) blocks it during departure and Opening Boon. `_test_departing_room_does_not_paint_notice` exercises the real Save and Quit button while the menu holds a queued notice. `_test_notice_waits_for_boon_and_departure` checks the actual Opening Boon panel. |
| 6. Failed acknowledgement repeats the notice after the profile becomes writable | **FIXED** | [progression_store.gd:494](../../scripts/progression_store.gd#L494) retains a session retry and [progression_store.gd:555](../../scripts/progression_store.gd#L555) retries after a successful existing whole-profile write. Both cases of `_test_failed_notice_retries_without_refunding` obstruct the first acknowledgement, then recover through a tutorial receipt or Save and Quit. Across each boundary the migrated build has one free point, three Moltshards and 20 banked Embers. `_test_failed_warning_retains_checkpoint_receipt` covers a completed Umbra dialogue receipt surviving a stale profile at [loaded_room_state.gd:35](../../scripts/loaded_room_state.gd#L35). |
| 7. Fire condition popups assume player-created Fire | **FIXED** | [card_display_overrides.gd:195](../../scripts/card_display_overrides.gd#L195) resolves Fire conditions against the actual aimed surface source. [run_scene.gd:17925](../../scripts/run_scene.gd#L17925) passes the aim from the existing card popup. `_check_fire_condition_creator` compares a Scorch popup, tile tooltip and combat contact for both creators. With Pyre and no Kindling, no aim reads the authored 2/3, enemy-created Fire reads 2/3, and player-created Fire reads 4/5. The placement path still projects the player's source. |

### Pre-existing save bugs

Release `0180ff81b` was run headlessly with its unmodified scripts and data in a task-local project that links to the release checkout. The local driver and output are `.godot/skl01/round3/release/release_repro.gd` and `.godot/skl01/round3/release.log`. All cases start through the real title Continue button.

- **Entrance Moltshard exchange.** Use an entrance checkpoint with services unlocked, three Moltshards, 80 held and 20 banked. In release the covered refresh first overwrites the bank. Install 20 banked again before taking the trade to isolate the transaction. Release records `RELEASE AFTER exchange held=330 bank=330 level=1 skills=[] rev=2`. The current branch reaches the action with the original 20 banked and still writes 330 after the trade. The release call at `scripts/run_scene.gd:32310` copies held Embers into the scene progression via `:36564`, and `:32317` writes the whole wallet candidate from `scripts/progression_store.gd:1443`.
- **Entrance Draw Strength.** Use the same checkpoint with 280 held and 20 banked so it can pay release's 180-Ember level-2 cost. Continue, install 20 banked again, and select Draw Strength. Release records `RELEASE AFTER draw_strength held=100 bank=100 level=2 skills=[] rev=2`. The current branch writes its post-purchase 240 to the bank due to the director's 40-Ember cost. On release, the held-balance candidate is prepared at `scripts/run_scene.gd:32364` and written whole at `:32369`. An 80-Ember fixture cannot exercise the release purchase at the release cost.
- **Newer profile arrives while a room is active.** Continue a level-2 combat checkpoint. After reveal, install a level-3 profile with Quick Wits and revision 11. Acknowledge the Umbra tutorial. Release records `RELEASE AFTER cloud held=80 bank=80 level=2 skills=[] rev=2`. `scripts/run_scene.gd:9026` writes the room's older progression snapshot. skl-01 had changed this specific tutorial writer, so the required field-only patch also closes this repro in the current branch. The equivalent current fixture leaves level 3, Reaver's Edge 2, 20 banked and revision 12. The diff does not revise other cloud save paths.

### Verification

| Check | Exact observed result |
| --- | --- |
| New resume regressions on `a18019e6b` | `TEST RESULT: FAIL — 44 main menu resume safety failure(s)` |
| Scorch regressions on `a18019e6b` | `SKL01 CHECK FAIL checks=1194 failures=2` |
| Production Continue and Save and Quit regressions plus resume suite | `TEST RESULT: PASS — main menu resume safety` |
| Save and resume boundaries | `TEST RESULT: PASS — committed save/resume boundary matrix` |
| Guided combat | `GUIDED COMBAT TUTORIAL INTEGRATION TEST: PASS` |
| Card display | `CARD DISPLAY OVERRIDES TEST RESULT: PASS (16744 checks, 0 failures)` |
| Notification queue | `HEIRLOOM NOTIFICATION TEST RESULT: PASS` |
| Unit check | `SKL01 CHECK PASS checks=1194 failures=0` |
| Rules-text lint | `PASS: Rules text lint (15 existing hits)` |
| Text budget | `Ran 6 tests in 0.148s`, `OK` |
| UI identity | `Ran 25 tests in 4.674s`, `OK` |
| Python default group | `Ran 199 tests in 27.266s`, `OK` |
| Parser | All 11 changed GDScript files passed `--check-only` through the task runner. |

Logs are in `.godot/skl01/round3/`. The save tests deliberately obstruct profile and checkpoint writes. The older resume matrix also retains the deferred title Grimoire warmup warning when it tears down a menu before its awaited frame, reproduced in `round2/menu-baseline.log` at `scripts/main_menu.gd:1222`. No change to that title behavior is included here.

The save fixture uses three Moltshards, 80 held and 20 banked Embers, the existing seed 81, and a ten-revision gap for the cloud repro. The affordable release Draw Strength fixture uses 280 held Embers. The production acknowledgement is driven by `frame_post_draw`. Headless proof exercises the same guards using the process-frame branch. No native window or full suite was run. No new design placeholders.

## Fix round 2

Based on `1b2c2f3e0`. Both protected data files still match the director's `b0f60b7aa`. The Pass/Defiance issue from review finding 7 is outside this round.

| Item | Status | Focused proof |
| --- | --- | --- |
| 1. Continue and the first Umbra warning | **FIXED** | `_test_continue_records_umbra_without_banking` runs two production Continue transitions. Each reports 80 held, 20 banked, and warning marker 1. The same fixture on the baseline reported 80 banked. Warning and Grimoire writes patch standalone profile fields. Startup dialogue and tutorial profile writes retain the disk bank. |
| 2. Transient progression repair failure | **FIXED** | `_test_notice_preserves_failed_progression_repair` blocks the profile temp file until reveal. Acknowledgement clears the ticket without changing either revision. The next Continue repairs the saved level-3 build with Reaver's Edge 2, keeps the bank, and leaves the ticket cleared. The baseline failed the revision and recovery assertions. |
| 3. Notice displayed once | **FIXED** | `_test_event_defers_skill_notice_until_visible` resumes an old open event, leaves before it ends, and resumes again. The ticket remains pending through the event and Survey map. After they close the result is `CONTINUE EVENT closed_mode=room visible=true pending=false`. The baseline consumed the ticket during Continue. |
| 4. Fire creator on card popups | **FIXED** | `_check_review_regressions` checks the Firebrand Volley popup through the card keyword path. Enemies take 6 entering and 7 at turn start with Kindling 2 and Rite of the Pyre. The baseline popup displayed 4 and 5. |
| 5. Fire tile copy | **FIXED** | `_check_review_regressions` checks exact hero-only wording with Salamander Heart active, unchanged enemy wording, and the original sentence when the values match. Rules-text lint and the text budget pass. |
| 6. Active Rite badges | **FIXED** | `_check_review_regressions` reads active Rite HUD entries. Noon shows Light 4, Mountain and Salamander Heart show 5 Stoneskin. Card and HUD use the same projection on the authored base text. `combat_hud_badges_test.gd` also passes. |
| 7. Registered performance paths | **FIXED** | Representative and broad Skills workloads pass parsing and headless fixture/interaction smoke. The representative baseline fails parsing on `_measure_ability_action_matrix()`. The remaining-surface route now uses the ordinary treasure claim. The registered combat-boundary and card-query CPU probes use ranked fixtures and exited 0. |
| 8. Controller Down | **FIXED** | `controller_screen_sweep.gd -- --skill-learn-focus-only` checks that Down keeps focus inside Character on a visible, enabled control. |
| 9. Isolated Continue settings | **FIXED** | `main_menu_resume_test.gd` sets `user://main_menu_resume_test_settings.json` before its Continue fixtures. The round-1 campfire case still passes. |

### Verification

All logs are under `.godot/skl01/round2/`. The initial baseline replays used the current focused assertions against the original runtime. `check-baseline.log` reports `SKL01 CHECK FAIL checks=1193 failures=5`. `menu-baseline.log` reports the bank overwrite, acknowledgement revision changes, and missing event notice. The deliberately obstructed profile write still emits the expected error during the final passing menu test.

| Check | Exact result |
| --- | --- |
| Main Menu resume and Continue | `TEST RESULT: PASS — main menu resume safety` |
| Unit check | `SKL01 CHECK PASS checks=1193 failures=0` |
| Controller | `CONTROLLER SCREEN SWEEP: PASS (0 findings)` |
| Save/resume boundary | `TEST RESULT: PASS — committed save/resume boundary matrix` |
| Guided combat | `GUIDED COMBAT TUTORIAL INTEGRATION TEST: PASS` |
| Card display and HUD badges | `CARD DISPLAY OVERRIDES TEST RESULT: PASS (16744 checks, 0 failures)` and `COMBAT HUD BADGES TEST: PASS` |
| Representative and broad workloads | Both headless smoke logs report `SKL01 WORKLOAD SMOKE: PASS (0 failures)`. The temporary driver reuses workload setup and routed UI actions. It records no renderer timings. |
| CPU and integration benchmarks | `BOUNDARY CPU PERF RESULT` covers 4 cases. `CARD QUERY COST MATRIX RESULT` covers 18 cases with `failures: []`. `RUNTIME INTEGRATION PERF RESULT` has `semantic_errors: []`. All exited 0. |
| Changed GDScript | 14 scripts passed `--check-only` through the task runner. Per-script logs are in `parser/`. |
| Rules text lint | `Ran 5 tests in 5.259s`, `OK`, `PASS: Rules text lint (15 existing hits)` |
| Text budget | `Ran 6 tests in 0.073s`, `OK` |
| UI identity | `Ran 25 tests in 3.804s`, `OK` |
| Python default group | `Ran 199 tests in 26.588s`, `OK` |

The event test uses a 3-second dismissal watchdog and the notification queue's fixed test clock. Production acknowledgement uses the first visible rendered frame. The headless proof uses the next process frame. Native-only benchmark timing modes were outside the available window-server environment. No windowed runs or full test suites were started.

## Fix round 1

Reviewed `5c9097a17` and built on the director's `b0f60b7aa`. Both protected data files match HEAD. The table references the reviewed lines before the fix and the working-tree lines after the fix.

| Item | Before | After |
| --- | --- | --- |
| D1 | `skill_tree_library.gd:76` substituted a placeholder for Off Balance. | `skill_tree_library.gd:74` reads normal schema-2 text. `data/glossary.json:601` holds the rank-one text. The text budget test uses the same comparison for every skill. |
| D2 | `tests/run_tests.gd:5475` and `:7301` expected 50. | `tests/run_tests.gd:5475`, `:7301`, `:7303`, and `:7329` use 40, matching the director's cost. The other 50-Ember matches are unrelated prices, fixtures, or historical results. |
| D3 | `skill_tree_library.gd:80` formatted rank zero as +0. | `skill_tree_library.gd:76` displays rank one for unlearned dials. `tools/skl01/check.gd:68` checks every rendered row. The windowed probe also checks before capture. |
| D4 / review 3 and 4 | `forced_relic_rules.gd:75` used one boosted base for every participant. `board_attack_rules.gd:158` passed boosted damage to Reflect. | `forced_relic_rules.gd:70` assigns the bonus only to enemy participants. `board_attack_rules.gd:158` excludes the enemy-only bonus from the return hit. Rank-3 Yoke deals 5 to the enemy mover and 2 to the hero blocker. Range-2 Cold Grasp reflects 7. Both preview checks and the Pass loss projection match. The named glossary entries use the director's copy. |
| D5 / review 1 | `illusion_card_rules.gd:365` and `:379` called deleted loot-refund helpers. | `illusion_card_rules.gd:357` retains only the ordinary pickup on arrival. The Empty Husk suite exercises swapping, collection, Block transfer, ground entry, and preview. |
| R2 | `run_scene.gd:9763` wrote the run-synced dictionary to the profile. | `run_scene.gd:9758` loads the standalone profile before acknowledging the receipt. Covered Grimoire discovery now saves only its own fields at `run_scene.gd:34337`. The permanent Continue case starts at `tests/main_menu_resume_test.gd:74`. |
| R5 | `action_icon_library.gd:584` overwrote ground popup text. | `action_icon_library.gd:584` preserves the contextual tooltip. Rime Shard displays Expose 5 at Bitter Cold 3. Firebrand Volley displays ranked Fire. |
| R6 | `board_surface_presentation.gd:56` passed the surface kind alone. | `board_surface_presentation.gd:58` passes the actual Fire source to the shared resolver at `rite_rules.gd:141`. The proof observes 6 entry and 7 turn-start damage for Kindling 2 with Rite of the Pyre. |
| R7 | `card_display_overrides.gd:151` copied base Rite rows. | `card_display_overrides.gd:205` projects the authored Rite effects into the existing rules rows. Noon shows Light 4. Mountain and Salamander Heart show 5 Stoneskin. |
| R8 | `run_scene.gd:9740` queued the notice underneath the transition. | `menu_run_transition.gd:313` hides the cover, then calls the scene reveal hook at line 318. The production Continue test advances beyond the normal duration under cover and verifies the full duration after reveal. |
| R9 | `analytics_snapshots.gd:122` and `run_score_rules.gd:195` lost legacy IDs. | Both callers now use `skill_tree_library.gd:168` to read legacy lists when ranks are absent. The production replacement test checks the old IDs in `run_ended` and an empty rank map. |
| R10 | `tests/suites/event_rules_suite.gd:673` passed a removed second argument. | The same line calls the one-argument API. The existing no-card and no-heal assertion executes. |
| R11 | Controller and campfire probes used the graph or its detail control. Performance drivers used the combat skill sigil. The audit treated the schema root as the roster. | `controller_screen_sweep.gd:638` and `campfire_choice_probe.gd:87` use Learn rows. The integration and frame benchmark drivers drop the retired cases. The obsolete skill-material probe, sidecar, and registration are deleted. `tools/text_audit.py:604` reads `skills` and the authored text fields. Stale source anchors found during live reconstruction were also repaired. |
| R12 | The prior reset proof checked only Moltshards. The off-slot save assertion was removed. | `tools/skl01/check.gd:80` compares the entire saved profile and reset-event count after Cancel. `tests/save_resume_boundary_test.gd:539` checks armor stow, an empty trinket slot after sale, and idempotent reload. |
| R13 | `run_engine.gd:357` kept retired fields in saved reward/escape boards. Forecast and tutorial setup still wrote the banks. | `run_engine.gd:1848` scrubs saved boards alongside active and queued combat. `pass_forecast_turn_start.gd:60` and `guided_combat_scenario.gd:81` no longer create the retired keys. The save suite exercises all three saved-board containers. |

The deleted-helper grep covers calls to all 38 removed engine methods. Production has zero callers of the retired loot functions. Revision-specific proofs under `tools/txt24`, `tools/txt27`, `tools/fx19`, `tools/gfix53`, and `tools/vrb03` retain their historical calls. The runnable frame benchmark was the additional non-archived caller found and updated.

The four `tools/skl01/*.gd.uid` sidecars are ready to include in the director's commit. Two retain IDs generated during initial integration, and two use IDs generated by Godot in this round.

### Round-one verification

Logs are in `.godot/skl01/round1`. The normal macOS headless certificate diagnostic and intentional save-failure fixtures appear in the logs.

| Check | Observed result |
| --- | --- |
| Headless unit check | `SKL01 CHECK PASS checks=1187 failures=0` |
| Event rules, Empty Husk, Reflect, Yoke | `SKL01 FOCUSED --review-rules PASS assertions=84828 failures=0` |
| Hearth cost and level-up | `SKL01 FOCUSED --review-hearth PASS assertions=61 failures=0` |
| Ranked progression | `SKL01 FOCUSED --progression PASS assertions=65 failures=0` |
| Production Continue and legacy abandon | `SKILL CONTINUE attempt=1 mode=campfire held=80 banked=20 notice=true`, `SKILL CONTINUE attempt=2 mode=campfire held=80 banked=20 notice=false`, and `TEST RESULT: PASS — main menu resume safety` |
| Open Arsenal and saved boards | `TEST RESULT: PASS — committed save/resume boundary matrix` |
| Controller Learn | `REGRESSION SKILL_LEARN_FOCUS: PASS`, `CONTROLLER SCREEN SWEEP: PASS (0 findings)` |
| Campfire probe | `HEADLESS SEMANTICS ONLY: no renderer captures`, `TEST RESULT: PASS Ember Hearth visual and input sequence` |
| Card projection and keywords | `CARD DISPLAY OVERRIDES TEST RESULT: PASS (16744 checks, 0 failures)`, `SHORT CARD TOOLTIPS TEST RESULT: PASS (665 checks, 0 failures)` |
| Board and tile tooltips | `TEST RESULT: PASS board surface presentation`, `BOARD TILE TOOLTIP ROUTES: PASS (12 capture states; real X input; native popup layout; headless, no pixels)` |
| Grimoire, run score, skill analytics, guided combat | `GRIMOIRE PERFORMANCE RESULT: PASS`, `RUN SCORE TEST RESULT: PASS`, `TEST RESULT: PASS`, `GUIDED COMBAT TUTORIAL INTEGRATION TEST: PASS` |
| Runtime integration benchmark | `RUNTIME INTEGRATION PERF RESULT` reported `semantic_errors: []` and the runner exited 0. The windowed frame benchmark passed parsing. |
| Parser checks | `SKL01 ROUND 1 PARSER checked=33 failures=0` including 30 GDScript scripts and the three Python files. The focused harness preloads `tests/run_tests.gd`. |
| UI identity | `Ran 25 tests in 3.863s`, `OK` |
| Rules text lint | `Ran 5 tests in 5.234s`, `OK`, `PASS: Rules text lint (15 existing hits)` |
| Text budget | `Ran 6 tests in 0.079s`, `OK` |
| Text audit | `TEXT AUDIT SELF-TEST RESULT: PASS`, `TEXT AUDIT LIVE BUILD: 6784 strings, 10 artifacts`, `Schema-2 Off Balance refs: 2`. Artifacts were built in memory using the fresh runtime export. |
| Performance tool tests | `Ran 15 tests in 0.025s`, `OK` |
| Python default | `Ran 199 tests in 27.282s`, `FAILED (failures=1)`. Git's tracked-file inventory is missing the four prepared sidecars. The existing guard passed separately when checking the inventory with those four files included. No Git metadata was changed. |

No `TODO_DESIGN` remains from this unit. The chosen test-only fixtures use a 30-second Continue watchdog and a rank map totaling 13 points for the level-14 frame benchmark. The previous pacing measurements used the original 50-Ember proposal.

### Proof for the design owner

The placeholder probe is ready for native capture at 1920×1080 and 100% UI scale. It verifies the pre-learn text, Learn, Reset focus, confirmation and the final profile. Expected capture names are `01_learn_focus.png`, `02_reset_focus.png`, `03_reset_confirmation.png` and `04_reset_complete.png`. Their absolute paths will be recorded in the manifest. No windowed work ran in this round.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/skl-01 && python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy tools/skl01/probe.gd --task-id skl-01 --expect-size 1920x1080 --proof-contract tools/skl01/proof_contract.json --result-manifest .godot/skl01/round1/visual-proof.json
```

## Initial implementation and pacing record

The material below records the first implementation before the director changed the price and copy.

Worktree `codex/skl-01`, high-risk progression and combat work. The working changes are uncommitted. The owner's schema-2 `data/skills.json` is byte-identical to HEAD. Level 2 costs 50 Embers. All other levels retain their table entries.

## Acceptance criteria

| # | Implementation and evidence |
| --- | --- |
| 1 | The data-driven model exposes 19 skills and ranks, earned/spent/free points, eligibility and its authored reason, one mastery and the demo lock. The focused matrix covers all skills at each unlock step, 7 and 8 spent points, exclusivity, and demo mode. Character and the campfire flow use the same profile transaction. |
| 2 | The existing confirmation clears the entire rank map for one Moltshard outside combat. Headless scene checks cover Learn, focus links, cancel, confirmation and persistence. |
| 3 | Schema 8 refunds every old learned skill and uses a durable one-time notice receipt. The continuation path clears retired flags, arms and play banks, and retains pending reward and merchant benefits. Full and demo profiles are tested. |
| 4 | Removed the combat Abilities control, activation and targeting flows, rerolls and new pending rewards, True Bearing, Open Arsenal and legacy combat rules. Glossary rows and old registered icons are retired. The Grimoire has no authored pages for the old IDs. The grep appendix describes retained references. |
| 5 | All seven dials work at ranks 0–3. Existing card display overrides, resolved attacks, ground tooltips and collision events show the same totals. The test checks player Fire and Ice at all four ranks. |
| 6 | The placeholder uses a scrollable list grouped by path, with the existing points and Moltshard header and Reset confirmation. Learn and Reset are in the keyboard/controller focus loop. |
| 7 | Rank 0 uses its current value in the row and rank 1 in its tooltip. Rank 1 uses the protected singular templates when present. Glossary rows carry rank-one copy. Off Balance uses the required placeholder because the protected sentence fails lint. |
| 8 | Append-only analytics retains `progression_skills` and adds `progression_skill_ranks` to snapshots and `rank` to Learn. Reset counts cleared ranks. A production-scene check reads the emitted Learn and Reset JSONL. |
| 9 | The two run-hunt cohorts and their percentiles are below. |
| 10 | `spec/meta_leveling.md` covers schema 2, ranked progression, reset, migration and demo. The screen is marked skl-03. |
| 11 | New typed array declarations use typed locals and assignment through their typed API. The parser pass covers touched GDScript. |

## Shared API

- `SkillTreeLibrary.definitions()`, `definition(id)`, `ordered_ids()`, `paths()`, `effect(id)` and `rule(key)` expose the roster and its rules.
- `max_rank(id)`, `rank(ranks, id)`, `rank_value(id, rank)`, `effect_value(ranks, type)` and `description(id, rank)` expose the values and rank-filled text. Description markup resolves on the view's existing inline-text path. The rank-zero hover asks for rank 1.
- `points_earned(level)`, `points_spent(ranks)`, `points_free(ranks, level)`, `chosen_mastery(ranks)`, and `is_demo_locked(id)` expose build accounting.
- `can_learn(ranks, level, id)` returns `{allowed, reason}`. `learn(ranks, level, id)` returns a new rank map. `normalized_ranks(value, level)` repairs serialized data without filling unspent points.
- `ProgressionStore.skill_ranks(profile)`, `skill_learn_status(profile, id)`, `learn_skill(profile, id)` and `reset_skills(profile)` use the same model. Profile saves and Character retain their current transaction ownership.
- Run and combat snapshots carry `skill_ranks`. `CombatEngine.skill_effect_value(state, type)` reads the run snapshot copied into combat. Existing delivered and undelivered legacy trigger receipts retain their historical activation classification.

## Dial displays

| Dial | Effective number | Existing display path |
| --- | --- | --- |
| Reaver's Edge | Melee damage + rank | Final damage and action modifiers feed card face, rules description and targeted damage preview. |
| Kindling | Enemy Fire entry 2 + rank, start 3 + rank | Board Fire tooltip and contextual card keyword panels. Combat contact and damage presentations consume the same base contact rule. Player entry/start remain 2/3. |
| Conductor | Positive Chain reach + rank | Chain chip and its glossary amount in projected cards, with resolved hopping and displacement in live/preview route calculations. |
| Battering Wind | Player-caused Collision 2 + rank per unmoved tile | Collision glossary copy and committed contact events consumed by the collision preview. |
| Granite | Each positive player Stoneskin gain + rank | Numeric give actions use card projection. The engine also applies the dial to conversions and relic gains. Shrug Off's variable conversion has no existing gain numeral on its face. |
| Lamplight | Player Light radius + rank | Numeric Light chips and created-source radius in the board tooltip. Player Light auras use their existing coverage without changing brazier radius. |
| Bitter Cold | Enemy Ice Expose 2 + rank | Board Ice tooltip, contextual card keyword panels, Ice contact status preview and Expose event. Player Expose remains 2. |

The unbound Grimoire definitions retain the static rules. Existing contextual glossary panels supply the ranked amount on the source that owns it. No extra HUD readout was added for Chain routing or Stoneskin from a variable conversion.

## Migration cases

| Legacy profile | Observed result in full and demo |
| --- | --- |
| Level 1, no skills | Zero free points and an empty rank map. The notice is acknowledged once. |
| Level 7, six old skills and one Deferred Choice card | Six free points. The saved card enters the next offer once. The notice does not return after profile reload. |
| Level 20, 19 old skills including one keystone, active combat | Nineteen free points. The checkpoint retains its combat mode and discards legacy selected IDs, flags and banked plays. |

The run suite also tests held merchant stock, Moltshard award replay, deferred card reward fallbacks and bidirectional progression revision behavior. The relic suite retains the old deferred relic compatibility fixture. The save/resume matrix tests a nested pending combat checkpoint.

## Chosen defaults

- Logic proof seed `84301` and the repository's existing Chain combat fixture. For the placeholder proof only, level 7 with two starting Reaver's Edge ranks, one Kindling rank in the renderer fixture and one Moltshard.
- Renderer proof uses a 1920×1080 viewport at 100% UI scale and eight process frames per capture.
- Pacing uses seeds 1–40, one fresh demo profile and one completed run per seed, at most three workers, no Embrace, and the existing run-hunt policy. The sample is taken when mode first becomes campfire at that run ID and coordinate. Percentiles are inclusive linear interpolation.
- Natural pacing uses normal Health. The separate survival diagnostic uses the harness's 9,999 Health override. Both use fixed FPS 60 for repeatability. The diagnostic measures Ember visits when combat losses do not prevent reaching the Hearth.

## Proof for the design owner

No windowed runs were attempted. Expected captures are `01_learn_focus.png`, `02_reset_focus.png`, `03_reset_confirmation.png` and `04_reset_complete.png` under the runner's isolated `user://probes/skl01/`. The manifest records their absolute paths.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/skl-01 && python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy tools/skl01/probe.gd --task-id skl-01 --expect-size 1920x1080 --proof-contract tools/skl01/proof_contract.json --result-manifest .godot/skl01/visual-proof.json
```

The following legacy analytics checks use real rendered frames. Headless execution printed `Timed out waiting for native rendered frames` before exercising their cases.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/skl-01 && python3 tools/godot_task_runner.py --task-id skl-01 --stream -- godot --display-driver macos --audio-driver Dummy --path . --script tests/deferred_skill_analytics_test.gd
cd /Users/borgerding/workspace/Labyrinth.worktrees/skl-01 && python3 tools/godot_task_runner.py --task-id skl-01 --stream -- godot --display-driver macos --audio-driver Dummy --path . --script tests/deferred_run_skill_analytics_test.gd
```

## Open issues

- `TODO_DESIGN_text_off_balance` is used by the loader and glossary. The exact lint line is `data/skills.json /skills/off_balance/text: pronoun: Your Collisions also Stagger 4 each enemy in them.` The protected source needs an owner edit.
- `spec/peer_benchmark/skill_tree_v2/skill_tree_redesign.html` is absent from this worktree and available Git history. The supplied brief and protected schema cover the implemented rules. The named stand-in PNGs were inspected in place.
- `tests/light_vision_rules_test.gd` reports `FAIL glossary removes Truesight and Dispel Umbra`. The matching `legacy_ids: ["truesight"]` row already exists in the unchanged `codex/release` glossary at the worktree base.
- Some archived visual and performance drivers still refer to the revision-specific node graph and manual skills. The new renderer contract supersedes the retired skill-tree proof.
- The Python suite timing-cache write under the shared Git metadata is denied by the sandbox. Test result files are under the worktree's `.godot/skl01` directory.

## Pacing results

| Starting Health | Completed | Reached a campfire | Visit | Samples | p10 / p25 / p50 / p75 / p90 Embers | Could afford 50 |
| --- | ---: | ---: | --- | ---: | --- | ---: |
| Normal | 40 | 1 (2.5%) | First | 1 | 46 / 46 / 46 / 46 / 46 | 0/1 (0.0%) |
| Normal | 40 | 1 (2.5%) | Second | 0 | N/A | N/A |
| 9,999 (survival diagnostic) | 40 | 40 (100%) | First | 40 | 39.3 / 43 / 48.5 / 81.25 / 88.7 | 19/40 (47.5%) |
| 9,999 (survival diagnostic) | 40 | 40 (100%) | Second | 40 | 49.7 / 70 / 96 / 138 / 177.5 | 36/40 (90.0%) |

The natural cohort ended in 40 defeats. Seed 18 was the only observed campfire visit. The survival cohort ended in 40 demo victories. Affordability uses the population reaching that visit. Each campaign retained its seed logs and completion summaries under `.godot/skl01/pacing` and `.godot/skl01/pacing-survival`. Both reported `RUN HUNT RESULT: started=40 finished=40`. Godot logged the macOS certificate lookup diagnostic at startup in this sandbox. One natural run logged a resource leak at exit. The startup and shutdown diagnostics occurred outside the sampled campfire visits.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/skl-01 && python3 tools/run_hunt.py --task-id skl-01 --demo --seed 1 --runs 40 --profile-runs 1 --processes 3 --health 0 --no-embrace --fixed-fps 60 --script tools/skl01/pacing.gd --output-dir "$PWD/.godot/skl01/pacing"
cd /Users/borgerding/workspace/Labyrinth.worktrees/skl-01 && python3 tools/run_hunt.py --task-id skl-01 --demo --seed 1 --runs 40 --profile-runs 1 --processes 3 --health 9999 --no-embrace --fixed-fps 60 --script tools/skl01/pacing.gd --output-dir "$PWD/.godot/skl01/pacing-survival"
python3 tools/skl01/pacing_summary.py .godot/skl01/pacing
python3 tools/skl01/pacing_summary.py .godot/skl01/pacing-survival
```

## Test changes

| Test or proof | Why it changed |
| --- | --- |
| `skill_tree_suite.gd`, `skill_run_suite.gd`, `skill_combat_suite.gd` | Replaced graph allocation and activation assertions. Kept shared combat setup and legacy reward, merchant, and revision cases. The new check covers the matrix and all seven rank effects. |
| `run_tests.gd`, `headless_playtest_progression_test.gd`, `ember_hearth_suite.gd`, `main_menu_resume_test.gd` | Ranked fixtures, level-2 cost, immediate Learn, and learned rank counts. Removed combat bank and arming checks. |
| `demo_boundary_test.gd`, `contextual_combat_tutorial_test.gd`, `save_resume_boundary_test.gd`, `save_failure_recovery_test.gd` | Demo mastery and schema-8 save pins, discard of old snapshot flags, and replay of an already earned analytics receipt. |
| `board_surface_data_test.gd`, `board_surface_presentation_test.gd`, `trap_center_ground_test.gd`, `light_vision_rules_test.gd` | Schema-2 catalog, retained board and movement assertions, with retired surface aim, trap immunity, illusion aura and Afterglow assertions removed. |
| `card_display_overrides_test.gd`, `inline_icon_description_suite.gd`, `glossary_test.gd`, `glossary_coverage_suite.gd`, `short_card_tooltips_test.gd`, `test_short_card_tooltips.py`, `text_budget_test.py` | Rank-one glossary copy and stand-ins, new token count, and ordinary Vision tests after the duration skill retired. Other content assertions are retained. |
| `deck_element_reward_test.gd`, `dragon_rewards_test.gd`, `dragon_trophy_feedback_test.gd`, `event_rules_suite.gd`, `relic_u1_suite.gd` | Preserved pending reward fixtures, new wallet debit, and removed reroll, Borrowed Time and retreat cases. |
| `balance_pacing_suite.gd`, `card_keywords_suite.gd`, `player_movement_suite.gd`, `movement_undo_suite.gd`, `relic_suite.gd`, `relic_u5_suite.gd`, `relic_u8_suite.gd`, `turn_clock_wait_suite.gd` | Removed assertions for retired abilities, while retaining Fatigue/Defiance, ordinary draw/play/Wait, Light, movement, items and relics. |
| `empower_charge_departure_suite.gd`, `empower_seal_suite.gd`, `empower_sfx_suite.gd` | Removed the Quick Wits discard and selection harness, while retaining ordinary Empower, Exhaust and sound checks. |
| `combat_hud_badges_test.gd`, `guided_combat_tutorial_suite.gd`, `pre_battle_view_test.gd`, `snare_regression_suite.gd`, `fix_03_suite.gd` | Removed checks for the old sigil, manual activation, True Bearing and timed skill states. Existing HUD, controller, tutorial and combat checks remain. |
| `test_icon_identity_policy.py`, `test_inspection_fixture.py` | Verify retired registrations and approved stand-ins, and use repeated IDs to pass explicit fixture ranks. |
| `demo_end_panel_test.gd`, `demo_end_panel_probe.gd`, `demo_end_panel_probe_contract.json` | Test the six current demo mastery locks. Remove the capture for the retired five keystone captions while preserving the demo recap proof. |
| `card_drag_play_suite.gd`, `run_sfx_suite.gd` | Retire the Abilities and skill-choice modal cases. Retain Map and Menu input cases and exercise the ordinary relic claim sound through the current route. |
| `card_playability_summary_suite.gd`, `item_pickup_suite.gd`, `special_encounter_suite.gd` | Remove Sure Footed and Makeshift Tool pins. Retain hazardous route and item-consumption assertions and directly seed an old pending special-room reward. |
| `skill_ui_test.gd`, `skill_tree_visual_probe.gd`, `proof_contracts/skill_tree_progression.json`, `windowed_test_allowlist.json` | Removed old graph and activation proofs. The new windowed probe covers the active placeholder and confirmation. The headless check covers transactions and focus. |

## Observed verification

The common headless command was `python3 tools/godot_task_runner.py --task-id skl-01 --stream -- godot --headless --path . --script <script>`. Focused sub-suites use `tools/skl01/focused.gd -- --progression`, `--combat`, `--retirement` and `--removed-hooks`. No full Godot suite ran. A direct `--check-only --script tests/run_tests.gd` triggered the runner's automatic import bootstrap. Parser evidence instead comes from runtime `--check-only` calls, with `tests/run_tests.gd` reached through the focused harness.

| Check | Exact result |
| --- | --- |
| `tools/skl01/check.gd` | `SKL01 CHECK PASS checks=1151 failures=0` |
| Focused progression | `SKL01 FOCUSED --progression PASS assertions=65 failures=0` |
| Focused combat | `SKL01 FOCUSED --combat PASS assertions=753 failures=0` |
| Focused retirement | `SKL01 FOCUSED --retirement PASS assertions=6018 failures=0` |
| Item pickups, card playability and the legacy Special Encounter reward | `SKL01 FOCUSED --removed-hooks PASS assertions=35100 failures=0` |
| Demo end panel | `DEMO END PANEL TEST RESULT: PASS (405 assertions)` |
| Demo boundary | `DEMO BOUNDARY TEST RESULT: PASS (397 assertions)` |
| Card display overrides | `CARD DISPLAY OVERRIDES TEST RESULT: PASS (16744 checks, 0 failures)` |
| Glossary | `GLOSSARY TEST RESULT: PASS (5754 checks, 0 failures)` |
| Short card tooltips and Grimoire discovery | `SHORT CARD TOOLTIPS TEST RESULT: PASS (665 checks, 0 failures)` and `TT01 GRIMOIRE DISCOVERY: PASS (active entries; 9 default, 12 discovered; 32 independent encounters)` |
| Grimoire performance | `GRIMOIRE PERFORMANCE RESULT: PASS` |
| Contextual combat tutorial | `CONTEXTUAL COMBAT TUTORIAL TEST: PASS` |
| Guided combat tutorial integration | `GUIDED COMBAT TUTORIAL INTEGRATION TEST: PASS` |
| Headless playtest progression | `HEADLESS PLAYTEST PROGRESSION TEST: PASS` |
| Deck element rewards | `DECK ELEMENT REWARDS: 0 failures` |
| Dragon rewards | `Dragon rewards, gifts, wallet recovery and relic hooks passed.` |
| Dragon trophy feedback | `DRAGON TROPHY FEEDBACK: PASS` |
| Save/resume | `TEST RESULT: PASS — committed save/resume boundary matrix` |
| Main menu resume | `TEST RESULT: PASS — main menu resume safety` |
| Skill progression analytics | `TEST RESULT: PASS` |
| Encounter analytics | `ENCOUNTER ANALYTICS: PASS (0 failures)` |
| Surface analytics | `TEST RESULT: PASS surface analytics batch and partial append recovery` |
| Surface save migration | `Surface migration checks: PASS` |
| Board surface data | `BOARD_SURFACE_DATA_PASS checks=46786 cards=309 relics=112 equipment=72 enemies=44 active_skills=19` |
| Board surface presentation | `TEST RESULT: PASS board surface presentation` |
| Trap/ground contact and preview | `TRP01 TRAP RULES: PASS (287 checks, 0 failures)` |
| Light and Vision | `LIGHT AND VISION RULES: 72 checks, 1 failures`. The glossary legacy alias is present on the release baseline. |
| Deferred skill and run skill analytics | Both reported `Timed out waiting for native rendered frames` under headless execution. See the two windowed commands above. |
| `python3 tests/test_rules_text_lint.py` | `Ran 5 tests in 8.258s`, `FAILED (failures=1)` for the protected Off Balance sentence. |
| `python3 tests/test_icon_identity_policy.py` | `Ran 11 tests in 0.087s`, `OK` |
| `python3 tests/test_ui_identity_lint.py` | `Ran 25 tests in 5.151s`, `OK` |
| `PYTHONPATH=tests python3 -m unittest test_text_budget` | `Ran 6 tests in 0.321s`, `OK` |
| `python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir .godot/skl01/default-final` | `Ran 199 tests in 34.158s`, `FAILED (failures=1)` for the same protected sentence. |
| `python3 tools/run_python_suite.py --shards 4 --audit-only --output-dir .godot/skl01/audit` | `ISOLATION AUDIT: 59 modules` |

Result logs are under `.godot/skl01/` and `.godot/skl01/initial/`. The save and analytics fixtures deliberately inject persistence errors and check the subsequent retry in the same run. The native certificate lookup diagnostic also appears in passing Godot runs.

Additional focused checks after retiring the last Ghost Stride action label.

| Check | Exact result |
| --- | --- |
| Pre-battle view | `PRE-BATTLE VIEW TEST: PASS` |
| Save failure recovery | `QA145 PASS cases=3` |
| Combat HUD badges | `COMBAT HUD BADGES TEST: PASS` |
| Combat HUD buttons | `COMBAT HUD BUTTONS TEST: PASS` |
| Board tile tooltip routes | `BOARD TILE TOOLTIP ROUTES: PASS (12 capture states; real X input; native popup layout; headless, no pixels)` |
| Combat board projection | `COMBAT BOARD PROJECTION TEST: PASS` |
| Ice status and analytics | `TEST RESULT: PASS` |
| Run score | `RUN SCORE TEST RESULT: PASS` |
| Chronicle | `CHRONICLE TEST RESULT: PASS` |
| Full-scene card drag | The initial invocation timed out at 85 seconds. The default-timeout retry reported `MAIN DOMAIN ASSERTIONS full_scene_card_drag_program: 235` and `TEST RESULT: PASS`. |
| SFX bank | Initial run reported `SFX BANK TEST RESULT: FAIL (1 failures)` for door creak playback. The retry reported `SFX BANK TEST RESULT: PASS (0 failures)` and emitted resource leak diagnostics at shutdown. |

The initial parser batch covered 89 GDScript entry points. It initially reported one parse failure in `deck_element_reward_test.gd`. The corrected entry point, the final `run_scene.gd` and `pre_battle_view.gd` all exited 0 on `--check-only`. Seven additional touched test and probe scripts also exited 0 on `--check-only`. Per-file logs are in `.godot/skl01/parser/`. The affected suites were selected from the requested grep terms and concrete save, combat, UI and analytics callers.

## Legacy name and ID grep

The grep used both fields for all 29 release skills plus retired Layaway from `git show codex/release:data/skills.json`. The gameplay and data grep is in `.godot/skl01/legacy-runtime-grep.txt` (27 lines). The broader scan is in `.godot/skl01/legacy-grep.txt`. They include preserved captures, asset import metadata, old specs and unrelated substrings such as scene-node names containing “Afterimage.” The gameplay and data matches and their reasons are below.

| Release IDs | Remaining runtime or data references |
| --- | --- |
| `quick_wits`, `ghost_stride`, `rehearsed_escape`, `makeshift_tool`, `carry_the_guard`, `prismatic_instinct`, `encore`, `confluence` | Legacy event activation classification for analytics receipts already written or awaiting delivery. |
| `discerning_eye`, `deferred_choice`, `curators_patience` | Legacy contextual classification. Deferred reward payload storage and delivery stay compatible with old runs. |
| `true_bearing` | Legacy contextual classification and the provenance comment in Snare's authored-start spacing repair. The old entry-selection action and preview are gone. |
| `layaway` | Legacy contextual classification and the existing earned held-stock return message. |
| `open_arsenal` | Legacy passive classification and comments on the native-slot guard and graft fallback for old equipped-item layouts. Old profiles lose the alternate-slot permission on migration. |
| `long_dawn`, `witchlight`, `open_sky` | Legacy passive classification only. |
| `afterimage` | Reused ID in the protected schema-2 roster and the new glossary row. The old rank is refunded like other old skills. The old trigger was removed. |
| `salvager` | Compatibility display and analytics for an existing loot marker with `resolution: salvaged` in saved boards. The retired skill can no longer assign that marker. |
| `last_reserve` | Scavenger reserve UI cache field with a coincidentally matching substring. |
| `last_door` | `shrine_last_door` authored event ID. |
| `sunpath` | Existing Sunpath Stride equipment/card and a provenance comment for shared path lighting. |
| `dawnbrand` | Existing Dawnbrand Filament relic. |
| `measured_breath`, `pain_remembers`, `sure_footed`, `borrowed_time`, `plunderers_step`, `living_shadow`, `afterglow` | No direct runtime or data match for the old ID or name. |

Retained test references seed legacy saves, assert retirement or pin historical analytics receipts. Historical benchmark reports, approved image files and revision-specific captures retain their original names. Older graph and manual-skill probes outside this unit refer to their original build.

## Changed files

The following paths are relative to the worktree. Deleted Godot sidecars were paired with the deleted scripts.

### `data/`

- `data/glossary.json`
- `data/progression_levels.json`

### `scripts/`

- `scripts/action_icon_library.gd`
- `scripts/analytics_snapshots.gd`
- `scripts/analytics_store.gd`
- `scripts/board_aim_focus.gd`
- `scripts/board_attack_rules.gd`
- `scripts/board_surface_presentation.gd`
- `scripts/board_threat_isolation.gd`
- `scripts/card_display_overrides.gd`
- `scripts/card_display_state.gd`
- `scripts/card_empower_controller.gd`
- `scripts/character_dialog_retention.gd`
- `scripts/choice_refresh.gd`
- `scripts/combat_engine.gd`
- `scripts/combat_hud_utility_refresh.gd`
- `scripts/combat_keyboard_shortcuts.gd`
- `scripts/combat_preview_known_losses.gd`
- `scripts/common_relic_rules.gd`
- `scripts/controller_board_targets.gd`
- `scripts/deferred_choice_surface.gd` (deleted)
- `scripts/deferred_choice_surface.gd.uid` (deleted)
- `scripts/enemy_round_handoff.gd`
- `scripts/forced_relic_rules.gd`
- `scripts/glossary.gd`
- `scripts/ice_contact_rules.gd`
- `scripts/main_menu.gd`
- `scripts/maneuver_rules.gd`
- `scripts/movement_undo_button.gd`
- `scripts/pass_forecast_action_source.gd`
- `scripts/pass_forecast_presentation.gd`
- `scripts/pass_forecast_red_tiles.gd`
- `scripts/pass_forecast_turn_start.gd`
- `scripts/pass_preview_prewarm.gd`
- `scripts/pre_battle_view.gd`
- `scripts/prepared_equipment_combat.gd`
- `scripts/prepared_reward_choices.gd` (deleted)
- `scripts/prepared_reward_choices.gd.uid` (deleted)
- `scripts/prepared_victory_reward.gd`
- `scripts/progression_store.gd`
- `scripts/run_engine.gd`
- `scripts/run_notification_queue.gd`
- `scripts/run_scene.gd`
- `scripts/run_score_rules.gd`
- `scripts/skill_tree_library.gd`
- `scripts/skill_tree_link_routing.gd` (deleted)
- `scripts/skill_tree_link_routing.gd.uid` (deleted)
- `scripts/skill_tree_view.gd`
- `scripts/stage_hover_refresh.gd`
- `scripts/surface_aim_flow.gd` (deleted)
- `scripts/surface_aim_flow.gd.uid` (deleted)

### `spec/`

- `spec/analytics.md`
- `spec/card_balance_heuristic.md`
- `spec/meta_leveling.md`

### `tests/`

- `tests/board_surface_data_test.gd`
- `tests/board_surface_presentation_test.gd`
- `tests/card_display_overrides_test.gd`
- `tests/combat_hud_badges_test.gd`
- `tests/contextual_combat_tutorial_test.gd`
- `tests/deck_element_reward_test.gd`
- `tests/demo_boundary_test.gd`
- `tests/demo_end_panel_probe.gd`
- `tests/demo_end_panel_probe_contract.json`
- `tests/demo_end_panel_test.gd`
- `tests/dragon_rewards_test.gd`
- `tests/dragon_trophy_feedback_test.gd`
- `tests/glossary_test.gd`
- `tests/headless_playtest_progression_test.gd`
- `tests/light_vision_rules_test.gd`
- `tests/main_menu_resume_test.gd`
- `tests/pre_battle_view_test.gd`
- `tests/proof_contracts/skill_tree_progression.json` (deleted)
- `tests/run_tests.gd`
- `tests/save_failure_recovery_test.gd`
- `tests/save_resume_boundary_test.gd`
- `tests/short_card_tooltips_test.gd`
- `tests/skill_tree_visual_probe.gd` (deleted)
- `tests/skill_tree_visual_probe.gd.uid` (deleted)
- `tests/skill_ui_test.gd` (deleted)
- `tests/skill_ui_test.gd.uid` (deleted)
- `tests/suites/balance_pacing_suite.gd`
- `tests/suites/card_drag_play_suite.gd`
- `tests/suites/card_keywords_suite.gd`
- `tests/suites/card_playability_summary_suite.gd`
- `tests/suites/ember_hearth_suite.gd`
- `tests/suites/empower_charge_departure_suite.gd`
- `tests/suites/empower_seal_suite.gd`
- `tests/suites/empower_sfx_suite.gd`
- `tests/suites/event_rules_suite.gd`
- `tests/suites/fix_03_suite.gd`
- `tests/suites/glossary_coverage_suite.gd`
- `tests/suites/guided_combat_tutorial_suite.gd`
- `tests/suites/inline_icon_description_suite.gd`
- `tests/suites/item_pickup_suite.gd`
- `tests/suites/movement_undo_suite.gd`
- `tests/suites/player_movement_suite.gd`
- `tests/suites/relic_suite.gd`
- `tests/suites/relic_u1_suite.gd`
- `tests/suites/relic_u5_suite.gd`
- `tests/suites/relic_u8_suite.gd`
- `tests/suites/run_sfx_suite.gd`
- `tests/suites/skill_combat_suite.gd`
- `tests/suites/skill_run_suite.gd`
- `tests/suites/skill_tree_suite.gd`
- `tests/suites/snare_regression_suite.gd`
- `tests/suites/special_encounter_suite.gd`
- `tests/suites/turn_clock_wait_suite.gd`
- `tests/test_icon_identity_policy.py`
- `tests/test_inspection_fixture.py`
- `tests/test_short_card_tooltips.py`
- `tests/text_budget_test.py`
- `tests/trap_center_ground_test.gd`
- `tests/windowed_test_allowlist.json`

### `tools/`

- `tools/dragon_boss_inspection.gd`
- `tools/headless_playtest.gd`
- `tools/inspection_fixture.gd`
- `tools/skl01/check.gd` (added)
- `tools/skl01/focused.gd` (added)
- `tools/skl01/pacing.gd` (added)
- `tools/skl01/pacing_summary.py` (added)
- `tools/skl01/probe.gd` (added)
- `tools/skl01/proof_contract.json` (added)
- `tools/skl01/result.md` (added)
