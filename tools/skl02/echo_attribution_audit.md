# Echo follow-up attribution

Mirror Triptych sets a resolver-local Illusion ID before the attack and keeps
it through the echo's Illusion cost and Expend collection. Effects can replace
`damage_context` without clearing that ID. Each queued death carries its own ID
through death reactions and restores the surrounding ID afterward. Existing
events, their source fields, and relic card credit use their original context.

| Follow-up source | Attribution writer |
| --- | --- |
| Storm Crown | `illusion_relic_rules.gd`, `rebound`, sets `chain_rebound`. |
| Ordinary Collision and Millstone Fob | `forced_relic_rules.gd`, `resolve_collision`, sets `force_collision`. Rubble copies that context and adds its relic ID. |
| Hollow Puppet and dying Illusions | `illusion_relic_rules.gd`, `puppet_collision` sets `illusion_force_shatter` and `after_destroy` installs `illusion_relic_shatter`. `illusion_card_rules.gd` also creates the Illusion's Retort source. |
| Inertia Wheel and surface Expend | `forced_relic_rules.gd`, `_break_ground`, temporarily uses `surface_expend_rules.gd`'s `relic_source`. It preserves the card fields and adds the remover and Expend tag. `combat_engine.gd`, `_surface_source`, constructs surface-event attribution from the current actor and action. |
| Powder Keg and Outcrop | `terrain_card_rules.gd`, `explode_keg`, sets `powder_keg_burst` and attributes a player-owned keg to the player. The Burst can break more terrain and trigger traps. The Outcrop Rite pulse installs `worldspine_pulse`. `combat_engine.gd`, `_damage_terrain`, attributes destruction Rubble to terrain. `combat_skill_rules.gd` installs the `skill` source when a player-raised Outcrop triggers Rockfall. |
| Traps and Air wake | `combat_engine.gd`, `_trigger_trap_at_index`, sets `trap` and records trap causality. Air force changes the immediate actor kind to `trap`, keeping the triggering actor ID and trap attribution during nested Collision. |
| Fire arrival, Burst, and ground spread | `combat_engine.gd` sets `surface_fire` on contact using the Fire creator, and `detonate` on ordinary Burst. The copied Detonate resolves as an area hit. `surface_variety_relic_rules.gd`, `death`, places relic-attributed Fire or copies statuses to neighbours. Firestorm places skill-attributed Fire. Activation-start Fire has its own ground attribution. |
| Relic reward and death follow-ups | `combat_engine.gd`, `apply_surface_reward`, installs `relic` for damage pulses. Its death dispatcher restores each recorded damage source before evaluating skill and relic death effects. `tempo_relic_rules.gd` installs a relic source for its damage ping. `enemy_mechanics/death_burst.gd` replaces the context with enemy `death_burst`. |
| Reflect, Retaliate, and other reaction attacks | `enemy_mechanics/reflect.gd` and `bramble.gd` set enemy `direct_attack`. `retaliate_rules.gd` installs player or enemy `retaliate`. The hostile attack and reaction paths keep the surrounding echo ownership for their nested effects. |
| Chain target planning | `combat_engine.gd`, `_surface_chain_displacement`, sets `forecast` with `player_card` false on a simulation copy while it picks the next hop. The copy keeps the Illusion ID and is discarded; the resolved hit keeps its original card credit. |
| Separate actions or timed effects | Player and enemy action entry, Rite pulses, Meteor marks, Lob landing, battlefield dispatch and Gust set `direct_attack`, `rite_pulse`, `meteor_marks`, `lob_land`, `battlefield_rule` or `wind` as appropriate. Any synchronous invocation inherits the active resolver scope. Later independent activations begin with their own ownership. |

Firestorm, Dawn, and Deep Winter use their normal board conditions. Rockfall
uses the Outcrop's recorded raise provenance. An echo-caused Rockfall hit
keeps the echo origin when Creeping Frost checks ownership.
