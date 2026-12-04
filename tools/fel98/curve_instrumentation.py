#!/usr/bin/env python3
"""Instrument a scratch copy of CombatBoardView for the round 1 headless census."""
import argparse
from pathlib import Path


def instrument(source):
    # Ownership was carried on the retained slice, but omitted from the old
    # curve payload. Carry it to the trace without changing the draw decision.
    if "func _enemy_threat_ranged_effect(" in source:
        start = source.index("func _enemy_threat_ranged_effect(")
        end = source.index("\nfunc ", start + 1)
        effect = source[start:end]
        assert effect.count('\t\t"kind": "ranged",') == 1
        effect = effect.replace('\t\t"kind": "ranged",',
                                '\t\t"_fel98_curve_owner": str(threat.get("enemy_key", "")),\n\t\t"kind": "ranged",')
        source = source[:start] + effect + source[end:]

    start = source.index("func _draw_ranged_target_preview_curve(")
    end = source.index("\nfunc ", start + 1)
    painter = source[start:end]
    assert painter.count("draw_polyline(") == 3
    painter = painter.replace("draw_polyline(", "_fel98_curve_polyline(effect, ")
    return source[:start] + painter + source[end:] + CAPTURE


CAPTURE = """
# Task-local command capture. The isolated runner keeps it out of the game source.
const FEL98_CURVE_INSTRUMENTED := true

func _fel98_curve_polyline(effect: Dictionary, points: PackedVector2Array, color: Color, width: float, antialias: bool) -> void:
	var sink: Callable = get_script().get_meta("fel98_curve_sink", Callable())
	if sink.is_valid():
		sink.call(effect, points, color, width, antialias)
	else:
		draw_polyline(points, color, width, antialias)
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, required=True)
    parser.add_argument("--scratch-project", type=Path, required=True)
    args = parser.parse_args()
    target = args.scratch_project / "scripts/combat_board_view.gd"
    if target.resolve() == args.source.resolve():
        parser.error("choose a scratch project distinct from the original source")
    result = instrument(args.source.read_text())
    # A scratch project can reuse tracked sources as symlinks.
    if target.is_symlink():
        target.unlink()
    target.write_text(result)


if __name__ == "__main__":
    main()
