"""Measure the renderer's differential masks at the original screen scale."""

from math import atan2, cos, sin
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

RGB_DELTA = 8
LOW_LUMINANCE_DELTA = 0.03
BEHIND_FRACTION = 0.9
MIN_TARGET_SIDE_FRACTION = 0.1
REPLAY_WINDOW = 4
REC709 = (0.2126, 0.7152, 0.0722)


def _linear(channel):
    value = channel / 255
    return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4


LINEAR = tuple(map(_linear, range(256)))


def luma(pixel):
    return sum(weight * LINEAR[channel] for weight, channel in zip(REC709, pixel))


def changed(a, b):
    red, green, blue = ImageChops.difference(a, b).split()
    return ImageChops.lighter(ImageChops.lighter(red, green), blue).point(
        lambda value: 255 if value >= RGB_DELTA else 0, mode="1"
    ).convert("L")


def _count(mask):
    return mask.histogram()[255]


def _points(mask):
    bounds = mask.getbbox()
    if bounds is None:
        return []
    left, top, right, bottom = bounds
    return [
        (x, y) for y in range(top, bottom) for x in range(left, right)
        if mask.getpixel((x, y))
    ]


def _dimensions(points):
    cx = sum(x for x, _ in points) / len(points)
    cy = sum(y for _, y in points) / len(points)
    xx = sum((x - cx) ** 2 for x, _ in points)
    yy = sum((y - cy) ** 2 for _, y in points)
    xy = sum((x - cx) * (y - cy) for x, y in points)
    angle = 0.5 * atan2(2 * xy, xx - yy)
    ax, ay = cos(angle), sin(angle)
    along = [x * ax + y * ay for x, y in points]
    across = [-x * ay + y * ax for x, y in points]
    pixel_span = abs(ax) + abs(ay)
    return [round(span, 2) for span in sorted(
        (max(along) - min(along) + pixel_span, max(across) - min(across) + pixel_span),
        reverse=True,
    )]


def _offset_frame(row, offset):
    number = row["contact_frame"] + offset
    return next((frame for frame in row["frames"] if frame["frame"] == number), {})


def _read(root, frame):
    with Image.open(root / frame["image"]) as source:
        return source.convert("RGB")


def _registered_replay(root, row, peer, primary, offset):
    if not primary.get("image"):
        return None
    for delta in sorted(range(-REPLAY_WINDOW, REPLAY_WINDOW + 1), key=abs):
        frame = _offset_frame(peer, offset + delta)
        if not frame.get("image") or frame["matching"] != primary["matching"] or any(
            abs(frame[key] - primary[key]) > 0.0001 for key in ("effect_progress", "trail_progress")
        ):
            continue
        source = frame["canvas"]
        target = primary["canvas"]
        if any(abs(source[i] - target[i]) > 0.0001 for i in (2, 3)):
            continue
        dx, dy = [round(source[i] - target[i] + row["crop_box"][i] - peer["crop_box"][i])
                  for i in (0, 1)]
        if abs(dx) > REPLAY_WINDOW or abs(dy) > REPLAY_WINDOW:
            continue
        image = _read(root, frame)
        return image.crop((dx, dy, image.width + dx, image.height + dy)), dx, dy
    return None


def _pair(root, row, offset):
    primary = _offset_frame(row, offset)
    peers = row.get("comparisons", {})
    alternates = [
        _registered_replay(root, row, peers.get(mode, {"frames": [], "contact_frame": 0}), primary, offset)
        for mode in ("clean", "floor", "floor-trail")
    ]
    if any(alternate is None for alternate in alternates):
        return None
    image = _read(root, primary)
    valid = Image.new("L", image.size)
    shifts = [(dx, dy) for _, dx, dy in alternates]
    left, top = (max(0, *(-shift[axis] for shift in shifts)) for axis in (0, 1))
    right, bottom = (dimension - max(0, *(shift[axis] for shift in shifts))
                     for axis, dimension in enumerate(image.size))
    ImageDraw.Draw(valid).rectangle((left, top, right - 1, bottom - 1), fill=255)
    return (image, *(alternate[0] for alternate in alternates), valid)


def _region_counts(mask, visible, rect, crop):
    x, y, w, h = rect
    left, top = max(0, int(x - crop[0])), max(0, int(y - crop[1]))
    right = min(mask.width, int(x + w - crop[0] + 1))
    bottom = min(mask.height, int(y + h - crop[1] + 1))
    if right <= left or bottom <= top:
        return 0, 0
    region = (left, top, right, bottom)
    return _count(mask.crop(region)), _count(visible.crop(region))


def _object_overlap(row, objects, mask, visible):
    bodies = objects["bodies"]
    groups = {
        "attacker body": [bodies.get(row["actor_key"], row["attacker_rect"])],
        "target body": [bodies.get(row["target_key"], row["target_rect"])],
        "health bars": list(objects["health_bars"].values()),
        "intent chips": list(objects["intent_chips"].values()),
        "damage numbers": objects["damage_numbers"],
        "hit flash": [bodies[key] for key in objects["flash_actor_keys"] if key in bodies],
    }
    if row.get("occluder_rect"):
        groups["occluder"] = [row["occluder_rect"]]
    result = {}
    for group, boxes in groups.items():
        x = y = 0
        for box in boxes:
            footprint, painted = _region_counts(mask, visible, box, row["crop_box"])
            x += footprint
            y += painted
        result[group] = {"bounds_count": x, "visible_count": y, "rect_count": len(boxes)}
    return result


def _contact_metrics(row, image, floor, mask, visible):
    points = _points(visible)
    if not points:
        return {"isolated_pixels": _count(mask), "visible_pixels": 0, "length_px": 0, "width_px": 0}
    paint = [luma(image.getpixel(point)) for point in points]
    ground = [luma(floor.getpixel(point)) for point in points]
    delta = [foreground - background for foreground, background in zip(paint, ground)]
    dims = _dimensions(points)
    bounds = visible.getbbox()
    touches_crop = any(edge == limit for edge, limit in zip(bounds, (0, 0, visible.width, visible.height)))
    source = [row["attacker_rect"][i] + row["attacker_rect"][i + 2] / 2 - row["crop_box"][i]
              for i in (0, 1)]
    aim = [row["target_rect"][i] + row["target_rect"][i + 2] / 2 - row["crop_box"][i] - source[i]
           for i in (0, 1)]
    target_side = sum((x - source[0]) * aim[0] + (y - source[1]) * aim[1] >= 0 for x, y in points)
    return {
        "target_side_fraction": target_side / len(points),
        "length_px": dims[0], "width_px": dims[1], "visible_pixels": len(points),
        "isolated_pixels": _count(mask), "mean_luminance": sum(paint) / len(points),
        "peak_luminance": max(paint), "mean_floor_luminance": sum(ground) / len(points),
        "peak_floor_luminance": max(ground), "mean_delta": sum(delta) / len(points),
        "peak_delta": max(delta), "touches_crop": touches_crop,
    }


def _save_witness(root, row, image, clean, floor, floor_trail, mask, visible):
    panels = [
        ("Full", image), ("Trail muted", clean), ("Floor", floor),
        ("Floor with trail", floor_trail), ("Isolated trail mask", mask.convert("RGB")),
        ("Trace visible in full fight", visible.convert("RGB")),
    ]
    w, h = image.size
    label = 19
    sheet = Image.new("RGB", (w * 3, (h + label) * 2), "#151515")
    ink = ImageDraw.Draw(sheet)
    for index, (title, panel) in enumerate(panels):
        x, y = index % 3 * w, index // 3 * (h + label)
        ink.text((x + 6, y + 3), title, fill="white")
        sheet.paste(panel, (x, y + label))
    path = Path(row["strike_id"]) / "comparison.png"
    sheet.save(root / path)
    return path.as_posix()


def _bespoke(root, row):
    """Manual binary masks can identify pixels when there is no separable painter."""
    directory = root / row["strike_id"] / "review-masks"
    masks = sorted(directory.glob("frame-*.png"))
    contact = row["contact_frame"]
    observed = []
    metrics = None
    if not masks:
        return {"status": "Bespoke. Pixel isolation needs director annotation.",
                "visible_frames": [], "flags": []}
    for path in masks:
        offset = int(path.stem.removeprefix("frame-"))
        frame = _offset_frame(row, offset)
        if not frame.get("image"):
            raise ValueError(f"{path}: no matching native source frame")
        image = _read(root, frame)
        with Image.open(path) as source:
            mask = source.convert("L").point(lambda value: 255 if value else 0)
        if mask.size != image.size:
            raise ValueError(f"{path}: expected mask at {image.size}")
        points = _points(mask)
        if points:
            observed.append(contact + offset)
        if offset == 0:
            paint = [luma(image.getpixel(point)) for point in points]
            dimensions = _dimensions(points) if points else (0, 0)
            metrics = {"length_px": dimensions[0], "width_px": dimensions[1],
                       "mean_luminance": sum(paint) / len(paint) if paint else None,
                       "peak_luminance": max(paint) if paint else None}
            peer = row.get("comparisons", {}).get("floor")
            registered = _registered_replay(root, row, peer, frame, offset) if peer else None
            if registered and points:
                floor, dx, dy = registered
                matched = [(pixel, luma(floor.getpixel((x, y)))) for pixel, (x, y) in zip(paint, points)
                           if 0 <= x + dx < floor.width and 0 <= y + dy < floor.height]
                if matched:
                    ground = [floor_luma for _, floor_luma in matched]
                    delta = [pixel - floor_luma for pixel, floor_luma in matched]
                    metrics.update(mean_floor_luminance=sum(ground) / len(ground), peak_floor_luminance=max(ground),
                                   mean_delta=sum(delta) / len(delta), peak_delta=max(delta))
    return {"status": "Director-masked bespoke pixels.",
            "visible_frames": sorted(observed), "contact": metrics, "flags": []}


def measure(root, row):
    if row["kind"] == "bespoke" and "clean" not in row.get("comparisons", {}):
        return _bespoke(root, row)
    result = {"status": "Measured from matched native replays", "visible_frames": [],
              "unmatched_frames": [], "overlap_frames": {}, "flags": []}
    contact = row["contact_frame"]
    active = [f["frame"] for f in row["frames"] if f["matching"]]
    expected_frames = {f["frame"] for f in row["frames"] if f["submitted"]}
    if row["reduced_motion"]:
        expected_frames.update(f["frame"] for f in row["frames"]
                               if f.get("image") and f["frame"] >= contact)
    expected_frames.add(contact)
    result["lowest_trail_edge_y"] = None
    result["knee_y_at_lowest_trail"] = None
    result["max_below_knee_px"] = None
    kinds = set()
    for number in sorted(expected_frames):
        offset = number - contact
        pair = _pair(root, row, offset)
        if pair is None:
            result["unmatched_frames"].append(number)
            continue
        image, clean, floor, floor_trail, valid = pair
        mask = ImageChops.multiply(changed(floor_trail, floor), valid)
        # Replays can differ in ambient light or other animation. Restrict
        # the full-fight difference to pixels independently changed by the trail.
        visible = ImageChops.multiply(mask, changed(image, clean))
        if visible.getbbox():
            result["visible_frames"].append(number)
        bounds = mask.getbbox()
        if bounds:
            frame = _offset_frame(row, offset)
            for painter in frame["submitted"]:
                kind = painter.get("kind") or row["kind"]
                shape = painter["shape"]
                kinds.add(f"{kind} ({shape})" if shape in ("crescent", "claws", "stroke") else shape)
            lowest_edge_y = bounds[3] + row["crop_box"][1]
            knee_y = frame.get("knee_y")
            if result["lowest_trail_edge_y"] is None or lowest_edge_y > result["lowest_trail_edge_y"]:
                result["lowest_trail_edge_y"] = lowest_edge_y
                result["knee_y_at_lowest_trail"] = knee_y
            if knee_y is not None:
                delta = lowest_edge_y - knee_y
                previous = result["max_below_knee_px"]
                result["max_below_knee_px"] = delta if previous is None else max(delta, previous)
            foreground = changed(clean, floor)
            frame = _offset_frame(row, offset)
            objects = frame.get("objects", row["object_rects"])
            overlaps = _object_overlap(row, objects, ImageChops.multiply(mask, foreground),
                                       ImageChops.multiply(visible, foreground))
            for name, observation in overlaps.items():
                if observation["rect_count"] and (offset == 0 or observation["bounds_count"]):
                    result["overlap_frames"].setdefault(name, {})[number] = observation
        if offset == 0:
            result["contact"] = _contact_metrics(row, image, floor, mask, visible)
            result["contact"]["objects"] = {
                name: observations[number] for name, observations in result["overlap_frames"].items()
                if number in observations
            }
            result["comparison_image"] = _save_witness(
                root, row, image, clean, floor, floor_trail, mask, visible
            )
    result["kinds_drawn"] = sorted(kinds)
    reduced_steel = row["reduced_motion"] and kinds == {"steel floor crescent"}
    frames = result["visible_frames"]
    result["visible_offsets"] = [frame - contact for frame in frames]
    if result["unmatched_frames"]:
        result["status"] = "Partial. Replay phases or crops differ on listed frames."
        result["flags"].append("Incomplete pairing")
    elif row["expected_shared_trail"] and not frames:
        result["flags"].append("Expected trail has no measured visible pixels")
    elif row["reduced_motion"] and frames and not reduced_steel:
        result["flags"].append("Visible trail with reduced motion")
    if frames and active and not reduced_steel and (min(frames) < min(active) or max(frames) > max(active)):
        result["flags"].append("Visible outside the presented strike")
    metrics = result.get("contact", {})
    if metrics.get("mean_delta", 1.0) < LOW_LUMINANCE_DELTA:
        result["flags"].append("Low contact luminance contrast")
    if metrics.get("isolated_pixels", 0) > metrics.get("visible_pixels", 0):
        result["flags"].append("Trail pixels absent in the full composition")
    if metrics.get("touches_crop"):
        result["flags"].append("Pixels reach the crop boundary")
    if row["motion"] in ("sword", "thrust") and metrics.get("target_side_fraction", 1.0) < MIN_TARGET_SIDE_FRACTION:
        result["flags"].append("Check facing. Few contact pixels on the target side.")
    for name in ("attacker body", "target body", "occluder"):
        overlaps = result["overlap_frames"].get(name, {}).values()
        if any(overlap["bounds_count"] and overlap["visible_count"] <= (1 - BEHIND_FRACTION) * overlap["bounds_count"]
               for overlap in overlaps):
            result["flags"].append(f"Possible trail occlusion within {name} bounds")
    return result
