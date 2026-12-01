# fel-67 round 2 · Three Rubble paintings

The two approved paintings are installed alongside the original. Board coordinates select the texture for both ground renderers, the leaving fade and the occlusion footprint. Each retained tile keeps its resolved texture and uses the same canvas transform and PROP treatment as round 1.

## Selection and callers

The pick rule is in [board_surface_presentation.gd:94](../../scripts/board_surface_presentation.gd#L94). `rubble_variant_index(tile)` returns `posmod(y + 2 * posmod(x, 2), 3)`. `rubble_texture(tile)` uses that index to load `rubble.png`, `rubble_2.png` or `rubble_3.png`.

| Caller | Use |
| --- | --- |
| [Default pixel ground and leaving fade](../../scripts/board_pixel_surface_rubble.gd#L49) | Pass the board tile to the retained painter. The same tile key reaches it when the ground is leaving. |
| [Legacy retained ground and fade](../../scripts/combat_board_view.gd#L18914) | Pass the board tile to the same retained painter in the existing slot. |
| [Retained painter](../../scripts/board_surface_rubble_layer.gd#L11) | Resolves the texture when its tile changes. It submits that texture through the shared draw helper and redraws on geometry or tile changes. |
| [Legacy synchronous draw](../../scripts/board_surface_presentation.gd#L80) | Passes the tile through `_draw_rubble` to `rubble_texture(tile)`. |
| [Occlusion source](../../scripts/board_occlusion_sources.gd#L351) | Uses the selected texture and its alpha bounds at the common draw rect in both modes. |
| [Static material probe](../../tests/board_surface_static_equivalence_probe.gd#L14) | Passes explicit fixture tile coordinates to `_draw_rubble`. |
| [Craghide capture probe](capture.gd#L320) | Checks the index against an independent parity calculation. Reads the submitted node's texture path and verifies its cel pixels and occlusion mask. |

Along an `x` edge the index moves by two modulo three, and along a `y` edge it moves by one. For three consecutive tiles in a screen row or column, the first and third have the same `x` parity and their `y` coordinates differ by two, so their indices differ.

Layering, elemental drawing, tooltip and feedback routing are the round 1 paths. The three assets warm through the existing startup texture path. Idle frames perform no selection work.

## Art and density

| Index | Production asset | Approved source | Drawn height exception | Density output pixel SHA-256 |
| ---: | --- | --- | ---: | --- |
| 0 | `rubble.png` | `processed_1.png` | 80.0 | `f37ef2f6af9b6202f98ad46967f0b31605f3959ff9e28195287b9fe8ef5612ea` |
| 1 | `rubble_2.png` | `processed_2b.png` | 85.6 | `ab4f85728ac03de30b755cbb15761a764ebe16fc51d706f073857b0f51e1b5a5` |
| 2 | `rubble_3.png` | `processed_3b.png` | 83.2 | `e198737ba4ff1281cf43d10d823b17905182624df677fdc0e4464b9fe17136a9` |

The two new density sources are byte-identical to the approved takes. All three derive from the first painting's calibration and use `r = 0.8`, grid `1.38`, mode `regrid`. They share the 255×255 canvas, `(128, 190.4)` anchor, and alpha baseline at row 246. The gate registers them as `rubble_floor`, `rubble_floor_2` and `rubble_floor_3`, using the same kit and the exact director height exception reason.

The standard object kit now supports an explicit `numbered_take` in the art registry. The gate binds the matching processed PNG, raw and sheet in the same job directory. The two new records select `2b` and `3b`. Cel inventory gives each texture its own fit and applies the shared `rubble_floor/front` override, with the same values as the Crag Outcrop.

## Files changed

- Runtime. [board_surface_presentation.gd](../../scripts/board_surface_presentation.gd), [board_surface_rubble_layer.gd](../../scripts/board_surface_rubble_layer.gd), [board_pixel_surface_rubble.gd](../../scripts/board_pixel_surface_rubble.gd), [board_occlusion_sources.gd](../../scripts/board_occlusion_sources.gd), [combat_board_view.gd](../../scripts/combat_board_view.gd)
- Two production PNGs and their Godot import sidecars. [rubble_2.png](../../assets/props/terrain/rubble_2.png), [rubble_2.png.import](../../assets/props/terrain/rubble_2.png.import), [rubble_3.png](../../assets/props/terrain/rubble_3.png), [rubble_3.png.import](../../assets/props/terrain/rubble_3.png.import)
- Density sources and their two import sidecars, production digests, calibration and scope. [Sources](../../spec/assets/board_pixel_density/sources/assets/props/terrain), [registry.json](../../spec/assets/board_pixel_density/registry.json), [outputs.json](../../spec/assets/board_pixel_density/outputs.json), [board_pixel_density.md](../../spec/board_pixel_density.md)
- Art gate, registry and focused provenance test. [art_identity_gate.py](../art_identity_gate.py), [art identity registry](../../spec/art_identity/registry.json), [test_art_identity_gate.py](../../tests/test_art_identity_gate.py)
- Cel inventory and proof. [cel_look_inventory.py](../cel_look_inventory.py), [capture.gd](capture.gd), [proof_contract.json](proof_contract.json), [board_surface_static_equivalence_probe.gd](../../tests/board_surface_static_equivalence_probe.gd)

## Headless mapping

```text
FEL67 MAPPING row tile=(4, 5) index=2 texture=res://assets/props/terrain/rubble_3.png
FEL67 MAPPING row tile=(4, 6) index=0 texture=res://assets/props/terrain/rubble.png
FEL67 MAPPING row tile=(4, 7) index=1 texture=res://assets/props/terrain/rubble_2.png
FEL67 MAPPING cluster tile=(3, 5) index=1 texture=res://assets/props/terrain/rubble_2.png
FEL67 MAPPING cluster tile=(4, 5) index=2 texture=res://assets/props/terrain/rubble_3.png
FEL67 MAPPING cluster tile=(3, 6) index=2 texture=res://assets/props/terrain/rubble_3.png
FEL67 MAPPING cluster tile=(4, 6) index=0 texture=res://assets/props/terrain/rubble.png
FEL67 MAPPING cluster tile=(3, 7) index=0 texture=res://assets/props/terrain/rubble.png
FEL67 MAPPING cluster tile=(4, 7) index=1 texture=res://assets/props/terrain/rubble_2.png
FEL67 VARIANTS: PASS (formula, all three textures, edge separation, same mapping after rebuild)
```

The original and rebuilt mapping lines are in the [headless fixture log](../../output/fel67/r2/headless.log). The fixture rebuilt the actual run scene and verified the two tile sets again. It also reported `FEL67 CASE leaving_half rubble=1 alpha=0.5`, `FEL67 ELECTRIFIED: PASS (same decal and shape data; same sheet stamps)` and `FEL67 FIXTURE: PASS`.

## Verification

| Check | Observed result |
| --- | --- |
| `tools/process_board_density.py --check` | `CHECK-OK` |
| Rubble density inputs and outputs | `FEL67 DENSITY FAMILY: PASS (byte-identical approved sources, common grid 1.38, reproduced outputs and alpha)` |
| Art gate for all three IDs | Each printed `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)`. |
| `tests/test_art_identity_gate.py` | `Ran 114 tests in 80.918s`, `OK` |
| Cel inventory and build | `FEL67 CEL INVENTORY: PASS (three self-fitted Rubble textures with the shared Outcrop override)` and `CEL_STATUS current`. |
| Board tile tooltips | `BOARD TILE TOOLTIPS: PASS checks=239 failures=0` |
| Godot shaders | `FEL67 SHADER COMPILE: PASS (field, decals include, content mask; driver=metal)` |
| GDScript parser checks | `GDSCRIPT CHECK-OK` for all seven touched scripts, including the static material and capture probes. |
| UI identity lint | `Ran 25 tests in 4.546s`, `OK` |
| Proof contract and perf summary | `FEL67 PROOF CONTRACT AND PAIR SUMMARY: PASS (9 captures; four matched performance tiles)` |

`tests/test_board_pixel_density.py` returned `[Errno 2] No such file or directory`. Test-04 retired it in `e2ab5af3e`. Running the recovered archive against this worktree reported `Ran 48 tests in 103.201s` and `FAILED (failures=8, errors=2)`. The same eight assertions and two errors reproduced against release `a49a7e844`. The assertions concern Iskaldra's scale, six dragon facing grids, and the emaciated-man rig roster. The errors are the archived Python glob and the absent `tests.rr44_density_inputs` module. [Archived test log](../../output/fel67/r2/board-density-archived.log), [Release reproduction](../../output/fel67/r2/board-density-archive-release-focused.log)

## Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-67
release=/Users/borgerding/workspace/Labyrinth.worktrees/release
tools/fel67/capture.sh "$release" "$PWD/output/fel67/r2/native"
python3 tools/fel67/perf_pairs.py "$release" "$PWD/output/fel67/r2/perf"
```

The capture wrapper uses the 1920×1080, 100% UI setup and `LABYRINTH_CEL_LOOK=all` on the default pixel path in both arms. It writes nine PNGs per arm to `output/fel67/r2/native/{release,branch}/` including `three_in_a_row.png` and `cluster.png`. The perf harness runs A/B, B/A, A/B and writes `output/fel67/r2/perf/pairs.json`. Native renders and the frame-time comparison await a window-server session.

To repeat the branch headless proof:

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-67
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id fel-67 --stream -- godot --headless --path . --script tools/fel67/capture.gd -- --validate --candidate --output=output/fel67/r2/headless
```

## Chosen fixture tiles

- Craghide's Shattered Burrow, seed `7262026`. The row fixes x at 4 and uses y = 5, 6, 7 to show all three textures. The 2×3 cluster extends the row to x = 3 and 4 at those same y values. The hero moves to `(5, 6)` in both views.
- Perf uses the four round 1 tiles `(4, 6)`, `(5, 6)`, `(6, 6)` and `(3, 3)`, with the round 1 warmup and sample counts.
- No `TODO_DESIGN` placeholders.
