#!/usr/bin/env python3
"""Build the approved skill tree art and its provenance from the raw masters."""
from __future__ import annotations

import hashlib
from io import BytesIO
import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from perf153.resize_textures import resample
from process_biome_art import key_green

MASTERS = ROOT / "assets/_masters/skl-06"
ICON_DIR = ROOT / "assets/art/icons/skill_tree"
PLATE = ROOT / "assets/art/ui/skill_tree/plate.png"
ICON_SIZE = (128, 128)
ICON_SUBJECT = 116
PLATE_SIZE = (1024, 1024)
PLATE_RADIUS = 380.0  # Sigil view-box units.
RIM_TOLERANCE = 1.5
RASTER_MARGIN = 0.5  # Leave room for whole-pixel crop and sample rounding.
EDGE_BEARINGS = 720
EDGE_SAMPLE_STEP = 0.125
HALF_ALPHA = 128


def rim_edge(alpha: np.ndarray, center: np.ndarray, bearings: np.ndarray,
             radii: np.ndarray) -> np.ndarray:
    x, y = np.rint(center[:, None, None] + bearings[:, :, None] * radii).astype(int)
    height, width = alpha.shape
    inside = (x >= 0) & (x < width) & (y >= 0) & (y < height)
    opaque = alpha[y.clip(0, height - 1), x.clip(0, width - 1)] >= HALF_ALPHA
    return np.where(inside & opaque, radii, 0).max(axis=1)


def plate_square(keyed: Image.Image, box: tuple[int, int, int, int]) -> tuple[Image.Image, dict]:
    alpha = np.asarray(keyed)[..., 3]
    angles = np.linspace(0, 2 * np.pi, EDGE_BEARINGS, endpoint=False)
    bearings = np.stack((np.cos(angles), np.sin(angles)))
    left, top, right, bottom = box
    center = (np.array([left + right, top + bottom]) - 1) / 2
    width, height = right - left, bottom - top
    radii = np.arange(min(width, height) / 4, np.hypot(width, height) / 2, EDGE_SAMPLE_STEP)
    x, y = center[:, None] + bearings * rim_edge(alpha, center, bearings, radii)
    cx, cy, constant = np.linalg.lstsq(
        np.column_stack((2 * x, 2 * y, np.ones_like(x))), x * x + y * y, rcond=None
    )[0]
    fitted_radius = float(np.sqrt(constant + cx * cx + cy * cy))
    shortest_edge = rim_edge(alpha, np.array([cx, cy]), bearings, radii).min()
    # The painted edge varies in radius. Keep the fitted center, and cap the
    # crop diameter so the shortest bearing stays within the sigil tolerance.
    usable_radius = min(fitted_radius, shortest_edge / (1 - (RIM_TOLERANCE - RASTER_MARGIN) / PLATE_RADIUS))
    side = round(2 * usable_radius)
    left, top = round(cx + 0.5 - side / 2), round(cy + 0.5 - side / 2)
    crop_box = (left, top, left + side, top + side)
    pixels = np.array(keyed.crop(crop_box))  # Pillow pads beyond the master with transparency.
    offset = np.arange(side) + 0.5 - side / 2
    # Crop the outer overhang at the circular aperture before the uniform
    # resize. Keep the original paint and alpha at every retained source pixel.
    pixels[offset[:, None] ** 2 + offset ** 2 > (side / 2) ** 2] = 0
    return Image.fromarray(pixels), {
        "circle_fit": {"center": [round(float(cx), 3), round(float(cy), 3)], "radius": round(fitted_radius, 3)},
        "crop_box": crop_box,
        "cropped_nontransparent_pixels": int(np.count_nonzero(alpha) - np.count_nonzero(pixels[..., 3])),
    }


def build(master: Path, output: Path, icon: bool) -> tuple[tuple[int, int, int, int], dict]:
    with Image.open(master) as raw:
        keyed = key_green(raw)
    box = keyed.getchannel("A").getbbox()
    if box is None:
        raise ValueError(f"No art left after keying {master}")
    crop = {}
    if icon:
        subject = keyed.crop(box)
        fitted_size = tuple(round(length * ICON_SUBJECT / max(subject.size)) for length in subject.size)
    else:
        subject, crop = plate_square(keyed, box)
        fitted_size = PLATE_SIZE
    # The shared resampler reads and writes PNGs. Keep intermediates in memory.
    source, fitted = BytesIO(), BytesIO()
    subject.save(source, format="PNG")
    source.seek(0)
    resample(source, fitted, fitted_size)
    with Image.open(fitted) as image:
        pixels = np.array(image)
    # Lanczos can reintroduce green dominance at low alpha through negative
    # lobes. Despill those edge samples without changing their opacity.
    edge = (pixels[..., 3] > 0) & (pixels[..., 3] < 255)
    green = pixels[..., 1]
    green[edge] = np.minimum(green[edge], np.maximum(pixels[..., 0][edge], pixels[..., 2][edge]))
    image = Image.fromarray(pixels)
    output.parent.mkdir(parents=True, exist_ok=True)
    if icon:
        canvas = Image.new("RGBA", ICON_SIZE)
        offset = tuple((outer - inner) // 2 for outer, inner in zip(ICON_SIZE, fitted_size))
        canvas.paste(image, offset)
        image = canvas
    image.save(output, format="PNG")
    return box, crop


def main() -> None:
    masters = json.loads((MASTERS / "provenance.json").read_text())["files"]
    files = {}
    print("File | Trimmed source box | Shipped size | SHA-256")
    for name, approval in sorted(masters.items()):
        master = MASTERS / name
        master_sha = hashlib.sha256(master.read_bytes()).hexdigest()
        if master_sha != approval["sha256"]:
            raise ValueError(f"Master differs from the director's approval: {master}")
        icon = name.startswith("icons/")
        output = ICON_DIR / master.name if icon else PLATE
        box, crop = build(master, output, icon)
        path = output.relative_to(ROOT).as_posix()
        size = ICON_SIZE if icon else PLATE_SIZE
        sha = hashlib.sha256(output.read_bytes()).hexdigest()
        files[path] = {
            "sha256": sha, "master": master.relative_to(ROOT).as_posix(),
            "master_sha256": master_sha, "trimmed_box": box, "size": size,
            **crop,
        }
        print(f"{path} | {box} | {size[0]}x{size[1]} | {sha}")
        if crop:
            print(f"Plate crop {crop['crop_box']} removes {crop['cropped_nontransparent_pixels']} nontransparent source pixels.")
    provenance = {"script": Path(__file__).relative_to(ROOT).as_posix(), "files": files}
    (ICON_DIR / "provenance.json").write_text(json.dumps(provenance, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
