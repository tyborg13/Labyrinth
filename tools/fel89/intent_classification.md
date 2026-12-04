# fel-89a intent travel classifications

The table covers every distinct intent ID in `data/enemies.json`. The nine mockup rows take precedence over the data. On the other rows, the recorded actions distinguish delivery from any setup step. For example, a ranged action fires from its firing position, while a path followed by a close strike uses a ground arrow. Surrounding patterns retain the caster as their anchor after a setup step.

A design placeholder leaves a group without a connector until the owner assigns a kind. The existing threat paint still uses its original coverage.

| Intent ID | Kind | Deciding data |
| --- | --- | --- |
| `needle` | `shot` | Approved mockup override. `move_toward` · `range=2`, `ranged` · `guardian_shape=line` · `range=3` |
| `broken_rhythm` | `shot` | Approved mockup override. `move_toward` · `range=2`, `melee` · `range=2` |
| `spark_dart` | `shot` | Approved mockup override. `move_toward` · `range=3`, `melee` · `range=1` |
| `connector` | `shot` | Approved mockup override. `move_toward` · `range=2`, `surface` · `guardian_shape=connector` · `range=4` |
| `executioners_fall` | `leap` | Approved mockup override. `move_toward` · `range=1`, `ranged` · `guardian_shape=line` · `range=4` |
| `crushing_rush` | `charge` | Approved mockup override. `move_toward` · `range=3`, `melee` · `range=1` |
| `bite` | `melee` | Approved mockup override. `ash_hound` `move_toward` · `range=3`, `melee` · `range=1`<br>`rime_whelp` `move_toward` · `range=3`, `melee` · `range=1`<br>`stoneback_mite` `move_toward` · `range=2`, `melee` · `range=1` |
| `rime_talon` | `melee` | Approved mockup override. `move_toward` · `range=3`, `melee` · `range=1` |
| `shatterstorm` | `self` | Approved mockup override. `move_toward` · `range=1`, `aoe` · `committed_shape=ring` · `range=1` |
| `dust_bolt` | `shot` | `ranged` · `range=3` |
| `siphon` | `shot` | `move_toward` · `range=1`, `ranged` · `range=2`, `heal_self` |
| `pelt` | `shot` | `ranged` · `range=3` |
| `darting_pelt` | `shot` | `move_toward` · `range=1`, `ranged` · `range=2` |
| `chain_reel` | `shot` | `pull` · `range=3`<br>pull.range 3 moves the target. |
| `manacle_pin` | `shot` | `ranged` · `range=3` |
| `spore_mark` | `shot` | `ranged` · `range=3` |
| `spear_cast` | `shot` | `ranged` · `range=3` |
| `frost_pin` | `shot` | `ranged` · `range=3` |
| `faultline` | `shot` | `terrain_burst`, `ranged` · `range=4`<br>terrain_burst.radius and ranged.range both reach away. |
| `skyhook` | `shot` | `move_toward` · `range=2`, `ranged` · `range=4` |
| `crystal_mantle` | `shot` | `frost_armor`, `ranged` · `range=4` |
| `storm_claw` | `shot` | `move_toward` · `range=1`, `ranged` · `range=3` |
| `tempest_breath` | `shot` | `ranged` · `range=4` |
| `call_wisps` | `shot` | `ranged` · `range=4`, `summon_minions` |
| `veil_needle` | `shot` | `ranged` · `range=2` |
| `static_lash` | `shot` | `move_toward` · `range=1`, `ranged` · `range=2`, `surface` · `range=0` |
| `blinding_arc` | `shot` | `move_away` · `range=1`, `ranged` · `range=2` |
| `hookwind` | `shot` | `move_toward` · `range=1`, `ranged` · `guardian_shape=line` · `range=4` |
| `mourning_hook` | `shot` | `move_toward` · `range=2`, `ranged` · `guardian_shape=line` · `range=4` |
| `recover` | `shot` | `move_toward` · `range=2`, `ranged` · `range=3` |
| `staff_bolt` | `shot` | `move_toward` · `range=2`, `ranged` · `range=3` |
| `rime_bolt` | `shot` | `ranged` · `range=4` |
| `gust_bolt` | `shot` | `ranged` · `range=4` |
| `arc_bolt` | `shot` | `move_toward` · `range=2`, `ranged` · `range=3` |
| `echo` | `shot` | `ranged` · `range=4`, `retaliate` |
| `shade_bolt` | `shot` | `ranged` · `range=4` |
| `lash_of_thorns` | `shot` | `ranged` · `range=3` |
| `scatter_shot` | `shot` | `ranged` · `range=2` |
| `stonewake` | `shot` | `aoe` · `committed_shape=line` · `range=4`<br>committed_shape line, range 4. |
| `bedrock_breath` | `shot` | `aoe` · `committed_shape=line` · `range=4`<br>committed_shape line, range 4. |
| `kindle_ground` | `shot` | `cinder_marks` · `placement=band`, `ranged` · `range=4`<br>cinder_marks.placement band and ranged.range 4. |
| `cinderfall` | `shot` | `aoe` · `committed_shape=fan` · `range=3`<br>committed_shape fan, range 3. |
| `night_coil` | `shot` | `aoe` · `committed_shape=line` · `range=3`<br>committed_shape line, range 3. |
| `starless_breath` | `shot` | `aoe` · `committed_shape=fan` · `range=4`<br>committed_shape fan, range 4. |
| `skybreak` | `shot` | `lightning_strikes` · `placement=scatter`<br>lightning_strikes.placement scatter. |
| `raking_flame` | `shot` | `move_toward` · `range=1`, `surface` · `guardian_shape=broken_line` · `range=4`<br>surface.guardian_shape broken_line, range 4. |
| `lay_the_choir` | `shot` | `move_toward` · `range=2`, `surface` · `guardian_shape=connector` · `range=5`<br>surface.guardian_shape connector, range 5. |
| `groundsplit` | `shot` | `terrain_burst` · `range=2`<br>terrain_burst.range 2, anchored at the Outcrop. |
| `icefall` | `shot` | `icefall_mark` · `range=5`<br>icefall_mark.range 5. |
| `icefall_land` | `shot` | `icefall_land`<br>icefall_land uses the remote mark. |
| `discharge` | `shot` | `chain_discharge` · `first_range=4`, `reset_charge`<br>chain_discharge.first_range 4. |
| `thornwall` | `shot` | `upheaval_mark` · `pattern=line_between`<br>upheaval_mark.pattern line_between. |
| `lob_slag` | `shot` | `lob_mark` · `max_range=6`<br>lob_mark.max_range 6. |
| `slag_lands` | `shot` | `lob_land`<br>lob_land uses the remote mark. |
| `refraction` | `shot` | `aoe` · `range=0` · `pattern_line=4`<br>aoe.pattern_line 4, oriented toward the target. |
| `skitter_strike` | `charge` | `move_toward` · `range=2`, `melee` · `range=1` |
| `lunge` | `charge` | `move_toward` · `range=3`, `melee` · `range=1` |
| `dust_advance` | `charge` | `move_toward` · `range=3`, `melee` · `range=1` |
| `rush` | `charge` | `move_toward` · `range=3`, `melee` · `range=1` |
| `marching_blow` | `charge` | `move_toward` · `range=1`, `melee` · `range=1` |
| `smolder_slide` | `charge` | `move_toward` · `range=1`, `melee` · `range=1` |
| `spatter` | `charge` | `move_toward` · `range=2`, `melee` · `range=1` |
| `cudgel_press` | `charge` | `move_toward` · `range=1`, `melee` · `range=1` |
| `saw_jab` | `charge` | `move_toward` · `range=2`, `melee` · `range=1` |
| `glass_lunge` | `charge` | `move_toward` · `range=1`, `aoe` · `range=0`<br>move_toward and forward aoe.pattern. |
| `spear_advance` | `charge` | `move_toward` · `range=3`, `melee` · `range=1` |
| `worldspine_claw` | `charge` | `move_toward` · `range=2`, `aoe` · `committed_shape=crescent` · `range=1`<br>move_toward and adjacent committed_shape crescent. |
| `razor_dive` | `charge` | `move_toward` · `range=3`, `aoe` · `committed_shape=swept_path` · `range=1`<br>committed_shape swept_path. |
| `void_claw` | `charge` | `move_toward` · `range=2`, `melee` · `range=1` |
| `hooked_sweep` | `charge` | `move_toward` · `range=2`, `aoe` · `guardian_shape=sweep` · `range=2`<br>move_toward and close guardian_shape sweep. |
| `rime_trail` | `charge` | `move_toward` · `range=2`, `melee` · `range=1` |
| `harrowing_pounce` | `charge` | `move_toward` · `range=3`, `melee` · `range=1` |
| `frostbite` | `charge` | `move_toward` · `range=2`, `melee` · `range=1` |
| `razor_pinion` | `charge` | `move_toward` · `range=2`, `aoe` · `guardian_shape=sweep` · `range=2`<br>move_toward and close guardian_shape sweep. |
| `grave_dive` | `charge` | `move_toward` · `range=3`, `melee` · `range=1` |
| `last_procession` | `charge` | `move_toward` · `range=3`, `melee` · `range=1` |
| `circle` | `charge` | `ash_hound` `move_toward` · `range=3`, `melee` · `range=1`<br>`rime_whelp` `move_toward` · `range=2`, `melee` · `range=1`<br>`roc_fledgling` `move_toward` · `range=3`, `melee` · `range=1` |
| `peck` | `charge` | `move_toward` · `range=2`, `melee` · `range=1` |
| `brace` | `charge` | `stoneback_mite` `move_toward` · `range=2`, `block`, `melee` · `range=1`<br>`slag_mortar` `block`<br>Stoneback Mite has move_toward and melee. Mortar only blocks. |
| `grasp` | `charge` | `move_toward` · `range=3`, `melee` · `range=1` |
| `drift` | `charge` | `move_toward` · `range=2`, `melee` · `range=1` |
| `arc_jab` | `charge` | `move_toward` · `range=2`, `melee` · `range=1` |
| `slash` | `charge` | `move_toward` · `range=2`, `melee` · `range=1` |
| `gnaw` | `charge` | `move_toward` · `range=2`, `melee` · `range=1` |
| `scuttle` | `charge` | `move_toward` · `range=3`, `melee` · `range=1` |
| `dive` | `charge` | `move_toward` · `range=4`, `aoe` · `committed_shape=swept_path`<br>committed_shape swept_path. |
| `talon_rake` | `charge` | `move_toward` · `range=2`, `melee` · `range=1` |
| `closing_shade` | `charge` | `move_toward` · `range=2`, `melee` · `range=1` |
| `ambush` | `melee` | `melee` · `range=1`<br>melee.range 1 with no movement. |
| `fade` | `leap` | `veil_blink` · `range=4` · `destination=behind_hero`<br>veil_blink.destination behind_hero. |
| `burrow` | `leap` | `burrow` · `mark=hero_tile`<br>burrow.mark hero_tile, the subsequent emergence site. |
| `erupt` | `leap` | `erupt`<br>Resurfaces on the Burrow mark. |
| `cinder_bloom` | `self` | `aoe` · `range=0`<br>aoe.range 0, four surrounding offsets. |
| `crushing_step` | `self` | `move_toward` · `range=2`, `aoe` · `range=0`<br>aoe.range 0, four surrounding offsets. |
| `bile_burst` | `self` | `move_toward` · `range=1`, `aoe` · `range=0`<br>aoe.range 0, surrounding offsets. |
| `hollow_gale` | `self` | `aoe` · `committed_shape=ring` · `range=2`<br>committed_shape ring. |
| `eye_of_storm` | `self` | `move_away` · `range=3`, `aoe` · `committed_shape=ring` · `range=5`, `melee` · `range=1`<br>committed_shape ring, minimum_range 2. |
| `whiteout_lance` | `self` | `aoe` · `committed_shape=cross` · `range=3`<br>committed_shape cross, arms from all four sides. |
| `coil` | `TODO_DESIGN_kind_no_attack_area` | `move_toward` · `range=2`, `block`<br>move_toward, block. |
| `ward_chant` | `TODO_DESIGN_kind_no_attack_area` | `move_toward` · `range=1`, `block`<br>move_toward, block. |
| `retreat_step` | `TODO_DESIGN_kind_no_attack_area` | `move_away` · `range=2`, `block`<br>move_away, block. |
| `bulwark` | `TODO_DESIGN_kind_no_attack_area` | `guard_ally` · `target_mode=all_other_enemies`<br>guard_ally. |
| `slag_shell` | `TODO_DESIGN_kind_no_attack_area` | `block`<br>block. |
| `ooze_advance` | `TODO_DESIGN_kind_no_attack_area` | `move_toward` · `range=2`<br>move_toward only. |
| `hiss_back` | `TODO_DESIGN_kind_no_attack_area` | `move_away` · `range=1`, `block`<br>move_away, block. |
| `pustule_shell` | `TODO_DESIGN_kind_no_attack_area` | `stoneskin`<br>stoneskin. |
| `shale_advance` | `TODO_DESIGN_kind_no_attack_area` | `move_toward` · `range=2`<br>move_toward only. |
| `iron_guard` | `TODO_DESIGN_kind_no_attack_area` | `move_toward` · `range=2`, `block`<br>move_toward, block. |
| `triage_suture` | `TODO_DESIGN_kind_no_attack_area` | `move_toward` · `range=1`, `heal_ally` · `range=3`<br>move_toward, heal_ally. |
| `field_brace` | `TODO_DESIGN_kind_no_attack_area` | `move_toward` · `range=1`, `guard_ally` · `range=3`<br>move_toward, guard_ally. |
| `refract_guard` | `TODO_DESIGN_kind_no_attack_area` | `move_away` · `range=1`, `block`<br>move_away, block. |
| `shroudstep` | `TODO_DESIGN_kind_no_attack_area` | `move_away` · `range=2`<br>move_away only. |
| `peal` | `TODO_DESIGN_kind_no_attack_area` | `move_toward` · `range=1`<br>move_toward only. Peal is a battlefield beat. |
| `call_the_spark` | `TODO_DESIGN_kind_no_attack_area` | `summon_minions`<br>summon_minions. |
| `upheaval` | `TODO_DESIGN_kind_no_attack_area` | `move_toward` · `range=2`<br>move_toward only. Upheaval is a battlefield beat. |
| `snuff` | `TODO_DESIGN_kind_no_attack_area` | `last_lamplighter` `summon_minions`<br>`wick_shade` `move_toward` · `range=2`<br>summon_minions or move_toward with snuff_brazier. |
| `withdraw` | `TODO_DESIGN_kind_no_attack_area` | `move_away` · `range=2`, `block`<br>move_away, block. |
| `still_air` | `TODO_DESIGN_kind_no_attack_area` | `block`<br>block. |
| `kindle` | `TODO_DESIGN_kind_no_attack_area` | `ember_tick` `kindle`<br>`ember_hoarder` `kindle`<br>kindle. |
| `scurry` | `TODO_DESIGN_kind_no_attack_area` | `move_away` · `range=2`<br>move_away only. |
| `charge` | `TODO_DESIGN_kind_no_attack_area` | `gain_charge`<br>gain_charge. |
| `recede` | `TODO_DESIGN_kind_no_attack_area` | `move_away` · `range=2`<br>move_away only. |
| `root_mend` | `TODO_DESIGN_kind_no_attack_area` | `heal_ally` · `range=3`<br>heal_ally. |
| `crystal_guard` | `TODO_DESIGN_kind_no_attack_area` | `guard_ally` · `range=1`<br>guard_ally. |
| `advance` | `TODO_DESIGN_kind_no_attack_area` | `move_toward` · `range=2`<br>move_toward only. |
| `hover` | `TODO_DESIGN_kind_no_attack_area` | `move_away` · `range=2`, `block`<br>move_away, block. |
| `call_the_wind` | `TODO_DESIGN_kind_battlefield_effect` | `call_wind`<br>call_wind.direction applies board-wide. |
| `last_eclipse` | `TODO_DESIGN_kind_battlefield_effect` | `umbra_eclipse`, `summon_minions`<br>umbra_eclipse takes tiles from the lighting field. |
| `crownfire` | `TODO_DESIGN_kind_mixed_delivery` | `detonate_cinders`, `move_toward` · `range=2`, `melee` · `range=1`<br>detonate_cinders remotely, then move_toward and melee. |
| `cinder_maw` | `TODO_DESIGN_kind_mixed_delivery` | `move_toward` · `range=2`, `melee` · `range=1`, `cinder_marks` · `placement=band`<br>move_toward and melee, then remote cinder_marks. |

## Director decisions (2026-12-03)
- The 28 `TODO_DESIGN_kind_no_attack_area` rows and `call_the_wind` are `none`: no attack area, or a board-wide push with no single landing zone. No connector.
- `last_eclipse` is `shot`: it deals damage on remote eclipsed tiles, and the arc names the Shadow Dragon as the source.
- `crownfire` and `cinder_maw` are `shot`: their remote parts dominate, and every part gets its own arc.
- The coverage check now validates against `TRAVEL_KINDS` (five kinds plus `none`), so changing the `CONNECTOR_KINDS` dial never fails it.
