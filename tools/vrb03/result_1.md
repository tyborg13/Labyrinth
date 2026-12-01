# vrb-03 round 1

## 1. Hollow Gale live and inspection help

- `scripts/action_icon_library.gd:1984` allows only canonical damage concepts to override a damage token. Hollow Gale now uses the ordinary area damage token, with the same scaled amount and tooltip as the action without a glossary override. The separate rider still supplies Push 1.
- `data/enemies.json:1230` stores the exact release targeting sentence under Vaeloryx's `intent_presentation.hollow_gale.rule_help`. The existing projection at `scripts/known_move_text.gd:127` attaches it to the ring help for the combat board and inspection. The Grimoire icon and base summary match the reviewed revision.
- `tests/suites/dragon_feedback1_suite.gd:102` checks exactly one Push 1 token and its tooltip, the scaled damage token and its tooltip, and exactly one copy of the targeting sentence in each help surface. With the new test and the reviewed production code, the result was `VRB03 FOCUSED dragon_feedback1 checks=92 failures=5`. After the fix it was `VRB03 FOCUSED dragon_feedback1 checks=92 failures=0`.

The depth-six board returned these two exact probe lines.

```text
Before (cc2850574)
HOLLOW GALE BOARD "Takes half Stagger.\nPush\nMove the target 7 tiles straight away from the source, causing a Collision if blocked.\nHow far this attack reaches, in tiles, counted without diagonals.\nPush\nMove the target 1 tile straight away from the source, causing a Collision if blocked."

After
HOLLOW GALE BOARD "Takes half Stagger.\nDeal 7 damage in this attack's area.\nHow far this attack reaches, in tiles, counted without diagonals.\nPush\nMove the target 1 tile straight away from the source, causing a Collision if blocked.\nThis enemy damages you and your Illusions on Marked tiles, then Pushes you 1 tile away."
```

Both Grimoire projections printed `HOLLOW GALE GRIMOIRE icon=push summary=Melee 6 · Range 2 · Push 1 · @pattern(ring_1:2)`.

### Readers of the authored glossary key

- `scripts/action_icon_library.gd:417` canonicalizes the action's `glossary_key` for the action icon. The move icon uses that mapping via `scripts/known_move_text.gd:29`. Discovery uses the same mapping at `scripts/grimoire_library.gd:893`, and `data/grimoire.json` has a separate Hollow Gale topic. The authored key stays on the action, so these paths keep resolving Push.
- `scripts/action_icon_library.gd:1984` reads the action's key for the damage token. It now falls back to normal damage presentation when the canonical concept is Push.
- `scripts/tooltip_loop_context.gd:102` and the tooltip UI read glossary IDs on rendered tokens. The topic and clip definitions were also checked. Hollow Gale has no dedicated tooltip loop. Combat resolution and analytics use the action type and numeric fields. The stored action still carries its original data.

## 2. Marked tile title

- `tests/board_tile_tooltip_live_test.gd:65` expects `Marked` in the held controller stack. The run printed `LIVE TILE DOMAINS: PASS (traps, terrain, marks)` and `BOARD TILE TOOLTIP LIVE: PASS (held mouse, idle controller, occupied tile, all mutation domains)`.
- `tools/fel08/witness.gd:119` and `tools/fel08/door_witness.gd:167` now expect `Marked`. Both scripts passed the parser checks.

## 3. Typed save fixtures

`tools/vrb02/save_test.gd:10` and `:20` use `Typed.strings`. The run printed `VRB02 SAVE PASS: old discoveries redirect or disappear`.

## Verification

```text
PASS: Rules text lint (15 existing hits)
VRB02 ENEMY ART PASS intents=137
VRB03 R1 PARSER PASS scripts/action_icon_library.gd
VRB03 R1 PARSER PASS tests/board_tile_tooltip_live_test.gd
VRB03 R1 PARSER PASS tests/suites/dragon_feedback1_suite.gd
VRB03 R1 PARSER PASS tools/fel08/door_witness.gd
VRB03 R1 PARSER PASS tools/fel08/witness.gd
VRB03 R1 PARSER PASS tools/vrb02/save_test.gd
```

The comparison against its pinned release `6bc680615` printed `VRB03 REVIEW COMPARISON PASS`. Both arms returned the raw Eye receipt hash `94c1f706af6c307a4846f7a80832bfa94448d215d2a6b0903f791d3c15d410aa` and the 256-case outcome hash `a1cb391a35758b2ce9a09dce57d1db1d2abe0392429d008233457cb0b706e855`. The detailed comparison logs are under `.godot/vrb03-proof-oeck_60r/`.

The logs are under `.godot/vrb03-round1/`. The only new proof fixture value is depth 6, which exercises 7 live damage instead of the authored base 6. Full suites and windowed captures were outside this round's proof. No new `TODO_DESIGN` placeholders.

### Comparison command

The direct `python3 tools/vrb03/compare.py` invocation reported `Can't load script: tools/vrb03/saved_intent.gd`. Its release overlay removes the now-tracked vrb-03 proof scripts because they postdate the pinned release. The re-run used the comparison's existing entry point with an absolute path to those scripts.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/vrb-03
python3 - <<'PY'
from pathlib import Path
from runpy import run_path

main = run_path("tools/vrb03/compare.py")["main"]
main.__globals__["PROBES"] = Path.cwd() / "tools/vrb03"
main()
PY
```
