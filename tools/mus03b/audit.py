"""The director-data checks that complement the pilot's shared rules 1–8."""
from collections import Counter
from functools import partial

from tools.mus03a import arrangement as a, check
from tools.mus03b import compose

SUBDIVISIONS = {"fire": 2, "air": 4, "lightning": 2, "shadow": 1}


def signature(note, first):
    return note["beat"] - first, note["duration"], note["pitch"], note["velocity"], note.get("articulation")


def percussion_events(spec, part, bar, section, chords):
    roll = bar in spec.get("rolls", ())
    roll_pitch = a.SNARE_MIDI_PITCH
    if part == "timpani":
        pitches = [a.PITCH(name) for name in spec["pitches"]]
        pitch = next((p for p in pitches if p % 12 in chords[0]["pitches"]), None)
        if pitch is not None:
            yield 0, compose.PILOT_STRIKE_GATE, pitch, a.VELOCITY[spec["stroke"]], None
        roll_pitch = next((p for p in pitches if p % 12 in chords[-1]["pitches"]), None)
    roll_offsets = {2 + i / a.ROLL_DIVISION for i in range(2 * a.ROLL_DIVISION)} if roll else set()
    for offset, pitch, level in (*spec.get("hits", ()), *spec.get("extra", {}).get(section, ())):
        articulation = spec.get("articulation")
        if roll and part == "field_snare" and articulation == "ghost" and 2 <= offset < a.BAR:
            continue
        if part == "timpani" and pitch == roll_pitch and offset in roll_offsets:
            continue
        gate = a.synth.DRUM_GATES[pitch] if part == "drums" else compose.PILOT_STRIKE_GATE
        yield offset, gate, pitch, a.VELOCITY[level], articulation
    if roll:
        division = a.ROLL_DIVISION
        low, high = (a.VELOCITY[level] for level in spec["roll_levels"])
        for step, offset in enumerate(sorted(roll_offsets)):
            yield offset, 1 / division, roll_pitch, round(low + (high - low) * step / (2 * division - 1)), "roll"


def ostinato_events(spec, bar, section, chords, role):
    anchor = a.PITCH(spec["anchor"])
    for offset, degree, duration in compose.pattern(spec, bar):
        basis, interval = compose.DEGREES[degree]
        for chord in chords:
            if role == "pulse":
                start = max(offset, chord["start"])
                stop = min(offset + duration, chord["end"])
                if start >= stop:
                    continue
            elif chord["start"] <= offset < chord["end"]:
                start, stop = offset, offset + duration
            else:
                continue
            pitch = a.tone_near(chord[basis], anchor) + interval
            level = (a.VELOCITY[spec["dynamic"]] if "dynamic" in spec
                     else a.pulse_velocity(section, start))
            yield start, stop - start, pitch, level, None


def bar_rules(_score, row, notes, *, entry):
    bar, section, chords = row["bar"], row["section"], row["chords"]
    first = (bar - 1) * a.BAR
    plan = entry["parts"][section]
    accent_errors, grid_errors = [], []
    for note in notes:
        if plan.get(note["instrument"]) != note["role"]:
            grid_errors.append(f"bar {bar} {note['instrument']} {note['role']} differs from the section roster")
    onsets = [n for n in notes if n["beat"] >= first]
    for part, spec in entry["ostinato"].items():
        actual = Counter(signature(n, first) for n in onsets if n["instrument"] == part)
        expected = Counter(ostinato_events(spec, bar, section, chords, plan[part])) if part in plan else Counter()
        if Counter((e[0], e[1]) for e in actual.elements()) != Counter((e[0], e[1]) for e in expected.elements()):
            grid_errors.append(f"bar {bar} {part} onsets or durations differ from the written pattern")
        if actual != expected:
            accent_errors.append(f"bar {bar} {part} pitches or accents differ from the written pattern")
    for part, spec in entry["percussion"].items():
        actual = Counter(signature(n, first) for n in onsets if n["instrument"] == part)
        expected = Counter(percussion_events(spec, part, bar, section, chords)) if part in plan else Counter()
        if actual != expected:
            accent_errors.append(f"bar {bar} {part} strikes or rolls differ from the written placement, pitch or level")
    part = entry["pad"]["part"]
    actual = Counter(signature(n, first) for n in onsets if n["instrument"] == part)
    anchor = a.PITCH(entry["pad"]["anchor"])
    pad_level = a.VELOCITY["ppp" if section == "Bridge" else "p"]
    expected = Counter((c["start"], c["end"] - c["start"], pitch, pad_level, None)
                       for c in chords for pitch in a.written_triad(c, anchor)) if part in plan else Counter()
    if actual != expected:
        grid_errors.append(f"bar {bar} {part} differs from the written chord-segment pad")
    return accent_errors, grid_errors


def double_errors(entry, tune, doubles):
    expected = Counter()
    bar_sections = [section for section, count in entry["form"] for _ in range(count)]
    for line in entry["lines"]:
        if line["role"] != "double":
            continue
        for note in tune:
            if (note["instrument"] == line["source"]
                    and bar_sections[int(note["beat"] // a.BAR)] in line["sections"]):
                expected[line["part"], note["beat"], note["duration"], note["pitch"] + line["interval"],
                         a.VELOCITY[line["dynamic"]]] += 1
    actual = Counter((n["instrument"], n["beat"], n["duration"], n["pitch"], n["velocity"]) for n in doubles)
    return [f"{label} double {part} at beat {beat:g}, pitch {pitch}, length {duration:g}, velocity {velocity} × {count}"
            for label, delta in (("Missing", expected - actual), ("Extra", actual - expected))
            for (part, beat, duration, pitch, velocity), count in delta.items()]


def contract(entry):
    form = tuple((section, bars) for section, bars in entry["form"])
    return check.AuditContract(entry["bpm"], form, SUBDIVISIONS[entry["biome"]],
                               partial(bar_rules, entry=entry), partial(double_errors, entry))


def source_checks(score, entry):
    expected_chart = [label for section, _ in entry["form"] for label in entry["chart"][section]]
    actual_chart = ["|".join(chord["label"] for chord in row["chords"]) for row in score["harmony"]]
    yield "Chart and section roles match the protected data", actual_chart == expected_chart and score["part_plan"] == entry["parts"]
    expected = Counter()
    for line in entry["lines"]:
        if line["role"] == "double":
            continue
        for bar, notes in line["bars"].items():
            for token in notes.split():
                offset, pitch, duration = token.split(":")
                expected[line["part"], line["role"], (int(bar) - 1) * a.BAR + float(offset), float(duration),
                         a.PITCH(pitch), a.VELOCITY[line["dynamic"]]] += 1
    actual = Counter((n["instrument"], n["role"], n["beat"], n["duration"], n["pitch"], n["velocity"])
                     for n in score["notes"] if n["role"] in {"tune", "counter", "answer"})
    yield f"Literal tune/counter readback | {sum(actual.values())} notes", actual == expected
