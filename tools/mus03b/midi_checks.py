"""Read back every MIDI event, including authored same-pitch snare stacks."""
from collections import Counter, defaultdict

import mido

from tools.mus03a import arrangement as a


def readback(path, score):
    midi = mido.MidiFile(path)
    end_tick = score["bars"] * a.BAR * midi.ticks_per_beat
    expected, actual = Counter(), Counter()
    stacks = defaultdict(list)
    for n in score["notes"]:
        part, pitch = n["instrument"], n["pitch"]
        start, stop = (round(beat * midi.ticks_per_beat) for beat in (n["beat"], n["beat"] + n["duration"]))
        expected[part, start, pitch, n["velocity"]] += 1
        expected[part, stop, pitch, 0] += 1
        stacks[part, n["beat"], n["duration"], pitch].append(n.get("articulation"))
    issues = []
    for track in midi.tracks:
        tick = 0
        for event in track:
            tick += event.time
            if event.type not in {"note_on", "note_off"}:
                continue
            is_percussion = score["patches"][track.name].get("midi_percussion", False)
            if (event.channel == 9) != is_percussion:
                issues.append(f"{track.name} MIDI channel {event.channel + 1} at tick {tick}")
            actual[track.name, tick, event.note, event.velocity if event.type == "note_on" else 0] += 1
        if tick != end_tick:
            issues.append(f"{track.name} final tick {tick} vs {end_tick}")
    if actual != expected:
        issues.append(f"{sum((expected - actual).values())} missing and {sum((actual - expected).values())} extra MIDI events")
    if abs(midi.length - score["bars"] * 240 / score["bpm"]) >= .001:
        issues.append(f"MIDI tempo mismatch | {midi.length:.6f} s")
    for (part, beat, duration, pitch), articulations in stacks.items():
        if len(articulations) > 1:
            bar = int(beat // a.BAR) + 1
            yield None, (f"Authored simultaneous MIDI strikes | {part} bar {bar} beat {beat % a.BAR + 1:g}, "
                         f"pitch {pitch}, {duration:g} beat gate | {articulations}")
    for issue in issues:
        yield None, issue
    yield not issues, (f"MIDI round trip | {sum(actual.values())} note messages, "
                       f"{len(midi.tracks) - 1} sounding tracks, event-by-event score readback")
