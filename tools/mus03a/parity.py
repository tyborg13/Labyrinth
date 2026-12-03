"""Compare rebuilt Ogg PCM, with sample-exact lossless fallback."""
import argparse
import hashlib
from pathlib import Path
import subprocess

import numpy as np

from tools.mus03a.render import FFMPEG, OUTPUT_ROOT

ROOT = Path(__file__).resolve().parents[2]
PACKAGES = (
    ("Thorns v02", "rebuilt_thorns/01_thorns_in_the_dark_v02", "thorns_in_the_dark_v02.ogg",
     "thorns_string_revision/versions/v02/01_thorns_in_the_dark_v02"),
    ("Tharokh v01", "rebuilt_tharokh/02_tharokh_the_worldspine", "dragon_themes/tharokh_theme_v01.ogg",
     "dragon_themes_and_stingers/versions/v01/02_tharokh_the_worldspine"),
)


def pcm(path, fmt):
    return subprocess.check_output([*FFMPEG, "-xerror", "-i", str(path), "-map", "0:a:0",
                                    "-f", fmt, "-threads", "2", "-"])


def compare(out, legacy=None):
    for name, rebuild, approved, audition in PACKAGES:
        reference = ROOT / "assets/audio/music" / approved
        actual = pcm(out / rebuild / "preview.ogg", "f32le")
        expected = pcm(reference, "f32le")
        if actual == expected:
            yield True, (f"{name} | decoded Ogg f32le PCM identical | {len(actual) // 8} stereo frames | "
                         f"SHA-256 {hashlib.sha256(actual).hexdigest()}")
            continue
        if legacy is None:
            yield False, f"{name} | Ogg PCM differs; supply --legacy-root for lossless comparison"
            continue
        actual = np.frombuffer(pcm(out / rebuild / "preview.flac", "s32le"), dtype="<i4").astype(np.int64)
        expected = np.frombuffer(pcm(legacy / audition / "preview.flac", "s32le"), dtype="<i4").astype(np.int64)
        if actual.shape != expected.shape:
            yield False, f"{name} | FLAC frame counts differ ({len(actual) // 2} vs {len(expected) // 2})"
            continue
        delta = np.abs(actual - expected)
        yield not np.any(delta), (f"{name} | FLAC s32le PCM diff | {len(delta) // 2} stereo frames | "
                                   f"{np.count_nonzero(delta)} changed samples | max delta {np.max(delta)}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=OUTPUT_ROOT)
    parser.add_argument("--legacy-root", type=Path)
    args = parser.parse_args()
    results = list(compare(args.out, args.legacy_root))
    for ok, line in results:
        print(f"{'PASS' if ok else 'FAIL'} {line}", flush=True)
    return 0 if all(ok for ok, _ in results) else 1


if __name__ == "__main__":
    raise SystemExit(main())
