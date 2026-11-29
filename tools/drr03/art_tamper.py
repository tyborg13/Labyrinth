"""Replay the strict-check bypasses and verify declared-parent selection."""

import argparse
import copy
import importlib.util
from pathlib import Path
import sys
from unittest.mock import patch


ACTOR = "iskaldra"
FRONT = f"assets/units/{ACTOR}_cutout/front/rest.png"
REAR = f"assets/units/{ACTOR}_cutout/rear/rest.png"
STILL = f"assets/art/enemies/{ACTOR}.png"
PORTRAIT = f"assets/art/portraits/{ACTOR}.png"


def load_gate(root):
    spec = importlib.util.spec_from_file_location("art_identity_gate", root / "tools/art_identity_gate.py")
    gate = importlib.util.module_from_spec(spec)
    sys.path.insert(0, str(root / "tools"))
    try:
        spec.loader.exec_module(gate)
    finally:
        sys.path.pop(0)
    return gate


def check(root):
    gate = load_gate(root)
    registry_path = root / gate.IDENTITY / "registry.json"
    read_json, rgba = gate.read_json, gate.rgba
    registry = read_json(registry_path)

    for number in (3, 4, "declared_parent"):
        edited = copy.deepcopy(registry)
        rows = {entry["path"]: entry for entry in edited["entries"]}
        if number == 3:
            front, rear = rows[FRONT], rows[REAR]
            rear.update({field: front[field] for field in ("job_id", "kit_path", "kit_version", "pixel_sha256")})
            rear["derived_from"] = {"operation": "copy", "path": FRONT, "pixel_sha256": front["pixel_sha256"]}
            for field in ("judge", "sheet_path", "owner_approval", "source_path", "kind"):
                del rear[field]
        elif number == 4:
            del rows[FRONT]["judge"]
        else:
            rows[PORTRAIT]["derived_from"].update(path=REAR, pixel_sha256=rows[REAR]["pixel_sha256"])
            del rows[REAR]["judge"]

        selection = {3: ACTOR, 4: STILL, "declared_parent": PORTRAIT}[number]
        with (
            patch.object(gate, "read_json", side_effect=lambda path: edited if path == registry_path else read_json(path)),
            patch.object(gate, "rgba", side_effect=lambda path: rgba(root / FRONT)
                         if number == 3 and path == root / REAR else rgba(path)),
        ):
            report, failures = gate.check_registry(root, entry_id=selection, strict=True)
        target = FRONT if number == 4 else REAR
        reason = "unsupported kit derivative operation or path" if number == 3 else "judge requires PASS verdict and date"
        for line in report:
            if target in line or selection in line or line.startswith("ART IDENTITY CHECK"):
                print(line)
        yield number, failures == 0, any(line.startswith(f"FAIL {target}:") and reason in line for line in report)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path, nargs="?")
    args = parser.parse_args()
    before = list(check(args.before.resolve()))
    if args.after is None:
        return int(not all(passed for case, passed, _ in before if case != "declared_parent"))
    after = list(check(args.after.resolve()))
    ok = True
    for (number, accepted, parent_checked), (_, _, rejected) in zip(before, after):
        if number == "declared_parent":
            passed = not parent_checked and rejected
            ok = ok and passed
            print(f"DRR03 declared_parent before={'checked' if parent_checked else 'skipped'} "
                  f"after={'checked' if rejected else 'skipped'} {'PASS' if passed else 'FAIL'}")
            continue
        passed = accepted and rejected
        ok = ok and passed
        print(f"DRR03 {number} before={'accepted' if accepted else 'rejected'} "
              f"after={'rejected' if rejected else 'unexpected'} {'PASS' if passed else 'FAIL'}")
    return int(not ok)


if __name__ == "__main__":
    raise SystemExit(main())
