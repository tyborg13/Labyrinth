# fel-36 round 2 · Native census harnesses

The round 1 renderer at `7efdfcb98` is unchanged. This round changes the replay, readback verifier and shell launchers.

## Capture rows and checker evidence

- The fel-35 staged descent logs a settled duration only for rows that have `waited_frames`. A non-settled capture logs `FEL35 CAPTURE`, then writes the same `frame` and moment fields as a settled capture. The headless frame field uses the exact `.png.json` sidecar path.
- The pixel census checks the selected key, its matching rendered PNG, the expected subjects and the per-subject pixel evidence. A visible body checker with its own framebuffer delta still passes directly. If a prop supplies the same checker ink, the readback also renders body-only and neither-source controls. It counts only pixels supported by the body in the isolation read and visibly changed in the original frame against the neither-source control. The original frame must restore byte for byte.
- A selected subject with zero checker pixels keeps its frame and zero in the census. The harness records its native frame and controls, logs `BLOCKER_checker`, and captures the remaining selected moments. The final census gate returns nonzero if any selected subject is zero. The pairs launcher emits the successful rendered-pixel census line after the matched captures, crops and motion proof.

## What caused the previous failures

The old pixel run wrote 30 PNGs and four moment rows. The 26 missing rows correspond to action PNGs saved before the `waited_frames` lookup. The settled pairs run wrote 12 PNGs and all 12 rows before its checker failure. Both checker readbacks were taken directly from their current scene before the log lookup, so the missing rows did not cause either checker zero. [Original pixels log](/private/tmp/labyrinth_codex/fel-35/round2/native-pixels/branch-native.log) · [Original pairs log](/private/tmp/labyrinth_codex/fel-35/round2/native-pairs/branch-native.log)

- **`30004-02-04-player_turn-00` · pairs frame 13.** The headless replay reproduced an overlap with `enemy_1`. With linear mask sampling, 132 live pixels were on checker cells and a prop already supplied full coverage at all 132. Nearest mask sampling gave 120 of 120. Setting only `body_count` to zero therefore leaves the same checker. The shared-fill readback addresses this false zero while requiring visible checker ink at the same body-supported pixels. [Historical baseline frame](/private/tmp/labyrinth_codex/fel-35/round2/native-pairs/base-frames/13-30004-02-04-player_turn-00.png) · [Headless draw inputs](/private/tmp/labyrinth_codex/fel-36/round2/pixel-headless/3/30004-02-04-player_turn-00-checker.json)
- **`BLOCKER_checker 30002-03-02-enemy_action-10` · pixel frame 31, player.** The verified roster reported 17 body-covered rest-mask points and bound `enemy_5`. The replayed live player and `enemy_5` masks had zero overlap with both linear and nearest sampling, before taking checker parity or prop saturation into account. This is a live-pose coverage gap in the proof case, with a zero independently reported by the historical native gate. No old branch PNG was saved at the failed key. The kept selection will be tested again on the native run. If it still has zero pixels, the patched harness saves `branch-frames/31-30002-03-02-enemy_action-10-checker-player-enabled.png` and the corresponding controls. [Player live mask](/private/tmp/labyrinth_codex/fel-36/round2/pixel-headless/1/30002-03-02-enemy_action-10-player.png) · [Blocker live mask](/private/tmp/labyrinth_codex/fel-36/round2/pixel-headless/1/30002-03-02-enemy_action-10-enemy_5.png) · [Draw inputs](/private/tmp/labyrinth_codex/fel-36/round2/pixel-headless/1/30002-03-02-enemy_action-10-checker.json)

The headless investigation validates the inputs, bounds and mask overlap. The owner’s run supplies the updated native framebuffer evidence. [Checker model results](/private/tmp/labyrinth_codex/fel-36/round2/checker-model.log)

## Bash 3.2 and dry plans

The fel-33 parity command expands the optional contract safely under Bash 3.2 with nounset. Empty PID lists use the same form and the fel-36 clip launcher rejects an empty roster before taking its length or expanding slices. The parity dry run builds the same native argument vector with the contract list empty, then exits before launching the renderer.

```text
FEL35 INPUTS mode=pixels moments=350 selected=97
FEL35 INPUTS mode=native moments=350 selected=29
FEL33 INPUTS mode=parity moments=350 selected=124
FEL35 CHECKER_GATE exclusive=2 saturated_delta=0 shared=1 no_body=0 no_visible_checker=0 PASS
FEL35 PIXEL_GATE historical_positive=pass selected_zero=fail PASS
FEL36 BASH_SYNTAX scripts=13 PASS
FEL36 BASH32_ARRAYS empty_pids=pass empty_roster=guarded populated_roster=pass PASS
```

[Pixel selection with all 97 moment keys](/private/tmp/labyrinth_codex/fel-36/round2/pixel-plan/selection.json) · [Pairs selection](/private/tmp/labyrinth_codex/fel-36/round2/pairs-plan/selection.json) · [Parity command and plan](/private/tmp/labyrinth_codex/fel-36/round2/parity-plan.log) · [Task-runner parse and gate check](/private/tmp/labyrinth_codex/fel-36/round2/checker-gate.log)

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-36
proof=/private/tmp/labyrinth_codex/fel-36/round2
verified=/private/tmp/labyrinth_codex/fel-35/round2/verified
FEL35_CENSUS="$verified" /bin/bash tools/fel35/native.sh ../fel-33 "$proof/pixel-plan" --pixels --dry-run
FEL35_CENSUS="$verified" /bin/bash tools/fel35/native.sh ../fel-33 "$proof/pairs-plan" --dry-run
FEL33_CENSUS=/private/tmp/labyrinth_codex/fel-33/census-verified \
  /bin/bash tools/fel33/native.sh ../fel-31 "$proof/parity-plan" --parity --dry-run
for dir in tools/fel33 tools/fel35 tools/fel36; do
  for script in "$dir"/*.sh; do /bin/bash -n "$script" || exit; done
done
git diff --check
```

## Headless staged replay

The replay ran from the final staged pack with the verified pixel plan split by seed. The six slices preserve every selection and rank. The first diagnostic split supplied the full roster to each single-seed run, which reported misses for the other seeds. The first correctly sliced run captured all 97 moments and exposed the inherited headless frame-path bug. It recorded a `.json` name and wrote a `.png.json` sidecar. The final replay checks both the full roster and the exact file recorded by every row.

```text
FEL35 HEADLESS_SELECTION moments=97 settled=29 actions=68 subjects=111 pairs_keys=29 PASS
FEL35 CAPTURE side=branch key=30002-03-02-enemy_action-10
```

All six runner processes exited successfully and wrote no script errors. The non-settled witness wrote its frame and row with no `waited_frames` field. Each settled row included its wait duration. [Replay summary](/private/tmp/labyrinth_codex/fel-36/round2/pixel-replay-summary.log) · [Action runner log](/private/tmp/labyrinth_codex/fel-36/round2/pixel-replay/1/runner.log) · [Action moment row](/private/tmp/labyrinth_codex/fel-36/round2/pixel-replay/1/moments.jsonl) · [Headless frame sidecar](/private/tmp/labyrinth_codex/fel-36/round2/pixel-replay/1/31-30002-03-02-enemy_action-10.png.json)

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-36
proof=/private/tmp/labyrinth_codex/fel-36/round2
fresh="$(mktemp -d "$proof/recheck.XXXXXX")"
cp -R "$proof/pixel-plan" "$proof/pairs-plan" "$fresh/"
python3 tools/fel35/prepare.py . "$fresh/final-pack"
python3 tools/godot_task_runner.py --task-id fel-36 --stream -- godot --headless --path . \
  --script tools/fel31/pack.gd -- "$fresh/final-pack"
for index in 0 1 2 3 4 5; do
  dest="$fresh/pixel-replay/$index"
  mkdir -p "$dest"
  cp "$proof/pixel-replay/$index/selection.json" "$dest/"
  LABYRINTH_CEL_LOOK=all LABYRINTH_OCCLUDER_EDGE=window FEL31_SIDE=branch FEL31_SELECTED=1 \
    FEL30_SELECTION="$dest/selection.json" FEL30_REPLAY="$fresh/pixel-plan/inputs.jsonl" FEL30_OUTPUT="$dest" \
    FEL30_SEED_START="$index" FEL30_SEED_LIMIT=1 \
    python3 tools/godot_task_runner.py --task-id fel-36 --timeout 900 --stream -- godot --headless \
      --fixed-fps 60 --path . --main-pack "$fresh/final-pack/probe.pck" --script res://tools/fel30/census.gd \
      > "$dest/runner.log" 2>&1 || exit 1
done
python3 "$proof/verify_replay.py" "$fresh"
```

## Proof for the design owner

These are the native runs in order. Each launcher uses its existing 1920×1080 proof settings. A completed pixel census ends with `FEL35 R2_CENSUS restored_by_pixels=<n> bindings=<n>` using actual framebuffer readbacks. The checker gate may still block an exact selected moment with zero pixels and preserve its frame. The review and round 2 review probes were left unchanged.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-36
proof=/private/tmp/labyrinth_codex/fel-36/round2
verified=/private/tmp/labyrinth_codex/fel-35/round2/verified

tools/fel36/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/fel-35 "$proof/native-holes"
tools/fel35/native.sh ../fel-33 "$proof/native-round2" --round2
tools/fel35/native.sh ../fel-33 "$proof/native-review" --review
FEL35_CENSUS="$verified" tools/fel35/native.sh ../fel-33 "$proof/native-pixels" --pixels
FEL35_CENSUS="$verified" tools/fel35/native.sh ../fel-33 "$proof/native-pairs"
FEL33_CENSUS=/private/tmp/labyrinth_codex/fel-33/census-verified \
  tools/fel33/native.sh ../fel-31 "$proof/native-parity" --parity
```

The hole run emits `FEL36 NATIVE_FRAME` for each side and writes the paired stills and idle comparison under `native-holes/comparison/`. Patch changes are uncommitted. No full suites or windowed runs were launched.
