# VRB-02 round 2

## Approved copy and rendered diagrams

- Empower now says “Block does not prevent Health lost to an Empower cost.” The existing paragraph keeps its other sentences.
- The Vaeloryx Grimoire topic now says “Vaeloryx moves away before Eye of the Storm.” The whole-line paragraph key and the Eye intent's authored source both resolve to `@pattern(ring_2:5)`. The longer half-Health lookup uses the exact approved ending and has an exact lookup assertion. The existing move range, ring extent, damage, movement and other combat data are unchanged.
- The focused dragon suite checks the exact whole-line lookups and uses the real Grimoire inline renderer and Bestiary move help. The Vaeloryx capture plan also opens the actual Grimoire overlay and the combat board's native intent help, checks the parsed copy and diagram counts, and reaches both capture states. Headless Godot lays out image placeholders of the expected dimensions. Native pixels are pending the windowed command below.
- The rules lint checks the keys as well as the values of `pattern_rule_text.json` for cut vocabulary. Its synthetic case fails a retired “retreats” key and accepts the proper name “Retreat Step”. The production run has zero cut-vocabulary hits.

## Resolved test files

The round-1 suite globs resolve to these files under `tests/suites/`.

- `pre_battle_ui_suite.gd`, `tooltip_consistency_suite.gd`, `glossary_coverage_suite.gd`
- `card_pool_overhaul_suite.gd`, `card_mechanics_surfaces_suite.gd`, `card_keywords_w3_suite.gd`
- `illusion_terrain_suite.gd`, `fix_03_suite.gd`, `dragon_feedback1_suite.gd`

The standalone scripts are `tests/glossary_test.gd`, `tests/card_panel_text_test.gd`, `tests/short_card_tooltips_test.gd`, `tests/board_tile_tooltip_test.gd` and `tests/pre_battle_semantics_test.gd`. The last delegates to `pre_battle_ui_suite.gd` and needed no direct edit. The corresponding probes named by the globs retain their layout and combat fixtures.

The sweep also found stale presentation expectations in the maneuver, card keywords, item relic and battlefield rule suites, the Grimoire search and typing workload, the text-rewrite probe, the in-place assertions in `tests/run_tests.gd`, the Python card/rule/glossary contracts, and the Meteorfall and Marked witnesses. Their edits are included in the table below. The full Godot suite was left unrun as requested.

## Fixture readers

| Reader | Removed IDs it read | Round 2 resolution |
| --- | --- | --- |
| `tests/card_panel_text_test.gd` → `_test_grimoire` | `keyword:illusion_swap` caused the script error. The same reader has historical cases for `keyword:surface_consume`, `keyword:quicken`, `keyword:next_attack` and earlier Burst/control retirements. | Checks that the old page is absent, resolves the link with `Grimoire.entry_def`, and checks the exact approved `combat:swap` body. The plain-sentence/family retirements stay absence checks. |
| `tests/short_card_tooltips_test.gd` → `_test_new_entry_schema`, `_test_discovery` | `keyword:skate` caused the empty glossary lookup and direct map error. The same fixture table contains `keyword:fireproof`, `keyword:surface_convert`, `keyword:illusion_swap`, `keyword:terrain_burst`, `keyword:detonate_cinders`, `keyword:guard_ally`, `keyword:heal_ally` and `keyword:turns`. The full topic reader also covers `keyword:surface`, `keyword:surface_relocate`, `keyword:consume`, `keyword:health_cost`, `combat:sweeping_strikes` and `combat:lightning_strikes`. | The retired source cases assert absence with the exact replacement card sentence, or canonical page, label and art. `Grimoire.normalize_entry_ids` verifies each saved ID's redirect or removal. Active cases use `Grimoire.entry_def`. Exact encounter discovery and unread assertions remain. |

## Sweep

[Straggler ledger](stragglers_2.tsv) records the path, matching line numbers, matched spellings and reason for all 9,106 matching lines. Contiguous ranges denote consecutive matching lines. The expressions cover every removed glossary ID in the lint, the cut display vocabulary and the `TODO_DESIGN` prefix. The sweep includes generic engine fields such as `surface` and `turns`, historical golden files read through compatibility assertions, earlier task proof data, approved names and status paintings.

```sh
rg --pcre2 --json -f tools/vrb02/round2_sweep.rg -g '!tools/vrb02/**' tests tools > /tmp/vrb02-r2-sweep.jsonl
```

The live Groundsplit witness now checks Burst art with its exact existing move help. Its report checks the canonical Burst page and the old page’s absence. The tooltip recording registry uses Outcrop for Worldspine and Marked for Lightning Storm, so the existing recordings stay attached to the renamed concepts. Recording IDs, approved footage and source restrictions stay in place. The swap capture uses `SummaryToken_swap`. Earlier result documents and saved proof data retain their historical wording.

## Remaining audit rows

The regenerated probe and `build_audit.py --round-one --check` matched `audit_1.csv` byte for byte and the pixels in `sheet_1.png`. The two resolved placeholders were recorded separately in round 1 and contributed no audit rows. All remaining counts are identical to the accepted round-1 counts.

| Entry | Surface rows | Hidden rows | Reason for surface rows |
| --- | ---: | ---: | --- |
| `burst` | 0 | 0 |  |
| `surface` | 0 | 25 |  |
| `chilled` | 3 | 1 | Locket Chill on the card, Rime Locket and merchant preview. One unsure forecast path in the hidden column. |
| `detonate` | 0 | 17 |  |
| `surface_consume` | 0 | 11 |  |
| `surface_relocate` | 0 | 3 |  |
| `retreat` | 3 | 10 | Retreat Step remains the Bone Harrier move name. Every remaining Retreat word is that name. |
| `truesight` | 0 | 0 |  |
| `dispel_umbra` | 0 | 0 |  |
| `bleed` | 3 | 0 | Bloodletter’s Basin choice and Ember Shaft fiction. One unsure saved-history row. |
| `sunder` | 1 | 0 | One unsure line from saved combat history. |
| `consume` | 114 | 24 | The approved painting now belongs to Item. The word occurs on item faces, including item faces embedded in reward and merchant previews. |
| `quicken` | 9 | 9 | Quickened Blood is the omen name. The other row is the approved active status painting. |
| `next_attack` | 1 | 8 | The approved active status chip painting. |
| `petrify` | 6 | 2 | Petrify is the card name and Petrified Pilgrims is event fiction. The old Petrified callout is unsure. |
| `cleanse` | 0 | 2 |  |
| `skate` | 5 | 1 | Skate remains the card name. The additional row is its approved active status painting. |
| `fireproof` | 1 | 1 | The approved active status chip painting. |
| `surface_convert` | 0 | 1 |  |
| `discharge` | 7 | 2 | Discharge is the allowed card name in the face, merchant, event choice and Grimoire card references. |
| `all_enemies` | 0 | 4 |  |
| `illusion_swap` | 0 | 1 |  |
| `shatter_illusion` | 0 | 1 |  |
| `freeze` | 6 | 1 | Frozen Bite and event fiction. The Frozen callout is one of the unsure legacy paths. |
| `health_cost` | 1 | 6 | The Crystal Mantle topic is covered by the director deferral. |
| `lightning_strikes` | 0 | 1 |  |
| `raise_terrain` | 36 | 7 | The approved painting now belongs to Outcrop. |
| `terrain_burst` | 0 | 4 |  |
| `cinder_marks` | 1 | 3 | Meteorfall board-only paint. |
| `detonate_cinders` | 6 | 1 | Crownfire is the allowed move name in enemy displays and the Meteorfall and Crownfire topic. |
| `gale_force` | 10 | 0 | Hollow Gale intent, epithet and room name in moves, log and topic copy. |
| `guard_ally` | 0 | 3 |  |
| `heal_ally` | 0 | 2 |  |
| `turns` | 0 | 0 |  |
| `tether` | 1 | 3 | Tethered Light is an unrelated tooltip for Light attached to an illusion. |
| `mirror` | 34 | 0 | Names and fiction about physical mirrors or illusions, including Glacial Mirror and Cold Mirror. |
| `veiled` | 0 | 0 |  |
| `dive` | 13 | 0 | Grave Dive, Razor Dive, Dive and Kestrel Dive remain authored names. |
| `marked` | 31 | 0 | The mrk-01 Burrow, Erupt, Icefall and Lob move and marker art remains. |


| Explicitly out of scope | Surface rows | Hidden rows |
| --- | ---: | ---: |
| `charge` | 17 | 1 |
| `eclipse` | 12 | 0 |
| `frost_armor` | 25 | 5 |
| `umbra_eclipse` | 14 | 1 |
| `radiance` | 1 | 0 |


## Tests and probes

Commands run from the task worktree. The engine runner was used for every headless Godot command.

```sh
python3 tools/godot_task_runner.py --task-id vrb-02 --stream -- godot --headless --path . --script tools/vrb02/focused_tests.gd
for script in glossary_test card_panel_text_test short_card_tooltips_test board_tile_tooltip_test pre_battle_semantics_test; do
  python3 tools/godot_task_runner.py --task-id vrb-02 --stream -- godot --headless --path . --script "tests/$script.gd"
done
python3 tools/godot_task_runner.py --task-id vrb-02 --stream -- godot --headless --path . --script tools/vrb02/save_test.gd
python3 tools/godot_task_runner.py --task-id vrb-02 --stream -- godot --headless --path . --script tools/vrb02/probe.gd -- --round-one --records > /tmp/vrb02-r2-audit.log 2>&1
python3 tools/vrb02/build_audit.py --round-one --check /tmp/vrb02-r2-audit.log
python3 tools/godot_task_runner.py --task-id vrb-02 --stream -- godot --headless --path . --script tools/vrb02/vaeloryx_capture.gd -- --plan-only
python3 tools/godot_task_runner.py --task-id vrb-02 --stream -- godot --headless --path . --script tools/qa153/meteorfall_probe.gd
python3 tools/godot_task_runner.py --task-id vrb-02 --stream -- godot --headless --path . --script tools/txt42/witnesses.gd
python3 tools/godot_task_runner.py --task-id vrb-02 --stream -- godot --headless --path . --script tools/txt37/groundsplit.gd
python3 tools/godot_task_runner.py --task-id vrb-02 --stream -- godot --headless --path . --script tools/tooltip_loops/tip06_capture.gd -- --semantics-only --worldspine-only
python3 tests/test_rules_text_lint.py
python3 tests/test_icon_identity_policy.py
python3 tests/test_ui_identity_lint.py
python3 -m unittest tests.test_approved_content_manifest
PYTHONPATH=tests python3 -m unittest test_card_panel_text test_short_card_tooltips text_budget_test test_element_rule_contract
python3 tools/run_python_suite.py --shards 4 --audit-only --output-dir /tmp/vrb02-r2-python-audit
python3 tools/run_python_suite.py --shards 4 --output-dir /tmp/vrb02-r2-python-default-final2
```

### focused Godot

Log at `/tmp/vrb02-r2-focused-final.log`.

```text
VRB02 FOCUSED pre_battle_ui checks=2186 failures=0
VRB02 FOCUSED tooltip_consistency checks=68 failures=0
VRB02 FOCUSED glossary_coverage checks=3073 failures=0
VRB02 FOCUSED card_pool_overhaul checks=1249 failures=0
VRB02 FOCUSED card_mechanics_surfaces checks=255 failures=0
VRB02 FOCUSED card_playability_summary checks=39377 failures=0
VRB02 FOCUSED card_keywords_w3 checks=140 failures=0
VRB02 FOCUSED illusion_terrain checks=208 failures=0
VRB02 FOCUSED fix_03 checks=106 failures=0
VRB02 FOCUSED dragon_feedback1 checks=88 failures=0
VRB02 FOCUSED enemy_intent_compass checks=300 failures=0
VRB02 FOCUSED maneuver checks=228 failures=0
VRB02 FOCUSED card_keywords checks=120 failures=0
VRB02 FOCUSED relic_u8 checks=245 failures=0
VRB02 FOCUSED battlefield_rules checks=636 failures=0
script_errors=0
```

### glossary_test.gd

Log at `/tmp/vrb02-r2-glossary_test.log`.

```text
GLOSSARY TEST RESULT: PASS (5900 checks, 0 failures)
script_errors=0
```

### card_panel_text_test.gd

Log at `/tmp/vrb02-r2-card_panel_text_test.log`.

```text
CARD PANEL TEXT TEST RESULT: PASS (2210 definitions, 7587 panels, 15416 checks, 0 failures)
script_errors=0
```

### short_card_tooltips_test.gd

Log at `/tmp/vrb02-r2-short_card_tooltips_test.log`.

```text
TT01 GRIMOIRE DISCOVERY: PASS (active entries; 9 default, 12 discovered; 32 independent encounters)
SHORT CARD TOOLTIPS TEST RESULT: PASS (653 checks, 0 failures)
script_errors=0
```

### board_tile_tooltip_test.gd

Log at `/tmp/vrb02-r2-board_tile_tooltip_test.log`.

```text
BOARD TILE TOOLTIPS: PASS checks=232 failures=0
script_errors=0
```

### pre_battle_semantics_test.gd

Log at `/tmp/vrb02-r2-pre_battle_semantics_test.log`.

```text
PRE-BATTLE SEMANTICS TEST: PASS
TEST RESULT: PASS
script_errors=0
```

### save_test.gd

Log at `/tmp/vrb02-r2-save_test.log`.

```text
VRB02 SAVE PASS: old discoveries redirect or disappear
script_errors=0
```

### audit probe

Log at `/tmp/vrb02-r2-audit.log`.

```text
VRB02 TOTAL hits=427 surfaces=34
script_errors=0
```

### build_audit.py

Log at `/tmp/vrb02-r2-build.log`.

```text
PASS: VRB02 audit rows=522 cut_entries=44 distinct_icons=15 sheet=1600x3061
```

### vaeloryx_capture.gd

Log at `/tmp/vrb02-r2-vaeloryx_capture.log`.

```text
VRB02 VAELORYX PLAN: 2 states at 1920x1080, UI scale 1.0
script_errors=0
```

### meteorfall_probe.gd

Log at `/tmp/vrb02-r2-qa153.log`.

```text
QA153 METEORFALL PASS resting=true details=true ranged_damage=true
script_errors=0
```

### TXT42 witnesses

Log at `/tmp/vrb02-r2-txt42.log`.

```text
TXT42 WITNESSES: PASS (37 observations, 0 false claims)
script_errors=0
```

### Groundsplit and the existing tooltip recordings

Logs at `/tmp/vrb02-r2-groundsplit.log` and `/tmp/vrb02-r2-worldspine.log`.

```text
TXT37 GROUNDSPLIT BURST: This enemy damages you if you stand within 2 tiles of an Outcrop this enemy raised.
TXT37 GROUNDSPLIT: PASS (7 live resolutions)
script_errors=0
TXT-13 MID-LOOP worldspine_pulse.tlw: frame 20 of 41
TIP06 TOOLTIP SEMANTICS RESULT: FAIL (5 failures)
script_errors=0
```

The additional Tip06 check decoded the loop inside the Outcrop hand tooltip. The legacy Grimoire hit target and four old post-cast Rite sentence checks failed. The Grimoire probe assumes summary-chip hit nodes on the sentence face. The four board checks expect “next to it”, the earlier wording of the live outcrop Rite rule. Those unrelated checks remain as supplied.

### Rules lint

Log at `/tmp/vrb02-r2-lint.log`.

```text
Ran 5 tests in 6.362s
OK
Hits by rule: sentence_start=1, pronoun=11, hedge=0, semicolon=2, spaced_dash=0, article=0, vocabulary=1, cut_vocabulary=0, cut_glossary_id=0
```

### Icon identity

Log at `/tmp/vrb02-r2-icon.log`.

```text
Ran 11 tests in 0.602s
OK
```

### UI identity

Log at `/tmp/vrb02-r2-ui.log`.

```text
Ran 25 tests in 34.871s
OK
```

### Approved content manifest

Log at `/tmp/vrb02-r2-manifest-final.log`.

```text
Ran 1 test in 9.924s
OK
```

### Targeted Python contracts

Log at `/tmp/vrb02-r2-python-targeted.log`.

```text
Ran 17 tests in 0.086s
OK
```

### Python isolation audit

Log at `/tmp/vrb02-r2-python-audit.log`.

```text
ISOLATION AUDIT: 59 modules; /private/tmp/vrb02-r2-python-audit/isolation-audit.md
SELECTED MODULES: 23 of 59
```

### Python default group

Log at `/tmp/vrb02-r2-python-default-final2.log`.

```text
SELECTED MODULES: 23 of 59
SELECTED MODULES: 1 of 1
SELECTED MODULES: 1 of 1
SELECTED MODULES: 1 of 1
Ran 199 tests in 26.533s
FAILED (failures=1)
PYTHON SUITE WALL: 26.533s; results: /private/tmp/vrb02-r2-python-default-final2
```

The Python default group’s only failure is `test_godot_sidecars.GodotSidecarRepositoryTests.test_tracked_sources_have_sidecars_and_sidecars_have_sources`. It lists ten pre-existing missing tracked sidecars for the round-1 audit CSVs, PNGs and scripts. The audit directory now has a `.gdignore` so Godot treats it as command-line proof material and the guard exempts its contents after the marker is tracked. The guard reads the Git index and can still only see the original inventory. A separate check of the projected tracked inventory with the new marker returned `SIDECAR GUARD PROJECTED TRACKED INVENTORY: PASS`. The timing-cache write under the shared Git directory was also disallowed, and the complete result was written to the requested temporary output directory.

Godot emitted the macOS certificate enumeration diagnostic at startup. The glossary and Meteorfall runs also logged an engine cleanup warning about a retained resource. Their result lines were PASS and the script-error counts were zero.

## Proof for the design owner

Run from `/Users/borgerding/workspace/Labyrinth.worktrees/vrb-02`. The exact-frame contract sends the same 1920×1080 SubViewport and 100% UI scale through the real native render path with cel look on.

```sh
python3 tools/cel_look.py build --if-stale
LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy --timeout 90 --expect-size 1920x1080 --proof-contract tools/vrb02/vaeloryx_capture_contract.json --result-manifest /private/tmp/vrb02-round2-captures.json --task-id vrb-02 tools/vrb02/vaeloryx_capture.gd
```

The manifest records the two absolute PNG paths. In the Godot runner home they are `user://probes/vrb02_round1/round2_eye_of_the_storm_intent_help.png` and `user://probes/vrb02_round1/round2_vaeloryx_grimoire.png`. The earlier round-1 capture commands remain in [result_1.md](result_1.md).

## Placeholders and chosen defaults

- The two requested design placeholders are resolved. The production data and live test/fixture scan found neither original placeholder outside the prior VRB02 reports. No new design placeholder was added.
- The native proof reuses the round-1 viewport, 100% scale, fixture seed, hero and enemy positions, popup position and 90-second timeout. Its Vaeloryx fixture removes the spare round-1 fixture enemy and captures the two required panels in the named order. These choices affect only the capture.
- The positive Health search query changes from `heath c` to `heath t`. This keeps the misspelling and one-letter second term and matches the canonical Health page’s “Terrain” line.

## Assertion and fixture changes

Decision numbers refer to the round-1 brief. “Removed entries and saves” is the separately headed round-1 requirement about deleting standalone pages, redirecting links and loading legacy discoveries. Line numbers point to the updated files. Rows that originally came from a fixture pin both the old and the new fixture value.

| File and line | Old expectation | New expectation | Decision |
| --- | --- | --- | --- |
| `tests/all_surface_performance_workload.gd:209` | <code>for query: String in ["fire", "damage", "heath c", "reshuffle", "initiative", "purple banana"]:</code> | <code>for query: String in ["fire", "damage", "heath t", "reshuffle", "initiative", "purple banana"]:</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/all_surface_performance_workload.gd:220` | <code>if query == "heath c": _check(_result_ids(_instance.get("_grimoire_search_results") as Array)[0] == "keyword:health_cost", "Typo query must rank Health Cost first")</code> | <code>if query == "heath t": _check(_result_ids(_instance.get("_grimoire_search_results") as Array)[0] == "keyword:health", "Typo query must rank Health first")</code> | Identity 3, exact merged word, art or topic |
| `tests/board_tile_tooltip_test.gd:166` | <code>_check(entries[3]["title"] == "Meteorfall" and entries[3]["description"].contains("5 damage and becomes Fire."), "Marked tile has its own panel")</code> | <code>_check(entries[3]["title"] == "Marked" and entries[3]["icon"] == "marked" and entries[3]["description"] == "At the start of your next turn this tile takes 5 damage and becomes Fire.", "Marked tile has its own panel")</code> | Identity 3, exact merged word, art or topic |
| `tests/card_panel_text_test.gd:146` | New witness | <code>for title: String in example.get("absent_titles", []):</code><br><code>_expect(not entries.any(func(entry: Dictionary) -&gt; bool: return entry["title"] == title), "Retired panel absent on %s: %s" % [id, title])</code><br><code>if example.has("rule_sentence") or example.has("row_caption"):</code><br><code>var tokens: Array = []</code><br><code>for line: Array in Icons.rows_for_card(card): tokens.append_array(line)</code><br><code>if example.has("rule_sentence"):</code><br><code>_expect(tokens.any(func(token: Dictionary) -&gt; bool: return token.get("kind") == "rules_text" and token.get("icon", "") == "" and token.get("value") == example["rule_sentence"]), "Exact plain rule on %s: %s" % [id, example["rule_sentence"]])</code><br><code>if example.has("row_caption"):</code><br><code>_expect(tokens.any(func(token: Dictionary) -&gt; bool: return token.get("kind") == "surface_condition" and token.get("value") == example["row_caption"]), "Exact selector caption on %s: %s" % [id, example["row_caption"]])</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/card_panel_text_test.gd:157` | <code>_expect(entries.any(func(e: Dictionary) -&gt; bool: return e["title"] == panel["title"] and e["description"] == body), "Exact " + id + " on " + str(example["card"]) + ": " + body)</code> | <code>_expect(entries.any(func(e: Dictionary) -&gt; bool: return e["title"] == panel["title"] and e["description"] == body and e["icon"] == panel.get("icon", e["icon"])), "Exact " + id + " on " + str(example["card"]) + ": " + body)</code> | Identities 1–6, assert exact visible titles, art, sentences and absences |
| `tests/card_panel_text_test.gd:185` | New witness | <code>if owner == "keyword:illusion_swap":</code><br><code>_expect(not entries.has(owner) and Grimoire.entry_def(owner).get("id") == "combat:swap", "Swap Illusion redirects to the canonical Swap article")</code><br><code>owner = "combat:swap"</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/card_panel_text_test.gd:197` | <code>_expect(entries[owner]["body"] == pla02_pages[owner], "Merged page owns the fact in " + owner)</code> | <code>_expect(Grimoire.entry_def(owner).get("body", []) == pla02_pages[owner], "Merged page owns the fact in " + owner)</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/fixtures/approved_glossary_structure.gd:99` | New witness | <code># The removed one-line panels have no replacement panel. Card-panel tests</code><br><code># pin their replacement sentences separately. White Silence and Stoke keep Ranged.</code><br><code>const VRB02_PANELS: Dictionary = {</code><br><code>"white_silence": ["surface_ice", "ranged", "stagger"],</code><br><code>"threadbare_guard": ["block", "draw"],</code><br><code>"cinder_patch": ["exhaust", "heal", "block"],</code><br><code>"grounding": ["stoneskin", "surface_electrified"],</code><br><code>"capacitor": ["block"],</code><br><code>"charged_orb": ["time"],</code><br><code>"whetstone": ["item"],</code><br><code>"cinder_trail": ["move", "surface_fire"],</code><br><code>"skate": ["move", "draw"],</code><br><code>"smelling_salts": ["item", "move"],</code><br><code>"stoke": ["ranged", "surface_fire"],</code><br><code>}</code><br><code>const VRB02_MERGED_ICONS: Dictionary = {</code><br><code>"health_cost": "health", "consume": "item", "raise_terrain": "outcrop",</code><br><code>"illusion_swap": "swap", "cinder_marks": "marked",</code><br><code>}</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/fixtures/approved_glossary_structure.gd:120` | New witness | <code>var expected: Array = _prior_entries(id, historical)</code><br><code>if VRB02_PANELS.has(id):</code><br><code>return (VRB02_PANELS[id] as Array).map(func(icon: String) -&gt; Dictionary: return {"icon": icon, "body_lines": 1})</code><br><code>for entry: Dictionary in expected:</code><br><code>entry["icon"] = VRB02_MERGED_ICONS.get(entry["icon"], entry["icon"])</code><br><code>return expected</code><br><code>static func _prior_entries(id: String, historical: Dictionary) -&gt; Array:</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/fixtures/bos02_feedback1_grimoire.json:36` | <code>"icon": "detonate"</code> | <code>"icon": "burst"</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/bos02_feedback1_grimoire.json:49` | <code>"icon": "gale_force"</code> | <code>"icon": "push"</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/pla02_grimoire_pages.json:110` | <code>"Charge a card with the seal in the upper right, E, or the controller's right stick. A charged card glows until you play that card or your turn ends. Pay the Empower cost after the card resolves. Extra Time delays your next turn. Block does not prevent a Health cost. An Exhaust cost removes this card for the rest of combat."</code> | <code>"Charge a card with the seal in the upper right, E, or the controller's right stick. A charged card glows until you play that card or your turn ends. Pay the Empower cost after the card resolves. Extra Time delays your next turn. Block does not prevent Health lost to an Empower cost. An Exhaust cost removes this card for the rest of combat."</code> | Round 2 §1, filling the round-1 Grimoire topic placeholders and proving the diagram |
| `tests/fixtures/pla02_grimoire_pages.json:183` | <code>"After each Vaeloryx turn, Gust Pushes each unit 1 tile, then turns a quarter clockwise. Vaeloryx retreats before Eye of the Storm. Leave the area or move closer to take less damage."</code> | <code>"After each Vaeloryx turn, Gust Pushes each unit 1 tile, then turns a quarter clockwise. Vaeloryx moves away before Eye of the Storm. Leave the area or move closer to take less damage."</code> | Round 2 §1, filling the round-1 Grimoire topic placeholders and proving the diagram |
| `tests/fixtures/pla02_grimoire_pages.json:317` | <code>"Earth cards leave Rubble, raise terrain and give Stoneskin."</code> | <code>"Earth cards leave Rubble, raise Outcrops and give Stoneskin."</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/fixtures/pla02_grimoire_pages.json:339` | <code>"A one-use card from your item slots.",</code><br><code>"An Item from either of your 2 slots joins your deck and has Consume."</code> | <code>"A one-use card from your item slots; gone for the run once used."</code> | Identity 2 and authored Item text, canonical art and kept face marker |
| `tests/fixtures/pla06_ice_copy.json:267` | <code>"panels": [</code><br><code>{</code><br><code>"title": "Cleanse",</code><br><code>"text": "Remove Immobilize and Shock from yourself."</code><br><code>}</code><br><code>]</code> | <code>"panels": [],</code><br><code>"absent_titles": ["Cleanse"],</code><br><code>"rule_sentence": "Remove Immobilize and Shock from yourself."</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/fixtures/txt20_rules_copy.json:361` | <code>"Vaeloryx retreats before Eye of the Storm. Leave the area or move closer to take less damage."</code> | <code>"Vaeloryx moves away before Eye of the Storm. Leave the area or move closer to take less damage."</code> | Round 2 §1, filling the round-1 Grimoire topic placeholders and proving the diagram |
| `tests/glossary_test.gd:89` | <code>elif key in ["surface_consume", "quicken", "next_attack"]:</code> | <code>elif key in ["surface_consume", "quicken", "next_attack", "skate", "fireproof"]:</code> | Identity 6, remove Expend art and keep explicit removal copy |
| `tests/glossary_test.gd:127` | <code>_expect(Glossary.ids_in_text("@icon(empower) Health Cost; @icon(empower) Follow-up; @icon(health)") == ["empower", "health_cost", "follow_up", "health"], "Token and keyword first appearance with overlap/dedup")</code> | <code>_expect(Glossary.ids_in_text("@icon(empower) Health; @icon(empower) Follow-up; @icon(health)") == ["empower", "health", "follow_up"], "Token and keyword first appearance with overlap/dedup")</code> | Identity 3, exact merged word, art or topic |
| `tests/glossary_test.gd:132` | <code>_expect(Glossary.ids_in_text("Time @icon(consume) Swap") == ["time", "consume", "swap"], "Authored keywords and explicit tokens still resolve")</code> | <code>_expect(Glossary.ids_in_text("Time @icon(item) Swap") == ["time", "item", "swap"], "Authored keywords and explicit tokens still resolve")</code> | Identity 2 and authored Item text, canonical art and kept face marker |
| `tests/glossary_test.gd:141` | <code>_expect(ActionIcons.token_tooltip(ActionIcons.token_for("health_cost", "−1")).ends_with("Lose 1 Health."), "A signed cost displays the amount lost")</code> | <code>_expect(ActionIcons.token_tooltip(ActionIcons.health_loss_token(1)) == "Health\nLose 1 Health.", "A signed cost displays the amount lost")</code> | Identity 3, exact merged word, art or topic |
| `tests/glossary_test.gd:202` | <code>_expect(stack.visible and stack.entry_icon_keys() == ["relic", "health_cost", "stoneskin", "health", "empower"], "Hover displays relic plus deduplicated definitions")</code> | <code>_expect(stack.visible and stack.entry_icon_keys() == ["relic", "health", "stoneskin", "empower"], "Hover displays relic plus deduplicated definitions")</code> | Identity 3, exact merged word, art or topic |
| `tests/glossary_test.gd:424` | <code>_expect(stack.visible and stack.entry_count() == 5, "Production owned hover wired")</code> | <code>_expect(stack.visible and stack.entry_icon_keys() == ["relic", "health", "stoneskin", "empower"], "Production owned hover shows exactly the relic and three concepts after Health Cost merges")</code> | Identity 3, exact merged word, art or topic |
| `tests/glossary_test.gd:456` | <code>_expect(stack.visible and stack.entry_count() == 4, "Production choice hover shows only glossary panels")</code> | <code>_expect(stack.visible and stack.entry_icon_keys() == ["health", "stoneskin", "empower"], "Production choice hover shows exactly three glossary concepts after Health Cost merges")</code> | Identity 3, exact merged word, art or topic |
| `tests/grimoire_search_probe.gd:108` | <code>await _set_query(instance, input, "heath c")</code> | <code>await _set_query(instance, input, "heath t")</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/grimoire_search_probe.gd:109` | <code>_expect(str(instance.get("_grimoire_selected_entry")) == "keyword:health_cost", "A one-character second token should keep Health Cost visible while typing through a small first-token typo")</code> | <code>_expect(str(instance.get("_grimoire_selected_entry")) == "keyword:health", "A one-character second token should keep Health visible while typing through a small first-token typo")</code> | Identity 3, exact merged word, art or topic |
| `tests/run_tests.gd:431` | <code>_assert(zekarion_entries.has("combat:lightning_strikes"), "Zekarion lightning strikes should unlock a mechanic entry")</code> | <code>_assert(zekarion_entries.has("keyword:marked") and not zekarion_entries.has("combat:lightning_strikes"), "Zekarion lightning strikes unlock the shared Marked entry")</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/run_tests.gd:4828` | <code>_assert(str((cost_row[1] as Dictionary).get("icon", "")) == "health_cost", "Health costs should use the health-cost token")</code> | <code>_assert((cost_row[1] as Dictionary).get("icon") == "health" and ActionIcons.token_tooltip(cost_row[1]) == "Health\nLose 1 Health.", "Health costs use the shared Health token with the exact loss sentence")</code> | Identity 3, exact merged word, art or topic |
| `tests/run_tests.gd:4830` | <code>_assert(consume_cost_rows.size() == 1 and str(((consume_cost_rows[0] as Array)[0] as Dictionary).get("icon", "")) == "consume", "Consumable item cards should show a one-use cost icon")</code> | <code>_assert(consume_cost_rows.size() == 1 and consume_cost_rows[0][0].get("icon") == "item" and consume_cost_rows[0][0].get("value") == "Consume.", "Consumable item cards show the Item art and Consume marker")</code> | Identity 2 and authored Item text, canonical art and kept face marker |
| `tests/run_tests.gd:4833` | <code>_assert(ActionIcons.tooltip("consume") == "Consume\nThis item leaves your deck for the rest of the run once played.", "Consume cost tooltip should describe one-time item use")</code> | <code>_assert(ActionIcons.tooltip("item") == "Item\nA one-use card from your item slots; gone for the run once used.", "Item tooltip describes one-time item use")</code> | Identity 2 and authored Item text, canonical art and kept face marker |
| `tests/short_card_tooltips_test.gd:7` | New witness | <code>const Data = preload("res://scripts/game_data.gd")</code><br><code>const Icons = preload("res://scripts/action_icon_library.gd")</code><br><code>const VRB02_COPY: String = "res://tests/fixtures/vrb02_glossary.json"</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/short_card_tooltips_test.gd:26` | New witness | <code>var _vrb02: Dictionary</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/short_card_tooltips_test.gd:59` | New witness | <code>_vrb02 = JSON.parse_string(FileAccess.get_file_as_string(VRB02_COPY))</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/short_card_tooltips_test.gd:68` | <code># Burst; Groundsplit (the terrain_burst entry) is taught by Craghide.</code> | <code># Burst; Groundsplit now shares Burst.</code> | Identity 3, exact merged word, art or topic |
| `tests/short_card_tooltips_test.gd:73` | <code>pla04_encounters["craghide"] = {"combat": {"enemies": [{"type": "craghide"}]}, "unlocks": ["terrain_burst", "outcrop"]}</code><br><code>(_expectations["triggers"] as Dictionary)["terrain_burst"] = "craghide"</code> | <code>pla04_encounters["craghide"] = {"combat": {"enemies": [{"type": "craghide"}]}, "unlocks": ["burst"]}</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/short_card_tooltips_test.gd:77` | <code>_expect(Glossary.all_entries().size() == 125, "Final glossary contains all 125 live entries")</code> | <code># 125 minus the twelve merge sources and eight plain-sentence ids in the</code><br><code># vrb02_glossary fixture (including surface_relocate).</code><br><code>_expect(Glossary.all_entries().size() == 105, "Final glossary contains exactly 105 live entries")</code><br><code>_test_vrb02_entries(entry_map)</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/short_card_tooltips_test.gd:116` | New witness | <code>superseding["item"] = _vrb02["item_definition"]</code><br><code>superseding["element_earth"] = _vrb02["earth_definition"]</code> | Identity 2 and authored Item text, canonical art and kept face marker |
| `tests/short_card_tooltips_test.gd:122` | New witness | <code>if _is_vrb02_removed(id):</code><br><code># The canonical body and the old link are verified independently.</code><br><code>var old_topic: String = _expectations["owners"][id]</code><br><code>if id in ["gale_force", "cinder_marks", "raise_terrain"]:</code><br><code>_expect(entry_map[old_topic]["body"] == pla02_pages[old_topic], "Retained combat topic uses the approved rules: " + old_topic)</code><br><code>elif id == "lightning_strikes":</code><br><code>_expect(not entry_map.has(old_topic) and Grimoire.entry_def(old_topic).get("id") == "keyword:marked", "The former Lightning Strikes combat link redirects to Marked")</code><br><code>else:</code><br><code>_expect(not entry_map.has(old_topic), "Removed topic is absent: " + old_topic)</code><br><code>continue</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/short_card_tooltips_test.gd:136` | New witness | <code>elif id == "truesight":</code><br><code>_expect(Glossary.lookup(id).get("id") == "vision" and Grimoire.normalize_entry_ids(["keyword:truesight"]) == ["keyword:vision"], "Truesight resolves to the shared Vision glossary and discovery")</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/short_card_tooltips_test.gd:184` | New witness | <code>func _is_vrb02_removed(term: String) -&gt; bool:</code><br><code>return term == "surface_relocate" or _vrb02["merges"].has(term) or _vrb02["plain_cards"].has(term)</code><br><code>func _test_vrb02_entries(entry_map: Dictionary) -&gt; void:</code><br><code>for old: String in _vrb02["merges"]:</code><br><code>var expected: Array = _vrb02["merges"][old]</code><br><code>var canonical: Dictionary = Glossary.lookup(old)</code><br><code>var old_id: String = "keyword:" + old</code><br><code>_expect(not entry_map.has(old_id) and Glossary.all_entries().all(func(entry: Dictionary) -&gt; bool: return entry["id"] != old), "No separate glossary entry or page for " + old)</code><br><code>_expect(canonical.get("id") == expected[0] and canonical.get("icon") == expected[0] and canonical.get("name") == expected[2], "Legacy id resolves to the exact glossary name and art: " + old)</code><br><code>_expect(Grimoire.entry_def(old_id).get("id") == expected[1] and Grimoire.entry_def(old_id).get("icon") == expected[0], "Legacy Grimoire link resolves to the exact page and art: " + old)</code><br><code>_expect(Grimoire.normalize_entry_ids([old_id]) == [expected[1]], "Saved discovery normalizes to the exact canonical page: " + old)</code><br><code>for old: String in _vrb02["plain_cards"].keys() + ["surface_relocate"]:</code><br><code>var old_id: String = "keyword:" + old</code><br><code>_expect(not entry_map.has(old_id) and Glossary.lookup(old).is_empty() and Grimoire.normalize_entry_ids([old_id]).is_empty(), "Plain-sentence term has no glossary, page, or loaded discovery: " + old)</code><br><code>if old == "surface_relocate":</code><br><code>var tokens: Array = Icons.tokens_for_action({"type": old})</code><br><code>_expect(tokens == [Icons.rules_text_token(_vrb02["relocate_sentence"])], "Relocate displays the exact plain sentence without an icon")</code><br><code>else:</code><br><code>var witness: Array = _vrb02["plain_cards"][old]</code><br><code>_expect(Icons.card_rules_text(Data.card_def(witness[0])) == witness[1], "Exact source card sentence replaces " + old)</code><br><code>_expect(Glossary.definition("consume") == _vrb02["item_definition"], "Legacy Consume link exposes the full Item definition")</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/short_card_tooltips_test.gd:211` | <code>if term in RETIRED_TERMS: continue</code> | <code>if term in RETIRED_TERMS or _is_vrb02_removed(term): continue</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/short_card_tooltips_test.gd:214` | <code>var icon: Variant = glossary["icon"]</code> | <code>var icon: Variant = glossary.get("icon")</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/short_card_tooltips_test.gd:219` | <code>_expect(entry.has("icon") and entry.get("icon") == icon, "New entry uses its approved icon, including explicit null: " + term)</code> | <code>_expect(glossary.has("icon") and entry.has("icon") and entry.get("icon") == icon, "New entry uses its approved icon, including explicit null: " + term)</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/short_card_tooltips_test.gd:236` | <code>var entry_map: Dictionary = Grimoire.entry_map()</code> | New witness | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/short_card_tooltips_test.gd:242` | <code>_expect((_expectations["new_terms"] as Array).size() == 38, "Discovery regression covers all 38 retained entries")</code><br><code>_expect(triggers.size() == 28, "Each discovered term has a hand-written trigger fixture")</code> | <code># The 38-row source loses skate, fireproof, surface_convert, illusion_swap,</code><br><code># terrain_burst, detonate_cinders, guard_ally, heal_ally and turns.</code><br><code># Turns was default, so the other eight also leave the trigger table.</code><br><code>_expect((_expectations["new_terms"] as Array).filter(func(term: String) -&gt; bool: return not _is_vrb02_removed(term)).size() == 29, "Discovery fixture has 29 terms after the nine vrb-02 cuts")</code><br><code>_expect(triggers.keys().filter(func(term: String) -&gt; bool: return not _is_vrb02_removed(term)).size() == 20, "The eight retired triggers leave 20 source fixtures")</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/short_card_tooltips_test.gd:248` | <code>if term in RETIRED_TERMS: continue</code> | <code>if term in RETIRED_TERMS or _is_vrb02_removed(term): continue</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/short_card_tooltips_test.gd:250` | <code>var entry: Dictionary = entry_map[id]</code> | <code>var entry: Dictionary = Grimoire.entry_def(id)</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/short_card_tooltips_test.gd:277` | <code>if term not in RETIRED_TERMS: expected.append(_entry_id(term))</code> | <code>if term in RETIRED_TERMS: continue</code><br><code>if _is_vrb02_removed(term):</code><br><code>if _vrb02["merges"].has(term):</code><br><code>var target: String = _vrb02["merges"][term][1]</code><br><code>if target in ["combat:swap", "keyword:burst"]:</code><br><code>expected.append(target)</code><br><code>continue</code><br><code>expected.append(_entry_id(term))</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/short_card_tooltips_test.gd:303` | <code>if term in RETIRED_TERMS: continue</code> | <code>if term in RETIRED_TERMS or _is_vrb02_removed(term): continue</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/short_card_tooltips_test.gd:305` | New witness | <code>if ids.has("combat:swap"): result.append("combat:swap")</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/battlefield_rules_suite.gd:64` | <code>expect.call(IntentRows.tokens(state, unit, intent) == [original_token, Icons.token_for("lightning_strikes", int(original_dials["damage"]), "neutral", instance["sentence"]), Icons.text_token("each Electrified tile")], "Storm row reads installed dials and sentence before the half-health switch")</code> | <code>expect.call(IntentRows.tokens(state, unit, intent) == [original_token, Icons.token_for("marked", int(original_dials["damage"]), "neutral", instance["sentence"]), Icons.text_token("each Electrified tile")], "Storm row reads installed dials and sentence before the half-health switch")</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/battlefield_rules_suite.gd:70` | <code>expect.call(IntentRows.tokens(state, unit, intent) == [half_health_token, Icons.token_for("lightning_strikes", INTENT_ROW_DAMAGE, "neutral", instance["at_half_health"]["sentence"]), Icons.text_token("each Electrified tile")], "Storm row reads merged half-health damage and sentence")</code> | <code>expect.call(IntentRows.tokens(state, unit, intent) == [half_health_token, Icons.token_for("marked", INTENT_ROW_DAMAGE, "neutral", instance["at_half_health"]["sentence"]), Icons.text_token("each Electrified tile")], "Storm row reads merged half-health damage and sentence")</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/card_keywords_suite.gd:497` | <code>expect.call(empower_segment.size() == 3 and str((empower_segment[1] as Dictionary).get("icon", "")) == "health_cost", "The hand shows the Empower segment with its health cost")</code> | <code>expect.call(empower_segment.size() == 3 and str((empower_segment[1] as Dictionary).get("icon", "")) == "health", "The hand shows the Empower segment with its health cost")</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/card_keywords_w3_suite.gd:501` | <code>expect.call(not quicken_row.is_empty() and str((quicken_row[0] as Dictionary).get("icon", "")) == "quicken", "Quicken renders with its own icon")</code> | <code>expect.call(not quicken_row.is_empty() and quicken_row == [ActionIcons.rules_text_token("Your next card this turn costs 2 less Time.").merged({"face_numeric_caption": true, "face_values": {"quicken_amount": 2}})], "The Time discount renders the exact plain sentence without art")</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/suites/card_keywords_w3_suite.gd:503` | <code>expect.call(next_row.size() &gt;= 2 and str((next_row[0] as Dictionary).get("icon", "")) == "next_attack", "Next-attack buffs render their bonus and element")</code> | <code>expect.call(next_row.size() == 1 and next_row[0].get("kind") == "rules_text" and next_row[0].get("icon", "") == "" and next_row[0].get("value") == "Your next Lightning attack this turn gains Chain 1.", "The next attack renders the element and Chain amount in the exact plain sentence")</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/suites/card_keywords_w3_suite.gd:506` | <code>expect.call(ActionIcons.action_icon_key({"type": key}) == key, "%s action type resolves through ACTION_ICON_ALIASES" % key)</code> | <code>expect.call(ActionIcons.action_icon_key({"type": key}) == ("" if key in ["quicken", "next_attack"] else key), "%s action type resolves through ACTION_ICON_ALIASES" % key)</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/suites/card_keywords_w3_suite.gd:513` | <code>expect.call(thorn_rows.size() == 2 and thorn_cost_row.size() == 2 and str((thorn_cost_row[0] as Dictionary).get("icon", "")) == "rite" and str((thorn_cost_row[1] as Dictionary).get("icon", "")) == "health_cost" and str((thorn_cost_row[1] as Dictionary).get("value", "")) == "−2", "A Rite card leads with a labelled Rite keyword row and its health cost")</code> | <code>expect.call(thorn_rows.size() == 2 and thorn_cost_row.size() == 2 and str((thorn_cost_row[0] as Dictionary).get("icon", "")) == "rite" and str((thorn_cost_row[1] as Dictionary).get("icon", "")) == "health" and (thorn_cost_row[1] as Dictionary).get("display_value") == "−2" and ActionIcons.token_tooltip(thorn_cost_row[1]) == "Health\nLose 2 Health.", "A Rite card leads with a labelled Rite keyword row and its health cost")</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/card_keywords_w3_suite.gd:518` | <code>expect.call(ActionIcons.card_rules_text(thorn_card).ends_with("Health cost 2."), "Rite rules text keeps the health cost")</code> | <code>expect.call(ActionIcons.card_rules_text(thorn_card).ends_with("Lose 2 Health."), "Rite rules text keeps the health cost")</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/card_keywords_w3_suite.gd:549` | <code>expect.call(not _token_with_icon(rite_rows, "rite").is_empty() and str(_token_with_icon(rite_rows, "health_cost").get("value", "")) == "−2" and rite_rows.size() == 2 and str(((rite_rows[1] as Array)[0] as Dictionary).get("value", "")).begins_with("Enemies that hit you"), "A Rite card in hand shows its Rite keyword and health cost, then its rules text")</code> | <code>expect.call(not _token_with_icon(rite_rows, "rite").is_empty() and str(_token_with_icon(rite_rows, "health").get("display_value", "")) == "−2" and rite_rows.size() == 2 and str(((rite_rows[1] as Array)[0] as Dictionary).get("value", "")).begins_with("Enemies that hit you"), "A Rite card in hand shows its Rite keyword and health cost, then its rules text")</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/card_mechanics_surfaces_suite.gd:842` | <code>expect.call(not ActionIcons.action_icon_key(action).is_empty(), "%s resolves through ACTION_ICON_ALIASES" % str(action.get("type", "")))</code> | <code>expect.call(ActionIcons.action_icon_key(action) == {"surface_adjacent_enemies": "", "convert_surface": "", "discharge": "burst", "all_enemies": "", "meteor_marks": "marked"}[action["type"]], "%s resolves to the approved art key or no standalone identity" % action["type"])</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/suites/card_mechanics_surfaces_suite.gd:844` | <code>expect.call(ActionIcons.action_icon_key({"type": "meteor_marks"}) == "cinder_marks", "Meteorfall shares the dragon Meteorfall identity")</code> | <code>expect.call(ActionIcons.action_icon_key({"type": "meteor_marks"}) == "marked" and ActionIcons.label("marked") == "Marked", "Meteorfall uses the shared Marked identity")</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/card_mechanics_surfaces_suite.gd:845` | <code>for pair: Array in [["convert_surface", "surface_convert"], ["discharge", "burst"], ["all_enemies", "all_enemies"]]:</code> | <code>for pair: Array in [["convert_surface", ""], ["discharge", "burst"], ["all_enemies", ""]]:</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/suites/card_mechanics_surfaces_suite.gd:846` | <code>expect.call(ActionIcons.action_icon_key({"type": pair[0]}) == pair[1], "%s uses its purpose-built %s icon" % [pair[0], pair[1]])</code> | <code>expect.call(ActionIcons.action_icon_key({"type": pair[0]}) == pair[1], "%s uses the exact %s standalone identity" % [pair[0], pair[1]])</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/suites/card_mechanics_surfaces_suite.gd:857` | <code>expect.call(not _token_with_icon(consume_rows, "surface_consume").is_empty(), "Consume riders render a Consume Surface token")</code> | <code>expect.call(_token_with_icon(consume_rows, "surface_consume").is_empty() and consume_rows[0].back().get("kind") == "rules_text" and consume_rows[0].back().get("value") == "Remove the Fire on the target's tile.", "Ground removal has no Expend art and displays the exact removal sentence")</code> | Identity 6, remove Expend art and keep explicit removal copy |
| `tests/suites/card_mechanics_surfaces_suite.gd:874` | <code>expect.call(GrimoireLibrary.entry_ids_for_card_def(GameData.card_def("white_silence")).has("combat:sweeping_strikes"), "Selector cards unlock Sweeping Strikes")</code> | <code>expect.call(not GrimoireLibrary.entry_ids_for_card_def(GameData.card_def("white_silence")).has("combat:sweeping_strikes") and ActionIcons.card_rules_text(GameData.card_def("white_silence")) == "Deal 8 and Stagger 6 to each enemy you can see on Ice.", "White Silence states the selector verbatim without unlocking Sweeping Strike")</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/suites/card_mechanics_surfaces_suite.gd:877` | <code>for entry_id: String in ["combat:surface_techniques", "combat:sweeping_strikes"]:</code> | <code>expect.call(GrimoireLibrary.entry_map().has("combat:surface_techniques"), "Surface Techniques still exists in the Grimoire")</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/suites/card_mechanics_surfaces_suite.gd:878` | <code>expect.call(GrimoireLibrary.entry_map().has(entry_id), "%s exists in the grimoire" % entry_id)</code> | <code>expect.call(not GrimoireLibrary.entry_map().has("combat:sweeping_strikes") and ActionIcons.card_rules_text(GameData.card_def("stoke")) == "Deal 2 to each enemy you can see. On Fire: +3 damage.", "The Sweeping Strike article is gone and Stoke states the target and damage")</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/suites/card_mechanics_surfaces_suite.gd:884` | <code>expect.call(int(_token_with_icon(stoke_display.get("summary_rows", []) as Array, "all_enemies").get("value", 0)) == 3, "The hand row shows the selector damage")</code> | <code>expect.call(int(_token_with_icon(stoke_display.get("summary_rows", []) as Array, "ranged").get("value", 0)) == 3 and _token_with_icon(stoke_display["summary_rows"], "all_enemies").is_empty(), "The hand row shows Ranged 3 with no Sweeping Strike badge")</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/suites/card_mechanics_surfaces_suite.gd:888` | <code>expect.call(not _token_with_icon(meteor_display.get("summary_rows", []) as Array, "cinder_marks").is_empty(), "The hand row shows the Meteorfall mark")</code> | <code>expect.call(not _token_with_icon(meteor_display.get("summary_rows", []) as Array, "marked").is_empty(), "The hand row shows Meteorfall with the Marked badge")</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/card_mechanics_surfaces_suite.gd:896` | <code>expect.call(str(scene.call("_action_step_action_name", meteor)) == "Cinder Marks" and str(scene.call("_action_step_action_name", _action(engine, "w4a_fx_discharge"))) == "Burst", "Action context names the new steps")</code> | <code>expect.call(str(scene.call("_action_step_action_name", meteor)) == "Marked" and str(scene.call("_action_step_action_name", _action(engine, "w4a_fx_discharge"))) == "Burst", "Action context names the new steps")</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/card_pool_overhaul_suite.gd:174` | <code>expect.call(tokens.size() == 2 and str((tokens[0] as Dictionary).get("icon", "")) == "raise_terrain" and (tokens[0] as Dictionary).get("value") == 3 and str((tokens[1] as Dictionary).get("icon", "")) == "range" and (tokens[1] as Dictionary).get("value") == 3, "Outcrop rows show health then placement range")</code> | <code>expect.call(tokens.size() == 2 and str((tokens[0] as Dictionary).get("icon", "")) == "outcrop" and (tokens[0] as Dictionary).get("value") == 3 and str((tokens[1] as Dictionary).get("icon", "")) == "range" and (tokens[1] as Dictionary).get("value") == 3, "Outcrop rows show health then placement range")</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/suites/card_pool_overhaul_suite.gd:175` | <code>expect.call(ActionIcons.action_icon_key(raise) == "raise_terrain", "Outcrops use the Raise Terrain identity")</code> | <code>expect.call(ActionIcons.action_icon_key(raise) == "outcrop" and ActionIcons.label("outcrop") == "Outcrop", "Outcrops use the Outcrop identity")</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/suites/card_pool_overhaul_suite.gd:483` | <code>expect.call(str((tokens[0] as Dictionary).get("icon", "")) == "raise_terrain" and tokens.any(func(token: Dictionary) -&gt; bool: return str(token.get("kind", "")) == "aoe_pattern"), "The outcrop row shows outcrop health and its line pattern")</code> | <code>expect.call(str((tokens[0] as Dictionary).get("icon", "")) == "outcrop" and tokens.any(func(token: Dictionary) -&gt; bool: return str(token.get("kind", "")) == "aoe_pattern"), "The outcrop row shows outcrop health and its line pattern")</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/suites/card_pool_overhaul_suite.gd:558` | <code>"blood_price": ["keyword:empower", "keyword:health_cost"],</code> | <code>"blood_price": ["keyword:empower", "keyword:health"],</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/card_pool_overhaul_suite.gd:566` | <code>"whetstone": ["keyword:consume", "keyword:pierce"],</code> | <code>"whetstone": ["keyword:item", "keyword:pierce"],</code> | Identity 2 and authored Item text, canonical art and kept face marker |
| `tests/suites/card_pool_overhaul_suite.gd:567` | <code>"thorn_crown_pact": ["keyword:rite", "keyword:retaliate", "keyword:health_cost"],</code> | <code>"thorn_crown_pact": ["keyword:rite", "keyword:retaliate", "keyword:health"],</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/card_pool_overhaul_suite.gd:668` | <code>expect.call(terms.map(func(segment: Dictionary) -&gt; String: return str(segment["term"])) == ["rite", "health_cost", "retaliate"], "Thorn Crown Pact shows Rite, Health cost and Retaliate in the hand sentence")</code> | <code>expect.call(terms.map(func(segment: Dictionary) -&gt; String: return str(segment["term"])) == ["rite", "health", "retaliate"], "Thorn Crown Pact shows Rite, Health and Retaliate in the hand sentence")</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/card_pool_overhaul_suite.gd:675` | <code>health_shown = health_shown or str((token_var as Dictionary).get("icon", "")) == "health_cost"</code> | <code>health_shown = health_shown or str((token_var as Dictionary).get("icon", "")) == "health"</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/card_pool_overhaul_suite.gd:752` | <code>"stoke": ["combat:sweeping_strikes"],</code> | <code>"stoke": ["keyword:surface_fire"],</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/suites/card_pool_overhaul_suite.gd:760` | <code>"threadbare_guard": ["combat:cleanse", "keyword:block"],</code> | <code>"threadbare_guard": ["keyword:draw", "keyword:block"],</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/suites/card_pool_overhaul_suite.gd:763` | <code>"empty_husk": ["keyword:illusion"],</code> | <code>"empty_husk": ["combat:swap"],</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/card_pool_overhaul_suite.gd:776` | New witness | <code>for removed: Array in [["stoke", "combat:sweeping_strikes", "Deal 2 to each enemy you can see. On Fire: +3 damage."], ["threadbare_guard", "combat:cleanse", "Remove Immobilize and Shock from yourself. Gain 4 Block and Draw 1."]]:</code><br><code>expect.call(not Grimoire.entry_ids_for_card_ids([removed[0]]).has(removed[1]) and ActionIcons.card_rules_text(GameData.card_def(removed[0])) == removed[2], "%s uses its exact card sentence and no retired topic" % removed[0])</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/suites/dragon_feedback1_suite.gd:9` | New witness | <code>const PatternText = preload("res://scripts/pattern_text.gd")</code><br><code>const Grimoire = preload("res://scripts/grimoire_library.gd")</code><br><code>const Inspection = preload("res://scripts/pre_battle_inspection_view.gd")</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/suites/dragon_feedback1_suite.gd:21` | New witness | <code>_eye_of_the_storm_help(expect)</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/suites/dragon_feedback1_suite.gd:80` | <code>expect.call(preload("res://scripts/glossary.gd").definition("gale_force") == "This enemy damages you and your Illusions on Marked tiles, then Pushes you 1 tile away.", "F2 Hollow Gale tooltip is verbatim and matches its own Push 1")</code> | New witness | Identity 3, exact merged word, art or topic |
| `tests/suites/dragon_feedback1_suite.gd:88` | New witness | <code>expect.call(preload("res://scripts/glossary.gd").lookup("gale_force").get("id") == "push" and tokens.any(func(token: Dictionary) -&gt; bool: return token.get("icon") == "push" and Icons.token_tooltip(token) == "Push\nMove the target 1 tile straight away from the source, causing a Collision if blocked."), "Hollow Gale uses the shared Push identity and exact tooltip")</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/dragon_feedback1_suite.gd:95` | New witness | <code>static func _eye_of_the_storm_help(expect: Callable) -&gt; void:</code><br><code>var eye_copy: String = "Vaeloryx moves away before Eye of the Storm. Leave the area or move closer to take less damage."</code><br><code>var gust_copy: String = "After each Vaeloryx turn, Gust Pushes each unit 1 tile, then turns a quarter clockwise. "</code><br><code>var full_copy: String = gust_copy + eye_copy</code><br><code>var late_copy: String = gust_copy + "At half Health, Gust Pushes 2 tiles. After Vaeloryx moves away, move closer to take less damage from Eye of the Storm."</code><br><code>var diagram: String = "@pattern(ring_2:5) "</code><br><code>expect.call(PatternText.display_rules(full_copy) == diagram + full_copy and PatternText.display_rules(late_copy) == diagram + late_copy, "Both whole-line Vaeloryx pattern lookups bind to the approved ring and text")</code><br><code>var entry: Dictionary = Grimoire.entry_def("combat:hollow_gale")</code><br><code>var grimoire := RichTextLabel.new()</code><br><code>var page_text: String = preload("res://scripts/input_wording.gd").grimoire_body(entry, false)</code><br><code>preload("res://scripts/inline_icon_text.gd").apply_to(grimoire, page_text)</code><br><code>expect.call(grimoire.get_parsed_text().contains(full_copy) and grimoire.get_meta("inline_pattern_count") == 2, "Vaeloryx's Grimoire renders both existing diagrams with the exact new Eye sentence")</code><br><code>grimoire.free()</code><br><code>var enemy: Dictionary = Data.enemy_def("vaeloryx")</code><br><code>var intent: Dictionary = {}</code><br><code>for move: Dictionary in enemy["intents"]:</code><br><code>if move["id"] == "eye_of_storm": intent = move</code><br><code>var host: Node = preload("res://scripts/run_scene.gd").new()</code><br><code>var row: Control = Inspection.build_move(host, intent, enemy)</code><br><code>expect.call(row.tooltip_text.split("\n").has(diagram + eye_copy), "Eye of the Storm intent help uses the authored sentence with the ring diagram")</code><br><code>var popup: Control = row.call("_make_custom_tooltip", row.tooltip_text)</code><br><code>var found: bool = false</code><br><code>if popup != null:</code><br><code>for label: RichTextLabel in popup.find_children("*", "RichTextLabel", true, false):</code><br><code>if label.get_meta("inline_pattern_count", 0) == 1 and label.get_parsed_text().contains(eye_copy):</code><br><code>found = true</code><br><code>popup.free()</code><br><code>expect.call(found, "The actual Eye of the Storm tooltip renders the ring with the exact sentence")</code><br><code>row.free()</code><br><code>host.free()</code> | Round 2 §1, filling the round-1 Grimoire topic placeholders and proving the diagram |
| `tests/suites/fix_03_suite.gd:107` | <code>result.append({"name": "lightning_strikes", "tokens": Icons.tokens_for_action({"type": "lightning_strikes", "damage": 3, "count": 4}), "icon": "lightning_strikes"})</code> | <code>result.append({"name": "lightning_strikes", "tokens": Icons.tokens_for_action({"type": "lightning_strikes", "damage": 3, "count": 4}), "icon": "marked"})</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/glossary_coverage_suite.gd:9` | <code>const CONTEXTUAL_ART: Array = ["surface_consume", "quicken", "next_attack"]</code> | <code>const CONTEXTUAL_ART: Array = ["surface_consume", "quicken", "next_attack", "skate", "fireproof"]</code> | Identity 6, remove Expend art and keep explicit removal copy |
| `tests/suites/glossary_coverage_suite.gd:40` | <code>var text_only: bool = id in ["wait", "turns", "ice_pillar", "movement", "item", "outcrop"]</code> | <code>var text_only: bool = id in ["wait", "ice_pillar", "movement"]</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/suites/glossary_coverage_suite.gd:42` | New witness | <code>if id in ["item", "outcrop"]:</code><br><code>_expect(icon == id, "Shared identity uses the canonical art key: " + id)</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/suites/illusion_terrain_suite.gd:736` | <code>for pair: Array in [["burst_terrain", "burst"], ["illusion_swap", "illusion_swap"], ["destroy_illusion", "burst"]]:</code> | <code>for pair: Array in [["burst_terrain", "burst"], ["illusion_swap", "swap"], ["destroy_illusion", "burst"]]:</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/illusion_terrain_suite.gd:742` | <code>expect.call(_row_has_icon(spine_row, "raise_terrain") and not _row_has_icon(spine_row, "terrain_burst"), "Worldspine shows the shared Raise Terrain row")</code> | <code>expect.call(_row_has_icon(spine_row, "outcrop") and not _row_has_icon(spine_row, "terrain_burst"), "Worldspine shows the shared Outcrop row")</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/suites/illusion_terrain_suite.gd:750` | <code>expect.call(GrimoireLibrary.entry_ids_for_card_def(GameData.card_def("w4c_fx_empty_husk")).has("keyword:illusion"), "Swap cards unlock the Illusion entry")</code> | <code>expect.call(GrimoireLibrary.entry_ids_for_card_def(GameData.card_def("w4c_fx_empty_husk")).has("combat:swap"), "Swap cards unlock the Swap entry")</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/suites/maneuver_suite.gd:579` | <code>expect.call(not key.is_empty() and ActionIcons.KEYWORDS.has(key), "%s maps to a registered icon" % action_type)</code> | <code>expect.call(key.is_empty() if action_type == "cleanse" else (not key.is_empty() and ActionIcons.KEYWORDS.has(key)), "%s resolves to no card icon for the plain rule or to its registered icon" % action_type)</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/suites/maneuver_suite.gd:580` | <code>for pair: Array in [["swap", "swap"], ["cleanse", "cleanse"], ["stagger", "stagger"]]:</code> | <code>for pair: Array in [["swap", "swap"], ["cleanse", ""], ["stagger", "stagger"]]:</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/suites/maneuver_suite.gd:592` | <code>expect.call(badge_icons == ["immobilize", "anchored", "skate", "fireproof"], "Player stance badges share the card-row self_flag icons")</code> | <code>expect.call(badge_icons == ["immobilize", "anchored", "skate", "fireproof"], "Player stance badges retain their exact paintings")</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/suites/maneuver_suite.gd:594` | <code>expect.call(skate_row.size() == 1 and str((skate_row[0] as Dictionary).get("icon", "")) == "skate", "A self_flag row is its purpose-built icon alone, with no placeholder label")</code> | <code>expect.call(skate_row.size() == 1 and skate_row[0] == ActionIcons.rules_text_token("This turn Ice costs you no Movement and doesn't Expose you."), "Skate uses its exact plain sentence without a separate row icon")</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/suites/maneuver_suite.gd:616` | <code>for pair: Array in [["w4b_changing_winds", "combat:swap"], ["w4b_skate", "combat:stances"], ["w4b_unpick", "combat:cleanse"], ["petrify", "keyword:stagger"], ["w4b_crystal_mantle", "combat:crystal_armor"], ["w4b_shrug_off", "keyword:stoneskin"], ["w4b_cinder_trail", "keyword:surface_fire"], ["w4b_squall", "combat:area_force"]]:</code> | <code>for pair: Array in [["w4b_changing_winds", "combat:swap"], ["w4b_skate", "combat:stances"], ["petrify", "keyword:stagger"], ["w4b_crystal_mantle", "combat:crystal_armor"], ["w4b_shrug_off", "keyword:stoneskin"], ["w4b_cinder_trail", "keyword:surface_fire"], ["w4b_squall", "combat:area_force"]]:</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/maneuver_suite.gd:622` | New witness | <code>var unpick: Dictionary = GameData.card_def("w4b_unpick")</code><br><code>var rows: Array = ActionIcons.rows_for_card(unpick)</code><br><code>var plain: Dictionary = ActionIcons.rules_text_token("Remove Immobilize and Shock from yourself.")</code><br><code>expect.call(not GrimoireLibrary.entry_ids_for_card_def(unpick).has("combat:cleanse") and rows.has([plain]), "Unpick shows the exact plain rule without discovering Cleanse")</code><br><code>expect.call(not GrimoireLibrary.entry_map().has("combat:cleanse") and GrimoireLibrary.entry_def("combat:cleanse").is_empty(), "The Cleanse page is also absent from the direct catalog and saved links")</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/suites/pre_battle_ui_suite.gd:153` | <code>[{"actions": [{"type": "move_toward", "range": 2}, {"type": "heal_ally", "amount": 4}]}, "heal_ally"],</code> | <code>[{"actions": [{"type": "move_toward", "range": 2}, {"type": "heal_ally", "amount": 4}]}, "heal"],</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/pre_battle_ui_suite.gd:155` | <code>[{"actions": [{"type": "lightning_strikes", "damage": 4, "count": 3}]}, "lightning_strikes"],</code> | <code>[{"actions": [{"type": "lightning_strikes", "damage": 4, "count": 3}]}, "marked"],</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/pre_battle_ui_suite.gd:157` | <code>[{"actions": [{"type": "raise_terrain", "count": 4}]}, "raise_terrain"],</code> | <code>[{"actions": [{"type": "raise_terrain", "count": 4}]}, "outcrop"],</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/suites/pre_battle_ui_suite.gd:159` | <code>[{"actions": [{"type": "cinder_marks", "count": 5}]}, "cinder_marks"],</code> | <code>[{"actions": [{"type": "cinder_marks", "count": 5}]}, "marked"],</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/pre_battle_ui_suite.gd:160` | <code>[{"actions": [{"type": "detonate_cinders"}]}, "detonate_cinders"],</code> | <code>[{"actions": [{"type": "detonate_cinders"}]}, "burst"],</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/pre_battle_ui_suite.gd:161` | <code>[{"actions": [{"type": "gale_force", "damage": 6}]}, "gale_force"],</code> | <code>[{"actions": [{"type": "gale_force", "damage": 6}]}, "push"],</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/pre_battle_ui_suite.gd:404` | <code>["warden", "Guard Ally", "guard_ally"],</code> | <code>["warden", "Block", "block"],</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/pre_battle_ui_suite.gd:405` | <code>["zekarion", "Lightning Strikes", "lightning_strikes"]</code> | <code>["zekarion", "Marked", "marked"]</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/pre_battle_ui_suite.gd:415` | <code>[{"type": "heal_ally"}, "Heal Ally", "heal_ally"],</code> | <code>[{"type": "heal_ally"}, "Heal", "heal"],</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/pre_battle_ui_suite.gd:416` | <code>[{"type": "guard_ally"}, "Guard Ally", "guard_ally"],</code> | <code>[{"type": "guard_ally"}, "Block", "block"],</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/pre_battle_ui_suite.gd:418` | <code>[{"type": "lightning_strikes"}, "Lightning Strikes", "lightning_strikes"],</code> | <code>[{"type": "lightning_strikes"}, "Marked", "marked"],</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/pre_battle_ui_suite.gd:420` | <code>[{"type": "terrain_burst", "guardian_kind": "crag_outcrop"}, "Groundsplit", "terrain_burst"],</code> | <code>[{"type": "terrain_burst", "guardian_kind": "crag_outcrop"}, "Burst", "burst"],</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/suites/pre_battle_ui_suite.gd:421` | <code>[{"type": "raise_terrain"}, "Raise Terrain", "raise_terrain"],</code> | <code>[{"type": "raise_terrain"}, "Outcrop", "outcrop"],</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/suites/pre_battle_ui_suite.gd:422` | <code>[{"type": "detonate_cinders"}, "Crownfire", "detonate_cinders"],</code> | <code>[{"type": "detonate_cinders"}, "Burst", "burst"],</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/pre_battle_ui_suite.gd:423` | <code>[{"type": "cinder_marks"}, "Cinder Marks", "cinder_marks"],</code> | <code>[{"type": "cinder_marks"}, "Marked", "marked"],</code> | Identity 3, exact merged word, art or topic |
| `tests/suites/relic_u8_suite.gd:178` | <code>expect.call(healing_cost["icon"] == "consume", "Healing face keeps Consume")</code> | <code>expect.call(healing_cost["icon"] == "item" and healing_cost["value"] == "Consume." and ActionIcons.token_tooltip(healing_cost) == "Item\nA one-use card from your item slots; gone for the run once used.", "Healing face keeps Consume and the shared Item identity and tooltip")</code> | Identity 2 and authored Item text, canonical art and kept face marker |
| `tests/suites/tooltip_consistency_suite.gd:182` | New witness | <code>var duration: Dictionary = ActionIcons.duration_token(2)</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/suites/tooltip_consistency_suite.gd:184` | <code>ActionIcons.duration_token(2),</code> | <code>duration,</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/suites/tooltip_consistency_suite.gd:202` | <code>expect.call(keys == ["time", "time", "ranged", "range"], "Card tooltip entries should preserve reading order, keep distinct same-icon meanings, deduplicate identical semantics, ignore geometry patterns and text-only tokens")</code> | <code>expect.call(keys == ["time", "ranged", "range"], "Three tooltip entries in reading order after removing Turns. Identical semantics still deduplicate and geometry and text tokens stay out")</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/suites/tooltip_consistency_suite.gd:203` | <code>expect.call(entries[1]["title"] == "Turns" and entries[1]["description"] == ActionIcons.description("turns"), "A repeated Time icon should retain its duration-specific explanation")</code> | <code>expect.call(not entries.any(func(entry: Dictionary) -&gt; bool: return entry["title"] == "Turns") and duration["icon"] == "time" and duration["value"] == 2, "Turns has no panel and the duration still displays as Time art with 2")</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/suites/tooltip_consistency_suite.gd:204` | <code>expect.call(str(entries[2].get("description", "")).contains("Modified by") and str(entries[2].get("description", "")).contains("Stormstring Bow"), "The single Ranged entry should retain its modifier explanation")</code> | <code>expect.call(str(entries[1].get("description", "")).contains("Modified by") and str(entries[1].get("description", "")).contains("Stormstring Bow"), "The single Ranged entry should retain its modifier explanation")</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/suites/tooltip_consistency_suite.gd:238` | <code>expect.call(entries.size() == 2, "The same icon with different base text (Time versus Turns) should stay two entries")</code> | <code>expect.call(entries.size() == 1, "The Turns panel is removed, leaving exactly one deduplicated Time panel")</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/suites/tooltip_consistency_suite.gd:239` | <code>expect.call(entries.size() == 2 and entries[0]["tooltip"] == ActionIcons.tooltip("turns") and entries[1]["tooltip"] == ActionIcons.tooltip("time"), "Unmodified identities should retain exactly their base text in first-occurrence order")</code> | <code>expect.call(entries.size() == 1 and entries[0]["tooltip"] == "Time\nSpending Time makes your next turn come later.", "The remaining Time panel keeps its exact rule")</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/suites/tooltip_consistency_suite.gd:240` | <code>expect.call(entries.size() == 2 and entries[0]["semantic_key"] != entries[1]["semantic_key"], "Time and Turns should have distinct semantic keys")</code> | <code>expect.call(entries.size() == 1 and entries[0]["semantic_key"] == "time\u001fTime\nSpending Time makes your next turn come later.", "Only the Time semantic key remains")</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/test_card_panel_text.py:37` | New witness | <code>vrb02_titles = {"meteorfall": "Marked", "raise_worldspine": "Outcrop", "raise_outcrop": "Outcrop",</code><br><code>"raise_keg": "Outcrop", "raise_outcrop_around_target": "Outcrop", "swap_illusion": "Swap",</code><br><code>"skate": "", "fireproof": "", "cleanse": ""}</code><br><code>vrb02_terms = {"Marked": "marked", "Outcrop": "outcrop", "Swap": "swap"}</code><br><code>vrb02_plain = {"skate": "This turn Ice costs you no Movement and doesn't Expose you.",</code><br><code>"fireproof": "Fire doesn't damage you this turn.",</code><br><code>"cleanse": "Remove {statuses} from yourself."}</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/test_card_panel_text.py:54` | New witness | <code>if key in vrb02_titles:</code><br><code>title = vrb02_titles[key]</code><br><code>row = dict(row, title=title)</code><br><code>if key in vrb02_plain:</code><br><code>row.update(text=vrb02_plain[key], legacy=vrb02_plain[key])</code><br><code>row.pop("term", None)</code><br><code>else:</code><br><code>row.update(term=vrb02_terms[title])</code><br><code>if key == "swap_illusion":</code><br><code>row["legacy"] = row["legacy"].replace("Swap Illusion\n", "Swap\n", 1)</code> | Identity 3, exact merged word, art or topic |
| `tests/test_card_panel_text.py:84` | <code>self.assertEqual(templates[key]["text"], vrb01_text.get(key, updated.get(key, {}).get("text", expected)))</code> | <code>self.assertEqual(templates[key]["text"], vrb02_plain.get(key, vrb01_text.get(key, updated.get(key, {}).get("text", expected))))</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/test_card_panel_text.py:85` | <code>title = vrb01_titles.get(key, pla04.get(key, rows[key]["title"]))</code> | <code>title = vrb02_titles.get(key, vrb01_titles.get(key, pla04.get(key, rows[key]["title"])))</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/test_element_rule_contract.py:29` | New witness | <code>'Warband · The Dynamo': 'When the Dynamo uses Arc Lash, lightning strikes every Electrified tile for 4.',</code> | Authored strings for Dynamo, Quartermaster or Makeshift Tool |
| `tests/test_rules_text_lint.py:32` | <code>ENEMY_COPY_FIELDS = {"body", "summary", "known_summary", "detail", "details", "rules", "tooltip_line", "rule_line"}</code> | <code>ENEMY_COPY_FIELDS = {"body", "summary", "known_summary", "detail", "details", "rules", "tooltip_line", "rule_line", "rule_help"}</code> | Round-1 cut vocabulary lint, applied to the new source and replacement fields |
| `tests/test_rules_text_lint.py:136` | <code># The keys match source lines. Only the replacement values are copy here.</code> | <code># General style rules apply to replacement copy. Cut vocabulary also checks source keys.</code> | Round-1 cut vocabulary lint, applied to the new source and replacement fields |
| `tests/test_rules_text_lint.py:229` | New witness | <code>if file == Path("pattern_rule_text.json"):</code><br><code>for key in data["copy"]:</code><br><code>if has_banned_vocabulary(visible_text(key, terms), proper_names, has_shatter_card, CUT_VOCABULARY):</code><br><code>hits[Hit(source, json_pointer(("copy", key)), "cut_vocabulary", key)] += 1</code> | Round 2 §1, filling the round-1 Grimoire topic placeholders and proving the diagram |
| `tests/test_rules_text_lint.py:370` | <code>"test": {"name": "Test Enemy", "intents": [{"name": "Hollow Gale"}]},</code> | <code>"test": {"name": "Test Enemy", "intents": [{"name": "Hollow Gale"}, {"name": "Retreat Step"}]},</code> | Identity 3, exact merged word, art or topic |
| `tests/test_rules_text_lint.py:372` | New witness | <code>(data / "pattern_rule_text.json").write_text(json.dumps({"copy": {</code><br><code>"This enemy retreats.": "@pattern(cross) This enemy moves away.",</code><br><code>"Retreat Step moves this enemy away.": "@pattern(cross) Retreat Step moves this enemy away.",</code><br><code>}}))</code> | Round 2 §1, filling the round-1 Grimoire topic placeholders and proving the diagram |
| `tests/test_rules_text_lint.py:384` | New witness | <code>Hit("data/pattern_rule_text.json", "/copy/This enemy retreats.",</code><br><code>"cut_vocabulary", "This enemy retreats."): 1,</code> | Round 2 §1, filling the round-1 Grimoire topic placeholders and proving the diagram |
| `tests/test_short_card_tooltips.py:40` | New witness | <code>VRB02 = json.loads((ROOT / "tests/fixtures/vrb02_glossary.json").read_text())</code><br><code>VRB02_RETIRED = VRB02["merges"].keys() &#124; VRB02["plain_cards"].keys() &#124; {"surface_relocate"}</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/test_short_card_tooltips.py:69` | <code>self.superseding.update(marked=MARKED_DEFINITION, traps=TRAP_DEFINITION)</code> | <code>self.superseding.update(marked=MARKED_DEFINITION, traps=TRAP_DEFINITION,</code><br><code>item=VRB02["item_definition"], element_earth=VRB02["earth_definition"],</code><br><code>skill_makeshift_tool=VRB02["makeshift_definition"])</code> | Authored strings for Dynamo, Quartermaster or Makeshift Tool |
| `tests/test_short_card_tooltips.py:76` | New witness | <code>self.cards = json.loads((ROOT / "data/cards.json").read_text())</code><br><code>icon_library = (ROOT / "scripts/action_icon_library.gd").read_text()</code><br><code>self.relocated_ground = re.search(r'"surface_relocate":\s+tokens.append\(rules_text_token\("([^"]+)"', icon_library)[1]</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/test_short_card_tooltips.py:85` | <code>if change["id"] in RETIRED_TERMS &#124; {"worldspines"} &#124; BURST_RETIRED &#124; PLA08_RETIRED:</code> | <code>if change["id"] in RETIRED_TERMS &#124; {"worldspines"} &#124; BURST_RETIRED &#124; PLA08_RETIRED &#124; VRB02_RETIRED:</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/test_short_card_tooltips.py:94` | <code>expected['metadata'] = [e for e in expected['metadata'] if e['id'] not in {'mirror', 'flurry', 'aoe', 'worldspines'} &#124; PLA08_RETIRED &#124; VRB01_RETIRED]</code> | <code>expected['metadata'] = [e for e in expected['metadata'] if e['id'] not in {'mirror', 'flurry', 'aoe', 'worldspines'} &#124; PLA08_RETIRED &#124; VRB01_RETIRED &#124; VRB02_RETIRED]</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/test_short_card_tooltips.py:97` | <code>self.assertEqual(metadata, burst_metadata_supersession(marked_metadata_supersession(expected['metadata'])))</code> | <code>expected_metadata = burst_metadata_supersession(marked_metadata_supersession(expected["metadata"]))</code><br><code>for entry in expected_metadata:</code><br><code>key = entry["id"]</code><br><code>if key in VRB02["legacy_ids"]:</code><br><code>entry["legacy_ids"] = VRB02["legacy_ids"][key]</code><br><code>if key in {"item", "outcrop"}:</code><br><code>entry["icon"] = key</code><br><code>self.assertEqual(metadata, expected_metadata)</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/test_short_card_tooltips.py:108` | <code>for entry in expected['unchanged'] if entry['id'] not in VRB01_RETIRED]</code> | <code>for entry in expected['unchanged'] if entry['id'] not in VRB01_RETIRED &#124; VRB02_RETIRED]</code><br><code>for entry in expected_unchanged:</code><br><code>key = entry['id']</code><br><code>if key in VRB02['legacy_ids']:</code><br><code>entry['legacy_ids'] = VRB02['legacy_ids'][key]</code><br><code>if key in {'item', 'outcrop'}:</code><br><code>entry['icon'] = key</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/test_short_card_tooltips.py:124` | New witness | <code>term = change["id"]</code><br><code>if term in VRB02_RETIRED:</code><br><code>if term in {"raise_terrain", "cinder_marks", "gale_force"}:</code><br><code>self.assertEqual(entries[owner]["body"], PLA02_PAGES[owner])</code><br><code>else:</code><br><code>self.assertNotIn(owner, entries)</code><br><code>if term in VRB02["merges"]:</code><br><code>icon, target, title = VRB02["merges"][term]</code><br><code>self.assertEqual(entries[target]["icon"], icon)</code><br><code>self.assertEqual(entries[target]["title"], "Outcrops" if icon == "outcrop" else title)</code><br><code>elif term in VRB02["plain_cards"]:</code><br><code>card, sentence = VRB02["plain_cards"][term]</code><br><code>self.assertEqual(self.cards[card]["description"], sentence)</code><br><code>else:</code><br><code>self.assertEqual(self.relocated_ground, VRB02["relocate_sentence"])</code><br><code>continue</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/test_short_card_tooltips.py:198` | New witness | <code>if term in VRB02_RETIRED:</code><br><code>self.assertNotIn(entry_id, entries)</code><br><code>self.assertNotIn(term, by_id)</code><br><code>if term in VRB02["merges"]:</code><br><code>icon, target, title = VRB02["merges"][term]</code><br><code>self.assertEqual((entries[target]["title"], entries[target]["icon"]), (title, icon))</code><br><code>else:</code><br><code>card, sentence = VRB02["plain_cards"][term]</code><br><code>self.assertEqual(self.cards[card]["description"], sentence)</code><br><code>continue</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/text_budget_test.py:31` | <code>TEXT_ONLY = {"wait", "turns", "movement", "item", "outcrop"}</code> | <code>TEXT_ONLY = {"wait", "movement"}</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/text_budget_test.py:130` | New witness | <code>vrb02 = read("tests/fixtures/vrb02_glossary.json")</code><br><code># 125 minus the twelve merge sources and eight plain-sentence ids</code><br><code># (the fixture names each of them, with surface_relocate below).</code><br><code>for retired in vrb02["merges"].keys() &#124; vrb02["plain_cards"].keys() &#124; {"surface_relocate"}:</code><br><code>live.pop(retired)</code><br><code>short_copy.update(item=vrb02["item_definition"], element_earth=vrb02["earth_definition"],</code><br><code>skill_makeshift_tool=vrb02["makeshift_definition"])</code> | Authored strings for Dynamo, Quartermaster or Makeshift Tool |
| `tests/text_budget_test.py:138` | <code>self.assertEqual(len(live), 125)</code> | <code>self.assertEqual(len(live), 105)</code><br><code>self.assertEqual({key: row["legacy_ids"] for key, row in self.glossary.items() if "legacy_ids" in row},</code><br><code>vrb02["legacy_ids"])</code> | Removed entries and saves, exact canonical page or explicit absence with approved replacement |
| `tests/text_budget_test.py:160` | <code>self.assertNotIn("outcrop", self.glossary["raise_terrain"]["aliases"])</code> | <code>self.assertNotIn("raise_terrain", self.glossary)</code><br><code>self.assertEqual(self.glossary["outcrop"]["icon"], "outcrop")</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/text_budget_test.py:168` | <code>approved_copy = read("tests/fixtures/txt35_relic_copy.json") &#124; read("tests/fixtures/vrb01_relic_copy.json")</code> | <code>approved_copy = read("tests/fixtures/txt35_relic_copy.json") &#124; read("tests/fixtures/vrb01_relic_copy.json") &#124; read("tests/fixtures/vrb02_glossary.json")["relic_copy"]</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/text_budget_test.py:215` | <code>self.assertGreater(checked, 400)</code> | <code># The old Consume tokens on Quartermaster and Makeshift Tool are gone.</code><br><code>self.assertEqual(checked, 398)</code> | Authored strings for Dynamo, Quartermaster or Makeshift Tool |
| `tests/text_rewrite_probe.gd:92` | <code>_expect(Icons.action_icon_key(action) == "gale_force", "Every live Hollow Gale action uses its approved identity")</code> | <code>_expect(Icons.action_icon_key(action) == "push", "Every live Hollow Gale action uses its approved identity")</code> | Identity 3, exact merged word, art or topic |
| `tests/text_rewrite_probe.gd:93` | <code>_expect(Icons.tokens_for_action(action)[0]["icon"] == "gale_force", "Hollow Gale damage chips expose the glossary icon")</code> | <code>_expect(Icons.tokens_for_action(action).map(func(token: Dictionary) -&gt; Variant: return token.get("icon")) == ["ranged", "push"], "Hollow Gale shows the Ranged and shared Push art in action order")</code> | Identity 3, exact merged word, art or topic |
| `tests/text_rewrite_probe.gd:131` | <code>_expect(titles == ["Time", "Turns"], "Identical duration art has distinct Time and Turns panels")</code> | <code>_expect(titles == ["Time"], "The separate Turns panel is absent")</code><br><code>_expect(Icons.card_rules_text(Data.card_def("prism_sight")) == "Gain Vision for 2 turns, gain 4 Block, and Draw 1.", "The Vision card states the duration exactly")</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/text_rewrite_probe.gd:137` | <code>await _capture("card_time_and_turns")</code> | <code>await _capture("card_time_without_turns_panel")</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tools/qa153/meteorfall_probe.gd:34` | <code>marks = marks or token.get("icon") == "cinder_marks"</code> | <code>marks = marks or token.get("icon") == "marked"</code> | Identity 3, exact merged word, art or topic |
| `tools/txt42/enemy_witnesses.gd:28` | <code>var generic: String = Glossary.definition("cinder_marks")</code> | <code>var generic: String = Glossary.definition("marked")</code> | Identity 3, exact merged word, art or topic |
| `tools/txt42/enemy_witnesses.gd:39` | <code>if entry.get("glossary_key") != "cinder_marks":</code> | <code>if entry.get("glossary_key") != "marked":</code> | Identity 3, exact merged word, art or topic |
| `tools/txt42/enemy_witnesses.gd:43` | <code>if description == generic or description.is_empty():</code> | <code>if entry["icon"] != "marked" or entry["title"] != "Marked" or description == generic or description.is_empty():</code> | Identity 3, exact merged word, art or topic |
| `tools/txt42/enemy_witnesses.gd:46` | <code>"Cards with the Cinder Marks icon use contextual copy %s. Generic entry shown by %s" % [contextual, offenders])</code> | <code>"Cards with the Marked icon use contextual copy %s. Generic entry shown by %s" % [contextual, offenders])</code> | Identity 3, exact merged word, art or topic |
| `tools/vrb02/focused_tests.gd:7` | New witness | <code>"maneuver", "card_keywords", "relic_u8", "battlefield_rules",</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/fixtures/card_panel_examples.json:20` | <code>{"card": "meteorfall", "panels": [{"title": "Cinder Marks", "text": "Next turn before you Draw, deal 8 damage and leave Fire on each Marked tile."}]}</code> | <code>{"card": "meteorfall", "panels": [{"title": "Marked", "text": "Next turn before you Draw, deal 8 damage and leave Fire on each Marked tile.", "icon": "marked"}]}</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/card_panel_examples.json:30` | <code>{"card": "worldspine", "panels": [{"title": "Raise Terrain", "text": "Raise an Outcrop with 4 Health on each empty tile adjacent to the target."}]}</code> | <code>{"card": "worldspine", "panels": [{"title": "Outcrop", "text": "Raise an Outcrop with 4 Health on each empty tile adjacent to the target.", "icon": "outcrop"}]}</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/fixtures/card_panel_examples.json:40` | <code>{"card": "geode", "panels": [{"title": "Raise Terrain", "text": "Raise an Outcrop with 3 Health that blocks movement and line of sight."}]}</code> | <code>{"card": "geode", "panels": [{"title": "Outcrop", "text": "Raise an Outcrop with 3 Health that blocks movement and line of sight.", "icon": "outcrop"}]}</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/fixtures/card_panel_examples.json:50` | <code>{"card": "powder_keg", "panels": [{"title": "Raise Terrain", "text": "Place a powder keg with 3 Health that blocks movement."}]}</code> | <code>{"card": "powder_keg", "panels": [{"title": "Outcrop", "text": "Place a powder keg with 3 Health that blocks movement.", "icon": "outcrop"}]}</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/fixtures/card_panel_examples.json:96` | <code>{"card": "stoke", "panels": [{"title": "Fire", "text": "A unit entering Fire takes 2 damage, and a unit starting on Fire takes 3."}, {"title": "Sweeping Strike", "text": "Hit each visible enemy that meets the named condition."}]}</code> | <code>{"card": "stoke", "panels": [{"title": "Fire", "text": "A unit entering Fire takes 2 damage, and a unit starting on Fire takes 3."}], "absent_titles": ["Sweeping Strike"], "row_caption": "Each on Fire:"}</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/fixtures/card_panel_examples.json:118` | <code>{"card": "fixture_only_electrified", "panels": [{"title": "Electrified", "text": "A Lightning card's hit on an Electrified tile also hits each visible enemy on connected Electrified tiles."}, {"title": "Sweeping Strike", "text": "Hit each visible enemy that meets the named condition."}]}</code> | <code>{"card": "fixture_only_electrified", "panels": [{"title": "Electrified", "text": "A Lightning card's hit on an Electrified tile also hits each visible enemy on connected Electrified tiles."}], "absent_titles": ["Sweeping Strike"], "row_caption": "Each on Electrified:"}</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/fixtures/card_panel_examples.json:234` | <code>{"card": "empty_husk", "panels": [{"title": "Swap Illusion", "glossary": "illusion_swap"}]}</code> | <code>{"card": "empty_husk", "panels": [{"title": "Swap", "icon": "swap", "text": "Trade places with a visible enemy or one of your visible Illusions."}]}</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/card_panel_examples.json:298` | <code>{"card": "skate", "panels": [{"title": "Skate", "glossary": "skate"}]}</code> | <code>{"card": "skate", "panels": [], "absent_titles": ["Skate"], "rule_sentence": "This turn Ice costs you no Movement and doesn't Expose you."}</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/fixtures/card_panel_examples.json:334` | <code>{"card": "cinder_trail", "panels": [{"title": "Fireproof", "glossary": "fireproof"}]}</code> | <code>{"card": "cinder_trail", "panels": [], "absent_titles": ["Fireproof"], "rule_sentence": "Fire doesn't damage you this turn."}</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/fixtures/card_panel_examples.json:351` | <code>{"card": "headlong", "panels": [{"title": "", "text": "Your next attack this turn deals 1 more damage for each tile you moved this turn, up to 4 more."}]}</code> | <code>{"card": "headlong", "panels": [], "absent_titles": [""], "rule_sentence": "Your next attack this turn deals 1 more damage for each tile you moved this turn, up to 4 more."}</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/fixtures/card_panel_examples.json:368` | <code>{"card": "whetstone", "panels": [{"title": "", "text": "Your next attack this turn deals 4 more damage and gains Pierce."}, {"title": "Pierce", "glossary": "pierce"}]}</code> | <code>{"card": "whetstone", "panels": [], "absent_titles": ["", "Pierce"], "rule_sentence": "Your next attack this turn deals 4 more damage and gains Pierce."}</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/fixtures/card_panel_examples.json:377` | <code>{"card": "capacitor", "panels": [{"title": "", "text": "Your next Lightning attack this turn gains Chain 2."}, {"title": "Chain", "glossary": "chain", "amount": 2}]}</code> | <code>{"card": "capacitor", "panels": [], "absent_titles": ["", "Chain"], "rule_sentence": "Your next Lightning attack this turn gains Chain 2."}</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/fixtures/card_panel_examples.json:399` | <code>{"card": "spur_spark", "panels": [{"title": "", "text": "Your next card this turn costs 1 less Time."}]}</code> | <code>{"card": "spur_spark", "panels": [], "absent_titles": [""], "rule_sentence": "Your next card this turn costs 1 less Time."}</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/fixtures/card_panel_examples.json:452` | <code>{"card": "flashsteam", "panels": [{"title": "", "text": "Remove the Ice on each tile in the area."}]}</code> | <code>{"card": "flashsteam", "panels": [], "absent_titles": [""], "rule_sentence": "Remove the Ice on each tile in the area."}</code> | Identity 6, remove Expend art and keep explicit removal copy |
| `tests/fixtures/card_panel_examples.json:531` | <code>{"card": "threadbare_guard", "panels": [{"title": "Cleanse", "text": "Remove Immobilize and Chilled from yourself."}]}</code> | <code>{"card": "threadbare_guard", "panels": [], "absent_titles": ["Cleanse"], "rule_sentence": "Remove Immobilize and Shock from yourself."}</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/fixtures/vrb02_glossary.json:3` | New witness | <code>retreat = ["move", "keyword:move", "Move"]</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/fixtures/vrb02_glossary.json:4` | New witness | <code>consume = ["item", "keyword:item", "Item"]</code> | Identity 2 and authored Item text, canonical art and kept face marker |
| `tests/fixtures/vrb02_glossary.json:5` | New witness | <code>illusion_swap = ["swap", "combat:swap", "Swap"]</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/vrb02_glossary.json:6` | New witness | <code>health_cost = ["health", "keyword:health", "Health"]</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/vrb02_glossary.json:7` | New witness | <code>lightning_strikes = ["marked", "keyword:marked", "Marked"]</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/vrb02_glossary.json:8` | New witness | <code>raise_terrain = ["outcrop", "combat:outcrops", "Outcrop"]</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/fixtures/vrb02_glossary.json:9` | New witness | <code>terrain_burst = ["burst", "keyword:burst", "Burst"]</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/vrb02_glossary.json:10` | New witness | <code>cinder_marks = ["marked", "keyword:marked", "Marked"]</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/vrb02_glossary.json:11` | New witness | <code>detonate_cinders = ["burst", "keyword:burst", "Burst"]</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/vrb02_glossary.json:12` | New witness | <code>gale_force = ["push", "keyword:push", "Push"]</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/vrb02_glossary.json:13` | New witness | <code>guard_ally = ["block", "keyword:block", "Block"]</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/vrb02_glossary.json:14` | New witness | <code>heal_ally = ["heal", "keyword:heal", "Heal"]</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/vrb02_glossary.json:17` | New witness | <code>surface = ["glacier_salts", "Consume. Leave Ice within Range 3."]</code> | Identity 2 and authored Item text, canonical art and kept face marker |
| `tests/fixtures/vrb02_glossary.json:18` | New witness | <code>cleanse = ["threadbare_guard", "Remove Immobilize and Shock from yourself. Gain 4 Block and Draw 1."]</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/fixtures/vrb02_glossary.json:19` | New witness | <code>skate = ["skate", "Move 3 and Draw 1. This turn, Ice costs you no Movement and doesn't Expose you."]</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/fixtures/vrb02_glossary.json:20` | New witness | <code>fireproof = ["cinder_trail", "Move 3, leaving Fire on each tile you leave. Fire doesn't damage you this turn."]</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/fixtures/vrb02_glossary.json:21` | New witness | <code>surface_convert = ["frost_circuit", "Leave Electrified on the tile within Range 3, then deal 2 damage and Shock the enemy on the tile. On Ice: also on each connected Ice tile."]</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/fixtures/vrb02_glossary.json:22` | New witness | <code>all_enemies = ["stoke", "Deal 2 to each enemy you can see. On Fire: +3 damage."]</code> | Identities 4 and 5, sentence in place of the panel with approved status art retained |
| `tests/fixtures/vrb02_glossary.json:23` | New witness | <code>turns = ["prism_sight", "Gain Vision for 2 turns, gain 4 Block, and Draw 1."]</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/fixtures/vrb02_glossary.json:25` | New witness | <code>relocate_sentence = Move the ground on one tile to another open tile.</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/fixtures/vrb02_glossary.json:26` | New witness | <code>item_definition = A one-use card from your item slots; gone for the run once used.</code> | Identity 2 and authored Item text, canonical art and kept face marker |
| `tests/fixtures/vrb02_glossary.json:27` | New witness | <code>earth_definition = Earth cards leave Rubble, raise Outcrops and give Stoneskin.</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/fixtures/vrb02_glossary.json:28` | New witness | <code>makeshift_definition = Once per combat, activate to send your next @kw(item&#124;item) to your discard instead of using it up.</code> | Authored strings for Dynamo, Quartermaster or Makeshift Tool |
| `tests/fixtures/vrb02_glossary.json:30` | New witness | <code>iron_lung = "Pay @term(health) in @term(stoneskin) first, including Health that @kw(empower) costs. Each @term(health) costs 2 @kw(stoneskin)."</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/vrb02_glossary.json:31` | New witness | <code>quartermasters_ledger = "Your @kw(item&#124;Items) @kw(exhaust) instead of being used up, except items that heal. Use each eligible item once per combat."</code> | Authored strings for Dynamo, Quartermaster or Makeshift Tool |
| `tests/fixtures/vrb02_glossary.json:34` | New witness | <code>marked = ["cinder_marks", "lightning_strikes", "meteor_marks"]</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/vrb02_glossary.json:35` | New witness | <code>burst = ["terrain_burst", "detonate_cinders"]</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/vrb02_glossary.json:36` | New witness | <code>move = ["move_away", "retreat"]</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/fixtures/vrb02_glossary.json:37` | New witness | <code>block = ["guard_ally"]</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/vrb02_glossary.json:38` | New witness | <code>heal = ["heal_ally"]</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/vrb02_glossary.json:39` | New witness | <code>vision = ["truesight"]</code> | Round-1 replacement rules and corresponding exact test fixture |
| `tests/fixtures/vrb02_glossary.json:40` | New witness | <code>swap = ["illusion_swap"]</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/vrb02_glossary.json:41` | New witness | <code>push = ["gale_force"]</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/vrb02_glossary.json:42` | New witness | <code>health = ["health_cost"]</code> | Identity 3, exact merged word, art or topic |
| `tests/fixtures/vrb02_glossary.json:43` | New witness | <code>item = ["consume"]</code> | Identity 2 and authored Item text, canonical art and kept face marker |
| `tests/fixtures/vrb02_glossary.json:44` | New witness | <code>outcrop = ["raise_terrain"]</code> | Identity 1, Outcrop uses the shared existing painting |
| `tests/suites/card_pool_overhaul_suite.gd:180` | Worldspine recording used the Raise Terrain term | `outcrop` finds `worldspine_pulse` for Worldspine. `raise_terrain` has no separate route. | Identity 1, Outcrop |
| `tests/suites/battlefield_rules_suite.gd:52` | The Lightning Storm recording used Lightning Strikes | `marked` finds the original `lightning_strikes` recording for Lightning Storm. The old term has no separate route. | Identity 3, Marked |
| `data/tooltip_loops.json:119` | Lightning Storm recording term `lightning_strikes` | `marked` on the same source and recording ID | Identity 3, Marked |
| `data/tooltip_loops.json:427` | Worldspine recording term `raise_terrain` | `outcrop` on the same source and recording ID | Identity 1, Outcrop |
| `tools/tooltip_loops/tip06_capture.gd:13` | Swap term `illusion_swap` and Worldspine term `raise_terrain` | `swap` and `outcrop` | Identities 1 and 3, Outcrop and Swap |
| `tools/tooltip_loops/tip06_capture.gd:101` | `CardFocusTooltip_*_RaiseTerrain` contains the Worldspine recording | `CardFocusTooltip_*_Outcrop` contains the same recording | Identity 1, Outcrop |
| `tools/atk13/presentation.gd:28` | Probe loaded tooltip for `lightning_strikes` | Probe loads tooltip for `marked` | Identity 3, Marked |
| `tools/txt37/groundsplit.gd:70` | Log showed the standalone `terrain_burst` glossary definition | Real Groundsplit token is `burst` and its exact contextual help remains “This enemy damages you if you stand within 2 tiles of an Outcrop this enemy raised.” | Identity 3, Burst |
| `tools/crd34/audit_report.py:114` | Expected Groundsplit's rule in the glossary log | Expected the same exact rule in Groundsplit's Burst intent help log | Identity 3, Burst |
| `tools/crd34/audit_report.py:123` | `keyword:terrain_burst` exists and contains only the Groundsplit paragraph | Page absent. `keyword:burst` has `burst` art and “Destroy the target, then deal X damage on that tile and each adjacent tile.” | Identity 3 and removed entries |

## Changed files by area

- Production copy and lookup wiring in `data/enemies.json`, `data/grimoire.json`, `data/pattern_rule_text.json`, `data/tooltip_loops.json`, `scripts/action_icon_library.gd` and `scripts/pre_battle_inspection_view.gd`.
- Tests, prior fixture inputs with superseding assertions, and live probe updates are enumerated by file and line in the table above.
- Round-2 reporting and headless/native proof in `tools/vrb02/result_2.md`, `stragglers_2.tsv`, `round2_sweep.rg`, `focused_tests.gd`, `vaeloryx_capture.gd`, `vaeloryx_capture_contract.json` and `.gdignore`. The accepted CSV and PNG inventory is unchanged.

## Open issues

- The required Python default group has the tracked-sidecar failure documented above. The staged tree can see the new audit-directory marker.
- The additional Tip06 proof reports five legacy fixture failures documented above.
- The two windowed captures remain to be rendered and inspected. Headless runs verified both real UI paths and both requested diagram layouts.
