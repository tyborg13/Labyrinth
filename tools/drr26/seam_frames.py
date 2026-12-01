"""Compare baseline and edited layers at the same animated pixel centres."""
import numpy as np
from PIL import Image

from proof import CELL, FLOOR, enclosed_positions, transforms
from seam import EDITABLE, FALLBACK, REMOVED, dilate, silhouette

EMPTY = -1
RGBA = np.dtype("<u4")


def packed(image):
    return image.view(RGBA).reshape(image.shape[:2])


def pixels_of(image):
    return image.view(np.uint8).reshape((*image.shape, 4))


class Frame:
    def __init__(self, paints, row, anchor, scale, before, after, rest_alpha=None, offsets=None):
        self.shape = CELL[::-1]
        self.base = np.zeros(self.shape, dtype=RGBA)
        self.far = np.zeros_like(self.base)
        self.unedited = np.zeros_like(self.base)
        self.final = np.zeros_like(self.base)
        self.changed = np.zeros(self.shape, dtype=bool)
        self.maps = {}
        self.owner = np.full(self.shape, EMPTY, dtype=np.int16)
        self.final_uv = np.full(self.shape, EMPTY, dtype=np.int32)
        self.rest_covered = np.zeros(self.shape, dtype=bool)
        matrices = transforms(row)
        for index, paint in enumerate(paints):
            name = paint.name
            xy, u, v = paint.samples(matrices, anchor, scale, FLOOR)
            x, y = xy.T
            if (xy < 1).any() or (xy >= np.asarray(CELL)-1).any():
                raise ValueError("CPU proof frame clips " + name)
            old = packed(paint.pixels)[v, u]
            old_opaque = old >> 24 != 0
            oy, ox = y[old_opaque], x[old_opaque]
            self.base[oy, ox] = old[old_opaque]
            if name in REMOVED:
                self.far[oy, ox] = old[old_opaque]
                continue
            if rest_alpha is not None:
                ox, oy = offsets[name]
                covered = rest_alpha[v + oy, u + ox] != 0
                self.rest_covered[y[covered], x[covered]] = True
            zero = packed(before[name])[v, u]
            zero_opaque = zero >> 24 != 0
            self.unedited[y[zero_opaque], x[zero_opaque]] = zero[zero_opaque]
            new = packed(after[name])[v, u]
            opaque = new >> 24 != 0
            ny, nx = y[opaque], x[opaque]
            self.final[ny, nx] = new[opaque]
            self.owner[ny, nx] = index
            texels = v * after[name].shape[1] + u
            self.final_uv[ny, nx] = texels[opaque]
            self.changed[ny, nx] = new[opaque] != old[opaque]
            cleared = ~opaque & old_opaque
            self.changed[y[cleared], x[cleared]] = True
            if name in EDITABLE or name in FALLBACK:
                uv = np.full(self.shape, EMPTY, dtype=np.int32)
                uv[y, x] = texels
                self.maps[name] = uv
        self.region = dilate(self.far != 0)
        self.edge, self.outline = silhouette(pixels_of(self.final), self.region)

    def holes(self):
        base_alpha = self.base >> 24
        final_alpha = self.final >> 24
        return enclosed_positions(Image.fromarray(pixels_of(self.final)), (base_alpha != 0) & (final_alpha == 0))

    def partition_holes(self):
        tears, floor = [], []
        for x, y in self.holes():
            bucket = tears if self.rest_covered[y, x] else floor
            bucket.append((int(x), int(y)))
        return tears, floor
