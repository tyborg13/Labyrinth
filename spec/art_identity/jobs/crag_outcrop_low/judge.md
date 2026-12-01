# crag_outcrop_low: judge record

Director job fel-66 (2026-11-30). Squat painted Crag Outcrop in the canon hand, replacing the code-drawn
`stone_outcrop_art.gd` outcrop on the board. Kit: `front/kit.json` (size class medium), prompt `front/prompt.md`,
take 2 resume `resume_1.md`.

## Takes
| take | raw sha256 | processed | bbox | verdict |
|---|---|---|---|---|
| 1 | 7e79840df23177259e469e98f2347925b0b9da8aba4e69e56c31a92caa26552a | processed_1.png | (26, 41, 231, 246) | independent judge APPROVE WITH NOTES (slabs read as upright tablets; shadow side pale) |
| 2 | 7885a93622c035f522c146f22a1c3cd69138f272e8223579e6dcb59a557d3ce8 | processed_2.png | (27, 40, 229, 246) | independent judge APPROVE WITH NOTES; "take 2, not take 1" |

Judged at fight size on a real Craghide board beside the hero and a pillar (1x and 3x composites at hero density,
s = W/248, canvas (128, 190.4) on the tile centre), default cel look and the director look override.

## Take 2 judge notes
1. A chipped notch on the tall slab's top edge could read as an eye or mouth at 3x.
2. Optionally darken the top plane a notch.

## Director decision: ship take 2 unchanged
- The notch is a stepped, flat-faceted chip with straight edges (checked at 8x); at 1x on the board it reads as a chip.
  No touch-up: a composite_region edit would add a second hand to a clean painting for a 3x-only read.
- The top plane stays: it is the lit plane in the canon key light, and the cel look override keeps it below the large
  pale area limit.
- Approved file: `front/processed_2.png` (ba8e2b3eead73bc8c54c8212895d420370920d94360d5ad1f1991361d8b8c682), 255x255 at hero density, art bbox
  (27, 40, 229, 246), art_scale 1.0.
- Cel look override for its facing (keep the painted cracks; detail look as Tharokh):
  `{"kuwahara_radius": 2, "value_blur": 1.2, "materials": 12, "colour_weight": 0.9, "shadow_step": 0.7,
  "detail_contrast": 0.4, "ink_value": 0.16, "highlight": {"percentile": 90, "min_value": 0.42, "min_rise": 1.0,
  "lift": 0.15}}`
