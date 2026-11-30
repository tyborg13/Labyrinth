"""Nearest-neighbour inverse rasterizer for authored cutout proof frames."""

import importlib.util
import sys

import numpy as np
from PIL import Image

from adopt import ROOT, UNIT

sys.path.insert(0, str(ROOT / "tools/drr01"))
SPEC = importlib.util.spec_from_file_location("drr19_pose_geometry", ROOT / "tools/drr01/audit_poses.py")
geometry = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(geometry)

CELL = (292, 250)
FLOOR = np.asarray([145, 174])

class Raster:
    def __init__(self, part, mesh, joints):
        self.name = part["name"]
        self.bone = part["bone"]
        self.pixels = np.asarray(Image.open(UNIT / part["file"]).convert("RGBA"))
        self.mesh = mesh
        self.offset = np.array(part["offset"])
        h, w = self.pixels.shape[:2]
        if mesh:
            self.verts = np.asarray(mesh["vertices"])
            self.tris = np.asarray(mesh["triangles"])
            self.uvs = np.asarray(mesh["uvs"])
            self.weights = {bone: np.asarray(weight)[:, None] for bone, weight in mesh["weights"].items()}
        else:
            self.uvs = np.array([[0, 0], [w, 0], [0, h], [w, h]])
            self.verts = self.uvs + self.offset
            self.tris = np.array([[0, 1, 2], [2, 1, 3]])
        self.bind = {name: np.asarray(row["position"]) for name, row in joints.items()}

    def posed_vertices(self, bones):
        def posed(bone):
            basis, origin = bones[bone]
            return (self.verts - self.bind[bone]) @ basis + origin

        if self.mesh:
            return sum(posed(bone) * weights for bone, weights in self.weights.items())
        return posed(self.bone)

    def layer(self, bones, anchor, scale):
        shown = (self.posed_vertices(bones) - anchor) * scale + FLOOR
        a, b, c = shown[self.tris].transpose(1, 0, 2)
        lo = np.floor(np.minimum(np.minimum(a, b), c)).astype(int)
        hi = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int)
        size = hi - lo
        dx, dy = np.meshgrid(*(np.arange(n) for n in size.max(axis=0)))
        offsets = np.stack((dx.ravel(), dy.ravel()), axis=-1)
        row, col = np.nonzero(np.all(offsets[None, :, :] < size[:, None, :], axis=2))
        pixels = lo[row] + offsets[col]
        u, v = b[row] - a[row], c[row] - a[row]
        sample = pixels + 0.5 - a[row]
        den = geometry.cross(u, v)
        keep = np.abs(den) > 1e-8
        den = np.where(keep, den, 1)
        p = geometry.cross(sample, v) / den
        q = geometry.cross(u, sample) / den
        keep &= (p >= -1e-8) & (q >= -1e-8) & (p + q <= 1 + 1e-8)
        row, pixels, p, q = row[keep], pixels[keep], p[keep, None], q[keep, None]
        ta, tb, tc = self.uvs[self.tris[row]].transpose(1, 0, 2)
        uv = np.floor(ta + (tb - ta) * p + (tc - ta) * q + 1e-8).astype(int)
        u, v = np.clip(uv, 0, np.array(self.pixels.shape[:2][::-1]) - 1).T
        colors = self.pixels[v, u]
        visible = colors[:, 3] > 0
        return pixels[visible], colors[visible]


def compose(paints, bones, anchor, scale):
    image = Image.new("RGBA", CELL)
    layers = {}
    for paint in paints:
        pixels, colors = paint.layer(bones, anchor, scale)
        if not len(pixels):
            layers[paint.name] = pixels
            continue
        low, high = pixels.min(axis=0), pixels.max(axis=0) + 1
        if np.any(low < 0) or np.any(high > CELL):
            raise ValueError(f"Proof camera clipped {paint.name}")
        crop = np.zeros((*((high - low)[::-1]), 4), dtype=np.uint8)
        x, y = (pixels - low).T
        crop[y, x] = colors
        image.alpha_composite(Image.fromarray(crop), tuple(low))
        layers[paint.name] = pixels[colors[:, 3] >= 128]
    return image, layers


def touches(first, second):
    if not len(first) or not len(second):
        return False
    occupied = np.zeros(CELL[::-1], dtype=bool)
    x, y = first.T
    occupied[y, x] = True
    x, y = second.T
    return any(occupied[y + dy, x + dx].any() for dy, dx in
               ((0, 0), (-1, 0), (1, 0), (0, -1), (0, 1)))


