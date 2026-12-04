# fel-94 implementation result

Base `35ee56bf4`. Round 1 closes both hover gaps. The work is uncommitted in `codex/fel-94`.

## Round 1 changes

| File | Changed lines | Behavior |
|---|---|---|
| `scripts/run_scene.gd` | 20880–20881 | Pass the current board presentation to the existing raw-row reverse lookup at the hover refresh gate. |
| `scripts/combat_board_view.gd` | 4112–4113, 6070–6071, 8861 | Invalidate the overlay when its threat coverage changes, prepare its paint selector and use that selector for the projected fill and ring. |
| `scripts/threat_tiles.gd` | 149, 210–216 | Share the Round 0 single-target paint rule with the projected overlay. |
| `scripts/board_threat_isolation_paint.gd` | 5–34 | Match projected attacks to their threat rows and keep the overlay if any contributing preview on the tile needs paint. |
| `tools/fel94/interaction_check.gd` | 8, 16, 39–40, 98–176 | Exercise the real hover path plus non-hero targets and protected overlay fixtures. |
| `tools/fel94/result.md` | This report | Record the results, changed lines and windowed commands. |

## Acceptance

1. The existing `area: false` field identifies live non-area attack rows. The selected tile list, including `marker_tiles` during aim, must contain exactly one tile. Announcements, fixed areas, remote marks, rule coverage and Pass contacts retain their existing paint.
2. The shared rule excludes connector-only attacks from floor coverage, the hero-tile pulse and the projected hover overlay. The interaction controls cover area, announced, fixed, held, shared-tile and no-connector overlays.
3. Case 03 hero hover isolates `["enemy_1", "enemy_2", "enemy_3"]`. The same raw-row lookup finds the attacker on fixture Illusion and NPC tiles with empty floor coverage. The projected attack data, badge payloads and connector shapes survive enemy hover.
4. The archive contained zero published single-target rows without a connector. The interaction fixture separately keeps a hidden ground attack’s square, contour and pulse, keeps a hidden airborne attack’s arc, and clears the ground square when the attacker becomes visible.
5. The existing Pass `hero_hit` supplement still contributes its own coverage. The targeted card in case 02 preserves connector membership and the aiming input path. The Pass and targeting scripts were left untouched.
6. The non-area multi-tile intents in the replay are `arc_bolt`, `blinding_arc`, `call_wisps`, `needle`, `staff_bolt`, `static_lash`, `storm_claw` and `tempest_breath`. Their squares remain.

No existing assertions changed. The additional interaction fixtures cover the shared hover lookup and the projected overlay paint selector.

## Matched census

The archived `tools/fel90/states.json.gz` contains 1,694 turns total, including 72 fixture turns, in 232 fights. The replay uses the matching native tapes from `../fel-90/output/fel90/full` and verifies the recorded IDs and metadata. It scores the measurements with the fel-90 summary functions without rewriting the original census. A turn counts once per flag.

| Census | F4 buried zone | F5 buried source | F6 buried connector |
|---|---:|---:|---:|
| Original fel-90 | 1124/1694 (66.4%) | 290/1694 (17.1%) | 660/1694 (39.0%) |
| fel-93 base | 1124/1694 (66.4%) | 290/1694 (17.1%) | 660/1694 (39.0%) |
| fel-94 | 353/1694 (20.8%) | 286/1694 (16.9%) | 660/1694 (39.0%) |

F5 uses the production occlusion roster in each replay. The F5 flags dropped on `fixture-craghide-t03`, `s07-f10-t01`, `s13-f07-t01` and `s14-f11-t01`. Connector centerlines and source body areas matched across the two replays.

The [intent table](../../.godot/fel94-proof/round1/summary.md) covers 122 intent IDs and totals **1,902 → 722** intent-turns with floor paint. A given intent counts once per turn, even when multiple enemies use it. Skitter Strike contributes 261 → 0, Pelt 77 → 0 and Siphon 43 → 0.

Bleak Sanctum at `s16-f10-t03` is the maximum-hit case, with four live single-target rows aimed at the hero. It is already case 02. Cases 02, 03 and 05 went from one painted tile each to zero in the at-rest dry runs.

## Headless verification

Round 1 logs and capture inputs are in [.godot/fel94-proof/round1](../../.godot/fel94-proof/round1). Godot commands used the task-local runner.

| Check | Observed result |
|---|---|
| fel-94 replay and census | All 21 inputs reported `FEL94 REPLAY PASS` with `failures=0`. The combined result was `FEL94 MATCHED CENSUS PASS turns=1694`. |
| fel-93 origin | `FEL93 ORIGIN PASS cases=12 visible=11 hidden=1 head_landings=7 full_fade_dashes=88 failures=0` |
| fel-93 cost | `FEL93 COST PASS same_commands=true within_triangle_budget=true hover_reused=true` |
| fel-93 landing refresh | `FEL93 LANDING REFRESH PASS step_on=1 health_only=0 step_off=1 idle_rebuilds=0 idle_submissions=0` |
| fel-80 focused | `FEL80 FOCUSED CARD PLAY, INPUT LOCK, PASS: PASS (719 checks, 0 failures)` |
| Threats at rest | `THREATS AT REST TEST RESULT: PASS (15382 assertions; includes compass suite)` |
| UI identity lint | `Ran 25 tests in 42.399s` and `OK` |
| Python default group, serial | `INPUT GROUP default: always run`, `SELECTED MODULES: 25 of 61`, `Ran 201 tests in 68.822s` and `OK`. The optional shared Git timing-cache update reported `[Errno 1] Operation not permitted`. |
| fel-90 at-rest dry runs | `FEL90 DRY RUN PASS cases=3 state=applied coverage=equal view=1920x1080 ui_scale=1.0 cel=all` on both revisions |
| fel-90 hero-hover dry run | `FEL90 CASE 03 s08-f08-t02 state=applied coverage=equal owner_tiles=0 isolated=["enemy_1","enemy_2","enemy_3"]` and `FEL90 DRY RUN PASS cases=1 state=applied coverage=equal view=1920x1080 ui_scale=1.0 cel=all hover=player` |
| fel-94 interaction | `FEL94 TARGET role=illusion refresh=true isolated=["enemy_1"]`, `FEL94 TARGET role=npc refresh=true isolated=["enemy_1"]`, `FEL94 OVERLAY controls=area,announced,fixed,held,shared,fallback`, `FEL94 FALLBACK hidden_ground=enemy_2 hidden_airborne=enemy_1 Pass_hero_hit=kept`, `FEL94 AIM card=cinder_fusillade isolated=[] owners=[]` and `FEL94 INTERACTION PASS failures=0`. |

The Round 1 rerun reproduced the three failures recorded on the fel-93 base. Their assertions are unchanged.

- fel-89’s historical connector cost probe printed `FEL89 CROWDED per_frame commands=9 vertices=2716 triangles=2356` and `ERROR: Crowded connectors must retain their round-1 command count and geometry budget`. The fel-93 cost probe passes with that geometry.
- `tools/atk13/rule_audit.gd:37` reported `SCRIPT ERROR: Parse Error: The function signature doesn't match the parent. Parent signature is "_draw_cards_in_place(Dictionary, int, bool = <default>) -> Dictionary".` The runner ended with `error: Godot reported script or test failures despite exit code 0.` AREA02 TRUTH was blocked at parse time.
- `tools/atk14/rules_check.gd` printed `ATK14 RULES RESULT: PASS (0 failures)` but the runner rejected a prior `SCRIPT ERROR: Invalid access to property or key 'threats_at_rest' on a base object of type 'Dictionary'.` at `tests/suites/battlefield_fuel_suite.gd:104`.

## Proof for the design owner

The following commands target 1920×1080 at 100% UI scale. Fresh captures require the macOS window server. Case 02 covers both the requested case and the maximum-hit turn. All four commands are expected to pass, including the case 03 hero-hover isolation check on both revisions.

```sh
FEL94=/Users/borgerding/workspace/Labyrinth.worktrees/fel-94
FEL93=/Users/borgerding/workspace/Labyrinth.worktrees/fel-93
PROOF="$FEL94/.godot/fel94-proof/round1"

cd "$FEL93" && LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py tools/fel90/capture.gd \
  --task-id fel-94 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 \
  --proof-contract tools/fel90/hover_player_contract.json --result-manifest "$PROOF/window-before.json" \
  -- --case-numbers 2,3,5 --census "$PROOF/capture-before.json" --output "$PROOF/window-before"

cd "$FEL94" && LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py tools/fel90/capture.gd \
  --task-id fel-94 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 \
  --proof-contract tools/fel90/hover_player_contract.json --result-manifest "$PROOF/window-after.json" \
  -- --case-numbers 2,3,5 --census "$PROOF/capture-after.json" --output "$PROOF/window-after"

cd "$FEL93" && LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py tools/fel90/capture.gd \
  --task-id fel-94 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 \
  --proof-contract "$FEL94/tools/fel94/hover_contract.json" --result-manifest "$PROOF/window-hover-before.json" \
  -- --case-numbers 3 --hover-player --census "$PROOF/capture-before.json" --output "$PROOF/window-hover-before"

cd "$FEL94" && LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py tools/fel90/capture.gd \
  --task-id fel-94 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 \
  --proof-contract tools/fel94/hover_contract.json --result-manifest "$PROOF/window-hover-after.json" \
  -- --case-numbers 3 --hover-player --census "$PROOF/capture-after.json" --output "$PROOF/window-hover-after"
```

Replay regeneration uses the owner’s exact native tapes and the preserved fel-93 replay linked at `$PROOF/before`.

```sh
cd "$FEL94" && python3 tools/fel94/replay.py after \
  --tapes "$FEL94/../fel-90/output/fel90/full" --output "$PROOF/after"
cd "$FEL94" && python3 tools/fel94/census_summary.py --proof-dir "$PROOF" > "$PROOF/summary.md"
cd "$FEL94" && GIT_OPTIONAL_LOCKS=0 python3 tools/run_python_suite.py --shards 1 --changed-since HEAD \
  --output-dir "$PROOF/python-default"
```

## Chosen defaults

- Four replay workers (`WORKERS`). The existing task runner supplies its standard timeout.
- The hidden-source fixture uses case 03 with `visible_enemy_ids` set to an empty list, then restores the captured visibility. The fixture checks a ground source and an airborne source on the same hero tile.
- The Illusion and NPC share the case 03 non-hero fixture tile `OTHER_TARGET = Vector2i(4, 3)`. The projected-overlay controls use the same case’s hero tile and attacker IDs.

No `TODO_DESIGN` placeholders were needed.
