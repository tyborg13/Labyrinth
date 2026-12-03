"""Render the four director-authored audition packages with the pilot renderer."""
import argparse
from pathlib import Path

from tools.mus03a import render
from tools.mus03b import compose, tremolo

OUTPUT = Path("/private/tmp/labyrinth_codex/mus03b")
# FFmpeg's native encoder accepts quality above 10. At 15 it preserves the
# quiet high bands at the join closely enough for the decoded seam check.
OGG_QUALITY = "15"
OGG_OPTIONS = ("-c:a", "vorbis", "-strict", "experimental", "-q:a", OGG_QUALITY)


def build_track(slug, entry, out):
    score = compose.compose(slug, entry)
    measurement = {}

    def observe(name, stem):
        if name == "bowed_veil":
            measurement.update(tremolo.measure(stem, score))

    render.build(score, out, observe_stem=observe if entry["biome"] == "lightning" else None, ogg_options=OGG_OPTIONS)
    if measurement:
        render.synth.v01.write_json(out / slug / "veil_modulation.json", measurement)


def main():
    entries = compose.tracks()
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=OUTPUT)
    biomes = tuple(entry["biome"] for entry in entries.values())
    parser.add_argument("--only", nargs="+", choices=biomes, default=biomes)
    args = parser.parse_args()
    out = args.out.resolve()
    if not out.is_relative_to(OUTPUT):
        parser.error(f"Render output must stay under {OUTPUT}")
    for slug, entry in entries.items():
        if entry["biome"] in args.only:
            build_track(slug, entry, out)


if __name__ == "__main__":
    main()
