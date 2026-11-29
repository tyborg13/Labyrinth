# fel-27 feedback 1: no hitch as the pre-battle panel appears, a shorter dark dip on Start, and the two suites

I ran `tools/fel27/native.sh` (`/private/tmp/labyrinth_codex/fel27-native.bRIBJL/`, report `native.md`). The door beat,
the dip and the board+HUD together are right, and room entry is about 0.55 s faster (map->pre-battle 2149 -> 1613 ms,
event 2199 -> 1624, board 2340 -> 1785). Keep all of that. Three things remain.

## 1. A 118 ms frame as the pre-battle panel appears (map -> pre-battle)
- **Evidence:** `native.md`, map_prebattle branch: 118.2 ms at 1509.8 ms (dark+pre_battle_entry; top samples
  combat_checkpoint_persist_storage 10.0, stage_board_submission 9.3, refresh_ui_preview_and_tracker_layout 7.5) then
  51.1 ms at 1560.9 (opening_hand_pool_preparation 9.3). Release had 88.4 ms at 2000 ms in the door. Frames:
  `/private/tmp/claude-501/-Users-borgerding-workspace-Labyrinth/020b9ac4-7b92-4113-a7d2-bc6e802828dd/scratchpad/fel27j/map_prebattle_10fps.png`
  (pairs, release left; the panel appears on the branch at about 1.5 s). The panel's entrance loses its first frames.
- **Target:** from the end of the dark dip to the panel's settled frame, no frame over 50 ms natively, and none over
  33 ms headless. The combat checkpoint write, the board submission, the preview/tracker layout and the opening hand
  pool preparation run during the door beat or the dip (where the screen holds still), or on a later idle frame, as
  long as no save boundary moves relative to the state it saves. The panel's look and timing don't change.
- **Check:** `FEL27 <case> prebattle_entry_max_frame_ms before=<> after=<> PASS|FAIL` for map->pre-battle and
  event entry, and the same line in `native.sh`'s table.

## 2. Start: the dip runs about 0.3 s, and Start->ready is 2.59 s
- **Evidence:** `native.md`, start branch: a 178.6 ms frame at 287 ms (dark+opening_layout; stage_board_submission 26.4,
  deferred_layout_turn_order_anchor 9.7, refresh_ui_large_map 6.0). In
  `.../scratchpad/fel27j/start_8fps.png` the branch is dark from about 0.12 s to 0.37 s, so the 0.12 s dip
  became about 0.25-0.3 s. Ready is 2591 ms (release 2688; the brief's target was about 2.3 s).
- **Target:** the dip on Start lasts 0.12 s, as decided. The work behind the 178 ms frame (board submission, the
  turn-order anchor layout, the large map refresh) is prepared while the pre-battle panel is up (it is idle, waiting for
  the player), so the first board frame follows the dip without a frame over 50 ms natively. The large map isn't on
  screen in a fight; if `refresh_ui_large_map` can wait until the map is next opened, it waits. Start->ready at most
  2.4 s natively.
- **Check:** `FEL27 start dip_ms before=<> after=<>` and `FEL27 start max_frame_ms_after_press before=<> after=<>`.

## 3. Update the two suites that assert release timing
The SFX suite expects the door to wait for the full creak, and the card-flow suite expects Start to expose the room in
the same frame. Change only those assertions to the new behaviour (the door beat is 0.64 s and the creak plays on to its
end; Start reveals after the dip). Don't weaken anything else in them.

## Proof
Rerun the probe (`FEL27 PASS cases=N`, release FAIL where behaviour changed), the two updated suites, the pre-battle,
objective HUD, guided tutorial and save/resume checks, `tests/test_ui_identity_lint.py`, and the Python default group.
I run `native.sh` again. Don't commit.
