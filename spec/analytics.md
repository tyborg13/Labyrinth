# Local Analytics

`chronicle_opened` is an additive, local-only event emitted once on opening the
Chronicle from the main menu or the run-end screen. Its payload is `{records, runs}`: the current
visible record count (at most 50) and the uncapped Chronicle lifetime run total.
It uses the ordinary append-only JSONL writer and session/install metadata; it
does not rewrite existing history or emit on record selection. Probe-only opens
can suppress emission.

New Chronicle records carry additive `end_title`, chosen with the recap's
`RunScoreRules.identity` and seeded title selector when the terminal record is
built. The Chronicle reads that stored title; old records without the field
retain their existing default title. No historical record is backfilled.

### Retired combat statuses (pla-07)

New events omit `sunder_actions`, the Bleed members of status-application
deltas, and the `bleed` Retaliate rider. The removed status no longer produces
`enemy_status_tick` records or action-payment receipts. Historical JSONL and
embedded event history keep their original fields and remain readable. When
comparing runs, old `enemy_status_tick` Bleed events identify an action charge
with `trigger: "action"` and `action_type`. New `enemy_action_resolved` payloads
set `status_riders_retired: true` so the historical damage report can avoid
attributing current hits to retired status riders. Expose keeps the existing deltas.

Runtime frame-time/render-load collection is specified separately in [performance_telemetry.md](performance_telemetry.md). Gameplay analytics and performance telemetry use distinct files and schemas so high-frequency performance sampling cannot inflate or destabilize the append-only gameplay-event contract below.

The game now records local-only analytics as append-only JSON Lines under `user://analytics/` by default. The storage format is intentionally boring so it can later be uploaded to S3 and queried or compacted into Parquet without changing the in-game emitter.

## Steam play stats

The Steam build observes selected local events to update aggregated Steam
User Stats. The JSONL stays on the player's machine. See the
[collection and reporting specification](steam_play_stats.md).

## Storage

- File format: newline-delimited JSON (`.jsonl`)
- Default path: `user://analytics/events-YYYY-MM-DD.jsonl`
- Metadata: `user://analytics/meta.json`
- Schema version: `1`
- `balance_revision`: loaded content revision. `pla_rollout_2026_11` identifies the
  merged Burst, Ice, Light and Vision rules, the retired statuses, and the
  director tuning for Lantern Shot, Blessed Salve, Rockburst, Spark Focus and
  White Silence. Earlier revisions include `dragon_pressure_v3` for coupled
  dragon pressure, trophies and milestones.
- `balance_transition`: empty for fresh encounters; resumed older combats record
  `{from, to, saved_intents_preserved: true}`. Already committed intents and paid
  checkpoints retain their saved payload until the next ordinary selection.
  Filter these transitional encounters separately when comparing content balance.
  Existing JSONL history is never rewritten.

Each event includes a stable `install_id`, per-launch `session_id`, monotonic
`sequence`, `run_id`, and `combat_id` when available. Emitters that can be
replayed after a crash may also provide a top-level `idempotency_key`; writing
an already-recorded non-empty key succeeds without appending a second line.

During a run scene, event records (including timestamp, sequence and context)
are still built at their existing logical boundaries. Their owned records are
queued to an ordered main-thread FIFO. JSON serialization and append/flush run
on a later frame, with at most one automatic disk operation per frame (one
checkpoint or one analytics batch). Events queued for the same file share the
pending batch. Before 0.5 seconds, rule-resolution and card-commit frames are
excluded; animation-only frames can drain the queue. At 0.5 seconds the cap wins:
the next frame services overdue work even during resolution or a reserved
post-draw continuation. Ready writers are ordered by time since their last
service, so failed checkpoints cannot starve analytics. No save or analytics worker threads
are used. A later event cannot overtake an earlier batch.
Pending idempotency keys are reserved immediately for deduplication; durable receipt checks exclude those reservations. Reading events or using the
synchronous store API flushes pending writes first. Replay-safe outbox and cursor
acknowledgments wait for completed checkpoint and analytics writes; queue
acceptance alone never acknowledges an outbox. Failed writes remain queued and
retry on the next eligible frame and each barrier; a failed barrier returns failure.
A newer checkpoint may replace unattempted snapshots, and only a successful
newer write retires failed predecessors. Append failures invalidate in-memory
surface/map replay cursors, retaining idempotent retry. Run end, new run, Continue,
save-and-quit, window close and scene exit synchronously flush the queues;
`has_saved_run()` and load are checkpoint barriers. Before a session's first
append and after a failed append, an unterminated tail receives a newline.
Complete prefix bytes are preserved, malformed partial lines are ignored on read,
and completed records from a retried batch are deduplicated by their existing event
IDs or idempotency keys. Explicit storage-namespace changes retain failed batches in their original namespace; returning to it resumes retry, and lifecycle barriers attempt every namespace. A hard process termination can lose a pending tail;
completed JSONL history remains append-only.

A failed flush preserves the original transition policy, rather than adding a
new dialog or blocking a transition that previously proceeded. Failed committed
checkpoints report their original boundary error once; explicit Save is a
synchronous boundary and reports its actual result. Exit and Continue can proceed
with the preceding durable checkpoint, as in the pre-perf03 path, but nothing claims
a save that failed (qa-145): the dragon reward's "Your rewards have been saved."
appears only after a confirmed write of that reward, and a failed victory checkpoint
shows the save-failure notice on the reward screen until a later write succeeds. A
failed explicit Save & Quit stays in the run with input restored and the notice
"Could not save. Try again before leaving."; leaving needs a successful retry, and
the retry emits no duplicate analytics events.
New-run failure retains the existing recovery notice. Explicit run clearing still
deletes the ended/abandoned run after a failed checkpoint attempt and cancels its
queued writes, preventing later resurrection.

Run and combat events also include the current character progression snapshot in
their context when available:

- `progression_level`
- `progression_stats`, retained as an empty deprecated compatibility field for
  existing JSONL readers
- `progression_skills`, as the list of learned skill IDs. Receipts and score context emitted directly from older checkpoints use the saved `skill_ids` or `skills` list.
- `progression_skill_ranks`, as the map of learned skill IDs to nonzero ranks
- `relics`, as the ordered run relic ids active for the event
- `moltshards`

Combat-mode events also include initiative context when combat state is
available:

- `initiative_clock`
- `current_actor_kind`
- `current_actor_key`
- `umbra_stage`
- `umbra_radius`
- `visible_enemy_count`
- `objective_type`
- `defiance_capacity`
- `defiance_remaining`
- `combat_unit_scale`, currently `1` for natural whole-number combat units

## Encounter context (spx-01)

All records add the top-level context dimensions `room_type`, `guardian_id`,
`encounter_id`, `biome`, `section_index`, `special_type` and `special_variant`.
String dimensions default to `""`; an unavailable section index is `-1` (real
section indices are zero-based). `special_type` and `special_variant` are empty
until authored special encounters exist. Schema version remains 1; existing
fields, payloads, event boundaries and append-only JSONL history are unchanged.

The UI and headless console share `EncounterAnalyticsContext.fields`. It reads
combat metadata when available and the current room's persisted metadata when
combat state has been cleared. Encounter id and biome already recorded by the
production room-entry path therefore remain available at `combat_started`,
`combat_ended`, `reward_offered`, `reward_choice` and `reward_claimed`. Section
biome falls back to the actual section boss's element, including Guardians;
room element remains its existing independent field. These fields are context,
not additions to combat state or saves.

Offline encounter measurement uses the production section-map, room-generation
and CombatEngine APIs without emitting gameplay analytics or writing run/profile
saves. See [the baseline](peer_benchmark/encounter_redesign/baseline.md) for the
sampling contract, bounded greedy policy, deck presets and raw result paths.
The tools default to map revision 6: standard Defeat All and authored Warband
cohorts, sampled through their real map nodes and RunEngine layouts. Use
`--revision 5` for the saved-generator objective cohorts; bot selection then uses
`--objective kill_all|kill_leader|reach_exit`. Revision-6 bot selection uses
`--cohort standard|warband`. New output lives in `measurements/revision6/`
(legacy reruns in `measurements/revision5/`); historical revision-5 raw records
and reports are retained. The side-effect golden deliberately pins revision 5
and keeps its original hashes. Current save/load and both-revision sampling
checks remain separate from that frozen oracle. Policy version 2 is unchanged.
Interrupted measurements can continue with sweep `--resume` and bot
`--resume-dir /private/tmp/spx-01-measurement-logs/bot-<run>/`. Bot checkpoints
retain completed rooms and validate their seed/coordinate/entrance prefix
against production sampling before playing the remaining rooms. The sweep
retains complete JSONL rows and trims an interrupted final line before resuming.

## Current Event Types

**Demo builds.** `run_started` and `run_ended` payloads add `build_kind`, either
`"demo"` or `"full"`, from `DemoBuild.is_demo()`. Every existing payload field,
event ID, receipt and local-first append-only JSONL contract stays unchanged.
The configured demo cutoff uses the ordinary final-dragon reward and victory
path, so the terminal `run_ended.outcome` remains `"victory"`. Its score omits
full-escape awards as specified in [run_end.md](run_end.md).

- `run_started` includes the selected `starter_deck` ID. Runs that use the
  original loadout report `"steel"`.
- `section_map_intro` records a completed or skipped active-section map intro.
  Its payload contains `section_index` (zero-based), `skipped`, `elapsed_seconds`
  (rounded to 0.01), `reduced_motion` and `after_transition`. The event uses the
  ordinary local append-only writer. Reopening a map, browsing history and
  resuming a save with an introduced section do not emit this event.
- `run_start_boon_offered`
- `run_start_boon_chosen`
- `heirloom_left`
- `run_resumed`
- `run_ended`
- `run_scored`
- `achievement_earned` contains `{api_name, retroactive}`. The progression
  profile retains the receipt alongside the local UTC ledger entry so the
  append can be recovered after an interruption. The first-load evidence
  pass sets `retroactive` to true. The deferred JSONL writer publishes one
  immutable row file per API name and then sets that API name in the profile's
  `achievements_logged` map. The file name makes a retry safe if a shutdown
  interrupts the profile acknowledgment. Steam synchronization does not emit
  this event.
- `save_failed` records a profile or run-checkpoint request that ends without a
  successful write or recovery. The payload contains `kind` (`"profile"` or
  `"run_checkpoint"`) and `reason` (a Godot file error code). Pending retries
  produce no row. A successful retry or superseding checkpoint retires the
  failed attempt. Backup cleanup after a successful write produces no row.
- `combat_started`
- `combat_resumed`
- `combat_ended`
- `reward_offered`
  - `deck_element` is the most common elemental card element in the compiled deck at the offer,
    including gear cards. The starter copy of Buffet is excluded from this count. Copies added
    during the run count as Air. A gear-02 playtest save without the slot marker treats the
    oldest Buffet as the starter if the deck has more copies than Buffet reward receipts.
    The most recently added surviving copy among the tied elements breaks a tie. The value
    is JSON `null` when the deck has no eligible elemental cards.
  - `deck_match` contains one boolean per `offered_cards` entry in the same order. An entry is
    `true` when its card has `deck_element`. All entries are `false` when `deck_element` is `null`,
    and rewards without card offers have an empty array. Older records may omit both fields.
- `reward_choice`
- `reward_claimed`
- `card_drawn`
- `card_became_playable`
- `card_played`
- `player_moved`
- `player_move_undone`
- `player_turn_started`
- `player_turn_ended`
- `enemy_action_resolved`
- `enemy_status_tick`
- `defiance_triggered`
- `progression_level_up`
- `progression_skill_learned`
- `progression_skill_reset`
- `progression_moltshard_gained`
- `progression_moltshard_exchange`
- `skill_triggered`
  - Ranked combat twists and masteries queue receipts in memory. The next
    existing gameplay checkpoint makes them replayable, including a card
    checkpoint. Receipts
    use `activation: "triggered"` and include `skill_id`, `turn`,
    `trigger_scope: "combat"` and `trigger_revision`. Preview simulation never
    submits a receipt.
  - The idempotency key includes combat ID, trigger revision and skill ID. A
    committed trigger survives Continue and is logged once. Existing legacy
    receipts keep their original classification.
  - Direct skill hits carry `source_kind: "skill"`, `actor_kind: "player"`,
    `skill_id` and `player_card: false`. Stormwall Collisions retain the
    ordinary Collision event with skill provenance on its source.
- `equipment_equipped`
- `equip_prompt`
- `equipment_grafted`
- `equipment_grafted`
- `magic_attuned` (historical)
- `magic_purged`
- `item_equipped`
- `item_picked_up`
- `merchant_trade`
- `chronicle_opened`
- `empower_toggled`
- `player_movement_interrupted`
- `surface_event`
- `battlefield_rule_fired`
- `battlefield_rule_switched`
- `snare_pressure`
- `section_entered`
- `route_revealed`
- `map_scout_used`
- `route_choice_committed`
- `mystery_resolved`
- `map_event_resolved`
- `omen_gained`
- `omen_expired`
- `guided_tutorial_started`
- `guided_tutorial_step_completed`
- `guided_tutorial_completed`
- `guided_tutorial_dismissed`
- `guided_tutorial_restarted`

`magic_attuned` is retained for historical readers; no current interaction emits
it. `campfire_linger` and `relic_claimed` are checkpoint names, not analytics
event types. `equipment_grafted` uses the section-map outbox described below.
Performance events use their separate telemetry stream.

## Emitter parity audit (qa-28)

The JSONL envelope retains `boss_id`, `objective_name`, `relics`,
`defiance_capacity`, `defiance_remaining` and `combat_unit_scale` from the
supplied context. Missing values default to `""`, `""`, `[]`, `0`, `0` and `1`
respectively. Older records without these additive fields remain readable.

RunScene and the manual headless console share `analytics_snapshots.gd` for
context and run/combat/reward payload construction. Both combat-start payloads
include `surface_rules_version` and the initial `surfaces` layout. The console
retains its legacy `driver: manual_headless`, `unbanked_embers` run-end alias,
`surfaces_before`/`surfaces_after` card snapshots and `chilled` status-delta keys.
Its run-end record also supplies the canonical `held_embers`, `depth` and
performance totals. Card records include the same targeting, recovered Ember,
Radiance and Umbra fields as RunScene, as well as Expose deltas.
Both paths include immediate `chilled` deltas alongside the other statuses.
`card_time` is printed/effective-card Time; `turn_time_spent_after` minus
`turn_time_spent_before` is the actual paid Time after runtime discounts/costs.

`enemy_action_analytics.gd` preserves the resolver's action/status order, including
embedded approach moves, reactions and deferred deaths.
The following are ordinary `enemy_action_resolved` records, never duplicated as
timed status ticks: Guardian status-shaped mechanics, authored status gains,
Charge and Kindle. Burrow and Erupt retain `presentation_kind`/`action_type`
`burrow` and `erupt`; Erupt includes actual actor, enemy, terrain and trap losses
from that action. Block, Stoneskin, heal and Kindle steps add integer `amount`
when available; Charge adds its actual clamped charge gain in `amount`.
Echo's Retaliate gain uses `action_type: retaliate` and its realized `amount`,
separate from subsequent `retaliate_triggered` reactions.
Preliminary retreat legs recover missing enemy type/role from the phase's actor
roster while retaining the leg's committed `intent_id`, including the Hoarder.
No transient board snapshot or `analytics_fields` adapter data is serialized.

The manual console flushes the complete saved surface stream at committed
combat start, card, movement, turn and transition boundaries. It uses the same
`surface_event|<combat_id>|<sequence>` keys, rules-version handling and specialized
Snare/battlefield adapters as RunScene. Repeated flushes and session reloads do
not repeat deaths, tile changes or rule beats. A refunded walk that changes
position emits `player_moved` even when `spent` is zero.

The console stages `player_turn_ended` through `PlayerTurnAnalytics` before
resolving the next phase, saves the completed command with its progression
outbox, then appends/acknowledges the receipt before enemy action records. A
failed append retains the saved receipt; loading the session retries it with
the original key and context. This uses the existing manual-session fields and
does not change combat, RNG or run/profile save schemas. UI-only interactions
(for example Chronicle, tutorial and equipment panels) retain their UI emitters;
the console does not synthesize those interactions.
In RunScene, an activation-end-only outbox also wakes the ordinary combat
analytics queue. Delivery does not wait for an unrelated skill/Defiance trigger,
the next room or Continue; the existing save/append/acknowledgment stages apply.
Both callers reserve each activation-end record in the analytics store before
any later emitter can write. A per-storage-directory FIFO holds owned records
(including their original IDs, timestamps, sequence and context) behind that
receipt until its checkpoint succeeds and its durable outbox writer releases
it. Failed saves and appends cannot let enemy actions, the next activation start,
or subsequent single/batch records overtake the end. Multiple pending ends retain
their intervening records; partial-append retry reuses the same event IDs. Store
instances share the barrier within one directory, while other directories remain
independent. Buffered reservations are never reported as durable receipts.
These following in-memory records retain the existing hard-termination loss
policy; durable activation-end receipts still replay from the saved outbox.
Every run ending uses `run_ended|<run-id>` across outcomes. Replay recognizes
older JSONL rows by their recorded run ID for `run_ended` and by combat ID for
`combat_ended`. Pending older run-ending receipts with a run ID use the same
key on recovery. Checkpoints predating analytics IDs use the legacy
counter-and-seed identity.

Defeat stages `combat_ended` (keyed by combat ID) followed by `run_ended` in the
progression outbox carried by the terminal writes. Closing receipts use the
live JSON encoding before staging, including coordinate objects. Startup
replays the pair after either profile or terminal checkpoint promotion, even
when the title cannot offer Continue. Live delivery follows the existing
defeat presentation. If the terminal writes fail, the staged presentation
snapshot supplies the closing rows without acknowledging wallet settlement.
Replay after an append or interrupted acknowledgment uses the same keys.
Continue from a terminal checkpoint whose wallet is unsettled settles first
and then delivers the receipts it staged. A delivered `run_ended` never marks
a run complete; only the settlement-time `run_scored` receipt does.

Abandon commits its keyed closing receipt in the same profile write as
settlement. A failed attempt may leave a provisional receipt in the active
checkpoint. That receipt stays outside the deliverable outbox. Successful
retry stages the current attempt, and ending the resumed descent another way
uses the actual outcome. A confirmed replacement stages the discarded run's
completion ID and ending in the installed checkpoint. Delivery waits until
the profile also owns that completion ID. Once the Abandon row is durably
appended, the profile acknowledges its receipt, so the title has nothing to
replay. The title's replay first looks for each pending key in the newest
logs and loads the full deduplicating writer only when a row is missing.

The final dragon stages `combat_ended` in the reward checkpoint alongside
the defeated board. The live transition and startup replay use that receipt,
so interrupting the presentation does not remove the closing row. Continue
stages `run_ended` with the claim in the terminal checkpoint. Run results
and scores keep the released `run:N:seed:S` identity, so either build finds
one result per run; a clone sharing that counter and seed with another run's
result records under its own random run ID. New dragon milestones use the
random run ID. Older staged dragon claim keys can be scoped by the run ID in
their context. Replay also repairs coordinate strings in pending pre-fix
combat receipts.

A won checkpoint stages `combat_ended` followed by `reward_offered` in its
progression outbox. Both receipts are keyed by combat ID. The live reward
transition delivers the pair while the run is active. Once departure begins,
the saved receipts replay on title or Continue. Undelivered receipts follow
later checkpoints across mode changes and profile revisions, including into
terminal settlement. Replaying an earlier combat checkpoint stages the pair
again under the same keys, so each row appears once in the ledger.
The title can replay staged wins from a checkpoint hidden by a synced
completion. Before discarding a checkpoint, the save transaction tries to
carry uncovered win receipts into the profile outbox. A receipt already in
the destination checkpoint needs no carry. Continue, New Run, and Rise Again
proceed after a failed carry and log the run ID and uncarried receipt count.
Housekeeping keeps the checkpoint when its carry fails so replay can retry.

Ember Hearth withdrawal publishes a terminal checkpoint before the profile
bank and score commit. A new build can recover the bank from that checkpoint
if the profile is still in rotation. The terminal mode also prevents an
older build from mistaking an already banked withdrawal for live gameplay.
Debug boss endings use the keyed analytics writer directly.

Burst uses the ordinary `surface_event` stream: `actor_death` identifies each
lethal transition and its immediate `source`, and the resulting Fire uses
ordinary surface placement records. The initiating card kill has
`player_card: true`; chained kills use `source_kind: death_burst` and
`player_card: false`. FIFO death order is retained before combat/run outcomes.
There is no separate top-level Burst event (pla-04 keeps it that way; see "Burst merge"
below). Burst animation snapshots stay out
of JSONL; traced enemy-phase cascades retain the status/loss arrays described
below. Card-level damage/kills may include the completed chain, while
`death_bonus_card_plays_gained` counts only qualifying card kills.

## Run score (meta-01)

`run_scored` adds `{total, lines, feats}` after a completed defeat, victory or
Ember Hearth withdrawal is recorded. Rows carry `id`, `label`, `detail`,
`points`, `subject` and `feat`; the two lists retain the run-end brief's order
and omit zero-point rows. `total` is the sum of both lists. Scoring and counters
are defined in [run_end.md](run_end.md).

The event uses the original run analytics id and progression/relic context.
`ProgressionStore` queues it in the existing durable progression outbox using
`<result_id>:run_scored` as its idempotency key. Existing local JSONL delivery
and acknowledgment retain retry semantics; the ledger returns the originally
scored result on terminal replay. Delivery occurs at an existing outbox
reconciliation, including boot. No existing event, Steam stat or historical
JSONL record is changed. Production Embrace stages its score before the existing
banked-profile save and displays the recap only after that save succeeds.

Completed results add nullable `score`, `lines`, `feats`, `killer`, `section`,
`biome`, `outcome` and `new_best_score`; the progression adds strict monotonic
`best_score`. Legacy scores remain null for Chronicle's later “—” display. The
existing metric personal bests and 32-result ledger retain their policies.

## Umbra Depths (meta-03)

`run_started` and `run_ended` add integer `depth` to their payloads. This is the
run's immutable Umbra Depth (0–20), distinct from the existing `room_depth`
context and run-result room-depth metric. A legacy run without `umbra_depth`
emits zero. Existing local-first, append-only JSONL, schema version, analytics
ids and event counts remain unchanged; historical events are never rewritten.

The `run_started` and `run_ended` payloads also include `seeded` (boolean) and
`seed_code` (string). `seeded` is true only when the player started the run with a
typed seed and defaults to false for older checkpoints. `seed_code` is the
seven-character uppercase Crockford base32 code. It is empty if the checkpoint
has no representable seed. The existing numeric `run_started.seed` is unchanged.

Daily Descents add `daily_date` (the UTC recipe date as `YYYY-MM-DD`) and
`daily_practice` (boolean) to `run_started` and `run_ended`. The date stays
fixed through Continue and across UTC midnight. Other runs use an empty date
and `false`. The progression context reports the fixed level and skill ranks
for a daily.

`daily_leaderboard_upload` records the result of each score submission attempt.
The payload carries `date` (the UTC recipe date), `score` (integer) and
`result` (`ok`, `failed` or `retry_ok`). The event is local JSONL. Practice
descents do not submit scores.

The `run_scored` base rows add the final `Umbra Depth N` bonus row only at
nonzero depth, before feats. Its points are rounded half up from the complete
pre-bonus score including feats × N × 5%. The existing `total` remains exactly
the sum of emitted base and feat rows. Durable ledger replay preserves both
score and unlock idempotency. See [Umbra Depths](depths.md) for progression,
save compatibility and proof.

## Summon Card Plays (sum-01)

`player_turn_started` is emitted at the existing enemy-phase analytics boundary
when the resolver hands control to the next hero activation. Its integer
`summon_card_plays` is the pending summon bonus consumed at that start, before
Frozen or other restrictions forfeit plays. It excludes relic plays and is zero
for starts without a summon bonus. The initial combat activation has no preceding
enemy phase and does not emit this event.

`enemy_action_resolved` adds boolean `granted_card_play` on summon actions. It is
true only when that move brought at least one enemy onto the board and banked
exactly one play. Blocked/capped moves record false. With bos-03 all remaining
`summon_minions` are authored, including Call the Spark and Snuff, and pay on
arrival. Automatic Guardian replacements and their `summon_origin` distinction
are retired; Continue removes old injected actions before gameplay resumes.
Historical JSONL records retain their original values. Death spawns and Survive
waves never bank summon plays. Multiple
qualifying moves stack without a cap in saved `pending_summon_card_plays`; the
next start consumes that field alongside, but separately from, relic plays.
Existing local-first append-only JSONL delivery remains unchanged.

## Player activation ends

`player_turn_ended` records one committed hero activation end. `end_reason` is
`pass`, `auto`, or `frozen` (Freeze takes precedence). Its payload contains
`plays_made` (slots spent on cards, excluding status forfeits),
`base_plays_waited`, `unused_bonus_plays`, `card_time` (paid before ending),
`wait_time`, `sundial_reduction`, `borrowed_extra_turn`, `next_turn_eta`
(scheduled hero Time minus clock), and `enemy_activations_before_next_turn`
(enemy entries before the first scheduled hero in the post-schedule rail
projection, including repeat entries).

The initial enemy-phase checkpoint stages the event in the existing durable
progression analytics outbox before JSONL append. The stable key is
`player_turn_ended|<combat_id>|<turn>|<actor_seq>`; append/acknowledgment replay
keeps a single record. Pass and card previews never stage or write it. Existing
event payloads and the append-only schema are unchanged. Timing follows
[turn_clock.md](turn_clock.md).

Guided tutorial events are local-only like the rest of the stream. Start events
are idempotent per run and tutorial version. Step events
record `tutorial_version`, the action-committed `milestone_id`, the transient
`phase_id` that produced it, and `completed_step_count`. Dismissal records the
phase and completed count so onboarding drop-off can be diagnosed without
logging hover or other high-frequency input. Completion and replay record the
tutorial version. These events never rename or replace combat-action events;
movement, card, reward, and room choices continue to emit their normal records.
Version 2 milestones include the authored first-combat sequence: the two-play
counter acknowledgement, Bone Dart setup, Quick Stab kill, observed kill refund,
and Brace spending that refunded play. Their normal `card_played` records remain
the source of truth for damage and `death_bonus_card_plays_gained`.
The optional Umbra acknowledgement uses `phase_id` `umbra` and `milestone_id`
`umbra_read` in `guided_tutorial_step_completed`. It adds one to
`completed_step_count` when Continue commits it on a completed profile.

The guided setup stages Pale Spark, Quick Stab and Brace from the real starting
loadout, then builds its draw pile from that loadout's remaining copies. For new
gear-02 runs Pale Spark deals 3 and Quick Stab deals the remaining 6 Health on
the teaching target. It no
longer injects Backhand Nick or duplicate equipment grants. Existing
`combat_started.opening_hand`, `combat_started.deck_cards` and `card_drawn`
records describe this state without new fields or events. Its support crawler
uses the production Skitter Strike payload (Move 2, Melee 5).

`run_started` includes the compiled starting deck and `starting_deck_hash`, the
hex SHA-256 of the compact JSON array of card IDs in recorded order. It also
includes the equipment model used
to build it: `reward_cards`, `equipped_equipment`, `equipment_inventory`, and
`collected_equipment`. It also includes recovery marker fields when a previous
death dropped embers for the new run: `recovery_marker_active`,
`recovery_marker_amount`, and `recovery_marker_coord`.
It retains the serialized magic fields `attuned_magic_cards` and
`magic_inventory`. From magic-deck save version 1, `attuned_magic_cards` means
all owned magic in the deck and `magic_inventory` is empty. `reward_cards`
remains acquisition history, including copies later purged.
Consumable item loadout state is included as `equipped_items` and
`item_inventory`.

Chain attack presentation uses an opt-in resolver trace of hit order and intermediate snapshots. The trace is returned separately from combat state; it is not saved or logged. Its `from`/`to` endpoints are the nearest footprint tiles for each hop, shared with preview and the resolved route; the hit actor remains identified by ID even when the endpoint is not its anchor. Damage, keyword resolution, card payment and analytics event boundaries remain the ordinary atomic action. The UI reveals each committed target outcome as its bolt arrives.

Card selection, cancellation and optional aim adjustments remain speculative.
The one-decision card flow commits and emits `card_played` exactly once after
the chosen target resolves all automatic effects. A blocked damaging Push/Pull
records its actual damage and zero forced movement; cancelled previews emit no
play, payment, movement or surface events. Existing append-only payload fields
and event boundaries are unchanged.
If the player quits during playback, departure writes any pending `card_played` row for the committed play before saving.
An input buffered during card playback is speculative until the current play is
adopted and its events are emitted. The normal input handler revalidates it
against the adopted state. Replaced, cancelled, and rejected inputs produce no
commit events.

## Card Metrics Supported

The current event stream is enough to derive:

- pick rate via `reward_offered` + `reward_choice`
- combats-in-deck via `combat_started.payload.deck_cards`
- equipment and magic build context via `combat_started.payload.equipped_equipment`,
  `reward_cards`, `attuned_magic_cards`, `magic_inventory`,
  `equipped_items`, `item_inventory`, `equipment_inventory`, and
  `equipment_drops`
- `rules_version: 5` and initial surface layout at combat start; historical intensity-era records remain readable
- draw count via `card_drawn`
- playable count via `card_became_playable`
- play count via `card_played`
- immediate observed card value ingredients from `card_played.payload`

Card-performance queries should group or filter by `progression_skills` when
qualitative progression can alter access, timing, card persistence, or target
selection. The event stream records realized outcomes; it does not assign a
scalar value to a learned skill.

They should likewise group or filter by `relics` when evaluating card results.
Relic engines can mutate printed actions or add draw, play, defense, status,
movement, and surface creation/consumption payoffs during the resolved transition.

`card_played.payload` currently logs raw observed ingredients instead of a single heuristic score:

- enemy HP, realized block, and stoneskin removed; future guard intents do not
  count as removable block until that enemy resolves the block action
- pierce actions resolved and enemy defense bypassed
  by observed HP damage
- terrain HP damage and terrain destroyed from the full resolved transition,
  including incidental AOE damage; trap wakes create ground without adjacent direct damage; traps triggered,
  summed triggered trap damage, and battlefield pickups collected, including
  dropped ember piles reclaimed through `embers_recovered`
- kills secured
- player HP delta
- block, stoneskin, and healing gained
- move distance
- cards drawn during resolution
- card play economy during resolution: plays spent, remaining plays before/after,
  net remaining-play delta, total play capacity gained, kill-granted plays, and
  card-action-granted plays
- Dormant Flurry identification (flu-01; no shipped cards use it) via `flurry` plus the snapped repeat/spend count in
  `flurry_plays_spent`; the resolved action list contains every printed action
  for every repeat so realized utility, damage, and target selection remain
  observable. Initiative fields record the single top-level time payment rather
  than multiplying it by `flurry_plays_spent`. Keep both additive fields; shipped
  cards report `false` and `0`.
- initiative timing: printed `card_time`, player turn time spent before/after
  the play, and the current `player_base_initiative`
- card keywords (additive, `spec/card_keywords.md`): `follow_up_active` (the
  card's Follow-up bonus applied), `empowered` (the player opted into Empower),
  `empower_cost` (the Empower cost dictionary, e.g. `{"time": 2}`, or null) and
  `stagger_applied` (total turn-clock delay this card added to enemies after
  dragon halving and the per-turn cap). An Empower Time cost is already
  included in `turn_time_spent_after`.
- surface revision before/after, actual creation/replacement/consumption events,
  contact and activation-start damage, Freeze fuel, and Chain/conduction routes
- forced-movement collisions: `forced_collisions` counts the play's
  `force_collision` board events and `collision_damage_dealt` sums their
  `total_damage` (target plus damaged blockers; walls take none) before Block
  or Stoneskin absorption. The events themselves also appear in
  `surface_events` and the `surface_event` stream with direction, blocked tile,
  target and blocker keys ([forced movement](forced_movement.md))
- illusions created and their total created health
- Immediate status application deltas for Expose, Shock, and Immobilize.
- actual resolved action list and chosen targets
- `play_mode`, retained as an additive compatibility field and always recorded
  as `printed` now that cards no longer have basic Attack or Move modes
- the player-facing targeting gesture via `target_decision_count` and
  `target_decision_tile`. Move/Blink-then-attack cards record one board
  decision and add `move_attack_aim` and `move_decision_tile` (an `{x, y}`
  coordinate). An `enemy` shortcut records the target as the board decision
  and the resolved approach as the movement decision. A floor click records
  the destination in both fields and skips the attack. The aim value is
  `ground_target_in_reach` when the post-move preview has a legal follow-up
  target within the player's visibility, and `ground_no_target` otherwise.
  If Move or Blink is skipped, `move_decision_tile` is the protagonist's
  tile. The committed strike records `enemy` for an enemy target,
  `ground_target_in_reach` for another legal target, or `ground_no_target`
  when there is no strike target.
  `selected_targets` keeps the action targets and any skipped sentinel.
  Hovering emits no event. Targetless cards record the protagonist tile used
  to confirm the play.
- consumable item flags via `item_card` and `consume_on_play`
- Radiance and visibility context: `radiance_card`, Umbra stage and radius
  before/after, tiles illuminated, enemies newly revealed, fixed light sources
  created, effective light sources before/after, tethered light sources
  before/after, Light-source Umbra suppression stages before/after, and
  hidden-enemy movement interruptions caused during resolution. Effective
  counts include Light tethered to living illusions; fixed-source creation
  remains a separate delta so analysts can distinguish trails and placed Light
  from actor-bound auras.

The `empower_toggled` event is an append-only UI choice event. Payload is
  `{card_id, on, source, phase}`: `on` is the resulting charge boolean;
  `source` is `mouse`, `keyboard` or `controller`; `phase` is `hand`,
  `targeting`, `drag` or `confirm`. Emit once for each successful toggle and
  never for blocked or locked attempts. Charge clears at hand departure/turn
  end without emitting a player toggle. Existing `card_played` Empower fields
  and payment timing remain unchanged.

Attack-carried Light remains one resolved attack action in this payload. Its
additive `illuminate_radius` and `illuminate_duration` fields identify the
post-hit rider, while the single chosen target remains the enemy, trap, terrain
impact tile, or freely selected AOE center. An AOE center may be empty when its
other pattern squares hit actors, and any attack-carried Light anchors at that
selected center. Standalone `illuminate` actions remain distinct and retain
their free-tile target entry.

Movement-carried Light likewise remains part of one resolved Move or Blink
action. `illuminate_position_mode: "destination"` means the source is created
at the actual resolved endpoint, which may differ from the chosen target after
a hidden-enemy movement interruption; the existing movement-interruption and
fixed-light-source deltas preserve both facts without adding a target event.

`player_moved` records independent movement-pool use separately from card play.
Its payload includes `action_type`, `origin`, requested `target`, resolved
`destination`, tiles `spent`, movement remaining before/after, and total
movement capacity. This preserves split movement and card-interleaved movement
without attributing either to a card. Ghost Stride movement is identified by
`action_type: "blink"`.

`player_move_undone` appends `{tiles, activation_seq}` after a successful free-walk
undo, through the existing combat analytics context. `tiles` counts actual path
tiles taken back (Rubble pool cost is not extra travel); `activation_seq` is the
hero activation containing that walk. Existing `player_moved` records remain in
the append-only stream and can be paired with these undo records. An unavailable
undo, card selection/cancellation, or tutorial-gated press writes no undo event.
Walks with side-effect event/state changes cannot be undone. History is ephemeral
and is never saved. See [movement_undo.md](movement_undo.md).

AOE card actions are logged in that action list with their explicit `pattern`
offsets so offline balance analysis can distinguish close, line, cluster, and
large-area attacks. Runtime-selected AOE aim orientation is additive on the
resolved action as `orientation`; legal push and pull direction choices are
additive as `force_direction`. These runtime direction fields do not change the
card's printed-play classification.

`enemy_status_tick` captures remaining timed status resolution. Fire is
terrain damage, recorded with `source_kind: "surface_fire"` and entry/start phase;
it must not be mislabeled as a persistent unit status.

`enemy_action_resolved` records each resolved enemy movement, attack, defense,
heal, summon, surface creation/consumption, or authored dragon-boss mechanic step.
Its additive `enemy_type`, `ai_role`, and `intent_id` fields identify the actor's
authored tactical role and the revealed intent that produced the action. This
allows playtest analysis to compare realized range closure, retreat, healing,
guarding, and route efficiency by decision policy; authored bosses retain an
empty `ai_role` while still recording their enemy and intent ids.
When immediate range/line-of-sight filtering leaves no useful intent, the
ordinary authored fallback remains selected (for example, Briar Weaver's Lash
after Thornwall when no ally needs healing). Its printed Time still applies.
Resolved fallback actions keep the existing `enemy_action_resolved` actor,
`intent_id`, and realized-outcome fields. Unresolved attacks and status-prevented
activations also use `enemy_action_resolved`, with additive `no_action_reason`:
`no_partner`, `not_aligned`, `out_of_range`, `no_line_of_sight`, `no_target`, `shocked`, `frozen`, `petrified`,
or `immobilized`. The field is empty for ordinary resolved actions. A reason
records the resolver's failed attempt or activation restriction, with empty loss
arrays; it never fabricates a hit. Immobilized is recorded only when a planned
move was prevented, including turns that still attack. A `shocked` reason records
an attack record skipped from the resolved intent, or a pending turn-start
landing skipped when due. The event carries the resolved intent ID. A deferred
Thornwall landing also carries `action_type: "upheaval_mark"`. Resolved support
actions retain their empty reason. Start-of-turn
status ticks remain available in `enemy_status_tick`. Presentation callouts do
not add events or rewrite history.
Arc Thrall's Arc Bolt emits ordinary movement and ranged
`enemy_action_resolved` events with `intent_id: "arc_bolt"`. Its Electrified
placement uses existing surface events. Retired IDs migrate only in Arc Thrall
intents and playback entries whose actor resolves to an Arc Thrall in the owning
combat or continuation snapshot. Unrelated save data and historical append-only
analytics stay unchanged.
Legacy reason values remain schema-compatible even though the retired mechanic
no longer emits them.
Hollow Mimic uses the same event boundary for its embedded approach move and
copied action. Arrival losses and triggered traps belong to the move; the copied
action records only post-move losses, and none when its live footprint is empty
or the action was prevented. Both retain the acting Mimic's identity and context.
Mimic captures transient intermediate board snapshots at the action
and each reaction boundary. Each reaction owns realized losses for all victims,
including collision collateral from Retaliate Push. Their reaction surface
events and `enemy_status_tick` payloads add `target_losses`, `enemy_losses`, and
`terrain_losses`; snapshots are presentation-only and are never serialized in
surface events. Event sequence preserves reaction resolution order. When the
per-victim arrays are present, use them for realized losses instead of adding
them to the legacy attacker-only scalar loss fields.
After those reactions, Mimic captures each deferred surface-death
hook and each FIFO death burst as an owning step, with its own intermediate
board and realized loss arrays. The copied-action payload excludes these
cascade losses. `enemy_status_tick` adds `trigger: "deferred_death"`,
`action_type: "surface_death"` or `"death_burst"`, the source `actor_key` and
`tile`, and additive `cascade` metadata (`action_type`, source enemy `id`,
`tile`; bursts also include `tiles` and authored `damage`). These rows carry
`target_losses`, `enemy_losses`, and `terrain_losses`; aggregate those arrays
alongside arrival, action and reaction events for whole-turn totals. The new trace
snapshots and engine-local capture cursor never enter saves or analytics.
Fire damage in traced arrival and cascade status steps carries the existing
`label: "Fire"`, including death bursts. The label also routes the ordinary
Fire sound. Owner-local surface-event slices used to identify Fire remain
transient; event boundaries, realized loss arrays and append-only history are
unchanged.
Trace capture also starts before Mimic's approach.
If an arrival triggers a synchronous death cascade, the trace splits the walk
at that tile: arrival-owned losses remain on `move`, the burst owns its own
losses, then movement resumes from the captured board. These ordered top-level
steps precede the action and use the ordinary movement analytics event.
A resumed burst fragment has `cascade_continuation: true`; it applies only its
remaining board/losses and never restarts that source's ring or cue. A
surface-only continuation is bookkeeping, with no extra feedback beat.
All traced owners use the same immediate capture function, before death hooks
flush: arrival effects, activation-start Fire, the
action and each Retaliate/reflection. The flush seals the current owner before
it drains deaths; each resulting surface-death/burst retains its own losses,
board and source. Payment/activation cascades are inserted directly after that
charge, before later movement or attack, even when the cascade ends combat.
Activation Fire retains its existing status event with traced
`action_type: "activation_fire"`. The transient charge/owner markers and board
snapshots are never serialized. Mimic's copied hits use the shared illusion
reflection hook as well as Retaliate; their reactions follow the copied action.
Traced snapshots retain the complete serialized combat state, including actor
rosters, status counters, charges and board-only death hooks such as Ooze splits.
A split seals its newborn roster before arrival effects. Each newborn contact
has a `spawn_arrival` owning status step, including its realized losses and any
lethal landing; the birth snapshot is the baseline for whole-turn lifetime
loss totals. Untraced shared snapshots retain their legacy field list.
Only the scoped resolver fields `damage_context`, `_surface_damage_batch`,
`_surface_pending_deaths`, `_death_burst_queue` and `_death_burst_running` are
deferred until the enclosing scopes finish. The legacy `death_burst_events`
journal is applied after explicit traced burst feedback to prevent replay. A
per-enemy `death_burst_resolved` FIFO guard is likewise deferred to turn cleanup.
A silent terminal state application (or the existing final intent refresh) then
matches the resolved turn with no deferred fields. Activation Fire retains its
pre-consumption boundary; a following skipped-action snapshot owns consumed
Freeze/Petrify counters. These state applications add no combat analytics rows,
damage, revival, burst effect or sound. Full-state equality is checked against
an independent ordered resolver journal and actual presented state using exact
Variant types and values (including container element declarations). Owning
steps match resolver owner events one to one in execution order, including
Fire before status consumption and an action before its reactions. The journal
is recorded at raw resolver boundaries, without reading presentation traces or
returned step arrays. Only no-op child scopes and uninterrupted unpaid movement
coalesce; raw interval records remain available. Journal metadata, transient
snapshots and `trace_state_after` never enter saved state or append-only analytics.
The additive cascade and loss fields on `enemy_status_tick` are attached only
to traced steps (`reaction_after`). Untraced status rows retain the exact
legacy schema and values. Existing append-only death/surface records and
untraced mechanics' presentation payloads retain their meaning.
Group support actions include additive `support_targets` entries with each
recipient's actor key, display name, tile, and realized amount; this lets Warden
Bulwark record every protected ally without splitting one intent into misleading
separate actions.
Surface events capture specialist setup, consumed local fuel and the causal
actor. Boss mechanics retain the
specific `action_type`, use `presentation_kind` for their animation family, and
set `boss_mechanic: true`; they do not also emit misleading
`enemy_status_tick` events. Movement payloads include the exact ordered `path`,
`path_steps`, selected `target_key`, actor/terrain losses caused by hazards, and
triggered traps. Attack payloads retain target, terrain, and trap consequences.
This makes route choice, obstacle-clearing efficiency, voluntary trap exposure,
Worldspine and cinder-mark pressure, forced Gale movement, crystal armor, Last
Eclipse pressure, and realized enemy damage observable without changing the
append-only schema.

Zekarion's cutout presentation reads an additive `spawned_enemies` snapshot on
the existing summon animation step. It reveals those already-resolved minions
at the calling gesture's release; it never invokes summoning again. This is
presentation data, not a new saved-state field or analytics event. Claw damage,
lightning launch/arrival, Skybreak results, and the atomic enemy-action event
boundaries retain their existing semantics.

`combat_started.payload` also includes additive `fight_number` (the current
section's one-based fight count, including the guided tutorial, specials,
Guardians and resolved mystery fights, excluding bosses) and `encounter_tier`
(the selected table tier after the depth/fight-number minimum). They come from
persisted room metadata; `0` means unavailable/not applicable (including bosses,
non-table tiers and pre-change saves without those fields).

`combat_started.payload` also includes additive `difficulty_tier`: `normal`,
`objective`, `guardian`, or `boss`, frozen when the room is generated. Older
generated rooms without this field emit an empty string. The serialized room
and combat retain `difficulty_stats` for starters and later arrivals; changing
the table never retunes a generated saved room. Schema version remains 1.

`combat_started.payload` also includes additive `encounter_id` and `biome`.
For revision-4 section regular fights, `encounter_id` is the authored table
composition id and `biome` is the section dragon's element (`fire`, `earth`,
`ice`, `air`, `lightning`, `shadow`). Both come from persisted room metadata,
so resume retains the selected cohort. Non-table fights and older saves without
identity emit empty strings. Previewing a fight does not append encounter history
or emit a combat-start event. Compare section cohorts separately from legacy
hard-coded encounters; objective extras and leader scaling remain identified by
the existing objective fields. See [encounters.md](encounters.md).

`combat_started` marks recovery combats with `recovery_marker_present` and
`recovery_marker_amount`. It also includes any unclaimed floor equipment ids as
`equipment_drops`, plus the opening Umbra stage, effective vision radius, and
visible enemy count. The opening equipment guarantee selects from eligible
weapons, offhands, armor, and boots. If that pool is empty, `equipment_drops`
can report a trinket from the ordinary pool. A victory with the placed pickup
resolves the guarantee, including a trinket placed when the non-trinket pool
was empty. Subsequent rooms use the ordinary drop rules.

Survive is temporarily excluded from new room generation. Existing saved
Survive encounters retain their objective and analytics fields.
Objective analysis uses the additive `objective_type`,
`objective_target_clock`, `objective_leader_type`, `objective_exit_count`, and
`objective_initial_enemy_count` start fields. `combat_ended` records the final
initiative clock, reinforcement waves, leader-cleared follower count, leader
completion flag, and reached-exit completion tile, door tile, and destination
coordinate alongside the objective type. The route fields identify the exact
door committed by crossing its threshold before the reward-and-escape transition.
This keeps encounter pacing and reward comparisons objective-aware without
renaming the established combat event contract. `combat_ended` also includes
`recovered_embers`, the total embers
reclaimed from dropped piles during that combat, and `collected_equipment`, the
equipment ids picked up during that combat. Its additive `missed_equipment` list
contains equipment ids that were still unclaimed at victory and were resolved
from the cleared room without entering inventory, ownership, discovery, or deck
state. It also records the combat-wide Umbra totals for tiles illuminated,
enemies revealed, movement interruptions against unseen bodies, and damage
received from attacks whose source was hidden when the attack began.

`equipment_equipped` fires when the Character screen or acquisition prompt equips
an owned item outside combat. Its payload records `slot`, `previous_equipment_id`,
`equipment_id`, the full `equipped_equipment` map, current
`equipment_inventory`, and rebuilt `deck_cards`. New records add `via`
(`prompt` or `character_screen`). Older records may omit it.

`equip_prompt` fires when the player closes an acquisition prompt by making a
choice. Its payload records `equipment_id`, `slot`, `replaced_equipment_id`
(the equipped piece displayed in the comparison), `source` (`fight`,
`umbra_reward`, `event`, `treasure`, or `scavenger`), and `choice` (`equip`
or `keep`). Empty-slot acquisitions and prompts abandoned by leaving the run
emit no event.

`magic_attuned` is a historical event; the Character panel no longer emits it.
All owned magic enters the compiled deck, with no slot cap. New `reward_choice`
records add `destination: "deck"` for card claims (empty for skips). Scavenger
`merchant_trade` records add `destination: "deck"` on magic purchases. Event
`map_event_resolved.outcomes` add `destination: "deck"` on direct card grants.
Existing events and keys remain readable under schema 1.

`magic_purged` fires after a confirmed removal has been saved. Its payload has
`card_id`, `source` (`scavenger` or `campfire`), `price` (Embers; zero at a
Campfire), `purge_index`, `held_embers_before`, `held_embers_after`, full
`attuned_magic_cards`, and rebuilt `deck_cards`. Selection, hover, cancellation,
invalid requests, and save failures emit no removal. A Scavenger purge costs
50 Embers plus 25 per prior paid Scavenger purge in this run. Campfire consumes
its single service choice and never advances the paid-price counter.

The additive save marker `magic_deck_save_version: 1` and
`magic_deck_migration` receipt record the old/new versions and number of reserve
copies moved. Draining the old inventory makes repeated loads idempotent.
Migrating a combat save changes the compiled deck for later encounters while
preserving that encounter's serialized hand/draw/discard/action boundary.

`item_picked_up` records a newly collected battlefield item, with `loot_id`,
`card_id`, `destination` (`hand`, `draw`, or `inventory`), and the resulting
`equipped_items` and `item_inventory`. Duplicate cards remain separate pickups.
Both live UI and the headless harness emit it. Direct hand acquisitions keep the
existing `card_drawn` event with `reason: item_pickup`; they do not remove a card
from the draw pile. Full-hand acquisitions go on top of draw and produce their
normal `card_drawn` only when actually drawn. Full-slot pickups produce no draw.
Combat snapshots now own item loadout transactions, so checkpoint replay and
reload copy the result rather than granting or consuming items a second time.

Item relics (overhaul U8, [item rules](item_relic_rules.md)) reuse these saved
transactions. Bandolier reports zero `card_plays_spent` and its actual extra
Time in existing card-play fields. Ledger keeps non-healing copies equipped
while sending them to the combat's burned pile; `item_card` and
`consume_on_play` remain authored card classifications, rather than assertions
that the played copy was permanently removed. Retort changes resolved action
values and stored Powder Keg damage in the existing snapshots/events. No new
event types or payload fields are introduced; forecasts emit no analytics.

`item_equipped` fires when the character overlay equips or stows an owned
consumable outside combat. Its payload records `action` (`equip` or `stow`),
`card_id`, `inventory_index`, `equipped_index`, full `equipped_items`,
`item_inventory`, and rebuilt `deck_cards`.

`merchant_trade` fires when a Scavenger transaction succeeds in a non-combat
merchant room. Its payload records `action` (`buy` or `sell`), `merchant_kind`
(`scavenger`), `item_kind` (`magic`, `equipment`, or `item`), `item_id`, ember `amount`,
`held_embers_before`, `held_embers_after`, the current `room`, and the updated
equipment, magic, item, reward-card, and deck state. Scavenger purchase and sale
receipts animate only after that committed event/save; presentation overlap,
reduced motion, or leaving the shop never repeats or defers the transaction.

Every dragon victory emits `combat_ended` and pauses in reward mode. Its
`reward_offered` uses `reward_kind: dragon_milestone` and additive `boss_id`,
`milestone_id`, `awarded_relic`, `next_descent`, `moltshards`, `healed_amount`, and
`ember_amount` fields. The amount includes actual room earnings plus the boss
bonus; health and Shards report the actual credited amounts. The first dragon
of a run awards one Shard; later gates report zero additional Shards.

Continue emits `reward_claimed` with `reward_kind: dragon_milestone`, the same
`milestone_id`, `boss_id`, `relic_id`, and `next_descent`. The claim receipt is
queued before the save that removes the milestone, using
`reward_claimed|<milestone_id>`. Intermediate gates retain the receipt in the
saved run until append and acknowledgment succeed. Final-boss settlement merges
it into the profile before clearing the run. Both recovery paths replay safely
without duplicating rewards, banking held Embers early, or losing an event in
the save/append gap. Intermediate Continue returns to room mode; Noctyrax's
Complete Ascent then records victory and `run_ended`.

Dragon `enemy_action_resolved` payloads include `boss_mechanic`,
`committed_direction`, `action_direction`, `declared_tiles`, and `resolved_tiles`
for the held fan, line, crescent, and fixed strike patterns. Movement paths and
interruption flags distinguish a denied charge from a missed swing. Noctyrax's
brazier changes share the resolved action stream, so refuge loss/restoration and
Eclipse damage can be compared with the player's actual lighting choices.

`defiance_triggered` records each spent extra-life charge from the committed
combat checkpoint. Its payload contains the lethal `cause`, actual
`lethal_hp_loss`, `restored_hp`, post-trigger `charges_after`, `capacity`, and
`combat_unit_scale`. It uses the stable key
`defiance_triggered|combat|<combat_id>|<revision>` and shares the durable
progression outbox and staged-revision checkpoint rules used by combat skill
events, so save/resume cannot duplicate or lose a trigger.

`run_ended` includes the canonical cumulative performance snapshot:

`run_seconds` is the nonnegative active run clock. Withdrawal, victory, and
defeat sample it once for the terminal checkpoint, Chronicle, recap, and
`run_ended` receipt.
`sections_total` describes the layout (4 for revision 9, 6 for older descents),
including when the run ends before reaching the final section.
`enemies_killed`, `damage_dealt`, and `damage_received`. Damage fields count
actual natural-unit HP removed after block and stoneskin, capped by remaining HP;
they do not count absorbed defense or overkill. Enemy alive-to-dead transitions
are the sole kill source. The same monotonic `run_stats` dictionary travels in
the committed run/combat snapshot, so save/resume and animation checkpoints
replace a snapshot rather than reapplying a delta.

## Local Personal Bests

The local progression profile stores `run_bests` plus the idempotent
`last_run_result`. Higher values are eligible for personal-best treatment for
enemies killed, damage dealt, depth, rooms cleared, and bosses defeated. Damage
received remains an informational result because celebrating a larger value
would be misleading.

The first observed value for each eligible field establishes its baseline and
does not show `NEW BEST`; there is no invented prior history. Later values show
`NEW BEST` only when they strictly exceed the stored value, never on a tie. A
stable run result id makes repeated recap refresh, terminal retry, replay hooks,
and process restart idempotent while preserving the original badge decision for
the just-finished run. The profile keeps the 32 most recently used completed
result records, including their original stats and badge fields; a non-adjacent
`A → B → replay A` returns A's original decision without changing the monotonic
bests, and refreshes A's recency in that bounded ledger.

On combat defeat, `RunEngine.finish_combat` settles the fatal fight's
`room_embers` into `held_embers` / `unbanked_embers` before discarding the combat
snapshot. Terminal loss processing therefore stores the HUD total in the
progression recovery marker's `amount` and presents that same amount in the
recap. The existing `run_ended.held_embers` field now includes those earnings when
emitted before terminal wallet clearing;
no event schema or append-only history changes. Last Door retreats retain their
existing settlement path.

Terminal persistence must record the result before profile save and before the
terminal snapshot is cleared. Any committed-boundary save path should pass its
supplied victory/defeat dictionary through
`_terminal_state_with_recorded_run_result`, then adopt the progression embedded
in the returned state before banking/loss processing and `save_data`. Do not
rely only on later `_process_victory_carry` or `_process_defeat_loss` refresh
hooks: a save implementation may set those processed flags during committed
terminal finalization and legitimately bypass the UI-time hooks.

Victory settlement resolves the carried amount from the incoming terminal
snapshot before recording its result. Positive held Embers are authoritative;
when held Embers are already cleared, retain the embedded profile's banked
amount. Canonical victories always include the final boss's Ember award, so
this zero-held case represents a settled snapshot. Later UI refresh, Grimoire
persistence, and terminal retry must preserve that bank and the original recap
amount without adding it again. This does not add or repeat analytics events.

`progression_level_up` fires when Draw Strength commits at an Ember Hearth
(the internal room type remains `campfire`) or at the opening Emaciated Man.
Its `source` distinguishes `campfire` and `emaciated_man`; `transaction_id`
identifies the durable wallet receipt. Its
payload records `level_before`, `level_after`, the unchanged post-purchase
`skill_ids`, `unspent_skill_points_before`,
`unspent_skill_points_after`, ember `cost`, `held_embers_after`, and
`room`. It grants one bankable point and never implies a skill choice. The
shared event context records the resulting Defiance capacity and remaining
charges; a milestone level adds exactly the capacity delta to the active run.

Ember Hearth presentation plays after the existing commit boundaries. Rebuilding
choices, highlighting them, or playing a result does not emit a second level-up
or alter run events. Linger and Embrace retain their existing persistence and
analytics contracts; `campfire_linger` and the room type remain stable.

`progression_skill_learned` fires after one legal rank is saved from the
persistent tree. Its payload records `skill_id`, the new `rank`, the complete post-learn
`skill_ids`, `unspent_skill_points_before`,
`unspent_skill_points_after`, and `room`.

`progression_skill_reset` fires only after the whole-tree confirmation is
accepted and saved. Its payload records `skill_ids_before`, the empty
`skill_ids_after`, `skill_points_refunded` (the sum of the cleared ranks),
`unspent_skill_points_after`, `moltshards_before`,
`moltshards_after`, and `room`. Opening or canceling the confirmation emits
no reset event and spends no resource.

`progression_moltshard_gained` records a resource usable for a skill reset or an
opening Ember exchange. Its payload
contains `amount`, `source`, `moltshards_before`, and
`moltshards_after`. The first boss victory of a run uses
`source: "first_boss_victory"`; later boss victories in that run produce no
award event, and repeated resolution of the same award must not emit another
event. The award and a profile-owned analytics outbox entry are persisted
together before JSONL append. Its stable idempotency key is
`progression_moltshard_gained|<run-id>:first_boss_moltshard`. Runs that record
the new award scheme at creation use their saved unique analytics run ID.
Checkpoints without the scheme record keep their `run:N:seed:S` award keys
even when they have a saved random analytics ID. The outbox
entry is acknowledged only after append succeeds; loading a profile or saved
run retries pending entries, and append-before-ack replay is a no-op rather than
a duplicate. Analytics acknowledgement must never copy held run Embers into the
banked profile. A live run supplies its award ledger and gain entries to the
profile writer in memory. A gain enters the profile outbox alongside its award
ID and credit. Replay requires a durable profile ID and a committed gain
entry. After append, the durable JSONL row can confirm replay when the outbox
entry has already been acknowledged.

`progression_moltshard_exchange` records a committed opening trade. It includes
`source: emaciated_man`, `transaction_id`, `moltshards_before`,
`moltshards_after`, `embers_gained`, and `held_embers_after`. One Shard grants 250
held Embers. Wallet transactions save their receipt and analytics outbox in the
profile first; the run then applies the latest receipt once. A wallet commit
applies the live run's pending first-dragon award before deriving the wallet
transaction. Outbox events whose context already identifies natural
combat units (`combat_unit_scale: 1`) keep those units on older profile schemas.
A crash between
those saves recovers the exact credit/debit, without replacing subsequent run
earnings. Level-up and exchange context describe the resulting run, including
post-transaction progression, Shards, and Defiance, without stale combat state.
Acknowledgment clears the active and embedded-run outboxes together, and a
second run checkpoint saves that result before UI refresh. A failed profile
acknowledgment retains the entry; replay deduplicates its transaction key.

`skill_triggered` retains historical activation receipts. The skl-01 dials
apply continuously and emit no trigger events. Its payload contains `skill_id`, `activation`, `trigger_revision`,
`trigger_scope`, `turn`, and `message`. `trigger_scope` distinguishes combat
and run event streams. Revisions are monotonic within their stream.

The run stream uses its revisioned event list as a durable outbox. The run state
containing a new trigger is committed before JSONL append; the logged-revision
cursor advances only after append succeeds and is then committed separately.
Each run trigger uses the stable key
`skill_triggered|run|<run_id>|<revision>|<skill_id>`.

Legacy combat activations are copied into the shared `progression_analytics_outbox`
carried by profile and run progression. The combat snapshot advances
`combat_skill_event_revision_staged` in the same checkpoint as those outbox
entries; this cursor means staged, not appended or acknowledged. That gameplay
checkpoint is persisted before JSONL append. Each combat trigger uses the stable
key `skill_triggered|combat|<combat_id>|<revision>|<skill_id>`. The outbox entry
is acknowledged only after append succeeds, and that acknowledgement is
persisted separately. Loading a profile or saved run retries pending entries; a
crash after append but before acknowledgement replays the stable key as an
idempotent no-op rather than producing a duplicate.

Existing gameplay checkpoints, including card and movement, stage ranked
combat records in the run-only `ranked_combat_skill_receipts` array and advance
`ranked_skill_event_revision_staged` in the combat analytics snapshot.
Turn-end, combat-end, Save & Quit, and Continue deliver durable receipts using
the same stable combat key. New Run delivers any pending receipts in the old
checkpoint before installing the new run. If backup promotion discards a live
file, it first carries any ranked records the backup and ledger do not own
into the profile. A failed carry leaves the live file in place. Title recovery
replays ranked receipts from a
stale checkpoint along with its combat wins. When terminal settlement writes
the profile first, that existing profile write also carries pending ranked
receipts for recovery if the terminal run-file write is interrupted.
The ranked path adds zero profile or checkpoint writes of its own. An
eligible checkpoint prunes ranked records already in the log.

Ordinary combat HUD refreshes schedule the legacy three-stage protocol after a rendered
frame instead of stacking its writes inside card completion. The stages share a
single coalescing main-thread queue with player-turn warming. New actions pause
and restart it against current authoritative state; explicit checkpoints flush
it, and lifecycle/namespace changes invalidate stale requests. The queue drops
its receipt observer when the scene leaves. The checkpoint writer still owns
any submitted transaction. Per-action
completion no longer promises that analytics reconciliation is already durable.
Unfinished work may be lost or replayed after interruption, as authorized by the
performance contract; accepted jobs are never reported as successful appends.
Stable keys, local append-only JSONL, acknowledgment-on-success, terminal rewards
and the banked/held-Ember separation remain unchanged. See
[save persistence](save_persistence.md#ordinary-combat-analytics-scheduling).

Nonterminal HUD refreshes also defer run-stream reconciliation until after a
rendered frame. A separate coalescing queue runs the complete existing
outbox-save, append, cursor-save protocol synchronously in one later slice;
there is no yield between those three operations. It reads current authoritative
events, waits for held presentation to release, and cancels on lifecycle or
storage changes. A successful same-run checkpoint after the final HUD refresh
keeps its pending request alive, including reward-reveal completion.

Each unchanged pending trigger retains an owned copy of its first HUD context
and payload turn, so an immediate following action cannot reattribute it to a
new room, HP, or turn. This presentation-time cache is not a save-schema change;
loading uses the existing saved-state replay context. Explicit Save & Quit and
window close synchronously flush the live stream before saving the held/current
checkpoint. A newer held trigger that is not yet in the live display remains in
that durable checkpoint for replay, preserving the existing held-state rule.


Priming and effect realization do not create a second activation event.
Realized card, damage, defense, movement, and resource outcomes remain in their
existing events rather than being converted into a guessed skill score.

For Rehearsed Escape, Makeshift Tool, and Carry the Guard, pre-arming is intent
rather than a realized activation. Their single `skill_triggered` event is
recorded when the qualifying card is redirected to discard or the remaining
block is converted at activation end, which is also when the once-per-combat
charge is spent.

Persistent passives also record only realized benefits. Open Arsenal emits a
run-scoped activation after a successful non-trinket equip into the trinket
slot, never while validating a drag or repeating a no-op equip. Prismatic
Instinct and Confluence emit one combat-scoped activation only after a legal
placement or relocation actually changes the board. Cancelling aiming and
idempotent placement do not spend or record an activation.

## Surface Rules v4

New records carry top-level `rules_version` and `surface_revision`. The JSONL
schema remains append-only; old logs keep their original intensity/Poison/Burn
fields, and readers must group mechanics comparisons by rules version. New
construction omits retired intensity fields rather than emitting a zero meter.

Combat state holds a monotonic `surface_event_sequence` and bounded recent
`surface_events` for previews and presentation. Analytics flushes unseen events
at resolved action/start boundaries, using combat ID plus event sequence for
idempotency. A boundary derives its common context once and synchronously appends
its ordered unseen tail in one JSONL batch. The in-memory cursor advances only
after the batch flush succeeds; stable event keys make partial-append retries
and restart replay idempotent. Preview copies never append gameplay analytics. Records include
creation, replacement, removal reason, source actor/card/relic, tile and layer;
Fire entry/start contact; successful Freeze and consumed Ice; actor death source;
and the native Chain route alongside connected-component side hits. A direct
hit, conduction hit, passive hazard, trap and secondary relic pulse remain
separate sources. Actors hit by multiple occupied tiles or overlapping branches
appear once in the damage set. Consumption records show the actual removed
surface, including Fire used as a conductor under Stormcoal Crucible.
`trap_triggered` retains `tile`, `element`, `wake_tiles` (four cardinal neighbors)
and `damage`, and adds `center_surface`: normalized `fire`, `ice`, `electrified`
or `rubble` placed on the center, or `""` for Air or a center rejected by the
ordinary placement rule. Center and neighbor ground share the existing
`surface_created` / `surface_replaced` events and source
`{"actor_kind": "trap", "tile": center}`. Damage resolves before placement;
placing ground does not immediately contact its occupants. Disarming prevents
the hit while retaining placement. There is no new save state or schema version.
The additive `rubble_underlay` on `surface_removed` records whether Rubble
coexisted at the instant of removal, after any earlier terrain payment in the
same action. Layered-consumption rewards use this event-time fact rather than
the action's initial board snapshot.

Card-caused displacement can cause a hazard kill, but passive activation-start
Fire cannot inherit a stale card instance or bank a future card play. Preserve
placement owner separately from the immediate damage cause. Simultaneous blast
deaths retain their individual source records before final outcome selection.

## AWS-Friendly Expectations

If this gets uploaded later, keep the event contract compatible with object storage and batch processing:

- prefer additive schema changes over renaming existing keys
- keep top-level fields flat and stable
- avoid Godot-native object serialization in payloads
- continue converting vectors to `{x, y}` dictionaries
- keep per-event payloads self-contained enough for Athena or Spark jobs

## Maintenance

Update analytics instrumentation when changes affect:

- reward offering or reward selection flow
- equipment ownership, drops, equip rules, or deck compilation
- consumable item ownership, equip rules, use-on-play consumption, or deck compilation
- ember carry, loss, extraction, or campfire level-up flow
- skill learning, whole-tree reset, Moltshard awards, or skill activation
- draw rules, opening hand, reshuffle, or fatigue
- combat-unit migrations or Defiance capacity, restoration, spending, or
  persistence
- card play targeting or independent player movement rules
- surface production, replacement, consumption, contact timing, conduction,
  enemy use, trap wakes, or room-start rules
- Umbra stage progression, visibility, hidden-enemy information, or Radiance
  actions
- card actions that create, remove, or redirect combat actors
- combat outcome flow
- status timing or turn sequencing
- any fields used by the balance heuristic or future card-performance dashboards

### Surface rules v5

New surface events carry rules_version 5. `surface_conducted` records each
unique conductor tile used by an attack, with its surface, tile, route reason
(`chain` or `conduction`) and attack source. It does not imply removal.
Ordinary Electrified persists. Stormcoal Fire conducts hero Lightning card hits
and emits `surface_removed` when those hits spend Fire.
Existing sequence-based append-only event deduplication applies unchanged.
Historical v4 events and source metadata are preserved when a save upgrades.

A validated independent movement request now includes `resolved: true` in
`last_player_movement`. A request can resolve without a step when an unseen actor interrupts travel. Commit that state; do
not infer non-resolution from zero distance. These zero-spend requests emit
`player_movement_interrupted`; successful movement still emits `player_moved`.
Both include the requested target, actual endpoint and movement expenditure.
When the resolved walk reaches an Umbra bump, the event also includes
`blocked_tile` (the hidden enemy's occupied tile, in the existing tile format)
and `steps_reached` (the number of steps actually taken before contact, including
zero). A step counts once even when its Movement cost differs. Ordinary moves
and historical records omit these fields. The existing
`umbra_movement_interruptions` counter continues to count interruptions from
the hidden-body stop rule. Vaulting Sigil's occupied-landing fallback can report
a bump without incrementing that counter.

### Boss section map v1

New section-map runs persist an ordered `map_events` outbox and
`map_event_revision`. Both the live game and headless console append these events
after the corresponding save succeeds. The stable key
`section_map|<run_result_id>|<revision>` prevents replay after reopening a save
from duplicating events. Existing JSONL storage and vector normalization apply.

| Event | Payload |
| --- | --- |
| `section_entered` | Section index, boss id, remaining Scout uses, and active `run_seconds` sampled at entry; additive `entry: auto_transition` after dragon-reward CONTINUE or `entry: resume_transition` when loading a claimed, cleared boss room |
| `route_revealed` | Source (`proximity`), section index, newly identified rooms |
| `map_scout_used` | Section, `scope: mystery` when scouting a revision-4 mystery, otherwise `scope: room` (older layouts and ordinary Section VI unknown rooms), selected `target`, exactly one revealed room, newly `outlined_rooms`, uses remaining; `branch` retained as a legacy alias for the selected coordinate |
| `route_choice_committed` | Section, origin, destination, known room ids, known room metadata (type, element, step, landmark), remaining Scout uses |
| `mystery_resolved` | Revision 4 only: `room`, resolved `type`; emitted once on entry, never by Scout |
| `map_event_resolved` | Room, legacy `choice`, Embers delta, newly revealed rooms; additive `event_id`, `choice_id`, concrete ordered `outcomes` |
| `omen_gained` | `id`, `fights` (new or refreshed duration) |
| `omen_expired` | `id` |

The automatic section transition annotates only the newly staged
`section_entered` receipt before saving the destination threshold. A skip uses
the same arrival and emits no extra event. Loading the cleared boss room
replays presentation without regranting rewards; loading an already entered
threshold emits no second section entry. Existing revision keys, save-before-
append ordering, and append-only JSONL history remain unchanged.
An entry-save failure returns to the post-claim dragon reward screen and emits
no `section_entered` event. An older saved journal may lack the entry clock.
CONTINUE retries presentation without staging a
second `reward_claimed` receipt. A quit/resume retry uses `resume_transition` on
its eventual successful entry.
Older cleared-boss saves migrate their already-claimed presentation summary
before descent. Matching local `reward_offered` records retain historical reward
identities and totals when available. The reconstructed reward screen shows the
known dragon and recorded relic only; it omits both payout/Moltshard rows,
including when those historical totals remain in the local event. Existing
complete reward summaries retain their usual rows. This migration neither
replays a grant/claim nor rewrites
the append-only event history; destination entry still uses the same saved
`resume_transition` receipt.

Authored event choices commit their result page and effects with the saved
`map_event_resolved` receipt. Concrete outcomes include actual resource deltas,
selected asset ids, from/to transformations, revealed rooms, card offers and
omen durations; empty resource pools identify their Ember substitution.
Continue, previews and repeated choices emit no second resolution. Omen gains
and expirations share this ordered outbox, including combat completion on escape,
Last Door retreat, Guardian and boss encounters. Existing reward-choice analytics
also records event card claims/skips through the ordinary chooser; event Skip
heals zero. See [events.md](events.md) for schema and save compatibility.

Room selection records what the player could know at commitment, before moving
and revealing the next horizon. Invalid/empty Scout and repeated event requests
emit nothing. Physical Reach the Exit destinations are committed by the existing
combat outcome and reward flow; the route event is emitted when that saved
transition enters its destination. Opening/closing the map and browsing history
are presentation actions, not room visits or reward choices. Direct room
activation uses the same saved route-commit boundary as the former confirmation
button, after its brief visual acknowledgement. Starting or cancelling that
acknowledgement emits nothing, and repeated input cannot schedule duplicate
commits. Hover/focus previews and entering or cancelling Scout targeting emit
nothing; `map_scout_used` is emitted only after a valid unknown-room reveal is
saved. The additive scope/target/outlined-room fields distinguish this behavior
from older saved branch reveals; no historical events are rewritten. Revealing
neighbor outlines does not grant their identities or record a route choice.
Showing a physical exit on the board remains an inspection action.

### Graftwright inheritance

`equipment_grafted` uses the saved section-map outbox and its existing stable
revision key. Its payload contains `recipient`, `donor`, native equipment `slot`,
`room`, `recipient_equipped`, `card_id`, `replaced_card_id`, zero-based `index`,
original donor `source`, and `before_cards`/`after_cards`. Exactly one event is
staged for a successful transaction. Previewing, cancelling, invalid requests,
and replaying a used encounter emit no additional graft event. The live scene
persists before the ritual; the console flushes after saving its session.

Run-start, combat-start, equipment-equip, and merchant-trade payloads also include
additive `equipment_grafts` snapshots. Compiled deck and card-play events continue
to use effective cards. No card effects or historical JSONL records are rewritten.
See [graftwright.md](graftwright.md) for the run-only state model and limits.

## Guardian encounters and trophies

Guardian encounters retain `kill_leader` as the objective identifier. Common
context now adds `room_type`, `guardian_id`, `boss_id`, and the resolved
`objective_name`; presentation uses “Defeat” and named characters. Group ordinary
fights, guardians and dragons by `room_type` when comparing encounter outcomes.

A guardian victory records `reward_offered` with `reward_kind: guardian_trophy`
and `offered_relics`. Claiming the exclusive trophy records `reward_choice` with
`choice: claim`, `relic_id` and `guardian_id` after the saved claim boundary.
Room completion and ownership prevent duplicate awards on replay.

For ordinary, Guardian, and dragon victories, `combat_ended` and
`reward_offered` record `awarded_equipment` as the IDs granted automatically
at victory. This includes the first-Umbra Cracked Lantern. `combat_ended`
also includes those IDs in `collected_equipment` alongside battlefield
collections. The pending reward carries the award IDs across saves. The run's
permanent receipt prevents another Lantern award after sale or destruction.

Treasure chest opening and relic delivery are presentation-only. Relic ownership,
the saved `relic_claimed` boundary, and the existing guardian `reward_choice`
event still commit synchronously before visual delivery. The chest reveal and
the delayed map presentation add no reward or outcome events; the map opens
after the beam, its staggered motes, and the destination settlement complete.

Guardian `enemy_action_resolved` records add `guardian_mechanic`, `declared_tiles`
and `resolved_tiles`; broken cover can shrink a previously declared quake or
blocked lane. They also add `interrupted`; interrupted Guardian status steps
remain in this event stream instead of disappearing with their cancelled attack.
Conduction resolution tiles include the entire affected network. Authored Guardian
summons use the same Guardian helper event on every successful return. Helper creation, brazier outages/restoration, outcrop creation
and Illusion relocation use the existing append-only `surface_event` stream and
its combat/sequence idempotency keys. Illusion movement consumes shared Move but is not counted as `player_moved`.
Its payload records Illusion id/path, movement spent, and source relic.
The gauntlet no longer emits cover commands. Shared `terrain_created` outcomes
record `terrain_id`, `terrain_kind`, `tile`, `health`, `element` and normal
card/enemy `source` metadata. Historical command records remain readable.
Ground-targeted cards retain the ordinary card-play event and selected tile;
empty attacks produce no synthetic victim or defeat records.
Intent focus and elemental feedback are presentation only and emit no combat actions.
Native Chain trace hits add `enemy_hop`, unmodified `base_damage`, and
`chain_bonus_damage`; connected conduction side hits never receive hop credit.
Preview copies do not append analytics. No changes to historical JSONL are required.

Guardian light restoration surface events retain `guardian_light_restored` and add `tiles` (only newly relit braziers) plus `trigger_intent` (`last_procession`). The matching intent refresh carries the completed Guardian board snapshot so restoration and departed Shades are presented at the actual boundary. Input recovered from a non-tutorial save does not emit tutorial milestone events.

### Dragon feedback events

The existing append-only `surface_event` stream includes additive
`crystal_mantle_broken` records with enemy `id`, `tile`, `prevented_damage`,
`layers_remaining` and causal `source`; `dragon_light_restored` with `brazier_id`,
`tile`, `trigger: player_arrival` and player source; and `enemy_summon_scheduled`
with enemy `id`, `enemy_type`, `activation_time` and `reaction_window: true`.
These use the ordinary sequence cursor and preview-copy exclusion. They allow
layer negation, player recovery of Light and summon reaction time to be inspected
without attributing blocked damage as health loss or replaying UI animations.

### Dragon reward presentation and awakening service

Dragon Continue still commits the existing `reward_claimed` outbox receipt before
relic delivery, HUD settlement, or the map transition. These presentation phases
do not emit additional acquisition/claim events. The Emaciated Man's one-time
awakening dialogue and separate Awaken Power entry do not spend resources; the
existing profile-first `progression_moltshard_exchange` and
`progression_level_up` events remain the only wallet mutation records.


### Dragon trophy Time and ranged relay events

The existing append-only `surface_event` stream now admits
`relic_time_reserve`: `relic_id`, `card_id`, `gained`, `spent`, `remaining`,
`card_time_paid` and player/relic `source`. This records only actual changes to
the stored Time balance at the card completion boundary. A free Borrowed Time
card does not consume the reserve. The ordinary card-play event still records
the actual paid Time; no synthetic play is emitted.

`relic_ranged_relay` records `relic_id`, `from`, `relay`, `target`, normal `range`,
and the original card `source`. A direct shot emits no relay event. This event
describes range extension only; ordinary hit, defeat, and surface-conduction
events retain their own damage and causal source. Both records use the existing
combat sequence/idempotency cursor, with no analytics emitted by forecast copies
or by presentation. Historical JSONL remains readable.

Dragon pressure uses additive surface events: `dragon_status_consumed` records
the enemy, consumed status, amount and source after Shatterstorm.
`dragon_spire_pulse` records `tiles`, `radius`, `consumed` and causal `source` for
persistent Claw/Breath pulses and consuming Faultline. `dragon_field_replaced`
records `surface`, removed `tiles` and dragon `source` when a new owned field retires
its predecessor. Individual removals retain their ordinary `surface_removed`
records with reason `dragon_field_replaced`; player/helper replacements remain.
`replaced_trail` identifies retiring owned Ice. New Overload retains charge; only
legacy saved consuming Overload emits removal reason `overload`. Night Coil emits
`dragon_light_snuffed` before Eclipse. Existing damage/surface/initiative events
continue through local append-only JSONL. Forecast and presentation do not append
separate analytics.

Worldroot automatic origin selection is part of the same card commit: the chosen Rubble origin is consumed by the ordinary surface event path. It does not add an origin-pick event or a second card play. Cancelling a drag revokes commit input before snapback animation, so a concurrent release emits no card-play event.

### Wave-4 family B (area forces, Swap, self flags, Cleanse, Petrify, Mantle)

`card_played` gains additive fields, identical in RunScene and
`tools/headless_playtest.gd` (`ManeuverRules.analytics_fields(before, resolved)`):
`self_flags_gained` (flag ids newly active: `ice_skate`, `no_move`, `anchored`,
`fire_immune_turn`), `statuses_cleansed` (player statuses removed),
`mantle_gained` (Crystal Mantle layers added), `petrified_enemy_ids`,
`swapped_with` (`enemy`, `illusion` or null) and `force_area_displaced` (enemies
an area force moved). The append-only `surface_event` stream adds `force_area`
(`center`, `radius`, `force`, `amount`, `expose`, `consumed`, per-enemy `from`/`to`),
`swap` (`from`, `to`, `other_kind`, `other_key`), `petrified` (`enemy_id`,
`block`, `source`; relic-spread Petrify identifies `source.relic_id` with
`source_kind: relic`; `block` is 5 for a newly Petrified enemy and 0 for
reapplication while already Petrified), `statuses_cleansed`
(`statuses`), `mantle_gained` (`amount`, `layers`),
and `crystal_mantle_broken` with `actor_kind: player`. Area-force and Squall
collisions use the existing `force_collision` event. Existing fields keep their
meaning.

### Wave-3 card keywords (Retaliate, Quicken, next attack, Rites)

`card_played` gains three additive fields, identical in RunScene and
`tools/headless_playtest.gd` (`TempoRules.analytics_fields` on the committed state):
`quicken_spent` (int, Time removed from this card by pending Quicken; Rite discounts are
not counted), `next_attack_bonus_used` (`{action_type, damage, chain, pierce, sources}`
for the buffs this card's attack spent, else null; a zero-damage push/pull never spends
them, so `action_type` names the damaging hit) and `rite_started` (the card id when
the card began a combat-scoped Rite, else null). Existing fields keep their meaning;
the `turn_time_spent_*` delta reports the actual discounted Time;
`card_time` retains the printed/effective-card value.

Retaliate uses the existing append-only `surface_event` stream. `retaliate_triggered`
records `enemy_id`, `actor_key`, `attack_type`, `damage` (total Retaliate including Rite
thorns), `thorns`, `hp_loss`, `block_loss`, `stoneskin_loss`, `shock`, `push`,
`from`/`to` tiles, `killed`, `attacker_before`, `sources` and a player `source`
(`source_kind: "retaliate"`, `player_card: false`). Kills keep their ordinary
`actor_death` record with that source; no card play is granted. The presentation step
that animates it also appears as an `enemy_status_tick` with `label: "Retaliate"`,
`trigger: "retaliate"`, `action_type: "retaliate"` (kind `status_damage`, or `status`
when only riders applied); analysis should prefer the surface event.
Reflect (pla-01) adds `reflect_bounced` to the same stream, once per reflecting unit per attack:
`enemy_id` (the Reflect unit), `attacker_kind`, `attacker_id`, `damage` (the
damage the attack would deal to the Mirror before defense), realized `hp_loss`, `block_loss`
and `stoneskin_loss` on the attacker, and a `source` naming the Reflect unit
(`source_kind: "direct_attack"`, `player_card: false`). Player `hp_loss` records
the loss before lethal recovery. `net_hp_loss` records the Health lost after
that hit's recovery for preview display. The optional `defiance_spent` counts charges
consumed by the returned hit. Player returns also record `lethal` after any recovery.
For Mirror Triptych, the attacker is the echoing illusion and `damage` is the
echo's halved damage. Any illusion retaliation follows in its own event. `rite_surface_pulse` records Rite turn-start pulses (`surface`, `element`,
`damage`, `enemy_ids`, `relic_id`). Rite effects otherwise reuse relic events and flags,
keyed by `relic_id` `rite:<card_id>:<n>`.

### Wave-4 surface family (spec/card_mechanics_surfaces.md)

Push actions carrying a surface (currently Rooted Kick) emit their ordinary
`surface_created` record at the target's final tile, after displacement and any
Collision. A target killed before moving leaves the surface at its occupied
tile. Existing forced-movement/Collision records precede surface placement;
`card_played` surface snapshots and the append-only surface stream observe the
same resolved location. No event type or payload field changes.

No new event types and no `card_played` field changes. The existing append-only
`surface_event` stream gains these kinds: `meteor_marked` (`tiles`, `damage`, `surface`,
player card `source`), `meteor_impact` at the next player turn start (`tiles`, `damage`,
`element`, `surface`, `victims` actor keys, `losses` per actor, `source` with
`source_kind: "meteor_marks"`, `player_card: true`), `surface_converted` (`surface`,
`from_surface`, `tiles`, `enemy_ids`, `damage`), `surface_discharge` (`tiles` network, `area`,
`enemy_ids`, `damage`), `selector_strike` (`selector`, `enemy_ids`, `damage`, `element`),
`attack_consumed_surface` (`surface`, `tiles`, `bonus_damage`), `card_result_reward`
(`when`: froze|killed, `enemy_id`, `rewards`) and `frozen_splash` (`target_id`,
`enemy_ids`, `damage`, `tiles`). Placed, replaced and removed surfaces keep their ordinary
`surface_created`/`surface_replaced`/`surface_removed` records (removal reasons `consume`,
`discharge`, `detonate`). A Meteorfall landing also animates as an enemy-phase
`status_damage` step with `trigger: "meteor_marks"`; analysis should prefer the surface event.

Frost Circuit's `surface_converted.from_surface` records the prior elemental
surface of the chosen tile, with an empty string for no elemental surface.
For Stoke, `selector_strike.damage` is the base hit. `bonus_enemy_ids` and
`bonus_damage` record the selected enemies that receive the Fire bonus and the
damage added to each hit. Grounding's baseline Stoneskin changes the player
snapshot even when there are zero removal events.

### Wave-4 illusion and terrain cards

New action types (`illusion_swap`, `destroy_illusion`, `burst_terrain`) and the new
`illusion`/`outcrop` fields appear unchanged in `card_played` action lists; there are no new
payload fields. Outcomes use the existing append-only `surface_event` stream
(spec/card_mechanics_illusions_terrain.md):

- `illusion_retort` — `trait` (`on_damaged` | `reflect`), `enemy_id`, `actor_key`,
  `illusion_id`, `illusion_key`, `illusion_tile`, `source_name`, `damage`, `element`,
  `shock`, `hp_loss`, `block_loss`, `stoneskin_loss`, `killed`, `attacker_before` and a
  player `source` (`source_kind: "illusion_retort"`, `player_card: false`). Kills keep their
  ordinary `actor_death` with that source. The animating step also appears as an
  `enemy_status_tick` with `trigger`/`action_type: "illusion_retort"`.
- `illusion_ranged_origin` — `illusion_id`, `from` (the illusion tile), `target`: a ranged
  attack fired from a Doppelganger.
- `illusion_swapped` — `illusion_id`, `illusion_key`, `from`, `to`, `block_transferred`.
- `illusion_shattered` — `illusion_id`, `tile`, `tiles` (blast tiles); the illusion's own
  `actor_death` precedes it. `tiles` is the Burst cross and the Burst follows as `detonate`.
- `terrain_shattered` — `tile`, `tiles`, `terrain_id`, `terrain_kind` (Rockburst/Worldbreak);
  `tiles` is the Burst cross, and the Burst's hits follow as a `detonate` record.
- `powder_keg_burst` — `tile`, `tiles`, `damage`, `terrain_id`, `owner_kind`, `actor_keys`
  and the triggering `source` with `source_kind: "powder_keg_burst"` (`causal_owner: player`
  for a hero keg). Chained kegs record one event each.
- `worldspine_pulse` — one event per acting Worldspine Rite. `tiles` contains the
  player-raised Outcrops adjacent to its victims, `enemy_ids` and `damage_by_enemy`
  list the once-per-enemy hits and their actual combined Health, Block, and
  Stoneskin losses, including Flying enemies. Player `source` carries `element: "earth"`,
  `source_kind: "worldspine_pulse"`, `player_card: false` and the Rite instance's
  `relic_id`.

### Burst merge (pla-04)

One verb, one shape (spec/card_mechanics_surfaces.md "Burst"): every Burst hits the source tile and its four orthogonal neighbors. No event type is renamed or added; the old kinds stay readable and gain
additive fields:

- `surface_event` kinds `detonate` (card and enemy Bursts, including Discharge, Rockburst,
  Worldbreak, Shattered Reflection and Crownfire), `powder_keg_burst`, `surface_discharge`,
  `terrain_shattered` and `illusion_shattered` add `burst: true`. Faultline also adds
  these fields to its existing `dragon_spire_pulse` kind. `detonate`, `powder_keg_burst`
  and Faultline carry `burst_shape: "cross"`, `burst_sources` (source tiles),
  `burst_tiles` (the union of their crosses, equal to `tiles`), `burst_damage` and
  `spares_player`. Their `actor_keys` record victims that lost Health, Block or Stoneskin
  to the Burst itself. Historical Burst records can have `burst_shape: "square3"` or omit these fields.
- `detonate.surface` is the fuel (`fire`, `ice`, `rubble`, `electrified`) or empty for a
  terrain/illusion Burst; `consumed` lists the ground actually destroyed. If a card
  or enemy Burst hits the hero, `player_losses` records `hp_loss` before recovery,
  `net_hp_loss` after recovery, `block_loss`, `stoneskin_loss`, `defiance_spent`
  and `lethal` for the Burst hit.
- The damage context copied into `actor_death.source` and `surface_removed.source` adds
  `burst: true` for card Bursts, kegs and the enemies' death Burst. Ground a player Burst
  destroys always carries `burst: true` on its `surface_removed.source` (Black Sun Dial
  counts it like an Expend; `damage_added` records the grant as before). Removal reasons stay
  `detonate` (card Bursts) and `discharge` is no longer written (Discharge removes its network
  with reason `detonate`).
- Relic removals keep `removal_relic_id` and derive `surface_consume` from the
  removing effect. Changing a relic description leaves both fields intact.
- `card_played` action lists carry the migrated actions unchanged in shape; new optional
  action fields are `sources: "hits"`, `after_attack`, `fuel_optional`, `any_tile` and
  `leave_surface` on `burst_terrain`. Expend-with-damage (`consume.bonus_damage`) and
  `frozen_splash` no longer appear in production card plays; `attack_consumed_surface` and
  `frozen_splash` events stop for those cards.

### Ice, Freeze, Chilled and Petrify merge (pla-06)

Freeze, Chilled and Petrify are cut: no rule, card, enemy or relic applies them, so they stop
appearing in new records. Old records stay readable; no event type is renamed, removed or added.

- Ice ground applies the existing Expose status on entry, placement of a unit, and turn
  start. When the value increases, a `surface_event` of kind `status_applied` records
  `surface: "ice"`, `status: "expose"`, `amount` (2), `expose_before`, and `trigger`
  (`entry` or `start`). Records with `status: "chilled"` predate pla-06.
- `status_applied` with `status: "freeze"` (and its `consumed_ice`) is no longer written; an
  Ice hit never removes the Ice under its target any more.
- When one of your Ice cards Staggers an enemy, a `status_applied` record is written with
  `status: "stagger"`, `element: "ice"`, `amount` (the delay actually added after dragon
  halving and the target's per-turn cap), the enemy `id`/`actor_key`/`tile` and the card
  `source`. An attack against an enemy on Ice also records `impact_tiles` and
  `impact_ice_tiles` from before displacement. Shatterglass Prism and Rimecatcher
  Vial read that contact. The card play's `stagger_applied` summary counts the delay.
  Each unit that takes turns has one 6 Time allowance across all sources,
  including card and enemy hits, battlefield beats, relics and skills. The
  next queued turn carries the total spent and reflects only the applied delay.
- `card_played` keeps its `enemy_status_applied` and `player_status_applied` keys for
  compatibility; `chilled` and `freeze` are always 0 from pla-06 on. Expose from Ice entered
  during the play counts in `expose`.
- `card_result_reward.when` is `on_ice` (the target stood on Ice when hit) where it was
  `froze`; `killed` is unchanged.
- Petrify: the `petrified` surface event and the `petrified_enemy_ids` summary stop for new
  plays (the Petrify card is `type: "stagger"`, counted by `stagger_applied`).
- `player_turn_ended.end_reason` `frozen` and the enemy no-action reasons `frozen` and
  `petrified` no longer occur for new combats.
- Breaking Wheel's Ice collision now adds Stagger 6 (inside `stagger_applied`) instead of a
  Freeze event.

Player-raised kegs and Outcrops use `terrain_created` with `terrain_kind`
`powder_keg` / `crag_outcrop`. Older recorded fights may contain `worldspine`
terrain and pulses without a Rite instance ID.

### Surface and movement relics (relic pool overhaul U7)

The existing append-only `surface_event` stream gains a `source` dictionary on
`surface_removed`, copied from the active damage context. This distinguishes
hero consumption from enemy or trap consumption for Expend relics;
replacement and transport do not count as spending ground. Placement and death
spreads continue to use the ordinary surface-created/replaced events.

Black Sun Dial retains the existing `surface_event` / `surface_removed` trigger
records (there was no separate Dial trigger event on the pt13-01 base). Player
removals whose source is tagged `surface_consume: true` gain additive
`damage_added`: 3 per tile, or 0 when the pending next-attack bonus is already
capped at 9. The tag comes from the removing card/relic's Expend wording or
keyword panel, independently of the removal reason. Relic-driven removals add
`source.removal_relic_id`, overriding the triggering card's Expend tag with the
removing relic's identity. Original source fields, sequence and removal reason
are preserved; the commit flush remains local-first and append-only. Untagged
sources grant nothing, including ordinary detonation and clearing. Its bonus
uses ordinary next-attack preview and `next_attack_bonus_used` reporting.

Trap sources retain additive `causal_source_kind: trap` through nested collisions
and relic removals even when their current `source_kind` becomes
`force_collision`. Both direct and trap-caused removals are excluded from Dial
fuel. Collection runs after ordinary actions and after each shared echo resolver
(for preview, animation and commit). The combat state's
`relic_dial_surface_sequence` cursor prevents overlapping collectors, repeated
previews or resumed states from crediting an already handled removal twice.

Independent `player_moved` payloads gain `light_refunds`, the number of movement
points returned by hero-created Light during that request. `spent` remains the
actual movement-pool expenditure, now net of those refunds. A successful Move
with zero net expenditure emits `player_moved`; it is not an interruption.
Stagger continues to use the existing turn-flag totals and rail projection.
Previews emit no analytics. No new event types or card-play fields are introduced.

### Forced-movement relics (relic pool overhaul U3)

Collision relics retain the existing `force_collision` schema and sequence cursor.
Per-party `damage`, `target_damage`, `blocker_damage`, `blockers[].damage` and
`total_damage` include the party's collision modifiers, its spent Expose
(pla-01: Expose applies to every damaging hit) and Quarry's event-time
Rubble bonus before Block/Stoneskin. Protected outcrops report zero damage.
`retaliate_triggered` and `illusion_retort` `damage` likewise include the
struck unit's spent Expose.
Battering Yoke records each knock-on collision separately in resolution order;
card-play collision counts and sums therefore include those events. Knock-on
kills retain the original card context and normal death/reward records.

Millstone creates ordinary `surface_created` Rubble records, with the original
force context and its source relic. Breaking Wheel uses `surface_removed` with
reason `force_collision` (Ice successfully freezing still uses the normal `freeze`
removal/status event). Both layers on the contact tile are consumed. Siege and
Wheel Stagger remain part of the existing `stagger_applied` card summary; Freeze
and Shock keep normal status state and Freeze events. Forecast copies emit no
analytics. No new event types or payload fields are required.

### Relic overhaul U4 tempo

No new event kinds are introduced. Borrowed Hourglass uses the ordinary saved
hero-turn start boundary and records the new activation normally. Pendulum
Weight deaths use existing `actor_death` events with `source_kind: relic`,
`player_card: false` and `relic_id`; overflow never grants a card-play kill.
Existing Quicken, Follow-up, Empower and next-attack card-play fields continue
to describe these relics. Echoing Blade's next-card damage is a `card_scoped`
next-attack buff (all attacks of that card); ordinary buffs remain first-attack.
Card action snapshots may add `_tempo_card_time` and `_tempo_plays_spent`
(derived projection/payment inputs), `_empower_repeat_available` on the first
action and `_empower_repeat_first` on its automatic repeat. These additive
runtime annotations do not represent extra played cards. Preview copies never
append gameplay analytics; local append-only JSONL and existing event cursors
are unchanged.

### Relic overhaul U5 defense, health and Exhaust

No new event kinds or payload fields are introduced. Retaliate damage and its
actual health loss retain the existing `retaliate_triggered` event; Gorget's
Block is measured from damage before force riders. Briar Throne grows only
when a Retaliate damage hit has a positive pre-defense amount. A rider-only
reaction still records the ordinary event with zero damage. Chalice uses the existing
`next_attack_bonus_used` field for the bonus.
Printed health and Empower cost fields retain their meaning; the ordinary
health/Stoneskin state deltas and damage-received totals reflect the actual
Iron Lung payment. Liturgy's ordinary `card_plays_spent` is zero for Rites, while
paid Time remains recorded. Urn's hand return uses the normal turn draw and
`draw_revision` accounting. Exhaust Time rewards use the physical card's final
payment and do not turn item Consume into Exhaust. Additive runtime action
annotation `_card_plays_spent` shares the payment with previews. Preview copies
never append gameplay analytics.

### Illusion and Lightning relics (relic pool overhaul U6)

The existing append-only `surface_event` stream adds `illusion_echo` with
`illusion_id`, `from`, `target`, and the original card `source` (its `source_kind`
is `illusion_echo`). Echo attacks and Chain returns retain normal card kill
credit; illusion-death blast damage uses `source_kind: illusion_relic_shatter`,
`player_card: false`, and `causal_owner: player`. Hollow Puppet's health damage
uses `source_kind: illusion_force_shatter`; its existing `force_collision` event
reports the illusion health as marker `damage`, `target_damage: 0`, and that
health as `blocker_damage`/`total_damage`. Destruction is a separate actor death.
A wall or other non-enemy collision during a protected Push or Pull keeps the
normal collision record with zero mover damage. Fire entry during that movement
has no damage event. Eclipse Mantle records reveal deltas through the ordinary
lasting Light source created when the Illusion appears.
Glassway reuses `illusion_swapped` without changing its fields. Rattle changes
normal Expose and Stagger state/summary. Copper's `surface_conducted` events gain
optional `virtual: true` and report `surface: electrified` for owned construct
relays. Discharge includes virtual conductors in its network and Burst geometry
and lists them in `virtual_tiles`. Lightning card force keeps ordinary collision
records, with no blocker damage to protected constructs. The existing removal events and Burst
`consumed` field still identify actual Electrified ground removed. Storm Crown
return deaths use `source_kind: chain_rebound` and the original card context.
Forecast copies and presentation append no external analytics.

## Event card rewards

evt-02 hover previews, result beats and combat omen name popups are presentation
of the existing `EventRules.preview_lines`/`preview_choice` outcomes. They do not
resolve effects, add events, or write saves. Choice ownership and the existing
map-event receipt are committed before beats start; skipping, explicit saving,
loading a result page, or reduced motion cannot grant anything again. The
ordinary `map_event_resolved`, `omen_gained`, `omen_expired` and `reward_choice`
payloads and local-first append-only writer are unchanged. A previously saved
Deferred Choice card may replace an event card when its chooser opens. The
same live offer feeds the choice rows, hover, and reward chooser. The map-event
receipt retains the authored outcome and the later reward-choice receipt records
the card actually chosen. A skipped event offer can save a card by the same
Deferred Choice rule as a skipped combat offer.

evt-02 feedback 1 records `omen_start_applied_ids` in newly created combat
snapshots solely for presentation. The resolver records only actual stat,
Vision, surface or Umbra changes; generated layouts report actual extra enemies
added. Hunted also reports a Health substitute when the normal-room cap or
spawn availability prevents its extra enemy. Bosses, Guardians and specials
do not receive a Hunted receipt.
Clamped/no-op and drop-time effects do not announce at fight start. This additive
receipt adds no analytics event or payload field and changes no omen numbers.
Old combat snapshots without it remain readable and do not fabricate a firing.

Event card claims and skips retain the ordinary `reward_choice` payload and add
`reward_kind: "event"` plus the pending reward's `event_id`. `choice_kind` remains
`card` for a claim and `heal_skip` for a skip. Combat rewards use `reward_kind:
"combat"` and an empty event id. This is additive within schema 1; historical
append-only JSONL files are never rewritten.

EN06 Charge (`gain_charge`) is an ordinary `enemy_action_resolved` event rather
than an `enemy_status_tick`; its status-shaped animation does not make it a
turn-start status decrement. Discharge and Echo use the existing ranged/area
classification. Event types, local JSONL storage and source attribution stay
unchanged; no new enemy-mechanic analytics event is introduced.

### Card Stay (cbt-01)

`card_played.payload` in RunScene and headless playtests includes additive
`stayed: true` when at least one Move or
Blink action actually resolves on the hero's own tile as Stay. It is omitted
otherwise, including skipped, blocked and invalid actions. The resolver's
monotonic `card_stay_sequence` distinguishes Stay from a move that returns to
its origin or a zero-distance interruption. Preview copies never write events.
Stay spends the ordinary card costs and grants its non-movement effects, but
adds no movement distance and fires no movement or arrival triggers.

## Opening boons and heirlooms (boon-01)

These additive schema-1 events use the existing local, append-only JSONL writer.
A run persists its opening offer before the first deliberate conversation:

- `run_start_boon_offered`: `{columns, rolled_contents}`. `columns` contains the
  three ordered labels; each rolled content record includes `boon`, `column`
  and its actual `element`, `spells`, `item`, `starter`, `slot` or `relic` as
  applicable. Emit on the first talk that presents the offer, not run creation.
- `run_start_boon_chosen`: `{boon, content, choices, declined}`. `content` is the
  selected rolled record; `choices` identifies accepted spell copies. Decline
  has an empty boon/content/choices and `declined: true`. Back/cancel emits no
  decision and never rerolls.
- `heirloom_left`: `{item, none}`. Empty `item` and `none: true` mean Leave
  nothing, which retains the existing progression heirloom. The selected base
  equipment id replaces the old heirloom; no graft or upgrade data is stored.
  Equipped starter ids are never offered or accepted. With no eligible piece,
  the prompt is skipped, `heirloom_end` records `{"item": "", "done": true}`,
  and this event additionally records `skipped_no_eligible: true`.

Receipts travel in `opening_boon_events` with the committed run. The scene emits
only after saving the gameplay boundary, and replays receipts on resume using
`<run_id>:opening_boon:<index>:<type>` idempotency keys. Repeated conversations,
refreshes and crash recovery cannot append duplicates. Terminal saves retain
unanswered heirloom choices and unflushed receipts. `heirloom_terminal_wallet`
preserves the already processed victory carry or death loss while that prompt
is resumable, avoiding a second wallet settlement or recovery-marker erasure.
Before Save & Quit, abandonment or a replacement descent discards that save,
failed boon appends transfer to the existing durable profile analytics outbox
with the original run context and the same idempotency keys. If that transfer
cannot be saved, the old run remains intact. Outbox delivery and acknowledgment
use the normal batch replay path; retrying either copy cannot duplicate JSONL.
An animation-held terminal snapshot already contains its settled wallet. If
Save & Quit occurs while its heirloom prompt is pending, persist the profile
and retained receipts before replacing the unprocessed fallback with that held
snapshot. A failed profile write leaves the original fallback unchanged; a
successful retry keeps the unanswered prompt resumable and settles the wallet
exactly once.
If the run-first heirloom choice reaches disk while the profile write fails,
a departure retry uses the wallet already settled in that checkpoint. The
retry preserves the original defeat recovery marker even though the checkpoint
has zero held Embers and the live scene still has unprocessed wallet flags.
If Continue repairs the profile from that checkpoint, it carries the pending
run result and personal bests into the disk history before acknowledging the
score receipt.
Replacement also reconciles and durably acknowledges the saved run's newer
progression before creating its successor, including consumed heirlooms and
settled terminal wallets. Unsettled held Embers still follow abandonment rules.
No historical JSONL is rewritten, and the existing run/combat event payloads,
source attribution and progression wallet policy remain in use.
Completion keeps undelivered boon receipts in the same profile write as the
settled wallet. If a crash leaves the active checkpoint stale, the existing
profile outbox can deliver those receipts without resuming the finished run.

## Umbral Snare escape (spx-05)

Both UI and headless console append `doors_open_at_escape` and
`sealbinders_killed` to the existing `combat_ended.payload`. The first counts all
unsealed exits at the winning threshold step, including the used door and
permanently protected doors. It is 0 before escape or outside a Snare.
`sealbinders_killed` counts actual lethal damage to Sealbinders that protected
their doors, excluding silent deadline dissolves; it is 0 outside a Snare.
These derive from the saved combat objective through
`CombatEngine.snare_escape_context`, using the same open-door count as the
`embers_per_open_door` reward hook. The completed combat/pending-escape snapshot
freezes the winning moment. For snr-01, `reward_offered.payload.offered_cards`
uses the ordinary combat offer and `ember_amount` includes earned room Embers,
the existing relic modifier and 6 Embers per open door. Both paths retain the
existing event names, schema version, local-first append-only JSONL writer and
special/variant context.

## Last Light (spx-08)

Both UI and headless console append `braziers_lit_at_dawn` and `brazier_snuffs`
to the existing `combat_ended.payload`, through `CombatEngine.last_light_context`.
`braziers_lit_at_dawn` counts lit braziers in the final state of a victory (dawn)
and is 0 on any other outcome or outside Last Light; `brazier_snuffs` counts the
Wick Shades' successful Snuffs this fight (saved as `objective.brazier_snuffs`),
0 outside Last Light. The special type and variant already ride in every event's
encounter context. Each Snuff also records a `surface_event` with
`kind: "brazier_snuffed"` (`brazier_id`, `tile`, `source`), and a room-enabled
relight records `kind: "brazier_relit"` (`brazier_id`, `tile`, `trigger`,
`source`); Noctyrax's relight keeps `dragon_light_restored`. A Last Light victory's
`reward_offered.payload.healed_amount` is the dawn heal actually applied. No event
is renamed, no schema version changes and the local-first append-only JSONL writer
is unchanged.

## Umbral Snare pressures (spx-06)

Both UI and console add `combat_ended.payload.snare_pressure`: the variant's
pressure id, or an empty string outside a Snare. Each pressure application emits
one `snare_pressure` event with exactly `{id, player_turn, tiles}` per completed
pressure boundary, including a beat with no affected tiles. The existing pressure
IDs remain stable save/analytics identifiers; they no longer select bespoke
combat effects. The authoritative shared effect emits `battlefield_rule_fired`.
Initial sealing-door Ice uses player turn `0`. Committed beat tiles are retained
on room-sourced instances as `last_beat_tiles`, grouped by the shared outcome
projection; legacy pressure telemetry flattens those groups. Headwind and Umbra
keep empty legacy `tiles` arrays. Umbra rings still shrink on their authored
cadence alongside Shadowstep. No pressure resolves after a completed escape or
repeats at the same saved player-turn boundary. Arc Bolt leaves Electrified ground,
which the room's Lightning Storm strikes on its beat.

Pressure records share the saved surface-event sequence and bounded pending
stream. The UI's existing checkpoint/outbox flush writes the new event type;
the console flushes the same records at its committed action/turn/transition
boundaries. `snare_pressure|<combat_id>|<surface_sequence>` is the stable
idempotency key, so repeated flushes and resumed checkpoints cannot duplicate a
change. Existing surface events retain their names and payloads. No schema
version, existing field, append-only writer or network behavior changes.

For Snare end-turn forecasts, activation-end preparation runs on an owned trial
snapshot. Trial surface/skill events are never flushed. Only committed pressure
changes enter the saved event stream, after the escape/preparation guards.
Pressure presentation projects drawn tiles, displacement paths and collision
markers; it never carries resolver `analytics` data into render memo results.

## Battlefield rules (el-01)

`battlefield_rule_fired` is an additive local-first event, once per committed beat.
Its payload is `{rule, source_kind, source_type, beat_index, affected_units,
tiles_changed, damage_to_player, damage_to_enemies, half_health_switched}`. `source_kind` is `enemy`
or `room`; `source_type` is the enemy type or empty for a room. `beat_index` is
one-based within the instance. `affected_units` counts distinct units moved,
damaged, given a status, or losing defense. `tiles_changed` counts distinct tiles
with ground/terrain creation, replacement or removal. Damage totals are actual
Health lost, after defense, separated by team (illusions are not enemies).
The existing saved surface-event sequence and combat id form its retry-safe key
`battlefield_rule_fired|<combat_id>|<sequence>`. The ordinary committed surface
flush emits it to the append-only JSONL stream. Forecasts resolve on private
copies and never emit analytics. No historical event or schema is rewritten.

Battlefield rule beats resolve against the board at the beat, including ground
laid or removed during the foes' turn. Gust uses its installed direction and
can blow immediately after a Call. Upheaval marks are chosen with route safety
at marking time. At the rise, impassable terrain, traps, guardian braziers and
occupants that cannot be thrown keep their own tiles flat. Outcrops are
destructible. Display and Pass forecasts resolve on private copies. The
experimental Pass clock and saved geometry from the area-02 drafts were never
shipped and are no longer emitted. Hero-turn and foes-turn draft saves discard
the retired Pass fields and resume with the live board.
Saved Cantor and Zekarion fights use the current authored storm dials when
resumed. The existing half-Health latch, beat counters and event history carry
over.

bos-01 adds `half_health_switched` as a boolean on every committed `battlefield_rule_fired`:
true after this instance's declared half-Health switch has fired, false otherwise. Legacy pending beat records
without the field serialize it as false. Internal saved surface events omit the default false value,
preserving existing combat/save roundtrips; the JSONL adapter always includes the boolean.
Historical JSONL records are not rewritten.

Once per declared enemy-source threshold, `battlefield_rule_switched` carries exactly
`{rule, source_type, beat_index}`. Here `beat_index` counts beats already fired at the accepted-action boundary (zero is
valid before the first beat), while fired events remain one-based. The resolved source must be alive with
`hp * 2 <= max_hp`, after defense and the complete committed action. Its saved instance latch prevents a repeated switch after another hit,
reinstallation or Continue. Its retry key is `battlefield_rule_switched|<combat_id>|<sequence>`, using the same
saved surface-event sequence and local-first append-only stream as beats. UI and console both flush the additive
event. Forecasts and card previews emit no committed event. The source-name banner is presentation metadata on
the internal surface event, not an additional field in the analytics payload; Continue does not replay it.

The el-02 Warband and Snare instances use this same event and source lifetime.
Enemy intent names and Time remain unchanged. Ordinary Thornwall uses Upheaval's
terrain/displacement primitive, Icefall leaves Ice, and Thrall lines use Lightning
Strikes with Electrified ground; their existing primitive events and actor
ownership remain the source of hit, ground and terrain analytics. Legacy save
loading removes Bramble/Ice Pillar terrain without rewriting event history.

## Guardian battlefield rules (bos-03)

Each Guardian installs its enemy-owned instance from `data/battlefield_rules.json`.
Its beats use the existing `battlefield_rule_fired` event and damage-by-team fields;
no second analytics path or schema is introduced. `guardian_helper_summoned` is now
limited to arrivals from Call the Spark and Snuff. The display-only renames Rime Bite
and Crag Heave retain intent ids `frostbite` and `upheaval` in saves and analytics.
Lay the Choir's full tile budget is recorded through the existing Guardian surface
action's declared and resolved tiles. It adds six fresh tiles when legal connected
ground is available; exhausted ground may yield fewer. Forecast and playback use
the same committed footprint, including extensions after the connector reaches
its target. No event fields or historical records are rewritten.

## Ember Hoarder (spx-09)

Both UI and headless console add two fields to the existing
`combat_ended.payload`: `hoarder_result` (`"caught"`, `"escaped"`, or `""` while
it is still at large or outside a Hoarder room) and `hoarder_caught_turn` (the
hero turn of the catch, 0 otherwise). They derive from the saved objective
through `HoarderRoomRules.analytics`. The special type is the existing
`special_type` context dimension (`ember_hoarder`). No event is renamed, no
schema version changes, no prior record is rewritten, and the local-first
append-only JSONL writer is unchanged.

## sta-01 ordinary enemy pieces (2026-10-30)

Existing historical records remain unchanged. New Gust Shrike Dive activations
emit ordinary `enemy_action_resolved` Move and AoE steps; `intent_id: dive`
preserves grouping. The shared AoE step carries `committed_shape: swept_path`,
Air and actual affected tiles; forced movement uses existing collision events.
Fade/Ambush retain enemy-action event boundaries, identity and damage. Their
Blink destinations reflect the hero's visible facing. Veiled
is no longer a status, and no new status-tick event is emitted. No analytics
schema change, event deletion, save-history rewrite or intrinsic card bonus.
Legacy Veiled/Dive save conversion visits only enemies and their intents in the
live `combat_state` and `pending_combat_checkpoints[].state`. Analytics, history
and continuation metadata remain unchanged even when they contain retired keys.

### Enemy Retaliate (mim-01)

The existing `retaliate_triggered` surface event also represents enemy-owned
Retaliate. Additive `actor_kind: enemy` and `target_kind: player` identify this
direction; `enemy_id` is the retaliating defender, `actor_key` is the struck
hero (`player`), and `source` carries `actor_id`, `enemy_type`, `intent_id`,
`source_kind: retaliate`, `player_card: false`, `causal_owner: enemy`. Existing
amount, actual HP/Block/Stoneskin losses and attack type retain their meaning.
Hero-owned Retaliate payloads remain compatible. Echo's ranged hit and status
gain use ordinary enemy action events. Preview copies never append external
analytics; local-first JSONL remains append-only.

Mim-01 feedback 1: adjacent hero Detonate uses the same per-defender
`retaliate_triggered` event after the blast. A fatal reaction ends remaining
card actions through shared action legality, so no post-defeat heal/action
event is emitted. Preview and playback use the same gate; Defiance survival
continues normally. Save content migration touches only active/resumable combat
snapshots and leaves embedded analytics/history as well as external JSONL intact.

### Zekarion scatter cycle (zek-01)

Skybreak retains `intent_id: skybreak` for both slots of its five-slot cycle.
The `on_intent` cadence still keys Overload by `tempest_breath`; no event or
battlefield instance changes. Declared scatter tiles persist in the existing
action snapshot. `fight_seed` is an additive combat-state field used only by a
local integer hash; it never advances run/combat RNG or emits analytics. Legacy
saves retain their active warning and map the old cycle index by intent id to
its first new slot on the next declaration, retaining completed-cycle count.
Legacy combats without `fight_seed` freeze their saved RNG state once as the
compatibility seed at the first scatter declaration.
`dragon_cycle_order` records the mapping version; history/JSONL are untouched.

## Boss area targeting (area-01)

`enemy_action_resolved` adds `area_targeting` (`relative_to_source` for the
listed body-origin stamps, `fixed_at_announcement` for sky/ground marks,
otherwise empty) and `area_shown_tiles` (the original announcement coordinates).
`resolved_tiles` retains its meaning: the actual strike footprint, after source
translation for a relative stamp; off-board/newly impassable marks are inert.
Follow-up shots/bites keep their own events and rows. No event boundaries or
existing payload fields change; JSONL remains local and append-only.

Saves retain the historical `area_fixed_tiles` field as the original footprint
for either kind. `area_targeting`, `area_source_id`, `area_announcement_origin`
and `area_planned_origin` distinguish the stamp and its planned movement offset.
`area_origin_basis` says `stored_announcement` when the saved path/origin was
available, otherwise `current_position_fallback`. Legacy stored tiles, including
empty sets, remain anchored. Fixed detonations without a footprint snapshot saved
fuel/refuges once. Pending legacy Crownfire crosses expand around their original Fire
marks on load. Crownfire's `resolved_tiles` cover the marks still fueled by their
declared Fire, while `area_shown_tiles` records the announced area. Pending Thornwall
retains its saved marks.

### Lasting Light and Vision (pla-08)

Combat summaries add `light_expose_applications` (enemy activations in which
Light raised the enemy's current Expose to 2) and `vision_enemies_revealed`
(enemies newly visible when Vision was applied). Card plays add the per-play
`vision_enemies_revealed` delta. Existing `umbra_enemies_revealed` includes
Vision and Light, while `umbra_tiles_illuminated` never counts Vision.
Phoenix Ember places Light 3 on the hero's tile when Defiance triggers. The
source contributes through the existing Light counters.

New action lists use `vision` with a duration and no amount, and Light
actions omit duration. Historical `truesight`, `dispel_umbra`, and
`radiance_card` entries remain readable in append-only JSONL. The legacy
`radiance_card` boolean retains its cohort meaning for longitudinal analysis.
Live and headless card-play events both read `light_vision_family` and report
the same per-play Vision reveal delta.
Resumed combat maps remaining Vision and Truesight turns to one Vision counter,
retains recorded reveal totals, and promotes active placed Light to battle-long
sources. Previously applied Umbra stage reductions persist in resumed fights.
