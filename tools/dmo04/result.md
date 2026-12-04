# dmo-04 implementation

## Acceptance and display sweep

| Surface | Before in the demo | After in the demo |
| --- | --- | --- |
| [Section map count and tabs](../../scripts/section_map_panel.gd#L444), `scripts/section_map_panel.gd:444` | Four tabs on revision 9 or six on legacy layouts. Only I enabled at the start. | The tab count comes from `DemoRules.last_section_index() + 1`. At the current cutoff the sole tab is I and it is enabled. Close stays at the right edge of the existing header. |
| [Section map counter](../../scripts/section_map_panel.gd#L471), `scripts/section_map_panel.gd:471` | `SECTION I/IV · 0/10 ROOMS EXPLORED` on seed 1. | `SECTION I · 0/10 ROOMS EXPLORED`. With at least two shown sections, the counter includes the shown total. History still appends ` · HISTORY` for a prior section. |
| [Chronicle detail](../../scripts/chronicle_panel.gd#L402), `scripts/chronicle_panel.gd:402` | A Section I record with a legacy layout could show ` · Six sections` from its generated-length metadata. | Demo detail omits the legacy length annotation. The recorded path and its actual section labels remain available. |
| [The Run glossary and tooltips](../../scripts/glossary.gd#L104), `scripts/glossary.gd:104` | `One journey through 6 sections, each ending in a dragon.` | `TODO_DESIGN_text_demo_run_definition` for the current singular cutoff. A plural demo cutoff supplies its count to the existing definition pattern. |
| [The Run Grimoire article and search](../../scripts/grimoire_library.gd#L353), `scripts/grimoire_library.gd:353` | The first paragraph repeated the six-section glossary definition. | The article and search use the demo glossary definition as the first paragraph. |

Full-game revision 9 displays four tabs and `I/IV`. The revision-8 fixture displays six tabs and `I/VI`. Tabs beyond the reached section stay disabled, and historical navigation still enables reached tabs. The demo generates all four revision-9 sections. Run rules, save and record fields, analytics and director-owned data are outside the display changes.

The HUD map control shows no section total. The legend and room tooltips describe individual rooms. The map intro, section transition and recap show the section reached, which the demo boundary and Continue guard constrain to the cutoff. The demo end panel and tutorial lines contain no section totals or later-section numerals. Daily Descent is hidden in the demo, and the Umbra Depth picker requires a full escape to unlock, so their Section II modifier copy is outside the supported demo flow.

## Chosen defaults

- Revision 8 supplies the legacy six-section fixture. The Chronicle fixture is a Section I defeat on a generated six-section layout and stores the same length metadata as the legacy production record.
- The capture target is 1920×1080 at 100% UI scale, with the existing map probe's 28 px inset and 1864×1024 panel. The probe settles for eight process frames and captures to the isolated `user://probes/dmo-04/` directory.
- The visual contracts check the caption and tab/close header regions for a luma range of at least 16. The probe asserts the actual caption and controls before writing pixels.

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/dmo-04 && LABYRINTH_DEMO=1 LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py tools/dmo04/check.gd --task-id dmo-04 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 --proof-contract tools/dmo04/demo-map.json --result-manifest /private/tmp/labyrinth_codex/dmo-04/demo-map-manifest.json -- --capture
cd /Users/borgerding/workspace/Labyrinth.worktrees/dmo-04 && env -u LABYRINTH_DEMO LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py tools/dmo04/check.gd --task-id dmo-04 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 --proof-contract tools/dmo04/full-map.json --result-manifest /private/tmp/labyrinth_codex/dmo-04/full-map-manifest.json -- --capture
```

The manifests point to `user://probes/dmo-04/demo-map.png` and `user://probes/dmo-04/full-map.png` in their isolated profiles. Native capture and visual inspection are pending on the owner's window-server-enabled machine.

## Headless proof

Logs and QA-168 receipts are in `/private/tmp/labyrinth_codex/dmo-04/`. The copied QA-168 script matches the witness at `95c35b99a` byte for byte. Seed 1 reproduced the tab count and caption failures on both layouts in the original focused check, which ended with `DMO-04 CHECK DEMO: FAIL (18 assertions, 4 failures)`.

- Focused demo · `DMO-04 CHECK DEMO: PASS (27 assertions, 0 failures)`
- Focused full game · `DMO-04 CHECK FULL: PASS (69 assertions, 0 failures)`
- Section map V5 · `SECTION MAP V5 PROGRAM RESULT: PASS (12341 checks, 0 failures)`
- Legacy section map hash partition 0 · `SECTION MAP LEGACY HASHES PROGRAM RESULT: PASS (201 checks, 0 failures)`
- Legacy section map hash partition 1 · `SECTION MAP LEGACY HASHES PROGRAM RESULT: PASS (201 checks, 0 failures)`
- Demo end panel · `DEMO END PANEL TEST RESULT: PASS (443 assertions)`
- Demo end panel probe · `DEMO END PANEL PROBE VALIDATION: PASS (11 states)`
- Existing Chronicle, skill and progression core · `DMO-02 EXISTING CORE TEST RESULT: PASS (200 assertions)`
- Demo boundary, baseline and candidate · `DEMO BOUNDARY TEST RESULT: FAIL (300 assertions)`
- UI identity · `Ran 25 tests in 5.810s` · `OK`
- Rules text lint · `PASS: Rules text lint (13 existing hits)`
- Serial Python default group · `Ran 202 tests in 90.412s` · `OK`

QA-168 before and after, with exit codes 1 and 0 respectively.

```text
QA168 DEMO seed=1 cutoff=0 generated_sections=4 daily_visible=false caption=SECTION I/IV · 0/10 ROOMS EXPLORED tabs=[{"disabled":false,"text":"I","visible":true},{"disabled":true,"text":"II","visible":true},{"disabled":true,"text":"III","visible":true},{"disabled":true,"text":"IV","visible":true}] expectation=false
```

```text
QA168 DEMO seed=1 cutoff=0 generated_sections=4 daily_visible=false caption=SECTION I · 0/10 ROOMS EXPLORED tabs=[{"disabled":false,"text":"I","visible":true}] expectation=true
```

## Open issues

- `TODO_DESIGN_text_demo_run_definition` needs approved single-section copy for the glossary, tooltips and Grimoire.
- The demo boundary suite reports the same nine full-game golden and round-trip assertion failures with the pinned base scripts and with the patch. Its assertions are intact. See `demo-boundary-baseline.log` and `demo_boundary_test.log`.
- The original QA-168 witness emits the same macOS certificate lookup diagnostic and ObjectDB leak warning in both runs. The Python suite passed, and the sandbox denied the optional timing-cache write under the shared Git directory.
