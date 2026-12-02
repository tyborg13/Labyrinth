#!/usr/bin/env python3
"""Compare the QA163 activation rows and verify blocked and surviving compasses."""
import argparse
import json
from pathlib import Path


def rows(log, prefix):
    return [json.loads(line.removeprefix(prefix)) for line in log.read_text().splitlines()
            if line.startswith(prefix + "{")]


def activation_rows(log):
    if "QA163 SHOCK COMPLETE rooms=6/6" not in log.read_text():
        raise ValueError(f"Incomplete QA163 run: {log}")
    return [row for row in rows(log, "QA163 ") if row["event"] == "activation"]


def show(painted):
    return "/".join(part for part in painted if part) or "—"


def compare(before, after):
    baseline = activation_rows(before)
    candidate = activation_rows(after)
    statuses = rows(after, "FIX19 COMPASS ")
    if not len(baseline) == len(candidate) == len(statuses):
        raise ValueError("QA163 sample counts differ")
    totals = {"restricted": 0, "unrestricted": 0, "failures": 0}
    print("| Unit | Case | Compass before | Compass after |")
    print("|---|---|---|---|")
    for old, new, sample in zip(baseline, candidate, statuses):
        identity = ("unit", "case")
        if any(old[key] != new[key] or new[key] != sample[key] for key in identity) or old["intent"] != new["intent"]:
            raise ValueError(f"Sample alignment changed: {old['unit']} {old['case']} {old['intent']}")
        previous, current = old["promised"], new["promised"]
        painted = current["details_compass"]
        descriptor = current["compass"]
        if sample["status"]:
            totals["restricted"] += 1
            landing = sample["landing"]
            action = next((action for action in landing
                           if descriptor and action["type"] == descriptor["action_type"]), None)
            expected_family = "defense" if action and action["type"] in {
                "block", "frost_armor", "guard_ally", "stoneskin", "retaliate",
            } else "support"
            if landing:
                valid = action is not None and painted == [expected_family, ""]
            else:
                valid = not painted and not descriptor
            valid = valid and old["landed"] == new["landed"] and new["pass_hp"] == new["queue_hp"]
            label = f"{new['case']} / {new['intent']}"
            print(f"| {new['unit']} | {label} | {show(previous['details_compass'])} | {show(painted)} |")
        else:
            totals["unrestricted"] += 1
            valid = all(previous[key] == current[key] for key in ("compass", "details_compass"))
        if not valid:
            totals["failures"] += 1
            print(f"FAIL {new['unit']} {new['case']} {new['intent']}: {descriptor} {sample}")
    result = "PASS" if totals["failures"] == 0 else "FAIL"
    print(f"FIX19 COMPASS: {result} ({totals['restricted']} restricted, "
          f"{totals['unrestricted']} unrestricted, {totals['failures']} failures)")
    return totals["failures"] != 0


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path)
    args = parser.parse_args()
    raise SystemExit(compare(args.before, args.after))
