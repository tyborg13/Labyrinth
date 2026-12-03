"""Thread-bounded variants of the classical soundtrack audio verification helpers."""

import math
from pathlib import Path
import subprocess

import numpy as np

from classical_soundtrack_pipeline.common import PipelineError


def _strict_decode(path: Path) -> None:
    try:
        subprocess.run(
            ["ffmpeg", "-threads", "2", "-filter_threads", "2", "-v", "error", "-xerror", "-i", str(path), "-f", "null", "-"],
            check=True,
            capture_output=True,
        )
    except subprocess.CalledProcessError as exc:
        raise PipelineError(f"Strict decode failed for {path}: {exc.stderr.decode(errors='replace')}") from exc


def _decoded_metrics(path: Path, sample_rate: int) -> dict[str, object]:
    result = subprocess.run(
        ["ffmpeg", "-threads", "2", "-filter_threads", "2", "-v", "error", "-xerror", "-i", str(path), "-f", "f32le", "-acodec", "pcm_f32le", "-ac", "2", "-"],
        check=True,
        capture_output=True,
    )
    pcm = np.frombuffer(result.stdout, dtype="<f4")
    if len(pcm) < 4 or len(pcm) % 2:
        raise PipelineError(f"Decoded audio has an invalid stereo frame count: {path}")
    frames = pcm.reshape((-1, 2))
    adjacent = np.abs(np.diff(frames, axis=0))
    seam = np.abs(frames[0] - frames[-1])
    typical = np.percentile(adjacent, 99.9, axis=0)
    peak = float(np.max(np.abs(frames)))
    return {
        "decoded_frames": len(frames),
        "duration_seconds": len(frames) / sample_rate,
        "first_frame": frames[0].astype(float).tolist(),
        "last_frame": frames[-1].astype(float).tolist(),
        "first_last_sample_delta": seam.astype(float).tolist(),
        "p99_9_adjacent_sample_delta": typical.astype(float).tolist(),
        "peak_dbfs": 20.0 * math.log10(max(peak, 1e-12)),
    }


def _validate_loop_seam(metrics: dict[str, object], maximum_ratio: float, label: str) -> None:
    seam = metrics.get("first_last_sample_delta")
    typical = metrics.get("p99_9_adjacent_sample_delta")
    if not isinstance(seam, list) or not isinstance(typical, list) or len(seam) != 2 or len(typical) != 2:
        raise PipelineError(f"Invalid decoded loop metrics for {label}")
    floor = 1.0 / 32768.0
    ratios = [float(seam[index]) / max(float(typical[index]), floor) for index in range(2)]
    metrics["seam_to_p99_9_ratio"] = ratios
    if max(ratios) > maximum_ratio:
        raise PipelineError(
            f"Decoded loop seam for {label} exceeds the configured ratio {maximum_ratio}: {ratios}"
        )


def _long_silences(path: Path, threshold_seconds: float) -> list[str]:
    result = subprocess.run(
        ["ffmpeg", "-threads", "2", "-filter_threads", "2", "-hide_banner", "-i", str(path), "-af", f"silencedetect=n=-60dB:d={threshold_seconds}", "-f", "null", "-"],
        capture_output=True,
        text=True,
    )
    return [line.strip() for line in result.stderr.splitlines() if "silence_duration:" in line]
