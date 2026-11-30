"""Audit authored rear transforms, painted joins, floor contact and protected files."""
import importlib.util
import json
import math
import os
from pathlib import Path
import re
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw

from adopt import BASE, CASE, CHAINS, HERE, JOB, OUT, ROOT, UNIT, read, rgba, write
from flat_audit import audit_flat
from footprint import INSET, matrix
from live_parity import BASE_WORKTREE, check_hud, check_scope
from sizing import planted_footprints
from wing_audit import audit_wings, part_masks

BASE_HEAD = "4f1ced177"
DEPTH = 20
sys.path.insert(0, str(ROOT / "tools/drr01"))
spec = importlib.util.spec_from_file_location("pose_geometry", ROOT / "tools/drr01/audit_poses.py")
geometry = importlib.util.module_from_spec(spec)
spec.loader.exec_module(geometry)

BUDGETS = {"root": 0.0, "torso": 0.0, "neck": 0.32, "head": 0.12, "jaw": 0.0,
           "wing_far": 0.24, "wing_near": 0.23, "tail_base": 0.0, "tail_mid": 0.035, "tail_tip": 0.0}
JOINS = {"head": ("neck", "cap_head"), "neck": ("torso", "cap_neck_base"),
         "wing_near": ("torso", "cap_wing_near"), "wing_far": ("torso", "cap_wing_far"),
         "tail": ("torso", "cap_tail_base"), "tail_tip": ("tail",)}
for limb, chain in CHAINS.items():
    JOINS[limb] = (f"cap_{limb}", "torso")
    JOINS[f"cap_{limb}"] = ("torso", "wing_near", "hindleg_near")
    JOINS[chain[-1]] = (limb, f"cap_{limb}")


def run(*args, **kwargs):
    return subprocess.run(args, cwd=ROOT, check=True, text=True, **kwargs)


def fixture(out):
    out.mkdir(parents=True, exist_ok=True)
    log = out / "fixture.log"
    with log.open("w") as file:
        run(sys.executable, "tools/inspection_fixture.py", "--task-id", "drr-15",
            "--manifest", str(out / "fixture.json"), "--scenario", "dragon",
            "--dragon-id", "zekarion", "--dragon-case", "encounter", "--dragon-depth", str(DEPTH),
            stdout=file, stderr=subprocess.STDOUT)
    prefix = "INSPECTION_FIXTURE_RESULT "
    result = next(json.loads(line[len(prefix):]) for line in log.read_text().splitlines() if line.startswith(prefix))
    if not result["ok"] or result["current_depth"] != DEPTH or "INSPECTION_FIXTURE_VERIFIED " not in log.read_text():
        raise ValueError(f"Depth-{DEPTH} encounter did not verify. See {log}")
    return Path(result["save_path"]).parent


def project_args(script, encounter, result, take="rest_back"):
    return ["--headless", "--fixed-fps", "60", "--path", ".", "--script", str(script), "--",
            "--dry-run", "--take", take, "--fixture", str(encounter), "--take-result", str(result)]


def godot(*args):
    run(sys.executable, "tools/godot_task_runner.py", "--task-id", "drr-15", "--stream", "--", "godot", *args)


def board_geometry():
    encounter = fixture(OUT)
    godot(*project_args(HERE / "geometry.gd", encounter, OUT / "board.json"))
    return read(OUT / "board.json")


def bend(positions, chain):
    hip, knee, paw = (positions[name] for name in chain)
    return geometry.cross(knee - hip, paw - knee)


def audit_clip(samples, layout, paint, clip):
    bind = {name: np.asarray(row["position"]) for name, row in layout["joints"].items()}
    maxima = dict.fromkeys(bind, 0.0)
    tears = []
    extents = []
    for index, sample in enumerate(samples):
        transforms = {name: matrix(value) for name, value in sample.items()}
        failures, pixels = {}, {}
        for name, joint in layout["joints"].items():
            basis = transforms[name][0]
            if joint["parent"]:
                basis = basis @ np.linalg.inv(transforms[joint["parent"]][0])
            maxima[name] = max(maxima[name], abs(math.atan2(basis[0, 1], basis[0, 0])))
        for part in paint:
            positions, inverted = part.project(transforms, bind)
            extents.append(positions - bind["root"])
            snapped = np.floor(positions + geometry.PADDING).astype(int)
            if inverted or snapped.min() < 3 or snapped.max() >= geometry.CANVAS - 3:
                failures[part.name] = "inverted painted face" if inverted else "canvas overflow"
            pixels[part.name] = snapped.clip(2, geometry.CANVAS - 3)
        for child, attached in JOINS.items():
            if not any(geometry.near(pixels[child], pixels[parent]) for parent in attached):
                failures.setdefault(child, "socket gap")
        positions = {name: value[1] for name, value in transforms.items()}
        for limb, chain in CHAINS.items():
            if bend(positions, chain) * bend(bind, chain) <= 0:
                failures.setdefault(limb, "inverted bend")
        if failures:
            if not tears:
                geometry.witness(OUT / f"TODO_DESIGN_paint_{clip}.png", pixels, paint, failures)
            tears.append(dict(frame=index, failures=failures))
    angles = {name: {"used_deg": math.degrees(value), "budget_deg": math.degrees(BUDGETS.get(name, math.pi / 2))}
              for name, value in maxima.items()}
    if not tears:
        (OUT / f"TODO_DESIGN_paint_{clip}.png").unlink(missing_ok=True)
    budget = all(row["used_deg"] <= row["budget_deg"] + math.degrees(geometry.EPSILON) for row in angles.values())
    print(f"DRR15 {clip} rear frames={len(samples)} budget={'PASS' if budget else 'FAIL'} tears={len(tears)}", flush=True)
    offsets = np.concatenate(extents)
    return dict(angles=angles, tears=tears, bounds=[offsets.min(0).tolist(), offsets.max(0).tolist()],
                ok=budget and not tears)


def size_witness(path, diamond, paws, escaped):
    """Plot the actual posed paw texels against the board edges and their inset."""
    edges = np.roll(diamond, -1, axis=0) - diamond
    normals = np.column_stack((-edges[:, 1], edges[:, 0]))
    normals /= np.linalg.norm(normals, axis=1)[:, None]
    inset = [np.linalg.solve(normals[[i - 1, i]],
                             np.sum(normals[[i - 1, i]] * point, axis=1) + INSET)
             for i, point in enumerate(diamond)]
    origin = np.floor(diamond.min(axis=0)).astype(int) - 24
    size = tuple(np.ceil(diamond.max(axis=0)).astype(int) - origin + 24)
    image = Image.new("RGB", size, (36, 34, 39))
    draw = ImageDraw.Draw(image)
    for polygon, color in ((diamond, "#777079"), (inset, "#d7bd81")):
        draw.polygon([tuple(point - origin) for point in polygon], outline=color)
    for points, rgb in ((paws, (177, 183, 208)), (escaped, (255, 105, 101))):
        for pixels in points:
            draw.point([tuple(point) for point in np.floor(pixels - origin).astype(int)], fill=rgb)
    image.resize((3 * image.width, 3 * image.height), Image.Resampling.NEAREST).save(path)


def read_profile_rows(text):
    return tuple(line for line in text.splitlines()
                 if line.startswith('\t"') and not line.startswith('\t"zekarion"'))


def protected(receipt, base, branch):
    def changed(*paths):
        return run("git", "-c", "core.fsmonitor=false", "diff", "--name-only", BASE_HEAD, "--", *paths,
                   capture_output=True).stdout.splitlines()

    front_paths = tuple(str(path.relative_to(ROOT)) for path in (UNIT / "front", UNIT / "front.json", BASE))
    front = not changed(*front_paths) and receipt["front_differences"] == 0
    for path in (BASE / "assets/front").glob("*"):
        front &= (CASE / path.relative_to(BASE)).read_bytes() == path.read_bytes()
    front &= (CASE / "layouts/front.json").read_bytes() == (BASE / "layouts/front.json").read_bytes()
    others = not changed("data/enemies.json", "data/dragon_body_fx.json", "assets/art/enemies", "assets/art/portraits",
                         "assets/art/icons/map", "scripts/dragon_body_fx", "scripts/enemy_cutout_facing.gd",
                         "scripts/intent_chip_placement.gd", "scripts/run_scene.gd",
                         ":(glob)assets/units/*_cutout/**", ":(glob)scripts/*_cutout/**",
                         ":(exclude)assets/units/zekarion_cutout/**", ":(exclude)scripts/zekarion_cutout/**")
    profiles = read_profile_rows((ROOT / "scripts/actor_presentation.gd").read_text())
    before_profiles = read_profile_rows(run("git", "show", f"{BASE_HEAD}:scripts/actor_presentation.gd",
                                            capture_output=True).stdout)
    return check_scope(base, branch, {"FRONT": front, "OTHERS": others and profiles == before_profiles},
                       receipt["front_differences"])


def capture_live(base, encounter, out):
    if run("git", "-C", base, "rev-parse", "--short=9", "HEAD", capture_output=True).stdout.strip() != BASE_HEAD:
        raise ValueError("Live proof requires the 4f1ced177 release worktree")
    run("git", "-C", base, "diff", "--quiet", "HEAD", "--")
    for label, project, flags in (("base", base, ["--baseline"]), ("branch", ROOT, [])):
        args = project_args(HERE / "live_geometry.gd", encounter, out / f"{label}.json", "skybreak")
        args[args.index("--path") + 1] = str(project)
        run(sys.executable, "tools/godot_task_runner.py", "--task-id", "drr-15", "--stream",
            "--project", project, "--", "godot", *args, *flags,
            env=dict(os.environ, LABYRINTH_CEL_LOOK="off"))


def capture_poses(encounter, out):
    baseline = out / "baseline_motion.gd"
    baseline.write_text(run("git", "show", BASE_HEAD + ":scripts/zekarion_cutout/motion.gd", capture_output=True).stdout)
    godot(*project_args(HERE / "sample.gd", encounter, out / "poses.json"),
          "--baseline-motion", str(baseline))
    godot(*project_args(HERE / "fight.gd", encounter, out / "walk.json", "walk_rear"))


def capture_round3(base=BASE_WORKTREE):
    out = OUT / "round3"
    encounter = fixture(out)
    capture_live(base, encounter, out)
    capture_poses(encounter, out)
    return out


def load_paint(layout):
    meshes = {row["replaces_part"]: row for row in layout["joint_meshes"]}
    return [geometry.Paint(part, meshes.get(part["name"]), UNIT) for part in layout["parts"]]


def check_round3(out):
    receipt = read(out / "poses.json")
    board_base, branch = (read(out / f"{side}.json") for side in ("base", "branch"))
    pose_ok = protected(receipt, board_base, branch)
    hud_ok = check_hud(branch["hud"], board_base["hud"])
    layout = read(UNIT / "rear.json")
    poses = dict(receipt["poses"], walk=receipt["live_walk_poses"])
    paint = load_paint(layout)
    clips = [audit_clip(frames, layout, paint, clip) for clip, frames in poses.items()]
    bounds = np.asarray([row["bounds"] for row in clips])
    bounds_ok = check_hud_bounds(bounds)
    flat = audit_flat(layout, poses, rgba(JOB / "processed.png"))
    ok = pose_ok and hud_ok and bounds_ok and not flat and receipt["pose_ok"] and all(row["ok"] for row in clips)
    print(f"DRR15 ROUND3 {'PASS' if ok else 'FAIL'}", flush=True)
    return int(not ok)


def run_proof(board, factor):
    run(sys.executable, "tools/cutout_workflow.py", "validate", str(CASE))
    capture_round3()
    return audit(board, factor)


def check_hud_bounds(bounds):
    lo, hi = bounds[:, 0].min(axis=0), bounds[:, 1].max(axis=0)
    radius = max(abs(lo[0]), abs(hi[0]))
    actor_text = (ROOT / "scripts/actor_presentation.gd").read_text()
    coordinates = re.search(r'"zekarion": Rect2\(([^)]+)\)', actor_text)
    left, top, width, height = (float(value) for value in coordinates[1].split(","))
    hud_ok = bool(-radius >= left and radius <= left + width and lo[1] >= top and hi[1] <= top + height)
    print(f"DRR15 HUD rear mirrored_radius={radius:.6f} top={lo[1]:.6f} "
          f"bottom={hi[1]:.6f} {'PASS' if hud_ok else 'FAIL'}")
    return hud_ok


def audit(board, factor):
    out = OUT / "round3"
    receipt = read(out / "poses.json")
    layout = read(UNIT / "rear.json")
    paint = load_paint(layout)
    poses = dict(receipt["poses"], walk=receipt["live_walk_poses"])
    clips = {clip: audit_clip(rows, layout, paint, clip) for clip, rows in poses.items()}
    wing_masks = part_masks(paint)
    wings = {clip: audit_wings(clip, rows, layout, paint, wing_masks)
             for clip, rows in poses.items()}
    (OUT / "round2").mkdir(parents=True, exist_ok=True)
    feet, size_ok = planted_footprints(receipt, board, factor, size_witness)
    draw_factor = receipt["draw_scale"] / receipt["scale"]
    centroid_error = receipt["centroid_error"]
    registered = abs(draw_factor - factor) <= 0.000001 and centroid_error <= geometry.EPSILON
    print(f"DRR15 BOARD rear_factor={draw_factor:.6f} walk_travel_source_px={receipt['live_walk_travel']:.6f} "
          f"centroid_error_px={centroid_error:.6f} {'PASS' if registered else 'FAIL'}", flush=True)
    flat = audit_flat(layout, poses, rgba(JOB / "processed.png"))
    bounds = np.array([row["bounds"] for row in clips.values()])
    hud_ok = check_hud_bounds(bounds)
    rigid = set(read(CASE / "cutout.json")["rigid_bones"]) | {"neck"}
    error = 0.0
    for samples in receipt["poses"].values():
        for pose in samples:
            for joint in rigid:
                basis, _ = matrix(pose[joint])
                error = max(error, np.abs(basis @ basis.T - np.eye(2)).max())
    print(f"DRR15 RIGID max_basis_error={error:.6f} {'PASS' if error <= 0.001 else 'FAIL'}")
    front, rear = (receipt["keys"][view] for view in ("front", "rear"))
    front_px = sum(map(len, front.values()))
    rear_px = sum(map(len, rear.values()))
    print(f"DRR15 FX rear glow_px={rear_px} front glow_px={front_px} parts={','.join(rear) or '-'}", flush=True)
    # Decision 7 allows the protected key to miss. Preserve the receipt and expose the miss.
    regions = layout["landmarks"]["horn_tip_regions"]
    coverage = [sum(x0 <= x <= x1 and y0 <= y <= y1 for x, y in rear.get("head", []))
                for (x0, y0), (x1, y1) in regions]
    rear_keys_ok = all(coverage) and sum(coverage) == rear_px and set(rear) == {"head"}
    print(f"DRR15 FX HORN TIPS coverage={coverage} {'PASS' if rear_keys_ok else 'TODO_DESIGN_zekarion_rear_fx'}", flush=True)
    anchors = receipt["fx_cells"]
    print("DRR15 FX ANCHORS " + " ".join(f"{clip}={count}" for clip, count in anchors.items()), flush=True)
    scope_ok = protected(receipt, read(out / "base.json"), read(out / "branch.json"))
    rear_hud_ok = check_hud(read(out / "branch.json")["hud"], read(out / "base.json")["hud"])
    timing_ok = read(CASE / "cutout.json")["clips"] == read(BASE / "cutout.json")["clips"]
    print(f"DRR15 CLIP TIMING unchanged={str(timing_ok).lower()} clips={len(clips) - 1}", flush=True)
    rig_ok = (registered and hud_ok and rear_hud_ok and error <= 0.001 and receipt["pose_ok"] and scope_ok and timing_ok
              and all(row["ok"] for row in clips.values()) and all(row["ok"] for row in wings.values()))
    print(f"DRR15 RIG {'PASS' if rig_ok else 'FAIL'} clips={len(clips) - 1}", flush=True)
    status = rig_ok and size_ok and not flat and all(verdict != "FAIL" for verdict in feet.values())
    write(OUT / "round2/audit.json", dict(clips=clips, wings=wings, footprint=feet, authored_size=size_ok,
                                        fx_key_parts_ok=rear_keys_ok, fx_cells=anchors,
                                        flat_regions=flat, protected=scope_ok))
    print(f"DRR15 {'PASS' if status else 'FAIL'} clips={len(clips) - 1}", flush=True)
    return int(not status)


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "--round3":
        raise SystemExit(check_round3(capture_round3(Path(sys.argv[2]).resolve())))
    if len(sys.argv) == 2 and sys.argv[1] == "--check-round3-existing":
        raise SystemExit(check_round3(OUT / "round3"))
    if len(sys.argv) == 2 and sys.argv[1] == "--audit-existing":
        raise SystemExit(audit(read(OUT / "board.json"), read(OUT / "registration_fit.json")["factor"]))
    raise SystemExit(run_proof(read(OUT / "board.json"), read(OUT / "registration_fit.json")["factor"]))
