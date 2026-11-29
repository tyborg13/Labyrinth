#!/usr/bin/env python3
"""Promote the front closure and bind only Vaeloryx's production records."""
import argparse
import hashlib
from pathlib import Path
import re
import shutil
import sys

from PIL import Image

from build_case import FEET, LAYOUT, SOURCE, UNIT
from process_source import CASE, JOB, ROOT, digest, gate, read, write

sys.path.insert(0, str(ROOT / "tools"))
import art_identity_gate as identity
import process_board_density as density
from pixel_density import metrics, strength

FRONT = UNIT / "front/rest.png"
REAR = UNIT / "rear/rest.png"
CATALOG = ROOT / "assets/art/enemies/vaeloryx.png"
PORTRAIT = ROOT / "assets/art/portraits/vaeloryx.png"
PINS = ROOT / "tests/approved_asset_pins.json"
DENSITY = ROOT / "spec/assets/board_pixel_density"
REGISTRY = ROOT / "spec/art_identity/registry.json"
# Keep these measured crop arguments in sync with build_portrait.gd.
FOCUS = [73, 191]
HEAD_WINDOW = 87
ART_SCALE = 1.82


def relative(path):
    return path.relative_to(ROOT).as_posix()


def floor_anchor(layout):
    points = [layout["landmarks"]["sole_" + foot] for foot in FEET]
    return [round(sum(axis) / len(points), 6) for axis in zip(*points)]


def repin():
    path_list = [UNIT / "front.json", PORTRAIT, CATALOG, *sorted((UNIT / "front").glob("*.png"))]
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
    pins["registration"]["vaeloryx"]["front"] = anchor
    pins["registration"]["vaeloryx"]["height"][0] = anchor[1] - Image.open(FRONT).getbbox()[1]
    write(PINS, pins)
    print("DRR08 PINS UPDATED")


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
    row = next(entry for entry in registry["entries"] if entry["id"] == "vaeloryx")
    row["paths"] = sorted(paths + [path for path in row["paths"] if "/rear/" in path])
    orphan = metrics(Image.open(src_rest))["orphan_share"]
    t = strength(orphan)
    grid = round(t / row["r"], 2)
    row["facings"]["front"] = {"measurement_path": relative(FRONT), "orphan_share": orphan,
                                "t": t, "grid": grid, "mode": "regrid" if grid >= 1.2 else "clean"}
    # Native cleanup treats isolated eye highlights as colour noise. The
    # brief protects the painted face, so retain the registered head texels
    # with the existing exact-source partition.
    head = next(part for part in layout["parts"] if part["name"] == "head")
    mask_path = DENSITY / "sources/vaeloryx_front_head_partition.png"
    mask = Image.new("L", (255, 255))
    mask.paste(Image.open(UNIT / head["file"]).getchannel("A"), tuple(head["offset"]))
    mask.save(mask_path)
    row["source_partitions"] = {
        relative(UNIT / head["file"]): {"mask": {"path": relative(mask_path), "sha256": digest(mask_path)},
                                       "source_offset": head["offset"]}
    }
    write(registry_path, registry)
    density.adopt(paths, force=True)
    for path in paths:
        sidecar = (DENSITY / "sources" / path).with_suffix(".png.import")
        if not sidecar.exists():
            sidecar.write_text('[remap]\n\nimporter="keep"\n')
    output_path = DENSITY / "outputs.json"
    outputs = read(output_path)
    for name in list(outputs):
        if name.startswith(relative(UNIT) + "/front/") and name not in paths:
            del outputs[name]
    for path in paths:
        image, record = density.derive(row, path)
        (ROOT / path).write_bytes(density.png_bytes(image))
        outputs[path] = record
    write(output_path, dict(sorted(outputs.items())))
    # The exact bind silhouette stages every consumer immediately. Native
    # adoption replaces this working rest and certifies the density part digest.
    assembled = Image.new("RGBA", (255, 255))
    for part in sorted(layout["parts"], key=lambda part: part["z_index"]):
        with Image.open(UNIT / part["file"]) as image:
            assembled.alpha_composite(image.convert("RGBA"), tuple(part["offset"]))
    with Image.open(SOURCE) as registration:
        if assembled.getchannel("A").tobytes() != registration.getchannel("A").tobytes():
            raise ValueError("Density treatment changed the registered silhouette")
    assembled.save(FRONT)
    shutil.copyfile(FRONT, CATALOG)
    set_rest_digest(layout)
    x, y = floor_anchor(layout)
    height = y - Image.open(FRONT).getbbox()[1]
    profile = ROOT / "scripts/actor_presentation.gd"
    original = profile.read_text()
    pattern = r'(?m)^(\t"vaeloryx": \{"front": )Vector2\([^)]*\)(, "rear": Vector2\([^)]*\), "height": Vector2\()[^,]+(,.*)$'
    changed, count = re.subn(pattern, lambda m: f"{m[1]}Vector2({x}, {y}){m[2]}{height}{m[3]}", original)
    if count != 1:
        raise ValueError("Expected exactly one Vaeloryx floor profile")
    profile.write_text(changed)
    print(f"DRR08 FRONT STAGED parts={len(paths)} floor=({x}, {y}) height_above_floor={height}")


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
    set_rest_digest(read(UNIT / "front.json"))
    # Bind the capture to the full rig's paint while recording only the
    # front. The historical rear already has its own native rest record.
    entry = next(row for row in density.load_registry()["entries"] if row["id"] == "vaeloryx")
    front = dict(entry, rest_paths={"front": entry["rest_paths"]["front"]})
    density.record_rests([front], read(density.MANIFEST))
    shutil.copyfile(FRONT, CATALOG)
    print("DRR08 FRONT NATIVE REST INSTALLED")


def art_records():
    registry = read(REGISTRY)
    layout = read(LAYOUT)
    rear_layout = read(UNIT / "rear.json")
    landmarks = {
        "front": {side: layout["landmarks"]["sole_claw_fore_" + side] for side in ("far", "near")},
        "rear": {side: rear_layout["joints"]["claw_" + side]["position"]
                 for side in ("far", "near")},
    }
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
        "height_drawn": "The 226–255 band is for single-tile units. Vaeloryx occupies 2×2 and the brief supplies a separate fight-size reference.",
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
          "scope_exception": "Vaeloryx occupies 2×2. The single-tile height band is informational for this adoption.",
          "rear_scope": "Comparison uses unchanged production rear. New rear approval is a separate unit."})
    encoded = relative(FRONT)
    entry = next(row for row in read(DENSITY / "registry.json")["entries"] if row["id"] == "vaeloryx")
    current_parts = density.parts_digest(entry)
    front_pixel = identity.pixel_digest(identity.rgba(FRONT))
    kit_fields = {"id": "vaeloryx", "job_id": kit["job_id"], "kit_path": relative(kit_path),
                  "kit_version": kit["kit_version"], "entry_kind": "kit"}
    proposed = [dict(kit_fields, path=encoded, pixel_sha256=front_pixel, facing="front",
                     anatomy=kit["anatomy"], kind=kit["kind"], size_class=kit["size_class"],
                     art_scale=ART_SCALE, boss=True, exceptions=exceptions,
                     judge={"verdict": "PENDING", "date": "", "note": "Director native inspection pending"},
                     owner_approval="drr-08 brief and six-front showcase records",
                     kit_sha256=digest(kit_path), receipt_path=relative(JOB / "source.md"),
                     receipt_sha256=kit["receipt_sha256"], processed_record_sha256=digest(JOB / "processed.json"),
                     ref_pixel_sha256={}, raw_sha256=record["raw_sha256"], post_steps=[],
                     source_path=relative(JOB / "processed.png"), source_pixel_sha256=record["pixel_sha256"],
                     sheet_path=relative(sheet), sheet_sha256=digest(sheet),
                     assembly={"registered_source_pixel_sha256": identity.pixel_digest(identity.rgba(SOURCE)),
                               "density_parts_pixel_sha256": current_parts,
                               "native_rest_pixel_sha256": front_pixel},
                     landmarks={"lateral_axis": landmarks["front"]}, metrics=front_metrics)]
    # The catalog is an exact derivative. The director records scaled
    # portrait provenance separately because the gate only replays 1:1 crops.
    derivatives = {
        "catalog": {"operation": "copy", "path": relative(CATALOG), "source": encoded,
                    "source_pixel_sha256": front_pixel},
        "portrait": {"operation": "portrait_crop_nearest", "path": relative(PORTRAIT),
                     "source": encoded, "source_pixel_sha256": front_pixel,
                     "pixel_sha256": identity.pixel_digest(identity.rgba(PORTRAIT)),
                     "focus": FOCUS, "source_window": HEAD_WINDOW, "output_size": 128,
                     "gate_status": "recorded_outside_gate_input_digest_and_crop"},
    }
    write(JOB / "derivatives.json", derivatives)
    proposed.append(dict(kit_fields, path=relative(CATALOG), pixel_sha256=front_pixel,
                         derived_from={"operation": "copy", "path": encoded, "pixel_sha256": front_pixel}))
    write(JOB / "candidate_entries.json", proposed)
    by_path = {row["path"]: row for row in proposed}
    # The current gate requires a replayable 1:1 crop before it can bind a
    # complete adoption. Keep the review and candidate records staged.
    for row in registry["entries"]:
        if row["path"] in by_path:
            row["pixel_sha256"] = by_path[row["path"]]["pixel_sha256"]
            row["metrics"] = dict(sorted(identity.measure(ROOT / row["path"], ART_SCALE).items()))
    write(REGISTRY, registry)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("step", choices=("stage", "install-rest", "repin", "art-records"))
    parser.add_argument("--manifest", type=Path)
    args = parser.parse_args()
    if args.step == "stage":
        stage()
    elif args.step == "install-rest":
        install_rest(args.manifest)
    elif args.step == "repin":
        repin()
    else:
        art_records()
