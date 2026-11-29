#!/usr/bin/env python3
"""Promote only the new rear closure and bind Tharokh's production records."""
import argparse
import hashlib
from pathlib import Path
import re
import shutil

from build import ART_SCALE, CASE, JOB, LAYOUT, LEGS, OUT, ROOT, SOURCE, UNIT, digest, gate, read, rgba, write
from footprint import capsule
import numpy as np
from PIL import Image

import art_identity_gate as identity
import process_board_density as density
from pixel_density import metrics, strength

DENSITY = ROOT / "spec/assets/board_pixel_density"
REGISTRY = ROOT / "spec/art_identity/registry.json"
PINS = ROOT / "tests/approved_asset_pins.json"
FRONT = UNIT / "front/rest.png"
REAR = UNIT / "rear/rest.png"
PRODUCTION = UNIT / "rear.json"
PRESENTATION = ROOT / "scripts/actor_presentation.gd"


def relative(path):
    return path.relative_to(ROOT).as_posix()


def set_rest(layout, path, source):
    layout["rest_source_sha256"] = digest(source)
    write(path, layout)


def stage():
    layout = read(LAYOUT)
    paths = []
    for part in layout["parts"]:
        src = CASE / part["file"]
        obj = REAR.parent / src.name
        path = relative(obj)
        original = DENSITY / "sources" / path
        shutil.copyfile(src, original)
        if not obj.with_suffix(".png.import").exists():
            shutil.copyfile(REAR.with_suffix(".png.import"), obj.with_suffix(".png.import"))
        part["file"] = f"rear/{src.name}"
        paths.append(path)
    for mesh in layout["joint_meshes"]:
        mesh["file"] = "rear/" + mesh["file"].rsplit("/", 1)[-1]
    calibration = DENSITY / "sources" / relative(REAR)
    shutil.copyfile(SOURCE, calibration)
    registry_path = DENSITY / "registry.json"
    registry = read(registry_path)
    row = next(entry for entry in registry["entries"] if entry["id"] == "tharokh")
    row["paths"] = sorted(paths + [path for path in row["paths"] if "/front/" in path])
    orphan = metrics(rgba(calibration))["orphan_share"]
    t = strength(orphan)
    grid = round(t / row["r"], 2)
    mode = "regrid" if grid >= 1.2 else "clean"
    row["facings"]["rear"] = dict(measurement_path=relative(REAR), orphan_share=orphan, t=t, grid=grid, mode=mode)
    write(registry_path, registry)
    output_path = DENSITY / "outputs.json"
    outputs = read(output_path)
    bind = Image.new("RGBA", (255, 255))
    for part in sorted(layout["parts"], key=lambda p: p["z_index"]):
        path = relative(UNIT / part["file"])
        image, record = density.derive(row, path)
        (ROOT / path).write_bytes(density.png_bytes(image))
        outputs[path] = record
        bind.alpha_composite(image, tuple(part["offset"]))
    write(output_path, dict(sorted(outputs.items())))
    if bind.getchannel("A").tobytes() != rgba(SOURCE).getchannel("A").tobytes():
        raise ValueError("Density-treated bind changed the approved rear alpha")
    # This assembled bind is usable immediately. Leave native rest records
    # stale until the director runs and verifies the actual renderer bake.
    REAR.write_bytes(density.png_bytes(bind))
    layout["rest_source"] = "rear/rest.png"
    set_rest(layout, PRODUCTION, REAR)
    registration(layout, bind.getbbox()[1])
    review(layout)
    print(f"DRR13 STAGE rear_parts={len(paths)} orphan_share={orphan:.6f} mode={mode} grid={grid:.2f}")


def registration(layout, top):
    x, y = layout["joints"]["root"]["position"]
    height = y-top
    text = PRESENTATION.read_text()
    pattern = r'(?m)^(\t"tharokh": \{"front": Vector2\([^)]*\), "rear": )Vector2\([^)]*\)(, "height": Vector2\([^,]+, )[^)]+(\)\},)$'
    text, count = re.subn(pattern, lambda m: f"{m[1]}Vector2({x:.6f}, {y:.6f}){m[2]}{height:.6f}{m[3]}", text)
    if count != 1:
        raise ValueError("Expected exactly one Tharokh rear floor profile")
    start, end, width = capsule([np.array(layout["landmarks"][f"sole_{leg}"]) for leg in LEGS])
    pair = lambda point: ", ".join(f"{value:.6f}" for value in point)
    line = (f'\t\t"rear": {{"from": Vector2({pair(start)}), "to": Vector2({pair(end)}), '
            f'"half_width": {width:.6f}, "alpha": 0.62}},\n')
    pattern = r'(?m)^(\t"tharokh": \{\n\t\t"front": [^\n]+\n)(?:\t\t"rear": [^\n]+\n)?(\t\},)$'
    text, count = re.subn(pattern, lambda m: m[1] + line + m[2], text)
    if count != 1:
        raise ValueError("Expected exactly one Tharokh ground capsule block")
    PRESENTATION.write_text(text)
    print(f"DRR13 REGISTRATION rear=({x:.6f}, {y:.6f}) hud_height={height:.6f} half_width={width:.6f}")


def review(rear_layout):
    kit = read(JOB / "kit.json")
    record = read(JOB / "processed.json")
    bands = read(JOB.parents[2] / "bands.json")
    front_layout = read(UNIT / "front.json")
    marks = {}
    for view, layout in (("front", front_layout), ("rear", rear_layout)):
        marks[view] = {side: layout["landmarks"][f"sole_fore_{side}"] for side in ("far", "near")}
    write(JOB / "landmarks.json", marks)
    sheet = JOB / "review.png"
    gate("sheet", "--front", FRONT, "--rear", REAR, "--kit", JOB / "kit.json",
         "--art-scale", ART_SCALE, "--landmarks", JOB / "landmarks.json", "--out", sheet)

    def check(value, band, reason):
        status = "INFO" if band is None else "PASS" if identity.in_band(value, band) else "FAIL"
        result = dict(value=value, band=band, status=status)
        if status == "FAIL":
            result["exception_reason"] = reason
        return result

    reasons = {
        "height_drawn": "The brief matches the approved 171-pixel front at art_scale 1.78. Both views exceed the large height band.",
        "edge_light_share": "The approved paint places pale horn, claw and spire pixels at the silhouette. The brief protects those edges.",
    }
    checks = {}
    for view, art in (("front", FRONT), ("rear", REAR)):
        limits = identity.metric_bands(dict(kit, view=f"creature_{view}", facing=view, boss=True), bands)
        values = identity.measure(art, ART_SCALE, kit["kind"], kit["anatomy"])
        values.update(lateral_axis=identity.lateral_axis(marks[view]), art_scale=ART_SCALE)
        checks[view] = {name: check(value, limits.get(name), reasons.get(name, f"TODO_DESIGN_art_identity_{name}"))
                        for name, value in values.items()}
        checks[view]["fit_scale"] = check(None, None, "")
    checks["rear_consistency"] = {name: check(value, [0, bands["rear_consistency"][name + "_max"]],
                                      "Approved palette-matched paint is locked by the brief. Retain any measured delta for director review.")
                                  for name, value in identity.rear_consistency(FRONT, REAR).items()}
    checks["processed_input_fit_scale"] = record["fit_scale"]
    write(JOB / "review.json", checks)

    encoded = relative(REAR)
    pixel = identity.pixel_digest(rgba(REAR))
    assembly = read(DENSITY / "outputs.json")[encoded]
    registry = read(REGISTRY)
    inventory = next(row for row in registry["entries"] if row["path"] == encoded)
    # Keep the inventory bound to the staged rest until a judge approves the
    # final native sheet. Candidate data can then replace this one row.
    inventory["pixel_sha256"] = pixel
    inventory["metrics"] = dict(sorted(identity.measure(REAR, ART_SCALE).items()))
    write(REGISTRY, registry)
    rest_binding = None
    if assembly["pixel_sha256"] == pixel:
        rest_binding = {
            "registered_source_pixel_sha256": identity.pixel_digest(rgba(SOURCE)),
            "density_parts_pixel_sha256": assembly["parts_pixel_sha256"],
            "native_rest_pixel_sha256": pixel,
        }
    entry = dict(id="tharokh", job_id=kit["job_id"], facing="rear", art_scale=ART_SCALE, boss=True,
                 anatomy=kit["anatomy"], kind=kit["kind"], size_class=kit["size_class"], entry_kind="kit",
                 path=encoded, pixel_sha256=pixel, kit_version=kit["kit_version"],
                 kit_path=relative(JOB/"kit.json"), kit_sha256=digest(JOB/"kit.json"),
                 receipt_path=relative(JOB/"source.md"), receipt_sha256=digest(JOB/"source.md"),
                 sheet_path=relative(sheet), sheet_sha256=digest(sheet),
                 source_path=relative(JOB/"processed.png"), source_pixel_sha256=record["pixel_sha256"],
                 processed_record_sha256=digest(JOB/"processed.json"), raw_sha256=record["raw_sha256"],
                 ref_pixel_sha256={}, post_steps=record["post_steps"], assembly=rest_binding,
                 owner_approval="drr-13 brief and 2026-11-28 tharokh-back-horns inbox",
                 judge={"verdict": "TODO_DESIGN_judge_tharokh_rear"},
                 exceptions=[dict(metric=name, value=item["value"], reason=item["exception_reason"])
                             for name, item in checks["rear"].items() if item["status"] == "FAIL"])
    write(JOB / "candidate_entries.json", [entry])


def repin():
    manifest = read(PINS)
    layout = read(PRODUCTION)
    for path in (PRODUCTION, *sorted(REAR.parent.glob("*.png"))):
        data = path.read_bytes()
        name = relative(path)
        manifest["files"][name] = hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest()
        if path.suffix == ".png":
            image = rgba(path)
            manifest["images"][name] = dict(size=list(image.size), alpha_bounds=list(image.getbbox()))
    anchor = [round(v, 6) for v in layout["joints"]["root"]["position"]]
    profile = manifest["registration"]["tharokh"]
    profile["rear"] = anchor
    profile["height"][1] = round(anchor[1] - rgba(REAR).getbbox()[1], 6)
    write(PINS, manifest)
    print("DRR13 PINS UPDATED rear")


def install_rest(manifest):
    result = read(manifest)
    matches = [Path(row["path"]) for row in result["images"]
               if Path(row["path"]).name == "rear_native_rest.png"]
    if not result.get("ok") or len(matches) != 1:
        raise ValueError("Expected exactly one validated native rear bake")
    pixels = rgba(matches[0])
    if pixels.getchannel("A").tobytes() != rgba(SOURCE).getchannel("A").tobytes():
        raise ValueError("Native rear rest alpha disagrees with approved registration")
    shutil.copyfile(matches[0], REAR)
    set_rest(read(PRODUCTION), PRODUCTION, REAR)
    editable = CASE / read(LAYOUT)["rest_source"]
    shutil.copyfile(matches[0], editable)
    set_rest(read(LAYOUT), LAYOUT, editable)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("stage", "repin", "install-rest", "review"))
    parser.add_argument("--manifest", type=type(OUT))
    args = parser.parse_args()
    if args.action == "stage":
        stage()
    elif args.action == "repin":
        repin()
    elif args.action == "install-rest":
        install_rest(args.manifest)
    else:
        review(read(PRODUCTION))
