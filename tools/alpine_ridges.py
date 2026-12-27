"""Bake additional compressed-scale spurs into the northern terrain.

The valley, two trails, village, resort and ski lift belong to valley.py.
Expose the ridges ABOVE these areas without moving any surveyed walking line.
Shoulder erosion comes from the existing Beijing north grid. The fold lines
are drawn for the game's compressed distances, not a new geographical survey.
"""
from pathlib import Path
import struct
import zlib

import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter, map_coordinates, zoom
from scipy.spatial import cKDTree


GAME = Path(__file__).resolve().parents[1] / "game"
X, Z, X1, Z1 = -5280, -11296, 272, -7512
IX, IZ = (X+7680)//4, (Z+11324)//4
DEPTH, WIDTH = (Z1-Z)//4+1, (X1-X)//4+1
# X, Z, crest, nominal radius where a spur rejoins the existing terrain.
# Southwest ridge over the bench, parallel ridges west of the campsite,
# the watershed to the north, and the narrower folded flanks of Huaixi.
FOLDS = [
    [(-3940,-9133,265,253),(-3760,-9187,366,312),(-3639,-9197,410,291),
     (-3589,-9307,356,248),(-3552,-9393,264,223)],
    [(-3618,-9072,315,263),(-3544,-8992,364,281),(-3485,-8931,323,238),
     (-3351,-8879,237,194)],
    [(-3284,-10024,263,249),(-3214,-9886,348,279),(-3161,-9785,397,357),
     (-3114,-9685,421,334),(-3061,-9594,384,303),(-3013,-9521,256,256)],
    [(-3295,-8577,216,216),(-3049,-8523,344,287),(-2912,-8516,408,342),
     (-2793,-8422,328,323),(-2462,-8449,217,254)],
    [(-2177,-8623,180,239),(-1989,-8701,275,251),(-1837,-8794,325,287),
     (-1772,-8966,342,291),(-1680,-9146,261,299)],
    [(-4107,-10653,401,331),(-3944,-10714,437,384),(-3819,-10693,422,362),
     (-3758,-10563,327,298)],
    [(-4650,-8390,171,263),(-4150,-8520,325,369),(-3784,-8732,398,384),
     (-3601,-8654,366,352),(-3408,-8592,291,303),(-3235,-8499,174,241)],
    [(-4511,-8836,220,312),(-4227,-9005,362,364),(-3968,-9042,314,384),
     (-3824,-9143,376,338),(-3739,-9281,272,242),(-3682,-9390,157,174)],
    [(-4713,-9664,201,253),(-4442,-9509,321,314),(-4292,-9403,392,347),
     (-4159,-9451,344,309),(-3977,-9366,287,242),(-3887,-9173,204,244)],
    [(-4941,-10441,202,255),(-4856,-10286,423,423),(-4602,-10192,463,412),
     (-4563,-9990,383,327),(-4670,-9760,354,392),(-4818,-9502,475,395),
     (-4793,-9324,409,388),(-4721,-9178,268,308),(-4505,-9055,156,232)],
    [(-5128,-8819,161,226),(-4783,-8683,388,389),(-4544,-8546,459,397),
     (-4365,-8310,418,406),(-4021,-8095,337,377),(-3852,-7797,152,233)],
    [(-4569,-10703,210,320),(-4203,-10794,341,373),(-3991,-10599,385,338),
     (-3864,-10666,432,363),(-3626,-10514,477,411),(-3397,-10558,372,354),
     (-3250,-10414,321,379),(-3054,-10299,419,371),(-2859,-10021,324,312),
     (-2522,-9976,201,297)],
    [(-3714,-10497,391,376),(-3589,-10208,316,337),(-3436,-10046,329,285),
     (-3354,-9850,224,213),(-3337,-9706,191,208)],
    [(-3430,-10728,152,241),(-3089,-10873,341,366),(-2744,-10727,442,373),
     (-2410,-10434,378,418),(-2374,-10301,341,389),(-2175,-10152,421,421),
     (-2083,-9901,275,342),(-1863,-9840,193,294)],
    [(-2542,-10167,251,313),(-2422,-9794,372,444),(-2574,-9698,389,428),
     (-2773,-9541,354,356),(-2856,-9408,304,286),(-2756,-9185,221,246),
     (-2582,-9100,143,148)],
    [(-2237,-10523,228,358),(-2055,-10322,318,316),(-1802,-10240,343,318),
     (-1663,-10107,296,278),(-1666,-9857,337,296),(-1544,-9691,276,252),
     (-1430,-9622,120,237)],
    [(-2103,-9745,211,253),(-1942,-9582,338,338),(-1819,-9565,347,389),
     (-1661,-9424,312,288),(-1596,-9201,254,297),(-1457,-8933,314,322),
     (-1216,-8768,278,296),(-1012,-8820,171,246)],
    [(-2365,-9615,237,254),(-2258,-9448,275,279),(-2101,-9332,284,318),
     (-1908,-9190,320,278),(-1782,-9057,280,295),(-1736,-8825,195,282)],
    [(-3278,-8148,211,269),(-2941,-8159,369,347),(-2657,-8202,420,437),
     (-2443,-8111,388,403),(-2309,-8277,369,378),(-2083,-8349,391,371),
     (-1920,-8150,316,356),(-1591,-7992,217,299)],
    [(-2857,-7879,181,193),(-2571,-7916,301,274),(-2236,-7879,376,333),
     (-1871,-7962,419,367),(-1542,-8137,341,310),(-1109,-8042,311,354),
     (-897,-8214,223,241),(-636,-8244,148,251)],
    [(-1916,-10746,168,234),(-1657,-10832,295,309),(-1482,-10977,358,294),
     (-1235,-10951,321,288),(-915,-10993,365,303),(-693,-10946,294,277),
     (-460,-10841,341,241),(-419,-10644,268,223)],
    [(-794,-10931,303,288),(-707,-10680,324,294),(-636,-10494,277,292),
     (-477,-10367,336,324),(-524,-10113,357,312),(-477,-9948,293,369),
     (-597,-9760,249,302),(-562,-9534,306,297),(-713,-9385,179,231)],
    [(-569,-9146,239,289),(-419,-9228,323,328),(-263,-9333,335,342),
     (-182,-9711,389,387),(-249,-9991,306,332),(-330,-10289,254,341)],
]


def load_dem():
    def number(f):
        return struct.unpack("<I", f.read(4))[0]

    with (GAME/"assets/north_terrain.bin").open("rb") as f:
        road = np.frombuffer(f.read(number(f)*8), "<f4").reshape(-1, 2)
        grid = np.frombuffer(f.read(2049*2177*4), "<u2").reshape(2177, 2049, 2)
        dem = grid[:, :, 0].astype(np.float32)/128
    with (GAME/"field/valley.bin").open("rb") as f:
        assert f.read(4) == b"VAL2"
        tracks = [np.frombuffer(f.read(number(f)*8), "<f4").reshape(-1, 2) for _ in range(2)]
        patch = np.frombuffer(zlib.decompress(f.read(number(f))), "<u2").reshape(597, 929)
        dem[119:716, 840:1769] = patch/128
    return dem, road, np.vstack(tracks)


def smooth(v):
    v = np.clip(v, 0., 1.)
    return v*v*(3.-2.*v)


def bake():
    dem, road, tracks = load_dem()
    raw = dem[IZ:IZ+DEPTH, IX:IX+WIDTH]
    z, x = np.mgrid[Z:Z1+1:4, X:X1+1:4].astype(np.float32)
    rng = np.random.default_rng(531220)
    # A rotated sample of the real spurs in the western part of this DEM.
    # Retain their small gullies, smooth away their original absolute height.
    grain = dem[886:1370, 167:652]
    grain = grain-gaussian_filter(grain, 13)

    def noise(n):
        size = (DEPTH//n+2, WIDTH//n+2)
        a = rng.normal(size=size).astype(np.float32)
        return zoom(a, (DEPTH/size[0], WIDTH/size[1]), order=3)

    def warp():
        return np.clip(38*noise(56)+9.2*noise(19)+1.8*noise(6), -95, 95)

    u, v = x+warp(), z+warp()
    detail = map_coordinates(grain, ((u*.104-v*.113), (v*.104+u*.113)),
                             mode="reflect", order=1)
    fluting = (5.6*noise(23)+2.1*noise(8)+.72*noise(3)
               +.543*detail-6.7*np.abs(noise(23)))
    relief = raw.copy()
    for fold in FOLDS:
        line = np.array(fold)
        dist = np.r_[0., np.linalg.norm(np.diff(line[:, :2], axis=0), axis=1).cumsum()]
        sampled = PchipInterpolator(dist, line)(np.linspace(0., dist[-1], int(dist[-1]/3.)))
        low = np.floor((sampled[:, :2].min(axis=0)-[X, Z]-562)/4).astype(int)
        high = np.ceil((sampled[:, :2].max(axis=0)-[X, Z]+562)/4).astype(int)
        area = np.s_[max(0, low[1]):high[1], max(0, low[0]):high[0]]
        tree = cKDTree(sampled[:, :2])
        d, nearest = tree.query(np.stack([u[area], v[area]], -1))
        crest, radius = np.moveaxis(sampled[nearest, 2:], -1, 0)
        ratio = np.clip(d/(radius*1.16), 0., 1.)
        shape = 1.-ratio**1.213
        dome = (crest-93)*shape+93.
        proposed = dome + fluting[area]*(.73+.31*shape)
        weight = smooth((1.-ratio)*4.1)
        relief[area] += np.maximum(0., proposed-relief[area])*weight

    # No elevation changes around routes, resort, lake, lift, village, spring,
    # or terraces. The nearest edge of the western highway is over 120m away.
    def outside(cx, cz, a, b, shoulder):
        return smooth(np.hypot(np.maximum(abs(x-cx)-a, 0),
                               np.maximum(abs(z-cz)-b, 0))/shoulder)

    points = np.stack([x,z], -1)
    distance = cKDTree(tracks).query(points, distance_upper_bound=301.)[0]
    keep = smooth((distance-105.)/190.)
    for pad in [(-3968,-9904,221,195,237), (-2400,-8912,184,168,167),
                (-2754,-8912,373,107,157), (-3220,-9172,147,147,194),
                (-1032,-9420,174,151,175), (-1024,-9680,182,163,204),
                (-1064,-10080,176,141,173), (-1120,-10520,126,126,168)]:
        keep *= outside(*pad)
    border = np.minimum.reduce([x-X,X1-x,z-Z,Z1-z])
    keep *= smooth((border-5)/153.)
    # Soften slope discontinuities at sharp bends in the watershed.
    proposed = .74*gaussian_filter(relief, 3.1)+.26*gaussian_filter(relief, 1.31)
    cut = np.maximum(0., proposed-raw)*smooth((relief-raw)*.19)*keep
    for radius in (2.1, 3.6, 4.8, 5.3):
        steep = np.hypot(*np.gradient((raw+cut)/4.))
        bank = gaussian_filter(smooth((steep-1.11)/.64), 2.)
        diffuse = gaussian_filter(raw+cut, radius)
        cut += (np.maximum(0., diffuse-raw)-cut)*np.minimum(1., bank*2.7)
        cut[keep == 0.] = .0
    delta = np.rint(np.minimum(cut, np.maximum(.0,495.-raw))*128).astype("<u2")
    # Regression invariants: the same patrol and lift choices hit exactly the
    # same triangles, including the first two coarse-LOD neighbours.
    assert not np.any(delta[distance <= 105.])
    assert (road[road[:,1] < Z1,0].max()+118.) < X
    assert not delta[[0,-1],:].any() and not delta[:,[0,-1]].any()
    data = struct.pack("<4s4I", b"ALP1", IX, IZ, WIDTH, DEPTH)
    data += zlib.compress(delta.tobytes(), 9)
    (GAME/"field/alpine_ridges.bin").write_bytes(data)
    print("additional relief", np.count_nonzero(delta), "cells", len(data), "bytes")
    print("highest point",np.max(raw+delta/128.))


if __name__ == "__main__":
    bake()
