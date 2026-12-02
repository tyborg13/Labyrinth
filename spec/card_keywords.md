# Card Keywords: Stagger, Follow-up, Empower, State and Scale Bonuses

Flurry is dormant (flu-01): no shipped card uses it and it has no glossary or Grimoire topic. References below describe preserved synthetic-test engine behavior only.

Owner code: `scripts/card_keyword_rules.gd` (rules), hooks in
`scripts/combat_engine.gd`, rows in `scripts/action_icon_library.gd`, UI in
`scripts/run_scene.gd` (search `Card keywords`). Tests:
`tests/suites/card_keywords_suite.gd` (standalone `tests/card_keywords_test.gd`)
and `tests/test_card_heuristic_keywords.py`. Card data shapes are authored in
`spec/card_pool_overhaul/card_defs.py`.

The rule that holds everything together: previews, the hand display and commit
all read the same resolved actions. Card-level keywords are applied once, when
the card starts (`prepare_player_card` then `card_play_actions`); per-hit
bonuses are applied inside the ordinary attack resolver, which hover previews
run on a copy.

## Shock

Shocked units can't attack on their next turn.

An attack record deals damage, sets up or lands delayed damage, or moves an
opponent. A status-only record such as Caltrops places its ground and applies
its status. A hero card with an attack record is unplayable for the Shocked
turn. Changing Winds checks the chosen target. An enemy Swap is an attack.
A friendly Illusion Swap is legal.

A Shocked enemy pays its printed Time and resolves its non-attack records in
order. Each attack record is skipped with its riders and anything else that
record places or changes. A delayed landing keeps its marks until the next
activation at which its owner can land it. A cleanse that removes Shock clears
the current restriction.

## Stagger

Data: action field `stagger: N` on `melee`, `ranged`, `aoe`, `push`, `pull`
(also granted by `state_bonus`).

- When a hit lands on an enemy that is still alive after the hit, that enemy's
  next queued `turn_queue` entry moves `N` later (`time += N`, new `seq`). The
  initiative clock never changes. Chain hits stagger each enemy they hit.
- A unit with no queued entry keeps the delay in `stagger_pending` until
  `_schedule_actor` schedules that unit's next turn.
- Dragons (`DragonBossLibrary.is_dragon_boss_id`) take half, rounded down.
- Each hero or enemy turn has a 6 Time allowance across all sources of
  Stagger. The next queued entry's `stagger_delay` tracks the allowance
  spent. Activating that unit starts a fresh allowance for its next turn.
  `stagger_applied_total` counts enemy delay for card analytics.
- Pass uses the same queue and reports the Time added. Announced enemy
  Stagger riders show the remaining hero allowance when it is known.
- UI: `stagger` token (value N) in the action row, before Push/Pull. While a
  selected card's Stagger target is hovered, the turn-order rail shows the
  enemy at its delayed slot with a `Stagger +N` badge (transient
  `turn_order_preview_enemy_delays`, visible enemies only; the committed queue
  is untouched). On commit the rail animates from the undelayed order, and the
  hit shows a `Stagger +N` float.

## Follow-up

Data: card field `follow_up: {"mods": [{"action": i, "add": {...}, "set": {...}}], "append": [action...]}`.

- Active when `turn_flags.cards_finished > 0` during the player's activation at the
  card's start. That counter includes free cards and increments once per card in
  `finish_player_card`, so the card never counts itself.
- `add` increments a numeric field, `set` overrides a field; `action` indexes
  the printed action list. `append` actions follow the printed actions and
  inherit the card's element/action-type tags. Flurry repeats all use the
  state captured at the card's start.
- Modded fields carry `_modifiers` (source `Follow-up`) so tokens show the
  modifier marker and tooltip. Every action of an active card has
  `_follow_up_active: true`.
- UI: a Follow-up segment row (`follow_up` icon, then the bonus tokens, e.g.
  damage `+3`, draw `1`). In combat, while active, the hand shows the boosted
  values, marks the segment active (`✓`, bonus tone) and does not duplicate
  appended actions as separate rows. Numeric `set` values print as whole numbers
  (JSON loads them as floats).

## Empower

Data: card field `empower: {"cost": {"time": N} | {"health": N} | {"exhaust": true}, "mods": [...], "append": [...]}`.

- An optional extra cost toggled while playing the card; mods/appends apply
  exactly like Follow-up (after Follow-up when both apply).
- The choice is stamped on the prepared state (`card_play_modifiers`,
  `prepare_player_card(..., "empower")`), separate from technique
  `_surface_relic_modes`, and cleared by `finish_player_card`.
- Costs are paid when the card finishes: `time` is added to the paid Time
  (still paid when Borrowed Time removes the printed Time); `health` is lost
  after effects and bypasses Block, once per card; `exhaust` sends the card to
  `burned`, and an armed Rehearsed Escape preserves it like normal Exhaust
  (such cards also make Rehearsed Escape armable).
- UI: the Empower seal is a 66-layout-pixel `UiSocket` at the top-right frame
  corner, mirrored from the Time badge's anchor. It uses the approved Empower
  icon at 52%, nearest-filtered. Hover, selection and controller focus reveal
  unlit seals; charged seals remain visible above neighboring hand cards with a
  static ember rim and halo. The in-body Empower row remains.
- Charge belongs to the individual hand copy until play, discard, burn or turn
  end. Deselect/reselect retains it. Click the seal, keyboard `E`, or controller
  right-stick press (`controller_empower`, existing `RS` / `R3` glyph). Keyboard
  precedence is dragged, selected, then hovered; controller uses dragged,
  selected, then focused. The seal never selects or starts a drag.
- Click targeting keeps the action cursor over the hand/HUD and hides the arrow
  off the board. Toggles preserve AoE rotation and force-aim. Multi-target cards
  lock their current charge after the first chosen target. A health cost greater
  than or equal to current HP, after Iron Lung's Stoneskin payment, is blocked:
  `Not enough health: Empower costs N HP.`
- Every play path, including drag-drop and targetless confirmation, prepares
  charged cards with `prepare_player_card(..., "empower")`. No payment timing,
  Time pricing, Crown of Surplus or Overclock Coil behavior changes. The tracker
  has no Empower command or reserved grid slot; the controller prompt bar keeps
  input-aware Empower / Unempower.
- Tooltip: `Empower: <cost> · <bonus>`, using existing token summaries; then
  `Click the seal or press E` / `Press RS`, or when charged
  `Charged. Click to cancel.` / `Charged. Press RS to cancel.`
- Seal treatment follows ui-03's approved state specification: dim ember offered
  icon, brighter hover/focus, full-color charged icon, disabled/desaturated/slashed
  health block, and no hover response when locked. Charging scales 1→1.18→1 in
  0.22 seconds with a doubled halo settling over 0.3 seconds; reduced motion
  changes state instantly. No new sound cue.
- The turn-order Time preview and the card's own Time badge include the `+Time`
  cost (badge detail `Empower: +N`, beside `Rite: -N` / `Quickened: -N`). The
  board and Stagger previews and the in-body cost/bonus tokens remain precise.

## State bonuses

Data: action field `state_bonus: [{"state": "light"|"frozen"|"half_hp", "damage": N?, "stagger": N?}]`.

- Evaluated per hit against that hit's enemy target, before its damage:
  `light` = any footprint tile covered by Light (`_light_source_covers_tile`);
  `frozen` = `freeze > 0`; `half_hp` = `hp * 2 <= max_hp`. Matching bonuses add
  to the hit's `damage`/`stagger`.
- UI: a condition row using the surface-condition token style (icon
  `illuminate`, `freeze` or `health`) followed by the bonus tokens. The card
  face uses compact labels so the condition and its bonus share one hand-card
  row: `in [Light]:`, `vs [Frozen]:`, `≤½ [Health]:` (ground conditions read
  `on [ground]:`); plain text and the hover tooltip keep the full condition
  ("if Target in Light:"). Bonus chips repeat the attack's own damage icon. A Light or
  Frozen condition also unlocks the `keyword:illuminate` / `keyword:freeze`
  Grimoire entry, and a Light payoff counts as a Radiance mechanic. The hand
  shows printed damage; the hover preview shows the exact bonus for the target.

## Scale bonuses

Data: action field `scale_bonus: {"per": "stoneskin"|"tiles_moved", "damage": 1, "max": N}`.

- Damage `+damage` per point of the player's current Stoneskin, or per tile
  moved this activation, capped at `max`; evaluated at hit time through the
  final-damage path (so hand, preview and commit agree).
- Tiles moved (`turn_flags.tiles_moved`) counts independent movement and card
  Move by tiles entered, and Blink by Manhattan distance. It resets each turn.
- UI: condition-style token with the `stoneskin` or `move` icon and
  `+1 each (max N)` (and the matching `keyword:stoneskin` / `keyword:move`
  Grimoire unlock); in combat the hand shows the current scaled damage and
  lists the bonus as a damage modifier.

## Heuristic

`tools/card_heuristic.py` (details in `spec/card_balance_heuristic.md`):
Stagger `0.30` per point × playability × targets; state bonuses by expected
availability (Light `0.40`, Frozen `0.30`, half health `0.45`); scale bonuses by
expected points (Stoneskin `2.5`, tiles moved `1.5` + the card's own movement),
capped at `max`; Follow-up adds `0.55 ×` the score of its bonus; Empower adds
`0.5 × max(0, bonus − cost)` with Time `0.45`/pt, health `1.0`/pt, Exhaust `0.55`.

## Analytics

`card_played.payload` adds `follow_up_active`, `empowered`, `empower_cost`
(the cost dict or null) and `stagger_applied` (delay added by this card); see
`spec/analytics.md`.
