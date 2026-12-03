"""Check the rendered loop's note and echo carry across the boundary."""
import math

import numpy as np

from tools.retro_music import pilot_engine as synth

# One bar of pre-roll exceeds the longest legacy echo delay (2.25 beats).
REFERENCE_BEATS = 4
TOLERANCE = 1e-12
PILOT_CROSSINGS = {"under_the_worldspine": {"timpani": 8}, "rime_across_the_floor": {"bowed_veil": 3}}


class NoteWrap:
    def __init__(self):
        self.crossing_notes = 0
        self.max_error = 0.0

    def place(self, stem, signal, start, pan):
        split = len(stem) - start
        if len(signal) <= split:
            synth.v01.circular_add(stem, signal, start, pan)
            return
        tail = signal[split:]
        angle = (pan + 1) * np.pi / 4
        expected = stem[:len(tail)] + tail[:, None] * [math.cos(angle), math.sin(angle)]
        synth.v01.circular_add(stem, signal, start, pan)
        self.crossing_notes += 1
        self.max_error = max(self.max_error, float(np.max(np.abs(stem[:len(tail)] - expected))))


def echo_wrap(stem, mixed, wet, beat_seconds):
    # Reference the join in the middle of a short buffer. An echo that passes
    # only in the middle of a buffer, or drops at the cycle boundary, differs.
    span = round(REFERENCE_BEATS * beat_seconds * synth.RATE)
    around_join = np.concatenate((stem[-span:], stem[:span]))
    reference = synth.v01.circular_dark_echo(around_join, wet, beat_seconds)[span:]
    around_join[:span] = 0
    without_previous_bar = synth.v01.circular_dark_echo(around_join, wet, beat_seconds)[span:]
    return {"max_error": float(np.max(np.abs(mixed[:span] - reference))),
            "carry_peak": float(np.max(np.abs(reference - without_previous_bar)))}


def measure(score, levels, *, expected_crossings=None):
    stems = levels["tail_wrap"]
    if expected_crossings is None:
        expected_crossings = PILOT_CROSSINGS.get(score["slug"], {})
    note_counts = {name: data["crossing_notes"] for name, data in stems.items()
                   if data["crossing_notes"]}
    dry_error = max(data["dry_max_error"] for data in stems.values())
    echo_error = max(data["echo"]["max_error"] for data in stems.values())
    echo_peak = max(data["echo"]["carry_peak"] for data in stems.values())
    return (all(note_counts.get(part, 0) == count for part, count in expected_crossings.items())
            and dry_error <= TOLERANCE and echo_error <= TOLERANCE
            and echo_peak > TOLERANCE,
            f"Tail wrap | crossing notes {note_counts} | note error {dry_error:.1e}, "
            f"echo error {echo_error:.1e}, echo carry peak {echo_peak:.3e}")
