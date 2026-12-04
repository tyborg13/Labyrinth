extends RefCounted
## Legacy profile evidence has several retention windows. Infer only from
## sources that identify defeated dragons or prove a full six-section escape.

const Length = preload("res://scripts/descent_length_rules.gd")
const Bosses = preload("res://scripts/dragon_boss_library.gd")

static func killed_dragons(profile: Dictionary, records: Variant) -> Dictionary:
	var killed: Dictionary = {}
	var totals: Dictionary = profile.get("chronicle_totals", {}) if profile.get("chronicle_totals") is Dictionary else {}
	var recent_four_escapes: int = 0
	var has_legacy_escape: bool = false
	var has_four_section_evidence: bool = int(totals.get("four_section_escapes", 0)) > 0
	if records is Array:
		for record: Variant in records:
			if not record is Dictionary or str(record.get("run_id", "")).is_empty(): continue
			if str(record.get("outcome", "")) not in ["victory", "defeat", "embrace"]: continue
			var four_sections: bool = int(record.get("sections_total", Length.LEGACY_SECTIONS)) == Length.FOUR_SECTIONS
			if record["outcome"] == "victory" and not bool(record.get("demo_clear", false)):
				killed[Bosses.SHADOW_BOSS_ID] = true
				if four_sections: recent_four_escapes += 1
				else: has_legacy_escape = true
			if record.get("dragon_kill_ids") is Array:
				_add_ids(killed, record["dragon_kill_ids"])
			elif record.get("dragon_ids") is Array:
				# Legacy records give the section bosses reached in order. A
				# later section requires killing the preceding section's boss.
				var reached: Array = record["dragon_ids"]
				_add_ids(killed, reached.slice(0, clampi(int(record.get("dragons_slain", 0)), 0, reached.size())))
	var results: Variant = profile.get("completed_run_results")
	if results is Array:
		for result: Variant in results:
			if result is Dictionary:
				has_four_section_evidence = _add_score_kills(killed, result.get("lines")) or has_four_section_evidence
	var last: Variant = profile.get("last_run_result")
	if last is Dictionary:
		has_four_section_evidence = _add_score_kills(killed, last.get("lines")) or has_four_section_evidence
	var receipts: Variant = profile.get("progression_analytics_outbox")
	if receipts is Array:
		for receipt: Variant in receipts:
			if receipt is Dictionary:
				has_four_section_evidence = _add_receipt_kills(killed, receipt) or has_four_section_evidence
	var gifts: Variant = profile.get("starting_relic_gifts")
	if gifts is Array:
		for gift: Variant in gifts:
			if gift is Dictionary and str(gift.get("relic_id", "")) == Bosses.relic_for_boss(Bosses.SHADOW_BOSS_ID):
				killed[Bosses.SHADOW_BOSS_ID] = true
	var four_escapes: int = maxi(recent_four_escapes, int(totals.get("four_section_escapes", 0)))
	var only_legacy_evidence: bool = four_escapes == 0 and not has_four_section_evidence
	var legacy_total: bool = int(totals.get("escapes", 0)) > four_escapes
	# When available, the lifetime split survives eviction of the Chronicle row.
	# Earlier experiment profiles can still identify a four-section clear by
	# its retained record, its score row, or its terminal receipt.
	if has_legacy_escape or (legacy_total and (totals.has("four_section_escapes") or only_legacy_evidence)):
		killed[Bosses.SHADOW_BOSS_ID] = true
		_add_ids(killed, Bosses.ELEMENTAL_BOSS_IDS)
	elif only_legacy_evidence and (killed.has(Bosses.SHADOW_BOSS_ID) or int(profile.get("umbra_depth_unlocked", 0)) > 0):
		killed[Bosses.SHADOW_BOSS_ID] = true
		_add_ids(killed, Bosses.ELEMENTAL_BOSS_IDS)
	return killed

static func _add_ids(killed: Dictionary, ids: Array) -> void:
	for id: Variant in ids:
		killed[str(id)] = true

static func _add_score_kills(killed: Dictionary, lines: Variant) -> bool:
	if not lines is Array: return false
	var four_sections: bool = false
	for line: Variant in lines:
		if not line is Dictionary: continue
		if line.get("id") == "escaped":
			killed[Bosses.SHADOW_BOSS_ID] = true
		elif line.get("id") == "dragons_slain":
			var detail: String = str(line.get("detail", ""))
			if detail == "All six":
				killed[Bosses.SHADOW_BOSS_ID] = true
				_add_ids(killed, Bosses.ELEMENTAL_BOSS_IDS)
				continue
			if detail == "All four":
				four_sections = true
				continue
			for name: String in detail.split(", ", false):
				# Score rows persist canonical short names rather than IDs.
				killed[name.to_lower()] = true
	return four_sections

static func _add_receipt_kills(killed: Dictionary, receipt: Dictionary) -> bool:
	var payload: Variant = receipt.get("payload")
	var context: Variant = receipt.get("context")
	if not payload is Dictionary or not context is Dictionary or bool(context.get("debug_boss_run", false)): return false
	match str(receipt.get("event_type", "")):
		"run_scored":
			return _add_score_kills(killed, payload.get("lines"))
		"run_ended":
			if payload.get("build_kind") == "full" and payload.get("outcome") == "victory":
				killed[Bosses.SHADOW_BOSS_ID] = true
				return int(payload.get("sections_total", Length.LEGACY_SECTIONS)) == Length.FOUR_SECTIONS
		"reward_offered", "reward_claimed":
			if payload.get("reward_kind") == "dragon_milestone":
				killed[str(payload.get("boss_id", ""))] = true
		"combat_ended":
			if context.get("room_type") == "boss" and payload.get("outcome") == "victory":
				killed[str(context.get("boss_id", ""))] = true
	return false
