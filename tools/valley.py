"""Rebuild the valley surface and the footpath in game/field from the 4 m north grid."""
from pathlib import Path
import struct
import zlib

import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.spatial import cKDTree

GAME = Path(__file__).resolve().parents[1] / "game"
X, Z = -4320, -10848
W, H = 3712, 2384


def blend(edge, outer, d):
    t = np.clip((d-edge)/(outer-edge), 0., 1.)
    return t*t*(3.-2.*t)


def route():
    # Arc length is independent of the terrain grid. South -> north.
    keys = np.array([
        (-1032,-9332,87.48),(-1032,-9376,89.24),(-1032,-9420,91),(-1032,-9498,94.12),
        (-1044,-9538,95.5),(-1024,-9604,96),(-1024,-9630,96),(-1024,-9680,96),(-1024,-9730,96),
        (-1024,-9752,96),(-1043,-9784,96.7),(-1068,-9796,97.4),(-1075,-9825,97.8),
        (-1054,-9873,100),(-1027,-9914,103.5),(-1035,-9950,106),(-1064,-10008,110),
        (-1064,-10043,110),(-1064,-10080,110),(-1064,-10120,110),(-1064,-10145,110),
        (-1077,-10188,116),(-1120,-10216,122),(-1178,-10229,128),
        (-1220,-10268,136),(-1224,-10300,141),(-1209,-10329,146),
        (-1147,-10344,154),(-1050,-10360,168),(-1028,-10379,172),
        (-1044,-10398,176),(-1115,-10410,185),(-1192,-10427,196),
        (-1225,-10455,201),(-1202,-10483,207),(-1153,-10486,215),
        (-1120,-10502,224),(-1120,-10520,226)], float)
    length = np.r_[0., np.cumsum(np.linalg.norm(np.diff(keys[:, :2], axis=0), axis=1))]
    v = np.linspace(0., length[-1], 8000)
    p = CubicSpline(length, keys[:, :2])(v)
    for x, z, span in [(-1032,-9420,76),(-1024,-9680,60),(-1064,-10080,59)]:
        p[:, 0] = x + blend(span, span+22, np.abs(p[:, 1]-z)) * (p[:, 0]-x)
    y = PchipInterpolator(length, keys[:, 2])(v)
    y = np.where(p[:, 1]>-9497, 91.-(p[:, 1]+9420.)*.04, y)
    s = np.r_[0., np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    samples = np.linspace(0., s[-1], round(s[-1]/.83)+1)
    return np.stack([np.interp(samples, s, a) for a in (p[:, 0], p[:, 1], y)], axis=1)


def alpine_route():
    # The resort, saddle, and crown use compacted horizontal and vertical scales.
    keys=np.array([(-3875,-9800,115),(-3875,-9750,115),(-3860,-9710,119),
        (-3780,-9704,132),(-3745,-9670,141),(-3770,-9633,149),
        (-3690,-9600,164),(-3600,-9628,181),(-3522,-9610,194),
        (-3574,-9539,208),(-3489,-9517,222),(-3403,-9536,234),
        (-3342,-9490,246),(-3400,-9418,258),(-3379,-9367,271),
        (-3305,-9390,284),(-3252,-9332,293),(-3305,-9267,303),
        (-3284,-9222,311),(-3220,-9172,318)],float)
    dist=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(keys[:,:2],axis=0),axis=1))]
    t=np.linspace(0,dist[-1],round(dist[-1]/.79)+1)
    path=CubicSpline(dist,keys[:,:2])(t)
    path[:,0]=-3875+blend(0,26,path[:,1]+9748)*(path[:,0]+3875)
    return np.column_stack([path,PchipInterpolator(dist,keys[:,2])(t)])


def block(f, data):
    raw = zlib.compress(data, 9)
    f.write(struct.pack("<I",len(raw)))
    f.write(raw)


def bake():
    with (GAME/"assets/north_terrain.bin").open("rb") as file:
        file.seek(8*struct.unpack("<I",file.read(4))[0],1)
        grid = np.frombuffer(file.read(2049*2177*4),"<u2").reshape(2177,2049,2)[:,:,0]
        i, j = (X+7680)//4, (Z+11324)//4
        heights = grid[j:j+H//4+1,i:i+W//4+1]/128.
    line = route()
    alpine = alpine_route()
    lines = np.concatenate([line,alpine])
    tree = cKDTree(lines[:, :2])
    z,x = np.mgrid[Z:Z+H+1:4, X:X+W+1:4]
    d, nearest = tree.query(np.stack([x,z],axis=2))
    fraction = 1.-blend(4.6, np.where(z < -10143, 25., 33.), d)
    # A rounded alpine summit; nearby shoulders taper down to the lake.
    peak=np.hypot((x+3220)*.92,z+9172)
    dome=318.-.36*(np.hypot(peak,36.)-36.)+3.*np.cos(z*.044)*np.sin(x*.081)
    heights+=np.maximum(dome-heights,0.)*(1.-blend(360,508,peak))
    # Smooth interpolation between distant switchbacks avoids cliffs on short bends.
    from scipy.ndimage import gaussian_filter
    for scale,width in [(8,164.),(3,75.)]:
        adjustment=(lines[nearest,2]-heights)*(1.-blend(8,width,d))*(x<-2000)
        heights+=gaussian_filter(adjustment,scale)
    heights += (lines[nearest,2]-heights)*fraction
    lift=np.maximum(-2492.-x,0.)
    profile=108.+130.*np.minimum(lift/524.,1.)-5.*np.sin(np.pi*np.minimum(lift/524.,1.))
    slope=np.hypot(np.maximum(np.abs(x+2754)-262.,0.),np.maximum(np.abs(z+8912)-19.,0.))
    heights+=(profile-heights)*(1.-blend(0.,101.,slope))
    pads = [(-1032,-9420,84,78,91.,33),(-1024,-9680,68,60,96.,32),
            (-1064,-10080,64,60,110.,29),(-1224,-10300,13,11,141.,14),
            (-1120,-10520,19,18,226.,25),(-3968,-9904,172,148,115.,55),
            (-2400,-8912,108,98,108.,55),(-3016,-8912,23,18,238.,72),
            (-3220,-9172,17,15,318.,58)]
    for cx,cz,w,h,level,fade in pads:
        radius = np.hypot(np.maximum(np.abs(x-cx)-w,0),np.maximum(np.abs(z-cz)-h,0))
        plateau = (level-.04*(z-cz)) if cx==-1032 else level
        heights += (plateau-heights)*(1.-blend(0.,fade,radius))
    dx,dz=(x+3992)/82.,(z+9896)/54.
    a=np.arctan2(dz,dx)
    r=np.hypot(dx,dz)+.058*np.sin(3*a)+.043*np.cos(5*a)-.036*np.sin(2*a)
    heights-=2.3*(1.-blend(.78,1.10,r))
    u,v=x+1064,z+10080
    depth=np.maximum(1.-blend(.62,1.,np.hypot((u-19)/16,v/12)),(1.-blend(3.6,7.8,np.abs(v)))*(1.-blend(31,44,np.abs(u))))
    heights-=1.45*depth
    # An unbroken sight line to the village between the two pine-covered shoulders.
    edge=blend(10,40,z+10520)*(1.-blend(85,152,z+10520))*(1.-blend(20,57,np.abs(x+1120)))
    heights-=np.maximum(heights-(226.-(z+10520)*.33),0)*edge*blend(7,16,d)
    mask=np.zeros((H,W,2),dtype=np.uint8)
    for j in range(0,H,64):
        z,x=np.mgrid[Z+j:min(Z+H,Z+j+64),X:X+W]
        d,k=tree.query(np.stack([x,z],axis=2),distance_upper_bound=14.)
        lane=np.minimum(d,np.hypot(z+9680,np.maximum(np.abs(x+1024)-68.,0.)))
        blockout=1.-blend(4.7,6.1,d)
        for cx,cz,w,h,level,fade in pads:
            radius=np.hypot(np.maximum(np.abs(x-cx)-w,0),np.maximum(np.abs(z-cz)-h,0))
            blockout=np.maximum(blockout,1.-blend(0.,4.,radius))
        view=blend(7,20,z+10520)*(1.-blend(65,105,z+10520))*(1.-blend(10,35,np.abs(x+1120)))
        meadow=1.-blend(97.,133.,np.hypot((x+3220)*.86,z+9172)+6.*np.sin(z*.093)+5.*np.sin(x*.067))
        ski=1.-blend(11.,17.,np.hypot(np.maximum(np.abs(x+2754)-262.,0.),z+8912))
        blockout=np.maximum(np.maximum(blockout,view),np.maximum(ski,meadow))
        mask[j:j+64,:,0]=np.rint(np.clip(lane*20,0,255))
        mask[j:j+64,:,1]=np.rint(blockout*255.)
    with (GAME/"field/valley.bin").open("wb") as f:
        f.write(struct.pack("<4sI",b"VAL2",len(line)))
        f.write(line[:,:2].astype("<f4").tobytes())
        f.write(struct.pack("<I",len(alpine)))
        f.write(alpine[:,:2].astype("<f4").tobytes())
        print("Alpine trail metres",np.linalg.norm(np.diff(alpine[:,:2],axis=0),axis=1).sum())
        block(f,np.rint(heights*128.).astype("<u2").tobytes())
        block(f,mask.tobytes())
    print("trail metres",np.linalg.norm(np.diff(line[:,:2],axis=0),axis=1).sum(),"point count",len(line),"bounds",heights.shape)


if __name__=="__main__":
    bake()
