extends Node3D
const Craft=preload("res://scripts/craft.gd")
const TYPES:=["round","poplar","ginkgo","plane","blossom","round","willow","pine","shrub","juniper","maple"]
const MAPS:=["elm","poplar","fan","plane","blossom","elm","willow","pine","poplar","pine","maple"]
const COLORS:=["637945","55704d","7f9345","647e49","759049","446b47","739254","344e3a","3f693c","3b593d","8b5730"]
var rng:=RandomNumberGenerator.new()
var clusters:Dictionary={}
var trees:=0
var db:Resource
var forms:Dictionary={}
var limb:=StandardMaterial3D.new()
var tower:=ShaderMaterial.new()
var city:=Craft.new(self)
func prepare():
	rng.seed=690813
	city.patch_width=319.
	db=preload("res://assets/crown/boughs.res")
	var skin:=preload("res://shaders/foliage_card.gdshader")
	limb.albedo_texture=preload("res://assets/surface/bark_brown_02_Diffuse.jpg")
	limb.normal_texture=preload("res://assets/surface/bark_brown_02_nor_gl.jpg")
	limb.normal_enabled=true
	limb.uv1_scale=Vector3(2.6,2.6,2.6)
	limb.uv1_triplanar=true
	for k in TYPES.size():
		var leaf:=ShaderMaterial.new()
		leaf.shader=skin
		leaf.set_shader_parameter("branch_map",load("res://assets/crown/"+MAPS[k]+".png"))
		leaf.set_shader_parameter("tint",Color(COLORS[k]))
		leaf.set_shader_parameter("detailed",true)
		leaf.set_shader_parameter("flowering",k==4)
		leaf.set_shader_parameter("grace",.78 if k in [6,7,9] else .91)
		leaf.set_shader_parameter("wind_strength",.078 if k==6 else .038)
		for variant in 2:
			var pair:Array=db.get_meta(TYPES[k])[variant]
			var forms_pair:Array=[]
			for lod in 2:
				var tree:Mesh=pair[lod].duplicate()
				for i in tree.get_surface_count():
					tree.surface_set_material(i,limb if tree.surface_get_name(i)=="bark" else leaf)
				forms_pair.append(tree)
			forms[Vector2i(k,variant)]=forms_pair
	tower.shader=preload("res://shaders/neighbour.gdshader")

func plant(p:Vector3,h:float,kind:=0):
	var code:=Vector2i(kind,1 if h>5. and rng.randf()<.37 else 0)
	var form:Array=forms[code]
	var shrub:bool=h<2.7
	var s:=h/(form[0] as Mesh).get_aabb().size.y
	var r:=Basis(Vector3.UP,rng.randf_range(0.,TAU))
	var wide:=rng.randf_range(.82,1.14)*(1.22 if kind==5 else 1.)
	var tr:=Transform3D(r.scaled_local(Vector3(wide,1.,wide)*s),p)
	var tile_width:=83. if shrub else 156.
	var loc:=Vector3i(floori(p.x/tile_width),floori(p.z/tile_width),code.x*2+code.y+(30 if shrub else 0))
	if not clusters.has(loc):clusters[loc]=[code,shrub,[]]
	clusters[loc][2].append(tr)
	trees+=1

func finish():
	var made:=0
	for loc:Vector3i in clusters:
		var arr:Array=clusters[loc]
		var shrub:bool=arr[1]
		var t:=forms[arr[0]] as Array
		var xs:Array=arr[2]
		for lod in 2:
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=t[lod]
			mm.instance_count=xs.size()
			for i in xs.size():mm.set_instance_transform(i,xs[i])
			var b:=MultiMeshInstance3D.new()
			b.multimesh=mm
			var distance:=64. if shrub else 168.
			if shrub or lod==0:b.layers=2
			b.visibility_range_end=distance if lod==0 else (173. if shrub else 1360.)
			b.visibility_range_end_margin=6.
			if shrub:b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if lod==1:
				b.visibility_range_begin=distance-.5
				b.visibility_range_begin_margin=5.
				b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(b)
			made+=1
	clusters.clear()
	city.finish()
	for v in get_children():
		if v is MultiMeshInstance3D and v.material_override==city.mat("estate"):v.material_override=tower
	print("[Grove] ",trees," trees ",made," LOD clusters and ",city.made," buildings")
func update_time(_hour:float,dark:float):
	city.time(dark)
	tower.set_shader_parameter("night",dark)

func outskirts(rect:Array):
	var floors:float=rect[4]
	var first_x:float=rect[0]
	var last_x:float=rect[1]
	var first_z:float=rect[2]
	var last_z:float=rect[3]
	var palette:=["879496","b2ae9e","8396a1","908c84","b7bfbc","938b80","7c898a","a4aca4","b7b7b2"]
	for iz in range(ceili(first_z)+44,floori(last_z)-31,78):
		for ix in range(ceili(first_x)+42,floori(last_x)-20,65):
			var p:=Vector3(ix+rng.randf_range(-7.,6.),floors,iz+rng.randf_range(-11.,11.))
			var height:=rng.randf_range(32.,134.)*(1.24 if rng.randf()<.09 else .84)
			var d:=Vector3(rng.randf_range(18.,37.),height,rng.randf_range(18.,34.))
			var tone:=Color(palette[rng.randi()%palette.size()])
			var angle:=rng.randf_range(-.16,.16) if ix%4==0 else 0.
			city.box(p+Vector3.UP*height*.5,d,tone,"estate",true,angle)
			city.box(p+Vector3.UP*(height+.8),Vector3(d.x+1.,1.6,d.z+1.),tone.darkened(.17),"base",false,angle)
			var high:=rng.randf_range(2.4,9.4)
			city.box(p+Vector3.UP*(height+high*.5+1.4),Vector3(d.x*.57,high,d.z*.68),tone.darkened(.23),"estate",false,angle)
			if ix%3:
				city.box(p+Vector3.UP*height,Vector3(d.x+1.13,.42,d.z+1.13),Color("ffc27c") if iz%5 else Color("57aada"),"strip",false,angle)
			if iz%4==0:
				var rot:=Basis(Vector3.UP,angle)
				for k:float in [-1.,1.]:
					city.box(p+rot*Vector3(k*d.x*.48,height*.59,d.z*.51),Vector3(.28,height*.81,.32),Color("9aced6"),"strip",false,angle)
			if ix%5==0:
				city.tube(p+Vector3.UP*height,p+Vector3.UP*(height+16.),.173,Color("bdb8a3"))
				city.ball(p+Vector3.UP*(height+16.),Vector3(.57,.57,.57),Color("ff3921"),"lamp")
			plant(Vector3(ix-22.,floors,iz+27.),rng.randf_range(7.,14.),0)
