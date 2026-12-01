# VRB-02 round 3

## 1. Item marker

The two Item token builders now call `token_for("item")` with no rendered value. The token uses the original red marker painting at `assets/art/icons/consume.png`. Its exact hover is **ITEM** with “A one-use card from your item slots; gone for the run once used.”

The audit also found the word in 24 item descriptions and in the sentence faces for Caltrops, Flash Powder, Hourglass Sand, Powder Keg, Smelling Salts and Whetstone. Those six sentence faces already spelled out the word on release. The explicit cut takes precedence there. Each face retains the Item icon and its hover at the beginning of the original effect sentence. Removing the prefix from the item descriptions also closes text-only inspection paths such as Graftwright. Quartermaster’s Ledger still prints the existing Exhaust sentence for its transformed items.

Headless witnesses checked all 24 live item marker tokens, their painting path and exact tooltip, and all six resolved sentence faces. Bitter Tonic’s icon row now gets the same painting and empty value as release. Native pixel comparison is pending the owner’s rerun.

### Token calls checked

The review compared the audited release commit `463cd29ee` with the branch at the start of round 3. The table includes every added or replaced direct `token_for` call, plus the changed calls that pass a value through `_token_for_action_field`.

| Call site | Key | Value argument and finding |
| --- | --- | --- |
| `action_icon_library.gd` · `duration_token` | `time` | The duration value, with no Turns word. |
| `action_icon_library.gd` · `health_loss_token` | `health` | Numeric amount and signed display override. “Lose N Health.” is tooltip copy. |
| `action_icon_library.gd` · `cost_rows_for_card` | `item` | The second argument was “Consume.”. The marker now has no value. |
| `action_icon_library.gd` · `tokens_for_action`, `consume` | `item` | The second argument was “Consume.”. The marker now has no value. |
| `action_icon_library.gd` · `tokens_for_action`, `move_away` | `move` | Numeric range. The direction sentence is tooltip copy. |
| `action_icon_library.gd` · `tokens_for_action`, `meteor_marks` | `marked` | Null. The move-specific text is tooltip copy. |
| `action_icon_library.gd` · `tokens_for_action`, `illusion_swap` | `swap` | Null. The Swap explanation is tooltip copy. |
| `action_icon_library.gd` · `tokens_for_action`, Outcrop placement | `outcrop` | Numeric terrain Health. Placement help is tooltip copy. |
| `action_icon_library.gd` · `tokens_for_action`, `raise_terrain` | `outcrop` | Numeric terrain count. “Raises Outcrops.” is tooltip copy. |
| `action_icon_library.gd` · `tokens_for_action`, `detonate_cinders` | `burst` | Numeric damage. The Fire and Marked sentence is tooltip copy. |
| `action_icon_library.gd` · `tokens_for_action`, supplemental `outcrop_health` | `outcrop` | Numeric terrain Health. Placement help is tooltip copy. |
| `action_icon_library.gd` · `_append_maneuver_tokens`, retained `self_flag` icons | `flag_icon` | Null. The rules detail is tooltip copy. |
| `battlefield_rules/intent_rows.gd` · Lightning Storm row | `marked` | Numeric damage. The rule sentence is tooltip copy. |

### Audit

The older probe already flattened some token values into its word findings. It recorded 58 caption hits and the receipt treated them as the approved marker. The probe now identifies rendered token values in its evidence, counts the values it reads, and sweeps item rules prose even when a card renders icon rows. The strict audit fails on cut token values or visible uses of “Consume”. The rules lint also rejects cut literal values in `token_for` calls and checks the item source copy without the former exception.

| Run | Probe hits | Surfaces | Audit rows | Token values checked | Violations |
| --- | ---: | ---: | ---: | ---: | ---: |
| Original audit against the round-2 build | 427 | 34 | 522 | — | — |
| Enhanced audit before the fix | 451 | 35 | 546 | 2264 | 82 |
| Enhanced audit after the fix | 369 | 34 | 522 | 2218 | 0 |

The 82 violations were 24 item effect descriptions and 58 rendered captions across item faces, merchant inspection and embedded event previews. The existing icon means removing a caption can change a row from “both” to “icon” without reducing the combined CSV row count. The strict check reads the same live builders and leaves the historical CSVs and sheets in place.

## 2. Bestiary ground removal

| Enemy and move | Verified row |
| --- | --- |
| Grave Surgeon · Field Brace, screenshot fixture | Move 1 · Block 2 · Removes Fire, Ice and Electrified under the guarded unit. |
| Frostglass Lancer · Refract Guard | Move 1 · Block 4 · Removes Ice under this enemy. |

These are the only two enemy moves with the release ground-clearing rider. Both use the plain Block painting. The Known Move summary gets the removal sentence from the same token detail as the intent tooltip, so the shared Grimoire creature move summary gets the same copy. The temporary witness also checked Field Brace at the catalog’s unmodified Block 3. The director’s fixture resolves the Block amount to 2 as in release.

## 3. Dynamo fixture badge

The two native runs’ saved progression files show a single unread-list difference. Release has `keyword:consume` and the branch has no separate unread page for it.

- **Release · 7** — `combat:outcrops`, `keyword:consume`, `enemy:crawler`, `keyword:flying`, `keyword:element_earth`, `enemy:gust_shrike`, `item:bitter_tonic`
- **Branch · 6** — `combat:outcrops`, `enemy:crawler`, `keyword:flying`, `keyword:element_earth`, `enemy:gust_shrike`, `item:bitter_tonic`

The Dynamo panel is over the fixture combat containing Bitter Tonic. Release discovers Consume for the item. The branch resolves the old link to `keyword:item`, which was already a default page. The headless witness confirmed that Bitter Tonic still resolves both the Item keyword and its individual item page. The badge is the intended consequence of the merge.

## Focused proof

Commands were run from the task worktree.

```sh
python3 tools/godot_task_runner.py --task-id vrb-02 --stream -- godot --headless --path . --script tools/vrb02/focused_tests.gd -- pre_battle_ui tooltip_consistency glossary_coverage card_pool_overhaul card_mechanics_surfaces card_keywords_w3 illusion_terrain fix_03 dragon_feedback1 enemy_intent_compass maneuver card_keywords relic_u8 battlefield_rules
python3 tools/godot_task_runner.py --task-id vrb-02 --stream -- godot --headless --path . --script tools/vrb02/focused_tests.gd -- tooltip_consistency glossary_coverage card_pool_overhaul card_mechanics_surfaces card_keywords_w3 illusion_terrain relic_u8
for script in card_panel_text_test glossary_test short_card_tooltips_test pre_battle_semantics_test card_display_overrides_test; do
  python3 tools/godot_task_runner.py --task-id vrb-02 --stream -- godot --headless --path . --script "tests/$script.gd"
done
python3 tests/test_rules_text_lint.py
python3 tests/test_ui_identity_lint.py
PYTHONPATH=tests python3 -m unittest test_short_card_tooltips
python3 tools/godot_task_runner.py --task-id vrb-02 --stream -- godot --headless --path . --script tools/vrb02/probe.gd -- --round-one --records
python3 tools/vrb02/build_audit.py --round-one --check-token-values /tmp/vrb02-r3-instrumented-before.log
python3 tools/vrb02/build_audit.py --round-one --check-token-values /tmp/vrb02-r3-audit-final.log
python3 tools/godot_task_runner.py --task-id vrb-02 --stream -- godot --headless --path . --script tools/vrb02/capture.gd -- --plan-only
python3 tools/godot_task_runner.py --task-id vrb-02 --stream -- godot --headless --path . --script tools/vrb02/vaeloryx_capture.gd -- --plan-only
```

### Focused Godot suites

Log at `/tmp/vrb02-r3-focused.log`.

```text
VRB02 FOCUSED pre_battle_ui checks=2186 failures=0
VRB02 FOCUSED tooltip_consistency checks=68 failures=0
VRB02 FOCUSED glossary_coverage checks=3073 failures=0
VRB02 FOCUSED card_pool_overhaul checks=1249 failures=0
VRB02 FOCUSED card_mechanics_surfaces checks=255 failures=0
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

### Focused rerun after removing the six sentence captions

Log at `/tmp/vrb02-r3-focused-face-final.log`.

```text
VRB02 FOCUSED tooltip_consistency checks=68 failures=0
VRB02 FOCUSED glossary_coverage checks=3073 failures=0
VRB02 FOCUSED card_pool_overhaul checks=1249 failures=0
VRB02 FOCUSED card_mechanics_surfaces checks=255 failures=0
VRB02 FOCUSED card_keywords_w3 checks=140 failures=0
VRB02 FOCUSED illusion_terrain checks=208 failures=0
VRB02 FOCUSED relic_u8 checks=245 failures=0
script_errors=0
```

### Card panels

Log at `/tmp/vrb02-r3-card-panel-final.log`.

```text
CARD PANEL TEXT TEST RESULT: PASS (2210 definitions, 7587 panels, 15416 checks, 0 failures)
script_errors=0
```

### Glossary

Log at `/tmp/vrb02-r3-glossary-final.log`.

```text
GLOSSARY TEST RESULT: PASS (5900 checks, 0 failures)
script_errors=0
```

### Short card tooltips

Log at `/tmp/vrb02-r3-short-final.log`.

```text
TT01 GRIMOIRE DISCOVERY: PASS (active entries; 9 default, 12 discovered; 32 independent encounters)
SHORT CARD TOOLTIPS TEST RESULT: PASS (653 checks, 0 failures)
script_errors=0
```

### Pre-battle semantics

Log at `/tmp/vrb02-r3-pre-battle-final.log`.

```text
PRE-BATTLE SEMANTICS TEST: PASS
TEST RESULT: PASS
script_errors=0
```

### Supplemental item inspection

Log at `/tmp/vrb02-r3-display-final.log`.

```text
ERROR: hourglass_sand: numeral binds to its base face token quicken
ERROR: whetstone: numeral binds to its base face token next_attack
CARD DISPLAY OVERRIDES TEST RESULT: FAIL (16744 checks, 2 failures)
script_errors=0
```

### Rules lint

Log at `/tmp/vrb02-r3-lint-final.log`.

```text
Ran 5 tests in 6.846s
OK
PASS: Rules text lint (15 existing hits)
Hits by rule: sentence_start=1, pronoun=11, hedge=0, semicolon=2, spaced_dash=0, article=0, vocabulary=1, cut_vocabulary=0, cut_glossary_id=0
VRB02 ENEMY ART PASS intents=137
```

### UI identity lint

Log at `/tmp/vrb02-r3-ui.log`.

```text
Ran 25 tests in 11.039s
OK
```

### Python short-card contract

Log at `/tmp/vrb02-r3-short-python.log`.

```text
Ran 5 tests in 0.013s
OK
```

### Audit negative control

Log at `/tmp/vrb02-r3-gate-before.log`.

```text
VRB02 TOTAL hits=451 surfaces=35
VRB02 AUDIT rows=546
VRB02 TOKEN VALUES checked=2264 violations=82
FAIL: VRB02 found retired rendered copy
```

### Final audit

Log at `/tmp/vrb02-r3-gate-final.log`.

```text
VRB02 TOTAL hits=369 surfaces=34
VRB02 AUDIT rows=522
VRB02 TOKEN VALUES checked=2218 violations=0
PASS: VRB02 rendered token values and item copy
```

### Headless capture plan

Log at `/tmp/vrb02-r3-capture-plan.log`.

```text
VRB02 CAPTURE PLAN: 10 states at 1920x1080, UI scale 1.0
script_errors=0
```

### Headless Vaeloryx plan

Log at `/tmp/vrb02-r3-vaeloryx-plan.log`.

```text
VRB02 VAELORYX PLAN: 2 states at 1920x1080, UI scale 1.0
script_errors=0
```

### Temporary GDScript parser and fixture witness

Log at `/tmp/vrb02-r3-witness-after.log`.

```text
R3 PARSER scripts/action_icon_library.gd PASS
R3 PARSER scripts/item_relic_rules.gd PASS
R3 PARSER scripts/known_move_text.gd PASS
R3 PARSER tests/card_display_overrides_test.gd PASS
R3 PARSER tests/run_tests.gd PASS
R3 PARSER tests/suites/relic_u8_suite.gd PASS
R3 PARSER tools/vrb02/probe.gd PASS
R3 BASELINE NUMBER TOKEN hourglass_sand quicken missing=true
R3 BASELINE NUMBER TOKEN whetstone next_attack missing=true
R3 ITEM MARKERS 24 icon_only_and_item_help=true
R3 SENTENCE FACES 6 icon-only
R3 BESTIARY grave_surgeon/field_brace block Move 1 · Block 3 · Removes Fire, Ice and Electrified under the guarded unit.
R3 BESTIARY frostglass_lancer/refract_guard block Move 1 · Block 4 · Removes Ice under this enemy.
R3 CAPTURE FIXTURE FIELD BRACE Move 1 · Block 2 · Removes Fire, Ice and Electrified under the guarded unit.
script_errors=0
```

### Python parser and data-only diff check

Log at `/tmp/vrb02-r3-static.log`.

```text
R3 PYTHON PARSER PASS tests/test_rules_text_lint.py
R3 PYTHON PARSER PASS tools/vrb02/build_audit.py
R3 LINT BEFORE detects 2 literal retired captions
R3 DATA COPY ONLY data/card_faces.json 6
R3 DATA COPY ONLY data/cards.json 24
```

The parser witness loaded each touched GDScript through the Godot runner and verified that it could instantiate without executing the full suite. Python scripts passed `ast.parse`. The temporary witness and round-2 token snapshot were removed after the checks.

The supplemental item inspection test reports two pre-existing numeral-binding assertions for Hourglass Sand’s retired `quicken` token and Whetstone’s retired `next_attack` token. The temporary witness loaded the round-2 token builder and confirmed both bindings were already missing. The changed inspection checks for the exact effect prose passed. The two numeral assertions were left as supplied.

## Proof for the design owner

The same 1920×1080, 100% UI-scale contracts cover both regressions. Reuse the release captures as the comparison reference. The two headless plans reached all states. They did not produce native PNGs.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/vrb-02 && python3 tools/cel_look.py build --if-stale
LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy --timeout 90 --expect-size 1920x1080 --proof-contract tools/vrb02/capture_contract.json --result-manifest /private/tmp/vrb02-round3-captures.json --task-id vrb-02 tools/vrb02/capture.gd
LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy --timeout 90 --expect-size 1920x1080 --proof-contract tools/vrb02/vaeloryx_capture_contract.json --result-manifest /private/tmp/vrb02-round3-vaeloryx-captures.json --task-id vrb-02 tools/vrb02/vaeloryx_capture.gd
```

Inspect `03_field_brace_bestiary.png`, `07_bitter_tonic_merchant.png`, `10_dynamo_order.png` and `round2_eye_of_the_storm_intent_help.png`. The manifests report the native output paths under the isolated runner homes.

## Changed files and handoff

- **Game data** — `data/cards.json`, `data/card_faces.json`
- **Presentation and existing item copy** — `scripts/action_icon_library.gd`, `scripts/known_move_text.gd`, `scripts/item_relic_rules.gd`
- **Existing test expectations and lint** — `tests/card_display_overrides_test.gd`, `tests/fixtures/vrb02_glossary.json`, `tests/run_tests.gd`, `tests/suites/relic_u8_suite.gd`, `tests/test_rules_text_lint.py`
- **Audit and report** — `tools/vrb02/probe.gd`, `tools/vrb02/build_audit.py`, `tools/vrb02/result_3.md`

No TODO_DESIGN placeholders or new proof defaults were added. Changes are uncommitted. The open proof items are native pixel comparison and the two pre-existing supplemental numeral assertions.
