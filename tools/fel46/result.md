# fel-46 notice height

The implementation is uncommitted on `codex/fel-46`. The baseline ran in the separate `codex/release` worktree at `4f1ced177102dfd68b35b88bb459277c2cd810d2`.

| Decision | Implementation | Headless proof |
| --- | --- | --- |
| 1. Fit text with a one-line floor | `scripts/run_notice_placement.gd:89` uses the panel's combined minimum from the existing fit-content label and its margin container. The label's fit-content setup is at `scripts/run_scene.gd:4508`. | `grimoire_1` measures 398×48 with 24 px of text. `notice_plus_grimoire` measures 398×72 with 48 px of text. `FEL46 LINE_FLOOR height=48.0 one_line=48.0 PASS`. |
| 2. Keep the 398 px width and wrapping | `scenes/run_scene.tscn:212` and `:214` retain both horizontal offsets. | Every `FEL46 NOTICE` pair reports width 398 and the same line count on release and branch. |
| 3. Keep the bottom edge for each placement | `scenes/run_scene.tscn:216` anchors minimum-size growth upward. `scripts/run_notice_placement.gd:75` computes the bottom before subtracting the height. | Home 1058, combat 730, Hearth 766, dialogue 584 and recap 936 match release. `FEL46 GROW_UP` records a 120 px panel at the same home bottom. |
| 4. Keep the margins | `scenes/run_scene.tscn:219` retains the 16 px horizontal and 12 px vertical margins. | All nine branch notice lines report `gap_top=12.0 gap_bottom=12.0`. |
| 5. Apply each height on the matching frame | `scripts/run_notice_placement.gd:24` listens for minimum-size changes and `:89` applies the size directly. | Four `FEL46 FIRST_FRAME` checks pass for five consecutive samples each, including the combat one-to-two-line update. The extra `FEL46 SHRINK` check passes on the first frame back to one line. |
| 6. Cover every notice path | The shared binding at `scripts/run_scene.gd:6552` covers the existing room, combat and queue callers. `tools/fel46/notice.gd:45` drives those paths with a real RunScene. | `FEL46 PASS cases=9`. The departure case invokes the real recap toast presenter. The save-failure suite also exercises the failure and retry paths end to end. |

## Release proof

The release probe's `NOTICE` status confirms case setup and records the original bottom. The first-frame checks compare release to the requested fit and therefore show the baseline defect.

```text
FEL46 FIRST_FRAME case=grimoire_1 frames=5 FAIL
FEL46 NOTICE case=grimoire_1 lines=1 panel=398.0x106.0 text_h=24 gap_top=12.0 gap_bottom=70.0 bottom=1058.0 base_bottom=1058.0 PASS
FEL46 NOTICE case=notice_plus_grimoire lines=2 panel=398.0x106.0 text_h=48 gap_top=12.0 gap_bottom=46.0 bottom=1058.0 base_bottom=1058.0 PASS
FEL46 FIRST_FRAME case=combat_1 frames=5 FAIL
FEL46 NOTICE case=combat_1 lines=1 panel=398.0x106.0 text_h=24 gap_top=12.0 gap_bottom=70.0 bottom=730.0 base_bottom=730.0 PASS
FEL46 FIRST_FRAME case=combat_2 frames=5 FAIL
FEL46 NOTICE case=combat_2 lines=2 panel=398.0x106.0 text_h=48 gap_top=12.0 gap_bottom=46.0 bottom=730.0 base_bottom=730.0 PASS
FEL46 NOTICE case=campfire lines=1 panel=398.0x106.0 text_h=24 gap_top=12.0 gap_bottom=70.0 bottom=766.0 base_bottom=766.0 PASS
FEL46 NOTICE case=dialogue lines=1 panel=398.0x106.0 text_h=24 gap_top=12.0 gap_bottom=70.0 bottom=584.0 base_bottom=584.0 PASS
FEL46 NOTICE case=departure lines=1 panel=398.0x106.0 text_h=24 gap_top=12.0 gap_bottom=70.0 bottom=936.0 base_bottom=936.0 PASS
FEL46 FIRST_FRAME case=queued frames=5 FAIL
FEL46 NOTICE case=queued lines=1 panel=398.0x106.0 text_h=24 gap_top=12.0 gap_bottom=70.0 bottom=1058.0 base_bottom=1058.0 PASS
FEL46 NOTICE case=longest lines=2 panel=398.0x106.0 text_h=48 gap_top=12.0 gap_bottom=46.0 bottom=1058.0 base_bottom=1058.0 PASS
FEL46 BASELINE PASS cases=9
```

## Branch proof

```text
FEL46 FIRST_FRAME case=grimoire_1 frames=5 PASS
FEL46 NOTICE case=grimoire_1 lines=1 panel=398.0x48.0 text_h=24 gap_top=12.0 gap_bottom=12.0 bottom=1058.0 base_bottom=1058.0 PASS
FEL46 NOTICE case=notice_plus_grimoire lines=2 panel=398.0x72.0 text_h=48 gap_top=12.0 gap_bottom=12.0 bottom=1058.0 base_bottom=1058.0 PASS
FEL46 FIRST_FRAME case=combat_1 frames=5 PASS
FEL46 NOTICE case=combat_1 lines=1 panel=398.0x48.0 text_h=24 gap_top=12.0 gap_bottom=12.0 bottom=730.0 base_bottom=730.0 PASS
FEL46 FIRST_FRAME case=combat_2 frames=5 PASS
FEL46 NOTICE case=combat_2 lines=2 panel=398.0x72.0 text_h=48 gap_top=12.0 gap_bottom=12.0 bottom=730.0 base_bottom=730.0 PASS
FEL46 NOTICE case=campfire lines=1 panel=398.0x48.0 text_h=24 gap_top=12.0 gap_bottom=12.0 bottom=766.0 base_bottom=766.0 PASS
FEL46 NOTICE case=dialogue lines=1 panel=398.0x48.0 text_h=24 gap_top=12.0 gap_bottom=12.0 bottom=584.0 base_bottom=584.0 PASS
FEL46 NOTICE case=departure lines=1 panel=398.0x48.0 text_h=24 gap_top=12.0 gap_bottom=12.0 bottom=936.0 base_bottom=936.0 PASS
FEL46 FIRST_FRAME case=queued frames=5 PASS
FEL46 NOTICE case=queued lines=1 panel=398.0x48.0 text_h=24 gap_top=12.0 gap_bottom=12.0 bottom=1058.0 base_bottom=1058.0 PASS
FEL46 NOTICE case=longest lines=2 panel=398.0x72.0 text_h=48 gap_top=12.0 gap_bottom=12.0 bottom=1058.0 base_bottom=1058.0 PASS
FEL46 GROW_UP rect=[P: (1500.0, 938.0), S: (398.0, 120.0)] text_h=96 bottom=1058.0 home_bottom=1058.0 PASS
FEL46 SHRINK rect=[P: (1500.0, 1010.0), S: (398.0, 48.0)] text_h=24 bottom=1058.0 home_bottom=1058.0 PASS
FEL46 LINE_FLOOR height=48.0 one_line=48.0 PASS
FEL46 PASS cases=9
```

Full frame samples with rectangles and text are in `/private/tmp/fel46-notice-handoff.log`. The baseline run log and bottom-edge input are `/private/tmp/fel46-release.log` and `/private/tmp/fel46-release-bottoms.json`.

## Focused tests

| Check | Observed result |
| --- | --- |
| Full-scene choices and Ember Hearth | `MAIN DOMAIN ASSERTIONS full_scene_choices_program: 774`. Branch `TEST RESULT: FAIL (1 failure(s))`. Release `TEST RESULT: PASS`. |
| Full-scene clock | `MAIN DOMAIN ASSERTIONS full_scene_clock_program: 2184`. `TEST RESULT: PASS`. |
| Heirloom notification | `HEIRLOOM NOTIFICATION TEST RESULT: PASS`. |
| Opening boon | `OPENING BOON TEST RESULT: PASS`. |
| Save failure and departure | `QA145 PASS cases=3`. `QA145 RECAP_NOTICE_LAYOUT clear=true gap=16.00 size_and_right=true ignores_mouse=true`. |
| Save failure recovery round four | `QA145R4 PASS findings=3`. |
| Run-end recap | `RUN END RECAP PROOF: HEADLESS ASSERTIONS ONLY; NO SCREENSHOTS`. `RUN END RECAP: PASS`. |
| UI identity lint | `Ran 25 tests in 5.618s`. `OK`. |
| Rules text lint | `PASS: Rules text lint (16 existing hits)`. |
| Python default group | `SELECTED MODULES: 23 of 59`. `Ran 196 tests in 33.188s`. `OK`. The read-only Git metadata prevented the optional timing-cache update. |
| Native script and contract | `bash -n tools/fel46/native.sh` and `python3 -m json.tool tools/fel46/native_contract.json` exited 0. |

The choices failure is `ERROR: Combat log should have a prominent readable footprint`. The assertion at `tests/run_tests.gd:5674` expects height ≥100 px for a one-line notice and conflicts with decision 1. The remaining assertions in that suite reported no failures.

## Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-46 && \
  bash tools/fel46/native.sh \
    /Users/borgerding/workspace/Labyrinth.worktrees/release \
    /Users/borgerding/workspace/Labyrinth.worktrees/fel-46 \
    /private/tmp/fel46-native
```

The command runs the real renderer with cel look at 1920×1080 and 100% UI scale. Each of `/private/tmp/fel46-native/release/` and `/private/tmp/fel46-native/branch/` receives `grimoire_1.png`, `notice_plus_grimoire.png`, `combat_2.png`, `campfire.png`, and the corresponding `_crop.png` files. The fixed bottom-right crops can fall below the lifted combat and Hearth notices. The full frames include those notices. The sandbox has no window-server access, so captures are pending.

## TODO_DESIGN placeholders

None.

## Chosen defaults

- Probe fixtures use combat seed `88100`, the existing `midfight` fixture, a Hearth state at 8 HP with 180 embers, and four existing Grimoire IDs. A repeated copy of the real save-failure string stresses growth past 106 px.
- Placement fixtures settle for 0.3 seconds and four frames before timing-sensitive checks. Headless sampling uses a fixed 60 FPS. The queued fixture uses its fixed clock to isolate release from expiry.
- The native runner allows 120 seconds for repeated scene loads and capture. The proof contract's region rectangles and luma thresholds check the full-frame notice areas. Production layout uses the scene's existing typography and margins.
