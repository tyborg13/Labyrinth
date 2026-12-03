extends RefCounted

const Progression = preload("res://scripts/progression_store.gd")
const PROFILE := "progression.json"
const RUN := "current_run.save"
const PREFERENCES := "settings.json"
const BACKUP := ".backup"
const MARKER := "carried_to_steam.json"
const JOURNAL := "offline-carry-journal.json"
const ARCHIVE_SUFFIX := ".before-offline-carry-"
const STAGING_PREFIX := ".offline-carry-"
const INSTALL_ORDER := [PREFERENCES, PREFERENCES + BACKUP, RUN, RUN + BACKUP, PROFILE + BACKUP, PROFILE]
const SETTINGS_FILE_COUNT := 2

static func carry(default_dir: String, account_dir: String, steam_id: String) -> void:
	# The hook can be called again with user:// already set to the account.
	if default_dir.simplify_path() == account_dir.simplify_path():
		return
	var profile_path := default_dir.path_join(PROFILE)
	if not FileAccess.file_exists(profile_path) and not FileAccess.file_exists(profile_path + BACKUP):
		return
	var marker_path := default_dir.path_join(MARKER)
	if FileAccess.file_exists(marker_path):
		return
	var journal_path := account_dir.path_join(JOURNAL)
	if FileAccess.file_exists(journal_path):
		var recovery_error := _recover(account_dir, journal_path)
		if not recovery_error.is_empty():
			push_error("Steam offline carry recovery failed: " + recovery_error)
			return
	var default_profile: Variant = _read_profile(profile_path)
	if default_profile == null:
		return
	var account_profile: Variant = _read_profile(account_dir.path_join(PROFILE))
	var keep_default: bool = account_profile == null or _has_more_progress(default_profile, account_profile)
	var candidates: Array[String]
	if keep_default:
		# Keep the selected checkpoint and profile, including their recovery files,
		# together. A losing run backup could otherwise surface through Continue.
		var first := SETTINGS_FILE_COUNT if FileAccess.file_exists(account_dir.path_join(PREFERENCES)) else 0
		candidates.assign(INSTALL_ORDER.slice(first))
	var now := Time.get_datetime_string_from_system(true)
	var error := _install(default_dir, account_dir, candidates, {
		"steam_id": steam_id, "carried_at_utc": now + "Z",
		"kept": "default" if keep_default else "account",
	}, ARCHIVE_SUFFIX + now.replace("-", "").replace(":", ""))
	if not error.is_empty():
		push_error("Steam offline carry failed: " + error)

static func _read_profile(path: String) -> Variant:
	var live: Variant = Progression._read_profile_json(path)
	return live if live != null else Progression._read_profile_json(path + BACKUP)

static func _has_more_progress(default_profile: Dictionary, account_profile: Dictionary) -> bool:
	var default_runs: int = Progression.chronicle_totals(default_profile)["runs"]
	var account_runs: int = Progression.chronicle_totals(account_profile)["runs"]
	if default_runs != account_runs:
		return default_runs > account_runs
	return int(default_profile.get("progression_revision", 0)) > int(account_profile.get("progression_revision", 0))

static func _install(default_dir: String, account_dir: String, candidates: Array[String], marker: Dictionary, suffix: String) -> String:
	var account := DirAccess.open(account_dir)
	if account == null:
		return "open account folder (%s)" % error_string(DirAccess.get_open_error())
	var stage := account_dir.path_join(STAGING_PREFIX + Crypto.new().generate_random_bytes(16).hex_encode())
	var journal := {"archive_suffix": suffix, "candidates": candidates, "digests": {}}
	var failure := _prepare_install(default_dir, account, stage, marker, journal)
	if not failure.is_empty():
		return failure
	failure = _replace_files(account, stage, candidates, journal["digests"], suffix)
	if failure.is_empty():
		var error := DirAccess.rename_absolute(stage.path_join(MARKER), default_dir.path_join(MARKER))
		if error != OK:
			failure = "publish %s (%s)" % [MARKER, error_string(error)]
	if not failure.is_empty():
		var rollback_error := _rollback(account, journal)
		return failure if rollback_error.is_empty() else "%s; rollback incomplete: %s" % [failure, rollback_error]
	var cleanup_error := _remove_stage(stage)
	var journal_error := account.remove(JOURNAL)
	if journal_error != OK:
		return "remove %s (%s)" % [JOURNAL, error_string(journal_error)]
	return cleanup_error

static func _prepare_install(default_dir: String, account: DirAccess, stage: String, marker: Dictionary, journal: Dictionary) -> String:
	# An archive from an earlier carry must never be mistaken for a rename
	# recorded by this journal, including for files the install has yet to reach.
	for name: String in journal["candidates"]:
		if _entry_exists(account, name + str(journal["archive_suffix"])):
			return "archive already exists for " + name
	var error := DirAccess.make_dir_absolute(stage)
	if error != OK:
		return "create staging folder (%s)" % error_string(error)
	var failure := _stage_copies(default_dir, stage, journal["candidates"], journal["digests"])
	if failure.is_empty():
		marker["files"] = journal["digests"].keys()
		error = _write_verified_json(stage.path_join(MARKER), marker)
		if error != OK:
			failure = "stage %s (%s)" % [MARKER, error_string(error)]
	if failure.is_empty():
		var staged_journal := stage.path_join(JOURNAL)
		error = _write_verified_json(staged_journal, journal)
		if error == OK:
			error = ERR_ALREADY_EXISTS if _entry_exists(account, JOURNAL) else account.rename(staged_journal, JOURNAL)
		if error != OK:
			failure = "publish %s (%s)" % [JOURNAL, error_string(error)]
	if not failure.is_empty():
		_remove_stage(stage)
	return failure

static func _stage_copies(default_dir: String, stage: String, candidates: Array[String], digests: Dictionary) -> String:
	for name: String in candidates:
		var source := default_dir.path_join(name)
		if not FileAccess.file_exists(source):
			continue
		var staged := stage.path_join(name)
		var digest := FileAccess.get_sha256(source)
		if digest.is_empty():
			return "read " + name
		var error := DirAccess.copy_absolute(source, staged)
		if error != OK:
			return "copy %s (%s)" % [name, error_string(error)]
		if FileAccess.get_sha256(staged) != digest:
			return "verify copy of " + name
		digests[name] = digest
	return ""

static func _replace_files(account: DirAccess, stage: String, candidates: Array[String], digests: Dictionary, suffix: String) -> String:
	for name: String in candidates:
		if account.dir_exists(name) and not account.is_link(name):
			return "replace %s (%s)" % [name, error_string(ERR_ALREADY_IN_USE)]
		if account.file_exists(name) or account.is_link(name):
			var error := account.rename(name, name + suffix)
			if error != OK:
				return "archive %s (%s)" % [name, error_string(error)]
		if digests.has(name):
			var error := account.rename(stage.path_join(name), name)
			if error != OK:
				return "install %s (%s)" % [name, error_string(error)]
	return ""

static func _recover(account_dir: String, journal_path: String) -> String:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(journal_path)) != OK or not _valid_journal(parser.data):
		return "invalid " + JOURNAL
	var account := DirAccess.open(account_dir)
	if account == null:
		return "open account folder (%s)" % error_string(DirAccess.get_open_error())
	return _rollback(account, parser.data)

static func _valid_journal(journal: Variant) -> bool:
	if not journal is Dictionary:
		return false
	var suffix: Variant = journal.get("archive_suffix")
	var candidates: Variant = journal.get("candidates")
	var digests: Variant = journal.get("digests")
	var stamp := RegEx.create_from_string("^[0-9]{8}T[0-9]{6}$")
	if not suffix is String or not suffix.begins_with(ARCHIVE_SUFFIX) or stamp.search(suffix.trim_prefix(ARCHIVE_SUFFIX)) == null:
		return false
	if not candidates is Array or not digests is Dictionary:
		return false
	var first: int = INSTALL_ORDER.size() - candidates.size()
	if first not in [0, SETTINGS_FILE_COUNT, INSTALL_ORDER.size()] or candidates != INSTALL_ORDER.slice(first):
		return false
	var sha256 := RegEx.create_from_string("^[0-9a-f]{64}$")
	for name: Variant in digests:
		if name not in candidates or not digests[name] is String or sha256.search(digests[name]) == null:
			return false
	return true

static func _rollback(account: DirAccess, journal: Dictionary) -> String:
	var suffix: String = journal["archive_suffix"]
	var candidates: Array = journal["candidates"]
	var digests: Dictionary = journal["digests"]
	for index: int in range(candidates.size() - 1, -1, -1):
		var name: String = candidates[index]
		var archive := name + suffix
		if digests.has(name) and account.file_exists(name) and FileAccess.get_sha256(account.get_current_dir().path_join(name)) == digests[name]:
			var error := account.remove(name)
			if error != OK:
				return "remove carried %s (%s)" % [name, error_string(error)]
		if _entry_exists(account, archive):
			if _entry_exists(account, name):
				return "restore blocked by non-matching " + name
			var error := account.rename(archive, name)
			if error != OK:
				return "restore %s (%s)" % [name, error_string(error)]
	account.include_hidden = true
	for folder: String in account.get_directories():
		if folder.begins_with(STAGING_PREFIX) and not account.is_link(folder):
			var failure := _remove_stage(account.get_current_dir().path_join(folder))
			if not failure.is_empty():
				return failure
	var error := account.remove(JOURNAL)
	return "" if error == OK else "remove %s (%s)" % [JOURNAL, error_string(error)]

static func _entry_exists(directory: DirAccess, name: String) -> bool:
	return directory.file_exists(name) or directory.dir_exists(name) or directory.is_link(name)

static func _remove_stage(path: String) -> String:
	for name: String in DirAccess.get_files_at(path):
		var error := DirAccess.remove_absolute(path.path_join(name))
		if error != OK:
			return "remove staged %s (%s)" % [name, error_string(error)]
	var error := DirAccess.remove_absolute(path)
	return "" if error == OK else "remove staging folder (%s)" % error_string(error)

static func _write_verified_json(path: String, data: Dictionary) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var payload := JSON.stringify(data)
	var written := file.store_string(payload)
	file.flush()
	file.close()
	return OK if written and FileAccess.get_file_as_string(path) == payload else ERR_FILE_CANT_WRITE
