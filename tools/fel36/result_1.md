# fel-36 round 1 · Bounded body rim walk

The shader uses a single allowance across the resume loop and the wall walk. A step toward the mask edge and a step around a contour each use one unit of that allowance. If the walk needs another step after the allowance is spent, the shader keeps the original rim sample. The three straight-ray checks still stop at the mask bounds.

## Bounds and parity

The corpus contains all 90 base rest views, both pinned drr-08 rest views, 33,260 base clip poses and 1,036 pinned drr-08 clip poses. The headless proof compares the contour decision against a four-neighbor flood and counts shared steps on every enclosed texel. The longest hole perimeter is 1,236 texel-edge steps on frame 44 of the base Vaeloryx front pull. Twice that perimeter is 2,472, which rounds up to a 4,096-step allowance. The longest full hole walk used 1,293 of those steps.

```text
FEL36 HOLE_PERIMETER max=1236 unit=vaeloryx view=front
FEL36 HOLE_WALK shared_steps_max=1293 perimeter_witness=clips-f/vaeloryx/front/pull/0044.png
FEL36 STEP_BUDGET=4096
FEL36 EXTERIOR_WALK max=4905 budget_hits_per_frame=0
FEL36 EXTERIOR_WITNESS corpus=clips-e/noctyrax/front/eclipse/0018.png texel=[332, 273] fixture_max=1667
FEL36 FIXTURE frames=240 hit_range=0..0 hit_total=0 vaeloryx_hit_range=0..0 vaeloryx_hit_total=0
FEL36 HOLES vaeloryx front rest holes=16 rim_px_in_holes before=528 after=0
FEL36 BODY_INPUTS views=90 changed=0
FEL36 OUTER_RIM unchanged=623924 changed=0
FEL36 UNCHANGED units=4 changed=0
FEL36 BOUNDED PARITY rest_views=90 pinned_rest_views=2 clips=318 frames=34296 changed=0
```

The 4,905-step exterior witness is the uncapped path. Its shader execution stops at 4,096 and keeps the original rim. The depth-4 hit count is the maximum per frame across active team and x-ray rims. All 240 frame counts were zero for Vaeloryx and for the encounter as a whole. Every sampled clip hole finished within the allowance.

[Bounded rest proof](/private/tmp/labyrinth_codex/fel-36/round1/rest-proof.log) · [Pinned rest proof](/private/tmp/labyrinth_codex/fel-36/round1/drr-rest-proof.log) · [Bounded clips and perimeter results](/private/tmp/labyrinth_codex/fel-36/round1/bounded-proof.log) · [Idle fixture input log](/private/tmp/labyrinth_codex/fel-36/round1/encounter.log) · [Per-frame hit counts](/private/tmp/labyrinth_codex/fel-36/round1/encounter-hits.json)

## Native timing

The original `tools/fel36/native.sh` command produces one `FEL36 NATIVE_FRAME` line per side. The line reports p50, p99 and maximum elapsed frame time in milliseconds. Each side uses 239 consecutive idle frame intervals, measured in wall time between render callbacks. Timing starts after the first still's PNG write and includes normal movie recording overhead. This round has headless proof. Native shader compilation and measured native frame times remain pending.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-36 && \
  tools/fel36/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/fel-35 \
  /private/tmp/labyrinth_codex/fel-36/native-owner
```

## Files and proof storage

- `scripts/board_occlusion_silhouettes.gdshader` adds the shared step budget and preserves the original rim on exhaustion.
- `tools/fel36/walk_metrics.py`, `audit.py` and `headless.sh` measure and verify the bound. The fixture metric counts shader candidates at the submitted 1920×1080 geometry.
- `tools/fel36/native_probe.gd` and `native_media.py` capture and report native frame intervals and provide the headless depth-4 metric inputs.
- The old scratch merge and duplicate raw pose dumps were deleted. The referenced pose corpus and result logs remain. The proof folder measured 260 MiB.

## Reproduction from retained poses

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-36
proof=/private/tmp/labyrinth_codex/fel-36
round="$proof/round1"
export PYTHONDONTWRITEBYTECODE=1
for input in "$proof"/final/{rest,clips-?,drr-rest,drr-clips}; do
  rest="$proof/final/rest"
  if [[ "${input##*/}" == drr-* ]]; then rest="$proof/final/drr-rest"; fi
  python3 tools/fel36/walk_metrics.py scan "$input" "$rest" "$round/${input##*/}-scan.json"
done
python3 tools/fel36/walk_metrics.py encounter "$round/encounter/takes.json" "$round/encounter-hits.json"
python3 tools/fel36/walk_metrics.py report "$round"/*-scan.json --fixture "$round/encounter-hits.json"
python3 tools/fel36/audit.py rest "$proof/final/rest" "$round/roster.json" --bounded --baseline "$proof/final/control-rest"
python3 tools/fel36/audit.py rest "$proof/final/drr-rest" "$round/drr-roster.json" --bounded
```

## Focused checks

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-36
round=/private/tmp/labyrinth_codex/fel-36/round1
run=(python3 tools/godot_task_runner.py --task-id fel-36 --stream -- godot)
"${run[@]}" --headless --path . --check-only --script "$round/shader_check.gd"
"${run[@]}" --headless --path . --script "$round/shader_check.gd"
"${run[@]}" --headless --path . --check-only --script tools/fel36/native_probe.gd
python3 tests/test_ui_identity_lint.py
GIT_OPTIONAL_LOCKS=0 GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.fsmonitor GIT_CONFIG_VALUE_0=false \
  python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$round/python-default"
GIT_OPTIONAL_LOCKS=0 GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.fsmonitor GIT_CONFIG_VALUE_0=false \
  python3 tools/run_python_suite.py --shards 1 --changed-since HEAD --output-dir "$round/python-default-retry"
GIT_OPTIONAL_LOCKS=0 GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.fsmonitor GIT_CONFIG_VALUE_0=false \
  python3 tools/run_python_suite.py --root "$PWD/../fel-35" --shards 1 --changed-since HEAD \
    --pattern test_godot_task_runner.py --output-dir "$round/python-baseline-runner"
```

```text
FEL36 WALK_METER exhaustive_3x3=512 seeded_13x17=500 transparent_texels=57368 disagreements=0
FEL36 SHADER RESOURCE PASS variants=2 shared_budget_loops=2
FEL36 NATIVE DRY walk-metrics takes=2 PASS
Ran 25 tests in 13.989s
OK
```

The Godot check loaded both shader resources including the generated prop-edge variant. GPU compilation awaits the native run. No new permanent tests or design placeholders were added.

The Python default group returned `Ran 196 tests in 169.087s` and `FAILED (failures=4, errors=3)` on the first run. The serial retry returned `Ran 196 tests in 195.653s` and `FAILED (failures=1)`. Its remaining failure was `test_killing_runner_mid_godot_test_leaves_no_godot_child`, which reported `Child did not start`. The cancellation test launches a minimal headless SceneTree that writes a PID file.

The focused fel-35 baseline run reproduced the same assertion and printed `Ran 15 tests in 17.470s` and `FAILED (failures=1)`.

[First Python run](/private/tmp/labyrinth_codex/fel-36/round1/python-default.log) · [Serial retry](/private/tmp/labyrinth_codex/fel-36/round1/python-default-retry.log) · [Baseline control](/private/tmp/labyrinth_codex/fel-36/round1/python-baseline-runner.log) · [Shader resource log](/private/tmp/labyrinth_codex/fel-36/round1/shader-parse.log)
