"""Compare drr-19 placement receipts, verify Vyraketh and report changed pins."""
import argparse
from collections import defaultdict
from copy import deepcopy
import hashlib
import io
import json
import math
from pathlib import Path
import subprocess

from adoption import BASE, ROOT, digest, original, read, rgba
from art_identity_gate import pixel_digest
from parity import close, EXPECTED_ENEMIES, FRONT, REAR
from recut import ART_SCALE, FOOT, LAYOUT, PARTS
from process_board_density import MANIFEST, REGISTRY
from stage import PINS

BASE_ART_SCALE = 1.76
PLANT_LIMIT = 1.0
SOLE_LIMIT = 1.0
FRONT_HERO_RANGE = (1.80, 1.90)
ALPHA_EDGE_ALLOWANCE = 1.01


def others(base, candidate):
    roster = candidate["placement"]["enemies"]
    return (len(roster) == EXPECTED_ENEMIES
            and all(set(views) == set(FRONT + REAR) for views in roster.values())
            and all(base[key] == candidate[key] for key in ("placement", "profiles", "contacts", "cache", "hero")))


def height(receipt, view):
    return receipt["fight"][view]["art"][3]


def status(value):
    return "PASS" if value else "FAIL"


def live(base, candidate):
    if any(base[key] != candidate[key] for key in ("fixture", "size", "ui_scale")):
        raise ValueError("Geometry receipts need the same fixture and viewport")
    matched = others(base, candidate)
    print(f"DRR24 PARITY others={'MATCH' if matched else 'MISMATCH'} "
          f"enemies={EXPECTED_ENEMIES} placements={4 * EXPECTED_ENEMIES}")
    changed = deepcopy(candidate)
    altered = changed["placement"]["enemies"]["acolyte"]["front_l"]["draw"]
    altered[0] += 1
    catches_mutation = not others(candidate, changed)
    print(f"DRR24 PARITY mutation=acolyte/front_l/draw.x+1px "
          f"detected={str(catches_mutation).lower()} {status(catches_mutation)}")
    passed = matched and catches_mutation
    hero = candidate["hero_height"]
    for view in FRONT + REAR:
        row = candidate["fight"][view]
        old = base["fight"][view]
        scale = row["placement"]["rect"][2] / 255
        scale_ratio = row["placement"]["rect"][2] / old["placement"]["rect"][2]
        shift = math.dist(old["placement"]["anchor"], row["placement"]["anchor"])
        ratio = height(candidate, view) / hero
        ok = (shift <= SOLE_LIMIT
              and math.isclose(scale_ratio, ART_SCALE / BASE_ART_SCALE, abs_tol=0.00001)
              and (view in REAR or FRONT_HERO_RANGE[0] <= ratio <= FRONT_HERO_RANGE[1]))
        print(f"DRR24 SIZE facing={view[:-2]} reflection={view[-1]} scale={scale:.6f} "
              f"drawn_h={height(candidate, view):.3f} hero_h={hero:.3f} ratio_to_hero={ratio:.6f} "
              f"soles_shift={shift:.6f} {status(ok)}")
        coverage_gap = max(abs(a - b) for a, b in zip(row["coverage"], row["art"]))
        hud = coverage_gap <= ALPHA_EDGE_ALLOWANCE * scale and close(row["clearance"], row["expected_clearance"])
        shadow = row["shadow"]
        shadow_ok = shadow["rebuilt"] and bool(shadow["mesh"]) and shadow["fingerprint"] == shadow["file_sha256"]
        print(f"DRR24 HUD facing={view} coverage_delta={coverage_gap:.6f} "
              f"clearance_px=4.000 {status(hud)}")
        print(f"DRR24 SHADOW facing={view} source={shadow['source']} "
              f"width={shadow['draw'][2]:.3f} {status(shadow_ok)}")
        passed &= ok and hud and shadow_ok
    ratios = [height(candidate, rear) / height(candidate, front) for front, rear in zip(FRONT, REAR)]
    same_ratio = all(math.isclose(ratio, height(base, rear) / height(base, front), abs_tol=0.00001)
                     for ratio, front, rear in zip(ratios, FRONT, REAR))
    print(f"DRR24 REAR RATIO drawn_rear/drawn_front={ratios[0]:.6f} {status(same_ratio)}")
    passed &= same_ratio
    for view in FRONT + REAR:
        for tiles in (1, 2):
            key = f"{view}_{tiles}"
            old, new = base["walk"][key], candidate["walk"][key]
            ok = all(row["drift"] <= PLANT_LIMIT and row["samples"] > 0 and row["supports"] >= 2
                     and row["arrival"] <= SOLE_LIMIT and math.isclose(row["cycles"], round(row["cycles"]), abs_tol=0.00001)
                     for row in (old, new))
            print(f"DRR24 WALK facing={view[:-2]} reflection={view[-1]} tiles={tiles} "
                  f"max_planted_drift_old={old['drift']:.6f} new={new['drift']:.6f} {status(ok)}")
            passed &= ok
    print("| Unit | Base screen px / art px | drr-24 screen px / art px |")
    print("| --- | ---: | ---: |")
    for name, px in candidate["density"].items():
        print(f"| {name} | {base['density'][name]:.6f} | {px:.6f} |")
    return passed


def framing(base, candidate):
    if set(base["fit"]) != set(candidate["fit"]):
        raise ValueError("Encounter matrices differ between receipts")
    for name in sorted(candidate["fit"], key=lambda label: int(label.rsplit("depth", 1)[1])):
        prior, current = base["fit"][name], candidate["fit"][name]
        if set(prior["layouts"]) != set(current["layouts"]):
            raise ValueError(f"Room variants differ for {name}")
        variants = defaultdict(list)
        for label, new in current["layouts"].items():
            old = prior["layouts"][label]
            variants[(tuple(old["origin"]), tuple(new["origin"]), old["tile_width"], new["tile_width"])].append(label)
        for (old, new, old_width, new_width), labels in variants.items():
            print(f"DRR24 FRAME encounter={name} origin=({old[0]:.6f},{old[1]:.6f}) -> "
                  f"({new[0]:.6f},{new[1]:.6f}) tile_width={old_width:.6f} -> {new_width:.6f}")
            if len(variants) > 1:
                print(f"DRR24 FRAME VARIANTS encounter={name} layouts={','.join(labels)}")


def pixel_inventory():
    paths = ["assets/units/vyraketh_cutout/front", "assets/units/vyraketh_cutout/front.json",
             "assets/art/enemies/vyraketh.png", "assets/art/enemies/vyraketh_idle.png",
             "assets/art/enemies/vyraketh_death.png", "assets/art/portraits/vyraketh.png",
             "spec/assets/board_pixel_density/sources/assets/units/vyraketh_cutout/front",
             "spec/art_identity/adoptions/vyraketh/front"]
    grid = subprocess.check_output(["git", "ls-tree", "-r", "--name-only", BASE, "--", *paths],
                                   cwd=ROOT, text=True).splitlines()
    # The round-1 owner authorized a scale-exception edit in this metadata.
    grid.remove("spec/art_identity/adoptions/vyraketh/front/candidate_entries.json")
    pixels = [ROOT / path for path in grid if path.endswith(".png")]
    unchanged = sum(pixel_digest(rgba(path)) == pixel_digest(rgba(io.BytesIO(original(path)))) for path in pixels)
    matches = [path for path in grid if (ROOT / path).read_bytes() == original(ROOT / path)]
    print(f"DRR24 PIXELS front_unchanged={unchanged}/{len(pixels)} bytes_unchanged={len(matches)}/{len(grid)}")
    return unchanged == len(pixels) and len(matches) == len(grid)


def rig_scope():
    baseline, working = json.loads(original(LAYOUT)), read(LAYOUT)
    joints = [name for name in baseline["joints"] if name != FOOT]
    fixed_joints = sum(baseline["joints"][name] == working["joints"].get(name) for name in joints)
    prior_parts, candidate_parts = [{row["name"]: row for row in layout["parts"] if row["name"] not in PARTS}
                                    for layout in (baseline, working)]
    prior_meshes, candidate_meshes = [[row for row in layout["joint_meshes"] if row["replaces_part"] not in PARTS]
                                       for layout in (baseline, working)]
    motions = ["scripts/vyraketh_cutout/motion.gd", "scripts/vyraketh_cutout/renderer.gd",
               "experiments/cutouts/vyraketh/v05/cutout.json"]
    clips_ok = all((ROOT / path).read_bytes() == original(ROOT / path) for path in motions)
    ok = (baseline["joints"].keys() == working["joints"].keys()
          and fixed_joints == len(joints) and prior_parts == candidate_parts
          and prior_meshes == candidate_meshes and clips_ok)
    print(f"DRR24 RIG fixed_joints={fixed_joints}/{len(joints)} "
          f"protected_meshes={len(prior_meshes)} clips_unchanged={str(clips_ok).lower()} {status(ok)}")
    return ok


def pin_changes():
    def record(label, before, after):
        if before != after:
            compact = lambda value: json.dumps(value, separators=(",", ":"))
            print(f"DRR24 PINS {label} {compact(before)} -> {compact(after)}")

    def fields(label, before, after):
        if isinstance(before, dict) and isinstance(after, dict):
            for key in sorted(before.keys() | after.keys()):
                fields(label + "/" + key, before.get(key), after.get(key))
        else:
            record(label, before, after)

    for path in (PINS, MANIFEST):
        old, new = json.loads(original(path)), read(path)
        fields(path.name, old, new)
    old, new = [next(row for row in table["entries"] if row["id"] == "vyraketh")
                for table in (json.loads(original(REGISTRY)), read(REGISTRY))]
    fields("density_registry/vyraketh", old, new)
    path = ROOT / "assets/generated/unit_shadow_cache.res"
    print(f"DRR24 PINS shadow_resource {hashlib.sha256(original(path)).hexdigest()} -> {digest(path)}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline", type=Path)
    parser.add_argument("candidate", type=Path)
    parser.add_argument("--pins", action="store_true")
    args = parser.parse_args()
    baseline, candidate = read(args.baseline), read(args.candidate)
    passed = live(baseline, candidate)
    framing(baseline, candidate)
    passed &= pixel_inventory()
    passed &= rig_scope()
    if args.pins:
        pin_changes()
    return int(not passed)


if __name__ == "__main__":
    raise SystemExit(main())
