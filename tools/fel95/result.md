# fel-95 implementation result

Base `f6cb8bee3` on `codex/fel-95`. Medium risk. The implementation is uncommitted.

## Acceptance

1. At rest, every retained arc, floor arrow, and radial chevron has isolation alpha `0.0`. Area zones, intent badges and danger halos, Health forecasts, and the turn-order rail retain their current inputs.
2. Existing enemy isolation selects the source at `FOCUSED_ALPHA`. Board pointer hover and the controller tile cursor both ultimately call `_on_board_tile_hovered`. Turn-order portrait mouse enter and GUI focus enter both feed `_on_turn_order_enemy_hovered`. The guided intent-confirm phase can substitute its enemy tile in the same board hover path. Click-pinned intent details use the current hover for isolation. The pinned detail alone supplies no isolation key after the pointer leaves the board. Keyboard-only board navigation is available for selected movement-card destinations. The existing rail also accepts GUI focus.
3. Hero, Illusion, and NPC hover use the existing reverse lookup, including fel-94 connector-only attack rows. The existing public-mark hover path for held attacks also retains its isolation.
4. Legal hero Movement and move or blink card destinations select only live sources that cover the aim tile. The connector lookup reads raw marker rows and public held marks. It bypasses painted-floor membership and separate Pass contact fills. When a legal aim overlaps a forecast enemy footprint, the movement destination supplies the connector keys. An Illusion's movement action uses the existing hover path.
5. Aiming a card without a movement destination keeps direct enemy isolation. The input check covers a non-movement card aimed over the hero and over an enemy.
6. Details shows every retained connector, including during enemy focus. The existing button and shortcut use the same preference.
7. Animation lock and enemy turns clear connector focus. The Details choice carries across playback submissions.
8. The retained tween uses the existing `ISOLATION_SECONDS` of 0.12 seconds. Reduced motion snaps to the target alpha.
9. The production diff is confined to the connector visibility target and the movement-destination lookup. Geometry, style values, floor paint, cards, Pass, saves, and analytics keep their existing paths.

## Files

| File | Change |
|---|---|
| `scripts/threat_connector_style.gd` | Removed `CONNECTORS_ALWAYS`. |
| `scripts/board_threat_connectors.gd` | Resolve the retained alpha target from connector focus and Details. Continue using the existing transit mask and tween. |
| `scripts/board_threat_isolation.gd` | Resolve the connector-only movement destination selection from the existing action and targets. Keep the original isolation keys for floor zones and rail presentation. |
| `tools/fel95/context_check.gd` | Check every archived player turn and every legal Movement aim through RunScene. |
| `tools/fel95/input_check.gd` | Check pointer, controller board cursor, arrow-key card movement and GUI rail focus, Details, lock, enemy turns, fade and reduced motion. |
| `tools/fel95/capture.gd`, `capture_contract.json` | Matched before/after capture probe and 1920×1080 contract for cases 03 and 05. |
| `tools/fel95/*.gd.uid` | Godot resource IDs for the three new probes. |
| `tools/fel89/connector_probe.gd`, `connector_review_cases.gd`, `connector_cost_probe.gd`, `tools/fel93/cost_check.gd` | Update rest-specific expectations and switch geometry/transition fixtures to Details for their visible-source samples. |
| `tools/fel95/result.md` | Acceptance, verification, copy audit and owner capture commands. |

### Existing probe changes

| File and line | Before | After |
|---|---|---|
| `tools/fel89/connector_probe.gd:362,367,376` | Initial rest and exit expect alpha 1 for every source, including reduced motion. | Those samples expect alpha 0. Enemy focus still expects alpha 1 for the selected source. |
| `tools/fel89/connector_review_cases.gd:135,149` | An empty focus after a defeated or concealed rail source leaves the other line at alpha 1. | Empty focus returns the surviving line to alpha 0. |
| `tools/fel89/connector_review_cases.gd:245,292` | Wind transit and slide fixtures rely on the rest view to show settled and unaffected connectors. | The visible samples request Details. Their geometry and alpha assertions are unchanged. |
| `tools/fel89/connector_cost_probe.gd:37,56`, `tools/fel93/cost_check.gd:28,42` | Read submitted geometry at rest and then isolate a source. | Read submitted geometry with Details enabled, then switch it off when isolating a source. Geometry, submission reuse, and budget assertions are unchanged. |

## Input evidence

| Input | Headless witness |
|---|---|
| Mouse on an enemy or the hero | `input_check.gd` sends board mouse motion. `capture.gd` tests both ranked boards and drives the hit and safe movement aims through the same board receiver. |
| Controller board cursor | `input_check.gd` uses the existing controller board-tile selection path for the enemy, hero, and a threatened free Movement destination. |
| Keyboard | `input_check.gd` pushes Left with Guarded Step selected and checks the actual cursor and connector visibility at a legal card destination. Outside movement-card targeting, keyboard-only navigation can focus rail controls through GUI focus. It has no general combat board cursor. |
| Turn-order rail | `input_check.gd` exercises the actual portrait mouse and GUI-focus signal bindings. The rail supplies enemy focus. The board cursor handles unit and destination tiles. `rail_rebuild_probe.gd` also exercises routed pointer motion and rail replacement. |
| Illusion and NPC | `tools/fel94/interaction_check.gd` checks the existing raw-row lookup on both fixture units with empty floor coverage. |

## Player-facing copy audit

- [Guided tutorial](../../scripts/contextual_combat_tutorial.gd#L272) asks the player to hover or focus the crawler to reveal the next action. Its confirmation step describes that attack.
- [Grimoire Combat Board](../../data/grimoire.json#L122) describes damage, turn order, red tiles and the Details shortcut. It makes no claim that threat lines are always visible.
- The [Details tooltip](../../scripts/run_scene.gd#L21267) offers to show every enemy's full plan. [Intent tooltips and loop text](../../scripts/tooltip_loop_context.gd#L91) describe the selected intent or known move. No always-visible line claim was found. The audited text is unchanged.

## Headless proof

Logs and replay JSONL are under `.godot/fel95-proof/`. The focused replay reads the gzip census for case identity and the matching native tapes for exact Godot snapshots.

| Check | Observed result |
|---|---|
| fel-95 census | `FEL95 CONTEXT TOTAL PASS tapes=21 states=1694 enemy_foci=3301 destinations=10914 safe=4549 hit=6365 failures=0` |
| fel-94 single-target replay | `FEL94 REPLAY TOTAL PASS tapes=21 turns=1694 failures=0` |
| fel-95 input | `FEL95 INPUT PASS failures=0` |
| fel-94 raw hover and overlay | `FEL94 INTERACTION PASS failures=0` |
| fel-93 origin | `FEL93 ORIGIN PASS cases=12 visible=11 hidden=1 head_landings=7 full_fade_dashes=88 failures=0` |
| fel-93 cost | `FEL93 COST PASS same_commands=true within_triangle_budget=true hover_reused=true` |
| fel-93 landing refresh | `FEL93 LANDING REFRESH PASS step_on=1 health_only=0 step_off=1 idle_rebuilds=0 idle_submissions=0` |
| fel-89 connector and rail | `FEL89 CONNECTOR PROBE: PASS (0 failures)`, `FEL89B RAIL REBUILD: PASS (0 failures)` |
| fel-89 arc geometry | `FEL89 D1 GEOMETRY: PASS (0 failures)` |
| fel-89 arc timing | Initial `FEL89 D2 total: arcs=34707 max=0.595ms p99=0.207ms` and `FEL89 D2 TIMING: FAIL (1 failures)`. The isolated rerun reported `FEL89 D2 total: arcs=34707 max=0.332ms p99=0.184ms` and `FEL89 D2 TIMING: PASS (0 failures)`. The baseline reported `FEL89 D2 total: arcs=34707 max=0.452ms p99=0.194ms` and also passed. |
| fel-89 floor census | `FEL89B THREAT FLOOR CENSUS: 6 boards` |
| fel-89 threat zones | `FEL89B COVERAGE: PASS (0 failures)`, `FEL89B TINTS: PASS (0 failures)`, `FEL89B CACHE: PASS (0 failures)` |
| fel-89 floor round 1 | `FEL89B R1 F2: PASS (0 failures)`, `FEL89B R1 F3: PASS (0 failures)`, `FEL89B R1 F4: PASS (0 failures)`, `FEL89B R1 G3: PASS (0 failures)`, `FEL89B R1 G4: PASS (0 failures)`, `FEL89B R1 G5: PASS (0 failures)` |
| fel-89 release witnesses | `FEL89 C2 RULES WITNESS: held_turns=90 existing_area_checks=311 existing_area_failures=0 saves=141 combat_snapshots=113 saved_held_turns=35`, `FEL89 E6 TERMINAL WITNESS: 7 complete board records` |
| Threats at rest | `THREATS AT REST TEST RESULT: PASS (15382 assertions; includes compass suite)` |
| UI identity lint | `Ran 25 tests in 5.191s`, `OK` |
| Rules text lint | `Ran 5 tests in 7.885s`, `OK`, `PASS: Rules text lint (13 existing hits)` |
| Python default group, serial | `INPUT GROUP default: always run`, `SELECTED MODULES: 25 of 61`, `Ran 201 tests in 72.802s`, `OK`. The optional timing-cache write reported `[Errno 1] Operation not permitted` in the shared Git directory. |
| Capture probe before | `FEL95 CAPTURE PASS cases=2 scenes=12 view=1920x1080 ui_scale=1.0 before=true dry_run=true` |
| Capture probe after | `FEL95 CAPTURE PASS cases=2 scenes=12 view=1920x1080 ui_scale=1.0 before=false dry_run=true` |

The fel-89 F3 headless software sample wrote [f3_tile_diff.png](../../.godot/fel95-proof/round1/f3_tile_diff.png) with `changed_pixels=0`.

### Open issues

- The historical fel-89 cost assertion still reports `FEL89 CROWDED per_frame commands=9 vertices=2716 triangles=2356`, then `ERROR: Crowded connectors must retain their round-1 command count and geometry budget`. Those are the exact results recorded on the fel-94 baseline. The current fel-93 cost check passes.
- `tools/atk13/rule_audit.gd:37` still reports `SCRIPT ERROR: Parse Error: The function signature doesn't match the parent. Parent signature is "_draw_cards_in_place(Dictionary, int, bool = <default>) -> Dictionary".` The runner ends with `error: Godot reported script or test failures despite exit code 0.` The fel-94 baseline records the same failure.
- Native capture and inspection remain assigned to the design owner.

## Chosen defaults

- The census and single-target replays used four independent headless workers.
- The capture picks the first retained connector owner for attacker focus. Both cases selected `enemy_1`.
- Every normal-range Movement destination in both archived case snapshots had a live hit. The hit captures use the recorded range. The separate safe capture on each board uses the same replay with a proof-only aim range of 8. Case 03 checks `(4,1)` hit and `(7,4)` safe. Case 05 checks `(6,3)` hit and `(5,7)` safe.
- The capture and input probes add a 0.05-second proof margin after the production fade. The input check uses case 05 and the existing Guarded Step and Icebound Chains cards.

No `TODO_DESIGN` placeholders were needed.

## Proof for the design owner

Both commands capture six named scenes per case at 1920×1080 and 100% UI scale. The native runner verifies the output contract and writes each manifest. The baseline worktree is at `f6cb8bee3`. The driver can load the same probe by absolute path from that project.

```sh
FEL95=/Users/borgerding/workspace/Labyrinth.worktrees/fel-95
FEL94=/Users/borgerding/workspace/Labyrinth.worktrees/fel-94
PROOF="$FEL95/.godot/fel95-proof"

cd "$FEL94" && LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py "$FEL95/tools/fel95/capture.gd" \
  --task-id fel-95 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 \
  --proof-contract "$FEL95/tools/fel95/capture_contract.json" --result-manifest "$PROOF/window-before.json" \
  -- --before --hover-player --output "$PROOF/window-before"

cd "$FEL95" && LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py tools/fel95/capture.gd \
  --task-id fel-95 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 \
  --proof-contract tools/fel95/capture_contract.json --result-manifest "$PROOF/window-after.json" \
  -- --hover-player --output "$PROOF/window-after"
```

Expected capture names are `case-{03,05}-{rest,attacker,hover-player,move-hit,move-safe,all-intents}.png` under `window-before/` and `window-after/`. The native captures and visual inspection are pending because this workspace has no macOS window-server access. The brief assigns inspection-fixture preparation to the design owner.
