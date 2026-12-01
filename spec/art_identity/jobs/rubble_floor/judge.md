# rubble_floor: judge record

Director job fel-67 (2026-11-30). A painted Rubble ground surface in the canon hand, the same rock as the approved
painted Crag Outcrop (fel-66, `crag_outcrop_low`), replacing the code-drawn grey blocks of
`board_surface_presentation.gd` `_draw_rubble_floor` / `_draw_rubble_chunks`. Kit: `kit.json` (object_plinth, size
class small, target 184x104), prompt `prompt.md`, subject
`spec/peer_benchmark/art/fel67/subject.md` in the peer-benchmark worktree.

## Takes (one image run, two renders)
| take | raw sha256 | processed | bbox | verdict |
|---|---|---|---|---|
| 1 | 548d15402dae9495142b20beb36d978525b0caf44c5ba8536bb97397e072ef91 | processed_1.png | (19, 146, 238, 246) | independent judge APPROVE WITH NOTES, ship at art_scale 0.8 |
| 1b | bf3845d55b979a029106448a54a8dee6fdfba3dc8525009a4926daf3a049f733 | processed_1b.png | (20, 141, 236, 246) | independent judge REJECT (brick-like slabs, crumb-like evenly spread flakes) |

Judged at fight size on a real Craghide board (fel-66 r2 native frame, The Shattered Burrow) on the tile where the
outcrop collapses, beside the hero and the painted outcrop, through the cel look with the outcrop's look override and
an approximate board light tint, at art_scale 1.0 and 0.8, plus 3x/4x zooms and the gate review sheet `sheet_1.png`.

## Judge notes on take 1
1. Slabs slightly greyer than the tan outcrop face; a touch more warmth would help if cheap.
2. A stray bright pixel above the left slab.
3. The bottom-front slab is a little boxy.
4. A small green pixel near the right slab.

## Director decision: ship take 1 unchanged at art_scale 0.8
- Note 2 is not in the art: it is a code-rubble chip my composite's tile patch left at the diamond edge.
- Note 4: two dark green key-fringe pixels in a crevice at canvas (181,173) and (182,173), RGB (11,54,6) and
  (19,41,16). The shipped cel look maps both to the outline colour (15,11,10) (checked on the cel output). No touch-up.
- Note 1: the warmth comes from the board light in game; judge it on the native capture of the install unit, where the
  outcrop's cel look override also applies. Note 3 accepted at fight size.
- Gate metric `front.height_drawn` = 80 at art_scale 0.8 is outside the standing-object band [120, 180]: expected for a
  flat ground surface. Registry exception reason: "flat ground surface: Rubble lies on the floor, so the standing-object
  height band does not apply (director fel-67)".
- Approved file: `processed_1.png` (f0050893102739ed5e2ff14cec67e2c67bcb602fda5216930be7bb12d2e9bc87), 255x255 at hero density, art bbox (19, 146, 238, 246), art_scale 0.8.
- Cel look override for its facing: the outcrop's (same rock):
  `{"kuwahara_radius": 2, "value_blur": 1.2, "materials": 12, "colour_weight": 0.9, "shadow_step": 0.7,
  "detail_contrast": 0.4, "ink_value": 0.16, "highlight": {"percentile": 90, "min_value": 0.42, "min_rise": 1.0,
  "lift": 0.15}}`

## Variants for neighbouring tiles (2026-11-30, image run round 1)
| take | raw sha256 | processed | verdict |
|---|---|---|---|
| 2 | 07425b6b93a486bb9f3ed962d466a4a9e14766d2ff82d4b97349abeeacf7373a | processed_2.png, sheet_2.png | director REJECT: arrangement right (largest chunk back right), stone pink/mauve (lit tops ~#a47c6d, chroma 0.144 vs take 1's 0.113); beside take 1 it reads as a different rock |
| 3 | cbe9a9887a2ed9f57ed31ad2299bf1285c3316b8d5827bfa1d44ac44539a9ea8 | processed_3.png, sheet_3.png | director REJECT: arrangement right (slab broken in two), same pink/mauve stone |

Round 2 (`spec/peer_benchmark/art/fel67/variants_resume_2.md` in peer-benchmark): same arrangements, stone matched to
take 1 (grey-tan, umber only in chips and grit).

## Variants, image run round 2: APPROVED (director, 2026-11-30)
| take | raw sha256 | processed | verdict |
|---|---|---|---|
| 2b | f92cd15587e5a40b00688968e8650012b875c5e8a84cd55bba1757df23c66695 | processed_2b.png (1cd3fd682cc618e3a5068e9798709f1a4e1541a25b8c25067774f4382f8eb243), sheet_2b.png | APPROVE: largest chunk back right; same grey rock at fight size |
| 3b | c6a86327bb0bd4129a956f60a66c5c963d6fd605f7c97d092423140f47c6d3ae | processed_3b.png (15500de895da235c06aca505d2a6f108456f192c3bc8e52af4f6d9607c071d2e), sheet_3b.png | APPROVE: one slab broken in two; same grey rock at fight size |

Judged natively on the real Craghide board (fel-67 r1 `beside_hero_and_outcrop` frame, real renderer, cel look with
the outcrop override): each take was run through the density pipeline (regrid 1.38, the rubble entry's settings; the
script reproduced the shipped rubble.png exactly) and swapped in for one capture, then restored. At fight size all
three read as the same grey broken rock in different arrangements. Notes, accepted: 2b and 3b's lit tops are a touch
lighter and warmer than take 1 (chroma 0.131/0.136 vs 0.113; visible only at 4x); their chips are rounder; 3b has a
loose crescent of chips along its back edge, not a border at fight size. Same art_scale 0.8, same cel override, same
flat-ground height exception. Round 1 (takes 2, 3) was rejected for pink stone; round 2 fixed it.
