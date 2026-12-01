"""Replay and verify the protected DRR-22 rear-foot inputs."""
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools"))
import art_identity_gate as gate

BASE = "7f55e1d3f"
JOB = ROOT / "spec/art_identity/adoptions/vaeloryx/rear"
KIT = JOB / "kit.json"
EDIT = "raw_inputs/drg23_foot_edit.png"
MASK = "raw_inputs/drg23_foot_mask.png"
EXPECTED = ROOT / "tools/drr22/director/rear_foot_processed_expected.png"
EDIT_SHA = "b14a87022c17350138c8ff5411711e89205923f8bd02aedfc5f2b891ed1fdcf1"
MASK_SHA = "70db7a759eea7445130905b164ebde315c5432bc9208cf368a96433724c58a9c"
EDIT_PIXELS = "ae813bad677e4e4ca80e11e6d6bfac454ca378e34f5b91f1d78a64fbca527d14"
RAW_PIXELS = "a232c84b9391c94deb95a9c0e359a1b435565940fc01237c21ee79a9088caa38"
EXPECTED_PIXELS = "cbb7d802d5c98438b83ccfae2840ca047147cbd8d9b8c476e316a82532d1eb16"
BOX = [250, 855, 420, 1012]
PROVENANCE = """

For drr-22 round 1, the director supplied the full 1254×1254 edit from
`img-drg23-vae-foot3/rear_foot_f.png` with a touch-up below the ankle.
The ankle-anchored shear lifts the sole by up to 8 raw pixels and shifts it
left by up to 6 raw pixels. The director set stray near-green background
pixels to #00FF00. The second masked composite follows the head edit and
preserves the original processing frame.
"""


def relative(path):
    return path.relative_to(ROOT).as_posix()


def original(path):
    return subprocess.check_output(["git", "show", f"{BASE}:{relative(path)}"], cwd=ROOT)


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def read(path):
    return json.loads(path.read_text())


def write(path, value, *, sort=False):
    path.write_text(json.dumps(value, indent=2, sort_keys=sort) + "\n")


def replay(out):
    import numpy as np
    from PIL import Image

    if sha(JOB / EDIT) != EDIT_SHA or sha(JOB / MASK) != MASK_SHA:
        raise ValueError("Director input file digest changed")
    with Image.open(JOB / MASK) as mask:
        if mask.mode != "L" or list(mask.getbbox()) != BOX or set(mask.getdata()) != {0, 255}:
            raise ValueError("Director mask mode, extent or binary values differ")
    if gate.pixel_digest(gate.rgba(JOB / EDIT)) != EDIT_PIXELS or gate.pixel_digest(gate.rgba(EXPECTED)) != EXPECTED_PIXELS:
        raise ValueError("Director image pixel digest changed")
    base = json.loads(original(KIT))
    before = gate.raw_steps_image(base, KIT)
    step = {
        "kind": "composite_region",
        "inputs": {"raw": {"previous_output_pixel_sha256": gate.pixel_digest(before)},
                   "edit": {"path": EDIT, "sha256": EDIT_SHA},
                   "mask": {"path": MASK, "sha256": MASK_SHA}},
        "parameters": {"box": BOX, "preserve_processing_frame": True, "resample": "LANCZOS"},
        "output_raw_pixel_sha256": RAW_PIXELS,
    }
    kit = {**base, "raw_steps": [*base["raw_steps"], step]}
    result = gate.raw_steps_image(kit, KIT)
    with Image.open(JOB / MASK) as mask:
        if np.any((np.asarray(before) != np.asarray(result)).any(axis=2) & (np.asarray(mask) == 0)):
            raise ValueError("Foot composite changed pixels outside the director mask")
    provenance = original(JOB / "source.md").decode().rstrip() + "\n" + PROVENANCE
    kit["receipt_sha256"] = hashlib.sha256(provenance.encode()).hexdigest()
    kit["kit_version"] = gate.adoption_version(kit)
    out.mkdir(parents=True, exist_ok=True)
    # The gate resolves input paths beside the kit. Restore the prior kit on a replay mismatch.
    saved = KIT.read_bytes()
    write(KIT, kit, sort=True)
    try:
        record = gate.process_raw(None, KIT, out / "processed.png")
        actual = gate.rgba(out / "processed.png")
        count = int(np.any(np.asarray(actual) != np.asarray(gate.rgba(EXPECTED)), axis=2).sum())
        if count:
            print(f"DRR22 FOOT composite={gate.pixel_digest(result)} processed_match=false differing_pixels={count} "
                  f"actual_sha256={record['pixel_sha256']}", flush=True)
            raise ValueError("Gate replay differs from the director's expected paint")
    except Exception:
        KIT.write_bytes(saved)
        raise
    (JOB / "source.md").write_text(provenance)
    for name in ("processed.png", "processed.json"):
        shutil.copyfile(out / name, JOB / name)
    return record


if __name__ == "__main__":
    replay(Path(sys.argv[1]))
