"""Re-render Earth and Ice with release and working-tree code, without Git writes."""
import hashlib
import io
import json
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile
import wave

ROOT = Path(__file__).resolve().parents[2]
REFERENCE = "e52b198a96d0b76933c2112dada64b9050498457"  # codex/release at pilot approval
TRACKS = ("under_the_worldspine", "rime_across_the_floor")
RENDER_PILOTS = """
import hashlib
from pathlib import Path
import sys
from tools.mus03a import check, render, rime, worldspine

for source in (worldspine, rime):
    score = source.compose()
    folder = Path(sys.argv[1]) / score['slug']
    folder.mkdir(parents=True, exist_ok=True)
    wav = folder / 'encoder_input.wav'
    mix, metrics = render.render_mix(score, wav, False)
    render.synth.v01.write_stereo_wave(wav, mix, render.RATE)
    ogg = folder / 'pilot.ogg'
    render.encode(wav, ogg)
    render.set_final_granule(ogg, len(mix))
    render.synth.v01.write_json(folder / 'score.json', score)
    render.synth.v01.write_json(folder / 'render.json', metrics)
    midi = folder / 'score.mid'
    render.write_midi(score, midi)
    render.synth.v01.write_json(folder / 'rule_checks.json', list(check.audit(score, midi)))
    (folder / 'float_pcm.sha256').write_text(hashlib.sha256(mix.astype('<f8', copy=False)).hexdigest())
    print(f'RENDERED {score["slug"]} pre-encode PCM | {len(mix)} stereo frames | {folder}', flush=True)
"""


def capture(out):
    reference_commit = subprocess.check_output(["git", "rev-parse", REFERENCE], cwd=ROOT, text=True).strip()
    archive = subprocess.check_output([
        "git", "archive", reference_commit, "project.godot", "tools/mus03a", "tools/retro_music",
        "tools/classical_soundtrack_pipeline",
    ], cwd=ROOT)
    with tempfile.TemporaryDirectory(prefix="release-source-", dir=out) as tmp:
        with tarfile.open(fileobj=io.BytesIO(archive)) as source:
            source.extractall(tmp, filter="data")
        for label, cwd in (("release", tmp), ("working_tree", ROOT)):
            subprocess.run([sys.executable, "-B", "-c", RENDER_PILOTS, str(out / label)], cwd=cwd, check=True)
    (out / "release_commit.txt").write_text(reference_commit + "\n")


def pcm(path):
    with wave.open(str(path), "rb") as wav:
        return wav.getparams(), wav.readframes(wav.getnframes())


def compare(out):
    ref = (out / "release_commit.txt").read_text().strip()
    for slug in TRACKS:
        baseline, candidate = (out / name / slug for name in ("release", "working_tree"))
        expected, actual = (folder.joinpath("score.json").read_bytes() for folder in (baseline, candidate))
        yield actual == expected, f"{slug} | score.json byte diff vs {ref} | SHA-256 {hashlib.sha256(actual).hexdigest()}"
        expected, actual = (pcm(folder / "encoder_input.wav") for folder in (baseline, candidate))
        params, samples = actual
        yield actual == expected, (f"{slug} | pre-encode s16le PCM sample diff | {params.nframes} stereo frames | "
                                   f"SHA-256 {hashlib.sha256(samples).hexdigest()}")
        expected, actual = (folder.joinpath("float_pcm.sha256").read_text() for folder in (baseline, candidate))
        yield actual == expected, f"{slug} | pre-quantization float64 PCM SHA-256 {actual}"
        expected, actual = (folder.joinpath("rule_checks.json").read_bytes() for folder in (baseline, candidate))
        yield actual == expected, f"{slug} | Rules 1–8 check result diff | {len(json.loads(actual))} rows compared"


def centroids(out):
    for slug in TRACKS:
        metrics = json.loads((out / "working_tree" / slug / "render.json").read_text())["stem_metrics"]
        yield slug, {part: data["centroid_hz"] for part, data in metrics.items()}
