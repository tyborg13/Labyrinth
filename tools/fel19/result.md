# Hero-turn census method

This low-risk tooling census covers fel-01 saves 02, 05, 07, 11 and 12. Each independent take stages fresh copies of the saved run and progression, resumes through the production Continue branch, and compares the installed board, units, intents and hand with the fel-01 witness before any probe setup. All gameplay and playback use the existing input handlers, clock, checkpoints and animation code.

The census contains ten timed confirms across the eight requested action groups. Walks have separate one- and four-tile rows. The two back-to-back cards share one take and one hero activation. All other rows start from fresh copies. The saved hand is used whenever it has the required action. Three samples swap a single drawn card with the first saved hand slot. All five saves start with two Movement, so the four-tile take stages two active copies of the authored Rite of Tailwinds in its isolated combat state. The report records the swaps, the four-tile path and the actual committed outcomes.

## Timing

- Zero is the event that confirms the action. Targeted cards and moves use viewport mouse release after selection and aim. Targetless cards use the second press of the card's digit shortcut. The pointer stays inside synthetic viewport input.
- First feedback is the first draw boundary with a changed action-owned presentation cue in the board or hand. The witness compares targeting and effect state, hand slot layout and visible card proxies with the pre-confirm baseline. The immediate second confirm additionally uses the preceding displayed frame. Native processing checks that the witness frame has a changed pixel. Ambient motion contributes to the whole-frame stillness calculation.
- Contact is the first submitted authored attack contact, impact, visible effect popup or arrival at the walk's first waypoint. The action outcome checks separately verify damage or Block loss, a kill, a Block gain, or the final hero tile and path length.
- After each draw boundary the probe sends the same next interaction until it changes production selection state. The timestamp is the dispatch of the accepted input. The back-to-back opener retries the follow-up card's digit and confirms that selected card immediately after the selection handler returns, without waiting for a frame. Its final endpoint retries selecting the hero for movement.
- Last fade is the final fade onset among numeric popups observed in that action. The witness uses the submitted popup's animation progress and the production fade boundary. Blocked tail runs from that onset to the accepted input. An em dash covers actions with no observed numeric fade.
- Headless draw boundaries are simulated. Native samples are real post-draw viewport frames, with timestamps and synchronous readback costs in the capture data. As in fel-09, a pair is still when fewer than 0.1% of its full-resolution RGB pixels change. Consecutive still pairs lasting at least 150 ms inside an action are reported once per run.
- Beat names follow fel-09 where the paths share a beat. Hero card launch, departure, flight and hand refresh are separate spans. Median durations exclude spans still live at input acceptance. The report includes each threshold crossing with the fixture, action and action-relative interval. Native flags also include reel time.

## Proof for the design owner

Headless census, report generation and a dry run of full-resolution pixel diffing, timed reel encoding, and audio muxing:

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-19 && bash tools/fel19/native.sh --dry-run
```

Windowed capture:

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-19 && bash tools/fel19/native.sh
```

The windowed command uses `tools/visual_probe_runner.py` with the macOS renderer, native audio, `LABYRINTH_CEL_LOOK=all`, the 1920×1080 proof contract and 100% UI scale. It writes to the printed `tools/fel19/captures/native.*/` directory. Each fixture gets a validated Continue PNG, visual proof manifest, timeline JSON, frame difference CSV, still-run log, runner log, metrics JSON and one 1920×1080 MP4 with recorded Master audio. Each MP4 cuts between separate Continues and keeps the back-to-back take continuous. The flag and beat sections append to [census.md](census.md) after all five fixture videos validate.

Headless evidence is in `tools/fel19/captures/headless/timeline.json` and [census.md](census.md). Native times, still runs and videos are pending the windowed run.

## Chosen defaults

The probe settles for 0.35 s headless and 2.0 s native, and waits for room centering. Resume and next-input timeouts are 15 s per take. The visual runner allows 240 s per fixture for cold Continue and capture. The proof uses the game's viewport and restored camera. Real-time capture preserves measured frame timestamps. MP4 playback resamples them to 60 fps and joins 16-bit Master recordings at the clip boundaries. The audio mixer gets 0.10 s of preroll and 0.10 s to finish recording, outside the measurement interval.

## Verified headless results

- `FEL19 CENSUS DONE actions=10 flagged=10` after nine successful Continue witness comparisons. The ten action rows account for 25 threshold crossings.
- `FEL19 CAPTURE DRY RUN PASS threshold=0.1% min_still_ms=150 video=1920x1080 audio=present` after the synthetic frame and shipped-audio mux check.
- `FEL19 AUDIO DRY RUN PASS master_wav_bytes=65580` from the recorder's headless Dummy-audio smoke check using the shipped card sound.
- `PASS: Rules text lint (16 existing hits)` after three tests.

The Godot runner exited successfully with its macOS `get_system_ca_certificates` diagnostic. The complete census and recorder logs are in `captures/dry-run.log` and `captures/audio-proof.log`. The windowed run remains pending.
