extends "res://tests/section_map_flow_probe.gd"

func _load(state: Dictionary) -> void:
	# This probe starts at settled maps to exercise the existing routing and
	# input. Use the legacy-save path for its pre-existing fixture states.
	var fixture: Dictionary = state.duplicate(true)
	fixture.erase("map_intro_sections")
	super._load(fixture)
