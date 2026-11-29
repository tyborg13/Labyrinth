#!/usr/bin/env python3
"""Record exact production chip rectangles from the existing Threats at Rest fixtures."""

import argparse
import json
from pathlib import Path
import subprocess
import tempfile


HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SUITE = "res://tests/suites/intent_chip_placement_suite.gd"
MARKER = "GFIX58 RECTS "
SNAPSHOT = """
func _record_chip_rects(label: String) -> void:
	var stage: Node = _canvas.get_child(0)
	var board: Control = stage.get_node("BoardUnderlay/CombatBoard")
	var badges: Array = board.presentation.get("threats_at_rest", {}).get("badges", [])
	ChipRects.record("live capture " + label, Badges.layouts(board, badges))
"""


def record(output):
    output.mkdir()
    with tempfile.TemporaryDirectory(prefix=".rects-", dir=HERE) as scratch:
        directory = Path(scratch)
        suite = (ROOT / SUITE.removeprefix("res://")).read_text()
        suite = suite.replace("extends RefCounted", _preload("extends RefCounted"), 1)
        suite = suite.replace(
            '	var sole_check: Dictionary = SoleAssertions.check(',
            '	ChipRects.record(label, layouts)\n	var sole_check: Dictionary = SoleAssertions.check(',
            1,
        )
        suite_path = directory / "placement_suite.gd"
        suite_path.write_text(suite)
        threat = (ROOT / "tests/threats_at_rest_test.gd").read_text()
        threat = threat.replace(SUITE, "res://" + suite_path.relative_to(ROOT).as_posix())
        threat = threat.replace("extends SceneTree", _preload("extends SceneTree"), 1)
        threat = threat.replace(
            "func _capture(name: String) -> void:\n",
            "func _capture(name: String) -> void:\n	_record_chip_rects(name)\n",
            1,
        )
        threat_path = directory / "threats.gd"
        threat_path.write_text(threat + SNAPSHOT)
        command = [
            "python3", "tools/godot_task_runner.py", "--task-id", "gfix-58", "--stream", "--",
            "godot", "--headless", "--path", ".", "--script", str(threat_path.relative_to(ROOT)),
        ]
        log = output / "runner.log"
        with log.open("w") as stream:
            status = subprocess.run(command, cwd=ROOT, stdout=stream, stderr=subprocess.STDOUT)
        lines = log.read_text().splitlines()
        records = [json.loads(line.removeprefix(MARKER)) for line in lines if line.startswith(MARKER)]
        if not records or not any(row["label"].startswith("live capture ") for row in records):
            raise SystemExit(f"Missing fixture records. Read {log}.")
        result = next(line for line in lines if line.startswith("THREATS AT REST TEST RESULT:"))
        write_json(output / "rects.json", records)
        print(result)
        print(f"Recorded {len(records)} fixture states and {sum(len(row['chips']) for row in records)} chip rectangles")
        return status.returncode


def _preload(header):
    return header + '\n\nconst ChipRects = preload("res://tools/gfix58/chip_rects.gd")'


def compare(before, after, output):
    first = json.loads(before.read_text())
    second = json.loads(after.read_text())
    if [row["label"] for row in first] != [row["label"] for row in second]:
        raise SystemExit("Fixture labels or order differ between runs.")
    changes = []
    dragon = []
    count = 0
    for old, new in zip(first, second):
        if old["chips"].keys() != new["chips"].keys():
            raise SystemExit(f"Chip keys differ for {old['label']}.")
        count += len(old["chips"])
        for key, old_rect in old["chips"].items():
            new_rect = new["chips"][key]
            if old["label"].startswith("dragon_crowded ") and key == "enemy_1":
                dragon.append({"fixture": old["label"], "key": key, "before": old_rect, "after": new_rect})
            if old_rect != new_rect:
                changes.append({"fixture": old["label"], "key": key, "before": old_rect, "after": new_rect})
    write_json(output, {"fixture_states": len(first), "chip_rects": count, "dragon": dragon, "changes": changes})
    print(f"GFIX58 RECT DIFF: {len(first)} fixture states; {count} chip rectangles; {len(changes)} changed")
    return int(any(not row["fixture"].startswith("dragon_crowded ") for row in changes))


def write_json(path, data):
    path.write_text(json.dumps(data, indent=2) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    modes = parser.add_subparsers(dest="mode", required=True)
    snapshot = modes.add_parser("record")
    snapshot.add_argument("output_dir", type=Path)
    diff = modes.add_parser("compare")
    diff.add_argument("before", type=Path)
    diff.add_argument("after", type=Path)
    diff.add_argument("output", type=Path)
    args = parser.parse_args()
    if args.mode == "record":
        raise SystemExit(record(args.output_dir))
    raise SystemExit(compare(args.before, args.after, args.output))
