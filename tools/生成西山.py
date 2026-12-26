from pathlib import Path
Path("../.terrain").mkdir(exist_ok=True)
import numpy as np, scipy.ndimage as nd
from scipy.interpolate import CubicSpline,PchipInterpolator
from scipy.spatial import cKDTree
from PIL import Image
import struct,os,math,zlib
np.random.seed(26981)
X,Z=-7952,-2620
W,H=3073,2049
# A traverse via the river steps, the old pilgrimage road and the saddle.
ns=np.array([
[-1808,-978,0],[-1860,-993,1],[-1980,-966,12],[-2090,-1010,22],[-2180,-1031,24],[-2280,-990,36],[-2340,-990,36],[-2400,-990,36],[-2480,-990,36],[-2530,-1004,39],[-2590,-1088,48],[-2700,-1120,53],[-2780,-1102,58],[-2840,-1164,65],[-2880,-1240,71],[-2960,-1278,81],[-3040,-1296,86],[-3100,-1296,86],[-3150,-1296,86],[-3250,-1256,96],[-3348,-1247,103],[-3444,-1160,112],[-3598,-1115,132],[-3660,-992,149],[-3700,-948,157.6],[-3720,-940,158],[-3790,-940,158],[-3860,-940,158],[-4012,-987,167],[-4084,-1063,176],[-4238,-1090,181],[-4280,-1168,190],[-4382,-1270,199],[-4540,-1354,201],[-4650,-1370,205],[-4750,-1360,211],[-4820,-1275,222],[-4950,-1265,236],[-5030,-1200,243],[-5170,-1190,257],[-5270,-1265,269],[-5370,-1240,278],[-5480,-1160,290],[-5540,-1160,290],[-5600,-1160,290],[-5750,-1240,300],[-5860,-1196,298],[-5950,-1056,277],[-6080,-1030,267],[-6210,-916,255],[-6370,-860,240],[-6490,-860,239],[-6660,-870,234],[-6790,-985,219],[-6940,-1100,210],[-7010,-1310,216],[-6950,-1460,223],[-7020,-1610,232],[-7110,-1730,246],[-7110,-1790,246],[-7110,-1850,246],[-6950,-2020,220],[-6750,-1990,201],[-6620,-1890,191],[-6440,-1866,176],[-6200,-1930,168],[-6060,-1980,169],[-5910,-1980,169],[-5750,-1980,169],[-5560,-2090,140],[-5480,-2190,126],[-5260,-2280,105],[-5060,-2190,72],[-4960,-2190,61],[-4920,-2190,60],[-4880,-2190,59],[-4790,-2196,49],[-4590,-2300,29],[-4510,-2410,18],[-4520,-2540,2],[-4510,-2620,0]
],float)
d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(ns[:,:2],axis=0),axis=1))]
points=CubicSpline(d,ns[:,:2],axis=0)
t=np.linspace(0,d[-1],int(d[-1]*2))
road=points(t); heights=PchipInterpolator(d,ns[:,2])(t)
track=cKDTree(road)
dem=np.fromfile('assets/relief.bin','<u2').reshape(2001,1001).astype('f')/8
def s(a,b,u):
 v=np.clip((u-a)/(b-a),0,1);return v*v*(3-2*v)
def g(x,z,w,d):return np.exp(-((x/w)**2+(z/d)**2))
pads=[(-2060,-1040,22,59,22,29),(-2400,-990,36,79,54,57),(-3100,-1296,86,44,56,115),(-3790,-940,158,47,46,72),(-4650,-1370,205,10,12,21),(-5540,-1160,290,24,24,47),(-6490,-860,239,13,12,22),(-7110,-1790,246,28,26,40),(-5910,-1980,169,14,9,20),(-4920,-2190,60,15,11,24)]
def lake(x,z):
 a=np.arctan2(z+2085,x+5910)
 return np.hypot((x+5910)/159,(z+2085)/87)+.042*np.cos(5*a)-.06*np.sin(3*a)+.028*np.cos(9*a)
def build():
 rng=np.random.default_rng(719)
 fields=[]
 for period in [350,170,83,36,16,6,161,41,9]:
  fields.append((period,nd.spline_filter(rng.normal(size=(int(H*2/period)+8,int(W*2/period)+8)),output='f')))
 def noise(i):
  period,field=fields[i]
  return nd.map_coordinates(field,[(z-Z)/period+3,(x-X)/period+3],order=3,prefilter=False)
 out=np.zeros((H,W,4),np.uint8)
 forest=np.zeros((H,W),'f')
 for start in range(0,H,64):
  sl=slice(start,min(start+64,H))
  z,x=np.mgrid[start:sl.stop,0:W].astype('f')*2
  x+=X;z+=Z
  dist,k=track.query(np.stack([x,z],axis=2),distance_upper_bound=200,workers=3)
  v=heights[np.minimum(k,len(t)-1)].astype('f')
  dist=dist.astype('f')
  topo=nd.map_coordinates(dem,[(z+2360)/8.42+1500,(x+2540)/8.42+500],order=1,mode='reflect')
  base=30+129*s(-2090,-4900,x)+.132*np.maximum(0,topo-75)
  ridge=81*g(x+3600,z+1440,720,330)+127*g(x+5380,z+1470,840,445)+107*g(x+7180,z+1820,480,495)
  ridge+=100*g(x+6880,z+102,720,215)+153*g(x+5600,z-350,1830,300)-95*g(x+5520,z+675,830,417)
  relief=noise(0)*28+noise(1)*15-(np.abs(noise(2))-.55)*11+noise(3)*3.7+noise(4)*1.3+noise(5)*.32
  a=np.maximum(6,base+ridge+relief*s(-1800,-3220,x))
  a*=s(-1780,-2680,x)*s(-2620,-1970,z)
  a-=np.minimum(a*.85,56.)*g(x+4600,z+2210,670,206)
  a+=34*g(x+3100,z+1388,86,52)
  a=np.maximum(.24,a)
  blend=s(6,np.clip(53+abs(a-v)*1.5,56,196),dist)
  a=v+(a-v)*blend+(noise(5)*.043)*s(3,6,dist)*(1-blend)
  # Scree, a level shoreline and a deep irregular basin. Keep both approaches open.
  l=lake(x,z)
  basin=168.95-2.55*s(1.075,.91,l)+(.09*noise(5)+1.45*s(1.08,1.31,l))*s(.99,1.13,l)
  a+= (basin-a)*(1-s(1.13,1.67,l))*s(1,6,dist)
  forestness=.60+.25*noise(6)+.18*noise(7)+.075*noise(8)
  forestness-=.6*g(x+6480,z+860,287,208)+.44*g(x+5950,z+1990,330,169)
  forestness-=.45*g(x+4930,z+2170,190,166)
  for px,pz,y,w,h,b in pads:
   u=np.hypot(np.maximum(0,abs(x-px)-w),np.maximum(0,abs(z-pz)-h))
   a+= (y-a)*(1-s(0,b,u))
   forestness=np.where(u<3,-1,forestness)
  forestness=np.where(((abs(x+5540)<27+.32*(z+1160))&(z>-1160)&(z<-908))|((abs(x+6490)<45)&(abs(z+860)<42))|(l<1.14),-1,forestness)
  # Break up the open ground midway down the lookout without obscuring the view.
  forestness=np.where((abs(x+5540)<70)&(z>-1138)&(z<-967),.095+.04*noise(7),forestness)
  forestness=np.where((abs(x+3100)<44)&(z<-1349)&(z>-1410),.91,forestness)
  # Lift a serrated rock ridge behind the far shore, leaving the pass clear.
  spurs=(45+16*noise(1)+8*noise(2))*g(x+5990,z+2350,363,118)
  shoulder=27*g(x+5670,z+2320,119,129)+39*g(x+6130,z+2328,145,115)
  ridge_tarn=np.clip(169+spurs+shoulder+noise(3)*2.2,168.,338.)
  lip=s(-2178.,-2295.,z)*(1.-s(-2360.,-2585.,z))*(1.-s(276.,510.,abs(x+5920)))*s(1.09,1.46,l)*s(31,175,dist)
  a+=(np.maximum(a,ridge_tarn)-a)*lip
  forestness+=.54*lip
  # View through the saddle to the north. Keep trees on the shoulders and in the draw.
  valley=s(-2205,-2271,z)*(1-s(50.,221.,abs(x+4890)))*s(5,32,dist)
  target=np.clip((z+2620)*.142+noise(2)*3.15+noise(3)*1.15,0,65)
  a+=valley*(np.minimum(a,target)-a)
  forestness+=.32*valley
  # A grade break just past the lookout opens the sightline over the canopy.
  bowl=s(-2201.,-2219.,z)*(1-s(-2380.,-2530.,z))*(1-s(54.,137.,abs(x+4912.)))*s(4.5,11.,dist)
  slope_top=60.-.33*(-z-2201.)+np.clip(noise(3),-2.,2.)*s(-2203.,-2231.,z)
  a+=bowl*(np.minimum(a,np.maximum(slope_top,26.+noise(2)*3.))-a)
  # Two staggered pine-covered shoulders beyond the dip, receding through the haze.
  north=(108*g(x+5010,z+2460,131,99)+82*g(x+4757,z+2422,109,66)+66*g(x+4883,z+2522,157,59))
  shaped=(noise(2)*13+noise(3)*8.2+noise(4)*4.6+noise(5)*.92)*s(9.,72.,north)
  a+=np.maximum(north+shaped,0.)*s(18.,126.,dist)*s(-2294.,-2358.,z)
  forestness+=.32*s(31.,87.,north)
  forestness+=.46*s(12.,23.,np.abs(x+4920.))*bowl
  # Connect Xingxili to the path through a gently inclined pedestrian apron.
  q=np.clip(((x+2085)*12-(z+1007)*14)/340,0,1)
  spur=np.hypot(x+2085-q*12,z+1007+q*14)
  a+=(22.-a)*s(3.,12.,dist)*(1.-s(2.8,8.,spur))
  dist=np.minimum(dist,spur)
  forestness=np.where(spur<4.75,-1,forestness)
  a-=.85*(1-s(.62,1.,np.hypot((x+3100)/12,(z+1315)/10)))
  a*=s(-1808,-1858,x)*s(-2620,-2550,z)
  a=np.clip(a,0,509.)
  mask=s(-1816,-1830,x)*s(-2626,-2592,z)
  out[sl,:,:2]=np.rint(a*128).astype('<u2').view('u1').reshape(x.shape+(2,))
  out[sl,:,2]=np.rint(np.clip(dist*10,0,255)).astype('u1')
  out[sl,:,3]=np.rint(np.clip(forestness*mask,0,1)*255).astype('u1')
  forest[sl]=np.where(mask<.4,-1,forestness)
 np.save('../.terrain/grid.npy',out)
 np.save('../.terrain/forest.npy',forest)
if __name__=='__main__':
 build()
