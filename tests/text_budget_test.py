"""Approved UX-04 copy, hard word budgets, and explicit concept coverage."""
import json
import re
import unittest
from pathlib import Path

from marked_glossary_contract import MARKED_DEFINITION, MARKED_RETIRED, marked_glossary_supersession
from trap_copy_contract import MARKED_DEFINITION as TXT27_MARKED_DEFINITION, TRAP_DEFINITION
from burst_glossary_contract import BURST_ALIASES, BURST_DEFINITIONS, BURST_NAMES, BURST_RETIRED

from burst_glossary_contract import PLAYABILITY_COPY as PLA04_COPY  # pla-04 + pla-06 supersessions

ROOT = Path(__file__).resolve().parents[1]
# Read the renderer's grammar rather than maintaining a narrower Python copy.
SYNTAX = (ROOT / "scripts/inline_token_syntax.gd").read_text()


def syntax_pattern(name):
    literal = re.search(rf"^const {name}: String = (.+)$", SYNTAX, re.MULTILINE)[1]
    return re.compile(json.loads(literal))


TOKEN = syntax_pattern("TOKEN_PATTERN")
TOKEN_START = syntax_pattern("TOKEN_START_PATTERN")
FLURRY_RETIREMENT = json.loads((ROOT / "tests/fixtures/flurry_retirement_copy.json").read_text())
PLA08_COPY = json.loads((ROOT / "tests/fixtures/pla08_light_vision_copy.json").read_text())
TXT20_COPY = json.loads((ROOT / "tests/fixtures/txt20_rules_copy.json").read_text())
TXT13_APPROVED_COPY = json.loads((ROOT / "tests/fixtures/txt13_approved_copy.json").read_text())
TXT47_RELIC_DESCRIPTIONS = {
    "changelings_rattle": "When an enemy destroys your @term(illusion), that enemy gains @kw(stagger) 3 and @term(expose) 2.",
    "widow_thread": "While you have an @term(illusion), your attacks also give @term(expose) 1.",
    "glassway_compass": "Your @kw(move) and @kw(blink) can end on one of your @term(illusion|Illusions) to @kw(swap) with that Illusion, skipping the tiles between.",
}
# sta-01 and flu-01 supersede these records; keep protected design sources verbatim.
RETIRED_TERMS = {"dive", "veil", "aoe", *FLURRY_RETIREMENT["retired_glossary_ids"]}
TEXT_ONLY = {"wait", "movement"}
ROLLOUT_PRONOUN = re.compile(r"\b(?:it|its|they|them|their)\b", re.IGNORECASE)


def read(path):
    return json.loads((ROOT / path).read_text())


def words(text):
    return len(re.sub(r"\[[^]]*\]", "", TOKEN.sub("TOKEN", text)).split())


def strings(value):
    if isinstance(value, str):
        yield value
    elif isinstance(value, dict):
        for child in value.values():
            yield from strings(child)
    elif isinstance(value, list):
        for child in value:
            yield from strings(child)


def malformed_tokens(text):
    complete = {match.start() for match in TOKEN.finditer(text)}
    return [text[match.start():] for match in TOKEN_START.finditer(text) if match.start() not in complete]


def glossary_keys(glossary):
    aliases = {alias.lower(): e["id"] for e in glossary.values() for alias in e["aliases"]}
    candidates = {}
    for entry in glossary.values():
        for term in [entry["name"], *entry["aliases"]]:
            candidates[term] = entry["id"] if term not in candidates or candidates[term] == entry["id"] else ""
    aliases.update({term.lower(): key for term, key in candidates.items() if key})
    return set(glossary) | set(aliases)


def token_errors(text, keys):
    errors = [f"malformed {token}" for token in malformed_tokens(text)]
    errors += [f"unresolved {match[0]}" for match in TOKEN.finditer(text) if match[2].lower() not in keys]
    return errors


class TextBudgetTest(unittest.TestCase):
    def setUp(self):
        self.glossary = {e["id"]: e for e in read("data/glossary.json")}

    def test_glossary_matches_approved_copy_and_budget(self):
        approved = read("spec/peer_benchmark/staged/text/glossary_rewrite.json")
        self.assertTrue(approved["final"])
        approved_live = {e["id"]: e for e in approved["entries"] if not e.get("deleted")}
        self.assertEqual(len(approved_live), 147)
        live = {key: entry for key, entry in approved_live.items() if key not in RETIRED_TERMS}
        live.pop("mirror")
        # tt-01 supersedes glossary definitions only; retain the original
        # approved identities, aliases, entry set and word-budget assertions.
        short_copy = {e["id"]: e["tooltip"]
                      for e in read("spec/peer_benchmark/staged/tt-01/tooltips.json")["entries"]}
        short_copy.update({e["id"]: e["text"] for e in
                           read("spec/peer_benchmark/staged/tt-02/card_panels.json")["glossary_edits"]})
        short_copy = {key: text for key, text in short_copy.items() if key not in RETIRED_TERMS}
        self.assertTrue(RETIRED_TERMS.isdisjoint(self.glossary))
        short_copy.pop("mirror")
        short_copy["retaliate"] = "Until its next turn, whoever hits this unit up close takes that much damage."
        short_copy["traps"] = TRAP_DEFINITION
        self.assertTrue(set(short_copy).issubset(live))
        self.assertEqual(len(live), 142)
        # mrk-01 replaces four keywords with Marked, without rewriting the
        # historical director source or relaxing any other copy/word budget.
        live = marked_glossary_supersession(live)
        short_copy = {key: text for key, text in short_copy.items() if key not in MARKED_RETIRED}
        short_copy["marked"] = MARKED_DEFINITION
        short_copy.update(TXT13_APPROVED_COPY["glossary_definitions"])
        short_copy["surface_rubble"] = "Costs 2 Movement to leave."
        short_copy["skate"] = "This turn Ice costs you no Movement and doesn't Expose you."
        # spl-01 (owner APPROVED 2026-11-16) adds the Splits keyword, after the historical director source.
        live["splits"] = {"id": "splits", "name": "Splits", "aliases": ["split"],
                          "definition": "When it dies, it splits into smaller enemies next to it."}
        # trn-01 (owner APPROVED 2026-11-19, worldspine-outcrop-1): Worldspine raises ordinary Outcrops, so its
        # separate glossary entry is retired in favour of the one Outcrop entry.
        live.pop("worldspines")
        # pla-04 (owner-approved playability plan 2026-11-20): one Burst entry
        # replaces Detonate, Discharge and Shatter Illusion; Terrain Burst's
        # remaining enemy use is Groundsplit; Arc Burst is Arc Lash.
        for key in BURST_RETIRED:
            live.pop(key)
        for key, name in BURST_NAMES.items():
            live[key] = dict(live[key], name=name, aliases=BURST_ALIASES[key], current_name=name)
        short_copy.update(BURST_DEFINITIONS)
        for key in PLA08_COPY["retired"]:
            live.pop(key)
        for key in ("surface_consume", "quicken", "next_attack"):
            live.pop(key)
        short_copy.update(PLA08_COPY["definitions"])
        short_copy.update(TXT20_COPY["glossary_definitions"])
        short_copy.update(read("tests/fixtures/pla01_exception_strip.json")["glossary"])
        short_copy.update(marked=TXT27_MARKED_DEFINITION, traps=TRAP_DEFINITION)
        short_copy["rewards"] = "After combat, choose a reward."  # txt-42 r3, owner approved 2026-11-27
        vrb02 = read("tests/fixtures/vrb02_glossary.json")
        # 125 minus the twelve merge sources and eight plain-sentence ids
        # (the fixture names each of them, with surface_relocate below).
        for retired in vrb02["merges"].keys() | vrb02["plain_cards"].keys() | {"surface_relocate"}:
            live.pop(retired)
        short_copy.update(item=vrb02["item_definition"], element_earth=vrb02["earth_definition"])
        # dmo-04 (owner APPROVED 2026-12-04, demo-map-one-section): full-game runs have 4 sections.
        short_copy["run"] = "One journey through 4 sections, each ending in a dragon."
        live = {key: row for key, row in live.items() if not key.startswith("skill_") or key == "skill_point"}
        expected_skill_ids = {"skill_" + key for key in read("data/skills.json")["skills"]}
        self.assertEqual(set(self.glossary), set(live) | expected_skill_ids)
        self.assertEqual({key: row["legacy_ids"] for key, row in self.glossary.items() if "legacy_ids" in row},
                         vrb02["legacy_ids"])
        for key, source in live.items():
            with self.subTest(entry=key):
                actual = self.glossary[key]
                self.assertEqual(actual["name"], source["name"])
                self.assertEqual(actual["definition"], short_copy.get(key, source["definition"]))
                if key in PLA08_COPY["definitions"]:
                    self.assertIsNone(ROLLOUT_PRONOUN.search(actual["definition"]))
                self.assertTrue(set(source["aliases"]).issubset(actual["aliases"]))
                if source.get("current_name") and source["current_name"] != source["name"]:
                    self.assertIn(source["current_name"], actual["aliases"])
                # trp-01 explicitly replaces the former short copy with this
                # exact approved definition; every other term keeps its budget.
                if key == "traps":
                    self.assertLessEqual(words(actual["definition"]), words(TRAP_DEFINITION))
                else:
                    self.assertLessEqual(words(actual["definition"]), 20)
                self.assertEqual(actual["icon"] is None, key in TEXT_ONLY)
        self.assertIn("chain_discharge", self.glossary["charge"]["aliases"])
        self.assertNotIn("chain_discharge", self.glossary["chain"]["aliases"])
        self.assertNotIn("raise_terrain", self.glossary)
        self.assertEqual(self.glossary["outcrop"]["icon"], "outcrop")

    def test_relics_match_approved_copy_and_budget(self):
        relics = read("data/relics.json")
        txt13 = TXT13_APPROVED_COPY["relic_descriptions"]
        superseded = FLURRY_RETIREMENT["relic_descriptions"] | txt13 | PLA04_COPY["relic_descriptions"] | PLA08_COPY["relic_descriptions"]
        edits = {edit["id"]: edit for edit in read("spec/peer_benchmark/staged/txt-26/text_edits.json")}
        approved_copy = read("tests/fixtures/txt35_relic_copy.json") | read("tests/fixtures/vrb01_relic_copy.json") | read("tests/fixtures/vrb02_glossary.json")["relic_copy"]

        def apply_director_edit(relic_id, description):
            edit = edits.get(relic_id)
            if edit:
                self.assertIn(edit["old"], description)
                return description.replace(edit["old"], edit["new"], 1)
            return description

        active = retired = 0
        for source in read("spec/peer_benchmark/staged/text/relic_rewrite.json"):
            with self.subTest(relic=source["id"]):
                actual = relics[source["id"]]
                self.assertEqual(actual["name"], source["name"])
                description = superseded.get(source["id"], source["description"])
                if source["id"] == "cragbound_gauntlet" and source["id"] not in TXT20_COPY["relic_descriptions"]:
                    description = "Your @kw(element_earth) @kw(ranged) attacks and attacks that hit an area also raise a 3-@term(health) @kw(outcrop) on an empty floor target."
                expected = TXT20_COPY["relic_descriptions"].get(source["id"], description)
                expected = apply_director_edit(source["id"], expected)
                expected = approved_copy.get(source["id"], expected)
                expected = TXT47_RELIC_DESCRIPTIONS.get(source["id"], expected)
                self.assertEqual(actual["description"], expected)
                is_rollout_copy = source["id"] in PLA08_COPY["relic_descriptions"]
                if is_rollout_copy:
                    self.assertIsNone(ROLLOUT_PRONOUN.search(actual["description"]))
                if is_rollout_copy or not source.get("retired_redirect_to"):
                    # Director-approved copy may exceed the historical budget.
                    budget = max(25, words(expected)) if source["id"] in edits or source["id"] in approved_copy else 25
                    self.assertLessEqual(words(actual["description"]), budget)
                if source.get("retired_redirect_to"):
                    retired += 1
                    self.assertTrue(actual["retired"])
                    retired_copy = superseded.get(source["id"], source["current_description"])
                    self.assertEqual(actual["description"], apply_director_edit(source["id"], retired_copy))
                else:
                    active += 1
        self.assertEqual((active, retired), (100, 12))

    def test_every_explicit_concept_resolves(self):
        keys = glossary_keys(self.glossary)
        paths = [ROOT / "data" / f"{name}.json" for name in ("cards", "relics", "skills", "enemies", "grimoire", "glossary")]
        paths += list((ROOT / "scripts").rglob("*.gd"))
        checked = 0
        for path in paths:
            values = strings(json.loads(path.read_text())) if path.suffix == ".json" else [path.read_text()]
            for value in values:
                checked += len(TOKEN.findall(value))
                self.assertEqual(token_errors(value, keys), [], f"{path.relative_to(ROOT)}: invalid token")
        # Schema 2 replaces the retired skill descriptions and their glossary rows.
        self.assertEqual(checked, 360)

    def test_token_validation_rejects_punctuation_whitespace_and_malformed_cases(self):
        cases = read("tests/fixtures/inline_token_cases.json")
        keys = glossary_keys(self.glossary)
        card_text = read("data/cards.json")["quick_stab"]["description"]
        for category, examples in cases.items():
            for markup in examples:
                with self.subTest(category=category, markup=markup):
                    errors = token_errors(card_text + " " + markup, keys)
                    self.assertEqual(bool(errors), category != "valid", errors)
                    self.assertEqual(bool(malformed_tokens(markup)), category.startswith("malformed"))
                    if category == "unknown":
                        self.assertEqual(len(TOKEN.findall(markup)), 1)

    def test_skill_rank_one_matches_the_approved_glossary(self):
        for key, skill in read("data/skills.json")["skills"].items():
            with self.subTest(skill=key):
                copy = skill.get("text_rank_1", skill["text"])
                copy = copy.replace("{N}", str(skill.get("rank_values", [1])[0]))
                self.assertEqual(copy, self.glossary[f"skill_{key}"]["definition"])
                self.assertLessEqual(words(copy), 20)

    def test_token_word_count_includes_inflections_as_one_word(self):
        self.assertEqual(words("Store 3 @kw(surface_consume|Expended) ground tiles."), 5)
        self.assertEqual(words("[b]Gain[/b] @term(card_play|Card Plays)."), 2)
        self.assertNotIn("missing_key", self.glossary)
        self.assertEqual(TOKEN.search("@kw(missing_key|Missing Words)")[2], "missing_key")


if __name__ == "__main__":
    unittest.main(verbosity=2)
