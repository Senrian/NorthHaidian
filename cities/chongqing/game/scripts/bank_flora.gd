extends RefCounted
const ALPINE=preload("res://shaders/alluvium.gdshader")
const LEAF=preload("res://shaders/watergrass.gdshader")
const U=Vector3.UP
const LOW:=0
const BUSH:=1
const BLUE:=2
const STONE:=3
var templates:Array=[]
var landed:Dictionary={}
var rnd:=RandomNumberGenerator.new()
var bank:=ShaderMaterial.new()
var stone:=ShaderMaterial.new()
var cover:=0
var w
var layer:=Node3D.new()
func build(host:Node3D,world):
	w=world
	rnd.seed=294621
	layer.name="Shore"
	host.add_child(layer)
	var sample:=Image.new()
	sample.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://assets/baiwang_rock_Diffuse.bin"))
	sample.generate_mipmaps()
	bank.shader=ALPINE
	bank.set_shader_parameter("strata",ImageTexture.create_from_image(sample))
	bank.set_shader_parameter("mud",load("res://assets/surface/leafy_grass_Diffuse.jpg"))
	bank.set_shader_parameter("scree",load("res://assets/yard/gravel_floor_02_Diffuse.jpg"))
	stone=bank.duplicate()
	stone.set_shader_parameter("edge",.0)
	for i in 3:
		var stem:String=["grass_medium_02","shrub_02","periwinkle_plant"][i]
		var scene:Node3D=load("res://assets/"+("detail/" if i==0 else "habitat_plants/")+stem+".glb").instantiate()
		var parts:=scene.find_children("*","MeshInstance3D",true,false)
		if scene is MeshInstance3D:parts.append(scene)
		parts.sort_custom(func(a,b):return a.mesh.surface_get_array_index_len(0)<b.mesh.surface_get_array_index_len(0))
		var mesh:Mesh=parts[0].mesh
		var box:=mesh.get_aabb()
		var d:=maxf(box.size.x,box.size.z)
		var offset:=box.get_center()
		offset.y=box.position.y
		var alpha:=Image.new()
		alpha.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/habitat_"+stem+"_cut.bin"))
		alpha.convert(Image.FORMAT_R8)
		alpha.generate_mipmaps()
		var cut:=ImageTexture.create_from_image(alpha)
		var mat:=ShaderMaterial.new()
		mat.shader=LEAF
		mat.set_shader_parameter("shape",cut)
		mat.set_shader_parameter("sprig",mesh.surface_get_material(0).albedo_texture)
		mat.set_shader_parameter("base",box.position.y)
		mat.set_shader_parameter("height",box.size.y)
		mat.set_shader_parameter("amplitude",.034 if i==BUSH else .133)
		var limit:float=[52.,83.,43.][i]
		mat.set_shader_parameter("view_limit",limit)
		templates.append([mesh,mat,d,offset,limit])
		scene.free()
	for i in 4:templates.append([_stone(i),stone,1.,Vector3.ZERO,376. if i<2 else 93.])
func wetness(wet:float):
	bank.set_shader_parameter("damp",wet)
	stone.set_shader_parameter("damp",wet)
func _stone(i:int)->ArrayMesh:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:=10 if i<2 else 7
	var sides:=[]
	var color:=Color("ddd1b6").lerp(Color("bdc1c1"),float(i)*.25)
	for j in n:
		var a:=(j+rnd.randf_range(-.19,.18))*TAU/n
		sides.append(Vector3(cos(a),0,sin(a))*rnd.randf_range(.405,.549))
	for row in 5:
		var s:float=[.67,.974,1.,.841,.24][row]
		var h:float=[-.51,-.294,.072,.338,.44][row]
		var tone:float=[.53,.78,.92,1.,1.13][row]
		for j in n:
			var p:Vector3=sides[j]*s*rnd.randf_range(.98,1.08)
			p.x+=p.z*.15+h*.17
			p.y=h+rnd.randf_range(-.091,.062)+.121*p.z-.085*p.x
			surface.set_color(color.srgb_to_linear()*(tone*rnd.randf_range(.86,1.08)))
			surface.add_vertex(p)
			if row>0:
				var t:=(row-1)*n+j
				var l:=(row-1)*n+(j+1)%n
				for id in [t,l,t+n,l,l+n,t+n]:surface.add_index(id)
	for j in range(2,n):
		for id in [4*n,4*n+j-1,4*n+j]:surface.add_index(id)
	surface.generate_normals()
	return surface.commit()
func scatter(i:int,p:Vector3,diameter:float,axis:=Vector3.ONE,slope:=Vector3.ZERO):
	var f:Array=templates[i]
	var cell_w:=48. if i<3 else 153.
	var key:=Vector3i(floori(p.x/cell_w),floori(p.z/cell_w),i)
	var r:=Basis.from_euler(slope)*Basis(U,rnd.randf_range(0.,TAU))
	var basis:=r.scaled_local(axis*diameter/f[2])
	if not landed.has(key):landed[key]=[]
	landed[key].append(Transform3D(basis,p-basis*f[3]))
	cover+=1
func rock(p:Vector3,d:float):
	scatter(STONE+(randi2() if d>.95 else 2+randi2()),p,d,Vector3(1.,rnd.randf_range(.46,.78),rnd.randf_range(.53,1.)),Vector3(rnd.randf_range(-.23,.24),0.,rnd.randf_range(-.32,.32)))
func randi2()->int:return 1 if rnd.randf()>.56 else 0
func tuft(p:Vector3,s:float):
	scatter(LOW,p,s,Vector3(1.,rnd.randf_range(.64,.947),1.))
func sprout(p:Vector3,s:float):
	scatter(BUSH,p,s,Vector3(1.,rnd.randf_range(.71,1.07),1.))
func flower(p:Vector3,s:float):
	scatter(BLUE,p,s,Vector3(1.,rnd.randf_range(.72,.91),1.))
func finish():
	for key:Vector3i in landed:
		var entries:Array=landed[key]
		var f:Array=templates[key.z]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=f[0]
		mm.instance_count=entries.size()
		for i in entries.size():mm.set_instance_transform(i,entries[i])
		var n:=MultiMeshInstance3D.new()
		n.multimesh=mm
		n.material_override=f[1]
		n.visibility_range_end=f[4]+(cell_pad(key.z))
		n.visibility_range_end_margin=3.
		n.layers=2
		n.lod_bias=.47
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer.add_child(n)
	print("[Shore] ",cover," plants and rocks in ",landed.size()," patches")
	landed.clear()
func cell_pad(i:int)->float:return 28. if i<STONE else 54.
