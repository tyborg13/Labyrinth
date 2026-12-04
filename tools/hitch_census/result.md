
## perf-174b r3 · Quick-start accounting and variant review

The readiness check keeps release’s final presentation boundary and latches its first ready result. The subsequent prewarm join checks its deadline on process ticks. It leaves a 16 ms admission guard and waits through at most one in-flight draw, with the first process tick after that draw starting reveal. The recovery proof uses a bound of deadline plus the measured draw duration plus one frame.

Paid work reserves its estimated cost before attachment. The last admitted interval can exceed the allowance by at most its measured bill minus its estimate, including setup. Completion and cancellation both replace the reservation with elapsed cost. The 900 ms draw fixture billed 2,100 ms after reserving 240.446 ms with 1,200 ms already spent. It admitted no further paid work.

### Native-1203j r2 at 1.0 s

| Loading/prepare interval | Candidate ms | Release ms | Delta ms |
|---|---:|---:|---:|
| Prewarm submission or new cache file | 9,710.410 | 7,807.666 | +1,902.744 |
| Neither, retained observations | 499.326 | 172.310 | +327.016 |
| Neither, short intervals omitted from the trace | 966.531 | 902.811 | +63.720 |

Candidate work frames were 311–330, 333, 356, 359 and 384. Release work frames were 321–333, 337, 360 and 381. The already billed draw, setup and wait intervals totaled 1,335.633 ms. The incremental work-associated amount was 567.111 ms. The per-process allowance debits that measured quick-start overhead at the first paid admission when the title ground baseline is incomplete. It also includes the elapsed portion of the current presentation interval in the admission check. Release baseline recipes stay unbilled, in release order.

Retained variance frames in the candidate were 335 (103.91 ms), 336 (51.63), 357 (71.39), 358 (94.57), 385 (86.99), 386 (73.80) and 407 (17.03). Release retained variance frames were 362 (31.09 ms), 382 (69.23), 383 (56.53) and 403 (15.47). Including the 2.20 ms startup difference, the two strata account for the 960.05 ms unbilled remainder. The native census prints frame lists for both strata on the next run.

Candidate loading frame 356 took 1,278.68 ms. Release frame 360 took 1,014.94 ms with the same three new cache files and four canvas compilations. Both frames include the live enemy-shadow dissolve and pixel-trail contact glint and composite. The trace shows no offscreen prewarm submission in either frame. The quiet rerun must verify the 1,250 ms limit for this shared frame.

### Native-1203j visible first use

| Candidate frame | Pipeline and cause |
|---|---|
| 438 · first room · 700.12 ms | The first-room exit painter submits the inline impact-flash content mask, solid polygon and polyline in blend mix on the opaque source canvas. Its two covered exit recipes had not run. Release frame 435 compiled the same two canvas pipelines and wrote the same `9d5ebcff` cache file. The candidate also lists three Floor command observations, but the matching floor samples ran at 320–321 and this frame has no separate Floor cache write. The 230.08 ms total regression consists of 240.94 ms more draw time and 10.85 ms less outside draw on the same compile count. |
| 4203 · pre-battle · 947.52 ms | Turn-order portrait coverage uses inline `25dcba9f`, a solid polygon in additive blend on the transparent no-MSAA viewport. The existing coverage recipe already draws that exact variant, as release sample frame 4192 shows. It was not admitted in the candidate’s preceding covers. |
| 4626 · Begin · 408.62 ms | The cache files identify the tile attack marker shader and the board unit/team outline shader. The marker uses the content-mask material and the outline is a textured rectangle. Their candidate recipes had not run under cover. The existing marker and outline recipe commands match the live path. |
| 5338 · Begin · 354.46 ms | `targeted_tile_highlight.gdshader`, blend-mix rect on the opaque no-MSAA target. The recipe already matches the live command and target. The candidate’s covered allowance ended before it ran. |
| 21700 · event · 450.13 ms | `EventRewardSilhouette`, inline `cfc0b30c`, blend-mix rect on a transparent target. The ranked entry previously selected only the opaque silhouette; the matching transparent hover recipe existed outside this ranked slot. The same rank now places the existing transparent variant before the opaque variant. |
| 24957 · combat play · 411.78 ms | `board_occlusion_unit_attacks.gdshader`, blend-mix polyline on the opaque no-MSAA target. The existing attack-outline recipe already includes both widened line forms. The candidate did not reach it under cover. |

The first-frames cursor difference tracks window focus. Release and candidate have identical shipping cursor code, whose glyph visibility requires window focus. The native receipt recorded zero focused frames across the release title, Continue, Begin and Pass phases. The candidate recorded 17 focused title frames, 56 focused Continue frames and 361 focused Pass frames. The probe fixes the glyph to the release reference’s hidden state in both arms while keeping the original inputs and byte-for-byte image comparison. The five cue receipts also record native mouse mode, cursor shape and glyph visibility.

The `uncovered` counter records prewarm submissions made outside their allowed window. Visible live first-use compiles are reported separately.
