#!/usr/bin/env python3
"""Compare the restored shadow entry and asset pin rows with their source branches."""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SHADOW = "res://assets/units/noctyrax_cutout/front/rest.png"


def read(path):
    return json.loads(path.read_text())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("receipts", type=Path)
    parser.add_argument("--pins", type=Path, default=ROOT / "tests/approved_asset_pins.json",
                        help="asset pin snapshot made immediately after the merge repair")
    args = parser.parse_args()
    receipts = args.receipts
    repaired = read(receipts / "branch.json")
    source_shadow = read(receipts / "drr-04.json")
    match = SHADOW in repaired and repaired[SHADOW] == source_shadow.get(SHADOW)
    before = read(receipts / "pins.before.json")
    after = read(args.pins)
    changes = set()
    mismatches = []
    for dragon, branch in (("tharokh", "drr-02"), ("noctyrax", "drr-04")):
        source = read(ROOT.parent / branch / "tests/approved_asset_pins.json")
        for section in ("files", "images", "registration"):
            keys = source[section].keys() | after[section].keys() | before[section].keys()
            for key in sorted(keys):
                if dragon not in key:
                    continue
                old, new = before[section].get(key), after[section].get(key)
                if new != source[section].get(key):
                    mismatches.append((section, key))
                if old != new:
                    changes.add(key)
                    print(f"DRR09 PIN {section} {key} {old!r} -> {new!r}")
    print(f"DRR09 MERGE_REPAIR noctyrax_shadow={'match' if match else 'differs'} pins={len(changes)} changed")
    tharokh_key = SHADOW.replace("noctyrax", "tharokh")
    tharokh = repaired.get(tharokh_key) == read(receipts / "drr-02.json").get(tharokh_key)
    print(f"DRR09 SHADOW_CACHE_SOURCE_MATCH tharokh {'match' if tharokh else 'differs'}")
    before_cache = receipts / "pre-repair-cache.json"
    changes_only = True
    if before_cache.is_file():
        original = read(before_cache)
        changed = {key for key in original.keys() | repaired.keys() if original.get(key) != repaired.get(key)}
        changes_only = changed == {SHADOW}
        print(f"DRR09 SHADOW_CACHE_CHANGED entries={len(changed)} " + " ".join(sorted(changed)))
    if mismatches:
        print("DRR09 DIMENSIONS_OR_PIN_DIFF", mismatches)
    return int(not match or not tharokh or not changes_only or bool(mismatches))


if __name__ == "__main__":
    raise SystemExit(main())
