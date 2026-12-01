"""Reproduce the drr-27 repair recipe and stage only Vaeloryx rear paint."""
import argparse
import csv
from itertools import groupby
from pathlib import Path
import shutil

import numpy as np
from PIL import Image

from fill import FILL_PARTS, neighbours, plan_fill, round3_receipt
from outline import SEAM_PARTS, VISIBLE_CAP, SeamOwners, plan_outlines
from rear import PRODUCTION, REST, UNIT, density, update_density
from seam import BASE, TARGET, director_rest_edits, load_stack, make_paints, retained_stack, rest_stack, rgba
from source import HERE, read, relative, sha, write

REPAIR = HERE / "drr27_repairs.json"


def build_stack():
    old, original = load_stack(BASE)
    layout, before = retained_stack(old, original)
    target_layers = {name: image.copy() for name, image in before.items()}
    director_rest_edits(layout, target_layers)
    return old, original, layout, before, target_layers


def apply_repairs(layout, paints, pixels, target, recipe):
    owners = SeamOwners(layout, paints, pixels, target)
    waves = {}
    for edit in recipe["fills"]:
        name, x, y = point = edit["part"], edit["x"], edit["y"]
        dst = owners.rgba(point)
        if name not in FILL_PARTS or owners.eligibility(point) != "hidden" or dst[3] != 0:
            raise ValueError(f"Invalid hidden growth texel {point}")
        step = edit["step"]
        sx, sy = next((u, v) for u, v in neighbours(x, y)
                      if owners.opaque((name, u, v)) and waves.get((name, u, v), 0) < step)
        if [sx, sy] != edit["donor"]:
            raise ValueError(f"Growth recipe skips the first opaque donor at {point}")
        dst[:] = owners.rgba((name, sx, sy))
        waves[point] = step

    outlines = [(edit["part"], edit["x"], edit["y"]) for edit in recipe["outlines"]]
    eligibility = [owners.eligibility(point) for point in outlines]
    if eligibility.count("visible") > VISIBLE_CAP or set(eligibility) - {"hidden", "visible"}:
        raise ValueError("Outline recipe changes protected rest pixels")
    owners.apply(outlines)
    return pixels


def stage(old, layout, pixels):
    rest = Image.fromarray(rest_stack(layout, pixels)[0])
    if rest.getbbox() != Image.open(BASE / "rear/rest.png").getbbox():
        raise ValueError("Director rest target changed drawn bounds")
    for part in layout["parts"]:
        path = UNIT / part["file"]
        name = part["name"]
        if not np.array_equal(rgba(path), pixels[name]):
            if name not in SEAM_PARTS:
                raise ValueError("Unexpected part ownership: " + name)
            Image.fromarray(pixels[name]).save(path)
        source = density.SOURCES / relative(path)
        if source.read_bytes() != path.read_bytes():
            if name not in SEAM_PARTS:
                raise ValueError("Protected density source differs: " + name)
            shutil.copyfile(path, source)
    rest.save(REST)
    production = read(PRODUCTION)
    production["rest_source_sha256"] = sha(REST)
    write(PRODUCTION, production)
    update_density(old, production, rest)


def write_diagnostics(out, visible, unresolved):
    with (out / "drr27_seam_candidates.csv").open("w", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["part", "rest_x", "rest_y", "old_rgba", "touches_target_outline", "frames"])
        for row in visible:
            groups = groupby(row["frames"], key=lambda frame: tuple(frame[:2]))
            runs = [f"{clip}/{side}:" + "|".join(str(f) for _, _, f in frames) for (clip, side), frames in groups]
            writer.writerow([row["part"], row["x"], row["y"], "#" + bytes(row["old"]).hex().upper(),
                             str(row["eligible"]).lower(), "; ".join(runs)])
    with (out / "drr27_fill_blockers.csv").open("w", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["clip", "reflection", "frame", "screen_x", "screen_y", "part",
                         "rest_x", "rest_y", "reason", "outside_max"])
        for row in unresolved:
            for candidate in row["candidates"]:
                writer.writerow([*row["position"], candidate["part"], *(candidate["rest"] or ["", ""]),
                                 candidate["reason"], candidate["outside_max"]])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--plan", type=Path, help="Write a candidate recipe and diagnostics to this directory")
    args = parser.parse_args()
    old, original, layout, before, pixels = build_stack()
    target = rgba(TARGET)
    paints = make_paints(old, original)
    if args.plan:
        args.plan.mkdir(parents=True, exist_ok=True)
        live, poses = (round3_receipt(name) for name in ("live", "poses"))
        inputs = (layout, paints, before, pixels, live, poses, target)
        fills, pending = plan_fill(*inputs)
        outlines, suggestions = plan_outlines(*inputs)
        write_diagnostics(args.plan, suggestions, pending)
        write(args.plan / REPAIR.name, {"fills": fills, "outlines": outlines})
    else:
        stage(old, layout, apply_repairs(layout, paints, pixels, target, read(REPAIR)))


if __name__ == "__main__":
    main()
