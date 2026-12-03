"""Director data for mus-03b: four biome combat tracks. Writes director_notes.json and checks the writing rules."""
import json, sys
from pathlib import Path

FORM52 = [["Intro", 4], ["A", 8], ["A'", 8], ["B", 8], ["B'", 8], ["Bridge", 4], ["A''", 8], ["Turn", 4]]
FORM60 = [["Intro", 4], ["A", 8], ["A'", 8], ["B", 8], ["B'", 8], ["Bridge", 4], ["B''", 8], ["A''", 8], ["Turn", 4]]
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
QUAL = {"": (0, 4, 7), "m": (0, 3, 7), "sus4": (0, 5, 7), "sus2": (0, 2, 7)}


def pc(name):
    v = NAMES[name[0]]
    for ch in name[1:]:
        v += {"b": -1, "#": 1}[ch]
    return v % 12


def midi(p):
    i = len(p) - 1
    while p[i - 1].isdigit() or p[i - 1] == "-":
        i -= 1
    name, octave = p[:i], int(p[i:])
    v = NAMES[name[0]] + sum({"b": -1, "#": 1}[c] for c in name[1:])
    return 12 * (octave + 1) + v


def chord(label):
    sym, _, inv = label.partition("/")
    k = 2 if len(sym) > 1 and sym[1] in "b#" else 1
    root, q = pc(sym[:k]), sym[k:]
    return {"label": label, "root": root, "bass": pc(inv) if inv else root,
            "pcs": {(root + i) % 12 for i in QUAL[q]}}


def copy_bars(bars, src_first, src_last, dst_first, transpose=0, overrides=None):
    out = {}
    for b in range(src_first, src_last + 1):
        toks = []
        for t in bars[str(b)].split():
            o, p, d = t.split(":")
            if transpose:
                p = spell(midi(p) + transpose, p)
            toks.append(f"{o}:{p}:{d}")
        out[str(dst_first + b - src_first)] = " ".join(toks)
    out.update(overrides or {})
    return out


def spell(m, like):
    # keep the source spelling, shift the octave only
    i = len(like) - 1
    while like[i - 1].isdigit() or like[i - 1] == "-":
        i -= 1
    name = like[:i]
    octave = int(like[i:]) + (m - midi(like)) // 12
    assert midi(f"{name}{octave}") == m, (like, m)
    return f"{name}{octave}"


# ---------------------------------------------------------------- FIRE
fire_A_tune = {
    "5": "0:G4:1.5 1.5:A4:0.5 2:Bb4:2", "6": "0:C5:1 1:Bb4:1 2:G4:2", "7": "0:A4:3 3:F#4:1", "8": "0:G4:3",
    "9": "0:Bb4:1.5 1.5:C5:0.5 2:D5:2", "10": "0:Eb5:1 1:D5:1 2:Bb4:2", "11": "0:C5:2 2:A4:1 3:F#4:1", "12": "0:G4:3"}
fire_B_tune = {
    "21": "0:G5:2 2:Eb5:1 3:F5:1", "22": "0:D5:3 3:F5:1", "23": "0:Eb5:2 2:C5:2", "24": "0:D5:3",
    "25": "0:G5:2 2:Bb5:1 3:G5:1", "26": "0:F5:2 2:D5:2", "27": "0:Eb5:1 1:D5:1 2:C5:2", "28": "0:A4:3"}
fire_A = ["Gm", "Cm", "D", "Gm", "Gm", "Eb", "Cm|D", "Gm"]
fire_B = ["Eb", "Bb", "Cm", "D", "Eb", "Bb/D", "Cm", "D"]
PULSE = {"hollow_bass": "pulse", "thread_pluck": "pulse"}
fire = {
    "title": "Embers Underfoot", "biome": "fire", "dragon": "Vyraketh", "key": "G minor", "bpm": 112, "form": FORM60,
    "mood": "Warm, restless, driving underfoot; heat you plan around. The busiest of the six, still lower-key.",
    "chart": {"Intro": ["Gm"] * 4, "A": fire_A, "A'": fire_A, "B": fire_B, "B'": fire_B,
              "Bridge": ["Gm", "Eb", "Gm", "D"], "B''": fire_B, "A''": fire_A, "Turn": ["Cm", "D", "Cm", "D"]},
    "parts": {
        "Intro": PULSE,
        "A": {**PULSE, "reed": "tune"},
        "A'": {**PULSE, "field_snare": "pulse", "timpani": "pulse", "violin_1": "tune", "viola": "counter", "muted_horn": "counter"},
        "B": {**PULSE, "field_snare": "pulse", "timpani": "pulse", "bowed_veil": "pad", "violin_1": "tune"},
        "B'": {**PULSE, "field_snare": "pulse", "timpani": "pulse", "bowed_veil": "pad", "reed": "tune", "muted_horn": "counter"},
        "Bridge": {**PULSE, "bowed_veil": "pad"},
        "B''": {**PULSE, "field_snare": "pulse", "timpani": "pulse", "bowed_veil": "pad", "violin_1": "tune", "reed": "tune"},
        "A''": {**PULSE, "field_snare": "pulse", "timpani": "pulse", "bowed_veil": "pad", "violin_1": "tune", "viola": "double", "muted_horn": "counter"},
        "Turn": {**PULSE, "field_snare": "pulse", "timpani": "pulse"},
    },
    "ostinato": {
        "hollow_bass": {"anchor": "E2", "pattern": "0:B:1.5 1.5:B8:0.5 2:B:2"},
        "thread_pluck": {"anchor": "D3", "pattern": "0:R:0.5 0.5:R5:0.5 1:R8:0.5 1.5:R5:0.5 2:R:0.5 2.5:R5:0.5 3:R8:0.5 3.5:R5:0.5"},
    },
    "pad": {"part": "bowed_veil", "anchor": "G3"},
    "percussion": {
        "field_snare": {"hits": [[1, 38, "pp"], [3, 38, "pp"]], "articulation": "ghost", "rolls": [60], "roll_levels": ["ppp", "p"]},
        "timpani": {"pitches": ["G2", "D3"], "stroke": "p", "rolls": [28, 48], "roll_levels": ["pp", "p"]},
    },
    "lines": [
        {"part": "reed", "role": "tune", "dynamic": "mp", "bars": fire_A_tune},
        {"part": "violin_1", "role": "tune", "dynamic": "mp", "bars": copy_bars(fire_A_tune, 5, 12, 13)},
        {"part": "viola", "role": "counter", "dynamic": "pp", "bars": {
            "13": "0:Bb3:4", "14": "0:C4:4", "15": "0:A3:4", "16": "0:Bb3:4",
            "17": "0:D4:4", "18": "0:Eb4:4", "19": "0:Eb4:2 2:D4:2", "20": "0:D4:4"}},
        {"part": "muted_horn", "role": "counter", "dynamic": "p", "bars": {
            "19": "0:G3:2 2:F#3:2", "20": "0:G3:4", "35": "0:G3:4", "36": "0:F#3:4"}},
        {"part": "violin_1", "role": "tune", "dynamic": "mp", "bars": fire_B_tune},
        {"part": "reed", "role": "tune", "dynamic": "mp", "bars": copy_bars(fire_B_tune, 21, 28, 29, -12)},
        {"part": "violin_1", "role": "tune", "dynamic": "mp", "bars": copy_bars(fire_B_tune, 21, 24, 41)},
        {"part": "reed", "role": "tune", "dynamic": "mp", "bars": {
            "45": "0:Bb4:2 2:G4:1 3:Bb4:1", "46": "0:D5:2 2:Bb4:2", "47": "0:C5:1 1:Bb4:1 2:G4:2", "48": "0:F#4:3"}},
        {"part": "violin_1", "role": "tune", "dynamic": "mf", "bars": copy_bars(fire_A_tune, 5, 12, 49)},
        {"part": "viola", "role": "double", "dynamic": "mf", "source": "violin_1", "interval": -12, "sections": ["A''"]},
        {"part": "muted_horn", "role": "counter", "dynamic": "mp", "bars": {"55": "0:G3:2 2:F#3:2", "56": "0:G3:4"}},
    ],
}

# ---------------------------------------------------------------- AIR
air_A_tune = {
    "5": "0:F#5:1.5 1.5:E5:0.5 2:D5:2", "6": "0:E5:2 2:G#5:2", "7": "0:F#5:3 3:D5:1", "8": "0:C#5:2 2:A4:1",
    "9": "0:F#5:1.5 1.5:G5:0.5 2:A5:2", "10": "0:G#5:1 1:F#5:1 2:E5:2", "11": "0:C#5:2 2:A4:1 3:C#5:1", "12": "0:B4:3"}
air_B_tune = {
    "21": "0:A4:2 2:D5:2", "22": "0:C#5:3 3:B4:1", "23": "0:B4:2 2:G#4:2", "24": "0:F#4:3",
    "25": "0:A4:2 2:F#5:2", "26": "0:E5:2 2:C#5:1 3:D5:1", "27": "0:B4:2 2:E5:2", "28": "0:C#5:3"}
air_A = ["Bm", "E", "Bm", "A", "D", "E", "F#m", "Bm"]
air_B = ["D", "A", "E", "Bm", "D", "A", "E", "F#m"]
PAD = {**PULSE, "bowed_veil": "pad"}
TICK = {**PAD, "drums": "pulse"}
air = {
    "title": "The Long Draught", "biome": "air", "dragon": "Vaeloryx", "key": "B Dorian", "bpm": 100, "form": FORM52,
    "mood": "Open, high, moving air through stone; light on its feet, never bright or cheerful.",
    "chart": {"Intro": ["Bm"] * 4, "A": air_A, "A'": air_A, "B": air_B,
              "B'": air_B[:7] + ["E"], "Bridge": ["Bm", "E", "Bm", "E"], "A''": air_A, "Turn": ["D", "E", "D", "E"]},
    "parts": {
        "Intro": PULSE,
        "A": {**PAD, "reed": "tune"},
        "A'": {**TICK, "reed": "tune", "viola": "counter"},
        "B": {**TICK, "violin_1": "tune"},
        "B'": {**TICK, "violin_1": "tune", "viola": "double"},
        "Bridge": PAD,
        "A''": {**TICK, "reed": "tune", "viola": "double"},
        "Turn": TICK,
    },
    "ostinato": {
        "hollow_bass": {"anchor": "F#2", "pattern": "0:B:4"},
        "thread_pluck": {"anchor": "F#3", "pattern": "0:R:0.75 0.75:R5:0.25 1:R8:0.75 1.75:R5:0.25 2:R:0.75 2.75:R5:0.25 3:R8:0.75 3.75:R5:0.25"},
    },
    "pad": {"part": "bowed_veil", "anchor": "F#3"},
    "percussion": {
        "drums": {"hits": [[0, 42, "pp"], [1, 42, "ppp"], [2, 42, "pp"], [3, 42, "ppp"]], "articulation": "tick"},
    },
    "lines": [
        {"part": "reed", "role": "tune", "dynamic": "mp", "bars": air_A_tune},
        {"part": "reed", "role": "tune", "dynamic": "mp", "bars": copy_bars(air_A_tune, 5, 12, 13)},
        {"part": "viola", "role": "counter", "dynamic": "pp", "bars": {
            "13": "0:D4:4", "14": "0:E4:4", "15": "0:D4:4", "16": "0:C#4:4",
            "17": "0:D4:4", "18": "0:E4:4", "19": "0:C#4:4", "20": "0:B3:4"}},
        {"part": "violin_1", "role": "tune", "dynamic": "mp", "bars": air_B_tune},
        {"part": "violin_1", "role": "tune", "dynamic": "mp", "bars": copy_bars(air_B_tune, 21, 26, 29, 0, {
            "35": "0:B4:1 1:C#5:1 2:B4:2", "36": "0:G#4:3"})},
        {"part": "viola", "role": "double", "dynamic": "mp", "source": "violin_1", "interval": -12, "sections": ["B'"]},
        {"part": "reed", "role": "tune", "dynamic": "mf", "bars": copy_bars(air_A_tune, 5, 12, 41)},
        {"part": "viola", "role": "double", "dynamic": "mf", "source": "reed", "interval": -12, "sections": ["A''"]},
    ],
}

# ---------------------------------------------------------------- LIGHTNING
zap_A_tune = {
    "5": "0:C#4:1 1:C#4:1 2:E4:2", "6": "0:E4:2 2:C#4:2", "7": "0:A4:1 1:A4:1 2:C#5:2", "8": "0:C5:2 2:G#4:1",
    "9": "0:C#4:1 1:C#4:1 2:E4:2", "10": "0:A4:2 2:E4:2", "11": "0:F#4:2 2:G#4:2", "12": "0:C#4:3"}
zap_B_tune = {
    "21": "0:B4:2 2:E5:2", "22": "0:D#5:3 3:C#5:1", "23": "0:E5:2 2:G#5:2", "24": "0:D#5:3",
    "25": "0:C#5:2 2:E5:1 3:A5:1", "26": "0:G#5:3 3:F#5:1", "27": "0:F#5:2 2:C#5:2", "28": "0:C5:3"}
zap_A = ["C#m", "A", "F#m", "G#", "C#m", "A", "F#m|G#", "C#m"]
zap_B = ["E", "B", "C#m", "G#", "A", "E", "F#m", "G#"]
CRACK = {**PULSE, "drums": "pulse"}
TREM = {**CRACK, "bowed_veil": "pad"}
zap = {
    "title": "Charged Stone", "biome": "lightning", "dragon": "Zekarion", "key": "C-sharp minor", "bpm": 120, "form": FORM60,
    "mood": "Tense, alert, static in the air before a strike; syncopated but steady, never frantic.",
    "chart": {"Intro": ["C#m"] * 4, "A": zap_A, "A'": zap_A, "B": zap_B, "B'": zap_B,
              "Bridge": ["C#m", "A", "C#m", "G#"], "B''": zap_B, "A''": zap_A, "Turn": ["A", "G#", "A", "G#"]},
    "parts": {
        "Intro": PULSE,
        "A": {**CRACK, "muted_horn": "tune"},
        "A'": {**TREM, "muted_horn": "tune"},
        "B": {**TREM, "violin_1": "tune"},
        "B'": {**TREM, "violin_1": "tune"},
        "Bridge": {**PULSE, "bowed_veil": "pad"},
        "B''": {**TREM, "muted_horn": "tune"},
        "A''": {**TREM, "timpani": "pulse", "muted_horn": "tune", "viola": "double"},
        "Turn": {**CRACK, "field_snare": "pulse"},
    },
    "patch_overrides": {"bowed_veil": {"tremolo_division": 4, "tremolo_depth": 0.62, "attack_seconds": 0.035}},
    "ostinato": {
        "hollow_bass": {"anchor": "E2", "pattern": "0:B:1 2:B:1"},
        "thread_pluck": {"anchor": "C#3", "pattern": "0:R:0.5 0.5:R5:0.5 1.5:R8:0.5 2:R:0.5 2.5:R5:0.5 3.5:R8:0.5"},
    },
    "pad": {"part": "bowed_veil", "anchor": "E3"},
    "percussion": {
        "drums": {"hits": [[1.5, 42, "ppp"], [3.5, 42, "ppp"]], "articulation": "tick",
                  "extra": {"A''": [[0, 36, "p"], [2, 36, "p"]]}},
        "timpani": {"pitches": ["C#3", "G#2"], "stroke": "pp", "rolls": [], "roll_levels": ["pp", "p"]},
        "field_snare": {"hits": [], "rolls": [60], "roll_levels": ["ppp", "p"]},
    },
    "lines": [
        {"part": "muted_horn", "role": "tune", "dynamic": "mp", "bars": zap_A_tune},
        {"part": "muted_horn", "role": "tune", "dynamic": "mp", "bars": copy_bars(zap_A_tune, 5, 12, 13)},
        {"part": "violin_1", "role": "tune", "dynamic": "mp", "bars": zap_B_tune},
        {"part": "violin_1", "role": "tune", "dynamic": "mp", "bars": copy_bars(zap_B_tune, 21, 26, 29, 0, {
            "35": "0:A5:2 2:F#5:2", "36": "0:G#5:3"})},
        {"part": "muted_horn", "role": "tune", "dynamic": "mp", "bars": copy_bars(zap_B_tune, 21, 28, 41, -12)},
        {"part": "muted_horn", "role": "tune", "dynamic": "mf", "bars": copy_bars(zap_A_tune, 5, 12, 49)},
        {"part": "viola", "role": "double", "dynamic": "mf", "source": "muted_horn", "interval": -12, "sections": ["A''"]},
    ],
}

# ---------------------------------------------------------------- SHADOW
dark_A_tune = {
    "5": "0:C4:2 2:Ab3:1 3:Bb3:1", "6": "0:Ab3:3 3:G3:1", "7": "0:F3:2 2:Bb3:2", "8": "0:C4:3",
    "9": "0:Ab3:1 1:C4:1 2:F4:2", "10": "0:Ab4:1 1:F4:1 2:Db4:2", "11": "0:Bb3:2 2:G3:1 3:E3:1", "12": "0:F3:3"}
dark_B_tune = {
    "21": "0:Ab3:1 1:C4:1 2:Eb4:2", "22": "0:G4:3 3:F4:1", "23": "0:F4:2 2:C4:2", "24": "0:Db4:3",
    "25": "0:C4:1 1:Db4:1 2:Eb4:2", "26": "0:Bb4:2 2:G4:2", "27": "0:Ab4:2 2:F4:1 3:Db4:1", "28": "0:E4:3"}
dark_A = ["Fm", "Db", "Bbm", "C", "Fm", "Db", "Bbm|C", "Fm"]
dark_B = ["Ab", "Eb", "Fm", "Db", "Ab", "Eb", "Db", "C"]
TOLL = {**PULSE, "lantern_mallet": "pulse"}
DRUM = {**TOLL, "bowed_veil": "pad", "timpani": "pulse"}
dark = {
    "title": "The Last Mile Down", "biome": "shadow", "dragon": "Noctyrax", "key": "F minor", "bpm": 88, "form": FORM52,
    "mood": "The slowest and darkest: a long walk down with a bell somewhere above; grave, not horror.",
    "chart": {"Intro": ["Fm"] * 4, "A": dark_A, "A'": dark_A, "B": dark_B,
              "B'": ["Ab", "Eb", "Fm", "Db", "Bbm", "Db", "C", "C"], "Bridge": ["Fm", "Db", "Fm", "C"],
              "A''": dark_A, "Turn": ["Db", "C", "Db", "C"]},
    "parts": {
        "Intro": TOLL,
        "A": {**TOLL, "cello": "tune"},
        "A'": {**DRUM, "cello": "tune", "muted_horn": "counter"},
        "B": {**DRUM, "muted_horn": "tune"},
        "B'": {**DRUM, "cello": "tune", "muted_horn": "counter"},
        "Bridge": {**TOLL, "bowed_veil": "pad"},
        "A''": {**DRUM, "cello": "tune", "viola": "double"},
        "Turn": DRUM,
    },
    "new_patches": {"cello": "tools/retro_music/dragon_themes_and_stingers/scripts/dragon_scores.py cello_patch(); calibrate to the violin_1 lane (it is the lead)"},
    "ostinato": {
        "hollow_bass": {"anchor": "D2", "pattern": "0:B:4"},
        "thread_pluck": {"anchor": "C3", "pattern": "0:R:1 1:R5:1 2:R8:1 3:R5:1"},
        "lantern_mallet": {"anchor": "C5", "pattern": "0:R:2", "bars": "odd", "dynamic": "pp"},
    },
    "pad": {"part": "bowed_veil", "anchor": "C3"},
    "percussion": {
        "timpani": {"pitches": ["F2", "C3"], "stroke": "pp", "rolls": [20, 52], "roll_levels": ["pp", "p"]},
    },
    "lines": [
        {"part": "cello", "role": "tune", "dynamic": "mp", "bars": dark_A_tune},
        {"part": "cello", "role": "tune", "dynamic": "mp", "bars": copy_bars(dark_A_tune, 5, 12, 13)},
        {"part": "muted_horn", "role": "counter", "dynamic": "p", "bars": {"19": "0:F3:2 2:E3:2", "20": "0:F3:4"}},
        {"part": "muted_horn", "role": "tune", "dynamic": "mp", "bars": dark_B_tune},
        {"part": "cello", "role": "tune", "dynamic": "mp", "bars": copy_bars(dark_B_tune, 21, 24, 29, 0, {
            "33": "0:Db4:1 1:Eb4:1 2:F4:2", "34": "0:Ab4:2 2:F4:1 3:Db4:1", "35": "0:E4:2 2:G4:2", "36": "0:C4:3"})},
        {"part": "muted_horn", "role": "counter", "dynamic": "p", "bars": {"35": "0:G3:4", "36": "0:E3:4"}},
        {"part": "cello", "role": "tune", "dynamic": "mf", "bars": copy_bars(dark_A_tune, 5, 12, 41)},
        {"part": "viola", "role": "double", "dynamic": "mf", "source": "cello", "interval": 12, "sections": ["A''"]},
    ],
}

TRACKS = {"embers_underfoot": fire, "the_long_draught": air, "charged_stone": zap, "the_last_mile_down": dark}
RANGES = {"muted_horn": ("F2", "F5"), "timpani": ("D2", "A3"), "viola": ("C3", "Bb5"), "violin_1": ("G3", "Bb5"),
          "reed": ("A3", "Bb5"), "cello": ("C2", "E5"), "lantern_mallet": ("C4", "Bb5")}

# ---------------------------------------------------------------- checks


def check(slug, t):
    errs = []
    sections, bar = [], 1
    for name, n in t["form"]:
        sections.append((name, bar, bar + n - 1)); bar += n
    total = bar - 1
    sec_of = {b: name for name, f, l in sections for b in range(f, l + 1)}
    harmony = {}
    for name, f, l in sections:
        bars = t["chart"][name]
        if len(bars) != l - f + 1:
            errs.append(f"{name} chart has {len(bars)} bars")
        for i, lab in enumerate(bars):
            halves = lab.split("|")
            harmony[f + i] = [chord(h) for h in halves]

    def chord_at(beat):
        b = int(beat // 4) + 1
        hs = harmony[b]
        return hs[int((beat % 4) // (4 / len(hs)))]

    notes = []  # (part, role, start, dur, midi)
    for ln in t["lines"]:
        if ln["role"] == "double":
            continue
        for b, text in ln["bars"].items():
            b = int(b)
            if ln["part"] not in t["parts"][sec_of[b]]:
                errs.append(f"{ln['part']} written in bar {b} but not in {sec_of[b]} parts")
            elif t["parts"][sec_of[b]][ln["part"]] != ln["role"]:
                errs.append(f"{ln['part']} bar {b} role {ln['role']} vs part plan {t['parts'][sec_of[b]][ln['part']]}")
            end = 0
            for tok in text.split():
                o, p, d = tok.split(":"); o, d = float(o), float(d)
                if o < end or o + d > 4:
                    errs.append(f"{ln['part']} bar {b} token {tok} overlaps or spills")
                end = o + d
                notes.append((ln["part"], ln["role"], (b - 1) * 4 + o, d, midi(p)))
    for ln in t["lines"]:
        if ln["role"] != "double":
            continue
        for part, role, s, d, m in list(notes):
            if part == ln["source"] and role == "tune" and sec_of[int(s // 4) + 1] in ln["sections"]:
                notes.append((ln["part"], "double", s, d, m + ln["interval"]))
    tune = sorted([n for n in notes if n[1] == "tune"], key=lambda n: n[2])
    for i, n in enumerate(tune):
        for o in tune[:i]:
            if max(n[2], o[2]) < min(n[2] + n[3], o[2] + o[3]):
                errs.append(f"tunes overlap at bar {int(n[2]//4)+1}")
        if n[4] > midi("Bb5"):
            errs.append(f"tune above Bb5 at bar {int(n[2]//4)+1}")
        # strong-beat chord tones (beats 1 and 3) for every tune note sounding there
    for part, role, s, d, m in notes:
        lo, hi = RANGES.get(part, ("C0", "C9"))
        if not midi(lo) <= m <= midi(hi):
            errs.append(f"{part} out of range at bar {int(s//4)+1}: {m}")
        for beat in range(int(s), int(s + d + .999)):
            if s <= beat < s + d:
                strong = beat % 4 in (0, 2)
                if (role in ("counter",) or (role in ("tune", "double") and strong)) and m % 12 not in chord_at(beat)["pcs"]:
                    errs.append(f"{part} {role} bar {beat//4+1} beat {beat%4+1} non-chord-tone {m%12}")
        if role == "counter":
            if d < 2:
                errs.append(f"counter {part} shorter than 2 beats at bar {int(s//4)+1}")
    spans = []
    for n in tune:
        if spans and n[2] - spans[-1][1] < 1:
            spans[-1][1] = max(spans[-1][1], n[2] + n[3])
        else:
            spans.append([n[2], n[2] + n[3]])
    for a, b in spans:
        if not 8 <= b - a <= 16:
            errs.append(f"phrase at bar {int(a//4)+1} lasts {b-a} beats")
    # ostinato tokens are chord tones by construction; check B8/R5 against chord
    for part, spec in t["ostinato"].items():
        for tok in spec["pattern"].split():
            deg = tok.split(":")[1]
            assert deg in ("R", "B", "R5", "R8", "B8"), deg
    # tutti
    allparts = {p for plan in t["parts"].values() for p in plan}
    for b in range(1, total + 1):
        plan = set(t["parts"][sec_of[b]])
        written = {n[0] for n in notes if int(n[2] // 4) + 1 == b or (n[2] < b * 4 and n[2] + n[3] > (b - 1) * 4)}
        accomp = {p for p, r in t["parts"][sec_of[b]].items() if r in ("pulse", "pad")}
        active = accomp | written
        if active == allparts:
            errs.append(f"bar {b} tutti")
    secs = total * 240 / t["bpm"]
    return errs, total, secs, len(tune), len(spans)


ok = True
for slug, t in TRACKS.items():
    errs, total, secs, ntune, nphr = check(slug, t)
    print(f"{slug}: {total} bars, {secs:.3f} s, {ntune} tune notes, {nphr} phrases, {len(errs)} problems")
    for e in errs:
        print("   ", e)
    ok &= not errs
out = {"notation": ("Bars are 1-based. Each bar is offset:pitch:duration tokens, zero-based beats within the bar. "
                    "Chart labels use one chord per bar; 'X|Y' splits the bar 2+2. Ostinato degrees: R = chord root placed "
                    "nearest the anchor, B = written bass (slash note, else root) nearest the anchor, R5 = R+7, R8 = R+12, "
                    "B8 = B+12; in split bars each onset uses the chord sounding at that onset. Levels are music21 dynamics."),
       **TRACKS}
Path(sys.argv[1]).write_text(json.dumps(out, indent=1) + "\n")
print("ALL CLEAN" if ok else "PROBLEMS")
