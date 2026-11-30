#!/usr/bin/env python3
"""Compare the release and branch presentation receipts from table.gd."""

import json
import sys
from pathlib import Path

PRESERVED = ("title", "tokens", "plain", "tooltip", "no_icon")


def visible_words(receipt):
    return [word for row in receipt["visible"] for word in row if word]


def compare(release, branch):
    if not release or release.keys() != branch.keys():
        raise SystemExit("FEL48 FAIL release and branch cell inventories differ")
    changed = 0
    same = 0
    for key, before in sorted(release.items()):
        enemy, intent, surface = key.split("/")
        after = branch[key]
        for field in PRESERVED:
            if before.get(field) != after.get(field):
                raise SystemExit(f"FEL48 FAIL {key} changed {field}")
        for word in before.get("no_icon", []):
            print(f"FEL48 NO ICON {enemy} {intent} {surface} word={json.dumps(word, ensure_ascii=False)}")
        if before["visible"] == after["visible"]:
            if before != after:
                raise SystemExit(f"FEL48 FAIL {key} changed geometry with identical visible text")
            same += 1
            continue

        old_words = visible_words(before)
        new_words = visible_words(after)
        # The release table has one matching word per changed cell.
        remaining = old_words.copy()
        title = before["title"]
        match = next((index for index, word in enumerate(remaining)
                      if word.strip().casefold() == title.strip().casefold()), None)
        if match is None:
            raise SystemExit(f"FEL48 FAIL {key} changed without a whole-word match")
        remaining.pop(match)
        if remaining != new_words:
            raise SystemExit(f"FEL48 FAIL {key} changed more than the repeated word")
        if "widths" in before:
            if len({len(before["visible"]), len(after["visible"]),
                    len(before["widths"]), len(after["widths"])}) != 1:
                raise SystemExit(f"FEL48 FAIL {key} changed the number of action rows")
            rows = zip(before["visible"], after["visible"], before["widths"], after["widths"])
            for old_row, new_row, old_width, new_width in rows:
                follows_text = new_width == old_width if old_row == new_row else new_width < old_width
                if not follows_text:
                    raise SystemExit(f"FEL48 FAIL {key} row width did not follow its drawn words")
        print(f"FEL48 MOVE {enemy} {intent} {surface}", end="")
        for field, value in (("title", title), ("before", " · ".join(old_words)), ("after", " · ".join(new_words))):
            print(f" {field}={json.dumps(value, ensure_ascii=False)}", end="")
        print()
        changed += 1
    if not changed:
        raise SystemExit("FEL48 FAIL no duplicate was removed")
    print(f"FEL48 SAME {same}")
    print(f"FEL48 PASS changed={changed} same={same}")


if __name__ == "__main__":
    release_path, branch_path = map(Path, sys.argv[1:])
    compare(json.loads(release_path.read_text()), json.loads(branch_path.read_text()))
