# qa-169 | Hit ground during forced movement

Base `797cce21e`. Low-risk presentation change. The production change is confined to `scripts/forced_displacement_playback.gd`.

1. The contact snapshot keeps the hit's resolved `surface_created`, `surface_replaced`, and `surface_removed` results, including tiles under the slider's destination footprint. Hooked Sweep submits Fire at alpha `1.0` on all six tiles from contact. If a hit and a pending trap or collision both write a tile, the staged snapshot replays that tile's visible journal entries in resolver order so the pending beat cannot hide the hit's ground.
2. Fire and Ice entry packets, traps, powder-keg bursts, collisions and Air wakes retain the release scheduler. Fire entry damage, its visible number and its sound use the mover's rest frame. An Air trap retains its centre until the entering mover rests, then submits the trigger, damage, cue and outgoing wake. Air leaves no persistent elemental surface.
3. Placement and replacement use `event.source.action_type` from the resolver's `_surface_source`. Attack types use the existing `GameData.ATTACK_ACTION_TYPES` list. A removal can instead carry the resolver's `event.source.source_kind == "direct_attack"` with no action type. The rule respects trap provenance (`source.actor_kind` and `source.causal_source_kind`), other source kinds, and the collision and ground-transport reasons on removal events. It uses no enemy, card or intent ID.
4. The same feedback beats still dispatch placement sounds and FX, damage floats, collision and recoil. Contact, rest, travel and Reduced Motion use the existing clocks. The journal classification and shared-tile reconstruction run during plan and snapshot construction. There is no new per-frame work.

The original fel-72 fixture has bare ground at `(5, 6)`. The resolver checks entry before it places Hooked Sweep's new Fire, so that fixture has no Fire entry packet. A second run of the same fixture starts with Fire at `(5, 6)` and witnesses the hero's genuine entry float at the original rest frame. A third run replaces a slider-triggered Ice trap's ground and verifies that the fire and the trap keep their separate timings. A focused stage witness covers direct removal. Rules, analytics and saves use the existing resolver and event journal.

## Headless proof

Logs and census manifests are in `/private/tmp/labyrinth_codex/qa169-proof/`. Baseline observations used the original playback source from `797cce21e` in the task worktree.

```text
FEL72 FAIL ashen_reaver/hooked_sweep tiles=6 frames=185 missing=14 first_missing=0
FEL72 CHECK RESULT: FAIL failures=1 baseline=false
QA169 CHECK RESULT: FAIL failures=4 baseline=false
```

The four qa-169 baseline failures were original Hooked Sweep, the Ice replacement, Reduced Motion Hooked Sweep, and direct removal. The pre-existing Fire and Air entry witnesses passed on release.

```text
FEL72 PASS ashen_reaver/hooked_sweep tiles=6 frames=185 missing=0 first_missing=-1
FEL72 CHECK RESULT: PASS failures=0 baseline=false
QA169 CHECK RESULT: PASS failures=0 baseline=false
FEL78 FOCUSED PASS: 998 checks, 0 failures
QA169 NEIGHBORS: 340 checks, 0 failures
TEST RESULT: PASS
```

All 42 fel-72 result rows passed. The qa-169 probe measured the same normal Hooked Sweep rest frame `8` and Reduced Motion rest frame `1` as release. The seeded Fire float appeared at frame `8`. The push and Air wake witnesses submitted their damage floats and sound at frame `11` on both revisions. The Ice trap still fired at frame `8`, and all six hit tiles were already Fire at contact.

The serial Python default group selected 25 modules and ended with `Ran 202 tests in 82.264s` and `OK`. Updating the shared timing cache was denied by the read-only Git sandbox. UI identity ended with `Ran 25 tests in 5.688s` and `OK`. Rules text ended with `Ran 5 tests in 9.216s`, `OK`, and `PASS: Rules text lint (13 existing hits)`.

```text
FEL77 HEADLESS PASS: 29/29 cases | /private/tmp/labyrinth_codex/qa169-proof/fel77-before/manifest.json
FEL77 HEADLESS PASS: 29/29 cases | /private/tmp/labyrinth_codex/qa169-proof/fel77-serial/manifest.json
```

One concurrent census reported `FEL77 vortex-wake: enemy_1 occlusion alpha did not recover within the advancing-frame budget`. Its alpha reached `1.0` after 14 advancing samples. The serial rerun passed all 29 cases with the original assertions.

`tools/fel78/focused.gd` runs `forced_movement`, `maneuver`, `wind_lock`, `board_surface`, `actor_presentation`, `dragon_area_presentation`, `maquette_presentation_surfaces`, `forced_movement_live`, and `slide_staleness`. The fel-78c checks cover moving bystander chip anchoring, contact death hold, same-tile Collision coverage and collision progress without a painter.

`tools/qa169/neighbors.gd` runs the original `tests/run_tests.gd` inline assertions `_test_forced_movement_uses_selected_straight_line`, `_test_tailwind_fletching_modifies_existing_forced_movement`, and `_test_hidden_enemy_movement_collision_does_not_leak_position`, plus `boss_area_rules_suite.gd`. The `ForcedMovementSuite` and `ManeuverSuite` calls from `tests/run_tests.gd` run in fel-78 focused. The full Godot suite did not run.

The neighbouring `tests/combat_motion_timing_test.gd` returned `COMBAT MOTION TIMING TEST RESULT: FAIL` on release and on the task. Both runs reported these same four assertions twice, across Normal and Reduced Motion.

```text
A multi-kill must expose its final card-play budget immediately, without counting each kill serially
The aggregate card-play reward must retain its exact total after feedback
Ground feedback must settle on the exact committed surface state
Timeout waiting for Ice overwrite; old Ice breaks while new Fire is shown
```

## Chosen defaults

- The proof reuses fel-72's seed `83`, 60 Hz presentation clock and actor positions. The check waits three process frames after each fixture load. The director clip uses the existing 60 fps MovieWriter pattern and fel-72's board-region thresholds.
- The extra headless fixtures use Updraft and a Warden at `(5, 4)`, landing at `(5, 2)`. The Air wake witness uses helper actor ID `2` at `(4, 2)` and three fixture damage. The Hooked Sweep Ice trap also uses three fixture damage. The synthetic removal clears Ice on that same Updraft landing tile.
- No `TODO_DESIGN` placeholders.

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-169 && tools/qa169/windowed.sh /Users/borgerding/workspace/Labyrinth.worktrees/release /private/tmp/labyrinth_codex/qa169-native
```

The wrapper uses `tools/visual_probe_runner.py` with `LABYRINTH_CEL_LOOK=all`, a 1920×1080 framebuffer and 100% UI scale. Both runs write `hooked_sweep.avi`, `contact.png`, `rest.png`, and `runner.json` under `qa169-native/before/` and `qa169-native/after/`. The release pass expects just `(5, 6)` to be absent at contact, then all six at rest. The task pass expects all six from contact through rest. The JSON contract validates both full-size board images. The windowed captures remain pending because this sandbox has no window-server access.

## Files

- `scripts/forced_displacement_playback.gd`
- `tools/qa169/check.gd` and its UID
- `tools/qa169/neighbors.gd` and its UID
- `tools/qa169/windowed.sh` and `tools/qa169/proof_contract.json`
- `tools/qa169/result.md`

The fel-72 and fel-78 probes and their assertions are unchanged. The work is uncommitted for the design owner.
