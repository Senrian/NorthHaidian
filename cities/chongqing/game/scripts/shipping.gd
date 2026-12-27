extends Node3D
## Inland pushboats and short container carriers on two western loops.
## Piers on each reach were surveyed in the game, not on a nautical chart.
const Craft=preload("res://scripts/craft.gd")
const V:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const RUST:=Color("934637")
const STEEL:=Color("314549")
const HIGH:=Color("b74321")
const GOLD:=Color("ffd089")
const BONE:=Color("dddcd0")
const GLASS:=Color("17343d")
const SAFETY:=Color("efb849")
const CRATES:=[0x334651,0x86503e,0x2b574e,0xa44b3b,0x244659,0x986947,0x4b6d73]
const ROUTES:=[[-1916.,-366.,-274.,-135.,4.889],[-1896.,-265.,696.,851.,5.758]]
const STREAM=preload("res://shaders/backwash.gdshader")
const TONNAGE:=[[0,.889,.607],[0,.277,.722],[1,.155,1.044],[1,.538,.931],[1,.821,.588]]
var world
var launches:=[]
var batches:=[]
var suds:=[]
var t:=0.
var random:=RandomNumberGenerator.new()
var gust:=0.
var eye:Vector3
func build(host):
	world=host
	random.seed=12208523
	for i in TONNAGE.size():
		var node:=Node3D.new()
		node.name="Freighter"+str(i)
		add_child(node)
		var q:=Craft.new(node,true)
		var ship:float=TONNAGE[i][2]
		var cargo:=ship>.65
		hull(q,i)
		_cab(q,i)
		if cargo:_holds(q,i)
		else:_tender(q)
		_wake(node,i)
		q.finish()
		for mesh in node.get_children():
			if mesh is GeometryInstance3D:
				mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mesh.visibility_range_end=870. if mesh.visibility_range_end>0. else 2370.
		launches.append(node)
		batches.append(q)
	_pose()
func hull(q:RefCounted,i:int):
	var lines:=[[-33.,.08,4.17],[-32.,2.72,4.01],[-29.,4.65,3.8],[-25.,5.81,3.28],[-20.,6.13,2.76],[-9.,6.25,2.72],[22.,6.17,2.73],[28.,5.918,2.86],[30.88,5.0,2.91],[31.37,3.78,2.94]]
	var color:Color=[Color("405a64"),Color("31525d"),Color("315250"),Color("385977"),Color("44494b")][i]
	var coords:=PackedVector3Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	var uv:=PackedVector2Array()
	for j in lines.size():
		var k:Array=lines[j]
		var z:float=k[0]
		var rad:float=k[1]
		var h:float=k[2]
		for strip in [[-.68,-1.1,RUST],[-.935,.27,RUST],[-.954,.46,color],[-1.,h-.15,color],[-1.,h,BONE],[-.93,h,STEEL],[-.88,2.68,STEEL],[.88,2.68,STEEL],[.93,h,STEEL],[1.,h,BONE],[1.,h-.15,color],[.954,.46,color],[.935,.27,RUST],[.68,-1.1,RUST]]:
			var p:=coords.size()
			coords.append(Vector3(rad*strip[0],strip[1],z))
			colors.append(strip[2])
			if j>0 and p%14:
				indices.append_array(PackedInt32Array([p-15,p-14,p,p-15,p,p-1]))
		for s:float in [-1.,1.]:
			if j>1 and j<9:
				var a:=Vector3(s*(rad-.19),h,z)
				var last:=lines[j-1] as Array
				var b:=Vector3(s*(last[1]-.19),last[2],last[0])
				q.tube(a+V,b+V,.079,BONE,"base",430.)
				for k2 in range(ceili(a.distance_to(b)/3.1)):
					var m:=a.lerp(b,k2/float(ceili(a.distance_to(b)/3.1)))
					q.tube(m,m+V,.043,BONE,"base",430.)
				q.beam(a-V*.19+X*.21*s,b-V*.19+X*.21*s,.18,.26,STEEL,"base")
	var material=q.mat("paint").duplicate()
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	q.surface(coords,indices,material,colors,false,uv)
	q.box(Vector3(0,1.1,31.16),Vector3(7.92,3.42,.24),STEEL)
	q.box(Vector3(0,2.87,-25.),Vector3(8.74,.45,6.2),STEEL)
	for side:float in [-1.,1.]:
		q.tube(Vector3(3.*side,2.8,-24.),Vector3(3.*side,3.69,-24.),.265,STEEL,"base")
		var pin:=Vector3(3.51*side,3.39,-26.3)
		q.ball(pin,Vector3(.416,.244,.593),HIGH if side<0. else Color("42ca88"),"lamp",530.)
	q.tube(Vector3(0,3.,-30.51),Vector3(0,7.63,-30.51),.09,BONE,"base")
	q.box(Vector3(0,7.614,-30.51),Vector3(.36,.29,.36),GOLD,"strip")
func _cab(q:RefCounted,i:int):
	var z0:=21.83
	for j in 3:
		var base:=Vector3(0,2.985+j*2.67,z0+j*.87)
		var width:=8.49 if j!=2 else 7.91
		var depth:=10.38-j*2.6
		q.box(base+V*1.29,Vector3(width,2.56,depth),BONE)
		q.box(base+V*2.632,Vector3(width+1.5,.21,depth+1.34),Color("f3e8cc") if j!=2 else HIGH)
		for side:float in [-1.,1.]:
			var glass:=base+V*1.618+Z*(side*depth*.5)
			if j==2:q.box(glass,Vector3(width*.983,1.15,.134),GLASS)
			for j2 in 6:
				q.box(glass+X*(j2-2.5)*1.24,Vector3(.97,1.,.199),GOLD if (j+j2+i)%5==0 else GLASS,"window")
			for j2 in range(6-j*2):
				q.box(base+Vector3(side*width*.5,1.62,(j2-(5-j*2)*.5)*1.54),Vector3(.17,.97,1.122),GOLD if (j2+i)%6==1 else GLASS,"window")
			q.box(base+Vector3(4.577*side,.5,.0),Vector3(.097,.13,depth+1.),BONE,"base",false,.0,435.)
		if j==1:
			for a in [-1.,1.]:
				var plume:=Vector3(a*3.17,6.,28.83)
				q.box(plume,Vector3(1.56,5.47,2.1),HIGH)
				q.box(plume+V*2.37,Vector3(1.6,.988,2.22),STEEL)
	var mast:=Vector3(0.,11.352,z0+2.52)
	q.tube(mast-V,mast+V*4.51,.171,BONE,"base")
	q.tube(mast-X*2.78+V*1.93,mast+X*2.78+V*1.93,.099,BONE,"base")
	q.box(mast+V*3.3,Vector3(3.12,.27,.31),BONE)
	q.box(mast+V*4.51,Vector3(.337,.41,.337),GOLD,"lamp")
	q.box(mast+X*.97+V*4.2,Vector3(2.06,1.08,.066),HIGH)
	for side:float in [-1.,1.]:
		q.box(Vector3(side*3.98,2.21,29.78),Vector3(2.12,.33,.273),Color("eed394"))
func _holds(q:RefCounted,i:int):
	for j in 6:
		var num:=2 if i!=3 and j not in [1,4] else 1
		for layer in num:
			for k in 4:
				if layer and random.randf()<.156:continue
				var p:=Vector3((k-1.5)*2.55,4.03+layer*2.531,-17.79+6.03*j)
				var c:=Color.hex((CRATES[random.randi_range(0,6)]<<8)|255)
				q.box(p,Vector3(2.49,2.488,5.94),c)
				q.box(p+V*1.245,Vector3(2.49,.065,5.91),c.lightened(.188),"base",false,.0,460.)
				if k==0 or k==3:
					var side:=1. if k==3 else -1.
					var edge:=p+X*1.24*side
					for a in range(-8,9):q.box(edge+Z*a*.338,Vector3(.086,2.273,.113),c.darkened(.18),"base",false,.0,460.)
					q.box(edge+V*.72+X*.07*side+Z*1.41,Vector3(.09,.31,1.74),BONE,"base",false,.0,460.)
func _tender(q:RefCounted):
	for i in 3:
		var base:=Vector3(0,2.88,-13.55+i*9.5)
		q.box(base,Vector3(10.3,.682,9.24),Color("6b7c73"))
		q.box(base+V*.5,Vector3(9.93,.32,8.99),Color("455756"))
		for n in range(-4,5):q.box(base+V*.69+Z*n,Vector3(9.65,.14,.19),STEEL,"base",false,.0,357.)
	var winch:=Vector3(1.,3.08,11.)
	q.tube(winch,winch+V*5.,.63,SAFETY,"base")
	q.beam(winch+V*4.,winch-V*.1+Z*3.,.62,.8,SAFETY)
	q.beam(winch+V*4.,winch+V*6.45-Z*16.7,.59,.72,SAFETY)
	q.tube(winch+V*4.,winch+V*9.,.19,SAFETY,"base")
	q.tube(winch+V*9.,winch+V*6.45-Z*16.7,.088,STEEL,"base")
	q.tube(winch+V*6.45-Z*16.7,winch-Z*16.7,.093,STEEL,"base")

func _wake(node:Node3D,i:int):
	var glimmer:=MeshInstance3D.new()
	var surface:=PlaneMesh.new()
	surface.size=Vector2(73.,179.)
	glimmer.mesh=surface
	var mat:=ShaderMaterial.new()
	mat.shader=STREAM
	mat.set_shader_parameter("seed",.1837*i)
	glimmer.material_override=mat
	glimmer.position=Vector3(.0,.137,59.34)
	glimmer.layers=2
	node.add_child(glimmer)
	suds.append(mat)
func at(index:int,seconds:float)->Vector3:
	var descriptor:Array=TONNAGE[index]
	var spec:Array=ROUTES[descriptor[0]]
	var start:float=spec[0]
	var end:float=spec[1]
	var radius:float=(spec[3]-spec[2])*.5
	var run:=end-start
	var leg:=run+PI*radius
	var forward:float=fposmod(seconds*spec[4]+leg*2*descriptor[1],leg*2.)
	var heading:=1. if forward<leg else -1.
	var x:float=start if heading>0. else end
	var z:float=spec[2] if heading>0. else spec[3]
	var offset:=fposmod(forward,leg)
	if offset<run:return Vector3(x+heading*offset,0.,z)
	var phi:float=(offset-run)/radius
	return Vector3(x+heading*(run+radius*sin(phi)),0.,z+heading*radius*(1.-cos(phi)))
func _pose():
	for i in launches.size():
		var p:=at(i,t)
		var v:=at(i,t+.182)-p
		var ship:Node3D=launches[i]
		var y:=sin(t*1.368+2.8*i)*.039
		var k:float=TONNAGE[i][2]
		ship.transform=Transform3D(Basis.looking_at(v.normalized())*Basis(Vector3.BACK,sin(t*.676-i)*.0066),p+V*y).scaled_local(Vector3.ONE*k)
func update_time(_hour:float,dark:float):
	for q in batches:q.time(dark)
	for mat in suds:mat.set_shader_parameter("dim",dark)
func _process(dt:float):
	t+=dt
	gust-=dt
	if gust>0.:return
	eye=world.cam.global_position
	if eye.x>950.:gust=.29
	elif eye.x>150.:gust=.086
	_pose()
