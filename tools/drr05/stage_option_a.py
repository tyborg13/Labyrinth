#!/usr/bin/env python3
"""Install the fitted Iskaldra anchor and keep the existing rest paint."""
import argparse
import json
from pathlib import Path
import re
import sys

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "drr01"))
from stage_assets import ROOT, UNIT, put_iskaldra_profile, repin  # noqa: E402

ROOT_COORDS = re.compile(r'("root": \{\n      "position": \[\n        )[^\n]+,\n        [^\n]+')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("fit", type=Path)
    args = parser.parse_args()
    fit = json.loads(args.fit.read_text())
    if fit["dragon"] != "iskaldra":
        parser.error("the production installer is scoped to Iskaldra")
    anchors = []
    heights = []
    for view in ("front", "rear"):
        anchor = fit["A"]["views"][view]["anchor"]
        path = ROOT / UNIT / f"{view}.json"
        updated, count = ROOT_COORDS.subn(lambda match: match[1] + f"{anchor[0]:.6f},\n        {anchor[1]:.6f}",
                                         path.read_text(), count=1)
        if count != 1:
            raise ValueError(f"{path}: expected one root joint")
        path.write_text(updated)
        anchors.append(anchor)
        with Image.open(ROOT / UNIT / view / "rest.png") as rest:
            heights.append(round(anchor[1] - rest.getbbox()[1], 6))
    put_iskaldra_profile(ROOT / "scripts/actor_presentation.gd", anchors, heights)
    repin(include_rests=True)


if __name__ == "__main__":
    main()
