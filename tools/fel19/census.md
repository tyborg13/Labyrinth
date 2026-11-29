# Hero-turn pacing census

Production Continue, Normal Combat speed, Reduced motion off, 100% UI scale and cel look all. Measurements are wall milliseconds from the input event that confirms the action. Headless feedback and contact are presentation submissions at simulated draw boundaries. The native pass records real draws and supplies whole-frame stillness. See [result.md](result.md) for the method.

## Headless measurements

| Fixture | Action | Card | First feedback (ms) | Contact (ms) | Input ready (ms) | Last fade (ms) | Blocked tail (ms) | Still runs | Flags |
|---|---|---|---:|---:|---:|---:|---:|---:|---|
| 02-s0-seed12-0-1_3-t7 | 4 Killing blow | quick_stab | 101.5 | 577.4 | 2446.2 | 997.0 | 1449.2 | pending native | first feedback, input ready, blocked tail |
| 02-s0-seed12-0-1_3-t7 | 8a Back-to-back opener | patch_up | 63.0 | 379.9 | 1226.4 | 671.3 | 555.1 | pending native | first feedback, blocked tail |
| 02-s0-seed12-0-1_3-t7 | 8b Back-to-back follow-up | whirlwind_slash | 71.2 | 392.3 | 1867.2 | 820.3 | 1046.9 | pending native | first feedback, blocked tail |
| 05-s2-seed1-2-9_-7-t2 | 2 Single-target ranged | dull_bolt | 131.1 | 697.5 | 1689.0 | 1071.7 | 617.3 | pending native | first feedback, input ready, blocked tail |
| 05-s2-seed1-2-9_-7-t2 | 6 Movement card | guarded_step | 73.4 | 847.1 | 1773.8 | 1227.9 | 545.9 | pending native | first feedback, input ready, blocked tail |
| 07-s4-seed1-4-19_-19-t4 | 5 Self card | brace | 90.7 | 360.7 | 1207.8 | 657.3 | 550.5 | pending native | first feedback, input ready, blocked tail |
| 11-s4-seed12-4-19_-14-t4 | 7a One-tile walk | — | 109.6 | 583.1 | 1245.6 | 1034.4 | 211.1 | pending native | first feedback, input ready |
| 11-s4-seed12-4-19_-14-t4 | 7b Four-tile walk | — | 108.3 | 578.3 | 2795.8 | 2579.8 | 216.0 | pending native | first feedback, input ready |
| 12-s1-seed1-1-7_-3-t3 | 1 Single-target melee | quick_stab | 85.8 | 594.2 | 1554.8 | 963.9 | 590.9 | pending native | first feedback, input ready, blocked tail |
| 12-s1-seed1-1-7_-3-t3 | 3 Area attack | whirlwind_slash | 55.9 | 450.1 | 1185.9 | 839.5 | 346.4 | pending native | first feedback, blocked tail |

### Headless setup and input witnesses

| Fixture | Action | Setup | Resolved outcome | Accepted next input | Attempts |
|---|---|---|---|---|---:|
| 02-s0-seed12-0-1_3-t7 | 4 | Hand set: guarded_step swapped with quick_stab from draw | enemy 4 died | patch_up entered card selection | 294 |
| 02-s0-seed12-0-1_3-t7 | 8a | Saved hand and state | hero Block increased | whirlwind_slash entered card selection | 158 |
| 02-s0-seed12-0-1_3-t7 | 8b | Saved hand and state | area hit enemies [4, 5] | hero tile opened movement selection | 200 |
| 05-s2-seed1-2-9_-7-t2 | 2 | Hand set: whirlwind_slash swapped with dull_bolt from draw | ranged hit enemy 3 | patch_up entered card selection | 188 |
| 05-s2-seed1-2-9_-7-t2 | 6 | Saved hand and state | card moved hero (5, 2) → (5, 3) | patch_up entered card selection | 208 |
| 07-s4-seed1-4-19_-19-t4 | 5 | Saved hand and state | hero Block increased | guarded_step entered card selection | 147 |
| 11-s4-seed12-4-19_-14-t4 | 7a | Saved hand and state | walked 1 tile(s) [(3, 6), (2, 6)] | cinder_patch entered card selection | 82 |
| 11-s4-seed12-4-19_-14-t4 | 7b | Movement pool 2 → 4 via two active Rites of Tailwinds | walked 4 tile(s) [(3, 6), (3, 7), (4, 7), (5, 7), (6, 7)] | cinder_patch entered card selection | 238 |
| 12-s1-seed1-1-7_-3-t3 | 1 | Hand set: guarded_step swapped with quick_stab from draw | melee hit enemy 1 | brace entered card selection | 173 |
| 12-s1-seed1-1-7_-3-t3 | 3 | Saved hand and state | area hit enemies [1, 3] | brace entered card selection | 85 |

The second card was confirmed 37.9 ms after the accepted selection input, including its synchronous handler. The gap after that handler returned was 0.6 ms with no deliberate frame wait.

### Headless flags

Times are relative to each action's confirm. The blocked-tail interval starts at the last observed fade. The brief supplies no input-ready limit for 8a or 8b.

| Fixture | Action | Flag | Start–end (ms) | Measure (ms) | Limit (ms) |
|---|---|---|---:|---:|---:|
| 02-s0-seed12-0-1_3-t7 | 4 | first feedback | 0.0–101.5 | 101.5 | >50 |
| 02-s0-seed12-0-1_3-t7 | 4 | input ready | 0.0–2446.2 | 2446.2 | >1400 |
| 02-s0-seed12-0-1_3-t7 | 4 | blocked tail | 997.0–2446.2 | 1449.2 | >250 |
| 02-s0-seed12-0-1_3-t7 | 8a | first feedback | 0.0–63.0 | 63.0 | >50 |
| 02-s0-seed12-0-1_3-t7 | 8a | blocked tail | 671.3–1226.4 | 555.1 | >250 |
| 02-s0-seed12-0-1_3-t7 | 8b | first feedback | 0.0–71.2 | 71.2 | >50 |
| 02-s0-seed12-0-1_3-t7 | 8b | blocked tail | 820.3–1867.2 | 1046.9 | >250 |
| 05-s2-seed1-2-9_-7-t2 | 2 | first feedback | 0.0–131.1 | 131.1 | >50 |
| 05-s2-seed1-2-9_-7-t2 | 2 | input ready | 0.0–1689.0 | 1689.0 | >900 |
| 05-s2-seed1-2-9_-7-t2 | 2 | blocked tail | 1071.7–1689.0 | 617.3 | >250 |
| 05-s2-seed1-2-9_-7-t2 | 6 | first feedback | 0.0–73.4 | 73.4 | >50 |
| 05-s2-seed1-2-9_-7-t2 | 6 | input ready | 0.0–1773.8 | 1773.8 | >1400 |
| 05-s2-seed1-2-9_-7-t2 | 6 | blocked tail | 1227.9–1773.8 | 545.9 | >250 |
| 07-s4-seed1-4-19_-19-t4 | 5 | first feedback | 0.0–90.7 | 90.7 | >50 |
| 07-s4-seed1-4-19_-19-t4 | 5 | input ready | 0.0–1207.8 | 1207.8 | >900 |
| 07-s4-seed1-4-19_-19-t4 | 5 | blocked tail | 657.3–1207.8 | 550.5 | >250 |
| 11-s4-seed12-4-19_-14-t4 | 7a | first feedback | 0.0–109.6 | 109.6 | >50 |
| 11-s4-seed12-4-19_-14-t4 | 7a | input ready | 0.0–1245.6 | 1245.6 | >900 |
| 11-s4-seed12-4-19_-14-t4 | 7b | first feedback | 0.0–108.3 | 108.3 | >50 |
| 11-s4-seed12-4-19_-14-t4 | 7b | input ready | 0.0–2795.8 | 2795.8 | >1400 |
| 12-s1-seed1-1-7_-3-t3 | 1 | first feedback | 0.0–85.8 | 85.8 | >50 |
| 12-s1-seed1-1-7_-3-t3 | 1 | input ready | 0.0–1554.8 | 1554.8 | >900 |
| 12-s1-seed1-1-7_-3-t3 | 1 | blocked tail | 963.9–1554.8 | 590.9 | >250 |
| 12-s1-seed1-1-7_-3-t3 | 3 | first feedback | 0.0–55.9 | 55.9 | >50 |
| 12-s1-seed1-1-7_-3-t3 | 3 | blocked tail | 839.5–1185.9 | 346.4 | >250 |

### Headless beat breakdown

Sorted by median. Spans can overlap. Durations that were still active at the input boundary are excluded from the ranking. The first five rows link to the production code that sets or owns each measured wait.

| Beat | Samples | Median (ms) | Max (ms) | Production source |
|---|---:|---:|---:|---|
| **caption shown** | 10 | 1241.0 | 2687.5 | Retained caption lifetime. The card and movement finish paths clear it after playback. The caption has no independent timer on this path. [`scripts/run_scene.gd:27266`](../../scripts/run_scene.gd#L27266) |
| **death animation** | 3 | 992.7 | 994.5 | Death sequence uses the longest active unit or burst clock. The production scene selects the unit's cadence and adds the settle. [`scripts/maquette_cutout_runtime/death_sequence.gd:62`](../../scripts/maquette_cutout_runtime/death_sequence.gd#L62) |
| **action** | 11 | 581.2 | 2690.2 | Dispatch span covering the selected action's playback, outcomes and cleanup. [`scripts/run_scene.gd:23816`](../../scripts/run_scene.gd#L23816) |
| **number on screen** | 13 | 579.7 | 590.2 | Lifetime of each visible popup, including render sampling and any hit stop. [`scripts/floating_combat_text.gd:24`](../../scripts/floating_combat_text.gd#L24) |
| **surface effect** | 6 | 579.7 | 582.6 | Attack feedback samples the authored surface presentation. The frame span can overlap other board feedback. [`scripts/run_scene.gd:24083`](../../scripts/run_scene.gd#L24083) |
| contact to last number gone | 10 | 565.8 | 2217.4 | Derived interval from contact to the last numeric popup leaving the board. Also affected by stagger, hit stop and presentation clock sampling. [`scripts/floating_combat_text.gd:24`](../../scripts/floating_combat_text.gd#L24) |
| unit move | 3 | 525.5 | 2072.8 | Travel uses the renderer cadence and the frame count calculated for each segment. [`scripts/run_scene.gd:25660`](../../scripts/run_scene.gd#L25660) |
| sampled playback | 11 | 525.0 | 2072.5 | Samples the caller's frame count and cadence on the presentation clock. [`scripts/run_scene.gd:23073`](../../scripts/run_scene.gd#L23073) |
| defeated body held | 3 | 374.7 | 452.3 | Retains the defeated actor during the attack feedback before the death sequence. [`scripts/run_scene.gd:23515`](../../scripts/run_scene.gd#L23515) |
| turn-order rail | 8 | 313.0 | 1067.3 | Rail transition combines authored settle, style, and removal/dissolve clocks. [`scripts/run_scene.gd:1207`](../../scripts/run_scene.gd#L1207) |
| camera move | 7 | 311.7 | 428.0 | The camera-kick tween uses this amplitude-dependent duration. [`scripts/combat_pacing.gd:95`](../../scripts/combat_pacing.gd#L95) |
| feedback deadline | 8 | 270.4 | 273.7 | Waits for the popup timeline and overlapping companions to finish. [`scripts/run_scene.gd:22831`](../../scripts/run_scene.gd#L22831) |
| card flight to pile | 8 | 249.8 | 362.4 | Authored pile flight runs alongside the board consequence. [`scripts/run_scene.gd:22300`](../../scripts/run_scene.gd#L22300) |
| card launch and hold | 8 | 206.6 | 235.3 | Card launch tween followed by the center hold timer in the same function. [`scripts/run_scene.gd:22259`](../../scripts/run_scene.gd#L22259) |
| floating feedback | 10 | 170.6 | 553.4 | Chooses feedback duration, overlap advance and elapsed credit. [`scripts/run_scene.gd:22847`](../../scripts/run_scene.gd#L22847) |
| wind-up to contact | 5 | 128.5 | 200.1 | Derived interval from first attack pose to the attack library's feedback threshold. [`scripts/run_scene.gd:22998`](../../scripts/run_scene.gd#L22998) |
| card departure lead | 8 | 83.2 | 89.4 | Wait for the first departure frames before starting board resolution. [`scripts/run_scene.gd:22154`](../../scripts/run_scene.gd#L22154) |
| hit stop | 7 | 76.8 | 110.2 | Damage and lethality choose the real-time hit-stop length. [`scripts/combat_hit_stop.gd:19`](../../scripts/combat_hit_stop.gd#L19) |
| post-action settle | 8 | 37.5 | 43.6 | After the popup deadline, redraws and awaits the card resolution's 0.04-second timer. [`scripts/run_scene.gd:23433`](../../scripts/run_scene.gd#L23433) |
| hand refresh | 20 | 3.3 | 6.5 | Synchronous hand UI publication. Close-slide motion can continue after input is accepted. [`scripts/run_scene.gd:16330`](../../scripts/run_scene.gd#L16330) |
| locked hand capture | 17 | 0.1 | 0.1 | Commits the current hand layout and may await a draw to capture the locked hand. [`scripts/run_scene.gd:10207`](../../scripts/run_scene.gd#L10207) |
| defeat playback | 21 | 0.0 | 1086.5 | Aggregate defeat coroutine, including break effects and any unit or terrain settle. [`scripts/run_scene.gd:23115`](../../scripts/run_scene.gd#L23115) |

## Native renderer measurements

Real-renderer captures at 1920×1080 and 100% UI scale. [Capture directory](captures/native.r6pGgE/).

| Fixture | Video | Frames | Median readback (ms) | Median / max frame interval (ms) | Pixel still runs |
|---|---|---:|---:|---:|---|
| 02-s0-seed12-0-1_3-t7 | [MP4 with audio](captures/native.r6pGgE/02-s0-seed12-0-1_3-t7/02-s0-seed12-0-1_3-t7.mp4) | 186 | 7.2 | 13.0 / 78.6 | [Intervals](captures/native.r6pGgE/02-s0-seed12-0-1_3-t7/still-runs.txt) |
| 05-s2-seed1-2-9_-7-t2 | [MP4 with audio](captures/native.r6pGgE/05-s2-seed1-2-9_-7-t2/05-s2-seed1-2-9_-7-t2.mp4) | 161 | 7.3 | 13.4 / 56.9 | [Intervals](captures/native.r6pGgE/05-s2-seed1-2-9_-7-t2/still-runs.txt) |
| 07-s4-seed1-4-19_-19-t4 | [MP4 with audio](captures/native.r6pGgE/07-s4-seed1-4-19_-19-t4/07-s4-seed1-4-19_-19-t4.mp4) | 50 | 7.2 | 12.4 / 57.6 | [Intervals](captures/native.r6pGgE/07-s4-seed1-4-19_-19-t4/still-runs.txt) |
| 11-s4-seed12-4-19_-14-t4 | [MP4 with audio](captures/native.r6pGgE/11-s4-seed12-4-19_-14-t4/11-s4-seed12-4-19_-14-t4.mp4) | 196 | 7.7 | 17.5 / 81.0 | [Intervals](captures/native.r6pGgE/11-s4-seed12-4-19_-14-t4/still-runs.txt) |
| 12-s1-seed1-1-7_-3-t3 | [MP4 with audio](captures/native.r6pGgE/12-s1-seed1-1-7_-3-t3/12-s1-seed1-1-7_-3-t3.mp4) | 137 | 7.3 | 12.4 / 59.3 | [Intervals](captures/native.r6pGgE/12-s1-seed1-1-7_-3-t3/still-runs.txt) |

| Fixture | Action | Card | First feedback (ms) | Contact (ms) | Input ready (ms) | Last fade (ms) | Blocked tail (ms) | Still runs | Flags |
|---|---|---|---:|---:|---:|---:|---:|---:|---|
| 02-s0-seed12-0-1_3-t7 | 4 Killing blow | quick_stab | 46.2 | 573.6 | 1024.0 | 1016.2 | 7.8 | 0 | — |
| 02-s0-seed12-0-1_3-t7 | 8a Back-to-back opener | patch_up | 33.8 | 380.6 | 711.6 | 704.4 | 7.2 | 0 | — |
| 02-s0-seed12-0-1_3-t7 | 8b Back-to-back follow-up | whirlwind_slash | 49.0 | 409.9 | 851.8 | 843.5 | 8.4 | 0 | — |
| 05-s2-seed1-2-9_-7-t2 | 2 Single-target ranged | dull_bolt | 49.2 | 683.1 | 1083.7 | 1075.8 | 8.0 | 0 | input ready |
| 05-s2-seed1-2-9_-7-t2 | 6 Movement card | guarded_step | 43.9 | 861.2 | 1267.8 | 1261.5 | 6.3 | 0 | — |
| 07-s4-seed1-4-19_-19-t4 | 5 Self card | brace | 49.6 | 367.7 | 697.5 | 689.9 | 7.6 | 0 | — |
| 11-s4-seed12-4-19_-14-t4 | 7a One-tile walk | — | 52.9 | 551.5 | 1056.9 | 1048.5 | 8.4 | 0 | first feedback, input ready |
| 11-s4-seed12-4-19_-14-t4 | 7b Four-tile walk | — | 72.5 | 568.2 | 2605.8 | 2597.6 | 8.2 | 0 | first feedback, input ready |
| 12-s1-seed1-1-7_-3-t3 | 1 Single-target melee | quick_stab | 52.0 | 596.8 | 1009.3 | 1002.9 | 6.4 | 0 | first feedback, input ready |
| 12-s1-seed1-1-7_-3-t3 | 3 Area attack | whirlwind_slash | 34.8 | 455.4 | 891.6 | 883.0 | 8.7 | 0 | — |

### Native setup and input witnesses

| Fixture | Action | Setup | Resolved outcome | Accepted next input | Attempts |
|---|---|---|---|---|---:|
| 02-s0-seed12-0-1_3-t7 | 4 | Hand set: guarded_step swapped with quick_stab from draw | enemy 4 died | patch_up entered card selection | 80 |
| 02-s0-seed12-0-1_3-t7 | 8a | Saved hand and state | hero Block increased | whirlwind_slash entered card selection | 51 |
| 02-s0-seed12-0-1_3-t7 | 8b | Saved hand and state | area hit enemies [4, 5] | hero tile opened movement selection | 53 |
| 05-s2-seed1-2-9_-7-t2 | 2 | Hand set: whirlwind_slash swapped with dull_bolt from draw | ranged hit enemy 3 | patch_up entered card selection | 80 |
| 05-s2-seed1-2-9_-7-t2 | 6 | Saved hand and state | card moved hero (5, 2) → (5, 3) | patch_up entered card selection | 79 |
| 07-s4-seed1-4-19_-19-t4 | 5 | Saved hand and state | hero Block increased | guarded_step entered card selection | 49 |
| 11-s4-seed12-4-19_-14-t4 | 7a | Saved hand and state | walked 1 tile(s) [(3, 6), (2, 6)] | cinder_patch entered card selection | 53 |
| 11-s4-seed12-4-19_-14-t4 | 7b | Movement pool 2 → 4 via two active Rites of Tailwinds | walked 4 tile(s) [(3, 6), (3, 7), (4, 7), (5, 7), (6, 7)] | cinder_patch entered card selection | 141 |
| 12-s1-seed1-1-7_-3-t3 | 1 | Hand set: guarded_step swapped with quick_stab from draw | melee hit enemy 1 | brace entered card selection | 74 |
| 12-s1-seed1-1-7_-3-t3 | 3 | Saved hand and state | area hit enemies [1, 3] | brace entered card selection | 61 |

The second card was confirmed 22.3 ms after the accepted selection input, including its synchronous handler. The gap after that handler returned was 0.2 ms with no deliberate frame wait.

### Native flags

Times are relative to each action's confirm. The blocked-tail interval starts at the last observed fade. The brief supplies no input-ready limit for 8a or 8b.

| Fixture | Action | Flag | Start–end (ms) | Measure (ms) | Limit (ms) | MP4 start–end (s) |
|---|---|---|---:|---:|---:|---:|
| 05-s2-seed1-2-9_-7-t2 | 2 | input ready | 0.0–1083.7 | 1083.7 | >900 | 0.008–1.092 |
| 11-s4-seed12-4-19_-14-t4 | 7a | first feedback | 0.0–52.9 | 52.9 | >50 | 0.006–0.058 |
| 11-s4-seed12-4-19_-14-t4 | 7a | input ready | 0.0–1056.9 | 1056.9 | >900 | 0.006–1.062 |
| 11-s4-seed12-4-19_-14-t4 | 7b | first feedback | 0.0–72.5 | 72.5 | >50 | 1.075–1.148 |
| 11-s4-seed12-4-19_-14-t4 | 7b | input ready | 0.0–2605.8 | 2605.8 | >1400 | 1.075–3.681 |
| 12-s1-seed1-1-7_-3-t3 | 1 | first feedback | 0.0–52.0 | 52.0 | >50 | 0.007–0.059 |
| 12-s1-seed1-1-7_-3-t3 | 1 | input ready | 0.0–1009.3 | 1009.3 | >900 | 0.007–1.017 |

### Native beat breakdown

Sorted by median. Spans can overlap. Durations that were still active at the input boundary are excluded from the ranking. The first five rows link to the production code that sets or owns each measured wait.

| Beat | Samples | Median (ms) | Max (ms) | Production source |
|---|---:|---:|---:|---|
| **unit move** | 3 | 526.2 | 2077.5 | Travel uses the renderer cadence and the frame count calculated for each segment. [`scripts/run_scene.gd:26010`](../../scripts/run_scene.gd#L26010) |
| **sampled playback** | 9 | 522.3 | 2077.3 | Samples the caller's frame count and cadence on the presentation clock. [`scripts/run_scene.gd:23343`](../../scripts/run_scene.gd#L23343) |
| **action** | 7 | 414.5 | 654.2 | Dispatch span covering the selected action's playback, outcomes and cleanup. [`scripts/run_scene.gd:24139`](../../scripts/run_scene.gd#L24139) |
| **defeated body held** | 2 | 366.4 | 366.4 | Retains the defeated actor during the attack feedback before the death sequence. [`scripts/run_scene.gd:23831`](../../scripts/run_scene.gd#L23831) |
| **surface effect** | 2 | 330.1 | 405.5 | Attack feedback samples the authored surface presentation. The frame span can overlap other board feedback. [`scripts/run_scene.gd:24423`](../../scripts/run_scene.gd#L24423) |
| camera move | 7 | 323.0 | 442.6 | The camera-kick tween uses this amplitude-dependent duration. [`scripts/combat_pacing.gd:96`](../../scripts/combat_pacing.gd#L96) |
| card flight to pile | 8 | 257.9 | 371.5 | Authored pile flight runs alongside the board consequence. [`scripts/run_scene.gd:22534`](../../scripts/run_scene.gd#L22534) |
| card launch and hold | 8 | 236.6 | 247.0 | Card launch tween followed by the center hold timer in the same function. [`scripts/run_scene.gd:22493`](../../scripts/run_scene.gd#L22493) |
| wind-up to contact | 5 | 143.6 | 209.1 | Derived interval from first attack pose to the attack library's feedback threshold. [`scripts/run_scene.gd:23268`](../../scripts/run_scene.gd#L23268) |
| floating feedback | 8 | 99.2 | 207.8 | Chooses feedback duration, overlap advance and elapsed credit. [`scripts/run_scene.gd:23112`](../../scripts/run_scene.gd#L23112) |
| card departure lead | 8 | 83.4 | 95.9 | Wait for the first departure frames before starting board resolution. [`scripts/run_scene.gd:22370`](../../scripts/run_scene.gd#L22370) |
| hit stop | 7 | 72.2 | 109.9 | Damage and lethality choose the real-time hit-stop length. [`scripts/combat_hit_stop.gd:19`](../../scripts/combat_hit_stop.gd#L19) |
| locked hand capture | 18 | 4.6 | 12.3 | Commits the current hand layout and may await a draw to capture the locked hand. [`scripts/run_scene.gd:10214`](../../scripts/run_scene.gd#L10214) |
| hand refresh | 20 | 1.9 | 3.3 | Synchronous hand UI publication. Close-slide motion can continue after input is accepted. [`scripts/run_scene.gd:16366`](../../scripts/run_scene.gd#L16366) |
| defeat playback | 7 | 0.0 | 0.0 | Aggregate defeat coroutine, including break effects and any unit or terrain settle. [`scripts/run_scene.gd:23386`](../../scripts/run_scene.gd#L23386) |
| post-action settle | 1 | 0.0 | 0.0 | After the popup deadline, redraws and awaits the card resolution's 0.04-second timer. [`scripts/run_scene.gd:23735`](../../scripts/run_scene.gd#L23735) |
