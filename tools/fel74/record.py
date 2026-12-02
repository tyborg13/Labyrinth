#!/usr/bin/env python3
"""Run the director's real-fight recorder with the fel-74 card-play probe."""

import argparse
from importlib import import_module
import os
from pathlib import Path
import runpy
import shutil
import sys
from unittest.mock import patch


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("recorder", type=Path)
    parser.add_argument("worktree", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--expect-chip", action="store_true")
    parser.add_argument("--reduced-motion", action="store_true")
    parser.add_argument("--case", choices=("quick-stab", "meteorfall", "pass-mid-chip", "refraction", "continue-meteorfall"), default="quick-stab")
    args, fixture_flags = parser.parse_known_args()

    recorder = args.recorder.resolve(strict=True)
    worktree = args.worktree.resolve(strict=True)
    output = args.output.parent.resolve() / args.output.name
    output.parent.mkdir(parents=True, exist_ok=True)
    evidence = (
        output, output.with_suffix(".mp4"), output.with_suffix(".json"),
        output.with_suffix(".avi"), output.parent / f"{output.stem}_frames",
    )
    if any(path.exists() or path.is_symlink() for path in evidence):
        parser.error("choose a fresh output path")

    here = Path(__file__).resolve().parent
    director_probe = recorder.with_name("real_fight_clip_probe.gd")
    copyfile = shutil.copyfile

    def copy_probe(source, destination, **kwargs):
        # The director recorder stages its default Pass-only probe in whichever
        # checkout is being recorded. Substitute only that staged script.
        if Path(source) == director_probe:
            if Path(destination).exists():
                raise FileExistsError(destination)
            source = here / "clip_probe.gd"
        return copyfile(source, destination, **kwargs)

    sys.path.insert(0, str(worktree / "tools"))
    visual = import_module("visual_probe_runner")
    visual_main = visual.main
    runner_result = []

    def validate_clip(argv):
        split = argv.index("--")
        result = visual_main([
            *argv[:split], "--proof-contract", str(here / "proof_contract.json"), *argv[split:]
        ])
        runner_result.append(result)
        return result

    argv = [str(recorder), str(worktree), str(output), "0", "--", "--seed", "7262032", "--label", "fel74", *fixture_flags]
    environment = {
        "FEL74_EXPECT_CHIP": str(int(args.expect_chip or args.case != "quick-stab")),
        "FEL74_CASE": args.case,
        "FEL74_REDUCED_MOTION": str(int(args.reduced_motion)),
    }
    with patch.object(sys, "argv", argv), patch.dict(os.environ, environment), \
            patch.object(shutil, "copyfile", copy_probe), patch.object(visual, "main", validate_clip):
        runpy.run_path(str(recorder), run_name="__main__")
    return runner_result[0]


if __name__ == "__main__":
    raise SystemExit(main())
