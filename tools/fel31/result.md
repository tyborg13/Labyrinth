# fel-31 implementation and proof

The worktree is on `codex/fel-31`. All changes are uncommitted.

## Feedback 1

The selected capture now waits for the turn or phase banner to clear, the
current turn to reach the board and intent preview, and the exact expected
geometry to be present on two consecutive rendered frames. On the branch
the expected checker must also finish fading in. The probe compares tile
coordinates as integers. Godot's JSON parser represents numbers as floats,
and [6, 6] and [6.0, 6.0] compared unequal in the diagnostic.

The capture also exposed a painted door at tile (4, 8) whose base is in
Umbra. The standing door still covers the visible attack at (3, 7). The
attack mask now includes already painted stone in that case. The ordinary
unit, surface, trap, pickup and edge coverage lists keep their previous
sources. The baseline probe measures the painted stone without enabling
an attack window.

### Settled captures

The dry run matched the director's original ten ranks and all 23 expected
tiles. The headless geometry run recorded the following.

```text
FEL31 ORIGINAL CAPTURE ROSTER PASS ranks=10 tiles=23
FEL31 SETTLED CAPTURES base=10 branch=10 PASS
```

| Rank | Turn | Base frames waited | Branch frames waited |
|---:|---:|---:|---:|
| 02 | 10 | 21 | 21 |
| 06 | 8 | 6 | 2 |
| 10 | 11 | 21 | 21 |
| 12 | 14 | 21 | 21 |
| 15 | 3 | 21 | 21 |
| 16 | 4 | 21 | 21 |
| 17 | 7 | 21 | 21 |
| 19 | 13 | 21 | 21 |
| 21 | 8 | 21 | 21 |
| 23 | 9 | 21 | 21 |

The matched metadata, per-tile projections and branch runner log are in
[settled-verified](/private/tmp/labyrinth_codex/fel-31/round1/settled-verified/).
This run emits geometry JSON. The PNGs come from the native capture command.
[Baseline runner log](/private/tmp/labyrinth_codex/fel-31/round1/settled-painted.log)

### Rebuild and content paint

The rebuild caches attack coverage by tile and standing-prop geometry.
It resolves actor depth once per actor, indexes surface stamps once per
tile set, and retains matching shader parameters and projected layout.
Both processes in a timing pair finish loading and run their 600-frame
idle checks before either timed sample begins. The sample order remains
A/B, B/A, A/B.

The seven-window fixture is 30005-03-11-player_turn-00. All six samples
painted 600 measured frames. The branch-minus-base deltas are in milliseconds.

| Pair | Order | Rebuild p50 | Rebuild p99 | Paint p50 | Paint p99 |
|---:|---|---:|---:|---:|---:|
| 1 | A/B | −0.176 | −0.176 | +0.001 | −0.042 |
| 2 | B/A | −0.127 | −1.342 | −0.003 | +0.021 |
| 3 | A/B | −0.015 | +1.919 | +0.011 | +0.085 |

```text
FEL31 PERF median_rebuild_delta_ms=-0.127 pairs=-0.176,-0.127,-0.015 idle_deltas=[0, 0, 0] PASS
```

The +0.10 ms budget and zero-idle requirement passed with all three signs
negative. Earlier runs with mixed signs were rejected, including the
−0.241 ms median with pairs −0.241, −0.580 and +0.189. [Samples and summary](/private/tmp/labyrinth_codex/fel-31/round1/perf-final.log)

### Six-seed coverage

All six seeded descents reached their recaps on both revisions. The
same 350 moment keys were recorded on each side. Visible doorway stone
and enemy-sourced battlefield forecasts are included in these counts.
The maximum remained seven branch windows at the timing fixture above.

```text
FEL31 HIDDEN_ATTACK cause=prop open_before=76 open_after=0 unit_tile_before=31 unit_tile_after=0 PASS
FEL31 PASS cases=350
```

[Full replay](/private/tmp/labyrinth_codex/fel-31/round1/replay-verified.log)

### No-window parity

The earlier four-way round 1 replay reproduced all 39 differences from the
original report on both same-revision controls. It also reproduced one more
trap pose. The four loot moments and 36 trap moments came from moving
checker content. Equipment's bob samples the wall-clock pulse and traps
advance their idle frames. The log lists every differing moment and its
control group.

```text
FEL31 PARITY ROSTER moments=248
FEL31 PARITY aa_base=40 aa_branch=40 ab=40 ab_only=0 PASS
```

Headless parity compares retained draw inputs. RGBA readback is available
through the native parity command below.
[Four-way replay and moment lists](/private/tmp/labyrinth_codex/fel-31/round1/replay-final.log)

The final replay's first comparison also saw a loot window on the branch
at 30005-02-05-player_turn-00. The branch's repeat did not show the window,
reproducing that difference within the same revision. A separate same-turn
replay held input for 120 process frames on each revision. All 240
draw-input snapshots shared the baseline replay's digest. The diagnostic
pack adds a frame observer to the replay.
[Same-turn observations](/private/tmp/labyrinth_codex/fel-31/round1/animated-control/)

The final four-way replay finished with the following result. The baseline
control reproduced 35 of the original 39 moments. The branch control
reproduced 33. Together they reproduced all 39. The A/B total includes
differences in either cross-revision pair.

```text
FEL31 PARITY ROSTER moments=248
FEL31 PARITY aa_base=36 aa_branch=35 ab=41 ab_only=0 PASS
```

[Final parity output and moment lists](/private/tmp/labyrinth_codex/fel-31/round1/replay-verified.log)

### Focused checks

```text
FEL13 FOCUSED PASS checks=42 failures=0
Ran 196 tests in 46.718s
FAILED (failures=1)
```

The default group failure was test_killing_runner_mid_godot_test_leaves_no_godot_child
with Child did not start. Its module passed all 15 tests alone. The
previously failing approved-content manifest also passed its one test alone.
The round 1 logs are focused-final.log, python-default.log,
python-runner-only.log, and python-approved-only.log.
Shell and Python syntax checks and git diff --check passed. [Logs](/private/tmp/labyrinth_codex/fel-31/round1/)

### Chosen defaults

The settle deadline is 300 frames with two consecutive ready frames.
At 60 fps the deadline is five seconds in the native probe. The headless
replay retains its existing 4× presentation setting. On exiting a recap
the replay allows the existing three setup frames for deferred callbacks
before unloading the scene. The prewarmed timing processes allow 120 s
for the pair barrier and poll every 10 ms. The one-off parity diagnostic
sampled 120 held-input frames per revision. No TODO_DESIGN placeholders
were needed.

The replay packs preceded the final visibility indexing optimization. The
final source collects the same visibility predicate once per tile and only
calls the door display resolver for doors. The final timing and focused
occlusion runs used that source.

## Initial implementation

| Requirement | Implementation |
|---|---|
| 1. Attack tiles open windows | The occlusion source list takes enemy danger from the floor painter's coverage. It includes standalone lob warnings and battlefield rules sourced by an enemy, including the Cantor's Peal forecast in the reference frames. An attack-only tile and an occupied tile use the existing `switched_on` gate. |
| 2. Window paint | The checker draws the floor painter's fill and outline with their existing geometry, colour, width and alpha. The attack occupies its own mask row after the surface stamps and before traps and pickups. The retained paint uses the original pulse clock when the fill pulses. |
| 3. Standing props | Pillar, crate, box and door masks contribute to the attack gate. Actor masks contribute no attack coverage. Actor bodies keep their normal draw slots. |
| 4. Timing | Coverage responds to the existing dirty submission path. The window uses the standard fade, retaining the prior outline during an intent clear and releasing that retained state when the room changes. A separate fill canvas follows the existing pulse redraw while the outline stays retained. |
| 5. Other frames | The open-floor draw calls and styles are shared with the checker. The native parity probe swaps the fel-26 checker shader into the same frozen scene and compares three RGBA readbacks. Headless provides the retained-input comparison. |

The census replays fel-30's viewport input transcript and checks the exact moment roster. It measures the union of standing-prop rest masks over the tile diamond and uses the 40% tile-content threshold. It checks the projected outline against the actual checker plane and measures the residual prop coverage after recognizing the window. The intentional off-cells belong to the same window. This is a headless geometry witness. Native rendering verifies the final raster.

The native parity probe tests the checker change with fixed shader time and blocked render callbacks. The separate side-by-side visual probe runs the actual two worktrees. The worktrees also differ in the hand and RunScene code inherited by the merge.

## Files

- `scripts/board_occlusion_sources.gd` collects committed attack coverage and supplies the projected paint when an attack needs a window.
- `scripts/board_occlusion_silhouettes.gd` retains and shades the attack row in the existing checker workflow.
- `scripts/board_layer_slices.gd` and `scripts/combat_board_view.gd` share the floor telegraph commands with the checker.
- `tools/fel31/` contains the paired replay, measurement, native capture, parity and crop probes, their proof contract, and this report.

## Proof for the design owner

Run the following from a macOS session with a window server. The capture launcher uses `tools/visual_probe_runner.py`, `LABYRINTH_CEL_LOOK=all`, 1920×1080, and 100% UI scale. It writes each tree's PNGs and proof manifest, a 3840×1080 matched pair for each rank, and one aligned 2× crop per expected tile. Each pair has fel-26 on the left. The geometry witness fails the run when an expected tile is absent or the branch lacks checker ink on that tile.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-31 && \
  tools/fel31/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/fel-26 \
  /private/tmp/labyrinth_codex/fel-31/round1/native-feedback-1
```

The native parity option uses the selected no-window moment keys from the matched headless replay. It saves an identical witness and saves all three images for any failed readback.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-31 && \
  tools/fel31/headless.sh /Users/borgerding/workspace/Labyrinth.worktrees/fel-26 \
  /private/tmp/labyrinth_codex/fel-31/headless-owner

cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-31 && \
  FEL31_CENSUS=/private/tmp/labyrinth_codex/fel-31/round1/replay-verified \
  tools/fel31/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/fel-26 \
  /private/tmp/labyrinth_codex/fel-31/round1/native-feedback-1-parity --parity
```

Run the interleaved timing pairs on the completed census's maximum-window fixture.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-31 && \
  tools/fel31/perf.sh /Users/borgerding/workspace/Labyrinth.worktrees/fel-26 \
  "$(cat /private/tmp/labyrinth_codex/fel-31/headless-owner/timing-fixture.txt)" \
  /private/tmp/labyrinth_codex/fel-31/perf-owner
```

## Chosen defaults

- The replay inherits fel-30's 60 fps, 4× headless presentation and normal-speed native presentation. One process per revision keeps the six headless seeds matched while reusing each process's asset caches. The runner allows one hour for a full replay.
- Timing uses 60 settle frames and reuses the first sampled state with the maximum window count. Each sample uses a fresh process and measures 600 natural idle frames and 600 forced rebuilds.
- Proof crops use 12 px of context around the union of both tile bounds before the requested 2× nearest-neighbour enlargement.

No `TODO_DESIGN` placeholders were needed.

## Focused verification

All Godot checks used the fel-31 task runner. The focused results and the
baseline reproduction are under `/private/tmp/labyrinth_codex/fel-31/`.

```text
FEL13 FOCUSED PASS checks=42 failures=0
FEL02 FOCUSED PASS checks=122 failures=0
RD02 FOCUSED: PASS (5472 checks, 0 failures)
TEST RESULT: PASS board surface presentation
FEL26 EDGE off P3 edge_texels=0 PASS
FEL26 EDGE window P3 edge_texels=3210 PASS
FEL26 EDGE always P3 edge_texels=4024 PASS
PASS: Rules text lint (16 existing hits)
FEL31 PYTHON COMPILE PASS
FEL31 SHELL SYNTAX PASS
```

UI identity lint ran 25 tests and returned `OK`. The Godot sidecar guard ran
19 tests and returned `OK`. The native capture plan selected all ten requested
ranks. The crop-only smoke used the existing fel-30 PNGs for both sides.

```text
FEL31 NATIVE frames=10 crops=23 path=/private/tmp/labyrinth_codex/fel-31/native-plan-reference/comparison PASS
```

The default Python group selected 23 modules, ran 196 tests and returned
`FAILED (failures=2)`. The approved-content runtime smoke reached its 30 s
timeout. The runner cancellation test reported `Child did not start`.
The stock board projection test returned
`COMBAT BOARD PROJECTION TEST: FAIL (1 errors)` on both fel-31 and fel-26.
Its helper overrides two shadow methods with stale signatures.
`git diff --check` passed.

## Initial replay and timing history

The first complete paired replay used all six fel-30 seeds and produced 350
matching keys. It covered intent stamps and lob marks before enemy-sourced
battlefield rules were added to cover the Cantor reference frames.

```text
FEL31 HIDDEN_ATTACK cause=prop open_before=36 open_after=0 unit_tile_before=19 unit_tile_after=0 PASS
FEL31 UNCHANGED_INPUTS moments=271 differing=39 FAIL
FEL31 PASS cases=350
```

The retained-input comparison is sensitive to the canvas inputs submitted by
the two independent playbacks, including their fade and bob phases. The 39
differences are recorded in `/private/tmp/labyrinth_codex/fel-31/census.log`.
An identical frozen renderer readback remains to be run.

The complete timing run used `30005-03-11-player_turn-00`, which had four
baseline windows and seven branch windows. All six samples measured 600
content paint frames and zero coverage rebuilds during 600 idle frames.
The branch minus baseline deltas are in milliseconds.

| Pair | Order | Rebuild p50 | Rebuild p99 | Paint p50 | Paint p99 |
|---|---|---:|---:|---:|---:|
| 1 | A/B | −0.157 | −0.373 | −0.022 | +0.391 |
| 2 | B/A | +0.711 | +1.468 | +0.034 | −0.456 |
| 3 | A/B | +0.531 | +0.476 | +0.010 | −0.237 |

```text
FEL31 PERF median_rebuild_delta_ms=+0.531 limit_ms=0.10 idle_deltas=[0, 0, 0] FAIL
```

Timing rows are in `/private/tmp/labyrinth_codex/fel-31/perf-final-summary.log`.
The branch now shares one board-art parameter read across windows in each
rebuild. The retry reached one pair with zero idle rebuilds on both revisions.
Its rebuild p50 and p99 deltas were +24.666 and +45.008 ms. Its paint p50 and
p99 deltas were +0.009 and +13.611 ms. The baseline rebuild p50 rose from
6.550 ms in the previous pair to 69.586 ms at retry startup. Host load reached
54.62, and the retry was stopped after the first pair. Feedback 1 closed
the +0.10 ms gate. Retry logs are in `/private/tmp/labyrinth_codex/fel-31/perf-shared/`.

The later replay, which included the enemy-sourced battlefield-rule warnings,
recorded 125 matched moments before it was stopped under the same host load.
Its coverage witness returned the following.

```text
FEL31 PARTIAL matched=125 open_before=7 unit_tile_before=7 unrestored=0
```

That replay also exposed a digest reader error when a fading canvas retired
before the retained draw order refreshed. The current probe uses a guarded
lookup for that case. Feedback 1 completed the six-seed rerun. The partial evidence is in
`/private/tmp/labyrinth_codex/fel-31/verified-replay/`.

The wider legacy fel-13 witness expects every static prop to count toward the
new floor subjects, including dragon terrain and same-tile props excluded by
fel-31. Its initial full run returned
`FEL13 WITNESS FAIL side=branch fixtures=20 subjects=458 required=113 umbra_hidden=5 failures=16`.
The separate P3 edge assertions and focused content checks passed.
