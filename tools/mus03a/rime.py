"""Rime Across the Floor, Ice pilot."""
from tools.mus03a import arrangement as a

A = ("Ebm", "Cb", "Abm", "Bbsus4|Bb", "Ebm", "Cb", "Abm", "Bb")
B = ("Gb", "Db", "Cb", "Fb", "Gb", "Abm", "Bbsus4", "Bb")
CHART = {
    "A": A, "A'": A, "B": B, "B'": B,
    "Bridge": ("Ebm", "Cb", "Ebm", "Bb"), "A''": A,
    "Turn": ("Cb", "Abm", "Bbsus4", "Bb"),
}
PULSE = {"hollow_bass": "pulse", "thread_pluck": "pulse"}
GLINT = {**PULSE, "lantern_mallet": "answer"}
PAD = {**GLINT, "timpani": "pulse", "bowed_veil": "pad"}
PARTS = {
    "Intro": PULSE,
    "A": {**GLINT, "violin_1": "tune"},
    "A'": {**PAD, "violin_1": "tune", "viola": "counter"},
    "B": {**PAD, "reed": "tune"},
    "B'": {**PAD, "reed": "tune"},
    "Bridge": {**PULSE, "bowed_veil": "pad", "field_snare": "pulse"},
    "A''": {**PAD, "violin_1": "tune"},
    "Turn": PAD,
}


def compose():
    s = a.score("rime_across_the_floor", "Rime Across the Floor", 92, "Eb minor")
    notes = a.director_notes(s["slug"])
    a.chart(s, {**CHART, "Intro": notes["intro_harmony"]}, PARTS)
    s["documented_exceptions"] = {
        "bridge_roll": "The Ice snare pickup into A'' starts in Bridge bar 40.",
    }
    a.line(s, "violin_1", notes["violin_1"], notes["violin_1_dynamics"])
    a.line(s, "viola", notes["viola_counter"], notes["viola_counter_dynamic"], role="counter")
    a.line(s, "reed", notes["reed"], notes["reed_dynamic"])
    ceiling, glint_dynamic = a.rule_match(notes["glint_rule"], r"at or below ([A-G][b#]?\d), (\w+)\.")
    glint_ceiling = a.PITCH(ceiling)
    no_timpani = a.listed_bars(notes["timpani_exceptions"])
    for entry in s["harmony"]:
        bar, section = entry["bar"], entry["section"]
        first, last = entry["chords"][0], entry["chords"][-1]
        bass = a.tone_near(first["bass"], a.PITCH("Eb2"))
        a.add(s, "hollow_bass", bar, 0, 4, bass, a.pulse_velocity(section, 0), "pulse")
        pluck = a.tone_near(first["root"], a.PITCH("Eb3"))
        for offset, interval in enumerate((0, 7, 0, 7)):
            a.add(s, "thread_pluck", bar, offset, 1,
                  pluck + interval, a.pulse_velocity(section, offset), "pulse")
        if bar in notes["glint_bars"] and "lantern_mallet" in PARTS[section]:
            pitch = glint_ceiling - min((glint_ceiling - pc) % 12 for pc in last["pitches"])
            a.add(s, "lantern_mallet", bar, 3.5, .5, pitch, a.VELOCITY[glint_dynamic], "answer")
        if "bowed_veil" in PARTS[section]:
            for segment in entry["chords"]:
                a.pad(s, bar, segment, a.PITCH("Eb3"), section)
        if "timpani" in PARTS[section] and bar not in no_timpani:
            drum = next(p for p in (a.PITCH("Eb2"), a.PITCH("Bb2")) if p % 12 in first["pitches"])
            a.add(s, "timpani", bar, 0, .25, drum, a.VELOCITY["pp"], "pulse")
        if bar == 40:
            a.roll(s, "field_snare", bar, 2, a.SNARE_MIDI_PITCH, a.VELOCITY["ppp"], a.VELOCITY["pp"])
    return a.finish(s)
