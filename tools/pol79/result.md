# Candidate 7 screen census

The tour uses the production MainMenu and RunScene at candidate `647b49092`.
Both modes walk the same 55 states in a 1920×1080 SubViewport with 100% UI scale,
`LABYRINTH_CEL_LOOK=all`, isolated saves, and gameplay animations enabled.
The opening boon and New Descent panel use the profiles required by their
production unlock gates. The other combat and room checkpoints start from fresh
progression with the onboarding prompts resolved.

## Run the tour

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/pol-79 && tools/pol79/native.sh --dry-run
cd /Users/borgerding/workspace/Labyrinth.worktrees/pol-79 && tools/pol79/native.sh
```

The external launcher is `/private/tmp/labyrinth_codex/pol-79/native.sh`. Each
invocation creates a fresh `headless.*` or `native.*` output folder under that
same directory. The native run prints 55 absolute PNG paths and writes
`manifest.json` plus the renderer’s `renderer_manifest.json`. The visual runner
checks every named PNG for 1920×1080 dimensions and nonblank pixels. A
temporary project copy keeps renderer overrides and import work separate from
the candidate source files.

## State itinerary

### Title

| State ID | Screen | Reach path |
| --- | --- | --- |
| `title_fresh` | Title, fresh profile | Boot MainMenu with a new isolated profile and no checkpoint. |
| `title_continue` | Title, Continue available | Save a seeded in-progress descent, then boot MainMenu and let it read the checkpoint. |
| `title_settings_audio` | Title Settings, Audio | Open Settings from MainMenu and scroll its own ScrollContainer to the AUDIO heading. |
| `title_settings_display` | Title Settings, Display | Open Settings from MainMenu and scroll its own ScrollContainer to the DISPLAY heading. |
| `title_settings_accessibility` | Title Settings, Accessibility | Open Settings from MainMenu and scroll its own ScrollContainer to the ACCESSIBILITY heading. |
| `title_settings_controls` | Title Settings, Controls | Open Settings from MainMenu and scroll its own ScrollContainer to the CONTROLS heading. |
| `title_chronicle_empty` | Chronicle, no records | Boot a fresh title and open Chronicle through its menu action. |
| `title_chronicle_three` | Chronicle, three records | Boot with the existing Chronicle fixture profile and open Chronicle from the title. |
| `title_grimoire` | Grimoire from the title | Open the title Grimoire using the MainMenu button handler. |

### Start

| State ID | Screen | Reach path |
| --- | --- | --- |
| `start_new_descent` | New Descent | Use New Descent from a profile with one unlocked Umbra Depth. |
| `start_opening_boon` | Opening boon | Boot a new run on an awakened profile at the normal new-game entry point, then speak to the Emaciated Man. |
| `start_section_map` | First section map | Decline the opening boon, close its response dialogue, and follow the entrance map handoff. |
| `start_mid_section_map` | Mid-section map with visited rooms | Follow the generated section route through an encounter and its reward, resume before a subsequent room, and open the map. |

### Before a fight

| State ID | Screen | Reach path |
| --- | --- | --- |
| `pre_normal` | Normal fight preview | Take an available generated combat-room door through move_to_pre_battle and resume its inspection report. |
| `pre_equip` | Pre-battle Equip | Activate PreBattleEquipButton from the normal encounter report. |
| `pre_objective` | Objective fight preview | Follow the generated route to a named alternative objective and enter via move_to_pre_battle. |
| `pre_guardian` | Guardian preview | Resume the existing Ashen Reaver pre-battle inspection fixture. |
| `pre_dragon` | Dragon preview | Resume the existing depth-4 Vyraketh pre-battle inspection fixture. |

### Combat, player turn

| State ID | Screen | Reach path |
| --- | --- | --- |
| `combat_idle` | Player turn, full hand | Resume a fresh-profile combat checkpoint with five legal cards and a generated room. |
| `combat_card_hover` | Card hover | Hover Quick Stab through the hand widget's production hover handler. |
| `combat_aim_melee` | Melee aim | Select quick_stab in the hand and hover a legal board target via RunScene's card and board handlers. |
| `combat_aim_ranged` | Ranged aim | Select pale_spark in the hand and hover a legal board target via RunScene's card and board handlers. |
| `combat_aim_area` | Area aim | Select ember_rain in the hand and hover a legal board target via RunScene's card and board handlers. |
| `combat_move_preview` | Move preview | Select the hero on the board, then hover a legal destination. |
| `combat_pass_forecast` | PASS forecast | Move the pointer onto the live PASS hit area and wait for the forecast to appear. |
| `combat_card_plays` | Card Plays after one play | Play Quick Stab at the adjacent living foe, then wait for the Card Plays counter to settle. |
| `combat_map` | Combat map overlay | Open the large map through its in-combat toolbar action. |
| `combat_umbra` | Enemy hidden in the Umbra | Resume a late-Umbra combat checkpoint and verify an alive enemy is absent from the visible enemy IDs. |
| `combat_placed_light` | Placed Light | Play Beacon on a legal floor tile, then check the actual light source after resolution. |
| `combat_rail_3` | Turn-order rail, 3 enemies | Resume a combat checkpoint with 3 enemies and verify their scheduled rail entries, including any native overflow. |
| `combat_rail_8` | Turn-order rail, 8 enemies | Resume a combat checkpoint with 8 enemies and verify their scheduled rail entries, including any native overflow. |
| `combat_status_tooltip` | Status chip tooltip | Hover the enemy's Expose chip at its live board hit rectangle and wait for the embedded production tooltip. |

### Combat, enemy turn

| State ID | Screen | Reach path |
| --- | --- | --- |
| `enemy_mid_action` | Enemy action caption | Resume an adjacent Crawler with Skitter Strike announced, PASS, and sample during the visible action caption. |
| `enemy_your_turn` | YOUR TURN banner | Let the same enemy phase finish and sample the next live YOUR TURN banner after its fade-in. |

### After a fight

| State ID | Screen | Reach path |
| --- | --- | --- |
| `reward_cards` | Card reward | Finish the nearby 1-Health Crawler with Quick Stab and let the production card offer settle. |
| `reward_gear` | Gear reward, acquired loadout | Collect Ward Kite from the combat floor, finish the fight, leave its card reward, then open the Gear tab with Ward Kite in inventory. |
| `reward_relic` | Relic reward | Complete the Guardian encounter through the existing reward fixture and resume its trophy offering. |

### Rooms

| State ID | Screen | Reach path |
| --- | --- | --- |
| `room_event_weeping_statue` | Weeping Statue | Resume the named authored event in the existing event-room fixture. RunScene presents its choices. |
| `room_event_bloodletters_basin` | Bloodletter’s Basin | Resume the named authored event in the existing event-room fixture. RunScene presents its choices. |
| `room_event_outcome` | Event outcome | Choose the first available Bloodletter’s Basin action through the production event handler and wait for the result page. |
| `room_scavenger_browse` | Scavenger, Browse | Follow the generated route fixture to the Scavenger and resume its normally opened Browse view. |
| `room_scavenger_sell` | Scavenger, Sell | Activate the live Sell mode button in the Scavenger. |
| `room_scavenger_purge` | Scavenger, Purge | Activate the Scavenger Purge button with an owned spell and enough Embers. |
| `room_hearth_choices` | Ember Hearth choices | Resume at a generated Ember Hearth and wait for the authored choice reveal, with an owned spell available for Purge. |
| `room_hearth_purge_result` | Ember Hearth, Purge result | Choose Purge, select Pale Spark, and confirm. Sample the authored outcome beat before the room hands off to the map. |

### Run screens

| State ID | Screen | Reach path |
| --- | --- | --- |
| `run_character_gear` | Character, Gear | From a cleared-room checkpoint, open Character from the run pause menu. |
| `run_character_magic` | Character, Magic | Activate the Magic tab from the live Character overlay. |
| `run_character_skills` | Character, Skills | Activate the Skills tab from the live Character overlay. |
| `run_deck` | Deck view, draw pile | Use the in-combat draw-pile control’s production entry point to open the card grid. The full deck is also visible in Character Gear. |
| `run_grimoire` | Run Grimoire | Open Grimoire using the in-run toolbar handler. |
| `run_pause` | Pause overlay | Open the run menu with the production pause-button handler. |
| `run_settings` | Settings in a run | Activate the pause menu's Settings button. |

### Endings

| State ID | Screen | Reach path |
| --- | --- | --- |
| `end_escape` | Escape recap | Resume the final-dragon fixture, finish Noctyrax with Quick Stab, continue from the boss reward, and finish the heirloom prompt if offered. |
| `end_defeat` | Defeat recap | Resume at 1 Health with no Defiance, then PASS into a lethal Crawler Skitter Strike and finish the heirloom prompt if offered. |
| `end_chronicle` | Chronicle row from this defeat | Open Chronicle from the defeat recap and verify the first stored row belongs to that run. |

## Sources reused

- `codex/pol-75:tools/pol75/native.sh` and `probe.gd` supplied the macOS
  launch flags, temporary project-copy pattern, PASS hover point, floor gear
  route, and live final-dragon reward and escape route.
- `../pol-76/tools/pol76/probe.gd` supplied the Chronicle profile, roster
  checks, and Ember Hearth Purge input route. The tour retains the first three
  records from `tests/chronicle_probe.gd` using the production record API.
- `../pol-77/tools/pol77/probe.gd` supplied the Settings scroll path, exact
  SubViewport mounting and Scavenger transitions.
  `../pol-78/tools/pol78/measure.gd` supplied the readiness and hand-layout
  measurement pattern.
- `tools/mrg18/native.sh`, `native.py`, and `area_shot.json` supplied Cel
  Look, native runner and area-aim patterns. The tour uses the candidate’s
  current card ID, `ember_rain`.
- `tests/fix18/real_fight_capture_probe.gd` supplied the isolated resume and
  100% settings pattern. `tools/inspection_fixture.gd` constructs checkpoints,
  including the existing Guardian and dragon cases.
- `tests/pre_battle_fixture.gd` supplied the generated-room selection pattern.
  `tools/scn02/entry_route.gd` follows generated connections and resolves
  preceding rooms. `tests/suites/event_view_suite.gd` supplies the two authored
  event cases. `tools/fx34/cases.gd` supplies the gear floor pickup fixture.
- `tools/scn01/census_input.gd` supplied pointer entry into the isolated viewport.
  `tools/tooltip_loops/capture.gd` supplied status-plate geometry for the
  Expose hover.

## Checks

The manifest groups exact Godot diagnostics by state and retains startup and
teardown separately. Text findings report the live control path, text, theme
size, and the tallest shaped glyph outline in the visible text after transform.
Clipping uses label character bounds, reconstructed ellipsis positions, and
RichTextLabel line bounds. Rich text uses base font metrics. The overlap audit
uses transformed input rectangles and ancestor clipping. It reports overlaps
between different popup surfaces separately as INFO. Custom draw calls and
occlusion between unrelated canvases remain visual inspection items.

## Chosen defaults

- The staging seed is `919042` from POL-75. The existing event fixture uses
  `421`. New Descent and the boon use a single depth unlock or prior descent
  where their gates require one.
- The combat fixture uses 3 or 8 existing foes. Its named hero, target, Light
  and pickup tiles are in `combat.gd` and `rooms.gd`. The status sample uses
  2 Expose, the defeat checkpoint 1 Health and zero Defiance, and the shop
  checkpoint 200 Embers. The escape and reward finishers use the existing
  one-hit fixture setup.
- The layout settle is 0.36 s, the state watchdog 25 s, the native runner’s
  watchdog 300 s, and the Hearth outcome sample offset 0.50 s. The physical
  preview leaves a 64×96 margin. The captured viewport stays 1920×1080.

## Headless proof

```text
POL-79 headless PASS — 55/55 walked, 0 UNREACHABLE — /private/tmp/labyrinth_codex/pol-79/headless.lTnOsn/manifest.json
PASS: Rules text lint (16 existing hits)
POL-79 launcher syntax PASS (worktree and external launcher)
POL-79 manifest inventory PASS (55 unique states, exact dimensions, all headless paths null)
POL-79 result itinerary PASS (55 state paths match the manifest)
```

The headless manifest contains 794 small-text observations,
4 clipping observations, 129
interactive overlaps, 0 out-of-viewport controls,
82 cross-popup INFO overlaps, and 0
logged diagnostics during state traversal. Counts are per-frame observations.

No states are UNREACHABLE. The audit added no design placeholders.

## Open issues

The macOS startup and engine teardown emitted the following lines outside the
traversal. The startup diagnostic also occurred on the focused runner launches.

```text
ERROR: Condition "ret != noErr" is true. Returning: ""
   at: get_system_ca_certificates (platform/macos/os_macos.mm:1014)
WARNING: ObjectDB instances leaked at exit (run with --verbose for details).
   at: cleanup (core/object/object.cpp:2641)
ERROR: 8 resources still in use at exit (run with --verbose for details).
   at: clear (core/io/resource.cpp:810)
```

The design owner’s windowed run remains pending. It will produce
`/private/tmp/labyrinth_codex/pol-79/native.*/<state_id>.png` and
`/private/tmp/labyrinth_codex/pol-79/native.*/manifest.json`.

The local task helper reported an empty contract. Verification used the four
acceptance criteria supplied in the unit brief.
