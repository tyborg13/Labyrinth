"""Replay missing and relabelled adopted Iskaldra derivatives in memory."""

import argparse
import copy
from pathlib import Path
from unittest.mock import patch

from art_tamper import ACTOR, PORTRAIT, STILL, load_gate


def probe(root):
    gate = load_gate(root)
    registry_path = root / gate.IDENTITY / "registry.json"
    read_json, rgba = gate.read_json, gate.rgba
    registry = read_json(registry_path)
    cases = ("clean", "missing_portrait", "legacy_catalog")
    results = {}
    for case in cases:
        edited = copy.deepcopy(registry)
        if case == "missing_portrait":
            edited["entries"] = [row for row in edited["entries"] if row["path"] != PORTRAIT]
        elif case == "legacy_catalog":
            row = next(row for row in edited["entries"] if row["path"] == STILL)
            row["entry_kind"] = "legacy"
            row["pixel_sha256"] = gate.pixel_digest(rgba(root / PORTRAIT))
            row.pop("derived_from")

        def read_pixels(path):
            return rgba(root / PORTRAIT if case == "legacy_catalog" and path == root / STILL else path)

        with (
            patch.object(gate, "read_json", side_effect=lambda path: edited if path == registry_path else read_json(path)),
            patch.object(gate, "rgba", side_effect=read_pixels),
        ):
            selection = STILL if case == "legacy_catalog" else ACTOR
            report, failures = gate.check_registry(root, entry_id=selection, strict=True)
        for line in report:
            if PORTRAIT in line or STILL in line or line.startswith("ART IDENTITY CHECK"):
                print(f"{case} {line}")
        expected_rejection = case != "clean" and any(
            line.startswith(f"FAIL {PORTRAIT if case == 'missing_portrait' else STILL}:")
            and "required adopted derivative" in line for line in report
        )
        results[case] = (failures == 0, expected_rejection)
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path, nargs="?")
    args = parser.parse_args()
    before = probe(args.before.resolve())
    if args.after is None:
        return int(not all(accepted for accepted, _ in before.values()))
    after = probe(args.after.resolve())
    ok = True
    for case, (accepted, _) in before.items():
        after_accepted, after_rejected = after[case]
        passed = accepted and (after_accepted if case == "clean" else after_rejected)
        ok = ok and passed
        print(f"DRR03 ADOPTION {case} before={'accepted' if accepted else 'rejected'} "
              f"after={'accepted' if after_accepted else 'rejected'} {'PASS' if passed else 'FAIL'}")
    return int(not ok)


if __name__ == "__main__":
    raise SystemExit(main())
