extends RefCounted

static func record(label: String, layouts: Array[Dictionary]) -> void:
	var chips: Dictionary = {}
	for layout: Dictionary in layouts:
		var rect: Rect2 = layout["rect"]
		chips[layout["key"]] = [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
	print("GFIX58 RECTS " + JSON.stringify({"label": label, "chips": chips}, "", true, true))
