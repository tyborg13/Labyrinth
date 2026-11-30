"""Rasterize sampled rest and action poses at the measured fight scale."""
import numpy as np
from PIL import Image, ImageDraw

from adopt import HERE, UNIT
from paint import cross, matrix

CROP_ORIGIN = np.array([-20, 20])
CROP_SIZE = (284, 250)
BEND_WINDOW = 36
BEND_MAGNIFICATION = 4
PREVIEW_PROGRESS = (0.0, 0.3, 0.5, 0.8, 1.0)
JOIN_JOINTS = (("neck",), ("wing_near", "wing_far"), ("tail",))


class TexturePart:
    def __init__(self, part, mesh):
        self.offset = np.asarray(part["offset"])
        self.image = np.asarray(Image.open(UNIT / part["file"]).convert("RGBA"))
        if mesh is None:
            height, width = self.image.shape[:2]
            self.uv = np.array([[0, 0], [width, 0], [0, height], [width, height]], dtype=float)
            self.vertices = self.uv + self.offset
            self.triangles = np.array([[0, 1, 2], [1, 3, 2]])
            self.weights = {part["bone"]: np.ones((4, 1))}
        else:
            self.uv = np.asarray(mesh["uvs"])
            self.vertices = np.asarray(mesh["vertices"])
            self.triangles = np.asarray(mesh["triangles"])
            self.weights = {joint: np.asarray(weights)[:, None] for joint, weights in mesh["weights"].items()}

    def raster(self, transforms, bind, scale, origin, width, height):
        posed = np.zeros_like(self.vertices, dtype=float)
        for joint, weights in self.weights.items():
            basis, location = transforms[joint]
            posed += (np.einsum("ij,jk->ik", self.vertices - bind[joint], basis) + location) * weights
        triangles = (posed * scale + origin)[self.triangles]
        a, b, c = triangles.transpose((1, 0, 2))
        lo = np.floor(triangles.min(axis=1)).astype(int)
        hi = np.ceil(triangles.max(axis=1)).astype(int)
        spans = hi - lo
        # Barycentric inverse rasterization samples the same source texel in
        # each triangle at destination pixel centres, with nearest filtering.
        max_offsets = spans.max(axis=0)
        x, y = np.meshgrid(np.arange(max_offsets[0]), np.arange(max_offsets[1]))
        offsets = np.column_stack((x.ravel(), y.ravel()))
        samples = lo[:, None] + offsets
        q = samples + 0.5 - a[:, None]
        area = cross(b - a, c - a)
        good = np.abs(area) > 1e-9
        v = cross(q, (c - a)[:, None]) / np.where(good, area, 1)[:, None]
        w = cross((b - a)[:, None], q) / np.where(good, area, 1)[:, None]
        valid = good[:, None] & (v >= -1e-8) & (w >= -1e-8) & (v + w <= 1 + 1e-8)
        valid &= np.all((samples >= 0) & (samples < [width, height]), axis=2)
        tri, pixel = np.where(valid)
        p, r, s = self.uv[self.triangles[tri]].transpose((1, 0, 2))
        uv = p + (r - p) * v[tri, pixel, None] + (s - p) * w[tri, pixel, None]
        ix, iy = np.floor(uv + 1e-9).astype(int).T
        ix = ix.clip(0, self.image.shape[1] - 1)
        iy = iy.clip(0, self.image.shape[0] - 1)
        dest_x, dest_y = samples[tri, pixel].T
        pixels = np.zeros((height, width, 4), dtype=np.uint8)
        pixels[dest_y, dest_x] = self.image[iy, ix]
        return Image.fromarray(pixels)


def render(samples, layout, board):
    dest = HERE / "sheets"
    dest.mkdir(exist_ok=True)
    width, height = CROP_SIZE
    scale = board["scale"]
    bind = {joint: np.asarray(row["position"]) for joint, row in layout["joints"].items()}
    meshes = {row["replaces_part"]: row for row in layout["joint_meshes"]}
    parts = [TexturePart(row, meshes.get(row["name"])) for row in layout["parts"]]
    origin = -CROP_ORIGIN * scale

    def assemble(pose, scale, origin, width, height):
        picture = Image.new("RGBA", (width, height), "#24232a")
        transforms = {joint: matrix(raw) for joint, raw in pose.items()}
        for part in parts:
            picture.alpha_composite(part.raster(transforms, bind, scale, origin, width, height))
        return picture

    joins_width = sum(map(len, JOIN_JOINTS)) * BEND_WINDOW * BEND_MAGNIFICATION
    joins = Image.new("RGB", (joins_width, (BEND_WINDOW * BEND_MAGNIFICATION + 21) * len(samples)), "#24232a")
    contact = Image.new("RGB", (width * len(PREVIEW_PROGRESS), (height + 18) * len(samples)), "#24232a")
    labels, join_labels = ImageDraw.Draw(contact), ImageDraw.Draw(joins)
    join_rows = {}
    for row, (clip, frames) in enumerate(samples.items()):
        frame_indices = sorted({round((len(frames) - 1) * progress) for progress in PREVIEW_PROGRESS})
        for column, frame in enumerate(frame_indices):
            pos = column * width, row * (height + 18)
            labels.text(pos, f"{clip} · sample {frame}/{len(frames)-1}", fill="white")
            contact.paste(assemble(frames[frame], scale, origin, width, height), (pos[0], pos[1] + 18))
        deepest = {}
        column = 0
        for names in JOIN_JOINTS:
            for joint in names:
                frame = max(range(len(frames)), key=lambda i: _bend(frames[i], joint, layout))
                deepest[joint] = frame
                joint_center = np.asarray(frames[frame][joint][-2:])
                window = BEND_WINDOW * BEND_MAGNIFICATION
                pos = column * window, row * (window + 21)
                join_labels.text(pos, f"{clip} {joint} · {frame}", fill="white")
                raster_scale = BEND_MAGNIFICATION
                mid = np.full(2, window / 2)
                joins.paste(assemble(frames[frame], raster_scale, mid - joint_center * raster_scale, window, window),
                            (pos[0], pos[1] + 21))
                column += 1
        join_rows[clip] = deepest
    contact.save(dest / "rear_fight_size.png")
    joins.save(dest / "rear_joins_4x.png")
    for path in (dest / "rear_fight_size.png", dest / "rear_joins_4x.png"):
        print(f"DRR18 CPU SHEET {path.relative_to(HERE.parent.parent)}")
    return join_rows


def _bend(pose, joint, layout):
    basis, _ = matrix(pose[joint])
    parent = layout["joints"][joint]["parent"]
    if parent:
        basis = basis @ np.linalg.inv(matrix(pose[parent])[0])
    return abs(np.arctan2(basis[0, 1], basis[0, 0]))
