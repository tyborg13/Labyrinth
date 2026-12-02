# txt-57 rules-truth audit

**1050 claims · 1005 TRUE · 9 FALSE · 36 VAGUE.**

Headless transcript in [proof.txt](proof.txt) ends with `TXT57 PROBE DONE 567 cases`.

Each witness names a case in the transcript. Event choice probes build the live choice controls and compare preview IDs and amounts with the committed receipts and Continue offers at Depths 0 and 20. The Depth 20 fixture exercises the active Depth 15 event costs. Icon names in the ledger stand for the displayed icons.

The skill trigger flashes carry an icon with an empty text field (`scripts/combat_skill_playback.gd:36`). Ranked values also propagate to combat card chips and contextual pop-ups. The Depth summary renders the Depth and score multiplier (`scripts/run_end_recap_overlay.gd:319`, `scripts/run_score_rules.gd:146`). The modifier sentences appear in New Descent.

The txt46 TSV supplies census surface names where available. It predates schema 2 of the skill tree and does not enumerate the current skill plates, the opening boon cards, or the Depth picker. Those surfaces were traced in the checkout and read through their current formatting or controls.

Gear has no passive stat fields. Equipping gear replaces the equipment card contribution to the deck. No gear stat feeds the hero panel, summons, Illusions, or relic stacking. Card rules printed by the gear previews and copied card inspectors are the prior card audit's scope.

## Coverage

| Scope | Audited | In scope |
| --- | --- | --- |
| Gear | 72 | 72 |
| Skill | 19 | 19 |
| Skill rule | 8 | 8 |
| Skill path | 6 | 6 |
| Boon | 10 | 10 |
| Boon dialogue | 8 | 8 |
| Event choice | 128 | 128 |
| Omen | 11 | 11 |
| Depth | 20 | 20 |
| Service | 11 | 11 |

Event choices span 45 of 45 event definitions. Shared gear tooltips, dialogue branches and the Depth score line are counted separately from their catalogs.

## Owner summary

| Owner | Scope | Claims | TRUE | FALSE | VAGUE |
| --- | --- | --- | --- | --- | --- |
| Training Sword · `training_sword` | Gear | 5 | 5 | 0 | 0 |
| Iron Cleaver · `iron_cleaver` | Gear | 5 | 5 | 0 | 0 |
| Duelist Rapier · `duelist_rapier` | Gear | 5 | 5 | 0 | 0 |
| Grave Greatsword · `grave_greatsword` | Gear | 5 | 5 | 0 | 0 |
| Splintered Shield · `splintered_shield` | Gear | 4 | 4 | 0 | 0 |
| Ward-Kite · `ward_kite` | Gear | 4 | 4 | 0 | 0 |
| Chain Guard · `chain_guard` | Gear | 4 | 4 | 0 | 0 |
| Mirror Guard · `mirror_guard` | Gear | 4 | 4 | 0 | 0 |
| Patched Cloak · `patched_cloak` | Gear | 4 | 4 | 0 | 0 |
| Boiled Leather · `boiled_leather` | Gear | 4 | 4 | 0 | 0 |
| Glassbone Cuirass · `glassbone_cuirass` | Gear | 4 | 4 | 0 | 0 |
| Undertaker Plate · `undertaker_plate` | Gear | 4 | 4 | 0 | 0 |
| Skirmisher Boots · `skirmisher_boots` | Gear | 4 | 4 | 0 | 0 |
| Dust Tabi · `dust_tabi` | Gear | 4 | 4 | 0 | 0 |
| Trapdoor Spurs · `trapdoor_spurs` | Gear | 4 | 4 | 0 | 0 |
| Gravewind Soles · `gravewind_soles` | Gear | 4 | 4 | 0 | 0 |
| Cracked Lantern · `cracked_lantern` | Gear | 3 | 3 | 0 | 0 |
| Ember Pendant · `ember_pendant` | Gear | 3 | 3 | 0 | 0 |
| Clockwork Arrowhead · `clockwork_arrowhead` | Gear | 3 | 3 | 0 | 0 |
| Sealed Cyclone · `sealed_cyclone` | Gear | 3 | 3 | 0 | 0 |
| Sawtooth Knife · `sawtooth_knife` | Gear | 5 | 5 | 0 | 0 |
| Stormstring Bow · `stormstring_bow` | Gear | 5 | 5 | 0 | 0 |
| Hookspine Halberd · `hookspine_halberd` | Gear | 5 | 5 | 0 | 0 |
| Phoenix Brand · `phoenix_brand` | Gear | 5 | 5 | 0 | 0 |
| Buckler of Nails · `buckler_of_nails` | Gear | 4 | 4 | 0 | 0 |
| Lodestone Buckler · `lodestone_buckler` | Gear | 4 | 4 | 0 | 0 |
| Witchglass Aegis · `witchglass_aegis` | Gear | 4 | 4 | 0 | 0 |
| Sunken Anchor · `sunken_anchor` | Gear | 4 | 4 | 0 | 0 |
| Stitcher Apron · `stitcher_apron` | Gear | 4 | 4 | 0 | 0 |
| Cinderweave Mail · `cinderweave_mail` | Gear | 4 | 4 | 0 | 0 |
| Rimeplate Harness · `rimeplate_harness` | Gear | 4 | 4 | 0 | 0 |
| Voidsilk Carapace · `voidsilk_carapace` | Gear | 4 | 4 | 0 | 0 |
| Hobnail Grips · `hobnail_grips` | Gear | 4 | 4 | 0 | 0 |
| Static Spurs · `static_spurs` | Gear | 4 | 4 | 0 | 0 |
| Cloudstep Sandals · `cloudstep_sandals` | Gear | 4 | 4 | 0 | 0 |
| Worldroot Greaves · `worldroot_greaves` | Gear | 4 | 4 | 0 | 0 |
| Bone Dice · `bone_dice` | Gear | 4 | 4 | 0 | 0 |
| Rime Locket · `rime_locket` | Gear | 4 | 4 | 0 | 0 |
| Ember Hourglass · `ember_hourglass` | Gear | 4 | 4 | 0 | 0 |
| Crown of Thorns · `crown_of_thorns` | Gear | 4 | 4 | 0 | 0 |
| Windlass Repeater · `windlass_repeater` | Gear | 5 | 5 | 0 | 0 |
| War-Dancer Sash · `war_dancer_sash` | Gear | 4 | 4 | 0 | 0 |
| Glacial Bulwark · `glacial_bulwark` | Gear | 4 | 4 | 0 | 0 |
| Pilgrim Vestments · `pilgrim_vestments` | Gear | 4 | 4 | 0 | 0 |
| Geode Charm · `geode_charm` | Gear | 3 | 3 | 0 | 0 |
| Doppel Doll · `doppel_doll` | Gear | 3 | 3 | 0 | 0 |
| War Maul · `war_maul` | Gear | 5 | 5 | 0 | 0 |
| Hunting Spear · `hunting_spear` | Gear | 5 | 5 | 0 | 0 |
| Tinker's Knives · `tinkers_knives` | Gear | 5 | 5 | 0 | 0 |
| Dawnlight Censer · `dawnlight_censer` | Gear | 5 | 5 | 0 | 0 |
| Galewhip · `galewhip` | Gear | 5 | 5 | 0 | 0 |
| Parrying Dagger · `parrying_dagger` | Gear | 4 | 4 | 0 | 0 |
| Sunward Targe · `sunward_targe` | Gear | 4 | 4 | 0 | 0 |
| Basalt Pavise · `basalt_pavise` | Gear | 4 | 4 | 0 | 0 |
| Thornmail · `thornmail` | Gear | 4 | 4 | 0 | 0 |
| Stormweave Robe · `stormweave_robe` | Gear | 4 | 4 | 0 | 0 |
| Ironshod Sabatons · `ironshod_sabatons` | Gear | 4 | 4 | 0 | 0 |
| Monk's Wraps · `monks_wraps` | Gear | 4 | 4 | 0 | 0 |
| Stormglass Orb · `stormglass_orb` | Gear | 3 | 3 | 0 | 0 |
| Gambler's Watch · `gamblers_watch` | Gear | 4 | 4 | 0 | 0 |
| Oathstone · `oathstone` | Gear | 3 | 3 | 0 | 0 |
| Tourney Lance · `tourney_lance` | Gear | 5 | 5 | 0 | 0 |
| Rimebite Hatchet · `rimebite_hatchet` | Gear | 5 | 5 | 0 | 0 |
| Worldbreaker · `worldbreaker` | Gear | 5 | 5 | 0 | 0 |
| Tower Shield · `tower_shield` | Gear | 4 | 4 | 0 | 0 |
| Grapple Hook · `grapple_hook` | Gear | 4 | 4 | 0 | 0 |
| Quarrymail · `quarrymail` | Gear | 4 | 4 | 0 | 0 |
| Gale Cloak · `gale_cloak` | Gear | 4 | 4 | 0 | 0 |
| Frostwalkers · `frostwalkers` | Gear | 4 | 4 | 0 | 0 |
| Emberstriders · `emberstriders` | Gear | 4 | 4 | 0 | 0 |
| Dawnwalkers · `dawnwalkers` | Gear | 4 | 4 | 0 | 0 |
| Headsman's Coin · `headsmans_coin` | Gear | 3 | 3 | 0 | 0 |
| Shared gear rules · `gear_shared` | Gear shared | 4 | 1 | 0 | 3 |
| Reaver's Edge · `reavers_edge` | Skill | 7 | 7 | 0 | 0 |
| Kindling · `kindling` | Skill | 10 | 9 | 0 | 1 |
| Slow Burn · `slow_burn` | Skill | 3 | 3 | 0 | 0 |
| Firestorm · `firestorm` | Skill | 5 | 4 | 1 | 0 |
| Conductor · `conductor` | Skill | 9 | 9 | 0 | 0 |
| Live Ground · `live_ground` | Skill | 4 | 3 | 0 | 1 |
| Thunderhead · `thunderhead` | Skill | 5 | 4 | 1 | 0 |
| Battering Wind · `battering_wind` | Skill | 10 | 9 | 0 | 1 |
| Off Balance · `off_balance` | Skill | 4 | 4 | 0 | 0 |
| Stormwall · `stormwall` | Skill | 4 | 4 | 0 | 0 |
| Granite · `granite` | Skill | 8 | 8 | 0 | 0 |
| Rockfall · `rockfall` | Skill | 4 | 4 | 0 | 0 |
| Living Rock · `living_rock` | Skill | 3 | 3 | 0 | 0 |
| Lamplight · `lamplight` | Skill | 9 | 9 | 0 | 0 |
| Afterimage · `afterimage` | Skill | 5 | 4 | 1 | 0 |
| Dawn · `dawn` | Skill | 4 | 4 | 0 | 0 |
| Bitter Cold · `bitter_cold` | Skill | 10 | 9 | 0 | 1 |
| Creeping Frost · `creeping_frost` | Skill | 5 | 4 | 0 | 1 |
| Deep Winter · `deep_winter` | Skill | 3 | 3 | 0 | 0 |
| Points per level · `points_per_level` | Skill rule | 1 | 1 | 0 | 0 |
| Twist needs dial ranks · `twist_needs_dial_ranks` | Skill rule | 1 | 1 | 0 | 0 |
| Mastery needs dial ranks · `mastery_needs_dial_ranks` | Skill rule | 1 | 1 | 0 | 0 |
| Mastery needs twist · `mastery_needs_twist` | Skill rule | 1 | 1 | 0 | 0 |
| Mastery needs points spent · `mastery_needs_points_spent` | Skill rule | 1 | 1 | 0 | 0 |
| Masteries per build · `masteries_per_build` | Skill rule | 1 | 1 | 0 | 0 |
| Reset cost moltshards · `reset_cost_moltshards` | Skill rule | 1 | 1 | 0 | 0 |
| Demo masteries locked · `demo_masteries_locked` | Skill rule | 1 | 1 | 0 | 0 |
| Fire path · `path_fire` | Skill path | 1 | 1 | 0 | 0 |
| Lightning path · `path_lightning` | Skill path | 1 | 1 | 0 | 0 |
| Air path · `path_air` | Skill path | 1 | 1 | 0 | 0 |
| Earth path · `path_earth` | Skill path | 1 | 1 | 0 | 0 |
| Light path · `path_light` | Skill path | 1 | 1 | 0 | 0 |
| Ice path · `path_ice` | Skill path | 1 | 1 | 0 | 0 |
| Elemental Gift · `elemental_gift` | Boon | 4 | 4 | 0 | 0 |
| Armory · `armory` | Boon | 3 | 3 | 0 | 0 |
| Heirloom · `heirloom` | Boon | 3 | 3 | 0 | 0 |
| Purge · `purge` | Boon | 3 | 3 | 0 | 0 |
| Focus · `focus` | Boon | 4 | 4 | 0 | 0 |
| Vitality · `vitality` | Boon | 3 | 3 | 0 | 0 |
| Trinket · `trinket` | Boon | 2 | 2 | 0 | 0 |
| Blood Price · `blood_price` | Boon | 4 | 4 | 0 | 0 |
| Pawned Light · `pawned_light` | Boon | 4 | 3 | 0 | 1 |
| Debt · `debt` | Boon | 5 | 5 | 0 | 0 |
| Boon dialogue · offer · `dialogue_offer` | Boon dialogue | 1 | 1 | 0 | 0 |
| Boon dialogue · taken · `dialogue_taken` | Boon dialogue | 1 | 1 | 0 | 0 |
| Boon dialogue · declined · `dialogue_declined` | Boon dialogue | 1 | 1 | 0 | 0 |
| Boon dialogue · decline · `dialogue_decline` | Boon dialogue | 1 | 1 | 0 | 0 |
| Boon dialogue · heirloom prompt · `dialogue_heirloom_prompt` | Boon dialogue | 1 | 1 | 0 | 0 |
| Boon dialogue · leave nothing · `dialogue_leave_nothing` | Boon dialogue | 1 | 1 | 0 | 0 |
| Boon dialogue · heirloom confirmation · `dialogue_heirloom_confirmation` | Boon dialogue | 1 | 1 | 0 | 0 |
| Boon dialogue · back · `dialogue_back` | Boon dialogue | 1 | 1 | 0 | 0 |
| The Lost Cartographer · Take the purse · `lost_cartographer/embers` | Event choice | 1 | 1 | 0 | 0 |
| The Lost Cartographer · Study the charts · `lost_cartographer/survey` | Event choice | 2 | 2 | 0 | 0 |
| The Bloodletter's Basin · Bleed into the basin · `bloodletters_basin/bleed` | Event choice | 6 | 6 | 0 | 0 |
| The Bloodletter's Basin · Reach in · `bloodletters_basin/reach` | Event choice | 6 | 6 | 0 | 0 |
| The Bloodletter's Basin · Leave · `bloodletters_basin/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Ossuary Gamblers · Stake 50 Embers · `ossuary_gamblers/wager_embers` | Event choice | 7 | 7 | 0 | 0 |
| The Ossuary Gamblers · Stake a little of yourself · `ossuary_gamblers/wager_blood` | Event choice | 6 | 6 | 0 | 0 |
| The Ossuary Gamblers · Leave the circle empty · `ossuary_gamblers/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Hanged Knight · Cut him down · `hanged_knight/cut` | Event choice | 5 | 5 | 0 | 0 |
| The Hanged Knight · Take what you can reach · `hanged_knight/boots` | Event choice | 3 | 3 | 0 | 0 |
| The Hanged Knight · Leave him swinging · `hanged_knight/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Whispering Well · Drink · `whispering_well/drink` | Event choice | 4 | 3 | 1 | 0 |
| The Whispering Well · Drop Embers in · `whispering_well/ember` | Event choice | 5 | 5 | 0 | 0 |
| The Whispering Well · Leave · `whispering_well/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Weeping Statue · Pry out the gem · `weeping_statue/gem` | Event choice | 3 | 3 | 0 | 0 |
| The Weeping Statue · Pray beneath her · `weeping_statue/pray` | Event choice | 1 | 1 | 0 | 0 |
| The Weeping Statue · Leave · `weeping_statue/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Collector of Names · Give your name · `name_collector/give` | Event choice | 6 | 6 | 0 | 0 |
| The Collector of Names · Give a false name · `name_collector/false` | Event choice | 3 | 3 | 0 | 0 |
| The Collector of Names · Refuse · `name_collector/refuse` | Event choice | 1 | 1 | 0 | 0 |
| The Moth-Eaten Library · Search the shelves · `moth_library/search` | Event choice | 5 | 5 | 0 | 0 |
| The Moth-Eaten Library · Burn them for warmth · `moth_library/burn` | Event choice | 1 | 1 | 0 | 0 |
| The Moth-Eaten Library · Leave · `moth_library/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Starving Pilgrim · Give him an item · `starving_pilgrim/item` | Event choice | 4 | 4 | 0 | 0 |
| The Starving Pilgrim · Give him Embers · `starving_pilgrim/embers` | Event choice | 5 | 5 | 0 | 0 |
| The Starving Pilgrim · Take his offering bowl · `starving_pilgrim/rob` | Event choice | 3 | 3 | 0 | 0 |
| The Abandoned Forge · Reforge your weapon · `abandoned_forge/weapon` | Event choice | 7 | 6 | 1 | 0 |
| The Abandoned Forge · Reforge your armor · `abandoned_forge/armor` | Event choice | 6 | 6 | 0 | 0 |
| The Abandoned Forge · Leave the tools in order · `abandoned_forge/leave` | Event choice | 1 | 1 | 0 | 0 |
| Shrine of the Last Door · Kneel at the threshold · `shrine_last_door/kneel` | Event choice | 6 | 6 | 0 | 0 |
| Shrine of the Last Door · Take a candle · `shrine_last_door/candle` | Event choice | 2 | 2 | 0 | 0 |
| Shrine of the Last Door · Leave · `shrine_last_door/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Fallen Lantern-Bearer · Take his lantern · `fallen_lantern_bearer/lantern` | Event choice | 2 | 2 | 0 | 0 |
| The Fallen Lantern-Bearer · Search the satchel · `fallen_lantern_bearer/satchel` | Event choice | 2 | 2 | 0 | 0 |
| The Fallen Lantern-Bearer · Leave him his light · `fallen_lantern_bearer/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Mirror of Second Skins · Take its hand · `mirror_of_skins/hand` | Event choice | 5 | 5 | 0 | 0 |
| The Mirror of Second Skins · Let it choose for you · `mirror_of_skins/trade` | Event choice | 6 | 6 | 0 | 0 |
| The Mirror of Second Skins · Shatter the glass · `mirror_of_skins/shatter` | Event choice | 3 | 3 | 0 | 0 |
| The Breathing Sarcophagus · Push the lid open · `sealed_sarcophagus/open` | Event choice | 5 | 5 | 0 | 0 |
| The Breathing Sarcophagus · Reach through the gap · `sealed_sarcophagus/reach` | Event choice | 5 | 5 | 0 | 0 |
| The Breathing Sarcophagus · Let it sleep · `sealed_sarcophagus/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Ember Usurer · Borrow · `ember_usurer/borrow` | Event choice | 3 | 3 | 0 | 0 |
| The Ember Usurer · Buy from his coat · `ember_usurer/buy` | Event choice | 6 | 6 | 0 | 0 |
| The Ember Usurer · Leave · `ember_usurer/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Petrified Pilgrims · Chip their purses free · `petrified_pilgrims/purses` | Event choice | 4 | 4 | 0 | 0 |
| The Petrified Pilgrims · Touch the foremost pilgrim · `petrified_pilgrims/touch` | Event choice | 6 | 5 | 0 | 1 |
| The Petrified Pilgrims · Leave · `petrified_pilgrims/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Root-Choked Vault · Tear through the roots · `root_choked_vault/tear` | Event choice | 6 | 6 | 0 | 0 |
| The Root-Choked Vault · Squeeze through the gap · `root_choked_vault/squeeze` | Event choice | 6 | 6 | 0 | 0 |
| The Root-Choked Vault · Leave · `root_choked_vault/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Cinder Supplicant · Offer your hand · `cinder_supplicant/hand` | Event choice | 7 | 7 | 0 | 0 |
| The Cinder Supplicant · Feed it Embers · `cinder_supplicant/embers` | Event choice | 5 | 5 | 0 | 0 |
| The Cinder Supplicant · Leave · `cinder_supplicant/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Ember Font · Quench your weapon · `ember_font/quench` | Event choice | 5 | 5 | 0 | 0 |
| The Ember Font · Pull a blade from the font · `ember_font/pull` | Event choice | 6 | 6 | 0 | 0 |
| The Ember Font · Leave · `ember_font/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Bell of the Gale · Ring it · `bell_of_the_gale/ring` | Event choice | 4 | 4 | 0 | 0 |
| The Bell of the Gale · Strip its bronze · `bell_of_the_gale/strip` | Event choice | 1 | 1 | 0 | 0 |
| The Bell of the Gale · Leave it to the wind · `bell_of_the_gale/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Wind-Cut Bridge · Run across · `windcut_bridge/run` | Event choice | 9 | 9 | 0 | 0 |
| The Wind-Cut Bridge · Crawl across · `windcut_bridge/crawl` | Event choice | 5 | 5 | 0 | 0 |
| The Wind-Cut Bridge · Leave · `windcut_bridge/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Frozen Champion · Shatter the ice · `frozen_champion/shatter` | Event choice | 6 | 6 | 0 | 0 |
| The Frozen Champion · Thaw her with Embers · `frozen_champion/thaw` | Event choice | 5 | 5 | 0 | 0 |
| The Frozen Champion · Leave her watching · `frozen_champion/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Hoarfrost Spring · Bathe · `hoarfrost_spring/bathe` | Event choice | 4 | 3 | 1 | 0 |
| The Hoarfrost Spring · Fill a flask · `hoarfrost_spring/flask` | Event choice | 2 | 2 | 0 | 0 |
| The Hoarfrost Spring · Leave · `hoarfrost_spring/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Storm-Struck Obelisk · Grasp it · `storm_obelisk/grasp` | Event choice | 6 | 6 | 0 | 0 |
| The Storm-Struck Obelisk · Chip a shard loose · `storm_obelisk/shard` | Event choice | 5 | 5 | 0 | 0 |
| The Storm-Struck Obelisk · Leave · `storm_obelisk/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Tempest Choir · Join the hymn · `tempest_choir/join` | Event choice | 7 | 7 | 0 | 0 |
| The Tempest Choir · Rob the collection plate · `tempest_choir/steal` | Event choice | 3 | 3 | 0 | 0 |
| The Tempest Choir · Leave · `tempest_choir/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Umbral Bargain · Accept · `umbral_bargain/accept` | Event choice | 6 | 6 | 0 | 0 |
| The Umbral Bargain · Haggle · `umbral_bargain/haggle` | Event choice | 6 | 6 | 0 | 0 |
| The Umbral Bargain · Refuse · `umbral_bargain/refuse` | Event choice | 1 | 1 | 0 | 0 |
| Your Own Body · Search it · `your_own_body/search` | Event choice | 5 | 5 | 0 | 0 |
| Your Own Body · Bury it · `your_own_body/bury` | Event choice | 5 | 5 | 0 | 0 |
| Your Own Body · Walk on · `your_own_body/walk` | Event choice | 1 | 1 | 0 | 0 |
| The Toll Collector · Pay the toll · `toll_collector/pay` | Event choice | 5 | 5 | 0 | 0 |
| The Toll Collector · Take the lockbox · `toll_collector/take` | Event choice | 3 | 3 | 0 | 0 |
| The Drowned Chapel · Wade to the altar · `drowned_chapel/wade` | Event choice | 5 | 5 | 0 | 0 |
| The Drowned Chapel · Wash your wounds · `drowned_chapel/wash` | Event choice | 5 | 3 | 1 | 1 |
| The Drowned Chapel · Leave · `drowned_chapel/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Patient Surgeon · Pay for stitches · `patient_surgeon/stitches` | Event choice | 4 | 4 | 0 | 0 |
| The Patient Surgeon · Sell him a pint · `patient_surgeon/sell` | Event choice | 4 | 4 | 0 | 0 |
| The Patient Surgeon · Leave · `patient_surgeon/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Twin Doors · The warm door · `twin_doors/warm` | Event choice | 5 | 5 | 0 | 0 |
| The Twin Doors · The cold door · `twin_doors/cold` | Event choice | 6 | 6 | 0 | 0 |
| The Tinker's Cart · Leave something, take one · `tinkers_cart/trade` | Event choice | 7 | 6 | 0 | 1 |
| The Tinker's Cart · Just take one · `tinkers_cart/steal` | Event choice | 5 | 5 | 0 | 0 |
| The Tinker's Cart · Leave · `tinkers_cart/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Candle Auction · Bid high · `candle_auction/high` | Event choice | 6 | 6 | 0 | 0 |
| The Candle Auction · Bid low · `candle_auction/low` | Event choice | 6 | 6 | 0 | 0 |
| The Candle Auction · Sell your paddle · `candle_auction/sell` | Event choice | 1 | 1 | 0 | 0 |
| The Sleeper · Cut its purse · `the_sleeper/rob` | Event choice | 3 | 3 | 0 | 0 |
| The Sleeper · Take the long way · `the_sleeper/around` | Event choice | 2 | 2 | 0 | 0 |
| The Ash Confessional · Confess a little · `ash_confessional/some` | Event choice | 6 | 6 | 0 | 0 |
| The Ash Confessional · Confess everything · `ash_confessional/all` | Event choice | 9 | 9 | 0 | 0 |
| The Ash Confessional · Say nothing · `ash_confessional/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Last Expedition · Take their gear · `last_expedition/take` | Event choice | 5 | 5 | 0 | 0 |
| The Last Expedition · Sit with them · `last_expedition/stay` | Event choice | 3 | 2 | 0 | 1 |
| The Hungry Door · Feed it something · `hungry_door/item` | Event choice | 7 | 7 | 0 | 0 |
| The Hungry Door · Feed it your blood · `hungry_door/blood` | Event choice | 4 | 4 | 0 | 0 |
| The Hungry Door · Leave · `hungry_door/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Ember Shaft · Climb down · `ember_shaft/climb` | Event choice | 4 | 4 | 0 | 0 |
| The Ember Shaft · Throw one in · `ember_shaft/offer` | Event choice | 5 | 5 | 0 | 0 |
| The Ember Shaft · Leave · `ember_shaft/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Blind Scribe · Make it longer · `blind_scribe/longer` | Event choice | 3 | 3 | 0 | 0 |
| The Blind Scribe · Make it better · `blind_scribe/better` | Event choice | 7 | 7 | 0 | 0 |
| The Quarry's Mouth · Dig out the seam · `quarry_mouth/dig` | Event choice | 6 | 6 | 0 | 0 |
| The Quarry's Mouth · Press your skin to it · `quarry_mouth/press` | Event choice | 5 | 5 | 0 | 0 |
| The Quarry's Mouth · Leave · `quarry_mouth/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Kiln of Names · Fire it · `kiln_of_names/fire` | Event choice | 3 | 3 | 0 | 0 |
| The Kiln of Names · Smash it · `kiln_of_names/smash` | Event choice | 7 | 7 | 0 | 0 |
| The Kiln of Names · Leave · `kiln_of_names/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Howling Gallery · Listen · `howling_gallery/listen` | Event choice | 6 | 6 | 0 | 0 |
| The Howling Gallery · Stop your ears · `howling_gallery/stop` | Event choice | 2 | 2 | 0 | 0 |
| The Glass Lake · Break the ice · `glass_lake/break` | Event choice | 5 | 5 | 0 | 0 |
| The Glass Lake · Bow to them · `glass_lake/bow` | Event choice | 2 | 2 | 0 | 0 |
| The Glass Lake · Leave · `glass_lake/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Copper Saint · Take the halo · `copper_saint/halo` | Event choice | 6 | 6 | 0 | 0 |
| The Copper Saint · Stand in the water · `copper_saint/stand` | Event choice | 5 | 5 | 0 | 0 |
| The Copper Saint · Leave · `copper_saint/leave` | Event choice | 1 | 1 | 0 | 0 |
| The Last Hearth · Warm your hands · `last_hearth/warm` | Event choice | 3 | 3 | 0 | 0 |
| The Last Hearth · Take a coal · `last_hearth/coal` | Event choice | 5 | 5 | 0 | 0 |
| The Last Hearth · Walk on · `last_hearth/leave` | Event choice | 1 | 1 | 0 | 0 |
| Ember Ward · `ember_ward` | Omen | 4 | 4 | 0 | 0 |
| Stone Vow · `stone_vow` | Omen | 3 | 3 | 0 | 0 |
| Quickened Blood · `quickened_blood` | Omen | 4 | 4 | 0 | 0 |
| Lantern Sight · `lantern_sight` | Omen | 4 | 4 | 0 | 0 |
| Ember Tithe · `ember_tithe` | Omen | 4 | 4 | 0 | 0 |
| Hunted · `hunted` | Omen | 8 | 6 | 0 | 2 |
| Dread · `dread` | Omen | 3 | 3 | 0 | 0 |
| Leaden Limbs · `leaden_limbs` | Omen | 5 | 4 | 0 | 1 |
| Kindled · `kindled` | Omen | 3 | 3 | 0 | 0 |
| Deepening Dark · `deepening_dark` | Omen | 6 | 4 | 1 | 1 |
| Tithe of Ash · `tithe_of_ash` | Omen | 4 | 4 | 0 | 0 |
| Depth 1 · `depth_01` | Depth | 2 | 1 | 0 | 1 |
| Depth 2 · `depth_02` | Depth | 2 | 1 | 0 | 1 |
| Depth 3 · `depth_03` | Depth | 2 | 1 | 0 | 1 |
| Depth 4 · `depth_04` | Depth | 2 | 1 | 0 | 1 |
| Depth 5 · `depth_05` | Depth | 2 | 1 | 0 | 1 |
| Depth 6 · `depth_06` | Depth | 2 | 1 | 0 | 1 |
| Depth 7 · `depth_07` | Depth | 2 | 1 | 0 | 1 |
| Depth 8 · `depth_08` | Depth | 2 | 1 | 0 | 1 |
| Depth 9 · `depth_09` | Depth | 2 | 1 | 0 | 1 |
| Depth 10 · `depth_10` | Depth | 1 | 1 | 0 | 0 |
| Depth 11 · `depth_11` | Depth | 2 | 1 | 0 | 1 |
| Depth 12 · `depth_12` | Depth | 2 | 1 | 0 | 1 |
| Depth 13 · `depth_13` | Depth | 2 | 1 | 0 | 1 |
| Depth 14 · `depth_14` | Depth | 2 | 1 | 0 | 1 |
| Depth 15 · `depth_15` | Depth | 2 | 1 | 0 | 1 |
| Depth 16 · `depth_16` | Depth | 2 | 1 | 0 | 1 |
| Depth 17 · `depth_17` | Depth | 2 | 1 | 0 | 1 |
| Depth 18 · `depth_18` | Depth | 2 | 1 | 0 | 1 |
| Depth 19 · `depth_19` | Depth | 2 | 1 | 0 | 1 |
| Depth 20 · `depth_20` | Depth | 2 | 1 | 0 | 1 |
| Depth score bonus · `depth_score` | Depth summary | 1 | 1 | 0 | 0 |
| Scavenger stock and prices · `scavenger_prices` | Service | 13 | 12 | 1 | 0 |
| Scavenger purge · `scavenger_purge` | Service | 3 | 3 | 0 | 0 |
| Scavenger dialogue · `scavenger_dialogue` | Service | 1 | 1 | 0 | 0 |
| Linger · `hearth_linger` | Service | 1 | 1 | 0 | 0 |
| Purge · `hearth_purge` | Service | 1 | 1 | 0 | 0 |
| Embrace · `hearth_embrace` | Service | 1 | 1 | 0 | 0 |
| Draw Strength · `hearth_strength` | Service | 1 | 1 | 0 | 0 |
| Warband · `warband` | Service | 1 | 1 | 0 | 0 |
| Umbral Snare · `umbral_snare` | Service | 1 | 1 | 0 | 0 |
| Ember Hoarder · `ember_hoarder` | Service | 1 | 1 | 0 | 0 |
| Last Light · `last_light` | Service | 1 | 1 | 0 | 0 |

## Owners with findings

### Shared gear rules · `gear_shared`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| Step on the pickup to claim it. | VAGUE | `scripts/combat_engine.gd:7926` | Blink onto the Iron Cleaver pickup north of the hero. | Landing with Blink collects the gear just as walking does. | Gear, combat board gear pickup tooltip | `gear_shared pickup` |
| Unclaimed gear crumbles when combat ends. | VAGUE | `scripts/combat_engine.gd:3532` | Finish combat without entering the gear tile. | Victory resolves the unclaimed gear as missed, and the text does not say whether the rule refers to victory or other combat endings. | Gear, combat board gear pickup tooltip | `gear_shared pickup` |
| Locked in combat. | VAGUE | `scripts/run_scene.gd:32892`, `scripts/run_engine.gd:1485` | Open an equipment tooltip while the reward overlay owns input after victory. | The tooltip shows the same lock caption in reward mode, when equipping is unavailable outside combat. | shared gear tooltip in the in-run gear panel, pre-battle, and boons; combat board pickup uses separate copy | `gear_shared lock` |

### Kindling · `kindling`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| Timing of “Fire deals +N damage.” | VAGUE | `scripts/rite_rules.gd:142` | Compare enemy Fire entry, enemy turn start and a Burst using Fire as fuel. | The bonus applies to Fire contact damage at entry and turn start. | Skill tree detail plate (schema 2, absent from txt46's earlier Skill rows) | `kindling rank1` |

### Firestorm · `firestorm`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| Every adjacent tile except the hero's receives Fire. | FALSE | `scripts/combat_skill_rules.gd:62`, `scripts/board_surface_rules.gd:89` | Kill an enemy on Fire next to a wall and keep the hero adjacent. | Fire reaches the two eligible side tiles and skips both the wall and the hero. | Skill tree detail plate (schema 2, absent from txt46's earlier Skill rows) | `firestorm death_spread` |

### Live Ground · `live_ground`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Any ground” resolves to a relay set. | VAGUE | `scripts/combat_skill_rules.gd:177`, `scripts/combat_engine.gd:11944` | Compare Chain's relay query on Rubble and bare traversable floor. | The relay set is Electrified, Fire, Ice and Rubble, and bare floor does not relay. | Skill tree detail plate (schema 2, absent from txt46's earlier Skill rows) | `live_ground relays` |

### Thunderhead · `thunderhead`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| At the start of every qualifying turn the skill deals damage. | FALSE | `scripts/combat_skill_rules.gd:194`, `scripts/shock_rules.gd:41` | Start a Shock-restricted hero activation with an enemy on Electrified ground. | The skill deals 3 normally and deals zero on the Shock-restricted activation. | Skill tree detail plate (schema 2, absent from txt46's earlier Skill rows) | `thunderhead activation` |

### Battering Wind · `battering_wind`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| Who owns “Your Collisions.” | VAGUE | `scripts/combat_skill_rules.gd:77`, `scripts/combat_skill_rules.gd:84` | Compare the same two-tile collision produced by the hero and a non-player source. | Only hero-owned forced movement gets the extra damage. | Skill tree detail plate (schema 2, absent from txt46's earlier Skill rows), contextual Collision card keyword pop-up | `battering_wind rank1` |

### Afterimage · `afterimage`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| The first Blink leaves a new Illusion 2 at the origin. | FALSE | `scripts/combat_skill_rules.gd:14`, `scripts/combat_skill_rules.gd:118` | With Glassway Compass, make the first Blink of the turn onto a 4-Health Illusion. | The existing 4-Health Illusion returns to the origin and the new 2-Health Illusion is skipped. | Skill tree detail plate (schema 2, absent from txt46's earlier Skill rows) | `afterimage compass_swap` |

### Bitter Cold · `bitter_cold`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Ice gives enemies” omits the contact timing and minimum. | VAGUE | `scripts/ice_contact_rules.gd:18`, `scripts/ice_contact_rules.gd:22` | Let a crawler enter Ice at rank 1 and then start its turn on that tile. | Entry sets Expose to at least 3, and the next start keeps an existing 3. | Skill tree detail plate (schema 2, absent from txt46's earlier Skill rows) | `bitter_cold rank1` |

### Creeping Frost · `creeping_frost`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Whenever you hit” identifies which hit classes spread Ice. | VAGUE | `scripts/combat_skill_rules.gd:87`, `scripts/combat_engine.gd:4860` | Compare a positive hit fully absorbed by Block, a zero-damage payload, a kill, an out-of-range shot, a Glacial Mirror bounce, an Illusion echo and Retaliate. | A blocked positive hit, killing hit and hero Retaliate spread Ice, while misses, zero payloads, reflection and echoes leave Ice unchanged. | Skill tree detail plate (schema 2, absent from txt46's earlier Skill rows) | `creeping_frost hit_classes, creeping_frost miss_and_reflect` |

### Pawned Light · `pawned_light`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Half Health” leaves the reference value and rounding implicit. | VAGUE | `scripts/opening_boon_rules.gd:205` | Select Pawned Light at a wounded Depth 6 opening with current Health 21 and max Health 24. | Current Health becomes 12, and the controlled odd-max fixture confirms upward rounding. | Opening Boon offer card | `pawned_light wounded_start, pawned_light relic_health` |

### The Whispering Well · Drink · `whispering_well/drink`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| The result narrative says your wounds close. | FALSE | `scripts/event_rules.gd:181`, `scripts/event_rules.gd:218` | Use the healing choice at full Health. | The narrative reports wound closure while the choice restores 0 Health. | Event choice preview, Event result, Event result narrative | `whispering_well/drink full_health` |

### The Abandoned Forge · Reforge your weapon · `abandoned_forge/weapon`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| The result says your weapon comes out better. | FALSE | `scripts/event_rules.gd:181`, `scripts/event_rules.gd:258` | Choose Reforge your weapon while every other eligible weapon is already owned. | The Training Sword remains equipped and the reward becomes 40 Embers. | Event choice preview, Event result, Event result narrative | `abandoned_forge/weapon empty_reforge_pool` |

### The Petrified Pilgrims · Touch the foremost pilgrim · `petrified_pilgrims/touch`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “It does not leave” can read as a permanent defensive effect. | VAGUE | `scripts/omen_rules.gd:38`, `scripts/event_rules.gd:223` | Touch the pilgrim and finish three combats. | The reduction in max Health persists, while Stone Vow expires after the third combat. | Event choice preview, Event result, Event result narrative | `stone_vow duration` |

### The Hoarfrost Spring · Bathe · `hoarfrost_spring/bathe`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| The result narrative says your wounds close. | FALSE | `scripts/event_rules.gd:181`, `scripts/event_rules.gd:218` | Use the healing choice at full Health. | The narrative reports wound closure while the choice restores 0 Health. | Event choice preview, Event result, Event result narrative | `hoarfrost_spring/bathe full_health` |

### The Drowned Chapel · Wash your wounds · `drowned_chapel/wash`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| The result narrative says your wounds close. | FALSE | `scripts/event_rules.gd:181`, `scripts/event_rules.gd:218` | Use the healing choice at full Health. | The narrative reports wound closure while the choice restores 0 Health. | Event choice preview, Event result, Event result narrative | `drowned_chapel/wash full_health` |
| “So is everywhere after it” implies darkness lasts indefinitely after the chapel. | VAGUE | `scripts/omen_rules.gd:38`, `scripts/run_engine.gd:1243` | Wash your wounds, then resolve three combats and enter a fourth. | Deepening Dark expires after the third combat. | Event choice preview, Event result, Event result narrative | `deepening_dark duration` |

### The Tinker's Cart · Leave something, take one · `tinkers_cart/trade`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “The better one” compares the outgoing item and the new gear. | VAGUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:299`, `scripts/event_rules.gd:367` | Trade a pack consumable while a random equipment reward is eligible. | The event compares neither rarity nor utility between the removed consumable and the offered gear. | Event choice preview, Event result, Event result narrative | `tinkers_cart/trade depth0` |

### The Last Expedition · Sit with them · `last_expedition/stay`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “You walk faster than you came” can read as a Movement increase. | VAGUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:94` | Sit with the expedition and enter the next combat with Quickened Blood. | The first turn gains a Card Play and its Movement capacity does not change. | Event choice preview, Event result, Event result narrative | `quickened_blood effect` |

### Hunted · `hunted`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Normal combat” and “if it can't” leave the substitution gate implicit. | VAGUE | `scripts/run_engine.gd:2354`, `scripts/room_generator.gd:366` | Compare an ordinary room at the 5-enemy cap with a Guardian room. | The ordinary room gets the Health substitute, and the Guardian room gets neither an enemy nor the substitute. | Event choice preview, Grimoire, Status tooltip, event result's duration row, room and combat omen badges | `hunted roster` |
| “One more”; “gets”; “it can't”; semicolon. | VAGUE | `scripts/game_data.gd:135`, `scripts/room_generator.gd:386` | Inspect the Hunted tooltip in an ordinary room with 2 starters and legal space. | The roster gains 1 enemy, and the line uses a number word, an outside-vocabulary verb and non-template phrasing. | Event choice preview, Grimoire, Status tooltip, event result's duration row, room and combat omen badges | `hunted roster` |

### Leaden Limbs · `leaden_limbs`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “less Movement” is outside the number or effect vocabulary. | VAGUE | `scripts/omen_rules.gd:100`, `scripts/omen_rules.gd:119` | Inspect the omen after acquiring it and enter an eligible normal combat. | The code applies the signed integer from the catalog at the combat opening. | Event choice preview, Grimoire, Status tooltip, event result's duration row, room and combat omen badges | `leaden_limbs effect` |

### Deepening Dark · `deepening_dark`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| The Umbra is one stage deeper in each combat. | FALSE | `scripts/omen_rules.gd:86` | Enter a combat whose starting Umbra is already Heart with Deepening Dark active. | The stage stays Heart because the omen cannot deepen it to Eclipse. | Event choice preview, Grimoire, Status tooltip, event result's duration row, room and combat omen badges | `deepening_dark effect` |
| “one stage” is outside the number or effect vocabulary. | VAGUE | `scripts/omen_rules.gd:86` | Inspect the omen after acquiring it and enter an eligible normal combat. | The code applies the signed integer from the catalog at the combat opening. | Event choice preview, Grimoire, Status tooltip, event result's duration row, room and combat omen badges | `deepening_dark effect` |

### Depth 1 · `depth_01`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “More routes” leaves the probability and possible count unclear. | VAGUE | `scripts/depth_rules.gd:43`, `scripts/section_map_graph.gd:238` | Select Depth 1 and compare the Guardian weight with Depth 0. | The route generator uses a 1.6× Guardian weight rather than a fixed extra node count. | New Descent Depth modifier list (absent from txt46) | `depth_01 modifier` |

### Depth 2 · `depth_02`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Enemies strike harder” leaves the class and damage amount implicit. | VAGUE | `scripts/depth_rules.gd:46`, `scripts/depth_rules.gd:69` | Compare a crawler's positive-damage action and a summoned enemy at Depth 2. | The crawler gets +1 damage while the summon gets zero bonus. | New Descent Depth modifier list (absent from txt46) | `depth_02 modifier` |

### Depth 3 · `depth_03`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Guardians strike harder” leaves the damage amount and helpers implicit. | VAGUE | `scripts/depth_rules.gd:46`, `scripts/depth_rules.gd:62` | Generate a Guardian helper at Depth 3. | The helper receives the same +2 damage as the Guardian. | New Descent Depth modifier list (absent from txt46) | `depth_03 modifier` |

### Depth 4 · `depth_04`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Dragons strike harder” leaves the amount and affected action types implicit. | VAGUE | `scripts/depth_rules.gd:46`, `scripts/depth_rules.gd:62` | Compare a dragon attack at Depths 3 and 4. | The positive damage payload receives +2. | New Descent Depth modifier list (absent from txt46) | `depth_04 modifier` |

### Depth 5 · `depth_05`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Restores less” leaves the Health delta implicit. | VAGUE | `scripts/depth_rules.gd:94`, `scripts/run_engine.gd:1796` | Compare the Linger quote at Depths 0 and 5 with enough Health missing. | The same choice grants 6 at Depth 0 and 5 at Depth 5. | New Descent Depth modifier list (absent from txt46) | `depth_05 modifier` |

### Depth 6 · `depth_06`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Wounded” does not identify the starting current Health. | VAGUE | `scripts/depth_rules.gd:91`, `scripts/run_engine.gd:184` | Use a 41 max Health start at Depth 6. | Current Health starts at 35 because 85% rounds up. | New Descent Depth modifier list (absent from txt46) | `depth_06 modifier` |

### Depth 7 · `depth_07`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Hardier” does not name Health or the covered enemy class. | VAGUE | `scripts/depth_rules.gd:46`, `scripts/depth_rules.gd:52` | Compare a natural crawler and a summon with base 41 Health at Depth 7. | The natural crawler gets 46 Health and the summon stays at 41. | New Descent Depth modifier list (absent from txt46) | `depth_07 modifier` |

### Depth 8 · `depth_08`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Hardier” omits Health, the amount and Guardian helpers. | VAGUE | `scripts/depth_rules.gd:46`, `scripts/depth_rules.gd:52` | Generate a Guardian helper with base 41 Health at Depth 8. | The helper's Health changes to 46. | New Descent Depth modifier list (absent from txt46) | `depth_08 modifier` |

### Depth 9 · `depth_09`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Hardier” omits Health and the amount. | VAGUE | `scripts/depth_rules.gd:46`, `scripts/depth_rules.gd:52` | Compare a dragon's 41 base Health at Depths 8 and 9. | The final Health changes from 41 to 45. | New Descent Depth modifier list (absent from txt46) | `depth_09 modifier` |

### Depth 11 · `depth_11`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “The Umbra presses closer” leaves sight and section timing implicit. | VAGUE | `scripts/depth_rules.gd:83`, `scripts/combat_engine.gd:349` | Compare Heart in Sections I and II at Depth 11 with base radius 4. | Radius is 4 in Section I and 3 in Section II. | New Descent Depth modifier list (absent from txt46) | `depth_11 modifier` |

### Depth 12 · `depth_12`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Offered less often” leaves the reward source and weight unclear. | VAGUE | `scripts/depth_rules.gd:97`, `scripts/run_engine.gd:2738` | Compare the ordinary four-rarity pool with the Depth 12 pool. | Rare drops from 8/29 to 7/26 in a full random reward pool, and the ordinary rarity weight function supplies the change. | New Descent Depth modifier list (absent from txt46) | `depth_12 modifier` |

### Depth 13 · `depth_13`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Fewer Embers” omits multiplier and rounding. | VAGUE | `scripts/depth_rules.gd:100`, `scripts/run_engine.gd:1309` | Compare a 10-Ember dragon death and 5-Ember victory component at Depth 13. | The death yields 8 and the victory pays 3 so the total is the once-rounded 75% of 15. | New Descent Depth modifier list (absent from txt46) | `depth_13 modifier` |

### Depth 14 · `depth_14`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Your body is frailer” does not identify max Health or the amount. | VAGUE | `scripts/depth_rules.gd:88`, `scripts/run_engine.gd:131` | Compare a 41 max Health start at Depths 13 and 14. | The run starts with max Health 39 at Depth 14. | New Descent Depth modifier list (absent from txt46) | `depth_14 modifier` |

### Depth 15 · `depth_15`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Events demand more” leaves cost types and increases implicit. | VAGUE | `scripts/depth_rules.gd:111`, `scripts/depth_rules.gd:118` | Compare a 5-Health cost, 2-max-Health cost and 25-Ember cost at Depth 15. | They become 6 Health, 3 max Health and 35 Embers in that order. | New Descent Depth modifier list (absent from txt46) | `depth_15 modifier` |

### Depth 16 · `depth_16`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Charges more” leaves the affected service and increase implicit. | VAGUE | `scripts/depth_rules.gd:114`, `scripts/run_engine.gd:1425`, `scripts/run_engine.gd:1651` | Compare a 25-Ember stock purchase and the initial spell purge at Depth 16. | The purchase becomes 30 and the purge remains 50. | New Descent Depth modifier list (absent from txt46) | `depth_16 modifier` |

### Depth 17 · `depth_17`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Act sooner” leaves the class, initiative delta and cap implicit. | VAGUE | `scripts/depth_rules.gd:77` | Compare regular base initiative 6 and 3 and Guardian helper base initiative 6. | They become 5, 3 and 6 in that order. | New Descent Depth modifier list (absent from txt46) | `depth_17 modifier` |

### Depth 18 · `depth_18`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Fatigue bites deeper” leaves the damage amount implicit. | VAGUE | `scripts/combat_engine.gd:670` | Compare fatigue base damage before and at Depth 18. | Starting fatigue damage increases from 2 to 3. | New Descent Depth modifier list (absent from txt46) | `depth_18 modifier` |

### Depth 19 · `depth_19`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Another follower” leaves placement and starting roster limits implicit. | VAGUE | `scripts/room_generator.gd:326`, `scripts/room_generator.gd:336` | Exercise a Guardian layout that has already reached the starter cap. | The generator adds a helper candidate and the cap can trim that candidate before combat. | New Descent Depth modifier list (absent from txt46) | `depth_19 modifier` |

### Depth 20 · `depth_20`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| “Enraged” does not identify which stats or amounts change. | VAGUE | `scripts/depth_rules.gd:52`, `scripts/depth_rules.gd:62` | Compare Noctyrax and Iskaldra with 41 base Health at Depth 20. | Noctyrax starts at 57 Health and has a total +4 damage modifier, while Iskaldra starts at 45 Health. | New Descent Depth modifier list (absent from txt46) | `depth_20 modifier` |

### Scavenger stock and prices · `scavenger_prices`

| Claim | Verdict | Evidence | Breaking case | Actual behaviour | Surfaces | Witness |
| --- | --- | --- | --- | --- | --- | --- |
| The amount quoted is the amount paid. | FALSE | `scripts/run_engine.gd:1651`, `scripts/run_engine.gd:1662`, `scripts/scavenger_shop_view.gd:1269` | Buy the Iron Cleaver on the first Scavenger visit with Debt. | The shop projects no surcharge and settles 150% of its ordinary depth-adjusted price. | Opening Boon Debt copy explains the actual surcharge, Scavenger Buy action and affordability tooltip, Scavenger offer, Scavenger shelf price tag | `scavenger_prices d0_debttrue, scavenger_prices d16_debttrue` |

## Claim ledger

### Training Sword · `training_sword`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Weapon. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `training_sword tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `training_sword tooltip_and_equip` |
| The Quick Stab thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `training_sword tooltip_and_equip` |
| The Whirlwind Slash thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `training_sword tooltip_and_equip` |
| The Bloody Lunge thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `training_sword tooltip_and_equip` |

### Iron Cleaver · `iron_cleaver`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Weapon. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `iron_cleaver tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `iron_cleaver tooltip_and_equip` |
| The Cleaver Hack thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `iron_cleaver tooltip_and_equip` |
| The Cleaver Sweep thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `iron_cleaver tooltip_and_equip` |
| The Butcher Chop thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `iron_cleaver tooltip_and_equip` |

### Duelist Rapier · `duelist_rapier`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Weapon. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `duelist_rapier tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `duelist_rapier tooltip_and_equip` |
| The Riposte Lunge thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `duelist_rapier tooltip_and_equip` |
| The Parry Rhythm thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `duelist_rapier tooltip_and_equip` |
| The Needle Thrust thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `duelist_rapier tooltip_and_equip` |

### Grave Greatsword · `grave_greatsword`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Weapon. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `grave_greatsword tooltip_and_equip` |
| Tooltip rarity header shows Epic. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `grave_greatsword tooltip_and_equip` |
| The Grave Cleave thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `grave_greatsword tooltip_and_equip` |
| The Blood Price thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `grave_greatsword tooltip_and_equip` |
| The Tombsplitter thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `grave_greatsword tooltip_and_equip` |

### Splintered Shield · `splintered_shield`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Offhand. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `splintered_shield tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `splintered_shield tooltip_and_equip` |
| The Brace thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `splintered_shield tooltip_and_equip` |
| The Guarded Step thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `splintered_shield tooltip_and_equip` |

### Ward-Kite · `ward_kite`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Offhand. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `ward_kite tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `ward_kite tooltip_and_equip` |
| The Kite Bash thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `ward_kite tooltip_and_equip` |
| The Warded Advance thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `ward_kite tooltip_and_equip` |

### Chain Guard · `chain_guard`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Offhand. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `chain_guard tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `chain_guard tooltip_and_equip` |
| The Chain Catch thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `chain_guard tooltip_and_equip` |
| The Chain Lock thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `chain_guard tooltip_and_equip` |

### Mirror Guard · `mirror_guard`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Offhand. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `mirror_guard tooltip_and_equip` |
| Tooltip rarity header shows Epic. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `mirror_guard tooltip_and_equip` |
| The Mirror Feint thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `mirror_guard tooltip_and_equip` |
| The Mirror Flash thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `mirror_guard tooltip_and_equip` |

### Patched Cloak · `patched_cloak`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Armor. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `patched_cloak tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `patched_cloak tooltip_and_equip` |
| The Patch Up thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `patched_cloak tooltip_and_equip` |
| The Shadow Step thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `patched_cloak tooltip_and_equip` |

### Boiled Leather · `boiled_leather`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Armor. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `boiled_leather tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `boiled_leather tooltip_and_equip` |
| The Leather Roll thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `boiled_leather tooltip_and_equip` |
| The Cinch Straps thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `boiled_leather tooltip_and_equip` |

### Glassbone Cuirass · `glassbone_cuirass`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Armor. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `glassbone_cuirass tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `glassbone_cuirass tooltip_and_equip` |
| The Glassbone Guard thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `glassbone_cuirass tooltip_and_equip` |
| The Glass Mending thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `glassbone_cuirass tooltip_and_equip` |

### Undertaker Plate · `undertaker_plate`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Armor. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `undertaker_plate tooltip_and_equip` |
| Tooltip rarity header shows Epic. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `undertaker_plate tooltip_and_equip` |
| The Undertaker Stand thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `undertaker_plate tooltip_and_equip` |
| The Coffin Brace thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `undertaker_plate tooltip_and_equip` |

### Skirmisher Boots · `skirmisher_boots`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Boots. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `skirmisher_boots tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `skirmisher_boots tooltip_and_equip` |
| The Sidestep Slash thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `skirmisher_boots tooltip_and_equip` |
| The Low Sweep thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `skirmisher_boots tooltip_and_equip` |

### Dust Tabi · `dust_tabi`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Boots. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `dust_tabi tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `dust_tabi tooltip_and_equip` |
| The Dust Skip thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `dust_tabi tooltip_and_equip` |
| The Dust Glide thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `dust_tabi tooltip_and_equip` |

### Trapdoor Spurs · `trapdoor_spurs`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Boots. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `trapdoor_spurs tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `trapdoor_spurs tooltip_and_equip` |
| The Spur Vault thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `trapdoor_spurs tooltip_and_equip` |
| The Spur Trip thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `trapdoor_spurs tooltip_and_equip` |

### Gravewind Soles · `gravewind_soles`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Boots. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `gravewind_soles tooltip_and_equip` |
| Tooltip rarity header shows Epic. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `gravewind_soles tooltip_and_equip` |
| The Gravewind Step thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `gravewind_soles tooltip_and_equip` |
| The Gravewind Gate thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `gravewind_soles tooltip_and_equip` |

### Cracked Lantern · `cracked_lantern`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Trinket. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `cracked_lantern tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `cracked_lantern tooltip_and_equip` |
| The Lantern Shot thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `cracked_lantern tooltip_and_equip` |

### Ember Pendant · `ember_pendant`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Trinket. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `ember_pendant tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `ember_pendant tooltip_and_equip` |
| The Ember Tithe thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `ember_pendant tooltip_and_equip` |

### Clockwork Arrowhead · `clockwork_arrowhead`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Trinket. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `clockwork_arrowhead tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `clockwork_arrowhead tooltip_and_equip` |
| The Clockwork Mark thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `clockwork_arrowhead tooltip_and_equip` |

### Sealed Cyclone · `sealed_cyclone`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Trinket. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `sealed_cyclone tooltip_and_equip` |
| Tooltip rarity header shows Legendary. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `sealed_cyclone tooltip_and_equip` |
| The Unsealed Gale thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `sealed_cyclone tooltip_and_equip` |

### Sawtooth Knife · `sawtooth_knife`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Weapon. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `sawtooth_knife tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `sawtooth_knife tooltip_and_equip` |
| The Sawtooth Rake thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `sawtooth_knife tooltip_and_equip` |
| The Serrated Slip thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `sawtooth_knife tooltip_and_equip` |
| The Backhand Nick thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `sawtooth_knife tooltip_and_equip` |

### Stormstring Bow · `stormstring_bow`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Weapon. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `stormstring_bow tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `stormstring_bow tooltip_and_equip` |
| The Stormstring Shot thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `stormstring_bow tooltip_and_equip` |
| The Forked Nock thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `stormstring_bow tooltip_and_equip` |
| The Far Draw thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `stormstring_bow tooltip_and_equip` |

### Hookspine Halberd · `hookspine_halberd`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Weapon. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `hookspine_halberd tooltip_and_equip` |
| Tooltip rarity header shows Epic. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `hookspine_halberd tooltip_and_equip` |
| The Hookspine Reap thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `hookspine_halberd tooltip_and_equip` |
| The Sweeping Haft thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `hookspine_halberd tooltip_and_equip` |
| The Hook and Hold thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `hookspine_halberd tooltip_and_equip` |

### Phoenix Brand · `phoenix_brand`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Weapon. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `phoenix_brand tooltip_and_equip` |
| Tooltip rarity header shows Legendary. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `phoenix_brand tooltip_and_equip` |
| The Phoenix Cleave thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `phoenix_brand tooltip_and_equip` |
| The Ember Guard thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `phoenix_brand tooltip_and_equip` |
| The Rekindle Edge thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `phoenix_brand tooltip_and_equip` |

### Buckler of Nails · `buckler_of_nails`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Offhand. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `buckler_of_nails tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `buckler_of_nails tooltip_and_equip` |
| The Nail Parry thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `buckler_of_nails tooltip_and_equip` |
| The Spike Check thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `buckler_of_nails tooltip_and_equip` |

### Lodestone Buckler · `lodestone_buckler`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Offhand. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `lodestone_buckler tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `lodestone_buckler tooltip_and_equip` |
| The Lodestone Reversal thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `lodestone_buckler tooltip_and_equip` |
| The Polar Guard thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `lodestone_buckler tooltip_and_equip` |

### Witchglass Aegis · `witchglass_aegis`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Offhand. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `witchglass_aegis tooltip_and_equip` |
| Tooltip rarity header shows Epic. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `witchglass_aegis tooltip_and_equip` |
| The Witchglass Double thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `witchglass_aegis tooltip_and_equip` |
| The Reflected Threat thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `witchglass_aegis tooltip_and_equip` |

### Sunken Anchor · `sunken_anchor`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Offhand. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `sunken_anchor tooltip_and_equip` |
| Tooltip rarity header shows Legendary. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `sunken_anchor tooltip_and_equip` |
| The Anchor Slam thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `sunken_anchor tooltip_and_equip` |
| The Undertow Guard thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `sunken_anchor tooltip_and_equip` |

### Stitcher Apron · `stitcher_apron`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Armor. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `stitcher_apron tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `stitcher_apron tooltip_and_equip` |
| The Field Suture thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `stitcher_apron tooltip_and_equip` |
| The Unpick thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `stitcher_apron tooltip_and_equip` |

### Cinderweave Mail · `cinderweave_mail`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Armor. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `cinderweave_mail tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `cinderweave_mail tooltip_and_equip` |
| The Cinderweave Guard thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `cinderweave_mail tooltip_and_equip` |
| The Cinder Patch thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `cinderweave_mail tooltip_and_equip` |

### Rimeplate Harness · `rimeplate_harness`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Armor. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `rimeplate_harness tooltip_and_equip` |
| Tooltip rarity header shows Epic. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `rimeplate_harness tooltip_and_equip` |
| The Rimeplate Lock thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `rimeplate_harness tooltip_and_equip` |
| The Hoarfrost Shell thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `rimeplate_harness tooltip_and_equip` |

### Voidsilk Carapace · `voidsilk_carapace`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Armor. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `voidsilk_carapace tooltip_and_equip` |
| Tooltip rarity header shows Legendary. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `voidsilk_carapace tooltip_and_equip` |
| The Voidsilk Molt thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `voidsilk_carapace tooltip_and_equip` |
| The Empty Husk thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `voidsilk_carapace tooltip_and_equip` |

### Hobnail Grips · `hobnail_grips`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Boots. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `hobnail_grips tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `hobnail_grips tooltip_and_equip` |
| The Hobnail Drive thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `hobnail_grips tooltip_and_equip` |
| The Heel Stomp thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `hobnail_grips tooltip_and_equip` |

### Static Spurs · `static_spurs`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Boots. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `static_spurs tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `static_spurs tooltip_and_equip` |
| The Static Pivot thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `static_spurs tooltip_and_equip` |
| The Spur Spark thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `static_spurs tooltip_and_equip` |

### Cloudstep Sandals · `cloudstep_sandals`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Boots. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `cloudstep_sandals tooltip_and_equip` |
| Tooltip rarity header shows Epic. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `cloudstep_sandals tooltip_and_equip` |
| The Cloudstep Loop thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `cloudstep_sandals tooltip_and_equip` |
| The Zephyr Feint thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `cloudstep_sandals tooltip_and_equip` |

### Worldroot Greaves · `worldroot_greaves`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Boots. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `worldroot_greaves tooltip_and_equip` |
| Tooltip rarity header shows Legendary. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `worldroot_greaves tooltip_and_equip` |
| The Worldroot Stride thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `worldroot_greaves tooltip_and_equip` |
| The Rooted Kick thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `worldroot_greaves tooltip_and_equip` |

### Bone Dice · `bone_dice`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Trinket. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `bone_dice tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `bone_dice tooltip_and_equip` |
| The Loaded Toss thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `bone_dice tooltip_and_equip` |
| The Snake Eyes thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `bone_dice tooltip_and_equip` |

### Rime Locket · `rime_locket`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Trinket. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `rime_locket tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `rime_locket tooltip_and_equip` |
| The Locket Chill thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `rime_locket tooltip_and_equip` |
| The Kept Breath thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `rime_locket tooltip_and_equip` |

### Ember Hourglass · `ember_hourglass`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Trinket. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `ember_hourglass tooltip_and_equip` |
| Tooltip rarity header shows Epic. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `ember_hourglass tooltip_and_equip` |
| The Borrowed Spark thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `ember_hourglass tooltip_and_equip` |
| The Cinder Second thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `ember_hourglass tooltip_and_equip` |

### Crown of Thorns · `crown_of_thorns`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Trinket. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `crown_of_thorns tooltip_and_equip` |
| Tooltip rarity header shows Legendary. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `crown_of_thorns tooltip_and_equip` |
| The Thorn Crown Pact thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `crown_of_thorns tooltip_and_equip` |
| The Royal Bramble thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `crown_of_thorns tooltip_and_equip` |

### Windlass Repeater · `windlass_repeater`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Weapon. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `windlass_repeater tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `windlass_repeater tooltip_and_equip` |
| The Windlass Volley thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `windlass_repeater tooltip_and_equip` |
| The Crank Reload thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `windlass_repeater tooltip_and_equip` |
| The Pinning Quarrel thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `windlass_repeater tooltip_and_equip` |

### War-Dancer Sash · `war_dancer_sash`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Trinket. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `war_dancer_sash tooltip_and_equip` |
| Tooltip rarity header shows Epic. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `war_dancer_sash tooltip_and_equip` |
| The Blade Dance thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `war_dancer_sash tooltip_and_equip` |
| The Gathering Rhythm thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `war_dancer_sash tooltip_and_equip` |

### Glacial Bulwark · `glacial_bulwark`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Offhand. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `glacial_bulwark tooltip_and_equip` |
| Tooltip rarity header shows Epic. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `glacial_bulwark tooltip_and_equip` |
| The Hoarfrost Wall thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `glacial_bulwark tooltip_and_equip` |
| The Cold Shoulder thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `glacial_bulwark tooltip_and_equip` |

### Pilgrim Vestments · `pilgrim_vestments`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Armor. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `pilgrim_vestments tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `pilgrim_vestments tooltip_and_equip` |
| The Vigil thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `pilgrim_vestments tooltip_and_equip` |
| The Blessed Salve thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `pilgrim_vestments tooltip_and_equip` |

### Geode Charm · `geode_charm`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Trinket. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `geode_charm tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `geode_charm tooltip_and_equip` |
| The Geode thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `geode_charm tooltip_and_equip` |

### Doppel Doll · `doppel_doll`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Trinket. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `doppel_doll tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `doppel_doll tooltip_and_equip` |
| The Straw Double thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `doppel_doll tooltip_and_equip` |

### War Maul · `war_maul`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Weapon. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `war_maul tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `war_maul tooltip_and_equip` |
| The Crushing Blow thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `war_maul tooltip_and_equip` |
| The Haft Shove thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `war_maul tooltip_and_equip` |
| The Overhead Smash thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `war_maul tooltip_and_equip` |

### Hunting Spear · `hunting_spear`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Weapon. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `hunting_spear tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `hunting_spear tooltip_and_equip` |
| The Spear Thrust thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `hunting_spear tooltip_and_equip` |
| The Brace the Spear thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `hunting_spear tooltip_and_equip` |
| The Hurl Spear thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `hunting_spear tooltip_and_equip` |

### Tinker's Knives · `tinkers_knives`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Weapon. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `tinkers_knives tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `tinkers_knives tooltip_and_equip` |
| The Ricochet Knife thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `tinkers_knives tooltip_and_equip` |
| The Fan of Knives thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `tinkers_knives tooltip_and_equip` |
| The Palm Blade thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `tinkers_knives tooltip_and_equip` |

### Dawnlight Censer · `dawnlight_censer`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Weapon. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `dawnlight_censer tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `dawnlight_censer tooltip_and_equip` |
| The Censer Swing thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `dawnlight_censer tooltip_and_equip` |
| The Hallowed Strike thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `dawnlight_censer tooltip_and_equip` |
| The Incense Haze thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `dawnlight_censer tooltip_and_equip` |

### Galewhip · `galewhip`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Weapon. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `galewhip tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `galewhip tooltip_and_equip` |
| The Lash thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `galewhip tooltip_and_equip` |
| The Crack the Whip thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `galewhip tooltip_and_equip` |
| The Snare Coil thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `galewhip tooltip_and_equip` |

### Parrying Dagger · `parrying_dagger`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Offhand. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `parrying_dagger tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `parrying_dagger tooltip_and_equip` |
| The Deflect thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `parrying_dagger tooltip_and_equip` |
| The Main-Gauche thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `parrying_dagger tooltip_and_equip` |

### Sunward Targe · `sunward_targe`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Offhand. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `sunward_targe tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `sunward_targe tooltip_and_equip` |
| The Sun Flash thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `sunward_targe tooltip_and_equip` |
| The Blinding Bash thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `sunward_targe tooltip_and_equip` |

### Basalt Pavise · `basalt_pavise`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Offhand. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `basalt_pavise tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `basalt_pavise tooltip_and_equip` |
| The Plant Pavise thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `basalt_pavise tooltip_and_equip` |
| The Stonewall Stance thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `basalt_pavise tooltip_and_equip` |

### Thornmail · `thornmail`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Armor. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `thornmail tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `thornmail tooltip_and_equip` |
| The Barbed Mail thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `thornmail tooltip_and_equip` |
| The Bristle thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `thornmail tooltip_and_equip` |

### Stormweave Robe · `stormweave_robe`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Armor. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `stormweave_robe tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `stormweave_robe tooltip_and_equip` |
| The Static Mantle thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `stormweave_robe tooltip_and_equip` |
| The Galvanize thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `stormweave_robe tooltip_and_equip` |

### Ironshod Sabatons · `ironshod_sabatons`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Boots. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `ironshod_sabatons tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `ironshod_sabatons tooltip_and_equip` |
| The Iron Wheel thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `ironshod_sabatons tooltip_and_equip` |
| The Headlong thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `ironshod_sabatons tooltip_and_equip` |

### Monk's Wraps · `monks_wraps`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Boots. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `monks_wraps tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `monks_wraps tooltip_and_equip` |
| The Flowing Step thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `monks_wraps tooltip_and_equip` |
| The Palm Strike thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `monks_wraps tooltip_and_equip` |

### Stormglass Orb · `stormglass_orb`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Trinket. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `stormglass_orb tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `stormglass_orb tooltip_and_equip` |
| The Charged Orb thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `stormglass_orb tooltip_and_equip` |

### Gambler's Watch · `gamblers_watch`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Trinket. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `gamblers_watch tooltip_and_equip` |
| Tooltip rarity header shows Epic. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `gamblers_watch tooltip_and_equip` |
| The Stolen Moment thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `gamblers_watch tooltip_and_equip` |
| The Reprise thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `gamblers_watch tooltip_and_equip` |

### Oathstone · `oathstone`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Trinket. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `oathstone tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `oathstone tooltip_and_equip` |
| The Sworn Oath thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `oathstone tooltip_and_equip` |

### Tourney Lance · `tourney_lance`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Weapon. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `tourney_lance tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `tourney_lance tooltip_and_equip` |
| The Couched Lance thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `tourney_lance tooltip_and_equip` |
| The Joust thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `tourney_lance tooltip_and_equip` |
| The Unhorse thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `tourney_lance tooltip_and_equip` |

### Rimebite Hatchet · `rimebite_hatchet`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Weapon. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `rimebite_hatchet tooltip_and_equip` |
| Tooltip rarity header shows Epic. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `rimebite_hatchet tooltip_and_equip` |
| The Rime Hack thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `rimebite_hatchet tooltip_and_equip` |
| The Frozen Bite thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `rimebite_hatchet tooltip_and_equip` |
| The Shatter Swing thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `rimebite_hatchet tooltip_and_equip` |

### Worldbreaker · `worldbreaker`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Weapon. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `worldbreaker tooltip_and_equip` |
| Tooltip rarity header shows Legendary. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `worldbreaker tooltip_and_equip` |
| The Fault Strike thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `worldbreaker tooltip_and_equip` |
| The Raise the Anvil thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `worldbreaker tooltip_and_equip` |
| The Worldbreak thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `worldbreaker tooltip_and_equip` |

### Tower Shield · `tower_shield`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Offhand. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `tower_shield tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `tower_shield tooltip_and_equip` |
| The Shield Wall thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `tower_shield tooltip_and_equip` |
| The Shield Charge thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `tower_shield tooltip_and_equip` |

### Grapple Hook · `grapple_hook`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Offhand. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `grapple_hook tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `grapple_hook tooltip_and_equip` |
| The Grapple thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `grapple_hook tooltip_and_equip` |
| The Yank thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `grapple_hook tooltip_and_equip` |

### Quarrymail · `quarrymail`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Armor. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `quarrymail tooltip_and_equip` |
| Tooltip rarity header shows Epic. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `quarrymail tooltip_and_equip` |
| The Quarry Plating thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `quarrymail tooltip_and_equip` |
| The Shrug Off thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `quarrymail tooltip_and_equip` |

### Gale Cloak · `gale_cloak`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Armor. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `gale_cloak tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `gale_cloak tooltip_and_equip` |
| The Catch the Wind thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `gale_cloak tooltip_and_equip` |
| The Windbreak thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `gale_cloak tooltip_and_equip` |

### Frostwalkers · `frostwalkers`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Boots. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `frostwalkers tooltip_and_equip` |
| Tooltip rarity header shows Common. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `frostwalkers tooltip_and_equip` |
| The Glide thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `frostwalkers tooltip_and_equip` |
| The Rime Step thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `frostwalkers tooltip_and_equip` |

### Emberstriders · `emberstriders`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Boots. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `emberstriders tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `emberstriders tooltip_and_equip` |
| The Cinder Trail thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `emberstriders tooltip_and_equip` |
| The Hotfoot thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `emberstriders tooltip_and_equip` |

### Dawnwalkers · `dawnwalkers`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Boots. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `dawnwalkers tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `dawnwalkers tooltip_and_equip` |
| The Sunpath Stride thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `dawnwalkers tooltip_and_equip` |
| The Seek the Light thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `dawnwalkers tooltip_and_equip` |

### Headsman's Coin · `headsmans_coin`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Tooltip slot header shows Trinket. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` | `headsmans_coin tooltip_and_equip` |
| Tooltip rarity header shows Rare. | TRUE | `scripts/item_preview_builders.gd:102`, `scripts/game_data.gd:435` | `headsmans_coin tooltip_and_equip` |
| The Headsman's Toll thumbnail is a card contributed to the deck by this equipped piece. | TRUE | `scripts/item_preview_builders.gd:112`, `scripts/game_data.gd:460`, `scripts/run_deck.gd:180` | `headsmans_coin tooltip_and_equip` |

### Shared gear rules · `gear_shared`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Step on the pickup to claim it. | VAGUE | `scripts/combat_engine.gd:7926` | `gear_shared pickup` |
| Unclaimed gear crumbles when combat ends. | VAGUE | `scripts/combat_engine.gd:3532` | `gear_shared pickup` |
| Locked in combat. | VAGUE | `scripts/run_scene.gd:32892`, `scripts/run_engine.gd:1485` | `gear_shared lock` |
| Changing equipment has no passive combat stats even with a mixed loadout. | TRUE | `scripts/run_engine.gd:1524`, `scripts/combat_engine.gd:602` | `gear_shared metadata_only` |

### Reaver's Edge · `reavers_edge`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: Your Melee hits deal +1 damage to enemies. / Your Melee hits deal +2 damage to enemies. / Your Melee hits deal +3 damage to enemies. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `reavers_edge plate` |
| The bonus is for Melee attack actions. | TRUE | `scripts/combat_engine.gd:3372`, `scripts/combat_engine.gd:3393` | `reavers_edge rank1` |
| The target is an enemy. | TRUE | `scripts/combat_engine.gd:3372`, `scripts/combat_engine.gd:3393` | `reavers_edge rank1` |
| Illusion echoes do not inherit the bonus. | TRUE | `scripts/combat_engine.gd:3372`, `scripts/combat_engine.gd:3393` | `reavers_edge rank1` |
| Rank 1: +1 damage. | TRUE | `scripts/combat_engine.gd:3372`, `scripts/combat_engine.gd:3393` | `reavers_edge rank1` |
| Rank 2: +2 damage. | TRUE | `scripts/combat_engine.gd:3372`, `scripts/combat_engine.gd:3393` | `reavers_edge rank2` |
| Rank 3: +3 damage. | TRUE | `scripts/combat_engine.gd:3372`, `scripts/combat_engine.gd:3393` | `reavers_edge rank3` |

### Kindling · `kindling`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: Fire deals +1 damage to enemies. / Fire deals +2 damage to enemies. / Fire deals +3 damage to enemies. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `kindling plate` |
| The target is an enemy. | TRUE | `scripts/rite_rules.gd:142`, `scripts/combat_engine.gd:11711` | `kindling rank1` |
| Fire contact applies the bonus to enemy-owned and player-owned Fire. | TRUE | `scripts/rite_rules.gd:142`, `scripts/combat_engine.gd:11711` | `kindling rank1` |
| Rank 1: +1 damage. | TRUE | `scripts/rite_rules.gd:142`, `scripts/combat_engine.gd:11711` | `kindling rank1` |
| Rank 1 contextual Fire pop-up: “You take 2 damage entering Fire, and 3 starting on Fire. / An enemy entering Fire takes 3 damage, and an enemy starting on Fire takes 4.” | TRUE | `scripts/glossary.gd:99` | `skill_chips ground_rank1` |
| Rank 2: +2 damage. | TRUE | `scripts/rite_rules.gd:142`, `scripts/combat_engine.gd:11711` | `kindling rank2` |
| Rank 2 contextual Fire pop-up: “You take 2 damage entering Fire, and 3 starting on Fire. / An enemy entering Fire takes 4 damage, and an enemy starting on Fire takes 5.” | TRUE | `scripts/glossary.gd:99` | `skill_chips ground_rank2` |
| Rank 3: +3 damage. | TRUE | `scripts/rite_rules.gd:142`, `scripts/combat_engine.gd:11711` | `kindling rank3` |
| Rank 3 contextual Fire pop-up: “You take 2 damage entering Fire, and 3 starting on Fire. / An enemy entering Fire takes 5 damage, and an enemy starting on Fire takes 6.” | TRUE | `scripts/glossary.gd:99` | `skill_chips ground_rank3` |
| Timing of “Fire deals +N damage.” | VAGUE | `scripts/rite_rules.gd:142` | `kindling rank1` |

### Slow Burn · `slow_burn`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: Your Burst doesn't destroy Fire. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `slow_burn plate` |
| The trigger is the hero's Burst that uses Fire as fuel. | TRUE | `scripts/combat_engine.gd:12123`, `scripts/combat_engine.gd:12138`, `scripts/combat_engine.gd:12145` | `slow_burn fuel` |
| The existing Fire fuel is preserved. | TRUE | `scripts/combat_engine.gd:12123`, `scripts/combat_engine.gd:12138`, `scripts/combat_engine.gd:12145` | `slow_burn fuel` |

### Firestorm · `firestorm`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: Whenever an enemy dies on Fire, place Fire on each adjacent tile except yours. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `firestorm plate` |
| An enemy must die while on Fire. | TRUE | `scripts/combat_skill_rules.gd:62`, `scripts/combat_skill_rules.gd:109`, `scripts/combat_engine.gd:4919` | `firestorm death_spread` |
| The hero's tile is excluded. | TRUE | `scripts/combat_skill_rules.gd:62`, `scripts/combat_skill_rules.gd:109`, `scripts/combat_engine.gd:4919` | `firestorm death_spread` |
| Propagation uses side adjacency to the enemy footprint and excludes diagonals. | TRUE | `scripts/combat_skill_rules.gd:62`, `scripts/combat_skill_rules.gd:109`, `scripts/combat_engine.gd:4919` | `firestorm death_spread` |
| Every adjacent tile except the hero's receives Fire. | FALSE | `scripts/combat_skill_rules.gd:62`, `scripts/board_surface_rules.gd:89` | `firestorm death_spread` |

### Conductor · `conductor`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: Your Chain reaches +1 tile. / Your Chain reaches +2 tiles. / Your Chain reaches +3 tiles. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `conductor plate` |
| Only player Chain gets the added reach. | TRUE | `scripts/combat_engine.gd:3377`, `scripts/combat_engine.gd:11938` | `conductor rank1` |
| A payload without Chain does not gain Chain. | TRUE | `scripts/combat_engine.gd:3377`, `scripts/combat_engine.gd:11938` | `conductor rank1` |
| Rank 1: +1 tiles of reach between links. | TRUE | `scripts/combat_engine.gd:3377`, `scripts/combat_engine.gd:11938` | `conductor rank1` |
| Rank 1 projects the Chain bonus into the combat card chip. | TRUE | `scripts/card_display_overrides.gd:225` | `skill_chips rank1` |
| Rank 2: +2 tiles of reach between links. | TRUE | `scripts/combat_engine.gd:3377`, `scripts/combat_engine.gd:11938` | `conductor rank2` |
| Rank 2 projects the Chain bonus into the combat card chip. | TRUE | `scripts/card_display_overrides.gd:225` | `skill_chips rank2` |
| Rank 3: +3 tiles of reach between links. | TRUE | `scripts/combat_engine.gd:3377`, `scripts/combat_engine.gd:11938` | `conductor rank3` |
| Rank 3 projects the Chain bonus into the combat card chip. | TRUE | `scripts/card_display_overrides.gd:225` | `skill_chips rank3` |

### Live Ground · `live_ground`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: Your Chain uses any ground as relays. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `live_ground plate` |
| The trigger is player Chain with positive reach. | TRUE | `scripts/combat_skill_rules.gd:177`, `scripts/combat_engine.gd:11938`, `scripts/combat_engine.gd:11954` | `live_ground relays` |
| Electrified, Fire, Ice and Rubble are relay ground. Ordinary floor is not. | TRUE | `scripts/combat_skill_rules.gd:177`, `scripts/combat_engine.gd:11938`, `scripts/combat_engine.gd:11954` | `live_ground relays` |
| “Any ground” resolves to a relay set. | VAGUE | `scripts/combat_skill_rules.gd:177`, `scripts/combat_engine.gd:11944` | `live_ground relays` |

### Thunderhead · `thunderhead`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: At the start of your turn, each enemy on Electrified takes 3 damage. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `thunderhead plate` |
| The timing is the start of the hero's turn. | TRUE | `scripts/combat_skill_rules.gd:183`, `scripts/combat_skill_rules.gd:194`, `scripts/combat_skill_rules.gd:205` | `thunderhead activation` |
| Eligible targets are enemies on Electrified ground. | TRUE | `scripts/combat_skill_rules.gd:183`, `scripts/combat_skill_rules.gd:194`, `scripts/combat_skill_rules.gd:205` | `thunderhead activation` |
| The payload is 3 damage per eligible enemy. | TRUE | `scripts/combat_skill_rules.gd:183`, `scripts/combat_skill_rules.gd:194`, `scripts/combat_skill_rules.gd:205` | `thunderhead activation` |
| At the start of every qualifying turn the skill deals damage. | FALSE | `scripts/combat_skill_rules.gd:194`, `scripts/shock_rules.gd:41` | `thunderhead activation` |

### Battering Wind · `battering_wind`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: Your Collisions deal +1 damage to enemies per unmoved tile. / Your Collisions deal +2 damage to enemies per unmoved tile. / Your Collisions deal +3 damage to enemies per unmoved tile. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `battering_wind plate` |
| The bonus is limited to hero-owned forced collisions. | TRUE | `scripts/combat_skill_rules.gd:77`, `scripts/combat_skill_rules.gd:84`, `scripts/forced_relic_rules.gd:131` | `battering_wind rank1` |
| The amount is per tile of movement that was blocked. | TRUE | `scripts/combat_skill_rules.gd:77`, `scripts/combat_skill_rules.gd:84`, `scripts/forced_relic_rules.gd:131` | `battering_wind rank1` |
| Rank 1: +1 damage per unmoved tile. | TRUE | `scripts/combat_skill_rules.gd:77`, `scripts/combat_skill_rules.gd:84`, `scripts/forced_relic_rules.gd:131` | `battering_wind rank1` |
| Rank 1 contextual Collision pop-up: “A blocked Push or Pull deals 2 damage per unmoved tile to the mover and blocker. / Your Collisions deal 3 damage to enemies per unmoved tile.” | TRUE | `scripts/glossary.gd:99` | `skill_chips ground_rank1` |
| Rank 2: +2 damage per unmoved tile. | TRUE | `scripts/combat_skill_rules.gd:77`, `scripts/combat_skill_rules.gd:84`, `scripts/forced_relic_rules.gd:131` | `battering_wind rank2` |
| Rank 2 contextual Collision pop-up: “A blocked Push or Pull deals 2 damage per unmoved tile to the mover and blocker. / Your Collisions deal 4 damage to enemies per unmoved tile.” | TRUE | `scripts/glossary.gd:99` | `skill_chips ground_rank2` |
| Rank 3: +3 damage per unmoved tile. | TRUE | `scripts/combat_skill_rules.gd:77`, `scripts/combat_skill_rules.gd:84`, `scripts/forced_relic_rules.gd:131` | `battering_wind rank3` |
| Rank 3 contextual Collision pop-up: “A blocked Push or Pull deals 2 damage per unmoved tile to the mover and blocker. / Your Collisions deal 5 damage to enemies per unmoved tile.” | TRUE | `scripts/glossary.gd:99` | `skill_chips ground_rank3` |
| Who owns “Your Collisions.” | VAGUE | `scripts/combat_skill_rules.gd:77`, `scripts/combat_skill_rules.gd:84` | `battering_wind rank1` |

### Off Balance · `off_balance`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: Your Collisions also Stagger each enemy that collides by 4. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `off_balance plate` |
| Hero-owned collisions trigger the effect. | TRUE | `scripts/combat_skill_rules.gd:142`, `scripts/card_keyword_rules.gd:208` | `off_balance participants` |
| The moving enemy and each enemy blocker are eligible. | TRUE | `scripts/combat_skill_rules.gd:142`, `scripts/card_keyword_rules.gd:208` | `off_balance participants` |
| The hook applies Stagger 4 before the usual Stagger resistance and turn cap. | TRUE | `scripts/combat_skill_rules.gd:142`, `scripts/card_keyword_rules.gd:208` | `off_balance participants` |

### Stormwall · `stormwall`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: At the start of your turn, Push each adjacent enemy 1 tile. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `stormwall plate` |
| The Push happens at the start of the hero's turn. | TRUE | `scripts/combat_skill_rules.gd:225`, `scripts/combat_skill_rules.gd:240` | `stormwall activation` |
| The target is a side-adjacent enemy. | TRUE | `scripts/combat_skill_rules.gd:225`, `scripts/combat_skill_rules.gd:240` | `stormwall activation` |
| The Push requests 1 tile. | TRUE | `scripts/combat_skill_rules.gd:225`, `scripts/combat_skill_rules.gd:240` | `stormwall activation` |

### Granite · `granite`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: Whenever you gain Stoneskin, gain 1 more. / Whenever you gain Stoneskin, gain 2 more. / Whenever you gain Stoneskin, gain 3 more. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `granite plate` |
| The owner gains the bonus when gaining positive Stoneskin. | TRUE | `scripts/combat_engine.gd:3383`, `scripts/rite_rules.gd:189` | `granite rank1` |
| Rank 1: 1 more Stoneskin. | TRUE | `scripts/combat_engine.gd:3383`, `scripts/rite_rules.gd:189` | `granite rank1` |
| Rank 1 projects the Stoneskin bonus into the combat card chip. | TRUE | `scripts/card_display_overrides.gd:225` | `skill_chips rank1` |
| Rank 2: 2 more Stoneskin. | TRUE | `scripts/combat_engine.gd:3383`, `scripts/rite_rules.gd:189` | `granite rank2` |
| Rank 2 projects the Stoneskin bonus into the combat card chip. | TRUE | `scripts/card_display_overrides.gd:225` | `skill_chips rank2` |
| Rank 3: 3 more Stoneskin. | TRUE | `scripts/combat_engine.gd:3383`, `scripts/rite_rules.gd:189` | `granite rank3` |
| Rank 3 projects the Stoneskin bonus into the combat card chip. | TRUE | `scripts/card_display_overrides.gd:225` | `skill_chips rank3` |

### Rockfall · `rockfall`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: Whenever an Outcrop you raised is destroyed, deal 5 damage to each adjacent enemy. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `rockfall plate` |
| The trigger is destruction of an Outcrop raised by the hero. | TRUE | `scripts/combat_engine.gd:5158`, `scripts/combat_skill_rules.gd:164` | `rockfall raised_terrain` |
| The target area consists of side-adjacent enemies. | TRUE | `scripts/combat_engine.gd:5158`, `scripts/combat_skill_rules.gd:164` | `rockfall raised_terrain` |
| The damage payload is 5. | TRUE | `scripts/combat_engine.gd:5158`, `scripts/combat_skill_rules.gd:164` | `rockfall raised_terrain` |

### Living Rock · `living_rock`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: While you have Stoneskin, you have Retaliate 3. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `living_rock plate` |
| Positive Stoneskin is the condition. | TRUE | `scripts/combat_skill_rules.gd:137`, `scripts/retaliate_rules.gd:58` | `living_rock stoneskin` |
| The skill contributes Retaliate 3. | TRUE | `scripts/combat_skill_rules.gd:137`, `scripts/retaliate_rules.gd:58` | `living_rock stoneskin` |

### Lamplight · `lamplight`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: Your Light reaches +1 tile. / Your Light reaches +2 tiles. / Your Light reaches +3 tiles. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `lamplight plate` |
| The increased radius belongs to player-owned Light. | TRUE | `scripts/combat_engine.gd:5271`, `scripts/combat_engine.gd:6766` | `lamplight rank1` |
| Light coverage uses tile distance from its source. | TRUE | `scripts/combat_engine.gd:5271`, `scripts/combat_engine.gd:6766` | `lamplight rank1` |
| Rank 1: +1 tiles of reach. | TRUE | `scripts/combat_engine.gd:5271`, `scripts/combat_engine.gd:6766` | `lamplight rank1` |
| Rank 1 projects the Light bonus into the combat card chip. | TRUE | `scripts/card_display_overrides.gd:225` | `skill_chips rank1` |
| Rank 2: +2 tiles of reach. | TRUE | `scripts/combat_engine.gd:5271`, `scripts/combat_engine.gd:6766` | `lamplight rank2` |
| Rank 2 projects the Light bonus into the combat card chip. | TRUE | `scripts/card_display_overrides.gd:225` | `skill_chips rank2` |
| Rank 3: +3 tiles of reach. | TRUE | `scripts/combat_engine.gd:5271`, `scripts/combat_engine.gd:6766` | `lamplight rank3` |
| Rank 3 projects the Light bonus into the combat card chip. | TRUE | `scripts/card_display_overrides.gd:225` | `skill_chips rank3` |

### Afterimage · `afterimage`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: The first time you Blink each turn, leave Illusion 2 on the tile you left. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `afterimage plate` |
| The first Blink per turn triggers the skill. | TRUE | `scripts/combat_engine.gd:1398`, `scripts/combat_skill_rules.gd:53`, `scripts/combat_skill_rules.gd:118` | `afterimage first_blink` |
| The ordinary origin tile gets the Illusion. | TRUE | `scripts/combat_engine.gd:1398`, `scripts/combat_skill_rules.gd:53`, `scripts/combat_skill_rules.gd:118` | `afterimage first_blink` |
| The created Illusion has 2 Health. | TRUE | `scripts/combat_engine.gd:1398`, `scripts/combat_skill_rules.gd:53`, `scripts/combat_skill_rules.gd:118` | `afterimage first_blink` |
| The first Blink leaves a new Illusion 2 at the origin. | FALSE | `scripts/combat_skill_rules.gd:14`, `scripts/combat_skill_rules.gd:118` | `afterimage compass_swap` |

### Dawn · `dawn`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: The first time an enemy dies in Light each turn, Draw 1. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `dawn plate` |
| An enemy death in Light triggers the skill even without a hero card kill. | TRUE | `scripts/combat_engine.gd:6766`, `scripts/combat_skill_rules.gd:101`, `scripts/combat_skill_rules.gd:109` | `dawn light_kills` |
| Only the first qualifying death per turn triggers it. | TRUE | `scripts/combat_engine.gd:6766`, `scripts/combat_skill_rules.gd:101`, `scripts/combat_skill_rules.gd:109` | `dawn light_kills` |
| The skill draws 1 immediately. | TRUE | `scripts/combat_engine.gd:6766`, `scripts/combat_skill_rules.gd:101`, `scripts/combat_skill_rules.gd:109` | `dawn light_kills` |

### Bitter Cold · `bitter_cold`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: Ice gives enemies +1 Expose. / Ice gives enemies +2 Expose. / Ice gives enemies +3 Expose. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `bitter_cold plate` |
| The bonus applies to enemies. | TRUE | `scripts/ice_contact_rules.gd:18`, `scripts/ice_contact_rules.gd:22` | `bitter_cold rank1` |
| Ice contact sets a minimum Expose, preserving a higher existing amount. | TRUE | `scripts/ice_contact_rules.gd:18`, `scripts/ice_contact_rules.gd:22` | `bitter_cold rank1` |
| Rank 1: +1 to the Ice Expose amount. | TRUE | `scripts/ice_contact_rules.gd:18`, `scripts/ice_contact_rules.gd:22` | `bitter_cold rank1` |
| Rank 1 contextual Ice pop-up: “Your units entering Ice or starting a turn on Ice gain Expose 2. / An enemy entering Ice or starting a turn on Ice gains Expose 3.” | TRUE | `scripts/glossary.gd:99` | `skill_chips ground_rank1` |
| Rank 2: +2 to the Ice Expose amount. | TRUE | `scripts/ice_contact_rules.gd:18`, `scripts/ice_contact_rules.gd:22` | `bitter_cold rank2` |
| Rank 2 contextual Ice pop-up: “Your units entering Ice or starting a turn on Ice gain Expose 2. / An enemy entering Ice or starting a turn on Ice gains Expose 4.” | TRUE | `scripts/glossary.gd:99` | `skill_chips ground_rank2` |
| Rank 3: +3 to the Ice Expose amount. | TRUE | `scripts/ice_contact_rules.gd:18`, `scripts/ice_contact_rules.gd:22` | `bitter_cold rank3` |
| Rank 3 contextual Ice pop-up: “Your units entering Ice or starting a turn on Ice gain Expose 2. / An enemy entering Ice or starting a turn on Ice gains Expose 5.” | TRUE | `scripts/glossary.gd:99` | `skill_chips ground_rank3` |
| “Ice gives enemies” omits the contact timing and minimum. | VAGUE | `scripts/ice_contact_rules.gd:18`, `scripts/ice_contact_rules.gd:22` | `bitter_cold rank1` |

### Creeping Frost · `creeping_frost`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: Whenever you hit an enemy on Ice, place Ice on each adjacent tile except yours. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `creeping_frost plate` |
| The enemy must be on Ice when the qualifying hit is checked. | TRUE | `scripts/combat_skill_rules.gd:87`, `scripts/combat_skill_rules.gd:93`, `scripts/combat_engine.gd:4867`, `scripts/combat_engine.gd:4926` | `creeping_frost hit_classes` |
| A hit including a lethal hit can place Ice on side-adjacent tiles. | TRUE | `scripts/combat_skill_rules.gd:87`, `scripts/combat_skill_rules.gd:93`, `scripts/combat_engine.gd:4867`, `scripts/combat_engine.gd:4926` | `creeping_frost hit_classes` |
| The hero's tile and diagonal tiles are excluded. | TRUE | `scripts/combat_skill_rules.gd:87`, `scripts/combat_skill_rules.gd:93`, `scripts/combat_engine.gd:4867`, `scripts/combat_engine.gd:4926` | `creeping_frost hit_classes` |
| “Whenever you hit” identifies which hit classes spread Ice. | VAGUE | `scripts/combat_skill_rules.gd:87`, `scripts/combat_engine.gd:4860` | `creeping_frost hit_classes, creeping_frost miss_and_reflect` |

### Deep Winter · `deep_winter`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Plate text: An enemy that enters Ice is also Immobilized. | TRUE | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` | `deep_winter plate` |
| Enemy entry contact with Ice triggers Immobilize. Start-turn contact alone does not. | TRUE | `scripts/combat_skill_rules.gd:128`, `scripts/ice_contact_rules.gd:54` | `deep_winter contact` |
| The effect is Immobilize. | TRUE | `scripts/combat_skill_rules.gd:128`, `scripts/ice_contact_rules.gd:54` | `deep_winter contact` |

### Points per level · `points_per_level`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Gain 1 skill point for each level gained after Level 1. | TRUE | `scripts/skill_tree_library.gd:92`, `scripts/progression_store.gd:1613` | `points_per_level gate` |

### Twist needs dial ranks · `twist_needs_dial_ranks`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Needs 1 rank of Kindling. The same 1-rank gate applies on each path. | TRUE | `scripts/skill_tree_library.gd:126`, `scripts/skill_tree_library.gd:130` | `twist_needs_dial_ranks gate` |

### Mastery needs dial ranks · `mastery_needs_dial_ranks`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Needs all 3 ranks of Kindling. The same 3-rank gate applies on each path. | TRUE | `scripts/skill_tree_library.gd:137` | `mastery_needs_dial_ranks gate` |

### Mastery needs twist · `mastery_needs_twist`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Needs Slow Burn. The gate is the corresponding Twist on each path. | TRUE | `scripts/skill_tree_library.gd:139` | `mastery_needs_twist gate` |

### Mastery needs points spent · `mastery_needs_points_spent`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Needs 8 points spent (7 so far). The spent threshold is checked before buying the Mastery. | TRUE | `scripts/skill_tree_library.gd:141` | `mastery_needs_points_spent gate` |

### Masteries per build · `masteries_per_build`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| ONE PER BUILD. You already have a Mastery. Reset to change it. | TRUE | `scripts/skill_tree_library.gd:104`, `scripts/skill_tree_library.gd:134`, `scripts/skill_tree_plate.gd:78` | `masteries_per_build gate` |

### Reset cost moltshards · `reset_cost_moltshards`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Reset costs 1 Moltshard and refunds the build's spent points. | TRUE | `scripts/skill_tree_plate.gd:246`, `scripts/progression_store.gd:2047` | `reset_cost_moltshards payment` |

### Demo masteries locked · `demo_masteries_locked`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Full game. Demo builds lock the Mastery tier. | TRUE | `scripts/skill_tree_library.gd:110`, `scripts/demo_build.gd:5` | `demo_masteries_locked build` |

### Fire path · `path_fire`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The screen uses the path name Fire. Authored style sentence absent from the plate: “Fire lasts, spreads and keeps burning.” | TRUE | `scripts/skill_tree_library.gd:43`, `scripts/skill_tree_view.gd:79`, `scripts/skill_tree_plate.gd:79` | `path_fire plate_heading` |

### Lightning path · `path_lightning`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The screen uses the path name Lightning. Authored style sentence absent from the plate: “Hits travel further and keep landing.” | TRUE | `scripts/skill_tree_library.gd:43`, `scripts/skill_tree_view.gd:79`, `scripts/skill_tree_plate.gd:79` | `path_lightning plate_heading` |

### Air path · `path_air`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The screen uses the path name Air. Authored style sentence absent from the plate: “Enemies go where you put them.” | TRUE | `scripts/skill_tree_library.gd:43`, `scripts/skill_tree_view.gd:79`, `scripts/skill_tree_plate.gd:79` | `path_air plate_heading` |

### Earth path · `path_earth`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The screen uses the path name Earth. Authored style sentence absent from the plate: “Stand your ground and make hitting you cost.” | TRUE | `scripts/skill_tree_library.gd:43`, `scripts/skill_tree_view.gd:79`, `scripts/skill_tree_plate.gd:79` | `path_earth plate_heading` |

### Light path · `path_light`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The screen uses the path name Light. Authored style sentence absent from the plate: “Every kill in your Light feeds the next turn.” | TRUE | `scripts/skill_tree_library.gd:43`, `scripts/skill_tree_view.gd:79`, `scripts/skill_tree_plate.gd:79` | `path_light plate_heading` |

### Ice path · `path_ice`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The screen uses the path name Ice. Authored style sentence absent from the plate: “Enemies on Ice are opened up, then pinned in place.” | TRUE | `scripts/skill_tree_library.gd:43`, `scripts/skill_tree_view.gd:79`, `scripts/skill_tree_plate.gd:79` | `path_ice plate_heading` |

### Elemental Gift · `elemental_gift`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Resolved offer sample: “Choose 1 of 3 rare Earth spells.” | TRUE | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` | `elemental_gift chosen` |
| The secondary choice adds 1 spell. | TRUE | `scripts/opening_boon_rules.gd:59`, `scripts/opening_boon_rules.gd:105`, `scripts/opening_boon_rules.gd:165` | `elemental_gift spells` |
| The roll contains 3 distinct spells. | TRUE | `scripts/opening_boon_rules.gd:59`, `scripts/opening_boon_rules.gd:105`, `scripts/opening_boon_rules.gd:165` | `elemental_gift spells` |
| Each offer belongs to the named element and rare reward-spell pool. | TRUE | `scripts/opening_boon_rules.gd:59`, `scripts/opening_boon_rules.gd:105`, `scripts/opening_boon_rules.gd:165` | `elemental_gift spells` |

### Armory · `armory`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Resolved offer sample: “Tower Shield replaces your Splintered Shield.” | TRUE | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` | `armory chosen` |
| The named rare piece replaces the named equipped starter in the same slot. | TRUE | `scripts/opening_boon_rules.gd:72`, `scripts/opening_boon_rules.gd:118`, `scripts/opening_boon_rules.gd:181` | `armory gear` |
| The displaced starter is removed from ownership, without moving it to the pack. | TRUE | `scripts/opening_boon_rules.gd:72`, `scripts/opening_boon_rules.gd:118`, `scripts/opening_boon_rules.gd:181` | `armory gear` |

### Heirloom · `heirloom`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Resolved offer sample: “Start with the Iron Cleaver you left here.” | TRUE | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` | `heirloom chosen` |
| The chosen heirloom is the saved base piece. | TRUE | `scripts/opening_boon_rules.gd:39`, `scripts/opening_boon_rules.gd:181`, `scripts/progression_store.gd:2103` | `heirloom gear` |
| The piece starts equipped in its native slot and consumes the saved heirloom. | TRUE | `scripts/opening_boon_rules.gd:39`, `scripts/opening_boon_rules.gd:181`, `scripts/progression_store.gd:2103` | `heirloom gear` |

### Purge · `purge`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Resolved offer sample: “Remove 2 starter spells.” | TRUE | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` | `purge chosen` |
| The choice removes exactly 2 starter spell instances. | TRUE | `scripts/opening_boon_rules.gd:149`, `scripts/opening_boon_rules.gd:167`, `scripts/opening_boon_rules.gd:196` | `purge removal` |
| Only starter spells currently in the deck can be selected for removal. | TRUE | `scripts/opening_boon_rules.gd:149`, `scripts/opening_boon_rules.gd:167`, `scripts/opening_boon_rules.gd:196` | `purge removal` |

### Focus · `focus`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Resolved offer sample: “Swap your 4 starter spells for 4 common Air spells.” | TRUE | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` | `focus chosen` |
| The roll is for one eligible element. | TRUE | `scripts/opening_boon_rules.gd:105`, `scripts/opening_boon_rules.gd:149`, `scripts/opening_boon_rules.gd:196` | `focus spells` |
| Each of the 4 replacement spells is common and belongs to that element. | TRUE | `scripts/opening_boon_rules.gd:105`, `scripts/opening_boon_rules.gd:149`, `scripts/opening_boon_rules.gd:196` | `focus spells` |
| The 4 starters in the resolved offer are removed before the roll enters the deck. | TRUE | `scripts/opening_boon_rules.gd:105`, `scripts/opening_boon_rules.gd:149`, `scripts/opening_boon_rules.gd:196` | `focus spells` |

### Vitality · `vitality`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Resolved offer sample: “+6 max Health.” | TRUE | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` | `vitality chosen` |
| Max Health increases by 6. | TRUE | `scripts/opening_boon_rules.gd:202` | `vitality health` |
| Current Health also rises by 6, as permitted by the new maximum. | TRUE | `scripts/opening_boon_rules.gd:202` | `vitality health` |

### Trinket · `trinket`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Resolved offer sample: “Attacks on cards that also Move or Blink deal 1 more damage per tile you moved this turn, up to 3 more.” | TRUE | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` | `trinket chosen` |
| The named common relic is awarded. Owned and exclusive relics are excluded from the roll. | TRUE | `scripts/opening_boon_rules.gd:83`, `scripts/opening_boon_rules.gd:127`, `scripts/opening_boon_rules.gd:205` | `trinket relic_health` |

### Blood Price · `blood_price`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Resolved offer sample: “Lose 5 max Health. Choose 1 of 5 rare spells.” | TRUE | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` | `blood_price chosen` |
| The chosen bargain loses 5 max Health. | TRUE | `scripts/opening_boon_rules.gd:114`, `scripts/opening_boon_rules.gd:165`, `scripts/opening_boon_rules.gd:176` | `blood_price spells` |
| The secondary choice adds exactly 1 spell. | TRUE | `scripts/opening_boon_rules.gd:114`, `scripts/opening_boon_rules.gd:165`, `scripts/opening_boon_rules.gd:176` | `blood_price spells` |
| The roll contains 5 distinct rare reward spells. | TRUE | `scripts/opening_boon_rules.gd:114`, `scripts/opening_boon_rules.gd:165`, `scripts/opening_boon_rules.gd:176` | `blood_price spells` |

### Pawned Light · `pawned_light`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Resolved offer sample: “Pay   Health in   Stoneskin first, including Health that Empower costs. Each   Health costs 2 Stoneskin. Start at half Health.” | TRUE | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` | `pawned_light chosen` |
| The named rare relic is awarded before the Health reset. | TRUE | `scripts/opening_boon_rules.gd:83`, `scripts/opening_boon_rules.gd:127`, `scripts/opening_boon_rules.gd:205` | `pawned_light relic_health` |
| The target is half of the resulting max Health. | TRUE | `scripts/opening_boon_rules.gd:83`, `scripts/opening_boon_rules.gd:127`, `scripts/opening_boon_rules.gd:205` | `pawned_light relic_health` |
| “Half Health” leaves the reference value and rounding implicit. | VAGUE | `scripts/opening_boon_rules.gd:205` | `pawned_light wounded_start, pawned_light relic_health` |

### Debt · `debt`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Resolved offer sample: “+120 Embers. Your first Scavenger visit costs 50% more.” | TRUE | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` | `debt chosen` |
| The boon gives 120 Embers. | TRUE | `scripts/opening_boon_rules.gd:209`, `scripts/opening_boon_rules.gd:219`, `scripts/opening_boon_rules.gd:226`, `scripts/run_engine.gd:1651` | `debt surcharge` |
| The surcharge attaches to the first Scavenger room. | TRUE | `scripts/opening_boon_rules.gd:209`, `scripts/opening_boon_rules.gd:219`, `scripts/opening_boon_rules.gd:226`, `scripts/run_engine.gd:1651` | `debt surcharge` |
| Purchase and purge prices charge 50% more rounded up to a whole Ember. | TRUE | `scripts/opening_boon_rules.gd:209`, `scripts/opening_boon_rules.gd:219`, `scripts/opening_boon_rules.gd:226`, `scripts/run_engine.gd:1651` | `debt surcharge` |
| Subsequent Scavenger rooms retain their ordinary prices. | TRUE | `scripts/opening_boon_rules.gd:209`, `scripts/opening_boon_rules.gd:219`, `scripts/opening_boon_rules.gd:226`, `scripts/run_engine.gd:1651` | `debt surcharge` |

### Boon dialogue · offer · `dialogue_offer`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “You'll want something in your hands down there. Choose.” · Introduces the pending choice. | TRUE | `scripts/opening_boon_flow.gd:36` | Source trace |

### Boon dialogue · taken · `dialogue_taken`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Good. Go on.” · Acknowledges an accepted offer. | TRUE | `scripts/opening_boon_flow.gd:70` | `vitality chosen` |

### Boon dialogue · declined · `dialogue_declined`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Then go with nothing.” · A declined offer applies no boon. | TRUE | `scripts/opening_boon_rules.gd:158`, `scripts/opening_boon_rules.gd:212` | `boon_decline choice` |

### Boon dialogue · decline · `dialogue_decline`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Take nothing” · Resolves the offer without taking a boon. | TRUE | `scripts/opening_boon_overlay.gd:115` | `boon_decline choice` |

### Boon dialogue · heirloom prompt · `dialogue_heirloom_prompt`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “What will you leave with me? I'll keep it until you come back down.” · The saved base piece can return on a later descent as an Heirloom offer. | TRUE | `scripts/opening_boon_rules.gd:39`, `scripts/opening_boon_rules.gd:249` | `heirloom gear` |

### Boon dialogue · leave nothing · `dialogue_leave_nothing`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave nothing” · Does not save a newly selected piece. | TRUE | `scripts/opening_boon_rules.gd:249`, `scripts/progression_store.gd:2095` | Source trace |

### Boon dialogue · heirloom confirmation · `dialogue_heirloom_confirmation`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “I'll keep it.” · Confirms the stored base piece. | TRUE | `scripts/opening_boon_rules.gd:249`, `scripts/dialogue_engine.gd:154` | `heirloom gear` |

### Boon dialogue · back · `dialogue_back`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Back” · Returns to the offer before selecting a spell. | TRUE | `scripts/opening_boon_overlay.gd:164` | Source trace |

### The Lost Cartographer · Take the purse · `lost_cartographer/embers`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Gain 30 Embers.” / “Gained 30 Embers.” · Resulting embers delta is +30. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `lost_cartographer/embers depth0` |

### The Lost Cartographer · Study the charts · `lost_cartographer/survey`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Reveal the routes up to 4 rooms ahead.” / “Revealed 11 rooms.” · The reveal follows descendants up to 4.0 rooms ahead. | TRUE | `scripts/event_rules.gd:155`, `scripts/event_rules.gd:345`, `scripts/event_rules.gd:557` | `lost_cartographer/survey depth0` |
| Depth 0 · “Reveal the routes up to 4 rooms ahead.” / “Revealed 11 rooms.” · The receipt counts 11 newly revealed rooms. | TRUE | `scripts/event_rules.gd:155`, `scripts/event_rules.gd:345`, `scripts/event_rules.gd:557` | `lost_cartographer/survey depth0` |

### The Bloodletter's Basin · Bleed into the basin · `bloodletters_basin/bleed`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 5 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `bloodletters_basin/bleed hp_above` |
| Depth 0 · “Lose 5 Health.” / “Lost 5 Health.” · Resulting hp delta is -5. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `bloodletters_basin/bleed depth0` |
| Depth 20 · “Lose 6 Health.” / “Lost 6 Health.” · Resulting hp delta is -6. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `bloodletters_basin/bleed depth20` |
| The named relic is seeded and fixed before the choice is confirmed. The pool prefers rare and excludes owned and exclusive relics. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `bloodletters_basin/bleed depth0, bloodletters_basin/bleed depth20` |
| A fallback can return another rarity or substitute Embers if no eligible relic remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `bloodletters_basin/bleed depth0, bloodletters_basin/bleed depth20` |
| Depth 0 · “Gain Overclock Coil.” / “Gained Overclock Coil.” · The exact acquired ID is overclock_coil. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:543` | `bloodletters_basin/bleed depth0` |

### The Bloodletter's Basin · Reach in · `bloodletters_basin/reach`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 2 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `bloodletters_basin/reach hp_above` |
| Depth 0 · “Lose 2 Health.” / “Lost 2 Health.” · Resulting hp delta is -2. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `bloodletters_basin/reach depth0` |
| Depth 20 · “Lose 3 Health.” / “Lost 3 Health.” · Resulting hp delta is -3. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `bloodletters_basin/reach depth20` |
| The named relic is seeded and fixed before the choice is confirmed. The pool prefers common and excludes owned and exclusive relics. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `bloodletters_basin/reach depth0, bloodletters_basin/reach depth20` |
| A fallback can return another rarity or substitute Embers if no eligible relic remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `bloodletters_basin/reach depth0, bloodletters_basin/reach depth20` |
| Depth 0 · “Gain Duelist Whetstone.” / “Gained Duelist Whetstone.” · The exact acquired ID is duelist_whetstone. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:543` | `bloodletters_basin/reach depth0` |

### The Bloodletter's Basin · Leave · `bloodletters_basin/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `bloodletters_basin/leave depth0, bloodletters_basin/leave depth20` |

### The Ossuary Gamblers · Stake 50 Embers · `ossuary_gamblers/wager_embers`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Label names the Ember stake shown for each Depth: Depth 0 “Stake 50 Embers” / Depth 20 “Stake 65 Embers” | TRUE | `scripts/event_rules.gd:115`, `scripts/depth_rules.gd:118` | `ossuary_gamblers/wager_embers depth0, ossuary_gamblers/wager_embers depth20` |
| Disabled reason: Requires 50 Embers. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `ossuary_gamblers/wager_embers embers_at_least` |
| Depth 0 · “Pay 50 Embers.” / “Paid 50 Embers.” · Resulting embers delta is -50. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `ossuary_gamblers/wager_embers depth0` |
| Depth 20 · “Pay 65 Embers.” / “Paid 65 Embers.” · Resulting embers delta is -65. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `ossuary_gamblers/wager_embers depth20` |
| The named gear is fixed before confirmation. The pool prefers rare in any eligible slot, excludes owned gear and reserves Cracked Lantern. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `ossuary_gamblers/wager_embers depth0, ossuary_gamblers/wager_embers depth20` |
| The selected gear can fall back to other rarities or substitute Embers when no eligible gear remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `ossuary_gamblers/wager_embers depth0, ossuary_gamblers/wager_embers depth20` |
| Depth 0 · “Gain Chain Guard.” / “Gained Chain Guard.” · The exact acquired ID is chain_guard. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:544` | `ossuary_gamblers/wager_embers depth0` |

### The Ossuary Gamblers · Stake a little of yourself · `ossuary_gamblers/wager_blood`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 6 max Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `ossuary_gamblers/wager_blood max_hp_above` |
| Depth 0 · “−2 max Health.” / “−2 max Health.” · Resulting max hp delta is -2. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `ossuary_gamblers/wager_blood depth0` |
| Depth 20 · “−3 max Health.” / “−3 max Health.” · Resulting max hp delta is -3. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `ossuary_gamblers/wager_blood depth20` |
| The named relic is seeded and fixed before the choice is confirmed. The pool prefers rare and excludes owned and exclusive relics. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `ossuary_gamblers/wager_blood depth0, ossuary_gamblers/wager_blood depth20` |
| A fallback can return another rarity or substitute Embers if no eligible relic remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `ossuary_gamblers/wager_blood depth0, ossuary_gamblers/wager_blood depth20` |
| Depth 0 · “Gain Widow Thread.” / “Gained Widow Thread.” · The exact acquired ID is widow_thread. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:543` | `ossuary_gamblers/wager_blood depth0` |

### The Ossuary Gamblers · Leave the circle empty · `ossuary_gamblers/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave the circle empty” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `ossuary_gamblers/leave depth0, ossuary_gamblers/leave depth20` |

### The Hanged Knight · Cut him down · `hanged_knight/cut`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The named gear is fixed before confirmation. The pool prefers rare in any eligible slot, excludes owned gear and reserves Cracked Lantern. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `hanged_knight/cut depth0, hanged_knight/cut depth20` |
| The selected gear can fall back to other rarities or substitute Embers when no eligible gear remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `hanged_knight/cut depth0, hanged_knight/cut depth20` |
| Depth 0 · “Gain Dawnlight Censer.” / “Gained Dawnlight Censer.” · The exact acquired ID is dawnlight_censer. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:544` | `hanged_knight/cut depth0` |
| Depth 0 · “Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 combats)” / “Bane: Hunted (2 combats).” · The choice activates hunted. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `hanged_knight/cut depth0` |
| Depth 0 · “Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 combats)” / “Bane: Hunted (2 combats).” · The duration is 2 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `hanged_knight/cut depth0` |

### The Hanged Knight · Take what you can reach · `hanged_knight/boots`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The named gear is fixed before confirmation. The pool prefers common in boots, excludes owned gear and reserves Cracked Lantern. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `hanged_knight/boots depth0, hanged_knight/boots depth20` |
| The selected gear can fall back to other rarities or substitute Embers when no eligible gear remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `hanged_knight/boots depth0, hanged_knight/boots depth20` |
| Depth 0 · “Gain Dust Tabi.” / “Gained Dust Tabi.” · The exact acquired ID is dust_tabi. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:544` | `hanged_knight/boots depth0` |

### The Hanged Knight · Leave him swinging · `hanged_knight/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave him swinging” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `hanged_knight/leave depth0, hanged_knight/leave depth20` |

### The Whispering Well · Drink · `whispering_well/drink`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Heal 8 Health.” / “Healed 8 Health.” · Resulting heal delta is +8. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:70`, `scripts/event_rules.gd:538` | `whispering_well/drink depth0` |
| Depth 0 · “Bane: Dread. Start each combat with 3 Expose. (3 combats)” / “Bane: Dread (3 combats).” · The choice activates dread. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `whispering_well/drink depth0` |
| Depth 0 · “Bane: Dread. Start each combat with 3 Expose. (3 combats)” / “Bane: Dread (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `whispering_well/drink depth0` |
| The result narrative says your wounds close. | FALSE | `scripts/event_rules.gd:181`, `scripts/event_rules.gd:218` | `whispering_well/drink full_health` |

### The Whispering Well · Drop Embers in · `whispering_well/ember`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires 25 Embers. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `whispering_well/ember embers_at_least` |
| Depth 0 · “Pay 25 Embers.” / “Paid 25 Embers.” · Resulting embers delta is -25. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `whispering_well/ember depth0` |
| Depth 20 · “Pay 35 Embers.” / “Paid 35 Embers.” · Resulting embers delta is -35. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `whispering_well/ember depth20` |
| The named spell goes straight into the deck. The seeded pool prefers rare and uses element section. | TRUE | `scripts/event_rules.gd:249`, `scripts/event_rules.gd:399` | `whispering_well/ember depth0, whispering_well/ember depth20` |
| Depth 0 · “Gain Icebound Chains.” / “Gained Icebound Chains.” · The exact acquired ID is icebound_chains. | TRUE | `scripts/event_rules.gd:249`, `scripts/event_rules.gd:399`, `scripts/event_rules.gd:545` | `whispering_well/ember depth0` |

### The Whispering Well · Leave · `whispering_well/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `whispering_well/leave depth0, whispering_well/leave depth20` |

### The Weeping Statue · Pry out the gem · `weeping_statue/gem`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Gain 80 Embers.” / “Gained 80 Embers.” · Resulting embers delta is +80. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `weeping_statue/gem depth0` |
| Depth 0 · “Bane: Deepening Dark. The Umbra is one stage deeper in each combat. (3 combats)” / “Bane: Deepening Dark (3 combats).” · The choice activates deepening_dark. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `weeping_statue/gem depth0` |
| Depth 0 · “Bane: Deepening Dark. The Umbra is one stage deeper in each combat. (3 combats)” / “Bane: Deepening Dark (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `weeping_statue/gem depth0` |

### The Weeping Statue · Pray beneath her · `weeping_statue/pray`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Heal 10 Health.” / “Healed 10 Health.” · Resulting heal percent delta is +10. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:70`, `scripts/event_rules.gd:538` | `weeping_statue/pray depth0` |

### The Weeping Statue · Leave · `weeping_statue/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `weeping_statue/leave depth0, weeping_statue/leave depth20` |

### The Collector of Names · Give your name · `name_collector/give`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 8 max Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `name_collector/give max_hp_above` |
| The named relic is seeded and fixed before the choice is confirmed. The pool prefers epic and excludes owned and exclusive relics. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `name_collector/give depth0, name_collector/give depth20` |
| A fallback can return another rarity or substitute Embers if no eligible relic remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `name_collector/give depth0, name_collector/give depth20` |
| Depth 0 · “Gain Hollow Puppet.” / “Gained Hollow Puppet.” · The exact acquired ID is hollow_puppet. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:543` | `name_collector/give depth0` |
| Depth 0 · “−4 max Health.” / “−4 max Health.” · Resulting max hp delta is -4. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `name_collector/give depth0` |
| Depth 20 · “−5 max Health.” / “−5 max Health.” · Resulting max hp delta is -5. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `name_collector/give depth20` |

### The Collector of Names · Give a false name · `name_collector/false`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Gain 60 Embers.” / “Gained 60 Embers.” · Resulting embers delta is +60. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `name_collector/false depth0` |
| Depth 0 · “Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 combats)” / “Bane: Hunted (2 combats).” · The choice activates hunted. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `name_collector/false depth0` |
| Depth 0 · “Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 combats)” / “Bane: Hunted (2 combats).” · The duration is 2 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `name_collector/false depth0` |

### The Collector of Names · Refuse · `name_collector/refuse`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Refuse” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `name_collector/refuse depth0, name_collector/refuse depth20` |

### The Moth-Eaten Library · Search the shelves · `moth_library/search`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The seeded roll requests 3 distinct spells from element section with floor common. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943` | `moth_library/search depth0, moth_library/search depth20` |
| The preview and Continue both apply the same saved deferred-offer substitution when present. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943` | `moth_library/search depth0, moth_library/search depth20` |
| Depth 0 · “Choose 1: Flashsteam, Guiding Flare or Revealing Glare.” / “Next: choose 1 of 3 spells.” · Choose at most 1 spell after Continue. Skip is available. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943`, `scripts/event_rules.gd:546` | `moth_library/search depth0` |
| Depth 0 · “Choose 1: Flashsteam, Guiding Flare or Revealing Glare.” / “Next: choose 1 of 3 spells.” · The 3 offer IDs are flashsteam, guiding_flare, revealing_glare. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943`, `scripts/event_rules.gd:546` | `moth_library/search depth0` |
| Three spells survive your searching. | TRUE | `scripts/event_rules.gd:176`, `scripts/event_rules.gd:181` | `moth_library/search depth0, moth_library/search depth20` |

### The Moth-Eaten Library · Burn them for warmth · `moth_library/burn`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Heal 6 Health.” / “Healed 6 Health.” · Resulting heal delta is +6. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:70`, `scripts/event_rules.gd:538` | `moth_library/burn depth0` |

### The Moth-Eaten Library · Leave · `moth_library/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `moth_library/leave depth0, moth_library/leave depth20` |

### The Starving Pilgrim · Give him an item · `starving_pilgrim/item`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires an item. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `starving_pilgrim/item has_item` |
| The named loss is seeded from pack consumables first and from equipped consumables if the pack has none. | TRUE | `scripts/event_rules.gd:299`, `scripts/event_rules.gd:463` | `starving_pilgrim/item depth0, starving_pilgrim/item depth20` |
| Depth 0 · “Lose Bone-Ward Charm.” / “Lost Bone-Ward Charm.” · The exact removed ID is bone_ward_charm. | TRUE | `scripts/event_rules.gd:299`, `scripts/event_rules.gd:463`, `scripts/event_rules.gd:549` | `starving_pilgrim/item depth0` |
| Depth 0 · “+3 max Health.” / “+3 max Health.” · Resulting max hp delta is +3. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `starving_pilgrim/item depth0` |

### The Starving Pilgrim · Give him Embers · `starving_pilgrim/embers`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires 40 Embers. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `starving_pilgrim/embers embers_at_least` |
| Depth 0 · “Pay 40 Embers.” / “Paid 40 Embers.” · Resulting embers delta is -40. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `starving_pilgrim/embers depth0` |
| Depth 20 · “Pay 50 Embers.” / “Paid 50 Embers.” · Resulting embers delta is -50. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `starving_pilgrim/embers depth20` |
| Depth 0 · “Blessing: Ember Tithe. Enemies drop 50% more Embers. (3 combats)” / “Blessing: Ember Tithe (3 combats).” · The choice activates ember_tithe. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `starving_pilgrim/embers depth0` |
| Depth 0 · “Blessing: Ember Tithe. Enemies drop 50% more Embers. (3 combats)” / “Blessing: Ember Tithe (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `starving_pilgrim/embers depth0` |

### The Starving Pilgrim · Take his offering bowl · `starving_pilgrim/rob`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Gain 40 Embers.” / “Gained 40 Embers.” · Resulting embers delta is +40. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `starving_pilgrim/rob depth0` |
| Depth 0 · “Bane: Deepening Dark. The Umbra is one stage deeper in each combat. (3 combats)” / “Bane: Deepening Dark (3 combats).” · The choice activates deepening_dark. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `starving_pilgrim/rob depth0` |
| Depth 0 · “Bane: Deepening Dark. The Umbra is one stage deeper in each combat. (3 combats)” / “Bane: Deepening Dark (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `starving_pilgrim/rob depth0` |

### The Abandoned Forge · Reforge your weapon · `abandoned_forge/weapon`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires an equipped weapon. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `abandoned_forge/weapon has_equipment` |
| Disabled reason: Requires more than 3 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `abandoned_forge/weapon hp_above` |
| The named replacement is in the equipped weapon slot. The pool prefers a +1-tier change but can fall back. | TRUE | `scripts/event_rules.gd:258`, `scripts/event_rules.gd:387` | `abandoned_forge/weapon depth0, abandoned_forge/weapon depth20` |
| Depth 0 · “Your Training Sword becomes Galewhip.” / “Training Sword became Galewhip.” · The transaction replaces training_sword with galewhip in slot weapon. | TRUE | `scripts/event_rules.gd:258`, `scripts/event_rules.gd:387`, `scripts/event_rules.gd:550` | `abandoned_forge/weapon depth0` |
| Depth 0 · “Lose 3 Health.” / “Lost 3 Health.” · Resulting hp delta is -3. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `abandoned_forge/weapon depth0` |
| Depth 20 · “Lose 4 Health.” / “Lost 4 Health.” · Resulting hp delta is -4. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `abandoned_forge/weapon depth20` |
| The result says your weapon comes out better. | FALSE | `scripts/event_rules.gd:181`, `scripts/event_rules.gd:258` | `abandoned_forge/weapon empty_reforge_pool` |

### The Abandoned Forge · Reforge your armor · `abandoned_forge/armor`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires an equipped armour. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `abandoned_forge/armor has_equipment` |
| Disabled reason: Requires more than 3 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `abandoned_forge/armor hp_above` |
| The named replacement is in the equipped armor slot. The pool prefers a +1-tier change but can fall back. | TRUE | `scripts/event_rules.gd:258`, `scripts/event_rules.gd:387` | `abandoned_forge/armor depth0, abandoned_forge/armor depth20` |
| Depth 0 · “Your Patched Cloak becomes Thornmail.” / “Patched Cloak became Thornmail.” · The transaction replaces patched_cloak with thornmail in slot armor. | TRUE | `scripts/event_rules.gd:258`, `scripts/event_rules.gd:387`, `scripts/event_rules.gd:550` | `abandoned_forge/armor depth0` |
| Depth 0 · “Lose 3 Health.” / “Lost 3 Health.” · Resulting hp delta is -3. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `abandoned_forge/armor depth0` |
| Depth 20 · “Lose 4 Health.” / “Lost 4 Health.” · Resulting hp delta is -4. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `abandoned_forge/armor depth20` |

### The Abandoned Forge · Leave the tools in order · `abandoned_forge/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave the tools in order” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `abandoned_forge/leave depth0, abandoned_forge/leave depth20` |

### Shrine of the Last Door · Kneel at the threshold · `shrine_last_door/kneel`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 6 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `shrine_last_door/kneel hp_above` |
| Depth 0 · “Lose 6 Health.” / “Lost 6 Health.” · Resulting hp delta is -6. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `shrine_last_door/kneel depth0` |
| Depth 20 · “Lose 7 Health.” / “Lost 7 Health.” · Resulting hp delta is -7. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `shrine_last_door/kneel depth20` |
| Depth 0 · “Gain 1 Defiance for this run.” / “Gained 1 Defiance for this run.” · Resulting defiance delta is +1. | TRUE | `scripts/event_rules.gd:336`, `scripts/run_engine.gd:2273`, `scripts/event_rules.gd:555` | `shrine_last_door/kneel depth0` |
| Depth 0 · “Gain 1 Defiance for this run.” / “Gained 1 Defiance for this run.” · The bonus is run-local and increases both capacity and remaining Defiance. | TRUE | `scripts/event_rules.gd:336`, `scripts/run_engine.gd:2273`, `scripts/event_rules.gd:555` | `shrine_last_door/kneel depth0` |
| One additional Defiance survives Continue for this run. | TRUE | `scripts/event_rules.gd:176`, `scripts/event_rules.gd:181` | `shrine_last_door/kneel defiance_continue` |

### Shrine of the Last Door · Take a candle · `shrine_last_door/candle`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Blessing: Ember Ward. Start each combat with 6 Block. (3 combats)” / “Blessing: Ember Ward (3 combats).” · The choice activates ember_ward. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `shrine_last_door/candle depth0` |
| Depth 0 · “Blessing: Ember Ward. Start each combat with 6 Block. (3 combats)” / “Blessing: Ember Ward (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `shrine_last_door/candle depth0` |

### Shrine of the Last Door · Leave · `shrine_last_door/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `shrine_last_door/leave depth0, shrine_last_door/leave depth20` |

### The Fallen Lantern-Bearer · Take his lantern · `fallen_lantern_bearer/lantern`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Blessing: Lantern Sight. Start each combat with 3 turns of Vision. (4 combats)” / “Blessing: Lantern Sight (4 combats).” · The choice activates lantern_sight. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `fallen_lantern_bearer/lantern depth0` |
| Depth 0 · “Blessing: Lantern Sight. Start each combat with 3 turns of Vision. (4 combats)” / “Blessing: Lantern Sight (4 combats).” · The duration is 4 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `fallen_lantern_bearer/lantern depth0` |

### The Fallen Lantern-Bearer · Search the satchel · `fallen_lantern_bearer/satchel`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The choice rolls 2 consumables into the pack. The same ID may be rolled more than once. | TRUE | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83` | `fallen_lantern_bearer/satchel depth0, fallen_lantern_bearer/satchel depth20` |
| Depth 0 · “Gain Smelling Salts.” / “Gained Smelling Salts.” · The exact acquired ID is smelling_salts. | TRUE | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83`, `scripts/event_rules.gd:545` | `fallen_lantern_bearer/satchel depth0` |

### The Fallen Lantern-Bearer · Leave him his light · `fallen_lantern_bearer/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave him his light” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `fallen_lantern_bearer/leave depth0, fallen_lantern_bearer/leave depth20` |

### The Mirror of Second Skins · Take its hand · `mirror_of_skins/hand`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires a spell in your deck. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `mirror_of_skins/hand has_attuned_magic` |
| The change targets up to 1 distinct occupied spell slots using a seeded roll. | TRUE | `scripts/event_rules.gd:311`, `scripts/event_preview.gd:86` | `mirror_of_skins/hand depth0, mirror_of_skins/hand depth20` |
| The replacement pool prefers a +1-tier change from that spell and excludes the replaced spell ID. | TRUE | `scripts/event_rules.gd:311`, `scripts/event_preview.gd:86` | `mirror_of_skins/hand depth0, mirror_of_skins/hand depth20` |
| Depth 0 · “Dull Bolt becomes Stonefist.” / “Dull Bolt became Stonefist.” · The transaction replaces dull_bolt with stonefist in slot 1. | TRUE | `scripts/event_rules.gd:311`, `scripts/event_preview.gd:86`, `scripts/event_rules.gd:551` | `mirror_of_skins/hand depth0` |
| When you step back, one of your spells has changed. | TRUE | `scripts/event_rules.gd:176`, `scripts/event_rules.gd:181` | `mirror_of_skins/hand depth0, mirror_of_skins/hand depth20` |

### The Mirror of Second Skins · Let it choose for you · `mirror_of_skins/trade`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires a spell in your deck. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `mirror_of_skins/trade has_attuned_magic` |
| The change targets up to 3 distinct occupied spell slots using a seeded roll. | TRUE | `scripts/event_rules.gd:311`, `scripts/event_preview.gd:86` | `mirror_of_skins/trade depth0, mirror_of_skins/trade depth20` |
| The replacement pool prefers a +0-tier change from that spell and excludes the replaced spell ID. | TRUE | `scripts/event_rules.gd:311`, `scripts/event_preview.gd:86` | `mirror_of_skins/trade depth0, mirror_of_skins/trade depth20` |
| Depth 0 · “Dull Bolt becomes Gale Ward.” / “Dull Bolt became Gale Ward.” · The transaction replaces dull_bolt with gale_ward in slot 1. | TRUE | `scripts/event_rules.gd:311`, `scripts/event_preview.gd:86`, `scripts/event_rules.gd:551` | `mirror_of_skins/trade depth0` |
| Depth 0 · “Pale Spark becomes Quarry Step.” / “Pale Spark became Quarry Step.” · The transaction replaces pale_spark with quarry_step in slot 0. | TRUE | `scripts/event_rules.gd:311`, `scripts/event_preview.gd:86`, `scripts/event_rules.gd:551` | `mirror_of_skins/trade depth0` |
| Depth 0 · “Waning Pulse becomes Seeker's Mark.” / “Waning Pulse became Seeker's Mark.” · The transaction replaces waning_pulse with seekers_mark in slot 2. | TRUE | `scripts/event_rules.gd:311`, `scripts/event_preview.gd:86`, `scripts/event_rules.gd:551` | `mirror_of_skins/trade depth0` |

### The Mirror of Second Skins · Shatter the glass · `mirror_of_skins/shatter`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Gain 70 Embers.” / “Gained 70 Embers.” · Resulting embers delta is +70. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `mirror_of_skins/shatter depth0` |
| Depth 0 · “Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 combats)” / “Bane: Hunted (2 combats).” · The choice activates hunted. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `mirror_of_skins/shatter depth0` |
| Depth 0 · “Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 combats)” / “Bane: Hunted (2 combats).” · The duration is 2 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `mirror_of_skins/shatter depth0` |

### The Breathing Sarcophagus · Push the lid open · `sealed_sarcophagus/open`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The named relic is seeded and fixed before the choice is confirmed. The pool prefers rare and excludes owned and exclusive relics. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `sealed_sarcophagus/open depth0, sealed_sarcophagus/open depth20` |
| A fallback can return another rarity or substitute Embers if no eligible relic remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `sealed_sarcophagus/open depth0, sealed_sarcophagus/open depth20` |
| Depth 0 · “Gain Feint Ribbon.” / “Gained Feint Ribbon.” · The exact acquired ID is feint_ribbon. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:543` | `sealed_sarcophagus/open depth0` |
| Depth 0 · “Bane: Dread. Start each combat with 3 Expose. (3 combats)” / “Bane: Dread (3 combats).” · The choice activates dread. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `sealed_sarcophagus/open depth0` |
| Depth 0 · “Bane: Dread. Start each combat with 3 Expose. (3 combats)” / “Bane: Dread (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `sealed_sarcophagus/open depth0` |

### The Breathing Sarcophagus · Reach through the gap · `sealed_sarcophagus/reach`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 2 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `sealed_sarcophagus/reach hp_above` |
| The choice rolls 1 consumables into the pack. The same ID may be rolled more than once. | TRUE | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83` | `sealed_sarcophagus/reach depth0, sealed_sarcophagus/reach depth20` |
| Depth 0 · “Gain Mossglass Elixir.” / “Gained Mossglass Elixir.” · The exact acquired ID is mossglass_elixir. | TRUE | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83`, `scripts/event_rules.gd:545` | `sealed_sarcophagus/reach depth0` |
| Depth 0 · “Lose 2 Health.” / “Lost 2 Health.” · Resulting hp delta is -2. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `sealed_sarcophagus/reach depth0` |
| Depth 20 · “Lose 3 Health.” / “Lost 3 Health.” · Resulting hp delta is -3. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `sealed_sarcophagus/reach depth20` |

### The Breathing Sarcophagus · Let it sleep · `sealed_sarcophagus/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Let it sleep” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `sealed_sarcophagus/leave depth0, sealed_sarcophagus/leave depth20` |

### The Ember Usurer · Borrow · `ember_usurer/borrow`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Gain 100 Embers.” / “Gained 100 Embers.” · Resulting embers delta is +100. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `ember_usurer/borrow depth0` |
| Depth 0 · “Bane: Tithe of Ash. Enemies drop 50% fewer Embers. (3 combats)” / “Bane: Tithe of Ash (3 combats).” · The choice activates tithe_of_ash. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `ember_usurer/borrow depth0` |
| Depth 0 · “Bane: Tithe of Ash. Enemies drop 50% fewer Embers. (3 combats)” / “Bane: Tithe of Ash (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `ember_usurer/borrow depth0` |

### The Ember Usurer · Buy from his coat · `ember_usurer/buy`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires 75 Embers. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `ember_usurer/buy embers_at_least` |
| Depth 0 · “Pay 75 Embers.” / “Paid 75 Embers.” · Resulting embers delta is -75. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `ember_usurer/buy depth0` |
| Depth 20 · “Pay 95 Embers.” / “Paid 95 Embers.” · Resulting embers delta is -95. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `ember_usurer/buy depth20` |
| The named relic is seeded and fixed before the choice is confirmed. The pool prefers rare and excludes owned and exclusive relics. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `ember_usurer/buy depth0, ember_usurer/buy depth20` |
| A fallback can return another rarity or substitute Embers if no eligible relic remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `ember_usurer/buy depth0, ember_usurer/buy depth20` |
| Depth 0 · “Gain Anchor Chain.” / “Gained Anchor Chain.” · The exact acquired ID is anchor_chain. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:543` | `ember_usurer/buy depth0` |

### The Ember Usurer · Leave · `ember_usurer/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `ember_usurer/leave depth0, ember_usurer/leave depth20` |

### The Petrified Pilgrims · Chip their purses free · `petrified_pilgrims/purses`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 3 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `petrified_pilgrims/purses hp_above` |
| Depth 0 · “Gain 70 Embers.” / “Gained 70 Embers.” · Resulting embers delta is +70. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `petrified_pilgrims/purses depth0` |
| Depth 0 · “Lose 3 Health.” / “Lost 3 Health.” · Resulting hp delta is -3. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `petrified_pilgrims/purses depth0` |
| Depth 20 · “Lose 4 Health.” / “Lost 4 Health.” · Resulting hp delta is -4. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `petrified_pilgrims/purses depth20` |

### The Petrified Pilgrims · Touch the foremost pilgrim · `petrified_pilgrims/touch`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 6 max Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `petrified_pilgrims/touch max_hp_above` |
| Depth 0 · “Blessing: Stone Vow. Start each combat with 4 Stoneskin. (3 combats)” / “Blessing: Stone Vow (3 combats).” · The choice activates stone_vow. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `petrified_pilgrims/touch depth0` |
| Depth 0 · “Blessing: Stone Vow. Start each combat with 4 Stoneskin. (3 combats)” / “Blessing: Stone Vow (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `petrified_pilgrims/touch depth0` |
| Depth 0 · “−2 max Health.” / “−2 max Health.” · Resulting max hp delta is -2. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `petrified_pilgrims/touch depth0` |
| Depth 20 · “−3 max Health.” / “−3 max Health.” · Resulting max hp delta is -3. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `petrified_pilgrims/touch depth20` |
| “It does not leave” can read as a permanent defensive effect. | VAGUE | `scripts/omen_rules.gd:38`, `scripts/event_rules.gd:223` | `stone_vow duration` |

### The Petrified Pilgrims · Leave · `petrified_pilgrims/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `petrified_pilgrims/leave depth0, petrified_pilgrims/leave depth20` |

### The Root-Choked Vault · Tear through the roots · `root_choked_vault/tear`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 5 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `root_choked_vault/tear hp_above` |
| Depth 0 · “Lose 5 Health.” / “Lost 5 Health.” · Resulting hp delta is -5. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `root_choked_vault/tear depth0` |
| Depth 20 · “Lose 6 Health.” / “Lost 6 Health.” · Resulting hp delta is -6. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `root_choked_vault/tear depth20` |
| The named gear is fixed before confirmation. The pool prefers rare in any eligible slot, excludes owned gear and reserves Cracked Lantern. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `root_choked_vault/tear depth0, root_choked_vault/tear depth20` |
| The selected gear can fall back to other rarities or substitute Embers when no eligible gear remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `root_choked_vault/tear depth0, root_choked_vault/tear depth20` |
| Depth 0 · “Gain Clockwork Arrowhead.” / “Gained Clockwork Arrowhead.” · The exact acquired ID is clockwork_arrowhead. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:544` | `root_choked_vault/tear depth0` |

### The Root-Choked Vault · Squeeze through the gap · `root_choked_vault/squeeze`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 2 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `root_choked_vault/squeeze hp_above` |
| Depth 0 · “Lose 2 Health.” / “Lost 2 Health.” · Resulting hp delta is -2. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `root_choked_vault/squeeze depth0` |
| Depth 20 · “Lose 3 Health.” / “Lost 3 Health.” · Resulting hp delta is -3. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `root_choked_vault/squeeze depth20` |
| The named gear is fixed before confirmation. The pool prefers common in any eligible slot, excludes owned gear and reserves Cracked Lantern. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `root_choked_vault/squeeze depth0, root_choked_vault/squeeze depth20` |
| The selected gear can fall back to other rarities or substitute Embers when no eligible gear remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `root_choked_vault/squeeze depth0, root_choked_vault/squeeze depth20` |
| Depth 0 · “Gain Tinker's Knives.” / “Gained Tinker's Knives.” · The exact acquired ID is tinkers_knives. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:544` | `root_choked_vault/squeeze depth0` |

### The Root-Choked Vault · Leave · `root_choked_vault/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `root_choked_vault/leave depth0, root_choked_vault/leave depth20` |

### The Cinder Supplicant · Offer your hand · `cinder_supplicant/hand`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 4 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `cinder_supplicant/hand hp_above` |
| Depth 0 · “Lose 4 Health.” / “Lost 4 Health.” · Resulting hp delta is -4. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `cinder_supplicant/hand depth0` |
| Depth 20 · “Lose 5 Health.” / “Lost 5 Health.” · Resulting hp delta is -5. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `cinder_supplicant/hand depth20` |
| The seeded roll requests 3 distinct spells from element fire with floor rare. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943` | `cinder_supplicant/hand depth0, cinder_supplicant/hand depth20` |
| The preview and Continue both apply the same saved deferred-offer substitution when present. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943` | `cinder_supplicant/hand depth0, cinder_supplicant/hand depth20` |
| Depth 0 · “Choose 1: Salamander Heart, Pyroclasm or Immolation.” / “Next: choose 1 of 3 spells.” · Choose at most 1 spell after Continue. Skip is available. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943`, `scripts/event_rules.gd:546` | `cinder_supplicant/hand depth0` |
| Depth 0 · “Choose 1: Salamander Heart, Pyroclasm or Immolation.” / “Next: choose 1 of 3 spells.” · The 3 offer IDs are salamander_heart, pyroclasm, immolation. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943`, `scripts/event_rules.gd:546` | `cinder_supplicant/hand depth0` |

### The Cinder Supplicant · Feed it Embers · `cinder_supplicant/embers`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires 50 Embers. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `cinder_supplicant/embers embers_at_least` |
| Depth 0 · “Pay 50 Embers.” / “Paid 50 Embers.” · Resulting embers delta is -50. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `cinder_supplicant/embers depth0` |
| Depth 20 · “Pay 65 Embers.” / “Paid 65 Embers.” · Resulting embers delta is -65. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `cinder_supplicant/embers depth20` |
| The named spell goes straight into the deck. The seeded pool prefers rare and uses element fire. | TRUE | `scripts/event_rules.gd:249`, `scripts/event_rules.gd:399` | `cinder_supplicant/embers depth0, cinder_supplicant/embers depth20` |
| Depth 0 · “Gain Molten Reach.” / “Gained Molten Reach.” · The exact acquired ID is molten_reach. | TRUE | `scripts/event_rules.gd:249`, `scripts/event_rules.gd:399`, `scripts/event_rules.gd:545` | `cinder_supplicant/embers depth0` |

### The Cinder Supplicant · Leave · `cinder_supplicant/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `cinder_supplicant/leave depth0, cinder_supplicant/leave depth20` |

### The Ember Font · Quench your weapon · `ember_font/quench`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires an equipped weapon. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `ember_font/quench has_equipment` |
| The named replacement is in the equipped weapon slot. The pool prefers a +1-tier change but can fall back. | TRUE | `scripts/event_rules.gd:258`, `scripts/event_rules.gd:387` | `ember_font/quench depth0, ember_font/quench depth20` |
| Depth 0 · “Your Training Sword becomes Windlass Repeater.” / “Training Sword became Windlass Repeater.” · The transaction replaces training_sword with windlass_repeater in slot weapon. | TRUE | `scripts/event_rules.gd:258`, `scripts/event_rules.gd:387`, `scripts/event_rules.gd:550` | `ember_font/quench depth0` |
| Depth 0 · “Bane: Kindled. Start each combat standing on Fire. (2 combats)” / “Bane: Kindled (2 combats).” · The choice activates kindled. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `ember_font/quench depth0` |
| Depth 0 · “Bane: Kindled. Start each combat standing on Fire. (2 combats)” / “Bane: Kindled (2 combats).” · The duration is 2 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `ember_font/quench depth0` |

### The Ember Font · Pull a blade from the font · `ember_font/pull`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 6 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `ember_font/pull hp_above` |
| Depth 0 · “Lose 6 Health.” / “Lost 6 Health.” · Resulting hp delta is -6. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `ember_font/pull depth0` |
| Depth 20 · “Lose 7 Health.” / “Lost 7 Health.” · Resulting hp delta is -7. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `ember_font/pull depth20` |
| The named gear is fixed before confirmation. The pool prefers epic in weapon, excludes owned gear and reserves Cracked Lantern. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `ember_font/pull depth0, ember_font/pull depth20` |
| The selected gear can fall back to other rarities or substitute Embers when no eligible gear remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `ember_font/pull depth0, ember_font/pull depth20` |
| Depth 0 · “Gain Rimebite Hatchet.” / “Gained Rimebite Hatchet.” · The exact acquired ID is rimebite_hatchet. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:544` | `ember_font/pull depth0` |

### The Ember Font · Leave · `ember_font/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `ember_font/leave depth0, ember_font/leave depth20` |

### The Bell of the Gale · Ring it · `bell_of_the_gale/ring`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Blessing: Quickened Blood. Your first turn in each combat has 1 extra Card Play. (3 combats)” / “Blessing: Quickened Blood (3 combats).” · The choice activates quickened_blood. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `bell_of_the_gale/ring depth0` |
| Depth 0 · “Blessing: Quickened Blood. Your first turn in each combat has 1 extra Card Play. (3 combats)” / “Blessing: Quickened Blood (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `bell_of_the_gale/ring depth0` |
| Depth 0 · “Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 combats)” / “Bane: Hunted (2 combats).” · The choice activates hunted. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `bell_of_the_gale/ring depth0` |
| Depth 0 · “Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 combats)” / “Bane: Hunted (2 combats).” · The duration is 2 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `bell_of_the_gale/ring depth0` |

### The Bell of the Gale · Strip its bronze · `bell_of_the_gale/strip`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Gain 45 Embers.” / “Gained 45 Embers.” · Resulting embers delta is +45. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `bell_of_the_gale/strip depth0` |

### The Bell of the Gale · Leave it to the wind · `bell_of_the_gale/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave it to the wind” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `bell_of_the_gale/leave depth0, bell_of_the_gale/leave depth20` |

### The Wind-Cut Bridge · Run across · `windcut_bridge/run`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 4 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `windcut_bridge/run hp_above` |
| Depth 0 · “Lose 4 Health.” / “Lost 4 Health.” · Resulting hp delta is -4. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `windcut_bridge/run depth0` |
| Depth 20 · “Lose 5 Health.” / “Lost 5 Health.” · Resulting hp delta is -5. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `windcut_bridge/run depth20` |
| The choice rolls 2 consumables into the pack. The same ID may be rolled more than once. | TRUE | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83` | `windcut_bridge/run depth0, windcut_bridge/run depth20` |
| Depth 0 · “Gain Jaw Trap.” / “Gained Jaw Trap.” · The exact acquired ID is jaw_trap. | TRUE | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83`, `scripts/event_rules.gd:545` | `windcut_bridge/run depth0` |
| Depth 0 · “Gain Whetstone.” / “Gained Whetstone.” · The exact acquired ID is whetstone. | TRUE | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83`, `scripts/event_rules.gd:545` | `windcut_bridge/run depth0` |
| The named gear is fixed before confirmation. The pool prefers common in any eligible slot, excludes owned gear and reserves Cracked Lantern. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `windcut_bridge/run depth0, windcut_bridge/run depth20` |
| The selected gear can fall back to other rarities or substitute Embers when no eligible gear remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `windcut_bridge/run depth0, windcut_bridge/run depth20` |
| Depth 0 · “Gain Grapple Hook.” / “Gained Grapple Hook.” · The exact acquired ID is grapple_hook. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:544` | `windcut_bridge/run depth0` |

### The Wind-Cut Bridge · Crawl across · `windcut_bridge/crawl`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 2 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `windcut_bridge/crawl hp_above` |
| Depth 0 · “Lose 2 Health.” / “Lost 2 Health.” · Resulting hp delta is -2. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `windcut_bridge/crawl depth0` |
| Depth 20 · “Lose 3 Health.” / “Lost 3 Health.” · Resulting hp delta is -3. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `windcut_bridge/crawl depth20` |
| The choice rolls 1 consumables into the pack. The same ID may be rolled more than once. | TRUE | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83` | `windcut_bridge/crawl depth0, windcut_bridge/crawl depth20` |
| Depth 0 · “Gain Hourglass Sand.” / “Gained Hourglass Sand.” · The exact acquired ID is hourglass_sand. | TRUE | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83`, `scripts/event_rules.gd:545` | `windcut_bridge/crawl depth0` |

### The Wind-Cut Bridge · Leave · `windcut_bridge/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `windcut_bridge/leave depth0, windcut_bridge/leave depth20` |

### The Frozen Champion · Shatter the ice · `frozen_champion/shatter`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 6 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `frozen_champion/shatter hp_above` |
| Depth 0 · “Lose 6 Health.” / “Lost 6 Health.” · Resulting hp delta is -6. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `frozen_champion/shatter depth0` |
| Depth 20 · “Lose 7 Health.” / “Lost 7 Health.” · Resulting hp delta is -7. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `frozen_champion/shatter depth20` |
| The named gear is fixed before confirmation. The pool prefers epic in weapon, excludes owned gear and reserves Cracked Lantern. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `frozen_champion/shatter depth0, frozen_champion/shatter depth20` |
| The selected gear can fall back to other rarities or substitute Embers when no eligible gear remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `frozen_champion/shatter depth0, frozen_champion/shatter depth20` |
| Depth 0 · “Gain Rimebite Hatchet.” / “Gained Rimebite Hatchet.” · The exact acquired ID is rimebite_hatchet. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:544` | `frozen_champion/shatter depth0` |

### The Frozen Champion · Thaw her with Embers · `frozen_champion/thaw`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires 60 Embers. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `frozen_champion/thaw embers_at_least` |
| Depth 0 · “Pay 60 Embers.” / “Paid 60 Embers.” · Resulting embers delta is -60. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `frozen_champion/thaw depth0` |
| Depth 20 · “Pay 75 Embers.” / “Paid 75 Embers.” · Resulting embers delta is -75. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `frozen_champion/thaw depth20` |
| Depth 0 · “Gain 1 Defiance for this run.” / “Gained 1 Defiance for this run.” · Resulting defiance delta is +1. | TRUE | `scripts/event_rules.gd:336`, `scripts/run_engine.gd:2273`, `scripts/event_rules.gd:555` | `frozen_champion/thaw depth0` |
| Depth 0 · “Gain 1 Defiance for this run.” / “Gained 1 Defiance for this run.” · The bonus is run-local and increases both capacity and remaining Defiance. | TRUE | `scripts/event_rules.gd:336`, `scripts/run_engine.gd:2273`, `scripts/event_rules.gd:555` | `frozen_champion/thaw depth0` |

### The Frozen Champion · Leave her watching · `frozen_champion/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave her watching” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `frozen_champion/leave depth0, frozen_champion/leave depth20` |

### The Hoarfrost Spring · Bathe · `hoarfrost_spring/bathe`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Heal 10 Health.” / “Healed 10 Health.” · Resulting heal delta is +10. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:70`, `scripts/event_rules.gd:538` | `hoarfrost_spring/bathe depth0` |
| Depth 0 · “Bane: Leaden Limbs. Your first turn in each combat has 1 less Movement. (3 combats)” / “Bane: Leaden Limbs (3 combats).” · The choice activates leaden_limbs. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `hoarfrost_spring/bathe depth0` |
| Depth 0 · “Bane: Leaden Limbs. Your first turn in each combat has 1 less Movement. (3 combats)” / “Bane: Leaden Limbs (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `hoarfrost_spring/bathe depth0` |
| The result narrative says your wounds close. | FALSE | `scripts/event_rules.gd:181`, `scripts/event_rules.gd:218` | `hoarfrost_spring/bathe full_health` |

### The Hoarfrost Spring · Fill a flask · `hoarfrost_spring/flask`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The choice rolls 1 consumables into the pack. The same ID may be rolled more than once. | TRUE | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83` | `hoarfrost_spring/flask depth0, hoarfrost_spring/flask depth20` |
| Depth 0 · “Gain Bone-Ward Charm.” / “Gained Bone-Ward Charm.” · The exact acquired ID is bone_ward_charm. | TRUE | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83`, `scripts/event_rules.gd:545` | `hoarfrost_spring/flask depth0` |

### The Hoarfrost Spring · Leave · `hoarfrost_spring/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `hoarfrost_spring/leave depth0, hoarfrost_spring/leave depth20` |

### The Storm-Struck Obelisk · Grasp it · `storm_obelisk/grasp`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 9 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `storm_obelisk/grasp hp_above` |
| Depth 0 · “Lose 9 Health.” / “Lost 9 Health.” · Resulting hp delta is -9. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `storm_obelisk/grasp depth0` |
| Depth 20 · “Lose 10 Health.” / “Lost 10 Health.” · Resulting hp delta is -10. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `storm_obelisk/grasp depth20` |
| The named relic is seeded and fixed before the choice is confirmed. The pool prefers epic and excludes owned and exclusive relics. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `storm_obelisk/grasp depth0, storm_obelisk/grasp depth20` |
| A fallback can return another rarity or substitute Embers if no eligible relic remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `storm_obelisk/grasp depth0, storm_obelisk/grasp depth20` |
| Depth 0 · “Gain Vaulting Sigil.” / “Gained Vaulting Sigil.” · The exact acquired ID is vaulting_sigil. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:543` | `storm_obelisk/grasp depth0` |

### The Storm-Struck Obelisk · Chip a shard loose · `storm_obelisk/shard`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 2 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `storm_obelisk/shard hp_above` |
| Depth 0 · “Lose 2 Health.” / “Lost 2 Health.” · Resulting hp delta is -2. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `storm_obelisk/shard depth0` |
| Depth 20 · “Lose 3 Health.” / “Lost 3 Health.” · Resulting hp delta is -3. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `storm_obelisk/shard depth20` |
| The choice rolls 1 consumables into the pack. The same ID may be rolled more than once. | TRUE | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83` | `storm_obelisk/shard depth0, storm_obelisk/shard depth20` |
| Depth 0 · “Gain Throwing Net.” / “Gained Throwing Net.” · The exact acquired ID is throwing_net. | TRUE | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83`, `scripts/event_rules.gd:545` | `storm_obelisk/shard depth0` |

### The Storm-Struck Obelisk · Leave · `storm_obelisk/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `storm_obelisk/leave depth0, storm_obelisk/leave depth20` |

### The Tempest Choir · Join the hymn · `tempest_choir/join`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 3 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `tempest_choir/join hp_above` |
| Depth 0 · “Lose 3 Health.” / “Lost 3 Health.” · Resulting hp delta is -3. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `tempest_choir/join depth0` |
| Depth 20 · “Lose 4 Health.” / “Lost 4 Health.” · Resulting hp delta is -4. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `tempest_choir/join depth20` |
| The seeded roll requests 3 distinct spells from element lightning with floor rare. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943` | `tempest_choir/join depth0, tempest_choir/join depth20` |
| The preview and Continue both apply the same saved deferred-offer substitution when present. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943` | `tempest_choir/join depth0, tempest_choir/join depth20` |
| Depth 0 · “Choose 1: Thunderclap, Overclock or Storm Relay.” / “Next: choose 1 of 3 spells.” · Choose at most 1 spell after Continue. Skip is available. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943`, `scripts/event_rules.gd:546` | `tempest_choir/join depth0` |
| Depth 0 · “Choose 1: Thunderclap, Overclock or Storm Relay.” / “Next: choose 1 of 3 spells.” · The 3 offer IDs are thunderclap, overclock, storm_relay. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943`, `scripts/event_rules.gd:546` | `tempest_choir/join depth0` |

### The Tempest Choir · Rob the collection plate · `tempest_choir/steal`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Gain 50 Embers.” / “Gained 50 Embers.” · Resulting embers delta is +50. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `tempest_choir/steal depth0` |
| Depth 0 · “Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 combats)” / “Bane: Hunted (2 combats).” · The choice activates hunted. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `tempest_choir/steal depth0` |
| Depth 0 · “Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 combats)” / “Bane: Hunted (2 combats).” · The duration is 2 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `tempest_choir/steal depth0` |

### The Tempest Choir · Leave · `tempest_choir/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `tempest_choir/leave depth0, tempest_choir/leave depth20` |

### The Umbral Bargain · Accept · `umbral_bargain/accept`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 10 max Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `umbral_bargain/accept max_hp_above` |
| The named relic is seeded and fixed before the choice is confirmed. The pool prefers legendary and excludes owned and exclusive relics. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `umbral_bargain/accept depth0, umbral_bargain/accept depth20` |
| A fallback can return another rarity or substitute Embers if no eligible relic remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `umbral_bargain/accept depth0, umbral_bargain/accept depth20` |
| Depth 0 · “Gain Briar Throne.” / “Gained Briar Throne.” · The exact acquired ID is briar_throne. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:543` | `umbral_bargain/accept depth0` |
| Depth 0 · “−6 max Health.” / “−6 max Health.” · Resulting max hp delta is -6. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `umbral_bargain/accept depth0` |
| Depth 20 · “−7 max Health.” / “−7 max Health.” · Resulting max hp delta is -7. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `umbral_bargain/accept depth20` |

### The Umbral Bargain · Haggle · `umbral_bargain/haggle`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 6 max Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `umbral_bargain/haggle max_hp_above` |
| The named relic is seeded and fixed before the choice is confirmed. The pool prefers epic and excludes owned and exclusive relics. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `umbral_bargain/haggle depth0, umbral_bargain/haggle depth20` |
| A fallback can return another rarity or substitute Embers if no eligible relic remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `umbral_bargain/haggle depth0, umbral_bargain/haggle depth20` |
| Depth 0 · “Gain Bloodmoon Chalice.” / “Gained Bloodmoon Chalice.” · The exact acquired ID is bloodmoon_chalice. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:543` | `umbral_bargain/haggle depth0` |
| Depth 0 · “−3 max Health.” / “−3 max Health.” · Resulting max hp delta is -3. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `umbral_bargain/haggle depth0` |
| Depth 20 · “−4 max Health.” / “−4 max Health.” · Resulting max hp delta is -4. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `umbral_bargain/haggle depth20` |

### The Umbral Bargain · Refuse · `umbral_bargain/refuse`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Refuse” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `umbral_bargain/refuse depth0, umbral_bargain/refuse depth20` |

### Your Own Body · Search it · `your_own_body/search`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The choice rolls 3 consumables into the pack. The same ID may be rolled more than once. | TRUE | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83` | `your_own_body/search depth0, your_own_body/search depth20` |
| Depth 0 · “Gain Throwing Net.” / “Gained Throwing Net.” · The exact acquired ID is throwing_net. | TRUE | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83`, `scripts/event_rules.gd:545` | `your_own_body/search depth0` |
| Depth 0 · “Gain Smoke Bomb.” / “Gained Smoke Bomb.” · The exact acquired ID is smoke_bomb. | TRUE | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83`, `scripts/event_rules.gd:545` | `your_own_body/search depth0` |
| Depth 0 · “Bane: Dread. Start each combat with 3 Expose. (3 combats)” / “Bane: Dread (3 combats).” · The choice activates dread. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `your_own_body/search depth0` |
| Depth 0 · “Bane: Dread. Start each combat with 3 Expose. (3 combats)” / “Bane: Dread (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `your_own_body/search depth0` |

### Your Own Body · Bury it · `your_own_body/bury`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 4 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `your_own_body/bury hp_above` |
| Depth 0 · “Lose 4 Health.” / “Lost 4 Health.” · Resulting hp delta is -4. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `your_own_body/bury depth0` |
| Depth 20 · “Lose 5 Health.” / “Lost 5 Health.” · Resulting hp delta is -5. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `your_own_body/bury depth20` |
| Depth 0 · “Gain 1 Defiance for this run.” / “Gained 1 Defiance for this run.” · Resulting defiance delta is +1. | TRUE | `scripts/event_rules.gd:336`, `scripts/run_engine.gd:2273`, `scripts/event_rules.gd:555` | `your_own_body/bury depth0` |
| Depth 0 · “Gain 1 Defiance for this run.” / “Gained 1 Defiance for this run.” · The bonus is run-local and increases both capacity and remaining Defiance. | TRUE | `scripts/event_rules.gd:336`, `scripts/run_engine.gd:2273`, `scripts/event_rules.gd:555` | `your_own_body/bury depth0` |

### Your Own Body · Walk on · `your_own_body/walk`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Walk on” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `your_own_body/walk depth0, your_own_body/walk depth20` |

### The Toll Collector · Pay the toll · `toll_collector/pay`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires 40 Embers. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `toll_collector/pay embers_at_least` |
| Depth 0 · “Pay 40 Embers.” / “Paid 40 Embers.” · Resulting embers delta is -40. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `toll_collector/pay depth0` |
| Depth 20 · “Pay 50 Embers.” / “Paid 50 Embers.” · Resulting embers delta is -50. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `toll_collector/pay depth20` |
| Depth 0 · “Blessing: Ember Ward. Start each combat with 6 Block. (3 combats)” / “Blessing: Ember Ward (3 combats).” · The choice activates ember_ward. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `toll_collector/pay depth0` |
| Depth 0 · “Blessing: Ember Ward. Start each combat with 6 Block. (3 combats)” / “Blessing: Ember Ward (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `toll_collector/pay depth0` |

### The Toll Collector · Take the lockbox · `toll_collector/take`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Gain 90 Embers.” / “Gained 90 Embers.” · Resulting embers delta is +90. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `toll_collector/take depth0` |
| Depth 0 · “Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 combats)” / “Bane: Hunted (2 combats).” · The choice activates hunted. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `toll_collector/take depth0` |
| Depth 0 · “Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 combats)” / “Bane: Hunted (2 combats).” · The duration is 2 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `toll_collector/take depth0` |

### The Drowned Chapel · Wade to the altar · `drowned_chapel/wade`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The named relic is seeded and fixed before the choice is confirmed. The pool prefers rare and excludes owned and exclusive relics. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `drowned_chapel/wade depth0, drowned_chapel/wade depth20` |
| A fallback can return another rarity or substitute Embers if no eligible relic remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `drowned_chapel/wade depth0, drowned_chapel/wade depth20` |
| Depth 0 · “Gain Iron Lung.” / “Gained Iron Lung.” · The exact acquired ID is iron_lung. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:543` | `drowned_chapel/wade depth0` |
| Depth 0 · “Bane: Leaden Limbs. Your first turn in each combat has 1 less Movement. (3 combats)” / “Bane: Leaden Limbs (3 combats).” · The choice activates leaden_limbs. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `drowned_chapel/wade depth0` |
| Depth 0 · “Bane: Leaden Limbs. Your first turn in each combat has 1 less Movement. (3 combats)” / “Bane: Leaden Limbs (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `drowned_chapel/wade depth0` |

### The Drowned Chapel · Wash your wounds · `drowned_chapel/wash`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Heal 12 Health.” / “Healed 12 Health.” · Resulting heal percent delta is +12. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:70`, `scripts/event_rules.gd:538` | `drowned_chapel/wash depth0` |
| Depth 0 · “Bane: Deepening Dark. The Umbra is one stage deeper in each combat. (3 combats)” / “Bane: Deepening Dark (3 combats).” · The choice activates deepening_dark. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `drowned_chapel/wash depth0` |
| Depth 0 · “Bane: Deepening Dark. The Umbra is one stage deeper in each combat. (3 combats)” / “Bane: Deepening Dark (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `drowned_chapel/wash depth0` |
| The result narrative says your wounds close. | FALSE | `scripts/event_rules.gd:181`, `scripts/event_rules.gd:218` | `drowned_chapel/wash full_health` |
| “So is everywhere after it” implies darkness lasts indefinitely after the chapel. | VAGUE | `scripts/omen_rules.gd:38`, `scripts/run_engine.gd:1243` | `deepening_dark duration` |

### The Drowned Chapel · Leave · `drowned_chapel/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `drowned_chapel/leave depth0, drowned_chapel/leave depth20` |

### The Patient Surgeon · Pay for stitches · `patient_surgeon/stitches`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires 35 Embers. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `patient_surgeon/stitches embers_at_least` |
| Depth 0 · “Pay 35 Embers.” / “Paid 35 Embers.” · Resulting embers delta is -35. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `patient_surgeon/stitches depth0` |
| Depth 20 · “Pay 45 Embers.” / “Paid 45 Embers.” · Resulting embers delta is -45. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `patient_surgeon/stitches depth20` |
| Depth 0 · “Heal 20 Health.” / “Healed 20 Health.” · Resulting heal percent delta is +20. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:70`, `scripts/event_rules.gd:538` | `patient_surgeon/stitches depth0` |

### The Patient Surgeon · Sell him a pint · `patient_surgeon/sell`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 5 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `patient_surgeon/sell hp_above` |
| Depth 0 · “Lose 5 Health.” / “Lost 5 Health.” · Resulting hp delta is -5. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `patient_surgeon/sell depth0` |
| Depth 20 · “Lose 6 Health.” / “Lost 6 Health.” · Resulting hp delta is -6. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `patient_surgeon/sell depth20` |
| Depth 0 · “Gain 70 Embers.” / “Gained 70 Embers.” · Resulting embers delta is +70. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `patient_surgeon/sell depth0` |

### The Patient Surgeon · Leave · `patient_surgeon/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `patient_surgeon/leave depth0, patient_surgeon/leave depth20` |

### The Twin Doors · The warm door · `twin_doors/warm`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The named gear is fixed before confirmation. The pool prefers rare in any eligible slot, excludes owned gear and reserves Cracked Lantern. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `twin_doors/warm depth0, twin_doors/warm depth20` |
| The selected gear can fall back to other rarities or substitute Embers when no eligible gear remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `twin_doors/warm depth0, twin_doors/warm depth20` |
| Depth 0 · “Gain Tower Shield.” / “Gained Tower Shield.” · The exact acquired ID is tower_shield. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:544` | `twin_doors/warm depth0` |
| Depth 0 · “Bane: Kindled. Start each combat standing on Fire. (2 combats)” / “Bane: Kindled (2 combats).” · The choice activates kindled. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `twin_doors/warm depth0` |
| Depth 0 · “Bane: Kindled. Start each combat standing on Fire. (2 combats)” / “Bane: Kindled (2 combats).” · The duration is 2 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `twin_doors/warm depth0` |

### The Twin Doors · The cold door · `twin_doors/cold`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The seeded roll requests 3 distinct spells from element section with floor rare. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943` | `twin_doors/cold depth0, twin_doors/cold depth20` |
| The preview and Continue both apply the same saved deferred-offer substitution when present. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943` | `twin_doors/cold depth0, twin_doors/cold depth20` |
| Depth 0 · “Choose 1: Ice Sculpture, Spike Mantle or Skybolt.” / “Next: choose 1 of 3 spells.” · Choose at most 1 spell after Continue. Skip is available. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943`, `scripts/event_rules.gd:546` | `twin_doors/cold depth0` |
| Depth 0 · “Choose 1: Ice Sculpture, Spike Mantle or Skybolt.” / “Next: choose 1 of 3 spells.” · The 3 offer IDs are ice_sculpture, spike_mantle, skybolt. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943`, `scripts/event_rules.gd:546` | `twin_doors/cold depth0` |
| Depth 0 · “Bane: Dread. Start each combat with 3 Expose. (3 combats)” / “Bane: Dread (3 combats).” · The choice activates dread. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `twin_doors/cold depth0` |
| Depth 0 · “Bane: Dread. Start each combat with 3 Expose. (3 combats)” / “Bane: Dread (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `twin_doors/cold depth0` |

### The Tinker's Cart · Leave something, take one · `tinkers_cart/trade`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires an item. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `tinkers_cart/trade has_item` |
| The named loss is seeded from pack consumables first and from equipped consumables if the pack has none. | TRUE | `scripts/event_rules.gd:299`, `scripts/event_rules.gd:463` | `tinkers_cart/trade depth0, tinkers_cart/trade depth20` |
| Depth 0 · “Lose Flash Powder.” / “Lost Flash Powder.” · The exact removed ID is flash_powder. | TRUE | `scripts/event_rules.gd:299`, `scripts/event_rules.gd:463`, `scripts/event_rules.gd:549` | `tinkers_cart/trade depth0` |
| The named gear is fixed before confirmation. The pool prefers rare in any eligible slot, excludes owned gear and reserves Cracked Lantern. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `tinkers_cart/trade depth0, tinkers_cart/trade depth20` |
| The selected gear can fall back to other rarities or substitute Embers when no eligible gear remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `tinkers_cart/trade depth0, tinkers_cart/trade depth20` |
| Depth 0 · “Gain Basalt Pavise.” / “Gained Basalt Pavise.” · The exact acquired ID is basalt_pavise. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:544` | `tinkers_cart/trade depth0` |
| “The better one” compares the outgoing item and the new gear. | VAGUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:299`, `scripts/event_rules.gd:367` | `tinkers_cart/trade depth0` |

### The Tinker's Cart · Just take one · `tinkers_cart/steal`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The named gear is fixed before confirmation. The pool prefers common in any eligible slot, excludes owned gear and reserves Cracked Lantern. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `tinkers_cart/steal depth0, tinkers_cart/steal depth20` |
| The selected gear can fall back to other rarities or substitute Embers when no eligible gear remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `tinkers_cart/steal depth0, tinkers_cart/steal depth20` |
| Depth 0 · “Gain Buckler of Nails.” / “Gained Buckler of Nails.” · The exact acquired ID is buckler_of_nails. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:544` | `tinkers_cart/steal depth0` |
| Depth 0 · “Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 combats)” / “Bane: Hunted (2 combats).” · The choice activates hunted. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `tinkers_cart/steal depth0` |
| Depth 0 · “Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 combats)” / “Bane: Hunted (2 combats).” · The duration is 2 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `tinkers_cart/steal depth0` |

### The Tinker's Cart · Leave · `tinkers_cart/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `tinkers_cart/leave depth0, tinkers_cart/leave depth20` |

### The Candle Auction · Bid high · `candle_auction/high`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires 90 Embers. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `candle_auction/high embers_at_least` |
| Depth 0 · “Pay 90 Embers.” / “Paid 90 Embers.” · Resulting embers delta is -90. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `candle_auction/high depth0` |
| Depth 20 · “Pay 115 Embers.” / “Paid 115 Embers.” · Resulting embers delta is -115. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `candle_auction/high depth20` |
| The named relic is seeded and fixed before the choice is confirmed. The pool prefers epic and excludes owned and exclusive relics. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `candle_auction/high depth0, candle_auction/high depth20` |
| A fallback can return another rarity or substitute Embers if no eligible relic remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `candle_auction/high depth0, candle_auction/high depth20` |
| Depth 0 · “Gain Echoing Blade.” / “Gained Echoing Blade.” · The exact acquired ID is echoing_blade. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:543` | `candle_auction/high depth0` |

### The Candle Auction · Bid low · `candle_auction/low`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires 40 Embers. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `candle_auction/low embers_at_least` |
| Depth 0 · “Pay 40 Embers.” / “Paid 40 Embers.” · Resulting embers delta is -40. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `candle_auction/low depth0` |
| Depth 20 · “Pay 50 Embers.” / “Paid 50 Embers.” · Resulting embers delta is -50. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `candle_auction/low depth20` |
| The named relic is seeded and fixed before the choice is confirmed. The pool prefers common and excludes owned and exclusive relics. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `candle_auction/low depth0, candle_auction/low depth20` |
| A fallback can return another rarity or substitute Embers if no eligible relic remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `candle_auction/low depth0, candle_auction/low depth20` |
| Depth 0 · “Gain Quick-Draw Bandolier.” / “Gained Quick-Draw Bandolier.” · The exact acquired ID is quick_draw_bandolier. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:543` | `candle_auction/low depth0` |

### The Candle Auction · Sell your paddle · `candle_auction/sell`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Gain 25 Embers.” / “Gained 25 Embers.” · Resulting embers delta is +25. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `candle_auction/sell depth0` |

### The Sleeper · Cut its purse · `the_sleeper/rob`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Gain 80 Embers.” / “Gained 80 Embers.” · Resulting embers delta is +80. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `the_sleeper/rob depth0` |
| Depth 0 · “Bane: Dread. Start each combat with 3 Expose. (3 combats)” / “Bane: Dread (3 combats).” · The choice activates dread. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `the_sleeper/rob depth0` |
| Depth 0 · “Bane: Dread. Start each combat with 3 Expose. (3 combats)” / “Bane: Dread (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `the_sleeper/rob depth0` |

### The Sleeper · Take the long way · `the_sleeper/around`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Reveal the routes up to 3 rooms ahead.” / “Revealed 7 rooms.” · The reveal follows descendants up to 3.0 rooms ahead. | TRUE | `scripts/event_rules.gd:155`, `scripts/event_rules.gd:345`, `scripts/event_rules.gd:557` | `the_sleeper/around depth0` |
| Depth 0 · “Reveal the routes up to 3 rooms ahead.” / “Revealed 7 rooms.” · The receipt counts 7 newly revealed rooms. | TRUE | `scripts/event_rules.gd:155`, `scripts/event_rules.gd:345`, `scripts/event_rules.gd:557` | `the_sleeper/around depth0` |

### The Ash Confessional · Confess a little · `ash_confessional/some`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires a spell in your deck. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `ash_confessional/some has_attuned_magic` |
| The change targets up to 1 distinct occupied spell slots using a seeded roll. | TRUE | `scripts/event_rules.gd:311`, `scripts/event_preview.gd:86` | `ash_confessional/some depth0, ash_confessional/some depth20` |
| The replacement pool prefers a +0-tier change from that spell and excludes the replaced spell ID. | TRUE | `scripts/event_rules.gd:311`, `scripts/event_preview.gd:86` | `ash_confessional/some depth0, ash_confessional/some depth20` |
| Depth 0 · “Waning Pulse becomes Guiding Flare.” / “Waning Pulse became Guiding Flare.” · The transaction replaces waning_pulse with guiding_flare in slot 2. | TRUE | `scripts/event_rules.gd:311`, `scripts/event_preview.gd:86`, `scripts/event_rules.gd:551` | `ash_confessional/some depth0` |
| Depth 0 · “Heal 8 Health.” / “Healed 8 Health.” · Resulting heal delta is +8. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:70`, `scripts/event_rules.gd:538` | `ash_confessional/some depth0` |
| One of your spells no longer works quite the way you remember. | TRUE | `scripts/event_rules.gd:176`, `scripts/event_rules.gd:181` | `ash_confessional/some depth0, ash_confessional/some depth20` |

### The Ash Confessional · Confess everything · `ash_confessional/all`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires a spell in your deck. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `ash_confessional/all has_attuned_magic` |
| Disabled reason: Requires more than 8 max Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `ash_confessional/all max_hp_above` |
| The change targets up to 3 distinct occupied spell slots using a seeded roll. | TRUE | `scripts/event_rules.gd:311`, `scripts/event_preview.gd:86` | `ash_confessional/all depth0, ash_confessional/all depth20` |
| The replacement pool prefers a +1-tier change from that spell and excludes the replaced spell ID. | TRUE | `scripts/event_rules.gd:311`, `scripts/event_preview.gd:86` | `ash_confessional/all depth0, ash_confessional/all depth20` |
| Depth 0 · “Pale Spark becomes Hush of Winter.” / “Pale Spark became Hush of Winter.” · The transaction replaces pale_spark with hush_of_winter in slot 0. | TRUE | `scripts/event_rules.gd:311`, `scripts/event_preview.gd:86`, `scripts/event_rules.gd:551` | `ash_confessional/all depth0` |
| Depth 0 · “Dull Bolt becomes Break the Veil.” / “Dull Bolt became Break the Veil.” · The transaction replaces dull_bolt with break_the_veil in slot 1. | TRUE | `scripts/event_rules.gd:311`, `scripts/event_preview.gd:86`, `scripts/event_rules.gd:551` | `ash_confessional/all depth0` |
| Depth 0 · “Waning Pulse becomes Fan the Flames.” / “Waning Pulse became Fan the Flames.” · The transaction replaces waning_pulse with fan_the_flames in slot 2. | TRUE | `scripts/event_rules.gd:311`, `scripts/event_preview.gd:86`, `scripts/event_rules.gd:551` | `ash_confessional/all depth0` |
| Depth 0 · “−4 max Health.” / “−4 max Health.” · Resulting max hp delta is -4. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `ash_confessional/all depth0` |
| Depth 20 · “−5 max Health.” / “−5 max Health.” · Resulting max hp delta is -5. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `ash_confessional/all depth20` |

### The Ash Confessional · Say nothing · `ash_confessional/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Say nothing” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `ash_confessional/leave depth0, ash_confessional/leave depth20` |

### The Last Expedition · Take their gear · `last_expedition/take`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The named gear is fixed before confirmation. The pool prefers rare in any eligible slot, excludes owned gear and reserves Cracked Lantern. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `last_expedition/take depth0, last_expedition/take depth20` |
| The selected gear can fall back to other rarities or substitute Embers when no eligible gear remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `last_expedition/take depth0, last_expedition/take depth20` |
| Depth 0 · “Gain Tourney Lance.” / “Gained Tourney Lance.” · The exact acquired ID is tourney_lance. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:544` | `last_expedition/take depth0` |
| Depth 0 · “Bane: Dread. Start each combat with 3 Expose. (3 combats)” / “Bane: Dread (3 combats).” · The choice activates dread. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `last_expedition/take depth0` |
| Depth 0 · “Bane: Dread. Start each combat with 3 Expose. (3 combats)” / “Bane: Dread (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `last_expedition/take depth0` |

### The Last Expedition · Sit with them · `last_expedition/stay`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Blessing: Quickened Blood. Your first turn in each combat has 1 extra Card Play. (3 combats)” / “Blessing: Quickened Blood (3 combats).” · The choice activates quickened_blood. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `last_expedition/stay depth0` |
| Depth 0 · “Blessing: Quickened Blood. Your first turn in each combat has 1 extra Card Play. (3 combats)” / “Blessing: Quickened Blood (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `last_expedition/stay depth0` |
| “You walk faster than you came” can read as a Movement increase. | VAGUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:94` | `quickened_blood effect` |

### The Hungry Door · Feed it something · `hungry_door/item`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires an item. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `hungry_door/item has_item` |
| The named loss is seeded from pack consumables first and from equipped consumables if the pack has none. | TRUE | `scripts/event_rules.gd:299`, `scripts/event_rules.gd:463` | `hungry_door/item depth0, hungry_door/item depth20` |
| Depth 0 · “Lose Bone-Ward Charm.” / “Lost Bone-Ward Charm.” · The exact removed ID is bone_ward_charm. | TRUE | `scripts/event_rules.gd:299`, `scripts/event_rules.gd:463`, `scripts/event_rules.gd:549` | `hungry_door/item depth0` |
| The named relic is seeded and fixed before the choice is confirmed. The pool prefers common and excludes owned and exclusive relics. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `hungry_door/item depth0, hungry_door/item depth20` |
| A fallback can return another rarity or substitute Embers if no eligible relic remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `hungry_door/item depth0, hungry_door/item depth20` |
| Depth 0 · “Gain Pitch Gloves.” / “Gained Pitch Gloves.” · The exact acquired ID is pitch_gloves. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:543` | `hungry_door/item depth0` |
| Depth 0 · “Gain 40 Embers.” / “Gained 40 Embers.” · Resulting embers delta is +40. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `hungry_door/item depth0` |

### The Hungry Door · Feed it your blood · `hungry_door/blood`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 6 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `hungry_door/blood hp_above` |
| Depth 0 · “Lose 6 Health.” / “Lost 6 Health.” · Resulting hp delta is -6. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `hungry_door/blood depth0` |
| Depth 20 · “Lose 7 Health.” / “Lost 7 Health.” · Resulting hp delta is -7. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `hungry_door/blood depth20` |
| Depth 0 · “Gain 110 Embers.” / “Gained 110 Embers.” · Resulting embers delta is +110. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `hungry_door/blood depth0` |

### The Hungry Door · Leave · `hungry_door/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `hungry_door/leave depth0, hungry_door/leave depth20` |

### The Ember Shaft · Climb down · `ember_shaft/climb`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 5 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `ember_shaft/climb hp_above` |
| Depth 0 · “Lose 5 Health.” / “Lost 5 Health.” · Resulting hp delta is -5. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `ember_shaft/climb depth0` |
| Depth 20 · “Lose 6 Health.” / “Lost 6 Health.” · Resulting hp delta is -6. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `ember_shaft/climb depth20` |
| Depth 0 · “Gain 90 Embers.” / “Gained 90 Embers.” · Resulting embers delta is +90. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `ember_shaft/climb depth0` |

### The Ember Shaft · Throw one in · `ember_shaft/offer`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires 20 Embers. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `ember_shaft/offer embers_at_least` |
| Depth 0 · “Pay 20 Embers.” / “Paid 20 Embers.” · Resulting embers delta is -20. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `ember_shaft/offer depth0` |
| Depth 20 · “Pay 25 Embers.” / “Paid 25 Embers.” · Resulting embers delta is -25. | TRUE | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` | `ember_shaft/offer depth20` |
| Depth 0 · “Blessing: Ember Tithe. Enemies drop 50% more Embers. (3 combats)” / “Blessing: Ember Tithe (3 combats).” · The choice activates ember_tithe. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `ember_shaft/offer depth0` |
| Depth 0 · “Blessing: Ember Tithe. Enemies drop 50% more Embers. (3 combats)” / “Blessing: Ember Tithe (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `ember_shaft/offer depth0` |

### The Ember Shaft · Leave · `ember_shaft/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `ember_shaft/leave depth0, ember_shaft/leave depth20` |

### The Blind Scribe · Make it longer · `blind_scribe/longer`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “+4 max Health.” / “+4 max Health.” · Resulting max hp delta is +4. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `blind_scribe/longer depth0` |
| Depth 0 · “Bane: Deepening Dark. The Umbra is one stage deeper in each combat. (3 combats)” / “Bane: Deepening Dark (3 combats).” · The choice activates deepening_dark. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `blind_scribe/longer depth0` |
| Depth 0 · “Bane: Deepening Dark. The Umbra is one stage deeper in each combat. (3 combats)” / “Bane: Deepening Dark (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `blind_scribe/longer depth0` |

### The Blind Scribe · Make it better · `blind_scribe/better`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 6 max Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `blind_scribe/better max_hp_above` |
| The seeded roll requests 3 distinct spells from element any with floor rare. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943` | `blind_scribe/better depth0, blind_scribe/better depth20` |
| The preview and Continue both apply the same saved deferred-offer substitution when present. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943` | `blind_scribe/better depth0, blind_scribe/better depth20` |
| Depth 0 · “Choose 1: Tectonic Maul, Shatter or Plasma Arc.” / “Next: choose 1 of 3 spells.” · Choose at most 1 spell after Continue. Skip is available. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943`, `scripts/event_rules.gd:546` | `blind_scribe/better depth0` |
| Depth 0 · “Choose 1: Tectonic Maul, Shatter or Plasma Arc.” / “Next: choose 1 of 3 spells.” · The 3 offer IDs are tectonic_maul, shatter, plasma_arc. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943`, `scripts/event_rules.gd:546` | `blind_scribe/better depth0` |
| Depth 0 · “−2 max Health.” / “−2 max Health.” · Resulting max hp delta is -2. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `blind_scribe/better depth0` |
| Depth 20 · “−3 max Health.” / “−3 max Health.” · Resulting max hp delta is -3. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `blind_scribe/better depth20` |

### The Quarry's Mouth · Dig out the seam · `quarry_mouth/dig`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 4 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `quarry_mouth/dig hp_above` |
| Depth 0 · “Lose 4 Health.” / “Lost 4 Health.” · Resulting hp delta is -4. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `quarry_mouth/dig depth0` |
| Depth 20 · “Lose 5 Health.” / “Lost 5 Health.” · Resulting hp delta is -5. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `quarry_mouth/dig depth20` |
| The named gear is fixed before confirmation. The pool prefers rare in armor, excludes owned gear and reserves Cracked Lantern. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `quarry_mouth/dig depth0, quarry_mouth/dig depth20` |
| The selected gear can fall back to other rarities or substitute Embers when no eligible gear remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `quarry_mouth/dig depth0, quarry_mouth/dig depth20` |
| Depth 0 · “Gain Cinderweave Mail.” / “Gained Cinderweave Mail.” · The exact acquired ID is cinderweave_mail. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:544` | `quarry_mouth/dig depth0` |

### The Quarry's Mouth · Press your skin to it · `quarry_mouth/press`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 6 max Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `quarry_mouth/press max_hp_above` |
| Depth 0 · “Blessing: Stone Vow. Start each combat with 4 Stoneskin. (3 combats)” / “Blessing: Stone Vow (3 combats).” · The choice activates stone_vow. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `quarry_mouth/press depth0` |
| Depth 0 · “Blessing: Stone Vow. Start each combat with 4 Stoneskin. (3 combats)” / “Blessing: Stone Vow (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `quarry_mouth/press depth0` |
| Depth 0 · “−2 max Health.” / “−2 max Health.” · Resulting max hp delta is -2. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `quarry_mouth/press depth0` |
| Depth 20 · “−3 max Health.” / “−3 max Health.” · Resulting max hp delta is -3. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `quarry_mouth/press depth20` |

### The Quarry's Mouth · Leave · `quarry_mouth/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `quarry_mouth/leave depth0, quarry_mouth/leave depth20` |

### The Kiln of Names · Fire it · `kiln_of_names/fire`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “+4 max Health.” / “+4 max Health.” · Resulting max hp delta is +4. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `kiln_of_names/fire depth0` |
| Depth 0 · “Bane: Kindled. Start each combat standing on Fire. (2 combats)” / “Bane: Kindled (2 combats).” · The choice activates kindled. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `kiln_of_names/fire depth0` |
| Depth 0 · “Bane: Kindled. Start each combat standing on Fire. (2 combats)” / “Bane: Kindled (2 combats).” · The duration is 2 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `kiln_of_names/fire depth0` |

### The Kiln of Names · Smash it · `kiln_of_names/smash`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 3 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `kiln_of_names/smash hp_above` |
| Depth 0 · “Lose 3 Health.” / “Lost 3 Health.” · Resulting hp delta is -3. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `kiln_of_names/smash depth0` |
| Depth 20 · “Lose 4 Health.” / “Lost 4 Health.” · Resulting hp delta is -4. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `kiln_of_names/smash depth20` |
| The seeded roll requests 3 distinct spells from element fire with floor rare. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943` | `kiln_of_names/smash depth0, kiln_of_names/smash depth20` |
| The preview and Continue both apply the same saved deferred-offer substitution when present. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943` | `kiln_of_names/smash depth0, kiln_of_names/smash depth20` |
| Depth 0 · “Choose 1: Cinder Wall, Rite of the Pyre or Salamander Heart.” / “Next: choose 1 of 3 spells.” · Choose at most 1 spell after Continue. Skip is available. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943`, `scripts/event_rules.gd:546` | `kiln_of_names/smash depth0` |
| Depth 0 · “Choose 1: Cinder Wall, Rite of the Pyre or Salamander Heart.” / “Next: choose 1 of 3 spells.” · The 3 offer IDs are cinder_wall, rite_of_the_pyre, salamander_heart. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943`, `scripts/event_rules.gd:546` | `kiln_of_names/smash depth0` |

### The Kiln of Names · Leave · `kiln_of_names/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `kiln_of_names/leave depth0, kiln_of_names/leave depth20` |

### The Howling Gallery · Listen · `howling_gallery/listen`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The seeded roll requests 3 distinct spells from element air with floor rare. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943` | `howling_gallery/listen depth0, howling_gallery/listen depth20` |
| The preview and Continue both apply the same saved deferred-offer substitution when present. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943` | `howling_gallery/listen depth0, howling_gallery/listen depth20` |
| Depth 0 · “Choose 1: Razor Gale, Skybreak Current or Rite of Tailwinds.” / “Next: choose 1 of 3 spells.” · Choose at most 1 spell after Continue. Skip is available. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943`, `scripts/event_rules.gd:546` | `howling_gallery/listen depth0` |
| Depth 0 · “Choose 1: Razor Gale, Skybreak Current or Rite of Tailwinds.” / “Next: choose 1 of 3 spells.” · The 3 offer IDs are razor_gale, skybreak_current, rite_of_tailwinds. | TRUE | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943`, `scripts/event_rules.gd:546` | `howling_gallery/listen depth0` |
| Depth 0 · “Bane: Dread. Start each combat with 3 Expose. (3 combats)” / “Bane: Dread (3 combats).” · The choice activates dread. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `howling_gallery/listen depth0` |
| Depth 0 · “Bane: Dread. Start each combat with 3 Expose. (3 combats)” / “Bane: Dread (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `howling_gallery/listen depth0` |

### The Howling Gallery · Stop your ears · `howling_gallery/stop`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Reveal what the unknown rooms up to 3 rooms ahead hold.” / “Revealed 1 unknown room.” · The reveal follows descendants up to 3.0 rooms ahead. | TRUE | `scripts/event_rules.gd:155`, `scripts/event_rules.gd:345`, `scripts/event_rules.gd:557` | `howling_gallery/stop depth0` |
| Depth 0 · “Reveal what the unknown rooms up to 3 rooms ahead hold.” / “Revealed 1 unknown room.” · The receipt counts 1 newly revealed rooms. | TRUE | `scripts/event_rules.gd:155`, `scripts/event_rules.gd:345`, `scripts/event_rules.gd:557` | `howling_gallery/stop depth0` |

### The Glass Lake · Break the ice · `glass_lake/break`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The named gear is fixed before confirmation. The pool prefers rare in any eligible slot, excludes owned gear and reserves Cracked Lantern. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `glass_lake/break depth0, glass_lake/break depth20` |
| The selected gear can fall back to other rarities or substitute Embers when no eligible gear remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `glass_lake/break depth0, glass_lake/break depth20` |
| Depth 0 · “Gain Windlass Repeater.” / “Gained Windlass Repeater.” · The exact acquired ID is windlass_repeater. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:544` | `glass_lake/break depth0` |
| Depth 0 · “Bane: Leaden Limbs. Your first turn in each combat has 1 less Movement. (3 combats)” / “Bane: Leaden Limbs (3 combats).” · The choice activates leaden_limbs. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `glass_lake/break depth0` |
| Depth 0 · “Bane: Leaden Limbs. Your first turn in each combat has 1 less Movement. (3 combats)” / “Bane: Leaden Limbs (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `glass_lake/break depth0` |

### The Glass Lake · Bow to them · `glass_lake/bow`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Blessing: Lantern Sight. Start each combat with 3 turns of Vision. (4 combats)” / “Blessing: Lantern Sight (4 combats).” · The choice activates lantern_sight. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `glass_lake/bow depth0` |
| Depth 0 · “Blessing: Lantern Sight. Start each combat with 3 turns of Vision. (4 combats)” / “Blessing: Lantern Sight (4 combats).” · The duration is 4 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `glass_lake/bow depth0` |

### The Glass Lake · Leave · `glass_lake/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `glass_lake/leave depth0, glass_lake/leave depth20` |

### The Copper Saint · Take the halo · `copper_saint/halo`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 6 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `copper_saint/halo hp_above` |
| Depth 0 · “Lose 6 Health.” / “Lost 6 Health.” · Resulting hp delta is -6. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `copper_saint/halo depth0` |
| Depth 20 · “Lose 7 Health.” / “Lost 7 Health.” · Resulting hp delta is -7. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `copper_saint/halo depth20` |
| The named relic is seeded and fixed before the choice is confirmed. The pool prefers rare and excludes owned and exclusive relics. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `copper_saint/halo depth0, copper_saint/halo depth20` |
| A fallback can return another rarity or substitute Embers if no eligible relic remains. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` | `copper_saint/halo depth0, copper_saint/halo depth20` |
| Depth 0 · “Gain Basalt Kiln.” / “Gained Basalt Kiln.” · The exact acquired ID is basalt_calendar. | TRUE | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367`, `scripts/event_rules.gd:543` | `copper_saint/halo depth0` |

### The Copper Saint · Stand in the water · `copper_saint/stand`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 4 Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `copper_saint/stand hp_above` |
| Depth 0 · “Lose 4 Health.” / “Lost 4 Health.” · Resulting hp delta is -4. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `copper_saint/stand depth0` |
| Depth 20 · “Lose 5 Health.” / “Lost 5 Health.” · Resulting hp delta is -5. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:65`, `scripts/event_rules.gd:537` | `copper_saint/stand depth20` |
| Depth 0 · “Blessing: Quickened Blood. Your first turn in each combat has 1 extra Card Play. (3 combats)” / “Blessing: Quickened Blood (3 combats).” · The choice activates quickened_blood. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `copper_saint/stand depth0` |
| Depth 0 · “Blessing: Quickened Blood. Your first turn in each combat has 1 extra Card Play. (3 combats)” / “Blessing: Quickened Blood (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `copper_saint/stand depth0` |

### The Copper Saint · Leave · `copper_saint/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Leave” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `copper_saint/leave depth0, copper_saint/leave depth20` |

### The Last Hearth · Warm your hands · `last_hearth/warm`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Depth 0 · “Heal 20 Health.” / “Healed 20 Health.” · Resulting heal percent delta is +20. | TRUE | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:70`, `scripts/event_rules.gd:538` | `last_hearth/warm depth0` |
| Depth 0 · “Bane: Deepening Dark. The Umbra is one stage deeper in each combat. (3 combats)” / “Bane: Deepening Dark (3 combats).” · The choice activates deepening_dark. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `last_hearth/warm depth0` |
| Depth 0 · “Bane: Deepening Dark. The Umbra is one stage deeper in each combat. (3 combats)” / “Bane: Deepening Dark (3 combats).” · The duration is 3 combats. | TRUE | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` | `last_hearth/warm depth0` |

### The Last Hearth · Take a coal · `last_hearth/coal`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Disabled reason: Requires more than 8 max Health. | TRUE | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` | `last_hearth/coal max_hp_above` |
| Depth 0 · “Gain 1 Defiance for this run.” / “Gained 1 Defiance for this run.” · Resulting defiance delta is +1. | TRUE | `scripts/event_rules.gd:336`, `scripts/run_engine.gd:2273`, `scripts/event_rules.gd:555` | `last_hearth/coal depth0` |
| Depth 0 · “Gain 1 Defiance for this run.” / “Gained 1 Defiance for this run.” · The bonus is run-local and increases both capacity and remaining Defiance. | TRUE | `scripts/event_rules.gd:336`, `scripts/run_engine.gd:2273`, `scripts/event_rules.gd:555` | `last_hearth/coal depth0` |
| Depth 0 · “−4 max Health.” / “−4 max Health.” · Resulting max hp delta is -4. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `last_hearth/coal depth0` |
| Depth 20 · “−5 max Health.” / “−5 max Health.” · Resulting max hp delta is -5. | TRUE | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` | `last_hearth/coal depth20` |

### The Last Hearth · Walk on · `last_hearth/leave`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Walk on” ends the event without a cost or reward. | TRUE | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` | `last_hearth/leave depth0, last_hearth/leave depth20` |

### Ember Ward · `ember_ward`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Badge and preview wording: “Start each combat with 6 Block.” | TRUE | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` | `ember_ward effect` |
| At combat start, give the hero 6 Block. | TRUE | `scripts/omen_rules.gd:73` | `ember_ward effect` |
| Duration is 3 completed combats. | TRUE | `scripts/omen_rules.gd:21`, `scripts/omen_rules.gd:38`, `scripts/run_engine.gd:1243` | `ember_ward duration` |
| Remaining duration survives checkpoint load and reacquisition refreshes to 3. | TRUE | `scripts/omen_rules.gd:21`, `scripts/progression_store.gd:842`, `scripts/progression_store.gd:663` | `omens save_continue` |

### Stone Vow · `stone_vow`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Badge and preview wording: “Start each combat with 4 Stoneskin.” | TRUE | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` | `stone_vow effect` |
| At combat start, give the hero 4 Stoneskin. | TRUE | `scripts/omen_rules.gd:73` | `stone_vow effect` |
| Duration is 3 completed combats. | TRUE | `scripts/omen_rules.gd:21`, `scripts/omen_rules.gd:38`, `scripts/run_engine.gd:1243` | `stone_vow duration` |

### Quickened Blood · `quickened_blood`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Badge and preview wording: “Your first turn in each combat has 1 extra Card Play.” | TRUE | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` | `quickened_blood effect` |
| Only the first hero turn gains the bonus. | TRUE | `scripts/omen_rules.gd:94` | `quickened_blood effect` |
| The bonus is 1 Card Play. | TRUE | `scripts/omen_rules.gd:94` | `quickened_blood effect` |
| Duration is 3 completed combats. | TRUE | `scripts/omen_rules.gd:21`, `scripts/omen_rules.gd:38`, `scripts/run_engine.gd:1243` | `quickened_blood duration` |

### Lantern Sight · `lantern_sight`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Badge and preview wording: “Start each combat with 3 turns of Vision.” | TRUE | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` | `lantern_sight effect` |
| The hero starts with Vision. | TRUE | `scripts/omen_rules.gd:77`, `scripts/combat_engine.gd:5311` | `lantern_sight effect` |
| Vision ticks down from 3 on hero activations. | TRUE | `scripts/omen_rules.gd:77`, `scripts/combat_engine.gd:5311` | `lantern_sight effect` |
| Duration is 4 completed combats. | TRUE | `scripts/omen_rules.gd:21`, `scripts/omen_rules.gd:38`, `scripts/run_engine.gd:1243` | `lantern_sight duration` |

### Ember Tithe · `ember_tithe`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Badge and preview wording: “Enemies drop 50% more Embers.” | TRUE | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` | `ember_tithe effect` |
| Enemy Ember drops are the target. | TRUE | `scripts/omen_rules.gd:123`, `scripts/combat_engine.gd:4911` | `ember_tithe effect` |
| The drop multiplier is 150% and the final amount rounds half up. | TRUE | `scripts/omen_rules.gd:123`, `scripts/combat_engine.gd:4911` | `ember_tithe effect` |
| Duration is 3 completed combats. | TRUE | `scripts/omen_rules.gd:21`, `scripts/omen_rules.gd:38`, `scripts/run_engine.gd:1243` | `ember_tithe duration` |

### Hunted · `hunted`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Badge and preview wording: “Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health.” | TRUE | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` | `hunted roster` |
| The effect applies to normal combat rooms. | TRUE | `scripts/run_engine.gd:2354`, `scripts/room_generator.gd:366`, `scripts/difficulty_tier_rules.gd:85` | `hunted roster` |
| Adds 1 enemy where an eligible tile is free. | TRUE | `scripts/run_engine.gd:2354`, `scripts/room_generator.gd:366`, `scripts/difficulty_tier_rules.gd:85` | `hunted roster` |
| At the starting roster cap of 5, extra Health substitutes for the enemy. | TRUE | `scripts/run_engine.gd:2354`, `scripts/room_generator.gd:366`, `scripts/difficulty_tier_rules.gd:85` | `hunted roster` |
| The substitution is 20% more Health rounded up. | TRUE | `scripts/run_engine.gd:2354`, `scripts/room_generator.gd:366`, `scripts/difficulty_tier_rules.gd:85` | `hunted roster` |
| Duration is 2 completed combats. | TRUE | `scripts/omen_rules.gd:21`, `scripts/omen_rules.gd:38`, `scripts/run_engine.gd:1243` | `hunted duration` |
| “Normal combat” and “if it can't” leave the substitution gate implicit. | VAGUE | `scripts/run_engine.gd:2354`, `scripts/room_generator.gd:366` | `hunted roster` |
| “One more”; “gets”; “it can't”; semicolon. | VAGUE | `scripts/game_data.gd:135`, `scripts/room_generator.gd:386` | `hunted roster` |

### Dread · `dread`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Badge and preview wording: “Start each combat with 3 Expose.” | TRUE | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` | `dread effect` |
| At combat start, give the hero 3 Expose. | TRUE | `scripts/omen_rules.gd:73` | `dread effect` |
| Duration is 3 completed combats. | TRUE | `scripts/omen_rules.gd:21`, `scripts/omen_rules.gd:38`, `scripts/run_engine.gd:1243` | `dread duration` |

### Leaden Limbs · `leaden_limbs`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Badge and preview wording: “Your first turn in each combat has 1 less Movement.” | TRUE | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` | `leaden_limbs effect` |
| The reduction is restricted to the first turn. | TRUE | `scripts/omen_rules.gd:100`, `scripts/omen_rules.gd:119` | `leaden_limbs effect` |
| The reduction is 1 Movement with a zero floor. | TRUE | `scripts/omen_rules.gd:100`, `scripts/omen_rules.gd:119` | `leaden_limbs effect` |
| Duration is 3 completed combats. | TRUE | `scripts/omen_rules.gd:21`, `scripts/omen_rules.gd:38`, `scripts/run_engine.gd:1243` | `leaden_limbs duration` |
| “less Movement” is outside the number or effect vocabulary. | VAGUE | `scripts/omen_rules.gd:100`, `scripts/omen_rules.gd:119` | `leaden_limbs effect` |

### Kindled · `kindled`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Badge and preview wording: “Start each combat standing on Fire.” | TRUE | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` | `kindled effect` |
| At combat start, the hero begins on Fire where Fire placement is permitted. | TRUE | `scripts/omen_rules.gd:82` | `kindled effect` |
| Duration is 2 completed combats. | TRUE | `scripts/omen_rules.gd:21`, `scripts/omen_rules.gd:38`, `scripts/run_engine.gd:1243` | `kindled duration` |

### Deepening Dark · `deepening_dark`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Badge and preview wording: “The Umbra is one stage deeper in each combat.” | TRUE | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` | `deepening_dark effect` |
| On room creation it adjusts the starting Umbra stage. | TRUE | `scripts/omen_rules.gd:86` | `deepening_dark effect` |
| Below Heart the base stage advances 1 stage. | TRUE | `scripts/omen_rules.gd:86` | `deepening_dark effect` |
| Duration is 3 completed combats. | TRUE | `scripts/omen_rules.gd:21`, `scripts/omen_rules.gd:38`, `scripts/run_engine.gd:1243` | `deepening_dark duration` |
| The Umbra is one stage deeper in each combat. | FALSE | `scripts/omen_rules.gd:86` | `deepening_dark effect` |
| “one stage” is outside the number or effect vocabulary. | VAGUE | `scripts/omen_rules.gd:86` | `deepening_dark effect` |

### Tithe of Ash · `tithe_of_ash`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Badge and preview wording: “Enemies drop 50% fewer Embers.” | TRUE | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` | `tithe_of_ash effect` |
| Enemy Ember drops are the target. | TRUE | `scripts/omen_rules.gd:123`, `scripts/combat_engine.gd:4911` | `tithe_of_ash effect` |
| The drop multiplier is 50% and the final amount rounds half up. | TRUE | `scripts/omen_rules.gd:123`, `scripts/combat_engine.gd:4911` | `tithe_of_ash effect` |
| Duration is 3 completed combats. | TRUE | `scripts/omen_rules.gd:21`, `scripts/omen_rules.gd:38`, `scripts/run_engine.gd:1243` | `tithe_of_ash duration` |

### Depth 1 · `depth_01`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Guardians stand on more routes.” · The guardian node-pick weight multiplies by 1.6. | TRUE | `scripts/depth_rules.gd:43`, `scripts/section_map_graph.gd:238` | `depth_01 modifier, depth_01 picker` |
| “More routes” leaves the probability and possible count unclear. | VAGUE | `scripts/depth_rules.gd:43`, `scripts/section_map_graph.gd:238` | `depth_01 modifier` |

### Depth 2 · `depth_02`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Enemies strike harder.” · Regular enemies add 1 damage to positive damage actions. Summons do not get the regular-enemy bonus. | TRUE | `scripts/depth_rules.gd:46`, `scripts/depth_rules.gd:69` | `depth_02 modifier, depth_02 picker` |
| “Enemies strike harder” leaves the class and damage amount implicit. | VAGUE | `scripts/depth_rules.gd:46`, `scripts/depth_rules.gd:69` | `depth_02 modifier` |

### Depth 3 · `depth_03`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Guardians strike harder.” · The Guardian category adds 2 damage and includes Guardian helpers. | TRUE | `scripts/depth_rules.gd:46`, `scripts/depth_rules.gd:62` | `depth_03 modifier, depth_03 picker` |
| “Guardians strike harder” leaves the damage amount and helpers implicit. | VAGUE | `scripts/depth_rules.gd:46`, `scripts/depth_rules.gd:62` | `depth_03 modifier` |

### Depth 4 · `depth_04`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Dragons strike harder.” · Dragon damage gains 2. | TRUE | `scripts/depth_rules.gd:46`, `scripts/depth_rules.gd:62` | `depth_04 modifier, depth_04 picker` |
| “Dragons strike harder” leaves the amount and affected action types implicit. | VAGUE | `scripts/depth_rules.gd:46`, `scripts/depth_rules.gd:62` | `depth_04 modifier` |

### Depth 5 · `depth_05`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “The Ember Hearth restores less.” · The Hearth's healing decreases from 6 to 5 before missing-Health caps. | TRUE | `scripts/depth_rules.gd:94`, `scripts/run_engine.gd:1796` | `depth_05 modifier, depth_05 picker` |
| “Restores less” leaves the Health delta implicit. | VAGUE | `scripts/depth_rules.gd:94`, `scripts/run_engine.gd:1796` | `depth_05 modifier` |

### Depth 6 · `depth_06`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “You begin each run wounded.” · Run-start current Health is 85% of max Health, rounded up. | TRUE | `scripts/depth_rules.gd:91`, `scripts/run_engine.gd:184` | `depth_06 modifier, depth_06 picker` |
| “Wounded” does not identify the starting current Health. | VAGUE | `scripts/depth_rules.gd:91`, `scripts/run_engine.gd:184` | `depth_06 modifier` |

### Depth 7 · `depth_07`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Enemies are hardier.” · Regular enemies start at 110% of ordinary max Health, rounded up, excluding summons. | TRUE | `scripts/depth_rules.gd:46`, `scripts/depth_rules.gd:52` | `depth_07 modifier, depth_07 picker` |
| “Hardier” does not name Health or the covered enemy class. | VAGUE | `scripts/depth_rules.gd:46`, `scripts/depth_rules.gd:52` | `depth_07 modifier` |

### Depth 8 · `depth_08`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Guardians are hardier.” · Guardians and their helpers get 110% max Health, rounded up. | TRUE | `scripts/depth_rules.gd:46`, `scripts/depth_rules.gd:52` | `depth_08 modifier, depth_08 picker` |
| “Hardier” omits Health, the amount and Guardian helpers. | VAGUE | `scripts/depth_rules.gd:46`, `scripts/depth_rules.gd:52` | `depth_08 modifier` |

### Depth 9 · `depth_09`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Dragons are hardier.” · Dragons get 108% max Health, rounded up. | TRUE | `scripts/depth_rules.gd:46`, `scripts/depth_rules.gd:52` | `depth_09 modifier, depth_09 picker` |
| “Hardier” omits Health and the amount. | VAGUE | `scripts/depth_rules.gd:46`, `scripts/depth_rules.gd:52` | `depth_09 modifier` |

### Depth 10 · `depth_10`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “You begin each run Hunted.” · A new run starts with Hunted for 2 combats. | TRUE | `scripts/run_engine.gd:221`, `scripts/omen_rules.gd:21` | `depth_10 modifier, depth_10 picker` |

### Depth 11 · `depth_11`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “The Umbra presses closer.” · Umbra sight loses 1 tile in Sections II–VI, with a floor of 1 and Clear/Eclipse exceptions. | TRUE | `scripts/depth_rules.gd:83`, `scripts/combat_engine.gd:349` | `depth_11 modifier, depth_11 picker` |
| “The Umbra presses closer” leaves sight and section timing implicit. | VAGUE | `scripts/depth_rules.gd:83`, `scripts/combat_engine.gd:349` | `depth_11 modifier` |

### Depth 12 · `depth_12`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Rare spells are offered less often.” · Standard rarity-roll weights become 12/7/4/3 for common/rare/epic/legendary. The ordinary full-pool Rare share changes from 8/29 to 7/26. | TRUE | `scripts/depth_rules.gd:97`, `scripts/run_engine.gd:2738` | `depth_12 modifier, depth_12 picker` |
| “Offered less often” leaves the reward source and weight unclear. | VAGUE | `scripts/depth_rules.gd:97`, `scripts/run_engine.gd:2738` | `depth_12 modifier` |

### Depth 13 · `depth_13`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Dragons yield fewer Embers.” · Dragon death and victory Embers total 75% of the adjusted base, with half-up rounding. | TRUE | `scripts/depth_rules.gd:100`, `scripts/run_engine.gd:1309` | `depth_13 modifier, depth_13 picker` |
| “Fewer Embers” omits multiplier and rounding. | VAGUE | `scripts/depth_rules.gd:100`, `scripts/run_engine.gd:1309` | `depth_13 modifier` |

### Depth 14 · `depth_14`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Your body is frailer.” · Run-start max Health decreases by 2. | TRUE | `scripts/depth_rules.gd:88`, `scripts/run_engine.gd:131` | `depth_14 modifier, depth_14 picker` |
| “Your body is frailer” does not identify max Health or the amount. | VAGUE | `scripts/depth_rules.gd:88`, `scripts/run_engine.gd:131` | `depth_14 modifier` |

### Depth 15 · `depth_15`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Events demand more.” · Event Health and max Health costs increase by 1 and Ember costs scale to 125%, rounded up to a multiple of 5. Positive gains stay the same. | TRUE | `scripts/depth_rules.gd:111`, `scripts/depth_rules.gd:118` | `depth_15 modifier, depth_15 picker` |
| “Events demand more” leaves cost types and increases implicit. | VAGUE | `scripts/depth_rules.gd:111`, `scripts/depth_rules.gd:118` | `depth_15 modifier` |

### Depth 16 · `depth_16`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “The Scavenger charges more.” · Scavenger stock buys scale to 110%, rounded up to a multiple of 5. Spell purge keeps its separate fee. | TRUE | `scripts/depth_rules.gd:114`, `scripts/run_engine.gd:1425`, `scripts/run_engine.gd:1651` | `depth_16 modifier, depth_16 picker` |
| “Charges more” leaves the affected service and increase implicit. | VAGUE | `scripts/depth_rules.gd:114`, `scripts/run_engine.gd:1425`, `scripts/run_engine.gd:1651` | `depth_16 modifier` |

### Depth 17 · `depth_17`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Enemies act sooner.” · Regular enemy initiative drops by 1 with a floor of 3. | TRUE | `scripts/depth_rules.gd:77` | `depth_17 modifier, depth_17 picker` |
| “Act sooner” leaves the class, initiative delta and cap implicit. | VAGUE | `scripts/depth_rules.gd:77` | `depth_17 modifier` |

### Depth 18 · `depth_18`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Fatigue bites deeper.” · Fatigue's base damage increases by 1. | TRUE | `scripts/combat_engine.gd:670` | `depth_18 modifier, depth_18 picker` |
| “Fatigue bites deeper” leaves the damage amount implicit. | VAGUE | `scripts/combat_engine.gd:670` | `depth_18 modifier` |

### Depth 19 · `depth_19`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Guardians bring another follower.” · Guardian layout generation attempts to add 1 helper of the selected type to an eligible tile. | TRUE | `scripts/room_generator.gd:326`, `scripts/room_generator.gd:336` | `depth_19 modifier, depth_19 picker` |
| “Another follower” leaves placement and starting roster limits implicit. | VAGUE | `scripts/room_generator.gd:326`, `scripts/room_generator.gd:336` | `depth_19 modifier` |

### Depth 20 · `depth_20`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| “Noctyrax wakes enraged.” · Noctyrax adds 25% Health after the shared dragon scaling and rounding, and 2 damage atop the earlier 2. | TRUE | `scripts/depth_rules.gd:52`, `scripts/depth_rules.gd:62` | `depth_20 modifier, depth_20 picker` |
| “Enraged” does not identify which stats or amounts change. | VAGUE | `scripts/depth_rules.gd:52`, `scripts/depth_rules.gd:62` | `depth_20 modifier` |

### Depth score bonus · `depth_score`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The picker and summary award 5% extra score per Depth, rounded half up. | TRUE | `scripts/depth_rules.gd:139`, `scripts/new_descent_panel.gd:199`, `scripts/run_score_rules.gd:143` | `depth_score bonus` |

### Scavenger stock and prices · `scavenger_prices`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Base quote for common gear is 100 Embers. | TRUE | `scripts/run_engine.gd:1651`, `scripts/run_engine.gd:1662`, `scripts/scavenger_shop_view.gd:1269` | `scavenger_prices price_table` |
| Base quote for rare gear is 240 Embers. | TRUE | `scripts/run_engine.gd:1651`, `scripts/run_engine.gd:1662`, `scripts/scavenger_shop_view.gd:1269` | `scavenger_prices price_table` |
| Base quote for epic gear is 360 Embers. | TRUE | `scripts/run_engine.gd:1651`, `scripts/run_engine.gd:1662`, `scripts/scavenger_shop_view.gd:1269` | `scavenger_prices price_table` |
| Base quote for legendary gear is 540 Embers. | TRUE | `scripts/run_engine.gd:1651`, `scripts/run_engine.gd:1662`, `scripts/scavenger_shop_view.gd:1269` | `scavenger_prices price_table` |
| Base quote for common magic is 50 Embers. | TRUE | `scripts/run_engine.gd:1651`, `scripts/run_engine.gd:1662`, `scripts/scavenger_shop_view.gd:1269` | `scavenger_prices price_table` |
| Base quote for rare magic is 175 Embers. | TRUE | `scripts/run_engine.gd:1651`, `scripts/run_engine.gd:1662`, `scripts/scavenger_shop_view.gd:1269` | `scavenger_prices price_table` |
| Base quote for epic magic is 265 Embers. | TRUE | `scripts/run_engine.gd:1651`, `scripts/run_engine.gd:1662`, `scripts/scavenger_shop_view.gd:1269` | `scavenger_prices price_table` |
| Base quote for legendary magic is 400 Embers. | TRUE | `scripts/run_engine.gd:1651`, `scripts/run_engine.gd:1662`, `scripts/scavenger_shop_view.gd:1269` | `scavenger_prices price_table` |
| Base quote for common item is 25 Embers. | TRUE | `scripts/run_engine.gd:1651`, `scripts/run_engine.gd:1662`, `scripts/scavenger_shop_view.gd:1269` | `scavenger_prices price_table` |
| Base quote for rare item is 40 Embers. | TRUE | `scripts/run_engine.gd:1651`, `scripts/run_engine.gd:1662`, `scripts/scavenger_shop_view.gd:1269` | `scavenger_prices price_table` |
| Base quote for epic item is 60 Embers. | TRUE | `scripts/run_engine.gd:1651`, `scripts/run_engine.gd:1662`, `scripts/scavenger_shop_view.gd:1269` | `scavenger_prices price_table` |
| Sell value is 35% of base price rounded, min 1 for priced stock. | TRUE | `scripts/run_engine.gd:1651`, `scripts/run_engine.gd:1662`, `scripts/scavenger_shop_view.gd:1269` | `scavenger_prices d0_debtfalse` |
| The amount quoted is the amount paid. | FALSE | `scripts/run_engine.gd:1651`, `scripts/run_engine.gd:1662`, `scripts/scavenger_shop_view.gd:1269` | `scavenger_prices d0_debttrue, scavenger_prices d16_debttrue` |

### Scavenger purge · `scavenger_purge`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The first purge costs 50 Embers. | TRUE | `scripts/run_engine.gd:1425`, `scripts/run_engine.gd:1436` | `scavenger_purge prices_and_payment` |
| Each prior paid purge adds 25 Embers. | TRUE | `scripts/run_engine.gd:1425`, `scripts/run_engine.gd:1436` | `scavenger_purge prices_and_payment` |
| The paid action removes 1 selected spell. | TRUE | `scripts/run_engine.gd:1425`, `scripts/run_engine.gd:1436` | `scavenger_purge prices_and_payment` |

### Scavenger dialogue · `scavenger_dialogue`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The greeting mentions cards, steel and bottled items, which the stock can contain. | TRUE | `scripts/dialogue_engine.gd:35`, `scripts/run_engine.gd:2880` | `scavenger_prices price_table` |

### Linger · `hearth_linger`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Heal, continue. The chip gives the actual recoverable amount (6 at Depth 0, 5 at Depth 5 in the wounded fixture). | TRUE | `scripts/run_scene.gd:15265`, `scripts/run_engine.gd:1799` | `hearth_linger depth0, hearth_linger depth5` |

### Purge · `hearth_purge`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Remove 1 spell without spending Embers and continue. | TRUE | `scripts/run_scene.gd:15285`, `scripts/run_engine.gd:1436` | `hearth_purge free_remove` |

### Embrace · `hearth_embrace`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Bank the amount shown from held Embers and end the run. | TRUE | `scripts/run_scene.gd:15271`, `scripts/run_scene.gd:28603` | `hearth_embrace wallet_quote` |

### Draw Strength · `hearth_strength`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Spend the quoted level cost, gain a level and +1 Skill Point, and continue. | TRUE | `scripts/run_scene.gd:15273`, `scripts/run_scene.gd:30712`, `scripts/run_engine.gd:2002` | `hearth_strength level_quote` |

### Warband · `warband`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The successful bounty uses the enhanced 1.5× Ember pool. The Captain's spoils are an equipment drop. | TRUE | `scripts/run_engine.gd:1281`, `scripts/special_encounter_library.gd:54`, `scripts/special_encounter_library.gd:71` | `warband reward_profile` |

### Umbral Snare · `umbral_snare`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| Normal combat reward, plus 6 Embers per open door. Doors are counted at escape. | TRUE | `scripts/special_encounter_library.gd:50`, `scripts/snare_room_rules.gd:177` | `umbral_snare exit_bonus` |

### Ember Hoarder · `ember_hoarder`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| The reward line fills in the actual bonus from the hoard, 7 in the fixture. | TRUE | `scripts/run_engine.gd:1286`, `scripts/hoarder_room_rules.gd:204` | `ember_hoarder hoard` |

### Last Light · `last_light`

| Claim | Verdict | Evidence | Witness |
| --- | --- | --- | --- |
| At dawn the healing gives 2 Health per lit brazier up to 6, then caps at missing Health. | TRUE | `scripts/last_light_rules.gd:105`, `scripts/last_light_rules.gd:113`, `scripts/run_engine.gd:1362` | `last_light dawn_bonus` |

## Chosen defaults

The probe uses seed 57, a 10×10 stone combat board with a wall border and 60-Health units. Event fixtures use 17 of 40 Health, 240 held Embers, two pack consumables and three spell slots. Event choice controls use an 18-point headless fixture. Threshold, price, roster and positioning fixtures are local to the probe scripts. The two checkpoint names are `user://txt57_event.save` and `user://txt57_omens.save` in the task runner's isolated home.

## Not audited

The catalog pass covers each listed owner. The probe samples concrete seeded reward rolls, rather than enumerating every possible deck, room and offer combination. The Demo export gate was source-traced and the standard build branch was exercised headless. Relic descriptions embedded in the two boon choices retain their prior relic audit.

## All-TRUE owners

| Owner | Key evidence |
| --- | --- |
| Training Sword · `training_sword` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Iron Cleaver · `iron_cleaver` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Duelist Rapier · `duelist_rapier` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Grave Greatsword · `grave_greatsword` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Splintered Shield · `splintered_shield` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Ward-Kite · `ward_kite` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Chain Guard · `chain_guard` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Mirror Guard · `mirror_guard` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Patched Cloak · `patched_cloak` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Boiled Leather · `boiled_leather` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Glassbone Cuirass · `glassbone_cuirass` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Undertaker Plate · `undertaker_plate` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Skirmisher Boots · `skirmisher_boots` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Dust Tabi · `dust_tabi` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Trapdoor Spurs · `trapdoor_spurs` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Gravewind Soles · `gravewind_soles` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Cracked Lantern · `cracked_lantern` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Ember Pendant · `ember_pendant` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Clockwork Arrowhead · `clockwork_arrowhead` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Sealed Cyclone · `sealed_cyclone` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Sawtooth Knife · `sawtooth_knife` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Stormstring Bow · `stormstring_bow` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Hookspine Halberd · `hookspine_halberd` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Phoenix Brand · `phoenix_brand` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Buckler of Nails · `buckler_of_nails` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Lodestone Buckler · `lodestone_buckler` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Witchglass Aegis · `witchglass_aegis` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Sunken Anchor · `sunken_anchor` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Stitcher Apron · `stitcher_apron` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Cinderweave Mail · `cinderweave_mail` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Rimeplate Harness · `rimeplate_harness` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Voidsilk Carapace · `voidsilk_carapace` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Hobnail Grips · `hobnail_grips` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Static Spurs · `static_spurs` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Cloudstep Sandals · `cloudstep_sandals` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Worldroot Greaves · `worldroot_greaves` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Bone Dice · `bone_dice` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Rime Locket · `rime_locket` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Ember Hourglass · `ember_hourglass` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Crown of Thorns · `crown_of_thorns` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Windlass Repeater · `windlass_repeater` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| War-Dancer Sash · `war_dancer_sash` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Glacial Bulwark · `glacial_bulwark` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Pilgrim Vestments · `pilgrim_vestments` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Geode Charm · `geode_charm` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Doppel Doll · `doppel_doll` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| War Maul · `war_maul` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Hunting Spear · `hunting_spear` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Tinker's Knives · `tinkers_knives` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Dawnlight Censer · `dawnlight_censer` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Galewhip · `galewhip` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Parrying Dagger · `parrying_dagger` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Sunward Targe · `sunward_targe` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Basalt Pavise · `basalt_pavise` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Thornmail · `thornmail` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Stormweave Robe · `stormweave_robe` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Ironshod Sabatons · `ironshod_sabatons` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Monk's Wraps · `monks_wraps` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Stormglass Orb · `stormglass_orb` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Gambler's Watch · `gamblers_watch` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Oathstone · `oathstone` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Tourney Lance · `tourney_lance` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Rimebite Hatchet · `rimebite_hatchet` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Worldbreaker · `worldbreaker` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Tower Shield · `tower_shield` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Grapple Hook · `grapple_hook` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Quarrymail · `quarrymail` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Gale Cloak · `gale_cloak` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Frostwalkers · `frostwalkers` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Emberstriders · `emberstriders` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Dawnwalkers · `dawnwalkers` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Headsman's Coin · `headsmans_coin` | `scripts/item_preview_builders.gd:102`, `scripts/run_engine.gd:1504` |
| Reaver's Edge · `reavers_edge` | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` |
| Slow Burn · `slow_burn` | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` |
| Conductor · `conductor` | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` |
| Off Balance · `off_balance` | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` |
| Stormwall · `stormwall` | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` |
| Granite · `granite` | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` |
| Rockfall · `rockfall` | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` |
| Living Rock · `living_rock` | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` |
| Lamplight · `lamplight` | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` |
| Dawn · `dawn` | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` |
| Deep Winter · `deep_winter` | `scripts/skill_tree_plate.gd:71`, `scripts/skill_tree_library.gd:74` |
| Points per level · `points_per_level` | `scripts/skill_tree_library.gd:92`, `scripts/progression_store.gd:1613` |
| Twist needs dial ranks · `twist_needs_dial_ranks` | `scripts/skill_tree_library.gd:126`, `scripts/skill_tree_library.gd:130` |
| Mastery needs dial ranks · `mastery_needs_dial_ranks` | `scripts/skill_tree_library.gd:137` |
| Mastery needs twist · `mastery_needs_twist` | `scripts/skill_tree_library.gd:139` |
| Mastery needs points spent · `mastery_needs_points_spent` | `scripts/skill_tree_library.gd:141` |
| Masteries per build · `masteries_per_build` | `scripts/skill_tree_library.gd:104`, `scripts/skill_tree_library.gd:134`, `scripts/skill_tree_plate.gd:78` |
| Reset cost moltshards · `reset_cost_moltshards` | `scripts/skill_tree_plate.gd:246`, `scripts/progression_store.gd:2047` |
| Demo masteries locked · `demo_masteries_locked` | `scripts/skill_tree_library.gd:110`, `scripts/demo_build.gd:5` |
| Fire path · `path_fire` | `scripts/skill_tree_library.gd:43`, `scripts/skill_tree_view.gd:79`, `scripts/skill_tree_plate.gd:79` |
| Lightning path · `path_lightning` | `scripts/skill_tree_library.gd:43`, `scripts/skill_tree_view.gd:79`, `scripts/skill_tree_plate.gd:79` |
| Air path · `path_air` | `scripts/skill_tree_library.gd:43`, `scripts/skill_tree_view.gd:79`, `scripts/skill_tree_plate.gd:79` |
| Earth path · `path_earth` | `scripts/skill_tree_library.gd:43`, `scripts/skill_tree_view.gd:79`, `scripts/skill_tree_plate.gd:79` |
| Light path · `path_light` | `scripts/skill_tree_library.gd:43`, `scripts/skill_tree_view.gd:79`, `scripts/skill_tree_plate.gd:79` |
| Ice path · `path_ice` | `scripts/skill_tree_library.gd:43`, `scripts/skill_tree_view.gd:79`, `scripts/skill_tree_plate.gd:79` |
| Elemental Gift · `elemental_gift` | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` |
| Armory · `armory` | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` |
| Heirloom · `heirloom` | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` |
| Purge · `purge` | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` |
| Focus · `focus` | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` |
| Vitality · `vitality` | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` |
| Trinket · `trinket` | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` |
| Blood Price · `blood_price` | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` |
| Debt · `debt` | `scripts/opening_boon_card.gd:94`, `scripts/opening_boon_rules.gd:264` |
| Boon dialogue · offer · `dialogue_offer` | `scripts/opening_boon_flow.gd:36` |
| Boon dialogue · taken · `dialogue_taken` | `scripts/opening_boon_flow.gd:70` |
| Boon dialogue · declined · `dialogue_declined` | `scripts/opening_boon_rules.gd:158`, `scripts/opening_boon_rules.gd:212` |
| Boon dialogue · decline · `dialogue_decline` | `scripts/opening_boon_overlay.gd:115` |
| Boon dialogue · heirloom prompt · `dialogue_heirloom_prompt` | `scripts/opening_boon_rules.gd:39`, `scripts/opening_boon_rules.gd:249` |
| Boon dialogue · leave nothing · `dialogue_leave_nothing` | `scripts/opening_boon_rules.gd:249`, `scripts/progression_store.gd:2095` |
| Boon dialogue · heirloom confirmation · `dialogue_heirloom_confirmation` | `scripts/opening_boon_rules.gd:249`, `scripts/dialogue_engine.gd:154` |
| Boon dialogue · back · `dialogue_back` | `scripts/opening_boon_overlay.gd:164` |
| The Lost Cartographer · Take the purse · `lost_cartographer/embers` | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` |
| The Lost Cartographer · Study the charts · `lost_cartographer/survey` | `scripts/event_rules.gd:155`, `scripts/event_rules.gd:345`, `scripts/event_rules.gd:557` |
| The Bloodletter's Basin · Bleed into the basin · `bloodletters_basin/bleed` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Bloodletter's Basin · Reach in · `bloodletters_basin/reach` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Bloodletter's Basin · Leave · `bloodletters_basin/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Ossuary Gamblers · Stake 50 Embers · `ossuary_gamblers/wager_embers` | `scripts/event_rules.gd:115`, `scripts/depth_rules.gd:118` |
| The Ossuary Gamblers · Stake a little of yourself · `ossuary_gamblers/wager_blood` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Ossuary Gamblers · Leave the circle empty · `ossuary_gamblers/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Hanged Knight · Cut him down · `hanged_knight/cut` | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` |
| The Hanged Knight · Take what you can reach · `hanged_knight/boots` | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` |
| The Hanged Knight · Leave him swinging · `hanged_knight/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Whispering Well · Drop Embers in · `whispering_well/ember` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Whispering Well · Leave · `whispering_well/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Weeping Statue · Pry out the gem · `weeping_statue/gem` | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` |
| The Weeping Statue · Pray beneath her · `weeping_statue/pray` | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:70`, `scripts/event_rules.gd:538` |
| The Weeping Statue · Leave · `weeping_statue/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Collector of Names · Give your name · `name_collector/give` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Collector of Names · Give a false name · `name_collector/false` | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` |
| The Collector of Names · Refuse · `name_collector/refuse` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Moth-Eaten Library · Search the shelves · `moth_library/search` | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943` |
| The Moth-Eaten Library · Burn them for warmth · `moth_library/burn` | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:70`, `scripts/event_rules.gd:538` |
| The Moth-Eaten Library · Leave · `moth_library/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Starving Pilgrim · Give him an item · `starving_pilgrim/item` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Starving Pilgrim · Give him Embers · `starving_pilgrim/embers` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Starving Pilgrim · Take his offering bowl · `starving_pilgrim/rob` | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` |
| The Abandoned Forge · Reforge your armor · `abandoned_forge/armor` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Abandoned Forge · Leave the tools in order · `abandoned_forge/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| Shrine of the Last Door · Kneel at the threshold · `shrine_last_door/kneel` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| Shrine of the Last Door · Take a candle · `shrine_last_door/candle` | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` |
| Shrine of the Last Door · Leave · `shrine_last_door/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Fallen Lantern-Bearer · Take his lantern · `fallen_lantern_bearer/lantern` | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` |
| The Fallen Lantern-Bearer · Search the satchel · `fallen_lantern_bearer/satchel` | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83` |
| The Fallen Lantern-Bearer · Leave him his light · `fallen_lantern_bearer/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Mirror of Second Skins · Take its hand · `mirror_of_skins/hand` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Mirror of Second Skins · Let it choose for you · `mirror_of_skins/trade` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Mirror of Second Skins · Shatter the glass · `mirror_of_skins/shatter` | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` |
| The Breathing Sarcophagus · Push the lid open · `sealed_sarcophagus/open` | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` |
| The Breathing Sarcophagus · Reach through the gap · `sealed_sarcophagus/reach` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Breathing Sarcophagus · Let it sleep · `sealed_sarcophagus/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Ember Usurer · Borrow · `ember_usurer/borrow` | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` |
| The Ember Usurer · Buy from his coat · `ember_usurer/buy` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Ember Usurer · Leave · `ember_usurer/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Petrified Pilgrims · Chip their purses free · `petrified_pilgrims/purses` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Petrified Pilgrims · Leave · `petrified_pilgrims/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Root-Choked Vault · Tear through the roots · `root_choked_vault/tear` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Root-Choked Vault · Squeeze through the gap · `root_choked_vault/squeeze` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Root-Choked Vault · Leave · `root_choked_vault/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Cinder Supplicant · Offer your hand · `cinder_supplicant/hand` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Cinder Supplicant · Feed it Embers · `cinder_supplicant/embers` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Cinder Supplicant · Leave · `cinder_supplicant/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Ember Font · Quench your weapon · `ember_font/quench` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Ember Font · Pull a blade from the font · `ember_font/pull` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Ember Font · Leave · `ember_font/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Bell of the Gale · Ring it · `bell_of_the_gale/ring` | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` |
| The Bell of the Gale · Strip its bronze · `bell_of_the_gale/strip` | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` |
| The Bell of the Gale · Leave it to the wind · `bell_of_the_gale/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Wind-Cut Bridge · Run across · `windcut_bridge/run` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Wind-Cut Bridge · Crawl across · `windcut_bridge/crawl` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Wind-Cut Bridge · Leave · `windcut_bridge/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Frozen Champion · Shatter the ice · `frozen_champion/shatter` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Frozen Champion · Thaw her with Embers · `frozen_champion/thaw` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Frozen Champion · Leave her watching · `frozen_champion/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Hoarfrost Spring · Fill a flask · `hoarfrost_spring/flask` | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83` |
| The Hoarfrost Spring · Leave · `hoarfrost_spring/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Storm-Struck Obelisk · Grasp it · `storm_obelisk/grasp` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Storm-Struck Obelisk · Chip a shard loose · `storm_obelisk/shard` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Storm-Struck Obelisk · Leave · `storm_obelisk/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Tempest Choir · Join the hymn · `tempest_choir/join` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Tempest Choir · Rob the collection plate · `tempest_choir/steal` | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` |
| The Tempest Choir · Leave · `tempest_choir/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Umbral Bargain · Accept · `umbral_bargain/accept` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Umbral Bargain · Haggle · `umbral_bargain/haggle` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Umbral Bargain · Refuse · `umbral_bargain/refuse` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| Your Own Body · Search it · `your_own_body/search` | `scripts/event_rules.gd:291`, `scripts/event_preview.gd:83` |
| Your Own Body · Bury it · `your_own_body/bury` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| Your Own Body · Walk on · `your_own_body/walk` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Toll Collector · Pay the toll · `toll_collector/pay` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Toll Collector · Take the lockbox · `toll_collector/take` | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` |
| The Drowned Chapel · Wade to the altar · `drowned_chapel/wade` | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` |
| The Drowned Chapel · Leave · `drowned_chapel/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Patient Surgeon · Pay for stitches · `patient_surgeon/stitches` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Patient Surgeon · Sell him a pint · `patient_surgeon/sell` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Patient Surgeon · Leave · `patient_surgeon/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Twin Doors · The warm door · `twin_doors/warm` | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` |
| The Twin Doors · The cold door · `twin_doors/cold` | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943` |
| The Tinker's Cart · Just take one · `tinkers_cart/steal` | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` |
| The Tinker's Cart · Leave · `tinkers_cart/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Candle Auction · Bid high · `candle_auction/high` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Candle Auction · Bid low · `candle_auction/low` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Candle Auction · Sell your paddle · `candle_auction/sell` | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` |
| The Sleeper · Cut its purse · `the_sleeper/rob` | `scripts/event_rules.gd:229`, `scripts/event_preview.gd:74`, `scripts/event_rules.gd:540` |
| The Sleeper · Take the long way · `the_sleeper/around` | `scripts/event_rules.gd:155`, `scripts/event_rules.gd:345`, `scripts/event_rules.gd:557` |
| The Ash Confessional · Confess a little · `ash_confessional/some` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Ash Confessional · Confess everything · `ash_confessional/all` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Ash Confessional · Say nothing · `ash_confessional/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Last Expedition · Take their gear · `last_expedition/take` | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` |
| The Hungry Door · Feed it something · `hungry_door/item` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Hungry Door · Feed it your blood · `hungry_door/blood` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Hungry Door · Leave · `hungry_door/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Ember Shaft · Climb down · `ember_shaft/climb` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Ember Shaft · Throw one in · `ember_shaft/offer` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Ember Shaft · Leave · `ember_shaft/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Blind Scribe · Make it longer · `blind_scribe/longer` | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` |
| The Blind Scribe · Make it better · `blind_scribe/better` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Quarry's Mouth · Dig out the seam · `quarry_mouth/dig` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Quarry's Mouth · Press your skin to it · `quarry_mouth/press` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Quarry's Mouth · Leave · `quarry_mouth/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Kiln of Names · Fire it · `kiln_of_names/fire` | `scripts/event_rules.gd:223`, `scripts/event_preview.gd:72`, `scripts/event_rules.gd:539` |
| The Kiln of Names · Smash it · `kiln_of_names/smash` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Kiln of Names · Leave · `kiln_of_names/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Howling Gallery · Listen · `howling_gallery/listen` | `scripts/event_rules.gd:195`, `scripts/event_rules.gd:405`, `scripts/run_engine.gd:3943` |
| The Howling Gallery · Stop your ears · `howling_gallery/stop` | `scripts/event_rules.gd:155`, `scripts/event_rules.gd:345`, `scripts/event_rules.gd:557` |
| The Glass Lake · Break the ice · `glass_lake/break` | `scripts/event_rules.gd:233`, `scripts/event_rules.gd:367` |
| The Glass Lake · Bow to them · `glass_lake/bow` | `scripts/event_rules.gd:332`, `scripts/omen_rules.gd:21`, `scripts/event_rules.gd:552` |
| The Glass Lake · Leave · `glass_lake/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Copper Saint · Take the halo · `copper_saint/halo` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Copper Saint · Stand in the water · `copper_saint/stand` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Copper Saint · Leave · `copper_saint/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| The Last Hearth · Warm your hands · `last_hearth/warm` | `scripts/event_rules.gd:218`, `scripts/event_preview.gd:70`, `scripts/event_rules.gd:538` |
| The Last Hearth · Take a coal · `last_hearth/coal` | `scripts/event_rules.gd:134`, `scripts/depth_rules.gd:127` |
| The Last Hearth · Walk on · `last_hearth/leave` | `scripts/event_rules.gd:168`, `scripts/event_rules.gd:195` |
| Ember Ward · `ember_ward` | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` |
| Stone Vow · `stone_vow` | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` |
| Quickened Blood · `quickened_blood` | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` |
| Lantern Sight · `lantern_sight` | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` |
| Ember Tithe · `ember_tithe` | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` |
| Dread · `dread` | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` |
| Kindled · `kindled` | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` |
| Tithe of Ash · `tithe_of_ash` | `scripts/omen_badges.gd:70`, `scripts/event_rules.gd:523` |
| Depth 10 · `depth_10` | `scripts/run_engine.gd:221`, `scripts/omen_rules.gd:21` |
| Depth score bonus · `depth_score` | `scripts/depth_rules.gd:139`, `scripts/new_descent_panel.gd:199`, `scripts/run_score_rules.gd:143` |
| Scavenger purge · `scavenger_purge` | `scripts/run_engine.gd:1425`, `scripts/run_engine.gd:1436` |
| Scavenger dialogue · `scavenger_dialogue` | `scripts/dialogue_engine.gd:35`, `scripts/run_engine.gd:2880` |
| Linger · `hearth_linger` | `scripts/run_scene.gd:15265`, `scripts/run_engine.gd:1799` |
| Purge · `hearth_purge` | `scripts/run_scene.gd:15285`, `scripts/run_engine.gd:1436` |
| Embrace · `hearth_embrace` | `scripts/run_scene.gd:15271`, `scripts/run_scene.gd:28603` |
| Draw Strength · `hearth_strength` | `scripts/run_scene.gd:15273`, `scripts/run_scene.gd:30712`, `scripts/run_engine.gd:2002` |
| Warband · `warband` | `scripts/run_engine.gd:1281`, `scripts/special_encounter_library.gd:54`, `scripts/special_encounter_library.gd:71` |
| Umbral Snare · `umbral_snare` | `scripts/special_encounter_library.gd:50`, `scripts/snare_room_rules.gd:177` |
| Ember Hoarder · `ember_hoarder` | `scripts/run_engine.gd:1286`, `scripts/hoarder_room_rules.gd:204` |
| Last Light · `last_light` | `scripts/last_light_rules.gd:105`, `scripts/last_light_rules.gd:113`, `scripts/run_engine.gd:1362` |
