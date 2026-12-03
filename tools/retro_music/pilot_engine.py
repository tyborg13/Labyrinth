"""Sample-free extension of the approved Thorns/dragon renderer."""
from pathlib import Path
import sys

import numpy as np

HERE = Path(__file__).resolve().parent
DRAGON_SCRIPTS = HERE / "dragon_themes_and_stingers/scripts"
sys.path.insert(0, str(DRAGON_SCRIPTS))
from dragon_scores import DRUM_GATES, THORNS_PATCHES, cello_patch, thorns, v01  # noqa: E402,F401
import dragon_audio as audio  # noqa: E402
from tools.retro_music.dragon_themes_and_stingers.scripts.build import tremolo_envelope  # noqa: E402

sys.path.insert(0, str(DRAGON_SCRIPTS / "v02"))
from instruments_dragons_v02 import band_noise, hz, onset, seed  # noqa: E402

RATE = v01.RATE
engine = thorns.engine
bowed = thorns.strings.bowed_strings

# Absolute pre-master targets from the approved Tharokh v01 render report.
THORNS_LUFS = {
    "bowed_veil": -37.71, "drums": -34.69, "hollow_bass": -26.53,
    "thread_pluck": -38.92, "viola": -33.84, "violin_1": -29.34, "violin_2": -32.34,
}
CALIBRATION_LANES = {
    "reed": "violin_1", "muted_horn": "viola", "timpani": "drums",
    "field_snare": "drums", "lantern_mallet": "thread_pluck", "cello": "violin_1",
    "drums": "drums",
}
NEW_PATCHES = {
    "muted_horn": {**v01.PATCHES["reed"], "program": 60, "attack_seconds": .040,
                   "release_seconds": .16, "vibrato_delay": .300, "vibrato_hz": 4.5,
                   "vibrato_cents": 5, "pitch_range": [41, 77]},
    "timpani": {**v01.PATCHES["drums"], "program": 47, "decay_seconds": 1.2,
                "pitch_range": [38, 57]},
    "field_snare": {**v01.PATCHES["drums"], "program": 0, "band_hz": [1500, 6000],
                    "body_hz": 200, "midi_percussion": True},
}
PATCHES = {
    **{n: THORNS_PATCHES[n] for n in ("hollow_bass", "thread_pluck", "violin_1", "viola")},
    "reed": v01.PATCHES["reed"],
    "lantern_mallet": v01.PATCHES["lantern_mallet"],
    "cello": cello_patch(),
    "drums": {**v01.PATCHES["drums"], "midi_percussion": True},
    # The historic veil uses the viola sample. Keep its seat and its 250 ms /
    # 600 ms envelope, using the family's procedural viola excitation.
    "bowed_veil": {**THORNS_PATCHES["viola"], **v01.PATCHES["bowed_veil"],
                   "attack_seconds": .25, "release_seconds": .6},
    **NEW_PATCHES,
}
PROCEDURAL_OSCILLATORS = {"hollow_bass", "thread_pluck", "reed", "lantern_mallet", "drums"}


def muted_horn(note, bpm, patch):
    hold = note["duration"] * 60 / bpm
    release = patch["release_seconds"]
    t = np.arange(round((hold + release) * RATE)) / RATE
    frequency = hz(note["pitch"])
    strength = note["velocity"] / 127
    if note["duration"] > 1:
        bloom = np.clip((t - patch["vibrato_delay"]) / patch["vibrato_delay"], 0, 1)
        vibrato = bloom * patch["vibrato_cents"] * np.sin(2 * np.pi * patch["vibrato_hz"] * t)
        phase = 2 * np.pi * np.cumsum(frequency * 2 ** (vibrato / 1200)) / RATE
    else:
        phase = 2 * np.pi * frequency * t
    # Sum band-limited saw and pulse spectra. The cutoff follows the played
    # fundamental so a high horn stays in the same spectral family as a low one.
    signal = np.zeros_like(t)
    cutoff = frequency * (2 + strength)
    for partial in range(1, int(RATE / (2 * frequency))):
        lowpass = 1 / np.sqrt(1 + (partial * frequency / cutoff) ** 8)
        saw_pulse = (1 + (partial % 2)) / (2 * partial)
        signal += saw_pulse * lowpass * np.sin(partial * phase)
    return signal * v01.envelope(t, hold, patch["attack_seconds"], release)


def timpani(note, bpm, patch):
    decay = patch["decay_seconds"]
    t = np.arange(round(decay * RATE)) / RATE
    pitch_drop_time = .040  # same pitch settling time as the dragon kettle drum
    phase = 2 * np.pi * hz(note["pitch"]) * (
        t + .01 * pitch_drop_time * -np.expm1(-t / pitch_drop_time))
    signal = np.zeros_like(t)
    for ratio, amplitude, relative_decay in ((1, 1, 1), (1.5, .45, 1.3 / 2.4),
                                              (1.98, .3, .9 / 2.4), (2.44, .18, .6 / 2.4)):
        signal += amplitude * np.sin(ratio * phase) * np.exp(-t / (decay * relative_decay / 4))
    rng = np.random.default_rng(seed("timpani", note["pitch"], note["beat"], note["velocity"]))
    mallet = np.convolve(rng.normal(size=len(t)), np.ones(12) / 12, mode="same")
    tail = np.cos(np.clip((t - decay / 2) / (decay / 2), 0, 1) * np.pi / 2) ** 2
    return (signal + .35 * mallet * np.exp(-t / .007)) * onset(t) * tail


def field_snare(note, bpm, patch):
    t = np.arange(round(.25 * RATE)) / RATE
    rng = np.random.default_rng(seed("field_snare", note["beat"], note["velocity"]))
    noise = band_noise(rng, len(t), *patch["band_hz"])
    # Reuse the kit snare's envelope with a lighter noise component.
    body = .18 * np.sin(2 * np.pi * patch["body_hz"] * t) * np.exp(-30 * t)
    tail = np.cos(np.clip(t / .25, 0, 1) * np.pi / 2) ** 2
    kit_noise_rms = .38 / np.sqrt(3 * 7)  # uniform noise averaged over seven samples
    return (.5 * kit_noise_rms * noise * np.exp(-26 * t) + body) * onset(t, .002) * tail


NEW_SYNTHS = {"muted_horn": muted_horn, "timpani": timpani, "field_snare": field_snare}


def frames_of(score):
    return round(score["bars"] * 240 * RATE / score["bpm"])


def make_stem(score, part, place=v01.circular_add):
    if part not in PATCHES:
        raise ValueError(f"Unsupported pilot part {part}")
    patch = score["patches"][part]
    if part in ("violin_1", "viola", "cello"):
        return thorns.strings.string_stem(score, part)
    stem = np.zeros((frames_of(score), 2))
    for note in score["notes"]:
        if note["instrument"] != part:
            continue
        if part in NEW_SYNTHS:
            low, high = patch.get("pitch_range", [0, 127])
            if not low <= note["pitch"] <= high:
                raise ValueError(f"{part} pitch outside its authored range: {note['pitch']}")
            signal = NEW_SYNTHS[part](note, score["bpm"], patch)
            signal *= patch["gain"] * (note["velocity"] / 88) ** 1.35
        elif part in PROCEDURAL_OSCILLATORS:
            signal = v01.synth(note, score["bpm"], None, None) * patch["gain"]
        else:
            # Pad notes can overlap polyphonically; each gets its own bow.
            signal = bowed.phrase([note], score["bpm"], patch)
            if "tremolo_division" in patch:
                marked = {**note, "articulation": "tremolo"}
                signal *= tremolo_envelope([marked], score["bpm"], patch, len(signal))
        start = round(note["beat"] * 60 / score["bpm"] * RATE)
        place(stem, signal, start, patch["pan"])
    if patch.get("lowpass_hz"):
        stem = engine.circular_lowpass(stem, patch["lowpass_hz"])
    return stem
