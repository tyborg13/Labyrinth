"""Validate the measured sample, rank cases, and render the census report."""
from __future__ import annotations

from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import re
import shutil
import subprocess

UNIT = Path(__file__).resolve().parent
FLAGS = ("F1", "F1u", "F2", "F3", "F4", "F5", "F6", "F7")
KINDS = ("normal", "objective", "Guardian", "dragon")
LABELS = ("Detached", "Anonymous detached", "Shared", "Twins", "Buried zone",
          "Buried source", "Buried connector", "Crossing connector")
MEASURE_LINE = re.compile(r"FEL90 MEASURE PASS fights=(\d+) states=(\d+) view=1920x1080 ui_scale=1.0")


def measure_and_publish(scratch: Path, manifest: dict, run_probe, workers: int, case_count: int) -> tuple[int, int]:
    names = [f"seed-{seed:02}" for seed in manifest["seeds"]] + ["fixtures"]

    def measure(name: str) -> list[dict]:
        raw = scratch / f"{name}.bin"
        output = scratch / f"{name}.jsonl"
        log = run_probe("measure", scratch / f"{name}-measure.log", "--input", str(raw), "--output", str(output))
        pass_line = MEASURE_LINE.search(log)
        rows = [json.loads(line) for line in output.read_text().splitlines()]
        if (not pass_line or int(pass_line[2]) != len(rows)
                or int(pass_line[1]) != len({row["fight"] for row in rows})):
            raise RuntimeError(f"Incomplete measurement: {name}")
        print(f"FEL90 {name}: {pass_line[0]}", flush=True)
        return rows

    with ThreadPoolExecutor(max_workers=workers) as pool:
        rows = [row for group in pool.map(measure, names) for row in group]
    crosscheck(rows, manifest["seeds"])
    worst = sorted(rows, key=rank_key)[:case_count]
    selection = scratch / "selection.json"
    selection.write_text(json.dumps([{"id": row["id"], "input": row["input"]} for row in worst]) + "\n")
    bundle = scratch / "cases.bin"
    log = run_probe("bundle", scratch / "bundle.log", "--scratch", str(scratch), "--selection",
                    str(selection), "--output", str(bundle))
    if f"FEL90 BUNDLE PASS cases={case_count}" not in log:
        raise RuntimeError("Ranked-case bundle is incomplete")
    fights = len({(row["input"], row["fight"]) for row in rows})
    payload = {
        "schema": 1, "source_head": subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip(),
        "policy_sha256": manifest["policy_sha256"], "seeds": manifest["seeds"], "section_end": "II",
        "viewport": [1920, 1080], "ui_scale": 1.0, "cel_look": "all",
        "fights": fights, "worst": [row["id"] for row in worst], "states": rows,
    }
    # State records remain one JSON document while each turn occupies one
    # line, so an individual case can be located without expanding geometry.
    fields = json.dumps({k: v for k, v in payload.items() if k != "states"}, indent=2)
    records = ",\n".join("    " + json.dumps(row, separators=(",", ":")) for row in rows)
    (UNIT / "states.json").write_text(fields[:-2] + ',\n  "states": [\n' + records + "\n  ]\n}\n")
    (UNIT / "report.md").write_text(report(payload, worst))
    shutil.copyfile(bundle, UNIT / "cases.bin")
    return len(rows), fights


def crosscheck(rows: list[dict], seeds: list[int]) -> None:
    if len({row["id"] for row in rows}) != len(rows):
        raise ValueError("Duplicate state ID")
    ladder = defaultdict(list)
    fixtures = defaultdict(list)
    fights = defaultdict(list)
    for row in rows:
        if row["kind"] not in KINDS or set(row["flags"]) - set(FLAGS):
            raise ValueError(f"Unexpected fight kind or flag in {row['id']}")
        if row["sample"] == "ladder":
            ladder[row["seed"]].append(row)
        else:
            fixtures[row["sample"]].append(row)
        fights[row["input"], row["fight"]].append(row["turn"])
    if sorted(ladder) != seeds or any(group[-1]["section"] != 2 or group[-1]["kind"] != "dragon"
                                      for group in ladder.values()):
        raise ValueError("The ladder sample does not reach the Section II dragon on every seed")
    if len(fixtures) != 12 or any(len(group) != 6 for group in fixtures.values()):
        raise ValueError("Expected six turns for each of the 12 registered boss fixtures")
    if any(turns != list(range(turns[0], turns[-1] + 1)) for turns in fights.values()):
        raise ValueError("A fight has a missing or repeated player turn")


def rank_key(row: dict) -> tuple:
    involved = sum(bool(source["flags"]) for source in row["sources"].values())
    return (-len(row["flags"]), -involved, row["seed"], row["fight"], row["turn"], row["id"])


def ratio(count: int, total: int) -> str:
    return f"{count}/{total} ({count / total:.1%})" if total else "0/0 (—)"


def flag_counts(entries: list[dict]) -> Counter:
    return Counter(flag for entry in entries for flag in entry["flags"])


def rate_row(label: str, entries: list[dict]) -> str:
    counts = flag_counts(entries)
    total = len(entries)
    any_flag = sum(bool(entry["flags"]) for entry in entries)
    cells = [label, str(total), ratio(any_flag, total), *(ratio(counts[flag], total) for flag in FLAGS)]
    return "| " + " | ".join(cells) + " |"


def table_header(label: str, count: str) -> list[str]:
    return [f"| {label} | {count} | Any flag | " + " | ".join(FLAGS) + " |",
            "|---|" + "---:|" * (len(FLAGS) + 2)]


def breakdown(rows: list[dict], field: str) -> list[str]:
    groups = defaultdict(list)
    for row in rows:
        for source in row["sources"].values():
            keys = [source["type"]] if field == "type" else source["announced_intents"]
            for key in keys:
                groups[key].append(source)
    ordered = sorted(groups, key=lambda key: (
        -sum(bool(entry["flags"]) for entry in groups[key]) / len(groups[key]),
        -sum(bool(entry["flags"]) for entry in groups[key]), key))
    return [*table_header("Enemy type" if field == "type" else "Intent ID", "Source turns"),
            *(rate_row(f"`{key}`", groups[key]) for key in ordered)]


def quantity(count: int, noun: str) -> str:
    return f"{count} {noun}" + ("" if count == 1 else "s")


def worst_source(key: str, source: dict) -> str:
    n = source["numbers"]
    counts = {
        "F1": f"{n['zone_tiles']} zone tiles, 0 connectors",
        "F1u": f"{n['zone_tiles']} zone tiles, 0 connectors, anonymous",
        "F2": quantity(n["shared_tiles"], "shared tile"),
        "F3": f"{quantity(len(source['twins']), 'twin')} ({', '.join(source['twins'])})",
        "F4": f"{n['buried_zone_fraction']:.1%} of zone",
        "F5": f"{n['buried_source_fraction']:.1%} of sprite",
        "F6": f"{n['max_connector_part_buried_fraction']:.1%} of a connector",
        "F7": f"{n['max_part_tiles_crossed_per_owner']} tiles of one other zone",
    }
    status = "due" if source["due"] else "later"
    intents = ", ".join(source["announced_intents"]) or "—"
    flags = ", ".join(f"{flag} {counts[flag]}" for flag in FLAGS if flag in source["flags"])
    return f"- `{key}` {source['type']} · {intents} · {status} · {flags}"


def report(payload: dict, worst: list[dict]) -> str:
    rows = payload["states"]
    ladder = [row for row in rows if row["sample"] == "ladder"]
    fixtures = [row for row in rows if row["sample"] != "ladder"]
    counts = flag_counts(rows)
    defects = sum(bool(set(row["flags"]) - {"F1u"}) for row in rows)
    later = sum(not source["due"] for row in rows for source in row["sources"].values())
    due = sum(source["due"] for row in rows for source in row["sources"].values())
    missing = Counter(name for row in rows for name in row["missing_alpha_bounds"])
    order = sorted(FLAGS, key=lambda flag: (-counts[flag], flag))
    lead, second = order[:2]
    label = dict(zip(FLAGS, LABELS))
    findings = [
        f"- {label[lead]} ({lead}) occurred on {ratio(counts[lead], len(rows))} of player turns. "
        f"{label[second]} ({second}) occurred on {ratio(counts[second], len(rows))}.",
        f"- {ratio(defects, len(rows))} of turns had at least one flag other than F1u. "
        f"Anonymous detached sources appeared on {ratio(counts['F1u'], len(rows))} of turns.",
        f"- The most crowded tile had {max(row['max_owners'] for row in rows)} owners. "
        f"The most shared tiles in one turn was {max(len(row['shared_tiles']) for row in rows)}.",
        f"- Visible telegraph sources and public marks yielded {due} due and {later} later source-turn records.",
    ]
    if missing:
        findings.append(f"- {sum(missing.values())} occluder records had no usable alpha area. Details are in the state records.")
    f1_intents = Counter(
        (source["type"], source["intent"]) for row in rows for source in row["sources"].values()
        if "F1" in source["flags"])
    if len(f1_intents) == 1:
        (enemy, intent), count = f1_intents.most_common(1)[0]
        findings.append(f"- All {count} visible detachments (F1) had `{enemy}` using `{intent}`.")
    for flag in (lead, second, "F7"):
        sources = Counter(source["type"] for row in rows for source in row["sources"].values() if flag in source["flags"])
        if sources:
            top = ", ".join(f"`{name}` ({count})" for name, count in sources.most_common(3))
            findings.append(f"- The largest {flag} source-turn counts were {top}.")
    lines = [
        "# Threat ambiguity census", "",
        f"Base `{payload['source_head'][:10]}`. Best-policy ladder seeds 1–{payload['seeds'][-1]} through the Section II dragon reward, "
        f"plus {len(fixtures)} turns from boss fixtures. The sample has {len(rows):,} player turns in {payload['fights']} fights. "
        "The ladder refills Health before each fight and uses its existing route and combat policy. "
        "The brief refers to four dragons. This revision registers six, and the fixture sample includes each once, alongside all six Guardians. "
        "The raw records distinguish fixture and ladder turns.", "",
        "## Findings", "", *findings, "", "## Share of player turns", "",
        "Each cell counts turns with a flag at least once. A turn contributes once per flag however many creatures have it. "
        "Any flag includes F1u. Each early terminal ladder fight contributes every player turn reached. "
        "Dragon and Guardian fights use their own rows. Other special encounters and rooms with a goal other than Defeat All are objective fights.", "",
        *table_header("Fight kind", "Turns"), rate_row("Overall", rows),
        *(rate_row(kind, [row for row in rows if row["kind"] == kind]) for kind in KINDS),
        rate_row("Ladder only", ladder), rate_row("Fixtures only", fixtures), "",
        "## Flag definitions", "",
        *(f"- **{flag}** {definition}" for flag, definition in zip(FLAGS, (
            "A visible creature's zone misses its footprint and every 4-neighbor, with no connector drawn.",
            "The detached condition on an Umbra-hidden source.",
            "A tile belongs to at least two distinct creature zones.",
            "Same-type creatures have overlapping or 4-adjacent zones.",
            "More than 50% of the projected zone sits under later unit or prop sprites.",
            "More than 50% of the source sprite sits under later pillars or props.",
            "More than 40% of a drawn connector's centerline length sits under later sprites.",
            "One connector crosses more than two tiles of another creature's zone.",
        ))), "",
        "## Worst 12 states", "",
        "Ranked by distinct flags, then flagged creatures. Seed, fight and turn break ties. "
        "Fight numbers are within the seed or the fixture batch. The matching native filenames are `case-01.png` through `case-12.png`.", "",
    ]
    for i, row in enumerate(worst, 1):
        involved = {key: source for key, source in row["sources"].items() if source["flags"]}
        lines += [
            f"### {i:02d} · {row['id']} · {row['room']}", "",
            f"Seed {row['seed']}, Section {row['section']}, depth {row['depth']}, {row['kind']} fight {row['fight']}, "
            f"turn {row['turn']}. {quantity(len(row['flags']), 'flag')} across {quantity(len(involved), 'creature')}. "
            f"{quantity(len(row['shared_tiles']), 'shared tile')}, maximum {quantity(row['max_owners'], 'owner')} on one tile.", "",
            *(worst_source(key, source) for key, source in involved.items()), "",
        ]
    lines += [
        "## Enemy type rates", "",
        "The denominator is one creature per observed player turn with an intent badge, a public held mark or creature coverage. "
        "A creature with a badge but no zone can contribute to F5. F1 and F1u require a zone to detach. "
        "The tables list the types and intents observed, ordered by any-flag share and then flagged source-turn count.", "",
        *breakdown(rows, "type"), "", "## Intent ID rates", "",
        "The denominator is one co-present intent ID per creature per player turn. A held warning can survive a move change. "
        "If separate intent IDs share a creature's presentation, the creature's flags count for each present ID.", "",
        *breakdown(rows, "intent"), "", "## Measurement details", "",
        "- Player-turn starts are observed before the bot's first action. The native tape stores the run context and exact combat Variant for each turn.",
        "- The production board supplies visible coverage owners, hatched zone members, sockets, connector kind and baked shapes. "
        "Rule sockets remain in the coverage record. Creature-zone checks use creature groups.",
        "- The 1920×1080, 100% RunScene projection supplies floor geometry and painter order. Sprite overlap uses alpha bounding boxes in the rest pose. "
        "The census unions overlaps, excludes x-ray passes and keeps the same-tile drawing order. "
        "Area for F4 is the projected area of zone-member diamonds.",
        "- F6 uses the centerline of painted connector segments, with floor segments split by their draw layer and air arcs above ordinary scene sprites. "
        "F7 includes dash gaps on the same arc and counts each other creature's tiles once per connector.",
        "- The geometry results are headless measurements. Native captures and their semantic proof contract use the same RunScene and recorded states.",
        "", "[Every state record](states.json) · [Exact ranked-case snapshots](cases.bin)", "",
    ]
    return "\n".join(lines)
