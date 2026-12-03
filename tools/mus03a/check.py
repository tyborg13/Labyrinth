"""Written-arrangement checks adapted from mus-02's role, beat and doubling audit."""
from collections import Counter
from collections.abc import Callable
from dataclasses import dataclass
from functools import partial

import mido

from tools.mus03a import arrangement as a

EXPECTED_BPM = {"under_the_worldspine": 104, "rime_across_the_floor": 92}
PITCHED_PARTS = frozenset(a.synth.PATCHES) - {"drums", "field_snare"}
NOTE_NAMES = ("C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B")
MIN_HOLD_BEATS = 2
GRID_ROLES = {"pulse", "pad", "counter"}
OSTINATO_SUBDIVISIONS = {"under_the_worldspine": 2, "rime_across_the_floor": 1}


def chord_at(score, beat):
    row = score["harmony"][int(beat // a.BAR)]
    return next(chord for chord in row["chords"] if chord["start"] <= beat % a.BAR < chord["end"])


def end(note):
    return note["beat"] + note["duration"]


def overlaps(first, second):
    return max(first["beat"], second["beat"]) < min(end(first), end(second))


def bar_notes(score, bar):
    first, last = (bar - 1) * a.BAR, bar * a.BAR
    return [note for note in score["notes"] if note["beat"] < last and end(note) > first]


def onsets(notes, part, bar, articulation=None):
    first = (bar - 1) * a.BAR
    return tuple(sorted({n["beat"] - first for n in notes if n["instrument"] == part
                         and n.get("articulation") == articulation and first <= n["beat"] < first + a.BAR}))


def line_errors(score, check_doubles=None):
    tune = [n for n in score["notes"] if n["role"] == "tune"]
    double = [n for n in score["notes"] if n["role"] == "double"]
    motion_errors, doubling_errors = [], []
    for i, note in enumerate(tune):
        if any(overlaps(note, other) for other in tune[:i]):
            motion_errors.append(f"tunes overlap at beat {note['beat']:g}")
    for note in score["notes"]:
        role = note["role"]
        if role not in {"answer", "counter", "pad"}:
            continue
        if any(overlaps(note, t) for t in tune):
            if role == "answer" or note["duration"] < MIN_HOLD_BEATS:
                motion_errors.append(f"{role} {note['instrument']} overlaps tune at beat {note['beat']:g}")
    if check_doubles is not None:
        return motion_errors, check_doubles(tune, double)
    for note in double:
        matches = [n for n in tune if n["beat"] == note["beat"] and n["duration"] == note["duration"]]
        if len(matches) != 1 or abs(matches[0]["pitch"] - note["pitch"]) % 12 not in {0, 3, 4}:
            doubling_errors.append(f"{note['instrument']} at beat {note['beat']:g}")
    return motion_errors, doubling_errors


def midi_time_map(path):
    tick = {"set_tempo": [], "time_signature": []}
    for track in mido.MidiFile(path).tracks:
        elapsed = 0
        for event in track:
            elapsed += event.time
            if event.type == "set_tempo":
                tick[event.type].append((elapsed, event.tempo))
            elif event.type == "time_signature":
                tick[event.type].append((elapsed, event.numerator, event.denominator))
    return tick


@dataclass(frozen=True)
class AuditContract:
    bpm: int
    form: tuple
    subdivisions: int
    bar_rules: Callable
    check_doubles: Callable | None = None


def pilot_bar_rules(score, entry, notes, *, earth, ghost_bars, timpani_exceptions, glint_bars):
    accent_errors, grid_errors = [], []
    bar = entry["bar"]
    first = (bar - 1) * a.BAR
    pluck = onsets(notes, "thread_pluck", bar)
    bass = onsets(notes, "hollow_bass", bar)
    if pluck != (tuple(i / 2 for i in range(8)) if earth else (0, 1, 2, 3)):
        grid_errors.append(f"bar {bar} pluck grid {pluck}")
    if bass not in (((0, 2), (0, 2, 3.5)) if earth else ((0,),)):
        grid_errors.append(f"bar {bar} bass grid {bass}")
    has_timpani = "timpani" in score["part_plan"][entry["section"]] and bar not in timpani_exceptions
    if onsets(notes, "timpani", bar) != ((0,) if has_timpani else ()):
        accent_errors.append(f"bar {bar} timpani stroke differs from the director's beat-1 rule")
    pluck_velocities = {n["beat"] - first: n["velocity"] for n in notes if n["instrument"] == "thread_pluck"}
    if pluck and min(pluck_velocities.get(offset, 0) for offset in a.STRONG_BEATS) <= max(
            (v for beat, v in pluck_velocities.items() if beat not in a.STRONG_BEATS), default=0):
        accent_errors.append(f"bar {bar} pluck accents differ from beats 1 and 3")
    bass_events = [n for n in notes if n["instrument"] == "hollow_bass" and n["beat"] in (first, first + 2)]
    if any(n["pitch"] % 12 != chord_at(score, n["beat"])["bass"] for n in bass_events):
        accent_errors.append(f"bar {bar} bass on strong beat differs from written bass pitch")
    ghost_hits = onsets(notes, "field_snare", bar, "ghost")
    if ghost_hits != ((1, 3) if bar in ghost_bars else ()):
        accent_errors.append(f"bar {bar} ghost placement differs from the brief")
    for part in ("field_snare", "timpani"):
        rolls = [n for n in notes if n["instrument"] == part and n.get("articulation") == "roll"]
        if rolls and (onsets(notes, part, bar, "roll") != tuple(2 + i / a.ROLL_DIVISION for i in range(8))
                      or rolls[0]["velocity"] >= rolls[-1]["velocity"]
                      or [n["velocity"] for n in rolls] != sorted(n["velocity"] for n in rolls)):
            grid_errors.append(f"bar {bar} {part} roll is not a two-beat rising sixteenth pattern")
    if onsets(notes, "lantern_mallet", bar) != ((3.5,) if bar in glint_bars else ()):
        grid_errors.append(f"bar {bar} mallet glint grid")
    return accent_errors, grid_errors


def pilot_contract(slug):
    director = a.director_notes(slug)
    earth = slug == "under_the_worldspine"
    bar_rules = partial(
        pilot_bar_rules, earth=earth, ghost_bars=a.listed_bars(director["climax_roster"]) if earth else (),
        timpani_exceptions=a.listed_bars(director["timpani_exceptions"]), glint_bars=director.get("glint_bars", ()),
    )
    return AuditContract(EXPECTED_BPM[slug], a.FORM, OSTINATO_SUBDIVISIONS[slug], bar_rules)


def audit(score, midi_path, contract=None):
    if contract is None:
        contract = pilot_contract(score["slug"])
    bpm, bars = score["bpm"], score["bars"]
    times = midi_time_map(midi_path)
    yield "Rule 1, one tempo", times["set_tempo"] == [(0, mido.bpm2tempo(bpm))]
    yield "Rule 1, 4/4 throughout", times["time_signature"] == [(0, 4, 4)] and score["beats_per_bar"] == 4
    yield f"Rule 8, {bpm} BPM, {bars} bars, {bars * 240 / bpm:.6f} s", (
        bpm == contract.bpm and bars == sum(count for _, count in contract.form)
        and [(s["name"], s["last_bar"] - s["first_bar"] + 1) for s in score["sections"]] == list(contract.form)
        and [b["bar"] for b in score["harmony"]] == list(range(1, bars + 1)))
    accent_errors, chord_errors, grid_errors, dynamics_errors = [], [], [], []
    subdivisions = contract.subdivisions
    all_parts = set(score["patches"])
    sounding_parts = {note["instrument"] for note in score["notes"]}
    summaries = []
    for entry in score["harmony"]:
        bar, section = entry["bar"], entry["section"]
        first = (bar - 1) * a.BAR
        notes = bar_notes(score, bar)
        active = sorted({n["instrument"] for n in notes})
        pitches = Counter(n["velocity"] for n in notes)
        summaries.append({"bar": bar, "section": section, "active_parts": active, "part_count": len(active),
                          "velocity_counts": dict(sorted(pitches.items())), "full_tutti": set(active) == all_parts,
                          "every_rendered_part": set(active) == sounding_parts})
        if [c["start"] for c in entry["chords"]] not in ([0], [0, 2]):
            chord_errors.append(f"bar {bar} chord changes outside the half-bar grid")
        for beat in range(first, first + a.BAR):
            pcs = chord_at(score, beat)["pitches"]
            for note in notes:
                if note["role"] not in {"tune", "double"} and note["instrument"] in PITCHED_PARTS:
                    if note["beat"] <= beat < end(note) and note["pitch"] % 12 not in pcs:
                        chord_errors.append(f"bar {bar} beat {beat % 4 + 1} {note['instrument']} "
                                            f"{NOTE_NAMES[note['pitch'] % 12]}")
        accents, grids = contract.bar_rules(score, entry, notes)
        accent_errors.extend(accents)
        grid_errors.extend(grids)
        for note in notes:
            beat, name = note["beat"], note["instrument"]
            if (first <= beat < first + a.BAR and note["role"] in GRID_ROLES
                    and note.get("articulation") != "roll" and (beat * subdivisions) % 1):
                grid_errors.append(f"bar {bar} {name} at beat {beat % a.BAR + 1:g} is off the ostinato grid")
        if max(pitches, default=0) > a.VELOCITY["mf" if section == "A''" else "mp"]:
            dynamics_errors.append(f"bar {bar} above its dynamic ceiling")
    motion, doubling = line_errors(score, contract.check_doubles)
    yield f"Rule 2, accents | {len(accent_errors)} conflicts", not accent_errors
    yield f"Rule 3, one tune, answers or sustained backing | {len(motion)} conflicts", not motion
    subdivision_label = {1: "quarters", 2: "eighths", 4: "sixteenths"}[subdivisions]
    yield f"Rule 4, accompaniment on the ostinato grid ({subdivision_label}) | {len(grid_errors)} conflicts", not grid_errors
    yield f"Rule 5, sounding accompaniment chord tones | {len(chord_errors)} conflicts", not chord_errors
    yield f"Rule 6, synchronized doubling | {len(doubling)} conflicts", not doubling
    tutti = [b["bar"] for b in summaries if b["full_tutti"]]
    rendered_tutti = [b["bar"] for b in summaries if b["every_rendered_part"]]
    yield f"Rule 7, all rendered lanes active | bars {rendered_tutti}", not rendered_tutti
    yield f"Rule 7, per-bar dynamics and full tutti | {len(dynamics_errors)} dynamic violations, {len(tutti)} tutti bars", (
        not dynamics_errors and not tutti)
    lead = [n for n in score["notes"] if n["role"] == "tune"]
    above = [n for n in lead if n["pitch"] > a.PITCH("Bb5")]
    lengths = phrase_lengths(lead)
    yield f"Rule 7, tune ceiling and phrase length | {len(lead)} tune events; {len(above)} above Bb5", (
        not above and bool(lead) and all(8 <= length <= 16 for length in lengths))
    score["_audit"] = {"bars": summaries,
                       "accent_errors": accent_errors, "grid_errors": grid_errors,
                       "chord_errors": chord_errors, "motion_errors": motion,
                       "doubling_errors": doubling, "dynamics_errors": dynamics_errors, "phrase_lengths": lengths}


def phrase_lengths(notes):
    spans = []
    for note in sorted(notes, key=lambda n: n["beat"]):
        start, stop = note["beat"], end(note)
        if spans and start - spans[-1][1] < 1:
            spans[-1][1] = max(spans[-1][1], stop)
        else:
            spans.append([start, stop])
    return [stop - start for start, stop in spans]
