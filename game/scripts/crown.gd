extends RefCounted
# Each profile controls a botanical leaf atlas, linear coverage threshold,
# sRGB pigmentation, and the springiness of the distal leaves.
const PROFILE:={
 "green":["elm",.89,"547737",.045],
 "dark":["poplar",.88,"405f31",.049],
 "ginkgo":["fan",.96,"7c8c36",.038],
 "willow":["willow",.718,"6c783f",.081],
 "plane":["plane",.876,"637e3c",.041],
 "pine":["pine",.675,"405837",.032],
 "maple":["maple",.852,"88422d",.049],
 "blossom":["blossom",.854,"748a43",.071],
 "autumn":["elm",.837,"9f722b",.041]
}
static func decorate(lib:Dictionary)->void:
	for code:String in PROFILE:
		var x:Array=PROFILE[code]
		if not lib.has("card_"+code):continue
		var m:ShaderMaterial=lib["card_"+code]
		m.set_shader_parameter("branch_map",load("res://assets/crown/"+x[0]+".png"))
		m.set_shader_parameter("tint",Color(x[2]))
		m.set_shader_parameter("wind_strength",x[3])
		m.set_shader_parameter("grace",x[1])
		m.set_shader_parameter("flowering",code=="blossom")
		m.set_shader_parameter("detailed",true)
		m.set_shader_parameter("evergreen",1. if code=="pine" else .0)

static func library(lib:Dictionary)->Resource:
	var db=load("res://assets/crown/boughs.res")
	if not lib.has("branch_skin"):
		var trunks:=ShaderMaterial.new()
		trunks.resource_name="branch_skin"
		trunks.shader=preload("res://shaders/bough.gdshader")
		trunks.set_shader_parameter("bark",lib.bark.albedo_texture)
		trunks.set_shader_parameter("fissure",lib.bark.normal_texture)
		var hill=preload("res://scripts/baiwang.gd")
		hill._read_grid()
		var img:=Image.create_from_data(hill.WIDTH,hill.DEPTH,false,Image.FORMAT_RF,hill._elevations.to_byte_array())
		trunks.set_shader_parameter("contour",ImageTexture.create_from_image(img))
		lib.branch_skin=trunks
	for kind in Arch.CROWNS:
		if not db.has_meta(kind):continue
		for pair in db.get_meta(kind):
			for m:ArrayMesh in pair:
				for i in m.get_surface_count():
					var key:String=m.surface_get_name(i)
					m.surface_set_material(i,lib.branch_skin if key=="bark" and m==pair[0] else lib[key])
	return db

static func install(world)->void:
	var lib:Dictionary=world.mats.d
	decorate(lib)
	var db:=library(lib)
	var known:Dictionary={}
	for s:String in PROFILE:
		if lib.has("card_"+s):known[lib["card_"+s]]=s
	var species:Dictionary={"green":"round","dark":"poplar","pine":"pine"}
	var assigned:Dictionary={}
	var totals:Dictionary={}
	var total:=0
	var batches:Array=world.trees_root.get_children()
	var north=world.north.terrain.get_node_or_null("YanshanWoods")
	if north:batches.append_array(north.get_children())
	var _variant:=0
	for inst in batches:
		if not inst is MultiMeshInstance3D or inst.visibility_range_end not in [133.,144.,900.]:continue
		var mm:MultiMesh=inst.multimesh
		var mesh:Mesh=mm.mesh
		if not assigned.has(mesh):
			var kind:=""
			for i in mesh.get_surface_count():
				var m:Material=mesh.surface_get_material(i)
				if known.has(m):
					var code:String=known[m]
					kind=species.get(code,code)
					if code=="dark" and mesh.get_aabb().size.y<3.:kind="shrub"
					if code=="pine":
						if mesh.get_aabb().size.x<5.82:kind="juniper"
					break
			if not Arch.CROWNS.has(kind):continue
			assigned[mesh]=kind
		var form:String=assigned[mesh]
		if inst.visibility_range_end!=900.:
			_variant=(_variant+1)%3
			totals[form]=totals.get(form,0)+mm.instance_count
			total+=mm.instance_count
		mm.mesh=db.get_meta(form)[_variant][1 if inst.visibility_range_end==900. else 0]
	_range_details(world)
	print("[Crown] ",totals," · ",total," trees")


static func _range_details(world)->void:
	# Traffic is simulated over the entire route, but individual tyres,
	# trim, and tiny props do not need separate draws kilometres away.
	for v in world.vehicles:
		if v.get("kind","") in ["rail","orbit"]:continue
		var root:Node3D=v.node
		var children:=root.find_children("*","MeshInstance3D",true,false)
		if root is MeshInstance3D:children.append(root)
		for mi in children:
			if mi.visibility_range_end!=0.:continue
			var reach:=clampf(mi.get_aabb().size.length()*67.,263.,518.)
			mi.visibility_range_end=reach
			mi.visibility_range_end_margin=19.
	for child in world.props_root.get_children():
		if child is MeshInstance3D and child.mesh and child.visibility_range_end==0.:
			var r:float=child.get_aabb().size.length()*maxf(child.scale.x,maxf(child.scale.y,child.scale.z))
			if r>0. and r<19.:
				child.visibility_range_end=clampf(r*83.,269.,588.)
				child.visibility_range_end_margin=21.
