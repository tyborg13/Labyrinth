# fel-66 round 2 · Tooltip proof and collapse into Rubble

## Tooltip root cause

The round-one capture combined an OS mouse warp with synthetic motion in a container-backed SubViewport. The diagnostic run reproduced two different pointer positions. The board's GUI input picked `(5, 6)` with the injected motion, while the viewport's live mouse lookup returned `(0, 0)`. At that live position the board returned empty tooltip text and the viewport had zero embedded popups. Round one's headless check passed because it called the resolver at its calculated tile centre and skipped the popup check. The saved release log also shows `FEL66 BASELINE NOTE: Crag Outcrop tooltip unavailable.` before `FEL66 NATIVE: PASS`.

The standalone viewport now gets one mouse route through the existing `tools/txt43/native_hover.gd` proof helper. Godot uses the injected coordinate as the mouse position in a standalone viewport. The same diagnostic then picked `(5, 6)`, found no unit there and opened one embedded popup with the exact Outcrop title and Health. The production board's tooltip resolver, unit priority, and hit regions were left alone. The branch proof requires the board to own the actual hover, and it waits for the embedded popup with the matching title. That requirement now runs headlessly too. [Godot 4.6.1 viewport mouse-position implementation](https://github.com/godotengine/godot/blob/4.6.1-stable/scene/main/viewport.cpp#L1339-L1352) · [SubViewport section-root implementation](https://github.com/godotengine/godot/blob/4.6.1-stable/scene/main/viewport.cpp#L5113-L5119)

## Collapse

The Outcrop uses `1 - clamp(progress / 0.4, 0, 1)²` for painted height. The shared source-row crop stays pinned to the art baseline, and the existing alpha geometry follows the crop. At 0.4 the paint, mask, and shadow are gone. The existing Rubble renderer uses the destruction state's Rubble from progress zero. The old visibility gate and its direct, retained, and feedback-path arguments were removed.

Changed files are `scripts/combat_board_view.gd`, `tools/fel66/capture.gd`, `tools/fel66/focused.gd`, and this report. The acceptance tests also exercise the existing `tools/fel02/focused.gd`. There are no remaining design placeholders. The proof uses the round-one staging. Popup polling and its two-second guard come from the existing shared proof helper.

## Verification

| Check | Observed result |
| --- | --- |
| Filled alpha atlas and collapse regressions | `FEL66 OUTCOME FEEDBACK: PASS checks=51 failures=0` and `FEL66 FOCUSED: PASS checks=125 failures=0` |
| Existing fel02 regression | `FEL02 FOCUSED PASS checks=137 failures=0` |
| Outcrop art identity | `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)` |
| Density registry | `CHECK-OK` |
| Branch and release `6bc680615` headless stills | `FEL66 RUBBLE tile=(5, 6) destruction_progress=0 visible=true`, `FEL66 TOOLTIP owner=board tile=(5, 6) unit=false embedded=true title=Crag Outcrop`, and `FEL66 FIXTURE: PASS` |
| Branch headless stills with `LABYRINTH_GROUND_FX=off` | `FEL66 RUBBLE tile=(5, 6) destruction_progress=0 visible=true`, `FEL66 TOOLTIP owner=board tile=(5, 6) unit=false embedded=true title=Crag Outcrop`, and `FEL66 FIXTURE: PASS` |
| Branch and release headless 30 fps clips | `FEL66 CLIP rise fps=30 preroll=15 action=11 postroll=15 total=41`, `FEL66 CLIP sink fps=30 preroll=15 action=34 postroll=15 total=64`, and `FEL66 FIXTURE: PASS` |

Parser checks through the task runner emitted `GDSCRIPT CHECK-OK` for `scripts/combat_board_view.gd`, `tools/fel66/focused.gd`, and `tools/fel66/capture.gd`. Headless stills exercised the actual popup and Rubble presentation but saved no PNGs. Native renderer confirmation remains pending.

## Proof for the design owner

Use a release worktree at `6bc680615` and run with 1920×1080 capture and 100% UI scale.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-66
release=/Users/borgerding/workspace/Labyrinth.worktrees/release
proof=/private/tmp/labyrinth_codex/fel-66/r2-native
probe="$PWD/tools/fel66/capture.gd"
wrapper="$PWD/tools/fel66/clip_godot.sh"
(cd "$release" && python3 tools/cel_look.py build --if-stale)
python3 tools/cel_look.py build --if-stale

LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --project "$release" --task-id fel-66 --no-headless --display-driver macos --audio-driver Dummy --proof-contract tools/fel66/proof_contract.json --result-manifest "$proof/release-stills.json" "$probe" -- --baseline --output="$proof/release"
LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --project . --task-id fel-66 --no-headless --display-driver macos --audio-driver Dummy --min-images 12 --proof-contract tools/fel66/proof_contract.json --result-manifest "$proof/branch-stills.json" "$probe" -- --output="$proof/branch"

LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --project "$release" --task-id fel-66 --no-headless --display-driver macos --audio-driver Dummy --godot "$wrapper" --timeout 120 --expect-size 1920x1080 --min-images 62 --result-manifest "$proof/release-clip.json" "$probe" -- --baseline --clip --output="$proof/release"
LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --project . --task-id fel-66 --no-headless --display-driver macos --audio-driver Dummy --godot "$wrapper" --timeout 120 --expect-size 1920x1080 --min-images 62 --result-manifest "$proof/branch-clip.json" "$probe" -- --clip --output="$proof/branch"
```

The branch stills require `branch/tooltip.png`. Clips write `{release,branch}/clip/rise_NNNN.png` and `{release,branch}/clip/sink_NNNN.png` below `/private/tmp/labyrinth_codex/fel-66/r2-native/`.
