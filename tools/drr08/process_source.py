#!/usr/bin/env python3
"""Process the protected Vaeloryx painting and register the complete silhouette."""
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
CASE = ROOT / "experiments/cutouts/vaeloryx/v03"
JOB = ROOT / "spec/art_identity/adoptions/vaeloryx/front"
SHOWCASE = ROOT / "tools/dfx03/showcase/fronts.json"


def read(path):
    return json.loads(path.read_text())


def write(path, data):
    path.write_text(json.dumps(data, indent=2) + "\n")


def gate(*args):
    subprocess.run([sys.executable, str(ROOT / "tools/art_identity_gate.py"), *map(str, args)],
                   cwd=ROOT, check=True)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    showcase = read(SHOWCASE)
    front = showcase["dragons"]["vaeloryx"]
    source = Path(showcase["imagegen_root"]) / front["approved_raw"]
    if front["edit"] or front["box"]:
        raise ValueError("Vaeloryx uses the single unedited owner source")
    raw = JOB / "raw_inputs" / source.name
    raw.parent.mkdir(parents=True, exist_ok=True)
    if not raw.exists():
        shutil.copyfile(source, raw)
    if digest(raw) != digest(source):
        raise ValueError("Retained raw differs from the owner source")
    kit = read(JOB.parents[1] / "iskaldra/front/kit.json")
    kit.pop("raw_steps")
    kit["raw_input"] = {"path": str(raw.relative_to(JOB)), "sha256": digest(raw)}
    kit.update(id="vaeloryx", job_id="id-vaeloryx-creature_front", K=4, target_h=127,
               receipt_sha256=digest(JOB / "source.md"),
               reference_note="Owner-supplied single protected raw. Canon is used for the review sheet.")
    kit["kit_version"] = hashlib.sha256(json.dumps(
        {name: value for name, value in kit.items() if name != "kit_version"},
        sort_keys=True).encode()).hexdigest()
    kit_path = JOB / "kit.pending.json"
    write(kit_path, kit)
    gate("process", raw, "--kit", kit_path, "--out", JOB / "processed.png")
    gate("check", "--kit", kit_path)
    record = read(JOB / "processed.json")
    scale = record["k_eff"] / record["fit_scale"] / showcase["raw_px_per_art_px"]
    processed = Image.open(JOB / "processed.png").convert("RGBA")
    width, height = (round(pixels * scale) for pixels in record["drawn_size"])
    offset = [128 - width // 2, processed.getbbox()[3] - height]
    canvas = Image.new("RGBA", processed.size)
    canvas.paste(processed.crop(processed.getbbox()).resize((width, height), Image.Resampling.NEAREST),
                 tuple(offset))
    canvas.save(CASE / "source/front_drr08_registered.png")
    write(CASE / "source/front_drr08_fit.json", {"raw_pixels_per_art_pixel": showcase["raw_px_per_art_px"],
                                                "placement": offset, "size": [width, height]})


if __name__ == "__main__":
    main()
