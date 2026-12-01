#!/usr/bin/env python3
"""Compare DRR-22 headless receipts against the exact approved rig baseline."""
import argparse
from copy import deepcopy
import hashlib
from io import BytesIO
import json
import math
from pathlib import Path
import re
import subprocess
import sys

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/drr17"))
import parity

BASE = "1f55fcfbf9be950315c343c4d7491ea38bf5528e"
VIEWS = parity.VIEWS
SOURCE_SIZE = 255
GROUND_TOLERANCE = 1.0
FRONT_SCALE = 2.55
REAR_RATIO = 1.65 / 1.82
MAX_REAR_HEIGHT_RATIO = 1.10
DEPTHS = (4, 8, 12, 16, 20)
DRAGONS = ("tharokh", "vyraketh", "vaeloryx", "iskaldra", "noctyrax", "zekarion")
PRESENTATION = "scripts/actor_presentation.gd"
CACHE = "assets/generated/unit_shadow_cache.res"
REGISTRY = "spec/assets/board_pixel_density/registry.json"
ENEMIES = "data/enemies.json"
PINS = "tests/approved_asset_pins.json"


def repo(*args, input_bytes=None):
    return subprocess.check_output(["git", "-C", str(ROOT), *args], input=input_bytes)


def baseline(path):
    return repo("show", f"{BASE}:{path}")


def pixels(payload):
    with Image.open(payload) as image:
        return image.size, hashlib.sha256(image.convert("RGBA").tobytes()).hexdigest()


def protected_image(path):
    return path.lower().endswith(".png") and (
        "vaeloryx" in path.lower() or path.startswith(("tools/drr08/", "tools/drr16/", "tools/drr17/"))
    )


def verify_pixels():
    # Read baseline blobs in the same order as the requested paths.
    paths = sorted(path for path in repo("ls-tree", "-rz", "--name-only", BASE).decode().split("\0")
                   if protected_image(path))
    current = {path for path in repo("ls-files", "-z", "-co", "--exclude-standard", "--", "*.png").decode().split("\0")
               if protected_image(path)}
    if set(paths) != current:
        raise ValueError("The Vaeloryx PNG inventory differs from the base")
    blob_stream = BytesIO(repo("cat-file", "--batch", input_bytes="".join(f"{BASE}:{path}\n" for path in paths).encode()))
    unchanged = 0
    for path in paths:
        blob, kind, size = blob_stream.readline().split()
        if not blob or kind != b"blob":
            raise ValueError(f"Missing baseline blob {path}")
        before = BytesIO(blob_stream.read(int(size)))
        if blob_stream.read(1) != b"\n":
            raise ValueError(f"Invalid baseline object framing for {path}")
        if pixels(before) == pixels(ROOT / path):
            unchanged += 1
        else:
            print(f"DRR22 PIXELS changed={path}")
    print(f"DRR22 PIXELS unchanged={unchanged}/{len(paths)}")
    return bool(paths) and unchanged == len(paths)


def bounds_from(script):
    rules = re.findall(r'^\t"vaeloryx": Rect2\(([^)]+)\),$', script, re.M)
    if len(rules) != 1:
        raise ValueError("Missing or duplicate Vaeloryx action envelope")
    return [float(value) for value in rules[0].split(", ")]


def rounded(values):
    return "(" + ",".join(f"{value:.6f}" for value in values) + ")"


def registry(data):
    return {entry["id"]: entry for entry in data["entries"]}


def verify_pins(old, new, sampled):
    old_bounds = bounds_from(baseline(PRESENTATION).decode())
    new_bounds = bounds_from((ROOT / PRESENTATION).read_text())
    for facing, key in (("front", "front_l"), ("rear", "rear_l")):
        old_scale = old[key]["placement"]["rect"][2] / SOURCE_SIZE
        new_scale = new[key]["placement"]["rect"][2] / SOURCE_SIZE
        projected_old = [value * old_scale for value in sampled[facing]]
        projected_new = [value * new_scale for value in sampled[facing]]
        print(f"DRR22 BOUNDS facing={facing} rect={rounded(projected_old)} -> {rounded(projected_new)}")
    print(f"DRR22 BOUNDS ACTION_BOUNDS source_rect={rounded(old_bounds)} -> {rounded(new_bounds)}")
    sample = sampled["neutral_union"]
    retained_top = (old_bounds[1] - 8) * 1.82 / FRONT_SCALE + 8
    expected_bounds = [sample[0], min(sample[1], retained_top), sample[2],
                       sample[1] + sample[3] - min(sample[1], retained_top)]
    bounds_ok = all(math.isclose(a, b, abs_tol=0.000001) for a, b in zip(new_bounds, expected_bounds))
    old_catalog, new_catalog = (json.loads(baseline(ENEMIES)), parity.load(ROOT / ENEMIES))
    before, after = registry(json.loads(baseline(REGISTRY))), registry(parity.load(ROOT / REGISTRY))
    prior_pin = json.loads(baseline(PINS))["enemy_art"]["vaeloryx"]
    live_pin = parity.load(ROOT / PINS)["enemy_art"]["vaeloryx"]
    values = (
        ("data/enemies.json:vaeloryx.art_scale", old_catalog["vaeloryx"]["art_scale"], new_catalog["vaeloryx"]["art_scale"], FRONT_SCALE),
        ("data/enemies.json:vaeloryx.art_offset_y", old_catalog["vaeloryx"]["art_offset_y"], new_catalog["vaeloryx"]["art_offset_y"], 8),
        ("tests/approved_asset_pins.json:vaeloryx.art_scale", prior_pin["art_scale"], live_pin["art_scale"], FRONT_SCALE),
        ("board_pixel_density:vaeloryx.r", before["vaeloryx"]["r"], after["vaeloryx"]["r"], FRONT_SCALE),
        ("board_pixel_density:vaeloryx.facings.rear.art_scale", before["vaeloryx"]["facings"]["rear"]["art_scale"],
         after["vaeloryx"]["facings"]["rear"]["art_scale"], FRONT_SCALE * REAR_RATIO),
        ("shadow_cache.res:sha256", hashlib.sha256(baseline(CACHE)).hexdigest(),
         hashlib.sha256((ROOT / CACHE).read_bytes()).hexdigest(), hashlib.sha256(baseline(CACHE)).hexdigest()),
    )
    for entry, before_value, after_value, _ in values:
        print(f"DRR22 PINS {entry} {before_value} -> {after_value}")
    print("Dragon or hero | px per art px at registered scale | px per art px in depth-4 fight")
    neutral = new["front_l"]["placement"]["rect"][2] / (SOURCE_SIZE * FRONT_SCALE)
    for actor in (*DRAGONS, "player"):
        r = 1.0 if actor == "player" else after[actor]["r"]
        print(f"{actor} | {r:.3f} | {r * neutral:.6f}")
    return bounds_ok and all(after_value == expected for _, _, after_value, expected in values)


def verify_placement(base, task, names):
    same_fixture = (
        base["fixture"] == task["fixture"]
        and base["size"] == task["size"] == [1920, 1080]
        and base["ui_scale"] == task["ui_scale"] == 1.0
    )
    passed = [same_fixture]
    old, new = base["fight"], task["fight"]
    heights = {view: new[view]["art"][3] for view in VIEWS}
    for view in VIEWS:
        before, after = old[view], new[view]
        hero = after["hero_body"][3]
        scale = after["art_scale"]
        soles_shift = math.dist(before["placement"]["anchor"], after["placement"]["anchor"])
        facing, reflection = view.split("_")
        expected = FRONT_SCALE * (REAR_RATIO if facing == "rear" else 1)
        size_ok = (math.isclose(scale, expected, abs_tol=0.000001) and
                   math.isclose(heights[view] / before["art"][3], FRONT_SCALE / 1.82, abs_tol=0.00001) and
                   math.dist(after["placement"]["anchor"], after["footprint"]) <= GROUND_TOLERANCE and
                   soles_shift <= GROUND_TOLERANCE and heights[view] > hero)
        print(f"DRR22 SIZE facing={facing} reflection={reflection} scale={scale:.6f} drawn_h={heights[view]:.3f} "
              f"hero_h={hero:.3f} ratio_to_hero={heights[view] / hero:.6f} soles_shift={soles_shift:.6f} {parity.verdict(size_ok)}")
        shadow = after["shadow"]
        surface_ok = (parity.same_projection(after["art"], after["coverage"]) and
                      parity.same_projection(after["clearance"], after["expected_clearance"]) and
                      after["intent"][2] > 0 and after["intent"][3] > 0 and
                      shadow["source"].endswith(f"/{facing}/rest.png") and
                      shadow["rebuilt"] and shadow["fingerprint"] == shadow["file_sha256"] and
                      shadow["mesh"] and shadow["mesh"] != before["shadow"]["mesh"] and
                      bool(after["placement"].get("contact")))
        print(f"DRR22 LIVE SURFACES facing={facing} reflection={reflection} coverage_w={after['coverage'][2]:.3f} "
              f"clearance_y={after['clearance'][1]:.3f} intent_y={after['intent'][1]:.3f} shadow={shadow['source']} "
              f"{parity.verdict(surface_ok)}")
        passed.extend((size_ok, surface_ok))
        for tiles in (1, 2):
            key = f"{view}_{tiles}"
            before_walk, after_walk = base["walk"][key], task["walk"][key]
            drift_old, drift_new = before_walk["drift"], after_walk["drift"]
            walk_ok = (drift_new <= GROUND_TOLERANCE and
                       before_walk["whole_segments"] == after_walk["whole_segments"] == tiles and
                       min(before_walk["stance_samples"], after_walk["stance_samples"]) > 0)
            print(f"DRR22 WALK facing={facing} reflection={reflection} tiles={tiles} "
                  f"max_planted_drift_old={drift_old:.6f} new={drift_new:.6f} {parity.verdict(walk_ok)}")
            passed.append(walk_ok)
    ratio = max(heights[f"rear_{r}"] / heights[f"front_{r}"] for r in ("l", "r"))
    ratio_ok = ratio <= MAX_REAR_HEIGHT_RATIO
    print(f"DRR22 REAR RATIO drawn_rear/drawn_front={ratio:.6f} {parity.verdict(ratio_ok)}")
    for reflection in ("l", "r"):
        passed.append(parity.rear_shadow_check(new[f"front_{reflection}"], new[f"rear_{reflection}"], reflection))
    old_roster, new_roster = [row["placement"]["enemies"] for row in (base, task)]
    roster = names - {"vaeloryx"} | {"player"}
    same = parity.roster_check(old_roster, new_roster, roster)
    mutated = deepcopy(new_roster)
    mutated["lightning_wisp"]["rear_r"] = task["placement"]["mutated"]["others"]
    delta = mutated["lightning_wisp"]["rear_r"]["rect"][0] - new_roster["lightning_wisp"]["rear_r"]["rect"][0]
    rejected = not parity.roster_check(old_roster, mutated, roster)
    restored = parity.roster_check(old_roster, new_roster, roster)
    print(f"DRR22 PARITY others={'MATCH' if same else 'DIFFER'}")
    mutation_ok = rejected and restored and abs(delta - 1.0) <= parity.PROJECTION_TOLERANCE_PX
    print(f"DRR22 PARITY MUTATION delta={delta:.6f}px rejected={str(rejected).lower()} restored={str(restored).lower()} "
          f"{parity.verdict(mutation_ok)}")
    shared = all(base[label] == task[label] and bool(base[label]) for label in ("profiles", "contacts", "cache"))
    print(f"DRR22 PARITY shared_profiles={len(task['profiles'])} shared_contacts={len(task['contacts'])} "
          f"shared_cache={len(task['cache'])} {parity.verdict(shared)}")
    return all((*passed, ratio_ok, same, mutation_ok, shared))


def verify_fit(directory):
    results = []
    for depth in DEPTHS:
        result = parity.load(directory / f"fit-{depth}.json")["fit"]
        complete = (result["origins"] > 0 and result["body_samples"] == result["origins"] * 4 and
                    result["hud_samples"] > 0 and result["hud_samples"] == result["expected_hud"] and
                    result["chip_samples"] == result["expected_hud"])
        ok = complete and result["overlap"] == 0.0
        encounter = f"vaeloryx_depth_{depth}"
        print(f"DRR22 FIT encounter={encounter} worst_top={result['worst_top']:.3f} limit={result['limit']:.3f} {parity.verdict(ok)}")
        print(f"DRR22 FIT COVERAGE encounter={encounter} tile={result['worst_tile']} "
              f"origins={result['origins']} body={result['body_samples']} "
              f"hud={result['hud_samples']}/{result['expected_hud']} chips={result['chip_samples']}/{result['expected_hud']} "
              f"header_bottom={result['header_bottom']:.3f}")
        if result["overlap"] > 0.0:
            print(f"TODO_DESIGN_FIT encounter={encounter} tile={result['tile']} witness={result['view']} "
                  f"overlap={result['overlap']:.3f}px obstacle={result['obstacle']}")
        results.append(ok)
    return all(results)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    args = parser.parse_args()
    folder = args.directory
    base, task = (parity.load(folder / name) for name in ("base.json", "task.json"))
    names = set(parity.load(ROOT / ENEMIES))
    results = [
        verify_placement(base, task, names),
        verify_fit(folder),
        verify_pins(base["fight"], task["fight"], parity.load(folder / "bounds.json")),
        verify_pixels(),
    ]
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
