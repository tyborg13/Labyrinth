# perf-175 proof

The probe uses the production run scene and the generated routes for seed
`7262026`. It emits the board's tile signal, presses the dossier's Start
button, and waits for the destination presentation to settle. The door trial
plays the final Quick Stab against a one-Health fixture opponent in the same
generated fight, claims the reward through the game handler, and selects the
exit on the cleared board. For Campfire and Scavenger, the setup advances
prior rooms through the engine and starts the measured route at the preceding
room. Each timing case launches separately and repeats twice in its own app
process. The first traversal is cold and the second reuses the renderer and
process caches.

## Headless results

Measurements compare release `06eee49c2` to the uncommitted candidate.
Each cell gives the call count and inclusive milliseconds before → after.
The transition to the pre-battle view, Campfire, and Scavenger includes
the preceding door animation. Begin has its own interval.

| Case | Trial | Fill builds, count / ms | Atlas packs, count / ms | ImageTexture creations, count / ms |
|---|---|---:|---:|---:|
| Door | Cold | 9 → 2 / 909.44 → 71.35 | 18 → 4 / 5.41 → 1.58 | 18 → 4 / 0.22 → 0.08 |
| Door | Warm | 9 → 2 / 917.75 → 76.58 | 18 → 4 / 3.33 → 1.42 | 18 → 4 / 0.17 → 0.23 |
| Pre-battle | Cold | 9 → 2 / 647.66 → 40.66 | 18 → 4 / 6.68 → 1.48 | 18 → 4 / 0.61 → 0.04 |
| Pre-battle | Warm | 9 → 2 / 651.79 → 43.28 | 18 → 4 / 7.13 → 1.87 | 18 → 4 / 0.34 → 0.07 |
| Begin | Cold | 1 → 1 / 4.09 → 4.30 | 1 → 1 / 0.59 → 0.42 | 1 → 1 / 0.01 → 0.01 |
| Begin | Warm | 1 → 1 / 5.39 → 5.37 | 1 → 1 / 0.40 → 0.97 | 1 → 1 / 0.01 → 0.43 |
| Campfire | Cold | 9 → 2 / 848.00 → 240.44 | 18 → 4 / 4.28 → 1.14 | 18 → 4 / 0.21 → 0.05 |
| Campfire | Warm | 9 → 2 / 755.91 → 212.69 | 18 → 4 / 2.41 → 1.05 | 18 → 4 / 0.28 → 0.03 |
| Scavenger | Cold | 9 → 2 / 860.59 → 63.52 | 18 → 4 / 3.41 → 2.54 | 18 → 4 / 0.24 → 0.04 |
| Scavenger | Warm | 9 → 2 / 938.02 → 66.24 | 18 → 4 / 3.19 → 0.84 | 18 → 4 / 0.16 → 0.04 |

In release, `board_occlusion_silhouettes.gd:824–843` substitutes the
opening-frame texture and builds when the ordered asset key list or room
changes. Every measured transition had eight opening-frame builds and
one destination-room build. The destination replaces the animated door and
reconciles the new room's prop keys. Pre-battle adds two texture keys and
removes two. Campfire adds the bonfire frame and standing door and removes
the animated door. Scavenger adds the stall and removes three prior-room
keys. Begin changes the order of the same four keys in place, so its
existing rebuild packs fill once and reuses the edge atlas.

Release `_sync_edge_atlas` at line 914 accounted for 871.04 ms cold
and 878.43 ms warm of the main door case. The per-pixel edge expansion at
`board_occlusion_alpha.gd:2576` ran for new masks, including each door frame.
The candidate blits the changed region and calls `ImageTexture.update()`
when the ordered layout and door slot match. It keeps the release pack
for the first dimension change, destination, and Begin. The faster edge
expansion retains the same alpha threshold, eight neighbours, padding,
and RGBA output. The standalone parity check covers 504 masks.

The remaining headless atlas costs at the named destination beats, cold /
warm, are 22.98 / 26.34 ms for pre-battle, 4.30 / 5.37 ms for Begin,
225.35 / 201.24 ms for Campfire, and 36.17 / 47.05 ms for Scavenger.
Campfire spends 207.49 / 182.88 ms in `_fill_texture_image` on its largest
input and 253.01 / 223.73 ms in `_collect_sources`. The main door case's
seven in-place swaps peak within `_refresh_door_atlases` at 15.39 /
20.81 ms. Its following destination build takes 46.75 / 54.91 ms.
The dummy renderer cannot establish native wall-clock acceptance.

Full per-frame observations, top five intervals, and original source
line numbers are in `.godot/perf175-proof/{release-r3,candidate}/<case>/receipt.json`.
The native boundary is `RenderingServer.frame_post_draw`, a CPU submission
boundary. Each observation has wall, process and draw time where supported.
Headless timing uses `process_frame` boundaries and a last-priority
`_process` callback. The headless probe advances the presentation clock
at 60 fps so it observes all eight door frames even during a long wall
interval. Upload spans measure the synchronous caller interval.

## Proof for the design owner

The complete command runs three interleaved before/after pairs for each
case. Each native invocation waits for the owner to be idle and uses the
director lock. A fresh Metal bundle holds the cold and warm trial for one
case. The second half captures the door at every step, the dossier, the
unit behind a pillar, and the pickup behind a breakable. It repeats both
arms in normal and reduced motion to check capture reproducibility, then
requires exact decoded RGBA equality.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/perf-175 &&
sh tools/perf175/native.sh "/private/tmp/labyrinth_codex/perf175-native-$(date -u +%Y%m%dT%H%M%SZ)"
```

To run a single trace or capture arm, use the same lock and declared
renderer. Set `PROJECT="$PWD"` and `ARM=after` for the candidate, and
use a fresh output directory for each invocation. Add `--reduced-motion` for the
reduced-motion capture.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/perf-175
DT="$PWD/spec/peer_benchmark/director_tools"
C="${C:-$HOME/.claude/skills/orchestrate-codex/scripts/codex_unit.py}"
PROJECT="$PWD/../release"
ARM=before
OUT="/private/tmp/labyrinth_codex/perf175-single-$(date -u +%Y%m%dT%H%M%SZ)"

sh "$DT/wait_owner_idle.sh" &&
python3 "$C" locked -- python3 tools/perf175/run.py trace --native --fresh-metal-bundle \
  --arm "$ARM" --project "$PROJECT" --case door --output "$OUT/trace-$ARM"

sh "$DT/wait_owner_idle.sh" &&
python3 "$C" locked -- python3 tools/perf175/run.py capture \
  --project "$PROJECT" --output "$OUT/capture-$ARM"
```

Timing mode adds scopes only to a disposable overlay of the chosen project.
Capture mode uses the production occlusion source, a fixed 60 fps capture
clock, and a two-frame synchronization step for ambient art. The visual
runner validates 1920×1080 images and writes
`identity/capture-result.json` beside the PNGs. The complete script writes
`paired-tails.jsonl`, including both top fives and the non-event ranked
interval comparison for every pair. Native tail and pixel acceptance are
for the director's WindowServer run.

## Headless reproduction

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/perf-175
python3 tools/perf175/run.py trace --project ../release --output .godot/perf175-before
python3 tools/perf175/run.py trace --output .godot/perf175-after
python3 tools/godot_task_runner.py --task-id perf-175 --stream -- godot \
  --headless --path . --script tools/perf175/edge_check.gd
```

Use `capture-dry-run` in place of `trace` to run the identity sequence under
the dummy renderer, then compare the two output directories using
`python3 tools/perf175/compare.py --atlas-bytes BEFORE AFTER`. The dummy
renderer retains the creation bytes on texture readback after update. The
dry run compares the actual CPU upload buffers against the release atlas.
