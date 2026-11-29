extends "res://tests/section_map_probe.gd"

func _initialize() -> void:
	await super._initialize()
	print("FIM02 SECTION MAP PANEL SEMANTICS %s" % ("FAIL" if failed else "PASS"))

func _capture(_filename: String) -> void:
	# Run the existing assertions at their normal layout boundaries headlessly.
	await process_frame
	await process_frame
