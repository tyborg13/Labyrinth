#!/usr/bin/env python3
"""Build art-gate review sheets and retain every band calculation and exception."""
import sys

from build_case import VIEWS, write_json
from process_sources import CASE, JOB, ROOT, gate

sys.path.insert(0, str(ROOT / "tools"))
import art_identity_gate as identity

ART_SCALE = 1.78


def main():
    source, landmarks = {}, {}
    for view in VIEWS:
        source[view] = ROOT / "assets/units/iskaldra_cutout" / view / "rest.png"
        points = identity.read_json(CASE / f"layouts/{view}.json")["landmarks"]
        landmarks[view] = {"far": points["fore_sole_far"], "near": points["fore_sole_near"]}
    marks = JOB / "landmarks.json"
    write_json(marks, landmarks)
    bands = identity.read_json(ROOT / "spec/art_identity/bands.json")
    review = {"status": "director judged native fight frames and rests on 2026-11-27", "views": {}}
    reasons = {
        "height_drawn": "The brief specifies boss draw scale 1.78. The large band ends at 255 game pixels and the full Iskaldra silhouette is intentionally larger.",
        "edge_light_share": "Approved bright ice accents lie on the antler tips at the silhouette edge. The brief protects these source pixels.",
    }
    for view in VIEWS:
        path = JOB / view
        gate("sheet", "--front", source["front"], "--rear", source["rear"], "--kit", path / "kit.json",
             "--art-scale", ART_SCALE, "--landmarks", marks, "--out", path / "review.png")
        kit = identity.read_json(path / "kit.json")
        limits = identity.metric_bands(dict(kit, facing=view, boss=True), bands)
        metrics = identity.measure(source[view], ART_SCALE, "creature", "quadruped")
        metrics["lateral_axis"] = identity.lateral_axis(landmarks[view])
        metrics["art_scale"] = ART_SCALE
        metrics["fit_scale"] = identity.read_json(path / "processed.json")["fit_scale"]
        checks = {}
        for name, value in metrics.items():
            expected = limits.get(name)
            status = "INFO" if expected is None else "PASS" if identity.in_band(value, expected) else "FAIL"
            check = {"value": value, "band": expected, "status": status}
            if status == "FAIL":
                check["exception_reason"] = reasons.get(name, "TODO_DESIGN_art_identity_" + name)
            checks[name] = check
        review["views"][view] = checks
    comparison = identity.rear_consistency(source["front"], source["rear"])
    review["rear_consistency"] = {
        name: {"value": value, "max": bands["rear_consistency"][name + "_max"],
               "status": "PASS" if value <= bands["rear_consistency"][name + "_max"] else "FAIL"}
        for name, value in comparison.items()
    }
    write_json(JOB / "review.json", review)


if __name__ == "__main__":
    main()
