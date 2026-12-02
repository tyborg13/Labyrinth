# fix-19 round 2

Round 2 restores the expanded move’s rows and title, and styles cancelled actions using the shared Shock, Freeze, and Petrify predicate. Floor warnings still use the live activation. The round 1 fallback dispatch and reward-reveal teardown fixes are retained.

## Changed files

- `scripts/combat_board_view.gd` builds expanded rows from the full move, marks cancelled rows, draws the strikes, and routes cancelled hover regions to the existing status definitions. The retained HUD tracks projected rows through status changes. Both ground compass render paths draw the cancelled emblem and slash.
- `scripts/enemy_intent_compass.gd` preserves the round 1 landing compass for a partial move and supplies the unrestricted descriptor for a fully cancelled move. `scripts/stage_hover_refresh.gd` documents the status-sensitive inputs already used by the compass cache.
- `scripts/action_icon_library.gd` caches one luminance texture per key and retains source alpha. `scripts/intent_badges.gd` uses the same cache and two-pass slash on cancelled badges.
- `tools/fix19/intent_checks.gd` covers the four cases and cache reuse. `intent_cases.gd` and `intent_capture.gd` supply and verify the real-run-scene fixtures, with adjacent Godot UIDs. `native_proof.py` and `shock_proof_contract.json` run and validate the four captures. `compass_witness.gd` recognizes the cancelled Mortar compass in the original QA163 capture path.

## Four cases

| Case | Expanded rows and title | Details compass | Rest badge and red tiles |
| --- | --- | --- | --- |
| Shocked Mortar holding Lob Slag | The full Lob row and title are struck. Both hover regions use the existing Shock definition. | Cancelled attack emblem | Cancelled badge with no badge number. The held state keeps its marks and the board paints zero red tiles. |
| Shocked Storm Capacitor, Arc Lash | The attack row is struck. The surviving Charge reset uses the existing Charge icon on a normal row. The title stays normal. The cancelled row uses the Shock definition. | Normal support emblem | Cancelled attack badge with no badge number and zero red tiles. |
| Frozen Crawler, Skitter Strike | Movement, attack, and title are struck. The cancelled title and rows use the existing Frozen skip line. | Cancelled attack emblem | Cancelled badge with no badge number and zero red tiles. |
| Unrestricted Mortar holding Lob Slag | The round 1 row, title, and tooltip are ordinary. | Normal attack emblem | Ordinary numbered badge and five projected red tiles. |

An action that still lands keeps normal row paint. A partial move with movement alone keeps the round 1 compass result. Known Moves and pre-battle use their existing presentation paths.

## Verification

Headless logs are in `/private/tmp/labyrinth_codex/fix-19-r2/`.

| Check | Observed result | Log |
| --- | --- | --- |
| Intent cases, compass/preview/continuity suites | `FIX19 INTENT SUITES AND STATUS CACHE: PASS (0 failures)` | `intent-checks-final.log` |
| Greyscale cache | `FIX19 GREYSCALE CACHE keys=4 textures_created=4 redraws_per_key=100`. Each source variant kept its alpha and luminance, and every redraw reused the original four texture instances. | `intent-checks-final.log` |
| Real-scene fixture rehearsal | `FIX19 DETAILS CAPTURE FIXTURES: PASS (4/4 boards, mode=headless)` with cel look enabled and disabled. | `intent-capture-cel-final.log`, `intent-capture-headless.log` |
| FEL71 | 32 case lines passed, ending with `FEL71 continue_consumes_queue PASS`. | `fel71.log` |
| FEL72 | `FEL72 CHECK RESULT: PASS failures=0 baseline=false` | `fel72.log` |
| FEL73 | `FEL73 CHECKS: 7/7` | `fel73.log` |
| FEL74 | `FEL74 RESULT: PASS (0 failures)` | `fel74.log` |
| Shock witness | `SHK-01 WITNESS: 0 failures` | `shk01-witness.log` |
| Shock focused suites | `SHK-01 FOCUSED: 44057 checks, 19 failures`. `SUITE shock_rules: 0 failures`. The eight `threats_at_rest` and eleven `board_status_feedback` failures match the QA163 baseline assertion for assertion. | `shk01-focused.log` |
| Pass preview | `TEST RESULT: PASS` | `pass-preview.log` |
| Lob fallback | `QA163 LOB TAIL complete=true starts=1 ends=1 restarted=false sampled=56` | `lob-fallback.log` |
| Icefall fallback | `FIX19 ICEFALL FALLBACK: PASS (fall_starts=1 completions=1 wind_calls=0 normal_adapter=true bypassed=true)` | `icefall-fallback.log` |
| Reward free and Continue | `FIX19 DEPARTURE free-0: PASS (exit=0, callback_errors=0)`, `QA163 REWARD CONTINUE mode=reward cards=3 durable=true same_offer=true` | `departure.log`, `reward-continue.log` |
| UI identity lint | `Ran 25 tests in 3.993s`, `OK` | `ui-identity.log` |
| Python default group and rules text | `SELECTED MODULES: 23 of 59`, `Ran 199 tests in 25.985s`, `OK`, `PASS: Rules text lint (15 existing hits)` | `python-default-final.log` |

The baseline comparison uses `/private/tmp/labyrinth_codex/qa-163/focused/shk01-integration.log`. The final layout recheck, `shk01-layout-recheck.log`, again reported the same 19 assertions. The Python runner passed and reported that the Git timing cache is read-only.

To repeat the intent probe and the real-scene fixture check headlessly:

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fix-19 && LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id fix-19 --stream -- godot --headless --max-fps 60 --path . --script tools/fix19/intent_checks.gd
cd /Users/borgerding/workspace/Labyrinth.worktrees/fix-19 && LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id fix-19 --stream -- godot --headless --max-fps 60 --path . --script tools/fix19/intent_capture.gd
```

## Chosen defaults

The capture probe reuses the round 1 seed 83 and the authored fixture moves. The two single-enemy fixtures use tile `(6, 4)`, one turn of status, and three settling frames after switching Details on. The Capacitor’s Charge comes from its authored cap minus the authored loss on Shock. The cache probe uses the requested 100 redraws. Capture size and UI scale follow the brief. No `TODO_DESIGN` placeholders were needed.

The capture probe applies Freeze to the live combat snapshot after loading because save normalization removes the retired status. The production refresh renders the fixture in the real run scene.

## Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fix-19 && python3 -B tools/fix19/native_proof.py shock --output-dir /private/tmp/labyrinth_codex/fix-19-r2/native
```

The visual runner uses the real run scene, cel look, 1920×1080, and 100% UI scale. The output directory receives `shock-waiting-details.png`, `capacitor-shocked-details.png`, `frozen-mover-details.png`, `mortar-unshocked-details.png`, and `proof.json`. Native capture and visual inspection are pending.

# fix-19 round 3

## Changes

- `scripts/combat_board_view.gd` gives prose rows the same strike height as the title, half the font’s x-height above the baseline. Icon rows with numeric captions keep the middle of the icon box. The full row’s painted bounds set the line ends, including trailing numbers and modifier glyphs.
- `scripts/combat_engine.gd` stops the shared threat query at a fully skipped activation. It returns empty movement reach, attack reach, and projected attack, with the projected path anchored at the enemy’s current tile. Shock still goes through the normal query so surviving actions can contribute their warnings.
- `tools/fix19/intent_cases.gd` and `tools/fix19/intent_checks.gd` use a Petrified Crawler for the full-cancel case and check the reach, cancelled rows, title, compass, and existing Petrify tooltip. The probe also covers the reach guard for legacy Freeze data.
- `tools/fix19/intent_capture.gd` settles a separate production run scene for each case, frames the board using the unrestricted Mortar capture as reference, and reads the Capacitor and Crawler room title from the run’s combat room data. `tools/fix19/shock_proof_contract.json` expects `petrified-mover-details.png`.

## Headless capture rehearsal

| Capture | Room title | Subject in logical pixels | Intent and floor |
| --- | --- | --- | --- |
| `shock-waiting-details.png` | Room | (1136.47, 333.53) | Struck Lob Slag title and row, cancelled badge and attack compass, zero projected red tiles |
| `capacitor-shocked-details.png` | Bleak Spine | (1105.20, 499.46) | Strike through the Arc Lash prose, normal title and Charge row, normal support compass, zero projected red tiles |
| `petrified-mover-details.png` | Bleak Spine | (1105.20, 499.46) | Struck Skitter Strike title, movement and attack rows, cancelled badge and attack compass, zero movement and attack reach tiles |
| `mortar-unshocked-details.png` | Room | (1136.47, 333.53) | Normal title, row, attack compass, numbered badge, and five projected red tiles |

The framing check requires the subject in x 200–1720 and y 200–900. It checks the floor, enemy body, and compass tile against the viewport, and the HUD’s raw bounds and laid-out pieces against an inset viewport. It also checks that the badge does not overlap a status chip. The same check runs in framebuffer coordinates during native capture.

The old Frozen capture showed Details reach produced by `CombatEngine._compute_threat_coverage`. The target plan had already been cancelled, but the coverage builder still expanded movement and attack range from the original intent. The run scene forwarded those results to the board’s movement and attack overlays, which drew the pale movement outlines and pink/red attack fills around the Crawler and hero. The reproduction printed `FIX19 R2 COVERAGE REPLAY: cancelled_plan_attacks=0 move=11 attack=21`. The fixed real-scene rehearsal printed `FIX19 PETRIFIED DETAILS FLOOR: move=0 attack=0`.

This build’s Petrify card applies Stagger, and save normalization clears the retired Petrify status. The fixture invokes the retained Petrify combat resolver on the mounted fight after loading, including the resolver’s authored Block. The proof exercises the runtime status on the real board. Obtaining Petrify from normal play would require a separate gameplay change.

## Round 3 verification

Logs are in `/private/tmp/labyrinth_codex/fix-19-r3/`.

| Check | Observed result | Log |
| --- | --- | --- |
| Intent, compass, preview, continuity, and status cases | `FIX19 INTENT SUITES AND STATUS CACHE: PASS (0 failures)` | `intent-checks-final.log` |
| Greyscale cache | `FIX19 GREYSCALE CACHE keys=4 textures_created=4 redraws_per_key=100` | `intent-checks-final.log` |
| Capture framing rehearsal, cel and plain | `FIX19 DETAILS CAPTURE FIXTURES: PASS (4/4 boards, mode=headless)` in both runs | `intent-capture-final.log`, `intent-capture-plain.log` |
| FEL71 | 32 cases passed, ending with `FEL71 continue_consumes_queue PASS`. | `fel71.log` |
| FEL72 | `FEL72 CHECK RESULT: PASS failures=0 baseline=false` | `fel72.log` |
| FEL73 | `FEL73 CHECKS: 7/7` | `fel73.log` |
| FEL74 | `FEL74 RESULT: PASS (0 failures)` | `fel74.log` |
| Shock witness | `SHK-01 WITNESS: 0 failures` | `shk01-witness-final.log` |
| Shock focused suites | `SHK-01 FOCUSED: 44057 checks, 19 failures`, `SUITE shock_rules: 0 failures`, `SUITE enemy_pathfinding: 0 failures` | `shk01-focused-final.log` |
| Pass preview | `TEST RESULT: PASS` | `pass-preview.log` |
| Lob fallback | `QA163 LOB TAIL complete=true starts=1 ends=1 restarted=false sampled=56` | `lob-fallback.log` |
| Icefall fallback | `FIX19 ICEFALL FALLBACK: PASS (fall_starts=1 completions=1 wind_calls=0 normal_adapter=true bypassed=true)` | `icefall-fallback.log` |
| Reward free and Continue | `FIX19 DEPARTURE free-0: PASS (exit=0, callback_errors=0)`, `FIX19 DEPARTURE save-quit: PASS (exit=0, callback_errors=0)`, `QA163 REWARD CONTINUE mode=reward cards=3 durable=true same_offer=true` | `departure.log`, `reward-continue.log` |
| UI identity lint | `Ran 25 tests in 4.069s`, `OK` | `ui-identity.log` |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 199 tests in 26.499s`, `OK` | `python-default.log` |
| Rules text lint | `PASS: Rules text lint (15 existing hits)` | `rules-text.log` |

The eight `threats_at_rest` and eleven `board_status_feedback` failures match both the QA163 baseline and round 2 assertion for assertion. `git diff --check` passed. The Python runner reported the expected read-only Git timing cache. The full Godot suite was outside this round.

## Chosen defaults

The proof reuses seed 83 and selects the generated depth-one combat room for the Capacitor and Crawler, with a rightward entry. The reference framing rectangle is `Rect2(200, 52, 1520, 658)`. The check uses a 12 px HUD edge margin, two consecutive settled frames, and a 12-second deadline. These values are confined to the proof. No `TODO_DESIGN` placeholders were needed.

## Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fix-19 && python3 -B tools/fix19/native_proof.py shock --output-dir /private/tmp/labyrinth_codex/fix-19-r3/native
```

The windowed runner captures the four files listed above with cel look at 1920×1080 and 100% UI scale. Its contract writes `proof.json` to the same directory. Round 3 native captures and inspection are pending.
