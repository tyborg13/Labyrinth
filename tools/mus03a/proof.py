"""Write reproducible mus-03a evidence and the owner audition report."""
import argparse
from collections import Counter
import json
from pathlib import Path

from tools.mus03a import check, director, parity, render, rime, sampler, tail_wrap, verify_audio, worldspine
from tools.retro_music import pilot_engine as synth
from verify import check_midi

TRACKS = {"under_the_worldspine": worldspine, "rime_across_the_floor": rime}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=render.ROUND_OUTPUT)
    parser.add_argument("--rebuilds", type=Path, default=render.OUTPUT_ROOT / "approved_rebuilds",
                        help="round 0 approved rebuilds for the unchanged legacy renderer")
    parser.add_argument("--legacy-root", type=Path)
    args = parser.parse_args()
    out = args.out.resolve()
    if not out.is_relative_to(render.OUTPUT_ROOT):
        parser.error(f"Report output must stay under {render.OUTPUT_ROOT}")
    report = [
        "# mus-03a round 1 audition report", "",
        "Rendered the director's full pilot scores and sampler. The note, dynamic and voicing directives "
        "come from director_notes.json.",
        "",
        "I could not listen to the result. The checks below measure written and decoded properties.",
        "", "## 1. Approved renderer rebuilds", "",
    ]
    results = []

    def line(ok, message):
        word = "MEASURED" if ok is None else "PASS" if ok else "FAIL"
        answer = f"{word} {message}"
        print(answer, flush=True)
        report.append(answer)
        if ok is not None:
            results.append(ok)

    report.append("```text")
    for ok, message in parity.compare(args.rebuilds, args.legacy_root):
        line(ok, message)
    report += ["```", "", "## 2. Sampler and family brightness", "", "```text"]
    sampler_score = json.loads((out / "voice_sampler_score.json").read_text())
    line(sampler_score == sampler.compose(), "Sampler score matches current director-data expansion")
    frames = synth.frames_of(sampler_score)
    for extension in ("ogg", "mp3"):
        count, exact = verify_audio.audition_period(out / f"voice_sampler.{extension}", frames)
        line(exact, f"Sampler {extension} | {count} frames | {count / synth.RATE:.6f} s")
    for message in verify_audio.legacy_brightness():
        line(None, message)
    comparison = verify_audio.horn_band()
    bad = [row["pitch"] for row in comparison if not row["within_band"]]
    line(not bad, f"Horn mf power centroids between same-pitch reed and viola | {len(comparison) - len(bad)}/"
                  f"{len(comparison)} notes pass | outside MIDI pitches {bad}")
    synth.v01.write_json(out / "horn_mf_centroids.json", comparison)
    for ok, message in verify_audio.percussion_character():
        line(ok, message)
    for slug in ("voice_sampler", *TRACKS):
        folder = out if slug == "voice_sampler" else out / slug
        info = json.loads((folder / f"{slug}_render.json").read_text())
        centroids = {n: round(row["centroid_hz"], 1) for n, row in info["stem_metrics"].items()}
        line(None, f"{slug} stem centroids Hz | {centroids}")
    report += ["```", ""]
    for slug, source in TRACKS.items():
        folder = out / slug
        score = json.loads((folder / "score.json").read_text())
        midi_path = folder / f"{slug}.mid"
        report += [f"## 3. {score['title']}", "", "```text"]
        line(score == source.compose(), "Expanded score matches current director-data expansion")
        midi = check_midi(midi_path, score)
        line(True, f"MIDI round trip | {midi['notes']} events, {midi['tracks']} sounding tracks, exact score readback")
        for label, ok in check.audit(score, midi_path):
            line(ok, label)
        audit = score["_audit"]
        for field, messages in audit.items():
            if field.endswith("_errors"):
                for message in messages:
                    line(None, message)
        levels = json.loads((folder / f"{slug}_render.json").read_text())
        line(*tail_wrap.measure(score, levels))
        synth.v01.write_json(folder / "bar_audit.json", audit)
        density = director.density(score)
        line(None, f"Director density | {density}")
        for name, row in director.shift_test(score).items():
            line(None, f"Director shift | {name} at 0 {row['zero']:.3f}, best {row['best']:.3f} "
                       f"at {row['best_offset_beats']:+.2f} beats | {'SHIFT FLAG' if row['flag'] else 'aligned'}")
        for suffix in (".flac", ".ogg"):
            for ok, message in verify_audio.measure_loop(folder / (slug + suffix), score):
                line(ok, message)
        count, exact = verify_audio.audition_period(folder / f"{slug}_twice.mp3", 2 * synth.frames_of(score))
        line(exact, f"Twice audition | {count} frames, {count / synth.RATE:.6f} s")
        line(None, f"Active parts per bar | {dict(sorted(Counter(b['part_count'] for b in audit['bars']).items()))} "
                   f"of {len(score['patches'])} planned | details in {folder / 'bar_audit.json'}")
        climax = {b["bar"]: b["part_count"] for b in audit["bars"] if b["section"] == "A''"}
        line(None, f"Active parts in A'' by bar | {climax}")
        report += ["```", "", "### Accepted arrangement exceptions", ""]
        report += [f"- {message}" for message in score["documented_exceptions"].values()]
        report.append("")
    lint = out / "rules_text_lint.log"
    if lint.exists():
        report += ["## Rules text lint", "", "```text", lint.read_text().rstrip(), "```", ""]
    report += ["## Chosen defaults", "",
               "- Analysis uses 8,192-sample chroma windows, 50 ms hops, a ±500 ms shift search and 15-second "
               "report windows. The chroma threshold is 0.70 from mus-02. The shift diagnostic uses an eighth-beat "
               "grid and reports improvements above 0.05.",
               "- Centroids use 4,096-sample Hann windows with 50% overlap. The peak and seam checks use the "
               "approved family convention with the 1.5 sample-step limit. The LUFS tolerance follows meter resolution.",
               "- The tail probe compares actual note placement and echo against a one-bar reference across the join "
               "with a 1e-12 sample tolerance.",
               "", "## Proof for the design owner", "",
               f"Open the sampler and the twice-through MP3s under `{out}`. This is offline audio tooling. "
               "No windowed command or playable fixture applies.", ""]
    report.append(f"Strict checks: {sum(results)} passed, {len(results) - sum(results)} failed.")
    (out / "report.md").write_text("\n".join(report) + "\n")
    print(report[-1], flush=True)
    return 0 if all(results) else 1


if __name__ == "__main__":
    raise SystemExit(main())
