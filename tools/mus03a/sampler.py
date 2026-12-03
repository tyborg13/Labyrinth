"""Voice sampler, 17 bars at 104 BPM."""
from tools.mus03a import arrangement as a

FORM = (("Horn", 5), ("Timpani", 4), ("Snare", 4), ("Together", 4))


def compose():
    s = a.score("voice_sampler", "Voice sampler", 104, "E minor", FORM)
    notes = a.director_notes(s["slug"])
    call = notes["muted_horn_call"]
    hold_bar = max(call, key=int)
    a.line(s, "muted_horn", {bar: text for bar, text in call.items() if bar != hold_bar}, "mp")
    a.line(s, "muted_horn", {hold_bar: call[hold_bar]}, "mf")
    for bar in range(6, 10):
        a.add(s, "timpani", bar, 0, .25, "E2", a.VELOCITY["p"], "pulse")
        if bar == 9:
            a.roll(s, "timpani", bar, 2, a.PITCH("B2"), a.VELOCITY["pp"], a.VELOCITY["p"])
        else:
            a.add(s, "timpani", bar, 2, .25, "B2", a.VELOCITY["p"], "pulse")
    for bar in range(10, 14):
        a.add(s, "field_snare", bar, 1, .25, a.SNARE_MIDI_PITCH, a.VELOCITY["pp"], "pulse", "ghost")
        if bar == 13:
            a.roll(s, "field_snare", bar, 2, a.SNARE_MIDI_PITCH, a.VELOCITY["pp"], a.VELOCITY["p"])
        else:
            a.add(s, "field_snare", bar, 3, .25, a.SNARE_MIDI_PITCH, a.VELOCITY["pp"], "pulse", "ghost")
    a.line(s, "reed", notes["together_reed"], "mp")
    pitch, first, last = a.rule_match(notes["together_horn_hold"], r"^([A-G][b#]?\d) whole note in bars (\d+)-(\d+)")
    together = range(int(first), int(last) + 1)
    a.line(s, "muted_horn", {str(bar): f"0:{pitch}:{a.BAR}" for bar in together}, "p", role="counter")
    for bar in together:
        a.add(s, "hollow_bass", bar, 0, 4, "E2", a.VELOCITY["mp"], "pulse")
        for offset, pitch in enumerate(("E3", "B3", "E4", "B3")):
            a.add(s, "thread_pluck", bar, offset, 1, pitch, a.pulse_velocity("", offset), "pulse")
        for offset in a.STRONG_BEATS:
            a.add(s, "timpani", bar, offset, .25, "E2", a.VELOCITY["p"], "pulse")
        for offset in (1, 3):
            a.add(s, "field_snare", bar, offset, .25,
                  a.SNARE_MIDI_PITCH, a.VELOCITY["pp"], "pulse", "ghost")
    return a.finish(s)
