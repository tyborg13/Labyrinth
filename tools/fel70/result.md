# fel-70 Outcrop Health bar placement

## Cause and change

Release base `48be175fa` returned the full Outcrop canvas from `scripts/combat_board_view.gd:10171`. At line 10198 on release, the frame was placed relative to the canvas top. The full-rise painting starts at row 40 and its destination is calculated at line 10103. On the generated seed-1 Craghide board, the 184 px tile width puts row 40 at 29.677 px below the canvas top. The old frame bottom was 27.177 px above the painting. The frame height minus the existing offset puts the corrected bottom 2.500 px below the painting top.

1. **Placement.** The frame calculation at `scripts/combat_board_view.gd:10194` uses the full-rise painting top for Outcrops. The horizontal center, frame dimensions, art, fill, and notches use their existing geometry and paint code.
2. **Full-rise anchor throughout animation.** Both live and collapsing Outcrop entries use the same frame calculation. The focused check verified that the paint moved at mid-rise and mid-collapse and that the frame stayed at its full-rise position.
3. **Shared geometry.** The draw entry passes the frame to the bar and status painters. Damage preview uses the inset rect of that frame. Status hit testing uses the same frame helper. `scripts/intent_badges.gd:402` uses it for live bar collision and intent clearance, and floating text uses those rectangles for visible Outcrop bars.
4. **Scope.** The Outcrop body, hover, hit tests, shadows, occlusion and x-ray still use their original canvas. `_should_show_terrain_health_bar` and other terrain's frame calculation are unchanged. The crate rect matched release in the headless check. Native pixel parity is pending.
5. **Windows compatibility.** Typed arrays use typed temporaries or typed-return calls. No untyped literals or ternary results are assigned to typed arrays.

Frame placement uses the rect that was already being calculated for the draw entry at `scripts/combat_board_view.gd:11224`. This adds no recurring update or animation work, and the status painter reuses that rect. Floating-text clearance checks visible Outcrop bars during existing popup layout at line 14179. No timing benchmark was needed.

## Before and after

Both arms used `tools/fel70/check.gd` through the Godot task runner. Screen coordinates are projected from the actual board geometry in the headless viewport.

```text
Release, exit 1
FEL70 CAUSE: room=(-2, 1) tile=(2, 3) tile_width=184.000 bar_bottom_y=320.874 painting_top_y=348.051 expected_bottom_y=350.551 error_px=-29.677
FEL70 full rise frame top: FAIL
FEL70 screen bottom within 2 px: FAIL
FEL70 collision equals draw frame: PASS
FEL70 status plate tracks frame: PASS
FEL70 crate equals release: PASS
FEL70 mid-rise paint moved: PASS
FEL70 mid-rise frame top: FAIL
FEL70 mid-collapse paint moved: PASS
FEL70 mid-collapse frame top: FAIL
FEL70 CHECK: FAIL failures=4

Branch, exit 0
FEL70 CAUSE: room=(-2, 1) tile=(2, 3) tile_width=184.000 bar_bottom_y=350.551 painting_top_y=348.051 expected_bottom_y=350.551 error_px=0.000
FEL70 full rise frame top: PASS
FEL70 screen bottom within 2 px: PASS
FEL70 collision equals draw frame: PASS
FEL70 status plate tracks frame: PASS
FEL70 crate equals release: PASS
FEL70 mid-rise paint moved: PASS
FEL70 mid-rise frame top: PASS
FEL70 mid-collapse paint moved: PASS
FEL70 mid-collapse frame top: PASS
FEL70 CHECK: PASS failures=0
```

## Proof for the design owner

Use a prepared release worktree at `48be175fa` and an empty output directory. Both worktrees need their installed cel variants. The driver uses the visual-probe runner with the native display, 1920×1080, 100% UI scale, and `LABYRINTH_CEL_LOOK=all`.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-70 && bash tools/fel70/capture.sh /Users/borgerding/workspace/Labyrinth.worktrees/release /private/tmp/labyrinth_codex/fel-70/native-proof
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-70 && python3 tools/fel70/pixel_check.py /private/tmp/labyrinth_codex/fel-70/native-proof
```

Expected files are `native-proof/{release,branch}/{tharokh_idle,tharokh_card,craghide_card}.png` with matching geometry JSON files and one visual runner manifest per arm. The pixel checker reports each old/new bar-and-plate rectangle union and rejects any changed pixel outside it. Native captures and the measured union await a window-server run. The synthetic pixel test verified zero-diff idle and in-union card cases and rejected an out-of-union mutation in both an idle and a card frame.

Headless capture setup passed in both worktrees with the same witnesses.

```text
FEL70 WITNESS: tharokh_idle seed=1 room=(4, 0) turn=3 card= bars=[]
FEL70 WITNESS: tharokh_card seed=1 room=(4, 0) turn=3 card=sidestep_slash bars=["outcrop_1", "outcrop_2"]
FEL70 WITNESS: craghide_card seed=1 room=(-2, 1) turn=3 card=sidestep_slash bars=["outcrop_1", "outcrop_2"]
FEL70 CAPTURE SETUP: PASS headless=true
FEL70 PIXEL CHECK SELF-TEST: PASS (accepted union; rejected idle and card differences outside it)
```

## Focused verification

```text
FEL70 SUITE terrain_health_and_preview: PASS assertions=9 failures=0
FEL70 SUITE en04_enemies: PASS assertions=417 failures=0
FEL70 SUITE destruction_preview: PASS assertions=206 failures=0
FEL70 SUITE destruction_preview_privacy: PASS assertions=178 failures=0
FEL70 SUITE guardian_rules: PASS assertions=543 failures=0
FEL70 SUITE battlefield_rules: PASS assertions=636 failures=0
FEL70 SUITE battlefield_snapshot_feedback: PASS assertions=22 failures=0
FEL70 SUITE dragon_boss: PASS assertions=278 failures=0
FEL70 SUITE enemy_intent_continuity: PASS assertions=1918 failures=0
FEL70 SUITE battlefield_fuel: PASS assertions=78 failures=0
FEL70 SUITE dragon_spire_routes: PASS assertions=4 failures=0
FEL70 SUITE dragon_area_presentation: PASS assertions=15 failures=0
FEL70 SUITE bos01_rules: PASS assertions=421 failures=0
FEL70 SUITE guardian: PASS assertions=151 failures=0
FEL70 SUITE ground_targeting: PASS assertions=28 failures=0
FEL70 FOCUSED: PASS assertions=4904 failures=0
BOARD STATUS PLATES TEST RESULT: PASS (28612 assertions; 0 failures)
THREATS AT REST TEST RESULT: PASS (15382 assertions; includes compass suite)
TERRAIN PREVIEW PULSE: reduced=false draws=30/30
TERRAIN PREVIEW PULSE: reduced=true draws=0/0
PERF09 REDRAW GUARD: PASS (enemy action 12/48; hover 2/8; full-board invalidations 0/0)
EN04 ENEMIES PROBE CONTRACT: PASS (4 states, 1920x1080, UI scale 100%)
BOARD TILE TOOLTIPS: PASS checks=238 failures=0
BOARD TILE TOOLTIP LIVE: PASS (held mouse, idle controller, occupied tile, all mutation domains)
DRAGON TROPHY FEEDBACK: PASS
TEST RESULT: PASS
PASS: Rules text lint (15 existing hits)
```

The last generic pass line is from `burst_rules_test.gd`. All seven touched GDScripts passed the Godot parser check. UI identity lint reported `Ran 25 tests in 5.119s` and `OK`. The rules lint's unittest block reported `Ran 5 tests in 6.769s` and `OK`. Shell syntax and `git diff --check` passed.

`worldspine_rules_test.gd` reported `TRN-01 RULES RESULT: FAIL (2256 checks, 4 failures)` on both release and the branch. The same four assertions cover the Worldspine Tick burst and Rite of the Mountain cast order. The existing QA66 headless preview probe likewise reported `QA66 TERRAIN PULSE: 2 failures` on both arms for retained crate preview draws and pulsing colours. The current PERF09 test passed both motion settings. No test expectations changed. Focused verification only.

## Chosen defaults

- The headless geometry check uses Craghide's generated room and stages a seed-1 opening-room wooden crate on tile `(3, 3)`. Rise and collapse samples use progress `0.425` and `0.2`. The status alignment witness uses one Block.
- The capture fixture fast-forwards connecting rooms along the smoke route and gives each encounter up to eight turns to raise stone through the committed enemy turn rules. It tries the mounted hand in order through the production card handler.
- The capture uses the existing Always Health setting, which hides pristine terrain bars at rest and shows attack-covered ones, and existing reduced motion to stabilize stills. The capture clock uses 60 fps, readiness and selection waits are 120 and 18 frames, and the runner timeout is 90 seconds. Torch and intent proof clocks sample 0 seconds. The capture uses the Dummy audio driver.

No `TODO_DESIGN_*` placeholders were needed. Native visual comparison remains open. All changes are uncommitted.
