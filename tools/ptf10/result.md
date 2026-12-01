# ptf-10 implementation result

## Requirements

1. The hearth pins the hero's existing board Health plate at full opacity on
   the first board submission. The source stays active after Linger while the
   hero is still in the room. The next fight's board submission releases the
   source and the contextual plate starts hidden. The mouse and controller
   probes both measured 24/24 after Linger and observed the existing heal
   flash over the healed range.
2. The Hungry Door displayed all item-choice lines on release. The measured
   text was present inside the choice bounds in all three runs. The hover
   selector took the first concrete row, which was the surrendered item.
   Hovering the Reinforced Shield row or focusing the trade therefore showed
   Crimson Draught. Master reproduced the same issue. The shared path now
   shows the face for the hovered row and shows the named reward when the
   choice receives controller focus. The no-items choice retains its
   requirement line and its unavailable behavior.
3. The audit covered 75 other choices with both a loss and a gain. Tinker's
   Cart selected the surrendered item over the equipment. Windcut Bridge
   selected the item faces over the equipment and put its two items in one
   text row. Your Own Body grouped three items in one row. Ash Confessional
   and Mirror of Skins named their multipart transformations only in the
   hover preview. The shared presentation now renders each acquired item or
   spell replacement on its own row. Choice focus uses the existing
   multi-reward fit for choices with more than one named reward. The audit
   also found six healing choices that displayed the authored amount or
   percentage at full Health. Ash Confessional, Drowned Chapel, Hoarfrost
   Spring, Last Hearth, Patient Surgeon, and Whispering Well now show the
   resolved amount. The branch audit reported an empty defect list.
4. New typed arrays use typed declarations and append/assign operations. The
   UI identity ratchet passed with its existing baseline.

The event probe checks the live rows against the committed outcomes.

## Changed files

| File | Reason |
| --- | --- |
| `scripts/run_scene.gd` | Reconcile the hearth pin at board submission, including the room phase after Linger and the transition out. |
| `scripts/board_plate_visibility.gd` | Apply the `hearth` external source at full opacity immediately. |
| `scripts/event_rules.gd` | Supply availability to the formatter for amounts resolved by available choices. |
| `scripts/event_preview.gd` | Use committed deltas and expand item and transformation display rows in authored order. |
| `scripts/event_view_choice.gd` | Build and hit-test the actual choice rows. |
| `scripts/event_reward_preview.gd` | Select the matching preview for a row and combine named rewards for choice focus using the existing reward plates. |
| `scripts/event_hover_preview.gd` | Warm the row variants through the existing cache and route pointer motion to the live row. |
| `tools/ptf10/probe.gd` | Exercise the hearth and the event audit headlessly and implement the director's native capture mode. |
| `tools/ptf10/event_checks.gd` | Build real event states, record the live choice rows, and check results and previews. |
| `tools/ptf10/events_probe.gd` | Run the same event checks against master without depending on its hearth scene. |
| `tools/ptf10/plate_checks.gd` | Run the existing plate, status feedback, and cache suites independently of the older benchmark adapter. |
| `tools/ptf10/*.gd.uid` | Stable resource UIDs for the four Godot scripts. |
| `tools/ptf10/capture.sh` | Run the release and branch probes through the visual runner. |
| `tools/ptf10/proof_contract.json` | Require all 14 named 1920×1080 images in each run. |
| `tools/ptf10/result.md` | Record verification and the director's commands. |

## Headless proof

The hover list starts with the choice title, followed by each RichTextLabel in
order. `get_parsed_text()` returns a space for the inline Health image.

### Release · c2e7774fc

```text
PTF10 HEARTH arrive hero_plate_opacity=0.00 pinned=false input=mouse
PTF10 HEARTH after_linger hp=24/24 shown=false input=mouse
PTF10 HEARTH next_fight pinned=false input=mouse
PTF10 HEARTH arrive hero_plate_opacity=0.00 pinned=false input=controller
PTF10 HEARTH after_linger hp=24/24 shown=false input=controller
PTF10 HEARTH next_fight pinned=false input=controller
PTF10 DOOR state=pack choice=item available=true rows=["Lose Crimson Draught.","Gain Reinforced Shield.","Gain 40 Embers."] hover=["lose_item:crimson_draught","lose_item:crimson_draught","lose_item:crimson_draught","lose_item:crimson_draught"] focus="lose_item:crimson_draught"
PTF10 DOOR state=pack choice=blood available=true rows=["Lose 6  .","Gain 110 Embers."] hover=["gain:ember","gain:ember","gain:ember"] focus="gain:ember"
PTF10 DOOR state=pack choice=leave available=true rows=[] hover=[""] focus=""
PTF10 DOOR state=equipped choice=item available=true rows=["Lose Crimson Draught.","Gain Reinforced Shield.","Gain 40 Embers."] hover=["lose_item:crimson_draught","lose_item:crimson_draught","lose_item:crimson_draught","lose_item:crimson_draught"] focus="lose_item:crimson_draught"
PTF10 DOOR state=equipped choice=blood available=true rows=["Lose 6  .","Gain 110 Embers."] hover=["gain:ember","gain:ember","gain:ember"] focus="gain:ember"
PTF10 DOOR state=equipped choice=leave available=true rows=[] hover=[""] focus=""
PTF10 DOOR state=none choice=item available=false rows=["Lose an item.","Gain Reinforced Shield.","Gain 40 Embers.","Requires an item."] hover=["","","","",""] focus=""
PTF10 DOOR state=none choice=blood available=true rows=["Lose 6  .","Gain 110 Embers."] hover=["gain:ember","gain:ember","gain:ember"] focus="gain:ember"
PTF10 DOOR state=none choice=leave available=true rows=[] hover=[""] focus=""
PTF10 EVENTS audited=75 defects=["hungry_door/item/pack: hover for relic shows lose_item:crimson_draught","hungry_door/item/pack: focus omits reinforced_shield","hungry_door/item/equipped: hover for relic shows lose_item:crimson_draught","hungry_door/item/equipped: focus omits reinforced_shield","ash_confessional/some: expected Heal 0  . saw Heal 8  .","ash_confessional/all: results share a row or appear only on hover 3 spells change: hover to see.","drowned_chapel/wash: expected Heal 0  . saw Heal 30% of your max  .","hoarfrost_spring/bathe: expected Heal 0  . saw Heal 10  .","last_hearth/warm: expected Heal 0  . saw Heal 50% of your max  .","mirror_of_skins/trade: results share a row or appear only on hover 3 spells change: hover to see.","patient_surgeon/stitches: expected Heal 0  . saw Heal 50% of your max  .","tinkers_cart/trade: hover for equipment shows lose_item:mirror_charm","tinkers_cart/trade: focus omits chain_guard","whispering_well/drink: expected Heal 0  . saw Heal 8  .","windcut_bridge/run: results share a row or appear only on hover Gain Bitter Tonic and Whetstone.","windcut_bridge/run: hover for equipment shows item:bitter_tonic,whetstone","windcut_bridge/run: focus omits pilgrim_vestments","your_own_body/search: results share a row or appear only on hover Gain Glacier Salts and Mirror Charm and Flash Powder."]
PTF10 PASS cases=104
```

Log at `/private/tmp/labyrinth-godot-home/ptf-10-1796086223880339000-46271/godot.log`.

### Master · 4c1547f19

```text
PTF10 DOOR state=pack choice=item available=true rows=["Lose Crimson Draught.","Gain Reinforced Shield.","Gain 40 Embers."] hover=["lose_item:crimson_draught","lose_item:crimson_draught","lose_item:crimson_draught","lose_item:crimson_draught"] focus="lose_item:crimson_draught"
PTF10 DOOR state=pack choice=blood available=true rows=["Lose 6  .","Gain 110 Embers."] hover=["","",""] focus=""
PTF10 DOOR state=pack choice=leave available=true rows=[] hover=[""] focus=""
PTF10 DOOR state=equipped choice=item available=true rows=["Lose Crimson Draught.","Gain Reinforced Shield.","Gain 40 Embers."] hover=["lose_item:crimson_draught","lose_item:crimson_draught","lose_item:crimson_draught","lose_item:crimson_draught"] focus="lose_item:crimson_draught"
PTF10 DOOR state=equipped choice=blood available=true rows=["Lose 6  .","Gain 110 Embers."] hover=["","",""] focus=""
PTF10 DOOR state=equipped choice=leave available=true rows=[] hover=[""] focus=""
PTF10 DOOR state=none choice=item available=false rows=["Lose an item.","Gain Reinforced Shield.","Gain 40 Embers.","Requires an item."] hover=["","","","",""] focus=""
PTF10 DOOR state=none choice=blood available=true rows=["Lose 6  .","Gain 110 Embers."] hover=["","",""] focus=""
PTF10 DOOR state=none choice=leave available=true rows=[] hover=[""] focus=""
PTF10 EVENTS audited=75 defects=["hungry_door/item/pack: hover for relic shows lose_item:crimson_draught","hungry_door/item/pack: focus omits reinforced_shield","hungry_door/item/equipped: hover for relic shows lose_item:crimson_draught","hungry_door/item/equipped: focus omits reinforced_shield","ash_confessional/some: expected Heal 0  . saw Heal 8  .","ash_confessional/all: results share a row or appear only on hover 3 spells change: hover to see.","drowned_chapel/wash: expected Heal 0  . saw Heal 30% of your max  .","hoarfrost_spring/bathe: expected Heal 0  . saw Heal 10  .","last_hearth/warm: expected Heal 0  . saw Heal 50% of your max  .","mirror_of_skins/trade: results share a row or appear only on hover 3 spells change: hover to see.","patient_surgeon/stitches: expected Heal 0  . saw Heal 50% of your max  .","tinkers_cart/trade: hover for equipment shows lose_item:jaw_trap","tinkers_cart/trade: focus omits dawnwalkers","whispering_well/drink: expected Heal 0  . saw Heal 8  .","windcut_bridge/run: results share a row or appear only on hover Gain Hourglass Sand and Whetstone.","windcut_bridge/run: hover for equipment shows item:hourglass_sand,whetstone","windcut_bridge/run: focus omits frostwalkers","your_own_body/search: results share a row or appear only on hover Gain Mirror Charm and Glacier Salts and Frost Snare."]
```

Log at `/private/tmp/labyrinth-godot-home/ptf-10-1796086028944010000-44583/godot.log`.

### ptf-10 working tree

```text
PTF10 HEARTH arrive hero_plate_opacity=1.00 pinned=true input=mouse
PTF10 HEARTH after_linger hp=24/24 shown=true input=mouse
PTF10 HEARTH next_fight pinned=false input=mouse
PTF10 HEARTH arrive hero_plate_opacity=1.00 pinned=true input=controller
PTF10 HEARTH after_linger hp=24/24 shown=true input=controller
PTF10 HEARTH next_fight pinned=false input=controller
PTF10 DOOR state=pack choice=item available=true rows=["Lose Crimson Draught.","Gain Reinforced Shield.","Gain 40 Embers."] hover=["relic:reinforced_shield","lose_item:crimson_draught","relic:reinforced_shield","gain:ember"] focus="relic:reinforced_shield"
PTF10 DOOR state=pack choice=blood available=true rows=["Lose 6  .","Gain 110 Embers."] hover=["gain:ember","gain:ember","gain:ember"] focus="gain:ember"
PTF10 DOOR state=pack choice=leave available=true rows=[] hover=[""] focus=""
PTF10 DOOR state=equipped choice=item available=true rows=["Lose Crimson Draught.","Gain Reinforced Shield.","Gain 40 Embers."] hover=["relic:reinforced_shield","lose_item:crimson_draught","relic:reinforced_shield","gain:ember"] focus="relic:reinforced_shield"
PTF10 DOOR state=equipped choice=blood available=true rows=["Lose 6  .","Gain 110 Embers."] hover=["gain:ember","gain:ember","gain:ember"] focus="gain:ember"
PTF10 DOOR state=equipped choice=leave available=true rows=[] hover=[""] focus=""
PTF10 DOOR state=none choice=item available=false rows=["Lose an item.","Gain Reinforced Shield.","Gain 40 Embers.","Requires an item."] hover=["","","","",""] focus=""
PTF10 DOOR state=none choice=blood available=true rows=["Lose 6  .","Gain 110 Embers."] hover=["gain:ember","gain:ember","gain:ember"] focus="gain:ember"
PTF10 DOOR state=none choice=leave available=true rows=[] hover=[""] focus=""
PTF10 EVENTS audited=75 defects=[]
PTF10 PASS cases=111
```

Log at `/private/tmp/labyrinth-godot-home/ptf-10-1796086189217423000-46158/godot.log`.

## Checks

| Check | Exact result |
| --- | --- |
| Branch headless proof | `PTF10 PASS cases=111` |
| Release headless comparison | `PTF10 PASS cases=104` with the baseline defect list above |
| Hearth suite | `PTF02 HEARTH CHECKS RESULT: PASS (279 checks, 0 failures)` |
| Plate, status feedback, and cache suites | `PTF10 PLATE CHECKS: PASS (3915 checks, 0 failures)` |
| Event view on branch, release and master | `Event view suite: 0 failures` on each. The branch and release each reported `Event view fit: 332 pages, 45 events × fresh/rich states`. The first branch run reported `Expired badge fades out and is removed` and `Event view suite: 1 failures`. |
| Event feedback | `Event feedback suite: 0 failures` |
| UI identity lint | `Ran 25 tests in 20.206s`, `OK` |
| Rules text lint | `PASS: Rules text lint (16 existing hits)`, `Ran 3 tests in 0.067s`, `OK` |
| Python default | Retry reported `INPUT GROUP default: always run`, `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 28.569s`, `OK`. The initial run reported `Ran 196 tests in 185.746s` and `FAILED (failures=4, errors=1)`. |
| Native capture contract | `PTF10 CAPTURE CONTRACT: 14 unique files per revision at 1920x1080`. Shell syntax check exited 0. |

The historical RD05 wrapper reported `RD05 FOCUSED: FAIL (23684 checks, 1 failures)`
on both release and the worktree. The `_enemy_intent_contour_layout` signature
in its profiling dependency differs from the board's signature. The focused
replacement above runs the current plate suites with their original assertions.
Branch and release headless proof both emitted the macOS certificate
diagnostic and an ObjectDB exit warning.

The Python default failures occurred in the 15-second program runner cases
(two timeouts), the 30-second approved-content smoke (timeout), the Godot
runner cleanup case (`Child did not start`), and the Steam Linux demo export
(60-second timeout). Its local timing cache write to the Git common directory
was denied by the sandbox. The shard results are at
`/private/tmp/labyrinth_codex/ptf-10/python-default/summary.json`.

All five cases passed when rerun separately from the concurrent Godot proofs.
The four commands below reported `Ran 2 tests in 8.530s`, `Ran 1 test in 1.999s`,
`Ran 1 test in 9.908s`, and `Ran 1 test in 4.443s`, each followed by `OK`.
The default-group retry passed all 196 tests. Its results are at
`/private/tmp/labyrinth_codex/ptf-10/python-default-retry/summary.json`.

### Exact headless commands

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/ptf-10
python3 tools/godot_task_runner.py --task-id ptf-10 --stream -- godot --headless --path . --script tools/ptf10/probe.gd
python3 tools/godot_task_runner.py --project /Users/borgerding/workspace/Labyrinth.worktrees/release --task-id ptf-10 --stream -- godot --headless --path . --script "$PWD/tools/ptf10/probe.gd" -- --baseline
python3 tools/godot_task_runner.py --project /Users/borgerding/workspace/Labyrinth --task-id ptf-10 --stream -- godot --headless --path /Users/borgerding/workspace/Labyrinth --script "$PWD/tools/ptf10/events_probe.gd"
python3 tools/godot_task_runner.py --task-id ptf-10 --stream -- godot --headless --path . --script tools/ptf02/hearth_checks.gd
python3 tools/godot_task_runner.py --task-id ptf-10 --stream -- godot --headless --path . --script tools/ptf10/plate_checks.gd
python3 tools/godot_task_runner.py --task-id ptf-10 --stream -- godot --headless --path . --script tools/rd05/focused_checks.gd
python3 tools/godot_task_runner.py --project /Users/borgerding/workspace/Labyrinth.worktrees/release --task-id ptf-10 --stream -- godot --headless --path . --script tools/rd05/focused_checks.gd
python3 tools/godot_task_runner.py --task-id ptf-10 --stream -- godot --headless --path . --script tests/event_view_test.gd
python3 tools/godot_task_runner.py --project /Users/borgerding/workspace/Labyrinth.worktrees/release --task-id ptf-10 --stream -- godot --headless --path . --script tests/event_view_test.gd
python3 tools/godot_task_runner.py --project /Users/borgerding/workspace/Labyrinth --task-id ptf-10 --stream -- godot --headless --path . --script tests/event_view_test.gd
python3 tools/godot_task_runner.py --task-id ptf-10 --stream -- godot --headless --path . --script tests/event_feedback_test.gd
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
GIT_OPTIONAL_LOCKS=0 python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir /private/tmp/labyrinth_codex/ptf-10/python-default
LABYRINTH_TASK_ID=ptf-10 python3 tests/test_program_suite_runner.py ProgramSuiteRunnerTests.test_real_parent_failure_and_timeout_fail_whole_run_and_name_child ProgramSuiteRunnerTests.test_real_parent_prints_whole_logs_in_manifest_order
LABYRINTH_TASK_ID=ptf-10 python3 tests/test_godot_task_runner.py GodotTaskRunnerTests.test_killing_runner_mid_godot_test_leaves_no_godot_child
LABYRINTH_TASK_ID=ptf-10 python3 tests/test_approved_content_manifest.py ApprovedContentManifestTests.test_approved_content
LABYRINTH_TASK_ID=ptf-10 python3 tests/test_demo_build.py DemoBuildTests.test_exported_name_resolves_before_user_folder
GIT_OPTIONAL_LOCKS=0 python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir /private/tmp/labyrinth_codex/ptf-10/python-default-retry
bash -n tools/ptf10/capture.sh
```

## TODO_DESIGN placeholders

`TODO_DESIGN_hungry_door` records the native legibility check from the brief.
Release's gain text is already in the measured rows. The shared hover and
focus path now shows the matching reward face.

## Chosen defaults

- The hearth fixture uses seed 721 and room `(-3, 3)`, with 20/24 Health and
  180 profile Embers. The generated route leads directly to a real encounter.
- The event fixture uses the existing seed 421 and Crimson Draught. A three-frame
  settle and an off-choice pointer position are proof settings.
- The probe uses the existing fixed viewport composition and motion. Its
  readiness watchdog is 10 seconds and the native runner gets 120 seconds
  to load the scene and encode all 14 PNGs per revision.

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/ptf-10 && tools/ptf10/capture.sh /Users/borgerding/workspace/Labyrinth.worktrees/release /private/tmp/labyrinth_codex/ptf-10/native
```

The command uses the real renderer through `tools/visual_probe_runner.py` at
1920×1080, 100% UI scale, with `LABYRINTH_CEL_LOOK=all`. It writes 14 pairs to
`native/release/` and `native/branch/`, with manifests at `native/release.json`
and `native/branch.json`. Names are `hearth_arrive.png`, `hearth_after_linger.png`,
and `door_<pack|equipped|none>_<rest|item_gain_1|item_gain_2|blood_gain_1>.png`.
The no-items trade hover images record attempted hover on its unavailable rows.

## Open issues

Native captures and the visual identity judgment are pending the design owner.
The worktree changes are uncommitted. The task helper reports
`contract_ready: false` with empty acceptance and proof fields. This report
uses the brief's low-risk contract. Task metadata is owned by the design owner.
