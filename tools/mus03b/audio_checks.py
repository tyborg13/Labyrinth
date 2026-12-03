"""Key and family-brightness comparisons for the mus-03b audition."""
import numpy as np

from tools.mus03a import verify_audio
from tools.retro_music import pilot_engine as synth

AUDIO = verify_audio.AUDIO
ACCEPTED = "ACCEPTED (director)"
DORIAN_TEMPLATE = AUDIO.MINOR.copy()
# Retain the minor profile's weights, moving its flat-six emphasis to major six.
DORIAN_TEMPLATE[[8, 9]] = DORIAN_TEMPLATE[[9, 8]]


def key_check(profile, written, *, accept_fire=False):
    standard = AUDIO.estimate_key(profile)
    tonal_label = standard["key"]
    if written.endswith(" Dorian"):
        dorian_scores = [float(np.corrcoef(np.roll(DORIAN_TEMPLATE, tonic), profile)[0, 1]) for tonic in range(12)]
        tonic = int(np.argmax(dorian_scores))
        candidate = f"{AUDIO.PITCH_CLASSES[tonic]} Dorian"
        return candidate == written, (f"Audio Dorian estimate | {candidate} (r={dorian_scores[tonic]:.3f}); "
                                      f"major/minor estimate {tonal_label} (r={standard['correlation']:.3f}); written {written}")
    comparable = written.replace("-sharp", "#").replace("-flat", "b")
    if accept_fire and comparable == "G minor":
        minor = np.roll(AUDIO.MINOR, AUDIO.PITCH_CLASSES.index("G"))
        correlation = float(np.corrcoef(minor, profile)[0, 1])
        result = ACCEPTED if tonal_label == "G major" else tonal_label == comparable
        return result, (f"Audio key estimate | {tonal_label} (r={standard['correlation']:.3f}); "
                        f"written G minor (r={correlation:.3f})")
    return tonal_label == comparable, (f"Audio key estimate | {tonal_label} (r={standard['correlation']:.3f}); "
                                       f"written {written}")


def centroid_checks(stems, family):
    values = [hz for parts in family.values() for hz in parts.values()]
    family_min, family_max = min(values), max(values)
    for part, stem in sorted(stems.items()):
        hz = stem["centroid_hz"]
        lane = part if any(part in score for score in family.values()) else synth.CALIBRATION_LANES[part]
        references = [f"{label}={parts[lane]:.1f}" for label, parts in family.items() if lane in parts]
        lane_values = [parts[lane] for parts in family.values() if lane in parts]
        lane_min, lane_max = min(lane_values), max(lane_values)
        flags = []
        if not family_min <= hz <= family_max:
            flags.append(f"OUTSIDE FAMILY {family_min:.1f}–{family_max:.1f} Hz")
        if not lane_min <= hz <= lane_max:
            flags.append(f"OUTSIDE {lane} RANGE {lane_min:.1f}–{lane_max:.1f} Hz")
        yield f"Stem centroid | {part} {hz:.1f} Hz | {lane} references: {', '.join(references)}" + (
            f" | {'; '.join(flags)}" if flags else "")
