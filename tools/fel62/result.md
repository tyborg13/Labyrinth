# fel-62 · A Block chip never floats alone

Contextual opacity hid the bar's paint while the group solver continued to place its frame and anchor defense chips at its right edge. Crowded groups left those chips at their displaced positions after the frame faded away.

## Acceptance

1. When a bar reaches zero opacity, its Block and Stoneskin chips are centered as one row on the undisplaced bar center before the solver applies any dodge. Pills and pips keep their offsets from the row's seat. The brief specifies a 2 px hidden gap. Release uses 3 px between shown chips, which the shown layout retains.
2. The hidden placement solves from the home rect using persistent chips, pills and pips. Existing painted groups and UI reservations constrain the move. Hidden frames and unpainted ordinal seats are absent from the hidden solve. A dodge can move the chip center by at most one bar height.
3. Fully shown groups use release geometry, including existing intent and marker reservations. All 12 all-shown samples across the three fights matched release exactly.
4. The original opacity clock supplies the linear fade fraction. The badge position follows sine ease-in-out for 0.20 s out and 0.12 s in. Reduced motion moves the badges at the first fade sample and keeps the centered seat at zero opacity. The original 1.2 s hold still applies.
5. The glide probe covers hero, enemy and illusion chips, pills and pips. Props keep their separate health and status draw paths.
6. The hidden endpoint is cached across fade samples. The focused probe measured one placement solve across 24 samples of a stable fade.

## Headless proof

```text
FEL62 ORPHAN release=810 FAIL
FEL62 DISTANCE release home=155.628px seat=155.628px hidden=810
FEL62 DISTANCE branch home=16.000px seat=0.000px hidden=811
FEL62 COVERAGE fights=3 pillar_guard_frames=29
FEL62 ORPHAN before=810 after=0 PASS
FEL62 SHOWN_SAME frames=12 diff=0 PASS
FEL62 GLIDE out=0.20 in=0.12 reduced=jump PASS
FEL62 SOLVES per_fade=1
```

The replay loads the real fixture through Continue and presses Pass through the live resolver. It supplies the missing post-draw boundary under headless Godot and measures the same geometry used by status painting. The shown comparison opens all bars against each settled fight and compares exact bar and chip rectangles. It also observes the live guard action beside a pillar.

Release and branch per-fight geometry, fixture manifests and Godot logs are stored under `/private/tmp/labyrinth_codex/fel62-proof/{release,branch}/<fight>/`. The release command exits 1 for the reproduced orphan failure. [Release fail-first log](/private/tmp/labyrinth_codex/fel62-proof/release.log) · [Branch comparison log](/private/tmp/labyrinth_codex/fel62-proof/branch-painted.log) · [Glide log](/private/tmp/labyrinth_codex/fel62-proof/glide-painted.log)

## Focused checks

| Check | Observed result | Log |
| --- | --- | --- |
| Board status plates | `BOARD STATUS PLATES TEST RESULT: PASS (28624 assertions; 0 failures)` | [Log](/private/tmp/labyrinth_codex/fel62-proof/board_status_plates_test-final.log) |
| Combat HUD badges | `COMBAT HUD BADGES TEST: PASS` | [Log](/private/tmp/labyrinth_codex/fel62-proof/combat_hud_badges_test-painted.log) |
| Threats at rest | `THREATS AT REST TEST RESULT: PASS (15386 assertions; includes compass suite)` | [Log](/private/tmp/labyrinth_codex/fel62-proof/threats_at_rest_test-final.log) |
| UI identity lint | `Ran 25 tests in 5.382s` · `OK` | [Log](/private/tmp/labyrinth_codex/fel62-proof/ui_identity-final.log) |
| Python default group | `SELECTED MODULES: 23 of 59` · `PASS: Rules text lint (16 existing hits)` · `Ran 196 tests in 28.829s` · `OK` | [Log](/private/tmp/labyrinth_codex/fel62-proof/python-default-final.log) |

## Proof for the design owner

Run in a windowed macOS session with Godot and ffmpeg.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-62 && python3 tools/fel62/native_capture.py
```

This runs the director's existing movie probe via the visual probe runner for three rounds at 1920×1080 and 100% UI scale. It uses the original t3melee inputs and checks the result manifest, fixture scale and capture contract. The expected videos are `/private/tmp/labyrinth_codex/fel62-clips/release/t3melee.mp4` and `/private/tmp/labyrinth_codex/fel62-clips/branch/t3melee.mp4`. Each has a sibling `t3melee.json` and `t3melee_frames/clip.png`. The historical release screenshot passed the format contract. Fresh native captures are pending in the design owner's session.

## Files changed

- `scripts/board_status_plates.gd` centers the defense row while retaining chip definitions and paint.
- `scripts/board_status_layout_cache.gd` caches the painted-only hidden endpoints, interpolates badge geometry and invalidates the affected retained badge canvases.
- `scripts/board_hud_group_placement.gd` lets the hidden placement use the established search within one bar height.
- `scripts/combat_board_view.gd` wires the cached geometry into pip paint, caption clearance and opacity redraws.
- `tools/fel62/fight_probe.gd`, `fight_probe.gd.uid` and `headless_proof.py` capture and compare the live headless fights.
- `tools/fel62/glide_probe.gd` and `glide_probe.gd.uid` sample fades, reduced motion and obstacle handling.
- `tools/fel62/native_capture.py` and `native_contract.json` run and validate the native comparison.
- `tools/fel62/result.md` records the proof and handoff.

## TODO_DESIGN placeholders

None.

## Chosen defaults

- `FIXTURES` adds the seed-83 pillar guard and flank opponents and positions. `FIRST_INTENTS` schedules Bulwark first for the pillar guard. These fixtures are local to the proof.
- `SHOWN_FRAMES` samples four fully shown frames per fight. `PROOF_FPS` caps headless sampling at 60 fps. `PROOF_ROUNDS` and `INITIAL_SETTLE_SECONDS` follow the original three-round clip and its 0.8 s waits.
- `FRAME` provides a synthetic 138×34 px bar for the glide probe. `FADE_STEPS` divides each fade into 24 steps. `RECT_TOLERANCE` allows 0.01 px for floating-point rect comparisons.

## Open issues

Native comparison and visual inspection are pending. The Python runner could not refresh its optional timing cache under read-only Git metadata. All changes are uncommitted.

## Round 1

Committed tooltip lookups and forecast paint now reuse separate shown cache slots for the same actor key. The hidden placement cache retains two choices per actor and reuses a choice when the piece rects, nearby obstacles and placement bounds match. The actor cap and placement search are unchanged.

The focused probe stages a Block forecast from 5 to 12, moves the pointer within one tile across five fade ticks, and checks the committed tooltip and forecast paint on each tick.

```text
FEL62 SOLVES tooltip_fade ticks=5 solves=10 FAIL
FEL62 SOLVES tooltip_fade ticks=5 solves=2 PASS
FEL62 GLIDE out=0.20 in=0.12 reduced=jump PASS
FEL62 SOLVES per_fade=1
```

[Fail-first repro on 684afc547](/private/tmp/labyrinth_codex/fel62-proof/round-1/tooltip-before.log) · [Patched fade probe](/private/tmp/labyrinth_codex/fel62-proof/round-1/tooltip-after.log)

| Focused suite | Observed result |
| --- | --- |
| Board status plates | `BOARD STATUS PLATES TEST RESULT: PASS (28624 assertions; 0 failures)` |
| Combat HUD badges | `COMBAT HUD BADGES TEST: PASS` |
| Threats at rest | `THREATS AT REST TEST RESULT: PASS (15386 assertions; includes compass suite)` |

Three fresh branch replays against the round 0 release recordings.

```text
FEL62 DISTANCE release home=155.628px seat=155.628px hidden=810
FEL62 DISTANCE branch home=16.000px seat=0.000px hidden=450
FEL62 COVERAGE fights=3 pillar_guard_frames=10
FEL62 ORPHAN before=810 after=0 PASS
FEL62 SHOWN_SAME frames=12 diff=0 PASS
```

[Replay logs and capture paths](/private/tmp/labyrinth_codex/fel62-proof/round-1/fights.log)
