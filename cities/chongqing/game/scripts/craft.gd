extends RefCounted
## Local geometry in metres. Keep large static batches spatially bounded.
const TILE:=116.
var root:Node3D
var body:StaticBody3D
var meshes:Dictionary={}
var materials:Dictionary={}
var sets:Dictionary={}
var lamps:Array[StandardMaterial3D]=[]
var signs:Array[Label3D]=[]
var boxes:Dictionary={}
var made:=0
var dynamic:=false
var patch_width:=TILE
var daylight:=0.
static var fonts:Dictionary={}

static func font(key:="sans",bold:=true)->Font:
	var id:=key+str(bold)
	if not fonts.has(id):
		var fv:=FontVariation.new()
		fv.base_font=load("res://assets/"+key+".ttf")
		fv.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):650 if bold else 460}
		fonts[id]=fv
	return fonts[id]

func _init(parent:Node3D,mobile:=false):
	root=parent
	dynamic=mobile
	if not mobile:
		body=StaticBody3D.new()
		root.add_child(body)
	var cyl:=CylinderMesh.new()
	cyl.radial_segments=10
	cyl.height=1.
	var wide:=CylinderMesh.new()
	wide.radial_segments=56
	wide.height=1.
	wide.rings=0
	cyl.rings=0
	var pool:=SphereMesh.new()
	pool.radial_segments=12
	pool.rings=6
	meshes={"box":BoxMesh.new(),"tube":cyl,"orb":pool,"drum":wide}

func mat(key:String)->StandardMaterial3D:
	if key in materials:return materials[key]
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=false
	m.roughness=.78
	var textures:={"tile":["pavement_04",.218],"slate":["@farm_slate_floor_03",.35],"mason":["@farm_dark_brick_wall",.227],"wood":["life_japanese_cedar_planks",.38],"wall":["concrete_wall_004",.19],"brick":["red_brick_03",.24],"rock":["concrete_wall_004",.152],"road":["asphalt_02",.19],"stone":["concrete_pavement_02",.234],"grass":["grass_ground",.149],"leaf":["leafy_grass",.189],"white":["white_plaster_02",.37],"bark":["bark_brown_02",.51]}
	if key in textures:
		var stem:String=textures[key][0]
		var path:="res://assets/"+(stem.substr(1) if stem.begins_with("@") else "surface/"+stem)
		m.albedo_texture=load(path+"_Diffuse.jpg")
		m.normal_enabled=true
		m.normal_texture=load(path+"_nor_gl.jpg")
		m.normal_scale=.78
		m.uv1_triplanar=true
		m.uv1_world_triplanar=true
		m.uv1_scale=Vector3.ONE*float(textures[key][1])
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if key in ["slate","tile","stone","road"]:m.roughness=.55
	elif key in ["glow","lamp","strip","window","led"]:
		m.emission_enabled=true
		m.emission=Color.WHITE
		m.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.set_meta("w",{"glow":2.35,"lamp":4.6,"strip":1.55,"window":.72,"led":2.7}[key])
		m.emission_energy_multiplier=.1
		lamps.append(m)
	elif key=="metal":
		m.metallic=.53
		m.roughness=.34
	elif key=="glass":
		m.metallic=.5
		m.roughness=.09
		m.rim_enabled=true
		m.rim=.26
	elif key=="paint":
		m.metallic=.12
		m.roughness=.28
		m.clearcoat_enabled=true
		m.clearcoat=.75
	materials[key]=m
	return m

func time(dark:float,wet:=0.)->void:
	daylight=dark
	for m in lamps:m.emission_energy_multiplier=(.045+dark)*float(m.get_meta("w"))
	for k in ["road","slate","stone","tile"]:
		if k in materials:
			var t:StandardMaterial3D=materials[k]
			t.roughness=.57-wet*.42
			t.metallic=wet*.19
	for label in signs:
		label.modulate=(label.get_meta("base") as Color)*Color(1.+dark*.45,1.+dark*.34,1.+dark*.3)

func add(shape:String,p:Vector3,size:Vector3,c:Color,k:String,r:Basis=Basis.IDENTITY,reach:=0.):
	var tile:=Vector2i.ZERO if dynamic else Vector2i(floori(p.x/patch_width),floori(p.z/patch_width))
	if reach>0. and size.length()>98.:reach+=size.length()*.5
	var index:=shape+"_"+k+"_"+str(tile)+"_"+str(int(reach))
	if not sets.has(index):
		sets[index]=[shape,k,[],[],reach]
	var s:Array=sets[index]
	s[2].append(Transform3D(r.scaled_local(size),p))
	s[3].append(c.srgb_to_linear())

func box(p:Vector3,d:Vector3,c:Color,k:="base",solid:=false,yaw:=0.,reach:=0.)->void:
	var r:=Basis(Vector3.UP,yaw)
	add("box",p,d,c,k,r,reach)
	if solid:collider(p,d,r)

func collider(p:Vector3,d:Vector3,r:Basis=Basis.IDENTITY)->void:
	if not boxes.has(d):
		var sh:=BoxShape3D.new()
		sh.size=d
		boxes[d]=sh
	var cs:=CollisionShape3D.new()
	cs.shape=boxes[d]
	cs.transform=Transform3D(r,p)
	body.add_child(cs)

func tube(a:Vector3,b:Vector3,radius:float,c:Color,k:="metal",reach:=0.)->void:
	var v:=b-a
	if v.length_squared()<.0000001:return
	add("tube" if radius<1.15 else "drum",(a+b)*.5,Vector3(radius*2,v.length(),radius*2),c,k,Basis(Quaternion(Vector3.UP,v.normalized())),reach)

func ball(p:Vector3,d:Vector3,c:Color,k:="base",reach:=0.):
	add("orb",p,d,c,k,Basis.IDENTITY,reach)

func beam(a:Vector3,b:Vector3,w:float,h:float,c:Color,k:="base",solid:=false,reach:=0.):
	var v:=b-a
	if v.length_squared()<.0000001:return
	var r:=Basis.looking_at(v,Vector3.UP if absf(v.normalized().y)<.999 else Vector3.LEFT)
	var d:=Vector3(w,h,v.length())
	add("box",(a+b)*.5,d,c,k,r,reach)
	if solid:collider((a+b)*.5,d,r)

func rail(a:Vector3,b:Vector3,spacing:=2.7,solid:=true,clr:=Color("495258")):
	var n:=maxi(1,ceili(a.distance_to(b)/spacing))
	for j in n+1:
		var p:=a.lerp(b,float(j)/n)
		box(p+Vector3.UP*.56,Vector3(.083,1.12,.083),clr,"metal",false,0.,270.)
	for height in [.18,.53,.79,1.1]:
		tube(a+Vector3.UP*height,b+Vector3.UP*height,.041 if height>1. else .019,clr,"metal",320.)
	if solid:collider((a+b)*.5+Vector3.UP*.55,Vector3(.118,1.11,a.distance_to(b)),Basis.looking_at(b-a))

func signboard(t:String,p:Vector3,yaw:float,height:float,c:=Color("ffedbb"),serif:=false,reach:=156.)->Label3D:
	var l:=Label3D.new()
	l.text=t
	l.font=font("serif" if serif else "sans")
	l.font_size=112
	l.pixel_size=height/112.
	l.outline_size=3
	l.modulate=c
	l.set_meta("base",c)
	l.outline_modulate=Color(.1,.06,.035,.44)
	l.position=p
	l.rotation.y=yaw
	l.double_sided=false
	l.visibility_range_end=reach
	l.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(l)
	signs.append(l)
	return l

func surface(vertices:PackedVector3Array,indices:PackedInt32Array,material:Material,colors:PackedColorArray=PackedColorArray(),solid:=false,uv:PackedVector2Array=PackedVector2Array())->MeshInstance3D:
	var b:=SurfaceTool.new()
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in vertices.size():
		if colors.size():b.set_color(colors[j].srgb_to_linear())
		if uv.size():b.set_uv(uv[j])
		b.add_vertex(vertices[j])
	for i in indices:b.add_index(i)
	b.generate_normals()
	var mesh:=b.commit()
	var inst:=MeshInstance3D.new()
	inst.mesh=mesh
	inst.material_override=material
	root.add_child(inst)
	if solid:
		var cs:=CollisionShape3D.new()
		cs.shape=mesh.create_trimesh_shape()
		body.add_child(cs)
	return inst

func finish():
	for id:String in sets:
		var data:Array=sets[id]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=meshes[data[0]]
		mm.instance_count=data[2].size()
		made+=mm.instance_count
		for j in mm.instance_count:
			mm.set_instance_transform(j,data[2][j])
			mm.set_instance_color(j,data[3][j])
		var m:=MultiMeshInstance3D.new()
		m.multimesh=mm
		m.material_override=mat(data[1])
		if data[4]>0.:
			if data[4]<=400.:m.layers=2
			m.visibility_range_end=data[4]+(0. if dynamic else 64.)
			m.visibility_range_end_margin=8.
		if data[1] in ["glow","led","lamp","strip","window"] or dynamic or (data[4]>0. and data[4]<190.):
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)
	sets.clear()
	time(daylight)
