"""Replay the director's protected rear foot edit through the adoption gate."""
from copy import deepcopy
import json
from pathlib import Path
import subprocess
import sys

import numpy as np
from PIL import Image

TOOLS = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(TOOLS / "drr19"), str(TOOLS)]
from adopt import JOB, ROOT, digest, gate, read, rgba, write
from art_identity_gate import adoption_version, pixel_digest, raw_steps_image

BASE = "477b2541f"
EXPECTED = Path(__file__).parent / "director/rear_foot_processed_expected.png"
BOX = [40, 760, 331, 1015]
EDIT_SHA = "3749c3c77f0b8beb080e9b60ee05da6fe36fef5753cc254d6a1975f278aa02b3"
MASK_SHA = "d12751cc1422c5c7b0648fa1b128f290fe17ce9924eb1e7bfe7d8c5357879372"
EDIT_PIXELS = "f1895b5dda1ffe3c62acab094a531490fb7a6452a11f056563b45a0d3e6a7184"
COMPOSITE = "e15a5104d0ee9898a6f5cae1ca45f6a43199064bf2000dd78c8ad62228be91d7"
TONED = "2144982e720ffd449cfd27d1a4ca946cc29a8f5355e58e1b6bfef65f0fd6f284"
PROCESSED = "9059e5ccda6ef5eb374c29239c76cbc0246862157b9dbedcab95ed8d154c01ec"


def original(path):
    name = path.relative_to(ROOT).as_posix()
    return subprocess.check_output(["git", "show", f"{BASE}:{name}"], cwd=ROOT)


def process():
    kit_path = JOB / "kit.json"
    receipt = JOB / "source.md"
    edit, mask = (JOB / "raw_inputs" / f"drg23_foot_{name}.png" for name in ("edit", "mask"))
    if digest(edit) != EDIT_SHA or digest(mask) != MASK_SHA or pixel_digest(rgba(edit)) != EDIT_PIXELS:
        raise ValueError("Director input digest changed")
    if pixel_digest(rgba(EXPECTED)) != PROCESSED:
        raise ValueError("Director expected image digest changed")
    kit = json.loads(original(kit_path))
    tone = deepcopy(kit["raw_steps"][0])
    composite = dict(
        kind="composite_region",
        # The toned tail reaches y=1112, one row below the untoned raw
        # frame. The director's expected plate uses normal final reduction.
        parameters=dict(box=BOX, resample="LANCZOS"),
        inputs=dict(raw=tone["inputs"]["raw"],
                    edit=dict(path=edit.relative_to(JOB).as_posix(), sha256=EDIT_SHA),
                    mask=dict(path=mask.relative_to(JOB).as_posix(), sha256=MASK_SHA)),
        output_raw_pixel_sha256=COMPOSITE,
    )
    tone["inputs"]["raw"] = dict(previous_output_pixel_sha256=COMPOSITE)
    tone["output_raw_pixel_sha256"] = TONED
    mask_pixels = Image.open(mask).convert("L")
    if mask_pixels.getbbox() != tuple(BOX) or set(mask_pixels.getdata()) != {0, 255}:
        raise ValueError("Director mask box or binary alpha changed")
    first = raw_steps_image({**kit, "raw_steps": [composite]}, kit_path)
    raw = rgba(JOB / composite["inputs"]["raw"]["path"])
    outside = np.asarray(mask_pixels) == 0
    changed = int(np.count_nonzero(np.any(np.asarray(first)[outside] != np.asarray(raw)[outside], axis=1)))
    if changed:
        raise ValueError(f"Raw composite changed {changed} pixels outside the mask")
    print(f"DRR24 RAW MASK box={BOX} changed_outside={changed} PASS", flush=True)
    kit["raw_steps"] = [composite, tone]
    raw_steps_image(kit, kit_path)
    receipt.write_text(original(receipt).decode() + """
## drr-24 · Left hind foot

The director supplied take D from `img-drg23-vyr-foot` and its binary mask.
The first gate step composites the masked edit into `raw_inputs/rear.png`.
The existing CIE Lab tone step follows the composite. Normal final
reduction reproduces the director's expected plate because the toned tail
paints one row past the preserved raw frame. The left hind lower leg and
foot are re-cut from this plate. Protected rig paint is retained from the
drr-19 adoption.
""")
    kit["receipt_sha256"] = digest(receipt)
    kit["kit_version"] = adoption_version(kit)
    write(kit_path, kit)
    gate("process", "--kit", kit_path, "--out", JOB / "processed.png")
    gate("check", "--kit", kit_path)
    plate = rgba(JOB / "processed.png")
    expected = rgba(EXPECTED)
    if plate.tobytes() != expected.tobytes():
        delta = sum(a != b for a, b in zip(plate.getdata(), expected.getdata()))
        raise ValueError(f"Director processed preview differs at {delta} RGBA pixels")
    print(f"DRR24 GATE composite={COMPOSITE} tone={TONED} processed={pixel_digest(plate)} MATCH")
    return plate


if __name__ == "__main__":
    process()
