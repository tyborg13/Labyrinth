"""Native-only pixel comparisons for response attribution and static waits."""

from PIL import Image, ImageChops, ImageFilter

CHANNEL_THRESHOLD = 6
MIN_CHANGED_PIXELS = 6
AMBIENT_NEIGHBORHOOD = 3


def changed(left, right):
    red, green, blue = ImageChops.difference(left, right).split()
    peak = ImageChops.lighter(ImageChops.lighter(red, green), blue)
    return peak.point(lambda channel: 255 if channel >= CHANNEL_THRESHOLD else 0)


def static_spans(pixel_samples, limit):
    """Count intervals with no meaningful change outside the ambient mask."""
    result = []
    start = None
    for frame, changed_count in pixel_samples:
        if frame > limit:
            break
        if changed_count < MIN_CHANGED_PIXELS:
            if start is None:
                start = frame
        elif start is not None:
            result.append([start, frame])
            start = None
    if start is not None:
        result.append([start, limit + 1])
    return result


def analyze_pixels(root, row, limit):
    capture = row["capture"]
    size = tuple(capture["motion_size"])
    count = size[0] * size[1] * 3
    source = root / capture.get("directory", row["tag"]) / capture["motion_rgb"]
    frames = row["samples"]
    if source.stat().st_size != count * len(frames):
        raise ValueError(f"{row['tag']}: pixel telemetry and frame records differ")
    ambient = Image.new("L", size)
    previous = None
    first_visual = None
    pixel_samples = []
    with source.open("rb") as stream:
        for sample in frames:
            image = Image.frombytes("RGB", size, stream.read(count))
            frame = sample["frame"]
            if previous is not None:
                delta = changed(image, previous)
                if frame < 0:
                    ambient = ImageChops.lighter(ambient, delta)
                else:
                    if not pixel_samples:
                        ambient = ambient.filter(ImageFilter.MaxFilter(AMBIENT_NEIGHBORHOOD))
                    outside = ImageChops.subtract(delta, ambient)
                    count_changed = outside.histogram()[255]
                    pixel_samples.append([frame, count_changed])
                    # Require a matching HUD or board change for attribution.
                    if first_visual is None and count_changed >= MIN_CHANGED_PIXELS and sample["visual_delta"]:
                        first_visual = frame
            previous = image
    return first_visual, static_spans(pixel_samples, limit), pixel_samples
