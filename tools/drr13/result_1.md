# drr-13 fix round 1

The six fixes are uncommitted changes over `a28e020cd`. The
[headless logs](../../output/drr13/round1/) include the verified depth-8
Tharokh and depth-20 Zekarion encounter manifests.

## Requirements

1. **Worldspine Claw.** The rear registry override selects
   `claw_fore_far`, `sole_fore_far`, and `lower_fore_far`. The proof
   samples the strike at 0.42 through the authored and live paths and
   measures the strike point against opaque claw texels transformed by
   the submitted bones. It tests the planted foreclaw independently.
2. **Zekarion pace.** The walk scheduler converts the 100-source-pixel
   timing distance through the reference scale 1.92 and the registered
   scale 2.96. The 0.76 s authored cycle and the sampled gait keep their
   respective timing and geometry. The probe compares the production
   scheduler's recorded frame count and duration against the previous
   1.92 calculation through the same combat pacing. Both facings used 33
   authored frames and 0.183348 s on the active encounter clock. The
   unchanged actor-presentation suite passed.
3. **Mid-walk zoom.** The tile callback captures projected source travel
   before the walk and submits it with normalized tile progress. Tharokh
   and Zekarion's front fit whole cycles to that captured distance.
   Zekarion's legacy rear stance clock also uses captured travel. The
   proof changes the board zoom by 20% on the first observed sample past
   halfway and compares the final submitted walk pose with a no-zoom
   run. It also measures world-space drift on consecutive planted
   samples in the no-zoom walk.
4. **Tharokh rear verdict.** The rear candidate carries the director's
   exact dated PASS, and the registry contains the same kit entry. The
   strict gate checked the recorded adoption as a kit.
5. **drr-12 audit.** The certification audit requires dated PASS records,
   matching candidate entries for the five fronts that have them, and
   clean strict-gate receipts for each dragon and the entire registry.
   The focused `--certify-only` run used fresh receipts against this
   worktree. The original full audit also requires historical portrait,
   contact, shadow and inventory receipts from the drr-12 merge.
6. **Vaeloryx lore.** The first entry matches the supplied wording in the
   Grimoire and both live fixtures. The second entry matches
   `a28e020cd`. The TXT34 one-off authoring script and historical report
   retain their original record.

## Motion proof

[Tharokh motion log](../../output/drr13/round1/tharokh/motion.log) ·
[Zekarion motion log](../../output/drr13/round1/zekarion/motion.log)

```text
DRR13 R1 STRIKE front contact=0.420000 origin_px=(1012.675598,510.012756) swinging=claw_fore_near distance_px=0.000000 planted_px=33.452691 live_error_px=0.000086 PASS
DRR13 R1 STRIKE rear contact=0.420000 origin_px=(1055.847534,459.959961) swinging=claw_fore_far distance_px=0.000000 planted_px=5.831738 live_error_px=0.000000 PASS
DRR13 R1 STRIKE mirrored_rear contact=0.420000 origin_px=(994.381470,459.959961) swinging=claw_fore_far distance_px=0.000000 planted_px=5.831709 live_error_px=0.000000 PASS
DRR13 R1 WALK tharokh rear zoom_at=0.564102 zoom_ratio=1.200000 arrival=0.000000 no_zoom_arrival=0.000000 plant_drift_px=0.000126 plant_samples=12 PASS
DRR13 ROUND1 MOTION tharokh PASS
DRR13 R1 PACE zekarion front frames=33 old_frames=33 duration_s=0.183348 old_duration_s=0.183348 PASS
DRR13 R1 WALK zekarion front zoom_at=0.545455 zoom_ratio=1.200000 arrival=0.000000 no_zoom_arrival=0.000000 plant_drift_px=0.000136 plant_samples=12 PASS
DRR13 R1 PACE zekarion rear frames=33 old_frames=33 duration_s=0.183348 old_duration_s=0.183348 PASS
DRR13 R1 WALK zekarion rear zoom_at=0.545454 zoom_ratio=1.200000 arrival=0.467559 no_zoom_arrival=0.467559 plant_drift_px=0.000173 plant_samples=12 PASS
DRR13 ROUND1 MOTION zekarion PASS
```

[Tharokh stride regression](../../output/drr13/round1/tharokh/stride.log) ·
[Zekarion encounter regression](../../output/drr13/round1/zekarion/drr12-probe.log)

```text
DRR09 STRIDE tharokh rear tiles=1 max_plant_slide_px=0.000126 idle_bind=PASS PASS
DRR09 STRIDE tharokh rear tiles=2 max_plant_slide_px=0.000126 idle_bind=PASS PASS
DRR09 FIGHT tharokh DRY RUN walk_rear PASS frames=35
DRR12 ENCOUNTER zekarion standing clip=idle phase=0.185185 DRY RUN
DRR12 ENCOUNTER zekarion walk clip=walk phase=0.900000 DRY RUN
DRR12 ENCOUNTER zekarion attack clip=claw phase=0.500000 DRY RUN
```

## Art and focused checks

```text
PASS assets/units/tharokh_cutout/rear/rest.png (kit; kit_version adopted_source)
ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)
DRR12 CERTIFIED fronts=6 legacy=0 judge_pass=6
DRR13 R1 TEXT BASELINE enemy:iskaldra existing_fixture_mismatch=true
DRR13 R1 TEXT enemy:vaeloryx fixtures_match=true second_entry_unchanged=true
```

| Check | Exact result |
| --- | --- |
| [Focused Godot suites](../../output/drr13/round1/focused.log) | `DRR13 FOCUSED GODOT PASS checks=2927 failures=0` |
| [Art identity tests](../../output/drr13/round1/art-tests.log) | `Ran 112 tests in 87.446s`, `OK` |
| [Rules-text lint](../../output/drr13/round1/rules-text.log) | `Ran 3 tests in 0.049s`, `OK`, `PASS: Rules text lint (16 existing hits)` |
| [Short Card Tooltips](../../output/drr13/round1/short_card_tooltips_test.log) | `SHORT CARD TOOLTIPS TEST RESULT: PASS (704 checks, 0 failures)` |
| [Card Panel Text](../../output/drr13/round1/card_panel_text_test.log) | `CARD PANEL TEXT TEST RESULT: PASS (2210 definitions, 7726 panels, 15683 checks, 0 failures)` |
| [Other fixture readers](../../output/drr13/round1/text-suites.log) | `DRR13 R1 TEXT dragon_feedback1 checks=84 failures=1`, `DRR13 R1 TEXT inline_icon_description checks=2832 failures=0`, `DRR13 R1 TEXT relic_u1 checks=4510 failures=0`, `DRR13 R1 TEXT skill_tree checks=387 failures=0`. The existing Iskaldra lore mismatch was the sole failure. |
| [Python default group](../../output/drr13/round1/python-default.log) | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 30.786s`, `OK`. Git sandbox denied the optional timing-cache write. |

## Reproduction

Run from `/Users/borgerding/workspace/Labyrinth.worktrees/drr-13`. Logs
above were collected with these focused entry points.

```sh
export LABYRINTH_TASK_ID=drr-13 LABYRINTH_CEL_LOOK=off OPENBLAS_NUM_THREADS=1
r="$PWD/output/drr13/round1"
mkdir -p "$r"
for dragon in tharokh zekarion; do
    dir="$r/$dragon"
    mkdir -p "$dir"
    depth=8
    if [ "$dragon" = zekarion ]; then depth=20; fi
    python3 tools/inspection_fixture.py --task-id drr-13 --run-id "drr13-r1-$dragon" --manifest "$dir/fixture.json" --scenario dragon --dragon-id "$dragon" --dragon-depth "$depth" --dragon-case encounter > "$dir/fixture.log" 2>&1
    save=$(python3 tools/drr01/finalize_fight.py --fixture-log "$dir/fixture.log")
    python3 tools/godot_task_runner.py --task-id drr-13 --stream -- godot --headless --fixed-fps 60 --path . --script tools/drr13/round1_motion.gd -- --dragon "$dragon" --fixture "$save" > "$dir/motion.log" 2>&1
done
python3 tools/art_identity_gate.py check --strict > "$r/gate-registry.log" 2>&1
for dragon in iskaldra tharokh noctyrax vyraketh zekarion vaeloryx; do
    python3 tools/art_identity_gate.py check --strict --id "$dragon" > "$r/gate-$dragon.log" 2>&1
done
python3 tools/drr12/audit.py "$r" --certify-only
python3 tests/test_art_identity_gate.py
python3 tests/test_rules_text_lint.py
for probe in tools/drr13/focused.gd tests/short_card_tooltips_test.gd tests/card_panel_text_test.gd output/drr13/round1/text_suites.gd; do
    python3 tools/godot_task_runner.py --task-id drr-13 --stream -- godot --headless --path . --script "$probe"
done
GIT_OPTIONAL_LOCKS=0 PYTHONDONTWRITEBYTECODE=1 python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$r/python-default"
```

The inspected geometry uses the encounter board at 100% UI scale and a
fixed 60 Hz headless clock. The proof's 20% zoom and 0.001 px acceptance
tolerance are local to `round1_motion.gd`. No native capture was needed
for this round.

## Files changed

- `scripts/enemy_strike_points.gd`, `scripts/run_scene.gd`,
  `scripts/tharokh_cutout/renderer.gd`, and
  `scripts/zekarion_cutout/renderer.gd`
- `spec/art_identity/adoptions/tharokh/rear/candidate_entries.json` and
  `spec/art_identity/registry.json`
- `tools/drr12/audit.py`
- `data/grimoire.json`, `tests/fixtures/bos02_feedback1_grimoire.json`,
  and `tests/fixtures/txt20_rules_copy.json`
- `tools/drr13/round1_motion.gd`, its UID, and this report
