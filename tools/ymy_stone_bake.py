"""Build the original sculptures for the three connected Xiyanglou ruins.
Run with Python 3.12, NumPy and SciPy. No photographs are sampled or shipped.
The contours, scrolls and reliefs are carved analytically in elevation space,
then triangulated, closed, bevelled and given a separate eroded back surface.

Visual references, including viewing directions:
https://www.yuanmingyuanpark.cn/ts/tjj/202005/t20200514_4404369.html
https://www.yuanmingyuanpark.cn/ts/tjj/202005/t20200514_4404370.html
https://touch.travel.qunar.com/comment/6003483?bd_source=webapp_hotel
https://www.visitbeijing.com.cn/article/47QsvuY9L2D
https://m.bjnews.com.cn/detail/159539148115728.html
https://www.visitbeijing.com.cn/article/47Qq9BPjVFl
https://www.beijing.gov.cn/renwen/sy/whkb/202007/t20200723_1956970.html
"""
from pathlib import Path
from collections import defaultdict
import math, struct, zlib, time
import numpy as np
from scipy.ndimage import gaussian_filter as smooth, distance_transform_edt as dist
from scipy.spatial import Delaunay, ConvexHull
from scipy.interpolate import CubicSpline
from math import cos, sin, pi, sqrt, atan2
P = Path(__file__).resolve().parents[1] / 'game' / 'scripts' / 'ymy_stone.bin'
rng = np.random.default_rng(175906)
rnd = rng.uniform
V = np.asarray
groups = defaultdict(list)
boxes = []
group = 'Fountain'
I = np.eye(3)
def Rx(a):
    return V([[1,0,0],[0,cos(a),-sin(a)],[0,sin(a),cos(a)]])
def Ry(a):
    return V([[cos(a),0,sin(a)],[0,1,0],[-sin(a),0,cos(a)]])
def Rz(a):
    return V([[cos(a),-sin(a),0],[sin(a),cos(a),0],[0,0,1]])
def unit(a):
    return a / np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1.e-11)
def hit(p,size,yaw=0.,pitch=0.):
    boxes.append([*p,*size,yaw,pitch])
def emit(vertices,faces,value=.88,age=.12,soil=0.,occlusion=1.,normal=None):
    # Age, sediment and ambient light are carried in UV/UV2 to avoid vertex colour gamma.
    v = np.asarray(vertices,dtype=np.float32).reshape((-1,3))
    f = np.asarray(faces,dtype=np.int32).reshape((-1,3))
    if not len(f):return
    if normal is None:
        normal = np.zeros_like(v)
        s = unit(np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]))
        for j in range(3):np.add.at(normal,f[:,j],s)
        normal = unit(normal)
    uv = np.empty((len(v),4),np.float32)
    for j,k in enumerate([value,age,soil,occlusion]):uv[:,j]=k
    groups[group].append((v,normal,uv,f))
def quads(a,b,c,d,**kwargs):
    v = np.stack([a,b,c,d],axis=1)
    f = np.arange(v.shape[0]*4).reshape(-1,4)[:,[0,1,2,0,2,3]]
    emit(v,f,**kwargs)
def revolution(points,n=16):
    # Rings around Y, starting on +X and winding towards +Z.
    p = V(points)
    j = np.arange(n)*2*pi/n
    u = np.column_stack([np.cos(j),np.zeros(n),np.sin(j)])
    return u[None,:,:]*p[:,1,None,None]+V([0,1,0])*p[:,0,None,None]
def surface(p,angle=I,origin=(0,0,0),flat=False,**kwargs):
    p=V(p)@angle.T+V(origin)
    m,n,_=p.shape
    if flat:
        quads(p[:-1].reshape(-1,3),p[1:].reshape(-1,3),np.roll(p[1:],-1,axis=1).reshape(-1,3),np.roll(p[:-1],-1,axis=1).reshape(-1,3),**kwargs)
        return
    a=np.arange(n*(m-1)).reshape(-1,n)
    b=np.roll(a,-1,axis=1)
    f=np.stack([a,a+n,b+n,a,b+n,b],axis=-1)
    emit(p,f,**kwargs)
def slab(p,size,rot=I,wear=.027,val=None,age=.22,soil=0.,hitbox=False,battered=0.,yaw=0.):
    # Eight individually spalled arrises with undercut top and bottom edges.
    if val is None:val=rnd(.727,.906)
    x,y,z=V(size)*.5
    w=min(wear,y*.604,min(x,z)*.221)
    corners=V([[-x,-z],[x,-z],[x,z],[-x,z]])
    rings=[]
    cut=rnd(.42,1.68,(4,2))*w
    drift=rnd(-1.,1.,(4,3))*min(battered,.218*min(x,z),.49*y)
    for k in range(4):
        q=corners.copy()
        if k in (0,3):q-=np.sign(q)*w*rnd(.64,1.32,(4,2))
        h=np.repeat(q,2,axis=0)
        h[::2,1]-=np.sign(q[:,1])*cut[:,1]
        h[1::2,0]-=np.sign(q[:,0])*cut[:,0]
        # The incoming and outgoing edges of the second and fourth corner
        # are reversed in the alternating x/z construction above. Continuous
        # winding is essential for both the coping and its two long faces.
        h=h[[0,1,3,2,4,5,7,6]]
        height=np.ones(8)*(-y if k<2 else y)
        if k in (1,2):height+=w*rnd(.62,1.32,8)*(1 if k==1 else -1)
        rings.append(np.column_stack([h[:,0],height,h[:,1]])+np.repeat(drift,2,axis=0)*k/3.)
    q=V(rings)@rot.T+p
    surface(q,flat=True,value=val,age=age,soil=soil)
    for level in [0,3]:
        # A centre fan keeps the narrow, weathered corners from contributing
        # their local normal to an entire diagonal across the walking face.
        cap=np.vstack([q[level],q[level].mean(axis=0)])
        f=np.array([[8,j,(j+1)%8] for j in range(8)])
        emit(cap,f if level==0 else f[:,::-1],val,age,soil)
    if hitbox:hit(p,size,yaw)
def shard(p,size,rot=I,val=None,age=.32,soil=0.,fracture=.31):
    # Fracture surfaces stay planar while the bedding plane survives.
    if val is None:val=rnd(.592,.855)
    q=rnd(-1.,1.,(36,3))
    q/=np.abs(q).max(axis=1)[:,None]
    q=np.vstack((q,np.indices((2,2,2)).reshape(3,-1).T*2.-1.))
    q*=rnd(1.-fracture,1.,(len(q),3))
    q=q[unit(V([rnd(-1.,1.),rnd(.3,1.),rnd(-1.,1.)]))@q.T<1.21]
    q=(q*(V(size)*.5))@rot.T+V(p)
    hull=ConvexHull(q)
    f=hull.simplices.copy()
    n=np.cross(q[f[:,1]]-q[f[:,0]],q[f[:,2]]-q[f[:,0]])
    flip=np.einsum('ij,ij->i',n,hull.equations[:,:3])<0
    f[flip]=f[flip,::-1]
    # Hard creases, but soften the lighting of the smaller fracture facets.
    n=np.repeat(hull.equations[:,:3],3,axis=0)
    vert=q[f.ravel()]
    normals=unit(n+.15*unit(vert-vert.mean(axis=0)))
    emit(vert,np.arange(len(vert)),val,age,soil,normal=normals)
def chain(points,r,ref=(0,0,1),sides=6,scale=1.,value=.858,age=.143,soil=0.):
    points=V(points)
    tangent=unit(np.gradient(points,axis=0))
    v=unit(np.cross(tangent,ref))
    w=unit(np.cross(v,tangent))
    a=np.arange(sides)*2*pi/sides
    loop=(v[:,None,:]*np.cos(a)[None,:,None]+w[:,None,:]*np.sin(a)[None,:,None]*scale)
    surface(points[:,None,:]+loop*np.broadcast_to(r,len(points))[:,None,None],value=value,age=age,soil=soil)
def relief_noise(shape,amount,span):
    a=smooth(rng.normal(size=shape).astype('f'),span)
    return a*(amount/np.std(a))
def curve(ctrl,n=110):
    p=V(ctrl)
    l=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
    return CubicSpline(l,p,bc_type='natural')(np.linspace(0.,l[-1],n))
class Panel:
    """A sculptor's tracery board in local XY. Depth and profile are independent."""
    def __init__(self,bounds,step=.72):
        x0,y0,x1,y1=bounds
        self.step=step
        self.x0=x0
        self.y0=y0
        self.y,self.x=np.mgrid[y0:y1:step,x0:x1:step].astype('f')
        self.z=np.zeros_like(self.x)
        self.mask=np.zeros_like(self.x,dtype=bool)
        self.rough=np.zeros_like(self.x)
        self.shade=np.ones_like(self.x)
        self.value=np.ones_like(self.x)
    def cut(self,path,width,amount,profile=None,spacing=1.):
        # Raised half-round reeds, cyma profiles, tapering leaves and V-cuts.
        path=V(path)
        if len(path)<2:return
        l=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(path[:,:2],axis=0),axis=1))]
        if l[-1]<.01:return
        ss=self.step
        xs=np.linspace(0,l[-1],int(l[-1]/(.44*ss))+2)
        samples=np.column_stack([np.interp(xs,l,k) for k in path.T])
        w=width*(max(samples[:,2]) if samples.shape[1]>2 else 1.)
        cy,cx=self.x.shape
        x0=max(0,int((samples[:,0].min()-w-self.x0)/ss)-2)
        y0=max(0,int((samples[:,1].min()-w-self.y0)/ss)-2)
        x1=min(cx,int((samples[:,0].max()+w-self.x0)/ss)+3)
        y1=min(cy,int((samples[:,1].max()+w-self.y0)/ss)+3)
        if x1<=x0 or y1<=y0:return
        region=np.s_[y0:y1,x0:x1]
        a=np.ones((y1-y0,x1-x0),np.int32)
        pos=np.rint((samples[:,:2]-(self.x0,self.y0))/ss).astype(int)-(x0,y0)
        idx=(pos[:,0]>=0)&(pos[:,0]<x1-x0)&(pos[:,1]>=0)&(pos[:,1]<y1-y0)
        a[pos[idx,1],pos[idx,0]]=-np.arange(len(pos))[idx]
        d,ii=dist(a>0,return_indices=True)
        ids=-a[ii[0],ii[1]].clip(max=0)
        # Refine the quantised EDT distances using actual subpixel positions.
        d=np.hypot(self.x[region]-samples[ids,0],self.y[region]-samples[ids,1])
        factor=samples[ids,2].clip(.04,2.) if samples.shape[1]>2 else 1.
        t=(d/(width*factor)).clip(0.,1.)
        if profile is not None:u=np.interp(t,profile[0],profile[1])
        else:u=np.sqrt(1.-t*t)
        self.z[region]+=amount*u*factor**.6
        self.shade[region]*=1.-.18*np.exp(-((t-.918)/.126)**2)*(t<.999)
    def flourish(self,p,w,d):
        self.cut(curve(p,44),w,d)
    def bud(self,p,r,d):
        self.cut([(p[0]-.05,p[1]),(p[0]+.05,p[1])],r,d)
    def petal(self,a,b,c,w,d):
        path=curve([a,b,c],22)
        t=np.linspace(0.,pi,len(path))
        self.cut(np.column_stack([path,.086+.91*np.sin(t)**.59]),w,d)
        self.cut(path[4:-2],w*.143,-d*.402)
    def fracture(self,p,w=1.,depth=1.7):
        self.cut(p,w,-depth)
        self.cut(p,w*.39,-depth*1.1)
    def make(self,origin,scale,back,rot=I,wear=1.,res=2,detail=.3,material=.88,age=.18):
        s=self.step
        m=self.mask.copy()
        # A true broken edge: salt loss follows both short and long wavelengths.
        rag=(relief_noise(m.shape,.27,1.)+relief_noise(m.shape,.37,3.6))*wear*(1.+self.rough)
        radius=(dist(m)-dist(~m))*s+rag
        m=radius>0.
        inward=dist(m)*s
        height=self.z.copy()+rag*.138
        height-=np.maximum(2.26-inward,0.)*.83
        height+=self.rough*relief_noise(m.shape,.337,1.21)
        shade=self.shade.copy()
        for kernel,factor in [(1.44,.17),(5.81,.076),(13.67,.028)]:
            shade*=np.exp(np.clip((height-smooth(height,kernel))*factor,-.46,.051))
        shade=np.clip(shade,.313,1.047)
        dy,dx=np.gradient(smooth(height,.88),s)
        # Dense edges and ornament, broad cells on flat, uncut areas.
        i,j=np.indices(m.shape)
        fine=(inward<=2.2*s)|(np.hypot(dx,dy)>detail)
        pick=m&((fine&((i%res==0)&(j%res==0)))|((i%(res*3)==0)&(j%(res*3)==0))|(inward<=1.01*s))
        xy=np.column_stack((self.x[pick],self.y[pick])).astype(float)
        xy+=rnd(-.116,.116,xy.shape)*s
        tri=Delaunay(xy).simplices
        test=(xy-self.x0)/s
        test[:,1]=(xy[:,1]-self.y0)/s
        centroid=np.rint(test[tri].mean(axis=1)).astype(int)
        tri=tri[m[centroid[:,1],centroid[:,0]]]
        sides=np.concatenate((tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]))
        keys=np.min(sides,axis=1).astype('int64')*len(xy)+np.max(sides,axis=1)
        _,index,count=np.unique(keys,return_index=True,return_counts=True)
        edges=sides[index[count==1]]
        front=np.column_stack((xy,height[pick]))
        # Wall and back use a separate triangulation so the face has a sharp rim.
        normals=np.column_stack((-dx[pick],-dy[pick],np.ones(len(xy))))
        val=self.value[pick]*material
        emit((front*scale)@rot.T+origin,tri,val,age+self.rough[pick]*.12,0.,shade[pick],unit(normals)@rot.T)
        edge=np.unique(edges.ravel())
        inverse=np.zeros(len(xy),np.int32)
        inverse[edge]=np.arange(len(edge))
        rear=front[edge].copy()
        rear[:,2]=back+np.sin(rear[:,0]*.237)*.21+np.cos(rear[:,1]*.13)*.244
        a,b=edges.T
        # The soffit is smoothed only along the perimeter. This suppresses
        # sampling steps while preserving the sharp front and back arrises.
        n=len(edge)
        ax,bx=inverse[a],inverse[b]
        normals=np.zeros_like(rear)
        tangent=rear[bx]-rear[ax]
        tangent[:,2]=0
        perpendicular=np.cross(tangent,[0,0,1])
        for k in [ax,bx]:np.add.at(normals,k,perpendicular)
        normals=unit(normals)
        for _ in range(9):
            v=normals.copy()
            np.add.at(v,ax,normals[bx]);np.add.at(v,bx,normals[ax])
            normals=unit(v)
        side=np.vstack((front[edge],rear))
        qu=np.stack([bx,ax,n+ax,bx,n+ax,n+bx],axis=1)
        emit((side*scale)@rot.T+origin,qu,material*.932,age+.159,normal=np.vstack((normals,normals))@rot.T)
        f=Delaunay(rear[:,:2]).simplices
        test=np.rint((rear[f,:2].mean(axis=1)-(self.x0,self.y0))/s).astype(int)
        f=f[m[test[:,1],test[:,0]]]
        emit((rear*scale)@rot.T+origin,f[:,::-1],material*.92,age+.172)

# The sculpture has a broken left member, not a matched pair of columns.
# Each panel uses its own depth and silhouette. Units of the front elevation are 20 mm.
B = 1.125
S = .01995

def leaf_scroll(board,center,size=1.,direction=1):
    def q(x,y):return (center[0]+x*size*direction,center[1]+y*size)
    board.flourish([q(0,-15),q(4,-7),q(3,2),q(0,11),q(2,15)],1.37*size,1.83*size)
    for a,b,c,r in [((1,-7),(8,-7),(12,-2),3.6),((0,-8),(-4,-2),(-8,-1),2.71),
                    ((3,-4),(8,1),(10,7),2.63),((1,1),(-2,6),(-7,7),3.27),
                    ((2,6),(5,11),(5,16),2.6),((1,6),(-4,11),(-3,17),2.2)]:
        board.petal(q(*a),q(*b),q(*c),r*size,2.48*size)
    board.bud(q(2,-12),2.41*size,2.37*size)

def shield(board,x,y,k):
    def leaf(s,a,b,c,w):
        board.petal((x+s*a[0]*k,y+a[1]*k),(x+s*b[0]*k,y+b[1]*k),(x+s*c[0]*k,y+c[1]*k),w*k,2.47*k)
    a=np.linspace(0.,2*pi,71)
    board.cut(np.column_stack([x+8.62*k*np.cos(a),y+6.44*k*np.sin(a)]),1.5*k,2.7*k)
    board.bud((x,y),5.47*k,2.4*k)
    for s in [-1,1]:
        leaf(s,(0,6),(5,9),(9,14),3.1)
        leaf(s,(5,7),(11,8),(12,3),2.41)
        leaf(s,(8,4),(10,0),(15,-2),2.55)
        leaf(s,(4,-5),(11,-8),(16,-5),2.73)
        leaf(s,(2,-5),(6,-10),(12,-12),2.11)
        board.flourish([(x+a0*s*k,y+b0*k) for a0,b0 in [(0,20),(6,14),(13,9),(10,5),(8,8)]],1.31*k,1.45*k)
    board.bud((x,y+16*k),2.8*k,2.7*k)

def arch():
    global group
    group='WaterArch'
    a=Panel((-121,-5,121,292),.557)
    x,y=a.x,a.y
    u=np.abs(x)
    # Square pilasters turn into an open, approximately horseshoe-shaped throat.
    arch_top=218.+63.*np.sqrt(np.clip(1.-(u/86.)**2,0.,1.))
    arch_top-=np.clip((20.1-u)*6.62,0.,6.3)
    inner=np.interp(y,[90,173,179,183,188,195,201,206,213,227,230],[45.4,45.4,43.,36.,31.,27.,24.,22.5,21.,20.3,0])
    outside=np.interp(y,[89,177,194,199,210,212,216],[109,109,109,113,113,93,82])
    a.mask=(y>89)&(y<=arch_top)&(u>inner)&(u<outside)&((u<86.)|(y<211))
    a.mask|=(y>=228.4-1.6*(u/22.)**2)&(u<20.6)&(y<arch_top)
    # Lost corner on the right and spalls in the thin central joint.
    central=np.clip((20.-u)*.62,0.,8.)*np.clip((y-242.)*.25,0.,1.)
    a.z+=4.2-central
    a.z+=np.clip((u-43.5)*.55,0,5.5)*np.clip((76.-u)*.55,0,5.5)*.183*(y<211.)
    a.z+=np.interp(u,[44,47,50,51,53,55,62,65,67,70,72,76,79,83,88,100,105,108],[0.,0.,1.3,1.4,.11,.5,1.2,1.2,0.,.77,1.63,2.1,1.1,.14,-.4,-2.1,-1.3,-.31])*(y<181.)
    a.z+=np.interp(y,[90,92,94,96,99,168,176,181,187,191,195,201,203,205,206,207,209,210,214],[.4,1.8,.1,.08,0.,0.,0.,.26,1.4,1.6,1.49,2.4,3.68,3.73,2.22,4.8,5.4,5.6,.58])*(u>76.)
    fac=np.hypot(x*.772,(y-218.))
    a.z+=np.interp(fac,[0.,33.,36.,39.,44.,49.,51.,55.,57.,59.,61.,63.],[0.,0.,1.1,1.1,.55,.8,2.7,3.,4.,6.,6.3,6.4])*(y>218.)*(u>19.)
    a.z+=np.maximum(0.,2.83-(np.abs(y-229.1)+.036*u))
    a.z+=np.interp(u,[0,18.,19.,19.6,21.,22.,24.,26.,27.,31.,34.],[0.,0.,-.67,1.79,2.4,.8,1.61,2.5,2.7,0.,0.])*np.clip((y-197.)*.11,0.,1.)*np.clip((234.-y)*.44,0.,1.)
    a.z-=np.clip(1.-np.abs(y-207.65+.016*u)/.96,0.,1.)*2.45
    a.shade*=1.-.45*np.clip(1.-np.abs(y-207.66+.016*u)/1.17,0.,1.)
    a.z-=np.clip(1.-np.abs(u-.18)/1.38,0.,1.)*(.851+np.maximum(y-246.,0.)*.258)
    a.rough+=np.where((u<20.)&(y>241.),2.4,.0)
    a.rough+=np.where((u<52.)&(y<170.),.858,.0)
    # Curved mouldings sweep down into paired volutes standing proud of the face.
    for side in [-1,1]:
        def path(points):return curve([(side*i,j) for i,j in points],136)
        face=path([(21,278.4),(35,275.8),(55,267.6),(71.,254.6),(80.,239.),(81.,224.),(75.,216.),(65.,214.),(59.,220.),(63.,226.),(68.,224.)])
        a.cut(face,3.355,2.835)
        a.cut(path([(21.,273.3),(38.,269.3),(57.,259.6),(72.,244.),(76.,228.),(74.,219.),(67.,216.7)]),1.16,-1.44)
        a.cut(path([(21.,268.),(44.,261.7),(62.,249.),(71.,232.),(68.,217.)]),2.283,2.143)
        a.cut(path([(19.1,247.),(37.,242.6),(46.,235.),(51.,226.),(56.,211.),(69.,203.)]),1.437,1.853)
        a.cut(path([(42.,177.),(32.,185.),(24.,201.),(21.,221.),(19.,228.3)]),2.45,2.727)
        a.cut(path([(44.,179.1),(36.,186.),(29.,200.),(28.,213.),(31.,227.)]),1.374,1.02)
        a.cut(path([(70.,179.),(54.,186.),(45.,199.),(40.,221.),(34.,233.)]),2.61,2.)
        a.cut(path([(70.,182.),(54.,190.),(48.,201.),(43.,224.)]),.95,-1.134)
        a.cut(path([(1.,237.),(12.,236.8),(26.,235.3),(35.,233.)]),1.44,1.8)
        # Rounded end-grain of each volute and the deeply shadowed coiled eye.
        a.bud((side*66.,222.),12.65,9.33)
        ang=np.linspace(-.46,pi*2.85,86)
        rad=np.linspace(11.65,.7,len(ang))
        a.cut(np.column_stack([side*(66.+rad*np.cos(ang)),222.+rad*np.sin(ang)]),1.84,2.14)
        leaf_scroll(a,(side*40,234.),.741,-side)
        leaf_scroll(a,(side*53,198.),.645,-side)
        for j in range(4):
            a.bud((side*(38.42+j*.838),210.81+3.49*j),1.654,1.54)
        for i in [52.,61.,75.,80.,85.,105.]:
            a.cut([(side*i,94.),(side*i,178.)],1.114,.638)
        for i in [92.,100.4]:
            a.flourish([(side*(i-2.),202.),(side*i,193.6),(side*(i+1.),186.)],1.35,1.31)
        leaf_scroll(a,(side*68.1,171.84),.77,side)
        for j in range(6):a.bud((side*68.,156.5-j*3.35),1.73-j*.193,1.461-.139*j)
        a.fracture([(side*41.,179.),(side*48.,178.6),(side*57.,178.6),(side*64.,178.1),(side*81.,178.),(side*109.,178.3)],.75,1.84)
    a.fracture([(-4.7,277.),(-2.8,269.),(-.7,262.),(-1.3,258.7),(-.1,249.8),(-.51,241.),(-.4,229.)],1.16,1.64)
    a.fracture([(108.,211.),(96.,210.),(85.,210.),(82.,207.)],.77,1.62)
    a.make((0.,B,-.029),S,-34.21,wear=.78,res=2,detail=.273)
    for side in [-1,1]:
        hit((side*1.532,B+2.813,-.227),(1.291,4.41,.896))
    # Left member snapped just above the springing, right member still upright.
    for s in [-1,1]:
        g=Panel((148.,79.,270.,226.),.621)
        X,Y=g.x,g.y
        g.mask=(Y>=89.3)&(np.abs(X-205.)<np.interp(Y,[89.,93.,96.,167.,180.,186.,199.,206.,209.,214.],[38.,38.,35.9,32.3,34.,36.,36.7,40.6,45.2,46.]))
        g.mask&=Y<213.7
        if s<0:
            g.mask&=Y<(119.3+np.minimum(1.,np.maximum((X-219.)*.434,0.))*4.-.72*np.cos(X*.437))
            g.mask&=Y>92.21+np.sin(X*.184)*.94
            g.rough+=(Y>114.)*1.55
        t=np.abs(X-205.)
        g.z+=np.interp(t,[0.,16.12,17.5,18.,19.9,21.54,23.42,27.,29.,30.12,31.8,33.,40.],[5.,5.6,6.24,7.66,7.82,6.12,4.,2.5,3.12,4.81,4.74,2.51,1.13])
        g.z+=np.interp(Y,[89.,91.,93.,95.,99.,145.,170.,184.,186.,190.,193.,195.,202.,205.,207.,208.,210.,214.],[1.,1.2,.14,.4,0.,0.,0.,0.,1.17,1.6,1.4,2.7,3.1,4.21,4.77,3.66,6.2,7.87])
        if s>0:
            for dx in [-15.31,15.31]:
                g.cut([(205.+dx,101.),(205.+dx,178.8)],1.438,1.8)
            g.cut([(190.,178.8),(220.,178.8)],1.61,1.62)
            g.cut([(190.,100.),(220.,100.)],1.51,1.94)
            leaf_scroll(g,(205.,162.),.989)
            leaf_scroll(g,(205.,142.4),.798,-1)
            for j in range(7):g.bud((205.,133.-j*3.76),1.871-j*.158,1.733-j*.134)
            for j in range(12):g.cut([(178.+4.97*j,191.4),(178.+4.97*j,196.1)],1.57,1.79)
            g.fracture([(168.,186.9),(195.,186.8),(215.,186.3),(239.,186.7)],.76,1.91)
        else:
            g.fracture([(185.,121.),(186.,114.),(186.,109.),(184.,101.),(185.,92.)],.982,2.42)
            g.fracture([(197.,122.),(197.,105.),(197.,97.)],.965,1.92)
            # A surviving strip of keyed bedding and its pocket of shadow.
            for x0 in [175.,193.,207.,225.]:
                slab((-x0*S,B+91.*S,-.236),(.229,.174,.462),wear=.034,age=.543)
        if s<0:
            g.x*=-1.
            g.x0=-270.
            for name in ['x','mask','z','rough','shade','value']:setattr(g,name,np.fliplr(getattr(g,name)))
        g.make((0.,B,.006),S,-35.,wear=.938,res=2,detail=.347,material=.867)
        hit((s*4.089,B+(1.359 if s<0 else 2.131),-.253),(1.447,2.717 if s<0 else 4.255,.87))

def acanthus():
    global group
    group='SwansNeck'
    for s in [-1,1]:
        p=Panel((11.,-12.,352.,103.),.593)
        x,y=p.x,p.y
        upper=np.interp(x,[30.,39.,44.,95.,108.,116.,127.,139.,151.,164.,178.,236.,244.,249.,256.,264.,271.,284.,296.,323.,348.],
                         [19.,55.,89.3,89.3,88.4,53.,38.,34.,36.,46.,89.3,89.3,82.,60.,47.,43.,32.,27.,32.,13.,1.7])
        lower=np.interp(x,[31.,49.,64.,74.,82.,102.,121.,145.,166.,193.,203.,211.,241.,270.,302.,326.],
                         [0.,0.,4.77,11.,6.,1.4,.8,.2,.7,5.,12.,4.7,.7,.4,2.6,10.])
        p.mask=(x>=31.1)&(x<285.)&(y<=upper)&(y>=lower)
        # Shells face inwards beneath the two sweeping, detached side ramps.
        cx,cy=280.,44.
        R=np.hypot((x-cx)/1.267,y-cy)
        A=np.arctan2(y-cy,(x-cx)/1.267)
        shell=(R<41.72+2.117*np.cos(A*12.))&(A<1.49)&(A>-1.736)
        p.mask|=shell|(((x-280.)/13.5)**2+((y-77.)/18.7)**2<1.)
        p.mask|=(((x-267.)/16.)**2+((y-53.)/12.4)**2<1.)
        p.z+=np.where(shell,1.+1.42*np.cos(A*12.)*(R/42.)+np.sin(np.minimum(R/42.,1.)*pi)*1.97,0.)
        p.z+=np.interp(x,[30.,49.,68.,84.,124.,166.,190.,204.,233.,271.,292.,320.,353.],[1.,4.,6.,5.,4.,4.,5.,7.,5.,6.,4.,2.,1.])
        p.z+=(np.clip((90.-y)/90.,0.,1.)**2)*7.634
        p.z+=np.where(shell,np.minimum(0.,(R-28.)*.182),0.)
        # Two raised scotia profiles on each bell-shaped foot.
        for bx in [75.,204.]:
            def flank(side,path):
                return curve([(bx+u*side,v) for u,v in path],91)
            for sx in [-1.,1.]:
                stem=flank(sx,[(12,87),(13,71),(17,53),(26,34),(40,24),(53,24),(60,30)])
                p.cut(stem,7.772,4.16,[[0,.43,.71,.86,1],[1.,.812,.735,.27,0.]])
                p.cut(stem,2.584,2.43)
                p.cut(flank(sx,[(18.,87.),(20.,70.),(25.,53.),(36.,38.),(47.,34.),(55.,35.)]),1.521,1.34)
                p.cut(flank(sx,[(3.,84.),(4.,69.),(7.,54.),(16.,34.),(29.,19.),(41.,15.),(52.,14.),(58.,18.)]),1.35,1.84)
                p.cut(flank(sx,[(0.,16.),(11.,11.),(23.,6.),(39.,2.7)]),2.17,2.55)
            shield(p,bx,27.,1.03)
            p.bud((bx,15.4),2.49,1.778)
        for j in range(13):
            t=-1.45+j*.23
            def at(r,a):return (cx+1.267*r*cos(a),cy+r*sin(a))
            p.petal(at(12.,t-.074),at(28.,t),at(39.,t+.044),3.414,2.93)
        for k in [-1.,1.]:
            t=np.linspace(-1.84,pi*1.86,88)
            radius=np.linspace(13.,1.,len(t))
            p.cut(np.column_stack((280.+radius*np.cos(t),44.+k*(21.+radius*np.sin(t)))),2.13,2.98)
            p.flourish([(140.,27.),(144.+k*4.,16.),(146.+k*9.,12.),(142.+k*17.,8.)],2.91,2.14)
        p.bud((141.6,29.),6.4,3.25)
        p.flourish([(255.,42.),(263.,37.),(270.,31.),(277.,35.)],3.5,2.97)
        for xx in [34.,119.,166.,252.]:
            p.fracture([(xx,.4),(xx+.21,18.),(xx+1.,27.),(xx+.7,36.)],.745,1.68)
        if s>0:
            p.mask&=~((x<61.)&(y<42.-(x-32.)*.938))
            p.rough+=np.where((x<61.)&(y<48.-(x-32.)*.895),1.94,.0)
        if s<0:
            p.x*=-1.
            p.x0=-352.
            for name in ['x','mask','z','rough','shade','value']:setattr(p,name,np.fliplr(getattr(p,name)))
        p.make((0.,B,.037),S,-36.,res=2,detail=.288,material=.895)
        # Flat-faced carving follows a compound ogee with curled end stones.
        p=Panel((248.,-5.,454.,148.),.591)
        x,y=p.x,p.y
        center=curve([(271.,108.),(296.,111.),(323.,99.),(350.,75.),(375.,42.),(403.,23.),(428.,16.)],135)
        u=np.interp(x,center[:,0],center[:,1])
        t=y-u
        upper=np.interp(x,[252.,278.,303.,335.,373.,405.,430.,446.],[21.,20.,20.,26.,26.,18.,16.,10.])
        lower=np.interp(x,[256.,281.,309.,348.,368.,405.,431.,444.],[16.,17.,21.,27.,22.,17.,16.,11.])
        p.mask=(t<upper)&(t>-lower)&(x>279.)&(x<429.)
        p.mask|=(np.hypot(x-278.,y-107.5)<17.33)|(np.hypot(x-427.,y-16.)<14.48)
        p.z+=4.1+.772*np.cos(x*.079)
        p.z+=np.interp(t/upper,[-1.,-.93,-.81,-.63,-.46,-.33,.25,.33,.44,.48,.67,.78,.88,1.],[3.1,3.4,3.1,1.,0.,0.,0.,1.44,1.64,1.1,2.33,3.6,3.97,4.22])
        p.cut(center+V([0.,12.]),1.45,1.76)
        p.cut(center+V([0.,-13.]),1.45,1.79)
        for j in range(13):
            i=14+8*j
            if i+11>=len(center):continue
            a0,b0,c0=center[i],center[i+5],center[i+10]
            normal=unit(np.array([(c0-a0)[1],-(c0-a0)[0]]))
            p.petal(a0+normal*8.,b0-normal*1.21,c0-normal*6.,3.071,3.225)
            p.petal(b0+normal*6.,c0+normal*4.15,c0+normal*.3,2.,1.171)
        for xx,yy,sgn in [(278.,108.,1),(428.,15.,-1)]:
            p.bud((xx,yy),13.833,4.1)
            t=np.linspace(pi*.43,3.2*pi,77)
            r=np.linspace(15.2,1.3,len(t))
            p.cut(np.column_stack([xx+sgn*r*np.cos(t),yy+sgn*r*np.sin(t)]),2.23,3.41)
        for xx,yy in [(316.,102.),(382.,38.)]:
            p.fracture([(xx-12.,yy-26.),(xx-6.,yy-13.),(xx,yy),(xx+8.,yy+11.),(xx+15.,yy+24.)],1.058,3.48)
            p.shade*=np.where(abs(x-xx-(y-yy)*.515)<1.4,.746,1.)
        if s<0:
            p.x*=-1.
            p.x0=-454.
            for name in ['x','mask','z','rough','shade','value']:setattr(p,name,np.fliplr(getattr(p,name)))
        p.make((0.,B,.168),S,-38.,res=2,detail=.29,material=.85)
        hit((s*6.248,B+.731,-.144),(1.975,1.426,.711))
        hit((s*7.812,B+.326,-.144),(1.433,.677,.706))

# On irregular foundations the blocks tilt and lose different arrises.
# Upright sculpture still rests on the original, level bedding plane.
def ashlar(lo,hi,h,top,z,depth,unit_size=1.74,age=.35,material=.752,rough=.037):
    n=max(1,int(round((hi-lo)/unit_size)))
    splits=np.linspace(lo,hi,n+1)
    splits[1:-1]+=rnd(-.26,.26,n-1)*min(unit_size,(hi-lo)/n)
    for x0,x1 in zip(splits[:-1],splits[1:]):
        slab(((x1+x0)*.5,top-h*.5,z+rnd(-.044,.044)),
            (x1-x0-.012,h,depth+rnd(-.032,.032)),Ry(rnd(-.007,.007)),
            wear=rough,val=material+rnd(-.10,.09),age=age+rnd(-.06,.085),battered=rough*.323)

def baluster(p,R,scale=1.,broken=False):
    # An isolated fragment of an eighteenth-century balustrade.
    section=[(0.,.001),(.002,.27),(.055,.27),(.068,.215),(.091,.198),(.108,.239),
             (.143,.238),(.167,.203),(.201,.211),(.253,.243),(.314,.247),
             (.384,.221),(.436,.165),(.501,.127),(.562,.113),(.58,.14),
             (.616,.141),(.646,.136),(.705,.16),(.744,.19),(.766,.241),(.799,.241),
             (.823,.198),(.846,.238),(.888,.244),(.903,.001)]
    if broken:section=section[:14]+[(.512,.095),(.489,.015)]
    v=revolution(section,22)
    if broken:v[-3:,:,1]+=rnd(-.042,.07,(3,22))
    surface(v*scale,R,p,value=.815,age=.344)

def foundation():
    global group
    group='StoneCourses'
    for s in [-1,1]:
        for y,h,z,d,w in [(.633,.667,-.353,1.782,2.652),(B,.501,-.293,1.386,1.647)]:
            lo,hi=sorted((.584*s,9.46*s))
            ashlar(lo,hi,h,y,z,d,w)
        hit((5.014*s,B*.5,-.357),(8.821,B,1.487))
        lo,hi=sorted((s*1.85,s*9.36))
        ashlar(lo,hi,.49,.485,1.067,1.267,1.91,.418,.694)
        hit((s*5.602,.241,1.091),(7.43,.486,1.104))
        # Lost outer courses and a few elements upright on unequal pads.
        lo,hi=sorted((s*3.44,s*8.68))
        ashlar(lo,hi,.384,.829,1.273,.796,2.383,.461,.705)
        hit((s*6.06,.563,1.337),(5.21,.493,.795))
        for j in range(12):
            x=s*rnd(.914,9.196)
            z=rnd(2.036,3.623)
            w=rnd(.495,1.415)
            rot=Ry(rnd(-.8,.712))@Rx(rnd(-.271,.31))@Rz(rnd(-.221,.183))
            if j%3:
                shard((x,.165,z),(w,rnd(.352,.726),rnd(.473,1.02)),rot)
            else:
                slab((x,.183,z),(w,rnd(.314,.526),rnd(.478,.935)),rot,wear=.063,age=.483,battered=.08)
        # Talus is confined to the stone side of the walking line.
        for j in range(20):
            x=s*rnd(1.636,9.118)
            z=rnd(-3.044,-1.091)
            shard((x,rnd(-.082,.142),z),(rnd(.58,1.47),rnd(.434,1.261),rnd(.507,1.127)),
                  Ry(rnd(.0,pi))@Rx(rnd(-.31,.27)),age=.507,soil=.318)
        # Eroded bedding and rear face of pilasters. Each joint stops at the exposed edge.
        for x,z,y1,y2,rows in [(1.518,-.739,1.12,2.924,2),(1.506,-.751,2.92,4.68,2),(4.086,-.744,1.12,2.91,2)]:
            for j in range(rows):
                h=(y2-y1)/rows
                slab((s*x,y1+h*(j+.5),z),(1.124,h-.017,.152),wear=.027,val=.751,age=.34,battered=.023)
        for j in range(3):
            slab((s*1.597,4.765+j*.143,-.727),(1.135,.123,.216),wear=.012,val=.764,age=.361)
        # Architectural fragments near the two shell scrolls.
        slab((s*8.64,1.171,-.207),(.65,.147,.98),Ry(.118*s),wear=.037)
        slab((s*8.926,1.347,-.332),(.426,.389,.691),Ry(.151*s),wear=.051)
        for xx,yy,zz in [(1.62,.164,4.31),(3.77,.188,4.26),(5.629,.181,4.358),(7.92,.164,4.16)]:
            slab((s*xx,yy,zz),(rnd(1.623,2.21),.416,.71),Ry(rnd(-.153,.13))@Rx(rnd(-.15,.15)),
                 wear=.031,battered=.068,age=.485,val=rnd(.592,.741))
        # Keep the route through the arch clear. Slope the two surviving short risers.
        for i in range(3):
            slab((s*1.539,.093+i*.198,1.545-.382*i),(1.51,.213,.434),wear=.023,age=.36)
        # Original bases set at an angle at the edge of the terrace wall.
        for j in range(11):
            x=rnd(13.4,16.147) if s<0 else rnd(9.1,9.35)
            z=rnd(-5.74,1.058)
            shard((s*x,.144,z),(rnd(.845,1.774),rnd(.714,1.582),rnd(.792,1.637)),
                  Ry(rnd(-.64,.553))@Rx(rnd(-.2,.271)),age=.412,soil=.227)
    slab((-2.646,.986,1.35),(1.303,.363,1.293),Ry(.227),wear=.07)
    slab((-2.64,1.22,1.342),(1.202,.133,1.154),Ry(.225),wear=.036,val=.938)
    baluster((-2.622,1.287,1.322),Ry(.218),1.55,True)
    baluster((-1.627,.42,3.316),Ry(.33)@Rz(1.474),1.66)
    baluster((4.843,1.194,1.373),Ry(-.47)@Rz(-1.531),1.34,True)
    baluster((-7.036,.371,-3.731),Ry(.67)@Rz(1.531),1.466)
    # Fallen headers, a few still bearing rows of egg-and-dart carving.
    for j,(x,z,y,turn,amount) in enumerate([(-4.654,5.41,.231,.091,1.94),(6.28,5.85,.197,-.132,1.58),(-2.794,1.931,.762,-.496,1.07),(-8.167,3.812,.751,.752,1.047)]):
        R=Ry(turn)@Rx(-.184+.064*j)
        p=V([x,y,z])
        for w,h1,y1 in [(1.,.114,.23),(.93,.383,.021),(.97,.057,-.169),(.91,.134,-.254)]:
            slab(p+R@V([0.,y1,0]),(amount*w,h1,.511*w),R,wear=.019,battered=.022,val=.811,age=.261)
        for k in np.arange(-amount*.42,amount*.44,.151):
            center=p+R@V([k,.0,.237])
            surface(revolution([(-.134,.006),(-.104,.037),(-.063,.067),(.031,.071),(.072,.033),(.093,.005)],8),R,center,value=.811,age=.218)
            for d in [-1.,1.]:
                a=np.linspace(0.,1.,7)
                q=np.column_stack([d*(.013+.073*np.sin(a*1.791)),.121-.205*a,.049+.022*np.sin(a*pi)])
                chain(q@R.T+center,.018,ref=R[:,2],sides=5,value=.797,age=.289)
    # Visible empty hydraulic duct in the gap under the central arch.
    for x in [-.477,.477]:
        slab((x,.213,-.565),(.193,.415,.171),wear=.037,age=.681,soil=.426)
    slab((0.,.448,-.611),(1.12,.18,.273),wear=.032,age=.588)
    slab((0.,.177,-.628),(.862,.348,.021),wear=.005,val=.186,age=.84,soil=.622)
    # Low duct: a sloped collision proxy either side rather than an invisible step.
    for d in [-1.,1.]:
        run=.777
        slope=atan2(.54,run)
        hit((0.,.211,-.599+d*run*.5),(1.157,.126,math.hypot(.54,run)+.083),0.,slope*d)

def bed(a,drift=0.):
    return np.array([(9.637+.212*cos(18*a)+drift)*cos(a),0.,14.134+(5.286+.185*cos(18*a)+drift)*sin(a)])

def pool():
    global group
    group='DaisyBed'
    # The jet, copper stag and hounds no longer stand above the pool.
    # Readable lobes survive in staggered straight lengths of copestone.
    for k in range(96):
        a,b=2*pi*k/96.,2*pi*(k+1)/96.
        p,q=bed(a),bed(b)
        mid=.5*(p+q)
        if abs(mid[0])<1.721 or k in (4,12,35,37,46,57,89):continue
        delta=q-p
        yaw=atan2(-delta[2],delta[0])
        h=rnd(.226,.334)
        broken=k in (5,11,30,47,58,69,76,94)
        r=Ry(yaw+rnd(-.021,.047))@Rx(rnd(-.064,.047))@Rz(rnd(-.057,.053))
        if broken:
            shard(mid+V([0.,.091,0.]),(np.linalg.norm(delta),h,.473),r)
        else:
            slab(mid+V([0.,h*.5-.035,0.]),(np.linalg.norm(delta)+.025,h+.091,.566),r,wear=.032,age=.427,battered=.017)
            if k%7!=4:
                slab(mid+V([0.,h+.043,0.]),(np.linalg.norm(delta)+.026,.097,.611),r,
                    wear=.019,val=rnd(.709,.917),age=.29,battered=.012)
            if h>.258:hit(mid+V([0.,h*.5,0.]),(np.linalg.norm(delta),h+.037,.52),yaw)
    # Low, silt-filled bowl. The graded edge lets the player walk in from the axis.
    p=revolution([(.025,.001),(.023,.83),(.027,.912),(.029,.973),(.012,.992)],120)
    mod=1.+np.cos(np.arange(120)*2*pi/120*18)*.021
    p[:,:,0]*=9.681*mod
    p[:,:,2]*=5.431*mod
    surface(p[::-1],I,(0.,0.,14.134),value=.552,age=.669,soil=.89)
    # Fragmentary channels and pads once carrying the hydraulic pipes.
    for k in range(11):
        a=k*2*pi/11.+.18
        p=bed(a,-1.09)
        rot=Ry(-a+rnd(-.11,.11))
        if abs(p[0])<1.252:continue
        for sign in [-1.,1.]:
            slab(p+rot@V([0.,.087,sign*.17]),(.934,.155,.178),rot,wear=.022,age=.475,soil=.28,val=.54)
        if k%4!=3:
            slab(p+rot@V([.42,.189,0.]),(.438,.176,.594),rot,wear=.043,battered=.027,val=.745)
    for x,z in [(-3.71,13.8),(-3.826,11.866),(-3.66,16.105),(2.225,12.67),(4.94,14.367),(6.066,14.47)]:
        slab((x,.057,z),(rnd(.752,1.45),.145,rnd(.547,1.19)),Ry(.103*cos(z)),wear=.032,battered=.058,age=.5,val=.677)
    # Drain slot topped by a pair of fluted shaft fragments.
    for x in [1.3,2.7]:
        slab((x,.164,14.526),(1.319,.372,1.873),Ry(rnd(-.037,.073)),wear=.077,age=.433)
        hit((x,.179,14.531),(1.271,.326,1.82))
    for z in [13.853,15.12]:
        slab((1.931,.466,z),(2.18,.235,.429),Ry(-.012),wear=.044,age=.476)
    for j in range(2):
        p=V([1.154+j*1.37,.353,14.323])
        surface(revolution([(-.041,.01),(.008,.437),(.156,.409),(.171,.47),(.226,.452),(.243,.356),(.326,.342),(.367,.291),(.36,.218),(.084,.218)],22),I,p,value=.775,age=.42)
        hit(p+V([0.,.147,0.]),(.744,.37,.789))
    # A few angular, pale stones have fallen just beyond the outer lip.
    for j in range(72):
        a=rnd(0.,pi*2.)
        p=bed(a,rnd(-1.53,.942))
        if abs(p[0])<2.1:continue
        h=rnd(.082,.398)
        shard(p+V([0.,.075,0.]),(rnd(.192,.677),h,rnd(.184,.58)),Ry(a)@Rx(rnd(-.464,.481)),age=.474)

def reverse():
    global group
    group='ShellCrown'
    # The garden side is different. A two-piece pediment bears a fan shell,
    # paired serrated fronds, a descending stem and two bead-filled festoons.
    p=Panel((-112.,82.,112.,289.),.548)
    x,y=p.x,p.y
    u=np.abs(x)
    crest=215.1+66.1*np.sqrt(np.clip(1.-(u/86.)**2,0.,1.))
    p.mask=(u<=85.91)&(y<=crest)&(y>=215.)&(u<(73.+(y-215.)*.82))
    p.mask|=(u>np.interp(y,[89.,178.,184.,198.,214.],[46.,45.7,31.,22.,20.]))&(u<np.interp(y,[88.,175.,184.,209.,214.],[108.,108.,109.,110.,85.]))&(y>89.6)&(y<215.1)
    p.z+=np.where(y>214.,3.1,1.735)
    r=np.hypot(x*.769,y-214.82)
    p.z+=np.where(y>214.,np.interp(r,[0,57.,57.9,59.,60.,61.,63.,64.,66.],[0.,0.,1.1,1.3,.7,2.7,2.9,4.9,5.1]),0.)
    p.z-=np.clip(1.-np.abs(x)/.72,0.,1.)*4.63
    p.shade*=1.-np.clip(1.-np.abs(x)/.96,0.,1.)*.531
    p.z+=np.where(y<213.,np.interp(u,[36.,45.,53.,71.,77.,81.,98.,104.,109.],[.2,1.4,.9,.3,1.2,2.3,1.4,1.6,3.2]),.0)
    p.z+=np.where(u>64.,np.interp(y,[165.,180.,182.,186.,188.,193.,195.,199.,201.,207.,211.,215.],[0.,0.,2.,2.3,1.2,3.,2.9,4.3,5.6,6.,4.1,5.1]),0.)
    p.z-=np.clip(1.-abs(y-215.)/1.083,0.,1.)*4.637
    p.shade*=1.-np.clip(1.-abs(y-215.)/1.38,0.,1.)*.413
    for s in [-1,1]:
        def Q(t):return [(s*a,b) for a,b in t]
        for t in np.linspace(0.,1.28,8):
            p.petal((.73*s,256.),(s*(.427+9.*sin(t)),257.+9.*cos(t)),(s*(.47+17.9*sin(t)),257.+16.1*cos(t)),1.71,2.37)
        p.flourish(Q([(1.,256.),(4.,258.),(7.,257.),(12.,257.),(17.,262.),(16.,265.)]),1.725,2.61)
        p.flourish(Q([(1.,256.),(4.,249.),(18.,246.),(30.,250.),(50.,263.),(55.,261.),(53.,258.)]),3.1,3.061)
        stem=curve(Q([(2.,256.),(11.,247.),(21.,246.),(35.,251.),(47.,259.),(53.,260.)]),100)
        for j in range(2,89,7):
            a=stem[j]
            b=stem[j+5]
            n=unit(np.array([(b-a)[1],a[0]-b[0]]))*s
            d=unit(b-a)
            p.petal(a,b+n*2.4,b+n*4.3+d*.71,1.78,1.977)
        p.cut(stem,1.17,1.44)
        p.flourish(Q([(1.2,250.),(5.,244.),(9.,238.),(2.,232.)]),2.42,3.107)
        leaf_scroll(p,(s*17.,224.7),.876,s)
        for j in range(11):
            a=j*pi/13.
            p.bud((s*(7.+7.12*cos(a)),217.+8.6*sin(a)),1.314,1.47)
        for i in range(5):
            u0=7.+i*3.77
            p.petal((s*u0,224.),(s*(u0+5.),225.+i*.67),(s*(u0+10.),218.+i*2.01),2.,2.837)
        a=np.linspace(-.62,10.73,91)
        r=np.linspace(9.6,.41,len(a))
        p.bud((69.*s,224.),9.481,3.542)
        p.cut(np.column_stack([s*(69.+r*np.cos(a)),224.+r*np.sin(a)]),1.652,3.345)
        for j in range(6):
            t=j*.474
            p.petal((65.*s,225.),(s*(65.-8.*sin(t)),225.+9.*cos(t)),(s*(65.-18.*sin(t)),225.+14.*cos(t)),3.775,3.541)
        p.flourish(Q([(23.,210.),(34.,204.),(40.,201.),(51.,199.),(58.,201.),(60.,208.),(55.,209.)]),2.13,3.18)
        f=curve(Q([(29.,208.),(40.,203.),(51.,201.24),(56.,202.)]),11)
        for a in f:p.bud(a,1.19,2.18)
        for i in range(6):
            u0=35.+3.62*i
            p.petal((s*u0,201.-2.*sin(i*.51)),(s*(u0+1.),195.-3.*sin(i*.52)),(s*(u0+3.),193.-1.578*sin(i*.52)),1.91,2.61)
        for off,w,h in [(0.,4.16,2.77),(7.,2.15,2.56),(10.,.89,1.14)]:
            p.flourish(Q([(50.+off,98.),(52.+off,125.),(52.+off,150.),(58.+off,163.),(63.+off,175.),(62.+off,186.),(57.+off,191.),(51.+off,188.)]),w,h)
        leaf_scroll(p,(86.*s,174.),.987,s)
        p.fracture(Q([(51.,185.),(66.,185.),(78.,186.),(108.,185.)]),.951,2.378)
    p.flourish([(0.,226.),(.17,236.),(-.11,250.),(.0,257.)],1.2,2.886)
    p.fracture([(-.04,215.),(-.05,238.),(-.03,265.),(.1,282.)],.516,2.367)
    p.make((0.,B,-.681),S,-.74,Ry(pi),wear=.623,res=2,detail=.361,material=.863)

def jambs():
    global group
    group='Orders'
    # The returns carry the mouldings around to the rear. Narrow tongues
    # in the blockwork cast real shadows on the external and internal faces.
    for side in [-1.,1.]:
        for x,y0,y1,style in [(1.109,2.97,4.631,0),(2.064,2.94,4.789,1),(3.513,2.95,4.776,2),(4.687,2.949,4.796,3)]:
            if side<0. and style>=2:continue
            x0=x*side
            s=side*(1 if style%2 else -1)
            R=Ry(pi*.5*s)
            for dz,extent in [(-.316,.062),(.322,.073)]:
                slab((x0+s*.046,(y1+y0)*.5,-.33+dz),(.089,y1-y0,extent),R,wear=.011,val=.856,age=.158)
            if style>0:
                a=np.linspace(0,1,25)
                points=np.column_stack([x0+s*(.083+.027*np.cos(4.*a)),y0+.54+a*(y1-y0-.612),-.33+.075*np.sin(a*9.)])
                chain(points,.021,ref=R[:,2])
                for i in range(6):
                    t=np.linspace(0.,1.,11)
                    center=points[i*3+3]
                    p=np.column_stack([-.126*t*(-1)**i,t*.153,.021+.022*np.sin(pi*t)])@R.T+center
                    chain(p,.023*np.sin(pi*t)**.771+.002,ref=R[:,2],sides=6,scale=.69)
        for x in [1.809,4.157]:
            if side<0. and x>3.:continue
            for h,w,depth,y in [(.075,.817,.891,4.774),(.067,.861,.94,4.847),(.178,.887,.978,4.969),(.072,.958,1.029,5.082),(.083,1.032,1.095,5.155),(.09,1.126,1.169,5.233)]:
                slab((x*side,y,-.319),(w,h,depth),wear=.013,val=.843,age=.16)
            for z in np.linspace(-.699,.068,7):
                slab((x*side+side*.447,4.955,z),(.044,.149,.067),wear=.009,val=.797,age=.237)
    # Short stem of a shaped finial survives on the left-hand shell.
    center=(-2.755,B+.653,.083)
    section=[(.0,.33),(.046,.316),(.098,.204),(.14,.164),(.182,.201),(.289,.275),(.34,.289),(.404,.21),(.489,.154),(.519,.25),(.581,.251),(.602,.015)]
    surface(revolution(section,21),I,center,value=.821,age=.247)
    for j in range(12):
        a=j*pi/6.
        t=np.linspace(.0,1.,8)
        q=np.column_stack([np.sin(t*3.)*.029,.09+t*.332,.174+.086*np.sin(t*2.61)])
        chain(q@Ry(a).T+center,.028*np.sin(pi*t)+.017,ref=Ry(a)[:,2])

# The terraced foundation of Yuanying Guan below the surviving stonework.
def exposed_fill(origin,length,height,angle,local_face,seed,compact=False):
    """Detached areas of masonry within the actual profile of the wall.
    Local x follows the foundation, z points out. The outer contact ring of
    each spall is behind the local surface, even where the face is undercut.
    The archaeological sections differ in their loss of external masonry.
    """
    from scipy.interpolate import LinearNDInterpolator
    r=np.random.default_rng(seed).uniform
    raw=V(local_face).reshape(-1,3)
    field=LinearNDInterpolator(raw[:,:2],raw[:,2],fill_value=-.046)
    pieces=[]
    # Irregular courses. Upper pale fragments break through the dark crust,
    # while the lower courses have been dislodged into a patchy stone toe.
    y=.057
    last=length*.5-.044
    sl=r(-.01,.011)
    while y<height-.109:
        step=r(.104,.211) if compact else r(.144,.279)
        v=y+.5*step
        x=-last+r(.0,.151)
        while x<last-.096:
            w=min(r(.166,.477) if compact else r(.183,.557),last-x)
            u=x+w*.5
            x+=w
            if not compact and abs(angle)<.01 and 9.988<abs(u-.47)<12.662:continue
            # Surviving islands of stone alternate with exposed clay. Leave
            # larger intact patches on the protected, narrower north remnant.
            band=math.exp(-((v-.457-.116*sin(u*1.13))/.532)**2)
            sp=math.cos(u*2.09-v*3.1)+.617*sin(u*.847+v*4.73)+.32*cos(u*3.78+v*6.12)
            odds=.283+.391*band+.174*sp
            if compact:odds=.168+.225*band+.188*sp+.094*sin(u*3.97+v)
            if v>height-.28:odds+=.241
            if abs(angle)>.1:odds*=.433
            if r(0.,1.)>=odds:continue
            t=v+.048*sin(u*1.35+.11*v)+.029*sin(u*2.163+v*.59)+sl*u+r(-.028,.028)
            if t<.06 or t+.48*step>height-.029:continue
            kind=r(0.,1.)
            if kind<.223:
                # Thin, worn gray-blue brick ends.
                code=1.486
                w*=r(.813,1.)
                size_y=min(r(.069,.114),step*.627)
            elif kind<.63:
                code=1.232
                w*=r(.613,.995)
                size_y=step*r(.622,.947)
            else:
                code=1.34
                w*=r(.441,.922)
                size_y=step*r(.514,1.047)
            lean=r(-.087,.098)+.037*cos(u*2.2+v)
            if r(0.,1.)<.108:lean*=4.6
            pieces.append([u,t,w,size_y,lean,code])
        y+=step
    if not pieces:return
    m=len(pieces)
    u,t,w,h,a,k=V(pieces).T
    shape=V([[-.93,-.57],[-.56,-.977],[.62,-.942],[.972,-.564],[.928,.647],
             [.533,.939],[-.517,.973],[-.977,.454]])
    outline=shape[None,:,:]+r(-.19,.19,(m,8,2))
    outline[(k>1.41)]=shape+(r(-.063,.063,((k>1.41).sum(),8,2)))
    outline*=np.stack([w,h],axis=1)[:,None,:]*.51
    rot=np.stack([np.cos(a),np.sin(a),-np.sin(a),np.cos(a)],axis=1).reshape(m,2,2)
    outline=outline@rot
    # A narrow dark seam beneath an irregular face, with a lapped front rim.
    base=np.stack([u,t],axis=1)[:,None,:]
    axis=np.concatenate([outline*1.031,outline*.988,outline*r(.612,.94,(m,8,1)),
                         np.zeros((m,1,2))],axis=1)+base
    z=field(axis.reshape(-1,2)).reshape(m,25)
    rise=r(.018,.061,(m,1))*(.61 if compact else .918)
    z[:,:8]-=r(.029,.072,(m,8))
    z[:,8:16]+=r(-.018,.013,(m,8))
    # Silt and lime eat into the stone outlines. Let a varying fraction of
    # each shoulder disappear into the wall, leaving the more durable face.
    cut=r(-.004,.012,(m,1))+r(-.008,.014,(m,8))
    z[:,16:24]+=rise-cut
    z[:,24:]+=rise+.003
    v=np.concatenate([axis,z[:,:,None]],axis=2)@Ry(angle).T+V(origin)
    f=[]
    for j in range(8):
        l=(j+1)%8
        f.extend([[j,l,j+8],[l,l+8,j+8],[j+8,l+8,j+16],[l+8,l+16,j+16],[j+16,l+16,24]])
    tri=np.arange(m)[:,None,None]*25+V(f)[None,:,:]
    tones=r(.634,.962,(m,1))*np.repeat([.631,.814,1.,1.027],[8,8,8,1])
    ao=np.repeat([.517,.798,.948,1.],[8,8,8,1])
    emit(v,tri,tones.ravel(),np.repeat(r(.21,.82,m),25),np.repeat(k,25),np.tile(ao,m))
    # Angular pebble inclusions from the old rubble fill. These are packed
    # into the fracture margins and have no artificial concentric rim.
    choose=np.flatnonzero(r(0.,1.,m)<.493)
    if not len(choose):return
    center=base[choose,0]
    direction=r(-pi,pi,len(choose))
    center[:,0]+=np.cos(direction)*(w[choose]*.55+.047)
    center[:,1]+=np.sin(direction)*(h[choose]*.52+.037)
    center=center[(np.abs(center[:,0])<last-.07)&(center[:,1]<height-.071)&(center[:,1]>.046)]
    if not len(center):return
    total=len(center)
    phase=np.arange(5)[None,:]*(2.*pi/5.)+r(-.537,.537,(total,5))
    radius=r(.036,.096,(total,1))*r(.721,1.121,(total,5))
    edges=np.stack([np.cos(phase)*radius,np.sin(phase)*radius*.586],axis=2)
    axis=np.concatenate([edges,edges*.592],axis=1)+center[:,None,:]
    z=field(axis.reshape(-1,2)).reshape(total,10)
    z[:,:5]-=r(.008,.024,(total,5))
    z[:,5:]+=r(.005,.019,(total,5))
    v=np.concatenate([axis,z[:,:,None]],axis=2)@Ry(angle).T+V(origin)
    f=[[5,6,7],[5,7,8],[5,8,9]]
    for j in range(5):
        l=(j+1)%5
        f.extend([[j,l,j+5],[l,l+5,j+5]])
    tri=np.arange(total)[:,None,None]*10+V(f)[None,:,:]
    emit(v,tri,np.repeat(r(.596,.943,total),10),.47,np.repeat(r(1.21,1.448,total),10))

H=3.27
def earthwall(origin,length,angle,roughness):
    u=np.linspace(-.5,.5,int(length*6.7)+1)*length
    vv=np.linspace(-.097,H,27)
    xx,yy=np.meshgrid(u,vv)
    bulge=(.124+.097*np.sin(u*.87)+.041*np.sin(u*2.89))[None,:]
    local=yy+.231*np.sin(xx*.717)+.169*np.sin(.93*yy+xx*.452)
    f=np.interp(local,[0,.42,1.,1.61,1.94,2.29,2.86,3.18,3.27],[.366,.232,.104,-.016,-.063,.047,.095,.042,-.046])
    z=(bulge+f+relief_noise(xx.shape,.029,.491)+relief_noise(xx.shape,.063,1.326))*roughness
    z[-1]=np.minimum(z[-1],-.057)
    z[0]=np.maximum(z[0],.013)
    yy[1:-1]+=rnd(-.031,.038,yy[1:-1].shape)
    xx[1:-1,1:-1]+=rnd(-.066,.066,xx[1:-1,1:-1].shape)
    v=np.stack([xx,yy,z],axis=2)@Ry(angle).T+origin
    n=xx.shape[1]
    a=np.arange(n*(len(vv)-1)).reshape(-1,n)[:,:-1]
    f=np.stack([a,a+1,a+n,a+n,a+1,a+n+1],axis=-1)
    shade=np.clip(.934+z*.207+(yy-2.182)*.033,.638,1.)
    emit(v,f,.806,.421,1.,shade.ravel())
    exposed_fill(V(origin),length,H,angle,np.stack([xx,yy,z],axis=2),round(180716+angle*87))

def stage():
    global group
    group='Platform'
    # The broken front skin overlaps the structural core with no flat patch at the edge.
    slab((-.47,H-.127,-15.618),(27.466,.23,19.871),wear=.045,val=.693,age=.358,soil=.941)
    slab((-.47,1.544,-15.621),(26.39,3.144,18.796),wear=.05,val=.57,age=.471,soil=1.)
    hit((-.47,H*.5,-15.66),(27.316,H,19.61))
    earthwall((-.47,0.,-5.871),27.51,0.,1.)
    earthwall((-.47,0.,-25.312),27.51,pi,.891)
    earthwall((-14.0,0.,-15.62),19.671,-pi*.5,.813)
    earthwall((12.946,0.,-15.62),19.67,pi*.5,.584)
    # Rambled laid paving and footings surround the standing fragments.
    ashlar(-9.84,9.87,.126,H+.067,-6.298,.693,2.34,.453,.737)
    for side in [-1.,1.]:
        for j in range(10):
            slab((side*rnd(9.272,9.59),H-.052,-7.934-j*1.732),(.811,.176,1.676),Ry(rnd(-.072,.056)),wear=.041,age=.375,battered=.047)
        for j in range(5):
            x=side*rnd(1.097,8.766)
            z=rnd(-9.,-7.56)
            slab((x,H+.012,z),(rnd(.737,1.541),.121,rnd(.739,1.419)),Ry(rnd(-.073,.11)),wear=.038,age=.418,battered=.052,val=.673)
        # Two flanking stair runs. The walkable surface is a smooth, matching ramp.
        cx=side*11.36
        count=19
        dz=.3613
        ztop=-5.869
        height=H/count
        run=dz*count
        normal=atan2(H,run)
        hit((cx,H*.5-.022,ztop+run*.5-.055),(2.265,.183,sqrt(H*H+run*run)+.34),0.,normal)
        for j in range(count):
            current=H-j*height
            z=ztop+dz*(j+.5)
            slab((cx,current*.5,z),(2.25,current,.392),wear=.02,age=.45,val=.689)
            pos=cx+.267*cos(j*1.163)
            for x0,x1 in [(cx-1.126,pos),(pos,cx+1.126)]:
                slab(((x0+x1)*.5,current-.044,z+.052),(x1-x0-.009,.123,.364),wear=.024,battered=.019,val=rnd(.718,.849),age=.336)
            if j%2==0:
                for s in [-1.,1.]:
                    x=cx+s*1.223
                    if x>12.32:continue
                    slab((x,current*.5+.036,z),(.268,current+.103,.736),wear=.03,battered=.046,age=.512)
        for j in range(16):
            x=side*rnd(.821,9.76)
            z=rnd(-5.356,-4.454)
            shard((x,.217,z),(rnd(.543,1.693),rnd(.549,1.531),rnd(.464,1.129)),
              Ry(rnd(-.381,.356))@Rx(rnd(-.33,-.125)),age=.622,soil=rnd(.417,.892))
    # Collapsed wings leave knee-high sections of the stylobate.
    for row in range(3):
        ashlar(-12.37,-5.936,.273,H+.247+row*.263,-20.38,.839,1.832,.645,.651)
        ashlar(5.724,11.926,.273,H+.247+row*.263,-20.38,.839,1.639,.541,.678)
    for sign in [-1.,1.]:
        hit((sign*8.997,H+.362,-20.375),(6.397,.796,.802))
        for j in range(23):
            x=sign*rnd(2.576,11.64)
            z=rnd(-23.363,-21.421)
            shard((x,H+.167,z),(rnd(.489,1.115),rnd(.312,.826),rnd(.47,.816)),Ry(rnd(.0,pi))@Rx(rnd(-.348,.443)))
    # Blocks in low relief, broken back wall retained at scattered heights.
    for x,w,y in [(-11.651,1.027,1.39),(-9.084,2.687,2.111),(5.72,1.52,1.41),(7.74,2.32,1.087)]:
        ashlar(x-w*.5,x+w*.5,y-.747,H+y,-20.389,.663,1.273,.549,.783)
        shard((x,H+y-.067,-20.37),(w,.55,.832),Ry(.082),age=.463)
        hit((x,H+y*.5,-20.387),(w,y,.695))

def cove(p,R,width,depth,val=.853):
    # Continuous cornice with a concave middle course and a small drip line.
    for y,h,t in [(.0,.091,.0),(.084,.069,.038),(.145,.062,.084),(.221,.123,.156),(.304,.037,.203),(.361,.077,.24),(.425,.047,.235),(.482,.062,.264)]:
        slab(p+R@V([0.,y,0.]),(width+t,h,depth+t),R,wear=.012,val=val*(.95+.053*cos(y*7.)),age=.226)
def lancet(origin,R,size):
    # A pointed, folded acanthus leaf with a dentate edge and incised midrib.
    axis=np.linspace(0.,1.,10)
    f=np.array([-1.,-.34,0.,.34,1.])
    x=(np.sin(axis*pi)**.541*(1.+.173*np.sin(axis*pi*9.)))[:,None]*f
    y=np.repeat(axis[:,None],5,axis=1)
    z=.153*np.sin(y*pi)+.17*y*y+.193*np.abs(x)**1.3+.069*(np.abs(f)[None,:]<.17)
    q=np.stack([x*.377,y,z],axis=2)*size
    t=np.arange(45).reshape(-1,5)[:,:-1]
    emit(q@R.T+origin,np.stack([t,t+1,t+5,t+5,t+1,t+6],axis=-1),.817,.18)
def grapes(origin,R=.0,s=1.,count=11):
    # A single vine with bunches and leaves cut into the surviving giant shaft.
    a=Ry(R)
    t=np.linspace(0.,1.,count*9)
    q=np.column_stack([.109*np.sin(t*count*2.081),t*count*.387,.045+.019*np.cos(t*count*2.8)])*s
    chain(q@a.T+origin,.023*s,ref=a[:,2],sides=6,age=.21)
    for j in range(count):
        sign=1. if j%2==0 else -1.
        center=q[j*9+4]+V([-.077*sign*s,0.,.031*s])
        for k in range(2):
            r=.246 if k==0 else .171
            offset=a@V([-.017*sign*s,.061*s,0.])
            lancet(origin+a@center+offset,a@Rz(sign*(1.18-.893*k)),r*s)
        angle=rnd(-.725,.716)
        for (x,y,z) in [(-1,0,0.),(.98,.24,-.275),(.0,-.396,.925),(-.694,-1.362,.35),(.791,-1.48,.23),(.093,-2.712,.46)]:
            point=origin+a@(center+.0491*s*(Ry(angle)@V([x,y,z])))
            q0=revolution([(-.057,.009),(-.031,.047),(.014,.053),(.043,.035),(.059,.003)],7)
            surface(q0*s,a,point,value=rnd(.784,.917),age=.235)

def remnant(x,z,h,w,stype=0,angle=.0):
    # Type 0 is the snapped stump, 1 a severed capital, 2 an upright
    # half-pier, 3 the surviving front order with the hanging vines.
    R=Ry(angle)
    P=V([x,H,z])
    def at(dx=0.,dy=0.,dz=0.):return P+R@V([dx,dy,dz])
    for size,y,t in [(w+.474,.113,.274),(w+.409,.297,.122),(w+.227,.397,.104),(w+.184,.481,.063)]:
        slab(at(0,y),(size,t,size+.046),R,wear=.024,age=.327,battered=.015)
    hit(at(0.,h*.5),(w+.173,h,w+.192),angle)
    if stype==3:
        # Circular entasis, tiny weathered flutes only where vine carving has gone.
        section=[(.454,.532),(.551,.566),(.649,.511),(.676,.472),(.733,.446),(.784,.449),(.844,.391)]
        section.extend([(y,.395-.0395*(y-.844)/(h-2.06)) for y in np.linspace(.897,h-1.18,19)])
        section.extend([(h-1.153,.414),(h-1.127,.431),(h-1.072,.418),(h-1.04,.391),(h-.614,.494),(h-.557,.537)])
        n=61
        Q=revolution(section,n)
        Q[6:-5,:,0::2]*=(1.+.026*np.cos(np.arange(n)*pi*2*19/n))[None,:,None]
        Q[7:-7]+=rnd(-.004,.004,Q[7:-7].shape)
        surface(Q,R,P,value=.859,age=.19)
        for k in range(6):
            yaw=k*pi/3.
            origin=at(.357*sin(yaw),.868,.357*cos(yaw))
            grapes(origin,angle+yaw,.937,round((h-2.113)/.364))
        for j in range(13):
            yaw=j*2*pi/13.
            point=at(.396*sin(yaw),h-1.08,.396*cos(yaw))
            lancet(point,R@Ry(yaw)@Rx(.212),.467)
            t=np.linspace(-pi*.43,pi*2.365,31)
            radius=np.linspace(.128,.022,len(t))
            tracery=np.column_stack([radius*np.cos(t),.19+radius*np.sin(t),.031+.051*np.sin(.37*t)])
            chain(tracery@(R@Ry(yaw)).T+point,.023,ref=(R@Ry(yaw))[:,2])
        cove(at(0,h-.513),R,1.234,1.25,.917)
        return
    roof=h-(.974 if stype>0 else .281)
    hh=roof-.462
    slab(at(0,.462+hh*.5),(w,hh,w+.074),R,wear=.043,battered=.036,val=rnd(.773,.861),age=.228)
    for j in [-1.,1.]:
        depth=w*.5+.06
        slab(at(j*(w*.5-.062),.498+hh*.5,depth),(.115,hh-.067,.113),R,wear=.017,battered=.015,val=.851,age=.227)
        slab(at(j*(w*.5-.128),.528+hh*.5,depth-.018),(.034,hh-.141,.072),R,wear=.007,val=.78,age=.243)
    if stype==0:
        shard(at(0.,h-.127),(.891,.436,w+.145),R,fracture=.274,val=.825)
        slab(at(.0,h-.26),(.82,.114,w+.159),R,wear=.034,age=.347,battered=.034)
        return
    grapes(at(.0,roof-1.598,.058+w*.5),angle,.951,4)
    for side in [-1.,1.]:
        for j in range(3):
            slab(at(.0,roof-.23+j*.091,.0),(w+.073+j*.04,.088,w+.132+j*.068),R,wear=.018,val=.8,age=.288)
        q=np.array([[.155,.043,.105],[.276,.388,.254],[.135,.556,.26],[.021,.514,.206],[.057,.431,.131]])
        q[:,0]*=side
        chain(curve(q,24)@R.T+at(0.,roof-.132,w*.5+.027),.072,ref=R[:,2],sides=9,scale=.9)
        lancet(at(.152*side,roof-.016,w*.5+.118),R@Rz(-.313*side),.241)
    if stype==1:
        shard(at(.047,roof+.266,.041),(w+.283,.711,w+.28),R@Rz(.123),fracture=.262,val=.877)
        cove(at(-.15,roof+.578,-.039),R@Rz(-.045),w*.829,w*.917,.884)
        # Prismatic splinters, with a deep, unsquared cut across one side.
        shard(at(.187,roof+.639,.0),(.446,.832,.937),R@Rz(.546),fracture=.296,val=.781)
    else:
        slab(at(.0,roof+.317),(w+.217,.649,w+.187),R,wear=.038,battered=.036,val=.813,age=.247)
        cove(at(0.,roof+.619),R,w+.242,w+.292)

def order():
    global group
    group='VineColumns'
    remnant(-1.64,-11.04,6.116,.862,3,-.008)
    remnant(-1.693,-12.441,6.02,.85,2,.017)
    remnant(-5.399,-11.528,6.148,.72,1,-.053)
    remnant(1.618,-12.383,5.947,.714,1,.077)
    remnant(5.752,-12.187,4.887,.711,1,.117)
    remnant(-8.372,-12.288,2.811,.743,0,.083)
    remnant(8.28,-13.189,2.264,.756,0,-.124)
    for x,z,h,style in [(-4.981,-16.46,4.912,1),(-1.497,-16.738,5.417,2),(1.631,-16.691,4.388,1),(5.797,-16.371,3.364,0)]:
        remnant(x,z,h,.641,style,rnd(-.085,.132))
    slab((-2.131,H+5.227,-12.436),(3.312,.459,.632),Ry(.014),wear=.032,battered=.043,val=.824,age=.27)
    for y,w,d in [(5.467,3.479,.788),(5.552,3.584,.804),(5.741,3.667,.872)]:
        slab((-2.168,H+y,-12.428),(w,.117,d),Ry(.013),wear=.028,battered=.026,val=.831)
    for x,z in [(-2.99,-10.892),(2.23,-11.06),(6.264,-11.4),(-8.19,-15.794),(8.527,-17.196)]:
        shard((x,H+.21,z),(1.166,.792,1.338),Ry(rnd(-.412,.488)),age=.376)
    for x,z,a in [(3.437,-15.026,-.618),(-8.823,-18.356,.194),(-3.733,-15.429,.628)]:
        baluster((x,H+.431,z),Ry(a)@Rz(1.671),1.832,True)

# The five separate trophy panels face north. Their raised carvings are
# individual silhouettes, not a common textured plane or a single wall.
SCREEN=25.686
def trophy(k):
    global group
    group='StoneScreens'
    half=[42.,34.,32.][abs(k)]
    p=Panel((-half-3.,-3.,half+3.,169.),.629)
    x,y=p.x,p.y
    r=np.minimum.reduce([y,165.-y,half-np.abs(x)])
    p.mask=r>.0
    p.z+=np.interp(r,[0.,1.,2.,3.,4.,5.2,6.,6.6,7.7,8.,9.,11.],[.0,1.,2.,1.7,2.3,2.1,1.2,1.,.4,.2,.0,.0])
    p.z+=np.where(r>8.,.233*np.cos(y*.2)+.33*np.sin(x*.23),.0)
    p.shade*=np.where((r>6.)&(r<10.),.767,1.)
    # Suspended ribbons, panoplies of banners and long ceremonial spears.
    for s in [-1.,1.]:
        X=s*(half-12.9)
        p.flourish([(s*1.2,141.),(X*.35,133.),(X*.64,130.),(X,136.)],1.813,2.467)
        p.flourish([(X,134.),(X*.81,129.),(X*.86,122.),(X,118.)],1.201,1.53)
        p.petal((X*.77,134.),(X*.615,136.),(X*.83,144.),2.,1.83)
        for i in range(3):p.bud((X*(.611+.091*i),134.-1.76*i),1.682,1.62)
        spear=np.array([[-s*12.,37.],[X*.915,146.]])
        p.cut(spear,1.022,1.77)
        p.petal(spear[1],(X*.966,149.),(X,154.),1.81,2.06)
        p.bud((X*.908,145.),2.,1.764)
        # Ribbon folds catch grazing light on the edge facing the fountain.
        for j in range(3):
            a0=4.*j
            p.flourish([(s*(18.-a0),133.),(s*(21.-a0),127.),(s*(17.-a0),115.),(s*(19.-a0),106.)],2.491,1.76)
    # Different silhouettes for the compass order, breastplates and drums.
    if k==0:
        cap=np.hypot(x*.777,y-71.)
        p.z+=np.clip(13.-cap*.77,.0,4.61)
        t=np.linspace(0.,pi*2.,73)
        p.cut(np.column_stack([19.73*np.cos(t),72.+12.73*np.sin(t)]),1.984,3.13)
        p.cut(np.column_stack([15.84*np.cos(t),72.+10.18*np.sin(t)]),1.016,1.51)
        for j in range(13):
            p.bud((20.*cos(j*pi/6.5),72.+13.*sin(j*pi/6.5)),1.841,2.267)
        for s in [-1.,1.]:
            p.petal((s*5.,87.),(s*10.,96.),(s*5.,104.),4.261,3.116)
            # Crossed, moulded barrels, cascabel and stepped collars.
            center=np.array([s*27.,19.])
            delta=np.array([-s*52.,37.])
            p.cut([center,center+delta],4.56,4.74)
            for j in [.034,.107,.215,.648,.764,.882,.947]:
                c=center+delta*j
                t=unit(np.array([s*37.,52.]))*(5.125 if j<.86 else 6.47)
                p.cut([c-t,c+t],1.214,1.978)
        for j in range(7):
            for i in range(8-j):
                p.bud(((i-(7.-j)*.5)*6.14,11.81+j*4.219),2.388,2.529)
        shield(p,.0,109.,.946)
        leaf_scroll(p,(.0,143.),.692)
    elif abs(k)==1:
        # Rounded cuirass, scrolling gorget, skirt, quiver and battle standards.
        chest=np.hypot(x*.78,(y-101.)*.859)
        p.z+=np.clip((13.47-chest)*1.471,.0,6.267)
        p.z+=np.clip(11.-np.hypot(x,y-87.),.0,4.)
        p.flourish([(-11.,109.),(0.,104.),(11.,109.)],1.42,1.745)
        for s in [-1.,1.]:
            for j in range(4):
                p.petal((s*(7.+j*2.),112.),(s*(12.+2.*j),110.),(s*(9.+3.*j),100.),2.271,1.864)
            p.flourish([(s*9.,90.),(s*8.,83.),(s*13.,76.),(s*14.,70.)],3.012,2.49)
            p.cut([(s*19.,29.),(-s*21.,76.)],1.924,2.681)
            for j in range(3):
                p.cut([(s*(18.+j*.36),33.+j*2.),(s*(14.-j*.48),29.+j*2.)],.843,1.37)
            p.petal((s*10.,57.),(s*14.,56.),(s*19.,51.),2.48,1.793)
        for i in range(3):
            p.flourish([(-9.,88.-3.*i),(0.,86.-3.*i),(9.,88.-3.*i)],1.36,1.448)
        leaf_scroll(p,(0.,142.),.672,np.sign(k))
        leaf_scroll(p,(1.,23.),.777,-np.sign(k))
    else:
        # Shield and drum skins are cut at a tilt.
        for j,c in enumerate([(-8.,98.),(8.,88.)]):
            t=np.linspace(0.,2*pi,45)
            p.bud(c,11.9,4.56)
            p.cut(np.column_stack([c[0]+10.37*np.cos(t),c[1]+8.467*np.sin(t)+np.cos(t)*4.372]),1.413,2.373)
            for i in range(5):
                u=c[0]+(i-2)*3.91
                p.cut([(u,c[1]-6.),(u+2.,c[1]-13.)],.92,1.615)
        for s in [-1.,1.]:
            p.cut([(s*17.,59.),(-s*17.,76.)],1.927,2.765)
            p.cut([(s*16.,38.),(-s*17.,62.)],3.163,3.148)
            p.bud((s*16.,38.),4.43,3.08)
            p.bud((-s*17.,62.),4.616,3.18)
            p.petal((s*9.,39.),(s*12.,32.),(s*13.,27.),2.862,2.746)
        leaf_scroll(p,(.0,126.),.678,-np.sign(k))
        leaf_scroll(p,(.0,24.),.73,np.sign(k))
    if k in (-2,1):
        p.fracture([(-half,36.),(-half+4.,33.),(-half+5.,29.),(-half+11.,27.)],.629,2.)
    X=1.923*k
    p.make((X,1.237,SCREEN-.141),.01231,-23.87,Ry(pi),wear=.531,res=2,detail=.332,material=.803,age=.329)
    hit((X,2.218,SCREEN),(half*.025,2.013,.381))
    # Neatly dressed edge on each upright slab.
    for d in [-1.,1.]:
        slab((X+.01231*(half-1.)*d,2.251,SCREEN),(.046,2.026,.353),wear=.01,age=.225,val=.784)

def obelisk(pos):
    x,y,z=pos
    for a,b,w in [(0.,.122,.992),(.126,.089,.874),(.207,.277,.778),(.493,.067,.875),(.567,.087,.966),(.643,.078,.769)]:
        slab((x,y+a+b*.5,z),(w,b,w),wear=.015,val=.793)
    for j in range(4):
        yaw=.785+pi*.5*j
        surface(revolution([(-.12,.0),(-.112,.073),(-.064,.122),(.031,.145),(.096,.091),(.109,.0)],11),I,(x+.414*sin(yaw),y+.748,z+.414*cos(yaw)),value=.816)
    slab((x,y+.754,z),(.622,.147,.621),wear=.017,age=.27)
    v=revolution([(.8,.582),(.932,.582),(2.573,.183),(2.616,.178)],4)
    R=Ry(pi*.25)
    surface(v,R,pos,flat=True,value=.817,age=.238)
    for j in range(4):
        R=Ry(pi*.5*j)
        A=R@Rx(-.169)
        base=V(pos)+R@V([0.,.906,.416])
        for s in [-1.,1.]:
            q=np.linspace(0.,1.,18)
            pts=np.column_stack([s*(.334-.242*q),1.654*q,np.zeros(len(q))])
            chain(pts@A.T+base,.022,ref=R[:,2],sides=7,value=.886)
            q=np.column_stack([s*(.272-.19*q),1.67*q,np.zeros(len(q))])
            chain(q@A.T+base,.012,ref=R[:,2],sides=6,value=.711)
        for s in [-1.,1.]:
            q=curve([(0.,.113,.008),(s*.122,.169,.03),(s*.122,.27,.03),(s*.067,.313,.03),(0.,.267,.03)],21)
            chain(q@A.T+base,.019,ref=R[:,2])
            lancet(base+A@V([0.,.276,.012]),A@Rz(s*.281),.212)
    slab((x,y+2.606,z),(.289,.063,.289),wear=.011)
    slab((x,y+2.678,z),(.344,.086,.344),wear=.014)
    surface(revolution([(2.725,.127),(2.739,.139),(2.802,.097),(2.857,.054),(2.883,.0)],15),I,pos,value=.861)
    hit((x,y+1.397,z),(.588,2.812,.588))

def screen():
    global group
    group='ScreenFooting'
    # Low surviving dais, gaps deliberately align with centre approach.
    for row in range(5):
        z=22.067+.718*row
        for j in range(-3,4):
            if row==0 and abs(j)>1:continue
            if row==1 and abs(j)>2:continue
            slab((j*1.038,.071,z),(1.034,.154,.712),wear=.021,age=.449,battered=.017,val=rnd(.758,.937))
    hit((0.,.049,23.907),(4.152,.169,3.597))
    hit((0.,.001,21.893),(3.142,.143,.802),0.,-.164)
    for k in range(-4,5):
        x=1.921*k
        for z,w,h,d,y in [(0.,1.913,.181,1.137,.107),(.0,1.917,.666,.866,.519),(.0,1.934,.094,.929,.883),(.0,1.943,.071,1.012,.968),(.0,1.931,.067,1.121,1.037)]:
            slab((x,y,SCREEN+z),(w,h,d),wear=.018,age=.36,val=rnd(.71,.823))
        hit((x,.552,SCREEN),(1.898,1.104,1.016))
        for s in [-1.,1.]:
            for y in [.279,.786]:
                slab((x,y,SCREEN+s*.451),(1.482,.042,.051),wear=.008,val=.786)
            for dx in [-.737,.737]:
                slab((x+dx,.539,SCREEN+s*.459),(.034,.534,.063),wear=.007,val=.814)
        for j in range(10):
            a=pi*j/5.
            r=.162
            ro=Ry(pi)@Rz(a)
            o=V([x,.528,SCREEN-.448])+ro@V([0.,.038,0.])
            lancet(o,ro,r)
    for k in range(-2,3):
        slab((1.921*k,1.144,SCREEN),(1.233,.219,.596),wear=.018,age=.316)
        slab((1.921*k,1.233,SCREEN),(1.155,.044,.537),wear=.01,age=.233,val=.805)
    for s in [-1.,1.]:
        for x in [4.769,5.283]:
            slab((x*s,2.471,SCREEN),(.451,2.809,.516),Ry(.13*s),wear=.037,age=.277,battered=.028,val=.857)
            slab((x*s,3.967,SCREEN),(.461,.178,.529),Ry(.12*s),wear=.025,age=.277,val=.819)
            hit((x*s,2.536,SCREEN),(.48,2.945,.532))
            grapes(V([x*s,3.339,SCREEN-.253]),pi+.12*s,.561,3)
        obelisk((6.99*s,1.054,SCREEN))
        for x in [6.006,7.874]:
            for j in range(4):
                surface(revolution([(-.061,.079),(-.054,.113),(.0,.124),(.046,.109),(.061,.086)],14),Rz(pi/2),(x*s+.121*(j-1.5),1.18,SCREEN-.147),value=.788)
    for k in range(-2,3):trophy(k)

def ropewalk(nodes,h=.64,posts=1.96,metal=False,double=False):
    """Rust-brown stanchions, iron sleeves and catenaries around each viewing spot."""
    path=V(nodes,dtype=float)
    sample=[path[0]]
    for p,q in zip(path[:-1],path[1:]):
        n=max(1,int(round(np.linalg.norm(q-p)/posts)))
        sample.extend(p+(q-p)*(k+1)/n for k in range(n))
    for i,p in enumerate(sample):
        r=.061 if metal else .054
        if metal:
            slab(p+[0.,h*.5,0.],(.091,h,.091),val=.74,age=.228,soil=2.11,wear=.006)
        else:
            surface(revolution([(-.042,.041),(.006,r*1.127),(.037,r*1.15),(.044,r),(h-.061,r),(h-.041,r*1.098),(h-.02,r*1.141),(h,r*.847),(h+.003,.0)],10),I,p,value=.84,age=.2,soil=2.11)
        for top in ([h-.093,.336] if double else [h-.093]):
            surface(revolution([(top-.024,r*1.056),(top-.017,r*1.19),(top+.019,r*1.19),(top+.026,r*1.083)],9),I,p,value=.827,age=.115,soil=2.1)
        if i==0:continue
        q=sample[i-1]
        gap=np.linalg.norm(p-q)
        yaw=atan2((q-p)[2],(p-q)[0])
        normal=Ry(yaw)[:,2]
        hit((p+q)*.5+[0.,h*.5,0.],(gap+.059,h+.034,.114),yaw)
        for top in ([h-.093,.336] if double else [h-.093]):
            a=np.linspace(.0,1.,16)
            cable=p+(q-p)*a[:,None]
            cable[:,1]+=top-(.013 if metal else .13*gap)*(1.-(2.*a-1.)**2)
            chain(cable,.016 if metal else .012,ref=normal,sides=6,value=.692,age=.837,soil=2.08)

def visiting():
    global group
    group='VisitorEdge'
    for s in [-1.,1.]:
        ropewalk([(s*1.671,.0,20.793),(s*5.722,.0,20.982),(s*8.79,.0,22.478),(s*9.315,.0,25.369)],.656,1.872)
        ropewalk([(s*4.294,0.,7.349),(s*7.516,0.,7.318),(s*9.746,0.,5.85),(s*9.767,0.,2.673)],.595,1.75)
        # Chipped flags at the passage. An open strip links the two side stairs.
        for j in range(13):
            z=7.514+rnd(-.054,.081)+.592*j
            w=rnd(.55,1.104)
            x=s*(.029+w*.5)+.176*cos(j*.735)
            if s>0 and j>9:continue
            slab((x,.037,z),(w,.103,.569),Ry(rnd(-.016,.069)),wear=.024,battered=.017,age=.441,val=rnd(.571,.752))
        for j in range(61):
            x=s*rnd(.914,9.487)
            z=rnd(2.3,7.127)
            r=rnd(.061,.281)
            shard((x,r*.212,z),(r,r*.624,r*rnd(.492,1.5)),Ry(rnd(-pi,pi)),val=rnd(.461,.785),age=.536)
        # Eroded brick fragments in the lee of each parapet.
        for j in range(22):
            x=s*rnd(1.827,9.517)
            z=rnd(-4.453,-3.556)
            slab((x,.058,z),(.247,.112,.16),Ry(rnd(-pi,pi))@Rx(rnd(-.3,.4)),wear=.015,
                 val=rnd(.478,.732),age=.442,soil=rnd(.414,.834),battered=.022)
    # Quiet base of the channel, with the view through the sculpture kept open.
    for j in range(4):
        slab((.21*sin(j*1.63),.017,6.698-.714*j),(1.633,.084,.684),Ry(.07*cos(j)),wear=.028,age=.413,val=.662)

def contents(batch):
    p,n,uv,f=zip(*batch)
    v=np.concatenate(p)
    norm=np.concatenate(n)
    color=np.concatenate(uv)
    off=np.cumsum([0]+list(map(len,p)))
    tri=np.concatenate([a+r for a,r in zip(f,off)]).astype(np.int32)
    assert np.isfinite(v).all() and np.isfinite(norm).all() and np.isfinite(color).all()
    assert np.min(tri)>=0 and np.max(tri)<len(v)
    norm[np.linalg.norm(norm,axis=1)<.01]=[0.,1.,0.]
    return v,norm,color,tri

def simplify(v,n,u,f,cell):
    # Separate silhouettes are retained in the close meshes. The distant
    # impostor is still true geometry, welded only within a small spatial bin.
    q=np.floor((v+64.)/cell).astype('int64')
    key=q[:,0]+(q[:,1]<<18)+(q[:,2]<<36)
    _,inv,cnt=np.unique(key,return_inverse=True,return_counts=True)
    def mean(a):return np.stack([np.bincount(inv,weights=b)/cnt for b in a.T],axis=1)
    tri=inv[f]
    tri=tri[(tri[:,0]!=tri[:,1])&(tri[:,1]!=tri[:,2])&(tri[:,2]!=tri[:,0])]
    smoothed=unit(mean(n))
    smoothed[np.linalg.norm(smoothed,axis=1)<.1]=[0.,1.,0.]
    return mean(v),smoothed,mean(u),tri

def write(target=None):
    data=bytearray()
    def pack(fmt,*values):data.extend(struct.pack('<'+fmt,*values))
    total=0
    group_data={name:contents(parts) for name,parts in groups.items()}
    # Subtle cavity darkening, sampled only above the visible face. No
    # directional illumination is baked into the stone or the foliage.
    step=.12
    if target is None:
        minimum=np.array([-18.,-2.,-28.])
        grid=np.zeros((301,118,474),'f')
        target=P
    else:
        minimum=np.floor(np.min([v.min(axis=0) for v,n,u,f in group_data.values()],axis=0)-1.)
        maximum=np.ceil(np.max([v.max(axis=0) for v,n,u,f in group_data.values()],axis=0)+1.)
        cells=np.ceil((maximum-minimum)/step).astype(int)
        grid=np.zeros(cells,'f')
    for v,n,u,t in group_data.values():
        sample=np.rint((v-minimum)/step).astype(int)
        grid[tuple(sample.T)]=1.
    near=smooth(grid,1.42)
    far=smooth(grid,3.191)
    for name,(v,n,u,f) in group_data.items():
        occlusion=np.zeros(len(v))
        for g,w,r in [(near,.517,.121),(far,.661,.299)]:
            pt=np.rint((v+n*r-minimum)/step).astype(int)
            occlusion+=g[tuple(pt.T)]*w
        height=np.maximum(.0,v[:,1])
        contact=np.maximum(np.exp(-height/.263),
                 np.exp(-np.abs(v[:,1]-H)/.154)*(v[:,2]<-5.9))
        u[:,3]*=np.clip((1.-.277*contact)*(1.-np.clip(occlusion-.037,.0,.36)),.432,1.)
    pack("I",len(group_data))
    for name,(v,n,uv,f) in group_data.items():
        text=name.encode("ascii")
        pack("I",len(text));data.extend(text)
        cell=.132 if name in ['StoneScreens','ShellCrown','Orders','SwansNeck','WaterArch'] else .219
        low=simplify(v,n,uv,f,cell)
        skip_low=name=='DaisyBed'
        distance=57. if name in ['StoneScreens','ShellCrown','ScreenFooting','Orders'] else 72.
        pack("ff",distance,184. if skip_low else 319.)
        print(' %-17s %6d / %5d triangles'%(name,len(f),len(low[3])))
        total+=len(f)
        for p,q,u,tri in [(v,n,uv,f),low]:
            # Godot uses clockwise triangles. Pack complete float streams so
            # the runtime never enters a per-vertex GDScript loop.
            pack("II",len(p),len(tri))
            for source,precision in [(p,4096.),(q,1024.),(u[:,:2],256.),(u[:,2:],256.)]:
                data.extend((np.round(source*precision)/precision).astype('<f4').tobytes())
            data.extend(tri[:,::-1].astype('<i4').tobytes())
    pack("I",len(boxes))
    data.extend(V(boxes).astype('<f4').tobytes())
    out=struct.pack("<4sI",b"YMR3",len(data))+zlib.compress(bytes(data),6)
    temp=target.with_suffix('.tmp')
    temp.write_bytes(out)
    temp.replace(target)
    print('%d faces, %d collision shapes, %d bytes compressed'%(total,len(boxes),len(out)))
def main():
    t=time.perf_counter()
    arch();acanthus();reverse();jambs()
    foundation();pool()
    stage();order();screen();visiting()
    write()
    print("Baked in %.2f s"%(time.perf_counter()-t))
if __name__=='__main__':
    main()
