"""Audit the four decoded audition packages and write the design-owner report."""
import argparse
from collections import Counter
from functools import partial
import json
from pathlib import Path
import subprocess
import sys

from tools.mus03a import arrangement as a, check, parity, tail_wrap, verify_audio
from tools.mus03b import audio_checks, audit, build, compose, midi_checks, ogg_diagnostics, pilot_parity
from tools.retro_music import pilot_engine as synth


class Report:
    def __init__(self):
        self.lines = ["# mus-03b round 1 audition report", "",
                      "Rendered four director-authored biome loops with mus-03a synthesis and higher-quality Vorbis. "
                      "The kit and cello use the approved family voices. The MIDI, JSON, FLAC, Ogg and "
                      "twice-through MP3 are grouped by track.", "",
                      "I could not listen to these renders. The seam results describe numerical checks. "
                      "Audibility needs listening inspection.", ""]
        self.results = []
        self.accepted = 0

    def section(self, title):
        self.lines += [f"## {title}", "", "```text"]

    def record(self, ok, message):
        if ok == audio_checks.ACCEPTED:
            status = ok
            self.accepted += 1
        else:
            status = "MEASURED" if ok is None else "PASS" if ok else "FAIL"
        text = f"{status} {message}"
        self.lines.append(text)
        print(text, flush=True)
        if ok is not None and ok != audio_checks.ACCEPTED:
            self.results.append(bool(ok))

    def close_section(self):
        self.lines += ["```", ""]


def director_precheck(report, evidence):
    regenerated = evidence / "director_regenerated.json"
    result = subprocess.run([sys.executable, "-B", str(compose.DIRECTOR_NOTES.with_name("make_notes.py")),
                             str(regenerated)], text=True, capture_output=True, check=True)
    (evidence / "director_precheck.log").write_text(result.stdout)
    for line in result.stdout.splitlines():
        report.record(None, line)
    report.record(result.stdout.endswith("ALL CLEAN\n"), "Director rule pre-check")
    report.record(regenerated.read_bytes() == compose.DIRECTOR_NOTES.read_bytes(), "Protected JSON byte diff vs generator")


def score_checks(report, score, entry, folder):
    slug = score["slug"]
    midi_path = folder / f"{slug}.mid"
    for result in midi_checks.readback(midi_path, score):
        report.record(*result)
    for message, ok in audit.source_checks(score, entry):
        report.record(ok, message)
    for message, ok in check.audit(score, midi_path, audit.contract(entry)):
        report.record(ok, message)
    details = score["_audit"]
    synth.v01.write_json(folder / "bar_audit.json", details)
    for field, messages in details.items():
        if field.endswith("_errors"):
            for message in messages:
                report.record(None, message)
    report.record(None, f"Phrase lengths in beats | {details['phrase_lengths']}")
    report.record(None, "Active parts per bar | " + " ".join(f"{b['bar']}={b['part_count']}" for b in details["bars"]))
    perc = Counter((n["instrument"], n.get("articulation", "stroke"), n["pitch"]) for n in score["notes"]
                   if n["instrument"] in entry["percussion"])
    report.record(None, f"Percussion event counts by part, articulation and MIDI pitch | {dict(sorted(perc.items()))}")
    changes = score["rule_adjustments"]
    for field, label in (("split_pulses", "Split pulse notes"), ("covered_hits", "Roll-covered strikes dropped")):
        events = changes[field]
        report.record(None, f"{label} | {events or 'none'}")


def pilot_ogg_checks(report, evidence):
    for slug in pilot_parity.TRACKS:
        baseline, current = (evidence / name / slug for name in ("release", "working_tree"))
        ogg = current / "pilot.ogg"
        score = json.loads((current / "score.json").read_text())
        same_pcm = parity.pcm(ogg, "f32le") == parity.pcm(baseline / "pilot.ogg", "f32le")
        report.record(same_pcm, f"{slug} | legacy Vorbis decoded PCM parity")
        for ok, message in verify_audio.measure_loop(ogg, score):
            report.record(None, f"Pilot {slug} | {message} | legacy {'PASS' if ok else 'FAIL'}")


def ogg_comparison(report, score, folder, evidence):
    comparison = {"round_1": ogg_diagnostics.measure(folder, score)}
    old = evidence / "r0" / score["slug"]
    if old.is_dir():
        comparison["round_0"] = ogg_diagnostics.measure(old, score)
    file = folder / "ogg_join_diagnostics.json"
    synth.v01.write_json(file, comparison)
    for round_label, results in reversed(list(comparison.items())):
        report.record(None, f"{round_label} {ogg_diagnostics.summary(results)}")
    report.record(None, f"250 ms per-band difference spectra | {file}")


def track_checks(report, slug, entry, out, family):
    folder = out / slug
    score = json.loads((folder / "score.json").read_text())
    levels = json.loads((folder / f"{slug}_render.json").read_text())
    report.section(score["title"])
    report.record(score == compose.compose(slug, entry), "Expanded score matches current director-data expansion")
    score_checks(report, score, entry, folder)
    report.record(*tail_wrap.measure(score, levels, expected_crossings={}))
    key_check = partial(audio_checks.key_check, accept_fire=entry["biome"] == "fire")
    for suffix in (".flac", ".ogg"):
        for ok, message in verify_audio.measure_loop(folder / (slug + suffix), score, key_check=key_check,
                                                    require_spectrum=suffix == ".ogg"):
            report.record(ok, message)
    ogg_comparison(report, score, folder, out / "proof")
    count, exact = verify_audio.audition_period(folder / f"{slug}_twice.mp3", 2 * synth.frames_of(score))
    report.record(exact, f"Twice audition | {count} frames, {count / synth.RATE:.6f} s")
    for message in audio_checks.centroid_checks(levels["stem_metrics"], family):
        report.record(None, message)
    if entry["biome"] == "air":
        reed = [n["pitch"] for n in score["notes"] if n["instrument"] == "reed"]
        hz = levels["stem_metrics"]["reed"]["centroid_hz"]
        report.record(max(reed) == a.PITCH("A5"), f"Air reed tops out at A5 | centroid {hz:.1f} Hz")
    if entry["biome"] == "lightning":
        tremolo = json.loads((folder / "veil_modulation.json").read_text())
        report.record(tremolo["peak_hz"] == tremolo["expected_hz"], f"Lightning pad modulation | strongest non-DC bin "
                      f"{tremolo['peak_hz']:g} Hz, expected {tremolo['expected_hz']:g} Hz | {tremolo['holds']} full-bar holds")
    for name, detail in score["documented_exceptions"].items():
        report.record(False, f"{name} | {detail}")
    report.close_section()
    return score["documented_exceptions"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=build.OUTPUT)
    parser.add_argument("--rerender-pilots", action="store_true")
    args = parser.parse_args()
    out = args.out.resolve()
    if not out.is_relative_to(build.OUTPUT):
        parser.error(f"Proof output must stay under {build.OUTPUT}")
    evidence = out / "proof"
    evidence.mkdir(parents=True, exist_ok=True)
    report = Report()
    report.section("Director pre-check and pilot parity")
    director_precheck(report, evidence)
    if args.rerender_pilots:
        pilot_parity.capture(evidence)
    for result in pilot_parity.compare(evidence):
        report.record(*result)
    pilot_ogg_checks(report, evidence)
    report.close_section()

    report.section("Re-rendered family centroid references")
    family = dict(verify_audio.legacy_centroids())
    family.update(pilot_parity.centroids(evidence))
    for label, parts in family.items():
        rounded = {part: round(hz, 1) for part, hz in parts.items()}
        report.record(None, f"{label} stem centroids Hz | {rounded}")
    report.close_section()
    todo = {}
    for slug, entry in compose.tracks().items():
        todo.update(track_checks(report, slug, entry, out, family))
    logs = {"Package render output": "build.log", "Focused checks": "check_regressions.log",
            "Approved release snapshot": "pilot_parity.log", "Initial Vorbis quality trials": "r0/encode_trials.log",
            "Higher Vorbis quality trials": "r0/high_quality_trials.log"}
    for heading, log in logs.items():
        if (evidence / log).exists():
            report.section(heading)
            report.lines.extend((evidence / log).read_text().rstrip().splitlines())
            report.close_section()
    report.lines += ["## TODO_DESIGN", "", *[f"- `{key}`. {value}" for key, value in todo.items()]]
    if not todo:
        report.lines.append("None.")
    report.lines += ["", "## Chosen defaults", "",
                     "- Tremolo analysis uses 200 Hz RMS envelopes and one-second Hann windows centered "
                     "in full-bar holds. It averages modulation power across holds.",
                     "- The Dorian key probe compares the 12 transpositions of the family minor profile "
                     "with the flat-six and major-six weights swapped. The original major/minor estimate is also shown.",
                     "- Brightness is compared with the measured overall family extrema and the matching "
                     "lane extrema. Parts absent from all references use their calibration lane.",
                     f"- Every round 1 Ogg uses native Vorbis at `-q:a {build.OGG_QUALITY}` with the existing "
                     "exact-period final granule trim. The FLAC and MP3 retain the pilot encoding settings.", "",
                     "## Vorbis seam diagnosis", "",
                     "The round 0 decoded joins align with FLAC at zero sample offset across both 250 ms windows. "
                     "Fire had 18 encoder padding frames before the granule trim. Lightning had zero. Both files "
                     "already decoded to the exact loop period after trimming. The 250 ms residual and band-power "
                     "comparison isolates lossy spectral error, and the quality sweep reduces it with the same PCM "
                     "input and granule trim. The round 1 Ogg gate includes the spectrum limit for all four tracks.", "",
                     "## Director decisions", "",
                     "- Fire’s estimator result of G major is accepted. The accompaniment emphasizes roots and "
                     "fifths and the tune places B-flat on strong beats. The round 0 director chroma match was "
                     "0.868, with 42 of 63 chord spans ranked first. Both key correlations are reported above.",
                     "- Centroid flags are accepted. Air’s drum stem is the tick alone, with no kick. The reed’s "
                     "701.6 Hz centroid is intended. The other centroid flags follow the written keys and registers.", "",
                     "## Proof for the design owner", "",
                     f"Open the four `*_twice.mp3` files under `{out}` for listening. No windowed commands, "
                     "captures or Godot fixture apply to these unrouted audio packages.", "",
                     "## Open issues", "",
                     "Any round 1 failure is listed in its track section. Audible seam inspection requires listening.", ""]
    passed = sum(report.results)
    failed = len(report.results) - passed
    summary = f"Strict checks: {passed} passed, {failed} failed."
    report.lines.append(summary)
    report.lines.append(f"Director-accepted exceptions: {report.accepted}.")
    (out / "report.md").write_text("\n".join(report.lines) + "\n")
    print(summary, flush=True)
    return bool(failed)


if __name__ == "__main__":
    raise SystemExit(main())
