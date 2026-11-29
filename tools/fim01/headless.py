#!/usr/bin/env python3
"""Run the FIM01 dialogue and heading witnesses and compare lesson copy to release."""
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
CATALOG = "scripts/contextual_combat_tutorial.gd"
BASELINE = "0f0f74df97260cd02d74abb250add33954e84450"
VOICE_ENTRY = re.compile(rb'^\t\t"voice": "[^"\r\n]*",\r?\n', re.MULTILINE)


def main() -> int:
    prefix = [sys.executable, "tools/godot_task_runner.py", "--task-id", "fim-01",
              "--stream", "--", "godot", "--headless", "--path", ".", "--script"]
    passed = True
    for script in ("tests/combat_hud_dialogue_input_test.gd", "tools/fim01/heading_probe.gd"):
        passed = subprocess.run([*prefix, script], cwd=ROOT).returncode == 0 and passed
    release = subprocess.check_output(["git", "show", f"{BASELINE}:{CATALOG}"], cwd=ROOT)
    catalog = (ROOT / CATALOG).read_bytes()
    # The director's kicker fix (CARD PLAYS in capitals) is the one intended non-voice change.
    catalog = catalog.replace(b'"kicker": "CARD PLAYS"', b'"kicker": "Card Plays"')
    unchanged = VOICE_ENTRY.sub(b"", catalog) == release
    print(f"FIM01 RULES_TEXT unchanged={str(unchanged).lower()}", flush=True)
    if passed and unchanged:
        print("FIM01 PASS", flush=True)
        return 0
    return 1


if __name__ == "__main__":
    sys.exit(main())
