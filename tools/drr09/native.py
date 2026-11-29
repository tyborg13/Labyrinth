#!/usr/bin/env python3
"""Package matched MovieWriter takes and score the rest contact darkening."""
import argparse
from pathlib import Path
import sys

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/drr05"))
from footprint import INSET, read, signed_distances
from native_metrics import annotated_crop, contact_samples, mask_image, luminance, rect

sys.path.insert(0, str(ROOT / "tools/drr01"))
from finalize_fight import compare_movie, images, proof_stills


def measure(directory, metadata, project, dragon, side):
    native = metadata["contact_proof"]
    shots = images(directory)
    actor = native["dragon"]
    values, paws, body, clear = contact_samples(actor, "dragon", directory, shots, project)
    hero, _, _, _ = contact_samples(native["hero"], "hero", directory, shots, project)
    whelp, _, _, _ = contact_samples(native["whelp"], "whelp", directory, shots, project)
    texture = mask_image(actor["shadow_polygons"])
    visible = texture & ~body & (clear > luminance(shots["dragon_texture_shadow.png"]))
    print(f"DRR09 FLOAT {dragon} {side} front texture_shadow_rect={rect(texture)} "
          f"paws_rect={rect(paws)} shadow_visible_px={visible.sum()}")
    hero_min, whelp_min = min(hero.values()), min(whelp.values())
    for name, value in values.items():
        print(f"DRR09 CONTACT {dragon} {side} front {name} darkening={value:.3f}% hero_min={hero_min:.3f}% "
              f"whelp_min={whelp_min:.3f}% {'PASS' if value >= hero_min else 'FAIL'}")
    y, x = np.nonzero(paws)
    poly = np.asarray(actor["diamond"])
    outside = int((signed_distances(np.column_stack((x, y)) + 0.5, poly).min(1) < INSET).sum())
    annotated_crop(directory, "rest_front", metadata, poly)
    print(f"DRR09 NATIVE {dragon} front outside_px={outside} darkening_min={min(values.values()):.3f}% side={side}")
    return bool(outside or min(values.values()) < hero_min)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("source", type=Path)
    parser.add_argument("dragon")
    parser.add_argument("take")
    args = parser.parse_args()
    sides = ("release", "branch")
    directories = [args.output / side / args.take for side in sides]
    takes = [read(directory / "take.json") for directory in directories]
    if any(take.get("dragon") != args.dragon or take.get("frames", 0) <= 0 for take in takes):
        raise ValueError(f"{args.dragon} missing from {args.take}")
    for field in ("initial_run_sha256", "combat_state_sha256"):
        if takes[0][field] != takes[1][field] or not takes[0][field]:
            raise ValueError(f"{args.dragon} {args.take} differs in {field}")
    compare_movie(args.output, args.take, directories, takes)
    if args.take == "rest_front":
        proof_stills(args.output, args.take, directories, takes)
        results = [measure(directory, take, project, args.dragon, side)
                   for directory, take, project, side in zip(directories, takes, (args.source, ROOT), sides)]
        return int(results[1])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
