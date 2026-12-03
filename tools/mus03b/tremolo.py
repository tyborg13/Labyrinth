"""Measure the amplitude modulation in the actual Lightning pad mix stem."""
import numpy as np

from tools.mus03a import render

ENVELOPE_HZ = 200  # 5 ms RMS blocks, independent of the expected 8 Hz result
WINDOW_SECONDS = 1
EXPECTED_PEAK_HZ = 8


def measure(stem, score):
    block = render.RATE // ENVELOPE_HZ
    samples = WINDOW_SECONDS * render.RATE
    full_holds = {note["beat"] for note in score["notes"]
                  if note["instrument"] == "bowed_veil" and note["duration"] == score["beats_per_bar"]}
    hold_seconds = score["beats_per_bar"] * 60 / score["bpm"]
    trim = (hold_seconds - WINDOW_SECONDS) / 2
    envelopes = []
    for beat in sorted(full_holds):
        start = round((beat * 60 / score["bpm"] + trim) * render.RATE)
        audio = stem[start:start + samples].reshape(-1, block, 2)
        envelopes.append(np.sqrt(np.mean(audio ** 2, axis=(1, 2))))
    rms = np.array(envelopes)
    centred = rms / rms.mean(axis=1, keepdims=True) - 1
    power = (np.abs(np.fft.rfft(centred * np.hanning(rms.shape[1]))) ** 2).mean(axis=0)
    freqs = np.fft.rfftfreq(rms.shape[1], 1 / ENVELOPE_HZ)
    peak = int(np.argmax(power[1:])) + 1
    return {"peak_hz": float(freqs[peak]), "expected_hz": EXPECTED_PEAK_HZ, "holds": len(rms),
            "first_bars": [int(beat // score["beats_per_bar"]) + 1 for beat in sorted(full_holds)],
            "frequency_hz": freqs.tolist(), "mean_power": power.tolist()}
