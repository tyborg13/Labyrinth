# fel-66 · Painted Crag Outcrop

## Acceptance criteria

| Requirement | Result |
| --- | --- |
| 1. Adopt the art | The production PNG is a byte-for-byte copy of the director's `processed_2.png`. The `crag_outcrop_low` object entry uses the existing kit adoption format, with plinth anatomy, medium size, scale 1.0, take-2 raw and prompt hashes, kit version, review sheet and judge record. |
| 2. Draw it | The board draws the 255 px canvas at `W / 248` per source pixel and anchors `(128, 190.4)` on the tile centre. The lower edge of its art is `55.6 / 248 × W` below centre. The PROP world texture command uses the ordinary light treatment and retained prop cache. Foreground reveal stops at 0.58. The Dragon Spire still uses its procedural path. |
| 3. Rise | The existing feedback curve exposes the top `p × 206` source rows, rounded to the nearest source row for the shared draw and alpha atlas. The region translates at fixed scale and opacity against canvas row 246. The shadow uses the full canvas even at zero rise. Reduced motion uses the completed rise. |
| 4. Destruction | Destruction reuses the standing sprite and plays the same clipped paint in reverse through progress 0.84. The existing 0.84–1.0 tint multiplier remains in the destruction path. Rubble's existing paint begins at completion. See the fade subject below. |
| 5. Occlusion | Texture alpha, focus reveal, the unit rim and checker share the clipped region during rise and sink. The breakable-object rim payload uses the same cropped atlas when fel-65 marks the Outcrop as a subject. Its gold colour is supplied by fel-65. |
| 6. Density registry | Recorded r = 1.0 and the director's `preserve` override. The density tool copies and compares the original PNG bytes. The full registry reported `CHECK-OK`. |
| 7. Cel look | The prop has its own `crag_outcrop_low/front` settings with the director's exact override. The generated 255×255 variant has identical alpha and a matching manifest digest. |

### Outcrop rect consumers

- Standing and destruction paint, ground shadow and tooltip registration use the new canvas. The tooltip retains the tile hit test.
- Terrain Health placement, status and defense badges, and intent badge avoidance use the canvas origin and size.
- Foreground obstruction candidates and entries, lethal preview icons, floating combat text and rendered visual bounds use the same canvas.
- Intent chip avoidance resolves the texture's used bounds inside the canvas. Occlusion starts from the canvas and uses the visible source region.
- Bramble reads the Outcrop width as an upper bound. The existing crate-height limit still binds at approximately `0.732 × W`, so Bramble keeps its dimensions.

### Files

- `scripts/combat_board_view.gd`, `scripts/board_occlusion_sources.gd`, `scripts/board_occlusion_silhouettes.gd`, `scripts/board_surface_presentation.gd`
- `assets/props/terrain/crag_outcrop.png` and its `.import` sidecar
- `spec/art_identity/registry.json` and the standard `processed.png` / `processed.json` adoption copies in `spec/art_identity/jobs/crag_outcrop_low/front/`
- `spec/assets/board_pixel_density/registry.json`, `outputs.json`, `sources/assets/props/terrain/crag_outcrop.png` and `spec/board_pixel_density.md`
- `tools/cel_look.json`, `tools/cel_look_inventory.py`, `tools/pixel_density.py`, `tools/process_board_density.py`
- `tools/fel66/capture.gd`, `focused.gd` and their UID sidecars, `proof_contract.json`, `perf_pairs.py`, and this result

The local generated variant is `cel_look_variants/assets/props/terrain/crag_outcrop.png.celpng`. The build inputs and recipe are part of this change.

## Verification

| Check | Observed result |
| --- | --- |
| Approved asset, production, adoption and density source comparisons | Byte-identical. SHA-256 `ba8e2b3eead73bc8c54c8212895d420370920d94360d5ad1f1991361d8b8c682` |
| `art_identity_gate.py check --id crag_outcrop_low` | `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)` |
| `tests/test_art_identity_gate.py` | `Ran 113 tests in 107.021s`, `OK` |
| `tests/test_icon_identity_policy.py` | `Ran 10 tests in 0.131s`, `OK` |
| `tests/test_rules_text_lint.py` | `PASS: Rules text lint (16 existing hits)`, `Ran 3 tests in 0.077s`, `OK` |
| `tools/process_board_density.py --check` | `CHECK-OK` |
| Archived `board_density_consumer_test.gd` and `board_density_consumer_suite.gd` | `BOARD DENSITY CONSUMERS: PASS`. Both were retired by test-04 and were recovered unchanged from `e2ab5af3e^` for the run, with the wrapper preload redirected to the isolated copy. |
| `tests/suites/combat_outcome_feedback_suite.gd` via `tools/fel66/focused.gd` | `FEL66 OUTCOME FEEDBACK: PASS checks=51 failures=0` |
| Outcrop paint, sink, alpha atlas and breakable-rim payload via `tools/fel66/focused.gd` | `FEL66 FOCUSED: PASS checks=99 failures=0` |
| `tests/board_tile_tooltip_test.gd` | `BOARD TILE TOOLTIPS: PASS checks=233 failures=0` |
| `tests/board_tile_tooltip_live_test.gd` | `BOARD TILE TOOLTIP LIVE: PASS (held mouse, idle controller, occupied tile, all mutation domains)` |
| `tests/perf09_scene_redraw_test.gd` | `PERF09 REDRAW GUARD: PASS (enemy action 12/48; hover 2/8; full-board invalidations 0/0)` |
| Existing occlusion check `tools/fel02/focused.gd` | `FEL02 FOCUSED FAIL checks=137 failures=1`. Its remaining assertion requires a procedural Outcrop mask. The fel-66 focused probe asserts that the Outcrop mask comes from texture alpha and the Dragon Spire still rasterizes facets. |
| Capture fixture with cel enabled, headless | `FEL66 XRAY key=enemy_1 active=true outcrop_checker=true coverage=0.449`, `FEL66 REVEAL raw_alpha=0.300 floor=0.58`, `FEL66 FIXTURE: PASS` |
| Cel build and validation | `CEL_BUILD` completed for 3133 files. `CEL_STATUS current`. `CEL OUTCROP PASS 255x255 unchanged alpha cel_look_variants/assets/props/terrain/crag_outcrop.png.celpng` |
| Windowed proof contract and performance summary | `FEL66 PROOF CONTRACT AND PAIR SUMMARY: PASS` |

Parser checks through the task runner exited 0 for each touched GDScript. The checks emitted `GDSCRIPT CHECK-OK` for `combat_board_view.gd`, `board_occlusion_sources.gd`, `board_occlusion_silhouettes.gd`, `board_surface_presentation.gd`, `capture.gd` and `focused.gd`. The sandbox's Godot logs also contained the macOS CA certificate warning. No full suites ran.

## Chosen defaults

- The proof uses Guardian encounter seed 7262026, the hero at `(3, 3)`, Craghide at `(4, 3)`, the Geode tile `(4, 4)`, the second Outcrop at `(3, 4)) and the authored pillar at `(5, 5)`. The fixture grants 12 bonus vision and stages the second Outcrop at 3 Health. It uses the production Geode definition, preparation, actions, completion, and terrain damage.
- The probe uses four settle frames, a 600-frame readiness budget, 0.28 s to settle reveal and 1.5 s for the native tooltip. The proof-only feedback curve inversion uses 24 iterations. The capture viewport uses 4× MSAA, as in `pre_battle_fixture.gd`.
- The synthetic checks use a 960×680 board, tile `(2, 2)` and a 3-Health Outcrop fixture.
- Each performance arm warms up with 2 cycles and measures 10 cycles of 20 rise frames and 20 sink frames each, with native VSync and the FPS cap disabled. The paired harness allows 120 seconds per arm for the 480-frame workload and scene startup. It saves raw microsecond samples and reports p50, p95 and p99.

## Open issues

- Round 1 supersedes the destruction timing in this round-zero record. See [round-one results](result_1.md).
- The fel-65 branch is separate from the pinned release base. The cropped payload is covered headlessly. The combined gold rim and checker still need native verification after integration.
- The native stills, visible tooltip popup and performance pairs are pending. This sandbox has no macOS window-server access.

## Proof for the design owner

Run on the director's Mac in the task worktree. The release arm uses the exact smoke baseline. Prepare a separate checkout once if it does not already exist.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-66
release=/private/tmp/labyrinth_codex/fel-66/release-c2e7774fc
proof="$PWD/output/fel66/native"
mkdir -p /private/tmp/labyrinth_codex/fel-66
git worktree add --detach "$release" c2e7774fc
(cd "$release" && python3 tools/cel_look.py build --if-stale)
python3 tools/cel_look.py build --if-stale

LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --project "$release" --task-id fel-66 --no-headless --display-driver macos --audio-driver Dummy --proof-contract tools/fel66/proof_contract.json --result-manifest "$proof/release-runner.json" "$PWD/tools/fel66/capture.gd" -- --baseline --output="$proof/release"
LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --project . --task-id fel-66 --no-headless --display-driver macos --audio-driver Dummy --proof-contract tools/fel66/proof_contract.json --result-manifest "$proof/branch-runner.json" tools/fel66/capture.gd -- --output="$proof/branch"
python3 tools/fel66/perf_pairs.py --release "$release" --output "$proof/perf"
```

Each arm writes 12 exact 1920×1080 frames at 100% UI scale to `output/fel66/native/{release,branch}/`. The files are `rest.png`, `rise_{010,030,060,100}.png`, `sink_{030,070,090}.png`, `rubble.png`, `enemy_xray.png`, `hero_reveal.png` and `tooltip.png`. The three performance pairs run in A/B, B/A, A/B order and write raw receipts and `output/fel66/native/perf/pairs.json`.

For the playable Craghide inspection fixture, run:

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-66 && python3 tools/inspection_fixture.py --project . --task-id fel-66 --run-id fel-66-craghide-outcrops --manifest output/fel66/native/inspection.json --scenario guardian --guardian-id craghide --guardian-case outcrops --seed 7262026 --launch
```
