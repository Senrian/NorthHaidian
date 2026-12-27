extends RefCounted
## Reusable carved stone and the cast bronze. No surface generation in _process.
const CARVINGS:="res://field/carvings.bin"
const SHADER=preload("res://shaders/imperial_stone.gdshader")
static var figures:Array[ArrayMesh]=[]
static var palette:Dictionary={}

static func install()->Dictionary:
	if not palette.is_empty():return palette
	var scan:=Image.new()
	scan.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://assets/baiwang_rock_Diffuse.bin"))
	scan.resize(1024,1024,Image.INTERPOLATE_LANCZOS)
	scan.generate_mipmaps()
	var sample:=ImageTexture.create_from_image(scan)
	for row in [["stone","a7a49e",.83,.182],["ivory","c6c2b8",1.04,.19],["limestone","b8b6b1",1.17,.156],["lip","928e85",1.24,.184],
		["joints","aba395",.813,.17],["slate","848176",1.35,.23],["shadow","605a52",1.01,.25],
		["jade","b8b6ac",2.32,.079],["aged","aca392",1.821,.084],["brass","705338",1.63,.058]]:
		var mat:=ShaderMaterial.new()
		mat.shader=SHADER
		mat.set_shader_parameter("scan",sample)
		mat.set_shader_parameter("wall",preload("res://assets/surface/concrete_wall_004_Diffuse.jpg"))
		mat.set_shader_parameter("relief",preload("res://assets/surface/concrete_wall_004_nor_gl.jpg"))
		mat.set_shader_parameter("tint",Color(row[1]))
		mat.set_shader_parameter("frequency",row[2])
		mat.set_shader_parameter("relief_gain",row[3])
		if row[0]=="brass":mat.set_shader_parameter("patina",1.)
		if row[0]=="joints":mat.set_shader_parameter("joint",1.)
		if row[0] in ["brass","jade","aged"]:mat.set_shader_parameter("carved",1.)
		palette[row[0]]=mat
	var file:=FileAccess.open(CARVINGS,FileAccess.READ)
	# The release engine skips assertions, including any file reads in them.
	if file==null or file.get_buffer(4).get_string_from_ascii()!="JA01":
		push_error("Missing or invalid sculpture file")
		return palette
	for j in 6:
		var count:=file.get_32()
		var indices:=file.get_32()
		var available:=file.get_length()-file.get_position()
		if count<3 or indices<3 or indices%3!=0 or count*25+indices*4>available:
			push_error("Invalid sculpture mesh "+str(j))
			figures.clear()
			return palette
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=file.get_buffer(count*12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=file.get_buffer(count*12).to_vector3_array()
		var occ:=file.get_buffer(count)
		var colors:=PackedColorArray()
		colors.resize(count)
		for v in count:colors[v]=Color(occ[v]/255.,.0,.0)
		a[Mesh.ARRAY_COLOR]=colors
		a[Mesh.ARRAY_INDEX]=file.get_buffer(indices*4).to_int32_array()
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		mesh.surface_set_material(0,palette.jade if j<3 else palette.brass)
		figures.append(mesh)
	file.close()
	print("[Carvings] ",figures.size()," meshes")
	return palette

static func set_rain(wet:float)->void:
	for surface:ShaderMaterial in palette.values():surface.set_shader_parameter("rain",wet)

static func set_batch(root:Node3D,xforms:Array,lod:int,lo:float,hi:float,other:Material=null)->void:
	if xforms.is_empty() or figures.size()!=6:return
	var multi:=MultiMesh.new()
	multi.mesh=figures[lod]
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.instance_count=xforms.size()
	for i in xforms.size():multi.set_instance_transform(i,xforms[i])
	var mi:=MultiMeshInstance3D.new()
	mi.multimesh=multi
	mi.visibility_range_begin=lo
	mi.visibility_range_end=hi
	mi.material_override=other
	if lo>=40.:mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

static func one(root:Node3D,xf:Transform3D,ox:=false,other:Material=null)->void:
	if figures.size()!=6:return
	var index:=3 if ox else 0
	for i in 3:
		var mesh:=MeshInstance3D.new()
		mesh.mesh=figures[index+i]
		mesh.transform=xf
		mesh.material_override=other
		mesh.visibility_range_begin=[.0,18.,61.][i]
		mesh.visibility_range_end=[18.,61.,325.][i]
		root.add_child(mesh)
