extends Node3D
## A deterministic understory follows the walking camera. The tree map stores
## metre coordinates from the actual baked MultiMeshes. A separate bitmask
## covers pavements, roofs, water, quays, road paint and boardwalk triangles.
const Hill=preload("res://scripts/baiwang.gd")
const Scrub=preload("res://scripts/scrub.gd")
const South=preload("res://scripts/southern_grass.gd")
const River=preload("res://scripts/yuhe_shahe.gd")
const Panicle=preload("res://scripts/habitat_panicles.gd")
const SeedShader=preload("res://shaders/habitat_panicles.gdshader")
const FloorPatch=preload("res://scripts/habitat_litter.gd")
const FloorShader=preload("res://shaders/habitat_litter.gdshader")
const Plants=preload("res://scripts/habitat_plumes.gd")
const HerbShader=preload("res://shaders/habitat_plants.gdshader")
const WingShader=preload("res://shaders/habitat_flutter.gdshader")
const STEP:=16.
const FIELD:=Rect2(-1706.,-1091.5,508.,207.)
const CORNER:=Vector2(-1816.,-2624.)
const MAP:=Vector2i(4672,6208)
const STOP:=[Rect2(-955.,-2154.,39.,28.),Rect2(-1017.2,-1841.7,8.2,9.6),
	Rect2(-1553.,-90.,8.7,8.8),Rect2(204.,-2074.,16.,69.)]
const FORMS:=[
	["feather",31.],["daisy",26.],["sedge",31.],["butterfly",19.],
	["fern_02",22.],["flower_gazania",21.],["periwinkle_plant",17.],
	["nettle_plant",17.],["rock_moss_set_01",26.],["shrub_02",29.],
	["dandelion_01",15.],["tree_stump_02",20.],["dry_branches_medium_01",16.],["pine_roots",13.],["fallen_leaves",12.4]
]
enum { TALL,BLOSSOM,MARSH,WHITE,FERN,GOLD,VIOLET,NETTLE,STONE,BRUSH,DANDELION,STUMP,FALLEN,ROOT,LITTER }
const UP:=Vector3.UP
const INF_KEY:=Vector2i(999999,999999)
var host
var world:CampusWorld
var actor:PlayerController
var motion:=preload("res://scripts/habitat_motion.gd").new()
var north
var forms:Array=[]
var mats:Array[ShaderMaterial]=[]
var wing:ShaderMaterial
var rng:=RandomNumberGenerator.new()
var meadow:=FastNoiseLite.new()
var grove:=FastNoiseLite.new()
var opacity:Dictionary={}
var stable_materials:Dictionary={}
var south_mask:Image
var hill_samples:PackedByteArray
var north_mask:PackedByteArray
var nearby_water:Array=[]
var coverage:PackedByteArray
var trees:Dictionary={}
var poles:Dictionary={}
var tiles:Dictionary={}
var pending:Array[Vector2i]=[]
var center:=INF_KEY
var _last_eye:=Vector3.INF
var _weather:=-1
var _day:=-1.
var _height:=.0
var _normal:=UP
var _slope:=0.
var _mountain:=false
var _canopy:=PackedVector3Array()
var _outwards:=Vector2.RIGHT
var _reserves:Dictionary={}
var _tree_limit:=0
var _bucket:=[]

static func install(hub)->Node3D:
	var layer:=new()
	layer.name="Habitat"
	layer.host=hub
	layer.world=hub.world
	layer.north=hub.world.north
	layer.actor=hub.player as PlayerController
	layer.process_physics_priority=7
	layer.set_physics_process(layer.actor!=null)
	hub.world.add_child(layer)
	layer._setup()
	return layer

func _setup()->void:
	var start:=Time.get_ticks_msec()
	meadow.seed=536685
	meadow.frequency=.078
	meadow.fractal_octaves=3
	grove.seed=724235
	grove.frequency=.027
	grove.fractal_octaves=2
	var region:=world.get_node_or_null("SouthernMeadow") as South
	var standalone:=not region
	if standalone:
		region=South.new()
		region._exclusions(world)
	for r in STOP:region._rect(r,1.1)
	# Preserve the planted rice rows in cropland.gd; allow verge flowers in
	# the two-metre gaps, with the double opening kept for the central lane.
	for j in 15:
		if j==8:
			region._rect(Rect2(-1433.9,-1091.5,11.6,207.),0.)
			region._rect(Rect2(-1412.75,-1091.5,11.5,207.),0.)
		else:region._rect(Rect2(-1706.+j*34.,-1091.5,32.,207.),0.)
	south_mask=region.raster
	hill_samples=South.heights()
	if standalone:region.free()
	else:
		for strip in region.get_children():motion.bind(strip.multimesh.mesh.surface_get_material(0))
	var verge:=world.get_node_or_null("Verge")
	if verge:
		for mat in verge.mats:motion.bind(mat)
	_index()
	_materials()
	_apply_cuts()
	_refine_rice_and_reeds()
	_field_beds()
	var scrub:=world.get_node_or_null("NorthernUnderstory") as Scrub
	if scrub:
		_reserves=scrub._reserve
		scrub.child_entered_tree.connect(_patch_understory)
		for tile in scrub.get_children():_patch_understory(tile)
	call_deferred("_ready_garden")
	print("[Habitat] ",trees.size()," wooded cells, ",forms.size()," plants, ",opacity.size()," opacity maps · ",Time.get_ticks_msec()-start," ms")

func _index()->void:
	var f:=FileAccess.open("res://assets/habitat_trees.bin",FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="HBT2" or f.get_32()!=MAP.x or f.get_32()!=MAP.y:
		push_error("Habitat index not found")
		return
	var count:=f.get_32()
	coverage=f.get_buffer(MAP.x*MAP.y/8)
	for i in count:
		var pos:=f.get_buffer(8).to_int32_array()
		var size:=f.get_32()
		trees[Vector2i(pos[0],pos[1])]=f.get_buffer(size*12).to_vector3_array()
	f.close()
	north_mask=FileAccess.get_file_as_bytes("res://assets/habitat_north.bin")
	var input:=FileAccess.open("res://assets/forest.bin",FileAccess.READ)
	input.get_32()
	var n:=input.get_32()
	var trunks:=input.get_buffer(n*32).to_float32_array()
	input.close()
	for i in n:
		var v:=Vector3(trunks[i*8],trunks[i*8+2],trunks[i*8+4]*9.)
		var key:=Vector2i(floori(v.x/STEP),floori(v.y/STEP))
		if not poles.has(key):poles[key]=PackedVector3Array()
		var a:PackedVector3Array=poles[key]
		a.append(v)
		poles[key]=a

func move_stem(source:Vector2,target:Vector2)->void:
	# Only the handful of physically shifted trees need new locations for
	# the rooted fern, litter and stump clusters. Wind and shade stay shared.
	var cell:=Vector2i((source/STEP).floor())
	if not trees.has(cell):return
	var batch:PackedVector3Array=trees[cell]
	for j in batch.size():
		if source.distance_squared_to(Vector2(batch[j].x,batch[j].y))>.0004:continue
		var trunk:=Vector3(target.x,target.y,batch[j].z)
		batch.remove_at(j)
		trees[cell]=batch
		var next:=Vector2i((target/STEP).floor())
		var destination:PackedVector3Array=trees.get(next,PackedVector3Array())
		destination.append(trunk)
		trees[next]=destination
		return

func _opacity(species:String)->Texture2D:
	if opacity.has(species):return opacity[species]
	var f:="res://assets/habitat_"+species+"_cut.bin"
	if not FileAccess.file_exists(f):return null
	var im:=Image.new()
	if im.load_png_from_buffer(FileAccess.get_file_as_bytes(f))!=OK:return null
	im.convert(Image.FORMAT_R8)
	im.generate_mipmaps()
	var tex:=ImageTexture.create_from_image(im)
	opacity[species]=tex
	return tex

func _scan_mat(species:String,source:StandardMaterial3D,box:AABB,reach:float,dormant:bool,stable:=false)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=HerbShader
	mat.set_shader_parameter("leaf_tex",source.albedo_texture)
	if source.normal_texture:
		mat.set_shader_parameter("normals",source.normal_texture)
		mat.set_shader_parameter("veins",true)
	var cut:=_opacity(species)
	if cut:
		mat.set_shader_parameter("cutout",true)
		mat.set_shader_parameter("silhouette",cut)
	mat.set_shader_parameter("reach",reach)
	mat.set_shader_parameter("scale_y",1./maxf(.04,box.size.y))
	mat.set_shader_parameter("bottom",box.position.y)
	if _last_eye.is_finite():mat.set_shader_parameter("eye",_last_eye)
	mat.set_shader_parameter("wet",1. if _weather>=2 else 0.)
	mat.set_shader_parameter("season",1. if _weather==1 else 0.)
	mat.set_shader_parameter("stable",stable)
	mat.set_shader_parameter("dormant",dormant)
	mat.set_shader_parameter("bend",.017 if species!="shrub_02" else .028)
	if not dormant:
		mat.set_shader_parameter("flexibility",.408 if species=="shrub_02" else (.637 if species=="fern_02" else .847))
		motion.bind(mat)
	mats.append(mat)
	return mat

func _materials()->void:
	for i in FORMS.size():
		var species:String=FORMS[i][0]
		var reach:float=FORMS[i][1]
		var mat:ShaderMaterial
		var mesh:Mesh
		var size:=1.
		var offset:=Vector3.ZERO
		if i==LITTER:
			mat=ShaderMaterial.new()
			mat.shader=FloorShader
			mesh=FloorPatch.new().build()
			mats.append(mat)
		elif i==MARSH:
			mat=_panicle_material(Panicle.CATTAIL)
			mesh=Panicle.new().build(Panicle.CATTAIL,mat)
		elif i<=WHITE:
			mesh=Plants.new().mesh(i)
			mat=ShaderMaterial.new()
			if i==WHITE:
				mat.shader=WingShader
				wing=mat
			else:
				mat.shader=HerbShader
				mat.set_shader_parameter("blades",true)
				mat.set_shader_parameter("reach",reach)
				mat.set_shader_parameter("bend",.043 if i==BLOSSOM else .077)
			motion.bind(mat)
			mats.append(mat)
		else:
			var path:="res://assets/"+("detail/" if i in [FERN,GOLD,STONE] else "habitat_plants/")+species+".glb"
			var src:Node3D=load(path).instantiate()
			var parts:=src.find_children("*","MeshInstance3D",true,false)
			if src is MeshInstance3D:parts.append(src)
			parts.sort_custom(func(a,b):return a.mesh.surface_get_array_index_len(0)<b.mesh.surface_get_array_index_len(0))
			var ix:=1 if i==NETTLE else (2 if i==DANDELION else 0)
			mesh=parts[mini(ix,parts.size()-1)].mesh
			var box:=mesh.get_aabb()
			size=maxf(box.size.x,box.size.z)
			offset=box.get_center()
			offset.y=box.position.y
			if i==STONE:offset.y+=box.size.y*.37
			if i==STUMP:offset.y+=box.size.y*.32
			mat=_scan_mat(species,mesh.surface_get_material(0),box,reach,i in [STUMP,STONE,FALLEN,ROOT])
			src.free()
		forms.append([mesh,mat,size,offset,reach])

func _panicle_material(kind:int)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=SeedShader
	mat.set_shader_parameter("habitat",kind)
	motion.bind(mat)
	mats.append(mat)
	return mat

func _at_pier(p:Vector3)->bool:
	var q:=Vector2(p.x,p.z)
	return South.PIERS[0].has_point(q) or South.PIERS[1].has_point(q)

func _by_pier(area:Rect2)->bool:
	return South.PIERS[0].intersects(area) or South.PIERS[1].intersects(area)

func _clear_landing(mi:MultiMeshInstance3D,reed:bool)->int:
	# Each batch contains a single 57 or 65 m tile. Remove only roots under
	# a landing, retaining the other exact poses, colours and shoreline.
	var mm:=mi.multimesh
	if mm.instance_count==0:return 0
	var tx:=mi.global_transform
	var bounds:=tx*mm.get_aabb()
	if bounds.has_volume():
		var area:=Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)
		if not _by_pier(area):return 0
	var local:=AABB() if reed else mm.mesh.get_aabb()
	var n:=0
	for i in mm.instance_count:
		var pose:=mm.get_instance_transform(i)
		var xf:=tx*pose
		if reed:
			if _at_pier(xf.origin):continue
		else:
			# Survey rocks have off-centre pivots. Use the transformed
			# footprint, including the portions overhanging the ramp.
			var box:=xf*local
			if _by_pier(Rect2(box.position.x,box.position.z,box.size.x,box.size.z)):continue
		if n!=i:
			mm.set_instance_transform(n,pose)
			if mm.use_colors:mm.set_instance_color(n,mm.get_instance_color(i))
			if mm.use_custom_data:mm.set_instance_custom_data(n,mm.get_instance_custom_data(i))
		n+=1
	if n!=mm.instance_count:mm.visible_instance_count=n
	return mm.instance_count-n

func _refine_rice_and_reeds()->void:
	# Replace the shared patch mesh on cropland and river tiles. Leave the
	# original planting transforms and distance bounds intact elsewhere.
	var root:=world.get_node_or_null("Props")
	if not root:return
	var patches:={}
	var counts:=[0,0,0]
	var cleared:=0
	var botanical:=root.get_node_or_null("BotanicalDetails")
	if botanical:
		for item in botanical.get_children():
			if item is MultiMeshInstance3D and item.visibility_range_end==235.:
				cleared+=_clear_landing(item,false)
	for mi in root.get_children():
		if not mi is MultiMeshInstance3D or not mi.multimesh:continue
		if mi.visibility_range_end not in [113.,141.]:continue
		var mm:MultiMesh=mi.multimesh
		var src:=mm.mesh
		if not src:continue
		var kind:=-1
		if mi.visibility_range_end==113. and mm.use_colors and src.get_surface_count()==1:
			if src.surface_get_array_len(0)==756 and src.surface_get_material(0) is ShaderMaterial:kind=Panicle.RICE
		elif mi.visibility_range_end==141. and not mm.use_colors and src.get_surface_count() in [3,4]:
			var tris:=0
			for j in src.get_surface_count():tris+=src.surface_get_array_len(j)/3
			if tris==231:kind=Panicle.DRY if src.get_surface_count()==3 else Panicle.GREEN
		if kind<0:continue
		if not patches.has(kind):patches[kind]=Panicle.new().build(kind,_panicle_material(kind))
		mm.mesh=patches[kind]
		if kind!=Panicle.RICE:cleared+=_clear_landing(mi,true)
		mi.extra_cull_margin=.27
		mi.lod_bias=.681
		counts[kind]+=1
	print("[Habitat] rice, green and dry reed patches ",counts,", cleared at landings ",cleared)

func _matching_material(mesh:Mesh)->ShaderMaterial:
	if stable_materials.has(mesh):return stable_materials[mesh]
	if not mesh or mesh.get_surface_count()!=1:return null
	var std:=mesh.surface_get_material(0) as StandardMaterial3D
	if not std or not std.albedo_texture:return null
	var label:=std.albedo_texture.resource_path
	for species in ["fern_02","grass_medium_02","flower_heliophila","shrub_02","dandelion_01","periwinkle_plant","nettle_plant"]:
		if species in label and _opacity(species):
			var mat:=_scan_mat(species,std,mesh.get_aabb(),90.,false,true)
			stable_materials[mesh]=mat
			return mat
	return null

func apply_to(mi:MeshInstance3D)->void:
	if mi and mi.mesh and mi.mesh.get_surface_count()==1 and not mi.material_override and not mi.get_surface_override_material(0):
		var mat:=_matching_material(mi.mesh)
		if mat:mi.material_override=mat

func _ready_garden()->void:
	if not host is Node or not is_instance_valid(host):return
	for mi in host.find_children("*","MeshInstance3D",true,false):
		if mi.mesh and mi.mesh.get_surface_count()>0:apply_to(mi)

func _apply_cuts()->void:
	# Existing dense fern, grass and cornflower strips use the very same models.
	# Override their surface on individual instances, keeping the shared models intact.
	var node:=world.get_node_or_null("Props/BotanicalDetails")
	if not node:return
	var count:=_patch_understory(node)
	print("[Habitat] cutouts restored on ",count," older batches")

func _patch_understory(node:Node)->int:
	var count:=0
	for child in node.get_children():
		if not child is MultiMeshInstance3D or child.material_override:continue
		var mesh:Mesh=child.multimesh.mesh
		var mat:=_matching_material(mesh)
		if mat:
			child.material_override=mat
			count+=1
	return count

func _sync(eye:Vector3)->void:
	if world.weather!=_weather:
		_weather=world.weather
		for mat in mats:
			if mat==wing:continue
			mat.set_shader_parameter("wet",1. if _weather>=2 else 0.)
			mat.set_shader_parameter("season",1. if _weather==1 else 0.)
	if _last_eye.distance_squared_to(eye)>.0036:
		_last_eye=eye
		for mat in mats:mat.set_shader_parameter("eye",eye)
	var hour:float=host.main.daylight.hour
	var light:=smoothstep(5.65,7.,hour)*(1.-smoothstep(17.,18.24,hour)) if _weather!=3 else 0.
	if absf(light-_day)>.005:
		_day=light
		wing.set_shader_parameter("day",light)

func _field_beds()->void:
	# Crop material goes only on planted rows, leaving the paths, culverts
	# and fences intact. Tiling is continuous between the adjoining strips.
	var mud:=StandardMaterial3D.new()
	mud.albedo_texture=preload("res://assets/yard/brown_mud_leaves_01_Diffuse.jpg")
	mud.albedo_color=Color(.587,.538,.423)
	mud.roughness=.613
	mud.metallic_specular=.16
	mud.normal_enabled=true
	mud.normal_texture=preload("res://assets/yard/brown_mud_leaves_01_nor_gl.jpg")
	mud.normal_scale=.68
	mud.uv1_triplanar=true
	mud.uv1_world_triplanar=true
	mud.uv1_scale=Vector3.ONE*.314
	for i in 15:
		var beds:=[[-1690.+i*34.,32.]]
		if i==8:beds=[[-1428.1,11.6],[-1407.,11.5]]
		for row in beds:
			var earth:=MeshInstance3D.new()
			var model:=PlaneMesh.new()
			model.size=Vector2(row[1]-.014,206.99)
			model.material=mud
			earth.mesh=model
			earth.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			earth.position=Vector3(row[0],.061,-988.)
			earth.visibility_range_end=214.
			earth.name="Soil"+str(i)
			add_child(earth)

func _irrigation_edge(corner:Vector2)->void:
	if corner.y> -884.5 or corner.y+STEP< -1091.5:return
	for bank in [-1422.255,-1412.719]:
		if bank<corner.x or bank>=corner.x+STEP:continue
		var face:float=1. if bank< -1417. else -1.
		for i in 102:
			var z:=corner.y+STEP*float(i)/102.
			if z< -1091.36 or z> -884.62:continue
			var slope:=.53+.298*sin(z*.671+bank)+.142*sin(z*2.739)
			if rng.randf()>.326+.66*slope:continue
			var x:float=bank+face*rng.randf_range(-.182,.166)
			var where:=Vector3(x,.053,z+rng.randf_range(-.05,.05))
			var kind:=MARSH if i%11!=0 else TALL
			if i%27==1:kind=BLOSSOM
			var plant:Array=forms[kind]
			var size:float=rng.randf_range(.231,.584)/plant[2]
			var turn:=Basis(UP,rng.randf()*TAU)
			turn=turn.scaled_local(Vector3(size,size*(.62+slope*.64),size))
			var shade:=Color(rng.randf_range(.566,.874),rng.randf(),.854,1.)
			_bucket[kind].append([Transform3D(turn,where-turn*plant[3]),shade])

func _rice(p:Vector2)->bool:
	if not FIELD.has_point(p):return false
	# The two short central beds have an open lane, ditches and fences.
	if p.x>=-1434. and p.x< -1400.:
		return (p.x> -1433.9 and p.x< -1422.3) or (p.x> -1412.75 and p.x< -1401.25)
	return fposmod(p.x+1706.,34.)<32.

func _field_whites(corner:Vector2)->void:
	if not FIELD.intersects(Rect2(corner,Vector2.ONE*STEP)):return
	if rng.randf()>.684:return
	var p:=corner+Vector2(rng.randf_range(2.,14.),rng.randf_range(2.,14.))
	if not _rice(p):return
	var n:=2 if rng.randf()<.161 else 1
	for i in n:
		var q:=p+Vector2.from_angle(rng.randf()*TAU)*.416*i
		if not _rice(q):continue
		var xf:=Transform3D(Basis(UP,rng.randf()*TAU),Vector3(q.x,rng.randf_range(1.053,1.239),q.y))
		_bucket[WHITE].append([xf,Color(rng.randf(),0.,1.,1.)])

func _natural_soil(foot:Vector3)->bool:
	if _at_pier(foot):return false
	var p:=Vector2(foot.x,foot.z)
	if _rice(p):return absf(foot.y)<.198
	return _ground(p,.032) and absf(foot.y-_height)<.216

func _physics_process(dt:float)->void:
	if not is_instance_valid(actor) or not world.is_visible_in_tree() or actor.flying or actor.frozen or actor.balcony or not actor.camera.current:
		motion.reset()
		return
	var foot:=actor.global_position
	if host is Node and (host.seated or not host.zone_at(foot+UP*.73).is_empty()):
		motion.reset()
		return
	motion.advance(foot,actor.is_on_floor() and _natural_soil(foot),actor.riding,dt)

func _process(_dt:float)->void:
	motion.flush()
	var cam:=get_viewport().get_camera_3d()
	if not cam or not world.is_visible_in_tree():return
	var eye:=cam.global_position
	_sync(eye)
	var at:=Vector2(eye.x,eye.z)
	var y:float=north.height(eye.x,eye.z) if eye.z< -2620. else Hill.height(eye.x,eye.z)
	if world.west and world.west.AREA.has_point(at):y=world.west.height(at.x,at.y)
	var enable:=absf(eye.y-y)<36. and at.y<476. and at.y> -11320. and at.x> -7678. and at.x<515.
	if visible!=enable:visible=enable
	if not enable:return
	var key:=Vector2i((at/STEP).floor())
	if center!=key:
		center=key
		pending.clear()
		for k:Vector2i in tiles.keys():
			if (k-key).length_squared()>10:
				if tiles[k]:tiles[k].queue_free()
				tiles.erase(k)
		for i in range(-2,3):
			for j in range(-2,3):
				var idx:=key+Vector2i(i,j)
				if not tiles.has(idx):pending.append(idx)
		pending.sort_custom(func(a:Vector2i,b:Vector2i):
			var p:=at/STEP-Vector2.ONE*.5
			return p.distance_squared_to(Vector2(a))<p.distance_squared_to(Vector2(b)))
	if pending.is_empty():return
	var end:=Time.get_ticks_usec()+1380
	for _j in 4:
		if pending.is_empty():break
		var k:Vector2i=pending.pop_front()
		tiles[k]=_populate(k)
		if Time.get_ticks_usec()>=end:break

func _ground(p:Vector2,r:float)->bool:
	_height=0.
	_slope=.0
	_normal=UP
	_mountain=false
	if p.y< -2620.:
		if north.valley_clear(p):return false
		if p.y> -2625. or p.y< -11320. or p.x< -7674. or p.x>505.:return false
		var q:Vector2=(p-north.ORIGIN)*.5
		var bit:=roundi(q.y)*4097+roundi(q.x)
		if (bit>>3)>=north_mask.size() or north_mask[bit>>3]&(1<<(bit&7)):return false
		if north.road_distance(p.x,p.y)<7.36+r:return false
		if p.y< -9482. and Scrub.CLEAR[0].grow(24.).has_point(p):return false
		if not _reserves.is_empty():
			var area:=Vector2i((p/Scrub.CELL).floor())
			if _reserves.has(area):
				for rect:Rect2 in _reserves[area]:
					if rect.has_point(p):return false
		var g:=q*.5
		var a:=Vector2i(g.floor())
		var uv:=g-Vector2(a)
		var off:=(a.y*2049+a.x)*4
		var h0:float=north.grid.decode_u16(off)/128.
		var hx:float=north.grid.decode_u16(off+4)/128.
		var hz:float=north.grid.decode_u16(off+8196)/128.
		var hh:float=north.grid.decode_u16(off+8200)/128.
		var corner:=hh-hx-hz+h0
		# PlaneMesh joins (0, 1) to (1, 0). Sample its actual triangle,
		# keeping the plant base on the rendered face even on sharp ridges.
		var diagonal:=uv.x+uv.y-1.
		_height=h0+(hx-h0)*uv.x+(hz-h0)*uv.y+corner*maxf(.0,diagonal)
		var dx:float=hx-h0+(corner if diagonal>.0 else 0.)
		var dz:float=hz-h0+(corner if diagonal>.0 else 0.)
		_slope=Vector2(dx,dz).length()*.25
		_normal=Vector3(-dx,4.,-dz).normalized()
		_mountain=true
		return _slope<.61
	if world.west and world.west.AREA.has_point(p):
		if not world.west.plantable(p,r):return false
		_height=world.west.height(p.x,p.y)
		var dx:float=world.west.height(p.x+.5,p.y)-world.west.height(p.x-.5,p.y)
		var dz:float=world.west.height(p.x,p.y+.5)-world.west.height(p.x,p.y-.5)
		_slope=Vector2(dx,dz).length()
		_normal=Vector3(-dx,1.,-dz).normalized()
		_mountain=true
		return _slope<.77
	var at:=Vector2i((p-South.CORNER).floor())
	if at.x<0 or at.y<0 or at.x>=South.GRID.x or at.y>=South.GRID.y:return false
	if south_mask.get_pixel(at.x,at.y).r>.5:return false
	if not coverage.is_empty():
		var sub:=Vector2i(((p-CORNER)*2.).round())
		var offset:=sub.y*MAP.x+sub.x
		if coverage[offset>>3]&(1<<(offset&7)):return false
		if r>.56:
			# A wide bush can otherwise overhang a narrow path or house step.
			for neighbor:int in [offset-1,offset+1,offset-MAP.x,offset+MAP.x]:
				if coverage[neighbor>>3]&(1<<(neighbor&7)):return false
	if p.x< -1148. and p.y> -382. and p.y<430.:
		if Hill.path_distance(p.x,p.y)<2.32+r:return false
		if p.x< -1790.:return true
		# One lookup gives both height and the two local ground tangents.
		var uv:=(p+Vector2(1790.,382.))*2.
		var pos:=Vector2i(uv.floor()).min(South.HILL_GRID-Vector2i(2,2))
		uv-=Vector2(pos)
		var row:=South.HILL_GRID.x*2
		var ix:=pos.x*2+pos.y*row
		var u0:=hill_samples.decode_u16(ix)/512.
		var u1:=hill_samples.decode_u16(ix+2)/512.
		var v0:=hill_samples.decode_u16(ix+row)/512.
		var v1:=hill_samples.decode_u16(ix+row+2)/512.
		_height=lerpf(lerpf(u0,u1,uv.x),lerpf(v0,v1,uv.x),uv.y)
		var sx:=lerpf(u1-u0,v1-v0,uv.y)*2.
		var sz:=lerpf(v0-u0,v1-u1,uv.x)*2.
		_normal=Vector3(-sx,1.,-sz).normalized()
		_slope=Vector2(sx,sz).length()
		_mountain=true
		if _slope>.663:return false
	return true

func _damp(p:Vector2)->bool:
	if p.y< -2034. and p.y> -2420.:
		var y:=River._river_at(p.x)
		if minf(absf(p.y-y.y),absf(p.y-y.x))<8.94:return true
	if p.y< -2620.:return false
	for w in nearby_water:
		var r:Vector2=w.r
		var d:Vector2=(p-w.c).abs()
		if d.x>r.x+9. or d.y>r.y+9.:continue
		var offset:float=((d/r).length()-1.)*minf(r.x,r.y)
		if offset>-.1 and offset<7.05:return true
	return false

func _emit(kind:int,p:Vector2,width:float,height_scale:=1.,shade:=1.)->void:
	if not _ground(p,width*.439):return
	var model:Array=forms[kind]
	var s:float=width/model[2]
	var height:=_height
	var rock:=kind in [STONE,STUMP,ROOT,FALLEN]
	var turn:=Basis(UP,rng.randf_range(-PI,PI))
	if _slope>.024:
		if _slope>.49 and not rock and kind not in [BRUSH,TALL]:return
		if kind in [STUMP,ROOT,FALLEN] and _slope>.33:return
		var incline:=1. if kind not in [BRUSH,STUMP] else .48
		turn=Basis(Quaternion(UP,UP.lerp(_normal,incline).normalized()))*turn
	var b:=turn.scaled_local(Vector3(s,s*height_scale,s))
	if kind==WHITE:
		height+=.431*width
	else:
		height-=minf(.031,width*.036)+width*minf(.084,_slope*.138)
		if rock:height-=width*(.015 if kind==STONE else .003)
	var pos:=Vector3(p.x,height,p.y)
	var xf:=Transform3D(b,pos-b*model[3])
	var variation:=Color(rng.randf_range(.732,1.041),rng.randf(),shade,1.)
	if kind==WHITE:
		variation.r=rng.randf()
		variation.a=.431*width
	_bucket[kind].append([xf,variation])

func _crowns(key:Vector2i)->void:
	# Collect the trees which cast shade into this cell, including those
	# across a tile seam. Store inverse squared spread for cheap point tests.
	_canopy.clear()
	var region:=poles if key.y*STEP< -2620. else trees
	var lower:=Vector2(key)*STEP
	var upper:=lower+Vector2.ONE*STEP
	for u in range(-1,2):
		for v in range(-1,2):
			var k:=key+Vector2i(u,v)
			if not region.has(k):continue
			var trunks:PackedVector3Array=region[k]
			for t in trunks:
				var r:=clampf(t.z*.348+1.87,2.62,7.91)
				var p:=Vector2(t.x,t.y)
				if p.distance_squared_to(p.clamp(lower,upper))<r*r:
					_canopy.append(Vector3(t.x,t.y,1./(r*r)))

func _shade(p:Vector2)->float:
	# The nearest crown gives a direction for the woodland edge. Where
	# multiple crowns overlap, lower light also suppresses sun-loving herbs.
	var strongest:=0.
	var nearby:=0.
	for t in _canopy:
		var dx:=p.x-t.x
		var dz:=p.y-t.y
		var a:=1.-(dx*dx+dz*dz)*t.z
		if a<=.0:continue
		nearby+=a
		if a>strongest:
			strongest=a
			_outwards=Vector2(dx,dz)
	if strongest>0.:_outwards=_outwards.normalized()
	return minf(1.,strongest+.253*(nearby-strongest))

func _windrow(p:Vector2,angle:float,span:float,seed:float)->void:
	# A low crescent at the toe of the trunk; keep its down-slope end
	# aligned with the supporting triangle rather than above the surface.
	var q:=p+Vector2.from_angle(angle)*span*.517
	if not _ground(q,span*.48) or _slope>.316:return
	var turn:=Basis(Quaternion(UP,_normal))*Basis(UP,-angle+PI*.5+seed-.5)
	var scale0:=span*(1.-.96*_slope)
	var b:=turn.scaled_local(Vector3(scale0,scale0,scale0))
	var at:=Vector3(q.x,_height-.003-.033*_slope,q.y)
	_bucket[LITTER].append([Transform3D(b,at),Color(1.,seed,.855,1.)])

func _treebase(key:Vector2i)->void:
	var list:PackedVector3Array=trees.get(key,poles.get(key,PackedVector3Array()))
	var dense:=list.size()>=7
	for tree in list:
		var p:=Vector2(tree.x,tree.y)
		if not _ground(p,.59):continue
		var vigor:=clampf(tree.z*.087,.55,1.3)
		var draw:=rng.randf()
		if draw<.12:continue
		var n:=rng.randi_range(1,3) if dense else rng.randi_range(2,5)
		# Groups grow round the base on one side rather than in concentric rings.
		var angle:=rng.randf()*TAU
		var spread:=rng.randf_range(.53,1.42)
		for j in n:
			var az:=angle+spread*j+rng.randf_range(-.36,.36)
			var d:=Vector2.from_angle(az)
			var q:=p+d*rng.randf_range(.32,1.329)*vigor
			var species:=FERN if j==0 or (j%2==1 and draw<.432) else TALL
			var width:=rng.randf_range(.433,1.073)*vigor
			_emit(species,q,width,.79 if species==FERN else .554,.777)
		if draw>.504:
			var seed0:=fposmod(tree.x*.397+tree.y*.193,1.)
			_windrow(p,angle+2.42,clampf(vigor*.921,.642,1.103),seed0)
		if _tree_limit<1 and draw<.185:
			_emit(ROOT,p,vigor*rng.randf_range(1.143,1.713),.94,.829)
			_tree_limit+=1
		elif draw<.317:
			_emit(FALLEN,p+Vector2.from_angle(angle)*.51,rng.randf_range(.624,1.379),1.,.764)
		elif draw>.89:
			_emit(BRUSH,p+Vector2.from_angle(angle)*1.06,rng.randf_range(.69,1.38),.915,.834)
		elif draw>.78:
			_emit(NETTLE,p+Vector2.from_angle(angle)*.867,.296,.967,.82)

func _undergrowth(p:Vector2,draw:float,sector:float,scale:float)->void:
	# Compact, cool ferns under the canopy. Leave gaps of bare leaf litter.
	if _mountain and _tree_limit==0 and draw<.045 and _slope<.232:
		_emit(STUMP,p,rng.randf_range(.96,1.411),1.249,.944)
		_tree_limit+=1
	elif draw<.064 and _slope<.203:
		_emit(FALLEN,p,rng.randf_range(.551,1.244),.959,.828)
	elif draw<.182 and sector>=-.14:
		_emit(BRUSH,p,rng.randf_range(.679,1.188)*scale,.776,.824)
	elif draw>.864 and _slope>.141:
		_emit(STONE,p,rng.randf_range(.53,1.082),.789,.84)
	for j in rng.randi_range(2,4):
		var q:=p+Vector2.from_angle(draw*TAU+j*2.43)*rng.randf_range(.21,1.16)
		if j==1 and sector<-.208:
			_emit(NETTLE,q,rng.randf_range(.153,.351)*scale,.891,.814)
		elif j==0 or (j==2 and sector>-.08):
			_emit(FERN,q,rng.randf_range(.453,1.061)*scale,.771,.864)
		else:
			_emit(TALL,q,rng.randf_range(.452,.881)*scale,.533,.727)

func _fringe(p:Vector2,light:float,sector:float,draw:float,scale:float)->void:
	# Follow the tree line: grouped shrubs slope down to an irregular ribbon
	# of flowers on the sunny side, not a ring of equal-height plants.
	var out:=_outwards
	var along:=out.orthogonal()
	var side:=1. if sector>0. else -1.
	var tall:=draw<.43+.24*sector
	if tall:
		var w:=rng.randf_range(.891,1.741)*scale
		var toe:=p-out*rng.randf_range(.362,.661)
		_emit(BRUSH,toe,w,rng.randf_range(.733,1.012),.929)
		if draw<.103:
			_emit(BRUSH,toe+along*w*.61*side,w*.583,.861,.919)
		else:
			_emit(FERN,toe+along*w*.432*side,w*.561,.741,.921)
	elif draw>.821 and sector<.02:
		_emit(STONE,p-out*.251,rng.randf_range(.559,1.145),.683)
	# Nearby pockets share their flower palette and vary gradually in size.
	var palette:=grove.get_noise_2d(p.y*2.021+614.,p.x*2.021-122.)
	var bloom:=light>-.312 and draw>.237
	var n:=rng.randi_range(4,7) if bloom else rng.randi_range(2,4)
	var length:=rng.randf_range(1.62,3.91)
	var line:=p+out*(.49 if tall else .08)
	for j in n:
		var t:=(j+rng.randf())/n-.5
		var drift:=rng.randf_range(-.489,.591)+t*t*length*.642
		var q:=line+along*t*length+out*drift
		var w:=clampf(1.-absf(t)*.617,.632,1.)*rng.randf_range(.701,1.209)*scale
		if not bloom or j%4==3:
			_emit(TALL,q,w,rng.randf_range(.589,.933),.94)
		elif j==1 and palette<-.213:
			_emit(VIOLET,q,w*.284,.838,.952)
		elif palette>.154:
			_emit(GOLD,q,w*.618,.916)
		else:
			_emit(BLOSSOM,q,w,rng.randf_range(.81,1.31))
	if bloom and draw>.849 and light>.216:_emit(WHITE,p+out*.315,scale)

func _cluster(p:Vector2,density:float,sector:float,damp:bool,shelter:float)->void:
	var hill:=_mountain
	var rocks:=_slope>.29 or (hill and sector<-.245)
	var choice:=rng.randf()
	var village:=p.x> -1047. and p.y> -1213.
	var scale:=.721 if village else 1.
	var flowers:=not rocks and density>.0 and choice>.27
	if damp:
		for i in rng.randi_range(3,6):
			var q:=p+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.03,1.83)
			var kind:=MARSH if i%3==1 else (FERN if i%3==0 else TALL)
			_emit(kind,q,rng.randf_range(.643,1.116)*scale,rng.randf_range(.67,.942),.922)
		if choice<.349:_emit(STONE,p,rng.randf_range(.655,1.341),.763)
		return
	if shelter>.738 and _slope<.381:
		_undergrowth(p,choice,sector,scale)
		return
	if shelter>.084 and shelter<=.738 and _slope<.31:
		_fringe(p,density,sector,choice,scale)
		return
	if rocks:
		if choice<.48:_emit(STONE,p,rng.randf_range(.575,1.247),rng.randf_range(.59,.88))
		for j in rng.randi_range(3,6):
			var q:=p+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.21,1.423)
			_emit(FERN if j%2==1 else TALL,q,rng.randf_range(.464,.882),.84)
		return
	if hill and not _canopy.is_empty() and sector>.239 and choice<.17 and _tree_limit==0:
		_emit(STUMP,p,rng.randf_range(1.08,1.537),1.27)
		_tree_limit+=1
	elif choice<.293:
		if sector>-.114 or hill:
			_emit(BRUSH,p,rng.randf_range(.722,1.773)*scale,rng.randf_range(.76,1.09))
		elif choice<.06:_emit(FALLEN,p,rng.randf_range(.74,1.18))
	var n:=rng.randi_range(3,7) if flowers else rng.randi_range(2,5)
	var hue:=clampf(.53+grove.get_noise_2d(p.y*2.021+614.,p.x*2.021-122.)*.732+rng.randf_range(-.118,.118),.0,1.)
	var extent:=rng.randf_range(.661,2.421)
	for i in n:
		var dir:=Vector2.from_angle(i*2.3999+density*4.)
		var q:=p+dir*sqrt((i+.1)/n)*extent*rng.randf_range(.758,1.126)
		var size:=rng.randf_range(.609,1.131)*scale
		var kind:=TALL
		if flowers:
			kind=BLOSSOM if hue>.311 else GOLD
			if i==0 and hue>.665:
				kind=VIOLET
				size*=.28
			elif i==1 and hue<.626:
				kind=DANDELION
				size*=.45
			elif i%3==2:kind=TALL
			elif kind==GOLD:size*=.604
		elif i==1 and choice<.44:
			kind=FERN if hue<.638 else NETTLE
			if kind==NETTLE:size*=.314
		_emit(kind,q,size,rng.randf_range(.803,1.137))
	if flowers and hue>.817 and choice>.642:_emit(WHITE,p,scale)

func _populate(key:Vector2i)->Node3D:
	var corner:=Vector2(key)*STEP
	if corner.y< -11336.:return null
	nearby_water.clear()
	var area:=Rect2(corner,Vector2.ONE*STEP).grow(9.)
	if corner.y> -2621.:
		for w in world.map_data.waters:
			var rv:Vector2=w.r
			if area.intersects(Rect2(w.c-rv,rv*2.)):nearby_water.append(w)
	_bucket.clear()
	for i in forms.size():_bucket.append([])
	_tree_limit=0
	rng.seed=497711+key.x*27479+key.y*46327
	_treebase(key)
	_crowns(key)
	for i in 6:
		for j in 6:
			var p:=corner+(Vector2(i,j)+Vector2(rng.randf(),rng.randf()))*(STEP/6.)
			if not _ground(p,.52):continue
			var d:=meadow.get_noise_2dv(p)
			var sector:=grove.get_noise_2dv(p)
			var prob:=.397+.724*d+.284*sector+(.247 if _mountain else .0)
			var damp:=_damp(p)
			var shelter:=_shade(p) if not damp and not _canopy.is_empty() else 0.
			if shelter>.738:prob*=.749
			elif shelter>.084:prob+=.128
			if rng.randf()>prob and not damp:continue
			_cluster(p,d,sector,damp,shelter)
	_field_whites(corner)
	_irrigation_edge(corner)
	if _by_pier(area):
		for kind in forms.size():
			var col:Array=_bucket[kind]
			var pivot:Vector3=forms[kind][3]
			for j in range(col.size()-1,-1,-1):
				if _at_pier(col[j][0]*pivot):col.remove_at(j)
	var root:Node3D
	for kind in forms.size():
		var batch:Array=_bucket[kind]
		if batch.is_empty():continue
		if not root:root=Node3D.new()
		var model:Array=forms[kind]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=model[0]
		mm.use_custom_data=true
		mm.instance_count=batch.size()
		for j in batch.size():
			mm.set_instance_transform(j,batch[j][0])
			mm.set_instance_custom_data(j,batch[j][1])
		var mi:=MultiMeshInstance3D.new()
		mi.name=FORMS[kind][0]
		mi.multimesh=mm
		mi.material_override=model[1]
		mi.visibility_range_end=float(model[4])+12.
		mi.visibility_range_end_margin=2.
		mi.lod_bias=.616
		mi.extra_cull_margin=1.73 if kind==WHITE else (.692 if kind in [BRUSH,TALL,MARSH] else .32)
		mi.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		if kind not in [BRUSH,MARSH,STONE,STUMP,TALL]:mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	if root:add_child(root)
	return root

