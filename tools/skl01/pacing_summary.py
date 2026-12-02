"""Summarize holdable Embers at each distinct campfire on completed run-hunt seeds."""
import argparse
import json
from pathlib import Path
from statistics import quantiles

PERCENTILES = (10, 25, 50, 75, 90)
REPORTED_VISITS = (1, 2)


def read_samples(directory):
    samples = []
    for summary in sorted(directory.glob("seed-*/summary.json")):
        values = []
        for line in summary.with_name("godot.log").read_text().splitlines():
            if line.startswith("SKL01_CAMPFIRE "):
                values.append(int(json.loads(line.partition(" ")[2])["embers"]))
        samples.append(values)
    return samples


def summarize(samples, cost):
    print(f"Completed runs={len(samples)} reached any campfire={sum(bool(run) for run in samples)}")
    for visit in REPORTED_VISITS:
        values = [run[visit - 1] for run in samples if len(run) >= visit]
        count = len(values)
        if not count:
            print(f"Campfire {visit}: samples=0 percentiles=N/A afford=N/A")
            continue
        rankings = quantiles(values, n=100, method="inclusive") if count > 1 else [values[0]] * 99
        numbers = "/".join(f"{rankings[p-1]:g}" for p in PERCENTILES)
        afforded = sum(value >= cost for value in values)
        print(f"Campfire {visit}: samples={count} p10/p25/p50/p75/p90={numbers} afford={afforded}/{count} ({afforded/count:.1%})")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("campaign", type=Path)
    args = parser.parse_args()
    cost = json.loads(Path("data/progression_levels.json").read_text())["costs"]["2"]
    summarize(read_samples(args.campaign), cost)


if __name__ == "__main__":
    main()
