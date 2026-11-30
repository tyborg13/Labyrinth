"""Exercise the native archive gate with independent log layouts."""
import argparse
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
SHUTDOWN = (
    "ERROR: 2 resources still in use at exit (run with --verbose for details).\n"
    "   at: clear (core/io/resource.cpp:810)\n"
)
IDLE = "base/idle/runner.log"
CENSUS = "census/fel35/branch/runner.log"


def run(proof, root):
    full = ["fixture.log", IDLE]
    full += [f"{side}/{take}/runner.log" for side in ("reference", "branch")
             for take in ("gallery", "rest", "idle")]
    full += [f"census/fel{variant}/{side}/runner.log" for variant in (33, 35)
             for side in ("base", "branch")]
    fixtures = {
        "clean": ({}, True),
        "matched-shutdown": ({IDLE: SHUTDOWN, "branch/idle/runner.log": SHUTDOWN}, True),
        "csi-script-error": ({"branch/gallery/runner.log": "\x1b[31mSCRIPT ERROR: failed\x1b[0m\n"}, False),
        "shader-error": ({"branch/gallery/runner.log": "\x1b[31mSHADER ERROR: failed\x1b[0m\n"}, False),
        "unbased-shutdown": ({"branch/gallery/runner.log": SHUTDOWN}, False),
        "wrong-take-shutdown": ({IDLE: SHUTDOWN, "branch/gallery/runner.log": SHUTDOWN}, False),
        "reference-only-error": ({"reference/gallery/runner.log": "ERROR: archived reference issue\n"}, True),
        "missing-idle-with-gallery": ({IDLE: None, "base/gallery/runner.log": "clean\n"}, False),
        "fixture-error": ({"fixture.log": "ERROR: injected fixture error\n"}, False),
        "census-error": ({CENSUS: "\x1b[31mERROR: injected census error\x1b[0m\n"}, False),
        "missing-census": ({CENSUS: None}, False),
        "different-origin": ({IDLE: SHUTDOWN, "branch/idle/runner.log": SHUTDOWN.replace(":810", ":811")}, False),
    }
    short = [log for log in full if log == "fixture.log" or "/gallery/" in log or "/rest/" in log]
    census = [log.removeprefix("census/") for log in full if log.startswith("census/")]
    cases = [(case, "full", full, overrides, expected)
             for case, (overrides, expected) in fixtures.items()]
    cases += [
        ("short-stale-base", "short", short,
         {"base/gallery/runner.log": SHUTDOWN, "branch/gallery/runner.log": SHUTDOWN}, False),
        ("short-clean", "short", short, {}, True),
        ("short-missing-fixture", "short", short, {"fixture.log": None}, False),
        ("standalone-census-clean", "census", census, {}, True),
        ("standalone-census-error", "census", census,
         {"fel35/branch/runner.log": "ERROR: injected census error\n"}, False),
    ]
    passed = True
    for case, mode, expected_logs, overrides, expected in cases:
        archive = root / case
        logs = dict.fromkeys(expected_logs, "clean\n")
        logs.update(overrides)
        for log, contents in logs.items():
            if contents is None:
                continue
            path = archive / log
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(contents)
        command = [sys.executable, str(proof), "native-errors", str(archive)]
        if mode != "full":
            command += ["--archive-mode", mode]
        result = subprocess.run(command, check=False, capture_output=True, text=True)
        print(result.stdout, end="")
        print(result.stderr, end="")
        matches = result.returncode == (0 if expected else 1)
        print(f"FEL38 GATE_ARCHIVE case={case} exit={result.returncode} "
              f"expected={0 if expected else 1} {'PASS' if matches else 'FAIL'}")
        passed &= matches
    print(f"FEL38 GATE_ARCHIVE cases={len(cases)} {'PASS' if passed else 'FAIL'}")
    return int(not passed)


def replay(proof, captures, archive):
    for file in ["fixture.log"] + [
        f"{side}/{take}/{name}"
        for side in ("reference", "branch")
        for take in ("gallery", "rest")
        for name in ("runner.log", "manifest.json", "takes.json")
    ]:
        target = archive / file
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(captures / file, target)
    command = [sys.executable, str(proof)]
    audited = subprocess.run(command + ["native-errors", str(archive), "--archive-mode", "short"],
                             check=False, capture_output=True, text=True)
    print(audited.stdout, end="")
    print(audited.stderr, end="")
    if audited.returncode:
        print("FEL38 GATE_REPLAY pixel_comparison=blocked FAIL")
        return 1
    compared = subprocess.run(command + ["native-short", str(archive), str(ROOT / "tools/fel37/short_roster.json")],
                              check=False, capture_output=True, text=True)
    print(compared.stdout, end="")
    print(compared.stderr, end="")
    report = json.loads((archive / "comparison/native-errors.json").read_text())
    reference = len(report["sides"]["reference"]["unexpected"])
    branch = len(report["sides"]["branch"]["unexpected"])
    passes = report["passed"] and reference > 0 and branch == 0 and compared.returncode == 0
    print(f"FEL38 GATE_REPLAY reference_errors={reference} branch_errors={branch} "
          f"comparison_exit={compared.returncode} {'PASS' if passes else 'FAIL'}")
    return int(not passes)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--proof", type=Path, default=ROOT / "tools/fel37/proof.py")
    parser.add_argument("--pinned-captures", type=Path)
    parser.add_argument("--replay-out", type=Path)
    options = parser.parse_args()
    if options.pinned_captures:
        if options.replay_out is None:
            parser.error("--pinned-captures requires --replay-out")
        raise SystemExit(replay(options.proof, options.pinned_captures, options.replay_out))
    with tempfile.TemporaryDirectory(prefix="fel38-gate-") as folder:
        raise SystemExit(run(options.proof, Path(folder)))
