# fel-67 · Painted Rubble

The legacy ground renderer now draws the director-approved painting. In this checkout, `data/ground_surface_style.json` defaults to `pixel`. That mode still uses `rubble_decals.png`. `LABYRINTH_GROUND_FX=off` selects the legacy renderer and shows the painting. The capture and performance scripts set that override in both arms.

## Acceptance

| Requirement | Result |
| --- | --- |
| 1. Adopt the art | Recorded `rubble_floor` as a small plinth object with art scale 0.8. The registry binds the existing kit, prompt, raw take 1 and exact processed copy. It records the review sheet and independent verdict. The only exception is `height_drawn = 80.0`, with the approved flat-ground reason. |
| 2. Draw it | The legacy renderer draws one unmirrored 255×255 canvas at `s = 0.8 × W / 248` with canvas point `(128, 190.4)` at the tile centre. The retained layer shares the world material and uses PROP treatment. It redraws on geometry changes. The painting draws above Ice and below Fire, Electrified, and the existing foreground passes. The existing leaving alpha modulates the layer. The empty `SurfaceRubbleFloor` node keeps its name and Ice split position. |
| 3. Cover the legacy drawers | The direct fallback and retained layer use the same texture and transform. Legacy occlusion uses the painting's alpha for the Rubble part of its ground footprint. The drawer audit below accounts for the other Rubble references. |
| 4. Preserve rules and tooltip | The existing rules, movement cost, hit regions and icon stay in use. The live popup showed `Leaving Rubble costs 2 Movement.` |
| 5. Apply density | The native prop entry `rubble` uses `r = 0.8`, `t = 1.1065724325`, grid `1.38`, mode `regrid`. The output preserves the approved dimensions and alpha. The full density registry returned `CHECK-OK`. |
| 6. Build the cel look | The `rubble_floor/front` override uses the supplied settings and note. The built `all` variant preserves the 255×255 canvas and alpha. The live legacy layer resolved the variant through the asset loader. |

## Art provenance and metrics

The approved PNG and both untouched source copies have SHA-256 `f0050893102739ed5e2ff14cec67e2c67bcb602fda5216930be7bb12d2e9bc87`. The production PNG was copied byte-for-byte before density adoption, then processed through the density tool. The source alpha bounds are `(19, 146, 238, 246)`.

| Provenance | Value |
| --- | --- |
| Raw SHA-256 | `548d15402dae9495142b20beb36d978525b0caf44c5ba8536bb97397e072ef91` |
| Prompt SHA-256 | `631fb75639d5195690745a249e751bef1d4d01c4801ad052d25a9ce15e1f79bf` |
| Kit version | `6a6788b05d32baefca5dd16e119b2b0792f6730f1538393355da1e994ba96d3c` |
| Judge | APPROVE WITH NOTES. Director approved take 1 at 0.8. [Judge record](../../spec/art_identity/jobs/rubble_floor/judge.md) |

Production metrics after density treatment at art scale 0.8:

| Metric | Measured | Band |
| --- | ---: | --- |
| `height` | 100 | Informational |
| `width` | 219 | Informational |
| `height_drawn` | 80.0 | 120–180, approved exception |
| `symmetry` | 0.668812014 | Informational |
| `thin_abs` | 0.008065804 | Informational |
| `thin_rel` | 0.014614279 | Informational |
| `feature_px` | 6.953235962 | Informational |
| `regions` | 259 | Informational |
| `chroma` | 0.112341886 | ≤ 0.20, pass |
| `value` | 0.293931137 | 0.12–0.40, pass |
| `edge_light_share` | 0.0 | Informational |
| `base_v_left` | 0.436847170 | 0.30–0.75, pass |
| `base_v_right` | −0.433330417 | −0.75 to −0.30, pass |
| `orphan_share` | 0.004472129 | Informational |
| `run_length` | 4.700450450 | Informational |

The approved exception reason is “flat ground surface: Rubble lies on the floor, so the standing-object height band does not apply (director fel-67)”.

| Density ID | r | t | Grid | Mode | Source orphan share | Output orphan share |
| --- | ---: | ---: | ---: | --- | ---: | ---: |
| `rubble` | 0.8 | 1.1065724325 | 1.38 | `regrid` | 0.0713144865 | 0.0044721291 |

- Source decoded pixel SHA-256 `ce0092de10c6ba49d68c738be1cbc33cddda279f04e143ebedccbbe2a4143b30`.
- Output decoded pixel SHA-256 `f37ef2f6af9b6202f98ad46967f0b31605f3959ff9e28195287b9fe8ef5612ea`.
- Output PNG SHA-256 `7a3004998a38c2f635bfb7b4fc85d11813db06d77e18332235c9f5a4ae89c92e`.
- Built cel PNG SHA-256 `a75d7d509ae8b48c1180d3c2b0860a953a4d8f517ee0cab1614aeb51b9912e4a`. The generated variant and manifest are in the project's ignored cel build directory. The checked-in inventory and override reproduce them. [Generated variant](../../cel_look_variants/assets/props/terrain/rubble.png.celpng)

## Rubble drawer audit

| Path | Result |
| --- | --- |
| `board_surface_presentation.gd` | `draw_tile` places the texture between Ice and Fire/Electrified on the direct and non-retained paths. Deleted the puff, chunks, gravel and Rubble-only ground block helper. `_draw_rubble` supplies the shared transform and texture draw. The existing static probe can still pass its sample seed. |
| `board_surface_rubble_layer.gd` | Retains one painted command in board coordinates for the world treatment. The same command serves every tile. |
| `combat_board_view.gd` | Prepares the legacy texture source-first, assigns the tile's art material to `SurfaceRubble`, keeps the fade and ordering, and uses an empty `SurfaceRubbleFloor` node around the Ice split. The scene, slice, and feedback fallback paths use the shared presentation draw. |
| `board_occlusion_sources.gd` | Adds the board-aligned, alpha-trimmed painting as a legacy surface mask part. The generic floor diamond and the pixel-ground stamp masks retain their existing roles. |
| `board_occlusion_silhouettes.gd` | Its only Rubble-specific reference suppresses the pixel field's Rubble patch in the content show-through shader. The existing legacy content redraw omits Rubble. The legacy mask comes from the shared occlusion source above. |
| `board_pixel_surface_stills.gd` | Selects motifs from the indexed pixel-ground atlas. |
| `elemental_spell_fx.gd` | Supplies transient rock fragments for spell FX. The deleted Rubble drawer was the ground consumer. Spell previews and outcomes keep their existing VFX. |

## Files changed

- Runtime GDScript. [board_surface_presentation.gd](../../scripts/board_surface_presentation.gd), [board_surface_rubble_layer.gd](../../scripts/board_surface_rubble_layer.gd), [combat_board_view.gd](../../scripts/combat_board_view.gd), [board_occlusion_sources.gd](../../scripts/board_occlusion_sources.gd)
- Production art and Godot import sidecar. [rubble.png](../../assets/props/terrain/rubble.png), [rubble.png.import](../../assets/props/terrain/rubble.png.import)
- Art gate registry and the standard processed adoption copies with their PNG import sidecar. [Art registry](../../spec/art_identity/registry.json), [processed.png](../../spec/art_identity/jobs/rubble_floor/processed.png), [processed.json](../../spec/art_identity/jobs/rubble_floor/processed.json), [processed.png.import](../../spec/art_identity/jobs/rubble_floor/processed.png.import)
- Density registry, outputs, scope and approved source with Godot import sidecar. [Registry](../../spec/assets/board_pixel_density/registry.json), [outputs.json](../../spec/assets/board_pixel_density/outputs.json), [board_pixel_density.md](../../spec/board_pixel_density.md), [density source](../../spec/assets/board_pixel_density/sources/assets/props/terrain/rubble.png), [density source import](../../spec/assets/board_pixel_density/sources/assets/props/terrain/rubble.png.import)
- Cel inventory and director override. [cel_look_inventory.py](../cel_look_inventory.py), [cel_look.json](../cel_look.json)
- Proof tools and this report. [capture.gd](capture.gd), [capture.gd.uid](capture.gd.uid), [capture.sh](capture.sh), [proof_contract.json](proof_contract.json), [perf_pairs.py](perf_pairs.py)

## Verification

| Check | Observed result |
| --- | --- |
| `python3 tools/art_identity_gate.py check --id rubble_floor` | `PASS assets/props/terrain/rubble.png (kit; kit_version prompt_reconstructed)` and `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)` |
| `python3 tests/test_art_identity_gate.py` | `Ran 113 tests in 84.212s`, `OK` |
| `python3 tools/process_board_density.py --check` | `CHECK-OK` |
| Archived `board_density_consumer_test.gd` and `board_density_consumer_suite.gd` | `BOARD DENSITY CONSUMERS: PASS` |
| `tests/board_tile_tooltip_test.gd` | `BOARD TILE TOOLTIPS: PASS checks=233 failures=0` |
| `tests/board_surface_presentation_test.gd` | `TEST RESULT: PASS board surface presentation` |
| `tests/board_surface_content_smoke_test.gd` | `BOARD SURFACE CONTENT SMOKE: cards=309 actions=473 intents=137 failures=0` |
| `tests/board_tile_tooltip_live_test.gd` | `BOARD TILE TOOLTIP LIVE: PASS (held mouse, idle controller, occupied tile, all mutation domains)` |
| `python3 tests/test_rules_text_lint.py` | `Ran 3 tests in 0.070s`, `OK`, `PASS: Rules text lint (16 existing hits)` |
| `python3 tests/test_icon_identity_policy.py` | `Ran 10 tests in 0.089s`, `OK` |
| Cel build status and Rubble artifact | `CEL_STATUS current`, `FEL67 CEL VARIANT: PASS (manifest scope all, dimensions and alpha match)` |
| Headless Craghide fixture with cel enabled | `FEL67 PAINT: PASS (cel texture, anchor, scale, world material, alpha footprint)`, `FEL67 CASE leaving_half rubble=1 alpha=0.5`, `FEL67 TOOLTIP owner=board tile=(5, 6) embedded=true`, `FEL67 FIXTURE: PASS` |
| Shell and Python proof utilities | `bash -n tools/fel67/capture.sh` exited 0. Synthetic matched and mismatched receipts gave `FEL67 PROOF CONTRACT AND PAIR SUMMARY: PASS`. |

All four touched runtime GDScripts and `tools/fel67/capture.gd` passed `--check-only` through the Godot task runner. The Rubble-specific native regressions `tests/board_surface_cache_equivalence_probe.gd` and `tests/board_surface_static_equivalence_probe.gd` also passed parser checks. The cache probe exercises retained/direct coverage, removal, visibility, layer order and room cleanup. The static probe exercises Rubble and Ice at varied widths and fractional positions. Their native commands are below.

The headless capture's six scene checks reported:

```text
FEL67 CASE beside_hero_and_outcrop rubble=1 alpha=1.0
FEL67 CASE under_hero_and_enemy rubble=2 alpha=1.0
FEL67 CASE three_in_a_row rubble=3 alpha=1.0
FEL67 CASE ice rubble=1 alpha=1.0
FEL67 CASE fire rubble=1 alpha=1.0
FEL67 CASE leaving_half rubble=1 alpha=0.5
```

Test-04 retired the density consumer suite. The run recovered both scripts from `e2ab5af3e^` into `output/fel67/archived/`, with the wrapper preload pointed at the recovered suite. Its assertions are unchanged. The original attempt with the density ID `rubble_floor` hit the suite's `id.contains("floor")` fixed-rect path. The density prop ID `rubble` reflects its native prop geometry and passed the same suite. The art identity ID remains `rubble_floor`.

## Proof for the design owner

Run from the fel-67 worktree with fresh output paths. The wrappers build each project's cel variants, set `LABYRINTH_CEL_LOOK=all` and `LABYRINTH_GROUND_FX=off`, and launch through `tools/visual_probe_runner.py`.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-67
release=/Users/borgerding/workspace/Labyrinth.worktrees/release
tools/fel67/capture.sh "$release" "$PWD/output/fel67/native"
python3 tools/fel67/perf_pairs.py "$release" "$PWD/output/fel67/perf"
```

The windowed capture writes seven 1920×1080 PNGs at 100% UI scale under each of `output/fel67/native/release/` and `output/fel67/native/branch/`.

- `beside_hero_and_outcrop.png`
- `under_hero_and_enemy.png`
- `three_in_a_row.png`
- `ice.png`
- `fire.png`
- `tooltip.png`
- `leaving_half.png`

The game provides the Outcrop appearance in each arm. The fixture uses the same Shattered Burrow seed and primary staging as fel-66. The windowed perf command measures the same board with four Rubble tiles in A/B, B/A, A/B order. It writes per-arm `perf.json` and `runner.json` and a combined `output/fel67/perf/pairs.json` with p50, p95 and p99 frame and submission times.

Existing affected renderer probes, using fresh receipts:

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-67
LABYRINTH_CEL_LOOK=all LABYRINTH_GROUND_FX=off python3 tools/visual_probe_runner.py --project . --task-id fel-67 --no-headless --display-driver macos --audio-driver Dummy --timeout 60 --expect-size 1920x1080 --min-images 8 --result-manifest "$PWD/output/fel67/cache-equivalence.json" tests/board_surface_cache_equivalence_probe.gd
LABYRINTH_CEL_LOOK=all LABYRINTH_GROUND_FX=off python3 tools/visual_probe_runner.py --project . --task-id fel-67 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 --min-images 8 --result-manifest "$PWD/output/fel67/static-equivalence.json" tests/board_surface_static_equivalence_probe.gd
```

The headless fixture validated the staged board and the embedded tooltip. It produced zero PNGs. To repeat it:

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-67
LABYRINTH_CEL_LOOK=all LABYRINTH_GROUND_FX=off python3 tools/godot_task_runner.py --task-id fel-67 --stream -- godot --headless --path . --script tools/fel67/capture.gd -- --validate --candidate --output=output/fel67/headless
```

## Chosen defaults

- Proof-only staging keeps fel-66 seed `7262026`, Rubble at `(5, 6)`, hero at `(4, 6)`, Craghide at `(3, 3)`, Outcrop at `(6, 5)` with 3 Health, and a +12 vision bonus. The repetition frame moves the hero to `(4, 5)` and uses the row `(4, 6)` through `(6, 6)`. The performance frame uses that row plus `(3, 3)`, with Fire at the hero and Ice at `(5, 6)`.
- The still probe uses four settle frames, a 600-frame combat-ready limit, a 0.37-second surface phase, pointer parking at `(8, 8)`, and the existing tooltip capture helper. The still command allows 60 seconds.
- Each performance arm uses 60 warmup frames and 240 measured frames, a 1/60-second surface clock step, disabled VSync, uncapped FPS, and a 120-second runner timeout.

## Open issues

- Native captures and paired performance measurements await a window-server session. This sandbox ran headless checks only.
- `.codex/tasks/briefs/fel-66.md` was absent. The fel-66 worktree's existing capture and results supplied the adoption and fixture reference.
- The headless Godot runs emitted the macOS certificate warning. The tooltip test also reported missing `bramble` and `ice_pillar` glossary definitions. Their focused assertions passed.

TODO_DESIGN placeholders introduced: none.
