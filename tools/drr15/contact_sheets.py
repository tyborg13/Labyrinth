"""Assemble the four requested witnesses at the renderer's native scale times three."""
from pathlib import Path
import sys

from PIL import Image

from adopt import ROOT, read, write

sys.path.insert(0, str(ROOT / "tools/drr13"))
from finalize import bend, combine

CONTACT = {"idle": 0.5, "walk": 0.34, "claw": 0.55, "breath": 0.55, "charge": 0.55,
           "call": 0.55, "roar": 0.27, "hit": 0.15, "death": 0.65}
CROP_PADDING = 8
CROP_SCALE = 3


def main(render):
    manifest = read(render / "render_manifest.json")
    if manifest["errors"]:
        raise ValueError("Editable render failed")
    output = render / "rear-contact-sheets"
    output.mkdir(exist_ok=True)
    index = {}
    for clip in manifest["clips"]:
        if clip["facing"] != "rear":
            continue
        poses = clip["poses"]
        action = clip["clip"]
        targets = {"preparation": poses[0], "contact": min(poses, key=lambda row: abs(row["phase"] - CONTACT[action])),
                   "recovery": poses[-1], "deepest": max(poses, key=bend)}
        cells = [Image.open(render / clip["folder"] / f"pose_{row['frame']:04d}.png").convert("RGBA")
                 for row in targets.values()]
        boxes = [cell.getbbox() for cell in cells]
        bounds = tuple(min(box[i] for box in boxes) - CROP_PADDING if i < 2
                       else max(box[i] for box in boxes) + CROP_PADDING for i in range(4))
        size = ((bounds[2] - bounds[0]) * CROP_SCALE, (bounds[3] - bounds[1]) * CROP_SCALE)
        combine([cell.crop(bounds).resize(size, Image.Resampling.NEAREST) for cell in cells], 4).save(output / f"{action}_3x.png")
        index[action] = {label: {"frame": row["frame"], "phase": row["phase"]} for label, row in targets.items()}
    write(output / "index.json", index)
    print(f"DRR15 REAR CONTACT SHEETS clips={len(index)} path={output}")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
