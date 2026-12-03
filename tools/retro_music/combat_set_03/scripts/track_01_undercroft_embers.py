"""Battle music set 3, track 1: Undercroft Embers (ordinary fights, fire and earth sections).

E minor (Aeolian) at 132 BPM, 32 bars. A driving viola + cello-register ostinato in detached
eighths, accented 3+3+2, runs under a dotted violin I melody built on a four-note motif:

    E-A-G-D (1-4-b3-b7): a dotted snap up a fourth, a step down, then a fifth leap to a held,
    syncopated b7 that lands on the ostinato's second accent (the "and" of 2).

The director's example motif (E-G-F#-B) is the opening of the in-game "The Turning Key"
(E minor, E3-G3-F#3-B3), so this piece uses its own shape instead. Its first interval (a fourth
up from the tonic) opens no other cue: Thorns, Noctyrax and Zekarion open 1-down-to-5, Ashen
Pursuit 1-up-to-5, Vyraketh 5-up-to-1, Iskaldra 5-1-2-3, Tharokh 1-1-5-b6.

The ostinato cell is a mirrored arpeggio, not Vyraketh's two-note ``hammer``: viola and cello
play the chord's 5-3-1 falling twice (3+3) and close with a 6-5 sigh (2), in octaves.

Gate budget (six melodic gates, monophonic string lanes): A = lead, viola, cello, pluck, bass,
pad; A' and A'' = lead, violin II, viola, cello, pluck, bass (the pad rests); B = lead, violin II
(bars 21-24), viola, pad, bass, pluck (the cello rests).
"""
from __future__ import annotations

import dragon_scores as ds

SLUG = "01_undercroft_embers"
ACCENT = (80, 60, 64, 78, 60, 64, 76, 62)  # 3+3+2 eighths: accents on 1, the "and" of 2, and 4


def motif(a, b, c, d):
    """The Undercroft motif: dotted eighth, sixteenth snap, eighth, syncopated dotted quarter."""
    return f"0:{a}:.7:v76 .75:{b}:.22:v68 1:{c}:.45:v72 1.5:{d}:1.4:v80"


def eighths(pitches):
    """Eight detached eighths with the 3+3+2 accent."""
    return " ".join(f"{i * .5}:{p}:.4:v{v}" for i, (p, v) in enumerate(zip(pitches, ACCENT)))


def riff(top, mid, low, sigh, rest):
    """The ostinato cell: chord 5-3-1 falling twice (3+3), then a 6-5 sigh (2)."""
    return eighths([top, mid, low, top, mid, low, sigh, rest])


VIOLA = {"Em": riff("B3", "G3", "E3", "C4", "B3"), "C": riff("G3", "E3", "C3", "A3", "G3"),
         "D": riff("A3", "F#3", "D3", "B3", "A3"), "Am": riff("C4", "A3", "E3", "D4", "C4"),
         "B7": riff("B3", "F#3", "D#3", "C4", "B3"),
         # Phrygian bII for two beats, then B7 with its b9 sigh: the turnaround bars 16 and 32.
         "F B7@2": eighths(["A3", "F3", "C3", "A3", "B3", "D#3", "C4", "B3"])}
CELLO = {k: " ".join(f"{t.split(':')[0]}:{ds.name(ds.v01.pitch(t.split(':')[1]) - 12)}:{':'.join(t.split(':')[2:])}"
                     for t in bar.split()) for k, bar in VIOLA.items()}


def compose():
    s = ds.new_score(SLUG, "Undercroft Embers", 132, 32,
                     "E minor (Aeolian) with a Phrygian F-natural at phrase ends; B7 cadences",
                     "Ordinary fights in the fire and earth sections: a driving 3+3+2 low-string ostinato "
                     "under a dotted, heroic-but-grim violin line; a half-time ember lull before the return.",
                     "loop_theme",
                     {"tonic": "E", "element": "fire and earth (ordinary fights)",
                      "motif": "E-A-G-D (1-4-b3-b7): dotted snap up a fourth, a step down, a fifth leap to a "
                               "syncopated b7; sequenced on F# (bar 3) and A (bar 5)",
                      "ostinato": "viola + cello in octaves, detached eighths 3+3+2: chord 5-3-1 falling twice, "
                                  "then a 6-5 sigh (C-B over E minor)",
                      "relation_to_thorns": "Same string ensemble and restrained kit; E minor at 132 BPM, a "
                                            "3+3+2 ostinato engine and dotted heroic line instead of Thorns' "
                                            "circling C-minor phrases at 116 BPM."})
    p = s["patches"]
    p["violin_1"].update(attack_seconds=.045, release_seconds=.16, bow_noise=.0042, vibrato_cents=9,
                         vibrato_hz=5.0, lowpass_hz=3000)
    p["violin_2"].update(attack_seconds=.05, release_seconds=.18, lowpass_hz=2800,
                         tremolo_division=4, tremolo_depth=.55)
    p["viola"].update(attack_seconds=.032, release_seconds=.13, bow_noise=.0040, lowpass_hz=2700,
                      tremolo_division=4, tremolo_depth=.55)
    p["cello"] = ds.cello_patch(attack_seconds=.038, release_seconds=.15, bow_noise=.0040, lowpass_hz=2200,
                                pan=.20, vibrato_cents=4)
    p["drums"].update(lowpass_hz=1500, wet=.10)
    p["thread_pluck"].update(lowpass_hz=1250, pan=.34)
    p["bowed_veil"].update(lowpass_hz=1500)
    s["mix"] = ds.mix_plan(violin_1=.45, violin_2=.5, viola=.5, cello=["viola", -.5], drums=1.0,
                           thread_pluck=-1.0, bowed_veil=-.5, hollow_bass=.25)

    T = {"Em": ("Em", "E2", "G3", ["E3", "G3", "B3", "E4"], "Em"),
         "C": ("C", "C2", "E3", ["E3", "G3", "C4", "E4"], "C"),
         "D": ("D", "D2", "A3", ["F#3", "A3", "D4", "F#4"], "D"),
         "Am": ("Am", "A1", "C4", ["E3", "A3", "C4", "E4"], "Am"),
         "B7": ("B7", "B1", "D#4", ["F#3", "A3", "B3", "D#4"], "B"),
         "F": ("F (Phrygian bII)", "F1", "A3", ["F3", "A3", "C4", "F4"], "F")}
    a_chords = ["Em", "C", "D", "Em", "Am", "Em", "D", "B7"]
    a2_chords = ["Em", "C", "D", "Em", "Am", "Em", "D", "F B7@2"]
    b_chords = ["C", "D", "Am", "B7", "C", "D", "Am", "B7"]
    seg = ds.progression(s, T, a_chords + a2_chords + b_chords + a2_chords)

    # ------------------------------------------------------------ violin I (lead)
    a_lead = [
        motif("E4", "A4", "G4", "D5") + " 3:C5:.45 3.5:B4:.45",
        "0:G4:1.4 1.5:E4:.45 2:G4:.7 2.75:B4:.22 3:A4:.45 3.5:G4:.45",
        motif("F#4", "B4", "A4", "E5") + " 3:D5:.45 3.5:C5:.45",
        "0:B4:1.4 1.5:G4:.45 2:E4:1.9",
        motif("A4", "D5", "C5", "G5") + " 3:F#5:.45 3.5:E5:.45",
        "0:E5:1.4 1.5:B4:.45 2:E5:.7 2.75:F#5:.22 3:G5:.9",
    ]
    ds.line(s, "violin_1", a_lead + [
        "0:F#5:.7 .75:E5:.22 1:D5:.45 1.5:A4:1.4 3:B4:.45 3.5:C5:.45",
        "0:B4:1.4 1.5:A4:.45 2:F#4:.7 2.75:G4:.22 3:F#4:.45 3.5:D#4:.45",
        # 9-16: the statement again, now answered by violin II; a Phrygian F-E-D# fall into B
    ] + a_lead + [
        "0:F#5:.7 .75:E5:.22 1:D5:.45 1.5:A5:1.4 3:G5:.45 3.5:F#5:.45",
        "0:F5:1.4 1.5:E5:.45 2:D#5:1.4 3.5:B4:.45",
        # 17-24: half-time ember lull - the motif in augmentation, long arcs, a 4-3 suspension over D
        "0:A4:1.4 1.5:D5:.45 2:C5:.9 3:G5:2.9", "2:F#5:1.9",
        "0:E5:1.9 2:C5:.9 3:A4:.9", "0:B4:1.4 1.5:D#5:.45 2:F#5:1.9",
        "0:B4:1.4 1.5:E5:.45 2:D5:.9 3:A5:2.9", "2:G5:.9 3:F#5:.9",
        "0:E5:1.4 1.5:C5:.45 2:A4:.9 3:C5:.45 3.5:E5:.45",
        "0:F#5:1.4 1.5:D#5:.45 2:B4:.9 3:C5:.45 3.5:D#5:.45",
        # 25-32: the statement an octave higher, a climb to E6, a cascading turnaround onto bar 1
        motif("E5", "A5", "G5", "D6") + " 3:C6:.45 3.5:B5:.45",
        "0:G5:1.4 1.5:E5:.45 2:G5:.7 2.75:B5:.22 3:A5:.45 3.5:G5:.45",
        motif("F#5", "B5", "A5", "E6") + " 3:D6:.45 3.5:C6:.45",
        "0:B5:1.4 1.5:G5:.45 2:E5:1.9",
        "0:C6:.7 .75:B5:.22 1:A5:.45 1.5:E6:1.4 3:D6:.45 3.5:C6:.45",
        "0:B5:1.4 1.5:G5:.45 2:E5:.7 2.75:F#5:.22 3:G5:.9",
        "0:A5:.7 .75:G5:.22 1:F#5:.45 1.5:D6:1.4 3:B5:.45 3.5:C6:.45",
        "0:A5:.9 1:F5:.45 1.5:E5:.45 2:D#5:.45 2.5:B4:.45 3:A4:.45 3.5:F#4:.45",
    ], 76)

    # ------------------------------------------------------------ violin II (answers in sixths/thirds)
    ds.line(s, "violin_2", [""] * 8 + [
        "0:G3:.7:v70 .75:C4:.22:v62 1:B3:.45:v66 1.5:G4:1.4:v72 3:E4:.45 3.5:G4:.45",
        "0:E4:1.4 1.5:C4:.45 2:E4:.7 2.75:G4:.22 3:E4:.9",
        "0:D4:.7:v70 .75:G4:.22:v62 1:F#4:.45:v66 1.5:C5:1.4:v72 3:B4:.45 3.5:A4:.45",
        "0:G4:1.4 1.5:E4:.45 2:G3:1.9",
        "0:C4:.7:v70 .75:F#4:.22:v62 1:E4:.45:v66 1.5:E5:1.4:v72 3:D5:.45 3.5:C5:.45",
        "0:B4:1.4 1.5:G4:.45 2:B4:.7 2.75:D5:.22 3:E5:.9",
        "0:D5:.7 .75:C5:.22 1:B4:.45 1.5:F#5:1.4 3:E5:.45 3.5:D5:.45",
        "0:A4:1.4 1.5:C5:.45 2:F#4:1.4 3.5:D#4:.45",
        # B: silent for the first arc, then sustained counter-tones and a tremolo lift
        "", "", "", "",
        "0:G4:3.9:v60", "0:D5:1.9:v62 2:B4:.9:v60 3:A4:.9:v60",
        "0:C5:1.4:v62 1.5:A4:.45:v60 2:E4:1.9:v60", "0:B4:1.9:tr:v62 2:F#4:1.9:tr:v68",
        # A'': sixths/thirds under the high lead
        "0:G4:.7:v70 .75:C5:.22:v62 1:B4:.45:v66 1.5:G5:1.4:v72 3:E5:.45 3.5:G5:.45",
        "0:E5:1.4 1.5:C5:.45 2:E5:.7 2.75:G5:.22 3:E5:.9",
        "0:D5:.7:v70 .75:G5:.22:v62 1:F#5:.45:v66 1.5:C6:1.4:v72 3:B5:.45 3.5:A5:.45",
        "0:G5:1.4 1.5:E5:.45 2:G4:1.9",
        "0:A5:.7 .75:G5:.22 1:E5:.45 1.5:C6:1.4 3:B5:.45 3.5:A5:.45",
        "0:G5:1.4 1.5:E5:.45 2:B4:.7 2.75:D5:.22 3:E5:.9",
        "0:F#5:.7 .75:E5:.22 1:D5:.45 1.5:A5:1.4 3:G5:.45 3.5:A5:.45",
        "0:F5:.9 1:C5:.9 2:B4:.45 2.5:F#4:.9 3.5:D#4:.45",
    ], 68)

    # ------------------------------------------------------------ viola + cello ostinato (octaves)
    a_bars, a2_bars = a_chords, a2_chords
    b_viola = ["0:E3:1.9:v60 2:G3:1.9:v56", "0:A3:1.9:v60 2:F#3:1.9:v56", "0:E3:1.9:v60 2:C4:1.9:v56",
               "0:D#3:1.9:v60 2:F#3:1.9:v58", "0:G3:1.9:v60 2:E3:1.9:v56", "0:F#3:1.9:v60 2:A3:1.9:v56",
               "0:C4:1.9:v60 2:A3:1.9:v58", "0:F#3:1.9:tr:v60 2:A3:1.9:tr:v68"]
    ds.line(s, "viola", [VIOLA[k] for k in a_bars + a2_bars] + b_viola + [VIOLA[k] for k in a2_bars], 64)
    ds.line(s, "cello", [CELLO[k] for k in a_bars + a2_bars] + [""] * 8 + [CELLO[k] for k in a2_bars], 64)

    # ------------------------------------------------------------ pad: A and B only (gate budget)
    ds.pad(s, [x for x in seg if x[0] < 32 or 64 <= x[0] < 96], T, 56)

    # ------------------------------------------------------------ bass: roots/fifths, octave pushes
    b_a = [(0, 1.4, 0, 86), (1.5, 1.4, 0, 74), (3, .45, 12, 74), (3.5, .45, 7, 72)]
    b_drive = [(0, 1.4, 0, 86), (1.5, .9, 0, 74), (2.5, .45, 7, 66), (3, .45, 12, 76), (3.5, .45, 7, 72)]
    b_turn = [(0, .9, 0, 86), (1, .4, 12, 68), (1.5, .9, 0, 76), (2.5, .4, 12, 66), (3, .4, 7, 74), (3.5, .4, 12, 76)]
    b_split = [(0, 1.4, 0, 86), (1.5, .45, 12, 70), (2, .9, 0, 84), (3, .45, 7, 74), (3.5, .45, 12, 78)]
    b_half = [(0, 2.9, 0, 78), (3, .9, 7, 64)]
    b_lift = [(0, 1.9, 0, 78), (2, .45, 0, 70), (2.5, .45, 12, 66), (3, .45, 7, 72), (3.5, .45, 12, 76)]
    ds.groove(s, "hollow_bass", seg, T, ds.seq((b_a, 7), (b_turn, 1), (b_drive, 7), (b_split, 1),
                                               (b_half, 7), (b_lift, 1), (b_drive, 7), (b_split, 1)))

    # ------------------------------------------------------------ pluck: light rising double of the ostinato
    rise = [(i * .5, .3, k, v) for i, (k, v) in enumerate(zip([0, 1, 2, 0, 1, 2, 3, 2],
                                                                [54, 38, 42, 52, 38, 42, 50, 40]))]
    embers = [(0, .3, 3, 44), (1.5, .3, 2, 34), (3, .3, 1, 38)]
    ds.groove(s, "thread_pluck", seg, T, ds.seq((rise, 16), (embers, 8), (rise, 8)))

    # ------------------------------------------------------------ drums
    k1 = [(0, 36, 84), (1.5, 41, 46), (2, 36, 74), (3, 41, 50), (3.5, 36, 58)]
    k2 = [(0, 36, 84), (1.5, 36, 54), (1.5, 41, 44), (2, 36, 74), (3, 41, 50), (3.5, 41, 44), (3.75, 41, 48)]
    fill_a = [(0, 36, 84), (1, 41, 48), (1.5, 41, 52), (2, 36, 76), (2.5, 41, 56), (3, 41, 60), (3.25, 41, 64),
              (3.5, 41, 68), (3.75, 41, 72)]
    s1 = [(0, 36, 86), (1, 38, 42), (1.5, 41, 48), (2, 36, 76), (3, 38, 48), (3.5, 36, 60)]
    s2 = [(0, 36, 86), (1, 38, 42), (1.5, 36, 56), (1.5, 41, 46), (2, 36, 76), (3, 38, 48), (3.5, 41, 46),
          (3.75, 41, 50)]
    fill_b = [(0, 36, 86), (1, 38, 44), (1.5, 41, 52), (2, 36, 80), (2.25, 41, 52), (2.5, 41, 56), (2.75, 41, 58),
              (3, 41, 62), (3.25, 41, 66), (3.5, 41, 70), (3.75, 41, 76)]
    e1 = [(.5, 42, 24), (1.75, 42, 20), (2.5, 42, 28), (3.25, 42, 22)]
    e2 = [(.75, 42, 22), (1.5, 42, 28), (2.75, 42, 22), (3.5, 42, 26)]
    h1 = [(0, 36, 70), (2, 41, 38)] + e1
    h2 = [(0, 36, 70), (2, 41, 38), (3.5, 36, 46)] + e2
    fill_c = [(0, 36, 72), (.5, 42, 24), (1.5, 42, 26), (2, 41, 42), (2.5, 41, 46), (3, 41, 52), (3.25, 41, 56),
              (3.5, 41, 62), (3.75, 41, 68)]
    c1 = [(0, 36, 90), (1, 38, 48), (1.5, 41, 52), (2, 36, 80), (2.75, 36, 56), (3, 38, 52), (3.5, 41, 54)]
    c2 = [(0, 36, 90), (1, 38, 48), (1.5, 36, 58), (1.5, 41, 50), (2, 36, 80), (3, 38, 52), (3.5, 41, 52),
          (3.75, 41, 56)]
    fill_d = [(0, 36, 88), (1, 38, 48), (1.5, 41, 52), (2, 36, 80), (2.5, 41, 56), (3, 41, 60), (3.25, 41, 64),
              (3.5, 41, 68), (3.75, 41, 72)]
    fill_e = [(0, 36, 90), (.5, 41, 50), (1, 41, 54), (1.5, 41, 58), (2, 36, 84), (2.25, 41, 56), (2.5, 41, 60),
              (2.75, 41, 62), (3, 41, 66), (3.25, 41, 70), (3.5, 41, 74), (3.75, 41, 78)]
    ds.groove(s, "drums", seg, T, ds.seq((k1, 1), (k2, 1), (k1, 1), (k2, 1), (k1, 1), (k2, 1), (k1, 1), (fill_a, 1),
                                         (s1, 1), (s2, 1), (s1, 1), (s2, 1), (s1, 1), (s2, 1), (s1, 1), (fill_b, 1),
                                         (h1, 1), (h2, 1), (h1, 1), (h2, 1), (h1, 1), (h2, 1), (h1, 1), (fill_c, 1),
                                         (c1, 1), (c2, 1), (c1, 1), (fill_d, 1), (c1, 1), (c2, 1), (c1, 1), (fill_e, 1)))

    # ------------------------------------------------------------ dynamic terraces
    ds.terrace(s, [(9, 16, {"viola": 2, "cello": 2, "hollow_bass": 2, "thread_pluck": 2}),
                   (17, 24, {"violin_1": -4, "violin_2": -4, "viola": -5, "hollow_bass": -5, "thread_pluck": -5,
                             "bowed_veil": -4}),
                   (25, 32, {"violin_1": 8, "violin_2": 7, "viola": 7, "cello": 7, "hollow_bass": 5,
                             "thread_pluck": 5, "drums": 5})])
    s["sections"] = ["1-8: the E-A-G-D motif over the 3+3+2 viola/cello ostinato (Em-C-D-Em | Am-Em-D-B7)",
                     "9-16: statement answered by violin II in sixths and thirds, backbeat snare, Phrygian F-B7",
                     "17-24: half-time ember lull - augmented motif in long arcs over C-D-Am-B7, crackle ticks",
                     "25-32: return an octave higher with tom fills, climb to E6, cascading F-B7 turnaround"]
    return ds.finish(s)
