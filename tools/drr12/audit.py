#!/usr/bin/env python3
"""Check the merge's headless receipts and print the brief's proof lines."""
import argparse
from datetime import date
import hashlib
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[2]
DRAGONS = ("iskaldra", "tharokh", "noctyrax", "vyraketh", "zekarion", "vaeloryx")
GATE_PASS = "ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)"


def read(path):
    return json.loads(path.read_text())


def front_path(dragon):
    return f"assets/units/{dragon}_cutout/front/rest.png"


def checked_kits(path):
    lines = path.read_text().splitlines()
    assert lines and lines[-1] == GATE_PASS, path
    assert not any(line.startswith("FAIL ") for line in lines), path
    return {match[1] for line in lines if (match := re.match(r"PASS (\S+) \(kit[;)]", line))}


def certify(out):
    identity = ROOT / "spec/art_identity"
    entries = {entry["path"]: entry for entry in read(identity / "registry.json")["entries"]}
    registry_kits = checked_kits(out / "gate-registry.log")
    for dragon in DRAGONS:
        path = front_path(dragon)
        entry = entries[path]
        assert (entry["entry_kind"], entry["facing"]) == ("kit", "front"), dragon
        judge = entry["judge"]
        assert judge["verdict"] == "PASS" and date.fromisoformat(judge["date"]), dragon
        # Iskaldra's original adopted kit predates the separate candidate file.
        if dragon != "iskaldra":
            candidate = identity / "adoptions" / dragon / "front/candidate_entries.json"
            assert [row for row in read(candidate) if row["path"] == path] == [entry], dragon
        assert path in checked_kits(out / f"gate-{dragon}.log") and path in registry_kits, dragon
    print(f"DRR12 CERTIFIED fronts={len(DRAGONS)} legacy=0 judge_pass={len(DRAGONS)}")


def contacts(out):
    source = (ROOT / "scripts/actor_presentation.gd").read_text()
    contact_rows, profiles = source.split("const PROFILES:", 1)
    report = read(out / "contacts.json")
    for dragon in DRAGONS:
        block = contact_rows.split(f'"{dragon}": {{', 1)[1].split("\n\t},", 1)[0]
        match = re.search(r'"front": \{"from": Vector2\((.*?)\), "to": Vector2\((.*?)\), '
                          r'"half_width": ([\d.]+), "alpha": 0.62\}', block)
        assert match, dragon
        start, end, width = (value.replace(" ", "") for value in match.groups())
        if dragon in report:
            row = report[dragon]
            measured = tuple(",".join(f"{value:.6f}" for value in row[key]) for key in ("from", "to"))
            assert (start, end) == measured and width == f"{row['half_width']:.6f}", dragon
            assert row["paw_coverage_px"] > 0 and row["sole_margin_px"] > 0, dragon
            assert row["capsule_margin_px"] >= 0 or row.get("design_followup"), dragon
        print(f"DRR12 CONTACT {dragon} from=({start}) to=({end}) half_width={width}")
    profile = next(line for line in profiles.splitlines() if line.startswith('\t"zekarion":'))
    fit = report["zekarion_fit"]
    x, y = fit["chosen_anchor"]
    assert f'"front": Vector2({x:.6f}, {y:.6f})' in profile
    assert f'"art_scale": {fit["chosen_scale"]:.2f}' in profile
    assert fit["tail_samples"] and all(row["outside_px"] == 0 for row in fit["footprint"].values())


def shadows(out):
    before = read(out / "shadow-before.json")
    after = read(out / "shadow-after.json")
    changed = {key for key in before.keys() | after.keys() if before.get(key) != after.get(key)}
    allowed = {f"res://assets/units/{dragon}_cutout/{facing}/rest.png": dragon
               for dragon in DRAGONS for facing in ("front", "rear")}
    assert changed <= allowed.keys(), changed - allowed.keys()
    cache = ROOT / "assets/generated/unit_shadow_cache.res"
    assert cache.read_bytes() == (out / "shadow-staged.res").read_bytes()
    for dragon in DRAGONS:
        source = front_path(dragon)
        record = after["res://" + source]
        assert record["source"] == hashlib.sha256((ROOT / source).read_bytes()).hexdigest(), dragon
    print("DRR12 SHADOW changed=" + ",".join(sorted({allowed[key] for key in changed})))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("--certify-only", action="store_true", help="audit the front records and strict gate receipts")
    args = parser.parse_args()
    out = args.out
    certify(out)
    if args.certify_only:
        return
    summary = re.search(r"^TURN ORDER PORTRAITS (verify=\d+ pass=\d+ fail=0)$",
                        (out / "portraits.log").read_text(), flags=re.M)
    assert summary
    print("DRR12 PORTRAITS " + summary[1])
    contacts(out)
    shadows(out)
    assert read(out / "inventory-before.json") == read(out / "inventory-after.json")
    print("DRR12 CEL_INVENTORY identical=1")


if __name__ == "__main__":
    main()
