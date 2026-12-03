extends Control

signal pointer_selected

const Assets = preload("res://scripts/asset_loader.gd")
const Data = preload("res://scripts/game_data.gd")
const Palette = preload("res://scripts/ui_palette.gd")
const Typography = preload("res://scripts/ui_typography.gd")
const DeckSkin = preload("res://scripts/ui_skin.gd")
const Surface = preload("res://scripts/ui_component_surface.gd")
const SkillSigil = preload("res://scripts/skill_tree_sigil.gd")
const Decks = preload("res://scripts/starter_deck_rules.gd")
const Rule = preload("res://scripts/ui_gilded_rule.gd")
const Strip = preload("res://scripts/ui_card_strip.gd")
const PLATE_SIZE := Vector2(272, 520)
const DIM_SHADER = preload("res://scripts/starter_deck_dim.gdshader")
const DECK_PLATE_LAYOUT := {
	"inset": 20.0, "icon_top": 34.0, "icon_size": 96.0, "pool_size": 156.0,
	"name_top": 148.0, "rule_top": 188.0, "style_top": 207.0,
	"strips_top": 286.0, "strip_height": 30.0, "unlock_top": 476.0,
}

var deck_id: String
var strips: Array[Control]
var _surface := PanelContainer.new()
var _skin := DeckSkin.new()
var _accent: Color
var _content := Control.new()

func configure(deck: Dictionary, unlocked: bool) -> void:
	deck_id = deck["id"]
	name = "StarterDeck_" + deck_id
	size = PLATE_SIZE
	focus_mode = FOCUS_ALL
	mouse_filter = MOUSE_FILTER_STOP
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_accent = Palette.GOLD if deck_id == Decks.DEFAULT else Color.hex(SkillSigil.COLORS[deck_id])
	var layers: Node = self
	if not unlocked:
		var dim := CanvasGroup.new()
		var shader := ShaderMaterial.new()
		shader.shader = DIM_SHADER
		dim.material = shader
		add_child(dim)
		layers = dim
	layers.add_child(_surface)
	_surface.name = "DeckChoicePlate"
	_surface.mouse_filter = MOUSE_FILTER_IGNORE
	_surface.size = PLATE_SIZE
	_surface.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	set_emphasized(false)
	layers.add_child(_content)
	_content.size = PLATE_SIZE
	_content.mouse_filter = MOUSE_FILTER_IGNORE
	_add_icon(deck["icon_path"])
	_label(deck["name"], Typography.ui_font(), Typography.SIZE_SECTION, Palette.GOLD,
		DECK_PLATE_LAYOUT.name_top)
	var rule := Rule.new()
	var inset: float = DECK_PLATE_LAYOUT.inset
	rule.position = Vector2(inset, DECK_PLATE_LAYOUT.rule_top)
	rule.size.x = PLATE_SIZE.x - inset * 2.0
	_content.add_child(rule)
	_label(deck["style"], Typography.text_font(), 16, Palette.TEXT_2, DECK_PLATE_LAYOUT.style_top)
	for id: String in deck["magic_cards"]:
		_add_strip(id)
	if not unlocked:
		_label("Defeat %s to unlock." % deck["dragon_name"], Typography.text_font(), 16,
			Palette.TEXT_2, DECK_PLATE_LAYOUT.unlock_top)
	mouse_entered.connect(pointer_selected.emit)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		grab_focus()
		accept_event()

func set_emphasized(value: bool) -> void:
	_skin.apply_choice_finish(_surface, _accent, value)

func _add_icon(path: String) -> void:
	var icon_size: float = DECK_PLATE_LAYOUT.icon_size
	var pool_size: float = DECK_PLATE_LAYOUT.pool_size
	var top: float = DECK_PLATE_LAYOUT.icon_top
	var pool := _image(Surface.radial_texture(Color(_accent, 0.32)), pool_size)
	pool.position.y = top + (icon_size - pool_size) * 0.5
	var icon := _image(Assets.load_texture(path), icon_size)
	icon.position.y = top

func _image(texture: Texture2D, extent: float) -> TextureRect:
	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = MOUSE_FILTER_IGNORE
	image.size = Vector2.ONE * extent
	image.position.x = (PLATE_SIZE.x - extent) * 0.5
	_content.add_child(image)
	return image

func _label(text: String, font: Font, font_size: int, ink: Color, top: float) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", ink)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	var inset: float = DECK_PLATE_LAYOUT.inset
	label.position = Vector2(inset, top)
	label.size.x = PLATE_SIZE.x - inset * 2.0
	_content.add_child(label)

func _add_strip(id: String) -> void:
	var strip := Strip.new()
	strip.name = "StarterStrip_" + id
	_content.add_child(strip)
	strip.setup(id, str(Data.card_def(id).get("name", id)))
	var inset: float = DECK_PLATE_LAYOUT.inset
	var height: float = DECK_PLATE_LAYOUT.strip_height * Typography.ui_scale(strip)
	strip.position = Vector2(inset, DECK_PLATE_LAYOUT.strips_top + strips.size() * (height + Typography.SPACE_SMALL))
	strip.size = Vector2(PLATE_SIZE.x - inset * 2.0, height)
	strip.mouse_entered.connect(pointer_selected.emit)
	strips.append(strip)
