"""Promote the authored rear and keep its density, identity and pin records in sync."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys

import numpy as np
from PIL import Image

from adopt import FRONT_ART_SCALE, CASE, LEGS, JOB, KEEP_IMPORT, LAYOUT, ROOT, SOURCE, UNIT, gate, digest, read, rgba, write
from contacts import capsule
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
    anchor = layout["floor_anchor"]
    height = anchor[1] - rgba(REAR).getbbox()[1]
    text = PRESENTATION.read_text()
    profile = r'(?m)^(\t"noctyrax": \{"front": Vector2\([^)]*\), "rear": )Vector2\([^)]*\)(, "height": Vector2\([^,]+, )[^)]+\)(?:, "rear_scale_ratio": [^}]+)?\},$'
    pair = lambda values: ", ".join(f"{value:.6f}" for value in values)
    def profile_line(match):
        return (f'{match[1]}Vector2({pair(anchor)}){match[2]}{height:.6f}), '
                f'"rear_scale_ratio": {layout["rear_scale_ratio"]:.12f}}},')

    text, profiles = re.subn(profile, profile_line, text)
    start, end, width = capsule(np.asarray([layout["landmarks"][f"sole_{leg}"] for leg in LEGS]))
    line = (f'\t\t"rear": {{"from": Vector2({pair(start)}), "to": Vector2({pair(end)}), '
            f'"half_width": {width:.6f}, "alpha": 0.62}},\n')
    ground = r'(?m)^(\t"noctyrax": \{\n\t\t"front": [^\n]+\n)(?:\t\t"rear": [^\n]+\n)?(\t\},)$'
    text, entries = re.subn(ground, lambda m: m[1] + line + m[2], text)
    if profiles != 1 or entries != 1:
        raise ValueError("Noctyrax rear floor registration entries were not found")
    PRESENTATION.write_text(text)
    print(f"DRR18 REGISTRATION anchor=({pair(anchor)}) height={height:.6f} half_width={width:.6f}", flush=True)


def rear_density_settings(calibration, scale):
    orphan = metrics(rgba(calibration))["orphan_share"]
    target_grid = strength(orphan)
    grid = round(target_grid / scale, 2)
    mode = "regrid" if grid >= 1.2 else "clean"
    return dict(measurement_path=relative(REAR), orphan_share=orphan, t=target_grid, grid=grid,
                mode=mode, art_scale=scale)


def rear_density_entry(row):
    """Rear-only input for recording this adoption's native rest."""
    paths = [path for path in row["paths"] if Path(path).parent == Path(relative(REAR.parent))]
    return dict(row, paths=paths, rest_paths={"rear": row["rest_paths"]["rear"]},
                source_partitions={path: row["source_partitions"][path]
                                   for path in paths if path in row["source_partitions"]})


def record_rear_rest():
    registry = read(density.REGISTRY)
    row = next(entry for entry in registry["entries"] if entry["id"] == "noctyrax")
    density.record_rests([rear_density_entry(row)], read(density.MANIFEST))


def check_density(staged):
    registry = density.load_registry()
    row = next(entry for entry in registry["entries"] if entry["id"] == "noctyrax")
    outputs = read(density.MANIFEST)
    rear = rear_density_entry(row)
    errors = density.paint_errors([row], outputs)
    if not staged:
        errors += density.rest_errors([rear], outputs)
    front = relative(FRONT)
    base_front = subprocess.check_output(
        ["git", "show", "d4397ee6a:" + relative(density.MANIFEST)], cwd=ROOT, text=True)
    if outputs[front] != json.loads(base_front)[front] or identity.pixel_digest(rgba(FRONT)) != outputs[front]["pixel_sha256"]:
        errors.append("Certified front rest receipt or pixels changed")
    if errors:
        raise ValueError("\n".join(errors))
    result = subprocess.run([sys.executable, "tools/process_board_density.py", "--check", "--only", "noctyrax"],
                            cwd=ROOT, capture_output=True, text=True)
    print(result.stdout + result.stderr, end="")
    known = {f"rest rebake needed: {front}: rig part pixels changed since recorded rebake"}
    if staged:
        known.update(f"rest rebake needed: {relative(REAR)}: {detail}" for detail in
                     ("rest pixels changed since recorded rebake", "rig part pixels changed since recorded rebake"))
    else:
        known.add(f"rest rebake needed: {relative(REAR)}: rig part pixels changed since recorded rebake")
    observed = set((result.stdout + result.stderr).splitlines())
    if result.returncode and (not observed or observed - known):
        raise ValueError("Unexpected density checker failure")
    print("DRR18 DENSITY paint=PASS front_certificate=UNCHANGED rear_binding=" + ("STAGED" if staged else "NATIVE"))
    if result.returncode:
        print("DRR18 DENSITY combined_checker=FAIL (shared part digest spans both facings)")


def stage():
    layout = read(LAYOUT)
    registry = read(density.REGISTRY)
    row = next(entry for entry in registry["entries"] if entry["id"] == "noctyrax")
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
    settings = rear_density_settings(calibration, FRONT_ART_SCALE * layout["rear_scale_ratio"])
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
    print(f"DRR18 STAGE rear_parts={len(new_rear)} orphan_share={settings['orphan_share']:.6f} "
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
    profile = pins["registration"]["noctyrax"]
    profile["rear"] = [round(value, 6) for value in read(PRODUCTION)["floor_anchor"]]
    profile["height"][1] = round(profile["rear"][1] - rgba(REAR).getbbox()[1], 6)
    # Keep the Noctyrax rear entries together without reordering other pins.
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
    print("DRR18 PINS UPDATED rear", flush=True)


def review():
    kit = read(JOB / "kit.json")
    record = read(JOB / "processed.json")
    bands = read(REGISTRY.parent / "bands.json")
    scale = FRONT_ART_SCALE * read(PRODUCTION)["rear_scale_ratio"]
    landmarks = {}
    for facing in ("front", "rear"):
        marks = read(UNIT / f"{facing}.json")["landmarks"]
        landmarks[facing] = {side: marks[f"sole_fore_{side}"] for side in ("far", "near")}
    write(JOB / "landmarks.json", landmarks)
    registry = read(REGISTRY)
    front_row = next(item for item in registry["entries"] if item["path"] == relative(FRONT))

    def check(value, band, reason=None):
        status = "INFO" if band is None else "PASS" if identity.in_band(value, band) else "EXCEPT" if reason else "FAIL"
        return dict(value=value, band=band, status=status,
                    **({"exception_reason": reason} if status == "EXCEPT" else {}))

    checks = {}
    for facing, path, art_scale in (("front", FRONT, FRONT_ART_SCALE), ("rear", REAR, scale)):
        limits = identity.metric_bands(dict(kit, view=f"creature_{facing}", facing=facing, boss=True), bands)
        values = identity.measure(path, art_scale, kit["kind"], kit["anatomy"])
        values.update(lateral_axis=identity.lateral_axis(landmarks[facing]), art_scale=art_scale)
        reasons = {"height_drawn": "Noctyrax occupies 2×2 tiles. The brief specifies the front-relative height cap for this boss."}
        if facing == "front":
            reasons = {row["metric"]: row["reason"] for row in front_row["exceptions"]}
        checks[facing] = {name: check(value, limits.get(name), reasons.get(name))
                          for name, value in values.items()}
    checks["rear_consistency"] = {
        name: check(value, [0, bands["rear_consistency"][name + "_max"]])
        for name, value in identity.rear_consistency(FRONT, REAR).items()
    }
    write(JOB / "review.json", checks)
    for facing, rows in checks.items():
        for name, item in rows.items():
            print(f"DRR18 ART {facing} {name}={item['value']} {item['status']}", flush=True)

    # The gate CLI draws both views at one common scale. Keep that sheet as the
    # source comparison and attach the actual per-facing board metrics above.
    sheet = JOB / "review.png"
    gate("sheet", "--front", FRONT, "--rear", REAR, "--kit", JOB / "kit.json",
         "--landmarks", JOB / "landmarks.json", "--art-scale", FRONT_ART_SCALE, "--out", sheet)
    from review_sheet import make_sheet
    provenance = ["kit_version " + kit["kit_version"], "front pixels " + identity.pixel_digest(rgba(FRONT)),
                  "rear pixels " + identity.pixel_digest(rgba(REAR)),
                  "source receipt sha256 " + kit["receipt_sha256"]]
    anchors = {facing: read(UNIT / f"{facing}.json")["joints"]["body"]["position"] for facing in ("front", "rear")}
    make_sheet(FRONT, REAR, kit, landmarks, checks, anchors, ROOT, JOB / "board_review.png", provenance)
    for path in JOB.glob("*.png"):
        path.with_suffix(".png.import").write_text(KEEP_IMPORT)
    print(f"ART IDENTITY SHEET: {sheet}")

    pixel = identity.pixel_digest(rgba(REAR))
    encoded = relative(REAR)
    entry = next(item for item in registry["entries"] if item["path"] == encoded)
    # The verified inventory tracks staged rests. The candidate becomes a kit
    # entry once the owner approves the native adoption and the judge signs.
    entry.update(pixel_sha256=pixel, art_scale=scale, facing="rear",
                 metrics=dict(sorted(identity.measure(REAR, scale).items())))
    write(REGISTRY, registry)
    assembly = read(density.MANIFEST).get(encoded, {})
    candidate = dict(
        id="noctyrax", job_id=kit["job_id"], facing="rear", art_scale=scale, boss=True,
        anatomy=kit["anatomy"], kind=kit["kind"], size_class=kit["size_class"], entry_kind="kit",
        path=encoded, pixel_sha256=pixel, kit_version=kit["kit_version"],
        kit_path=relative(JOB/"kit.json"), kit_sha256=digest(JOB/"kit.json"),
        receipt_path=relative(JOB/"source.md"), receipt_sha256=digest(JOB/"source.md"),
        sheet_path=relative(sheet), sheet_sha256=digest(sheet),
        source_path=relative(JOB/"processed.png"), source_pixel_sha256=record["pixel_sha256"],
        processed_record_sha256=digest(JOB/"processed.json"),
        ref_pixel_sha256={}, post_steps=record.get("post_steps", []), assembly=None,
        owner_approval="TODO_DESIGN_noctyrax_rear_owner_verdict",
        judge={"verdict": "TODO_DESIGN_noctyrax_rear_judge"},
        exceptions=[dict(metric=name, value=item["value"], reason=item["exception_reason"])
                    for name, item in checks["rear"].items() if item["status"] == "EXCEPT"])
    raw_key = "raw_pixel_sha256" if "raw_steps" in kit else "raw_sha256"
    candidate[raw_key] = record[raw_key]
    if assembly.get("pixel_sha256") == pixel:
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
    editable_rest = CASE / read(LAYOUT)["rest_source"]
    shutil.copyfile(paths[0], editable_rest)
    save_rest_layout(read(LAYOUT), LAYOUT, editable_rest)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("step", choices=("repin", "review", "install-rest", "record-rear-rest", "check-density"))
    parser.add_argument("--manifest", type=Path)
    parser.add_argument("--staged", action="store_true")
    args = parser.parse_args()
    if args.step == "install-rest":
        install_rest(args.manifest)
    elif args.step == "repin":
        repin()
    elif args.step == "record-rear-rest":
        record_rear_rest()
    elif args.step == "check-density":
        check_density(args.staged)
    else:
        review()
