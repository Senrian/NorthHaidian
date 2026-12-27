"""Build Hanjingtang in the compressed layout of the playable park.

The three axes, seven bays and four felt pavilions are a walkable study, not
a survey. The eaves on the visitor panel are calculated in perspective from
the same axis/threshold as the foundations. Nothing is traced or sampled.

Historic structure  https://img.dpm.org.cn/Uploads/File/2020/03/27/u5e7db6f5d6c90.pdf
Original pedestals  https://news.sina.com.cn/c/2003-09-24/0911809953s.shtml
Conservation        https://wwj.beijing.gov.cn/bjww/362679/362680/482911/436382651/index.html
Beds and yurts      https://www.yuanmingyuanpark.cn/xw/202104/t20210420_4462502.html
New visitor panels  https://zyk.bjhd.gov.cn/jbdt/auto4569_51864/auto4569_58656/auto4569/auto4569/202604/t20260403_4810927.shtml
Spring appearance   https://www.beijing.gov.cn/fuwu/bmfw/sy/jrts/202604/t20260420_4597110.html

Run with Python, NumPy and SciPy. See ymy_hanjing.gd for the live peony beds.
"""
import numpy as np
import math, zlib, struct, time
import ymy_stone_bake as st
from ymy_stone_bake import (V, I, Rx, Ry, Rz, pi, cos, sin, sqrt, atan2,
    slab, shard, chain, emit, quads, hit, surface, revolution, unit, smooth)
from ymy_gallery_bake import prism, stock, region, patch, UP

rnd=st.rnd
LIME, SLATE, SOIL, BRICK, WEAVE, TILE, BAMBOO, STEEL, BRONZE, FELT, BLUE, GOLD, PINE, PARCHMENT, ROCK = range(15)
Y=.106
H=.712
HALL_X=[-12.42,-9.4,-5.86,-2.14,2.14,5.86,9.4,12.42]
HALL_Z=[-17.48,-15.67,-12.693,-9.424,-6.209,-4.556]

def stone(p,size,R=I,kind=SLATE,value=None,age=.232,wear=.012):
    slab(p,size,R,wear=wear,val=value if value else rnd(.709,.935),
         age=age,soil=kind,battered=min(wear*.33,.008))

def masonry(p,size,rot=I,kind=BRICK,value=None,age=None):
    """One brick, with separate upper chamfers and gently chipped arrises."""
    x,y,z=V(size)*.5
    w=rnd(.006,.012)
    v=V([[-x,-y,-z],[x,-y,-z],[x,-y,z],[-x,-y,z]])
    b=v.copy()
    b[:,1]=y-w
    a=b.copy()
    a[:,1]=y
    a[:,[0,2]]-=np.sign(a[:,[0,2]])*rnd(.48,1.56,(4,2))*w
    a+=rnd(-.002,.002,(4,3))
    q=np.vstack((v,b,a))@rot.T+V(p)
    f=V([[0,4,5,1],[1,5,6,2],[2,6,7,3],[3,7,4,0],
         [4,8,9,5],[5,9,10,6],[6,10,11,7],[7,11,8,4],[8,11,10,9]])
    quads(*[q[f[:,j]] for j in range(4)],value=value or rnd(.688,.960),
          age=age or rnd(.189,.658),soil=kind)

def wall_run(p,n,rows,angle=0.,depth=.22,unit=.424,ruin=False):
    """Stagger the stretchers and headers. End gaps retain the stepped bond."""
    rot=Ry(angle)
    rows=np.broadcast_to(rows,n)
    def at(x,y,z):return rot@V([x,y,z])+p
    x0=-.5*n*unit
    r=.108
    if not ruin:
        high=float(rows[0])*r
        prism(at(0.,.5*high,-.011),(unit*n,high-.017,depth-.008),rot,
              value=.636,age=.342,soil=SLATE)
    for i in range(int(max(rows))):
        odd=bool(i%2)
        for j in range(n+odd):
            if i>=rows[min(n-1,j)]:continue
            if odd and 0<j<n and i>=rows[j-1] and i>0:continue
            x=x0+unit*(j if odd else j+.5)
            span=unit
            if odd and j in (0,n):
                x+=.25*unit*(1 if j==0 else -1)
                span*=.5
            offset=.009 if ruin else .0021
            center=at(x,r*(i+.5),rnd(-offset,offset))
            R=rot@Ry(rnd(-.034,.034)) if ruin else rot
            masonry(center,(span-.007,r-rnd(.004,.008),depth),R)

def edge(a,b,wide,height,base,step,material=SLATE):
    d=V(b)-V(a)
    length=np.linalg.norm(d)
    n=max(1,int(length/step+.5))
    yaw=atan2(-d[2],d[0])
    for i in range(n):
        p=V(a)+d*(i+.5)/n+UP*base
        stone(p,(length/n-.008,height,wide),Ry(yaw),material,wear=.0119)

def stairs(center,rise,length,width,count,yaw=0.):
    R=Ry(yaw)
    def at(x,y,z):return R@V([x,y,z])+V(center)
    slope=atan2(rise,length)
    hit(at(0.,rise*.5-.031,length*.5-.04),(width,.156,np.hypot(rise,length)+.23),yaw,slope)
    for i in range(count):
        h=rise*(1.-i/count)
        d=length/count
        n=max(1,int(width/1.91))
        for j in range(n):
            x=width*((j+.5)/n-.5)
            stone(at(x,h*.5,d*(i+.5)),(width/n-.009,h+.008,d+.006),R,
                  LIME,age=.416,wear=.017)
            stone(at(x,h-.042,d*(i+.853)),(width/n-.013,.079,d*.341),R,
                  LIME,age=.338,wear=.009)
    for side in [-1.,1.]:
        p=at(side*(width*.5+.158),rise*.5+.031,length*.5-.018)
        stone(p,(.318,.217,math.hypot(rise,length)+.162),R@Rx(slope),LIME,wear=.023)
        for j in [0,1]:
            h=rise*(1-j)+.116
            stone(at(side*(width*.5+.158),h*.5,j*length),(.346,h,.279),R,SLATE,wear=.022)

def footing(x,z,h,s,age=.316,broken=False):
    # The shallow pad is set flush in the grey floor. There are no free-
    # standing classical columns or masonry capitals on this timber site.
    p=V([x,h,z])
    yaw=rnd(-.026,.026)
    side=.965*s
    stone(p+UP*.012,(side,.081,side),Ry(yaw),SLATE,age=age,wear=.016)
    if broken:
        shard(p+UP*.058,(.737*s,.089,.753*s),Ry(yaw),.885,age,LIME,.193)
        return
    stone(p+UP*.068,(.801*s,.078,.801*s),Ry(yaw),LIME,age=age,wear=.013)
    ring=revolution([(.091,.337),(.114,.325),(.142,.304),(.149,.267),(.151,.002)],18)
    ring[:,:,[0,2]]*=s
    ring+=rnd(-.0022,.0022,ring.shape)
    surface(ring,origin=p,value=rnd(.804,.94),age=age,soil=LIME)
    # Incised centre left by the base of the former timber post.
    ring=revolution([(.15,.218),(.151,.229),(.153,.246),(.15,.252)],20)
    ring[:,:,[0,2]]*=s
    surface(ring,origin=p,value=.632,age=.551,soil=SLATE)

def terrace(x0,x1,z0,z1,h):
    # The brick flank returns at the corner under a broad stone coping.
    mx=(x0+x1)*.5
    mz=(z0+z1)*.5
    x=x1-x0
    z=z1-z0
    prism((mx,h*.5-.061,mz),(x-.23,h+.014,z-.23),value=.649,age=.4,soil=BRICK)
    prism((mx,h-.092,mz),(x-.096,.093,z-.096),value=.716,age=.33,soil=SLATE)
    prism((mx,h-.026,mz),(x-.656,.051,z-.658),value=.931,age=.329,soil=WEAVE)
    hit((mx,h*.5-.014,mz),(x-.042,h+.029,z-.042))
    for s in [-1.,1.]:
        z2=mz+s*(z*.5-.182)
        x2=mx+s*(x*.5-.181)
        edge((x0,0,z2),(x1,0,z2),.371,.126,h-.061,1.417)
        edge((x2,0,z0+.367),(x2,0,z1-.367),.372,.121,h-.061,1.471)
        if s>0.:
            # Individual front-course stones are visible at eye level.
            n=int(x/.421+.5)
            wall_run(V([mx,Y-.014,z1-.139]),n,int((h-Y-.057)/.108+.5),unit=(x-.11)/n)
        if abs(mx)>10. and mx*s<0.:
            n=int(z/.41+.5)
            wall_run(V([x2+s*.039,Y-.014,mz]),n,int((h-Y-.057)/.108+.5),s*pi/2,unit=(z-.154)/n)

def limestone(p,size,yaw=0.,detail=16,eye=True):
    """Dual cells on a eroded karst ridge. A curved dissolution channel
    actually breaks through the rock so the beds stay visible behind it."""
    shape=np.array([detail,detail,detail-2])
    grid=np.mgrid[tuple(slice(0,n) for n in shape)].astype('f')
    grid=(grid/(shape[:,None,None,None]-1)-.5)*2.88
    x,y,z=grid
    s=rnd(0.,6.)
    xx=x+.139*y+.096*np.sin(4.*z+s)
    zz=z+.099*np.cos(4.3*y+1.3*s)
    d=(np.abs(xx)**2.4+np.abs(y)**2.36+np.abs(zz)**2.47)**.41-.949
    d+=.085*np.sin(5.71*y+.9*s+np.sin(3.67*x))+ .074*np.sin(5.3*xx+2.1*y+s)*np.cos(5.8*z-1.9*s)
    d+=.198*smooth(st.rng.normal(size=d.shape),.571)
    d+=.065*np.cos(4.9*y+6.*xx+s)*np.cos(6.7*zz-.67*s)
    if eye:
        hole=np.sqrt((x-.21*z-.074*np.cos(3.*y+s)-.111)**2+
            (y+.17*np.sin(3.71*z+s)-.136)**2)-.286
        d=np.maximum(d,-hole)
    d[[0,-1],:,:]=d[:,[0,-1],:]=d[:,:,[0,-1]]=1.
    gradient=unit(np.moveaxis(np.gradient(d),0,-1))
    # Put one vertex at the mean zero crossing of every occupied cell.
    vc=np.zeros((*d.shape,3),'f')
    weights=np.zeros_like(d)
    faces=[]
    for j in range(3):
        step=np.eye(3,dtype='int64')[j]
        u=np.roll(step,1)
        v=np.roll(step,2)
        cross=np.argwhere((d<0.)!=(np.roll(d,-1,axis=j)<0.))
        a,b=d[tuple(cross.T)],d[tuple((cross+step).T)]
        points=cross+step*(a/(a-b))[:,None]
        nbr=np.stack([cross,cross-u,cross-u-v,cross-v],axis=1)
        for slot in range(4):
            k=tuple(nbr[:,slot].T)
            vc[k]+=points
            weights[k]+=1.
        nbr[a>0.]=nbr[a>0.,::-1,:]
        faces.append(nbr)
    key=weights>0.
    vertices=vc[key]/weights[key,None]
    ids=np.zeros(d.shape,'i')
    ids[key]=np.arange(len(vertices))
    v=V(size)*(vertices/(shape-1)-.5)*1.44
    q=ids[tuple(np.concatenate(faces).transpose(2,0,1))]
    f=q[:,[0,1,2,0,2,3]].reshape(-1,3)
    rgb=.92+np.sin(v[:,1]*17.482+3.6*v[:,0])*.061
    n=gradient[tuple(vertices.round().astype('i').T)]
    ao=np.clip(.839+.19*n[:,1]+.113*v[:,1],.522,1.)
    emit(v@Ry(yaw).T+V(p),f,rgb,rnd(.233,.522),ROCK,ao)

def courtyard():
    region("HanjingHall")
    terrace(-13.82,13.82,-18.66,-3.293,H)
    # Broad central bay, narrower end bays. The paired side flights
    # are kept open to visitors, as is the entire stone axis.
    for x in [0.,-9.41,9.41]:
        stairs((x,Y,-3.294),H-Y,1.783,5.29 if x==0. else 2.234,5)
    stairs((0.,Y,-18.656),H-Y,1.816,3.765,5,pi)
    for j,x in enumerate(HALL_X):
        for k,z in enumerate(HALL_Z):
            footing(x,z,H,1.069 if j in (3,4) else .986,rnd(.217,.478),
                    (j,k) in ((0,1),(1,4),(6,5),(7,3)))
    for z in (-15.67,-6.211):
        for x0,x1 in zip(HALL_X[:-1],HALL_X[1:]):
            if x0<0.<x1:continue
            edge((x0+.485,0.,z),(x1-.485,0.,z),.226,.101,H+.024,1.73,LIME)
    for x in (-9.41,9.41):
        edge((x,0.,-15.67),(x,0.,-6.211),.156,.079,H+.018,1.096)
    # Narrow brass threshold survey markers where the visitors cross.
    for xx in [-1.,1.]:
        for z in (-5.714,-7.237):
            prism((xx*1.439,H+.006,z),(.583,.014,.312),value=.928,age=.138,soil=BRONZE)
            for k in range(6):
                prism((xx*1.439,H+.016,z-.093+k*.037),
                      (.418 if k>0 else .211,.009,.008),value=.681,age=.356,soil=GOLD)

    for side in [-1.,1.]:
        region("EastCourt" if side>0. else "WestCourt")
        cx=side*21.17
        floor=.496
        terrace(cx-3.818,cx+3.818,-13.814,3.337,floor)
        for z in (-9.116,-1.328):
            stairs((cx-3.818*side,Y,z),floor-Y,1.17,2.445,3,-side*pi/2)
        for j,x in enumerate([cx-2.796*side,cx+2.623*side]):
            for k,z in enumerate([-12.818,-9.683,-6.33,-3.177,-.643,2.269]):
                footing(x,z,floor,.887,rnd(.316,.566),(k+j+int(side))%4==0)
        # Short low returns, discontinuous along the outside elevation.
        for z,n in [(-11.263,8),(-7.196,9),(-1.643,13),(1.914,4)]:
            heights=st.rng.integers(1,4,n)+np.rint(5*np.sin(np.linspace(0.,pi,n))**1.46)
            heights=np.maximum(1,heights.astype(int)+int(rnd(-1.,1.4)))
            x=cx+3.211*side
            wall_run(V([x,floor,z]),n,heights,side*pi/2,.379,ruin=True)
            hit((x,floor+.311,z),(.402,.64,n*.424))
        for z in [-13.21,2.779]:
            n=14
            rows=np.array([1,1,2,1,2,3,4,5,4,5,6,5,4,3])
            if side<0.:rows=rows[::-1]
            wall_run(V([cx,floor,z]),n,rows,0.,.341,ruin=True)
            hit((cx,floor+.167,z),(5.917,.351,.368))
        # A few dislodged headers and mortared wall ends.
        for j in range(36):
            x=cx+side*rnd(2.318,3.101)
            z=rnd(-11.8,2.77)
            shard((x,floor+.048,z),(.312,.117,.134),Ry(rnd(0.,pi))@Rx(.108),
                  rnd(.662,.819),.489,BRICK,.377)

def paving():
    region("GardenPaths")
    prism((0.,.034,-.773),(63.76,.126,41.918),value=.864,age=.433,soil=TILE)
    hit((0.,.013,-.773),(63.7,.161,41.84))
    # Wide stone alleys are quieter than the diagonal brickwork of the
    # restored terrace. Narrow transverse seams continue the garden grid.
    for x in [-1.64,-.82,0.,.82,1.64]:
        edge((x,0.,-1.53),(x,0.,21.03),.816,.084,Y-.034,1.409,SLATE)
    for s in [-1.,1.]:
        for z in [5.77,6.593,7.417]:
            edge((s*2.077,0.,z),(s*29.,0.,z),.817,.096,Y-.037,1.217)
        for x in [s*2.151,s*11.439]:
            edge((x,0.,-1.547),(x,0.,5.297),.211,.126,Y-.045,1.014)
            edge((x,0.,7.912),(x,0.,17.646),.211,.126,Y-.045,1.014)
        for k in range(3):
            edge((s*(11.906+.604*k),0.,-1.437),(s*(11.906+.604*k),0.,5.144),.589,.081,Y-.026,1.036)
        for k in range(3):
            edge((s*(4.42+.629*k),0.,7.917),(s*(4.42+.629*k),0.,17.571),.617,.079,Y-.028,1.175)
        # Sapling poles tied with short rush bands around each peony bed.
        for left,right,z0,z1 in [(2.337,4.032,8.105,17.524),(6.061,11.237,8.105,17.524),(2.431,7.866,-.653,5.128),
                                  (13.613,15.616,-.833,4.892),(13.956,26.523,16.413,18.791)]:
            x0,x1=sorted([s*left,s*right])
            prism(((x0+x1)*.5,Y+.004,(z0+z1)*.5),(x1-x0,.054,z1-z0),
                  value=.779,age=.633,soil=SOIL)
            path=V([[x0,Y,z0],[x1,Y,z0],[x1,Y,z1],[x0,Y,z1]])
            for a,b in zip(path,np.roll(path,-1,axis=0)):
                d=b-a
                L=np.linalg.norm(d)
                axis=unit(d)
                right=unit(np.cross(UP,axis))
                n=int(L/1.15+.67)
                for y in [.162,.334]:
                    pts=a+np.linspace(-.042,L+.042,n*2+1)[:,None]*axis+UP*y
                    pts[:,1]+=rnd(-.013,.013,len(pts))
                    chain(pts,.022,right,6,soil=BAMBOO)
                for k in range(n):
                    p=a+d*k/n
                    q=p+UP*rnd(.411,.485)+right*rnd(-.025,.025)
                    chain([p-UP*.014,q],.026,right,7,soil=BAMBOO)
                    for y in [.152,.347]:
                        chain([p+UP*(y-.012),p+UP*(y+.012)],.032,right,7,value=.667,age=.463,soil=PINE)
            hit(((x0+x1)*.5,.339,(z0+z1)*.5),(x1-x0,.569,z1-z0))

def pavilion(cx,cz,angle,radius):
    # Felt walls bulge between the ribs. The blue brocade sweep is evaluated
    # across the whole conical roof in the textile shader.
    p=V([cx,Y,cz])
    R=Ry(angle)
    def at(x,y,z):return R@V([x,y,z])+p
    def felt(profile,n=84,kind=FELT,wrinkles=True):
        ring=revolution(profile,n)
        phi=np.arange(n)*2*pi/n
        if wrinkles:
            y=ring[:,:,1]
            w=.027*np.sin(phi*21.+.43*y)+.016*np.cos(phi*9.+y*1.983)
            w+=.014*np.sin(phi*33.-y*8.33)*np.sin(y*4.13)
            ring[:,:,0]+=np.cos(phi)*w
            ring[:,:,2]+=np.sin(phi)*w
            ring[:,:,1]+=np.sin(phi*7.+.821*y)*.0082
        surface(ring,angle=R,origin=p,value=.922,age=.294,soil=kind)
    r=radius
    felt([(0.,r+.391),(.057,r+.397),(.094,r+.384),(.118,r+.366),(.128,.001)],48,SLATE,False)
    # Weighted linen hem with sewn ties, lower blue band and eave roll.
    felt([(.115,r+.023),(.136,r+.031),(.198,r+.012),(.238,r+.009),
          (.316,r),(.434,r-.019),(.707,r-.072),(.991,r-.121),
          (1.238,r-.142),(1.527,r-.176),(1.766,r-.198),(1.844,r-.201)])
    felt([(.247,r+.013),(.254,r+.026),(.383,r+.014),(.395,r-.009)],kind=BLUE)
    felt([(1.743,r-.241),(1.762,r-.114),(1.804,r-.09),(1.873,r-.116),
          (1.883,r-.18)],kind=BLUE)
    felt([(1.861,r-.126),(1.913,r-.205),(2.014,r-.418),(2.136,r-.668),
          (2.281,r-.968),(2.412,r-1.233),(2.585,r-1.617),(2.706,r-1.878),
          (2.852,r-2.171),(2.892,r-2.261)])
    felt([(2.823,r-2.093),(2.866,r-2.164),(2.911,r-2.225)],kind=BLUE)
    felt([(2.887,r-2.214),(2.968,(r-2.214)*.772),(3.029,(r-2.214)*.44),
          (3.048,.132),(3.051,.001)],54,STEEL)
    # Utility poles, woven knots and the timber lattice at the front.
    for j in range(16):
        a=j*2*pi/16.
        if abs(cos(a))<.367 and sin(a)>0.: continue
        points=[]
        for y,d in [(.129,.038),(.572,-.02),(1.081,-.084),(1.795,-.151)]:
            points.append(at(cos(a)*(r+d),y,sin(a)*(r+d)))
        chain(points,.007,r*V([sin(a),0.,-cos(a)]),4,value=.697,age=.424,soil=FELT)
    def wood(x,y,z,w,h,d,kind=BAMBOO,tone=.928):
        prism(at(x,y,z),(w,h,d),R,value=tone,age=.393,soil=kind)
    front=r-.054
    wood(0.,.951,front,1.855,1.683,.323,PINE,.764)
    for x in [-.892,.892]:wood(x,.957,front+.173,.086,1.671,.147)
    for y in [.16,.298,.743,1.729]:wood(0.,y,front+.189,1.823,.072,.116)
    for j in range(4):
        x=.422*(j-1.5)
        wood(x,1.237,front+.171,.371,.921,.055,STEEL,.485)
        wood(x,.498,front+.184,.347,.365,.053,BAMBOO,.869)
        for sign in [-1.,1.]:
            wood(x+sign*.193,.943,front+.215,.048,1.557,.063)
            for k in range(-4,5):
                cy=1.232+k*.147
                lo=max(-.187,(.778-cy) if sign>0 else (cy-1.681))
                hi=min(.187,(1.681-cy) if sign>0 else (cy-.778))
                if hi<lo+.011:continue
                stock(at(x+lo,cy+lo*sign,front+.216),at(x+hi,cy+hi*sign,front+.216),
                      .027,.02,value=.961,age=.218,soil=BAMBOO)
            wood(x+sign*.123,.497,front+.224,.019,.27,.018,GOLD)
        for y in [.363,.639]:wood(x,y,front+.224,.257,.019,.018,GOLD)
    for j in range(10):
        a=j*pi/5.
        pt=p+V([sin(a),0.,cos(a)])*(r-.243)
        hit(pt+UP*.914,(2.*r*sin(pi/10.)+.094,1.846,.342),a)

def garden():
    region("FeltCourts")
    for side in [-1.,1.]:
        pavilion(side*16.94,12.041,-side*1.9,2.914)
        pavilion(side*24.14,12.219,-side*.583,3.095)
    region("LakeLimestone")
    for x,z,w,h,t in [
        (-8.89,13.461,1.544,1.907,1.183),(-7.941,13.47,1.761,.936,1.394),
        (-9.457,12.938,1.062,1.17,1.227),(6.387,11.294,1.211,1.56,1.171),
        (5.78,11.77,1.133,.947,.889),(-6.611,2.427,1.758,1.815,1.632),
        (-4.884,2.48,2.075,1.047,1.57),(5.138,.944,1.512,1.216,1.278),
        (14.186,1.927,1.34,2.121,1.398),(14.967,1.44,1.179,1.273,1.334),
        (-14.826,2.49,1.403,1.667,.926),(-13.845,2.398,1.777,.981,1.296)]:
        limestone((x,.12+h*.429,z),(w,h,t),rnd(-.52,.63),17,h>1.212)
    # A weathered Taihu rockery mound frames the former northern court.
    for side in [-1.,1.]:
        for j in range(12):
            x=side*(4.711+1.64*j+rnd(-.35,.32))
            z=-20.398+rnd(-.129,.126)
            h=.934+1.82*(.5+.5*sin(2.132*side+.826*j))**2
            limestone((x,h*.442,z),(rnd(1.815,2.544),h,1.817),rnd(-.64,.634),13,j%3==1)
        hit((side*13.828,.512,-20.497),(20.64,1.124,1.49))
        for j in range(9):
            x=(28.79+rnd(-.6,.457))*side
            z=-14.94+j*1.62
            h=.413+1.91*rnd(.29,1.)
            limestone((x,h*.446,z),(1.679,h,1.963),rnd(-.546,.48),12,j%3==0)
        hit((side*28.789,.519,-8.288),(1.716,1.092,14.41))

# The plaque and proposed viewpoint use the same plane as the projected roof.
FRAME=V([1.573,0.,18.77])
YAW=atan2(FRAME[0],FRAME[2]+4.556)
AX=Ry(YAW)
EYE=FRAME+AX@V([0.,1.728,1.328])
def signs():
    region("VisitorPanels")
    # Named stone at the existing southern junction.
    px,pz=-8.50,22.807
    limestone((px,.391,pz),(1.932,1.01,1.214),.089,18,False)
    stone((px,.726,pz),(1.371,.247,.843),kind=SLATE,wear=.038)
    stone((px,1.431,pz),(.927,1.216,.337),kind=LIME,wear=.067)
    stone((px,2.044,pz),(1.005,.121,.392),kind=LIME,wear=.035)
    hit((px,1.022,pz),(1.066,2.112,.583))
    # Hinged bronze explanation scroll, angled for reading on the approach.
    p=V([-3.427,.874,-.464])
    r=Rx(-.767)
    for q in [-.48,.48]:
        prism(p+[q,-.378,-.037],(.073,.803,.073),value=.773,age=.532,soil=BRONZE)
        prism(p+[q,-.761,-.037],(.212,.083,.397),value=.803,age=.43,soil=BRONZE)
    stone(p,(1.597,.927,.079),r,BRONZE,wear=.021)
    prism(p+r@[0.,.0,.047],(1.501,.838,.017),r,value=.876,age=.139,soil=PARCHMENT)
    for s in [-1.,1.]:
        ring=revolution([(-.512,.001),(-.509,.031),(-.466,.034),(-.467,.061),
                         (-.417,.058),(.413,.057),(.465,.059),(.467,.032),
                         (.504,.032),(.506,.001)],14)
        surface(ring,r,p+r@[s*.748,0.,.068],value=.931,age=.163,soil=BRONZE)
    hit(p-UP*.241,(1.592,.939,.539))
    # Lacquered frame, powder-coated feet, two planes of inset rubber beading.
    def box(q,d,kind,value):
        prism(FRAME+AX@q,d,AX,value=value,age=.182,soil=kind)
    for s in (-1.,1.):
        box([s*1.036,1.338,0.],[.117,2.466,.113],STEEL,.923)
        box([s*1.036,.159,0.],[.276,.125,.531],BRONZE,.824)
        box([s*1.036,.282,0.],[.173,.144,.166],BRONZE,.771)
        box([s*.974,1.856,0.],[.026,1.411,.067],PINE,.664)
        for y in [1.154,2.553]:
            box([s*1.036,y,.061],[.059,.051,.017],BRONZE,.936)
    for y in [1.114,2.584]:
        box([0.,y,0.],[2.048,.074,.093],STEEL,.934)
    hit(FRAME+UP*1.353,[2.151,2.57,.157],YAW)

def projection():
    """Signed distance to projected lines, evaluated offline in a 2k mask.
    In use the player looks through this pane from EYE at the actual terrace.
    No screen-space overlay or image of the site is used."""
    w,h=2048,1472
    mask=np.zeros((h,w),dtype=np.float32)
    def project(point):
        p=(V(point)-EYE)@AX
        uv=p[:2]*(-1.328/p[2])+V([0.,EYE[1]])
        return V([(.5+uv[0]/1.934)*w,(.5-(uv[1]-1.856)/1.411)*h])
    def draw(points,weight=1.78,opacity=1.):
        pts=np.stack([project(p) for p in points])
        for a,b in zip(pts[:-1],pts[1:]):
            low=np.maximum(0,np.floor(np.minimum(a,b)-weight-1).astype('i'))
            high=np.minimum([w,h],np.ceil(np.maximum(a,b)+weight+1).astype('i'))
            if np.any(high<=low):continue
            x0,y0=low
            x1,y1=high
            y,x=np.ogrid[y0:y1,x0:x1]
            d=b-a
            k=np.clip(((x-a[0])*d[0]+(y-a[1])*d[1])/max(.0001,np.dot(d,d)),0.,1.)
            delta=np.hypot(x-a[0]-d[0]*k,y-a[1]-d[1]*k)
            field=np.clip(.5*weight+.541-delta,0.,1.)*opacity
            target=mask[y0:y1,x0:x1]
            np.maximum(target,field,out=target)
    def line(a,b,th=2.,alpha=1.):draw([a,b],th,alpha)
    def outline(x0,y0,x1,y1,z,th=1.89):
        draw([(x0,y0,z),(x1,y0,z),(x1,y1,z),(x0,y1,z),(x0,y0,z)],th)
    def beam(x0,x1,y,z,th=2.):line([x0,y,z],[x1,y,z],th)
    # Step edges and the seven bays in perspective.
    Z=HALL_Z[-1]
    for s in [-1.,1.]:
        beam(s*2.917,s*13.821,Y,-3.297,2.8)
        beam(s*2.917,s*13.821,H,-3.297,2.72)
        line([s*13.82,Y,-3.295],[s*13.82,H,-3.295])
        for dx in [2.64,2.981]:
            line([s*dx,Y,-1.502],[s*dx,H,-3.293],2.431)
    for j in range(6):beam(-2.636,2.636,Y+j*(H-Y)*.2,-1.507-j*.357,1.774)
    for x in HALL_X:
        outline(x-.207,H+.124,x+.207,4.815,Z,2.256)
        for y,d in [(H,.401),(H+.103,.37),(4.75,.274),(4.905,.471),(5.061,.598)]:
            outline(x-d,y,x+d,y+.088,Z,1.423)
        for s in [-1.,1.]:
            draw([[x+s*.217,4.261,Z],[x+s*.419,4.512,Z],[x+s*.784,4.661,Z],
                  [x+s*.892,4.741,Z]],1.859)
    for x0,x1 in zip(HALL_X[:-1],HALL_X[1:]):
        # A parapet of lattice doors beneath the horizontal transom.
        y0=H+.249
        y1=3.914
        dz=Z-.295
        outline(x0+.31,y0,x1-.31,y1,dz)
        outline(x0+.337,4.022,x1-.337,4.317,dz,1.139)
        count=6 if x0<0.<x1 else 4
        bars=np.linspace(x0+.326,x1-.326,count+1)
        for x in bars:
            line([x,y0,dz],[x,y1,dz],1.428)
        for a,b in zip(bars[:-1],bars[1:]):
            outline(a+.063,y0+.153,b-.063,1.873,dz,1.594)
            outline(a+.112,y0+.303,b-.112,1.744,dz,1.048)
            outline(a+.071,2.09,b-.071,y1-.079,dz,1.322)
            for k in range(6):
                y=2.325+k*.253
                beam(a+.076,b-.076,y,dz,.911)
            for x in [a*.693+b*.307,a*.302+b*.698]:
                line([x,2.106,dz],[x,y1-.092,dz],.963)
    for y,th in [(4.672,1.6),(4.714,1.52),(5.157,2.3),(5.249,1.3)]:
        beam(-12.706,12.706,y,Z,th)

    for x in HALL_X:
        for t in [-.384,0.,.384]:
            draw([(x+t-.063,5.191,Z),(x+t-.082,5.303,Z+.297),
                  (x+1.418*t,5.388,Z+.676),(x+1.613*t,5.481,-3.482)],1.873)
            draw([(x*.916+t,8.151,-5.072),(x*.916+t*1.231,8.279,-4.447)],1.763)
    beam(-12.644,12.644,5.382,-3.79,1.817)
    def roof(base,bottom,top,corner,ridge,edge,back,tiles,high):
        # Curved Chinese eave profile in elevation. Edge projection follows
        # the flying corner horizontally and rises again under the ridge.
        def roof_pt(f,t,drop=.0):
            u=abs(f)
            tip=max(0.,u-.645)/.355
            x=f*(corner+t*(ridge-corner))
            z=edge+t*(back-edge)-.538*u**6
            y=base+bottom+t*(top-bottom)*(t*.367+.633)+tip**2*(.64-.378*t)+drop
            return [x,y,z]
        for k in range(tiles+1):
            f=k*2./tiles-1.
            pts=[roof_pt(f,q) for q in np.linspace(0.,1.,8)]
            draw(pts,1.11 if k%4 else 1.616,.93)
        for t,drop,th in [(0.,0.,2.92),(0.,-.103,1.25),(0.,-.189,2.06),
                          (.076,.0,1.231),(1.,.0,2.187),(1.,.136,2.178)]:
            draw([roof_pt(f,t,drop) for f in np.linspace(-1.,1.,96)],th)
        for sign in [-1.,1.]:
            draw([roof_pt(sign,t,.061) for t in np.linspace(0.,1.,16)],2.461)
            for j in range(5):
                u=.143+j*.123
                x,y,z=roof_pt(sign,u,.143)
                draw([(x-sign*.119,y-.077,z),(x-sign*.115,y+.002,z),
                      (x-sign*.076,y+.101,z),(x-sign*.018,y+.122,z),
                      (x+sign*.084,y+.057,z),(x+sign*.099,y+.151,z),
                      (x+sign*.161,y+.211,z),(x+sign*.215,y+.174,z),
                      (x+sign*.149,y+.103,z),(x+sign*.096,y-.034,z),
                      (x-sign*.046,y-.043,z)],1.627)
            if high:
                x,y,z=roof_pt(sign,1.,.147)
                draw([(x-sign*.331,y,z),(x-sign*.24,y+.412,z),(x-sign*.16,y+.533,z),
                      (x,y+.357,z),(x+sign*.144,y+.589,z),(x+sign*.314,y+.641,z),
                      (x+sign*.168,y+.268,z),(x+sign*.265,y,z),(x,y,z)],2.79)
    roof(0.,5.622,6.951,14.681,11.761,-3.137,-5.112,142,False)
    for y in [7.127,7.209,7.902,7.971,8.184]:
        beam(-11.676,11.676,y,-5.141,2.02)
    for x in np.linspace(-11.581,11.581,8):outline(x-.129,7.136,x+.129,8.219,-5.124,1.412)
    outline(-.571,7.102,.571,8.267,-5.123)
    outline(-.467,7.189,.467,8.138,-5.123,1.244)
    roof(0.,8.387,13.314,13.132,8.991,-4.24,-9.808,136,True)
    result=np.ascontiguousarray(np.rint(mask*255.),dtype='uint8')
    target=st.P.with_name('ymy_hanjing_view.bin')
    target.write_bytes(struct.pack('<II',w,h)+zlib.compress(result.tobytes(),7))

def main():
    start=time.perf_counter()
    st.rng.bit_generator.state=np.random.default_rng(175917).bit_generator.state
    paving()
    courtyard()
    garden()
    signs()
    projection()
    st.write(st.P.with_name("ymy_hanjing.bin"))
    print("Hanjing",round(time.perf_counter()-start,3),"seconds")
    print("frame yaw",YAW,"eye",EYE)
if __name__=="__main__":
    main()
