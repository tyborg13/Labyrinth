# fel-27 feedback 4: the native checks sampled nothing; one visible difference

I ran your native command on 06e687776 (`/private/tmp/labyrinth_codex/fel27-r4-native`, log
`/private/tmp/claude-501/-Users-borgerding-workspace-Labyrinth/020b9ac4-7b92-4113-a7d2-bc6e802828dd/scratchpad/fel27_r4_native.log`).
By eye the Start floor is whole on every frame now (`/private/tmp/labyrinth_codex/fel27-r4-start-frames.png`, release
left, branch right, 0.45/0.6/0.8/1.0 s), and the branch is ready ~470 ms sooner on every route. But the proof is empty:

1. **Every native floor and slide line is vacuous.** All 12 takes print `NATIVE_FLOOR ... frames=0 missing=0` and
   `NATIVE_SLIDE ... from_px=0.0 to_px=0.0 duration_ms=0`, and `native.md` presents them as results. The per-frame
   probes exist (start: release 175/176 frames, branch 146/153), but every tile in every probe is marked covered
   (release 8925/8925, branch 7446/7446), so `floor_check.py` skips them all. Cause:
   `tools/fel27/observations.gd` `_native_floor` masks tile centres with `board.rendered_visual_rects()`, which
   includes each floor tile's own draw rect (`_fixed_visual_rects`), so every centre is inside a mask. `vertex_probes`
   is also empty on every frame, so the slide fit has nothing to register.
   - Fix the mask so it holds only what can hide a floor tile: props, pillars, walls, doors, units and their HUD, and
     the HUD controls you already list. A tile's own floor rect never masks it.
   - Make the vacuous case fail loudly: a take where either side samples fewer than 10 frames, or fewer than 30% of
     its floor tiles on the settled frame, prints `FEL27 NATIVE_FLOOR <take> <build> VACUOUS` and the script exits
     non-zero; the same for a slide take with no registered vertex (`FEL27 NATIVE_SLIDE <take> <build> VACUOUS`).
     `native.md` shows FAIL for both.
   - Prove the probe headless: call `_native_floor` in the headless probe on the settled Start and Event Continue
     frames and print `FEL27 NATIVE_PROBE <take> sampled_tiles=<n> of=<m> vertex_probes=<k>` (n >= 50% of m, k >= 1).
   - Re-run `floor_check.py` on THIS recording's indexes offline once the mask logic is fixed in Python too, if the
     covered flag can be recomputed from the exported rects; otherwise say it needs my rerun.
2. **A notice now appears during room entry, under the rail.** On the branch, "Added Tunnel Crawler entry to the
   Grimoire." shows from ~0.45 s of the Start take, during the banner, and the rail's last portrait draws over its words
   ("entry ... Grimoire", `/private/tmp/labyrinth_codex/fel27-r4-notice-crops.png`, top row release, bottom row branch,
   0.5-3.1 s). Release shows no notice in the whole 3.2 s take. Find when release shows it on this route, and make the
   branch show it at the same point relative to the player's first input frame (or the same room-ready event release
   uses). Don't change the notice's look or placement; if release also draws it under the rail when it does appear,
   say so in the report (I'll log it separately).

3. **Reach the Exit refreshes freed UI during teardown (review P2).** Claim a card reward after reaching the exit,
   then free the scene during the outgoing fade: cancellation wakes `_dip_room_entry()`,
   `_continue_pending_escape_after_reward()` returns `false`, and the card-reward handler ignores it and refreshes the
   UI from inside `_exit_tree()` (`get_stretch_transform()` on a null viewport; run_scene.gd:4036 and :28476 in the
   review copy). Honour the `false` return and the `_leaving_tree` state: no UI refresh, no new tween, no save beyond
   the checkpoint already held. Reproduce headless and print `FEL27 TEARDOWN reward_exit errors=0 PASS`.
4. **Start still travels farther than release (review P2).** Measured from the rendered top tile in the paired
   Sooted Grotto take: branch about 518 px, release about 499 px, both 0.42 s cubic ease-in-out. The press-time
   retarget keeps the branch's current dossier offset, which already differs from release's. Target: the board's
   on-screen start offset and travel equal release's for every entry route (within 2 px at 1920x1080, 100% UI scale),
   with the same duration and ease. Measure it from the board's own transform in the headless probe for both builds
   and print `FEL27 SLIDE_TRAVEL <take> release=<px> branch=<px> PASS` for Start, Continue and Event Continue.
5. **The floor bake has no size limit or fallback (review P3).** At max zoom and 125% UI scale a 9x9 board asked
   for 4518x2362 (4K) and 9036x4722 (8K) with 4x MSAA. Don't bake when either side would exceed 4096 px or the
   device's maximum texture size (whichever is smaller); keep drawing the floor directly in that case, exactly as
   before the cache. Also fall back to direct drawing if the bake's texture is invalid on the frame it would be shown.
   Neither path may show an empty floor frame. Print `FEL27 BAKE_LIMIT size=<w>x<h> baked=<true|false> PASS` for the
   1920x1080 default, the 4K max-zoom case and the 8K case.
6. **floor_check must sample the transition itself (review P4).** Besides the VACUOUS rule in item 1, require at
   least 10 sampled frames inside each take's transition window (from the press to the settled board), per build;
   fewer prints `VACUOUS` and exits non-zero. Re-run your synthetic Event Continue case (one good frame before the
   fade, black masked frames after) and show it now fails.

## Proof
- The headless lines above, the round-4 headless lines unchanged, focused tests only for what you touched, the UI
  lint. No full suite, no new permanent tests.
- The native command stays the same; I rerun it.
- A "Round 5" section in `tools/fel27/result.md`. Don't commit.
