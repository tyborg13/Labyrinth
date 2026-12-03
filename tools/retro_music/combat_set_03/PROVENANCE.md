# Provenance

**Authorship.** The four battle tracks in this set (Undercroft Embers, Rime on the Blade, Stormbreak, The Lightless
Mile) were composed by coding agents (Claude) at the project owner's request (2026-11-19: "composing some new battle
music ... genre and setting appropriate and using our existing instrumentation"), as explicit symbolic note
sequences, harmonies and arrangements for Escape the Umbra. They are new compositions. None transcribes or remixes an
identified existing work. Each track's source of truth is `scripts/track_<nn>_<slug>.py`; the complete note events are
retained in each rendered `score.json` and MIDI file. Composer notes are in `notes/`.

**Instruments.** All instrument input is procedural or project-generated, through the unchanged dragon-themes builder
(`../dragon_themes_and_stingers/scripts/build.py`) and its Thorns v02 renderer family: bowed violin/viola/cello lanes
(`string_ensemble_revisions/scripts/bowed_strings.py`), the bowed_veil pad, hollow_bass, thread_pluck, the project drum
kit (36/38/41/42) and lantern_mallet. No samples, no third-party audio.

**Status.** Audition only. Not wired into the game until the owner has listened (owner, 2026-11-19).
