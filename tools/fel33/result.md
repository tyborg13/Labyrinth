# fel-33 · Enemy attack outlines through units

The implementation is uncommitted on `codex/fel-33`. The comparison baseline is `codex/fel-31` at `00b76f6a5`.

## Implementation

| Decision | Implementation |
| --- | --- |
| 1. Eligible tiles and bodies | Committed enemy danger uses fel-31’s content threshold and hysteresis over the union of rest masks. The covering actor’s painter-depth tile is excluded. A dragon’s body can still cover the other tiles in its footprint. The existing prop window retains its own coverage and painter. |
| 2. Dotted outline | The unit canvas uses the open-floor red outline and dark-band commands with the existing checker grid. The shader clips each on-cell to the frontmost contributing rest silhouette. |
| 3. Draw order | The board attaches `UnitAttackShowThrough` after the body and silhouette passes and before the effects and HUD passes. |
| 4. Rest and motion | Coverage uses the board’s existing dirty submissions. Cached rest masks survive interpolation. A walking or acting body’s contribution is suppressed, then the overlay fades when that body rests. Retained ink also fades when its intent clears. |
| 5. Open floor and legacy paint | The only new draw commands belong to retained unit outlines. Their canvas schedules processing during fades and becomes idle when they settle. |

## Files

- `scripts/board_occlusion_unit_attacks.gd` and `.gdshader` retain the outlines and apply the checker to the body masks.
- `scripts/board_occlusion_silhouettes.gd` shares the fade and checker grid and forwards dirty submissions.
- `scripts/board_occlusion_sources.gd` exposes action-pose membership. `scripts/board_occlusion_alpha.gd` exposes the existing occupancy bits as an atlas image.
- `scripts/combat_board_view.gd` attaches the overlay at the draw boundary.
- `tools/fel33/` contains the paired census and timing tools, comparison crops, parity probe, motion probe, and proof contracts.

## Focused verification

```text
FEL13 FOCUSED PASS checks=42 failures=0
FEL02 FOCUSED PASS checks=122 failures=0
RD02 FOCUSED: PASS (5472 checks, 0 failures)
TEST RESULT: PASS board surface presentation
FEL33 MOTION hidden_frames=24 action_hidden=1 action_rebuilds=0 fade_in=1 fade_out=1 own_tile_excluded=1 depth=1 PASS
FEL26 EDGE off P3 edge_texels=0 PASS
PASS: Rules text lint (16 existing hits)
FEL33 SIDECARS resources=5 PASS
FEL33 SIDECARS resources=1 PASS
FEL33 FEL31_COMPAT branch=10 tiles=23 PASS
FEL33 SETTLED CAPTURES base=10 branch=10 PASS
FEL33 SHELL AND PYTHON SYNTAX PASS
```

UI identity lint ran 25 tests and returned `OK`. The Python default group selected 23 modules, ran 196 tests in 43.972 seconds, and returned `OK`. Git metadata was read-only, so the runner reported that it could not refresh its optional timing cache. [Headless and Python logs](/private/tmp/labyrinth_codex/fel-33/)

The headless capture plan settled all ten moments and 26 crop tiles on both trees. The original fel-31 probe also matched all 23 expected prop-hidden tiles. A crop smoke used saved fel-30 frame 01 as both inputs and wrote one pair and two 2× crops. [Matched geometry](/private/tmp/labyrinth_codex/fel-33/settled-verified/) [Reference crop smoke](/private/tmp/labyrinth_codex/fel-33/reference-crop/comparison/)

The following probe failures reproduced on fel-31.

```text
FEL26 EDGE COUNTS 4 expected 6
FEL26 EDGE window P3 edge_texels=3210 FAIL
FEL26 EDGE always P3 edge_texels=4024 FAIL
COMBAT BOARD PROJECTION TEST: FAIL (1 errors)
```

The board projection observer has stale shadow method signatures. The separate rd-02 silhouette proof references removed `OBJECT_ON` and `OBJECT_OFF` constants. The rd-02 focused check reported 5,472 successful assertions and logged the same unrelated empty shader palette diagnostic on both revisions.

## Six-seed census and parity

Both revisions replayed all 350 fel-30 moment keys to their run recaps. The coverage witness samples the frontmost rest blocker on the tile diamond at the census’s 40% threshold. It counts a body’s share as restored after witnessing on-cell outline ink on that body. The prop witness checks the original fel-31 rosters and residual coverage.

```text
FEL33 HIDDEN_ATTACK cause=unit before=33 after=0 cause=dragon before=38 after=0 PASS
FEL33 PROP_UNCHANGED open_before=76 open_after=76 unit_tile_before=31 unit_tile_after=31 unrestored_before=0 unrestored_after=0 PASS
FEL33 UNCHANGED moments=302 differing=0 PASS
FEL33 REPLAY_PHASE_DIFFERENCES moments=51
FEL33 SAME_REVISION_PHASE_CONTROLS moments=3
FEL33 PASS cases=350
```

The headless parity witness compares stable retained draw inputs. The independent runs had different animated phases in 51 moments. Three further moments had differing prop mask inputs in the paired run. Independent repeats reproduced the differing tiles within the same revision at `30002-04-06-player_turn-00`, `30004-02-07-player_turn-00`, and `30004-04-01-player_turn-00`. The real-renderer readback is in the owner’s windowed parity command. [Controlled census](/private/tmp/labyrinth_codex/fel-33/census-controlled.log) [Same-revision observations](/private/tmp/labyrinth_codex/fel-33/phase-controls/)

## Rebuild timing

The replay selected `30002-04-03-player_turn-00`, which had six active unit windows. Every sample measured 600 forced rebuilds after 600 natural idle frames. The unit layer was idle after the natural frames. The final launcher’s branch-minus-baseline p50 deltas were +0.025 ms, +0.027 ms, and −0.127 ms in the specified pair order.

```text
FEL33 PERF median_rebuild_delta_ms=+0.025 idle_deltas=[0, 0, 0] PASS
```

Whole-sample comparisons returned +0.102 ms and +0.273 ms. The interleaved check alternated 50-rebuild batches within each pair to measure both revisions closer together. Its first run measured +0.012 ms. The final run also verified the standalone timing script and launcher. [Final interleaved timing logs](/private/tmp/labyrinth_codex/fel-33/perf-standalone/)

## Proof for the design owner

Run these from a macOS session with a window server. The sandbox produced headless geometry and a reference-only crop smoke. A launcher flag error selected the visual runner during one headless invocation. I stopped it, corrected the flag handling, and verified the headless capture path. The native launcher uses the visual probe runner at 1920×1080, 100% UI scale, and `LABYRINTH_CEL_LOOK=all`.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-33 && tools/fel33/native.sh \
  /Users/borgerding/workspace/Labyrinth.worktrees/fel-31 \
  /private/tmp/labyrinth_codex/fel-33/native-owner
```

The runner writes both sets of full frames under `native-owner/{base,branch}-frames/`, the baseline-left pairs and 2× crops under `native-owner/comparison/`, and the walk clip under `native-owner/motion/walk.avi`. It fails if an expected tile is missing or the branch checker fails to settle over the tile. The clip uses the production Warden walk renderer and board presentation inputs.

The frozen-scene native parity check samples the no-overlay player moments from the paired census. It reads each frame with the new layer on, off, and restored.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-33 && \
  FEL33_CENSUS=/private/tmp/labyrinth_codex/fel-33/census-verified \
  tools/fel33/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/fel-31 \
  /private/tmp/labyrinth_codex/fel-33/native-parity-owner --parity
```

## Chosen defaults

- The replay retains fel-30’s six seeds, 60 fps simulation and 4× headless presentation. Each headless batch runs two seeds per revision. The inherited replay settle limit is 300 frames with two consecutive ready frames.
- The native roster reserves 01, 03 and 06. The seven additional moments rank by their highest fel-30 unit-body coverage on a telegraph, with ties resolved by moment key. Each comparison crop has 12 px of context and uses the requested 2× nearest-neighbor enlargement.
- The motion probe uses a 9×9 debug board, 20 HP for both actors, a Warden walking two tiles across the danger line at 12 frames per tile, and 30-frame holds at 60 fps.
- Timing inherits fel-31’s 60 setup frames, 600 natural idle frames, 600 forced rebuilds, and a 120-second pair barrier. The timing launcher alternates batches of 50 measured rebuilds within each pair.

No `TODO_DESIGN` placeholders were needed.
