# txt-46 · Rules-text vocabulary audit

Snapshot of `codex/txt-46` at `ff5d818eb`. The [census](census.tsv) includes source IDs, surfaces, visible text and source markup where the rendering path exposes it. Markers such as `⟦icon:move⟧` and `⟦diagram:cross⟧` transcribe graphics. Counts are unique rendered records per source and surface, with paragraph wrapping folded and distinct rows kept. The same wording can appear on multiple surfaces.

## Reproduce

```sh
python3 -B tools/txt46/report.py
```

The report driver runs this command.

```sh
python3 tools/godot_task_runner.py --task-id txt-46 --stream -- godot --headless --path . --script tools/txt46/census.gd
```

`TXT46_COMPLETE 10955`

| Surface | Lines |
| --- | ---: |
| Card face | 782 |
| Rite card | 27 |
| Item card | 76 |
| Card keyword pop-up | 1510 |
| Keyword tooltip | 105 |
| Status tooltip | 60 |
| Grimoire | 1629 |
| Active Rite chip | 20 |
| Relic | 100 |
| Relic keyword pop-up | 240 |
| Gear | 436 |
| Item inspection | 24 |
| Skill | 29 |
| Event choice preview | 640 |
| Event result | 494 |
| Scavenger offer | 1307 |
| Scavenger keyword pop-up | 923 |
| Graftwright offer | 540 |
| Graftwright keyword pop-up | 433 |
| Graftwright inspection | 152 |
| Enemy intent rows | 310 |
| Enemy intent pop-up | 392 |
| Enemy move rows | 258 |
| Pre-battle Known Moves | 413 |
| Pre-battle move pop-up | 37 |
| Battlefield rule | 18 |
| **Total** | **10955** |

| Problem kind | Findings |
| --- | ---: |
| Unteached terms | 131 |
| Keyword case errors | 11 |
| Template drift | 23 |

## Findings

Each row identifies a single problem on one source and surface. A comparison quotes an existing in-game line or the relevant clause. `NEEDS_WORDING` marks cases with no equivalent approved line located.

### Unteached terms

| Source ID | Surface | Rendered line | Problem kind | Guide rule and reason | Approved comparison |
| --- | --- | --- | --- | --- | --- |
| `rite_of_tailwinds` | Rite card | Gain 1 extra independent Movement each turn. Your Push and Pull Move targets 1 tile farther. | Unteached terms | R25 · Movement. “independent” names an implementation distinction with no player definition. | “Gain 1 Movement each turn.” (`pilgrim_boots`) |
| `skill_dawnbrand` | Keyword tooltip | The first direct attack each turn against an enemy in ⟦icon:illuminate⟧ inflicts ⟦icon:expose⟧ 1. | Unteached terms | R25 · Damage. “Direct attack” names a class. The skill leaves the player to infer which hits qualify. | `NEEDS_WORDING` |
| `omen:deepening_dark` | Status tooltip | 3 fights left | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:dread` | Status tooltip | 3 fights left | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:ember_tithe` | Status tooltip | 3 fights left | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:ember_ward` | Status tooltip | 3 fights left | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:hunted` | Status tooltip | 2 fights left | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:hunted` | Status tooltip | Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. | Unteached terms | R6, R25 · Receiving a term. “Normal combat” supplies no eligibility definition for the added enemy. | `NEEDS_WORDING` |
| `omen:kindled` | Status tooltip | 2 fights left | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:lantern_sight` | Status tooltip | 4 fights left | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:leaden_limbs` | Status tooltip | 3 fights left | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:quickened_blood` | Status tooltip | 3 fights left | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:stone_vow` | Status tooltip | 3 fights left | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:tithe_of_ash` | Status tooltip | 3 fights left | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `combat:board` | Grimoire | Cards target board tiles. Each legal target meets the card's Range, line of sight, occupancy and terrain rules. Card previews show legal targets, affected tiles and projected results. Press Z to undo free Movement before you play a card. Movement that reveals or triggers something cannot be undone. Each enemy shows the damage of its next attack and its place in the turn order. Red tiles will be hit before your next turn. Press I to see each enemy's full plan. | Unteached terms | R25 · Unit, Tile, Terrain. “Occupancy” names a targeting condition in engine terms. | `NEEDS_WORDING` |
| `combat:turn_clock` | Grimoire | Playing a card adds the card's Time to the acting unit's turn delay. A beat is a battlefield rule's slot on the turn rail. | Unteached terms | R25 · Next turn. “Turn delay” sounds like a second resource beside Time. | “Spending Time makes your next turn come later.” (`time`) |
| `enemy:bile_bloomer` | Grimoire | It bursts in a spray of flying stone that leaves Rubble around it, and flicks shards that make the next hit on you land harder. It grows Stoneskin, and Rubble beside it makes that skin thicker. | Unteached terms | R14, R24 · Adjacency, Area. “Around” leaves the affected tiles unstated. | `NEEDS_WORDING` |
| `enemy:cinder_ooze` | Grimoire | It oozes after you and leaves Fire wherever it strikes, and it soaks up nearby flames to harden its crust. When it dies, it can split into two Cinder Droplets. | Unteached terms | R14, R21, R25 · Ground. “Nearby flames” obscures which Fire tiles the move affects. | `NEEDS_WORDING` |
| `enemy:harrier` | Grimoire | It harries you with its spear from range, and its hardest throws punch through Block. It skips back out of reach, or rushes in to stab. | Unteached terms | R21, R25 · Damage. “Punch through Block” hides the defence interaction behind figurative copy. | “Damage from this attack ignores Block and Stoneskin.” (`pierce`) |
| `enemy:iskaldra` | Grimoire | Iskaldra wraps itself in layers of Crystal Mantle, lances the floor with Ice and claws at close range. Each layer widens Shatterstorm, Frostbite hurts each unit standing on Ice, and Rime Spitters fight at its side. | Unteached terms | R21, R25 · Damage. “Hurts” replaces the game’s damage verb. | “On each Frostbite beat, each unit on Ice takes X damage.” (`frostbite`) |
| `enemy:iskaldra` | Grimoire | Move 1 · Melee 7 · · Range 1, +1 per Crystal Mantle · removes all Crystal Mantle | Unteached terms | R11, R25 · Each/all. The summary groups the layers as an unqualified 'all'. | “Each layer extends Iskaldra's Shatterstorm by 1 tile, and Shatterstorm breaks the remaining layers.” (`combat:crystal_armor`) |
| `enemy:vyraketh` | Grimoire | Vyraketh rains cinders that Mark the floor and set it burning, breathes flame and bites hard up close. Wildfire spreads its fires to the tiles around them, Crownfire sets off its Marked fires at once, and Cinder Droplets fight at its side. | Unteached terms | R14, R24 · Adjacency, Area. “Around” obscures the Wildfire spread geometry. | “On each Wildfire beat, when Vyraketh breathes, each Fire tile spreads to each adjacent tile.” (`vyraketh`) |
| `enemy:warden` | Grimoire | It marches in behind its shield and swings a spiked mace, or stamps down to hit everything beside it. It can also give Block to each other enemy. | Unteached terms | R11, R14 · Each/all, Adjacency. “Everything beside it” replaces the defined affected set with an imprecise phrase. | `NEEDS_WORDING` |
| `keyword:shock` | Grimoire | When a card Shocks on each hit, Chain and conducted hits also Shock. | Unteached terms | R25 · Ground. “Conducted hits” names a class of hit without defining the class. | `NEEDS_WORDING` |
| `magick:rite_of_tailwinds` | Grimoire | Gain 1 extra independent Movement each turn. Your Push and Pull Move targets 1 tile farther. | Unteached terms | R25 · Movement. “independent” names an implementation distinction with no player definition. | “Gain 1 Movement each turn.” (`pilgrim_boots`) |
| `omen:deepening_dark` | Grimoire | Lasts 3 fights. | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:dread` | Grimoire | Lasts 3 fights. | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:ember_tithe` | Grimoire | Lasts 3 fights. | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:ember_ward` | Grimoire | Lasts 3 fights. | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:hunted` | Grimoire | Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. | Unteached terms | R6, R25 · Receiving a term. “Normal combat” supplies no eligibility definition for the added enemy. | `NEEDS_WORDING` |
| `omen:hunted` | Grimoire | Lasts 2 fights. | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:kindled` | Grimoire | Lasts 2 fights. | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:lantern_sight` | Grimoire | Lasts 4 fights. | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:leaden_limbs` | Grimoire | Lasts 3 fights. | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:quickened_blood` | Grimoire | Lasts 3 fights. | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:stone_vow` | Grimoire | Lasts 3 fights. | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `omen:tithe_of_ash` | Grimoire | Lasts 3 fights. | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `rite_of_tailwinds` | Active Rite chip | Rite: gain 1 extra independent Movement each turn. Your Push and Pull Move targets 1 tile farther. | Unteached terms | R25 · Movement. “independent” names an implementation distinction with no player definition. | “Gain 1 Movement each turn.” (`pilgrim_boots`) |
| `changelings_rattle` | Relic | When an enemy destroys your ⟦icon:illusion⟧Illusion, that enemy suffers Stagger 3 and ⟦icon:expose⟧Expose 2. | Unteached terms | R21, R25 · Receiving a term. “Suffers” replaces the game's receiving verb. | `NEEDS_WORDING` |
| `coalheart_crucible` | Relic | ⟦icon:surface_fire⟧Fire also conducts hits from your Lightning cards. Those hits remove the Fire on each tile the hits conduct through. | Unteached terms | R21, R25 · Ground. “Conducts” is used as an engine verb for routing damage through ground. | “Lightning cards also hit through connected Electrified tiles.” (`keyword:chain`) |
| `flint_edge` | Relic | Your Melee attacks remove the ⟦icon:surface_fire⟧Fire, ⟦icon:surface_ice⟧Ice or ⟦icon:surface_electrified⟧Electrified under the target to deal 3 more damage. | Unteached terms | R25 · Target, Tile. “Under the target” describes the tile by position instead of naming the target's tile. | `NEEDS_WORDING` |
| `resonant_clapper` | Relic | Your Chain deals 25% more damage per enemy it already hit. Empty relays and conduction-only hits neither count nor gain this bonus. | Unteached terms | R25 · Ground. “Empty relays” and “conduction-only hits” ask the player to distinguish two hit types the rules never name. | `NEEDS_WORDING` |
| `stormroad_coil` | Relic | Your single-target Ranged attacks can relay once through an ⟦icon:surface_electrified⟧Electrified tile, with normal Range on each leg. | Unteached terms | R25 · Ground. “Leg” is used as a rules unit for segments of this attack. The Chain definition only teaches tiles as relays. | `NEEDS_WORDING` |
| `widow_thread` | Relic | While you have an ⟦icon:illusion⟧Illusion, your attacks apply +1 ⟦icon:expose⟧Expose. | Unteached terms | R21, R25 · Receiving a term. “Apply” replaces the game's receiving verb for Expose. | `NEEDS_WORDING` |
| `board_pickup` | Gear | Step on it to claim. It crumbles when the fight ends. | Unteached terms | R25 · Whole fight. The gear pickup expires at combat end. “Fight” is a second name for combat. | `NEEDS_WORDING` |
| `dawnbrand` | Skill | The first direct attack each turn against an enemy in ⟦icon:illuminate⟧ inflicts ⟦icon:expose⟧ 1. | Unteached terms | R25 · Damage. “Direct attack” names a class. The skill leaves the player to infer which hits qualify. | `NEEDS_WORDING` |
| `bell_of_the_gale/ring` | Event choice preview | Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `bell_of_the_gale/ring` | Event choice preview | Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 fights) | Unteached terms | R6, R25 · Receiving a term. “Normal combat” supplies no eligibility definition for the added enemy. | `NEEDS_WORDING` |
| `bell_of_the_gale/ring` | Event choice preview | Blessing: Quickened Blood. Your first turn in each combat has 1 extra ⟦icon:card_play⟧. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `blind_scribe/longer` | Event choice preview | Bane: Deepening Dark. The ⟦icon:umbra⟧ is one stage deeper in each combat. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `copper_saint/stand` | Event choice preview | Blessing: Quickened Blood. Your first turn in each combat has 1 extra ⟦icon:card_play⟧. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `drowned_chapel/wade` | Event choice preview | Bane: Leaden Limbs. Your first turn in each combat has 1 less ⟦icon:move⟧. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `drowned_chapel/wash` | Event choice preview | Bane: Deepening Dark. The ⟦icon:umbra⟧ is one stage deeper in each combat. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `ember_font/quench` | Event choice preview | Bane: Kindled. Start each combat standing on ⟦icon:surface_fire⟧. (2 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `ember_shaft/offer` | Event choice preview | Blessing: Ember Tithe. Enemies drop 50% more Embers. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `ember_usurer/borrow` | Event choice preview | Bane: Tithe of Ash. Enemies drop 50% fewer Embers. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `fallen_lantern_bearer/lantern` | Event choice preview | Blessing: Lantern Sight. Start each combat with 3 turns of ⟦icon:vision⟧. (4 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `glass_lake/bow` | Event choice preview | Blessing: Lantern Sight. Start each combat with 3 turns of ⟦icon:vision⟧. (4 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `glass_lake/break` | Event choice preview | Bane: Leaden Limbs. Your first turn in each combat has 1 less ⟦icon:move⟧. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `hanged_knight/cut` | Event choice preview | Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `hanged_knight/cut` | Event choice preview | Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 fights) | Unteached terms | R6, R25 · Receiving a term. “Normal combat” supplies no eligibility definition for the added enemy. | `NEEDS_WORDING` |
| `hoarfrost_spring/bathe` | Event choice preview | Bane: Leaden Limbs. Your first turn in each combat has 1 less ⟦icon:move⟧. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `howling_gallery/listen` | Event choice preview | Bane: Dread. Start each combat with 3 ⟦icon:expose⟧. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `kiln_of_names/fire` | Event choice preview | Bane: Kindled. Start each combat standing on ⟦icon:surface_fire⟧. (2 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `last_expedition/stay` | Event choice preview | Blessing: Quickened Blood. Your first turn in each combat has 1 extra ⟦icon:card_play⟧. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `last_expedition/take` | Event choice preview | Bane: Dread. Start each combat with 3 ⟦icon:expose⟧. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `last_hearth/warm` | Event choice preview | Bane: Deepening Dark. The ⟦icon:umbra⟧ is one stage deeper in each combat. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `mirror_of_skins/shatter` | Event choice preview | Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `mirror_of_skins/shatter` | Event choice preview | Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 fights) | Unteached terms | R6, R25 · Receiving a term. “Normal combat” supplies no eligibility definition for the added enemy. | `NEEDS_WORDING` |
| `name_collector/false` | Event choice preview | Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `name_collector/false` | Event choice preview | Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 fights) | Unteached terms | R6, R25 · Receiving a term. “Normal combat” supplies no eligibility definition for the added enemy. | `NEEDS_WORDING` |
| `petrified_pilgrims/touch` | Event choice preview | Blessing: Stone Vow. Start each combat with 4 ⟦icon:stoneskin⟧. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `quarry_mouth/press` | Event choice preview | Blessing: Stone Vow. Start each combat with 4 ⟦icon:stoneskin⟧. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `sealed_sarcophagus/open` | Event choice preview | Bane: Dread. Start each combat with 3 ⟦icon:expose⟧. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `shrine_last_door/candle` | Event choice preview | Blessing: Ember Ward. Start each combat with 6 ⟦icon:block⟧. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `starving_pilgrim/embers` | Event choice preview | Blessing: Ember Tithe. Enemies drop 50% more Embers. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `starving_pilgrim/rob` | Event choice preview | Bane: Deepening Dark. The ⟦icon:umbra⟧ is one stage deeper in each combat. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `tempest_choir/steal` | Event choice preview | Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `tempest_choir/steal` | Event choice preview | Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 fights) | Unteached terms | R6, R25 · Receiving a term. “Normal combat” supplies no eligibility definition for the added enemy. | `NEEDS_WORDING` |
| `the_sleeper/rob` | Event choice preview | Bane: Dread. Start each combat with 3 ⟦icon:expose⟧. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `tinkers_cart/steal` | Event choice preview | Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `tinkers_cart/steal` | Event choice preview | Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 fights) | Unteached terms | R6, R25 · Receiving a term. “Normal combat” supplies no eligibility definition for the added enemy. | `NEEDS_WORDING` |
| `toll_collector/pay` | Event choice preview | Blessing: Ember Ward. Start each combat with 6 ⟦icon:block⟧. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `toll_collector/take` | Event choice preview | Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `toll_collector/take` | Event choice preview | Bane: Hunted. Each normal combat gets one more enemy, up to 5; if it can't, its enemies get +20% Health. (2 fights) | Unteached terms | R6, R25 · Receiving a term. “Normal combat” supplies no eligibility definition for the added enemy. | `NEEDS_WORDING` |
| `twin_doors/cold` | Event choice preview | Bane: Dread. Start each combat with 3 ⟦icon:expose⟧. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `twin_doors/warm` | Event choice preview | Bane: Kindled. Start each combat standing on ⟦icon:surface_fire⟧. (2 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `weeping_statue/gem` | Event choice preview | Bane: Deepening Dark. The ⟦icon:umbra⟧ is one stage deeper in each combat. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `whispering_well/drink` | Event choice preview | Bane: Dread. Start each combat with 3 ⟦icon:expose⟧. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `your_own_body/search` | Event choice preview | Bane: Dread. Start each combat with 3 ⟦icon:expose⟧. (3 fights) | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `bell_of_the_gale/ring` | Event result | Bane: Hunted (2 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `bell_of_the_gale/ring` | Event result | Blessing: Quickened Blood (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `blind_scribe/longer` | Event result | Bane: Deepening Dark (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `copper_saint/stand` | Event result | Blessing: Quickened Blood (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `drowned_chapel/wade` | Event result | Bane: Leaden Limbs (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `drowned_chapel/wash` | Event result | Bane: Deepening Dark (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `ember_font/quench` | Event result | Bane: Kindled (2 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `ember_shaft/offer` | Event result | Blessing: Ember Tithe (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `ember_usurer/borrow` | Event result | Bane: Tithe of Ash (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `fallen_lantern_bearer/lantern` | Event result | Blessing: Lantern Sight (4 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `glass_lake/bow` | Event result | Blessing: Lantern Sight (4 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `glass_lake/break` | Event result | Bane: Leaden Limbs (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `hanged_knight/cut` | Event result | Bane: Hunted (2 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `hoarfrost_spring/bathe` | Event result | Bane: Leaden Limbs (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `howling_gallery/listen` | Event result | Bane: Dread (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `kiln_of_names/fire` | Event result | Bane: Kindled (2 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `last_expedition/stay` | Event result | Blessing: Quickened Blood (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `last_expedition/take` | Event result | Bane: Dread (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `last_hearth/warm` | Event result | Bane: Deepening Dark (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `mirror_of_skins/shatter` | Event result | Bane: Hunted (2 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `name_collector/false` | Event result | Bane: Hunted (2 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `petrified_pilgrims/touch` | Event result | Blessing: Stone Vow (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `quarry_mouth/press` | Event result | Blessing: Stone Vow (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `sealed_sarcophagus/open` | Event result | Bane: Dread (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `shrine_last_door/candle` | Event result | Blessing: Ember Ward (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `starving_pilgrim/embers` | Event result | Blessing: Ember Tithe (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `starving_pilgrim/rob` | Event result | Bane: Deepening Dark (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `tempest_choir/steal` | Event result | Bane: Hunted (2 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `the_sleeper/rob` | Event result | Bane: Dread (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `tinkers_cart/steal` | Event result | Bane: Hunted (2 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `toll_collector/pay` | Event result | Blessing: Ember Ward (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `toll_collector/take` | Event result | Bane: Hunted (2 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `twin_doors/cold` | Event result | Bane: Dread (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `twin_doors/warm` | Event result | Bane: Kindled (2 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `weeping_statue/gem` | Event result | Bane: Deepening Dark (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `whispering_well/drink` | Event result | Bane: Dread (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `your_own_body/search` | Event result | Bane: Dread (3 fights). | Unteached terms | R25 · Whole fight. The timed effect counts combats. “Fights” changes the unit name. | `NEEDS_WORDING` |
| `rite_of_tailwinds` | Scavenger offer | Gain 1 extra independent Movement each turn. Your Push and Pull Move targets 1 tile farther. | Unteached terms | R25 · Movement. “independent” names an implementation distinction with no player definition. | “Gain 1 Movement each turn.” (`pilgrim_boots`) |
| `slag_mortar/lob_slag` | Enemy intent pop-up | ⟦diagram:cross:hero⟧ On this enemy's next turn, this enemy hits each Marked tile around you and leaves Fire. | Unteached terms | R14, R24 · Adjacency, Area. “Around you” blurs the area shown by the pattern. It can be read as only the adjacent tiles. | `NEEDS_WORDING` |
| `iskaldra/shatterstorm` | Pre-battle Known Moves | Move 1 · Melee 7 · · Range 1, +1 per Crystal Mantle · removes all Crystal Mantle | Unteached terms | R11, R25 · Each/all. The summary groups the layers as an unqualified 'all'. | “Each layer extends Iskaldra's Shatterstorm by 1 tile, and Shatterstorm breaks the remaining layers.” (`combat:crystal_armor`) |
| `slag_mortar/lob_slag` | Pre-battle move pop-up | ⟦diagram:cross:hero⟧ On this enemy's next turn, this enemy hits each Marked tile around you and leaves Fire. | Unteached terms | R14, R24 · Adjacency, Area. “Around you” blurs the area shown by the pattern. It can be read as only the adjacent tiles. | `NEEDS_WORDING` |

### Keyword case errors

| Source ID | Surface | Rendered line | Problem kind | Guide rule and reason | Approved comparison |
| --- | --- | --- | --- | --- | --- |
| `rite_of_tailwinds` | Rite card | Gain 1 extra independent Movement each turn. Your Push and Pull Move targets 1 tile farther. | Keyword case errors | R7, R21 · Move. “Move” is a plain verb in this clause. Push and Pull are the named mechanics. | “Your Air Push and Pull deal 1 more damage and move targets 1 tile farther.” (`tailwind_fletching`) |
| `omen:leaden_limbs` | Status tooltip | Your first turn in each combat has 1 less ⟦icon:move⟧. | Keyword case errors | R7 · Move vs. Movement. The icon represents the Move action, but this rule reduces the Movement resource. | “Gain 1 Movement each turn.” (`pilgrim_boots`) |
| `keyword:illusion` | Grimoire | An enemy that damages a charged Illusion takes damage once per attack. Doppelganger lets ranged attacks come from the Illusion's tile. Mirror Feint places an Illusion adjacent to an enemy. Hall of Mirrors creates an Illusion on each empty tile adjacent to you. Empty Husk swaps you with an Illusion and gives that Illusion your Block as extra Health. Shattered Reflection Bursts one of your Illusions. Swap triggers arrival effects, and Burst triggers Illusion destruction effects. | Keyword case errors | R7 · Swap. This is the Swap action, used with a lowercase inflection. | “to Swap with that illusion” (`glassway_compass`) |
| `magick:rite_of_tailwinds` | Grimoire | Gain 1 extra independent Movement each turn. Your Push and Pull Move targets 1 tile farther. | Keyword case errors | R7, R21 · Move. “Move” is a plain verb in this clause. Push and Pull are the named mechanics. | “Your Air Push and Pull deal 1 more damage and move targets 1 tile farther.” (`tailwind_fletching`) |
| `omen:leaden_limbs` | Grimoire | Your first turn in each combat has 1 less ⟦icon:move⟧. | Keyword case errors | R7 · Move vs. Movement. The icon represents the Move action, but this rule reduces the Movement resource. | “Gain 1 Movement each turn.” (`pilgrim_boots`) |
| `rite_of_tailwinds` | Active Rite chip | Rite: gain 1 extra independent Movement each turn. Your Push and Pull Move targets 1 tile farther. | Keyword case errors | R7, R21 · Move. “Move” is a plain verb in this clause. Push and Pull are the named mechanics. | “Your Air Push and Pull deal 1 more damage and move targets 1 tile farther.” (`tailwind_fletching`) |
| `glassway_compass` | Relic | Your Move and Blink can end on one of your ⟦icon:illusion⟧Illusions to Swap with that illusion, skipping the tiles between. | Keyword case errors | R7 · Illusion. Both nouns name the same Illusion unit, but only the first is a game term. | “Mirror Feint places an Illusion adjacent to an enemy.” (`keyword:illusion`) |
| `drowned_chapel/wade` | Event choice preview | Bane: Leaden Limbs. Your first turn in each combat has 1 less ⟦icon:move⟧. (3 fights) | Keyword case errors | R7 · Move vs. Movement. The icon represents the Move action, but this rule reduces the Movement resource. | “Gain 1 Movement each turn.” (`pilgrim_boots`) |
| `glass_lake/break` | Event choice preview | Bane: Leaden Limbs. Your first turn in each combat has 1 less ⟦icon:move⟧. (3 fights) | Keyword case errors | R7 · Move vs. Movement. The icon represents the Move action, but this rule reduces the Movement resource. | “Gain 1 Movement each turn.” (`pilgrim_boots`) |
| `hoarfrost_spring/bathe` | Event choice preview | Bane: Leaden Limbs. Your first turn in each combat has 1 less ⟦icon:move⟧. (3 fights) | Keyword case errors | R7 · Move vs. Movement. The icon represents the Move action, but this rule reduces the Movement resource. | “Gain 1 Movement each turn.” (`pilgrim_boots`) |
| `rite_of_tailwinds` | Scavenger offer | Gain 1 extra independent Movement each turn. Your Push and Pull Move targets 1 tile farther. | Keyword case errors | R7, R21 · Move. “Move” is a plain verb in this clause. Push and Pull are the named mechanics. | “Your Air Push and Pull deal 1 more damage and move targets 1 tile farther.” (`tailwind_fletching`) |

### Template drift

| Source ID | Surface | Rendered line | Problem kind | Guide rule and reason | Approved comparison |
| --- | --- | --- | --- | --- | --- |
| `cyclone_seal` | Card face | ⟦icon:exhaust⟧Exhaust. ⟦icon:pull⟧Pull 3 each enemy in ⟦diagram:diamond3⟧ toward the tile, then ⟦icon:ranged⟧9 in ⟦diagram:neighbors⟧. | Template drift | R15 · Push/Pull origin. The face puts the distance before the target. The same card's pop-up uses the target-first order. | “Pull each enemy within 3 tiles of the tile 3 tiles toward that tile.” (`cyclone_seal/pull`) |
| `dust_devil` | Card face | ⟦icon:push⟧Push 2 each enemy in ⟦diagram:neighbors⟧ away from the tile. On ⟦icon:surface_rubble⟧Rubble: also ⟦icon:burst⟧Burst 8 that ⟦icon:surface_rubble⟧Rubble before the Push. | Template drift | R15 · Push/Pull origin. The face puts the distance before the target. The same card's pop-up uses the target-first order. | “Push each enemy within 1 tile of the tile 2 tiles away from that tile.” (`dust_devil/push`) |
| `rite_of_tailwinds` | Rite card | Gain 1 extra independent Movement each turn. Your Push and Pull Move targets 1 tile farther. | Template drift | R25 · Movement. The base grant matches Pilgrim Boots’ per-turn Movement grant. | “Gain 1 Movement each turn.” (`pilgrim_boots`) |
| `keyword:chain` | Grimoire | Each enemy is hit at most once by Chain. Lightning cards also hit through connected Electrified tiles. | Template drift | R25 · Ground. This shorthand repeats the Electrified effect without naming the originating hit or the visible target set. | “A Lightning card's hit on an Electrified tile also hits each visible enemy on connected Electrified tiles.” (`keyword:surface_electrified`) |
| `keyword:time` | Grimoire | Each of your first 2 unused Card Plays adds 5 Time. | Template drift | R16 · Next turn. The short Wait restatement omits which turn the extra Time affects. | “Each of your first 2 unused Card Plays adds 5 Time to your next turn.” (`wait`) |
| `magick:cyclone_seal` | Grimoire | ⟦icon:exhaust⟧Exhaust. ⟦icon:pull⟧Pull 3 each enemy in ⟦diagram:diamond3⟧ toward the tile, then ⟦icon:ranged⟧9 in ⟦diagram:neighbors⟧. | Template drift | R15 · Push/Pull origin. The face puts the distance before the target. The same card's pop-up uses the target-first order. | “Pull each enemy within 3 tiles of the tile 3 tiles toward that tile.” (`cyclone_seal/pull`) |
| `magick:dust_devil` | Grimoire | ⟦icon:push⟧Push 2 each enemy in ⟦diagram:neighbors⟧ away from the tile. On ⟦icon:surface_rubble⟧Rubble: also ⟦icon:burst⟧Burst 8 that ⟦icon:surface_rubble⟧Rubble before the Push. | Template drift | R15 · Push/Pull origin. The face puts the distance before the target. The same card's pop-up uses the target-first order. | “Push each enemy within 1 tile of the tile 2 tiles away from that tile.” (`dust_devil/push`) |
| `magick:rite_of_tailwinds` | Grimoire | Gain 1 extra independent Movement each turn. Your Push and Pull Move targets 1 tile farther. | Template drift | R25 · Movement. The base grant matches Pilgrim Boots’ per-turn Movement grant. | “Gain 1 Movement each turn.” (`pilgrim_boots`) |
| `rite_of_hoarfrost` | Active Rite chip | Rite: Exhaust. Lasts for the rest of this combat. | Template drift | R16 · Whole fight. The badge restates the universal Rite rule in a different construction. | “This card's effect lasts for the rest of combat, and this card Exhausts.” (`rite`) |
| `rite_of_noon` | Active Rite chip | Rite: Exhaust. Lasts for the rest of this combat. | Template drift | R16 · Whole fight. The badge restates the universal Rite rule in a different construction. | “This card's effect lasts for the rest of combat, and this card Exhausts.” (`rite`) |
| `rite_of_tailwinds` | Active Rite chip | Rite: Exhaust. Lasts for the rest of this combat. | Template drift | R16 · Whole fight. The badge restates the universal Rite rule in a different construction. | “This card's effect lasts for the rest of combat, and this card Exhausts.” (`rite`) |
| `rite_of_tailwinds` | Active Rite chip | Rite: gain 1 extra independent Movement each turn. Your Push and Pull Move targets 1 tile farther. | Template drift | R25 · Movement. The base grant matches Pilgrim Boots’ per-turn Movement grant. | “Gain 1 Movement each turn.” (`pilgrim_boots`) |
| `rite_of_the_mountain` | Active Rite chip | Rite: Exhaust. Lasts for the rest of this combat. | Template drift | R16 · Whole fight. The badge restates the universal Rite rule in a different construction. | “This card's effect lasts for the rest of combat, and this card Exhausts.” (`rite`) |
| `rite_of_the_pyre` | Active Rite chip | Rite: Exhaust. Lasts for the rest of this combat. | Template drift | R16 · Whole fight. The badge restates the universal Rite rule in a different construction. | “This card's effect lasts for the rest of combat, and this card Exhausts.” (`rite`) |
| `rite_of_the_storm` | Active Rite chip | Rite: Exhaust. Lasts for the rest of this combat. | Template drift | R16 · Whole fight. The badge restates the universal Rite rule in a different construction. | “This card's effect lasts for the rest of combat, and this card Exhausts.” (`rite`) |
| `salamander_heart` | Active Rite chip | Rite: Exhaust. Lasts for the rest of this combat. | Template drift | R16 · Whole fight. The badge restates the universal Rite rule in a different construction. | “This card's effect lasts for the rest of combat, and this card Exhausts.” (`rite`) |
| `tempest_form` | Active Rite chip | Rite: Exhaust. Lasts for the rest of this combat. | Template drift | R16 · Whole fight. The badge restates the universal Rite rule in a different construction. | “This card's effect lasts for the rest of combat, and this card Exhausts.” (`rite`) |
| `thorn_crown_pact` | Active Rite chip | Rite: Exhaust. Lasts for the rest of this combat. | Template drift | R16 · Whole fight. The badge restates the universal Rite rule in a different construction. | “This card's effect lasts for the rest of combat, and this card Exhausts.” (`rite`) |
| `worldspine` | Active Rite chip | Rite: Exhaust. Lasts for the rest of this combat. | Template drift | R16 · Whole fight. The badge restates the universal Rite rule in a different construction. | “This card's effect lasts for the rest of combat, and this card Exhausts.” (`rite`) |
| `cyclone_seal` | Scavenger offer | ⟦icon:exhaust⟧Exhaust. ⟦icon:pull⟧Pull 3 each enemy in ⟦diagram:diamond3⟧ toward the tile, then ⟦icon:ranged⟧9 in ⟦diagram:neighbors⟧. | Template drift | R15 · Push/Pull origin. The face puts the distance before the target. The same card's pop-up uses the target-first order. | “Pull each enemy within 3 tiles of the tile 3 tiles toward that tile.” (`cyclone_seal/pull`) |
| `dust_devil` | Scavenger offer | ⟦icon:push⟧Push 2 each enemy in ⟦diagram:neighbors⟧ away from the tile. On ⟦icon:surface_rubble⟧Rubble: also ⟦icon:burst⟧Burst 8 that ⟦icon:surface_rubble⟧Rubble before the Push. | Template drift | R15 · Push/Pull origin. The face puts the distance before the target. The same card's pop-up uses the target-first order. | “Push each enemy within 1 tile of the tile 2 tiles away from that tile.” (`dust_devil/push`) |
| `rite_of_tailwinds` | Scavenger offer | Gain 1 extra independent Movement each turn. Your Push and Pull Move targets 1 tile farther. | Template drift | R25 · Movement. The base grant matches Pilgrim Boots’ per-turn Movement grant. | “Gain 1 Movement each turn.” (`pilgrim_boots`) |
| `graftwright/intro` | Graftwright offer | Lay down two pieces of the same kind. I'll unpick one to stitch a card into the other, replacing a card you choose. The offering won't survive my needle. | Template drift | R21, R25 · Removing things. The intro describes destruction of the donor as a metaphor. The bench states the same consequence directly. | “WILL BE DESTROYED” (`graftwright/armor`) |

## Considered and cleared

- `push` · “Move the target X tiles” · Sentence-initial plain verb and the guide’s explicit Push/Pull origin.
- `element_air` · “Air cards Push, Pull and move units.” · Definition-template example distinguishes named actions from ordinary motion.
- `movement` · “Tiles you can walk each turn for free.” · The resource has its own glossary entry.
- `pilgrim_boots` · “Moving without attacking” · Ordinary verb for movement in the condition.
- `tailwind_fletching` · “and move targets 1 tile farther.” · Ordinary verb after the named actions.
- `beaconrunner_spurs` · “during a Move refunds 1 Movement” · Action and resource each have a distinct meaning.
- `element_lightning` · “spread through Electrified tiles” · Plain-language propagation with the named ground.
- `keyword:chain` · “Electrified tiles as relays” · The definition teaches the base relay metaphor.
- `keyword:retaliate` · “Retaliate triggers once per enemy attack.” · “Triggers” is a verb here.
- `keyword:move` · “Ground and traps trigger on entry.” · “Trigger” is a verb here.
- `iskaldra/half_health` · “after every second Iskaldra turn” · Timed frequency rather than an affected set.
- `tinkers_cart/body` · “TAKE ONE, LEAVE ONE” · The sign describes the trade in ordinary English.
- `graftwright/armor` · “Leather Roll” · Equipment name rather than an RNG term.
- `keyword:health` · “Terrain breaks at 0 Health.” · Plain verb and named resource.
- `keyword:immobilize` · “can't Move, Blink or Swap” · Names the three disabled actions.
- `keyword:draw` · “cards you will draw” · Ordinary verb in an explanation of the printed Draw chip.
- `combat:outcrops` · “blocks movement and line of sight” · Ordinary movement rather than the player's budget.
- `keyword:stagger` · “takes up to 6 Stagger per turn” · The limit uses a named term and an ordinary timing phrase.
- `keyword:blink` · “Move to a visible open tile” · Sentence-initial ordinary verb in the approved definition.
- `thunder_relay` · “can swap the first and last enemies” · Ordinary exchange of two enemies rather than the player’s Swap action.
- `smelling_salts` · “Move 2.” · Text-only item row keeps the named action capitalized.
- `combat:umbra` · “within its range” · Ordinary noun for Light’s extent rather than the Range stat.
- `glassway_compass` · “Move and Blink can end” · Names two distinct eligible actions and preserves a real choice.
- `combat:area_force` · “The source is you or the tile the card names.” · R15 explicitly teaches this use of “source.”

## Why the lint passed

The lint scans configured fields in the data and checks fixed banned-word lists, retired tokens and a small set of sentence patterns. Those lists omit “independent,” and the lint has no contextual rule for distinguishing the plain verb “move” from the Move keyword. The linter also does not compare equivalent rules across cards and relics.

## Collection scope

- Cards use the production widget's sentence plan or resolved icon-row controls. The card hover builder supplies keyword panels. Rite activation uses the live chip formatter. Gear text comes from granted-card previews and the board-pickup rule.
- The export walks the catalogs for cards, items, gear, live relics and visible skills. The Scavenger uses the full eligible offer pools. Graftwright cards come from eligible same-slot donor and recipient gear. Its bench labels come from a pair per equipment slot.
- Event choice and receipt wording uses the game view and event resolver with the existing ordinary and well-stocked fixtures. Creature and enemy moves use the Grimoire and battle presentation builders at base or representative depth-one values. The census samples state-dependent wording. Alternate random reward identities, saved legacy states, transient HUD forecasts, card modifiers and every possible board position or numeric value are outside the captured fixture matrix.
- Flavor-only event prose and the opening creature-lore paragraph are outside the review. The census retains rule-bearing excerpts from event and creature prose.
- The title-screen Grimoire fallback in this checkout assigns a missing `definition_resolver` property. The audit uses the in-run card preview builder for book pages. Title-screen layout proof is outside this report-only unit.
