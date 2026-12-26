extends RefCounted
## Recover the exact lamp stations used in the original packed path.
## Flanged feet and foundations extend through both sides of a steep slope.
const Hill=preload("res://scripts/baiwang.gd")
const Ridge=preload("res://scripts/ridge_park.gd")
const UP:=Vector3.UP
static func install(h)->void:
	var palette:Dictionary=h.yard.mats.duplicate()
	for row in [["oxide","423a35",.41,.759],["screw","746b5e",.69,.521],["rim","262928",.51,.71],["foot","a19c93",.02,.864]]:
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(row[1])
		m.roughness=row[3]
		m.metallic=row[2]
		m.uv1_triplanar=true
		m.uv1_scale=Vector3.ONE*(4.32 if row[0]!="foot" else 1.22)
		m.albedo_texture=load("res://assets/yard/gravel_floor_02_Diffuse.jpg")
		m.normal_enabled=true
		m.normal_texture=load("res://assets/yard/gravel_floor_02_nor_gl.jpg")
		m.normal_scale=.57 if row[0]=="foot" else .088
		palette[row[0]]=m
	var g:=Geo.new(palette)
	g.cyl("foot",.187,.189,.647,Vector3(0,-.59,0),9)
	g.cyl("foot",.181,.187,.012,UP*.057,9)
	g.cyl("oxide",.16,.16,.018,UP*.069,20)
	g.cyl("rim",.118,.135,.048,UP*.087,20)
	g.cyl("oxide",.099,.115,.236,UP*.126,18)
	for j in 4:
		var angle:=j*PI*.5
		var at:=Vector3(cos(angle),0.,sin(angle))
		g.cyl("screw",.011,.011,.014,at*.145+UP*.087,6)
		g.cyl("rim",.005,.005,.174,at*.096+UP*.91,7)
		# Shaded ring at the lower air vent.
		g.cyl("screw",.004,.004,.017,at*.103+UP*.892,6)
	g.cyl("rim",.098,.103,.582,UP*.327,20)
	for pair in [[.863,.102,.006],[.899,.104,.011],[.982,.096,.003],[1.08,.115,.006],[.327,.106,.008]]:
		g.torus("oxide",pair[1],pair[2],UP*pair[0],Basis.IDENTITY,24,6)
	g.cyl("rim",.086,.126,.082,UP*1.083,20)
	g.cyl("oxide",.031,.086,.009,UP*1.165,20)
	g.cyl("screw",.013,.016,.004,UP*1.174,12)
	var shell:=g.to_mesh()
	var sites:Array[Vector3]=[]
	for k in 2:
		var trail:PackedVector2Array=h.world.map_data.trails[k]
		for i in range(8 if k==0 else 27,trail.size()-7,6):
			var p:=trail[i]
			if p.distance_to(Ridge.TOP)<20.:continue
			var tangent:=(trail[i+1]-trail[i-1]).normalized()
			var normal:=tangent.orthogonal()*(2.46 if k==0 else 2.18)
			var a:=p+normal
			var b:=p-normal
			if Hill.height(a.x,a.y)<Hill.height(b.x,b.y):a=b
			if Hill.path_distance(a.x,a.y)<1.94:continue
			if minf(a.distance_to(Ridge.REST[0]),minf(a.distance_to(Ridge.REST[1]),a.distance_to(Ridge.REST[2])))<6.45:continue
			sites.append(Vector3(a.x,Hill.height(a.x,a.y),a.y))
	# Individual instances allow tight range and shadow culling around bends.
	var batch:=Node3D.new()
	batch.name="Footlights"
	h.add_child(batch)
	for spot in sites:
		var item:=MeshInstance3D.new()
		item.mesh=shell
		item.position=spot
		item.visibility_range_end=52.
		item.visibility_range_end_margin=6.7
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.add_child(item)
	print("[Slope] ",sites.size()," lamp foundations")
