"""Battle music set 3, track 2: Rime on the Blade (ice + air sections, ordinary fights).

B minor (natural, with a Phrygian C-natural at the cadences), 108 BPM, 4/4 with a 12/8 lilt:
every inner figure lives on the triplet-eighth grid (beats k/3). 24 bars, 53.33 s, exact loop.

Identity
- A plucked lilt ostinato on stacked fifths (root-fifth-ninth: B-F#-C#, G-D-A, E-B-F#) hitting
  beat and last triplet (2/3 + 1/3); its off-triplet "drip" alternates the ninth with the chord's
  colour tone (C#5 / D5 over B minor), so the open fifths rub against the minor third.
- Measured second-violin tremolo in A' at 6 strokes per beat (10.8 Hz, locked to the triplet grid).
- Lantern-mallet glints on free triplet off-beats (beat + 1/3). A glint never shares a gate with a
  pluck: in the rolling B texture the glint replaces that pluck note (``knock_out``).
- Violin I sings long lilting arcs, each entered by a two-note grace flick (1/6 + 1/6 beat).
- The rime motif F# - (C)D - B: a held fifth, a quick scoop up from the Phrygian C natural into D,
  and B landing on the last triplet of the next beat. It answers between violin I and viola, and
  over the dominant it becomes C# - (G#)A# - F#.

Form: A 1-8 (pluck, glints, pad; melody enters at bar 3), B 9-16 (dotted bass, kick on 1, tom
pairs on 4-and, second-violin countermelody, descending-fifths sequence E-A-D-G-C-F#), A' 17-24
(melody an octave up over measured second-violin tremolo, turnaround resolving into bar 1).
"""
from __future__ import annotations

import dragon_scores as ds

SLUG = "02_rime_on_the_blade"

# label, bass root, pad note, pluck tones [low root, fifth, ninth (high drip), colour], chroma triad
T = {"Bm9": ("Bm(add9)", "B1", "D4", ["B3", "F#4", "C#5", "D5"], "Bm"),
     "Gmaj7": ("Gmaj7", "G1", "D4", ["G3", "D4", "A4", "B4"], "G"),
     "Em9": ("Em9", "E2", "G3", ["E3", "B3", "F#4", "G4"], "Em"),
     "F#sus4": ("F#sus4", "F#1", "B3", ["F#3", "C#4", "B4", "C#5"], "F#"),
     "F#": ("F#", "F#1", "A#3", ["F#3", "C#4", "A#4", "C#5"], "F#"),
     "Cmaj7": ("Cmaj7 (Phrygian bII)", "C2", "E4", ["C4", "G4", "D5", "B4"], "C"),
     "Asus2": ("Asus2 (VII)", "A1", "A3", ["A3", "E4", "B4", "A4"], "A"),
     "Dmaj7": ("Dmaj7 (III)", "D2", "A3", ["D4", "A4", "E5", "F#4"], "D")}

A_CHORDS = ["Bm9", "Gmaj7", "Em9", "F#sus4 F#@2", "Bm9", "Em9", "Cmaj7", "F#sus4 F#@2"]
B_CHORDS = ["Em9", "Asus2", "Dmaj7", "Gmaj7", "Cmaj7", "F#sus4 F#@2", "Gmaj7 Em9@2", "F#sus4 F#@2"]

# The rime motif and its dominant form (viola register); violin I plays it an octave or two higher.
MOTIF_VIOLA = "2:F#4:1 3:C4:1/6 19/6:D4:1/2 11/3:B3:4/3"          # second half of a bar, tied over
ANSWER_VIOLA = "2:C#4:1 3:G#3:1/6 19/6:A#3:1/2 11/3:F#3:4/3"        # over F#: C# - (G#)A# - F#


def knock_out(s, under="thread_pluck", over="lantern_mallet"):
    """A glint takes the pluck's gate: drop any pluck note that overlaps a bell gate."""
    eps = 1e-6
    bells = [(n["beat"], n["beat"] + n["duration"]) for n in s["notes"] if n["instrument"] == over]
    s["notes"] = [n for n in s["notes"] if n["instrument"] != under or not any(
        n["beat"] < b - eps and a < n["beat"] + n["duration"] - eps for a, b in bells)]


def compose():
    s = ds.new_score(SLUG, "Rime on the Blade", 108, 24,
                     "B minor (natural) with a Phrygian C-natural bII at each cadence; sus2/add9 open fifths",
                     "Ice/air combat: a lilting plucked fifths ostinato, frost glints on the off-triplets, "
                     "long violin arcs with grace flicks and a falling F#-(C)D-B rime motif.",
                     "loop_theme",
                     {"sections_for": "Iskaldra's Rime Tyrant's Court (ice) and Vaeloryx's Hollow Gale (air)",
                      "tonic": "B", "element": "ice + air",
                      "motif": "F# - (C)D - B: held fifth, a grace scoop from the Phrygian C natural into D, "
                               "B landing on the last triplet; answered between violin I and viola, "
                               "C# - (G#)A# - F# over the dominant",
                      "relation_to_thorns": "Same string ensemble and pluck/bass/drum palette; B minor at 108 BPM "
                                            "in a 12/8 lilt instead of Thorns' even C-minor eighths at 116, no snare, "
                                            "bell glints instead of a driving pulse."})
    p = s["patches"]
    p["violin_1"].update(vibrato_cents=7, vibrato_hz=5.2, lowpass_hz=3600, attack_seconds=.045,
                         release_seconds=.20, bow_noise=.0032, wet=.28, pan=-.14)
    p["violin_2"].update(tremolo_division=6, tremolo_depth=.5, vibrato_cents=6, lowpass_hz=3300, wet=.30, pan=.28)
    p["viola"].update(vibrato_cents=5, lowpass_hz=2700, wet=.28, pan=-.30)
    p["thread_pluck"].update(lowpass_hz=2200, pan=.26, wet=.30)
    p["lantern_mallet"] = ds.bell_patch(gain=.125, pan=-.26, wet=.40, lowpass_hz=4200)
    p["bowed_veil"].update(lowpass_hz=1500, wet=.34)
    p["drums"].update(lowpass_hz=2000, wet=.14)
    p["hollow_bass"].update(wet=.03)
    s["mix"] = ds.mix_plan(violin_1=.25, violin_2=.6, viola=.6, thread_pluck=1.5,
                           lantern_mallet=["thread_pluck", 2.0], drums=-1.5, hollow_bass=-.5)
    seg = ds.progression(s, T, A_CHORDS + B_CHORDS + A_CHORDS)

    # ------------------------------------------------------------------ violin I
    ds.line(s, "violin_1", [
        "", "11/3:E4:1/6 23/6:F#4:1/6",
        "0:G4:1 1:B4:2/3 5/3:C#5:1/3 2:D5:4/3 10/3:C#5:2/3",
        "0:B4:5/3 5/3:C#5:1/3 2:A#4:1.5 11/3:B4:1/6 23/6:C#5:1/6",
        "0:D5:1 1:C#5:2/3 5/3:D5:1/3 2:E5:4/3 10/3:D5:1/3 11/3:E5:1/3",
        "0:F#5:4/3 4/3:E5:1/3 5/3:D5:1/3 2:B4:1.6",
        "0:F#5:1 1:C5:1/6 7/6:D5:1/2 5/3:B4:13/3",                       # the motif on the bII
        "2:A#4:4/3 10/3:B4:1/3 11/3:C#5:1/3",
    ], 70)
    ds.line(s, "violin_1", [
        # descending-fifths sequence: each bar a long note, a lilting climb and a fall
        "0:D5:4/3 4/3:E5:1/3 5/3:F#5:1/3 2:G5:1 3:F#5:2/3 11/3:D5:1/3",
        "0:E5:4/3 4/3:F#5:1/3 5/3:G5:1/3 2:A5:1 3:G5:2/3 11/3:E5:1/3",
        "0:F#5:4/3 4/3:G5:1/3 5/3:A5:1/3 2:C#6:2",
        "0:B5:4/3 4/3:A5:1/3 5/3:G5:1/3 2:F#5:1.5",
        "0:F#5:1 1:C5:1/6 7/6:D5:1/2 5/3:B4:13/3",                       # the motif on the bII again
        "2:A#4:4/3 10/3:B4:1/3 11/3:D5:1/3",
        "0:E5:2/3 2/3:F#5:1/3 1:G5:1 2:B5:4/3 10/3:A5:1/3 11/3:G5:1/3",
        "0:F#5:5/3 5/3:E5:1/3 2:C#5:5/3 11/3:B5:1/6 23/6:C#6:1/6",
    ], 78, start_bar=8)
    ds.line(s, "violin_1", [
        # A' - the melody an octave up
        "0:D6:11/3 11/3:C#6:1/3",
        "0:B5:5/3 5/3:A5:1/3 2:B5:5/3 11/3:E5:1/6 23/6:F#5:1/6",
        "0:G5:1 1:B5:2/3 5/3:C#6:1/3 2:D6:4/3 10/3:C#6:2/3",
        "0:B5:5/3 5/3:C#6:1/3 2:A#5:1.5 11/3:B5:1/6 23/6:C#6:1/6",
        "0:D6:1 1:C#6:2/3 5/3:D6:1/3 2:E6:4/3 10/3:D6:1/3 11/3:E6:1/3",
        "0:F#6:4/3 4/3:E6:1/3 5/3:D6:1/3 2:B5:1.6",
        "0:F#6:1 1:C6:1/6 7/6:D6:1/2 5/3:B5:13/3",
        "2:A#5:4/3 10/3:C#6:1/3 11/3:B5:1/3",                             # turnaround: resolves into bar 1
    ], 70, start_bar=16)

    # ------------------------------------------------------------------ violin II (B and A' only)
    ds.line(s, "violin_2", [
        "0:B4:2/3 2/3:G4:1/3 1:A4:1 2:B4:5/3 11/3:A4:1/3",
        "0:A4:2/3 2/3:E4:1/3 1:B4:1 2:E5:5/3 11/3:C#5:1/3",
        "0:D5:2/3 2/3:A4:1/3 1:B4:1 2:E5:1 3:F#5:1",
        "0:G5:2/3 2/3:D5:1/3 1:E5:1 2:D5:1 3:A4:1",
        "0:C5:5/3 5/3:G4:2",
        "0:F#4:2 2:C#5:5/3",
        "0:B4:1 1:D5:1 2:G5:1 3:E5:1",
        "0:B4:2 2:A#4:5/3",
    ], 64, start_bar=8)
    ds.line(s, "violin_2", [
        "0:F#5:4:tr", "0:G5:2:tr 2:F#5:2:tr", "0:D5:2:tr 2:F#5:2:tr", "0:E5:2:tr 2:F#5:1.9:tr",
        "0:F#5:2:tr 2:B5:4:tr", "2:G5:2:tr", "0:D5:2:tr 2:G5:2:tr", "0:F#5:2:tr 2:E5:1.6:tr",
    ], 56, start_bar=16)

    # ------------------------------------------------------------------ viola: inner line and motif answers
    viola_a = ["0:D4:3.9", "0:F#4:1 1:C4:1/6 7/6:D4:1/2 5/3:B3:2", "0:G3:3.9", "0:B3:1.9 " + ANSWER_VIOLA,
               "1:D4:2.9", "0:E4:1.9 " + MOTIF_VIOLA, "1:E4:2.9", "0:B3:1.9 " + ANSWER_VIOLA]
    ds.line(s, "viola", viola_a, 56)
    ds.line(s, "viola", [
        "1:G3:1 2:B3:1.9", "0:A3:1.9 2:E4:1.9", "0:F#3:1.9 2:A3:1.9", "0:B3:1.9 2:D4:1.9",
        "0:E4:1.9 2:G3:1.9", "0:B3:1.9 " + ANSWER_VIOLA.replace("F#3:4/3", "F#3:1/3"),
        "0:G3:1.9 2:B3:1.9", "0:F#3:1.9 2:C#4:1.9",
    ], 64, start_bar=8)
    # A' repeats the A viola; the last answer must end on the loop point instead of tying over it.
    ds.line(s, "viola", viola_a[:7] + [viola_a[7].replace("F#3:4/3", "F#3:1/3")], 58, start_bar=16)

    # ------------------------------------------------------------------ pad and bass
    ds.pad(s, seg, T, 56)
    ds.terrace(s, [(9, 16, {"bowed_veil": 4}), (17, 24, {"bowed_veil": 2})])
    # A: a soft rocking root-octave; B: siciliano dotted figures; A': root, fifth and lilting pickups
    hold = [(0, 1.9, 0, 68), (2, 1.6, 12, 58), (11 / 3, .28, 7, 56)]
    hold_split = [(0, 1.9, 0, 68), (2, 1.6, 12, 60), (11 / 3, .28, 7, 56)]
    dotted = [(0, 1.4, 0, 84), (1.5, .15, 0, 60), (5 / 3, .3, 12, 70),
              (2, 1.4, 7, 78), (3.5, .15, 7, 58), (11 / 3, .3, 12, 68)]
    lilt = [(0, 1.9, 0, 76), (2, 1.4, 7, 68), (3.5, .15, 0, 60), (11 / 3, .28, 12, 64)]
    lilt_split = [(0, 1.9, 0, 76), (2, 1.4, 12, 68), (3.5, .15, 7, 60), (11 / 3, .28, 12, 64)]
    ds.groove(s, "hollow_bass", seg, T, [hold, hold, hold, hold_split, hold, hold, hold, hold_split]
              + [dotted] * 8 + [lilt, lilt, lilt, lilt_split, lilt, lilt, lilt, lilt_split])

    # ------------------------------------------------------------------ plucked fifths ostinato
    # lilt: low . drip | mid . colour | low . drip | mid . colour  (hits on b and b+2/3); the drip (ninth)
    # alternates with the chord's colour tone, so B-F#-C# rubs against the minor third D
    def lilt_pluck(lift=0):
        return [(b, .28, k, v + lift) for b, k, v in
                [(0, 0, 52), (2 / 3, 2, 40), (1, 1, 46), (5 / 3, 3, 40),
                 (2, 0, 50), (8 / 3, 2, 40), (3, 1, 46), (11 / 3, 3, 42)]]
    # rolling (B): the lilt with its middle triplets filled in
    rolling = sorted(lilt_pluck(4) + [(1 / 3, .28, 1, 40), (4 / 3, .28, 2, 40),
                                      (7 / 3, .28, 1, 40), (10 / 3, .28, 2, 42)])
    ds.groove(s, "thread_pluck", seg, T, [lilt_pluck()] * 8 + [rolling] * 8 + [lilt_pluck(2)] * 8)

    # ------------------------------------------------------------------ frost glints (bell)
    ds.line(s, "lantern_mallet", [
        "4/3:F#6:1/3", "7/3:D6:1/3", "4/3:B5:1/3", "10/3:C#6:1/3",
        "4/3:F#6:1/3", "10/3:D6:1/3", "7/3:B5:1/3", "4/3:C#6:1/3 10/3:F#6:1/3",
    ], 56)
    ds.line(s, "lantern_mallet", [
        "7/3:B5:1/3", "4/3:E6:1/3", "10/3:C#6:1/3", "7/3:F#6:1/3",
        "10/3:E6:1/3", "10/3:C#6:1/3", "7/3:D6:1/3", "4/3:C#6:1/3",
    ], 52, start_bar=8)
    ds.line(s, "lantern_mallet", [
        "4/3:F#6:1/3 10/3:D6:1/3", "7/3:B5:1/3", "4/3:F#6:1/3", "10/3:C#6:1/3",
        "4/3:B5:1/3 10/3:F#6:1/3", "7/3:E6:1/3", "10/3:G6:1/3", "4/3:C#6:1/3 10/3:F#6:1/3",
    ], 54, start_bar=16)
    knock_out(s)

    # ------------------------------------------------------------------ drums: crackle (A), kick + tom pairs (B, A')
    cr1 = [(1 / 3, 42, 26), (5 / 3, 42, 22), (7 / 3, 42, 30), (11 / 3, 42, 24)]
    cr2 = [(2 / 3, 42, 24), (5 / 3, 42, 30), (8 / 3, 42, 22), (10 / 3, 42, 28)]
    cr_turn = [(2 / 3, 42, 24), (5 / 3, 42, 28), (8 / 3, 42, 26), (10 / 3, 42, 32), (11 / 3, 42, 36)]
    pair = [(0, 36, 76), (10 / 3, 41, 46), (11 / 3, 41, 54)]
    pair_fill = [(0, 36, 78), (8 / 3, 41, 42), (3, 41, 46), (10 / 3, 41, 52), (11 / 3, 41, 60)]
    light = [(0, 36, 68), (10 / 3, 41, 40), (11 / 3, 41, 46), (5 / 3, 42, 22), (7 / 3, 42, 26)]
    light_fill = [(0, 36, 68), (8 / 3, 41, 36), (3, 41, 40), (10 / 3, 41, 44), (11 / 3, 41, 48),
                  (5 / 3, 42, 22), (7 / 3, 42, 26)]
    ds.groove(s, "drums", seg, T, [cr1, cr2, cr1, cr2, cr1, cr2, cr1, cr_turn]
              + [pair, pair, pair, pair_fill, pair, pair, pair, pair_fill]
              + [light, light, light, light_fill, light, light, light, light_fill])

    s["sections"] = ["1-8: A - plucked fifths, frost glints and pad; the violin enters at bar 3 "
                     "(Bm9-Gmaj7-Em9-F#sus4/F# | Bm9-Em9-Cmaj7 bII-F#sus4/F#); viola answers with the rime motif",
                     "9-16: B - dotted bass, kick on 1, tom pairs on 4-and, rolling pluck, second-violin countermelody "
                     "over descending fifths Em9-Asus2-Dmaj7-Gmaj7-Cmaj7-F#, deceptive G, back to F#",
                     "17-24: A' - melody an octave up over measured second-violin tremolo, lighter kit, "
                     "turnaround resolving into bar 1"]
    return ds.finish(s)
