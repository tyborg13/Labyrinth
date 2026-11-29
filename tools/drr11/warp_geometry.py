"""Arc-length strip coordinates and nearest-neighbour source lookup."""
import numpy as np

SECTION_STEP_RAW_PX = 0.5


class Polyline:
    """Points carry half-widths in raw pixel units."""

    def __init__(self, points):
        self.points = np.asarray(points, dtype=float)
        if (self.points.ndim != 2 or self.points.shape[1] != 3 or len(self.points) < 2
                or not np.isfinite(self.points).all() or (self.points[:, 2] <= 0).any()):
            raise ValueError("path needs finite coordinates and positive widths")
        self.starts = self.points[:-1, :2]
        self.delta = np.diff(self.points[:, :2], axis=0)
        self.length = np.linalg.norm(self.delta, axis=1)
        if (self.length == 0).any():
            raise ValueError("path needs distinct neighbouring points")
        self.normals = self.delta[:, [1, 0]] * (1, -1) / self.length[:, None]
        self.edges = np.r_[0, np.cumsum(self.length)]
        self.radii = self.points[:, 2]
        self.radius_delta = np.diff(self.radii)

    @property
    def total(self):
        return self.edges[-1]

    def project(self, xy):
        """Return arc-length fraction and signed offset in half-width units."""
        offset = xy[:, None, :] - self.starts
        segment_t = np.clip(np.sum(offset * self.delta, axis=2) / self.length ** 2, 0, 1)
        residual = offset - segment_t[..., None] * self.delta
        segment = np.argmin(np.sum(residual ** 2, axis=2), axis=1)
        rows = np.arange(len(xy))
        t = segment_t[rows, segment]
        arc = self.edges[segment] + t * self.length[segment]
        width = self.radii[segment] + t * self.radius_delta[segment]
        across = np.sum(residual[rows, segment] * self.normals[segment], axis=1)
        return arc / self.total, across / width

    def frame(self, fraction):
        arc = fraction * self.total
        segment = np.searchsorted(self.edges[1:-1], arc)
        t = (arc - self.edges[segment]) / self.length[segment]
        return (self.starts[segment] + t[..., None] * self.delta[segment],
                self.normals[segment], self.radii[segment] + t * self.radius_delta[segment], segment)


def nearest_sections(usable):
    """For each section, return the nearest index with the required paint."""
    valid = np.flatnonzero(usable)
    if not len(valid):
        raise ValueError("the source path has no section with the required approved paint")
    indices = np.arange(len(usable))
    after = np.searchsorted(valid, indices)
    left = valid[np.maximum(after - 1, 0)]
    right = valid[np.minimum(after, len(valid) - 1)]
    return np.where(indices - left <= right - indices, left, right)


class SourceSections:
    """Measure the two real edges and ownership of each raw-pixel section."""

    def __init__(self, path, owned, opaque, transparent, enclosed):
        # Subpixel sections reduce longitudinal quantization while still
        # taking colour from a single nearest raw texel.
        self.count = 1 + int(np.ceil(path.total / SECTION_STEP_RAW_PX))
        fractions = np.linspace(0, 1, self.count)
        self.centres, self.normals, self.radii, segments = path.frame(fractions)
        self.edges = np.zeros((self.count, 2))
        self.true = np.zeros_like(self.edges, dtype=bool)
        self.complete = np.ones(self.count, dtype=bool)
        y, x = np.nonzero(owned)
        if not len(x):
            raise ValueError("the approved tail mask has no opaque paint")
        bounds = np.array(((x.min(), y.min()), (x.max() + 1, y.max() + 1)))
        frac, _ = path.project(np.column_stack((x, y)) + 0.5)
        owners = np.full(owned.shape, -len(path.length) - 1, dtype=int)
        owners[y, x] = path.frame(frac)[3]
        for index, (centre, normal, radius, segment) in enumerate(zip(
                self.centres, self.normals, self.radii, segments)):
            reach = np.linalg.norm(np.abs(bounds - centre).max(axis=0)) + 1
            for side, sign in enumerate((-1, 1)):
                intervals, pixels = crossed_pixels(centre, sign * normal * reach)
                starts, ends = (intervals * reach).T
                px, py = pixels.T
                here = np.zeros(len(px), dtype=bool)
                in_bounds = (px >= 0) & (px < owned.shape[1]) & (py >= 0) & (py < owned.shape[0])
                # A normal at the rear bend can meet a second length of the
                # tail. An exterior gap ends the local section. An enclosed
                # gap instead makes this section ineligible as a donor.
                here[in_bounds] = np.abs(owners[py[in_bounds], px[in_bounds]] - segment) <= 1
                solid = mask_at(opaque, pixels)
                gaps = np.flatnonzero(~(solid | mask_at(enclosed, pixels)))
                end = gaps[0] if len(gaps) else len(pixels)
                here[end:] = False
                hit = np.flatnonzero(here)
                if not len(hit):
                    self.complete[index] = False
                    continue
                last = hit[-1]
                self.edges[index, side] = ends[last]
                if last + 1 < len(pixels):
                    after = slice(last + 1, last + 2)
                    self.true[index, side] = not in_bounds[last + 1] or mask_at(transparent, pixels[after])[0]
                hidden = ~here[:end] & solid[:end] & (starts[:end] < radius)
                self.complete[index] &= here[:last + 1].all() and not hidden.any()

    def indices(self, fraction):
        return np.rint(fraction * (self.count - 1)).astype(int)


def interior_offset(offset, source_edge, dest_edge, band):
    """Scale the centre of a section while keeping the outer band separate."""
    source_core = np.maximum(source_edge - band, 0)
    dest_core = np.maximum(dest_edge - band, 0)
    return np.divide(offset * source_core, dest_core, out=np.zeros_like(offset), where=dest_core > 0)


def crossed_pixels(start, delta):
    """Return the parameter interval occupied by each texel along a segment."""
    cuts = [[0., 1.]]
    for coordinate, travel in zip(start, delta):
        if travel:
            low, high = sorted((coordinate, coordinate + travel))
            crossings = np.arange(np.floor(low) + 1, np.ceil(high))
            cuts.append((crossings - coordinate) / travel)
    cuts = np.unique(np.concatenate(cuts))
    intervals = np.column_stack((cuts[:-1], cuts[1:]))
    pixels = np.floor(start + delta * intervals.mean(axis=1)[:, None]).astype(int)
    return intervals, pixels


def mask_at(mask, xy):
    x, y = xy.T
    height, width = mask.shape
    in_bounds = (x >= 0) & (x < width) & (y >= 0) & (y < height)
    result = np.zeros(len(x), dtype=bool)
    result[in_bounds] = mask[y[in_bounds], x[in_bounds]]
    return result
