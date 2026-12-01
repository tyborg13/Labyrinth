# pol-90 implementation and proof

The worktree is based on release `c2e7774fc`. The six issues reproduced on that revision. The port is uncommitted. [Round 1](#round-1) supersedes the kit dimensions, typography floor and Meteorfall assertion status below.

## Ported hunks and acceptance

| Fix | Files and source | Result |
| --- | --- | --- |
| 1. Live hover amounts | `scripts/combat_board_view.gd` Light marker and light-expose intent row, `scripts/battlefield_rule_hud.gd`, `scripts/pass_forecast_focus_tooltip.gd`, `scripts/glossary.gd`, and the one boss-status tooltip line in `scripts/run_scene.gd`. Source `83898a20d`. | Placed Light reads its radius. Frostbite and Lightning Storm read their damage dials, forecast status gains read their amounts, the boss row reads its current status, and the two intent glyphs show the covering Light and forecast Expose separately. Static Soles, Eclipse Mantle, Waxen Effigy and Vaulting Sigil fill the authored Vision, Illusion and Stagger amounts in both relic tooltip paths. Definitions with no source or with conflicting amounts retain X, including overlapping Lights of different sizes and Breaking Wheel. |
| 2. Meteorfall | `scripts/board_tile_tooltip.gd` and the grouped badge hunk in `scripts/combat_board_view.gd`. Source `83898a20d`. | Both paths share the formatter. The probe checks 8 with Fire and the standing sentence, 5 with Ice, 5 without ground, and damage to both the hero and an enemy when the mark resolves. |
| 3. Dragon area marks | `scripts/boss_area_marks.gd`. Source `83898a20d`. | The tile detail and the grouped Faultline badge use `You are standing in the area.` |
| 4. Event detail wrapping | `scripts/event_view_choice.gd` and `scripts/event_view_text.gd`. Source `26bbfaaf6`. | The Twin Doors Kindled detail keeps `(2 fights)` together over the same two lines. The original inline icon, tone, typography and available space are preserved. |
| 5. Empty Chronicle columns | Only `_build_items` in `scripts/chronicle_panel.gd`. Source `83898a20d`. | Empty Gear and Relics show the specified left-aligned 17 px `Palette.TEXT_3` labels. The populated record still renders both kinds of item. |
| 6. YOUR KIT | `scripts/pre_battle_view.gd`, `scripts/pre_battle_controls.gd`, `scripts/ui_card_strip.gd`. Sources `83898a20d` for the shared strip count slot, `f84a89e3a` for the per-row fitting, and `c72e2f911` for the aligned columns and lineup. | The columns are 225 px and the section is 458 px. Both the row and Health bar end at x=1495. The 15 px count slot has 6 px reserved beside it. Individual names fit from 15 px down to 12 px with no ellipsis. Enemy width moves from 633 to 579 px. The Noctyrax row reads Ranged, Last Eclipse and +3, with Summon counted in +3. |
| Proof tools | `tools/pol90/`. The combat fixtures and replay come from pol-86 and pol-89, the event wrapping witness comes from pol-87, and the kit and PNG pairing come from pol-89. | The probe runs the release and branch comparisons headlessly. The capture launcher checks seven real-renderer stills at their draw boundary. |

The production diff is confined to the owned files and hunks. Release's fel-49 notice box and the surrounding board changes retain their release implementation. The probe compares mouse and controller tile snapshots for Light and unoccupied Meteorfall. It compares the grouped boss and Meteorfall badge copy with the controller tile detail. The existing live and route tests also exercise idle controller detail and hover. The kit uses the existing strip control, focus handlers and scroll names. New typed arrays are explicitly typed or use a typed return value.

## Release differences

- The glossary's release-only prose-name helper, the Chronicle's release D-pad behavior, and the pre-battle release focus-repeat regions were kept. The three combat-board hunks applied around the release board layers and intent rendering.
- The final pol-89 source measures 231 px per column with its extra 6 px count padding. Porting that literally measured a 66 px enemy reduction on this release. The brief specifies 54 px, and the pol-89 report gives 225 px. This port uses the 225 px columns and reserves the 6 px gap inside each column. The longest name therefore fits at 13 px here. At 225 px, the release lineup's Noctyrax trait row has 289 px and the three visible traits plus the overflow label need 288 px. The port gives that row the 6 px smaller fitting budget from pol-89's half-width cell for the specified Noctyrax and two Acolytes lineup. This keeps Summon in +3 while preserving the 54 px enemy reduction.
- Literal pixel parity with the older pol-89 lineup is unavailable. Release changed the Noctyrax sprite in `1c4214d16` and the art scale from 1.86 to 2.93 in `094924bbb`. The current release art is used in both capture builds.
- The capture's production map route waits for the release section-map intro from `9a85ff50d` to unlock, then activates the same destination through the live map. The historical pol-84 screenshot and `zoom1.png` referenced by the pol-86 brief were absent at their recorded paths.

## Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/pol-90 && \
  bash tools/pol90/capture.sh ../release /private/tmp/labyrinth_codex/pol90-native
```

The script requires release at `c2e7774fc`, sets `LABYRINTH_CEL_LOOK=all`, and uses `tools/visual_probe_runner.py` with the native macOS display at 1920×1080 and 100% UI scale. It checks that each still shows its intended live state, compares the seeded fight and lineup witnesses, and saves `<state>_pair.png` and `<state>_crop_2x.png` for all seven states with release on the left. Raw stills go in `release/` and `branch/` under the supplied directory. Native frames and pixel inspection are pending.

## Headless results

The baseline below ran before the production edits in this worktree and was verified again with the finished probe against the clean release checkout. The stored release observations match that rerun byte for byte.

```text
POL90 1 release="Light reveals within X tiles for the rest of combat and gives enemies starting in Light Expose 2. | On each Frostbite beat, each unit on Ice takes X damage. | On each Lightning Storm beat, each unit on an Electrified tile takes X damage. | The next hit that damages an Exposed unit deals X more damage. | Delay the target's next turn by X Time. | The next hit that damages an Exposed unit deals X more damage. | Light reveals within X tiles for the rest of combat and gives enemies starting in Light Expose 2. | Light reveals within 2 tiles for the rest of combat and gives enemies starting in Light Expose 2. | static_soles: For X turns, each hidden enemy is visible to you. | eclipse_mantle: A decoy with X Health that enemies target when at least as close as you. | waxen_effigy: A decoy with X Health that enemies target when at least as close as you. | vaulting_sigil: Delay the target's next turn by X Time." REPRODUCES
POL90 2 release="At the start of your next turn this tile takes 8 damage and becomes Fire. You are standing on it. | badge: At the start of your next turn this tile takes 8 damage and becomes Fire. You are standing on it." REPRODUCES
POL90 3 release="You are standing on it." REPRODUCES
POL90 4 release="Bane: Kindled. Start each combat standing on  . (2 | fights)" REPRODUCES
POL90 5 release="GEAR | RELICS" REPRODUCES
POL90 6 release="190px columns, kit=404px, name=109px, count=15px, gap=0px, rows right=1479, Health right=1495, enemy width=633, Noctyrax tags=+2 / Ranged / Last Eclipse / Summon" REPRODUCES
```

Each of the six release comparison lines ended in `FAIL`. Its aggregate `POL90 PASS cases=6` means the probe observed all six expected baseline failures.

```text
POL90 1 release="Light reveals within X tiles for the rest of combat and gives enemies starting in Light Expose 2. | On each Frostbite beat, each unit on Ice takes X damage. | On each Lightning Storm beat, each unit on an Electrified tile takes X damage. | The next hit that damages an Exposed unit deals X more damage. | Delay the target's next turn by X Time. | The next hit that damages an Exposed unit deals X more damage. | Light reveals within X tiles for the rest of combat and gives enemies starting in Light Expose 2. | Light reveals within 2 tiles for the rest of combat and gives enemies starting in Light Expose 2. | static_soles: For X turns, each hidden enemy is visible to you. | eclipse_mantle: A decoy with X Health that enemies target when at least as close as you. | waxen_effigy: A decoy with X Health that enemies target when at least as close as you. | vaulting_sigil: Delay the target's next turn by X Time." branch="Light reveals within 1 tile for the rest of combat and gives enemies starting in Light Expose 2. | On each Frostbite beat, each unit on Ice takes 4 damage. | On each Lightning Storm beat, each unit on an Electrified tile takes 4 damage. | The next hit that damages an Exposed unit deals 3 more damage. | Delay the target's next turn by 6 Time. | The next hit that damages an Exposed unit deals 4 more damage. | Light reveals within 4 tiles for the rest of combat and gives enemies starting in Light Expose 2. | The next hit that damages an Exposed unit deals 2 more damage. | static_soles: For 2 turns, each hidden enemy is visible to you. | eclipse_mantle: A decoy with 2 Health that enemies target when at least as close as you. | waxen_effigy: A decoy with 2 Health that enemies target when at least as close as you. | vaulting_sigil: Delay the target's next turn by 2 Time." PASS
POL90 2 release="At the start of your next turn this tile takes 8 damage and becomes Fire. You are standing on it. | badge: At the start of your next turn this tile takes 8 damage and becomes Fire. You are standing on it." branch="At the start of your next turn, deal 8 damage on each Marked tile, then leave Fire. You are standing on a Marked tile. | badge: At the start of your next turn, deal 8 damage on each Marked tile, then leave Fire. You are standing on a Marked tile." PASS
POL90 3 release="You are standing on it." branch="You are standing in the area." PASS
POL90 4 release="Bane: Kindled. Start each combat standing on  . (2 | fights)" branch="Bane: Kindled. Start each combat standing on  . | (2 fights)" PASS
POL90 5 release="GEAR | RELICS" branch="GEAR No gear this time. | RELICS No relics this time." PASS
POL90 LINEUP enemies=3 overlap=0 clipped=0 tag_width=289.0 needed=201.0 tags="+3 / Ranged / Last Eclipse"
POL90 6 release="190px columns, kit=404px, name=109px, count=15px, gap=0px, rows right=1479, Health right=1495, enemy width=633, Noctyrax tags=+2 / Ranged / Last Eclipse / Summon" branch="225px columns, kit=458px, name=138px, count=15px, gap=6px, rows right=1495, Health right=1495, enemy width=579, Noctyrax tags=+3 / Ranged / Last Eclipse" PASS
POL90 KIT longest=Shattered Reflection size=13 ellipsized=[] PASS
POL90 PASS cases=6
```

Release and branch each printed `POL90 CAPTURE PASS states=7`. The fight and lineup witnesses matched byte for byte. The headless routes wrote `crops.json`, `fight-states.json` and `lineup-witness.json` in each side of `/private/tmp/labyrinth_codex/pol90-proof/native-dry/`. The logs are in `/private/tmp/labyrinth_codex/pol90-proof/`.

## Focused tests

| Check | Exact result |
| --- | --- |
| Glossary | `GLOSSARY TEST RESULT: PASS (6166 checks, 0 failures)` |
| Tile tooltip live | `BOARD TILE TOOLTIP LIVE: PASS (held mouse, idle controller, occupied tile, all mutation domains)` |
| Tile tooltip routes | `BOARD TILE TOOLTIP ROUTES: PASS (12 capture states; real X input; native popup layout; headless, no pixels)` |
| Tile tooltip | Branch `BOARD TILE TOOLTIPS: FAIL checks=233 failures=1`. Release `BOARD TILE TOOLTIPS: PASS checks=233 failures=0`. |
| Petrify tooltip | `STAGGER BADGE/TURN-ORDER TEST RESULT: PASS` |
| Short card tooltips | `SHORT CARD TOOLTIPS TEST RESULT: PASS (704 checks, 0 failures)` |
| Chronicle | `CHRONICLE TEST RESULT: PASS` |
| Event view | `Event view suite: 0 failures` |
| Pre-battle semantics | `PRE-BATTLE SEMANTICS TEST: PASS`, `TEST RESULT: PASS` |
| Pre-battle view | `PRE-BATTLE VIEW TEST: PASS`, `TEST RESULT: PASS` |
| Battlefield rule views | `EL04 RULE VIEWS RESULT: PASS (0 failures)` |
| Pass forecast | `ENC04 FORECAST TEST: PASS (128 configurations; 1554 checks; 0 failures)` |
| UI identity lint | `Ran 25 tests in 4.557s`, `OK` |
| Rules text lint | `PASS: Rules text lint (16 existing hits)`, `Ran 3 tests in 0.045s`, `OK` |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 26.229s`, `OK` |
| Composition smoke | `POL90 COMPOSE PASS pairs=7 path=/private/tmp/labyrinth_codex/pol90-proof/compose-smoke`, `POL90 COMPOSE DIMENSIONS PASS pairs=3840x1080 crops=180x90`. It used two flat-colour scratch PNG inputs and tests file composition and dimensions only. |

The tile test's `Marked tile has its own panel` assertion still expects `5 damage and becomes Fire.` in `tests/board_tile_tooltip_test.gd:166`. The brief changes that sentence and restricts this port to the owned hunks, so the assertion remains for the owner to update. The probe verifies the replacement in both paths. The Python runner could not update its optional timing cache in the read-only Git directory. The pre-battle view test also printed a Godot resource warning at exit with its assertions passing.

## Chosen defaults

- Reused the pol-86 focused fixture values for the combat audit, including Light 1 and 4, damage 4 for both rule plaques, forecast Expose 3 and Stagger 6, boss Expose 4, and 5 for the alternate Meteorfall cases.
- Reused the Tharokh turn-9 checkpoint, the Pilgrim Boots replay and the seed 16 Meteorfall reward route. The event mounts the production Twin Doors view from the event suite's fixture, and Chronicle uses its seeded record with Gear and Relics emptied. The kit lists the 16 widest names with three copies of the widest. The Noctyrax fight uses the same deck, seed 16 at Depth 24, and the production two-Acolyte roster.
- Reused the Fastest capture setting, 12-second transition wait, original route input budgets, 300-second CLI timeout, 12 px crop margin, event crop rectangle and 2× nearest-neighbour enlargement. Headless capture writes witnesses and crop rectangles.
- No `TODO_DESIGN` placeholders.

## Commands run

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/pol-90
proof=/private/tmp/labyrinth_codex/pol90-proof
LABYRINTH_POL90_BASELINE="$proof/observed-release.json" \
  python3 tools/godot_task_runner.py --task-id pol-90 --stream -- godot --headless \
  --path ../release --script "$PWD/tools/pol90/probe.gd" -- --release
cmp tools/pol90/release_observations.json "$proof/observed-release.json"
python3 tools/godot_task_runner.py --task-id pol-90 --stream -- godot --headless --path . --script tools/pol90/probe.gd
bash tools/pol90/capture.sh --dry-run ../release "$proof/native-dry"
for check in glossary_test board_tile_tooltip_test board_tile_tooltip_live_test board_tile_tooltip_route_test petrify_tooltip_test short_card_tooltips_test chronicle_test event_view_test pre_battle_semantics_test pre_battle_view_test el04_rule_views_test enc04_forecast_test; do
  python3 tools/godot_task_runner.py --task-id pol-90 --stream -- godot --headless --path . --script "tests/$check.gd"
done
python3 tools/godot_task_runner.py --task-id pol-90 --stream -- godot --headless --path ../release --script tests/board_tile_tooltip_test.gd
python3 tools/godot_task_runner.py --task-id pol-90 --stream -- godot --headless --path . --check-only --script scripts/pre_battle_view.gd
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
python3 tools/run_python_suite.py --shards 4 --output-dir "$proof/python-default"
python3 tools/godot_task_runner.py --task-id pol-90 --stream -- godot --headless --path . --script tools/pol90/compose.gd -- "$proof/compose-smoke"
bash -n tools/pol90/capture.sh
python3 -m json.tool tools/pol90/capture_contract.json
python3 -m json.tool tools/pol90/release_observations.json
git -c core.fsmonitor=false diff --check -- scripts tools/pol90
```

## Round 1

At 1920×1080 and 100% UI scale the kit uses two 231 px columns and an 8 px gutter, for a 470 px section. The 6 px count gap leaves 144 px for the name beside the shared 15 px count slot. Each name takes the largest fitting size from 15 to 14 px. The probe measured all 309 card names and rendered the 16 widest. Every name fits at 14 px or larger and Shattered Reflection renders at 14 px. The kit rows and Health bar still end at x=1495.

The enemy side measures 567 px, down from 633 px on release. The standard trait layout now puts Summon inside Noctyrax’s `+3` at the new width, so Round 0's Noctyrax-specific width reserve was removed. The probe checks the widest generated five-foe regular and Warband lineups by registered sprite width and column ratio. It also checks a generated room for each of the six Guardians and every dragon with its escorts. Storm Cantor and Last Lamplighter tie for the widest Guardian trait row, at 226 px before overflow. Vyraketh has the widest dragon row, at 308 px. All 14 production lineups passed the headless bounds checks.

Round 1 changes the kit sizing in `scripts/pre_battle_view.gd`, removes the extra trait-width reserve from `scripts/pre_battle_controls.gd`, updates the single Meteorfall assertion in `tests/board_tile_tooltip_test.gd`, and extends proof in `tools/pol90/kit_probe.gd`, `lineup_cases.gd`, and `lineup_probe.gd`.

### Meteorfall assertion

The fixture uses a 5-damage Marked tile that leaves Fire. The assertion now checks the full new sentence with that fixture's damage while preserving the other assertions.

| Run | Exact result |
| --- | --- |
| Before | `BOARD TILE TOOLTIPS: FAIL checks=233 failures=1` |
| After | `BOARD TILE TOOLTIPS: PASS checks=233 failures=0` |

### Branch probe

The release run still reproduces all six original issues. Its observations match `release_observations.json`. Both logs are in `/private/tmp/labyrinth_codex/pol90-round1/`.

```text
POL90 1 release="Light reveals within X tiles for the rest of combat and gives enemies starting in Light Expose 2. | On each Frostbite beat, each unit on Ice takes X damage. | On each Lightning Storm beat, each unit on an Electrified tile takes X damage. | The next hit that damages an Exposed unit deals X more damage. | Delay the target's next turn by X Time. | The next hit that damages an Exposed unit deals X more damage. | Light reveals within X tiles for the rest of combat and gives enemies starting in Light Expose 2. | Light reveals within 2 tiles for the rest of combat and gives enemies starting in Light Expose 2. | static_soles: For X turns, each hidden enemy is visible to you. | eclipse_mantle: A decoy with X Health that enemies target when at least as close as you. | waxen_effigy: A decoy with X Health that enemies target when at least as close as you. | vaulting_sigil: Delay the target's next turn by X Time." branch="Light reveals within 1 tile for the rest of combat and gives enemies starting in Light Expose 2. | On each Frostbite beat, each unit on Ice takes 4 damage. | On each Lightning Storm beat, each unit on an Electrified tile takes 4 damage. | The next hit that damages an Exposed unit deals 3 more damage. | Delay the target's next turn by 6 Time. | The next hit that damages an Exposed unit deals 4 more damage. | Light reveals within 4 tiles for the rest of combat and gives enemies starting in Light Expose 2. | The next hit that damages an Exposed unit deals 2 more damage. | static_soles: For 2 turns, each hidden enemy is visible to you. | eclipse_mantle: A decoy with 2 Health that enemies target when at least as close as you. | waxen_effigy: A decoy with 2 Health that enemies target when at least as close as you. | vaulting_sigil: Delay the target's next turn by 2 Time." PASS
POL90 2 release="At the start of your next turn this tile takes 8 damage and becomes Fire. You are standing on it. | badge: At the start of your next turn this tile takes 8 damage and becomes Fire. You are standing on it." branch="At the start of your next turn, deal 8 damage on each Marked tile, then leave Fire. You are standing on a Marked tile. | badge: At the start of your next turn, deal 8 damage on each Marked tile, then leave Fire. You are standing on a Marked tile." PASS
POL90 3 release="You are standing on it." branch="You are standing in the area." PASS
POL90 4 release="Bane: Kindled. Start each combat standing on  . (2 | fights)" branch="Bane: Kindled. Start each combat standing on  . | (2 fights)" PASS
POL90 5 release="GEAR | RELICS" branch="GEAR No gear this time. | RELICS No relics this time." PASS
POL90 KIT CENSUS names=309 rendered=16 over_width=0
POL90 LINEUP case=noctyrax enemies=3 overlap=0 clipped=0 tags="+3 / Ranged / Last Eclipse"
POL90 LINEUP case=five_foes enemies=5 overlap=0 clipped=0 tags="+3 / Ranged / Pierce"
POL90 LINEUP ROSTER case=five_foes seed=8 enemies=["gale_herald","roc_fledgling","warden","harrier","crawler"] trait_owner=harrier width=240.0
POL90 LINEUP case=five_foes_warband enemies=5 overlap=0 clipped=0 tags="+2 / Pull / Ranged"
POL90 LINEUP ROSTER case=five_foes_warband seed=83 enemies=["gale_herald","chainbound_gaoler","gust_shrike","gust_shrike","roc_fledgling"] trait_owner=chainbound_gaoler width=211.0
POL90 LINEUP case=guardian_gallows_roc enemies=3 overlap=0 clipped=0 tags="Ranged / Melee"
POL90 LINEUP ROSTER case=guardian_gallows_roc seed=16 enemies=["gallows_roc","roc_fledgling","roc_fledgling"] trait_owner=gallows_roc width=138.0
POL90 LINEUP case=guardian_rimejaw enemies=3 overlap=0 clipped=0 tags="Ranged"
POL90 LINEUP ROSTER case=guardian_rimejaw seed=16 enemies=["rimejaw","rime_whelp","rime_spitter"] trait_owner=rime_spitter width=72.0
POL90 LINEUP case=guardian_storm_cantor enemies=3 overlap=0 clipped=0 tags="+1 / Ranged / Melee"
POL90 LINEUP ROSTER case=guardian_storm_cantor seed=16 enemies=["storm_cantor","lightning_wisp","bell_tender"] trait_owner=storm_cantor width=226.0
POL90 LINEUP case=guardian_craghide enemies=3 overlap=0 clipped=0 tags="Groundsplit / Melee"
POL90 LINEUP ROSTER case=guardian_craghide seed=16 enemies=["craghide","stoneback_mite","stoneback_mite"] trait_owner=craghide width=169.0
POL90 LINEUP case=guardian_ashen_reaver enemies=3 overlap=0 clipped=0 tags="Ranged / Melee"
POL90 LINEUP ROSTER case=guardian_ashen_reaver seed=16 enemies=["ashen_reaver","ash_hound","ash_hound"] trait_owner=ashen_reaver width=138.0
POL90 LINEUP case=guardian_last_lamplighter enemies=2 overlap=0 clipped=0 tags="Summon / Ranged / Melee"
POL90 LINEUP ROSTER case=guardian_last_lamplighter seed=16 enemies=["last_lamplighter","wick_shade"] trait_owner=last_lamplighter width=226.0
POL90 LINEUP case=dragon_vaeloryx enemies=2 overlap=0 clipped=0 tags="+1 / Ranged / Melee / Hollow Gale"
POL90 LINEUP ROSTER case=dragon_vaeloryx seed=16 enemies=["vaeloryx","gust_shrike"] trait_owner=vaeloryx width=267.0
POL90 LINEUP case=dragon_iskaldra enemies=3 overlap=0 clipped=0 tags="Crystal Mantle / Ranged / Melee"
POL90 LINEUP ROSTER case=dragon_iskaldra seed=16 enemies=["iskaldra","rime_spitter","rime_spitter"] trait_owner=iskaldra width=265.0
POL90 LINEUP case=dragon_zekarion enemies=3 overlap=0 clipped=0 tags="+1 / Lightning Strikes / Ranged"
POL90 LINEUP ROSTER case=dragon_zekarion seed=16 enemies=["zekarion","lightning_wisp","lightning_wisp"] trait_owner=zekarion width=307.0
POL90 LINEUP case=dragon_tharokh enemies=3 overlap=0 clipped=0 tags="Ranged / Melee / Burst"
POL90 LINEUP ROSTER case=dragon_tharokh seed=16 enemies=["tharokh","burrow_grub","burrow_grub"] trait_owner=tharokh width=202.0
POL90 LINEUP case=dragon_vyraketh enemies=2 overlap=0 clipped=0 tags="+1 / Cinder Marks / Ranged / Crownfire"
POL90 LINEUP ROSTER case=dragon_vyraketh seed=16 enemies=["vyraketh","cinder_droplet"] trait_owner=vyraketh width=308.0
POL90 LONGEST_TRAITS group=guardian case=guardian_storm_cantor width=226.0 tags="+1 / Ranged / Melee"
POL90 LONGEST_TRAITS group=dragon case=dragon_vyraketh width=308.0 tags="+1 / Cinder Marks / Ranged / Crownfire"
POL90 6 release="190px columns, kit=404px, name=109px, count=15px, gap=0px, rows right=1479, Health right=1495, enemy width=633, Noctyrax tags=+2 / Ranged / Last Eclipse / Summon" branch="231px columns, kit=470px, name=144px, count=15px, gap=6px, rows right=1495, Health right=1495, enemy width=567, Noctyrax tags=+3 / Ranged / Last Eclipse" PASS
POL90 KIT longest=Shattered Reflection size=14 min_size=14 ellipsized=[] PASS
POL90 PASS cases=6
```

### Round 1 verification

| Check | Exact result |
| --- | --- |
| Glossary | `GLOSSARY TEST RESULT: PASS (6166 checks, 0 failures)` |
| Tile tooltip | `BOARD TILE TOOLTIPS: PASS checks=233 failures=0` |
| Tile tooltip live | `BOARD TILE TOOLTIP LIVE: PASS (held mouse, idle controller, occupied tile, all mutation domains)` |
| Tile tooltip routes | `BOARD TILE TOOLTIP ROUTES: PASS (12 capture states; real X input; native popup layout; headless, no pixels)` |
| Petrify tooltip | `STAGGER BADGE/TURN-ORDER TEST RESULT: PASS` |
| Short card tooltips | `SHORT CARD TOOLTIPS TEST RESULT: PASS (704 checks, 0 failures)` |
| Chronicle | `CHRONICLE TEST RESULT: PASS` |
| Event view | `Event view suite: 0 failures` |
| Pre-battle semantics | `PRE-BATTLE SEMANTICS TEST: PASS` |
| Pre-battle view | `PRE-BATTLE VIEW TEST: PASS` |
| Battlefield rule views | `EL04 RULE VIEWS RESULT: PASS (0 failures)` |
| Pass forecast | `ENC04 FORECAST TEST: PASS (128 configurations; 1554 checks; 0 failures)` |
| Scrollable 28- and 36-card kit | `PRE-BATTLE DECK FIT PROBE: PASS` |
| UI identity lint | `Ran 25 tests in 4.610s`, `OK` |
| Rules text lint | `PASS: Rules text lint (16 existing hits)`, `Ran 3 tests in 0.056s`, `OK` |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 30.068s`, `OK` |
| Paired capture dry run | `POL90 CAPTURE PASS states=7` on release and branch. Both fight and lineup witnesses matched. |

The paired dry run wrote crop rectangles and witnesses under `/private/tmp/labyrinth_codex/pol90-round1/native-dry/{release,branch}/`. The Python runner reported its optional timing cache was read-only. Chronicle and pre-battle view printed resource warnings at exit with their checks passing.

### Round 1 commands

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/pol-90
proof=/private/tmp/labyrinth_codex/pol90-round1
python3 tools/godot_task_runner.py --task-id pol-90 --stream -- godot --headless --path . --script tools/pol90/probe.gd
LABYRINTH_POL90_BASELINE="$proof/observed-release.json" \
  python3 tools/godot_task_runner.py --task-id pol-90 --stream -- godot --headless \
  --path ../release --script "$PWD/tools/pol90/probe.gd" -- --release
cmp tools/pol90/release_observations.json "$proof/observed-release.json"
for check in glossary_test board_tile_tooltip_test board_tile_tooltip_live_test board_tile_tooltip_route_test petrify_tooltip_test short_card_tooltips_test chronicle_test event_view_test pre_battle_semantics_test pre_battle_view_test el04_rule_views_test enc04_forecast_test; do
  python3 tools/godot_task_runner.py --task-id pol-90 --stream -- godot --headless --path . --script "tests/$check.gd"
done
python3 tools/godot_task_runner.py --task-id pol-90 --stream -- godot --headless --path . --script "$proof/deck_fit.gd"
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
python3 tools/run_python_suite.py --shards 4 --output-dir "$proof/python-default"
bash tools/pol90/capture.sh --dry-run ../release "$proof/native-dry"
bash -n tools/pol90/capture.sh
git -c core.fsmonitor=false diff --check -- scripts tests/board_tile_tooltip_test.gd
```

The scratch deck driver runs the existing 28- and 36-card checks with pixel capture disabled. The lineup probe uses ordinary encounter layouts. It searches seeds 1–1024 for the widest authored five-foe regular roster, ranks the tier 3 Warband variants at seed 83, and uses seed 16 for the Guardian and dragon routes. The proof uses registered opaque art bounds, all visible trait boxes and their children, plus the name, Health and leader badges.

### Round 1 native proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/pol-90 && \
  bash tools/pol90/capture.sh ../release /private/tmp/labyrinth_codex/pol90-r1-native
```

This writes seven release-left pairs and 2× crops at 1920×1080 and 100% UI scale. Native rendering is pending. No new design placeholders.

## Round 2

Fixed the six findings from the review of `a5e06c13b`.

| Finding | Change |
| --- | --- |
| PASS forecast status totals | `pass_forecast_statuses.gd` records the total when the forecast observes a gain. `run_scene.gd` also supplies the projected total for gains from the previewed move. `pass_forecast_focus_tooltip.gd` keeps the gain on the chip and uses the projected total in the tooltip. The same data path serves all forecast status rows. |
| Overlapping Meteorfall | `board_tile_tooltip.gd` and the badge path in `combat_board_view.gd` share per-tile totals and evaluate each cast's area. Mixed areas use “this tile” for both 8 and 16 damage. Uniform areas retain “each Marked tile”. Both paths use the same ground and standing copy. |
| Intent Light | `combat_board_view.gd` uses the largest covering radius. A covering Illusion supplies “while that Illusion lasts”. When an ordinary source covers the same radius, that source supplies the tooltip. |
| Rimejaw Frostbite | `battlefield_rule_hud.gd` uses the active Stagger dial for a damage-free Frostbite beat. The Rimejaw fixture reads “On each Frostbite beat, each unit on Ice is Staggered 6.” |
| Two-digit count | `pre_battle_view.gd` measures wide counts on the owning row. Buffet's ×10 uses 22 px. Shattered Reflection retains the 15 px slot and the full 144 px name budget. |
| Scrolling kit | `pre_battle_view.gd` allocates the 8 px scrollbar in the right outer margin. The two columns still measure 231 px, their right edge meets the Health bar at x=1495, and the enemy side is 567 px. |

The proof changes are in `tools/pol90/probe.gd`, `combat_probe.gd`, `round2_combat.gd` and `kit_probe.gd`. The Expose route previews a walk onto Ice from an existing Expose of 1. Witchlight uses the engine's effective source for a live Illusion. The kit proof rebuilds the same dossier with Shattered Reflection and ten Buffets, then with 36 distinct cards. There are no new design placeholders.

### Round 2 proof

```text
POL90 R2 expose PASS before=1 projected=2 chip=+1 popup="The next hit that damages an Exposed unit deals 2 more damage."
POL90 R2 meteorfall PASS shared="At the start of your next turn, deal 16 damage on this tile, then leave Fire." single="At the start of your next turn, deal 8 damage on this tile, then leave Fire." uniform="At the start of your next turn, deal 8 damage on each Marked tile, then leave Fire.\nYou are standing on a Marked tile." badges="At the start of your next turn, deal 16 damage on this tile, then leave Fire."/"At the start of your next turn, deal 8 damage on this tile, then leave Fire."/"At the start of your next turn, deal 8 damage on each Marked tile, then leave Fire.\nYou are standing on a Marked tile."
POL90 R2 light PASS radius_1_and_2="Light reveals within 2 tiles for the rest of combat and gives enemies starting in Light Expose 2." witchlight="Light reveals within 1 tile while that Illusion lasts and gives enemies starting in Light Expose 2."
POL90 R2 frostbite PASS "On each Frostbite beat, each unit on Ice is Staggered 6."
POL90 R2 count PASS Buffet=×10 count_slot=22 Shattered Reflection size=14 name_width=144 needed=144 count_slot=15
POL90 R2 scroll PASS cards=36 column=231 rows_right=1495 health_right=1495 track_left=1495 track_width=8 enemies=567
POL90 PASS cases=6
```

The full probe and focused logs are under `/private/tmp/labyrinth_codex/pol90-round2/`.

### Round 2 verification

| Check | Exact result |
| --- | --- |
| Glossary | `GLOSSARY TEST RESULT: PASS (6166 checks, 0 failures)` |
| Tile tooltip | `BOARD TILE TOOLTIPS: PASS checks=233 failures=0` |
| Tile tooltip live | `BOARD TILE TOOLTIP LIVE: PASS (held mouse, idle controller, occupied tile, all mutation domains)` |
| Tile tooltip routes | `BOARD TILE TOOLTIP ROUTES: PASS (12 capture states; real X input; native popup layout; headless, no pixels)` |
| Petrify tooltip | `STAGGER BADGE/TURN-ORDER TEST RESULT: PASS` |
| Short card tooltips | `SHORT CARD TOOLTIPS TEST RESULT: PASS (704 checks, 0 failures)` |
| Chronicle | `CHRONICLE TEST RESULT: PASS` |
| Event view | `Event view suite: 0 failures` |
| Pre-battle semantics | `PRE-BATTLE SEMANTICS TEST: PASS` |
| Pre-battle view | `PRE-BATTLE VIEW TEST: PASS` |
| Battlefield rule views | `EL04 RULE VIEWS RESULT: PASS (0 failures)` |
| Pass forecast | `ENC04 FORECAST TEST: PASS (128 configurations; 1554 checks; 0 failures)` |
| Scrollable 28- and 36-card kit | `PRE-BATTLE DECK FIT PROBE: PASS` |
| UI identity lint | `Ran 25 tests in 4.453s`, `OK` |
| Rules text lint | `Ran 3 tests in 0.051s`, `OK`, `PASS: Rules text lint (16 existing hits)` |

The round used the headless probe, the Round 1 focused checks and both lints as requested. Native pixels remain pending. The paired capture script still expects the original release worktree at `c2e7774fc`. The sibling release worktree has advanced to `3632f2492`.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/pol-90
proof=/private/tmp/labyrinth_codex/pol90-round2
python3 tools/godot_task_runner.py --task-id pol-90 --stream -- godot --headless --path . --script tools/pol90/probe.gd
for check in glossary_test board_tile_tooltip_test board_tile_tooltip_live_test board_tile_tooltip_route_test petrify_tooltip_test short_card_tooltips_test chronicle_test event_view_test pre_battle_semantics_test pre_battle_view_test el04_rule_views_test enc04_forecast_test; do
  python3 tools/godot_task_runner.py --task-id pol-90 --stream -- godot --headless --path . --script "tests/$check.gd"
done
python3 tools/godot_task_runner.py --task-id pol-90 --stream -- godot --headless --path . --script "$proof/deck_fit.gd"
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
git -c core.fsmonitor=false diff --check
```

## Round 3

Followed merge `74368ea70` and pinned the capture script to release `3632f2492`. The probes check the release's `Marked` title and `marked` icon. The shared tile shows 16 damage, the single-cast tile shows 8, and every uniform-area tile shows its own 8. The alternate tests still check Ice and the absence of ground. Comparing each badge with the tile under its anchor exposed a false standing line, so the badge now adds “You are standing on it.” only when the hero occupies that anchor.

The headless branch printed `POL90 PASS cases=6` and all six `POL90 R2` checks passed. The release probe reproduced the expected differences and matched the stored observations. All Round 1 focused checks passed, including `BOARD TILE TOOLTIPS: PASS checks=238 failures=0` and `PRE-BATTLE DECK FIT PROBE: PASS`. UI identity lint printed `Ran 25 tests in 4.703s` and `OK`. Rules lint printed `Ran 5 tests in 7.021s`, `OK`, and `PASS: Rules text lint (15 existing hits)`. Logs are under `/private/tmp/labyrinth_codex/pol90-round3/`.

Both builds printed `POL90 CAPTURE PASS states=7` and their fight and lineup witnesses matched. The dry run wrote crop rectangles and witnesses under `/private/tmp/labyrinth_codex/pol90-round3/dry-initial/{release,branch}/`. Native pixels remain pending.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/pol-90 && \
  bash tools/pol90/capture.sh --dry-run ../release /private/tmp/labyrinth_codex/pol90-round3/dry-initial
```
