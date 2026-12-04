#!/usr/bin/env python3
"""Render the round-one report witnesses from raw or archived records."""
import argparse
import json
from pathlib import Path
import shutil
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from run_curve_dragons_report import load_rows, section_table, write_report
from run_hunt import render_report

ARCHIVE = (Path(__file__).resolve().parents[2]
           / "spec/peer_benchmark/encounter_redesign/measurements/run_curve_2026-11")


def dragon_reports(output: Path) -> bool:
    legacy = output / "legacy"
    legacy.mkdir(exist_ok=True)
    for name in ("dragons_contract.json", "dragons_sample.json", "dragons_runs.jsonl.gz"):
        shutil.copyfile(ARCHIVE / name, legacy / name)
    write_report(legacy)
    rows, _ = load_rows(legacy)
    complete = section_table(rows)
    print(f"DRAGON LEGACY report rows={len(complete) - 2} fights={len(rows)}")
    sparse = [{**row, "sections_total": 4} for row in rows if row["section"] in (0, 1, 3)]
    try:
        table = section_table(sparse)
    except ZeroDivisionError:
        print("DRAGON SPARSE: ZeroDivisionError")
        return False
    print(f"DRAGON SPARSE report rows={len(table) - 2} sections=0,1,3")
    return len(complete) == 8 and len(table) == 5


def hunt_report(output: Path, trace: Path) -> bool:
    records = [json.loads(line) for line in trace.read_text().splitlines()]
    finish = next(row["data"] for row in records if row["event"] == "finish")
    rooms = [row["data"] for row in records if row["event"] == "room"]
    findings = [row["data"] for row in records if row["event"] == "finding"]
    args = argparse.Namespace(seed=finish["seed"], processes=1, minutes=25, no_embrace=True,
                              script="tools/run_hunt.gd", task_id="run-01")
    report, _ = render_report([{"seed": finish["seed"], "finish": finish, "rooms": rooms, "findings": findings, "log": str(trace)}],
                              args, elapsed=0, started=1)
    path = output / "hunt.md"
    path.write_text(report)
    coverage = report.split("## Coverage", 1)[1].split("| Room kind", 1)[0]
    claim = next(line for line in report.splitlines() if line.startswith("Node and orphan censuses"))
    print(coverage.strip())
    print(claim)
    return finish["outcome"] == "victory" and "Section IV" in claim and "Section VI" not in claim and "| 5 |" not in coverage


def current_measurement(directory: Path) -> bool:
    rows, _ = load_rows(directory)
    report = (directory / "dragons.md").read_text()
    seeds = sorted({row["ladder_seed"] for row in rows})
    sections = sorted({row["section"] for row in rows})
    expected = {(seed, repeat, section)
                for seed in seeds for repeat in range(4) for section in range(4)}
    samples = {(row["ladder_seed"], row["repeat"], row["section"]) for row in rows}
    print(f"DRAGON CURRENT report seeds={seeds} sections={sections} sampled_fights={len(rows)}")
    return (len(seeds) == 2 and len(rows) == len(expected) and samples == expected
            and all(row.get("sections_total") == 4 and row.get("map_revision") == 9 for row in rows)
            and "## 4-section descents" in report)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("hunt_trace", type=Path)
    parser.add_argument("--measurement-dir", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    dragons = dragon_reports(args.output)
    hunt = hunt_report(args.output, args.hunt_trace)
    current = current_measurement(args.measurement_dir) if args.measurement_dir else True
    print(f"REPORTS legacy/sparse={dragons} hunt={hunt} measurement={current}")
    return int(not (dragons and hunt and current))


if __name__ == "__main__":
    raise SystemExit(main())
