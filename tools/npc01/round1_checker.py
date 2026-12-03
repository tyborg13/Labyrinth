"""Exercise the review cases on either side of the checker change."""
import copy
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from npc_lines_check import TABLE, matches, sample_picks, validate

NPC = "emaciated_man"
EFFECT = "mark_umbra_warning_seen"
PRODUCTION = json.loads(TABLE.read_text())
LEGACY = {"version": 1, "entries": PRODUCTION["entries"][:7]}


def rejects(table):
    try:
        validate(table)
    except ValueError as exc:
        return True, str(exc)
    return False, "accepted"


def main():
    rows = []
    for ident, name in (("graftwright_default", "03 empty_effect"), ("scavenger_shop_welcome", "03 foreign_effect")):
        table = copy.deepcopy(LEGACY)
        next(row for row in table["entries"] if row["id"] == ident)["effects"] = [EFFECT]
        rows.append((name, *rejects(table)))
    for ident in ("scavenger_shop_welcome", "graftwright_default"):
        table = copy.deepcopy(LEGACY)
        next(row for row in table["entries"] if row["id"] == ident)["lines"] = [{"text": "Proof", "bbcode": "[i]Proof[/i]"}]
        rows.append((f"11 panel_bbcode {ident}", *rejects(table)))
    sample = {"name": "resume", "run_counter": 7, "facts": {"first_meeting_seen": True},
              "memory": {NPC: {"presentation": "visit", "presented_id": "em_first_meeting", "seen_once": ["em_first_meeting"]}},
              "presentation": {NPC: "visit"}}
    actual = dict(sample_picks(LEGACY["entries"], sample))[f"{NPC}/entrance_greeting"]
    rows.append(("10 checker_pin", actual == "em_first_meeting", f"picked={actual}"))
    actual = matches(["vyraketh"], {"min": 1, "max": 1})
    rows.append(("12 list_counts", actual and not matches([], {"min": 1}), f"matches={actual}"))
    for name, passed, evidence in rows:
        print(f"NPC01 R1 CHECKER {name} {'PASS' if passed else 'FAIL'} {evidence}")
    return int(not all(row[1] for row in rows))


if __name__ == "__main__":
    raise SystemExit(main())
