# Ranked Skill-Tree Meta Progression

Status: complete through skl-06: ranked rules (skl-01, skl-02, skl-04), the Skills screen (skl-03, skl-05), Moltshard delivery (emb-01, emb-02) and art (skl-06).

Owner: progression and combat design

Primary data: `data/skills.json` (schema 2) and `data/progression_levels.json`

## Design contract

Embers buy character levels at campfires. Each level beyond level 1 earns one
permanent skill point. Level 20 earns 19 points total. Spent points equal the
sum of learned ranks. Players can leave any number of points unspent.

Draw Strength commits its level and Ember payment together and opens the
Character Skills tab. Learning a rank is a separate immediate transaction
available outside combat. Rank purchases apply to the active run and future
runs. Level 2 costs 40 Embers. Later level
costs use the existing table.

Skills act passively or through rules triggers. The seven numeric dials apply
to existing effects. The normal card, ground, and combat previews show the
resulting numbers. The combat HUD has no activation controls.

## Tree shape and roster

The six paths each contain one dial with three ranks, one twist with one
rank, and one mastery with one rank. Reaver's Edge is an independent
three-rank dial. All dials are available with a free point. A twist requires
its dial at rank 1. A mastery requires its dial at rank 3, its twist, and
eight points already spent anywhere. A build can have one mastery.

| Path | Dial | Twist | Mastery |
| --- | --- | --- | --- |
| Fire | Kindling | Slow Burn | Firestorm |
| Lightning | Conductor | Live Ground | Thunderhead |
| Air | Battering Wind | Off Balance | Stormwall |
| Earth | Granite | Rockfall | Living Rock |
| Light | Lamplight | Afterimage | Dawn |
| Ice | Bitter Cold | Creeping Frost | Deep Winter |

All seven dials give 1, 2, or 3 at their respective ranks. Reaver's Edge
adds Melee hit damage to enemies. Kindling adds enemy Fire contact damage on entry and
at turn start. Conductor adds Chain reach. Battering Wind adds damage per
unmoved tile to enemies in Collisions caused by the player. Hollow Puppet adds
that same bonus to the shattering Illusion's remaining Health. Granite adds to each
positive player Stoneskin gain. Lamplight adds to the radius of player Light.
Bitter Cold increases the Expose amount enemies gain from Ice. The ordinary
Fire and Ice amounts still apply to the player.

| Skill | Resolution |
| --- | --- |
| Slow Burn | A player Burst centered on Fire keeps the Fire and deals the usual Burst damage. The Fire has no destruction beat. |
| Firestorm | A death on Fire from any cause places Fire on each tile adjacent to the enemy, excluding the hero’s tile. Placement respects terrain and ground replacement. The death queue preserves resolution order. The placed Fire follows the ordinary rules, including Card Play credit when a card pushes an enemy onto Fire and kills it. |
| Live Ground | The player’s Chain can relay through Fire, Ice, Electrified and Rubble. Added relays extend the route. Electrified-only riders and ordinary Lightning conduction use their existing relay rules. |
| Thunderhead | At each player turn start, each enemy on Electrified takes a 3-damage hit. Hidden enemies also take the hit. The visible strikes reuse Lightning Storm playback. Live combat and Pass resolve the hits before Stormwall, Meteorfall and Draw. A combat-ending hit skips the remaining turn-start steps. |
| Off Balance | A player-caused Collision applies Stagger 4 to each enemy participant. Hollow Puppet force qualifies as player force. Trap force belongs to the trap. Ordinary Stagger limits and turn scheduling apply, including in Collision and turn-order previews. |
| Stormwall | At each player turn start, Push adjacent enemies 1 tile away from the hero in north, east, south, west order. Anchored enemies stay in place. Live combat and Pass both resolve the pushes after Thunderhead. The ordinary Push 1 rules apply, including Battering Wind, Off Balance, trap activation and resulting Collisions. Playback uses the card Push 1 slide, attack clock and Collision beat. |
| Rockfall | Destruction of a player-raised Outcrop deals a 5-damage hit to each adjacent enemy. Raising an Outcrop with Rockfall learned saves `raised_by_player` on the Outcrop. Only an Outcrop marked this way can trigger Rockfall. |
| Living Rock | Stoneskin gives Retaliate 3 while present. Each damage path that can trigger Retaliate samples Stoneskin before the hit. Add the amount to card and Rite Retaliate. The ordinary Retaliate chip shows the total. |
| Afterimage | The first completed Blink in the player turn window leaves Illusion 2 on the origin tile. Ordinary Illusion occupancy limits apply. |
| Dawn | The first enemy death in Light in the player turn window draws 1. Ordinary hand cap and Fatigue apply. Light is checked at death, including active sources and auras. |
| Creeping Frost | A player card hit, player Collision, Retaliate or direct skill hit against an enemy on Ice places Ice on each tile adjacent to the enemy, excluding the hero’s tile. Check the enemy’s footprint at hit contact. Meteorfall, Storm Crown's return hit and Hollow Puppet Collisions can trigger it. Mirror Triptych echoes belong to the acting Illusion. Trap force and ground damage cannot trigger it. |
| Deep Winter | An enemy arriving on Ice gains Expose and Immobilize through the normal Ice entry event. This includes ordinary summons, Survival reinforcements, Snare hunters and Erupt relocation. Start-of-turn contact alone gives the ordinary Ice Expose. Existing immunity and the next-turn Move, Blink and Swap lock apply. |

The player turn window includes enemy activations up to the next player
turn start. Afterimage and Dawn use saved turn flags. Deep Winter and Off
Balance apply only to enemies. Direct skill damage uses the player as its
source and carries no card-play credit.

`SkillTreeLibrary` reads prerequisites, rank values, effect parameters,
stand-in icons and authored description templates from the protected schema.

## Reset and Moltshards

The first boss victory of a run awards one Moltshard. Award IDs prevent a
duplicate award after a torn save or replayed outcome. Moltshards live in
progression and never enter run inventories.

Reset is available outside combat when a rank is learned and the profile has
at least one Moltshard. Reset skills replaces the right-hand plate with an
in-place confirmation. The confirmation shows learned sockets in sigil order
with dial ranks, total points available after reset, and the one-Moltshard
cost and current balance. Keep receives focus and Back returns to rest.
One successful confirmed save consumes one Moltshard and clears every rank.
The active run takes the new revision and retains held Embers.

The 0.8-second feedback drains the mastery, twist, dial and centre tiers in
that order. Existing painted motes travel inward. The core flares, the
Moltshard chip spends one and the Skill Points chip counts up. Input skips to
the committed end state. Reduced motion uses a 0.2-second fade and immediate
resource counts.

## Character and Combat UI

The Character Skills tab and the Skills view opened by Draw Strength share
one sigil and detail plate. The header shows level, Skill Points and Moltshards.
The plate shows progress to the next level and the selected skill's full
token-rendered rules, rank and availability. Dials preview their next rank
and show rank three at the cap. Each spoke and socket shows learned ranks,
and the rim of an available socket breathes. Reduced motion keeps the rim
steady. The combat Abilities button and its activation flow are retired.

Focus starts on the first learnable skill in centre, dial, twist, mastery
order, with paths ordered Fire through Ice. The centre is the fallback.
Directional focus chooses the nearest socket within 45 degrees. Right from
the sigil's edge moves to the available plate action and Left returns to the
last socket. At the top of the sigil, Up reaches the Skills tab. Tab cycles
through the socket, available actions and the Skills tab. Hover previews a
skill. Confirm or click pins the socket and focuses Learn when available.

Learn commits the rank shown when the press began. The card and Skill Points
chip update when the socket lights at the end of the 0.35-second travel.
Reduced motion updates the card and chip as the 0.15-second fade begins.

## Persistence and migration

Progression schema 8 stores `skill_ranks` as a dictionary mapping skill ID to
nonzero rank. Level, Embers, Moltshards, award ledger, analytics outbox and
revision retain their existing fields. Normalization validates rank caps,
prerequisites, available points, mastery exclusivity and demo locks. It
never spends an unallocated point.

A legacy profile without `skill_ranks` receives an empty rank map and one
revision increment. The legacy learned ID list is discarded. The standalone
profile owns `skill_migration_notice_pending`. Room progression and checkpoints
omit the ticket. Both demo and full profiles migrate.

The first Skills host opened with a pending ticket shows
`notices.migration_refund` above Next Level. A successful Learn or closing the
dialog after the notice paints clears the ticket. A room in departure cannot
acknowledge the notice. A failed clear retries on the next successful profile
write in the same session. The persisted rank map prevents a second refund if
an interruption leaves the notice pending.

The room's profile patches read the live profile or a readable backup inside
the disk transaction. An unavailable profile leaves the patch unapplied.
The warning marker, dialogue receipts and tutorial receipts update their own
fields while preserving the bank and permanent progression.

A card saved by Deferred Choice, a relic saved by Curator's Patience, and
stock held through Layaway remain in the run save and enter the next matching
offer once. The saved combat state and pending combat continuation checkpoints
discard legacy skill flags, arms and play banks. Existing event receipts
remain deliverable through the analytics outbox.

The active run embeds a progression snapshot with its revision. Learn and
reset adopt a newer profile revision while preserving held Embers. Level
purchases retain the existing wallet receipt recovery and consume a stale
campfire choice without granting its heal. Continue repairs the reverse
torn-write case from a newer run snapshot and preserves the standalone wallet.

## Demo

Demo builds use the same ranks, points, migration and reset. All masteries
are locked with the authored reason `Full game`. Normalization also removes a
mastery from a demo profile. Demo and full progression remain in separate
namespaces with the existing demo receipts and build marker.

## Analytics and verification

`spec/analytics.md` documents the ranked learning and reset events and their
additive snapshots. The card scorer uses the existing no-skill reference.
`tools/skl01/check.gd` exercises unlocks, migration and all dial ranks.
