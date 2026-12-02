# Run Save Persistence

`user://current_run.save` is the authoritative resumable run slot. It remains a
Godot `store_var` dictionary for backward compatibility. Writes use a validated
temporary file and a short-lived `.backup` during replacement so an interrupted
write can recover the last complete dictionary. Loading prefers the live slot
and falls back to that backup only when the live value is unreadable or is not a
dictionary. A known-valid backup is never removed until either the previous
valid live slot has replaced it or the new validated temporary file is live.

`user://progression.json` uses the same validated temporary/current/backup
replacement for permanent progression. Loading falls back to the last complete
profile when the live JSON is corrupt or an interrupted replacement leaves only
the backup, so an update or migration cannot truncate learned skills, embers,
Moltshards, discoveries, or run history.

Progression schema 7 stores first-run onboarding under
`guided_combat_tutorial` as a versioned record with `status` and
`completed_steps`. The completed-step list contains only committed gameplay
milestones; hover, focus, selected cards, open previews, targets, and other
transient motor phases are deliberately reconstructed from the current run on
resume. Any profile without a terminal tutorial record starts `active`, including
profiles from an older schema that have already begun runs or contain the retired
`combat_micro_prompt_states` notes. The retired `legacy_exempt` status also
migrates to `active`, so every player receives the authored guide once after its
rollout. Completion and dismissal are the only automatic suppression flags and
remain persistent; explicit replay resets just this record. The narrow legacy
combat fallback described below may dismiss an incompatible paid opening while
preserving its real milestones. Every
runtime tutorial mutation increments `progression_revision` and is mirrored into
the resumable run at the next committed persistence boundary. Starting a new run
with an active, partially completed tutorial restarts its milestones at step one,
so abandoning an authored encounter cannot strand the guide in an unreachable
mid-curriculum state.

## Committed boundaries

RunScene persists only after an irreversible mutation is internally coherent:

- New run creation, room travel, and pre-battle combat start.
- A printed card play. The checkpoint includes every resolved action in a
  compound card, the removed hand card, destination pile, health cost,
  card-play/time counters, player/enemy/terrain changes, pickups, traps, loot,
  deck order, shared board surfaces, statuses, and RNG state.
- Each committed use of the independent player movement pool. The checkpoint
  includes the resolved path and destination, remaining and total movement,
  player/enemy/terrain changes, pickups, traps, loot, statuses, and RNG state.
- Pass and player-activation completion, including the scheduled player
  timeline entry. Exhausting card plays alone does not end the activation,
  because the player may still spend movement before passing.
- Enemy initiative activation, start-of-turn status resolution, every resolved
  enemy action, post-action RNG state, intent reassignment, rescheduling, and
  the next player-turn preparation/draw. CombatEngine emits full commit steps
  between presentation steps; RunScene saves each commit before animating it.
- Combat completion and the resulting reward, room, victory, or defeat state.
- Card/heal reward choice, relic claim, merchant transaction, campfire continue
  choice, equipment/magic/item loadout change, card upgrade, level-up, and
  Grimoire/tutorial progression changes embedded in the run.

While an animation plays, RunScene holds the latest committed run dictionary
separately from the displayed before/after snapshots. Window-close and explicit
save paths read that held dictionary, so they cannot overwrite a newer commit
with the pre-animation state. Once presentation catches up, the normal run and
combat dictionaries replace the hold.

Pass and intermediate enemy checkpoints include a bounded
`pending_combat_checkpoints` continuation cursor. Its entries are already
resolved, coherent combat snapshots with their post-action RNG state—not an
action or animation cursor. Continue consumes and persists those snapshots in
order until the next playable player turn or terminal outcome. This prevents an
empty actor from becoming a second player activation and prevents relaunch from
re-running enemy actions, RNG, counters, or start-of-turn effects.
Pre-cursor saves written during the older pass animation can contain an empty
`current_actor` plus the queued timeline. Load recognizes that exact legacy
shape, marks it as a transition, builds the same deterministic snapshot cursor
from its saved RNG state, and persists the repair before continuing.

Terminal victory/defeat progression is finalized at the committed boundary
before the resumable slot is cleared. This prevents a close during the terminal
animation from restoring the last combat or losing ember banking/recovery data.
If profile persistence fails, the resumable slot keeps the unprocessed terminal
snapshot, including held embers, so a later resume can retry exactly once.
The live profile, settled wallet and completion receipt take effect only after
the profile write succeeds. When a final-dragon profile write fails after
publishing an heirloom fallback, Save & Quit preserves that fallback and its
unprocessed wallet even while the reward remains on screen.
Campfire Embrace likewise clears the run only after the bank/rest profile write
succeeds; a failed write leaves the previous resumable run unchanged.

Embrace, defeat, escape, demo completion, and abandonment record the checkpoint's
unique analytics run ID in `completed_run_ids` in the same profile write that
settles its Embers. Revision reconciliation unions these IDs from both copies
of progression. Results, scores and Chronicle entries keep the released
`run:N:seed:S` identity, so a run saved by one build and finished by the other
records one result. Without the completion ID, a recorded `run:N:seed:S`
result counts as this run's settlement unless `completed_result_owners`
attributes it to another run ID. That run is a clone from a cloned profile
started in the same second; it records under its own random run ID. For a
legacy checkpoint without a saved unique ID, the ID minted on load cannot
tell a clone from a reload, so completion is unknown and the release resume
rules apply.

Continue from a terminal checkpoint whose wallet is unsettled settles exactly
as New Descent from the same files would: bank, Depth and one result, or the
recovery marker. A closing receipt staged in that checkpoint is delivered
after settlement and never counts as completion. When the profile already
settled the run, it also owns the result and Chronicle entry if the checkpoint
carries a newer revision. When a newer embedded profile wins reconciliation,
it keeps the other copy's left heirloom (unless this run took that heirloom as
its opening boon), the higher descent counter, Depth progress and the bank.

The resume reader considers a matching active checkpoint stale for selection.
It independently evaluates a recovery backup when live is stale. The completion
check leaves the profile, live checkpoint, and backup bytes intact. New Descent
skips the stale active wallet and replaces the checkpoint through the normal
install transaction. A settled Abandon detaches the active scene from its old
wallet even when the terminal checkpoint write fails.
An actual Continue from the recovery backup stages and promotes its exact
bytes to live before loading the scene. The backup stays in place during this
operation, so a crash during promotion or the first subsequent Windows
rotation still leaves a readable copy of the selected run.

When New Descent has a recovery marker, the profile reserves the intended
counter and unique checkpoint ID while keeping the original marker. A retry
reuses the reservation if that checkpoint never installed. Once the matching
checkpoint is live, its embedded marker determines whether the dropped Embers
remain recoverable, and the profile releases the reservation. Loading an older
heirloom choice preserves the reservation and marker through reconciliation.
For older saves without a reservation, the preceding defeat or abandon
checkpoint can identify the interrupted counter when it matches the marker's
run and recovery room.

When a terminal boundary has an unanswered heirloom prompt, the writer publishes
the unprocessed terminal fallback before the wallet profile. This leaves the
prompt available on either side of the profile write. The title follows the
release prompt and run-first choice recovery rules. Resuming the fallback uses
the settled profile wallet if its unique ID already appears there.

Older builds can read the additive fields but do not enforce this completion
check. Opening an interrupted newer save on such a build can still offer the
old checkpoint and lose the bank on New Descent.

## Ordinary combat analytics scheduling

The September 2026 completion-stall pass permits unfinished action/analytics work
to be lost on interruption. The current implementation uses that permission
conservatively: coherent action checkpoints still use the transactional save
path, while HUD-triggered combat analytics reconciliation is queued after the
completion frame. Its outbox save, JSONL/profile acknowledgment, and final run
acknowledgment execute as three ordered main-thread slices separated by rendered
frames. This is asynchronous scheduling, not an OS worker thread.

Repeated HUD requests coalesce. Each slice runs only against stable authoritative
combat state; a new action's held presentation pauses the queue and restarts the
protocol from current state. Player-turn warming shares this owner while it holds
its existing input lock. The queue never retains a mutable run snapshot over a
yield. Acknowledgment is copied into in-memory run progression in the same slice
as profile acknowledgment, before another action can inherit the old outbox.

In ordinary combat, explicit Save & Quit/window close flush the ordered protocol
synchronously before saving the latest held/current checkpoint. Terminal saves
cancel the queue and retry the profile checkpoint without replacing an earlier
unprocessed recovery snapshot. Load, new-run/debug-run, abandonment,
scene exit and non-combat persistence invalidate sleeping callbacks. A changed
storage namespace cannot make an old request write to a new destination. Failed
save/append attempts stop until a later request or explicit flush; enqueueing
never means written, and append failure never advances an acknowledgment.
An interruption may leave the last complete checkpoint or a pending replayable
outbox. Terminal banking and profile-before-run-clear rules remain unchanged.

Run-stream HUD analytics use a separate coalescing queue after a rendered frame.
Their existing outbox-save → JSONL append → cursor-save sequence stays within
one synchronous slice and always reads current authoritative events. Gameplay
commits still save before UI refresh. Held presentation pauses this queue;
lifecycle/namespace changes cancel it. A successful nonterminal checkpoint that
follows the last HUD refresh resumes an already pending same-run request, so
reward-reveal completion does not require another player action to drain it.
Explicit save/window-close cancels sleeping work, synchronously reconciles the
live stream, and then saves the held/current checkpoint. Newer held events
remain replayable until their checkpoint becomes live; reconciliation never
replaces held gameplay with the older display state. First-HUD attribution
context is owned in memory and discarded on load, without adding save fields.


## State intentionally excluded

The save never includes hover state, card drag state, a selected but uncommitted
card/target/orientation, shortcut preview state, tooltips, focus, animation
frames, board presentation overrides, or other modal UI state. These are reset
when a run is loaded. A compound card is saved only after all required/optional
target decisions have produced its final coherent combat result.

## Resume and namespaces

**Demo builds.** `DemoBuild.is_demo()` selects the separate dmo-01 save namespace.
New demo runs and saved demo profiles carry `build_kind: "demo"`; full builds
add no build stamp. `load_saved_run()` rejects an unstamped run or a current room
past `data/demo.json.last_section_index` in a demo, and rejects demo-stamped runs
in the full game. Each rejected load logs one line and leaves every file intact.
The guard applies after ordinary live/backup selection, so an incompatible live
save cannot silently resume an older backup. Corrupt-live recovery still selects
the backup and applies the same guard. Demo progress never carries into the full
game; migration, replacement and reconciliation retain their existing ordering.

Resume loads the complete run dictionary and repairs missing legacy defaults
through `RunEngine.repair_loaded_run_state`. Combat state already contains board
positions, ordered piles, HP/defenses/statuses, actors, initiative clock/queue,
action counters, player movement capacity/remaining, room loot, and `rng_state`. A pending combat continuation
advances through saved post-action snapshots; it never calls enemy action
resolution again.

Each newly written run carries `run_content_schema`. A save below the current
schema is migrated as a complete Variant graph before Grimoire normalization or
other subsystem repair, because content ids can appear in loadouts, card piles,
rewards, merchant state, loot ids, relics, intent state, analytics context,
dictionary keys, and pending combat snapshots. Exact aliases restore current
card, equipment, relic, intent, and structural terrain ids; known ids inside
namespaced or composite strings are replaced longest-first. Any remaining
retired vocabulary token in denormalized notices or logs is neutralized. The
same pre-normalization pass repairs profile discovery ids.

After a successful one-time repair, RunScene stamps the current schema and
immediately writes the repaired run through the validated temporary/backup
replacement pipeline. It also persists a changed profile separately. This
prevents quitting before the next gameplay boundary—or cloud synchronization—
from restoring the pre-migration binary. Current-schema saves skip the recursive
scan on later resumes.

Inspection fixtures use the same relative `user://current_run.save` contract in
an isolated custom user directory. Running `tools/inspection_fixture.py` again
intentionally resets that namespace to the fixture's starting moment. Merely
quitting and relaunching its printed launch command does not rerun the generator,
so Continue resumes the latest in-session commit exactly like a normal run.

## Surface rules version 5

Migration preserves the saved action boundary: health, defenses, clocks, partially
spent movement, card piles, resources and RNG state. Saves older than version 4
remove the retired elemental meter, Poison and numeric Burn; the card Exhaust
boolean remains. Bone Dart maps to Pale Spark, and permanent card-growth refunds
remain idempotent. Legacy enemy intents are refreshed without applying terrain
contact. Historical logs remain unchanged.

Version 4 already stores contact-based Chilled and durable terrain history. Its
upgrade preserves active Chilled on every character, surface layers and their
source metadata, the full saved event tail, event sequence, surface revision and
analytics deduplication watermarks. It does not refresh the whole enemy state or
rewrite old damage amounts in paid/copied actions. Historical events without an
event-level version use a preserved board-level v4 fallback;
new events carry their own v5 version. Copied Electrified-assisted
bonuses change their condition from consumption to conduction. Unpaid legacy
electric-fuel intents receive the same conduction condition; paid or denied
fuel checkpoints keep their resolved outcome and cannot pay again. Ion Spool’s
once-per-turn claim follows its renamed effect, preventing a second reward on
resume.

Before overwriting or clearing an older run/profile, the store writes and SHA-256
verifies a durable `.pre-surfaces-v5.<digest>` archive. Existing v4 archives remain
untouched. These archives are independent of rotating recovery files and survive
normal completion and repeated saves. A conflicting or unwritable archive
prevents replacement or deletion, including a terminal run cleared before its
first migrated save.

The guided scenario is version 3 and starts with a 12-HP target for Pale Spark
(3) followed by Quick Stab (9). Tutorial progression stays at version 2, so the
balance update does not reset its committed milestones. An untouched version-1
or version-2 authored target may change from 17 or 15 HP to 12 only when it is
still at full authored health and no card/payment or spent pile indicates a paid
opening. Movement and all other state remain intact.

An older opening that has already paid for cards and cannot follow the scripted
kill resumes as ordinary combat: the active guide is dismissed, its existing
milestones remain, and no later lesson is fabricated. The same fallback handles
a saved kill whose UI milestone had not yet been written. A killed target with
its kill milestone already recorded continues the later lessons. This fallback
never changes remaining enemy HP, heals a character, grants a card play, replays
an action or restores a spent item. Players can replay the tutorial from the
normal tutorial controls.

## Content balance compatibility

The `short_reach_v1` and `dragon_milestones_v1` transitions load current card
definitions immediately, but preserve every
already revealed enemy intent and paid continuation checkpoint verbatim. That
includes authored tutorial overrides and paid surface bonuses. New enemy intent
selections read the current data normally. Loading never rerolls the visible
intent, replays a paid action, or resets HP, piles, clocks, surfaces or ownership.
`RunEngine._mark_balance_transition` records the old/new content revision on the
active combat and stored continuation states, once and idempotently. Gameplay
analytics exposes that marker so a transitional combat is not mistaken for a
fresh, homogeneous balance sample. New combats are stamped at creation.

## Emaciated Man awakening

New runs record their first-dragon Moltshard award scheme at creation. The
scheme uses the saved unique analytics run ID, as `completed_run_ids` does, so
descents from cloned profiles earn separate Shards. Checkpoints without the
scheme record keep `run:N:seed:S` for their entire run, including checkpoints
with a saved random analytics ID. The receipt makes
the awakening introduction available on the next encounter with the Emaciated
Man, even if the Shard has been spent.
Legacy Shard holders and profiles with a recorded boss defeat also qualify.
Only completing the introduction's last narrative line sets
`emaciated_awakening_seen`; that profile-first write increments the progression
revision, then mirrors into the active run. An interrupted or failed write leaves
the introduction available. The acknowledgment permanently exposes the separate
Awaken Power room action; ordinary Speak never appends the wallet service.

Shard exchange and level-up persist their wallet receipt before appending its
analytics event. Successful acknowledgment is copied into the embedded run and
saved before UI refresh reads progression from that run. Failed acknowledgment
keeps the keyed entry pending for replay without repeating the purchase.
The run marks its first-dragon award as undelivered until a durable profile
write records its ID. Continue and New Run check the legacy award in the
checkpoint they consume, including a compatible recovery backup. A live-scene
replacement checks the in-memory departing run. If embedded progression holds
that ID and the disk profile lacks it, the consumer marks it pending in memory.
A disk ledger with at least 64 IDs can have evicted the current legacy award,
so migration suppresses that ID, its credit and its gain receipt. Other
checkpoint awards remain available for reconciliation.

The live run supplies its ledger, pending ID and gain receipts to profile writes.
Standalone writes carry no award, and checkpoint cleanup carries only combat
win receipts from discarded files. Profile writers never consult run files
for awards. When two progression copies meet, reconciliation keeps the chosen
copy's balance and adds one shard for every ID it learns from the other copy.
An ID already held by the chosen copy adds no credit, so its spends remain
reflected in the balance. The union is uncapped.

Dragon Continue saves the claim before the ordinary relic acquisition animation.
Delivery, HUD settlement, reward fade and map fade are transient presentation;
resume reads the saved room/terminal boundary and never grants the reward twice.


### Dragon trophy combat state

`combat_state.relic_time_reserve` is a relic-id-to-integer map, bounded by each
owned `element_time_reserve` effect's capacity (currently 3). An absent map is an
empty reserve. The first-Ice trigger lives in existing `turn_flags` under
`time_reserve:<relic_id>`, so a saved mid-activation combat cannot bank twice;
ordinary activation preparation resets that trigger while retaining the reserve.
Card completion updates Time paid, reserve and trigger in the same saved combat
checkpoint. A new combat starts without a reserve.

Stormroad relay routes are derived deterministically from the current saved
board and ownership. Only the committed action's ordinary surface-event receipt
persists; transient preview/animation traces grant no damage or extra reward
when a save is resumed.

Saved first-revision Noctyrax warnings retain their announced one-turn behavior:
an Eclipse carrying `snuff_brazier` still previews/resolves that snuff, and a Night
Coil carrying `restore_braziers` relights after that saved turn. Newly declared
intents use Night Coil's snuff and player-arrival relighting with no automatic
reset. Guardian Last Procession's separate cleanup remains unchanged.
