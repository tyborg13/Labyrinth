# fel-27 round 4 (fresh session): the floor is whole on every frame, and every route matches release's motion

You are picking up an existing unit in a fresh session. Read, in this order:
1. `.codex/tasks/briefs/fel-27.md` (the original brief; its decisions 1-7 still stand);
2. `.codex/tasks/feedback/fel-27/feedback_2.md` and `feedback_3.md` (what rounds 2-3 changed: release's board slide
   kept, the floor composite);
3. `tools/fel27/result.md` (what is in the worktree now).

**Worktree:** `/Users/borgerding/workspace/Labyrinth.worktrees/fel-27`, branch `codex/fel-27`, HEAD f35c58867
(round 3, committed, merged with `codex/release` 1e56b4fbf). Ownership and hands-off lists are the original brief's.

## What a review found on f35c58867 (all four must be fixed)

**1 (P1). Start reveals a clipped floor.** Native evidence: `/private/tmp/labyrinth_codex/fel27-r3-native/start.mp4`
(release left, branch right, 3840x1080). At 1.0 s the branch's floor ends at a straight horizontal edge around
y=560 (of 1080) through the objective banner and the deal; release's floor is whole. Frame:
`/private/tmp/fel27-review-start-floor.png`. Reported cause: the viewport-sized floor cache is baked while the board
is still 520 px below its destination, so every tile below the viewport's bottom edge is missing from the bake; the
slide then moves that clipped texture into place, and the visible cache sprite suppresses the direct floor draw
(`scripts/run_scene.gd` ~28214, `scripts/combat_board_view.gd` ~2090 and ~5620). Confirm or correct this cause and
state it in the report.
- Requirement: on every frame where the room is visible, every floor tile draws in full, on every route and in
  reduced motion. The cache may only stand in for the direct floor once it holds every tile at the board's current
  transform (or the bake must not depend on where the board sits on screen). Pick the technique; say which.
- Your round-3 `FEL27 FLOOR` check passed while this was visible, so it does not measure the right thing (it samples
  `_cache_image` at `layer.get_global_transform_with_canvas() * layer._tile_center(tile)`, which mixes canvas and
  cache coordinates). Replace it with a check that reads what is actually rendered:
  - headless: for each frame in the transition, the visible floor sprite or direct draw covers every tile centre in
    the board's own coordinates (cache-local coordinates when the cache sprite is the one shown);
  - native: `tools/fel27/floor_check.py <paired mp4>` samples each side's rendered frames at the floor tiles' screen
    centres (positions exported by the native run per frame, so the slide is followed), skipping tiles covered by a
    unit, prop or HUD control, and prints `FEL27 NATIVE_FLOOR <take> <build> frames=N missing=N` plus up to 5
    `FEL27 NATIVE_FLOOR_MISS <take> <build> at_ms=<t> tiles=<n>` lines.
  - Calibration (required, in the report): run `floor_check.py` on the existing r3 recording. It must report misses
    on the branch side of `start.mp4` around 1.0 s and zero on its release side. If it can't see that defect, the
    check is wrong; fix the check before fixing the code.

**2 (P2). The Start slide begins from a different place than release.** Same tween (0.42 s, cubic ease-in-out), but
the paired native capture measured 520 px of travel on the branch and 479 px on release, both ending at y=0. Reported
cause: the branch freezes dossier centering at Start and defers retargeting to the reveal
(`scripts/room_entry_transition.gd` ~47, `scripts/run_scene.gd` ~3876).
- Requirement: on every route (map to board, Start, Reach the Exit, after an event), the board's slide starts from
  the same offset as release's (within 1 px), with release's duration and ease. The only fel-27 differences that stay
  are the original decisions (door beat, dark dip, whole room appearing, banner timing, no early icon).
- Measure it natively from the rendered frames (the board's top tile vertex per frame), not from the tween's
  properties: `FEL27 NATIVE_SLIDE <take> <build> from_px=N to_px=N duration_ms=N`, release and branch side by side.

**3 (P2). The floor pops in after Event Continue.** Enter an event from the map, resolve a choice, press Continue.
The event scrim fades over 0.16 s while the board stays at zero opacity, then the board jumps to full opacity when
`closed` fires (`scripts/run_scene.gd` ~28409, `scripts/event_view.gd` ~686). Release shows the board progressively
under the fading scrim.
- Requirement: after Event Continue the room shows through the scrim as it fades, exactly as release does: no frame
  where the board jumps from hidden to full. Headless line `FEL27 event_continue board_alpha_jump=<max step>`; the
  largest frame-to-frame step in board opacity must not exceed release's.

**4 (P3). Leaving during the Start fade leaks the transition and its tweens.** Freeing the scene during
`fade_preview()` leaves the transition helper, the fade tween and the retained centering tween alive (the fade
coroutine holds the tween while awaiting `finished`, and its callback captures the helper;
`scripts/room_entry_transition.gd` ~53).
- Requirement: freeing the scene at any point in any fel-27 fade or slide leaves no transition helper or tween alive
  and no coroutine resumes on a freed object. Headless teardown cases print
  `FEL27 teardown <phase> leaked_objects=0 PASS`.

## Unchanged
Decisions 1-7 of the original brief, release's slide, saves, analytics, input gate order, the tutorial gates, every
sound. Hands off the deal, enemy-turn playback (fel-22), occluder drawing (fel-26), tooltips (pol-86).

## Proof
- Headless through the task runner (`--task-id fel-27`): the round-3 probe cases plus the new floor, event-continue
  and teardown lines; final line `FEL27 PASS cases=N`. Each new check must FAIL on f35c58867 and PASS after (paste
  both).
- `floor_check.py` calibration output on the r3 recording (above).
- Focused tests as in round 3 (pre-battle, room move, door, objective HUD, save/resume, guided tutorial), the UI
  identity lint, and the Python default group. No full suite, no new permanent tests.
- Native for the director: the same `tools/fel27/native.sh ../release <out>` command, now also writing the per-frame
  tile positions, running `floor_check.py` on every take and printing the NATIVE_FLOOR and NATIVE_SLIDE lines.
  List the exact command.
- Report in `tools/fel27/result.md` (a new "Round 4" section): the confirmed causes, the technique chosen for the
  floor, every proof line, the files changed. Don't commit.
