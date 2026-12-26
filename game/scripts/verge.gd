extends Node3D
## World-locked clumps around the eye. Reuse three distance bands while travelling.
const Grass=preload("res://scripts/southern_grass.gd")
var terrain
var world:CampusWorld
var mats:Array[ShaderMaterial]=[]
var rng:=RandomNumberGenerator.new()
var climate:=-1

static func install(w:CampusWorld)->Node3D:
	var cover:=new()
	cover.name="Verge"
	cover.world=w
	cover.terrain=w.north
	w.add_child(cover)
	cover._prepare()
	return cover

func _prepare()->void:
	var im:=Image.new()
	im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/verge.bin"))
	var mask:=ImageTexture.create_from_image(im)
	rng.seed=158103
	var grass:=Grass.new()
	var clumps:=0
	for lod in 3:
		var m:=ShaderMaterial.new()
		m.shader=preload("res://shaders/verge.gdshader")
		m.set_shader_parameter("grid",terrain.material.get_shader_parameter("grid"))
		m.set_shader_parameter("wind",terrain.material.get_shader_parameter("cloud_noise"))
		m.set_shader_parameter("wetland",terrain.material.get_shader_parameter("landcover"))
		m.set_shader_parameter("built",mask)
		m.set_shader_parameter("sprays",Grass.fescue())
		m.set_shader_parameter("soil_shadow",terrain.material.get_shader_parameter("canopy"))
		var span:float=[44.,132.,296.][lod]
		m.set_shader_parameter("span",span)
		m.set_shader_parameter("lod",float(lod))
		mats.append(m)
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		# Same indexed blade geometry and silhouette atlas as the lower valleys.
		mm.mesh=grass._tuft([0,1,3][lod])
		var side:int=[98,107,116][lod]
		clumps+=side*side
		mm.instance_count=side*side
		var buf:=PackedFloat32Array()
		buf.resize(side*side*12)
		for j in side*side:
			var a:=12*j
			buf[a]=1.
			buf[a+5]=1.
			buf[a+10]=1.
			buf[a+3]=(j%side+rng.randf())*span/side
			buf[a+11]=(j/side+rng.randf())*span/side
		mm.buffer=buf
		var strip:=MultiMeshInstance3D.new()
		strip.multimesh=mm
		strip.material_override=m
		strip.custom_aabb=AABB(Vector3(-7740.,-4.,-11344.),Vector3(8320.,290.,8800.))
		strip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(strip)
	grass.free()
	_process(.0)
	print("[Verge] 3 distance bands / ",clumps," clumps")

func _process(_dt:float)->void:
	var cam:=get_viewport().get_camera_3d()
	var on:=cam and cam.global_position.z< -2510. and cam.global_position.y<259.
	if visible!=on:visible=on
	if climate==world.weather:return
	climate=world.weather
	for mat in mats:
		mat.set_shader_parameter("season",1. if climate==1 else 0.)
		mat.set_shader_parameter("damp",1. if climate>=2 else 0.)
