extends Node3D
## The folded mountain chain is applied to the actual north height field by
## alpine_ridges_height.gd. This companion only adds the visible upper belt.
## Reference photographs and botany, no external textures:
## https://www.visitbeijing.com.cn/article/4IGuc5Emyq0
## https://s.visitbeijing.com.cn/attraction/117690
## https://www.visitbeijing.com.cn/article/47QlEPuin74
## https://www.visitbeijing.com.cn/article/49GWIE1GCPg
const Batch=preload("res://scripts/royal_gardens_batch.gd")
const Turf=preload("res://scripts/alpine_ridges_turf.gd")
const Crags=preload("res://scripts/alpine_ridges_crags.gd")
const Fog=preload("res://scripts/alpine_ridges_air.gd")
const U:=Vector3.UP
const MEADOW:=Vector2(-3220.,-9172.)
const CLOUD:=Vector2(-1120.,-10518.)
const TEA:=Vector2(-1232.4,-10300.4)
const LIFT:=Vector2(-3016.,-8912.)
const VIEW:=Rect2(-4332.,-11106.,3881.,2957.)
const ZONES:=[MEADOW,CLOUD,TEA,LIFT]
const STEPS:=[Rect2(-3003.,-8931.,13.,11.),Rect2(-1135.33,-10519.22,13.63,9.311),Rect2(-1236.46,-10303.63,8.28,6.5),
	Rect2(-2995.1,-8930.26,16.93,12.13),Rect2(-3010.81,-8927.7,15.1,22.67),
	Rect2(-3024.51,-8906.13,19.64,7.95),
	Rect2(-3024.7,-8920.4,17.21,16.8),Rect2(-3224.8,-9166.81,4.38,3.227),
	Rect2(-3217.4,-9173.56,3.1,3.16),Rect2(-1125.22,-10523.81,4.1,3.79)]
const GAPS:=[
	[Vector2(-1224.,-10300.),Vector2(-1233.4,-10300.4),2.24],
	[Vector2(-1233.8,-10302.),Vector2(-1227.,-10291.),1.68],
	[Vector2(-1120.,-10518.),Vector2(-1133.,-10510.),2.8],
	[Vector2(-1127.,-10513.),Vector2(-1124.,-10439.),13.84],
	[Vector2(-3220.,-9172.),Vector2(-3282.,-9210.),6.371],
	[Vector2(-3222.,-9166.),Vector2(-3193.,-9085.),7.94],
	[Vector2(-3027.,-8912.),Vector2(-2491.,-8912.),14.83]]
var h
var n
var terrain:PackedByteArray
var layers:=Batch.new()
var rng:=RandomNumberGenerator.new()
var variation:=FastNoiseLite.new()
var planted:Dictionary={}
var air: Fog
var outer:=preload("res://scripts/alpine_ridges_woods.gd").new()
var rock:ShaderMaterial
var counts:Dictionary={}
var tree_count:=0
var shrub_count:=0
var stones:=0
var meadow_count:=0
var flowers:=0
var update_in:=.0

func install(host)->void:
	set_process(false)
	h=host
	name="AlpineRidges"
	n=h.world.north
	if not n:return
	terrain=n.grid
	var start:=Time.get_ticks_msec()
	rng.seed=2017753
	variation.frequency=.066
	variation.fractal_octaves=3
	variation.seed=173509
	_materials()
	Turf.new().prepare(layers)
	var cliffs:=Crags.new()
	for i in 4:
		await get_tree().process_frame
		_windbreak(i)
		cliffs.build(self,i)
		_turf(i)
	await get_tree().process_frame
	_shoulder(n.valley,1082,n.valley.size()-34,7)
	_shoulder(n.alpine,121,n.alpine.size()-68,8)
	var edge:=preload("res://scripts/alpine_ridges_edges.gd").new()
	await edge.install(self)
	layers.emit(self)
	var distant:=outer.plant(self)
	air=Fog.new()
	add_child(air)
	air.prepare(h,layers.noise)
	counts={"pines_and_birches":tree_count,"shrub_islands":shrub_count,"rock_ledges":cliffs.count,
		"scree":stones,"tufts":meadow_count,"wildflowers":flowers,"mist":air.bands,
		"instances":layers.count,"batches":layers.draws,"far_trees":distant,"far_batches":outer.draws,
		"matched_batches":outer.adjusted,"station_margins":edge.pieces,"litter":edge.margin_count}
	print("[AlpineRidges] ",counts," build ",Time.get_ticks_msec()-start," ms")
	set_process(true)
	_process(.0)

func _materials()->void:
	var gardens=h.get_node_or_null("Heritage/RoyalGardens")
	if not gardens:gardens=h.get_node_or_null("RoyalGardens")
	if gardens:
		layers.specs=gardens.layers.specs.duplicate()
		layers.weather=gardens.layers.weather.duplicate()
		layers.grazing=gardens.layers.grazing.duplicate()
		layers.noise=gardens.layers.noise
	else:
		layers.prepare(h)
		layers.canopy(h.world.west.library)
	var old=h.get_node_or_null("BaiwangPaths")
	if old and old.strata:
		rock=old.strata
	else:
		rock=ShaderMaterial.new()
		rock.shader=preload("res://scripts/baiwang_paths_rock.gdshader")
		var mountain:=h.world.get_node_or_null("BaiwangForestPark") as MeshInstance3D
		if mountain and mountain.mesh:
			var mat:=mountain.mesh.surface_get_material(0) as ShaderMaterial
			for layer:String in ["rock","leafy_grass","slate"]:
				for suffix:String in ["Diffuse","nor_gl"]:
					var key:=layer+"_"+suffix
					rock.set_shader_parameter(key,mat.get_shader_parameter(key))
	layers.weather.append(rock)
	# Large proxy crowns end beyond the closer tree line, with a lower
	# density of stunted trees left on the edge of each alpine clearing.
	for key:String in ["pine0","pine1","juniper0","round0","maple0","poplar0","shrub0","shrub1"]:
		if not layers.specs.has(key):continue
		var form:Batch.Form=layers.specs[key]
		var hedge:=key.begins_with("shrub")
		layers.register("alpine"+key,form.mesh,null,52. if hedge else 86.,125. if hedge else 411.,
			true,form.proxy,33. if hedge else 76.)

func _process(delta:float)->void:
	update_in-=delta
	if update_in>0.:return
	var cam:=get_viewport().get_camera_3d()
	if not cam:return
	var eye:=cam.global_position
	outer.refresh()
	var near:=VIEW.has_point(Vector2(eye.x,eye.z))
	if visible!=near:visible=near
	if near:
		layers.refresh(eye,h.world.weather)
		air.refresh()
	update_in=.083 if near else .212

func rf(a:float,b:float)->float:return rng.randf_range(a,b)
func climate(q:Vector2)->float:return variation.get_noise_2dv(q)

func height(p:Vector2)->float:
	# The fine PlaneMesh has a four-metre cell with its diagonal running
	# from the north-east corner to the south-west corner. Use each triangle
	# instead of bilinear filtering to seat flower stems on the actual slope.
	var x:=(p.x+7680.)*.25
	var z:=(p.y+11324.)*.25
	var a:=floori(x)
	var b:=floori(z)
	var i:=(b*2049+a)*4
	var u:=x-a
	var v:=z-b
	var east:=float(terrain.decode_u16(i+4))
	var south:=float(terrain.decode_u16(i+8196))
	if u+v<=1.:return (terrain.decode_u16(i)*(1.-u-v)+east*u+south*v)/128.
	return (terrain.decode_u16(i+8200)*(u+v-1.)+east*(1.-v)+south*(1.-u))/128.

func land(q:Vector2)->Vector3:return Vector3(q.x,height(q),q.y)

func slope(q:Vector2)->Vector3:
	return Vector3(height(q-Vector2(.66,.0))-height(q+Vector2(.66,.0)),1.32,
		height(q-Vector2(.0,.66))-height(q+Vector2(.0,.66))).normalized()

func _lane(q:Vector2,margin:float,buildings:=true)->bool:
	if n.valley_distance(q)<margin:return true
	if buildings:
		for r:Rect2 in STEPS:
			if r.has_point(q):return true
	return false

func gap(q:Vector2,pad:float)->bool:
	if _lane(q,pad+2.28):return true
	for r:Rect2 in STEPS:
		if r.grow(pad).has_point(q):return true
	for cone in GAPS:
		if q.distance_to(Geometry2D.get_closest_point_to_segment(q,cone[0],cone[1]))<cone[2]+pad:return true
	return false

func _reserved(q:Vector2,radius:float)->bool:
	var id:=Vector2i((q/12.).floor())
	for i in range(-1,2):
		for j in range(-1,2):
			var key:=id+Vector2i(i,j)
			if not planted.has(key):continue
			for root:Vector3 in planted[key]:
				if q.distance_squared_to(Vector2(root.x,root.z))<pow(root.y+radius,2.):return true
	return false

func reserve(q:Vector2,radius:float)->void:
	var id:=Vector2i((q/12.).floor())
	var stem:Vector3=Vector3(q.x,radius,q.y)
	if not planted.has(id):planted[id]=[]
	planted[id].append(stem)

func _plant(q:Vector2,kind:String,size:float,focus:=false)->void:
	var hedge:=kind.begins_with("shrub")
	var key:="alpine"+kind
	if not layers.specs.has(key):return
	var radius:=clampf(size*(.416 if hedge else .194),.414,2.24)
	if not focus and gap(q,radius):return
	if _reserved(q,radius) or _lane(q,2.51 if hedge else 3.41):return
	var up:=slope(q)
	if up.y<.724:return
	var spec:Batch.Form=layers.specs[key]
	var scale_factor:=size/maxf(.1,spec.mesh.get_aabb().size.y)
	var pos:=land(q)-U*(.089 if hedge else .278)
	var tilt:=U.lerp(up,.184 if hedge else .043).normalized()
	layers.place(key,pos,scale_factor,rf(.928,1.127),rng.randf()*TAU,Color.WHITE,tilt)
	reserve(q,radius)
	if hedge:shrub_count+=1
	else:tree_count+=1

func _windbreak(zone:int)->void:
	var center:Vector2=ZONES[zone]
	var fixed:Array
	match zone:
		0:
			fixed=[[-23.,-1.8,"shrub0",.796],[-27.,-8.3,"shrub1",.951],
				[-14.,-26.,"shrub0",.83],[6.,-19.6,"shrub1",.726],[-22.,7.8,"shrub1",.941],
				[-84.,-7.6,"pine0",6.52],[-49.,-79.,"juniper0",6.98],[-93.,-16.,"pine1",5.18],
				[43.,-57.,"pine0",5.86],[-67.,54.,"juniper0",6.42],[61.,36.,"pine0",5.69]]
		1:
			fixed=[[-23.6,-6.5,"pine0",9.41],[8.2,-16.,"pine1",11.3],[-11.8,-19.4,"juniper0",8.24],
				[-35.,12.1,"pine0",10.37],[7.4,16.5,"pine1",7.16],[-16.72,5.8,"shrub0",.716],
				[4.68,6.9,"shrub1",.87],[16.7,-4.3,"maple0",8.71]]
		2:
			fixed=[[-1.68,5.84,"pine0",12.4],[-4.81,-6.78,"pine1",13.03],[-8.4,1.4,"juniper0",8.02],
				[-7.,10.5,"pine0",10.51],[-12.4,5.3,"pine1",14.26],[-6.,-12.4,"poplar0",11.13],
				[.71,-6.42,"shrub1",1.54],[.85,4.52,"shrub0",.787],[-4.16,5.29,"shrub1",1.25]]
		_:
			fixed=[[6.9,18.3,"pine0",10.3],[-12.5,-18.4,"pine1",12.41],[17.2,-20.6,"juniper0",8.41],
				[24.1,22.8,"pine1",8.42],[-19.8,12.4,"round0",7.36],[-26.9,1.64,"pine1",11.32]]
	for item in fixed:
		_plant(center+Vector2(item[0],item[1]),item[2],item[3],true)
	var amount:int=[382,195,149,166][zone]
	var extent:float=[132.,82.,58.,76.][zone]
	for j in amount:
		var q:=center+Vector2.from_angle(2.399963*j+rf(-.063,.063))*sqrt((j+1.)/amount)*extent
		var radius:=q.distance_to(center)
		var sun:=climate(q*.626)
		var spruce:=zone!=0 or radius>rf(56.,94.)
		if zone==2 and q.x>center.x+3.8:continue
		if zone==3 and absf(q.y+8912.)<11.92:continue
		if zone==0 and radius<22.:continue
		if sun<-.133:continue
		if spruce and rng.randf()<(.332 if zone==0 else .614):
			var kind:String=["pine0","juniper0","pine1","round0","pine1","poplar0","maple0"][rng.randi_range(0,6)]
			var size:=rf(4.6,8.94) if zone==0 else rf(6.38,13.24)
			_plant(q,kind,size)
		else:
			_plant(q,"shrub"+str(rng.randi_range(0,1)),rf(.618,1.343) if zone==0 else rf(.871,1.93))

func scree(q:Vector2,w:float,tilt:=.62)->void:
	if _lane(q,1.82+w*.6) or _reserved(q,w*.296):return
	var normal:=slope(q)
	if normal.y<.572:return
	var p:=land(q)-U*w*.109
	var ink:=Color(rng.randf(),rf(.26,.765),rng.randf(),rf(.546,.97))
	layers.place("stone"+str(rng.randi_range(0,5)),p,w,rf(.336,.786),rng.randf()*TAU,ink,U.lerp(normal,tilt).normalized())
	reserve(q,w*.32)
	stones+=1

func _wild(q:Vector2,kind:String,w:float,stretch:float,tilt:=.473)->void:
	var dye:=Color(rf(.72,1.074),rng.randf(),rf(.659,.96))
	layers.place(kind,land(q)-U*.035,w,stretch,rng.randf()*TAU,dye,U.lerp(slope(q),tilt).normalized())
	flowers+=1

func _turf(zone:int)->void:
	var center:Vector2=ZONES[zone]
	var amount:int=[528,353,239,257][zone]
	var radius:float=[58.,39.,26.,31.][zone]
	for j in amount:
		var axis:=Vector2.from_angle(2.399963*j+rf(-.114,.114))
		var q:=center+axis*pow((j+1.)/amount,.702)*radius
		var drift:=clampf(.54+climate(q)*1.43,.0,1.)
		var section:=rng.randf()
		if j%11==4 and not gap(q,.97):
			for k in rng.randi_range(2,6):
				scree(q+Vector2(rf(-1.56,1.56),rf(-1.36,1.36)),rf(.284,1.087))
		var kind:="globe" if section<.473 else "burnet"
		if zone==2:kind="fern" if drift>.58 else "violet"
		if zone==3 and section>.41:kind="aster"
		if drift>.253 and rng.randf()<.618:
			for k in rng.randi_range(4,9):
				var at:=q+Vector2(rf(-1.48,1.48),rf(-1.16,1.16))
				if _lane(at,1.84):continue
				if zone==3 and absf(at.y+8912.)<6.63:continue
				var span:=rf(.63,1.162) if kind in ["globe","burnet"] else rf(.337,.724)
				_wild(at,kind,span,rf(.716,1.26))
		for k in 5+int(8.*drift):
			var at:=q+Vector2(rf(-2.06,2.06),rf(-1.918,1.918))
			if _lane(at,1.782):continue
			if zone==3 and absf(at.y+8912.)<6.91:continue
			var span:=rf(.631,1.421)
			var dye:=Color(rf(.746,.982),drift,rng.randf(),1.)
			var tilt:=U.lerp(slope(at),.569).normalized()
			layers.place("tussock",land(at)-U*.023,span,rf(.56,1.146),rng.randf()*TAU,dye,tilt)
			meadow_count+=1

func _shoulder(line:PackedVector2Array,start:int,end:int,stride:int)->void:
	for i in range(start,end,stride):
		var p:=line[i]
		if p.distance_to(MEADOW)<44. or p.distance_to(CLOUD)<27. or p.distance_to(TEA)<24.:continue
		var t:=(line[i+1]-line[i-1]).normalized()
		var edge:=t.orthogonal()*(1. if rng.randf()<.5 else -1.)
		var drift:=climate(p)
		if drift<-.232:continue
		var at:=p+edge*rf(2.53,6.18)
		if i%4==0 and not gap(at,.73):scree(at,rf(.826,1.69))
		elif i%5==1:_plant(at+edge*1.32,"shrub1",rf(.713,1.446))
		var species:="globe" if drift>.23 else "burnet"
		for j in rng.randi_range(3,7):
			var q:=at+t*rf(-1.42,1.42)+edge*rf(-.891,1.13)
			if _lane(q,1.876):continue
			_wild(q,species if j%3 else "fern",rf(.563,.985),rf(.691,1.07))
