# fel-18 hand feel census

## Method

The matrix is four fel-01 checkpoints × four starting hand sizes. Each combination runs sweep, select and aim, drag, and untargeted plays. Sizes 5 and 10 also run turn edges. Size 7 also runs Steam Deck controller input. Each play or cancel subcase reloads a fresh copy through production Continue and checks the saved fight witness before injecting input.

The checkpoints currently contain four cards in fights 02, 07 and 12, and six in fight 05. The inspection tool's existing `--hand` override runs against a staged copy of each checkpoint. Cards are taken from the checkpoint's hand, draw or discard pile and displaced cards go to the bottom of draw. The relative order of the remaining draw and discard cards is preserved. `hand.json` and the generated census list the exact cards and sizes. [Plan](plan.gd) · [Fixture staging](fixture_hand.gd)

The sweep follows the projected resting centers along a piecewise line, with one pass in each direction at each combination of speed and height. The aim case holds each of three legal, viewport-addressable tiles for 30 frames. Drag releases and cancels start from the same checkpoint. The self play uses Patch Up, and the tile-area play uses Whirlwind Slash's self-centered adjacent pattern. Fight 05 uses a legal free move before playing the area card. All gameplay events go through `SubViewport.push_input`. [Gestures](gestures.gd)

The native runner uses a fixed 60 Hz MovieWriter clock for time-based combat animation and pairs pre-draw geometry with the 1920×1080 SubViewport image after the same draw at 100% UI scale with `LABYRINTH_CEL_LOOK=all`. The frame trace includes the card transform, screen rect and quadrilateral, direct and effective alpha, canvas layer, effective z and sibling order, hand lock, and live, flight or drag source. Consecutive records match the same node and card first, then hand and proxy handoffs by card ID and closest position. Hidden-face measurements use transformed face bounds. Title occlusion uses the rendered label's fitted text bounds and the union of foreground HUD panel bounds. Keyword and tooltip pop-ups are excluded. Drift is measured from the latest input, lock change, close-gap slide start or newly visible flight. Latency is counted from the injection to the first visible response. The first frame drawn after injection is frame zero. [Sampler](observe.gd) · [Measurements](measure.py)

The generated census includes every threshold hit, median and maximum latency, turn-edge counts, and a ranking by peak size in threshold units multiplied by hit count. Finding strips contain six contiguous samples in the same subcase at 2× nearest-neighbor scale, cropped to the involved cards. Each case has one 60 fps MP4. Per-frame PNGs and the scratch MovieWriter recording are removed after the batch's evidence is verified. Frame traces, proof PNGs, strips, videos, and runner manifests remain in `tools/fel18/captures/native.*/`. [Report builder](report.py) · [Visual proof contract](proof_contract.json)

## Proof for the design owner

Run the native capture on macOS with window-server access:

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-18 && tools/fel18/native.sh
```

Run the headless dry run with:

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-18 && tools/fel18/native.sh --dry-run
```

The dry run planned 76 cases and sampled the five interactions for fight 02 with seven cards. It used a dummy renderer to exercise the sampler and reporting path. Renderer findings await the native run. [Runner log](captures/dry.KCB7LW/runner.log) · [Headless findings and latency](captures/dry.KCB7LW/results.json)

```text
FEL18 CASE 02/7 sweep frames=1352 events=73 issues=0
FEL18 CASE 02/7 select-aim frames=461 events=6 issues=0
FEL18 CASE 02/7 drag frames=583 events=16 issues=0
FEL18 CASE 02/7 untargeted frames=638 events=6 issues=0
FEL18 CASE 02/7 controller frames=431 events=10 issues=1
FEL18 DRY PASS cases=76
FEL18 REPORT PASS fight=02 hand=7 interactions=5 findings=420
FEL18 DETECTOR/MEDIA SMOKE PASS thresholds=11 video=60fps strip=6
FEL18 CENSUS SMOKE PASS cases=76
FEL18 LATENCY/STRIP SMOKE PASS aligned handoff and 6 contiguous 2x crops
PASS: Rules text lint (16 existing hits)
CEL_STATUS current
```

The supplemental headless batches returned `FEL18 CASE 05/5 turn-edges frames=1076 events=5 issues=0` and `FEL18 CASE 12/10 turn-edges frames=2206 events=5 issues=1`. Fight 05 advanced and drew two cards. Fight 12 advanced and retained its ten-card hand. Both sampled the enemy lock. The fight 07 greyed witness completed with `FEL18 CASE 07/7 sweep frames=1581 events=67 issues=0`. [05/5 turn trace](captures/turn-proof.05-5/turn-edges/trace.json) · [12/10 turn trace](captures/turn-proof.12-10/turn-edges/trace.json) · [07/7 sweep trace](captures/headless.07-7/sweep/trace.json)

The four supplemental report checks produced:

```text
FEL18 REPORT PASS fight=02 hand=3 interactions=4 findings=163
FEL18 REPORT PASS fight=05 hand=5 interactions=5 findings=284
FEL18 REPORT PASS fight=07 hand=7 interactions=5 findings=428
FEL18 REPORT PASS fight=12 hand=10 interactions=5 findings=467
```

[02/3 report](captures/headless.02-3/results.json) · [05/5 report](captures/turn-proof.05-5/results.json) · [07/7 report](captures/headless.07-7/results.json) · [12/10 report](captures/turn-proof.12-10/results.json)

The Godot runner exited successfully after the macOS CA-certificate diagnostic. Native windows, renderer strips and the final census await the owner's run.

## Chosen defaults

- The primary dry sample is fight 02 at size 7. Deck prefixes prioritize a one-step ranged attack, a self card and an area card. Fight 02 uses two Pass actions before its separate seven-card greyed witness. Fight 07 walks to tile `(2, 3)` in its separate greyed-card witness.
- Evidence starts with three frames of context. The probe waits 48 frames after scene setup and after the last input, with a 360-frame Continue budget and a 3,600-frame action budget. The renderer runner allows 900 seconds per fight and size. Strips use 8 px of crop padding and shift at subcase boundaries to retain six frames.
- The sweep starts and ends 20 px beyond the outer card bounds where the viewport permits. Pointer attack pre-hover is 12 frames. Drag crosses the threshold with an 18 px move, then takes 12 samples to the board.
- The fallback controller stream sends five explicit repeats on the production stick cadence rounded to frames, after a pure hold witness. The lift detector uses a 0.002 scale tolerance for the geometry read.

## Open issues

- The production hand carries through Pass. The turn case records the enemy lock and next-turn draw where available, plus a separate play into discard before Pass. Forced ten-card hands are above the production cap of seven, so the ten-card case records a locked hand with zero draw.
- A held D-pad press moved focus once in the headless viewport. The probe records that hold and labels a subsequent explicit repeat-event stream for focus traversal.
- `TODO_DESIGN_GREYED_CARD_FIGHT_02` is a fallback diagnostic if the two-Pass setup fails to expose a greyed card on another renderer. The headless setup observed Whirlwind Slash and Quick Stab greyed.
