extends RefCounted
## Render a small stand of cut stalks as one repeatable patch, with height and colour jitter.
static func patch(rng:RandomNumberGenerator,mat:Material)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	for i in 14:
		var root:=Vector3(rng.randf_range(-.43,.43),0.,rng.randf_range(-.43,.43))
		var h:=rng.randf_range(.69,.98)
		for j in 6:
			var a:=2.39996*j+i
			var along:=Vector3(sin(a),0.,cos(a))
			var width:=along.cross(Vector3.UP)*(.021 if j==5 else .044)
			var high:=h if j==5 else rng.randf_range(.47,.95)*h
			var reach:=.095 if j==5 else rng.randf_range(.24,.45)
			var mid:=root+along*reach*.29+Vector3.UP*high*.79
			var tip:=root+along*reach+Vector3.UP*high
			var green:=Color(.28,.35,.045)*rng.randf_range(.75,1.13)
			var seed:=Color(.78,.57,.155)
			var pts:=[root-width,root+width,mid-width,mid+width,tip]
			var colors:=[green*.17,green*.22,green*.78,green,green*1.09]
			if j==5:
				colors[2]=seed*.59
				colors[3]=seed*.77
				colors[4]=seed
			st.set_normal(along)
			for index in [0,1,2,1,3,2,2,3,4]:
				st.set_color(colors[index])
				st.add_vertex(pts[index])
	return st.commit()

static func sow(w:CampusWorld,g:Geo)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=5502
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/grain.gdshader")
	var mesh:=patch(rng,mat)
	for i in 15:
		var x:=-1690.+34.*i
		var strips:=[[x,32.]]
		if i==8:strips=[[-1428.1,11.6],[-1407.,11.5]]
		for strip in strips:
			var width:float=strip[1]
			var center:float=strip[0]
			g.box("field" if i%3 else "garden_hill",Vector3(width,.065,207),Vector3(center,.025,-988))
			var tint:Color=[Color(.77,.98,.49),Color(1.6,1.23,.82),Color(1.18,1.21,.63),Color(1.93,1.32,.84)][i%4]
			var nx:=int(width/.91)
			for sec in 6:
				var mm:=MultiMesh.new()
				mm.transform_format=MultiMesh.TRANSFORM_3D
				mm.use_colors=true
				mm.mesh=mesh
				mm.instance_count=nx*38
				for ix in nx:
					for iz in 38:
						var u:=(ix+.5)/nx
						var v:=(iz+.5)/38.
						var p:=Vector3((u-.5)*width,.05,(v-.5)*34.5)
						var h:=rng.randf_range(.91,1.24)*(1.0+.15*sin(sec*1.7+p.x*.57+p.z*.28))
						var basis:=Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3(1.,h,1.))
						mm.set_instance_transform(ix*38+iz,Transform3D(basis,p))
						var color:=tint*rng.randf_range(.84,1.14)
						color.a=1.
						mm.set_instance_color(ix*38+iz,color)
				var m:=MultiMeshInstance3D.new()
				m.multimesh=mm
				m.position=Vector3(center,0.,-988.+(sec-2.5)*34.5)
				m.visibility_range_end=113.
				m.visibility_range_end_margin=7.
				m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				w.props_root.add_child(m)
	# Low fences and thin irrigation ditches alongside the main track.
	for x in [-1421.65,-1413.33]:
		g.box("lake_rock",Vector3(.91,.08,207.),Vector3(x,.021,-988.))
		g.box("water",Vector3(.62,.07,207.),Vector3(x,.039,-988.))
		for i in 69:
			if i%14 in [0,1]:continue
			var z:=-1090.+i*3.
			var px:float=x+.58*signf(-1417.5-x)
			g.cyl("wood_mid",.05,.075,.92,Vector3(px,0.,z),7)
			for y in [.41,.77]:
				g.box("wood_dark",Vector3(.066,.08,3.06),Vector3(px,y,z+1.5))
	for x in [-1420.64,-1414.32]:
		for i in 17:
			NorthArc._tree(w,x,-1090.+i*12.55,"poplar",rng.randf_range(1.04,1.5))
		for i in 84:
			if i%5==0:continue
			NorthArc._tree(w,x,-1090.+i*2.42,"shrub",rng.randf_range(.28,.88))
	for row in 2:
		for i in 47:
			NorthArc._tree(w,-1707+11.*i,-1096.-row*12.,"plane" if row==0 else "poplar",1.5)
	for i in 13:
		var x:=-1684.+i*39.
		if absf(x+1417.)<19.:continue
		for s in [-1.,1.]:
			g.box("facade_white",Vector3(8.2,.11,60),Vector3(x+s*4,2.83,-1157.),0.,0.,-s*.208)
			g.box("cream_stone",Vector3(.19,2.,60),Vector3(x+8*s,1.,-1157.))
			for j in 21:
				g.box("steel_gray",Vector3(8.3,.081,.072),Vector3(x+s*4,2.925,-1187.+j*3),0.,0.,-s*.208)
			g.box("glass_cool",Vector3(16.,2.54,.17),Vector3(x,1.24,-1157+s*30.))
		w._add_box_collider(Vector3(x,1.3,-1157),Vector3(16,2.6,60))
		w._record_building(Rect2(x-8,-1187,16,60),Color(.55,.63,.66),"温室")

