"""Keep registered seam paint on the existing animated part canvases."""
from collections import deque
from typing import NamedTuple

import numpy as np
from PIL import Image, ImageDraw

from guide import stroke
from measure import CASE, gate

SEAM_BAND_RAW_PX = 16
REST_ISLAND_ALPHA = 16
SHEET_SCALE = 4
SHEET_GREY = (128, 128, 128)
SHEET_LABEL_HEIGHT = 16
SHEET_GAP = 8


class SeamMasks(NamedTuple):
    band: np.ndarray
    tail_edit: np.ndarray
    occlusion: np.ndarray


def edit_mask(registration, region, points, tail_mask, box):
    """Expand the raw composite, then sample the band on the paint grid."""
    band = gate.morphology(region.old_paint, SEAM_BAND_RAW_PX, dilate=True)
    tail = (np.asarray(tail_mask) > 0) & ~region.protected
    mask = Image.fromarray((tail | band).astype(np.uint8) * 255)
    bounds = mask.getbbox()
    box = [min(box[0], bounds[0]), min(box[1], bounds[1]), max(box[2], bounds[2]), max(box[3], bounds[3])]
    registered_band = registration.registered_mask(Image.fromarray(band.astype(np.uint8) * 255))
    registered_tail = registration.registered_mask(tail_mask)
    occlusion = registration.registered_mask(stroke(points, registration.raw.size))
    return mask, box, SeamMasks(*(np.asarray(image) > 0 for image in (registered_band, registered_tail, occlusion)))


def components(mask):
    """Yield 8-connected components as coordinate arrays."""
    remaining = set(zip(*np.nonzero(mask)))
    while remaining:
        seed = remaining.pop()
        points = [seed]
        queue = deque([seed])
        while queue:
            y, x = queue.popleft()
            for row in range(y - 1, y + 2):
                for col in range(x - 1, x + 2):
                    point = (row, col)
                    if point in remaining:
                        remaining.remove(point)
                        points.append(point)
                        queue.append(point)
        yield tuple(np.array(points).T)


def adjacent(mask):
    height, width = mask.shape
    padded = np.pad(mask, 1)
    result = np.zeros_like(mask)
    for y in range(3):
        for x in range(3):
            result |= padded[y:y + height, x:x + width]
    return result


def crop_slice(part, size):
    x, y = part["offset"]
    width, height = size
    return np.s_[y:y + height, x:x + width]


def claim_pixels(fresh, owners, canvases=None):
    """Use contact with existing paint, breaking ties in ownership order."""
    claims = {}
    remaining = fresh.copy()
    for name, pixels in owners.items():
        take = adjacent(pixels) & remaining
        if canvases is not None:
            take &= canvases[name]
        claims[name] = take
        remaining &= ~take
    return claims, remaining


def repaint_seams(view, layout, approved, pixels, protected, masks):
    band = masks.band
    opaque = approved[..., 3] > 0
    paint = pixels[..., 3] > 0
    owners, canvases = {}, {}
    for part in layout["parts"]:
        name = part["name"]
        if part["z_index"] < 0 or name == "tail":
            continue
        original = gate.rgba(CASE / part["file"])
        local = crop_slice(part, original.size)
        owners[name] = np.zeros_like(band)
        owners[name][local] = np.asarray(original.getchannel("A")) > 0
        canvases[name] = np.zeros_like(band)
        canvases[name][local] = True

    surviving = {name: owner & (paint | ~band) for name, owner in owners.items()}
    additions, _ = claim_pixels(band & ~opaque & paint, surviving, canvases)
    assigned = np.logical_or.reduce(list(additions.values()))
    tail = paint & ~protected & ~assigned
    # The extra band gives body parts room to close their seam. It does
    # not enlarge the tail's original edit mask into empty space.
    tail_extent = ~band | opaque | masks.tail_edit
    # A paw can cover the middle of the front tail. Only surviving paint
    # inside the authored strip can connect the two visible sections.
    bridge = protected & (paint | ~band) & masks.occlusion
    main = np.zeros_like(tail)
    if not (tail & tail_extent).any():
        raise ValueError("edit removed the entire tail")
    strands = components((tail & tail_extent) | bridge)
    main[max(strands, key=lambda component: int(tail[component].sum()))] = True
    dropped = tail & ~main
    tail &= main
    dropped_by_part, unowned = claim_pixels(dropped & band, {
        name: surviving[name] | additions[name] for name in owners})

    pixels[protected & ~band] = approved[protected & ~band]
    pixels[dropped] = 0
    touched_parts = set()
    changed = np.any(pixels != approved, axis=2)
    for name, owner in owners.items():
        edited = owner & band & changed
        added = int(additions[name].sum())
        removed = int((edited & ~paint).sum())
        drop_count = int(dropped_by_part[name].sum())
        count = int(edited.sum()) + added
        if count:
            touched_parts.add(name)
        if count or drop_count:
            print(f"DRR11 SEAM {view} {name} changed_px={count} added_px={added} "
                  f"removed_px={removed} dropped_px={drop_count}")
    if unowned.any():
        print(f"DRR11 SEAM {view} unowned changed_px=0 added_px=0 removed_px=0 dropped_px={int(unowned.sum())}")
    return tail, additions, touched_parts


def check_rest_islands(view, rest):
    alpha = np.asarray(gate.rgba(rest).getchannel("A"))
    count = max(0, sum(1 for _ in components(alpha > REST_ISLAND_ALPHA)) - 1)
    print(f"DRR11 ISLANDS {view} count={count}")
    return count


def seam_sheet(path, original_root, candidate_root, layout, band, names):
    """Show the edited area of each affected part on its unchanged local grid."""
    rows = []
    for part in layout["parts"]:
        name = part["name"]
        if name not in names:
            continue
        file = part["file"]
        before, after = (np.array(gate.rgba(root / file)) for root in (original_root, candidate_root))
        local_band = band[crop_slice(part, (before.shape[1], before.shape[0]))]
        extent = local_band & ((before[..., 3] > 0) | (after[..., 3] > 0))
        box = Image.fromarray(extent).getbbox()
        if box is None:
            continue
        pair = []
        for pixels in (before, after):
            pixels[~local_band] = 0
            crop = Image.fromarray(pixels).crop(box)
            crop = crop.resize((crop.width * SHEET_SCALE, crop.height * SHEET_SCALE), Image.Resampling.NEAREST)
            pair.append(crop)
        rows.append((name, *pair))
    column = max((before.width for _, before, _ in rows), default=0) + SHEET_GAP
    height = SHEET_LABEL_HEIGHT + sum(before.height + SHEET_LABEL_HEIGHT + SHEET_GAP for _, before, _ in rows)
    sheet = Image.new("RGBA", (2 * column + SHEET_GAP, height), SHEET_GREY)
    draw = ImageDraw.Draw(sheet)
    y = SHEET_GAP
    for name, before, after in rows:
        draw.text((SHEET_GAP, y), f"{name} before", fill="black")
        draw.text((column + SHEET_GAP, y), f"{name} after", fill="black")
        y += SHEET_LABEL_HEIGHT
        sheet.alpha_composite(before, (SHEET_GAP, y))
        sheet.alpha_composite(after, (column + SHEET_GAP, y))
        y += before.height + SHEET_GAP
    sheet.convert("RGB").save(path)
