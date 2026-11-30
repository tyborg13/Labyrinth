"""Summarize the matched 60 Hz Movie Maker motion captures."""
import argparse
import json
from pathlib import Path
from statistics import mean, median

SIDES = ("base1", "reference1", "branch1", "base2", "reference2", "branch2")
SLOW_FRAME_USEC = 33_000
MOVIE_FPS = 60
CONTRACT = Path(__file__).with_name("motion_contract.json")


def validate_take(take, dry):
    contract = json.loads(CONTRACT.read_text())
    required = sorted(image["pattern"] for image in contract["required_images"])
    frames = {name: case["frames"] for name, case in take["cases"].items()}
    if take["dry"] != dry or frames != contract["motion_frames"] or sorted(take["captures"]) != required:
        raise ValueError(f"expected motion cases and frame counts from the contract and capture filenames {required}")
    return required


def check_dry(out):
    take = json.loads((out / "base1" / "times.json").read_text())
    required = validate_take(take, dry=True)
    print(f"FEL43 FIRST_TAKE_DRY cases={len(take['cases'])} capture_paths={len(required)} "
          f"files={','.join(required)} pixel_readback=deferred PASS")


def summarize(out):
    runs = {side: json.loads((out / side / "times.json").read_text()) for side in SIDES}
    cases = runs["base1"]["cases"]
    for side, run in runs.items():
        validate_take(run, dry=False)
        for name, case in cases.items():
            take = run["cases"][name]
            if (take["fixture"] != case["fixture"] or take["frames"] != case["frames"]
                    or len(take["frame_usec"]) != take["frames"] or min(take["frame_usec"]) <= 0):
                raise ValueError(f"{side} has incomplete timings for {name}")
    print("| Motion | Frames | " + " | ".join(SIDES) + " |")
    print("| --- | ---: | " + " | ".join("---:" for _ in SIDES) + " |")
    for name, case in cases.items():
        values = [runs[side]["cases"][name]["frame_usec"] for side in SIDES]
        cells = [f"{median(times) / 1000:.2f} ms median, {mean(times) / 1000:.2f} ms mean, "
                 f"{100 * sum(t > SLOW_FRAME_USEC for t in times) / len(times):.1f}% over 33 ms"
                 for times in values]
        print(f"| {name} | {case['frames']} | " + " | ".join(cells) + " |")
    print()
    for side, run in runs.items():
        times = [t for case in run["cases"].values() for t in case["frame_usec"]]
        speed = 100 * len(times) / MOVIE_FPS / (sum(times) / 1_000_000)
        print(f"- {side} sampled recording speed {speed:.1f}%")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("--check-dry", action="store_true")
    args = parser.parse_args()
    if args.check_dry:
        check_dry(args.archive)
    else:
        summarize(args.archive)
