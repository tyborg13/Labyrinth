extends RefCounted

signal leaderboard_find_result(handle: int, found: int)
signal leaderboard_scores_downloaded(message: String, handle: int, entries: Array)
signal leaderboard_score_uploaded(success: bool, handle: int, result: Dictionary)
signal persona_state_change(steam_id: int, flags: int)

const Boards = preload("res://scripts/steam_leaderboards.gd")
const ACCOUNT := 42
const PERSONA_ID := 10
var uploads: Array[Dictionary]
var reads: Array[Vector3i]
var operations: Array[String]
var names: Dictionary
var fail_next_upload: bool
var hold_upload_callback: bool
var held_own_board: int
var hold_own_callback: bool
var _boards: Dictionary
var _scores: Dictionary

func seed_own_score(board: String, score: int, seconds: int) -> void:
	var id: int = _boards.size() + 1
	_boards[id] = board
	_scores[id] = {"score": score, "details": PackedInt32Array([seconds, 0]), "steam_id": ACCOUNT, "global_rank": 23}

func findOrCreateLeaderboard(board: String, sort: int, display: int) -> void:
	assert(sort == Boards.SORT_DESCENDING and display == Boards.DISPLAY_NUMERIC)
	var id: int = _boards.find_key(board) if board in _boards.values() else _boards.size() + 1
	_boards[id] = board
	leaderboard_find_result.emit.call_deferred(id, 1)

func getLeaderboardName(board: int) -> String:
	return _boards[board]

func uploadLeaderboardScore(score: int, keep_best: bool, details: PackedInt32Array, board: int) -> void:
	assert(keep_best)
	operations.append("upload")
	uploads.append({"board": _boards[board], "score": score, "details": details})
	if not fail_next_upload: _scores[board] = {"score": score, "details": details, "steam_id": ACCOUNT, "global_rank": 23}
	if not hold_upload_callback:
		leaderboard_score_uploaded.emit.call_deferred(not fail_next_upload, board, {})
	fail_next_upload = false

func downloadLeaderboardEntries(first: int, last: int, scope: int, board: int) -> void:
	reads.append(Vector3i(first, last, scope))
	operations.append("read")
	if scope == Boards.AROUND_USER and hold_own_callback:
		held_own_board = board
		return
	var rows: Array[Dictionary]
	if scope != Boards.AROUND_USER:
		rows.append({"score": 1000, "details": PackedInt32Array([60, 0]), "steam_id": PERSONA_ID, "global_rank": 1})
	if scope != Boards.GLOBAL and _scores.has(board): rows.append(_scores[board])
	leaderboard_scores_downloaded.emit.call_deferred(Boards.DOWNLOAD_OK, board, rows)

func deliver_held_own_row() -> void:
	var entries: Array[Dictionary]
	if _scores.has(held_own_board): entries.append(_scores[held_own_board])
	leaderboard_scores_downloaded.emit(Boards.DOWNLOAD_OK, held_own_board, entries)
	held_own_board = 0

func getLeaderboardEntryCount(_board: int) -> int:
	return 23

func requestUserInformation(steam_id: int, _name_only: bool) -> bool:
	return not names.has(steam_id)

func getFriendPersonaName(steam_id: int) -> String:
	return names.get(steam_id, "")

func getPersonaName() -> String:
	return "Profile Reaver"
