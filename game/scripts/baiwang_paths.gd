extends Node3D
## Baiwang Forest Park: stepped bedding, hand-set fieldstone and pine woodland.
## This only dresses the existing DEM. The two trail splines, camera positions,
## standing pads and ground collider remain the responsibility of baiwang.gd.
## Reference views for the path shoulders, planting and dappled lower forest:
## https://www.visitbeijing.com.cn/article/47QsrxK8tvS
## https://s.visitbeijing.com.cn/gallery/9038
## https://s.visitbeijing.com.cn/gallery/8176
## https://yllhj.beijing.gov.cn/ztxx/mtjj/mtbd/202307/t20230718_3164485.shtml
const Hill=preload("res://scripts/baiwang.gd")
const Survey=preload("res://scripts/hill_trail.gd")
const Batch=preload("res://scripts/royal_gardens_batch.gd")
const Bank=preload("res://scripts/baiwang_paths_bank.gd")
const Herbs=preload("res://scripts/baiwang_paths_herbs.gd")
const PROTECTED:=[Vector3(-1541.,19.,20.),Vector3(-1593.,18.,-92.25),
	Vector3(-1421.,7.,64.97),Vector3(-1248.,6.,85.)]
const WOODLAND:=Rect2(-1724.,-351.,689.,773.)
const U:=Vector3.UP
var h
var layers:=Batch.new()
var rng:=RandomNumberGenerator.new()
var cover:=FastNoiseLite.new()
var trails:Array[PackedVector2Array]=[]
var survey:Survey
var slope:ShaderMaterial
var paving:ShaderMaterial
var strata:ShaderMaterial
var canopy:Texture2D
var update_in:=.0
var counts:Dictionary={}
var flowers:=0
var pinefalls:=0
var space:PhysicsDirectSpaceState3D

func install(host)->void:
	name="BaiwangPaths"
	set_process(false)
	h=host
	var ground:=h.world.get_node_or_null("BaiwangForestPark") as MeshInstance3D
	if not ground or not ground.mesh:return
	slope=ground.mesh.surface_get_material(0) as ShaderMaterial
	if not slope:return
	var start:=Time.get_ticks_msec()
	trails=[Hill.route(),Hill.side_route()]
	var existing=h.get_node_or_null("Heritage/RoyalGardens")
	if not existing:existing=h.get_node_or_null("RoyalGardens")
	if existing:
		# Reuse immutable scans, material instances and movement bindings.
		# This hill has its own visibility bounds and MultiMesh cells.
		layers.specs=existing.layers.specs.duplicate()
		layers.grazing=existing.layers.grazing.duplicate()
		layers.weather=existing.layers.weather.duplicate()
		layers.noise=existing.layers.noise
	else:
		layers.prepare(h)
	_prepare_paving(ground)
	Herbs.new().prepare(layers)
	survey=Survey.new()
	survey.world=h.world
	survey.terrain=h.world.get_node_or_null("Colliders/BaiwangTrails")
	survey.query.collision_mask=1
	if h.player is CollisionObject3D:survey.query.exclude=[h.player.get_rid()]
	survey._habitat()
	for r in 2:
		survey._fixtures(trails[r],r)
		_leave_existing_edges(trails[r],r)
	rng.seed=208465
	cover.seed=81635
	cover.frequency=.084
	cover.fractal_octaves=3
	var mountain:=Bank.new()
	for r in 2:
		await get_tree().process_frame
		mountain.build(self,trails[r],r)
	mountain.emit(self,strata)
	for r in 2:
		await get_tree().physics_frame
		space=get_world_3d().direct_space_state
		_verge(trails[r],r)
		space=null
	survey.free()
	survey=null
	layers.emit(self)
	counts={"cliffs":mountain.outcrops,"courses":mountain.courses,"flower_drifts":flowers,
		"needle_groups":pinefalls,"plants_and_scree":layers.count,"batches":layers.draws}
	print("[BaiwangPaths] ",counts," build ",Time.get_ticks_msec()-start," ms")
	set_process(true)
	_process(.0)

func _prepare_paving(ground:MeshInstance3D)->void:
	strata=ShaderMaterial.new()
	strata.shader=preload("res://scripts/baiwang_paths_rock.gdshader")
	paving=ShaderMaterial.new()
	paving.shader=preload("res://scripts/baiwang_paths_tread.gdshader")
	for layer:String in ["leaf","dirt","rock","leafy_grass","slate","concrete"]:
		for suffix:String in ["Diffuse","nor_gl"]:
			var key:=layer+"_"+suffix
			var tex:Texture2D=slope.get_shader_parameter(key)
			paving.set_shader_parameter(key,tex)
			if layer in ["rock","leafy_grass","slate"]:strata.set_shader_parameter(key,tex)
	layers.weather.append(strata)
	paving.set_shader_parameter("path_frame",_frame())
	_sync()
	ground.material_override=paving

func _frame()->ImageTexture:
	# The secondary route shares the first twenty points. The baked UV2
	# chainage of the diverging branch starts at point twenty.
	var values:=PackedFloat32Array()
	values.resize(1600*8)
	for r in 2:
		var line:=trails[r]
		var first:=20 if r else 0
		var j:=first
		var at:=.0
		for i in 1600:
			var station:=i*.5
			while j<line.size()-2 and at+line[j].distance_to(line[j+1])<station:
				at+=line[j].distance_to(line[j+1])
				j+=1
			var f:=clampf((station-at)/maxf(.001,line[j].distance_to(line[j+1])),.0,1.)
			var q:=line[j].lerp(line[j+1],f)+Vector2(1550.,95.)
			var t0:=(line[j+1]-line[maxi(j-1,first)]).normalized()
			var t1:=(line[mini(j+2,line.size()-1)]-line[j]).normalized()
			var t:=t0.lerp(t1,f).normalized()
			var k:=(1600*r+i)*4
			values[k]=q.x
			values[k+1]=q.y
			values[k+2]=t.x
			values[k+3]=t.y
	return ImageTexture.create_from_image(Image.create_from_data(1600,2,false,Image.FORMAT_RGBAF,values.to_byte_array()))

func _sync()->void:
	var shade:Texture2D=slope.get_shader_parameter("canopy")
	if shade!=canopy:
		canopy=shade
		paving.set_shader_parameter("canopy",canopy)
	if layers.climate!=h.world.weather:
		paving.set_shader_parameter("damp",1. if h.world.weather>=2 else .0)
		paving.set_shader_parameter("season",1. if h.world.weather==1 else .0)

func _process(delta:float)->void:
	update_in-=delta
	if update_in>0.:return
	var cam:=get_viewport().get_camera_3d()
	if not cam:return
	var eye:=cam.global_position
	var near:=WOODLAND.has_point(Vector2(eye.x,eye.z))
	if visible!=near:visible=near
	if near:
		_sync()
		layers.refresh(eye,h.world.weather)
	update_in=.061 if near else .231

func _leave_existing_edges(line:PackedVector2Array,r:int)->void:
	# hill_trail streams rocks and deadwood on approach. Reserve their
	# footprints with the same per-station seeds before the stream starts.
	var roll:=RandomNumberGenerator.new()
	var field:=FastNoiseLite.new()
	field.seed=7753
	field.frequency=.134
	field.fractal_octaves=2
	var width:=2.13 if r==0 else 1.65
	for i in range(8 if r==0 else 26,line.size()-7):
		var t:=(line[i+1]-line[i-1]).normalized()
		var sign_up:=1 if uphill(line[i],t,2.82).dot(t.orthogonal())>0. else -1
		var side:=t.orthogonal()*sign_up
		roll.seed=(i/15)*7261+r*38493+929301
		var log_at:=roll.randi_range(3,11)
		roll.seed=i*72131+sign_up*4317+r*921187+427859
		var p:=line[i]+t*roll.randf_range(-.75,.75)
		var patch:=clampf(.5+field.get_noise_2dv(p+side*(width+.46))*1.08,.006,1.)
		if i%15==log_at:
			var origin:=line[i]+side*roll.randf_range(3.71,4.04)
			var half_size:=roll.randf_range(2.23,3.67)*.42
			var heading:=t.rotated(roll.randf_range(-.29,.29))
			for j in 5:survey._reserve(origin+heading*half_size*(j*.5-1.),.443)
		elif (i-(8 if r==0 else 27))%6!=0 and roll.randf()<.148+.34*patch:
			var center:=p+side*(width+roll.randf_range(.64,1.074))
			var radius:=roll.randf_range(.398,1.09)*.505
			survey._reserve(center,radius)
			survey._reserve(center+side*.55,radius)

func uphill(p:Vector2,t:Vector2,d:=4.76)->Vector2:
	var side:=t.orthogonal()
	var a:=p+side*d
	var b:=p-side*d
	return side if Hill.height(a.x,a.y)>Hill.height(b.x,b.y) else -side

func free_of_landmarks(p:Vector2,buffer:float)->bool:
	if not survey._clear(p,buffer):return false
	for spot:Vector3 in PROTECTED:
		if p.distance_squared_to(Vector2(spot.x,spot.z))<pow(spot.y+buffer,2.):return false
	return true

func _rf(a:float,b:float)->float:return rng.randf_range(a,b)
func _ground(q:Vector2)->Vector3:return Vector3(q.x,Hill.height(q.x,q.y),q.y)
func _normal(p:Vector2)->Vector3:
	return Vector3(Hill.height(p.x-.21,p.y)-Hill.height(p.x+.21,p.y),.42,
		Hill.height(p.x,p.y-.21)-Hill.height(p.x,p.y+.21)).normalized()

func _pinefall(q:Vector2,t:Vector2)->void:
	var p:=_ground(q)
	var n:=_normal(q)
	if survey.terrain:
		survey.query.from=p+U*1.31
		survey.query.to=p-U*1.53
		var hit:=space.intersect_ray(survey.query)
		if hit.is_empty() or hit.collider!=survey.terrain or hit.normal.y<.76:return
		p=hit.position
		n=hit.normal
	var scale_factor:=_rf(.72,1.16)
	var heading:=atan2(t.x,t.y)+_rf(-.82,.82)
	var tone:=Color(rng.randf(),rng.randf(),rng.randf())
	layers.place("needles",p+n*.0026,scale_factor,1.,heading,tone,n)
	if rng.randf()<.184:
		layers.place("cone",p+n*.0013,_rf(.68,1.17),1.,rng.randf()*TAU,tone,n)
	pinefalls+=1

func _verge(line:PackedVector2Array,r:int)->void:
	var width:=2.13 if r==0 else 1.65
	for i in range(9 if r==0 else 28,line.size()-7):
		var from:=line[i]
		if not free_of_landmarks(from,.83):continue
		var t:=(line[i+1]-line[i-1]).normalized()
		var high:=uphill(from,t)
		for d:int in [-1,1]:
			var side:=high*d
			var base:=from+side*width
			var rhythm:=clampf(.52+cover.get_noise_2dv(base)*1.51,.0,1.)
			if rng.randf()<.317+.536*rhythm:
				for j in rng.randi_range(1,3):
					_pinefall(base+t*_rf(-.981,.973)-side*_rf(.071,.714),t)
			if rng.randf()<.225+.519*rhythm:
				var foot:=base+t*_rf(-1.,1.)+side*_rf(.43,2.89)
				_flower_bed(foot,t,side,width,rhythm)
			var inner:=rng.randf()<.35
			var count:=rng.randi_range(2,5)+roundi(4.*rhythm)
			for j in count:
				var q:=base+t*_rf(-1.21,1.21)+side*_rf(.54 if inner else 1.43,7.73)
				if Hill.path_distance(q.x,q.y)<width+.44 or not free_of_landmarks(q,.52):continue
				if survey._occupied(q-t*.023,q+t*.023,.238):continue
				var p:=_ground(q)
				var n:=_normal(q)
				var seedling:=rng.randf()
				if seedling<.123 and d==1:
					var tone:=Color(rng.randf(),_rf(.46,.84),rng.randf(),rng.randf())
					var size:=_rf(.41,1.206)
					if survey._occupied(q-t*.1,q+t*.1,size*.43):continue
					layers.place("stone"+str(rng.randi_range(0,5)),p-U*size*.079,size,_rf(.31,.68),
						rng.randf()*TAU,tone,U.lerp(n,.65).normalized())
					survey._reserve(q,size*.395)
					continue
				var kind:="fern" if d==1 else "straw"
				if seedling<.28:kind="briar"
				elif seedling<.473:kind="blade"
				elif seedling>.865:kind="violet" if d==1 else "aster"
				var w:=_rf(.56,1.29) if kind=="briar" else _rf(.29,.772)
				var color:=Color(_rf(.76,1.087),rng.randf(),_rf(.77,.946))
				layers.place(kind,p-U*w*.064,w,_rf(.68,1.21),rng.randf()*TAU,color,U.lerp(n,.48).normalized())

func _flower_bed(foot:Vector2,t:Vector2,side:Vector2,width:float,rhythm:float)->void:
	var kind:="wild"+str(clampi(floori(1.58+cover.get_noise_2dv(foot*1.61)*3.43),0,2))
	var planted:=false
	var rise:=_rf(.68,1.18)
	for j in rng.randi_range(3,7)+int(3.*rhythm):
		var q:=foot+t*_rf(-.86,.86)+side*_rf(-.48,.58)
		if Hill.path_distance(q.x,q.y)<width+.143 or not free_of_landmarks(q,.259):continue
		if survey._occupied(q-t*.018,q+t*.018,.125):continue
		var color:=Color(_rf(.65,1.),rng.randf(),rng.randf())
		layers.place(kind,_ground(q)-U*.019,_rf(.65,1.138),rise,rng.randf()*TAU,color,U.lerp(_normal(q),.37).normalized())
		planted=true
	if planted:flowers+=1
