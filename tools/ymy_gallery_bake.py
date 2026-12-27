"""Build the remaining three Xiyanglou studies. Run next to ymy_stone_bake.py.
Uses the packages from tools/requirements.txt. Distances are in metres. Axes
were adapted to the existing, shortened park loop and its three landings.

Site views used as visual references, without copying textures or photographs:
Haiyantang   https://www.yuanmingyuanpark.cn/ts/tjj/202005/t20200514_4404367.html
Fangwaiguan  https://www.yuanmingyuanpark.cn/ts/tjj/202005/t20200514_4404349.html
Xieqiqu      https://www.yuanmingyuanpark.cn/ts/tjj/202005/t20200514_4404332.html
North pool   https://www.yuanmingyuanpark.cn/ts/tjj/202005/t20200514_4404336.html
Fountain history https://www.yuanmingyuanpark.cn/cgll/zyjd/ccy/201101/t20110105_231511.html
"""
import argparse, math, time
import ymy_stone_bake as st
from ymy_stone_bake import (V,I,Rx,Ry,Rz,np,pi,cos,sin,sqrt,atan2,Panel,
    curve,slab,ashlar,shard,chain,emit,quads,hit,surface,revolution,unit,
    shield,leaf_scroll,lancet,baluster,ropewalk,relief_noise)

# Keep the random generator shared with the sculptor, but reset its seed for
# each property so the output is the same whether built alone or in a batch.
rnd=st.rnd
UP=V([0.,1.,0.])
def region(name):
    st.group=name

def patch(points,rev=False,**kwargs):
    v=V(points)
    ny,nx,_=v.shape
    a=np.arange(nx*(ny-1)).reshape(-1,nx)[:,:-1]
    f=np.stack([a,a+1,a+nx,a+nx,a+1,a+nx+1],axis=-1).reshape(-1,3)
    emit(v,f[:,::-1] if rev else f,**kwargs)

def prism(p,size,R=I,**kwargs):
    # Square stock for ironwork. Six independent faces preserve the hard edge.
    p=V(p)
    x,y,z=V(size)*.5
    q=V([[-x,-y,-z],[x,-y,-z],[x,-y,z],[-x,-y,z],
         [-x,y,-z],[x,y,-z],[x,y,z],[-x,y,z]])@R.T+p
    face=V([[0,1,2,3],[4,7,6,5],[0,4,5,1],[1,5,6,2],[2,6,7,3],[3,7,4,0]])
    quads(*[q[face[:,j]] for j in range(4)],**kwargs)
def stock(a,b,width,depth=None,**kwargs):
    a,b=V(a),V(b)
    axis=unit(b-a)
    out=unit(np.cross(axis,[0.,1.,0.]))
    if np.linalg.norm(out)<.5:out=V([0.,0.,1.])
    R=np.stack([unit(np.cross(axis,out)),axis,out],axis=1)
    prism((a+b)*.5,(width,np.linalg.norm(b-a),depth or width),R,**kwargs)

def fence(nodes,height=.885,spacing=1.82,closed=False):
    path=V(nodes,dtype=float)
    if closed:path=np.vstack([path,path[0]])
    iron={'soil':2.068,'value':.836,'age':.344}
    trim={'soil':2.029,'value':.884,'age':.173}
    loc=[path[0]]
    for a,b in zip(path[:-1],path[1:]):
        n=max(1,int(np.linalg.norm(a-b)/spacing+.5))
        loc.extend(a+(b-a)*t/n for t in range(1,n+1))
    for i,a in enumerate(loc):
        if i or not closed:
            prism(a+UP*(height*.5),(.083,height,.083),**iron)
            prism(a+UP*.087,(.103,.157,.103),**trim)
            prism(a+UP*height,(.127,.043,.127),**trim)
            prism(a+UP*(height+.036),(.096,.041,.096),**iron)
        if i==0:continue
        b=loc[i-1]
        for offset in [.09,height-.041]:
            stock(a+UP*offset,b+UP*offset,.046,.049,**iron)
        for offset in [height-.227]:
            stock(a+UP*offset,b+UP*offset,.023,.03,**iron)
        count=max(2,int(round(np.linalg.norm(b-a)/.163)))
        for j in range(1,count):
            p=a+(b-a)*j/count
            prism(p+UP*(.028+.5*height),(.024,height-.102,.023),**iron)
        yaw=atan2((a-b)[2],(b-a)[0])
        hit((a+b)*.5+UP*height*.5,(np.linalg.norm(a-b)+.031,height,.097),yaw)
def rope(nodes,height=.627,spacing=1.808):
    ropewalk(nodes,height,spacing,False,True)
    # The iron stock supports two lengths of actual sagging braided rope.
    # A short ferrule and shallow laid-colour rings distinguish them from fences.
    path=V(nodes,dtype=float)
    loc=[path[0]]
    for a,b in zip(path[:-1],path[1:]):
        n=max(1,int(round(np.linalg.norm(a-b)/spacing)))
        loc.extend(a+(b-a)*t/n for t in range(1,n+1))
    for a in loc:
        for y,w,h in [(height+.014,.131,.036),(.042,.155,.037),(.019,.182,.029)]:
            prism(a+UP*y,(w,h,w),value=.844,age=.258,soil=2.05)
        for s in [-1.,1.]:
            for x in [-.027,.027]:
                prism(a+[x,height*.5,.044*s],(.011,height-.026,.012),value=.882,age=.318,soil=2.11)

def staircase(cx,z_top,height,width,n,length,base=.0,side=1.,stagger=.014):
    slope=side*atan2(height,length)
    dz=length/n
    rise=height/n
    hit((cx,base+height*.5-.021,z_top+side*(length*.5-.041)),(width,.152,np.hypot(height,length)+.223),0.,slope)
    for i in range(n):
        level=height-i*rise
        z=z_top+(i+.5)*dz*side
        for j in range(2):
            w=width*.5+stagger*cos(i*1.714)*(1 if j==0 else -1)
            x=(cx-width*.5+w*.5) if j==0 else (cx+width*.5-w*.5)
            slab((x,base+level*.5,z),(w-.009,level+.018,dz+.018),
                wear=.021,val=rnd(.671,.861),age=.369,battered=.013)
            slab((x,base+level-.031,z+dz*.333*side),(w-.017,.076,dz*.442),wear=.016,val=.79,age=.376,battered=.012)

def course_path(path,width,h,bottom=0.,length=1.311,age=.317,soil=0.,rag=.013,tuck=.027,bevel=.025):
    # Stone courses tangent to a survey polyline. Each piece has worn ends.
    path=V(path,dtype=float)
    d=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))]
    n=max(1,round(d[-1]/length))
    t=np.linspace(.0,d[-1],n+1)
    t[1:-1]+=rnd(-.141,.141,n-1)*length
    q=np.column_stack([np.interp(t,d,v) for v in path.T])
    for a,b in zip(q[:-1],q[1:]):
        delta=b-a
        yaw=atan2(-delta[1],delta[0])
        x,z=.5*(a+b)
        slab((x,bottom+.5*h,z),(np.linalg.norm(delta)+tuck,h,width),Ry(yaw)@Rx(rnd(-rag,rag)),
             wear=bevel,val=rnd(.685,.847),age=age,battered=rag,soil=soil)

def patch_pavers(x0,x1,z0,z1,cell=.681,top=.053,rough=.015,age=.436,missing=.0):
    nx=max(1,round((x1-x0)/cell))
    ny=max(1,round((z1-z0)/cell))
    for j in range(ny):
        z=z0+(j+.5)*(z1-z0)/ny
        for i in range(nx):
            if rnd()<missing:continue
            x=x0+(i+.5)*(x1-x0)/nx
            slab((x,top-.063,z),((x1-x0)/nx-.009,.127,(z1-z0)/ny-.008),
                 wear=.017,val=rnd(.624,.872),age=age,battered=rough)
def approach(z1,z2,width=6.,side=.0,cell=1.,worn=.36):
    # The walking line is kept below step height. Loss of paving increases
    # toward the sides, where foundations break into thin brick laminae.
    n=round(width/cell)
    for j in range(round((z2-z1)/.654)):
        z=z1+(j+.5)*.654
        for k in range(n):
            x=(k-(n-1)*.5)*cell+side
            age=.26+.73*abs(x-side)/width+.106*sin(z*.818+x*.652)
            if rnd()<.974*worn*age:continue
            slab((x+rnd(-.037,.037),rnd(-.027,.001),z+rnd(-.036,.036)),
                 (cell-rnd(.03,.137),.114,.571),Ry(rnd(-.046,.046)),wear=.02,age=age,
                 val=rnd(.562,.849),soil=rnd(.011,.148),battered=.021)
        for s in [-1.,1.]:
            for _ in range(4):
                x=side+s*rnd(width*.49,width*.666)
                depth=rnd(.049,.148)
                shard((x,.027,z+rnd(-.38,.319)),(rnd(.13,.483),depth,rnd(.127,.349)),
                      Ry(rnd(-pi,pi)),age=.549,soil=rnd(.0,.461))
def fieldstones(center,count,spread,span,top=.0):
    for i in range(count):
        r=rnd(.343,1.01)*span
        R=Ry(rnd(-pi,pi))@Rx(rnd(-.61,.32))@Rz(rnd(-.44,.61))
        x,z=center+rnd(-1.,1.,2)*spread
        if i%4==3:
            slab((x,top+r*.128,z),(r,r*rnd(.358,.739),r*rnd(.481,.793)),R,wear=.036*r,
                val=rnd(.642,.893),age=.369,battered=.067*r)
        else:
            shard((x,top+r*.178,z),(r,r*rnd(.419,.941),r*rnd(.471,.981)),R,
                  age=rnd(.14,.688),soil=rnd(.0,.289),fracture=rnd(.192,.48))
def base(p,R,w,d,brief=False):
    rows=[(-.03,.154,.19),(.115,.099,.119),(.206,.031,.061),(.239,.123,.043)]
    if brief:rows=rows[:2]
    for y,h,ext in rows:
        slab(p+UP*(y+h*.5),(w+ext,h,d+ext),R,wear=.021,val=rnd(.731,.918),age=.297)

def dropped(p,yaw,w=1.688,pitch=.161,style=0):
    # Fallen lintels, still showing ornamental mouldings along one face.
    R=Ry(yaw)@Rz(pitch)
    p=V(p)
    slab(p,(w,.39,.533),R,wear=.047,battered=.037,val=.777,age=.415)
    for y,z,sz in [(.191,.012,.571),(.136,.284,.067),(-.144,.269,.044)]:
        slab(p+R@V([.0,y,z]),(w+.022,.072,sz),R,wear=.019,age=.452,val=.742)
    if style%2==0:
        for j in range(max(3,int(w/.14))):
            pos=(-w*.5+.073+j*.14)
            surface(revolution([(-.122,.008),(-.072,.041),(.006,.062),(.077,.043),(.096,.009)],7),R,p+R@V([pos,.0,.266]),value=.817,age=.263)
    else:
        a=np.linspace(-w*.45,w*.45,73)
        line=np.column_stack([a,.061*np.sin(a*11.),a*.0+.274])
        chain(line@R.T+p,.019,ref=R[:,2],sides=6)
        for j in range(4,70,7):
            lancet(R@line[j]+p,R@Rz(-.861+1.714*(j%2)),.109)

# HAIYANTANG — the west-facing composition is turned into the existing
# compressed garden's approach axis. The shell is a hollow fluted bowl.
def conch():
    region("GiantScallop")
    a=np.linspace(-pi*.5,pi*.5,171)
    sn=np.sin(a)
    cs=np.cos(a)
    ridges=np.cos(34.*a)
    lip=1.447+.016*ridges-.947*cs
    rear=4.163
    h=1.349
    def point(scale,rise,taper,exterior):
        rib=(.031+exterior*.013)*ridges*scale
        return np.column_stack([sn*(1.547*scale+rib),
            h+lip*rise+.004*ridges*rise+np.abs(sn)**8*rise*.031,
            rear+cs*(1.608*taper+rib)])
    v=np.linspace(.0,1.,18)
    upper=[]
    lower=[]
    for k in v:
        a0=.399+.601*np.sin(pi*.5*(.09+.91*k))
        b0=.396+.604*np.sin(pi*.5*(.1+.9*k))
        lower.append(point(a0,k**1.367,b0,1.))
        # Shape of the hollow is not rotationally symmetrical. The back
        # half rises steeply into a fan, visible from the promenade.
        xx=1.433*sn*(1.-.137*cs*(1.-k))+.024*sn*ridges
        yy=h+lip+.951*k*cs-.081*np.sin(pi*k)*cs+.026*cs*ridges
        zz=rear+cs*(1.437-1.401*np.sqrt(k)+.041*ridges)
        upper.append(np.column_stack([xx,yy,zz]))
    patch(lower,value=.901,age=.193)
    patch(upper,value=.913,age=.16)
    # Broad rounded bullnose around the free lip and a closed heel.
    arch=[]
    for t in np.linspace(0.,1.,7):
        band=lower[-1]*(1.-t)+upper[0]*t
        band[:,1]+=.072*sin(pi*t)
        arch.append(band)
    patch(arch,value=.931,age=.161)
    patch([upper[-1],lower[0]],value=.765,age=.343)
    for j,flip in [(0,False),(-1,True)]:
        patch([V(upper)[::-1,j],V(lower)[:,j]],flip,value=.864,age=.276)
    # A thick gathered shell rosette on the nose of the basin.
    rim=revolution([(-.126,.047),(-.078,.124),(.018,.197),(.086,.154),(.147,.031)],21)
    rim[:,:,2]*=.615
    surface(rim,I,(.0,1.778,5.724),value=.893,age=.209)
    for i in range(3):
        t=np.linspace(-1.34,1.34,57)
        r=.241+i*.106
        shape=np.column_stack([r*np.sin(t),1.902-.738*r*np.cos(t),5.891-.516*(r*np.sin(t))**2-.09*i])
        chain(shape,.049-.007*i,sides=8,value=.895)
    for j in range(15):
        t=-1.236+.178*j
        pos=V([.447*sin(t),1.914-.359*cos(t),5.729-.117*sin(t)**2])
        lancet(pos,Ry(.461*t)@Rz(pi+t),.137)
    for j in range(15):
        t=pi*(j-7.)/17.
        for k in range(3):
            q=upper[10+2*k]
            pt=q[85+(j-7)*10]+[.0,.01,.011]
            if j in (5,7,9):surface(revolution([(-.034,.007),(.0,.036),(.031,.016),(.037,.004)],8),I,pt,value=.894)
    # Carved centre row with hanging flowers.
    q=np.linspace(.0,1.,17)
    for off in [0.,-.124,.121]:
        p=np.column_stack([off+.008*np.sin(q*9.),2.212+.567*q,4.442-.247*q])
        chain(p,.021,sides=6)
    for i in range(7):
        s=(-1.)**i
        lancet(V([.037*s,2.154+.079*i,4.432-.027*i]),Rz(-s*.7),.089)
    for i,(x,w) in enumerate([(-1.261,.878),(.0,1.538),(1.261,.852)]):
        slab((x,1.135,4.495),(w,.426,1.638),Ry(.014*i),wear=.05,battered=.041,val=.767)
    for sign in [-1.,1.]:
        p=V([sign*1.997,1.97,4.462])
        slab(p,(.746,1.468,.924),Ry(.031*sign),wear=.042,battered=.083,val=.864,age=.31)
        slab(p+[sign*.389,-.03,.046],(.17,1.366,1.03),Ry(-.02*sign),wear=.035,val=.764,age=.387)
        slab(p+[0.,.719,-.01],(.923,.093,1.118),Rz(-.053*sign),wear=.024,val=.845)
        shard((sign*2.644,1.417,4.611),(.817,.666,1.338),Ry(.437*sign),age=.328)
        hit(p,(.882,1.514,.98))
    # Vertical stone back and the weathered barrel moulding behind the basin.
    for i in range(3):
        slab((0.,1.762+i*.474,3.791),(2.974,.469,.734),wear=.034,age=.353,val=.794)
    for y,h,w in [(2.918,.176,3.114),(3.013,.097,3.228),(3.122,.094,3.327)]:
        slab((0.,y,3.833),(w,h,.986),wear=.021,val=.877)
    hit((0.,1.694,4.312),(3.217,2.922,1.898))

def zodiac_pad(x,z,yaw,condition):
    p=V([x,.0,z])
    R=Ry(yaw)
    for h,w,b,d,mat in [(.086,1.211,.233,1.28,.676),(.247,1.231,.113,1.26,.788),(.332,1.174,.084,1.181,.811)]:
        slab(p+UP*h,(w,b,d),R,wear=.027,val=mat,age=.366)
    if condition>0:
        slab(p+.69*UP,(1.082,.683,1.136),R,wear=.038,age=.421,val=.737,battered=.029)
        for s in [-1.,1.]:
            slab(p+R@V([s*.514,.718,.566]),(.09,.713,.101),R,wear=.021,val=.75)
        if condition>=2:
            slab(p+UP*1.027,(1.166,.081,1.24),R,wear=.023,val=.729)
            slab(p+UP*1.116,(1.211,.147,1.294),R@Rx(rnd(-.028,.095)),wear=.043,battered=.058,val=.817)
            for s in [-1.,1.]:
                slab(p+R@V([s*.447,1.16,.516]),(.137,.218,.241),R,wear=.03,val=.724,age=.532)
        # Empty raised quatrefoil escutcheon survives where the animal is gone.
        m=Panel((-42.,-34.,43.,34.),.593)
        x0,y0=m.x,m.y
        m.mask=(abs(x0)<38.)&(abs(y0)<29.)
        m.z+=np.clip(1.29-(np.abs(x0)-32.)**2,.0,1.)
        for s in [-1.,1.]:
            m.petal((s*5.,16.),(s*17.,20.),(s*25.,11.),3.716,3.5)
            m.petal((s*11.,-9.),(s*19.,-8.),(s*24.,3.),3.318,2.74)
            m.flourish([(s*7.,1.),(s*14.,3.),(s*14.,14.),(s*11.,17.)],1.648,2.15)
        shield(m,.0,-3.8,1.249)
        for s in [-1.,1.]:
            m.flourish([(s*12.,9.),(s*8.,13.),(s*3.,16.),(.0,16.5)],1.378,1.914)
            m.flourish([(s*12.,-11.),(s*9.,-15.),(s*5.,-17.),(.0,-16.5)],1.476,1.833)
        m.make(p+R@V([.0,.694,.581]),.01073,-2.7,R,wear=.864,res=2,detail=.32,material=.807,age=.41)
    else:
        if condition==0:
            shard(p+V([0.,.392,.02]),(.773,.399,.733),R,age=.582)
    hit(p+UP*(.481 if condition>0 else .187),(1.151,1.041 if condition>0 else .328,1.17),yaw)

def sea_rock(p,r,R):
    # Light, pitted blocks set in the outfall. Concave cavities disrupt
    # specular highlights all the way to the top of the abandoned cascade.
    n=13
    phi=np.linspace(-pi*.482,pi*.482,9)
    a=np.arange(n)*2.*pi/n
    q=np.stack(np.broadcast_arrays(np.cos(a)*np.cos(phi[:,None]),np.sin(phi[:,None]),np.sin(a)*np.cos(phi[:,None])),axis=2)
    chips=rnd(.852,1.143,(len(phi),n))
    chips[rnd(.0,1.,chips.shape)>.899]*=.681
    # Tilt the bedding, shear the apex, and recess distinct flecks of tufaceous stone.
    q[:,:,0]+=q[:,:,1]*(.13+.31*sin(p[0]*6.43))
    q[:,:,2]+=q[:,:,1]*.214*cos(p[2]*4.668)
    q[:,:,1]=np.minimum(q[:,:,1],.617+.181*q[:,:,0]+.149*q[:,:,2])
    q[:,:,2]+=np.sin(q[:,:,0]*6.)*.082
    surface(q*(V(r)*.5)*chips[:,:,None],R,p,value=rnd(.703,.861),age=.416,soil=.153)

def hall_pool():
    region("OldWaterClock")
    # Two opposed files of six. Modelling the lost pieces as bare settings
    # avoids implying that the detached bronze heads are still in situ.
    for sign in [-1.,1.]:
        states=[0,2,2,1,1,0] if sign<0. else [1,2,-1,-1,0,0]
        for i,state in enumerate(states):
            t=(i+.5)/6.
            x=sign*(1.52+6.37*t)
            z=7.648+2.717*t+.243*(t-.3)**2
            zodiac_pad(x,z,-sign*(.373+.079*t),state)
        # Fretted slots and low sidewalls at the ends of the empty basin.
        outline=curve([(sign*1.513,7.467),(sign*4.79,8.782),(sign*7.914,10.413),
                       (sign*8.753,12.472),(sign*8.143,14.067),(sign*5.243,16.454),(sign*.0,17.62)],104)
        course_path(outline,.546,.191,0.,length=1.147,age=.441,rag=.026)
        for i in range(4):
            z=7.651-.522*i
            slab((sign*4.873,.344+.114*i,z),(5.262,.679+.229*i,.563),wear=.035,
                 age=.364,battered=.041,val=.719)
        for i in range(2):
            x=sign*(5.84+i*1.53)
            slab((x,1.013,6.32),(1.512,.302,1.811),Rz(rnd(-.092,.06)),wear=.058,battered=.071,age=.471)
        # The collapsed return once joined the run of the stair.
        for j in range(3):
            x=sign*(2.21+.633*j)
            slab((x,1.21,6.433),(.68,.271,.971),Ry(.084)@Rz(-.13*sign+.174*j*sign),
                wear=.046,val=.831,age=.373,battered=.063)
        hit((sign*4.911,.611,6.51),(5.322,1.19,2.175))
    for i in range(12):
        # Narrow at the top and progressively wider at the foot.
        t=i/11.
        z=8.9-3.134*t
        y=.086+.871*t
        width=1.873-.663*t
        for x in np.linspace(-width,width,round(16.-t*5.)):
            span=rnd(.213,.415)
            sea_rock((x+rnd(-.136,.147),y+rnd(-.051,.091),z+rnd(-.213,.196)),(span,span*1.29,span*1.236),Ry(rnd(-pi,pi)))
    for j in range(68):
        t=rnd(.0,1.)
        x=rnd(-1.,1.)*(1.774-.67*t)
        z=9.141-3.047*t
        y=.115+.853*t
        shard((x,y,z),(rnd(.137,.291),rnd(.118,.281),rnd(.123,.318)),
               Ry(rnd(-pi,pi))@Rx(rnd(-.334,.267)),val=rnd(.603,.834),age=.396,soil=.211)
    # Pale ring of the former emitter surrounded by a continuous grassy floor.
    surface(revolution([(-.012,.662),(.014,.712),(.128,.711),(.144,.651),(.143,.229),(.128,.194),(.021,.196)],39),I,(.0,.031,13.802),value=.795,age=.407)
    surface(revolution([(.012,.175),(.021,.177),(.03,.001)],21),I,(0.,.014,13.802),value=.297,age=.72,soil=.641)
    for j in range(3):
        slab((.0,.144,5.098-j*.456),(3.82,.428,1.72),wear=.064,age=.473,val=.706)
    hit((0.,.492,7.128),(3.263,1.017,3.035))
    region("HaiyanIron")
    # The preserved garden fence follows the swollen end of the pool.
    rail=[(0.,0.,18.442),(3.537,0.,18.119),(6.315,0.,17.224),(8.971,0.,15.223),
          (9.736,0.,12.978),(9.682,0.,10.141),(8.352,0.,7.621),(7.651,0.,6.154),
          (7.644,0.,4.168)]
    for sign in [-1.,1.]:
        fence([(x*sign,y,z) for x,y,z in rail],.907,1.93)
        fence([(7.647*sign,.0,4.168),(7.623*sign,1.124,1.362),(7.615*sign,1.136,-2.377)],.807,1.364)
    # Plaque sits on the viewer's right, just below the top rail.
    prism((1.611,.839,18.314),(.634,.367,.064),Ry(.092),value=.581,age=.798,soil=2.107)
    for x in [1.34,1.889]:prism((x,.683,18.319-(x-1.62)*.093),(.021,.432,.023),value=.693,age=.534,soil=2.1)

def boss(p,R,r=.143):
    q=np.array([[-1.,-1.,0.],[1.,-1.,0.],[1.,1.,0.],[-1.,1.,0.],[0.,0.,.54]])
    q=q*r@R.T+p
    f=np.array([[0,1,4],[1,2,4],[2,3,4],[3,0,4]])
    emit(q[f.ravel()],np.arange(12),.849,.241)
def stile(p,R,width,height,depth,style=0):
    # Raised fillet on an inset field. A row of piers retains only intermittent crests.
    p=V(p)
    slab(p+UP*height*.5,(width,height,depth),R,wear=.036,val=.78,age=.266,battered=.023)
    for s in [-1.,1.]:
        j=p+R@V([s*(width*.5-.07),.0,depth*.5])
        slab(j+UP*height*.5,(.094,height,.083),R,wear=.013,val=.846)
    for y in [.107,height-.098]:
        slab(p+R@V([0.,y,depth*.5]),(width-.08,.074,.084),R,wear=.012,val=.818)
    if style>=1:
        center=p+R@V([0.,height-.27,depth*.5+.073])
        for j in range(5):
            angle=j*2*pi/5.
            lancet(center,R@Rz(angle),.173)
        for j in range(4):
            q=R@V([.0,-.194-.092*j,.0])+center
            surface(revolution([(-.063,.01),(-.027,.06),(.014,.059),(.073,.012)],8)*(.919-.109*j),R,q,value=.816,age=.233)
    if style==2:
        boss(p+R@V([0.,height*.52,depth*.5+.013]),R,width*.27)

def lintel_base(x,z,w,h,angle=.0,ornate=True,section=0.,offset=.0):
    p=V([x,offset,z]);R=Ry(angle)
    base(p,R,w,.911)
    hh=h-.571
    slab(p+UP*(.271+.5*hh),(w,hh,.86),R,wear=.047,age=.33,val=.794,battered=.035)
    # Irregular stacked rustication around a slender carved infill.
    rows=max(3,int(hh/.441))
    dz=hh/rows
    for j in range(rows):
        if j==rows-1 and (x+z)%4.5<1.611:continue
        r=.137 if j%2 else .034
        q=p+R@V([.0,.279+dz*(j+.5),.0])
        slab(q,(w+r,dz-.013,.951+.19*r),R,wear=.029,age=.377,val=rnd(.732,.879),battered=.021)
    if ornate:
        front=p+R@V([.0,.289,.468])
        stile(front,R,.783,hh+.023,.152,2)
        for v in [1.,-1.]:
            for j in range(4):
                u=front+R@V([v*.274,.437+j*.379,.102])
                lancet(u,R@Rz(-v*.339),.21)
    if section<.5:
        slab(p+UP*(h-.241),(w+.171,.148,1.096),R,wear=.034,val=.829,age=.316)
        slab(p+UP*(h-.093),(w+.341,.181,1.281),R,wear=.03,val=.811,age=.283)
        if ornate:
            center=p+R@V([.0,h-.271,.581])
            for k in range(7):
                a=(k-3)*.421
                lancet(center,R@Rz(a),.39)
            for s in [-1.,1.]:
                t=np.linspace(.0,pi*2.321,25)
                r=np.linspace(.145,.023,len(t))
                q=np.column_stack([s*(.261+r*np.cos(t)),.055+r*np.sin(t),.021+.011*np.sin(t)])
                chain(q@R.T+center,.029,ref=R[:,2],value=.834)
    else:
        shard(p+UP*(h-.241),(w+.042,.506,1.029),R@Rz(.163),val=.82,age=.411,fracture=.391)
    hit(p+UP*(h*.5),(w+.097,h,1.036),angle)

def haiyan():
    region("GroundOfHall")
    # The five stepped courses behind the shell lead into the ruined hall.
    slab((0.,.551,-5.368),(15.242,1.104,15.229),wear=.036,val=.688,age=.447,soil=.51)
    hit((0.,.566,-5.376),(15.24,1.131,15.249))
    for j in range(2):
        ashlar(-7.771,7.77,.442,.542+.431*j,2.063,.611,1.977,.493,.721)
    ashlar(-7.723,7.72,.176,1.13,2.062,.713,1.763,.375,.798)
    for s in [-1.,1.]:
        staircase(s*4.646,2.173,1.133,3.771,7,3.23)
        # Side routes to the exhibit. Both remain outside the fountain enclosure.
        staircase(s*9.625,-1.992,1.124,2.612,7,2.618)
        slab((s*9.02,.551,-3.416),(4.082,1.107,2.913),wear=.05,val=.689,soil=.38)
        hit((s*9.095,.561,-3.41),(4.,1.123,2.916))
        for j in range(3):
            q=V([s*(8.321+j*1.031),.0,-3.472])
            for k in range(3):
                slab(q+V([.0,1.054,(k-1)*.84]),(1.02,.15,.828),wear=.024,val=.736,battered=.021)
    patch_pavers(-6.921,6.921,-10.73,1.892,1.379,1.149,.014,.427,.133)
    # Retaining courses at the base of the former water storage structure.
    region("Battery")
    for j in range(5):
        ashlar(-4.612,4.611,.499,.493+j*.481,-15.33-j*.357,2.281,1.733,.547,.598)
    hit((0.,1.205,-16.347),(9.213,2.42,4.053))
    for i in range(8):
        ashlar(-4.873,4.865,.253,2.692+i*.243,-17.33,1.358,1.285,.483,.631,.023)
    hit((0.,3.425,-17.348),(9.71,2.232,1.27))
    for side in [-1.,1.]:
        for j in range(15):
            z=-12.749-j*.285
            h0=1.22+j*.206
            x=side*3.895
            slab((x,h0*.5,z),(1.092,h0,.292),wear=.017,age=.632,val=.574,soil=.553)
        hit((side*3.895,2.63,-14.85),(1.106,.193,5.398),0.,.622)
        for j in range(5):
            h0=2.38-j*.34
            slab((side*(5.467+j*1.015),h0*.5,-17.52),(1.142,h0,1.541),Ry(rnd(-.068,.061)),wear=.051,val=.731,soil=.466)
        hit((side*7.461,.781,-17.513),(4.771,1.69,1.452))
    # A narrow, half-buried running bond where original backing bricks survive.
    for i in range(7):
        for j in range(8):
            slab((-.979+j*.282+(i%2)*.13,2.64+.113*i,-16.601),(.275,.113,.129),wear=.017,
                 val=rnd(.432,.646),age=.477,battered=.011,soil=.513)
    region("IslandPiers")
    for side in [-1.,1.]:
        for i,(x,z,h,w) in enumerate([(5.168,-2.439,2.836,1.037),(9.76,-6.855,3.525,1.383),
                               (13.457,-8.335,3.582,1.114),(17.511,-9.782,3.974,1.718)]):
            lintel_base(x*side,z,h=h+(side*.154 if i==1 else .0),w=w,angle=-.083*side,
                        ornate=i in [1,3],section=.91 if i==0 else .0,offset=1.125 if i==0 else .0)
        for i,(x,z) in enumerate([(2.727,-5.837),(6.418,-9.219),(9.733,-11.469),(15.342,-14.073)]):
            lintel_base(x*side,z,.99,rnd(1.61,2.84),.034*side,False,.611 if i==3 else .0,1.122 if i<2 else .0)
        # Piers recede through several layers of rough white stone.
        for i,j in [(11.998,-6.584),(15.366,-9.416),(17.717,-12.064),(4.217,-8.293)]:
            fieldstones((i*side,j),9,V([1.16,.961]),1.503,1.123 if i<6. else .0)
        for i,(x,z) in enumerate([(12.28,-4.193),(14.307,-6.53),(10.727,-9.26),(18.341,-8.122)]):
            dropped((side*x,.424,z),rnd(-.872,.537),rnd(1.299,2.16),rnd(-.32,.34),i)
        for j in range(6):
            p=V([side*rnd(11.197,17.236),.0,rnd(-1.816,1.283)])
            slab(p+[.0,.243,.0],(1.237,.507,.863),Ry(rnd(-.18,.2)),wear=.061,val=.642,age=.493,battered=.07)
        for sign in [-1,1]:
            # Low curved traces at the sides of the old hydraulic channel.
            q=curve([(side*11.655,-3.84),(side*12.16,4.383),(side*11.91,8.522),
                     (side*10.691,13.793),(side*7.177,18.267),(side*3.487,21.412)],95)
            course_path(q+V([sign*.327,.0]),.226,.119,-.049,1.013,.572,.129,.038)
        fieldstones((side*11.936,5.037),19,V([.618,2.979]),.757)
        fieldstones((side*9.624,15.816),22,V([.607,1.875]),.648)
        fieldstones((side*5.956,19.055),13,V([.725,.547]),.587)
    region("Flagway")
    approach(18.892,29.852,7.258,.0,.953,.626)
    for side in [-1.,1.]:
        for j in range(28):
            x=side*(7.619-5.816*j/28.)
            z=18.412+8.015*j/28.
            slab((x,.019,z),(.572,.099,.264),Ry(side*.779)@Rx(rnd(-.097,.071)),wear=.022,
                 age=.54,val=rnd(.678,.815),battered=.017)
    for i in range(5):
        slab((-1.428+i*.19,.113,24.644),(.174,.232,1.342),Ry(-.184),wear=.022,battered=.032,val=rnd(.682,.831),age=.427)
    # Two long strips remain open to either side. Central shell has no animal heads.
    conch()
    hall_pool()

# FANGWAIGUAN — the two tall outside quoins and the empty centre survive.
def archivolt(p,yaw,lean,scale=1.):
    # Detached fragment of a circular window dressing, lying upside down.
    m=Panel((-111.,-7.,112.,95.),.821)
    x,y=m.x,m.y
    r=np.hypot(x,132.-y)
    m.mask=(np.abs(x)<104.)&(r>73.)&(r<134.)&(y>.0)&(y<85.6)
    m.mask&=~((x>74.)&(y>72.+.557*(x-74.)))
    m.z+=np.interp(r,[73.,76.,81.,87.,89.,91.,97.,103.,110.,127.,134.],
                   [2.52,3.81,3.29,1.77,2.76,3.065,.1,.0,.2,.1,1.09])
    m.mask|=(np.abs(x)<28.)&(y>3.)&(y<26.)
    m.mask|=(np.abs(x)>76.)&(np.abs(x)<103.)&(y>4.)&(y<69.)
    for s in [-1.,1.]:
        path=curve([(s*.02,53.),(s*35.,60.),(s*54.,71.),(s*68.,84.)],44)
        m.cut(path,2.67,2.998)
        m.flourish([(s*7.,30.),(s*16.,18.),(s*36.,13.),(s*54.,27.),(s*78.,37.),(s*79.,48.)],2.47,3.116)
        for i in range(5):
            x0=28.+7.37*i
            y0=20.+i*2.84
            m.petal((s*x0,y0),(s*(x0+6.3),y0+.3),(s*(x0+12.42),y0+7.238),4.765,3.87)
        m.petal((s*1.,22.),(s*15.,28.),(s*21.,39.),5.336,3.721)
        m.fracture([(s*102,61.),(s*95,55.),(s*89.,49.),(s*77.,46.),(s*75.,36.)],1.1,2.18)
    shield(m,0.,18.835,1.222)
    m.rough+=np.where(abs(x)>71.,1.877,.0)
    m.make(p,.01054*scale,-54.,Ry(yaw)@Rz(lean),wear=1.321,res=2,detail=.261,material=.861,age=.31)

def carved_capital(origin,R,w):
    # Fractured entablature, square pyramidal bosses and grape clusters.
    for j in [-1,1]:
        for i in range(5):
            a=j*(.078+i*.086)
            q=origin+R@V([a,.014,.012])
            lancet(q,R@Rz(pi-j*(.23*i)),(.145+.06*cos(i))*w)
        for k in range(4):
            q=origin+R@V([j*(.06+k*.073),-.084,0.])
            for i in range(3):
                center=q+R@V([.032*sin(i*2.97),-.047*i-.044*cos(.43*k),.021])
                surface(revolution([(-.047,.008),(-.014,.047),(.017,.044),(.044,.006)],8)*w,R,center,value=.811,age=.246)
    for i in range(10):
        q=origin+R@V([w*(i-4.5)*.078,.019,.026])
        t=np.linspace(.0,pi,11)
        pts=np.column_stack([.033*np.cos(t),-.065*np.sin(t),.028*np.sin(t)])
        chain(pts@R.T+q,.014,ref=R[:,2],sides=5)

def tall_corner(x,z,side,angle=.0):
    R=Ry(angle)
    p=V([x,.436,z])
    base(p,R,1.633,1.233)
    # Deep rustication. Three slender fields continue through alternate bands.
    for j in range(3):
        xp=(j-1)*.527
        q=p+R@V([xp,.306,.0])
        slab(q+[0.,1.387,.0],(.512,2.812,1.134),R,wear=.041,val=.74,age=.357,battered=.029)
        slab(q+R@V([.0,1.347,.571]),(.378,2.67,.074),R,wear=.016,val=.771,age=.364)
        for s in [-1.,1.]:
            slab(q+R@V([.216*s,1.34,.608]),(.063,2.685,.113),R,wear=.011,val=.831,age=.293)
        for i in range(3):
            for sign in [-1.,1.]:
                profile=V([[-.193,.0,.0],[-.177,.141,.0],[-.076,.206,.0],[.0,.264,.0],[.087,.192,.0],[.171,.143,.0],[.187,.0,.0]])
                q0=q+R@V([0.,.409+i*.899,sign*.623])
                chain(curve(profile,25)@R.T+q0,.031,ref=R[:,2],sides=6,value=.742)
    for j in range(4):
        y=.373+j*.819
        slab(p+UP*y,(1.661,.318,1.292),R,wear=.026,val=.756,age=.366,battered=.034)
        for k in [-1.,0.,1.]:
            slab(p+R@V([k*.551,y,.656]),(.528,.294,.097),R,wear=.018,val=.759,age=.432,battered=.012)
    slab(p+UP*3.18,(1.714,.281,1.533),R,wear=.027,val=.819,age=.35)
    slab(p+UP*3.368,(1.918,.148,1.69),R,wear=.028,val=.834,age=.349)
    hit(p+UP*1.77,(1.802,3.516,1.381),angle)
    # A slight change in the bedding at the joint below the second field.
    for level in [0,1]:
        q=p+UP*(3.437+1.687*level)+R@V([side*level*.032,.0,.031*level])
        slab(q+UP*.829,(.948,1.657,1.116),R,wear=.06,battered=.069,val=.771,age=.326)
        for s in [-1.,1.]:
            a=R@Ry(pi if s<0 else .0)
            slab(q+a@V([.0,.84,.543]),(.751,1.593,.181),a,wear=.049,val=.825,battered=.026)
            for i in [-1.,1.]:
                slab(q+a@V([i*.36,.767,.619]),(.068,1.314,.088),a,wear=.013,val=.857,age=.233)
            boss(q+a@V([.0,.478 if level else 1.179,.644]),a,.244)
            for h in ([.916,1.534] if level else [.797,1.59]):
                slab(q+a@V([.0,h,.642]),(.843,.116,.154),a,wear=.019,val=.824)
                if s>0:carved_capital(q+a@V([.0,h-.017,.721]),a,.837)
            if s>0:
                for j in [-1.,1.]:
                    q0=q+a@V([j*.085,.134,.637])
                    lancet(q0,a@Rz(-.531*j),.171)
        shard(q+V([.0,1.601,-.084]),(1.061,.314,1.041),R,age=.297,fracture=.172)
    hit(p+UP*5.134,(1.08,3.424,1.412),angle)

def fangwai():
    region('FangwaiFoot')
    slab((0.,.164,-1.071),(14.02,.362,9.341),wear=.041,val=.675,age=.42,soil=.431)
    hit((0.,.216,-1.071),(14.073,.438,9.333))
    ashlar(-7.132,7.132,.206,.438,3.544,.631,1.391,.364,.76)
    ashlar(-7.114,7.116,.16,.389,-5.617,.559,1.271,.355,.755)
    patch_pavers(-6.738,6.738,-5.576,3.479,1.144,.438,.026,.397,.284)
    staircase(.0,3.591,.438,2.53,3,1.173)
    staircase(.0,-5.567,.438,2.332,3,1.2,side=-1.)
    for s in [-1,1]:
        ashlar(2.018*s if s>0 else -5.773,5.773*s if s>0 else -2.018,.187,.587,2.917,.594,1.813,.32,.804)
        course_path([(s*6.837,-5.521),(s*6.837,3.61)],.67,.161,.293,length=1.45,age=.412)
        hit((s*3.977,.487,2.95),(3.541,.223,.546))
    region('DressedQuoins')
    for s in [-1.,1.]:
        tall_corner(s*5.488,2.352,s,s*.044)
        lintel_base(s*2.131,1.932,.842,2.852,.013*s,False,.0,.439)
        lintel_base(s*5.576,-4.361,.981,2.714,.027*s,False,.1,.441)
        # Narrow vertical webs seen through the huge window opening.
        for j in range(3):
            x=s*(2.776+.672*j)
            z=-1.283+.444*j
            h=1.946+.541*j
            slab((x,.441+h*.5,z),(.363,h,.702),Ry(.027*s),wear=.036,val=.792,battered=.051)
            shard((x,h+.383,z),(.467,.247,.894),Ry(.07),val=.733)
            hit((x,.441+h*.5,z),(.364,h,.737))
    region('RearQuoins')
    # The taller north-west fragment has lost its central relief, leaving tool marks.
    for j in range(3):
        x=-3.248+.028*j
        slab((x,1.384+j*1.748,-4.549),(.926,1.823,.951),Ry(.087),wear=.059,val=.782,age=.272,battered=.09)
    hit((-3.227,3.104,-4.521),(.931,5.413,.913))
    shard((-3.241,5.722,-4.516),(1.12,.331,.973),Ry(-.103),val=.866)
    for j in range(4):
        h=1.456+rnd(-.416,.613)
        x=2.296+j*.762
        slab((x,.411+h*.5,-4.611),(.737,h,.874),Ry(rnd(-.114,.069)),wear=.069,age=.411,val=.728,battered=.124)
    hit((3.312,1.167,-4.62),(2.877,1.469,.857))
    region('DroppedDressings')
    slab((3.389,.363,4.19),(1.882,.819,1.148),Ry(.071)@Rx(.096),wear=.098,val=.724,battered=.109)
    archivolt((3.336,.684,4.513),-.092,-.046,1.02)
    hit((3.316,.702,4.16),(2.047,1.461,1.012))
    shard((3.257,.317,5.25),(1.856,.777,1.316),Rx(.411)@Ry(.227),val=.846,fracture=.186)
    dropped((5.513,.423,4.831),1.164,1.983,.288,1)
    dropped((-4.373,.275,5.262),-.556,2.242,.083)
    slab((-4.326,.513,5.15),(2.279,.196,.84),Ry(-.566)@Rz(.157),wear=.056,val=.838)
    for sign in [-1.,1.]:
        fieldstones((sign*6.881,4.656),12,V([1.434,.987]),.971)
        fieldstones((sign*7.846,-2.93),13,V([.871,1.93]),.735)
        for j in range(6):
            xx=sign*(1.849+.792*j)
            sea_rock((xx,.247,5.888+rnd(-.173,.223)),(.77,.623,.788),Ry(rnd(-pi,pi)))
        rope([(1.62*sign,.0,6.905),(7.793*sign,.0,6.865),(9.092*sign,.0,4.178),
              (9.092*sign,.0,-4.431),(7.614*sign,.0,-6.665),(1.571*sign,.0,-7.152)],.713,2.034)
    region("ApproachApron")
    patch_pavers(-8.93,8.93,7.21,8.677,.616,.043,.007,.274)
    approach(4.67,7.008,2.459,.0,.808,.331)

# XIEQIQU — floral north basin, the stratified earth core and an open
# footprint at the lost southern fountain. The surviving pool is separate.
NORTH=-10.106

def warped_vine(yaw,offset,direction):
    """Raised waterweeds and a pair of grape sprays on a curved fascia."""
    p=Panel((-78.,-25.,78.,28.),.883)
    x,y=p.x,p.y
    p.z+=np.clip((18.-np.abs(y))*.117,.0,.83)
    p.mask=(np.abs(x)<71.)&(np.abs(y)<16.19)
    p.z+=np.interp(abs(y),[.0,12.,13.,14.,15.,16.],[.0,.0,.2,.48,.82,1.1])
    for side in [-1.,1.]:
        q=lambda path:[(side*x,y) for x,y in path]
        p.flourish(q([(1.,1.),(7.,5.),(13.,4.),(19.,-2.),(28.,-4.),(39.,-1.),(58.,5.3),(64.,3.)]),1.437,2.041)
        p.flourish(q([(1.,-4.),(8.,-6.),(14.,-6.),(22.,-8.),(26.,-7.)]),1.981,1.811)
        for j in range(6):
            x0=11.+j*5.
            y0=2.76*cos(j*1.291)
            p.petal((x0*side,y0-.377),((x0+3.696)*side,y0+3.336),((x0+8.792)*side,y0+4.116),2.871,3.147)
        for j in range(4):
            p.petal(((41.+5.013*j)*side,-.7),((45.+4.764*j)*side,-2.661),((48.+5.304*j)*side,-8.366),2.416,2.86)
        for cx,cy in [(9.,7.),(40.,2.)]:
            for i in range(8):
                pos=V([cx*side,cy])+V([4.16*cos(i*pi/4.),4.111*sin(i*pi/4.)])
                p.bud(pos,2.378,2.267)
            p.bud((side*cx,cy),3.262,3.061)
    p.fracture([(-.244,-15.),(.27,-6.),(-.43,2.),(-.148,15.)],.724,1.77)
    # Warp the relief into a cylindrical coordinate frame after tessellation.
    # Normals are rotated at the local tangent so its relief stays continuous.
    first=len(st.groups[st.group])
    p.make((.0,.0,.0),.0115,-1.57,I,wear=.326,res=2,detail=.281,material=.93,age=.214)
    A=Ry(yaw)
    for v,n,u,f in st.groups[st.group][first:]:
        t=v[:,0]/1.428+direction*.527
        d=1.428+v[:,2]
        X,Z=n[:,0].copy(),n[:,2].copy()
        n[:,0]=X*np.cos(t)+Z*np.sin(t)
        n[:,2]=Z*np.cos(t)-X*np.sin(t)
        n[:]=n@A.T
        v[:,0]=np.sin(t)*d
        v[:,2]=np.cos(t)*d
        v[:]=v@A.T+offset

def north_basin():
    region("NorthBasin")
    # Quarter sections joined by squared, projecting shoulders. Two broken
    # inlets remain in the inner skin. The bottom sits above a cobbled apron.
    O=V([0.,0.,NORTH])
    rim=[(.027,1.346),(.083,1.454),(.171,1.464),(.194,1.38),(.236,1.336),
         (.273,1.384),(.293,1.43),(.331,1.42),(.649,1.414),(.658,1.438),
         (.696,1.447),(.766,1.487),(.811,1.469),(.834,1.421),(.844,1.224),
         (.831,1.133),(.802,1.122),(.271,1.121),(.189,1.136)]
    for side in range(4):
        yaw=side*pi*.5
        R=Ry(yaw)
        center=O+R@V([0.,.0,1.376])
        for j in range(6):
            t=np.linspace(-1.061+2.122*j/6.,-1.061+2.122*(j+1)/6.,12)
            rows=[]
            for y,r in rim:
                rows.append(np.column_stack([r*np.sin(t),np.full(len(t),y),r*np.cos(t)]))
            q=V(rows)
            q[:,1:-1]+=rnd(-.0012,.0012,q[:,1:-1].shape)
            q=q@R.T+center
            patch(q,value=rnd(.812,.953),age=rnd(.153,.294))
            for ix,rev in [(0,True),(-1,False)]:
                patch([q[:10,ix],np.repeat(np.mean(q[:,ix],axis=0,keepdims=True),10,axis=0)],rev,value=.754)
            a=(j-2.5)*2.122/6.
            p=center+R@V([1.305*sin(a),.408,1.305*cos(a)])
            hit(p,(.531,.831,.356),a+yaw)
        # A narrow fan of stone flags follows the inside of each bay.
        t=np.linspace(-1.065,1.065,48)
        v=np.column_stack([1.13*np.sin(t),np.full(len(t),.188),1.13*np.cos(t)])
        skirting=np.vstack([v,[[0.,.187,-1.378]]])@R.T+center
        faces=np.array([[48,k,k+1] for k in range(47)])
        emit(skirting,faces,.852,.318)
        # Dressed inserts close the space from the hollow to the projecting
        # square shoulder. The joint remains a shallow line, not daylight.
        for sign in [-1.,1.]:
            connector=O+R@V([1.161*sign,.0,1.828])
            slab(connector+[0.,.443,0.],(.517,.677,.353),R,wear=.016,val=.843,age=.24)
            slab(connector+[0.,.785,0.],(.544,.116,.419),R,wear=.016,val=.887,age=.18)
        # Corner projections separated by dressed straight blocks.
        pos=O+R@V([1.676,.0,1.676])
        for y,w,h in [(.126,.814,.233),(.274,.695,.122),(.457,.781,.367),
                   (.639,.871,.084),(.713,.882,.088),(.788,.936,.117)]:
            slab(pos+UP*y,(w,h,w),R,wear=.016,val=.876,age=.229)
        for turn in [0.,pi*.5]:
            A=R@Ry(turn)
            p=pos+A@V([0.,.478,.393])
            for s in [-1.,1.]:
                arc=curve([(0.,-.046,.015),(.14*s,.008,.02),(.242*s,.088,.0),(.294*s,.057,.0)],21)
                chain(arc@A.T+p,.021,ref=A[:,2],value=.888)
                lancet(p+A@V([.029*s,-.036,.0]),A@Rz(-s*1.047),.127)
                for k in range(5):
                    c=p+A@V([s*(.145+.039*cos(1.26*k)),.017+.049*sin(1.26*k),.043])
                    surface(revolution([(-.032,.007),(.0,.036),(.031,.012)],7),I,c,value=.901,age=.197)
        hit(pos+UP*.42,(.877,.828,.877),yaw)
        # Small rusty tie pockets in the inner face.
        for s in [-1.,1.]:
            t=.21*s
            r=Ry(yaw+t)
            prism(center+R@V([1.118*sin(t),.664,1.118*cos(t)]),(.164,.056,.021),r,value=.62,age=.62,soil=2.09)
            warped_vine(yaw,center+UP*.48,s)
    # One continuous, close-set stone bed with an independent contact band.
    # Dense radial rings stop the dark edge becoming a star of long triangles.
    boundary=[]
    for side in range(4):
        R=Ry(side*pi*.5)
        t=np.linspace(-1.061,1.061,31)
        pts=np.column_stack([1.198*np.sin(t),np.zeros(len(t)),1.376+1.198*np.cos(t)])
        q=np.vstack((pts,[[1.347,.0,1.853],[1.561,.0,1.589],[1.857,.0,1.338]]))
        boundary.extend(q@R.T)
    mesh=V(boundary)[None,:,:]*np.linspace(.01,1.,15)[:,None,None]
    mesh[:,:,1]=.217
    surface(mesh,I,O,value=.896,age=.241)
    # The surviving low nozzle pedestal with a bead course under its lid.
    section=[(.151,.331),(.199,.364),(.237,.371),(.259,.358),(.293,.314),(.326,.309),
             (.347,.327),(.368,.339),(.412,.312),(.441,.256),(.474,.218),(.571,.227),
             (.601,.281),(.632,.277),(.669,.293),(.689,.339),(.714,.337),(.798,.325),
             (.817,.334),(.843,.353),(.861,.327),(.887,.318),(.917,.237),(.93,.149),(.937,.011)]
    surface(revolution(section,64),I,O,value=.905,age=.206)
    for k in range(24):
        a=k*pi/12.
        A=Ry(a)
        p=O+A@V([.0,.528,.263])
        surface(revolution([(-.049,.007),(-.021,.034),(.0,.039),(.024,.033),(.047,.006)],7),I,p,value=.864,age=.211)
        lancet(O+A@V([0.,.708,.332]),A@Rz(-.781),.103)
    hit(O+UP*.51,(.637,.923,.644))
    # One layer of pale sediment closes the irregular spaces between flags.
    under=revolution([(.177,.001),(.177,.83),(.177,1.68),(.177,2.052)],48)
    surface(under[::-1],I,O,value=.843,age=.25)
    # Foundation beneath overlapping scallop flags. Low, with a broad margin.
    slab(O+UP*.09,(3.077,.184,3.061),wear=.028,age=.336,val=.828)
    for s in [-1.,1.]:
        for t in [-1.,1.]:
            slab(O+[s*1.039,.081,t*1.042],(1.359,.184,1.361),wear=.017,val=.871,age=.326)
    for i in range(238):
        a=rnd(.0,2*pi)
        t=rnd(2.94,3.77)
        p=O+V([t*cos(a),.032,t*sin(a)])
        r=rnd(.032,.122)
        # Six-sided broken cobbles use a much smaller stream than a full fractured block.
        q=revolution([(-.033,.674),(.236,1.),(.44,.832),(.517,.274)],6)
        q*=V([r,.8*r,.67*r])
        surface(q,Ry(rnd(-pi,pi)),p,value=rnd(.406,.781),age=.616,soil=rnd(.173,.712))

def arc_deck():
    region("NorthDeck")
    O=V([0.,0.,NORTH])
    stock_color={'value':.735,'age':.456,'soil':2.02}
    panels=[]
    for j in range(16):
        a=pi*j/16.
        b=pi*(j+1)/16.
        p=O+V([4.243*cos(a),.0,-4.032*sin(a)])
        q=O+V([4.243*cos(b),.0,-4.032*sin(b)])
        d=q-p
        yaw=atan2(-d[2],d[0])
        axis=Ry(yaw)
        step=np.linalg.norm(d)
        center=(p+q)*.5
        # Cross-braced wood deck with radial planking and a continuous rope guard.
        for k in [1.,-1.]:
            offset=axis@V([.0,.0,.442*k])
            stock(p+offset+UP*.314,q+offset+UP*.314,.103,.104,**stock_color)
            stock(p+offset+UP*.059,q+offset+UP*.298,.048,.043,**stock_color)
            stock(p+offset+UP*.293,q+offset+UP*.039,.048,.043,**stock_color)
            prism(p+offset+UP*.183,(.071,.379,.071),axis,**stock_color)
        for k in range(6):
            theta=a+(b-a)*(k+.5)/6.
            point=O+V([4.243*cos(theta),.388,-4.032*sin(theta)])
            prism(point,(step/6.+.011,.063,1.084),Ry(theta-pi*.5),value=rnd(.761,.856),age=.413,soil=2.04)
        hit(center+UP*.216,(step+.098,.411,1.051),yaw)
    path=[(3.73*cos(t),.422,NORTH-3.511*sin(t)) for t in np.linspace(.0,pi,11)]
    rope(path,.58,1.406)
    for side in [-1.,1.]:
        for j in range(3):
            slab((side*4.241,.068*(3-j),NORTH+.174+j*.376),(1.112,.137*(3-j),.383),wear=.018,val=.77,age=.391,soil=2.07)
        hit((side*4.242,.174,NORTH+.557),(1.135,.134,1.316),0.,.351)

def packed_earth(p,width,depth,h):
    # Exposed compacted earthen lifts with asymmetric undercuts under the surviving cap.
    p=V(p)
    corners=V([[-width*.5,-depth*.5],[width*.5,-depth*.5],[width*.5,depth*.5],[-width*.5,depth*.5]])
    edges=[]
    for i in range(4):
        a,b=corners[i],corners[(i+1)%4]
        length=np.linalg.norm(b-a)
        t=np.linspace(.0,1.,round(length/.129),endpoint=False)
        edges.extend(a+(b-a)*k for k in t)
    q=V(edges)
    span=np.linspace(-.05,h,38)
    x=np.broadcast_to(q[None,:,0],(38,len(q)))
    z=np.broadcast_to(q[None,:,1],x.shape)
    t=np.broadcast_to(span[:,None],x.shape)
    collar=t+.059*np.sin(x*.592+t)+.041*np.sin(z*1.441+t*.731)
    patchy=np.clip(.46+.352*np.sin(x*2.173+t*.753)+.119*np.cos(z*5.1),.05,.87)
    strata=.012*np.sin(collar*39.3+x*.117)*patchy
    base=st.relief_noise(t.shape,.025,1.367)+st.relief_noise(t.shape,.014,.462)
    loss=np.interp(collar,[.0,.38,.79,1.18,1.5,1.91,h],[.061,.024,-.043,-.026,.007,.0,-.051])+base+strata
    y=t+rnd(-.017,.017,t.shape)
    y[-1]+=st.relief_noise((len(q),),.023,1.114)
    direction=unit(q)
    v=np.stack([x+direction[:,0]*loss,y,z+direction[:,1]*loss],axis=2)
    surface(v,I,p,value=.724,age=.58,soil=1.)
    for j,(size,thick) in enumerate([(width,depth),(depth,width),(width,depth),(depth,width)]):
        angle=j*pi*.5
        local=(v@Ry(angle))-V([0.,0.,thick*.5])
        face=local[local[:,:,2]>-.146]
        base=p+Ry(angle)@V([0.,0.,thick*.5])
        st.exposed_fill(base,size,h,angle,face,174712+j,compact=True)
    slab(p+UP*(h-.103),(width-.202,.177,depth-.203),wear=.053,val=.636,age=.532,soil=.916)
    hit(p+UP*(.49*h),(width-.037,h*.983,depth-.023))

def returning_flight(sign):
    # Surviving fan-shaped stair treads. A series of overlapping tangent
    # ramps keeps the curved path walkable, including the inner edge.
    path=curve([(5.816*sign,-2.652),(6.036*sign,-1.262),(6.712*sign,.037),(7.832*sign,.91),(9.216*sign,1.362)],10)
    n=len(path)-1
    h=1.112
    for j in range(n):
        a,b=path[j],path[j+1]
        p=(a+b)*.5
        r=np.linalg.norm(b-a)
        angle=atan2((b-a)[0],(b-a)[1])
        rot=Ry(angle)
        level=h*(1.-j/n)
        slab((p[0],level*.5,p[1]),(2.133,level,r+.19),rot,wear=.039,battered=.023,val=.689,age=.432)
        slab((p[0],level-.057,p[1]),(2.182,.162,r+.137),rot,wear=.035,battered=.017,val=.796,age=.369)
        hit((p[0],level-.082,p[1]),(2.134,.132,r+.318),angle,atan2(h/n,r))
        if j%2==0:
            slab(V([p[0],level*.5,p[1]])+rot@V([1.096*sign,.074,.0]),(.246,level+.174,r+.318),rot,
                 wear=.037,battered=.052,val=.783,age=.391)
def north_site():
    region("Xieqiqu")
    # The isolated two-part rectangular remnant and the sloping broken backing.
    packed_earth((2.446,.0,-1.063),7.377,2.704,2.331)
    slab((-3.134,.261,.139),(1.471,.543,1.26),wear=.061,age=.468,battered=.039,val=.691)
    slab((-3.189,1.783,.116),(1.087,2.571,1.131),Ry(.013),wear=.049,battered=.071,val=.811,age=.33)
    slab((-3.214,3.837,.097),(1.094,1.512,1.119),Ry(.005)@Rz(-.028),wear=.059,battered=.078,val=.801,age=.294)
    hit((-3.169,2.289,.119),(1.166,4.585,1.207))
    # Rough re-dressing and broken horizontal bedding, unique to the exposed stump.
    a=np.linspace(.0,1.,37)
    b=np.linspace(.0,1.,97)
    a,b=np.meshgrid(a,b)
    for flip in [0,1]:
        qx=(a-.5)*.997
        qy=.553+3.919*b
        qz=.574+.003*np.sin(a*39.+b*141.)+.004*np.cos(b*97.-a*43.)
        qz+=relief_noise(a.shape,.012,1.53)+relief_noise(a.shape,.007,.514)
        qz-=np.clip(.049-abs(qy-3.087),.0,.05)
        relief=np.stack([qx,qy,qz],axis=2)@Ry(pi*flip).T+[-3.198,.0,.102]
        patch(relief,value=.779,age=.413)
    # Two precarious fragments in the photograph are supported by irregular chocks.
    shard((2.786,2.602,-.804),(.968,.726,1.136),Ry(.238),age=.438)
    dropped((3.376,2.885,-.816),.151,1.916,-.639,1)
    for x0 in [4.743,5.378]:
        shard((x0,2.431,-.626),(.696,.426,.946),Ry(.239),age=.413)
    slab((5.021,2.672,-.633),(2.021,.331,1.137),Ry(-.096)@Rz(.069),wear=.055,val=.767,battered=.077)
    dropped((-.443,2.483,-.449),-.083,1.27,.029,0)
    slab((-.182,2.532,-.439),(.681,.466,.814),Ry(.12),wear=.041,val=.825)
    for sign in [-1.,1.]:
        returning_flight(sign)
    slab((.0,.517,-4.115),(13.544,1.062,3.062),wear=.043,val=.649,age=.436,soil=.531)
    hit((.0,.537,-4.118),(13.591,1.131,3.171))
    patch_pavers(-6.579,6.576,-5.655,-2.594,.939,1.126,.013,.466,.12)
    # The surviving west passage remains open between loose masonry.
    for x,z,h,w in [(-5.847,-4.922,1.189,.854),(-2.654,-4.688,1.477,.643),
                   (-.129,-4.837,1.313,.526),(3.745,-5.091,1.849,.68)]:
        slab((x,1.137+h*.5,z),(w,h,w*1.264),Ry(rnd(-.073,.133)),wear=.061,val=.712,battered=.058)
        shard((x,1.084+h,z),(w+.172,.39,w+.28),Ry(-.138),age=.337,fracture=.223)
        hit((x,1.127+h*.5,z),(w+.054,h,w*1.27))
    for sign in [-1.,1.]:
        for x,z in [(7.321,-6.247),(10.736,-3.471),(9.813,-8.325),(10.733,-5.951)]:
            fieldstones((x*sign,z),12,V([1.321,1.19]),1.344)
        for j in range(6):
            h=rnd(.449,1.16)
            x=sign*(8.344+j*.611)
            z=rnd(-8.531,-5.29)
            slab((x,h*.5,z),(.557,h,.742),Ry(.057*sign),wear=.053,battered=.031,val=.765,age=.448)
        for x,z in [(7.793,-8.619),(9.18,-3.736)]:
            dropped((x*sign,.583,z),rnd(-.781,.566),1.731,rnd(-.428,.337),1)
    region("PierFragments")
    for x,z,yaw in [(-1.023,1.517,.044),(.31,1.484,.113),(1.635,1.475,.067)]:
        R=Ry(yaw)@Rx(-1.363)
        p=V([x,.287,z])
        slab(p,(1.264,1.644,.523),R,wear=.057,val=.771,battered=.063)
        for k in [-1.,1.]:
            slab(p+R@V([k*.534,.0,.273]),(.103,1.482,.087),R,wear=.016,val=.864,age=.33)
            slab(p+R@V([.0,k*.688,.276]),(1.108,.092,.096),R,wear=.017,val=.796,age=.4)
        for i in range(11):
            a=pi*2.*i/11.
            ar=R@Rz(a)
            origin=p+ar@V([.0,.064,.261])
            lancet(origin,ar,.367)
        hit((x,.253,z),(1.272,.539,1.63),yaw)
    for x,z in [(3.228,1.053),(4.836,1.011),(-6.479,1.914)]:
        fieldstones((x,z),6,V([.837,.478]),1.074)
    archivolt((2.864,.198,.851),.144,.126,.613)
    for sign in [-1.,1.]:
        rope([(0.,.0,3.119),(5.827*sign,.0,3.204),(8.139*sign,.0,2.998)],.651,1.739)
        patch_pavers(8.778*sign-1.076,8.778*sign+1.076,2.524,4.279,.622,.046,.012,.411,.06)
    # Angled interpretation stand, pale inscription over an ornamented stone base.
    p=V([-3.912,.189,1.857])
    base(p-UP*.164,I,1.628,.907)
    slab(p+UP*.326,(1.734,.374,.996),wear=.034,val=.841,age=.283)
    slab(p+UP*.537,(1.818,.093,1.123),wear=.021,val=.869,age=.271)
    slab(p+UP*.893,(1.724,.902,.095),Rx(-.886),wear=.016,val=.929,age=.198)
    for s in [-1.,1.]:
        slab(p+V([s*.556,.657,-.207]),(.076,.477,.122),wear=.014,val=.659,age=.63,soil=2.1)
    hit(p+[.0,.453,.0],(1.798,1.168,1.134))
    for j in range(12):
        lancet(p+V([-.721+j*.131,.229,.498]),Rz(.377),.216)

def south_site():
    region("SouthPool")
    # Four petals of the larger southern pool. Lost coping and subsidence
    # are left visible. There is no replacement bronze sculpture or jet.
    center=V([.0,9.424])
    for k in range(4):
        start=k*pi*.5
        a=np.linspace(start,start+pi*.5,71)
        mod=1.+.125*np.cos(4.*a)
        q=np.column_stack([6.512*np.cos(a)*mod,3.771*np.sin(a)*mod])+center
        course_path(q,.527,.259,-.013,1.137,.473,.148,.037)
        for lo,hi in [(3,21),(26,58),(62,70)]:
            if k in (0,2) and lo==3:continue
            course_path(q[lo:hi],.428,.224,.228,.937,.411,.064,.029)
        for a0,b in zip(q[::10],q[10::10]):
            mid=(a0+b)*.5
            yaw=atan2(a0[1]-b[1],b[0]-a0[0])
            if abs(mid[0])>1.457:hit((mid[0],.147,mid[1]),(np.linalg.norm(a0-b),.327,.463),yaw)
    for j in range(19):
        t=rnd(.0,pi*2.)
        x=cos(t)*rnd(.425,1.014)
        z=sin(t)*rnd(.393,1.126)
        shard((x,.163,9.357+z),(rnd(.373,.75),rnd(.431,.742),rnd(.531,.936)),Ry(t),age=.481,soil=.234)
    hit((.0,.237,9.357),(1.528,.527,1.368))
    # Half-round low plinth with an open central drain.
    surface(revolution([(.017,.643),(.152,.573),(.311,.551),(.419,.647),(.477,.642),
        (.509,.558),(.688,.531),(.731,.571),(.776,.381),(.782,.177),(.352,.164)],35),I,(.0,.0,9.371),value=.759,age=.363)
    for side in [-1.,1.]:
        fieldstones((side*6.621,8.496),19,V([.729,1.322]),.746)
        for j in range(6):
            slab((side*(.763+j*.918),.035,11.521-j*.222),(.803,.107,.813),Ry(.093*j),wear=.022,val=.641,age=.427)
        rope([(.0,.0,14.441),(5.864*side,.0,13.978),(8.281*side,.0,11.634),
              (8.779*side,.0,7.431),(7.838*side,.0,5.464)],.711,1.715)
    approach(14.776,16.047,6.592,.0,.811,.353)
def xieqiqu():
    north_basin()
    arc_deck()
    north_site()
    south_site()

def main():
    choices={'haiyan':(175916,haiyan),'fangwai':(175927,fangwai),'xieqiqu':(175908,xieqiqu)}
    parser=argparse.ArgumentParser(description='Pack local Yuanmingyuan sculpture layers')
    parser.add_argument('site',nargs='*',metavar='SITE')
    args=parser.parse_args()
    for name in args.site or choices:
        if name not in choices:parser.error('SITE must be haiyan, fangwai or xieqiqu')
        seed,builder=choices[name]
        st.rng.bit_generator.state=np.random.default_rng(seed).bit_generator.state
        st.groups.clear()
        st.boxes.clear()
        start=time.perf_counter()
        builder()
        st.write(st.P.with_name('ymy_gallery_'+name+'.bin'))
        print(name,round(time.perf_counter()-start,3),'s')
if __name__=='__main__':
    main()
