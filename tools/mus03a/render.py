"""Build the sample-free mus-03a audition packages."""
import argparse
from pathlib import Path
import subprocess
import tempfile

import mido
import numpy as np

from tools.mus03a import arrangement, rime, sampler, tail_wrap, worldspine
from tools.retro_music import pilot_engine as synth
from tools.retro_music.ogg_period import set_final_granule

RATE = synth.RATE
TARGET_LUFS = -20.0
PEAK_CEILING_DBFS = -3.0
ENDPOINT_TAPER_SECONDS = .002  # approved Thorns convention
OUTPUT_ROOT = Path("/private/tmp/labyrinth_codex/mus03a")
ROUND_OUTPUT = OUTPUT_ROOT / "r1"
FFMPEG = ("ffmpeg", "-nostdin", "-v", "error", "-threads", "2", "-filter_threads", "2")
CODECS = {
    "flac": ("-c:a", "flac", "-compression_level", "8"),
    "ogg": ("-c:a", "vorbis", "-strict", "experimental", "-q:a", "5"),
    "mp3": ("-c:a", "libmp3lame", "-b:a", "192k"),
}


def spectrum_centroid(stem):
    """Aggregate power-weighted spectral centroid, with 50% overlapped Hann frames."""
    width = 4096
    mono = stem.mean(axis=1)
    windows = np.lib.stride_tricks.sliding_window_view(mono, width)[::width // 2]
    power = (np.abs(np.fft.rfft(windows * np.hanning(width))) ** 2).sum(axis=0)
    return float(np.dot(power, np.fft.rfftfreq(width, 1 / RATE)) / power.sum())


def edge_taper(signal):
    fade = round(ENDPOINT_TAPER_SECONDS * RATE)
    shape = np.sin(np.linspace(0, np.pi / 2, fade)) ** 2
    signal[:fade] *= shape[:, None]
    signal[-fade:] *= shape[::-1, None]


def sample_section_mask(score, part, stem):
    isolated = np.zeros_like(stem)
    beat_seconds = 60 / score["bpm"]
    for section in score["sections"]:
        first, last = (section["first_bar"] - 1) * 4, section["last_bar"] * 4
        if any(first <= n["beat"] < last and n["instrument"] == part for n in score["notes"]):
            region = slice(round(first * beat_seconds * RATE), round(last * beat_seconds * RATE))
            isolated[region] = stem[region]
            edge_taper(isolated[region])
    return isolated


def render_mix(score, wav, is_sampler, *, observe_stem=None):
    mix = np.zeros((synth.frames_of(score), 2))
    metrics, tails = {}, {}
    beat_seconds = 60 / score["bpm"]
    for name in sorted({n["instrument"] for n in score["notes"]}):
        note_wrap = tail_wrap.NoteWrap()
        stem = synth.make_stem(score, name, place=note_wrap.place)
        target = synth.THORNS_LUFS[synth.CALIBRATION_LANES.get(name, name)]
        raw_lufs = synth.thorns.measured(stem, wav)
        reference_lufs = raw_lufs
        if name in synth.NEW_SYNTHS:
            # Use the inherited stem target at mp so calibration cannot turn
            # an entire lane of ghost strikes into full-strength hits.
            neutral = {**score, "notes": [{**n, "velocity": arrangement.VELOCITY["mp"]}
                                          for n in score["notes"] if n["instrument"] == name]}
            reference_lufs = synth.thorns.measured(synth.make_stem(neutral, name), wav)
        gain = 10 ** ((target - reference_lufs) / 20)
        calibrated = stem * gain
        send = score["patches"][name]["wet"]
        wet = synth.v01.circular_dark_echo(calibrated, send, beat_seconds)
        if not is_sampler:
            tails[name] = {"crossing_notes": note_wrap.crossing_notes, "dry_max_error": note_wrap.max_error,
                           "echo": tail_wrap.echo_wrap(calibrated, wet, send, beat_seconds)}
        if is_sampler:
            wet = sample_section_mask(score, name, wet)
        if observe_stem is not None:
            observe_stem(name, wet)
        mix += wet
        metrics[name] = {"centroid_hz": spectrum_centroid(wet), "target_lufs": target,
                         "raw_lufs": raw_lufs, "calibration_reference_lufs": reference_lufs,
                         "calibration_gain": gain}
    edge_taper(mix)
    synth.v01.write_stereo_wave(wav, mix, RATE)
    integrated = synth.audio.ebur128(wav)["integrated_lufs"]
    loudness_gain = 10 ** ((TARGET_LUFS - integrated) / 20)
    peak_gain = 10 ** (PEAK_CEILING_DBFS / 20) / np.abs(mix).max()
    gain = min(loudness_gain, peak_gain)
    return mix * gain, {"stem_metrics": metrics, "master_gain": gain,
                        "peak_limited": bool(peak_gain < loudness_gain), "tail_wrap": tails}


def encode(wav, path, twice=False, *, options=None):
    cmd = [*FFMPEG]
    if twice:
        cmd += ["-stream_loop", "1"]
    codec = CODECS[path.suffix[1:]] if options is None else options
    subprocess.run([*cmd, "-i", str(wav), "-map_metadata", "-1", *codec,
                    "-threads", "2", "-y", str(path)], check=True)


def write_midi(score, path):
    # The family writer has an explicit part program table. Reserve General
    # MIDI channel 10 for the unpitched field snare, keep timpani pitched.
    file = mido.MidiFile(type=1, ticks_per_beat=480)
    end = file.ticks_per_beat * score["bars"] * 4
    file.add_track(score["title"]).extend([
        mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(score["bpm"])),
        mido.MetaMessage("time_signature", numerator=4, denominator=4),
        mido.MetaMessage("end_of_track", time=end),
    ])
    melodic_channels = iter(i for i in range(16) if i != 9)
    for instrument in sorted({n["instrument"] for n in score["notes"]}):
        patch = score["patches"][instrument]
        channel = 9 if patch.get("midi_percussion") else next(melodic_channels)
        track = file.add_track(instrument)
        track.append(mido.Message("program_change", channel=channel, program=patch["program"]))
        events = []
        for n in (n for n in score["notes"] if n["instrument"] == instrument):
            start, stop = (round(beat * file.ticks_per_beat)
                           for beat in (n["beat"], n["beat"] + n["duration"]))
            events.extend([(start, True, n["pitch"], n["velocity"]), (stop, False, n["pitch"], 0)])
        prior = 0
        for tick, on, pitch, velocity in sorted(events):
            track.append(mido.Message("note_on" if on else "note_off", channel=channel, note=pitch,
                                      velocity=velocity, time=tick - prior))
            prior = tick
        track.append(mido.MetaMessage("end_of_track", time=end - prior))
    file.save(path)


def build(score, out, is_sampler=False, *, observe_stem=None, ogg_options=None):
    slug = score["slug"]
    folder = out if is_sampler else out / slug
    folder.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=f"{slug}-", dir=out) as tmp:
        wav = Path(tmp) / "mix.wav"
        mix, levels = render_mix(score, wav, is_sampler, observe_stem=observe_stem)
        synth.v01.write_stereo_wave(wav, mix, RATE)
        ogg = folder / f"{slug}.ogg"
        encode(wav, ogg, options=ogg_options)
        set_final_granule(ogg, len(mix))
        if is_sampler:
            encode(wav, folder / f"{slug}.mp3")
            synth.v01.write_json(folder / "voice_sampler_score.json", score)
        else:
            encode(wav, folder / f"{slug}.flac")
            encode(wav, folder / f"{slug}_twice.mp3", twice=True)
            write_midi(score, folder / f"{slug}.mid")
            synth.v01.write_json(folder / "score.json", score)
        synth.v01.write_json(folder / f"{slug}_render.json", levels)
    print(f"RENDERED {slug} | {len(mix)} frames | {len(mix) / RATE:.6f} s | {folder}", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=ROUND_OUTPUT)
    parser.add_argument("--only", nargs="+", choices=("sampler", "earth", "ice"),
                        default=("sampler", "earth", "ice"))
    args = parser.parse_args()
    out = args.out.resolve()
    if not out.is_relative_to(OUTPUT_ROOT):
        parser.error(f"Render output must stay under {OUTPUT_ROOT}")
    for name in args.only:
        module = {"sampler": sampler, "earth": worldspine, "ice": rime}[name]
        build(module.compose(), out, is_sampler=name == "sampler")


if __name__ == "__main__":
    main()
