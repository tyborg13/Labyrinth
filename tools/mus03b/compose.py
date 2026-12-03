"""Expand the protected mus-03b director notation into the pilot score format."""
import json
from pathlib import Path

from tools.mus03a import arrangement as a
from tools.mus03a.check import chord_at

DIRECTOR_NOTES = Path(__file__).with_name("director_notes.json")
DEGREES = {"R": ("root", 0), "B": ("bass", 0), "R5": ("root", 7),
           "R8": ("root", 12), "B8": ("bass", 12)}
PILOT_STRIKE_GATE = .25  # mus-03a timpani strokes and field-snare ghosts
ROLL_START = 2


def tracks():
    data = json.loads(DIRECTOR_NOTES.read_text())
    return {slug: entry for slug, entry in data.items() if slug != "notation"}


def bar_position(beat):
    return int(beat // a.BAR) + 1, beat % a.BAR


def pattern(spec, bar):
    if spec.get("bars") == "odd" and bar % 2 == 0:
        return
    for token in spec["pattern"].split():
        offset, degree, duration = token.split(":")
        yield float(offset), degree, float(duration)


def timpani_pitch(spec, chord):
    pitches = map(a.PITCH, spec["pitches"])
    return next((pitch for pitch in pitches if pitch % 12 in chord["pitches"]), None)


def covered_by_roll(part, offset, pitch, articulation, roll_pitch):
    if roll_pitch is None or not ROLL_START <= offset < a.BAR:
        return False
    return (part == "field_snare" and articulation == "ghost"
            or part == "timpani" and pitch == roll_pitch and offset * a.ROLL_DIVISION % 1 == 0)


def add_percussion(score, part, spec, bar, section):
    first = (bar - 1) * a.BAR
    hit_articulation = spec.get("articulation")
    hits = [(offset, pitch, level, hit_articulation)
            for offset, pitch, level in (*spec.get("hits", ()), *spec.get("extra", {}).get(section, ()))]
    if part == "timpani":
        pitch = timpani_pitch(spec, chord_at(score, first))
        if pitch is not None:
            hits.append((0, pitch, spec["stroke"], None))
    roll_pitch = None
    if bar in spec.get("rolls", ()):
        roll_pitch = (timpani_pitch(spec, chord_at(score, first + ROLL_START)) if part == "timpani"
                      else a.SNARE_MIDI_PITCH)
        if roll_pitch is None:
            score["documented_exceptions"][f"TODO_DESIGN_timpani_roll_pitch_bar_{bar}"] = (
                f"Bar {bar} calls for a roll with neither authored pitch in the beat-3 chord.")
    for offset, pitch, level, articulation in hits:
        if covered_by_roll(part, offset, pitch, articulation, roll_pitch):
            score["rule_adjustments"]["covered_hits"].append({
                "bar": bar, "part": part, "offset": offset, "pitch": pitch, "level": level,
                "articulation": articulation or "stroke",
            })
            continue
        gate = a.synth.DRUM_GATES[pitch] if part == "drums" else PILOT_STRIKE_GATE
        a.add(score, part, bar, offset, gate, pitch, a.VELOCITY[level], "pulse", articulation)
    if roll_pitch is not None:
        a.roll(score, part, bar, ROLL_START, roll_pitch, *(a.VELOCITY[level] for level in spec["roll_levels"]))


def add_ostinato(score, row, part, role, spec):
    bar, section = row["bar"], row["section"]
    first = (bar - 1) * a.BAR
    anchor = a.PITCH(spec["anchor"])
    changes = [c["start"] for c in row["chords"][1:]] if role == "pulse" else []
    for offset, degree, duration in pattern(spec, bar):
        basis, interval = DEGREES[degree]
        cuts = [change for change in changes if offset < change < offset + duration]
        bounds = [offset, *cuts, offset + duration]
        pieces = []
        for start, stop in zip(bounds, bounds[1:]):
            pitch = a.tone_near(chord_at(score, first + start)[basis], anchor) + interval
            velocity = a.VELOCITY[spec["dynamic"]] if "dynamic" in spec else a.pulse_velocity(section, start)
            a.add(score, part, bar, start, stop - start, pitch, velocity, role)
            pieces.append({"offset": start, "duration": stop - start, "pitch": pitch, "velocity": velocity})
        if cuts:
            score["rule_adjustments"]["split_pulses"].append({
                "bar": bar, "part": part, "degree": degree, "pieces": pieces,
            })


def add_backing(score, entry):
    for row in score["harmony"]:
        bar, section = row["bar"], row["section"]
        for part, role in entry["parts"][section].items():
            if part in entry["ostinato"]:
                add_ostinato(score, row, part, role, entry["ostinato"][part])
            if role == "pad":
                assert part == entry["pad"]["part"] == "bowed_veil"
                for chord in row["chords"]:
                    a.pad(score, bar, chord, a.PITCH(entry["pad"]["anchor"]), section)
            if part in entry["percussion"]:
                add_percussion(score, part, entry["percussion"][part], bar, section)


def add_lines(score, lines):
    for line in lines:
        if line["role"] != "double":
            a.line(score, line["part"], line["bars"], line["dynamic"], role=line["role"])
    tune = [note for note in score["notes"] if note["role"] == "tune"]
    for line in lines:
        if line["role"] != "double":
            continue
        for note in tune:
            bar, offset = bar_position(note["beat"])
            if note["instrument"] == line["source"] and a.section_name(score, bar) in line["sections"]:
                a.add(score, line["part"], bar, offset, note["duration"],
                      note["pitch"] + line["interval"], a.VELOCITY[line["dynamic"]], "double")


def compose(slug, entry):
    score = a.score(slug, entry["title"], entry["bpm"], entry["key"], form=entry["form"])
    score.update({key: entry[key] for key in ("biome", "dragon", "mood", "new_patches") if key in entry})
    score["rule_adjustments"] = {"split_pulses": [], "covered_hits": []}
    a.chart(score, entry["chart"], entry["parts"])
    add_backing(score, entry)
    add_lines(score, entry["lines"])
    a.finish(score)
    for part, changes in entry.get("patch_overrides", {}).items():
        score["patches"][part].update(changes)
    return score
