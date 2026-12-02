"""Assemble the txt-57 claim ledger from audited claims and the headless transcript."""

import csv
import json
import re
from collections import Counter, defaultdict
from pathlib import Path

from event_claims import add_events
from other_claims import add_boons, add_depths, add_omens, add_services
from skill_claims import add_skills

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent


def data(name):
    return json.loads((ROOT / "data" / f"{name}.json").read_text())


def cell(value):
    return str(value).replace("|", "&#124;").replace("\n", " / ")


def table(columns, rows):
    return [
        "| " + " | ".join(columns) + " |",
        "| " + " | ".join("---" for _ in columns) + " |",
        *("| " + " | ".join(cell(x) for x in row) + " |" for row in rows),
        "",
    ]


def source(evidence):
    return ", ".join(f"`{path}`" for path in evidence.split(", "))


def inline(text):
    return re.sub(r"@(kw|term|icon)\(([^)]+)\)", lambda m: m[2].split("|")[-1] if "|" in m[2] else {
        "surface_fire": "Fire", "surface_ice": "Ice", "surface_electrified": "Electrified",
        "illuminate": "Light", "card_play": "Card Play", "ember": "Embers"
    }.get(m[2], m[2].replace("_", " ").capitalize()), text)


class Audit:
    def __init__(self):
        self.owners = {}
        self.census = defaultdict(set)
        with (ROOT / "tools/txt46/census.tsv").open() as handle:
            for row in csv.DictReader(handle, delimiter="\t"):
                self.census[row["id"]].add(row["surface"])
        self.cases = set()
        self.case_value = {}
        self.proof = defaultdict(dict)
        self.status = ""
        for line in (HERE / "proof.txt").read_text().splitlines():
            if line.startswith("TXT57 CASE "):
                _, _, owner, case, value = line.split(" ", 4)
                self.cases.add(f"{owner} {case}")
                self.case_value[f"{owner} {case}"] = json.loads(value)
            elif line.startswith("TXT57 PROBE DONE "):
                self.status = line
            elif line.startswith(("TXT57 EVENT ", "TXT57 SURFACE ", "TXT57 BOON ", "TXT57 OMEN ", "TXT57 DIALOGUE ")):
                _, category, key, value = line.split(" ", 3)
                if category == "EVENT":
                    depth, value = value.split(" ", 1)
                    key = (key, int(depth))
                self.proof[category][key] = json.loads(value)

    def owner(self, id, name, scope):
        self.owners[id] = {"name": name, "scope": scope, "rows": []}

    def claim(self, id, claim, evidence, case="", verdict="TRUE", setup="", actual="", surfaces=""):
        if case:
            for witness in case.split(", "):
                if witness not in self.cases:
                    raise ValueError(f"{id}: missing probe witness {witness}")
        if verdict == "FALSE" and not case:
            raise ValueError(f"{id}: FALSE without a witness")
        if verdict != "TRUE" and not (setup and actual and surfaces):
            raise ValueError(f"{id}: finding lacks a setup, observation or surface")
        self.owners[id]["rows"].append((claim, verdict, evidence, case, setup, actual, surfaces))

    def census_surfaces(self, id, *extra):
        return ", ".join(sorted(self.census[id].union(extra)))

    def render(self):
        counts = Counter(row[1] for owner in self.owners.values() for row in owner["rows"])
        lines = [
            "# txt-57 rules-truth audit", "",
            f"**{sum(counts.values())} claims · {counts['TRUE']} TRUE · {counts['FALSE']} FALSE · {counts['VAGUE']} VAGUE.**",
            "", f"Headless transcript in [proof.txt](proof.txt) ends with `{self.status}`.", "",
            "Each witness names a case in the transcript. Event choice probes build the live choice controls and compare preview IDs and amounts with the committed receipts and Continue offers at Depths 0 and 20. The Depth 20 fixture exercises the active Depth 15 event costs. Icon names in the ledger stand for the displayed icons.", "",
            "The skill trigger flashes carry an icon with an empty text field (`scripts/combat_skill_playback.gd:36`). Ranked values also propagate to combat card chips and contextual pop-ups. The Depth summary renders the Depth and score multiplier (`scripts/run_end_recap_overlay.gd:319`, `scripts/run_score_rules.gd:146`). The modifier sentences appear in New Descent.", "",
            "The txt46 TSV supplies census surface names where available. It predates schema 2 of the skill tree and does not enumerate the current skill plates, the opening boon cards, or the Depth picker. Those surfaces were traced in the checkout and read through their current formatting or controls.", "",
            "Gear has no passive stat fields. Equipping gear replaces the equipment card contribution to the deck. No gear stat feeds the hero panel, summons, Illusions, or relic stacking. Card rules printed by the gear previews and copied card inspectors are the prior card audit's scope.", "",
            "## Coverage", "",
        ]
        totals = (
            ("Gear", 72), ("Skill", 19), ("Skill rule", 8), ("Skill path", 6),
            ("Boon", 10), ("Boon dialogue", 8), ("Event choice", sum(len(e["choices"]) for e in data("events")["events"].values())),
            ("Omen", 11), ("Depth", 20), ("Service", 11),
        )
        lines += table(["Scope", "Audited", "In scope"], [
            (scope, sum(owner["scope"] == scope for owner in self.owners.values()), total)
            for scope, total in totals
        ])
        event_ids = {id.split("/")[0] for id, owner in self.owners.items() if owner["scope"] == "Event choice"}
        lines += [f"Event choices span {len(event_ids)} of 45 event definitions. Shared gear tooltips, dialogue branches and the Depth score line are counted separately from their catalogs.", "",
                  "## Owner summary", ""]
        summary = []
        true = []
        findings = []
        for id, owner in self.owners.items():
            rows = owner["rows"]
            tally = Counter(row[1] for row in rows)
            reference = f"{owner['name']} · `{id}`"
            summary.append((reference, owner["scope"], len(rows), tally["TRUE"], tally["FALSE"], tally["VAGUE"]))
            if rows and tally["TRUE"] == len(rows):
                true.append((reference, source(rows[0][2])))
            elif tally["FALSE"] or tally["VAGUE"]:
                findings.append((reference, rows))
        lines += table(["Owner", "Scope", "Claims", "TRUE", "FALSE", "VAGUE"], summary)
        lines += ["## Owners with findings", ""]
        for name, rows in findings:
            lines += [f"### {name}", ""]
            lines += self._claims_table(row for row in rows if row[1] != "TRUE")
        lines += ["## Claim ledger", ""]
        for name, rows in ((f"{owner['name']} · `{id}`", owner["rows"]) for id, owner in self.owners.items()):
            lines += [f"### {name}", ""]
            lines += table(["Claim", "Verdict", "Evidence", "Witness"], (
                (claim, verdict, source(evidence), f"`{case}`" if case else "Source trace")
                for claim, verdict, evidence, case, *_ in rows
            ))
        lines += ["## Chosen defaults", "",
                  "The probe uses seed 57, a 10×10 stone combat board with a wall border and 60-Health units. Event fixtures use 17 of 40 Health, 240 held Embers, two pack consumables and three spell slots. Event choice controls use an 18-point headless fixture. Threshold, price, roster and positioning fixtures are local to the probe scripts. The two checkpoint names are `user://txt57_event.save` and `user://txt57_omens.save` in the task runner's isolated home.", ""]
        lines += ["## Not audited", "",
                  "The catalog pass covers each listed owner. The probe samples concrete seeded reward rolls, rather than enumerating every possible deck, room and offer combination. The Demo export gate was source-traced and the standard build branch was exercised headless. Relic descriptions embedded in the two boon choices retain their prior relic audit.", "",
                  "## All-TRUE owners", ""]
        lines += table(["Owner", "Key evidence"], true)
        return "\n".join(lines)

    @staticmethod
    def _claims_table(rows):
        return table(["Claim", "Verdict", "Evidence", "Breaking case", "Actual behaviour", "Surfaces", "Witness"], (
            (claim, verdict, source(evidence), setup, actual, surfaces, f"`{case}`" if case else "Source trace")
            for claim, verdict, evidence, case, setup, actual, surfaces in rows
        ))


def add_gear(audit):
    equipment = data("equipment")
    cards = data("cards")
    for id, spec in equipment.items():
        audit.owner(id, spec["name"], "Gear")
        case = f"{id} tooltip_and_equip"
        audit.claim(id, f"Tooltip slot header shows {spec['slot'].capitalize()}.",
                    "scripts/item_preview_builders.gd:102, scripts/run_engine.gd:1504", case)
        audit.claim(id, f"Tooltip rarity header shows {spec['rarity'].capitalize()}.",
                    "scripts/item_preview_builders.gd:102, scripts/game_data.gd:435", case)
        for card in spec["cards"]:
            audit.claim(id, f"The {cards[card]['name']} thumbnail is a card contributed to the deck by this equipped piece.",
                        "scripts/item_preview_builders.gd:112, scripts/game_data.gd:460, scripts/run_deck.gd:180", case)
    id = "gear_shared"
    audit.owner(id, "Shared gear rules", "Gear shared")
    audit.claim(id, "Step on the pickup to claim it.", "scripts/combat_engine.gd:7926",
                "gear_shared pickup", "VAGUE", "Blink onto the Iron Cleaver pickup north of the hero.",
                "Landing with Blink collects the gear just as walking does.",
                audit.census_surfaces("board_pickup", "combat board gear pickup tooltip"))
    audit.claim(id, "Unclaimed gear crumbles when combat ends.", "scripts/combat_engine.gd:3532",
                "gear_shared pickup", "VAGUE", "Finish combat without entering the gear tile.",
                "Victory resolves the unclaimed gear as missed, and the text does not say whether the rule refers to victory or other combat endings.",
                audit.census_surfaces("board_pickup", "combat board gear pickup tooltip"))
    audit.claim(id, "Locked in combat.", "scripts/run_scene.gd:32892, scripts/run_engine.gd:1485",
                "gear_shared lock", "VAGUE", "Open an equipment tooltip while the reward overlay owns input after victory.",
                "The tooltip shows the same lock caption in reward mode, when equipping is unavailable outside combat.",
                "shared gear tooltip in the in-run gear panel, pre-battle, and boons; combat board pickup uses separate copy")
    audit.claim(id, "Changing equipment has no passive combat stats even with a mixed loadout.",
                "scripts/run_engine.gd:1524, scripts/combat_engine.gd:602", "gear_shared metadata_only")


def main():
    audit = Audit()
    datasets = {name: data(name) for name in ["skills", "opening_boons", "events", "depths"]}
    add_gear(audit)
    add_skills(audit, datasets["skills"])
    add_boons(audit, datasets["opening_boons"])
    add_events(audit, datasets["events"], inline)
    add_omens(audit, datasets["events"]["omens"], inline)
    add_depths(audit, datasets["depths"])
    add_services(audit)
    (HERE / "report.md").write_text(audit.render())


if __name__ == "__main__":
    main()
