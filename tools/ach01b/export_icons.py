#!/usr/bin/env python3
"""Build the Steam achievement icons and their offline review sheets."""
from __future__ import annotations

import hashlib
import json
import re
import sys
from dataclasses import dataclass
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from pixel_density import regrid

CATALOG = ROOT / "data/achievements.json"
SOURCE_DIR = ROOT / "steam/source_art/achievements"
OUTPUT_DIR = ROOT / "steam/assets/achievements"
REVIEW_DIR = Path("/private/tmp/labyrinth_codex/ach01b")
FRAME = SOURCE_DIR / "frame.png"
PORTRAITS = {
    "ACH_SLAY_THAROKH": "tharokh",
    "ACH_SLAY_VYRAKETH": "vyraketh",
    "ACH_SLAY_VAELORYX": "vaeloryx",
    "ACH_SLAY_ISKALDRA": "iskaldra",
    "ACH_SLAY_ZEKARION": "zekarion",
}

# Prompt and review references are metadata only. Only the approved source
# files (and the five original portraits) supply pixels to the export.
R0 = ("prompt_r0.md", "ach-01b-img", "r0")
R0_REFERENCES = {
    "ref_icon_element_fire.png": "assets/art/icons/element_fire.png",
    "ref_icon_element_ice.png": "assets/art/icons/element_ice.png",
    "ref_icon_ember.png": "assets/art/icons/ember.png",
    "ref_icon_health.png": "assets/art/icons/health.png",
    "ref_icon_skill_point.png": "assets/art/icons/skill_point.png",
    "ref_icon_time.png": "assets/art/icons/time.png",
    "ref_portrait_ashen_reaver.png": "assets/art/portraits/guardians/ashen_reaver_portrait.png",
    "ref_portrait_tharokh.png": "assets/art/portraits/tharokh.png",
}
R1 = ("prompt_r1.md", "ach-01b-img2", "r1")
BATCH_A = ("prompt_batch_a.md", "ach-01b-batch-a", "batch")
BATCH_B = ("prompt_batch_b.md", "ach-01b-batch-b", "batch")
IMAGE_JOBS = {
    **dict.fromkeys(("ACH_ESCAPE", "ACH_FEAT_OVERKILL", "ACH_DAILY"), R0),
    "ACH_ALL_DECKS": R1,
    **dict.fromkeys((
        "ACH_DEPTH_5", "ACH_DEPTH_10", "ACH_DEPTH_15", "ACH_DEPTH_20",
        "ACH_FEAT_FLAWLESS", "ACH_FEAT_UNSCATHED", "ACH_FEAT_CHAIN",
        "ACH_FEAT_SEEKER", "ACH_FEAT_BARGAINER", "ACH_FEAT_HOARD",
    ), BATCH_A),
    **dict.fromkeys((
        "ACH_FEAT_LAST_LIGHT", "ACH_FEAT_SWIFT", "ACH_FEAT_ASCETIC",
        "ACH_LEVEL_10", "ACH_MASTERY", "ACH_RECOVER", "ACH_HEIRLOOM",
        "ACH_GRAFT", "ACH_DESCENTS_10", "ACH_DESCENTS_50",
    ), BATCH_B),
}

GRID_SIZE = 128
FIELD_BOX = (10, 10, 118, 118)
EXPECTED_PORTRAIT_WINDOW = (13, 13, 116, 115)
GOLD_LINE_RED_BLUE_MIN = 128
ICON_SIZE = GRID_SIZE * 2
LOCKED_PERCENT = 55
REC_709_WEIGHTS = np.array((2126, 7152, 722), dtype=np.int32)
REC_709_DIVISOR = 10_000
GREEN = np.array((0, 255, 0), dtype=np.float32)
# The measured backdrop reaches 41 RGB distance on the source image rims.
KEY_BACKGROUND_DISTANCE = 48
KEY_FRINGE_SEED_DISTANCE = 120
KEY_FOREGROUND_DISTANCE = 155
KEY_FRINGE_RADIUS = 12

PREVIEW_SIZE = 64
SHEET_COLUMNS = 4
SHEET_GAP = 12
SHEET_LABEL_HEIGHT = 20
SHEET_BACKGROUND = (39, 39, 39)
SHEET_TEXT = (255, 255, 255)
SILHOUETTE_BACKGROUNDS = ((112, 112, 112), (16, 16, 16))
SILHOUETTE_BACKDROP_MARGIN = 4


@dataclass(frozen=True)
class Icon:
    api: str
    source: Path
    subject_size: tuple[int, int]
    plaque_clear_pixels: int
    unlocked: Image.Image
    locked: Image.Image


def repo_path(path: Path) -> str:
    return path.relative_to(ROOT).as_posix()


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def catalog_sources() -> dict[str, Path]:
    names = [row["api_name"] for row in json.loads(CATALOG.read_text(encoding="utf-8"))["achievements"]]
    if not names or len(set(names)) != len(names) or any(not re.fullmatch(r"ACH_[A-Z0-9_]+", n) for n in names):
        raise ValueError("Expected unique Steam achievement API names")

    sources = {path.stem: path for path in SOURCE_DIR.glob("*.png") if path != FRAME}
    duplicate = sources.keys() & PORTRAITS.keys()
    if duplicate:
        raise ValueError(f"Duplicate sources for portrait achievements: {sorted(duplicate)}")
    sources.update({
        api: ROOT / "assets/art/portraits" / f"{portrait}.png"
        for api, portrait in PORTRAITS.items()
    })
    missing = set(names) - sources.keys()
    extra = sources.keys() - set(names)
    if missing or extra:
        raise ValueError(f"Source/catalog mismatch: missing={sorted(missing)}, extra={sorted(extra)}")
    for path in (FRAME, *sources.values()):
        if not path.is_file():
            raise ValueError(f"Missing source: {repo_path(path)}")
    if IMAGE_JOBS.keys() != sources.keys() - PORTRAITS.keys():
        raise ValueError("Image job inventory differs from the director subject inventory")
    return {api: sources[api] for api in names}


def key_green(image: Image.Image) -> Image.Image:
    rgb = np.asarray(image.convert("RGB"), dtype=np.float32)
    distance = np.sqrt(np.square(rgb - GREEN).sum(axis=-1))
    clear = distance <= KEY_BACKGROUND_DISTANCE
    if not clear.any():
        return image.convert("RGBA")

    # Seed the fringe from screen-like colours too: mixed green can span a
    # source paint block before reaching clean green. Keep the treatment local
    # to those seeds so authored greens and teals elsewhere retain their colour.
    seeds = Image.fromarray(distance <= KEY_FRINGE_SEED_DISTANCE)
    near_screen = np.asarray(seeds.filter(ImageFilter.MaxFilter(2 * KEY_FRINGE_RADIUS + 1)))
    other_max = np.maximum(rgb[..., 0], rgb[..., 2])
    green_excess = np.maximum(rgb[..., 1] - other_max, 0)
    soft_alpha = np.clip(
        (distance - KEY_BACKGROUND_DISTANCE) / (KEY_FOREGROUND_DISTANCE - KEY_BACKGROUND_DISTANCE),
        0, 1,
    )
    fringe_alpha = np.minimum(soft_alpha, 1 - green_excess / 255)
    alpha = np.where(clear, 0, np.where(near_screen, fringe_alpha, 1))
    alpha_byte = np.rint(alpha * 255).astype(np.uint8)

    # Invert the green-screen blend on transition pixels, then remove residual
    # green dominance there before sampling colours onto the final pixel grid.
    visible_fringe = (alpha_byte > 0) & (alpha < 1)
    coverage = alpha[visible_fringe, None]
    paint = (rgb[visible_fringe] - (1 - coverage) * GREEN) / coverage
    paint[:, 1] = np.minimum(paint[:, 1], np.maximum(paint[:, 0], paint[:, 2]))
    rgb[visible_fringe] = np.clip(paint, 0, 255)
    rgb[alpha_byte == 0] = 0
    return Image.fromarray(np.dstack((np.rint(rgb).astype(np.uint8), alpha_byte)))


def trim_alpha(image: Image.Image, source: Path) -> Image.Image:
    bounds = image.getchannel("A").getbbox()
    if bounds is None:
        raise ValueError(f"Key removed every pixel in {repo_path(source)}")
    return image.crop(bounds)


def grid_image(image: Image.Image, size: tuple[int, int]) -> Image.Image:
    # Sample onto the exact destination grid first. The shared regrid at one
    # pixel per cell runs its orphan cleanup while preserving the sampled alpha.
    return regrid(image.resize(size, Image.Resampling.NEAREST), grid=1.0)


def measure_portrait_window(frame: Image.Image) -> tuple[int, int, int, int]:
    red, _, blue, _ = np.moveaxis(np.asarray(frame, dtype=np.int16), -1, 0)
    warmth = red - blue
    # Sample the middle half of each rail, away from the chipped corners.
    # The median red-blue gap separates the gold line from its dim fringe.
    middle = slice(GRID_SIZE // 4, 3 * GRID_SIZE // 4)
    profiles = (
        np.median(warmth[middle, :], axis=0),
        np.median(warmth[:, middle], axis=1),
    )
    bounds = []
    for profile in profiles:
        gold = np.flatnonzero(profile >= GOLD_LINE_RED_BLUE_MIN)
        near = gold[gold < GRID_SIZE // 2]
        far = gold[gold >= GRID_SIZE // 2]
        if not near.size or not far.size:
            raise ValueError("Could not locate opposite gold rails on the 128x128 frame")
        bounds.append((int(near[-1]) + 1, int(far[0])))
    (left, right), (top, bottom) = bounds
    window = (left, top, right, bottom)
    if window != EXPECTED_PORTRAIT_WINDOW:
        raise ValueError(f"Measured portrait window {window}; expected {EXPECTED_PORTRAIT_WINDOW}")
    return window


def read_grid_subject(path: Path, target_size: tuple[int, int], *, portrait: bool) -> Image.Image:
    with Image.open(path) as image:
        if portrait:
            if image.size != (GRID_SIZE, GRID_SIZE) or image.mode != "RGBA":
                raise ValueError(f"Expected a 128x128 RGBA portrait: {repo_path(path)}")
            return grid_image(image, target_size)
        subject = trim_alpha(key_green(image), path)
    scale = min(target_size[0] / subject.width, target_size[1] / subject.height)
    return grid_image(subject, (max(1, round(subject.width * scale)), max(1, round(subject.height * scale))))


def compose(frame: Image.Image, subject: Image.Image, box: tuple[int, int, int, int]) -> Image.Image:
    field = frame.crop(box)
    origin = ((field.width - subject.width) // 2, (field.height - subject.height) // 2)
    field.alpha_composite(subject, dest=origin)
    plaque = frame.copy()
    plaque.paste(field, box[:2])
    return plaque


def locked_icon(unlocked: Image.Image) -> Image.Image:
    pixels = np.array(unlocked)
    weighted = pixels[..., :3] @ REC_709_WEIGHTS
    darkened = np.rint(weighted * LOCKED_PERCENT / (100 * REC_709_DIVISOR)).astype(np.uint8)
    pixels[..., :3] = darkened[..., None]
    return Image.fromarray(pixels)


def count_plaque_holes(plaque: Image.Image) -> int:
    # Flood the exterior from a padded border so chipped corners are excluded.
    solid = plaque.getchannel("A").point([0] + [255] * 255)
    mask = Image.new("L", (plaque.width + 2, plaque.height + 2))
    mask.paste(solid, (1, 1))
    ImageDraw.floodfill(mask, (0, 0), 128)
    return mask.histogram()[0]


def build_icon(api: str, source: Path, frame: Image.Image, portrait_window: tuple[int, int, int, int]) -> Icon:
    portrait = api in PORTRAITS
    box = portrait_window if portrait else FIELD_BOX
    left, top, right, bottom = box
    subject = read_grid_subject(source, (right - left, bottom - top), portrait=portrait)
    plaque = compose(frame, subject, box)
    clear_count = count_plaque_holes(plaque)
    if plaque.crop(FIELD_BOX).getchannel("A").histogram()[0]:
        raise ValueError(f"{api}: unexpected transparent pixels in the plaque field")
    unlocked = plaque.resize((ICON_SIZE, ICON_SIZE), Image.Resampling.NEAREST)
    return Icon(api, source, subject.size, clear_count, unlocked, locked_icon(unlocked))


def preview(image: Image.Image) -> Image.Image:
    return image.resize((PREVIEW_SIZE, PREVIEW_SIZE), Image.Resampling.BOX)


def place(sheet: Image.Image, image: Image.Image, position: tuple[int, int]) -> None:
    sheet.paste(image, position, image.getchannel("A"))


def review_sheet(icons: list[Icon], silhouettes: bool) -> Image.Image:
    tile_size = PREVIEW_SIZE + 2 * SILHOUETTE_BACKDROP_MARGIN
    width = (4 * tile_size + 3 * SHEET_GAP if silhouettes else ICON_SIZE) + 2 * SHEET_GAP
    image_height = tile_size if silhouettes else ICON_SIZE + SHEET_GAP + PREVIEW_SIZE
    height = image_height + 2 * SHEET_GAP + SHEET_LABEL_HEIGHT
    rows = (len(icons) + SHEET_COLUMNS - 1) // SHEET_COLUMNS
    sheet = Image.new("RGB", (SHEET_COLUMNS * width, rows * height), SHEET_BACKGROUND)
    draw = ImageDraw.Draw(sheet)
    for index, icon in enumerate(icons):
        x = index % SHEET_COLUMNS * width + SHEET_GAP
        y = index // SHEET_COLUMNS * height + SHEET_GAP
        small = (preview(icon.unlocked), preview(icon.locked))
        if silhouettes:
            for group, background in enumerate(SILHOUETTE_BACKGROUNDS):
                for variant, image in enumerate(small):
                    tile = Image.new("RGB", (tile_size, tile_size), background)
                    place(tile, image, (SILHOUETTE_BACKDROP_MARGIN, SILHOUETTE_BACKDROP_MARGIN))
                    sheet.paste(tile, (x + (group * 2 + variant) * (tile_size + SHEET_GAP), y))
        else:
            place(sheet, icon.unlocked, (x, y))
            for variant, image in enumerate(small):
                place(sheet, image, (x + variant * (PREVIEW_SIZE + SHEET_GAP), y + ICON_SIZE + SHEET_GAP))
        draw.text((x, y + image_height + SHEET_GAP), icon.api, fill=SHEET_TEXT)
    return sheet


def prompt_cells(job: tuple[str, str, str]) -> str:
    prompt, image_job, refs = job
    path = repo_path(SOURCE_DIR / "prompts" / prompt)
    return f"`{path}` | `{image_job}` | {refs}"


def write_provenance(icons: list[Icon]) -> None:
    lines = [
        "# Steam achievement icon provenance",
        "",
        "Rebuild from the repository root with `python3 tools/ach01b/export_icons.py`.",
        "The 256×256 exports use the 128×128 plaque grid. Locked icons use Rec. 709 luma at 55% value.",
        "",
        "## Shared frame",
        "",
        "| Source | Source SHA-256 | Prompt | Image job | References |",
        "| --- | --- | --- | --- | --- |",
        f"| `{repo_path(FRAME)}` | `{sha256(FRAME)}` | {prompt_cells(R0)} |",
        "",
        "## Achievement sources and outputs",
        "",
        "Each API exports `<API>.png` and `<API>_locked.png` in this directory.",
        "",
        "| API | Source | Source SHA-256 | Prompt | Image job | References | Unlocked SHA-256 | Locked SHA-256 |",
        "| --- | --- | --- | --- | --- | --- | --- | --- |",
    ]
    for icon in icons:
        unlocked_hash = sha256(OUTPUT_DIR / f"{icon.api}.png")
        locked_hash = sha256(OUTPUT_DIR / f"{icon.api}_locked.png")
        provenance = "— | — | Existing portrait" if icon.api in PORTRAITS else prompt_cells(IMAGE_JOBS[icon.api])
        lines.append(
            f"| `{icon.api}` | `{repo_path(icon.source)}` | `{sha256(icon.source)}` | {provenance} | "
            f"`{unlocked_hash}` | `{locked_hash}` |"
        )
    lines.extend((
        "",
        "## Generation references",
        "",
        "- **r0** — Eight nearest-neighbour enlargements and their originals.",
        *(f"  - `{reference}` from `{original}`." for reference, original in R0_REFERENCES.items()),
        "- **r1** — `r0_escape.png` and `r0_overkill.png` are the approved Escape and Overkill sources above. "
        "The five `ref_icon_element_*.png` files are enlargements of the fire, ice, lightning, earth "
        "and air `element_*.png` originals in `assets/art/icons/`.",
        "- **batch** — The style-lock references `style_escape.png`, `style_overkill.png`, "
        "`style_daily_descent.png` and `style_every_element.png` are the corresponding approved sources "
        "above. The batch reference set also contains enlargements of `assets/art/icons/ember.png`, "
        "`assets/art/icons/health.png` and `assets/art/portraits/tharokh.png`.",
        "",
    ))
    (OUTPUT_DIR / "PROVENANCE.md").write_bytes("\n".join(lines).encode("utf-8"))


def main() -> None:
    sources = catalog_sources()
    for original in R0_REFERENCES.values():
        if not (ROOT / original).is_file():
            raise ValueError(f"Missing r0 reference original: {original}")
    expected = {f"{api}{suffix}.png" for api in sources for suffix in ("", "_locked")}
    unexpected = {path.name for path in OUTPUT_DIR.glob("*.png")} - expected
    if unexpected:
        raise ValueError(f"Unexpected existing output files: {sorted(unexpected)}")
    with Image.open(FRAME) as image:
        frame = grid_image(trim_alpha(key_green(image), FRAME), (GRID_SIZE, GRID_SIZE))
    portrait_window = measure_portrait_window(frame)
    print(f"Portrait window (left, top, right exclusive, bottom exclusive): {portrait_window}")
    icons = [build_icon(api, source, frame, portrait_window) for api, source in sources.items()]

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    for icon in icons:
        icon.unlocked.save(OUTPUT_DIR / f"{icon.api}.png")
        icon.locked.save(OUTPUT_DIR / f"{icon.api}_locked.png")
        width, height = icon.subject_size
        print(f"{icon.api} subject={width}x{height} plaque_transparent={icon.plaque_clear_pixels}")
    write_provenance(icons)
    REVIEW_DIR.mkdir(parents=True, exist_ok=True)
    for filename, silhouettes in (("review.png", False), ("silhouettes.png", True)):
        path = REVIEW_DIR / filename
        review_sheet(icons, silhouettes).save(path)
        print(f"Review sheet: {path}")
    print(f"Exported {len(icons)} unlocked and {len(icons)} locked icons")


if __name__ == "__main__":
    main()
