# FEL-81 · Move-then-attack aiming study

Release snapshot `87e3cf91caca44884dafd9f8713fc3d6269ce522`, also the starting HEAD of `codex/fel-81`. This is a report and a capture probe. The implementation finding is that **a ground click spends Move only, even when an enemy would be in range after the move.** The attack is chosen by aiming at the enemy itself. The probe verifies both ground hover states and shows the enemy shortcut as a positive control.

## 1. Code path

### Card inventory

Sixteen of the brief’s 18 named cards have a `move` followed by a targeted attack. Two more have `blink` followed by a targeted attack and share the decision path. Ranges below are the printed base values.

| Card | Authored sequence | Shared flow |
| --- | --- | --- |
| [Sidestep Slash](../../data/cards.json#L168) | Move 2 → melee Range 1 | Move/attack |
| [Bloody Lunge](../../data/cards.json#L250) | Move 2 → melee Range 1 | Move/attack |
| [Iron Wheel](../../data/cards.json#L473) | Move 3 → melee Range 1 | Move/attack |
| [Low Sweep](../../data/cards.json#L762) | Move 2 → melee Range 1, Push rider | Move/attack |
| [Spur Trip](../../data/cards.json#L788) | Move 2 → melee Range 1, Immobilize rider | Move/attack |
| [Hearth Rush](../../data/cards.json#L1094) | Move 2 → melee Range 1, Fire rider | Move/attack |
| [Gust Step](../../data/cards.json#L1934) | Move 1 → damaging Pull Range 2 | Move/attack |
| [Slipstream Cut](../../data/cards.json#L1959) | Move 2 → melee Range 1, Push rider | Move/attack |
| [Quarry Step](../../data/cards.json#L2134) | Move 2 → melee Range 1, Rubble rider | Move/attack |
| [Riposte Lunge](../../data/cards.json#L2417) | Move 2 → melee Range 1 → Retaliate | Move/attack, then automatic Retaliate even on the ground branch |
| [Serrated Slip](../../data/cards.json#L2893) | Move 2 → melee Range 1, Expose rider | Move/attack |
| [Hobnail Drive](../../data/cards.json#L3637) | Move 2 → damaging Push Range 1 | Move/attack |
| [Heel Stomp](../../data/cards.json#L3668) | Move 2 → melee Range 1, Stagger rider | Move/attack |
| [Rooted Kick](../../data/cards.json#L3823) | Move 2 → damaging Push Range 1, Rubble rider | Move/attack |
| [Shield Charge](../../data/cards.json#L5586) | Move 2 → damaging Push Range 1 | Move/attack |
| [Couched Lance](../../data/cards.json#L6104) | Melee Range 2, damage scales with movement already spent this turn | Two clicks when playable. Select the card, then click the attack target. The board shows attack reach and legal targets. The face can dim when the attack has no legal target. |
| [Headlong](../../data/cards.json#L6382) | Move 4 → apply a bonus to a later attack | Two clicks. Select the card, then click a ground destination. The board shows Move aims and routes. The card applies the buff automatically and never asks for an attack target. |
| [Joust](../../data/cards.json#L8119) | Move 4 → damaging Push Range 1 | Move/attack |
| [Spur Vault](../../data/cards.json#L2633) | Blink 2 → damaging Push Range 1 | Blink/attack, same one-board-decision branch |
| [Kestrel Dive](../../data/cards.json#L5254) | Blink 3 → damaging Push Range 1 | Blink/attack, same one-board-decision branch |

### What the clicks do and show

| Step | Input and resolution | Board and card |
| --- | --- | --- |
| Select | First click the card. `_on_card_pressed()` builds its printed play and `_begin_card_preview()` installs pending actions and target tiles. | The hand emphasizes the selected card and dims the other cards. The board marks legal Move or Blink destinations and also highlights and pulses attackable shortcuts. The card retains its authored actions plus the ordinary modifiers. |
| Hover a ground tile | The route is a preview. When the hovered point is a legal destination, a click would immediately commit the selected ground tile and omit the attack. | Cyan movement treatment, path and destination forecast. Both a destination with a legal post-move attack and one with zero legal targets get this same movement treatment. The face carries both authored actions at both hovers. Enemy intents and the Pass forecast can react to the projected position. |
| Hover a shortcut target | The hovered enemy or other legal attack object is the attack selection. The last legal ground tile hovered on entry can set the preferred approach. Otherwise the engine picks the route. | Attack treatment, approach route and attack preview from the resolved landing, including damage and forced movement where applicable. The hand-to-board targeting arrow follows the aim. |
| Confirm | The second click confirms the ground-only play or the selected shortcut. The shortcut resolves its approach, attack and any automatic suffix in order. There is no third click to pick an attack after a ground click. | Payment and card-to-pile playback, followed by actual board effects. On the ground branch the hero moves and the card leaves hand, with no attack playback or skip notice. |

Source paths for selection and viewing are [`run_scene.gd:20324`](../../scripts/run_scene.gd#L20324), [`run_scene.gd:20449`](../../scripts/run_scene.gd#L20449), [`run_scene.gd:7082`](../../scripts/run_scene.gd#L7082), [`run_scene.gd:7105`](../../scripts/run_scene.gd#L7105), [`run_scene.gd:16870`](../../scripts/run_scene.gd#L16870), [`run_scene.gd:18091`](../../scripts/run_scene.gd#L18091), [`run_scene.gd:18727`](../../scripts/run_scene.gd#L18727) and [`run_scene.gd:18924`](../../scripts/run_scene.gd#L18924). The action-chip strip is hidden by `_refresh_action_step_tracker()`. Only applicable aim commands are retained. [`run_scene.gd:12473`](../../scripts/run_scene.gd#L12473)

Shortcut lookup uses `_shortcut_plan_for_tile()` and `MoveAttackApproach.plan_for()`. The latter remembers the previously hovered ground tile and rechecks target legality from that exact approach. The default comparator favors fewer traps, more pickups, shorter distance, then shorter paths. An available attack from the current tile can use Stay or omit travel. Drag/release in the board reuses the same confirmation branch through `_commit_drag_drop()`. [`run_scene.gd:19104`](../../scripts/run_scene.gd#L19104), [`move_attack_approach.gd:39`](../../scripts/move_attack_approach.gd#L39), [`run_scene.gd:19685`](../../scripts/run_scene.gd#L19685), [`run_scene.gd:6781`](../../scripts/run_scene.gd#L6781)

### What `required: true` actually does

- General preview skip policy comes from `_target_action_can_skip()`. A required target action returns `false` there. Combined cards take an earlier special branch in `_card_preview_from_state()`, which keeps every legal movement candidate without filtering for an attack continuation. [`run_scene.gd:18720`](../../scripts/run_scene.gd#L18720), [`run_scene.gd:18445`](../../scripts/run_scene.gd#L18445)
- `_on_board_tile_clicked()` gives a shortcut first priority. Otherwise a valid Move or Blink tile goes to `_on_pending_movement_only_clicked()`. That method resolves movement on the preview state, finds the attack with `_next_shortcut_attack_step()`, advances past the attack, and inserts `INVALID_TARGET_TILE` (`Vector2i(-1, -1)`) via `_append_skipped_target_placeholders()`. It does this whether the reachable attack set is empty or populated. `_apply_pending_preview_result()` commits the completed result with `_play_player_card()`. [`run_scene.gd:20915`](../../scripts/run_scene.gd#L20915), [`run_scene.gd:21329`](../../scripts/run_scene.gd#L21329), [`run_scene.gd:19925`](../../scripts/run_scene.gd#L19925), [`run_scene.gd:21429`](../../scripts/run_scene.gd#L21429), [`run_scene.gd:21374`](../../scripts/run_scene.gd#L21374), [`run_scene.gd:21704`](../../scripts/run_scene.gd#L21704)
- In the other branch, `_on_pending_shortcut_clicked()` applies the planned move, then checks the clicked target against the post-move pending target list. If movement is interrupted or a contact effect makes the selected target invalid, it appends the same sentinel and completes the remaining effects. The original attack does not retarget to a different enemy. This is a distinct route to a spent card with zero direct attack damage. [`run_scene.gd:21279`](../../scripts/run_scene.gd#L21279)
- `CommittedBattlefieldRules.player_card()` submits `finish_player_card()` once for ordinary payment and pile placement. `_apply_player_action()` rejects the invalid attack tile if replayed. `_play_player_action_step()` exits for a targeted action with a negative tile, so there is no swing or attack popup. [`committed.gd:18`](../../scripts/battlefield_rules/committed.gd#L18), [`combat_engine.gd:1707`](../../scripts/combat_engine.gd#L1707), [`combat_engine.gd:1325`](../../scripts/combat_engine.gd#L1325), [`run_scene.gd:23865`](../../scripts/run_scene.gd#L23865)

### Combat log and analytics

- The three ordinary movement-only sample plays appended zero combat-log lines. There is no generic player “miss” or “no target” entry. Contact hazards, pickups, suffix effects or special card costs can still write their own messages if they occur. The notice surface uses the existing log tail in `_log_text()`. [`run_scene.gd:28030`](../../scripts/run_scene.gd#L28030), [`combat_engine.gd:1550`](../../scripts/combat_engine.gd#L1550), [`combat_engine.gd:1707`](../../scripts/combat_engine.gd#L1707)
- The commit stages a receipt in `_play_player_card()` and emits it through `_adopt_hero_card()` and `_analytics_log_card_played()`. Each sample produced one `card_played` with `target_decision_count = 1`, the ground destination as `target_decision_tile`, `selected_targets = [{"x":3,"y":6},{"x":-1,"y":-1}]`, the two actions still in `actions`, `card_plays_spent = 1`, `move_distance = 1`, and `enemy_hp_damage = 0`. No `card_played` was emitted during hover or selection. A shortcut uses the enemy tile as the decision tile and records the movement and attack separately in `selected_targets`. The sentinel alone does not distinguish ground-click suppression from a failed shortcut, or in-range ground from out-of-range ground. State-delta fields can still show incidental damage from the movement or other effects. Hero movement inside the card is summarized in `card_played`; the independent Move control owns the separate `player_moved` call. [`run_scene.gd:21769`](../../scripts/run_scene.gd#L21769), [`run_scene.gd:21881`](../../scripts/run_scene.gd#L21881), [`run_scene.gd:34611`](../../scripts/run_scene.gd#L34611), [`run_scene.gd:34731`](../../scripts/run_scene.gd#L34731), [`run_scene.gd:34811`](../../scripts/run_scene.gd#L34811), [`run_scene.gd:21689`](../../scripts/run_scene.gd#L21689), [`analytics.md:600`](../../spec/analytics.md#L600)

### Knowledge available before commit

The engine can already answer the geometry question. Apply the previewed movement to a copy, including the actual path and contact effects, find the attack via `_next_shortcut_attack_step()`, then call `valid_targets_for_player_action()` on the resulting state and attack. `player_action_has_valid_target()` provides the boolean version. `_collect_shortcut_attack_plans()` already queries this on post-move states when building candidate enemy shortcuts. Some simple routes are prefiltered geometrically and resolved exactly when aimed. The shortcut cache is keyed by target tile and retains preferred approaches, so absence of a landing from its values does not prove that landing has zero possible targets. [`run_scene.gd:19206`](../../scripts/run_scene.gd#L19206), [`run_scene.gd:19339`](../../scripts/run_scene.gd#L19339), [`run_scene.gd:19104`](../../scripts/run_scene.gd#L19104), [`run_scene.gd:19652`](../../scripts/run_scene.gd#L19652), [`combat_engine.gd:886`](../../scripts/combat_engine.gd#L886), [`combat_engine.gd:1185`](../../scripts/combat_engine.gd#L1185)

Ground hover already gets a speculative post-move state in `_pass_preview_confirmed_hover_state()`, but `_pass_preview_state_after_movement_only()` omits the attack before finishing that forecast. It publishes no per-ground `has_followup_target` result. To answer the question for a particular hovered ground tile, the query must run before omitting the attack, with the existing information boundary for Umbra and visible targets. Destinations involving unseen tiles, actors or contact effects can be undetermined from the player’s point of view. The engine’s analysis of legal attack geometry and the actual result of a ground click are two separate facts. [`run_scene.gd:13550`](../../scripts/run_scene.gd#L13550), [`run_scene.gd:13631`](../../scripts/run_scene.gd#L13631), [`run_scene.gd:17715`](../../scripts/run_scene.gd#L17715), [`run_scene.gd:19224`](../../scripts/run_scene.gd#L19224)

## 2. Capture matrix

The probe resumes a generated ordinary fight in `scenes/run_scene.tscn` at 1920×1080, 100% UI scale, full cel look. It uses a native SubViewport backing at target size and the production board and hand. The dry run drives the same selection, hover, commit and presentation handlers without reading back pixels. Each image is addressed relative to `.godot/fel81/captures/`.

| Sample | Selected before aiming | Ground aim · enemy in range | Ground aim · no legal attack target | First published hand after commit | Enemy aim control |
| --- | --- | --- | --- | --- | --- |
| Sidestep Slash | `sidestep_slash_selected.png` | `sidestep_slash_aim_with_target.png` | `sidestep_slash_aim_without_target.png` | `sidestep_slash_committed.png` | `sidestep_slash_aim_enemy_shortcut.png` |
| Shield Charge | `shield_charge_selected.png` | `shield_charge_aim_with_target.png` | `shield_charge_aim_without_target.png` | `shield_charge_committed.png` | `shield_charge_aim_enemy_shortcut.png` |
| Gust Step | `gust_step_selected.png` | `gust_step_aim_with_target.png` | `gust_step_aim_without_target.png` | `gust_step_committed.png` | `gust_step_aim_enemy_shortcut.png` |

The enemy stands at `(4,3)`. Aim-with-target uses `(4,4)` for Sidestep Slash and Shield Charge, and `(4,5)` for Gust Step so its target is exactly two tiles away. Aim-without-target uses `(3,6)` throughout. The committed frame is taken when the moved hero, paid play and smaller hand first publish. No windowed PNGs were produced in the implementation sandbox. The filenames are the capture contract for the director’s run.

## 3. Existing target and miss signals

All filenames use the same `.godot/fel81/captures/` directory. The board paint and vocabulary are supplied by release code. Failed enemy-attack samples stage a previous target/attack context and drive the production resolver, classifier and overlay.

| Signal in release | Meaning and source | Capture |
| --- | --- | --- |
| Salmon invalid-tile border and wash | Hovered tile is neither a legal current choice nor a shortcut. A legal ground-only aim beyond strike range still has a cyan border. Attack targets use a separate, warmer legal tint. [`targeted_tile_context.gd:9`](../../scripts/targeted_tile_context.gd#L9), [`targeted_tile_highlight.gd:54`](../../scripts/targeted_tile_highlight.gd#L54), [`run_scene.gd:12902`](../../scripts/run_scene.gd#L12902) | `vocab_empty_attack_tile.png`, compared with `sidestep_slash_aim_without_target.png` and `sidestep_slash_aim_enemy_shortcut.png` |
| Missing attack-target wash or pulse, and missing hit preview | Positive attack marks appear only on legal shortcut targets. Direct attacks also show a translucent reach wash, which is geometric and can cover empty tiles. A ground aim has the move path with no attack consequence, even if the shortcut target pulse is visible elsewhere. [`run_scene.gd:16877`](../../scripts/run_scene.gd#L16877), [`run_scene.gd:18924`](../../scripts/run_scene.gd#L18924), [`target_click_feedback.gd:112`](../../scripts/target_click_feedback.gd#L112) | `vocab_empty_attack_tile.png`, `sidestep_slash_aim_with_target.png`, `sidestep_slash_aim_enemy_shortcut.png` |
| Player target rejection and invalid sound | Invalid click shows the tile-local “Not a valid target”, “Out of range”, “No line of sight”, “Can't see there”, “Too far” or “Blocked”. These labels are only available after a rejected decision. [`run_scene.gd:20846`](../../scripts/run_scene.gd#L20846), [`target_click_feedback.gd:90`](../../scripts/target_click_feedback.gd#L90) | `vocab_empty_attack_tile.png`, `vocab_attack_out_of_range.png`, `vocab_attack_no_line_of_sight.png`, `vocab_cant_see_there.png`, `vocab_move_too_far.png`, `vocab_move_blocked.png` |
| Dimmed unplayable card face | Whole-card playability signal. The unavailable attack-only Couched Lance is dim beside playable Sidestep Slash. Other reasons include play budget and animation lock, and unselected neighbors also dim during selection. [`run_scene.gd:16045`](../../scripts/run_scene.gd#L16045), [`card_widget.gd:1269`](../../scripts/card_widget.gd#L1269) | `vocab_unplayable_card.png`, `sidestep_slash_selected.png` |
| Desaturated enemy intent medallion with a slash, non-threatening projection | The compact forecast cancels an announced attack when it has no available impact or when certain statuses, defeat or timing changes suppress it. A displaced hero can also clear danger simply by leaving a footprint while the attack still happens. [`intent_badges.gd:192`](../../scripts/intent_badges.gd#L192), [`intent_badges.gd:562`](../../scripts/intent_badges.gd#L562) | `vocab_cancelled_enemy_intent.png` |
| Enemy “No target”, “Out of range”, “No line of sight” | Playback callouts over the enemy after a resolver failure. `no_target` covers absent actors or a vanished planned actor; range and sight come from the actual failed attack. The same overlay has status callouts for Shock, Freeze, Petrify and Immobilize, each naming the status instead of a targeting failure. [`combat_engine.gd:6413`](../../scripts/combat_engine.gd#L6413), [`enemy_no_action_reason.gd:4`](../../scripts/enemy_no_action_reason.gd#L4), [`intent_callouts.gd:19`](../../scripts/intent_callouts.gd#L19), [`intent_callouts.gd:181`](../../scripts/intent_callouts.gd#L181) | `vocab_enemy_no_target.png`, `vocab_enemy_out_of_range.png`, `vocab_enemy_no_line_of_sight.png` |
| Enemy “Redirected” | Playback of a held footprint on empty ground can show “Redirected” when the former target moved. The caption also covers a resolved attack that changed targets. This witness stages a held announcement with the hero displaced. [`intent_callouts.gd:208`](../../scripts/intent_callouts.gd#L208) | `vocab_enemy_redirected.png` |
| Expanded enemy support row “None” | Heal or Guard can show no eligible support target. Existing token tooltip reads “No valid support target.” The witness uses the authored Root Mend intent and a full-health Briar Weaver alone. [`combat_board_view.gd:18791`](../../scripts/combat_board_view.gd#L18791), [`combat_board_view.gd:18839`](../../scripts/combat_board_view.gd#L18839) | `vocab_no_support_target.png` |

`VALID TARGET`, `INVALID TARGET` and the `SKIP` chip have dormant helpers. `_refresh_action_step_tracker()` hides the header and steps, so they have no live witness in this flow. The at-rest Pass fallback in `_selected_aim_has_no_play()` applies to illegal aims. A legal cyan movement aim with an omitted attack does not activate it. [`run_scene.gd:12871`](../../scripts/run_scene.gd#L12871), [`run_scene.gd:13128`](../../scripts/run_scene.gd#L13128), [`run_scene.gd:12473`](../../scripts/run_scene.gd#L12473), [`run_scene.gd:17397`](../../scripts/run_scene.gd#L17397)

## Proof for the design owner

Headless command used for state proof. Dry run prints verified states and writes no PNGs.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-81 && \
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id fel-81 --stream -- \
  godot --headless --path . --script tools/fel81/capture.gd -- --dry-run
```

```text
FEL81 PASS sidestep_slash_selected
FEL81 PASS sidestep_slash_aim_with_target
FEL81 PASS sidestep_slash_aim_enemy_shortcut
FEL81 PASS sidestep_slash_aim_without_target
FEL81 LOG sidestep_slash []
FEL81 PASS sidestep_slash_committed
FEL81 PASS shield_charge_selected
FEL81 PASS shield_charge_aim_with_target
FEL81 PASS shield_charge_aim_enemy_shortcut
FEL81 PASS shield_charge_aim_without_target
FEL81 LOG shield_charge []
FEL81 PASS shield_charge_committed
FEL81 PASS gust_step_selected
FEL81 PASS gust_step_aim_with_target
FEL81 PASS gust_step_aim_enemy_shortcut
FEL81 PASS gust_step_aim_without_target
FEL81 LOG gust_step []
FEL81 PASS gust_step_committed
FEL81 PASS vocab_unplayable_card
FEL81 PASS vocab_move_too_far
FEL81 PASS vocab_empty_attack_tile
FEL81 PASS vocab_attack_out_of_range
FEL81 PASS vocab_move_blocked
FEL81 PASS vocab_attack_no_line_of_sight
FEL81 PASS vocab_cant_see_there
FEL81 PASS vocab_cancelled_enemy_intent
FEL81 PASS vocab_enemy_no_target
FEL81 PASS vocab_enemy_out_of_range
FEL81 PASS vocab_enemy_no_line_of_sight
FEL81 PASS vocab_enemy_redirected
FEL81 PASS vocab_no_support_target
FEL81 CAPTURE SETUP: PASS dry_run=true
```

Windowed command for the director. The visual runner validates all 28 reported PNG paths, each at 1920×1080. It writes its result manifest alongside the capture directory. The probe requires installed cel variants.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-81 && \
LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py tools/fel81/capture.gd \
  --task-id fel-81 --no-headless --display-driver macos --audio-driver Dummy \
  --expect-size 1920x1080 --proof-contract tools/fel81/capture_contract.json \
  --result-manifest .godot/fel81/visual-proof.json -- --output="$PWD/.godot/fel81/captures"
```

Python default group ran with `python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir .godot/fel81/python-default`. Its final lines include `SELECTED MODULES: 25 of 61`, `Ran 201 tests in 28.369s`, and `OK`. Rules-text lint reported `PASS: Rules text lint (13 existing hits)`. The runner could not update its learned timing cache under read-only Git metadata. The Godot dry run exited 0 and printed a macOS system CA certificate diagnostic at startup.

### Chosen defaults

- Probe-only seed `1`. The generated first fight supplies the room, grid, art and enemy intent. The fixture stages one existing Lightning Wisp, removes other enemies, traps and attackable props, and swaps the test card into a five-card hand. It uses named hero, enemy and aim coordinates in `fixture.gd` and keeps the normal board framing.
- Vocabulary-only fixtures move actors or set a blocking tile, stage Heart Umbra for the obscured tile, recreate a planned attack against an absent Illusion, and load the authored Root Mend intent for the support row. The held-attack redirect witness supplies a prior announcement to the release classifier. All of this lives in the probe.
- Probe synchronization uses an 8-second state deadline, three settle frames and a 0.95 alpha threshold for click notices. The headless path emits a render-completion signal to release production awaits and does not claim a renderer capture.

No `TODO_DESIGN` placeholders. The remaining proof is the director’s windowed run and image inspection. There were no supplied mockups for this study.
