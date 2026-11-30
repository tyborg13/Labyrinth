"""Read live pose receipts and count screen rows containing paint under the caption."""
import argparse
from collections import defaultdict
from functools import lru_cache
import json
import math
from pathlib import Path

import numpy as np

from adoption import ROOT, read, write
from cpu_proof import paints_for
import cpu_render as raster
from drr05.footprint import matrix

CANVAS = 512
OFFSET = 128
ALPHA_THRESHOLD = 0.1
CONTACT_TIE_PHASE = 0.55


class CaptionRaster:
    def __init__(self):
        self.paints = {face: paints_for(ROOT, face)[1] for face in ("front", "rear")}
        raster.CELL = (CANVAS, CANVAS)
        raster.FLOOR = np.array([OFFSET, OFFSET])

    @lru_cache(maxsize=768)
    def alpha(self, face, transforms):
        bones = {name: matrix(values) for name, values in transforms}
        image, _ = raster.compose(self.paints[face], bones, np.zeros(2), 1.0)
        mask = np.array(image.getchannel("A")) >= math.ceil(ALPHA_THRESHOLD * 255)
        return np.nonzero(mask), mask

    def overlap(self, sample):
        (ys, xs), opaque = self.alpha(
            sample["facing"], tuple((name, tuple(values)) for name, values in sorted(sample["bones"].items())))
        draw_x, draw_y, draw_w, draw_h = sample["draw"]
        if sample["mirrored"]:
            # The rear-facing viewport transform reflects around x=255.5.
            xs = 2 * OFFSET + 255 - 1 - xs
        x, y, w, h = sample["caption"]
        x0 = max(x, draw_x + xs.min() * draw_w / CANVAS)
        x1 = min(x + w, draw_x + (xs.max() + 1) * draw_w / CANVAS)
        y0 = max(y, draw_y + ys.min() * draw_h / CANVAS)
        y1 = min(y + h, draw_y + (ys.max() + 1) * draw_h / CANVAS)
        if x0 >= x1 or y0 >= y1:
            return 0
        # Nearest-neighbour view texture sampling at each screen pixel centre.
        screen_x = np.arange(math.ceil(x0 - 0.5), math.ceil(x1 - 0.5)) + 0.5
        screen_y = np.arange(math.ceil(y0 - 0.5), math.ceil(y1 - 0.5)) + 0.5
        px = np.floor((screen_x - draw_x) * CANVAS / draw_w).astype(int)
        py = np.floor((screen_y - draw_y) * CANVAS / draw_h).astype(int)
        if sample["mirrored"]:
            px = 2 * OFFSET + 255 - 1 - px
        return int(np.count_nonzero(opaque[np.ix_(py, px)].any(axis=1)))


def groups(path):
    if path.suffix == ".jsonl":
        return [json.loads(line) for line in path.read_text().splitlines()]
    return read(path)


def measure(rows):
    rasterizer = CaptionRaster()
    results = defaultdict(lambda: dict(frames=0, overlapping=0, max_overlap=0))
    best_rank = None
    witness = {}
    for row in rows:
        encounter, tile, intent, clip = row["encounter"], tuple(row["tile"]), row["intent"], row["clip"]
        result = results[(encounter, tile, intent, clip)]
        for index, sample in enumerate(row["frames"]):
            if tuple(sample["source_origin"]) != tile:
                raise ValueError(f"{intent} played {clip} from {sample['source_origin']}, expected {tile}")
            overlap = rasterizer.overlap(sample)
            result["frames"] += 1
            result["overlapping"] += int(overlap > 0)
            result["max_overlap"] = max(result["max_overlap"], overlap)
            rank = (overlap, -abs(sample["phase"] - CONTACT_TIE_PHASE))
            if best_rank is None or rank > best_rank:
                best_rank = rank
                witness = {key: sample[key] for key in ("phase", "facing", "mirrored", "text", "draw", "caption")}
                witness.update(intent_id=row["intent_id"], clip=clip, index=index, overlap=overlap)
    if not witness:
        raise ValueError("Empty production caption trace")
    for (encounter, tile, intent, clip), result in results.items():
        print(f"DRR24 CAPTION encounter={encounter} tile=({tile[0]},{tile[1]}) intent={intent} clip={clip} "
              f"frames={result['frames']} overlapping_frames={result['overlapping']} max_drawn_overlap={result['max_overlap']}")
    return witness


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("trace", type=Path)
    parser.add_argument("--pick", type=Path)
    args = parser.parse_args()
    witness = measure(groups(args.trace))
    if args.pick:
        write(args.pick, witness)


if __name__ == "__main__":
    main()
