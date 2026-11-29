# fel-27 feedback 2: the floor is missing after Start, and the board's slide into place has to come back

The owner rejected room-entry (inbox 2026-11-28 04:52 UTC): "The new one looks more broken. The board is gone in the
first clip? And the animation of the board sliding into place is gone in the second one?" Both are right.

## Evidence
- The posted clips: `/private/tmp/claude-501/-Users-borgerding-workspace-Labyrinth/020b9ac4-7b92-4113-a7d2-bc6e802828dd/scratchpad/inbox_media_1128/fel27_start.mp4`
  and `fel27_board_room.mp4` (3840x1080; left is release, right is fe8628201).
- My stills: `.../scratchpad/re_chk/s_stack.png` (Start clip at 0.5, 1.0, 2.0, 3.0 s).
- **Floor missing (bug):** on the right, from the room's fade-in through 2.0 s, the floor tiles aren't drawn. Only the
  pillars, units, doors, the hero's tile outline and the HUD show over the dark backdrop. The floor appears only when
  the guided-run dim comes up at about 3.0 s. Release draws the floor the whole time. My guess at the cause is r1's
  "Start primes board + turn rail during the idle dossier": the floor layer is primed or cached while hidden and never
  redrawn. Find the real cause and name it in the report.
- **Slide gone:** on release, a board room's board slides into place as the room appears. On the branch, the room
  just fades in whole, so the slide either no longer plays or plays while the screen is dark. Also, release's side of
  `fel27_board_room.mp4` never reaches the new room before the clip ends, so the clip can't show the comparison. The
  proof below fixes that.

## Do
1. **Merge first:** `git merge --no-ff --no-commit codex/release` (**1e56b4fbf**, the demo patch-5 candidate). It
   conflicts in `scripts/run_scene.gd`.
   - Keep release's approved behaviour: fel-29's Continue onto the map in one dissolve, fel-28's victory beat, fel-24's
     hand glide, pol-85, fel-26 and fel-32.
   - Keep fel-27's decisions except as changed below.
   - Leave the merge staged and uncommitted. I commit it.
2. **The floor always draws.** On every frame where the room's units or pillars show, its floor shows too. This
   holds after Start, after a door, and with reduced motion. Fix the cause, not the symptom.
3. **Release's board entrance comes back, unchanged.**
   - Find what makes the board slide into place on release. Name the code, distance, duration and easing in the
     report.
   - On every path where release plays it (a door into a board room with no pre-battle, and Pre-battle Start if
     release slides there too), the incoming room enters exactly as release's does: same motion, same timing, same
     order of board, units and HUD.
   - That replaces decision 2's 0.16 s whole-room fade-in and decision 3's fade-in **only where release had the
     slide**. Where release had no slide, keep r1's fade-in.
4. **Keep from fel-27:**
   - the 0.64 s door beat with its sound playing out;
   - the room you leave dips to dark over 0.12 s;
   - the next room is built while the screen is dark and still;
   - no frame shows the combat HUD without the board;
   - the stray forbidden icon stays gone;
   - the 1.04 s objective banner;
   - reduced-motion cuts. With reduced motion the slide is skipped, as on release.

## Proof
- **Headless:** import with 0 script errors. Add a floor-presence check to `tools/fel27/` for each take, each frame
  from the room's first visible unit to input-ready:
  - floor tiles drawn = all;
  - it fails on fe8628201 and passes on the branch.
- **Native** (`tools/fel27/native.sh`, which I run):
  - Make each take run on both sides until that side is input-ready plus 0.5 s, so both sides show the new room
    entering. Pad the shorter side with its last frame.
  - Takes: Pre-battle Start, door into a board room with no pre-battle, door into a pre-battle room, door into an
    event.
  - Add a 4x slow-motion copy of the board-room entry, release left and branch right.
  - Add `FEL27 FLOOR <take> <side> frames=N missing=0` and `FEL27 SLIDE <take> release=<px,s> branch=<px,s>` lines.
- **Focused:** r1's FEL27 checks, fel-29's continue-onto-map checks, the existing door/Start SFX and card-flow suites,
  and the Python default group. No full suite.
- Update `tools/fel27/result.md`. Don't commit.
