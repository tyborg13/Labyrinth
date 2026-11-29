# gfix-58 root cause

On untouched `c809793e4`, `threats_at_rest_test.gd` reported
`THREATS AT REST TEST RESULT: FAIL (2 failures / 15731 assertions)`.
Both failures were the owner-sole assertion for `dragon_crowded`'s
`enemy_1`, with Details off and on.

The board anchor stayed at (960, 455.04) for the 2×2 footprint at (2, 2).
The drr-14 merge changed the mirrored front rest art and its source floor
registration. Comparing the first-parent front PNG and registration with
the merged inputs at the same board scale gives the following rectangles.
Rectangles are shown as (x, y, width, height) in pixels.

| Input | Before drr-14 | At c809793e4 |
| --- | --- | --- |
| Source floor anchor, before reflection | (124.75, 177.75) | (107.023681, 220.218653) |
| Source alpha bounds | (16, 13, 227, 230) | (39, 51, 179, 195) |
| Projected opaque bounds | (805.322, 239.5372, 296.9295, 300.8537) | (814.8364, 233.6919, 234.1427, 255.0716) |
| Padded sole rectangle | (872.2188, 518.3397, 152.933, 26.05121) | (853.8454, 469.4592, 119.5251, 23.30429) |

The new art puts the tail contact at source (148, 244), below the lowest
planted claw contact at approximately (106.65, 234.04). The original
whole-body clip starts at source y=234.3 and reaches y=246. Its tight bounds
include the tail and the edge of a claw, then reserve the horizontal gap
between them as sole contact.

Both Details states follow the same search. Coverage prefers the left home
(864, 443.04, 70, 32) over the right home (970, 443.04, 70, 32). Both homes
intersect the hero HUD and the padded sole. The 24 px searches return no
clear candidate on either side. On the left, clearing the hero health frame
(889, 449.0697, 142, 32) would require moving 45 px left or about 25.97 px
up. The initial solve therefore takes the existing fallback at the left
home. The later hero-HUD pass accepts the horizontal candidate
(818.9998, 443.04, 70, 32) and clears the fallback flag. It tests the
hero's HUD and peers without the owner-local sole. The final chip overlaps
the padded sole by (35.15436 × 5.58078) px. The same hero-HUD move clears
the pre-merge sole, whose top was below both chip homes.

## Implementation and rectangle proof

The six dragons now use the cached alpha polygons of their authored claw,
foot and talon parts at their rest offsets. The selected facing, reflection
and live board registration project the parts. The original band height
(6% of the full silhouette) sits on the bottom of the foot geometry, and
the existing 4 px padding applies. Whole-body silhouettes still score side
coverage. The current 24 px search order and fallback are used as before.

In both failing fixtures the corrected sole is (929.0523, 456.3786,
55.90765, 23.30429). The regular hero-HUD move ends at the same exact
chip rectangle and now clears the sole by about 40.05 px horizontally.
The full-precision comparison yielded
`GFIX58 RECT DIFF: 171 fixture states; 572 chip rectangles; 0 changed`.
This includes the 150-case normal/expanded sweep, four additional layout
fixtures, the live hand-zoom fixture, and the live stage checkpoints.

- Fixture rectangles and counts are in [rect-diff.json](rect-diff.json).
- The [before snapshot](/private/tmp/gfix-58-rects-before/rects.json) and [after snapshot](/private/tmp/gfix-58-rects-final/rects.json) contain all 572 rectangles.
- The [untouched-base test log](/private/tmp/gfix-58-base-threats.log), [historical input trace](/private/tmp/gfix-58-trace.log), and [fixed input trace](/private/tmp/gfix-58-trace-after.log) record the failure and the change in the sole geometry.

## Files

- `scripts/intent_chip_placement.gd` lines 11, 16, 19–20, 58, 68, 70–71,
  96–135, 203, 226, 228–229, 232, 242 and 262–267. The local `view`
  declaration formerly at base line 170 moved to line 203.
- `tools/gfix58/chip_rects.gd`, `rect_diff.py` and `rect-diff.json` record and
  compare the fixtures using temporary instrumented copies of the test
  entry points.
- `tools/gfix58/dragon_crowded_probe.gd`, `capture_pair.py` and
  `capture_contract.json` provide the matched visual proof.
- `tools/gfix58/result.md` records the findings and verification.
- The regression uses the existing assertions. The worktree has no new
  permanent test.

## Headless verification

| Check | Exact result | Log |
| --- | --- | --- |
| Threats at Rest | `THREATS AT REST TEST RESULT: PASS (15731 assertions; includes compass suite)` | [Log](/private/tmp/gfix-58-final-threats.log) |
| Intent Chip Placement | `INTENT CHIP PLACEMENT RESULT: PASS (14263 assertions; 0 failures)` | [Log](/private/tmp/gfix-58-final-intent.log) |
| Owner Feet | `PT15 OWNER FEET RESULT: PASS (55 assertions; 0 failures)` | [Log](/private/tmp/gfix-58-final-owner-feet.log) |
| Board Status Plates | `BOARD STATUS PLATES TEST RESULT: PASS (28624 assertions; 0 failures)` | [Log](/private/tmp/gfix-58-final-board-status.log) |
| EL04 Rule Views | `EL04 RULE VIEWS RESULT: PASS (0 failures)` | [Log](/private/tmp/gfix-58-final-rule-views.log) |
| Python suite | `Ran 196 tests in 61.888s` / `OK` | [Log](/private/tmp/gfix-58-python.log) |
| UI identity | `Ran 25 tests in 6.512s` / `OK` | [Log](/private/tmp/gfix-58-ui-identity.log) |
| Rules text | `Ran 3 tests in 0.078s` / `OK` / `PASS: Rules text lint (16 existing hits)` | [Log](/private/tmp/gfix-58-rules-lint.log) |
| Dragon source projection | `GFIX58 DRAGON SOLE SOURCES: 12 views validated with both reflections; 0 failures` | [Log](/private/tmp/gfix-58-dragon-sources.log) |
| Capture setup | `GFIX58 CAPTURE PROBE: PASS (before; check_only=true)` and `GFIX58 CAPTURE PROBE: PASS (after; check_only=true)` | [Log](/private/tmp/gfix-58-capture-final.log) |

Threats at Rest is the existing entry point for the intent suite. A temporary
wrapper also ran that suite and its live hand probe in isolation. The default
Python suite audited 59 modules and ran its 23 product modules. It passed
before the sandbox denied a write to the optional timing cache in the shared
Git directory. EL04 emitted a resource-at-exit diagnostic after passing.

## Chosen defaults and open issues

No `TODO_DESIGN_*` fields were needed. The proof uses an eight-frame settle,
the shipped Vyraketh biome at rest with reduced motion and Details off,
and a luminance check over (780, 390, 230, 150), with minimum range 8 and
standard deviation 2. Both captures use the same settings and composition.

The regression closes the false contact from a dragon tail. The legacy
hero-HUD relocation still receives HUD and peer obstacles. Extending
sole-aware relocation to arbitrary hero-HUD or title moves would require
work in the reserved `intent_badges.gd` call sites.

## Proof for the design owner

Run the matched cel capture at 1920×1080 and 100% UI scale. The wrapper uses
the approved release solver for the before capture and the working-tree
solver for the after capture.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/gfix-58 && python3 tools/gfix58/capture_pair.py --output-dir /private/tmp/gfix-58-windowed
```

The expected paths are
`/private/tmp/gfix-58-windowed/dragon_crowded_before_1920x1080.png` and
`/private/tmp/gfix-58-windowed/dragon_crowded_after_1920x1080.png`, plus
`before-runner.json` and `after-runner.json` in that directory. Windowed
capture and renderer inspection are pending.
