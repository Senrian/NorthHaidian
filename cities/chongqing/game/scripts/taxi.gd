extends RefCounted
## City traffic library. The close meshes share the north road chassis and tyres.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const Craft=preload("res://scripts/craft.gd")
const BUS:=5
var mat:Dictionary={}
var detail:Array[Mesh]=[]
var small:Array[Mesh]=[]
var wheels:Mesh
var brake:Mesh
var crown:Mesh
var running:AudioStreamWAV
var pigments:=[]
var tokens:=[]
var distant:=ShaderMaterial.new()
func _paint(name:String,hex:String,roughness:=.27,metal:=.19,glow:=.0):
	var p:=StandardMaterial3D.new()
	p.albedo_color=Color(hex)
	p.roughness=roughness
	p.metallic=metal
	if glow>0.:
		p.emission_enabled=true
		p.emission=Color(hex)
		p.emission_energy_multiplier=glow
	mat[name]=p
	return p
func setup():
	var kit:=preload("res://assets/north_vehicles.res")
	mat=kit.get_meta("palette").duplicate()
	wheels=kit.get_meta("wheel")
	brake=kit.get_meta("stop")
	running=kit.get_meta("noise")
	_paint("cab","ffbe15",.173,.23)
	_paint("coach","ce2e1f",.25,.14)
	_paint("white","f5f5ee",.26,.2)
	_paint("ruby","8b1c13",.31,.17)
	_paint("dot","ffe657",.32,.1,2.18)
	_paint("glazing","192e3e",.143,.59)
	_paint("bright","bfe8fc",.258,.17,.34)
	_paint("bronze","ffedab",.27,.16,.64)
	_paint("dispatch","4bd8a3",.19,.1,1.82)
	_paint("cab_tag","276442",.293,.17)
	_paint("graphite","142329",.74,.09)
	_paint("warm","a4cad2",.19,.33)
	_paint("seat","355884",.58,.1)
	pigments=[mat.cab,mat.finish0,mat.finish1,mat.finish2,mat.finish4,mat.coach]
	var bodies:Array=kit.get_meta("bodies")
	for i in BUS:
		var mesh:ArrayMesh=bodies[1 if i in [2,4] else 0].duplicate()
		for surface in mesh.get_surface_count():
			if mesh.surface_get_material(surface)==mat.paint:mesh.surface_set_material(surface,pigments[i])
		detail.append(mesh)
	detail.append(_bus())
	var cap:=Geo.new(mat)
	cap.box("edge",Vector3(.75,.043,.327),Vector3(0.,1.537,.0))
	cap.box("white",Vector3(.692,.191,.234),Vector3(0.,1.638,.0))
	cap.box("dispatch",Vector3(.616,.136,.239),Vector3(0.,1.639,.0))
	for s:float in [-1.,1.]:
		cap.box("edge",Vector3(.069,.232,.268),Vector3(s*.332,1.611,.0))
		cap.box("cab",Vector3(.076,.188,.277),Vector3(s*.329,1.611,.0))
		for j in 2:
			cap.box("graphite",Vector3(.023,.037,1.35),Vector3(s*.941,.753,-.729+j*1.42))
			cap.box("cab_tag",Vector3(.019,.153,.52),Vector3(s*.964,.853,-.417+j*1.16))
	crown=cap.to_mesh()
	distant.shader=preload("res://shaders/motor.gdshader")
	for i in BUS+1:small.append(_simplified(i))
func light(dark:float):
	mat.day.emission_energy_multiplier=.57+dark*3.28
	mat.tail.emission_energy_multiplier=.24+dark*2.14
	mat.bright.emission_energy_multiplier=.084+dark*.735
	mat.bronze.emission_energy_multiplier=.21+dark
	mat.dispatch.emission_energy_multiplier=.29+dark*1.58
	distant.set_shader_parameter("glow",dark)
func _bus()->ArrayMesh:
	var b:=Geo.new(mat)
	b.box("ruby",Vector3(2.401,1.038,10.22),Vector3(0.,.826,.0))
	b.box("graphite",Vector3(2.337,1.739,10.385),Vector3(0,2.111,.0))
	b.box("coach",Vector3(2.45,.204,10.369),Vector3(0,3.047,.0))
	b.box("white",Vector3(2.423,.104,10.338),Vector3(0,3.18,.0))
	b.box("white",Vector3(1.854,.27,5.885),Vector3(0,3.35,.461))
	b.box("ruby",Vector3(2.32,.365,.105),Vector3(0,2.823,-5.207))
	for z:float in [-1.,1.]:
		var p:=Z*5.18*z
		b.box("coach",Vector3(2.33,.87,.248),p+Y*.83)
		b.box("white",Vector3(2.299,.22,.257),p+Y*.951)
		b.box("graphite",Vector3(.941,.219,.084),p+Z*z*.146+Y*.512)
		b.box("tag",Vector3(.447,.144,.048),p+Z*z*.204+Y*.52)
		b.box("graphite",Vector3(2.107,.358,.096),p+Z*z*.07+Y*2.846)
		b.box("glazing",Vector3(2.255,1.427,.141),p+Y*1.925)
		b.box("edge",Vector3(.077,1.52,.086),p+Z*z*.056+Y*1.892)
		for s:float in [-1.,1.]:
			b.box("edge",Vector3(.53,.237,.103),p+X*s*.852+Z*z*.093+Y*.68)
			b.box("tail" if z>0 else "day",Vector3(.427,.13,.107),p+X*s*.84+Z*z*.136+Y*.68)
			b.box("marker",Vector3(.086,.148,.106),p+X*s*1.09+Z*z*.113+Y*.679)
			b.box("coach",Vector3(.104,2.042,.326),p+X*s*1.167-Z*z*.116+Y*2.012)
			b.box("edge",Vector3(.206,.213,.16),p+X*s*1.108+Z*z*.067+Y*2.858)
			if z<0:
				b.cyl_between("edge",p+X*s*1.124+Y*2.6,p+X*s*1.417+Y*2.415-Z*.24,.036,7)
				b.box("white",Vector3(.167,.412,.106),p+X*s*1.442+Y*2.217-Z*.276)
	for s:float in [-1.,1.]:
		var edge:=X*s*1.2
		b.box("white",Vector3(.064,.279,10.51),edge+Y*1.055)
		b.box("coach",Vector3(.056,.304,10.44),edge+Y*.819)
		b.box("ruby",Vector3(.061,.176,10.479),edge+Y*.417)
		b.box("chrome",Vector3(.07,.047,10.389),edge+Y*.322)
		for j in range(8):
			var dz:=-4.48+j*1.268
			var panel:=edge+Y*2.123+Z*dz
			b.box("glazing",Vector3(.053,1.427,1.207),panel)
			b.box("warm",Vector3(.032,.149,1.156),panel+Y*.583+X*s*.022)
			b.box("edge",Vector3(.066,.077,1.242),panel+Y*.278)
			b.box("graphite",Vector3(.09,1.549,.088),panel-Z*.633)
			b.box("bright",Vector3(.069,.041,1.221),panel+Y*.636)
			if j==4 or (j==0 and s>0.):
				for side:float in [-1.,1.]:
					var door:=edge+Z*dz+X*s*.037+Z*side*.297
					b.box("graphite",Vector3(.091,2.441,.56),door+Y*1.632)
					b.box("glass",Vector3(.091,1.595,.496),door+Y*1.763+X*s*.015)
					b.box("marker",Vector3(.098,.088,.521),door+Y*1.326+X*s*.024)
		for k in 5:
			b.box("edge",Vector3(.087,.031,1.159),edge+Y*(.5+k*.076)+Z*4.426)
		for z:float in [-3.026,3.046]:
			var p:=edge+Z*z
			for j in 10:
				var f:=PI*j*.1
				var g:=f+.31416
				b.cyl_between("tire",p+Vector3(.032*s,.457+.492*sin(f),.499*cos(f)),p+Vector3(.032*s,.457+.492*sin(g),.499*cos(g)),.058,6)
	return b.to_mesh()
func _simplified(i:int)->ArrayMesh:
	var b:=Geo.new(mat)
	var bus:=i==BUS
	var c:String="coach" if bus else ("cab" if i==0 else ["cab","finish0","finish1","finish2","finish4"][i])
	var w:=1.202 if bus else .936
	var d:=5.249 if bus else 2.363
	var mid:=1.34 if bus else 1.022
	var roof:=3.2 if bus else (1.651 if i in [2,4] else 1.506)
	var casing:=d if bus else 1.46
	b.box(c,Vector3(2.*w,mid-.239,d*2.),Y*(mid*.5+.119))
	b.box("glass",Vector3(w*1.88,roof-mid,casing*2.),Y*lerpf(mid,roof,.51)+Z*(0. if bus else .156))
	b.box("white" if bus else c,Vector3(w*1.811,.131,casing*1.873),Y*roof+Z*(0. if bus else .164))
	if i==0:b.box("dispatch",Vector3(.659,.192,.285),Y*(roof+.144))
	for s:float in [-1.,1.]:
		var q:=X*w*s*.74
		b.box("day",Vector3(.397,.143,.100),q-Z*d+Y*.742)
		b.box("tail",Vector3(.442,.175,.098),q+Z*d+Y*.84)
		for z:float in [-1.,1.]:
			var p:=X*w*s+Z*z*(3. if bus else 1.364)
			var r:=.436 if bus else .332
			b.cyl_between("tire",p+Y*r+X*s*.063,p+Y*r-X*s*.208,r,9)
	if bus:
		for j in range(8):b.box("graphite",Vector3(2.34,1.644,.05),Vector3(.0,2.15,-4.63+j*1.284))
		b.box("bright",Vector3(2.34,.151,d*2.),Y*2.744)
	var source:=b.to_mesh()
	var result:=SurfaceTool.new()
	result.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in source.get_surface_count():
		var part:StandardMaterial3D=source.surface_get_material(j)
		var a:=source.surface_get_arrays(j)
		var colors:=part.albedo_color.srgb_to_linear()
		colors.a=.9 if part.emission_enabled else 0.
		var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array(range(a[Mesh.ARRAY_VERTEX].size()))
		for n in indices:
			result.set_color(colors)
			result.set_normal(a[Mesh.ARRAY_NORMAL][n])
			result.add_vertex(a[Mesh.ARRAY_VERTEX][n])
	result.index()
	var out:=result.commit()
	out.surface_set_material(0,distant)
	return out

func full(i:int,id:int)->Dictionary:
	var root:=MeshInstance3D.new()
	root.mesh=detail[i]
	root.layers=2
	var bus:=i==BUS
	var tires:=[]
	for j in 4:
		var tire:=MeshInstance3D.new()
		tire.mesh=wheels
		root.add_child(tire)
		var x:=(-1. if j%2==0 else 1.)*(1.102 if bus else .794)
		var z:=(-1. if j<2 else 1.)*(3.035 if bus else 1.375)
		tire.position=Vector3(x,.446 if bus else .337,z)
		tire.layers=2
		tires.append(tire)
	var c:=Craft.new(root,true)
	var plate:String="渝A·"+["D","E","S","F","A","K"][i]+"%05d"%(10003+(id*20753)%87654)
	var tail:=MeshInstance3D.new()
	tail.mesh=brake
	root.add_child(tail)
	tail.layers=2
	if i==0:
		var lamp:=MeshInstance3D.new()
		lamp.mesh=crown
		root.add_child(lamp)
		lamp.layers=2
	for f:float in [-1.,1.]:
		var rot:=PI if f<0. else .0
		var code:="262    朝 天 门" if id%2==0 else "375    南 滨 路"
		if bus:
			c.signboard(code,Vector3(.0,2.84,5.313*f),rot,.229,Color("ffbe47"),false,67.)
			c.signboard(plate,Vector3(.0,.513,f*5.399),rot,.063,Color("0d1c2b"),false,18.)
		else:
			c.signboard(plate,Vector3(.0,.565,2.387 if f>0. else -2.439),rot,.071,Color("0d1c2b"),false,19.)
		if i==0:
			c.signboard("空 车",Vector3(0.,1.643,f*.126),rot,.114,Color("142023"),false,25.)
			c.signboard("出 租 汽 车",Vector3(f*.98,.85,-.414),f*PI*.5,.078,Color("f7f1e3"),false,23.)
	var sound:=AudioStreamPlayer3D.new()
	sound.stream=running
	sound.volume_db=-19.
	sound.unit_size=3.4
	sound.max_distance=46.
	root.add_child(sound)
	return {"body":root,"sound":sound,"stop":tail,"wheels":tires}
