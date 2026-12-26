extends RefCounted
## Baiwang Shan. The local Mapzen DEM was registered to the coordinates of
## Wangjing Tower and the east gate, then graded for the compressed scene.
## The metre grid is sampled from the same surface as the indexed collider.
const TERRAIN := "res://assets/baiwang_terrain.bin"
const WIDTH := 643
const DEPTH := 813
const PADS := [Vector3(-1168,14,90), Vector3(-1335,9,128), Vector3(-1410,9,-3),
	Vector3(-1342,9,-109), Vector3(-1550,23,-95)]

static var _ascent := PackedVector2Array()
static var _ridge := PackedVector2Array()
static var _elevations := PackedFloat32Array()
static var _distances := PackedFloat32Array()
static var _mesh_offset := 0

static func _read_grid() -> void:
	if _mesh_offset > 0:
		return
	var f := FileAccess.open(TERRAIN, FileAccess.READ)
	_ascent = f.get_buffer(8*f.get_32()).to_vector2_array()
	_ridge = f.get_buffer(8*f.get_32()).to_vector2_array()
	_elevations = f.get_buffer(WIDTH*DEPTH*4).to_float32_array()
	_distances = f.get_buffer(WIDTH*DEPTH*4).to_float32_array()
	_mesh_offset = f.get_position()
	f.close()

static func route() -> PackedVector2Array:
	_read_grid()
	return _ascent

static func side_route() -> PackedVector2Array:
	_read_grid()
	return _ridge

static func _sample(grid: PackedFloat32Array, x: float, z: float, outside: float) -> float:
	if x < -1790. or x > -1148. or z < -382. or z > 430.:
		return outside
	x += 1790.
	z += 382.
	var a := mini(floori(x), WIDTH-2)
	var b := mini(floori(z), DEPTH-2)
	var i := a + WIDTH*b
	return lerpf(lerpf(grid[i],grid[i+1],x-a),
		lerpf(grid[i+WIDTH],grid[i+WIDTH+1],x-a),z-b)

static func height(x: float, z: float) -> float:
	_read_grid()
	return maxf(0., _sample(_elevations,x,z,0.))

static func path_distance(x: float, z: float) -> float:
	_read_grid()
	return _sample(_distances,x,z,INF)

static func _material() -> ShaderMaterial:
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://shaders/baiwang.gdshader")
	# Poly Haven CC0 scans. In-bake conversion retains mipmaps in the packed scene.
	for layer in ["leaf","dirt","rock","concrete","slate","leafy_grass"]:
		for suffix in ["Diffuse","nor_gl"]:
			var key: String = layer + "_" + suffix
			if layer == "leafy_grass":
				surface.set_shader_parameter(key,load("res://assets/surface/"+key+".jpg"))
				continue
			var img := Image.new()
			var err := img.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://assets/baiwang_"+key+".bin"))
			if err != OK:
				push_error("Baiwang scan missing: " + key)
				continue
			img.generate_mipmaps(suffix=="nor_gl")
			img.compress(Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_NORMAL if suffix=="nor_gl" else Image.COMPRESS_SOURCE_GENERIC)
			surface.set_shader_parameter(key,ImageTexture.create_from_image(img))
	return surface

static func build(w: CampusWorld) -> void:
	_read_grid()
	var f := FileAccess.open(TERRAIN,FileAccess.READ)
	f.seek(_mesh_offset)
	var vertices := f.get_32()
	var indices := f.get_32()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = f.get_buffer(vertices*12).to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL] = f.get_buffer(vertices*12).to_vector3_array()
	arrays[Mesh.ARRAY_TEX_UV] = f.get_buffer(vertices*8).to_vector2_array()
	arrays[Mesh.ARRAY_TEX_UV2] = f.get_buffer(vertices*8).to_vector2_array()
	arrays[Mesh.ARRAY_COLOR] = f.get_buffer(vertices*16).to_color_array()
	arrays[Mesh.ARRAY_INDEX] = f.get_buffer(indices*4).to_int32_array()
	f.close()
	var land := ArrayMesh.new()
	land.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	land.surface_set_material(0,_material())
	var hill := MeshInstance3D.new()
	hill.name = "BaiwangForestPark"
	hill.mesh = land
	w.add_child(hill)
	var ground := StaticBody3D.new()
	ground.name = "BaiwangTrails"
	var shape := CollisionShape3D.new()
	shape.shape = land.create_trimesh_shape()
	ground.add_child(shape)
	w.colliders_root.add_child(ground)
	if w.planting:
		_undergrowth(w)

static func _in_clearing(p: Vector2) -> bool:
	for pad: Vector3 in PADS:
		if p.distance_squared_to(Vector2(pad.x,pad.z)) < pad.y*pad.y:
			return true
	return false

static func _undergrowth(w: CampusWorld) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 116254601
	for line: PackedVector2Array in [_ascent,_ridge]:
		for i in range(1,line.size()-1):
			var p := line[i]
			if _in_clearing(p) or (line[0] == _ridge[0] and p.x > -1200.):
				continue
			var along := (line[i+1]-line[i-1]).normalized()
			for side in [-1.,1.]:
				var across := along.orthogonal()*float(side)
				var verge := p+across*random.randf_range(2.55,5.4)
				var up := height(verge.x+across.x,verge.y+across.y)-height(verge.x,verge.y)
				# Exposed rock ledges on the uphill side, smaller colluvium at the toe.
				if random.randf() < (.51 if up>.18 else .13):
					var scale := random.randf_range(1.35,3.85) if up>.18 else random.randf_range(.31,1.27)
					var rock := verge+across*(scale*.49)
					if path_distance(rock.x,rock.y)>2.25+scale*.49 and not _in_clearing(rock):
						w.planting.place(6,Vector3(rock.x,height(rock.x,rock.y)-.06*scale,rock.y),scale,-90.,random.randf_range(.67,1.24))
				if random.randf() < .21:
					continue
				var clump := 2 if random.randf()<.37 else 3
				for j in random.randi_range(2,6):
					var leaf := verge+across*random.randf_range(-.74,.9)+along*random.randf_range(-1.13,1.13)
					if path_distance(leaf.x,leaf.y)<2.26 or _in_clearing(leaf):
						continue
					var size := random.randf_range(.48,1.24) if clump==2 else random.randf_range(.2,.5)
					w.planting.place(clump,Vector3(leaf.x,height(leaf.x,leaf.y)-size*.055,leaf.y),size)
