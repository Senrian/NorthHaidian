extends RefCounted
## Continuous Shahe – Yanqing terrain. Heights are metres above the street datum.
const ORIGIN := Vector2(-7680.,-11324.)
const GRID := Vector2i(2049,2177)
const STEP:=4.
const BLOCK:=128
var ridge:=PackedVector2Array()
var path_image:Image
var path_mask:Texture2D
const VALLEY:=Rect2(-4320.,-10848.,3712.,2384.)
var valley:=PackedVector2Array()
var alpine:=PackedVector2Array()
var valley_map:Image
var valley_tex:Texture2D

func _init_valley()->void:
	var f:=FileAccess.open("res://field/valley.bin",FileAccess.READ)
	var magic:=f.get_buffer(4).get_string_from_ascii()
	assert(magic=="VAL2")
	valley=f.get_buffer(f.get_32()*8).to_vector2_array()
	alpine=f.get_buffer(f.get_32()*8).to_vector2_array()
	var levels:=f.get_buffer(f.get_32()).decompress(929*597*2,FileAccess.COMPRESSION_DEFLATE)
	var mask:=f.get_buffer(f.get_32()).decompress(3712*2384*2,FileAccess.COMPRESSION_DEFLATE)
	f.close()
	valley_map=Image.create_from_data(3712,2384,false,Image.FORMAT_RG8,mask)
	# The upper station overhangs the level part of the old hillside.
	# Block both canopy batches and near-field scrub on the two platforms.
	for area:Rect2i in [Rect2i(-2823,-8938,23,19),Rect2i(-3051,-8941,76,59),Rect2i(-2512,-8935,41,46)]:
		for j in range(area.position.y,area.end.y):
			for i in range(area.position.x,area.end.x):
				var p:=Vector2i(i,j)-Vector2i(VALLEY.position)
				var tint:=valley_map.get_pixelv(p)
				tint.g=1.
				valley_map.set_pixelv(p,tint)
	valley_tex=ImageTexture.create_from_image(valley_map)
	var offset:=Vector2i((VALLEY.position-ORIGIN)/STEP)
	for row in 597:
		var start:=((row+offset.y)*GRID.x+offset.x)*4
		for col in 929:grid.encode_u16(start+4*col,levels.decode_u16((row*929+col)*2))
	preload("res://scripts/alpine_ridges_height.gd").apply_heights(self)

func valley_distance(p:Vector2)->float:
	if not VALLEY.has_point(p):return 1000.
	return valley_map.get_pixelv(Vector2i(p-VALLEY.position)).r*12.75

func valley_clear(p:Vector2)->bool:
	return VALLEY.has_point(p) and valley_map.get_pixelv(Vector2i(p-VALLEY.position)).g>.48

var road:=PackedVector2Array()
var grid:=PackedByteArray()
var phase:=PackedByteArray()
var _cells:Dictionary={}
var material:ShaderMaterial
var leaves:ShaderMaterial
var meadow:ShaderMaterial
var terrain:Node3D
var min_z:=0.

func ridge_distance(p:Vector2)->float:
	var at:=Vector2i((p+Vector2(6848,8076)).round())
	if at.x<0 or at.y<0 or at.x>=896 or at.y>=1328:return 1000.
	return path_image.get_pixelv(at).r*12.75

func _init()->void:
	var side:=FileAccess.open("res://assets/west_ridge.bin",FileAccess.READ)
	ridge=side.get_buffer(side.get_32()*8).to_vector2_array()
	path_image=Image.create_from_data(896,1328,false,Image.FORMAT_R8,side.get_buffer(896*1328))
	path_mask=ImageTexture.create_from_image(path_image)
	var shoulder:=side.get_buffer(224*332*2)
	side.close()
	var f:=FileAccess.open("res://assets/north_terrain.bin",FileAccess.READ)
	road=f.get_buffer(f.get_32()*8).to_vector2_array()
	grid=f.get_buffer(GRID.x*GRID.y*4)
	phase=f.get_buffer(GRID.x*GRID.y*2)
	# Match collision and shading across the narrow switchback contour.
	for row in 332:
		var j:=((row+812)*GRID.x+208)*4
		for column in 224:
			grid.encode_u16(j+column*4,shoulder.decode_u16((row*224+column)*2))
	f.close()
	_init_valley()
	for j in road.size():
		var key:=Vector2i((road[j]/64.).floor())
		if not _cells.has(key):_cells[key]=[]
		_cells[key].append(j)

func _sample(x:float,z:float,channel:int)->float:
	var q:=(Vector2(x,z)-ORIGIN)/STEP
	if q.x<0 or q.x>GRID.x-1 or q.y<0 or q.y>GRID.y-1:return 0. if channel==0 else 65535.
	var ix:=mini(int(q.x),GRID.x-2)
	var iz:=mini(int(q.y),GRID.y-2)
	var off:=(iz*GRID.x+ix)*4+channel
	var a:=lerpf(grid.decode_u16(off),grid.decode_u16(off+4),q.x-ix)
	off+=GRID.x*4
	var b:=lerpf(grid.decode_u16(off),grid.decode_u16(off+4),q.x-ix)
	return lerpf(a,b,q.y-iz)

func height(x:float,z:float)->float:
	return _sample(x,z,0)/128.

func road_distance(x:float,z:float)->float:
	if z> -2620.:return Vector2(x,z).distance_to(road[0])
	var d:=absf(_sample(x,z,2)/128.-256.)
	if d>48.:return d
	var q:=(Vector2(x,z)-ORIGIN)/STEP
	var i:=int(roundf(q.y))*GRID.x+int(roundf(q.x))
	if i>=0 and i<GRID.x*GRID.y and phase[2*i]==0 and phase[2*i+1]==0:return 254.
	return d

func nearest_index(p:Vector2)->int:
	var key:=Vector2i((p/64.).floor())
	var best:=-1
	var d:=INF
	for x in range(key.x-2,key.x+3):
		for z in range(key.y-2,key.y+3):
			var k:=Vector2i(x,z)
			if not _cells.has(k):continue
			for i in _cells[k]:
				var r:=road[i].distance_squared_to(p)
				if r<d:
					best=i
					d=r
	if d>=16384.:
		for j in road.size():
			var r:=road[j].distance_squared_to(p)
			if r<d:
				best=j
				d=r
	return best

func closest(x:float,z:float)->Vector2:
	return road[nearest_index(Vector2(x,z))]

func location(i:int,lateral:float=0.)->Vector3:
	i=clampi(i,0,road.size()-1)
	var t:=(road[mini(road.size()-1,i+2)]-road[maxi(0,i-2)]).normalized()
	var p:=road[i]+t.orthogonal()*lateral
	return Vector3(p.x,height(p.x,p.y),p.y)

func build(w:CampusWorld)->void:
	terrain=Node3D.new()
	terrain.name="NorthernTerrain"
	w.add_child(terrain)
	material=ShaderMaterial.new()
	material.shader=load("res://shaders/north_ground.gdshader")
	var image:=Image.create_from_data(GRID.x,GRID.y,false,Image.FORMAT_RGBA8,grid)
	var mountains:=Image.create_from_data(2732,2904,false,Image.FORMAT_R8,FileAccess.get_file_as_bytes("res://assets/hillsun.bin"))
	material.set_shader_parameter("mountain_sun",ImageTexture.create_from_image(mountains))
	var crown:=Image.create_from_data(4097,4353,false,Image.FORMAT_R8,FileAccess.get_file_as_bytes("res://assets/canopy.bin"))
	crown.generate_mipmaps()
	material.set_shader_parameter("canopy",ImageTexture.create_from_image(crown))
	var shade:=Image.create_from_data(1025,1089,false,Image.FORMAT_RGB8,FileAccess.get_file_as_bytes("res://assets/horizon.bin"))
	material.set_shader_parameter("horizon",ImageTexture.create_from_image(shade))
	material.set_shader_parameter("valley_path",valley_tex)
	material.set_shader_parameter("passage",path_mask)
	material.set_shader_parameter("grid",ImageTexture.create_from_image(image))
	var lanes:=Image.create_from_data(GRID.x,GRID.y,false,Image.FORMAT_RG8,phase)
	material.set_shader_parameter("phase_map",ImageTexture.create_from_image(lanes))
	material.set_shader_parameter("grass",load("res://assets/surface/grass_ground_Diffuse.jpg"))
	var cliff:=Image.new()
	cliff.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://assets/baiwang_rock_Diffuse.bin"))
	cliff.generate_mipmaps()
	material.set_shader_parameter("rock",ImageTexture.create_from_image(cliff))
	var info:=Image.new()
	info.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/landcover.bin"))
	material.set_shader_parameter("landcover",ImageTexture.create_from_image(info))
	material.set_shader_parameter("road",load("res://assets/surface/asphalt_02_Diffuse.jpg"))
	material.set_shader_parameter("bumps",load("res://assets/surface/asphalt_02_nor_gl.jpg"))
	if w.has_node("WesternHills"):
		var photo:Texture2D=w.get_node("WesternHills").material_override.get_shader_parameter("land")
		material.set_shader_parameter("land",photo)
		material.set_shader_parameter("has_land",true)
	if w.mats:material.set_shader_parameter("cloud_noise",w.mats.d.asphalt.get_shader_parameter("weather"))
	meadow=ShaderMaterial.new()
	meadow.shader=preload("res://shaders/meadow.gdshader")
	for pair in [["litter","leaf_Diffuse"],["soil","dirt_Diffuse"],["scuff","dirt_nor_gl"]]:
		var tile:=Image.new()
		tile.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://assets/baiwang_"+pair[1]+".bin"))
		tile.generate_mipmaps()
		var tex:=ImageTexture.create_from_image(tile)
		meadow.set_shader_parameter(pair[0],tex)
		material.set_shader_parameter(pair[0],tex)
	meadow.set_shader_parameter("turf",load("res://assets/surface/leafy_grass_Diffuse.jpg"))
	meadow.set_shader_parameter("straw",material.get_shader_parameter("grass"))
	meadow.set_shader_parameter("wind",material.get_shader_parameter("cloud_noise"))
	meadow.set_shader_parameter("veins",load("res://assets/surface/leafy_grass_nor_gl.jpg"))
	if w.has_node("GroundPlane"):w.get_node("GroundPlane").material_override=meadow
	var meshes:=[PlaneMesh.new(),PlaneMesh.new()]
	for j in 2:
		meshes[j].size=Vector2(256.,256.)
		meshes[j].subdivide_width=63 if j==0 else 15
		meshes[j].subdivide_depth=meshes[j].subdivide_width
	var root:=StaticBody3D.new()
	terrain.add_child(root)
	for z in (GRID.y-1)/BLOCK:
		for x in (GRID.x-1)/BLOCK:
			var levels:=PackedFloat32Array()
			levels.resize((BLOCK+1)*(BLOCK+1))
			var bottom:=INF
			var top:=-INF
			for j in BLOCK+1:
				var k:=((z*BLOCK+j)*GRID.x+x*BLOCK)*4
				for i in BLOCK+1:
					var y:=float(grid.decode_u16(k+i*4))/128.
					levels[j*(BLOCK+1)+i]=y/STEP
					top=maxf(top,y)
					bottom=minf(bottom,y)
			var shape:=HeightMapShape3D.new()
			shape.map_width=BLOCK+1
			shape.map_depth=BLOCK+1
			shape.map_data=levels
			var hit:=CollisionShape3D.new()
			hit.shape=shape
			hit.scale=Vector3.ONE*STEP
			hit.position=Vector3(ORIGIN.x+(x+.5)*BLOCK*STEP,0.,ORIGIN.y+(z+.5)*BLOCK*STEP)
			root.add_child(hit)
			for q in 4:
				var at:=hit.position+Vector3((q%2)*256.-128.,0.,(q/2)*256.-128.)
				for lod in 2:
					var patch:=MeshInstance3D.new()
					patch.mesh=meshes[lod]
					patch.material_override=material
					patch.position=at
					patch.custom_aabb=AABB(Vector3(-128.,bottom-2.,-128.),Vector3(256.,top-bottom+4.,256.))
					patch.visibility_range_end=630. if lod==0 else 4800.
					if lod==1:
						patch.visibility_range_begin=630.
						patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					terrain.add_child(patch)
	woodland(w)
	print("[North] road ",road.size()," m · ground tiles ",root.get_child_count())


func woodland(w:CampusWorld)->void:
	var f:=FileAccess.open("res://assets/forest.bin",FileAccess.READ)
	var count:=f.get_32()
	var close:=f.get_32()
	var nearby:=f.get_buffer(close*32).to_float32_array()
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(18.,24.)
	var im:=Image.new()
	im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/grove.bin"))
	im.generate_mipmaps()
	var mat:=ShaderMaterial.new()
	mat.shader=load("res://shaders/woodland.gdshader")
	leaves=mat
	mat.set_shader_parameter("valley",valley_tex)
	mat.set_shader_parameter("passage",path_mask)
	mat.set_shader_parameter("ridge_grid",material.get_shader_parameter("grid"))
	mat.set_shader_parameter("mountain_sun",material.get_shader_parameter("mountain_sun"))
	mat.set_shader_parameter("horizon",material.get_shader_parameter("horizon"))
	mat.set_shader_parameter("pages",ImageTexture.create_from_image(im))
	mesh.material=mat
	var woods:=Node3D.new()
	woods.name="YanshanWoods"
	terrain.add_child(woods)
	while f.get_position()<f.get_length():
		var n:=f.get_32()
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=mesh
		mm.instance_count=n
		mm.buffer=f.get_buffer(n*64).to_float32_array()
		var inst:=MultiMeshInstance3D.new()
		inst.multimesh=mm
		inst.extra_cull_margin=126. if VALLEY.grow(260.).has_point(Vector2(mm.get_aabb().get_center().x,mm.get_aabb().get_center().z)) else 14.
		inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.visibility_range_end=2380.
		woods.add_child(inst)
	f.close()
	if w.mats:
		var batches:={}
		var kinds:=["round","pine","maple","poplar","ginkgo","juniper","plane","willow"]
		var models:=[]
		for t in kinds:models.append(Arch.tree_mesh(w.mats,t))
		for i in range(0,nearby.size(),8):
			var p:=Vector3(nearby[i],nearby[i+1],nearby[i+2])
			var position:=Vector2(p.x,p.z)
			if valley_clear(position):continue
			if VALLEY.has_point(position):p.y=height(p.x,p.z)-.19
			if ridge_distance(position)<4.6 or position.distance_to(Vector2(-6344.,-7938.81))<13. or position.distance_to(Vector2(-6324,-6836))<32. or position.distance_to(Vector2(-6270,-7378))<11.:continue
			var key:=Vector3i(floori(p.x/112.),floori(p.z/112.),int(nearby[i+3]))
			if not batches.has(key):batches[key]=[]
			var base:=Basis(Vector3.UP,float(i)*.78771).scaled(Vector3(nearby[i+5],nearby[i+4],nearby[i+5]))
			batches[key].append(Transform3D(base,p))
		for key in batches:
			var trees:Array=batches[key]
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=models[key.z]
			mm.instance_count=trees.size()
			for i in trees.size():mm.set_instance_transform(i,trees[i])
			var inst:=MultiMeshInstance3D.new()
			inst.multimesh=mm
			inst.visibility_range_end=144.
			woods.add_child(inst)
	print("[North] trees ",count," · near ",close)
