extends "res://tools/smoke_recording/route_combat.gd"

func click_tile(tile: Vector2i) -> void:
	var hand: Array = route.hand()
	var card: String = str(hand[selected()]) if selected() >= 0 and selected() < hand.size() else ""
	var watched: bool = card in ["dull_bolt", "buffet"] and not route.hits.has(card)
	if watched: route.watch_hit(card, tile)
	await super.click_tile(tile)
	if watched:
		await route.until(func() -> bool: return route.hits.has(card), "Observe the %s hit" % card)
		if route.failed: return
		if not await wait_after_play(): return
		await route.check_return(card, tile)

func play_decision(decision: Dictionary) -> bool:
	var played: bool = await super.play_decision(decision)
	return played and not route.hits.has("buffet")
