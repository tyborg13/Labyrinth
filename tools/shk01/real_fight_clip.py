"""Run the thrall, capacitor, mortar, or crawler Shock clip with the director's movie runner."""
from pathlib import Path
import runpy
import shutil
import sys
from unittest.mock import patch

DIRECTOR = (Path(__file__).resolve().parents[3] / "peer-benchmark" / "spec" /
            "peer_benchmark" / "director_tools" / "real_fight_clip.py")
PROBE = Path(__file__).with_name("clip_probe.gd")


def main():
    sys.path.insert(0, str(PROBE.parents[1]))
    import visual_probe_runner as visual

    original = shutil.copyfile
    original_visual_main = visual.main

    def copy_with_shock_input(source, target, **kwargs):
        if Path(source) == DIRECTOR.with_name("real_fight_clip_probe.gd"):
            source = PROBE
        return original(source, target, **kwargs)

    def capture_with_contract(args):
        index = args.index("--")
        contract = str(PROBE.with_name("clip_contract.json"))
        return original_visual_main(args[:index] + ["--proof-contract", contract] + args[index:])

    with patch("shutil.copyfile", new=copy_with_shock_input), patch.object(visual, "main", new=capture_with_contract):
        runpy.run_path(str(DIRECTOR), run_name="__main__")


if __name__ == "__main__":
    main()
