"""Verify native capture coverage, bind the rebaked rear and assemble comparison sheets."""
import argparse
import math
from pathlib import Path
import shutil

from PIL import Image

from adoption import ROOT, digest, read, rgba, write
from art_identity_gate import pixel_digest
from recut import LAYOUT, REAR, REGISTERED, review, update_pins, update_presentation

SIZE = (1920, 1080)
RESTS = ("front_l", "front_r", "rear_l", "rear_r")
WALK = tuple(f"walk_{frame:02d}" for frame in range(8))
CAPTURES = {"vyraketh": RESTS + ("maw_contact",) + WALK, "tharokh": ("front_l",),
            "top": ("top_rest", "top_caption")}
MID_STRIKE_PHASE_TOLERANCE = 0.03
WALK_POSITION_TOLERANCE = 0.04
STRIP_SCALE = 0.25
PHOTOMETRY_REGION = [700, 290, 650, 280]
TOP_REGION = [700, 150, 650, 280]


def contracts(directory):
    for dragon, images in CAPTURES.items():
        write(directory / "contracts" / f"{dragon}.json", dict(
            min_images=len(images), expected_sizes=["1920x1080"],
            required_images=[dict(pattern=f"{key}.png", width=SIZE[0], height=SIZE[1], regions=[
                dict(rect=TOP_REGION if dragon == "top" else PHOTOMETRY_REGION, min_luma_range=12, min_luma_stdev=2)])
                for key in images]))


def install_native(directory):
    receipt = read(directory / "rests.json")
    matches = [Path(row["path"]) for row in receipt["images"] if Path(row["path"]).name == "rear_native_rest.png"]
    if not receipt["ok"] or len(matches) != 1:
        raise ValueError("Expected one validated native rear rest")
    image = rgba(matches[0])
    if image.size != (255, 255) or image.getchannel("A").tobytes() != rgba(REGISTERED).getchannel("A").tobytes():
        raise ValueError("Native rear rest alpha differs from the registered cut")
    before = digest(REAR)
    shutil.copyfile(matches[0], REAR)
    layout = read(LAYOUT)
    layout["rest_source_sha256"] = digest(REAR)
    write(LAYOUT, layout)
    update_pins(layout, update_presentation(layout, image))
    print(f"DRR24 PINS rear_native_rest {before} -> {digest(REAR)}")


def bind_native():
    review(native=True)


def take(directory, side, dragon):
    data = read(directory / side / "take.json")
    if tuple(data["size"]) != SIZE or data["ui_scale"] != 1.0 or data["reduced_motion"]:
        raise ValueError(f"Wrong capture configuration: {side}")
    if set(data["captures"]) != set(CAPTURES[dragon]):
        raise ValueError(f"Missing or unexpected capture receipt: {side}")
    return data


def gather(directory, side, dragon):
    result = {}
    validation = read(directory / side / "manifest.json")
    if not validation["ok"]:
        raise ValueError(f"Visual proof validation failed: {side}")
    for name in CAPTURES[dragon]:
        candidates = [Path(image["path"]) for image in validation["images"]
                      if Path(image["path"]).name == f"{name}.png"]
        if len(candidates) != 1:
            raise ValueError(f"Expected precisely one picture for {side}/{name}")
        image = rgba(candidates[0])
        if image.size != SIZE:
            raise ValueError(f"Wrong size for {side}/{name}: {image.size}")
        dest = directory / side / (name + ".png")
        shutil.copyfile(candidates[0], dest)
        result[name] = dest
        print(f"DRR24 IMAGE {side}/{dest.name} sha256={digest(dest)} pixels={pixel_digest(image)}")
    return result


def assemble(directory, sides):
    base, branch = sides["base"], sides["branch"]
    for facing in ("front", "rear"):
        sheet = Image.new("RGB", (2 * SIZE[0], 2 * SIZE[1]))
        for row, reflection in enumerate(("l", "r")):
            for column, images in enumerate((base, branch)):
                with Image.open(images[f"{facing}_{reflection}"]) as frame:
                    sheet.paste(frame, (column * SIZE[0], row * SIZE[1]))
        sheet.save(directory / f"{facing}_base_left_branch_right.png")
    tile = tuple(round(side * STRIP_SCALE) for side in SIZE)
    strip = Image.new("RGB", (len(WALK) * tile[0], 2 * tile[1]))
    for row, images in enumerate((base, branch)):
        for column, name in enumerate(WALK):
            with Image.open(images[name]) as frame:
                strip.paste(frame.resize(tile, Image.Resampling.LANCZOS), (column * tile[0], row * tile[1]))
    strip.save(directory / "rear_walk_base_top_branch_bottom.png")


def validate(directory, native):
    roster = {"base": "vyraketh", "branch": "vyraketh", "release": "tharokh", "top": "top"}
    base, branch = [take(directory, side, "vyraketh") for side in ("base", "branch")]
    take(directory, "release", "tharokh")
    top = take(directory, "top", "top")
    witness = read(directory / "caption-pick.json")
    shot = top["captures"]["top_caption"]
    if shot["caption"] != witness["text"] or not math.isclose(shot["phase"], witness["phase"], abs_tol=0.00001):
        raise ValueError("Top caption did not match the selected production pose")
    if base["fixture"] != branch["fixture"] or top["fixture"] != branch["fixture"]:
        raise ValueError("Vyraketh captures need one matched fixture")
    for name, older in base["captures"].items():
        newer = branch["captures"][name]
        if any(older[key] != newer[key] for key in ("state", "facing", "mirrored")):
            raise ValueError(f"Different combat state or view for matched capture {name}")
        tolerance = WALK_POSITION_TOLERANCE if name in WALK else MID_STRIKE_PHASE_TOLERANCE
        if not math.isclose(older["phase"], newer["phase"], abs_tol=tolerance):
            raise ValueError(f"Capture phases are not matched for {name}")
    if native:
        assemble(directory, {side: gather(directory, side, dragon) for side, dragon in roster.items()})
    print(f"DRR24 NATIVE CONTRACT mode={'native' if native else 'headless'} images=29 matched=13 PASS")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("step", choices=("contracts", "headless", "native", "install-rest", "bind-rest"))
    parser.add_argument("directory", type=Path)
    args = parser.parse_args()
    if args.step == "contracts":
        contracts(args.directory)
    elif args.step == "install-rest":
        install_native(args.directory)
    elif args.step == "bind-rest":
        bind_native()
    else:
        validate(args.directory, args.step == "native")


if __name__ == "__main__":
    main()
