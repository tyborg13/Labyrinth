"""Under the Worldspine, Earth pilot."""
from tools.mus03a import arrangement as a

A = ("Em", "Em", "C", "D", "Em", "Am", "Bm", "Em")
B = ("G", "D/F#", "Em", "C", "Am", "C", "B", "B")
CHART = {
    "A": A, "A'": A, "B": B,
    "B'": B[:5] + ("Am", "B", "B"), "Bridge": ("Em", "Em", "C", "Em"),
    "A''": A, "Turn": ("B",) * 4,
}
PULSE = {"hollow_bass": "pulse", "thread_pluck": "pulse"}
KETTLE = {**PULSE, "timpani": "pulse"}
PAD = {**KETTLE, "bowed_veil": "pad"}
PARTS = {
    "Intro": {**PULSE, "bowed_veil": "pad"},
    "A": {**KETTLE, "reed": "tune"},
    "A'": {**PAD, "reed": "tune", "muted_horn": "counter"},
    "B": {**PAD, "viola": "tune"},
    "B'": {**PAD, "viola": "tune"},
    "Bridge": {**PULSE, "bowed_veil": "pad"},
    "A''": {**PAD, "reed": "tune", "viola": "double", "muted_horn": "counter", "field_snare": "pulse"},
    "Turn": KETTLE,
}


def timpani_pitch(segment):
    # The brief restricts the drum to E and B. Use the tonic where available.
    return next(p for p in (a.PITCH("E2"), a.PITCH("B2")) if p % 12 in segment["pitches"])


def compose():
    s = a.score("under_the_worldspine", "Under the Worldspine", 104, "E minor")
    notes = a.director_notes(s["slug"])
    a.chart(s, {**CHART, "Intro": notes["intro_harmony"]}, PARTS)
    s["documented_exceptions"] = {
        "pickup": "The pickup overlaps the second half note. D/F# omits the fifth below F# because C# is outside D.",
        "rolls": "Intro and Bridge stay reduced. Rolls into A and A'' would add percussion to these bars.",
    }
    a.line(s, "reed", notes["reed"], notes["reed_dynamics"])
    a.line(s, "viola", notes["viola_tune"], notes["viola_tune_dynamic"])
    a.line(s, "muted_horn", notes["muted_horn_holds"], notes["muted_horn_dynamic"], role="counter")
    floor, exception_bar = a.rule_match(notes["viola_double"], r"under ([A-G][b#]?\d) .* in bar (\d+)")
    for note in list(s["notes"]):
        bar = int(note["beat"] // a.BAR) + 1
        if note["instrument"] != "reed" or a.section_name(s, bar) != "A''":
            continue
        pitch = note["pitch"] - 12
        if pitch < a.PITCH(floor) and bar == int(exception_bar):
            pitch = note["pitch"]
        a.add(s, "viola", bar, note["beat"] % a.BAR, note["duration"], pitch, note["velocity"], "double")
    ghost_bars = a.listed_bars(notes["climax_roster"])
    no_timpani = a.listed_bars(notes["timpani_exceptions"])
    for entry in s["harmony"]:
        bar, section = entry["bar"], entry["section"]
        segment = entry["chords"][0]
        bass = a.tone_near(segment["bass"], a.PITCH("E2"))
        for offset in a.STRONG_BEATS:
            a.add(s, "hollow_bass", bar, offset, 2, bass, a.pulse_velocity(section, offset), "pulse")
        fifth_below = bass - 5
        if fifth_below % 12 in segment["pitches"]:
            a.add(s, "hollow_bass", bar, 3.5, .5, fifth_below, a.pulse_velocity(section, 3.5), "pulse")
        pluck = a.tone_near(segment["root"], a.PITCH("E3"))
        for index, interval in enumerate((0, 7, 12, 7) * 2):
            offset = index / 2
            a.add(s, "thread_pluck", bar, offset, .5, pluck + interval, a.pulse_velocity(section, offset), "pulse")
        if "bowed_veil" in PARTS[section] and bar >= 3:
            a.pad(s, bar, segment, a.PITCH("E3"), section)
        if "timpani" in PARTS[section] and bar not in no_timpani:
            drum = timpani_pitch(segment)
            a.add(s, "timpani", bar, 0, .25, drum, a.VELOCITY["p"], "pulse")
            if bar in (12, 20, 28, 36, 48, 52):
                a.roll(s, "timpani", bar, 2, drum, a.VELOCITY["pp"], a.VELOCITY["p"])
        if bar in ghost_bars:
            for offset in (1, 3):
                a.add(s, "field_snare", bar, offset, .25, a.SNARE_MIDI_PITCH, a.VELOCITY["pp"], "pulse", "ghost")
    return a.finish(s)
