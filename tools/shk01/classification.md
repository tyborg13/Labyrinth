# Shock classification audit

The table covers the authored combat action types and the additional resolver paths reached by Shock. A hero card that contains an attack record is unplayable while Shocked. A target-dependent Swap checks its selected target. An enemy skips each attack record whole and resolves the other records in order. Holds keep their stored geometry until the next activation that can land them.

| Actor | Action | Classification and resolver evidence |
| --- | --- | --- |
| Hero and enemy | `melee`, `ranged`, `aoe` | Attack for ordinary records, including 0 printed damage such as Throwing Net. A status-only record such as Caltrops is legal and keeps its ground and Expose. `scripts/combat_engine.gd:12580`. |
| Hero and enemy | `push`, `pull` | Attack, including force without printed damage. These actions move a target and can cause Collision. `scripts/combat_engine.gd:1712`, `scripts/combat_engine.gd:6923`. |
| Hero and enemy | `detonate` | Attack. Both dispatch paths call the same damaging Burst. `scripts/combat_engine.gd:1726`, `scripts/combat_engine.gd:5036`, `scripts/combat_engine.gd:12615`. |
| Hero | `force_area` | Attack. The resolver selects units and applies forced movement. `scripts/maneuver_rules.gd:289`. |
| Hero | `burst_terrain` | Attack. The terrain destruction releases a damaging cross. `scripts/terrain_card_rules.gd:230`. |
| Hero | `discharge` | Attack. The network releases a damaging Burst. `scripts/surface_card_rules.gd:370`. |
| Hero | `meteor_marks` | Attack at placement and landing. The mark stores a damage packet and the later resolver hits its occupants. `scripts/surface_card_rules.gd:515`, `scripts/surface_card_rules.gd:538`. |
| Hero | `swap` | Attack for an enemy target. Swapping with a friendly Illusion is legal. The resolver moves the enemy or Illusion to the hero's departure tile. `scripts/maneuver_rules.gd:412`, `scripts/maneuver_rules.gd:444`. |
| Hero | `illusion_swap` | Non-attack. The only supported target is a friendly Illusion. The two exchange places and transfer Block when authored. `scripts/illusion_card_rules.gd:357`. |
| Hero | `move`, `blink` | Non-attack. Both move the hero and resolve ordinary arrival effects. `scripts/combat_engine.gd:1674`. |
| Hero | `block`, `stoneskin`, `draw`, `heal`, `card_play` | Non-attack. These give resources to the hero or draw cards. `scripts/combat_engine.gd:1730`. |
| Hero | `vision`, `illuminate`, `illusion` | Non-attack. These change sight, Light or the Illusion roster. `scripts/combat_engine.gd:1751`. |
| Hero | `quicken`, `next_attack`, `self_flag`, `mantle`, `convert_block_to_stoneskin` | Non-attack. These store modifiers or transform a hero defense. `scripts/combat_engine.gd:1774`, `scripts/maneuver_rules.gd:515`. |
| Hero | `cleanse` | Non-attack. Removing Shock clears the current restriction before later actions. `scripts/maneuver_rules.gd:493`. |
| Hero and enemy | `retaliate` | Non-attack. Gain stores a reaction. A future incoming hit owns the retaliation trigger. `scripts/retaliate_rules.gd:25`. |
| Hero | `stagger` | Non-attack as a standalone action. The resolver applies Time delay. A Stagger rider that requires a hit follows that hit. `scripts/combat_engine.gd:1796`, `scripts/surface_card_rules.gd:402`. |
| Hero | `surface_adjacent_enemies` | Non-attack. The loop only places ground. `scripts/surface_card_rules.gd:119`. |
| Hero and enemy | `surface` | Non-attack. Ordinary and guardian placement write ground. Occupant contact occurs at its own boundary. `scripts/combat_engine.gd:12158`, `scripts/guardian_combat_rules.gd:352`. |
| Hero and enemy | `consume_surface` | Authored forms are non-attacks. Hero cards remove ground for Stoneskin and enemy fuel only removes ground. A hero consume with a damage reward counts as an attack. `scripts/combat_engine.gd:5041`, `scripts/combat_engine.gd:12769`, `scripts/combat_engine.gd:12374`. |
| Hero | `all_enemies` | Attack when the base or target-dependent payload deals damage. A status-only selector such as Revealing Glare still applies its status. The resolver has separate damage and keyword paths. `scripts/surface_card_rules.gd:480`, `scripts/surface_card_rules.gd:402`. |
| Hero | `convert_surface` | A pure conversion is legal. Frost Circuit hits occupants, so the whole card is blocked. `scripts/surface_card_rules.gd:347`. |
| Hero | `outcrop` | Non-attack. The resolver places terrain on empty floor. A keg Bursts when a later event destroys it. `scripts/combat_engine.gd:3702`, `scripts/terrain_card_rules.gd:66`. |
| Hero | `destroy_illusion` | Shattered Reflection contains a damaging Burst, so the whole card is blocked. `scripts/illusion_card_rules.gd:388`. |
| Hero | `rite` | Non-attack. The card commits a persistent Rite. Subsequent independent triggers own their effects. `scripts/combat_engine.gd:1779`. |
| Enemy | `move_toward`, `move_away` | Non-attack. These follow the actor's path. The Snuff variant also extinguishes a brazier from its endpoint. `scripts/combat_engine.gd:5045`, `scripts/enemy_mechanics/snuff.gd:129`. |
| Enemy | `block`, `guard_ally`, `heal_ally`, `heal_self`, `stoneskin` | Non-attack. These modify a unit's defense or Health. `scripts/combat_engine.gd:5067`. |
| Enemy | `frost_armor` | Non-attack. The resolver gains Block or Crystal Mantle. `scripts/combat_engine.gd:7206`. |
| Enemy | `kindle` | Non-attack. The resolver stores a damage bonus for a later attack. `scripts/enemy_mechanics/kindle.gd:5`. |
| Enemy | `gain_charge` | Non-attack. The resolver adds Charge. `scripts/enemy_mechanics/capacitor.gd:116`. |
| Enemy | `veil_blink` | Non-attack. The Fade action moves the actor. Ambush uses its melee action to Blink and strike as one attack. `scripts/enemy_mechanics/stalker.gd:61`. |
| Enemy | `summon_minions` | Non-attack. Ordinary and guardian variants add units to the roster. `scripts/combat_engine.gd:6979`, `scripts/guardian_combat_rules.gd:352`. |
| Enemy | `raise_terrain` | Non-attack. A guardian raises terrain on empty floor. `scripts/guardian_combat_rules.gd:352`. |
| Enemy | `umbra_eclipse` | A damaging Eclipse record is skipped whole, including its Umbra change and legacy snuff. Last Eclipse’s separate summon still resolves. `scripts/combat_engine.gd:7275`. |
| Enemy | `terrain_burst` | Attack. The resolver consumes the relevant terrain and applies damage. `scripts/combat_engine.gd:7071`. |
| Enemy | `cinder_marks` | Attack setup. Creates the held hazards for the later damaging detonation. `scripts/combat_engine.gd:7154`. |
| Enemy | `detonate_cinders` | Attack. Resolves the held Cinder damage. `scripts/combat_engine.gd:7178`. |
| Enemy | `lightning_strikes` | Attack. The resolver hits units on its struck tiles. `scripts/combat_engine.gd:6973`. |
| Enemy | `chain_discharge` | Attack. Arc Lash applies the chain. `scripts/enemy_mechanics/capacitor.gd:116`. |
| Enemy | `reset_charge` | Support. The separate record sets Charge to 0 even when Shock skips the chain. `scripts/enemy_mechanics/capacitor.gd:116`. |
| Enemy | `icefall_mark`, `icefall_land` | Attack setup and attack. The first stores the announced damage geometry, and the landing uses it. `scripts/enemy_mechanics/marked_strike.gd:82`, `scripts/enemy_mechanics/marked_strike.gd:200`. |
| Enemy | `lob_mark`, `lob_land` | Attack setup and attack. The mark stores centers and arms for a later damaging landing. `scripts/enemy_mechanics/marked_strike.gd:82`, `scripts/enemy_mechanics/marked_strike.gd:233`. |
| Enemy | `burrow`, `erupt` | Attack setup and attack. Burrow places the Erupt mark. Erupt hits and displaces occupants. `scripts/enemy_mechanics/burrow.gd:34`. |
| Enemy | `upheaval_mark` and pending rise | Attack setup and attack. The wall mark schedules a rise that displaces occupants and can deal damage. `scripts/enemy_mechanics/bramble.gd:60`, `scripts/battlefield_rules/upheaval.gd:87`. |
| Enemy | `gale_force` | Attack. It damages targets and forcibly moves the hero. `scripts/combat_engine.gd:7191`. |
| Enemy | `call_wind` | Attack setup. It installs a source turn beat that forcibly moves other units. `scripts/enemy_mechanics/wind.gd:58`, `scripts/battlefield_rules/dispatcher.gd:177`. |
| Enemy | Bound `lightning_storm`, `frostbite`, `shadowstep` | An enemy's matching on-intent beat is part of that intent. Lightning Storm and damaging Frostbite cause damage. Shadowstep can move other units. Independent room and cadence beats retain their timing. `scripts/battlefield_rules/lightning_storm.gd:11`, `scripts/battlefield_rules/frostbite.gd:11`, `scripts/battlefield_rules/shadowstep.gd:13`, `scripts/battlefield_rules/dispatcher.gd:272`. |
| Enemy | Empty intent | Non-attack. Empty intent activation is subject to the same gate. `scripts/enemy_activation_rules.gd:12`. |

Night Coil’s damaging record includes the brazier snuff. Shock skips both together. See `scripts/guardian_combat_rules.gd:412`.
