# skl-02 combat skill implementation and proof

## Fix round 3

Based on `4fa999c71`. The protected `data/skills.json` remains byte-identical
to `codex/skl-01` at blob `235d9d570314744096c865c593379f9875dd0e77`.

| Decision | Resolution and regression coverage |
| --- | --- |
| 1. Dark board checks | The 64×36 comparison counts samples whose luma differs from the empty reference by more than 0.03. Board readiness requires at least 0.10 of samples. Trigger stills require the larger of 0.10 and half the board’s measured fraction. The kit logs both fractions and fails either check below its minimum. The fixture accepts a dark arrangement with the exact empty histogram (`0.50` changed), rejects an empty frame (`0.00`), and rejects its hidden-layer fixture (`0.125` against a `0.25` minimum). [Comparison](capture.gd#L281) |
| 2. Playback deadline | Pre-draw records submitted popup IDs and post-draw publishes the IDs and frame count. Playback polls that count from process frames against the existing 12-second wall-clock budget. The fixture verifies a missing draw reaches its deadline and a new draw resumes capture. [Frame wait](capture.gd#L245) |
| 3. Stormwall and card Push 1 | Both use the card Push attack clock and interpolate on that clock from contact to landing. The open-floor test compared 18 drawn position samples across preparation and attack. Each position matched, including intermediate positions and the final tile. The blocked case kept its 0.20 s preparation, 0.24 s attack, and Collision 0.12 s into the attack. [Push playback](../../scripts/run_scene.gd#L23716), [check](check.gd#L604) |
| 4. Backup promotion | Before renaming a playable backup over a finalized live save, the existing receipt carry transaction also preserves staged ranked receipts that the backup, profile and ledger do not own. If preservation fails, the rename stops. The fixture stages a receipt only in the live save, promotes the backup, and blocks New Run's append. A second process opens the title and appends exactly one event. [Promotion](../../scripts/progression_store.gd#L721), [check](check.gd#L814) |
| 5. Mirror Triptych | Echo damage records the acting Illusion as its source, so inherited card credit cannot make it a hero hit for skill ownership. The check observes actual echoed damage and equal preview and commit Health, with no Creeping Frost spread. A hero hit on the same enemy still spreads Ice. The Hollow Puppet fixture continues to pass. [Echo](../../scripts/illusion_relic_rules.gd#L298), [check](check.gd#L498) |
| 6. Air trap attribution | Trap force changes `actor_kind` to `trap` and preserves the triggering actor ID. The new unskilled enemy movement fixture runs the actual trap entry and wake Collision. [Trap](../../scripts/combat_engine.gd#L7388), [check](check.gd#L514) |

**Decided unchanged.** Raw ranked journal events from stale, round 1
development saves are outside the recovery contract. The preservation path
copies staged receipts only.

### No-skill comparison

The standard and Outcrop snapshots still match `codex/skl-01` byte for byte.
All other fields match in the three directed fixtures except the following
approved differences.

| Fixture | Differences against `codex/skl-01` |
| --- | --- |
| `erupt_ice` | The Grub's Expose increases from 0 to 2. Ice entry inserts a `status_applied` event at sequence 2. The following `surface_created` event and the journal cursor shift from sequence 2 to 3. |
| `air_trap_wake` | The lethal wake's `actor_death` and `force_collision` sources change `actor_kind` from `player` to `trap`. |
| `enemy_air_trap_wake` | The same two source records change `actor_kind` from `enemy` to `trap`. The triggering enemy's `actor_id` remains 2 in both records. |

### Round 3 verification

Logs live in `.godot/skl02/round3/`. The same round 3 check against
`4fa999c71` returned `SKL02 CHECK FAIL checks=254 failures=7`. Its failing
assertions covered absent intermediate Push positions, the lost promoted
receipt, echo attribution, and the enemy trap actor ID.

| Check | Exact observed result |
| --- | --- |
| Skill, preview, playback and receipts | `SKL02 CHECK PASS checks=254 failures=0` |
| Open Push samples | `SKL02 PUSH SLIDE samples=18` |
| Separate processes after a failed append | `SKL02 BACKUP CUT PASS checks=7 failures=0` and `SKL02 BACKUP RELAUNCH PASS checks=3 failures=0` |
| Focused combat | `SKL02 FOCUSED combat PASS assertions=1568 failures=0` |
| Focused preview | `SKL02 FOCUSED preview PASS assertions=934 failures=0` |
| No-skill comparison | `SKL02 NO SKILLS COMPARE PASS identical=2 directed=3` |
| Save and resume | `TEST RESULT: PASS — committed save/resume boundary matrix` |
| GDScript parser | `SKL02 CHECK-ONLY 9/9 PASS` |
| Capture | `SKL02 CAPTURE PLAYBACK SMOKE PASS` with seven submissions |
| Strip replay | `SKL02 STRIP REPLAY PASS strips=7 frames_per_strip=8`. Cells match the existing director-round2b frames. Output is under `.godot/skl02/round3/strip-replay/`. |
| Rules text | `PASS: Rules text lint (15 existing hits)` |
| Python default | `Ran 199 tests in 31.652s` and `OK`. The optional shared timing cache was denied after the pass. |

### Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/skl-02 && tools/skl02/capture.sh "$PWD/.godot/skl02/director-round3"
```

Fresh cel frames, luma fractions, and strips from the round 3 kit remain
windowed proof. The output includes `proof.json`, `capture.log`, full frames,
trigger stills and strips.

**Chosen defaults.** The headless frame-wait fixture uses a 50 ms deadline.
The capture thresholds and 12-second watchdog follow the directed values.
No new `TODO_DESIGN` placeholders were added.

**Cost.** Drawn positions are computed during qualifying Push 1 attack
frames and disabled in reduced motion. Backup promotion checks receipt
durability only when the outgoing checkpoint owns staged records. Luma
sampling and draw polling are capture-only.

**Files changed.** Runtime work is in
`scripts/{combat_engine,forced_displacement_view,illusion_relic_rules,progression_store,run_scene}.gd`.
The rule and receipt notes are in `spec/{meta_leveling,analytics}.md`.
Proof code changed in `tools/skl02/{capture,check,fixture,no_skills}.gd` and
this report.

## Fix round 2

Based on `0ca26395c` with the round 1 rules retained. The protected
`data/skills.json` remains byte-identical to `codex/skl-01` at blob
`235d9d570314744096c865c593379f9875dd0e77`.

| Decision | Resolution and regression coverage |
| --- | --- |
| 1. Battering Wind | Ordinary and Hollow Puppet Collisions share the same learned-rank bonus. In the Puppet fixture, Illusion Health 3 and two unmoved tiles deal 7 damage with rank 2 and 3 without the skill. The Collision tooltip's blocker amount and the Health loss preview match resolution in both cases. [Shared bonus](../../scripts/combat_skill_rules.gd#L71), [check](check.gd#L441) |
| 2. Storm Crown | Creeping Frost uses player card ownership from the damage context. Crown's outbound and return hits both spread Ice when the surviving target stands on Ice. The same card deals both hits on ordinary ground and spreads nothing. [Shared hit ownership](../../scripts/combat_skill_rules.gd#L74), [check](check.gd#L458) |
| 3. Save & Quit, Continue, New Run | Ranked records stage with the existing card checkpoint and stay replayable across departure. Nonlethal Slow Burn produces one row through Save & Quit, Continue and end turn. The replacement fixture blocks the departure append, verifies a failed New Run append preserves the old save, then retries and delivers one row before installing the replacement. [Departure](../../scripts/run_persistence.gd#L363), [replacement](../../scripts/run_scene.gd#L9760), [check](check.gd#L663) |
| 4. Terminal interruption | Stale-checkpoint recovery exposes ranked records separately from gameplay. The existing profile-first settlement write also carries any new ranked records that exist only in the terminal state. The fixture cuts between the profile and terminal run-file writes. Replaying twice yields one row for each of the two ranked triggers and one for the previously staged combat win. The stale run bytes remain unchanged. [Hidden checkpoint](../../scripts/progression_store.gd#L714), [settlement](../../scripts/run_scene.gd#L29516), [check](check.gd#L711) |
| 5. Stormwall playback | Stormwall calls the card Push playback. The fixture uses Kestrel Dive's Push 1 on the same board and samples the actual scheduled frame callbacks. Both have a 0.20 s preparation, a 0.24 s attack with 0.04 s frames, and Collision contact 0.12 s into that attack. An unlearned Stormwall schedules no beat. [Playback](../../scripts/combat_skill_playback.gd#L48), [check](check.gd#L558) |
| 6. Empty-board reference | Capture hides the board's canvas roots and descendants, including independent cel nodes, while retaining the hall backdrop. It recaptures the board after restoring visibility. Both luma checks fail the case on insufficient separation. A native run logs each reference gap. [Capture](capture.gd#L105) |
| 7. Readiness deadline | Intro readiness and both reference frames share a 20-second wall-clock budget. The waits poll on process frames and independently observe presented-frame signals, so missing render signals cannot suppress their deadlines. [Reference wait](capture.gd#L213) |
| 8. Strips | PNG encoding happens after playback sampling. Each trigger reserves at least eight subsequent captures. The strip builder reads the trigger time from the log, selects eight consecutive capture frames starting at the trigger, and fits all eight to the original crop and tile size at nominal 10 fps. [Strip builder](strips.py) |

### Unskilled replay

The full serialized standard and Outcrop fights match the base byte for byte.
The two additional fixtures compare the full JSON board snapshots, including
the surface event journal. These are all the differences in those fixtures.

| Fixture | Delta against `codex/skl-01` |
| --- | --- |
| `erupt_ice` | The Grub gains 2 Expose on entry at `(4, 3)`. An Ice `status_applied` event is inserted at sequence 2. The existing event that followed and `surface_event_sequence` advance from 2 to 3. Immobilize is absent with an unlearned tree. |
| `air_trap_wake` | The lethal wake changes `source.actor_kind` from `player` to `trap` in the `actor_death` and `force_collision` events. Damage, card credit, positions and every other field match. |

### Round 2 verification

Logs are under `.godot/skl02/round2/`. Strip replay images are under
`.godot/skl02/round2/strip-replay/` and use existing windowed captures as inputs.

| Check | Exact observed result |
| --- | --- |
| Skill, preview, playback and receipt matrix | `SKL02 CHECK PASS checks=230 failures=0` |
| Focused combat | `SKL02 FOCUSED combat PASS assertions=1568 failures=0` |
| Focused preview | `SKL02 FOCUSED preview PASS assertions=934 failures=0` |
| No skills, standard fight | `SKL02 NO SKILLS standard ef75b261b4f732f70f187f111b5ba18d5d62e72fb74ba67e39e3d9fce7e157fa outcome=victory turn=2 surface_events=7` on both revisions |
| No skills, Outcrop fight | `SKL02 NO SKILLS outcrop 9d39df59c1ba6705b1fc38a8c9da002b73f3c86ada4e59f948cd4d849de5ef5e outcome=victory turn=2 surface_events=7` on both revisions |
| Save and resume boundaries | `TEST RESULT: PASS — committed save/resume boundary matrix` |
| GDScript parser | `SKL02 CHECK-ONLY 12/12 PASS` |
| Capture | `SKL02 CAPTURE PLAYBACK SMOKE PASS` with seven observed triggers |
| Image strip replay | `SKL02 STRIP REPLAY PASS strips=7 frames_per_strip=8`. The eight cells per strip were compared with their individual source PNGs. |
| Rules text | `PASS: Rules text lint (15 existing hits)` |
| Python default | `Ran 199 tests in 34.961s` and `OK`. Resource audit covered all 59 modules. |

### Round 2 native proof

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/skl-02 && tools/skl02/capture.sh "$PWD/.godot/skl02/director-round2"
```

The native command writes `proof.json`, `capture.log` and per-fight
`frame_*.png`, `trigger_*.png` and `strip_*.png`. Fresh cel frames and their
luma comparisons require the director's windowed run.

**Chosen defaults.** The wrapper allows 150 seconds for four cases, including
the user-specified 20-second readiness budgets and the deferred PNG encoding.
The earlier luma sample size and thresholds carry over. Eight frames per strip
and 10 fps are the requested capture settings.

**Cost.** No new per-frame work in ordinary combat. The learned Creeping Frost
check reuses the hit's source context. Stormwall builds an attack presentation
only for a learned turn-start Push. Ranked records are staged and delivered at
existing boundaries, with extra recovery work confined to saves with receipts.
The Python suite passed before its optional timing-cache update was denied.
The round adds no `TODO_DESIGN` items. The original two remain below.

**Changed files.** Combat and playback changed in
`scripts/{combat_skill_rules,combat_skill_playback,forced_relic_rules,illusion_relic_rules,run_scene}.gd`.
Receipt paths changed in
`scripts/{ranked_combat_skill_analytics,run_persistence,progression_store,main_menu,run_scene}.gd`.
The rules and analytics specs changed in `spec/{meta_leveling,analytics}.md`.
Proof changed in `tools/skl02/{check.gd,no_skills.gd,capture.gd,capture.sh,strips.py,result.md}`.

## Fix round 1

The round addresses the review of `5dd8fbc4e`. The protected `data/skills.json` matches `codex/skl-01` at blob `235d9d570314744096c865c593379f9875dd0e77`.

| Decision | Resolution and regression coverage |
| --- | --- |
| 1. Pass turn start | Live combat and full Pass share the turn-start skill hook. Thunderhead resolves before Stormwall and Meteorfall. The fixture compares both states and checks that a terminal strike skips Draw and Fatigue. The unlearned control keeps the Fatigue forecast. [Live hook](../../scripts/combat_engine.gd#L3019), [Pass](../../scripts/pass_forecast_turn_start.gd#L90), [check](check.gd#L330) |
| 2. Living Rock | Erupt, lob landings, Capacitor Chain and reflected-area hits take a pre-hit Stoneskin sample. Each fixture spends the last Stoneskin and gets combined Retaliate 5 with a card's Retaliate 2. The no-Stoneskin controls get only the card's 2. [Retaliate](../../scripts/retaliate_rules.gd#L78), [check](check.gd#L357) |
| 3. Force and hit ownership | Both Collision resolvers share the player-force predicate. The Hollow Puppet fixture checks the surviving blocker, Collision tooltip, turn-order delay and Ice spread. Meteorfall counts as a card hit on Ice. Off-Ice controls spread nothing. An Air trap wake owns its Collision source and triggers neither skill. [Ownership](../../scripts/combat_skill_rules.gd#L64), [check](check.gd#L388) |
| 4. Live Ground | Ice and Rubble extend the route. Storm Relay, Thunderline and Storm Jar keep their original electrical conditions. Each rider is checked on Ice, Rubble and Electrified. [Chain plan](../../scripts/combat_engine.gd#L11821), [check](check.gd#L420) |
| 5. Deep Winter | Shared Ice entry handles Survival reinforcements, Snare hunters, ordinary summons and Erupt relocation. The fixture checks Expose plus Immobilize on Ice and both absent on Rubble. [Ice contact](../../scripts/ice_contact_rules.gd#L54), [check](check.gd#L441) |
| 6. Firestorm | Ordinary Fire and Firestorm Fire give the same Card Play credit on a lethal card Push. The bare-floor control gives none. Direct skill kills still follow the existing rule for non-card kills. [Check](check.gd#L469) |
| 7. Stormwall rules | Stormwall uses the ordinary Push attack resolver, including relics, traps and Collisions. The trap fixture matches a card's Push 1 for enemies, the trap and the friendly Illusion. The trap-free control leaves the Illusion alone. [Turn-start resolver](../../scripts/combat_skill_rules.gd#L182), [check](check.gd#L488) |
| 8. Rockfall provenance | Only a player raise with Rockfall learned writes `raised_by_player`. The positive case triggers on destruction and the unlearned case writes no field. The added no-skill replay raises and destroys an Outcrop, with a byte-identical state and log on both revisions. [Terrain raise](../../scripts/combat_terrain_rules.gd#L26), [check](check.gd#L536), [replay](no_skills.gd) |
| 9. Ranked receipts | Raw receipts stay in the combat journal. The normal turn-end or combat-end checkpoint stages the replayable records and delivery reuses the stable keys. The fixture verifies zero trigger-time writes, one existing run write at turn end, zero profile writes, two deduplicated turn-end events and two newly delivered combat-end events. [Checkpoint helper](../../scripts/ranked_combat_skill_analytics.gd), [check](check.gd#L547) |
| 10. Stormwall playback | A successful displacement uses the existing wind Push slide clock, followed by ordinary Collision and ground feedback. The headless scene test observes a position between the start and resolved destination. [Playback](../../scripts/combat_skill_playback.gd#L49), [check](check.gd#L504) |
| 11. Native capture | Each case finishes the production combat intro and waits for a presented board before starting the lead count. The trigger still reads the viewport after the matching frame is presented, and its luma must differ from the empty-board reference. The seed, crops and strip settings are unchanged. [Capture](capture.gd#L100) |

All seven targeted preview surfaces remain covered in the skill check. Hollow Puppet's Stagger is checked in both existing surfaces. Pass has its own terminal and nonterminal comparisons. Card and Rite Retaliate remain additive with Living Rock.

### Round 1 verification

Logs are under `.godot/skl02/round1/`.

| Check | Exact observed result |
| --- | --- |
| Skill and rule cases, previews, playback and Continue | `SKL02 CHECK PASS checks=177 failures=0` |
| Focused combat | `SKL02 FOCUSED combat PASS assertions=1568 failures=0` |
| Focused preview | `SKL02 FOCUSED preview PASS assertions=934 failures=0` |
| No skills, standard fight | `SKL02 NO SKILLS standard ef75b261b4f732f70f187f111b5ba18d5d62e72fb74ba67e39e3d9fce7e157fa outcome=victory turn=2 surface_events=7` on both revisions |
| No skills, Outcrop fight | `SKL02 NO SKILLS outcrop 9d39df59c1ba6705b1fc38a8c9da002b73f3c86ada4e59f948cd4d849de5ef5e outcome=victory turn=2 surface_events=7` on both revisions |
| Save and resume boundaries | `TEST RESULT: PASS — committed save/resume boundary matrix` |
| Ice and Stagger | `TEST RESULT: PASS` |
| GDScript parser | `SKL02 CHECK-ONLY 20/20 PASS` |
| Capture | `SKL02 CAPTURE PLAYBACK SMOKE PASS` with seven observed trigger submissions |
| Rules text | `PASS: Rules text lint (15 existing hits)` |
| Python default | `Ran 199 tests in 26.495s` and `OK`. Resource audit covered all 59 modules. |

Run the native proof from the worktree. It writes `proof.json`, `capture.log`, per-fight frame PNGs and `trigger_<id>.png` files, and log-timed 10 fps strips to the requested output directory.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/skl-02 && tools/skl02/capture.sh "$PWD/.godot/skl02/director-round1"
```

**Cost.** The new turn-start scans and Stormwall playback run only with the respective learned skill. Stormwall snapshots for relic outcomes run only when the build has relics. Ordinary hits add a Living Rock lookup on the special Retaliate paths. Collision receipts carry their extra ownership flag only with Creeping Frost learned. Ranked receipts do work at existing checkpoints and add no save. Luma sampling runs only in the capture tool.

**Chosen defaults.** The native capture self-check samples luma mean and deviation on a 64×36 grid. Its absolute separation is 0.012 and a trigger must retain at least half of the board-to-empty separation at readiness. It reuses the existing 12-second watchdog for intro readiness. The headless slide check uses a 3-second test timeout.

**Open proof.** Native rendering and luma verification require the design owner's windowed run. The existing TODO_DESIGN items below are unchanged. The Python runner reported a sandbox denial for the optional shared timing history after the tests passed.

### Files in the fix round

- Combat and previews: `combat_engine.gd`, `combat_skill_rules.gd`, `combat_terrain_rules.gd`, `forced_relic_rules.gd`, `ice_contact_rules.gd`, `illusion_relic_rules.gd`, `pass_forecast_action_source.gd`, `pass_forecast_turn_start.gd`, `retaliate_rules.gd` and `enemy_mechanics/{burrow,capacitor,marked_strike,reflect}.gd` under `scripts/`.
- Playback and receipts: `scripts/combat_skill_playback.gd`, `scripts/run_scene.gd`, `scripts/run_persistence.gd` and `scripts/ranked_combat_skill_analytics.gd` with its UID.
- Specs and proof: `spec/meta_leveling.md`, `spec/analytics.md` and `tools/skl02/{capture,check,no_skills}.gd` with this report.

## Initial implementation and proof

The initial worktree `codex/skl-02` was based on `85bcfa35a` from `codex/skl-01`. The protected skill data retains Git blob `235d9d570314744096c865c593379f9875dd0e77`. The decision record referenced by the original brief was absent from the checkout. The original verification below records the first implementation before the fix round.

## Acceptance

| Requirement | Implementation and evidence |
| --- | --- |
| 1. Twelve triggers and enemy-only effects | The table below records each hook and headless positive and negative cases. Stormwall protects friendly Collision blockers, spreads skip the hero’s tile, and direct skill kills grant no card play. The only hero Health cost exercised by a trigger was the existing Fatigue cost of Dawn’s Draw. |
| 2. Feedback | Committed combat snapshots carry the skill event to the shared floating icon renderer. The current checkout supplies a relic trigger sound and has no general relic icon flash. The stand-in icons use existing combat popup motion, with normal and reduced motion supplied by that renderer. Thunderhead reuses the Lightning Storm strike renderer. The headless unit check inspects a submitted board presentation for each approved icon. The four capture fights also passed the headless reduced-motion playback smoke. Native pixel and timing inspection remains open. |
| 3. Previews | The suite compares shared resolver output with ordinary commit and exercises the existing RunScene preview data. The seven requested additions are listed below. |
| 4. Analytics | Runtime skill receipts stage by revision in the existing combat skill outbox as `skill_triggered`. The unit check verifies staging of both receipts from a single action. The analytics specification documents fields, idempotency, and source attribution. |
| 5. Text and spec | The roster in `spec/meta_leveling.md` documents trigger timing, eligibility, provenance and stacking. The brief’s texts and stand-in keys remain byte-identical. The scorer still uses the no-skill comparison build, with the ranked cohort and trigger event recorded in assumptions. |
| 6. Windows-safe GDScript | Typed arrays use typed declarations or existing helpers. Every touched script passed `--check-only` through the task runner. |

## Trigger proof matrix

The headless unit check executes production combat actions on real board fixtures. It validates ordinary versus presentation resolution, hero Health and approved icon submission. The full save proof also enters through the title’s Continue button.

| Skill | Runtime hook | Fires | Does not fire |
| --- | --- | --- | --- |
| Slow Burn | [Fire consumption in Burst](../../scripts/combat_engine.gd#L12038) | Fire-centered Burst damages the enemy and retains Fire. The preview reports no consumed tile. | A non-Burst hit. The unlearned control still consumes Fire. |
| Firestorm | [Death queue](../../scripts/combat_skill_rules.gd#L81) | Fire death from Burst, ground damage and collapse when a leader dies. Fire appears adjacent and skips the hero. | Enemy death away from Fire. |
| Live Ground | [Route eligibility](../../scripts/combat_engine.gd#L11845), [relay contact](../../scripts/board_attack_rules.gd#L123) | Chain hops through a Fire relay that remains on the board. | Lightning without Chain does not conduct across the added ground. |
| Thunderhead | [Player turn start](../../scripts/combat_skill_rules.gd#L162), [opening turn](../../scripts/combat_engine.gd#L709) | Electrified enemies take 3 base damage, including hidden ones. Visible tiles get Lightning Storm strikes. The turn-one factory emits an opening receipt. A skill kill grants no card play. | No eligible Electrified enemy. |
| Off Balance | [Collision participants](../../scripts/combat_skill_rules.gd#L114) | Both enemy participants take the Battering Wind damage and each gains 4 Time. | An open Push without a Collision. |
| Stormwall | [Player turn start and ordinary Push](../../scripts/combat_skill_rules.gd#L182) | Northern and eastern pushes produce Collision events in order. Battering Wind and Off Balance apply and an Illusion blocker retains its Health. | Nonadjacent and Anchored enemies. |
| Rockfall | [Raise provenance](../../scripts/combat_terrain_rules.gd#L26), [terrain destruction](../../scripts/combat_engine.gd#L5077) | Destruction of a new player-raised Outcrop deals 5 base damage to its adjacent enemy. Continue retains the provenance. | An old Outcrop even when its legacy owner field says player. |
| Living Rock | [Snapshot before incoming hit](../../scripts/board_attack_rules.gd#L209), [Retaliate totals](../../scripts/retaliate_rules.gd#L44) | Losing the last Stoneskin still gives Retaliate 3. A card’s Retaliate 2 and the skill make a single 5-damage Retaliate. The ordinary chip reads 5 before the hit and 2 afterward. | A hit without Stoneskin. |
| Afterimage | [Completed hero Blink](../../scripts/combat_engine.gd#L1379) | First Blink leaves Illusion 2. The next player turn re-arms it. Continue retains the used flag. | A second Blink in the same turn or an ordinary Move. |
| Dawn | [Death Light snapshot and Draw](../../scripts/combat_skill_rules.gd#L73) | First lit death draws one. Existing hand cap and reshuffle Fatigue apply. Continue retains the used flag. | A death outside Light or the second lit death in the same window. |
| Creeping Frost | [Pre-hit Ice check and spread](../../scripts/combat_engine.gd#L4787) | A damaging hit on Ice places Ice on the adjacent tiles and skips the hero. | An off-Ice hit and a ground-damage receipt. |
| Deep Winter | [Ordinary Ice entry](../../scripts/combat_engine.gd#L11659) | A Push into Ice applies normal Expose and Immobilize. The target cannot Move on its next activation. | An off-Ice Push and a turn that begins on Ice without entering it. |

**Retaliate stacking.** Card ranks and Rite thorns contribute additively to the existing single Retaliate total. Living Rock adds 3 while Stoneskin exists at the moment of the hit. Existing rider selection remains the maximum Shock and Push for each source type.

## Preview evidence

| Addition | Existing surface exercised |
| --- | --- |
| Off Balance | The Collision marker carries the realized delays, with hidden actor keys removed, and its tooltip uses the Stagger glossary definition. The turn-order preview displays the scheduled delay. |
| Live Ground | The visible Chain arc includes the added relay. The unchanged conduction control does not hit through that ground. |
| Slow Burn | The Burst area remains and its Fire consumption list is empty, so Fire has no previewed destruction. |
| Creeping Frost | The ground preview includes the adjacent Ice placement. |
| Firestorm | The ground preview includes Fire placement upon a forecast kill. |
| Rockfall | The enemy damage preview includes damage from destroying the raised Outcrop. |
| Deep Winter | The destination unit’s existing status preview includes Immobilize. |

All seven have an existing preview path. Limited Umbra retains the existing visibility filters.

## Verification

Logs live under `.godot/skl02/`. The no-skill replays compare the entire serialized combat snapshot, including outcome, initiative, draw piles, combat log and surface event journal. The baseline project uses source files from the original revision for the scripts under change.

| Check | Exact observed result |
| --- | --- |
| Skill case matrix and actual title Continue | `SKL02 CHECK PASS checks=108 failures=0` |
| No-skill combat on the base and this worktree | `SKL02 NO SKILLS ef75b261b4f732f70f187f111b5ba18d5d62e72fb74ba67e39e3d9fce7e157fa outcome=victory turn=2 surface_events=7` on both |
| Focused engine suites and invoked combat cases | `SKL02 FOCUSED combat PASS assertions=1568 failures=0` |
| Focused scene and preview suites | `SKL02 FOCUSED preview PASS assertions=934 failures=0` |
| Focused relic suites on both revisions | `SKL02 FOCUSED relics FAIL assertions=6585 failures=1` |
| Burst, Ice/Stagger, progression analytics | `TEST RESULT: PASS` in each respective log |
| Draw motion | `CARD DRAW HAND FLOW TEST RESULT: PASS` |
| Save and resume boundary | `TEST RESULT: PASS — committed save/resume boundary matrix` |
| Relic U7 | `RELIC U7 TEST RESULT: PASS` |
| Boss Health preview | `BOSS HEALTH PREVIEW TEST: PASS (0 failures)` |
| Combat HUD badges | `COMBAT HUD BADGES TEST: PASS` |
| Defeat and turn order | `TURN ORDER LIFETIME TEST: PASS` and `DEATH TRANSITION TEST: PASS (6 cases)` |
| Rules text | `PASS: Rules text lint (15 existing hits)` |
| UI identity | `Ran 25 tests in 4.080s` and `OK` |
| Python default group | `Ran 199 tests in 25.478s` and `OK`. Its resource audit lists 59 registered modules. |
| GDScript parser | All 16 touched files returned exit status 0 through `--check-only`. |
| Capture kit | `SKL02 CAPTURE DRY RUN PASS` and `SKL02 CAPTURE PLAYBACK SMOKE PASS` with seven observed trigger receipts. `SKL02 CAPTURE SCRIPTS PASS (shell syntax, Python syntax, 7 log-timed strip commands)` verifies the strip command construction without rendered inputs. |

The relic results reproduce on `85bcfa35a`. The assertion is `Retained start-combat Stoneskin relic applies before the first turn`. Relic U5 also reports `Invalid access to property or key 'banked_play_spent_this_activation' on a base object of type 'Dictionary'.` at `tests/suites/relic_u5_suite.gd:285` on both revisions. Assertions remain as written. The Python runner passed and reported the sandbox denial only when persisting optional timing history to the shared Git directory. The ordinary headless macOS certificate diagnostic appears in Godot logs. The full Godot and Python suites were outside this round.

## Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/skl-02 && tools/skl02/capture.sh "$PWD/.godot/skl02/director"
```

The kit checks the existing cel assets, invokes `visual_probe_runner.py` at 1920×1080 and 100% UI scale, and writes `proof.json`, `capture.log`, per-fight full frames and trigger PNGs under `.godot/skl02/director/`. It identifies each trigger from actual board submissions logged during that capture. `strips.py` uses those timestamps to produce seven 10 fps crop strips. The fights stage Buffet, Cinder Second, Cold Shoulder and Chain Bolt with the named builds. Battering Wind contributes to Buffet’s Collision damage while Off Balance supplies that fight’s flash.

The kit ran headlessly for rule and playback smoke only. Windowed images, strips, and their visual inspection remain for the owner.

## TODO_DESIGN and open issues

- `TODO_DESIGN_RELIC_TRIGGER_FLASH` identifies the existing combat popup chosen as the closest fallback. The named relic icon flash does not exist in the supplied base.
- `TODO_DESIGN_AFTERIMAGE_OCCUPIED_ORIGIN` preserves an Illusion already left on the Blink origin by Glassway Compass or a Blink-origin relic. The single-occupancy engine path cannot put a second Illusion on that tile.
- Real-renderer proof is pending. The named external decision record was unavailable, and the two pre-existing relic test issues above remain open.

## Chosen defaults

- Reused the existing Chain proof seed 84301, board, hero position and ordinary enemy roster. Test-only rank maps, Health, draw piles, placement and incoming hit choices stage the individual conditions.
- The capture samples every 100 ms, with three lead samples, six tail samples and a 12-second per-fight watchdog. The strip window is 250 ms before through 450 ms after each logged trigger and crops the central 1152×648 pixels. Each sheet cell is 384×216, with four columns.
- Headless smoke enables reduced motion. The owner capture uses the normal production motion settings and generated cel assets.

## Cost and files

The combat hot paths add rank lookups at hits, deaths, Collisions, core Blinks and Ice entry. Spread, Light checks, extra relay eligibility, once-per-turn flags and turn-start actor scans are behind their respective learned ranks. Only turn-start skill playback requests snapshots. The board submission adds a revision check, with popup timeline work only while a committed trigger is active. The matched no-skill combat emitted the same event log.

Runtime changes are in `combat_engine.gd`, `combat_skill_rules.gd`, `combat_skill_playback.gd`, `board_attack_rules.gd`, `forced_relic_rules.gd`, `combat_terrain_rules.gd`, `retaliate_rules.gd`, `battlefield_rules/playback.gd`, `combat_board_view.gd`, `run_engine.gd` and `run_scene.gd`. Specifications changed under `spec/meta_leveling.md`, `spec/analytics.md` and `spec/card_balance_heuristic.md`. `tools/card_heuristic.py` exposes the cohort metadata. Proof code, contract, sidecars and this report live under `tools/skl02/`, with sidecars also present for the two runtime helpers.
