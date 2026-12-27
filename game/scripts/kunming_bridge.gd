extends Node3D
## Measured between the two existing embankment gaps. Local +Z points east.
const Art=preload("res://scripts/imperial_stone.gd")
const A:=Vector2(-779,135)
const B:=Vector2(-686,168)
const U:=Vector3.UP
const R:=Vector3.RIGHT
const Z:=Vector3.BACK
const SIDES:=[-1.,1.]
const WIDTH:=5.12
const HALF:=WIDTH*.5
const HAND:=2.361
const POSTS:=68
const WEIGHTS:=[3.52,4.13,4.72,4.98,5.36,5.66,5.995,6.74,8.58]
var length:=A.distance_to(B)
var h
var m:Dictionary
var stone:Geo
var close:Geo
var surface:Geo
var cut:=PackedFloat32Array()
var body:=StaticBody3D.new()
var ox:Node3D
var _wet:=-1

func install(host=null)->void:
	name="SeventeenArches"
	h=host
	position=Vector3(A.x,0,A.y)
	rotation.y=atan2(B.x-A.x,B.y-A.y)
	m=Art.install()
	add_child(body)
	stone=Geo.new(m)
	close=Geo.new(m)
	surface=Geo.new(m)
	_vaults()
	stone.commit(self,"GraniteVaults").visibility_range_end=737.
	stone=Geo.new(m)
	_crown()
	_parapets()
	stone.commit(self,"LionBalustrades").visibility_range_end=617.
	surface.commit(self,"StoneCarriageway").visibility_range_end=257.
	close.commit(self,"Fillets",false).visibility_range_end=86.
	stone=null
	surface=null
	close=null
	_cast_ox()
	if h:
		var mark:=to_global(Vector3(HAND-.19,deck(.5)+1.04,length*.5))
		h.action("seventeen_view",mark,2.38,"倚栏望万寿山",_look)
		h.action("summer_ox",ox.to_global(Vector3(-.34,1.34,.83)),3.03,"读铜牛的来历",_read)
	_set_season()

func _set_season()->void:
	var result:=int(h.world.weather>=2) if h else 0
	if result==_wet:return
	_wet=result
	Art.set_rain(.87 if _wet else .0)

func _process(_dt:float)->void:
	if h and int(h.world.weather>=2)!=_wet:_set_season()

func deck(t:float)->float:
	var u:=clampf(t,.0,1.)
	return lerpf(.453,.34,u)+5.285*sin(PI*u)+.542*sin(PI*3.*u)

func _shape(c:Vector3,size:Vector3,slope:=.0)->void:
	var shape:=BoxShape3D.new()
	shape.size=size
	var col:=CollisionShape3D.new()
	col.shape=shape
	col.position=c
	col.rotation.x=slope
	body.add_child(col)

func _rect(g:Geo,key:String,a:Vector3,b:Vector3,w:float,y:float,lap:=.0)->void:
	var d:=b-a
	g.box(key,Vector3(w,y,d.length()+lap),(a+b)*.5,0.,-atan2(d.y,d.z))

func _vaults()->void:
	# Rise and span both increase toward the keystone. Each arch has a
	# continuous soffit; there is no hidden slab across the openings.
	var bank:=3.68
	var total:=.0
	for i in 17:total+=WEIGHTS[8-absi(i-8)]
	var z:=bank
	cut.append(z)
	for i in 17:
		z+=float(WEIGHTS[8-absi(i-8)])*(length-2.*bank)/total
		cut.append(z)
	for i in 17:
		var z0:=cut[i]
		var z1:=cut[i+1]
		var mid:=(z0+z1)*.5
		var rx:=(z1-z0)*.5-.539
		var ry:=minf(deck(mid/length)-1.018,rx+.158)
		var origin:=Vector3(0,.108,mid)
		var rim:=.225+rx*.037
		var steps:=19+roundi(rx*4.)*2
		for j in steps:
			var t0:=PI*j/steps
			var t1:=PI*(j+1)/steps
			var a:=origin+Vector3(0,ry*sin(t0),-rx*cos(t0))
			var b:=origin+Vector3(0,ry*sin(t1),-rx*cos(t1))
			var c:=origin+Vector3(0,(ry+rim)*sin(t0),-(rx+rim)*cos(t0))
			var d:=origin+Vector3(0,(ry+rim)*sin(t1),-(rx+rim)*cos(t1))
			stone.quad("slate",a-HALF*R,b-HALF*R,b+HALF*R,a+HALF*R)
			for side:float in SIDES:
				var strip:=R*side*(HALF+.044)
				var top:=R*side*(HALF-.024)
				var joint:=R*side*(HALF+.046)
				var left:=Vector3(0,deck(c.z/length)-.209,c.z)
				var right:=Vector3(0,deck(d.z/length)-.209,d.z)
				stone.quad("joints",top+c,top+d,top+right,top+left)
				var key:String=["stone","limestone","stone","ivory","limestone"][(i+j*3)%5]
				stone.quad(key,strip+a,strip+b,strip+d,strip+c)
				stone.quad("lip",strip+c,strip+d,top+d,top+c)
				stone.quad("slate",strip+a,strip+b,top+b,top+a)
				close.quad("shadow",joint+a,joint+c,joint+c.lerp(d,.028),joint+a.lerp(b,.028))
				if j==steps/2:
					stone.quad("ivory",a+strip+R*.034*side,b+strip+R*.034*side,d+strip+U*.067+R*.034*side,c+strip+U*.067+R*.034*side)
		for side:float in SIDES:
			var rz:=mid+side*(rx+.2695)
			var roof:=deck(rz/length)-.158
			stone.box("joints",Vector3(WIDTH-.048,roof+.172,.539),Vector3(0,(roof-.172)*.5,rz))
			stone.box("limestone",Vector3(WIDTH+.086,.437,rim),Vector3(0,.046,mid+side*(rx+rim*.5)))
	for z0:float in cut:
		for side:float in SIDES:
			var p:=Vector3((HALF-.044)*side,.03,z0)
			# Dressed triangular cutwaters. Water stains come from distance above the lake.
			var edge:=R*side*.59
			for j in 2:
				var a:=p+U*.219*j
				var b:=a+edge
				var c:=a+Z*(.502-j*.041)
				var d:=a-Z*(.502-j*.041)
				var up:=U*.211
				stone.quad("slate",d,b,b+up,d+up)
				stone.quad("lip",c,b,b+up,c+up)
				stone.tri("stone",b+up,c+up,d+up)
	for i in 2:
		var z0:=bank*.5 if not i else length-bank*.5
		var plane:=1 if i==0 else -1
		for j in 5:
			var zc:=z0+plane*(j-2)*bank/5.
			var y:=deck(zc/length)-.127
			stone.box("joints",Vector3(WIDTH,y+.41,bank/5.+.01),Vector3(.0,(y-.41)*.5,zc))

func _crown()->void:
	# Foreground paving stones follow the collider grade precisely.
	for j in POSTS:
		var a:=float(j)/POSTS
		var b:=float(j+1)/POSTS
		var p:=Vector3(0,deck(a),a*length)
		var q:=Vector3(0,deck(b),b*length)
		var center:=(p+q)*.5
		var span:=p.distance_to(q)
		var angle:=-atan2(q.y-p.y,q.z-p.z)
		_rect(stone,"lip",p-U*.199,q-U*.199,WIDTH+.102,.236,.016)
		_rect(stone,"shadow",p-U*.068,q-U*.068,WIDTH,.094,.012)
		_shape(center-U*.115,Vector3(WIDTH,.23,span+.026),angle)
		for k in 7:
			var v:=(k-3)*.636
			var seams:=[.0,1.] if k%2==0 else [.0,.5,1.]
			for idx in seams.size()-1:
				var a0:float=seams[idx]
				var a1:float=seams[idx+1]
				var salt:=j+idx if k%2==0 else j+idx-1
				var key:String=["limestone","stone","stone","limestone","lip","limestone","stone"][posmod(17*salt+k*11,7)]
				var join0:=.009 if k%2==0 or idx==1 else -.006
				var join1:=.009 if k%2==0 or idx==0 else -.006
				var c:=p.lerp(q,(a0+a1)*.5)+R*v-U*.044+Z*((join0-join1)*.5)
				surface.box(key,Vector3(.624,.087,span*(a1-a0)-join0-join1),c,0,angle)
		for side:float in SIDES:
			var g:=R*side*HAND
			_rect(stone,"stone",p+g-U*.064,q+g-U*.064,.565,.215,.004)
			_rect(stone,"limestone",p+g-U*.166,q+g-U*.166,.629,.063,.012)
			_rect(stone,"slate",p+g-U*.219,q+g-U*.219,.608,.04,.014)
			_shape(center+g+U*.498,Vector3(.27,1.12,span+.032),angle)
	for end in [0,1]:
		var sign_dir:=1. if end==1 else -1.
		var p:=Vector3(0,deck(end),end*length)
		var q:=Vector3(0,.016 if end else .42,p.z+sign_dir*3.16)
		var d:=q-p
		_rect(stone,"stone",p-U*.109,q-U*.109,WIDTH+.7,.218,.034)
		_shape((p+q)*.5-U*.101,Vector3(WIDTH+.65,.206,d.length()+.062),-atan2(d.y*sign_dir,absf(d.z)))
		for j in 7:
			var c:=p.lerp(q,j/7.)+U*.009
			close.box("lip",Vector3(WIDTH+.7,.007,.026),c)
	# The old island is paved at .40, but its physics plane was at street level.
	var island:=StaticBody3D.new()
	var col:=CollisionShape3D.new()
	var shape:=ConvexPolygonShape3D.new()
	var pts:=PackedVector3Array()
	for i in 48:
		for level:float in [-.29,.415]:
			pts.append(Vector3(cos(TAU*i/48.)*16.38,level,sin(TAU*i/48.)*11.39))
	shape.points=pts
	col.shape=shape
	add_child(island)
	island.global_transform=Transform3D(Basis.IDENTITY,Vector3(-792,0,128))
	island.add_child(col)

func _parapets()->void:
	var lions:Array=[]
	for j in POSTS+1:
		var a:=float(j)/POSTS
		var p:=Vector3(0,deck(a),a*length)
		for side:float in SIDES:
			var c:=p+R*HAND*side
			var size:=.324 if j in [0,POSTS] else .247
			stone.box("limestone",Vector3(size,1.118,size),c+U*.559)
			for spec in [[.079,.362,.113],[.176,.291,.089],[.919,.279,.063],[1.013,.316,.07],[1.089,.36,.051]]:
				var w:float=spec[1]*size/.247
				stone.box("ivory",Vector3(w,spec[2],w),c+U*spec[0])
			var sc:=.285+.029*sin(j*1.91+side)
			if j==0 or j==POSTS:sc=.422
			var look:=-side*(PI*.5+.517*sin(.432*j+side*.8))
			var twist:=Basis(U,look).scaled(Vector3.ONE*sc)
			lions.append(Transform3D(twist,c+U*1.111))
			if j%3==1:
				var yaw:=Basis(U,look+1.41*side).scaled(Vector3.ONE*.111)
				lions.append(Transform3D(yaw,c-R*side*.092+Z*.112+U*1.118))
			if j>=POSTS:continue
			var t:=float(j+1)/POSTS
			var q:=Vector3(c.x,deck(t),length*t)
			var slope:=-atan2(q.y-c.y,q.z-c.z)
			var half:=(c+q)*.5
			_rect(stone,"limestone",c+U*.252,q+U*.252,.141,.427)
			_rect(stone,"ivory",c+U*.495,q+U*.495,.176,.089)
			_rect(stone,"limestone",c+U*.823,q+U*.823,.202,.132)
			_rect(stone,"stone",c+U*.919,q+U*.919,.136,.069)
			close.push_tr(half,.0,slope)
			for sy in [-1,1]:
				var depth:float=sy*.082
				for alt in [-1,1]:
					close.box("ivory",Vector3(.033,.025,1.101),Vector3(depth,.264+alt*.143,0.))
				for sign_dir in [-1,1]:
					close.box("ivory",Vector3(.033,.282,.022),Vector3(depth,.264,sign_dir*.54))
				close.box("stone",Vector3(.034,.161,.161),Vector3(depth,.257,0),0.,PI*.25)
			for dz:float in [-.341,.0,.341]:
				close.cyl("stone",.053,.053,.307,Vector3(0,.495,dz),8)
				for k in [-1,1]:close.cyl("limestone",.073,.079,.064,Vector3(0,.606+k*.084,dz),8)
			close.pop()
		# Independent lion groups prevent close detail being drawn 100 m down the bridge.
		if j%8==7 or j==POSTS:
			Art.set_batch(self,lions,0,.0,13.8)
			Art.set_batch(self,lions,1,13.8,39.)
			Art.set_batch(self,lions,2,39.,219.)
			lions=[]

func _cast_ox()->void:
	ox=Node3D.new()
	ox.name="GoldenOx"
	add_child(ox)
	ox.global_transform=Transform3D(Basis(U,-1.18),Vector3(-674.,.0,152.))
	var g:=Geo.new(m)
	for band in [["lip",3.697,.155,2.02,.078],["stone",3.518,.088,1.89,.175],["ivory",3.486,.091,1.87,.241],["stone",3.239,.39,1.62,.469],["lip",3.385,.083,1.72,.684],["ivory",3.518,.146,1.811,.793]]:
		g.box(band[0],Vector3(band[3],band[2],band[1]),U*band[4])
	for side:float in SIDES:
		for i in 7:
			var at:=Vector3(.819*side,.47,(i-3)*.427)
			g.cyl("limestone",.144,.144,.024,at,8,.0,.0,-side*PI*.5)
			g.cyl("lip",.086,.103,.04,at+R*.017*side,8,.0,.0,-side*PI*.5)
			for j in 6:
				var offset:=.074*(Z*sin(j*TAU/6.)+U*cos(j*TAU/6.))
				g.blob("ivory",at+R*.07*side+offset,Vector3(.024,.038,.034),7,4)
	g.commit(ox,"ReliefPedestal").visibility_range_end=159.
	Art.one(ox,Transform3D(Basis.IDENTITY,Vector3(.0,.861,.0)),true)
	var box:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(2.04,2.47,3.71)
	box.shape=shape
	var base:=StaticBody3D.new()
	box.position=U*1.121
	base.add_child(box)
	ox.add_child(base)

func _look()->void:
	var eye:=to_global(Vector3(HAND+.051,deck(.5)+1.534,length*.5))
	h.sit(eye,Vector3(-792,24,2))

func _read()->void:
	h.note("昆明湖畔的铜牛","乾隆二十年（1755），这头铜牛被安放在昆明湖东堤。它屈膝卧在石座上，背上有乾隆所作的八十字篆书《金牛铭》。\n\n民间有以铁牛镇水的习俗。沿东堤走到桥头，回望西岸，牛郎与织女的故事也被借进了这片山水。")
