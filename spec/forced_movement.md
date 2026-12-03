# Forced movement

Push and Pull are one law for every source: player cards and keyword riders,
enemy intents, guardian and dragon attacks, Chain hops, Detonate riders, Air
traps and Galehook Talon groups. Code: `CombatEngine._resolved_force_direction`,
`_force_move_actor` and `_apply_force_collision`; Galehook groups in
`GuardianRelicRules.force_group`.

## Line

- A Push or Pull moves its target in one cardinal direction for its full
  distance. It never turns, slides sideways around an obstacle or pathfinds.
- Push travels away from the source, Pull toward it. The source is the player
  tile (or the action's `_origin_tile`, or a Chain hop's origin). An enemy
  source uses its footprint tile nearest the target.
- `d = (target footprint tile nearest the source) - source`. An aligned `d`
  gives one direction. Otherwise both axis directions are candidates; the
  default is the larger component. An exact diagonal defaults to the line with
  more free travel before a blocker, then horizontal.
- `_allow_sideways_force` (Quarry Winch) makes all four directions candidates,
  default first.
- Enemy force against the player uses the same default. Only on an exact
  diagonal does it take the candidate that hurts the player more (collision
  plus hazard damage along the line, measured by the real mover on a copy);
  ties keep the default. Committed dragon directional shapes keep their
  authored `force_direction`.
- The chosen line is stored as the action's `force_direction`. Resolution uses
  it when it is a candidate, otherwise the default. A blocked line is still a
  legal choice: it collides.

## Collision

- Before each step: a wall, pillar, door or the board edge; live terrain
  (crates, outcrops, dragon spires, raised cover); or any character footprint
  (enemy, player, illusion) stops the line.
- Lost tiles = distance - tiles moved. The target and each distinct blocker
  take `2 x lost tiles`. Walls and the board edge take nothing.
- A Pull only travels while it closes the gap to its source along its line.
  It simply stops, with no collision, when it reaches its source (any tile of
  the source actor) or draws level with it on the travel axis; it never
  slides past the puller. A redirected pull line (Quarry Winch: sideways or
  away) never closes the gap, so the level stop does not apply and it travels
  its full straight distance like a push.
- Collision damage is non-direct, like Fire ground: Block and Stoneskin absorb
  it. Crystal Mantle and on-hit riders are unaffected. Expose adds to Collision
  damage and is spent for each party
  separately (pla-01: Expose applies to every damaging hit); the
  `force_collision` event's `damage` and `blocker_damage` include it, so the
  collision marker previews each side's true number.
- The damage keeps the card's damage context (`source_kind` becomes
  `force_collision`), so a collision kill is that card's kill (+1 card play,
  death rewards). Deaths use the surface death batch.
- Surfaces and traps never block: the target enters them and they trigger. A
  target defeated on the way stops and does not collide.
- Illusions are never displaced by Push/Pull (Air traps excepted), but they
  block and take collision damage. A player pushed into
  their own illusion collides with it.
- Galehook Talon moves its line together and stops at the first obstruction;
  only the front member and its blocker take collision damage.
- Every collision records a `force_collision` board event: `tile` (the
  target's contact tile), `blocked_tile`, `direction`, target actor
  kind/key, `blocker_kind`/`blocker_key`, per-party `damage`, `blockers` and
  `total_damage`.

## Several targets at once

- When one effect moves several enemies (area forces, Squall's from-center
  AOE, a pattern attack with a Push/Pull rider such as Wind Shear), each
  moves along its own default line from that effect's source and
  they resolve one at a time: pushes farthest from the source first, pulls
  nearest first, ties by enemy id. An earlier mover can therefore clear a lane
  (pushes) or become a blocker (pulls) for a later one; collisions follow the
  ordinary rules.
- Area forces have no Rotate. Details: [wave-4 family B](card_mechanics_maneuver.md).
- Anchored (Windbreak) makes forced movement against the hero 0 tiles with no
  collision until the hero's next turn.

## Presentation

Straight Push and Pull slides start at the source contact. The mover travels
for `min(20, 5 + 3 × tiles travelled)` frames at 60 fps. An open stop eases out
cubically. A blocked stop travels linearly to the last free tile, bumps a
quarter tile over two frames and returns over five frames with cubic ease-out.
An adjacent blocker skips the travel phase. Collision sound, impact, flash,
recoil, damage numbers and camera kick start at the bump peak. Landing effects
start at rest in resolution order. Death playback follows its contact.
The bump keeps the unit on the last free tile's draw layer. At rest the
standing pose determines occlusion coverage and the see-through silhouette.

Movers in the same wave start together. A mover that would contact another
mover delays its start until contact can occur at or after the blocker rests.
Battering Yoke starts the blocker's slide at the first Collision. Powder kegs
erupt at the contact or landing beat that triggered them. Actor HUD groups
follow the interpolated body. Changing Winds uses the existing exchange Blink
transit. Gust retains its linear clock.

The board reveal exempts each displaced actor from its first move frame until
the reveal focus tile changes. An actor already faded recovers over the
existing 0.20-second fade-out. During action playback, intent callouts that
were visible at commit retain their usual behavior. New callouts wait until
input is free.

Reduced motion relocates the mover in one frame. The source feedback comes
first, followed by Collision and landing on the next beat. The bump and camera
displacement are disabled.

## Enemy intent preview

`projected_player_force(state, enemy_id, threat)` returns `{path,
destination, collision}` when an intent's planned attack (from
`enemy_threat_tiles`) Pushes or Pulls the hero, measured by the real mover on
a copy with the enemy at its projected destination and the hero in place.
The run scene computes it for the focused enemy using the same blockers and
arrival hazards as combat resolution. Focusing that enemy draws the hero's
straight line, rings the landing tile and shows the collision marker.

## Targeting

A Push/Pull target is legal when it is a visible enemy within range (and line
of sight past range 1) and the action does something: damage above zero, at
least one tile of travel, or a collision.

## Preview and Rotate contract

- `force_direction_options_for_player_action(state, action, target)` returns
  the candidates, default first. The run scene keeps an aim index for the
  last hovered legal target (reset when a different target is hovered or the
  card changes) and writes that line to both the hover preview action and the
  committed action, so forecast and commit agree.
- With two or more candidates, the action-context Rotate button, keyboard
  left/right and controller LB/RB cycle the aim. There is no separate
  direction step.
- The hover preview draws each displaced enemy's straight path and a ghost at
  its landing tile, plus the collision marker at the contact edge (leaning onto
  the blocker): the collision icon on a dark danger medallion with an ember
  ring, sized with the tile, and the per-party collision damage beside it. Collision
  damage on both parties appears through the ordinary simulated damage
  preview. At commit the same event drives the board feedback flash.
- Hover, confirmation and Pass simulate forced movement against the true
  board. The committed sight boundary still controls which units, terrain
  and traps can be identified in the preview. A concealed blocker can stop
  movement and contribute collision damage without showing its identity.
  Pass continues to disclose only announced enemy activations.

## Rationale

Consistency: collision is universal, not a keyword. Every stopped line is
worth damage, so relics that add distance (Tailwind Fletching, Anchor Chain,
including keyword Push/Pull riders) add damage. Enemy force obeys the same
rules against the player, and a straight line is always readable from the
board before commit.

## Collision relics (relic pool overhaul U3)

`ForcedRelicRules.resolve_collision` is the shared single-actor and Galehook
collision hook. Effects are selected from relic data, with no relic-ID branches.
Recoil changes only the hero's share to one per lost tile, then gives three Block
after all damage in that collision event. Fetter doubles an Immobilized enemy's
share, whether mover or blocker. Mason adds two to an enemy mover's collision
against any player-owned outcrop (once per collision) and prevents damage to
each such outcrop; player-raised
crags, Worldspines and Powder Kegs (the terrain spec's offensive outcrop variants)
also gain two creation health. Ordinary crates and enemy terrain are excluded.

Breaking Wheel samples the mover's contact tile (`blocked_tile - direction`),
adds Fire's three to its collision amount, and resolves Ice Freeze, Electrified
Shock (also on enemy blockers), and Rubble Stagger three after damage. Both ground
layers there are consumed, even when Freeze/Shock immunity prevents a rider.
Collision Freeze needs no prior Chill, uses the normal one-turn Freeze/immunity
rules, and consumes only contact-tile Ice, preserving other footprint Ice.
Quarry's universal one-point Rubble bonus is applied at the central enemy damage
endpoint, after direct-hit Chill/Freeze amplification and before defenses. Fetter
multiplies the collision and its Fire/Mason bonuses; Quarry then adds one.
Siege uses that full pre-defense amount with the usual Stagger cap and dragon
halving. It applies to both enemy parties, regardless of who caused the force.

Hero-caused collisions paint Millstone Rubble on the stopped footprint after
Wheel consumes the original ground. Newly created Rubble cannot amplify the
collision that created it. Card and Retaliate forces are hero-caused; enemy and
trap forces are excluded, including traps entered during a card action.
Battering Yoke resolves the original collision first, then knocks living enemy
blockers one tile in the same direction through the normal mover, recursively.
An action-local set limits each enemy to one knock per action (including area
forces and Chain), and is discarded before returning the state. Galehook's front
member can knock an enemy outside its group. A blocked knock has zero travelled
path and its own collision marker; it never retries after a later knock clears
space. Pinion's existing turn-stamped saved flag also claims card-caused enemy
collision events, including zero-tile displacement.

Forecast copies use these same hooks. Damage and consumed ground appear in the
existing surface/damage forecast, Freeze and Shock use existing status badges,
Stagger uses the turn rail, and Yoke uses ordinary paths and one marker per
collision. No new input or presentation controls are added.
