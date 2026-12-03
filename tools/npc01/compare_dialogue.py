#!/usr/bin/env python3
"""Compare the literal headless dialogue payloads produced by dialogue_snapshot.gd."""

import argparse
import hashlib
from pathlib import Path


def rows(path):
    return [line for line in path.read_bytes().splitlines(keepends=True) if line.startswith(b"NPC01 DIALOGUE ")]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("release", type=Path)
    parser.add_argument("branch", type=Path)
    args = parser.parse_args()
    release, branch = rows(args.release), rows(args.branch)
    if len(release) != 9 or release != branch:
        print(f"NPC01 DIALOGUE COMPARISON: FAIL ({len(release)} release rows, {len(branch)} branch rows)")
        for expected, actual in zip(release, branch):
            if expected != actual:
                print(f"release {expected!r}\nbranch  {actual!r}")
        return 1
    payload = b"".join(release)
    print(f"NPC01 DIALOGUE COMPARISON: PASS (9 byte-identical cases, {len(payload)} bytes, SHA-256 {hashlib.sha256(payload).hexdigest()})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
