"""Compare the production CPU hole mask with the original walk on body regions."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import sys

import numpy as np
from PIL import Image

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "fel36"))
import audit
from walk_metrics import Walks

ROOT = Path(__file__).resolve().parents[2]
BUDGET = 4096
MASK_SIDE = 1024


def prepare(out, runtime, rest, depth, dragons):
    out.mkdir(parents=True, exist_ok=True)
    assets = subprocess.check_output(
        ["git", "ls-files", "-z", "--", "assets/units", "assets/art/enemies", "assets/placeholders/units"],
        cwd=ROOT,
    ).decode().split("\0")
    paths = []
    sheets = []
    for name in assets:
        path = ROOT / name
        if path.suffix.lower() not in {".png", ".webp", ".jpg", ".jpeg"}:
            continue
        with Image.open(path) as image:
            is_sheet = path.stem.endswith(("_idle", "_death")) and max(image.size) > MASK_SIDE
        # The shader addresses a sheet by frame region. The board's actual
        # frames are dumped separately, including the death-collapse sheet.
        if is_sheet:
            sheets.append(name)
        else:
            paths.append(path)
    runtime_regions = json.loads((runtime / "regions.json").read_text())
    paths += [runtime / (label + ".png") for label in runtime_regions.values()]
    rest_paths = sorted(rest.glob("*/*/rest.png"))
    depth_paths = sorted(depth.glob("*.png"))
    dragon_paths = sorted(dragons.glob("*.png"))
    if not rest_paths or len(depth_paths) != 720 or len(dragon_paths) != 12:
        raise ValueError("expected rest, all 240 depth-4 frames and both views of each boss")
    paths += rest_paths + depth_paths + dragon_paths

    groups = {}
    for path in paths:
        solid = audit.alpha_of(path) > audit.THRESHOLD
        key = hashlib.sha256(str(solid.shape).encode() + np.packbits(solid).tobytes()).hexdigest()
        if key not in groups:
            raster = out / (key + ".png")
            if not raster.exists():
                Image.fromarray(solid.astype(np.uint8) * 255).save(raster)
            groups[key] = []
        groups[key].append(str(path))
    (out / "regions.json").write_text(json.dumps(groups, indent=2))
    (out / "source-sheets.json").write_text(json.dumps(sheets, indent=2))
    print(f"FEL37 BUDGET_INPUTS regions={len(paths)} distinct={len(groups)} "
          f"runtime={len(runtime_regions)} rest={len(rest_paths)} depth4={len(depth_paths)} "
          f"boss_views={len(dragon_paths)} separate_source_sheets={len(sheets)}")


def original_mask(solid):
    mask, _ = audit.classify(solid, count_components=False)
    if not mask.any():
        return mask, 0
    # The entire enclosed area bounds any one component's wall steps.
    # A ray advances beyond each island it walks, so each wall is charged
    # at most once. Use the flood's boundaries without using mask labels.
    edges = (np.count_nonzero(mask[1:] != mask[:-1])
             + np.count_nonzero(mask[:, 1:] != mask[:, :-1]))
    if edges + max(solid.shape) + 1 <= BUDGET:
        return mask, 0
    walks = Walks(solid)
    exhausted = 0
    for y, x in zip(*np.nonzero(mask)):
        hole, steps, _ = walks.measure(int(x), int(y))
        mask[y, x] = hole and steps <= BUDGET
        exhausted += steps > BUDGET
    return mask, exhausted


def compare(out, witness):
    groups = json.loads((out / "regions.json").read_text())
    mismatches, exhausted = 0, 0
    for key, paths in groups.items():
        solid = audit.alpha_of(out / (key + ".png")) > audit.THRESHOLD
        reference, kept = original_mask(solid)
        actual = audit.alpha_of(out / (key + "-holes.png")) > audit.THRESHOLD
        difference = np.count_nonzero(actual != reference)
        exhausted += kept * len(paths)
        mismatches += difference * len(paths)
        if difference:
            print(f"FEL37 BUDGET_DIFF samples={difference} sources={paths}")
    witness_mask, witness_count = original_mask(audit.alpha_of(witness) > audit.THRESHOLD)
    if witness_mask[3, 2] or witness_count == 0:
        raise ValueError("review witness does not exercise budget exhaustion")
    print(f"FEL37 BUDGET regions={sum(map(len, groups.values()))} exhausted_samples={exhausted} "
          f"mismatches={mismatches} {'FAIL' if mismatches else 'PASS'}")
    print(f"FEL37 BUDGET_ORACLE_WITNESS exhausted_samples={witness_count} kept=true")
    return int(bool(mismatches))


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("mode", choices=("prepare", "compare"))
    cli.add_argument("paths", nargs="+", type=Path)
    args = cli.parse_args()
    raise SystemExit({"prepare": prepare, "compare": compare}[args.mode](*args.paths))
