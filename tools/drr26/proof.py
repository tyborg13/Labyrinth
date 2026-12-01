"""Compare rear frame pixels and generate before/after CPU proof sheets."""
import math

import numpy as np
from PIL import Image

from rear import FRONT, REST, UNIT
from source import read

CELL = (360, 300)
FLOOR = np.array([180, 218])
SIZE_TOLERANCE = 1.0
DRIFT_TOLERANCE = 0.001
PANEL_BACKGROUND = "#211c17"
PANEL_TEXT = "#ece2d1"
CLIPS = ("idle", "turn", "walk_1", "walk_2", "dive", "gale", "pull", "guard", "roar", "hit", "death")


def transforms(row):
    return {bone: (np.asarray(values[:4]).reshape(2, 2), np.asarray(values[4:]))
            for bone, values in row.items()}


def enclosed_clear(after, cleared):
    """Count newly cleared pixels in pockets disconnected from the exterior."""
    return len(enclosed_positions(after, cleared))


def enclosed_positions(after, cleared):
    if not cleared.any():
        return []
    bounds = after.getbbox()
    # Limit flood fill to the silhouette and a guaranteed background border.
    x0, y0, x1, y1 = bounds
    roi = np.s_[y0 - 1:y1 + 1, x0 - 1:x1 + 1]
    target = cleared[roi]
    if not target.any():
        return []
    alpha = np.asarray(after if after.mode == "L" else after.getchannel("A"))[roi]
    opaque = np.pad(alpha != 0, ((0, 0), (1, 1)), constant_values=True)
    reachable = np.zeros(alpha.shape, dtype=bool)
    runs = [np.flatnonzero(line[1:] != line[:-1]).reshape(-1, 2) for line in opaque]
    pending = [(0, 0)]
    while pending:
        y, index = pending.pop()
        start, stop = runs[y][index]
        if reachable[y, start]:
            continue
        reachable[y, start:stop] = True
        for other in (y - 1, y + 1):
            if 0 <= other < len(runs):
                for i, (a, b) in enumerate(runs[other]):
                    if a < stop and b > start and not reachable[other, a]:
                        pending.append((other, i))
    ys, xs = np.nonzero(target & ~reachable)
    return list(zip(xs + x0 - 1, ys + y0 - 1))


def size_and_walk(old, live, baseline_root, prefix="DRR26R2"):
    for view, take in live["fight"].items():
        facing, reflection = view.split("_")
        path = FRONT if facing == "front" else REST
        layout = UNIT / (facing + ".json")
        old_layout = old if facing == "rear" else read(baseline_root / layout.name)
        before = Image.open(baseline_root / path.relative_to(UNIT)).convert("RGBA")
        new_layout = read(layout)
        after = Image.open(path).convert("RGBA")
        rect = np.asarray(take["placement"]["rect"])
        draw = np.asarray(take["placement"]["draw"])
        if before.size != after.size or old_layout["canvas_size"] != new_layout["canvas_size"]:
            raise ValueError("The logical draw or padded canvas changed size")
        old_anchor = np.asarray(old_layout["floor_anchor"])
        new_anchor = np.asarray(new_layout["floor_anchor"])
        if reflection == "r":
            old_anchor[0] = before.width - old_anchor[0]
            new_anchor[0] = after.width - new_anchor[0]
        scale = rect[2:] / after.size
        soles_shift = math.dist(old_anchor * scale, new_anchor * scale)
        # The board projects both logical and padded rectangles from the same
        # preserved scale and source anchor. Apply the anchor delta to the old projection.
        offset = (new_anchor - old_anchor) * scale
        old_rect, old_draw = rect.copy(), draw.copy()
        old_rect[:2] += offset
        old_draw[:2] += offset
        old_height = (before.getbbox()[3] - before.getbbox()[1]) * scale[1]
        new_height = take["art"][3]
        if max(abs(old_height - new_height), soles_shift, max(abs(old_rect - rect)),
               max(abs(old_draw - draw))) > SIZE_TOLERANCE:
            raise ValueError(f"Draw, height or sole registration changed for {view}")
        if not take["shadow"]["rebuilt"] or take["shadow"]["fingerprint"] != take["shadow"]["file_sha256"]:
            raise ValueError(f"The production cache did not supply the texture shadow for {view}")
        print(f"{prefix} SIZE facing={facing} reflection={reflection} drawn_h old={old_height:.3f} "
              f"new={new_height:.3f} soles_shift={soles_shift:.6f} PASS")
    for name, walk in live["walk"].items():
        _, reflection, tiles = name.split("_")
        if walk["whole_segments"] != int(tiles) or len(walk["stance_samples"]) != 3 or walk["drift"] > DRIFT_TOLERANCE:
            raise ValueError("Walk drift, painted stance samples or segments differ: " + name)
        print(f"{prefix} WALK reflection={reflection} tiles={tiles} max_planted_drift={walk['drift']:.6f} PASS")
