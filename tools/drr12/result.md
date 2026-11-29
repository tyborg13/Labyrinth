# drr-12 implementation and proof

Base `8e978811b` on `codex/drr-12`. The changes are left uncommitted for the design owner.

## Acceptance

1. **Front records.** All six front rests have kit records. Iskaldra's existing kit and judge PASS pass strict checking. The other five have matching registry and candidate rows with the merged judge placeholders. The four promoted records bind the owner verdicts, canonical kit bytes, source receipts, approved sheets, assemblies and installed portraits. Tharokh and Noctyrax cite `dragon-paintings-2` in the note on `dragon-fangs`. Vyraketh binds `dragon-paintings-3` and `dragon-fangs`. Vaeloryx binds `vaeloryx-front-2`. Noctyrax's candidate already carried a height exception. The gate also requires that exception to cover the existing 299.46000000000004 px height at 1.86, so the promoted record retains it at full precision with `dragon-fangs` approval.
2. **Portraits.** All 32 PNGs reproduce byte-for-byte using the shared builder. All six dragon recipes are explicit in `PORTRAITS`.
3. **Floor contact.** The new Vyraketh, Zekarion and Vaeloryx rows use the drr-09 farthest-pair rule, bottom-three opaque sole rows, 8 source-pixel padding and alpha 0.62. All four soles sit under the band and inside the footprint in all three rest cases. The full Vyraketh and Vaeloryx bands fit. Zekarion's feathered band extends 14.862758 screen px past the footprint at the required maximum art scale. The same recipe and the maximum art scale produce that result.
3a. **Zekarion scale.** Scale increases from 1.92 to 2.96 and the front anchor is `(114.318472, 233.320302)`. The contact envelope uses the drr-05 inset and centring with the drr-09 resting-tail rule, native opaque masks, authored frame counts at or above 60 Hz, and the action phase-curve knots. The limiting sample is `claw` index 32 at phase 0.55, where the near foreclaw has 0.114663 screen px of inset margin. Scale 2.97 has a margin of −0.044656 px with its own encounter camera framing. The larger trial scales pull the camera farther back and fail the same inset. The front record retains the previous approved height exception and records the measured height at 2.96. All 533 checked poses include the resting tail tip and have zero planted-pixel spill. The approved actor scale is shared by the existing facing pipeline.
4. **Shadow cache and pins.** The production generator produced 67 entries for 67 source hashes. The three changed front entries are Vaeloryx, Vyraketh and Zekarion, and the generator populated previously absent rear cache keys for Noctyrax and Tharokh from their existing rears. The front hashes for all six match their current rests. The asset inventory lost six stale merge pins for removed front parts. Zekarion's scale and front registration pins use the fitted profile.
5. **Grimoire and inventory.** The builder interprets a front-only override for a catalog enemy as scoped to the board rig and the catalog still. Its Grimoire alias uses the inherited look. Existing paired front and rear overrides preserve their existing assignments. Vyraketh is the only catalog enemy with a front-only override today. The Grimoire uses the generated manifest to select the alias. The before/after inventory is identical, and the Grimoire probe compares pixels and source metadata for 44 catalog entries against the baseline script.

## Headless proof

```text
DRR12 CERTIFIED fronts=6 legacy=0 pending_judge=5
DRR12 PORTRAITS verify=32 pass=32 fail=0
DRR12 CONTACT iskaldra from=(178.836842,220.489474) to=(35.518868,201.122642) half_width=24.161150
DRR12 CONTACT tharokh from=(49.958333,230.041667) to=(166.590909,221.204545) half_width=27.016462
DRR12 CONTACT noctyrax from=(59.944444,230.222222) to=(154.975000,228.000000) half_width=21.758019
DRR12 CONTACT vyraketh from=(57.000000,220.000000) to=(172.562500,220.687500) half_width=22.058600
DRR12 CONTACT zekarion from=(61.142857,234.000000) to=(171.500000,234.500000) half_width=22.124612
DRR12 CONTACT vaeloryx from=(74.214286,223.357143) to=(158.633333,224.300000) half_width=28.553651
DRR12 SHADOW changed=noctyrax,tharokh,vaeloryx,vyraketh,zekarion
DRR12 CEL_INVENTORY identical=1
DRR12 BAND zekarion alpha=0.62 paw_coverage_px=10.478321 sole_margin_px=14.115841 capsule_margin_px=-14.862758
DRR05 FOOTPRINT option=drr12 front breath frames=83 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=drr12 front call frames=71 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=drr12 front charge frames=71 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=drr12 front claw frames=59 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=drr12 front hit frames=24 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=drr12 front idle frames=109 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=drr12 front rest frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR05 FOOTPRINT option=drr12 front roar frames=115 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR12 ZEKARION RESTING TAIL tail_tip=533
DRR12 ZEKARION scale from=1.92 to=2.96 spill=0 limiting=claw:claw_near@32 phase=0.550000 margin_px=0.114663
DRR12 ZEKARION NEXT limiting=claw:claw_near@32 phase=0.550000 margin_px=-0.040329
DRR12 BAND vyraketh alpha=0.62 paw_coverage_px=7.406401 sole_margin_px=30.716888 capsule_margin_px=10.295033
DRR12 BAND vaeloryx alpha=0.62 paw_coverage_px=7.332092 sole_margin_px=33.374143 capsule_margin_px=9.481317
DRR12 ZEKARION CAMERA scale=2.96 tile_step_px=61.240390 anchor=[114.318472, 233.320302] limiting=claw:claw_near@32 phase=0.550000 margin_px=0.114663 PASS
DRR12 ZEKARION CAMERA scale=2.97 tile_step_px=61.150246 anchor=[114.318479, 233.320288] limiting=claw:claw_near@32 phase=0.550000 margin_px=-0.044656 FAIL
DRR12 ZEKARION CAMERA scale=2.98 tile_step_px=61.060098 anchor=[114.318472, 233.320302] limiting=claw:claw_near@32 phase=0.550000 margin_px=-0.203569 FAIL
DRR12 ZEKARION CAMERA scale=2.99 tile_step_px=60.970341 anchor=[114.318479, 233.320288] limiting=claw:claw_near@32 phase=0.550000 margin_px=-0.361988 FAIL
DRR12 GRIMOIRE vyraketh identical=1 mode=off catalog_entries=44
DRR12 GRIMOIRE vyraketh identical=1 mode=all catalog_entries=44
DRR12 APPROVED PINS PASS (inventory, file digests, image bounds, layouts and animated sheets)
```

The baseline `codex/drr-09` whole registry returned
`ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)`.
The strict Iskaldra check returned the same line. Each other strict check returned
`ART IDENTITY CHECK: FAIL (1 failures, 0 pending_reart warnings, 0 skipped replays)`
for that front's missing judge PASS and date. The merged whole registry returned
`ART IDENTITY CHECK: FAIL (5 failures, 0 pending_reart warnings, 0 skipped replays)`.
All five findings are the pending judge verdicts.

The Grimoire cel-mode probe used the real generated variants present on disk
and fed their inventory assignments to the runtime in memory. Cel-off and
cel-all lookups both matched the baseline Grimoire script for all 44
catalog entries, including the generated Vyraketh alias in cel-all.

The baseline and implementation turn-order semantics summaries are identical.

```text
TURN ORDER STILL PORTRAITS: PASS (6 identities + Unknown Presence; rail + landing strip; 30 processed frames)
TURN ORDER PORTRAITS SEMANTICS: FAIL
ERROR: Rail displays the rebuilt portrait pixels: acolyte
ERROR: Rail displays the rebuilt portrait pixels: veilbound_acolyte
ERROR: Rail displays the rebuilt portrait pixels: harrier
ERROR: Rail displays the rebuilt portrait pixels: grave_surgeon
ERROR: Rail displays the rebuilt portrait pixels: warden
ERROR: Five distinct rebuilt portraits are visible
```

| Check | Observed result | Log in `output/drr12/` |
| --- | --- | --- |
| All portrait recipes | `TURN ORDER ASSETS: PASS (verify; all)` | `portraits.log` |
| Art identity tests | `Ran 112 tests in 267.435s`, `FAILED (failures=2)`. The whole-registry test and the Zekarion tamper test both require completed judge verdicts. | `art-identity-tests-final.log` |
| Approved content manifest | `Ran 1 test in 31.744s`, `FAILED (failures=1)`. The pack helper reported `error: command timed out after 30 seconds.` | `approved-content-2.96.log` |
| Direct approved pack smoke | `APPROVED CONTENT SMOKE: PASS` when building and when loading the pack with the task runner's default timeout. | `package-smoke-2.96/build.log`, `package-smoke-2.96/load.log` |
| Default Python group | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 109.175s`, `FAILED (failures=2)`. The approved pack helper exceeded 30 seconds, and the runner cancellation test reported `Child did not start`. The optional timing-cache write was denied by the Git sandbox. | `python-default-2.96.log` |
| Rules text lint | `Ran 3 tests in 0.204s`, `OK` | `rules-text.log` |
| Icon identity policy | `Ran 10 tests in 0.191s`, `OK` | `icon-identity.log` |
| Proof scripts | `DRR12 PROOF SCRIPTS SYNTAX PASS` | Shell syntax and Python AST checks |
| Turn-order semantics | Same reported failures on the starting merge and the implementation. | `semantics-baseline.log`, `semantics.log` |

The approved manifest's inventory, digests, image bounds, layouts, and animated
sheet assertions passed independently after repinning. Both full project suites
are reserved for the design owner's integration run.

The focused commands used the task runner for all Godot entry points.

```sh
python3 tools/godot_task_runner.py --task-id drr-12 --stream -- godot --headless --path . --script tools/build_turn_order_assets.gd -- --verify-only
python3 tools/godot_task_runner.py --task-id drr-12 --stream -- godot --headless --path . --script tests/turn_order_portraits_probe.gd -- --semantics-only
for dragon in iskaldra tharokh noctyrax vyraketh zekarion vaeloryx; do
    python3 tools/art_identity_gate.py check --strict --id "$dragon"
done
python3 tools/art_identity_gate.py check
OPENBLAS_NUM_THREADS=1 python3 tests/test_art_identity_gate.py
LABYRINTH_TASK_ID=drr-12 LABYRINTH_CEL_LOOK=off python3 -m unittest tests.test_approved_content_manifest
LABYRINTH_TASK_ID=drr-12 LABYRINTH_CEL_LOOK=off GIT_OPTIONAL_LOCKS=0 python3 tools/run_python_suite.py --shards 4 --all-groups --output-dir "$PWD/output/drr12/python-default-2.96"
python3 tests/test_rules_text_lint.py
python3 tests/test_icon_identity_policy.py
python3 tools/drr12/fit.py output/drr12/dry-final output/drr12/contacts.json --zekarion-baseline output/drr12/fit-input/zekarion/geometry.json
python3 tools/drr12/audit.py output/drr12
```

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-12 && tools/drr12/native.sh "$PWD/output/drr12/native"
```

The launcher prepares a verified fixture for each dragon using
`python3 tools/inspection_fixture.py --task-id drr-12 --run-id "drr12-$$-$dragon" --manifest "$dir/fixture.json" --scenario dragon --dragon-id "$dragon" --dragon-depth "$depth" --dragon-case encounter`.
The five elemental encounters use depth 20. Noctyrax uses depth 24 because
the fixture validator reserves depth 24 for Noctyrax and rejects him at
depth 20. The launcher builds the generated cel look, runs the native probe
through `tools/visual_probe_runner.py`, validates 1920×1080 proof at 100% UI
scale, and writes each dragon's image paths to its `manifest.json`. The 3×2
sheet goes to `output/drr12/native/standing-contact-sheet.png`. Windowed
proof requires the design owner's macOS renderer.

The headless run verified all six fixture manifests and reached all 18
pose witnesses. The final Zekarion profile was checked again in its verified
fixture. Native PNGs remain pending. The headless mode was `all` with
source-art fallback because the generated manifest was pending.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-12 && tools/drr12/native.sh "$PWD/output/drr12/dry-final" --dry-run
```

```text
DRR12 ENCOUNTER iskaldra standing clip=idle phase=0.166667 DRY RUN
DRR12 ENCOUNTER iskaldra walk clip=walk phase=0.450000 DRY RUN
DRR12 ENCOUNTER iskaldra attack clip=talon phase=0.500000 DRY RUN
DRR12 ENCOUNTER tharokh standing clip=idle phase=0.138889 DRY RUN
DRR12 ENCOUNTER tharokh walk clip=walk phase=0.349999 DRY RUN
DRR12 ENCOUNTER tharokh attack clip=claw phase=0.500000 DRY RUN
DRR12 ENCOUNTER noctyrax standing clip=idle phase=0.138889 DRY RUN
DRR12 ENCOUNTER noctyrax walk clip=walk phase=0.900000 DRY RUN
DRR12 ENCOUNTER noctyrax attack clip=claw phase=0.500000 DRY RUN
DRR12 ENCOUNTER vyraketh standing clip=idle phase=0.166667 DRY RUN
DRR12 ENCOUNTER vyraketh walk clip=walk phase=0.900000 DRY RUN
DRR12 ENCOUNTER vyraketh attack clip=maw phase=0.500000 DRY RUN
DRR12 ENCOUNTER zekarion standing clip=idle phase=0.185185 DRY RUN
DRR12 ENCOUNTER zekarion walk clip=walk phase=0.900000 DRY RUN
DRR12 ENCOUNTER zekarion attack clip=claw phase=0.500000 DRY RUN
DRR12 ENCOUNTER vaeloryx standing clip=idle phase=0.166667 DRY RUN
DRR12 ENCOUNTER vaeloryx walk clip=walk phase=0.900000 DRY RUN
DRR12 ENCOUNTER vaeloryx attack clip=dive phase=0.500000 DRY RUN
```

## Chosen defaults

- Proof-only positioning places the hero at board offset `(0, 3)` from
  the boss to show the front in the production idle facing rule.
- Walk witnesses use 45% of one projected tile of travel. Attack witnesses
  use authored phase 0.5 of Talon, Claw, Claw, Maw, Claw and Dive in
  Iskaldra, Tharokh, Noctyrax, Vyraketh, Zekarion and Vaeloryx order.
- The probe waits two frames after submitting each pose. The headless
  clock uses 60 Hz. The windowed probe allows 120 seconds per encounter.
- The native image contract checks luminance range 8 and standard deviation
  2 in the central 960×540 proof region.
- Headless proof receipts are in `output/drr12/`, including the
  pre-resize Zekarion geometry at `fit-input/zekarion/geometry.json` and the final geometry in
  `dry-final/zekarion/geometry.json`.

## Design placeholders and open issues

- `TODO_DESIGN_judge_tharokh`, `TODO_DESIGN_judge_noctyrax`,
  `TODO_DESIGN_judge_vyraketh`, `TODO_DESIGN_judge_vaeloryx`,
  `TODO_DESIGN_judge_zekarion`.
- `TODO_DESIGN_zekarion_contact_capsule_spill` in the fit receipt records
  the feathered edge outside the footprint. The paws and resting tail
  satisfy the zero-spill fit at 2.96.
- The full local cel regeneration was stopped after producing the Vyraketh
  alias. The local generated manifest is pending. The native launcher
  refreshes that cache and its manifest before recording.

## Files changed

- `spec/art_identity/registry.json` and the five front
  `candidate_entries.json` files for Tharokh, Noctyrax, Vyraketh, Vaeloryx
  and Zekarion. Vaeloryx and Vyraketh also have canonical `front/kit.json`
  copies of their staged kit bytes.
- `tools/build_turn_order_assets.gd`, `scripts/actor_presentation.gd`,
  `assets/generated/unit_shadow_cache.res`, `tests/approved_asset_pins.json`,
  `scripts/grimoire_panel.gd`, and `tools/cel_look_inventory.py`.
- `tools/drr12/audit.py`, `fit.py`, `grimoire_probe.gd`,
  `encounter.gd`, `native_contract.json`, `native.sh`,
  `contact_sheet.py`, the two adjacent script UID sidecars, and this report.
