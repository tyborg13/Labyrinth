# Hero action input-lock census

Times are wall milliseconds from the same fel-19 confirmation input. The blocked tail runs from the final numeric fade submission to the first accepted input. Series durations below are clipped to the lock-held part of that tail. Source and frame-sampling details are in [result.md](result.md).

| Action | Blocked tail (ms) | Dead time (ms) | Gate | Series leaf waits in tail |
|---|---:|---:|---|---|
| 4 Killing blow | 1455.7 | 0.0 | `_animate_turn_order_alongside_defeats` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173) | timed playback frames 1010.1 ms ([run_scene.gd:23107](../../scripts/run_scene.gd#L23107))<br>death settle timer 31.3 ms ([run_scene.gd:23184](../../scripts/run_scene.gd#L23184))<br>post-action settle timer 48.4 ms ([run_scene.gd:23435](../../scripts/run_scene.gd#L23435))<br>rail join frames 330.3 ms ([run_scene.gd:12931](../../scripts/run_scene.gd#L12931)) |
| 8a Back-to-back opener | 570.8 | 0.0 | `_animate_turn_order_alongside_defeats` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173) | popup deadline frames 181.9 ms ([run_scene.gd:22840](../../scripts/run_scene.gd#L22840))<br>post-action settle timer 36.5 ms ([run_scene.gd:23435](../../scripts/run_scene.gd#L23435))<br>rail join frames 325.1 ms ([run_scene.gd:12931](../../scripts/run_scene.gd#L12931)) |
| 8b Back-to-back follow-up | 1045.1 | 0.0 | `_animate_player_card_resolution` [run_scene.gd:22155](../../scripts/run_scene.gd#L22155) | timed playback frames 926.0 ms ([run_scene.gd:23107](../../scripts/run_scene.gd#L23107))<br>death settle timer 32.7 ms ([run_scene.gd:23184](../../scripts/run_scene.gd#L23184))<br>post-action settle timer 48.6 ms ([run_scene.gd:23435](../../scripts/run_scene.gd#L23435)) |
| 2 Single-target ranged | 590.8 | 0.0 | `_animate_turn_order_alongside_defeats` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173) | popup deadline frames 198.6 ms ([run_scene.gd:22840](../../scripts/run_scene.gd#L22840))<br>post-action settle timer 32.9 ms ([run_scene.gd:23435](../../scripts/run_scene.gd#L23435))<br>rail join frames 325.6 ms ([run_scene.gd:12931](../../scripts/run_scene.gd#L12931)) |
| 6 Movement card | 565.8 | 0.0 | `_animate_turn_order_alongside_defeats` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173) | popup deadline frames 177.7 ms ([run_scene.gd:22840](../../scripts/run_scene.gd#L22840))<br>post-action settle timer 38.3 ms ([run_scene.gd:23435](../../scripts/run_scene.gd#L23435))<br>rail join frames 324.3 ms ([run_scene.gd:12931](../../scripts/run_scene.gd#L12931)) |
| 5 Self card | 581.1 | 0.0 | `_animate_turn_order_alongside_defeats` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173) | popup deadline frames 164.7 ms ([run_scene.gd:22840](../../scripts/run_scene.gd#L22840))<br>post-action settle timer 37.7 ms ([run_scene.gd:23435](../../scripts/run_scene.gd#L23435))<br>rail join frames 322.3 ms ([run_scene.gd:12931](../../scripts/run_scene.gd#L12931)) |
| 7a One-tile walk | 227.4 | 0.0 | `_animate_player_action_step` [run_scene.gd:22032](../../scripts/run_scene.gd#L22032) | floating feedback frames 183.3 ms ([run_scene.gd:22924](../../scripts/run_scene.gd#L22924)) |
| 7b Four-tile walk | 200.0 | 0.0 | `_animate_player_action_step` [run_scene.gd:22032](../../scripts/run_scene.gd#L22032) | floating feedback frames 165.3 ms ([run_scene.gd:22924](../../scripts/run_scene.gd#L22924)) |
| 1 Single-target melee | 597.5 | 0.0 | `_animate_turn_order_alongside_defeats` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173) | popup deadline frames 192.3 ms ([run_scene.gd:22840](../../scripts/run_scene.gd#L22840))<br>post-action settle timer 36.2 ms ([run_scene.gd:23435](../../scripts/run_scene.gd#L23435))<br>rail join frames 333.8 ms ([run_scene.gd:12931](../../scripts/run_scene.gd#L12931)) |
| 3 Area attack | 297.0 | 0.0 | `_animate_player_card_resolution` [run_scene.gd:22155](../../scripts/run_scene.gd#L22155) | popup deadline frames 196.3 ms ([run_scene.gd:22840](../../scripts/run_scene.gd#L22840))<br>post-action settle timer 40.7 ms ([run_scene.gd:23435](../../scripts/run_scene.gd#L23435)) |

## Await sites that hold the lock in a tail

Each site is counted once per action. Coroutine rows include the waits they enclose. A parallel branch contributes only during its join. The aggregate rows overlap for nested awaits and joins.

| Await site and function | Actions | Total inside lock-held tails (ms) |
|---|---:|---:|
| [run_scene.gd:22155](../../scripts/run_scene.gd#L22155) `_play_player_card` → `_animate_player_card_resolution(previous_combat_state, card_id, actions, selected_targets)` | 8 | 3456.7 |
| [run_scene.gd:23423](../../scripts/run_scene.gd#L23423) `_animate_player_card_resolution` → `_animate_player_action_step(before_state, after_state, card_id, action, target_tile, resolution.get("chain_hits", []), resolution.get("movement_bump", {}))` | 2 | 2012.2 |
| [run_scene.gd:24243](../../scripts/run_scene.gd#L24243) `_animate_player_action_step` → `_animate_turn_order_alongside_defeats(before_state, after_state, {}, terrain_destruction_presented_inline)` | 2 | 2012.1 |
| [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) `_animate_turn_order_alongside_defeats` → `_animate_defeats_and_terrain_destruction(` | 2 | 2012.1 |
| [run_scene.gd:22173](../../scripts/run_scene.gd#L22173) `_play_player_card` → `_animate_turn_order_alongside_defeats(pre_commit_combat_state, committed_combat_state, {}, false, _turn_order_state_before_card_stagger(previous_combat_state, pre_commit_combat_state))` | 6 | 1981.8 |
| [run_scene.gd:12931](../../scripts/run_scene.gd#L12931) `_animate_turn_order_alongside_defeats` → `get_tree().process_frame` | 6 | 1961.5 |
| [run_scene.gd:23177](../../scripts/run_scene.gd#L23177) `_animate_defeats_and_terrain_destruction` → `_play_timed_animation_frames(frame_count, frame_seconds, func(frame_number: int) -> void:` | 2 | 1936.2 |
| [run_scene.gd:23071](../../scripts/run_scene.gd#L23071) `_play_timed_animation_frames` → `_play_sampled_animation_frames(frame_count, frame_seconds, render_frame, cue, strike)` | 2 | 1936.2 |
| [run_scene.gd:23107](../../scripts/run_scene.gd#L23107) `_play_sampled_animation_frames` → `get_tree().process_frame` | 2 | 1936.2 |
| [run_scene.gd:12844](../../scripts/run_scene.gd#L12844) `_animate_turn_order_transition` → `reflow_tween.finished` | 6 | 1646.1 |
| [run_scene.gd:23433](../../scripts/run_scene.gd#L23433) `_animate_player_card_resolution` → `_finish_player_popup_timeline(animated_state)` | 6 | 1111.9 |
| [run_scene.gd:22840](../../scripts/run_scene.gd#L22840) `_finish_player_popup_timeline` → `get_tree().process_frame` | 6 | 1111.4 |
| [run_scene.gd:22032](../../scripts/run_scene.gd#L22032) `_commit_player_movement` → `_animate_player_action_step(previous_combat_state, committed_combat_state, "", action, target_tile, [], movement_result)` | 2 | 359.8 |
| [run_scene.gd:23874](../../scripts/run_scene.gd#L23874) `_animate_player_action_step` → `_animate_player_ground_result(after_state, before_state, triggered_traps, base_presentation)` | 2 | 354.4 |
| [run_scene.gd:23698](../../scripts/run_scene.gd#L23698) `_animate_player_ground_result` → `_animate_floating_text_presentation(after_state, presentation, 0.0, false, {}, _tile_burst_contact(specs, before_state, after_state))` | 2 | 354.4 |
| [run_scene.gd:22924](../../scripts/run_scene.gd#L22924) `_animate_floating_text_presentation` → `get_tree().process_frame` | 2 | 348.6 |
| [run_scene.gd:23435](../../scripts/run_scene.gd#L23435) `_animate_player_card_resolution` → `get_tree().create_timer(0.04).timeout` | 8 | 319.3 |
| [run_scene.gd:12805](../../scripts/run_scene.gd#L12805) `_animate_turn_order_transition` → `_combat_pacing.next_playback_frame()` | 6 | 120.7 |
| [run_scene.gd:12748](../../scripts/run_scene.gd#L12748) `_animate_turn_order_transition` → `get_tree().process_frame` | 6 | 71.6 |
| [run_scene.gd:23184](../../scripts/run_scene.gd#L23184) `_animate_defeats_and_terrain_destruction` → `settle.timeout` | 2 | 64.0 |

## Per-action evidence

Await rows are sorted by entry time. Consecutive frame awaits at the same site and in the same call are grouped. `#` identifies the first await in a row and the relation column names its parent or fork. A start and end that round to the same value denote synchronous completion. Scene-state rows give the first and last sampled change and the number of frames with changes. A final change can be removal. Each retained board item is named by its host node path and draw key. Rail and hand layout changes are shown at their owning container, with exact child paths in the raw timeline.


### 4 Killing blow

Continue `02-s0-seed12-0-1_3-t7` · `quick_stab` · enemy 4 died · patch_up entered card selection

Lock set 4.9 ms at [run_scene.gd:22116](../../scripts/run_scene.gd#L22116). Final numeric fade 1092.6 ms. Lock cleared 2529.5 ms at [run_scene.gd:22233](../../scripts/run_scene.gd#L22233). Input accepted 2548.3 ms.

| Type | Await / scene node and driver | From confirm (ms) | Relation / evidence |
|---|---|---:|---|
| Await | #1 `_play_player_card` [run_scene.gd:22132](../../scripts/run_scene.gd#L22132) → coroutine `_begin_locked_hand_render_cache` | 55.1–55.1 | series, action |
| Await | #2 `_play_player_card` [run_scene.gd:22146](../../scripts/run_scene.gd#L22146) → coroutine `_animate_card_play_fx` | 83.5–347.3 | series, action |
| Await | #3 `_animate_card_play_fx` [run_scene.gd:22260](../../scripts/run_scene.gd#L22260) → coroutine `_animate_card_proxy_arc` | 86.0–301.7 | series, #2 |
| Await | #4 `_animate_card_proxy_arc` [run_scene.gd:7370](../../scripts/run_scene.gd#L7370) → Tween `tween.finished` from `Tween`, `finished` | 86.0–301.7 | series, #3 |
| Await | #5 `_begin_locked_hand_render_cache` [run_scene.gd:10215](../../scripts/run_scene.gd#L10215) → coroutine `capture` | 247.4–247.4 | parallel (deferred hand capture), action |
| Await | #6 `_animate_card_play_fx` [run_scene.gd:22270](../../scripts/run_scene.gd#L22270) → timer `get_tree().create_timer(CARD_PLAY_HOLD_SECONDS * (0.55 if reduced_motion else 1.0)).timeout` (0.040 s left at await) | 301.7–347.2 | series, #2 |
| Await | #7 `_animate_card_to_pile_fx_and_complete` [run_scene.gd:22274](../../scripts/run_scene.gd#L22274) → coroutine `_animate_card_to_pile_fx` | 347.3–581.5 | parallel (pile flight), fork 1 |
| Await | #8 `_animate_card_to_pile_fx` [run_scene.gd:22303](../../scripts/run_scene.gd#L22303) → coroutine `_animate_card_proxy_arc` | 347.4–581.4 | parallel (pile flight), fork 1, #7 |
| Await | #9 `_animate_card_proxy_arc` [run_scene.gd:7370](../../scripts/run_scene.gd#L7370) → Tween `tween.finished` from `Tween`, `finished` | 347.6–581.4 | parallel (pile flight), fork 1, #8 |
| Await | #10 `_play_player_card` [run_scene.gd:22154](../../scripts/run_scene.gd#L22154) → timer `get_tree().create_timer(0.04 if _reduced_motion_enabled() else 0.08).timeout` (0.080 s left at await) | 347.7–434.4 | series, action |
| Await | #11 `_play_player_card` [run_scene.gd:22155](../../scripts/run_scene.gd#L22155) → coroutine `_animate_player_card_resolution` | 434.4–2191.5 | series, action |
| Await | #12 `_animate_player_card_resolution` [run_scene.gd:23423](../../scripts/run_scene.gd#L23423) → coroutine `_animate_player_action_step` | 436.7–2141.4 | series, #11 |
| Await | #13 `_animate_player_action_step` [run_scene.gd:23827](../../scripts/run_scene.gd#L23827) → coroutine `animate_player` | 437.2–437.2 | series, #12 |
| Await | #14 `_animate_player_action_step` [run_scene.gd:24007](../../scripts/run_scene.gd#L24007) → coroutine `prepare` | 437.8–437.8 | series, #12 |
| Await | #15 `_animate_player_action_step` [run_scene.gd:24049](../../scripts/run_scene.gd#L24049) → coroutine `_play_timed_animation_frames` | 439.4–1058.7 | series, #12 |
| Await | #16 `_play_timed_animation_frames` [run_scene.gd:23071](../../scripts/run_scene.gd#L23071) → coroutine `_play_sampled_animation_frames` | 439.4–1058.7 | series, #15 |
| Await | #17 ×38 `_play_sampled_animation_frames` [run_scene.gd:23107](../../scripts/run_scene.gd#L23107) → 38 frame signal(s), `process_frame` from `SceneTree` (sampler 30 × 0.017 s) | 451.8–1058.7 | series, #16 |
| Await | #55 `_animate_player_action_step` [run_scene.gd:24121](../../scripts/run_scene.gd#L24121) → coroutine `_animate_floating_text_presentation` | 1058.8–1062.6 | series, #12 |
| Await | #56 `_animate_death_rewards_and_complete` [run_scene.gd:22706](../../scripts/run_scene.gd#L22706) → coroutine `_animate_death_rewards` | 1062.6–1301.6 | parallel (death rewards), fork 2 |
| Await | #57 `_animate_card_play_reward_and_complete` [run_scene.gd:22777](../../scripts/run_scene.gd#L22777) → coroutine `_animate_card_play_reward` | 1062.6–1280.6 | parallel (card play reward), joined within death rewards from 1241.3 ms, fork 3 |
| Await | #58 `_animate_card_play_reward` [run_scene.gd:22732](../../scripts/run_scene.gd#L22732) → Tween `tween.finished` from `Tween`, `finished` | 1063.2–1137.1 | parallel (card play reward), fork 3, #57 |
| Await | #59 `_animate_death_rewards` [run_scene.gd:22700](../../scripts/run_scene.gd#L22700) → coroutine `_animate_ember_reward` | 1063.2–1241.3 | parallel (death rewards), fork 2, #56 |
| Await | #60 `_animate_ember_reward` [run_scene.gd:22782](../../scripts/run_scene.gd#L22782) → coroutine `play` | 1063.2–1241.3 | parallel (death rewards), fork 2, #59 |
| Await | #61 ×9 `play` [ember_reward_feedback.gd:35](../../scripts/ember_reward_feedback.gd#L35) → 9 frame signal(s), `_playback_frame` from `/root/@TextureRect@5/@SubViewport@6/RunScene/CombatPacing` | 1063.5–1209.9 | parallel (death rewards), fork 2, #60 |
| Await | #62 `_animate_player_action_step` [run_scene.gd:24243](../../scripts/run_scene.gd#L24243) → coroutine `_animate_turn_order_alongside_defeats` | 1063.6–2141.3 | series, #12 |
| Await | #63 `_animate_turn_order_transition` [run_scene.gd:12748](../../scripts/run_scene.gd#L12748) → 1 frame signal(s), `process_frame` from `SceneTree` | 1065.7–1076.1 | parallel (rail transition), fork 4 |
| Await | #64 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 1065.7–2141.3 | series, #62 |
| Await | #65 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 1065.7–1065.7 | series, #64 |
| Await | #66 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23177](../../scripts/run_scene.gd#L23177) → coroutine `_play_timed_animation_frames` | 1065.8–2102.8 | series, #64 |
| Await | #67 `_play_timed_animation_frames` [run_scene.gd:23071](../../scripts/run_scene.gd#L23071) → coroutine `_play_sampled_animation_frames` | 1065.8–2102.8 | series, #66 |
| Await | #68 ×62 `_play_sampled_animation_frames` [run_scene.gd:23107](../../scripts/run_scene.gd#L23107) → 62 frame signal(s), `process_frame` from `SceneTree` (sampler 28 × 0.037 s) | 1069.2–2102.7 | series, #67 |
| Await | #70 `_animate_turn_order_transition` [run_scene.gd:12764](../../scripts/run_scene.gd#L12764) → timer `get_tree().create_timer(TURN_ORDER_DEFEAT_ECHO_DELAY_SECONDS).timeout` (0.160 s left at await) | 1076.1–1241.1 | parallel (rail transition), fork 4 |
| Await | #78 `_animate_card_play_reward` [run_scene.gd:22737](../../scripts/run_scene.gd#L22737) → Tween `settle.finished` from `Tween`, `finished` | 1137.2–1280.6 | parallel (card play reward), joined within death rewards from 1241.3 ms, fork 3, #57 |
| Await | #87 `play` [ember_reward_feedback.gd:41](../../scripts/ember_reward_feedback.gd#L41) → Tween `finished` from `Tween`, `finished` | 1209.9–1241.3 | parallel (death rewards), fork 2, #60 |
| Await | #90 `_animate_turn_order_transition` [run_scene.gd:12794](../../scripts/run_scene.gd#L12794) → coroutine `_animate_turn_order_shadow_dissolves` | 1241.2–1821.5 | parallel (rail transition), fork 4 |
| Await | #91 ×35 `_animate_turn_order_shadow_dissolves` [run_scene.gd:12655](../../scripts/run_scene.gd#L12655) → 35 frame signal(s), `_playback_frame` from `/root/@TextureRect@5/@SubViewport@6/RunScene/CombatPacing` | 1241.3–1821.5 | parallel (rail transition), fork 4, #90 |
| Await | #92 ×4 `_animate_death_rewards` [run_scene.gd:22702](../../scripts/run_scene.gd#L22702) → 4 frame signal(s), `_playback_frame` from `/root/@TextureRect@5/@SubViewport@6/RunScene/CombatPacing` | 1241.3–1301.6 | parallel (death rewards), fork 2, #56 |
| Await | #165 `_animate_turn_order_transition` [run_scene.gd:12805](../../scripts/run_scene.gd#L12805) → 1 frame signal(s), `_playback_frame` from `/root/@TextureRect@5/@SubViewport@6/RunScene/CombatPacing` | 1826.0–1856.8 | parallel (rail transition), fork 4 |
| Await | #167 `_animate_turn_order_transition` [run_scene.gd:12844](../../scripts/run_scene.gd#L12844) → Tween `reflow_tween.finished` from `Tween`, `finished` | 1857.0–2124.4 | parallel (rail transition), fork 4 |
| Await | #183 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23184](../../scripts/run_scene.gd#L23184) → timer `settle.timeout` (0.040 s left at await) | 2110.0–2141.3 | series, #64 |
| Await | #184 `_animate_player_action_step` [run_scene.gd:24246](../../scripts/run_scene.gd#L24246) → coroutine `_animate_board_pickup_acquisitions` | 2141.3–2141.3 | series, #12 |
| Await | #185 `_animate_player_card_resolution` [run_scene.gd:23433](../../scripts/run_scene.gd#L23433) → coroutine `_finish_player_popup_timeline` | 2141.4–2141.4 | series, #11 |
| Await | #186 `_animate_player_card_resolution` [run_scene.gd:23435](../../scripts/run_scene.gd#L23435) → timer `get_tree().create_timer(0.04).timeout` (0.040 s left at await) | 2143.0–2191.5 | series, #11 |
| Await | #187 `_play_player_card` [run_scene.gd:22168](../../scripts/run_scene.gd#L22168) → coroutine `_animate_enemy_loss_feedback_between_states` | 2191.6–2191.7 | series, action |
| Await | #188 `_play_player_card` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173) → coroutine `_animate_turn_order_alongside_defeats` | 2191.7–2524.3 | series, action |
| Await | #189 `_animate_turn_order_transition` [run_scene.gd:12748](../../scripts/run_scene.gd#L12748) → 1 frame signal(s), `process_frame` from `SceneTree` | 2193.9–2205.8 | parallel (rail transition), joined by lock path from 2193.9 ms, fork 5 |
| Await | #190 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 2193.9–2193.9 | series, #188 |
| Await | #191 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 2193.9–2193.9 | series, #190 |
| Await | #192 ×20 `_animate_turn_order_alongside_defeats` [run_scene.gd:12931](../../scripts/run_scene.gd#L12931) → 20 frame signal(s), `process_frame` from `SceneTree` | 2193.9–2524.2 | series, #188 |
| Await | #193 `_animate_turn_order_transition` [run_scene.gd:12805](../../scripts/run_scene.gd#L12805) → 1 frame signal(s), `_playback_frame` from `/root/@TextureRect@5/@SubViewport@6/RunScene/CombatPacing` | 2212.9–2232.5 | parallel (rail transition), joined by lock path from 2193.9 ms, fork 5 |
| Await | #195 `_animate_turn_order_transition` [run_scene.gd:12844](../../scripts/run_scene.gd#L12844) → Tween `reflow_tween.finished` from `Tween`, `finished` | 2232.6–2504.1 | parallel (rail transition), joined by lock path from 2193.9 ms, fork 5 |
| Fork | `_animate_card_to_pile_fx_and_complete` [run_scene.gd:22150](../../scripts/run_scene.gd#L22150) | 347.3 | fork 1, pile flight, parent #0 |
| Fork | `_animate_death_rewards_and_complete` [run_scene.gd:24242](../../scripts/run_scene.gd#L24242) | 1062.6 | fork 2, death rewards, parent #12 |
| Fork | `_animate_card_play_reward_and_complete` [run_scene.gd:22698](../../scripts/run_scene.gd#L22698) | 1062.6 | fork 3, card play reward, parent #56 |
| Fork | `_animate_turn_order_transition` [run_scene.gd:12923](../../scripts/run_scene.gd#L12923) | 1065.2 | fork 4, rail transition, parent #62 |
| Fork | `_animate_turn_order_transition` [run_scene.gd:12923](../../scripts/run_scene.gd#L12923) | 2193.5 | fork 5, rail transition, parent #188 |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/@Control@676` ← scripts/board_aim_focus.gd:_present | 1122.7–2080.1 | 2 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/@Control@677` ← scripts/board_aim_focus.gd:_present | 1122.7–2080.1 | 2 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/@Control@678` ← scripts/board_aim_focus.gd:_present | 1122.7–2080.1 | 2 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/@Control@680` ← scripts/board_aim_focus.gd:_present | 1122.7–2080.1 | 2 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/@Control@842` ← scripts/board_aim_focus.gd:_present | 1122.7–2547.8 | 3 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@908` ← scripts/board_aim_focus.gd:_present | 2547.8–2547.8 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@855` ← scripts/board_aim_focus.gd:_present | 1122.7–2080.1 | 2 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@856` ← scripts/board_aim_focus.gd:_present | 1122.7–2080.1 | 2 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@857` ← scripts/board_aim_focus.gd:_present | 1122.7–2080.1 | 2 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@858` ← scripts/board_aim_focus.gd:_present | 1122.7–2080.1 | 2 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@859` ← scripts/board_aim_focus.gd:_present | 1122.7–2080.1 | 2 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@909` ← scripts/board_aim_focus.gd:_present | 2547.8–2547.8 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice2/@Control@910` ← scripts/board_aim_focus.gd:_present | 2547.8–2547.8 | 1 changed samples |
| Scene state | board, `BoardUnderlay/CombatBoard [surface_feedback_progress]` ← scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation / scripts/combat_pacing.gd:decorate | 2547.8–2547.8 | 1 changed samples |
| Scene state | board dissolve, `BoardUnderlay/CombatBoard/SceneTile_4_3/EnemyShadowDissolve_4` ← scripts/combat_board_view.gd:_sync_enemy_shadow_dissolve_effects | 1122.7–2110.3 | 28 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileBackEffect_4_3/TileBurstRear` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 1092.6–1234.0 | 5 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileFrontEffect_4_3/TileBurstFront` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 1092.6–1234.0 | 5 changed samples |
| Scene state | caption, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/StageRoot/ActionBanner` ← scripts/run_scene.gd:_set_action_banner | 2547.8–2547.8 | 1 changed samples, visible 1092.6–2502.2 ms |
| Scene state | counter, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/TopBar/StatsLabel` ← scripts/run_scene.gd:_animate_card_play_reward / scripts/ember_reward_feedback.gd:play | 1092.6–1242.3 | 10 changed samples |
| Scene state | counter, `UiLayer/UiRoot/CardPlayMeter` ← scripts/run_scene.gd:_animate_card_play_reward / scripts/ember_reward_feedback.gd:play | 1092.6–1826.2 | 14 changed samples |
| Scene state | counter, `UiLayer/UiRoot/CardPlayMeter/CardPlayMeterContent/@Label@479` ← scripts/run_scene.gd:_animate_card_play_reward / scripts/ember_reward_feedback.gd:play | 1092.6–1826.2 | 14 changed samples |
| Scene state | hand, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox` ← scripts/hand_fan_container.gd:_process / scripts/run_scene.gd:_refresh_hand_panel / _begin_hand_close_slide | 2547.8–2547.8 | 1 changed samples |
| Scene state | hand card, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@698/CardScaleFrame/CardWidget` ← scripts/card_widget.gd:_update_pose / play_ready_wave | 2547.8–2547.8 | 1 changed samples |
| Scene state | hand card, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@704/CardScaleFrame/CardWidget` ← scripts/card_widget.gd:_update_pose / play_ready_wave | 2547.8–2547.8 | 1 changed samples |
| Scene state | hand card, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@711/CardScaleFrame/CardWidget` ← scripts/card_widget.gd:_update_pose / play_ready_wave | 2547.8–2547.8 | 1 changed samples |
| Scene state | held body, `BoardUnderlay/CombatBoard [enemy_4]` ← scripts/run_scene.gd:_death_hold_presentation | 1122.7–1122.7 | 1 changed samples, visible 1092.6–1092.6 ms |
| Scene state | popup, `BoardUnderlay/CombatBoard/HudRenderLayer [−4 @ (4, 3) #1]` ← scripts/floating_combat_text.gd:_animate_damage_entry / _animate_effect_entry | 1092.6–1269.4 | 7 changed samples, visible 1092.6–1242.3 ms |
| Scene state | rail, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar` ← scripts/run_scene.gd:_animate_turn_order_transition / _animate_turn_order_shadow_dissolves | 1826.2–2547.8 | 40 changed samples |
| Scene state | rail dissolve, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@498/TurnOrderShadowDissolve` ← scripts/run_scene.gd:_animate_turn_order_transition / _animate_turn_order_shadow_dissolves | 1242.3–1826.2 | 35 changed samples |
| Scene state | rail dissolve, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@514/TurnOrderShadowDissolve` ← scripts/run_scene.gd:_animate_turn_order_transition / _animate_turn_order_shadow_dissolves | 1242.3–1826.2 | 35 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@490/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1826.2–1826.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@494/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1826.2–1826.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@498/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1760.4–1760.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@502/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1826.2–1826.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@506/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1826.2–1826.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@514/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1760.4–1760.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@518/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1826.2–1826.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@835/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1826.2–1826.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@863/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1826.2–2213.3 | 2 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@867/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1826.2–2213.3 | 2 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@871/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1826.2–2213.3 | 2 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@875/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1826.2–2213.3 | 2 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@879/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1826.2–2213.3 | 2 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@883/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1826.2–2213.3 | 2 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@887/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 2213.3–2213.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@891/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 2213.3–2213.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@895/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 2213.3–2213.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@899/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 2213.3–2213.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@903/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 2213.3–2213.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@907/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 2213.3–2213.3 | 1 changed samples |
| Scene state | reward label, `UiLayer/UiRoot/CardFxLayer/EmberGainLabel` ← scripts/ember_reward_feedback.gd:_spawn_gain_label | 1092.6–1242.3 | 9 changed samples |
| Scene state | unit placement, `BoardUnderlay/CombatBoard [enemy_4]` ← scripts/run_scene.gd:_animate_actor_along_path / _animate_defeats_and_terrain_destruction / scripts/combat_pacing.gd:decorate | 1122.7–2110.3 | 28 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/CinderDropletCutout_5` ← scripts/cinder_droplet_cutout/renderer.gd pose submission | 1092.6–2547.8 | 86 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/CrawlerCutout_4` ← scripts/crawler_cutout/renderer.gd pose submission | 1122.7–2110.3 | 18 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/MaquetteCutout_1` ← assets/units/hoarfrost_seer_cutout/renderer.gd pose submission | 1122.7–2502.2 | 16 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/ProtagonistCutout` ← scripts/protagonist_cutout/renderer.gd pose submission | 1092.6–2547.8 | 86 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [t:fire:(3, 6)]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 1150.8–2491.8 | 12 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [t:fire:(5, 5)]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 1150.8–2491.8 | 12 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tl]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 1122.7–2547.8 | 13 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tr]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 1122.7–2547.8 | 13 changed samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@908 [scripts/board_aim_focus.gd:_present]` | 2547.8–2547.8 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@855 [scripts/board_aim_focus.gd:_present]` | 1122.7–1234.0 | 8 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@856 [scripts/board_aim_focus.gd:_present]` | 1122.7–1234.0 | 8 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@857 [scripts/board_aim_focus.gd:_present]` | 1122.7–1234.0 | 8 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@858 [scripts/board_aim_focus.gd:_present]` | 1122.7–1234.0 | 8 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@909 [scripts/board_aim_focus.gd:_present]` | 2547.8–2547.8 | 1 active samples |
| Tween running | `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox [scripts/hand_lock_tint.gd locked tint]` | 2547.8–2547.8 | 1 active samples |
| Tween running | `UiLayer/UiRoot/Backdrop/Margin/MainVBox/TopBar/StatsLabel [scripts/ember_reward_feedback.gd:108]` | 1092.6–1234.0 | 9 active samples |
| Tween running | `UiLayer/UiRoot/CardFxLayer/EmberGainLabel [scripts/ember_reward_feedback.gd:92]` | 1092.6–1234.0 | 9 active samples |
| Tween running | `UiLayer/UiRoot/CardPlayMeter [scripts/run_scene.gd:22731]` | 1092.6–1130.6 | 3 active samples |
| Tween running | `UiLayer/UiRoot/CardPlayMeter [scripts/run_scene.gd:22736]` | 1150.8–1276.7 | 9 active samples |
| Tween running | `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar [scripts/run_scene.gd:_turn_order_motion_tween]` | 1857.2–2502.2 | 36 active samples |
| Dead time | None ≥100 ms |  | 0.0 ms |
| Gate | #188 `_animate_turn_order_alongside_defeats` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173)<br>#188 → #192 `rail join frames` [run_scene.gd:12931](../../scripts/run_scene.gd#L12931) (330.3 ms)<br>#192 joins #189 [run_scene.gd:12748](../../scripts/run_scene.gd#L12748) for 11.8 ms<br>#192 joins #193 [run_scene.gd:12805](../../scripts/run_scene.gd#L12805) for 19.5 ms<br>#192 joins #195 [run_scene.gd:12844](../../scripts/run_scene.gd#L12844) for 271.5 ms | 2191.7–2524.3 | 5.2 ms synchronous work to clear. 18.9 ms from clear to accepted input |

### 8a Back-to-back opener

Continue `02-s0-seed12-0-1_3-t7` · `patch_up` · hero Block increased · whirlwind_slash entered card selection

Lock set 5.4 ms at [run_scene.gd:22116](../../scripts/run_scene.gd#L22116). Final numeric fade 687.7 ms. Lock cleared 1240.2 ms at [run_scene.gd:22233](../../scripts/run_scene.gd#L22233). Input accepted 1258.5 ms.

| Type | Await / scene node and driver | From confirm (ms) | Relation / evidence |
|---|---|---:|---|
| Await | #1 `_play_player_card` [run_scene.gd:22132](../../scripts/run_scene.gd#L22132) → coroutine `_begin_locked_hand_render_cache` | 23.8–23.9 | series, action |
| Await | #2 `_play_player_card` [run_scene.gd:22146](../../scripts/run_scene.gd#L22146) → coroutine `_animate_card_play_fx` | 29.1–288.0 | series, action |
| Await | #3 `_animate_card_play_fx` [run_scene.gd:22260](../../scripts/run_scene.gd#L22260) → coroutine `_animate_card_proxy_arc` | 30.5–238.2 | series, #2 |
| Await | #4 `_animate_card_proxy_arc` [run_scene.gd:7370](../../scripts/run_scene.gd#L7370) → Tween `tween.finished` from `Tween`, `finished` | 30.5–238.2 | series, #3 |
| Await | #5 `_begin_locked_hand_render_cache` [run_scene.gd:10215](../../scripts/run_scene.gd#L10215) → coroutine `capture` | 191.2–191.2 | parallel (deferred hand capture), action |
| Await | #6 `_animate_card_play_fx` [run_scene.gd:22270](../../scripts/run_scene.gd#L22270) → timer `get_tree().create_timer(CARD_PLAY_HOLD_SECONDS * (0.55 if reduced_motion else 1.0)).timeout` (0.040 s left at await) | 238.2–288.0 | series, #2 |
| Await | #7 `_animate_card_to_pile_fx_and_complete` [run_scene.gd:22274](../../scripts/run_scene.gd#L22274) → coroutine `_animate_card_to_pile_fx` | 288.1–522.5 | parallel (pile flight), fork 1 |
| Await | #8 `_animate_card_to_pile_fx` [run_scene.gd:22303](../../scripts/run_scene.gd#L22303) → coroutine `_animate_card_proxy_arc` | 288.2–522.5 | parallel (pile flight), fork 1, #7 |
| Await | #9 `_animate_card_proxy_arc` [run_scene.gd:7370](../../scripts/run_scene.gd#L7370) → Tween `tween.finished` from `Tween`, `finished` | 288.3–522.5 | parallel (pile flight), fork 1, #8 |
| Await | #10 `_play_player_card` [run_scene.gd:22154](../../scripts/run_scene.gd#L22154) → timer `get_tree().create_timer(0.04 if _reduced_motion_enabled() else 0.08).timeout` (0.080 s left at await) | 288.4–372.7 | series, action |
| Await | #11 `_play_player_card` [run_scene.gd:22155](../../scripts/run_scene.gd#L22155) → coroutine `_animate_player_card_resolution` | 372.7–908.3 | series, action |
| Await | #12 `_animate_player_card_resolution` [run_scene.gd:23423](../../scripts/run_scene.gd#L23423) → coroutine `_animate_player_action_step` | 373.6–588.2 | series, #11 |
| Await | #13 `_animate_player_action_step` [run_scene.gd:23827](../../scripts/run_scene.gd#L23827) → coroutine `animate_player` | 373.8–373.8 | series, #12 |
| Await | #14 `_animate_player_action_step` [run_scene.gd:24159](../../scripts/run_scene.gd#L24159) → coroutine `_animate_floating_text_presentation` | 374.4–586.8 | series, #12 |
| Await | #15 ×13 `_animate_floating_text_presentation` [run_scene.gd:22924](../../scripts/run_scene.gd#L22924) → 13 frame signal(s), `process_frame` from `SceneTree` | 384.7–584.7 | series, #14 |
| Await | #28 `_animate_death_rewards_and_complete` [run_scene.gd:22706](../../scripts/run_scene.gd#L22706) → coroutine `_animate_death_rewards` | 586.8–586.8 | parallel (death rewards), fork 2 |
| Await | #29 `_animate_player_action_step` [run_scene.gd:24243](../../scripts/run_scene.gd#L24243) → coroutine `_animate_turn_order_alongside_defeats` | 586.8–588.1 | series, #12 |
| Await | #30 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 588.1–588.1 | series, #29 |
| Await | #31 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 588.1–588.1 | series, #30 |
| Await | #32 `_animate_player_action_step` [run_scene.gd:24246](../../scripts/run_scene.gd#L24246) → coroutine `_animate_board_pickup_acquisitions` | 588.1–588.2 | series, #12 |
| Await | #33 `_animate_player_card_resolution` [run_scene.gd:23433](../../scripts/run_scene.gd#L23433) → coroutine `_finish_player_popup_timeline` | 588.2–869.6 | series, #11 |
| Await | #34 ×17 `_finish_player_popup_timeline` [run_scene.gd:22840](../../scripts/run_scene.gd#L22840) → 17 frame signal(s), `process_frame` from `SceneTree` | 590.7–869.6 | series, #33 |
| Await | #51 `_animate_player_card_resolution` [run_scene.gd:23435](../../scripts/run_scene.gd#L23435) → timer `get_tree().create_timer(0.04).timeout` (0.040 s left at await) | 871.8–908.3 | series, #11 |
| Await | #52 `_play_player_card` [run_scene.gd:22168](../../scripts/run_scene.gd#L22168) → coroutine `_animate_enemy_loss_feedback_between_states` | 908.5–908.5 | series, action |
| Await | #53 `_play_player_card` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173) → coroutine `_animate_turn_order_alongside_defeats` | 908.5–1235.6 | series, action |
| Await | #54 `_animate_turn_order_transition` [run_scene.gd:12748](../../scripts/run_scene.gd#L12748) → 1 frame signal(s), `process_frame` from `SceneTree` | 910.5–918.7 | parallel (rail transition), joined by lock path from 910.5 ms, fork 3 |
| Await | #55 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 910.5–910.5 | series, #53 |
| Await | #56 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 910.5–910.5 | series, #55 |
| Await | #57 ×20 `_animate_turn_order_alongside_defeats` [run_scene.gd:12931](../../scripts/run_scene.gd#L12931) → 20 frame signal(s), `process_frame` from `SceneTree` | 910.5–1235.6 | series, #53 |
| Await | #58 `_animate_turn_order_transition` [run_scene.gd:12805](../../scripts/run_scene.gd#L12805) → 1 frame signal(s), `_playback_frame` from `/root/@TextureRect@929/@SubViewport@930/RunScene/CombatPacing` | 923.9–943.7 | parallel (rail transition), joined by lock path from 910.5 ms, fork 3 |
| Await | #60 `_animate_turn_order_transition` [run_scene.gd:12844](../../scripts/run_scene.gd#L12844) → Tween `reflow_tween.finished` from `Tween`, `finished` | 943.8–1223.9 | parallel (rail transition), joined by lock path from 910.5 ms, fork 3 |
| Fork | `_animate_card_to_pile_fx_and_complete` [run_scene.gd:22150](../../scripts/run_scene.gd#L22150) | 288.0 | fork 1, pile flight, parent #0 |
| Fork | `_animate_death_rewards_and_complete` [run_scene.gd:24242](../../scripts/run_scene.gd#L24242) | 586.8 | fork 2, death rewards, parent #12 |
| Fork | `_animate_turn_order_transition` [run_scene.gd:12923](../../scripts/run_scene.gd#L12923) | 910.0 | fork 3, rail transition, parent #53 |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/@Control@1768` ← scripts/board_aim_focus.gd:_present | 1258.1–1258.1 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@1813` ← scripts/board_aim_focus.gd:_present | 1258.1–1258.1 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@1814` ← scripts/board_aim_focus.gd:_present | 1258.1–1258.1 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice2/@Control@1815` ← scripts/board_aim_focus.gd:_present | 1258.1–1258.1 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@1816` ← scripts/board_aim_focus.gd:_present | 1258.1–1258.1 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice4/@Control@1817` ← scripts/board_aim_focus.gd:_present | 1258.1–1258.1 | 1 changed samples |
| Scene state | board, `BoardUnderlay/CombatBoard [surface_feedback_progress]` ← scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation / scripts/combat_pacing.gd:decorate | 1258.1–1258.1 | 1 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileBackEffect_3_3/TileBurstRear` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 704.7–944.0 | 8 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileFrontEffect_3_3/TileBurstFront` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 704.7–944.0 | 8 changed samples |
| Scene state | caption, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/StageRoot/ActionBanner` ← scripts/run_scene.gd:_set_action_banner | 1258.1–1258.1 | 1 changed samples, visible 687.7–1221.3 ms |
| Scene state | hand, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox` ← scripts/hand_fan_container.gd:_process / scripts/run_scene.gd:_refresh_hand_panel / _begin_hand_close_slide | 1258.1–1258.1 | 1 changed samples |
| Scene state | hand card, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@1628/CardScaleFrame/CardWidget` ← scripts/card_widget.gd:_update_pose / play_ready_wave | 1258.1–1258.1 | 1 changed samples |
| Scene state | hand card, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@1635/CardScaleFrame/CardWidget` ← scripts/card_widget.gd:_update_pose / play_ready_wave | 1258.1–1258.1 | 1 changed samples |
| Scene state | popup, `BoardUnderlay/CombatBoard/HudRenderLayer [+8 @ (3, 3) #1]` ← scripts/floating_combat_text.gd:_animate_damage_entry / _animate_effect_entry | 687.7–872.1 | 12 changed samples, visible 687.7–856.1 ms |
| Scene state | rail, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar` ← scripts/run_scene.gd:_animate_turn_order_transition / _animate_turn_order_shadow_dissolves | 924.2–1258.1 | 20 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1414/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 924.2–924.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1418/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 924.2–924.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1422/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 924.2–924.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1426/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 924.2–924.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1430/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 924.2–924.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1438/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 924.2–924.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1442/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 924.2–924.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1760/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 924.2–924.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1784/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 924.2–924.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1788/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 924.2–924.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1792/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 924.2–924.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1796/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 924.2–924.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1800/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 924.2–924.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1804/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 924.2–924.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1808/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 924.2–924.2 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1812/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 924.2–924.2 | 1 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/CinderDropletCutout_5` ← scripts/cinder_droplet_cutout/renderer.gd pose submission | 687.7–1258.1 | 34 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/CrawlerCutout_4` ← scripts/crawler_cutout/renderer.gd pose submission | 687.7–1258.1 | 34 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/MaquetteCutout_1` ← assets/units/hoarfrost_seer_cutout/renderer.gd pose submission | 722.6–1155.2 | 6 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/ProtagonistCutout` ← scripts/protagonist_cutout/renderer.gd pose submission | 687.7–1258.1 | 34 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [t:fire:(3, 6)]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 722.6–1205.1 | 5 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [t:fire:(5, 5)]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 722.6–1205.1 | 5 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tl]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 687.7–1155.2 | 5 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tr]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 687.7–1155.2 | 5 changed samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@1813 [scripts/board_aim_focus.gd:_present]` | 1258.1–1258.1 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@1814 [scripts/board_aim_focus.gd:_present]` | 1258.1–1258.1 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice2/@Control@1815 [scripts/board_aim_focus.gd:_present]` | 1258.1–1258.1 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@1816 [scripts/board_aim_focus.gd:_present]` | 1258.1–1258.1 | 1 active samples |
| Tween running | `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox [scripts/hand_lock_tint.gd locked tint]` | 1258.1–1258.1 | 1 active samples |
| Tween running | `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar [scripts/run_scene.gd:_turn_order_motion_tween]` | 944.0–1221.3 | 18 active samples |
| Dead time | None ≥100 ms |  | 0.0 ms |
| Gate | #53 `_animate_turn_order_alongside_defeats` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173)<br>#53 → #57 `rail join frames` [run_scene.gd:12931](../../scripts/run_scene.gd#L12931) (325.1 ms)<br>#57 joins #54 [run_scene.gd:12748](../../scripts/run_scene.gd#L12748) for 8.2 ms<br>#57 joins #58 [run_scene.gd:12805](../../scripts/run_scene.gd#L12805) for 19.8 ms<br>#57 joins #60 [run_scene.gd:12844](../../scripts/run_scene.gd#L12844) for 280.1 ms | 908.5–1235.6 | 4.6 ms synchronous work to clear. 18.3 ms from clear to accepted input |

### 8b Back-to-back follow-up

Continue `02-s0-seed12-0-1_3-t7` · `whirlwind_slash` · area hit enemies [4, 5] · hero tile opened movement selection

Lock set 1.1 ms at [run_scene.gd:22116](../../scripts/run_scene.gd#L22116). Final numeric fade 904.8 ms. Lock cleared 1924.0 ms at [run_scene.gd:22233](../../scripts/run_scene.gd#L22233). Input accepted 1950.0 ms.

| Type | Await / scene node and driver | From confirm (ms) | Relation / evidence |
|---|---|---:|---|
| Await | #1 `_play_player_card` [run_scene.gd:22132](../../scripts/run_scene.gd#L22132) → coroutine `_begin_locked_hand_render_cache` | 18.9–19.0 | series, action |
| Await | #2 `_capture_locked_hand_after_slide` [run_scene.gd:10218](../../scripts/run_scene.gd#L10218) → signal `slide_finished` from `/root/@TextureRect@929/@SubViewport@930/RunScene/UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox` | 19.0–138.1 | parallel (hand capture), fork 1 |
| Await | #3 `_play_player_card` [run_scene.gd:22146](../../scripts/run_scene.gd#L22146) → coroutine `_animate_card_play_fx` | 24.6–285.7 | series, action |
| Await | #4 `_animate_card_play_fx` [run_scene.gd:22260](../../scripts/run_scene.gd#L22260) → coroutine `_animate_card_proxy_arc` | 26.4–238.7 | series, #3 |
| Await | #5 `_animate_card_proxy_arc` [run_scene.gd:7370](../../scripts/run_scene.gd#L7370) → Tween `tween.finished` from `Tween`, `finished` | 26.4–238.7 | series, #4 |
| Await | #6 `_capture_locked_hand_after_slide` [run_scene.gd:10220](../../scripts/run_scene.gd#L10220) → coroutine `capture` | 138.1–138.1 | parallel (hand capture), fork 1 |
| Await | #7 `_animate_card_play_fx` [run_scene.gd:22270](../../scripts/run_scene.gd#L22270) → timer `get_tree().create_timer(CARD_PLAY_HOLD_SECONDS * (0.55 if reduced_motion else 1.0)).timeout` (0.040 s left at await) | 238.7–285.7 | series, #3 |
| Await | #8 `_animate_card_to_pile_fx_and_complete` [run_scene.gd:22274](../../scripts/run_scene.gd#L22274) → coroutine `_animate_card_to_pile_fx` | 285.7–621.1 | parallel (pile flight), fork 2 |
| Await | #9 `_animate_card_to_pile_fx` [run_scene.gd:22303](../../scripts/run_scene.gd#L22303) → coroutine `_animate_card_proxy_arc` | 285.8–621.1 | parallel (pile flight), fork 2, #8 |
| Await | #10 `_animate_card_proxy_arc` [run_scene.gd:7370](../../scripts/run_scene.gd#L7370) → Tween `tween.finished` from `Tween`, `finished` | 286.0–621.1 | parallel (pile flight), fork 2, #9 |
| Await | #11 `_play_player_card` [run_scene.gd:22154](../../scripts/run_scene.gd#L22154) → timer `get_tree().create_timer(0.04 if _reduced_motion_enabled() else 0.08).timeout` (0.080 s left at await) | 286.0–369.6 | series, action |
| Await | #12 `_play_player_card` [run_scene.gd:22155](../../scripts/run_scene.gd#L22155) → coroutine `_animate_player_card_resolution` | 369.6–1918.1 | series, action |
| Await | #13 `_animate_player_card_resolution` [run_scene.gd:23423](../../scripts/run_scene.gd#L23423) → coroutine `_animate_player_action_step` | 371.0–1868.2 | series, #12 |
| Await | #14 `_animate_player_action_step` [run_scene.gd:23827](../../scripts/run_scene.gd#L23827) → coroutine `animate_player` | 371.2–371.2 | series, #13 |
| Await | #15 `_animate_player_action_step` [run_scene.gd:24007](../../scripts/run_scene.gd#L24007) → coroutine `prepare` | 371.8–371.8 | series, #13 |
| Await | #16 `_animate_player_action_step` [run_scene.gd:24049](../../scripts/run_scene.gd#L24049) → coroutine `_play_timed_animation_frames` | 373.0–713.9 | series, #13 |
| Await | #17 `_play_timed_animation_frames` [run_scene.gd:23071](../../scripts/run_scene.gd#L23071) → coroutine `_play_sampled_animation_frames` | 373.0–713.9 | series, #16 |
| Await | #18 ×21 `_play_sampled_animation_frames` [run_scene.gd:23107](../../scripts/run_scene.gd#L23107) → 21 frame signal(s), `process_frame` from `SceneTree` (sampler 6 × 0.040 s) | 383.0–713.9 | series, #17 |
| Await | #39 `_animate_player_action_step` [run_scene.gd:24121](../../scripts/run_scene.gd#L24121) → coroutine `_animate_floating_text_presentation` | 714.1–783.9 | series, #13 |
| Await | #40 ×4 `_animate_floating_text_presentation` [run_scene.gd:22924](../../scripts/run_scene.gd#L22924) → 4 frame signal(s), `process_frame` from `SceneTree` | 718.2–780.1 | series, #39 |
| Await | #44 `_animate_death_rewards_and_complete` [run_scene.gd:22706](../../scripts/run_scene.gd#L22706) → coroutine `_animate_death_rewards` | 784.0–1020.3 | parallel (death rewards), fork 3 |
| Await | #45 `_animate_card_play_reward_and_complete` [run_scene.gd:22777](../../scripts/run_scene.gd#L22777) → coroutine `_animate_card_play_reward` | 784.0–1002.6 | parallel (card play reward), joined within death rewards from 959.6 ms, fork 4 |
| Await | #46 `_animate_card_play_reward` [run_scene.gd:22732](../../scripts/run_scene.gd#L22732) → Tween `tween.finished` from `Tween`, `finished` | 784.5–855.5 | parallel (card play reward), fork 4, #45 |
| Await | #47 `_animate_death_rewards` [run_scene.gd:22700](../../scripts/run_scene.gd#L22700) → coroutine `_animate_ember_reward` | 784.6–959.6 | parallel (death rewards), fork 3, #44 |
| Await | #48 `_animate_ember_reward` [run_scene.gd:22782](../../scripts/run_scene.gd#L22782) → coroutine `play` | 784.6–959.6 | parallel (death rewards), fork 3, #47 |
| Await | #49 ×9 `play` [ember_reward_feedback.gd:35](../../scripts/ember_reward_feedback.gd#L35) → 9 frame signal(s), `_playback_frame` from `/root/@TextureRect@929/@SubViewport@930/RunScene/CombatPacing` | 784.8–930.1 | parallel (death rewards), fork 3, #48 |
| Await | #50 `_animate_player_action_step` [run_scene.gd:24243](../../scripts/run_scene.gd#L24243) → coroutine `_animate_turn_order_alongside_defeats` | 784.8–1868.2 | series, #13 |
| Await | #51 `_animate_turn_order_transition` [run_scene.gd:12748](../../scripts/run_scene.gd#L12748) → 1 frame signal(s), `process_frame` from `SceneTree` | 786.8–796.6 | parallel (rail transition), fork 5 |
| Await | #52 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 786.8–1868.2 | series, #50 |
| Await | #53 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 786.8–786.8 | series, #52 |
| Await | #54 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23177](../../scripts/run_scene.gd#L23177) → coroutine `_play_timed_animation_frames` | 786.9–1830.9 | series, #52 |
| Await | #55 `_play_timed_animation_frames` [run_scene.gd:23071](../../scripts/run_scene.gd#L23071) → coroutine `_play_sampled_animation_frames` | 786.9–1830.9 | series, #54 |
| Await | #56 ×63 `_play_sampled_animation_frames` [run_scene.gd:23107](../../scripts/run_scene.gd#L23107) → 63 frame signal(s), `process_frame` from `SceneTree` (sampler 28 × 0.037 s) | 790.4–1830.9 | series, #55 |
| Await | #58 `_animate_turn_order_transition` [run_scene.gd:12764](../../scripts/run_scene.gd#L12764) → timer `get_tree().create_timer(TURN_ORDER_DEFEAT_ECHO_DELAY_SECONDS).timeout` (0.160 s left at await) | 796.7–959.3 | parallel (rail transition), fork 5 |
| Await | #66 `_animate_card_play_reward` [run_scene.gd:22737](../../scripts/run_scene.gd#L22737) → Tween `settle.finished` from `Tween`, `finished` | 855.5–1002.6 | parallel (card play reward), joined within death rewards from 959.6 ms, fork 4, #45 |
| Await | #75 `play` [ember_reward_feedback.gd:41](../../scripts/ember_reward_feedback.gd#L41) → Tween `finished` from `Tween`, `finished` | 930.1–959.6 | parallel (death rewards), fork 3, #48 |
| Await | #78 `_animate_turn_order_transition` [run_scene.gd:12794](../../scripts/run_scene.gd#L12794) → coroutine `_animate_turn_order_shadow_dissolves` | 959.5–1533.3 | parallel (rail transition), fork 5 |
| Await | #79 ×35 `_animate_turn_order_shadow_dissolves` [run_scene.gd:12655](../../scripts/run_scene.gd#L12655) → 35 frame signal(s), `_playback_frame` from `/root/@TextureRect@929/@SubViewport@930/RunScene/CombatPacing` | 959.6–1533.2 | parallel (rail transition), fork 5, #78 |
| Await | #80 ×4 `_animate_death_rewards` [run_scene.gd:22702](../../scripts/run_scene.gd#L22702) → 4 frame signal(s), `_playback_frame` from `/root/@TextureRect@929/@SubViewport@930/RunScene/CombatPacing` | 959.6–1020.3 | parallel (death rewards), fork 3, #44 |
| Await | #153 `_animate_turn_order_transition` [run_scene.gd:12805](../../scripts/run_scene.gd#L12805) → 1 frame signal(s), `_playback_frame` from `/root/@TextureRect@929/@SubViewport@930/RunScene/CombatPacing` | 1536.2–1561.8 | parallel (rail transition), fork 5 |
| Await | #155 `_animate_turn_order_transition` [run_scene.gd:12844](../../scripts/run_scene.gd#L12844) → Tween `reflow_tween.finished` from `Tween`, `finished` | 1561.9–1842.1 | parallel (rail transition), fork 5 |
| Await | #172 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23184](../../scripts/run_scene.gd#L23184) → timer `settle.timeout` (0.040 s left at await) | 1835.5–1868.2 | series, #52 |
| Await | #173 `_animate_player_action_step` [run_scene.gd:24246](../../scripts/run_scene.gd#L24246) → coroutine `_animate_board_pickup_acquisitions` | 1868.2–1868.2 | series, #13 |
| Await | #174 `_animate_player_card_resolution` [run_scene.gd:23433](../../scripts/run_scene.gd#L23433) → coroutine `_finish_player_popup_timeline` | 1868.3–1868.3 | series, #12 |
| Await | #175 `_animate_player_card_resolution` [run_scene.gd:23435](../../scripts/run_scene.gd#L23435) → timer `get_tree().create_timer(0.04).timeout` (0.040 s left at await) | 1869.4–1918.0 | series, #12 |
| Await | #176 `_play_player_card` [run_scene.gd:22168](../../scripts/run_scene.gd#L22168) → coroutine `_animate_enemy_loss_feedback_between_states` | 1918.2–1918.3 | series, action |
| Await | #177 `_play_player_card` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173) → coroutine `_animate_turn_order_alongside_defeats` | 1918.3–1919.3 | series, action |
| Await | #178 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 1919.2–1919.3 | series, #177 |
| Await | #179 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 1919.2–1919.2 | series, #178 |
| Fork | `_capture_locked_hand_after_slide` [run_scene.gd:10213](../../scripts/run_scene.gd#L10213) | 19.0 | fork 1, hand capture, parent #1 |
| Fork | `_animate_card_to_pile_fx_and_complete` [run_scene.gd:22150](../../scripts/run_scene.gd#L22150) | 285.7 | fork 2, pile flight, parent #0 |
| Fork | `_animate_death_rewards_and_complete` [run_scene.gd:24242](../../scripts/run_scene.gd#L24242) | 784.0 | fork 3, death rewards, parent #13 |
| Fork | `_animate_card_play_reward_and_complete` [run_scene.gd:22698](../../scripts/run_scene.gd#L22698) | 784.0 | fork 4, card play reward, parent #44 |
| Fork | `_animate_turn_order_transition` [run_scene.gd:12923](../../scripts/run_scene.gd#L12923) | 786.2 | fork 5, rail transition, parent #50 |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/@Control@1598` ← scripts/board_aim_focus.gd:_present | 1806.9–1806.9 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/@Control@1600` ← scripts/board_aim_focus.gd:_present | 1806.9–1806.9 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/@Control@1602` ← scripts/board_aim_focus.gd:_present | 1806.9–1806.9 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/@Control@1604` ← scripts/board_aim_focus.gd:_present | 1806.9–1806.9 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/@Control@1768` ← scripts/board_aim_focus.gd:_present | 1806.9–1947.6 | 2 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@1883` ← scripts/board_aim_focus.gd:_present | 1947.6–1947.6 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@1862` ← scripts/board_aim_focus.gd:_present | 1806.9–1806.9 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@1884` ← scripts/board_aim_focus.gd:_present | 1947.6–1947.6 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@1863` ← scripts/board_aim_focus.gd:_present | 1806.9–1806.9 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@1864` ← scripts/board_aim_focus.gd:_present | 1806.9–1806.9 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@1865` ← scripts/board_aim_focus.gd:_present | 1806.9–1806.9 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@1866` ← scripts/board_aim_focus.gd:_present | 1806.9–1806.9 | 1 changed samples |
| Scene state | board, `BoardUnderlay/CombatBoard [surface_feedback_progress]` ← scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation / scripts/combat_pacing.gd:decorate | 1947.6–1947.6 | 1 changed samples |
| Scene state | board dissolve, `BoardUnderlay/CombatBoard/SceneTile_2_3/EnemyShadowDissolve_5` ← scripts/combat_board_view.gd:_sync_enemy_shadow_dissolve_effects | 904.8–1835.7 | 26 changed samples |
| Scene state | board dissolve, `BoardUnderlay/CombatBoard/SceneTile_4_3/EnemyShadowDissolve_4` ← scripts/combat_board_view.gd:_sync_enemy_shadow_dissolve_effects | 904.8–1835.7 | 26 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileBackEffect_2_3/TileBurstRear` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 904.8–1061.6 | 6 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileBackEffect_3_2/TileBurstRear` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 904.8–1094.8 | 7 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileBackEffect_4_3/TileBurstRear` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 904.8–1028.3 | 5 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileFrontEffect_2_3/TileBurstFront` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 904.8–1061.6 | 6 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileFrontEffect_3_2/TileBurstFront` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 904.8–1094.8 | 7 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileFrontEffect_4_3/TileBurstFront` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 904.8–1028.3 | 5 changed samples |
| Scene state | caption, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/StageRoot/ActionBanner` ← scripts/run_scene.gd:_set_action_banner | 1947.6–1947.6 | 1 changed samples, visible 904.8–1915.8 ms |
| Scene state | counter, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/TopBar/StatsLabel` ← scripts/run_scene.gd:_animate_card_play_reward / scripts/ember_reward_feedback.gd:play | 904.8–962.0 | 5 changed samples |
| Scene state | counter, `UiLayer/UiRoot/CardPlayMeter` ← scripts/run_scene.gd:_animate_card_play_reward / scripts/ember_reward_feedback.gd:play | 904.8–1536.4 | 9 changed samples |
| Scene state | counter, `UiLayer/UiRoot/CardPlayMeter/CardPlayMeterContent/@Label@1403` ← scripts/run_scene.gd:_animate_card_play_reward / scripts/ember_reward_feedback.gd:play | 904.8–1536.4 | 9 changed samples |
| Scene state | hand, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox` ← scripts/hand_fan_container.gd:_process / scripts/run_scene.gd:_refresh_hand_panel / _begin_hand_close_slide | 1947.6–1947.6 | 1 changed samples |
| Scene state | hand card, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@1613/CardScaleFrame/CardWidget` ← scripts/card_widget.gd:_update_pose / play_ready_wave | 1947.6–1947.6 | 1 changed samples |
| Scene state | hand card, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@1635/CardScaleFrame/CardWidget` ← scripts/card_widget.gd:_update_pose / play_ready_wave | 1947.6–1947.6 | 1 changed samples |
| Scene state | intent tab, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@1883/IntentTab_enemy_1` ← scripts/intent_badges.gd:TabWindow.configure | 1947.6–1947.6 | 1 changed samples |
| Scene state | popup, `BoardUnderlay/CombatBoard/HudRenderLayer [−4 @ (4, 3) #1]` ← scripts/floating_combat_text.gd:_animate_damage_entry / _animate_effect_entry | 904.8–1055.1 | 6 changed samples, visible 904.8–1028.3 ms |
| Scene state | popup, `BoardUnderlay/CombatBoard/HudRenderLayer [−5 @ (2, 3) #1]` ← scripts/floating_combat_text.gd:_animate_damage_entry / _animate_effect_entry | 904.8–1055.1 | 6 changed samples, visible 904.8–1028.3 ms |
| Scene state | rail, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar` ← scripts/run_scene.gd:_animate_turn_order_transition / _animate_turn_order_shadow_dissolves | 1536.4–1849.0 | 20 changed samples |
| Scene state | rail dissolve, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1788/TurnOrderShadowDissolve` ← scripts/run_scene.gd:_animate_turn_order_transition / _animate_turn_order_shadow_dissolves | 962.0–1536.4 | 35 changed samples |
| Scene state | rail dissolve, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1792/TurnOrderShadowDissolve` ← scripts/run_scene.gd:_animate_turn_order_transition / _animate_turn_order_shadow_dissolves | 962.0–1536.4 | 35 changed samples |
| Scene state | rail dissolve, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1804/TurnOrderShadowDissolve` ← scripts/run_scene.gd:_animate_turn_order_transition / _animate_turn_order_shadow_dissolves | 962.0–1536.4 | 35 changed samples |
| Scene state | rail dissolve, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1808/TurnOrderShadowDissolve` ← scripts/run_scene.gd:_animate_turn_order_transition / _animate_turn_order_shadow_dissolves | 962.0–1536.4 | 35 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1784/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1536.4–1536.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1788/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1479.8–1479.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1792/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1479.8–1479.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1800/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1536.4–1536.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1804/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1479.8–1479.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1808/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1479.8–1479.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1812/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1536.4–1536.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1828/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1536.4–1536.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1870/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1536.4–1536.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1874/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1536.4–1536.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1878/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1536.4–1536.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@1882/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1536.4–1536.4 | 1 changed samples |
| Scene state | reward label, `UiLayer/UiRoot/CardFxLayer/EmberGainLabel` ← scripts/ember_reward_feedback.gd:_spawn_gain_label | 904.8–962.0 | 5 changed samples |
| Scene state | unit placement, `BoardUnderlay/CombatBoard [enemy_4]` ← scripts/run_scene.gd:_animate_actor_along_path / _animate_defeats_and_terrain_destruction / scripts/combat_pacing.gd:decorate | 904.8–1835.7 | 26 changed samples |
| Scene state | unit placement, `BoardUnderlay/CombatBoard [enemy_5]` ← scripts/run_scene.gd:_animate_actor_along_path / _animate_defeats_and_terrain_destruction / scripts/combat_pacing.gd:decorate | 904.8–1835.7 | 26 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/CinderDropletCutout_5` ← scripts/cinder_droplet_cutout/renderer.gd pose submission | 904.8–1835.7 | 16 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/CrawlerCutout_4` ← scripts/crawler_cutout/renderer.gd pose submission | 904.8–1835.7 | 16 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/MaquetteCutout_1` ← assets/units/hoarfrost_seer_cutout/renderer.gd pose submission | 986.2–1915.8 | 11 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/ProtagonistCutout` ← scripts/protagonist_cutout/renderer.gd pose submission | 904.8–1947.6 | 63 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [t:fire:(3, 6)]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 916.3–1883.2 | 9 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [t:fire:(5, 5)]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 916.3–1883.2 | 9 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tl]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 962.0–1897.4 | 9 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tr]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 962.0–1897.4 | 9 changed samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@1883 [scripts/board_aim_focus.gd:_present]` | 1947.6–1947.6 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@1862 [scripts/board_aim_focus.gd:_present]` | 904.8–952.5 | 4 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@1863 [scripts/board_aim_focus.gd:_present]` | 904.8–952.5 | 4 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@1864 [scripts/board_aim_focus.gd:_present]` | 904.8–952.5 | 4 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@1865 [scripts/board_aim_focus.gd:_present]` | 904.8–952.5 | 4 active samples |
| Tween running | `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox [scripts/hand_lock_tint.gd locked tint]` | 1947.6–1947.6 | 1 active samples |
| Tween running | `UiLayer/UiRoot/Backdrop/Margin/MainVBox/TopBar/StatsLabel [scripts/ember_reward_feedback.gd:108]` | 904.8–952.5 | 4 active samples |
| Tween running | `UiLayer/UiRoot/CardFxLayer/EmberGainLabel [scripts/ember_reward_feedback.gd:92]` | 904.8–952.5 | 4 active samples |
| Tween running | `UiLayer/UiRoot/CardPlayMeter [scripts/run_scene.gd:22736]` | 904.8–995.5 | 7 active samples |
| Tween running | `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar [scripts/run_scene.gd:_turn_order_motion_tween]` | 1562.1–1835.7 | 18 active samples |
| Dead time | None ≥100 ms |  | 0.0 ms |
| Gate | #12 `_animate_player_card_resolution` [run_scene.gd:22155](../../scripts/run_scene.gd#L22155)<br>#12 → #13 `_animate_player_action_step` [run_scene.gd:23423](../../scripts/run_scene.gd#L23423) (1497.2 ms)<br>#13 → #16 `_play_timed_animation_frames` [run_scene.gd:24049](../../scripts/run_scene.gd#L24049) (340.9 ms)<br>#16 → #17 `_play_sampled_animation_frames` [run_scene.gd:23071](../../scripts/run_scene.gd#L23071) (340.9 ms)<br>#17 → #18 `get_tree().process_frame` [run_scene.gd:23107](../../scripts/run_scene.gd#L23107) (330.9 ms)<br>#13 → #39 `_animate_floating_text_presentation` [run_scene.gd:24121](../../scripts/run_scene.gd#L24121) (69.9 ms)<br>#39 → #40 `floating feedback frames` [run_scene.gd:22924](../../scripts/run_scene.gd#L22924) (61.9 ms)<br>#13 → #50 `_animate_turn_order_alongside_defeats` [run_scene.gd:24243](../../scripts/run_scene.gd#L24243) (1083.4 ms)<br>#50 → #52 `_animate_defeats_and_terrain_destruction` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) (1081.4 ms)<br>#52 → #54 `_play_timed_animation_frames` [run_scene.gd:23177](../../scripts/run_scene.gd#L23177) (1044.0 ms)<br>#54 → #55 `_play_sampled_animation_frames` [run_scene.gd:23071](../../scripts/run_scene.gd#L23071) (1044.0 ms)<br>#55 → #56 `get_tree().process_frame` [run_scene.gd:23107](../../scripts/run_scene.gd#L23107) (1040.4 ms)<br>#52 → #172 `death settle timer` [run_scene.gd:23184](../../scripts/run_scene.gd#L23184) (32.7 ms)<br>#12 → #175 `post-action settle timer` [run_scene.gd:23435](../../scripts/run_scene.gd#L23435) (48.6 ms) | 369.6–1918.1 | 6.0 ms synchronous work to clear. 25.9 ms from clear to accepted input |

### 2 Single-target ranged

Continue `05-s2-seed1-2-9_-7-t2` · `dull_bolt` · ranged hit enemy 3 · patch_up entered card selection

Lock set 3.6 ms at [run_scene.gd:22116](../../scripts/run_scene.gd#L22116). Final numeric fade 1133.7 ms. Lock cleared 1703.4 ms at [run_scene.gd:22233](../../scripts/run_scene.gd#L22233). Input accepted 1724.5 ms.

| Type | Await / scene node and driver | From confirm (ms) | Relation / evidence |
|---|---|---:|---|
| Await | #1 `_play_player_card` [run_scene.gd:22132](../../scripts/run_scene.gd#L22132) → coroutine `_begin_locked_hand_render_cache` | 27.5–27.5 | series, action |
| Await | #2 `_play_player_card` [run_scene.gd:22146](../../scripts/run_scene.gd#L22146) → coroutine `_animate_card_play_fx` | 38.2–300.7 | series, action |
| Await | #3 `_animate_card_play_fx` [run_scene.gd:22260](../../scripts/run_scene.gd#L22260) → coroutine `_animate_card_proxy_arc` | 40.0–249.8 | series, #2 |
| Await | #4 `_animate_card_proxy_arc` [run_scene.gd:7370](../../scripts/run_scene.gd#L7370) → Tween `tween.finished` from `Tween`, `finished` | 40.0–249.8 | series, #3 |
| Await | #5 `_begin_locked_hand_render_cache` [run_scene.gd:10215](../../scripts/run_scene.gd#L10215) → coroutine `capture` | 202.9–202.9 | parallel (deferred hand capture), action |
| Await | #6 `_animate_card_play_fx` [run_scene.gd:22270](../../scripts/run_scene.gd#L22270) → timer `get_tree().create_timer(CARD_PLAY_HOLD_SECONDS * (0.55 if reduced_motion else 1.0)).timeout` (0.040 s left at await) | 249.8–300.7 | series, #2 |
| Await | #7 `_animate_card_to_pile_fx_and_complete` [run_scene.gd:22274](../../scripts/run_scene.gd#L22274) → coroutine `_animate_card_to_pile_fx` | 300.7–537.6 | parallel (pile flight), fork 1 |
| Await | #8 `_animate_card_to_pile_fx` [run_scene.gd:22303](../../scripts/run_scene.gd#L22303) → coroutine `_animate_card_proxy_arc` | 300.9–537.5 | parallel (pile flight), fork 1, #7 |
| Await | #9 `_animate_card_proxy_arc` [run_scene.gd:7370](../../scripts/run_scene.gd#L7370) → Tween `tween.finished` from `Tween`, `finished` | 301.0–537.5 | parallel (pile flight), fork 1, #8 |
| Await | #10 `_play_player_card` [run_scene.gd:22154](../../scripts/run_scene.gd#L22154) → timer `get_tree().create_timer(0.04 if _reduced_motion_enabled() else 0.08).timeout` (0.080 s left at await) | 301.0–382.4 | series, action |
| Await | #11 `_play_player_card` [run_scene.gd:22155](../../scripts/run_scene.gd#L22155) → coroutine `_animate_player_card_resolution` | 382.4–1366.3 | series, action |
| Await | #12 `_animate_player_card_resolution` [run_scene.gd:23423](../../scripts/run_scene.gd#L23423) → coroutine `_animate_player_action_step` | 384.4–1067.6 | series, #11 |
| Await | #13 `_animate_player_action_step` [run_scene.gd:23827](../../scripts/run_scene.gd#L23827) → coroutine `animate_player` | 384.7–384.7 | series, #12 |
| Await | #14 `_animate_player_action_step` [run_scene.gd:24007](../../scripts/run_scene.gd#L24007) → coroutine `prepare` | 385.2–596.8 | series, #12 |
| Await | #15 `prepare` [protagonist_cutout/ranged_action.gd:36](../../scripts/protagonist_cutout/ranged_action.gd#L36) → coroutine `_play_timed_animation_frames` | 385.3–596.8 | series, #14 |
| Await | #16 `_play_timed_animation_frames` [run_scene.gd:23071](../../scripts/run_scene.gd#L23071) → coroutine `_play_sampled_animation_frames` | 385.3–596.8 | series, #15 |
| Await | #17 ×13 `_play_sampled_animation_frames` [run_scene.gd:23107](../../scripts/run_scene.gd#L23107) → 13 frame signal(s), `process_frame` from `SceneTree` (sampler 12 × 0.017 s) | 391.6–596.7 | series, #16 |
| Await | #30 `_animate_player_action_step` [run_scene.gd:24049](../../scripts/run_scene.gd#L24049) → coroutine `_play_timed_animation_frames` | 597.8–928.9 | series, #12 |
| Await | #31 `_play_timed_animation_frames` [run_scene.gd:23071](../../scripts/run_scene.gd#L23071) → coroutine `_play_sampled_animation_frames` | 597.8–928.9 | series, #30 |
| Await | #32 ×20 `_play_sampled_animation_frames` [run_scene.gd:23107](../../scripts/run_scene.gd#L23107) → 20 frame signal(s), `process_frame` from `SceneTree` (sampler 6 × 0.040 s) | 601.0–928.9 | series, #31 |
| Await | #52 `_animate_player_action_step` [run_scene.gd:24121](../../scripts/run_scene.gd#L24121) → coroutine `_animate_floating_text_presentation` | 929.1–1066.6 | series, #12 |
| Await | #53 ×8 `_animate_floating_text_presentation` [run_scene.gd:22924](../../scripts/run_scene.gd#L22924) → 8 frame signal(s), `process_frame` from `SceneTree` | 933.8–1063.3 | series, #52 |
| Await | #61 `_animate_death_rewards_and_complete` [run_scene.gd:22706](../../scripts/run_scene.gd#L22706) → coroutine `_animate_death_rewards` | 1066.6–1066.6 | parallel (death rewards), fork 2 |
| Await | #62 `_animate_player_action_step` [run_scene.gd:24243](../../scripts/run_scene.gd#L24243) → coroutine `_animate_turn_order_alongside_defeats` | 1066.6–1067.6 | series, #12 |
| Await | #63 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 1067.5–1067.6 | series, #62 |
| Await | #64 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 1067.5–1067.6 | series, #63 |
| Await | #65 `_animate_player_action_step` [run_scene.gd:24246](../../scripts/run_scene.gd#L24246) → coroutine `_animate_board_pickup_acquisitions` | 1067.6–1067.6 | series, #12 |
| Await | #66 `_animate_player_card_resolution` [run_scene.gd:23433](../../scripts/run_scene.gd#L23433) → coroutine `_finish_player_popup_timeline` | 1067.6–1332.3 | series, #11 |
| Await | #67 ×16 `_finish_player_popup_timeline` [run_scene.gd:22840](../../scripts/run_scene.gd#L22840) → 16 frame signal(s), `process_frame` from `SceneTree` | 1071.0–1332.2 | series, #66 |
| Await | #83 `_animate_player_card_resolution` [run_scene.gd:23435](../../scripts/run_scene.gd#L23435) → timer `get_tree().create_timer(0.04).timeout` (0.040 s left at await) | 1333.5–1366.3 | series, #11 |
| Await | #84 `_play_player_card` [run_scene.gd:22168](../../scripts/run_scene.gd#L22168) → coroutine `_animate_enemy_loss_feedback_between_states` | 1366.5–1366.5 | series, action |
| Await | #85 `_play_player_card` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173) → coroutine `_animate_turn_order_alongside_defeats` | 1366.5–1698.2 | series, action |
| Await | #86 `_animate_turn_order_transition` [run_scene.gd:12748](../../scripts/run_scene.gd#L12748) → 1 frame signal(s), `process_frame` from `SceneTree` | 1372.5–1388.3 | parallel (rail transition), joined by lock path from 1372.6 ms, fork 3 |
| Await | #87 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 1372.5–1372.6 | series, #85 |
| Await | #88 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 1372.5–1372.5 | series, #87 |
| Await | #89 ×20 `_animate_turn_order_alongside_defeats` [run_scene.gd:12931](../../scripts/run_scene.gd#L12931) → 20 frame signal(s), `process_frame` from `SceneTree` | 1372.6–1698.2 | series, #85 |
| Await | #90 `_animate_turn_order_transition` [run_scene.gd:12805](../../scripts/run_scene.gd#L12805) → 1 frame signal(s), `_playback_frame` from `/root/@TextureRect@1897/@SubViewport@1898/RunScene/CombatPacing` | 1393.2–1413.3 | parallel (rail transition), joined by lock path from 1372.6 ms, fork 3 |
| Await | #92 `_animate_turn_order_transition` [run_scene.gd:12844](../../scripts/run_scene.gd#L12844) → Tween `reflow_tween.finished` from `Tween`, `finished` | 1413.4–1688.8 | parallel (rail transition), joined by lock path from 1372.6 ms, fork 3 |
| Fork | `_animate_card_to_pile_fx_and_complete` [run_scene.gd:22150](../../scripts/run_scene.gd#L22150) | 300.7 | fork 1, pile flight, parent #0 |
| Fork | `_animate_death_rewards_and_complete` [run_scene.gd:24242](../../scripts/run_scene.gd#L24242) | 1066.6 | fork 2, death rewards, parent #12 |
| Fork | `_animate_turn_order_transition` [run_scene.gd:12923](../../scripts/run_scene.gd#L12923) | 1367.8 | fork 3, rail transition, parent #85 |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/@Control@2777` ← scripts/board_aim_focus.gd:_present | 1723.8–1723.8 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@2842` ← scripts/board_aim_focus.gd:_present | 1723.8–1723.8 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@2843` ← scripts/board_aim_focus.gd:_present | 1723.8–1723.8 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice2/@Control@2844` ← scripts/board_aim_focus.gd:_present | 1723.8–1723.8 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@2845` ← scripts/board_aim_focus.gd:_present | 1723.8–1723.8 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice4/@Control@2846` ← scripts/board_aim_focus.gd:_present | 1723.8–1723.8 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice5/@Control@2847` ← scripts/board_aim_focus.gd:_present | 1723.8–1723.8 | 1 changed samples |
| Scene state | board, `BoardUnderlay/CombatBoard [surface_feedback_progress]` ← scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation / scripts/combat_pacing.gd:decorate | 1723.8–1723.8 | 1 changed samples |
| Scene state | caption, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/StageRoot/ActionBanner` ← scripts/run_scene.gd:_set_action_banner | 1723.8–1723.8 | 1 changed samples, visible 1133.7–1685.2 ms |
| Scene state | hand, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox` ← scripts/hand_fan_container.gd:_process / scripts/run_scene.gd:_refresh_hand_panel / _begin_hand_close_slide | 1723.8–1723.8 | 1 changed samples |
| Scene state | hand card, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@2625/CardScaleFrame/CardWidget` ← scripts/card_widget.gd:_update_pose / play_ready_wave | 1723.8–1723.8 | 1 changed samples |
| Scene state | popup, `BoardUnderlay/CombatBoard/HudRenderLayer [−4 @ (6, 3) #1]` ← scripts/floating_combat_text.gd:_animate_damage_entry / _animate_effect_entry | 1133.7–1299.6 | 11 changed samples, visible 1133.7–1285.2 ms |
| Scene state | rail, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar` ← scripts/run_scene.gd:_animate_turn_order_transition / _animate_turn_order_shadow_dissolves | 1393.5–1723.8 | 20 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@2394/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1393.5–1393.5 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@2398/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1393.5–1393.5 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@2402/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1393.5–1393.5 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@2406/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1393.5–1393.5 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@2414/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1393.5–1393.5 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@2418/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1393.5–1393.5 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@2422/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1393.5–1393.5 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@2741/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1393.5–1393.5 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@2813/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1393.5–1393.5 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@2817/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1393.5–1393.5 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@2821/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1393.5–1393.5 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@2825/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1393.5–1393.5 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@2829/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1393.5–1393.5 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@2833/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1393.5–1393.5 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@2837/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1393.5–1393.5 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@2841/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1393.5–1393.5 | 1 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/CinderOozeCutout_1` ← scripts/cinder_ooze_cutout/renderer.gd pose submission | 1133.7–1723.8 | 35 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/MaquetteCutout_2` ← assets/units/arc_thrall_cutout/renderer.gd pose submission | 1152.2–1652.1 | 6 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/MaquetteCutout_3` ← assets/units/arc_thrall_cutout/renderer.gd pose submission | 1133.7–1652.1 | 16 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/ProtagonistCutout` ← scripts/protagonist_cutout/renderer.gd pose submission | 1133.7–1723.8 | 35 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [t:fire:(3, 6)]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 1185.9–1652.1 | 5 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [t:fire:(4, 5)]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 1185.9–1652.1 | 5 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tl]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 1133.7–1601.3 | 5 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tr]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 1133.7–1601.3 | 5 changed samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@2842 [scripts/board_aim_focus.gd:_present]` | 1723.8–1723.8 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@2843 [scripts/board_aim_focus.gd:_present]` | 1723.8–1723.8 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice2/@Control@2844 [scripts/board_aim_focus.gd:_present]` | 1723.8–1723.8 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@2845 [scripts/board_aim_focus.gd:_present]` | 1723.8–1723.8 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice4/@Control@2846 [scripts/board_aim_focus.gd:_present]` | 1723.8–1723.8 | 1 active samples |
| Tween running | `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox [scripts/hand_lock_tint.gd locked tint]` | 1723.8–1723.8 | 1 active samples |
| Tween running | `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar [scripts/run_scene.gd:_turn_order_motion_tween]` | 1413.6–1685.2 | 18 active samples |
| Dead time | None ≥100 ms |  | 0.0 ms |
| Gate | #85 `_animate_turn_order_alongside_defeats` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173)<br>#85 → #89 `rail join frames` [run_scene.gd:12931](../../scripts/run_scene.gd#L12931) (325.6 ms)<br>#89 joins #86 [run_scene.gd:12748](../../scripts/run_scene.gd#L12748) for 15.8 ms<br>#89 joins #90 [run_scene.gd:12805](../../scripts/run_scene.gd#L12805) for 20.0 ms<br>#89 joins #92 [run_scene.gd:12844](../../scripts/run_scene.gd#L12844) for 275.4 ms | 1366.5–1698.2 | 5.2 ms synchronous work to clear. 21.1 ms from clear to accepted input |

### 6 Movement card

Continue `05-s2-seed1-2-9_-7-t2` · `guarded_step` · card moved hero (5, 2) → (5, 3) · patch_up entered card selection

Lock set 6.5 ms at [run_scene.gd:22116](../../scripts/run_scene.gd#L22116). Final numeric fade 1270.2 ms. Lock cleared 1819.0 ms at [run_scene.gd:22233](../../scripts/run_scene.gd#L22233). Input accepted 1836.0 ms.

| Type | Await / scene node and driver | From confirm (ms) | Relation / evidence |
|---|---|---:|---|
| Await | #1 `_play_player_card` [run_scene.gd:22132](../../scripts/run_scene.gd#L22132) → coroutine `_begin_locked_hand_render_cache` | 22.4–22.4 | series, action |
| Await | #2 `_play_player_card` [run_scene.gd:22146](../../scripts/run_scene.gd#L22146) → coroutine `_animate_card_play_fx` | 27.0–284.4 | series, action |
| Await | #3 `_animate_card_play_fx` [run_scene.gd:22260](../../scripts/run_scene.gd#L22260) → coroutine `_animate_card_proxy_arc` | 28.7–235.1 | series, #2 |
| Await | #4 `_animate_card_proxy_arc` [run_scene.gd:7370](../../scripts/run_scene.gd#L7370) → Tween `tween.finished` from `Tween`, `finished` | 28.8–235.1 | series, #3 |
| Await | #5 `_begin_locked_hand_render_cache` [run_scene.gd:10215](../../scripts/run_scene.gd#L10215) → coroutine `capture` | 189.7–189.7 | parallel (deferred hand capture), action |
| Await | #6 `_animate_card_play_fx` [run_scene.gd:22270](../../scripts/run_scene.gd#L22270) → timer `get_tree().create_timer(CARD_PLAY_HOLD_SECONDS * (0.55 if reduced_motion else 1.0)).timeout` (0.040 s left at await) | 235.1–284.3 | series, #2 |
| Await | #7 `_animate_card_to_pile_fx_and_complete` [run_scene.gd:22274](../../scripts/run_scene.gd#L22274) → coroutine `_animate_card_to_pile_fx` | 284.4–525.4 | parallel (pile flight), fork 1 |
| Await | #8 `_animate_card_to_pile_fx` [run_scene.gd:22303](../../scripts/run_scene.gd#L22303) → coroutine `_animate_card_proxy_arc` | 284.5–525.3 | parallel (pile flight), fork 1, #7 |
| Await | #9 `_animate_card_proxy_arc` [run_scene.gd:7370](../../scripts/run_scene.gd#L7370) → Tween `tween.finished` from `Tween`, `finished` | 284.6–525.3 | parallel (pile flight), fork 1, #8 |
| Await | #10 `_play_player_card` [run_scene.gd:22154](../../scripts/run_scene.gd#L22154) → timer `get_tree().create_timer(0.04 if _reduced_motion_enabled() else 0.08).timeout` (0.080 s left at await) | 284.6–365.3 | series, action |
| Await | #11 `_play_player_card` [run_scene.gd:22155](../../scripts/run_scene.gd#L22155) → coroutine `_animate_player_card_resolution` | 365.3–1488.5 | series, action |
| Await | #12 `_animate_player_card_resolution` [run_scene.gd:23423](../../scripts/run_scene.gd#L23423) → coroutine `_animate_player_action_step` | 368.4–955.9 | series, #11 |
| Await | #13 `_animate_player_action_step` [run_scene.gd:23827](../../scripts/run_scene.gd#L23827) → coroutine `animate_player` | 368.7–368.7 | series, #12 |
| Await | #14 `_animate_player_action_step` [run_scene.gd:23868](../../scripts/run_scene.gd#L23868) → coroutine `_animate_player_move_path` | 369.9–899.5 | series, #12 |
| Await | #15 `_animate_player_move_path` [run_scene.gd:25416](../../scripts/run_scene.gd#L25416) → coroutine `_animate_actor_along_path` | 370.0–899.5 | series, #14 |
| Await | #16 `_animate_actor_along_path` [run_scene.gd:25689](../../scripts/run_scene.gd#L25689) → coroutine `_play_timed_animation_frames` | 370.1–899.5 | series, #15 |
| Await | #17 `_play_timed_animation_frames` [run_scene.gd:23071](../../scripts/run_scene.gd#L23071) → coroutine `_play_sampled_animation_frames` | 370.1–899.5 | series, #16 |
| Await | #18 ×32 `_play_sampled_animation_frames` [run_scene.gd:23107](../../scripts/run_scene.gd#L23107) → 32 frame signal(s), `process_frame` from `SceneTree` (sampler 31 × 0.017 s) | 376.9–899.4 | series, #17 |
| Await | #50 `_animate_player_action_step` [run_scene.gd:23873](../../scripts/run_scene.gd#L23873) → timer `get_tree().create_timer(0.06).timeout` (0.060 s left at await) | 909.4–954.8 | series, #12 |
| Await | #51 `_animate_player_action_step` [run_scene.gd:23874](../../scripts/run_scene.gd#L23874) → coroutine `_animate_player_ground_result` | 954.8–954.8 | series, #12 |
| Await | #52 `_animate_death_rewards_and_complete` [run_scene.gd:22706](../../scripts/run_scene.gd#L22706) → coroutine `_animate_death_rewards` | 954.8–954.8 | parallel (death rewards), fork 2 |
| Await | #53 `_animate_player_action_step` [run_scene.gd:24243](../../scripts/run_scene.gd#L24243) → coroutine `_animate_turn_order_alongside_defeats` | 954.8–955.9 | series, #12 |
| Await | #54 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 955.8–955.9 | series, #53 |
| Await | #55 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 955.8–955.8 | series, #54 |
| Await | #56 `_animate_player_action_step` [run_scene.gd:24246](../../scripts/run_scene.gd#L24246) → coroutine `_animate_board_pickup_acquisitions` | 955.9–955.9 | series, #12 |
| Await | #57 `_animate_player_card_resolution` [run_scene.gd:23423](../../scripts/run_scene.gd#L23423) → coroutine `_animate_player_action_step` | 956.3–1169.2 | series, #11 |
| Await | #58 `_animate_player_action_step` [run_scene.gd:23827](../../scripts/run_scene.gd#L23827) → coroutine `animate_player` | 956.6–956.6 | series, #57 |
| Await | #59 `_animate_player_action_step` [run_scene.gd:24159](../../scripts/run_scene.gd#L24159) → coroutine `_animate_floating_text_presentation` | 956.9–1167.8 | series, #57 |
| Await | #60 ×13 `_animate_floating_text_presentation` [run_scene.gd:22924](../../scripts/run_scene.gd#L22924) → 13 frame signal(s), `process_frame` from `SceneTree` | 962.7–1165.7 | series, #59 |
| Await | #73 `_animate_death_rewards_and_complete` [run_scene.gd:22706](../../scripts/run_scene.gd#L22706) → coroutine `_animate_death_rewards` | 1167.8–1167.8 | parallel (death rewards), fork 3 |
| Await | #74 `_animate_player_action_step` [run_scene.gd:24243](../../scripts/run_scene.gd#L24243) → coroutine `_animate_turn_order_alongside_defeats` | 1167.8–1169.1 | series, #57 |
| Await | #75 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 1169.1–1169.1 | series, #74 |
| Await | #76 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 1169.1–1169.1 | series, #75 |
| Await | #77 `_animate_player_action_step` [run_scene.gd:24246](../../scripts/run_scene.gd#L24246) → coroutine `_animate_board_pickup_acquisitions` | 1169.1–1169.2 | series, #57 |
| Await | #78 `_animate_player_card_resolution` [run_scene.gd:23433](../../scripts/run_scene.gd#L23433) → coroutine `_finish_player_popup_timeline` | 1169.2–1447.9 | series, #11 |
| Await | #79 ×17 `_finish_player_popup_timeline` [run_scene.gd:22840](../../scripts/run_scene.gd#L22840) → 17 frame signal(s), `process_frame` from `SceneTree` | 1172.2–1447.9 | series, #78 |
| Await | #96 `_animate_player_card_resolution` [run_scene.gd:23435](../../scripts/run_scene.gd#L23435) → timer `get_tree().create_timer(0.04).timeout` (0.040 s left at await) | 1450.2–1488.5 | series, #11 |
| Await | #97 `_play_player_card` [run_scene.gd:22168](../../scripts/run_scene.gd#L22168) → coroutine `_animate_enemy_loss_feedback_between_states` | 1488.6–1488.6 | series, action |
| Await | #98 `_play_player_card` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173) → coroutine `_animate_turn_order_alongside_defeats` | 1488.6–1814.5 | series, action |
| Await | #99 `_animate_turn_order_transition` [run_scene.gd:12748](../../scripts/run_scene.gd#L12748) → 1 frame signal(s), `process_frame` from `SceneTree` | 1490.1–1500.0 | parallel (rail transition), joined by lock path from 1490.1 ms, fork 4 |
| Await | #100 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 1490.1–1490.1 | series, #98 |
| Await | #101 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 1490.1–1490.1 | series, #100 |
| Await | #102 ×20 `_animate_turn_order_alongside_defeats` [run_scene.gd:12931](../../scripts/run_scene.gd#L12931) → 20 frame signal(s), `process_frame` from `SceneTree` | 1490.1–1814.5 | series, #98 |
| Await | #103 `_animate_turn_order_transition` [run_scene.gd:12805](../../scripts/run_scene.gd#L12805) → 1 frame signal(s), `_playback_frame` from `/root/@TextureRect@2877/@SubViewport@2878/RunScene/CombatPacing` | 1508.1–1527.9 | parallel (rail transition), joined by lock path from 1490.1 ms, fork 4 |
| Await | #105 `_animate_turn_order_transition` [run_scene.gd:12844](../../scripts/run_scene.gd#L12844) → Tween `reflow_tween.finished` from `Tween`, `finished` | 1528.0–1802.5 | parallel (rail transition), joined by lock path from 1490.1 ms, fork 4 |
| Fork | `_animate_card_to_pile_fx_and_complete` [run_scene.gd:22150](../../scripts/run_scene.gd#L22150) | 284.4 | fork 1, pile flight, parent #0 |
| Fork | `_animate_death_rewards_and_complete` [run_scene.gd:24242](../../scripts/run_scene.gd#L24242) | 954.8 | fork 2, death rewards, parent #12 |
| Fork | `_animate_death_rewards_and_complete` [run_scene.gd:24242](../../scripts/run_scene.gd#L24242) | 1167.8 | fork 3, death rewards, parent #57 |
| Fork | `_animate_turn_order_transition` [run_scene.gd:12923](../../scripts/run_scene.gd#L12923) | 1489.7 | fork 4, rail transition, parent #98 |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/@Control@3710` ← scripts/board_aim_focus.gd:_present | 1835.3–1835.3 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@3768` ← scripts/board_aim_focus.gd:_present | 1835.3–1835.3 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@3769` ← scripts/board_aim_focus.gd:_present | 1835.3–1835.3 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice2/@Control@3770` ← scripts/board_aim_focus.gd:_present | 1835.3–1835.3 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@3771` ← scripts/board_aim_focus.gd:_present | 1835.3–1835.3 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice4/@Control@3772` ← scripts/board_aim_focus.gd:_present | 1835.3–1835.3 | 1 changed samples |
| Scene state | board, `BoardUnderlay/CombatBoard [surface_feedback_progress]` ← scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation / scripts/combat_pacing.gd:decorate | 1835.3–1835.3 | 1 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileBackEffect_5_3/TileBurstRear` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 1284.2–1528.2 | 8 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileFrontEffect_5_3/TileBurstFront` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 1284.2–1528.2 | 8 changed samples |
| Scene state | caption, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/StageRoot/ActionBanner` ← scripts/run_scene.gd:_set_action_banner | 1835.3–1835.3 | 1 changed samples, visible 1270.2–1801.5 ms |
| Scene state | hand, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox` ← scripts/hand_fan_container.gd:_process / scripts/run_scene.gd:_refresh_hand_panel / _begin_hand_close_slide | 1835.3–1835.3 | 1 changed samples |
| Scene state | hand card, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@3605/CardScaleFrame/CardWidget` ← scripts/card_widget.gd:_update_pose / play_ready_wave | 1835.3–1835.3 | 1 changed samples |
| Scene state | popup, `BoardUnderlay/CombatBoard/HudRenderLayer [+5 @ (5, 3) #1]` ← scripts/floating_combat_text.gd:_animate_damage_entry / _animate_effect_entry | 1270.2–1450.8 | 12 changed samples, visible 1270.2–1434.6 ms |
| Scene state | rail, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar` ← scripts/run_scene.gd:_animate_turn_order_transition / _animate_turn_order_shadow_dissolves | 1508.3–1835.3 | 20 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@3374/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1508.3–1508.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@3378/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1508.3–1508.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@3382/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1508.3–1508.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@3386/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1508.3–1508.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@3394/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1508.3–1508.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@3398/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1508.3–1508.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@3402/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1508.3–1508.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@3697/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1508.3–1508.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@3739/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1508.3–1508.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@3743/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1508.3–1508.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@3747/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1508.3–1508.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@3751/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1508.3–1508.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@3755/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1508.3–1508.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@3759/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1508.3–1508.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@3763/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1508.3–1508.3 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@3767/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1508.3–1508.3 | 1 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/CinderOozeCutout_1` ← scripts/cinder_ooze_cutout/renderer.gd pose submission | 1270.2–1835.3 | 34 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/MaquetteCutout_2` ← assets/units/arc_thrall_cutout/renderer.gd pose submission | 1352.4–1801.5 | 6 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/MaquetteCutout_3` ← assets/units/arc_thrall_cutout/renderer.gd pose submission | 1352.4–1801.5 | 6 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/ProtagonistCutout` ← scripts/protagonist_cutout/renderer.gd pose submission | 1270.2–1835.3 | 34 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [t:fire:(3, 6)]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 1316.9–1801.5 | 5 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [t:fire:(4, 5)]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 1316.9–1801.5 | 5 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tl]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 1270.2–1731.4 | 5 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tr]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 1270.2–1731.4 | 5 changed samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@3768 [scripts/board_aim_focus.gd:_present]` | 1835.3–1835.3 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@3769 [scripts/board_aim_focus.gd:_present]` | 1835.3–1835.3 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice2/@Control@3770 [scripts/board_aim_focus.gd:_present]` | 1835.3–1835.3 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@3771 [scripts/board_aim_focus.gd:_present]` | 1835.3–1835.3 | 1 active samples |
| Tween running | `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox [scripts/hand_lock_tint.gd locked tint]` | 1835.3–1835.3 | 1 active samples |
| Tween running | `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar [scripts/run_scene.gd:_turn_order_motion_tween]` | 1528.2–1801.5 | 18 active samples |
| Dead time | None ≥100 ms |  | 0.0 ms |
| Gate | #98 `_animate_turn_order_alongside_defeats` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173)<br>#98 → #102 `rail join frames` [run_scene.gd:12931](../../scripts/run_scene.gd#L12931) (324.3 ms)<br>#102 joins #99 [run_scene.gd:12748](../../scripts/run_scene.gd#L12748) for 9.9 ms<br>#102 joins #103 [run_scene.gd:12805](../../scripts/run_scene.gd#L12805) for 19.8 ms<br>#102 joins #105 [run_scene.gd:12844](../../scripts/run_scene.gd#L12844) for 274.5 ms | 1488.6–1814.5 | 4.5 ms synchronous work to clear. 17.0 ms from clear to accepted input |

### 5 Self card

Continue `07-s4-seed1-4-19_-19-t4` · `brace` · hero Block increased · guarded_step entered card selection

Lock set 7.6 ms at [run_scene.gd:22116](../../scripts/run_scene.gd#L22116). Final numeric fade 698.3 ms. Lock cleared 1237.0 ms at [run_scene.gd:22233](../../scripts/run_scene.gd#L22233). Input accepted 1279.4 ms.

| Type | Await / scene node and driver | From confirm (ms) | Relation / evidence |
|---|---|---:|---|
| Await | #1 `_play_player_card` [run_scene.gd:22132](../../scripts/run_scene.gd#L22132) → coroutine `_begin_locked_hand_render_cache` | 24.9–25.0 | series, action |
| Await | #2 `_play_player_card` [run_scene.gd:22146](../../scripts/run_scene.gd#L22146) → coroutine `_animate_card_play_fx` | 40.7–300.6 | series, action |
| Await | #3 `_animate_card_play_fx` [run_scene.gd:22260](../../scripts/run_scene.gd#L22260) → coroutine `_animate_card_proxy_arc` | 42.3–246.3 | series, #2 |
| Await | #4 `_animate_card_proxy_arc` [run_scene.gd:7370](../../scripts/run_scene.gd#L7370) → Tween `tween.finished` from `Tween`, `finished` | 42.3–246.3 | series, #3 |
| Await | #5 `_begin_locked_hand_render_cache` [run_scene.gd:10215](../../scripts/run_scene.gd#L10215) → coroutine `capture` | 201.1–201.1 | parallel (deferred hand capture), action |
| Await | #6 `_animate_card_play_fx` [run_scene.gd:22270](../../scripts/run_scene.gd#L22270) → timer `get_tree().create_timer(CARD_PLAY_HOLD_SECONDS * (0.55 if reduced_motion else 1.0)).timeout` (0.040 s left at await) | 246.3–300.6 | series, #2 |
| Await | #7 `_animate_card_to_pile_fx_and_complete` [run_scene.gd:22274](../../scripts/run_scene.gd#L22274) → coroutine `_animate_card_to_pile_fx` | 300.6–536.0 | parallel (pile flight), fork 1 |
| Await | #8 `_animate_card_to_pile_fx` [run_scene.gd:22303](../../scripts/run_scene.gd#L22303) → coroutine `_animate_card_proxy_arc` | 300.7–536.0 | parallel (pile flight), fork 1, #7 |
| Await | #9 `_animate_card_proxy_arc` [run_scene.gd:7370](../../scripts/run_scene.gd#L7370) → Tween `tween.finished` from `Tween`, `finished` | 300.8–535.9 | parallel (pile flight), fork 1, #8 |
| Await | #10 `_play_player_card` [run_scene.gd:22154](../../scripts/run_scene.gd#L22154) → timer `get_tree().create_timer(0.04 if _reduced_motion_enabled() else 0.08).timeout` (0.080 s left at await) | 300.9–379.5 | series, action |
| Await | #11 `_play_player_card` [run_scene.gd:22155](../../scripts/run_scene.gd#L22155) → coroutine `_animate_player_card_resolution` | 379.5–903.1 | series, action |
| Await | #12 `_animate_player_card_resolution` [run_scene.gd:23423](../../scripts/run_scene.gd#L23423) → coroutine `_animate_player_action_step` | 381.0–601.5 | series, #11 |
| Await | #13 `_animate_player_action_step` [run_scene.gd:23827](../../scripts/run_scene.gd#L23827) → coroutine `animate_player` | 381.3–381.3 | series, #12 |
| Await | #14 `_animate_player_action_step` [run_scene.gd:24159](../../scripts/run_scene.gd#L24159) → coroutine `_animate_floating_text_presentation` | 381.7–600.4 | series, #12 |
| Await | #15 ×13 `_animate_floating_text_presentation` [run_scene.gd:22924](../../scripts/run_scene.gd#L22924) → 13 frame signal(s), `process_frame` from `SceneTree` | 391.9–598.1 | series, #14 |
| Await | #28 `_animate_death_rewards_and_complete` [run_scene.gd:22706](../../scripts/run_scene.gd#L22706) → coroutine `_animate_death_rewards` | 600.4–600.4 | parallel (death rewards), fork 2 |
| Await | #29 `_animate_player_action_step` [run_scene.gd:24243](../../scripts/run_scene.gd#L24243) → coroutine `_animate_turn_order_alongside_defeats` | 600.4–601.4 | series, #12 |
| Await | #30 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 601.4–601.4 | series, #29 |
| Await | #31 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 601.4–601.4 | series, #30 |
| Await | #32 `_animate_player_action_step` [run_scene.gd:24246](../../scripts/run_scene.gd#L24246) → coroutine `_animate_board_pickup_acquisitions` | 601.4–601.4 | series, #12 |
| Await | #33 `_animate_player_card_resolution` [run_scene.gd:23433](../../scripts/run_scene.gd#L23433) → coroutine `_finish_player_popup_timeline` | 601.5–863.1 | series, #11 |
| Await | #34 ×16 `_finish_player_popup_timeline` [run_scene.gd:22840](../../scripts/run_scene.gd#L22840) → 16 frame signal(s), `process_frame` from `SceneTree` | 603.8–863.0 | series, #33 |
| Await | #50 `_animate_player_card_resolution` [run_scene.gd:23435](../../scripts/run_scene.gd#L23435) → timer `get_tree().create_timer(0.04).timeout` (0.040 s left at await) | 865.3–903.1 | series, #11 |
| Await | #51 `_play_player_card` [run_scene.gd:22168](../../scripts/run_scene.gd#L22168) → coroutine `_animate_enemy_loss_feedback_between_states` | 903.3–903.4 | series, action |
| Await | #52 `_play_player_card` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173) → coroutine `_animate_turn_order_alongside_defeats` | 903.4–1227.5 | series, action |
| Await | #53 `_animate_turn_order_transition` [run_scene.gd:12748](../../scripts/run_scene.gd#L12748) → 1 frame signal(s), `process_frame` from `SceneTree` | 905.1–912.4 | parallel (rail transition), joined by lock path from 905.1 ms, fork 3 |
| Await | #54 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 905.1–905.1 | series, #52 |
| Await | #55 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 905.1–905.1 | series, #54 |
| Await | #56 ×20 `_animate_turn_order_alongside_defeats` [run_scene.gd:12931](../../scripts/run_scene.gd#L12931) → 20 frame signal(s), `process_frame` from `SceneTree` | 905.1–1227.4 | series, #52 |
| Await | #57 `_animate_turn_order_transition` [run_scene.gd:12805](../../scripts/run_scene.gd#L12805) → 1 frame signal(s), `_playback_frame` from `/root/@TextureRect@3797/@SubViewport@3798/RunScene/CombatPacing` | 917.6–938.6 | parallel (rail transition), joined by lock path from 905.1 ms, fork 3 |
| Await | #59 `_animate_turn_order_transition` [run_scene.gd:12844](../../scripts/run_scene.gd#L12844) → Tween `reflow_tween.finished` from `Tween`, `finished` | 938.7–1212.6 | parallel (rail transition), joined by lock path from 905.1 ms, fork 3 |
| Fork | `_animate_card_to_pile_fx_and_complete` [run_scene.gd:22150](../../scripts/run_scene.gd#L22150) | 300.6 | fork 1, pile flight, parent #0 |
| Fork | `_animate_death_rewards_and_complete` [run_scene.gd:24242](../../scripts/run_scene.gd#L24242) | 600.4 | fork 2, death rewards, parent #12 |
| Fork | `_animate_turn_order_transition` [run_scene.gd:12923](../../scripts/run_scene.gd#L12923) | 904.5 | fork 3, rail transition, parent #52 |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/@Control@4663` ← scripts/board_aim_focus.gd:_present | 1278.8–1278.8 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@4708` ← scripts/board_aim_focus.gd:_present | 1278.8–1278.8 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@4709` ← scripts/board_aim_focus.gd:_present | 1278.8–1278.8 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice2/@Control@4710` ← scripts/board_aim_focus.gd:_present | 1278.8–1278.8 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@4711` ← scripts/board_aim_focus.gd:_present | 1278.8–1278.8 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice4/@Control@4712` ← scripts/board_aim_focus.gd:_present | 1278.8–1278.8 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice5/@Control@4713` ← scripts/board_aim_focus.gd:_present | 1278.8–1278.8 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice6/@Control@4714` ← scripts/board_aim_focus.gd:_present | 1278.8–1278.8 | 1 changed samples |
| Scene state | board, `BoardUnderlay/CombatBoard [surface_feedback_progress]` ← scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation / scripts/combat_pacing.gd:decorate | 1278.8–1278.8 | 1 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileBackEffect_2_5/TileBurstRear` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 714.0–944.4 | 8 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileFrontEffect_2_5/TileBurstFront` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 714.0–944.4 | 8 changed samples |
| Scene state | caption, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/StageRoot/ActionBanner` ← scripts/run_scene.gd:_set_action_banner | 1278.8–1278.8 | 1 changed samples, visible 698.3–1210.8 ms |
| Scene state | hand, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox` ← scripts/hand_fan_container.gd:_process / scripts/run_scene.gd:_refresh_hand_panel / _begin_hand_close_slide | 1278.8–1278.8 | 1 changed samples |
| Scene state | hand card, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@4538/CardScaleFrame/CardWidget` ← scripts/card_widget.gd:_update_pose / play_ready_wave | 1278.8–1278.8 | 1 changed samples |
| Scene state | hand card, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@4544/CardScaleFrame/CardWidget` ← scripts/card_widget.gd:_update_pose / play_ready_wave | 1278.8–1278.8 | 1 changed samples |
| Scene state | popup, `BoardUnderlay/CombatBoard/HudRenderLayer [+6 @ (2, 5) #1]` ← scripts/floating_combat_text.gd:_animate_damage_entry / _animate_effect_entry | 698.3–865.5 | 11 changed samples, visible 698.3–849.8 ms |
| Scene state | rail, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar` ← scripts/run_scene.gd:_animate_turn_order_transition / _animate_turn_order_shadow_dissolves | 917.8–1278.8 | 20 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@4309/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 917.8–917.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@4313/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 917.8–917.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@4317/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 917.8–917.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@4321/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 917.8–917.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@4325/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 917.8–917.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@4329/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 917.8–917.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@4337/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 917.8–917.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@4656/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 917.8–917.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@4679/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 917.8–917.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@4683/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 917.8–917.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@4687/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 917.8–917.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@4691/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 917.8–917.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@4695/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 917.8–917.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@4699/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 917.8–917.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@4703/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 917.8–917.8 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@4707/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 917.8–917.8 | 1 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/CrawlerCutout_4` ← scripts/crawler_cutout/renderer.gd pose submission | 698.3–1278.8 | 33 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/MaquetteCutout_1` ← assets/units/slag_mortar_cutout/renderer.gd pose submission | 733.8–1165.0 | 6 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/MaquetteCutout_3` ← assets/units/chainbound_gaoler_cutout/renderer.gd pose submission | 733.8–1165.0 | 6 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/ProtagonistCutout` ← scripts/protagonist_cutout/renderer.gd pose submission | 698.3–1278.8 | 33 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [t:air:(2, 7)]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 733.8–1210.8 | 5 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [t:air:(4, 6)]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 733.8–1210.8 | 5 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tl]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 698.3–1165.0 | 5 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tr]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 698.3–1165.0 | 5 changed samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@4708 [scripts/board_aim_focus.gd:_present]` | 1278.8–1278.8 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@4709 [scripts/board_aim_focus.gd:_present]` | 1278.8–1278.8 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice2/@Control@4710 [scripts/board_aim_focus.gd:_present]` | 1278.8–1278.8 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@4711 [scripts/board_aim_focus.gd:_present]` | 1278.8–1278.8 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice4/@Control@4712 [scripts/board_aim_focus.gd:_present]` | 1278.8–1278.8 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice5/@Control@4713 [scripts/board_aim_focus.gd:_present]` | 1278.8–1278.8 | 1 active samples |
| Tween running | `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox [scripts/hand_lock_tint.gd locked tint]` | 1278.8–1278.8 | 1 active samples |
| Tween running | `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar [scripts/run_scene.gd:_turn_order_motion_tween]` | 939.4–1210.8 | 18 active samples |
| Dead time | None ≥100 ms |  | 0.0 ms |
| Gate | #52 `_animate_turn_order_alongside_defeats` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173)<br>#52 → #56 `rail join frames` [run_scene.gd:12931](../../scripts/run_scene.gd#L12931) (322.3 ms)<br>#56 joins #53 [run_scene.gd:12748](../../scripts/run_scene.gd#L12748) for 7.3 ms<br>#56 joins #57 [run_scene.gd:12805](../../scripts/run_scene.gd#L12805) for 21.0 ms<br>#56 joins #59 [run_scene.gd:12844](../../scripts/run_scene.gd#L12844) for 273.9 ms | 903.4–1227.5 | 9.5 ms synchronous work to clear. 42.4 ms from clear to accepted input |

### 7a One-tile walk

Continue `11-s4-seed12-4-19_-14-t4` · `—` · walked 1 tile(s) [(3, 6), (2, 6)] · cinder_patch entered card selection

Lock set 8.2 ms at [run_scene.gd:22022](../../scripts/run_scene.gd#L22022). Final numeric fade 1006.0 ms. Lock cleared 1203.1 ms at [run_scene.gd:22074](../../scripts/run_scene.gd#L22074). Input accepted 1233.4 ms.

| Type | Await / scene node and driver | From confirm (ms) | Relation / evidence |
|---|---|---:|---|
| Await | #1 `_commit_player_movement` [run_scene.gd:22032](../../scripts/run_scene.gd#L22032) → coroutine `_animate_player_action_step` | 44.5–1195.6 | series, action |
| Await | #2 `_animate_player_action_step` [run_scene.gd:23827](../../scripts/run_scene.gd#L23827) → coroutine `animate_player` | 44.8–44.8 | series, #1 |
| Await | #3 `_animate_player_action_step` [run_scene.gd:23868](../../scripts/run_scene.gd#L23868) → coroutine `_animate_player_move_path` | 45.5–568.3 | series, #1 |
| Await | #4 `_animate_player_move_path` [run_scene.gd:25416](../../scripts/run_scene.gd#L25416) → coroutine `_animate_actor_along_path` | 45.6–568.3 | series, #3 |
| Await | #5 `_animate_actor_along_path` [run_scene.gd:25689](../../scripts/run_scene.gd#L25689) → coroutine `_play_timed_animation_frames` | 45.7–568.3 | series, #4 |
| Await | #6 `_play_timed_animation_frames` [run_scene.gd:23071](../../scripts/run_scene.gd#L23071) → coroutine `_play_sampled_animation_frames` | 45.7–568.3 | series, #5 |
| Await | #7 ×29 `_play_sampled_animation_frames` [run_scene.gd:23107](../../scripts/run_scene.gd#L23107) → 29 frame signal(s), `process_frame` from `SceneTree` (sampler 31 × 0.017 s) | 53.1–568.3 | series, #6 |
| Await | #18 `_begin_locked_hand_render_cache` [run_scene.gd:10215](../../scripts/run_scene.gd#L10215) → coroutine `capture` | 281.0–281.0 | parallel (deferred hand capture), action |
| Await | #37 `_animate_player_action_step` [run_scene.gd:23873](../../scripts/run_scene.gd#L23873) → timer `get_tree().create_timer(0.06).timeout` (0.060 s left at await) | 581.1–626.4 | series, #1 |
| Await | #38 `_animate_player_action_step` [run_scene.gd:23874](../../scripts/run_scene.gd#L23874) → coroutine `_animate_player_ground_result` | 626.4–1192.8 | series, #1 |
| Await | #39 `_animate_player_ground_result` [run_scene.gd:23698](../../scripts/run_scene.gd#L23698) → coroutine `_animate_floating_text_presentation` | 627.0–1192.8 | series, #38 |
| Await | #40 ×34 `_animate_floating_text_presentation` [run_scene.gd:22924](../../scripts/run_scene.gd#L22924) → 34 frame signal(s), `process_frame` from `SceneTree` | 630.7–1189.4 | series, #39 |
| Await | #74 `_animate_death_rewards_and_complete` [run_scene.gd:22706](../../scripts/run_scene.gd#L22706) → coroutine `_animate_death_rewards` | 1192.8–1192.8 | parallel (death rewards), fork 1 |
| Await | #75 `_animate_player_action_step` [run_scene.gd:24243](../../scripts/run_scene.gd#L24243) → coroutine `_animate_turn_order_alongside_defeats` | 1192.8–1195.6 | series, #1 |
| Await | #76 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 1195.5–1195.5 | series, #75 |
| Await | #77 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 1195.5–1195.5 | series, #76 |
| Await | #78 `_animate_player_action_step` [run_scene.gd:24246](../../scripts/run_scene.gd#L24246) → coroutine `_animate_board_pickup_acquisitions` | 1195.6–1195.6 | series, #1 |
| Await | #79 `_commit_player_movement` [run_scene.gd:22033](../../scripts/run_scene.gd#L22033) → coroutine `_animate_enemy_loss_feedback_between_states` | 1195.6–1195.6 | series, action |
| Await | #80 `_commit_player_movement` [run_scene.gd:22038](../../scripts/run_scene.gd#L22038) → coroutine `_animate_defeats_and_terrain_destruction` | 1195.6–1195.7 | series, action |
| Await | #81 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 1195.6–1195.6 | series, #80 |
| Fork | `_animate_death_rewards_and_complete` [run_scene.gd:24242](../../scripts/run_scene.gd#L24242) | 1192.8 | fork 1, death rewards, parent #1 |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/@Control@5595` ← scripts/board_aim_focus.gd:_present | 1232.4–1232.4 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@5596` ← scripts/board_aim_focus.gd:_present | 1232.4–1232.4 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@5597` ← scripts/board_aim_focus.gd:_present | 1232.4–1232.4 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice2/@Control@5598` ← scripts/board_aim_focus.gd:_present | 1232.4–1232.4 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@5599` ← scripts/board_aim_focus.gd:_present | 1232.4–1232.4 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice4/@Control@5600` ← scripts/board_aim_focus.gd:_present | 1232.4–1232.4 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice5/@Control@5601` ← scripts/board_aim_focus.gd:_present | 1232.4–1232.4 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice6/@Control@5602` ← scripts/board_aim_focus.gd:_present | 1232.4–1232.4 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice7/@Control@5603` ← scripts/board_aim_focus.gd:_present | 1232.4–1232.4 | 1 changed samples |
| Scene state | board, `BoardUnderlay/CombatBoard [focus_actor_keys]` ← scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation / scripts/combat_pacing.gd:decorate | 1232.4–1232.4 | 1 changed samples |
| Scene state | board, `BoardUnderlay/CombatBoard [impact_actor_keys]` ← scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation / scripts/combat_pacing.gd:decorate | 1232.4–1232.4 | 1 changed samples |
| Scene state | board, `BoardUnderlay/CombatBoard [impact_progress]` ← scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation / scripts/combat_pacing.gd:decorate | 1006.0–1232.4 | 12 changed samples |
| Scene state | board, `BoardUnderlay/CombatBoard [surface_feedback_events]` ← scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation / scripts/combat_pacing.gd:decorate | 1232.4–1232.4 | 1 changed samples |
| Scene state | board, `BoardUnderlay/CombatBoard [surface_feedback_progress]` ← scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation / scripts/combat_pacing.gd:decorate | 1006.0–1232.4 | 5 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileBackEffect_2_6/TileBurstRear` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 1027.4–1160.0 | 5 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileBackEffect_3_6/TileBurstRear` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 1027.4–1160.0 | 5 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileFrontEffect_2_6/TileBurstFront` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 1027.4–1160.0 | 5 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileFrontEffect_3_6/TileBurstFront` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 1027.4–1160.0 | 5 changed samples |
| Scene state | caption, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/StageRoot/ActionBanner` ← scripts/run_scene.gd:_set_action_banner | 1232.4–1232.4 | 1 changed samples, visible 1006.0–1172.8 ms |
| Scene state | popup, `BoardUnderlay/CombatBoard/HudRenderLayer [−2 @ (2, 6) #1]` ← scripts/floating_combat_text.gd:_animate_damage_entry / _animate_effect_entry | 1006.0–1232.4 | 12 changed samples, visible 1006.0–1172.8 ms |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/AcolyteCutout_5` ← scripts/acolyte_cutout/renderer.gd pose submission | 1006.0–1232.4 | 12 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/CrawlerCutout_4` ← scripts/crawler_cutout/renderer.gd pose submission | 1006.0–1232.4 | 12 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/MaquetteCutout_1` ← assets/units/frostglass_lancer_cutout/renderer.gd pose submission | 1058.7–1232.4 | 3 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/ProtagonistCutout` ← scripts/protagonist_cutout/renderer.gd pose submission | 1006.0–1232.4 | 12 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/WardenCutout_2` ← scripts/stone_warden_cutout/renderer.gd pose submission | 1006.0–1232.4 | 12 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [t:ice:(4, 5)]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 1090.1–1090.1 | 1 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tl]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 1058.7–1172.8 | 2 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tr]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 1058.7–1172.8 | 2 changed samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@5596 [scripts/board_aim_focus.gd:_present]` | 1232.4–1232.4 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@5597 [scripts/board_aim_focus.gd:_present]` | 1232.4–1232.4 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice2/@Control@5598 [scripts/board_aim_focus.gd:_present]` | 1232.4–1232.4 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@5599 [scripts/board_aim_focus.gd:_present]` | 1232.4–1232.4 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice4/@Control@5600 [scripts/board_aim_focus.gd:_present]` | 1232.4–1232.4 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice5/@Control@5601 [scripts/board_aim_focus.gd:_present]` | 1232.4–1232.4 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice6/@Control@5602 [scripts/board_aim_focus.gd:_present]` | 1232.4–1232.4 | 1 active samples |
| Tween running | `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox [scripts/hand_lock_tint.gd locked tint]` | 1232.4–1232.4 | 1 active samples |
| Dead time | None ≥100 ms |  | 0.0 ms |
| Gate | #1 `_animate_player_action_step` [run_scene.gd:22032](../../scripts/run_scene.gd#L22032)<br>#1 → #3 `_animate_player_move_path` [run_scene.gd:23868](../../scripts/run_scene.gd#L23868) (522.7 ms)<br>#3 → #4 `_animate_actor_along_path` [run_scene.gd:25416](../../scripts/run_scene.gd#L25416) (522.7 ms)<br>#4 → #5 `_play_timed_animation_frames` [run_scene.gd:25689](../../scripts/run_scene.gd#L25689) (522.5 ms)<br>#5 → #6 `_play_sampled_animation_frames` [run_scene.gd:23071](../../scripts/run_scene.gd#L23071) (522.5 ms)<br>#6 → #7 `get_tree().process_frame` [run_scene.gd:23107](../../scripts/run_scene.gd#L23107) (515.1 ms)<br>#1 → #37 `walk settle timer` [run_scene.gd:23873](../../scripts/run_scene.gd#L23873) (45.3 ms)<br>#1 → #38 `_animate_player_ground_result` [run_scene.gd:23874](../../scripts/run_scene.gd#L23874) (566.4 ms)<br>#38 → #39 `_animate_floating_text_presentation` [run_scene.gd:23698](../../scripts/run_scene.gd#L23698) (565.9 ms)<br>#39 → #40 `floating feedback frames` [run_scene.gd:22924](../../scripts/run_scene.gd#L22924) (558.7 ms) | 44.5–1195.6 | 7.5 ms synchronous work to clear. 30.4 ms from clear to accepted input |

### 7b Four-tile walk

Continue `11-s4-seed12-4-19_-14-t4` · `—` · walked 4 tile(s) [(3, 6), (3, 7), (4, 7), (5, 7), (6, 7)] · cinder_patch entered card selection

Lock set 10.9 ms at [run_scene.gd:22022](../../scripts/run_scene.gd#L22022). Final numeric fade 2550.1 ms. Lock cleared 2725.1 ms at [run_scene.gd:22074](../../scripts/run_scene.gd#L22074). Input accepted 2750.1 ms.

| Type | Await / scene node and driver | From confirm (ms) | Relation / evidence |
|---|---|---:|---|
| Await | #1 `_commit_player_movement` [run_scene.gd:22032](../../scripts/run_scene.gd#L22032) → coroutine `_animate_player_action_step` | 36.2–2720.3 | series, action |
| Await | #2 `_animate_player_action_step` [run_scene.gd:23827](../../scripts/run_scene.gd#L23827) → coroutine `animate_player` | 36.6–36.6 | series, #1 |
| Await | #3 `_animate_player_action_step` [run_scene.gd:23868](../../scripts/run_scene.gd#L23868) → coroutine `_animate_player_move_path` | 38.6–2113.6 | series, #1 |
| Await | #4 `_animate_player_move_path` [run_scene.gd:25416](../../scripts/run_scene.gd#L25416) → coroutine `_animate_actor_along_path` | 38.6–2113.6 | series, #3 |
| Await | #5 `_animate_actor_along_path` [run_scene.gd:25689](../../scripts/run_scene.gd#L25689) → coroutine `_play_timed_animation_frames` | 38.9–2113.6 | series, #4 |
| Await | #6 `_play_timed_animation_frames` [run_scene.gd:23071](../../scripts/run_scene.gd#L23071) → coroutine `_play_sampled_animation_frames` | 38.9–2113.6 | series, #5 |
| Await | #7 ×122 `_play_sampled_animation_frames` [run_scene.gd:23107](../../scripts/run_scene.gd#L23107) → 122 frame signal(s), `process_frame` from `SceneTree` (sampler 124 × 0.017 s) | 45.7–2113.6 | series, #6 |
| Await | #18 `_begin_locked_hand_render_cache` [run_scene.gd:10215](../../scripts/run_scene.gd#L10215) → coroutine `capture` | 279.6–279.6 | parallel (deferred hand capture), action |
| Await | #130 `_animate_player_action_step` [run_scene.gd:23873](../../scripts/run_scene.gd#L23873) → timer `get_tree().create_timer(0.06).timeout` (0.060 s left at await) | 2126.3–2169.0 | series, #1 |
| Await | #131 `_animate_player_action_step` [run_scene.gd:23874](../../scripts/run_scene.gd#L23874) → coroutine `_animate_player_ground_result` | 2169.0–2717.7 | series, #1 |
| Await | #132 `_animate_player_ground_result` [run_scene.gd:23698](../../scripts/run_scene.gd#L23698) → coroutine `_animate_floating_text_presentation` | 2169.6–2717.7 | series, #131 |
| Await | #133 ×33 `_animate_floating_text_presentation` [run_scene.gd:22924](../../scripts/run_scene.gd#L22924) → 33 frame signal(s), `process_frame` from `SceneTree` | 2172.9–2715.4 | series, #132 |
| Await | #166 `_animate_death_rewards_and_complete` [run_scene.gd:22706](../../scripts/run_scene.gd#L22706) → coroutine `_animate_death_rewards` | 2717.7–2717.7 | parallel (death rewards), fork 1 |
| Await | #167 `_animate_player_action_step` [run_scene.gd:24243](../../scripts/run_scene.gd#L24243) → coroutine `_animate_turn_order_alongside_defeats` | 2717.7–2720.3 | series, #1 |
| Await | #168 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 2720.3–2720.3 | series, #167 |
| Await | #169 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 2720.3–2720.3 | series, #168 |
| Await | #170 `_animate_player_action_step` [run_scene.gd:24246](../../scripts/run_scene.gd#L24246) → coroutine `_animate_board_pickup_acquisitions` | 2720.3–2720.3 | series, #1 |
| Await | #171 `_commit_player_movement` [run_scene.gd:22033](../../scripts/run_scene.gd#L22033) → coroutine `_animate_enemy_loss_feedback_between_states` | 2720.3–2720.4 | series, action |
| Await | #172 `_commit_player_movement` [run_scene.gd:22038](../../scripts/run_scene.gd#L22038) → coroutine `_animate_defeats_and_terrain_destruction` | 2720.4–2720.4 | series, action |
| Await | #173 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 2720.4–2720.4 | series, #172 |
| Fork | `_animate_death_rewards_and_complete` [run_scene.gd:24242](../../scripts/run_scene.gd#L24242) | 2717.7 | fork 1, death rewards, parent #1 |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/@Control@6543` ← scripts/board_aim_focus.gd:_present | 2749.3–2749.3 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@6544` ← scripts/board_aim_focus.gd:_present | 2749.3–2749.3 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@6545` ← scripts/board_aim_focus.gd:_present | 2749.3–2749.3 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice2/@Control@6546` ← scripts/board_aim_focus.gd:_present | 2749.3–2749.3 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@6547` ← scripts/board_aim_focus.gd:_present | 2749.3–2749.3 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice4/@Control@6548` ← scripts/board_aim_focus.gd:_present | 2749.3–2749.3 | 1 changed samples |
| Scene state | board, `BoardUnderlay/CombatBoard [focus_actor_keys]` ← scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation / scripts/combat_pacing.gd:decorate | 2749.3–2749.3 | 1 changed samples |
| Scene state | board, `BoardUnderlay/CombatBoard [impact_actor_keys]` ← scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation / scripts/combat_pacing.gd:decorate | 2749.3–2749.3 | 1 changed samples |
| Scene state | board, `BoardUnderlay/CombatBoard [impact_progress]` ← scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation / scripts/combat_pacing.gd:decorate | 2550.1–2749.3 | 11 changed samples |
| Scene state | board, `BoardUnderlay/CombatBoard [surface_feedback_events]` ← scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation / scripts/combat_pacing.gd:decorate | 2749.3–2749.3 | 1 changed samples |
| Scene state | board, `BoardUnderlay/CombatBoard [surface_feedback_progress]` ← scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation / scripts/combat_pacing.gd:decorate | 2550.1–2749.3 | 5 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileBackEffect_3_7/TileBurstRear` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 2571.4–2702.9 | 5 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileFrontEffect_3_7/TileBurstFront` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 2571.4–2702.9 | 5 changed samples |
| Scene state | caption, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/StageRoot/ActionBanner` ← scripts/run_scene.gd:_set_action_banner | 2749.3–2749.3 | 1 changed samples, visible 2550.1–2702.9 ms |
| Scene state | popup, `BoardUnderlay/CombatBoard/HudRenderLayer [−2 @ (6, 7) #1]` ← scripts/floating_combat_text.gd:_animate_damage_entry / _animate_effect_entry | 2550.1–2749.3 | 11 changed samples, visible 2550.1–2702.9 ms |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/AcolyteCutout_5` ← scripts/acolyte_cutout/renderer.gd pose submission | 2550.1–2749.3 | 11 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/CrawlerCutout_4` ← scripts/crawler_cutout/renderer.gd pose submission | 2550.1–2749.3 | 11 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/MaquetteCutout_1` ← assets/units/frostglass_lancer_cutout/renderer.gd pose submission | 2634.9–2634.9 | 1 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/ProtagonistCutout` ← scripts/protagonist_cutout/renderer.gd pose submission | 2550.1–2749.3 | 11 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/WardenCutout_2` ← scripts/stone_warden_cutout/renderer.gd pose submission | 2550.1–2749.3 | 11 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [t:ice:(4, 5)]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 2653.2–2653.2 | 1 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tl]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 2571.4–2685.5 | 2 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tr]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 2571.4–2685.5 | 2 changed samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@6544 [scripts/board_aim_focus.gd:_present]` | 2749.3–2749.3 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@6545 [scripts/board_aim_focus.gd:_present]` | 2749.3–2749.3 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice2/@Control@6546 [scripts/board_aim_focus.gd:_present]` | 2749.3–2749.3 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@6547 [scripts/board_aim_focus.gd:_present]` | 2749.3–2749.3 | 1 active samples |
| Tween running | `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox [scripts/hand_lock_tint.gd locked tint]` | 2749.3–2749.3 | 1 active samples |
| Dead time | None ≥100 ms |  | 0.0 ms |
| Gate | #1 `_animate_player_action_step` [run_scene.gd:22032](../../scripts/run_scene.gd#L22032)<br>#1 → #3 `_animate_player_move_path` [run_scene.gd:23868](../../scripts/run_scene.gd#L23868) (2075.0 ms)<br>#3 → #4 `_animate_actor_along_path` [run_scene.gd:25416](../../scripts/run_scene.gd#L25416) (2075.0 ms)<br>#4 → #5 `_play_timed_animation_frames` [run_scene.gd:25689](../../scripts/run_scene.gd#L25689) (2074.7 ms)<br>#5 → #6 `_play_sampled_animation_frames` [run_scene.gd:23071](../../scripts/run_scene.gd#L23071) (2074.7 ms)<br>#6 → #7 `get_tree().process_frame` [run_scene.gd:23107](../../scripts/run_scene.gd#L23107) (2067.9 ms)<br>#1 → #130 `walk settle timer` [run_scene.gd:23873](../../scripts/run_scene.gd#L23873) (42.7 ms)<br>#1 → #131 `_animate_player_ground_result` [run_scene.gd:23874](../../scripts/run_scene.gd#L23874) (548.7 ms)<br>#131 → #132 `_animate_floating_text_presentation` [run_scene.gd:23698](../../scripts/run_scene.gd#L23698) (548.1 ms)<br>#132 → #133 `floating feedback frames` [run_scene.gd:22924](../../scripts/run_scene.gd#L22924) (542.5 ms) | 36.2–2720.3 | 4.7 ms synchronous work to clear. 25.0 ms from clear to accepted input |

### 1 Single-target melee

Continue `12-s1-seed1-1-7_-3-t3` · `quick_stab` · melee hit enemy 1 · brace entered card selection

Lock set 4.6 ms at [run_scene.gd:22116](../../scripts/run_scene.gd#L22116). Final numeric fade 1016.9 ms. Lock cleared 1593.9 ms at [run_scene.gd:22233](../../scripts/run_scene.gd#L22233). Input accepted 1614.4 ms.

| Type | Await / scene node and driver | From confirm (ms) | Relation / evidence |
|---|---|---:|---|
| Await | #1 `_play_player_card` [run_scene.gd:22132](../../scripts/run_scene.gd#L22132) → coroutine `_begin_locked_hand_render_cache` | 50.1–50.1 | series, action |
| Await | #2 `_play_player_card` [run_scene.gd:22146](../../scripts/run_scene.gd#L22146) → coroutine `_animate_card_play_fx` | 60.2–330.5 | series, action |
| Await | #3 `_animate_card_play_fx` [run_scene.gd:22260](../../scripts/run_scene.gd#L22260) → coroutine `_animate_card_proxy_arc` | 62.5–277.4 | series, #2 |
| Await | #4 `_animate_card_proxy_arc` [run_scene.gd:7370](../../scripts/run_scene.gd#L7370) → Tween `tween.finished` from `Tween`, `finished` | 62.5–277.4 | series, #3 |
| Await | #5 `_begin_locked_hand_render_cache` [run_scene.gd:10215](../../scripts/run_scene.gd#L10215) → coroutine `capture` | 233.4–233.4 | parallel (deferred hand capture), action |
| Await | #6 `_animate_card_play_fx` [run_scene.gd:22270](../../scripts/run_scene.gd#L22270) → timer `get_tree().create_timer(CARD_PLAY_HOLD_SECONDS * (0.55 if reduced_motion else 1.0)).timeout` (0.040 s left at await) | 277.4–330.5 | series, #2 |
| Await | #7 `_animate_card_to_pile_fx_and_complete` [run_scene.gd:22274](../../scripts/run_scene.gd#L22274) → coroutine `_animate_card_to_pile_fx` | 330.5–566.3 | parallel (pile flight), fork 1 |
| Await | #8 `_animate_card_to_pile_fx` [run_scene.gd:22303](../../scripts/run_scene.gd#L22303) → coroutine `_animate_card_proxy_arc` | 330.7–566.2 | parallel (pile flight), fork 1, #7 |
| Await | #9 `_animate_card_proxy_arc` [run_scene.gd:7370](../../scripts/run_scene.gd#L7370) → Tween `tween.finished` from `Tween`, `finished` | 330.9–566.1 | parallel (pile flight), fork 1, #8 |
| Await | #10 `_play_player_card` [run_scene.gd:22154](../../scripts/run_scene.gd#L22154) → timer `get_tree().create_timer(0.04 if _reduced_motion_enabled() else 0.08).timeout` (0.080 s left at await) | 331.0–411.8 | series, action |
| Await | #11 `_play_player_card` [run_scene.gd:22155](../../scripts/run_scene.gd#L22155) → coroutine `_animate_player_card_resolution` | 411.8–1246.6 | series, action |
| Await | #12 `_animate_player_card_resolution` [run_scene.gd:23423](../../scripts/run_scene.gd#L23423) → coroutine `_animate_player_action_step` | 413.6–1001.9 | series, #11 |
| Await | #13 `_animate_player_action_step` [run_scene.gd:23827](../../scripts/run_scene.gd#L23827) → coroutine `animate_player` | 414.2–414.2 | series, #12 |
| Await | #14 `_animate_player_action_step` [run_scene.gd:24007](../../scripts/run_scene.gd#L24007) → coroutine `prepare` | 414.6–414.6 | series, #12 |
| Await | #15 `_animate_player_action_step` [run_scene.gd:24049](../../scripts/run_scene.gd#L24049) → coroutine `_play_timed_animation_frames` | 415.5–996.7 | series, #12 |
| Await | #16 `_play_timed_animation_frames` [run_scene.gd:23071](../../scripts/run_scene.gd#L23071) → coroutine `_play_sampled_animation_frames` | 415.5–996.7 | series, #15 |
| Await | #17 ×35 `_play_sampled_animation_frames` [run_scene.gd:23107](../../scripts/run_scene.gd#L23107) → 35 frame signal(s), `process_frame` from `SceneTree` (sampler 30 × 0.017 s) | 425.5–992.7 | series, #16 |
| Await | #52 `_animate_player_action_step` [run_scene.gd:24121](../../scripts/run_scene.gd#L24121) → coroutine `_animate_floating_text_presentation` | 996.8–1000.0 | series, #12 |
| Await | #53 `_animate_death_rewards_and_complete` [run_scene.gd:22706](../../scripts/run_scene.gd#L22706) → coroutine `_animate_death_rewards` | 1000.1–1000.1 | parallel (death rewards), fork 2 |
| Await | #54 `_animate_player_action_step` [run_scene.gd:24243](../../scripts/run_scene.gd#L24243) → coroutine `_animate_turn_order_alongside_defeats` | 1000.1–1001.9 | series, #12 |
| Await | #55 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 1001.8–1001.9 | series, #54 |
| Await | #56 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 1001.9–1001.9 | series, #55 |
| Await | #57 `_animate_player_action_step` [run_scene.gd:24246](../../scripts/run_scene.gd#L24246) → coroutine `_animate_board_pickup_acquisitions` | 1001.9–1001.9 | series, #12 |
| Await | #58 `_animate_player_card_resolution` [run_scene.gd:23433](../../scripts/run_scene.gd#L23433) → coroutine `_finish_player_popup_timeline` | 1001.9–1209.3 | series, #11 |
| Await | #59 ×13 `_finish_player_popup_timeline` [run_scene.gd:22840](../../scripts/run_scene.gd#L22840) → 13 frame signal(s), `process_frame` from `SceneTree` | 1005.2–1209.2 | series, #58 |
| Await | #72 `_animate_player_card_resolution` [run_scene.gd:23435](../../scripts/run_scene.gd#L23435) → timer `get_tree().create_timer(0.04).timeout` (0.040 s left at await) | 1210.4–1246.6 | series, #11 |
| Await | #73 `_play_player_card` [run_scene.gd:22168](../../scripts/run_scene.gd#L22168) → coroutine `_animate_enemy_loss_feedback_between_states` | 1246.7–1246.8 | series, action |
| Await | #74 `_play_player_card` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173) → coroutine `_animate_turn_order_alongside_defeats` | 1246.8–1587.2 | series, action |
| Await | #75 `_animate_turn_order_transition` [run_scene.gd:12748](../../scripts/run_scene.gd#L12748) → 1 frame signal(s), `process_frame` from `SceneTree` | 1253.4–1272.1 | parallel (rail transition), joined by lock path from 1253.4 ms, fork 3 |
| Await | #76 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 1253.4–1253.4 | series, #74 |
| Await | #77 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 1253.4–1253.4 | series, #76 |
| Await | #78 ×20 `_animate_turn_order_alongside_defeats` [run_scene.gd:12931](../../scripts/run_scene.gd#L12931) → 20 frame signal(s), `process_frame` from `SceneTree` | 1253.4–1587.2 | series, #74 |
| Await | #79 `_animate_turn_order_transition` [run_scene.gd:12805](../../scripts/run_scene.gd#L12805) → 1 frame signal(s), `_playback_frame` from `/root/@TextureRect@6576/@SubViewport@6577/RunScene/CombatPacing` | 1277.2–1297.8 | parallel (rail transition), joined by lock path from 1253.4 ms, fork 3 |
| Await | #81 `_animate_turn_order_transition` [run_scene.gd:12844](../../scripts/run_scene.gd#L12844) → Tween `reflow_tween.finished` from `Tween`, `finished` | 1297.9–1568.4 | parallel (rail transition), joined by lock path from 1253.4 ms, fork 3 |
| Fork | `_animate_card_to_pile_fx_and_complete` [run_scene.gd:22150](../../scripts/run_scene.gd#L22150) | 330.5 | fork 1, pile flight, parent #0 |
| Fork | `_animate_death_rewards_and_complete` [run_scene.gd:24242](../../scripts/run_scene.gd#L24242) | 1000.0 | fork 2, death rewards, parent #12 |
| Fork | `_animate_turn_order_transition` [run_scene.gd:12923](../../scripts/run_scene.gd#L12923) | 1248.1 | fork 3, rail transition, parent #74 |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/@Control@7456` ← scripts/board_aim_focus.gd:_present | 1614.0–1614.0 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@7521` ← scripts/board_aim_focus.gd:_present | 1614.0–1614.0 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@7522` ← scripts/board_aim_focus.gd:_present | 1614.0–1614.0 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice2/@Control@7523` ← scripts/board_aim_focus.gd:_present | 1614.0–1614.0 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@7524` ← scripts/board_aim_focus.gd:_present | 1614.0–1614.0 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice4/@Control@7525` ← scripts/board_aim_focus.gd:_present | 1614.0–1614.0 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice5/@Control@7526` ← scripts/board_aim_focus.gd:_present | 1614.0–1614.0 | 1 changed samples |
| Scene state | board, `BoardUnderlay/CombatBoard [surface_feedback_progress]` ← scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation / scripts/combat_pacing.gd:decorate | 1614.0–1614.0 | 1 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileBackEffect_3_7/TileBurstRear` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 1016.9–1178.1 | 6 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileFrontEffect_3_7/TileBurstFront` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 1016.9–1178.1 | 6 changed samples |
| Scene state | caption, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/StageRoot/ActionBanner` ← scripts/run_scene.gd:_set_action_banner | 1614.0–1614.0 | 1 changed samples, visible 1016.9–1565.5 ms |
| Scene state | hand, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox` ← scripts/hand_fan_container.gd:_process / scripts/run_scene.gd:_refresh_hand_panel / _begin_hand_close_slide | 1614.0–1614.0 | 1 changed samples |
| Scene state | hand card, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@7276/CardScaleFrame/CardWidget` ← scripts/card_widget.gd:_update_pose / play_ready_wave | 1614.0–1614.0 | 1 changed samples |
| Scene state | hand card, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@7282/CardScaleFrame/CardWidget` ← scripts/card_widget.gd:_update_pose / play_ready_wave | 1614.0–1614.0 | 1 changed samples |
| Scene state | hand card, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@7289/CardScaleFrame/CardWidget` ← scripts/card_widget.gd:_update_pose / play_ready_wave | 1614.0–1614.0 | 1 changed samples |
| Scene state | popup, `BoardUnderlay/CombatBoard/HudRenderLayer [−6 @ (3, 7) #1]` ← scripts/floating_combat_text.gd:_animate_damage_entry / _animate_effect_entry | 1016.9–1195.2 | 12 changed samples, visible 1016.9–1178.1 ms |
| Scene state | rail, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar` ← scripts/run_scene.gd:_animate_turn_order_transition / _animate_turn_order_shadow_dissolves | 1277.4–1614.0 | 20 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@7070/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1277.4–1277.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@7074/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1277.4–1277.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@7078/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1277.4–1277.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@7082/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1277.4–1277.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@7086/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1277.4–1277.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@7094/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1277.4–1277.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@7098/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1277.4–1277.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@7427/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1277.4–1277.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@7492/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1277.4–1277.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@7496/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1277.4–1277.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@7500/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1277.4–1277.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@7504/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1277.4–1277.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@7508/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1277.4–1277.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@7512/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1277.4–1277.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@7516/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1277.4–1277.4 | 1 changed samples |
| Scene state | rail edge, `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar/@Control@7520/TurnOrderSlashEdge` ← scripts/board_rail_highlight.gd:apply | 1277.4–1277.4 | 1 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/AcolyteCutout_1` ← scripts/acolyte_cutout/renderer.gd pose submission | 1016.9–1614.0 | 35 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/CrawlerCutout_3` ← scripts/crawler_cutout/renderer.gd pose submission | 1016.9–1614.0 | 35 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/GraveSurgeonCutout_4` ← scripts/grave_surgeon_cutout/renderer.gd pose submission | 1016.9–1614.0 | 35 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/ProtagonistCutout` ← scripts/protagonist_cutout/renderer.gd pose submission | 1016.9–1614.0 | 35 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tl]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 1046.1–1515.8 | 5 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tr]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 1046.1–1515.8 | 5 changed samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@7521 [scripts/board_aim_focus.gd:_present]` | 1614.0–1614.0 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@7522 [scripts/board_aim_focus.gd:_present]` | 1614.0–1614.0 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice2/@Control@7523 [scripts/board_aim_focus.gd:_present]` | 1614.0–1614.0 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@7524 [scripts/board_aim_focus.gd:_present]` | 1614.0–1614.0 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice4/@Control@7525 [scripts/board_aim_focus.gd:_present]` | 1614.0–1614.0 | 1 active samples |
| Tween running | `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox [scripts/hand_lock_tint.gd locked tint]` | 1614.0–1614.0 | 1 active samples |
| Tween running | `UiLayer/UiRoot/TurnOrderAnchor/TurnOrderPanel/TurnOrderMargin/TurnOrderRail/TurnOrderBar [scripts/run_scene.gd:_turn_order_motion_tween]` | 1298.1–1565.5 | 18 active samples |
| Dead time | None ≥100 ms |  | 0.0 ms |
| Gate | #74 `_animate_turn_order_alongside_defeats` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173)<br>#74 → #78 `rail join frames` [run_scene.gd:12931](../../scripts/run_scene.gd#L12931) (333.8 ms)<br>#78 joins #75 [run_scene.gd:12748](../../scripts/run_scene.gd#L12748) for 18.7 ms<br>#78 joins #79 [run_scene.gd:12805](../../scripts/run_scene.gd#L12805) for 20.6 ms<br>#78 joins #81 [run_scene.gd:12844](../../scripts/run_scene.gd#L12844) for 270.6 ms | 1246.8–1587.2 | 6.6 ms synchronous work to clear. 20.5 ms from clear to accepted input |

### 3 Area attack

Continue `12-s1-seed1-1-7_-3-t3` · `whirlwind_slash` · area hit enemies [1, 3] · brace entered card selection

Lock set 8.9 ms at [run_scene.gd:22116](../../scripts/run_scene.gd#L22116). Final numeric fade 894.1 ms. Lock cleared 1141.1 ms at [run_scene.gd:22233](../../scripts/run_scene.gd#L22233). Input accepted 1191.1 ms.

| Type | Await / scene node and driver | From confirm (ms) | Relation / evidence |
|---|---|---:|---|
| Await | #1 `_play_player_card` [run_scene.gd:22132](../../scripts/run_scene.gd#L22132) → coroutine `_begin_locked_hand_render_cache` | 29.9–29.9 | series, action |
| Await | #2 `_play_player_card` [run_scene.gd:22146](../../scripts/run_scene.gd#L22146) → coroutine `_animate_card_play_fx` | 35.1–295.3 | series, action |
| Await | #3 `_animate_card_play_fx` [run_scene.gd:22260](../../scripts/run_scene.gd#L22260) → coroutine `_animate_card_proxy_arc` | 37.6–245.2 | series, #2 |
| Await | #4 `_animate_card_proxy_arc` [run_scene.gd:7370](../../scripts/run_scene.gd#L7370) → Tween `tween.finished` from `Tween`, `finished` | 37.6–245.2 | series, #3 |
| Await | #5 `_begin_locked_hand_render_cache` [run_scene.gd:10215](../../scripts/run_scene.gd#L10215) → coroutine `capture` | 195.6–195.6 | parallel (deferred hand capture), action |
| Await | #6 `_animate_card_play_fx` [run_scene.gd:22270](../../scripts/run_scene.gd#L22270) → timer `get_tree().create_timer(CARD_PLAY_HOLD_SECONDS * (0.55 if reduced_motion else 1.0)).timeout` (0.040 s left at await) | 245.2–295.3 | series, #2 |
| Await | #7 `_animate_card_to_pile_fx_and_complete` [run_scene.gd:22274](../../scripts/run_scene.gd#L22274) → coroutine `_animate_card_to_pile_fx` | 295.3–633.7 | parallel (pile flight), fork 1 |
| Await | #8 `_animate_card_to_pile_fx` [run_scene.gd:22303](../../scripts/run_scene.gd#L22303) → coroutine `_animate_card_proxy_arc` | 295.4–633.6 | parallel (pile flight), fork 1, #7 |
| Await | #9 `_animate_card_proxy_arc` [run_scene.gd:7370](../../scripts/run_scene.gd#L7370) → Tween `tween.finished` from `Tween`, `finished` | 295.6–633.6 | parallel (pile flight), fork 1, #8 |
| Await | #10 `_play_player_card` [run_scene.gd:22154](../../scripts/run_scene.gd#L22154) → timer `get_tree().create_timer(0.04 if _reduced_motion_enabled() else 0.08).timeout` (0.080 s left at await) | 295.6–378.3 | series, action |
| Await | #11 `_play_player_card` [run_scene.gd:22155](../../scripts/run_scene.gd#L22155) → coroutine `_animate_player_card_resolution` | 378.3–1132.7 | series, action |
| Await | #12 `_animate_player_card_resolution` [run_scene.gd:23423](../../scripts/run_scene.gd#L23423) → coroutine `_animate_player_action_step` | 379.8–796.4 | series, #11 |
| Await | #13 `_animate_player_action_step` [run_scene.gd:23827](../../scripts/run_scene.gd#L23827) → coroutine `animate_player` | 380.0–380.0 | series, #12 |
| Await | #14 `_animate_player_action_step` [run_scene.gd:24007](../../scripts/run_scene.gd#L24007) → coroutine `prepare` | 380.9–380.9 | series, #12 |
| Await | #15 `_animate_player_action_step` [run_scene.gd:24049](../../scripts/run_scene.gd#L24049) → coroutine `_play_timed_animation_frames` | 382.2–726.3 | series, #12 |
| Await | #16 `_play_timed_animation_frames` [run_scene.gd:23071](../../scripts/run_scene.gd#L23071) → coroutine `_play_sampled_animation_frames` | 382.2–726.3 | series, #15 |
| Await | #17 ×21 `_play_sampled_animation_frames` [run_scene.gd:23107](../../scripts/run_scene.gd#L23107) → 21 frame signal(s), `process_frame` from `SceneTree` (sampler 6 × 0.040 s) | 393.1–726.2 | series, #16 |
| Await | #38 `_animate_player_action_step` [run_scene.gd:24121](../../scripts/run_scene.gd#L24121) → coroutine `_animate_floating_text_presentation` | 726.4–795.4 | series, #12 |
| Await | #39 ×4 `_animate_floating_text_presentation` [run_scene.gd:22924](../../scripts/run_scene.gd#L22924) → 4 frame signal(s), `process_frame` from `SceneTree` | 731.6–792.4 | series, #38 |
| Await | #43 `_animate_death_rewards_and_complete` [run_scene.gd:22706](../../scripts/run_scene.gd#L22706) → coroutine `_animate_death_rewards` | 795.4–795.4 | parallel (death rewards), fork 2 |
| Await | #44 `_animate_player_action_step` [run_scene.gd:24243](../../scripts/run_scene.gd#L24243) → coroutine `_animate_turn_order_alongside_defeats` | 795.4–796.4 | series, #12 |
| Await | #45 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 796.3–796.4 | series, #44 |
| Await | #46 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 796.3–796.3 | series, #45 |
| Await | #47 `_animate_player_action_step` [run_scene.gd:24246](../../scripts/run_scene.gd#L24246) → coroutine `_animate_board_pickup_acquisitions` | 796.4–796.4 | series, #12 |
| Await | #48 `_animate_player_card_resolution` [run_scene.gd:23433](../../scripts/run_scene.gd#L23433) → coroutine `_finish_player_popup_timeline` | 796.4–1090.6 | series, #11 |
| Await | #49 ×18 `_finish_player_popup_timeline` [run_scene.gd:22840](../../scripts/run_scene.gd#L22840) → 18 frame signal(s), `process_frame` from `SceneTree` | 800.4–1090.4 | series, #48 |
| Await | #67 `_animate_player_card_resolution` [run_scene.gd:23435](../../scripts/run_scene.gd#L23435) → timer `get_tree().create_timer(0.04).timeout` (0.040 s left at await) | 1092.1–1132.7 | series, #11 |
| Await | #68 `_play_player_card` [run_scene.gd:22168](../../scripts/run_scene.gd#L22168) → coroutine `_animate_enemy_loss_feedback_between_states` | 1133.0–1133.0 | series, action |
| Await | #69 `_play_player_card` [run_scene.gd:22173](../../scripts/run_scene.gd#L22173) → coroutine `_animate_turn_order_alongside_defeats` | 1133.0–1134.7 | series, action |
| Await | #70 `_animate_turn_order_alongside_defeats` [run_scene.gd:12924](../../scripts/run_scene.gd#L12924) → coroutine `_animate_defeats_and_terrain_destruction` | 1134.7–1134.7 | series, #69 |
| Await | #71 `_animate_defeats_and_terrain_destruction` [run_scene.gd:23121](../../scripts/run_scene.gd#L23121) → coroutine `animate_break` | 1134.7–1134.7 | series, #70 |
| Fork | `_animate_card_to_pile_fx_and_complete` [run_scene.gd:22150](../../scripts/run_scene.gd#L22150) | 295.3 | fork 1, pile flight, parent #0 |
| Fork | `_animate_death_rewards_and_complete` [run_scene.gd:24242](../../scripts/run_scene.gd#L24242) | 795.4 | fork 2, death rewards, parent #12 |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/@Control@8413` ← scripts/board_aim_focus.gd:_present | 1190.6–1190.6 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@8422` ← scripts/board_aim_focus.gd:_present | 1190.6–1190.6 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@8423` ← scripts/board_aim_focus.gd:_present | 1190.6–1190.6 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice2/@Control@8424` ← scripts/board_aim_focus.gd:_present | 1190.6–1190.6 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@8425` ← scripts/board_aim_focus.gd:_present | 1190.6–1190.6 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice4/@Control@8426` ← scripts/board_aim_focus.gd:_present | 1190.6–1190.6 | 1 changed samples |
| Scene state | aim dim, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice5/@Control@8427` ← scripts/board_aim_focus.gd:_present | 1190.6–1190.6 | 1 changed samples |
| Scene state | board, `BoardUnderlay/CombatBoard [surface_feedback_progress]` ← scripts/run_scene.gd:_animate_player_action_step / _animate_floating_text_presentation / scripts/combat_pacing.gd:decorate | 1190.6–1190.6 | 1 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileBackEffect_2_6/TileBurstRear` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 912.4–1075.9 | 6 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileBackEffect_3_5/TileBurstRear` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 912.4–1107.1 | 7 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileBackEffect_3_7/TileBurstRear` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 912.4–1043.8 | 5 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileFrontEffect_2_6/TileBurstFront` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 912.4–1075.9 | 6 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileFrontEffect_3_5/TileBurstFront` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 912.4–1107.1 | 7 changed samples |
| Scene state | board stamp, `BoardUnderlay/CombatBoard/SceneTileFrontEffect_3_7/TileBurstFront` ← scripts/tile_burst_fx.gd:_sample / Stamp.present | 912.4–1043.8 | 5 changed samples |
| Scene state | caption, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/StageRoot/ActionBanner` ← scripts/run_scene.gd:_set_action_banner | 1190.6–1190.6 | 1 changed samples, visible 894.1–1127.2 ms |
| Scene state | hand, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox` ← scripts/hand_fan_container.gd:_process / scripts/run_scene.gd:_refresh_hand_panel / _begin_hand_close_slide | 1190.6–1190.6 | 1 changed samples |
| Scene state | hand card, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@8245/CardScaleFrame/CardWidget` ← scripts/card_widget.gd:_update_pose / play_ready_wave | 1190.6–1190.6 | 1 changed samples |
| Scene state | hand card, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@8254/CardScaleFrame/CardWidget` ← scripts/card_widget.gd:_update_pose / play_ready_wave | 1190.6–1190.6 | 1 changed samples |
| Scene state | hand card, `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@8267/CardScaleFrame/CardWidget` ← scripts/card_widget.gd:_update_pose / play_ready_wave | 1190.6–1190.6 | 1 changed samples |
| Scene state | intent tab, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@8423/IntentTab_enemy_1` ← scripts/intent_badges.gd:TabWindow.configure | 1190.6–1190.6 | 1 changed samples |
| Scene state | intent tab, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@8425/IntentTab_enemy_3` ← scripts/intent_badges.gd:TabWindow.configure | 1190.6–1190.6 | 1 changed samples |
| Scene state | intent tab, `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice4/@Control@8426/IntentTab_enemy_4` ← scripts/intent_badges.gd:TabWindow.configure | 1190.6–1190.6 | 1 changed samples |
| Scene state | popup, `BoardUnderlay/CombatBoard/HudRenderLayer [−3 @ (3, 5) #1]` ← scripts/floating_combat_text.gd:_animate_damage_entry / _animate_effect_entry | 894.1–1062.3 | 11 changed samples, visible 894.1–1043.8 ms |
| Scene state | popup, `BoardUnderlay/CombatBoard/HudRenderLayer [−8 @ (2, 6) #1]` ← scripts/floating_combat_text.gd:_animate_damage_entry / _animate_effect_entry | 894.1–1062.3 | 11 changed samples, visible 894.1–1043.8 ms |
| Scene state | popup, `BoardUnderlay/CombatBoard/HudRenderLayer [−8 @ (3, 7) #1]` ← scripts/floating_combat_text.gd:_animate_damage_entry / _animate_effect_entry | 894.1–1062.3 | 11 changed samples, visible 894.1–1043.8 ms |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/AcolyteCutout_1` ← scripts/acolyte_cutout/renderer.gd pose submission | 894.1–1190.6 | 16 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/CrawlerCutout_3` ← scripts/crawler_cutout/renderer.gd pose submission | 894.1–1190.6 | 16 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/GraveSurgeonCutout_4` ← scripts/grave_surgeon_cutout/renderer.gd pose submission | 894.1–1190.6 | 16 changed samples |
| Scene state | unit pose, `BoardUnderlay/CombatBoard/ProtagonistCutout` ← scripts/protagonist_cutout/renderer.gd pose submission | 894.1–1190.6 | 16 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tl]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 912.4–1190.6 | 3 changed samples |
| Scene state | unit sprite frame, `BoardUnderlay/CombatBoard [tr]` ← scripts/combat_board_view.gd:_process_board_frame / _active_idle_frames_by_source | 912.4–1190.6 | 3 changed samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice0/@Control@8422 [scripts/board_aim_focus.gd:_present]` | 1190.6–1190.6 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice1/@Control@8423 [scripts/board_aim_focus.gd:_present]` | 1190.6–1190.6 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice2/@Control@8424 [scripts/board_aim_focus.gd:_present]` | 1190.6–1190.6 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice3/@Control@8425 [scripts/board_aim_focus.gd:_present]` | 1190.6–1190.6 | 1 active samples |
| Tween running | `BoardUnderlay/CombatBoard/HudRenderLayer/RetainedSlice4/@Control@8426 [scripts/board_aim_focus.gd:_present]` | 1190.6–1190.6 | 1 active samples |
| Tween running | `UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox [scripts/hand_lock_tint.gd locked tint]` | 1190.6–1190.6 | 1 active samples |
| Dead time | None ≥100 ms |  | 0.0 ms |
| Gate | #11 `_animate_player_card_resolution` [run_scene.gd:22155](../../scripts/run_scene.gd#L22155)<br>#11 → #12 `_animate_player_action_step` [run_scene.gd:23423](../../scripts/run_scene.gd#L23423) (416.6 ms)<br>#12 → #15 `_play_timed_animation_frames` [run_scene.gd:24049](../../scripts/run_scene.gd#L24049) (344.1 ms)<br>#15 → #16 `_play_sampled_animation_frames` [run_scene.gd:23071](../../scripts/run_scene.gd#L23071) (344.1 ms)<br>#16 → #17 `get_tree().process_frame` [run_scene.gd:23107](../../scripts/run_scene.gd#L23107) (333.1 ms)<br>#12 → #38 `_animate_floating_text_presentation` [run_scene.gd:24121](../../scripts/run_scene.gd#L24121) (69.0 ms)<br>#38 → #39 `floating feedback frames` [run_scene.gd:22924](../../scripts/run_scene.gd#L22924) (60.8 ms)<br>#11 → #48 `_finish_player_popup_timeline` [run_scene.gd:23433](../../scripts/run_scene.gd#L23433) (294.2 ms)<br>#48 → #49 `popup deadline frames` [run_scene.gd:22840](../../scripts/run_scene.gd#L22840) (290.0 ms)<br>#11 → #67 `post-action settle timer` [run_scene.gd:23435](../../scripts/run_scene.gd#L23435) (40.7 ms) | 378.3–1132.7 | 8.4 ms synchronous work to clear. 49.9 ms from clear to accepted input |
