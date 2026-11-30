# qa-157 smoke route verification

Worktree `codex/qa-157` at `b92fa3f94`. Scope is low-risk recording tooling. The release logs show a travel timeout for `(2, 2)` and two hand selections that returned `-1`. The archived Tharokh frame shows Low Sweep raised with its face unobstructed. The archived map frame shows the destination focused while the lantern remains at the previous room.

## 1. Foreign motion can interrupt both recorded clicks

[`foreign_input.gd:26`](foreign_input.gd#L26) observes the route's left press and defers a single unmarked motion until the press has dispatched. It verifies that the injection happened before the route's release. The probe runs the real seed-1 route, calls `select_mouse` on Dull Bolt in the opening fight at `(1, 1)`, and uses the production `enter_room` step for the first connecting room at `(2, 2)` after the reward.

Before the filter was implemented, the probe reproduced both failures. With no physical left button held, the ordinary motion has an empty button mask. The live hand can clear the held card on that event before the synthetic release. See [`card_widget.gd:884`](../../scripts/card_widget.gd#L884) and [`run_scene.gd:17657`](../../scripts/run_scene.gd#L17657). Map travel goes through the room Button's `pressed` signal, and a motion between press and release can also trip the map's scroll-drag guard. See [`section_map_panel.gd:691`](../../scripts/section_map_panel.gd#L691) and [`section_map_panel.gd:929`](../../scripts/section_map_panel.gd#L929). The probe measures the failed travel outcome, so Godot's private `pressing_inside` flag and the cause of each historical native incident remain unverified.

### Headless probe results

The filter-off and filter-on runs each exited 0. Logs are under `/private/tmp/labyrinth_codex/qa157-probe-off-final/rec.log` and `/private/tmp/labyrinth_codex/qa157-probe-on-final/rec.log`.

```text
QA157 FOREIGN case=hand_select filter=off result=-1 FAIL
QA157 FOREIGN case=map_travel filter=off result=(1, 1) FAIL
QA157 PASS
QA157 FOREIGN case=hand_select filter=on result=1 PASS
QA157 FOREIGN case=map_travel filter=on result=(2, 2) PASS
QA157 PASS
```

## 2. Route-only mouse events

[`route_input.gd:9`](../smoke_recording/route_input.gd#L9) handles unmarked mouse buttons and motion in `_input`, before scene input and GUI dispatch. The internal back child keeps the filter first in reverse input order as the scene changes. [`route.gd:78`](../smoke_recording/route.gd#L78) installs it for both dry and native recordings. [`route_input.gd:33`](../smoke_recording/route_input.gd#L33) retains the native warp and marks each route mouse event. Keyboard and joypad events pass through the filter. Synthetic joypad events retain their original device ID for the existing input bindings and carry a metadata marker. See [`route_input.gd:62`](../smoke_recording/route_input.gd#L62).

### Cursor polling on the hand, board and map paths

The filter handles input events. These gameplay calls can still read the viewport's cursor position or its cached point.

| Path | Poll or caller |
| --- | --- |
| Shared cursor read | `_current_mouse_position` calls `get_viewport().get_mouse_position()`. `_mouse_event_position` falls back to that helper for events without a mouse position. [`run_scene.gd:7369`](../../scripts/run_scene.gd#L7369) |
| Hand hover refresh | `_refresh_hand_gui_hover` checks `viewport.get_mouse_position()` against the hand's recorded point before calling `update_mouse_cursor_state`. [`run_scene.gd:17793`](../../scripts/run_scene.gd#L17793) |
| Hand drag | `_on_card_drag_started` and `_commit_drag_drop` poll through the shared helper when their position arguments are absent. [`run_scene.gd:21760`](../../scripts/run_scene.gd#L21760), [`run_scene.gd:7256`](../../scripts/run_scene.gd#L7256) |
| Hand card targeting on the board | `_sync_click_targeting_arrow` polls through the helper when its stored aim position is unset. [`run_scene.gd:7585`](../../scripts/run_scene.gd#L7585) |
| Board intent hit checks | `_input` and `_on_board_tile_clicked` poll through the helper to compare the cursor with a pinned enemy intent rectangle. Normal tile hover uses the motion event position. [`run_scene.gd:2418`](../../scripts/run_scene.gd#L2418), [`run_scene.gd:22217`](../../scripts/run_scene.gd#L22217), [`combat_board_view.gd:5018`](../../scripts/combat_board_view.gd#L5018) |
| Pinned inspection tooltip | `_refresh_pinned_tooltip_hover_owner` polls directly to create its refresh event. Tooltip placement polls through the shared helper. [`run_scene.gd:5389`](../../scripts/run_scene.gd#L5389), [`run_scene.gd:5449`](../../scripts/run_scene.gd#L5449) |
| Shared cursor context | `_context_provider_value` can fall back to `control.get_local_mouse_position()` when called without a point. The live glyph uses the recorded event point and queries the viewport for the hovered control. [`cursor_feedback.gd:452`](../../scripts/cursor_feedback.gd#L452), [`cursor_feedback.gd:101`](../../scripts/cursor_feedback.gd#L101) |
| Large map | Room hover uses the GUI's mouse-enter and mouse-exit signals. Scroll uses event coordinates and activation uses `Button.pressed`. No direct cursor poll was found in the large-map room path. [`section_map_panel.gd:691`](../../scripts/section_map_panel.gd#L691), [`section_map_panel.gd:946`](../../scripts/section_map_panel.gd#L946) |

The source search also found direct polling on equipment and item overlays, dialogue and opening boon hover, outside these three interaction paths.

## 3. Click failure diagnostics

[`route_input.gd:46`](../smoke_recording/route_input.gd#L46) snapshots the click point, target and canvas rect, then records the viewport's hovered control just before press. [`route.gd:196`](../smoke_recording/route.gd#L196) routes timeout failures through the first-failure logger, which adds live RunScene fields from [`route_diagnostics.gd:20`](../smoke_recording/route_diagnostics.gd#L20). Missing and unusable targets in `click_named`, `enter_room` and `select_mouse` also supply their context. See [`route.gd:271`](../smoke_recording/route.gd#L271), [`route.gd:325`](../smoke_recording/route.gd#L325) and [`route_combat.gd:43`](../smoke_recording/route_combat.gd#L43). Combat phase reports the active actor kind used by the engine's turn check. See [`combat_engine.gd:2176`](../../scripts/combat_engine.gd#L2176).

The forced wrong-index run exited 1 as expected and emitted one diagnostic block. Log at `/private/tmp/labyrinth_codex/qa157-probe-diag-final/rec.log`.

```text
CAP09 DIAG frame=1598 click_point=(626.9413, 865.9734) hovered=/root/RunScene/UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@1279/CardScaleFrame/CardWidget target=/root/RunScene/UiLayer/UiRoot/Backdrop/Margin/MainVBox/BottomStack/HandRow/HandScroll/HandCenter/HandTuckMargin/HandBox/@Control@1287/CardScaleFrame/CardWidget target_rect=[P: (733.4413, 757.2895), S: (215.8992, 298.6292)]
CAP09 DIAG animation_lock=false selected_card_index=0 combat_phase=player large_map_open=false
CAP09 DIAG LogOverlay rect=[P: (1310.0, 682.0), S: (398.0, 48.0)] visible=false text="Entered Shuttered Passage.\nAdded 3 entries to the Grimoire."
ERROR: CAP09 ROUTE: Mouse selected hand card 1 (actual 0)
CAP09 ROUTE: FAIL (2 chapters, 3 witnesses)
```

## 4. Equip prompt lifetime

[`route.gd:295`](../smoke_recording/route.gd#L295) binds the prompt instance ID for readiness and captures the ID for the close wait. The wait still ends if the original prompt is freed or replaced.

### Full dry run

`python3 tools/smoke_recording/record.py --dry-run --out /private/tmp/labyrinth_codex/qa157-dry` exited 0. The route and timing receipts are in that directory, with the engine log at `godot.log`.

```text
CAP09 INPUT FILTER: route-only mouse
CAP09 WITNESS equip_prompt_keep
CAP09 ROUTE: PASS (5 chapters, 29 witnesses)
CAP09 TIMING: PASS (7 performance windows, 15 cohorts, 421 sections)
```

All five chapter titles and 29 witness entries matched the release dry run in order. The frame counter on `craghide_upheaval_playback` moved from `7769` to `8265`. The engine and recorder logs contained zero `Lambda capture` lines.

## Chosen defaults

- `ROUTE_MOUSE_DEVICE = 157009` is the synthetic mouse marker. `ROUTE_JOYPAD_META = &"cap09_route_event"` marks the existing joypad events without changing their device.
- `FOREIGN_OFFSET = Vector2(200, 0)` points the required probe motion to the right. Its empty button mask models a mouse move while no physical button is held.
- `DIAGNOSTIC_CLICK_CARD = "pale_spark"` directs the forced-failure probe to hand index 0 while the route expects Dull Bolt at index 1. The probe uses the existing route seed, layout waits and travel timeout.
- No new `TODO_DESIGN` placeholders.

## Verification notes

- An earlier dry run timed out after clicking the pre-battle Start button in `(3, 0)` and ended with `CAP09 ROUTE: FAIL (4 chapters, 22 witnesses)`. The standalone rerun entered that combat. The earlier log is at `/private/tmp/labyrinth_codex/qa157-dry-opening-hand-first/godot.log`. The timeout's cause remains unverified.
- The standard recorder invokes the task-local runner under its existing `cap-09` ID. The focused probe invocations used `qa-157`.
- The Godot sandbox emitted `ERROR: Condition "ret != noErr" is true. Returning: ""` from macOS system certificate lookup in the headless invocations.
- The task helper showed an empty recorded contract and a `standard` risk tier. Verification followed the brief's low-risk contract.

## Proof for the design owner

The native 1920×1080 capture at 100% UI scale requires a window server. The recorder uses the existing visual probe runner and proof contract.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-157 && env LABYRINTH_CEL_LOOK=all python3 tools/smoke_recording/record.py --out /private/tmp/labyrinth_codex/qa157-native
```
