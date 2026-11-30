"""Stage deterministic presentation inputs for paired stills."""
import json
from pathlib import Path
import sys

PARTICLE_SEED = 37


def clock(pack, project):
    pack.mkdir(parents=True, exist_ok=True)
    manifest_path = pack / "pack.json"
    manifest = json.loads(manifest_path.read_text()) if manifest_path.exists() else {}

    def stage(path, source):
        name = path.replace("/", "__")
        (pack / name).write_text(source)
        manifest[name] = "res://" + path

    path = "scripts/presentation_clock.gd"
    source = (project / path).read_text()
    # Reuse the existing movie-time branch while taking stills without a movie.
    source = source.replace(
        'if not Engine.get_write_movie_path().is_empty() else 0', ''
    ).replace(
        'if Engine.get_write_movie_path().is_empty(): return Time.get_ticks_usec()\n\t', ''
    ).replace(
        'if Engine.get_write_movie_path().is_empty(): return Time.get_ticks_msec()\n\t', ''
    )
    stage(path, source)

    path = "scripts/dragon_body_fx/layer.gd"
    source = (project / path).read_text()
    if source.count("rng.randomize()") != 1:
        raise ValueError("dragon particle seed injection point changed")
    stage(path, source.replace("rng.randomize()", f"rng.seed = str(renderer.name).hash() + {PARTICLE_SEED}"))
    manifest_path.write_text(json.dumps(manifest))


if __name__ == "__main__":
    if len(sys.argv) != 4 or sys.argv[1] != "clock":
        raise SystemExit("usage: prepare.py clock PACK PROJECT")
    clock(Path(sys.argv[2]), Path(sys.argv[3]))
