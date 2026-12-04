# qa-167 implementation and proof

Base `46126250f` on `codex/qa-167`. Medium risk. Native inspection covers Character Back, turn-order defeat and Pass Fire, and Noctyrax reflected front rest. The design owner handles inspection and publication.

## Root causes recorded on the base

1. **Character Back.** `scripts/character_menu_inspection_dismissal.gd:10` clears the pinned panel but carries no dismissal intent into the focus path. The controller handoff queues focus recovery, and `scripts/run_scene.gd:33097` opens an inspection on the recovered `CharacterWeaponSocket`. The pinned dismissal landed in `b869a05f9`, which also specifies Back closing the pin without opening another inspection. The automatic loadout tooltip path predates that pass (`c9831669b`, with handoff restoration in `ae430f1ca`).
2. **Turn order.** The unmodified base fails under concurrent startup/load, then passes both scenarios at low load. The failed Pass Fire trace has one board-active sample (frame 84 at 2331 ms) and a 651 ms gap before frame 85, when both visuals are gone. The failed defeat trace skips from no rail effect at frame 48, 702 ms, to rail start with the board gone at frame 49, 2325 ms. The probe requires multiple progressing samples with the board still active. `run_scene.gd:12266` uses the 0.16 s delay and 0.56 s rail duration from `78f008338`. The delayed-overlap behavior dates to `c0be026f6`. The probe's two-scenario witness is `b27dbd44c`. The low-load trace proves the overlap still exists on this base. No subsequent commit has been identified that breaks the approved timing in these scenarios.
3. **Vaeloryx.** `scripts/dragon_presentation.gd:31–33` classifies the post-turn `wind_push` beat using the previous attack's intent ID for attribution. `f5c83e03f` introduced this intent-based classifier after the cutout probe in `c7c434b70`. The resulting fake Gale/Pull animation makes the push clock look like a second attack while Health still shows the correctly resolved prior hit. The attack samples themselves change Health on contact (Hollow Gale 100 → 94 between progress 0.50 and 0.53 around 0.52). A second Razor Dive can legitimately start at 89 Health. The observer's texture ID is stable, and its `hit` clip is a reaction to actual Gust collision, which now resolves after Vaeloryx's turn and can push other units (`33ef92288`, `666eb44fe`). `tests/vaeloryx_cutout_gameplay_probe.gd:247,258` predates those rules and requires idle/rest even during that collision and 100 Health before each attack. Suppressing actual collision feedback or resetting displayed Health would change approved behavior.
4. **Noctyrax.** `scripts/combat_board_view.gd:12691` falls through to unreflected front bounds for Noctyrax. `568e35252` removed mirrored clearance from the release candidate after a version displaced the text above the creature and put the brazier marker on its back. The subsequent hud-05 paint-clear rule uses the reflected stable rest and existing contour candidates (`62bd62bde`, `0ec268bec`). The contour search also drops the owner's art rectangle as an external obstacle at line 12358. Base reflected lines cover 1,665 painted texel centres, against zero for the unreflected fixture. The approved Night Coil position is beside the dragon on the floor (`noctyrax-size-rig`).
5. **Item tokens.** `scripts/card_face_spec.gd:222` requires a word even for a registered icon, a constraint from `7e8ec5a1c`. `keyword-cuts-icons` approval (`cb00adb41`, released in `7ac199445`) added six Item faces with icon-only terms. Validate those authored tokens while keeping the registered-icon and number requirements.

## Outcomes and changed files

| Item | Implementation and evidence |
| --- | --- |
| 1 | `scripts/character_menu_inspection_dismissal.gd` records controller dismissal. `scripts/run_scene.gd` still recovers focus and highlights the socket. The inspection stays dismissed through the recovery, with automatic inspection available again on navigation, device handoff, or a new Character visit. The whole probe passed, including the click, repeat click and Escape paths. |
| 2 | Production timing was left as authored. Both baseline and modified worktree pass the whole probe at low load. The loaded baseline did not supply enough process frames to evaluate overlap. |
| 3 | `scripts/dragon_presentation.gd` keeps attribution on Gust and excludes its `wind_push` from Vaeloryx attack presentation. The gameplay manifest sampled 111 false attack poses on Gust in the base run and zero after the fix. Actual Dive, Gale and Pull still appear, and the direct-attack Health changes match their contact and resolver damage. The full original probe still fails on the stale assertions documented below. |
| 4 | `scripts/combat_board_view.gd` feeds Noctyrax's registered, reflected painted bounds to the existing contour search as an obstacle for the reflected front. The solver found an owned left placement without a vertical move. The three line rectangles changed from x=770.4973/740.4973/633.4973 to x=698.4973/668.4973/561.4973, at the same y=425.9406/467.9406/514.9406. The paint count is zero. Both `release` and `branch` counts in the modified run use the new shared collision check. The unmodified run records the untouched baseline. |
| 5 | `scripts/card_face_spec.gd` accepts an explicitly blank word on a registered term icon. A missing word field, an unknown term icon and an invalid or missing number remain validation errors. The six authored tokens and card faces are unchanged. |
| 6 | Report only. No production change. |
| 7 | Report only. No production change. |

Proof files are `character_back_capture.gd` and its `.uid` (item 1), `character_back_proof.json` (item 1), `turn_order_proof.json` (item 2), `focused.gd` and its `.uid` (items 3 and 5), `windowed.sh` (items 1, 2 and 4), and this report (all seven).

## Report-only findings

**6. Hooked Sweep.** The exact FEL72 command reproduces the same missing Fire on both trees. The instrumented witness uses the same fixture and trace with per-tile logging. It records the following contact-relative samples.

| Samples | Submitted hero tile | AoE progress | Fire at (5, 6) | Other five Fire tiles |
| --- | --- | --- | --- | --- |
| 0–6 | (5, 6) | 0.380 | 0.0 | 1.0 |
| 7–8 | (5, 6) | 0.401 | 0.0 | 1.0 |
| 9 | (5, 6) | 0.421 | 0.0 | 1.0 |
| 10 | (5, 6) | 0.442 | 1.0 | 1.0 |
| 11 | (5, 6) | 0.463 | 1.0 | 1.0 |

`_event_frame` in `forced_displacement_playback.gd` stages the new surface at mover rest. `_snapshot` withholds it until that frame. This is the fel-78 staging in `3f82bbc28` and `fe94b7e96`, merged in `0c73224bb` under `forced-moves-slide`. Fel-72 r3's `e2d821293` and approval `136ef17e0` (`impact-ground`) keep the hit's own resolved ground visible continuously on contact. The owner has both receipts for the staging decision.

**7. Event focus audit.** The 0.75 threshold is a probe-only check on the product of the reward content fit and the placed tooltip fit. It measures preview-group shrinkage. Ptf-13 explicitly listed it as a visual target and recorded 20 misses in the implementation report before approval. Ptf-11 r3 `a309ecc5a` expanded previews to all costs and gains. Ptf-13 `478fa3d29` stacked transform pairs and introduced `MIN_GROUP_SCALE` in the audit. The owner approved those layouts as `event-parts-all` in `4886a6372`, released in `81af17a39`. Runtime fits the preview to the available area. The baseline and branch each measure 21 below 0.75, zero semantic failures out of 128 choices, and `tempest_choir/join` as the smallest group at 0.485067. The Ash Confessional width target still reads 941 px against the 940 px cap in the same audit.

## Headless receipts

Logs are in `.godot/qa-167/before/` and `.godot/qa-167/after/`. The original scripts ran through `python3 tools/godot_task_runner.py --task-id qa-167 --stream -- godot --headless --path .` with the following tails and exit codes. The event audit used runner `--timeout 900`, and HUD05 used `--fixed-fps 60` before `--script`.

| Probe arguments | Base | Worktree |
| --- | --- | --- |
| `--script tests/character_review_fixes_probe.gd` | `ERROR: Controller Back dismisses inspection before Character` (1) | `CHARACTER REVIEW FIXES: PASS` (0) |
| `--script tests/turn_order_animation_probe.gd` | Loaded `TURN ORDER ANIMATION PROBE RESULT: FAIL` (1). Low-load `TURN ORDER ANIMATION PROBE RESULT: PASS` (0), 58 defeat and 41 Pass Fire advancing frames. | `TURN ORDER ANIMATION PROBE RESULT: PASS` (0), 23 defeat and 26 Pass Fire advancing frames. |
| `--script tests/vaeloryx_cutout_gameplay_probe.gd -- --logic-only` | `VAELORYX GAMEPLAY PROBE: FAIL` (1), 42 manifest errors under startup contention. | `VAELORYX GAMEPLAY PROBE: FAIL` (1), 26 manifest errors. |
| `--fixed-fps 60 --script tools/hud05/capture.gd -- --measure` | `HUD05 OVERLAP type=noctyrax view=front reflection=r painted_texel_centres_under_intent release=1665 branch=1665 FAIL` (1), 11 other rows pass. | `HUD05 OVERLAP type=noctyrax view=front reflection=r painted_texel_centres_under_intent release=0 branch=0 PASS` (0), all 12 rows pass. |
| `--script tools/pla03/face_fit_check.gd` | `FACE FIT CHECKS: 22978 checks, 6 failures`, `TEST RESULT: FAIL` (1) | `FACE FIT CHECKS: 22972 checks, 0 failures`, `TEST RESULT: PASS` (0) |
| `--script tools/fel72/check.gd` | `FEL72 FAIL ashen_reaver/hooked_sweep tiles=6 frames=186 missing=8 first_missing=0`, `FEL72 CHECK RESULT: FAIL failures=1 baseline=false` (1) | `FEL72 FAIL ashen_reaver/hooked_sweep tiles=6 frames=185 missing=12 first_missing=0`, `FEL72 CHECK RESULT: FAIL failures=1 baseline=false` (1) |
| `--script tools/ptf11/focus_audit.gd` | `PTF13 GROUP SCALE minimum=0.75 below=21` (1) | `PTF13 GROUP SCALE minimum=0.75 below=21` (1), `PTF11 TOTAL choices=128 row_mismatches=0 input_mismatches=0 name_only=0 zero_plates=0 failures=0`. |

Additional checks

- `--script tools/qa167/focused.gd` printed `QA167 FOCUSED: 11 checks, 0 failures`.
- `--script tools/qa167/character_back_capture.gd` printed `QA167 CHARACTER BACK controller=true character_open=true tooltip_open=false focus=CharacterWeaponSocket` and `CHARACTER REVIEW FIXES: PASS`. This run includes the final device-handoff reset.
- `--script tests/vaeloryx_feedback_asset_probe.gd -- --logic-only` printed `VAELORYX FEEDBACK ASSET PROBE: FAIL (headless rest alpha, v03 and shipped rests)`. Its comparison still requires the historical v03 rest silhouettes. The rear pose changed in the owner-approved drr-27 merge `2d126617e`. The cutout author and cutout asset probes require renderer readback and have no logic-only mode.
- `python3 tests/test_ui_identity_lint.py` printed `Ran 25 tests in 4.849s` and `OK`.
- `python3 tests/test_rules_text_lint.py` printed `Ran 5 tests in 5.682s`, `OK` and `PASS: Rules text lint (13 existing hits)`.
- `python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir .godot/qa-167/after/python-default` selected the default group only. `SELECTED MODULES: 25 of 61`, `Ran 202 tests in 32.375s`, `OK`. The sandbox denied an optional timing-cache write under the shared Git metadata. The suite returned 0 and wrote its receipts under the requested output directory.
- `sh -n tools/qa167/windowed.sh`, both JSON contract parses, and `git diff --check` passed.

The gameplay and turn-order logs print their isolated user-directory paths. The gameplay manifests are `probes/vaeloryx_gameplay_v3/manifest.json`. The turn traces are `probes/turn_order_defeat.jsonl` and `probes/turn_order_pass_fire.jsonl`. No headless PNGs were produced.

## Proof for the design owner

From the qa-167 worktree, pass a prepared checkout of `46126250f` to the native runner script.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-167 && sh tools/qa167/windowed.sh /path/to/prepared/base-46126250f
```

The script contains the exact visual runner commands and the Noctyrax fixture generation command for both trees. Run them in a macOS window-server session at 1920×1080 and 100% UI scale. The expected baseline Character assertion failure occurs after it saves `07_controller_back.png`. The script continues to the remaining captures and retains a failing exit status for any failing command.

| Surface | Capture paths |
| --- | --- |
| Character | Isolated user directory printed by the runner, `probes/character_review_fixes/07_controller_back.png` on each tree. |
| Turn Order | Isolated user directory, `probes/turn_order_motion_v6_08_enemy_overlapping_dissolve.png` and `probes/turn_order_motion_v6_14_fire_overlapping_dissolve.png`, plus each first and settled beat required by the contract. |
| Noctyrax | `.godot/qa-167/windowed/noctyrax-release-front-reflected.png` and `.godot/qa-167/windowed/noctyrax-branch-front-reflected.png`. |

Fixtures and visual runner manifests go under `.godot/qa-167/windowed/`.

## TODO_DESIGN placeholders

None. The existing contour candidate cleared Noctyrax's paint.

## Chosen defaults

- The proof script uses a 120-second renderer watchdog and writes its reports to `.godot/qa-167/windowed/`. It reuses hud-05's 7262026 seed, depth-24 fixture and the original probe scales.
- The Character proof uses the hud-05 contract's middle-frame region and luma thresholds. The turn-order contract requires the six existing board-first, overlap and board-settled files.
- The focused negative validation fixture names an unregistered key `qa167_missing_icon`. The scratch Hooked Sweep trace records the first 12 contact-relative samples.

## Open issues

- The unchanged Vaeloryx gameplay probe has stale per-attack assumptions about the observer and Health. On the modified worktree, Dive northeast records 100 → 93 on first contact and 91 → 84 on second contact after a real 2-Health Gust collision. Hollow Gale wall stop misses on the AoE and applies 2 Health on the subsequent Gust collision. The original probe also still reports the legacy Eye of the Storm Guard expectation, death-release assertion, Controller Cancel and protagonist rest-facing assertion. Those are outside this unit. The asset probe needs a separately approved baseline revision.
- Turn-order native timing and both UI captures still need the design owner's renderer. The headless failure under contention remains a sampling limitation.
- Hooked Sweep needs a decision between the two existing approvals. The focus scale target is an open visual issue carried forward by the approved layout.
