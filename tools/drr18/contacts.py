"""Source-pixel contacts and inset geometry for the rear adoption."""
import json
from itertools import combinations
import numpy as np
from PIL import Image

INSET = 3.0
SOLE_ROWS = 3

def read(path):
    return json.loads(path.read_text())


def load_parts(project, dragon, view):
    root = project / "assets" / "units" / f"{dragon}_cutout"
    layout = read(root / f"{view}.json")
    masks = {}
    for part in layout["parts"]:
        name = part["name"]
        path = part["file"]
        path = project / path.removeprefix("res://") if path.startswith("res://") else root / path
        alpha = np.asarray(Image.open(path).convert("RGBA"))[..., 3] > 0
        masks[name] = (part["bone"], np.array(part["offset"]), alpha)
    return layout, masks


def matrix(raw):
    return np.asarray(raw[:4]).reshape(2, 2), np.asarray(raw[4:])


def points(part):
    _, offset, mask = part
    y, x = np.nonzero(mask)
    return np.column_stack((x, y)) + offset + 0.5


def contact(part):
    coords = points(part)
    return coords[coords[:, 1] > coords[:, 1].max() - SOLE_ROWS].mean(0)


def capsule(contacts):
    start, end = max(combinations(contacts, 2), key=lambda ab: np.linalg.norm(ab[1] - ab[0]))
    axis = end - start
    normal = np.array((-axis[1], axis[0])) / np.linalg.norm(axis)
    radius = np.max(np.abs((contacts - start) @ normal)) + 8.0
    return start, end, radius


def apply(coords, basis):
    return np.einsum("ij,jk->ik", coords, basis)


def raster(part, pose, layout, screen_origin, scale):
    bone, offset, mask = part
    basis, origin = matrix(pose[bone])
    bind = np.asarray(layout["joints"][bone]["position"])
    source = points(part)
    extent = (apply(source - bind, basis) + origin) * scale + screen_origin
    # Test each native screen-pixel centre using the inverse art transform.
    start = np.floor(extent.min(0) - scale).astype(int)
    stop = np.ceil(extent.max(0) + scale).astype(int)
    y, x = np.mgrid[start[1]:stop[1], start[0]:stop[0]]
    coords = np.column_stack((x.ravel(), y.ravel())) + 0.5
    uv = apply((coords - screen_origin) / scale - origin, np.linalg.inv(basis)) + bind - offset
    ix, iy = np.floor(uv).astype(int).T
    h, w = mask.shape
    valid = (ix >= 0) & (ix < w) & (iy >= 0) & (iy < h)
    return coords[valid][mask[iy[valid], ix[valid]]]


def signed_distances(points, polygon):
    directions = np.roll(polygon, -1, axis=0) - polygon
    normals = np.column_stack((-directions[:, 1], directions[:, 0]))
    normals /= np.linalg.norm(normals, axis=1)[:, None]
    return apply(points, normals.T) - np.sum(polygon * normals, axis=1)


FLOOR_TOLERANCE = 4.0


def rest_contact_y(part, layout, pose):
    bone = part[0]
    bind = np.asarray(layout["joints"][bone]["position"])
    basis, origin = matrix(pose[bone])
    y = (apply(points(part) - bind, basis) + origin)[:, 1]
    return y[y > y.max() - SOLE_ROWS].mean()
