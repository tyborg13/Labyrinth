"""Compare drr-18 live receipts and audit the Noctyrax-only size candidate."""

import argparse
import copy
import io
import json
import math
from pathlib import Path
import re
import subprocess

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
BASE = "af6667140"
ROUND_ZERO = "f16f86a3e"
UNIT = ROOT / "assets/units/noctyrax_cutout"
ENCOUNTER = "noctyrax_depth_24"
FRONT_SCALE = 2.93
SCREEN_LIMIT = 1.0
SOLE_LIMIT_TILES = 0.10
RATIO_TOLERANCE = 0.00001
REGISTRATION_TOLERANCE_TILES = 0.00001
SOURCE_SIZE = 255.0
PARITY_FIELDS = ("fixture", "size", "ui_scale", "profiles", "contacts", "cache")
DRAGONS = ("vyraketh", "tharokh", "iskaldra", "vaeloryx", "zekarion", "noctyrax")


def read(path):
    return json.loads(path.read_text())


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT)


def old_json(path, ref=BASE):
    return json.loads(git("show", f"{ref}:{path}"))


def verdict(ok):
    return "PASS" if ok else "FAIL"


def rect_str(values):
    return "(" + ", ".join(f"{value:.4f}" for value in values) + ")"


def pins_and_pixels():
    assets = "tests/approved_asset_pins.json"
    density = "spec/assets/board_pixel_density/registry.json"
    enemy = "data/enemies.json"
    for name, path, select in (
        ("enemies.noctyrax.art_scale", enemy, lambda data: data["noctyrax"]["art_scale"]),
        ("enemies.noctyrax.art_offset_y", enemy, lambda data: data["noctyrax"]["art_offset_y"]),
        ("approved_asset_pins.enemy_art.noctyrax.art_scale", assets,
         lambda data: data["enemy_art"]["noctyrax"]["art_scale"]),
        ("density.noctyrax.r", density, lambda data: density_entry(data)["r"]),
        ("density.noctyrax.rear.art_scale", density,
         lambda data: density_entry(data)["facings"]["rear"]["art_scale"]),
    ):
        print(f"DRR23 PINS {name} {select(old_json(path, ROUND_ZERO))} -> {select(read(ROOT / path))}")

    baseline = {path for path in git("ls-tree", "-r", "--name-only", BASE).decode().splitlines()
                if "noctyrax" in path.casefold() and path.endswith(".png")}
    current = {path for path in git("ls-files", "-co", "--exclude-standard").decode().splitlines()
               if "noctyrax" in path.casefold() and path.endswith(".png")}
    matched = 0
    for path in sorted(baseline & current):
        with Image.open(io.BytesIO(git("show", f"{BASE}:{path}"))) as old, Image.open(ROOT / path) as new:
            if old.size == new.size and old.convert("RGBA").tobytes() == new.convert("RGBA").tobytes():
                matched += 1
            else:
                print(f"DRR23 PIXEL DIFF {path}")
    for path in sorted(baseline ^ current):
        print(f"DRR23 PIXEL INVENTORY DIFF {path}")
    print(f"DRR23 PIXELS unchanged={matched}/{len(baseline)}")
    return matched == len(baseline) and current == baseline


def density_entry(data):
    return next(row for row in data["entries"] if row["id"] == "noctyrax")


def density_table(branch):
    pixels = branch["density"]
    print("| Actor | Front scale relative to hero | Rehearsal front screen px / art px |")
    print("| --- | ---: | ---: |")
    for actor in ("player", *DRAGONS):
        print(f"| {actor.title()} | {pixels[actor]/pixels['player']:.3f} | {pixels[actor]:.4f} |")


def normalized_rows(rows, frame, fields):
    width = frame["width"]
    ox, oy = frame["origin"]

    def project(values):
        return [(v - (ox, oy)[i] if i < 2 else v) / width for i, v in enumerate(values)]

    normalized = {}
    for actor, views in rows.items():
        normalized[actor] = {}
        for view, row in views.items():
            current = {field: project(row[field]) if any(row[field]) else row[field]
                       for field in fields if field != "shadow" and field in row}
            if "shadow" in fields:
                shadow = row["shadow"]
                current["shadow_draw"] = project(shadow["draw"])
                current["shadow_origin"] = project(shadow["origin"])
                current["shadow_mesh"] = [
                    [[[x / width, y / width] for x, y in polygon] for polygon in pair]
                    for pair in shadow["polygons"]
                ]
            normalized[actor][view] = current
    return normalized


def near_rows(first, second):
    if isinstance(first, list) and isinstance(second, list):
        return len(first) == len(second) and all(near_rows(a, b) for a, b in zip(first, second))
    if isinstance(first, (int, float)) and isinstance(second, (int, float)):
        return math.isclose(first, second, abs_tol=REGISTRATION_TOLERANCE_TILES)
    return first == second


def parity(branch_live, base_live, after, before):
    fields = ("anchor", "rect", "draw", "hud_clear", "health_bar", "intent", "shadow")
    old, new = (normalized_rows(study["encounter_placement"], study["frame"], fields)
                for study in (before, after))
    same_inputs = all(branch_live[key] == base_live[key] for key in PARITY_FIELDS)
    same_roster = new.keys() == old.keys() and all(new[key].keys() == old[key].keys() for key in old)
    changes = set()
    if same_roster:
        for actor, views in old.items():
            for view, row in views.items():
                for field, value in row.items():
                    if not near_rows(value, new[actor][view][field]):
                        changes.add((actor, field))
    ok = same_inputs and same_roster and not changes
    print(f"DRR23 PARITY others_board_space={'MATCH' if ok else 'DIFF'} units={len(old)}")
    for actor, field in sorted(changes):
        print(f"DRR23 PARITY DIFF actor={actor} field={field}")
    body_ok = same_inputs and same_roster and not any(
        field not in ("health_bar", "hud_clear", "intent") for _, field in changes)
    print(f"DRR23 BODY PARITY anchors_draw_shadow={'MATCH' if body_ok else 'DIFF'} units={len(old)}")
    for actor in old:
        old_bar = before["encounter_placement"][actor]["front_r"]["health_bar"]
        new_bar = after["encounter_placement"][actor]["front_r"]["health_bar"]
        print(f"DRR23 HUD SCALE actor={actor} width_px={old_bar[2]:.3f}->{new_bar[2]:.3f} "
              f"width_tiles={old[actor]['front_r']['health_bar'][2]:.6f}->"
              f"{new[actor]['front_r']['health_bar'][2]:.6f}")

    second = copy.deepcopy(before["encounter_placement"])
    key = next(actor for actor in second if actor != "player")
    second[key]["front_l"]["rect"][0] += 1.0
    mutated = normalized_rows(second, before["frame"], fields)
    caught = not near_rows(old[key]["front_l"]["rect"], mutated[key]["front_l"]["rect"])
    print(f"DRR23 PARITY mutation={key}/front_l/rect.x+1px detected={str(caught).lower()} {verdict(caught)}")
    print(f"DRR23 PARITY catalog_rows={len(base_live['placement'])} sampled_views=4")
    return ok and caught


def encounter_frames(out):
    base, branch = (read(out / f"{side}-frames.json") for side in ("base", "branch"))
    encounters = base.keys() | branch.keys()
    affected = sorted(key for key in encounters if any(
        "noctyrax" in frames.get(key, {}).get("types", []) for frames in (base, branch)))
    others = encounters - set(affected)
    differences = sorted(key for key in others if base.get(key) != branch.get(key))
    print(f"DRR23 FRAME PARITY encounters={len(others)} identical={len(others)-len(differences)}/{len(others)}")
    for key in affected:
        print(f"DRR23 FRAME CONTAINS_NOCTYRAX encounter={key} name=The Last Eclipse")
    for key in differences:
        print(f"DRR23 FRAME DIFF encounter={key}")
    return not differences and base.keys() == branch.keys() and affected == ["boss/noctyrax"]


def frame_scope():
    # These are the complete changes to runtime framing inputs since the
    # baseline. This also covers other prop/door layouts of the tested rosters.
    enemy_path = "data/enemies.json"
    before, after = (old_json(enemy_path), read(ROOT / enemy_path))
    changed = sorted(key for key in before.keys() | after.keys() if before.get(key) != after.get(key))
    actor_path = "scripts/actor_presentation.gd"
    old_actor = git("show", f"{BASE}:{actor_path}").decode()
    new_actor = (ROOT / actor_path).read_text()
    bounds_row = r'^\s*"noctyrax": Rect2\([^\n]+\),$'
    same_profiles = re.sub(bounds_row, "", old_actor, flags=re.M) == re.sub(bounds_row, "", new_actor, flags=re.M)
    runtime = git("diff", "--name-only", BASE, "--", "project.godot", "scripts", "scenes", "data")
    runtime_paths = set(runtime.decode().splitlines())
    scoped = changed == ["noctyrax"] and same_profiles and runtime_paths == {
        enemy_path, actor_path, "scripts/noctyrax_cutout/renderer.gd",
    }
    print(f"DRR23 FRAME SCOPE changed_enemy_rows={','.join(changed)} shared_fitter_projection={verdict(scoped)}")
    return scoped


def art_gate(out):
    result = (out / "art-identity.log").read_text().rstrip()
    passed = result.endswith("\nOK")
    rows = read(ROOT / "spec/art_identity/adoptions/noctyrax/front/candidate_entries.json")
    exceptions = ",".join(f"{row['metric']}={row['value']:.6f}@{row['approval']}" for row in rows[0]["exceptions"])
    print(f"DRR23 ARTGATE exceptions=front[{exceptions}] rear=legacy test={verdict(passed)}")
    return passed


def project_source(point, row, reflected):
    x, y = point
    if reflected:
        x = SOURCE_SIZE - x
    left, top, width, height = row["placement"]["rect"]
    return left + x * width / SOURCE_SIZE, top + y * height / SOURCE_SIZE


def inside_outline(point, polygon, tile_width):
    cross = []
    for (ax, ay), (bx, by) in zip(polygon, polygon[1:] + polygon[:1]):
        cross.append(((bx - ax) * (point[1] - ay) - (by - ay) * (point[0] - ax)) / tile_width**2)
    return min(cross) >= -REGISTRATION_TOLERANCE_TILES or max(cross) <= REGISTRATION_TOLERANCE_TILES


def soles(view, got, old, bounds, after, before):
    facing, reflection = view.split("_")
    reflected = reflection == "r"
    width = after["frame"]["width"]
    centroid = bounds["painted_soles"][facing]
    offsets = [math.dist(project_source(centroid, row, reflected), row["placement"]["anchor"])
               / study["frame"]["width"] for row, study in ((old, before), (got, after))]
    feet = bounds["paw_rows"][facing]
    off_footprint = {}
    for name, pixels in feet.items():
        outside = sum(not inside_outline(project_source(pixel, got, reflected), got["footprint"], width)
                      for pixel in pixels)
        if outside:
            off_footprint[name] = outside
    passed = offsets[1] <= SOLE_LIMIT_TILES and not off_footprint
    print(f"DRR23 SOLES facing={facing} reflection={reflection} centroid_from_footprint_old={offsets[0]:.6f} "
          f"new={offsets[1]:.6f} feet_in_footprint={len(feet) - len(off_footprint)}/{len(feet)} {verdict(passed)}")
    for paw, count in off_footprint.items():
        print(f"DRR23 SOLE SPILL facing={facing} reflection={reflection} paw={paw} art_texel_centres={count}")
    return passed


def hud_overlap(row, reflected):
    with Image.open(UNIT / "front/rest.png") as asset:
        rgba = asset.convert("RGBA")
    x0, y0, x1, y1 = rgba.getchannel("A").getbbox()
    points = [project_source((x + 0.5, y + 0.5), row, reflected)
              for y in range(y0, y1) for x in range(x0, x1) if rgba.getpixel((x, y))[3] > 0]
    return sum(any(x <= px < x + w and y <= py < y + h for x, y, w, h in row["intent_lines"])
               for px, py in points)


def hud_reflect(branch, base):
    for side, study in (("base", base), ("branch", branch)):
        left, reflected = (study["fight"][key] for key in ("front_l", "front_r"))
        actual = reflected["clearance"][0]
        expected = reflected["expected_clearance"][0]
        x, y, width, height = reflected["intent"]
        within_screen = x >= 0 and y >= 0 and x + width <= 1920 and y + height <= 1080
        overlap = hud_overlap(reflected, True)
        print(f"DRR23 HUD REFLECT {side} clearance_x={actual:.3f} expected_x={expected:.3f} dx={actual-expected:.3f} "
              f"intent_w_l={left['intent'][2]:.3f} intent_w_r={width:.3f} "
              f"painted_texel_centres_under_lines={overlap} onscreen={str(within_screen).lower()}")
    print("TODO_DESIGN_HUD_REFLECT shared_front_clearance_uses_neutral_rest")


def geometry(out):
    base, branch = (read(out / f"{side}-live.json") for side in ("base", "branch"))
    before, after = (read(out / f"{side}-geometry.json") for side in ("base", "branch"))
    old_scale, new_scale = (data["noctyrax"]["art_scale"] for data in
                            (old_json("data/enemies.json"), read(ROOT / "data/enemies.json")))
    rear_multiplier = read(UNIT / "rear.json")["rear_scale_ratio"]
    bounds = read(out / "bounds.json")
    ok = True
    for view, got in branch["fight"].items():
        old = base["fight"][view]
        facing, reflection = view.split("_")
        scale = new_scale * (rear_multiplier if facing == "rear" else 1.0)
        height = got["art"][3]
        hero = after["hero_height"][view]
        observed_scale = height / old["art"][3]
        expected_scale = FRONT_SCALE / old_scale * after["frame"]["width"] / before["frame"]["width"]
        size_ok = math.isclose(new_scale, FRONT_SCALE) and math.isclose(observed_scale, expected_scale, abs_tol=RATIO_TOLERANCE)
        print(f"DRR23 SIZE facing={facing} reflection={reflection} scale={scale:.5f} drawn_h={height:.3f} "
              f"hero_h={hero:.3f} ratio_to_hero={height/hero:.4f} {verdict(size_ok)}")
        print(f"DRR23 LIVE SCALE view={view} expected={expected_scale:.6f} actual={observed_scale:.6f}")
        soles_ok = soles(view, got, old, bounds, after, before)
        ok &= size_ok and soles_ok

    for reflection in ("l", "r"):
        def ratio(receipt):
            fight = receipt["fight"]
            return fight[f"rear_{reflection}"]["art"][3] / fight[f"front_{reflection}"]["art"][3]
        rear_ratio = ratio(branch)
        ratio_ok = math.isclose(rear_ratio, ratio(base), abs_tol=RATIO_TOLERANCE)
        print(f"DRR23 REAR RATIO drawn_rear/drawn_front={rear_ratio:.6f} {verdict(ratio_ok)} reflection={reflection}")
        ok &= ratio_ok

    for facing, clips in bounds["clips"].items():
        edges = [point for extent in clips.values() for point in extent]
        radius = max(abs(point[0]) for point in edges)
        top = min(point[1] for point in edges)
        bottom = max(point[1] for point in edges)
        rect = [-radius, top, 2 * radius, bottom - top]
        print(f"DRR23 BOUNDS facing={facing} rect={rect_str([x * old_scale for x in rect])} -> "
              f"{rect_str([x * new_scale for x in rect])}")
    bounds_ok = after["action_bounds"] == bounds["union"]
    print(f"DRR23 BOUNDS source_union={before['action_bounds']} -> {after['action_bounds']} {verdict(bounds_ok)}")
    ok &= bounds_ok

    for view, row in branch["fight"].items():
        old = base["fight"][view]
        def clearance_matches(sample):
            return all(math.isclose(x, y, abs_tol=0.001)
                       for x, y in zip(sample["clearance"], sample["expected_clearance"]))
        shadow = row["shadow"]
        shadow_ok = shadow["rebuilt"] and shadow["fingerprint"] == shadow["file_sha256"]             and bool(shadow["mesh"]) and shadow["mesh"] != old["shadow"]["mesh"]
        print(f"DRR23 DERIVED view={view} clearance_base={verdict(clearance_matches(old))} "
              f"clearance_candidate={verdict(clearance_matches(row))} intent_w={row['intent'][2]:.3f} "
              f"coverage_w={row['coverage'][2]:.3f} shadow={verdict(shadow_ok)}")
        ok &= shadow_ok and (clearance_matches(row) or not clearance_matches(old))

    hud_reflect(branch, base)
    fit = after["fit"]
    limit = fit["limit"]
    fit_ok = not fit["violations"] and fit["worst_top"] >= limit
    print(f"DRR23 FIT encounter={ENCOUNTER} worst_top={fit['worst_top']:.3f} limit={limit:.3f} {verdict(fit_ok)}")
    print(f"DRR23 FIT WITNESS tiles={fit['tiles']} at={tuple(fit['worst']['tile'])} view={fit['worst']['view']} "
          f"clip={fit['worst']['label']} violations={len(fit['violations'])}")
    for witness in fit["violations"]:
        print(f"DRR23 FIT DIFF {witness}")
    shrink = 100 * (1 - after["frame"]["width"] / before["frame"]["width"])
    print(f"DRR23 FRAME origin={before['frame']['origin']} -> {after['frame']['origin']} "
          f"tile_width={before['frame']['width']:.6f} -> {after['frame']['width']:.6f} shrink={shrink:.3f}%")
    roster_ok = parity(branch, base, after, before)
    density_table(after)
    return ok and fit_ok and roster_ok


def walk(receipts):
    base, branch = (read(receipts / side / "receipt.json")["walk"] for side in ("base", "branch"))
    ok = len(branch) == 8
    for key, row in branch.items():
        view, tiles = key.split("/")
        facing, reflection = view.split("_")
        prior = base[key]
        passed = row["max_drift"] <= SCREEN_LIMIT and prior["state"] == row["state"]
        ok &= passed
        print(f"DRR23 WALK facing={facing} reflection={reflection} tiles={tiles} "
              f"max_planted_drift_old={prior['max_drift']:.6f} new={row['max_drift']:.6f} {verdict(passed)}")
    return ok


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("--captures", type=Path)
    options = parser.parse_args()
    pixels_ok = pins_and_pixels()
    geometry_ok = geometry(options.out)
    walk_ok = walk(options.captures) if options.captures else False
    frames_ok = encounter_frames(options.out)
    scope_ok = frame_scope()
    art_ok = art_gate(options.out)
    raise SystemExit(int(not (pixels_ok and geometry_ok and walk_ok and frames_ok and scope_ok and art_ok)))
