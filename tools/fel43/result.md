# fel-43 motion attribution and implementation

## V3 round 2 · First-use frames

### Attribution and changes

- First-play misses build the CPU action mask for each new submitted pose. The repeat path still checks the exact replay inputs and reuses the raster and occupancy. The expensive first-use work was weighted skinning for Hero and Warden, projected-point validation for the Gaoler, and raster-block execution and composition across the three. The raw receipts retain one row per frame. [Pinned motion](/private/tmp/labyrinth_codex/fel43-v3r2-proof/profile-before/v3-r1-pinned/motion.json)
- Skinned meshes now prepare their contributing vertex indices and ordered Float32 weight totals in the existing idle preparation queue. Both bone and vertex cursors carry across slices. The action input scan checks the current weights, vertex count and resolved bones before consuming the result. A cold or invalid binding uses the exact existing skin formula. The current pose transforms and raster are evaluated from the submitted frame. Rigid meshes use the native vector clamp to check the existing projection envelope. The ordinary UV proof was already warm in the measured attack cases.
- Walking changes the settled registrations used by the attack outline. The old path cleared all cached attack regions, including tiles whose overlapping body union was identical. Each tile now reuses the union prepared on earlier frames whenever the target and its actual settled blockers match. New or changed overlap still uses the same coverage calculation.

### Exact precomputation limit

The target can be known before the action. Hero melee and ranged, Warden melee, Gaoler pin, and Crawler melee in the three-attacker sequence still submit poses at a phase determined by the action's elapsed presentation time. The Gaoler's non-looping clip uses the continuous phase. The first walk fraction also depends on the sampled time and the resolved step. Precomputing only the probe's 36 fixed attack phases or its first walk fraction would leave the ordinary clock's submissions uncovered. The candidate retains exact per-frame evaluation for these inputs and moves the reusable skin work and unaffected outline unions ahead of the action.

### Director's native baseline

The pinned Metal take had six unchanged stills, zero reported errors, and zero mismatches in the standard, Compatibility and recent-idle same-frame probes. Both smoke routes passed. Pinned first-attack medians were about 2–4.5 ms above qa-151, and Movie Maker first attacks were about 5–7 ms above base. The Movie Maker animation cohort added 5.6 and 2.4 percentage points across the two rounds. The archived real-time walk maxima were frame 0 in both rounds, 19.664 and 19.604 ms on the pinned branch versus 13.257 and 16.362 ms on qa-151. The archive also contains isolated max overruns for two movers in round 1 and the Hero melee and ranged repeats in round 2. Final real-time and Movie Maker thresholds require the design owner's windowed runs. [Real-time archive](/private/tmp/labyrinth_codex/fel43-v3r1-native-realtime/timing.md) · [Movie Maker and native gates](/private/tmp/labyrinth_codex/fel43-v3r1-native)

### Headless motion

Each time is an inclusive mean in µs/frame. Parent scopes include their children. The complete frame rows cover each first attack, its repeat where available and the walk. Projected-bounds timing was added after the pinned capture and the range check is included in the pinned stamp scope. [Per-frame CSV](/private/tmp/labyrinth_codex/fel43-v3r2-proof/first-use-frame-timers.csv) · [Candidate motion](/private/tmp/labyrinth_codex/fel43-v3r2-proof/motion-isolated/v3-r2/motion.json)

| First case | Action source | Input stamp | Raster | Mesh | Skin | Classified stamp | Queue finish | Occupancy |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| hero_melee | 2355 → 1982 | 216 → 219 | 2002 → 1632 | 935 → 649 | 631 → 473 | 274 → 140 | 964 → 883 | 99 → 91 |
| hero_ranged | 3207 → 2432 | 338 → 361 | 2757 → 1962 | 2020 → 1292 | 1358 → 941 | 588 → 279 | 646 → 571 | 73 → 71 |
| hero_melee_first | 2276 → 2010 | 215 → 228 | 1931 → 1646 | 921 → 672 | 614 → 491 | 269 → 143 | 912 → 869 | 92 → 92 |
| hero_ranged_first | 3121 → 3689 | 356 → 440 | 2653 → 3103 | 1976 → 1757 | 1332 → 1189 | 569 → 445 | 580 → 1225 | 71 → 86 |
| enemy_melee_first | 3172 → 2303 | 277 → 322 | 2768 → 1857 | 1679 → 1029 | 1141 → 734 | 496 → 248 | 1010 → 737 | 91 → 86 |
| enemy_ranged_first | 2709 → 2259 | 441 → 466 | 2137 → 1659 | 1560 → 947 | 26 → 30 | 1337 → 695 | 453 → 568 | 95 → 93 |
| enemy_turn_three_attackers_first | 2827 → 2316 | 336 → 372 | 2366 → 1814 | 1570 → 1012 | 694 → 486 | 777 → 413 | 703 → 698 | 89 → 89 |

| Explicit first/repeat pair | Pinned first − repeat action source µs/frame | Candidate first − repeat action source µs/frame | Candidate first raster median µs |
| --- | ---: | ---: | ---: |
| hero_melee | 2004 | 1722 | 1668 |
| hero_ranged | 2723 | 3283 | 2106 |
| enemy_melee | 2842 | 1953 | 1826 |
| enemy_ranged | 2176 | 1719 | 1631 |
| enemy_turn_three_attackers | 2431 | 1894 | 1756 |

Gaoler projected-bounds validation took 1215 µs/frame in the intermediate scalar-check capture and 328 µs/frame in the final candidate. The extra classified UV scope recorded zero calls on the candidate first-attack frames. The action-source gap above describes the remaining CPU work. Hero ranged first has a lower median raster time, 2,665 to 2,106 µs, and a higher mean in the final take. On frame 12, queue finish took 11,653 µs, including 8,965 µs in block finish. Those scopes include worker synchronization. The headless timings and their tails are separate from the native first/repeat target.

| hero_walk_3 frame 0 scope | Pinned µs | Candidate µs |
| --- | ---: | ---: |
| `silhouettes.submission_changed` | 785 | 382 |
| `silhouettes.sync_coverage` | 4318 | 2074 |
| `silhouettes._collect_sources` | 770 | 666 |
| `silhouettes._sync_content` | 133 | 94 |
| `attacks.sync` | 2827 | 847 |
| `rim.coverage` | 2453 | 517 |
| `rim._sync_rims` | 215 | 203 |
| `holes.sample` | 1454 | 1046 |

One additional paced take had a preparation overrun of 1,031 µs for the frame, with a largest call of 1,013 µs. That take matched all motion mask bytes. The isolated retry and isolated route both passed the 1,000 µs gate. [Earlier paced take](/private/tmp/labyrinth_codex/fel43-v3r2-proof/motion.log)

### Focused proof

| Result | Evidence |
| --- | --- |
| `FEL43 PREP_BUDGET frames=2915 active=508 max_usec=611 max_call_usec=611 stage=actor over=0 PASS` | [Isolated paced preparation](/private/tmp/labyrinth_codex/fel43-v3r2-proof/motion-isolated.log) |
| `FEL43 MOTION_ACTION_BYTES cases=18 masks=576 changed_cases=0 PASS` | [Motion masks](/private/tmp/labyrinth_codex/fel43-v3r2-proof/motion-isolated.log) |
| `FEL43 PREP_BUDGET frames=21216 active=327 max_usec=408 max_call_usec=408 stage=actor over=0 PASS` | [Isolated dry-route preparation](/private/tmp/labyrinth_codex/fel43-v3r2-proof/smoke.log) |
| `FEL43 SMOKE_ACTION_BYTES masks=2306 changed=0 PASS` | [Dry-route masks](/private/tmp/labyrinth_codex/fel43-v3r2-proof/smoke.log) |
| `CAP09 ROUTE: PASS (5 chapters, 28 witnesses)` | [Dry route](/private/tmp/labyrinth_codex/fel43-v3r2-proof/smoke.log) |
| `FEL37 PIXELS takes=90 changed=0 scope=modeled_rest galleries=68` | [Modeled rest, compared with the retained round 1 capture](/private/tmp/labyrinth_codex/fel43-v3r2-proof/rest/proof.log) |
| `FEL38 SAME_FRAME headless_samples=12 mismatches=0 PASS` | [Standard same frame](/private/tmp/labyrinth_codex/fel43-v3r2-proof/same-standard.log) |
| `FEL38 SAME_FRAME headless_samples=12 mismatches=0 PASS` | [Recent-idle same frame](/private/tmp/labyrinth_codex/fel43-v3r2-proof/same-recent.log) |
| `FEL43 PROJECTED_BOUNDS samples=64 mismatches=0 PASS` | [Projected bounds including limits and non-finite coordinates](/private/tmp/labyrinth_codex/fel43-v3r2-proof/bounds.log) |

The isolated smoke model reported 1.812 ms mean and 7.195 ms p95 in combat animation. The preceding round 1 archive reported 2.034 and 8.348 ms in the same model. All 179 isolated dry-run trace lines showed zero reads in both counters. The 1,961 smoke frames with a captured or replayed action mask contained zero preparation calls. Python syntax and git diff --check passed. The typed array additions use explicit element types. The task runner emitted the existing macOS certificate diagnostic.


### Proof for the design owner

Native harnesses and proof contracts are the ones used for round 1, including the six-take still harness with the front Frostglass Lancer lunge. The motion launcher generates the depth-4 fixture and writes the verified receipt to its `fixture.log`.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-43
out="$(mktemp -d /private/tmp/labyrinth_codex/fel43-v3r2-native.XXXXXX)"
base=/private/tmp/labyrinth_codex/fel43-v3-native/smoke

tools/fel43/native.sh ../qa-151 ../fel-38 "$out/motion"
for round in 1 2; do
  LABYRINTH_CEL_LOOK=all python3 tools/smoke_recording/record.py \
    --out "$out/smoke$round" --compare "$base/base$round"
done
LABYRINTH_FEL43_TRACE=1 LABYRINTH_CEL_LOOK=all \
  python3 tools/smoke_recording/record.py --out "$out/smoke-trace"

/Users/borgerding/workspace/Labyrinth.worktrees/peer-benchmark/spec/peer_benchmark/director_tools/fel43_realtime_probe.sh \
  "$out/motion/fixture.log" "$(basename "$out")-realtime"

FEL37_TASK_ID=fel-43 FEL37_REFERENCE_REV=909115cb6 FEL37_REFERENCE_WORKTREE=../fel-38 \
  tools/fel37/native.sh ../qa-151 "$out/short" --short

python3 tools/visual_probe_runner.py tools/fel38/same_frame.gd --task-id fel-43 --no-headless \
  --display-driver macos --audio-driver Dummy --rendering-method mobile --rendering-driver metal \
  --expect-size 1920x1080 --proof-contract tools/fel38/same_frame_contract.json \
  --result-manifest "$out/same-frame-metal.json"

python3 tools/visual_probe_runner.py tools/fel38/same_frame.gd --task-id fel-43 --no-headless \
  --display-driver macos --audio-driver Dummy --rendering-method gl_compatibility --rendering-driver opengl3_angle \
  --expect-size 1920x1080 --proof-contract tools/fel38/same_frame_contract.json \
  --result-manifest "$out/same-frame-compatibility.json"

python3 tools/visual_probe_runner.py tools/fel38/same_frame.gd --task-id fel-43 --no-headless \
  --display-driver macos --audio-driver Dummy --rendering-method mobile --rendering-driver metal \
  --expect-size 1920x1080 --proof-contract tools/fel38/same_frame_contract.json \
  --result-manifest "$out/same-frame-recent-idle.json" -- --recent-idle
```

### Chosen defaults

The skin preparation cursor checks the deadline after every 32 weights. The additional timings live in the fel-43 headless probe overlays and activate through `LABYRINTH_FEL43_FIRST_PROFILE=1`. No TODO_DESIGN placeholders or permanent tests were added.


## V3 round 1 · Continuation pixels and dirty body registrations

The five witnesses each failed on `28768e793` and passed on the working tree. [Pinned review](/private/tmp/labyrinth_codex/fel43-v3r1-proof/review-r0.log) · [Working review](/private/tmp/labyrinth_codex/fel43-v3r1-proof/review-delivered.log)

| Requirement | Implementation and measured witness |
| --- | --- |
| 1. Cel continuation pixels | The two CPU decode routes identify `.celpng` as PNG explicitly. The bounded route retains its header size guard, and the continuation accessor checks the decoded texture dimensions. The front Lancer lunge differs from the renderer-texture oracle at 216 RGB pixels before and zero after. The census compares complete format, size and image data for 152 slots across the 8 creature renderers and 14 facings that declare continuations. The census visits 38 creature rigs and 72 hero gear variants. All 152 matched in each of editor cel `all`, editor `off`, release cel `all` and release `off`. The Hero gear variants declare no continuation slots. [Editor all](/private/tmp/labyrinth_codex/fel43-v3r1-proof/continuations-all-delivered.log) · [Editor off](/private/tmp/labyrinth_codex/fel43-v3r1-proof/continuations-off-delivered.log) · [Release](/private/tmp/labyrinth_codex/fel43-v3r1-proof/export-delivered.log) |
| 2. Renderer setup | Both staged and synchronous rig builds invoke the existing finish hook before the renderer enters play. The hook materializes declared continuation and glow textures. Pose playback selects the prepared textures. The Lancer fixture found the lunge texture ready before its first submission and the same object assigned afterward. The associated idle preparation reached 366 µs over 22 calls. The instrumented first pose submission wrote six textures before and zero after. [Pinned writes](/private/tmp/labyrinth_codex/fel43-v3r1-proof/lancer-uploads-pinned.log) · [Candidate writes](/private/tmp/labyrinth_codex/fel43-v3r1-proof/lancer-uploads-candidate.log) · [Lancer](/private/tmp/labyrinth_codex/fel43-v3r1-proof/review-delivered.log) |
| 3. Shared work | The painter retains each body's registration and uses the old and new bounds and order of changed blockers to decide which subject needs a new front list. Paint rows follow those dependencies. Authored private viewports share the render gate's paint stamp and retain the previous input revision on a match. Custom paint still uses the full viewport inspector. Action replays retain derived occupancy points within their existing 2 MiB per-renderer cap. A held subject in the dirty-registration fixture rebuilt one front list before and zero after. |
| 4. Pathless revisions | Generated board textures and continuation textures register an invalidation watcher at creation. The earlier action snapshot fixture discarded the old image after a first update. The RenderingDevice action raster preserves the last complete coverage when pixels are missing and logs that texture and its owner once. The witness updates a texture before its first lookup and sees the snapshot cleared. |
| 5. Snapshot leases | Each cached sampler holds a borrow on its charged decode payload. The source charge survives the original owner's exit and is released when the last borrower retires. The two-Lancer fixture borrowed 855,304 bytes and saw uncharged bytes fall from 855,304 to zero, with zero remaining after final exit. |

### Native measurements supplied by the design owner

| Archived `28768e793` witness | Details |
| --- | --- |
| Real-time `dragon_move` | Both branch maxima were **frame 0**, 24.971 and 24.461 ms, versus 18.483 and 18.997 ms on qa-151. |
| Real-time single-round maxima | `hero_walk_3` 20.474 vs 15.961 ms, `hero_ranged` 19.822 vs 16.579 ms and `hero_ranged_repeat` 18.603 vs 14.932 ms. Each branch maximum was frame 0. |
| Real-time attack medians | `enemy_ranged_repeat` 10.8/10.9 vs 8.2 ms. Enemy ranged first was 12.6 vs 8.3 ms and three attackers first was 11.9/11.3 vs 8.3/8.4 ms. Hero repeats stayed near 8.3 ms. |
| Movie Maker smoke | Animated combat over 33 ms was 38.2% vs 25.8% and 29.0% vs 24.2%. The respective added shares were 12.4 and 4.8 points. Idle added 3.5/1.2 points and targeting added 5.7/0.9 points. |
| Movie Maker motion | Reported median additions were about 8 ms for Hero ranged, 6–7 ms for Hero melee and 6 ms for enemy ranged first. Recording speed was 73.6% vs 87–91%. |
| Native gates | Five pixel takes with zero changes, zero new errors, standard Metal, Compatibility and recent-idle same-frame each 12 samples with zero mismatches, and no new crash report. These are round 0 results. |

[Real-time archive](/private/tmp/labyrinth_codex/fel43-v3-realtime) · [Movie Maker archive](/private/tmp/labyrinth_codex/fel43-v3-native)

The native logs contain frame intervals. The modeled before trace at the corresponding dragon frame places 9.499 ms inside `_sync_hidden_mask` within `_sync_content` (9.845 ms), with one content array upload. The final modeled frame took 1.050 ms in `_sync_hidden_mask` and 1.266 ms in `_sync_content`. The raster now computes the exact pixel-centre texel mapping per axis and retains the original front-to-back, fill and protection tests. The representative oracle compared 330 RF texels, including flipped sources, a diamond, an empty diamond, a protection region and fractional bounds. [Content planes](/private/tmp/labyrinth_codex/fel43-v3r1-proof/content-final.log)

The modeled `hero_walk_3` frame 0 rebuilt structural coverage and spent 5.695 ms in `rim.coverage` before. `hero_ranged` frame 0 calculated a new 11.237 ms action raster in the same capture. On `hero_ranged_repeat` frame 0 the action capture hit the replay, but input refresh took 3.569 ms and rim coverage took 3.382 ms. These modeled times describe the work on those frames. Matching per-function Metal timings were unavailable in the native archive.

The enemy ranged repeat registered 36 action captures and 36 replay hits on each side. It created and updated zero textures in either modeled take. The remaining repeat work was inspecting live viewport inputs, evaluating shared rims, and reconstructing the occupancy points for each successive replayed pose. The candidate retains those points after the first use and uses the dirty-body dependency list. The exact comparisons on the live viewport and CPU action input still account for late changes.

### Shared headless work

Times are inclusive milliseconds per frame. The viewport column includes the full input-selection call and its fallback. The runs were sequential within each harness invocation. Other work on the host varied between takes, so these are headless attribution samples with wide timing variation. [Before motion](/private/tmp/labyrinth_codex/fel43-v3r1-proof/paired-motion/v3-r0/motion.json) · [Candidate motion](/private/tmp/labyrinth_codex/fel43-v3r1-proof/paced-retry/v3-r1/motion.json) · [qa-151 motion](/private/tmp/labyrinth_codex/fel43-v3r1-proof/base-motion/base/motion.json)

| Case | Submission | Coverage sync | Content sync | Rim sync | Front list | Hole sample | Viewport inputs | Occupancy |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| dragon_move | 0.555 → 0.423 | 6.700 → 3.683 | 0.860 → 0.283 | 0.634 → 0.432 | 0.013 → 0.011 | 8.490 → 5.651 | 5.971 → 4.261 | 0.000 → 0.000 |
| hero_melee_repeat | 1.249 → 0.352 | 0.440 → 0.138 | 0.019 → 0.006 | 4.536 → 1.335 | 0.073 → 0.010 | 9.065 → 2.903 | 6.628 → 2.005 | 0.285 → 0.003 |
| hero_ranged_repeat | 1.219 → 0.466 | 0.457 → 0.163 | 0.018 → 0.007 | 4.005 → 1.440 | 0.065 → 0.010 | 9.074 → 3.302 | 6.670 → 2.311 | 0.223 → 0.007 |
| enemy_melee_repeat | 1.427 → 0.371 | 0.402 → 0.128 | 0.019 → 0.006 | 3.843 → 0.906 | 0.067 → 0.010 | 18.223 → 3.353 | 13.307 → 2.421 | 0.347 → 0.002 |
| enemy_ranged_repeat | 4.092 → 0.386 | 1.625 → 0.151 | 0.022 → 0.007 | 12.813 → 1.290 | 0.397 → 0.011 | 29.996 → 3.435 | 23.252 → 2.428 | 0.822 → 0.003 |
| enemy_turn_three_attackers_repeat | 3.799 → 0.460 | 0.897 → 0.119 | 0.063 → 0.005 | 9.976 → 1.094 | 0.161 → 0.012 | 17.977 → 2.392 | 13.317 → 1.677 | 1.014 → 0.003 |
| smoke combat_animation | 0.136 → 0.142 | 1.593 → 0.945 | 1.025 → 0.355 | 0.736 → 0.652 | 0.004 → 0.003 | 0.540 → 0.566 | 0.403 → 0.403 | 0.017 → 0.014 |

| Case | qa-151 timed ms/frame | Round 0 | Round 1 | Round 1 added |
| --- | ---: | ---: | ---: | ---: |
| dragon_move | 4.555 | 17.017 | 10.634 | +6.079 |
| hero_melee_repeat | 0.952 | 16.688 | 5.165 | +4.213 |
| hero_ranged_repeat | 0.807 | 16.022 | 5.939 | +5.133 |
| enemy_melee_repeat | 0.813 | 25.351 | 5.237 | +4.425 |
| enemy_ranged_repeat | 0.698 | 53.088 | 5.875 | +5.177 |
| enemy_turn_three_attackers_repeat | 3.789 | 36.873 | 4.711 | +0.922 |

The repeat cases still exceed the 0.5 ms added target in this model. Enemy ranged repeat spends 2.428 ms/frame in live input selection, 1.290 in rim sync and 0.624 in action source lookup including replay validation. These are inclusive scopes. Reconstructing occupancy dropped to 0.003 ms/frame. An authoritative same-frame paint-change signal could recover up to the viewport selection cost. A spatial update for only the changed blocker could recover part of the rim cost. The dragon still allocates one exact content-mask array on frame 0, as qa-151 does. Precomputing that array would require the full overlap geometry and tile order at setup.

### Smoke dry-run

| Cohort | qa-151 current mean / p95 ms | Round 0 mean / p95 ms | Round 1 mean / p95 ms | Round 1 change vs current qa-151 |
| --- | ---: | ---: | ---: | ---: |
| combat_animation | 2.475 / 5.606 | 2.728 / 10.557 | 2.034 / 8.348 | -0.441 / +2.742 |
| combat_idle | 6.287 / 42.495 | 3.636 / 33.481 | 1.784 / 8.138 | -4.503 / -34.357 |
| combat_targeting | 8.166 / 91.521 | 4.386 / 36.890 | 1.885 / 9.518 | -6.281 / -82.003 |

The last animated-combat take added −0.441 ms mean and +2.742 ms p95 against the immediately preceding qa-151 run. Against the earlier qa-151 archive of 1.321 ms mean and 3.881 ms p95, the same take added +0.713 ms and +4.467 ms. The model meets both thresholds with the current control, while the p95 result remains sensitive to host load and baseline choice. The version-matched captures can be reproduced with the same smoke probe. [Round 0 and qa-151](/private/tmp/labyrinth_codex/fel43-v3r1-proof/control-smoke.log) · [Round 1](/private/tmp/labyrinth_codex/fel43-v3r1-proof/smoke-isolated.log) · [Loaded round 1](/private/tmp/labyrinth_codex/fel43-v3r1-proof/delivered-smoke.log)

| Animated combat operations | Round 0 per frame (total) | Round 1 per frame (total) |
| --- | ---: | ---: |
| Preparation µs | 1.9245 (29,439) | 1.8569 (29,446) |
| Inline CPU source decodes | 0.0127 (195) | 0.0124 (196) |
| Worker decodes | 0.0360 (551) | 0.0347 (551) |
| ImageTexture creates | 0.0095 (146) | 0.0087 (138) |
| ImageTexture updates | 0.0000 (0) | 0.0000 (0) |
| Content texture arrays | 0.0645 (986) | 0.1082 (1,716) |
| RenderingServer or RD texture creation calls observed | 0.0000 (0) | 0.0000 (0) |
| New R8 output wrappers | 0.0107 (164) | 0.0103 (163) |
| Preparation dispatches | 0.0051 (78) | 0.0051 (81) |
| Raster dispatches | 2.0362 (31,148) | 1.6904 (26,806) |

The five fixed repeat cases each had zero preparation calls or texture writes. In the broader smoke cohort, zero frames with a sampled action build or replay hit had preparation. The working tree recorded 212 content-array creations and 34 ImageTexture creations on 1,733 frames with a sampled action; round 0 recorded 150 and 34 on 1,987. Smoke includes uncached movement and scene changes. Array creation in those mixed frames remains open.

| Preparation and smoke receipt | Exact result |
| --- | --- |
| Lancer | `FEL43 PREP_BUDGET case=first_lancer_lunge frames=22 max_usec=366 over=0 PASS` |
| Isolated smoke | `FEL43 PREP_BUDGET frames=20501 active=225 max_usec=477 max_call_usec=477 stage=actor over=0 PASS` |
| Paced motion retry | `FEL43 PREP_BUDGET frames=2915 active=315 max_usec=528 max_call_usec=528 stage=actor over=0 PASS` |
| Loaded smoke | `FEL43 PREP_BUDGET frames=18213 active=263 max_usec=4898 max_call_usec=4898 stage=actor over=14 FAIL` |
| Loaded paced motion | `FEL43 PREP_BUDGET frames=2915 active=331 max_usec=1470 max_call_usec=1470 stage=actor over=2 FAIL` |
| Isolated smoke masks | `FEL43 SMOKE_ACTION_BYTES masks=2062 changed=0 PASS` |
| Isolated smoke route | `CAP09 ROUTE: PASS (5 chapters, 28 witnesses)` |

The loaded smoke maximum spent 4,834 µs within one preparation-item scope. The loaded paced motion maximum was 1,470 µs in actor preparation. The isolated smoke, paced retry and Lancer-specific calls met 1 ms. The loaded runs exceeded it. All 180 isolated headless trace lines reported zero synchronous and zero asynchronous reads.

### Focused proof

| Result line | Log |
| --- | --- |
| `FEL43 V3R1_REVIEW checks=5 failures=5 FAIL` | [Five pinned failures](/private/tmp/labyrinth_codex/fel43-v3r1-proof/review-r0.log) |
| `FEL43 V3R1_REVIEW checks=5 failures=0 PASS` | [Five candidate passes](/private/tmp/labyrinth_codex/fel43-v3r1-proof/review-delivered.log) |
| `FEL43 PREP_BUDGET case=first_lancer_lunge frames=22 max_usec=366 over=0 PASS` | [Lancer preparation](/private/tmp/labyrinth_codex/fel43-v3r1-proof/review-delivered.log) |
| `FEL43 MOTION_ACTION_BYTES cases=18 masks=576 changed_cases=0 PASS` | [Motion action masks](/private/tmp/labyrinth_codex/fel43-v3r1-proof/paced-retry.log) |
| `FEL43 CLIP_ACTION batches=7 frames=33284 changed=0 PASS` | [Seven fel-37 clip batches](/private/tmp/labyrinth_codex/fel43-v3r1-proof/clips-delivered.log) |
| `FEL43 ACTION_BOUNDARIES trials=2048 changed=0 PASS` | [Boundary trials](/private/tmp/labyrinth_codex/fel43-v3r1-proof/clips-delivered.log) |
| `FEL43 CONTENT_MASK texels=330 changes=0 PASS` | [Content planes](/private/tmp/labyrinth_codex/fel43-v3r1-proof/content-final.log) |
| `FEL37 PIXELS takes=90 changed=0 scope=modeled_rest galleries=68` | [Modeled rest](/private/tmp/labyrinth_codex/fel43-v3r1-proof/rest/proof.log) |
| `FEL43 R1_REVIEW checks=15 failures=0 PASS` | [Round 1 repros](/private/tmp/labyrinth_codex/fel43-v3r1-proof/clips-and-regressions.log) |
| `FEL43 R2_REVIEW checks=3 failures=0 PASS` | [Round 2 repros](/private/tmp/labyrinth_codex/fel43-v3r1-proof/clips-and-regressions.log) |
| `FEL43 V2_HARDENING checks=3 failures=0 PASS` | [V2 hardening](/private/tmp/labyrinth_codex/fel43-v3r1-proof/v2_hardening.log) |
| `FEL43 V2R1_REPRO checks=3 failures=0 PASS` | [V2 round 1 repros](/private/tmp/labyrinth_codex/fel43-v3r1-proof/v2r1_repros.log) |
| `FEL43 V2R1_R8_POOL bound_wait=true size_match=true reused=true spare_texels=256 drained=true PASS` | [V2 round 1 pool](/private/tmp/labyrinth_codex/fel43-v3r1-proof/v2r1_pool_probe.log) |
| `FEL43 V2R2_REPRO checks=5 failures=0 PASS` | [V2 round 2 repros](/private/tmp/labyrinth_codex/fel43-v3r1-proof/v2r2_repros.log) |
| `FEL43 V2R3_REPRO checks=6 failures=0 PASS` | [V2 round 3 repros](/private/tmp/labyrinth_codex/fel43-v3r1-proof/v2r3_repros-delivered.log) |
| `FEL43 V3_REVIEW checks=5 failures=0 PASS` | [V3 round 0 repros](/private/tmp/labyrinth_codex/fel43-v3r1-proof/v3_review_probe-delivered.log) |
| `FEL43 ALPHA_TABLE format=RGBA8 values=256 mismatches=0 PASS` | [Alpha table](/private/tmp/labyrinth_codex/fel43-v3r1-proof/alpha_table_probe.log) |
| `FEL38 SAME_FRAME headless_samples=12 mismatches=0 PASS` | [Standard same frame](/private/tmp/labyrinth_codex/fel43-v3r1-proof/same-standard.log) |
| `FEL38 SAME_FRAME headless_samples=12 mismatches=0 PASS` | [Recent-idle same frame](/private/tmp/labyrinth_codex/fel43-v3r1-proof/same-recent.log) |
| `FEL38 GATE_ARCHIVE cases=17 PASS` | [Archive gate](/private/tmp/labyrinth_codex/fel43-v3r1-proof/gate-archive.log) |
| `FEL43 FIRST_TAKE_DRY cases=17 capture_paths=2 files=fel43-dragon_move.png,fel43-enemy_turn.png pixel_readback=deferred PASS` | [Motion launch plan](/private/tmp/labyrinth_codex/fel43-v3r1-proof/first-take.log) |
| `FEL37 NATIVE DRY idle_sides=0 idle_frames=0 rest_sides=2 gallery_per_side=5 PASS` | [Still launch plan](/private/tmp/labyrinth_codex/fel43-v3r1-proof/short-dry.log) |
| `PASS: Rules text lint (16 existing hits)` | [Rules text lint](/private/tmp/labyrinth_codex/fel43-v3r1-proof/rules-text.log) |

The V2 round 1 fixture emits the same preexisting GDScript `Node2D` to `rig.gd` assignment error on both revisions before its three passing result lines. The synthetic hero supplies a generic rig. [Pinned](/private/tmp/labyrinth_codex/fel43-v3r1-proof/v2r1_repros-r0.log) · [Candidate](/private/tmp/labyrinth_codex/fel43-v3r1-proof/v2r1_repros.log)

The task runner emitted the existing macOS certificate diagnostic. Shell syntax, Python syntax and `git diff --check` passed. The new GDScript typed arrays use explicit types. Windows and windowed native validation await the design owner.

### Proof for the design owner

The native-still harness adds the cel-look **front Frostglass Lancer lunge** as a sixth short take. The native motion, real-time, and smoke-recording harnesses are unchanged. Run the timings separately from the trace. The native motion launcher prepares the depth-4 inspection fixture and writes its receipt to `motion/fixture.log`.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-43
out="$(mktemp -d /private/tmp/labyrinth_codex/fel43-v3r1-native.XXXXXX)"
base=/private/tmp/labyrinth_codex/fel43-v3-native/smoke

tools/fel43/native.sh ../qa-151 ../fel-38 "$out/motion"
for round in 1 2; do
  LABYRINTH_CEL_LOOK=all python3 tools/smoke_recording/record.py \
    --out "$out/smoke$round" --compare "$base/base$round"
done
LABYRINTH_FEL43_TRACE=1 LABYRINTH_CEL_LOOK=all \
  python3 tools/smoke_recording/record.py --out "$out/smoke-trace"

/Users/borgerding/workspace/Labyrinth.worktrees/peer-benchmark/spec/peer_benchmark/director_tools/fel43_realtime_probe.sh \
  "$out/motion/fixture.log" "$(basename "$out")-realtime"

FEL37_TASK_ID=fel-43 FEL37_REFERENCE_REV=909115cb6 FEL37_REFERENCE_WORKTREE=../fel-38 \
  tools/fel37/native.sh ../qa-151 "$out/short" --short

python3 tools/visual_probe_runner.py tools/fel38/same_frame.gd --task-id fel-43 --no-headless \
  --display-driver macos --audio-driver Dummy --rendering-method mobile --rendering-driver metal \
  --expect-size 1920x1080 --proof-contract tools/fel38/same_frame_contract.json \
  --result-manifest "$out/same-frame-metal.json"

python3 tools/visual_probe_runner.py tools/fel38/same_frame.gd --task-id fel-43 --no-headless \
  --display-driver macos --audio-driver Dummy --rendering-method gl_compatibility --rendering-driver opengl3_angle \
  --expect-size 1920x1080 --proof-contract tools/fel38/same_frame_contract.json \
  --result-manifest "$out/same-frame-compatibility.json"

python3 tools/visual_probe_runner.py tools/fel38/same_frame.gd --task-id fel-43 --no-headless \
  --display-driver macos --audio-driver Dummy --rendering-method mobile --rendering-driver metal \
  --expect-size 1920x1080 --proof-contract tools/fel38/same_frame_contract.json \
  --result-manifest "$out/same-frame-recent-idle.json" -- --recent-idle
```

The launchers invoke `tools/inspection_fixture.py` themselves. The full command and dry fixture receipt are in [First take](/private/tmp/labyrinth_codex/fel43-v3r1-proof/first-take/fixture.log) and [Short still plan](/private/tmp/labyrinth_codex/fel43-v3r1-proof/short-dry.log).

### Chosen defaults and diagnostics

- The added Lancer proof samples the authored front lunge at phase 0.30. The focused preparation fixture allows up to 180 poll frames. The content fixture uses two blockers, a protected rectangle, and three sample planes.
- The occupancy cache reserves 16 bytes per Vector2 point to accommodate both precision modes within the existing history cap.
- The diagnostics are `v3r1_review.gd`, `v3r1_continuations.gd`, `v3r1_export.py`, `v3r1_content_mask.gd`, `v3r1_content_mask.py`, and the extra scopes and revision switches in `smoke_probe.py` and `v3_motion_probe.py`. Timing hooks run in disposable project overlays. There are no new permanent test modules or TODO_DESIGN placeholders.


## V3 · Preparation, review fixes, and attack cost

The five focused review witnesses reported `FEL43 V3_REVIEW checks=5 failures=5 FAIL` on `99da0bce1` and `FEL43 V3_REVIEW checks=5 failures=0 PASS` on the working tree. [Pinned review](/private/tmp/labyrinth_codex/fel43v3-proof/review-r3-release.log) · [Working review](/private/tmp/labyrinth_codex/fel43v3-proof/review-v3-release.log)

| Review finding | Implementation and witness |
| --- | --- |
| Flipped column wall | The column wall upload retains the exact flipped CPU image used to create the texture. The first coverage mask had 634 occupied cells and matched the dummy texture bytes. |
| Room interruption and exit | The painter owns its decode batches. Replacing the room or taking the painter out of the tree requests cancellation and joins every task before releasing the cache. The witness started one batch and observed zero active IDs after the room swap and exit. |
| Frostglass Lancer | Board preparation builds the declared continuation metadata in texel slices. The first front-facing lunge reused the prebuilt `hidden_spear` texture. The same queue loads declared glow variants. |
| Pathless texture source | The first snapshot observation subscribes to texture changes. An in-place update discards the previous CPU snapshot. Atlas crops sample their current underlying source. File-backed jobs are leased to actors and cannot supply pixels for a texture that has since changed. An acting source without current CPU pixels has no valid coverage to submit. |
| 32 MiB cap | Worker dispatch reserves space for both decoded and sampler payloads. Joining reconciles the reservation with completed byte counts. The probe observed 524,288 reserved bytes and 116,960 completed bytes, rejected a 36,000,000-byte request, and released the completed payload with its last owner. |

Room and gear preparation use bounded scans for texture bindings, old owners, source verification, and continuation texels. The painter gates preparation on the submitted action and the registered renderers, including reduced-motion attacks. Action capture uses current CPU sources without scanning the preparation queue. A source that has yet to warm can still decode its authored CPU pixels synchronously.

Rim submission indexes the eligible subjects and reuses a unit's prior result when the target and foreground coverage match. Content-mask textures are retained by exact geometry. Attack, rim and floor-factor tables use ordinary float shader uniforms when they fit. Larger tables use the existing texture path. Matching repeat takes recorded 20 row-texture creations and 76 updates in r2 and r3, and zero of either in v3. The exact input scan still checks viewport, texture, paint, transform and shader changes that can occur between authored poses. [Repeat measurements](/private/tmp/labyrinth_codex/fel43v3-proof/motion-release.log) · [Pinned motion measurements](/private/tmp/labyrinth_codex/fel43v3-proof/motion-final.log)

### Smoke dry-run measurements

The CPU total sums the silhouette and attack process callbacks, hole sampling, and live atlas sampling. The same four sites are used on every side. Nested timers explain where time was spent. The route runs at up to 120 Hz and contributes a different number of process frames on each take. The v3 comparison timer excludes the time spent rendering the pinned CPU mask.

| Cohort | Side | Frames | Mean ms | P95 ms | Added mean ms | Added P95 ms |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| combat_animation | qa-151 | 16,212 | 1.321 | 3.881 | +0.000 | +0.000 |
| combat_animation | r2 | 15,582 | 2.498 | 9.744 | +1.177 | +5.863 |
| combat_animation | r3 | 15,074 | 2.713 | 10.461 | +1.393 | +6.580 |
| combat_animation | v3 | 14,852 | 2.518 | 10.164 | +1.197 | +6.283 |
| combat_idle | qa-151 | 1,200 | 2.501 | 29.269 | +0.000 | +0.000 |
| combat_idle | r2 | 1,196 | 3.024 | 27.527 | +0.523 | -1.742 |
| combat_idle | r3 | 1,184 | 3.459 | 31.113 | +0.958 | +1.844 |
| combat_idle | v3 | 1,187 | 3.448 | 33.569 | +0.947 | +4.300 |
| combat_targeting | qa-151 | 295 | 3.364 | 32.725 | +0.000 | +0.000 |
| combat_targeting | r2 | 295 | 3.512 | 29.546 | +0.147 | -3.179 |
| combat_targeting | r3 | 295 | 4.101 | 33.819 | +0.736 | +1.094 |
| combat_targeting | v3 | 295 | 4.058 | 37.068 | +0.693 | +4.343 |

Against r2, r3 added 0.215 ms mean and 0.717 ms p95 in animated combat. R3 added authored CPU file decodes on cache misses and dispatched preparation batches that r2 did not run. R2 obtained missing pixels from the texture. R3 could also rescan an entire dirty rig inside action capture. Its largest increases in the run were in coverage synchronization, prop and floor content, rim work and hole sampling. ImageTexture submissions were about 0.034 creations per animated frame on both revisions. The headless counts establish which operations ran. They leave the per-upload Metal cost and its contribution to the native regression undetermined.

| Animated combat, events per frame except preparation | qa-151 | r2 | r3 | v3 |
| --- | ---: | ---: | ---: | ---: |
| Preparation µs | 0.000 | 36.483 | 2.764 | 1.891 |
| Inline CPU source decode calls | 0.0000 (0) | 0.0000 (0) | 0.0126 (190) | 0.0133 (197) |
| Worker decode calls | 0.0000 (0) | 0.0000 (0) | 0.0362 (551) | 0.0371 (551) |
| Texture-source fallback calls | 0.0000 (0) | 0.0454 (708) | 0.0000 (0) | 0.0000 (0) |
| ImageTexture creates | 0.1224 (1,985) | 0.0336 (524) | 0.0336 (506) | 0.0098 (146) |
| ImageTexture updates | 0.0000 (0) | 0.2400 (3,740) | 0.2273 (3,426) | 0.0000 (0) |
| Texture2DArray creations | 0.0000 (0) | 0.0751 (1,170) | 0.0716 (1,080) | 0.0651 (967) |
| RenderingServer / RD texture creation calls observed | 0.0000 (0) | 0.0000 (0) | 0.0000 (0) | 0.0000 (0) |
| New modeled R8 output wrappers | 0.0000 (0) | 0.0105 (164) | 0.0109 (164) | 0.0110 (163) |
| Preparation worker dispatches | 0.0000 (0) | 0.0000 (0) | 0.0033 (49) | 0.0050 (74) |
| Raster worker dispatches | 0.0000 (0) | 2.0459 (31,879) | 2.0338 (30,657) | 1.7748 (26,359) |

Counts in parentheses are totals. Worker decode calls for r3 come from a separate 15,226-frame resource census with the worker counter enabled. The script-level timers include ImageTexture calls and array uploads. The headless render model counts R8 wrappers. Actual RenderingDevice allocations and upload times require the native run. [R3 resource census](/private/tmp/labyrinth_codex/fel43v3-proof/smoke-r3-resource-counts.log)

| Cohort | Side | Top timed functions, inclusive ms/frame |
| --- | --- | --- |
| combat_animation | qa-151 | `silhouettes._process` 1.321, `silhouettes.sync_coverage` 1.307, `silhouettes._sync_content` 0.941, `rim.coverage` 0.196, `rim._advance_rims` 0.012 |
| combat_animation | r2 | `silhouettes._process` 1.947, `silhouettes.sync_coverage` 1.483, `silhouettes._sync_content` 0.940, `rim._sync_rims` 0.727, `rim._rim_bodies` 0.531, `holes.sample` 0.522, `action.action_source` 0.515, `holes._select_mask` 0.448 |
| combat_animation | r3 | `silhouettes._process` 2.088, `silhouettes.sync_coverage` 1.621, `silhouettes._sync_content` 1.001, `rim._sync_rims` 0.797, `holes.sample` 0.592, `rim._rim_bodies` 0.579, `action.action_source` 0.561, `holes._select_mask` 0.508 |
| combat_animation | v3 | `silhouettes._process` 1.952, `silhouettes.sync_coverage` 1.593, `silhouettes._sync_content` 1.045, `rim._sync_rims` 0.646, `holes.sample` 0.538, `rim._rim_bodies` 0.461, `holes._select_mask` 0.461, `action.action_source` 0.447 |
| combat_idle | qa-151 | `silhouettes._process` 2.501, `silhouettes.sync_coverage` 2.480, `silhouettes._sync_content` 2.022, `rim.coverage` 0.209, `rim._advance_rims` 0.012 |
| combat_idle | r2 | `silhouettes._process` 2.456, `silhouettes.sync_coverage` 2.381, `silhouettes._sync_content` 1.929, `holes.sample` 0.554, `holes._select_mask` 0.477, `holes.refresh` 0.410, `rim._sync_rims` 0.170, `silhouettes.submission_changed` 0.128 |
| combat_idle | r3 | `silhouettes._process` 2.804, `silhouettes.sync_coverage` 2.742, `silhouettes._sync_content` 2.174, `holes.sample` 0.638, `holes._select_mask` 0.549, `holes.refresh` 0.469, `rim._sync_rims` 0.173, `silhouettes.submission_changed` 0.150 |
| combat_idle | v3 | `silhouettes._process` 2.854, `silhouettes.sync_coverage` 2.794, `silhouettes._sync_content` 2.278, `holes.sample` 0.581, `holes._select_mask` 0.499, `holes.refresh` 0.413, `rim._sync_rims` 0.154, `silhouettes.submission_changed` 0.128 |
| combat_targeting | qa-151 | `silhouettes._process` 3.364, `silhouettes.sync_coverage` 3.345, `silhouettes._sync_content` 2.949, `rim.coverage` 0.252, `rim._advance_rims` 0.014 |
| combat_targeting | r2 | `silhouettes._process` 2.957, `silhouettes.sync_coverage` 2.898, `silhouettes._sync_content` 2.566, `holes.sample` 0.547, `holes._select_mask` 0.471, `holes.refresh` 0.398, `silhouettes.submission_changed` 0.095, `rim._sync_rims` 0.093 |
| combat_targeting | r3 | `silhouettes._process` 3.465, `silhouettes.sync_coverage` 3.440, `silhouettes._sync_content` 2.950, `holes.sample` 0.627, `holes._select_mask` 0.535, `holes.refresh` 0.446, `silhouettes.submission_changed` 0.114, `rim._sync_rims` 0.111 |
| combat_targeting | v3 | `silhouettes._process` 3.477, `silhouettes.sync_coverage` 3.456, `silhouettes._sync_content` 3.028, `holes.sample` 0.572, `holes._select_mask` 0.490, `holes.refresh` 0.396, `silhouettes.submission_changed` 0.101, `rim._sync_rims` 0.092 |

[Base raw frames](/private/tmp/labyrinth_codex/fel43v3-proof/smoke-before/base/cpu.jsonl) · [r2 raw frames](/private/tmp/labyrinth_codex/fel43v3-proof/smoke-pinned/r2/cpu.jsonl) · [r3 raw frames](/private/tmp/labyrinth_codex/fel43v3-proof/smoke-pinned/v2r3-pinned/cpu.jsonl) · [v3 raw frames](/private/tmp/labyrinth_codex/fel43v3-proof/smoke-release/v3/cpu.jsonl)

### Repeat attack shared work

The process and pre-draw total below also includes silhouette submission. All values are mean ms/frame. Hole input refresh is included in hole sampling.

| Repeat case | Side | Total | Submission | Coverage sync | Content sync | Rim sync | Hole sampling | Hole input refresh | Live atlas input |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Enemy melee | qa-151 | 0.471 | 0.332 | 0.139 | 0.006 | 0.000 | 0.000 | 0.000 | 0.000 |
| Enemy melee | r2 | 5.863 | 0.363 | 0.142 | 0.007 | 1.046 | 2.699 | 1.927 | 0.065 |
| Enemy melee | r3 | 4.521 | 0.354 | 0.122 | 0.006 | 1.005 | 2.604 | 1.870 | 0.060 |
| Enemy melee | v3 | 4.539 | 0.338 | 0.115 | 0.006 | 0.913 | 2.753 | 1.946 | 0.062 |
| Enemy ranged | qa-151 | 0.456 | 0.295 | 0.161 | 0.006 | 0.000 | 0.000 | 0.000 | 0.000 |
| Enemy ranged | r2 | 6.291 | 0.339 | 0.127 | 0.006 | 1.244 | 2.943 | 2.126 | 0.115 |
| Enemy ranged | r3 | 5.294 | 0.319 | 0.131 | 0.006 | 1.368 | 2.921 | 2.126 | 0.116 |
| Enemy ranged | v3 | 5.043 | 0.325 | 0.124 | 0.006 | 1.199 | 2.875 | 2.080 | 0.112 |
| Three attackers | qa-151 | 0.423 | 0.315 | 0.107 | 0.004 | 0.000 | 0.000 | 0.000 | 0.000 |
| Three attackers | r2 | 4.053 | 0.365 | 0.099 | 0.004 | 1.030 | 1.695 | 1.251 | 0.088 |
| Three attackers | r3 | 3.443 | 0.326 | 0.092 | 0.004 | 0.977 | 1.587 | 1.187 | 0.078 |
| Three attackers | v3 | 3.497 | 0.337 | 0.088 | 0.004 | 0.968 | 1.635 | 1.207 | 0.082 |
| Hero melee | qa-151 | 0.542 | 0.332 | 0.210 | 0.006 | 0.000 | 0.000 | 0.000 | 0.000 |
| Hero melee | r2 | 6.119 | 0.351 | 0.134 | 0.005 | 1.424 | 2.671 | 1.873 | 0.075 |
| Hero melee | r3 | 4.997 | 0.346 | 0.143 | 0.006 | 1.381 | 2.727 | 1.909 | 0.076 |
| Hero melee | v3 | 5.051 | 0.341 | 0.137 | 0.006 | 1.372 | 2.745 | 1.896 | 0.079 |
| Hero ranged | qa-151 | 0.567 | 0.337 | 0.231 | 0.006 | 0.000 | 0.000 | 0.000 | 0.000 |
| Hero ranged | r2 | 6.057 | 0.360 | 0.165 | 0.006 | 1.286 | 2.739 | 1.922 | 0.075 |
| Hero ranged | r3 | 5.223 | 0.343 | 0.140 | 0.006 | 1.293 | 3.042 | 2.174 | 0.077 |
| Hero ranged | v3 | 4.960 | 0.349 | 0.140 | 0.006 | 1.259 | 2.768 | 1.923 | 0.079 |

The CPU targets remain open. V3 adds 1.197 ms/frame mean and 6.283 ms p95 on animated smoke and 3.074–4.587 ms/frame across the repeat cases. Exact hole sampling takes 1.635–2.875 ms/frame in those repeat cases, with 1.207–2.080 ms inside input refresh. An authoritative renderer change signal would give a way to recover part of that refresh cost while observing late writes. Rim synchronization still takes 0.913–1.372 ms/frame and a more complete dependency index could recover part of that. The smoke route also still creates exact content-mask arrays as their geometry changes. The cache already reuses recurring textures. Moving more of these uploads to board entry would require knowing the later overlap geometry exactly.

### Smoke proof

- `FEL43 PREP_BUDGET frames=19482 active=221 max_usec=523 max_call_usec=523 stage=actor over=0 PASS`
- `CAP09 ROUTE: PASS (5 chapters, 28 witnesses)`
- `CAP09 TIMING: PASS (5 performance windows, 15 cohorts, 421 sections)`
- `FEL43 SMOKE_ACTION_BYTES masks=2049 changed=0 PASS`
- 182 modeled trace lines reported `gpu_reads=0 async_reads=0`.

[Release smoke report](/private/tmp/labyrinth_codex/fel43v3-proof/smoke-release.log) · [Runner and trace](/private/tmp/labyrinth_codex/fel43v3-proof/smoke-release/v3/godot.log)


### Focused proof

| Result line | Log or capture |
| --- | --- |
| `FEL43 PREP_BUDGET frames=2915 active=329 max_usec=744 max_call_usec=744 stage=actor over=0 PASS` | [Paced motion](/private/tmp/labyrinth_codex/fel43v3-proof/motion-release.log) |
| `FEL43 MOTION_ACTION_BYTES cases=18 masks=576 changed_cases=0 PASS` | [Motion mask archive](/private/tmp/labyrinth_codex/fel43v3-proof/motion-release/v3/motion.json) |
| `FEL43 CLIP_ACTION batches=7 frames=33284 changed=0 PASS` | [Clip batches](/private/tmp/labyrinth_codex/fel43v3-proof/action-clips-final.log) |
| `FEL37 PIXELS takes=90 changed=0 scope=modeled_rest galleries=68` | [Modeled rest captures](/private/tmp/labyrinth_codex/fel43v3-proof/rest-release/proof.log) |
| `FEL43 R1_REVIEW checks=15 failures=0 PASS` and `FEL43 R2_REVIEW checks=3 failures=0 PASS` | [Scheduling and raster regressions](/private/tmp/labyrinth_codex/fel43v3-proof/round-regressions-delivered.log) |
| `FEL43 V2_HARDENING checks=3 failures=0 PASS` and `FEL43 V2R1_REPRO checks=3 failures=0 PASS` | [V2](/private/tmp/labyrinth_codex/fel43v3-proof/v2_hardening.log) · [V2R1](/private/tmp/labyrinth_codex/fel43v3-proof/v2r1_repros.log) |
| `FEL43 V2R1_R8_POOL bound_wait=true size_match=true reused=true spare_texels=256 drained=true PASS` | [R8 pool](/private/tmp/labyrinth_codex/fel43v3-proof/v2r1_pool_probe.log) |
| `FEL43 V2R2_REPRO checks=5 failures=0 PASS` and `FEL43 V2R3_REPRO checks=6 failures=0 PASS` | [V2R2](/private/tmp/labyrinth_codex/fel43v3-proof/v2r2_repros-delivered.log) · [V2R3](/private/tmp/labyrinth_codex/fel43v3-proof/v2r3_repros-delivered.log) |
| `FEL38 SAME_FRAME headless_samples=12 mismatches=0 PASS` in both cases | [Standard](/private/tmp/labyrinth_codex/fel43v3-proof/same-frame-standard-delivered.log) · [Recent idle](/private/tmp/labyrinth_codex/fel43v3-proof/same-frame-recent-delivered.log) |
| `FEL38 GATE_ARCHIVE cases=17 PASS` | [Gate archive](/private/tmp/labyrinth_codex/fel43v3-proof/gate-archive.log) |
| `FEL43 FIRST_TAKE_DRY cases=17 capture_paths=2 files=fel43-dragon_move.png,fel43-enemy_turn.png pixel_readback=deferred PASS` | [Dry-run log](/private/tmp/labyrinth_codex/fel43v3-proof/first-take.log) · [Fixture receipt](/private/tmp/labyrinth_codex/fel43v3-proof/first-take/fixture.log) |
| `FEL43 ACTION_BOUNDARIES trials=2048 changed=0 PASS` and `FEL43 ALPHA_TABLE format=RGBA8 values=256 mismatches=0 PASS` | [Boundaries](/private/tmp/labyrinth_codex/fel43v3-proof/action-clips-final/boundaries.log) · [Alpha table](/private/tmp/labyrinth_codex/fel43v3-proof/alpha_table_probe.log) |
| `PASS: Rules text lint (16 existing hits)` | [Rules text](/private/tmp/labyrinth_codex/fel43v3-proof/rules-text.log) |

The temporary diagnostics are `v3_review_probe.gd`, `v3_motion_probe.py`, the smoke probe and clock, and compatibility adjustments to the older CPU mounts. The smoke instrumentation runs in temporary overlays. The shipped recorder, native motion harness and renderer proof contracts are unchanged. The macOS dummy backend emitted the existing certificate diagnostic.

### Chosen defaults

- A 350 µs cooperative main-thread slice with 650 µs of headroom inside the 1,000 µs preparation budget. Decode batches contain at most 12 jobs and use the existing limit of two workers.
- Unbound PNG/import jobs begin with a 256 KiB image estimate plus space for the sampler bytes. Continuation drawing checks the deadline every 16 authored texels.
- The per-room content-mask texture history retains up to 8 MiB. Small paint tables use up to 16 uniform rows.
- The review witness polls for up to 120 frames with a 10,000 µs standalone decode-drive deadline.

### Proof for the design owner

Run the native smoke timings against the two archived qa-151 takes. Run the trace separately. The motion launcher creates its depth-4 Vaeloryx inspection fixture and records the receipt in `motion/fixture.log`.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-43 &&
out="$(mktemp -d /private/tmp/labyrinth_codex/fel43-v3-native.XXXXXX)"
base=/private/tmp/labyrinth_codex/fel43-v2r3-native/smoke

tools/fel43/native.sh ../qa-151 ../fel-38 "$out/motion"
for round in 1 2; do
  LABYRINTH_CEL_LOOK=all python3 tools/smoke_recording/record.py \
    --out "$out/smoke$round" --compare "$base/base$round"
done
LABYRINTH_FEL43_TRACE=1 LABYRINTH_CEL_LOOK=all \
  python3 tools/smoke_recording/record.py --out "$out/smoke-trace"

/Users/borgerding/workspace/Labyrinth.worktrees/peer-benchmark/spec/peer_benchmark/director_tools/fel43_realtime_probe.sh \
  "$out/motion/fixture.log" fel43-v3-realtime

FEL37_TASK_ID=fel-43 FEL37_REFERENCE_REV=909115cb6 FEL37_REFERENCE_WORKTREE=../fel-38 \
  tools/fel37/native.sh ../qa-151 "$out/short" --short

python3 tools/visual_probe_runner.py tools/fel38/same_frame.gd --task-id fel-43 --no-headless \
  --display-driver macos --audio-driver Dummy --rendering-method mobile --rendering-driver metal \
  --expect-size 1920x1080 --proof-contract tools/fel38/same_frame_contract.json \
  --result-manifest "$out/same-frame-metal.json"

python3 tools/visual_probe_runner.py tools/fel38/same_frame.gd --task-id fel-43 --no-headless \
  --display-driver macos --audio-driver Dummy --rendering-method gl_compatibility --rendering-driver opengl3_angle \
  --expect-size 1920x1080 --proof-contract tools/fel38/same_frame_contract.json \
  --result-manifest "$out/same-frame-compatibility.json"

python3 tools/visual_probe_runner.py tools/fel38/same_frame.gd --task-id fel-43 --no-headless \
  --display-driver macos --audio-driver Dummy --rendering-method mobile --rendering-driver metal \
  --expect-size 1920x1080 --proof-contract tools/fel38/same_frame_contract.json \
  --result-manifest "$out/same-frame-recent-idle.json" -- --recent-idle
```

There are no `TODO_DESIGN` placeholders. Native shader output, crash and error counts, recording speed and frame-time thresholds await the design owner's runs.


## V2 fix round 3 · Worker preparation and CPU sources

### 1. Source pixels

The board decodes the authored CPU source using the AssetLoader cel/raw order and the imported CPU payload when needed in an export. It keeps gear rest bakes on their existing CPU images. The continuation generator exposes its derived CPU image on the same Texture2D it already creates. It uses the existing recipe and reads the same donor and recipient bytes. The shared import reader accepts monochrome payloads for these two callers. This covered the 152 sampled runtime continuations without a file path and 32 monochrome imports previously missing in the release staging probe.

| Cel mode | Texture instances | Exact full images | Alpha differences | RGB differences | Fallbacks |
|---|---:|---:|---:|---:|---:|
| All | 2,417 | 2,417 | 0 | 0 | 0 |
| Off | 2,417 | 2,417 | 0 | 0 | 0 |

The census enumerates roster rigs, Hero gear, both facings and authored clips. It compares decoded CPU images to dummy-backend `get_image()`, including format, dimensions and data. The release-template staging check also booted the exported binary and reported `FEL43 EXPORT_CPU unit_paths=2872 raw=2801 off_import_fallbacks=0 failures=0`. The production unit fallback list is empty in both checks. An unknown runtime texture on an RD renderer requests an asynchronous readback, then invalidates its owner's coverage when bytes arrive. An action using a pending fallback keeps available rest coverage until the source can be captured. Compatibility and headless keep the synchronous fallback. Asynchronous GPU bytes, real native frame time and native `gpu_reads=0` remain unmeasured in this sandbox.

[Cel All census](/private/tmp/labyrinth_codex/fel43v2r3-proof/buffer-identity-all.log) · [Cel Off census](/private/tmp/labyrinth_codex/fel43v2r3-proof/buffer-identity-off.log) · [Release boot](/private/tmp/labyrinth_codex/fel43v2r3-proof/export-monochrome.log) · [Release source check](/private/tmp/labyrinth_codex/fel43v2r3-proof/export-monochrome/launch.log)

The smoke trace attributed anonymous transition textures to the flipped door and its opening frames. The occlusion painter exposes exact CPU copies using the existing orientation, frame regions and placement, and the fill atlas uses the same CPU source pipeline. The painter refreshes coverage and invalidates the fill atlas when an asynchronous fallback arrives. Both cel modes reported `FEL43 DOOR_CPU checked=17 exact=17 PASS`. [Door attribution](/private/tmp/labyrinth_codex/fel43v2r3-proof/fallback-names.log) · [Cel All door witness](/private/tmp/labyrinth_codex/fel43v2r3-proof/door-cpu-all.log) · [Cel Off door witness](/private/tmp/labyrinth_codex/fel43v2r3-proof/door-cpu-off.log)

### 2. Preparation and first attack

Board-entry preparation registers the typed roster, scans both facing trees, and queues the authored rest and clip-selected variants alongside bound sources. Gear swaps and arrivals re-enter the same queue. Worker jobs decode sources, copy their sampler bytes, and build UV topology and opacity proofs from snapshots. The main thread takes only completed batches and suspends hand-off during a submitted attack, including reduced-motion shots. A source needed before preparation finishes decodes inline from CPU files and still uses the same submitted frame. The forced draw and frame queue retain round 2 behavior.

The comparison below uses headless instrumented `145f17352` and this worktree with fixed simulation frames. Native reads come from the owner's round 2 clone, counted at the corresponding first attack frame. All seven headless starts had zero inline source reads, UV classifications and viewport index builds. They also had zero prefix, R8 pool miss, RD allocation, uniform and pipeline events. The first pose builds once on both versions. Counts for topology and UV are operations/µs. The other timings are ms.

| Attack | Frame | Round 2 Metal reads count/ms | Headless topology before → after | Headless UV before → after | Build before → after | Capture before → after | Timed callbacks before → after |
|---|---:|---:|---|---|---|---|---|
| Hero melee | 0 | 10/4.562 | 0/0 → 0/0 | 0/0 → 0/0 | 1.802 → 1.856 | 2.030 → 2.072 | 5.783 → 5.508
| Hero ranged | 0 | 23/5.679 | 0/0 → 0/0 | 0/0 → 0/0 | 2.475 → 2.923 | 2.817 → 3.248 | 7.396 → 7.433
| Enemy melee | 0 | 2/1.758 | 1/75 → 0/0 | 0/0 → 0/0 | 2.405 → 2.500 | 2.716 → 2.817 | 5.896 → 5.558
| Enemy ranged | 0 | 1/0.959 | 1/458 → 0/0 | 0/0 → 0/0 | 3.268 → 1.838 | 4.145 → 2.289 | 7.520 → 5.271
| Three attackers | 0 | 2/2.526 | 1/85 → 0/0 | 0/0 → 0/0 | 2.555 → 2.537 | 2.912 → 2.796 | 6.578 → 5.664
| Three attackers | 36 | 1/0.533 | 1/387 → 0/0 | 0/0 → 0/0 | 3.181 → 1.878 | 4.027 → 2.314 | 8.389 → 5.941
| Three attackers | 72 | 1/0.598 | 0/0 → 0/0 | 0/0 → 0/0 | 2.045 → 2.082 | 2.331 → 2.352 | 6.218 → 5.874

All repeat starts had zero owner-observed Metal readbacks on round 2 and zero headless source, topology, UV, and raster build events across both versions. Dummy ImageTexture creates from attack rows remained on melee enemy starts, ranged enemy starts, and sequence starts at 2, 2, 2, 4 and 2 respectively, with the same counts on repeats.

| Repeat attack | Frame | Capture ms before → after | Timed callbacks ms before → after |
|---|---:|---|---|
| Hero melee | 0 | 0.225 → 0.228 | 3.517 → 3.626
| Hero ranged | 0 | 1.145 → 0.361 | 8.580 → 4.616
| Enemy melee | 0 | 0.300 → 0.325 | 3.012 → 3.132
| Enemy ranged | 0 | 0.508 → 0.533 | 3.783 → 3.976
| Three attackers | 0 | 0.291 → 0.305 | 3.231 → 3.570
| Three attackers | 36 | 0.511 → 0.585 | 4.295 → 4.122
| Three attackers | 72 | 0.277 → 0.330 | 3.570 → 3.918

The Gaoler's first pose improved from 4.145 to 2.289 ms alone and from 4.027 to 2.314 ms in sequence in the fixed-frame take. Six of seven captures met 3 ms there. Hero ranged measured 3.248 ms. All seven paced captures met 3 ms, peaking at 2.949 ms. The paced callback sums ranged from 5.249 to 7.024 ms. The fixed-frame callback sums measured 5.271–7.433 ms, above the 5 ms target. A genuine first pose still rasterizes. The repeat witnesses put shared callback work at roughly 3–4 ms before first-pose rasterization. Reducing its input refresh and silhouette submission work would address the remaining fixed-frame excess of roughly 0.3–2.4 ms.

[Round 2 headless](/private/tmp/labyrinth_codex/fel43v2r3-proof/before.log) · [Round 3 headless and mask bytes](/private/tmp/labyrinth_codex/fel43v2r3-proof/buffer-motion.log) · [Paced diagnostic](/private/tmp/labyrinth_codex/fel43v2r3-proof/buffer-paced-motion.log) · [Round 2 Metal reads](/private/tmp/labyrinth_codex/fel43-v2r2-reads/runner.log)

The paced motion fixture's seven board entries finished in 32, 14, 26, 29, 25, 29 and 28 frames in harness order. The corresponding actor counts were 5, 3, 5, 5, 5, 5 and 5. The full-room witnesses completed within the 45-frame gate, including the Vaeloryx fixture.

| Renderer in the room witness | Bound images | Bound decoded bytes |
|---|---:|---:|
| Hero | 48 | 452,512 |
| Warden | 32 | 362,340 |
| Crawler | 30 | 357,216 |
| Chainbound Gaoler | 73 | 686,304 |
| Gloam Stalker, per renderer | 52 | 770,096 |
| Craghide Guardian | 22 | 446,512 |
| Vaeloryx | 30 | 556,912 |

| Full room | Unique bound images | Bound decoded bytes | Cache payload with declared variants | Completion frames |
|---|---:|---:|---:|---:|
| Hero, five enemies and Craghide | 257 | 3,074,980 | 5,936,080 | 40 |
| Hero, five enemies and Vaeloryx | 265 | 3,185,380 | 6,046,480 | 36 |

The two Gloam Stalkers share their images. Each room recorded zero retained entries or bytes after exit. The 32 MiB bound held both rooms.

[Motion preparation by fixture](/private/tmp/labyrinth_codex/fel43v2r3-proof/buffer-paced-motion/godot.log) · [Guardian room](/private/tmp/labyrinth_codex/fel43v2r3-proof/buffer-room-guardian.log) · [Dragon room](/private/tmp/labyrinth_codex/fel43v2r3-proof/buffer-room-dragon.log)

### 3. Review findings

- The normal untyped player record now registers the Hero on entry. The rear first shot went from 22 inline source entries in the repro to zero.
- The reduced-motion `shoot` witness leaves the pending unrelated Crawler work untouched on the attack frame.
- Storm Capacitor warms `column_glow_2.png` before Arc Lash at phase 0.30.
- A queued viewport reparent is rejected before another renderer can gain ownership.
- A scan of 60,000 synthetic children yielded after 650 µs with three cursor entries. The baseline indexed all children in one 4,520 µs step.
- A debug pooled R8 texture with a reference held by a copied material under another sampler name is retired and replaced. Release reuse retains the previous rule.

`FEL43 V2R3_REPRO checks=6 failures=6 FAIL` on `145f17352`. `FEL43 V2R3_REPRO checks=6 failures=0 PASS` on the working tree. [Baseline](/private/tmp/labyrinth_codex/fel43v2r3-proof/repros-before.log) · [Working repro](/private/tmp/labyrinth_codex/fel43v2r3-proof/final-v2r3_repros.log)

### Focused proof

| Result line | Log or capture path |
|---|---|
| `FEL43 V2R1_MOTION_BYTES cases=18 masks=576 changed_archives=0 PASS` | [Motion take](/private/tmp/labyrinth_codex/fel43v2r3-proof/buffer-motion.log) |
| `FEL43 CLIP_ACTION batches=7 frames=33284 changed=0 PASS` | [Clip batches](/private/tmp/labyrinth_codex/fel43v2r3-proof/working-clips.log) |
| `FEL37 PIXELS takes=90 changed=0 scope=modeled_rest galleries=68` | [Modeled rest captures](/private/tmp/labyrinth_codex/fel43v2r3-proof/fel37/proof.log) |
| `FEL43 R1_REVIEW checks=15 failures=0 PASS` | [R1](/private/tmp/labyrinth_codex/fel43v2r3-proof/final-regressions.log) |
| `FEL43 R2_REVIEW checks=3 failures=0 PASS` | [R2](/private/tmp/labyrinth_codex/fel43v2r3-proof/final-regressions.log) |
| `FEL43 V2_HARDENING checks=3 failures=0 PASS` | [V2](/private/tmp/labyrinth_codex/fel43v2r3-proof/final-regressions.log) |
| `FEL43 V2R1_REPRO checks=3 failures=0 PASS` | [V2R1](/private/tmp/labyrinth_codex/fel43v2r3-proof/prior-repros.log) |
| `FEL43 V2R1_R8_POOL bound_wait=true size_match=true reused=true spare_texels=256 drained=true PASS` | [R8 pool](/private/tmp/labyrinth_codex/fel43v2r3-proof/final-v2r1_pool_probe.log) |
| `FEL43 V2R2_REPRO checks=5 failures=0 PASS` | [V2R2](/private/tmp/labyrinth_codex/fel43v2r3-proof/final-v2r2_repros.log) |
| `FEL38 SAME_FRAME headless_samples=12 mismatches=0 PASS`, both modes | [Standard](/private/tmp/labyrinth_codex/fel43v2r3-proof/final-same-frame.log) · [Recent](/private/tmp/labyrinth_codex/fel43v2r3-proof/final-same-frame-recent.log) |
| `FEL38 GATE_ARCHIVE cases=17 PASS` | [Archive](/private/tmp/labyrinth_codex/fel43v2r3-proof/gate-archive.log) |
| `FEL43 FIRST_TAKE_DRY cases=17 capture_paths=2 files=fel43-dragon_move.png,fel43-enemy_turn.png pixel_readback=deferred PASS` | [First take](/private/tmp/labyrinth_codex/fel43v2r3-proof/first-take.log) |
| `FEL43 ACTION_BOUNDARIES trials=2048 changed=0 PASS` | [Action boundaries](/private/tmp/labyrinth_codex/fel43v2r3-proof/working-clips.log) |
| `FEL43 ALPHA_TABLE format=RGBA8 values=256 mismatches=0 PASS` | [Alpha table](/private/tmp/labyrinth_codex/fel43v2r3-proof/final-alpha_table_probe.log) |
| `EXPORT_SMOKE RESULT: PASS (77.16 seconds)` | [Release export](/private/tmp/labyrinth_codex/fel43v2r3-proof/export-monochrome.log) |
| `PASS: Rules text lint (16 existing hits)` | [Rules text lint](/private/tmp/labyrinth_codex/fel43v2r3-proof/rules-text.log) |

The final smoke dry-run completed `CAP09 ROUTE: PASS (5 chapters, 28 witnesses)` and `FEL43 SMOKE_ACTION_BYTES masks=1687 changed=0 PASS`. Its preparation result was `FEL43 PREP_BUDGET frames=18884 active=199 max_usec=1726 max_reads=0 over=3 FAIL`. All three overages were in combat animation. The largest spent 1,437 µs in item preparation. Earlier isolated takes recorded nine overages at 2,669 µs before moving the sampler bytes to workers and one overage at 1,093 µs after that move. The 1 ms maximum remains unmet.

| Smoke cohort | Frames | Total timed sections mean ms | Total timed sections p95 ms |
|---|---:|---:|---:|
| Combat animation | 14,227 | 3.353 | 23.029 |
| Combat idle | 1,193 | 3.274 | 28.935 |
| Combat targeting | 295 | 4.010 | 32.439 |

The cohort values include regular painter activity and come from the instrumented dummy-backend route. The final source trace recorded zero synchronous and zero asynchronous reads over the full route. The comparison consumed the same submissions for both painter versions. The preceding take recorded 85 synchronous dummy reads from the generated door textures. [Final smoke results](/private/tmp/labyrinth_codex/fel43v2r3-proof/door-smoke.log) · [Per-frame smoke data](/private/tmp/labyrinth_codex/fel43v2r3-proof/door-smoke/v2r3/cpu.jsonl) · [Earlier budget take](/private/tmp/labyrinth_codex/fel43v2r3-proof/buffer-smoke.log)

The round 3 diagnostic entry points are `v2r3_frame0.py`, `v2r3_identity.gd`, `v2r3_export.py`, `v2r3_repros.gd`, and `v2r3_atlas_witness.gd`. Instrumentation runs in temporary copies through the task-local Godot runner. No new permanent test modules or `TODO_DESIGN` fields were added.

```bash
out="$(mktemp -d /private/tmp/labyrinth_codex/fel43-v2r3.XXXXXX)"
tools/fel43/native.sh ../qa-151 ../fel-38 "$out/fixture" --dry-run
fixture="$(python3 tools/fel36/native_media.py fixture "$out/fixture/fixture.log")"
LABYRINTH_CEL_LOOK=all python3 tools/fel43/v2r3_frame0.py "$out/baseline" "$fixture"
LABYRINTH_CEL_LOOK=all python3 tools/fel43/v2r3_frame0.py "$out/working" "$fixture" \
  --working --compare "$out/baseline/motion.json"
LABYRINTH_CEL_LOOK=all python3 tools/fel43/v2r3_frame0.py "$out/paced" "$fixture" --working --paced
LABYRINTH_CEL_LOOK=all python3 tools/fel43/smoke_probe.py "$out/smoke" v2r3 --compare
```

### Chosen defaults

- Two low-priority workers at most, with up to 24 decode or UV jobs per batch.
- 600 µs cooperative main-thread slice, with 400 µs headroom within the existing 1 ms budget. An individual call or OS descheduling can consume the headroom.
- The existing 32 MiB source-image cap stays in use. The room probe paces at 60 Hz. The 60,000-child tree exists only in the synthetic binding-scan repro.

## V2 fix round 2 · First-attack preparation

### 1. Preparation and decoded bytes

The board schedules actors from its combat roster, including actors whose rims are hidden. The source read queue and the UV queue share a per-frame budget. Enemy work starts with the facing toward the hero. The other facing follows once the active facings have had their turn. A changed facing hint reprioritizes unfinished work. Hero gear changes and tree or texture binding changes queue preparation again. Attack frames defer background reads, and an action that arrives early completes its capture inline.

UV preparation uses the original triangle texel bounds and order. Native Image queries replace the prefix tables. The opacity proof checks the alpha bytes for 254, which Godot's alpha detector classifies as opaque. The ordered worker merge and same-frame pose capture still run for a new pose. In the compute backend, a stepped or recent-idle source reserves its unphased R8 output and bindings before the first write. The first actual write still uses the submitted pose.

| Renderer in the room witness | Prepared images | Decoded bytes |
|---|---:|---:|
| Hero | 48 | 452,512 |
| Warden | 32 | 362,340 |
| Crawler | 30 | 357,216 |
| Chainbound Gaoler | 73 | 686,304 |
| Gloam Stalker, per renderer | 52 | 770,096 |
| Craghide Guardian | 22 | 446,512 |
| Vaeloryx | 30 | 556,912 |
| Hero, five enemies and Craghide | 257 unique | 3,074,980 |
| Hero, five enemies and Vaeloryx | 265 unique | 3,185,380 |

The two Stalkers share their 52 entries. Both room takes reached zero images and bytes after actor exit. The existing 32 MiB decoded-image bound held both rooms. [Room logs](/private/tmp/labyrinth_codex/fel43v2r2-proof)

### 2. Review fixes

- Gear and rig changes reconcile the owner's bindings and release decoded source entries without another owner. War Maul and Ward Kite left two stale images on `450a9a03c` and zero after the fix.
- Attack rows use body z, parent index and sibling index. Props retain their original source-order slots.
- The live walk atlas polls the same coverage revision as the action rim. A held walk changed revision from 1 to 2 when its alpha changed.
- Raster stamps retain the indexed ancestry and CanvasLayer state. A sprite reparented under a translucent parent changed revision from 1 to 2 with the same flat traversal order. The interleaved held-raster witness measured 84.608–87.774 µs per refresh on the baseline and 86.983–87.653 µs on the working tree. [Ancestry timing](/private/tmp/labyrinth_codex/fel43v2r2-proof/ancestry-cost.log)
- The search found zero production copies of the managed hole materials in `scripts/` and `scenes/`. A debug check looks for other in-tree consumers when a returned pooled texture still has external references. A duplicated material was detected and clearing its canvas consumer removed the witness.

The five witnesses produced `FEL43 V2R2_REPRO checks=5 failures=5 FAIL` on `450a9a03c` and `FEL43 V2R2_REPRO checks=5 failures=0 PASS` after these fixes. [Baseline repro](/private/tmp/labyrinth_codex/fel43v2r2-proof/repros-before.log) · [Working repro](/private/tmp/labyrinth_codex/fel43v2r2-proof/repros-final.log)

### Frame-0 attribution

The headless motion takes used the 60 Hz crowded fixture. Sequence frames 0, 36 and 72 are the starts of the three attacks. The two rows per attack and frame show first versus repeat. Counts below are operations and microseconds. Decode additionally shows bytes. Baseline timings include the original native Image fetch calls against the dummy backend. The driver performs no hardware readback, RD allocation, pipeline creation or uniform-set creation in this model.

| Attack | Take | Frame | Decodes count/bytes/µs, before → after | UV count/µs, before → after | Prefix count/µs, before → after | Topology count/µs, before → after | R8 pool miss count/µs, before → after | ImageTexture count/µs, before → after |
|---|---|---:|---|---|---|---|---|---|
| Hero melee | first | 0 | 22/171676/13 → 0/0/0 | 5/4288 → 0/0 | 5/1267 → 0/0 | 5/1392 → 0/0 | 0/0 → 0/0 | 0/0 → 0/0 |
| Hero melee | repeat | 0 | 0/0/0 → 0/0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 0/0 → 0/0 |
| Hero ranged | first | 0 | 22/181212/14 → 0/0/0 | 11/9022 → 0/0 | 11/2375 → 0/0 | 11/2826 → 0/0 | 0/0 → 0/0 | 0/0 → 0/0 |
| Hero ranged | repeat | 0 | 0/0/0 → 0/0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 0/0 → 0/0 |
| Enemy melee | first | 0 | 15/180764/12 → 0/0/0 | 5/7590 → 0/0 | 5/1723 → 0/0 | 5/2792 → 1/55 | 0/0 → 0/0 | 2/4 → 2/2 |
| Enemy melee | repeat | 0 | 0/0/0 → 0/0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 2/3 → 2/4 |
| Enemy ranged | first | 0 | 37/339036/25 → 0/0/0 | 37/18695 → 0/0 | 37/8118 → 0/0 | 37/4434 → 1/373 | 1/2 → 0/0 | 2/3 → 2/2 |
| Enemy ranged | repeat | 0 | 0/0/0 → 0/0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 2/5 → 2/3 |
| Three attackers | first | 0 | 15/180764/8 → 0/0/0 | 5/7646 → 0/0 | 5/1823 → 0/0 | 5/2633 → 1/73 | 0/0 → 0/0 | 2/3 → 2/4 |
| Three attackers | first | 36 | 37/339036/24 → 0/0/0 | 37/18863 → 0/0 | 37/8300 → 0/0 | 37/4406 → 1/356 | 1/1 → 0/0 | 4/6 → 4/5 |
| Three attackers | first | 72 | 15/184036/11 → 0/0/0 | 8/6880 → 0/0 | 8/1491 → 0/0 | 8/2345 → 0/0 | 0/0 → 0/0 | 2/4 → 2/4 |
| Three attackers | repeat | 0 | 0/0/0 → 0/0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 2/5 → 2/4 |
| Three attackers | repeat | 36 | 0/0/0 → 0/0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 4/7 → 4/4 |
| Three attackers | repeat | 72 | 0/0/0 → 0/0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 0/0 → 0/0 | 2/4 → 2/4 |

The viewport input index recorded zero rebuilds on the listed frames before and after. The ImageTexture creates also occur on repeats and come from changing attack-row payloads. The number and cost of actual native GPU allocations and uniform sets still need the owner’s capture.

| Attack | Take | Frame | Raster builds, before → after | Raster build ms, before → after | ActionRaster capture ms, before → after | All timed callbacks ms, before → after |
|---|---|---:|---:|---:|---:|---:|
| Hero melee | first | 0 | 1 → 1 | 6.074 → 1.776 | 7.682 → 1.978 | 11.449 → 5.610 |
| Hero melee | repeat | 0 | 0 → 0 | 0.000 → 0.000 | 0.233 → 0.222 | 3.556 → 3.615 |
| Hero ranged | first | 0 | 1 → 1 | 11.251 → 2.323 | 14.326 → 2.623 | 18.645 → 6.771 |
| Hero ranged | repeat | 0 | 0 → 0 | 0.000 → 0.000 | 0.536 → 0.378 | 4.435 → 4.035 |
| Enemy melee | first | 0 | 1 → 1 | 9.808 → 2.940 | 12.816 → 3.225 | 16.253 → 6.411 |
| Enemy melee | repeat | 0 | 0 → 0 | 0.000 → 0.000 | 0.283 → 0.295 | 2.933 → 3.165 |
| Enemy ranged | first | 0 | 1 → 1 | 20.392 → 3.215 | 25.314 → 4.030 | 28.750 → 7.635 |
| Enemy ranged | repeat | 0 | 0 → 0 | 0.000 → 0.000 | 0.559 → 0.540 | 3.886 → 3.735 |
| Three attackers | first | 0 | 1 → 1 | 9.801 → 2.933 | 12.604 → 3.264 | 15.879 → 6.553 |
| Three attackers | first | 36 | 1 → 1 | 20.676 → 3.161 | 25.515 → 3.952 | 29.372 → 7.937 |
| Three attackers | first | 72 | 1 → 1 | 8.906 → 2.000 | 11.468 → 2.247 | 15.285 → 5.905 |
| Three attackers | repeat | 0 | 0 → 0 | 0.000 → 0.000 | 0.356 → 0.274 | 3.399 → 3.196 |
| Three attackers | repeat | 36 | 0 → 0 | 0.000 → 0.000 | 0.549 → 0.531 | 4.008 → 4.032 |
| Three attackers | repeat | 72 | 0 → 0 | 0.000 → 0.000 | 0.341 → 0.272 | 4.072 → 3.593 |

The raster still builds the first submitted pose once. A prepared image whose UV proof has not finished can use the same ordered worker with its full triangle list. This keeps the first capture exact without running the classifier on that frame. Subsequent captures reuse the existing replay when the input stamp matches.

[Baseline frame trace](/private/tmp/labyrinth_codex/fel43v2r2-proof/before-parts.log) · [Working frame trace](/private/tmp/labyrinth_codex/fel43v2r2-proof/final-motion.log)

### Smoke route

The instrumented dry route compares action bytes to r3 on the same frame. The callback timings in its parity take include that second painter. Earlier timing-only comparators are shown separately because the route advances on wall time.

| Cohort | v2r1 timing-only mean/p95 ms | v2r2 parity take mean/p95 ms |
|---|---:|---:|
| `combat_animation` | 2.402 / 9.069 | 3.272 / 21.996 |
| `combat_idle` | 2.920 / 27.886 | 2.937 / 27.134 |
| `combat_targeting` | 3.735 / 30.155 | 3.384 / 29.073 |

```text
FEL43 PREP_BUDGET frames=19380 active=1306 max_usec=749 max_reads=1 over=0 PASS
FEL43 SMOKE_ACTION_BYTES masks=1763 changed=0 PASS
```

[Smoke samples and byte archive](/private/tmp/labyrinth_codex/fel43v2r2-proof/final-smoke/v2r2/cpu.jsonl) · [Smoke log](/private/tmp/labyrinth_codex/fel43v2r2-proof/final-smoke.log)

The preparation trace peaked at 2,560 µs with 22 overruns after the tiled UV work, before topology indexing yielded between batches. The final trace peaked at 749 µs across 19,380 sampled frames, with a maximum of one read.

### Open performance checks

The 3 ms headless capture target remains open. Four of the five first-play cases were at 1.978–3.264 ms at frame 0. The Gaoler was at 4.030 ms alone and 3.952 ms at frame 36 in the sequence. The complete timed callbacks took 5.610–7.937 ms on the sampled first attacks. The Gaoler still had one topology completion per first attack, taking 0.356–0.373 ms. The whole raster build took up to 3.215 ms. Native Metal maximums and actual GPU costs remain for the real-time run.

Earlier registration could move the measured 0.36–0.37 ms of remaining Gaoler topology work into room preparation. Completing the optional UV proof before the Gaoler starts could cover the remaining gap. A fully classified prototype measured about 2.5 ms for that capture, roughly 1.5 ms below the final outlier in a separate take. Applying either earlier would require a hook where renderers and assets are assembled.

### Focused proof

```text
FEL43 V2R1_MOTION_BYTES cases=18 masks=576 changed_archives=0 PASS
FEL43 ACTION_BOUNDARIES trials=2048 changed=0 PASS
FEL43 CLIP_ACTION batches=7 frames=33284 changed=0 PASS
FEL37 PIXELS takes=90 changed=0 scope=modeled_rest galleries=68
FEL43 V2R2_REPRO checks=5 failures=0 PASS
FEL43 V2_HARDENING checks=3 failures=0 PASS
FEL43 R1_REVIEW checks=15 failures=0 PASS
FEL43 R2_REVIEW checks=3 failures=0 PASS
FEL43 V2R1_REPRO checks=3 failures=0 PASS
FEL43 V2R1_R8_POOL bound_wait=true size_match=true reused=true spare_texels=256 drained=true PASS
FEL38 SAME_FRAME headless_samples=12 mismatches=0 PASS
FEL38 SAME_FRAME headless_samples=12 mismatches=0 PASS
FEL38 GATE_ARCHIVE cases=17 PASS
FEL43 FIRST_TAKE_DRY cases=17 capture_paths=2 files=fel43-dragon_move.png,fel43-enemy_turn.png pixel_readback=deferred PASS
FEL43 ALPHA_TABLE format=RGBA8 values=256 mismatches=0 PASS
FEL43 PREP_ALPHA_QUERIES values=256 mismatches=0 PASS
PASS: Rules text lint (16 existing hits)
```

The two SAME_FRAME lines are the standard and recent takes. The clip log lists all seven batch receipts. The rest proof rendered both sides headless using `../fel-38` for the reference. Motion, smoke, and rest archives are recorded beside the corresponding logs. [Proof directory](/private/tmp/labyrinth_codex/fel43v2r2-proof)

### Chosen defaults

- The scheduler uses 650 µs of cooperative work in a 1,000 µs CPU allowance, with 350 µs reserved for indivisible calls. R8 jobs need another 150 µs of room in the slice before they can start. One source read and one reserved output may start per process frame.
- UV validation checks the clock every 64 coordinates and each 32 × 32 texel tile. Topology work checks the clock every 32 polygon groups or triangle indices. The room diagnostic allows 1,200 frames for the queue to drain. The existing 32 MiB decoded-image bound is sufficient for both measured room fixtures.

`TODO_DESIGN` placeholders: none. Tool-only diagnostics are `v2r2_frame0.py` and `v2r2_repros.gd`, with the smoke timing hook applied to the temporary project by `smoke_probe.py`.

## V2 fix round 1 · Same-frame consumers and source lifetime

### 1. Remaining cost

Every one of the 2,726 forced acting views in v2 animated combat fed a fresh full-resolution rim-hole compute. The quarter-scale CPU raster drives coverage and hysteresis. The rim shader reads the full-resolution hole topology, and the two body atlases can sample raw live source alpha. The census archives each submitted view's tree path, clip, definite compute dependency and registered atlas users. The ordinary board uses the view in the normal draw.

| Combat-animation consumers of the forced source | Source clip | v2 views | v2r1 views |
| --- | --- | ---: | ---: |
| `AttackBodyMasks, UnitRimBodyMasks, rim_hole_compute` | acting | 380 | 378 |
| `AttackBodyMasks, rim_hole_compute` | acting | 249 | 250 |
| `UnitRimBodyMasks, rim_hole_compute` | acting | 342 | 334 |
| `rim_hole_compute` | acting | 1,755 | 1,793 |
| `AttackBodyMasks, UnitRimBodyMasks, rim_hole_compute` | other | 188 | 189 |
| `AttackBodyMasks, rim_hole_compute` | other | 295 | 300 |
| `UnitRimBodyMasks, rim_hole_compute` | other | 6,020 | 6,010 |
| `ordinary_board_or_unknown_atlas_order` | other | 463 | 457 |
| `rim_hole_compute` | other | 26,306 | 26,561 |

V2 submitted 14,977 forced draws. The candidate submitted 15,081 and every one of its 2,755 acting views still had a fresh GPU compute consumer. No acting view in either census qualified for removal by a CPU-only or exact-cache match. Cached reveal jobs with uncertain raw-atlas order retain their existing early draw. The zero-residual guard permits omission only once ordinary raw input ordering is known.

The compatibility painter plus hole fill at 512×512 averaged 70.213 ms for a hero attack and 121.965 ms for a Stalker slash in eight headless poses each. Native Metal equivalence would need separate proof for that alternative. [Full-resolution cost](/private/tmp/labyrinth_codex/fel43v2r1-proof/full-res-cost.log) · [Frame-by-frame census](/private/tmp/labyrinth_codex/fel43v2r1-proof)

Dry-run values sum the two process and two pre-draw callbacks. The dummy renderer models same-frame submission. Real GPU draw and sync are outside this CPU proxy. The takes have independent variable-delta frame populations. Delta p95 subtracts the cohort percentiles. The qa-151 and r3 columns use the prior complete route.

| Cohort | Take | Frames | Mean ms | p95 ms | Mean Δ vs qa-151 | p95 Δ vs qa-151 |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| combat_animation | qa-151 | 15,174 | 1.651 | 4.816 | +0.000 | +0.000 |
| combat_animation | r3 | 14,714 | 3.103 | 19.339 | +1.451 | +14.523 |
| combat_animation | v2 | 15,750 | 2.449 | 8.879 | +0.798 | +4.063 |
| combat_animation | v2r1 before prop index | 15,847 | 2.402 | 9.069 | +0.750 | +4.253 |
| combat_animation | v2r1 before R8 pool | 15,920 | 2.373 | 8.971 | +0.722 | +4.155 |
| combat_animation | v2r1 | 15,884 | 2.402 | 9.075 | +0.751 | +4.259 |
| combat_idle | qa-151 | 1,186 | 3.627 | 42.537 | +0.000 | +0.000 |
| combat_idle | r3 | 1,201 | 3.010 | 27.482 | -0.617 | -15.055 |
| combat_idle | v2 | 1,200 | 3.106 | 27.670 | -0.522 | -14.867 |
| combat_idle | v2r1 before prop index | 1,198 | 2.920 | 27.886 | -0.707 | -14.651 |
| combat_idle | v2r1 before R8 pool | 1,200 | 2.926 | 27.683 | -0.701 | -14.854 |
| combat_idle | v2r1 | 1,199 | 2.941 | 27.685 | -0.686 | -14.852 |
| combat_targeting | qa-151 | 295 | 4.942 | 47.405 | +0.000 | +0.000 |
| combat_targeting | r3 | 295 | 3.525 | 29.297 | -1.417 | -18.108 |
| combat_targeting | v2 | 295 | 3.526 | 30.009 | -1.416 | -17.396 |
| combat_targeting | v2r1 before prop index | 295 | 3.735 | 30.155 | -1.206 | -17.250 |
| combat_targeting | v2r1 before R8 pool | 295 | 3.581 | 29.658 | -1.360 | -17.747 |
| combat_targeting | v2r1 | 295 | 3.473 | 29.544 | -1.469 | -17.861 |

Inclusive timers for animated combat in ms/frame.

| Timer | r3 | v2 | v2r1 before prop index | v2r1 before R8 pool | v2r1 |
| --- | ---: | ---: | ---: | ---: | ---: |
| `holes.sample` | 0.6250 | 0.5642 | 0.5293 | 0.5280 | 0.5375 |
| `holes.refresh` | 0.5082 | 0.4310 | 0.3991 | 0.4007 | 0.4069 |
| `atlas._sample_live` | 0.0068 | 0.0074 | 0.0084 | 0.0081 | 0.0083 |
| `silhouettes._process` | 2.4662 | 1.8719 | 1.8576 | 1.8305 | 1.8500 |
| `rim._sync_rims` | 1.2681 | 0.7131 | 0.7100 | 0.7004 | 0.7047 |
| `rim._unit_coverage` | 0.0624 | 0.0684 | 0.0682 | 0.0664 | 0.0676 |
| `rim._action_stamps` | 0.0050 | 0.0030 | 0.0193 | 0.0188 | 0.0190 |
| `action.action_source` | 1.0811 | 0.5111 | 0.5061 | 0.5011 | 0.5031 |
| `attacks._process` | 0.0045 | 0.0055 | 0.0063 | 0.0062 | 0.0062 |

- **Pre-draw.** The input sampler retains tree order and subtree ranges. Child-order signals invalidate that indexing. Current paint, transforms, shader inputs and skinning remain polled for sampled bodies. The cheaper traversal is isolated in the pre-draw-only motion take.
- **Process.** Only pending tiles step attack fades. The rim pass reuses source indices for props and skips repeated bounds calculation on settled bodies. The held-alpha check adds an active CanvasItem walk, reflected in the action-stamp timer. No idle alpha walk was added.
- **Renderer access.** The action poll and painter share the sampled rig and viewport. Hero and Maquette read typed members. Dedicated fallbacks retain dynamic property access. These changes are measured inside the process and capture totals. Native Object::get deltas await the next sample.
- **Textures.** Fill rows, rim edge rows and floor checker factors update in place at the same dimensions. Stable live jobs already write their existing R8 output. Completed phase outputs can be reused by another same-size job after their last managed material unbinds. The replacement binds after its successful write. The spare pool is capped at 2 Mi texels. First use, changed dimensions and cold capacity still allocate.

| Animated-combat allocation counter | Before R8 pool | Candidate |
| --- | ---: | ---: |
| `count.r8.new.live` | 22 | 5 |
| `count.r8.new.phase` | 5262 | 155 |
| `count.r8.reuse.live` | — | 17 |
| `count.r8.reuse.phase` | — | 5087 |
| `count.image.factors` | 13 | 13 |
| `count.image.rim_rows` | 170 | 170 |
| `count.image.factors_reuse` | — | 947 |
| `count.image.rim_rows_reuse` | — | — |

Motion CPU in ms/frame. The r3 and v2 columns use the three-way take. The pre-draw and pooled columns come from separate takes.

| Case | qa-151 | r3 | v2 | v2 with pre-draw changes | v2r1 | v2r1 Δ | Capture |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| crowded_idle | 0.063 | 2.025 | 1.561 | 1.486 | 1.579 | +1.516 | 0.000 |
| depth4_idle | 0.019 | 0.487 | 0.357 | 0.340 | 0.376 | +0.357 | 0.000 |
| dragon_move | 4.341 | 2.573 | 2.172 | 2.140 | 2.258 | -2.083 | 0.000 |
| enemy_melee_first | 0.216 | 14.414 | 4.809 | 4.807 | 4.995 | +4.779 | 3.011 |
| enemy_melee_repeat | 0.194 | 14.286 | 2.053 | 1.986 | 2.285 | +2.091 | 0.293 |
| enemy_ranged_first | 0.246 | 19.684 | 5.354 | 5.232 | 5.914 | +5.668 | 3.444 |
| enemy_ranged_repeat | 0.260 | 19.462 | 2.621 | 2.572 | 2.866 | +2.606 | 0.533 |
| enemy_turn_three_attackers_first | 0.183 | 15.540 | 4.981 | 4.912 | 5.386 | +5.203 | 3.168 |
| enemy_turn_three_attackers_repeat | 0.183 | 15.554 | 2.206 | 2.234 | 2.506 | +2.323 | 0.391 |
| enemy_turn_two_movers | 7.291 | 3.864 | 3.229 | 3.128 | 3.637 | -3.654 | 0.000 |
| hero_melee | 0.391 | 4.976 | 4.529 | 4.470 | 5.061 | +4.670 | 2.388 |
| hero_melee_first | 0.333 | 4.596 | 4.584 | 4.438 | 4.857 | +4.524 | 2.303 |
| hero_melee_repeat | 0.319 | 2.793 | 2.531 | 2.432 | 2.694 | +2.375 | 0.221 |
| hero_ranged | 0.310 | 6.028 | 5.264 | 5.239 | 5.890 | +5.580 | 3.414 |
| hero_ranged_first | 0.332 | 5.708 | 5.292 | 5.220 | 5.793 | +5.461 | 3.379 |
| hero_ranged_repeat | 0.421 | 2.677 | 2.381 | 2.339 | 2.643 | +2.222 | 0.365 |
| hero_walk_3 | 5.395 | 3.894 | 3.178 | 3.112 | 3.732 | -1.663 | 0.000 |
| normal_idle | 0.000 | 1.072 | 0.725 | 0.679 | 0.771 | +0.771 | 0.000 |

The candidate smoke proxy adds +0.751 ms/frame mean and +4.259 ms p95 on combat animation. Attack motions still exceed their added-CPU targets. Repeat captures keep zero raster builds. Native smoke, recording speed and the +3 ms motion gate need another Metal pass.

Remaining exact options have separate budgets. An in-frame render scheduling hook between source drawing and rim evaluation could remove the early submit and downstream stall, which account for about 1,387 samples in the owner's motion pass. A verified late-write journal could save part of the 0.407 ms/frame pre-draw poll. An exact full-resolution attack-mask history could avoid fresh jobs for repeated inputs. Acting sources account for 7.6% of the v2 forced view submissions, so an attack-only history would still leave the other live views in the batch. The current CPU fallback cost is above.

### 2–4. Correctness fixes

Decoded source images track each live renderer using them. Last-owner exit, texture changes, and eviction release the source and its classified image snapshot. The painter limit is 32 MiB of decoded Image payload with FIFO eviction. Attack rows recheck every moving candidate on a dirty tile together with draw order. The shared held-coverage revision includes visibility, modulate and self-modulate alpha, mesh alpha, texture changes, rig and viewport dimensions.

```text
FEL43 V2R1_REPRO image_owners peak=57 after_exit=[26, 52, 55, 57] bytes=[] FAIL
FEL43 V2R1_REPRO moving_rows before=2 after=2 front=near FAIL
FEL43 V2R1_REPRO held_alpha before=10 held=10 fresh=0 revised=false FAIL
FEL43 V2R1_REPRO checks=3 failures=3 FAIL
FEL43 V2R1_REPRO image_owners peak=26 after_exit=[0, 0, 0, 0] bytes=[0, 0, 0, 0] PASS
FEL43 V2R1_REPRO moving_rows before=2 after=3 front=far PASS
FEL43 V2R1_REPRO held_alpha before=10 held=0 fresh=0 revised=true PASS
FEL43 V2R1_REPRO checks=3 failures=0 PASS
```

The Stalker witness alternates front and rear slash views and uses its own four-phase sample. [Before and after logs](/private/tmp/labyrinth_codex/fel43v2r1-proof/repros-final)

### Proof

The 18 profiled motion cases compare 576 action masks across r3, v2 and v2r1. The pooled take records a separate mask archive. Temporary smoke instrumentation applies inside mounted projects. The original route has no hook.

```text
FEL43 SMOKE_ACTION_BYTES masks=1743 changed=0 PASS
FEL43 V2R1_MOTION_BYTES cases=18 masks=576 changed_archives=0 PASS
FEL43 CLIP_ACTION batches=7 frames=33284 changed=0 PASS
FEL37 PIXELS takes=90 changed=0 scope=modeled_rest galleries=68
FEL43 R1_REVIEW checks=15 failures=0 PASS
FEL43 R2_REVIEW checks=3 failures=0 PASS
FEL43 V2_HARDENING checks=3 failures=0 PASS
FEL38 SAME_FRAME headless_samples=12 mismatches=0 PASS
FEL38 SAME_FRAME headless_samples=12 mismatches=0 PASS
FEL38 GATE_ARCHIVE cases=17 PASS
FEL43 FIRST_TAKE_DRY cases=17 capture_paths=2 files=fel43-dragon_move.png,fel43-enemy_turn.png pixel_readback=deferred PASS
FEL43 ACTION_BOUNDARIES trials=2048 changed=0 PASS
FEL43 ALPHA_TABLE format=RGBA8 values=256 mismatches=0 PASS
FEL43 V2R1_R8_POOL bound_wait=true size_match=true reused=true spare_texels=256 drained=true PASS
FEL38 SKIPPED_SIZE undersized_writes=0 undersized_draws=0 queued=-1 completed=-1 restored_writes=1 restored_draws=1 size_reads=[2,3,4] PASS
```

Both headless same-frame receipts are listed. Fresh branch rest poses compare against the pinned control archive. The fel-37 worktree was absent. The seven-batch action clip probe ran against its existing r2 painter oracle. [Raw proof](/private/tmp/labyrinth_codex/fel43v2r1-proof)

Temporary diagnostics use smoke_probe.py, smoke_clock.gd, v2_checks.py, v2r1_repros.gd, and v2r1_pool_probe.gd under tools/fel43. The motion benchmark is action_probe.py. The proof defaults use four Stalker poses per actor, eight 512×512 cost samples, 16×16 synthetic fixtures, and the 32 MiB image and 2 Mi-texel spare limits. No TODO_DESIGN placeholders.

Native captures and timing use the unchanged [Proof for the design owner](#proof-for-the-design-owner) commands.

## V2 · Enemy actions and raster hardening

Enemy and dragon captures accounted for 90% of round-3 action-capture CPU in animated combat. Both used the serial painter. V2 gives each renderer its own replay and uses the exact alpha-classification and worker path on its first play. The new melee, ranged and three-attacker repeats all replay the captured geometry without rebuilding occupancy.

### 1. Smoke attribution

The diagnostic invokes `tools/smoke_recording/record.py --dry-run` in temporary mounted copies and uses the production cohort tags. The unmodified base dry run stalled at the second pre-battle entry. The diagnostic waits for that panel's existing entry animation to finish before clicking. A fixed-FPS dry attempt later exhausted the animation wait budget. The reported takes use the recording tool's ordinary variable-delta dry mode.

Timings sum the two `_process` and two pre-draw hooks. They include the shared floor checker and model the GPU scheduling in the dummy renderer. The p95 deltas subtract cohort percentiles. Variable-delta takes have separate frame populations. The first v2 timing overlapped the clip proofs. The timing retake ran after those jobs exited. [Raw route receipts and timings](/private/tmp/labyrinth_codex/fel43v2-proof)

| Cohort | Take | Frames | Mean ms | p95 ms | Mean Δ from qa-151 | p95 Δ from qa-151 |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| `combat_animation` | qa-151 | 15174 | 1.651 | 4.816 | +0.000 | +0.000 |
| `combat_animation` | r3 | 14714 | 3.103 | 19.339 | +1.451 | +14.523 |
| `combat_animation` | Replay and worker pass | 15608 | 2.543 | 9.732 | +0.891 | +4.916 |
| `combat_animation` | v2 | 13274 | 3.505 | 16.095 | +1.854 | +11.279 |
| `combat_animation` | v2, timing retake | 15937 | 2.372 | 8.959 | +0.721 | +4.143 |
| `combat_idle` | qa-151 | 1186 | 3.627 | 42.537 | +0.000 | +0.000 |
| `combat_idle` | r3 | 1201 | 3.010 | 27.482 | -0.617 | -15.055 |
| `combat_idle` | Replay and worker pass | 1198 | 3.137 | 27.893 | -0.491 | -14.644 |
| `combat_idle` | v2 | 1172 | 4.467 | 37.522 | +0.839 | -5.015 |
| `combat_idle` | v2, timing retake | 1200 | 2.816 | 27.045 | -0.811 | -15.492 |
| `combat_targeting` | qa-151 | 295 | 4.942 | 47.405 | +0.000 | +0.000 |
| `combat_targeting` | r3 | 295 | 3.525 | 29.297 | -1.417 | -18.108 |
| `combat_targeting` | Replay and worker pass | 295 | 4.004 | 30.910 | -0.937 | -16.495 |
| `combat_targeting` | v2 | 295 | 5.098 | 39.482 | +0.156 | -7.923 |
| `combat_targeting` | v2, timing retake | 295 | 3.555 | 29.129 | -1.387 | -18.276 |

Eight largest inclusive timers in ms/frame, or every available timer on qa-151.

| Cohort | Take | Timers |
| --- | --- | --- |
| `combat_animation` | qa-151 | `silhouettes._process` 1.651, `silhouettes.sync_coverage` 1.631, `silhouettes._sync_content` 1.150, `rim.coverage` 0.251, `rim._advance_rims` 0.016 |
| `combat_animation` | r3 | `silhouettes._process` 2.466, `silhouettes.sync_coverage` 1.731, `rim._sync_rims` 1.268, `rim._rim_bodies` 1.092, `action.action_source` 1.081, `action._rasterize` 1.050, `silhouettes._sync_content` 0.979, `action.capture.enemy` 0.730 |
| `combat_animation` | Replay and worker pass | `silhouettes._process` 1.898, `silhouettes.sync_coverage` 1.492, `silhouettes._sync_content` 0.954, `rim._sync_rims` 0.723, `holes.sample` 0.632, `holes._select_mask` 0.559, `rim._rim_bodies` 0.528, `action.action_source` 0.516 |
| `combat_animation` | v2 | `silhouettes._process` 2.694, `silhouettes.sync_coverage` 2.120, `silhouettes._sync_content` 1.278, `rim._sync_rims` 1.075, `holes.sample` 0.790, `rim._rim_bodies` 0.790, `action.action_source` 0.770, `holes._select_mask` 0.688 |
| `combat_animation` | v2, timing retake | `silhouettes._process` 1.826, `silhouettes.sync_coverage` 1.427, `silhouettes._sync_content` 0.921, `rim._sync_rims` 0.699, `holes.sample` 0.533, `rim._rim_bodies` 0.512, `action.action_source` 0.501, `holes._select_mask` 0.467 |
| `combat_idle` | qa-151 | `silhouettes._process` 3.627, `silhouettes.sync_coverage` 3.598, `silhouettes._sync_content` 2.975, `rim.coverage` 0.303, `rim._advance_rims` 0.018 |
| `combat_idle` | r3 | `silhouettes._process` 2.362, `silhouettes.sync_coverage` 2.259, `silhouettes._sync_content` 1.822, `holes.sample` 0.639, `holes._select_mask` 0.572, `holes.refresh` 0.513, `rim._sync_rims` 0.212, `rim._rim_bodies` 0.129 |
| `combat_idle` | Replay and worker pass | `silhouettes._process` 2.460, `silhouettes.sync_coverage` 2.395, `silhouettes._sync_content` 1.949, `holes.sample` 0.667, `holes._select_mask` 0.591, `holes.refresh` 0.527, `rim._sync_rims` 0.172, `rim._rim_bodies` 0.075 |
| `combat_idle` | v2 | `silhouettes._process` 3.620, `silhouettes.sync_coverage` 3.555, `silhouettes._sync_content` 2.942, `holes.sample` 0.828, `holes._select_mask` 0.723, `holes.refresh` 0.635, `rim._sync_rims` 0.218, `rim._rim_bodies` 0.083 |
| `combat_idle` | v2, timing retake | `silhouettes._process` 2.259, `silhouettes.sync_coverage` 2.201, `silhouettes._sync_content` 1.773, `holes.sample` 0.547, `holes._select_mask` 0.480, `holes.refresh` 0.423, `rim._sync_rims` 0.163, `rim._rim_bodies` 0.078 |
| `combat_targeting` | qa-151 | `silhouettes._process` 4.942, `silhouettes.sync_coverage` 4.915, `silhouettes._sync_content` 4.286, `rim.coverage` 0.430, `rim._advance_rims` 0.021 |
| `combat_targeting` | r3 | `silhouettes._process` 2.891, `silhouettes.sync_coverage` 2.871, `silhouettes._sync_content` 2.550, `holes.sample` 0.629, `holes._select_mask` 0.559, `holes.refresh` 0.496, `rim._sync_rims` 0.097, `rim.coverage` 0.054 |
| `combat_targeting` | Replay and worker pass | `silhouettes._process` 3.337, `silhouettes.sync_coverage` 3.316, `silhouettes._sync_content` 2.971, `holes.sample` 0.662, `holes._select_mask` 0.585, `holes.refresh` 0.513, `rim._sync_rims` 0.106, `rim.coverage` 0.062 |
| `combat_targeting` | v2 | `silhouettes._process` 4.240, `silhouettes.sync_coverage` 4.215, `silhouettes._sync_content` 3.726, `holes.sample` 0.849, `holes._select_mask` 0.747, `holes.refresh` 0.651, `rim._sync_rims` 0.145, `rim.coverage` 0.083 |
| `combat_targeting` | v2, timing retake | `silhouettes._process` 3.050, `silhouettes.sync_coverage` 3.031, `silhouettes._sync_content` 2.710, `holes.sample` 0.500, `holes._select_mask` 0.435, `holes.refresh` 0.373, `rim._sync_rims` 0.095, `rim.coverage` 0.054 |

Action captures by actor. Each cell gives builds per frame, ms per build and cache hits. The base has no action painter.

| Cohort | Take | Hero | Enemy and Guardian | Dragon |
| --- | --- | --- | --- | --- |
| `combat_animation` | r3 | 0.0404 / 2.504 / 71 | 0.0628 / 11.627 / 0 | 0.0186 / 12.536 / 0 |
| `combat_animation` | Replay and worker pass | 0.0409 / 2.792 / 105 | 0.0817 / 3.676 / 0 | 0.0259 / 3.108 / 0 |
| `combat_animation` | v2 | 0.0340 / 4.986 / 129 | 0.0698 / 6.532 / 1 | 0.0235 / 4.755 / 0 |
| `combat_animation` | v2, timing retake | 0.0385 / 2.818 / 149 | 0.0831 / 3.508 / 2 | 0.0268 / 2.963 / 0 |
| `combat_idle` | r3 | 0.0117 / 1.899 / 0 | 0.0241 / 4.078 / 0 | 0 / — / 0 |
| `combat_idle` | Replay and worker pass | 0.0109 / 2.292 / 0 | 0.0250 / 1.651 / 0 | 0 / — / 0 |
| `combat_idle` | v2 | 0.0068 / 3.974 / 0 | 0.0128 / 3.476 / 0 | 0 / — / 0 |
| `combat_idle` | v2, timing retake | 0.0117 / 2.353 / 0 | 0.0275 / 1.543 / 0 | 0 / — / 0 |
| `combat_targeting` | r3 | 0 / — / 0 | 0 / — / 0 | 0 / — / 0 |
| `combat_targeting` | Replay and worker pass | 0 / — / 0 | 0 / — / 0 | 0 / — / 0 |
| `combat_targeting` | v2 | 0 / — / 0 | 0 / — / 0 | 0 / — / 0 |
| `combat_targeting` | v2, timing retake | 0 / — / 0 | 0 / — / 0 | 0 / — / 0 |

In round 3, the `_process` attribution points to `_sync_rims` → `_rim_bodies` → `action_source` → `ActionRaster.capture`. In animated combat, this last call averaged 0.730 ms/frame for enemies, 0.233 for dragons and 0.103 for the hero. Enemy and dragon means were 11.627 and 12.536 ms per build with zero replay hits. The inclusive rim pass averaged 1.268 ms/frame. The unit-attack process averaged 0.004 ms/frame. The legacy floor checker is visible on qa-151 and in every newer take. These call paths identify the main source of the native +9.3 s in script processing. The dry and native clocks visit different frame populations, so exact native seconds per GDScript function remain unmeasured.

For the native +5.75 s in pre-draw, round-3 `HoleMasks.sample` averaged 0.625 ms/frame, with 0.558 in `_select_mask` and 0.508 in `RasterInputs.refresh`. The atlas sample and batch submission each averaged 0.007 ms/frame. The modeled forced-draw call averaged 0.001 ms/frame. The owner's native +1.8 s of nested drawing and +2.3 s in `_stall_for_frame` require the renderer and sit outside the CPU proxy.

### 2. Exact performance changes

- `board_occlusion_alpha.gd` gives enemies, Guardians and dragons the same classified painter as the hero. The first smoke pass cut enemy build time from 11.627 to 3.676 ms and dragon build time from 12.536 to 3.108 ms. The inclusive rim pass fell from 1.268 to 0.723 ms/frame. Resolution, source raster and triangle order match round 3.
- Renderer metadata owns one bounded replay. The key combines rig identity, submitted pose, gear revision, view size and scale. Each hit compares the complete painter inputs. Retaining the real per-pose polygons made the Gaoler's identical motion repeat go from 36 rebuilt masks to zero. The earlier version that retained a single geometry snapshot rebuilt on each deformation. Hero and Warden repeats also build zero.
- `board_occlusion_silhouettes.gd` polls its existing eligible actors and reuses the stamp on held poses. `board_occlusion_unit_attacks.gd` checks retained live draws on dirty tiles, so a held draw can take the existing submission fast path. Clip end and actual position changes still refresh the rows. `board_occlusion_sources.gd` writes the full pre-draw input stamp directly into its buffer. The implementation keeps coverage and drawing on the same frame.

| Animated combat timer, ms/frame | r3 | Replay and worker pass | v2 | v2, timing retake |
| --- | ---: | ---: | ---: | ---: |
| `holes.refresh` | 0.5082 | 0.5073 | 0.6121 | 0.4190 |
| `rim._action_stamps` | 0.0050 | 0.0064 | 0.0042 | 0.0029 |
| `attacks._process` | 0.0045 | 0.0053 | 0.0085 | 0.0055 |
| `attacks._sync_unit_attacks` | 0.0240 | 0.0250 | 0.0393 | 0.0245 |
| `rim._sync_rims` | 1.2681 | 0.7227 | 1.0754 | 0.6985 |

Motion CPU from `motion-final`. Delta uses the qa-151 motion control. The last two columns isolate the action painter.

| Case | Frames | Base ms | r3 ms | v2 ms | v2 Δ ms | r3 → v2 capture ms | r3 → v2 builds |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `crowded_idle` | 240 | 0.063 | 3.304 | 2.624 | +2.561 | 0.000 → 0.000 | 0 → 0 |
| `depth4_idle` | 60 | 0.019 | 0.784 | 0.615 | +0.596 | 0.000 → 0.000 | 0 → 0 |
| `dragon_move` | 18 | 4.341 | 3.682 | 3.516 | -0.825 | 0.000 → 0.000 | 0 → 0 |
| `enemy_melee_first` | 36 | 0.216 | 20.490 | 7.719 | +7.503 | 17.258 → 4.761 | 36 → 36 |
| `enemy_melee_repeat` | 36 | 0.194 | 20.642 | 3.327 | +3.133 | 17.356 → 0.467 | 36 → 0 |
| `enemy_ranged_first` | 36 | 0.246 | 28.472 | 8.478 | +8.232 | 24.657 → 5.035 | 36 → 36 |
| `enemy_ranged_repeat` | 36 | 0.260 | 28.206 | 4.133 | +3.873 | 24.365 → 0.745 | 36 → 0 |
| `enemy_turn_three_attackers_first` | 108 | 0.183 | 22.192 | 7.657 | +7.474 | 18.755 → 4.558 | 108 → 108 |
| `enemy_turn_three_attackers_repeat` | 108 | 0.183 | 22.041 | 3.608 | +3.425 | 18.639 → 0.561 | 108 → 0 |
| `enemy_turn_two_movers` | 36 | 7.291 | 5.607 | 5.401 | -1.890 | 0.000 → 0.000 | 0 → 0 |
| `hero_melee` | 36 | 0.391 | 7.618 | 6.943 | +6.552 | 3.588 → 3.229 | 36 → 36 |
| `hero_melee_first` | 36 | 0.333 | 6.944 | 6.784 | +6.451 | 2.923 → 3.182 | 36 → 36 |
| `hero_melee_repeat` | 36 | 0.319 | 4.405 | 4.004 | +3.685 | 0.336 → 0.318 | 0 → 0 |
| `hero_ranged` | 36 | 0.310 | 9.916 | 8.490 | +8.180 | 6.077 → 5.036 | 36 → 36 |
| `hero_ranged_first` | 36 | 0.332 | 8.403 | 8.422 | +8.090 | 4.652 → 4.885 | 36 → 36 |
| `hero_ranged_repeat` | 36 | 0.421 | 4.119 | 3.854 | +3.433 | 0.529 → 0.540 | 0 → 0 |
| `hero_walk_3` | 54 | 5.395 | 5.669 | 5.236 | -0.159 | 0.000 → 0.000 | 0 → 0 |
| `normal_idle` | 60 | 0.000 | 1.679 | 1.219 | +1.219 | 0.000 → 0.000 | 0 → 0 |

Motion CPU from `motion-isolated`. Delta uses the qa-151 motion control. The last two columns isolate the action painter.

| Case | Frames | Base ms | r3 ms | v2 ms | v2 Δ ms | r3 → v2 capture ms | r3 → v2 builds |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `crowded_idle` | 240 | 0.063 | 1.908 | 1.514 | +1.451 | 0.000 → 0.000 | 0 → 0 |
| `depth4_idle` | 60 | 0.019 | 0.427 | 0.348 | +0.329 | 0.000 → 0.000 | 0 → 0 |
| `dragon_move` | 18 | 4.341 | 2.167 | 2.120 | -2.221 | 0.000 → 0.000 | 0 → 0 |
| `enemy_melee_first` | 36 | 0.216 | 13.754 | 4.738 | +4.522 | 11.700 → 2.959 | 36 → 36 |
| `enemy_melee_repeat` | 36 | 0.194 | 13.697 | 1.969 | +1.775 | 11.638 → 0.260 | 36 → 0 |
| `enemy_ranged_first` | 36 | 0.246 | 18.860 | 5.137 | +4.891 | 16.496 → 3.043 | 36 → 36 |
| `enemy_ranged_repeat` | 36 | 0.260 | 18.830 | 2.503 | +2.243 | 16.431 → 0.470 | 36 → 0 |
| `enemy_turn_three_attackers_first` | 108 | 0.183 | 14.794 | 4.764 | +4.581 | 12.661 → 2.912 | 108 → 108 |
| `enemy_turn_three_attackers_repeat` | 108 | 0.183 | 14.800 | 2.109 | +1.926 | 12.643 → 0.332 | 108 → 0 |
| `enemy_turn_two_movers` | 36 | 7.291 | 3.307 | 3.174 | -4.117 | 0.000 → 0.000 | 0 → 0 |
| `hero_melee` | 36 | 0.391 | 4.242 | 4.475 | +4.084 | 1.793 → 2.181 | 36 → 36 |
| `hero_melee_first` | 36 | 0.333 | 4.267 | 4.433 | +4.100 | 1.821 → 2.154 | 36 → 36 |
| `hero_melee_repeat` | 36 | 0.319 | 2.626 | 2.427 | +2.108 | 0.206 → 0.200 | 0 → 0 |
| `hero_ranged` | 36 | 0.310 | 5.197 | 5.206 | +4.896 | 2.949 → 3.123 | 36 → 36 |
| `hero_ranged_first` | 36 | 0.332 | 5.264 | 5.249 | +4.917 | 2.960 → 3.132 | 36 → 36 |
| `hero_ranged_repeat` | 36 | 0.421 | 2.516 | 2.345 | +1.924 | 0.340 → 0.332 | 0 → 0 |
| `hero_walk_3` | 54 | 5.395 | 3.266 | 3.129 | -2.266 | 0.000 → 0.000 | 0 → 0 |
| `normal_idle` | 60 | 0.000 | 0.876 | 0.704 | +0.704 | 0.000 → 0.000 | 0 → 0 |

### 3. Hardening

Each painter block has one mutex-guarded claim. The caller builds every block it can claim and joins the work already claimed by workers. It merges in submission order. A completed inline job's task remains tracked until the next capture polls it or the renderer exits and drains it. The one-worker witness releases the unrelated blocker before synchronous renderer teardown and tests exit cleanup with one task still tracked.

Images exposed through mutable `gear_rest_image` metadata use the current serial sampler and bypass both replay and UV classification. Every mesh registers geometry cleanup, including implicit `Polygon2D` triangulation.

```text
FEL43 V2_HARDENING in_place_image opaque=10 edited=10 rebuilt=10 FAIL
FEL43 V2_HARDENING implicit_polygon cycles=100 retained=100 FAIL
FEL43 V2_HARDENING one_worker elapsed_usec=300223 occupied=10 queued=0 after_poll=-1 exit_queued=0 after_exit=-1 FAIL
FEL43 V2_HARDENING checks=3 failures=3 FAIL
FEL43 V2_HARDENING in_place_image opaque=10 edited=0 rebuilt=0 PASS
FEL43 V2_HARDENING implicit_polygon cycles=100 retained=0 PASS
FEL43 V2_HARDENING one_worker elapsed_usec=117 occupied=10 queued=1 after_poll=0 exit_queued=1 after_exit=0 PASS
FEL43 V2_HARDENING checks=3 failures=0 PASS
```

### 4. Motion harness and proof

The original seven native cases keep their order and sample lengths. A fresh copy of the crowded fixture runs the hero first/repeat attacks, Warden melee, Gaoler Manacle Pin and a Warden → Gaoler → Crawler enemy turn. Each sequence and its repeat use the same renderer instances within the fight. `timing.py` reports the median and mean. The original two PNG endpoints and their 1920×1080 contract apply.

Motion compared 576 masks across 18 profiled cases, including the supplemental crowded idle. Every case had `distinct=1 PASS`. The smoke oracle compared the two painters on the same live rig in each captured frame. [Motion archive](/private/tmp/labyrinth_codex/fel43v2-proof/motion-final) · [Smoke byte archive](/private/tmp/labyrinth_codex/fel43v2-proof/parity/v2)

```text
FEL43 SMOKE_ACTION_BYTES masks=1212 changed=0 PASS
FEL43 CLIP_ACTION batches=7 frames=33284 changed=0 PASS
FEL37 PIXELS takes=90 changed=0 scope=modeled_rest galleries=68
FEL37 CLIP_PIXELS frames=5144 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=4180 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=3960 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=4674 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=4480 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=5400 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=5446 changed=0 scope=modeled
FEL43 R1_REVIEW checks=15 failures=0 PASS
FEL43 R2_REVIEW checks=3 failures=0 PASS
FEL38 SAME_FRAME headless_samples=12 mismatches=0 PASS
FEL38 SAME_FRAME headless_samples=12 mismatches=0 PASS
FEL38 GATE_ARCHIVE cases=17 PASS
FEL43 FIRST_TAKE_DRY cases=17 capture_paths=2 files=fel43-dragon_move.png,fel43-enemy_turn.png pixel_readback=deferred PASS
FEL43 ACTION_BOUNDARIES trials=2048 changed=0 PASS
FEL43 ALPHA_TABLE format=RGBA8 values=256 mismatches=0 PASS
PASS: Rules text lint (16 existing hits)
```

The SAME_FRAME lines are standard and recent idle respectively. [Exact check receipts](/private/tmp/labyrinth_codex/fel43v2-proof)

### Chosen defaults and reproduction

The replay retains the round-3 cap of 80 entries and 2 MiB for occupancy bytes and cell indices per renderer. It owns a bounded number of input snapshots. Classification bounds and the 1,024-triangle block size are inherited. The harness uses existing 36-frame attack takes and a 108-frame sequence. The hardening witness uses a 16×16 source, 100 implicit-mesh cycles, a 300 ms watchdog and a 100 ms cutoff for inline capture.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-43
out="$(mktemp -d /private/tmp/labyrinth_codex/fel43v2-repro.XXXXXX)"
fixture=/private/tmp/labyrinth_codex/fel38-review2/fixture
python3 tools/fel43/smoke_probe.py "$out/smoke" base r3 v2
python3 tools/fel43/smoke_probe.py "$out/parity" v2 --compare
python3 tools/fel43/v2_checks.py "$out/hardening"
python3 tools/fel43/v2_checks.py "$out/motion-base" --motion-control "$fixture"
python3 tools/fel43/action_probe.py "$out/motion" "$fixture" --order r3 v2
python3 tools/fel43/action_probe.py "$out/clip-action" --clips
tools/fel43/native.sh ../qa-151 ../fel-38 "$out/first-take" --dry-run
```

Temporary diagnostics live in `tools/fel43/smoke_probe.py`, `smoke_clock.gd`, `v2_checks.py`, and `v2_hardening.gd`. Smoke patches apply inside the temporary mounts. There are no `TODO_DESIGN` placeholders.

### Open performance gates

The smoke timing retake added 0.721 ms/frame mean and 4.143 ms at p95 relative to the qa-151 take. The mean meets the 1.0 ms target and p95 exceeds the 3.0 ms target. The concurrent v2 take added 1.854 ms/frame mean and 11.279 ms at p95. The motion attack cases exceed the added-CPU targets. The live input polling alone measured about 0.4 ms/frame on the animated smoke retake and costs more on the crowded motion board. In motion, repeats remove all raster builds and still pay stamp validation, live holes and rim coverage. A renderer change journal could recover at most the live input-polling time, provided it covers every late transform, paint and material write. Reusing rim coverage for the same replay pose and board inputs could recover part of the roughly 1 ms/frame rim work outside capture in the crowded motion fixture. First-play cost still depends on exact triangle traversal. Faster native CPU traversal could save part of the roughly 2–5 ms/frame spent in capture, or prewarming exact immutable UV tables outside the attack could move some cold setup off its first frame. Both need separate measurement.

The native Metal smoke and motion gates and fresh PNG captures remain for the design owner. Use the commands in [Proof for the design owner](#proof-for-the-design-owner). The updated motion launcher writes the same PNGs and records all 17 cases.

## Round 3

The production change is confined to `ActionRaster` in [board_occlusion_alpha.gd](../../scripts/board_occlusion_alpha.gd#L386). The headless first-play and repeat targets passed. Native attack timing, recording speed, and pixel gates are for the design owner.

### Why ranged cost more

Both attacks rasterized one 128×128 mask per frame. The hero’s ranged case shows the rear rig, which submits more skinned meshes and 2.06 times as many triangles. Bounding-box candidate count rises only 1.44 times. Most triangles have tiny boxes, so work done once per triangle mattered more than the row loop. The census was a separate diagnostic with counters in the inner path. [Round-2 census](/private/tmp/labyrinth_codex/fel43-r3-census)

| Round-2 first play | Melee | Ranged |
| --- | ---: | ---: |
| Masks built per frame | 1 | 1 |
| Mask dimensions | 128×128 | 128×128 |
| Mesh nodes visited per frame | 5 | 11 |
| Sprite nodes visited per frame | 17.00 | 11.03 |
| Triangles submitted per frame | 9,238.00 | 19,072.06 |
| Bounding-box candidates per frame | 24,686.86 | 35,436.36 |

### Matched headless timing

Two 36-frame takes per side in round-2, round-3, round-3, round-2 order. Each repeat submits the same attack inputs after returning to idle in the same fight. The capture timer includes cold preparation, cache validation, and worker joins. A repeat with zero builds has only lookup and result-copy cost. [Exact timing lines](/private/tmp/labyrinth_codex/fel43-r3-isolated-timing.log) · [Per-frame samples and mask bytes](/private/tmp/labyrinth_codex/fel43-r3-isolated-timing)

| Case | Builds r2 → r3 | Capture ms/build r2 → r3 | Capture ms/frame r2 → r3 |
| --- | ---: | ---: | ---: |
| Melee, first | 72 → 72 | 6.236 → 1.810 | 6.236 → 1.810 |
| Melee, repeat | 72 → 0 | 6.203 → n/a | 6.203 → 0.186 |
| Ranged, first | 72 → 72 | 11.601 → 2.973 | 11.601 → 2.973 |
| Ranged, repeat | 72 → 0 | 11.488 → n/a | 11.488 → 0.301 |

The cold first frame measured 7.193–7.216 ms for melee and 14.288–14.635 ms for ranged. The remaining first-play frames averaged 1.656 and 2.645 ms respectively. The headless target uses the full first-play average. An interleave run while the clip proofs were active measured 2.339 ms melee and 3.786 ms ranged on the same code. [Concurrent-run timing](/private/tmp/labyrinth_codex/fel43-r3-release-timing.log)

### Implementation and measured effects

- [Replay history](../../scripts/board_occlusion_alpha.gd#L497) indexes the hero's submitted pose, rig, gear revision, view dimensions and scale. A hit also verifies the actual ordered sprite and polygon inputs and skeleton poses. Shape checks use one owned face snapshot. Texture changes invalidate decoded alpha and the replay history. The cache-only prototype reduced repeat capture to 0.171 ms melee and 0.294 ms ranged. First plays still built every pose at 6.565 and 11.816 ms. [Cache-only timing](/private/tmp/labyrinth_codex/fel43-r3-cache.log)
- [UV classification](../../scripts/board_occlusion_alpha.gd#L791) discards a triangle only when the whole reachable source rectangle, including a one-texel guard for float rounding, is transparent. Fully opaque rectangles avoid UV lookup after the exact barycentric test. The serial classified prototype averaged 3.887 ms melee and 6.981 ms ranged. [Serial classification timing](/private/tmp/labyrinth_codex/fel43-r3-classified.log)
- [RGBA8 lookup](../../scripts/board_occlusion_alpha.gd#L887) matched `Image.get_pixelv().a` for all 256 byte values. RGBA8 was the only format sampled by the two measured attacks. The isolated serial lookup variant averaged 3.915 and 7.017 ms. Workers use the read-only bytes. Unclassified inputs use the original sampler. [Alpha probe](/private/tmp/labyrinth_codex/fel43-r3-proofs/alpha-table.log) · [Lookup timing](/private/tmp/labyrinth_codex/fel43-r3-alpha-table.log)
- [CPU blocks](../../scripts/board_occlusion_alpha.gd#L843) use the original engine transform and barycentric operations on prepared geometry. The caller joins every block inside the capture. A sample above the solid threshold can immediately mark its cell solid. Partial samples that can still affect coverage retain their original order and float32 accumulation. Worker preparation leaves the scene tree and resource access on the main thread. The first worker prototype averaged 1.843 and 3.094 ms. Packed skin transforms and one topology validation per capture brought the matched result to 1.810 and 2.973 ms. [Worker prototype](/private/tmp/labyrinth_codex/fel43-r3-workers.log)
- A one-cell shortcut measured 6.462 and 11.869 ms before UV classification. A conservative between-centers rejection variant added overhead to the classified path and averaged 4.937 and 9.405 ms. The shipped candidate uses the original per-triangle box traversal for surviving triangles. [One-cell timing](/private/tmp/labyrinth_codex/fel43-r3-cells.log) · [Gap rejection timing](/private/tmp/labyrinth_codex/fel43-r3-gaps.log)

### Exactness and regression proof

Each motion timing take compared 36 masks in each of the melee, ranged and repeat cases. The other motion cases emitted zero action masks. The boundary probe compared bits and retained partial alpha for 2,048 seeded cases, including subpixel ties, overlapping triangles and fractional opacity. [Timing archives](/private/tmp/labyrinth_codex/fel43-r3-isolated-timing) · [Focused logs](/private/tmp/labyrinth_codex/fel43-r3-proofs)

```text
FEL43 ACTION_BOUNDARIES trials=2048 changed=0 PASS
FEL43 ALPHA_TABLE format=RGBA8 values=256 mismatches=0 PASS
FEL43 CLIP_ACTION batches=7 frames=33284 changed=0 PASS
FEL43 R1_REVIEW checks=15 failures=0 PASS
FEL43 R2_REVIEW checks=3 failures=0 PASS
FEL38 SAME_FRAME headless_samples=12 mismatches=0 PASS
FEL38 GATE_ARCHIVE cases=17 PASS
FEL43 FIRST_TAKE_DRY cases=7 capture_paths=2 files=fel43-dragon_move.png,fel43-enemy_turn.png pixel_readback=deferred PASS
```

The standard and recent SAME_FRAME variants both emitted the same pass line. The first-take contract dry run checked both capture filenames.

The clip diagnostic sampled the same rig with the round-2 and round-3 CPU painters at each pose and directly compared the two packed byte arrays. It passed again with the final RGBA8 and finite-opacity guards. [All seven batches and boundary details](/private/tmp/labyrinth_codex/fel43-r3-final-clip-bytes)

The fel-37 headless suite exited 0. It rendered fresh branch poses and used the pinned base clip rasters from the round-2 proof. [Suite log](/private/tmp/labyrinth_codex/fel43-r3-proofs/fel37.log) · [Rest and clip rasters](/private/tmp/labyrinth_codex/fel43-r3-fel37)

```text
FEL37 PIXELS takes=90 changed=0 scope=modeled_rest galleries=68
FEL37 CLIP_PIXELS frames=5144 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=4180 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=3960 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=4674 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=4480 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=5400 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=5446 changed=0 scope=modeled
```

`git diff --check` exited 0.

### Chosen defaults

The hero replay history is capped at 80 entries and 2 MiB of mask and occupied-index payload, plus up to 80 lookup keys and input snapshots and one owned topology per observed mesh. Each worker block contains at most 1,024 triangles. The UV proof uses a one-texel guard and declines UV coordinates outside ±4,096 or projected source coordinates outside ±2,048. Those bounds govern eligibility for the optimization. The boundary witness uses an 8×8 texture, an 8×8 mask, seed 4303 and 2,048 trials. There are no TODO_DESIGN placeholders.

### Reproduce round 3

```bash
out="$(mktemp -d /private/tmp/labyrinth_codex/fel43-r3.XXXXXX)"
fixture=/private/tmp/labyrinth_codex/fel38-review2/fixture
python3 tools/fel43/action_probe.py "$out/census" "$fixture" --order r2 --census
python3 tools/fel43/action_probe.py "$out/timing" "$fixture"
python3 tools/fel43/action_probe.py "$out/clip-bits" --clips
```

Temporary projects are deleted on exit. The repeat cases are enabled only by the headless profiling harness. Use the existing [native commands](#proof-for-the-design-owner).

## Round 2

Round 2 reduces the main-thread cost and fixes the stepped draw and canvas-root material cases. The headless timings below exclude the real RenderingDevice force draw and GPU work. The native motion and smoke gates are open.

### Changes

- [Source stamps](../../scripts/board_occlusion_sources.gd#L804) retain owned Polygon2D geometry for the shipped cutout builders between Godot draw notifications. Held meshes compare the retained snapshot by identity. The fallback captures mutable geometry by value for other rigs. Bone transforms, material inputs and RGBA modulation are still sampled. [Godot Polygon2D property setters](https://github.com/godotengine/godot/blob/4.6.1-stable/scene/2d/polygon_2d.cpp)
- [Submitted poses](../../scripts/board_occlusion_sources.gd#L153) use typed access for the hero and Maquette. Their private arrays are replaced at the pose writers. The atlas and action polling share a scalar revision for those submissions. The rim gate passes the action stamps it already collected into the rebuild. Other renderers keep their existing stamp path. [Rim rebuild](../../scripts/board_occlusion_silhouettes.gd#L341)
- [Action coverage](../../scripts/board_occlusion_alpha.gd#L420) builds sample points directly from the occupied cells, in the original row order. It retains coverage only when the complete occupancy bytes and dimensions match, flattens the same ordered triangle fans, and hoists blocker lookup out of the pixel loop. The motion diagnostic compared the full action masks byte for byte across revisions.
- [Attack row uploads](../../scripts/board_occlusion_unit_attacks.gd#L371) update the existing texture when dimensions match. A new layout still allocates a texture. The headless model cannot count Metal texture creation or stalls. The R8 mask cache and its eviction policy retain their existing allocation behavior.
- [Stepped idle](../../scripts/board_occlusion_sources.gd#L1236) uses the same ordinary-update and atlas-activation guard as recent idle. An exact cache hit can queue a raw early draw without queuing compute. A successful early draw records the stamp, and a gap in observed frames invalidates that record. A held stamp confirmed by an early draw needs neither a draw nor compute.
- [Canvas-root material](../../scripts/board_occlusion_alpha.gd#L248) resolves the top-level item's own shader and tracks its opacity uniform.

The production mesh builders write polygon, UV, faces and weights in [the protagonist rig](../../scripts/protagonist_cutout/rig.gd#L221) and [the Maquette rig](../../scripts/maquette_cutout_runtime/rig.gd#L20). Runtime mesh paint uses the Polygon2D setters at [stable paint](../../scripts/maquette_cutout_runtime/stable_paint.gd#L22), [deformation](../../scripts/maquette_cutout_runtime/stable_paint.gd#L75), [quad construction](../../scripts/maquette_cutout_runtime/stable_paint.gd#L89), [quad updates](../../scripts/maquette_cutout_runtime/stable_paint.gd#L103) and [strike points](../../scripts/maquette_cutout_runtime/strike_points.gd#L82). The scalar pose revision covers the [hero pose submission](../../scripts/protagonist_cutout/renderer.gd#L236), [hero gear reset](../../scripts/protagonist_cutout/renderer.gd#L82), [Maquette reset](../../scripts/maquette_cutout_runtime/renderer.gd#L131) and [Maquette pose submission](../../scripts/maquette_cutout_runtime/renderer.gd#L191).

### Matched headless timing

The added CPU column sums the four timed entry points. Values are round 1 → round 2 in ms/frame via `Time.get_ticks_usec()`. The dummy backend executes the scheduling logic and software action raster with modeled draw and compute submission. [Interleaved result lines](/private/tmp/labyrinth_codex/fel43-r2-matched.log) · [Per-frame timing and occupancy bytes](/private/tmp/labyrinth_codex/fel43-r2-matched)

| Case | Frames/side | Added CPU | Silhouettes `_process` | HoleMasks `sample` | BodyAtlas `_sample_live` | Unit attacks `_process` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hero walk, three tiles | 108 | 6.746 → 3.428 | 4.130 → 2.376 | 2.586 → 1.029 | 0.023 → 0.018 | 0.007 → 0.006 |
| Hero melee | 72 | 16.150 → 9.020 | 13.196 → 7.612 | 2.612 → 1.085 | 0.016 → 0.013 | 0.326 → 0.309 |
| Hero ranged | 72 | 24.425 → 14.374 | 21.274 → 12.934 | 2.799 → 1.114 | 0.017 → 0.013 | 0.336 → 0.313 |
| Enemy turn, two movers | 72 | 6.785 → 3.467 | 4.192 → 2.403 | 2.564 → 1.039 | 0.022 → 0.018 | 0.007 → 0.006 |
| Normal idle | 120 | 2.460 → 0.928 | 0 → 0 | 2.460 → 0.928 | 0 → 0 | 0 → 0 |

The five longest timed functions per case are ranked below in inclusive ms/frame. `Silhouettes` is `_process` and `Holes` is `HoleMasks.sample`. Round 2 normal idle called four timed functions.

| Case | Round 1 | Round 2 |
| --- | --- | --- |
| Hero walk, three tiles | Silhouettes 4.130, Holes 2.586, `_select_mask` 2.484, `_sync_rims` 2.301, `RasterInputs.refresh` 2.192 | Silhouettes 2.376, Holes 1.029, `_sync_rims` 1.005, `_select_mask` 0.946, `RasterInputs.refresh` 0.824 |
| Hero melee | Silhouettes 13.196, `_sync_rims` 13.106, `_rim_bodies` 9.824, `action_source` 9.746, `ActionRaster.capture` 9.068 | Silhouettes 7.612, `_sync_rims` 7.529, `_rim_bodies` 6.520, `action_source` 6.463, `ActionRaster.capture` 6.363 |
| Hero ranged | Silhouettes 21.274, `_sync_rims` 21.181, `_rim_bodies` 17.913, `action_source` 17.833, `ActionRaster.capture` 17.115 | Silhouettes 12.934, `_sync_rims` 12.845, `_rim_bodies` 12.059, `action_source` 11.999, `ActionRaster.capture` 11.915 |
| Enemy turn, two movers | Silhouettes 4.192, Holes 2.564, `_sync_rims` 2.459, `_select_mask` 2.458, `RasterInputs.refresh` 2.218 | Silhouettes 2.403, Holes 1.039, `_sync_rims` 0.997, `_select_mask` 0.949, `RasterInputs.refresh` 0.852 |
| Normal idle | Holes 2.460, `_select_mask` 2.382, `RasterInputs.refresh` 2.133, `_put_collection` 0.763, `_collect_unused` 0.030 | Holes 0.928, `_select_mask` 0.870, `RasterInputs.refresh` 0.787, `_collect_unused` 0.022 |

`Alpha.coverage` averaged 2.035 → 0.495 ms on walk, 3.143 → 0.896 on melee, 3.122 → 0.662 on ranged, and 2.188 → 0.547 on the two-mover turn.

| Crowded idle, 13 actors | Round 0 | Round 1 | Round 2 |
| --- | ---: | ---: | ---: |
| Mean raster stamp ms/frame | 3.355 | 4.590 | 1.763 |
| Median pre-draw ms | 4.590 | 5.519 | 2.206 |
| Mean mask collection ms/frame | 0.043 | 0.041 | 0.028 |

The ≤2 ms target passes for normal idle and misses for the four moving cases. Action capture still costs 6.363 ms/frame in melee and 11.915 ms/frame in ranged. Even a zero-cost action capture would leave 2.657 and 2.459 ms/frame respectively. A further CPU pass would need to reduce both exact rasterization and rim refresh. Walk and enemy turn also need about 1.4–1.5 ms/frame from their remaining refresh work. The owner's prior native trace measured 0.3–0.5 ms/frame in forced draw. Its synchronization and GPU stalls remain outside the headless measurement. The paired native harness is needed to establish the actual frame cost.

The matched motion counts show the draw guarantee adding viewport updates without extra rendering submissions or mask computes. Each cell is round 1 → round 2. [Exact motion count lines](/private/tmp/labyrinth_codex/fel43-r2-motion-counts.log)

| Case | Forced draws | Viewports drawn | Mask computes | Phase hits |
| --- | ---: | ---: | ---: | ---: |
| Hero walk, three tiles | 54 → 54 | 96 → 100 | 96 → 96 | 174 → 174 |
| Hero melee | 36 → 36 | 72 → 75 | 72 → 72 | 108 → 108 |
| Hero ranged | 36 → 36 | 60 → 62 | 60 → 60 | 114 → 114 |
| Enemy turn, two movers | 36 → 36 | 88 → 90 | 88 → 88 | 84 → 84 |
| Vaeloryx move | 18 → 18 | 51 → 51 | 51 → 51 | 0 → 0 |
| Normal idle | 58 → 58 | 96 → 100 | 96 → 96 | 183 → 183 |

### Round 2 reproductions and proof

The two stepped fixtures record tuples of computes, early draws and phase hits. Both change the reveal from `(0, 0, 1)` to `(0, 1, 1)`. Their held repeat records `(0, 0, 1)`. This exercises both `UPDATE_WHEN_VISIBLE` and an unconditional update with unknown atlas inputs. The top-level opacity revision changes from `1→1` to `1→2`.

```text
FEL43 R2_REVIEW checks=3 failures=3 FAIL
FEL43 R2_REVIEW checks=3 failures=0 PASS
FEL43 R1_REVIEW checks=15 failures=0 PASS
FEL38 SAME_FRAME headless_samples=12 mismatches=0 PASS
FEL38 GATE_ARCHIVE cases=17 PASS
FEL43 FIRST_TAKE_DRY cases=7 capture_paths=2 files=fel43-dragon_move.png,fel43-enemy_turn.png pixel_readback=deferred PASS
```

Both standard and recent SAME_FRAME headless variants produced the same result line. The archive check exercises 17 log-gate cases. The first-take dry contract records the two expected filenames. The fresh PNGs and native pixel parity are owner proof. [Review and focused probe logs](/private/tmp/labyrinth_codex/fel43-r2-final-proof) · [Archive check](/private/tmp/labyrinth_codex/fel43-r2-proof/gate-archive.log)

Each timing take emitted 36 melee occupancy buffers and 36 ranged occupancy buffers. The diagnostic compared all six takes directly and found one byte sequence per case. All three detached projects were removed. `_collect_unused()` matches round 0 byte for byte. [Per-frame measurement logs](/private/tmp/labyrinth_codex/fel43-r2-matched)

The fresh fel-37 headless suite exited 0 after rendering both sides. [Suite log](/private/tmp/labyrinth_codex/fel43-r2-final-proof/fel37-fresh.log) · [Rest and clip rasters](/private/tmp/labyrinth_codex/fel43-r2-fel37-fresh)

```text
FEL37 PIXELS takes=90 changed=0 scope=modeled_rest galleries=68
FEL37 CLIP_PIXELS frames=5144 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=4180 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=3960 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=4674 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=4480 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=5400 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=5446 changed=0 scope=modeled
```

`git diff --check` exited 0.

The native commands remain in [Proof for the design owner](#proof-for-the-design-owner).

To reproduce the headless timings and scheduling counts, use fresh output directories.

```bash
out="$(mktemp -d /private/tmp/labyrinth_codex/fel43-r2.XXXXXX)"
fixture=/private/tmp/labyrinth_codex/fel38-review2/fixture
python3 tools/fel43/cpu_probe.py "$out/cpu" "$fixture"
python3 tools/fel43/counts.py "$out/counts" "$fixture" --sides round1 branch
```

### Round 2 chosen defaults

The diagnostics reuse fixed 60 Hz motion, 60 additional warmup frames and 240 crowded idle samples per take. The 12-enemy roster starts at tile (3, 2) across three columns with the hero at (4, 6). The scheduling repro uses 9×9 synthetic source viewports and a two-pixel translation. The comparison runs in round-0, round-1, round-2, round-2, round-1, round-0 order. The detached temporary projects are deleted on exit. No new production thresholds, asset changes or TODO_DESIGN placeholders.

## Round 1

The changes are uncommitted on `codex/fel-43` at `7ae607f32`. The phase index `[texture, rect, serial]` and `_collect_unused()` match round 0 byte-for-byte.

| Finding | Fix |
| --- | --- |
| 1. First-take contract | `tools/fel43/motion.gd` runs the four-enemy and depth-4 cases through shared native and dry stages. Both capture endpoints run in both modes. Each native endpoint writes and checks its PNG before recording its filename in `times.json`. The launcher’s `--dry-run` runs the first interleaved take on qa-151 and validates its seven cases and two capture filenames with the current proof contract. |
| 2. Mutable stamps | `scripts/board_occlusion_sources.gd:710` duplicates mutable values at collection. Array and dictionary snapshots copy nested packed arrays, including polygon face indices. Built-in packed polygon, UV, vertex color and bone-weight getters return value snapshots. The diagnostic also edits and reapplies polygon and UV arrays. [Godot packed-array getter behavior](https://docs.godotengine.org/en/4.6/classes/class_packedvector2array.html#description) · [Godot 4.6.1 variant duplication](https://github.com/godotengine/godot/blob/4.6.1-stable/core/variant/variant_setget.cpp#L1889-L1927) |
| 3. Atlas dependencies | `scripts/board_occlusion_sources.gd:50` reads the textures bound to the atlas sprites and unwraps atlas regions. The active atlas group includes atlases during tree entry. Unknown slots, samplers and viewport aliases take the early path. Sibling ordering requires that an observed frame separate source and dependent-atlas registrations. Same-frame registrations and untracked viewports fall back to the fel-38 queue. [Godot tree entry](https://github.com/godotengine/godot/blob/4.6.1-stable/scene/main/node.cpp#L310-L340) |
| 4. Visibility-gated draws | `scripts/board_occlusion_sources.gd:1242` admits a recent-idle mask only if the server currently has an unconditional draw armed. Other modes use the fel-38 revision path, which queues a fresh compute and early draw for a changed raster. A gap in sampling also invalidates the unphased result because the source may have drawn another pose while the rim was hidden. This covers the first reveal under `UPDATE_WHEN_VISIBLE`. [Godot viewport eligibility](https://github.com/godotengine/godot/blob/4.6.1-stable/servers/rendering/renderer_viewport.cpp#L700-L763) |
| 5. RGB-dependent coverage | `scripts/board_occlusion_sources.gd:722` includes full local and inherited modulation, polygon color and canvas modulation. The inherited shader repro also exposed a call to an engine method unavailable in GDScript. `scripts/board_occlusion_alpha.gd:248` now follows the script-visible parent and stops at a top-level canvas item. [Godot canvas parent semantics](https://github.com/godotengine/godot/blob/4.6.1-stable/scene/main/canvas_item.cpp#L527-L534) |

### First take and native commands

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-43 && \
  out="$(mktemp -d /private/tmp/labyrinth_codex/fel43-r1-native.XXXXXX)"
tools/fel43/native.sh ../qa-151 ../fel-38 "$out/first-take-dry" --dry-run
tools/fel43/native.sh ../qa-151 ../fel-38 "$out/motion"
```

```text
FEL43 MOTION DRY cases=7 output=/private/tmp/labyrinth_codex/fel43-r1-first-take/base1/times.json PASS
FEL43 FIRST_TAKE_DRY cases=7 capture_paths=2 files=fel43-dragon_move.png,fel43-enemy_turn.png pixel_readback=deferred PASS
FEL43 FIRST_TAKE_DRY missing_enemy_turn_rejected=true PASS
```

The first-take receipt lists both capture endpoints. The native launcher checks the actual 1920×1080 PNG set, including the board-region luma thresholds. The trace, short archive and three SAME_FRAME native commands are in the owner section below and use the same arguments for round 1. [First-take logs and fixture](/private/tmp/labyrinth_codex/fel43-r1-first-take)

### Review diagnostics

The temporary `tools/fel43/round1_probe.gd` runs through the task runner in the projects mounted by `counts.py`. Tuples are computes, early draws and cache hits for the final sample. The headless model exercises the production queue and scheduling decisions.

| Witness | Round 0 | Round 1 |
| --- | --- | --- |
| Mutated face indices | (0, 0, 1) | (1, 1, 0) |
| Texture-only atlas, nested tree entry, unknown atlas slot | (0, 0, 1) each | (1, 1, 0) each |
| Earlier source with a known atlas texture | (0, 0, 1) | (0, 0, 1) |
| Update when visible, update when parent visible, disabled | (0, 0, 1) each | (1, 1, 0) each |
| Unobserved pose while rim is hidden, then reveal | (0, 0, 1) on reveal | (1, 1, 0) on reveal |
| Update once and update always, with known order | (0, 0, 1) each | (0, 0, 1) each |
| Local and inherited RGB-dependent coverage | (0, 0, 1) each | (1, 1, 0) each |
| Packed polygon and UV edits reapplied from external arrays | (1, 1, 0) each | (1, 1, 0) each |

```text
FEL43 R1_REVIEW checks=15 failures=10 FAIL
FEL43 R1_REVIEW checks=15 failures=0 PASS
FEL43 R1 SMALL_KEYS phase_index=identical collect_unused=identical PASS
```

The round-0 inherited case also reported the unavailable `get_parent_item` call. The round-1 log is clean of script failures. [Round-0 and round-1 diagnostic logs](/private/tmp/labyrinth_codex/fel43-round1-review)

### Motion counts

Each cell lists fel-38 → round 0 → round 1. The dummy ordinary pass consumes one-shot viewport modes after the modeled early draw. The 180 requested motion frames retained round 0’s forced-draw, viewport, compute and cache-hit counts. The legacy covered attack and lunge samples took the conservative atlas fallback and returned to 86 viewports and computes each. [All 12 cases and per-frame counts](/private/tmp/labyrinth_codex/fel43-round1-counts) · [Exact table output](/private/tmp/labyrinth_codex/fel43-round1-counts.log)

| Motion | Frames | Forced draws | Viewports drawn | Computes | Cache hits | Mean scan µs/frame |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hero walk, three tiles | 54 | 54 → 54 → 54 | 162 → 96 → 96 | 162 → 96 → 96 | 108 → 174 → 174 | 8930.20 → 52.59 → 48.59 |
| Hero melee | 36 | 36 → 36 → 36 | 108 → 72 → 72 | 108 → 72 → 72 | 72 → 108 → 108 | 18598.11 → 54.78 → 54.44 |
| Hero ranged | 36 | 36 → 36 → 36 | 102 → 60 → 60 | 102 → 60 → 60 | 72 → 114 → 114 | 18503.67 → 67.28 → 56.94 |
| Enemy turn, two movers | 36 | 36 → 36 → 36 | 100 → 88 → 88 | 100 → 88 → 88 | 72 → 84 → 84 | 17622.67 → 71.44 → 66.03 |
| Vaeloryx walk | 18 | 18 → 18 → 18 | 51 → 51 → 51 | 51 → 51 → 51 | 0 → 0 → 0 | 3.78 → 24.61 → 26.28 |

### Matched scan timing

The fixed-60-Hz pre-draw profiler ran 240 samples per side with the native draw and compute represented by the queue model. The 13-actor scan averaged **32.600 µs on round 0 and 35.237 µs on round 1**, versus **14,279.800 µs on fel-38** in the original matched profile. The separate work of stamp collection increased from **3,057.917 µs to 4,703.192 µs** in this run. The corresponding pre-draw median was **3,950 µs → 5,723 µs**. Native smoke timing is pending. [Round-1 idle benchmark](/private/tmp/labyrinth_codex/fel43-r1-idle-value.log)

### Focused regression proof

Both SAME_FRAME headless paths ran 12 software samples with zero mismatches. The focused fel-38 thread, modes, shader, coverage, retirement, size, and archive checks passed. The short archive dry run built the plans and exercised the two sides headlessly. The fel-37 suite freshly rendered the modeled rest takes and reclassified the round-0 clip source rasters.

```text
FEL38 SAME_FRAME headless_samples=12 mismatches=0 PASS
FEL38 GATE_ARCHIVE cases=17 PASS
FEL37 NATIVE DRY idle_sides=0 idle_frames=0 rest_sides=2 gallery_per_side=4 PASS
FEL37 PHASES max_cycle=28 retained=28 steady_builds_60f=0 PASS
FEL37 PIXELS takes=90 changed=0 scope=modeled_rest galleries=68
```

[Focused logs](/private/tmp/labyrinth_codex/fel43-r1-focused) · [Rest and clip verification](/private/tmp/labyrinth_codex/fel43-r1-fel37-final.log) · [Short dry archive](/private/tmp/labyrinth_codex/fel43-r1-short-dry)

### Chosen defaults

Recent-idle storage still uses 28 poses per eligible source and 24 Mi texels total. The ordering guard uses pre-draw frames as the boundary for activation order. The launcher dry run covers the first base take. The manual review diagnostic uses 9×9 source viewports and a two-pixel translation. No `TODO_DESIGN` placeholders.


## Round 0

Uncommitted on `codex/fel-43` at `909115cb6`. The render-path change keeps the existing full-resolution alpha input and hole computation. Fresh native pixel parity and the smoke merge gate are pending.

## 1. Attribution

The fel-38 headless model confirmed one `force_draw(false, 0.0)` submission per sampled active-motion frame. A normal-fight submission contained two or three live body viewports. Vaeloryx motion also submitted two or three. Fel-38 already batched requests and reused its previous result when the raster held. The held and uncovered fixtures submitted zero draws. Vaeloryx and the ordinary encounter also had forced draws on idle frames because some visible rigs change continuously.

Every sampled request had a potentially visible rim. In the depth-4 move, 15 of 51 requests had no overlap with another retained body or attack row. Team rims still sample their own holes, so requiring a second subject would suppress a legitimate consumer. The separate overlap flag records retained show-through and attack rows. Both flags are modeled from draw bounds, opacity and bindings. The dummy backend cannot establish whether a particular pixel hit a hole.

The pre-draw CPU profile also identified a cost outside the forced render itself. Fel-38 used full raster arrays as dictionary keys, so its per-frame lifetime scan hashed the stamps of retained masks. The matched idle profile models the renderer submission. Its timing still includes GDScript stamping, selection and retirement.

The production trace prints once per wall-clock second in combat when `LABYRINTH_FEL43_TRACE=1`. It times the actual `force_draw` call and counts surviving compute jobs and submitted views. Request visibility is the on-screen rim-bounds test. The untraced path performs no timing or visibility collection. The headless smoke of the trace emitted the requested fields with zero native work, as expected for the dummy renderer. Only the owner’s native trace can quantify how much of the full smoke regression is attributable to the render submission.

## 2. Count effects and same-frame ordering

- `scripts/board_occlusion_sources.gd:1145` retains exact repeating idle masks for Crawler, Stone Warden and Vaeloryx. It compares complete raster inputs and continues to schedule fresh moving poses. This removed 156 of 523 viewport draws and computes across the five active-motion cases below. The reductions came from idle bodies present during motion.
- `scripts/board_occlusion_sources.gd:1211` and `scripts/board_occlusion_silhouettes.gd:895` retain the existing early draw when a dependent body atlas may run first. Admission requires the source to precede each sampling atlas in Godot’s ordinary viewport order. An earlier source with a cached mask can submit its current raw pose in the ordinary pass. The headless count savings below include this guard. [Godot 4.6.1 viewport ordering](https://github.com/godotengine/godot/blob/4.6.1-stable/servers/rendering/renderer_viewport.cpp#L84-L119)
- `scripts/board_occlusion_sources.gd:1231` stores the full raster separately from the small dictionary key. Equality and the existing authored stepped-idle capacity are retained. This changes neither the request count nor the phase-selection decision. The idle profile measures its effect on collection time.
- `scripts/board_occlusion_sources.gd:1270` caps the added cache independently of `MAX_STATIC_MASKS`. The existing material-binding and output-retirement path owns evicted masks.
- `scripts/board_occlusion_sources.gd:915`, `:1309` and `:1383` add the opt-in trace. The count model intercepts the same scheduling boundary headlessly.

One fresh mask was still needed in every sampled active-motion frame. The candidate reduced the payload in the forced submission, and saved two submissions each in the normal and behind-dragon idle samples. The depth-4 move was unchanged. In the reference model, a 28-entry history over all requested poses found no active-motion frame on which every request repeated. That rules out eliminating those submissions with simple recent-pose reuse on these takes. A different same-frame render integration remains a possible follow-up if the native gate fails. The archived compositor-based implementation logged eight Metal errors in its five-take run, leaving its earlier scheduling path unverified.

## 3. Motion timing harness

`tools/fel43/motion.gd` uses a four-enemy fight for the three-tile hero walk, melee, ranged and sequential two-enemy turn. It stages a separate walk on the restored Vaeloryx depth-4 encounter. It verifies the intended clips headlessly and writes a per-case array of frame intervals in microseconds for each native take. The two endpoint PNGs are captured outside the timed intervals. The launcher uses two interleaved passes in base, reference, branch order. The start-up check confirms that qa-151’s runtime and content match `beeec56ef`, while the fel-38 worktree is pinned to `909115cb6`.

## Headless proof

### Paired counts

These totals are fel-38 → fel-43. The JSON archives also record the body key, source viewport path, force membership and visibility flags for each request on each frame. Phase hits include held cached stamps. “Exact recurrences” is the instrumentation’s separate 28-entry history of issued requests, including one-shot motion poses. [Paired count archives and logs](/private/tmp/labyrinth_codex/fel43-motion-final)

| Case | Frames | Requests | Forced draws | Views | Computes | Phase hits | Phase misses | Visible requests | Other overlap | Exact recurrences |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| behind_dragon | 60 | 159 → 99 | 60 → 58 | 159 → 99 | 159 → 99 | 0 → 60 | 0 → 60 | 159 → 99 | 60 → 33 | 60 → 0 |
| covered_attack | 30 | 86 → 71 | 30 → 30 | 86 → 71 | 86 → 71 | 0 → 15 | 0 → 15 | 86 → 71 | 30 → 15 | 15 → 0 |
| covered_lunge | 30 | 86 → 62 | 30 → 30 | 86 → 62 | 86 → 62 | 0 → 24 | 0 → 6 | 86 → 62 | 30 → 6 | 24 → 0 |
| depth4_idle | 60 | 165 → 138 | 60 → 60 | 165 → 138 | 165 → 138 | 0 → 27 | 0 → 33 | 165 → 138 | 120 → 93 | 27 → 0 |
| dragon_move | 18 | 51 → 51 | 18 → 18 | 51 → 51 | 51 → 51 | 0 → 0 | 0 → 0 | 51 → 51 | 36 → 36 | 0 → 0 |
| enemy_turn_two_movers | 36 | 100 → 88 | 36 → 36 | 100 → 88 | 100 → 88 | 72 → 84 | 0 → 24 | 100 → 88 | 100 → 88 | 12 → 0 |
| held_idle | 60 | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| hero_melee | 36 | 108 → 72 | 36 → 36 | 108 → 72 | 108 → 72 | 72 → 108 | 0 → 36 | 108 → 72 | 108 → 72 | 36 → 0 |
| hero_ranged | 36 | 102 → 60 | 36 → 36 | 102 → 60 | 102 → 60 | 72 → 114 | 0 → 30 | 102 → 60 | 102 → 60 | 42 → 0 |
| hero_walk_3 | 54 | 162 → 96 | 54 → 54 | 162 → 96 | 162 → 96 | 108 → 174 | 0 → 42 | 162 → 96 | 162 → 96 | 66 → 0 |
| melee_uncovered | 30 | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| normal_idle | 60 | 159 → 96 | 60 → 58 | 159 → 96 | 159 → 96 | 120 → 183 | 0 → 57 | 159 → 96 | 159 → 96 | 63 → 0 |

```text
FEL43 MOTION DRY cases=12 output=/private/tmp/labyrinth_codex/fel43-motion-final/reference.json PASS
FEL43 MOTION DRY cases=12 output=/private/tmp/labyrinth_codex/fel43-motion-final/branch.json PASS
FEL43 MOTION DRY cases=12 output=/private/tmp/labyrinth_codex/fel43-focused/base-motion.json PASS
FEL43 TRACE frames=66 forced_draws=0 views_drawn=0 force_draw_usec=0 max_usec=0 computes=0 live_requests=0 visible_live=0
```

### Cache collection cost

Each side used 240 frames at fixed 60 Hz with modeled draw and compute submission. Values are fel-38 → fel-43. Coverage rebuilds were zero in all six runs. The before and after medians for a separate run without the collection timer were 25,114 → 3,683 µs in the crowded fixture. [Collection timing logs](/private/tmp/labyrinth_codex/fel43-idle-collect) · [First matched idle profile](/private/tmp/labyrinth_codex/fel43-idle-matched)

| Fixture | Mask builds | Live requests/frame | Mean collection µs/frame | Pre-draw p50 µs |
| --- | ---: | ---: | ---: | ---: |
| Vaeloryx depth 4 | 647 → 549 | 2.696 → 2.288 | 3.746 → 11.338 | 910 → 785 |
| 13-actor crowd | 675 → 539 | 2.812 → 2.246 | 14279.800 → 30.262 | 20921 → 3954 |
| Iskaldra active | 404 → 404 | 1.683 → 1.683 | 2.038 → 2.192 | 517 → 524 |

### Renderer and regression probes

The fel-37 headless suite exited 0 with 90 rest takes and 33,284 clip frames. These are software model comparisons. [Rest and clip suite logs and rasters](/private/tmp/labyrinth_codex/fel43-headless-suite)

```text
FEL37 PIXELS takes=90 changed=0 scope=modeled_rest galleries=68
FEL37 CLIP_PIXELS frames=4674 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=4180 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=4480 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=5144 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=5400 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=5446 changed=0 scope=modeled
FEL37 CLIP_PIXELS frames=3960 changed=0 scope=modeled
```

The focused fel-38 scheduling, fallback, opacity, style and lifetime probes exited 0. Both same-frame variants exercised the headless software sampler. The short native-plan dry run verified the fixture and cases without opening a window. The archive replay used older native captures. [Focused logs](/private/tmp/labyrinth_codex/fel43-focused) · [Short dry archive](/private/tmp/labyrinth_codex/fel43-short-dry) · [Archived native comparison](/private/tmp/labyrinth_codex/fel43-focused/pinned-replay/comparison)

```text
FEL38 SAME_FRAME headless_fixture=ready
FEL38 SAME_FRAME headless_samples=12 mismatches=0 PASS
FEL37 BATCH deferred_alive=true reused=true PASS
FEL37 COMPAT_RASTER gap_open=true PASS
FEL37 BUDGET_WITNESS sample=(2,3) kept=true PASS
FEL37 STAMP undo_fade rebuilds=2 stale=0 PASS
FEL37 LIFETIME static_after_room=0 PASS
FEL37 COMPAT_RASTER sprite_gap_open=true mesh_gap_open=true PASS
FEL37 COMPAT_FILTER fractional mismatches=0 PASS
FEL37 STAMP hidden_bone rebuilds=2 stale=0 PASS
FEL37 STAMP shader_param rebuilds=2 stale=0 PASS
FEL37 RETIRE queued_job stale_free=0 PASS
FEL37 RETIRE bound_rim stale_free=0 PASS
FEL37 PHASE_ROSTER units=45 stepped=19 longest=bile_bloomer max_cycle=28
FEL37 PHASES max_cycle=28 retained=28 steady_builds_60f=0 PASS
FEL37 COUNTS held_idle frames=60 atlas_updates=0 hole_mask_builds=0 shader_loop_max=0
FEL37 COUNTS melee_uncovered frames=30 atlas_updates=0 hole_mask_builds=47 shader_loop_max=0
FEL37 COUNTS behind_dragon frames=60 atlas_updates=60 hole_mask_builds=162 shader_loop_max=0
FEL37 COUNTS melee frames=30 atlas_updates=30 hole_mask_builds=76 shader_loop_max=0
FEL37 COUNTS lunge frames=30 atlas_updates=30 hole_mask_builds=77 shader_loop_max=0
FEL37 COUNTS vaeloryx_depth4 frames=60 atlas_updates=0 hole_mask_builds=159 shader_loop_max=0
FEL37 SHADER shader_loop_max=0 PASS
FEL37 PUSH_CONSTANTS shader_bytes=32 host_bytes=32 dispatch_sites=1 PASS
FEL37 TOPOLOGY exhaustive_3x3=512 seeded_13x17=500 changed=0
FEL37 EXTERIOR_WITNESS steps=4905 reference_budget=4096 kept=1 PASS
FEL38 GATE_ARCHIVE cases=17 PASS
FEL38 COMPAT_OPACITY before=1.0 opening=0.0 oracle=0.0 PASS
FEL38 STAMP_INSTANCE rebuilds=1 PASS
FEL38 STAMP_DEFAULT_TEXTURE rebuilds=1 PASS
FEL38 COMPAT_TEXTURES distinct=1 frames=3000 rebuilds=2999 PASS
FEL38 COMPAT_WRAP wrapped_hole=1.0 expected=1 PASS
FEL38 GLOW_RGB builds=0 samples=60 materials=2 stamp_revisions=0 PASS
FEL38 NO_3D tree_hits=0 source_hits=0 PASS
FEL38 TIME_CENSUS units=45 live_renderers=45 shaders=3 coverage_time=[] PASS
FEL38 THREAD model=separate setting=2 gpu=false software=true nested_draw_callbacks=0 PASS
FEL38 THREAD model=separate setting=1 gpu=false software=true nested_draw_callbacks=0 PASS
FEL38 SAFE simulated_rd=true compute=true PASS
FEL38 TIME_FLAP initial=true suppressed=true toggles=6 rebuilds=0 xray_frames=0 swap=true edit=true PASS
FEL38 DETACHED removed=true outside=4 reattached=4 PASS
FEL38 SKIPPED_SIZE undersized_writes=0 undersized_draws=0 queued=-1 completed=-1 restored_writes=1 restored_draws=1 size_reads=[2,3,4] PASS
FEL38 SHADER_INCLUDE time=true edit=true restored=true opacity_forms=4 PASS
FEL38 TIME rgb_kept=true holes_suppressed=true builds=0 board_legacy=true PASS
FEL38 STAMP_FORMS precision=1 indexed=1 prefix_array=1 suffix_array=1 global=2 PASS
FEL38 COMPAT_FORMS open=[1, 1, 1, 1, 1, 1] uv_mismatches=0 PASS
FEL38 MODES during=[[0, 1, 0]] restored=[0, 0, 1] freed_removed=true PASS
FEL38 COMPUTE_RETRY transient=[attempts=2 lookup=2 writes=1 prepares=1 software=false] pipeline=[attempts=1 lookup=0 writes=0 prepares=1 software=true] PASS
FEL13 FOCUSED PASS checks=42 failures=0
FEL02 FOCUSED PASS checks=122 failures=0
RD02 FOCUSED: PASS (5472 checks, 0 failures)
FEL35 MOTION clip_frames=240 live_frames=12 fade_frames=8 depth=1 self_excluded=1 moving_cover=pass death=pass PASS
FEL35 F33_PREVIEW hidden_before=0 after=0
FEL35 F33_HIT_REST lancer outline_restored=true frames=36
FEL35 F33_FADE texture_uploads_per_fade=0 -> 0
FEL35 F33_PROCEDURAL wrong_px=0
FEL35 F33_DARK_ORIGIN covered_outline_drawn=true
FEL35 F33_FOREGROUND_MOVING dots_on_front_body_px=0
FEL35 F33_HOVER_DIM alpha_floor=0.300 alpha_dots=0.300 equal=true
FEL35 R2_THROW blocker_order=paint rim_above_airborne=true dots_above_rim=true
FEL35 R2_LUNGE rise_on=true fall_off=true
FEL35 R2_DISSOLVE blocker_retired_at_frame=0 dissolve_start=0 checker_px_after=0 evidence=shader-count
FEL35 R2_AIM checker_alpha_equal=true
FEL35 R2_ATLAS held_pose_updates_per_120_frames=1
FEL35 R2_ATLAS_PADDING overlap=true binding=false
REG gear_stamp_changed=true zoom_changed_rect=true zoom_reused_stamp=true illusion_has_own_texture=true preview_has_team_rim=false
REG atlas_regions_2_sprites_3_builds=2
SAVE_QUIT start builds=21 connected=true
SAVE_QUIT title=true cache_alive=false callback_connected=false
FEL37 STAMP_COST side=candidate case=vaeloryx_depth4 frames=60 actors=3 avg_usec=645.27 p50_usec=594 p95_usec=891
TEST RESULT: PASS board surface presentation
ENEMY INTENT TOP EDGE PROBE: PASS
Ran 25 tests in 5.125s
OK
Ran 3 tests in 0.065s
OK
PASS: Rules text lint (16 existing hits)
FEL37 NATIVE DRY idle_sides=0 idle_frames=0 rest_sides=2 gallery_per_side=4 PASS
FEL37 NATIVE_PIXELS takes=5 changed=0 comparison=/private/tmp/labyrinth_codex/fel43-focused/pinned-replay/comparison
FEL38 GATE_REPLAY reference_errors=8 branch_errors=0 comparison_exit=0 PASS
```

The compact intent proof reports its artifact directory in `tests-enemy_intent_top_edge_probe.log`. No fresh native captures were produced in the sandbox. The dummy renderer emits the existing macOS certificate diagnostic. The older full census dry plan and archived budget-corpus comparison need their original inputs, which are absent at the paths in the fel-38 handoff. The fresh rest and clip suite, budget witness and topology checks above ran.

The following assertions failed on both the fel-38 reference and this branch. [Paired regression logs](/private/tmp/labyrinth_codex/fel43-focused)

```text
COMBAT BOARD PROJECTION TEST: FAIL (1 errors)
ERROR: FEL33 MOTION effect-only action must hide the actor without rebuilding the prop checker
ERROR: Show-all proof should exercise an enemy health bar beneath another enemy's contextual intent layer
ERROR: Show-all proof should visibly expose the active intent control and shortcut
```

### Reproduce the paired headless measurements

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-43 && \
  out="$(mktemp -d /private/tmp/labyrinth_codex/fel43-headless.XXXXXX)" && \
  fixture=/private/tmp/labyrinth_codex/fel38-review2/fixture

python3 tools/fel43/counts.py "$out/counts" "$fixture"
FEL37_TASK_ID=fel-43 python3 tools/fel38/idle_profile.py "$out/idle" \
  --reference 909115cb6 --fixture "$fixture"
FEL37_TASK_ID=fel-43 tools/fel37/headless.sh ../fel-38 "$out/fel37"
python3 tools/godot_task_runner.py --task-id fel-43 --stream -- godot --headless \
  --path . --script tools/fel38/same_frame.gd
```

## Proof for the design owner

Run the trace separately from timing pairs. The trace is in `smoke-trace/godot.log`. Each motion take writes `times.json`, `walk.avi` and a manifest with the two 1920×1080 PNG paths. The launcher creates and verifies the depth-4 fixture using `tools/inspection_fixture.py`, with its receipt in `motion/fixture.log`.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-43 && \
  out="$(mktemp -d /private/tmp/labyrinth_codex/fel43-native.XXXXXX)" && \
  LABYRINTH_FEL43_TRACE=1 LABYRINTH_CEL_LOOK=all \
    python3 tools/smoke_recording/record.py --out "$out/smoke-trace"

tools/fel43/native.sh ../qa-151 ../fel-38 "$out/motion"

/Users/borgerding/workspace/Labyrinth.worktrees/peer-benchmark/spec/peer_benchmark/director_tools/fel43_realtime_probe.sh \
  "$out/motion/fixture.log" fel43-v2r3-realtime

FEL37_TASK_ID=fel-43 FEL37_REFERENCE_REV=909115cb6 FEL37_REFERENCE_WORKTREE=../fel-38 \
  tools/fel37/native.sh ../qa-151 "$out/short" --short

python3 tools/visual_probe_runner.py tools/fel38/same_frame.gd --task-id fel-43 --no-headless \
  --display-driver macos --audio-driver Dummy --rendering-method mobile --rendering-driver metal \
  --expect-size 1920x1080 --proof-contract tools/fel38/same_frame_contract.json \
  --result-manifest "$out/same-frame-metal.json"

python3 tools/visual_probe_runner.py tools/fel38/same_frame.gd --task-id fel-43 --no-headless \
  --display-driver macos --audio-driver Dummy --rendering-method gl_compatibility --rendering-driver opengl3_angle \
  --expect-size 1920x1080 --proof-contract tools/fel38/same_frame_contract.json \
  --result-manifest "$out/same-frame-compatibility.json"

python3 tools/visual_probe_runner.py tools/fel38/same_frame.gd --task-id fel-43 --no-headless \
  --display-driver macos --audio-driver Dummy --rendering-method mobile --rendering-driver metal \
  --expect-size 1920x1080 --proof-contract tools/fel38/same_frame_contract.json \
  --result-manifest "$out/same-frame-recent-idle.json" -- --recent-idle
```

The short launcher gates the logs and reports `FEL37 NATIVE_PIXELS takes=5 changed=<n>`. Both standard same-frame takes require zero mismatches. The extra Metal witness alternates two exact rasters through the new cache, checks the source copied by the body atlas and expects one or two builds across 12 samples, depending on whether the initial pose was rendered before sampling started.

## Chosen defaults

- The recent idle history retains 28 exact poses per eligible source and at most 24 Mi texels in the added R8 mask cache. Existing static and stepped-idle capacities retain their own bounds.
- The timing fixture uses 60 Hz, 60 settle frames, 18 frames per walk tile and 36 frames per hero attack. The legacy gallery samples use 30 motion frames with 60-frame holds. The model warms for 12 frames after settling. All actor and tile placements live in the debug harness. The extra native witness places its atlas preview at `(680, 240)`.
- The native harness uses a 240-second timeout per take. The one-second trace windows use wall time.

## Open issues

- The trace and both native gates, the matched motion timing and the full smoke gate remain for the owner. The target is all three combat cohorts within +4 percentage points of base and recording speed at least 100%.
- The pinned reference reproduces the projection probe, fel-33 motion and intent show-all failures below.
- No `TODO_DESIGN` placeholders.

