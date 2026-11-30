"""Audit authored rear transforms, painted joins, floor contact and protected files."""
import json
import math
import os
from pathlib import Path
import re
import subprocess
import sys
from time import time_ns

import numpy as np

from adopt import FRONT_ART_SCALE, BASE, CASE, CHAINS, FEET, HERE, OUT, ROOT, UNIT, read, rgba, write
from contacts import FLOOR_TOLERANCE, INSET, load_parts, matrix, points, raster, rest_contact_y, signed_distances
from PIL import Image, ImageDraw

BASE_HEAD = "d4397ee6ad88615d674c6ea2a6fed1854ec11bcd"
DEPTH = 24
MAX_REAR_FRONT_RATIO = 1.10
import paint as geometry
from compare_live import verify as verify_live
from cpu_sheets import render

# The grounded front limits travel across the mirrored painted sides.
BUDGETS = {"root": 0.0, "body": 0.0, "neck": 0.32, "head": 0.12,
           "wing_near": 0.23, "wing_far": 0.24, "wing_near_tip": 0.0, "wing_far_tip": 0.0,
           "tail": 0.03, "tail_mid": 0.07, "tail_tip": 0.10}
JOINS = {
    "head": ("neck", "socket_head"), "neck": ("torso", "socket_neck"),
    "wing_near": ("torso", "socket_wing_near"), "wing_far": ("torso", "socket_wing_far"),
    "tail": ("torso", "socket_tail"), "tail_tip": ("tail", "socket_tail_tip"),
}
for limb, chain in CHAINS.items():
    JOINS[limb] = ("torso", "socket_" + limb)
    JOINS["socket_" + limb] = ("torso", "wing_near", "tail")
    JOINS[chain[-1]] = (limb, "socket_" + chain[-1])
    JOINS["socket_" + chain[-1]] = (limb, "socket_" + limb)
FX_TEXEL_TOLERANCE = 0.01
WITNESS_SCALE = 3
WITNESS_PADDING = 8
POSE_SAMPLE_FPS = 60.0


def run(*args, **kwargs):
    return subprocess.run(args, cwd=ROOT, check=True, text=True, **kwargs)


def fixture(out):
    out.mkdir(parents=True, exist_ok=True)
    log = out / "fixture.log"
    with log.open("w") as file:
        run(sys.executable, "tools/inspection_fixture.py", "--task-id", "drr-18",
            "--run-id", f"drr18-audit-{time_ns()}", "--manifest", str(out / "fixture.json"), "--scenario", "dragon",
            "--dragon-id", "noctyrax", "--dragon-case", "encounter", "--dragon-depth", str(DEPTH),
            stdout=file, stderr=subprocess.STDOUT)
    prefix = "INSPECTION_FIXTURE_RESULT "
    result = next(json.loads(line[len(prefix):]) for line in log.read_text().splitlines() if line.startswith(prefix))
    if not result["ok"] or result["current_depth"] != DEPTH or "INSPECTION_FIXTURE_VERIFIED " not in log.read_text():
        raise ValueError(f"Depth-{DEPTH} encounter did not verify. See {log}")
    return Path(result["save_path"]).parent


def project_args(script, encounter, result):
    return ["--headless", "--fixed-fps", "60", "--path", ".", "--script", str(script), "--",
            "--dry-run", "--take", "rest_back", "--fixture", str(encounter), "--take-result", str(result)]


def godot(*args, project=ROOT):
    run(sys.executable, "tools/godot_task_runner.py", "--project", str(project), "--task-id", "drr-18", "--stream", "--", "godot", *args,
        env=dict(os.environ, LABYRINTH_CEL_LOOK="off"))


def board_geometry(encounter):
    godot(*project_args(HERE / "fight.gd", encounter, OUT / "board-take.json"))
    pose = read(OUT / "board-take.json")["poses"]["preparation"]
    expected_scale = FRONT_ART_SCALE * read(UNIT / "rear.json")["rear_scale_ratio"]
    if not math.isclose(pose["art_scale"], expected_scale, abs_tol=1e-5):
        raise ValueError(f"Encounter drew Noctyrax's rear at {pose['art_scale']}, expected {expected_scale}")
    scale = pose["body_rect"][2] / 255.0
    anchor = read(UNIT / "rear.json")["floor_anchor"]
    projected_anchor = np.asarray(pose["body_rect"][:2]) + np.asarray(anchor) * scale
    if not np.allclose(projected_anchor, pose["center"], rtol=0.0, atol=0.001):
        raise ValueError("Rear scale did not preserve the projected sole centroid")
    return dict(center=pose["center"], diamond=pose["diamond"], scale=scale, art_scale=pose["art_scale"])


def bend(positions, chain):
    hip, knee, paw = (positions[name] for name in chain)
    return geometry.cross(knee - hip, paw - knee)


def audit_clip(samples, layout, paint, clip, births):
    bind = {name: np.asarray(row["position"]) for name, row in layout["joints"].items()}
    maxima = dict.fromkeys(bind, 0.0)
    tears = []
    extents = []
    fx_births = 0
    fx_misses = 0
    for index, sample in enumerate(samples):
        transforms = {name: matrix(value) for name, value in sample.items()}
        failures, pixels = {}, {}
        painted_centres = []
        for name, joint in layout["joints"].items():
            basis = transforms[name][0]
            if joint["parent"]:
                basis = basis @ np.linalg.inv(transforms[joint["parent"]][0])
            maxima[name] = max(maxima[name], abs(math.atan2(basis[0, 1], basis[0, 0])))
        for part in paint:
            positions, inverted = part.project(transforms, bind)
            extents.append(positions - bind["body"])
            if str(index) in births:
                painted_centres.append(positions)
            snapped = np.floor(positions + geometry.PADDING).astype(int)
            if inverted or snapped.min() < 3 or snapped.max() >= geometry.CANVAS - 3:
                failures[part.name] = "inverted painted face" if inverted else "canvas overflow"
            pixels[part.name] = snapped.clip(2, geometry.CANVAS - 3)
        if painted_centres:
            deposited = np.concatenate(painted_centres)
            for point in births[str(index)]:
                fx_births += 1
                fx_misses += int(np.linalg.norm(deposited - point, axis=1).min() > FX_TEXEL_TOLERANCE)
        for child, attached in JOINS.items():
            if not any(geometry.near(pixels[child], pixels[parent]) for parent in attached):
                failures.setdefault(child, "socket gap")
        positions = {name: value[1] for name, value in transforms.items()}
        for limb, chain in CHAINS.items():
            if bend(positions, chain) * bend(bind, chain) <= 0:
                failures.setdefault(limb, "inverted bend")
        if failures:
            if not tears:
                geometry.witness(OUT / f"rear-seam-{clip}.png", pixels, paint, list(failures))
            tears.append(dict(frame=index, failures=failures))
    angles = {name: {"used_deg": math.degrees(value), "budget_deg": math.degrees(BUDGETS.get(name, math.pi / 2))}
              for name, value in maxima.items()}
    if not tears:
        (OUT / f"rear-seam-{clip}.png").unlink(missing_ok=True)
    budget = all(row["used_deg"] <= row["budget_deg"] + math.degrees(geometry.EPSILON) for row in angles.values())
    print(f"DRR18 {clip} rear frames={len(samples)} budget={'PASS' if budget else 'FAIL'} tears={len(tears)}", flush=True)
    offsets = np.concatenate(extents)
    return dict(angles=angles, tears=tears, bounds=[offsets.min(0).tolist(), offsets.max(0).tolist()],
                ok=budget and not tears, fx_births=fx_births, fx_misses=fx_misses)


def footprint(samples, board, travel):
    layout, paw_masks = load_parts(ROOT, "noctyrax", "rear")
    anchor = np.asarray(layout["floor_anchor"])
    center = np.asarray(board["center"])
    diamond = np.asarray(board["diamond"])
    scale = board["scale"]
    rest = samples["rest"][0]
    result = {}
    for clip, frames in samples.items():
        total, peak, worst = 0, 0, "-@0"
        for reflected in (False, True):
            for index, frame in enumerate(frames):
                shift = np.asarray(travel) * scale * index / (len(frames) - 1) if clip == "walk" else np.zeros(2)
                spill = []
                for name in FEET:
                    part = paw_masks[name]
                    lift = (rest_contact_y(part, layout, rest) - rest_contact_y(part, layout, frame)) * scale
                    if lift > FLOOR_TOLERANCE:
                        continue
                    pixels = raster(part, frame, layout, center + shift - anchor * scale, scale)
                    if reflected:
                        pixels[:, 0] = 2 * (center + shift)[0] - pixels[:, 0]
                    outside = pixels[signed_distances(pixels, diamond + shift).min(axis=1) < INSET]
                    if len(outside) > peak:
                        peak, worst = len(outside), f"{name}@{index}"
                    spill.extend(outside)
                if spill:
                    total += len(np.unique(spill, axis=0))
        verdict = "EXEMPT" if clip in ("walk", "death") else "FAIL" if total else "PASS"
        print(f"DRR18 FOOTPRINT rear {clip} frames={2 * len(frames)} outside_px={total} worst={worst} {verdict}", flush=True)
        result[clip] = verdict
    return result


def protected(receipt):
    def changed(*paths):
        return run("git", "-c", "core.fsmonitor=false", "diff", "--name-only", BASE_HEAD, "--", *paths,
                   capture_output=True).stdout.splitlines()
    front_paths = tuple(str(path.relative_to(ROOT)) for path in (UNIT / "front", UNIT / "front.json", BASE))
    unchanged = not changed(*front_paths)
    for path in (BASE / "assets/front").glob("*"):
        unchanged &= (CASE / path.relative_to(BASE)).read_bytes() == path.read_bytes()
    unchanged &= (CASE / "layouts/front.json").read_bytes() == (BASE / "layouts/front.json").read_bytes()
    count = receipt["front_samples"]
    expected = 1 + sum(max(row["frames"], math.ceil(row["duration"] * POSE_SAMPLE_FPS)) + 1
                       for row in read(CASE / "cutout.json")["clips"].values())
    different = receipt["front_differences"]
    front = unchanged and count == expected and different == 0
    print(f"DRR18 FRONT unchanged={str(front).lower()} differing_frames={different}", flush=True)
    return front


def size(board):
    rear, paws = load_parts(ROOT, "noctyrax", "rear")
    plate = rgba(UNIT / "rear/rest.png")
    front = rgba(UNIT / "front/rest.png")
    heights = [image.getbbox()[3] - image.getbbox()[1] for image in (plate, front)]
    centroid = np.asarray(rear["floor_anchor"])
    diamond = np.asarray(board["diamond"]) - board["center"]
    drawn = heights[0] * board["art_scale"]
    ratio = drawn / (heights[1] * FRONT_ART_SCALE)
    over = {}
    for name in FEET:
        coords = points(paws[name])
        bottom = coords[coords[:, 1] > coords[:, 1].max() - 3]
        # Use the complete contact texel corners in both reflections.
        corners = (bottom[:, None] + [[-0.5, -0.5], [-0.5, 0.5], [0.5, -0.5], [0.5, 0.5]]).reshape(-1, 2)
        floor = (corners - centroid) * board["scale"]
        margin = min(signed_distances(floor * [side, 1], diamond).min() for side in (1, -1))
        over[name] = max(0.0, INSET - margin)
    inside = sum(value == 0 for value in over.values())
    ok = ratio <= MAX_REAR_FRONT_RATIO + 1e-6 and inside == len(FEET)
    print(f"DRR18 SIZE drawn_height_ratio={ratio:.6f} "
          f"soles_inside={inside}/4 "
          f"{'PASS' if ok else 'FAIL'}", flush=True)
    if not ok:
        scale = board["scale"]
        w, h = (round(side * scale * WITNESS_SCALE) for side in plate.size)
        witness = Image.new("RGBA", (w + 2 * WITNESS_PADDING, h + 2 * WITNESS_PADDING), "#292520")
        witness.alpha_composite(plate.resize((w, h), Image.Resampling.NEAREST), (WITNESS_PADDING, WITNESS_PADDING))
        draw = ImageDraw.Draw(witness)
        def point(xy):
            return tuple(np.asarray(xy) * scale * WITNESS_SCALE + WITNESS_PADDING)
        # Offset each 2:1 edge by 3 screen px towards the centre.
        inset = diamond * (1 - INSET / signed_distances(np.zeros((1, 2)), diamond).min())
        outline = [point(corner / scale + centroid) for corner in inset]
        draw.line(outline + outline[:1], fill="#fff5a0", width=2)
        for name in FEET:
            loc = point(rear["landmarks"]["sole_" + name.removeprefix("claw_")])
            draw.text(loc, f"{name} {over[name]:.2f}px", fill="white")
        path = OUT / "TODO_DESIGN_noctyrax_rear_size.png"
        witness.save(path)
        print("TODO_DESIGN_noctyrax_rear_size " + " ".join(f"{key}={val:.6f}px" for key, val in over.items())
              + f" frame={path.relative_to(ROOT)}")
    return ok, over


def run_proof():
    OUT.mkdir(parents=True, exist_ok=True)
    encounter = fixture(OUT)
    board = board_geometry(encounter)
    write(OUT / "board.json", board)
    baseline = OUT / "baseline"
    baseline.mkdir(exist_ok=True)
    for name in ("motion.gd",):
        (baseline / name).write_text(run("git", "show", f"{BASE_HEAD}:scripts/noctyrax_cutout/{name}",
                                          capture_output=True).stdout)
    run(sys.executable, "tools/cutout_workflow.py", "validate", str(CASE))
    godot("--headless", "--path", ".", "--script", "tools/cutout_pipeline/preview.gd",
          "--", "--case", str(CASE / "cutout.json"), "--check-only")
    godot("--headless", "--path", ".", "--script", str(HERE / "sample.gd"), "--",
          str(OUT / "poses.json"), str(baseline / "motion.gd"))
    live = live_geometry(encounter)
    return audit(board, live)


def live_geometry(encounter):
    base = Path(os.environ.get("DRR18_BASE_PROJECT", ROOT.parent / "release")).resolve()
    head = run("git", "-C", str(base), "rev-parse", "HEAD", capture_output=True).stdout.strip()
    if head != BASE_HEAD:
        raise ValueError(f"Expected the exact release base {BASE_HEAD} for live parity, found {head}")
    for side, project in (("branch", ROOT), ("release", base)):
        args = ["--baseline"] if side == "release" else []
        godot("--headless", "--fixed-fps", "60", "--path", str(project), "--script", str(HERE / "live.gd"),
              "--", "--dry-run", "--fixture", str(encounter), "--take-result", str(OUT / f"live-{side}.json"),
              *args, project=project)
    return verify_live(read(OUT / "live-branch.json"), read(OUT / "live-release.json"))


def audit(board, live=None):
    size_ok, overshoot = size(board)
    receipt = read(OUT / "poses.json")
    layout = read(UNIT / "rear.json")
    meshes = {row["replaces_part"]: row for row in layout["joint_meshes"]}
    paint = [geometry.Paint(part, meshes.get(part["name"]), UNIT) for part in layout["parts"]]
    clips = {clip: audit_clip(rows, layout, paint, clip, receipt["births"][clip])
             for clip, rows in receipt["poses"].items()}
    walk_limit = audit_clip(receipt["walk_limit"], layout, paint, "walk-limit", {})
    feet = footprint(receipt["poses"], board, receipt["travel"])
    bounds = np.array([row["bounds"] for row in [*clips.values(), walk_limit]])
    lo, hi = bounds[:, 0].min(axis=0), bounds[:, 1].max(axis=0)
    radius = max(abs(lo[0]), abs(hi[0]))
    actor_text = (ROOT / "scripts/actor_presentation.gd").read_text()
    coordinates = re.search(r'"noctyrax": Rect2\(([^)]+)\)', actor_text)
    left, top, width, height = (float(value) for value in coordinates[1].split(","))
    hud_ok = bool(-radius >= left and radius <= left + width and lo[1] >= top and hi[1] <= top + height)
    print(f"DRR18 HUD rear mirrored_radius={radius:.6f} top={lo[1]:.6f} "
          f"bottom={hi[1]:.6f} {'PASS' if hud_ok else 'FAIL'}")
    rigid = set(read(CASE / "cutout.json")["rigid_bones"]) | {"neck", "wing_far_tip", "wing_near_tip", *FEET}
    error = 0.0
    for samples in receipt["poses"].values():
        for pose in samples:
            for joint in rigid:
                basis, _ = matrix(pose[joint])
                error = max(error, np.abs(basis @ basis.T - np.eye(2)).max())
    rigid_ok = error <= 0.001
    print(f"DRR18 RIGID max_basis_error={error:.6f} {'PASS' if rigid_ok else 'FAIL'}")
    front, rear = (receipt["pools"][view] for view in ("front", "rear"))
    print(f"DRR18 FX rear emitters={sum(rear.values())} parts={','.join(rear) or '-'} front emitters={sum(front.values())}")
    fx_ok = bool(rear) and all(row["fx_births"] and not row["fx_misses"]
                             for clip, row in clips.items() if clip not in ("rest", "death"))
    print("DRR18 FX BIRTHS " + " ".join(f"{clip}={row['fx_births']}/{row['fx_misses']}"
                                        for clip, row in clips.items())
          + (" PASS" if fx_ok else " TODO_DESIGN_noctyrax_rear_fx"))
    scope_ok = protected(receipt)
    status = (live is not False and size_ok and walk_limit["ok"] and hud_ok and rigid_ok and receipt["pose_ok"] and scope_ok and fx_ok
              and all(row["ok"] for row in clips.values()) and all(verdict != "FAIL" for verdict in feet.values()))
    join_frames = render(receipt["poses"], layout, board)
    write(OUT / "audit.json", dict(clips=clips, join_frames=join_frames, walk_limit=walk_limit, footprint=feet, authored_size=size_ok, overshoot=overshoot,
                                   fx_ok=fx_ok, protected=scope_ok))
    print(f"DRR18 {'PASS' if status else 'FAIL'} clips={len(clips) - 1}", flush=True)
    return int(not status)


if __name__ == "__main__":
    if sys.argv[1:] == ["--audit-existing"]:
        raise SystemExit(audit(read(OUT / "board.json")))
    raise SystemExit(run_proof())
