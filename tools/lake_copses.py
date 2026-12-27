"""Bake Luxue Tarn's cliff scrub and canopy occlusion from the existing west grids.
Run this after changing west_land.bin or west_woods.bin. No external data required.
"""
from pathlib import Path
import struct
import zlib

import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

GAME = Path(__file__).resolve().parents[1] / "game"
CENTER = (-5910, -2085)
TILE = 128
N = 1024
HALF = N // 2
RNG = np.random.default_rng(20855910)


def read_dem():
    with (GAME / "assets/west_land.bin").open("rb") as stream:
        size = struct.unpack("<I", stream.read(4))[0]
        stream.seek(8 * size, 1)
        block = stream.read(struct.unpack("<I", stream.read(4))[0])
    grid = np.frombuffer(zlib.decompress(block), "u1").reshape(2049, 3073, 4)
    return grid[10:526, 764:1281].copy()


def existing():
    trees = []
    with (GAME / "assets/west_woods.bin").open("rb") as f:
        while header := f.read(12):
            x, z, count = struct.unpack("<iiI", header)
            if abs((x + 0.5) * TILE - CENTER[0]) <= 585 and abs((z + 0.5) * TILE - CENTER[1]) <= 585:
                trees.append(np.frombuffer(f.read(count * 32), "<f4").reshape(count, 8))
                f.seek(count * 64, 1)
            else:
                f.seek(count * 96, 1)
    return np.concatenate(trees)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0., 1.)
    return t * t * (3. - 2. * t)


def groves(old):
    grid = read_dem()
    height = grid[:, :, 0].astype("f") / 128. + grid[:, :, 1].astype("f") * 2.
    slope = np.hypot(*np.gradient(height, 2.))
    z, x = np.mgrid[-491.:492.:2.82, -491.:492.:2.82]
    x += RNG.uniform(-1.12, 1.12, x.shape)
    z += RNG.uniform(-1.12, 1.12, z.shape)
    # Origin of this subset of the two-metre grid in lake coordinates.
    uv = [(z + 515.) * .5, (x + 514.) * .5]

    def sample(field):
        return map_coordinates(field, uv, order=1)

    y, grade = sample(height), sample(slope)
    trail, forest = sample(grid[:, :, 2]) * .1, sample(grid[:, :, 3]) / 255.
    radius = np.hypot(x, z)
    mask = smooth(490., 347., radius) * smooth(.11, .67, forest)
    mask *= smooth(7., 12., trail) * smooth(1.22, 1.39, np.hypot(x / 159., z / 87.))
    mask *= smooth(145., 170., y) * smooth(1.91, 1.34, grade)
    # Short pines cling to ledges. Keep irregular outcrops exposed between groves.
    rows, cols = x.shape

    def band(step):
        a = RNG.random((rows // step + 5, cols // step + 5))
        return map_coordinates(a, [(z + 494.) / (step * 2.82), (x + 494.) / (step * 2.82)], order=3)

    patch = .57 * band(11) + .29 * band(4) + .14 * band(2)
    cliff = smooth(.56, 1.16, grade)
    keep = RNG.random(x.shape) < mask * (.10 + .87 * cliff) * smooth(.19, .79, patch)
    xy = np.column_stack([x[keep] + CENTER[0], z[keep] + CENTER[1]])
    near = cKDTree(old[:, [0, 2]]).query(xy)[0] > 1.74
    chosen = xy[near]
    grade, patch = grade[keep][near], patch[keep][near]
    # Match the triangles in west_ground.height, including the split through each cell.
    v, u = [coord[keep][near] for coord in uv]
    j, i = v.astype(int), u.astype(int)
    fx, fz = u - i, v - j
    a, b, c, d = height[j, i], height[j, i+1], height[j+1, i], height[j+1, i+1]
    y = a + (b-a) * fx + (c-a) * fz + (d-b-c+a) * np.maximum(0., fx+fz-1.)
    n = len(y)
    species = np.select([RNG.random(n) < .54, RNG.random(n) < .64, patch > .59], [1, 5, 0], default=2)
    size = RNG.uniform(.57, 1.24, n) * (1. - .39 * smooth(.61, 1.79, grade))
    aspect = np.take([7.2, 5.5, 4.7, 8.6, 8., 4.3, 7.5], species)
    angle = RNG.uniform(0., 2*np.pi, n)
    gain = RNG.uniform(.71, 1.13, n) * (.95 + .14 * patch)
    assert (trail[keep][near] > 7).all()
    return np.column_stack([chosen[:, 0], y-.11-.18*grade, chosen[:, 1],
                            species, size, angle, gain, size*aspect]).astype("<f4")


def cover(trees):
    # Two crown radii. The wide component describes the forest floor.
    density = np.zeros((N, N), dtype="f")
    x, z = np.rint(trees[:, [0, 2]] - CENTER + HALF).astype(int).T
    valid = (x >= 0) & (x < N) & (z >= 0) & (z < N)
    np.add.at(density, (z[valid], x[valid]), trees[valid, 7] / 6.5)
    shadow = gaussian_filter(density, 1.86) * 21 + gaussian_filter(density, 5.6) * 7
    return np.rint(255 * (1 - np.exp(-shadow))).astype("u1")


def bake():
    standing = existing()
    extra = groves(standing)
    shade = cover(np.concatenate([standing, extra]))
    part = np.floor(extra[:, [0, 2]] / TILE).astype(int)
    keys, groups = np.unique(part, axis=0, return_inverse=True)
    out = GAME / "field/lake_copses.bin"
    with out.open("wb") as f:
        data = zlib.compress(shade.tobytes(), 9)
        f.write(struct.pack("<4sII", b"PINE", len(data), len(keys)))
        f.write(data)
        for number, (x, z) in enumerate(keys):
            batch = extra[groups.ravel() == number]
            f.write(struct.pack("<iiI", x, z, len(batch)))
            f.write(batch.tobytes())
    print("new trees", len(extra), "tiles", len(keys), "file bytes", out.stat().st_size)


if __name__ == "__main__":
    bake()
