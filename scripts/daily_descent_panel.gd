extends Control

signal back_requested
signal primary_requested(selection: Dictionary)

const Daily = preload("res://scripts/daily_descent.gd")
const Store = preload("res://scripts/progression_store.gd")
const Boards = preload("res://scripts/steam_leaderboards.gd")
const NewDescent = preload("res://scripts/new_descent_panel.gd")
const Palette = preload("res://scripts/ui_palette.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const Section = preload("res://scripts/ui_section_header.gd")
const Rule = preload("res://scripts/ui_gilded_rule.gd")
const Socket = preload("res://scripts/ui_socket.gd")
const QuietLink = preload("res://scripts/ui_quiet_link.gd")
const UiSkin = preload("res://scripts/ui_skin.gd")
const InputRouter = preload("res://scripts/input_router.gd")
const Assets = preload("res://scripts/asset_loader.gd")
const Decks = preload("res://scripts/starter_deck_rules.gd")
const Skills = preload("res://scripts/skill_tree_library.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const PANEL_SIZE := Vector2(1360, 780)
const LIST_RECT := Rect2(728, 268, 568, 364)
const ROW_HEIGHT := 30
const TOP_COUNT := 10
const SECONDS_PER_MINUTE := 60
const MONTHS := ["January", "February", "March", "April", "May", "June",
	"July", "August", "September", "October", "November", "December"]
const PENDING_PERSONA_TEXT := ""

var _dialog: Control
var _title: Label
var _glow: Control
var _subline: RichTextLabel
var _recipe_view: Control
var _rows: Control
var _note: Label
var _back: Button
var _primary: Button
var _global: Button
var _friends: Button
var _profile: Dictionary
var _saved_date: String
var _account: String
var _timestamp: int
var _board_epoch: int
var _own_deadline: Timer
var _waiting_for_own: bool
var _focus_primary_on_read: bool
var _board_entry: Dictionary
var _date: String
var _online: bool
var _leaderboards: Node
var _friends_selected: bool
var _request: int
var _board: Dictionary
var _global_own: Dictionary
var _global_count: int
var _resume: bool
var _skin := UiSkin.new()

func configure(profile: Dictionary, saved_date: String, leaderboards: Node) -> void:
	_profile = profile
	_saved_date = saved_date
	_leaderboards = leaderboards

func _ready() -> void:
	name = "DailyDescentPanel"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	_build()
	resized.connect(_layout)
	_layout()
	_connect_leaderboards()
	_own_deadline = Timer.new()
	_own_deadline.one_shot = true
	_own_deadline.ignore_time_scale = true
	add_child(_own_deadline)
	_own_deadline.timeout.connect(_finish_own_check)
	if not refresh(): return
	var clock := Timer.new()
	clock.wait_time = SECONDS_PER_MINUTE
	add_child(clock)
	clock.timeout.connect(refresh)
	clock.start()
	focus_primary()

func set_leaderboards(leaderboards: Node) -> void:
	if leaderboards == _leaderboards: return
	_leaderboards = leaderboards
	_connect_leaderboards()

func _connect_leaderboards() -> void:
	if _leaderboards == null: return
	_leaderboards.persona_changed.connect(_on_persona_changed)
	_leaderboards.upload_finished.connect(_on_upload_finished)

func _build() -> void:
	var scrim := ColorRect.new()
	scrim.color = Color(0, 0, 0, 0.58)
	add_child(scrim)
	scrim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_dialog = NewDescent.DialogMaterial.new()
	_dialog.name = "DailyDialog"
	_dialog.size = PANEL_SIZE
	add_child(_dialog)
	var eyebrow := _label(_dialog, "DAILY DESCENT", Typography.ui_font(), 15, Palette.UMBRA, Rect2(0, 46, 1360, 22))
	Typography.apply_spaced_eyebrow(eyebrow, 15, 5, Palette.UMBRA)
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_glow = Control.new()
	_attach(_dialog, _glow, Rect2())
	var title_rect := Rect2(0, 78, 1360, 76)
	for radius: int in range(1, 27):
		var layer := _label(_glow, "", Typography.display_font(), 64, Color.TRANSPARENT, title_rect, HORIZONTAL_ALIGNMENT_CENTER)
		layer.add_theme_color_override("font_outline_color", Color(Palette.UMBRA, 1.0 - pow(1.0 - 0.22, 1.0 / 26.0)))
		layer.add_theme_constant_override("outline_size", radius)
	_title = _label(_dialog, "", Typography.display_font(), 64, Palette.GOLD_BRIGHT, title_rect, HORIZONTAL_ALIGNMENT_CENTER)
	_title.add_theme_color_override("font_shadow_color", NewDescent.DialogMaterial.TITLE_SHADOW)
	_title.add_theme_constant_override("shadow_offset_y", 3)
	_title.add_theme_constant_override("shadow_offset_x", 0)
	_subline = RichTextLabel.new()
	_subline.bbcode_enabled = true
	_subline.scroll_active = false
	_subline.add_theme_font_override("normal_font", Typography.text_font())
	_subline.add_theme_font_override("bold_font", Typography.ui_font())
	_subline.add_theme_font_size_override("normal_font_size", 20)
	_subline.add_theme_font_size_override("bold_font_size", 20)
	_subline.add_theme_color_override("default_color", Palette.TEXT_2)
	_attach(_dialog, _subline, Rect2(0, 158, 1360, 30))
	var rule := Rule.new()
	rule.span_ratio = 1.0
	_attach(_dialog, rule, Rect2(130, 203, 1100, 14))
	_header("TODAY'S RULES", Rect2(64, 236, 600, 24))
	_header("DECK", Rect2(64, 424, 600, 24))
	_header("SKILLS", Rect2(64, 540, 600, 24))
	_header("LEADERBOARD", Rect2(728, 236, 330, 24))
	_recipe_view = Control.new()
	_attach(_dialog, _recipe_view, Rect2())
	_rows = Control.new()
	_attach(_dialog, _rows, LIST_RECT)
	_build_tabs()
	_note = _label(_dialog, "", Typography.text_font(), 17, Palette.TEXT_3, Rect2(64, 640, 1232, 30), HORIZONTAL_ALIGNMENT_CENTER)
	_back = _button("DailyBack", "Back", Rect2(499, 680, 122, 56), UiSkin.VARIANT_STANDARD)
	_primary = _button("DailyPrimary", "Begin Descent", Rect2(639, 680, 222, 56), UiSkin.VARIANT_SELECTED)
	_back.pressed.connect(cancel)
	_primary.pressed.connect(_activate_primary)
	var repeat = preload("res://scripts/controller_axis_repeat.gd")
	repeat.mark_region([_global, _friends], &"daily_tabs")
	repeat.mark_region([_back, _primary], &"daily_footer")

func _build_tabs() -> void:
	var links := HBoxContainer.new()
	links.alignment = BoxContainer.ALIGNMENT_END
	links.add_theme_constant_override("separation", 28)
	_attach(_dialog, links, Rect2(1058, 224, 238, 44))
	_global = QuietLink.new()
	_friends = QuietLink.new()
	_global.name = "Global"
	_friends.name = "Friends"
	for tab: Button in [_global, _friends]:
		tab.text = str(tab.name)
		tab.owner_manages_selection = true
		links.add_child(tab)
		for changed: Signal in [tab.focus_entered, tab.focus_exited, tab.mouse_entered, tab.mouse_exited]:
			changed.connect(_refresh_tabs)
	_global.pressed.connect(select_tab.bind(false))
	_friends.pressed.connect(select_tab.bind(true))

func _layout() -> void:
	if _dialog == null: return
	# Keep the authored coordinate space intact on viewports smaller than the dialog.
	var fit: float = minf(1.0, minf(size.x / PANEL_SIZE.x, size.y / PANEL_SIZE.y))
	_dialog.scale = Vector2.ONE * fit
	_dialog.position = (size - PANEL_SIZE * fit) * 0.5

func refresh(sample: Dictionary = {}) -> bool:
	var clock: Dictionary = Daily.sample() if sample.is_empty() else sample
	_timestamp = int(clock["timestamp"])
	var date: String = clock["date"]
	var online: bool = clock["can_score"]
	var account: String = clock["account"]
	if date != _date or online != _online or account != _account:
		var day: Dictionary = Daily.recipe(date)
		if day.is_empty():
			hide()
			back_requested.emit.call_deferred()
			return false
		_date = date
		_online = online
		_account = account
		_board_epoch += 1
		_focus_primary_on_read = false
		_board_entry = {}
		_global_own = {}
		_global_count = 0
		_waiting_for_own = _online
		_own_deadline.stop()
		if _waiting_for_own: _own_deadline.start(float(Boards.CALLBACK_TIMEOUT_MSEC) / 1000.0)
		_build_recipe(day)
		_resume = _saved_date == date
		_title.text = _date_title(_timestamp)
		for layer: Label in _glow.get_children(): layer.text = _title.text
		_update_focus()
		if _waiting_for_own and _friends_selected: _request_board(false, -1)
		_read_board()
	_refresh_attempt(_timestamp)
	return true

func _attempt() -> Dictionary:
	if not _board_entry.is_empty(): return _board_entry
	return _profile.get(Daily.ATTEMPTS_KEY, {}).get(_date, {})

func _build_recipe(day: Dictionary) -> void:
	_clear(_recipe_view)
	var state: Dictionary = Daily.run_fields(day, false)
	var twists: Array = state[Daily.TWISTS_KEY]
	for index: int in range(twists.size()):
		var y: int = 268 + index * 44
		_label(_recipe_view, str(index + 1), Typography.ui_font(), 15, Palette.TEXT_3, Rect2(64, y, 28, 44), HORIZONTAL_ALIGNMENT_RIGHT)
		var body := _label(_recipe_view, Daily.twist_text(twists[index]), Typography.text_font(), 21, Palette.TEXT, Rect2(108, y, 556, 44))
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_fill(_recipe_view, Rect2(64, y + 43, 600, 1), Color(Palette.GOLD_DIM, 0.18))
	var deck: Dictionary = Decks.deck(day["deck"])
	var icon := TextureRect.new()
	icon.texture = Assets.load_texture_source_first(str(deck["icon_path"]))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_attach(_recipe_view, icon, Rect2(64, 456, 64, 64))
	_label(_recipe_view, deck["name"], Typography.ui_font(), 28, Palette.GOLD_BRIGHT, Rect2(144, 456, 520, 36))
	_label(_recipe_view, deck["style"], Typography.text_font(), 18, Palette.TEXT_2, Rect2(144, 492, 520, 24))
	var ranks: Dictionary = Daily.loadout_ranks(state)
	var slots := {"dial": 268, "twist": 472}
	for id: String in ranks:
		var x: int = 64 if id == "reavers_edge" else int(slots[Skills.definition(id)["kind"]])
		var socket := Socket.new()
		socket.interactive = false
		socket.socket_size = 52
		socket.setup(Icons.icon_texture(Skills.icon_key(id)))
		_attach(_recipe_view, socket, Rect2(x, 572, 52, 52))
		_label(_recipe_view, Skills.display_name(id), Typography.ui_font(), 18, Palette.TEXT, Rect2(x + 62, 576, 134, 24))
		_label(_recipe_view, "Rank %d" % ranks[id], Typography.text_font(), 16, Palette.TEXT_3, Rect2(x + 62, 600, 134, 20))

func _refresh_attempt(timestamp: int) -> void:
	var entry: Dictionary = _attempt()
	var ended: bool = entry.get("status") == "ended"
	var copy: String = ""
	var time: String = _emphasis(time_left(timestamp))
	if ended:
		copy = "Your score %s" % _emphasis(str(entry["score"]))
		if int(_global_own.get("rank", 0)) > 0 and _global_count > 0:
			copy += " · Rank %s of %s" % [_emphasis(str(_global_own["rank"])), _emphasis(str(_global_count))]
		copy += " · Next descent in %s" % time
	elif not _online:
		copy = "Steam is offline, so today is practice only"
	elif entry.get("status") == "started":
		copy = "Your scored attempt is in progress · Next descent in %s" % time
	else:
		copy = "One scored attempt today · Next descent in %s" % time
	_subline.text = "[center]%s[/center]" % copy
	_note.text = "Today's score is in. Further descents today are practice." if ended else "Everyone plays this descent with the same deck and skills today."
	if _resume:
		_primary.text = "Continue"
	elif ended or not _online or entry.get("status") == "started":
		_primary.text = "Practice"
	else:
		_primary.text = "Begin Descent"
	_primary.disabled = _waiting_for_own and _primary.text == "Begin Descent"

static func _emphasis(value: String) -> String:
	return "[color=#%s][b]%s[/b][/color]" % [Palette.GOLD_BRIGHT.to_html(false), value]

static func _date_title(timestamp: int) -> String:
	var date := Time.get_datetime_dict_from_unix_time(timestamp)
	return "%d %s" % [date["day"], MONTHS[int(date["month"]) - 1]]

static func time_left(timestamp: int) -> String:
	var remaining: int = Daily.DAY_SECONDS - posmod(timestamp, Daily.DAY_SECONDS)
	if remaining >= 3600: return "%d h" % floori(remaining / 3600.0)
	return "%d min" % maxi(1, ceili(remaining / 60.0))

func select_tab(friends: bool) -> void:
	if not _online or friends == _friends_selected: return
	_friends_selected = friends
	_read_board()

func _refresh_tabs() -> void:
	for tab: Button in [_global, _friends]:
		var active: bool = (tab == _friends) == _friends_selected
		tab.set_meta("umbra_selected", active or tab.has_focus() or tab.is_hovered())
		tab.refresh()

func _read_board() -> void:
	_request += 1
	_refresh_tabs()
	_board = {"status": "loading" if _online else "offline"}
	_draw_board()
	if _online: _request_board(_friends_selected, _request)

func _request_board(friends: bool, request: int) -> void:
	var own_callback: Callable = Callable() if friends else _accept_own.bind(_board_epoch)
	if _leaderboards != null:
		_leaderboards.read_board(_date, friends, _accept_board.bind(request, friends, _board_epoch), own_callback)
	else:
		if own_callback.is_valid(): own_callback.call({}, 0)
		_accept_board({"status": "failed"}, request, friends, _board_epoch)

func _accept_own(own: Dictionary, count: int, epoch: int) -> void:
	if not is_inside_tree() or epoch != _board_epoch: return
	_apply_own_result(own, count)
	_finish_own_check()

func _accept_board(board: Dictionary, request: int, friends: bool, epoch: int) -> void:
	if not is_inside_tree() or epoch != _board_epoch: return
	var own: Dictionary = board.get("own", {})
	if board["status"] == "ready" and (not friends or not own.is_empty()):
		_apply_own_result(own, int(board.get("count", 0)))
	if request == _request: _board = board
	_refresh_attempt(_timestamp)
	_draw_board()

func _apply_own_result(own: Dictionary, count: int) -> void:
	_global_own = own
	_global_count = count
	if own.is_empty() or _attempt().get("status") == "ended": return
	var board_name: String = Daily.board_name(_date)
	_board_entry = {"status": "ended", "score": int(own["score"])}
	if Daily.record_board_result(_profile, _date, board_name, own):
		_persist_own_result(get_tree(), _leaderboards, _account, _date, board_name, own)

static func _persist_own_result(tree: SceneTree, boards: Node, account: String, date: String, board_name: String, row: Dictionary) -> void:
	if not await Store.save_daily_board_result_in_tree(tree, date, board_name, row): return
	var steam := Daily.steam_service()
	if is_instance_valid(boards) and steam != null and str(steam.steam_id()) == account:
		boards.skip_queued_upload(date)

func _finish_own_check() -> void:
	_own_deadline.stop()
	_waiting_for_own = false
	_refresh_attempt(_timestamp)
	if _focus_primary_on_read:
		_focus_primary_on_read = false
		focus_primary()

func _on_upload_finished(date: String) -> void:
	if date == _date: _read_board()

func _on_persona_changed(id: int, persona: String) -> void:
	for row: Dictionary in _board.get("rows", []) + [_board.get("own", {})]:
		if row.get("steam_id") == id: row["name"] = persona
	for row: Control in _rows.get_children():
		if row.get_meta("steam_id", 0) == id:
			(row.get_node("Persona") as Label).text = persona

func _draw_board() -> void:
	_clear(_rows)
	var rows: Array = _board.get("rows", [])
	var own: Dictionary = _board.get("own", {})
	var has_score: bool = _attempt().get("status") == "ended"
	var message: String = ""
	match _board["status"]:
		"offline": message = "Scores appear when Steam is online."
		"loading": message = "Reading today's scores…"
		"failed": message = "Scores couldn't be read."
		"ready":
			if rows.is_empty() and (own.is_empty() or not has_score):
				message = "No friends have a score today." if _friends_selected else "No scores yet today."
	if not message.is_empty():
		_label(_rows, message, Typography.text_font(), 19, Palette.TEXT_3, Rect2(0, 0, LIST_RECT.size.x, 322), HORIZONTAL_ALIGNMENT_CENTER)
		return
	var self_shown: bool = false
	for index: int in range(mini(TOP_COUNT, rows.size())):
		var entry: Dictionary = rows[index]
		var highlight: bool = bool(entry.get("self", false))
		if highlight and not has_score: continue
		_board_row(entry, _rows.get_child_count() * ROW_HEIGHT, highlight)
		self_shown = self_shown or highlight
	if has_score and not own.is_empty() and not self_shown:
		var gap := _label(_rows, "· · ·", Typography.ui_font(), 18, Palette.TEXT_3, Rect2(48, 300, 60, 22))
		Typography.apply_spaced_eyebrow(gap, 18, 3, Palette.TEXT_3)
		_board_row(own, 322, true)

func _board_row(entry: Dictionary, y: int, highlight: bool) -> void:
	var row := Control.new()
	row.set_meta("steam_id", int(entry.get("steam_id", 0)))
	_attach(_rows, row, Rect2(0, y, 568, ROW_HEIGHT))
	if highlight:
		_fill(row, Rect2(0, 0, 568, ROW_HEIGHT), Palette.GOLD)
		_fill(row, Rect2(1, 1, 566, ROW_HEIGHT - 2), Palette.INK_3)
	var rank: int = entry["rank"]
	_label(row, str(rank), Typography.ui_font(), 18, Palette.GOLD if rank <= 3 else Palette.TEXT_3, Rect2(0, 0, 34, ROW_HEIGHT), HORIZONTAL_ALIGNMENT_RIGHT)
	var persona: String = entry.get("name", "")
	var handle := _label(row, persona if not persona.is_empty() else PENDING_PERSONA_TEXT, Typography.text_font(), 18,
		Palette.GOLD_BRIGHT if highlight else Palette.TEXT, Rect2(48, 0, 356, ROW_HEIGHT))
	handle.name = "Persona"
	handle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	handle.size.x = 356
	_label(row, "%d min" % maxi(1, floori(float(entry["seconds"]) / 60.0)), Typography.text_font(), 16,
		Palette.TEXT_3, Rect2(404, 0, 80, ROW_HEIGHT), HORIZONTAL_ALIGNMENT_RIGHT)
	_label(row, str(entry["score"]), Typography.ui_font(), 18, Palette.GOLD_BRIGHT, Rect2(484, 0, 72, ROW_HEIGHT), HORIZONTAL_ALIGNMENT_RIGHT)

func _update_focus() -> void:
	_global.visible = _online
	_friends.visible = _online
	var order: Array[Button]
	order.append(_back)
	order.append(_primary)
	if _online:
		order.push_front(_friends)
		order.push_front(_global)
	for index: int in range(order.size()):
		var button: Button = order[index]
		button.focus_next = button.get_path_to(order[(index + 1) % order.size()])
		button.focus_previous = button.get_path_to(order[posmod(index - 1, order.size())])
	for pair: Array in [[_back, _primary], [_global, _friends]]:
		pair[0].focus_neighbor_left = pair[0].get_path_to(pair[0])
		pair[0].focus_neighbor_right = pair[0].get_path_to(pair[1])
		pair[1].focus_neighbor_left = pair[1].get_path_to(pair[0])
		pair[1].focus_neighbor_right = pair[1].get_path_to(pair[1])
	for pair: Array in [[_back, _global], [_primary, _friends]]:
		pair[0].focus_neighbor_top = pair[0].get_path_to(pair[1] if _online else pair[0])
		pair[0].focus_neighbor_bottom = pair[0].get_path_to(pair[0])
		pair[1].focus_neighbor_top = pair[1].get_path_to(pair[1])
		pair[1].focus_neighbor_bottom = pair[1].get_path_to(pair[0])
	var focused := get_viewport().gui_get_focus_owner()
	if focused == null or not is_ancestor_of(focused): focus_primary()

func focus_primary() -> void:
	_primary.grab_focus()

func handle_input(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed(InputRouter.ACTION_CANCEL):
		cancel()
		return true
	if event.is_action_pressed(InputRouter.ACTION_ACCEPT):
		var focused := get_viewport().gui_get_focus_owner() as Button
		if focused != null and is_ancestor_of(focused) and not focused.disabled:
			focused.pressed.emit()
		return true
	return false

func _activate_primary() -> void:
	var clock: Dictionary = Daily.sample()
	var previous_date: String = _date
	var previous_action: String = _primary.text
	if not refresh(clock): return
	if previous_date != _date or previous_action != _primary.text or _primary.disabled:
		_focus_primary_on_read = _primary.disabled
		focus_primary()
		return
	clock["resume"] = _resume
	clock["practice"] = _primary.text == "Practice"
	feedback()
	primary_requested.emit(clock)

func cancel() -> void:
	feedback()
	back_requested.emit()

func feedback() -> void:
	var cursor := get_node_or_null("/root/CursorFeedback")
	if cursor != null: cursor.call("play_action_confirmation")

func _button(id: String, copy: String, rect: Rect2, variant: String) -> Button:
	var button := Button.new()
	button.name = id
	button.text = copy
	button.add_theme_font_override("font", Typography.ui_font())
	button.add_theme_font_size_override("font_size", 22)
	_skin.apply_button_stylebox_overrides(button, variant)
	_skin.apply_button_text_overrides(button, Palette.TEXT)
	_dialog.add_child(button)
	button.position = rect.position
	button.size = rect.size
	return button

func _header(copy: String, rect: Rect2) -> void:
	var header := Section.new()
	header.setup(copy)
	_attach(_dialog, header, rect)

func _fill(parent: Control, rect: Rect2, color: Color) -> void:
	var fill := ColorRect.new()
	fill.color = color
	_attach(parent, fill, rect)

func _label(parent: Control, copy: String, font: Font, px: int, color: Color, rect: Rect2,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = copy
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_attach(parent, label, rect)
	return label

func _attach(parent: Control, child: Control, rect: Rect2) -> void:
	if not child is Button: child.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(child)
	child.position = rect.position
	child.size = rect.size

func _clear(parent: Control) -> void:
	for child: Node in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
