extends Node3D
const Craft=preload("res://scripts/craft.gd")
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const START:=Vector3(461.,42.,1170.)
const TOP:=Vector3(288.,265.3,1664.)
const INK:=Color("39423d")
const TEA:=Color("533c32")
const GOLD:=Color("d7ac68")
const STONE:=Color("c0b49e")
const TRIM:=Color("ffe2a1")
const TERRA:=Color("a0927d")
var w
var q:=Craft.new(self)
var points:=PackedVector3Array()
var nodes:Array=[]
var woods:=FastNoiseLite.new()
var ridges:=FastNoiseLite.new()
var rng:=RandomNumberGenerator.new()
var land_meshes:Array[MeshInstance3D]=[]
var seedbed:=PackedVector3Array()
var slopes:=PackedVector3Array()
var skyway:Array=[]
var curve:Curve3D
var teleport:=Vector3.INF
var hilltime:=0.
var places:=preload("res://scripts/hill_places.gd").new()
var stones:ShaderMaterial
func build(world):
	w=world
	woods.seed=48397
	woods.frequency=.0173
	woods.fractal_octaves=4
	ridges.seed=3802
	ridges.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ridges.frequency=.0016
	ridges.fractal_octaves=4
	rng.seed=572431
	q.patch_width=164.
	# Southern ridgeline and layered mountains behind the city.
	for rect:Array in [[-2290.,-105.,1170.,2230.,48,30],[-105.,815.,1170.,1930.,240,190],[815.,1920.,1170.,2230.,46,30],[-105.,815.,1930.,2230.,36,14]]:
		_tile(rect,true)
	for rect:Array in [[-4710.,4650.,2230.,4890.,291,90],[-5190.,4270.,-4540.,-1390.,313,128],[-4500.,-2280.,-1390.,2230.,120,162],[1930.,4700.,-1390.,2230.,120,162]]:
		_tile(rect,false)
	_path()
	places.prepare(self)
	stones=preload("res://scripts/hill_trail.gd").new().build(self)
	_belvedere()
	_woods()
	_seeds()
	_rest()
	places.hillside(self)
	var meadow:=preload("res://scripts/hill_meadow.gd").new()
	meadow.plant(self)
	q.finish()
	meadow.apply()
	nodes.insert(0,{"name":"南山 · 黄葛古道","pos":START+U*.16-Z*3.,"look":START-X*.683+U*2.589+Z*4.12,"desc":"从古道石碑前开始，按回车循林中石径登山。途中可随时停下，或用方向键自己走。"})
	nodes.append({"name":"南山 · 一棵树观景台","pos":TOP+Vector3(-6.761,.122,-15.584),"look":Vector3(108.,46.,102.),"desc":"在老黄葛树下看渝中半岛。靠近观景楼入口可上到屋顶，按 T 切换到蓝调时刻。"})
	print("[Nanshan] ",points.size()," steps  length ",snappedf(curve.get_baked_length(),.1)," m  ",seedbed.size()," ground plants")
func stops()->Array:return nodes
func update_time(_hour:float,dark:float):
	var wet:=1. if w.light.weather==2 else .11
	q.time(dark,wet)
	stones.set_shader_parameter("wet",wet)
	stones.set_shader_parameter("night",dark)
	places.night(dark)

func line(z:float)->float:
	var a:=clampf((z-1170.)/494.,0.,1.)
	var zig:=sin(a*TAU*2.53+.16)*67.+sin(a*TAU*4.89)*13.
	return lerpf(START.x,TOP.x,smoothstep(.0,.94,a))+zig*smoothstep(0.,.086,a)*(1.-smoothstep(.79,.961,a))
func rise(z:float)->float:
	var t:=clampf((z-1170.)/494.,0.,1.)
	var ease:=.121
	var y:=t-.5*ease
	if t<ease:y=t*t/(2.*ease)
	elif t>1.-ease:y=1.-ease-pow(1.-t,2.)/(2.*ease)
	var base:=42.+(TOP.y-42.)*y/(1.-ease)
	return base-.4*smoothstep(.81,.94,t)
func height(x:float,z:float)->float:
	var v:=ridges.get_noise_2d(x,z)
	var h:=woods.get_noise_2d(x,z)
	if z>=1170. and z<=2230. and x>=-2290. and x<=1920.:
		var start:=smoothstep(1170.,1248.,z)
		var d:=absf(x-line(z))
		var warp:=smoothstep(6.,162.,d)
		var u:=Vector2(x-TOP.x,z-TOP.z).length()
		var base:=rise(z)
		var a:float=base+(v*72.+h*13.+24.*sin(.009*x))*(start*warp)+maxf(z-1763.,0.)*.12
		if z<1674.:a-=start*warp*maxf(0.,1.-absf(x-292.)/298.)*24.
		a=lerpf(base,a,smoothstep(18.,45.,u))
		# Cut the uphill shoulder back from the paving. At tight bends the
		# terrain would otherwise cover the inner halves of individual steps.
		var sink:=smoothstep(1171.,1197.,z)*(1.-smoothstep(1624.,1641.,z))
		a-=1.162*sink*(1.-smoothstep(5.,13.,d))
		if z<1189.:a-=.54*(1.-smoothstep(5.1,11.,Vector2(x-455.76,z-1175.56).length()))*smoothstep(1170.,1174.,z)
		return maxf(a,39.)
	var range_z:=minf(1.,maxf(-z-1390.,z-2230.)/430.)
	var start:=clampf(maxf(range_z,maxf(x-1930.,-2280.-x)/380.),0.,1.)
	return maxf(1.,38.+start*(146.+v*196.+h*15.+absf(z)*.014+sin(.0033*x+.00264*z)*45.))
func _tile(rect:Array,solid:bool):
	var columns:int=rect[4]
	var rows:int=rect[5]
	var v:=PackedVector3Array()
	var idx:=PackedInt32Array()
	var colors:=PackedColorArray()
	for j in rows+1:
		var z:=lerpf(rect[2],rect[3],float(j)/rows)
		for i in columns+1:
			var x:=lerpf(rect[0],rect[1],float(i)/columns)
			var y:=height(x,z)
			v.append(Vector3(x,y,z))
			var light:=ridges.get_noise_2d(x*.97,z*.9)
			var col:=Color("7c9863").lerp(Color("dfcb85"),clampf(.45+light*.98,0.,1.)) if solid else Color("435f56").lerp(Color("869278"),light+.5)
			if solid and z<1815. and x>96. and x<596.:
				var undergrowth:=woods.get_noise_2d(x*1.268,z*2.134)
				var m:=smoothstep(96.,214.,x)*(1.-smoothstep(516.,596.,x))*(1.-smoothstep(1746.,1815.,z))
				col=col.lerp(Color("62855b").lerp(Color("9bc17a"),clampf(.39+undergrowth*.976,.0,1.)),m*.733)
			colors.append(col)
			if i==columns or j==rows:continue
			var m:=j*(columns+1)+i
			var p:=m+columns+1
			idx.append_array(PackedInt32Array([m,m+1,p,p,m+1,p+1]))
	var g:=q.surface(v,idx,q.mat("grass" if solid else "base"),colors,solid)
	if not solid:g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	land_meshes.append(g)
func _path():
	curve=Curve3D.new()
	curve.bake_interval=.61
	points.append(START)
	curve.add_point(START)
	for j in range(1,494):
		var z:=1170.+j
		var p:=Vector3(line(z),rise(z),z)
		if p.z>=TOP.z-44. and p.y<TOP.y:
			p.y=lerpf(p.y,TOP.y,smoothstep(TOP.z-44.,TOP.z-20.,z))
		if j==478:p.y=TOP.y
		if j>478:break
		points.append(p)
		curve.add_point(p)

func _plant(p:Vector3,h:float,kind:int)->void:
	# The two overlooks face the peninsula to the north. Keep a broad
	# slanting sightline, including the water, rather than clearing all foliage.
	var offset:=p-places.vista
	if offset.z<8. and offset.z> -145. and absf(offset.x)<maxf(13.8,-offset.z*1.328):
		var limit:=places.vista.y+offset.z*.254-2.01-p.y
		if limit<h:
			if limit<1.1:return
			h=limit
			if h<3.21:kind=8
	if _reserved(p.x,p.z):return
	w.tree(p,h,kind)

func _reserved(x:float,z:float)->bool:
	if z<1188. and absf(x-457.)<8.6:return true
	if absf(z-places.shelter.z)<7.282 and absf(x-places.shelter.x)<6.39:return true
	if absf(z-places.vista.z)<5.681 and absf(x-places.vista.x)<5.628:return true
	return false

func _woods():
	for i in 4800:
		var x:=rng.randf_range(-1910.,1650.)
		var z:=rng.randf_range(1175.,2160.)
		var u:=absf(x-line(z))
		if u<8. or Vector2(x-TOP.x,z-TOP.z).length()<33. or (z<1654. and z>1550. and absf(x-288.)<68.):continue
		var p:=Vector3(x,height(x,z)-1.95,z)
		var kind:=7 if i%4 else 0
		if x> -41. and x<690.:kind=3 if i%6==0 else 5
		_plant(p,rng.randf_range(10.,22.),kind)
	for j in range(8,464,2):
		var t:Vector3=points[j]
		for s:float in [-1.,1.]:
			var z:=t.z+rng.randf_range(-1.,1.)
			var x:=line(z)+s*rng.randf_range(6.75,25.)
			if _clear(x,z,5.1) and z<1600.:
				var y:=height(x,z)
				var p:=Vector3(x,y-.3,z)
				if rng.randf()<.71:_plant(p,rng.randf_range(6.,15.),[0,7,3,5,4,0,0,10][rng.randi()%8])
				else:_plant(p,rng.randf_range(1.,2.8),8)
			for i in 5:
				var bx:=t.x+s*rng.randf_range(2.65,13.)
				var bz:=t.z+rng.randf_range(-1.6,1.6)
				if _reserved(bx,bz) or not _clear(bx,bz,2.21):continue
				var bp:=Vector3(bx,height(bx,bz)-.13,bz)
				if i==1:
					var scale:=rng.randf_range(.35,1.24)
					q.add("rockcut",bp,Vector3(1.95,1.296,1.3)*scale,Color("a39881"),"rock",Basis(Vector3(1.,.2,.5).normalized(),.6),177.)
				elif i==4:_plant(bp,rng.randf_range(.49,1.33),8)
	for j in range(13,434,11):
		var t:=points[j]
		var side:=(points[j+1]-points[j-1]).cross(U).normalized()
		if side.z<.0:side=-side
		var ed:=t+side*4.797
		if _clear(ed.x,ed.z,3.667):
			ed.y=height(ed.x,ed.z)-.298
			_plant(ed,11.15+sin(j)*2.611,5)
	for k in 10400:
		var j:=rng.randi_range(3,456)
		var z:=1170.+j+rng.randf()
		var x:=line(z)+rng.randf_range(-9.,9.)
		if not _reserved(x,z) and _clear(x,z,1.99):
			seedbed.append(Vector3(x,height(x,z)-.055,z))
func _clear(x:float,z:float,range_m:float)->bool:
	for d in [-4.,-3.,-2.,-1.,0.,1.,2.,3.,4.]:
		if Vector2(line(z+d)-x,d).length()<range_m:return false
	return true

func _seeds():
	var blade:=SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 31:
		var a:=rng.randf()*TAU
		var axis:=Vector3(cos(a),0.,sin(a))
		var start:=axis*rng.randf_range(-.42,.44)
		var side:=axis.cross(U)*rng.randf_range(.018,.039)
		var h:=rng.randf_range(.12,.68)
		var mid:=start+U*h*.63+axis*.044
		var tip:=start+U*h+axis*rng.randf_range(.116,.368)
		var pts:=[start-side,start+side,mid-side*.59,mid+side*.59,tip]
		var green:=Color("64743b").lerp(Color("bbc96e"),rng.randf())
		for index in [0,1,2,1,3,2,2,3,4]:
			blade.set_color(green.darkened(.48*(1.-index/4.)).srgb_to_linear())
			blade.set_normal(Vector3.UP)
			blade.add_vertex(pts[index])
		if j==4 or j==16:
			for k in 6:
				var ang:=k*TAU/6.
				var petal:=Vector3(cos(ang),.33,sin(ang))*.046
				for pt in [tip,tip+petal+petal.cross(U)*.38,tip+petal-petal.cross(U)*.38]:
					blade.set_color(Color("fef3bd").srgb_to_linear() if j==4 else Color("deb0fc").srgb_to_linear())
					blade.set_normal(U)
					blade.add_vertex(pt)
	var mesh:=blade.commit()
	var grass:=StandardMaterial3D.new()
	grass.vertex_color_use_as_albedo=true
	grass.cull_mode=BaseMaterial3D.CULL_DISABLED
	var cells:={}
	for p in seedbed:
		var id:=floori(p.z/39.)
		if id not in cells:cells[id]=[]
		cells[id].append(p)
	for id in cells:
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=mesh
		m.instance_count=cells[id].size()
		for j in m.instance_count:
			var basis:=Basis(U,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.67,1.3))
			m.set_instance_transform(j,Transform3D(basis,cells[id][j]))
		var z:=MultiMeshInstance3D.new()
		z.multimesh=m
		z.material_override=grass
		z.visibility_range_end=88.
		z.visibility_range_end_margin=11.
		z.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(z)

func _belvedere():
	# A level, crescent-shaped promenade built into the hillside.
	var elm:=TOP-X*4.-Z*1.4
	var count:=58
	q.tube(TOP-U*3.72,TOP,17.69,Color("c7beb0"),"slate")
	var cap:=CollisionShape3D.new()
	cap.shape=CylinderShape3D.new()
	cap.shape.radius=17.58
	cap.shape.height=2.
	cap.position=TOP-U
	q.body.add_child(cap)
	for i in count+1:
		var phi:=i*TAU/count
		var v:=Vector3(sin(phi),0.,-cos(phi))
		var p:=TOP+v*17.44
		var to:=TOP+Vector3(sin(phi+TAU/count),0.,-cos(phi+TAU/count))*17.44
		if i<count:
			var rot:=Basis.looking_at(to-p,U)
			q.add("box",(p+to)*.5-v*.672-U*.74,Vector3(1.87,1.45,2.05),STONE,"stone",rot)
			for rad in [16.,11.]:
				q.beam(TOP+(p-TOP)*rad/17.44,TOP+(to-TOP)*rad/17.44,.13,.028,STONE,"wall")
			if i in [0,1,56,57]:continue
			places._fence(p,to)
			if i%2==0:
				q.box(p+U*.477,Vector3(.157,1.008,.157),Color("807c72"),"stone",false,-phi,152.)
				q.box(p+U*1.025,Vector3(.209,.094,.209),STONE,"stone",false,-phi,152.)
			q.tube(p+U*.141,to+U*.141,.018,TRIM,"strip",163.)
	q.tube(elm,elm+U*.27,3.35,INK,"wall",179.)
	q.tube(elm+U*.26,elm+U*.37,2.77,Color("67593b"),"grass",179.)
	for j in 48:
		var a:=j*TAU/48.
		var b:=(j+1)*TAU/48.
		var p:=elm+Vector3(cos(a),0.,sin(a))*3.21
		var e:=elm+Vector3(cos(b),0.,sin(b))*3.21
		q.beam(p+U*.48,e+U*.48,.61,.129,Color("c78c55"),"wood",true,179.)
		q.tube(p+U*.392,e+U*.392,.056,GOLD,"strip",163.)
		q.tube(p+U*.16,e+U*.16,.163,STONE,"stone",152.)
	w.tree(elm,16.72,5)
	w.tree(elm+Vector3(.32,.09,-.12),14.8,0)
	q.collider(elm+U*1.8,Vector3(2.19,3.6,2.27))
	for j in 8:
		var a:=j*TAU/8
		var v:=Vector3(cos(a),0.,sin(a))
		q.tube(elm+U*1.53,elm+v*.88+U*.54,.34,TEA,"bark",164.)
		q.tube(elm+v*.88+U*.54,elm+v*2.43+U*.33,.19,TEA,"bark",164.)
	var tower:=TOP+Vector3(6.,0.,7.5)
	skyway=places.tower(tower)
	places.summit(TOP)
	nodes.append({"name":"南山 · 空中观景楼","pos":tower+Vector3(.178,places.TOP_HEIGHT+.123,-6.207),"look":Vector3(104.,84.,95.),"desc":"从圆形天台俯瞰两江灯火。转身走到门前可下楼。"})
func _rest():
	var next:Vector3=(points[151]-points[149]).cross(U).normalized()
	nodes.append({"name":"南山 · 林间石阶","pos":points[141]+U*.215,"look":points[151]+next*2.36+U*1.559,"desc":"前方是风雨亭，石板路沿山势拐弯。按回车继续上山，沿途有歇脚的茶桌。"})
	nodes.append({"name":"南山 · 回望两江","pos":places.vista,"look":Vector3(166.,82.,157.),"desc":"在半山挑台回望渝中。身后是石阶，按回车可继续向上走。"})
func hint(p:Vector3)->String:
	if p.distance_to(skyway[0])<2.56:return "登上空中观景楼"
	if p.distance_to(skyway[1])<2.84:return "回到黄葛树下"
	for tea in places.tables:
		if p.distance_to(tea)<2.221:return "在古道茶桌旁歇脚"
	return ""
func interact(p:Vector3)->String:
	if hint(p).is_empty():return ""
	for tea in places.tables:
		if p.distance_to(tea)<2.221:return "倒一碗茶，听听树叶响。从前往贵州去的商贩和挑夫，也会在黄葛古道沿途的茶馆歇脚。"
	teleport=skyway[1] if p.y<TOP.y+8. else skyway[0]
	return "南山一棵树  ·  观景台"
