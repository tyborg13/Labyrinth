extends RefCounted
## Scene-local acquisition order. Loading a run starts with an empty queue.

const Data = preload("res://scripts/game_data.gd")
const Run = preload("res://scripts/run_engine.gd")
const PromptPanel = preload("res://scripts/equip_prompt_panel.gd")

var _pending: Array[Dictionary]
var _held_inputs: Dictionary = {}

func clear() -> void:
	_pending.clear()

func has_pending() -> bool:
	return not _pending.is_empty()

func record_fight(before: Dictionary, after: Dictionary) -> void:
	var awarded: Array = after.get("pending_reward", {}).get(Run.AWARDED_EQUIPMENT_KEY, [])
	if awarded.is_empty():
		awarded = after.get("guardian_reward", {}).get(Run.AWARDED_EQUIPMENT_KEY, [])
	record(before, after, "fight", "", awarded)

func record(before: Dictionary, after: Dictionary, source: String, only_id: String = "", umbra_awards: Array = []) -> void:
	var owned: Array = before.get("collected_equipment", [])
	var previous_pack: Array = before.get("equipment_inventory", [])
	var previous_loadout: Array = (before.get("equipped_equipment", {}) as Dictionary).values()
	for id: String in after.get("equipment_inventory", []):
		if not only_id.is_empty() and id != only_id:
			continue
		if owned.has(id) or previous_pack.has(id) or previous_loadout.has(id) or Data.equipment_slot(id).is_empty():
			continue
		if _pending.any(func(entry: Dictionary) -> bool: return entry["equipment_id"] == id):
			continue
		_pending.append({"equipment_id": id, "source": "umbra_reward" if umbra_awards.has(id) else source})

func peek(state: Dictionary) -> Dictionary:
	while not _pending.is_empty():
		var entry: Dictionary = _pending.front()
		var id: String = entry["equipment_id"]
		var slot: String = Data.equipment_slot(id)
		var equipped: String = str(state.get("equipped_equipment", {}).get(slot, ""))
		if (state.get("equipment_inventory", []) as Array).has(id) and not equipped.is_empty():
			return {"equipment_id": id, "source": entry["source"], "slot": slot, "replaced_equipment_id": equipped}
		_pending.pop_front()
	return {}

func pop() -> void:
	_pending.pop_front()

func try_open(host: Node, steady_backdrop: bool = false, previous_focus: WeakRef = null,
		dim_source: String = "", retained_backdrop: ColorRect = null) -> bool:
	if host._leaving_tree or (dim_source.is_empty() and host._equip_prompt_dim != null and host._equip_prompt_dim.active()):
		return false
	var comparison: Dictionary = peek(host._run_state)
	if comparison.is_empty():
		host._queue_section_map_presentation()
		return false
	var mode: String = str(host._run_state.get("mode", ""))
	if mode in ["combat", "reward", "event", "treasure", Run.MODE_ESCAPE]:
		return false
	var shop: Control = host._scavenger_shop_view
	var shop_open: bool = host._visible_control(shop)
	var over_shop: bool = shop_open and comparison["source"] == "scavenger"
	if not host._run_engine.can_change_equipment(host._run_state) or (not over_shop and mode != "room"):
		clear()
		return false
	if host._animation_lock or host._treasure_presentation_busy() or host._loadout_acquisition_in_progress or host._ember_count_override >= 0:
		return false
	if host._controller_modal_visible() or host._visible_control(host._dialogue_overlay) or host._visible_control(host._post_combat_victory_overlay):
		return false
	if host._visible_control(host._run_end_recap) or is_instance_valid(host._section_transition) or host._guided_tutorial_requires_continue():
		return false
	# If the player Leaves during the effect, the purchase keeps its place in
	# the queue and uses the same room presentation gate as a fight pickup.
	if over_shop:
		if _purchase_effect(shop, comparison) != null:
			return false
	elif shop_open:
		return false
	if not steady_backdrop:
		var focus: Control = host.get_viewport().gui_get_focus_owner()
		previous_focus = weakref(focus) if focus != null else null
	var backdrop: ColorRect = retained_backdrop if dim_source.is_empty() else host._equip_prompt_dim.take_backdrop()
	_show(host, comparison, steady_backdrop, previous_focus, backdrop, dim_source)
	return true

func _purchase_effect(shop: Control, comparison: Dictionary) -> Node:
	if shop == null or not shop.visible or comparison.get("source") != "scavenger":
		return null
	return shop.find_child("MerchantAcquisition_" + str(comparison["equipment_id"]), true, false)

func _show(host: Node, comparison: Dictionary, steady_backdrop: bool, previous_focus: WeakRef,
		source_backdrop: ColorRect, dim_source: String) -> void:
	if host._card_focus_tooltip_stack != null:
		host._card_focus_tooltip_stack.hide_stack(true)
	var prompt := PromptPanel.new()
	host._equip_prompt = prompt
	prompt.name = "EquipPrompt"
	var character_scrim: ColorRect = host._upgrade_scrim
	prompt.color = character_scrim.color
	prompt.mouse_filter = Control.MOUSE_FILTER_STOP
	prompt.z_as_relative = false
	prompt.z_index = character_scrim.z_index
	character_scrim.get_parent().add_child(prompt)
	if comparison["source"] != "scavenger":
		prompt.set_meta("gear_reward", true)
		prompt.visibility_changed.connect(host._sync_reward_board_hud)
		host._sync_reward_board_hud()
	prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prompt.build(host._run_state, comparison, host._equipment_slot_label(comparison["slot"]),
		host._equipment_rarity_label, host._build_loadout_new_tag(), host._card_def, host._scaled_card_slot,
		host._card_focus_tooltip_stack, host._reduced_motion_enabled())
	prompt.chosen.connect(_on_choice.bind(host, comparison, previous_focus))
	prompt.set_meta("dim_source", dim_source)
	if not steady_backdrop:
		_held_inputs = {}
	prompt.held_inputs = _held_inputs
	prompt.begin_open(steady_backdrop, source_backdrop)
	_refresh_guide(host)

func _on_choice(choice: String, host: Node, comparison: Dictionary, previous_focus: WeakRef) -> void:
	if choice == "equip":
		if not host._commit_equipment_swap(comparison["equipment_id"], comparison["slot"], "prompt"):
			choice = "keep"
		elif host._visible_control(host._scavenger_shop_view):
			host._refresh_choice_result_ui()
		else:
			host._refresh_ui()
	host._analytics_log_equip_prompt(choice, comparison)
	pop()
	var chained: bool = not peek(host._run_state).is_empty()
	var prompt: Control = host._equip_prompt
	if host._card_focus_tooltip_stack != null:
		host._card_focus_tooltip_stack.hide_stack(true)
	prompt.closed.connect(_finish_close.bind(host, previous_focus, chained, prompt.get_instance_id()), CONNECT_ONE_SHOT)
	prompt.begin_close(chained)

func _finish_close(host: Node, previous_focus: WeakRef, chained: bool, closing_id: int) -> void:
	if not is_instance_valid(host) or not is_instance_valid(host._equip_prompt) \
		or host._equip_prompt.get_instance_id() != closing_id:
		return
	if chained:
		# A second purchase may still be flying. Keep the scrim through its
		# existing acquisition gate, then exchange scrims before the next draw.
		var effect: Node = _purchase_effect(host._scavenger_shop_view, peek(host._run_state))
		if effect != null:
			effect.tree_exited.connect(_finish_close.bind(host, previous_focus, chained, closing_id), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
			return
	var backdrop: ColorRect = host._equip_prompt.take_backdrop() if chained else null
	dismiss(host)
	# The old and new scrims exchange ownership before the next draw.
	if chained and try_open(host, true, previous_focus, "", backdrop):
		return
	PromptPanel.release_backdrop(backdrop)
	var focus: Control = previous_focus.get_ref() as Control if previous_focus != null else null
	if focus != null and focus.is_visible_in_tree() and focus.focus_mode == Control.FOCUS_ALL:
		focus.grab_focus()
	else:
		host._schedule_controller_modal_refresh()
	if not has_pending():
		host._queue_section_map_presentation()

func dismiss(host: Node) -> void:
	var prompt: Control = host._equip_prompt
	if not is_instance_valid(prompt):
		return
	if host._card_focus_tooltip_stack != null:
		host._card_focus_tooltip_stack.hide_stack(true)
	prompt.set_process(false)
	PromptPanel.release_backdrop(prompt.take_backdrop())
	prompt.hide()
	prompt.queue_free()
	host._equip_prompt = null
	_refresh_guide(host)

# The guided lesson card hides while the prompt is open and returns when it closes.
func _refresh_guide(host: Node) -> void:
	if host.has_method("_refresh_contextual_combat_tutorial"):
		host.call("_refresh_contextual_combat_tutorial")
