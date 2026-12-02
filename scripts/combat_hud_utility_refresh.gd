extends RefCounted

const UiTooltipButton = preload("res://scripts/ui_tooltip_button.gd")

static func reconcile(scene: Control, remaining: int, capacity: int, has_relics: bool) -> void:
	var host: Control = scene._relic_utility_bar
	if capacity <= 0:
		_remove(scene._defiance_badge)
		scene._defiance_badge = null
	elif not is_instance_valid(scene._defiance_badge):
		scene._defiance_badge = scene._build_defiance_badge(remaining, capacity)
		host.add_child(scene._defiance_badge)
	else:
		var badge: Control = scene._defiance_badge
		if int(badge.get_meta("defiance_remaining", -1)) != remaining or int(badge.get_meta("defiance_capacity", -1)) != capacity:
			scene._update_defiance_badge(badge, remaining, capacity)
	if is_instance_valid(scene._defiance_badge): host.move_child(scene._defiance_badge, 0)
	var divider: Control = host.get_node_or_null("DefianceUtilityDivider")
	if capacity > 0 and has_relics:
		if divider == null:
			divider = scene._build_header_utility_divider("DefianceUtilityDivider")
			host.add_child(divider)
		host.move_child(divider, 1)
	else: _remove(divider)
static func _remove(control: Control) -> void:
	if not is_instance_valid(control): return
	if control.get_parent() != null: control.get_parent().remove_child(control)
	control.queue_free()

static func begin_commands(bar: Control) -> void:
	bar.set_meta("command_count", 0)
	for child: Control in bar.get_children(): child.set_meta("command_used", false)

static func command_button(bar: Control, text: String) -> UiTooltipButton:
	var button: UiTooltipButton = bar.get_node_or_null("ActionContext" + text.replace(" ", ""))
	if button == null: button = preload("res://scripts/ui_tooltip_button.gd").new()
	button.set_meta("command_used", true)
	return button

static func bind_command(button: Button, callback: Callable) -> void:
	var previous: Callable = button.get_meta("command_callback", Callable())
	if previous == callback: return
	if previous.is_valid() and button.pressed.is_connected(previous): button.pressed.disconnect(previous)
	button.pressed.connect(callback)
	button.set_meta("command_callback", callback)

static func place_command(bar: Control, button: Button) -> void:
	if button.get_parent() == null: bar.add_child(button)
	bar.move_child(button, int(bar.get_meta("command_count", 0)))
	bar.set_meta("command_count", int(bar.get_meta("command_count", 0)) + 1)

static func finish_commands(bar: Control) -> void:
	for child: Control in bar.get_children():
		if not child.get_meta("command_used", false): _remove(child)
