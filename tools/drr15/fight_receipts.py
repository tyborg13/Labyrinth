"""Check that headless base and branch takes start from one verified state."""
from pathlib import Path
import sys

from adopt import read


def main(out, takes):
    fields = ("initial_run_sha256", "combat_state_sha256", "size", "ui_scale", "fps")
    for take in takes:
        base, branch = (read(out / side / take / "take.json") for side in ("release", "branch"))
        differing = [key for key in fields if not base.get(key) or base[key] != branch.get(key)]
        if differing:
            raise ValueError(f"{take}: matched sequence differs in {differing}")
        print(f"DRR15 MATCHED {take} base_frames={base['frames']} branch_frames={branch['frames']} PASS")


if __name__ == "__main__":
    main(Path(sys.argv[1]), sys.argv[2:])
