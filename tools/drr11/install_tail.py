#!/usr/bin/env python3
"""Replay, validate and install an owner-supplied Iskaldra tail edit."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

import numpy as np

from guide import load_geometry, path_points, prepare, tail_region
from measure import Board, DEFAULT_GEOMETRY, Registration, VIEW_SCALE, VIEWS
from rebuild import (ASSET_NAMES, CASE, DENSITY, IDENTITY, JOB, PINS, ROOT, SHADOW, UNIT, bindings,
                     candidate_tree, copy, engine, file_sha, gate, rebuild_case, software_rest,
                     stage, tool)
from seams import check_rest_islands, edit_mask, seam_sheet

import audit_poses
from build_case import write_json

# The existing art gate requires the owner's native review receipt for a new
# approval. The installer records the candidate and waits for that receipt.
TODO_DESIGN_tail_art_gate_review = "TODO_DESIGN_tail_art_gate_review"


def processed(kit_path, registration, box, mask, edit):
    raw, inputs = bindings(kit_path, edit, mask, box, registration.raw)
    changed = np.any(np.asarray(raw) != np.asarray(registration.raw), axis=2)
    outside = int((changed & (np.asarray(mask) == 0)).sum())
    print(f"DRR11 OUTSIDE_EDIT changed_px={outside}")
    if outside:
        raise ValueError("composite changed pixels outside the edit mask")
    out = kit_path.with_name("processed.png")
    gate.process_raw(None, kit_path, out)
    tool("tools/art_identity_gate.py", "check", "--kit", kit_path)
    return changed.any(), inputs, out


def audit(board, out, project):
    report = {}
    layout = board.layout
    meshes = {mesh["replaces_part"]: mesh for mesh in layout["joint_meshes"]}
    paint = [audit_poses.Paint(part, meshes.get(part["name"]), project / UNIT)
             for part in sorted(layout["parts"], key=lambda row: row["z_index"])]
    for clip, frames in board.clips.items():
        report[clip] = audit_poses.audit_clip(layout, paint, frames, out, board.view, clip)
    gate.write_json(out / "pose_audit.json", report)
    return all(record["passed"] for record in report.values())


def finish_rest(project, out, view, identity, dry):
    rest = project / UNIT / view / "rest.png"
    if dry or identity:
        engine(out, project, view, "check")
    if dry and not identity:
        software_rest(project, view).save(rest)
        print(f"DRR11 REST {view} software_preview=PASS native=PENDING")
    if not dry and not identity:
        engine(out, project, view, "native", native=True)
        manifest = gate.read_json(out / "rebake.json")
        baked = next(Path(image["path"]) for image in manifest["images"]
                     if Path(image["path"]).name == f"{view}_native_rest.png")
        shutil.copyfile(baked, rest)
    if not identity and check_rest_islands(view, rest):
        raise ValueError(f"{view}: rest has disconnected paint islands")
    layout = rest.parent.with_suffix(".json")
    data = gate.read_json(layout)
    data["rest_source_sha256"] = file_sha(rest)
    write_json(layout, data)
    tool("tools/process_board_density.py", "--record-rests", "--only", "iskaldra", root=project)
    tool("tools/process_board_density.py", "--check", "--only", "iskaldra", root=project)
    engine(out, project, view, "shadow")
    tool("tools/drr01/stage_assets.py", "repin", root=project)


def review_sheet(project, out, view, kit):
    image = out / f"review_{view}.png"
    tool("tools/art_identity_gate.py", "sheet", "--front", project / UNIT / "front/rest.png",
         "--rear", project / UNIT / "rear/rest.png", "--kit", kit, "--art-scale", VIEW_SCALE,
         "--landmarks", JOB / "landmarks.json", "--out", image)
    return image


def seal_candidate(project, view, kit, sheet, approval):
    """Bind the staged art and rest records without inventing a judge verdict."""
    job = kit.parent
    review = job / "review.png"
    shutil.copyfile(sheet, review)
    registry = copy(project, IDENTITY / "registry.json")
    content = gate.read_json(registry)
    rest = str(UNIT / view / "rest.png")
    row = next(entry for entry in content["entries"] if entry["path"] == rest)
    kit_data = gate.read_json(kit)
    process_record = kit.with_name("processed.json")
    process = gate.read_json(process_record)
    density = project / DENSITY.relative_to(ROOT)
    rest_record = gate.read_json(density / "outputs.json")[rest]
    row.pop("raw_sha256", None)
    row.pop("raw_path", None)
    new_metrics = gate.measure(project / rest, VIEW_SCALE, row["kind"], row["anatomy"])
    if row.get("landmarks"):
        new_metrics["lateral_axis"] = gate.lateral_axis(row["landmarks"])
    row.update(
        kit_sha256=file_sha(kit), kit_version=kit_data["kit_version"], raw_pixel_sha256=process["raw_pixel_sha256"],
        source_pixel_sha256=process["pixel_sha256"], processed_record_sha256=file_sha(process_record),
        sheet_sha256=file_sha(review), pixel_sha256=rest_record["pixel_sha256"], metrics=new_metrics,
        assembly={"registered_source_pixel_sha256": gate.pixel_digest(gate.rgba(density / "sources" / rest)),
                  "density_parts_pixel_sha256": rest_record["parts_pixel_sha256"],
                  "native_rest_pixel_sha256": rest_record["pixel_sha256"]},
    )
    if approval:
        row.update(approval)
    else:
        row["judge"] = {"verdict": "PENDING", "note": TODO_DESIGN_tail_art_gate_review}
        row["owner_approval"] = TODO_DESIGN_tail_art_gate_review
    # Both adoption rows cite the combined density part digest, even when only
    # one view was rebaked. The other view retains its own earlier art review.
    other_view = "front" if view == "rear" else "rear"
    other_rest = str(UNIT / other_view / "rest.png")
    other = next(entry for entry in content["entries"] if entry["path"] == other_rest)
    other["assembly"]["density_parts_pixel_sha256"] = rest_record["parts_pixel_sha256"]
    gate.write_json(registry, content)
    adoption_review = project / JOB.relative_to(ROOT) / "review.json"
    report = gate.read_json(adoption_review)
    report["status"] = row["judge"].get("note") or row["judge"]["verdict"]
    bands = gate.metric_bands(row, gate.read_json(IDENTITY / "bands.json"))
    report["views"][view] = {
        name: {"value": value, "band": bands.get(name),
               "status": "INFO"}
        for name, value in new_metrics.items()
    }
    for name, metric in report["views"][view].items():
        if metric["band"] is not None:
            metric["status"] = "PASS" if gate.in_band(metric["value"], metric["band"]) else "FAIL"
            for exception in row.get("exceptions", []):
                if exception["metric"] == name and exception["value"] == metric["value"]:
                    metric["exception_reason"] = exception["reason"]
    report["rear_consistency"] = gate.rear_consistency(project / UNIT / "front/rest.png",
                                                      project / UNIT / "rear/rest.png")
    gate.write_json(adoption_review, report)
    for entry in (row, other):
        path = project / entry["kit_path"]
        errors = gate.validate_adoption(entry, gate.read_json(path), path, project)
        if errors:
            raise ValueError(f"{entry['facing']} adoption bindings: {errors}")
    return [registry, review, adoption_review]


def candidate_outputs(project, view, seam_parts=()):
    case = project / CASE.relative_to(ROOT)
    density = project / DENSITY.relative_to(ROOT)
    yield from (project / UNIT / f"{facing}.json" for facing in VIEWS)
    yield project / UNIT / view / "rest.png"
    for name in sorted(ASSET_NAMES.union(seam_parts)):
        yield case / "assets" / view / f"{name}.png"
        yield project / UNIT / view / f"{name}.png"
        yield density / "sources" / UNIT / view / f"{name}.png"
    yield case / "source" / f"{view}_registered.png"
    yield case / "source" / f"{view}_ownership.json"
    yield case / "source/anatomy.json"
    yield case / "layouts" / f"{view}.json"
    yield case / "assets" / view / "rest.png"
    yield density / "sources" / UNIT / view / "rest.png"
    yield density / "registry.json"
    yield density / "outputs.json"
    yield project / SHADOW.relative_to(ROOT)
    yield project / PINS.relative_to(ROOT)


def promote(project, paths):
    """Promote only the inspected closure, restoring every file on a failed copy."""
    prepared = []
    try:
        for source in paths:
            dest = ROOT / source.relative_to(project)
            if dest.is_file() and dest.read_bytes() == source.read_bytes():
                continue
            previous = dest.read_bytes() if dest.exists() else None
            with tempfile.NamedTemporaryFile(dir=dest.parent, delete=False) as pending:
                prepared.append((Path(pending.name), dest, previous))
                pending.write(source.read_bytes())
            os.chmod(pending.name, dest.stat().st_mode & 0o777 if dest.exists() else 0o644)
        applied = []
        try:
            for pending, dest, previous in prepared:
                os.replace(pending, dest)
                applied.append((dest, previous))
        except OSError:
            for dest, previous in reversed(applied):
                if previous is None:
                    dest.unlink()
                else:
                    dest.write_bytes(previous)
            raise
    finally:
        for pending, _, _ in prepared:
            pending.unlink(missing_ok=True)


def proof_approval(path):
    if path is None:
        return None
    row = gate.read_json(path)
    if (set(row) != {"judge", "owner_approval", "exceptions"} or row["judge"].get("verdict") != "PASS"
            or not row["judge"].get("date") or not row["owner_approval"]):
        raise ValueError("--review requires the owner approval, judge PASS/date and metric exceptions")
    return row


def install(args):
    geometry = load_geometry(args.geometry)
    view = args.view
    registration = Registration(view)
    board = Board(geometry, view, registration=registration)
    path = path_points(view)
    if path is None:
        raise ValueError(f"TODO_DESIGN_{view}_tail: add the approved path to tail_path.json")
    region = tail_region(view, registration, board, path)
    _, _, blockout, mask, box = prepare(view, registration, board, path, region=region)
    mask, box, seams = edit_mask(registration, region, path, mask, box)
    out = args.out
    if out is None:
        DEFAULT_GEOMETRY.parent.mkdir(parents=True, exist_ok=True)
        out = Path(tempfile.mkdtemp(prefix="install-", dir=DEFAULT_GEOMETRY.parent))
    else:
        out = out.resolve()
        if not out.is_relative_to(ROOT):
            raise ValueError("--out must be inside this worktree")
        out.mkdir(parents=True, exist_ok=False)
    print(f"DRR11 CANDIDATE {out}", flush=True)
    project = out / "project"
    candidate_tree(project)
    kit = project / JOB.relative_to(ROOT) / view / "kit.json"
    changed, inputs, process = processed(kit, registration, box, mask, args.edit)
    identity = not changed
    if identity and (JOB / view / "processed.png").read_bytes() != process.read_bytes():
        raise ValueError("identity edit changed the encoded processed sprite")
    seam_parts = rebuild_case(project, view, registration, process, mask, identity, seams)
    tool("tools/cutout_workflow.py", "validate", project / CASE.relative_to(ROOT))
    partitions = stage(project, view, seams.band, seam_parts)
    if not identity:
        seam_sheet(out.parent / f"seam_{view}.png", ROOT / UNIT, project / UNIT, board.layout, seams.band, seam_parts)
    candidate = Board(geometry, view, project, registration=registration)
    fits = candidate.report_clips()
    healthy = audit(candidate, out, project)
    if not args.dry_run and not identity and (not fits or not healthy):
        raise ValueError("candidate failed footprint or rig health. Evidence is in " + str(out))
    finish_rest(project, out, view, identity, args.dry_run)
    if identity:
        # The temporary masked recipe is a replay receipt only. An identical
        # edit has no adoption side effects, including on the pins and cache.
        for file in (kit, process, process.with_suffix(".json")):
            copy(project, file.relative_to(project))
        for file in inputs:
            file.unlink()
        roots = (CASE, JOB, ROOT / UNIT, DENSITY / "sources" / UNIT)
        paths = {file for directory in roots
                 for file in (project / directory.relative_to(ROOT)).rglob("*") if file.is_file()}
        paths.update(candidate_outputs(project, view))
        changed_outputs = [file.relative_to(project) for file in sorted(paths)
                           if file.read_bytes() != (ROOT / file.relative_to(project)).read_bytes()]
        if changed_outputs:
            raise ValueError(f"identity edit changed output bytes: {changed_outputs}")
        print("DRR11 IDENTITY PASS")
        return
    sheet = review_sheet(project, out, view, kit)
    print(f"DRR11 SHEET {view} {sheet}")
    adoption = seal_candidate(project, view, kit, sheet, proof_approval(args.review))
    if args.dry_run:
        if gate.pixel_digest(gate.rgba(args.edit)) == gate.pixel_digest(blockout):
            print(f"DRR11 BLOCKOUT_INSTALL {view} {'PASS' if fits and healthy else 'FAIL'}")
        return
    outputs = candidate_outputs(project, view, seam_parts)
    promote(project, [*outputs, *partitions, *inputs, kit, process, process.with_suffix(".json"), *adoption])
    print(f"DRR11 INSTALLED {view}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--view", choices=VIEWS, required=True)
    parser.add_argument("--edit", type=Path, required=True)
    parser.add_argument("--geometry", type=Path, default=DEFAULT_GEOMETRY)
    parser.add_argument("--out", type=Path)
    parser.add_argument("--review", type=Path, help="owner's art-gate receipt JSON, when available")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    try:
        install(args)
    except (OSError, ValueError, subprocess.CalledProcessError) as exc:
        print(f"DRR11 INSTALL ERROR: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
