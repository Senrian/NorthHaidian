extends Node3D
## Present-day Yuanmingyuan: Dashuifa, Yuanying Guan and Guanshuifa.
## Meshes and collision planes share one local datum. The original street
## scene supplies the flat ground, nearby trees and the east-west park path.
const ORIGIN:=Vector3(-296.,0.,-63.)
const DATA:="res://scripts/ymy_stone.bin"
const Blade=preload("res://scripts/southern_grass.gd")
const Grass=preload("res://shaders/habitat_islet_grass.gdshader")
const Stone=preload("res://scripts/ymy_stone.gdshader")
const VIEWS:=[
	["view_ymy_screen","从观水法望向大水法",Vector3(0.,1.24,21.617),3.22,
		Vector3(.051,1.628,23.527),Vector3(-.147,3.027,-1.623),31.7],
	["view_ymy_shell","仰看石龛背面的贝壳纹",Vector3(.0,1.837,-.768),3.78,
		Vector3(.315,3.357,-5.094),Vector3(.018,5.619,-.763),38.52],
	["view_ymy_vine","细看汉白玉柱上的葡萄藤",Vector3(-1.564,4.753,-10.527),2.86,
		Vector3(-.113,5.152,-9.302),Vector3(-1.498,5.662,-10.776),47.1]
]
var hub
var stone:=ShaderMaterial.new()
var grass:=ShaderMaterial.new()
var body:=StaticBody3D.new()
var rng:=RandomNumberGenerator.new()
var weather:=-1
var count:=0
var ground_note:=0.

func install(h)->void:
	var start:=Time.get_ticks_msec()
	hub=h
	name="YuanmingRuins"
	position=ORIGIN
	rng.seed=186006
	_surface()
	if not _load_stones():
		set_process(false)
		return
	_weeds()
	for v in VIEWS:
		hub.action(v[0],ORIGIN+v[2],v[3],v[1],_inspect.bind(v))
	_process(.0)
	print("[Yuanming] ",count," surfaces, ",body.get_child_count()," shapes, ",Time.get_ticks_msec()-start," ms")

func _inspect(v:Array)->String:
	hub.sit(ORIGIN+v[4],ORIGIN+v[5])
	hub.player.camera.fov=v[6]
	return ""

func _surface()->void:
	stone.shader=Stone
	for t in [["grain","surface/concrete_wall_004"],["grit","yard/gravel_floor_02"],["loam","yard/brown_mud_leaves_01"]]:
		stone.set_shader_parameter(t[0],load("res://assets/"+t[1]+"_Diffuse.jpg"))
		if t[0]!="loam":
			stone.set_shader_parameter(t[0]+"_n",load("res://assets/"+t[1]+"_nor_gl.jpg"))
	grass.shader=Grass
	grass.set_shader_parameter("sprays",Blade.fescue())

func _process(dt:float)->void:
	ground_note-=dt
	if ground_note>0.:return
	ground_note=.364
	if weather==hub.world.weather:return
	weather=hub.world.weather
	var wet:=1. if weather>=2 else .0
	var cold:=1. if weather==1 else .0
	stone.set_shader_parameter("wet",wet)
	stone.set_shader_parameter("autumn",cold)
	grass.set_shader_parameter("wet",wet)
	grass.set_shader_parameter("season",cold)

func _bytes(reader:StreamPeerBuffer,length:int)->PackedByteArray:
	return reader.get_data(length)[1]

func _load_stones(path:=DATA)->bool:
	var packed:=FileAccess.open(path,FileAccess.READ)
	if not packed or packed.get_buffer(4).get_string_from_ascii()!="YMR3":
		push_error("Yuanming sculpture data missing or incompatible")
		return false
	var expected:=packed.get_32()
	var compressed:=packed.get_buffer(packed.get_length()-8)
	packed.close()
	var reader:=StreamPeerBuffer.new()
	reader.data_array=compressed.decompress(expected,FileAccess.COMPRESSION_DEFLATE)
	if reader.get_available_bytes()!=expected:
		push_error("Yuanming sculpture data is incomplete")
		return false
	for i in reader.get_u32():
		var key:=_bytes(reader,reader.get_u32()).get_string_from_ascii()
		var switch_at:=reader.get_float()
		var reach:=reader.get_float()
		_section(reader,key,0.,switch_at)
		_section(reader,key+"Far",switch_at,reach)
	body.name="RuinsFootings"
	for i in reader.get_u32():
		var shape:=BoxShape3D.new()
		var pos:=Vector3(reader.get_float(),reader.get_float(),reader.get_float())
		shape.size=Vector3(reader.get_float(),reader.get_float(),reader.get_float())
		var yaw:=reader.get_float()
		var pitch:=reader.get_float()
		var part:=CollisionShape3D.new()
		part.shape=shape
		part.transform=Transform3D(Basis.from_euler(Vector3(pitch,yaw,0.)),pos)
		body.add_child(part)
	add_child(body)
	return reader.get_available_bytes()==0

func _section(reader:StreamPeerBuffer,key:String,start:float,end:float)->void:
	var verts:=reader.get_u32()
	var tris:=reader.get_u32()
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=_bytes(reader,verts*12).to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL]=_bytes(reader,verts*12).to_vector3_array()
	arrays[Mesh.ARRAY_TEX_UV]=_bytes(reader,verts*8).to_vector2_array()
	arrays[Mesh.ARRAY_TEX_UV2]=_bytes(reader,verts*8).to_vector2_array()
	arrays[Mesh.ARRAY_INDEX]=_bytes(reader,tris*12).to_int32_array()
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,stone)
	var stonework:=MeshInstance3D.new()
	stonework.name=key
	stonework.mesh=mesh
	stonework.visibility_range_begin=start
	stonework.visibility_range_end=end
	stonework.visibility_range_begin_margin=1.2 if start>0. else .0
	stonework.visibility_range_end_margin=1.2
	if start>0.:stonework.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stonework)
	count+=1

func _sprig(poses:Array,p:Vector3,width:float,tall:float)->void:
	var scale0:=Vector3(width,tall,width*rng.randf_range(.751,1.173))
	var spin:=Basis(Vector3.UP,rng.randf()*TAU).scaled_local(scale0)
	poses.append(Transform3D(spin,p-Vector3.UP*.012))

func _weeds()->void:
	# Dry tufts colonise stone margins and the exposed terrace rather than
	# the centre of the three historic sightlines or the two stair runs.
	var poses:=[]
	for side:float in [-1.,1.]:
		for j in 71:
			var p:=Vector3(side*rng.randf_range(1.522,9.749),.0,rng.randf_range(1.918,6.924))
			for k in rng.randi_range(4,13):
				var q:=p+Vector3(rng.randfn(.0,.312),.0,rng.randfn(.0,.291))
				_sprig(poses,q,rng.randf_range(.31,.815),rng.randf_range(.246,.917))
		for j in 74:
			var p:=Vector3(side*rng.randf_range(1.092,9.563),0.,rng.randf_range(-5.44,-.879))
			for k in 5:
				var q:=p+Vector3(rng.randfn(.0,.27),.0,rng.randfn(.0,.314))
				_sprig(poses,q,rng.randf_range(.473,.93),rng.randf_range(.274,1.052))
		for j in 63:
			var p:=Vector3(side*rng.randf_range(1.52,11.266),3.272,rng.randf_range(-24.714,-7.597))
			for k in rng.randi_range(4,11):
				var q:=p+Vector3(rng.randfn(.0,.351),.0,rng.randfn(.0,.318))
				_sprig(poses,q,rng.randf_range(.454,1.076),rng.randf_range(.44,.968))
		for j in 93:
			var p:=Vector3(side*rng.randf_range(.883,9.537),1.121,rng.randf_range(.272,.426))
			_sprig(poses,p,rng.randf_range(.187,.384),rng.randf_range(.097,.427))
	for j in 163:
		var a:=rng.randf()*TAU
		var p:=Vector3(9.66*cos(a),.031,14.134+5.299*sin(a))
		if absf(p.x)<2.1:continue
		for k in rng.randi_range(2,9):
			var q:=p+Vector3(rng.randfn(.0,.494),.0,rng.randfn(.0,.423))
			_sprig(poses,q,rng.randf_range(.331,.736),rng.randf_range(.167,.742))
	_finish_sprigs(poses)

func _finish_sprigs(poses:Array)->void:
	var blades:=Blade.new()
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=blades._tuft(1)
	blades.free()
	mm.instance_count=poses.size()
	for i in poses.size():
		mm.set_instance_transform(i,poses[i])
		mm.set_instance_custom_data(i,Color(rng.randf_range(.81,1.094),rng.randf(),rng.randf_range(.215,.65),1.))
	var n:=MultiMeshInstance3D.new()
	n.name="FountainGrass"
	n.multimesh=mm
	n.material_override=grass
	n.visibility_range_end=118.
	n.visibility_range_end_margin=4.
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
