# QA-144 · Demo patch 5 whole-run hunt

Candidate `c234028b2` on `codex/qa-144`. Patch 4 control `e028832ed`. This report and its probes are local and uncommitted. The campaign used the production RunScene, the stock hunt policy and isolated profiles. Focused fixtures exercised the same action, Save & Quit and Continue handlers. [Raw evidence](/private/tmp/labyrinth_codex/qa-144)

## Coverage

1. **Demo.** Two fresh seeds produced three completed descents. Seed 144101 ran twice on one profile, reached both full panels and started a new descent after each. The reduced-motion seed 144102 reached Hearth, fell in the next fight under the defeat control and showed the expected links panel.
2. **Full build.** Seed 141010 reached all six sections. It defeated Vaeloryx at decision 235, Tharokh at 759, Zekarion at 1164, Vyraketh at 1475 and Iskaldra at 1893. The runner reached its planned 2,400-second cap in the first Section VI fight after decision 1929. The stock reporter labels the timeout process_failure. The last trace shows active play. [Full trace](/private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl) · [Runner log](/private/tmp/labyrinth_codex/qa-144/full/seed-141010/godot.log)
3. **Victory writes.** The two demo profiles recorded 12 natural wins and the full run recorded 27. All 39 match durable victory receipts and each has a successful saved observation with a won disk readback. No sampled follow-up write regressed to combat or replaced the reward with an older offer. The focused Reach the Exit move, Fire kill, Meteorfall kill and Cinder Ooze split supplement the natural card and dragon paths. The Ooze control left two live Droplets after Meteorfall at decision 1 and won at decision 8. A separate Measured Breath Fire kill stored the pending combat skill receipt in the won checkpoint, appended one matching durable row, then persisted an empty skill outbox without changing the reward. [Skill checkpoint trace](/private/tmp/labyrinth_codex/qa-144/skill-receipt/skill_receipt-control/cut-control.jsonl)
4. **Interruption.** First-frame Save & Quit on a card win, Save & Quit two frames into turn-start reward reveal, and SIGKILL after an enemy-turn death all reached the matching reward offer through Continue. The crash loaded the older fight. The two clean cuts loaded the already-won reward checkpoint. All three triggered the reward intro and sampled zero repeated death frames.
5. **Hover.** The seven-card fixture reached all card hover owners twice in each direction. Pointer motion also ran during play and a seven-proxy draw. Hover and emphasis cleared on exit. The transfer discrepancy is recorded below.
6. **Growth.** Full-run section entry counted 64 total viewports in Section I and 63 in Sections II–VI. Each entry had zero Crawler rigs or death handoffs. First-fight counts ranged from 64 to 65 total viewports and one to two Crawler rigs, with zero death handoffs. Entry pools were flat at 53 trail layers, 53 targets, one cell drawing, zero tile and self burst slots and six shot slots. The node counts rose and fell across section starts. The native texture total remains open.
7. **Export.** The production macOS demo package was exported and audited. The release-template runtime result and exact inventory are below.

## Method

- The victory observer sampled the rail slots and portrait-removal metadata at each headless draw boundary. The timing origin is the last sampled frame with a terminal death presentation. An objective win with no death has no death-to-write interval.
- Write timings use the ordered worker's monotonic completion time. The probe reads the live `run.save` Variant directly, without flushing the queue or loading the checkpoint through Continue. Negative values identify checkpoints already on disk before the dissolve finished. For the first paired-demo observer, a synchronous write could reuse an older worker timestamp in the trace. Its ten rows use the time of the first confirmed disk read as a completion upper bound, marked ≤. The later observer correlates the newest worker completion. The focused controls also log the synchronous snapshot's returned `saved` field when that return is available on RunScene.
- The section census records both map entry and the first player-ready fight. The dummy renderer reports zero texture bytes. GPU texture growth requires the separate native census.
- The headless viewport sends mouse motion through the production input path. Hit and draw samples compare the two card transforms in Godot. The focused click test records which CardWidget actually emitted `activated`.

## Ranked findings

### 1. A click during a hand transfer can activate the wrong card

Seed **144201**, decision **1** of the seven-card hover fixture. Sweep right across the hand with 24 frames between moves. Immediately after moving to the third card, click at **(558.18, 823.77)**. Pale Spark is drawn there in the second slot. The actual viewport press and release activates and selects Whirlwind Slash in the first slot. The observer found differing targets in 20 of 28 transfer samples and reached every hover owner in both directions at both speeds. At rest, the first slot activated correctly. Exiting the hand cleared hover and emphasis and returned every sampled slot to its resting geometry. The close-slide flag was still set 20 frames after play with zero measured card offsets, and was clear at the post-draw boundary. Patch 4 had zero differing hit and draw samples in all 28 matched samples. [Patch-4 hover](/private/tmp/labyrinth_codex/qa-144/patch4-verified-controls/hover-control/cut-control.jsonl) [Real click](/private/tmp/labyrinth_codex/qa-144/hover-click/hover-control/cut-control.jsonl:3) · [Seven-card sweep](/private/tmp/labyrinth_codex/qa-144/controls/hover-control/cut-control.jsonl)

### 2. A force-quit at the final enemy-turn death can reload combat

Seed **144201**, decision **1**, Fire kills the one-Health Tunnel Crawler during its activation. Pass, then kill the process at the first sampled frame after its final dissolve. The candidate had already shown VICTORY at frame 143, one frame after the last death sample. The live file still held combat and one pending continuation. Continue installed that older checkpoint and replayed VICTORY without another death animation. It then offered the same three cards, three points of recovery and eight Embers as the uninterrupted run. Patch 4 also loaded combat with one pending continuation, presented VICTORY again and produced the same offer. [Patch-4 Continue](/private/tmp/labyrinth_codex/qa-144/patch4-verified-controls/enemy_turn-crash/cut-continue.jsonl) The uninterrupted candidate enemy-turn reward write finished **627.6 ms** after the last sampled death. [Cut](/private/tmp/labyrinth_codex/qa-144/controls/enemy_turn-crash/cut-crash.jsonl) · [Continue](/private/tmp/labyrinth_codex/qa-144/controls/enemy_turn-crash/cut-continue.jsonl) · [Uninterrupted](/private/tmp/labyrinth_codex/qa-144/controls/enemy_turn-control/cut-control.jsonl)

### 3. Some terminal deaths still change the rail or leave a gap before VICTORY

Seed **144101**, decision **79**, Section I room **(-2, 1)**. The melee confirmation at **(1, 4)** kills the Crawler. Its sampled rail slots changed before VICTORY, with no portrait-removal metadata. Patch 4 reproduced the same Crawler and tile at decision **81**, with six frames before VICTORY versus two on the candidate. Its opening Crawler also animated out at patch-4 decision 33. The corresponding candidate decision 31 held the rail and had no removal metadata. [Matched patch 4](/private/tmp/labyrinth_codex/qa-144/patch4-demo-replay/seed-144101/trace.jsonl:96) · [Patch-4 opening Crawler](/private/tmp/labyrinth_codex/qa-144/patch4-demo-replay/seed-144101/trace.jsonl:45)

The full-build run has another example at seed **141010**, decision **90**, where the final push targets **(5, 3)** and kills a Frostglass Lancer. Seven process frames separate the final death sample and first VICTORY sample there. Patch 4 reproduced that push and final victim at the same decision, with rail reflow, portrait removal and a ten-frame gap. [Matched full-build control](/private/tmp/labyrinth_codex/qa-144/patch4-full-replay/seed-141010/trace.jsonl:102) [Demo Crawler](/private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/trace.jsonl:94) · [Full Lancer](/private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:102)

The controlled turn-start kill also leaves a gap. Seed **144201**, decision **1**. Pass into a queued Meteorfall that kills the last Crawler. The rail holds and no portrait exits. The last death sample is frame 18 and VICTORY first appears at frame 37. Patch 4 had a 13-frame gap and changed the rail in the identical fixture. These are headless presentation-boundary measurements. [Patch-4 turn-start control](/private/tmp/labyrinth_codex/qa-144/patch4-verified-controls/turn_start-control/cut-control.jsonl) [Turn-start control](/private/tmp/labyrinth_codex/qa-144/controls/turn_start-control/cut-control.jsonl)

### 4. Interrupted wins can omit their analytics receipts

Seed **144201**, decision **1** in two fixtures. With the card path, finish the Crawler with Whirlwind Slash and press Save & Quit on the first VICTORY frame. Continue shows the same reward, but the interrupted ledger contains zero `combat_ended` and `reward_offered` rows. The uninterrupted card path has one of each. The Fire kill and process cut in finding 2 has the same 1-to-0 comparison. Patch 4 reproduces both missing-receipt cases. The turn-start reveal cut retains both rows on both revisions. [Patch-4 analytics](/private/tmp/labyrinth_codex/qa-144/analytics-audit.json) [Card departure](/private/tmp/labyrinth_codex/qa-144/controls/card-victory) · [Card control](/private/tmp/labyrinth_codex/qa-144/controls/card-control) · [Fire crash](/private/tmp/labyrinth_codex/qa-144/controls/enemy_turn-crash) · [Analytics audit](/private/tmp/labyrinth_codex/qa-144/analytics-audit.json)

### 5. Exit reports live objects after a departure or restart

Seed **144201**, decision **1**. Save & Quit on the first card-path VICTORY frame, Continue, then close on the ready reward screen. Godot exits with `WARNING: ObjectDB instances leaked at exit (run with --verbose for details).` The matched patch-4 Save & Quit cut emits the same warning. [Patch-4 exit](/private/tmp/labyrinth_codex/qa-144/patch4-verified-controls/card-victory/godot-victory.log:22) The uninterrupted card controls exit without it. [Departure log](/private/tmp/labyrinth_codex/qa-144/controls/card-victory/godot-victory.log:21)

Seed **144101**, decision **803**. Complete both demo victories, select Rise Again at the second ending and let the hunt close after observing the new run. Godot emits the ObjectDB warning and `ERROR: 7 resources still in use at exit (run with --verbose for details).` Both demo panels and restart checks completed before teardown. The seven-resource diagnostic remains unverified on the exact two-victory patch-4 route. A shorter patch-4 replay used the same seed with starting Health unchanged, reached two defeat recaps, used Rise Again and exited at decision 110 without exit diagnostics. [Short patch-4 restart control](/private/tmp/labyrinth_codex/qa-144/patch4-exit-replay/seed-144101/godot.log) [Paired-profile exit](/private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/godot.log:879)

## Demo outcomes

| Campaign | Seed / profile | Decision | Motion | Outcome | Hearth | Panel observed / expected | Restart |
| --- | --- | ---: | --- | --- | --- | --- | --- |
| [demo-pair](</private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/trace.jsonl:404>) | 144101 / 1 | 371 | mixed | victory | True | full / full | quit_and_reload |
| [demo-pair](</private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/trace.jsonl:864>) | 144101 / 2 | 803 | reduced | victory | True | full / full | rise_again |
| [demo-reduced-defeat](</private/tmp/labyrinth_codex/qa-144/demo-reduced-defeat/seed-144102/trace.jsonl:160>) | 144102 / 1 | 136 | reduced | defeat | True | links / links | quit_and_reload |

## Victory checkpoints

| Seed / profile / decision | Section and room | Route | Rail held / portrait removal | VICTORY frames after final death | Saved | Death → write (ms) | First disk state |
| --- | --- | --- | --- | ---: | --- | ---: | --- |
| [144101 / 1 / 31](</private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/trace.jsonl:43>) | 1 (1, 1) | card | yes / no | 2 | true | ≤-333.0 | won / updraft, skybreak_current, petrify / intro pending |
| [144101 / 1 / 79](</private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/trace.jsonl:94>) | 1 (-2, 1) | card | no / no | 2 | true | ≤-316.5 | won / tectonic_maul, stonefist, kindle / intro pending |
| [144101 / 1 / 123](</private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/trace.jsonl:142>) | 1 (3, 2) (last_light) | enemy turn | yes / no | 1 | true | ≤+558.6 | won / icicle_lance, skate, raise_stone, prism_sight / intro pending |
| [144101 / 1 / 238](</private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/trace.jsonl:260>) | 1 (-3, 1) | card | yes / no | 1 | true | ≤-327.2 | won / icebound_chains, shatter, kestrel_dive / intro pending |
| [144101 / 1 / 370](</private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/trace.jsonl:397>) | 1 (4, 0) (boss) | dragon (tharokh) / card | yes / no | 2 | true | ≤-629.8 | won / tharokh / intro pending |
| [144101 / 2 / 432](</private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/trace.jsonl:474>) | 1 (1, 1) | card | no / no | 2 | true | ≤-754.0 | won / updraft, skybreak_current, petrify / intro pending |
| [144101 / 2 / 501](</private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/trace.jsonl:547>) | 1 (-2, 1) | card | no / no | 3 | true | ≤-630.8 | won / tectonic_maul, stonefist, kindle / intro pending |
| [144101 / 2 / 590](</private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/trace.jsonl:640>) | 1 (3, 1) (guardian) | card | no / no | — | true | ≤-547.3 | won / cragbound_gauntlet |
| [144101 / 2 / 679](</private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/trace.jsonl:732>) | 1 (-3, 1) | card | yes / no | 2 | true | ≤-185.1 | won / icebound_chains, shatter, cinder_fusillade / intro pending |
| [144101 / 2 / 801](</private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/trace.jsonl:858>) | 1 (4, 0) (boss) | dragon (tharokh) / card | yes / no | 3 | true | ≤-162.3 | won / tharokh / intro pending |
| [144102 / 1 / 37](</private/tmp/labyrinth_codex/qa-144/demo-reduced-defeat/seed-144102/trace.jsonl:47>) | 1 (1, 0) | card | yes / no | 2 | true | -226.2 | won / discharge, tempest_form, firebrand_volley / intro pending |
| [144102 / 1 / 117](</private/tmp/labyrinth_codex/qa-144/demo-reduced-defeat/seed-144102/trace.jsonl:132>) | 1 (2, 2) (guardian) | card | no / no | — | true | -180.1 | won / galehook_talon |
| [141010 / 1 / 47](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:56>) | 1 (1, 0) | card | yes / no | 2 | true | -605.5 | won / skybreak_current, changing_winds, frost_circuit / intro pending |
| [141010 / 1 / 90](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:102>) | 1 (2, 1) | card | no / no | 7 | true | -1723.4 | won / icebound_chains, rimefang, thunderline / intro pending |
| [141010 / 1 / 143](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:161>) | 1 (3, -1) (last_light) | enemy turn | yes / no | 1 | true | +1612.0 | won / frost_nova, cold_grasp, stone_ward, skate / intro pending |
| [141010 / 1 / 235](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:259>) | 1 (4, 0) (boss) | dragon (vaeloryx) / card | yes / no | 2 | true | -1054.6 | won / vaeloryx / intro pending |
| [141010 / 1 / 296](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:325>) | 2 (5, -3) | card | no / no | 8 | true | -715.1 | won / storm_beacon, static_ward, earthen_rampart / intro pending |
| [141010 / 1 / 342](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:373>) | 2 (5, 1) | card | no / no | 14 | true | -310.7 | won / basalt_guard, spike_mantle, rite_of_the_pyre / intro pending |
| [141010 / 1 / 442](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:477>) | 2 (6, 0) (guardian) | card | no / no | — | true | -262.7 | won / cragbound_gauntlet |
| [141010 / 1 / 502](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:542>) | 2 (7, -6) (last_light) | enemy turn | yes / no | 5 | true | +295.6 | won / icicle_lance, frost_nova, ice_sculpture, hush_of_winter / intro pending |
| [141010 / 1 / 640](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:684>) | 2 (7, 2) | card | yes / no | 1 | true | -550.2 | won / crystal_mantle, shatterline, plasma_arc / intro pending |
| [141010 / 1 / 759](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:806>) | 2 (8, 0) (boss) | dragon (tharokh) / card | no / no | 25 | true | -266.2 | won / tharokh / intro pending |
| [141010 / 1 / 832](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:884>) | 3 (9, -9) | card | no / no | 38 | true | -252.7 | won / static_rush, ball_lightning, rite_of_noon / intro pending |
| [141010 / 1 / 907](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:961>) | 3 (9, -5) | card / Ooze split | no / no | 23 | true | -250.8 | won / inferno_ritual, cinder_fusillade, tectonic_maul / intro pending |
| [141010 / 1 / 944](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:1000>) | 3 (9, -2) (ember_hoarder) | card | no / no | 15 | true | -290.8 | won / changing_winds, vacuum_line, cinder_wall / intro pending |
| [141010 / 1 / 1032](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:1093>) | 3 (11, -9) | card | no / no | 6 | true | -330.5 | won / dust_devil, skybreak_current, firebrand_volley / intro pending |
| [141010 / 1 / 1164](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:1231>) | 3 (12, 0) (boss) | dragon (zekarion) / card | yes / no | 18 | true | -244.3 | won / zekarion / intro pending |
| [141010 / 1 / 1214](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:1286>) | 4 (13, -12) | card | no / no | 27 | true | -242.2 | won / thorn_skewer, rooted_stance, glacier_pin / intro pending |
| [141010 / 1 / 1280](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:1358>) | 4 (14, -12) (guardian) | card | no / no | — | true | -217.0 | won / ashen_brand |
| [141010 / 1 / 1298](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:1379>) | 4 (15, -15) (umbral_snare) | hero move | — / — | — | true | — | won / rime_shard, rite_of_hoarfrost, glacier_pin / intro pending |
| [141010 / 1 / 1392](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:1475>) | 4 (15, -11) | card | yes / no | 1 | true | -330.2 | won / rite_of_the_mountain, earthen_rampart, rite_of_tailwinds / intro pending |
| [141010 / 1 / 1475](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:1562>) | 4 (16, 0) (boss) | dragon (vyraketh) / card / Ooze split | yes / no | 1 | true | -474.9 | won / vyraketh / intro pending |
| [141010 / 1 / 1508](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:1601>) | 5 (17, -15) | card / Ooze split | no / no | 2 | true | -451.6 | won / flashsteam, salamander_heart, prism_sight / intro pending |
| [141010 / 1 / 1555](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:1650>) | 5 (17, -12) | hero move | yes / no | 1 | true | -437.0 | won / hearth_rush, rite_of_the_pyre, rite_of_the_mountain / intro pending |
| [141010 / 1 / 1583](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:1680>) | 5 (17, -8) | hero move | yes / no | 1 | true | +300.2 | won / storm_beacon, jolt, wildfire_halo / intro pending |
| [141010 / 1 / 1654](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:1755>) | 5 (18, -11) | enemy turn (Fire) | yes / no | 1 | true | +88.9 | won / kestrel_dive, changing_winds, wildfire_halo / intro pending |
| [141010 / 1 / 1689](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:1794>) | 5 (19, -11) (ember_hoarder) | hero move | no / no | 9 | true | +238.5 | won / tectonic_maul, petrify, crystal_mantle / intro pending |
| [141010 / 1 / 1796](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:1903>) | 5 (19, -5) | enemy turn (Fire) | yes / no | 1 | true | +229.8 | won / inferno_ritual, hearth_rush, hush_of_winter / intro pending |
| [141010 / 1 / 1893](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:2003>) | 5 (20, 0) (boss) | dragon (iskaldra) / enemy turn (Fire) | yes / no | 1 | true | +546.9 | won / iskaldra / intro pending |
| [144101 / 1 / 33 (patch 4)](</private/tmp/labyrinth_codex/qa-144/patch4-demo-replay/seed-144101/trace.jsonl:45>) | 1 (1, 1) | card | no / yes | 8 | true | -240.8 | won / updraft, skybreak_current, petrify / intro pending |
| [144101 / 1 / 81 (patch 4)](</private/tmp/labyrinth_codex/qa-144/patch4-demo-replay/seed-144101/trace.jsonl:96>) | 1 (-2, 1) | card | no / no | 6 | true | -171.9 | won / tectonic_maul, stonefist, kindle / intro pending |
| [144101 / 2 / 71 (patch 4)](</private/tmp/labyrinth_codex/qa-144/patch4-exit-replay/seed-144101/trace.jsonl:95>) | 1 (1, 1) | card | no / yes | 52 | true | -236.2 | won / updraft, skybreak_current, petrify / intro pending |
| [141010 / 1 / 47 (patch 4)](</private/tmp/labyrinth_codex/qa-144/patch4-full-replay/seed-141010/trace.jsonl:56>) | 1 (1, 0) | card | no / yes | 22 | true | -233.9 | won / skybreak_current, changing_winds, frost_circuit / intro pending |
| [141010 / 1 / 90 (patch 4)](</private/tmp/labyrinth_codex/qa-144/patch4-full-replay/seed-141010/trace.jsonl:102>) | 1 (2, 1) | card | no / yes | 10 | true | -373.4 | won / icebound_chains, rimefang, thunderline / intro pending |
| [144201 / 1 / 1](</private/tmp/labyrinth_codex/qa-144/controls/card-control/cut-control.jsonl:7>) | card | card | yes / no | 2 | true | -698.1 | won / daybreak, refraction, rite_of_hoarfrost / intro pending |
| [144201 / 1 / 1](</private/tmp/labyrinth_codex/qa-144/controls/enemy_turn-control/cut-control.jsonl:7>) | enemy_turn | enemy turn (Fire) | yes / no | 1 | true | +627.6 | won / daybreak, refraction, rite_of_hoarfrost / intro pending |
| [144201 / 1 / 1](</private/tmp/labyrinth_codex/qa-144/controls/hero_move-control/cut-control.jsonl:7>) | hero_move | hero move | — / — | — | true | — | won / daybreak, refraction, rite_of_hoarfrost / intro pending |
| [144201 / 1 / 8](</private/tmp/labyrinth_codex/qa-144/controls/ooze_split-control/cut-control.jsonl:17>) | ooze_split | card / Ooze split | no / no | 2 | true | -462.0 | won / daybreak, refraction, rite_of_hoarfrost / intro pending |
| [144201 / 1 / 1](</private/tmp/labyrinth_codex/qa-144/controls/turn_start-control/cut-control.jsonl:6>) | turn_start | turn start (Impact) | yes / no | 19 | true | +1130.2 | won / daybreak, refraction, rite_of_hoarfrost / intro pending |
| [144201 / 1 / 1 (patch 4)](</private/tmp/labyrinth_codex/qa-144/patch4-verified-controls/card-control/cut-control.jsonl:8>) | card | card | no / yes | 9 | true | -595.3 | won / daybreak, refraction, rite_of_hoarfrost / intro pending |
| [144201 / 1 / 1 (patch 4)](</private/tmp/labyrinth_codex/qa-144/patch4-verified-controls/enemy_turn-control/cut-control.jsonl:10>) | enemy_turn | enemy turn (Fire) | no / yes | 1 | true | +213.2 | won / daybreak, refraction, rite_of_hoarfrost / intro pending |
| [144201 / 1 / 1 (patch 4)](</private/tmp/labyrinth_codex/qa-144/patch4-verified-controls/turn_start-control/cut-control.jsonl:10>) | turn_start | turn start (Impact) | no / no | 13 | true | +164.5 | won / daybreak, refraction, rite_of_hoarfrost / intro pending |
| [144201 / 1 / 1](</private/tmp/labyrinth_codex/qa-144/skill-receipt/skill_receipt-control/cut-control.jsonl:7>) | skill_receipt | enemy turn (Fire) | yes / no | 1 | true | +119.8 | won / daybreak, refraction, rite_of_hoarfrost / intro pending |

## Save and Continue

| Revision / fixture | Seed / decision | Cut | Disk before action | Continue opened | Settled screen | Same reward as control |
| --- | --- | --- | --- | --- | --- | --- |
| [controls / card](</private/tmp/labyrinth_codex/qa-144/controls/card-victory/cut-victory.jsonl>) | 144201 / 1 | victory | won / daybreak, refraction, rite_of_hoarfrost / intro pending | [reward / VICTORY shown / 0 death frames](</private/tmp/labyrinth_codex/qa-144/controls/card-victory/cut-victory.jsonl>) | won / daybreak, refraction, rite_of_hoarfrost / intro ready | yes |
| [controls / enemy_turn](</private/tmp/labyrinth_codex/qa-144/controls/enemy_turn-crash/cut-crash.jsonl>) | 144201 / 1 | crash | combat / fight active | [combat / VICTORY shown / 0 death frames](</private/tmp/labyrinth_codex/qa-144/controls/enemy_turn-crash/cut-continue.jsonl>) | won / daybreak, refraction, rite_of_hoarfrost / intro ready | yes |
| [controls / turn_start](</private/tmp/labyrinth_codex/qa-144/controls/turn_start-reveal/cut-reveal.jsonl>) | 144201 / 1 | reveal | won / daybreak, refraction, rite_of_hoarfrost / intro pending | [reward / VICTORY shown / 0 death frames](</private/tmp/labyrinth_codex/qa-144/controls/turn_start-reveal/cut-reveal.jsonl>) | won / daybreak, refraction, rite_of_hoarfrost / intro ready | yes |
| [patch4-verified-controls / card](</private/tmp/labyrinth_codex/qa-144/patch4-verified-controls/card-victory/cut-victory.jsonl>) | 144201 / 1 | victory | won / daybreak, refraction, rite_of_hoarfrost / intro pending | [reward / VICTORY shown / 0 death frames](</private/tmp/labyrinth_codex/qa-144/patch4-verified-controls/card-victory/cut-victory.jsonl>) | won / daybreak, refraction, rite_of_hoarfrost / intro ready | yes |
| [patch4-verified-controls / enemy_turn](</private/tmp/labyrinth_codex/qa-144/patch4-verified-controls/enemy_turn-crash/cut-crash.jsonl>) | 144201 / 1 | crash | combat / fight active | [combat / VICTORY shown / 0 death frames](</private/tmp/labyrinth_codex/qa-144/patch4-verified-controls/enemy_turn-crash/cut-continue.jsonl>) | won / daybreak, refraction, rite_of_hoarfrost / intro ready | yes |
| [patch4-verified-controls / turn_start](</private/tmp/labyrinth_codex/qa-144/patch4-verified-controls/turn_start-reveal/cut-reveal.jsonl>) | 144201 / 1 | reveal | won / daybreak, refraction, rite_of_hoarfrost / intro pending | [reward / VICTORY shown / 0 death frames](</private/tmp/labyrinth_codex/qa-144/patch4-verified-controls/turn_start-reveal/cut-reveal.jsonl>) | won / daybreak, refraction, rite_of_hoarfrost / intro ready | yes |

## Section growth

| Run | Section / checkpoint | Decision | Nodes / orphans | Viewports / subviewports | Crawler rigs / death handoff | Trail layers / targets / cell drawings | Tile / self burst / shot slots | Texture bytes |
| --- | --- | ---: | --- | --- | --- | --- | --- | ---: |
| [demo-pair / 1](</private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/trace.jsonl:3>) | 1 / entry | 0 | 1965 / 0 | 64 / 56 | 0 / 0 | 53 / 53 / 1 | 0 / 0 / 6 | 0 |
| [demo-pair / 1](</private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/trace.jsonl:13>) | 1 / first_combat | 6 | 2766 / 14 | 64 / 56 | 2 / 0 | 52 / 52 / 1 | 0 / 0 / 6 | 0 |
| [demo-pair / 2](</private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/trace.jsonl:406>) | 1 / entry | 371 | 1967 / 0 | 64 / 56 | 0 / 0 | 53 / 53 / 1 | 0 / 0 / 6 | 0 |
| [demo-pair / 2](</private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/trace.jsonl:418>) | 1 / first_combat | 379 | 2955 / 8 | 65 / 57 | 2 / 0 | 52 / 52 / 1 | 0 / 0 / 6 | 0 |
| [demo-reduced-defeat / 1](</private/tmp/labyrinth_codex/qa-144/demo-reduced-defeat/seed-144102/trace.jsonl:3>) | 1 / entry | 0 | 1965 / 0 | 64 / 56 | 0 / 0 | 53 / 53 / 1 | 0 / 0 / 6 | 0 |
| [demo-reduced-defeat / 1](</private/tmp/labyrinth_codex/qa-144/demo-reduced-defeat/seed-144102/trace.jsonl:17>) | 1 / first_combat | 10 | 3041 / 14 | 65 / 57 | 2 / 0 | 52 / 52 / 1 | 0 / 0 / 6 | 0 |
| [full / 1](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:3>) | 1 / entry | 0 | 1963 / 0 | 64 / 56 | 0 / 0 | 53 / 53 / 1 | 0 / 0 / 6 | 0 |
| [full / 1](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:26>) | 1 / first_combat | 20 | 3243 / 21 | 65 / 57 | 2 / 0 | 52 / 52 / 1 | 0 / 0 / 6 | 0 |
| [full / 1](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:262>) | 2 / entry | 236 | 2595 / 8 | 63 / 55 | 0 / 0 | 53 / 53 / 1 | 0 / 0 / 6 | 0 |
| [full / 1](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:267>) | 2 / first_combat | 239 | 3079 / 36 | 65 / 57 | 2 / 0 | 52 / 52 / 1 | 0 / 0 / 6 | 0 |
| [full / 1](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:809>) | 3 / entry | 760 | 2739 / 0 | 63 / 55 | 0 / 0 | 53 / 53 / 1 | 0 / 0 / 6 | 0 |
| [full / 1](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:814>) | 3 / first_combat | 763 | 3204 / 39 | 65 / 57 | 1 / 0 | 52 / 52 / 1 | 0 / 0 / 6 | 0 |
| [full / 1](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:1234>) | 4 / entry | 1165 | 2695 / 0 | 63 / 55 | 0 / 0 | 53 / 53 / 1 | 0 / 0 / 6 | 0 |
| [full / 1](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:1238>) | 4 / first_combat | 1167 | 3136 / 27 | 65 / 57 | 1 / 0 | 52 / 52 / 1 | 0 / 0 / 6 | 0 |
| [full / 1](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:1565>) | 5 / entry | 1476 | 2624 / 0 | 63 / 55 | 0 / 0 | 53 / 53 / 1 | 0 / 0 / 6 | 0 |
| [full / 1](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:1571>) | 5 / first_combat | 1479 | 2863 / 10 | 64 / 56 | 1 / 0 | 51 / 51 / 1 | 0 / 0 / 6 | 0 |
| [full / 1](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:2006>) | 6 / entry | 1894 | 2520 / 0 | 63 / 55 | 0 / 0 | 53 / 53 / 1 | 0 / 0 / 6 | 0 |
| [full / 1](</private/tmp/labyrinth_codex/qa-144/full/seed-141010/trace.jsonl:2020>) | 6 / first_combat | 1906 | 3028 / 27 | 64 / 56 | 1 / 0 | 51 / 51 / 1 | 0 / 0 / 6 | 0 |


## Export result

| Check | Observed result |
| --- | --- |
| Production package, Steam Demo macOS | Exit 0. `CEL_PACK_TEST paths=3090 failures=0`. [Archive](/private/tmp/labyrinth_codex/qa-144/demo-macos.zip) · [Export log](/private/tmp/labyrinth_codex/qa-144/export.log) |
| Packed inventory | 10,960 entries and 812 compiled scripts. All 38 tracked data JSON files match the commit. The 619 distinct data texture references resolve. 96 global classes are registered and the compiled identifier scan found zero unresolved candidates. [Pack index](/private/tmp/labyrinth_codex/qa-144/pack-release/pack-index.json) |
| Native release-template inventory | `QA144 EXPORT DATA json=38/38 textures=1346/1346 raw_images=6/6 demo=true`. [Release log](/private/tmp/labyrinth_codex/qa-144/pack-release/smoke/launch.log:13) |
| Release script and scene smoke | `EXPORT_SMOKE_LOADED scripts=809 scenes=9` and `EXPORT_SMOKE RESULT: PASS (417.55 seconds)`. The log lists the editor-only exclusions. [Smoke result](/private/tmp/labyrinth_codex/qa-144/export-smoke-final.log) |

## Checks and artifacts

- Stock hunt CLI regressions from `PYTHONDONTWRITEBYTECODE=1 python3 tools/test_run_hunt.py` reported `Ran 7 tests in 0.091s` and `OK`.
- Rules text lint from `PYTHONDONTWRITEBYTECODE=1 python3 tests/test_rules_text_lint.py` reported `Ran 3 tests in 0.794s`, `OK` and `PASS: Rules text lint (16 existing hits)`.
- The paired demo process reported `RUN HUNT: seed=144101 outcome=victory decisions=803`. The reduced-motion post-Hearth process reported `RUN HUNT: seed=144102 outcome=defeat decisions=136`. [Paired demo](/private/tmp/labyrinth_codex/qa-144/demo-pair/seed-144101/godot.log) · [Reduced-motion defeat](/private/tmp/labyrinth_codex/qa-144/demo-reduced-defeat/seed-144102/godot.log)
- The focused headless suite reported `QA144 CONTROLS COMPLETE (10 processes)`. The SIGKILL run returned 247, and its separate Continue process returned 0. [Controls](/private/tmp/labyrinth_codex/qa-144/controls.log)
- Matched patch-4 controls reported `QA144 CONTROLS COMPLETE (8 processes)`. The demo and full-build matched route replays each reported `QA144 PATCH 4 REPLAY exit=0 outcome=replay_point`. [Control log](/private/tmp/labyrinth_codex/qa-144/patch4-verified-controls.log)
- The follow-up hover click and the Measured Breath check each reported `QA144 CONTROLS COMPLETE (1 processes)`. [Click log](/private/tmp/labyrinth_codex/qa-144/hover-click.log) · [Skill log](/private/tmp/labyrinth_codex/qa-144/skill-receipt.log)
- The native growth probe parsed headlessly through the Godot runner with exit 0. [Parser log](/private/tmp/labyrinth_codex/qa-144/native-growth-parser.log)
- QA-only staging corrections were required. The first patch-4 observer looked up the candidate-only `_settled_playback_combat_state` and logged a SCRIPT ERROR. A guarded lookup restored the baseline observer. The first smoke snapshot omitted the exporter’s cel reference file and raised `FileNotFoundError` before launching Godot. The corrected snapshot includes the archived input. A cold rebuild was interrupted during cel generation. The final smoke reused the cache already validated by the production export and reported `CEL_BUILD current (no-op)`. [First patch-4 trace](/private/tmp/labyrinth_codex/qa-144/patch4-controls/card-control/godot-control.log:13) · [First smoke log](/private/tmp/labyrinth_codex/qa-144/export-smoke.log)

The host reported `ERROR: Condition "ret != noErr" is true. Returning: ""` from `get_system_ca_certificates` at startup, before decision 1 on candidate and patch 4. No gameplay input is needed to reproduce it under this runner. The completed candidate traces show no gameplay SCRIPT ERROR, assertion, softlock, freed-object, null-texture, shader or uniform error. The diagnostic index associates Godot markers with their log and latest decision, including the QA harness errors, planned timeout and exit warnings. [Diagnostic index](/private/tmp/labyrinth_codex/qa-144/diagnostics.json)

## Chosen defaults

The two fresh demo seeds were 144101 and 144102. The full descent used 141010, the prior hunt's full-route seed. The stock hunt's 9,999-Health coverage override and 8× simulation clock were retained. The full and reduced-motion campaigns used fixed 120 FPS. The full descent had a 2,400-second runner cap.

The focused fixtures use seed 144201, a 9×9 test board and a 24-Health hero. The east Crawler or Ooze has one Health, except the 24-Health hover opponent. The turn-start fixture uses a 50-damage Meteorfall marker and puts the enemy 100 ticks later in the test queue. Focused simulation runs at 4×, with hover at 1× and a 120-FPS clock. Slow pointer dwell is 24 frames, fast dwell is one frame and exit is sampled after 20 frames. The skill witness selects Measured Breath in a level-two fixture profile. The reveal cut waits for the second sampled reveal frame. The probes use 75-second boundary and 240-second process limits. These values are scoped to the hunt.

No TODO_DESIGN placeholders.

## Open proof

The headless renderer cannot measure GPU texture growth or verify the live pixels in the hover and rail transfer. The full run reached the Section VI timebox before its final dragon. The exact seven-resource restart diagnostic needs the complete two-victory patch-4 route.

## Proof for the design owner

Windowed commands for the new proofs. The headless hunt produced traces and disk readbacks. PNG capture and GPU texture totals are pending a renderer run.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-144 && \
  LABYRINTH_DEMO=1 QA144_CASE=hover QA144_CUT=control \
  QA144_OUTPUT=/private/tmp/labyrinth_codex/qa-144/native-hover \
  PYTHONDONTWRITEBYTECODE=1 python3 tools/visual_probe_runner.py \
    --no-headless --display-driver macos --audio-driver Dummy \
    --timeout 180 --startup-timeout 90 tools/qa144/resume_probe.gd \
    --task-id qa-144 --expect-size 1920x1080 \
    --proof-contract tools/qa144/hover_contract.json \
    --result-manifest /private/tmp/labyrinth_codex/qa-144/native-hover/proof.json

cd /Users/borgerding/workspace/Labyrinth.worktrees/qa-144 && \
  PYTHONDONTWRITEBYTECODE=1 python3 tools/qa144/native_growth.py \
    --output-dir /private/tmp/labyrinth_codex/qa-144/native-growth
```

The hover proof writes `hand-baseline.png`, `hand-transfer.png` and `hand-exit.png`. The native growth proof writes `section-1.png` through `section-6.png` and reports section-boundary GPU texture bytes. Both contracts require 1920×1080 at 100% UI scale.
