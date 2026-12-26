extends Node3D
## Near-camera dressing for the two Baiwang trails. Nothing is added to the
## navigation or collision layers. All positions are sampled from the actual
## baked terrain triangles, including the irregular edge of the paving.
const Hill=preload("res://scripts/baiwang.gd")
const Surface=preload("res://shaders/hill_trail.gdshader")
const BATCH:=7 # 16-17 metres per section
const RANGE:=48.
const OFF:=59.
const REGION:=Rect2(-1698.,-258.,603.,519.)
enum { LOG,STONE,TWIG,SHALE,GRASS,FERN,CHIP,LEAF,BRACKET }
const LABELS:=["Deadwood","MossStone","Twigs","Shale","Tufts","Ferns","Scree","OakLeaves","Polypores"]
const SCANS:=[
	["yard/dead_tree_trunk_02",0],
	["detail/rock_moss_set_01",2],
	["habitat_plants/dry_branches_medium_01",1],
	["yard/rock_09",0],
	["detail/grass_medium_02",0],
	["detail/fern_02",2]
]
const FADE:=[34.,31.,17.,16.,22.,24.,13.,13.5,14.]
const UP:=Vector3.UP
var world
var terrain:StaticBody3D
var trunks:Dictionary={}
var boulders:Dictionary={}
var indexed:=0
var silhouettes:Dictionary={}
var standby:=0
var maps:ShaderMaterial
var query:=PhysicsRayQueryParameters3D.new()
var random:=RandomNumberGenerator.new()
var patterns:=FastNoiseLite.new()
var models:Array[Mesh]=[]
var materials:Array[ShaderMaterial]=[]
var offsets:Array[Vector3]=[]
var sizes:Array[float]=[]
var queue:Dictionary={}
var loading:=0
var routes:Array[PackedVector2Array]=[]
var centers:Dictionary={}
var nearby:Dictionary={}
var jobs:Array[int]=[]
var eye_last:=Vector2.INF
var weather:=-1
var cursor:=-1
var station:=-1
var groups:Array=[]
var started:=false
var hot:=false

static func install(h)->Node3D:
	var layer:=new()
	layer.world=h.world
	layer.name="BaiwangTrailEdges"
	layer.terrain=h.world.get_node_or_null("Colliders/BaiwangTrails")
	var land:MeshInstance3D=h.world.get_node_or_null("BaiwangForestPark")
	if land:layer.maps=land.mesh.surface_get_material(0)
	layer.query.collision_mask=1
	if h.player is CollisionObject3D:layer.query.exclude=[h.player.get_rid()]
	h.world.add_child(layer)
	if not layer.terrain or not layer.maps:
		layer.set_physics_process(false)
		push_warning("Trail edges need the Baiwang surface and collider.")
	return layer

func _habitat()->void:
	# Read-only references to the existing tree grid and opacity surveys.
	var undergrowth:=world.get_node_or_null("Habitat") as Node
	if undergrowth:
		if undergrowth.get("trees") is Dictionary:trunks=undergrowth.get("trees")
		if undergrowth.get("opacity") is Dictionary:silhouettes=undergrowth.get("opacity")
	if not boulders.is_empty():return
	var planted:=world.get_node_or_null("Props/BotanicalDetails") as Node
	if not planted:return
	var rocks:Dictionary={}
	for plant in planted.get_children():
		if plant is not MultiMeshInstance3D:continue
		var mm:MultiMesh=plant.multimesh
		if not mm or not mm.mesh:continue
		if not rocks.has(mm.mesh):
			var mat:=mm.mesh.surface_get_material(0) as StandardMaterial3D
			rocks[mm.mesh]=mat and mat.albedo_texture and "rock_moss_set_01" in mat.albedo_texture.resource_path
		if not rocks[mm.mesh]:continue
		var box:=mm.mesh.get_aabb()
		for j in mm.instance_count:
			var xf:=mm.get_instance_transform(j)
			var center:=xf*box.get_center()
			var p:=Vector2(center.x,center.z)
			if not REGION.has_point(p):continue
			_reserve(p,.426*maxf(box.size.x,box.size.z)*xf.basis.x.length())

func _reserve(p:Vector2,radius:float)->void:
	var key:=Vector2i((p/16.).floor())
	var rows:PackedVector3Array=boulders.get(key,PackedVector3Array())
	rows.append(Vector3(p.x,p.y,radius))
	boulders[key]=rows

func _fixtures(line:PackedVector2Array,r:int)->void:
	# The baked fence and walking lights are non-colliding. Reserve their
	# footings using the very same chainage and grade as ridge_park.gd.
	var curve:=Curve3D.new()
	for p in line:curve.add_point(Vector3(p.x,0.,p.y))
	for i in range(8 if r==0 else 26,int(curve.get_baked_length()/2.25)-10):
		if (i+9*r)%26>17:continue
		var mid:=curve.sample_baked(2.25*i)
		var dir:=(curve.sample_baked(2.25*i+1.)-mid).normalized()
		var span:=Vector3(-dir.z,0.,dir.x)*(2.83 if r==0 else 2.42)
		var a:=mid+span
		var b:=mid-span
		if Hill.height(a.x,a.z)>Hill.height(b.x,b.z):a=b
		_reserve(Vector2(a.x,a.z),.201)
	for i in range(8 if r==0 else 27,line.size()-7,6):
		var span:=(line[i+1]-line[i-1]).normalized().orthogonal()*(2.46 if r==0 else 2.18)
		var a:=line[i]+span
		var b:=line[i]-span
		if Hill.height(a.x,a.y)<Hill.height(b.x,b.y):a=b
		_reserve(a,.228)

func _occupied(a:Vector2,b:Vector2,buffer:float)->bool:
	var key:=Vector2i(((a+b)/32.).floor())
	for x in range(-1,2):
		for z in range(-1,2):
			var k:=key+Vector2i(x,z)
			if trunks.has(k):
				for t:Vector3 in trunks[k]:
					var p:=Vector2(t.x,t.y)
					var radius:=buffer+clampf(.023*t.z,.158,.328)
					if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,a,b))<radius*radius:return true
			if boulders.has(k):
				for t:Vector3 in boulders[k]:
					var p:=Vector2(t.x,t.y)
					var radius:=buffer+t.z
					if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,a,b))<radius*radius:return true
	return false

func _start()->void:
	started=true
	_habitat()
	patterns.seed=7753
	patterns.frequency=.134
	patterns.fractal_octaves=2
	routes=[Hill.route(),Hill.side_route()]
	for r in 2:
		var line:=routes[r]
		for i in range(8 if r==0 else 26,line.size()-7,BATCH):
			centers[r*1000+i]=line[mini(i+3,line.size()-1)]
	for kind in LABELS.size():
		models.append(null)
		offsets.append(Vector3.ZERO)
		sizes.append(1.)
		var mat:=ShaderMaterial.new()
		mat.shader=Surface
		mat.set_shader_parameter("kind",kind)
		mat.set_shader_parameter("reach",FADE[kind])
		materials.append(mat)
		groups.append([])
	models[CHIP]=_chip()
	models[LEAF]=_leaf()
	models[BRACKET]=_bracket()
	materials[CHIP].set_shader_parameter("size_y",.279)
	materials[CHIP].set_shader_parameter("diffuse_map",maps.get_shader_parameter("rock_Diffuse"))
	materials[CHIP].set_shader_parameter("normal_map",maps.get_shader_parameter("rock_nor_gl"))
	for k in [LEAF,BRACKET]:materials[k].set_shader_parameter("diffuse_map",maps.get_shader_parameter("leaf_Diffuse"))

func _advance()->void:
	# Defer new model requests until the mountain is actually approached.
	# Keep a cap on uploads while other scenery is streaming in.
	for path:String in queue.keys():
		var state:=ResourceLoader.load_threaded_get_status(path)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		var kind:int=queue[path]
		queue.erase(path)
		if state==ResourceLoader.THREAD_LOAD_LOADED:
			_scan(kind,ResourceLoader.load_threaded_get(path))
		else:push_warning("Unavailable trail scan "+path)
		break
	while queue.size()<2 and loading<SCANS.size():
		var path:="res://assets/"+String(SCANS[loading][0])+".glb"
		if ResourceLoader.load_threaded_request(path)==OK:
			queue[path]=loading
		else:push_warning("Unavailable trail scan "+path)
		loading+=1
	if indexed<routes.size():
		_fixtures(routes[indexed],indexed)
		indexed+=1
	hot=queue.is_empty() and loading>=SCANS.size() and indexed==routes.size()

func _scan(k:int,scene:PackedScene)->void:
	var obj:=scene.instantiate()
	var parts:=obj.find_children("*","MeshInstance3D",true,false)
	if parts.is_empty():
		obj.free()
		return
	var mesh:Mesh=parts[mini(int(SCANS[k][1]),parts.size()-1)].mesh
	var box:=mesh.get_aabb()
	var source:StandardMaterial3D=mesh.surface_get_material(0)
	obj.free()
	if not source:return
	var anchor:=box.get_center()
	anchor.y=box.position.y
	match k:
		LOG:anchor=Vector3(0.,.15,-.065)
		STONE:anchor.y+=box.size.y*.406
		TWIG:anchor.y+=box.size.y*.31
		SHALE:anchor.y+=box.size.y*.22
		GRASS,FERN:
			var species:="fern_02" if k==FERN else "grass_medium_02"
			var cut:Texture2D=silhouettes.get(species)
			if not cut:
				var opacity:=Image.new()
				var file:="res://assets/habitat_"+species+"_cut.bin"
				if opacity.load_png_from_buffer(FileAccess.get_file_as_bytes(file))!=OK:return
				opacity.convert(Image.FORMAT_R8)
				opacity.generate_mipmaps()
				cut=ImageTexture.create_from_image(opacity)
			materials[k].set_shader_parameter("opacity_map",cut)
	offsets[k]=anchor
	sizes[k]=maxf(box.size.x,box.size.z)
	models[k]=mesh
	var mat:=materials[k]
	mat.set_shader_parameter("size_y",maxf(.01,box.end.y-anchor.y))
	mat.set_shader_parameter("pivot",anchor)
	mat.set_shader_parameter("diffuse_map",source.albedo_texture)
	mat.set_shader_parameter("normal_map",source.normal_texture)
	mat.set_shader_parameter("rough_map",source.roughness_texture)
	if k in [STONE,LOG]:mat.set_shader_parameter("moss_map",maps.get_shader_parameter("leafy_grass_Diffuse"))

func _physics_process(_delta:float)->void:
	var camera:=get_viewport().get_camera_3d()
	if not camera:return
	var eye:=camera.global_position
	var at:=Vector2(eye.x,eye.z)
	var local:bool=REGION.has_point(at) and world.is_visible_in_tree()
	if started and not hot:_advance()
	if local and not started:
		_start()
		_advance()
	if not hot:return
	if local:
		standby=0
	elif standby==0:
		standby=Time.get_ticks_msec()+20000
	elif Time.get_ticks_msec()>standby:
		_unload()
		return
	local=local and Hill.path_distance(at.x,at.y)<61. and absf(eye.y-Hill.height(at.x,at.y))<31.
	if not local:
		if eye_last.is_finite():_leave()
		return
	if world.weather!=weather:
		weather=world.weather
		for mat in materials:
			mat.set_shader_parameter("autumn",1. if weather==1 else 0.)
			mat.set_shader_parameter("rain",1. if weather>=2 else 0.)
	if eye_last.distance_squared_to(at)>16.:_refresh(at)
	if jobs.is_empty() and cursor==-1:return
	var cutoff:=Time.get_ticks_usec()+850
	for j in 4:
		if cursor==-1:
			if jobs.is_empty():break
			cursor=jobs.pop_front()
			station=cursor%1000
		var r:=int(cursor/1000)
		_dress(routes[r],r,station)
		station+=1
		if station>=cursor%1000+BATCH or station>=routes[r].size()-7:
			_commit()
			break
		if Time.get_ticks_usec()>cutoff:break

func _leave()->void:
	eye_last=Vector2.INF
	for n in nearby.values():
		if n:n.queue_free()
	nearby.clear()
	jobs.clear()
	for g in groups:g.clear()
	cursor=-1

func _unload()->void:
	# Leave the shared habitat and terrain resources alone. Release only
	# local references, including the scanned log after prolonged map travel.
	_leave()
	models.clear()
	materials.clear()
	offsets.clear()
	sizes.clear()
	groups.clear()
	loading=0
	weather=-1
	standby=0
	started=false
	hot=false

func _refresh(at:Vector2)->void:
	eye_last=at
	for key:int in nearby.keys():
		if at.distance_squared_to(centers[key])>OFF*OFF:
			if nearby[key]:nearby[key].queue_free()
			nearby.erase(key)
	if cursor!=-1 and at.distance_squared_to(centers[cursor])>OFF*OFF:
		for g in groups:g.clear()
		cursor=-1
	jobs.clear()
	for key:int in centers:
		if key==cursor or nearby.has(key):continue
		if at.distance_squared_to(centers[key])<RANGE*RANGE:jobs.append(key)
	jobs.sort_custom(func(a:int,b:int):return at.distance_squared_to(centers[a])<at.distance_squared_to(centers[b]))

func _commit()->void:
	var root:Node3D
	for k in groups.size():
		var items:Array=groups[k]
		if items.is_empty():continue
		if not root:
			root=Node3D.new()
			root.name="Section"+str(cursor)
		var mm:=MultiMesh.new()
		mm.mesh=models[k]
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.instance_count=items.size()
		for i in items.size():
			mm.set_instance_transform(i,items[i][0])
			mm.set_instance_custom_data(i,items[i][1])
		var draw:=MultiMeshInstance3D.new()
		draw.name=LABELS[k]
		draw.multimesh=mm
		draw.material_override=materials[k]
		draw.visibility_range_end=FADE[k]+10.
		draw.visibility_range_end_margin=1.5
		draw.extra_cull_margin=.16
		draw.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		draw.lod_bias=.41 if k!=SHALE else .24
		if k!=STONE and k!=LOG:draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(draw)
		items.clear()
	if root:add_child(root)
	nearby[cursor]=root
	cursor=-1

# Probe only the hill body. A nearby tree collider, lookout floor or other
# obstruction is a rejection rather than a second surface for the loose litter.
func _sample(p:Vector2,min_up:=.56)->Dictionary:
	var center:=Vector3(p.x,Hill.height(p.x,p.y),p.y)
	query.from=center+UP*1.36
	query.to=center-UP*1.63
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.collider!=terrain or hit.normal.y<min_up:return {}
	return hit

func _clear(p:Vector2,margin:float)->bool:
	if p.distance_squared_to(Vector2(-1211.,91.))<pow(8.+margin,2.):return false
	for pad:Vector3 in Hill.PADS:
		if p.distance_squared_to(Vector2(pad.x,pad.z))<pow(pad.y+margin,2.):return false
	return true

func _turn(normal:Vector3,a:float)->Basis:
	return Basis(Quaternion(UP,normal))*Basis(UP,a)

func _random(low:float,high:float)->float:
	return random.randf_range(low,high)

func _emit(k:int,at:Vector3,basis:Basis,span:float,rise:=1.,depth:=1.,light:=1.)->Transform3D:
	var s:=span/sizes[k]
	var b:=basis.scaled_local(Vector3(s,s*rise,s*depth))
	var xf:=Transform3D(b,at-b*offsets[k])
	var shift:=Color(_random(.758,1.076)*light,random.randf(),random.randf(),1.)
	if models[k]:groups[k].append([xf,shift])
	return xf

func _sprout(k:int,where:Vector3,normal:Vector3,span:float,dim:=.92)->void:
	var lean:=UP.lerp(normal,.68).normalized()
	var base:=where-lean*span*(.065 if k==GRASS else .047)
	_emit(k,base,_turn(lean,_random(-PI,PI)),span,_random(.69,1.075),_random(.87,1.13),dim)

func _herbs(p:Vector2,wide:float,ferns:bool)->void:
	var hit:=_sample(p,.7)
	if hit.is_empty():return
	_sprout(FERN if ferns else GRASS,hit.position,hit.normal,wide,.81 if ferns else .95)

# Place smaller shoots at the mineral/soil contact, with occasional blades
# rooted inside the measured cracks of Poly Haven rock_moss_set_01_rock03.
func _outcrop(p:Vector2,along:Vector2,outward:Vector2,width:float)->void:
	if not models[STONE]:return
	var span:=_random(.398,1.09)
	if Hill.path_distance(p.x,p.y)<width+.16+span*.51:return
	if _occupied(p-along*.04,p+along*.04,span*.504):
		p+=outward*.55
		if _occupied(p-along*.04,p+along*.04,span*.504):return
	var hit:=_sample(p,.555)
	if hit.is_empty():return
	var rot:=_turn(hit.normal,_random(-PI,PI))
	var xf:=_emit(STONE,hit.position-UP*span*.039,rot,span,_random(.72,1.12),_random(.708,1.097))
	if span>.61 and random.randf()<.48:
		var local:Vector3=[Vector3(.211,.294,.404),Vector3(.554,.259,-.465),Vector3(-.433,.464,-.368)][random.randi_range(0,2)]
		_sprout(GRASS,xf*local,rot.y,span*_random(.117,.184),.94)
	var foot:=p-outward*span*.395
	for j in random.randi_range(2,5):
		var q:=foot+along*span*_random(-.51,.51)-outward*_random(.02,.12)
		if Hill.path_distance(q.x,q.y)<width+.06:continue
		_herbs(q,_random(.086,.199),false)
	if random.randf()<.55:
		_herbs(p+outward*.21+along*span*.48,_random(.311,.631),true)

# Attached fans grow out of the upper side of the actual scanned log. Their
# bases are embedded in its bark, and the outer edges curl up slightly.
func _shelves(wood:Transform3D,inverted:bool)->void:
	var x:=_random(.74,1.44)
	var rings:=random.randi_range(3,7)
	for j in rings:
		var r:=j/float(rings)
		var contact:=Vector3(x+_random(-.094,.086)+.28*r,.508-.172*r,.068-.026*absf(r-.5))
		var axis:=Basis(Vector3.UP,_random(-.49,.43))*Basis(Vector3.RIGHT,_random(-.209,.218))
		if inverted:
			contact.z=-.169+.024*absf(r-.5)
			axis=Basis(UP,PI)*axis
		var span:=_random(.135,.235)*(.71+.46*sin(PI*r))
		_emit(BRACKET,wood*contact,wood.basis*axis,span,_random(.69,1.37),_random(.91,1.12))

func _windfall(p:Vector2,along:Vector2,outward:Vector2)->void:
	if not models[LOG]:return
	var length:=_random(2.23,3.67)
	var u:=along.rotated(_random(-.29,.29))
	# Vary which end is broken off, keeping the fans on the exposed side.
	var inverted:=random.randf()<.43
	if (u.orthogonal().dot(outward)<0.)!=inverted:u=-u
	var a:=p-u*length*.356
	var b:=p+u*length*.356
	for q in [p,a,b,p-u*length*.49,p+u*length*.49]:
		if Hill.path_distance(q.x,q.y)<3.33 or not _clear(q,.61):return
	if _occupied(p-u*length*.454,p+u*length*.468,length*.073):return
	var hit:=_sample(p,.77)
	var low:=_sample(a,.76)
	var high:=_sample(b,.76)
	if hit.is_empty() or low.is_empty() or high.is_empty():return
	var center:Vector3=(low.position+high.position)*.5
	var height:float=hit.position.y-center.y
	if absf(height)>length*.051:return
	var x:Vector3=(high.position-low.position).normalized()
	var z:=x.cross(hit.normal).normalized()
	var y:=z.cross(x).normalized()
	var axis:=Basis(x,y,z)*Basis(Vector3.BACK,-.096)
	# The root plate protrudes below the shaft. Keep the shaft seated at
	# two points, pitching it back by the scan's intrinsic 5.5-degree tilt.
	var xf:=_emit(LOG,center+y*minf(.011,height*.29),axis,length)
	if random.randf()<.78:_shelves(xf,inverted)
	for j in random.randi_range(4,8):
		var where:=p-outward*_random(.287,.51)+u*length*_random(-.481,.451)
		if Hill.path_distance(where.x,where.y)<2.89:continue
		if j<2:_herbs(where,_random(.411,.71),true)
		else:_herbs(where,_random(.11,.216),false)

func _windrow(p:Vector2,along:Vector2,outward:Vector2,width:float,density:float)->void:
	# Wind and runoff pile debris in drifts. Leave breaks between drifts so
	# the trail never reads as parallel bands of identical decorations.
	var shingle:=random.randf()<.43
	var n:=random.randi_range(6,14)+roundi(density*8.)
	var angle:=_random(-PI,PI)
	for i in n:
		var radial:=_random(.09,.86)*_random(.33,1.)
		var q:=p+(along*_random(-1.23,1.23)+outward*_random(-.688,.69))*radial
		if Hill.path_distance(q.x,q.y)<width-.319:continue
		var hit:=_sample(q,.749)
		if hit.is_empty():continue
		var normal:Vector3=hit.normal
		var pos:Vector3=hit.position
		var facing:=angle+_random(-1.5,1.5)
		if i%2==0:facing+=PI
		var rot:=_turn(normal,facing)
		if i==0 and shingle:
			_emit(SHALE,pos,rot,_random(.124,.243),_random(.878,1.22),1.,.97)
		elif random.randf()<(.63 if shingle else .146):
			var size:=_random(.024,.083)*_random(.61,1.33)
			_emit(CHIP,pos-normal*.003,rot,size,_random(.51,1.21),_random(.56,1.02),1.06)
		else:
			_emit(LEAF,pos+normal*_random(.0012,.0031),rot,_random(.065,.147),_random(.46,1.16),_random(.86,1.17))

func _dress(line:PackedVector2Array,r:int,i:int)->void:
	var from:=line[i]
	if not _clear(from,2.82):return
	var t:=(line[i+1]-line[i-1]).normalized()
	var right:=t.orthogonal()
	var width:=2.13 if r==0 else 1.65
	var a:=from+right*2.82
	var b:=from-right*2.82
	var uphill:=1 if Hill.height(a.x,a.y)>Hill.height(b.x,b.y) else -1
	var lamp:=(i-(8 if r==0 else 27))%6==0
	# One possible windfall in a reach, with a different station per reach.
	random.seed=(i/15)*7261+r*38493+929301
	var log_at:=random.randi_range(3,11)
	for side:int in [-1,1]:
		random.seed=i*72131+side*4317+r*921187+427859
		var up:=side==uphill
		var across:=right*side
		var p:=from+t*_random(-.75,.75)
		var bank:=p+across*(width+.46)
		var patch:=clampf(.5+patterns.get_noise_2dv(bank)*1.08,.006,1.)
		if i%15==log_at and up:
			_windfall(from+across*_random(3.71,4.04),t,across)
		elif up and not lamp and random.randf()<.148+.34*patch:
			_outcrop(p+across*(width+_random(.64,1.074)),t,across,width)
		if not lamp and random.randf()<.084+.25*patch:
			# Keep longer branches parallel to the bank and inside the fence.
			var q:=p+across*(width+_random(.141,.273))
			var hit:=_sample(q,.727)
			if not hit.is_empty() and Hill.path_distance(q.x,q.y)>width+.067:
				var axis:=atan2(t.x,t.y)+_random(-.283,.283)
				if random.randf()<.5:axis+=PI
				_emit(TWIG,hit.position,_turn(hit.normal,axis),_random(.306,.748),.83,1.,.835)
		if random.randf()<.31+.68*patch:
			var n:=random.randi_range(2,5)+roundi(patch*3.)
			for j in n:
				var leaf:=p+t*_random(-.563,.48)+across*(width+_random(.088,.544))
				if lamp and up and leaf.distance_squared_to(from+across*(2.46 if r==0 else 2.18))<.049:continue
				if Hill.path_distance(leaf.x,leaf.y)<width+.044:continue
				_herbs(leaf,_random(.077,.185)*(.81+.56*patch),false)
		if random.randf()<.35+.58*patch:
			var q:=p+across*(width+_random(-.158,.282))
			_windrow(q,t,across,width,patch)

# Shared lightweight meshes for the centimetre-scale layer. Model once per
# installation and instance them; generator geometry never runs per station.
func _triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,u:Vector2,v:Vector2,w:Vector2,hint:Vector3)->void:
	var normal:=(b-a).cross(c-a).normalized()
	var flip:=normal.dot(hint)>0.
	st.set_normal(normal if flip else -normal)
	st.set_uv(u)
	st.add_vertex(a)
	st.set_uv(w if flip else v)
	st.add_vertex(c if flip else b)
	st.set_uv(v if flip else w)
	st.add_vertex(b if flip else c)

func _stone_face(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3)->void:
	_triangle(st,a,b,c,Vector2(a.x,a.z),Vector2(b.x,b.z),Vector2(c.x,c.z),(a+b+c)/3.-UP*.054)

func _chip()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline:=[Vector2(-.46,.18),Vector2(-.39,.34),Vector2(-.076,.385),Vector2(.255,.31),
		Vector2(.501,.11),Vector2(.402,-.16),Vector2(.342,-.299),Vector2(.123,-.356),
		Vector2(-.31,-.304),Vector2(-.502,-.109)]
	var belt:=PackedVector3Array()
	var lip:=PackedVector3Array()
	for i in outline.size():
		var q:Vector2=outline[i]
		belt.append(Vector3(q.x,.107+.048*sin(i*2.39),q.y))
		lip.append(Vector3(q.x*.78+.076,.205+q.x*.109+sin(i*.77)*.025,q.y*.765+.042))
	for i in outline.size():
		var j:=(i+1)%outline.size()
		var a:=belt[i]
		var b:=belt[j]
		var c:=lip[i]
		var d:=lip[j]
		var p:=Vector3(a.x*.872,-.123,a.z*.91)
		var q:=Vector3(b.x*.872,-.123,b.z*.91)
		_stone_face(st,p,q,a)
		_stone_face(st,a,q,b)
		_stone_face(st,a,b,c)
		_stone_face(st,c,b,d)
		_stone_face(st,c,d,Vector3(.112,.277,.074))
	st.generate_tangents()
	return st.commit()

func _leaf()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous:=PackedVector3Array()
	for j in 23:
		var u:=j/22.
		var z:=u-.5
		var lobe:=(.935+.079*sin(39.*u-.17)+.051*sin(61.*u))*pow(sin(u*PI)*.999+.001,.702)
		var mid:=Vector3(.032*sin(6.21*u),z*z*.258,z)
		var left:=mid+Vector3(-lobe*(.21+.065*u),lobe*(.064+.024*cos(u*16.)),lobe*.047)
		var right:=mid+Vector3(lobe*(.162+.068*u),lobe*(.033+.021*sin(u*13.)),lobe*.041)
		var strip:=PackedVector3Array([left,mid,right])
		if j>0:
			for k in 2:
				var a:=Vector2(k*.5,(j-1)/22.)
				var b:=Vector2(k*.5+.5,(j-1)/22.)
				var c:=Vector2(k*.5,u)
				var d:=Vector2(k*.5+.5,u)
				_triangle(st,previous[k],strip[k],previous[k+1],a,c,b,UP)
				_triangle(st,previous[k+1],strip[k],strip[k+1],b,c,d,UP)
		previous=strip
	_triangle(st,Vector3(-.014,.064,-.485),Vector3(.014,.064,-.485),Vector3(.046,.035,-.668),Vector2(.49,0.),Vector2(.51,0.),Vector2(.5,-.16),UP)
	return st.commit()

func _bracket()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous:=PackedVector3Array()
	var steps:=[.014,.31,.61,.83,1.,-.999,-.69,-.25,-.01]
	for i in 23:
		var u:=i/22.
		var a:=(u-.5)*2.89
		var length:=.98+.026*sin(13.*a)+.019*cos(21.*a)
		var ring:=PackedVector3Array()
		for j in steps.size():
			var r:float=steps[j]
			var h:=absf(r)
			var top:=.049+.049*sin(h*3.43)+h*h*(.027*sin(4.2*a)+.009*cos(17.*a))
			if r<0.:top-=.017+.124*(1.-h)
			ring.append(Vector3(sin(a)*h*.51,top,cos(a)*h*.794)*length)
			if i==0 or j==0:continue
			var down:=r<0.
			var low:float=steps[j-1]
			if down and low>0.:low=-1.
			var a0:=Vector2((i-1)/22.,low)
			var a1:=Vector2(u,low)
			var b0:=Vector2((i-1)/22.,r)
			var b1:=Vector2(u,r)
			var normal:=-UP if down else UP
			_triangle(st,previous[j-1],ring[j-1],previous[j],a0,a1,b0,normal)
			_triangle(st,ring[j-1],previous[j],ring[j],a1,b0,b1,normal)
		previous=ring
	return st.commit()
