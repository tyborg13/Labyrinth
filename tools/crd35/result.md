# crd-35 implementation and proof

## Acceptance

1. The three catalog entries match the brief. The JSON comparison against `HEAD` found only the specified fields changed on those three cards. The other 306 entries match.
2. A new run through the ordinary automatic seed path compiled the same 13 IDs in the same order. The Gear-02 test saved and resumed a modern combat and verified the cards by ID in both run and combat definition lookup. It also resumed a legacy save and checked its legacy combat rules and display projections. The tutorial, legacy definitions, deck list, and save code are outside the patch.
3. Headless presentation checks saw the correct Time and visible tokens on the hand faces, Character Deck inspection faces, and Grimoire Granted Cards previews. The real hand keyword stack showed the correct Blink, Draw, Exhaust, Heal, and Empower rows through pointer hover and controller focus. The live Empower seal provided `Empower for 1 Health: +4 damage.` Native popup visibility and pixel-level clipping remain for renderer inspection. The Grimoire has no standalone pages for these cards. See `TODO_DESIGN_GRIMOIRE_CARD_PAGES` below.
4. The production combat resolver moved Shadow Step three tiles to a visible open tile before drawing exactly one card. Patch Up healed 3 with 5 missing Health and 2 with 2 missing Health. Both plays moved it to the Exhaust pile and removed it from the active piles. Bloody Lunge completed its Move and Strike, hitting for 9 normally and 13 when Empowered. Empower paid 1 Health at card finish. The ordered run-deck IDs remain the source for a fresh combat deck, so Exhaust is scoped to combat.
5. The rules text lint passed with 16 existing hits before and after. The tooltip, inline text, and Grimoire coverage checks passed. The UI identity check passed with 1,386 sites within its baseline plus exceptions.
6. `AnalyticsSnapshots.run_started` hashes `JSON.stringify(starting_deck)` with SHA-256. The array consists of ordered card IDs. The probe independently hashed the expected ID order and matched the production payload. The approved content inventory pins assets and exercises the production pack. It carries no card-data hash or definition pins, and its test passed in the Python default group. The Chronicle is separate from analytics and already derives run-specific deltas from the live catalog. No analytics schema or content manifest update was needed.

## Files changed

| File | Purpose |
|---|---|
| `data/cards.json` | Apply only the three approved card entries. |
| `tests/gear_02_rules_test.gd` | Assert the restored definitions, updated keyword discovery, and current save/resume behavior alongside the existing legacy cases. |
| `tests/run_tests.gd` | Update the existing targetless Patch Up confirmation and Shadow Step role-emblem assertions. |
| `tests/suites/card_pool_overhaul_suite.gd` | Exercise both Bloody Lunge modes using the modern definition. |
| `tests/suites/reach_rebalance_suite.gd` | Remove Shadow Step from the Move 4 exception list. |
| `tools/crd35/fixture.gd` | Share a seeded first ordinary fight and stage the three existing cards from its real deck. |
| `tools/crd35/probe.gd` | Verify the catalog, normal new-run deck and analytics hash, and play outcomes. |
| `tools/crd35/focused.gd` | Run selected existing card, keyword, Empower, starter, and Snare checks. |
| `tools/crd35/capture.gd` | Exercise and capture the game’s existing presentation surfaces. |
| `tools/crd35/capture.sh` | Launch the validated native capture into a fresh output directory. |
| `tools/crd35/capture_contract.json` | Require all 11 named 1920×1080 frames. |
| `tools/crd35/result.md` | Record requirements, test evidence and handoff commands. |

The heuristic specification contains no numeric entries for these three cards. The scoring assumptions are unchanged.

## Headless proof lines

```text
CRD35 DATA PASS: 3 changed cards; 306 unchanged.
CRD35 CARD id=shadow_step time=3 text="Blink 3, then Draw 1." PASS
CRD35 CARD id=patch_up time=2 text="Exhaust. Heal 3." PASS
CRD35 CARD id=bloody_lunge time=6 text="Move 2, then Strike for 9. Empower for 1 Health: +4 damage." PASS
CRD35 DECK ids_unchanged=true hash=e3eaefd9be008b8e5a29a3d815262ef8b70d47ae1b558b9f4a3bbafaeef7c2a9 PASS
CRD35 PLAY shadow_step blink_from=(4, 7) blink_to=(4, 4) distance=<=3 drew=1 PASS
CRD35 PLAY patch_up hp_before=19 hp_after=22 healed=3 exhausted=true PASS
CRD35 PLAY patch_up hp_before=22 hp_after=24 healed=2 exhausted=true PASS
CRD35 PLAY bloody_lunge empowered=true health_paid=1 damage=13 PASS
CRD35 PLAY bloody_lunge empowered=false health_paid=0 damage=9 PASS
CRD35 PASS cases=9
CRD35 TODO_DESIGN_GRIMOIRE_CARD_PAGES card=shadow_step preview=equipment:patched_cloak
CRD35 TODO_DESIGN_GRIMOIRE_CARD_PAGES card=patch_up preview=equipment:patched_cloak
CRD35 TODO_DESIGN_GRIMOIRE_CARD_PAGES card=bloody_lunge preview=equipment:training_sword
CRD35 CAPTURE PASS states=11 mode=headless
```

## Test results

```text
CRD35 FOCUSED: 688 checks, 0 failures
TEST RESULT: PASS
SUITE card_pool_overhaul: 0 failures
SUITE tooltip_consistency: 0 failures
GLOSSARY TODO_DESIGN: 0 []
GLOSSARY COVERAGE: 125 entries, 30 skills, 416 tokens checked; 309 cards scanned, 0 one-line contextual tooltips
SUITE glossary_coverage: 0 failures
SUITE inline_icon_description: 0 failures
SUITE reach_rebalance: 0 failures
PLA04 FOCUSED: 7781 checks, 0 failures
TEST RESULT: PASS
GEAR-02 RULES: PASS (578 checks, 0 failures)
TEST RESULT: PASS — committed save/resume boundary matrix
CARD DISPLAY OVERRIDES TEST RESULT: PASS (16744 checks, 0 failures)
PASS: Rules text lint (16 existing hits)
Hits by rule: sentence_start=1, pronoun=11, hedge=0, semicolon=2, spaced_dash=0, article=0, vocabulary=2, cut_vocabulary=0
PASS: UI identity lint (1386 sites within baseline + exceptions)
SELECTED MODULES: 23 of 59
Ran 196 tests in 32.902s
OK
```

The Python default-group [summary](/private/tmp/labyrinth_codex/crd35-python.GOVn2M/summary.json) and [isolation audit](/private/tmp/labyrinth_codex/crd35-python.GOVn2M/isolation-audit.md) are available locally. Its optional timing cache write under the shared Git directory was denied by the sandbox after the tests passed. Godot emitted a macOS system CA lookup diagnostic, and the passing save/resume and display tests logged cleanup diagnostics. The save/resume matrix also exercised intentional save errors.

## Starter heuristic before

```text
 1.  3.82  bloody_lunge  Bloody Lunge  [common, source=starter, time=6]
    Move 2, then Strike for 9.
 2.  3.35  patch_up  Patch Up  [common, source=starter, time=2]
    Gain 8 Block.
 3.  3.30  brace  Brace  [common, source=starter, time=1]
    Gain 6 Block.
 4.  3.30  sidestep_slash  Sidestep Slash  [common, source=starter, time=3]
    Move 2, then Strike for 5.
 5.  3.05  guarded_step  Guarded Step  [common, source=starter, time=3]
    Move 2, then gain 5 Block.
 6.  2.87  hamstring_shot  Low Sweep  [common, source=starter, time=4]
    Move 2, then Strike an adjacent enemy for 3 and Push the target 1 tile.
 7.  2.46  quick_stab  Quick Stab  [common, source=starter, time=2]
    Strike an adjacent enemy for 6.
 8.  2.35  shadow_step  Shadow Step  [common, source=starter, time=2]
    Move 4.
 9.  2.34  whirlwind_slash  Whirlwind Slash  [common, source=starter, time=5]
    Strike each adjacent tile for 8.
10.  2.11  pale_spark  Pale Spark  [common, source=starter, time=3]
    Deal 3 at Range 3.
11.  2.10  dull_bolt  Dull Bolt  [common, source=starter, time=4]
    Deal 4 at Range 3.
12.  1.66  waning_pulse  Waning Pulse  [common, source=starter, time=4]
    Deal 3 damage to each adjacent tile, then Push each enemy hit 1 tile.
```

## Starter heuristic after

```text
 1.  4.39  bloody_lunge  Bloody Lunge  [common, source=starter, time=6]
    Move 2, then Strike for 9. Empower for 1 Health: +4 damage.
 2.  3.50  patch_up  Patch Up  [common, source=starter, exhaust-card, time=2]
    Exhaust. Heal 3.
 3.  3.30  brace  Brace  [common, source=starter, time=1]
    Gain 6 Block.
 4.  3.30  sidestep_slash  Sidestep Slash  [common, source=starter, time=3]
    Move 2, then Strike for 5.
 5.  3.05  guarded_step  Guarded Step  [common, source=starter, time=3]
    Move 2, then gain 5 Block.
 6.  2.99  shadow_step  Shadow Step  [common, source=starter, time=3]
    Blink 3, then Draw 1.
 7.  2.87  hamstring_shot  Low Sweep  [common, source=starter, time=4]
    Move 2, then Strike an adjacent enemy for 3 and Push the target 1 tile.
 8.  2.46  quick_stab  Quick Stab  [common, source=starter, time=2]
    Strike an adjacent enemy for 6.
 9.  2.34  whirlwind_slash  Whirlwind Slash  [common, source=starter, time=5]
    Strike each adjacent tile for 8.
10.  2.11  pale_spark  Pale Spark  [common, source=starter, time=3]
    Deal 3 at Range 3.
11.  2.10  dull_bolt  Dull Bolt  [common, source=starter, time=4]
    Deal 4 at Range 3.
12.  1.66  waning_pulse  Waning Pulse  [common, source=starter, time=4]
    Deal 3 damage to each adjacent tile, then Push each enemy hit 1 tile.
```

## Commands run

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/crd-35
python3 tools/card_heuristic.py --starters
python3 tools/godot_task_runner.py --task-id crd-35 --stream -- godot --headless --path . --script tools/crd35/probe.gd
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id crd-35 --stream -- godot --headless --path . --script tools/crd35/capture.gd
python3 tools/godot_task_runner.py --task-id crd-35 --stream -- godot --headless --path . --script tools/crd35/focused.gd
PLA04_SUITES=card_pool_overhaul,reach_rebalance,tooltip_consistency,inline_icon_description,glossary_coverage python3 tools/godot_task_runner.py --task-id crd-35 --stream -- godot --headless --path . --script tools/pla04/focused_suites.gd
python3 tools/godot_task_runner.py --task-id crd-35 --stream -- godot --headless --path . --script tests/gear_02_rules_test.gd
python3 tools/godot_task_runner.py --task-id crd-35 --stream -- godot --headless --path . --script tests/save_resume_boundary_test.gd
python3 tools/godot_task_runner.py --task-id crd-35 --stream -- godot --headless --path . --script tests/card_display_overrides_test.gd
python3 tests/test_rules_text_lint.py
python3 tests/test_ui_identity_lint.py
python3 tools/ui_identity_lint.py check
LABYRINTH_TASK_ID=crd-35 python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir /private/tmp/labyrinth_codex/crd35-python.GOVn2M
bash -n tools/crd35/capture.sh
python3 -m json.tool tools/crd35/capture_contract.json >/dev/null
git diff --check
```

The catalog comparison used this command from the same directory.

```sh
python3 - <<'PY'
import json, subprocess
from pathlib import Path
before = json.loads(subprocess.check_output(["git", "show", "HEAD:data/cards.json"]))
after = json.loads(Path("data/cards.json").read_text())
assert before.keys() == after.keys()
owned = {
    "shadow_step": {"time", "description", "actions"},
    "patch_up": {"burn", "description", "actions"},
    "bloody_lunge": {"description", "empower"},
}
observed = {}
for card in before:
    a, b = before[card], after[card]
    fields = {key for key in a.keys() | b.keys() if a.get(key) != b.get(key)}
    if fields:
        observed[card] = fields
assert observed == owned, observed
print(f"CRD35 DATA PASS: {len(observed)} changed cards; {len(after) - len(observed)} unchanged.")
PY
```

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/crd-35 && tools/crd35/capture.sh /private/tmp/labyrinth_codex/crd35-native
```

The script writes to a fresh `/private/tmp/labyrinth_codex/crd35-native/crd35.XXXXXX/` directory using the native renderer with `LABYRINTH_CEL_LOOK=all`. The directory contains `hand_1920x1080.png`, one `<card_id>_hover_1920x1080.png`, `<card_id>_deck_1920x1080.png`, and `<card_id>_grimoire_1920x1080.png` for each card, `bloody_lunge_empower_1920x1080.png`, `probe.log`, and the validated `captures.json`. This sandbox produced no native PNGs.

## TODO_DESIGN and open issues

- `TODO_DESIGN_GRIMOIRE_CARD_PAGES` records the absent standalone entries. The existing Patched Cloak and Training Sword pages show the three cards under Granted Cards and are used for capture.
- Native screenshots and the native Empower popup still need inspection for clipping, overflow, and correct display. The sandbox has no window-server access.
- Read-only `parallel_task.py status` reported `contract_ready: false` and empty contract fields in this worktree. The acceptance and proof above follow the supplied brief.

## Chosen defaults

- The proof uses seed `90211` and room `(1, -1)` for the deterministic first combat. It reorders existing hand and draw cards to put the three cards in hand.
- The Patch Up fixture uses 5 and 2 missing Health. The Strike fixture gives a real encounter enemy 40 Health so both damage amounts can be measured without a lethal clamp.
- The scripted pointer parks at `(1500, 650)` between captures. The capture uses the shared probe’s settle interval and the existing native tooltip deadline.
