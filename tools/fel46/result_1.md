# fel-46 round 1

Decision 7 is implemented in `scripts/run_notice_placement.gd:33`. The single new binding in `scripts/run_scene.gd:6553` passes the turn-order anchor, portrait clip, and painted Details button. The portrait clip bounds the brushes, portraits, Time and Health badges, and any animated overhang. The Details brush draws across the button's rect. The left edge comes from the union of those two paint bounds in canvas coordinates. Anchor movement, paint-control geometry, and visibility signals update the notice's horizontal offsets synchronously.

All three combat cases put the notice's right edge at x=1708 and the rail's paint boundary at x=1720. The notice stays 398 px wide and retains the release bottom of y=730. The nine-unit encounter extends past the notice's top and uses the same column. The first paint after moving, hiding, and restoring the rail also matched the intended placement. The non-combat cases retained the release right edge of x=1898 and each case's release bottom. The round 0 height and margin checks continue to pass.

`tools/fel46/notice.gd:388` pads each measured notice rect by 80 px and clips the crop to the 1920×1080 frame. `tools/fel46/native.sh` and `tools/fel46/native_contract.json` pair five full frames and their five crops with a runner manifest on each tree.

## Release measurements

`codex/release` at `4f1ced177102dfd68b35b88bb459277c2cd810d2`. The release `PASS` records successful fixture sampling. Its negative rail gap records the original overlap.

```text
FEL46 NOTICE case=grimoire_1 lines=1 panel=398.0x106.0 text_h=24 gap_top=12.0 gap_bottom=70.0 bottom=1058.0 base_bottom=1058.0 right=1898.0 rail_left=none rail_gap=none PASS
FEL46 NOTICE case=notice_plus_grimoire lines=2 panel=398.0x106.0 text_h=48 gap_top=12.0 gap_bottom=46.0 bottom=1058.0 base_bottom=1058.0 right=1898.0 rail_left=none rail_gap=none PASS
FEL46 NOTICE case=combat_1 lines=1 panel=398.0x106.0 text_h=24 gap_top=12.0 gap_bottom=70.0 bottom=730.0 base_bottom=730.0 right=1898.0 rail_left=1720.0 rail_gap=-178.0 PASS
FEL46 NOTICE case=combat_2 lines=2 panel=398.0x106.0 text_h=48 gap_top=12.0 gap_bottom=46.0 bottom=730.0 base_bottom=730.0 right=1898.0 rail_left=1720.0 rail_gap=-178.0 PASS
FEL46 LONG_RAIL units=9 extends_past_notice_top=true same_column=true
FEL46 NOTICE case=combat_long_rail lines=2 panel=398.0x106.0 text_h=48 gap_top=12.0 gap_bottom=46.0 bottom=730.0 base_bottom=730.0 right=1898.0 rail_left=1720.0 rail_gap=-178.0 PASS
FEL46 NOTICE case=campfire lines=1 panel=398.0x106.0 text_h=24 gap_top=12.0 gap_bottom=70.0 bottom=766.0 base_bottom=766.0 right=1898.0 rail_left=none rail_gap=none PASS
FEL46 NOTICE case=dialogue lines=1 panel=398.0x106.0 text_h=24 gap_top=12.0 gap_bottom=70.0 bottom=584.0 base_bottom=584.0 right=1898.0 rail_left=none rail_gap=none PASS
FEL46 NOTICE case=departure lines=1 panel=398.0x106.0 text_h=24 gap_top=12.0 gap_bottom=70.0 bottom=936.0 base_bottom=936.0 right=1898.0 rail_left=none rail_gap=none PASS
FEL46 NOTICE case=queued lines=1 panel=398.0x106.0 text_h=24 gap_top=12.0 gap_bottom=70.0 bottom=1058.0 base_bottom=1058.0 right=1898.0 rail_left=none rail_gap=none PASS
FEL46 NOTICE case=longest lines=2 panel=398.0x106.0 text_h=48 gap_top=12.0 gap_bottom=46.0 bottom=1058.0 base_bottom=1058.0 right=1898.0 rail_left=none rail_gap=none PASS
FEL46 BASELINE PASS cases=10
```

## Branch proof

The HUD gaps are the shortest screen-space distances between the box and the visible HUD bounds, minimized over the sampled frames. Hand distances use the actual card controls. Every recorded HUD gap is positive.

```text
FEL46 FIRST_FRAME case=grimoire_1 frames=5 PASS
FEL46 NOTICE case=grimoire_1 lines=1 panel=398.0x48.0 text_h=24 gap_top=12.0 gap_bottom=12.0 bottom=1058.0 base_bottom=1058.0 right=1898.0 rail_left=none rail_gap=none PASS
FEL46 NOTICE case=notice_plus_grimoire lines=2 panel=398.0x72.0 text_h=48 gap_top=12.0 gap_bottom=12.0 bottom=1058.0 base_bottom=1058.0 right=1898.0 rail_left=none rail_gap=none PASS
FEL46 FIRST_FRAME case=combat_1 frames=5 PASS
FEL46 NOTICE case=combat_1 lines=1 panel=398.0x48.0 text_h=24 gap_top=12.0 gap_bottom=12.0 bottom=730.0 base_bottom=730.0 right=1708.0 rail_left=1720.0 rail_gap=12.0 PASS
FEL46 HUD_GAPS case=combat_1 card_plays=574.00 movement=574.00 hand=247.95 pass=140.00 draw=250.07 discard=273.94
FEL46 FIRST_FRAME case=combat_2 frames=5 PASS
FEL46 NOTICE case=combat_2 lines=2 panel=398.0x72.0 text_h=48 gap_top=12.0 gap_bottom=12.0 bottom=730.0 base_bottom=730.0 right=1708.0 rail_left=1720.0 rail_gap=12.0 PASS
FEL46 HUD_GAPS case=combat_2 card_plays=574.00 movement=574.00 hand=247.95 pass=140.00 draw=250.07 discard=273.94
FEL46 LIVE_RAIL original_right=1708.0 moved_right=1738.0 hidden_right=1898.0 shown_right=1708.0 PASS
FEL46 LONG_RAIL units=9 extends_past_notice_top=true same_column=true
FEL46 NOTICE case=combat_long_rail lines=2 panel=398.0x72.0 text_h=48 gap_top=12.0 gap_bottom=12.0 bottom=730.0 base_bottom=730.0 right=1708.0 rail_left=1720.0 rail_gap=12.0 PASS
FEL46 HUD_GAPS case=combat_long_rail card_plays=574.00 movement=574.00 hand=247.95 pass=140.00 draw=250.07 discard=273.94
FEL46 NOTICE case=campfire lines=1 panel=398.0x48.0 text_h=24 gap_top=12.0 gap_bottom=12.0 bottom=766.0 base_bottom=766.0 right=1898.0 rail_left=none rail_gap=none PASS
FEL46 NOTICE case=dialogue lines=1 panel=398.0x48.0 text_h=24 gap_top=12.0 gap_bottom=12.0 bottom=584.0 base_bottom=584.0 right=1898.0 rail_left=none rail_gap=none PASS
FEL46 NOTICE case=departure lines=1 panel=398.0x48.0 text_h=24 gap_top=12.0 gap_bottom=12.0 bottom=936.0 base_bottom=936.0 right=1898.0 rail_left=none rail_gap=none PASS
FEL46 FIRST_FRAME case=queued frames=5 PASS
FEL46 NOTICE case=queued lines=1 panel=398.0x48.0 text_h=24 gap_top=12.0 gap_bottom=12.0 bottom=1058.0 base_bottom=1058.0 right=1898.0 rail_left=none rail_gap=none PASS
FEL46 NOTICE case=longest lines=2 panel=398.0x72.0 text_h=48 gap_top=12.0 gap_bottom=12.0 bottom=1058.0 base_bottom=1058.0 right=1898.0 rail_left=none rail_gap=none PASS
FEL46 GROW_UP rect=[P: (1500.0, 938.0), S: (398.0, 120.0)] text_h=96 bottom=1058.0 home_bottom=1058.0 PASS
FEL46 SHRINK rect=[P: (1500.0, 1010.0), S: (398.0, 48.0)] text_h=24 bottom=1058.0 home_bottom=1058.0 PASS
FEL46 LINE_FLOOR height=48.0 one_line=48.0 PASS
FEL46 PASS cases=10
```

The frame rectangles and text are in `/private/tmp/fel46-r1-branch.log`. The baseline log and edge input are `/private/tmp/fel46-r1-release.log` and `/private/tmp/fel46-r1-edges.json`. Both probe processes exited 0 and both emitted the same one-resource warning at shutdown.

## Focused checks

| Check | Result line |
| --- | --- |
| Full-scene choices and Ember Hearth | `MAIN DOMAIN ASSERTIONS full_scene_choices_program: 774`, `TEST RESULT: PASS` |
| Full-scene clock | `MAIN DOMAIN ASSERTIONS full_scene_clock_program: 2184`, `TEST RESULT: PASS` |
| Heirloom notification | `HEIRLOOM NOTIFICATION TEST RESULT: PASS` |
| Opening boon | `OPENING BOON TEST RESULT: PASS` |
| Save failure and departure | `QA145 PASS cases=3`, `QA145 EVENT_NOTICE_INPUT position_unchanged=true ignores_mouse=true`, `QA145 RECAP_NOTICE_LAYOUT clear=true gap=16.00 size_and_right=true ignores_mouse=true` |
| Save failure round four | `QA145R4 PASS findings=3` |
| Departure recap | `RUN END RECAP: PASS` |
| UI identity lint | `Ran 25 tests in 6.261s`, `OK` |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 35.810s`, `OK` |
| Rules text lint in the default group | `PASS: Rules text lint (16 existing hits)` |
| Native proof script and contract | `bash -n tools/fel46/native.sh` and `python3 -m json.tool tools/fel46/native_contract.json` exited 0 |

The design owner's 48 px height assertion remains at `tests/run_tests.gd:5674`. The read-only Git metadata prevented the optional Python timing-cache write.

## Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-46 && \
  bash tools/fel46/native.sh \
    /Users/borgerding/workspace/Labyrinth.worktrees/release \
    /Users/borgerding/workspace/Labyrinth.worktrees/fel-46 \
    /private/tmp/labyrinth_codex/fel46-native-round1
```

The `release/` and `branch/` output directories each receive `grimoire_1.png`, `notice_plus_grimoire.png`, `combat_2.png`, `combat_long_rail.png`, `campfire.png`, plus the corresponding `_crop.png` files. Each crop is logged with its source rectangle. Round 1 native captures are pending because this sandbox has no window-server access.

## TODO_DESIGN placeholders

None.

## Chosen defaults

- The long-rail probe adds six Crawler fixture units at tiles (2,2) through (7,2) to the existing two-enemy fight.
- The live-rail probe uses a 30 px test movement before hiding and restoring the anchor.
- The native semantic proof region covers the original and shifted positions in both combat captures. Round 0's fixture settle, frame sampling, and capture timeout carry forward.
