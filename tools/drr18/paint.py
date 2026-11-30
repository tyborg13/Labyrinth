"""Software geometry for the rear pose and joint audit."""
import numpy as np
from PIL import Image

CANVAS = 512
PADDING = 128
EPSILON = 1e-4
JOINT_SEAM_TOLERANCE = 1

def matrix(raw):
    values = np.array(raw)
    return values[:4].reshape(2, 2), values[4:]


def cross(a, b):
    return a[..., 0] * b[..., 1] - a[..., 1] * b[..., 0]


class Paint:
    def __init__(self, part, mesh, project):
        self.name = part["name"]
        self.bone = part["bone"]
        self.layer = part["z_index"]
        self.offset = np.array(part["offset"])
        rgba = np.asarray(Image.open(project / part["file"]).convert("RGBA"))
        y, x = np.nonzero(rgba[..., 3])
        self.rgba = rgba[y, x]
        px = np.column_stack((x, y))
        self.points = px + self.offset + 0.5
        self.mesh = mesh
        if not mesh:
            return
        self.vertices = np.array(mesh["vertices"], dtype=float)
        self.weights = {name: np.array(w)[:, None] for name, w in mesh["weights"].items()}
        triangles = np.asarray(mesh["triangles"])
        tri = np.full(len(px), -1)
        self.bary = np.zeros((len(px), 3))
        uv = np.array(mesh["uvs"], dtype=float)
        # A one-pixel cell can straddle two faces. Test every face overlapping
        # source paint for winding and use its texel centre for the join audit.
        painted = []
        for index, (a, b, c) in enumerate(uv[triangles]):
            lo = np.minimum(np.minimum(a, b), c)
            hi = np.maximum(np.maximum(a, b), c)
            x0, y0 = lo.astype(int)
            x1, y1 = hi.astype(int)
            if not rgba[y0:y1, x0:x1, 3].any():
                continue
            painted.append(index)
            local = np.flatnonzero(np.all((px >= lo) & (px < hi), axis=1))
            q = px[local] + 0.5 - a
            area = cross(b-a, c-a)
            v, w = cross(q, c-a) / area, cross(b-a, q) / area
            keep = (v >= -EPSILON) & (w >= -EPSILON) & (v+w <= 1+EPSILON)
            tri[local[keep]] = index
            self.bary[local[keep]] = np.column_stack((1-v[keep]-w[keep], v[keep], w[keep]))
        if (tri < 0).any():
            raise ValueError(f"{self.name}: visible texels outside mesh")
        self.paint_triangles = triangles[painted]
        self.pixel_triangles = triangles[tri]
        a, b, c = self.vertices[self.paint_triangles].transpose((1, 0, 2))
        self.winding = np.sign(cross(b-a, c-a))

    def project(self, transforms, bind):
        if not self.mesh:
            basis, origin = transforms[self.bone]
            return np.einsum("ij,jk->ik", self.points - bind[self.bone], basis) + origin, False
        posed = np.zeros_like(self.vertices)
        for joint, weights in self.weights.items():
            basis, origin = transforms[joint]
            posed += (np.einsum("ij,jk->ik", self.vertices - bind[joint], basis) + origin) * weights
        a, b, c = posed[self.paint_triangles].transpose((1, 0, 2))
        inverted = bool(np.any(cross(b-a, c-a) * self.winding <= EPSILON))
        pixels = np.sum(posed[self.pixel_triangles] * self.bary[..., None], axis=1)
        return pixels, inverted


def near(left, right):
    # A texel-centre audit admits one pixel of raster quantization at a seam.
    if not len(left) or not len(right):
        return False
    base = np.zeros((CANVAS, CANVAS), dtype=bool)
    x, y = left.T
    base[y, x] = True
    rx, ry = right.T
    n = JOINT_SEAM_TOLERANCE
    return any(base[ry + dy, rx + dx].any() for dx in range(-n, n+1) for dy in range(-n, n+1))


def witness(path, coords, paint, names):
    rgba = np.zeros((CANVAS, CANVAS, 4), dtype=np.uint8)
    for part in paint:
        x, y = coords[part.name].T
        rgba[y, x] = part.rgba
    marked = np.concatenate([coords[name] for name in names if name in coords])
    x0, y0 = (marked.min(axis=0) - 8).clip(0, CANVAS)
    x1, y1 = (marked.max(axis=0) + 9).clip(0, CANVAS)
    image = Image.fromarray(rgba).crop((x0, y0, x1, y1))
    image.resize((image.width * 3, image.height * 3), Image.Resampling.NEAREST).save(path)


