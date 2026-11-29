# DFX-03 implementation evidence

## Acceptance

1. Tharokh retains its HSV key for births without a halo bake or glow material. Vaeloryx has no key or glow. Both have zero particles and zero submitted effect cells in reduced motion. Noctyrax's material uniforms follow the supplied sine and hold at `k = 0.437500` in reduced motion.
2. Each grit mote falls along the signed rise curve. The one-cell tail and two-cell big tail sit above the mote. The legacy plotted cells matched byte for byte.
3. The lower-edge pool uses the frontmost opaque part at each bind pixel. The witness reconstructed the whole silhouette from the production part images and matched every eligible cell in the configured band. The seeded choice check confirmed the 60/40 lower-edge and key shares.
4. Explicit interior sources use the same one-cell-eroded art and minimum part-width filter as the legacy arc pool. The witness checked seeded area-weighted sampling through a streak and a glint configuration.
5. Wind streaks use Poisson births, the supplied travel range and the live rig's head side. A birth keeps its direction and origin through later rig turns. The witness checked all sampled ages, both directions, the travel endpoints, both dither parities, growth, hold, shrink, the leading colour, and corners in the four-connected stroke. Checker parity suppresses tail cells. When the early requested length reaches behind the birth point, the tail continues along the same sine curve to preserve the requested length. The existing actor viewport carries the effects through board layering and tint. Headless checks confirmed zero particles when dead, burrowed or out of board visibility.
6. The witness printed every part count and produced eight magenta overlays. The tables and links appear below.
7. Peaks were 13 grit motes, 25 wisps, and 7 gusts, below the inherited cap of 30. Each steady-state mean was within 30% of its expected rate × mean life.

The prepared branch's director data is byte-identical to its committed version. All six renderer hooks use the dfx-02 integration. The glow shader file also needed no change.

## Key and pool coverage

Key counts are raw keyed art pixels. Lower-edge and interior counts are eligible birth cells after mesh and pool filtering. Front and rear refer to the two source atlases. Mirroring reuses the same source cells. A dash means the part is absent from that atlas. [Witness JSON](/private/tmp/labyrinth_codex/dfx-03/witness/witness.json)

### Tharokh

[Front key overlay](/private/tmp/labyrinth_codex/dfx-03/witness/tharokh-front-keys.png) · [Rear key overlay](/private/tmp/labyrinth_codex/dfx-03/witness/tharokh-rear-keys.png) · [Front lower edge overlay](/private/tmp/labyrinth_codex/dfx-03/witness/tharokh-front-lower-edge.png) · [Rear lower edge overlay](/private/tmp/labyrinth_codex/dfx-03/witness/tharokh-rear-lower-edge.png)

| Part | Key front | Key rear | Lower edge front | Lower edge rear |
| --- | ---: | ---: | ---: | ---: |
| `body_under_fore_far` | 2 | 10 | 0 | 0 |
| `body_under_fore_near` | 13 | 30 | 0 | 0 |
| `body_under_hind_far` | 19 | 6 | 0 | 0 |
| `body_under_hind_near` | 3 | 46 | 0 | 0 |
| `claw_fore_far` | 127 | 8 | 76 | 26 |
| `claw_fore_near` | 116 | 93 | 51 | 49 |
| `claw_hind_far` | 0 | 9 | 9 | 18 |
| `claw_hind_near` | 2 | 51 | 33 | 26 |
| `fore_far` | 22 | 19 | 11 | 2 |
| `fore_near` | 55 | 13 | 0 | 31 |
| `head` | 406 | 310 | 51 | 39 |
| `hind_far` | 0 | 2 | 4 | 4 |
| `hind_near` | 14 | 45 | 5 | 18 |
| `neck` | 185 | 64 | 4 | 0 |
| `tail` | 205 | 519 | 16 | 12 |
| `torso` | 52 | 179 | 37 | 32 |
| `wing_far` | 51 | 170 | 32 | 32 |
| `wing_near` | 285 | 337 | 95 | 66 |
| **Total** | **1557** | **1911** | **424** | **355** |

### Noctyrax

[Front key overlay](/private/tmp/labyrinth_codex/dfx-03/witness/noctyrax-front-keys.png) · [Rear key overlay](/private/tmp/labyrinth_codex/dfx-03/witness/noctyrax-rear-keys.png)

| Part | Key front | Key rear |
| --- | ---: | ---: |
| `claw_fore_far` | 5 | 6 |
| `claw_fore_near` | 1 | 15 |
| `claw_hind_far` | 0 | 0 |
| `claw_hind_near` | 4 | 2 |
| `fore_far` | 8 | 8 |
| `fore_near` | 9 | 11 |
| `head` | 77 | 39 |
| `hidden_fore_near` | 22 | 19 |
| `hidden_wing_far` | — | 3 |
| `hidden_wing_near` | 13 | 27 |
| `hidden_wing_near_base` | 21 | — |
| `hind_far` | 2 | 42 |
| `hind_near` | 7 | 2 |
| `neck` | 192 | 8 |
| `tail` | 35 | 17 |
| `torso` | 13 | 2 |
| `wing_far` | 279 | 679 |
| `wing_near` | 681 | 1179 |
| **Total** | **1369** | **2059** |

### Vaeloryx

[Front interior overlay](/private/tmp/labyrinth_codex/dfx-03/witness/vaeloryx-front-inside.png) · [Rear interior overlay](/private/tmp/labyrinth_codex/dfx-03/witness/vaeloryx-rear-inside.png)

| Part | Interior front | Interior rear |
| --- | ---: | ---: |
| `arm_cap_far` | 0 | — |
| `arm_cap_near` | 90 | — |
| `arm_far` | 144 | 85 |
| `arm_near` | 270 | 75 |
| `back_underwing` | 355 | — |
| `body_attachment_fill` | — | 272 |
| `claw_far` | 193 | 0 |
| `claw_hind` | 171 | 117 |
| `claw_near` | 249 | 90 |
| `head` | 710 | 731 |
| `hind_cap` | 99 | — |
| `hind_limb` | 117 | 222 |
| `neck` | 549 | 623 |
| `tail` | 3311 | 2576 |
| `torso` | 1405 | 272 |
| `wing_far` | 2691 | 3199 |
| `wing_near` | 2693 | 2158 |
| `wing_socket_far` | 192 | — |
| `wing_socket_near` | 424 | — |
| **Total** | **13663** | **10420** |

## CPU and live counts

The macOS headless witness ran 7,200 measured steps at 60 Hz after 180 warm-up steps per facing. The per-frame interval includes board placement, particle updates, draw submission, and any glow uniform updates. Peak and mean are live particles, including cells suppressed by dither.

| Dragon and facing | Mean CPU µs | P95 CPU µs | Peak live | Observed / expected live |
| --- | ---: | ---: | ---: | ---: |
| Tharokh front | 28.78 | 45 | 13 | 4.905 / 4.900 |
| Tharokh rear | 28.30 | 45 | 13 | 4.905 / 4.900 |
| Noctyrax front | 42.06 | 58 | 25 | 14.008 / 14.400 |
| Noctyrax rear | 42.50 | 58 | 25 | 14.008 / 14.400 |
| Vaeloryx front | 22.58 | 35 | 7 | 1.456 / 1.470 |
| Vaeloryx rear | 26.01 | 37 | 7 | 1.456 / 1.470 |

Each fight builds a new board. Submit time includes board and rig setup. The worker bakes both source facings once per dragon. The first bind publishes the source and creates any glow textures and materials. The later bind uses the cached source and textures.

| Dragon | First board submit ms | Later board submit ms | Worker bake ms | First FX bind ms | Later FX bind ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| Tharokh | 250.341 | 230.875 | 95.415 | 0.451 | 0.457 |
| Noctyrax | 258.907 | 238.037 | 89.803 | 1.065 | 1.278 |
| Vaeloryx | 268.868 | 278.973 | 99.885 | 0.182 | 0.193 |

## Headless checks

- `DFX-03 REGRESSION: 2880 frames byte-identical`. The baseline was captured before editing in the prepared worktree. Its diff from `2539e48bc` contained only the appended director entries for the new trio. Each dragon ran four 240-frame samples, one per direction. The files store sorted integer cells and float RGBA channels. Both binaries have SHA-256 `87d5bccef3417c6f5ef4a36146299fa0ff040aaf445104910e9b542cef26e9ab`. [Baseline](/private/tmp/labyrinth_codex/dfx-03/dfx-02.cells) · [Current](/private/tmp/labyrinth_codex/dfx-03/witness/dfx-03.cells)
- `DFX-03 WITNESS: PASS`. [Witness report](/private/tmp/labyrinth_codex/dfx-03/witness/witness.json)
- `DFX-02 WITNESS: PASS` through `tools/dfx03/legacy_witness.gd`. The wrapper runs the original witness with Tharokh omitted from that process's data, reproducing the old undeclared-dragon fixture. The direct invocation on the expanded production data returned `DFX-02 CHECK FAILED: Undeclared dragon allocates no FX node` and `DFX-02 WITNESS: FAIL`. That assertion assumes Tharokh has no FX entry. [Legacy fixture run](/private/tmp/labyrinth_codex/dfx-03/legacy/witness.json) · [Direct run](/private/tmp/labyrinth_codex/dfx-03/legacy-direct/witness.json)
- `DFX-02 SUITE Vyraketh cutout: 2176 cumulative checks, 0 cumulative failures`
- `DFX-02 SUITE Dragon area presentation: 2191 cumulative checks, 0 cumulative failures`
- `DFX-02 SUITE Dragon exchange presentation: 2225 cumulative checks, 0 cumulative failures`
- `DFX-02 FOCUSED: 2225 checks, 0 failures`
- `PASS: Rules text lint (16 existing hits)`, `Ran 3 tests`, `OK`
- `git diff --check` and `sh -n tools/dfx03/native.sh` exited 0.

The Godot runner reported the macOS system CA lookup warning. The exchange fixture deliberately exercised a failed analytics acknowledgment and recovery.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/dfx-03 && python3 tools/godot_task_runner.py --task-id dfx-03 --stream -- godot --headless --path . --script tools/dfx03/witness.gd
cd /Users/borgerding/workspace/Labyrinth.worktrees/dfx-03 && python3 tools/godot_task_runner.py --task-id dfx-03 --stream -- godot --headless --path . --script tools/dfx03/legacy_witness.gd -- --out /private/tmp/labyrinth_codex/dfx-03/legacy
cd /Users/borgerding/workspace/Labyrinth.worktrees/dfx-03 && python3 tools/godot_task_runner.py --task-id dfx-03 --stream -- godot --headless --path . --script tools/dfx02/focused.gd
cd /Users/borgerding/workspace/Labyrinth.worktrees/dfx-03 && tools/dfx03/native.sh --dry-run
```

The dfx-03 witness uses the preserved baseline above by default. It accepts an output directory and a baseline file as positional arguments after `--`.

### Capture dry runs

All three dry runs checked the production boss facing the hero, the attack contact at recording frame 137, and a reduced-motion fight at 1920×1080 and 100% UI scale. The headless runs emitted take metadata.

| Result line | Encounter | Idle / attack frames | Metadata |
| --- | --- | ---: | --- |
| `DFX-03 DRY RUN tharokh: PASS` | `bedrock_breath` | 120 / 37 | [take.json](/private/tmp/labyrinth_codex/dfx-03/headless/tharokh/take.json) |
| `DFX-03 DRY RUN noctyrax: PASS` | `starless_breath` | 120 / 37 | [take.json](/private/tmp/labyrinth_codex/dfx-03/headless/noctyrax/take.json) |
| `DFX-03 DRY RUN vaeloryx: PASS` | `skyhook` | 120 / 38 | [take.json](/private/tmp/labyrinth_codex/dfx-03/headless/vaeloryx/take.json) |

## Chosen defaults

- Reused the dfx-02 witness and capture seed `20261127`, 60 Hz presentation and sample clock, 240-tick regression windows, 180 warm-up and 7,200 measurement ticks, 600-frame source readiness limit and two-pixel board grid check. The compatibility wrapper uses a separate output directory.
- Proof-only particle origin `(64, 64)`, four grit ages `0.00, 0.24, 0.55, 0.76`, 180 streak ages per direction and travel endpoint, 512 seeded draws per pool check, and 90 reduced-motion ticks. The glow check samples through the first complete period.
- Reused the 640 px part atlas, 4 px gutters, dark background, and magenta overlay ink from dfx-02.
- Selected the existing production fixture attacks Bedrock Breath, Starless Breath and Skyhook. Reused the FX-18 encounter seed, placement, and playback. Inherited the dfx-02 capture settings of 30 fps recording, four seconds of idle, every third frame in an eight-column strip of 216 px tiles, a midpoint crop with a 72 px margin at 2× nearest-neighbour scale, a 12-frame reduced-motion still, and a 300-second visual runner timeout.

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/dfx-03 && tools/dfx03/native.sh
```

The script sets `LABYRINTH_CEL_LOOK=all` and validates the 1920×1080, 100% UI scale take through the visual probe runner. For each dragon it prints a path for `idle-and-attack.mp4`, `idle.png`, `attack.png`, `strip.png`, `dragon-2x.png`, `reduced-motion.png`, `take.json`, and `manifest.json` under `/private/tmp/labyrinth_codex/dfx-03/native/<dragon>/`. Pass `tharokh`, `noctyrax`, or `vaeloryx` to record one case.

## Open issues

- `TODO_DESIGN` placeholders recorded: none.
- Native framebuffer proof and Steam Deck GPU performance are pending owner-side execution. This worktree's sandbox ran the headless witnesses and rehearsals.
- The referenced `.codex/tasks/briefs/dfx-02.md` was absent. The checked-in dfx-02 result, reference code, and production scripts supplied the engine context.
- The task helper reported empty contract fields. The acceptance and proof above follow the supplied unit brief.

## Feedback 1 – particle isolation from outlines

The original rig viewport holds the painted parts and their glow materials. A separate display viewport copies the finished rig RGBA with blending disabled, then draws the same particle rectangles above it. The rendering-server dependency places the rig first without changing its node path. The display updates when the rig or the particle commands update. [Godot viewport ordering](https://raw.githubusercontent.com/godotengine/godot/4.6.1-stable/servers/rendering/renderer_viewport.cpp)

`CombatBoardView._draw_unit_sprite` substitutes the display texture only in the actor's existing body paint slot. The existing art treatment, modulate, opacity, hit flash, impact offset, fog clipping, and painter order apply to the composite once. The team rim, x-ray, and other alpha consumers still sample the rig. Reduced motion and unavailable actors clear the particle commands through the existing state path.

### Files outside `scripts/dragon_body_fx/` changed in feedback 1

| File | Lines added / removed | Change |
| --- | ---: | --- |
| `scripts/combat_board_view.gd` | 4 / 0 | In `_draw_unit_sprite`, select the display texture for body paint while preserving the rig texture returned by the shared source. |
| `tools/dfx03/regression.gd` | 6 / 5 | Add the six-dragon mode for the paired round-zero and feedback captures. |
| `tools/dfx03/outline_witness.gd` | 170 / 0 | Check maps, live alpha consumers, rest alpha bytes, and a real foreground pillar placement. |
| `tools/dfx03/paint_witness.gd` | 11 / 0 | Record the texture submitted to the production body draw during the sort fixture. |
| `tools/dfx03/native.sh` | 2 / 2 | Default to all six dragons and accept a subset by name. |
| `tools/dfx03/native_capture.gd` | 45 / 0 | Add the three legacy fights and paired framebuffer readbacks for the clean rig and display. |
| `tools/dfx03/result.md` | 58 / 0 | Append this feedback report. |

### Witness results

```text
DFX-03 PARTICLE MAPS: PASS (5760 frames byte-identical)
DFX-03 ALPHA SOURCE vyraketh: PASS (240 frames, identical rest alpha bytes and live rig bindings)
DFX-03 ALPHA SOURCE zekarion: PASS (240 frames, identical rest alpha bytes and live rig bindings)
DFX-03 ALPHA SOURCE iskaldra: PASS (240 frames, identical rest alpha bytes and live rig bindings)
DFX-03 ALPHA SOURCE tharokh: PASS (240 frames, identical rest alpha bytes and live rig bindings)
DFX-03 ALPHA SOURCE noctyrax: PASS (240 frames, identical rest alpha bytes and live rig bindings)
DFX-03 ALPHA SOURCE vaeloryx: PASS (240 frames, identical rest alpha bytes and live rig bindings)
DFX-03 PILLAR SORT: PASS (dragon tile (4, 4), pillar (5, 4), particle frame 1)
DFX-03 OUTLINE WITNESS: PASS
DFX-03 REGRESSION: 2880 frames byte-identical
DFX-03 WITNESS: PASS
DFX-02 WITNESS: PASS
DFX-02 SUITE Vyraketh cutout: 2176 cumulative checks, 0 cumulative failures
DFX-02 SUITE Dragon area presentation: 2191 cumulative checks, 0 cumulative failures
DFX-02 SUITE Dragon exchange presentation: 2225 cumulative checks, 0 cumulative failures
DFX-02 FOCUSED: 2225 checks, 0 failures
PASS: Rules text lint (16 existing hits)
DFX-03 DRY RUN vyraketh: PASS
DFX-03 DRY RUN zekarion: PASS
DFX-03 DRY RUN iskaldra: PASS
DFX-03 DRY RUN tharokh: PASS
DFX-03 DRY RUN noctyrax: PASS
DFX-03 DRY RUN vaeloryx: PASS
```

Both seeded cell-map binaries have SHA-256 `b9c468e8be34fb334ce0353b6f3d2131b61eba50d93c4cfc1b983f986f715df8`. The dfx-02 witness used its existing compatibility fixture to model the formerly undeclared Tharokh. [Round zero](/private/tmp/labyrinth_codex/dfx-03/feedback-1/round-0.cells) · [Feedback 1](/private/tmp/labyrinth_codex/dfx-03/feedback-1/feedback-1.cells)

The headless witness checked byte-identical authored rest alpha and the live rim/x-ray bindings with the particle canvas shown and hidden. It also located a seeded particle beneath an opaque pillar-mask sample and verified the production body draw was in the earlier retained tile. GPU readback of the live rig is pending. The native command pairs 240 rendered samples per dragon with particles shown and hidden and compares the rig RGBA. It also checks that the display shows particles and that its clean copy matches the rig.

### Native capture

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/dfx-03 && DFX03_OUTPUT_ROOT=/private/tmp/labyrinth_codex/dfx-03/feedback-1 tools/dfx03/native.sh
```

The capture uses 1920×1080, 100% UI scale and `LABYRINTH_CEL_LOOK=all`. It prints the same eight paths per dragon under `/private/tmp/labyrinth_codex/dfx-03/feedback-1/native/<dragon>/`. Append dragon IDs to select a subset. Each headless rehearsal wrote `/private/tmp/labyrinth_codex/dfx-03/feedback-1/headless/<dragon>/take.json` with attack contact at frame 137. The proof uses the round-zero seed and production settings with Iskaldra for the pillar fixture. No design placeholders were needed.

## Director data after the native review (2026-11-27)

The director retuned Tharokh grit and Vaeloryx gusts in `data/dragon_body_fx.json` after the tune-2 and tune-3 native takes (doc string records why). Tharokh grit now spawns only from the lower edge (`lower_edge: 1.0`, band `[0.55, 1.0]`, no `key` share).

Re-running the witness on that data: `DFX-03 REGRESSION: 2880 frames byte-identical`, live counts on target (grit 19.871 / 19.800, gusts 4.910 / 4.900), frame cost Tharokh 61.6 / 60.1 µs mean (p95 99 / 93), Vaeloryx 39.2 / 39.1 µs (p95 62 / 61). `DFX-03 WITNESS: FAIL` comes only from three DFX-02 checks that assume Tharokh has a key share: `retains the key for spawning`, `Lower-edge and key shares use one probability draw`, and `has a source to move` (it walks key pools only), for each facing. They are expected with the new data; no code change follows. Startup: first bind 0.47 ms, worker bake 99 ms off the main thread.

Native takes reviewed: `/private/tmp/labyrinth_codex/dfx-03/tune-2/native/vaeloryx/idle-and-attack.mp4`, `/private/tmp/labyrinth_codex/dfx-03/tune-3/native/tharokh/idle-and-attack.mp4`, `/private/tmp/labyrinth_codex/dfx-03/feedback-1/native/noctyrax/idle.png`.

## Round 2 – six approved front paintings

The showcase splices each supplied edit box into its approved raw, applies the reference green removal and despill, and filters premultiplied RGB and alpha with BOX. The 418×418 textures draw at their supplied screen coordinates. The same keyed raws produce the 209×209 FX source textures, so a source texel covers six raw pixels and two screen pixels. A tool-local surface adapter projects the engine's source texels onto the single, zero-bind-offset painted part. The production layer still owns the source bake, masks, materials, clocks, pools, particle raster and reduced-motion state. Each entry is a deep copy of the production data and receives only its supplied key override. The existing engine, game, rigs and both director data files remain byte-identical.

The 1920×1080 lineup uses the supplied 3×2 order, positions and background. It draws only the six paintings and their live effects. A 64-art-pixel transparent margin around each cell preserves particles passing off the painted area. The dry run checked every submitted cell at 2×2 screen pixels and confirmed that none crossed its padded viewport. Zekarion's arc flash used Zekarion's own arc system and yielded a glow level of 0.180000–0.900000.

### Approved-sheet comparison

Mean absolute RGB difference is in 8-bit channel values, measured over built cell pixels with alpha above 0.8 after compositing on the supplied background. Each row uses the corresponding 418×418 **after** crop at sheet y=484. A diagnostic Lanczos reconstruction came closer, at approximately 0.16–0.20 mean channel values. The delivered cells use the specified BOX filter and differ slightly from the approval sheet. Vaeloryx uses its approved raw without an edit. [Per-cell comparison JSON](showcase/captures/dry-run.tF8TPJ/painting_comparison.json)

| Dragon | Sheet crop x | Body pixels compared | Mean absolute RGB |
| --- | ---: | ---: | ---: |
| Vyraketh | 884 | 82,721 | 0.955638 |
| Zekarion | 450 | 48,878 | 1.824754 |
| Iskaldra | 16 | 37,454 | 1.833253 |
| Tharokh | 1318 | 82,071 | 1.186948 |
| Noctyrax | 1752 | 59,232 | 1.178496 |
| Vaeloryx | — | — | Raw only, absent from the sheet |

### Key and pool report

Body counts are opaque source art texels using the engine's alpha threshold. Key share counts the HSV classification even when the entry disables glow, as with Tharokh. Pool coverage counts unique cells. The Iskaldra combined pool retains duplicate entries for the existing by-count weighting. The sheet uses 418 px panels with flat magenta keys on 50% darkened paint. The JSON identifies the sheet coordinates and colours for each pool. [Key sheet](showcase/captures/dry-run.tF8TPJ/key_sheet.png) · [Key report](showcase/captures/dry-run.tF8TPJ/key_report.json)

| Dragon | Body art pixels | Key pixels and share | Spawn pools |
| --- | ---: | --- | --- |
| Vyraketh | 20,442 | 9 (0.044%) | Embers key 9, upper edge 291. Flame licks key 9. |
| Zekarion | 12,021 | 9 (0.075%) | Coursing arcs interior 10,196 (**84.818%, over 40%**). |
| Iskaldra | 9,210 | 40 (0.434%) | Ice glints key 40. Frost motes 40 key + 214 upper edge = 254 entries, 249 unique. |
| Tharokh | 20,356 | 57 (0.280%, glow disabled) | Grit lower edge 289. |
| Noctyrax | 14,632 | 194 (1.326%) | Umbral wisps key 194, upper edge 206. |
| Vaeloryx | 9,064 | 0 (0%, **empty by design**) | Gusts interior 7,356 (**81.156%, over 40%**). |

### Verification and capture

```text
DFX-03 SHOWCASE DRY RUN: PASS (360 idle frames at 30 fps; Zekarion arc glow 0.180000..0.900000; reduced particles=0)
DFX-03 REGRESSION: 2880 frames byte-identical
DFX-03 WITNESS: PASS
DFX-02 WITNESS: PASS
```

The dfx-03 witness initially failed against the committed Tharokh tuning because it still expected the retired 60/40 spawn mix. The existing witness now checks the configured sources, seeded choice, and lower-edge pose and mirroring. The dfx-02 witness ran through its existing compatibility fixture. The dry run emitted the painted cells, key sheet, key report and take metadata. The macOS Godot runner emitted its system CA lookup warning and exited successfully. [Take metadata](showcase/captures/dry-run.tF8TPJ/take.json) · [DFX-03 witness JSON](/private/tmp/labyrinth_codex/dfx-03/round-2-witness/witness.json) · [Legacy witness JSON](/private/tmp/labyrinth_codex/dfx-03/round-2-legacy/witness.json)

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/dfx-03 && tools/dfx03/showcase/native.sh
```

The native runner starts the movie writer windowed at a fixed 30 fps. The first idle frame samples t=0. The window capture takes the six nearest-neighbour 2× crops at t=6.0 s, then records the reduced-motion still after the idle segment. The shell keeps the first 360 movie frames in `six.avi` and verifies both clips at 1920×1080, 30 fps and 360 frames. It encodes `six.mp4` with H.264, two threads, yuv420p and CRF 18. The output directory is `tools/dfx03/showcase/captures/native.*`. The command prints the movie, still, crop, key and proof paths. Native framebuffer capture and video encoding of the lineup await the design owner's run.

### Files and chosen defaults

- `tools/dfx03/showcase/` contains the paint builder, tool-local painting adapter, lineup, key reporter, capture wrappers, proof contract and capture ignore rule.
- `tools/dfx03/witness.gd` reconciles the existing probe with committed Tharokh tuning. `tools/dfx03/result.md` records this round.
- The six proof seeds run from 20261127 to 20261132 in screen order. The render proof uses 64 art pixels of internal padding, a ten-second source readiness limit with 1 ms polling, and a 300-second native timeout. The diagnostic pools use yellow key, cyan upper edge, orange lower edge, green interior, and pale yellow combined key/upper edge.
- No `TODO_DESIGN` placeholders were needed.
