"""Raster rear rigs with their production UVs and compare flat paint to the approved source."""
import numpy as np
from PIL import Image

from adopt import OUT, ROOT, UNIT

MIN_REGION_PX = 12
LUMA_STD_LIMIT = 2.0
LUMA = np.array((0.2126, 0.7152, 0.0722))
PADDING = 128
CANVAS = 512


class Raster:
    def __init__(self, rows, meshes, bind, source_root=UNIT):
        self.bind = bind
        self.parts = []
        for part in sorted(rows, key=lambda row: row["z_index"]):
            with Image.open(source_root / part["file"]) as image:
                rgba = np.array(image.convert("RGBA"))
            offset = np.array(part["offset"])
            mesh = meshes.get(part["name"])
            if mesh:
                vertices = np.array(mesh["vertices"])
                uv = np.array(mesh["uvs"])
                triangles = np.array(mesh["triangles"])
                weights = {name: np.array(value)[:, None] for name, value in mesh["weights"].items()}
            else:
                height, width = rgba.shape[:2]
                uv = np.array(((0, 0), (width, 0), (width, height), (0, height)))
                vertices = uv + offset
                triangles = np.array(((0, 1, 2), (0, 2, 3)))
                weights = {part["bone"]: np.ones((4, 1))}
            self.parts.append((part["name"], rgba, offset, vertices, uv, triangles, weights))

    def frame(self, pose, draw_offset=PADDING, scale=1.0, size=(CANVAS, CANVAS)):
        canvas = np.zeros((*size, 4), dtype=np.uint8)
        source = np.full((*size, 2), -1, dtype=np.int16)
        owners = np.zeros(size, dtype=np.uint8)
        for owner, (_, rgba, offset, vertices, uv, triangles, weights) in enumerate(self.parts, 1):
            posed = np.zeros_like(vertices, dtype=float)
            for joint, weight in weights.items():
                mat = np.asarray(pose[joint])
                moved = np.einsum("ij,jk->ik", vertices - self.bind[joint], mat[:4].reshape(2, 2))
                posed += (moved + mat[4:]) * weight
            faces = (posed * scale + draw_offset)[triangles]
            x, y, texels = raster_texels(faces, uv[triangles], rgba.shape[:2], size)
            colors = rgba[texels[:, 1], texels[:, 0]]
            filled = colors[:, 3] > 0
            idx = y[filled], x[filled]
            canvas[idx] = colors[filled]
            source[idx] = texels[filled] + offset
            owners[idx] = owner
        return canvas, source, owners


def raster_texels(faces, uv, texture_size, viewport_size):
    low = np.maximum(np.floor(faces.min(axis=1)).astype(int), 0)
    high = np.minimum(np.ceil(faces.max(axis=1)).astype(int), viewport_size[::-1])
    a, b, c = faces.transpose(1, 0, 2)
    basis = np.stack((b - a, c - a), axis=1)
    widths, heights = np.maximum(high - low, 0).T
    areas = widths * heights
    areas[np.abs(np.linalg.det(basis)) < 1e-8] = 0
    face = np.repeat(np.arange(len(faces)), areas)
    relative = np.arange(areas.sum()) - np.repeat(areas.cumsum() - areas, areas)
    x = low[face, 0] + relative % widths[face]
    y = low[face, 1] + relative // widths[face]
    xy = np.column_stack((x, y)) + 0.5
    inverse = np.zeros_like(basis)
    inverse[areas > 0] = np.linalg.inv(basis[areas > 0])
    bary = np.einsum("ni,nij->nj", xy - a[face], inverse[face])
    inside = (bary >= -1e-6).all(axis=1) & (bary.sum(axis=1) <= 1 + 1e-6)
    ua, ub, uc = uv[face[inside]].transpose(1, 0, 2)
    texels = np.floor(ua + bary[inside, :1] * (ub - ua) + bary[inside, 1:] * (uc - ua)).astype(int)
    return x[inside], y[inside], texels.clip((0, 0), np.array(texture_size[::-1]) - 1)


def flat_candidates(canvas, dragon_paint):
    """Only fully opaque, dragon-owned cells can seed a flat region."""
    luma = np.einsum("...i,i->...", canvas[..., :3], LUMA)
    opaque = dragon_paint & (canvas[..., 3] == 255)
    mask = np.zeros_like(opaque)
    for one, two in ((np.s_[:, 1:], np.s_[:, :-1]), (np.s_[1:, :], np.s_[:-1, :])):
        flat = opaque[one] & opaque[two] & (abs(luma[one] - luma[two]) < 2 * LUMA_STD_LIMIT)
        mask[one] |= flat
        mask[two] |= flat
    return luma, mask


def cluster(mask, luma):
    pending = {tuple(point) for point in np.argwhere(mask)}
    while pending:
        first = pending.pop()
        region = [first]
        for y, x in region:
            for point in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                if point in pending and abs(luma[point] - luma[first]) < 2 * LUMA_STD_LIMIT:
                    pending.remove(point)
                    region.append(point)
        if len(region) >= MIN_REGION_PX:
            ys, xs = np.asarray(region).T
            if luma[ys, xs].std() < LUMA_STD_LIMIT:
                yield ys, xs


def flat_on_source(source, reference, reference_alpha, luma):
    """Compare each sampled color with its corresponding approved paint texel."""
    x, y = source.T
    source_luma = reference[y, x]
    return (reference_alpha[y, x].all() and source_luma.std() < LUMA_STD_LIMIT
            and np.max(abs(source_luma - luma)) < LUMA_STD_LIMIT)


def audit_flat(layout, poses, approved, source_root=UNIT, out=OUT / "round3"):
    bind = {name: np.asarray(row["position"]) for name, row in layout["joints"].items()}
    raster = Raster(layout["parts"], {row["replaces_part"]: row for row in layout["joint_meshes"]}, bind, source_root)
    reference = np.asarray(approved.convert("RGBA"))
    reference_luma = np.einsum("...i,i->...", reference[..., :3], LUMA)
    reference_alpha = reference[..., 3] == 255
    count = 0
    failures = []
    for clip, frames in poses.items():
        for index, pose in enumerate(frames):
            count += 1
            image, source, owners = raster.frame(pose)
            ys, xs = np.nonzero(owners)
            top, left, bottom, right = ys.min(), xs.min(), ys.max() + 1, xs.max() + 1
            # Coverage comes from rasterized rig parts, independent of any board composite.
            crop = np.s_[top:bottom, left:right]
            luma, candidates = flat_candidates(image[crop], owners[crop] > 0)
            for y, x in cluster(candidates, luma):
                if flat_on_source(source[y + top, x + left], reference_luma, reference_alpha, luma[y, x]):
                    continue
                x, y = x + left, y + top
                out.mkdir(parents=True, exist_ok=True)
                path = out / f"flat_{clip}_{index:03}_{int(x.min())}_{int(y.min())}.png"
                bounds = (max(x.min() - 15, 0), max(y.min() - 15, 0),
                          min(x.max() + 16, CANVAS), min(y.max() + 16, CANVAS))
                crop = image[bounds[1]:bounds[3], bounds[0]:bounds[2]].copy()
                crop[y - bounds[1], x - bounds[0], :3] = (255, 107, 115)
                crop = Image.fromarray(crop)
                crop.resize((crop.width * 3, crop.height * 3), Image.Resampling.NEAREST).save(path)
                names = sorted({raster.parts[owner - 1][0] for owner in owners[y, x]})
                failures.append(dict(clip=clip, frame=index, pixels=len(x), parts=names, path=str(path.relative_to(ROOT))))
    print(f"DRR15 FLAT frames={count} regions={len(failures)} {'FAIL' if failures else 'PASS'}")
    for failure in failures[:10]:
        print(f"DRR15 FLAT WITNESS {failure['clip']}@{failure['frame']} {','.join(failure['parts'])} {failure['path']}")
    return failures
