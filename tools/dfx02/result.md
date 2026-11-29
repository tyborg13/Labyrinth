# DFX-02 implementation evidence

The runtime reads the approved JSON directly. The data and mockup reference are byte-identical to the prepared branch.

## Hooks

Each of the following renderers inherits the shared FX entry points. `_ready` mounts the layer after both rigs are loaded, `present` forwards visibility and reduced motion, and `_process` advances FX after the existing pose work.

- [`scripts/vyraketh_cutout/renderer.gd`](../../scripts/vyraketh_cutout/renderer.gd)
- [`scripts/zekarion_cutout/renderer.gd`](../../scripts/zekarion_cutout/renderer.gd)
- [`scripts/iskaldra_cutout/renderer.gd`](../../scripts/iskaldra_cutout/renderer.gd)
- [`scripts/tharokh_cutout/renderer.gd`](../../scripts/tharokh_cutout/renderer.gd)
- [`scripts/vaeloryx_cutout/renderer.gd`](../../scripts/vaeloryx_cutout/renderer.gd)
- [`scripts/noctyrax_cutout/renderer.gd`](../../scripts/noctyrax_cutout/renderer.gd)

Tharokh, Vaeloryx, and Noctyrax use the same entry points so that a future data entry can activate them. The current data leaves each without an FX node.

## Acceptance

1. The body masks use the source texels of the current production parts. The density registry marks these facings as native cleanup. Particle cells are submitted on a two-pixel board grid at 1080p. Board placement follows the board camera, and the existing actor viewport composites the cells.
2. The part shader keys the source HSV before cel look and lerps the post-cel texture. The cached mask confines halo to opaque checkerboard cells. Per-actor glow uses either the sine level or the strongest live arc flash.
3. A worker builds both source-facing caches once per dragon. It finds the whole-body upper silhouette, indexes the painted skin triangles, and filters valid source cells before publication. Birth points use the current sprite or skinned mesh pose, including both mirrored directions. A birth stays in board space.
4. The mote, lick, arc, and glint draw rules use the supplied data and reference. Arc paths reroll in the one-cell-eroded source at the configured interval. A discharge uses the part transform at birth, including for later rerolls. Fade and halo parity use the 30 Hz simulation clock.
5. Glow and particles composite into the existing cutout texture, so the retained board draw applies the usual depth, lighting, tint, hit flash and clipping. The witness checks removal from the FX layer for burrowed, off-board and dead actors. Final rendered layering is part of native proof.
6. Reduced-motion witness levels are Vyraketh 0.531250, Zekarion 0.540000, and Iskaldra 0.468750. Each sustained zero live particles.
7. Missing data creates no layer. The witness exercised Tharokh on the production board.
8. Source coverage and overlay paths appear below. Horizontal reflection uses the same source atlas.
9. The streaming limit is 30 live particles per dragon, from the requested bound. The engine expires particles before accepting new births and drops overflow. Observed steady-state means, peaks and CPU timings appear below.

## Key coverage

Each atlas shows the original production part textures with keyed texels in magenta. The witness JSON includes every part count, overlay path and atlas rectangle. A dash denotes a part absent in that facing.

[`witness.json`](/private/tmp/labyrinth_codex/dfx-02/witness/witness.json)

### Iskaldra

[iskaldra front atlas](/private/tmp/labyrinth_codex/dfx-02/witness/iskaldra-front-keys.png) · [iskaldra rear atlas](/private/tmp/labyrinth_codex/dfx-02/witness/iskaldra-rear-keys.png)

| Part | Front | Rear |
| --- | ---: | ---: |
| `arm_far` | 0 | 1 |
| `arm_near` | 0 | 12 |
| `arm_socket_far` | 0 | 0 |
| `arm_socket_near` | 0 | 0 |
| `foot_far` | 0 | 0 |
| `foot_near` | 0 | 12 |
| `head` | 30 | 23 |
| `hip_fill_far` | 0 | 0 |
| `hip_fill_near` | 0 | 0 |
| `leg_far` | 0 | 0 |
| `leg_near` | 0 | 13 |
| `neck_socket` | 0 | 0 |
| `pelvic_bridge` | — | 0 |
| `tail` | 4 | 148 |
| `tail_socket` | 0 | 0 |
| `talon_far` | 0 | 0 |
| `talon_near` | 0 | 1 |
| `torso` | 0 | 44 |
| `wing_far` | 0 | 115 |
| `wing_near` | 3 | 223 |
| `wing_socket_far` | 0 | 0 |
| `wing_socket_near` | 0 | 0 |
| **Total** | **37** | **592** |

### Vyraketh

[vyraketh front atlas](/private/tmp/labyrinth_codex/dfx-02/witness/vyraketh-front-keys.png) · [vyraketh rear atlas](/private/tmp/labyrinth_codex/dfx-02/witness/vyraketh-rear-keys.png)

| Part | Front | Rear |
| --- | ---: | ---: |
| `cap_fore_far` | 0 | 0 |
| `cap_fore_near` | 0 | 0 |
| `cap_hind_far` | 0 | 0 |
| `cap_hind_near` | 0 | 0 |
| `claw_fore_far` | 15 | 23 |
| `claw_fore_near` | 14 | 6 |
| `claw_hind_far` | 6 | 21 |
| `claw_hind_near` | 6 | 30 |
| `fore_far` | 12 | 0 |
| `fore_near` | 1 | 3 |
| `head` | 105 | 9 |
| `hind_far` | 15 | 28 |
| `hind_near` | 1 | 26 |
| `jaw` | 27 | 2 |
| `mouth_lining` | 3 | 0 |
| `neck` | 103 | 85 |
| `socket_fore_far` | 0 | 0 |
| `socket_fore_near` | 0 | 0 |
| `socket_hind_far` | 0 | 0 |
| `socket_hind_near` | 0 | 0 |
| `tail` | 244 | 434 |
| `torso` | 9 | 39 |
| `wing_far` | 25 | 323 |
| `wing_near` | 380 | 434 |
| **Total** | **966** | **1463** |

### Zekarion

[zekarion front atlas](/private/tmp/labyrinth_codex/dfx-02/witness/zekarion-front-keys.png) · [zekarion rear atlas](/private/tmp/labyrinth_codex/dfx-02/witness/zekarion-rear-keys.png)

| Part | Front | Rear |
| --- | ---: | ---: |
| `cap_head` | 0 | 0 |
| `cap_jaw` | 0 | 0 |
| `cap_tail_base` | 0 | — |
| `cap_upper_far` | 0 | 0 |
| `cap_upper_near` | 0 | 0 |
| `cap_wing_far` | 0 | 0 |
| `cap_wing_near` | 0 | 0 |
| `claw_far` | 0 | 0 |
| `claw_near` | 0 | 0 |
| `foot_far` | 0 | 0 |
| `foot_near` | 0 | 0 |
| `foreleg_far` | 0 | 0 |
| `foreleg_near` | 0 | 0 |
| `head` | 0 | 0 |
| `hindleg_far` | 0 | 0 |
| `hindleg_near` | 0 | 0 |
| `jaw` | 0 | 0 |
| `neck` | 0 | 0 |
| `tail` | 0 | 0 |
| `torso` | 0 | 0 |
| `wing_far` | 0 | 0 |
| `wing_near` | 0 | 0 |
| **Total** | **0** | **0** |

Zekarion has an empty HSV key pool in both facings. With these ranges its visible FX come from the arcs, which have 16,106 eligible front points and 15,263 rear points in the eroded opaque parts.

## Live counts and CPU

The witness samples 120 simulated seconds after three seconds of warm-up, at 60 simulation steps per second. Each board contains one boss. The table measures the main-thread FX update, including board placement, particle simulation, draw submission, and glow uniform updates. The engine used the headless backend on macOS.

| Dragon and facing | Mean CPU µs | P95 CPU µs | Peak live | Observed / expected system counts |
| --- | ---: | ---: | ---: | --- |
| Iskaldra front | 44.03 | 57 | 30 | frost_motes 17.051 / 18.000, ice_glints 2.789 / 3.000 |
| Iskaldra rear | 44.87 | 59 | 30 | frost_motes 17.051 / 18.000, ice_glints 2.789 / 3.000 |
| Vyraketh front | 61.58 | 86 | 30 | embers 21.330 / 21.000, flame_licks 1.283 / 1.350 |
| Vyraketh rear | 60.37 | 85 | 30 | embers 21.330 / 21.000, flame_licks 1.283 / 1.350 |
| Zekarion front | 38.81 | 122 | 5 | coursing_arcs 0.597 / 0.624 |
| Zekarion rear | 39.81 | 128 | 5 | coursing_arcs 0.597 / 0.624 |

A new board is built for each fight. Submission timing includes the entire board and rig setup. FX binding is measured separately. Source preparation ran off-thread and was ready by the time the first submission returned in this run. Later fights reused the cache.

| Dragon | First board submit ms | Later board submit ms | Worker bake ms | First FX bind ms | Later FX bind ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| Iskaldra | 229.808 | 212.161 | 71.960 | 0.607 | 0.571 |
| Vyraketh | 275.553 | 234.302 | 98.499 | 0.983 | 0.690 |
| Zekarion | 289.796 | 261.438 | 128.983 | 0.237 | 0.217 |

## Checks

- `DFX-02 WITNESS: PASS`. Runtime source masks, board grid geometry, both mirrored poses, spawn pools, particle counts, inactive states, and reduced motion passed.
- `DFX-02 SUITE Vyraketh cutout: 2176 cumulative checks, 0 cumulative failures`
- `DFX-02 SUITE Dragon area presentation: 2191 cumulative checks, 0 cumulative failures`
- `DFX-02 SUITE Dragon exchange presentation: 2225 cumulative checks, 0 cumulative failures`
- `DFX-02 FOCUSED: 2225 checks, 0 failures`
- `PASS: Rules text lint (16 existing hits)`

The capture uses the existing FX-18 depth-four boss fixture and real production attack playback. Each dry run reached 120 idle frames at 30 fps, 37 attack frames, and attack contact at recording frame 137. The production settings check confirmed 1920×1080 at 100% UI scale.

| Case | Dry-run result line | Take report |
| --- | --- | --- |
| cinder_breath | `DFX-02 DRY RUN vyraketh: PASS` | [vyraketh take.json](/private/tmp/labyrinth_codex/dfx-02/headless/vyraketh/take.json) |
| storm_lash | `DFX-02 DRY RUN zekarion: PASS` | [zekarion take.json](/private/tmp/labyrinth_codex/dfx-02/headless/zekarion/take.json) |
| whiteout_lance | `DFX-02 DRY RUN iskaldra: PASS` | [iskaldra take.json](/private/tmp/labyrinth_codex/dfx-02/headless/iskaldra/take.json) |

The Godot runner exits successfully despite the sandbox macOS CA lookup warning. The exchange suite deliberately forces a failed analytics acknowledgment and verifies recovery. A focused run also emitted an exit-only ObjectDB warning and `5 resources still in use at exit`. A verbose rerun finished with the same passing checks and did not reproduce those exit diagnostics.

## Chosen defaults

- Witness and FX capture seed `20261127`. The capture uses the existing FX-18 encounter seed, actor placement, production playback and 60 Hz presentation clock.
- Headless witness uses 180 warm-up ticks, 7,200 measured ticks per facing and a 600-frame cache readiness limit. The bone test shifts the root by `Vector2(13, -7)`.
- Key atlas uses a 640 px width, 4 px gutters and a dark comparison background. The JSON records atlas rectangles.
- Native contact still uses the existing contact boundary. The 2× crop samples the midpoint of idle, with a 72 px margin and nearest-neighbour scaling. The strip uses eight 216 px columns, every third recorded frame. The reduced-motion still samples after 12 presentation frames. The visual runner uses a 300-second timeout for framebuffer readback and recording.

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/dfx-02 && tools/dfx02/native.sh
```

For each dragon, the command prints the individual paths under `/private/tmp/labyrinth_codex/dfx-02/native/<dragon>/` for `idle-and-attack.mp4`, `idle.png`, `attack.png`, `strip.png`, `dragon-2x.png`, `reduced-motion.png`, `take.json` and `manifest.json`.

## Open issues

- `TODO_DESIGN` placeholders: none. Zekarion’s zero key coverage is recorded for director tuning.
- The native renderer, its final pixel footprint and depth interaction, and Steam Deck GPU performance require owner-side inspection. The sandbox supplied headless data and capture dry runs.
