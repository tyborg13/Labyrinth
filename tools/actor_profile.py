"""Read the registered front anchor and HUD height from ActorPresentation."""
import re

_NUMBER = r"[-+]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][-+]?\d+)?"
_PROFILE = re.compile(
    rf'("(?P<type>\w+)":\s*\{{"front": Vector2\()(?P<x>{_NUMBER}),\s*(?P<y>{_NUMBER})'
    rf'(?P<between>\),\s*"rear": Vector2\([^)]+\),\s*"height": Vector2\()(?P<height>{_NUMBER})'
)


def profile_row(source, actor):
    start = source.index("const PROFILES:")
    end = source.index("\n}", start)
    for row in _PROFILE.finditer(source, start, end):
        if row["type"] == actor:
            return row
    raise ValueError(f"Missing ActorPresentation.PROFILES registration for {actor}")


def front_registration(project, actor):
    source = (project / "scripts/actor_presentation.gd").read_text()
    row = profile_row(source, actor)
    return [float(row["x"]), float(row["y"])], float(row["height"])
