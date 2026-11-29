# fel-22: after a hero action, accept input as soon as the result is readable

## Header
- **Why:** this is the feel thread. fel-19 measured how long input stays locked after a hero action. fel-21 found what
  holds it.
  - **Blocked tail:** the time from the last numeric pop-up starting to fade until input is accepted.
    - 1456 ms on a killing blow and 1045 ms on a back-to-back follow-up.
    - 566–598 ms on melee, ranged, self cards, movement cards and openers.
    - 200–297 ms on walks and area attacks.
  - **What holds it**, all in series (`tools/fel21/census.md`):
    - the pop-up fade (165–199 ms);
    - a 40 ms settle;
    - the turn-order rail reflow (322–334 ms);
    - on kills, the death playback (926–1010 ms).
  - The player has already read the result, then waits with no control. The game feels sluggish exactly where Slay the
    Spire and Into the Breach feel crisp.
  - The fix: those beats keep playing, but they no longer hold input.
- **Worktree:** `/Users/borgerding/workspace/Labyrinth.worktrees/fel-22`, branch `codex/fel-22`. The base is
  `codex/fel-21` aede4c02d plus my merge of `codex/release` 3124de009 (8438550eb).
  - It has the fel-19 census (`tools/fel19/`) and the fel-21 await tracer (`tools/fel21/`), both read-only. Compose or
    copy from them into `tools/fel22/`.
- **Owned:**
  - in `scripts/run_scene.gd`, the hero card and movement finish paths (`_play_player_card`,
    `_commit_player_movement`, `_animate_player_card_resolution`, `_animate_player_action_step`,
    `_animate_turn_order_alongside_defeats`) and the input entry points that commit an action;
  - `scripts/combat_pacing.gd`;
  - the turn-order rail motion helpers;
  - `scripts/maquette_cutout_runtime/death_sequence.gd`, only if needed;
  - a new `tools/fel22/`.
- **Hands off:**
  - enemy turns and their pacing (fel-15 owns them on another branch);
  - board drawing in `combat_board_view.gd` (fel-16);
  - card text, data, rules and saves format.
- **Read first:**
  - `tools/fel21/census.md` and `tools/fel21/result.md`;
  - `tools/fel19/result.md`;
  - `scripts/combat_pacing.gd` `overlap_defeats()`. It already lets enemy-phase deaths dissolve without holding the
    timeline ("retained dissolves"), and the hero turn should reuse it.
  - `spec/analytics.md`.
- **Risk tier:** high. This changes when input is accepted on every hero action.

## Decisions (all taste is decided here)
1. **Input-ready point.**
   - **Where:** for every hero card play and move that doesn't end the fight, input is accepted on the frame the last
     numeric pop-up of the action starts its fade. That is fel-19's fade onset.
   - **No numeric pop-up:** for an action with none, input is accepted when its last action beat ends (the walk
     arrives, the card's own effect plays). The ground result and settle that follow don't count.
   - **State first:** the committed state is adopted at that point. That covers `_run_state`, the hand, the card-play
     meter and the turn order, plus the save checkpoint and analytics that follow today in the same order. Everything
     the player can query from then on is the committed state.
2. **Trailing beats.** Whatever is still playing at the input-ready point keeps playing exactly as today. It no longer
   holds input. That covers:
   - the pop-up fade;
   - the 40 ms post-action settle (drop the wait; nothing visible depends on it);
   - the turn-order rail reflow and its defeat dissolve;
   - the death playback and dissolve of units this action killed (reuse the retained-dissolve path);
   - Burst and terrain destruction already in flight;
   - the card's flight to its pile;
   - the hand-close slide.

   A player who waits sees and hears exactly today's presentation, frame for frame.
3. **Read-only input during trailing beats** keeps them playing:
   - pointer movement, hover, card lift, focus moves;
   - inspection pop-ups;
   - selecting a card, aiming it, cancelling the aim.

   One exception: the first frame anything wants to draw a forecast on the turn-order rail, the rail reflow jumps to
   its end layout first. That covers aiming a card, hovering Pass and the Wait preview. Only the rail jumps; deaths
   keep playing.
4. **Committing input finishes every trailing beat in that same frame,** before the new action starts:
   - tweens jump to their end values;
   - death sequences jump to their final frame, with the unit gone;
   - pop-ups that are fading are removed;
   - pending timers fire their completion.

   This covers:
   - confirming a card or a move, playing a Rite, using an item;
   - Pass, Wait;
   - opening the Character menu, Grimoire, large map or pause menu.

   Then the action proceeds exactly as now.
5. **Unchanged (keep today's blocking exactly):**
   - the kill that ends the fight, and everything after it (victory, the missed-equipment resolution, the reward
     reveal);
   - the Warband break;
   - guided-tutorial phases that show a post-card lesson;
   - enemy turns.
   - **Auto-pass:** the automatic pass when no plays or moves remain lets trailing beats finish on their own and never
     jumps them.
   - **Reduced motion:** the same rules, with its own shorter beats.
6. **No new visuals, sounds, text, timings or settings.** No beat changes duration, order or look when the player
   doesn't interrupt.

## Requirements
1. Implement decisions 1–6. Reuse the existing overlap machinery (retained dissolves, the player pop-up timeline that
   already overlaps the next action) rather than building a second one.
2. **The board stays truthful during trailing beats.**
   - A unit the action killed may still be dissolving, but it can't be hovered, targeted or inspected, and it never
     shows in a forecast.
   - Aim previews, targets and forecasts all come from the committed state.
3. **Analytics** (`spec/analytics.md`): events, their order and their fields stay the same. Only their wall time moves
   earlier. If any field measures a duration that this change alters, list it in the result. Don't change it.
4. **Saves:** a checkpoint taken at the input-ready point equals today's post-action checkpoint, byte for byte, for the
   same action.

## Proof
- **Headless, through the task runner (`--task-id fel-22`, fixed 60 fps):**
  1. **fel-19's census on this branch** (copy its runner into `tools/fel22/`):
     - for all 10 actions, the blocked tail is at most 1 frame;
     - the first feedback and every beat's start time are unchanged within 1 frame of release, on uninterrupted takes.

     Print `FEL22 ACTION <id> tail_ms=N release_tail_ms=N`.
  2. **The interrupt matrix.** For each of the 10 actions, commit the next planned input (Pass after the last one) at
     +0 frames, +150 ms and +400 ms after input-ready. Then check:
     - the combat state after that next action equals the uninterrupted take's, by serialized hash;
     - the rail shows the committed order;
     - no unit is left dying or dissolving;
     - no pop-up outlives its fade;
     - zero script errors or warnings.

     Print `FEL22 INTERRUPT <id> at_ms=N PASS|FAIL <reason>`, 30 lines.
  3. **The aim take.** For the killing blow and the melee action, select and aim a card at +0 ms, hold 600 ms, then
     cancel. Check:
     - the death sequence reached its last frame on its own;
     - the rail jumped only on the frame the aim forecast appeared;
     - nothing else jumped.
  4. **Unchanged paths:**
     - the fight-ending kill, the Warband break, the tutorial lesson and auto-pass keep their release timings within
       1 frame;
     - the checkpoint equality of requirement 4 holds for all 10 actions.
  5. **Focused tests:** the combat pacing suites, the turn-order tests, the input-router tests, the save/resume
     witness, `tests/test_ui_identity_lint.py`, and the Python default group. No full suite. No new permanent tests,
     except a save check if you need one.
- **Native proof for the design owner** (the director runs it; give the exact commands):
  - `tools/fel19/native.sh` against this branch: blocked tails ≤ 50 ms and still runs 0.
  - `tools/fel22/movie.sh`, reusing `tools/fel15/movie.sh` and `pair.py` from `codex/fel-15` via `git show`: paired
    release|branch MP4s with both audio tracks, two takes each:
    - **eager player:** it confirms the next planned input on the first frame input is accepted, for the killing blow,
      the back-to-back pair and fixture 12's melee;
    - **patient player:** it waits 2 s before each input, which shows nothing changed.
- **Report:** `tools/fel22/result.md` holds the per-action table (release tail, branch tail, saving), the interrupt
  matrix, the exact commands and the changed files. Don't commit.

## Out of scope
- Enemy-turn pacing.
- Any beat's duration or look.
- Combat speed settings.
- A skip button or hold-to-hurry on the hero turn.
- Card text.
- Board drawing.
