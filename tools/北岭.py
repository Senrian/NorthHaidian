from pathlib import Path
Path("../.terrain").mkdir(exist_ok=True)
import numpy as np
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import dijkstra
from scipy.ndimage import gaussian_filter1d,map_coordinates
from scipy.spatial import cKDTree
import struct
f=open('assets/north_terrain.bin','rb');n=int.from_bytes(f.read(4),'little');road=np.fromfile(f,'<f4',n*2).reshape(-1,2)
w,h=224,332
X,Z=-6848,-8076
a=np.fromfile(f,'<u2',2049*2177*2).reshape(2177,2049,2)[:,:,0][(Z+11324)//4:(Z+11324)//4+h,(X+7680)//4:(X+7680)//4+w].astype('f')/128
idx=np.arange(w*h).reshape(h,w)
r,c=[],[]
for v,u in [(0,1),(1,0),(1,1),(1,-1),(2,1),(2,-1),(1,2),(1,-2)]:
 j=idx[:h-v,max(-u,0):min(w-u,w)].flatten()
 r.extend([j,j+w*v+u]);c.extend([j+w*v+u,j])
r,c=np.concatenate(r),np.concatenate(c)
L=np.hypot((r//w-c//w)*4.,(r%w-c%w)*4.)
incline=np.abs(a.flat[r]-a.flat[c])/L
cost=L*(1+incline**2*7.2+np.maximum(incline-.238,0)**2*165)
G=csr_matrix((cost,(r,c)),shape=(w*h,w*h))
def node(x,z):return round((x-X)/4)+w*round((z-Z)/4)
def line(p,q):
 start,end=node(*p),node(*q)
 _,prev=dijkstra(G,indices=start,return_predecessors=True)
 line=[end]
 while line[-1]!=start:line.append(prev[line[-1]])
 return np.array([(X+i%w*4,Z+i//w*4) for i in line[::-1]],float)
j=9085
start=road[j]+np.array([-6,11])
end=(-6327.65,-6865.5)
pts=line(start,end)
s=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]
t=np.linspace(0,s[-1],round(s[-1])+1)
raw=np.column_stack([np.interp(t,s,pts[:,j]) for j in range(2)])
pts=gaussian_filter1d(raw,3.,axis=0,mode='nearest')
pts[-9:]=np.linspace(pts[-9],end,9)
H=map_coordinates(a,[(pts[:,1]-Z)/4,(pts[:,0]-X)/4],order=1)
print(len(pts),np.max(abs(np.diff(H))),np.percentile(abs(np.diff(H)),99),[(i,*np.round(pts[i],2).tolist(),round(float(H[i]),2)) for i in range(0,len(pts),150)])
tree=cKDTree(pts)
z,x=np.mgrid[:h*4,:w*4];z+=Z;x+=X
d=tree.query(np.stack([x,z],axis=2),distance_upper_bound=12,workers=2)[0]
m=np.rint(np.minimum(d,12)*20).astype('u1')
with open('assets/west_ridge.bin','wb') as out:
 out.write(struct.pack('<i',len(pts)));out.write(pts.astype('f').tobytes());out.write(m.tobytes())

# Grade a narrow shoulder into the northern DEM, retaining the source elevations at the lookout, highway and camp.
rawx,rawz=np.meshgrid(X+np.arange(w)*4,Z+np.arange(h)*4)
d0,k=tree.query(np.stack([rawx,rawz],axis=2))
grade=gaussian_filter1d(H,6.)
def smooth(a,b,u):
 t=np.clip((u-a)/(b-a),0,1)
 return t*t*(3-2*t)
mix=(1-smooth(3.5,12.,d0))*smooth(2,26,k)*(1-smooth(1151,1183,k))*smooth(6.,18.,np.hypot(rawx+6270,rawz+7378))
patch=np.rint((a+(grade[k]-a)*mix)*128).astype('<u2')
with open('assets/west_ridge.bin','ab') as out:out.write(patch.tobytes())
