#!/usr/bin/env python3
"""Create the semantic contract for each fight take and audit dry-run saves."""
import argparse
import json
from pathlib import Path

TEMPLATE = Path(__file__).with_name("fight_contract.json")
RESTS = {"rest_front", "rest_back"}


def read(path):
    return json.loads(path.read_text())


def prepare(out, takes):
    for take in takes:
        contract = read(TEMPLATE)
        if take in RESTS:
            for image in contract["required_images"]:
                if image["pattern"] == "contact.png":
                    image["pattern"] = f"{take}.png"
        (out / f"{take}.json").write_text(json.dumps(contract, indent=2) + "\n")


def check(out, takes):
    mismatches = 0
    for take in takes:
        contract = read(out / "contracts" / f"{take}.json")
        expected = {image["pattern"]: [image["width"], image["height"]]
                    for image in contract["required_images"]}
        takes_by_side = {}
        for side in ("release", "branch"):
            receipt = out / side / take / "take.json"
            row = read(receipt) if receipt.is_file() else {}
            actual = row.get("images", {})
            if actual != expected or len(actual) < contract["min_images"]:
                print(f"DRR19 CONTRACT MISMATCH {side}/{take} expected={expected} observed={actual}")
                mismatches += 1
            takes_by_side[side] = row
        match_fields = ("initial_run_sha256", "combat_state_sha256", "size", "ui_scale", "fps", "frames")
        if any(takes_by_side["release"].get(key) != takes_by_side["branch"].get(key) for key in match_fields):
            print(f"DRR19 CONTRACT MISMATCH {take} release/branch fixture or clock")
            mismatches += 1
    print(f"DRR19 CONTRACT takes={len(takes)} mismatches={mismatches} {'FAIL' if mismatches else 'PASS'}")
    return int(mismatches > 0)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("step", choices=("prepare", "check"))
    parser.add_argument("out", type=Path)
    parser.add_argument("takes", nargs="+")
    args = parser.parse_args()
    if args.step == "prepare":
        prepare(args.out, args.takes)
    else:
        raise SystemExit(check(args.out, args.takes))
