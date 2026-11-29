"""Dry-run native processing with RGB test patterns and the shipped card sound."""

import json
import wave
from pathlib import Path
from tempfile import TemporaryDirectory

from PIL import Image

from native_capture import SIZE, analyze_fixture, raw_path
from native_report import is_still, still_intervals


def check(capture_root):
    assert is_still(2073) and not is_still(2074)
    samples = [{"ms": 0}, {"ms": 149, "changed_pixels": 0}, {"ms": 150, "changed_pixels": 2073}]
    assert list(still_intervals(samples)) == [(0, 150)]
    samples[-1]["changed_pixels"] = 2074
    assert list(still_intervals(samples)) == []
    with TemporaryDirectory(prefix="dry-run.", dir=capture_root) as name:
        folder = Path(name) / "02-synthetic"
        rgb = folder / "rgb"
        rgb.mkdir(parents=True)
        base = Image.new("RGB", SIZE)
        changed = base.copy()
        changed.paste((255, 0, 0), (0, 0, 1920, 2))
        for index, image in enumerate([base, base, changed, changed, base]):
            raw_path(rgb, index).write_bytes(image.tobytes())
        stamps = [1_000_000, 1_150_000, 1_170_000, 2_000_000, 2_080_000]
        frames = [dict(index=index, usec=at, readback_ms=1) for index, at in enumerate(stamps)]
        clips = [
            {"first": 0, "last": 2, "end_usec": 1_200_000, "audio": "audio-00.wav", "audio_origin_usec": stamps[0]},
            {"first": 3, "last": 4, "end_usec": 2_100_000, "audio": "audio-01.wav", "audio_origin_usec": stamps[3]},
        ]
        actions = [
            {"id": "1", "first_frame": 0, "last_frame": 2, "feedback_frame": 2, "contact_frame": 2, "confirm_usec": stamps[0], "flags": []},
            {"id": "2", "first_frame": 3, "last_frame": 4, "feedback_frame": 4, "contact_frame": 4, "confirm_usec": stamps[3], "flags": []},
        ]
        card_sound = Path(__file__).resolve().parents[2] / "assets/audio/sfx/card_play_take.wav"
        with wave.open(str(card_sound), "rb") as source:
            params = source.getparams()
            samples = source.readframes(source.getnframes())
        for clip in clips:
            with wave.open(str(folder / clip["audio"]), "wb") as audio:
                audio.setparams(params)
                audio.writeframes(samples)
        fixture = {"fixture": folder.name, "frames": frames, "clips": clips, "actions": actions}
        document = {"mode": "native", "cel_look": "all", "ui_scale": 1.0, "fixtures": [fixture]}
        (folder / "timeline.json").write_text(json.dumps(document))
        analyze_fixture(folder)
        metrics = json.loads((folder / "metrics.json").read_text())
        first, second = metrics["actions"]
        assert first["flags"] == ["still run"] and first["still_runs"][0]["duration_ms"] == 150
        assert second["flags"] == [] and second["reel_ms"] == 200
        assert (folder / "still-runs.txt").read_text().count("FEL19 STILL") == 1
        assert (folder / metrics["capture"]["video"]).is_file()
    print("FEL19 CAPTURE DRY RUN PASS threshold=0.1% min_still_ms=150 video=1920x1080 audio=present")
