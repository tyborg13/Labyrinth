"""Promote the authored rear and keep its density, identity and pin records in sync."""
import argparse
import hashlib
from pathlib import Path
import re
import shutil

import numpy as np
from PIL import Image

from adopt import FRONT_ART_SCALE, REAR_ART_SCALE, CASE, FEET, JOB, KEEP_IMPORT, LAYOUT, ROOT, SOURCE, UNIT, digest, read, rgba, write
from review_sheet import make_sheet
from footprint import capsule
import art_identity_gate as identity
import process_board_density as density
from pixel_density import metrics, strength

FRONT = UNIT / "front/rest.png"
REAR = UNIT / "rear/rest.png"
PRODUCTION = UNIT / "rear.json"
PINS = ROOT / "tests/approved_asset_pins.json"
REGISTRY = ROOT / "spec/art_identity/registry.json"
PRESENTATION = ROOT / "scripts/actor_presentation.gd"


def relative(path):
    return path.relative_to(ROOT).as_posix()


def save_rest_layout(layout, path, rest):
    layout["rest_source_sha256"] = digest(rest)
    write(path, layout)


def update_registration(layout):
    anchor = layout["joints"]["root"]["position"]
    height = anchor[1] - rgba(REAR).getbbox()[1]
    text = PRESENTATION.read_text()
    profile = r'(?m)^(\t"vaeloryx": \{"front": Vector2\([^)]*\), "rear": )Vector2\([^)]*\)(, "height": Vector2\([^,]+, )[^)]+\)(?:, "rear_scale_ratio": [^}]+)?\},$'
    pair = lambda values: ", ".join(f"{value:.6f}" for value in values)
    def profile_line(match):
        return (f'{match[1]}Vector2({pair(anchor)}){match[2]}{height:.6f}), '
                f'"rear_scale_ratio": {REAR_ART_SCALE} / {FRONT_ART_SCALE}}},')

    text, profiles = re.subn(profile, profile_line, text)
    start, end, width = capsule(np.asarray([layout["landmarks"][f"sole_{name}"] for name in FEET]))
    line = (f'\t\t"rear": {{"from": Vector2({pair(start)}), "to": Vector2({pair(end)}), '
            f'"half_width": {width:.6f}, "alpha": 0.62}},\n')
    ground = r'(?m)^(\t"vaeloryx": \{\n\t\t"front": [^\n]+\n)(?:\t\t"rear": [^\n]+\n)?(\t\},)$'
    text, entries = re.subn(ground, lambda m: m[1] + line + m[2], text)
    if profiles != 1 or entries != 1:
        raise ValueError("Vaeloryx rear floor registration entries were not found")
    PRESENTATION.write_text(text)
    print(f"DRR16 REGISTRATION anchor=({pair(anchor)}) height={height:.6f} half_width={width:.6f}", flush=True)


def rear_density_settings(calibration):
    orphan = metrics(rgba(calibration))["orphan_share"]
    target_grid = strength(orphan)
    grid = round(target_grid / REAR_ART_SCALE, 2)
    mode = "regrid" if grid >= 1.2 else "clean"
    return dict(measurement_path=relative(REAR), orphan_share=orphan, t=target_grid, grid=grid,
                mode=mode, art_scale=REAR_ART_SCALE)


def rear_density_entry(row):
    """Rear-only input for recording this adoption's native rest."""
    paths = [path for path in row["paths"] if Path(path).parent == Path(relative(REAR.parent))]
    return dict(row, paths=paths, rest_paths={"rear": row["rest_paths"]["rear"]},
                source_partitions={path: row["source_partitions"][path]
                                   for path in paths if path in row["source_partitions"]})


def record_rear_rest():
    registry = read(density.REGISTRY)
    row = next(entry for entry in registry["entries"] if entry["id"] == "vaeloryx")
    density.record_rests([rear_density_entry(row)], read(density.MANIFEST))


def refresh_scale():
    # Retain the native rest the director already captured. This change is
    # board-space scaling only. Verify the old rest binding before recording.
    registry = read(density.REGISTRY)
    row = next(entry for entry in registry["entries"] if entry["id"] == "vaeloryx")
    outputs = read(density.MANIFEST)
    stale = density.rest_errors([rear_density_entry(row)], outputs)
    if stale:
        raise ValueError("\n".join(stale))
    settings = rear_density_settings(density.SOURCES / relative(REAR))
    row["facings"]["rear"] = settings
    for path in row["paths"]:
        if "/rear/" in path:
            image, record = density.derive(row, path)
            if not density.same_pixels(ROOT / path, image):
                raise ValueError(f"Scale change would alter approved pixels: {path}")
            outputs[path] = record
    update_registration(read(PRODUCTION))
    write(density.REGISTRY, registry)
    density.record_rests([rear_density_entry(row)], outputs)
    review()
    print(f"DRR16 DENSITY rear_scale={REAR_ART_SCALE} grid={settings['grid']:.2f} native_rest=retained")


def stage():
    layout = read(LAYOUT)
    registry = read(density.REGISTRY)
    row = next(entry for entry in registry["entries"] if entry["id"] == "vaeloryx")
    old_rear = {name for name in row["paths"] if "/rear/" in name}
    new_rear = set()
    mask = JOB / "source_partition_mask.png"
    rgba(SOURCE).getchannel("A").save(mask)
    mask_binding = dict(path=relative(mask), sha256=digest(mask))
    partitions = row.setdefault("source_partitions", {})
    for path in old_rear:
        partitions.pop(path, None)
    for part in layout["parts"]:
        src = CASE / part["file"]
        obj = REAR.parent / src.name
        path = relative(obj)
        shutil.copyfile(src, density.SOURCES / path)
        obj.with_suffix(".png.import").write_text(KEEP_IMPORT)
        (density.SOURCES / path).with_suffix(".png.import").write_text(KEEP_IMPORT)
        part["file"] = f"rear/{src.name}"
        new_rear.add(path)
        # The gate has already treated this protected painting. Apply the
        # existing exact-source partition over its complete painted support.
        partitions[path] = dict(mask=mask_binding, source_offset=part["offset"])
    for mesh in layout["joint_meshes"]:
        mesh["file"] = "rear/" + Path(mesh["file"]).name
    calibration = density.SOURCES / relative(REAR)
    shutil.copyfile(SOURCE, calibration)
    row["paths"] = sorted(set(row["paths"]) - old_rear | new_rear)
    settings = rear_density_settings(calibration)
    row["facings"]["rear"] = settings
    write(density.REGISTRY, registry)

    outputs = read(density.MANIFEST)
    for path in sorted(old_rear - new_rear):
        (ROOT / path).unlink(missing_ok=True)
        (ROOT / path).with_suffix(".png.import").unlink(missing_ok=True)
        (density.SOURCES / path).unlink(missing_ok=True)
        (density.SOURCES / path).with_suffix(".png.import").unlink(missing_ok=True)
        outputs.pop(path, None)
    bind = Image.new("RGBA", (255, 255))
    for part in sorted(layout["parts"], key=lambda item: item["z_index"]):
        path = relative(UNIT / part["file"])
        image, record = density.derive(row, path)
        if image.tobytes() != rgba(density.SOURCES / path).tobytes():
            raise ValueError(f"Protected gate paint changed: {path}")
        (ROOT / path).write_bytes(density.png_bytes(image))
        outputs[path] = record
        bind.alpha_composite(image, tuple(part["offset"]))
    if bind.tobytes() != rgba(SOURCE).tobytes():
        raise ValueError("Production bind changed registered rear paint")
    write(density.MANIFEST, dict(sorted(outputs.items())))
    # Stage a usable bind. Native adoption binds both rest receipts after readback.
    REAR.write_bytes(density.png_bytes(bind))
    layout["rest_source"] = "rear/rest.png"
    save_rest_layout(layout, PRODUCTION, REAR)
    update_registration(layout)
    repin()
    review()
    print(f"DRR16 STAGE rear_parts={len(new_rear)} orphan_share={settings['orphan_share']:.6f} "
          f"mode={settings['mode']} grid={settings['grid']:.2f} partition=exact_source", flush=True)


def repin():
    pins = read(PINS)
    prefix = relative(REAR.parent) + "/"
    rear_paths = {relative(path) for path in REAR.parent.glob("*.png")}
    for field in ("files", "images"):
        pins[field] = {path: data for path, data in pins[field].items()
                       if not path.startswith(prefix) or path in rear_paths}
    for path in (PRODUCTION, *sorted(REAR.parent.glob("*.png"))):
        data = path.read_bytes()
        encoded = relative(path)
        pins["files"][encoded] = hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest()
        if path.suffix == ".png":
            image = rgba(path)
            pins["images"][encoded] = dict(alpha_bounds=list(image.getbbox()), size=list(image.size))
    profile = pins["registration"]["vaeloryx"]
    profile["rear"] = [round(value, 6) for value in read(PRODUCTION)["joints"]["root"]["position"]]
    profile["height"][1] = round(profile["rear"][1] - rgba(REAR).getbbox()[1], 6)
    # Keep the Vaeloryx rear entries together without reordering other pins.
    for key, first in (("files", relative(PRODUCTION)), ("images", prefix)):
        rows = pins[key]
        rear = {name: val for name, val in rows.items() if name == first or name.startswith(prefix)}
        ordered = {}
        for name, val in rows.items():
            if name in rear:
                if not set(ordered).intersection(rear):
                    ordered.update(sorted(rear.items()))
            else:
                ordered[name] = val
        pins[key] = ordered
    write(PINS, pins)
    print("DRR16 PINS UPDATED rear", flush=True)


def review():
    kit = read(JOB / "kit.json")
    record = read(JOB / "processed.json")
    bands = read(REGISTRY.parent / "bands.json")
    landmarks = {}
    for facing in ("front", "rear"):
        marks = read(UNIT / f"{facing}.json")["landmarks"]
        landmarks[facing] = {side: marks[f"sole_claw_fore_{side}"] for side in ("far", "near")}
    write(JOB / "landmarks.json", landmarks)
    sheet = JOB / "review.png"
    registry = read(REGISTRY)
    front_row = next(item for item in registry["entries"] if item["path"] == relative(FRONT))
    rear_exception = ("Vaeloryx's pale bone wing-fingers and spines are part of his identity. "
                      "The approved front carries the same exception at 0.2592, so the rear's lower share is consistent with it.")

    def check(value, band, reason=None):
        status = "INFO" if band is None else "PASS" if identity.in_band(value, band) else "EXCEPT" if reason else "FAIL"
        return dict(value=value, band=band, status=status,
                    **({"exception_reason": reason} if status == "EXCEPT" else {}))

    checks = {}
    for facing, path in (("front", FRONT), ("rear", REAR), ("preview", JOB / "processed.png")):
        view = "rear" if facing == "preview" else facing
        scale = FRONT_ART_SCALE if view == "front" else REAR_ART_SCALE
        limits = identity.metric_bands(dict(kit, view=f"creature_{view}", facing=view, boss=True), bands)
        values = identity.measure(path, scale, kit["kind"], kit["anatomy"])
        values.update(lateral_axis=identity.lateral_axis(landmarks[view]) if facing != "preview" else None,
                      art_scale=scale, fit_scale=record["fit_scale"] if facing == "preview" else None)
        reasons = {"edge_light_share": rear_exception} if view == "rear" else {
            item["metric"]: item["reason"] for item in front_row["exceptions"]
            if item["value"] == values.get(item["metric"])
        }
        checks[facing] = {name: check(value, limits.get(name) if value is not None else None, reasons.get(name))
                          for name, value in values.items()}
    checks["rear_consistency"] = {
        name: check(value, [0, bands["rear_consistency"][name + "_max"]])
        for name, value in identity.rear_consistency(FRONT, REAR).items()
    }
    write(JOB / "review.json", checks)
    for facing, rows in checks.items():
        for name, item in rows.items():
            print(f"DRR16 ART {facing} {name}={item['value']} {item['status']}", flush=True)

    pixel = identity.pixel_digest(rgba(REAR))
    encoded = relative(REAR)
    anchors = {facing: read(UNIT / f"{facing}.json")["floor_anchor"] for facing in ("front", "rear")}
    provenance = ["kit_version " + kit["kit_version"], "front pixels " + identity.pixel_digest(rgba(FRONT)),
                  "rear pixels " + pixel, "kit file sha256 " + digest(JOB / "kit.json"),
                  "source receipt sha256 " + kit["receipt_sha256"]]
    make_sheet(FRONT, REAR, kit, landmarks, checks, anchors, ROOT, sheet, provenance)
    print(f"ART IDENTITY SHEET: {sheet}")
    density_records = read(density.MANIFEST)
    entry = next(item for item in registry["entries"] if item["path"] == encoded)
    # Bind the inventory to the staged rear. Certification stays with the owner.
    entry.update(pixel_sha256=pixel, art_scale=REAR_ART_SCALE,
                 metrics=dict(sorted(identity.measure(REAR, REAR_ART_SCALE).items())))
    write(REGISTRY, registry)
    assembly = density_records[encoded]
    candidate = dict(
        id="vaeloryx", job_id=kit["job_id"], facing="rear", art_scale=REAR_ART_SCALE, boss=True,
        anatomy=kit["anatomy"], kind=kit["kind"], size_class=kit["size_class"], entry_kind="kit",
        path=encoded, pixel_sha256=pixel, kit_version=kit["kit_version"],
        kit_path=relative(JOB/"kit.json"), kit_sha256=digest(JOB/"kit.json"),
        receipt_path=relative(JOB/"source.md"), receipt_sha256=digest(JOB/"source.md"),
        sheet_path=relative(sheet), sheet_sha256=digest(sheet),
        source_path=relative(JOB/"processed.png"), source_pixel_sha256=record["pixel_sha256"],
        processed_record_sha256=digest(JOB/"processed.json"),
        ref_pixel_sha256={}, post_steps=record["post_steps"], assembly=None,
        owner_approval="TODO_DESIGN_vaeloryx_rear_owner_verdict",
        judge={"verdict": "TODO_DESIGN_vaeloryx_rear_judge"},
        exceptions=[dict(metric=name, value=item["value"], reason=item["exception_reason"])
                    for name, item in checks["rear"].items() if item["status"] == "EXCEPT"])
    raw_key = "raw_pixel_sha256" if "raw_steps" in kit else "raw_sha256"
    candidate[raw_key] = record[raw_key]
    if assembly["pixel_sha256"] == pixel:
        candidate["assembly"] = {
            "registered_source_pixel_sha256": identity.pixel_digest(rgba(SOURCE)),
            "density_parts_pixel_sha256": assembly["parts_pixel_sha256"],
            "native_rest_pixel_sha256": pixel,
        }
    write(JOB / "candidate_entries.json", [candidate])


def install_rest(manifest):
    proof = read(manifest)
    paths = [Path(row["path"]) for row in proof["images"] if Path(row["path"]).name == "rear_native_rest.png"]
    if not proof["ok"] or len(paths) != 1:
        raise ValueError("Expected exactly one validated native rear rest")
    if rgba(paths[0]).getchannel("A").tobytes() != rgba(SOURCE).getchannel("A").tobytes():
        raise ValueError("Native rear rest alpha disagrees with registered source")
    shutil.copyfile(paths[0], REAR)
    save_rest_layout(read(PRODUCTION), PRODUCTION, REAR)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("step", choices=("repin", "review", "install-rest", "refresh-scale", "record-rear-rest"))
    parser.add_argument("--manifest", type=Path)
    args = parser.parse_args()
    if args.step == "install-rest":
        install_rest(args.manifest)
    elif args.step == "repin":
        repin()
    elif args.step == "refresh-scale":
        refresh_scale()
    elif args.step == "record-rear-rest":
        record_rear_rest()
    else:
        review()
