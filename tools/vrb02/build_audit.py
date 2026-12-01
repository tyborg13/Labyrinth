"""Build the VRB-02 evidence CSV and contact sheet from the headless probe."""
from __future__ import annotations

import argparse
from functools import cache
import base64
from collections import Counter, defaultdict
import csv
import io
import json
from pathlib import Path
import re
import sys
import textwrap
from typing import NamedTuple

from PIL import Image, ImageDraw, ImageFont


HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
CUTS = json.loads((HERE / "cut_entries.json").read_text())
CSV_FIELDS = (
    "surface", "source_id", "where (file:line or data path)",
    "shows (word|icon|both|hidden-mechanic)", "cut_entry",
    "live_replacement_in_ledger", "player_reachable (yes|no|unsure)", "notes",
)
SHEET_WIDTH = 1600
SHEET_ICON_SIZE = 24
SHEET_MAGNIFICATION = 4
SHEET_HEADER_HEIGHT = 82
SHEET_FONT_SIZE = 15
SHEET_BODY_WEIGHT = 500
SHEET_WRAP_COLUMNS = 117
SHEET_ROW_PADDING = 15
SHEET_LINE_HEIGHT = 21
SHEET_FONT = ROOT / "fonts/source/Bitter[wght].ttf"
SHEET_BOLD = ROOT / "fonts/LabyrinthCrumble-UI.ttf"
SHEET_COLORS = {
    "paper": "#191819", "header": "#1f2428", "row": "#29272a",
    "text": "#f8f2e9", "muted": "#c1b8af", "rule": "#575153",
}

COMBAT = "scripts/combat_engine.gd"
BOARD = "scripts/combat_board_view.gd"
ICONS = "scripts/action_icon_library.gd"
GRIMOIRE = "scripts/grimoire_library.gd"
DEFS = "scripts/game_data.gd"
SURFACE = "scripts/surface_card_rules.gd"
MANTLE = "scripts/guardian_combat_rules.gd"
LINKS = {
    "enemy-intent-row": (BOARD, "func _intent_rows_for_unit"),
    "enemy-intent-tooltip": (BOARD, "func enemy_intent_tooltip"),
    "enemy-move-name": (BOARD, "func _intent_display_name"),
    "bestiary-moves": ("scripts/pre_battle_inspection_view.gd", "static func build_move"),
    "bestiary-threat-tags": ("scripts/pre_battle_threat_tags.gd", "static func from_intents"),
    "board-intent-badge": ("scripts/intent_badges.gd", "static func descriptor"),
    "turn-order": ("scripts/run_scene.gd", "func _turn_order_overflow_tooltip"),
    "boss-room-name": ("scripts/dragon_boss_library.gd", "static func room_name_for_boss"),
    "grimoire-creature": ("scripts/grimoire_creature_page.gd", "static func _add_moves"),
    "grimoire-creature-trait": ("scripts/grimoire_creature_page.gd", "static func _add_traits"),
    "card-face": ("scripts/card_widget.gd", "func _refresh_summary_display"),
    "item-face": ("scripts/card_widget.gd", "func _refresh_summary_display"),
    "item-rules-text": (ICONS, "static func card_rules_text"),
    "card-keywords": ("scripts/card_keyword_hover.gd", "static func entries_for_card"),
    "item-keywords": ("scripts/card_keyword_hover.gd", "static func entries_for_card"),
    "card-inline-tooltip": ("scripts/card_widget.gd", "func _resolved_sentence_face"),
    "equipment-hover": ("scripts/item_preview_builders.gd", "func equipment_tooltip"),
    "merchant-item-hover": ("scripts/item_preview_builders.gd", "func card_tooltip"),
    "merchant-card-hover": ("scripts/item_preview_builders.gd", "func card_tooltip"),
    "merchant-gear-hover": ("scripts/item_preview_builders.gd", "func equipment_tooltip"),
    "relic-description": (DEFS, "static func _format_relic_description"),
    "relic-hover": ("scripts/item_preview_builders.gd", "static func relic_tooltip"),
    "omen-hover": ("scripts/omen_badges.gd", "func _make_custom_tooltip"),
    "skill-tooltip": ("scripts/skill_tree_library.gd", "static func description"),
    "opening-boon": ("scripts/opening_boon_rules.gd", "static func text"),
    "event-body": ("scripts/event_rules.gd", "static func enter_event"),
    "event-choice": ("scripts/event_rules.gd", "static func choice_label"),
    "event-preview": ("scripts/event_rules.gd", "static func preview_lines"),
    "event-result": ("scripts/event_rules.gd", "static func outcome_lines"),
    "glossary": ("scripts/glossary.gd", "static func all_entries"),
    "grimoire-page": (GRIMOIRE, "static func _entries_ref"),
    "grimoire-card-link": (GRIMOIRE, "static func entry_ids_for_card_id"),
    "grimoire-enemy-link": (GRIMOIRE, "static func entry_ids_for_enemy_types"),
    "status-chip": (BOARD, "func _unit_status_badges"),
    "battlefield-rule": ("scripts/battlefield_rules/dispatcher.gd", "static func panel"),
    "board-tile-tooltip": (BOARD, "func _tethered_light_tooltip"),
    "umbra-indicator": (COMBAT, "static func umbra_stage_display_name"),
}
SHIP_SURFACES = {
    "enemies": "enemy-description", "equipment": "equipment-copy",
    "relics": "relic-catalog-copy", "skills": "skill-catalog-copy",
    "opening_boons": "opening-boon-catalog", "special_encounters": "special-encounter-rule",
    "controls": "settings-help", "demo": "settings-help",
    "npcs": "npc-copy", "run_end_text": "run-end-copy",
}
COPY_FIELDS = {
    "body", "definition", "description", "intro", "label", "line", "name",
    "result", "sentence", "short_name", "summary", "text", "title", "tooltip",
}
COPY_SUFFIXES = ("_description", "_line", "_summary", "_text", "_title", "_tooltip")
TOKEN = re.compile(r"@(icon|kw|term|pattern)\(([^()|]+)(?:\|([^()]+))?\)")
WORD = {key: re.compile(entry["word_pattern"]) for key, entry in CUTS.items() if "word_pattern" in entry}

# These rules record authored mechanics even when the display was converted.
# Alternate internal verbs for the approved replacements retain their original
# routing information here so the owner can distinguish behavior from copy.
PLAYER_ACTION = {
    "surface": "surface", "surface_adjacent_enemies": "surface", "consume_surface": "surface_consume",
    "detonate": "detonate", "discharge": "discharge", "convert_surface": "surface_convert",
    "all_enemies": "all_enemies", "illusion_swap": "illusion_swap", "destroy_illusion": "shatter_illusion",
    "quicken": "quicken", "next_attack": "next_attack", "cleanse": "cleanse",
    "mantle": "frost_armor", "meteor_marks": "cinder_marks", "outcrop": "raise_terrain",
    "burst_terrain": "terrain_burst", "health_cost": "health_cost",
}
ENEMY_ACTION = {
    "move_away": "retreat", "frost_armor": "frost_armor", "guard_ally": "guard_ally",
    "heal_ally": "heal_ally", "raise_terrain": "raise_terrain", "terrain_burst": "terrain_burst",
    "lightning_strikes": "lightning_strikes", "cinder_marks": "cinder_marks",
    "detonate_cinders": "detonate_cinders", "gale_force": "gale_force", "umbra_eclipse": "umbra_eclipse",
    "gain_charge": "charge", "chain_discharge": "discharge", "surface": "surface",
}
REWARD_ACTION = {
    "block_to_mantle": ("frost_armor", COMBAT, '"block_to_mantle":'),
    "ice_stagger_relocate_ice": ("surface_relocate", "scripts/surface_relic_rules.gd", 'var source: Dictionary = _source("ice_stagger_relocate_ice")'),
    "connected_detonate": ("detonate", COMBAT, "var cluster_bonus:"),
    "rubble_detonate": ("detonate", "scripts/surface_relic_rules.gd", 'if action_type == "detonate"'),
    "rubble_attack_origin": ("surface_consume", "scripts/surface_relic_rules.gd", 'if mode_enabled(action, "remote")'),
    "rubble_redirect": ("surface_consume", "scripts/surface_relic_rules.gd", 'Surface.remove(state, tile, "rubble", "relic_redirect"'),
    "transport_surface": ("surface_relocate", "scripts/surface_relic_rules.gd", 'if mode_enabled(action, "transport")'),
    "surface_consumption_reward": ("surface_consume", "scripts/surface_relic_rules.gd", '"surface_consumption_reward"'),
    "health_cost_stoneskin": ("health_cost", "scripts/defense_relic_rules.gd", "static func pay_health_cost"),
    "blink_distance_next_attack": ("next_attack", "scripts/surface_variety_relic_rules.gd", 'effect(effects, "blink_distance_next_attack")'),
    "health_loss_next_attack": ("next_attack", "scripts/defense_relic_rules.gd", '"health_loss_next_attack"'),
    "expend_next_attack_damage": ("surface_consume", "scripts/surface_variety_relic_rules.gd", 'effect(effects, "expend_next_attack_damage")'),
    "high_time_quicken": ("quicken", "scripts/tempo_relic_rules.gd", '"high_time_quicken":'),
    "empower_quicken": ("quicken", "scripts/tempo_relic_rules.gd", '"empower_quicken":'),
    "melee_consume_elemental_damage": ("surface_consume", "scripts/common_relic_rules.gd", '"melee_consume_elemental_damage"'),
    "conductive_fire": ("surface_consume", "scripts/board_attack_rules.gd", '"conductive_fire"'),
    "surface_relocate": ("surface_relocate", COMBAT, "func use_surface_skill"),
}


class Finding(NamedTuple):
    surface: str
    source_id: str
    where: str
    shows: str
    cut: str
    replacement: str
    reachable: str
    notes: str


@cache
def load_data(name):
    return json.loads((ROOT / "data" / (name + ".json")).read_text())


@cache
def source(file, marker):
    for number, line in enumerate((ROOT / file).read_text().splitlines(), 1):
        if marker in line:
            return f"{file}:{number}"
    raise ValueError(f"Missing source anchor {file} {marker!r}")


def pointer(file, path):
    parts = "/".join(str(part).replace("~", "~0").replace("/", "~1") for part in path)
    return f"data/{file}.json#/{parts}"


def entry(surface, identifier, where, shows, key, notes, reachable="yes"):
    return Finding(surface, identifier, where, shows, key, CUTS[key]["replacement"], reachable, notes)


def position(surface, identifier):
    parent, _, sub = identifier.partition("/")
    if surface in ("enemy-intent-row", "enemy-intent-tooltip", "enemy-move-name", "bestiary-moves",
                   "grimoire-creature", "board-intent-badge") and sub:
        enemy = load_data("enemies").get(parent, {})
        index = next((i for i, move in enumerate(enemy.get("intents", [])) if move["id"] == sub), None)
        if index is not None:
            return pointer("enemies", [parent, "intents", index])
    if surface in ("enemy-name", "turn-order", "bestiary-threat-tags"):
        return pointer("enemies", [identifier])
    if surface in ("card-face", "card-keywords", "item-face", "item-keywords", "card-inline-tooltip",
                   "merchant-item-hover", "merchant-card-hover"):
        return pointer("cards", [identifier])
    if surface in ("relic-description", "relic-hover"):
        return pointer("relics", [identifier])
    if surface in {"equipment-hover", "merchant-gear-hover"}:
        return pointer("equipment", [identifier])
    if surface == "skill-tooltip":
        return pointer("skills", [identifier])
    if surface == "omen-hover":
        return pointer("events", ["omens", identifier])
    if surface.startswith("event-"):
        path = ["events", parent]
        if sub:
            index = next(i for i, choice in enumerate(load_data("events")["events"][parent]["choices"])
                         if choice["id"] == sub)
            path += ["choices", index]
        return pointer("events", path)
    if surface == "battlefield-rule":
        return pointer("battlefield_rules", ["instances", identifier])
    if surface == "board-tile-tooltip" and identifier == "meteorfall-mark":
        return source("scripts/board_tile_tooltip.gd", '"cinder_marks"')
    if surface == "grimoire-page":
        for index, data in enumerate(load_data("grimoire")["entries"]):
            if data["id"] == identifier:
                return pointer("grimoire", ["entries", index])
    if surface == "glossary":
        for index, data in enumerate(load_data("glossary")):
            if data["id"] == identifier:
                return pointer("glossary", [index])
    return source(*LINKS[surface])


def words(copy, title=False):
    copy = TOKEN.sub(lambda m: m[3] or m[2].replace("_", " ") if m[1] in {"kw", "term"} else "", copy)
    for key, expression in WORD.items():
        if key == "charge" and copy.strip() != "Charge" and " Charge" not in copy:
            continue
        if expression.search(copy):
            yield key
    if title and copy.strip() in {"Turns", "Bursts"}:
        yield copy.strip().lower()


def qualify(key, surface, identifier, word):
    if key == "marked":
        return "Director-preserved mrk-01 move and marker art."
    if key == "charge":
        if "dynamo" in identifier or "storm_capacitor" in identifier:
            return "Source-specific Storm Capacitor trait permitted by the ledger."
        if re.search(r"\b(?:Shield Charge|Charge a card|Defiance charge)\b", word, re.I):
            return "Name or ordinary wording unrelated to the Charge trait."
    if key == "eclipse":
        if surface == "umbra-indicator":
            return "Approved name of the Umbra stage."
        if identifier == "eclipse_mantle":
            return "Ledger explicitly preserves the relic name."
    if key == "frost_armor" and "iskaldra" in identifier:
        return "Director deferred replacing Iskaldra's boss-only Frost Armor."
    if key == "consume" and (word.startswith("Consume.") or surface == "item-face"):
        return "Ledger preserves Consume as the item-face marker."
    if key == "consume" and surface == "merchant-item-hover":
        return "Shared item preview. Item marker is permitted, but separate keyword art/heading is tracked."
    if key in {"mirror", "tether", "veiled", "dive", "chilled", "quicken", "petrify", "freeze", "bleed", "discharge"}:
        if (key == "mirror" or identifier in {
            "quickened_blood", "omen:quickened_blood", "frozen_champion", "petrified_pilgrims",
            "ember_shaft/climb", "bloodletters_basin/bleed", "locket_chill", "frozen_bite",
            "discharge", "magick:discharge", "petrify", "magick:petrify", "tethered-light",
        } or surface in {"enemy-name", "boss-room-name", "enemy-move-name", "turn-order"} or
            bool(re.search(r"\b(?:Quickened Blood|Kestrel Dive|Grave Dive|Razor Dive|Frozen Bite)\b", word))):
            return "Name, fiction or unrelated usage. No evidence of the retired mechanic in this string."
    if key in {"umbra_eclipse", "gale_force", "detonate_cinders"} and surface not in {"glossary", "grimoire-page"}:
        return "The ledger preserves the authored move name. Any icon in this row is tracked separately from that naming exception."
    return ""


def probe_rows(log, round_one=False):
    collected = defaultdict(list)
    sprites = {}
    total = coverage = None
    for line in log.splitlines():
        if line.startswith("VRB02 RECORD "):
            record = json.loads(line.removeprefix("VRB02 RECORD "))
            collected[record["surface"], record["id"], record["cut"]].append(record)
        elif line.startswith("VRB02 ART "):
            record = json.loads(line.removeprefix("VRB02 ART "))
            sprites[record["asset"]] = base64.b64decode(record["png"], validate=True)
        elif line.startswith("VRB02 COVERAGE "):
            coverage = json.loads(line.removeprefix("VRB02 COVERAGE "))
        elif line.startswith("VRB02 TOTAL "):
            total = line
    if (not collected or not coverage or not total or "SCRIPT ERROR:" in log
            or "Godot reported script or test failures" in log):
        raise ValueError("A finished, error-free probe with --records is required.")
    hit_count = sum(map(len, collected.values()))
    surfaces = {key[0] for key in collected}
    if total != f"VRB02 TOTAL hits={hit_count} surfaces={len(surfaces)}":
        raise ValueError(f"Record totals disagree with {total}")
    if coverage["enemies"] != len(load_data("enemies")) or coverage["intents"] != sum(
        len(enemy["intents"]) for enemy in load_data("enemies").values()
    ):
        raise ValueError(f"Enemy catalog coverage changed: {coverage}")
    findings = []
    art = defaultdict(set)
    for (surface, identifier, cut), records in collected.items():
        word = next((r["sample"] for r in records if r["mode"] == "word"), "")
        icons = [r for r in records if r["mode"].startswith("icon:")]
        where = position(surface, identifier)
        notes = []
        if word:
            notes.append("Rendered copy: " + word)
        for icon in icons:
            key = icon["mode"].split(":", 1)[1]
            notes.append("Art key: " + key)
            art[key, cut, icon["asset"]].add((surface, identifier))
        if surface in LINKS and where.startswith("data/"):
            notes.append("Builder: " + source(*LINKS[surface]))
        context = qualify(cut, surface, identifier, word)
        if context:
            notes.append(context)
        if round_one and icons and cut == "raise_terrain":
            notes.append("Approved reassignment. The painting now belongs to Outcrop.")
        if round_one and icons and cut == "consume":
            notes.append("Approved reassignment. The painting now belongs to Item. Consume is permitted on item faces, including embedded previews.")
        if round_one and icons and cut in {"skate", "quicken", "next_attack", "fireproof"} and surface == "status-chip":
            notes.append("Approved chip-only painting. The tooltip is a plain sentence.")
        if round_one and cut == "health_cost" and identifier == "combat:crystal_armor":
            notes.append("Crystal Mantle copy is unchanged under the director deferral.")
        if surface == "equipment-hover":
            notes.append("Shared with merchant, gear comparison and board pickup.")
        if surface == "merchant-item-hover":
            notes.append("Shared with item inspection and board pickup.")
        if surface == "event-preview":
            notes.append("Reward branch observed on the probe fixture.")
        if surface in {"grimoire-card-link", "grimoire-enemy-link"}:
            notes.append("Discovery association exposes this destination in the Grimoire catalog.")
        how = "both" if word and icons else "word" if word else "icon"
        findings.append(entry(surface, identifier, where, how, cut, " ".join(notes)))
    return findings, art, sprites, total, coverage


def leaves(value, path=()):
    if isinstance(value, dict):
        for key, child in value.items():
            if not key.startswith("_"):
                yield from leaves(child, (*path, key))
    elif isinstance(value, list):
        for index, child in enumerate(value):
            yield from leaves(child, (*path, index))
    else:
        yield path, value


def source_id(path, document):
    first = path[0]
    if first in ("events", "omens", "boons", "instances") and len(path) > 1:
        return str(path[1])
    if first == "types" and "variants" in path:
        index = path.index("variants")
        variant = document[first][path[1]]["variants"][path[index + 1]]
        rule = variant.get("order", variant.get("pressure", {}))
        return rule.get("id", f"{path[1]}/{path[index + 1]}")
    if "intents" in path:
        return f"{first}/{document[first]['intents'][path[2]]['id']}"
    return str(first)


def data_copy():
    for name, surface in SHIP_SURFACES.items():
        document = load_data(name)
        for path, copy in leaves(document):
            if not isinstance(copy, str):
                continue
            field = next(part for part in reversed(path) if isinstance(part, str))
            if field not in COPY_FIELDS and not field.endswith(COPY_SUFFIXES):
                continue
            # Probed catalog routes already provide the effective copy. This
            # pass covers authored copy fields that those routes never touch.
            if (name, field) in {
                ("enemies", "name"), ("enemies", "known_summary"), ("equipment", "name"), ("relics", "name"),
                ("relics", "description"), ("skills", "name"), ("skills", "description"),
                ("opening_boons", "name"), ("opening_boons", "text"),
            }:
                continue
            for cut in words(copy, field in {"name", "title"}):
                identifier = source_id(path, document)
                note = qualify(cut, surface, identifier, copy)
                if identifier == "dynamo_tether":
                    note += " The pre-battle Order and leader hover use scripts/warband_combat_rules.gd:29."
                yield entry(surface, identifier, pointer(name, path), "word", cut, f"Authored copy: {copy} {note}".strip())


def hidden_data():
    catalogs = ("cards", "enemies", "relics", "skills", "events", "opening_boons",
                "battlefield_rules", "special_encounters", "equipment", "upgrades")
    for name in catalogs:
        document = load_data(name)
        for path, value in leaves(document):
            field = path[-1]
            identifier = source_id(path, document)
            owner = document.get(path[0], {})
            if isinstance(owner, dict) and owner.get("retired", False):
                continue
            mapping = None
            note = ""
            if field == "type" and isinstance(value, str):
                if name in {"cards", "upgrades"} and value in PLAYER_ACTION:
                    mapping = (PLAYER_ACTION[value], COMBAT, "func apply_prevalidated_player_action")
                    note = "Internal action survives wording/identity changes. The shown token can already be the approved replacement."
                elif name == "enemies" and value in ENEMY_ACTION:
                    mapping = (ENEMY_ACTION[value], COMBAT, "func _resolve_enemy_action")
                    if value in {"gain_charge", "chain_discharge"}:
                        mapping = (ENEMY_ACTION[value], "scripts/enemy_mechanics/capacitor.gd", "static func resolve")
                elif name in {"relics", "skills"} and value in REWARD_ACTION:
                    mapping = REWARD_ACTION[value]
            elif field == "clear_surface":
                mapping = ("surface_consume", COMBAT, "if action.has(\"clear_surface\")")
                if name == "enemies":
                    marker = 'if action.has("clear_surface") and action_type != "guard_ally":'
                    if identifier.endswith("/field_brace"):
                        marker = 'for tile: Vector2i in BoardSurfaceRules.footprint_tiles(guard_target):'
                    mapping = ("surface_consume", COMBAT, marker)
                note = "Removes ground as cleanup, with no Burst."
            elif field in {"range_status", "consume_status"} and value == "frost_armor":
                marker = "static func status_range" if field == "range_status" else 'if action.has("consume_status"):'
                mapping = ("frost_armor", MANTLE, marker)
                note = "Iskaldra boss behavior explicitly deferred by the director."
            elif field == "flag" and value in {"ice_skate", "fire_immune_turn"}:
                mapping = ("skate" if value == "ice_skate" else "fireproof",
                           "scripts/maneuver_rules.gd", "static func gain_flag")
            elif field == "health_cost" and type(value) in {int, float} and value > 0:
                mapping = ("health_cost", "scripts/defense_relic_rules.gd", "static func pay_health_cost")
            elif field == "quicken" and type(value) in {int, float} and value > 0:
                mapping = ("quicken", "scripts/tempo_relic_rules.gd", "static func finish_card")
            elif field == "consume_on_play" and value is True:
                mapping = ("consume", COMBAT, 'get("consume_on_play"')
                note = "Approved Item lifetime rule. The card is removed for the run."
            elif field == "tethered" and value is True:
                mapping = ("tether", COMBAT, "func _effective_light_sources")
                note = "Unrelated light following its bearer. The old enemy Tether status is absent."
            elif field == "consume_terrain" and value is True:
                mapping = ("terrain_burst", MANTLE, 'bool(action.get("consume_terrain"')
            elif field == "id" and value in {"dynamo_tether", "live_tethers"}:
                mapping = ("tether", "scripts/battlefield_rules/dispatcher.gd", "static func dispatch")
                note = "Legacy data id installs a Lightning Storm instance. The old Tether status is absent."
            if mapping:
                cut, file, marker = mapping
                yield entry("mechanic-" + name.replace("_", "-"), identifier, pointer(name, path),
                            "hidden-mechanic", cut, f"{field}={value}. Engine: {source(file, marker)}. {note}".strip())


# Hand-verified routes outside the generic builders. Unknown reachability is
# retained where old snapshot fields can still enter a presenter.
STATIC = (
    ("enemy-action-caption", "move-away", COMBAT, '"label": "Advance" if', "word", "retreat", "yes",
     "Resolved enemy movement uses Retreat when the mover backs away."),
    ("enemy-action-caption", "heal-ally", COMBAT, '"label": "Heal Self" if', "word", "heal_ally", "yes",
     "Resolved support move uses Heal Ally when the target is another enemy."),
    ("enemy-action-caption", "guard-ally", COMBAT, '"label": "Guard Self" if', "word", "guard_ally", "yes",
     "Resolved support move uses Guard Ally when the target is another enemy."),
    ("combat-log", "iskaldra/mantle-gained", COMBAT, "forms %d Crystal Mantle layers", "word", "frost_armor", "yes",
     "Crystal Mantle layers are announced when Iskaldra gains them. Director-deferred boss behavior."),
    ("combat-log", "mantle-absorbs-enemy", COMBAT, "Crystal Mantle shatters a blow.", "word", "frost_armor", "yes",
     "Enemy direct-hit prevention log."),
    ("combat-log", "mantle-absorbs-player", COMBAT, "Your Crystal Mantle shatters a blow.", "word", "frost_armor", "yes",
     "Player direct-hit prevention log. Applies to Crystal Mantle card and Cold Mirror's reward."),
    ("combat-log", "vaeloryx/hollow-gale", COMBAT, "unleashes the Hollow Gale", "word", "gale_force", "yes",
     "Approved move name in log."),
    ("combat-log", "noctyrax/last-eclipse", COMBAT, "swallows the arena in the Last Eclipse", "word", "umbra_eclipse", "yes",
     "Approved move name in log."),
    ("combat-log", "saved-history", "scripts/retired_combat_status_migration.gd", '"last_run_result", "log"',
     "word", "bleed", "unsure", "Legacy prose is explicitly preserved. A resumed run can contain historical lines."),
    ("combat-log", "saved-history", "scripts/retired_combat_status_migration.gd", '"last_run_result", "log"',
     "word", "sunder", "unsure", "Legacy prose is explicitly preserved. A resumed run can contain historical lines."),
    ("board-tile-tooltip", "noctyrax/brazier", BOARD, 'Light blocks Eclipse darkness within',
     "word", "eclipse", "yes", "Brazier tooltip names the approved Umbra stage. Its chip also says Dark before Eclipse."),
    ("turn-order", "legacy-petrify", "scripts/turn_order_slots.gd", 'skip_badge.name = "PetrifiedSkipBadge"',
     "hidden-mechanic", "petrify", "unsure", "Remaining legacy SKIP branch. Shipped intents/cards now use Stagger."),
    ("enemy-action-caption", "legacy-frozen", "scripts/intent_callouts.gd", '"shocked": "shock", "frozen": "freeze"',
     "word", "freeze", "unsure", "Legacy Frozen caption can be constructed if supplied. Freeze art key is unregistered."),
    ("enemy-action-caption", "legacy-petrified", "scripts/intent_callouts.gd", '"petrified": "Petrified"',
     "word", "petrify", "unsure", "Legacy Petrified caption can be constructed if supplied. Petrify art key is unregistered."),
    ("pass-forecast", "legacy-status-receipt", "scripts/pass_forecast_focus_tooltip.gd", "static func turn_skipped_row",
     "hidden-mechanic", "freeze", "unsure", "Skip row requests freeze, which has no registered texture. No shipped producer found."),
    ("pass-forecast", "legacy-status-receipt", "scripts/pass_forecast_statuses.gd", 'const FIELDS:',
     "hidden-mechanic", "petrify", "unsure", "Receipt tracks Petrify, which has no registered texture. No shipped producer found."),
    ("pass-forecast", "legacy-status-receipt", "scripts/pass_forecast_statuses.gd", 'const FIELDS:',
     "hidden-mechanic", "chilled", "unsure", "Receipt tracks Chilled, which has no registered texture. No shipped producer found."),
    ("skill-branch", "radiance", "scripts/skill_tree_view.gd", 'label.visible = branch_id != "radiance"',
     "word", "radiance", "no", "The header receives the label but is explicitly hidden. Branch identifiers remain internal."),
)


MARK_EVIDENCE = (
    ("status-chip", "burrow_grub/burrowed", "burrow_view", '"icon": BURROW_ICON', "burrow"),
    ("board-mark", "burrow_grub/erupt", "burrow_view", "Icons.icon_texture(ERUPT_ICON)", "erupt"),
    ("board-mark", "hoarfrost_seer/icefall", "icefall_view", 'Icons.icon_texture("icefall")', "icefall"),
    ("board-mark", "slag_mortar/lob", "lob_view", 'Icons.icon_texture("lob")', "lob"),
    ("board-tile-tooltip", "burrow_grub/erupt", "", 'player_tile)], "erupt")', "erupt"),
    ("board-tile-tooltip", "hoarfrost_seer/icefall", "", '== player_tile), "icefall")', "icefall"),
    ("board-tile-tooltip", "slag_mortar/lob", "", 'from_text(text, "lob")', "lob"),
)


def static_rows(art, round_one=False):
    meteorfall_asset = "res://assets/art/icons/cinder_marks.png"
    art["cinder_marks", "cinder_marks", meteorfall_asset].add(("board-mark", "meteorfall"))
    marker = 'ActionIcons.marker_texture("meteorfall")' if round_one else 'ActionIcons.icon_texture("cinder_marks")'
    note = "Approved board-only Meteorfall painting. The tile tooltip uses Marked." if round_one else "The board marker uses the same painting as the tile tooltip."
    yield entry("board-mark", "meteorfall", source(BOARD, marker),
                "icon", "cinder_marks", "Art key: cinder_marks. " + note)
    for surface, identifier, file, marker, how, cut, reachable, note in STATIC:
        if round_one and surface == "enemy-action-caption" and reachable == "yes":
            continue
        yield entry(surface, identifier, source(file, marker), how, cut, note, reachable)
    for surface, identifier, module, marker, key in MARK_EVIDENCE:
        file = f"scripts/enemy_mechanics/{module}.gd" if module else "scripts/board_tile_tooltip.gd"
        asset = next(path for icon, cut, path in art if icon == key and cut == "marked")
        art[key, "marked", asset].add((surface, identifier))
        yield entry(surface, identifier, source(file, marker), "icon", "marked",
                    f"Art key: {key}. Director-preserved mrk-01 move and marker art.")


def sheet(art, sprites):
    font = ImageFont.truetype(str(SHEET_FONT), SHEET_FONT_SIZE)
    font.set_variation_by_axes([SHEET_BODY_WEIGHT])
    bold = ImageFont.truetype(str(SHEET_BOLD), SHEET_FONT_SIZE)
    groups = []
    for (key, cut, path), routes in sorted(art.items()):
        ids = defaultdict(list)
        for surface, identifier in sorted(routes):
            ids[surface].append(identifier)
        uses = [line for surface, identifiers in ids.items()
                for line in textwrap.wrap(f"{surface}: {', '.join(identifiers)}", width=SHEET_WRAP_COLUMNS,
                                          subsequent_indent="    ", break_on_hyphens=False)]
        height = max(SHEET_ICON_SIZE * SHEET_MAGNIFICATION, SHEET_LINE_HEIGHT * len(uses)) + 2 * SHEET_ROW_PADDING
        groups.append((key, cut, path, uses, height))
    canvas = Image.new("RGBA", (SHEET_WIDTH, SHEET_HEADER_HEIGHT + sum(group[-1] for group in groups)), SHEET_COLORS["paper"])
    draw = ImageDraw.Draw(canvas)
    draw.rectangle((0, 0, SHEET_WIDTH, SHEET_HEADER_HEIGHT), fill=SHEET_COLORS["header"])
    draw.text((20, 12), f"VRB-02  ·  {len(groups)} paintings linked to cut, merged or source-only entries", fill=SHEET_COLORS["text"], font=bold)
    draw.text((20, 32), "1× and 4× use the same 24 px sample. Every inventoried use is listed by surface and source ID.", fill=SHEET_COLORS["muted"], font=font)
    for x, name in [(30, "1×"), (92, "4×"), (206, "Art key and original concept"), (480, "Live uses")]:
        draw.text((x, 56), name, fill=SHEET_COLORS["text"], font=bold)
    y = SHEET_HEADER_HEIGHT
    for index, (key, cut, path, uses, height) in enumerate(groups):
        if index % 2:
            draw.rectangle((0, y, SHEET_WIDTH, y + height), fill=SHEET_COLORS["row"])
        draw.line((0, y, SHEET_WIDTH, y), fill=SHEET_COLORS["rule"])
        raw = io.BytesIO(sprites[path]) if path in sprites else ROOT / path.removeprefix("res://")
        sample = Image.open(raw).convert("RGBA")
        sample.thumbnail((SHEET_ICON_SIZE, SHEET_ICON_SIZE), Image.Resampling.LANCZOS)
        scaled = sample.resize((sample.width * SHEET_MAGNIFICATION, sample.height * SHEET_MAGNIFICATION), Image.Resampling.NEAREST)
        canvas.alpha_composite(sample, (30, y + SHEET_ROW_PADDING))
        canvas.alpha_composite(scaled, (92, y + SHEET_ROW_PADDING))
        draw.text((206, y + SHEET_ROW_PADDING), key, fill=SHEET_COLORS["text"], font=bold)
        original = CUTS[cut]["name"]
        if cut == "marked":
            original = key.capitalize() + " • merged into Marked"
        draw.text((206, y + SHEET_ROW_PADDING + SHEET_LINE_HEIGHT), original, fill=SHEET_COLORS["muted"], font=font)
        for i, line in enumerate(uses):
            if draw.textlength(line, font=font) > SHEET_WIDTH - 510:
                raise ValueError(f"Sheet text overflows: {line}")
            draw.text((480, y + SHEET_ROW_PADDING + i * SHEET_LINE_HEIGHT), line, fill=SHEET_COLORS["text"], font=font)
        y += height
    return canvas.convert("RGB")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("log", nargs="?", type=Path, help="Probe output with --records. Defaults to stdin.")
    parser.add_argument("--check", action="store_true", help="Verify published CSV and sheet against the probe instead of rewriting.")
    parser.add_argument("--round-one", action="store_true", help="Write separate post-fix evidence.")
    parser.add_argument("--check-token-values", action="store_true", help="Report totals and reject cut captions or the printed Consume word without writing historical evidence files.")
    args = parser.parse_args()
    log = args.log.read_text() if args.log else sys.stdin.read()
    rows, art, sprites, total, coverage = probe_rows(log, args.round_one)
    rows = sorted(set(rows + list(data_copy()) + list(hidden_data()) + list(static_rows(art, args.round_one))))
    if args.check_token_values:
        if not coverage.get("token_values_checked"):
            raise SystemExit("FAIL: VRB02 probe did not check rendered token values")
        violations = []
        for line in log.splitlines():
            if not line.startswith("VRB02 RECORD "):
                continue
            record = json.loads(line.removeprefix("VRB02 RECORD "))
            if record["mode"] != "word":
                continue
            if record.get("source") == "token-value" or (
                record["cut"] == "consume" and re.search(r"\bConsume\b", record["sample"], re.I)
            ):
                violations.append(record)
        print(total)
        print(f"VRB02 AUDIT rows={len(rows)}")
        print(f"VRB02 TOKEN VALUES checked={coverage['token_values_checked']} violations={len(violations)}")
        for record in violations:
            print(f"{record['surface']} {record['id']} [{record['cut']}]: {record['sample']}")
        if violations:
            raise SystemExit("FAIL: VRB02 found retired rendered copy")
        print("PASS: VRB02 rendered token values and item copy")
        return
    table = io.StringIO(newline="")
    writer = csv.writer(table, lineterminator="\n")
    writer.writerow(CSV_FIELDS)
    writer.writerows(rows)
    drawing = sheet(art, sprites)
    suffix = "_1" if args.round_one else ""
    output = HERE / f"audit{suffix}.csv"
    art_path = HERE / f"sheet{suffix}.png"
    if args.check:
        if output.read_text() != table.getvalue() or Image.open(art_path).tobytes() != drawing.tobytes():
            raise SystemExit("FAIL: VRB02 CSV or sheet differs from the current evidence")
    else:
        output.write_text(table.getvalue())
        drawing.save(art_path, optimize=True)
    print(total)
    print("VRB02 COVERAGE " + json.dumps(coverage, sort_keys=True))
    print(f"PASS: VRB02 audit rows={len(rows)} cut_entries={len(CUTS)} distinct_icons={len(art)} sheet={drawing.width}x{drawing.height}")
    print("VRB02 COUNTS by_surface=" + json.dumps(Counter(row.surface for row in rows), sort_keys=True))
    print("VRB02 COUNTS by_cut=" + json.dumps(Counter(row.cut for row in rows), sort_keys=True))


if __name__ == "__main__":
    main()
