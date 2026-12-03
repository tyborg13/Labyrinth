# Battle music set 3 (auditions only; not wired into the game)

Owner request 2026-11-20: "composing some new battle music. Maybe a few different tracks, make them genre and
setting appropriate and using our existing instrumentation. Don't wire any in game until I check them."

Four original loops for ordinary fights, one per pair of sections, so a run no longer hears one combat cue throughout
(today every normal fight plays Ashen Pursuit v03). Same sound world as the approved Thorns in the Dark v02 and the
dragon themes: procedural bowed violins/viola (+ cello-register lane), bowed_veil pad, hollow_bass, thread_pluck,
restrained drums (kick 36, tom 41, noise snare 38, crackle tick 42), lantern_mallet bell. Scores are hand-authored
symbolic compositions (`scripts/track_*.py`) rendered by `scripts/render_set.py` (the dragon-themes builder).

| # | Track | For | Key / tempo | Character |
| --- | --- | --- | --- | --- |
| 1 | Undercroft Embers | fire + earth sections | E minor, 132 BPM | driving low-string ostinato, war drum, dotted violin line |
| 2 | Rime on the Blade | ice + air sections | B minor, 108 BPM (triplet feel) | plucked ostinato, mallet glints, cold sus chords |
| 3 | Stormbreak | lightning section | E-flat minor, 144 BPM | measured tremolo strings, syncopated tom accents, octave leaps |
| 4 | The Lightless Mile | shadow section, Umbra-heavy late fights | G minor, 92 BPM | cello-register lead, bass drone, tolling bell, chromatic descent |

No tonic+tempo pair repeats Thorns (C minor 116) or any dragon theme. Loops are exact bar periods mastered to -20 LUFS.

## Renders (2026-11-19)
| Track | Final | Length | Loudness |
|---|---|---|---|
| 01 Undercroft Embers | `versions/v01_01/` | 58.18 s (32 bars, 132 BPM) | -20.00 LUFS, peak -8.5 dBFS |
| 02 Rime on the Blade | `versions/v01_02b/` (render_set.py; byte-identical audio to v01_02, which a scratch wrapper rendered before PROVENANCE.md / requirements.txt existed) | 53.33 s (24 bars, 108 BPM, 12/8) | -20.00 LUFS, peak -7.6 dBFS |
| 03 Stormbreak | `versions/v01_03/` | 53.33 s (32 bars, 144 BPM) | -20.01 LUFS, peak -7.5 dBFS |
| 04 The Lightless Mile | `versions/v01_04/` | 62.61 s (24 bars, 92 BPM) | -20.00 LUFS, peak -6.9 dBFS |

Audition clips (cover + loop played twice): `/private/tmp/labyrinth_codex/battle03/audition/`, posted to the review
inbox as `battle-music-set3` (v796; fourth track added v797). Not wired in game until the owner picks.
