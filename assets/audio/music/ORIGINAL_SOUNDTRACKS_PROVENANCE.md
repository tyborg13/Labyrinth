# Original soundtrack integration

The project owner approved these four original compositions for in-game audition
on 2026-09-24. `ORIGINAL_SOUNDTRACKS_APPROVAL.json` records the selected versions,
exact Ogg/FLAC/MIDI hashes, source manifests and authorization. Production Oggs are
byte-for-byte copies of the approved previews; no remixing or re-encoding occurs
during promotion. Earlier audition source/approval snapshots remain immutable.

| Scene | Music |
| --- | --- |
| Opening room, campfire, treasure, cleared rooms, rewards, victory | Lanterns Below v02 |
| Pre-battle, map/events, pause/settings, character/loadout, grimoire, card piles, merchant rooms | The Turning Key v02 |
| Standard combat in Tharokh's section | Under the Worldspine v01 |
| Standard combat in Iskaldra's section | Rime Across the Floor v01 |
| Standard combat in Vyraketh's section | Embers Underfoot v01 |
| Standard combat in Vaeloryx's section | The Long Draught v01 |
| Standard combat in Zekarion's section | Charged Stone v01 |
| Standard combat in Noctyrax's section | The Last Mile Down v01 |
| Standard combat without a mapped biome | Ashen Pursuit v03 (violin ensemble) |
| Guardians/mini-bosses and non-dragon boss-bar enemies | Thorns in the Dark v02 (violin ensemble) |
| Dragon bosses (Zekarion, Tharokh, Vyraketh, Vaeloryx, Iskaldra, Noctyrax) | Each dragon's own theme: v01 for the first five, v02 take A for Noctyrax |
| Main menu and its submenus | Existing Old Castle v07, unchanged |
| Defeat | Existing Chopin Funeral March v05, unchanged |

The selection is context-based: full in-run planning surfaces temporarily use
The Turning Key and closing them restores the underlying room/combat cue once
the destination is settled. Automatic travel, reward/relic delivery, and scene
bridges retain the current playback through their complete animation; an
automatically opening map owns the destination cue. Deliberate navigation has
no minimum-duration delay. Escape transitions retain the preceding cue until
the next scene settles. A HUD minimap or small tooltip does not change music. Terminal defeat/victory outrank
open menus. Each dragon boss plays its own theme; guardians keep Thorns. Merchant choice
screens use planning music; incidental room dialogue keeps its room's cue.

The four sources are original symbolic compositions authored for this project.
The detailed provenance files in their source packages document mathematical
instrument synthesis, seeded noise and the project's generated bowed samples.
No external recording, commercial MIDI, SoundFont, sample pack, ROM/rip or
audio-generation model supplied the music. This is not a public-domain classical
transcription, so the classical-source clearance/promotion command is not used.
The equivalent original-work provenance, owner approval, source hash and exact
artifact checks are recorded here and tested by `test_original_soundtrack_assets.py`.

The files are native Vorbis loops at 32 kHz stereo, targeting -20 LUFS before
in-game volume. Quiet/planning cues use -7 dB playback gain, combat cues -5.5 dB.
Old Castle remains -6.5 dB and Chopin -7 dB; existing bus volume/reverb controls
remain active. Context changes use a short sequential 0.25-second fade-out and
0.65-second fade-in; the existing slower terminal-death transition is retained.

## Biome combat pilot (approved 2026-12-03)

Under the Worldspine and Rime Across the Floor are original compositions
synthesized with the sample-free family engine by `tools/mus03a` at
`codex/release` revision `e52b198a9`. The shipped Oggs are copies of the
verified round 1 renders (native Vorbis quality 5), exactly as the owner
approved them. The approval and hashes are in
`ORIGINAL_SOUNDTRACKS_APPROVAL.json` under `biome_combat_pilot`.

Rebuild from the repository root with the existing music environment and
FFmpeg 8.1.1. The command redirects the merged renderer's output root for
this run.

```sh
~/.cache/umbra-music/venv/bin/python -B -c 'from pathlib import Path; from tools.mus03a import render; render.OUTPUT_ROOT = Path("/private/tmp/labyrinth_codex/mus03c"); render.main()' --out /private/tmp/labyrinth_codex/mus03c --only earth ice
```

## Biome combat expansion

Embers Underfoot, The Long Draught, Charged Stone, and The Last Mile Down
use the family engine and the authored score data in
`tools/mus03b/director_notes.json`. They ship for audition at native Vorbis
quality 15 with the exact-period final granule trim. Owner listening approval
is pending in inbox `biome-music-all`.

From the repository root, use FFmpeg 8.1.1 and the existing music environment.
The second command reruns the full check set, including the pilot parity proof.

```sh
export MUS03C_OUTPUT=/private/tmp/labyrinth_codex/mus03c/r1
music_python=~/.cache/umbra-music/venv/bin/python
"$music_python" -B -c 'import os; from pathlib import Path; from tools.mus03b import build; build.OUTPUT = Path(os.environ["MUS03C_OUTPUT"]); build.main()' --out "$MUS03C_OUTPUT"
"$music_python" -B -c 'import os; from pathlib import Path; from tools.mus03b import build, proof; build.OUTPUT = Path(os.environ["MUS03C_OUTPUT"]); raise SystemExit(proof.main())' --out "$MUS03C_OUTPUT" --rerender-pilots
```

## Dragon themes and stingers (2026-09-30, approved 2026-10-01)

`DRAGON_THEMES_AND_STINGERS_AUDITION.json` records six looping dragon boss
themes and two one-shot stingers from
`output/original_soundtracks/dragon_themes_and_stingers/versions/v01` and `v02`,
approved by the owner on 2026-10-01. After the first audition the owner kept
themes 01–05 (v01) and asked for a more epic final-boss theme and darker
stingers. Noctyrax plays v02 take A ("Eclipse Requiem"), chosen over take B,
and the level-up and boss-defeated stingers are v02. The rare-reward stinger was
dropped after in-game audition because it stacked one sound transition too many
on the victory cue; its renders stay in the package. As with the four tracks
above, the production Oggs are byte-for-byte copies of the verified previews,
and the source package keeps its own provenance. The themes are -20 LUFS loops
played at the -5.5 dB combat gain. The stingers are -18 LUFS one-shots on the
dry UI SFX path. When the level-up overlay opens or a dragon falls, a stinger
plays while a `MusicDuck` amplify stage on the Music bus dips the score by 9 dB
beneath it and then recovers; stingers never stack.

Inspection and hearing the mix in play are the next step; this integration does
not claim final balancing approval. Technical proof and fixture commands are in
`spec/proofs/original_soundtrack_integration.md`.
