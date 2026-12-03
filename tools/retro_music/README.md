# Escape the Umbra retro soundtrack tools

These six historical packages retain their directory and module structure from
`output/original_soundtracks/`. Their authored source scores, builder inputs, and provenance
files are included. The legacy builders use the repository's existing
`tools/classical_soundtrack_pipeline/` helpers and approved instrument bank. In particular,
the legacy `bowed_veil` uses the bank's viola source. `pilot_engine.py` implements the
sample-free mus-03a extension and substitutes the procedural viola oscillator for that pad.

Use the existing Python 3.12 environment at `~/.cache/umbra-music/venv`. For a fresh
environment, run:

```sh
python3.12 -m venv /private/tmp/umbra-music && /private/tmp/umbra-music/bin/python -m pip install -r tools/retro_music/dragon_themes_and_stingers/requirements.txt
```

FFmpeg and FFprobe must be on PATH. The encoder commands expect FFmpeg's native
Vorbis encoder, FLAC and libmp3lame. Run builders serially. Each encoder and decoder
uses two threads.

## Approved rebuilds

From the repository root:

```sh
export TMPDIR=/private/tmp/labyrinth_codex/mus03a
mkdir -p "$TMPDIR"
music_python="$HOME/.cache/umbra-music/venv/bin/python"
"$music_python" -B tools/retro_music/thorns_string_revision/scripts/build_thorns.py \
  --output-dir "$TMPDIR/rebuilt_thorns"
"$music_python" -B tools/retro_music/dragon_themes_and_stingers/scripts/build.py \
  --output-dir "$TMPDIR/rebuilt_tharokh" --only 02_tharokh_the_worldspine
"$music_python" -B -m tools.mus03a.parity
```

The two build destinations must be fresh. `parity` checks decoded floating-point
PCM against the approved Oggs. `--legacy-root <package-root>` enables the sample-exact lossless
comparison if the installed encoder produces different Ogg audio. Historical verifiers take
the render package paths as input. The Umbra v02 comparison requires `--baseline` and the
dragon v02 verifier requires `--v01-package` for their generated v01 audio references.

## Pilot renders and checks

```sh
"$music_python" -B -m tools.mus03a.render
"$music_python" -B -m tools.mus03a.proof --rebuilds "$TMPDIR"
```

The pilot renderer expands the source charts into `score.json`, writes independent MIDI
tracks, uses circular release and echo, and clips the Ogg end granule to the exact sample
period. The round 1 output directory is `/private/tmp/labyrinth_codex/mus03a/r1`.
`proof` records the measured checks in
`/private/tmp/labyrinth_codex/mus03a/r1/report.md`. Its exit status is nonzero while strict
checks fail. Both original arrangements and their generated outputs are offline audition
material. No game resource refers to them.
