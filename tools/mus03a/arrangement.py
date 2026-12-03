"""Expand authored bar charts and the two brief-defined accompaniment patterns."""
from copy import deepcopy
import json
from pathlib import Path
import re

from music21.dynamics import dynamicStrToScalar

from tools.retro_music import pilot_engine as synth

# The same part can have different roles in adjacent sections (mus-02 convention).
FORM = (("Intro", 4), ("A", 8), ("A'", 8), ("B", 8), ("B'", 8),
        ("Bridge", 4), ("A''", 8), ("Turn", 4))
BAR = 4
STRONG_BEATS = (0, 2)
VELOCITY = {level: round(127 * dynamicStrToScalar[level])
            for level in ("ppp", "pp", "p", "mp", "mf")}
PITCH = synth.v01.pitch
CHORD_INTERVALS = {"": (0, 4, 7), "m": (0, 3, 7), "sus4": (0, 5, 7), "sus2": (0, 2, 7)}
CHROMATIC_NAMES = ("C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B")
ROLL_DIVISION = 4  # sixteenths
SNARE_MIDI_PITCH = 38
DIRECTOR_NOTES = Path(__file__).with_name("director_notes.json")


def director_notes(slug):
    return json.loads(DIRECTOR_NOTES.read_text())[slug]


def section_name(s, bar):
    return next(section["name"] for section in s["sections"]
                if section["first_bar"] <= bar <= section["last_bar"])


def rule_match(rule, pattern):
    """Read a specific notation from the director's prose-valued fields."""
    match = re.search(pattern, rule)
    if match is None:
        raise ValueError(f"Unrecognized director rule: {rule}")
    return match.groups()


def listed_bars(rule):
    bars, = rule_match(rule, r"bars ([0-9]+(?:, [0-9]+)*)")
    return {int(bar) for bar in bars.split(", ")}


def pitch_class(label):
    return PITCH(label + "4") % 12


def chord(label, start, end):
    symbol, _, inversion = label.partition("/")
    split = 2 if len(symbol) > 1 and symbol[1] in "b#" else 1
    root_name, quality = symbol[:split], symbol[split:]
    root = pitch_class(root_name)
    return {"label": label, "start": start, "end": end, "root": root,
            "bass": pitch_class(inversion) if inversion else root,
            "pitches": [(root + interval) % 12 for interval in CHORD_INTERVALS[quality]]}


def score(slug, title, bpm, key, form=FORM):
    sections, start = [], 0
    for name, bars in form:
        sections.append({"name": name, "first_bar": start + 1, "last_bar": start + bars})
        start += bars
    return {"slug": slug, "title": title, "bpm": bpm, "key": key, "bars": start, "beats_per_bar": BAR,
            "sections": sections, "harmony": [], "notes": [], "patches": {}, "part_plan": {},
            "documented_exceptions": {}}


def chart(s, progressions, parts):
    s["part_plan"] = parts
    for section in s["sections"]:
        name = section["name"]
        bars = progressions[name]
        assert len(bars) == section["last_bar"] - section["first_bar"] + 1
        for bar, symbols in enumerate(bars, section["first_bar"]):
            halves = symbols.split("|")
            span = BAR // len(halves)
            s["harmony"].append({"bar": bar, "section": name,
                                 "chords": [chord(label, i * span, (i + 1) * span)
                                            for i, label in enumerate(halves)]})


def add(s, part, bar, offset, duration, pitch, velocity, role, articulation=None):
    if part not in s["patches"]:
        s["patches"][part] = deepcopy(synth.PATCHES[part])
    synth.v01.add(s, part, bar - 1, offset, duration, pitch, velocity)
    note = s["notes"][-1]
    note["role"] = role
    if articulation:
        note["articulation"] = articulation


def line(s, part, bars, dynamics, role="tune"):
    """Expand 1-based director bars, preserving each offset:pitch:duration token."""
    for key, text in bars.items():
        bar = int(key)
        level = dynamics[section_name(s, bar)] if isinstance(dynamics, dict) else dynamics
        for token in text.split():
            offset, pitch, duration = token.split(":")
            add(s, part, bar, float(offset), float(duration), pitch, VELOCITY[level], role)


def roll(s, part, bar, start, pitch, first, last):
    count = 2 * ROLL_DIVISION
    for stroke in range(count):
        velocity = round(first + (last - first) * stroke / (count - 1))
        add(s, part, bar, start + stroke / ROLL_DIVISION, 1 / ROLL_DIVISION,
            pitch, velocity, "pulse", "roll")


def tone_near(pitch_class, anchor):
    return anchor + (pitch_class - anchor + 6) % 12 - 6


def written_triad(segment, anchor):
    # Literal root-position spelling of the written chord, with its root in the
    # register of the ostinato. Additional inversions require an authored voicing.
    root = tone_near(segment["root"], anchor)
    return [root + (pc - root) % 12 for pc in segment["pitches"]]


def pulse_velocity(section, offset):
    quiet, strong = {"Bridge": ("ppp", "pp"), "A''": ("mp", "mf")}.get(section, ("p", "mp"))
    return VELOCITY[strong if offset in STRONG_BEATS else quiet]


def pad(s, bar, segment, anchor, section):
    offset = segment["start"]
    for pitch in written_triad(segment, anchor):
        add(s, "bowed_veil", bar, offset, segment["end"] - offset,
            pitch, VELOCITY["ppp" if section == "Bridge" else "p"], "pad")


def finish(s):
    s["notes"].sort(key=lambda n: (n["beat"], n["instrument"], n["pitch"]))
    for name in {part for plan in s["part_plan"].values() for part in plan}:
        s["patches"].setdefault(name, deepcopy(synth.PATCHES[name]))
    return s
