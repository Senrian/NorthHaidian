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

func _clear_paving(im:Image)->void:
	# The 2 m mask is shared by all three grass bands. Clear the actual
	# footprints at load, leaving the shoulders irregular and wind-blown.
	var pads:=[
		[-2389,-8912,99,40],[-2325,-8912,3,69],[-2430,-8912,3,51],
		[-2812,-8929,10.75,8.5],[-2492,-8912,20,23],[-3013,-8912,38,29],
		[-3989,-9840,9,6],[-3992,-9829,1.75,4.5],
		[-1041,-9691,9,11.8],[-1007,-9666,12,10],[-1024,-9680,57,2.31],
		[-1064,-10080,3,14],[-1232,-10300,3.5,2.8],[-1128.6,-10514.7,5.9,4.1],
		[-1022,-9426,4,4]]
	for area in pads:
		var center:Vector2=Vector2(area[0],area[1])-terrain.ORIGIN
		var size:=Vector2(area[2],area[3])
		var a:=Vector2i(((center-size)*.5).round())
		var b:=Vector2i(((center+size)*.5).round())
		im.fill_rect(Rect2i(a,b-a+Vector2i.ONE),Color.WHITE)
	for path in [terrain.valley,terrain.alpine]:
		for point:Vector2 in path:
			var q:=Vector2i(((point-terrain.ORIGIN)*.5).round())
			im.set_pixelv(q,Color(.474,.474,.474))

func _prepare()->void:
	var im:=Image.new()
	im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/verge.bin"))
	_clear_paving(im)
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
		strip.custom_aabb=AABB(Vector3(-7740.,-4.,-11344.),Vector3(8320.,520.,8800.))
		strip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(strip)
	grass.free()
	_process(.0)
	print("[Verge] 3 distance bands / ",clumps," clumps")

func _process(_dt:float)->void:
	var cam:=get_viewport().get_camera_3d()
	var on:=cam and cam.global_position.z< -2510. and cam.global_position.y<465.
	if visible!=on:visible=on
	if climate==world.weather:return
	climate=world.weather
	for mat in mats:
		mat.set_shader_parameter("season",1. if climate==1 else 0.)
		mat.set_shader_parameter("damp",1. if climate>=2 else 0.)
