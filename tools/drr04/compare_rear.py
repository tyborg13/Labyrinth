#!/usr/bin/env python3
"""Check decoded native rear poses without comparing PNG encoder metadata."""
import argparse
from pathlib import Path

from process_source import read, write


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    path = parser.parse_args().output
    left, right = (read(path / side / "rear/digests.json") for side in ("release", "branch"))
    changed = {name: [left.get(name), right.get(name)] for name in sorted(left.keys() | right.keys())
               if left.get(name) != right.get(name)}
    write(path / "rear_differences.json", changed)
    print(f"DRR04 REAR unchanged={str(not changed).lower()} differing_frames={len(changed)}")
    return int(bool(changed))


if __name__ == "__main__":
    raise SystemExit(main())
