# fel-27: room entry without dead time or blank frames

## Header
- **Why:** the fel-20 native census (`/Users/borgerding/workspace/Labyrinth.worktrees/fel-20/tools/fel20/captures/native.bUN3kh/descent/`,
  takes `00007-map.prebattle`, `00008-prebattle.combat`, `00066-map.event`) shows the room entry is the slowest
  everyday transition, and most of it is dead or broken:
  - **Map click to pre-battle: 2.17 s.** After the 0.63 s lantern walk, the board shows the hero standing still for
    1.37 s while a small door at the far corner opens (`_play_door_opening_animation`). The door's 8 frames are
    stretched to the door sound's length (1.32 s). Then the room cuts to the bare backdrop for 2-3 frames (an 86 ms
    and a 51 ms frame), and the pre-battle panel fades in.
  - **Pre-battle Start to playable: 2.74 s.** The panel cuts away. For about 0.3 s the turn-order rail, Card Plays,
    Movement and Pass show over the bare backdrop with no board, and a lone forbidden icon (orange ring, slash over a
    red claw) floats in the middle of the screen (frame at 0.12 s), then near the top (0.30 s). The board then pops in
    with the objective banner. The banner takes 1.44 s (pop 0.24, hold 0.56, travel 0.64), then the hand deals (0.97 s).
  - Frame strips: `/private/tmp/claude-501/-Users-borgerding-workspace-Labyrinth/020b9ac4-7b92-4113-a7d2-bc6e802828dd/scratchpad/fel20r/door_strip.png`,
    `combat_entry_strip.png`, `combat_pop_strip.png` (same folder).
- **Worktree:** `/Users/borgerding/workspace/Labyrinth.worktrees/fel-27`, branch `codex/fel-27`, based on
  `codex/release` e028832ed plus the director's merge of `codex/fel-20` (census tools only, 17d63f9c7).
- **Owned:**
  - in `scripts/run_scene.gd`: `_on_map_view_room_selected`, `_play_door_opening_animation`,
    `_continue_pending_escape_after_reward`, the pre-battle preview's open, entry and close
    (`_show_pre_battle_preview`, `_animate_pre_battle_entry`, `_close_pre_battle_preview`, the Start path), and
    `_present_opening_hand_after_combat_entry` up to the point where the opening deal starts;
  - `scripts/combat_objective_hud.gd`: only the intro timing constants;
  - `scripts/event_view.gd`: only its entry, if the event screen needs it for decision 2;
  - new `tools/fel27/`; `tools/fel20/` may be extended, not forked.
- **Hands off:**
  - the hand fan and the deal itself (`_animate_draw_cards_fx` and everything it calls; fel-24 changed them);
  - enemy-turn playback in `run_scene.gd` (fel-22);
  - occluder and show-through drawing in `combat_board_view.gd` (fel-26);
  - board tooltips and hover text (pol-86);
  - the door art, the door sound, the map lantern walk, the pre-battle panel's look, the objective banner's look.
- **Read first:** `tools/fel20/result.md` (measurement method and the checkpoint routes), the functions above,
  `scripts/dragon_arrival.gd` (`prepare`, `play`, `finish`), `scripts/canvas_pipeline_prewarm.gd`.
- **Risk tier:** medium (every room move; save boundaries sit inside these functions).

## Decisions
1. **Door beat: 0.64 s.** The door plays its 8 frames at 0.075 s each plus the 0.04 s settle, whatever the sound's
   length. The door sound starts as today and plays to its end, under the next screen; nothing stops or ducks it at
   the swap. This applies to every room move that plays the door (map choices and Reach the Exit).
2. **Leaving a room: a short dip through the dark backdrop.** After the door beat, the room you're leaving (board,
   units, board HUD) fades to the backdrop over 0.12 s (sine, ease in). Then the next screen runs its own entry:
   - pre-battle: the existing scrim fade (0.16 s) and panel scale (0.20 s), unchanged;
   - an event: its existing entry, unchanged;
   - a board room with no pre-battle: the room (board, units, board HUD together) fades in from the backdrop over
     0.16 s (sine, ease out).
   The top bar (room name, level, buttons) stays on screen throughout. Building the next screen happens while the
   screen is fully dark and still, never during a fade.
3. **Pre-battle Start: the room appears whole.** The panel and its scrim fade out over 0.12 s (sine, ease in). The
   combat room then fades in from the backdrop over 0.16 s (sine, ease out), with the board, units, turn-order rail,
   Card Plays, Movement, Pass and the deck piles together, starting only when the room can draw a complete first
   frame (the opening layout wait happens on the dark backdrop). No frame shows the combat HUD without the board.
   The objective banner starts after one complete frame of the room, as today.
4. **The stray forbidden icon goes.** Find what draws the lone forbidden icon after Start (name it in the report)
   and make it draw only with its owner, inside the room's fade-in. No icon, chip or label draws before its unit or
   board.
5. **Objective banner: 1.04 s.** `INTRO_POP_SECONDS` 0.20, `INTRO_HOLD_SECONDS` 0.40, `INTRO_TRAVEL_SECONDS` 0.44.
   Every delay or duration that runs inside the travel scales by 0.6875 and rounds to 0.01 s:
   `INTRO_SHADOW_FADE_SECONDS` 0.15, `INTRO_CHROME_DELAY_SECONDS` 0.14, `INTRO_CHROME_FADE_SECONDS` 0.18,
   `INTRO_TEXT_FADE_DELAY_SECONDS` 0.25, `INTRO_TEXT_FADE_SECONDS` 0.08, `INTRO_CONTENT_DELAY_SECONDS` 0.36. If one of
   these runs outside the travel, leave it and say so. `INTRO_REDUCED_HOLD_SECONDS` stays 0.65. The deal still
   starts after the banner lands.
6. **Reduced motion:** no fades (cuts), the door shows its last frame as today, and decisions 3 and 4 still hold: no
   HUD without the board, no early icon.
7. **Unchanged:** the lantern walk, the dragon arrival, the deal, input gates' order, save boundaries
   (`_persist_committed_boundary` calls keep their order relative to the state they save), analytics events, the
   guided tutorial's gates, and every sound except decision 1's timing.

## Requirements
1. Implement decisions 1-7. Expected totals at Normal speed: map click to pre-battle input ready about 1.6 s
   (today 2.17 s); Start to input ready about 2.3 s (today 2.74 s).
2. **Smoothness:** no frame over 50 ms while anything on screen moves (door frames, fades, banner, deal). A long
   frame while the screen is fully dark and still is acceptable. Report every frame over 33 ms in both transitions
   with its cause. Don't move work across a save boundary to get there; if a long frame can't move to the dark
   moment safely, report it and leave it.
3. Quitting or closing the window during any new fade leaves the same save as today.
4. No Windows typed-array hazards. `python3 tests/test_ui_identity_lint.py` must not rise.

## Proof
- **Headless, through the task runner (`--task-id fel-27`):** `tools/fel27/probe.gd` drives real room moves with
  viewport input and prints, per case, `FEL27 <case> <check> before=<value> after=<value> PASS|FAIL`:
  - door beat length; the fade-out and fade-in lengths; the banner's three phase lengths;
  - `hud_without_board_frames` and `early_icon_frames` after Start (both 0);
  - the save written when quitting mid-fade equals release's.
  Cases: map to pre-battle, pre-battle Start, map to an event, map to a board room with no pre-battle, Reach the
  Exit to the next room, and reduced motion for each. It must FAIL on release where the decisions change behaviour.
  Final line: `FEL27 PASS cases=N`.
- **Native for the director** (it runs it): one command, `tools/fel27/native.sh <release worktree> <out dir>`,
  1920x1080, 100% UI scale, cel look on (`LABYRINTH_CEL_LOOK=all`), real renderer, Normal speed, audio recorded,
  fresh profile. Use fel-20's route or checkpoints for four takes, on release and the branch: map to pre-battle,
  pre-battle Start to input ready, map to an event, and one board-to-board move. Output per take: a side-by-side MP4
  with audio (release left, both starting at the same input frame), a frame strip at 20 fps across the transition,
  and one line `FEL27 NATIVE <take> <build> ready_ms=N hud_without_board_frames=N max_moving_frame_ms=N`. Inject input
  through the viewport only; never move the OS pointer.
- **Focused tests:** the pre-battle, room-move, door, objective HUD, save/resume boundary and guided tutorial tests
  that exist (find them), `tests/test_ui_identity_lint.py`, and the Python default group. No full suite. No new
  permanent tests.
- **Report:** `tools/fel27/result.md` with every proof line, the forbidden icon's owner, the >33 ms frame table, the
  exact commands and the files changed. Don't commit.

## Out of scope
- The deal's speed or shape, the dragon arrival, the reward sequence after a kill, the title-screen Continue.
- Changing what the pre-battle panel shows, or skipping it.
- New art or sound.
