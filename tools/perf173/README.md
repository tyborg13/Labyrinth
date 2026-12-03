# perf-173 Fire trap probe

The cold case opens the real depth-1 Fire `t1_element` encounter with seed 98.
The warm case opens a second authored depth-1 Fire fight, `t1_biome` with seed 100,
in the same Godot process. Checkpoint staging skips the intervening route on both
arms. The fixture finds a Crawler move through the real initiative resolver,
places the game's Fire trap at its endpoint, and verifies the move still
triggers that trap before opening the live scene. In combat the probe sends
mouse input to the ordinary Pass button. It requires all three Fire tiles,
the Crawler's front and rear ground stamps, a visible Fire burst stamp at
the trap, trap consumption and the next player turn.

The launcher reads the selected worktree and its existing imported resources.
It instruments a disposable copy of the named scripts, with fresh project
shader-cache directories and a fresh task runner HOME. The release tree needs
its normal imports and cel assets. No instrumentation is installed in either
worktree's production scripts.

Each phase writes JSONL raw frames and a top-five summary to `receipt.json`.
Native intervals are bounded by post-draw signals and include physics,
process, the gap after the final Node process callback, and draw submission.
They record the canvas-pipeline counter, net texture-memory change, shader paths
and draw variants at observed draw sites, and texture payloads and allocation
sites. Generated shader variants include the original path and factory site.
Each phase also diffs the file listing in `user://shader_cache`. Pipeline
counts are exact. Draw submissions are attribution candidates because the
stock binary does not expose per-key compile events. Payload bytes describe
image data and intrinsic R8 allocation size. Imported resources can report a
base-level estimate when the native format is known. The net memory delta
includes allocations and frees, and an unavailable sample is marked null.
Headless intervals are process-to-process and the renderer fields are null. Godot's
`TIME_PROCESS` is a sampled rolling monitor, so it can retain a previous peak.
Named spans are inclusive and may overlap. The first and last intervals are
kept even when a boundary is partial. The probe retains frames over 2,000 ms.

Room-entry records title idle, Continue press to the dossier, and Begin press
to the first uncovered combat frame. The receipts include the longest loading
cover and visible board intervals, compilation frames and their phases, and
the menu transition's preparation timings. The timing runs sample window
focus for context. Unfocused windows are valid.

Capture mode fixes the simulation at 60 FPS and resets capture clocks, the
idle rig pose and particle seeds at the Pass press. It starts at the first
visible burst on the Crawler's Fire tile and takes six frames at two-tick
intervals. The comparator requires six distinct 1920×1080 pixel hashes and
matching effect receipts for every comparison. Same-arm checks require
identical PNG bytes. Cross-arm checks require zero differing pixels. Headless
checks cover the staged encounter and sample receipts only.

## Proof for the design owner

Use a display that fits a 1920×1080 backing surface and pre-imported release
and candidate projects. Choose a fresh output directory. The script runs
three interleaved true-cold trace pairs, three interleaved dev-binary trace
pairs, repeated captures in both motion modes, and five true-cold room-entry
pairs. It requires zero pipeline compiles, zero net texture deltas in all
samples, and no new Godot shader-cache files from Pass through the next player
turn on the candidate. An unavailable texture-memory sample fails that gate.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/perf-173
sh tools/perf173/native_proof.sh
```

Each `--fresh-metal-bundle` launch makes a temporary APFS clone, signs it with
a unique bundle identifier, and prints the location and size of that run's
Apple cache. The script leaves the system caches intact. It checks the free
space floor before each clone. The cloned app is removed once the run ends.
Use `room-entry --baseline ../release` without `--native` for the headless
timing series, or `bundle-dry-run` to validate the clone without a launch.

## Round 1 attribution

Three original native pairs each found ten release compiles and four candidate
compiles on the first Fire frame. The release dry run witnessed ten first draw
variants there. Five were rects from `ground_surface_field.gdshader`,
`ground_fx_sheet.gdshader`, their generated occluded variants, and
`tile_burst.gdshader`. A vertex-colored mesh used the `blend_mul`
`ground_contact_shadow.gdshader`. The other four were masked floor shapes.
The instrumented candidate dry run found those four
variants of the masked `assets/shaders/combat_art_treatment.gdshader` first
submitted on that frame. The variants were a solid polygon, a textured UV
polygon with uniform color, a widened polyline and a polygon with per-vertex
color. All used `blend_mix` on the opaque, non-HDR 4× MSAA canvas. The floor
recipe submits those variants with the same shader RID as live masked floor
art. Round 1 also places the Fire contact burst rect recipe in title and cover.

The Fire tile, region and decal tables submitted 96, 48 and 528 bytes in the
instrumented candidate Fire frame. Three floor coverage masks submitted 2,236
bytes each. Three hidden-mask arrays submitted 68,448, 64,728 and 30,504 bytes.
An earlier move in the same Pass had already submitted an 84,216-byte mask.
These sizes are source payloads. The original native peak had a net increase
of 2,602,624 texture bytes. The live masks depend on current positions and
remain part of normal movement in cold and warm fights.

## Headless attribution

These are inclusive spans from the cold release trap frame on the Apple M5 Pro
with Godot 4.6.1. Source locations refer to release `cfa0b25bd`.

| Release source | Headless cost |
| --- | ---: |
| `board_pixel_surface_layer.gd:198` floor creation | 21.661 ms |
| `board_pixel_surface_decals.gd:18` atlas load and processing | 17.027 ms |
| `board_pixel_surface_decals.gd:39` imported Ice, Fire and Electrified textures | 2.035, 0.473, 0.845 ms |
| `board_pixel_surface_atlas_motion.gd:8` atlas processing, Ice and Electrified | 12.460 and 1.183 ms |
| `board_pixel_surface_atlas_motion.gd:12,30` source read and indexed Ice texture | 1 and 2 µs |
| `board_pixel_surface_layer.gd:205–206` floor material allocation and shader assignment | 1 µs and 2.300 ms |
| `board_ground_fx_sheet.gd:59` Fire sheet setup | 0.207 ms including 0.194 ms to assign the shader |
| `board_pixel_surface_layer.gd:95,189,277` dynamic tile, decal and region texture creation | 2, 1 and 1 µs |
| `board_pixel_surface_layer.gd:247` region rebuild and `board_pixel_surface_decals.gd:56` decal rebuild | 12 and 43 µs |
| `board_ground_fx_stamp.gd:42` Fire sheet quad submissions | 0–1 µs each |
| `board_pixel_contact_shadow.gd:7,13` contact shadow setup and draw submission | 103 and 32 µs for the first actor |
| `board_occlusion_silhouettes.gd:1766` first-use masked materials | 3.067 and 0.579 ms including shader assignment |
| `board_occlusion_alpha.gd:24` four new sheet-row occupancy masks | 7.168–8.601 ms each |
| `board_occlusion_silhouettes.gd:273,1448,1595` source collection, content sync and largest hidden mask build | 36.855, 21.511 and 8.812 ms |
| `tile_burst_fx.gd:435,480,549` burst sheet load, binding and stamp creation | 6.983 ms and 0.229 ms during Continue, then 12–25 µs per stamp |
| `board_status_plates.gd:169` status icon bounds lookup on the trap frame | 1 µs |

The Ice depth stamp (`board_pixel_surface_stamp.gd:9`) is never built by
the Fire fixture. The release constructs the two occluded shader variants when the occlusion
window first needs them. The candidate borrows
their warmed shader RIDs, and all 126 indexed sheet rows match the former
coverage computation byte for byte. State-dependent floor and hidden masks
still run on the interaction frame. Pipeline compilation, driver-side uploads
and GPU execution are outside the dummy renderer's measurements.

The recorded headless cold trap tail was 94.044 ms on release and 53.872 ms on
the candidate. The warm trap tail was 83.846 ms and 55.007 ms. The candidate
cold frame spent 19.582 ms collecting occlusion sources and 18.947 ms
synchronizing content, with those spans containing the floor and hidden
mask work.

Five interleaved headless pairs took 330.116 ms before and 328.206 ms after
at the median from Begin to visible combat. The longest interval across the
five runs was 86.802 ms before and 87.335 ms after. Continue to dossier took
3,431.435 ms before and 3,475.273 ms after at the median. Its longest interval
was 214.538 ms before and 207.200 ms after.
