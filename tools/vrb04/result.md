# vrb-04 implementation and release-gate evidence

## 1. Expend source identity

At task base `48be175fa`, `scripts/surface_expend_rules.gd:21–31` checked a description token, an Expend word match, and `ActionIconLibrary.rows_for_card()`. vrb-02 decision 6 removed the icon from card rows. The unchanged Dial suite reproduced `RELIC U7 TEST RESULT: FAIL (44 failures)`.

`scripts/surface_expend_rules.gd:16–41` now reads the `consume_surface` action, the attack `consume.surface` rider, `clear_surface`, and the `force_area.consume_center` rider. The explicit `CARD_TAG` override still wins. Relic removers still use `EXPEND_RELIC_EFFECTS`. Burst, transport, and conversion keep their separate identities. The three baseline Expend IDs are `cinder_patch`, `grounding`, and `spike_mantle`. Dust Devil and Magma Vent already used Burst in `3d6478f26`. Both feed Black Sun Dial through `burst: true`.

The same scripts ran against a clean tracked snapshot of `3d6478f26` using vrb-03's overlay and the task's existing import cache. The overlay adds the probe scripts as test inputs. It does not write Git metadata. The digest enumerates all catalog IDs (including item and granted IDs), legacy and live progression, authored upgrade IDs, generated upgrade options and previews, equipment grants, and each relic applied to every card. Upgrade combinations can change numbers, extend patterns, or append Move, Block, or Draw. Relic and Rite modifiers do not introduce a fourth ground spender. The presentation-independent smoke checks exercise all four action shapes, standalone actions, and both override values.

| Proof | Release `3d6478f26` | Task base | Repaired branch |
| --- | --- | --- | --- |
| Expend definition digest | 36,356 checked, 349 tagged | 36,356 checked, 0 tagged | 36,356 checked, 349 tagged |
| Tag list SHA-256 | `4cf1ec0f4a882901cb9982e92d3b3033fffa288a6411f97cd67c2634bcbb68ac` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | Exact list and hash match release |
| Dial surface receipt digest | `a303b5d8886d761338f72218eeb3fa6cf064dcd67f284094e607c11fa234b9c3` | `127da2f4b35b2a9950866a61945d1a34c989515bbc2400d8a74a95dc1bd5e6ec` | Exact receipt hash match, 5 fights and 0 failures |
| vrb-03 256-case outcome digest | `a1cb391a35758b2ce9a09dce57d1db1d2abe0392429d008233457cb0b706e855` | Matches release | Matches release |

The vrb-03 probe reports presentation logs independently. The release `log_steps` hash is `cac2c96c4d2776b7658acbb64a2e7f56f59943b4271bb401d03536f1683ccfc4`. The branch hash is `19deb6743202b799e8d271f51d9ebe54f8cda6d2a27aa9fbeea12794edc6ab0b`. Both reproduce the previously recorded vrb-03 fingerprints.

Each receipt runs the real card from prepare through action application and card finish on an isolated combat with the Dial held. The hash covers every post-setup surface event, including full source attribution and the analytics fields.

| Card | Removal reason | `surface_consume` base → branch | `burst` on branch | `damage_added` base → branch | Receipt SHA-256 on release and branch |
| --- | --- | --- | --- | --- | --- |
| Spike Mantle | `consume` | absent → true | false | absent → 3 | `eb8a7bd273ee560de270a8423feb4883544d336c5c1d91172c37b75d3e870598` |
| Grounding | `consume` | absent → true | false | absent → 3 | `65b09357c2d9c95ad3a84f3250ef040a1ecb4fa2109674149899981e55bc01fd` |
| Cinder Patch | `clear` | absent → true | false | absent → 3 | `b9e3fdd11d97fa3f7d05f85c45fe2bb1b82a02d943fe979764b7bfb2f23a8ee9` |
| Dust Devil | `detonate` | absent → absent | true | 3 → 3 | `c1eb57bef5198dfdd628b94699db02463422befecb4b56da08526e91096c3204` |
| Magma Vent | `detonate` | absent → absent | true | 3 → 3 | `409fff4ca69e5742675ac3c363b7f3784d9208668192cd3155eac201ba2dcd7a` |

## 2. Rules audit

I searched the rules, combat and run engines, GameData, and the relic, item, and enemy modules for reads of description, rule text, known summaries, inline tokens, icon rows and glossary entries. I also traced writers and readers of the Expend tag. Only the old Expend classifier produced a different rules result. The digest and five receipt rows above give the before/after prints.

| Site | What the read controls |
| --- | --- |
| `scripts/surface_expend_rules.gd:21–31` at task base | Description, explicit terms, and icon rows decided the Expend tag. Replaced with the ground-spending actions. |
| `scripts/game_data.gd:1521–1534`, `scripts/combat_engine.gd:12053–12057` | The former stamps the classifier result on card actions. The latter honors that stamp, looks up a definition for unstamped card actions, and delegates. Both now get the rules-derived tag. |
| `scripts/event_rules.gd:22–29` | The catalog validator requires nonempty omen copy. The validator checks authored data and the omen source is byte-identical across the two revisions. |
| `scripts/item_relic_rules.gd:33–42` | The rule sets Exhaust and consume flags by effect type and whether the card heals. The description read rewrites display copy after those flags are set. |
| `scripts/rite_rules.gd:33–44,260` | The Rite start receipt keeps display copy and the status tooltip reads it. Effect lookup uses the `effects` array and the signature uses the card IDs. |
| `scripts/combat_engine.gd:611–625`, `scripts/omen_rules.gd:15` | Skill and omen records carry descriptions for display. Ready, used, timers, and effects come from the separate state or data fields. |
| `scripts/combat_objective_rules.gd:56–67,97–98,284–301`, `scripts/hoarder_room_rules.gd:133`, `scripts/last_light_rules.gd:31–32`, `scripts/snare_room_rules.gd:141–145` | Select and assemble objective or intent copy. Objective types, progress, and end conditions use the structured objective state. |
| `scripts/event_rules.gd:525`, `scripts/opening_boon_rules.gd:269`, `scripts/game_data.gd:137,275,827–834` | Format option, difficulty, boon, and relic copy. Numeric interpolation reads effects. |
| `scripts/maneuver_rules.gd:63–72,139,755–768`, `scripts/retaliate_rules.gd:213`, `scripts/enemy_mechanics/reflect.gd:11` | Produce status labels, combat floats or tooltips. Status/trait checks use IDs and numeric state. |
| `scripts/chronicle_rules.gd:147,164–202`, `scripts/run_score_rules.gd:239,248` | Format or repair display prose for saved records. Outcome and cause come from structured fields. |
| `scripts/item_preview_builders.gd:153,160,199–206`, `scripts/item_rules_text.gd:7`, `scripts/enemy_mechanics/unit_traits.gd:41–43,72–78` | Build tooltips or badges. The Command badge reads the glossary-key marker to choose a badge caption, and gets the amount from `command_values`. |
| `scripts/enemy_mechanics/{bramble_view.gd:53,death_burst_view.gd:27–33,kindle_view.gd:67,capacitor_view.gd:61}` | Consume presentation data for enemy or terrain displays. No mechanical consumers. |

The historical U7 paragraph in `spec/analytics.md:1567` describes the superseded wording-based implementation. The source rule and receipt proof above document the current implementation within the unit's owned files.

## 3. Gate drift

### Hover panels

These are card IDs, including the Capacitor card named Storm Capacitor. Full panel titles and bodies are in the comparison logs.

| Card | Release | Task base | Branch |
| --- | --- | --- | --- |
| Capacitor | Block, Lightning, Chain 2 | Block, Chain 2 | Block, Lightning, Chain 2 |
| Charged Orb | Time, Lightning, Chain 1 | Time, Chain 1 | Time, Lightning, Chain 1 |
| Whetstone | Consume, Pierce | Item, Pierce | Item, Pierce |

`scripts/action_icon_library.gd:603–605,1879–1887` puts the existing contextual Lightning panel on the plain sentence as a hover rider. The restored body matches release exactly, `Only a Lightning attack uses this bonus.` Decision 5 still keeps the retired Next Attack panel off the face and out of the stack. The live Chain and Pierce definitions already matched release. The test fixture now expects the exact stacks instead of the stale vrb-02 omissions.

### Special encounter catalog bytes

The raw staged catalog remains the historical approval source. Both program suites share `approved_catalog_text()`, which overlays the approved edits before comparing the entire file. The only difference against that assembled expectation at task base was this line. Applying the single approved replacement yields `CATALOG byte match=true staged=9695 live=9695`.

```diff
@@ line 155 @@
-      "text": "When the Dynamo discharges, lightning strikes every Electrified tile for 4.",
+      "text": "When the Dynamo uses Arc Lash, lightning strikes every Electrified tile for 4.",
```

### Inline ability icons

| Ability | Release | Branch |
| --- | --- | --- |
| `quick_wits` | `["draw", "card_play", "time"]` | `["draw", "card_play", "time"]` |
| `measured_breath` | `["card_play"]` | `["card_play"]` |
| `ghost_stride` | `["blink"]` | `["blink"]` |
| `discerning_eye` | `[]` | `[]` |
| `long_dawn` | `["vision"]` | `["vision"]` |
| `rehearsed_escape` | `["exhaust"]` | `["exhaust"]` |
| `carry_the_guard` | `["block", "stoneskin"]` | `["block", "stoneskin"]` |
| `sure_footed` | `["traps", "traps", "push"]` | `["traps", "traps", "push"]` |
| `deferred_choice` | `[]` | `[]` |
| `sunpath` | `["move", "blink", "illuminate"]` | `["move", "blink", "illuminate"]` |
| `makeshift_tool` | `["consume"]` | `[]` |
| `pain_remembers` | `["health"]` | `["health"]` |
| `afterimage` | `["blink", "illusion"]` | `["blink", "illusion"]` |
| `salvager` | `[]` | `[]` |
| `witchlight` | `["illusion", "illuminate"]` | `["illusion", "illuminate"]` |
| `borrowed_time` | `["card_play", "time"]` | `["card_play", "time"]` |
| `last_reserve` | `["fatigue", "health"]` | `["fatigue", "health"]` |
| `plunderers_step` | `["move", "blink", "card_play"]` | `["move", "blink", "card_play"]` |
| `prismatic_instinct` | `["surface_fire", "surface_ice", "surface_electrified", "surface_rubble", "range", "card_play", "time"]` | `["surface_fire", "surface_ice", "surface_electrified", "surface_rubble", "range", "card_play", "time"]` |
| `dawnbrand` | `["illuminate", "expose"]` | `["illuminate", "expose"]` |
| `curators_patience` | `[]` | `[]` |
| `living_shadow` | `["illusion"]` | `["illusion"]` |
| `true_bearing` | `["range"]` | `["range"]` |
| `layaway` | `[]` | `[]` |
| `afterglow` | `["illusion", "illuminate"]` | `["illusion", "illuminate"]` |
| `encore` | `["card_play", "time"]` | `["card_play", "time"]` |
| `open_arsenal` | `[]` | `[]` |
| `confluence` | `["range"]` | `["range"]` |
| `last_door` | `["health"]` | `["health"]` |
| `open_sky` | `["illuminate", "vision"]` | `["illuminate", "vision"]` |

The only lost ability icon was Makeshift Tool's `consume`. vrb-02's authored string keeps the word-only Item term, and the updated test pins that full string, the seven iconless IDs and the exact total of 46 icons. The word-only token smoke case now tests Movement because decision 5 retired Turns.

### Python concept count

The four added occurrences are all the existing Health concept. They came from owner-approved ptf-10 in `b50599162`, merged in `6bc680615` as `hearth-door-1130`. The source of the 398 pin was vrb-02 r2 `8c025c8da`, before that merge. Release contains 405 occurrences. The three approved Consume-token removals account for the branch's 402. The four ptf-10 strings already exist on the baseline.

| Source | Approved event-preview text change |
| --- | --- |
| `scripts/event_preview.gd:52` | HP loss prints `Lose %d @icon(health).` |
| `scripts/event_preview.gd:52` | The other HP branch prints `Heal %d @icon(health).` |
| `scripts/event_preview.gd:54` | Heal and percent-heal share `Heal %d @icon(health).` |
| `scripts/event_preview.gd:56` | Max Health prints the signed change as `%s%d max @icon(health).` |

### Failure-by-failure disposition

Counts are from `new_errors.txt`. The log includes duplicate output for some failures and program-suite exit summaries.

| Failing check | Occurrences | Disposition | Verification |
| --- | ---: | --- | --- |
| Dial composes with other next-attack sources | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Dial follows the removing source's Expend identity, independent of reason chain (tagged=true) | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Dial follows the removing source's Expend identity, independent of reason clear (tagged=true) | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Dial follows the removing source's Expend identity, independent of reason conduction (tagged=true) | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Dial follows the removing source's Expend identity, independent of reason consume (tagged=true) | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Dial follows the removing source's Expend identity, independent of reason consumed (tagged=true) | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Dial follows the removing source's Expend identity, independent of reason detonate (tagged=true) | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Dial follows the removing source's Expend identity, independent of reason discharge (tagged=true) | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Dial follows the removing source's Expend identity, independent of reason force_collision (tagged=true) | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Dial follows the removing source's Expend identity, independent of reason freeze (tagged=true) | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Dial follows the removing source's Expend identity, independent of reason relic_attack_origin (tagged=true) | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Dial follows the removing source's Expend identity, independent of reason relic_redirect (tagged=true) | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Dial grows the existing named next-attack entry | 4 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Dial removal analytics records actual damage_added including the cap | 4 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Dial tiles 1/2/3/4 grant 3/6/9/9 in one buff: tile 1 | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Dial tiles 1/2/3/4 grant 3/6/9/9 in one buff: tile 2 | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Dial tiles 1/2/3/4 grant 3/6/9/9 in one buff: tile 3 | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Dial tiles 1/2/3/4 grant 3/6/9/9 in one buff: tile 4 | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Expend bonus becomes eligible after the card finishes: cinder_patch | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Expend bonus becomes eligible after the card finishes: grounding | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Expend bonus becomes eligible after the card finishes: spike_mantle | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Expend card feeds the Dial: cinder_patch | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Expend card feeds the Dial: grounding | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Expend card feeds the Dial: spike_mantle | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Expend card removal carries its source tag and original reason: cinder_patch | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Expend card removal carries its source tag and original reason: grounding | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Expend card removal carries its source tag and original reason: spike_mantle | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Expend source records damage_added: cinder_patch | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Expend source records damage_added: grounding | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Expend source records damage_added: spike_mantle | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Grimoire includes the distinct surface mechanic | 2 | Intended, vrb-02 decision 5. Removed the page and loaded both old discovery IDs. | `FLURRY RETIREMENT TEST RESULT: PASS (8390 checks, 0 failures)` |
| Grimoire includes the distinct surface_relocate mechanic | 2 | Intended, vrb-02 decision 5. Removed the page and loaded both old discovery IDs. | `FLURRY RETIREMENT TEST RESULT: PASS (8390 checks, 0 failures)` |
| Invalid attacks leave the pending Dial bonus intact | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Keyword panel count unchanged: capacitor | 1 | Regression. Restored the live Lightning hover rider. Chain was already intact. | `PANELS` above and `GLOSSARY TEST RESULT: PASS (5927 checks, 0 failures)` |
| Keyword panel count unchanged: charged_orb | 1 | Regression. Restored the live Lightning hover rider. Chain was already intact. | `PANELS` above and `GLOSSARY TEST RESULT: PASS (5927 checks, 0 failures)` |
| Keyword panel count unchanged: whetstone | 1 | Intended Item merge (vrb-02 decision 2). The stale fixture omitted Pierce, which live already retained as required by vrb-03 fix 9. | `PANELS whetstone` above and `GLOSSARY TEST RESULT: PASS (5927 checks, 0 failures)` |
| Later-card damage preview includes the pending Dial value | 4 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Live catalog matches the staged bytes with the approved Thornmother sentence | 1 | Intended, vrb-02 authored Dynamo Order. Updated only the approved byte overlay. | `Hoarder suite: 0 failures` |
| Live catalog matches the staged bytes with the approved copy edits | 1 | Intended, vrb-02 authored Dynamo Order. Updated only the approved byte overlay. | `Last Light suite: 0 failures` |
| New Expend damage waits for a later card; an already capped bonus stays eligible | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| One Grounding Expending four tiles grows one buff to +9 | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| One attack receives and consumes the +9 Dial bonus | 1 | Regression. Restored the rules-derived source tag. | `RELIC U7 TEST RESULT: PASS` |
| Only abilities without an exact card-action concept should remain text-only: ["curators_patience", "deferred_choice", "discerning_eye", "layaway", "makeshift_tool", "open_arsenal", "salvager"] | 1 | Intended, vrb-02 decision 2 and the authored Makeshift Tool sentence. | `ABILITY makeshift_tool ["consume"]` → `[]`, exact total 46 |
| Program sub-suite failed: flurry_retirement_test (exit 1) | 1 | Intended drift in the underlying assertions, vrb-02 decision 5. | `FLURRY RETIREMENT TEST RESULT: PASS (8390 checks, 0 failures)` |
| Program sub-suite failed: glossary_test (exit 1) | 1 | Underlying Lightning regression and Item fixture drift, as above. | `GLOSSARY TEST RESULT: PASS (5927 checks, 0 failures)` |
| Program sub-suite failed: hoarder_test (exit 1) | 1 | Intended drift in the underlying Dynamo byte check. | `Hoarder suite: 0 failures` |
| Program sub-suite failed: last_light_test (exit 1) | 1 | Intended drift in the underlying Dynamo byte check. | `Last Light suite: 0 failures` |
| Relic iron_lung preserves every approved word and explicit concept token | 1 | Intended, vrb-03 fix 9. Read the exact approved replacement from the existing fixture. | `VRB04 inline_icon_description_suite: PASS (2833 checks, 0 failures)` |
| Relic quartermasters_ledger preserves every approved word and explicit concept token | 1 | Intended, vrb-03 fix 9. Read the exact approved replacement from the existing fixture. | `VRB04 inline_icon_description_suite: PASS (2833 checks, 0 failures)` |
| Text-only glossary entries need no invented icons | 1 | Intended, vrb-02 decision 5. Movement now exercises valid text-only markup in place of retired Turns. | `TEXT TERMS ["turns"]` before, inline-icon suite passes with Movement |
| The full ability audit should retain broad inline-icon coverage | 1 | Intended, vrb-02 decision 2 and the authored Makeshift Tool sentence. | `ABILITY makeshift_tool ["consume"]` → `[]`, exact total 46 |
| Python `text_budget_test.test_every_explicit_concept_resolves` (402 != 398) | 1 | Intended, four approved ptf-10 Health occurrences in the merged baseline. The test still resolves and validates every explicit token. | `Ran 6 tests in 0.206s`, `OK` |

## 4–5. Scope and compatibility

The rule and receipt comparisons use `3d6478f26` as the baseline. The presentation change restores the two live Lightning panels with approved release copy and art. Other keyword-cut decisions, card numbers, save paths, analytics schema and fel-67 Rubble remain in place. New GDScript typed arrays use typed declarations and append, including the new proof scripts.

## Commands and observed results

Run from `/Users/borgerding/workspace/Labyrinth.worktrees/vrb-04`.

```sh
python3 tools/vrb04/compare.py --before-fix
python3 tools/vrb04/compare.py
for suite in relic_u7 hoarder last_light flurry_retirement glossary card_panel_text; do
  python3 tools/godot_task_runner.py --task-id vrb-04 --stream -- godot --headless --path . --script "tests/${suite}_test.gd"
done
python3 tools/godot_task_runner.py --task-id vrb-04 --stream -- godot --headless --path . --script tools/vrb04/focused_suites.gd
python3 tools/godot_task_runner.py --task-id vrb-04 --stream -- godot --headless --path . --script tools/vrb04/capture_panels.gd -- --plan-only
PYTHONPATH=tests python3 -m unittest tests.text_budget_test
python3 tests/test_rules_text_lint.py
python3 tests/test_icon_identity_policy.py
python3 tests/test_ui_identity_lint.py
```

| Check | Observed result |
| --- | --- |
| Comparisons | `VRB04 comparison PASS mismatches=['expend', 'dial']` for task base, `VRB04 comparison PASS mismatches=[]` after the fix |
| Dial, unchanged suite | `RELIC U7 TEST RESULT: PASS` |
| Ground-spending fields and overrides | `VRB04 Expend identity: PASS (11 checks, 0 failures)` |
| Hoarder | `Hoarder suite: 0 failures` |
| Last Light | `Last Light suite: 0 failures` |
| Flurry and legacy discoveries | `FLURRY RETIREMENT TEST RESULT: PASS (8390 checks, 0 failures)` |
| Glossary | `GLOSSARY TEST RESULT: PASS (5927 checks, 0 failures)` |
| Inline icons | `VRB04 inline_icon_description_suite: PASS (2833 checks, 0 failures)` |
| Relic U1 | `VRB04 relic_u1_suite: PASS (4510 checks, 0 failures)` |
| Card panel text | `CARD PANEL TEXT TEST RESULT: PASS (2211 definitions, 7640 panels, 15520 checks, 0 failures)` |
| Headless capture plan | `VRB04 PANELS PLAN PASS: 3 states at 1920x1080, UI scale 1.0` |
| Text budget | `Ran 6 tests in 0.206s`, `OK` |
| Rules text | `Ran 5 tests in 9.114s`, `OK`, `PASS: Rules text lint (15 existing hits)` |
| Icon identity | `Ran 11 tests in 0.095s`, `OK` |
| UI identity | `Ran 25 tests in 5.812s`, `OK` |

The parser command exited 0 for both production scripts, the changed glossary fixture, both changed focused suites, every new GDScript proof, and `tests/flurry_retirement_test.gd`. The latter inherits and compiles the changed `tests/run_tests.gd`. An initial direct `--check-only` invocation of `tests/run_tests.gd` triggered the runner's automatic import bootstrap and was stopped. Parser proof for that script comes from the inherited check and the passing focused Flurry run.

```sh
for script in scripts/action_icon_library.gd scripts/surface_expend_rules.gd \
  tests/fixtures/approved_glossary_structure.gd tests/flurry_retirement_test.gd \
  tests/suites/inline_icon_description_suite.gd tests/suites/special_encounter_suite.gd \
  tools/vrb04/*.gd; do
  python3 tools/godot_task_runner.py --task-id vrb-04 --stream -- godot --headless --path . --check-only --script "$script"
done
rg -ni 'description|rules_text|inline_token|rows_for_card|glossary|icon_row|rule_help|known_summary' \
  scripts/*rules*.gd scripts/{combat_engine,run_engine,game_data}.gd \
  scripts/*relic*.gd scripts/*item*.gd scripts/*enemy*.gd scripts/enemy_mechanics
git diff --check
```

`PYTHONPATH=tests` supplies the shared imports normally added by the Python suite runner. No new Python test module was added. The Godot starts logged an environment diagnostic from `get_system_ca_certificates` and exited successfully on the passing checks. No full suites ran.

The task-local log directory is `.godot/vrb04-checks/`. The main comparison output is `.godot/vrb04-comparison.log`. The per-revision output is under the proof directory printed in the first line of each comparison. `*-expend.log` contains every tagged row. `*-presentation.log` contains each panel body and the before/after catalog byte comparison.

## Proof for the design owner

The headless plan exercises the actual inspection previews and verifies exact visible panel IDs and text. Native rendering needs the owner's window-server session. The runner will list all three generated PNG paths in a fresh result manifest. The probe writes to `user://probes/vrb04_panels/{capacitor,charged_orb,whetstone}.png` under its isolated runtime home.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/vrb-04 && LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy tools/vrb04/capture_panels.gd --task-id vrb-04 --expect-size 1920x1080 --proof-contract tools/vrb04/capture_contract.json --result-manifest ".godot/vrb04-panels-$(date +%Y%m%d-%H%M%S).json"
```

## Chosen defaults and open work

- The receipt probe reuses the existing surface fight fixture (seed 501, hero (2, 3), crawler (4, 3)). It places one fuel tile per case at the hero, the adjacent tile (3, 3), or the enemy tile as appropriate to the card.
- The legacy profile uses `user://flurry_legacy_discovery_test.json` in the isolated test runtime. A valid Fire discovery is the positive control.
- Inspection previews use a probe-only origin of (320, 160). The comparison launches up to four headless processes and leaves all logs in the ignored `.godot` directory.
- No `TODO_DESIGN` placeholders were needed. Native captures and inspection remain with the design owner.
