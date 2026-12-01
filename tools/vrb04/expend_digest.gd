extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Expend = preload("res://scripts/surface_expend_rules.gd")

var _checked: int
var _tagged: Array[String]

func _initialize() -> void:
	var card_ids: Array = Data.cards().keys()
	card_ids.sort()
	var relics: Array = Data.relic_ids()
	# Every grant resolves through the same live catalog, including retired IDs.
	for id: String in card_ids:
		_record("base/" + id, Data.card_def(id))
		_record("legacy/" + id, Data.card_def(id, true))
		_record("progression/" + id, Data.card_def_for_progression(id, {}))
		_record("legacy_progression/" + id, Data.card_def_for_progression(id, {Data.LEGACY_STARTER_CARDS_KEY: true}))
		for relic: String in relics:
			_record("relic/" + relic + "/" + id, Data.card_def_for_progression(id, {"relics": [relic]}))
		for element: Dictionary in Data.upgradeable_elements_for_card(id, {}):
			var options: Array = Data.upgrade_options_for_element(id, element, {})
			for index: int in range(options.size()):
				var variant_id: String = "%s/%s/%d" % [id, element["key"], index]
				_record("preview/" + variant_id, Data.preview_card_with_mod(id, options[index], {}))
				_record("mod/" + variant_id, Data.card_def_with_card_mods(id, {id: [options[index]]}))
	for id: String in Data.card_upgrade_ids():
		_record("upgrade/" + id, Data.upgraded_card_def(id))
	for id: String in Data.item_card_ids():
		_record("item/" + id, Data.card_def(id))
	for equipment: String in Data.equipment_ids():
		for id: String in Data.equipment_cards(equipment):
			_record("equipment/" + equipment + "/" + id, Data.card_def(id))
	_tagged.sort()
	for label: String in _tagged: print("EXPEND TAG ", label)
	print("EXPEND digest checked=%d tagged=%d sha256=%s" % [_checked, _tagged.size(), "\n".join(_tagged).sha256_text()])
	quit(0 if _checked > 0 and not _tagged.is_empty() else 1)

func _record(label: String, card: Dictionary) -> void:
	_checked += 1
	if Expend.definition_uses_expend(card): _tagged.append(label)
