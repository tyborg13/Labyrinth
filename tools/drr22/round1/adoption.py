"""Refresh the Vaeloryx adoption records and install a verified native rear rest."""
import argparse
import hashlib
import json
import shutil
from pathlib import Path

from recut import FRONT, PRODUCTION, REST, SCALE_RATIO, UNIT, density
from source import JOB, KIT, ROOT, gate, read, relative, sha, write
from review_sheet import make_sheet

REGISTRY = ROOT / "spec/art_identity/registry.json"
PINS = ROOT / "tests/approved_asset_pins.json"
SCALE = 2.55
APPROVAL = "vaeloryx-head-rig"
REASON = ("The 226–255 band is for single-tile units. Vaeloryx occupies 2×2; the owner's vaeloryx-head-rig "
          "verdict asks for him to be bigger than the player, and the director's size ladder puts him at about 1.7× the hero.")
REAR_LIGHT_REASON = ("Vaeloryx's pale bone wing-fingers and spines are part of his identity. "
                     "The approved front carries the same exception at 0.2592.")


def height_exception(value):
    return dict(metric="height_drawn", value=value, reason=REASON, approval=APPROVAL)


def refresh_front(registry, density_records):
    candidate = JOB.parent / "front/candidate_entries.json"
    rows = read(candidate)
    front = next(row for row in rows if row["path"] == relative(FRONT))
    height = gate.measure(FRONT, SCALE)["height_drawn"]
    front["art_scale"] = SCALE
    front["metrics"].update(art_scale=SCALE, height_drawn=height)
    front["exceptions"] = [row for row in front["exceptions"] if row["metric"] != "height_drawn"] + [height_exception(height)]
    # The front PNG, kit, review and painted-part records retain their
    # certificate. Only the combined parts binding changes after native rear.
    front["assembly"]["density_parts_pixel_sha256"] = density_records[relative(FRONT)]["parts_pixel_sha256"]
    write(candidate, rows)
    index = next(i for i, row in enumerate(registry["entries"]) if row["path"] == relative(FRONT))
    registry["entries"][index] = front
    return front


def review_rear(registry, front, density_records):
    kit = read(KIT)
    record = read(JOB / "processed.json")
    bands = read(REGISTRY.parent / "bands.json")
    rear_scale = SCALE * SCALE_RATIO
    paths = {"front": FRONT, "rear": REST}
    layouts = {view: read(UNIT / (view + ".json")) for view in paths}
    anchors = {view: layout["floor_anchor"] for view, layout in layouts.items()}
    landmarks = {view: {side: layout["landmarks"][f"sole_claw_fore_{side}"] for side in ("far", "near")}
                 for view, layout in layouts.items()}
    write(JOB / "landmarks.json", landmarks)
    measured = gate.measure(REST, rear_scale, kit["kind"], kit["anatomy"])
    exceptions = [height_exception(measured["height_drawn"])]
    # The shared coverage map currently applies the catalog front scale to
    # rig rests. Bind that measurement as well for eventual rear certification.
    catalog_height = gate.measure(REST, SCALE, kit["kind"], kit["anatomy"])["height_drawn"]
    exceptions.append(height_exception(catalog_height))
    exceptions.append(dict(metric="edge_light_share", value=measured["edge_light_share"], reason=REAR_LIGHT_REASON))
    checks = {}
    for view, path in paths.items():
        scale = SCALE if view == "front" else rear_scale
        values = gate.measure(path, scale, kit["kind"], kit["anatomy"])
        values.update(lateral_axis=gate.lateral_axis(landmarks[view]), art_scale=scale)
        limits = gate.metric_bands(dict(kit, view=f"creature_{view}", facing=view, boss=True), bands)
        reasons = {item["metric"]: item["reason"] for item in (front["exceptions"] if view == "front" else exceptions)
                   if item["value"] == values.get(item["metric"])}
        checks[view] = {name: check(value, limits.get(name), reasons.get(name)) for name, value in values.items()}
    checks["rear_consistency"] = {name: check(value, [0, bands["rear_consistency"][name + "_max"]])
                                  for name, value in gate.rear_consistency(FRONT, REST).items()}
    write(JOB / "review.json", checks)
    sheet = JOB / "review.png"
    pixel = gate.pixel_digest(gate.rgba(REST))
    provenance = ["kit_version " + kit["kit_version"], "front pixels " + front["pixel_sha256"],
                  "rear pixels " + pixel, "kit file sha256 " + sha(KIT),
                  "source receipt sha256 " + kit["receipt_sha256"]]
    make_sheet(FRONT, REST, kit, landmarks, checks, anchors, ROOT, sheet, provenance)
    assembly = density_records[relative(REST)]
    candidate_path = JOB / "candidate_entries.json"
    candidate = read(candidate_path)[0]
    candidate.update(art_scale=rear_scale, pixel_sha256=pixel, kit_version=kit["kit_version"],
                     kit_sha256=sha(KIT), receipt_sha256=kit["receipt_sha256"],
                     sheet_sha256=sha(sheet), source_pixel_sha256=record["pixel_sha256"],
                     processed_record_sha256=sha(JOB / "processed.json"), raw_pixel_sha256=record["raw_pixel_sha256"],
                     post_steps=record["post_steps"], exceptions=exceptions, metrics=measured, assembly=None)
    if assembly["pixel_sha256"] == pixel:
        candidate["assembly"] = {
            "registered_source_pixel_sha256": gate.pixel_digest(gate.rgba(density.SOURCES / relative(REST))),
            "density_parts_pixel_sha256": assembly["parts_pixel_sha256"],
            "native_rest_pixel_sha256": pixel,
        }
    write(candidate_path, [candidate])
    entry = next(row for row in registry["entries"] if row["path"] == relative(REST))
    # Retain the rear's existing inventory status pending director inspection.
    provenance_keys = ("kit_path", "kit_version", "kit_sha256", "receipt_path", "receipt_sha256",
                       "sheet_path", "sheet_sha256", "source_path", "source_pixel_sha256",
                       "processed_record_sha256", "raw_pixel_sha256", "post_steps", "assembly")
    entry.update({key: candidate[key] for key in provenance_keys})
    entry.update(art_scale=rear_scale, pixel_sha256=pixel, metrics=measured, exceptions=exceptions)
    print(f"DRR22 FOOT REVIEW sheet={relative(sheet)} rear_height={measured['height_drawn']:.6f} "
          f"catalog_gate_height={catalog_height:.6f} native_rest_bound={str(candidate['assembly'] is not None).lower()}")


def check(value, band, reason=None):
    status = "INFO" if band is None else "PASS" if gate.in_band(value, band) else "EXCEPT" if reason else "FAIL"
    return dict(value=value, band=band, status=status,
                **({"exception_reason": reason} if status == "EXCEPT" else {}))


def repin():
    pins = read(PINS)
    layout = read(PRODUCTION)
    scoped = [PRODUCTION, *(UNIT / row["file"] for row in layout["parts"]), REST]
    for path in scoped:
        name = relative(path)
        data = path.read_bytes()
        pins["files"][name] = hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest()
        if path.suffix == ".png":
            image = gate.rgba(path)
            pins["images"][name] = dict(alpha_bounds=list(image.getbbox()), size=list(image.size))
    profile = pins["registration"]["vaeloryx"]
    profile["rear"] = [round(value, 6) for value in layout["floor_anchor"]]
    profile["height"][1] = round(layout["floor_anchor"][1] - gate.rgba(REST).getbbox()[1], 6)
    write(PINS, pins)
    print("DRR22 FOOT PINS updated=Vaeloryx_rear")


def install(manifest):
    proof = read(manifest)
    paths = [Path(row["path"]) for row in proof["images"] if Path(row["path"]).name == "rear_native_rest.png"]
    if not proof["ok"] or len(paths) != 1:
        raise ValueError("Expected one validated native rear rest")
    source = gate.rgba(density.SOURCES / relative(REST))
    image = gate.rgba(paths[0])
    if image.size != source.size or image.getchannel("A").tobytes() != source.getchannel("A").tobytes():
        raise ValueError("Native rear rest disagrees with registered alpha or dimensions")
    shutil.copyfile(paths[0], REST)
    layout = read(PRODUCTION)
    layout["rest_source_sha256"] = sha(REST)
    write(PRODUCTION, layout)
    print(f"DRR22 FOOT NATIVE REST pixels={gate.pixel_digest(image)} alpha=MATCH")


def write_registry(registry):
    text = REGISTRY.read_text()
    for path in (FRONT, REST):
        target = relative(path)
        row = next(item for item in registry["entries"] if item["path"] == target)
        marker = '\n      "path": ' + json.dumps(target)
        position = text.index(marker)
        start = text.rindex("\n    {\n", 0, position) + 1
        end = text.index("\n    }", position) + len("\n    }")
        current = json.loads(text[start:end])
        if current["path"] != target:
            raise ValueError("Registry entry ownership differs")
        replacement = "\n".join("    " + line for line in json.dumps(row, indent=2, sort_keys=True).splitlines())
        text = text[:start] + replacement + text[end:]
    REGISTRY.write_text(text)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--install", type=Path)
    args = parser.parse_args()
    if args.install:
        install(args.install)
        return
    registry = read(REGISTRY)
    density_records = read(density.MANIFEST)
    front = refresh_front(registry, density_records)
    review_rear(registry, front, density_records)
    write_registry(registry)
    repin()


if __name__ == "__main__":
    main()
