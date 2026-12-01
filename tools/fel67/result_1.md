# fel-67 round 1 · Painted Rubble on the default board

The shipped `pixel` mode now draws the approved Rubble painting. It uses the same source, density output, cel variant, anchor and scale as round 0. The release comparison uses `a49a7e844`, the painted-Outcrop release that still draws Rubble from the pixel atlas. The [round 0 report](result.md) records asset provenance and metrics.

## Acceptance

| Decision | Implementation and evidence |
| --- | --- |
| 1. Draw the painting | `board_pixel_surface_rubble.gd` retains one `SurfaceRubble` child per visible tile. It reuses the round 0 world-texture drawer, PROP treatment, `0.8 × W / 248` scale and `(128, 190.4)` anchor. Geometry updates reuse the node, and fade updates change its opacity. `FEL67 PAINT: PASS (cel texture, anchor, scale, world material, alpha footprint)` |
| 2. Replace the old pixel art | `board_pixel_surface_decals.gd` enumerates Ice, Fire and Electrified. `ground_surface_decals.gdshaderinc` samples those three atlases. `ground_surface_field.gdshader` shades the elemental bits and has no Rubble stain or Electrified stone-sampling override. `board_pixel_surface_depth.gd` and `board_pixel_surface_stills.gd` still submit Ice contact glints and reflections. `FEL67 PIXEL GROUND: PASS (stone decals=0, stains=0, old stills=0, one painting per Rubble tile)` |
| 3. Keep the data and rules | `board_pixel_surface_field.gd` still records the Rubble bit, adjacency and `has_rubble`. `combat_board_view.gd` still routes targeted tile floor depth from the existing field bits. `BOARD TILE TOOLTIPS: PASS checks=239 failures=0` |
| 4. Order the painting as ground | `board_pixel_surface_layer.gd` puts `SurfaceCells` first, then `RubblePaintings`, then any Ice reflections in the same parent. Ice contact stamps, Fire and Electrified sheets, shadows, overlays, traps, props and units continue in their existing later canvases. `tools/grd07/draw_order.gd` checks that the painting is behind the body. The headless fixture passed the field order, Ice contact and Fire sheet checks. |
| 5. Preserve appearance timing and fade | A state submission that puts Rubble on the visible field shows its painting in the same submission. The release pixel stones disappeared at removal, so the branch uses the legacy `BoardSurfacePresentation.leaving_alpha` with the same global and per-tile feedback input. `FEL67 CASE leaving_half rubble=1 alpha=0.5` and `FEL67 LEAVING: PASS (per-tile feedback reuses painting; zero alpha retires it)` |
| 6. Use painting alpha for occlusion | `board_occlusion_sources.gd` adds the painting's alpha part at the same transformed rect in both modes. Its other providers supply the existing elemental stamps and sheet masks. `board_occlusion_silhouettes.gd` uses the updated floor shader for elemental show-through and gives the elemental stamp lookup a safe default on Rubble-only tiles. The footprint assertion is included in `FEL67 PAINT: PASS`. |
| 7. Retain the old asset and records | `data/ground_surface_style.json` still has the Rubble atlas path, rects, settings and fixture-atlas entry. The PNG, its import sidecar and `tests/approved_asset_pins.json` remain the historical asset records. The release arm uses its own copy. `tools/grd03/make_fixture_atlases.py` still includes Rubble when building the historical test fixture atlases. |

## Drawer audit and files

| File or path | Round 1 result |
| --- | --- |
| `scripts/board_pixel_surface_rubble.gd` and its UID | Owns persistent and leaving pixel-ground paintings. Renders through `BoardSurfaceRubbleLayer`. |
| `scripts/board_pixel_surface_layer.gd` | Creates the ground paint holder above `SurfaceCells`; keeps the holder visible for a leaving-only frame. Builds region insets and binds atlases for elemental kinds. |
| `scripts/board_pixel_surface_decals.gd` and `shaders/ground_surface_decals.gdshaderinc` | Pack and sample only the elemental atlas decals. |
| `shaders/ground_surface_field.gdshader` | Draws the elemental floor passes. A Rubble-only field record emits no shade, and an Electrified record follows the same shader path with either Rubble flag. |
| `scripts/board_pixel_surface_depth.gd` and `scripts/board_pixel_surface_stills.gd` | Submit the existing Ice motifs and reflections. Removed the Rubble-specific slot layout. |
| `scripts/combat_board_view.gd` | Prepares the texture for both modes, and synchronizes pixel paintings on field, geometry and feedback changes. The retained legacy `SurfaceRubble` remains in the same slot above legacy Ice, with the empty compatibility floor node. |
| `scripts/board_surface_rubble_layer.gd` and `scripts/board_surface_presentation.gd` | The round 0 shared painter supplies the canvas transform and PROP draw. The synchronous legacy fallback still uses it between Ice and Fire/Electrified. |
| `scripts/board_occlusion_sources.gd` and `scripts/board_occlusion_silhouettes.gd` | Footprint extraction uses the shared painting. The elemental show-through pass excludes Rubble paint, which stays below the body. |
| `scripts/elemental_spell_fx.gd` | Draws transient spell fragments and effects. It supplies no persistent Rubble ground drawer. |
| `spec/board_pixel_density.md` | Records the shared draw scale for both paths. |
| `tests/board_tile_tooltip_test.gd`, `tools/grd03/verify_geometry.gd`, `tools/grd07/draw_order.gd` | Verify retained painting presence, geometry and layer order. The Ice, Fire and Electrified assertions keep their existing coverage. |
| `tools/fel67/capture.gd`, `capture.sh`, `proof_contract.json`, `perf_pairs.py`, `check_shaders.gd` and its UID | Default-path captures, fixture proof, paired perf and shader compile proof. |

The atlas path is still named in the `rubble.atlas` record, the asset's own import sidecar and the asset pins. The style's `rubble.fixture_atlas` record points to the generated historical fixture. `board_pixel_surface_decals.gd` retains the kind-to-label mapping for `ramp_id` and diagnostic uses, but the live atlas loader iterates only the three elemental kinds.

## Verification

| Check | Observed result |
| --- | --- |
| Default-path Craghide fixture | `FEL67 PIXEL GROUND: PASS (stone decals=0, stains=0, old stills=0, one painting per Rubble tile)`, `FEL67 PAINT: PASS (cel texture, anchor, scale, world material, alpha footprint)`, `FEL67 ICE CONTACT: PASS (standing hero motif)`, `FEL67 CASE leaving_half rubble=1 alpha=0.5`, `FEL67 LEAVING: PASS (per-tile feedback reuses painting; zero alpha retires it)`, `FEL67 TOOLTIP owner=board tile=(5, 6) embedded=true`, `FEL67 FIXTURE: PASS` |
| Electrified comparison in the Craghide fixture | `FEL67 ELECTRIFIED: PASS (same decal and shape data; same sheet stamps)`. [Headless fixture log](../../output/fel67/r1/headless.log) |
| Godot shader compile | `FEL67 SHADER COMPILE: PASS (field, decals include, content mask; driver=metal)`. The Godot shader compiler enumerated the production uniforms of the field and its show-through variant, including the decal include, through the headless task runner. |
| `tools/grd03/verify_geometry.gd` | `GRD-09 RUBBLE: PASS (48 painted tile checks, one retained painting per tile, zoom-stable anchors)`, `GRD-08 REGION: PASS (192 same-kind shared edges, rounded outline parameters, 2-texel fringe)`, `GRD-08 BASE ATLAS: PASS (128 GRD-07 decals bound to the still field)`, `GRD-09 STILL: PASS (clock and reduced motion retain stamps, moving a unit updates Fire and Electrified occupancy)` |
| `tools/grd11/verify.gd` | `GRD-11 ROWS AND DEPTH: PASS (visibility, flight, 2×2 footprint, illusions, props, frame-boundary switch, reduced motion, closer painters and HUD)`. The atlas, size, sheet and six focused surface suites also reported `PASS`. |
| `tests/board_tile_tooltip_test.gd` | `BOARD TILE TOOLTIPS: PASS checks=239 failures=0` |
| `tests/board_tile_tooltip_live_test.gd` | `BOARD TILE TOOLTIP LIVE: PASS (held mouse, idle controller, occupied tile, all mutation domains)` |
| `tests/board_surface_presentation_test.gd` | `TEST RESULT: PASS board surface presentation` |
| `tests/surface_feedback_ui_test.gd` | `SURFACE FEEDBACK UI TEST RESULT: PASS` |
| `tests/board_surface_content_smoke_test.gd` | `BOARD SURFACE CONTENT SMOKE: cards=309 actions=473 intents=137 failures=0` |
| `tests/trap_center_ground_test.gd` | `TRP01 TRAP RULES: PASS (376 checks, 0 failures)` |
| `tests/test_ground_electrified_atlas.py` | `Ran 2 tests in 0.001s`, `OK` |
| `python3 tools/process_board_density.py --check` | `CHECK-OK` |
| `python3 tests/test_art_identity_gate.py` | `Ran 113 tests in 85.815s`, `OK` |
| Cel artifacts after the merge | `CEL_STATUS current`. [Build log](../../output/fel67/r1/cel-build.log) |
| Capture contract and perf summary | `FEL67 PROOF CONTRACT AND PAIR SUMMARY: PASS (8 captures, data-default route, matched pixel arms)`. Shell syntax check passed. |

The pixel-ground Rubble-related fixtures found under `tests/` were `board_tile_tooltip_test.gd`, `board_tile_tooltip_live_test.gd`, `surface_feedback_ui_test.gd`, `board_surface_presentation_test.gd`, `board_surface_content_smoke_test.gd`, `trap_center_ground_test.gd` and `pixel_fx_fixture.gd`. The latter feeds the windowed `pixel_fx_compare_probe.gd` and `pixel_fx_render_probe.gd`. Existing legacy-only Rubble cache and static-equivalence probes belong to round 0.

Every touched GDScript and both windowed Pixel FX probes passed `--check-only` through the Godot task runner. The first board parser check exposed a missing `SurfacePaint` preload in the merged occlusion source. Restoring the preload resolved the compilation error. The headless Godot processes also emitted the macOS certificate diagnostic seen in round 0.

## Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-67
release=/Users/borgerding/workspace/Labyrinth.worktrees/release
tools/fel67/capture.sh "$release" "$PWD/output/fel67/r1/native"
python3 tools/fel67/perf_pairs.py "$release" "$PWD/output/fel67/r1/perf"
```

Both arms use the data-default pixel path at 1920×1080, 100% UI scale and `LABYRINTH_CEL_LOOK=all`. The eight PNGs under `output/fel67/r1/native/{release,branch}/` are `beside_hero_and_outcrop.png`, `under_hero.png`, `under_enemy.png`, `three_in_a_row.png`, `ice.png`, `fire.png`, `tooltip.png` and `leaving_half.png`. The release leaving frame is captured at the same feedback progress. The release pixel path had already removed its stones at that point. The branch shows the half-faded painting.

The perf harness runs A/B, B/A, A/B on the four-Rubble Craghide board. Receipts are per arm, with `output/fel67/r1/perf/pairs.json` holding the matched p50, p95 and p99 summaries. Windowed captures and performance measurements await a window-server session.

Headless fixture and shader commands:

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-67
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id fel-67 --stream -- godot --headless --path . --script tools/fel67/capture.gd -- --validate --candidate --output=output/fel67/r1/headless
python3 tools/godot_task_runner.py --task-id fel-67 --stream -- godot --headless --path . --script tools/fel67/check_shaders.gd
```

## Chosen defaults

- Kept the fel-66 Craghide seed and round 0 staging. The occupied snapshots put Rubble under the existing hero or Craghide separately. The Ice still adds Ice to the hero's adjacent tile and enables the fixture's reduced-motion setting for that frame to expose the authored contact motif. The proof pins the still surface clock to 0.37 seconds.
- Kept the four settle frames, 600-frame readiness guard, 60 warmup and 240 measured frames per performance arm, and 60-second still and 120-second perf runner budgets.
- No `TODO_DESIGN` placeholders.
