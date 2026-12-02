"""Build 10 fps trigger contact sheets from the renderer's own frame log."""

from pathlib import Path
import subprocess
import sys

CROP = "crop=1152:648:384:108"
SHEET_TILE = "scale=384:216"
FPS = 10
STRIP_FRAMES = 8
COLUMNS = 4


def build_strips(output: Path) -> None:
    frames: dict[str, list[tuple[int, int]]] = {}
    triggers: list[tuple[str, str, int]] = []
    for line in (output / "capture.log").read_text().splitlines():
        if line.startswith("SKL02_FRAME "):
            _, case, frame, millis = line.split()
            frames.setdefault(case, []).append((int(frame), int(millis)))
        elif line.startswith("SKL02_TRIGGER "):
            _, case, skill, millis = line.split()
            triggers.append((case, skill, int(millis)))
    if len(triggers) != 7:
        raise SystemExit(f"Expected 7 trigger timestamps, found {len(triggers)}")
    for case, skill, millis in triggers:
        following = (frame for frame, time in frames[case] if time >= millis)
        samples = [frame for _, frame in zip(range(STRIP_FRAMES), following)]
        if len(samples) != STRIP_FRAMES or samples != list(range(samples[0], samples[0] + STRIP_FRAMES)):
            raise SystemExit(f"Expected {STRIP_FRAMES} consecutive frames from {case}/{skill} at {millis} ms")
        rows = (len(samples) + COLUMNS - 1) // COLUMNS
        scene = output / case
        filters = f"trim=end_frame={len(samples)},{CROP},{SHEET_TILE},tile={COLUMNS}x{rows}:nb_frames={len(samples)}"
        subprocess.run(
            [
                "ffmpeg", "-hide_banner", "-loglevel", "error", "-framerate", str(FPS),
                "-start_number", str(samples[0]), "-i", str(scene / "frame_%04d.png"),
                "-vf", filters, "-frames:v", "1", str(scene / f"strip_{skill}.png"),
            ],
            check=True,
        )
        print(f"{case}/{skill} at {millis} ms, frames {samples[0]}–{samples[-1]}")


if __name__ == "__main__":
    build_strips(Path(sys.argv[1]))
