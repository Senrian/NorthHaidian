extends RefCounted
## One rest mesh per hooked fish, oriented nose left. UV2.x is the tissue
## index used by the skin material, UV2.y is local height on the flank.
enum {FLANK, COVER, LIP, EYE, NOSTRIL, CAUDAL, DORSAL, PECTORAL, PELVIC, ANAL, BARBEL}
var family:=0
var depth:=.26
var _up:=Curve.new()
var _down:=Curve.new()
var _width:=Curve.new()
var _p:=PackedVector3Array()
var _n:=PackedVector3Array()
var _uv:=PackedVector2Array()
var _id:=PackedVector2Array()
var _tri:=PackedInt32Array()

func build(species:int,d:float)->ArrayMesh:
	family=species
	depth=d
	_profiles()
	# Closed tapered head, high shoulder, narrow wrist ahead of the tail.
	for i in 77:
		var x:=-.504+.838*(.5-.5*cos(PI*i/76.))
		var a:=_section(x)
		for j in 45:
			var phi:=j*TAU/44.
			var t:=sin(phi)
			_add(Vector3(x,a.x+a.y*t,a.z*cos(phi)),FLANK,Vector2(x,phi),t)
	_grid(76,44,false,true)
	for side in [-1.,1.]:
		_head(side)
		_paired(side)
	_tail()
	_median(false)
	_median(true)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=_p
	arrays[Mesh.ARRAY_NORMAL]=_n
	arrays[Mesh.ARRAY_TEX_UV]=_uv
	arrays[Mesh.ARRAY_TEX_UV2]=_id
	arrays[Mesh.ARRAY_INDEX]=_tri
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func _profiles()->void:
	# Measurements relative to body depth. Points are x, dorsal and ventral
	# height, then flank width. Shallow jaws in the tiny surface feeders.
	var mouth:float=[-.054,-.046,-.071,.006,.061,-.031,.102,-.092,.014][family]
	var jaw:float=[.008,.011,.019,.006,.003,.032,.002,.018,.013][family]
	var brow:float=[1.,.96,1.045,.902,.876,.837,.824,1.038,.886][family]
	var girth:float=[.093,.082,.093,.071,.069,.086,.063,.099,.106][family]
	var stations:=[
		[-.504,mouth+.002,-mouth+.001,.003],
		[-.499,mouth+.036+jaw,-mouth+.033+jaw,.153+jaw*3.2],
		[-.478,mouth+.071+jaw,-mouth+.095+jaw*1.31,.309+jaw*3.1],
		[-.44,.145+.739*mouth,.168-.62*mouth+jaw,.459+jaw*3.4],
		[-.395,.247*brow+.45*mouth,.24-.31*mouth+jaw,.626+jaw*2.35],
		[-.33,.344*brow,.316,.817+jaw*1.4],
		[-.254,.443*brow,.387,.941],
		[-.16,.522+(.02 if family==8 else -.011),.447,1.],
		[-.079,.548,.45,.967],
		[.014,.511,.415,.832],
		[.107,.401,.317,.639],
		[.19,.277,.206,.434],
		[.252,.197,.144,.288],
		[.296,.171,.129,.178],
		[.324,.096,.077,.089],
		[.334,.013,.011,.009]]
	for curve in [_up,_down,_width]:
		curve.set_min_value(-.15)
		curve.bake_resolution=512
	for i in stations.size():
		var p=stations[i]
		var a=stations[maxi(0,i-1)]
		var b=stations[mini(stations.size()-1,i+1)]
		for j in range(1,4):
			var val:=girth if j==3 else depth
			var tangent:float=val*(b[j]-a[j])/(b[0]-a[0])
			if (b[j]-p[j])*(p[j]-a[j])<=0.:tangent=0.
			var curve:Curve=[_up,_down,_width][j-1]
			curve.add_point(Vector2(p[0]+.51,p[j]*val),tangent,tangent)

func _section(x:float)->Vector3:
	var hi:=_up.sample_baked(x+.51)
	var lo:=_down.sample_baked(x+.51)
	return Vector3(.5*(hi-lo),.5*(hi+lo),_width.sample_baked(x+.51))

func _flank(x:float,v:float,side:float,lift:=0.)->Vector3:
	var a:=_section(x)
	return Vector3(x,a.x+v*a.y,side*(sqrt(maxf(0.,1.-v*v))*a.z+lift))

func _add(p:Vector3,k:int,uv:Vector2,h:=0.)->void:
	_p.append(p)
	_uv.append(uv)
	_id.append(Vector2(k,h))

func _grid(rows:int,cols:int,invert:=false,loop:=false)->void:
	# Clockwise triangles and central-difference normals. Handle the wrapped
	# row of the body and the eyes separately to avoid a seam along the sides.
	var w:=cols+1
	var base:=_p.size()-(rows+1)*w
	for i in rows+1:
		for j in w:
			var q:=base+i*w+j
			var a:=_p[q+w if i<rows else q]-_p[q-w if i>0 else q]
			var l:=q-1 if j>0 else (q+cols-1 if loop else q)
			var r:=q+1 if j<cols else (q-cols+1 if loop else q)
			var normal:=a.cross(_p[r]-_p[l]).normalized()
			_n.append(-normal if invert else normal)
			if i==0 or j==0:continue
			if invert:
				_tri.append_array(PackedInt32Array([q-w-1,q-1,q,q-w-1,q,q-w]))
			else:
				_tri.append_array(PackedInt32Array([q-w-1,q-w,q,q-w-1,q,q-1]))

func _head(side:float)->void:
	# Operculum, graduated outward from the cheek, turned in sharply
	# to a narrow dark gill slit at its trailing edge.
	for i in 11:
		var u:=i*.1
		for j in 19:
			var v:=j/18.
			var h:=lerpf(-.863,.712,v)
			var x:=-.366+.036*v+.023*sin(v*PI)-.009*sin(v*TAU)+u*(.033+.052*sin(v*PI))
			var lift:=.0017+.011*pow(u,1.65)*sin(v*PI)*(1.-.91*smoothstep(.83,1.,u))
			_add(_flank(x,h,side,lift),COVER,Vector2(u,v),h)
	_grid(10,18,side<0.)
	# Upper and lower jaw meet in a curved crease. The bars on a carp
	# originate at the mouth corners.
	for i in 17:
		var u:=i/16.
		var x:=lerpf(-.502,-.418 if family in [4,5,8] else -.444,u)
		for j in 9:
			var v:=j/8.
			var h:=-.29*pow(u,.76)+(.47-.24*u)*(2.*v-1.)*(1.-u*.86)
			var p:=_flank(x,h,side,.0011+.0047*(1.-u)*sin(v*PI))
			p.x-=.008*(1.-u)*(.43+.51*sin(v*PI)+.15*cos(v*4.*PI))
			_add(p,LIP,Vector2(u,v),h)
	_grid(16,8,side<0.)
	for nose in [false,true]:
		var x0:=-.457 if nose else (-.388 if family==8 else -.4)
		var a:=_section(x0)
		var y0:=a.x+a.y*(.32 if nose else .253)
		var size:=.0047 if nose else (.0141 if family==5 else .0235)
		for i in 7:
			var u:=maxf(.004,i/6.)
			for j in 29:
				var w:=TAU*j/28.
				var off:=u*Vector2(cos(w),sin(w))
				var x:=x0+off.x*size
				var b:=_section(x)
				var h:=(y0+off.y*size*(.65 if nose else .943)-b.x)/b.y
				var p:=_flank(x,h,side,.0018+size*.456*(1.-u*u))
				_add(p,NOSTRIL if nose else EYE,off,h)
		_grid(6,28,side<0.,true)
	if family not in [2,5,7]:return
	for k in (2 if family==5 else 1):
		var p:=_flank(-.474-.011*k,-.23,side)
		for i in 13:
			var t:=i/12.
			var len:=1.6+.49*k if family==5 else .77
			var q:=p+len*Vector3(-.016*sin(PI*t)+.043*t-.025*k*t,-.093*t,.063*side*sqrt(t))
			for j in 7:
				var phi:=j*TAU/6.
				var v:=q+Vector3(cos(phi),0.,sin(phi))*(.0031-.0026*t)
				_add(v,BARBEL,Vector2(t,phi))
		_grid(12,6,false,true)

func _tail()->void:
	var fork:float=[.075,.101,.071,.098,.093,-.014,.102,.081,-.019][family]
	var span:float=[.149,.122,.145,.139,.117,.098,.118,.14,.129][family]
	for i in 11:
		var u:=i/10.
		for j in 41:
			var v:=j/40.
			var k:=v*2.-1.
			var tip:=.488-fork*(1.-pow(absf(k),1.321))-.0013*cos(18.*TAU*v)
			if fork<0.:tip-=.066*pow(absf(k),3.4)
			else:tip-=.014*pow(absf(k),16.)
			var x:=lerpf(.281+.029*(1.-k*k),tip,u)
			var y:=k*lerpf(.142*depth,span,pow(u,1.095))+.005+.011*u*k*k
			var z:=u*(.005*sin(6.*v)+.0017*cos(v*TAU*18.))
			_add(Vector3(x,y,z),CAUDAL,Vector2(u,v),k)
	_grid(10,40)

func _median(bottom:bool)->void:
	var back:=family in [0,2,7,8]
	var spines:=family==8 and not bottom
	var x0:=.121 if bottom else (-.143 if back else -.049)
	var x1:=.219 if bottom else (.172 if back else .077)
	if family==6:
		x0=.049 if bottom else .004
		x1=.227 if bottom else .086
	if family==5:
		x0=.026 if bottom else -.22
		x1=.309 if bottom else -.138
	var rays:=11 if bottom or not back else 18
	for i in 8:
		var u:=i/7.
		for j in 3*rays+1:
			var v:=float(j)/(3*rays)
			var x:=lerpf(x0,x1,v)
			var sec:=_section(x)
			var s:=-1. if bottom else 1.
			var base:=sec.x+s*(sec.y-.007)
			var tooth:=cos(rays*TAU*v)
			var height:=(.112-.084*v)-(.012 if back else .002)*sin(PI*v)
			if family in [4,5,6]:height*=.782
			if bottom:height*=.706
			var ray:=u*(1.+(.29 if spines else .033)*tooth)
			ray*=.51+.49*pow(maxf(.0,sin(v*PI)),.276)
			var lean:=.038+.028*pow(v,.32)+.015*sin(PI*v)
			_add(Vector3(x+lean*ray,base+s*ray*height,u*(.006*sin(6.*v)+.0013*tooth)),ANAL if bottom else DORSAL,Vector2(u,v))
	_grid(7,3*rays,not bottom)

func _paired(side:float)->void:
	for vent in [true,false]:
		for i in 10:
			var u:=i/9.
			for j in 34:
				var v:=j/33.
				var h:=-.883 if vent else -.286+.234*v
				var root:=_flank(-.066+.036*v if vent else -.239+.018*v,h,side,.001)
				var length:=.119+.084*v
				var reach:=.44+.56*pow(maxf(.0,sin(v*PI)),.306)+.012*cos(v*11.*TAU)
				var end:=root+Vector3(length,(-.104+.075*v)*(1. if depth>.25 else .739),side*(.026+.023*v))*reach
				if vent:end=root+Vector3(length*.63,-.093+.018*v,side*.046)*reach
				var p:=root.lerp(end,u)
				p.z+=side*(.011*sin(u*PI)+.0014*cos(11.*v*TAU)*u)
				_add(p,PELVIC if vent else PECTORAL,Vector2(u,v),h)
		_grid(9,33,side<0.)
