"""Thresholds and frame comparisons for the hand census."""

from collections import defaultdict
from itertools import combinations
from math import dist
from statistics import median

WIDTH, HEIGHT, FPS = 1920, 1080, 60
SCREEN = [(0, 0), (WIDTH, 0), (WIDTH, HEIGHT), (0, HEIGHT)]
POP, SPIKE, RATIO = 40, 12, 3
ROTATION, SCALE, ALPHA = 6, 0.08, 0.35
DRIFT, DRIFT_FRAMES = 0.5, 36
COVERAGE, LATENCY = 25, 2
EPSILON = 0.00001
ALPHA_EDGE_FRAMES = 2


def cross(a, b, p):
    return (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])


def area(poly):
    return abs(sum(a[0] * b[1] - a[1] * b[0] for a, b in zip(poly, poly[1:] + poly[:1]))) / 2


def intersection(subject, clip):
    """Clip a clockwise screen-space convex polygon against another."""
    for a, b in zip(clip, clip[1:] + clip[:1]):
        if not subject:
            break
        result = []
        previous = subject[-1]
        prev_side = cross(a, b, previous)
        for point in subject:
            side = cross(a, b, point)
            if (side >= 0) != (prev_side >= 0):
                weight = prev_side / (prev_side - side)
                result.append(tuple(x + weight * (y - x) for x, y in zip(previous, point)))
            if side >= 0:
                result.append(point)
            previous, prev_side = point, side
        subject = result
    return subject


def in_front(a, b):
    return a["order"] > b["order"]


def track(segment):
    """Keep a visible card's instance across frames and match live/proxy handoffs."""
    trails = defaultdict(dict)
    previous = {}
    next_id = 0
    for frame in segment:
        current = {}
        cards = [c for c in frame["cards"] if c["alpha"] > 0 and area(intersection(c["quad"], SCREEN)) > EPSILON]
        unmatched = []
        by_node = {(c["node"], c["id"]): key for key, c in previous.items()}
        for card in cards:
            key = by_node.get((card["node"], card["id"]))
            if key is None:
                unmatched.append(card)
            else:
                current[key] = card
        # Flights and hand slots can trade renderer instances in either direction.
        # When two copies exist they keep independent instance IDs while overlapping.
        candidates = [
            (dist(card["center"], old["center"]), key, index)
            for index, card in enumerate(unmatched) for key, old in previous.items()
            if key not in current and old["id"] == card["id"] and old["kind"] != card["kind"]
        ]
        used = set()
        for _, key, index in sorted(candidates):
            if key not in current and index not in used:
                current[key] = unmatched[index]
                used.add(index)
        for index, card in enumerate(unmatched):
            if index not in used:
                current[next_id] = card
                next_id += 1
        for key, card in current.items():
            trails[key][frame["frame"]] = card
        previous = current
    return trails


def motion(a, b):
    return (
        dist(a["center"], b["center"]),
        abs((b["rotation"] - a["rotation"] + 180) % 360 - 180),
        max(abs(x - y) for x, y in zip(a["scale"], b["scale"])),
        abs(b["alpha"] - a["alpha"]),
    )


def by_segment(trace):
    segments = defaultdict(list)
    for frame in trace["frames"]:
        segments[frame["segment"]].append(frame)
    return segments


def findings(trace, *, classify_order_flip=None):
    hits, latencies = [], []
    for name, frames in by_segment(trace).items():
        events = [e for e in trace["events"] if e["segment"] == name]
        first, last = frames[0]["frame"], frames[-1]["frame"]
        frame_index = {f["frame"]: f for f in frames}
        trails = track(frames)

        def hit(kind, number, ids, size, unit, threshold, detail=""):
            hits.append({
                "kind": kind, "frame": number, "cards": list(ids), "size": size,
                "unit": unit, "visibility": size / threshold, "detail": detail,
                "segment": name, "sweep": frame_index[number]["sweep"],
            })

        inputs = animation_anchors(frames)
        steps = {}
        for key, trail in trails.items():
            steps[key] = {
                n: motion(trail[n - 1], card)
                for n, card in trail.items() if n - 1 in trail
            }
            for number, values in steps[key].items():
                pixels, degrees, scale, alpha = values
                neighbor_a = steps[key].get(number - 1)
                neighbor_b = steps[key].get(number + 1)
                card = trail[number]["id"]
                if pixels > POP:
                    hit("position pop", number, [card], pixels, "px", POP)
                elif pixels > SPIKE and neighbor_a and neighbor_b and pixels > RATIO * max(neighbor_a[0], neighbor_b[0]):
                    hit("position pop", number, [card], pixels, "px", SPIKE, "isolated step")
                if degrees > ROTATION:
                    hit("rotation pop", number, [card], degrees, "°", ROTATION)
                if scale > SCALE:
                    hit("scale pop", number, [card], scale, "×", SCALE)
                if alpha > ALPHA and all(
                    n in trail for n in range(number - ALPHA_EDGE_FRAMES - 1, number + ALPHA_EDGE_FRAMES + 1)
                ):
                    hit("alpha pop", number, [card], alpha, "α", ALPHA)
                if pixels > DRIFT and number - max(inputs[number], min(trail)) >= DRIFT_FRAMES:
                    hit("drift", number, [card], pixels, "px/frame", DRIFT)

        for ka, kb in combinations(trails, 2):
            a, b = trails[ka], trails[kb]
            step_a, step_b = steps[ka], steps[kb]
            for n in sorted(a.keys() & b.keys()):
                if n - 1 not in a or n - 1 not in b or in_front(a[n], b[n]) == in_front(a[n - 1], b[n - 1]):
                    continue
                if not all(
                    max((*step_a.get(t, (0,))[:3], *step_b.get(t, (0,))[:3])) > EPSILON
                    for t in (n - 1, n, n + 1)
                ):
                    continue
                overlap = area(intersection(a[n]["quad"], b[n]["quad"]))
                before = area(intersection(a[n - 1]["quad"], b[n - 1]["quad"]))
                if min(overlap, before) > EPSILON:
                    percent = 100 * overlap / min(area(a[n]["quad"]), area(b[n]["quad"]))
                    hit("order flip", n, [a[n]["id"], b[n]["id"]], percent, "% overlap", COVERAGE)
                    if classify_order_flip is not None:
                        hits[-1]["order_cause"] = classify_order_flip(
                            frame_index[n - 1], frame_index[n], (a[n - 1], b[n - 1]), (a[n], b[n]),
                        )

        departed = set()
        last_sweep, previous = "", ""
        node_cards = {}
        for frame in frames:
            n = frame["frame"]
            node_cards.update({card["node"]: card["id"] for card in frame["cards"]})
            if frame["rest"]:
                for card in frame["cards"]:
                    if card["kind"] != "hand":
                        continue
                    outside = 100 * (1 - area(intersection(card["quad"], SCREEN)) / area(card["quad"]))
                    if outside > EPSILON:
                        hit("face cut by screen edge", n, [card["id"]], outside, "% of face", COVERAGE)
                    title = card["title"]
                    if not title:
                        continue
                    front = [p for p in frame["hud"] if in_front(p, card)]
                    panels, covered = cover(title, front)
                    if covered > COVERAGE:
                        hit("title covered by HUD", n, [card["id"]], covered, "% of title", COVERAGE, ", ".join(panels))
            if not frame["sweep"]:
                last_sweep = ""
                continue
            if last_sweep != frame["sweep"]:
                departed.clear()
                last_sweep, previous = frame["sweep"], ""
            hovered = frame["hover"]
            if hovered != previous:
                if previous:
                    departed.add(previous)
                if hovered in departed:
                    hit("hover returned to a departed card", n, [node_cards[hovered]], 1, "return", 1)
                previous = hovered
            lifted = [card["id"] for card in frame["cards"] if card.get("lifted")]
            if len(lifted) > 1:
                hit("simultaneous hover lifts", n, lifted, len(lifted), "cards", 2)

        for index, event in enumerate(events):
            kind = event["kind"]
            if kind not in RESPONSES:
                continue
            number = event["frame"]
            baseline = frame_index.get(number - 1)
            if baseline is None or number > last:
                continue
            end = response_deadline(kind, number, events[index + 1 :], last)
            predicate = RESPONSES[kind]
            response = next((n for n in range(number, end + 1) if predicate(baseline, frame_index[n], event)), None)
            lag = response - number if response is not None else None
            latencies.append({"kind": kind, "input": number, "response": response, "frames": lag, "segment": name})
            cards = [event["card"]] if "card" in event else [c["id"] for c in baseline["cards"] if c["kind"] == "hand"]
            if lag is None:
                hit("no visible response", number, cards, end - number + 1, "frames observed", LATENCY, kind)
            elif lag > LATENCY:
                hit("late response", response, cards, lag, "frames", LATENCY, "%s at frame %d" % (kind, number))

        for hit_row in hits:
            if hit_row["segment"] == name:
                hit_row["bounds"] = [first, last]
    return sorted(hits, key=lambda h: (h["frame"], h["kind"], h["cards"])), latencies


def animation_anchors(frames):
    anchors = {}
    anchor = frames[0]["frame"]
    previous = None
    flights = set()
    for frame in frames:
        number = frame["frame"]
        current_flights = {c["node"] for c in frame["cards"] if c["kind"] == "flight"}
        if (previous is None or frame["input"] or frame["locked"] != previous["locked"]
                or (frame["sliding"] and not previous["sliding"]) or current_flights - flights):
            anchor = number
        anchors[number] = anchor
        flights = current_flights
        previous = frame
    return anchors


def cover(title, panels):
    parts = []
    names = []
    for panel in panels:
        part = intersection(title, panel["quad"])
        if area(part) > EPSILON:
            parts.append(part)
            names.append(panel["id"])
    # HUD overlaps are sparse. Inclusion/exclusion keeps shared pixels from
    # being counted twice when two front panels touch the same nameplate.
    covered = 0.0
    for count in range(1, len(parts) + 1):
        for group in combinations(parts, count):
            poly = group[0]
            for clip in group[1:]:
                poly = intersection(poly, clip)
            covered += area(poly) * (1 if count % 2 else -1)
    return names, 100 * covered / area(title)


def hand_card(frame, event):
    return next((c for c in frame["cards"] if c["kind"] == "hand" and c["node"] == event.get("node")), None)


def lift(before, frame, event):
    a, b = hand_card(before, event), hand_card(frame, event)
    return a is not None and b is not None and (
        b["center"][1] < a["center"][1] - EPSILON or b["scale"][0] > a["scale"][0] + EPSILON
    )


def pose(frame):
    return [
        (c["node"], c["rect"], c["rotation"], c["scale"], c["alpha"], c["order"])
        for c in frame["cards"]
    ]


def hand_change(before, frame, _event):
    return pose(before) != pose(frame)


def select(before, frame, event):
    return hand_change(before, frame, event) or before["aim"] != frame["aim"]


def aim(before, frame, _event):
    return before["aim"] != frame["aim"] and bool(frame["aim"])


def drag_follow(before, frame, event):
    return any(c["kind"] == "drag" and c["id"] == event.get("card") for c in frame["cards"]) or aim(before, frame, event)


def leave_hand(before, frame, event):
    source = hand_card(before, event)
    if source is None or hand_card(frame, event) is not None:
        return False
    proxies = [c for c in frame["cards"] if c["kind"] != "hand" and c["id"] == source["id"]]
    # A live slot can hand off to a pixel-aligned flight one frame before
    # anything moves. Measure the first visible departure.
    return not proxies or all(max(motion(source, proxy)) > EPSILON for proxy in proxies)


def cancel(before, frame, _event):
    drag = [c for c in before["cards"] if c["kind"] == "drag"]
    if before["aim"]:
        return not frame["aim"]
    if drag:
        return next((c["rect"] for c in frame["cards"] if c["kind"] == "drag"), None) != drag[0]["rect"]
    return False


def focus(before, frame, event):
    return before["focus"] != frame["focus"] and hand_change(before, frame, event)


RESPONSES = {
    "hover": lift,
    "sweep hover": lift,
    "select": select,
    "aim": aim,
    "drag press": drag_follow,
    "drag threshold": drag_follow,
    "release": leave_hand,
    "confirm": leave_hand,
    "cancel release": cancel,
    "cancel right-click": cancel,
    "cancel escape": cancel,
    "pass": hand_change,
    "d-pad press": focus,
    "held d-pad repeat": focus,
    "injected d-pad repeat": focus,
}
NEXT_INPUTS = {
    "sweep hover": {"sweep hover", "sweep exit", "sweep end"},
    "hover": {"select", "drag press", "confirm"},
    "select": {"aim", "confirm"},
    "aim": {"aim", "confirm"},
    "d-pad press": {"d-pad press", "held d-pad repeat", "injected d-pad repeat", "select"},
    "held d-pad repeat": {"injected d-pad repeat", "d-pad press", "select"},
    "injected d-pad repeat": {"injected d-pad repeat", "d-pad press", "select"},
}


def response_deadline(kind, number, remaining_events, last):
    return next(
        (event["frame"] - 1 for event in remaining_events
         if event["frame"] > number and event["kind"] in NEXT_INPUTS.get(kind, set())),
        last,
    )


def latency_summary(rows):
    observed = [row["frames"] for row in rows if row["frames"] is not None]
    return (
        len(observed), len(rows) - len(observed), sum(value > LATENCY for value in observed),
        median(observed) if observed else None, max(observed) if observed else None,
    )
