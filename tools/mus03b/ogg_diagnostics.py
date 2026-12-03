"""Compare the initial and final 250 ms of Vorbis and lossless audition PCM."""
import numpy as np

from tools.mus03a.verify_audio import AUDIO

WINDOW_SECONDS = .25


def compare_window(ogg, flac):
    ogg, flac = ogg.mean(axis=1), flac.mean(axis=1)
    correlation = np.correlate(ogg, flac, "full")
    lag = int(correlation.argmax()) - len(flac) + 1
    delta = ogg - flac
    freqs = np.fft.rfftfreq(len(flac), 1 / AUDIO.RATE)
    window = np.hanning(len(flac))
    spectra = [np.abs(np.fft.rfft(samples * window)) ** 2 for samples in (flac, ogg, delta)]
    edges = AUDIO._band_edges()  # Same spectral bands as the join gate.
    bands = []
    for low, high in zip(edges, edges[1:]):
        mask = (freqs >= low) & (freqs < high)
        source_db, encoded_db, residual_db = [10 * np.log10(max(p[mask].sum(), 1e-12)) for p in spectra]
        bands.append({"low_hz": float(low), "high_hz": float(high), "flac_db": float(source_db),
                      "ogg_db": float(encoded_db), "residual_db": float(residual_db),
                      "ogg_minus_flac_power_db": float(encoded_db - source_db)})
    return {"offset_frames": lag, "residual_relative_db": AUDIO.db(np.linalg.norm(delta) / np.linalg.norm(flac)),
            "bands": bands}


def measure(folder, score):
    slug = score["slug"]
    flac, ogg = (AUDIO.decode(folder / f"{slug}.{ext}") for ext in ("flac", "ogg"))
    span = round(WINDOW_SECONDS * AUDIO.RATE)
    starts = [(s["first_bar"] - 1) * 240 / score["bpm"] for s in score["sections"][1:]]
    seam = AUDIO.seam_profile(ogg, starts)
    return {"window_frames": span, "flac_frames": len(flac), "ogg_frames": len(ogg),
            "ogg_spectral_distance_db": seam["seam_band_distance_db"], "ogg_spectral_limit_db": seam["band_limit_db"],
            "head": compare_window(ogg[:span], flac[:span]), "tail": compare_window(ogg[-span:], flac[-span:])}


def summary(results):
    return (f"Ogg vs FLAC 250 ms | frames {results['ogg_frames']}/{results['flac_frames']}, "
            f"offset head/tail {results['head']['offset_frames']}/{results['tail']['offset_frames']} frames, "
            f"relative residual head/tail {results['head']['residual_relative_db']:.2f}/"
            f"{results['tail']['residual_relative_db']:.2f} dB, "
            f"spectral distance {results['ogg_spectral_distance_db']:.2f}/{results['ogg_spectral_limit_db']:.2f} dB")
