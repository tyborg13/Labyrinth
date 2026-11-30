"""Promote the authored rear and keep its density, identity and pin records in sync."""
import argparse
import hashlib
from pathlib import Path
import re
import shutil

import numpy as np
from PIL import Image

from adopt import ART_SCALE, CASE, FEET, JOB, KEEP_IMPORT, LAYOUT, ROOT, SOURCE, UNIT, digest, gate, read, rgba, write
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


def update_registration(layout, factor):
    anchor = layout["joints"]["root"]["position"]
    height = anchor[1] - rgba(REAR).getbbox()[1]
    text = PRESENTATION.read_text()
    profile = r'(?m)^(\t"zekarion": \{"front": Vector2\([^)]*\), "rear": )Vector2\([^)]*\)(, "height": Vector2\([^,]+, )[^)]+(\), "art_scale": 2\.96)(?:, "rear_scale_factor": [\d.]+)?\},$'
    pair = lambda values: ", ".join(f"{value:.6f}" for value in values)
    text, profiles = re.subn(profile, lambda m: (f'{m[1]}Vector2({pair(anchor)}){m[2]}{height:.6f}'
                                               f'{m[3]}, "rear_scale_factor": {factor:.2f}' + '},'), text)
    start, end, width = capsule(np.asarray([layout["landmarks"][f"sole_{name}"] for name in FEET]))
    line = (f'\t\t"rear": {{"from": Vector2({pair(start)}), "to": Vector2({pair(end)}), '
            f'"half_width": {width:.6f}, "alpha": 0.62}},\n')
    ground = r'(?m)^(\t"zekarion": \{\n\t\t"front": [^\n]+\n)(?:\t\t"rear": [^\n]+\n)?(\t\},)$'
    text, entries = re.subn(ground, lambda m: m[1] + line + m[2], text)
    if profiles != 1 or entries != 1:
        raise ValueError("Zekarion rear floor registration entries were not found")
    PRESENTATION.write_text(text)
    print(f"DRR15 REGISTRATION anchor=({pair(anchor)}) height={height:.6f} half_width={width:.6f} "
          f"board_half_width={width * factor:.6f}", flush=True)


def stage(factor):
    layout = read(LAYOUT)
    registry = read(density.REGISTRY)
    row = next(entry for entry in registry["entries"] if entry["id"] == "zekarion")
    old_rear = {name for name in row["paths"] if "/rear/" in name}
    new_rear = set()
    for part in layout["parts"]:
        src = CASE / part["file"]
        obj = REAR.parent / src.name
        path = relative(obj)
        shutil.copyfile(src, density.SOURCES / path)
        obj.with_suffix(".png.import").write_text(KEEP_IMPORT)
        (density.SOURCES / path).with_suffix(".png.import").write_text(KEEP_IMPORT)
        part["file"] = f"rear/{src.name}"
        new_rear.add(path)
    for mesh in layout["joint_meshes"]:
        mesh["file"] = "rear/" + Path(mesh["file"]).name
    calibration = density.SOURCES / relative(REAR)
    shutil.copyfile(SOURCE, calibration)
    mask = calibration.with_name("drr15_source_mask.png")
    rgba(calibration).getchannel("A").save(mask)
    mask.with_suffix(".png.import").write_text(KEEP_IMPORT)
    mask_binding = dict(path=relative(mask), sha256=digest(mask))
    partitions = row.setdefault("source_partitions", {})
    for path in old_rear:
        partitions.pop(path, None)
    for part in layout["parts"]:
        path = relative(UNIT / part["file"])
        # The gate already processed back-6. Density cleanup otherwise
        # replaces fine painted contrasts on the wings and hind legs.
        partitions[path] = dict(mask=mask_binding, source_offset=part["offset"])
    row["paths"] = sorted(set(row["paths"]) - old_rear | new_rear)
    orphan = metrics(rgba(calibration))["orphan_share"]
    target_grid = strength(orphan)
    # The rear projection has its own density calibration. Front treatment
    # stays bound to the frozen front calibration.
    rear_scale = ART_SCALE * factor
    grid = round(target_grid / rear_scale, 2)
    mode = "regrid" if grid >= 1.2 else "clean"
    row["facings"]["rear"] = dict(measurement_path=relative(REAR), orphan_share=orphan,
                                  t=target_grid, grid=grid, mode=mode, art_scale=rear_scale)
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
        (ROOT / path).write_bytes(density.png_bytes(image))
        outputs[path] = record
        bind.alpha_composite(image, tuple(part["offset"]))
    if bind.tobytes() != rgba(SOURCE).tobytes():
        raise ValueError("Density-treated parts changed the approved rear plate")
    write(density.MANIFEST, dict(sorted(outputs.items())))
    if density.rest_error(row, relative(REAR), outputs):
        # Stage the software assembly while waiting for a native rear receipt.
        REAR.write_bytes(density.png_bytes(bind))
    layout["rest_source"] = "rear/rest.png"
    save_rest_layout(layout, PRODUCTION, REAR)
    update_registration(layout, factor)
    repin()
    review(factor)
    print(f"DRR15 STAGE rear_parts={len(new_rear)} orphan_share={orphan:.6f} mode={mode} grid={grid:.2f}", flush=True)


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
            pins["images"][encoded] = dict(size=list(image.size), alpha_bounds=list(image.getbbox()))
    profile = pins["registration"]["zekarion"]
    profile["rear"] = [round(value, 6) for value in read(PRODUCTION)["joints"]["root"]["position"]]
    profile["height"][1] = round(profile["rear"][1] - rgba(REAR).getbbox()[1], 6)
    write(PINS, pins)
    print("DRR15 PINS UPDATED rear", flush=True)


def review(factor=None):
    if factor is None:
        factor = float(re.search(r'"rear_scale_factor": ([\d.]+)', PRESENTATION.read_text())[1])
    rear_scale = ART_SCALE * factor
    kit = read(JOB / "kit.json")
    record = read(JOB / "processed.json")
    bands = read(REGISTRY.parent / "bands.json")
    landmarks = {}
    for facing in ("front", "rear"):
        marks = read(UNIT / f"{facing}.json")["landmarks"]
        landmarks[facing] = {side: marks[f"sole_claw_{side}"] for side in ("far", "near")}
    write(JOB / "landmarks.json", landmarks)
    sheet = JOB / "review.png"
    gate("sheet", "--front", FRONT, "--rear", REAR, "--kit", JOB / "kit.json",
         "--art-scale", ART_SCALE, "--landmarks", JOB / "landmarks.json", "--out", sheet)

    reasons = {
        "height_drawn": "The round 2 rear scale range and protected front scale do not reach the absolute gate band.",
        "art_scale": "The front uses its approved 2.96 scale and the rear uses the round 2 footprint fallback.",
        "edge_light_share": "The director supplied the paler silhouette edges and protected the paint.",
        "orphan_share": "The supplied pixels include scales and edge accents and are protected by the brief.",
        "thin_rel": "The supplied paint keeps the pointed wing tears, horns and tail taper.",
    }
    def check(value, band, reason):
        status = "INFO" if band is None else "PASS" if identity.in_band(value, band) else "FAIL"
        return dict(value=value, band=band, status=status,
                    **({"exception_reason": reason} if status == "FAIL" else {}))

    checks = {}
    for facing, path in (("front", FRONT), ("rear", REAR), ("preview", JOB / "processed.png")):
        view = "rear" if facing == "preview" else facing
        limits = identity.metric_bands(dict(kit, view=f"creature_{view}", facing=view, boss=True), bands)
        scale = ART_SCALE if facing == "front" else rear_scale
        values = identity.measure(path, scale, kit["kind"], kit["anatomy"])
        values.update(lateral_axis=identity.lateral_axis(landmarks[view]) if facing != "preview" else None,
                      art_scale=scale, fit_scale=record["fit_scale"] if facing == "preview" else None)
        checks[facing] = {name: check(value, limits.get(name) if value is not None else None,
                                    reasons.get(name, f"TODO_DESIGN_art_identity_{name}"))
                          for name, value in values.items()}
    checks["rear_consistency"] = {
        name: check(value, [0, bands["rear_consistency"][name + "_max"]],
                    "The owner-facing palette-matched preview is protected by the brief.")
        for name, value in identity.rear_consistency(FRONT, REAR).items()
    }
    write(JOB / "review.json", checks)
    for facing, rows in checks.items():
        for name, item in rows.items():
            print(f"DRR15 ART {facing} {name}={item['value']} {item['status']}", flush=True)

    pixel = identity.pixel_digest(rgba(REAR))
    encoded = relative(REAR)
    registry = read(REGISTRY)
    entry = next(item for item in registry["entries"] if item["path"] == encoded)
    # Bind the inventory to the staged rear. Certification stays with the owner.
    entry.update(pixel_sha256=pixel, art_scale=rear_scale,
                 metrics=dict(sorted(identity.measure(REAR, rear_scale).items())))
    write(REGISTRY, registry)
    assembly = read(density.MANIFEST)[encoded]
    candidate = dict(
        id="zekarion", job_id=kit["job_id"], facing="rear", art_scale=rear_scale, boss=True,
        anatomy=kit["anatomy"], kind=kit["kind"], size_class=kit["size_class"], entry_kind="kit",
        path=encoded, pixel_sha256=pixel, kit_version=kit["kit_version"],
        kit_path=relative(JOB/"kit.json"), kit_sha256=digest(JOB/"kit.json"),
        receipt_path=relative(JOB/"source.md"), receipt_sha256=digest(JOB/"source.md"),
        sheet_path=relative(sheet), sheet_sha256=digest(sheet),
        source_path=relative(JOB/"processed.png"), source_pixel_sha256=record["pixel_sha256"],
        processed_record_sha256=digest(JOB/"processed.json"), raw_sha256=record["raw_sha256"],
        ref_pixel_sha256={}, post_steps=record["post_steps"], assembly=None,
        owner_approval="TODO_DESIGN_zekarion_rear_owner_verdict",
        judge={"verdict": "TODO_DESIGN_zekarion_rear_judge"},
        exceptions=[dict(metric=name, value=item["value"], reason=item["exception_reason"])
                    for name, item in checks["rear"].items() if item["status"] == "FAIL"])
    density_entry = next(item for item in read(density.REGISTRY)["entries"] if item["id"] == "zekarion")
    if not density.rest_error(density_entry, encoded, {encoded: assembly}):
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
    parser.add_argument("step", choices=("repin", "review", "install-rest"))
    parser.add_argument("--manifest", type=Path)
    args = parser.parse_args()
    if args.step == "install-rest":
        install_rest(args.manifest)
    elif args.step == "repin":
        repin()
    else:
        review()
