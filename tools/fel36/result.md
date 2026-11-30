# fel-36 · Body rim holes

[Round 1 step budget and proof](result_1.md)

The implementation is in the `codex/fel-36` worktree. The production base is fel-35 at `1952da4e8`. The paired native Vaeloryx takes use the same scratch art and rig at `4a9285410`.

| Decision | Implementation |
| --- | --- |
| 1. Hole | The shared shader checks the composed silhouette texture against the existing 0.5 opaque threshold. An open ray or a contour reaching beyond the texture establishes a connection to the exterior. The contour walk handles enclosed gaps, islands and paths that turn. |
| 2. Rim coverage | Team rims and the x-ray unit rims share the gate. The gate affects the rim term before its existing alpha and occluder-edge calculations. The checker fill continues to sample original body and blocker alpha. |
| 3. Roster | Both views of every enemy catalog entry and the protagonist run through the same check. Exterior samples keep the original dilation and compositing. |
| 4. Live pose | The shader reads the texture submitted for the current draw, including the composed rig viewport. The classifier has no cached pose or GPU readback. |

## Files

- `scripts/board_unit_team_outlines.gd` enables the rule on retained team rims.
- `scripts/board_occlusion_silhouettes.gd` enables it on x-ray unit rims and reapplies the binding when switching to the prop-edge shader.
- `scripts/board_occlusion_silhouettes.gdshader` classifies transparent components and applies the gate to the shared rim.
- `tools/fel36/board_case.gd`, `pose_dump.gd`, `audit.py`, `headless.sh` and `perf.sh` provide the headless fixture, alpha model, independent flood comparison and matched performance probe.
- `tools/fel36/merge.py`, `native.sh`, `native_probe.gd`, `native_contract.json`, `native_media.py` and `roster.json` prepare the scratch revision and produce native proof. The three new GDScript files include UID sidecars.

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-36 && \
  tools/fel36/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/fel-35 \
  /private/tmp/labyrinth_codex/fel-36/native-owner
```

The launcher uses the real renderer at 1920×1080, 100% UI scale, with `LABYRINTH_CEL_LOOK=all`. It runs this depth-4 fixture command in its scratch branch project.

```sh
cd /private/tmp/labyrinth_codex/fel-36/native-owner/scratch/branch-project && \
  python3 tools/inspection_fixture.py --task-id fel-36 --run-id fel36-vaeloryx-owner \
    --manifest /private/tmp/labyrinth_codex/fel-36/native-owner/vaeloryx-owner-fixture.json \
    --scenario dragon --dragon-id vaeloryx --dragon-depth 4 --dragon-case encounter
```

The launcher calls `tools/visual_probe_runner.py` for each side and mode with the proof contract and requires a visible actor and live rim registration. Output under `native-owner/comparison/` includes `vaeloryx-rest-full.png`, `vaeloryx-rest-1x.png`, `vaeloryx-rest-3x.png`, `vaeloryx-idle.mp4` (four seconds) and one `<unit>-<view>-3x.png` for each holed base rest view. Baseline is on the left. Validated PNG paths are in `{base,branch}/{rest,idle,gallery}/manifest.json`.

## Reproduction

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-36
proof=/private/tmp/labyrinth_codex/fel-36
tools/fel36/headless.sh ../fel-35 "$proof/reproduction"
python3 tools/fel36/audit.py topology
tools/fel36/perf.sh ../fel-35 "$(cat "$proof/../fel-35/census-final/timing-fixture.txt")" "$proof/perf-repeat"
```

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-36
run=(python3 tools/godot_task_runner.py --task-id fel-36 --stream -- godot)
FEL13_MODE=focused "${run[@]}" --headless --path . --script tools/fel13/session.gd
for script in tools/fel02/focused.gd tools/rd02/focused_checks.gd tests/board_surface_presentation_test.gd tools/fel33/motion.gd; do
  "${run[@]}" --headless --path . --script "$script"
done
"${run[@]}" --headless --fixed-fps 60 --path . --script tools/fel35/motion.gd
for project in . ../fel-35; do
  for mode in off window always; do
    FEL26_PARITY=1 FEL26_AUDIT=1 FEL13_FIXTURE=P3 FEL13_MODE=dry FEL13_SIDE=branch LABYRINTH_OCCLUDER_EDGE="$mode" \
      "${run[@]}" --headless --path "$project" --script res://tools/fel13/session.gd
  done
  "${run[@]}" --headless --path "$project" --script res://tests/combat_board_projection_test.gd
  "${run[@]}" --headless --path "$project" --script res://tools/rd02/silhouette_proof.gd
done
"${run[@]}" --headless --path ../fel-35 --script res://tools/fel33/motion.gd
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
GIT_OPTIONAL_LOCKS=0 GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.fsmonitor GIT_CONFIG_VALUE_0=false \
  python3 tools/run_python_suite.py --shards 4 --changed-since HEAD \
    --output-dir /private/tmp/labyrinth_codex/fel-36/python-default-repeat
```

## Chosen defaults

- The headless gallery uses a 9×9 test board, an actor at (4,4), hero placements at (4,7) and (4,2) for the enemy angles, and 20 HP. The protagonist is placed at (4,4). Headless proofs use source art with cel variants off. The native gallery uses the same fixture with cel variants on.
- Clip proof samples 60 Hz plus endpoints, using compiled or authored counts when available. Legacy clips with no exported duration use a one-second sampling grid, with half a second for hits.
- The contour control uses all 512 binary 3×3 grids and 5,000 seeded 9×9 grids with seed 36. The headless launcher batches six rigs per process with a 30-minute timeout for full-resolution rasterization.
- Native proof allows 600 frames to settle an encounter and 240 seconds per renderer invocation. Crops add 12 px of context. The visual contract checks a 1440×640 board region at (240,160) with minimum luma range 24 and standard deviation 4. The idle witness contains 240 consecutive frames at 60 fps.
- The headless timing harness inherits fel-35's matched census instrumentation. It uses three pairs of 600 measured board redraws, 50-frame alternating batches, and the median paired delta.

No `TODO_DESIGN` placeholders were needed.

## Matched headless timing

The fel-30 census fixture is `30005-04-02-player_turn-00`, with four active unit rims, five bodies and two content windows. The median paired CPU board-draw increase was 0.064 ms. One of the three pairs exceeded 0.10 ms. The GPU workload awaits native validation.

```text
FEL36 PERF pair=1 board_draw_ms before=6.873 after=6.937 delta=+0.064 idle=0/0
FEL36 PERF pair=2 board_draw_ms before=7.103 after=7.076 delta=-0.027 idle=0/0
FEL36 PERF pair=3 board_draw_ms before=7.279 after=7.439 delta=+0.160 idle=0/0
FEL36 PERF board_draw_ms before=6.873 after=6.937 delta=+0.064 PASS
```

[Timing summary](/private/tmp/labyrinth_codex/fel-36/perf-repeat.log) · [Per-sample logs](/private/tmp/labyrinth_codex/fel-36/perf-repeat)

## Focused and native dry checks

```text
FEL13 FOCUSED PASS checks=42 failures=0
FEL02 FOCUSED PASS checks=122 failures=0
RD02 FOCUSED: PASS (5472 checks, 0 failures)
TEST RESULT: PASS board surface presentation
FEL35 MOTION clip_frames=240 live_frames=12 fade_frames=8 depth=1 self_excluded=1 moving_cover=pass death=pass PASS
FEL26 EDGE off P3 edge_texels=0 PASS
PASS: Rules text lint (16 existing hits)
FEL36 SHELL, PYTHON AND JSON SYNTAX PASS
FEL36 SIDECARS resources=3 PASS
Inspection fixture verified.
FEL36 NATIVE DRY rest takes=1 PASS
FEL36 NATIVE DRY idle takes=1 PASS
FEL36 NATIVE DRY gallery takes=68 PASS
FEL36 NATIVE ROSTER matched rest views=68 PASS
FEL36 NATIVE gallery_takes=1 idle_frames=240 path=/private/tmp/labyrinth_codex/fel-36/native-media-smoke/comparison PASS
```

UI identity lint printed `Ran 25 tests in 6.035s` and `OK`. The fixture verifier certified the scratch depth-4 save. The dry rest and idle checks passed on both scratch projects. The media smoke reused the existing drr-08 native frames and idle video on both sides to exercise the crop and 240-frame export. New windowed captures and native shader execution await the design-owner run.

[Focused logs](/private/tmp/labyrinth_codex/fel-36/focused) · [Fixture log](/private/tmp/labyrinth_codex/fel-36/fixture.log) · [Native dry logs](/private/tmp/labyrinth_codex/fel-36) · [Media smoke](/private/tmp/labyrinth_codex/fel-36/native-media-smoke/comparison)

## Python default group

```text
SELECTED MODULES: 23 of 59
Ran 196 tests in 31.267s

OK
```

The first run during concurrent proof work printed `Ran 196 tests in 119.000s` and `FAILED (failures=2)`. Its approved-content Godot check timed out and its runner-cancellation check reported `Child did not start`. Both passed on the quiet retry. The optional cached-timing update had a read-only Git metadata warning.

[Passing retry](/private/tmp/labyrinth_codex/fel-36/python-default-repeat.log) · [First run](/private/tmp/labyrinth_codex/fel-36/python-default.log)

## Open issues

The following results reproduced on the unchanged fel-35 baseline. The projection test has stale shadow-method overrides. The rd-02 silhouette script references removed constants. The rd-02 focused assertions passed and emitted the existing palette shader and cleanup diagnostics.

```text
ERROR: FEL33 MOTION effect-only action must hide the actor without rebuilding the prop checker
FEL26 EDGE COUNTS 4 expected 6
FEL26 EDGE window P3 edge_texels=3210 FAIL
FEL26 EDGE always P3 edge_texels=4024 FAIL
COMBAT BOARD PROJECTION TEST: FAIL (1 errors)
SCRIPT ERROR: Parse Error: Cannot find member "OBJECT_ON" in base "res://scripts/board_occlusion_silhouettes.gd".
SCRIPT ERROR: Parse Error: Cannot find member "OBJECT_OFF" in base "res://scripts/board_occlusion_silhouettes.gd".
```

The named `.codex/tasks/briefs/fel-35.md` path was missing. The current implementation, the fel-35 handoff in `tools/fel35/result.md` and the base controls provided the comparison. No full suite ran.

## Headless topology proof

The headless probe rasterizes the production rigs at source resolution and checks the shader's contour walk against an independent transparent-region flood. The before counts model the original 2 px kernel at the submitted board rectangle. The before/after comparisons use identical body inputs and compare rim alpha. Closure checks cover every enclosed source texel for each sampled pose. The opening count records frames where a previously enclosed texel was transparent and outside, and the walk permitted its existing rim.

```text
FEL36 CLIPS side=base units=41 clips=309 frames=33260 opening_frames=7456 PASS
FEL36 CLIPS side=drr units=1 clips=9 frames=1036 opening_frames=381 PASS
```

[Headless outputs and logs](/private/tmp/labyrinth_codex/fel-36/final)

### Base rest and topology controls

```text
FEL36 TOPOLOGY exhaustive_3x3=512 seeded_9x9=5000 changed=0
FEL36 HOLES acolyte front rest holes=1 rim_px_in_holes before=0 after=0
FEL36 HOLES arc_thrall rear rest holes=1 rim_px_in_holes before=0 after=0
FEL36 HOLES ash_hound front rest holes=5 rim_px_in_holes before=22 after=0
FEL36 HOLES ash_hound rear rest holes=5 rim_px_in_holes before=4 after=0
FEL36 HOLES ashen_reaver front rest holes=1 rim_px_in_holes before=33 after=0
FEL36 HOLES ashen_reaver rear rest holes=1 rim_px_in_holes before=0 after=0
FEL36 HOLES bell_tender front rest holes=3 rim_px_in_holes before=73 after=0
FEL36 HOLES bell_tender rear rest holes=6 rim_px_in_holes before=52 after=0
FEL36 HOLES bile_bloomer rear rest holes=2 rim_px_in_holes before=8 after=0
FEL36 HOLES briar_weaver front rest holes=5 rim_px_in_holes before=11 after=0
FEL36 HOLES briar_weaver rear rest holes=5 rim_px_in_holes before=4 after=0
FEL36 HOLES chainbound_gaoler front rest holes=5 rim_px_in_holes before=19 after=0
FEL36 HOLES chainbound_gaoler rear rest holes=5 rim_px_in_holes before=33 after=0
FEL36 HOLES cinder_droplet front rest holes=13 rim_px_in_holes before=10 after=0
FEL36 HOLES cinder_droplet rear rest holes=10 rim_px_in_holes before=3 after=0
FEL36 HOLES cinder_ooze rear rest holes=1 rim_px_in_holes before=4 after=0
FEL36 HOLES craghide front rest holes=3 rim_px_in_holes before=5 after=0
FEL36 HOLES ember_hoarder front rest holes=6 rim_px_in_holes before=41 after=0
FEL36 HOLES ember_hoarder rear rest holes=2 rim_px_in_holes before=111 after=0
FEL36 HOLES ember_tick front rest holes=6 rim_px_in_holes before=41 after=0
FEL36 HOLES ember_tick rear rest holes=2 rim_px_in_holes before=111 after=0
FEL36 HOLES frostglass_lancer front rest holes=2 rim_px_in_holes before=391 after=0
FEL36 HOLES frostglass_lancer rear rest holes=1 rim_px_in_holes before=173 after=0
FEL36 HOLES gale_herald rear rest holes=10 rim_px_in_holes before=79 after=0
FEL36 HOLES gallows_roc front rest holes=6 rim_px_in_holes before=9 after=0
FEL36 HOLES gallows_roc rear rest holes=10 rim_px_in_holes before=13 after=0
FEL36 HOLES glacial_mirror rear rest holes=5 rim_px_in_holes before=5 after=0
FEL36 HOLES gloam_stalker front rest holes=2 rim_px_in_holes before=111 after=0
FEL36 HOLES gloam_stalker rear rest holes=1 rim_px_in_holes before=15 after=0
FEL36 HOLES grave_surgeon front rest holes=2 rim_px_in_holes before=103 after=0
FEL36 HOLES grave_surgeon rear rest holes=2 rim_px_in_holes before=29 after=0
FEL36 HOLES gust_shrike rear rest holes=1 rim_px_in_holes before=7 after=0
FEL36 HOLES harrier rear rest holes=25 rim_px_in_holes before=115 after=0
FEL36 HOLES hoarfrost_seer front rest holes=8 rim_px_in_holes before=181 after=0
FEL36 HOLES hoarfrost_seer rear rest holes=10 rim_px_in_holes before=242 after=0
FEL36 HOLES hollow_mimic front rest holes=4 rim_px_in_holes before=250 after=0
FEL36 HOLES hollow_mimic rear rest holes=6 rim_px_in_holes before=185 after=0
FEL36 HOLES iskaldra front rest holes=16 rim_px_in_holes before=1464 after=0
FEL36 HOLES iskaldra rear rest holes=10 rim_px_in_holes before=1796 after=0
FEL36 HOLES last_lamplighter front rest holes=3 rim_px_in_holes before=161 after=0
FEL36 HOLES last_lamplighter rear rest holes=5 rim_px_in_holes before=178 after=0
FEL36 HOLES noctyrax front rest holes=7 rim_px_in_holes before=2718 after=0
FEL36 HOLES noctyrax rear rest holes=22 rim_px_in_holes before=5522 after=0
FEL36 HOLES player front rest holes=7 rim_px_in_holes before=16 after=0
FEL36 HOLES player rear rest holes=1 rim_px_in_holes before=1 after=0
FEL36 HOLES rime_spitter rear rest holes=1 rim_px_in_holes before=1 after=0
FEL36 HOLES rime_whelp front rest holes=1 rim_px_in_holes before=1 after=0
FEL36 HOLES rime_whelp rear rest holes=2 rim_px_in_holes before=18 after=0
FEL36 HOLES rimejaw front rest holes=1 rim_px_in_holes before=253 after=0
FEL36 HOLES rimejaw rear rest holes=5 rim_px_in_holes before=122 after=0
FEL36 HOLES roc_fledgling front rest holes=6 rim_px_in_holes before=5 after=0
FEL36 HOLES roc_fledgling rear rest holes=6 rim_px_in_holes before=3 after=0
FEL36 HOLES slag_mortar front rest holes=2 rim_px_in_holes before=148 after=0
FEL36 HOLES stoneback_mite rear rest holes=2 rim_px_in_holes before=2 after=0
FEL36 HOLES storm_cantor front rest holes=6 rim_px_in_holes before=501 after=0
FEL36 HOLES storm_cantor rear rest holes=6 rim_px_in_holes before=121 after=0
FEL36 HOLES tharokh front rest holes=7 rim_px_in_holes before=966 after=0
FEL36 HOLES tharokh rear rest holes=8 rim_px_in_holes before=3078 after=0
FEL36 HOLES vaeloryx front rest holes=22 rim_px_in_holes before=4162 after=0
FEL36 HOLES vaeloryx rear rest holes=56 rim_px_in_holes before=1470 after=0
FEL36 HOLES veilbound_acolyte rear rest holes=2 rim_px_in_holes before=2 after=0
FEL36 HOLES vyraketh front rest holes=18 rim_px_in_holes before=1551 after=0
FEL36 HOLES vyraketh rear rest holes=5 rim_px_in_holes before=19 after=0
FEL36 HOLES warden rear rest holes=3 rim_px_in_holes before=14 after=0
FEL36 HOLES wick_shade front rest holes=6 rim_px_in_holes before=230 after=0
FEL36 HOLES wick_shade rear rest holes=3 rim_px_in_holes before=6 after=0
FEL36 HOLES zekarion front rest holes=54 rim_px_in_holes before=2718 after=0
FEL36 HOLES zekarion rear rest holes=46 rim_px_in_holes before=2561 after=0
FEL36 BODY_INPUTS views=90 changed=0
FEL36 OUTER_RIM unchanged=623924 changed=0
FEL36 UNCHANGED units=4 changed=0
```

### Scratch drr-08 rest

```text
FEL36 HOLES vaeloryx front rest holes=16 rim_px_in_holes before=528 after=0
FEL36 HOLES vaeloryx rear rest holes=56 rim_px_in_holes before=1491 after=0
FEL36 OUTER_RIM unchanged=54339 changed=0
FEL36 UNCHANGED units=0 changed=0
```

### Base clips

```text
FEL36 CLIP acolyte death frames=122 rim_px_in_holes=0 hole_area=0..151 opening_frames=32
FEL36 CLIP acolyte dust_bolt frames=146 rim_px_in_holes=0 hole_area=0..166 opening_frames=10
FEL36 CLIP acolyte hit frames=62 rim_px_in_holes=0 hole_area=0..18 opening_frames=6
FEL36 CLIP acolyte idle frames=218 rim_px_in_holes=0 hole_area=0..4 opening_frames=0
FEL36 CLIP acolyte siphon frames=146 rim_px_in_holes=0 hole_area=0..211 opening_frames=16
FEL36 CLIP acolyte walk frames=60 rim_px_in_holes=0 hole_area=0..50 opening_frames=4
FEL36 CLIP arc_thrall death frames=182 rim_px_in_holes=0 hole_area=0..598 opening_frames=22
FEL36 CLIP arc_thrall hit frames=62 rim_px_in_holes=0 hole_area=0..8 opening_frames=3
FEL36 CLIP arc_thrall idle frames=104 rim_px_in_holes=0 hole_area=0..1 opening_frames=0
FEL36 CLIP arc_thrall jab frames=86 rim_px_in_holes=0 hole_area=0..1388 opening_frames=22
FEL36 CLIP arc_thrall move frames=62 rim_px_in_holes=0 hole_area=0..624 opening_frames=16
FEL36 CLIP arc_thrall tether frames=146 rim_px_in_holes=0 hole_area=0..1352 opening_frames=34
FEL36 CLIP ash_hound brace frames=74 rim_px_in_holes=0 hole_area=13..73 opening_frames=19
FEL36 CLIP ash_hound cast frames=74 rim_px_in_holes=0 hole_area=13..75 opening_frames=14
FEL36 CLIP ash_hound death frames=122 rim_px_in_holes=0 hole_area=13..71 opening_frames=23
FEL36 CLIP ash_hound hit frames=62 rim_px_in_holes=0 hole_area=17..73 opening_frames=3
FEL36 CLIP ash_hound idle frames=194 rim_px_in_holes=0 hole_area=17..75 opening_frames=0
FEL36 CLIP ash_hound strike frames=74 rim_px_in_holes=0 hole_area=13..75 opening_frames=22
FEL36 CLIP ash_hound walk frames=38 rim_px_in_holes=0 hole_area=12..214 opening_frames=9
FEL36 CLIP ashen_reaver challenge frames=182 rim_px_in_holes=0 hole_area=0..441 opening_frames=26
FEL36 CLIP ashen_reaver death frames=194 rim_px_in_holes=0 hole_area=1..472 opening_frames=28
FEL36 CLIP ashen_reaver fall frames=158 rim_px_in_holes=0 hole_area=1..451 opening_frames=38
FEL36 CLIP ashen_reaver hit frames=62 rim_px_in_holes=0 hole_area=0..350 opening_frames=4
FEL36 CLIP ashen_reaver idle frames=104 rim_px_in_holes=0 hole_area=0..40 opening_frames=0
FEL36 CLIP ashen_reaver move frames=42 rim_px_in_holes=0 hole_area=0..424 opening_frames=9
FEL36 CLIP ashen_reaver rake frames=122 rim_px_in_holes=0 hole_area=1..473 opening_frames=36
FEL36 CLIP ashen_reaver sweep frames=116 rim_px_in_holes=0 hole_area=1..630 opening_frames=34
FEL36 CLIP bell_tender brace frames=74 rim_px_in_holes=0 hole_area=167..645 opening_frames=25
FEL36 CLIP bell_tender cast frames=74 rim_px_in_holes=0 hole_area=167..642 opening_frames=31
FEL36 CLIP bell_tender death frames=122 rim_px_in_holes=0 hole_area=158..310 opening_frames=20
FEL36 CLIP bell_tender hit frames=62 rim_px_in_holes=0 hole_area=156..310 opening_frames=5
FEL36 CLIP bell_tender idle frames=194 rim_px_in_holes=0 hole_area=167..275 opening_frames=0
FEL36 CLIP bell_tender strike frames=74 rim_px_in_holes=0 hole_area=101..853 opening_frames=36
FEL36 CLIP bell_tender walk frames=38 rim_px_in_holes=0 hole_area=167..317 opening_frames=7
FEL36 CLIP bile_bloomer burst frames=122 rim_px_in_holes=0 hole_area=0..27 opening_frames=14
FEL36 CLIP bile_bloomer death frames=158 rim_px_in_holes=0 hole_area=0..128 opening_frames=36
FEL36 CLIP bile_bloomer hit frames=74 rim_px_in_holes=0 hole_area=0..101 opening_frames=20
FEL36 CLIP bile_bloomer idle frames=338 rim_px_in_holes=0 hole_area=0..98 opening_frames=9
FEL36 CLIP bile_bloomer move frames=110 rim_px_in_holes=0 hole_area=0..194 opening_frames=18
FEL36 CLIP bile_bloomer shell frames=122 rim_px_in_holes=0 hole_area=0..108 opening_frames=23
FEL36 CLIP bile_bloomer shot frames=98 rim_px_in_holes=0 hole_area=0..111 opening_frames=8
FEL36 CLIP briar_weaver death frames=182 rim_px_in_holes=0 hole_area=10..854 opening_frames=73
FEL36 CLIP briar_weaver hit frames=62 rim_px_in_holes=0 hole_area=6..60 opening_frames=15
FEL36 CLIP briar_weaver idle frames=104 rim_px_in_holes=0 hole_area=6..26 opening_frames=1
FEL36 CLIP briar_weaver lash frames=92 rim_px_in_holes=0 hole_area=5..736 opening_frames=36
FEL36 CLIP briar_weaver mend frames=122 rim_px_in_holes=0 hole_area=6..395 opening_frames=37
FEL36 CLIP briar_weaver move frames=52 rim_px_in_holes=0 hole_area=17..1003 opening_frames=31
FEL36 CLIP briar_weaver thornwall frames=134 rim_px_in_holes=0 hole_area=7..884 opening_frames=51
FEL36 CLIP chainbound_gaoler death frames=194 rim_px_in_holes=0 hole_area=24..279 opening_frames=20
FEL36 CLIP chainbound_gaoler guard frames=110 rim_px_in_holes=0 hole_area=33..139 opening_frames=13
FEL36 CLIP chainbound_gaoler hit frames=62 rim_px_in_holes=0 hole_area=33..692 opening_frames=3
FEL36 CLIP chainbound_gaoler idle frames=104 rim_px_in_holes=0 hole_area=33..55 opening_frames=0
FEL36 CLIP chainbound_gaoler move frames=42 rim_px_in_holes=0 hole_area=34..897 opening_frames=20
FEL36 CLIP chainbound_gaoler pin frames=98 rim_px_in_holes=0 hole_area=30..812 opening_frames=17
FEL36 CLIP chainbound_gaoler press frames=104 rim_px_in_holes=0 hole_area=33..858 opening_frames=24
FEL36 CLIP chainbound_gaoler reel frames=134 rim_px_in_holes=0 hole_area=33..817 opening_frames=46
FEL36 CLIP cinder_droplet attack frames=74 rim_px_in_holes=0 hole_area=16..81 opening_frames=10
FEL36 CLIP cinder_droplet death frames=122 rim_px_in_holes=0 hole_area=11..59 opening_frames=19
FEL36 CLIP cinder_droplet hit frames=62 rim_px_in_holes=0 hole_area=10..80 opening_frames=7
FEL36 CLIP cinder_droplet idle frames=182 rim_px_in_holes=0 hole_area=16..44 opening_frames=2
FEL36 CLIP cinder_droplet retreat frames=74 rim_px_in_holes=0 hole_area=6..123 opening_frames=50
FEL36 CLIP cinder_droplet walk frames=36 rim_px_in_holes=0 hole_area=5..101 opening_frames=14
FEL36 CLIP cinder_ooze attack frames=86 rim_px_in_holes=0 hole_area=0..157 opening_frames=26
FEL36 CLIP cinder_ooze bloom frames=98 rim_px_in_holes=0 hole_area=0..117 opening_frames=25
FEL36 CLIP cinder_ooze death frames=122 rim_px_in_holes=0 hole_area=0..127 opening_frames=29
FEL36 CLIP cinder_ooze hit frames=62 rim_px_in_holes=0 hole_area=0..121 opening_frames=14
FEL36 CLIP cinder_ooze idle frames=218 rim_px_in_holes=0 hole_area=0..74 opening_frames=0
FEL36 CLIP cinder_ooze walk frames=48 rim_px_in_holes=0 hole_area=2..307 opening_frames=37
FEL36 CLIP craghide brace frames=74 rim_px_in_holes=0 hole_area=0..17 opening_frames=14
FEL36 CLIP craghide cast frames=74 rim_px_in_holes=0 hole_area=0..19 opening_frames=12
FEL36 CLIP craghide challenge frames=182 rim_px_in_holes=0 hole_area=0..212 opening_frames=21
FEL36 CLIP craghide death frames=122 rim_px_in_holes=0 hole_area=0..8 opening_frames=9
FEL36 CLIP craghide hit frames=62 rim_px_in_holes=0 hole_area=0..8 opening_frames=1
FEL36 CLIP craghide idle frames=194 rim_px_in_holes=0 hole_area=0..7 opening_frames=0
FEL36 CLIP craghide strike frames=74 rim_px_in_holes=0 hole_area=0..13 opening_frames=16
FEL36 CLIP craghide walk frames=42 rim_px_in_holes=0 hole_area=0..219 opening_frames=11
FEL36 CLIP ember_hoarder bite frames=74 rim_px_in_holes=0 hole_area=27..343 opening_frames=9
FEL36 CLIP ember_hoarder death frames=110 rim_px_in_holes=0 hole_area=0..1187 opening_frames=15
FEL36 CLIP ember_hoarder hit frames=62 rim_px_in_holes=0 hole_area=95..299 opening_frames=3
FEL36 CLIP ember_hoarder idle frames=134 rim_px_in_holes=0 hole_area=95..333 opening_frames=0
FEL36 CLIP ember_hoarder kindle frames=110 rim_px_in_holes=0 hole_area=90..345 opening_frames=1
FEL36 CLIP ember_hoarder move frames=86 rim_px_in_holes=0 hole_area=0..388 opening_frames=33
FEL36 CLIP ember_tick bite frames=74 rim_px_in_holes=0 hole_area=27..343 opening_frames=9
FEL36 CLIP ember_tick death frames=110 rim_px_in_holes=0 hole_area=0..1187 opening_frames=15
FEL36 CLIP ember_tick hit frames=62 rim_px_in_holes=0 hole_area=95..299 opening_frames=3
FEL36 CLIP ember_tick idle frames=134 rim_px_in_holes=0 hole_area=95..333 opening_frames=0
FEL36 CLIP ember_tick kindle frames=110 rim_px_in_holes=0 hole_area=90..345 opening_frames=1
FEL36 CLIP ember_tick move frames=86 rim_px_in_holes=0 hole_area=0..388 opening_frames=33
FEL36 CLIP frostglass_lancer cast frames=116 rim_px_in_holes=0 hole_area=11..643 opening_frames=31
FEL36 CLIP frostglass_lancer death frames=194 rim_px_in_holes=0 hole_area=0..776 opening_frames=68
FEL36 CLIP frostglass_lancer guard frames=110 rim_px_in_holes=0 hole_area=422..750 opening_frames=8
FEL36 CLIP frostglass_lancer hit frames=62 rim_px_in_holes=0 hole_area=382..748 opening_frames=6
FEL36 CLIP frostglass_lancer idle frames=104 rim_px_in_holes=0 hole_area=422..753 opening_frames=1
FEL36 CLIP frostglass_lancer jab frames=74 rim_px_in_holes=0 hole_area=0..731 opening_frames=21
FEL36 CLIP frostglass_lancer lunge frames=134 rim_px_in_holes=0 hole_area=3..703 opening_frames=39
FEL36 CLIP frostglass_lancer move frames=42 rim_px_in_holes=0 hole_area=404..866 opening_frames=10
FEL36 CLIP frostglass_lancer pin frames=146 rim_px_in_holes=0 hole_area=0..731 opening_frames=24
FEL36 CLIP gale_herald call_the_wind frames=146 rim_px_in_holes=0 hole_area=0..385 opening_frames=30
FEL36 CLIP gale_herald death frames=182 rim_px_in_holes=0 hole_area=1..358 opening_frames=45
FEL36 CLIP gale_herald gust_bolt frames=98 rim_px_in_holes=0 hole_area=6..159 opening_frames=12
FEL36 CLIP gale_herald hit frames=62 rim_px_in_holes=0 hole_area=8..382 opening_frames=4
FEL36 CLIP gale_herald idle frames=104 rim_px_in_holes=0 hole_area=0..201 opening_frames=1
FEL36 CLIP gale_herald move frames=62 rim_px_in_holes=0 hole_area=0..451 opening_frames=16
FEL36 CLIP gale_herald still_air frames=110 rim_px_in_holes=0 hole_area=6..163 opening_frames=27
FEL36 CLIP gallows_roc brace frames=74 rim_px_in_holes=0 hole_area=4..174 opening_frames=51
FEL36 CLIP gallows_roc cast frames=74 rim_px_in_holes=0 hole_area=6..1365 opening_frames=54
FEL36 CLIP gallows_roc challenge frames=182 rim_px_in_holes=0 hole_area=8..1929 opening_frames=88
FEL36 CLIP gallows_roc death frames=122 rim_px_in_holes=0 hole_area=9..1018 opening_frames=49
FEL36 CLIP gallows_roc hit frames=62 rim_px_in_holes=0 hole_area=8..27 opening_frames=24
FEL36 CLIP gallows_roc idle frames=194 rim_px_in_holes=0 hole_area=9..15 opening_frames=2
FEL36 CLIP gallows_roc strike frames=74 rim_px_in_holes=0 hole_area=4..364 opening_frames=51
FEL36 CLIP gallows_roc walk frames=42 rim_px_in_holes=0 hole_area=8..733 opening_frames=25
FEL36 CLIP glacial_mirror death frames=182 rim_px_in_holes=0 hole_area=0..1121 opening_frames=26
FEL36 CLIP glacial_mirror guard frames=110 rim_px_in_holes=0 hole_area=0..1299 opening_frames=22
FEL36 CLIP glacial_mirror hit frames=62 rim_px_in_holes=0 hole_area=0..1215 opening_frames=4
FEL36 CLIP glacial_mirror idle frames=104 rim_px_in_holes=0 hole_area=0..15 opening_frames=1
FEL36 CLIP glacial_mirror move frames=62 rim_px_in_holes=0 hole_area=0..108 opening_frames=17
FEL36 CLIP glacial_mirror refraction frames=134 rim_px_in_holes=0 hole_area=0..27 opening_frames=21
FEL36 CLIP gloam_stalker ambush frames=86 rim_px_in_holes=0 hole_area=12..236 opening_frames=11
FEL36 CLIP gloam_stalker death frames=170 rim_px_in_holes=0 hole_area=1..460 opening_frames=36
FEL36 CLIP gloam_stalker fade frames=98 rim_px_in_holes=0 hole_area=8..1821 opening_frames=10
FEL36 CLIP gloam_stalker hit frames=62 rim_px_in_holes=0 hole_area=21..234 opening_frames=1
FEL36 CLIP gloam_stalker idle frames=104 rim_px_in_holes=0 hole_area=22..232 opening_frames=0
FEL36 CLIP gloam_stalker move frames=62 rim_px_in_holes=0 hole_area=2..232 opening_frames=12
FEL36 CLIP gloam_stalker slash frames=98 rim_px_in_holes=0 hole_area=12..235 opening_frames=9
FEL36 CLIP grave_surgeon attack frames=86 rim_px_in_holes=0 hole_area=3..228 opening_frames=35
FEL36 CLIP grave_surgeon death frames=122 rim_px_in_holes=0 hole_area=2..401 opening_frames=42
FEL36 CLIP grave_surgeon hit frames=62 rim_px_in_holes=0 hole_area=2..238 opening_frames=13
FEL36 CLIP grave_surgeon idle frames=218 rim_px_in_holes=0 hole_area=56..204 opening_frames=0
FEL36 CLIP grave_surgeon treat frames=86 rim_px_in_holes=0 hole_area=56..220 opening_frames=3
FEL36 CLIP grave_surgeon walk frames=56 rim_px_in_holes=0 hole_area=9..311 opening_frames=26
FEL36 CLIP grave_surgeon ward frames=86 rim_px_in_holes=0 hole_area=56..232 opening_frames=7
FEL36 CLIP gust_shrike death frames=122 rim_px_in_holes=0 hole_area=0..116 opening_frames=28
FEL36 CLIP gust_shrike dive frames=122 rim_px_in_holes=0 hole_area=0..29 opening_frames=9
FEL36 CLIP gust_shrike hit frames=122 rim_px_in_holes=0 hole_area=0..27 opening_frames=17
FEL36 CLIP gust_shrike hover frames=122 rim_px_in_holes=0 hole_area=0..33 opening_frames=10
FEL36 CLIP gust_shrike idle frames=290 rim_px_in_holes=0 hole_area=0..30 opening_frames=29
FEL36 CLIP gust_shrike move frames=122 rim_px_in_holes=0 hole_area=0..40 opening_frames=37
FEL36 CLIP gust_shrike talon_rake frames=122 rim_px_in_holes=0 hole_area=0..43 opening_frames=9
FEL36 CLIP harrier attack frames=80 rim_px_in_holes=0 hole_area=0..279 opening_frames=15
FEL36 CLIP harrier cast frames=80 rim_px_in_holes=0 hole_area=0..255 opening_frames=22
FEL36 CLIP harrier death frames=122 rim_px_in_holes=0 hole_area=0..660 opening_frames=24
FEL36 CLIP harrier hit frames=62 rim_px_in_holes=0 hole_area=0..289 opening_frames=12
FEL36 CLIP harrier idle frames=176 rim_px_in_holes=0 hole_area=0..248 opening_frames=0
FEL36 CLIP harrier retreat frames=80 rim_px_in_holes=0 hole_area=208..808 opening_frames=29
FEL36 CLIP harrier walk frames=48 rim_px_in_holes=0 hole_area=0..573 opening_frames=22
FEL36 CLIP hoarfrost_seer bolt frames=104 rim_px_in_holes=0 hole_area=116..802 opening_frames=22
FEL36 CLIP hoarfrost_seer death frames=206 rim_px_in_holes=0 hole_area=3..813 opening_frames=30
FEL36 CLIP hoarfrost_seer hit frames=62 rim_px_in_holes=0 hole_area=248..750 opening_frames=5
FEL36 CLIP hoarfrost_seer idle frames=104 rim_px_in_holes=0 hole_area=347..633 opening_frames=0
FEL36 CLIP hoarfrost_seer land frames=98 rim_px_in_holes=0 hole_area=340..756 opening_frames=8
FEL36 CLIP hoarfrost_seer mark frames=158 rim_px_in_holes=0 hole_area=113..778 opening_frames=20
FEL36 CLIP hoarfrost_seer move frames=42 rim_px_in_holes=0 hole_area=23..930 opening_frames=13
FEL36 CLIP hoarfrost_seer ward frames=110 rim_px_in_holes=0 hole_area=21..899 opening_frames=17
FEL36 CLIP hollow_mimic block frames=98 rim_px_in_holes=0 hole_area=5..481 opening_frames=16
FEL36 CLIP hollow_mimic bolt frames=98 rim_px_in_holes=0 hole_area=2..556 opening_frames=27
FEL36 CLIP hollow_mimic death frames=170 rim_px_in_holes=0 hole_area=7..482 opening_frames=41
FEL36 CLIP hollow_mimic hit frames=62 rim_px_in_holes=0 hole_area=346..499 opening_frames=6
FEL36 CLIP hollow_mimic idle frames=104 rim_px_in_holes=0 hole_area=365..476 opening_frames=1
FEL36 CLIP hollow_mimic mirror frames=110 rim_px_in_holes=0 hole_area=3..586 opening_frames=33
FEL36 CLIP hollow_mimic move frames=98 rim_px_in_holes=0 hole_area=3..567 opening_frames=38
FEL36 CLIP iskaldra death frames=122 rim_px_in_holes=0 hole_area=33..2885 opening_frames=46
FEL36 CLIP iskaldra hit frames=62 rim_px_in_holes=0 hole_area=62..2919 opening_frames=20
FEL36 CLIP iskaldra idle frames=242 rim_px_in_holes=0 hole_area=929..1339 opening_frames=0
FEL36 CLIP iskaldra lance frames=122 rim_px_in_holes=0 hole_area=898..1449 opening_frames=44
FEL36 CLIP iskaldra mantle frames=122 rim_px_in_holes=0 hole_area=900..1397 opening_frames=23
FEL36 CLIP iskaldra roar frames=122 rim_px_in_holes=0 hole_area=61..1484 opening_frames=51
FEL36 CLIP iskaldra storm frames=122 rim_px_in_holes=0 hole_area=513..2564 opening_frames=61
FEL36 CLIP iskaldra talon frames=122 rim_px_in_holes=0 hole_area=875..3907 opening_frames=51
FEL36 CLIP iskaldra walk frames=74 rim_px_in_holes=0 hole_area=37..3671 opening_frames=44
FEL36 CLIP last_lamplighter challenge frames=182 rim_px_in_holes=0 hole_area=2..391 opening_frames=33
FEL36 CLIP last_lamplighter death frames=194 rim_px_in_holes=0 hole_area=11..473 opening_frames=30
FEL36 CLIP last_lamplighter hit frames=62 rim_px_in_holes=0 hole_area=265..738 opening_frames=9
FEL36 CLIP last_lamplighter idle frames=104 rim_px_in_holes=0 hole_area=235..367 opening_frames=0
FEL36 CLIP last_lamplighter last_procession frames=134 rim_px_in_holes=0 hole_area=8..397 opening_frames=31
FEL36 CLIP last_lamplighter mourning_hook frames=110 rim_px_in_holes=0 hole_area=183..441 opening_frames=31
FEL36 CLIP last_lamplighter move frames=42 rim_px_in_holes=0 hole_area=216..534 opening_frames=11
FEL36 CLIP last_lamplighter snuff frames=110 rim_px_in_holes=0 hole_area=58..395 opening_frames=29
FEL36 CLIP noctyrax breath frames=122 rim_px_in_holes=0 hole_area=801..3788 opening_frames=63
FEL36 CLIP noctyrax claw frames=122 rim_px_in_holes=0 hole_area=497..4680 opening_frames=65
FEL36 CLIP noctyrax coil frames=122 rim_px_in_holes=0 hole_area=792..5264 opening_frames=64
FEL36 CLIP noctyrax death frames=122 rim_px_in_holes=0 hole_area=1470..4065 opening_frames=64
FEL36 CLIP noctyrax eclipse frames=122 rim_px_in_holes=0 hole_area=775..4496 opening_frames=68
FEL36 CLIP noctyrax hit frames=62 rim_px_in_holes=0 hole_area=794..4971 opening_frames=40
FEL36 CLIP noctyrax idle frames=290 rim_px_in_holes=0 hole_area=1480..3293 opening_frames=5
FEL36 CLIP noctyrax roar frames=122 rim_px_in_holes=0 hole_area=770..4441 opening_frames=78
FEL36 CLIP noctyrax walk frames=84 rim_px_in_holes=0 hole_area=1466..7156 opening_frames=46
FEL36 CLIP player attack frames=162 rim_px_in_holes=0 hole_area=2..80 opening_frames=71
FEL36 CLIP player attack_heavy frames=90 rim_px_in_holes=0 hole_area=1..98 opening_frames=50
FEL36 CLIP player attack_lash frames=60 rim_px_in_holes=0 hole_area=0..99 opening_frames=31
FEL36 CLIP player attack_stab frames=50 rim_px_in_holes=0 hole_area=2..61 opening_frames=27
FEL36 CLIP player attack_thrust frames=70 rim_px_in_holes=0 hole_area=0..177 opening_frames=39
FEL36 CLIP player block frames=52 rim_px_in_holes=0 hole_area=2..70 opening_frames=34
FEL36 CLIP player block_shield frames=52 rim_px_in_holes=0 hole_area=2..58 opening_frames=13
FEL36 CLIP player cast frames=114 rim_px_in_holes=0 hole_area=2..23 opening_frames=6
FEL36 CLIP player death frames=84 rim_px_in_holes=0 hole_area=2..258 opening_frames=47
FEL36 CLIP player hit frames=52 rim_px_in_holes=0 hole_area=2..106 opening_frames=21
FEL36 CLIP player idle frames=104 rim_px_in_holes=0 hole_area=2..29 opening_frames=1
FEL36 CLIP player shoot frames=74 rim_px_in_holes=0 hole_area=2..255 opening_frames=27
FEL36 CLIP player shoot_bow frames=74 rim_px_in_holes=0 hole_area=2..35 opening_frames=36
FEL36 CLIP player shoot_repeater frames=74 rim_px_in_holes=0 hole_area=2..35 opening_frames=36
FEL36 CLIP player walk frames=82 rim_px_in_holes=0 hole_area=2..262 opening_frames=45
FEL36 CLIP rime_spitter brace frames=74 rim_px_in_holes=0 hole_area=0..21 opening_frames=4
FEL36 CLIP rime_spitter cast frames=74 rim_px_in_holes=0 hole_area=0..12 opening_frames=4
FEL36 CLIP rime_spitter death frames=122 rim_px_in_holes=0 hole_area=0..71 opening_frames=5
FEL36 CLIP rime_spitter hit frames=62 rim_px_in_holes=0 hole_area=0..2 opening_frames=0
FEL36 CLIP rime_spitter idle frames=194 rim_px_in_holes=0 hole_area=0..2 opening_frames=0
FEL36 CLIP rime_spitter strike frames=74 rim_px_in_holes=0 hole_area=0..9 opening_frames=6
FEL36 CLIP rime_spitter walk frames=38 rim_px_in_holes=0 hole_area=0..116 opening_frames=6
FEL36 CLIP rime_whelp brace frames=74 rim_px_in_holes=0 hole_area=1..61 opening_frames=2
FEL36 CLIP rime_whelp cast frames=74 rim_px_in_holes=0 hole_area=1..62 opening_frames=1
FEL36 CLIP rime_whelp death frames=122 rim_px_in_holes=0 hole_area=1..385 opening_frames=4
FEL36 CLIP rime_whelp hit frames=62 rim_px_in_holes=0 hole_area=1..53 opening_frames=0
FEL36 CLIP rime_whelp idle frames=194 rim_px_in_holes=0 hole_area=1..58 opening_frames=0
FEL36 CLIP rime_whelp strike frames=74 rim_px_in_holes=0 hole_area=1..552 opening_frames=10
FEL36 CLIP rime_whelp walk frames=38 rim_px_in_holes=0 hole_area=1..1028 opening_frames=8
FEL36 CLIP rimejaw brace frames=74 rim_px_in_holes=0 hole_area=168..874 opening_frames=8
FEL36 CLIP rimejaw cast frames=74 rim_px_in_holes=0 hole_area=168..852 opening_frames=10
FEL36 CLIP rimejaw challenge frames=182 rim_px_in_holes=0 hole_area=171..4353 opening_frames=62
FEL36 CLIP rimejaw death frames=122 rim_px_in_holes=0 hole_area=155..720 opening_frames=13
FEL36 CLIP rimejaw hit frames=62 rim_px_in_holes=0 hole_area=179..724 opening_frames=3
FEL36 CLIP rimejaw idle frames=194 rim_px_in_holes=0 hole_area=186..754 opening_frames=0
FEL36 CLIP rimejaw strike frames=74 rim_px_in_holes=0 hole_area=162..1407 opening_frames=14
FEL36 CLIP rimejaw walk frames=42 rim_px_in_holes=0 hole_area=181..2033 opening_frames=11
FEL36 CLIP roc_fledgling brace frames=74 rim_px_in_holes=0 hole_area=6..18 opening_frames=30
FEL36 CLIP roc_fledgling cast frames=74 rim_px_in_holes=0 hole_area=7..319 opening_frames=38
FEL36 CLIP roc_fledgling death frames=122 rim_px_in_holes=0 hole_area=5..140 opening_frames=29
FEL36 CLIP roc_fledgling hit frames=62 rim_px_in_holes=0 hole_area=5..17 opening_frames=11
FEL36 CLIP roc_fledgling idle frames=194 rim_px_in_holes=0 hole_area=7..13 opening_frames=0
FEL36 CLIP roc_fledgling strike frames=74 rim_px_in_holes=0 hole_area=4..24 opening_frames=35
FEL36 CLIP roc_fledgling walk frames=36 rim_px_in_holes=0 hole_area=8..333 opening_frames=18
FEL36 CLIP slag_mortar brace frames=110 rim_px_in_holes=0 hole_area=0..1086 opening_frames=25
FEL36 CLIP slag_mortar death frames=182 rim_px_in_holes=0 hole_area=0..596 opening_frames=22
FEL36 CLIP slag_mortar hit frames=62 rim_px_in_holes=0 hole_area=0..400 opening_frames=7
FEL36 CLIP slag_mortar idle frames=104 rim_px_in_holes=0 hole_area=0..244 opening_frames=0
FEL36 CLIP slag_mortar land frames=74 rim_px_in_holes=0 hole_area=0..374 opening_frames=2
FEL36 CLIP slag_mortar lob frames=146 rim_px_in_holes=0 hole_area=0..558 opening_frames=39
FEL36 CLIP slag_mortar move frames=42 rim_px_in_holes=0 hole_area=3..624 opening_frames=17
FEL36 CLIP slag_mortar scatter frames=98 rim_px_in_holes=0 hole_area=0..525 opening_frames=13
FEL36 CLIP stoneback_mite brace frames=74 rim_px_in_holes=0 hole_area=0..5 opening_frames=1
FEL36 CLIP stoneback_mite cast frames=74 rim_px_in_holes=0 hole_area=0..5 opening_frames=2
FEL36 CLIP stoneback_mite death frames=122 rim_px_in_holes=0 hole_area=0..6 opening_frames=4
FEL36 CLIP stoneback_mite hit frames=62 rim_px_in_holes=0 hole_area=0..4 opening_frames=2
FEL36 CLIP stoneback_mite idle frames=194 rim_px_in_holes=0 hole_area=0..5 opening_frames=0
FEL36 CLIP stoneback_mite strike frames=74 rim_px_in_holes=0 hole_area=0..5 opening_frames=3
FEL36 CLIP stoneback_mite walk frames=36 rim_px_in_holes=0 hole_area=0..212 opening_frames=9
FEL36 CLIP storm_cantor broken_rhythm frames=116 rim_px_in_holes=0 hole_area=33..1414 opening_frames=59
FEL36 CLIP storm_cantor call_the_spark frames=122 rim_px_in_holes=0 hole_area=74..1427 opening_frames=15
FEL36 CLIP storm_cantor challenge frames=182 rim_px_in_holes=0 hole_area=38..1468 opening_frames=73
FEL36 CLIP storm_cantor death frames=218 rim_px_in_holes=0 hole_area=167..1852 opening_frames=123
FEL36 CLIP storm_cantor hit frames=62 rim_px_in_holes=0 hole_area=87..1473 opening_frames=15
FEL36 CLIP storm_cantor idle frames=104 rim_px_in_holes=0 hole_area=33..1412 opening_frames=1
FEL36 CLIP storm_cantor lay_the_choir frames=122 rim_px_in_holes=0 hole_area=64..1637 opening_frames=44
FEL36 CLIP storm_cantor move frames=52 rim_px_in_holes=0 hole_area=100..1574 opening_frames=39
FEL36 CLIP storm_cantor peal frames=146 rim_px_in_holes=0 hole_area=43..1499 opening_frames=50
FEL36 CLIP tharokh brace frames=128 rim_px_in_holes=0 hole_area=622..2388 opening_frames=15
FEL36 CLIP tharokh breath frames=128 rim_px_in_holes=0 hole_area=623..2445 opening_frames=40
FEL36 CLIP tharokh claw frames=128 rim_px_in_holes=0 hole_area=622..3595 opening_frames=36
FEL36 CLIP tharokh death frames=122 rim_px_in_holes=0 hole_area=623..2238 opening_frames=41
FEL36 CLIP tharokh faultline frames=128 rim_px_in_holes=0 hole_area=622..3475 opening_frames=20
FEL36 CLIP tharokh hit frames=62 rim_px_in_holes=0 hole_area=622..3627 opening_frames=19
FEL36 CLIP tharokh idle frames=290 rim_px_in_holes=0 hole_area=624..2198 opening_frames=20
FEL36 CLIP tharokh roar frames=128 rim_px_in_holes=0 hole_area=626..3049 opening_frames=72
FEL36 CLIP tharokh walk frames=82 rim_px_in_holes=0 hole_area=898..3917 opening_frames=65
FEL36 CLIP vaeloryx death frames=122 rim_px_in_holes=0 hole_area=907..3603 opening_frames=55
FEL36 CLIP vaeloryx dive frames=98 rim_px_in_holes=0 hole_area=352..5172 opening_frames=73
FEL36 CLIP vaeloryx gale frames=122 rim_px_in_holes=0 hole_area=339..3215 opening_frames=78
FEL36 CLIP vaeloryx guard frames=60 rim_px_in_holes=0 hole_area=883..3602 opening_frames=25
FEL36 CLIP vaeloryx hit frames=62 rim_px_in_holes=0 hole_area=939..2718 opening_frames=34
FEL36 CLIP vaeloryx idle frames=242 rim_px_in_holes=0 hole_area=957..2746 opening_frames=23
FEL36 CLIP vaeloryx pull frames=122 rim_px_in_holes=0 hole_area=356..3585 opening_frames=81
FEL36 CLIP vaeloryx roar frames=122 rim_px_in_holes=0 hole_area=358..3427 opening_frames=55
FEL36 CLIP vaeloryx walk frames=86 rim_px_in_holes=0 hole_area=296..4002 opening_frames=73
FEL36 CLIP veilbound_acolyte attack frames=74 rim_px_in_holes=0 hole_area=0..49 opening_frames=4
FEL36 CLIP veilbound_acolyte cast frames=110 rim_px_in_holes=0 hole_area=0..40 opening_frames=12
FEL36 CLIP veilbound_acolyte death frames=122 rim_px_in_holes=0 hole_area=0..65 opening_frames=29
FEL36 CLIP veilbound_acolyte hit frames=62 rim_px_in_holes=0 hole_area=0..6 opening_frames=4
FEL36 CLIP veilbound_acolyte idle frames=218 rim_px_in_holes=0 hole_area=0..4 opening_frames=1
FEL36 CLIP veilbound_acolyte walk frames=60 rim_px_in_holes=0 hole_area=0..57 opening_frames=9
FEL36 CLIP vyraketh cinderfall frames=122 rim_px_in_holes=0 hole_area=10..1424 opening_frames=47
FEL36 CLIP vyraketh crownfire frames=116 rim_px_in_holes=0 hole_area=10..1793 opening_frames=43
FEL36 CLIP vyraketh death frames=122 rim_px_in_holes=0 hole_area=10..5329 opening_frames=37
FEL36 CLIP vyraketh hit frames=62 rim_px_in_holes=0 hole_area=10..1439 opening_frames=31
FEL36 CLIP vyraketh idle frames=242 rim_px_in_holes=0 hole_area=10..1115 opening_frames=1
FEL36 CLIP vyraketh kindle frames=84 rim_px_in_holes=0 hole_area=10..1470 opening_frames=41
FEL36 CLIP vyraketh maw frames=104 rim_px_in_holes=0 hole_area=10..1509 opening_frames=41
FEL36 CLIP vyraketh roar frames=122 rim_px_in_holes=0 hole_area=10..2347 opening_frames=71
FEL36 CLIP vyraketh walk frames=90 rim_px_in_holes=0 hole_area=83..5026 opening_frames=54
FEL36 CLIP warden attack frames=110 rim_px_in_holes=0 hole_area=0..374 opening_frames=54
FEL36 CLIP warden death frames=122 rim_px_in_holes=0 hole_area=0..187 opening_frames=30
FEL36 CLIP warden hit frames=62 rim_px_in_holes=0 hole_area=0..232 opening_frames=13
FEL36 CLIP warden idle frames=194 rim_px_in_holes=0 hole_area=0..68 opening_frames=0
FEL36 CLIP warden walk frames=78 rim_px_in_holes=0 hole_area=1..272 opening_frames=48
FEL36 CLIP wick_shade brace frames=74 rim_px_in_holes=0 hole_area=19..772 opening_frames=13
FEL36 CLIP wick_shade cast frames=74 rim_px_in_holes=0 hole_area=16..1126 opening_frames=27
FEL36 CLIP wick_shade death frames=122 rim_px_in_holes=0 hole_area=7..832 opening_frames=33
FEL36 CLIP wick_shade hit frames=62 rim_px_in_holes=0 hole_area=9..780 opening_frames=6
FEL36 CLIP wick_shade idle frames=194 rim_px_in_holes=0 hole_area=19..774 opening_frames=2
FEL36 CLIP wick_shade strike frames=74 rim_px_in_holes=0 hole_area=19..1177 opening_frames=38
FEL36 CLIP wick_shade walk frames=38 rim_px_in_holes=0 hole_area=5..1358 opening_frames=20
FEL36 CLIP zekarion breath frames=110 rim_px_in_holes=0 hole_area=1431..2857 opening_frames=64
FEL36 CLIP zekarion call frames=110 rim_px_in_holes=0 hole_area=888..2581 opening_frames=62
FEL36 CLIP zekarion charge frames=110 rim_px_in_holes=0 hole_area=806..2513 opening_frames=54
FEL36 CLIP zekarion claw frames=110 rim_px_in_holes=0 hole_area=772..4055 opening_frames=63
FEL36 CLIP zekarion death frames=122 rim_px_in_holes=0 hole_area=1431..3290 opening_frames=72
FEL36 CLIP zekarion hit frames=62 rim_px_in_holes=0 hole_area=812..1791 opening_frames=36
FEL36 CLIP zekarion idle frames=218 rim_px_in_holes=0 hole_area=1431..1548 opening_frames=2
FEL36 CLIP zekarion roar frames=110 rim_px_in_holes=0 hole_area=1431..2219 opening_frames=68
FEL36 CLIP zekarion walk frames=94 rim_px_in_holes=0 hole_area=681..4628 opening_frames=82
```

### Scratch drr-08 clips

```text
FEL36 CLIP vaeloryx death frames=122 rim_px_in_holes=0 hole_area=331..2355 opening_frames=32
FEL36 CLIP vaeloryx dive frames=98 rim_px_in_holes=0 hole_area=331..1737 opening_frames=59
FEL36 CLIP vaeloryx gale frames=122 rim_px_in_holes=0 hole_area=273..2081 opening_frames=57
FEL36 CLIP vaeloryx guard frames=60 rim_px_in_holes=0 hole_area=331..1235 opening_frames=17
FEL36 CLIP vaeloryx hit frames=62 rim_px_in_holes=0 hole_area=331..997 opening_frames=30
FEL36 CLIP vaeloryx idle frames=242 rim_px_in_holes=0 hole_area=331..1021 opening_frames=19
FEL36 CLIP vaeloryx pull frames=122 rim_px_in_holes=0 hole_area=217..2081 opening_frames=71
FEL36 CLIP vaeloryx roar frames=122 rim_px_in_holes=0 hole_area=331..986 opening_frames=35
FEL36 CLIP vaeloryx walk frames=86 rim_px_in_holes=0 hole_area=296..2315 opening_frames=61
```
