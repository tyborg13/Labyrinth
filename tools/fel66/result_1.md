# fel-66 round 1 · Destruction and Craghide proof

## Results

1. Outcrop destruction samples the existing clipped paint at `1 - progress`. Its ground shadow stays at full size until completion. The Outcrop keeps its occlusion reveal tint throughout the sink. The destruction fade used by other terrain is bypassed. The last source row persists for positive heights below one raster row. Paint and mask both reach zero at `progress = 1.0`, when Rubble appears.
2. The fel02 regression records the actual half-raised Outcrop quad, reconstructs its texture crop from the UVs, and compares the crop and footprint to the occlusion atlas. The Dragon Spire still has the original facet assertion.
3. The Craghide stills use separate rest, x-ray, hero reveal, and tooltip poses. The probe verifies Geode's legal target and the clear front neighbours. A missing native tooltip emits a note on the release arm and fails the branch arm. Clip mode runs the production Geode surface and terrain-destruction animations on a fixed 30 fps presentation clock and saves every 1920×1080 frame, including 15 rest frames before and after each animation.

The round-zero fade placeholder is resolved. The director's accepted art, density, cel look, and performance results carry forward.

## Changed files

- `scripts/combat_board_view.gd` and `scripts/board_occlusion_sources.gd` share the full-duration sink region.
- `tools/fel02/focused.gd` and `tools/fel66/focused.gd` cover the drawn alpha, late sink, full shadow and completion.
- `tools/fel66/capture.gd`, `clip_godot.sh` and `proof_contract.json` provide the new proof.
- `tools/fel66/result.md` links this superseding record.

## Verification

| Check | Observed result |
| --- | --- |
| `tools/fel66/focused.gd` | `FEL66 OUTCOME FEEDBACK: PASS checks=51 failures=0` and `FEL66 FOCUSED: PASS checks=123 failures=0` |
| `tools/fel02/focused.gd` | `FEL02 FOCUSED PASS checks=137 failures=0` |
| `tools/art_identity_gate.py check --id crag_outcrop_low` | `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)` |
| `tools/process_board_density.py --check` | `CHECK-OK` |
| Headless branch still fixture | `FEL66 XRAY key=enemy_1 active=true outcrop_checker=true coverage=0.521`, `FEL66 REVEAL raw_alpha=0.300 floor=0.58`, and `FEL66 FIXTURE: PASS` |
| Headless release-mode still fixture | `FEL66 XRAY key=enemy_1 active=true outcrop_checker=true coverage=0.500`, `FEL66 REVEAL raw_alpha=0.300 floor=0.58`, and `FEL66 FIXTURE: PASS` |
| Headless branch and release-mode clips | Both reported `FEL66 CLIP rise fps=30 preroll=15 action=11 postroll=15 total=41`, `FEL66 CLIP sink fps=30 preroll=15 action=34 postroll=15 total=64`, and `FEL66 FIXTURE: PASS` |

Each touched GDScript exited 0 with `GDSCRIPT CHECK-OK` through the task runner. The files were `combat_board_view.gd`, `board_occlusion_sources.gd`, `tools/fel02/focused.gd`, `tools/fel66/focused.gd`, and `tools/fel66/capture.gd`. The release worktree had advanced to `6bc680615` by the headless runs. Its clip exited 0 and emitted a resource-in-use message at teardown. The pinned `2d126617e` native commands are below. The headless checks exercised timing and presentation state and wrote no PNGs.

## Chosen defaults

The production Craghide fixture uses seed 7262026. The probe printed these tiles on both arms.

| Pose or object | Tile |
| --- | --- |
| Geode rise, sink, and tooltip | (5, 6) |
| Hero at rest, beside Geode | (4, 6) |
| Craghide at rest | (3, 3) |
| Stoneback Mite moved off the Geode tile | (3, 2) |
| Second standing Outcrop | (6, 5) |
| Authored pillar | (5, 5) |
| Clear front tiles | (6, 7), (6, 6), (5, 7) |
| Craghide for x-ray and hero for reveal, in separate poses | (4, 5) |

The pointer parks at viewport pixel `(8, 8)` outside the board tiles. The capture-only action guard allows up to five seconds of production animation per clip. The still and clip runs retain the 1920×1080 viewport at 100% UI scale.

## Proof for the design owner

Run the following from the fel-66 worktree. Set `release` to a worktree pinned at `2d126617e`. The setup below creates one if needed.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-66
release=/private/tmp/labyrinth_codex/fel-66/release-2d126617e
proof="$PWD/output/fel66/r1-native"
probe="$PWD/tools/fel66/capture.gd"
wrapper="$PWD/tools/fel66/clip_godot.sh"
mkdir -p /private/tmp/labyrinth_codex/fel-66
if [ ! -d "$release" ]; then git worktree add --detach "$release" 2d126617e; fi
(cd "$release" && python3 tools/cel_look.py build --if-stale)
python3 tools/cel_look.py build --if-stale

LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --project "$release" --task-id fel-66 --no-headless --display-driver macos --audio-driver Dummy --proof-contract tools/fel66/proof_contract.json --result-manifest "$proof/release-stills.json" "$probe" -- --baseline --output="$proof/release"
LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --project . --task-id fel-66 --no-headless --display-driver macos --audio-driver Dummy --min-images 12 --proof-contract tools/fel66/proof_contract.json --result-manifest "$proof/branch-stills.json" "$probe" -- --output="$proof/branch"

LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --project "$release" --task-id fel-66 --no-headless --display-driver macos --audio-driver Dummy --godot "$wrapper" --timeout 120 --expect-size 1920x1080 --min-images 62 --result-manifest "$proof/release-clip.json" "$probe" -- --baseline --clip --output="$proof/release"
LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --project . --task-id fel-66 --no-headless --display-driver macos --audio-driver Dummy --godot "$wrapper" --timeout 120 --expect-size 1920x1080 --min-images 62 --result-manifest "$proof/branch-clip.json" "$probe" -- --clip --output="$proof/branch"
```

Still PNGs go to `output/fel66/r1-native/{release,branch}/`. Clip PNGs go to each arm's `clip/rise_NNNN.png` and `clip/sink_NNNN.png`, with zero-based frame numbering for each sequence. Native images and the native tooltip popup remain pending.
