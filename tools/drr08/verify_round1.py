#!/usr/bin/env python3
"""Regenerate Vaeloryx's density report section and verify review conditions."""
import argparse
from pathlib import Path
import re
import subprocess
import sys
import tempfile

from PIL import Image

from build_case import CASE, NECK_WEIGHT_BAND, UNIT, keep_neck_influence, skin_mesh
from process_source import ROOT, read

sys.path.insert(0, str(ROOT / "tools"))
import process_board_density as density

FRONT_REST = "assets/units/vaeloryx_cutout/front/rest.png"
SECTION = re.compile(r"(?ms)^### vaeloryx\n.*?(?=^### |\Z)")
ROWS = re.compile(r"(?m)^\| vaeloryx / (?:front|rear) \|[^\n]+\n")


def update_report(registry, entry):
    path = density.REPORT
    with tempfile.TemporaryDirectory(dir=ROOT / "output/drr08/round1") as temp:
        density.REPORT = Path(temp) / path.name
        try:
            density.report(dict(registry, entries=[entry]))
            generated = density.REPORT.read_text()
        finally:
            density.REPORT = path
    current = path.read_text()
    section = SECTION.search(current)
    rows = list(ROWS.finditer(current))
    if section is None or len(rows) != 2 or rows[0].end() != rows[-1].start():
        raise ValueError("Vaeloryx report section or summary rows are missing")
    replacement = SECTION.search(generated).group()
    current = current[:section.start()] + replacement + current[section.end():]
    current = current[:rows[0].start()] + "".join(ROWS.findall(generated)) + current[rows[-1].end():]
    path.write_text(current)


def verify(entry):
    check = subprocess.run([sys.executable, str(ROOT / "tools/process_board_density.py"),
                            "--check", "--only", "vaeloryx"],
                           cwd=ROOT, capture_output=True, text=True)
    expected = f"rest rebake needed: {FRONT_REST}: no rebake record; run --record-rests after native rebake"
    diagnostic = (check.stdout + check.stderr).strip()
    print(diagnostic)
    if FRONT_REST in read(density.MANIFEST) or check.returncode != 1 or diagnostic != expected:
        raise ValueError("Expected only the front's pending native rest diagnostic")
    print("DRR08 DENSITY vaeloryx front state=pending_native check=rebake_required")

    layout = read(UNIT / "front.json")
    neck = next(row for row in layout["joint_meshes"] if row["replaces_part"] == "neck")
    part = next(row for row in layout["parts"] if row["name"] == "neck")
    recipe = read(CASE / "source/front_drr08_skin.json")["neck"]
    with Image.open(UNIT / part["file"]) as paint:
        expected_neck = skin_mesh(part, paint.size, dict(recipe, name="neck"))
    keep_neck_influence(expected_neck)
    if neck != expected_neck:
        raise ValueError("Shipped neck mesh differs from the current case recipe")
    band = [i for i, (_, y) in enumerate(neck["vertices"]) if NECK_WEIGHT_BAND[0] <= y <= NECK_WEIGHT_BAND[1]]
    on_neck = sum(neck["weights"]["neck"][i] > 0 for i in band)
    body_only = sum(neck["weights"]["body"][i] == 1 for i in band)
    print(f"DRR08 NECK_WEIGHTS vertices={len(band)} on_neck={on_neck} on_body_only={body_only}")
    if not band or on_neck != len(band) or body_only:
        raise ValueError("Neck band has unweighted vertices")

    paths = re.findall(r"`([^`]+)`", SECTION.search(density.REPORT.read_text()).group())
    missing = [path for path in paths if not (ROOT / path).is_file()]
    print(f"DRR08 REPORT missing={len(missing)}")
    if missing or paths != entry["paths"]:
        raise ValueError(f"Vaeloryx report inventory differs from registry. Missing: {missing}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--update-report", action="store_true")
    args = parser.parse_args()
    registry = density.load_registry()
    entry = next(row for row in registry["entries"] if row["id"] == "vaeloryx")
    if args.update_report:
        (ROOT / "output/drr08/round1").mkdir(parents=True, exist_ok=True)
        update_report(registry, entry)
    verify(entry)


if __name__ == "__main__":
    main()
