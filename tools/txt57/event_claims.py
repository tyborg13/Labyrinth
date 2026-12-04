"""Audit the rendered choice, preview and receipt rows against event transactions."""

EFFECT_EVIDENCE = {
    "hp": "scripts/event_rules.gd:218, scripts/event_preview.gd:65",
    "heal": "scripts/event_rules.gd:218, scripts/event_preview.gd:70",
    "heal_percent": "scripts/event_rules.gd:218, scripts/event_preview.gd:70",
    "max_hp": "scripts/event_rules.gd:223, scripts/event_preview.gd:72",
    "embers": "scripts/event_rules.gd:229, scripts/event_preview.gd:74",
    "relic": "scripts/event_rules.gd:233, scripts/event_rules.gd:367",
    "equipment": "scripts/event_rules.gd:233, scripts/event_rules.gd:367",
    "card": "scripts/event_rules.gd:249, scripts/event_rules.gd:399",
    "card_choice": "scripts/event_rules.gd:195, scripts/event_rules.gd:405, scripts/run_engine.gd:3943",
    "item": "scripts/event_rules.gd:291, scripts/event_preview.gd:83",
    "lose_item": "scripts/event_rules.gd:299, scripts/event_rules.gd:463",
    "reforge": "scripts/event_rules.gd:258, scripts/event_rules.gd:387",
    "transform_magic": "scripts/event_rules.gd:311, scripts/event_preview.gd:86",
    "omen": "scripts/event_rules.gd:332, scripts/omen_rules.gd:21",
    "defiance": "scripts/event_rules.gd:336, scripts/run_engine.gd:2273",
    "scout": "scripts/event_rules.gd:341",
    "reveal": "scripts/event_rules.gd:155, scripts/event_rules.gd:345",
}

RECEIPT_EVIDENCE = {
    "hp": 537, "heal": 538, "heal_percent": 538, "max_hp": 539, "embers": 540, "relic": 543,
    "equipment": 544, "card": 545, "item": 545, "card_choice": 546, "lose_item": 549,
    "reforge": 550, "transform_magic": 551, "omen": 552, "defiance": 555, "scout": 556, "reveal": 557,
}

NARRATIVES = {
    "moth_library/search": "Three spells survive your searching.",
    "mirror_of_skins/hand": "When you step back, one of your spells has changed.",
    "ash_confessional/some": "One of your spells no longer works quite the way you remember.",
    "shrine_last_door/kneel": "One additional Defiance survives Continue for this run.",
}


def _by_effect(sample, choice):
    """Group transcript rows by the authored effect that produced them."""
    count = len(choice["effects"])
    if count == 0:
        return []
    preview = sample["preview"]
    receipt = sample["receipt"]
    outcomes = sample["outcomes"]
    # A single authored effect can result in several item or transform rows.
    groups = []
    offset = 0
    for effect in choice["effects"]:
        kind = effect["type"]
        size = 0
        while offset + size < len(outcomes):
            row = outcomes[offset + size]
            if row["type"] != kind and row.get("substitution_for") != kind:
                break
            size += 1
            if kind not in ("item", "transform_magic"):
                break
        groups.append((preview[offset:offset + size], receipt[offset:offset + size], outcomes[offset:offset + size]))
        offset += size
    if offset != len(outcomes) or offset != len(preview):
        raise ValueError(f"Unrepresented transaction output: {choice['id']} {outcomes} {preview}")
    return groups


def _concrete_claims(kind, outcome):
    if outcome.get("substitution_for"):
        return [f"{outcome['amount']} Embers replace the unavailable {outcome['substitution_for']} reward."]
    if kind in {"hp", "heal", "heal_percent", "max_hp", "embers", "defiance", "scout"}:
        claims = [f"Resulting {kind.replace('_', ' ')} delta is {outcome['amount']:+d}."]
        if kind == "defiance":
            claims.append("The bonus is run-local and increases both capacity and remaining Defiance.")
        return claims
    if kind == "reveal":
        return [f"The reveal follows descendants up to {outcome['hops']} rooms ahead.",
                f"The receipt counts {len(outcome['rooms'])} newly revealed rooms."]
    if kind == "omen":
        return [f"The choice activates {outcome['id']}.", f"The duration is {outcome['fights']} combats."]
    if kind == "card_choice":
        return ["Choose at most 1 spell after Continue. Skip is available.",
                f"The {len(outcome['cards'])} offer IDs are {', '.join(outcome['cards'])}."]
    if "from" in outcome:
        target = outcome.get("slot", "deck")
        return [f"The transaction replaces {outcome['from']} with {outcome['to']} in slot {target}."]
    return [f"The exact {'removed' if kind == 'lose_item' else 'acquired'} ID is {outcome['id']}."]


def _pool_claims(effect):
    kind = effect["type"]
    if kind == "relic":
        return [
            f"The named relic is seeded and fixed before the choice is confirmed. The pool prefers {effect['rarity']} and excludes owned and exclusive relics.",
            "A fallback can return another rarity or substitute Embers if no eligible relic remains.",
        ]
    if kind == "equipment":
        slot = effect.get("slot", "any eligible slot")
        return [f"The named gear is fixed before confirmation. The pool prefers {effect['rarity']} in {slot}, excludes owned gear and reserves Cracked Lantern.",
                "The selected gear can fall back to other rarities or substitute Embers when no eligible gear remains."]
    if kind == "card":
        return [f"The named spell goes straight into the deck. The seeded pool prefers {effect['rarity']} and uses element {effect.get('element', 'any')}."]
    if kind == "card_choice":
        return [f"The seeded roll requests {effect['count']} distinct spells from element {effect.get('element', 'any')} with floor {effect.get('min_rarity', 'common')}.",
                "The preview and Continue both apply the same saved deferred-offer substitution when present."]
    if kind == "item":
        return [f"The choice rolls {effect['count']} consumables into the pack. The same ID may be rolled more than once."]
    if kind == "lose_item":
        return ["The named loss is seeded from pack consumables first and from equipped consumables if the pack has none."]
    if kind == "reforge":
        return [f"The named replacement is in the equipped {effect['slot']} slot. The pool prefers a {effect['rarity_step']:+d}-tier change but can fall back."]
    if kind == "transform_magic":
        return [f"The change targets up to {effect['count']} distinct occupied spell slots using a seeded roll.",
                f"The replacement pool prefers a {effect['rarity_step']:+d}-tier change from that spell and excludes the replaced spell ID."]
    return []


def add_events(audit, catalog, inline):
    for event_id, event in catalog["events"].items():
        for choice in event["choices"]:
            id = f"{event_id}/{choice['id']}"
            audit.owner(id, f"{event['title']} · {choice['label']}", "Event choice")
            samples = [audit.proof["EVENT"][id, depth] for depth in (0, 20)]
            case = f"{id} depth0, {id} depth20"
            if not choice["effects"]:
                audit.claim(id, f"“{samples[0]['label']}” ends the event without a cost or reward.",
                            "scripts/event_rules.gd:168, scripts/event_rules.gd:195", case)
            if samples[0]["label"] != samples[1]["label"] or any("Embers" in s["label"] and any(c.isdigit() for c in s["label"]) for s in samples):
                audit.claim(id, "Label names the Ember stake shown for each Depth: " +
                            " / ".join(f"Depth {d} “{s['label']}”" for d, s in zip((0, 20), samples)),
                            "scripts/event_rules.gd:115, scripts/depth_rules.gd:118", case)
            for requirement in choice.get("requires", []):
                kind = requirement["type"]
                boundary = f"{id} {kind}"
                # The checked-in TXT57 transcript predates this requirement.
                if kind == "health_missing" and boundary not in audit.case_value:
                    continue
                audit.claim(id, "Disabled reason: " + audit.case_value[boundary],
                            "scripts/event_rules.gd:134, scripts/depth_rules.gd:127", boundary)
            grouped_variants = [_by_effect(sample, choice) for sample in samples]
            for index, effect in enumerate(choice["effects"]):
                kind = effect["type"]
                evidence = EFFECT_EVIDENCE[kind]
                for claim in _pool_claims(effect):
                    audit.claim(id, claim, evidence, case)
                groups = [group[index] for group in grouped_variants]
                seen = set()
                for depth, (preview, receipt, outcomes) in zip((0, 20), groups):
                    for line, copy, outcome in zip(preview, receipt, outcomes):
                        texts = (inline(line["text"]), inline(copy))
                        if texts in seen:
                            continue
                        seen.add(texts)
                        for claim in _concrete_claims(kind, outcome):
                            audit.claim(id, f"Depth {depth} · “{texts[0]}” / “{texts[1]}” · {claim}",
                                        f"{evidence}, scripts/event_rules.gd:{RECEIPT_EVIDENCE[kind]}", f"{id} depth{depth}")
            if id in NARRATIVES:
                witness = f"{id} defiance_continue" if id == "shrine_last_door/kneel" else case
                audit.claim(id, NARRATIVES[id], "scripts/event_rules.gd:176, scripts/event_rules.gd:181", witness)
    _narrative_findings(audit)


def _narrative_findings(audit):
    for id in ("whispering_well/drink", "drowned_chapel/wash", "hoarfrost_spring/bathe"):
        if audit.case_value.get(f"{id} health_missing") == "Your Health is full.":
            continue
        audit.claim(id, "The result narrative says your wounds close.", "scripts/event_rules.gd:181, scripts/event_rules.gd:218",
                    f"{id} full_health", "FALSE", "Use the healing choice at full Health.",
                    "The narrative reports wound closure while the choice restores 0 Health.",
                    audit.census_surfaces(id, "Event result narrative"))
    audit.claim("drowned_chapel/wash", "“So is everywhere after it” implies darkness lasts indefinitely after the chapel.",
                "scripts/omen_rules.gd:38, scripts/run_engine.gd:1243", "deepening_dark duration", "VAGUE",
                "Wash your wounds, then resolve three combats and enter a fourth.",
                "Deepening Dark expires after the third combat.",
                audit.census_surfaces("drowned_chapel/wash", "Event result narrative"))
    audit.claim("abandoned_forge/weapon", "The result says your weapon comes out better.",
                "scripts/event_rules.gd:181, scripts/event_rules.gd:258",
                "abandoned_forge/weapon empty_reforge_pool", "FALSE",
                "Choose Reforge your weapon while every other eligible weapon is already owned.",
                "The Training Sword remains equipped and the reward becomes 40 Embers.",
                audit.census_surfaces("abandoned_forge/weapon", "Event result narrative"))
    audit.claim("tinkers_cart/trade", "“The better one” compares the outgoing item and the new gear.",
                "scripts/event_rules.gd:233, scripts/event_rules.gd:299, scripts/event_rules.gd:367",
                "tinkers_cart/trade depth0", "VAGUE",
                "Trade a pack consumable while a random equipment reward is eligible.",
                "The event compares neither rarity nor utility between the removed consumable and the offered gear.",
                audit.census_surfaces("tinkers_cart/trade", "Event result narrative"))
    audit.claim("last_expedition/stay", "“You walk faster than you came” can read as a Movement increase.",
                "scripts/event_rules.gd:332, scripts/omen_rules.gd:94",
                "quickened_blood effect", "VAGUE",
                "Sit with the expedition and enter the next combat with Quickened Blood.",
                "The first turn gains a Card Play and its Movement capacity does not change.",
                audit.census_surfaces("last_expedition/stay", "Event result narrative"))
    audit.claim("petrified_pilgrims/touch", "“It does not leave” can read as a permanent defensive effect.",
                "scripts/omen_rules.gd:38, scripts/event_rules.gd:223", "stone_vow duration", "VAGUE",
                "Touch the pilgrim and finish three combats.",
                "The reduction in max Health persists, while Stone Vow expires after the third combat.",
                audit.census_surfaces("petrified_pilgrims/touch", "Event result narrative"))
