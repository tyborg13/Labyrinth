"""Audio chroma, harmonic density, and shift probes adapted from mus-02/director."""
from collections import Counter

import numpy as np

from tools.mus03a import check
from tools.retro_music.pilot_engine import RATE, audio

HOP_SECONDS = .05
WINDOW_FRAMES = 8192
LAG_STEPS = 10
WINDOW_SECONDS = 15
HOLD_THRESHOLD_BEATS = .5
SHIFT_GRID = 8
SHIFT_FLAG_IMPROVEMENT = .05
CHROMA_MIN = .70  # mus-02's per-window director threshold
CHROMA_FREQUENCIES = (55, 2000)


def centred_unit(matrix):
    values = matrix - matrix.mean(axis=1, keepdims=True)
    return values / np.maximum(np.linalg.norm(values, axis=1, keepdims=True), 1e-12)


def aligned_chroma(frames, score):
    hop = round(HOP_SECONDS * RATE)
    mono = frames.mean(axis=1)
    windows = np.lib.stride_tricks.sliding_window_view(mono, WINDOW_FRAMES)[::hop]
    centres = (np.arange(len(windows)) * hop + WINDOW_FRAMES / 2) / RATE
    freq = np.fft.rfftfreq(WINDOW_FRAMES, 1 / RATE)
    mask = (freq > CHROMA_FREQUENCIES[0]) & (freq < CHROMA_FREQUENCIES[1])
    classes = (np.round(12 * np.log2(freq[mask] / 440)).astype(int) + 9) % 12
    weights = np.eye(12)[classes]
    measured = np.abs(np.fft.rfft(windows * np.hanning(WINDOW_FRAMES)))[:, mask] @ weights
    expected = np.zeros_like(measured)
    beats = centres * score["bpm"] / 60
    for n in score["notes"]:
        if n["instrument"] not in check.PITCHED_PARTS or n["instrument"] == "timpani":
            continue
        active = (beats >= n["beat"]) & (beats < check.end(n))
        expected[active, n["pitch"] % 12] += n["velocity"] / 127
    observed, written = centred_unit(measured), centred_unit(expected)
    lag_correlations = {}
    for shift in range(-LAG_STEPS, LAG_STEPS + 1):
        first, last = max(0, -shift), min(len(written), len(written) - shift)
        lag_correlations[shift] = float(np.sum(written[first:last] * observed[first + shift:last + shift], axis=1).mean())
    shift = max(lag_correlations, key=lag_correlations.get)
    valid = np.arange(max(0, -shift), min(len(written), len(written) - shift))
    window_rows = []
    for start in range(0, int(np.ceil(len(frames) / RATE)), WINDOW_SECONDS):
        indices = valid[(centres[valid] >= start) & (centres[valid] < start + WINDOW_SECONDS)]
        if len(indices):
            correlation = np.sum(written[indices] * observed[indices + shift], axis=1).mean()
            window_rows.append({"start_seconds": start, "correlation": float(correlation)})
    return {"best_offset_seconds": shift * HOP_SECONDS, "best_correlation": lag_correlations[shift],
            "zero_offset_correlation": lag_correlations[0], "windows": window_rows}


def harmony_match(frames, score):
    """Rank each authored chord span, including suspensions and split bars."""
    starts, profile = audio.chroma(frames)
    ticks = starts * score["bpm"] / 60
    chords = ((0, 3, 7), (0, 4, 7), (0, 3, 6), (0, 2, 7), (0, 5, 7))
    templates = np.zeros((len(chords) * 12, 12))
    for root in range(12):
        for i, chord in enumerate(chords):
            templates[root * len(chords) + i, (np.asarray(chord) + root) % 12] = [1, .8, .8]
    ranks, energy = [], []
    for entry in score["harmony"]:
        for chord in entry["chords"]:
            start = (entry["bar"] - 1) * 4 + chord["start"]
            stop = start + chord["end"] - chord["start"]
            window = profile[(ticks >= start) & (ticks < stop)].sum(axis=0)
            pc = chord["pitches"]
            candidate = np.zeros(12)
            candidate[pc] = [1, .8, .8]
            scores = templates @ window
            ranks.append(1 + int((scores > candidate @ window + 1e-12).sum()))
            energy.append(float(window[pc].sum() / max(window.sum(), 1e-12)))
    counts = Counter(ranks)
    return {"spans": len(ranks), "rank_1": counts[1], "rank_3_or_better": sum(counts[r] for r in range(1, 4)),
            "median_rank": float(np.median(ranks)), "mean_chord_energy_fraction": float(np.mean(energy))}


def density(score):
    counts, match = Counter(), []
    for beat in range(score["bars"] * 4):
        pcs = {n["pitch"] % 12 for n in score["notes"] if n["instrument"] in check.PITCHED_PARTS
               and min(check.end(n), beat + 1) - max(n["beat"], beat) >= HOLD_THRESHOLD_BEATS}
        counts[len(pcs)] += 1
        chord = check.chord_at(score, beat)
        match.append(len(pcs.intersection(chord["pitches"])) / len(pcs) if pcs else 1)
    return {"held_classes_per_beat": dict(sorted(counts.items())), "beats_with_five_or_more": sum(
        count for classes, count in counts.items() if classes >= 5),
        "mean_authored_chord_fit": float(np.mean(match))}


def shift_test(score):
    """Compare nominal alignment with cyclic quarter-beat shifts of each pitched lane."""
    horizon = score["bars"] * 4 * SHIFT_GRID
    rolls = {}
    for n in score["notes"]:
        name = n["instrument"]
        if name not in check.PITCHED_PARTS:
            continue
        if name not in rolls:
            rolls[name] = np.zeros((horizon, 12), dtype=bool)
        start, stop = round(n["beat"] * SHIFT_GRID), round(check.end(n) * SHIFT_GRID)
        rolls[name][start:stop, n["pitch"] % 12] = True
    total = sum(rolls.values())
    result = {}
    for name, lane in sorted(rolls.items()):
        values = {}
        rest = total - lane > 0
        for offset in np.arange(-1, 1.01, .25):
            shifted = np.roll(rest, round(offset * SHIFT_GRID), axis=0)
            shared = np.count_nonzero(lane & shifted)
            clashes = sum(np.count_nonzero(lane & np.roll(shifted, delta, axis=1)) for delta in (1, 6, 11))
            values[float(offset)] = (shared - clashes) / lane.sum()
        best = max(values, key=values.get)
        result[name] = {"zero": values[0.0], "best_offset_beats": best, "best": values[best],
                        "flag": bool(values[best] - values[0.0] > SHIFT_FLAG_IMPROVEMENT)}
    return result
