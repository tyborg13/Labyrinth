"""Compare fixed-time Iskaldra render inputs and, when present, native RGBA."""

import argparse
import json
from pathlib import Path
import shutil

from PIL import Image, ImageChops, ImageStat


SIDES = ("before", "after")
SAMPLES = {"rest": ("rest_reduced",), "idle": ("idle_0", "idle_075", "idle_150")}
SIZE = (1920, 1080)


def read(path):
    return json.loads(path.read_text())


def compare(root, headless):
    sheet = None if headless else Image.new("RGB", (2 * SIZE[0], 4 * SIZE[1]))
    report = {}
    passed = True
    for mode, labels in SAMPLES.items():
        directories = [root / side / mode for side in SIDES]
        takes = [read(directory / "look.json") for directory in directories]
        if takes[0]["fixture_sha256"] != takes[1]["fixture_sha256"]:
            raise ValueError("Fight fixture digests differ.")
        manifests = [] if headless else [read(directory / "manifest.json") for directory in directories]
        for label in labels:
            left, right = [take["samples"][label] for take in takes]
            changed_fields = [key for key in left if left[key] != right[key]]
            row = {"changed_input_fields": changed_fields}
            passed = passed and not changed_fields
            if sheet is not None:
                for column, manifest in enumerate(manifests):
                    if not manifest["ok"]:
                        raise ValueError("Native proof contract failed.")
                    source = next(Path(entry["path"]) for entry in manifest["images"]
                                  if Path(entry["path"]).name == label + ".png")
                    shutil.copyfile(source, directories[column] / (label + ".png"))
                    with Image.open(source) as screenshot:
                        sheet.paste(screenshot, (column * SIZE[0], len(report) * SIZE[1]))
                with (Image.open(directories[0] / (label + "_body.png")) as before,
                      Image.open(directories[1] / (label + "_body.png")) as after):
                    delta = ImageChops.difference(before.convert("RGBA"), after.convert("RGBA"))
                channels = delta.split()
                mask = channels[0]
                for channel in channels[1:]:
                    mask = ImageChops.lighter(mask, channel)
                box = mask.getbbox()
                row["different_pixels"] = mask.width * mask.height - mask.histogram()[0]
                row["difference_bounds"] = box
                row["max_abs_channel"] = max(high for _, high in ImageStat.Stat(delta).extrema)
                if box:
                    delta.save(root / (label + "_body_delta.png"))
                    row["cause"] = ("Changed render inputs, listed above." if changed_fields
                                    else "Renderer output differs with equal recorded inputs. Cause unverified.")
                    passed = False
            report[label] = row
            pixels = row.get("different_pixels", "native-pending")
            print(f"DRR03 look {label} changed_input_fields={changed_fields} different_rgba_pixels={pixels}")
    if sheet is not None:
        sheet.save(root / "fight_drr01_left_drr03_right.png")
    (root / "look_differences.json").write_text(json.dumps(report, indent=2) + "\n")
    return 0 if passed else 1


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("--headless", action="store_true")
    args = parser.parse_args()
    raise SystemExit(compare(args.root, args.headless))
