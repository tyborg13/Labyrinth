#!/usr/bin/env python3
"""Promote the front closure and bind only Vyraketh's production records."""
import argparse
import hashlib
from pathlib import Path
import re
import shutil
import sys

from PIL import Image

from build_case import LAYOUT, SOURCE, UNIT
from process_source import CASE, JOB, ROOT, digest, gate, read, write

sys.path.insert(0, str(ROOT / "tools"))
import art_identity_gate as identity
import process_board_density as density
from pixel_density import metrics, strength

FRONT = UNIT / "front/rest.png"
REAR = UNIT / "rear/rest.png"
STILL = ROOT / "assets/art/enemies/vyraketh.png"
PORTRAIT = ROOT / "assets/art/portraits/vyraketh.png"
PINS = ROOT / "tests/approved_asset_pins.json"
DENSITY = ROOT / "spec/assets/board_pixel_density"
REGISTRY = ROOT / "spec/art_identity/registry.json"
# Keep these measured crop arguments in sync with build_portrait.gd.
FOCUS = [72, 141]
HEAD_WINDOW = 82
ART_SCALE = 1.76


def relative(path):
    return path.relative_to(ROOT).as_posix()


def floor_anchor(layout):
    points = [layout["landmarks"][f"sole_{leg}"] for leg in ("fore_near", "fore_far", "hind_near", "hind_far")]
    return [round(sum(axis) / len(points), 6) for axis in zip(*points)]


def repin():
    path_list = [UNIT / "front.json", STILL, PORTRAIT, *sorted((UNIT / "front").glob("*.png"))]
    pins = read(PINS)
    kept = {relative(path) for path in path_list}
    for inventory in (pins["files"], pins["images"]):
        for name in list(inventory):
            if name.startswith(relative(UNIT) + "/front/") and name not in kept:
                del inventory[name]
    for path in path_list:
        data = path.read_bytes()
        name = relative(path)
        pins["files"][name] = hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest()
        if path.suffix == ".png":
            with Image.open(path) as image:
                pins["images"][name] = {"size": list(image.size), "alpha_bounds": list(image.convert("RGBA").getbbox())}
    anchor = floor_anchor(read(UNIT / "front.json"))
    pins["registration"]["vyraketh"]["front"] = anchor
    pins["registration"]["vyraketh"]["height"][0] = anchor[1] - Image.open(FRONT).getbbox()[1]
    write(PINS, pins)
    print("DRR06 PINS UPDATED")


def stage():
    layout = read(LAYOUT)
    for part in layout["parts"] + layout["joint_meshes"]:
        part["file"] = part["file"].removeprefix("assets/")
    paths = sorted(relative(UNIT / part["file"]) for part in layout["parts"])
    for path in paths:
        part = UNIT / Path(path).relative_to(UNIT.relative_to(ROOT))
        shutil.copyfile(CASE / "assets/front" / part.name, part)
        sidecar = part.with_suffix(".png.import")
        if not sidecar.exists():
            shutil.copyfile(UNIT / "front/head.png.import", sidecar)
    for part in (UNIT / "front").glob("*.png"):
        if part != FRONT and relative(part) not in paths:
            for removed in (part, DENSITY / "sources" / relative(part)):
                removed.unlink(missing_ok=True)
                removed.with_suffix(".png.import").unlink(missing_ok=True)
    src_rest = DENSITY / "sources" / relative(FRONT)
    shutil.copyfile(SOURCE, src_rest)
    registry_path = DENSITY / "registry.json"
    registry = read(registry_path)
    row = next(entry for entry in registry["entries"] if entry["id"] == "vyraketh")
    row["paths"] = sorted(paths + [path for path in row["paths"] if "/rear/" in path])
    orphan = metrics(Image.open(src_rest))["orphan_share"]
    t = strength(orphan)
    grid = round(t / row["r"], 2)
    row["facings"]["front"] = {"measurement_path": relative(FRONT), "orphan_share": orphan,
                                "t": t, "grid": grid, "mode": "regrid" if grid >= 1.2 else "clean"}
    write(registry_path, registry)
    density.adopt(paths, force=True)
    output_path = DENSITY / "outputs.json"
    outputs = read(output_path)
    for name in list(outputs):
        if name.startswith(relative(UNIT) + "/front/") and name != relative(FRONT) and name not in paths:
            del outputs[name]
    for path in paths:
        image, record = density.derive(row, path)
        (ROOT / path).write_bytes(density.png_bytes(image))
        outputs[path] = record
    write(output_path, dict(sorted(outputs.items())))
    # The exact bind silhouette stages every consumer immediately. Native
    # adoption replaces this working rest and certifies the density part digest.
    shutil.copyfile(SOURCE, FRONT)
    set_rest_digest(layout)
    shutil.copyfile(FRONT, STILL)
    x, y = floor_anchor(layout)
    height = y - Image.open(FRONT).getbbox()[1]
    profile = ROOT / "scripts/actor_presentation.gd"
    original = profile.read_text()
    pattern = r'(?m)^(\t"vyraketh": \{"front": )Vector2\([^)]*\)(, "rear": Vector2\([^)]*\), "height": Vector2\()[^,]+(,.*)$'
    changed, count = re.subn(pattern, lambda m: f"{m[1]}Vector2({x}, {y}){m[2]}{height}{m[3]}", original)
    if count != 1:
        raise ValueError("Expected exactly one Vyraketh floor profile")
    profile.write_text(changed)
    print(f"DRR06 FRONT STAGED parts={len(paths)} floor=({x}, {y}) height_above_floor={height}")


def set_rest_digest(layout):
    layout["rest_source"] = "front/rest.png"
    layout["rest_source_sha256"] = digest(FRONT)
    write(UNIT / "front.json", layout)


def install_rest(manifest):
    result = read(manifest)
    if not result.get("ok"):
        raise ValueError("Native rest probe must succeed before installation")
    images = [Path(row["path"]) for row in result["images"] if Path(row["path"]).name == "front_native_rest.png"]
    if len(images) != 1:
        raise ValueError("Expected exactly one front native rest")
    rest = Image.open(images[0]).convert("RGBA")
    if rest.getchannel("A").tobytes() != Image.open(SOURCE).convert("RGBA").getchannel("A").tobytes():
        raise ValueError("Native rest alpha disagrees with approved registration")
    shutil.copyfile(images[0], FRONT)
    shutil.copyfile(FRONT, STILL)
    set_rest_digest(read(UNIT / "front.json"))
    print("DRR06 FRONT NATIVE REST INSTALLED")


def art_records(judge=None):
    registry = read(REGISTRY)
    layout = read(LAYOUT)
    rear_layout = read(UNIT / "rear.json")
    # The baseline rear has no named landmarks. Use its projected bind
    # claws for the unchanged comparison view.
    landmarks = {"front": {"far": layout["landmarks"]["sole_fore_far"],
                           "near": layout["landmarks"]["sole_fore_near"]},
                 "rear": {side: rear_layout["joints"]["claw_fore_" + side]["position"]
                          for side in ("far", "near")}}
    marks = JOB / "landmarks.json"
    write(marks, landmarks)
    sheet = JOB / "review.png"
    kit_path = JOB / "kit.pending.json"
    gate("sheet", "--front", FRONT, "--rear", REAR, "--kit", kit_path, "--art-scale", ART_SCALE,
         "--landmarks", marks, "--out", sheet)
    kit = read(kit_path)
    record = read(JOB / "processed.json")
    bands = read(JOB.parents[2] / "bands.json")
    front_metrics = identity.measure(FRONT, ART_SCALE, kit["kind"], kit["anatomy"])
    front_metrics.update(lateral_axis=identity.lateral_axis(landmarks["front"]), art_scale=ART_SCALE)
    reasons = {
        "height_drawn": "The 226–255 band is for single-tile units. Vyraketh occupies 2×2 and the brief supplies a separate fight-size reference.",
        "edge_light_share": "The approved painting places pale horn and claw pixels at the silhouette. The brief protects those pixels from outline edits.",
    }
    checks = {}
    exceptions = []
    for name, value in front_metrics.items():
        limits = identity.metric_bands(dict(kit, facing="front", boss=True), bands).get(name)
        status = "INFO" if limits is None else "PASS" if identity.in_band(value, limits) else "FAIL"
        check = {"value": value, "band": limits, "status": status}
        if status == "FAIL":
            check["exception_reason"] = reasons.get(name, "TODO_DESIGN_art_identity_" + name)
            exceptions.append({"metric": name, "value": round(value, 6), "reason": check["exception_reason"]})
        checks[name] = check
    checks["fit_scale"] = {"value": None, "band": None, "status": "INFO"}
    rear_metrics = identity.measure(REAR, ART_SCALE, kit["kind"], kit["anatomy"])
    rear_metrics.update(lateral_axis=identity.lateral_axis(landmarks["rear"]), art_scale=ART_SCALE)
    rear_limits = identity.metric_bands(dict(kit, facing="rear", boss=True), bands)
    rear_checks = {}
    for name, value in rear_metrics.items():
        limit = rear_limits.get(name)
        rear_checks[name] = {"value": value, "band": limit,
                             "status": "INFO" if limit is None else "PASS" if identity.in_band(value, limit) else "FAIL"}
        if rear_checks[name]["status"] == "FAIL":
            rear_checks[name]["exception_reason"] = "This is the shipped rear. The brief preserves its paint and scale."
    rear_checks["fit_scale"] = {"value": None, "band": None, "status": "INFO"}
    comparison = {}
    for name, value in identity.rear_consistency(FRONT, REAR).items():
        limit = bands["rear_consistency"][name + "_max"]
        comparison[name] = {"value": value, "band": [0, limit], "status": "PASS" if value <= limit else "FAIL"}
        if comparison[name]["status"] == "FAIL":
            comparison[name]["exception_reason"] = "The new front is paired with the earlier rear until the separate rear adoption."
    write(JOB / "review.json", {"front": checks, "rear": rear_checks, "rear_comparison": comparison,
          "processed_input_fit_scale": record["fit_scale"],
          "rear_scope": "Comparison uses unchanged production rear. New rear approval is a separate unit."})
    encoded = relative(FRONT)
    assembly = read(DENSITY / "outputs.json")[encoded]
    front_pixel = identity.pixel_digest(identity.rgba(FRONT))
    kit_fields = {"id": "vyraketh", "job_id": kit["job_id"], "kit_path": relative(kit_path),
                  "kit_version": kit["kit_version"], "entry_kind": "kit"}
    proposed = [dict(kit_fields, path=encoded, pixel_sha256=front_pixel, facing="front",
                     anatomy=kit["anatomy"], kind=kit["kind"], size_class=kit["size_class"],
                     art_scale=ART_SCALE, boss=True, exceptions=exceptions,
                     judge=judge or {"verdict": "PENDING", "date": "", "note": "Director native inspection pending"},
                     owner_approval="drr-06 brief and approved 2026-11-27 nofang fight-size sheet",
                     kit_sha256=digest(kit_path), receipt_path=relative(JOB / "source.md"),
                     receipt_sha256=kit["receipt_sha256"], processed_record_sha256=digest(JOB / "processed.json"),
                     ref_pixel_sha256={}, raw_pixel_sha256=record["raw_pixel_sha256"], post_steps=[],
                     source_path=relative(JOB / "processed.png"), source_pixel_sha256=record["pixel_sha256"],
                     sheet_path=relative(sheet), sheet_sha256=digest(sheet),
                     assembly={"registered_source_pixel_sha256": identity.pixel_digest(identity.rgba(SOURCE)),
                               "density_parts_pixel_sha256": assembly["parts_pixel_sha256"],
                               "native_rest_pixel_sha256": front_pixel},
                     landmarks={"lateral_axis": landmarks["front"]}, metrics=front_metrics)]
    for path, operation in ((STILL, "copy"), (PORTRAIT, "portrait_crop")):
        source = {"operation": operation, "path": encoded, "pixel_sha256": front_pixel}
        if operation == "portrait_crop":
            source.update(operation="portrait_crop_nearest", focus=FOCUS,
                          source_window=HEAD_WINDOW, output_size=128,
                          gate_status="recorded_outside_gate_input_digest_and_crop")
        proposed.append(dict(kit_fields, path=relative(path), derived_from=source,
                             pixel_sha256=identity.pixel_digest(identity.rgba(path))))
    write(JOB / "candidate_entries.json", proposed)
    by_path = {row["path"]: row for row in proposed}
    if judge:
        if any(row["reason"].startswith("TODO_DESIGN_") for row in exceptions):
            raise ValueError("Resolve unapproved art-gate exceptions before certification")
        if judge.get("verdict") != "PASS" or not judge.get("date"):
            raise ValueError("Sheet certification requires the director's dated PASS")
        if judge.get("sheet_sha256") != digest(sheet):
            raise ValueError("Director's decision must bind the generated sheet")
        if assembly["pixel_sha256"] != front_pixel:
            raise ValueError("Record native density before adopting the art gate entries")
        if any(row.get("derived_from", {}).get("operation") == "portrait_crop_nearest" for row in proposed):
            raise ValueError("TODO_DESIGN_portrait_derivative_registration: the gate cannot replay the approved portrait framing")
        registry["entries"] = [by_path.get(row["path"], row) for row in registry["entries"]]
        present = {row["path"] for row in registry["entries"]}
        registry["entries"].extend(row for row in proposed if row["path"] not in present)
    else:
        # Keep the inventory accurate while the three kit rows await native proof.
        for row in registry["entries"]:
            if row["path"] in (encoded, relative(STILL)):
                row["pixel_sha256"] = by_path[row["path"]]["pixel_sha256"]
                row["metrics"] = dict(sorted(identity.measure(ROOT / row["path"], ART_SCALE).items()))
    write(REGISTRY, registry)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("step", choices=("stage", "install-rest", "repin", "art-records"))
    parser.add_argument("--manifest", type=Path)
    parser.add_argument("--judge", type=Path)
    args = parser.parse_args()
    if args.step == "stage":
        stage()
    elif args.step == "install-rest":
        install_rest(args.manifest)
    elif args.step == "repin":
        repin()
    else:
        art_records(read(args.judge) if args.judge else None)
