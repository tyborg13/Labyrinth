# FIM-05 · Opening Continue

## 1. First meeting

The dialogue overlay owned the current line index, and the departure checkpoint dropped it. Continue correctly rebuilt the unseen `emaciated_first_meeting` but always opened line 0.

Save & Quit now captures the ID and zero-based index of the active automatic room dialogue in `departure_room_presentation`. The existing automatic trigger consumes that field and supplies the line only when the ID and page are valid. The selected page goes through the normal typewriter. Closing the fully read final page marks the meeting seen and hands off to the map through the existing flow.

## 2. Section map

FIM-02 saved that the section intro was consumed. The checkpoint omitted the open map and the visit's completed narration, so Continue skipped the pan and opened the ordinary Waypoint conversation.

Save & Quit now records an open section map in the same departure field. Continue marks the visit's narration complete before presenting the map through its normal open path. The consumed intro stays consumed. Map dismissal exposes the existing path hint and deliberate conversation with the Emaciated Man remains available. An active guided Choose Path phase uses its existing milestones and map target geometry.

## Fail-first · `10f7b126b`

The QA159 opening probe invoked the production Save & Quit handler and clicked title Continue. Both processes completed. The lines below evaluate the before and after snapshots against the FIM-05 expectations.

```text
FIM05 MEETING_RESUME saved_line=2 resumed_line=0 seen=false FAIL
FIM05 MAP_RESUME at=2.10 map_open=false intro_replayed=false dialogue_active=true choose_path=false FAIL
```

[Baseline meeting receipt](/private/tmp/labyrinth_codex/fim-05/qa159-baseline/meeting_resume/opening.jsonl) · [Baseline map receipt](/private/tmp/labyrinth_codex/fim-05/qa159-baseline/map_resume/opening.jsonl)

## Headless proof

The probe checked the departure field on disk and observed the continued scene through the title handoff. Each meeting resumed with its typewriter active. Each Waypoint map cut checked live route targets, then closed the map via the map shortcut, refreshed the room, and checked the path hint and deliberate NPC conversation. The guided control cut while the Choose Path callout was active, after resolving the equip panel. The old-save case loaded the actual binary checkpoint written during the baseline meeting probe.

```text
FIM05 MEETING_RESUME saved_line=0 resumed_line=0 seen=false PASS
FIM05 MEETING_FINISH seen=true PASS
FIM05 MEETING_RESUME saved_line=2 resumed_line=2 seen=false PASS
FIM05 MEETING_FINISH seen=true PASS
FIM05 MEETING_RESUME saved_line=4 resumed_line=4 seen=false PASS
FIM05 MEETING_FINISH seen=true PASS
FIM05 MAP_RESUME at=0.50 map_open=true intro_replayed=false dialogue_active=false choose_path=true PASS
FIM05 MAP_CLOSE dialogue_started=false PASS
FIM05 MAP_RESUME at=2.10 map_open=true intro_replayed=false dialogue_active=false choose_path=true PASS
FIM05 MAP_CLOSE dialogue_started=false PASS
FIM05 MAP_RESUME at=4.00 map_open=true intro_replayed=false dialogue_active=false choose_path=true PASS
FIM05 MAP_CLOSE dialogue_started=false PASS
FIM05 MAP_RESUME at=ended map_open=true intro_replayed=false dialogue_active=false choose_path=true PASS
FIM05 MAP_CLOSE dialogue_started=false PASS
FIM05 MAP_RESUME at=choose-path map_open=true intro_replayed=false dialogue_active=false choose_path=true PASS
FIM05 OLD_SAVE PASS
FIM05 EQUIP_CONTROL map_open=true choose_path=true PASS
```

[`meeting-1`](/private/tmp/labyrinth_codex/fim-05/smoke-2/meeting-1/godot.log) · [`meeting-3`](/private/tmp/labyrinth_codex/fim-05/meeting/meeting-3/godot.log) · [`meeting-5`](/private/tmp/labyrinth_codex/fim-05/meeting/meeting-5/godot.log) · [`map-0.50`](/private/tmp/labyrinth_codex/fim-05/smoke-2/map-0.50/godot.log) · [`map-2.10`](/private/tmp/labyrinth_codex/fim-05/maps/map-2.10/godot.log) · [`map-4.00`](/private/tmp/labyrinth_codex/fim-05/maps/map-4.00/godot.log) · [`map-ended`](/private/tmp/labyrinth_codex/fim-05/maps/map-ended/godot.log) · [`choose-path`](/private/tmp/labyrinth_codex/fim-05/guided/choose-path/godot.log) · [`old-save`](/private/tmp/labyrinth_codex/fim-05/smoke-2/old-save/godot.log) · [Equip-panel control](/private/tmp/labyrinth_codex/fim-05/equip/equip_resume/opening.jsonl)

Re-run the headless matrix using a fresh output directory and the baseline checkpoint.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fim-05 && python3 tools/fim05/run_proof.py --output /private/tmp/labyrinth_codex/fim-05/headless --old-save /private/tmp/labyrinth_codex/fim-05/qa159-baseline/meeting_resume/run.save
```

## Focused checks

| Check | Observed result |
| --- | --- |
| `tests/save_resume_boundary_test.gd` | `TEST RESULT: PASS — committed save/resume boundary matrix` |
| `tests/save_failure_recovery_test.gd` | `QA145 PASS cases=3` |
| `tests/combat_hud_dialogue_input_test.gd` | `FIM01 DIALOGUE first_run=emaciated_first_meeting later_run=room_0_0_emaciated_man old_profile_run_counter3=room_0_0_emaciated_man PASS` |
| `tools/fim01/heading_probe.gd` | `FIM01 VOICE phases=24 wrapped_max_lines=3 widest_card_px=430 PASS` |
| FIM-01 catalog comparison | `FIM01 RULES_TEXT unchanged=true` |
| `tools/fim02/headless.gd` | `FIM02 TRANSITION unchanged=true`, `FIM02 PASS` |
| `tests/test_rules_text_lint.py` | `Ran 3 tests in 0.108s`, `OK`, `PASS: Rules text lint (16 existing hits)` |
| `tests/test_ui_identity_lint.py` | `Ran 25 tests in 8.909s`, `OK` |
| Python default group, retry after Godot probes finished | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 31.203s`, `OK` |

```text
FIM02 DRAGON_VIEW boss_screen_x=1676.00 field_centre_x=960.00 clamped=true PASS
FIM02 TIMELINE normal end=4.20 pan_out=1.30-2.60 hold=2.60-3.30 pan_back=3.30-4.20 PASS
FIM02 ONCE section=0 second_open_plays=false resume_plays=false old_save_plays=false PASS
FIM02 SKIP early_press_swallowed=true PASS
FIM02 SKIP at=1.00 consumed=true view=opening unlocked=true PASS
FIM02 TIMELINE reduced end=2.40 cuts=2 PASS
FIM02 TIMELINE after_transition end=3.30 PASS
FIM02 TRANSITION unchanged=true
FIM02 PASS
```

The save boundary matrix already compares every authoritative field in the checkpoint round-trips. The FIM-05 probe checks both payload shapes against the serialized checkpoint. [Focused logs](/private/tmp/labyrinth_codex/fim-05/checks)

The first Python default run ended with `FAILED (failures=1)`. The existing Godot runner process-cleanup test reported `AssertionError: False is not true : Child did not start` while Godot probes were running. It passed on the retry after the probes finished. Both runs reported that the Git timing cache was read-only. The retry wrote its results to the requested output directory. [First run](/private/tmp/labyrinth_codex/fim-05/checks/python-default.log) · [Retry](/private/tmp/labyrinth_codex/fim-05/checks/python-default-retry.log)

## Proof for the design owner

Run the windowed matrix at 1920×1080 and 100% UI scale. Use a fresh output directory.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fim-05 && python3 tools/fim05/run_proof.py --native --output /private/tmp/labyrinth_codex/fim-05/native
```

The visual runner writes `native/<case>/before-quit.png`, `native/<case>/continued.png`, and a proof contract and manifest for each cut. The Waypoint map cuts also write `native/<case>/map-closed.png` with the path hint. Renderer proof is pending because this worktree session has no window-server access.

## Files changed

- `scripts/run_scene.gd` supplies the restored line to the existing dialogue overlay and restores the map before automatic room narration.
- `scripts/start_room_map_flow.gd` captures, consumes, and validates the presentation data and restores the existing map handoff.
- `scripts/run_persistence.gd` captures presentation on the frozen departure snapshot.
- `tools/qa159/opening_probe.gd` and `tools/qa159/run_probes.py` reproduce the original cuts. The launcher uses task ID `fim-05`.
- `tools/fim05/opening_probe.gd` and `tools/fim05/run_proof.py` run the assertions, isolate the profiles, and define the native captures.
- `tools/fim05/result.md` records the handoff.

## Design placeholders and chosen defaults

No new `TODO_DESIGN_*` placeholders. The probe reuses QA159's seed 1 demo route and the baseline checkpoint for the old-save case. The launcher uses a 150 s budget for opening cuts, 300 s for the guided route through the first reward, and a 100 s native startup budget. The full-frame capture contract retains QA159's minimum luma range of 40.
