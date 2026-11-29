extends RefCounted

const UIDS := "hand_uids"
const NEXT_UID := "next_hand_uid"

## A UID lasts from entry to departure, even when another copy has the same face.
## Legacy snapshots start with fresh UIDs when the hand is first used.
static func uids(deck: Dictionary) -> Array:
	var hand: Array = deck.get("hand", [])
	var ids: Array = deck.get(UIDS, [])
	if ids.size() == hand.size():
		return ids
	# A wholesale replacement without matching metadata has no retained identity.
	if ids.size() > hand.size():
		ids = []
	while ids.size() < hand.size():
		ids.append(_next_uid(deck))
	deck[UIDS] = ids
	return ids

static func append(deck: Dictionary, card_id: String) -> void:
	var ids: Array = uids(deck)
	var hand: Array = deck.get("hand", [])
	hand.append(card_id)
	ids.append(_next_uid(deck))
	deck["hand"] = hand
	deck[UIDS] = ids

static func remove_at(deck: Dictionary, index: int) -> void:
	var ids: Array = uids(deck)
	(deck["hand"] as Array).remove_at(index)
	ids.remove_at(index)

static func replace_at(deck: Dictionary, index: int, card_id: String) -> void:
	var ids: Array = uids(deck)
	deck["hand"][index] = card_id
	ids[index] = _next_uid(deck)

static func replace_all(deck: Dictionary, hand: Array) -> void:
	deck["hand"] = hand
	deck.erase(UIDS)
	uids(deck)

static func _next_uid(deck: Dictionary) -> int:
	var uid: int = int(deck.get(NEXT_UID, 1))
	deck[NEXT_UID] = uid + 1
	return uid
