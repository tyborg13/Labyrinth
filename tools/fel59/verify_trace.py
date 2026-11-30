"""Check per-frame rim state and actual board HUD draw submissions."""

from __future__ import annotations

from collections import defaultdict
import json
from pathlib import Path


EPSILON = 0.01
RELEASE_FADE_FRAMES = 10
RELEASE_MIN_DEATH_ALPHA = 0.8


class Verification:
    def __init__(self):
        self.errors: list[str] = []

    def check(self, condition: bool, message: str) -> None:
        if not condition:
            self.errors.append(message)

    def load(self, output: Path, mode: str, fixture: str) -> dict:
        manifest = json.loads((output / f"{mode}-{fixture}" / f"{fixture}.json").read_text())
        self.check(not manifest["errors"], f"{mode}/{fixture}: {manifest['errors']}")
        self.check(manifest["size"] == [1920, 1080] and manifest["ui_scale"] == 1.0,
                   f"{mode}/{fixture}: expected 1920x1080 at 100% UI scale")
        return manifest["fel59"]

    def report_deaths(self, trace: dict, mode: str, fixture: str, target: str) -> int:
        previous = {}
        deaths = {}
        for row in trace["samples"]:
            frame, units = row["frame"], row["units"]
            for key, death in deaths.items():
                if death["samples"][-1][0] == frame - 1 and key not in units:
                    if death["samples"][-1][1]["death"] > 0.0:
                        death["samples"].append((frame, {"death": 0.0, "rim": 0.0, "registration": []}))
            for key, unit in units.items():
                if not unit["dying"]:
                    continue
                if key not in deaths:
                    before = previous.get(key, {})
                    deaths[key] = {"start": before.get("rim", 0.0), "samples": [], "unit": unit}
                deaths[key]["samples"].append((frame, {**unit, "hit_stop": row["hit_stop"]}))
            previous = units

        bars = defaultdict(list)
        for submission in trace["bars"].values():
            for key, record in submission.items():
                if record["dying"]:
                    bars[key].append(record)
        self.check(bool(deaths), f"{mode}/{fixture}: no sampled death")
        self.check(set(bars) == set(deaths), f"{mode}/{fixture}: bar and death rosters differ")

        target_seen = False
        rims_at_start = set()
        dying_frames = set()
        for key, death in deaths.items():
            unit = death["unit"]
            rim_on = death["start"] > 0.0
            rims_at_start.add(rim_on)
            target_seen |= unit["type"] == target and rim_on != (mode == "open")
            if rim_on:
                dying_frames.update(frame for frame, _ in death["samples"])
                self.verify_rim(mode, fixture, key, death)
            else:
                samples = death["samples"]
                self.check(all(row["rim"] == 0.0 for _, row in samples),
                           f"{mode}/{fixture}/{key}: acquired a rim during an unoccluded death")
                print(f"FEL59 RIM OFF fixture={fixture} key={key} frames={len(samples)}")
            self.verify_bar(mode, fixture, key, unit["max_hp"], bars[key])
        self.check(target_seen, f"{mode}/{fixture}: expected {target} death with rim {'off' if mode == 'open' else 'on'}")
        if mode == "reduced":
            self.check(trace["reduced_motion"] and True in rims_at_start, "Reduced Motion case did not exercise a rim")
        return len(dying_frames)

    def verify_rim(self, mode: str, fixture: str, key: str, death: dict) -> None:
        start = death["start"]
        samples = death["samples"]
        first = samples[0][0]
        registration = samples[0][1]["registration"]
        max_err = 0.0
        zero_frame = body_gone_frame = -1
        motion_frames_to_zero = 0
        body_alpha_at_zero = 0.0
        print(f"FEL59 DEATH mode={mode} fixture={fixture} key={key} type={death['unit']['type']} start_alpha={start:.6f}")
        for frame, unit in samples:
            n = frame - first
            body_alpha, rim_alpha = unit["death"], unit["rim"]
            max_err = max(max_err, abs(rim_alpha - start * body_alpha))
            if zero_frame < 0 and not unit.get("hit_stop", False):
                motion_frames_to_zero += 1
            if zero_frame < 0 and rim_alpha == 0.0:
                zero_frame = n
                body_alpha_at_zero = body_alpha
            if body_gone_frame < 0 and body_alpha == 0.0:
                body_gone_frame = n
            if mode != "release" and body_alpha > 0.0:
                self.check(bool(registration) and unit["registration"] == registration,
                           f"{mode}/{fixture}/{key}: rim registration changed at death frame {n}")
            if mode == "reduced":
                self.check(body_alpha in (0.0, 1.0), f"{fixture}/{key}: Reduced Motion interpolated body alpha")
            print(f"FEL59 RIM fixture={fixture} key={key} frame={n} death_alpha={body_alpha:.6f} rim_alpha={rim_alpha:.6f}")
        print(f"FEL59 RIM SUMMARY fixture={fixture} key={key} frames={len(samples)} max_err={max_err:.6f}"
              f" zero_frame={zero_frame} body_gone_frame={body_gone_frame}")
        if mode == "release":
            print(f"FEL59 RELEASE DROPOUT fixture={fixture} key={key} frame={zero_frame}"
                  f" advancing_frames={motion_frames_to_zero} death_alpha={body_alpha_at_zero:.6f}")
            self.check(zero_frame >= 0 and motion_frames_to_zero <= RELEASE_FADE_FRAMES
                       and body_alpha_at_zero > RELEASE_MIN_DEATH_ALPHA,
                       f"release/{fixture}/{key}: expected the early rim dropout in advancing frames")
        else:
            self.check(max_err <= EPSILON and 0 <= zero_frame == body_gone_frame,
                       f"{mode}/{fixture}/{key}: rim did not follow the body")

    def verify_bar(self, mode: str, fixture: str, key: str, max_hp: int, records: list) -> None:
        painted = [r for r in records if "frame_alpha" in r]
        texts = [r for r in records if "text" in r]
        text_values = sorted({r["text"][0] for r in texts})
        max_err = max((abs(r["frame_alpha"] - alpha) for r in painted if "text" in r
                       for alpha in r["text"][2:4]), default=0.0)
        print(f"FEL59 BAR fixture={fixture} key={key} frames_drawn={len(painted)} frames_with_text={len(texts)}"
              f" text={json.dumps(','.join(text_values))} max_alpha_err={max_err:.6f}")
        self.check(bool(painted), f"{mode}/{fixture}/{key}: no dying bar submissions")
        self.check(not any("preview" in r for r in records), f"{mode}/{fixture}/{key}: dying bar drew a damage preview")
        if mode == "release":
            self.check(not texts, f"release/{fixture}/{key}: expected blank dying bar")
        else:
            self.check(len(texts) == len(painted) and all("frame_alpha" in r for r in texts)
                       and text_values == [f"0/{max_hp}"] and max_err <= EPSILON,
                       f"{mode}/{fixture}/{key}: bar number, paint count or alpha differs from its frame")

    def verify_live(self, release: dict, branch: dict, fixture: str) -> tuple[int, int, int, int]:
        def nonlethal_hits(trace: dict) -> list[tuple]:
            previous = {}
            hits = []
            for row in trace["samples"]:
                for key, unit in row["units"].items():
                    if unit["dying"]:
                        continue
                    hp = unit["hp"]
                    if 0 < hp < previous.get(key, hp):
                        hits.append((row["round"], key, previous[key], hp))
                    previous[key] = hp
            return hits

        def live_records(trace: dict, field: str) -> dict:
            records = {}
            round_offsets = {}
            for row in trace["samples"]:
                frame, round_num = row["frame"], row["round"]
                step = frame - round_offsets.setdefault(round_num, frame)
                units = row["units"] if field == "rim" else trace["bars"].get(str(frame), {})
                for key, unit in units.items():
                    if not unit["dying"] and field in unit:
                        records[round_num, step, key] = unit[field]
            return records

        result = []
        hits = nonlethal_hits(branch)
        print(f"FEL59 BAR NONLETHAL fixture={fixture} hits={len(hits)}")
        self.check(bool(hits) and hits == nonlethal_hits(release), f"{fixture}: missing matched non-lethal hits")
        for field in ("text", "rim"):
            old, new = live_records(release, field), live_records(branch, field)
            changed = sum(old.get(key) != new.get(key) for key in old.keys() | new.keys())
            same = len(old.keys() | new.keys()) - changed
            self.check(same > 0 and changed == 0, f"{fixture}: living {field}: same={same} changed={changed}")
            result.extend((same, changed))
        return tuple(result)

    def verify_cost(self, release: dict, branch: dict, fixture: str, dying_frames: int) -> None:
        def counts(trace: dict) -> tuple[int, int]:
            return (sum(n < trace["rest_start"] for n in trace["redraw_frames"]),
                    sum(n >= trace["rest_start"] for n in trace["redraw_frames"]))

        old, old_rest = counts(release)
        new, new_rest = counts(branch)
        print(f"FEL59 REDRAWS fixture={fixture} release={old} branch={new} difference={new - old}"
              f" dying_frames={dying_frames} rest_frames={branch['rest_frames']}"
              f" release_rest={old_rest} branch_rest={new_rest} extra_at_rest={new_rest - old_rest}")
        self.check(old > 0 and new > 0 and new - old <= dying_frames, f"{fixture}: occlusion redraw budget exceeded")
        self.check(old_rest == new_rest and branch["rest_frames"] == 60, f"{fixture}: extra redraws at rest")


def analyze(output: Path, targets: dict[str, str]) -> int:
    proof = Verification()
    totals = [0, 0, 0, 0]
    for fixture, target in targets.items():
        release = proof.load(output, "release", fixture)
        branch = proof.load(output, "branch", fixture)
        proof.report_deaths(release, "release", fixture, target)
        dying = proof.report_deaths(branch, "branch", fixture, target)
        for index, count in enumerate(proof.verify_live(release, branch, fixture)):
            totals[index] += count
        proof.verify_cost(release, branch, fixture, dying)
    for mode, fixture in (("reduced", "earth"), ("open", "lightning")):
        proof.report_deaths(proof.load(output, mode, fixture), mode, fixture, targets[fixture])
    print(f"FEL59 BAR LIVE same={totals[0]} changed={totals[1]}")
    print(f"FEL59 RIM LIVE same={totals[2]} changed={totals[3]}")
    for error in proof.errors:
        print(f"FEL59 FAIL {error}")
    print(f"FEL59 REGRESSION {'FAIL' if proof.errors else 'PASS'} failures={len(proof.errors)}")
    return int(bool(proof.errors))
