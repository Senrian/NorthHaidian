extends RefCounted
## World-space batches with paired LOD bounds. The detailed and proxy meshes of
## one patch have the same origin and cell, so both switch on the same frame.
var specs:Dictionary={}
var groups:Dictionary={}
var count:=0
var pegs:=PackedVector3Array()
var draws:=0
var grazing:Array[ShaderMaterial]=[]
var weather:Array[ShaderMaterial]=[]
var noise:Texture2D
var bank:ShaderMaterial
var stone:ShaderMaterial
var masonry:ShaderMaterial
var hill:ShaderMaterial
var climate:=-1
var old_eye:=Vector3.INF
const U:=Vector3.UP
const Flora=preload("res://scripts/habitat.gd")
const Shores=preload("res://scripts/islets.gd")
const Stream=preload("res://scripts/creek.gd")
const Lotus=preload("res://scripts/royal_gardens_lotus.gd")
const Willow=preload("res://scripts/royal_gardens_willow.gd")
const LandShader=preload("res://scripts/royal_gardens_land.gdshader")
const LotusShader=preload("res://scripts/royal_gardens_lotus.gdshader")
const WillowShader=preload("res://scripts/royal_gardens_willow.gdshader")

class Form:
	var name:String
	var mesh:Mesh
	var paint:Material
	var span:float
	var proxy:Mesh
	var lod:float
	var cell:float
	var reach:float
	var center:Vector3
	var shadows:bool
	var index:int

func register(key:String,shape:Mesh,paint:Material,cell:float,reach:float,shadow:bool,proxy:Mesh=null,lod:=.0,span:=1.,center:=Vector3.ZERO)->void:
	var f:=Form.new()
	f.name=key
	f.mesh=shape
	f.proxy=proxy
	f.lod=lod
	f.paint=paint
	f.cell=cell
	f.reach=reach
	f.center=center
	f.span=span
	f.shadows=shadow
	f.index=specs.size()
	specs[key]=f

func prepare(h)->void:
	var stream=h.get_node("Creek")
	var shore=h.get_node("Islets")
	noise=stream.stream.get_shader_parameter("current_map")
	for i in 4:
		var mat:=ShaderMaterial.new()
		mat.shader=LandShader
		mat.set_shader_parameter("domain",i)
		mat.set_shader_parameter("noise_field",noise)
		for key in ["humus","humus_n","shingles","shingles_n","clover","clover_n"]:
			mat.set_shader_parameter(key,stream.gravel.get_shader_parameter(key))
		mat.set_shader_parameter("stone",stream.rock.get_shader_parameter("rock_pigment"))
		mat.set_shader_parameter("stone_n",stream.rock.get_shader_parameter("rock_normal"))
		mat.set_shader_parameter("seam",h.world.north.material.get_shader_parameter("rock"))
		var cut:StandardMaterial3D=h.mats.d.main_stone
		mat.set_shader_parameter("ashlar",cut.albedo_texture)
		mat.set_shader_parameter("ashlar_n",cut.normal_texture)
		match i:
			0:hill=mat
			1:bank=mat
			2:stone=mat
			3:masonry=mat
		weather.append(mat)
	var far_rock:ShaderMaterial=stone.duplicate()
	far_rock.set_shader_parameter("domain",4)
	weather.append(far_rock)
	for i in 6:
		var model:Array=stream.forms[Stream.ROCK+i]
		var approx:=preload("res://scripts/royal_gardens_proxy.gd").silhouette(model[0],far_rock)
		register("stone"+str(i),model[0],stone,31.,119.,true,approx,39.,model[2],model[3])
		# Gravel and small toe stones share a denser scan silhouette. A
		# nearby boulder should not promote its whole shoal to full detail.
		var medium:=preload("res://scripts/royal_gardens_proxy.gd").silhouette(model[0],far_rock,2.09)
		register("riprap"+str(i),medium,null,35.,71.,false,null,.0,model[2],model[3])
	var chips:Array=stream.forms[Stream.CHIPS]
	var chipcoat:ShaderMaterial=chips[1].duplicate()
	weather.append(chipcoat)
	register("chips",chips[0],chipcoat,25.,59.,false,null,0.,chips[2],chips[3])
	for row in [["fern",Flora.FERN,44.],["violet",Flora.VIOLET,34.],["briar",Flora.BRUSH,62.],
		["aster",Flora.BLOSSOM,56.],["drape",Stream.BENT,47.],["blade",Flora.TALL,44.]]:
		_herb(row,stream.forms[row[1]],stream.grove.motion)
	for row in [["reed",Shores.REED,92.],["rush",Shores.SEDGE,81.],["straw",Shores.STRAW,77.]]:
		_herb(row,shore.forms[row[1]],stream.grove.motion)

func _herb(row:Array,model:Array,motion)->void:
	var dye:ShaderMaterial=model[1].duplicate()
	dye.set_shader_parameter("reach",row[2])
	dye.set_shader_parameter("lakeside",true)
	motion.bind(dye)
	grazing.append(dye)
	weather.append(dye)
	register(row[0],model[0],dye,31.,row[2]+11.,false,null,0.,model[2],model[3])

func orchids()->void:
	var mat:=ShaderMaterial.new()
	mat.shader=LotusShader
	mat.set_shader_parameter("grain",noise)
	weather.append(mat)
	var forms:=Lotus.new()
	for i in 6:
		var fine:=forms.clump(i,false,mat)
		var low:=forms.clump(i,true,mat)
		pegs.append(forms.tip_offset)
		register("lotus"+str(i),fine,null,28.,122.,true,low,24.)

func canopy(lib:Resource)->void:
	var mat:=ShaderMaterial.new()
	mat.shader=WillowShader
	mat.set_shader_parameter("branch_map",preload("res://assets/crown/willow.png"))
	weather.append(mat)
	var shape:=Willow.new()
	for kind in ["willow","pine","juniper","blossom","poplar","round","shrub","ginkgo","maple"]:
		if not lib.has_meta(kind):continue
		var family:Array=lib.get_meta(kind)
		for i in 2:
			var trees:Array=family[i%family.size()]
			var hedge:bool=kind=="shrub"
			register(kind+str(i),trees[0],null,74.,126. if hedge else 371.,true,trees[1],49. if hedge else 88.)
			if kind=="willow":
				var drape:=shape.build(trees[0],i,mat)
				register("switch"+str(i),drape,null,41.,74.,false)

func place(key:String,p:Vector3,span:float,stretch:float,yaw:float,ink:Color,up:=U)->void:
	if not specs.has(key):return
	var spec:Form=specs[key]
	var amount:=span/spec.span
	var orientation:=Basis(Quaternion(U,up))*Basis(U,yaw)
	var b:=orientation.scaled_local(Vector3(amount,amount*stretch,amount))
	var pose:=Transform3D(b,p-b*spec.center)
	var index:=Vector3i(spec.index,floori(p.x/spec.cell),floori(p.z/spec.cell))
	if not groups.has(index):groups[index]=[spec,[]]
	var pair:Array=groups[index][1]
	pair.append(pose)
	pair.append(ink)
	count+=1

func emit(parent:Node3D)->void:
	for k:Vector3i in groups:
		var spec:Form=groups[k][0]
		var items:Array=groups[k][1]
		var box:=AABB()
		var pivot:Transform3D=items[0]
		var base:=spec.mesh.get_aabb()
		if spec.proxy:base=base.merge(spec.proxy.get_aabb())
		box=pivot*base
		var amount:=items.size()/2
		var buf:=PackedFloat32Array()
		buf.resize(amount*16)
		for i in amount:
			var pose:Transform3D=items[i*2]
			var b:=pose.basis
			var tint:Color=items[i*2+1]
			box=box.merge(pose*base)
			var j:=i*16
			buf[j]=b.x.x
			buf[j+1]=b.y.x
			buf[j+2]=b.z.x
			buf[j+3]=pose.origin.x
			buf[j+4]=b.x.y
			buf[j+5]=b.y.y
			buf[j+6]=b.z.y
			buf[j+7]=pose.origin.y
			buf[j+8]=b.x.z
			buf[j+9]=b.y.z
			buf[j+10]=b.z.z
			buf[j+11]=pose.origin.z
			buf[j+12]=tint.r
			buf[j+13]=tint.g
			buf[j+14]=tint.b
			buf[j+15]=tint.a
		for j in (2 if spec.proxy else 1):
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=spec.proxy if j else spec.mesh
			mm.use_custom_data=true
			mm.instance_count=amount
			mm.buffer=buf
			var mi:=MultiMeshInstance3D.new()
			mi.name=spec.name+"_"+str(k.y)+"_"+str(k.z)+"_"+str(j)
			mi.multimesh=mm
			mi.custom_aabb=box.grow(.56)
			if spec.paint and j==0:mi.material_override=spec.paint
			if spec.name.begins_with("stone"):mi.lod_bias=.491
			mi.visibility_range_begin=spec.lod if j else 0.
			mi.visibility_range_end=spec.lod if spec.proxy and j==0 else spec.reach
			if not spec.proxy:mi.visibility_range_end_margin=3.
			mi.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
			if not spec.shadows or j:mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(mi)
			draws+=1
	groups.clear()

func refresh(eye:Vector3,sky:int)->void:
	if climate!=sky:
		climate=sky
		for mat in weather:
			mat.set_shader_parameter("season",1. if sky==1 else .0)
			mat.set_shader_parameter("wet",1. if sky>=2 else .0)
	if old_eye.distance_squared_to(eye)>.025:
		old_eye=eye
		for mat in grazing:mat.set_shader_parameter("eye",eye)
