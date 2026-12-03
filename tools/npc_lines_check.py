#!/usr/bin/env python3
"""Validate the NPC line schema and preview picks with authored sample facts.

For a Continue preview, set resume_entry[npc] to the checkpoint entry ID.
For a memory pin, set presentation[npc] and memory[npc].presentation to the
same visit key and provide memory[npc].presented_id.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
TABLE = ROOT / "data/npc_lines.json"
SAMPLES = ROOT / "tools/npc_lines_samples.json"
MOMENTS = {
    "emaciated_man": "entrance_greeting",
    "scavenger": "shop_greeting",
    "graftwright": "greeting",
}
FACT_TYPES = {
    **dict.fromkeys(("last_outcome", "last_killer", "last_killer_kind"), str),
    **dict.fromkeys((
        "last_section", "last_depth", "last_minutes", "runs_total", "victories_total",
        "defeat_streak", "victory_streak", "level", "levels_since_met", "section",
        "health_pct", "embers_held", "deck_size", "relic_count", "met_this_run",
        "times_met", "runs_since_met",
    ), (int, float)),
    **dict.fromkeys((
        "last_new_depth", "last_seeded", "first_meeting_seen", "awakening_due",
        "umbra_warning_due", "scavenger_shop_panel",
    ), bool),
    **dict.fromkeys((
        "last_dragons_slain", "last_first_kills", "dragons_ever", "dragons_slain_this_run",
        "seen_once", "recent",
    ), list),
}
EFFECTS = dict.fromkeys((
    "mark_emaciated_first_meeting_seen", "mark_emaciated_awakening_seen", "mark_umbra_warning_seen",
), "emaciated_man")
TOKENS = {"killer_name", "dragon_name", "section_name", "runs_total", "deck_name"}
TOKEN_PATTERN = re.compile(r"\{([^{}]+)\}")
ENTRY_FIELDS = {"id", "npc", "moment", "priority", "once", "cooldown_runs", "weight", "when", "effects", "lines"}


def number(value):
    return type(value) is int or (type(value) is float and math.isfinite(value))


def exact_type(value, expected):
    if expected == (int, float):
        return number(value)
    if expected is list:
        return isinstance(value, list) and all(isinstance(item, str) for item in value)
    return type(value) is expected


def condition_valid(condition, expected):
    if not isinstance(condition, dict):
        return exact_type(condition, expected)
    keys = set(condition)
    if keys == {"any"}:
        options = condition["any"]
        return isinstance(options, list) and bool(options) and all(exact_type(item, expected) for item in options)
    if keys == {"has"}:
        needed = condition["has"]
        return expected is list and (isinstance(needed, str) or exact_type(needed, list))
    if expected not in ((int, float), list) or not keys or keys - {"min", "max"}:
        return False
    return all(number(bound) for bound in condition.values()) and condition.get("min", -math.inf) <= condition.get("max", math.inf)


def fallback(entry, facts):
    return (
        entry["priority"] == 0 and not entry["once"] and entry["cooldown_runs"] == 0
        and entry["when"] == facts
        and not any(TOKEN_PATTERN.search(text) for line in entry["lines"] for text in line.values())
    )


def validate(table):
    if not isinstance(table, dict) or set(table) != {"version", "entries"} or type(table["version"]) is not int or table["version"] != 1 or not isinstance(table["entries"], list):
        raise ValueError("expected a version 1 table with an entries list")
    seen = set()
    for index, entry in enumerate(table["entries"]):
        if not isinstance(entry, dict) or set(entry) != ENTRY_FIELDS:
            raise ValueError(f"entry {index}: expected fields {', '.join(sorted(ENTRY_FIELDS))}")
        entry_id = entry["id"]
        if not isinstance(entry_id, str) or not entry_id.strip() or entry_id in seen:
            raise ValueError(f"entry {index}: invalid or duplicate id {entry_id!r}")
        seen.add(entry_id)
        npc = entry["npc"]
        if not isinstance(npc, str) or npc not in MOMENTS or MOMENTS[npc] != entry["moment"]:
            raise ValueError(f"{entry_id}: unknown NPC/moment")
        if type(entry["once"]) is not bool:
            raise ValueError(f"{entry_id}: once must be a boolean")
        for key in ("priority", "cooldown_runs", "weight"):
            value = entry[key]
            if type(value) is not int or not -(2**31) <= value < 2**31 or (key != "priority" and value < (1 if key == "weight" else 0)):
                raise ValueError(f"{entry_id}: invalid {key}")
        if not isinstance(entry["when"], dict):
            raise ValueError(f"{entry_id}: when must be an object")
        for key, condition in entry["when"].items():
            if key not in FACT_TYPES:
                raise ValueError(f"{entry_id}: unknown fact {key}")
            if not condition_valid(condition, FACT_TYPES[key]):
                raise ValueError(f"{entry_id}: invalid condition for {key}")
        effects = entry["effects"]
        if not isinstance(effects, list) or any(not isinstance(effect, str) or effect not in EFFECTS for effect in effects):
            raise ValueError(f"{entry_id}: unknown effect or invalid effects list")
        lines = entry["lines"]
        if not isinstance(lines, list) or (not lines and not (npc == "graftwright" and fallback(entry, {}))):
            raise ValueError(f"{entry_id}: only a Graftwright fallback may have empty lines")
        if effects and not lines:
            raise ValueError(f"{entry_id}: an empty greeting cannot have effects")
        for effect in effects:
            if EFFECTS[effect] != npc:
                raise ValueError(f"{entry_id}: {effect} belongs to {EFFECTS[effect]}")
        for line in lines:
            if not isinstance(line, dict) or "text" not in line or set(line) - {"text", "bbcode"}:
                raise ValueError(f"{entry_id}: each line requires text and accepts optional bbcode")
            if "bbcode" in line and npc != "emaciated_man":
                raise ValueError(f"{entry_id}: {npc} shows plain text only")
            for text in line.values():
                if not isinstance(text, str) or not text.strip():
                    raise ValueError(f"{entry_id}: line values must be nonempty strings")
                unknown = set(TOKEN_PATTERN.findall(text)) - TOKENS
                if unknown or re.search(r"[{}]", TOKEN_PATTERN.sub("", text)):
                    raise ValueError(f"{entry_id}: unknown or malformed token {sorted(unknown)}")
    for npc, moment in MOMENTS.items():
        rows = [entry for entry in table["entries"] if entry["npc"] == npc and entry["moment"] == moment]
        if any(fallback(entry, {}) for entry in rows):
            continue
        # Both released Scavenger surfaces need a permanent fallback.
        if npc == "scavenger" and all(any(fallback(entry, {"scavenger_shop_panel": panel}) for entry in rows) for panel in (False, True)):
            continue
        raise ValueError(f"{npc}/{moment}: missing priority-0 fallback")
    return table["entries"]


def matches(actual, condition):
    if not isinstance(condition, dict):
        return actual == condition
    if "any" in condition:
        return actual in condition["any"]
    if "has" in condition:
        values = condition["has"]
        if not isinstance(values, list):
            values = [values]
        return isinstance(actual, list) and all(value in actual for value in values)
    if isinstance(actual, list):
        actual = len(actual)
    return number(actual) and condition.get("min", -math.inf) <= actual <= condition.get("max", math.inf)


def pick(entries, npc, moment, facts, tokens, memory, run_counter, pinned_id=""):
    candidates = []
    for entry in entries:
        if (entry["npc"], entry["moment"]) != (npc, moment):
            continue
        entry_id = entry["id"]
        pinned = entry_id == pinned_id
        if not pinned:
            if entry["once"] and entry_id in memory.get("seen_once", []):
                continue
            last = memory.get("last_picked_runs", {}).get(entry_id)
            cooldown = entry["cooldown_runs"]
            if last is not None and cooldown > 0 and run_counter - last <= cooldown:
                continue
            if any(key not in facts or not matches(facts[key], condition) for key, condition in entry["when"].items()):
                continue
        needed = {token for line in entry["lines"] for text in line.values() for token in TOKEN_PATTERN.findall(text)}
        if any(not str(tokens.get(token, "")).strip() for token in needed):
            continue
        if pinned:
            return entry_id
        candidates.append(entry)
    preferred = [entry for entry in candidates if entry["id"] not in memory.get("recent", [])]
    candidates = preferred or candidates
    if not candidates:
        return None
    highest = max(entry["priority"] for entry in candidates)
    tied = [entry for entry in candidates if entry["priority"] == highest]
    digest = hashlib.sha256(f"{run_counter}|{npc}|{moment}".encode()).hexdigest()
    roll = int(digest[:12], 16) % sum(entry["weight"] for entry in tied)
    for entry in tied:
        roll -= entry["weight"]
        if roll < 0:
            return entry["id"]
    raise AssertionError("weighted NPC draw exceeded candidate weights")


def sample_picks(entries, sample):
    run_counter = sample["run_counter"]
    if type(run_counter) is not int or run_counter < 0:
        raise ValueError("sample run_counter must be a non-negative integer")
    for npc, moment in MOMENTS.items():
        facts = {"first_meeting_seen": False, "awakening_due": False, "umbra_warning_due": False,
                 "runs_total": 0, "scavenger_shop_panel": True}
        facts.update(sample.get("facts", {}))
        facts.update(sample.get("per_npc", {}).get(npc, {}))
        for fact, value in facts.items():
            if fact not in FACT_TYPES or not exact_type(value, FACT_TYPES[fact]):
                raise ValueError(f"sample {sample['name']}: invalid fact {fact}")
        tokens = {"runs_total": str(facts["runs_total"]), **sample.get("tokens", {})}
        if any(token not in TOKENS or not isinstance(value, str) for token, value in tokens.items()):
            raise ValueError(f"sample {sample['name']}: invalid token values")
        memory = sample.get("memory", {}).get(npc, {})
        visit = sample.get("presentation", {}).get(npc)
        pinned = sample.get("resume_entry", {}).get(npc, "")
        if not isinstance(pinned, str):
            raise ValueError(f"sample {sample['name']}: invalid checkpoint entry ID")
        if not pinned and visit and memory.get("presentation") == visit:
            pinned = memory.get("presented_id", "")
        yield f"{npc}/{moment}", pick(entries, npc, moment, facts, tokens, memory, run_counter, pinned)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--table", type=Path, default=TABLE)
    parser.add_argument("--samples", type=Path, default=SAMPLES)
    args = parser.parse_args(argv)
    try:
        entries = validate(json.loads(args.table.read_text(encoding="utf-8")))
        samples = json.loads(args.samples.read_text(encoding="utf-8"))
        rows = [
            f"{sample['name']}: " + ", ".join(f"{moment}={entry or '(none)'}" for moment, entry in sample_picks(entries, sample))
            for sample in samples
        ]
    except (OSError, ValueError, TypeError, KeyError, AttributeError) as error:
        print(f"NPC LINES CHECK: FAIL ({error})", file=sys.stderr)
        return 1
    print("\n".join(rows))
    print(f"NPC LINES CHECK: PASS ({len(entries)} entries, {len(rows)} sample fact sets)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
