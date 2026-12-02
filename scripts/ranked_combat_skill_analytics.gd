extends RefCounted

const RECEIPTS := "ranked_combat_skill_receipts"
const CURSOR := "ranked_skill_event_revision_staged"

static func is_ranked(receipt: Dictionary) -> bool:
	var payload: Dictionary = receipt.get("payload", {})
	return receipt.get("event_type") == "skill_triggered" and payload.get("trigger_scope") == "combat" and payload.get("activation") == "triggered"

# Only the owner of an existing checkpoint calls this. The board keeps trigger
# revisions in memory, and the run checkpoint owns their replayable records.
static func stage(scene: Node, run: Dictionary, combat: Dictionary) -> void:
	var analytics: Dictionary = combat.get("analytics", {})
	var combat_id: String = str(analytics.get("combat_id", ""))
	if combat_id.is_empty() or bool(run.get("debug_boss_run", false)):
		return
	var staged: int = int(analytics.get(CURSOR, 0))
	var receipts: Array = run.get(RECEIPTS, [])
	if not receipts.is_empty():
		receipts = receipts.filter(func(receipt: Dictionary) -> bool:
			return not scene._analytics_store.has_idempotency_key(receipt["idempotency_key"])
		)
	var latest: int = staged
	var context: Dictionary = {}
	var new_receipts: Array[Dictionary]
	if int(combat.get("skill_event_revision", 0)) > staged:
		for event: Dictionary in combat.get("skill_events", []):
			var revision: int = int(event.get("revision", 0))
			if revision <= staged or event.get("activation") != "triggered":
				continue
			var id: String = str(event.get("skill_id", ""))
			var key: String = scene._combat_skill_event_idempotency_key(run, combat, revision, id)
			if key.is_empty():
				break
			if context.is_empty():
				context = scene._analytics_context_from_states(run, combat)
			new_receipts.append({
				"event_type": "skill_triggered", "idempotency_key": key, "context": context,
				"payload": {"skill_id": id, "activation": "triggered", "trigger_scope": "combat",
					"trigger_revision": revision, "turn": int(event.get("turn", 0)), "message": str(event.get("message", ""))}
			})
			latest = revision
	if latest > staged:
		var next_analytics: Dictionary = analytics.duplicate(false)
		next_analytics[CURSOR] = latest
		combat["analytics"] = next_analytics
		receipts = receipts.duplicate(false)
		receipts.append_array(new_receipts)
	if not receipts.is_empty():
		run[RECEIPTS] = receipts
	elif run.has(RECEIPTS):
		run.erase(RECEIPTS)

static func records(saved: Dictionary) -> Array[Dictionary]:
	var receipts: Array[Dictionary]
	receipts.assign(saved.get(RECEIPTS, []))
	# Save files written before the boundary split may still own ranked records
	# in the old outbox. Replay them without a new profile acknowledgement.
	for entry: Dictionary in saved.get("progression", {}).get("progression_analytics_outbox", []):
		if is_ranked(entry):
			receipts.append(entry)
	return receipts

static func deliver(store: RefCounted, saved: Dictionary, recovered: Array = []) -> bool:
	var receipts: Array[Dictionary] = records(saved)
	receipts.append_array(recovered)
	return receipts.is_empty() or store.write_events_durable(receipts)

static func replay_saved(scene: Node, saved: Dictionary, recovered: Array = []) -> bool:
	# A round-one card checkpoint may have saved only the combat journal.
	var combat: Dictionary = saved.get("combat_state", {})
	if int(combat.get("skill_event_revision", 0)) > int(combat.get("analytics", {}).get(CURSOR, 0)):
		saved = saved.duplicate(false)
		stage(scene, saved, combat.duplicate(false))
	return deliver(scene._analytics_store, saved, recovered)
