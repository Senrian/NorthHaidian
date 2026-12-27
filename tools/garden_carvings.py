"""Offline carved figures for the Summer Palace. No runtime meshing.
Build with numpy, scipy, scikit-image and fast-simplification.
Coordinates Y-up, +Z faces front. Geometry and ambient occlusion are original.
"""
from pathlib import Path
import struct
from math import sin, cos, pi
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from skimage.measure import marching_cubes
import fast_simplification as simplify

OUT = Path(__file__).parents[1]/"game/field/carvings.bin"
F = np.float32


class Sculpture:
    """Narrow-band carving operations in a regular metric lattice."""
    def __init__(self, bounds, scale):
        self.lo = np.array(bounds[0],dtype=F)
        self.unit=1./scale
        self.dim = np.ceil((np.array(bounds[1])-self.lo)*scale).astype(int)
        self.d = np.full(tuple(self.dim),0.38,F)

    def _slices(self,a,b):
        start=np.maximum(((np.array(a)-self.lo)/self.unit).astype(int)-1,0)
        stop=np.minimum(((np.array(b)-self.lo)/self.unit).astype(int)+2,self.dim)
        st=tuple(map(slice,start,stop))
        x,y,z=np.ogrid[st]
        return st, [s.astype(F)*self.unit+o for s,o in zip([x,y,z],self.lo)]

    def _blend(self,s,d,k,cut):
        old=self.d[s]
        if cut:old=-old
        h=np.maximum(k-np.abs(old-d),0)
        v=np.minimum(old,d)-h*h/(4*k)
        self.d[s]= -v if cut else v

    def ball(self,center,r,k=.018,cut=False):
        p=np.array(center,F)
        r=np.broadcast_to(np.array(r,F),(3,))
        pad=r*(1+(k+.025)/r.min())
        st,coords=self._slices(p-pad,p+pad)
        sq=sum(((x-c)/v)**2 for x,c,v in zip(coords,p,r))
        self._blend(st,(np.sqrt(sq)-1.)*r.min(),k,cut)

    def chain(self,pts,k=.013,cut=False):
        for u,v in zip(pts,pts[1:]):
            a,b=np.array(u[:3],F),np.array(v[:3],F)
            radius=max(u[3],v[3])+k+.032
            st,coords=self._slices(np.minimum(a,b)-radius,np.maximum(a,b)+radius)
            delta=b-a
            rel=[x-y for x,y in zip(coords,a)]
            t=np.clip(sum(p*q for p,q in zip(rel,delta))/np.dot(delta,delta),0.,1.)
            d=np.sqrt(sum((x-t*y)**2 for x,y in zip(rel,delta)))-u[3]-t*(v[3]-u[3])
            self._blend(st,d,k,cut)

    def make(self,out,counts,erosion=.0025):
        noise=np.random.default_rng(821).standard_normal(self.d.shape,dtype=F)
        self.d+=gaussian_filter(noise,1.84)*erosion*6
        self.d=gaussian_filter(self.d,.63)
        verts,faces,_,_=marching_cubes(self.d,level=0.,allow_degenerate=False)
        # Local occlusion catches the channels between curls, paws, horns and hide.
        ambient = []
        for radius in (1.8,5.8,13.):
            ambient.append(gaussian_filter((self.d<0.).astype(F),radius))
        gradient=np.gradient(self.d)
        for target in counts:
            pos,idx=simplify.simplify(verts,faces,target_count=target,agg=8.)
            pos=pos.astype(F)
            normal=np.column_stack([map_coordinates(c,pos.T,order=1) for c in gradient])
            normal/=np.maximum(np.linalg.norm(normal,axis=-1)[:,None],.0001)
            ao=sum(map_coordinates(c,pos.T,order=1) for c in ambient)/3.
            ao=np.clip(1.11-(ao-.33)*1.57,.35,1.)
            pos=pos*F(self.unit)+self.lo
            # Godot uses clockwise front faces.
            a,b,c=pos[idx].transpose(1,0,2)
            side=(np.cross(c-a,b-a)*normal[idx].mean(axis=1)).sum(-1)
            if np.sum(side)<0:idx=idx[:,::-1]
            print(f"{len(pos)} vertices, {len(idx)} triangles, bounds {pos.min(0)} .. {pos.max(0)}")
            out.write(struct.pack("<II",len(pos),idx.size))
            out.write(pos.astype("<f4").tobytes())
            out.write(normal.astype("<f4").tobytes())
            out.write((ao*255.).astype("u1").tobytes())
            out.write(idx.astype("<i4").tobytes())


def lion(guardian=False):
    """Ming-Qing guardian posture. Hollow muzzle, spiral mane and a brocade ball."""
    s=Sculpture(([-.61,-.085,-.56],[.61,1.49,.84]),142)
    ball,tube=s.ball,s.chain
    # Haunches, lifted rib cage, folded hind legs, paws and individually cut toes.
    ball((0,.354,-.096),(.316,.344,.31),.096)
    tube([(0,.33,-.119,.256),(0,.611,.012,.264),(0,.806,.13,.239)],.142)
    ball((0,.612,.083),(.295,.263,.268),.07)
    for sign in [-1.,1.]:
        ball((sign*.244,.23,-.095),(.154,.225,.24),.057)
        ball((sign*.25,.086,.038),(.109,.081,.204))
        tube([(sign*.212,.592,.121,.099),(sign*.208,.392,.274,.079),
              (sign*.187,.19,.293,.07),(sign*.2,.097,.34,.079)],.046)
        ball((sign*.204,.069,.384),(.116,.072,.133))
        for digit in [-1,0,1]:
            ball((sign*(.193+digit*.064),.045,.481-.016*abs(digit)),(.038,.043,.056),.01)
        tube([(sign*.161,.613,.289,.031),(sign*.188,.343,.348,.021),
              (sign*.202,.191,.351,.019)])
    if not guardian:
        ball((0,.106,.467),.104)
        for j in range(6):
            a=j*pi/3
            tube([(.105*sin(a)*cos(t),.106+.105*sin(t),.467+.105*cos(a)*cos(t),.009)
                  for t in np.linspace(-1.42,1.42,12)],.005)
    # Raised collar, bell and scalloped bib.
    tube([(.32*sin(t),.635-.085*cos(t),.069+.256*cos(t),.036) for t in np.linspace(-pi,pi,30)])
    ball((0,.508,.338),(.087,.078,.049),.009)
    for j in range(11):
        a=j*pi*2/11
        ball((.1*sin(a),.508+.082*cos(a),.32),(.023,.03,.03),.008)
    tube([(0,.477,.351,.017),(0,.429,.36,.045),(0,.4,.375,.029)])
    # Head, jaw, chin and carved grin.
    ball((0,.933,.174),(.327,.293,.286),.084)
    ball((0,.853,.335),(.281,.171,.171),.04)
    ball((0,.729,.413),(.186,.084,.119),.031)
    for side in [-1.,1.]:
        ball((side*.114,.848,.457),(.133,.086,.077))
        ball((side*.236,.89,.37),(.084,.081,.068))
    tube([(x,.807+.041*(x/.22)**2,.52-.077*(x/.22)**2,.022 if guardian else .034) for x in np.linspace(-.21,.21,17)],.009,True)
    for side in [-1.,1.]:
        ball((side*.101,.814,.51),(.015,.03,.014),.004)
        # Hollow sockets, rounded lids and a high carved eyebrow.
        ball((side*.139,1.016,.428),(.107,.087,.074),.01,True)
        ball((side*.144,1.012,.399),(.069,.057,.067),.005)
        ball((side*.141,1.014,.459),(.024,.023,.012),.005,True)
        tube([(side*.032,1.082,.449,.044),(side*.112,1.109,.418,.049),
              (side*.216,1.106,.377,.042),(side*.27,1.153,.29,.025)],.019)
        tube([(side*.205,1.1,.098,.089),(side*.334,1.187,.102,.074),
              (side*.38,1.192,.18,.042)],.033)
        ball((side*.337,1.196,.181),(.048,.055,.036),.009,True)
        # Curled moustache and tendrils.
        for i in range(3):
            tube([(side*.106,.881+i*.022,.516-i*.016,.011),(side*.223,.872+i*.021,.443,.012),
                  (side*.29,.936+i*.026,.358,.009)],.008)
    ball((0,1.009,.414),(.071,.14,.093),.031)
    ball((0,.935,.516),(.126,.068,.058),.018)
    for side in [-1.,1.]:
        ball((side*.073,.924,.562),(.034,.019,.022),.009,True)
    # Locks in five staggered rows. Individual grooves cut a twisting pattern.
    for j in range(6):
        y=.686+j*.11
        r=[.28,.334,.348,.353,.31,.198][j]
        count=9 if j==5 else 15
        for i in range(count):
            a=pi*2*(i+.5*(j%2))/count
            if cos(a)>.596 and j<5:continue
            q=np.array([r*sin(a),y,.118+r*cos(a)])
            ball(q,(.077,.083,.078),.019)
            normal=np.array([sin(a),.18,cos(a)])
            tangent=np.array([cos(a),0,-sin(a)])
            def curl(t):
                rad=.053*(1.-t*.108)
                return (*list(q+normal*(.072-.0022*(7-t))+rad*(tangent*cos(t)+np.array([0,sin(t),0]))),.009)
            tube([curl(t) for t in np.linspace(0,7,12)],.004,True)
    ball((0,1.274,.147),(.167,.088,.178),.021)
    for t in np.linspace(0,pi*2,7,endpoint=False):
        ball((.112*sin(t),1.312,.157+.112*cos(t)),.06)
    # Curving tail up the back.
    tube([(.11,.196,-.309,.052),(.226,.31,-.34,.063),(.177,.443,-.392,.066),
          (.038,.551,-.358,.074),(-.064,.661,-.281,.057),(-.144,.704,-.23,.049)],.02)
    return s


def ox():
    """A reclining cast bronze ox. Folded forefeet, weight on the rear hip."""
    s=Sculpture(([-.94,-.06,-1.48],[.98,1.76,1.67]),87)
    ball,tube=s.ball,s.chain
    ball((0,.485,-.235),(.56,.442,.968),.112)
    ball((-.021,.517,-.714),(.486,.429,.486),.146)
    ball((0,.578,.297),(.462,.544,.49),.173)
    tube([(0,.752,.33,.308),(.018,.91,.601,.283),(.14,1.1,.817,.219)],.139)
    ball((.016,.558,.643),(.178,.402,.295),.062)
    for i in range(5):
        tube([(-.152,.838-i*.064,.719-i*.018,.014),(.0,.769-i*.064,.92-i*.012,.026),
              (.138,.863-i*.064,.728-i*.021,.014)],.009)
    for sign in [-1.,1.]:
        ball((sign*.391,.314,-.718),(.235,.293,.428),.12)
        ball((sign*.372,.496,.287),(.142,.389,.257),.052)
        tube([(sign*.401,.32,-.76,.139),(sign*.491,.223,-.466,.139),
              (sign*.466,.145,-.245,.089),(sign*.443,.129,-.072,.077)],.061)
        tube([(sign*.351,.454,.356,.131),(sign*.384,.194,.642,.107),
              (sign*.339,.131,.63,.078),(sign*.214,.114,.335,.055)],.047)
        ball((sign*.413,.103,-.094),(.109,.082,.132))
        ball((sign*.225,.113,.312),(.082,.06,.112))
        for i in range(3):
            tube([(sign*(.301+i*.04),.28,.318,.017),(sign*(.291+i*.043),.438,.459,.012)],.013)
    # Head turns to the side; dewlap, cheekbones and lips.
    ball((.124,1.139,.895),(.265,.266,.328),.104)
    tube([(.145,1.211,1.025,.15),(.042,1.052,1.241,.135),(-.037,.977,1.362,.123)],.068)
    ball((-.036,.953,1.375),(.191,.105,.134),.03)
    ball((-.026,.851,1.311),(.142,.071,.133),.047)
    tube([(.117,.95,.978,.138),(-.032,.871,1.313,.099)],.054)
    for sign in [-1.,1.]:
        x=.101+.184*sign
        ball((x,1.155,1.098),(.083,.058,.071))
        ball((x-.018,1.158,1.15),(.063,.034,.052),.009,True)
        ball((x-.02,1.154,1.134),(.042,.027,.033),.005)
        tube([(x-.039,1.193,1.151,.022),(x+.073*sign,1.22,1.068,.028),
              (x+.097*sign,1.196,.979,.019)],.015)
        ball((-.044+sign*.101,.991,1.467),(.049,.031,.044),.008,True)
        # Broad crescent horns taper back toward the forehead.
        tube([(.117+.125*sign,1.316,.856,.088),(.12+.283*sign,1.375,.81,.072),
              (.12+.445*sign,1.447,.772,.058),(.12+.499*sign,1.531,.789,.041),
              (.12+.471*sign,1.609,.862,.024),(.12+.411*sign,1.634,.945,.009)],.023)
        tube([(.107+.18*sign,1.188,.846,.065),(.12+.371*sign,1.155,.741,.086),
              (.12+.493*sign,1.177,.724,.021)],.021)
        ball((.12+.373*sign,1.177,.819),(.099,.046,.064),.008,True)
    tube([(-.161,.895,1.399,.011),(-.048,.889,1.464,.014),(.089,.886,1.441,.013)],.008,True)
    tube([(-.081,.662,-1.138,.048),(-.279,.461,-1.108,.046),(-.49,.252,-.993,.045),
          (-.605,.17,-.771,.039),(-.615,.143,-.446,.051),(-.595,.121,-.323,.088),
          (-.555,.083,-.204,.04)],.016)
    return s


def main():
    with OUT.open("wb") as f:
        f.write(b"JA01")
        lion().make(f,(8720,1360,260))
        ox().make(f,(20480,2872,700),.0017)


if __name__=="__main__":
    main()
