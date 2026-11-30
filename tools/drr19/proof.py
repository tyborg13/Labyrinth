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

from adopt import BASE, CASE, HERE, OUT, ROOT, UNIT, read, rgba, write
from register import CHAINS, FEET
from stage import ART_SCALE
from cpu_render import CELL, FLOOR, Raster, compose, geometry, touches
from drr05.footprint import FLOOR_TOLERANCE, INSET, load_parts, matrix, points, raster, rest_contact_y, signed_distances
from PIL import Image, ImageDraw

BASE_HEAD = "d4397ee6ad88615d674c6ea2a6fed1854ec11bcd"
SCRATCH = ROOT / "output/drr19"
DEPTH = 4
BUDGETS = {"root": 0.0, "body": 0.0, "neck": 0.32, "head": 0.12,
           "jaw": 0.43, "wing_near": 0.24, "wing_far": 0.23, "tail": 0.0, "tail_tip": 0.0}
JOINS = {
    "jaw": ("head", "mouth_lining"), "head": ("neck", "socket_head"),
    "socket_head": ("neck",), "neck": ("torso", "socket_neck"),
    "socket_neck": ("torso",), "wing_near": ("torso", "socket_wing_near"),
    "wing_far": ("torso", "socket_wing_far"), "tail": ("torso", "socket_tail"),
    "socket_tail": ("torso",), "tail_spade": ("tail", "socket_tail_tip"),
    "socket_tail_tip": ("tail",),
}
for limb, chain in CHAINS.items():
    JOINS[limb] = ("torso", "socket_" + limb)
    JOINS["socket_" + limb] = ("torso", "wing_near", "tail", "neck")
    JOINS[chain[-1]] = (limb, "cap_" + limb)
    JOINS["cap_" + limb] = (limb,)
FX_TEXEL_TOLERANCE = 0.01
WITNESS_SCALE = 3
WITNESS_PADDING = 8
POSE_SAMPLE_FPS = 60.0
JOIN_RADIUS_PX = 22
JOIN_SCALE = 4


def command(*args, **kwargs):
    return subprocess.run(args, cwd=ROOT, check=True, text=True, **kwargs)


def fixture(out):
    out.mkdir(parents=True, exist_ok=True)
    log = out / "fixture.log"
    with log.open("w") as file:
        command(sys.executable, "tools/inspection_fixture.py", "--task-id", "drr-19",
            "--run-id", f"drr19-proof-{os.getpid()}", "--manifest", str(out / "fixture.json"), "--scenario", "dragon",
            "--dragon-id", "vyraketh", "--dragon-case", "encounter", "--dragon-depth", str(DEPTH),
            stdout=file, stderr=subprocess.STDOUT)
    prefix = "INSPECTION_FIXTURE_RESULT "
    result = next(json.loads(line[len(prefix):]) for line in log.read_text().splitlines() if line.startswith(prefix))
    if not result["ok"] or result["current_depth"] != DEPTH or "INSPECTION_FIXTURE_VERIFIED " not in log.read_text():
        raise ValueError(f"Depth-{DEPTH} encounter did not verify. See {log}")
    return Path(result["save_path"]).parent


def project_args(script, encounter, result):
    return ["--headless", "--fixed-fps", "60", "--path", ".", "--script", str(script), "--",
            "--dry-run", "--take", "rest_back", "--fixture", str(encounter), "--take-result", str(result)]


def godot(*args):
    command(sys.executable, "tools/godot_task_runner.py", "--task-id", "drr-19", "--stream", "--", "godot", *args,
        env=dict(os.environ, LABYRINTH_CEL_LOOK="off"))


def board_geometry(encounter):
    godot(*project_args(HERE / "fight.gd", encounter, SCRATCH / "board-take.json"))
    pose = read(SCRATCH / "board-take.json")["poses"]["preparation"]
    if not math.isclose(pose["art_scale"], ART_SCALE, abs_tol=1e-5):
        raise ValueError(f"Encounter drew Vaeloryx's rear at {pose['art_scale']}, expected {ART_SCALE}")
    scale = pose["body_rect"][2] / 255.0
    anchor = read(UNIT / "rear.json")["floor_anchor"]
    projected_anchor = np.asarray(pose["body_rect"][:2]) + np.asarray(anchor) * scale
    if not np.allclose(projected_anchor, pose["center"], rtol=0.0, atol=0.001):
        raise ValueError("Rear scale did not preserve the projected sole centroid")
    return dict(center=pose["center"], diamond=pose["diamond"], scale=scale, art_scale=pose["art_scale"])


def bend(positions, chain):
    hip, knee, paw = (positions[name] for name in chain)
    return geometry.cross(knee - hip, paw - knee)


def audit_clip(samples, layout, paint, raster_parts, clip, births, scale):
    bind = {name: np.asarray(row["position"]) for name, row in layout["joints"].items()}
    maxima = dict.fromkeys(bind, 0.0)
    tears = []
    extents = []
    fx_births = 0
    fx_misses = 0
    deepest = (-1.0, None)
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
            extents.append(positions - bind["root"])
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
        image, layers = compose(raster_parts, transforms, bind["root"], scale)
        for child, attached in JOINS.items():
            if not any(touches(layers[child], layers[parent]) for parent in attached):
                failures.setdefault(child, "projected opaque join gap")
        angles = sum(abs(math.atan2(basis[0, 1], basis[0, 0])) for basis, _ in transforms.values())
        rank = angles + np.linalg.norm(transforms["head"][1] - bind["head"]) / 255.0
        if rank > deepest[0]:
            deepest = rank, (index, image, transforms)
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
    print(f"DRR19 {clip} rear frames={len(samples)} budget={'PASS' if budget else 'FAIL'} tears={len(tears)}", flush=True)
    offsets = np.concatenate(extents)
    return dict(angles=angles, tears=tears, bounds=[offsets.min(0).tolist(), offsets.max(0).tolist()],
                ok=budget and not tears, fx_births=fx_births, fx_misses=fx_misses, witness=deepest[1])


def footprint(samples, board, travel):
    layout, paw_masks = load_parts(ROOT, "vyraketh", "rear")
    anchor = np.asarray(layout["joints"]["root"]["position"])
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
        print(f"DRR19 FOOTPRINT rear {clip} frames={2 * len(frames)} outside_px={total} worst={worst} {verdict}", flush=True)
        result[clip] = verdict
    return result


def protected(receipt):
    def changed(*paths):
        return command("git", "-c", "core.fsmonitor=false", "diff", "--name-only", BASE_HEAD, "--", *paths,
                   capture_output=True).stdout.splitlines()
    front_adoption = ROOT / "spec/art_identity/adoptions/vyraketh/front"
    front_paths = tuple(str(path.relative_to(ROOT)) for path in (
        UNIT / "front", UNIT / "front.json", BASE, front_adoption,
        ROOT / "assets/art/enemies/vyraketh.png", ROOT / "assets/art/portraits/vyraketh.png"))
    unchanged = not changed(*front_paths)
    for path in (BASE / "assets/front").glob("*"):
        unchanged &= (CASE / path.relative_to(BASE)).read_bytes() == path.read_bytes()
    unchanged &= (CASE / "layouts/front.json").read_bytes() == (BASE / "layouts/front.json").read_bytes()
    front_prefix = "assets/units/vyraketh_cutout/front/"
    density_path = ROOT / "spec/assets/board_pixel_density/outputs.json"
    registry_path = ROOT / "spec/art_identity/registry.json"
    def old(path):
        return json.loads(command("git", "show", f"{BASE_HEAD}:{path.relative_to(ROOT)}",
                                  capture_output=True).stdout)
    base_density, current_density = old(density_path), read(density_path)
    density_keys = [key for key in base_density if key.startswith(front_prefix)]
    def front_row(registry):
        return next(row for row in registry["entries"] if row["path"] == front_prefix + "rest.png")
    certificate = (bool(density_keys) and all(base_density[key] == current_density.get(key) for key in density_keys)
                   and front_row(old(registry_path)) == front_row(read(registry_path)))
    print(f"DRR19 FRONT CERTIFICATE rows={len(density_keys)} {'PASS' if certificate else 'FAIL'}")
    count = receipt["front_samples"]
    expected = 1 + sum(max(row["frames"], math.ceil(row["duration"] * POSE_SAMPLE_FPS)) + 1
                       for row in read(CASE / "cutout.json")["clips"].values())
    different = receipt["front_differences"]
    front = unchanged and certificate and count == expected and different == 0
    print(f"DRR19 FRONT unchanged={str(front).lower()} differing_frames={different} samples={count}/{expected}", flush=True)
    other_paths = [":(glob)assets/units/**", ":(exclude)assets/units/vyraketh_cutout",
                   ":(glob)assets/art/enemies/**", ":(glob)scripts/*_cutout/**",
                   ":(exclude)scripts/vyraketh_cutout", "data/dragon_body_fx.json"]
    others = not changed(*other_paths)
    print(f"DRR19 OTHERS unchanged={str(others).lower()} protected_art_and_rig_files", flush=True)
    # drr17/parity.py compares the live board across the complete release roster.
    return front and others


def size(board):
    rear, paws = load_parts(ROOT, "vyraketh", "rear")
    plate = rgba(UNIT / "rear/rest.png")
    front = rgba(UNIT / "front/rest.png")
    heights = [image.getbbox()[3] - image.getbbox()[1] for image in (plate, front)]
    centroid = np.asarray(rear["floor_anchor"])
    diamond = np.asarray(board["diamond"]) - board["center"]
    ratio = heights[0] / heights[1]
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
    ok = inside == len(FEET)
    print(f"DRR19 SIZE drawn_height_ratio={ratio:.6f} "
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
            loc = point(rear["landmarks"]["floor_contacts"][name])
            draw.text(loc, f"{name} {over[name]:.2f}px", fill="white")
        path = OUT / "TODO_DESIGN_vyraketh_rear_size.png"
        witness.save(path)
        print("TODO_DESIGN_vyraketh_rear_size " + " ".join(f"{key}={val:.6f}px" for key, val in over.items())
              + f" frame={path.relative_to(ROOT)}")
    return ok, over


def render_sheets(clips, anchor, scale):
    columns = 4
    sheet = Image.new("RGB", (CELL[0] * columns, CELL[1] * math.ceil(len(clips) / columns)), "#24201c")
    pen = ImageDraw.Draw(sheet)
    for number, (clip, audit) in enumerate(clips.items()):
        frame, image, transforms = audit.pop("witness")
        audit["deepest_frame"] = frame
        x, y = (number % columns) * CELL[0], (number // columns) * CELL[1]
        sheet.paste(image, (x, y), image)
        pen.text((x + 10, y + 10), f"{clip} | frame {frame}", fill="white")
        joins = {"neck": ["neck", "head"], "wing_root": ["wing_far", "wing_near"],
                 "hip": ["hind_far", "hind_near"], "tail_root": ["tail"]}
        for label, bones in joins.items():
            crop_strip = Image.new("RGBA", (2 * JOIN_RADIUS_PX * len(bones), 2 * JOIN_RADIUS_PX))
            for index, bone in enumerate(bones):
                x, y = np.rint((transforms[bone][1] - anchor) * scale + FLOOR).astype(int)
                r = JOIN_RADIUS_PX
                crop_strip.paste(image.crop((x-r, y-r, x+r, y+r)), (2 * r * index, 0))
            crop_strip.resize(tuple(n * JOIN_SCALE for n in crop_strip.size),
                              Image.Resampling.NEAREST).save(OUT / f"{clip}_{label}_4x.png")
    sheet.save(OUT / "rear_cpu_contact.png")


def run():
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / ".gdignore").touch()
    SCRATCH.mkdir(parents=True, exist_ok=True)
    base_motion = SCRATCH / "baseline-motion.gd"
    base_motion.write_text(command("git", "show", f"{BASE_HEAD}:scripts/vyraketh_cutout/motion.gd",
                                   capture_output=True).stdout)
    base_shadow = SCRATCH / "baseline-shadow.res"
    with base_shadow.open("wb") as file:
        subprocess.run(["git", "show", f"{BASE_HEAD}:assets/generated/unit_shadow_cache.res"],
                       cwd=ROOT, check=True, stdout=file)
    godot("--headless", "--path", ".", "--script", "tools/drr19/shadow.gd", "--",
          "--staged", "--baseline", str(base_shadow))
    command(sys.executable, "tools/cutout_workflow.py", "validate", str(CASE))
    godot("--headless", "--path", ".", "--script", "tools/cutout_pipeline/preview.gd",
          "--", "--case", str(CASE / "cutout.json"), "--check-only")
    encounter = fixture(SCRATCH)
    board = board_geometry(encounter)
    write(SCRATCH / "board.json", board)
    godot("--headless", "--path", ".", "--script", str(HERE / "sample.gd"), "--",
          str(SCRATCH / "poses.json"), str(base_motion))
    return audit(board, live_parity(encounter))


def live_parity(encounter):
    from parity import compare

    worktrees = command("git", "worktree", "list", "--porcelain", capture_output=True).stdout
    for record in worktrees.strip().split("\n\n"):
        lines = record.splitlines()
        if f"HEAD {BASE_HEAD}" in lines and "branch refs/heads/codex/release" in lines:
            release = Path(lines[0].removeprefix("worktree "))
            break
    else:
        print("DRR19 OTHERS unchanged=false release_worktree=missing", flush=True)
        return False
    receipts = {}
    for side, project in (("release", release), ("branch", ROOT)):
        result = SCRATCH / f"live-{side}.json"
        args = ["--dry-run", "--fixture", str(encounter), "--take-result", str(result)]
        if side == "release":
            args.append("--baseline")
        command(sys.executable, "tools/godot_task_runner.py", "--task-id", "drr-19", "--stream",
                "--project", str(project), "--", "godot", "--headless", "--fixed-fps", "60",
                "--path", str(project), "--script", str(HERE / "live.gd"), "--", *args,
                env=dict(os.environ, LABYRINTH_CEL_LOOK="off"))
        receipts[side] = result
    return compare(receipts["release"], receipts["branch"])


def audit(board, live_ok):

    size_ok, overshoot = size(board)
    receipt = read(SCRATCH / "poses.json")
    layout = read(UNIT / "rear.json")
    meshes = {row["replaces_part"]: row for row in layout["joint_meshes"]}
    parts = sorted(layout["parts"], key=lambda part: part["z_index"])
    paint = [geometry.Paint(part, meshes.get(part["name"]), UNIT) for part in parts]
    raster_parts = [Raster(part, meshes.get(part["name"]), layout["joints"]) for part in parts]
    clips = {clip: audit_clip(rows, layout, paint, raster_parts, clip, receipt["births"][clip], board["scale"])
             for clip, rows in receipt["poses"].items()}
    render_sheets(clips, np.asarray(layout["floor_anchor"]), board["scale"])
    feet = footprint(receipt["poses"], board, receipt["travel"])
    bounds = np.array([row["bounds"] for row in clips.values()])
    lo, hi = bounds[:, 0].min(axis=0), bounds[:, 1].max(axis=0)
    radius = max(abs(lo[0]), abs(hi[0]))
    actor_text = (ROOT / "scripts/actor_presentation.gd").read_text()
    coordinates = re.search(r'"vyraketh": Rect2\(([^)]+)\)', actor_text)
    left, top, width, height = (float(value) for value in coordinates[1].split(","))
    hud_ok = bool(-radius >= left and radius <= left + width and lo[1] >= top and hi[1] <= top + height)
    print(f"DRR19 HUD rear mirrored_radius={radius:.6f} top={lo[1]:.6f} "
          f"bottom={hi[1]:.6f} {'PASS' if hud_ok else 'FAIL'}")
    rigid = set(read(CASE / "cutout.json")["rigid_bones"]) | {"body", "neck", "wing_near", "wing_far", *FEET}
    error = 0.0
    for samples in receipt["poses"].values():
        for pose in samples:
            for joint in rigid:
                basis, _ = matrix(pose[joint])
                error = max(error, np.abs(basis @ basis.T - np.eye(2)).max())
    rigid_ok = error <= 0.001
    print(f"DRR19 RIGID max_basis_error={error:.6f} {'PASS' if rigid_ok else 'FAIL'}")
    front, rear = (receipt["pools"][view] for view in ("front", "rear"))
    print(f"DRR19 FX rear emitters={sum(rear.values())} parts={','.join(rear) or '-'} front emitters={sum(front.values())}")
    fx_sheet = Image.new("RGB", (510, 255), "#24201c")
    for column, view in enumerate(("front", "rear")):
        plate = rgba(UNIT / view / "rest.png")
        fx_sheet.paste(plate, (column * 255, 0), plate)
        pen = ImageDraw.Draw(fx_sheet)
        for x, y in receipt["keys"][view]:
            pen.rectangle((x + column * 255 - 2, y - 2, x + column * 255 + 2, y + 2),
                          outline="#f5cd76")
    fx_sheet.resize((1020, 510), Image.Resampling.NEAREST).save(OUT / "fx_keys_2x.png")
    fx_ok = bool(rear) and all(row["fx_births"] and not row["fx_misses"]
                             for clip, row in clips.items() if clip not in ("rest", "death"))
    print("DRR19 FX BIRTHS " + " ".join(f"{clip}={row['fx_births']}/{row['fx_misses']}"
                                        for clip, row in clips.items())
          + (" PASS" if fx_ok else " TODO_DESIGN_vyraketh_rear_fx"))
    scope_ok = protected(receipt)
    status = (live_ok and size_ok and hud_ok and rigid_ok and receipt["pose_ok"] and scope_ok and fx_ok
              and all(row["ok"] for row in clips.values()) and all(verdict != "FAIL" for verdict in feet.values()))
    write(SCRATCH / "audit.json", dict(clips=clips, footprint=feet, authored_size=size_ok, overshoot=overshoot,
                                       fx_ok=fx_ok, protected=scope_ok))
    print(f"DRR19 {'PASS' if status else 'FAIL'} clips={len(clips) - 1}", flush=True)
    return int(not status)


if __name__ == "__main__":
    if sys.argv[1:] == ["--audit-existing"]:
        from parity import compare
        raise SystemExit(audit(read(SCRATCH / "board.json"),
                               compare(SCRATCH / "live-release.json", SCRATCH / "live-branch.json")))
    raise SystemExit(run())
