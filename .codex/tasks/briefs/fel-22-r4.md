# fel-22 round 4 (fresh session): newer input only counts when it's real, and every late focus grab respects it

You are picking up an existing, owner-approved unit in a fresh session. Read `.codex/tasks/briefs/fel-22.md` (the
original brief), `tools/fel22/result.md` (rounds 0-3) and the review below. **Worktree:**
`/Users/borgerding/workspace/Labyrinth.worktrees/fel-22`, branch `codex/fel-22`, HEAD `67d916a0e` (round 3: the
`_combat_focus_input_revision` guard on the hand and board Confirm continuations). Ownership is the original brief's
plus the files named below.

A static review of 67d916a0e (`/private/tmp/labyrinth_codex/review/fel-22-67d916a0e.md`, read it for repros and line
links) found five problems. Fix all five; change nothing the player sees otherwise.

1. **(P2) Input that can't move focus must not count as newer input.** A right-stick X sample of 0.43 (an axis combat
   navigation ignores) or a 1 px mouse motion (below the pointer handoff threshold) bumps the revision, so the old
   Confirm skips its hand return and, in the Shrapnel Bomb / shadow Umbral Snare repro, the player is left with no
   focused control and a hidden cursor. Rule: the revision bumps only on input that would itself move focus, the
   cursor or the modality:
   - stick motion on an axis combat navigation reads, at or past the threshold that navigation acts on;
   - mouse motion that passes the existing pointer-handoff threshold (the one that switches to mouse modality), or
     any mouse button / wheel press;
   - key, D-pad and button presses that navigation or actions consume;
   - GUI focus changes the player caused. Programmatic `grab_focus()` from game code (the guided tutorial's deferred
     grab, prompts) does not count.
   Never leave the player with no focused control and no visible cursor: if the old continuation is skipped and
   nothing newer took focus, the continuation runs as before.
2. **(P2) The surface-skill Confirm must not steal newer focus.** Confirm a Prismatic Instinct placement with the
   controller, click Abilities during the surface animation: the un-awaited skill later queues a focus grab on the
   Abilities sigil behind the open popover. Every deferred or callback focus grab that follows a Confirm
   (this one and any other you find from a search of `grab_focus` / `call_deferred` reached from
   `_controller_activate_current`, `_on_board_tile_clicked` and skill/surface handlers) checks the revision captured
   at the Confirm and does nothing if newer input arrived.
3. **(P3) The deferred layout refresh keeps newer stick movement.** After a targeted card Confirm, a one-tick stick
   move inside the start tile's snap radius is erased when the two-frame layout callback refreshes the candidate with
   cursor sync. When the revision changed since the layout was queued, refresh without resetting the virtual cursor.
4. **(P3) A Turn Clock rebuild keeps a D-pad hold alive.** After a non-final kill, a held direction across surviving
   portraits stops when the rail replaces its controls on the repeat tick. The repeat resolves the replacement
   portrait (same actor) instead of rejecting the detached one.
5. **(P3) Restore the pickup probe's input-unlock assertion** in `tests/item_pickup_probe.gd`: after the trail
   finishes, input unlocks within the same frame budget the old assertion used. It must fail if `_animation_lock`
   stays set.

## Proof
- Headless repro per finding (task runner, `--task-id fel-22`), each failing on 67d916a0e and passing after, printing
  `FEL22R4 <finding> before=<..> after=<..> PASS|FAIL`; then `FEL22R4 PASS findings=5`.
- Rerun round 3's proof lines (pacing, rail, save/resume, movement undo, pickup probe, exception check) and the
  controller/hand focus tests that exist; the UI lint; the Python default group. No full suite. No new permanent
  tests beyond restoring the probe assertion.
- No Windows typed-array hazards.
- Report: a "Round 4" section in `tools/fel22/result.md` with every line, the list of deferred focus grabs you checked,
  and files changed. The native movie command stays as round 3's; say if anything visible could differ. Don't commit.
