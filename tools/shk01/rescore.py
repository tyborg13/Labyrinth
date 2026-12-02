"""Reproduce the attack-only Shock calibration and card/encounter comparison."""
from dataclasses import replace
from itertools import product
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from card_heuristic import HeuristicWeights, enemy_hit_pressure, score_card, surface_value

BASE_SHOCK_VALUE = 2.5
BASE_RETALIATE_SHOCK_VALUE = 1.0
CAPACITOR_CYCLE_WEIGHTS = {"charge": 3, "discharge": 1}
PRECISION = 2


def data(catalog):
    return json.loads((ROOT / "data" / f"{catalog}.json").read_text())


def has_shock(value):
    if isinstance(value, dict):
        return value.get("shock", 0) > 0 or any(has_shock(v) for v in value.values())
    if isinstance(value, list):
        return any(has_shock(v) for v in value)
    return False


def weighted_intents(enemy_id, enemy):
    choices = CAPACITOR_CYCLE_WEIGHTS if enemy_id == "storm_capacitor" else {}
    for intent in enemy["intents"]:
        weight = choices.get(intent["id"], intent.get("weight", 0))
        if weight:
            yield intent, weight


def control_pressure(action, weights):
    return max(action.get("shock", 0), action.get("surface_bonus", {}).get("shock", 0)) * weights.shock_value


def printed_damage(action, weights):
    # Use the first landed hit of multi-hit actions, matching enemy_hit_pressure.
    packets = action.get("damage_steps", [])
    first = dict(action, damage=packets[0]) if packets else action
    return enemy_hit_pressure(first, weights)


def action_support(action, weights):
    kind = action["type"]
    coefficients = {
        "block": weights.block_per_point,
        "guard_ally": weights.block_per_point,
        "stoneskin": weights.stoneskin_per_point,
        "frost_armor": weights.stoneskin_per_point,
        "heal_ally": weights.heal_per_point,
        "heal_self": weights.heal_per_point,
        "retaliate": weights.retaliate_per_point,
    }
    support = action.get("amount", 0) * coefficients.get(kind, 0)
    return support + (surface_value(action, weights) if kind == "surface" else 0)


def coefficient(enemies, weights):
    attack = support = 0.0
    for enemy_id, enemy in enemies.items():
        if "shock" in enemy.get("status_immunities", []):
            continue
        intents = list(weighted_intents(enemy_id, enemy))
        total = sum(weight for _, weight in intents)
        for intent, weight in intents:
            attack += weight / total * sum(printed_damage(action, weights) for action in intent["actions"])
            support += weight / total * sum(action_support(action, weights) for action in intent["actions"])
    share = attack / (attack + support)
    return attack, support, round(BASE_SHOCK_VALUE * share, PRECISION), round(BASE_RETALIATE_SHOCK_VALUE * share, PRECISION)


def enemy_pressure(enemies, before, after):
    result = {}
    for enemy_id, enemy in enemies.items():
        intents = list(weighted_intents(enemy_id, enemy))
        total = sum(weight for _, weight in intents)
        result[enemy_id] = tuple(
            sum(weight / total * sum(printed_damage(action, weights) + control_pressure(action, weights)
                                     for action in intent["actions"]) for intent, weight in intents)
            for weights in (before, after)
        )
    return result


def describe(pair):
    return f"{pair[0]:.3f} → {pair[1]:.3f}"


def main():
    enemies = data("enemies")
    cards = data("cards")
    encounters = data("encounters")
    specials = data("special_encounters")["types"]
    rules = data("battlefield_rules")["instances"]
    after = HeuristicWeights()
    before = replace(after, shock_value=BASE_SHOCK_VALUE, retaliate_shock_value=BASE_RETALIATE_SHOCK_VALUE)
    attack, support, shock, retaliate = coefficient(enemies, before)
    if (shock, retaliate) != (after.shock_value, after.retaliate_shock_value):
        raise ValueError("Published weights differ from the authored roster calculation.")
    print("# Shock balance comparison against codex/release\n")
    print("The hero's card gate makes attack cards unavailable during Shock. These intrinsic")
    print("scores assume a legal play and the model has no hero Shock uptime coefficient.\n")
    print(f"Calibration pools were {attack:.6f} attack and {support:.6f} support. "
          f"Shock changes from {BASE_SHOCK_VALUE} to {shock}. Retaliate Shock changes from "
          f"{BASE_RETALIATE_SHOCK_VALUE:.2f} to {retaliate:.2f}.")
    print("\n## Cards\n")
    for card_id, card in cards.items():
        if has_shock(card):
            scores = tuple(score_card(card_id, card, weights).total for weights in (before, after))
            print(f"- {card_id}: {describe(scores)}")
    pressure = enemy_pressure(enemies, before, after)
    changed = {enemy_id for enemy_id, enemy in enemies.items() if has_shock(enemy)}
    relevant = changed | {enemy_id for enemy_id in pressure
                          if (enemy_id in rules and rules[enemy_id]["rule"] == "lightning_storm")
                          or any(action.get("element") == "lightning" for intent in enemies[enemy_id]["intents"]
                                 for action in intent["actions"])}
    print("\n## Enemies\n")
    for enemy_id in sorted(relevant):
        print(f"- {enemy_id}: {describe(pressure[enemy_id])}")
    print("\n## Authored encounter rosters\n")
    print("Encounter pressure sums per-unit printed attack and Shock pressure.")
    print("Lightning Storm contact is shown separately at its authored dial.\n")

    def roster(label, units, rule_id="", *, force=False):
        if not (force or relevant.intersection(units)):
            return
        score = [sum(pressure[enemy_id][i] for enemy_id in units) for i in (0, 1)]
        if rule_id:
            beat = rules[rule_id]
            rule_value = enemy_hit_pressure(beat["dials"], after)
            suffix = f" + {rule_value:.3f} per landed {rule_id} beat, unchanged"
        else:
            suffix = ""
        print(f"- {label}: {describe(score)}{suffix}")

    regulars = encounters["element_regulars"]
    groups = encounters["biome_groups"]
    for element, units in regulars.items():
        roster(f"element/{element}", units)
    for biome, entries in groups.items():
        for entry in entries:
            roster(f"biome/{entry['id']}", entry["units"])
    limits = encounters["rules"]
    for tier, entries in encounters["tiers"].items():
        ceiling = min(limits["max_units"], limits["tier_max_units"][tier])
        first_fight = {"1": 1, "2": 3, "3": 5}[tier]
        caps = {min(ceiling, cap) for number, cap in limits["fight_max_units"].items()
                if int(number) >= first_fight}
        for entry in entries:
            seen = set()
            # Each biome token shares one section, while a mystery's element
            # may differ. Keep token groups whole; trim concrete units last.
            for caps_at_fight, room_group, biome_groups in product(sorted(caps), regulars.values(), groups.values()):
                choices = [[room_group] if unit == "$element"
                           else [group["units"] for group in biome_groups] if unit == "$biome"
                           else [[unit]] for unit in entry["units"]]
                for selection in product(*choices):
                    expanded = [(unit, token.startswith("$"))
                                for token, group in zip(entry["units"], selection) for unit in group]
                    token_count = sum(token for _, token in expanded)
                    if token_count > caps_at_fight:
                        continue
                    concrete_left = caps_at_fight - token_count
                    units = []
                    for unit, token in expanded:
                        if token or concrete_left > 0:
                            units.append(unit)
                            concrete_left -= not token
                    variant = tuple(sorted(units))
                    if variant not in seen:
                        seen.add(variant)
                        roster(f"{entry['id']}/{'-'.join(units)}", units)
    for element, variant in specials["warband"]["variants"].items():
        rule_id = variant["order"]["battlefield_instance"]
        lightning = rules[rule_id]["rule"] == "lightning_storm"
        for tier in range(1, 4):
            roster(f"warband/{element}/T{tier}", [variant["captain"], *variant["escort"][:tier + 2]],
                   rule_id if lightning else "", force=lightning)
    snare = specials["umbral_snare"]
    for element, variant in snare["variants"].items():
        hunters = variant["hunters"]
        if isinstance(hunters, str):
            hunters = [hunters]
        rule_id = "snare_lightning" if element == "lightning" else ""
        initial_hunters = variant.get("start_hunters", 0)
        counts = [initial_hunters] if initial_hunters else range(snare["hunters_max"] + 1)
        for binders in range(1, len(snare["seal_after_player_turns"]) + 1):
            guards = [snare["jailer"]["unit"]] + [snare["sealbinder"]["unit"]] * binders
            for count in counts:
                units = guards + [hunters[index % len(hunters)] for index in range(count)]
                roster(f"umbral_snare/{element}/{binders + 1}-doors/{count}-hunters",
                       units, rule_id, force=bool(rule_id))
    for element, variant in specials["last_light"]["variants"].items():
        roster(f"last_light/{element}", ["wick_shade"] * specials["last_light"]["wick_shades"] + variant["attackers"])
    roster("guardian/storm_cantor", ["storm_cantor", "lightning_wisp", "bell_tender"], "storm_cantor", force=True)
    roster("dragon/zekarion", ["zekarion"], "zekarion", force=True)
    half_health = enemy_hit_pressure(rules["zekarion"]["at_half_health"]["dials"], after)
    print(f"- Zekarion at half Health: +{half_health:.3f} per landed Lightning Storm beat, unchanged")


if __name__ == "__main__":
    main()
