# fel-55 implementation and proof

Release baseline `4936e0cae`. The changes are uncommitted in `codex/fel-55`.

## Acceptance

1. **Placement.** `ActionCaptionReason` is a mouse-transparent child of `ActionBanner`. The text and optional icon form one centred group within the caption scrim.
2. **Pairing.** Caption ownership uses the actor key, including the source of ally-support steps. The same actor keeps the exact move title. A different actor gets the existing enemy display name while the reason is visible. The existing boss bar supplies the boss name, so the reason occupies the title slot. Frozen and other exact suffix matches display only once.
3. **Appearance.** The line uses the section role at 21 px in `TEXT_2`, with the title’s outline and shadow. Existing reason icons use a 21 px box and 6 px gap. The text box starts 2 px below the 38 px title. The shared scrim grows around the title and reason.
4. **Stability.** The reason moves with the caption, and changing its opacity does not re-layout the title or resubmit the board. Resting scrim geometry and patches match release on all sampled fixture frames.
5. **Timing.** The existing first-draw clock, 0.8 s hold plus 0.3 s fade, 0.9 s Redirected lifetime, and Reduced Motion alpha are preserved. A new reason replaces the current child contents. Replacing the caption clears that reason immediately. If an actor needed a temporary title, that title expires with the reason and the previous caption resumes.
6. **Layering.** The caption and reason draw on UI canvas 1. Board sprites, board HUD, effects and floating text draw in the board canvas below.

Native title and rest pixel comparison awaits a machine with a window server. Headless readback checks geometry and canvas order. For release, `covered` counts intersections with live sprite draw bounds as an occlusion proxy. Release footage gives the visual witness for the hourglass overlap.

## Files and functions

- `scripts/run_scene.gd` — `_apply_style()` installs the reason child, and `_set_action_banner()` tracks the current actor, clears replaced reasons and handles the temporary bare-name caption. `_layout_action_banner()` and the caption placement solver are unchanged.
- `scripts/intent_callouts.gd` — `frame()` retains the alpha curve, and `play()` fades the caption child. The added `CaptionReason` methods are `_ready()`, `present()`, `set_opacity()`, `remember_caption()`, `restore_caption()`, `clear()`, `hide_reason()`, `_layout()` and `_update_scrim()`. The legacy `layouts()` and `draw()` hooks were removed.
- `scripts/action_caption_scrim.gd` — `set_reason_rect()`, `caption_text_rect()` and `_draw()` extend the fitted scrim and invalidate its batch on footprint changes.
- `scripts/combat_board_view.gd` — The sliced and unsliced HUD painters stop submitting reasons on the board. Removed `scripts/intent_callout_layout.gd` and its UID.
- `tests/enemy_no_action_test.gd`, `tests/threats_at_rest_test.gd` and `tests/helpers/fix_11_callout_clock_suite.gd` now observe the caption reason. The old board paint observer `tests/helpers/enemy_no_action_hud_observer.gd` and its UID were retired.
- `tests/suites/board_status_plates_suite.gd`, `tests/suites/enemy_no_action_suite.gd`, `tests/suites/intent_chip_placement_suite.gd`, `tests/suites/threats_at_rest_suite.gd` and `tests/fixtures/intent_chip_proof_board.gd` update coverage tied to the former board placement or rise.
Affected test functions include `_initialize()`, `_test_live_playback()`, `_test_timing()` and `_caption_reason()` in the no-action test, and `_test_live_stage()` and `_caption_reason()` in the threats test. The clock helper updates its fake draw owner and its `_scene()`, `run()`, `_test_already_ended_state()`, detached-owner and lifecycle checks. The suite-level placement changes are in `_test_collision_consumers()`, `_test_frames()`, `check_board()`, `_test_callouts()` and the proof board’s `_draw_hud_render_layer()`.

- `tools/fel55/` contains the fixture arguments, headless and native sampler, comparison, pairing probe, pixel reader and capture contracts.

## Headless fixture evidence

The director’s unchanged storm, roc and t3melee arguments each completed three real `RunScene` rounds on release and branch. The same 21 callouts appeared in sequence across the two runs, with 5, 11 and 5 respectively. All branch callouts registered zero title overlaps, zero frame-to-frame displacement, and zero board coverage.

```text
FEL55 PLACE fixture=storm reason=No line of sight frames=67 title_overlap=37->0 max_frame_step_px=2.516->0.000 covered=67->0
FEL55 PLACE fixture=storm reason=Out of range frames=67 title_overlap=0->0 max_frame_step_px=2.986->0.000 covered=67->0
FEL55 PLACE fixture=storm reason=No line of sight frames=67 title_overlap=37->0 max_frame_step_px=2.981->0.000 covered=67->0
FEL55 PLACE fixture=storm reason=Out of range frames=67 title_overlap=0->0 max_frame_step_px=2.853->0.000 covered=66->0
FEL55 PLACE fixture=storm reason=Out of range frames=66 title_overlap=36->0 max_frame_step_px=2.865->0.000 covered=67->0
FEL55 PLACE fixture=roc reason=No line of sight frames=67 title_overlap=67->0 max_frame_step_px=2.863->0.000 covered=0->0
FEL55 PLACE fixture=roc reason=Out of range frames=67 title_overlap=0->0 max_frame_step_px=2.818->0.000 covered=67->0
FEL55 PLACE fixture=roc reason=Out of range frames=68 title_overlap=68->0 max_frame_step_px=2.771->0.000 covered=0->0
FEL55 PLACE fixture=roc reason=Out of range frames=67 title_overlap=66->0 max_frame_step_px=3.328->0.000 covered=0->0
FEL55 PLACE fixture=roc reason=Redirected frames=55 title_overlap=55->0 max_frame_step_px=3.218->0.000 covered=0->0
FEL55 PLACE fixture=roc reason=Out of range frames=67 title_overlap=67->0 max_frame_step_px=2.642->0.000 covered=0->0
FEL55 PLACE fixture=roc reason=Redirected frames=55 title_overlap=0->0 max_frame_step_px=3.940->0.000 covered=55->0
FEL55 PLACE fixture=roc reason=Out of range frames=67 title_overlap=0->0 max_frame_step_px=3.222->0.000 covered=0->0
FEL55 PLACE fixture=roc reason=Out of range frames=66 title_overlap=47->0 max_frame_step_px=3.202->0.000 covered=66->0
FEL55 PLACE fixture=roc reason=Out of range frames=68 title_overlap=0->0 max_frame_step_px=2.644->0.000 covered=68->0
FEL55 PLACE fixture=roc reason=Out of range frames=67 title_overlap=0->0 max_frame_step_px=2.942->0.000 covered=67->0
FEL55 PLACE fixture=t3melee reason=Out of range frames=68 title_overlap=0->0 max_frame_step_px=2.554->0.000 covered=68->0
FEL55 PLACE fixture=t3melee reason=Out of range frames=67 title_overlap=0->0 max_frame_step_px=2.985->0.000 covered=66->0
FEL55 PLACE fixture=t3melee reason=Out of range frames=67 title_overlap=0->0 max_frame_step_px=3.067->0.000 covered=67->0
FEL55 PLACE fixture=t3melee reason=Out of range frames=67 title_overlap=0->0 max_frame_step_px=2.611->0.000 covered=67->0
FEL55 PLACE fixture=t3melee reason=Out of range frames=66 title_overlap=48->0 max_frame_step_px=2.745->0.000 covered=44->0
FEL55 REGRESSION PASS
FEL55 GEOMETRY title_still=true rest_scrim=true
FEL55 PAIR same_actor=PASS other_actor=PASS boss_trim=PASS repeat_suppressed=PASS
```

The release-to-release invocation returned `FEL55 REGRESSION FAIL`. Release samples are under `/private/tmp/labyrinth_codex/fel55-baseline/`. Branch samples are under `/private/tmp/labyrinth_codex/fel55-delivery/`. Both directories contain one JSON manifest per fixture. A Reduced Motion storm replay also completed three rounds with all five callouts at zero overlap, displacement and board coverage. Its manifest is `/private/tmp/labyrinth_codex/fel55-reduced/storm/storm.json`. Headless runs produced no PNGs.

## Focused results

| Check | Result line |
| --- | --- |
| `tests/board_status_plates_test.gd`, including `board_status_plates_suite.gd` | `BOARD STATUS PLATES TEST RESULT: PASS (28616 assertions; 0 failures)` |
| `tests/enemy_no_action_test.gd` | `ENEMY NO ACTION TEST RESULT: PASS (789 assertions; 0 failures)` |
| `tests/en03_enemies_test.gd`, including the callout clock suite | `EN03 ENEMIES TEST RESULT: PASS (505 checks, 0 failures)` |
| `tests/threats_at_rest_test.gd`, including the focused intent-chip suite | `THREATS AT REST TEST RESULT: PASS (15386 assertions; includes compass suite)` |
| `tests/enc03_lob_probe.gd -- --check-only`, including Enc04 live playback | `ENC03 LOB PROBE: PASS (5 states; 0 failures)` |
| `tests/enc04_forecast_test.gd` | `ENC04 FORECAST TEST: PASS (128 configurations; 1554 checks; 0 failures)` |
| `tests/turn_clock_hud_probe.gd` | `TURN CLOCK HUD PROBE RESULT: PASS` |
| `tests/warband_ui_test.gd` | `Warband UI semantics: 0 failures` |
| UI identity lint | `Ran 25 tests in 5.327s`, `OK` |
| Rules text lint | `PASS: Rules text lint (16 existing hits)` |
| Typed array scan at HEAD | `TYPED ARRAY SCAN: 0 scripts; 0 new; 0 pre-existing` |
| Working-tree typed array scan | `TYPED ARRAY SCAN: 15 scripts; 0 new; 8 pre-existing` |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 29.501s`, `OK` |

Python logs and summary are under `/private/tmp/labyrinth_codex/fel55-python-delivery`. The runner’s attempt to update its shared timing cache hit the worktree’s Git write restriction after the tests passed.

## Open checks

- The standalone intent-chip probe produced `INTENT CHIP PROBE RESULT: FAIL (10 states; 26 failures; check_only=true)` on both release and branch, with identical assertion messages. Logs are `/private/tmp/fel55-release-intent-chip.log` and `/private/tmp/fel55-final-intent_chip_placement_probe.log`.
- The hurry probe produced `COMBAT FEEL PROBE TEST RESULT: FAIL` for frame-for-frame equality at the hero hand-off, also reproducible on release. The branch’s compared callouts retained identical start and end ticks. See `/private/tmp/fel55-release-hurry-check2.log` and `/private/tmp/fel55-hurry-final.log`.
- The ordinary timeline-only Combat Feel probe also produced `COMBAT FEEL PROBE TEST RESULT: FAIL` on both release and branch, with the same resolver-state comparison failure at all three speeds. Logs are `/private/tmp/fel55-release-combat-feel-probe.log` and `/private/tmp/fel55-delivery-combat_feel_probe.log`.
- The broader standalone Combat Feel test timed out in its RunScene integration check after 300 seconds on the branch and 60 seconds at the same boundary on release. The isolated action-pacing suite displayed the expected ally-support captions and reported the same 17 clock assertion failures on release and branch. Logs are `/private/tmp/fel55-final-combat_feel_test.log`, `/private/tmp/fel55-release-combat-feel-test.log`, `/private/tmp/fel55-release-action-pacing.log` and `/private/tmp/fel55-action-pacing.log`.
- Native RGBA proof and full-frame captures remain pending on the design owner’s windowed machine. The existing native-only caption consumers include the Warband, Beautify Feel, Dragon Pressure and Dragon Feedback probes.

## Proof for the design owner

Run the native sampler at 1920×1080 and 100% UI scale. Use fresh output directories. It writes the fixture PNGs, JSON, and visual runner manifest to the named paths. Each fixture gets a resting caption frame and a frame for every distinct reason. The pairing script writes four named PNGs to the runner's isolated `user://probes/fel55`. The native sampler reports `FEL55 TITLE still=…` and `FEL55 REST identical=…` from isolated RGBA draws using the release scrim and live caption geometry. It also saves the live root viewport for visual inspection.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-55 && python3 tools/fel55/run_sample.py storm /private/tmp/labyrinth_codex/fel55-native/storm --windowed
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-55 && python3 tools/fel55/run_sample.py roc /private/tmp/labyrinth_codex/fel55-native/roc --windowed
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-55 && python3 tools/fel55/run_sample.py t3melee /private/tmp/labyrinth_codex/fel55-native/t3melee --windowed
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-55 && python3 tools/fel55/run_sample.py storm /private/tmp/labyrinth_codex/fel55-native/storm-reduced --windowed --reduced-motion
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-55 && python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy --task-id fel-55 --timeout 60 --proof-contract tools/fel55/pair_proof.json --result-manifest /private/tmp/labyrinth_codex/fel55-native/pair.json tools/fel55/pair.gd
```

## Design placeholders and chosen defaults

No `TODO_DESIGN` placeholders. The proof uses a 60 FPS headless cap, eight settle frames and a 6 s pairing observation limit. The existing Noctyrax boss and a Warden caption exercise the pairing edges. The isolated pixel comparison uses a 256 px-high buffer and a 10 px ink margin. The native sampler has a 280 s limit for the three-round session, and the shorter pairing probe has a 60 s limit.

## Fix round 1

The design owner reported that round 0 passed the native title, rest and pairing checks. This round changes cancellation ownership, label coverage and the unused board scheduling path.

- `scripts/intent_callouts.gd` — `play()` and `_owns_reason()` require the reason's own playback to reach natural expiry in active combat before restoring a saved caption. `CaptionReason.cancel_caption()` clears the two lines on interruption. `CaptionReason._exit_tree()` also clears them during detachment.
- `scripts/run_scene.gd` — `_load_run_state()` cancels a live reason at the existing caption hide boundary. Every ordinary `_set_action_banner()` call discards the previous reason and saved caption before assigning the new title.
- `tests/enemy_no_action_test.gd` — `_test_live_playback()`, `_test_reason_labels()` and `_check_reason_label()` check the actual label and its draw signal, exact text and icon texture, effective alpha and placement. `tests/helpers/fix_11_callout_clock_suite.gd` updates the existing test double for cancellation.
- `scripts/board_layer_slices.gd` — `_hud_operations()` drops the empty callout submission. `scripts/board_aim_focus.gd` retires `route_top()` and its callout-only paths in `route_operation()`, `route()`, `_bind_canvas()` and `_present()`. `scripts/combat_board_view.gd` drops the empty board callout method.
- `tools/fel55/cancel.gd`, `board_frames.gd` and `compare_board_frames.py` contain the targeted proofs. No new permanent test modules.

### Cancellation evidence

Round 0 is commit `a251c23f1`. The probe stages real resolved reasons in RunScene. For `new_caption`, the two fields describe the cancelled caption. A separate assertion checks that the incoming caption remains visible.

```text
FEL55 CANCEL exit=defeat reason=normal title_after="Tunnel Crawler: Lunge" title_after_1_5s="Tunnel Crawler: Lunge"
FEL55 CANCEL exit=victory reason=normal title_after="Tunnel Crawler: Lunge" title_after_1_5s="Tunnel Crawler: Lunge"
FEL55 CANCEL exit=room reason=normal title_after="Tunnel Crawler: Lunge" title_after_1_5s="Tunnel Crawler: Lunge"
FEL55 CANCEL exit=reload reason=normal title_after="Tunnel Crawler: Lunge" title_after_1_5s="Tunnel Crawler: Lunge"
FEL55 CANCEL exit=scene_exit reason=normal title_after="Tunnel Crawler: Lunge" title_after_1_5s="Tunnel Crawler: Lunge"
FEL55 CANCEL exit=player_turn reason=normal title_after="" title_after_1_5s=""
FEL55 CANCEL exit=new_caption reason=normal title_after="" title_after_1_5s=""
FEL55 CANCEL exit=defeat reason=boss_immobilized title_after="Tunnel Crawler: Lunge" title_after_1_5s="Tunnel Crawler: Lunge"
FEL55 CANCEL exit=victory reason=boss_immobilized title_after="Tunnel Crawler: Lunge" title_after_1_5s="Tunnel Crawler: Lunge"
FEL55 CANCEL exit=room reason=boss_immobilized title_after="Tunnel Crawler: Lunge" title_after_1_5s="Tunnel Crawler: Lunge"
FEL55 CANCEL exit=reload reason=boss_immobilized title_after="" title_after_1_5s="Tunnel Crawler: Lunge"
FEL55 CANCEL exit=scene_exit reason=boss_immobilized title_after="Tunnel Crawler: Lunge" title_after_1_5s="Tunnel Crawler: Lunge"
FEL55 CANCEL exit=player_turn reason=boss_immobilized title_after="" title_after_1_5s=""
FEL55 CANCEL exit=new_caption reason=boss_immobilized title_after="" title_after_1_5s=""
FEL55 RESTORE natural_expiry=PASS
```

Fix round 1 output follows.

```text
FEL55 CANCEL exit=defeat reason=normal title_after="" title_after_1_5s=""
FEL55 CANCEL exit=victory reason=normal title_after="" title_after_1_5s=""
FEL55 CANCEL exit=room reason=normal title_after="" title_after_1_5s=""
FEL55 CANCEL exit=reload reason=normal title_after="" title_after_1_5s=""
FEL55 CANCEL exit=scene_exit reason=normal title_after="" title_after_1_5s=""
FEL55 CANCEL exit=player_turn reason=normal title_after="" title_after_1_5s=""
FEL55 CANCEL exit=new_caption reason=normal title_after="" title_after_1_5s=""
FEL55 CANCEL exit=defeat reason=boss_immobilized title_after="" title_after_1_5s=""
FEL55 CANCEL exit=victory reason=boss_immobilized title_after="" title_after_1_5s=""
FEL55 CANCEL exit=room reason=boss_immobilized title_after="" title_after_1_5s=""
FEL55 CANCEL exit=reload reason=boss_immobilized title_after="" title_after_1_5s=""
FEL55 CANCEL exit=scene_exit reason=boss_immobilized title_after="" title_after_1_5s=""
FEL55 CANCEL exit=player_turn reason=boss_immobilized title_after="" title_after_1_5s=""
FEL55 CANCEL exit=new_caption reason=boss_immobilized title_after="" title_after_1_5s=""
FEL55 RESTORE natural_expiry=PASS
```

### Verification

```text
FEL55 PAIR same_actor=PASS other_actor=PASS boss_trim=PASS repeat_suppressed=PASS
FEL55 REGRESSION PASS
FEL55 BOARD PLAN mode=rest identical=PASS scheduled=1->0 routed=1->0
FEL55 BOARD PLAN mode=aim identical=PASS scheduled=1->0 routed=1->0
ENEMY NO ACTION TEST RESULT: PASS (865 assertions; 0 failures)
THREATS AT REST TEST RESULT: PASS (15386 assertions; includes compass suite)
EN03 ENEMIES TEST RESULT: PASS (505 checks, 0 failures)
BOARD STATUS PLATES TEST RESULT: PASS (28616 assertions; 0 failures)
Ran 25 tests in 6.298s
OK
TYPED ARRAY SCAN: 19 scripts; 0 new; 8 pre-existing
```

Storm, roc and t3melee each completed three rounds. The 21 callouts had zero title overlap, displacement and coverage. Logs and manifests are under `/private/tmp/labyrinth_codex/fel55-fix1`, with individual placement results in `place.log`.

The headless board proof compares the remaining ordered HUD paint plans, bounds, z-order and modulation against round 0. The macOS headless renderer provides no framebuffer readback. Exact rest and aim pixel comparison remains open.

### Proof for the design owner

Use a disposable round-0 worktree for the baseline frames, with the same 1920×1080 sampling script in both worktrees. The last command compares the decoded pixels.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-55 && git worktree add --detach /private/tmp/labyrinth_codex/fel55-round0-render a251c23f1
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-55 && cp tools/fel55/board_frames.gd tools/fel55/board_frames.gd.uid /private/tmp/labyrinth_codex/fel55-round0-render/tools/fel55/
cd /private/tmp/labyrinth_codex/fel55-round0-render && python3 tools/godot_task_runner.py --task-id fel-55 --stream -- godot --headless --path . --import
cd /private/tmp/labyrinth_codex/fel55-round0-render && FEL55_BOARD_OUTPUT=/private/tmp/labyrinth_codex/fel55-fix1/native/round0 python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy --task-id fel-55 --expect-size 1920x1080 --min-images 2 tools/fel55/board_frames.gd
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-55 && FEL55_BOARD_OUTPUT=/private/tmp/labyrinth_codex/fel55-fix1/native/branch python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy --task-id fel-55 --expect-size 1920x1080 --min-images 2 tools/fel55/board_frames.gd
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-55 && python3 tools/fel55/compare_board_frames.py /private/tmp/labyrinth_codex/fel55-fix1/native/round0 /private/tmp/labyrinth_codex/fel55-fix1/native/branch --pixels
```

## Fix round 2

The design owner confirmed native rest and aim equality and unchanged storm and roc caption stills for round 1. This round changes departure cancellation, the existing label test, and the remaining references to the retired board operation.

- `scripts/intent_callouts.gd` — `_playback_active()` checks the application departure state, the run's leave and abandon flags, and the departure persistence marker. The round-1 cancellation path clears both lines before any restoration can run.
- `tests/enemy_no_action_test.gd` — `_check_reason_label()` intersects the label rectangle with its clipping ancestors and checks the icon's inherited opacity during the hold. `_effective_alpha()` serves both label and icon checks.
- `scripts/board_redraw_trace.gd`, `tools/fel10/inventory.py`, `tools/rd03/aim_focus_proof.gd`, `tools/rd07/board_ui_proof.gd`, `tools/rd08/integration_proof.gd` and `tools/gfix33/verify.gd` remove the obsolete operation or canvas entry. `tools/fel55/board_frames.gd` discovers the retired operation in the round-0 reference data for historical comparison.
- `tools/fel55/cancel.gd` exercises the existing RunScene departure handlers. The proof starts departure at 1.05 s and observes for 1.5 s. Window close and Save and Quit hold the real save barrier. The menu case holds the final scene handoff. Both holds release after the last sample.

### Round-1 departure reproduction

```text
FEL55 CANCEL exit=window_close reason=boss_immobilized title_after="" title_after_1_5s="Tunnel Crawler: Lunge"
FEL55 CANCEL exit=save_and_quit reason=boss_immobilized title_after="" title_after_1_5s="Tunnel Crawler: Lunge"
```

### Fix-round-2 cancellation

```text
FEL55 CANCEL exit=window_close reason=normal title_after="" title_after_1_5s=""
FEL55 CANCEL exit=window_close reason=boss_immobilized title_after="" title_after_1_5s=""
FEL55 CANCEL exit=save_and_quit reason=normal title_after="" title_after_1_5s=""
FEL55 CANCEL exit=save_and_quit reason=boss_immobilized title_after="" title_after_1_5s=""
FEL55 CANCEL exit=quit_to_menu reason=normal title_after="" title_after_1_5s=""
FEL55 CANCEL exit=quit_to_menu reason=boss_immobilized title_after="" title_after_1_5s=""
```

The existing 14 cancellation cases also reported two empty titles.


```text
FEL55 RESTORE natural_expiry=PASS
```

### Verification

| Check | Result |
| --- | --- |
| Existing no-action test | `PASS (542 assertions; 0 failures)` |
| Temporary mutation with banner clipping enabled | `FAIL (542 assertions; 10 failures)` |
| Temporary mutation with icon modulate alpha set to 0.0 | `FAIL (542 assertions; 2 failures)` |
| Threats at rest | `THREATS AT REST TEST RESULT: PASS (15386 assertions; includes compass suite)` |
| UI identity lint | `Ran 25 tests in 6.604s`, `OK` |
| Working-tree typed-array scan | `TYPED ARRAY SCAN: 24 scripts; 0 new; 10 pre-existing` |
| Rest and aim HUD plans against the saved round-0 sample | Both identical, with scheduled and routed counts each falling from 1 to 0 |

`python3 -B tools/fel10/census.py --inventory /private/tmp/labyrinth_codex/fel55-fix2/inventory.json` reported `FEL10 CENSUS rows=201 observed=0 kept=0 never_observed=169 audit_only=29 dormant=2 turns=0`. Round 0 had 202 rows. The only ID removed was `intent_callout`. The tracked-file search found no references to the removed method.

Logs, inventory JSON and temporary mutation scripts are under `/private/tmp/labyrinth_codex/fel55-fix2`. The task runner loaded the mutations from scratch scripts and the tracked files contain neither mutation.

## Round 3

The enemy reason is drawn by `BoardUnderlay/EnemyReasonOverlay`, a mouse-transparent sibling drawn after `CombatBoard` at the maximum canvas Z on layer 0. `UiLayer` is layer 1. The overlay samples the acting enemy's visible body and its own drawn health, intent and threat geometry on first paint. The outlined text and any icon are centred on that body and start with a 6 px gap above the anchor. The overlay clamps against the stage edges, then against the caption scrim and boss bar. It keeps the resulting rectangle until expiry, replacement or cancellation. Release's font, ink, outline, icons and alpha curves are used. All reasons are stationary at both Reduced Motion settings.

### Changed files and functions

- `scripts/intent_callouts.gd` — `frame()` drops the rise and keeps the release alpha curves. `ReasonOverlay._ready()`, `present()`, `set_opacity()`, `_draw()`, `_limits()`, `clear()` and `_exit_tree()` handle first paint, retained position, opacity and removal. `overlay()`, `play()`, `cancel()` and `_playback_active()` own one reason at a time and preserve departure and combat guards. Removed the caption setup, pairing, repeat suppression and restore helpers.
- `scripts/intent_callout_layout.gd` and `.gd.uid` — restored the release script identity and `_ink_rect()` glyph measurement. `actor_geometry()` and `place()` use the acting enemy's bounds and the ordered clamps.
- `scripts/action_caption_scrim.gd` — restored the entire release file. `scripts/run_scene.gd` — restored `_apply_style()`, `_set_action_banner()` and `_layout_action_banner()` byte for byte. `_load_run_state()` still cancels a visible reason immediately. The title code and scrim also match the current `codex/release` ref.
- `tests/enemy_no_action_test.gd` — restored `_test_caption_playback()` and the release test setup. `_test_live_playback()`, `_live_callout()` and `_test_timing()` observe the overlay. `_test_anchor_geometry()` replaces health-bar centring and lift checks with the body's centre and the 6 px gap, retaining the icon size, gap and cap alignment checks. `_assert_fixed_anchor()` replaces the swept, all-actor HUD clearance assertion with own-anchor geometry and a fixed first-paint rectangle.
- `tests/helpers/enemy_no_action_hud_observer.gd` and `.gd.uid` — restored the existing observer. `verify()` and `_play()` witness the actual Redirected draw on the overlay and its expiry in place of the board paint path.
- `tests/helpers/fix_11_callout_clock_suite.gd` — `ClockedOverlay`, `PlaybackScene`, `_scene()`, `run()`, `_test_already_ended_state()`, `_test_detached_board()` and `_test_lifecycle()` use the overlay as the draw witness. The steady, stalled and hidden clock expectations are retained.
- `tests/threats_at_rest_test.gd:_test_live_stage()` observes the overlay while checking the existing rest-HUD expectations. `tests/suites/threats_at_rest_suite.gd:_test_callouts()` now expects zero motion in the normal-motion case; the release alpha and Reduced Motion checks remain. `tests/suites/enemy_no_action_suite.gd` was restored to release verbatim.
- Compared with release, `tests/suites/board_status_plates_suite.gd:_test_collision_consumers()` still omits the old plate-avoidance assertion. `tests/suites/intent_chip_placement_suite.gd:check_board()` still omits lifted callout obstacles, and `tests/fixtures/intent_chip_proof_board.gd:_draw_hud_render_layer()` still omits the retired board callout draw. These prior-round changes follow the new layering and neighbour rules. They were exercised by the focused status-plate and threats-at-rest runs.
- `tools/fel55/sample.gd` — `_sample_frames()`, `_observe_release_draw()`, `_sample()`, `_reason_witness()`, `_release_sprite_overlap()` and `_finish_reason()` sample both revisions and produce per-callout and caption manifests. `tools/fel55/compare.py:main()` compares the manifests, and `same_caption_source()` checks the scrim and banner functions. `tools/fel55/caption_pixels.gd:install()`, `_update()` and `_compare()` read and compare the rendered caption band and record pixel hashes for cross-revision comparison.
- `tools/fel55/pair.gd:_run()` and `_test_case()` and `tools/fel55/pair_proof.json` cover same-actor, other-actor, boss and matching Frozen captions. `tools/fel55/cancel.gd:_run()`, `_new_scene()`, `_start_reason()`, `_exercise()` and `_run_departure()` verify departure and combat exits without rewriting the title. Fixture arguments and the director's `real_fight_clip.py` are unchanged.

### Chosen defaults

- The geometry test uses `ISOLATED_BODY_RECT`, `ISOLATED_HEALTH_RECT` and `UPPER_INTENT_RECT` as non-player fixtures. The native caption probe uses `PROOF_BUFFER_HEIGHT` of 256 px and `TITLE_INK_MARGIN` of 10 px for its isolated readback. No `TODO_DESIGN` placeholders were needed.

### Commands and evidence paths

The three director fixtures ran unchanged for three rounds on `7987214c2` and the branch. The release run used the release versions of the affected production scripts for the baseline, then restored the working copies. Headless manifests and logs are under `/private/tmp/labyrinth_codex/fel55-round3`. The release coverage count is a geometric intersection with submitted board sprite rectangles. The branch count is based on canvas draw order, so intersecting board elements cannot cover the overlay. The headless renderer establishes placement, caption geometry and source equality. Caption pixel readbacks require the native renderer.

```sh
proof=/private/tmp/labyrinth_codex/fel55-round3
for fixture in storm roc t3melee; do
  python3 tools/fel55/run_sample.py "$fixture" "$proof/branch-final/$fixture"
done
python3 tools/fel55/compare.py "$proof/release" "$proof/branch-final"

python3 tools/godot_task_runner.py --task-id fel-55 --stream -- godot --headless --max-fps 60 --path . --script tools/fel55/pair.gd
for departure in window_close save_and_quit quit_to_menu; do
  python3 tools/godot_task_runner.py --task-id fel-55 --stream -- godot --headless --max-fps 60 --path . --script tools/fel55/cancel.gd -- --departure "$departure"
  python3 tools/godot_task_runner.py --task-id fel-55 --stream -- godot --headless --max-fps 60 --path . --script tools/fel55/cancel.gd -- --departure "$departure" --boss
done
python3 tools/godot_task_runner.py --task-id fel-55 --stream -- godot --headless --resolution 1920x1080 --max-fps 60 --path . --script tools/fel55/cancel.gd
python3 tools/godot_task_runner.py --task-id fel-55 --stream -- godot --headless --path . --script tools/fel55/sample.gd --check-only

for test in enemy_no_action_test threats_at_rest_test en03_enemies_test board_status_plates_test; do
  python3 tools/godot_task_runner.py --task-id fel-55 --stream -- godot --headless --max-fps 60 --path . --script "tests/$test.gd"
done
python3 tests/test_ui_identity_lint.py
python3 tools/qa105/typed_array_scan.py --base 7987214c2 --ref HEAD
python3 tools/qa105/typed_array_scan.py --base 7987214c2
python3 -B tools/fel10/census.py --inventory "$proof/inventory.json"
python3 tools/run_python_suite.py --shards 4 --changed-since 7987214c2 --audit-only --output-dir "$proof/python-plan"
python3 tools/run_python_suite.py --shards 4 --changed-since 7987214c2 --output-dir "$proof/python-default"
```

The EN03 entry point runs `tests/helpers/fix_11_callout_clock_suite.gd`. The comparison command verifies the scrim and the three requested banner functions. The corresponding `git diff 7987214c2 -- scripts/action_caption_scrim.gd scripts/run_scene.gd` has only the callout cancellation in `_load_run_state()`.

### Observed proof

Release fixture runs.


```text
FEL55 FIXTURE storm rounds=3 callouts=5 title_states=16
REAL FIGHT CAPTURE VALIDATION: PASS
FEL55 FIXTURE roc rounds=3 callouts=11 title_states=14
REAL FIGHT CAPTURE VALIDATION: PASS
FEL55 FIXTURE t3melee rounds=3 callouts=5 title_states=13
REAL FIGHT CAPTURE VALIDATION: PASS
```

Branch fixture runs.


```text
FEL55 FIXTURE storm rounds=3 callouts=5 title_states=16
REAL FIGHT CAPTURE VALIDATION: PASS
FEL55 FIXTURE roc rounds=3 callouts=11 title_states=14
REAL FIGHT CAPTURE VALIDATION: PASS
FEL55 FIXTURE t3melee rounds=3 callouts=5 title_states=13
REAL FIGHT CAPTURE VALIDATION: PASS
```

All three fixtures produced reasons. No fixture reason was clamped. The separate Noctyrax case used the top clamp.


```text
FEL55 TITLE fixture=storm geometry_identical=PASS
FEL55 PLACE fixture=storm reason=No line of sight frames=26 title_overlap=37->0 max_frame_step_px=3.169->0.000 covered=67->0 above_gap_px=6.000 centre_dx_px=-0.000 clamp=none
FEL55 PLACE fixture=storm reason=Out of range frames=24 title_overlap=0->0 max_frame_step_px=3.022->0.000 covered=66->0 above_gap_px=6.000 centre_dx_px=0.000 clamp=none
FEL55 PLACE fixture=storm reason=No line of sight frames=25 title_overlap=37->0 max_frame_step_px=3.046->0.000 covered=67->0 above_gap_px=6.000 centre_dx_px=0.000 clamp=none
FEL55 PLACE fixture=storm reason=Out of range frames=23 title_overlap=0->0 max_frame_step_px=2.643->0.000 covered=66->0 above_gap_px=6.000 centre_dx_px=0.000 clamp=none
FEL55 PLACE fixture=storm reason=Out of range frames=23 title_overlap=36->0 max_frame_step_px=3.147->0.000 covered=66->0 above_gap_px=6.000 centre_dx_px=0.000 clamp=none
FEL55 TITLE fixture=roc geometry_identical=PASS
FEL55 PLACE fixture=roc reason=No line of sight frames=22 title_overlap=67->0 max_frame_step_px=2.946->0.000 covered=0->0 above_gap_px=6.000 centre_dx_px=-0.000 clamp=none
FEL55 PLACE fixture=roc reason=Out of range frames=37 title_overlap=0->0 max_frame_step_px=2.521->0.000 covered=67->0 above_gap_px=6.000 centre_dx_px=0.000 clamp=none
FEL55 PLACE fixture=roc reason=Out of range frames=24 title_overlap=68->0 max_frame_step_px=3.133->0.000 covered=0->0 above_gap_px=6.000 centre_dx_px=0.000 clamp=none
FEL55 PLACE fixture=roc reason=Out of range frames=21 title_overlap=67->0 max_frame_step_px=3.229->0.000 covered=0->0 above_gap_px=6.000 centre_dx_px=0.000 clamp=none
FEL55 PLACE fixture=roc reason=Redirected frames=20 title_overlap=54->0 max_frame_step_px=3.800->0.000 covered=0->0 above_gap_px=6.000 centre_dx_px=-0.000 clamp=none
FEL55 PLACE fixture=roc reason=Out of range frames=22 title_overlap=67->0 max_frame_step_px=3.151->0.000 covered=0->0 above_gap_px=6.000 centre_dx_px=0.000 clamp=none
FEL55 PLACE fixture=roc reason=Redirected frames=19 title_overlap=0->0 max_frame_step_px=3.577->0.000 covered=54->0 above_gap_px=6.000 centre_dx_px=0.000 clamp=none
FEL55 PLACE fixture=roc reason=Out of range frames=21 title_overlap=0->0 max_frame_step_px=3.383->0.000 covered=0->0 above_gap_px=6.000 centre_dx_px=0.000 clamp=none
FEL55 PLACE fixture=roc reason=Out of range frames=22 title_overlap=47->0 max_frame_step_px=3.427->0.000 covered=67->0 above_gap_px=6.000 centre_dx_px=0.000 clamp=none
FEL55 PLACE fixture=roc reason=Out of range frames=23 title_overlap=0->0 max_frame_step_px=3.136->0.000 covered=68->0 above_gap_px=6.000 centre_dx_px=0.000 clamp=none
FEL55 PLACE fixture=roc reason=Out of range frames=21 title_overlap=0->0 max_frame_step_px=2.735->0.000 covered=67->0 above_gap_px=6.000 centre_dx_px=0.000 clamp=none
FEL55 TITLE fixture=t3melee geometry_identical=PASS
FEL55 PLACE fixture=t3melee reason=Out of range frames=23 title_overlap=0->0 max_frame_step_px=2.696->0.000 covered=67->0 above_gap_px=6.000 centre_dx_px=0.000 clamp=none
FEL55 PLACE fixture=t3melee reason=Out of range frames=21 title_overlap=0->0 max_frame_step_px=2.921->0.000 covered=67->0 above_gap_px=6.000 centre_dx_px=0.000 clamp=none
FEL55 PLACE fixture=t3melee reason=Out of range frames=22 title_overlap=0->0 max_frame_step_px=3.120->0.000 covered=64->0 above_gap_px=6.000 centre_dx_px=0.000 clamp=none
FEL55 PLACE fixture=t3melee reason=Out of range frames=21 title_overlap=0->0 max_frame_step_px=2.915->0.000 covered=66->0 above_gap_px=6.000 centre_dx_px=0.000 clamp=none
FEL55 PLACE fixture=t3melee reason=Out of range frames=22 title_overlap=48->0 max_frame_step_px=3.158->0.000 covered=44->0 above_gap_px=6.000 centre_dx_px=0.000 clamp=none
FEL55 TITLE release_source=PASS pixels=PENDING_NATIVE
FEL55 REGRESSION PASS
FEL55 TITLE codex_release_source=PASS
FEL55 BOSS actor=Noctyrax, the Last Eclipse reason=Immobilized clamp=top gap_to_boss_bar_px=58.000
FEL55 PAIR same_actor=PASS other_actor=PASS boss_actor=PASS frozen_drawn=PASS
```


```text
FEL55 CANCEL exit=window_close reason=normal reason_after_one_frame=false reason_after_1_5s=false title_after="Tunnel Crawler: Lunge" title_after_1_5s="Tunnel Crawler: Lunge" title_untouched=true
FEL55 CANCEL exit=window_close reason=boss_immobilized reason_after_one_frame=false reason_after_1_5s=false title_after="Tunnel Crawler: Lunge" title_after_1_5s="Tunnel Crawler: Lunge" title_untouched=true
FEL55 CANCEL exit=save_and_quit reason=normal reason_after_one_frame=false reason_after_1_5s=false title_after="Tunnel Crawler: Lunge" title_after_1_5s="Tunnel Crawler: Lunge" title_untouched=true
FEL55 CANCEL exit=save_and_quit reason=boss_immobilized reason_after_one_frame=false reason_after_1_5s=false title_after="Tunnel Crawler: Lunge" title_after_1_5s="Tunnel Crawler: Lunge" title_untouched=true
FEL55 CANCEL exit=quit_to_menu reason=normal reason_after_one_frame=false reason_after_1_5s=false title_after="Tunnel Crawler: Lunge" title_after_1_5s="Tunnel Crawler: Lunge" title_untouched=true
FEL55 CANCEL exit=quit_to_menu reason=boss_immobilized reason_after_one_frame=false reason_after_1_5s=false title_after="Tunnel Crawler: Lunge" title_after_1_5s="Tunnel Crawler: Lunge" title_untouched=true
FEL55 CANCEL exit=defeat reason=normal reason_after=false reason_after_1_5s=false
FEL55 CANCEL exit=victory reason=normal reason_after=false reason_after_1_5s=false
FEL55 CANCEL exit=room reason=normal reason_after=false reason_after_1_5s=false
FEL55 CANCEL exit=reload reason=normal reason_after=false reason_after_1_5s=false
FEL55 CANCEL exit=scene_exit reason=normal reason_after=false reason_after_1_5s=false
FEL55 CANCEL exit=defeat reason=boss_immobilized reason_after=false reason_after_1_5s=false
FEL55 CANCEL exit=victory reason=boss_immobilized reason_after=false reason_after_1_5s=false
FEL55 CANCEL exit=room reason=boss_immobilized reason_after=false reason_after_1_5s=false
FEL55 CANCEL exit=reload reason=boss_immobilized reason_after=false reason_after_1_5s=false
FEL55 CANCEL exit=scene_exit reason=boss_immobilized reason_after=false reason_after_1_5s=false
FEL55 EXPIRY title_untouched=PASS
```

Focused tests, UI lint, typed-array scans (HEAD then working tree), and census. The census wrote `inventory.json`.


```text
ENEMY NO ACTION TEST RESULT: PASS (335 assertions; 0 failures)
THREATS AT REST TEST RESULT: PASS (15386 assertions; includes compass suite)
FIX-11 CLOCK: reason=true mode=steady drawn_frames=66 next_actor_frame=66
FIX-11 CLOCK: reason=true mode=stall drawn_frames=66 next_actor_frame=66
FIX-11 CLOCK: reason=true mode=hidden drawn_frames=0 next_actor_frame=69
FIX-11 CLOCK: reason=false mode=steady drawn_frames=54 next_actor_frame=54
FIX-11 CLOCK: reason=false mode=stall drawn_frames=54 next_actor_frame=54
FIX-11 CLOCK: reason=false mode=hidden drawn_frames=0 next_actor_frame=57
EN03 ENEMIES TEST RESULT: PASS (505 checks, 0 failures)
BOARD STATUS PLATES TEST RESULT: PASS (28616 assertions; 0 failures)
Ran 25 tests in 32.133s
OK
TYPED ARRAY SCAN: 24 scripts; 0 new; 10 pre-existing
TYPED ARRAY SCAN: 24 scripts; 0 new; 10 pre-existing
FEL10 CENSUS rows=201 observed=0 kept=0 never_observed=169 audit_only=29 dormant=2 turns=0
```

The Python run selected only the default group. The packed approved-content smoke fails to resolve `HandFanContainer` and other global GDScript classes on both release and the branch. The runner cleanup test reported `Child did not start` in the sharded run and passed in isolation on release and the branch. The assertions were left in place. Logs are `python-default.log`, `python-release-focused.log` and `python-runner-retry.log` in the proof directory.

```text
INPUT GROUP default: always run
SELECTED MODULES: 23 of 59
FAIL: test_approved_content (test_approved_content_manifest.ApprovedContentManifestTests)
FAIL: test_killing_runner_mid_godot_test_leaves_no_godot_child (test_godot_task_runner.GodotTaskRunnerTests)
Ran 196 tests in 93.886s
FAILED (failures=2)
RELEASE test_approved_content status=1
RELEASE test_killing_runner_mid_godot_test_leaves_no_godot_child status=0
Ran 1 test in 1.891s
OK
```

The focused reproduction commands, run also with the release versions of the affected production scripts, were:

```sh
LABYRINTH_TASK_ID=fel-55 python3 -B -m unittest discover -s tests -p test_approved_content_manifest.py -k test_approved_content
LABYRINTH_TASK_ID=fel-55 python3 -B -m unittest discover -s tests -p test_godot_task_runner.py -k test_killing_runner_mid_godot_test_leaves_no_godot_child
python3 -B -m unittest discover -s tests -p test_godot_task_runner.py -k test_killing_runner_mid_godot_test_leaves_no_godot_child
```

### Proof for the design owner

Use fresh output folders and a prepared worktree at `7987214c2`. At 1920×1080 and 100% UI scale, the sampler captures the full witness frames and compares every isolated caption readback with the release scrim. The comparison also matches the ordered RGBA hashes between revisions. This excludes the moving board pixels behind the scrim. Fixture clips use the original director script and unchanged flags.

```sh
branch_tree=/Users/borgerding/workspace/Labyrinth.worktrees/fel-55
release_tree=/private/tmp/labyrinth_codex/fel55-round3-native-release
native=/private/tmp/labyrinth_codex/fel55-round3-native
git -C "$branch_tree" worktree add --detach "$release_tree" 7987214c2
mkdir -p "$release_tree/tools/fel55" "$native/clips/release" "$native/clips/branch"
for file in run_sample.py sample.gd sample.gd.uid caption_pixels.gd caption_pixels.gd.uid fixtures.json proof.json; do
  cp "$branch_tree/tools/fel55/$file" "$release_tree/tools/fel55/$file"
done
(cd "$release_tree" && python3 tools/godot_task_runner.py --task-id fel-55 --stream -- godot --headless --path . --import)
for fixture in storm roc t3melee; do
  (cd "$release_tree" && python3 tools/fel55/run_sample.py "$fixture" "$native/release/$fixture" --windowed)
  (cd "$branch_tree" && python3 tools/fel55/run_sample.py "$fixture" "$native/branch/$fixture" --windowed)
done
(cd "$branch_tree" && python3 tools/fel55/compare.py "$native/release" "$native/branch")
(cd "$branch_tree" && python3 tools/visual_probe_runner.py --no-headless --display-driver macos --audio-driver Dummy --task-id fel-55 --proof-contract tools/fel55/pair_proof.json --result-manifest "$native/pair.json" tools/fel55/pair.gd)

director="$branch_tree/spec/peer_benchmark/director_tools/real_fight_clip.py"
for revision in release branch; do
  tree="$branch_tree"
  if [ "$revision" = release ]; then tree="$release_tree"; fi
  python3 "$director" "$tree" "$native/clips/$revision/storm.mp4" 3 -- --seed 83 --enemy-types storm_cantor,lightning_wisp,bell_tender,lightning_wisp,crawler --enemy-positions 3:2,2:3,5:3,4:4,6:2 --player-position 3:6
  python3 "$director" "$tree" "$native/clips/$revision/roc.mp4" 3 -- --seed 83 --enemy-types gallows_roc,roc_fledgling,roc_fledgling,ash_hound,ash_hound --enemy-positions 3:2,2:3,5:3,4:4,6:2 --player-position 3:6
  python3 "$director" "$tree" "$native/clips/$revision/t3melee.mp4" 3 -- --seed 83 --enemy-types warden,warden,crawler,crawler,harrier --enemy-positions 2:4,4:4,3:3,5:3,4:1 --player-position 3:6
done
```

The sampler writes `$native/{release,branch}/<fixture>/<fixture>_<reason>_reason.png` and `<fixture>_rest.png`, plus the manifests in those directories. `FEL55 TITLE release_identical=PASS` requires both sets of native readbacks. Native frames and clips were outside this sandbox's macOS window-server access.
