"""Nearest-neighbor CPU raster of the Vaeloryx production parts and skin meshes."""
import numpy as np
from PIL import Image

from rear import UNIT, baseline_image


def cross(a, b):
    return a[..., 0] * b[..., 1] - a[..., 1] * b[..., 0]


class Raster:
    def __init__(self, part, mesh, joints, pixels=None):
        self.name = part["name"]
        self.bone = part["bone"]
        self.pixels = np.asarray(baseline_image(UNIT / part["file"])) if pixels is None else pixels
        h, w = self.pixels.shape[:2]
        self.weights = None
        if mesh:
            self.vertices = np.asarray(mesh["vertices"])
            self.triangles = np.asarray(mesh["triangles"])
            self.uvs = np.asarray(mesh["uvs"])
            self.weights = {bone: np.asarray(weight)[:, None] for bone, weight in mesh["weights"].items()}
        else:
            self.uvs = np.array([[0, 0], [w, 0], [0, h], [w, h]])
            self.vertices = self.uvs + part["offset"]
            self.triangles = np.array([[0, 1, 2], [2, 1, 3]])
        self.bind = {name: np.asarray(row["position"]) for name, row in joints.items()}

    def posed_vertices(self, bones):
        def posed(bone):
            matrix, origin = bones[bone]
            return (self.vertices - self.bind[bone]) @ matrix + origin

        if self.weights:
            return sum(posed(bone) * weight for bone, weight in self.weights.items())
        return posed(self.bone)

    def samples(self, bones, anchor, scale, floor):
        shown = (self.posed_vertices(bones) - anchor) * scale + floor
        a, b, c = shown[self.triangles].transpose(1, 0, 2)
        lo = np.floor(np.minimum(np.minimum(a, b), c)).astype(int)
        hi = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int)
        size = hi - lo
        dx, dy = np.meshgrid(*(np.arange(n) for n in size.max(axis=0)))
        offsets = np.stack((dx.ravel(), dy.ravel()), axis=-1)
        row, col = np.nonzero(np.all(offsets[None, :, :] < size[:, None, :], axis=2))
        pixels = lo[row] + offsets[col]
        u, v = b[row] - a[row], c[row] - a[row]
        point = pixels + 0.5 - a[row]
        den = cross(u, v)
        keep = np.abs(den) > 1e-8
        den = np.where(keep, den, 1)
        p = cross(point, v) / den
        q = cross(u, point) / den
        keep &= (p >= -1e-8) & (q >= -1e-8) & (p + q <= 1 + 1e-8)
        row, pixels, p, q = row[keep], pixels[keep], p[keep, None], q[keep, None]
        ta, tb, tc = self.uvs[self.triangles[row]].transpose(1, 0, 2)
        uv = np.floor(ta + (tb - ta) * p + (tc - ta) * q + 1e-8).astype(int)
        u, v = np.clip(uv, 0, np.array(self.pixels.shape[:2][::-1]) - 1).T
        return pixels, u, v

    def layer(self, bones, anchor, scale, floor):
        pixels, u, v = self.samples(bones, anchor, scale, floor)
        colors = self.pixels[v, u]
        opaque = colors[:, 3] > 0
        pixels, colors = pixels[opaque], colors[opaque]
        if not len(pixels):
            return None
        low, high = pixels.min(axis=0), pixels.max(axis=0) + 1
        crop = np.zeros((*((high - low)[::-1]), 4), dtype=np.uint8)
        x, y = (pixels - low).T
        crop[y, x] = colors
        return Image.fromarray(crop), low
