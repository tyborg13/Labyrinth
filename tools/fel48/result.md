# fel-48 implementation and proof

Burrow Grub's expanded move shows the existing **Burrow** title and burrow icon. The effect caption is hidden when the visible token word, trimmed and compared case-insensitively as a whole string, repeats the title. The rule preserves the raw token, icon, number, tone, modifiers, tooltip and plain text. It leaves an iconless match visible. The compact chip, action banner, combat log and forecast continue to use their existing data and render paths.

## Requirements

1. `ActionIconLibrary.move_title_replaces_token_word` handles the shared comparison. The board uses the same projected text in drawing and width measurement. Burrow's measured token row goes from 145 to 49 board units, and the corresponding contour line and collision reservation go from 153 to 57. The title rectangle is identical. Known Moves uses the same comparison for its generated summary when the move socket already displays the token's icon. The Grimoire and pre-battle rows retain the underlying summary as the title's accessibility description.
2. The release comparison covers all 137 authored moves from 44 enemy definitions, including Guardians and dragons. It compares visible words, original token lists, plain text, row widths, rects and collision reservations where applicable. All 680 unchanged receipts compare exactly. Five changed receipts describe Burrow, including four live surfaces and one supplemental popup width measurement.
3. The production change adds no `Array[T]` assignments. The probes use untyped arrays and packed strings for their collections.

## Surfaces

- Expanded combat board intent callout, including the boss path.
- Turn-order portrait hover and focus, which expand the same board callout.
- Pre-battle foe hover and pinned inspection, which share the Known Moves row builder.
- Grimoire bestiary Moves list.
- Existing board popup width helper, covered as a supplemental headless measurement. The combat hover tooltip's descriptive copy keeps its original path.

The listed candidates Erupt, Kindle, Icefall, Charge, Groundsplit, Lob Slag, Crownfire, Hollow Gale, Crystal Mantle and Last Eclipse had identical receipts. No authored token had an exact title match and lacked an icon. The edge-case probe includes an iconless match and confirms that the word remains visible.

## Headless comparison

The release checkout and branch both resolve to base commit `d4397ee6a`. The probe loads each checkout's production scripts and uses the same authored move and layout inputs.

```text
FEL48 TABLE moves=137 surfaces=685
FEL48 MATCH RULES PASS (trimmed case-insensitive whole word, numeric and longer captions, iconless word, tooltip, modifiers, plain text)
FEL48 MOVE burrow_grub burrow board title="Burrow" before="Burrow" after=""
FEL48 MOVE burrow_grub burrow board_popup_measurement title="Burrow" before="Burrow" after=""
FEL48 MOVE burrow_grub burrow grimoire title="Burrow" before="Burrow" after=""
FEL48 MOVE burrow_grub burrow intent_popup title="Burrow" before="Burrow" after=""
FEL48 MOVE burrow_grub burrow portrait title="Burrow" before="Burrow" after=""
FEL48 SAME 680
FEL48 PASS changed=5 same=680
```

[Table log](/private/tmp/labyrinth_codex/fel-48/table-final-v2/table.log), [release receipts](/private/tmp/labyrinth_codex/fel-48/table-final-v2/release.json), [branch receipts](/private/tmp/labyrinth_codex/fel-48/table-final-v2/branch.json).

Rerun into a fresh output directory.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-48 && tools/fel48/table.sh /private/tmp/labyrinth_codex/fel-48/table-review --release-checkout ../release
```

## Proof for the design owner

Only one authored move changed. The second changed image pair uses another affected surface for that move, the Burrow Grub's pre-battle hover popup. The other pairs are Burrow expanded by board hover, Tharokh's Worldspine Claw expanded by board hover, and the Burrow Grub bestiary page.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-48 && tools/fel48/native.sh /private/tmp/labyrinth_codex/fel-48/native-review --release-checkout ../release
```

The command uses a temporary copy of the release project for the visual runner's generated state. It writes four 1920×1080 PNGs in each of `release/` and `branch/`, a SHA-256 line per image, and four `*_side_by_side.png` crops at the output root. The left half is release. The right half is the branch. It fails if an expected image is missing or the dimensions differ from 1920×1080.

The headless invocation added `--dry-run`. Both builds reported `FEL48 NATIVE PASS headless-dry-run captures=4/4`. The pair builder reported `FEL48 PAIRS PASS headless-dry-run pairs=4`. Headless Godot built and mounted the production foe tooltip directly after pointer hit verification. The windowed command waits for the real embedded tooltip. The dry run wrote logs and region receipts only. [Release probe log](/private/tmp/labyrinth_codex/fel-48/native-dry-run-final-v2/release/probe.log), [branch probe log](/private/tmp/labyrinth_codex/fel-48/native-dry-run-final-v2/branch/probe.log), [crop dry-run log](/private/tmp/labyrinth_codex/fel-48/native-dry-run-final-v2/pairs.log).

## Focused verification

| Check | Observed result |
| --- | --- |
| `tests/board_status_plates_test.gd` | `BOARD STATUS PLATES TEST RESULT: PASS (28624 assertions; 0 failures)` |
| `tests/combat_board_navigation_test.gd` | `COMBAT BOARD NAVIGATION TEST: PASS` |
| `tests/pre_battle_semantics_test.gd` | `PRE-BATTLE SEMANTICS TEST: PASS` |
| `tests/pre_battle_view_test.gd` | `PRE-BATTLE VIEW TEST: PASS` |
| `tests/grimoire_performance_test.gd` | `GRIMOIRE PERFORMANCE RESULT: PASS` |
| `tools/txt38/inventory.gd` using current `data/grimoire.json` | `TXT38 INVENTORY: PASS (44 creature pages, 137 move rows, 7 live controls)` |
| `python3 tests/test_ui_identity_lint.py` | `Ran 25 tests in 8.957s`, `OK` |
| `python3 tests/test_rules_text_lint.py` | `PASS: Rules text lint (16 existing hits)` |
| `python3 tools/run_python_suite.py --changed-since d4397ee6a --shards 4 --output-dir /private/tmp/labyrinth_codex/fel-48/python-default-verify` | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 31.883s`, `OK` |
| Nonempty native output | `FEL48 NONEMPTY status=2` |
| Missing picture in the crop step | `FEL48 PAIRS FAIL Missing or wrong-size image: burrow_board_1920x1080.png`, exit 1 as expected |

Godot checks used `tools/godot_task_runner.py --task-id fel-48 --stream` in headless mode. No full Godot or Python suite ran. Existing test assertions were left as supplied.

## Chosen defaults

- Table fixture `PROOF_CENTER` at (800, 460), `PROOF_TILE` at (4, 4), `GRID_EDGE` of 9 tiles, and `PROOF_ACTOR` of `enemy_1`. The test hero sits one tile to the right of the fixture enemy with `PROOF_HERO_HP` of 30.
- Native `RUN_SEED` 41027, with the existing STA01 combat fixtures. Reduced motion holds the two capture states steady. `CLEAR_POINTER` is (8, 8) in release and branch.
- `POPUP_TIMEOUT_MSEC` of 3000, `capture_timeout` of 120 seconds, and `CROP_MARGIN` of 24 pixels. Each crop uses the union of the two measured regions.

## Design placeholders and open issues

- No `TODO_DESIGN_*` placeholders.
- The native images still require a macOS window-server run. The implementation sandbox performed headless checks only.
- The historical `tools/txt34/pages.gd` probe hits the same `Invalid access to property or key 'enemy:ember_tick'` at line 75 on both builds. The pinned lore fixture lacks that entry. The branch runner timed out at 300 seconds and the release runner timed out at 60 seconds. The existing Inventory probe passed on all 44 current bestiary pages.
- The pre-battle view test emits `ERROR: 1 resources still in use at exit` on both builds and exits successfully. An earlier release native dry run also emitted this cleanup message.
- The Python default group passed. Its timing-cache write was denied by the read-only Git metadata sandbox.
- A concurrent rerun of the Python default group reported `FAILED (failures=1)` in `test_killing_runner_mid_godot_test_leaves_no_godot_child` with `AssertionError: False is not true : Child did not start`. The subsequent run with the other Godot checks finished passed all 196 tests. [Failed rerun summary](/private/tmp/labyrinth_codex/fel-48/python-default-final/summary.json), [passing run log](/private/tmp/labyrinth_codex/fel-48/python-default-verify.log).

Production edits are in `scripts/action_icon_library.gd`, `scripts/combat_board_view.gd`, `scripts/known_move_text.gd`, `scripts/pre_battle_inspection_view.gd` and `scripts/grimoire_creature_page.gd`. Proof scripts, contracts, sidecars and this report are in `tools/fel48/`. The worktree remains uncommitted.
