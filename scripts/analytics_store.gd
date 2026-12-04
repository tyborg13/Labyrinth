extends RefCounted
class_name AnalyticsStore

const SCHEMA_VERSION: int = 1
const DEFAULT_STORAGE_DIR: String = "user://analytics"
const META_FILE_NAME: String = "meta.json"
const PersistenceDisk = preload("res://scripts/persistence_disk_worker.gd")

static var _storage_dir: String = DEFAULT_STORAGE_DIR
static var _storage_generation: int = 0
static var _write_failure_generation: int = 0
static var _writer := preload("res://scripts/ordered_background_writer.gd").new()
static var _writers_by_directory: Dictionary = {}
static var _open_batch: Dictionary = {}
static var _pending_batches: Array[Dictionary]
static var _append_ready_paths: Dictionary = {}
static var _receipt_orders: Dictionary = {}
const ACHIEVEMENT_WRITER_PUMP := &"achievement_writer_pump"
# Disabled outside the headless I/O proof.
static var _history_opens_for_test: int = -1
var deferred_writes: bool = false

var _install_id: String = ""
var _session_id: String = ""
var _sequence: int = 0
var _known_idempotency_keys: Dictionary = {}
var _known_idempotency_generation: int = -1

static func set_storage_dir(path: String) -> void:
	flush_pending_events()
	_writers_by_directory[ProjectSettings.globalize_path(_storage_dir).simplify_path()] = _writer
	var next_storage_dir: String = path if not path.is_empty() else DEFAULT_STORAGE_DIR
	if next_storage_dir != _storage_dir:
		_storage_dir = next_storage_dir
		var directory: String = ProjectSettings.globalize_path(_storage_dir).simplify_path()
		if not _writers_by_directory.has(directory):
			_writers_by_directory[directory] = preload("res://scripts/ordered_background_writer.gd").new()
		_writer = _writers_by_directory[directory]
		_storage_generation += 1

static func storage_dir() -> String:
	return _storage_dir

static func clear_storage() -> void:
	if not flush_pending_events(): return
	var absolute_dir: String = ProjectSettings.globalize_path(_storage_dir).simplify_path()
	PersistenceDisk.run(_clear_directory.bind(absolute_dir))
	_storage_generation += 1
	_receipt_orders.erase(absolute_dir)

static func _clear_directory(absolute_dir: String) -> bool:
	if DirAccess.dir_exists_absolute(absolute_dir):
		_remove_dir_contents_recursive(absolute_dir)
	for path: String in _append_ready_paths.keys():
		if path.get_base_dir() == absolute_dir: _append_ready_paths.erase(path)
	return DirAccess.make_dir_recursive_absolute(absolute_dir) == OK

static func load_all_events() -> Array[Dictionary]:
	flush_pending_events()
	return _read_all_events()

static func _read_all_events() -> Array[Dictionary]:
	var events: Array[Dictionary]
	var absolute_dir: String = ProjectSettings.globalize_path(_storage_dir)
	if not DirAccess.dir_exists_absolute(absolute_dir):
		return events
	var filenames: Array[String]
	var dir: DirAccess = DirAccess.open(absolute_dir)
	if dir == null:
		return events
	dir.list_dir_begin()
	while true:
		var name: String = dir.get_next()
		if name.is_empty():
			break
		if dir.current_is_dir():
			continue
		if name.get_extension() != "jsonl":
			continue
		filenames.append(name)
	dir.list_dir_end()
	filenames.sort()
	for filename: String in filenames:
		if _history_opens_for_test >= 0: _history_opens_for_test += 1
		var file: FileAccess = FileAccess.open(absolute_dir.path_join(filename), FileAccess.READ)
		if file == null:
			continue
		while not file.eof_reached():
			var line: String = file.get_line()
			if line.strip_edges().is_empty():
				continue
			var parser := JSON.new()
			if parser.parse(line) == OK and parser.data is Dictionary:
				events.append((parser.data as Dictionary).duplicate(true))
	return events

# Title replay fast path: true when every key already has a complete row on
# disk. Reads the newest logs first and stops once all are found, so a receipt
# waiting for its acknowledgment costs a tail read, not a full deduplicating
# parse. Older row shapes are not matched; callers then use the full writer.
static func has_durable_rows(keys: Array) -> bool:
	if not flush_pending_events(): return false
	return has_durable_rows_at(keys, ProjectSettings.globalize_path(_storage_dir))

# Checkpoint transactions already run on the disk worker. This reader only
# inspects complete lines and never dispatches or waits on the analytics queue.
static func has_durable_rows_at(keys: Array, absolute_dir: String, accept_combat_aliases: bool = false) -> bool:
	var remaining: Dictionary = {}
	for key: Variant in keys:
		if not str(key).is_empty(): remaining[str(key)] = true
	if remaining.is_empty(): return true
	if not DirAccess.dir_exists_absolute(absolute_dir): return false
	var filenames: Array[String]
	for name: String in DirAccess.get_files_at(absolute_dir):
		if name.get_extension() == "jsonl": filenames.append(name)
	filenames.sort()
	for index: int in range(filenames.size() - 1, -1, -1):
		if _history_opens_for_test >= 0: _history_opens_for_test += 1
		var text: String = FileAccess.get_file_as_string(absolute_dir.path_join(filenames[index]))
		for key: String in remaining.keys():
			if _has_complete_row(text, "\"idempotency_key\":" + JSON.stringify(key), key):
				remaining.erase(key)
			elif accept_combat_aliases and (key.begins_with("combat_ended|") or key.begins_with("reward_offered|")):
				var combat_id: String = key.substr(key.find("|") + 1)
				if _has_complete_row(text, "\"combat_id\":" + JSON.stringify(combat_id), key, combat_id):
					remaining.erase(key)
		if remaining.is_empty(): return true
	return false

static func _has_complete_row(text: String, needle: String, key: String, combat_id: String = "") -> bool:
	var at := text.find(needle)
	while at >= 0:
		var end := text.find("\n", at)
		# An interrupted tail has no newline and is not a durable row.
		if end < 0: return false
		var start := text.rfind("\n", at) + 1
		var parser := JSON.new()
		if parser.parse(text.substr(start, end - start)) == OK and parser.data is Dictionary:
			var row: Dictionary = parser.data
			if combat_id.is_empty():
				if row.get("idempotency_key") == key: return true
			elif row.get("event_type") == key.get_slice("|", 0) and row.get("combat_id") == combat_id:
				return true
		at = text.find(needle, end)
	return false

func _init(achievement_directory: String = "") -> void:
	if not achievement_directory.is_empty():
		_install_id = _ensure_installation_id(achievement_directory)
		_session_id = _random_id("session")
		return
	_install_id = _ensure_installation_id()
	_session_id = _random_id("session")
	flush_pending_events()
	_reload_known_idempotency_keys()

func write_event(event_type: String, context: Dictionary = {}, payload: Dictionary = {}, idempotency_key: String = "") -> bool:
	if event_type.is_empty():
		return false
	if _receipt_order().busy():
		return _write_ordered_events([{"event_type": event_type, "context": context, "payload": payload, "idempotency_key": idempotency_key}], false)
	_ensure_known_idempotency_keys_current()
	if not idempotency_key.is_empty() and _known_idempotency_keys.has(idempotency_key):
		return true if deferred_writes else flush_pending_events()
	_sequence += 1
	var wrote_event: bool = _append_records([_event_record(event_type, context, payload, idempotency_key)])
	if wrote_event and not idempotency_key.is_empty():
		_storage_generation += 1
		_known_idempotency_keys[idempotency_key] = true
		_known_idempotency_generation = _storage_generation
	elif not wrote_event and not idempotency_key.is_empty():
		# A failed append may still have reached disk before FileAccess surfaced the
		# error. Invalidate peer stores and rebuild this cache so an immediate retry
		# remains idempotent.
		_storage_generation += 1
		_reload_known_idempotency_keys()
	return wrote_event

func write_events(events: Array) -> bool:
	if events.is_empty():
		return true
	if _receipt_order().busy(): return _write_ordered_events(events, false)
	_ensure_known_idempotency_keys_current()
	var existing_idempotency_keys: Dictionary = _known_idempotency_keys.duplicate(false)
	var records: Array[Dictionary]
	var appended_idempotency_keys: Array[String]
	for event_var: Variant in events:
		if typeof(event_var) != TYPE_DICTIONARY:
			continue
		var event: Dictionary = event_var as Dictionary
		var event_type: String = str(event.get("event_type", ""))
		if event_type.is_empty():
			continue
		var idempotency_key: String = str(event.get("idempotency_key", ""))
		if not idempotency_key.is_empty() and existing_idempotency_keys.has(idempotency_key):
			continue
		_sequence += 1
		records.append(_event_record(
			event_type,
			event.get("context", {}) as Dictionary,
			event.get("payload", {}) as Dictionary,
			idempotency_key
		))
		if not idempotency_key.is_empty():
			existing_idempotency_keys[idempotency_key] = true
			appended_idempotency_keys.append(idempotency_key)
	var wrote_events: bool = _append_records(records)
	if wrote_events:
		if not appended_idempotency_keys.is_empty():
			_storage_generation += 1
		for idempotency_key: String in appended_idempotency_keys:
			_known_idempotency_keys[idempotency_key] = true
		_known_idempotency_generation = _storage_generation
	elif not appended_idempotency_keys.is_empty():
		_storage_generation += 1
		_reload_known_idempotency_keys()
	return wrote_events

# Replay-safe outboxes acknowledge only completed appends. These barriers are
# used by their existing deferred protocol and terminal/explicit checkpoints.
func write_event_durable(event_type: String, context: Dictionary = {}, payload: Dictionary = {}, idempotency_key: String = "") -> bool:
	if _receipt_order().busy():
		return write_events_durable([{"event_type": event_type, "context": context, "payload": payload, "idempotency_key": idempotency_key}])
	return write_event(event_type, context, payload, idempotency_key) and flush_pending_events()

func write_events_durable(events: Array) -> bool:
	if _receipt_order().busy(): return _write_ordered_events(events, true)
	return write_events(events) and flush_pending_events()

func _receipt_order() -> RefCounted:
	var directory: String = ProjectSettings.globalize_path(_storage_dir).simplify_path()
	if not _receipt_orders.has(directory):
		_receipt_orders[directory] = preload("res://scripts/analytics_receipt_order.gd").new()
	return _receipt_orders[directory]

func hold_ordered_receipts(events: Array) -> void:
	if events.is_empty(): return
	_ensure_known_idempotency_keys_current()
	var order: RefCounted = _receipt_order()
	var changed: bool = false
	for event: Dictionary in events:
		var key: String = str(event.get("idempotency_key", ""))
		if key.is_empty() or _known_idempotency_keys.has(key): continue
		_sequence += 1
		order.append(_event_record(str(event["event_type"]), event.get("context", {}), event.get("payload", {}), key), _event_file_path(), false)
		_known_idempotency_keys[key] = true
		changed = true
	if changed:
		_storage_generation += 1
		_known_idempotency_generation = _storage_generation

func _write_ordered_events(events: Array, durable: bool) -> bool:
	_ensure_known_idempotency_keys_current()
	var order: RefCounted = _receipt_order()
	var required_ids: Array[String]
	for value: Variant in events:
		if not value is Dictionary or str(value.get("event_type", "")).is_empty(): continue
		var event: Dictionary = value
		var key: String = str(event.get("idempotency_key", ""))
		var held: Dictionary = order.find_key(key)
		if not held.is_empty():
			if durable: held["ready"] = true
			required_ids.append(str(held["record"]["event_id"]))
			continue
		if not key.is_empty() and _known_idempotency_keys.has(key): continue
		_sequence += 1
		var record: Dictionary = _event_record(str(event["event_type"]), event.get("context", {}), event.get("payload", {}), key)
		order.append(record, _event_file_path(), true)
		required_ids.append(str(record["event_id"]))
		if not key.is_empty(): _known_idempotency_keys[key] = true
	_storage_generation += 1
	_known_idempotency_generation = _storage_generation
	# Ordinary emitters have transferred ownership to the FIFO, not delivered a
	# receipt. Reads/automatic disk drains cannot bypass an unsaved checkpoint.
	if not durable: return true
	while order.busy():
		var batch: Dictionary = order.next_batch()
		if batch.is_empty(): break
		var count: int = batch["records"].size()
		if not bool(batch["submitted"]):
			if not _append_records_at(str(batch["path"]), batch["records"]): return false
			order.mark_submitted(count)
		if not flush_pending_events(): return false
		order.acknowledge(count)
	for id: String in required_ids:
		if order.contains_id(id): return false
	return flush_pending_events()

func has_idempotency_key(key: String) -> bool:
	_ensure_known_idempotency_keys_current()
	if not _receipt_order().find_key(key).is_empty(): return false
	# Receipt owners may acknowledge only completed appends. Queue reservations
	# deduplicate emitters, but must never impersonate a durable receipt.
	for batch: Dictionary in _pending_batches:
		if str(batch["path"]).get_base_dir() != ProjectSettings.globalize_path(_storage_dir): continue
		for record: Dictionary in batch["records"]:
			if str(record.get("idempotency_key", "")) == key: return false
	return _known_idempotency_keys.has(key)

static func write_failure_generation() -> int:
	return _write_failure_generation

func _ensure_known_idempotency_keys_current() -> void:
	if _known_idempotency_generation != _storage_generation:
		_reload_known_idempotency_keys()

static func run_ended_key(run_id: String) -> String:
	return "run_ended|%s" % run_id

static func combat_ended_key(combat_id: String) -> String:
	return "combat_ended|%s" % combat_id

static func reward_offered_key(combat_id: String) -> String:
	return "reward_offered|%s" % combat_id

static func dragon_claim_key(milestone: String, run_id: String) -> String:
	var suffix: int = milestone.find(":dragon:")
	if not run_id.is_empty() and milestone.begins_with("run:") and suffix >= 0:
		milestone = run_id + milestone.substr(suffix)
	return "reward_claimed|%s" % milestone

func _reload_known_idempotency_keys() -> void:
	_known_idempotency_keys.clear()
	# Refreshing deduplication during an emitter is not a write barrier. In
	# particular, failure invalidation must not force an append on a commit frame.
	for existing_event: Dictionary in _read_all_events():
		var existing_key: String = str(existing_event.get("idempotency_key", ""))
		if not existing_key.is_empty():
			_known_idempotency_keys[existing_key] = true
		# Earlier releases emitted some endings unkeyed or keyed by score ID.
		# Index their recorded run identity without rewriting append-only files.
		var run_id: String = str(existing_event.get("run_id", ""))
		if existing_event.get("event_type") == "run_ended" and not run_id.is_empty():
			_known_idempotency_keys[run_ended_key(run_id)] = true
		var combat_id: String = str(existing_event.get("combat_id", ""))
		if existing_event.get("event_type") == "combat_ended" and not combat_id.is_empty():
			_known_idempotency_keys[combat_ended_key(combat_id)] = true
		if existing_event.get("event_type") == "reward_offered" and not combat_id.is_empty():
			_known_idempotency_keys[reward_offered_key(combat_id)] = true
		if existing_event.get("event_type") == "reward_claimed" and existing_key.begins_with("reward_claimed|"):
			_known_idempotency_keys[dragon_claim_key(existing_key.trim_prefix("reward_claimed|"), run_id)] = true
	# Failed batches still own their reservations. A replay cannot manufacture a
	# second record while the original queued append is waiting to retry.
	for batch: Dictionary in _pending_batches:
		if str(batch["path"]).get_base_dir() != ProjectSettings.globalize_path(_storage_dir): continue
		for record: Dictionary in batch["records"]:
			var key: String = str(record.get("idempotency_key", ""))
			if not key.is_empty(): _known_idempotency_keys[key] = true
	for entry: Dictionary in _receipt_order().entries:
		var key: String = str(entry["record"].get("idempotency_key", ""))
		if not key.is_empty(): _known_idempotency_keys[key] = true
	_known_idempotency_generation = _storage_generation

func _event_record(event_type: String, context: Dictionary, payload: Dictionary, idempotency_key: String) -> Dictionary:
	return {
		"balance_revision": preload("res://scripts/game_data.gd").BALANCE_REVISION,
		"balance_transition": _sanitize_variant(context.get("balance_transition", {})),
		"schema_version": SCHEMA_VERSION,
		"event_id": _random_id("evt"),
		"event_type": event_type,
		"idempotency_key": idempotency_key,
		"timestamp_utc": _timestamp_utc_iso(),
		"install_id": _install_id,
		"session_id": _session_id,
		"sequence": _sequence,
		"run_id": str(context.get("run_id", "")),
		"debug_boss_run": bool(context.get("debug_boss_run", false)),
		"combat_id": str(context.get("combat_id", "")),
		"turn": int(context.get("turn", 0)),
		"initiative_clock": int(context.get("initiative_clock", 0)),
		"current_actor_kind": str(context.get("current_actor_kind", "")),
		"current_actor_key": str(context.get("current_actor_key", "")),
		"room_depth": int(context.get("room_depth", 0)),
		"room_element": str(context.get("room_element", "")),
		"room_type": str(context.get("room_type", "")),
		"guardian_id": str(context.get("guardian_id", "")),
		"boss_id": str(context.get("boss_id", "")),
		"objective_name": str(context.get("objective_name", "")),
		"relics": _sanitize_variant(context.get("relics", [])),
		"defiance_capacity": int(context.get("defiance_capacity", 0)),
		"defiance_remaining": int(context.get("defiance_remaining", 0)),
		"combat_unit_scale": int(context.get("combat_unit_scale", 1)),
		"encounter_id": str(context.get("encounter_id", "")),
		"biome": str(context.get("biome", "")),
		"special_type": str(context.get("special_type", "")),
		"special_variant": str(context.get("special_variant", "")),
		"section_index": int(context.get("section_index", -1)),
		"player_hp": int(context.get("player_hp", -1)),
		"player_max_hp": int(context.get("player_max_hp", -1)),
		"progression_level": int(context.get("progression_level", 1)),
		"progression_stats": _sanitize_variant(context.get("progression_stats", {})),
		"progression_skills": _sanitize_variant(context.get("progression_skills", [])),
		"progression_skill_ranks": _sanitize_variant(context.get("progression_skill_ranks", {})),
		"moltshards": int(context.get("moltshards", 0)),
		"deck_size": int(context.get("deck_size", 0)),
		"rules_version": int(context.get("rules_version", 5)),
		"surface_revision": int(context.get("surface_revision", 0)),
		"umbra_stage": str(context.get("umbra_stage", "")),
		"umbra_radius": int(context.get("umbra_radius", -1)),
		"visible_enemy_count": int(context.get("visible_enemy_count", -1)),
		"objective_type": str(context.get("objective_type", "")),
		"card_id": str(context.get("card_id", "")),
		"card_instance_id": str(context.get("card_instance_id", "")),
		"payload": _sanitize_variant(payload)
	}

func session_id() -> String:
	return _session_id

func _append_records(records: Array) -> bool:
	return _append_records_at(_event_file_path(), records)

func _append_records_at(path: String, records: Array) -> bool:
	if records.is_empty(): return deferred_writes or flush_pending_events()
	if not deferred_writes:
		if not flush_pending_events(): return false
		if not PersistenceDisk.run(_append_jsonl_at.bind(path, _serialize_records(records))): return false
	elif not bool(_open_batch.get("sealed", true)) and str(_open_batch["path"]) == path:
		(_open_batch["records"] as Array).append_array(records)
	else:
		_open_batch = {"sealed": false, "path": path, "records": records}
		_pending_batches.append(_open_batch)
		_writer.submit_prepared(_prepare_queued_batch.bind(_open_batch), false, _settle_queued_batch.bind(_open_batch))
	preload("res://scripts/play_stats.gd").observe_records(records)
	return true

static func _prepare_queued_batch(batch: Dictionary) -> Callable:
	if not bool(batch["sealed"]):
		batch["sealed"] = true
		batch["lines"] = _serialize_records(batch["records"])
	return _append_jsonl_at.bind(str(batch["path"]), batch["lines"])

static func _settle_queued_batch(succeeded: bool, batch: Dictionary) -> void:
	if succeeded: _pending_batches.erase(batch)

static func queue_achievement_receipts(receipts: Array[Dictionary], acknowledge: Callable) -> void:
	if receipts.is_empty(): return
	var directory := ProjectSettings.globalize_path(_storage_dir)
	_writer.submit(_append_achievement_receipts_at.bind(directory, receipts, acknowledge))
	if not _writer.has_meta(ACHIEVEMENT_WRITER_PUMP):
		_writer.set_meta(ACHIEVEMENT_WRITER_PUMP, true)
		_poll_achievement_writer_at_title.call_deferred(_writer)

static func _poll_achievement_writer_at_title(writer: RefCounted) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	while tree != null and writer.busy():
		var scene := tree.current_scene
		if scene != null and scene.has_node("RunPersistence"): break
		await tree.process_frame
		if not writer.poll(): break
	writer.remove_meta(ACHIEVEMENT_WRITER_PUMP)

static func _append_achievement_receipts_at(directory: String, receipts: Array[Dictionary], acknowledge: Callable) -> bool:
	var store := new(directory)
	var logged: Dictionary = {}
	for row: Dictionary in receipts:
		var api_name: String = row["payload"]["api_name"]
		# The immutable single-row file is an atomic append to the JSONL
		# ledger. Its name also covers a crash after append but before ack.
		var path := directory.path_join("achievement-%s.jsonl" % api_name.sha256_text())
		if not FileAccess.file_exists(path):
			store._sequence += 1
			var record := store._event_record(row["event_type"], row["context"], row["payload"], row["idempotency_key"])
			if not _publish_achievement_row(path, (JSON.stringify(record) + "\n").to_utf8_buffer()): return false
		logged[api_name] = true
	return acknowledge.call(logged)

static func _publish_achievement_row(path: String, bytes: PackedByteArray) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null: return false
	file.store_buffer(bytes)
	file.flush()
	var succeeded := file.get_error() == OK
	file.close()
	return succeeded and DirAccess.rename_absolute(temporary, path) == OK

static func _serialize_records(records: Array) -> Array[Dictionary]:
	var lines: Array[Dictionary]
	for record: Dictionary in records:
		lines.append({"event_id": record["event_id"], "idempotency_key": record["idempotency_key"],
			"bytes": (JSON.stringify(record) + "\n").to_utf8_buffer()})
	return lines

static func poll_pending_events(idle: bool = true) -> void:
	_writer.poll(idle)
	_observe_writer_failure()

static func collect_completed_events() -> void:
	_writer.collect()
	_observe_writer_failure()

static func _observe_writer_failure() -> void:
	if _writer.take_failure():
		_write_failure_generation += 1
		_storage_generation += 1
		push_error("Failed to append queued analytics events.")

static func flush_pending_events(all_directories: bool = false) -> bool:
	var writers: Array[RefCounted]
	writers.append(_writer)
	if all_directories:
		for writer: RefCounted in _writers_by_directory.values():
			if not writers.has(writer): writers.append(writer)
	var succeeded: bool = true
	for writer: RefCounted in writers:
		if not writer.flush(): succeeded = false
		writer.take_failure()
	if not succeeded:
		_write_failure_generation += 1
		_storage_generation += 1
		push_error("Failed to flush queued analytics events.")
	return succeeded

static func _append_jsonl_at(path: String, lines: Array[Dictionary]) -> bool:
	if lines.is_empty():
		return true
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open(path, FileAccess.WRITE_READ)
	if file == null:
		return _append_failed(path)
	var recovered: Dictionary = {}
	if not _append_ready_paths.has(path):
		if _history_opens_for_test >= 0 and file.get_length() > 0: _history_opens_for_test += 1
		# Preserve every byte, including an interrupted tail, but put the next
		# record on its own line. Complete records from a failed batch are skipped
		# on retry using their original event IDs (even without idempotency keys).
		while file.get_position() < file.get_length():
			var parser := JSON.new()
			if parser.parse(file.get_line()) == OK and parser.data is Dictionary:
				var event: Dictionary = parser.data
				if not str(event.get("event_id", "")).is_empty(): recovered["event:" + str(event["event_id"])] = true
				if not str(event.get("idempotency_key", "")).is_empty(): recovered["key:" + str(event["idempotency_key"])] = true
		if file.get_length() > 0:
			file.seek(file.get_length() - 1)
			if file.get_8() != 10:
				file.seek_end()
				file.store_8(10)
		_append_ready_paths[path] = true
	file.seek_end()
	for line: Dictionary in lines:
		var event_key: String = "event:" + str(line["event_id"])
		var receipt_key: String = "key:" + str(line["idempotency_key"])
		if recovered.has(event_key) or recovered.has(receipt_key): continue
		file.store_buffer(line["bytes"])
		if not str(line["event_id"]).is_empty(): recovered[event_key] = true
		if not str(line["idempotency_key"]).is_empty(): recovered[receipt_key] = true
	file.flush()
	var write_succeeded: bool = file.get_error() == OK
	file.close()
	return true if write_succeeded else _append_failed(path)

static func _append_failed(path: String) -> bool:
	_append_ready_paths.erase(path)
	return false

static func _idempotency_key_exists(idempotency_key: String) -> bool:
	for event: Dictionary in load_all_events():
		if str(event.get("idempotency_key", "")) == idempotency_key:
			return true
	return false

static func _event_file_path() -> String:
	return ProjectSettings.globalize_path(_storage_dir).path_join("events-%s.jsonl" % _utc_date_string())

static func _meta_file_path() -> String:
	return ProjectSettings.globalize_path(_storage_dir).path_join(META_FILE_NAME)

static func _ensure_installation_id(worker_directory: String = "") -> String:
	var meta_path: String = _meta_file_path() if worker_directory.is_empty() else worker_directory.path_join(META_FILE_NAME)
	if FileAccess.file_exists(meta_path):
		var file: FileAccess = FileAccess.open(meta_path, FileAccess.READ)
		if file != null:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				var stored_install_id: String = str((parsed as Dictionary).get("install_id", ""))
				if not stored_install_id.is_empty():
					return stored_install_id
	var install_id: String = _random_id("install")
	var bytes: PackedByteArray = JSON.stringify({
		"schema_version": SCHEMA_VERSION,
		"install_id": install_id,
		"created_at_utc": _timestamp_utc_iso()
	}, "\t").to_utf8_buffer()
	if worker_directory.is_empty(): PersistenceDisk.run(_write_installation_meta.bind(meta_path, bytes))
	else: _write_installation_meta(meta_path, bytes)
	return install_id

static func _write_installation_meta(path: String, bytes: PackedByteArray) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null: return false
	file.store_buffer(bytes)
	file.close()
	return true

static func _random_id(prefix: String) -> String:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	return "%s_%d_%08x" % [prefix, Time.get_ticks_usec(), rng.randi()]

static func _timestamp_utc_iso() -> String:
	var now: Dictionary = Time.get_datetime_dict_from_system(true)
	return "%04d-%02d-%02dT%02d:%02d:%02dZ" % [
		int(now.get("year", 1970)),
		int(now.get("month", 1)),
		int(now.get("day", 1)),
		int(now.get("hour", 0)),
		int(now.get("minute", 0)),
		int(now.get("second", 0))
	]

static func _utc_date_string() -> String:
	var now: Dictionary = Time.get_datetime_dict_from_system(true)
	return "%04d-%02d-%02d" % [
		int(now.get("year", 1970)),
		int(now.get("month", 1)),
		int(now.get("day", 1))
	]

static func _sanitize_variant(value: Variant) -> Variant:
	match typeof(value):
		TYPE_DICTIONARY:
			var result: Dictionary = {}
			for key_var: Variant in (value as Dictionary).keys():
				result[str(key_var)] = _sanitize_variant((value as Dictionary)[key_var])
			return result
		TYPE_ARRAY:
			var result_array: Array = []
			for item: Variant in value:
				result_array.append(_sanitize_variant(item))
			return result_array
		TYPE_VECTOR2I:
			var vector2i_value: Vector2i = value
			return {"x": vector2i_value.x, "y": vector2i_value.y}
		TYPE_VECTOR2:
			var vector2_value: Vector2 = value
			return {"x": vector2_value.x, "y": vector2_value.y}
		TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_NIL:
			return value
		_:
			return str(value)

static func _remove_dir_contents_recursive(absolute_dir: String) -> void:
	var dir: DirAccess = DirAccess.open(absolute_dir)
	if dir == null:
		return
	dir.list_dir_begin()
	while true:
		var entry: String = dir.get_next()
		if entry.is_empty():
			break
		if entry in [".", ".."]:
			continue
		var child_path: String = absolute_dir.path_join(entry)
		if dir.current_is_dir():
			_remove_dir_contents_recursive(child_path)
			DirAccess.remove_absolute(child_path)
		else:
			DirAccess.remove_absolute(child_path)
	dir.list_dir_end()
