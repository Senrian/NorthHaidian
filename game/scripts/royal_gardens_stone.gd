extends RefCounted
## Surface nets for the naturally bored limestone standing stones. The same
## field forms the face, deep grooves and back side of each through-hole.
const Surface=preload("res://scripts/royal_gardens_surface.gd")
const NX:=24
const NY:=31
const NZ:=20
const ROW:=NX
const LAYER:=NX*NY
const COUNT:=NX*NY*NZ
const STEP:=.043
const ORIGIN:=Vector3(-.501,-.191,-.422)
const OFFSETS:=[0,1,ROW,ROW+1,LAYER,LAYER+1,LAYER+ROW,LAYER+ROW+1]
const EDGES:=[0,1,2,3,4,5,6,7,0,2,1,3,4,6,5,7,0,4,1,5,2,6,3,7]
const CORNERS:=[Vector3.ZERO,Vector3.RIGHT,Vector3.UP,Vector3(1,1,0),Vector3.BACK,
	Vector3(1,0,1),Vector3(0,1,1),Vector3.ONE]
var noise:=FastNoiseLite.new()
var phi:=.0
var profile:=0

func _field(x:float,y:float,z:float)->float:
	var cy:=y-.436
	var coarse:=noise.get_noise_3d(x*1.7,y*.917,z*1.4)
	var fine:=noise.get_noise_3d(x*4.27,y*2.27,z*4.31)
	var ox:=x+.056*sin(7.*y+phi)+.024*cos(13.171*y+2.*phi)+.051*coarse
	var oz:=z+.063*cos(9.*x+4.*y+phi)+.039*sin(9.*y)+.044*fine
	var rx:=.293+.066*sin(y*10.31+phi)+.041*cos(y*12.+2.1)
	var rz:=.203+.066*cos(y*9.41+x*7.3+phi)
	var skin:=.23*(sqrt(pow(ox/rx,2.)+pow(oz/rz,2.)+cy*cy*3.27)-1.)
	var toe:=sqrt((x*.67)*(x*.67)+pow(y-.016,2.)+.76*z*z)-.171
	skin=minf(skin,toe)
	# Long flutes weather down the face between much smaller pits.
	var streak:=sin(ox*81.+cy*2.51+oz*26.+coarse*2.)
	skin+=.039*coarse+.016*fine+.009*streak
	# Distinct joints in the bedding produce a horizontal arch, a slanted
	# vertical flute and two small windows on different sides of the lake.
	if profile==1:
		var fissure:=sqrt(pow((ox-.271*cy+.063+.132*z)*1.951,2.)+pow((y-.453-.238*x)*.653,2.))-.128
		var gap:=sqrt(pow((oz-.039+.23*x)*1.387,2.)+pow(y-.731-.418*x,2.))-.091
		var edge:=sqrt(pow((ox-.156-.13*z)*1.318,2.)+pow(y-.274+.243*x,2.))-.071
		skin+=.02*sin(11.*x+19.*y-.463)+.026*coarse+.012*streak
		return maxf(skin,-minf(fissure,minf(gap,edge))+.028*coarse+.01*fine)
	if profile==2:
		var upper:=sqrt(pow((ox+.087+.187*z)*.83,2.)+pow(y-.593+.197*ox+.113*z,2.))-.088
		var lower:=sqrt(pow((ox-.099+.24*z)*1.385,2.)+pow(y-.36-.384*x-.103*z,2.))-.083
		var slot:=sqrt(pow((oz+.039-.276*x)*1.123,2.)+pow(y-.292+.147*x,2.))-.079
		skin+=.012*sin(y*52.+1.7*x+coarse*2.)+.035*coarse+.009*fine
		return maxf(skin,-minf(upper,minf(lower,slot))+.022*coarse+.017*fine)
	var tunnel:=sqrt(pow((ox+.043+.227*z)*.887,2.)+pow(y-.316-.217*ox-.13*z,2.))-.121
	var eye:=sqrt(pow((ox-.052-.22*z)*1.173,2.)+pow(y-.665-.137*x+.16*z,2.))-.102
	var narrow:=sqrt(pow((ox+.13+.106*z)*1.316,2.)+pow(y-.553+.165*x-.038*z,2.))-.063
	var port:=sqrt(pow((oz+.056+.212*x)*1.219,2.)+pow(y-.818+.244*x,2.))-.079
	var voids:=minf(minf(eye,narrow),minf(tunnel,port))
	return maxf(skin,-voids+.026*coarse+.016*fine)

func _face(out:PackedInt32Array,at:PackedInt32Array,i:int,b:int,c:int,reverse:bool)->void:
	var p:=at[i]
	var q:=at[i-b] if reverse else at[i-c]
	var r:=at[i-b-c]
	var t:=at[i-c] if reverse else at[i-b]
	if mini(mini(p,q),mini(r,t))<0:return
	out.append(p)
	out.append(q)
	out.append(r)
	out.append(p)
	out.append(r)
	out.append(t)

func build(variant:int,mat:Material)->Mesh:
	profile=variant%3
	# These erosion fields keep each stone a single connected solid.
	noise.seed=[17463,21788,18328][profile]
	noise.frequency=2.91
	noise.fractal_octaves=3
	phi=profile*2.312+.124
	var s:=Surface.new()
	var field:=PackedFloat32Array()
	field.resize(COUNT)
	var ids:=PackedInt32Array()
	ids.resize(COUNT)
	ids.fill(-1)
	for idx in COUNT:
		var x:=idx%NX
		var y:=(idx/ROW)%NY
		var z:=idx/LAYER
		if x==0 or y==0 or z==0 or x==NX-1 or y==NY-1 or z==NZ-1:
			field[idx]=STEP
			continue
		var p:=ORIGIN+Vector3(x,y,z)*STEP
		field[idx]=_field(p.x,p.y,p.z)
	var v:=PackedFloat32Array()
	v.resize(8)
	for idx in COUNT-LAYER:
		var x:=idx%NX
		var y:=(idx/ROW)%NY
		if x==NX-1 or y==NY-1:continue
		var mask:=0
		for j in 8:
			v[j]=field[idx+OFFSETS[j]]
			if v[j]<0.:mask|=1<<j
		if mask==0 or mask==255:continue
		var center:=Vector3.ZERO
		var hits:=0
		for j in range(0,24,2):
			var a:int=EDGES[j]
			var b:int=EDGES[j+1]
			if (v[a]<0.)==(v[b]<0.):continue
			center+=CORNERS[a].lerp(CORNERS[b],v[a]/(v[a]-v[b]))
			hits+=1
		var n:=Vector3(v[1]+v[3]+v[5]+v[7]-v[0]-v[2]-v[4]-v[6],
			v[2]+v[3]+v[6]+v[7]-v[0]-v[1]-v[4]-v[5],
			v[4]+v[5]+v[6]+v[7]-v[0]-v[1]-v[2]-v[3]).normalized()
		var p:=ORIGIN+(Vector3(x,y,idx/LAYER)+center/hits)*STEP
		ids[idx]=s.positions.size()
		var occlusion:=smoothstep(-.121,.122,p.z*n.z+.623*p.x*n.x+.074*n.y)
		s.vertex(p,n,Vector2(p.x,p.y),Color(.7,.34+.65*occlusion,.0,1.))
		if (v[0]<0.)!=(v[1]<0.):_face(s.faces,ids,idx,ROW,LAYER,v[0]>0.)
		if (v[0]<0.)!=(v[2]<0.):_face(s.faces,ids,idx,LAYER,1,v[0]>0.)
		if (v[0]<0.)!=(v[4]<0.):_face(s.faces,ids,idx,1,ROW,v[0]>0.)
	return s.finish(mat)
