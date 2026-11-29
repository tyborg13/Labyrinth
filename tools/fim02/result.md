# fim-02 implementation report

The implementation is uncommitted in `codex/fim-02`. The release baseline for the proofs is `0f0f74df9`.

## Acceptance

| Requirement | Implementation and proof |
| --- | --- |
| 1. Decisions 1–8 | The common map-open path consumes a section's first open. Waypoint dialogue, the toolbar and the real Section II handoff were exercised. The intro applies the authored name banner, normal pans, reduced-motion cuts and skip through the live map's scroll path. The consumed press leaves the map open at its opening scroll. The local analytics event is emitted once per completed or skipped intro. The existing fade, sound and transition-card source are preserved. |
| 2. Save | The existing save boundary test covers a typed empty fresh history, the Save & Quit writer and resumed history, and a legacy file physically written without the key. The intro probe also exercises reopening, loading a save, loading a legacy save, history tabs and the legacy repair of both reached sections in Section II. |
| 3. UI and Windows arrays | UI identity lint passed. A comparison of the changed production files with the release reported no rule count increase. The new history is an `Array[int]` assigned through `TypedArrays.integers` at creation, load repair and consumption. Windows itself was outside the test environment. |

## Headless proof

Run `tools/fim02/headless.sh` from this worktree.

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

`unchanged=true` checks the transition source against release. The sequence probe also verifies that the map's scroll stays at the opening view through the transition crossfade. Pixel comparison is pending renderer proof.

The capture harness ran with `--semantic` and viewport-only input. It produced take indices under `output/fim02-local/native-*/take.json`.

```text
FIM02 CAPTURE normal SEMANTICS PASS
FIM02 CAPTURE skip SEMANTICS PASS
FIM02 CAPTURE reduced SEMANTICS PASS
FIM02 CAPTURE section-ii SEMANTICS PASS
FIM02 CAPTURE release SEMANTICS PASS
```

## Focused checks

| Check | Observed result |
| --- | --- |
| Save & Quit and resume | `DEEP-COMPARE MATRIX: map_intro/fresh_save_quit_resume_legacy` in the focused run and `TEST RESULT: PASS — committed save/resume boundary matrix` in the full save test file. The release save test also passes and reports the same resource-leak counts at exit. |
| UI identity | `Ran 25 tests in 5.780s`, `OK`. Direct lint reported `PASS: UI identity lint (1386 sites within baseline + exceptions)`. |
| Rules text | `Ran 3 tests in 0.148s`, `OK`. The ratchet reported `PASS: Rules text lint (16 existing hits)`. |
| Map-flow probe | `SECTION MAP FLOW PROBE TEST RESULT: FAIL` on both this worktree and release. The same five pointer Scout acknowledgement and resolution assertions failed. The wrapper loads already-introduced maps for the existing interaction coverage. |
| Map-panel probe | `FIM02 SECTION MAP PANEL SEMANTICS FAIL` on both this worktree and release. The same 33 two-line room preview assertions failed. The wrapper substitutes frame waits for screenshots. |
| Python default group | Final run selected 23 of 59 modules, with `Ran 196 tests in 38.040s` and `FAILED (failures=1)`. The release lacks `tools/qa149/fixtures.gd.uid` and `tools/qa149/growth_probe.gd.uid`. The initial run also hit a child-start timeout in the Godot runner test. That test passed on the isolated retry and in the final default group run. |

Probe and suite logs are under `output/fim02-local/`. The Python isolation audit ran as part of default group selection. Its timing cache write was denied by the read-only Git sandbox. No Python test module or resource table entry was added.

## Proof for the design owner

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fim-02 && tools/fim02/native.sh "$PWD" "$PWD/output/fim02-native"
```

The native command uses the visual probe runner and a fresh isolated profile per take. It records each live route with Godot movie audio at 1920×1080, 100% UI scale and `LABYRINTH_CEL_LOOK=all`. It writes recordings and strips to `output/fim02-native/{normal,skip,reduced,section-ii}/{recording.mp4,strip-10fps.png}`. The native PNGs and manifests sit beside each take. `output/fim02-native/compare.png` puts the normal banner, dragon hold and final view beside the release's first map frame. The release take also saves a fully opaque map still. No windowed command was attempted in the implementation sandbox.

## Files changed

- `scripts/section_map_intro.gd` and its UID implement the presentation, input capture and handoff.
- `scripts/section_map_panel.gd`, `scripts/start_room_map_flow.gd` and `scripts/run_scene.gd` integrate the intro into the live map.
- `scripts/run_engine.gd` and `tests/save_resume_boundary_test.gd` define and test the persisted history.
- `spec/analytics.md` documents the additive event.
- `tools/fim02/` adds the headless and native probes and UIDs, focused probe adapters, runner scripts, release staging helper, proof contracts and this report. The provided brief is unchanged.

## TODO_DESIGN placeholders

None added. Reduced motion inherits the banner's 0.15-second start and uses the authored 0.12-second fade.

## Chosen defaults

- Proof and save fixture seed 81, with the existing section-transition reward fixture at seed 410 for Section II.
- Headless timing tolerance of 0.001 seconds.
- Native recording at 60 fps, with 384×216 sheet tiles sampled at the requested 10 fps and arranged 10 across.
- Proof-only click at (960, 780), banner still at 0.70 seconds, and dragon stills at 2.90 seconds in normal motion and 2.00 seconds in reduced motion or after the section card.
- A 70-second semantic watchdog and 600-second native runner limit.

## Open issues

- Windowed recordings, audio review and renderer inspection remain for the design owner.
- Release probe failures and the two existing missing sidecars are reported above. Their assertions and files were left as supplied.
