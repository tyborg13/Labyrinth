extends RefCounted
## Saved layout revisions select the descent's rules, including during Continue.
const FOUR_SECTION_REVISION: int = 9
const LEGACY_SECTIONS: int = 6
const FOUR_SECTIONS: int = 4
const REVISION_KEY: String = "section_map_layout_revision"
const DIAL_INDICES: Array[int] = Array([0, 1, 3, 4], TYPE_INT, "", null)
const EVENT_INDICES: Array[int] = Array([0, 1, 2, 2, 3, 3], TYPE_INT, "", null)

static func revision(state: Dictionary) -> int:
	return int(state.get(REVISION_KEY, 0))

static func section_count(layout_revision: int) -> int:
	return FOUR_SECTIONS if layout_revision >= FOUR_SECTION_REVISION else LEGACY_SECTIONS

static func sections_total(state: Dictionary) -> int:
	return section_count(revision(state))

static func dial_index(section_index: int, layout_revision: int) -> int:
	if layout_revision >= FOUR_SECTION_REVISION:
		return DIAL_INDICES[clampi(section_index, 0, DIAL_INDICES.size() - 1)]
	return section_index

static func event_index(section_index: int, layout_revision: int) -> int:
	if layout_revision >= FOUR_SECTION_REVISION and section_index >= 0 and section_index < EVENT_INDICES.size():
		return EVENT_INDICES[section_index]
	return section_index

static func run_seconds(state: Dictionary) -> float:
	return maxf(0.0, float(state.get("run_stats", {}).get("run_seconds", 0.0)))
