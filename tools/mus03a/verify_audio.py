"""Decoded-artifact measurements and independent synth comparisons."""
import json
import subprocess

import numpy as np

from tools.mus03a import arrangement as a, director, parity, render
from tools.retro_music import pilot_engine as synth

AUDIO = synth.audio
LOOP_RATIO_CEILING = 1.5  # existing approved-family verification threshold
LEVEL_WINDOW = .1  # seconds
LUFS_TOLERANCE = .1  # FFmpeg ebur128 reports tenths of a LU
# Same-note comparisons use the brief's 104 BPM and exercise the entire horn range.
HORN_PROBE_BEATS = 2
HORN_NOTE_FIRST, HORN_NOTE_LAST = synth.NEW_PATCHES["muted_horn"]["pitch_range"]


def estimate_key(profile, written):
    key = AUDIO.estimate_key(profile)
    return key["key"] == written, f"Audio key estimate | {key['key']} (r={key['correlation']:.3f}); written {written}"


def measure_loop(path, score, *, key_check=estimate_key, require_spectrum=False):
    stream = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-select_streams", "a:0",
        "-show_entries", "stream=sample_rate,channels", "-of", "json", str(path),
    ]))["streams"][0]
    frames = AUDIO.decode(path)
    levels = AUDIO.ebur128(path)
    boundaries = [(s["first_bar"] - 1) * 240 / score["bpm"] for s in score["sections"][1:]]
    seam = AUDIO.seam_profile(frames, boundaries, rms_window=LEVEL_WINDOW)
    adjacent = np.percentile(np.abs(np.diff(frames, axis=0)), 99.9, axis=0)
    step = float(np.max(np.abs(frames[0] - frames[-1]) / np.maximum(adjacent, 1 / 32768)))
    yield (int(stream["sample_rate"]) == synth.RATE and stream["channels"] == 2
           and len(frames) == synth.frames_of(score),
           f"{path.suffix} period and format | {len(frames)} frames, {len(frames) / synth.RATE:.6f} s, "
           f"{stream['sample_rate']} Hz, {stream['channels']} ch")
    yield (abs(levels["integrated_lufs"] - render.TARGET_LUFS) <= LUFS_TOLERANCE + 1e-9
           and levels["sample_peak_dbfs"] <= render.PEAK_CEILING_DBFS,
           f"{path.suffix} mastering | {levels['integrated_lufs']:.1f} LUFS, "
           f"{levels['sample_peak_dbfs']:.1f} dBFS, {levels['true_peak_dbtp']:.2f} dBTP")
    yield (step <= LOOP_RATIO_CEILING and seam["seam_rms_step_db"] <= seam["rms_limit_db"]
           and (not require_spectrum or seam["seam_band_distance_db"] <= seam["band_limit_db"]),
           f"{path.suffix} seam | sample step {step:.3f}/{LOOP_RATIO_CEILING:.3f}, "
           f"level {seam['seam_rms_step_db']:.2f}/{seam['rms_limit_db']:.2f} dB, "
           f"spectrum {seam['seam_band_distance_db']:.2f} dB (internal reference {seam['band_limit_db']:.2f} dB)")
    if path.suffix != ".flac":
        return
    _, chroma = AUDIO.chroma(frames)
    profile = chroma.sum(axis=0)
    yield key_check(profile, score["key"])
    fractions = profile / profile.sum() * 100
    yield None, "Audio chroma power (%) | " + " ".join(
        f"{label}={value:.2f}" for label, value in zip(AUDIO.PITCH_CLASSES, fractions))
    harmony = director.harmony_match(frames, score)
    yield None, (f"Audio chord ranking | {harmony['rank_1']}/{harmony['spans']} first, "
                 f"{harmony['rank_3_or_better']}/{harmony['spans']} top 3, median {harmony['median_rank']:.1f}, "
                 f"{100 * harmony['mean_chord_energy_fraction']:.1f}% chord energy")
    chroma = director.aligned_chroma(frames, score)
    yield None, (f"Director chroma | best {chroma['best_correlation']:.3f} at "
                 f"{chroma['best_offset_seconds']:+.2f} s, zero lag {chroma['zero_offset_correlation']:.3f}")
    for row in chroma["windows"]:
        yield row["correlation"] >= director.CHROMA_MIN, (
            f"Director chroma {row['start_seconds']:03d}–"
            f"{min(row['start_seconds'] + director.WINDOW_SECONDS, len(frames) / synth.RATE):05.1f} s | "
            f"{row['correlation']:.3f} / {director.CHROMA_MIN:.2f}")
    sections = {f"{s['first_bar']}-{s['last_bar']}": s["name"] for s in score["sections"]}
    section_lufs = AUDIO.section_loudness(path, {
        **score, "sections": [f"{span} {name}" for span, name in sections.items()],
    })
    levels = {sections[row["bars"]]: row["integrated_lufs"] for row in section_lufs}
    yield levels["Bridge"] == min(levels.values()), f"Bridge quietest | {levels}"


def legacy_centroids():
    strings = synth.thorns.strings
    samples, waves = synth.engine.load_bank()
    for label, score in (
        ("Thorns v02", synth.thorns.arrange()),
        ("Ashen Pursuit v03", strings.arrange("01_ashen_pursuit_v03")),
    ):
        results = {}
        for part in sorted({n["instrument"] for n in score["notes"]}):
            patch = score["patches"][part]
            stem = (strings.string_stem(score, part) if "voice" in patch
                    else synth.engine.make_stem(score, part, samples, waves))
            wet = synth.v01.circular_dark_echo(stem, patch["wet"], 60 / score["bpm"])
            results[part] = render.spectrum_centroid(wet)
        yield label, results


def legacy_brightness():
    for label, results in legacy_centroids():
        rounded = {part: round(value, 1) for part, value in results.items()}
        yield f"{label} stem centroids Hz | {rounded}"


def horn_band():
    comparison = []
    for pitch in range(HORN_NOTE_FIRST, HORN_NOTE_LAST + 1):
        measured = {}
        for part in ("reed", "viola", "muted_horn"):
            score = a.score("probe", "Probe", 104, "E minor", (("Probe", 1),))
            a.add(score, part, 1, 0, HORN_PROBE_BEATS, pitch, a.VELOCITY["mf"], "tune")
            stem = synth.make_stem(score, part)
            measured[part] = render.spectrum_centroid(stem)
        lo, hi = sorted([measured["reed"], measured["viola"]])
        comparison.append({"pitch": pitch, "centroids": measured, "within_band": lo <= measured["muted_horn"] <= hi})
    return comparison


def audition_period(path, expected_frames):
    data = parity.pcm(path, "f32le")
    return len(data) // 8, len(data) // 8 == expected_frames


def percussion_character():
    probe = {"instrument": "field_snare", "pitch": a.SNARE_MIDI_PITCH,
             "duration": .25, "velocity": a.VELOCITY["mf"], "beat": 0}
    patch = synth.NEW_PATCHES["field_snare"]
    clean = synth.field_snare(probe, 104, patch) * (probe["velocity"] / 88) ** 1.35
    kit = synth.v01.synth({**probe, "instrument": "drums"}, 104, None, None)[:len(clean)]
    quiet_note = {**probe, "velocity": a.VELOCITY["pp"]}
    quiet = synth.field_snare(quiet_note, 104, patch) * (quiet_note["velocity"] / 88) ** 1.35
    clean_rms, kit_rms, quiet_rms = [float(np.sqrt(np.mean(samples ** 2))) for samples in (clean, kit, quiet)]
    yield (quiet_rms < clean_rms < kit_rms,
           f"Field snare equal-velocity RMS | ghost {quiet_rms:.4f}, field mf {clean_rms:.4f}, kit mf {kit_rms:.4f}")

    timp_patch = synth.NEW_PATCHES["timpani"]
    note = {**probe, "instrument": "timpani", "pitch": a.PITCH("A2")}
    signal = synth.timpani(note, 104, timp_patch)
    signal_fft = np.abs(np.fft.rfft(signal * np.hanning(len(signal))))
    frequencies = np.fft.rfftfreq(len(signal), 1 / synth.RATE)
    ratios = []
    for ratio in (1, 1.5, 1.98, 2.44):
        fundamental = synth.hz(note["pitch"])
        target = fundamental * ratio
        bins = np.flatnonzero(np.abs(frequencies - target) <= 2)
        peak = bins[np.argmax(signal_fft[bins])]
        ratios.append(round(float(frequencies[peak] / fundamental), 3))
    yield (len(signal) == round(1.2 * synth.RATE) and np.array_equal(signal, synth.timpani(note, 104, timp_patch)),
           f"Timpani deterministic | {len(signal) / synth.RATE:.3f} s | modal peak ratios {ratios}")
