"""Build matched CPU rest and motion witnesses on the director's floor colour."""
import numpy as np
from PIL import Image, ImageDraw, ImageOps

from proof import CELL, FLOOR, PANEL_TEXT
from rear import HIP, SOLE
from seam import LIMIT, frame_rows
from seam_frames import pixels_of
from source import HERE

BACKGROUND = "#5C544A"
MARKER = "#FF00FF"
LABEL_HEIGHT = 22
REST_ZOOM = 4
CLIP_ZOOM = 8
CROP_PAD = 4
WITNESS_PAD = 8
CROP_COLUMNS = 8
ROUND2_CLIPS = {"idle", "walk_2", "pull", "roar", "dive"}
REQUIRED = {
    ("roar", "l", 31), ("gale", "l", 19), ("idle", "l", 80), ("walk_2", "l", 10),
    ("walk_1", "l", 4), ("walk_2", "l", 3), ("walk_1", "r", 3),
}


def save_rows(rows, path, versions):
    width = max(image.width * zoom for _, zoom, images in rows for image in images)
    heights = [max(image.height for image in images) * zoom + LABEL_HEIGHT for _, zoom, images in rows]
    output = Image.new("RGB", (width * len(versions), sum(heights)), BACKGROUND)
    pen = ImageDraw.Draw(output)
    y = 0
    for (label, zoom, images), height in zip(rows, heights):
        for index, (image, version) in enumerate(zip(images, versions)):
            x = index * width
            pixels = image.resize((image.width * zoom, image.height * zoom), Image.Resampling.NEAREST)
            output.paste(pixels, (x, y + LABEL_HEIGHT), pixels)
            pen.text((x + 5, y + 4), f"{label}   {version}", fill=PANEL_TEXT)
        y += height
    output.save(path)


def rest_sheet(baseline, final, target, live, changed):
    rows = []
    for side in "lr":
        images = [Image.fromarray(image) for image in (baseline, final, target)]
        left, top, right, bottom = LIMIT
        if side == "r":
            images = [ImageOps.mirror(image) for image in images]
            left, right = baseline.shape[1] - 1 - right, baseline.shape[1] - 1 - left
        size = round(live["fight"][f"rear_{side}"]["placement"]["rect"][2])
        rows.append((f"Rest {side}, fight size", 1, [im.resize((size, size), Image.Resampling.NEAREST) for im in images]))
        crops = [im.crop((left, top, right+1, bottom+1)) for im in images]
        for x, y in changed:
            display_x = x if side == "l" else baseline.shape[1] - 1 - x
            crops[1].putpixel((display_x-left, y-top), (255, 0, 255, 255))
        label = f"Rest {side}, 4x" + (", changed outline texels in magenta" if changed else "")
        rows.append((label, REST_ZOOM, crops))
    save_rows(rows, HERE / "sheet_rest.png", ("fcc7d025d", "drr-27", "target"))


def witness_frames(layout, live, poses):
    delta = np.asarray(layout["joints"][SOLE]["position"]) - layout["joints"][HIP]["position"]
    keys = REQUIRED.copy()
    for clip in ROUND2_CLIPS:
        for side in "lr":
            _, rows = frame_rows(live, poses, clip, side)
            best = max(range(len(rows)), key=lambda i: np.linalg.norm(
                np.asarray(rows[i][SOLE][4:]) - rows[i][HIP][4:] - delta))
            keys.add((clip, side, best + 1))
    return keys


def clip_rows(key, frame, layout, live, poses, *, added_floor):
    clip, side, index = key
    label = f"{clip} {side} {index}"
    scale, _ = frame_rows(live, poses, clip, side)
    anchor = layout["floor_anchor"]
    corners = (np.array([[LIMIT[0], LIMIT[1]], [LIMIT[2]+1, LIMIT[3]+1]]) - anchor) * scale + FLOOR
    low, high = corners.min(axis=0), corners.max(axis=0)
    if added_floor:
        positions = np.asarray(added_floor)
        low = np.minimum(low, positions.min(axis=0))
        high = np.maximum(high, positions.max(axis=0) + 1)
        label += f" +{len(added_floor)} floor"
    crop = (*np.maximum(np.floor(low).astype(int)-CROP_PAD, 0),
            *np.minimum(np.ceil(high).astype(int)+CROP_PAD, CELL))
    images = [Image.fromarray(pixels_of(image)) for image in (frame.base, frame.final)]
    return [(label + " fight size", 1, images),
            (label + " 8x", CLIP_ZOOM, [image.crop(crop) for image in images])]


def witness_crop(key, frame, points):
    label = f"{key[0]} {key[1]} {key[2]} ({len(points)} px)"
    x, y = zip(*points)
    crop = (min(x)-WITNESS_PAD, min(y)-WITNESS_PAD,
            max(x)+WITNESS_PAD+1, max(y)+WITNESS_PAD+1)
    image = Image.fromarray(pixels_of(frame.final)).crop(crop)
    for px, py in points:
        ImageDraw.Draw(image).point((px-crop[0], py-crop[1]), fill=MARKER)
    return label, image.resize((image.width*CLIP_ZOOM, image.height*CLIP_ZOOM), Image.Resampling.NEAREST)


def save_crops(rows, path):
    if not rows:
        path.unlink(missing_ok=True)
        return
    columns = min(len(rows), CROP_COLUMNS)
    width = max(image.width for _, image in rows)
    height = max(image.height for _, image in rows) + LABEL_HEIGHT
    sheet = Image.new("RGB", (columns * width, ((len(rows)+columns-1)//columns) * height), BACKGROUND)
    pen = ImageDraw.Draw(sheet)
    for i, (label, image) in enumerate(rows):
        x, y = i % columns * width, i // columns * height
        sheet.paste(image, (x, y+LABEL_HEIGHT), image)
        pen.text((x+3, y+3), label, fill=PANEL_TEXT)
    sheet.save(path)
