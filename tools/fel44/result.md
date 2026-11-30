# FEL44 Details intent ownership census

329 blocks across 43 boards or route witnesses. Each census checkpoint was measured with Details on at rest and over every visible enemy tile. The census enemy-turn shot was sampled at the frozen active-rail boundary. Smoke samples follow named witnesses from the seed-1 route.

The release shot catalog defines the fixture inputs. Shots with the same fixture arguments share their rest and hover sweep. The full data records those shot aliases.

Smoke dry run: `CAP09 ROUTE: PASS (5 chapters, 29 witnesses) (exit 0)`.

Distance is the Euclidean gap between the block bounds and the production chip placer's rest silhouette bounds in screen pixels. Overlapping or touching edges have zero distance. Ambiguity requires a strictly nearer other body, including the hero. The JSON records each body within 40 px, all line rectangles and the closest other body's distance. A nearest-other key still appears when the owner is closer.

Full measurements, candidate-by-candidate blocker lists and replay inputs: `/private/tmp/labyrinth_codex/fel44-proof/census.json`. The production contour and the traced winner must agree. Candidates and obstacles in the trace use board coordinates, with the board-to-pixel transform recorded per sample.

## Per-board census and what-if counts

Cells show far (>80 px) / ambiguous. Counts include rest and hover samples independently.

| Board | Samples | Blocks | Baseline | A | B | C | D | Worst owner / px |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| snare | 4 | 12 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_1 / 0.0 |
| warband | 6 | 30 | 0 / 0 | 0 / 6 | 0 / 6 | 6 / 6 | 0 / 12 | enemy_4 / 0.0 |
| last_light | 3 | 6 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_1 / 0.0 |
| ember_hoarder | 6 | 30 | 18 / 12 | 0 / 12 | 0 / 12 | 12 / 12 | 0 / 6 | enemy_3 / 320.3 |
| dragon | 3 | 6 | 0 / 0 | 0 / 3 | 0 / 3 | 0 / 0 | 0 / 0 | enemy_2 / 44.5 |
| guardian | 4 | 12 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 4 | 0 / 0 | enemy_1 / 10.8 |
| combat | 4 | 12 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_3 / 0.0 |
| guided_tutorial | 3 | 6 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_7102 / 0.0 |
| boss | 4 | 12 | 4 / 4 | 0 / 4 | 0 / 4 | 8 / 8 | 0 / 0 | enemy_2 / 231.4 |
| dragon_tharokh | 4 | 12 | 0 / 4 | 0 / 0 | 0 / 0 | 0 / 4 | 0 / 0 | enemy_2 / 8.7 |
| dragon_vyraketh | 3 | 6 | 0 / 0 | 0 / 3 | 0 / 3 | 0 / 0 | 0 / 0 | enemy_2 / 44.5 |
| dragon_vaeloryx | 3 | 6 | 3 / 3 | 0 / 0 | 0 / 0 | 3 / 3 | 0 / 0 | enemy_2 / 89.9 |
| dragon_iskaldra | 4 | 12 | 4 / 4 | 0 / 4 | 0 / 4 | 4 / 4 | 0 / 4 | enemy_2 / 231.5 |
| dragon_zekarion | 4 | 12 | 4 / 4 | 0 / 4 | 0 / 4 | 8 / 8 | 0 / 0 | enemy_2 / 231.4 |
| dragon_noctyrax | 4 | 12 | 8 / 8 | 0 / 4 | 0 / 4 | 4 / 4 | 0 / 8 | enemy_2 / 235.5 |
| guardian_ashen_reaver | 4 | 12 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 4 | 0 / 0 | enemy_1 / 10.8 |
| guardian_last_lamplighter | 2 | 2 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_2 / 0.0 |
| four_enemies | 5 | 20 | 15 / 10 | 0 / 5 | 0 / 5 | 0 / 10 | 0 / 5 | enemy_3 / 163.3 |
| combat_enemy_turn | 1 | 4 | 3 / 2 | 0 / 1 | 0 / 1 | 0 / 2 | 0 / 1 | enemy_3 / 163.3 |
| combat_push_collision | 2 | 2 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_1 / 0.0 |
| character_gear_hover | 4 | 12 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_3 / 0.0 |
| reach_exit_fel42_seed | 6 | 30 | 12 / 12 | 0 / 6 | 0 / 6 | 12 / 12 | 6 / 6 | enemy_5 / 154.3 |
| smoke_01_1_1_combat_started | 1 | 3 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_3 / 0.0 |
| smoke_02_1_1_hand_tooltip | 1 | 3 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_3 / 0.0 |
| smoke_03_1_1_hand_tooltip | 1 | 3 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_3 / 0.0 |
| smoke_04_1_1_hand_tooltip | 1 | 3 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_3 / 0.0 |
| smoke_05_1_1_mouse_targeted_select_deselect | 1 | 3 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_3 / 0.0 |
| smoke_06_1_1_mouse_targeted_select_deselect | 1 | 3 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_3 / 0.0 |
| smoke_07_1_1_mouse_targeted_select_deselect | 1 | 3 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_3 / 0.0 |
| smoke_08_1_1_mouse_attack | 1 | 3 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_3 / 0.0 |
| smoke_09_1_1_mouse_movement_card | 1 | 3 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_3 / 0.0 |
| smoke_10_1_1_enemy_hover | 1 | 3 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_3 / 0.0 |
| smoke_11_1_1_red_tile_hover | 1 | 3 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_3 / 0.0 |
| smoke_12_1_1_pass_enemy_phase | 1 | 3 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_3 / 0.0 |
| smoke_13_1_1_controller_select_deselect | 1 | 3 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_3 / 0.0 |
| smoke_14_1_1_controller_play | 1 | 3 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_3 / 0.0 |
| smoke_15_2_2_combat_started | 1 | 3 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_3 / 4.2 |
| smoke_16_m2_1_combat_started | 1 | 3 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_2 / 0.0 |
| smoke_17_m2_1_craghide_upheaval_playback | 1 | 2 | 0 / 1 | 0 / 1 | 0 / 1 | 1 / 1 | 1 / 1 | enemy_1 / 74.0 |
| smoke_18_3_0_combat_started | 1 | 2 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | enemy_1 / 0.0 |
| smoke_19_4_0_combat_started | 1 | 3 | 0 / 1 | 0 / 1 | 0 / 1 | 0 / 1 | 0 / 1 | enemy_2 / 58.2 |
| smoke_20_4_0_tharokh_opening_turn | 1 | 3 | 1 / 2 | 0 / 1 | 0 / 1 | 1 / 2 | 0 / 1 | enemy_2 / 109.3 |
| smoke_21_4_0_tharokh_opening_turn | 1 | 3 | 0 / 2 | 0 / 0 | 0 / 0 | 1 / 1 | 0 / 0 | enemy_2 / 77.2 |
| **Total** | 104 | 329 | **72 / 69** | 0 / 55 | 0 / 55 | 60 / 86 | 7 / 45 | |

- reach_exit: inspection fixture exit 1. INSPECTION FIXTURE ERROR: The generated route contains no reachable Reach the Exit encounter for this seed. (/private/tmp/labyrinth_codex/fel44-proof/reach_exit/fixture.log)

## Placement attribution

The short blocker is the largest summed line or crest intersection at the rejected preferred contour when clearance moved it, otherwise at the unshifted home. The trace keeps all intersecting pieces and distinguishes a collision from score/tie ordering. Unit bodies use their own class because the solver separately reserves their clearance rectangles. The viewport entry records any candidate overflow against the effective placement band.

Fixed order discs can block contours. Free chips and ordinary terrain health bars are placed or painted separately. The ordinary hand, turn rail and pillar art can intersect a final contour without participating in its placement. Boss-room hand reservations and the burst-only rail participate where the production inputs include them.

Stage counts: `boss_x_shift` 28, `clearance_finish` 8, `contour_height_step` 6, `home` 140, `obstacle_edge` 126, `y_step` 21.

Candidate outcomes nearer home: `clearance_collision` 239, `collision_score` 4726, `preferred_failed_clearance` 7, `score_order` 64.

Final intersections with separately observed geometry (pieces): `hand` 24, `hud_rail` 3, `intent_chip` 60, `prop` 289, `terrain_bar` 56.

### Release reference at rest

| Intent / owner | Home → final offset px | Dist. px | Nearest other / px | Bodies within 40 px | Largest blocker |
| --- | --- | ---: | --- | ---: | --- |
| Dust Bolt / enemy_2 | 0.0, 0.0 | 0.0 | enemy_1 / 223.9 | 1 | `-` |
| Skitter Strike / enemy_1 | 0.0, 159.2 | 88.1 | enemy_3 / 19.4 | 1 | `unit_body:enemy_2` |
| Marching Blow / enemy_4 | 0.0, -282.4 | 135.3 | player / 11.0 | 1 | `unit_body:enemy_3` |
| Pelt / enemy_3 | 0.0, 270.3 | 163.3 | enemy_4 / 204.1 | 0 | `unit_bar_or_plate:enemy_3` |

| Intent | Most frequent blockers among nearer rejected candidates |
| --- | --- |
| Dust Bolt | None |
| Skitter Strike | `unit_body:enemy_2` (12), `unit_bar_or_plate:enemy_3` (11), `unit_body:enemy_3` (10) |
| Marching Blow | `unit_body:enemy_1` (20), `unit_body:enemy_3` (19), `unit_bar_or_plate:enemy_3` (14) |
| Pelt | `unit_body:enemy_1` (11), `intent_block:enemy_1` (11), `unit_bar_or_plate:enemy_3` (9) |

The lower Pelt row intersects the non-reserving hand band. Marching Blow’s final lines intersect the upper pillar art. In both cases the measured movement comes from the contour solver’s obstacle-edge candidates.

## Worst six distinct placements

Exact rest/hover duplicates for the same board and owner are represented once, with rest preferred on ties. All occurrences remain in the census.

| Crop | Board / state | Intent / owner | Baseline px | Blocker | A px | B px | C px | D px |
| ---: | --- | --- | ---: | --- | ---: | ---: | ---: | ---: |
| 01 | ember_hoarder / rest | Scuttle / enemy_3 (ember_tick) | 320.3 | `unit_bar_or_plate:enemy_3` | 32.9 | 32.9 | 176.3 | 21.5 |
| 02 | ember_hoarder / rest | Scuttle / enemy_5 (ember_tick) | 299.3 | `intent_block:enemy_2` | 0.0 | 0.0 | 5.0 | 5.0 |
| 03 | ember_hoarder / rest | Scuttle / enemy_2 (ember_tick) | 257.3 | `unit_body:enemy_1` | 19.3 | 19.3 | 115.0 | 41.9 |
| 04 | dragon_noctyrax / rest | Veil Needle / enemy_2 (veilbound_acolyte) | 235.5 | `unit_body:enemy_1` | 20.5 | 20.5 | 244.3 | 34.9 |
| 05 | dragon_noctyrax / rest | Closing Shade / enemy_3 (veilbound_acolyte) | 233.3 | `unit_body:enemy_1` | 0.0 | 0.0 | 4.3 | 62.9 |
| 06 | dragon_iskaldra / rest | Rime Needle / enemy_2 (rime_spitter) | 231.5 | `unit_body:enemy_1` | 13.1 | 13.1 | 242.5 | 0.0 |

## What-if definitions

- **A** searches left and right shoulder homes and their edge-derived horizontal, vertical and diagonal offsets. Candidate cost is Euclidean displacement from the corresponding shoulder. A placement must pass the existing line and crest clearance check.
- **B** filters out the owner body and prop art from A's obstacle source. A already uses the live contour's owner-free, prop-free obstacle set, so A and B give the same results. Other actors' bodies and reserved HUD pieces stay in the search.
- **C** calls the production contour solver with the title string omitted and the production token rows intact.
- **D** uses those same icon rows with A's search. Each variant places contours in the same unit order and reserves its own prior lines and crests.

## Block and summary lines

```text
FEL44 BLOCK board=snare state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=snare state=rest owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=snare state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=snare state=hover:enemy_1 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=snare state=hover:enemy_1 owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=snare state=hover:enemy_1 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=snare state=hover:enemy_3 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=snare state=hover:enemy_3 owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=snare state=hover:enemy_3 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=snare state=hover:enemy_2 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=snare state=hover:enemy_2 owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=snare state=hover:enemy_2 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 SUMMARY board=snare blocks=12 far=0 ambiguous=0 worst=<enemy_1,0.0>
FEL44 BLOCK board=warband state=rest owner=enemy_4 offset=<0.0,-144.0> dist=0.0 nearest_other=player stage=contour_height_step blocker=hero_group:player
FEL44 BLOCK board=warband state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=warband state=rest owner=enemy_1 offset=<0.0,44.9> dist=0.0 nearest_other=enemy_2 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=warband state=rest owner=enemy_3 offset=<0.0,32.1> dist=0.0 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=warband state=rest owner=enemy_5 offset=<0.0,54.0> dist=0.0 nearest_other=enemy_3 stage=y_step blocker=intent_block:enemy_3
FEL44 BLOCK board=warband state=hover:enemy_4 owner=enemy_4 offset=<0.0,-144.0> dist=0.0 nearest_other=player stage=contour_height_step blocker=hero_group:player
FEL44 BLOCK board=warband state=hover:enemy_4 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=warband state=hover:enemy_4 owner=enemy_1 offset=<0.0,44.9> dist=0.0 nearest_other=enemy_2 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=warband state=hover:enemy_4 owner=enemy_3 offset=<0.0,32.1> dist=0.0 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=warband state=hover:enemy_4 owner=enemy_5 offset=<0.0,54.0> dist=0.0 nearest_other=enemy_3 stage=y_step blocker=intent_block:enemy_3
FEL44 BLOCK board=warband state=hover:enemy_2 owner=enemy_4 offset=<0.0,-144.0> dist=0.0 nearest_other=player stage=contour_height_step blocker=hero_group:player
FEL44 BLOCK board=warband state=hover:enemy_2 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=warband state=hover:enemy_2 owner=enemy_1 offset=<0.0,44.9> dist=0.0 nearest_other=enemy_2 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=warband state=hover:enemy_2 owner=enemy_3 offset=<0.0,32.1> dist=0.0 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=warband state=hover:enemy_2 owner=enemy_5 offset=<0.0,54.0> dist=0.0 nearest_other=enemy_3 stage=y_step blocker=intent_block:enemy_3
FEL44 BLOCK board=warband state=hover:enemy_1 owner=enemy_4 offset=<0.0,-144.0> dist=0.0 nearest_other=player stage=contour_height_step blocker=hero_group:player
FEL44 BLOCK board=warband state=hover:enemy_1 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=warband state=hover:enemy_1 owner=enemy_1 offset=<0.0,44.9> dist=0.0 nearest_other=enemy_2 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=warband state=hover:enemy_1 owner=enemy_3 offset=<0.0,32.1> dist=0.0 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=warband state=hover:enemy_1 owner=enemy_5 offset=<0.0,54.0> dist=0.0 nearest_other=enemy_3 stage=y_step blocker=intent_block:enemy_3
FEL44 BLOCK board=warband state=hover:enemy_3 owner=enemy_4 offset=<0.0,-144.0> dist=0.0 nearest_other=player stage=contour_height_step blocker=hero_group:player
FEL44 BLOCK board=warband state=hover:enemy_3 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=warband state=hover:enemy_3 owner=enemy_1 offset=<0.0,44.9> dist=0.0 nearest_other=enemy_2 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=warband state=hover:enemy_3 owner=enemy_3 offset=<0.0,32.1> dist=0.0 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=warband state=hover:enemy_3 owner=enemy_5 offset=<0.0,54.0> dist=0.0 nearest_other=enemy_3 stage=y_step blocker=intent_block:enemy_3
FEL44 BLOCK board=warband state=hover:enemy_5 owner=enemy_4 offset=<0.0,-144.0> dist=0.0 nearest_other=player stage=contour_height_step blocker=hero_group:player
FEL44 BLOCK board=warband state=hover:enemy_5 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=warband state=hover:enemy_5 owner=enemy_1 offset=<0.0,44.9> dist=0.0 nearest_other=enemy_2 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=warband state=hover:enemy_5 owner=enemy_3 offset=<0.0,32.1> dist=0.0 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=warband state=hover:enemy_5 owner=enemy_5 offset=<0.0,54.0> dist=0.0 nearest_other=enemy_3 stage=y_step blocker=intent_block:enemy_3
FEL44 SUMMARY board=warband blocks=30 far=0 ambiguous=0 worst=<enemy_4,0.0>
FEL44 BLOCK board=last_light state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=last_light state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=last_light state=hover:enemy_1 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=last_light state=hover:enemy_1 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=last_light state=hover:enemy_2 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=last_light state=hover:enemy_2 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 SUMMARY board=last_light blocks=6 far=0 ambiguous=0 worst=<enemy_1,0.0>
FEL44 BLOCK board=ember_hoarder state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=ember_hoarder state=rest owner=enemy_2 offset=<0.0,335.8> dist=257.3 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=ember_hoarder state=rest owner=enemy_3 offset=<0.0,398.8> dist=320.3 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_3
FEL44 BLOCK board=ember_hoarder state=rest owner=enemy_4 offset=<0.0,18.0> dist=0.0 nearest_other=enemy_5 stage=y_step blocker=intent_chip:enemy_5
FEL44 BLOCK board=ember_hoarder state=rest owner=enemy_5 offset=<0.0,378.5> dist=299.3 nearest_other=player stage=obstacle_edge blocker=intent_block:enemy_2
FEL44 BLOCK board=ember_hoarder state=hover:enemy_1 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=ember_hoarder state=hover:enemy_1 owner=enemy_2 offset=<0.0,335.8> dist=257.3 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=ember_hoarder state=hover:enemy_1 owner=enemy_3 offset=<0.0,398.8> dist=320.3 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_3
FEL44 BLOCK board=ember_hoarder state=hover:enemy_1 owner=enemy_4 offset=<0.0,18.0> dist=0.0 nearest_other=enemy_5 stage=y_step blocker=intent_chip:enemy_5
FEL44 BLOCK board=ember_hoarder state=hover:enemy_1 owner=enemy_5 offset=<0.0,378.5> dist=299.3 nearest_other=player stage=obstacle_edge blocker=intent_block:enemy_2
FEL44 BLOCK board=ember_hoarder state=hover:enemy_2 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=ember_hoarder state=hover:enemy_2 owner=enemy_2 offset=<0.0,335.8> dist=257.3 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=ember_hoarder state=hover:enemy_2 owner=enemy_3 offset=<0.0,398.8> dist=320.3 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_3
FEL44 BLOCK board=ember_hoarder state=hover:enemy_2 owner=enemy_4 offset=<0.0,18.0> dist=0.0 nearest_other=enemy_5 stage=y_step blocker=intent_chip:enemy_5
FEL44 BLOCK board=ember_hoarder state=hover:enemy_2 owner=enemy_5 offset=<0.0,378.5> dist=299.3 nearest_other=player stage=obstacle_edge blocker=intent_block:enemy_2
FEL44 BLOCK board=ember_hoarder state=hover:enemy_3 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=ember_hoarder state=hover:enemy_3 owner=enemy_2 offset=<0.0,335.8> dist=257.3 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=ember_hoarder state=hover:enemy_3 owner=enemy_3 offset=<0.0,398.8> dist=320.3 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_3
FEL44 BLOCK board=ember_hoarder state=hover:enemy_3 owner=enemy_4 offset=<0.0,18.0> dist=0.0 nearest_other=enemy_5 stage=y_step blocker=intent_chip:enemy_5
FEL44 BLOCK board=ember_hoarder state=hover:enemy_3 owner=enemy_5 offset=<0.0,378.5> dist=299.3 nearest_other=player stage=obstacle_edge blocker=intent_block:enemy_2
FEL44 BLOCK board=ember_hoarder state=hover:enemy_4 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=ember_hoarder state=hover:enemy_4 owner=enemy_2 offset=<0.0,335.8> dist=257.3 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=ember_hoarder state=hover:enemy_4 owner=enemy_3 offset=<0.0,398.8> dist=320.3 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_3
FEL44 BLOCK board=ember_hoarder state=hover:enemy_4 owner=enemy_4 offset=<0.0,18.0> dist=0.0 nearest_other=enemy_5 stage=y_step blocker=intent_chip:enemy_5
FEL44 BLOCK board=ember_hoarder state=hover:enemy_4 owner=enemy_5 offset=<0.0,378.5> dist=299.3 nearest_other=player stage=obstacle_edge blocker=intent_block:enemy_2
FEL44 BLOCK board=ember_hoarder state=hover:enemy_5 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=ember_hoarder state=hover:enemy_5 owner=enemy_2 offset=<0.0,335.8> dist=257.3 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=ember_hoarder state=hover:enemy_5 owner=enemy_3 offset=<0.0,398.8> dist=320.3 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_3
FEL44 BLOCK board=ember_hoarder state=hover:enemy_5 owner=enemy_4 offset=<0.0,18.0> dist=0.0 nearest_other=enemy_5 stage=y_step blocker=intent_chip:enemy_5
FEL44 BLOCK board=ember_hoarder state=hover:enemy_5 owner=enemy_5 offset=<0.0,378.5> dist=299.3 nearest_other=player stage=obstacle_edge blocker=intent_block:enemy_2
FEL44 SUMMARY board=ember_hoarder blocks=30 far=18 ambiguous=12 worst=<enemy_3,320.3>
FEL44 BLOCK board=dragon state=rest owner=enemy_2 offset=<0.0,-181.0> dist=44.5 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon state=rest owner=enemy_1 offset=<0.0,-91.7> dist=19.0 nearest_other=enemy_2 stage=clearance_finish blocker=intent_block:enemy_2
FEL44 BLOCK board=dragon state=hover:enemy_2 owner=enemy_2 offset=<0.0,-181.0> dist=44.5 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon state=hover:enemy_2 owner=enemy_1 offset=<0.0,-91.7> dist=19.0 nearest_other=enemy_2 stage=clearance_finish blocker=intent_block:enemy_2
FEL44 BLOCK board=dragon state=hover:enemy_1 owner=enemy_2 offset=<0.0,-181.0> dist=44.5 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon state=hover:enemy_1 owner=enemy_1 offset=<0.0,-91.7> dist=19.0 nearest_other=enemy_2 stage=clearance_finish blocker=intent_block:enemy_2
FEL44 SUMMARY board=dragon blocks=6 far=0 ambiguous=0 worst=<enemy_2,44.5>
FEL44 BLOCK board=guardian state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=guardian state=rest owner=enemy_1 offset=<0.0,139.4> dist=10.8 nearest_other=enemy_2 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=guardian state=rest owner=enemy_3 offset=<0.0,18.0> dist=0.0 nearest_other=enemy_1 stage=y_step blocker=unit_body:enemy_1
FEL44 BLOCK board=guardian state=hover:enemy_2 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=guardian state=hover:enemy_2 owner=enemy_1 offset=<0.0,139.4> dist=10.8 nearest_other=enemy_2 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=guardian state=hover:enemy_2 owner=enemy_3 offset=<0.0,18.0> dist=0.0 nearest_other=enemy_1 stage=y_step blocker=unit_body:enemy_1
FEL44 BLOCK board=guardian state=hover:enemy_1 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=guardian state=hover:enemy_1 owner=enemy_1 offset=<0.0,139.4> dist=10.8 nearest_other=enemy_2 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=guardian state=hover:enemy_1 owner=enemy_3 offset=<0.0,18.0> dist=0.0 nearest_other=enemy_1 stage=y_step blocker=unit_body:enemy_1
FEL44 BLOCK board=guardian state=hover:enemy_3 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=guardian state=hover:enemy_3 owner=enemy_1 offset=<0.0,139.4> dist=10.8 nearest_other=enemy_2 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=guardian state=hover:enemy_3 owner=enemy_3 offset=<0.0,18.0> dist=0.0 nearest_other=enemy_1 stage=y_step blocker=unit_body:enemy_1
FEL44 SUMMARY board=guardian blocks=12 far=0 ambiguous=0 worst=<enemy_1,10.8>
FEL44 BLOCK board=combat state=rest owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=combat state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=combat state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=combat state=hover:enemy_3 owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=combat state=hover:enemy_3 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=combat state=hover:enemy_3 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=combat state=hover:enemy_2 owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=combat state=hover:enemy_2 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=combat state=hover:enemy_2 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=combat state=hover:enemy_1 owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=combat state=hover:enemy_1 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=combat state=hover:enemy_1 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 SUMMARY board=combat blocks=12 far=0 ambiguous=0 worst=<enemy_3,0.0>
FEL44 BLOCK board=guided_tutorial state=rest owner=enemy_7102 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_7101 stage=home blocker=-
FEL44 BLOCK board=guided_tutorial state=rest owner=enemy_7101 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_7102 stage=home blocker=-
FEL44 BLOCK board=guided_tutorial state=hover:enemy_7102 owner=enemy_7102 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_7101 stage=home blocker=-
FEL44 BLOCK board=guided_tutorial state=hover:enemy_7102 owner=enemy_7101 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_7102 stage=home blocker=-
FEL44 BLOCK board=guided_tutorial state=hover:enemy_7101 owner=enemy_7102 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_7101 stage=home blocker=-
FEL44 BLOCK board=guided_tutorial state=hover:enemy_7101 owner=enemy_7101 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_7102 stage=home blocker=-
FEL44 SUMMARY board=guided_tutorial blocks=6 far=0 ambiguous=0 worst=<enemy_7102,0.0>
FEL44 BLOCK board=boss state=rest owner=enemy_2 offset=<240.0,-72.0> dist=231.4 nearest_other=enemy_1 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=boss state=rest owner=enemy_1 offset=<0.0,123.7> dist=0.0 nearest_other=enemy_3 stage=obstacle_edge blocker=intent_block:enemy_2
FEL44 BLOCK board=boss state=rest owner=enemy_3 offset=<0.0,44.2> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=boss state=hover:enemy_2 owner=enemy_2 offset=<240.0,-72.0> dist=231.4 nearest_other=enemy_1 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=boss state=hover:enemy_2 owner=enemy_1 offset=<0.0,123.7> dist=0.0 nearest_other=enemy_3 stage=obstacle_edge blocker=intent_block:enemy_2
FEL44 BLOCK board=boss state=hover:enemy_2 owner=enemy_3 offset=<0.0,44.2> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=boss state=hover:enemy_1 owner=enemy_2 offset=<240.0,-72.0> dist=231.4 nearest_other=enemy_1 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=boss state=hover:enemy_1 owner=enemy_1 offset=<0.0,123.7> dist=0.0 nearest_other=enemy_3 stage=obstacle_edge blocker=intent_block:enemy_2
FEL44 BLOCK board=boss state=hover:enemy_1 owner=enemy_3 offset=<0.0,44.2> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=boss state=hover:enemy_3 owner=enemy_2 offset=<240.0,-72.0> dist=231.4 nearest_other=enemy_1 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=boss state=hover:enemy_3 owner=enemy_1 offset=<0.0,123.7> dist=0.0 nearest_other=enemy_3 stage=obstacle_edge blocker=intent_block:enemy_2
FEL44 BLOCK board=boss state=hover:enemy_3 owner=enemy_3 offset=<0.0,44.2> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 SUMMARY board=boss blocks=12 far=4 ambiguous=4 worst=<enemy_2,231.4>
FEL44 BLOCK board=dragon_tharokh state=rest owner=enemy_2 offset=<-120.0,54.0> dist=8.7 nearest_other=player stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_tharokh state=rest owner=enemy_1 offset=<0.0,0.0> dist=6.9 nearest_other=enemy_3 stage=home blocker=-
FEL44 BLOCK board=dragon_tharokh state=rest owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=dragon_tharokh state=hover:enemy_2 owner=enemy_2 offset=<-120.0,54.0> dist=8.7 nearest_other=player stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_tharokh state=hover:enemy_2 owner=enemy_1 offset=<0.0,0.0> dist=6.9 nearest_other=enemy_3 stage=home blocker=-
FEL44 BLOCK board=dragon_tharokh state=hover:enemy_2 owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=dragon_tharokh state=hover:enemy_1 owner=enemy_2 offset=<-120.0,54.0> dist=8.7 nearest_other=player stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_tharokh state=hover:enemy_1 owner=enemy_1 offset=<0.0,0.0> dist=6.9 nearest_other=enemy_3 stage=home blocker=-
FEL44 BLOCK board=dragon_tharokh state=hover:enemy_1 owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=dragon_tharokh state=hover:enemy_3 owner=enemy_2 offset=<-120.0,54.0> dist=8.7 nearest_other=player stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_tharokh state=hover:enemy_3 owner=enemy_1 offset=<0.0,0.0> dist=6.9 nearest_other=enemy_3 stage=home blocker=-
FEL44 BLOCK board=dragon_tharokh state=hover:enemy_3 owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 SUMMARY board=dragon_tharokh blocks=12 far=0 ambiguous=4 worst=<enemy_2,8.7>
FEL44 BLOCK board=dragon_vyraketh state=rest owner=enemy_2 offset=<0.0,-181.0> dist=44.5 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_vyraketh state=rest owner=enemy_1 offset=<0.0,-91.7> dist=19.0 nearest_other=enemy_2 stage=clearance_finish blocker=intent_block:enemy_2
FEL44 BLOCK board=dragon_vyraketh state=hover:enemy_2 owner=enemy_2 offset=<0.0,-181.0> dist=44.5 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_vyraketh state=hover:enemy_2 owner=enemy_1 offset=<0.0,-91.7> dist=19.0 nearest_other=enemy_2 stage=clearance_finish blocker=intent_block:enemy_2
FEL44 BLOCK board=dragon_vyraketh state=hover:enemy_1 owner=enemy_2 offset=<0.0,-181.0> dist=44.5 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_vyraketh state=hover:enemy_1 owner=enemy_1 offset=<0.0,-91.7> dist=19.0 nearest_other=enemy_2 stage=clearance_finish blocker=intent_block:enemy_2
FEL44 SUMMARY board=dragon_vyraketh blocks=6 far=0 ambiguous=0 worst=<enemy_2,44.5>
FEL44 BLOCK board=dragon_vaeloryx state=rest owner=enemy_2 offset=<0.0,173.0> dist=89.9 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_vaeloryx state=rest owner=enemy_1 offset=<0.0,0.0> dist=1.1 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=dragon_vaeloryx state=hover:enemy_2 owner=enemy_2 offset=<0.0,173.0> dist=89.9 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_vaeloryx state=hover:enemy_2 owner=enemy_1 offset=<0.0,0.0> dist=1.1 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=dragon_vaeloryx state=hover:enemy_1 owner=enemy_2 offset=<0.0,173.0> dist=89.9 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_vaeloryx state=hover:enemy_1 owner=enemy_1 offset=<0.0,0.0> dist=1.1 nearest_other=enemy_2 stage=home blocker=-
FEL44 SUMMARY board=dragon_vaeloryx blocks=6 far=3 ambiguous=3 worst=<enemy_2,89.9>
FEL44 BLOCK board=dragon_iskaldra state=rest owner=enemy_2 offset=<240.0,0.0> dist=231.5 nearest_other=enemy_1 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_iskaldra state=rest owner=enemy_1 offset=<0.0,215.3> dist=8.6 nearest_other=enemy_3 stage=obstacle_edge blocker=intent_block:enemy_2
FEL44 BLOCK board=dragon_iskaldra state=rest owner=enemy_3 offset=<-240.0,0.0> dist=0.0 nearest_other=enemy_1 stage=boss_x_shift blocker=intent_block:enemy_1
FEL44 BLOCK board=dragon_iskaldra state=hover:enemy_2 owner=enemy_2 offset=<240.0,0.0> dist=231.5 nearest_other=enemy_1 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_iskaldra state=hover:enemy_2 owner=enemy_1 offset=<0.0,215.3> dist=8.6 nearest_other=enemy_3 stage=obstacle_edge blocker=intent_block:enemy_2
FEL44 BLOCK board=dragon_iskaldra state=hover:enemy_2 owner=enemy_3 offset=<-240.0,0.0> dist=0.0 nearest_other=enemy_1 stage=boss_x_shift blocker=intent_block:enemy_1
FEL44 BLOCK board=dragon_iskaldra state=hover:enemy_1 owner=enemy_2 offset=<240.0,0.0> dist=231.5 nearest_other=enemy_1 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_iskaldra state=hover:enemy_1 owner=enemy_1 offset=<0.0,215.3> dist=8.6 nearest_other=enemy_3 stage=obstacle_edge blocker=intent_block:enemy_2
FEL44 BLOCK board=dragon_iskaldra state=hover:enemy_1 owner=enemy_3 offset=<-240.0,0.0> dist=0.0 nearest_other=enemy_1 stage=boss_x_shift blocker=intent_block:enemy_1
FEL44 BLOCK board=dragon_iskaldra state=hover:enemy_3 owner=enemy_2 offset=<240.0,0.0> dist=231.5 nearest_other=enemy_1 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_iskaldra state=hover:enemy_3 owner=enemy_1 offset=<0.0,215.3> dist=8.6 nearest_other=enemy_3 stage=obstacle_edge blocker=intent_block:enemy_2
FEL44 BLOCK board=dragon_iskaldra state=hover:enemy_3 owner=enemy_3 offset=<-240.0,0.0> dist=0.0 nearest_other=enemy_1 stage=boss_x_shift blocker=intent_block:enemy_1
FEL44 SUMMARY board=dragon_iskaldra blocks=12 far=4 ambiguous=4 worst=<enemy_2,231.5>
FEL44 BLOCK board=dragon_zekarion state=rest owner=enemy_2 offset=<240.0,-72.0> dist=231.4 nearest_other=enemy_1 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_zekarion state=rest owner=enemy_1 offset=<0.0,123.7> dist=0.0 nearest_other=enemy_3 stage=obstacle_edge blocker=intent_block:enemy_2
FEL44 BLOCK board=dragon_zekarion state=rest owner=enemy_3 offset=<0.0,44.2> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_zekarion state=hover:enemy_2 owner=enemy_2 offset=<240.0,-72.0> dist=231.4 nearest_other=enemy_1 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_zekarion state=hover:enemy_2 owner=enemy_1 offset=<0.0,123.7> dist=0.0 nearest_other=enemy_3 stage=obstacle_edge blocker=intent_block:enemy_2
FEL44 BLOCK board=dragon_zekarion state=hover:enemy_2 owner=enemy_3 offset=<0.0,44.2> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_zekarion state=hover:enemy_1 owner=enemy_2 offset=<240.0,-72.0> dist=231.4 nearest_other=enemy_1 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_zekarion state=hover:enemy_1 owner=enemy_1 offset=<0.0,123.7> dist=0.0 nearest_other=enemy_3 stage=obstacle_edge blocker=intent_block:enemy_2
FEL44 BLOCK board=dragon_zekarion state=hover:enemy_1 owner=enemy_3 offset=<0.0,44.2> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_zekarion state=hover:enemy_3 owner=enemy_2 offset=<240.0,-72.0> dist=231.4 nearest_other=enemy_1 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_zekarion state=hover:enemy_3 owner=enemy_1 offset=<0.0,123.7> dist=0.0 nearest_other=enemy_3 stage=obstacle_edge blocker=intent_block:enemy_2
FEL44 BLOCK board=dragon_zekarion state=hover:enemy_3 owner=enemy_3 offset=<0.0,44.2> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 SUMMARY board=dragon_zekarion blocks=12 far=4 ambiguous=4 worst=<enemy_2,231.4>
FEL44 BLOCK board=dragon_noctyrax state=rest owner=enemy_2 offset=<120.0,310.7> dist=235.5 nearest_other=enemy_3 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_noctyrax state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 BLOCK board=dragon_noctyrax state=rest owner=enemy_3 offset=<240.0,11.8> dist=233.3 nearest_other=enemy_1 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_noctyrax state=hover:enemy_2 owner=enemy_2 offset=<120.0,310.7> dist=235.5 nearest_other=enemy_3 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_noctyrax state=hover:enemy_2 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 BLOCK board=dragon_noctyrax state=hover:enemy_2 owner=enemy_3 offset=<240.0,11.8> dist=233.3 nearest_other=enemy_1 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_noctyrax state=hover:enemy_1 owner=enemy_2 offset=<120.0,310.7> dist=235.5 nearest_other=enemy_3 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_noctyrax state=hover:enemy_1 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 BLOCK board=dragon_noctyrax state=hover:enemy_1 owner=enemy_3 offset=<240.0,11.8> dist=233.3 nearest_other=enemy_1 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_noctyrax state=hover:enemy_3 owner=enemy_2 offset=<120.0,310.7> dist=235.5 nearest_other=enemy_3 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 BLOCK board=dragon_noctyrax state=hover:enemy_3 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 BLOCK board=dragon_noctyrax state=hover:enemy_3 owner=enemy_3 offset=<240.0,11.8> dist=233.3 nearest_other=enemy_1 stage=boss_x_shift blocker=unit_body:enemy_1
FEL44 SUMMARY board=dragon_noctyrax blocks=12 far=8 ambiguous=8 worst=<enemy_2,235.5>
FEL44 BLOCK board=guardian_ashen_reaver state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=guardian_ashen_reaver state=rest owner=enemy_1 offset=<0.0,139.4> dist=10.8 nearest_other=enemy_2 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=guardian_ashen_reaver state=rest owner=enemy_3 offset=<0.0,18.0> dist=0.0 nearest_other=enemy_1 stage=y_step blocker=unit_body:enemy_1
FEL44 BLOCK board=guardian_ashen_reaver state=hover:enemy_2 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=guardian_ashen_reaver state=hover:enemy_2 owner=enemy_1 offset=<0.0,139.4> dist=10.8 nearest_other=enemy_2 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=guardian_ashen_reaver state=hover:enemy_2 owner=enemy_3 offset=<0.0,18.0> dist=0.0 nearest_other=enemy_1 stage=y_step blocker=unit_body:enemy_1
FEL44 BLOCK board=guardian_ashen_reaver state=hover:enemy_1 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=guardian_ashen_reaver state=hover:enemy_1 owner=enemy_1 offset=<0.0,139.4> dist=10.8 nearest_other=enemy_2 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=guardian_ashen_reaver state=hover:enemy_1 owner=enemy_3 offset=<0.0,18.0> dist=0.0 nearest_other=enemy_1 stage=y_step blocker=unit_body:enemy_1
FEL44 BLOCK board=guardian_ashen_reaver state=hover:enemy_3 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=guardian_ashen_reaver state=hover:enemy_3 owner=enemy_1 offset=<0.0,139.4> dist=10.8 nearest_other=enemy_2 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=guardian_ashen_reaver state=hover:enemy_3 owner=enemy_3 offset=<0.0,18.0> dist=0.0 nearest_other=enemy_1 stage=y_step blocker=unit_body:enemy_1
FEL44 SUMMARY board=guardian_ashen_reaver blocks=12 far=0 ambiguous=0 worst=<enemy_1,10.8>
FEL44 BLOCK board=guardian_last_lamplighter state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=guardian_last_lamplighter state=hover:enemy_2 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 SUMMARY board=guardian_last_lamplighter blocks=2 far=0 ambiguous=0 worst=<enemy_2,0.0>
FEL44 BLOCK board=four_enemies state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=four_enemies state=rest owner=enemy_1 offset=<0.0,159.2> dist=88.1 nearest_other=enemy_3 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=four_enemies state=rest owner=enemy_4 offset=<0.0,-282.4> dist=135.3 nearest_other=player stage=obstacle_edge blocker=unit_body:enemy_3
FEL44 BLOCK board=four_enemies state=rest owner=enemy_3 offset=<0.0,270.3> dist=163.3 nearest_other=enemy_4 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_3
FEL44 BLOCK board=four_enemies state=hover:enemy_2 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=four_enemies state=hover:enemy_2 owner=enemy_1 offset=<0.0,159.2> dist=88.1 nearest_other=enemy_3 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=four_enemies state=hover:enemy_2 owner=enemy_4 offset=<0.0,-282.4> dist=135.3 nearest_other=player stage=obstacle_edge blocker=unit_body:enemy_3
FEL44 BLOCK board=four_enemies state=hover:enemy_2 owner=enemy_3 offset=<0.0,270.3> dist=163.3 nearest_other=enemy_4 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_3
FEL44 BLOCK board=four_enemies state=hover:enemy_1 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=four_enemies state=hover:enemy_1 owner=enemy_1 offset=<0.0,159.2> dist=88.1 nearest_other=enemy_3 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=four_enemies state=hover:enemy_1 owner=enemy_4 offset=<0.0,-282.4> dist=135.3 nearest_other=player stage=obstacle_edge blocker=unit_body:enemy_3
FEL44 BLOCK board=four_enemies state=hover:enemy_1 owner=enemy_3 offset=<0.0,270.3> dist=163.3 nearest_other=enemy_4 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_3
FEL44 BLOCK board=four_enemies state=hover:enemy_4 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=four_enemies state=hover:enemy_4 owner=enemy_1 offset=<0.0,159.2> dist=88.1 nearest_other=enemy_3 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=four_enemies state=hover:enemy_4 owner=enemy_4 offset=<0.0,-282.4> dist=135.3 nearest_other=player stage=obstacle_edge blocker=unit_body:enemy_3
FEL44 BLOCK board=four_enemies state=hover:enemy_4 owner=enemy_3 offset=<0.0,270.3> dist=163.3 nearest_other=enemy_4 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_3
FEL44 BLOCK board=four_enemies state=hover:enemy_3 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=four_enemies state=hover:enemy_3 owner=enemy_1 offset=<0.0,159.2> dist=88.1 nearest_other=enemy_3 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=four_enemies state=hover:enemy_3 owner=enemy_4 offset=<0.0,-282.4> dist=135.3 nearest_other=player stage=obstacle_edge blocker=unit_body:enemy_3
FEL44 BLOCK board=four_enemies state=hover:enemy_3 owner=enemy_3 offset=<0.0,270.3> dist=163.3 nearest_other=enemy_4 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_3
FEL44 SUMMARY board=four_enemies blocks=20 far=15 ambiguous=10 worst=<enemy_3,163.3>
FEL44 BLOCK board=combat_enemy_turn state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=combat_enemy_turn state=rest owner=enemy_1 offset=<0.0,159.2> dist=88.1 nearest_other=enemy_3 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=combat_enemy_turn state=rest owner=enemy_4 offset=<0.0,-282.4> dist=135.3 nearest_other=player stage=obstacle_edge blocker=unit_body:enemy_3
FEL44 BLOCK board=combat_enemy_turn state=rest owner=enemy_3 offset=<0.0,270.3> dist=163.3 nearest_other=enemy_4 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_3
FEL44 SUMMARY board=combat_enemy_turn blocks=4 far=3 ambiguous=2 worst=<enemy_3,163.3>
FEL44 BLOCK board=combat_push_collision state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=combat_push_collision state=hover:enemy_1 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 SUMMARY board=combat_push_collision blocks=2 far=0 ambiguous=0 worst=<enemy_1,0.0>
FEL44 BLOCK board=character_gear_hover state=rest owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=character_gear_hover state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=character_gear_hover state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=character_gear_hover state=hover:enemy_3 owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=character_gear_hover state=hover:enemy_3 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=character_gear_hover state=hover:enemy_3 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=character_gear_hover state=hover:enemy_2 owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=character_gear_hover state=hover:enemy_2 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=character_gear_hover state=hover:enemy_2 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=character_gear_hover state=hover:enemy_1 owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=character_gear_hover state=hover:enemy_1 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=character_gear_hover state=hover:enemy_1 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 SUMMARY board=character_gear_hover blocks=12 far=0 ambiguous=0 worst=<enemy_3,0.0>
FEL44 BLOCK board=reach_exit_fel42_seed state=rest owner=enemy_3 offset=<0.0,-106.6> dist=0.0 nearest_other=enemy_4 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_4
FEL44 BLOCK board=reach_exit_fel42_seed state=rest owner=enemy_4 offset=<0.0,181.3> dist=90.4 nearest_other=enemy_5 stage=obstacle_edge blocker=intent_chip:enemy_1
FEL44 BLOCK board=reach_exit_fel42_seed state=rest owner=enemy_5 offset=<0.0,245.2> dist=154.3 nearest_other=enemy_1 stage=obstacle_edge blocker=intent_block:enemy_4
FEL44 BLOCK board=reach_exit_fel42_seed state=rest owner=enemy_2 offset=<0.0,82.4> dist=0.0 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_body:enemy_5
FEL44 BLOCK board=reach_exit_fel42_seed state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_5 stage=home blocker=-
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_3 owner=enemy_3 offset=<0.0,-106.6> dist=0.0 nearest_other=enemy_4 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_4
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_3 owner=enemy_4 offset=<0.0,181.3> dist=90.4 nearest_other=enemy_5 stage=obstacle_edge blocker=intent_chip:enemy_1
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_3 owner=enemy_5 offset=<0.0,245.2> dist=154.3 nearest_other=enemy_1 stage=obstacle_edge blocker=intent_block:enemy_4
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_3 owner=enemy_2 offset=<0.0,82.4> dist=0.0 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_body:enemy_5
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_3 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_5 stage=home blocker=-
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_4 owner=enemy_3 offset=<0.0,-106.6> dist=0.0 nearest_other=enemy_4 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_4
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_4 owner=enemy_4 offset=<0.0,181.3> dist=90.4 nearest_other=enemy_5 stage=obstacle_edge blocker=intent_chip:enemy_1
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_4 owner=enemy_5 offset=<0.0,245.2> dist=154.3 nearest_other=enemy_1 stage=obstacle_edge blocker=intent_block:enemy_4
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_4 owner=enemy_2 offset=<0.0,82.4> dist=0.0 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_body:enemy_5
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_4 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_5 stage=home blocker=-
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_5 owner=enemy_3 offset=<0.0,-106.6> dist=0.0 nearest_other=enemy_4 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_4
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_5 owner=enemy_4 offset=<0.0,181.3> dist=90.4 nearest_other=enemy_5 stage=obstacle_edge blocker=intent_chip:enemy_1
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_5 owner=enemy_5 offset=<0.0,245.2> dist=154.3 nearest_other=enemy_1 stage=obstacle_edge blocker=intent_block:enemy_4
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_5 owner=enemy_2 offset=<0.0,82.4> dist=0.0 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_body:enemy_5
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_5 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_5 stage=home blocker=-
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_2 owner=enemy_3 offset=<0.0,-106.6> dist=0.0 nearest_other=enemy_4 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_4
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_2 owner=enemy_4 offset=<0.0,181.3> dist=90.4 nearest_other=enemy_5 stage=obstacle_edge blocker=intent_chip:enemy_1
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_2 owner=enemy_5 offset=<0.0,245.2> dist=154.3 nearest_other=enemy_1 stage=obstacle_edge blocker=intent_block:enemy_4
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_2 owner=enemy_2 offset=<0.0,82.4> dist=0.0 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_body:enemy_5
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_2 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_5 stage=home blocker=-
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_1 owner=enemy_3 offset=<0.0,-106.6> dist=0.0 nearest_other=enemy_4 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_4
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_1 owner=enemy_4 offset=<0.0,181.3> dist=90.4 nearest_other=enemy_5 stage=obstacle_edge blocker=intent_chip:enemy_1
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_1 owner=enemy_5 offset=<0.0,245.2> dist=154.3 nearest_other=enemy_1 stage=obstacle_edge blocker=intent_block:enemy_4
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_1 owner=enemy_2 offset=<0.0,82.4> dist=0.0 nearest_other=enemy_5 stage=obstacle_edge blocker=unit_body:enemy_5
FEL44 BLOCK board=reach_exit_fel42_seed state=hover:enemy_1 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_5 stage=home blocker=-
FEL44 SUMMARY board=reach_exit_fel42_seed blocks=30 far=12 ambiguous=12 worst=<enemy_5,154.3>
FEL44 BLOCK board=smoke_01_1_1_combat_started state=rest owner=enemy_3 offset=<0.0,-10.7> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_1
FEL44 BLOCK board=smoke_01_1_1_combat_started state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=smoke_01_1_1_combat_started state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 SUMMARY board=smoke_01_1_1_combat_started blocks=3 far=0 ambiguous=0 worst=<enemy_3,0.0>
FEL44 BLOCK board=smoke_02_1_1_hand_tooltip state=rest owner=enemy_3 offset=<0.0,-10.7> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_1
FEL44 BLOCK board=smoke_02_1_1_hand_tooltip state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=smoke_02_1_1_hand_tooltip state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 SUMMARY board=smoke_02_1_1_hand_tooltip blocks=3 far=0 ambiguous=0 worst=<enemy_3,0.0>
FEL44 BLOCK board=smoke_03_1_1_hand_tooltip state=rest owner=enemy_3 offset=<0.0,-10.7> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_1
FEL44 BLOCK board=smoke_03_1_1_hand_tooltip state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=smoke_03_1_1_hand_tooltip state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 SUMMARY board=smoke_03_1_1_hand_tooltip blocks=3 far=0 ambiguous=0 worst=<enemy_3,0.0>
FEL44 BLOCK board=smoke_04_1_1_hand_tooltip state=rest owner=enemy_3 offset=<0.0,-10.7> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_1
FEL44 BLOCK board=smoke_04_1_1_hand_tooltip state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=smoke_04_1_1_hand_tooltip state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 SUMMARY board=smoke_04_1_1_hand_tooltip blocks=3 far=0 ambiguous=0 worst=<enemy_3,0.0>
FEL44 BLOCK board=smoke_05_1_1_mouse_targeted_select_deselect state=rest owner=enemy_3 offset=<0.0,-10.7> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_1
FEL44 BLOCK board=smoke_05_1_1_mouse_targeted_select_deselect state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=smoke_05_1_1_mouse_targeted_select_deselect state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 SUMMARY board=smoke_05_1_1_mouse_targeted_select_deselect blocks=3 far=0 ambiguous=0 worst=<enemy_3,0.0>
FEL44 BLOCK board=smoke_06_1_1_mouse_targeted_select_deselect state=rest owner=enemy_3 offset=<0.0,-10.7> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_1
FEL44 BLOCK board=smoke_06_1_1_mouse_targeted_select_deselect state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=smoke_06_1_1_mouse_targeted_select_deselect state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 SUMMARY board=smoke_06_1_1_mouse_targeted_select_deselect blocks=3 far=0 ambiguous=0 worst=<enemy_3,0.0>
FEL44 BLOCK board=smoke_07_1_1_mouse_targeted_select_deselect state=rest owner=enemy_3 offset=<0.0,-10.7> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_1
FEL44 BLOCK board=smoke_07_1_1_mouse_targeted_select_deselect state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=smoke_07_1_1_mouse_targeted_select_deselect state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 SUMMARY board=smoke_07_1_1_mouse_targeted_select_deselect blocks=3 far=0 ambiguous=0 worst=<enemy_3,0.0>
FEL44 BLOCK board=smoke_08_1_1_mouse_attack state=rest owner=enemy_3 offset=<0.0,-10.7> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_1
FEL44 BLOCK board=smoke_08_1_1_mouse_attack state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=smoke_08_1_1_mouse_attack state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 SUMMARY board=smoke_08_1_1_mouse_attack blocks=3 far=0 ambiguous=0 worst=<enemy_3,0.0>
FEL44 BLOCK board=smoke_09_1_1_mouse_movement_card state=rest owner=enemy_3 offset=<0.0,-10.7> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_1
FEL44 BLOCK board=smoke_09_1_1_mouse_movement_card state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=smoke_09_1_1_mouse_movement_card state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 SUMMARY board=smoke_09_1_1_mouse_movement_card blocks=3 far=0 ambiguous=0 worst=<enemy_3,0.0>
FEL44 BLOCK board=smoke_10_1_1_enemy_hover state=hover:enemy_1 owner=enemy_3 offset=<0.0,-10.7> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_1
FEL44 BLOCK board=smoke_10_1_1_enemy_hover state=hover:enemy_1 owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=smoke_10_1_1_enemy_hover state=hover:enemy_1 owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 SUMMARY board=smoke_10_1_1_enemy_hover blocks=3 far=0 ambiguous=0 worst=<enemy_3,0.0>
FEL44 BLOCK board=smoke_11_1_1_red_tile_hover state=rest owner=enemy_3 offset=<0.0,-10.7> dist=0.0 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_1
FEL44 BLOCK board=smoke_11_1_1_red_tile_hover state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=smoke_11_1_1_red_tile_hover state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 SUMMARY board=smoke_11_1_1_red_tile_hover blocks=3 far=0 ambiguous=0 worst=<enemy_3,0.0>
FEL44 BLOCK board=smoke_12_1_1_pass_enemy_phase state=rest owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=smoke_12_1_1_pass_enemy_phase state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=smoke_12_1_1_pass_enemy_phase state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 SUMMARY board=smoke_12_1_1_pass_enemy_phase blocks=3 far=0 ambiguous=0 worst=<enemy_3,0.0>
FEL44 BLOCK board=smoke_13_1_1_controller_select_deselect state=rest owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=smoke_13_1_1_controller_select_deselect state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=smoke_13_1_1_controller_select_deselect state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 SUMMARY board=smoke_13_1_1_controller_select_deselect blocks=3 far=0 ambiguous=0 worst=<enemy_3,0.0>
FEL44 BLOCK board=smoke_14_1_1_controller_play state=rest owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=smoke_14_1_1_controller_play state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=smoke_14_1_1_controller_play state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 SUMMARY board=smoke_14_1_1_controller_play blocks=3 far=0 ambiguous=0 worst=<enemy_3,0.0>
FEL44 BLOCK board=smoke_15_2_2_combat_started state=rest owner=enemy_3 offset=<0.0,0.0> dist=4.2 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=smoke_15_2_2_combat_started state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 BLOCK board=smoke_15_2_2_combat_started state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_3 stage=home blocker=-
FEL44 SUMMARY board=smoke_15_2_2_combat_started blocks=3 far=0 ambiguous=0 worst=<enemy_3,4.2>
FEL44 BLOCK board=smoke_16_m2_1_combat_started state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 BLOCK board=smoke_16_m2_1_combat_started state=rest owner=enemy_1 offset=<0.0,117.1> dist=0.0 nearest_other=enemy_2 stage=obstacle_edge blocker=unit_body:enemy_2
FEL44 BLOCK board=smoke_16_m2_1_combat_started state=rest owner=enemy_3 offset=<0.0,18.0> dist=0.0 nearest_other=enemy_1 stage=y_step blocker=unit_body:enemy_1
FEL44 SUMMARY board=smoke_16_m2_1_combat_started blocks=3 far=0 ambiguous=0 worst=<enemy_2,0.0>
FEL44 BLOCK board=smoke_17_m2_1_craghide_upheaval_playback state=rest owner=enemy_2 offset=<0.0,-181.7> dist=41.0 nearest_other=player stage=obstacle_edge blocker=hero_group:player
FEL44 BLOCK board=smoke_17_m2_1_craghide_upheaval_playback state=rest owner=enemy_1 offset=<0.0,-168.1> dist=74.0 nearest_other=player stage=clearance_finish blocker=hero_group:player
FEL44 SUMMARY board=smoke_17_m2_1_craghide_upheaval_playback blocks=2 far=0 ambiguous=1 worst=<enemy_1,74.0>
FEL44 BLOCK board=smoke_18_3_0_combat_started state=rest owner=enemy_1 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=smoke_18_3_0_combat_started state=rest owner=enemy_2 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 SUMMARY board=smoke_18_3_0_combat_started blocks=2 far=0 ambiguous=0 worst=<enemy_1,0.0>
FEL44 BLOCK board=smoke_19_4_0_combat_started state=rest owner=enemy_2 offset=<0.0,-151.2> dist=58.2 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=smoke_19_4_0_combat_started state=rest owner=enemy_1 offset=<0.0,0.0> dist=6.9 nearest_other=enemy_3 stage=home blocker=intent_block:enemy_2
FEL44 BLOCK board=smoke_19_4_0_combat_started state=rest owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_1 stage=home blocker=-
FEL44 SUMMARY board=smoke_19_4_0_combat_started blocks=3 far=0 ambiguous=1 worst=<enemy_2,58.2>
FEL44 BLOCK board=smoke_20_4_0_tharokh_opening_turn state=rest owner=enemy_2 offset=<0.0,154.8> dist=109.3 nearest_other=enemy_1 stage=obstacle_edge blocker=unit_body:enemy_1
FEL44 BLOCK board=smoke_20_4_0_tharokh_opening_turn state=rest owner=enemy_1 offset=<0.0,-92.8> dist=21.3 nearest_other=player stage=obstacle_edge blocker=unit_bar_or_plate:enemy_3
FEL44 BLOCK board=smoke_20_4_0_tharokh_opening_turn state=rest owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=player stage=home blocker=-
FEL44 SUMMARY board=smoke_20_4_0_tharokh_opening_turn blocks=3 far=1 ambiguous=2 worst=<enemy_2,109.3>
FEL44 BLOCK board=smoke_21_4_0_tharokh_opening_turn state=rest owner=enemy_2 offset=<0.0,122.5> dist=77.2 nearest_other=enemy_3 stage=obstacle_edge blocker=unit_bar_or_plate:enemy_3
FEL44 BLOCK board=smoke_21_4_0_tharokh_opening_turn state=rest owner=enemy_3 offset=<0.0,0.0> dist=0.0 nearest_other=enemy_2 stage=home blocker=-
FEL44 BLOCK board=smoke_21_4_0_tharokh_opening_turn state=rest owner=enemy_1 offset=<59.0,-149.4> dist=65.9 nearest_other=enemy_2 stage=clearance_finish blocker=boss_bar:overlay
FEL44 SUMMARY board=smoke_21_4_0_tharokh_opening_turn blocks=3 far=0 ambiguous=2 worst=<enemy_2,77.2>
```

## Proof for the design owner

Run the following on a Mac with a window server. The command validates the 1920×1080 cel frames at 100% UI scale and saves each unannotated crop at source-pixel resolution. Each crop includes the owner, its intent block and surrounding context.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-44 && python3 tools/fel44/census.py crops --census /private/tmp/labyrinth_codex/fel44-proof/census.json --output /private/tmp/labyrinth_codex/fel44-proof/native-crops
```

## Chosen defaults

- Crop margins are 32 px, clipped to the frame. Replay accepts a 4 px difference per rectangle component. Idle pointer parking is at (960, 78).
- The census uses three headless fixture workers, a 60-second fixture/probe watchdog and the smoke runner's 420-second, 120 fps defaults.
- The two-shoulder search breaks equal-distance ties toward the right shoulder, then uses the existing edge-order comparator. If a candidate cannot clear, it keeps the current solver's result.

No player-facing design values or TODO_DESIGN placeholders were introduced.
