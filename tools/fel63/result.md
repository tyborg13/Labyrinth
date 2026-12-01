# fel-63 · Noctyrax brazier x-ray

## Files changed

- `scripts/board_occlusion_alpha.gd` clips exact coverage work to intersecting sample rows and columns.
- `scripts/board_occlusion_sources.gd` registers marked brazier props as x-ray targets at their existing painter positions and returns their standing textures and draw rectangles.
- `scripts/board_occlusion_silhouettes.gd` uses the unit rim and checker path for those targets. The retained rim receives the new colour at board submission.
- `scripts/combat_board_view.gd` exposes the existing marker state without running plate layout.
- `tools/fel63/probe.gd` and its UID stage the depth-24 encounter, measure coverage, exercise state transitions and capture the walk.
- `tools/fel63/windowed.sh` and `windowed_proof.json` generate paired release and branch captures and validate the stills and clip endpoints.
- `tools/fel63/result.md` records the acceptance checks and capture commands.

## Acceptance

1. The marked prop uses the existing unit coverage path and actual tile depth slot. The unit shader, 0.30/0.22 hysteresis, 0.15 s fade, 0.85 rim alpha and 0.75 fill alpha are shared, including supplied opacity and focus reveal. The depth-24 witness has one active brazier and one uncovered brazier.
2. The plate and rim use the same marker colour from the accepted combat snapshot, including the unlit override.
3. The silhouette uses the production prop rectangle and texture. The brazier's procedural flame is painted separately from the standing texture.
4. At 1920×1080, the tether ends at `(1020.737, 410.0153)`. The closest nontransparent texel contains that point, for a separation of **0.000 px**.
5. The headless comparison checks ordered, visible x-ray draw inputs against release on the staged walk frames where both braziers are below the activation threshold and their fades have reached zero. The windowed recipe supplies the real-renderer stills and clip.
6. The brazier uses the existing mask cache and sync. The lit and dark prop paths share the same standing texture and occupancy mask. The walk benchmark times the existing occlusion sync during matching movement samples.

## Headless proof

Release source was `10f7b126b051416ad790c8eab7e5e3cf36`. The Noctyrax encounter is at depth 24 with seed `159224`. The fixture was verified by `tools/inspection_fixture.py`. The evidence stage moves the hero to `(3, 3)`, with Noctyrax at `(4, 3)`, rear-facing and mirrored.

Release

```text
FEL63 COVER brazier=(3, 2) coverage=n/a on=false color=n/a target=false
FEL63 COVER brazier=(5, 6) coverage=n/a on=false color=n/a target=false
FEL63 TETHER end_to_silhouette_px=0.000
FEL63 STAGE hero=(3, 3) boss=(4, 3) pose={ "art": "noctyrax_cutout_v01", "facing": "rear", "mirrored": true, "clip": "idle", "phase": 0.41319444444444, "active": true, "travel_per_cycle": 0.0, "rig_count": 2, "texture_id": -9223371202272157468 } brazier=(3, 2) endpoint=(1020.737, 410.0153)
FEL63 RELEASE frames=62 sync_usec_median=1961 baseline=/private/tmp/labyrinth_codex/fel63-release/baseline.json
```

Branch

```text
FEL63 COVER brazier=(3, 2) coverage=0.961084 on=true color=#ffb096 target=true
FEL63 COVER brazier=(5, 6) coverage=0.000000 on=false color=#ffe4a0 target=true
FEL63 TETHER end_to_silhouette_px=0.000
FEL63 STAGE hero=(3, 3) boss=(4, 3) pose={ "art": "noctyrax_cutout_v01", "facing": "rear", "mirrored": true, "clip": "idle", "phase": 0.41319444444444, "active": true, "travel_per_cycle": 0.0, "rig_count": 2, "texture_id": -9223371202272157468 } brazier=(3, 2) endpoint=(1020.737, 410.0153)
FEL63 INK rim_alpha=0.85 fill_alpha=0.75 front_bodies=2 unit_shader=true prop_texture=true PASS
FEL63 WALK frames=150 fade_in=true fade_out=true fade_step_matches=true
FEL63 UNCOVERED frames=56 diff=0 PASS
FEL63 COST sync_usec_median=2390 release=1961
FEL63 STATE lit->threatened->unlit colors=#ffe4a0,#ffb096,#bbb4cd same_frame_as_plate=true PASS
FEL63 MASK reuse_across_states=true PASS
```

Logs and proof data are in `/private/tmp/labyrinth_codex/` under `fel63-release.log`, `fel63-branch.log`, `fel63-fixture-159224.json`, and `fel63-release/baseline.json`. Headless Godot used the dummy renderer to compare retained draw inputs. The director approved the native captures in `/private/tmp/labyrinth_codex/fel63-windowed`.

## Focused checks

| Command or check | Observed result |
|---|---|
| `tools/fel02/focused.gd` via the task runner | `FEL02 FOCUSED PASS checks=137 failures=0` |
| `FEL13_MODE=focused ... --script tools/fel13/session.gd` via the task runner | `FEL13 FOCUSED PASS checks=50 failures=0` |
| `python3 tests/test_ui_identity_lint.py` | `Ran 25 tests in 4.304s` · `OK` |
| `python3 tools/run_python_suite.py --shards 4 --changed-since 10f7b126b --output-dir /private/tmp/labyrinth_codex/fel63-python-default` | `SELECTED MODULES: 23 of 59` · `Ran 196 tests in 26.945s` · `OK` |
| Rules text lint within the Python default group | `PASS: Rules text lint (16 existing hits)` |
| Shell syntax, proof contract JSON and whitespace checks | `sh -n`, `python3 -m json.tool` and `git diff --check` passed with no output. |

The checked-out revision has no tracked `tests/*occlusion*` paths. The existing fel-02 and fel-13 headless checks exercise the retained rim, checker, prop and refuge paths. Focused logs are `/private/tmp/labyrinth_codex/fel63-fel02.log` and `/private/tmp/labyrinth_codex/fel63-fel13.log`. Python receipts are in `/private/tmp/labyrinth_codex/fel63-python-default/`.

## Proof for the design owner

Run the paired capture from the task worktree. The release worktree must be at the shipped revision. Each output folder gets `evidence.png`, `uncovered.png`, `noctyrax-walk.mp4`, `visual.json` and `fixture.json`. The capture uses 1920×1080, 100% UI scale and the cel look.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-63 && sh tools/fel63/windowed.sh /Users/borgerding/workspace/Labyrinth.worktrees/release "/private/tmp/labyrinth_codex/fel63-windowed-$(date +%s)"
```

The standalone fixture command used for headless proof is below.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-63 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id fel-63 --run-id fel-63-proof-159224 --manifest /private/tmp/labyrinth_codex/fel63-fixture-159224.json --scenario dragon --dragon-id noctyrax --dragon-depth 24 --dragon-case encounter --seed 159224
```

## Chosen defaults

- The probe allows 600 frames for startup and 12 frames to settle. The native runner is allowed 180 seconds for startup, 150 screenshots and shutdown.
- The proof walk moves between Noctyrax origins `(6, 3)` and `(2, 3)`. The capture runs for 5 s at 30 fps with 18 stationary frames at each end and an 18-frame preroll. Each moving sample advances the existing fade by 1/30 s. The timing median excludes the holds.
- The still contract samples the central `[384, 216, 1152, 648]` region with minimum luminance range 24 and standard deviation 4, matching the HUD-05 proof. The walk endpoints are checked for resolution.

## Open issues

- `TODO_DESIGN` placeholders: none.
- Release and branch log `ERROR: Missing icon texture: light` from the existing brazier plate icon lookup.
- The Python suite passed and could not write its optional timing cache under the read-only Git metadata.
- The director will rerun native real-time pairs for round 1.

## Round 1 · Coverage cost and shared colour

- `scripts/board_occlusion_alpha.gd` projects intersecting blocker rows and columns onto the exact target sample grid. Packed row unions preserve one count per covered opaque sample, and the denominator remains the original opaque-point count.
- `scripts/combat_board_view.gd` and `scripts/board_occlusion_sources.gd` use the existing accepted combat snapshot and one marker colour for both the plate painter and the rim.
- The walk and idle gate still uses the approved rest silhouette. The director accepted the prior native uncovered comparison.

Parity compares every cached and direct coverage call against reviewed revision `d75dc32db`, including the Noctyrax walk and the review's 12-sample isolated Coil control. One additional proof-only sample places a Fire trap and dropped Embers at `(3, 2)` to exercise both ground target paths. Each trace records the serialized float bytes in call order.

```text
FEL63R1 PARITY calls=1603 mismatches=0 PASS
FEL63R1 PARITY CASES {'walk': 1460, 'coil': 119, 'ground-subjects': 24}
FEL63R1 PARITY TARGETS {'refuge': 290, 'unit': 875, 'brazier': 418, 'danger': 12, 'loot': 4, 'trap': 4}
```

The three timing pairs used seed `159224`, cel look, 113 moving samples per take and release `10f7b126b`. Pair order was release–branch, branch–release, release–branch. The sync medians come from the pass with section timing off. A separate pass times both brazier coverage queries. Release has no brazier coverage queries.

```text
FEL63R1 COST pair=1 order=RB frames=113 section_timing=false release_sync_usec=1938 branch_sync_usec=1644 release_brazier_usec_per_frame=0.00 branch_brazier_usec_per_frame=46.36
FEL63R1 COST pair=2 order=BR frames=113 section_timing=false release_sync_usec=2051 branch_sync_usec=1644 release_brazier_usec_per_frame=0.00 branch_brazier_usec_per_frame=46.20
FEL63R1 COST pair=3 order=RB frames=113 section_timing=false release_sync_usec=2033 branch_sync_usec=1720 release_brazier_usec_per_frame=0.00 branch_brazier_usec_per_frame=47.25
```

Brazier coverage averaged **46.20–47.25 µs per moving frame**, below the 50 µs target in every pair. Branch median sync was **1,644–1,720 µs**, below the release spread of **1,938–2,051 µs**. When the opaque rectangles miss, the code confirms the sampled cells cannot contribute and leaves that moving body out of the coverage cache key.

Raw receipts are under `/private/tmp/labyrinth_codex/fel63-r1/`. The `before.jsonl` and `after.jsonl` files contain the complete parity traces. The final six timing logs are `1-release.log` through `3-branch.log`.

### Round 1 state and replay receipts

The trusted in-place witness removes the pending snuff flag, then submits a presentation-only move that forces an occlusion rebuild. It reads the colour from the actual retained plate painter. Both colours hold their submitted peach until a validated submission switches both to lit gold.

```text
FEL63R1 STATE DETAIL first=["#ffb096", "#ffb096"] held=["#ffb096", "#ffb096"] validated=["#ffe4a0", "#ffe4a0"] rebuilt=true
FEL63R1 STATE trusted_inplace plate==rim PASS
FEL63 COVER brazier=(3, 2) coverage=0.961084 on=true color=#ffb096 target=true
FEL63 COVER brazier=(5, 6) coverage=0.000000 on=false color=#ffe4a0 target=true
FEL63 TETHER end_to_silhouette_px=0.000
FEL63 STAGE hero=(3, 3) boss=(4, 3) pose={ "art": "noctyrax_cutout_v01", "facing": "rear", "mirrored": true, "clip": "idle", "phase": 0.41319444444444, "active": true, "travel_per_cycle": 0.0, "rig_count": 2, "texture_id": -9223371202272157468 } brazier=(3, 2) endpoint=(1020.737, 410.0153)
FEL63 INK rim_alpha=0.85 fill_alpha=0.75 front_bodies=2 unit_shader=true prop_texture=true PASS
FEL63 WALK frames=150 fade_in=true fade_out=true fade_step_matches=true
FEL63 UNCOVERED frames=56 diff=0 PASS
FEL63 COST sync_usec_median=1702 release=1961
FEL63 STATE lit->threatened->unlit colors=#ffe4a0,#ffb096,#bbb4cd same_frame_as_plate=true PASS
FEL63 MASK reuse_across_states=true PASS
```

### Round 1 focused receipts

```text
FEL02 FOCUSED PASS checks=137 failures=0
FEL13 FOCUSED PASS checks=50 failures=0
FEL63R1 EDGE cases=400 mismatches=0 PASS
UI identity lint
Ran 25 tests in 4.561s
OK

Python default group
SELECTED MODULES: 23 of 59
Ran 196 tests in 36.336s
OK
```

The temporary edge check compared 400 combinations of mirrored masks, multiple blockers and widths on both sides of the 64-bit row boundary using seed `159224`. The round adds no permanent test. The headless commands completed successfully. The existing light-icon diagnostic and the Python runner's optional timing-cache write warning appeared again. Native real-time timing remains with the director.
