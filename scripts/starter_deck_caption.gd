extends HBoxContainer

const Decks = preload("res://scripts/starter_deck_rules.gd")
const Assets = preload("res://scripts/asset_loader.gd")
const Palette = preload("res://scripts/ui_palette.gd")
const Typography = preload("res://scripts/ui_typography.gd")

func setup(id: String, unlocked_copy: bool = false) -> void:
	var deck: Dictionary = Decks.deck(id)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", Typography.SPACE_SMALL)
	var icon := TextureRect.new()
	icon.name = "DeckIcon"
	icon.texture = Assets.load_texture(deck["icon_path"])
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2.ONE * Typography.SIZE_SECTION
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	var label := Label.new()
	label.name = "DeckName"
	label.text = "%s deck unlocked" % deck["name"] if unlocked_copy else deck["name"]
	Typography.apply_label_role(label, Typography.ROLE_BODY)
	label.add_theme_color_override("font_color", Palette.GOLD)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
