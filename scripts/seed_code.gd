extends RefCounted

const ALPHABET: String = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const LENGTH: int = 7
const MAX_SEED: int = (1 << (5 * LENGTH)) - 1

static func encode(seed_value: int) -> String:
	if seed_value < 0 or seed_value > MAX_SEED: return ""
	var code: String = ""
	for shift: int in range(LENGTH - 1, -1, -1):
		code += ALPHABET[(seed_value >> (shift * 5)) & 31]
	return code

static func from_state(state: Dictionary) -> String:
	var value: Variant = state.get("seed")
	if value is int: return encode(value)
	if value is float and value == floor(value):
		if value < 0 or value > MAX_SEED: return ""
		return encode(int(value))
	return ""

static func _digit(character: String) -> String:
	var ascii: int = character.unicode_at(0)
	if ascii >= 97 and ascii <= 122: character = character.to_upper()
	match character:
		"I", "L": character = "1"
		"O": character = "0"
	return character if ALPHABET.contains(character) else ""

static func accepts_input(text: String) -> bool:
	for character: String in text:
		if _digit(character).is_empty(): return false
	return true

static func clean(text: String) -> String:
	var code: String = ""
	for character: String in text:
		code += _digit(character)
		if code.length() == LENGTH: break
	return code

static func decode(text: String) -> Variant:
	if text.length() != LENGTH: return null
	var code: String = clean(text)
	if code.length() != LENGTH: return null
	var seed_value: int = 0
	for character: String in code:
		seed_value = (seed_value << 5) | ALPHABET.find(character)
	return seed_value
