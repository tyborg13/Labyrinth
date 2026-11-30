# Vyraketh rear • drr-19

The director supplied the rear painting posted as `vyraketh-back-3` (v1210). The
adoption starts with the complete last image-tool output. The earlier
turnaround, crop, and composite operations are provenance and are not
processing steps in this kit.

| Source | Image run |
| --- | --- |
| `06_study_b_chosen.png` (turnaround take B) | `img-drg22-vyr-study` |
| `06_back_b_sq.png` (rear crop) | |
| `07_back_b_head_comp.png` (masked head edit composite) | `img-drg22-vyr-head` |
| `08_back_legs_ab_comp.png` (leg/wing edit composite) | `img-drg22-vyr-legs` |
| `09_legs2_edit_b.png` | `img-drg22-vyr-legs2` |
| `10_back_legs3_a.png` | `img-drg22-vyr-legs3` |
| `11_back_legs4_b.png` (take b) | `img-drg22-vyr-legs4` |
| `13_back_tail_b.png` (tail-only edit, take b) | `img-drg22-vyr-tail` |

The single CIE Lab tone step uses `tone_t4.json`. The processed reference
is `13_back_tail_b_t4_processed.png`. The native registration introduces
no scale or recolouring. Hidden joint coverage is copied from opaque
pixels of the registered painting within the named attachment regions.

## drr-24 · Left hind foot

The director supplied take D from `img-drg23-vyr-foot` and its binary mask.
The first gate step composites the masked edit into `raw_inputs/rear.png`.
The existing CIE Lab tone step follows the composite. Normal final
reduction reproduces the director's expected plate because the toned tail
paints one row past the preserved raw frame. The left hind lower leg and
foot are re-cut from this plate. Protected rig paint is retained from the
drr-19 adoption.
