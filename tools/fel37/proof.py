"""Check matched fel-37 timing, render inputs and native capture results."""
import argparse
from collections import Counter, defaultdict
from itertools import product
import json
import math
from pathlib import Path
import re
import sys

import numpy as np
from PIL import Image, ImageChops

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/fel36"))
import audit
from walk_metrics import Walks
from budget import original_mask

SIZE = (1920, 1080)
PADDING = 12
MOVIE_INTERVALS = 239
DELIVERY_LIMIT_US = 500_000
REFERENCE_BUDGET = 4096


def read(path):
    return json.loads(path.read_text())


def jsonl(path):
    return [json.loads(line) for line in path.read_text().splitlines()]


def gallery_keys(roster, expected=68):
    keys = {f"{row['unit']}-{row['view']}" for row in read(roster)}
    if len(keys) != expected:
        raise ValueError(f"expected {expected} distinct approved gallery views")
    return keys


def native_gallery_keys(out, roster, expected):
    keys = gallery_keys(roster, expected)
    if (out / "lancer-gallery").is_file():
        keys.add("frostglass_lancer-front-lunge")
    return keys


def dry(out, roster, short=False):
    if not short:
        for side in ("base", "reference", "branch"):
            idle = read(out / side / "idle/times.json")
            if idle["frames"] != MOVIE_INTERVALS + 1 or idle["frame_usec"]:
                raise ValueError(f"{side} missing the 240-frame headless encounter")
    gallery = 4 if short else 68
    for side in ("reference", "branch"):
        for mode, keys in (("gallery", native_gallery_keys(out, roster, gallery)), ("rest", {"vaeloryx-rest"})):
            manifest = read(out / side / mode / "takes.json")
            if set(manifest) != keys:
                raise ValueError(f"{side} missing {mode} takes {keys - manifest.keys()}")
    idle_sides, idle_frames = (0, 0) if short else (3, 240)
    print(f"FEL37 NATIVE DRY idle_sides={idle_sides} idle_frames={idle_frames} "
          f"rest_sides=2 gallery_per_side={len(native_gallery_keys(out, roster, gallery))} PASS")


def expected_native_logs(mode, variants):
    logs = {}
    if mode != "census":
        logs["fixture"] = {Path("fixture.log")}
        for side in ("reference", "branch"):
            logs[side] = {Path(side, take, "runner.log") for take in ("gallery", "rest")}
        if mode == "full":
            logs["base"] = {Path("base/idle/runner.log")}
            for side in ("reference", "branch"):
                logs[side].add(Path(side, "idle/runner.log"))
    if mode in ("full", "census"):
        prefix = Path("census") if mode == "full" else Path()
        for side in ("base", "branch"):
            logs[f"census-{side}"] = {
                prefix / f"fel{variant}" / side / "runner.log" for variant in variants
            }
    return logs


def native_errors(out, mode="full", variants=("33", "35")):
    ansi = re.compile(r"\x1b(?:\[[0-?]*[ -/]*[@-~]|\][^\x07\x1b]*(?:\x07|\x1b\\)|[@-_])")
    error = re.compile(r"^[ \t]*(?:(?:SCRIPT|SHADER) )?ERROR:")
    shutdown = re.compile(r"ERROR: \d+ resources still in use at exit \(run with --verbose for details\)\.")
    shutdown_origin = "at: clear (core/io/resource.cpp:810)"
    logs = expected_native_logs(mode, variants)
    expected = set().union(*logs.values())
    # Only the full launcher produces a feature-off control. A census
    # baseline uses the pinned feature-on reference project instead.
    produced_base_logs = frozenset(logs.get("base", ()))

    def baseline(path):
        parts = list(path.parts)
        if path.name != "runner.log":
            return None
        if parts[0] in ("base", "branch", "reference"):
            parts[0] = "base"
        elif len(parts) >= 3 and parts[-3].startswith("fel") and parts[-2] in ("base", "branch"):
            parts[-2] = "base"
        else:
            return None
        return Path(*parts)

    for path in {path.relative_to(out) for path in out.rglob("runner.log")} - expected:
        if path.parts[0] in ("base", "branch", "reference"):
            side = path.parts[0]
        elif baseline(path) is not None:
            side = f"census-{path.parts[-2]}"
        else:
            side = "extra"
        logs.setdefault(side, set()).add(path)

    def read_errors(path):
        source = out / path
        if not source.is_file() or source.stat().st_size == 0:
            return None
        lines = ansi.sub("", source.read_text(errors="replace")).splitlines()
        return [(index + 1, line.strip(), lines[index + 1].strip() if index + 1 < len(lines) else "")
                for index, line in enumerate(lines) if error.match(line)]

    parsed = {path: read_errors(path) for paths in logs.values() for path in paths}
    report = {}
    failure = False
    for side, paths in logs.items():
        unexpected, missing, preexisting = [], [], []
        for path in sorted(paths):
            if parsed[path] is None:
                print(f"FEL37 NATIVE_MISSING path={path}")
                missing.append(str(path))
                continue
            base_path = baseline(path)
            evidence = (parsed[base_path] or []) if base_path in produced_base_logs else []
            matching = Counter((message, origin) for _, message, origin in evidence)
            for index, message, origin in parsed[path]:
                record = {"path": str(path), "line": index, "message": message, "origin": origin}
                signature = (message, origin)
                if shutdown.fullmatch(message) and origin == shutdown_origin and matching[signature]:
                    matching[signature] -= 1
                    preexisting.append(record)
                    print(f"FEL37 NATIVE_PREEXISTING path={path}:{index} {message}")
                else:
                    unexpected.append(record)
                    print(f"FEL37 NATIVE_UNEXPECTED path={path}:{index} {message}")
        diagnostic = side in ("reference", "census-base")
        passed = not (missing or unexpected)
        print(f"FEL37 NATIVE_ERRORS side={side} count={len(unexpected)} missing={len(missing)} "
              f"preexisting={len(preexisting)} {'PASS' if passed else ('REPORT' if diagnostic and not missing else 'FAIL')}")
        report[side] = {"unexpected": unexpected, "missing": missing, "preexisting": preexisting,
                        "diagnostic": diagnostic}
        failure |= bool(missing or (unexpected and not diagnostic))
    comparison = out / "comparison"
    comparison.mkdir(parents=True, exist_ok=True)
    (comparison / "native-errors.json").write_text(json.dumps({"passed": not failure, "sides": report}, indent=2))
    return int(failure)


def paired_capture(left, right, rects, name, out):
    a, b = (Image.open(path).convert("RGBA") for path in (left, right))
    if a.size != SIZE or b.size != SIZE:
        raise ValueError(f"{name} must be paired 1920x1080 captures")
    diff = ImageChops.difference(a, b)
    changed = any(channel.getbbox() is not None for channel in diff.split())
    full = Image.new("RGBA", (2 * SIZE[0], SIZE[1]))
    full.paste(a)
    full.paste(b, (SIZE[0], 0))
    full.save(out / f"{name}-full.png")

    for index, rect in enumerate(rects):
        l, t, r, bottom = rect
        left_crop, right_crop = (frame.crop((l, t, r, bottom)) for frame in (a, b))
        pair = Image.new("RGBA", (2 * left_crop.width, left_crop.height))
        pair.paste(left_crop)
        pair.paste(right_crop, (left_crop.width, 0))
        pair.resize((pair.width * 3, pair.height * 3), Image.Resampling.NEAREST).save(
            out / f"{name}-{index + 1}-3x.png"
        )
    return changed


def bounds(rects):
    if not rects:
        raise ValueError("empty crop bounds")
    return (
        max(0, math.floor(min(r[0] for r in rects)) - PADDING),
        max(0, math.floor(min(r[1] for r in rects)) - PADDING),
        min(SIZE[0], math.ceil(max(r[0] + r[2] for r in rects)) + PADDING),
        min(SIZE[1], math.ceil(max(r[1] + r[3] for r in rects)) + PADDING),
    )


def native(out, roster):
    times = {}
    backends = set()
    for side in ("base", "reference", "branch"):
        row = read(out / side / "idle/times.json")
        backends.add((row["renderer"], row["adapter"], row["godot"]["string"]))
        intervals = sorted(row["frame_usec"])
        if len(intervals) != MOVIE_INTERVALS or not 0 < intervals[0] <= intervals[-1] < DELIVERY_LIMIT_US:
            raise ValueError(f"{side} has missing or throttled native samples")
        p50, p99 = (intervals[math.ceil(len(intervals) * p) - 1] / 1000 for p in (0.50, 0.99))
        mean = sum(intervals) / (len(intervals) * 1000)
        times[side] = mean
        print(f"FEL37 NATIVE_FRAME side={side} mean_ms={mean:.3f} "
              f"p50_ms={p50:.3f} p99_ms={p99:.3f} max_ms={intervals[-1] / 1000:.3f}")
    if len(backends) != 1:
        raise ValueError(f"native timings used different renderer or adapter settings: {backends}")
    delta = times["branch"] - times["reference"]
    speed_ok = delta <= 0
    print(f"FEL37 NATIVE BUDGET mean_delta_ms={delta:+.3f} {'PASS' if speed_ok else 'FAIL'}")

    pixels = native_stills(out, roster)
    return int(not speed_ok or pixels)


def native_stills(out, roster, short=False):
    target = out / "comparison"
    target.mkdir(exist_ok=True)
    differences = []
    takes = 0
    for mode, keys in (("gallery", native_gallery_keys(out, roster, 4 if short else 68)), ("rest", {"vaeloryx-rest"})):
        folders = [out / side / mode for side in ("reference", "branch")]
        metadata = [read(folder / "takes.json") for folder in folders]
        images = [
            {Path(row["path"]).stem.removeprefix("fel36-"): Path(row["path"])
             for row in read(folder / "manifest.json")["images"]}
            for folder in folders
        ]
        if any(set(found) != keys for found in metadata + images):
            raise ValueError(f"missing matched {mode} takes")
        for key in sorted(keys):
            if paired_capture(images[0][key], images[1][key], [bounds([m[key]["bounds"] for m in metadata])], key, target):
                differences.append(key)
            takes += 1
    (target / "changed-takes.json").write_text(json.dumps(differences, indent=2))
    print(f"FEL37 NATIVE_PIXELS takes={takes} changed={len(differences)} comparison={target}")
    return int(bool(differences))


def native_census(out):
    selection = read(out / "selection.json")
    target = out / "comparison"
    target.mkdir(exist_ok=True)
    differences = []
    for row in selection:
        key = row["key"]
        name = f"{row['rank']:02d}-{key}"
        paths = [out / f"{side}-frames/{name}.png" for side in ("base", "branch")]
        annotations = [read(path.with_suffix(".png.json")) for path in paths]
        if not annotations[0] or len(annotations[0]) != len(annotations[1]):
            raise ValueError(f"missing matched crop annotation at {key}")
        crops = [bounds([left["rect"], right["rect"]]) for left, right in zip(*annotations)]
        if paired_capture(*paths, crops, name, target):
            differences.append(key)
    (target / "changed-takes.json").write_text(json.dumps(differences, indent=2))
    print(f"FEL37 NATIVE_CENSUS takes={len(selection)} changed={len(differences)} comparison={target}")
    return bool(differences)


def census(out):
    expected = set(read(out / "moments.expected.json"))
    def rows(side):
        folder = out / side
        single = folder / "moments.jsonl"
        files = [single] if single.is_file() else sorted(folder.glob("*/moments.jsonl"))
        return {row["key"]: row for path in files for row in jsonl(path)}

    traces = [rows(side) for side in ("base", "branch")]
    if any(set(trace) != expected for trace in traces):
        raise ValueError(f"headless moment counts base={len(traces[0])} branch={len(traces[1])} expected={len(expected)}")
    # The legacy probes use independent presentation clocks. Keep their
    # projection evidence and log exact differences for native comparison.
    fields = ("unit_attacks", "outlines", "rims")
    differences = {}
    for key in sorted(expected):
        a, b = (rows[key] for rows in traces)
        changed = [field for field in fields if a.get(field) != b.get(field)]
        if changed:
            differences[key] = changed
    (out / "different-inputs.json").write_text(json.dumps(differences, indent=2))
    settled = [key for key in expected if traces[0][key]["moment"] == "player_turn"]
    settled_changed = sum(key in differences for key in settled)
    print(f"FEL37 CENSUS_INPUTS {out.name} takes={len(expected)} changed={len(differences)} "
          f"settled={len(settled)} settled_changed={settled_changed}")
    return bool(differences)


def shader():
    shaders = ("board_occlusion_silhouettes.gdshader", "board_occlusion_unit_attacks.gdshader")
    allowed = {"OUTER_SAMPLES", "INNER_SAMPLES", "fill_count", "body_count"}
    for name in shaders:
        code = (ROOT / "scripts" / name).read_text()
        bounds_found = set(re.findall(r"for\s*\([^;]+;[^<]+<\s*(\w+)", code))
        if re.search(r"\bwhile\s*\(", code) or bounds_found - allowed:
            raise ValueError(f"unexpected fragment loop in {name}: {bounds_found - allowed}")
    print("FEL37 SHADER shader_loop_max=0 PASS")

    sources = {path.name: path.read_text() for path in (ROOT / "scripts").glob("board_occlusion*")}
    code = sources["board_occlusion_alpha.gd"]
    block = re.search(r"layout\(push_constant, std430\) uniform Pass \{(.*?)\} job;", code, re.S)[1]
    fields = re.findall(r"(?:layout\(offset = (\d+)\) )?(ivec2|int) \w+;", block)
    shader_bytes = 0
    for offset, kind in fields:
        if offset and int(offset) != shader_bytes:
            raise ValueError("noncontiguous occlusion push constants")
        shader_bytes += 8 if kind == "ivec2" else 4
    host_bytes = int(re.search(r"const PUSH_CONSTANT_BYTES := (\d+)", code)[1])
    submit = code.split("func _submit(work: int, stage: int, groups: int)", 1)[1].split("static func", 1)[0]
    sites = sum(source.count(".compute_list_dispatch(") for source in sources.values())
    if shader_bytes != host_bytes or host_bytes % 16 or sites != 1 or ".compute_list_dispatch(" not in submit:
        raise ValueError("occlusion compute dispatch bypasses the aligned push-constant block")
    print(f"FEL37 PUSH_CONSTANTS shader_bytes={shader_bytes} host_bytes={host_bytes} dispatch_sites={sites} PASS")


def band_mask(solid):
    """Model the run starts and merge schedule in RimHolePass."""
    height, width = solid.shape
    columns = np.arange(width)
    previous_solid = np.maximum.accumulate(np.where(solid, columns, -1), axis=1)
    labels = np.arange(height)[:, None] * width + previous_solid + 1
    labels[solid] = -1
    starts = labels == np.arange(height * width).reshape(solid.shape)
    roots = {label: label for label in np.flatnonzero(starts)}
    ranks = dict.fromkeys(roots, 0)
    outside = set(labels[0]) | set(labels[-1]) | set(labels[:, 0]) | set(labels[:, -1])

    def root(label):
        while roots[label] != label:
            label = roots[label]
        return label

    band = 1
    while band < height:
        for seam in range(band, height, 2 * band):
            for column in np.flatnonzero(starts[seam - 1] | starts[seam]):
                above, below = labels[seam - 1:seam + 1, column]
                if above < 0 or below < 0:
                    continue
                first, second = root(above), root(below)
                if first == second or first in outside and second in outside:
                    continue
                if ranks[first] < ranks[second]:
                    first, second = second, first
                ranks[first] += int(ranks[first] == ranks[second])
                if second in outside:
                    outside.add(first)
                roots[second] = first
        band *= 2
    hole_labels = [label for label in roots if root(label) not in outside]
    return np.isin(labels, hole_labels)


def topology(path):
    for values in product((False, True), repeat=9):
        solid = np.array(values).reshape(3, 3)
        if not np.array_equal(band_mask(solid), audit.classify(solid)[0]):
            raise ValueError(f"GPU merge schedule disagrees on {solid}")
    rng = np.random.default_rng(37)
    for _ in range(500):
        solid = rng.random((13, 17)) < rng.uniform()
        if not np.array_equal(band_mask(solid), audit.classify(solid)[0]):
            raise ValueError("GPU merge schedule disagrees on seeded input")
    raster = audit.alpha_of(path) > audit.THRESHOLD
    x, y = 332, 273
    mask = band_mask(raster)
    hole, steps, _ = Walks(raster).measure(x, y)
    if hole or steps != 4905 or mask[y, x] or not np.array_equal(mask, audit.classify(raster)[0]):
        raise ValueError(f"unexpected fel-36 exterior witness at {(x, y)}")
    print("FEL37 TOPOLOGY exhaustive_3x3=512 seeded_13x17=500 changed=0")
    print("FEL37 EXTERIOR_WITNESS steps=4905 reference_budget=4096 kept=1 PASS")


def rest(out, roster):
    proof_rows = {}
    same, outside_changed, changed, takes = 0, 0, 0, 0
    units = defaultdict(list)
    gallery = gallery_keys(roster)
    base = out / "base"
    candidate = out / "branch"
    for path in sorted(candidate.glob("*/*/rest.png")):
        folder = path.parent
        subject = f"{folder.parent.name}-{folder.name}"
        counterpart = base / path.relative_to(candidate)
        actual = audit.alpha_of(path)
        reference = audit.alpha_of(counterpart)
        rect = read(folder / "size.json")
        holes = np.asarray(Image.open(folder / "holes.png")) > 127
        if actual.shape != holes.shape:
            raise ValueError(f"hole mask shape changed for {subject}")
        solid = actual > audit.THRESHOLD
        enclosed, count = audit.classify(solid)
        expected, _ = original_mask(solid)
        if not np.array_equal(holes, expected) or not np.array_equal(band_mask(solid), enclosed):
            raise ValueError(f"mask model disagrees with reference walk: {subject}")
        _, before, after, outer, diff, _ = audit.compare(reference, rect, REFERENCE_BUDGET)
        identical = np.array_equal(actual, reference) and rect == read(counterpart.parent / "size.json")
        changed += int(not identical or after != 0 or diff != 0)
        takes += 1
        outside_changed += diff
        same += outer
        if count:
            print(f"FEL36 HOLES {folder.parent.name} {folder.name} rest holes={count} rim_px_in_holes before={before} after=0")
        units[folder.parent.name].append((count, identical))
        proof_rows[subject] = {"holes": count, "reference_rim_in_holes": after, "alpha_match": identical}
    if not gallery <= proof_rows.keys():
        raise ValueError(f"missing approved gallery views: {gallery - proof_rows.keys()}")
    (out / "rest-proof.json").write_text(json.dumps(proof_rows, indent=2))
    print(f"FEL36 OUTER_RIM unchanged={same} changed={outside_changed}")
    no_hole_units = [views for views in units.values() if not any(count for count, _ in views)]
    no_hole_changed = sum(not all(identical for _, identical in views) for views in no_hole_units)
    print(f"FEL36 UNCHANGED units={len(no_hole_units)} changed={no_hole_changed}")
    print(f"FEL37 PIXELS takes={takes} changed={changed} scope=modeled_rest galleries={len(gallery)}")
    return bool(changed)


def clips(candidate, base):
    group = defaultdict(list)
    frames_found = {path.relative_to(candidate) for path in candidate.glob("*/*/*/*.png")
                    if not path.name.endswith("-holes.png")}
    expected = {path.relative_to(base) for path in base.glob("*/*/*/*.png")}
    if frames_found != expected:
        raise ValueError(f"unmatched clip roster: {len(expected - frames_found)} missing, "
                         f"{len(frames_found - expected)} surplus")
    for path in sorted(frames_found):
        unit, _, clip, _ = path.parts
        group[unit, clip].append(candidate / path)
    if not group:
        raise ValueError("no clip frames")
    changed = 0
    for (unit, clip), frames in group.items():
        remaining = 0
        for frame in frames:
            actual = audit.alpha_of(frame)
            reference = audit.alpha_of(base / frame.relative_to(candidate))
            solid = actual > audit.THRESHOLD
            mask = np.asarray(Image.open(frame.with_stem(frame.stem + "-holes"))) > 127
            expected_mask, _ = original_mask(solid)
            if not np.array_equal(mask, expected_mask) or not np.array_equal(reference, actual):
                changed += 1
            remaining += int(np.count_nonzero(expected_mask & ~mask))
        print(f"FEL36 CLIP {unit} {clip} frames={len(frames)} rim_px_in_holes={remaining}", flush=True)
        changed += int(remaining > 0)
    print(f"FEL37 CLIP_PIXELS frames={sum(map(len, group.values()))} changed={changed} scope=modeled")
    return bool(changed)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("native", "dry", "native-census", "census", "shader", "rest", "clips", "topology", "native-errors", "native-short", "dry-short"))
    parser.add_argument("paths", nargs="*", type=Path)
    parser.add_argument("--archive-mode", choices=("full", "short", "census"), default="full")
    parser.add_argument("--variants", default="33 35")
    args = parser.parse_args()
    if args.mode == "native-errors":
        variants = args.variants.split()
        if not variants or any(variant not in ("33", "35") for variant in variants):
            parser.error("--variants must include 33 and/or 35")
        return native_errors(*args.paths, mode=args.archive_mode, variants=variants)
    function = {
        "native": native, "dry": dry, "native-census": native_census, "census": census,
        "native-short": lambda out, roster: native_stills(out, roster, short=True),
        "dry-short": lambda out, roster: dry(out, roster, short=True),
        "shader": shader, "rest": rest, "clips": clips, "topology": topology,
    }[args.mode]
    return function(*args.paths)


if __name__ == "__main__":
    raise SystemExit(main())
