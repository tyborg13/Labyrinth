"""Rasterize production rear poses and check the edited leg at fight size."""
import argparse
from collections import Counter
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw

from recut import LEG, PARTS, PAW, PRODUCTION, RECIPE
from source import ROOT, read

sys.path.insert(0, str(ROOT / "tools/drr17/round1"))
import cpu_proof as raster

FIGHT_CELL = (360, 320)
FLOOR = np.array([180, 230])
CROP_SCALE = 4
CROP_PAD = 8
SHEET_COLUMNS = 3
SOURCE_CANVAS_SIZE = 255
# Tips and heel sample opaque paint on the original, unreflected rear.
TOE_TIPS = np.array([[73.5, 201.5], [81.5, 205.5], [77.5, 209.5]])
HEEL = np.array([57.5, 207.5])
KNEE = "lower_hind_far"
HIP = "upper_hind_far"
BODY = ("torso", "tail")
TAIL = ("tail", "tail_tip", "socket_tail", "socket_tail_tip")


def projected(points, transform, bind):
    basis, origin = transform
    return (points - bind) @ basis + origin


def angle(matrix):
    return float(np.arctan2(matrix[0, 1], matrix[0, 0]))


def layers_for(paints, bones, anchor, scale):
    return {name: paint.layer(bones, anchor, scale)[0] for name, paint in paints.items()}


def mask(points):
    image = np.zeros(FIGHT_CELL[::-1], dtype=bool)
    if len(points):
        x, y = points.T
        if np.any(x < 1) or np.any(y < 1) or np.any(x >= FIGHT_CELL[0] - 1) or np.any(y >= FIGHT_CELL[1] - 1):
            raise ValueError("Proof cell clips the leg or its neighbour")
        image[y, x] = True
    return image


def stitch(layers, bones, bind, paints):
    leg, paw, root, ankle = (layers[name] for name in PARTS)
    torso = np.concatenate([layers[name] for name in BODY])
    joints = (
        ("hip", raster.touches(np.concatenate([leg, root]), torso) and raster.touches(leg, root)),
        ("ankle", raster.touches(np.concatenate([leg, ankle]), paw) and raster.touches(ankle, leg)),
    )
    failures = [name for name, joined in joints if not joined]
    # Visible hind leg and paw may overlap only where the authored ankle
    # socket covers their join. Outside that cap, each has exclusive paint.
    if np.any(mask(leg) & mask(paw) & ~mask(ankle)):
        failures.append("doubled paint outside ankle cap")
    for name in (LEG, "socket_hind_far"):
        _, inverted = paints[name].posed.project(bones, bind)
        if inverted:
            failures.append("fold:" + name)
    return failures


def crop(shot, paw):
    box = [*np.maximum(paw.min(axis=0) - CROP_PAD, 0),
           *np.minimum(paw.max(axis=0) + CROP_PAD + 1, FIGHT_CELL)]
    patch = shot.crop(tuple(box))
    return patch.resize((patch.width * CROP_SCALE, patch.height * CROP_SCALE), Image.Resampling.NEAREST)


def audit(samples, scale, out, walk_witness):
    raster.CELL = FIGHT_CELL
    raster.FLOOR = FLOOR
    layout = read(PRODUCTION)
    anchor = np.array(layout["floor_anchor"])
    bind = {name: np.asarray(row["position"]) for name, row in layout["joints"].items()}
    meshes = {row["replaces_part"]: row for row in layout["joint_meshes"]}
    paints = {part["name"]: raster.Raster(part, meshes.get(part["name"]), layout["joints"])
              for part in sorted(layout["parts"], key=lambda row: row["z_index"])}
    scoped = {name: paints[name] for name in (*PARTS, *BODY)}
    paw_paint = paints[PAW]
    markers = np.floor(np.vstack([TOE_TIPS, HEEL]) - paw_paint.offset).astype(int)
    if not np.all(paw_paint.pixels[markers[:, 1], markers[:, 0], 3] == 255):
        raise ValueError("Toe or heel witness is outside opaque paw paint")
    rest = {name: raster.geometry.matrix(raw) for name, raw in samples["rest"][0].items()}
    tail = mask(np.concatenate(list(layers_for({name: paints[name] for name in TAIL}, rest, anchor, scale).values())))
    overlap = int(np.count_nonzero(tail & mask(paw_paint.layer(rest, anchor, scale)[0])))
    contact = Image.new("RGB", (FIGHT_CELL[0] * SHEET_COLUMNS,
                                FIGHT_CELL[1] * ((len(samples) + SHEET_COLUMNS - 1) // SHEET_COLUMNS)), "#211c17")
    pen = ImageDraw.Draw(contact)
    peaks = out / "crops"
    peaks.mkdir(parents=True, exist_ok=True)
    passed = True
    for index, (clip, rows) in enumerate(samples.items()):
        toes_right = seams = 0
        failures = Counter()
        peak = (0.0, 0)
        for frame, row in enumerate(rows):
            bones = {name: raster.geometry.matrix(raw) for name, raw in row.items()}
            colors = layers_for(scoped, bones, anchor, scale)
            failure = stitch(colors, bones, bind, paints)
            seams += bool(failure)
            failures.update(failure)
            toes = projected(TOE_TIPS, bones[PAW], bind[PAW])
            heel = projected(HEEL, bones[PAW], bind[PAW])
            toes_right += bool(np.all(toes[:, 0] > heel[0]))
            rotation = abs(angle(bones[KNEE][0] @ np.linalg.inv(bones[HIP][0])))
            if rotation > peak[0]:
                peak = rotation, frame
        ok = toes_right == len(rows) and seams == 0 and overlap == 0
        passed &= ok
        print(f"DRR22 FOOT clip={clip} frames={len(rows)} toes_right={toes_right}/{len(rows)} "
              f"seams={seams} claw_tail_overlap_rest={overlap} {'PASS' if ok else 'FAIL'}", flush=True)
        if failures:
            print(f"DRR22 FOOT DIAGNOSTIC clip={clip} failures={dict(failures)}", flush=True)
        rotation, peak_frame = peak
        bones = {name: raster.geometry.matrix(raw) for name, raw in rows[peak_frame].items()}
        shot, layers = raster.compose(list(paints.values()), bones, anchor, scale)
        where = ((index % SHEET_COLUMNS) * FIGHT_CELL[0], (index // SHEET_COLUMNS) * FIGHT_CELL[1])
        contact.paste(shot, where, shot)
        pen.text((where[0] + 8, where[1] + 8), f"{clip}  {peak_frame + 1}/{len(rows)}", fill="#ece2d1")
        crop(shot, np.concatenate([layers[LEG], layers[PAW]])).save(peaks / f"{clip}.png")
        print(f"DRR22 FOOT ROTATION clip={clip} peak_rad={rotation:.6f} frame={peak_frame + 1} "
              f"crop={peaks / (clip + '.png')}", flush=True)
    contact.save(out / "rear_fight_contact.png")
    print(f"DRR22 FOOT SHEET path={out / 'rear_fight_contact.png'} screen_px_per_art_px={scale:.6f}")
    if walk_witness is not None:
        passed &= walk_visibility(walk_witness, paints, layout, bind, anchor, scale)
    return passed


def walk_visibility(directory, paints, layout, bind, anchor, scale):
    ordered = {part["name"]: part["z_index"] for part in layout["parts"]}
    foreground = {name: paint for name, paint in paints.items() if ordered[name] > ordered[PAW]}
    passed = True
    for view in ("rear_l", "rear_r"):
        samples = read(directory / f"task-{view}.json")["rear_walk_foot"]
        counts = []
        for sample in samples:
            bones = {name: raster.geometry.matrix(raw) for name, raw in sample["bones"].items()}
            layers = layers_for(foreground, bones, anchor, scale)
            covered = mask(np.concatenate(list(layers.values())))
            toes = projected(TOE_TIPS, bones[PAW], bind[PAW])
            x, y = np.floor((toes - anchor) * scale + FLOOR).astype(int).T
            counts.append(int(np.count_nonzero(~covered[y, x])))
        ok = len(counts) == 8 and all(counts)
        passed &= ok
        print(f"DRR22 FOOT STRIP view={view} frames={len(counts)} visible_toe_markers={','.join(map(str, counts))} "
              f"{'PASS' if ok else 'FAIL'}")
    return passed


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("poses", type=Path)
    parser.add_argument("fight", type=Path, help="DRR-22 live geometry receipt")
    parser.add_argument("--output", type=Path, default=RECIPE.parent)
    parser.add_argument("--walk-witness", type=Path, help="Directory of paired native or dry-run walk receipts")
    args = parser.parse_args()
    config = read(ROOT / "experiments/cutouts/vaeloryx/v04/cutout.json")["clips"]
    poses = read(args.poses)["rear"]
    expected = {"rest": 1, **{clip: max(row["frames"], int(np.ceil(row["duration"] * 60))) + 1
                             for clip, row in config.items()}}
    expected["walk"] *= 3
    if {clip: len(rows) for clip, rows in poses.items()} != expected:
        raise ValueError("Incomplete rear pose samples")
    scale = read(args.fight)["fight"]["rear_l"]["placement"]["rect"][2] / SOURCE_CANVAS_SIZE
    order = ("rest", *config)
    raise SystemExit(0 if audit({clip: poses[clip] for clip in order}, scale, args.output, args.walk_witness) else 1)


if __name__ == "__main__":
    main()
