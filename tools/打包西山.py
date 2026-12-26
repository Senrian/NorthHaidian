from pathlib import Path
Path("../.terrain").mkdir(exist_ok=True)
from 生成西山 import *
grid=np.load('../.terrain/grid.npy')
forest=np.load('../.terrain/forest.npy')
y=grid[:,:,:2].copy().view('<u2').reshape(H,W).astype('f')/128.
path=grid[:,:,2].astype('f')/10.
print('height',y.min(),y.max(),'path length',d[-1])
u=points(np.linspace(0,d[-1],round(d[-1])+1));q=[(u[:,1]-Z)/2,(u[:,0]-X)/2]
elev=nd.map_coordinates(y,q,order=1)
print('max grade',np.abs(np.diff(elev)).max(),u[np.argmax(np.abs(np.diff(elev)))])
def put(f,*items):f.write(struct.pack('<'+'i'*len(items),*items))
def block(f,data):
 payload=zlib.compress(data.tobytes(),5)
 put(f,len(payload));f.write(payload)
with open('assets/west_land.bin','wb') as f:
 put(f,len(u));f.write(u.astype('f').tobytes())
 block(f,grid)
 for j in range(0,H-1,128):
  for i in range(0,W-1,128):
   a=y[j:j+129,i:i+129]
   put(f,int(a.min()),int(a.max()+1))
   block(f,a*.5)
s1,s2=np.gradient(y,2.)
slope=np.hypot(s1,s2)
z,x=np.mgrid[:H,:W].astype('f')*2
x+=X;z+=Z
loc=lake(x,z)
shade=np.clip(((s2*.83-s1*.55)+.89)/np.sqrt(slope*slope+1),.03,1.4)
scl=(.70+.38*shade-.16*grid[:,:,3]/255)
rgb=np.stack([46+.089*y,79+.088*y,69+.035*y],axis=2)*scl[:,:,None]
rgb[np.abs(y%20-10)>9.32]*=1.132
rgb[loc<1.035]=[65,135,155];rgb[loc<.94]=[43,116,145]
rgb[:,:,:]+=np.random.default_rng(1892).normal(0,1.4,(H,W,1))
im=Image.fromarray(np.clip(rgb,0,255).astype('u1')).crop((136,0,3072,1549)).resize((1762,930),Image.Resampling.LANCZOS)
im.save('assets/west_map.bin','JPEG',quality=93,subsampling=0)
del rgb,x,z,scl
# Density clumps and colour ecotones using near models and the corresponding distant tree cards.
rng=np.random.default_rng(19900504)
tz,tx=np.mgrid[Z:1000:5.45,X:-1813:5.45]
tx+=rng.uniform(-2.1,2.1,tx.shape);tz+=rng.uniform(-2.1,2.1,tx.shape)
k=np.rint((tz-Z)/2).astype(int).clip(0,H-1),np.rint((tx-X)/2).astype(int)
n=forest[k];sl=slope[k];l=loc[k]
cliff=np.where((abs(tx+4910)<258)&(tz<-2300),1.684,1.15)
keep=(tz>Z+4)&(path[k]>6.4)&(sl<cliff)&(n>-.5)&(rng.random(n.shape)<np.clip(.055+1.13*n,.034,.94))
keep &= ~((abs(tx+5540)<27+.33*(tz+1160))&(tz>-1160)&(tz<-914))
keep &= ~((tx>-2123)&(tx<-1997)&(tz>-1068)&(tz<-1014))
keep &= ~((abs(tx+4920)<10+.29*(-tz-2190))&(tz<-2190)&(tz>-2265))
tx=tx[keep];tz=tz[keep];n=n[keep];sl=sl[keep]
ty=nd.map_coordinates(y,[(tz-Z)/2,(tx-X)/2],order=1)
zone=.5+.24*np.sin(tx/40+tz/63)+.24*np.sin(tz/28-tx/78)
r=rng.random(len(ty));species=np.select([r<np.clip(.06+ty*.0014+zone*.23,.1,.74),r<.63,r<.72,r<.78,r<.90,r<.945],[1,0,2,4,3,6],default=0)
big=rng.uniform(.76,1.54,len(ty))*(1-.32*s(.59,1.1,sl))
size=big*np.take([7.2,5.5,4.7,8.6,8,4.3,7.5],species)
angle=rng.uniform(0,6.28,len(ty));gain=rng.uniform(.78,1.26,len(ty))
print('forest count',len(ty))
tag=np.floor(tx/128).astype(int)+np.floor(tz/128).astype(int)*100
with open('assets/west_woods.bin','wb') as f:
 order=np.argsort(tag);keys,offsets=np.unique(tag[order],return_index=True)
 entries=np.stack([tx,ty-.14-sl*.21,tz,species,big,angle,gain,size],axis=1).astype('f')
 for a,b in zip(offsets,np.r_[offsets[1:],len(tx)]):
  part=entries[order[a:b]]
  put(f,int(part[0,0]//128),int(part[0,2]//128),b-a)
  f.write(part.tobytes())
  m=np.zeros((len(part),16),'f');m[:,0]=m[:,5]=m[:,10]=1.
  m[:,3:12:4]=part[:,:3];m[:,12]=part[:,3]
  m[:,13]=part[:,7]/10.5;m[:,14]=part[:,7]/11.45;m[:,15]=part[:,6]
  f.write(m.tobytes())
