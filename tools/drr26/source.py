"""Replay the director's masked erase through the production art gate."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import tempfile
import sys

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT / "tools"))
import art_identity_gate as gate

BASE = "fcc7d025d"
REFERENCE = ROOT.parent / "drr-22"
JOB = ROOT / "spec/art_identity/adoptions/vaeloryx/rear"
KIT = JOB / "kit.json"
EDIT = "raw_inputs/drr26_fore_erase.png"
MASK = "raw_inputs/drr26_fore_erase_mask.png"
EXPECTED = HERE / "director/rear_fore_erase_processed_expected.png"
BOX = [779, 734, 988, 898]
PREVIOUS = "a232c84b9391c94deb95a9c0e359a1b435565940fc01237c21ee79a9088caa38"
RAW_PIXELS = "6a65df1ce17cd7df861b28782f62b09d6f011c01ab4f5edb5212b2a6df3ad166"
EXPECTED_PIXELS = "42ba4597e1f1cb2e29bbcaf824e30ba83be4037552578a67df473886e6eaaa36"
GATE_PROCESSED_PIXELS = "93187ede34d79a7ab8339e35b2492eacd01229b4d7b3fc00c4cedae8387595d6"
PROVENANCE = (
    "\nFor drr-26, the third masked composite preserves the original processing\n"
    "frame.\n"
    "director touch-up, the far fore leg erased (owner verdict on vaeloryx-rear-leg)\n"
    "The processed plate records the palette match. The registered assembly uses\n"
    "the retained drr-22 layers and the director’s seam target.\n"
)


def relative(path):
    return path.relative_to(ROOT).as_posix()


def original(path):
    return (REFERENCE / relative(path)).read_bytes()


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def read(path):
    return json.loads(path.read_text())


def write(path, value, *, sort=False):
    path.write_text(json.dumps(value, indent=2, sort_keys=sort) + "\n")


def replay(out, *, verify=False):
    actual_reference = hashlib.sha256(gate.rgba(EXPECTED).tobytes()).hexdigest()
    if actual_reference != EXPECTED_PIXELS:
        raise ValueError(f"Director processed PNG digest differs: {actual_reference} != {EXPECTED_PIXELS}")
    base = json.loads(original(KIT))
    before = gate.raw_steps_image(base, KIT)
    if gate.pixel_digest(before) != PREVIOUS:
        raise ValueError("Foot step does not match the director's previous output digest")
    with Image.open(JOB / MASK) as mask:
        if mask.mode != "L" or list(mask.getbbox()) != BOX or set(mask.getdata()) != {0, 255}:
            raise ValueError("Director mask mode, extent or binary values differ")
        raw = gate.composite_region(before, gate.rgba(JOB / EDIT), BOX, mask)
        if np.any((np.asarray(before) != np.asarray(raw)).any(axis=2) & (np.asarray(mask) == 0)):
            raise ValueError("Composite changed pixels outside the director mask")
    raw_sha = gate.pixel_digest(raw)
    step = {
        "kind": "composite_region",
        "inputs": {"raw": {"previous_output_pixel_sha256": PREVIOUS},
                   "edit": {"path": EDIT, "sha256": sha(JOB / EDIT)},
                   "mask": {"path": MASK, "sha256": sha(JOB / MASK)}},
        "parameters": {"box": BOX, "preserve_processing_frame": True, "resample": "LANCZOS"},
        "output_raw_pixel_sha256": raw_sha,
    }
    kit = {**base, "raw_steps": [*base["raw_steps"], step]}
    provenance = original(JOB / "source.md").decode().rstrip() + "\n" + PROVENANCE
    kit["receipt_sha256"] = hashlib.sha256(provenance.encode()).hexdigest()
    kit["kit_version"] = gate.adoption_version(kit)
    out.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=JOB, suffix=".json") as temporary:
        staged_kit = Path(temporary.name)
        write(staged_kit, kit, sort=True)
        record = gate.process_raw(None, staged_kit, out / "processed.png")
    actual = np.asarray(gate.rgba(out / "processed.png"))
    expected = np.asarray(gate.rgba(EXPECTED))
    processed_match = np.array_equal(actual, expected) and record["pixel_sha256"] == GATE_PROCESSED_PIXELS
    prefix = "DRR27" if verify else "DRR26R2"
    print(f"{prefix} ERASE raw={raw_sha} raw_match={str(raw_sha == RAW_PIXELS).lower()} "
          f"processed_match={str(processed_match).lower()}", flush=True)
    if not processed_match or raw_sha != RAW_PIXELS:
        count = np.any(actual != expected, axis=2).sum() if actual.shape == expected.shape else "size mismatch"
        raise ValueError(f"Gate replay differs from director output: {count} pixels; processed={record['pixel_sha256']}")
    if verify:
        if (read(KIT) != kit or (JOB / "source.md").read_text() != provenance
                or gate.pixel_digest(gate.rgba(JOB / "processed.png")) != record["pixel_sha256"]):
            raise ValueError("Registered fore erase differs from the approved replay")
        return
    write(KIT, kit, sort=True)
    (JOB / "source.md").write_text(provenance)
    for name in ("processed.png", "processed.json"):
        shutil.copyfile(out / name, JOB / name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    replay(args.output, verify=args.check)
