from __future__ import annotations

import hashlib
import json
import re
import unittest
from pathlib import Path


REPO_ROOT = Path(__file__).resolve().parents[1]
ACTION_ICON_LIBRARY = REPO_ROOT / "scripts" / "action_icon_library.gd"
COMBAT_OBJECTIVE_RULES = REPO_ROOT / "scripts" / "combat_objective_rules.gd"
ROOTS = {
    "ICON_ROOT": "assets/art/icons",
    "SKILL_ICON_ROOT": "assets/art/skills",
}

EXPECTED_GRIMOIRE_TOPIC_ICONS = {
    "basic:run": "run",
    "basic:map": "map_rooms",
    "basic:loadout": "loadout",
    "basic:rewards": "rewards",
    "basic:relics": "relics",
    "basics:umbra_depth": "umbra",
    "combat:board": "combat_board",
    "combat:turn_clock": "turn_clock",
    "combat:card_plays": "card_play",
    "combat:health_defense": "health_defense",
    "combat:defiance": "defiance",
    "combat:targeting": "targeting",
    "combat:fatigue": "fatigue",
    "combat:traps": "traps",
    "combat:outcrops": "outcrop",
    "combat:summons": "summon_minions",
    "combat:umbra": "umbra",
    "combat:worldspines": "worldspines",
    "combat:cinder_marks": "burst",
    "combat:hollow_gale": "push",
    "combat:crystal_armor": "frost_armor",
    "combat:boss_eclipse": "umbra_eclipse",
    # Wave-4 family B topics. Stances (Skate, Rooted, Anchored, Fireproof) uses
    # Anchored, the stance that most plainly reads as holding your ground.
    "combat:area_force": "push",
    "combat:swap": "swap",
    "combat:stances": "anchored",
    # Wave-4 family A topics. Consume is the first and broadest technique.
    "combat:surface_techniques": "burst",
}

# These are one player-facing concept despite differing engine direction/target
# names. Every other shared action icon is rejected.
ALLOWED_EXACT_ACTION_ALIAS_GROUPS = {
    # EN06 Charge gain/reset share the Charge concept.
    frozenset({"gain_charge", "reset_charge", "chain_discharge"}),
    # Icefall marking and landing are the same delayed-icicle concept.
    frozenset({"icefall_mark", "icefall_land"}),
    frozenset({"lob_mark", "lob_land"}),
    frozenset({"heal", "heal_self", "heal_ally"}),
    frozenset({"move", "move_toward", "move_away"}),
    # Fade is the existing Blink primitive.
    frozenset({"blink", "veil_blink"}),
    frozenset({"outcrop", "raise_terrain"}),
    # Wave-4 maneuver family (spec/card_mechanics_maneuver.md).
    frozenset({"push", "force_area", "gale_force"}),
    frozenset({"frost_armor", "mantle"}),
    frozenset({"stoneskin", "convert_block_to_stoneskin"}),
    # Wave-4 surface family (spec/card_mechanics_surfaces.md). meteor_marks is the
    # player's Meteorfall, the same marked-tiles-then-Fire concept as the dragon's.
    frozenset({"cinder_marks", "meteor_marks", "lightning_strikes"}),
    frozenset({"block", "guard_ally"}),
    frozenset({"swap", "illusion_swap"}),
    # pla-04: one Burst icon for every destroy-it-to-hit-around-it effect;
    # Kindle grows an enemy's death Burst (spec/icon_identity_policy.md).
    frozenset({"kindle", "detonate", "discharge", "destroy_illusion", "burst_terrain", "detonate_cinders", "terrain_burst"}),
}

# Temporary placeholders: action types that borrow an existing icon until a
# purpose-built one exists (spec/icon_identity_policy.md, "Pending
# purpose-built icons"). They are excluded from the exact-alias groups above.
PENDING_ICON_PLACEHOLDER_ALIASES: dict[str, str] = {}

# `self_flag` has no single icon: ActionIconLibrary.SELF_FLAG_ICON_KEYS resolves
# each flag. `no_move` (Rooted: can't Move or Blink) is the exact Immobilize
# status concept; every other flag owns its icon.
EXPECTED_SELF_FLAG_ICONS = {
    "ice_skate": "skate",
    "no_move": "immobilize",
    "anchored": "anchored",
    "fire_immune_turn": "fireproof",
}
ALLOWED_EXACT_SELF_FLAG_ALIASES = {"no_move": "immobilize"}
# Area geometry presents the existing Melee/Ranged identities dynamically.
DYNAMIC_ACTION_TYPES = {"self_flag", "aoe"}
TEXT_ONLY_ACTIONS = {
    "surface", "surface_adjacent_enemies", "surface_relocate", "convert_surface",
    "consume_surface", "all_enemies", "quicken", "next_attack", "cleanse",
}

EXPECTED_OBJECTIVE_ICONS = {
    "kill_all": "res://assets/art/icons/objectives/kill_all_enemies.png",
    "kill_leader": "res://assets/art/icons/objectives/kill_the_leader.png",
    "survive": "res://assets/art/icons/objectives/survive.png",
    "reach_exit": "res://assets/art/icons/objectives/reach_the_exit.png",
}

EXPECTED_CARD_ROLE_EMBLEMS = {
    "attack_melee": "res://assets/art/ui/card_role_emblems/role_attack_melee.png",
    "attack_ranged": "res://assets/art/ui/card_role_emblems/role_attack_ranged.png",
    "block": "res://assets/art/ui/card_role_emblems/role_block.png",
    "illusion": "res://assets/art/ui/card_role_emblems/role_illusion.png",
    "mobility": "res://assets/art/ui/card_role_emblems/role_mobility.png",
}


def _action_icon_paths(field: str = "path") -> dict[str, str]:
    result: dict[str, str] = {}
    current_key = ""
    entry_pattern = re.compile(r'^\s*"([^"]+)"\s*:\s*\{')
    path_pattern = re.compile(rf'"{field}"\s*:\s*"%s/([^"]+)"\s*%\s*([A-Z_]+)')
    for line in ACTION_ICON_LIBRARY.read_text(encoding="utf-8").splitlines():
        entry_match = entry_pattern.search(line)
        if entry_match:
            current_key = entry_match.group(1)
        path_match = path_pattern.search(line)
        if path_match and current_key:
            root_name = path_match.group(2)
            if root_name in ROOTS:
                result[current_key] = f"res://{ROOTS[root_name]}/{path_match.group(1)}"
    return result


def _action_icon_aliases() -> dict[str, str]:
    source = ACTION_ICON_LIBRARY.read_text(encoding="utf-8")
    block = re.search(
        r"const ACTION_ICON_ALIASES:\s*Dictionary\s*=\s*\{(?P<body>.*?)^\}",
        source,
        re.MULTILINE | re.DOTALL,
    )
    if block is None:
        raise AssertionError("ActionIconLibrary must declare ACTION_ICON_ALIASES")
    return dict(re.findall(r'^\s*"([^"]+)":\s*"([^"]+)"', block.group("body"), re.MULTILINE))


def _gd_string_dictionary(name: str) -> dict[str, str]:
    source = ACTION_ICON_LIBRARY.read_text(encoding="utf-8")
    block = re.search(
        rf"const {name}:\s*Dictionary\s*=\s*\{{(?P<body>.*?)^\}}",
        source,
        re.MULTILINE | re.DOTALL,
    )
    if block is None:
        raise AssertionError(f"ActionIconLibrary must declare {name}")
    return dict(re.findall(r'^\s*"([^"]+)":\s*"([^"]+)"', block.group("body"), re.MULTILINE))


def _card_role_emblem_paths() -> dict[str, str]:
    return _gd_string_dictionary("CARD_ROLE_EMBLEM_PATHS")


def _declared_action_types(filename: str) -> set[str]:
    payload = json.loads((REPO_ROOT / "data" / filename).read_text(encoding="utf-8"))
    result: set[str] = set()

    def visit(value: object) -> None:
        if isinstance(value, dict):
            actions = value.get("actions")
            if isinstance(actions, list):
                for action in actions:
                    if isinstance(action, dict) and isinstance(action.get("type"), str):
                        result.add(action["type"])
                    visit(action)
            for key, child in value.items():
                if key != "actions":
                    visit(child)
        elif isinstance(value, list):
            for child in value:
                visit(child)

    visit(payload)
    return result


def _gd_function(source: str, function_name: str) -> str:
    match = re.search(
        rf"^func {re.escape(function_name)}\(.*?(?=^func |\Z)",
        source,
        re.MULTILINE | re.DOTALL,
    )
    if match is None:
        raise AssertionError(f"Missing GDScript function: {function_name}")
    return match.group(0)


class IconIdentityPolicyTests(unittest.TestCase):
    def test_steam_achievement_icons_match_approved_sources_and_provenance(self) -> None:
        from PIL import Image

        catalog = json.loads((REPO_ROOT / "data/achievements.json").read_text(encoding="utf-8"))
        apis = [entry["api_name"] for entry in catalog["achievements"]]
        self.assertEqual(len(apis), 29)
        self.assertEqual(len(set(apis)), 29)

        output_dir = REPO_ROOT / "steam/assets/achievements"
        source_dir = REPO_ROOT / "steam/source_art/achievements"
        provenance = (output_dir / "PROVENANCE.md").read_text(encoding="utf-8")
        rows = {}
        for line in provenance.splitlines():
            if line.startswith("| `ACH_"):
                api, path, source, _, _, _, unlocked, locked = (
                    cell.strip().strip("`") for cell in line.split("|")[1:-1]
                )
                self.assertNotIn(api, rows)
                rows[api] = (path, source, unlocked, locked)
        self.assertEqual(list(rows), apis)

        expected_names = {f"{api}{suffix}.png" for api in apis for suffix in ("", "_locked")}
        self.assertEqual({path.name for path in output_dir.glob("*.png")}, expected_names)
        hashes = set()
        for api, (source_path, source_hash, unlocked_hash, locked_hash) in rows.items():
            with self.subTest(api=api):
                self.assertEqual(hashlib.sha256((REPO_ROOT / source_path).read_bytes()).hexdigest(), source_hash)
                for suffix, expected in (("", unlocked_hash), ("_locked", locked_hash)):
                    path = output_dir / f"{api}{suffix}.png"
                    with Image.open(path) as icon:
                        self.assertEqual((icon.format, icon.mode, icon.size), ("PNG", "RGBA", (256, 256)))
                        icon.verify()
                    actual = hashlib.sha256(path.read_bytes()).hexdigest()
                    self.assertEqual(actual, expected, path.name)
                    self.assertNotIn(actual, hashes, path.name)
                    hashes.add(actual)
        self.assertEqual(len(hashes), 58)

        source_hashes = {}
        for line in (source_dir / "SHA256SUMS").read_text(encoding="utf-8").splitlines():
            digest, name = line.split()
            self.assertNotIn(name, source_hashes)
            source_hashes[name] = digest
        self.assertEqual(len(source_hashes), 25)
        actual_sources = {path.name: hashlib.sha256(path.read_bytes()).hexdigest() for path in source_dir.glob("*.png")}
        self.assertEqual(actual_sources, source_hashes)
        self.assertIn(f"| `steam/source_art/achievements/frame.png` | `{source_hashes['frame.png']}` |", provenance)

    def test_battlefield_rule_icon_inventory(self) -> None:
        data = json.loads((REPO_ROOT / "data/battlefield_rules.json").read_text())
        icons = {entry["id"]: entry["icon"] for entry in data["rules"]}
        self.assertEqual(set(icons), {"gust", "wildfire", "frostbite", "lightning_storm", "upheaval", "shadowstep"})
        self.assertEqual(icons["gust"], "wind")
        registry = _action_icon_paths()
        staged = REPO_ROOT / "spec/peer_benchmark/staged/element_rules/icons"
        provenance = json.loads((staged / "provenance.json").read_text())["icons"]
        for rule, approved in provenance.items():
            self.assertEqual(icons[rule], rule)
            self.assertEqual(registry[rule], f"res://assets/art/icons/{rule}.png")
            adopted = (REPO_ROOT / "assets/art/icons" / f"{rule}.png").read_bytes()
            self.assertEqual(adopted, (staged / approved["final"]).read_bytes())
            self.assertEqual(hashlib.sha256(adopted).hexdigest(), approved["final_sha256"])
        self.assertEqual(len(set(icons.values())), len(icons))
        for retired in ("bramble", "ice_pillar", "tether", "veil", "dive"):
            self.assertNotIn(retired, registry)
        self.assertNotIn("grow_bramble", _action_icon_aliases())
        self.assertNotIn("tether_beam", _action_icon_aliases())

    def test_en01_approved_enemy_icon_identities(self) -> None:
        registry = _action_icon_paths()
        aliases = _action_icon_aliases()
        for concept in ("burrow", "erupt", "burst"):
            self.assertEqual(registry[concept], f"res://assets/art/icons/{concept}.png")
        self.assertEqual(aliases["burrow"], "burrow")
        self.assertEqual(aliases["erupt"], "erupt")
        self.assertEqual(aliases["kindle"], "burst")
        self.assertFalse({"burrow", "erupt", "kindle"} & PENDING_ICON_PLACEHOLDER_ALIASES.keys())

    def test_distinct_player_facing_concepts_own_distinct_assets(self) -> None:
        registry = _action_icon_paths()
        concepts: dict[str, str] = {
            f"keyword:{key}": path
            for key, path in registry.items()
            if not key.startswith("skill_") or key == "skill_point"
        }

        toolbar_variants = _action_icon_paths("toolbar_path")
        self.assertEqual(set(toolbar_variants), {"map_rooms"})
        for key, path in toolbar_variants.items():
            self.assertIn(key, registry, "Toolbar art must belong to a registered identity")
            concepts[f"toolbar:{key}"] = path

        room_source = (REPO_ROOT / "scripts/room_icon_library.gd").read_text(encoding="utf-8")
        room_icons = dict(re.findall(r'^\s*"([^\"]+)":\s*"(res://assets/art/icons/map/[^\"]+)"', room_source, re.MULTILINE))
        self.assertEqual(set(room_icons), {"boss_vyraketh", "boss_tharokh", "boss_noctyrax", "scavenger", "graftwright", "boss_zekarion", "scout", "combat", "boss_vaeloryx", "treasure", "campfire", "boss_iskaldra", "event", "start", "special_warband", "special_umbral_snare", "special_ember_hoarder", "special_last_light"})
        concepts.update({f"map:{key}": path for key, path in room_icons.items()})

        # int-09: Slip Away presents the Hoarder encounter's own identity.
        # Audit the data-backed collection and the sole approved exact-concept
        # alias here; all map identities still join the uniqueness check below.
        specials = json.loads((REPO_ROOT / "data/special_encounters.json").read_text())["types"]
        panels = {key: entry["rule_panel"]["icon"] for key, entry in specials.items() if "rule_panel" in entry}
        self.assertEqual(panels, {"ember_hoarder": room_icons["special_ember_hoarder"]})
        self.assertEqual(specials["ember_hoarder"]["rule_panel"]["name"], "Slip Away")
        self.assertEqual(panels["ember_hoarder"], specials["ember_hoarder"]["emblem"])

        omen_source = (REPO_ROOT / "scripts/omen_badges.gd").read_text(encoding="utf-8")
        omen_icons = dict(re.findall(r'^\s*"([^\"]+)": "(res://assets/art/icons/omens/[^\"]+)"', omen_source, re.MULTILINE))
        omen_catalog = json.loads((REPO_ROOT / "data/events.json").read_text(encoding="utf-8"))["omens"]
        self.assertEqual(set(omen_icons), set(omen_catalog), "Every omen needs its own registered seal")
        concepts.update({f"omen:{key}": path for key, path in omen_icons.items()})

        skills = json.loads((REPO_ROOT / "data/skills.json").read_text(encoding="utf-8"))["skills"]
        self.assertEqual(len(skills), 19)
        expected_skill_icons = {"skill_point"}
        for skill_id, skill in skills.items():
            key = f"skill_{skill_id}"
            self.assertEqual(skill["icon"], key)
            self.assertEqual(registry[key], f"res://assets/art/icons/skill_tree/{skill_id}.png")
            concepts[f"skill:{skill_id}"] = registry[key]
            expected_skill_icons.add(key)
        self.assertEqual({key for key in registry if key.startswith("skill_")}, expected_skill_icons)

        # org-01 uses the existing element identity on each elemental starter
        # deck and the existing Reaver's Edge medallion on Steel.
        decks = json.loads((REPO_ROOT / "data/starter_decks.json").read_text(encoding="utf-8"))
        expected_deck_keys = ("steel", "fire", "lightning", "air", "earth", "ice")
        self.assertEqual(tuple(deck["id"] for deck in decks), expected_deck_keys)
        element_source = (REPO_ROOT / "scripts/element_data.gd").read_text(encoding="utf-8")
        for deck in decks:
            deck_id = deck["id"]
            if deck_id == "steel":
                self.assertEqual(deck["icon_path"], registry["skill_reavers_edge"])
                continue
            self.assertEqual(deck["icon_path"], f"res://assets/art/icons/element_{deck_id}.png")
            self.assertIn(f'"icon_path": "{deck["icon_path"]}"', element_source)
            # The central keyword registry already audits a path it shares.
            if deck["icon_path"] not in concepts.values():
                concepts[f"element:{deck_id}"] = deck["icon_path"]

        for filename, field, family in (
            ("relics.json", "icon_path", "relic"),
            ("equipment.json", "icon_path", "equipment"),
        ):
            payload = json.loads((REPO_ROOT / f"data/{filename}").read_text(encoding="utf-8"))
            for item_id, definition in payload.items():
                path = definition.get(field, "")
                self.assertTrue(path, f"{family}:{item_id} must declare {field}")
                concepts[f"{family}:{item_id}"] = path

        cards = json.loads((REPO_ROOT / "data/cards.json").read_text(encoding="utf-8"))
        for card_id, card in cards.items():
            if card.get("item"):
                path = card.get("icon_path", "")
                self.assertTrue(path, f"item:{card_id} must declare a pickup icon")
                self.assertNotEqual(path, card.get("art_path"), "Pickup icons must be separate from card art")
                concepts[f"item:{card_id}"] = path

        card_role_emblems = _card_role_emblem_paths()
        self.assertEqual(
            card_role_emblems,
            EXPECTED_CARD_ROLE_EMBLEMS,
            "Card role emblems must remain a small, reviewed semantic inventory",
        )
        for role, path in card_role_emblems.items():
            concepts[f"card_role:{role}"] = path

        objective_rules = COMBAT_OBJECTIVE_RULES.read_text(encoding="utf-8")
        for objective_id, path in EXPECTED_OBJECTIVE_ICONS.items():
            filename = path.rsplit("/", 1)[-1]
            self.assertIn(
                f'"icon_path": ICON_ROOT + "{filename}"',
                objective_rules,
                f"objective:{objective_id} must resolve through the central objective registry",
            )
            concepts[f"objective:{objective_id}"] = path

        # Progression resources share their own identity with their Grimoire
        # keywords; the central registry above already audits their uniqueness.
        for resource, path in {
            "skill_point": "res://assets/art/icons/skill_point.png",
            "moltshard": "res://assets/art/icons/moltshard.png",
        }.items():
            self.assertEqual(registry.get(resource), path)

        paths: dict[str, str] = {}
        hashes: dict[str, str] = {}
        for concept, resource_path in concepts.items():
            self.assertTrue(resource_path.startswith("res://"), f"{concept} must use a project resource path")
            asset_path = REPO_ROOT / resource_path.removeprefix("res://")
            self.assertTrue(asset_path.is_file(), f"{concept} icon is missing: {resource_path}")
            self.assertNotIn(resource_path, paths, f"{concept} shares its icon path with {paths.get(resource_path)}")
            paths[resource_path] = concept
            digest = hashlib.sha256(asset_path.read_bytes()).hexdigest()
            self.assertNotIn(digest, hashes, f"{concept} is a byte-identical icon copy of {hashes.get(digest)}")
            hashes[digest] = concept

    def test_every_data_action_resolves_through_the_central_icon_inventory(self) -> None:
        registry = _action_icon_paths()
        aliases = _action_icon_aliases()
        declared_actions = _declared_action_types("cards.json") | _declared_action_types("enemies.json")
        self.assertFalse(
            declared_actions - aliases.keys() - DYNAMIC_ACTION_TYPES - TEXT_ONLY_ACTIONS,
            f"Action types lack a reviewed icon identity: {sorted(declared_actions - aliases.keys() - DYNAMIC_ACTION_TYPES - TEXT_ONLY_ACTIONS)}",
        )
        self.assertFalse(TEXT_ONLY_ACTIONS & aliases.keys(), "Plain effects must not own keyword icons")
        self.assertFalse(DYNAMIC_ACTION_TYPES & aliases.keys(), "Per-flag action types must not also declare one static icon")
        for action_type, icon_key in aliases.items():
            self.assertIn(icon_key, registry, f"{action_type} maps to an unregistered icon key: {icon_key}")

        self_flag_icons = _gd_string_dictionary("SELF_FLAG_ICON_KEYS")
        self.assertEqual(self_flag_icons, EXPECTED_SELF_FLAG_ICONS, "Every self flag needs a reviewed icon identity")
        self.assertEqual(
            len(set(self_flag_icons.values())),
            len(self_flag_icons),
            "Distinct self flags must not share an icon",
        )
        aliased_icons = set(aliases.values())
        for flag, icon_key in self_flag_icons.items():
            self.assertIn(icon_key, registry, f"self_flag {flag} maps to an unregistered icon key: {icon_key}")
            if flag in ALLOWED_EXACT_SELF_FLAG_ALIASES:
                self.assertEqual(icon_key, ALLOWED_EXACT_SELF_FLAG_ALIASES[flag])
            else:
                self.assertNotIn(icon_key, aliased_icons, f"self_flag {flag} shares its icon with an action type")

        for action_type, icon_key in PENDING_ICON_PLACEHOLDER_ALIASES.items():
            self.assertEqual(aliases.get(action_type), icon_key, f"{action_type} placeholder must stay documented")
        action_types_by_icon: dict[str, set[str]] = {}
        for action_type, icon_key in aliases.items():
            if action_type in PENDING_ICON_PLACEHOLDER_ALIASES:
                continue
            action_types_by_icon.setdefault(icon_key, set()).add(action_type)
        actual_shared_groups = {
            frozenset(action_types)
            for action_types in action_types_by_icon.values()
            if len(action_types) > 1
        }
        self.assertEqual(
            actual_shared_groups,
            ALLOWED_EXACT_ACTION_ALIAS_GROUPS,
            "Shared action icons require a narrow exact-concept exception",
        )

        run_scene = (REPO_ROOT / "scripts/run_scene.gd").read_text(encoding="utf-8")
        for function_name in ("_action_step_icon_key", "_pre_battle_known_move_icon_key"):
            function = _gd_function(run_scene, function_name)
            self.assertIn(
                "ActionIcons.action_icon_key(action)",
                function,
                f"{function_name} must consume the central action icon inventory",
            )

    def test_next_attack_owns_its_purpose_built_icon(self) -> None:
        # Next Attack borrowed the unused Might art until its own charged-blade
        # icon landed (spec/icon_identity_policy.md, wave-4 identities table).
        registry = _action_icon_paths()
        aliases = _action_icon_aliases()
        self.assertEqual(registry.get("next_attack"), "res://assets/art/icons/next_attack.png")
        self.assertNotIn("next_attack", aliases)
        self.assertNotIn("res://assets/art/icons/stat_might.png", registry.values(), "No identity borrows the retired Might art")

    def test_vrb02_canonical_art_and_preserved_marker(self) -> None:
        icons = _action_icon_paths()
        self.assertEqual(icons["item"], "res://assets/art/icons/consume.png")
        self.assertEqual(icons["outcrop"], "res://assets/art/icons/raise_terrain.png")
        self.assertNotIn("res://assets/art/icons/cinder_marks.png", icons.values())
        self.assertIn('"meteorfall": "%s/cinder_marks.png" % ICON_ROOT',
                      ACTION_ICON_LIBRARY.read_text(encoding="utf-8"))

    def test_marked_retires_keyword_pages_but_preserves_move_icons(self) -> None:
        glossary = json.loads((REPO_ROOT / "data/glossary.json").read_text())
        grimoire = json.loads((REPO_ROOT / "data/grimoire.json").read_text())["entries"]
        terms = {entry["id"]: entry for entry in glossary}
        pages = {entry["id"]: entry for entry in grimoire}
        registry = _action_icon_paths()
        for retired in ("icefall", "lob", "burrow", "erupt"):
            self.assertNotIn(retired, terms)
            self.assertNotIn(f"keyword:{retired}", pages)
            # These are still approved move/marker paintings, not glossary terms.
            self.assertEqual(registry[retired], f"res://assets/art/icons/{retired}.png")
        self.assertEqual(terms["marked"]["icon"], "marked")
        self.assertEqual(pages["keyword:marked"]["icon"], "marked")
        self.assertEqual(registry["marked"], "res://assets/art/icons/marked.png")

    def test_grimoire_icons_are_registered_and_semantically_exact(self) -> None:
        registry = _action_icon_paths()
        grimoire = json.loads((REPO_ROOT / "data/grimoire.json").read_text(encoding="utf-8"))
        entries_with_icons = {
            entry["id"]: entry["icon"]
            for entry in grimoire["entries"]
            if entry.get("icon")
        }
        for entry_id, icon_key in entries_with_icons.items():
            self.assertIn(icon_key, registry, f"{entry_id} uses an unregistered icon key: {icon_key}")
            if entry_id.startswith("keyword:"):
                self.assertEqual(
                    icon_key,
                    entry_id.removeprefix("keyword:"),
                    f"{entry_id} must use its own exact keyword icon",
                )

        actual_topic_icons = {
            entry_id: icon_key
            for entry_id, icon_key in entries_with_icons.items()
            if not entry_id.startswith("keyword:")
        }
        self.assertEqual(
            actual_topic_icons,
            EXPECTED_GRIMOIRE_TOPIC_ICONS,
            "Every icon-bearing grimoire topic must join the reviewed semantic inventory",
        )

        run_scene = (REPO_ROOT / "scripts/run_scene.gd").read_text(encoding="utf-8")
        grimoire_consumer = _gd_function(run_scene, "_grimoire_entry_icon")
        self.assertIn("ActionIcons.icon_texture(icon_key)", grimoire_consumer)
        self.assertNotIn("res://assets/art/icons/%s", grimoire_consumer)
        self.assertNotIn("_grimoire_aoe_icon_texture", run_scene)

    def test_policy_is_mandatory_for_ui_work(self) -> None:
        agents = (REPO_ROOT / "AGENTS.md").read_text(encoding="utf-8")
        skill = (REPO_ROOT / ".codex/skills/create-labyrinth-ui/SKILL.md").read_text(encoding="utf-8")
        for source in (agents, skill):
            self.assertIn("spec/icon_identity_policy.md", source)

    def test_card_widget_consumes_the_central_role_emblem_inventory(self) -> None:
        source = (REPO_ROOT / "scripts/card_widget.gd").read_text(encoding="utf-8")
        self.assertIn("ActionIcons.card_role_emblem_path(card)", source)
        self.assertNotIn("ActionIcons.icon_texture(emblem", source)

        cards = json.loads((REPO_ROOT / "data/cards.json").read_text(encoding="utf-8"))
        authored_roles = {
            card_id: definition["role_emblem"]
            for card_id, definition in cards.items()
            if "role_emblem" in definition
        }
        self.assertEqual(
            authored_roles,
            {
                "mirror_flash": "illusion",
                "witchglass_double": "illusion",
                "hall_of_mirrors": "illusion",
                "searing_light": "attack_melee",
                "stoke": "attack_melee",
                "undertow_guard": "block",
                "rimeplate_lock": "block",
                "gale_ward": "block",
                "worldspine": "attack_ranged",  # Keeps the attack role on its mixed raise and Rite card.
            },
            "Only genuinely ambiguous mixed cards should need an explicit primary-role override",
        )
        self.assertFalse(set(authored_roles.values()) - EXPECTED_CARD_ROLE_EMBLEMS.keys())



class RetiredMirrorIdentityTests(unittest.TestCase):
    def test_mirror_keyword_is_retired(self):
        icons = ACTION_ICON_LIBRARY.read_text()
        self.assertNotIn('"mirror":', icons)
        self.assertNotIn('"mirror_last_attack":', icons)
        glossary = json.loads((REPO_ROOT / "data/glossary.json").read_text())
        self.assertNotIn("mirror", {row["id"] for row in glossary})
        self.assertIn('"retaliate":', icons)

if __name__ == "__main__":
    unittest.main()
