extends Node3D
## Xinghuawu. All dimensions in metres. The central lane runs along X.
const O:=Vector3(-2400.,36.,-990.)
const MILL:=Vector3(-3.31,.0,-9.67)
const WELL:=Vector3(3.72,.0,-8.96)
const TEA:=Vector3(.62,.0,-16.06)
const GATE:=-6.14
const F:=.068
const Cloth:=preload("res://scripts/pleated_fabric.gd")
const TILE:=preload("res://assets/farm_eaves.res")
var hub
var yard
var terrain
var m:Dictionary
var rng:=RandomNumberGenerator.new()
var g:Geo
var d:Geo
var sh:Geo
var bodies:=StaticBody3D.new()
var warm:Array[OmniLight3D]=[]
var chimneys:Array[Node3D]=[]
var canopies:Dictionary={}
var trunks:Dictionary={}
var ribbing:Mesh
var roof_instances:Array[Transform3D]=[]
var flowers:Array[Vector3]=[]
var kettle:=Node3D.new()
var tea_level:=Node3D.new()
var stream:=Node3D.new()
var brewing:=false
var wheel:=Node3D.new()
var flour:=Node3D.new()
var mill_busy:=false
var reel:=Node3D.new()
var rope:=Node3D.new()
var pail:=Node3D.new()
var cranking:=false
var raised:=false
var _timer:=.0
var rain:=-1
var glow:=-1.

static func install(h,west)->void:
	if west.has_node("ApricotHamlet"):return
	var hamlet:=new()
	hamlet.name="ApricotHamlet"
	hamlet.position=O
	hamlet.terrain=west
	hamlet.hub=h
	hamlet.yard=h.yard
	west.add_child(hamlet)
	hamlet._make()

func _make()->void:
	rng.seed=711832
	_palette()
	bodies.name="Foundations"
	add_child(bodies)
	g=Geo.new(m)
	d=Geo.new(m)
	sh=Geo.new(m)
	_patio()
	_hall()
	_gate()
	_group("OpenTeaHouse",465.,108.)
	_village()
	_table()
	_mill()
	_well()
	_laundry()
	_planters()
	_group("Workshop",90.,64.)
	_orchard()
	_scatter()
	_finish_trees()
	_batch(sh,"SoftContact",73.,false)
	hub.zone("apricot_hall",AABB(O+Vector3(-6.51,-.17,-20.32),Vector3(13.02,3.98,7.39)))
	hub.action("apricot_mill",O+MILL+Vector3.UP*.94,2.39,"转动石磨，磨一把小米",_grind)
	hub.action("apricot_well",O+WELL+Vector3(.16,1.25,.0),2.36,"摇轱辘提水",_draw_water)
	hub.action("apricot_tea",O+TEA+Vector3.UP*.88,2.23,"坐下喝碗杏花茶",_sit)
	_update_day(true)
	g=null
	d=null
	sh=null

func _std(key:String,tint:String,rough:=.78)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(tint)
	mat.roughness=rough
	m[key]=mat
	return mat

func _palette()->void:
	m=yard.mats.duplicate()
	var tea_mats:Dictionary=hub.get_node("LakeHouse").m
	for key:String in ["post","edge","rafter","bamboo","lath","glaze","ivory","blue","jade","fired","tea","wire","paper","steel","petal"]:m[key]=tea_mats[key]
	# Deliberately independent of the farmhouse's distance-streamed materials.
	for row in [["pantile","farm_slate_floor_03"],["wash","farm_dark_brick_wall"]]:
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://shaders/farm_clay.gdshader") if row[0]=="pantile" else preload("res://scripts/west_hamlet_wall.gdshader")
		var prefix:String="res://assets/"+row[1]
		mat.set_shader_parameter("albedo",load(prefix+"_Diffuse.jpg"))
		mat.set_shader_parameter("normal_tex",load(prefix+"_nor_gl.jpg"))
		mat.set_shader_parameter("rough",load(prefix+"_Rough.jpg"))
		m[row[0]]=mat
	m.wash.set_shader_parameter("plaster",load("res://assets/surface/white_plaster_02_Diffuse.jpg"))
	m.wash.set_shader_parameter("lime_n",load("res://assets/surface/white_plaster_02_nor_gl.jpg"))
	var exposed:ShaderMaterial=m.wash.duplicate()
	exposed.set_shader_parameter("exposed",1.)
	m.soot=exposed
	for row in [["sprig","64843d"],["oxide","8c3322"],["gallery","493229"],["meal","d2aa61"],["porcelain","eee4d0"],["jug","596a61"],["darkwater","1b2220"],["inkblue","304458"],["apricot","d6813f"],["gold","d3a667"]]:
		_std(row[0],row[1])
	m.porcelain.roughness=.28
	m.jug.roughness=.31
	m.darkwater.roughness=.132
	var pane:=_std("paperpane","6b6860",.37)
	pane.emission_enabled=true
	pane.emission=Color("f7af6d")
	pane.albedo_texture=load("res://assets/farm_quatrefoil_jacquard_fabric_Diffuse.jpg")
	pane.uv1_triplanar=true
	pane.uv1_scale=Vector3.ONE*.68
	for row in [["indigo","354565"],["muslin","f9e7c6"],["dyed","853025"]]:
		var cloth:=_std(row[0],row[1])
		cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
		cloth.albedo_texture=load("res://assets/farm_fabric_pattern_07_Diffuse.jpg")
		cloth.normal_enabled=true
		cloth.normal_texture=load("res://assets/farm_fabric_pattern_07_nor_gl.jpg")
		cloth.normal_scale=.47
		cloth.uv1_scale=Vector3.ONE*1.72
	var deck:=_std("deck","3a4042")
	deck.cull_mode=BaseMaterial3D.CULL_DISABLED
	var shadow:=ShaderMaterial.new()
	shadow.shader=preload("res://shaders/lake_shadow.gdshader")
	shadow.set_shader_parameter("density",.608)
	m.touch=shadow
	for row in [["ember","ae220e","ed401e"],["honey","ca8e49","fcad5c"]]:
		var lantern:=_std(row[0],row[1])
		lantern.emission_enabled=true
		lantern.emission=Color(row[2])

func _batch(b:Geo,title:String,far:float,cast:=true,root:Node3D=null)->void:
	var node:=b.commit(self if root==null else root,title,cast)
	if node:
		node.visibility_range_end=far
		node.visibility_range_end_margin=minf(18.,far*.092)

func _group(title:String,far:float,near:float)->void:
	_batch(g,title,far)
	_batch(d,title+"Details",near)
	if roof_instances.size()>0:
		# The close tile scan is 94k triangles. Cull it per cottage, not as
		# a village-wide batch. Low-profile rolls stay on the deck behind it.
		if ribbing==null:ribbing=_rib_mesh()
		_many(ribbing,roof_instances,title+"Ribs",.0,142.)
		for xf:Transform3D in roof_instances:
			var sheet:=MeshInstance3D.new()
			sheet.mesh=TILE
			sheet.transform=xf
			sheet.material_override=m.pantile
			sheet.visibility_range_end=43. if title=="OpenTeaHouse" else 19.
			sheet.visibility_range_end_margin=2.7
			add_child(sheet)
		roof_instances.clear()

func _many(mesh:Mesh,forms:Array,title:String,lo:float,hi:float,mat:Material=null)->void:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=forms.size()
	for i in forms.size():mm.set_instance_transform(i,forms[i])
	var node:=MultiMeshInstance3D.new()
	node.name=title
	node.multimesh=mm
	node.visibility_range_begin=lo
	node.visibility_range_end=hi
	node.visibility_range_begin_margin=4. if lo>0. else .0
	node.visibility_range_end_margin=4.
	if mat:node.material_override=mat
	if lo>=110.:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _body(c:Vector3,size:Vector3,yaw:=.0)->void:
	var part:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=size
	part.shape=box
	part.transform=g._cur()*Transform3D(Basis(Vector3.UP,yaw),c)
	bodies.add_child(part)

func _contact(p:Vector3,w:float,l:float)->void:
	sh.card("touch",g._cur()*p,g._cur().basis.x,-g._cur().basis.z,w,l)

func _model(id:String,p:Vector3,tall:float,rot:=.0,part:=-1,reach:=51.)->Node3D:
	return yard.model(self,id,p,tall,rot,part,reach)

func _sign(text:String,p:Vector3,sz:float,tint:="eac885",yaw:=.0)->void:
	var lab:=Label3D.new()
	lab.font=hub.mats.get_font("serif_bold")
	lab.font_size=112
	lab.pixel_size=sz/112.
	lab.text=text
	lab.modulate=Color(tint)
	lab.outline_size=0
	lab.rotation.y=yaw
	lab.double_sided=false
	lab.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lab.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	lab.position=p
	lab.visibility_range_end=clampf(sz*212.,11.,72.)
	lab.visibility_range_end_margin=2.
	add_child(lab)

func _lamp(p:Vector3,radius:float,power:float)->void:
	var light:=OmniLight3D.new()
	light.position=p
	light.light_color=Color("ffc78f")
	light.omni_range=radius
	light.omni_attenuation=1.28
	light.light_specular=.24
	light.shadow_enabled=false
	light.distance_fade_enabled=true
	light.distance_fade_begin=22.
	light.distance_fade_length=18.
	light.set_meta("power",power)
	warm.append(light)
	add_child(light)

func _vapour(p:Vector3,w:float,height:float,stack:=false)->void:
	var jet:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(w,height)
	jet.mesh=quad
	var vapour:=ShaderMaterial.new()
	vapour.shader=preload("res://shaders/lake_vapour.gdshader")
	jet.material_override=vapour
	jet.position=p+Vector3.UP*height*.48
	jet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	jet.visibility_range_end=91. if stack else 12.
	jet.extra_cull_margin=w*.54
	if stack:chimneys.append(jet)
	add_child(jet)

func _patio()->void:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/west_hamlet_floor.gdshader")
	for entry in [["flags","grey_stone_path"],["dust","grass_path_3"],["grit","gravel_floor_02"],["weeds","flower_scattered_dirt"]]:
		var path:String="res://assets/yard/"+entry[1]
		mat.set_shader_parameter(entry[0],load(path+"_Diffuse.jpg"))
		mat.set_shader_parameter(entry[0]+"_n",load(path+"_nor_gl.jpg"))
	m.apron=mat
	var base:=PlaneMesh.new()
	base.size=Vector2(17.8,17.1)
	var node:=MeshInstance3D.new()
	node.name="RakedCourtyard"
	node.position=Vector3(.0,.021,-11.91)
	node.mesh=base
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end=178.
	add_child(node)

func _course(x:float,z:float)->Vector3:
	var u:=absf(z)/4.139
	var rim:=pow(maxf(.0,(absf(x)-6.116)/1.18),2.37)
	return Vector3(x,5.613-1.949*u-.237*sin(u*PI)+.162*rim*u*u,z)

func _roof(w:float,eave:float,rise:float,extent:float)->void:
	# A dark wooden deck and ridge stay in the silhouette at distance.
	# Close by, the common fired-clay sheet adds every lap and end seal.
	var k:=Vector3(w/6.71,rise/1.949,extent/4.139)
	var frame:=Transform3D(Basis.from_scale(k),Vector3.UP*(eave-3.664*k.y))
	var surface:=g._cur()*frame
	roof_instances.append(surface)
	g.push(frame)
	d.push(frame)
	var lines:=[-7.232,-6.68,-6.112,6.112,6.68,7.232]
	for s:float in [-1.,1.]:
		for j in 6:
			var z:=s*4.139*j/6.
			var next:=s*4.139*(j+1)/6.
			for i in 5:
				var a:=_course(lines[i],z)-Vector3.UP*.075
				var b:=_course(lines[i+1],z)-Vector3.UP*.075
				var c:=_course(lines[i+1],next)-Vector3.UP*.075
				var e:=_course(lines[i],next)-Vector3.UP*.075
				if s>0.:g.quad("deck",a,b,c,e)
				else:g.quad("deck",a,e,c,b)
				if j==5:
					g.cyl_between("rafter",e-Vector3.UP*.095,c-Vector3.UP*.095,.106,8)
					g.cyl_between("eave",e,c,.071,8)
			for side:float in [-1.,1.]:
				var top:=_course(6.694*side,z)
				var end:=_course(6.694*side,next)
				g.quad("soot",top,end,Vector3(end.x,3.252,next),Vector3(top.x,3.252,z))
				var aa:=_course(7.213*side,z)
				var bb:=_course(7.213*side,next)
				g.cyl_between("tiled",aa,bb,.147,9)
				d.cyl_between("rafter",aa-Vector3.UP*.184,bb-Vector3.UP*.184,.087,7)
		for i in range(-15,16):
			var x:=i*.453
			d.cyl_between("worn",_course(x,s*2.688)-Vector3.UP*.198,_course(x,s*4.072)-Vector3.UP*.179,.067,8)
		for i in 4:
			var u:=i*.25
			var v:=(i+1)*.25
			var p:=Vector3(s*(6.589+.783*u),5.797+.324*u*u,.0)
			var q:=Vector3(s*(6.589+.783*v),5.797+.324*v*v,.0)
			g.cyl_between("tiled",p,q,.139-.072*u,8)
		d.torus("tiled",.127,.039,Vector3(s*7.047,5.946,.0),Basis(Vector3.RIGHT,PI*.5),14,6)
	g.box("soot",Vector3(13.73,.294,.349),Vector3(0.,5.65,.0))
	g.cyl_between("tiled",Vector3(-6.93,5.838,.0),Vector3(6.93,5.838,.0),.162,10)
	g.pop()
	d.pop()

func _frame(x:float,y:float,z:float,w:float,height:float,front:=true)->void:
	var outward:=1. if front else -1.
	var p:=Vector3(x,y,z)
	var dx:=w*.5
	g.box("edge",Vector3(w+.128,height+.153,.104),p)
	g.box("paperpane" if front else "glaze",Vector3(w,height,.026),p+Vector3.BACK*outward*.065)
	g.box("brickcap",Vector3(w+.255,.093,.219),p-Vector3.UP*(height*.5+.078))
	for s:float in [-1.,1.]:
		g.box("rafter",Vector3(.093,height+.211,.082),p+Vector3(dx*s,0.,outward*.084))
		g.box("post",Vector3(w+.189,.075,.088),p+Vector3(.0,s*height*.5,outward*.085))
		d.box("lath",Vector3(w,.024,.031),p+Vector3(0.,s*(height*.5-.184),outward*.096))
		d.box("edge",Vector3(w,.019,.031),p+Vector3(0.,s*(height*.5-.232),outward*.096))
	var n:=maxi(2,roundi(w/.285))
	for k in range(1,n):
		var at:=p+Vector3(-dx+w*k/n,0.,outward*.093)
		if k*2==n:g.box("edge",Vector3(.053,height,.049),at)
		else:d.box("post",Vector3(.029,height,.041),at)
		if k%2==0 and n>5:
			for s:float in [-1.,1.]:
				d.box("lath",Vector3(.108,.108,.023),at+Vector3(0.,s*(height*.5-.096),outward*.026),.0,.0,PI*.25)
	d.box("post",Vector3(w,.031,.033),p+Vector3(.0,.072,outward*.109))

func _pier(x:float,z:float,height:float,r:=.137)->void:
	var p:=Vector3(x,.0,z)
	g.cyl("post",r*.819,r,height,p,12)
	g.box("soot",Vector3(r*3.31,.186,r*3.32),p+Vector3.UP*.089)
	d.cyl("brickcap",r*1.29,r*1.48,.167,p+Vector3.UP*.158,13)
	d.torus("tiled",r*1.32,.021,p+Vector3.UP*.329,Basis.IDENTITY,12,4)
	d.box("edge",Vector3(r*2.61,.104,r*2.61),p+Vector3.UP*(height-.101))
	d.box("post",Vector3(r*3.61,.073,r*3.53),p+Vector3.UP*(height-.042))
	_body(p+Vector3.UP*height*.5,Vector3(r*2.,height,r*2.))
	_contact(p+Vector3.UP*.028,.51,.51)

func _hall()->void:
	var o:=Vector3(.0,.0,-16.78)
	g.push_tr(o)
	d.push_tr(o)
	_roof(6.58,3.398,1.777,4.02)
	# The tea room is actually open to the yard. No collision across its threshold.
	g.box("paving",Vector3(13.41,.126,7.127),Vector3(.0,F-.063,.184))
	g.box("worn",Vector3(12.867,.049,5.691),Vector3(0.,F-.019,-.316))
	_body(Vector3(.0,F-.061,.184),Vector3(13.41,.122,7.127))
	g.box("wash",Vector3(13.21,3.57,.317),Vector3(0.,1.772,-3.212))
	_body(Vector3(.0,1.783,-3.212),Vector3(13.21,3.609,.317))
	for s:float in [-1.,1.]:
		g.box("wash",Vector3(.226,3.57,6.74),Vector3(s*6.467,1.772,-.027))
		_body(Vector3(s*6.467,1.787,-.027),Vector3(.242,3.573,6.74))
		g.box("soot",Vector3(4.265,.892,.246),Vector3(s*4.34,.443,2.49))
		g.box("wash",Vector3(4.268,.845,.248),Vector3(s*4.34,2.912,2.49))
		_body(Vector3(s*4.34,1.605,2.49),Vector3(4.265,3.217,.246))
		_frame(s*4.34,1.699,2.49,4.162,1.623)
		for k in 2:
			d.box("post",Vector3(.131,2.29,.145),Vector3(s*(2.242+4.17*k),1.561,2.49))
		for x in [2.229,6.283]:
			_pier(s*x,3.39,3.051)
			d.box("worn",Vector3(.187,.148,1.248),Vector3(s*x,3.011,2.914))
			d.box("post",Vector3(.966,.131,.091),Vector3(s*(x+.28*signf(4.-x)),2.659,3.394),.0,.0,s*.807*signf(4.-x))
		# Folded timber screens held against the jambs.
		for j in 2:
			var px:=s*(2.114-.145*j)
			var p:=Vector3(px,1.426,2.107)
			d.box("worn",Vector3(.089,2.689,.786),p)
			d.box("rafter",Vector3(.106,2.303,.631),p)
			for t in [.0,.643,-.643]:d.box("edge",Vector3(.139,.091,.792),p+Vector3.UP*t)
		_body(Vector3(s*2.036,1.41,2.104),Vector3(.326,2.792,.832))
		g.box("post",Vector3(.213,3.34,.249),Vector3(s*2.263,1.678,2.494))
		d.box("edge",Vector3(.117,.133,6.092),Vector3(s*2.261,3.107,-.237))
		hub.yard._lantern(d,Vector3(s*2.962,2.386,3.405),.784)
		_frame(s*4.37,1.821,-3.378,2.273,1.126,false)
	# Ceiling boards and purlins remain visible when looking up.
	for z in [-2.57,-1.15,.12,1.523,2.465,3.348]:
		g.box("rafter",Vector3(13.105,.228,.207),Vector3(0.,3.124,z))
	g.box("worn",Vector3(13.139,.119,6.372),Vector3(.0,3.279,-.299))
	g.box("edge",Vector3(4.45,.298,.288),Vector3(.0,2.881,2.498))
	g.box("post",Vector3(3.394,.441,.083),Vector3(0.,2.996,3.501))
	d.box("edge",Vector3(3.278,.393,.021),Vector3(0.,2.996,3.553))
	_sign("一 盏 春 茶",o+Vector3(0.,2.996,3.584),.247)
	d.pop()
	g.pop()
	_lamp(Vector3(-2.85,2.203,-13.103),3.73,1.51)
	_lamp(Vector3(2.85,2.203,-13.103),3.73,1.51)
	_lamp(TEA+Vector3.UP*2.198,4.723,1.91)
	_lamp(Vector3(-4.14,2.159,-17.78),3.89,1.827)

func _wall(x:float,z:float,len:float,ht:float,yaw:=.0,light:=false)->void:
	var c:=Vector3(x,.0,z)
	g.push_tr(c,yaw)
	d.push_tr(c,yaw)
	g.box("wash" if light else "soot",Vector3(len,ht+.057,.291),Vector3(0.,ht*.5-.028,.0))
	_body(Vector3(0.,ht*.5,.0),Vector3(len,ht,.307))
	g.box("brickcap",Vector3(len+.042,.122,.37),Vector3(.0,ht-.045,.0))
	for s:float in [-1.,1.]:
		g.box("tiled",Vector3(len+.089,.066,.283),Vector3(.0,ht+.068,.107*s),.0,s*.335)
		g.box("soot",Vector3(.386,ht+.122,.39),Vector3((len*.5-.169)*s,ht*.5+.042,.0))
		g.box("brickcap",Vector3(.449,.093,.457),Vector3((len*.5-.169)*s,ht+.115,.0))
	if ht>=1.24:
		var n:=roundi(len/.227)
		for i in n:
			var u:=(i+.5)/n
			var px:=(u-.5)*len
			d.cyl_between("eave",Vector3(px,ht+.124,-.016),Vector3(px,ht+.072,.253),.049,7)
			d.cyl_between("eave",Vector3(px,ht+.123,.016),Vector3(px,ht+.071,-.254),.049,7)
		d.cyl_between("tiled",Vector3(-len*.5,ht+.155,.0),Vector3(len*.5,ht+.155,.0),.064,8)
	d.pop()
	g.pop()

func _gate()->void:
	for s:float in [-1.,1.]:
		_wall(s*4.623,GATE,5.593,1.459,.0,true)
		_wall(s*7.337,-12.976,13.708,1.287,PI*.5)
		_wall(s*6.962,-19.836,.839,1.615)
		var x:=s*1.841
		g.box("soot",Vector3(.54,2.829,1.267),Vector3(x,1.398,GATE))
		g.box("brickcap",Vector3(.641,.189,1.379),Vector3(x,.248,GATE))
		_body(Vector3(x,1.371,GATE),Vector3(.565,2.781,1.285))
		# Outward-facing couplets on the old brick piers.
		d.box("dyed",Vector3(.251,1.859,.012),Vector3(x,1.451,GATE+.639))
		_sign("风\n来\n小\n院\n茶\n烟\n细" if s>0. else "雨\n过\n山\n村\n杏\n子\n香",Vector3(x,1.457,GATE+.654),.158,"f4d7a4")
		_pier(s*1.492,GATE+.412,2.843,.125)
		_pier(s*1.492,GATE-.382,2.843,.125)
		g.box("edge",Vector3(.146,.207,1.72),Vector3(s*1.495,2.76,GATE))
		d.box("post",Vector3(.794,.103,.105),Vector3(1.172*s,2.565,GATE+.422),.0,.0,-.69*s)
		g.box("worn",Vector3(.102,2.26,1.011),Vector3(s*1.392,1.182,GATE-.097))
		for j in 5:
			d.box("rafter",Vector3(.109,2.257,.185),Vector3(s*1.391,1.182,GATE-.491+j*.198))
		for yy in [.375,1.239,1.97]:
			d.box("edge",Vector3(.149,.09,.991),Vector3(s*1.389,yy,GATE-.087))
			for j in 3:d.blob("brass",Vector3(s*1.311,yy,GATE-.422+j*.334),Vector3(.018,.022,.022),8,4)
		_body(Vector3(s*1.387,1.154,GATE),Vector3(.131,2.255,1.099))
		d.cyl_between("edge",Vector3(2.228*s,2.849,GATE+.702),Vector3(2.228*s,3.151,GATE+.702),.012,8)
		yard._lantern(d,Vector3(2.228*s,2.191,GATE+.702),.843)
		_lamp(Vector3(2.225*s,2.03,GATE+.854),3.267,1.247)
	for z in [-.477,.478]:
		g.box("rafter",Vector3(5.199,.217,.251),Vector3(0.,2.861,GATE+z))
		g.box("post",Vector3(3.281,.131,.172),Vector3(0.,2.694,GATE+z))
		g.box("edge",Vector3(2.097,.548,.097),Vector3(0.,2.523,GATE+z*1.387))
		d.box("oxblood",Vector3(2.035,.486,.11),Vector3(0.,2.523,GATE+z*1.387))
		d.box("edge",Vector3(1.984,.441,.12),Vector3(0.,2.523,GATE+z*1.387))
		_sign("杏 花 坞",Vector3(.0,2.515,GATE+z*1.539),.307,"eec77e",PI if z<0. else .0)
	for s:float in [-1.,1.]:
		for j in 4:
			var t0:=j*.25
			var t1:=t0+.25
			for i in range(-12,12):
				var x:=i*.219
				var a:=_gate_tile(x,t0,s)
				var b:=_gate_tile(x+.219,t0,s)
				var c:=_gate_tile(x+.219,t1,s)
				var f:=_gate_tile(x,t1,s)
				if s>0.:g.quad("deck",a,b,c,f)
				else:g.quad("deck",a,f,c,b)
				d.cyl_between("eave",a,f,.055,8)
				if i%2==0:d.cyl_between("post",a-Vector3.UP*.098,f-Vector3.UP*.098,.065,8)
				if j==3:
					g.cyl_between("worn",f-Vector3.UP*.078,c-Vector3.UP*.078,.077,9)
					d.cyl_between("tiled",f-Vector3.BACK*s*.056,f+Vector3.BACK*s*.03,.067,9)
					d.cyl_between("eave",f+Vector3.BACK*s*.021,f+Vector3.BACK*s*.034,.041,9)
			for side:float in [-1.,1.]:
				var a:=_gate_tile(2.627*side,t0,s)
				var b:=_gate_tile(2.627*side,t1,s)
				g.cyl_between("tiled",a,b,.088,9)
				g.cyl_between("edge",a-Vector3.UP*.124,b-Vector3.UP*.124,.076,9)
		g.cyl_between("tiled",Vector3(2.198*s,3.776,GATE),Vector3(2.676*s,3.964,GATE),.088,10)
		d.torus("eave",.097,.028,Vector3(2.467*s,3.857,GATE),Basis(Vector3.RIGHT,PI*.5),12,6)
	g.box("soot",Vector3(5.196,.217,.19),Vector3(.0,3.653,GATE))
	g.cyl_between("tiled",Vector3(-2.597,3.762,GATE),Vector3(2.597,3.762,GATE),.116,10)
	g.box("paving",Vector3(3.121,.053,1.826),Vector3(.0,.013,GATE))
	# Paired stone drums are set outside the clear walking line.
	for s:float in [-1.,1.]:
		var p:=Vector3(1.499*s,.0,GATE+1.037)
		g.box("soot",Vector3(.426,.365,.601),p+Vector3.UP*.162)
		d.box("brickcap",Vector3(.458,.086,.638),p+Vector3.UP*.331)
		d.cyl_between("brickcap",p+Vector3(-.154,.573,.0),p+Vector3(.154,.573,.0),.243,24)
		for t:float in [-1.,1.]:
			d.torus("paving",.189,.019,p+Vector3(.152*t,.573,.0),Basis(Vector3.BACK,PI*.5),19,5)
		_body(p+Vector3.UP*.329,Vector3(.438,.712,.634))
		_contact(p+Vector3.UP*.031,.493,.574)

func _gate_tile(x:float,u:float,side:float)->Vector3:
	var lip:=pow(maxf(0.,(absf(x)-1.655)*1.028),2.17)*.203
	return Vector3(x,3.609-u*.631-.094*sin(PI*u)+lip*u*u,GATE+1.117*side*u)

func _house(x:float,z:float,yaw:float,w:float,eave:float,slope:float,theme:int)->void:
	var p:=Vector3(x,.0,z)
	g.push_tr(p,yaw)
	d.push_tr(p,yaw)
	var brick:="soot" if theme%3==2 else "wash"
	var over:=3.294+(theme%5)*.149
	var depth:=over-1.218
	var back:=-over+.516
	var wall_h:=eave-.087
	_roof(w,eave,slope,over)
	g.box(brick,Vector3(w*2.,wall_h+.049,depth-back),Vector3(.0,wall_h*.5-.019,(depth+back)*.5))
	_body(Vector3(.0,wall_h*.5,(depth+back)*.5),Vector3(w*2.,wall_h,depth-back))
	g.box("soot",Vector3(2.*w+.096,.373,depth-back+.114),Vector3(.0,.155,(depth+back)*.5))
	g.box("brickcap",Vector3(2.*w+.119,.124,depth-back+.135),Vector3(.0,.363,(depth+back)*.5))
	g.box("paving",Vector3(w*2.+.244,.202,1.071),Vector3(.0,.081,depth+.501))
	_body(Vector3(.0,.084,depth+.485),Vector3(w*2.+.171,.183,1.041))
	g.box("brickcap",Vector3(2.267,.11,.336),Vector3(.0,.043,depth+1.165))
	g.box("edge",Vector3(w*2.+.167,.161,.134),Vector3(.0,eave-.301,over-.451))
	g.box("worn",Vector3(1.614,2.224,.109),Vector3(0.,1.292,depth+.051))
	g.box("edge",Vector3(1.836,.139,.167),Vector3(0.,2.48,depth+.05))
	var hue:="oxblood" if theme%2==1 else "post"
	var opening:=(w-1.81)*.849
	for s:float in [-1.,1.]:
		var side:=(w+.686)*.5*s
		_frame(side,1.712,depth+.015,opening,1.301)
		_frame(side,1.79,back-.021,opening*.637,.921,false)
		var door:=Vector3(.39*s,1.291,depth+.13)
		g.box(hue,Vector3(.764,2.204,.044),door)
		d.box("worn",Vector3(.603,1.888,.064),door)
		d.box("paperpane",Vector3(.554,.658,.032),door+Vector3(.0,.551,.04))
		for i in range(-2,3):
			d.box("post",Vector3(.019,.683,.036),door+Vector3(i*.113,.551,.066))
		for y in [-.833,-.189,.153,.562,.921]:
			d.box(hue,Vector3(.726,.051,.037),door+Vector3(.0,y,.078))
		d.torus("brass",.059,.009,door+Vector3(-s*.283,-.056,.103),Basis(Vector3.RIGHT,PI*.5),13,5)
		d.blob("brass",door+Vector3(-s*.283,.001,.092),Vector3(.031,.031,.04),8,4)
		g.box("edge",Vector3(.141,2.45,.128),Vector3(.861*s,1.273,depth+.079))
		var pier:=w-.287
		_pier(s*pier,over-.46,eave-.256,.108)
		if w>5.54:_pier(s*1.376,over-.46,eave-.256,.095)
		d.box("worn",Vector3(.167,.119,1.047),Vector3(s*pier,eave-.305,over-.832))
	if theme%3!=1:
		var ch:=Vector3((w-1.422)*(.969 if theme%2 else -.978),eave+slope,-.962)
		g.box("soot",Vector3(.442,1.637,.496),ch-Vector3.UP*.13)
		g.box("brickcap",Vector3(.518,.123,.567),ch+Vector3.UP*.626)
		d.box("char",Vector3(.322,.196,.322),ch+Vector3.UP*.778)
		g.box("brickcap",Vector3(.572,.102,.636),ch+Vector3.UP*.887)
		if theme%2:_vapour(g._cur()*(ch+Vector3.UP*.859),1.189,2.807,true)
	if theme%3==0:
		yard._lantern(d,Vector3(-1.874,eave-.86,over-.422),.697)
		yard._lantern(d,Vector3(1.874,eave-.86,over-.422),.697)
	if theme%4==1:
		for i in 6:
			var loc:=Vector3(-w+.287,.275+(i%2)*.154,depth+.332+floori(i*.5)*.187)
			d.cyl_between("elm",loc,loc+Vector3.RIGHT*1.295,.089,9)
			d.cyl_between("lath",loc+Vector3.RIGHT*1.282,loc+Vector3.RIGHT*1.306,.078,8)
	if theme%4==2:
		# Two bunting strips under the eaves and a worn blue door number.
		d.box("inkblue",Vector3(.437,.193,.021),Vector3(1.133,2.331,depth+.027))
		_sign("%02d 号"%(theme+3),g._cur()*Vector3(1.133,2.332,depth+.049),.094,"e0e1d4",yaw)
	# Door paths are uneven stepping stones pressed into the earth.
	var n:=4+theme%4
	for j in n:
		var paver:=Vector3(rng.randf_range(-.118,.118),.002+rng.randf()*.012,depth+1.58+.546*j)
		d.box("brickcap" if j%3 else "paving",Vector3(.974+.043*sin(j*2.4),.054,.507),paver,rng.randf_range(-.057,.057))
	_contact(Vector3(.0,.018,depth+.389),w*1.172,1.557)
	d.pop()
	g.pop()

func _village()->void:
	# Small groups rather than one giant AABB, so roofs and joinery drop
	# out independently when looking across the valley or down the lane.
	_house(-17.41,-13.66,-.093,5.723,3.035,1.617,1)
	_house(-34.74,-20.386,.144,6.321,3.174,1.567,2)
	_house(-27.875,-36.112,.037,5.364,2.973,1.67,3)
	_house(-7.619,-37.479,.177,5.726,3.247,1.793,4)
	_wall(-19.462,-6.427,6.17,1.266,.019)
	_wall(-39.681,-12.835,9.41,1.038,-.226,true)
	_wall(-11.641,-10.074,6.56,.99,PI*.5)
	_group("WesternCourts",429.,88.)
	_house(-51.374,-11.821,-.049,5.271,2.807,1.351,5)
	_house(-64.289,-28.22,1.393,5.847,3.039,1.452,6)
	_house(-49.628,-38.267,-.086,6.224,3.26,1.692,7)
	_wall(-55.251,-5.041,4.13,1.354,.075,true)
	_wall(-62.236,-16.878,8.707,1.204,1.511)
	_group("UpperLane",418.,82.)
	_house(16.587,-13.997,.147,5.942,3.163,1.679,8)
	_house(31.274,-21.48,-.068,5.281,2.921,1.388,9)
	_house(12.688,-35.299,-.285,6.467,3.009,1.79,10)
	_house(34.987,-41.043,.001,6.174,3.231,1.842,11)
	_wall(13.157,-6.057,6.118,1.343,.039,true)
	_wall(21.239,-6.922,4.714,.976,.076)
	_wall(24.647,-14.386,10.984,1.097,1.529)
	_group("EasternCourts",433.,88.)
	_house(45.339,-11.99,.124,5.667,2.931,1.607,12)
	_house(60.655,-14.421,-.045,5.994,3.211,1.732,13)
	_house(64.642,-35.424,-1.368,6.441,3.417,1.689,14)
	_wall(52.348,-6.43,8.816,1.287,-.034)
	_wall(66.734,-22.161,8.25,.843,.037)
	_group("OldPress",417.,82.)
	_house(-59.69,14.921,3.061,6.271,3.084,1.69,15)
	_house(-39.997,29.863,2.975,6.51,3.22,1.834,16)
	_house(-23.356,14.069,3.273,5.177,2.842,1.334,17)
	_house(-7.528,30.348,3.044,5.618,3.171,1.712,18)
	_wall(-31.943,7.82,9.217,1.191,.033)
	_wall(-55.018,7.64,5.67,1.324,-.057,true)
	_wall(-3.314,21.29,9.11,1.384,.153)
	_group("SouthOrchard",426.,86.)
	_house(19.79,16.408,3.227,6.496,3.304,1.773,19)
	_house(36.729,34.741,-1.239,6.441,3.12,1.815,20)
	_house(51.369,13.799,3.269,4.983,2.72,1.431,21)
	_house(62.647,35.321,3.119,6.134,3.174,1.648,22)
	_wall(23.48,8.64,6.757,1.37,.08)
	_wall(47.133,7.48,5.591,1.035,-.044)
	_group("OrchardEnd",411.,82.)

func _rib_mesh()->Mesh:
	var skin:=Geo.new(m)
	for s:float in [-1.,1.]:
		for i in range(-31,32):
			var x:=i*.226
			for j in 4:
				var a:=_course(x,s*4.139*j*.25)-Vector3.UP*.037
				var b:=_course(x,s*4.139*(j+1)*.25)-Vector3.UP*.037
				var side:=Vector3.RIGHT*.068
				var end:=Vector3.UP*.043
				skin.quad("deck",a-side-end,a,b,b-side-end)
				skin.quad("deck",a,a+side-end,b+side-end,b)
	return skin.to_mesh()

const PIVOT:=TEA+Vector3(-.174,1.117,-.052)
const MOUTH:=Vector3(.199,.077,.0)
const CUP:=TEA+Vector3(.046,.85,-.052)

func _table()->void:
	var lake=hub.get_node("LakeHouse")
	d.push_tr(TEA)
	# A mortised timber table with a removable slatted drip tray.
	var top:=.773
	d.box("worn",Vector3(1.748,.081,.887),Vector3(0.,top-.04,0.))
	for s:float in [-1.,1.]:
		d.box("post",Vector3(1.746,.11,.079),Vector3(0.,.692,.397*s))
		d.box("rafter",Vector3(.097,.086,.834),Vector3(.799*s,.676,.0))
		for t:float in [-1.,1.]:
			var p:=Vector3(.761*s,F,.329*t)
			d.box("worn",Vector3(.123,.653,.125),p+Vector3.UP*.331)
			d.box("edge",Vector3(.127,.043,.129),p+Vector3.UP*.037)
			d.box("post",Vector3(.261,.041,.078),p+Vector3(-.11*s,.539,.0),.0,.0,-s*.542)
		d.box("edge",Vector3(.08,.073,.711),Vector3(.761*s,.236,.0))
	d.box("post",Vector3(1.462,.071,.061),Vector3(0.,.316,.0))
	d.box("edge",Vector3(.83,.031,.468),Vector3(-.043,top+.016,-.043))
	for i in 14:
		d.box("bamboo",Vector3(.781,.017,.026),Vector3(-.043,top+.04,-.246+.031*i))
	for s:float in [-1.,1.]:
		d.box("brass",Vector3(.013,.027,.451),Vector3(-.046+.399*s,top+.041,-.043))
	d.pop()
	_body(TEA+Vector3.UP*.421,Vector3(1.716,.728,.847))
	_contact(TEA+Vector3.UP*.078,1.314,.801)
	for chair in [[.031,-.938,.0],[-1.328,-.087,1.43],[1.341,.0,-1.467]]:
		var at:=TEA+Vector3(chair[0],F+.004,chair[1])
		_model("furniture/chinese_armchair",at,1.087,chair[2],-1,63.)
		_body(at+Vector3.UP*.46,Vector3(.659,.971,.632),chair[2])
		_contact(at+Vector3.UP*.006,.612,.561)
	lake._saucer(d,CUP-Vector3.UP*.029)
	lake._cup(d,CUP-Vector3.UP*.018)
	var spare:=TEA+Vector3(.544,top,.155)
	lake._saucer(d,spare)
	lake._cup(d,spare+Vector3.UP*.012)
	var plate:=TEA+Vector3(-.621,top,.134)
	lake._turn(d,"jade",plate,[[.112,.0],[.143,.013],[.16,.044],[.151,.043],[.124,.021],[.001,.012]],27)
	for i in 5:
		var a:=i*TAU/5.
		var pos:=plate+Vector3(.081*cos(a),.041,.077*sin(a))
		d.blob("apricot",pos,Vector3(.032,.029,.036),11,7)
		d.cyl_between("elm",pos+Vector3.UP*.023,pos+Vector3(.004,.037,.003),.002,5)
	d.blob("apricot",plate+Vector3.UP*.048,Vector3(.037,.031,.038),12,7)
	_model("furniture/ceramic_vase_04",TEA+Vector3(.658,top,-.184),.211,.398,-1,61.)
	# Balanced clay pot resting on brass trunnions. The actual stream runs
	# from the rotating spout all the way down to the filling porcelain cup.
	for s:float in [-1.,1.]:
		var axle:=PIVOT+Vector3.BACK*.128*s
		for t:float in [-1.,1.]:
			var foot:=axle+Vector3(.103*t,-.297,.0)
			d.cyl_between("brass",foot,axle,.008,8)
			d.cyl("steel",.021,.024,.018,foot,10)
		d.cyl_between("steel",axle-Vector3.BACK*.034,axle+Vector3.BACK*.032,.011,13)
		d.torus("brass",.018,.005,axle,Basis(Vector3.RIGHT,PI*.5),18,6)
	kettle.position=PIVOT
	add_child(kettle)
	var tea:=Geo.new(m)
	lake._turn(tea,"fired",Vector3.ZERO,[[.064,-.083],[.075,-.079],[.081,-.064],[.102,-.052],[.118,-.024],[.121,.006],[.111,.033],[.085,.051],[.073,.062],[.077,.071],[.001,.071]],32)
	tea.torus("gold",.073,.0025,Vector3.UP*.071,Basis.IDENTITY,29,5)
	tea.blob("clay",Vector3.UP*.074,Vector3(.078,.011,.078),20,6)
	tea.sphere("fired",.016,Vector3.UP*.095,.89,11,6)
	tea.torus("fired",.061,.011,Vector3(-.125,.012,.0),Basis(Vector3.RIGHT,PI*.5),24,8)
	var spout:=[Vector3(.091,-.031,.0),Vector3(.142,-.012,.0),Vector3(.171,.051,.0),MOUTH]
	for j in 3:tea.cyl_between("fired",spout[j],spout[j+1],.026-j*.006,12)
	tea.torus("clay",.014,.004,MOUTH,Basis(Vector3.BACK,-.762),13,6)
	_batch(tea,"Teapot",62.,true,kettle)
	tea_level.position=CUP+Vector3.UP*.007
	add_child(tea_level)
	tea.cyl("tea",.044,.043,.002,Vector3.ZERO,23)
	_batch(tea,"ApricotTea",61.,false,tea_level)
	add_child(stream)
	tea.cyl("tea",.0033,.0037,1.,Vector3.DOWN*.5,8)
	_batch(tea,"Infusion",27.,false,stream)
	stream.hide()
	_vapour(PIVOT+Vector3.UP*.089,.13,.255)
	# Back shelf with a tea caddy, counter jars and a folded ledger.
	var ledge:=Vector3(-.069,F+.006,-19.23)
	_model("furniture/chinese_console_table",ledge,.871,.0,-1,63.)
	_body(ledge+Vector3.UP*.441,Vector3(2.06,.886,.581))
	_model("furniture/binder_notebook",ledge+Vector3(-.13,.871,.058),.022,-.176,0,41.)
	_model("furniture/antique_ceramic_vase_01",ledge+Vector3(.697,.871,.0),.517,.184,-1,53.)
	_model("furniture/vintage_oil_lamp",ledge+Vector3(-.717,.871,.0),.474,-.133,-1,53.)
	for s:float in [-1.,1.]:
		var p:=Vector3(5.762*s,F+.007,-17.469)
		_model("furniture/chinese_console_table",p,.829,s*-PI*.5,-1,62.)
		_body(p+Vector3.UP*.414,Vector3(.612,.83,2.328))
		for i in 4:
			var jar:=p+Vector3(.0,.829,i*.396-.637)
			var tint:="jug" if i%2 else "glaze"
			lake._turn(d,tint,jar,[[.081,.0],[.114,.011],[.137,.108],[.142,.194],[.123,.247],[.079,.267],[.078,.303],[.002,.303]],21)
			d.cyl("worn",.075,.074,.026,jar+Vector3.UP*.301,18)
			d.box("paper",Vector3(.081,.115,.004),jar+Vector3(-s*.139,.15,.0),-s*PI*.5)
		_model("furniture/potted_plant_04",Vector3(s*3.019,F+.006,-18.622),1.267,s*.324,-1,51.)
		_body(Vector3(s*3.019,.45,-18.622),Vector3(.489,.917,.46))
		_model("furniture/chinese_stool",Vector3(s*3.614,F+.006,-17.582),.473,s*.203,-1,52.)
		_body(Vector3(s*3.614,.299,-17.582),Vector3(.427,.467,.427))
		d.cyl("wire",.007,.007,.619,Vector3(3.183*s,2.552,-17.327),7)
		yard._lantern(d,Vector3(3.183*s,2.25,-17.327),.652)
	d.box("post",Vector3(2.273,.612,.072),Vector3(0.,2.263,-19.788))
	d.box("edge",Vector3(2.176,.523,.076),Vector3(0.,2.263,-19.776))
	_sign("山 居 春 早",Vector3(0.,2.259,-19.713),.281)

func _sit()->String:
	hub.sit(O+TEA+Vector3(.024,1.238,-.881),O+TEA+Vector3(-.162,.827,.902))
	if not brewing:
		brewing=true
		var tw:=create_tween()
		tw.tween_interval(.267)
		tw.tween_method(_pour,.0,.32,.628)
		tw.tween_callback(func():hub.sound("pour",O+CUP))
		tw.tween_method(_pour,.32,.744,1.371)
		tw.tween_method(_pour,.744,1.,.633)
		tw.tween_callback(func():brewing=false)
	return ""

func _pour(t:float)->void:
	kettle.rotation.z=-.692*smoothstep(.0,.366,t)*(1.-smoothstep(.691,.987,t))
	var fill:=smoothstep(.321,.724,t)
	tea_level.position.y=CUP.y+.004+.033*fill
	tea_level.scale=Vector3.ONE*lerpf(.711,1.095,fill)
	stream.visible=t>.312 and t<.738
	if stream.visible:
		var a:=kettle.transform*MOUTH
		var b:=tea_level.position
		var v:=a-b
		var thick:=maxf(.026,smoothstep(.307,.383,t)*(1.-smoothstep(.673,.741,t)))
		var axis:=Basis(Quaternion(Vector3.UP,v.normalized()))
		stream.transform=Transform3D(axis*Basis.from_scale(Vector3(thick,v.length(),thick)),a.lerp(b,.5))

func _mill()->void:
	g.push_tr(MILL)
	d.push_tr(MILL)
	_contact(Vector3.UP*.032,1.322,1.114)
	g.cyl("soot",.431,.498,.468,Vector3.UP*.009,16)
	g.cyl("brickcap",.553,.436,.11,Vector3.UP*.477,20)
	g.cyl("paving",.792,.716,.133,Vector3.UP*.564,37)
	g.torus("brickcap",.753,.048,Vector3.UP*.684,Basis.IDENTITY,37,6)
	g.cyl("brickcap",.529,.549,.189,Vector3.UP*.688,39)
	for i in 33:
		var a:=i*TAU/33.
		d.box("tiled",Vector3(.005,.122,.011),Vector3(.537*sin(a),.783,.537*cos(a)),a)
	_body(Vector3(.0,.591,.0),Vector3(1.452,1.154,1.457))
	var stone:=Geo.new(m)
	var lake=hub.get_node("LakeHouse")
	wheel.position=MILL+Vector3.UP*.879
	add_child(wheel)
	lake._turn(stone,"paving",Vector3.ZERO,[[.496,.0],[.537,.023],[.534,.172],[.499,.208],[.106,.208],[.082,.187],[.082,.003],[.496,.0]],44)
	for i in 37:
		var a:=i*TAU/37.
		stone.box("brickcap",Vector3(.028,.139,.013),Vector3(.535*sin(a),.097,.535*cos(a)),a)
	stone.cyl("meal",.078,.077,.116,Vector3.ZERO,16)
	stone.torus("brickcap",.106,.013,Vector3.UP*.206,Basis.IDENTITY,24,5)
	for i in 69:
		var a:=i*2.39996
		var r:=.074*sqrt((i+1.)/69.)
		stone.blob("meal" if i%3 else "gold",Vector3(r*sin(a),.111+.017*sin(a*1.36),r*cos(a)),Vector3(.009,.004,.006),6,3)
	stone.cyl_between("worn",Vector3(.47,.088,.0),Vector3(.888,.088,.0),.036,10)
	stone.cyl_between("steel",Vector3(.504,.088,.0),Vector3(.629,.088,.0),.043,10)
	stone.cyl("edge",.031,.037,.367,Vector3(.858,.051,.0),12)
	stone.cyl("brass",.034,.034,.026,Vector3(.858,.407,.0),11)
	_batch(stone,"RunnerStone",86.,true,wheel)
	# A shallow wooden trough and a little meal sifted over the stone lip.
	var cup:=Vector3(-.502,.705,.419)
	lake._turn(d,"fired",cup,[[.056,.0],[.084,.016],[.103,.081],[.097,.089],[.067,.024],[.001,.016]],22)
	flour.position=MILL+cup+Vector3.UP*.022
	flour.scale=Vector3.ONE*.367
	add_child(flour)
	var powder:=Geo.new(m)
	powder.blob("meal",Vector3.ZERO,Vector3(.091,.058,.093),18,6)
	for i in 36:
		var a:=2.4*i
		var r:=.071*sqrt(i/36.)
		powder.blob("flax",Vector3(r*cos(a),.058-4.2*r*r,r*sin(a)),Vector3(.004,.002,.004),5,3)
	_batch(powder,"FreshMeal",61.,true,flour)
	d.pop()
	g.pop()
	_model("wok_props/wicker_basket_01",MILL+Vector3(-1.12,.026,.489),.202,.36,-1,66.)
	_model("wooden_bucket_02",MILL+Vector3(-1.093,.021,-.231),.378,.187,0)
	_body(MILL+Vector3(-1.11,.172,.104),Vector3(.545,.348,1.33))

func _grind()->String:
	if mill_busy:return "上扇还在转，等一等。"
	mill_busy=true
	hub.sound("hammer",O+wheel.position)
	var tw:=create_tween()
	tw.tween_property(wheel,"rotation:y",TAU,3.021).from(.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(flour,"scale",Vector3.ONE,2.271).from(Vector3.ONE*.267).set_delay(.571)
	tw.tween_callback(func():mill_busy=false)
	return "石磨慢慢转了一圈，碗里积起一层金黄的米粉。"

func _well()->void:
	g.push_tr(WELL)
	d.push_tr(WELL)
	_contact(Vector3.UP*.031,1.541,1.256)
	# Individual staggered, radial courses of masonry; the shaft is open.
	for j in 4:
		var hgt:=.207 if j==3 else .181
		var radius:=.631 if j==3 else .593
		for i in 18:
			var a:=(i+.5*(j%2))*TAU/18.
			var point:=Vector3(radius*sin(a),.023+.181*j+hgt*.5,radius*cos(a))
			g.box("paving" if j==3 else "soot",Vector3(.229 if j==3 else .217,hgt-.005,.298 if j==3 else .219),point,a)
	g.cyl("darkwater",.546,.546,.056,Vector3.UP*.076,35)
	g.torus("tiled",.521,.037,Vector3.UP*.714,Basis.IDENTITY,36,6)
	_body(Vector3(.0,.391,.0),Vector3(1.413,.81,1.411))
	for s:float in [-1.,1.]:
		var foot:=Vector3(s*.893,.0,-.108)
		g.box("worn",Vector3(.172,2.517,.194),foot+Vector3.UP*1.241)
		g.box("brickcap",Vector3(.319,.263,.363),foot+Vector3.UP*.139)
		for y in [.381,1.798,2.089,2.362]:
			d.box("steel",Vector3(.181,.037,.202),foot+Vector3.UP*y)
		_body(foot+Vector3.UP*1.237,Vector3(.229,2.499,.244))
		for t:float in [-1.,1.]:
			d.cyl_between("elm",foot+Vector3.UP*2.237,foot+Vector3(.0,2.482,.604*t),.043,8)
			d.cyl_between("worn",foot+Vector3.UP*2.872,foot+Vector3(.0,2.458,.748*t),.066,8)
		g.box("worn",Vector3(.157,.562,.16),foot+Vector3.UP*2.588)
		g.box("rafter",Vector3(2.143,.093,.143),foot*Vector3(.0,.0,1.)+Vector3(.0,2.456,.63*s))
		g.box("worn",Vector3(2.34,.084,.872),Vector3(.0,2.688,-.108+s*.373),.0,.468*s)
		for j in range(-6,7):
			d.cyl_between("tiled",Vector3(j*.184,2.947,-.108),Vector3(j*.184,2.526,-.108+.793*s),.068,9)
	g.cyl_between("brickcap",Vector3(-1.191,2.948,-.108),Vector3(1.191,2.948,-.108),.09,9)
	_body(Vector3(1.136,1.838,-.108),Vector3(.473,.669,.589))
	var moving:=Geo.new(m)
	reel.position=WELL+Vector3(0.,1.949,-.108)
	add_child(reel)
	moving.cyl_between("worn",Vector3(-1.048,0.,0.),Vector3(1.131,0.,0.),.08,15)
	moving.cyl_between("elm",Vector3(-.484,0.,0.),Vector3(.485,0.,0.),.115,18)
	for s:float in [-1.,1.]:
		moving.cyl_between("steel",Vector3(.399*s,.0,.0),Vector3(.467*s,.0,.0),.137,19)
	for i in range(-10,11):
		moving.torus("rope",.119,.012,Vector3(.0218*i,.0,.0),Basis(Vector3.BACK,PI*.5),16,5)
	moving.cyl_between("steel",Vector3(1.099,.0,.0),Vector3(1.099,-.283,.0),.024,9)
	moving.cyl_between("worn",Vector3(1.078,-.283,.0),Vector3(1.367,-.283,.0),.036,11)
	_batch(moving,"Windlass",93.,true,reel)
	rope.position=WELL+Vector3(.0,1.949,.011)
	add_child(rope)
	moving.cyl("rope",.011,.011,1.,Vector3.DOWN,8)
	_batch(moving,"DropLine",92.,true,rope)
	add_child(pail)
	for i in 15:
		var a:=i*TAU/15.
		var pt:=Vector3(.147*sin(a),.145,.147*cos(a))
		moving.box("worn",Vector3(.063,.292,.021),pt,a,-.08)
	for y in [.049,.238]:
		moving.torus("steel",.149+.077*y,.009,Vector3.UP*y,Basis.IDENTITY,18,5)
	for s:float in [-1.,1.]:
		moving.cyl_between("steel",Vector3(.154*s,.245,.0),Vector3(0.,.472,.0),.006,7)
	moving.cyl("darkwater",.146,.145,.007,Vector3.UP*.228,20)
	moving.cyl("worn",.15,.141,.023,Vector3.UP*.005,17)
	_batch(moving,"Pail",93.,true,pail)
	_lift(.0)
	d.pop()
	g.pop()

func _lift(fraction:float)->void:
	reel.rotation.x=-fraction*.994/.119
	pail.position=WELL+Vector3(0.,.073+.994*fraction,.011)
	rope.scale.y=rope.position.y-pail.position.y-.471
	pail.rotation.y=.112*sin(PI*fraction*3.)

func _draw_water()->String:
	if cranking:return ""
	cranking=true
	hub.sound("door",O+reel.position)
	var tw:=create_tween()
	tw.tween_method(_lift,1. if raised else .0,.0 if raised else 1.,1.887).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(_draw_end)
	return ""

func _draw_end()->void:
	raised=not raised
	cranking=false
	hub.sound("click" if raised else "pour",O+pail.position)
	hub.label("apricot_well","放下水桶" if raised else "摇轱辘提水")

func _laundry()->void:
	for point:Vector3 in [Vector3(-5.986,.0,-9.752),Vector3(17.7,.0,-7.887),Vector3(-43.247,.0,22.)]:
		var yaw:=PI*.5 if point.x< -5. and point.x> -8. else -.197
		var placement:=Transform3D(Basis(Vector3.UP,yaw),point)
		g.push(placement)
		d.push(placement)
		for s:float in [-1.,1.]:
			var foot:=Vector3(1.662*s,.0,.0)
			g.cyl("elm",.042,.057,2.186,foot,8)
			d.cyl("brickcap",.133,.194,.253,foot,8)
			_body(foot+Vector3.UP*1.075,Vector3(.128,2.149,.128))
			for j in 3:d.torus("rope",.051,.006,foot+Vector3.UP*(2.013+.014*j),Basis.IDENTITY,11,4)
		for i in 12:
			var x:=(i-6)*.277
			g.cyl_between("rope",Vector3(x,1.909+.043*x*x,.0),Vector3(x+.277,1.909+.043*(x+.277)*(x+.277),.0),.008,6)
		for j in 3:
			var start:=-1.469+j*1.037
			var width:=.812+.091*sin(3.92*j)
			var strip:=[]
			var seams:={}
			for i in 23:
				var u:=i/22.
				var x:=start+u*width
				var sag:=1.914+.043*x*x
				var line:=[]
				var wave:=.023*cos(u*16.+1.321*j)
				line.append(placement*Vector3(x,sag-.166,-.058+.41*wave))
				line.append(placement*Vector3(x,sag+.012,-.023))
				for k in 6:
					var t:=k*.2
					var y:=sag+.013-(.747+.173*j)*t-.053*t*sin(u*PI)
					var z:=.021+t*(.088+.061*sin(PI*t)+wave*1.936)
					line.append(placement*Vector3(x+.052*t*sin(u*PI),y,z))
				strip.append(line)
				if i==1 or i==20:seams[i]="muslin" if j!=1 else "indigo"
				if i in [2,19]:d.box("bamboo",Vector3(.026,.098,.041),Vector3(x,sag+.014,.0),.0,.197,.152)
			Cloth.sew(d,strip,["indigo","muslin","dyed"][j],seams)
		_body(Vector3(.0,1.49,.056),Vector3(2.941,1.12,.109))
		d.pop()
		g.pop()
	var ladder:=_model("wooden_ladder_02",Vector3(5.853,F,-13.964),2.264,.051)
	ladder.rotation.x=-.176
	ladder.position.y+=.029
	_body(Vector3(5.853,1.204,-14.046),Vector3(.61,2.24,.43))
	_model("wooden_barrels_01",Vector3(-5.794,F,-13.876),.816,.17,0)
	_body(Vector3(-5.794,.418,-13.876),Vector3(.558,.871,.56))
	_model("watering_can_metal_01",Vector3(4.914,.023,-9.751),.358,-.762)
	_model("wok_props/wooden_broom",Vector3(-3.199,F,-13.817),1.431,.237)
	# A wood pile on the verge and a second at the far garden.
	for anchor:Vector3 in [Vector3(-8.829,.0,-7.781),Vector3(25.64,.0,-12.261),Vector3(-36.764,.0,9.379)]:
		for j in 4:
			for i in range(6-j):
				var p:=anchor+Vector3((i-2.5+.5*j)*.191,.104+j*.168,.064*sin(i*1.377+j*.814))
				var len_:=.726+.126*sin(i*1.34+j)
				var q:=p+Vector3.BACK*len_
				var radius:=.091+.009*sin(i*2.316+j*.613)
				d.cyl_between("elm",p,q,radius,9)
				d.cyl_between("bamboo",q,q+Vector3.BACK*.009,radius*.853,9)
				d.cyl_between("worn",p,p-Vector3.BACK*.009,radius*.876,9)
		_body(anchor+Vector3(.0,.344,.362),Vector3(1.058,.633,.717))
		_contact(anchor+Vector3(.0,.026,.363),1.131,.876)

func _planters()->void:
	for p:Vector3 in [Vector3(-2.828,.0,-5.251),Vector3(2.926,.0,-5.139),Vector3(-4.807,F,-13.857),Vector3(4.829,F,-13.793),Vector3(-5.968,.0,-7.32),Vector3(5.959,.0,-7.193)]:
		var height:=rng.randf_range(.332,.456)
		var base:=p+Vector3.UP*(.005 if p.y>.0 else .021)
		_model("detail/planter_pot_clay",base,height,.048+p.x,0,76.)
		d.cyl("dust",height*.492,height*.473,height*.063,base+Vector3.UP*(height*.814),20)
		for j in 3:
			var a:=j*TAU/3.
			var place:=base+Vector3(.192*cos(a),.863,.196*sin(a))*height
			_model("detail/flower_gazania" if p.x<0. else "furniture/flower_heliophila",place,height*rng.randf_range(.5,.733),a,j,32.)
		_body(base+Vector3.UP*height*.5,Vector3(height*.814,height,height*.814))
		_contact(base+Vector3.UP*.005,.483,.471)
	# Gaps between the stakes let the viewer see the orchard rows behind.
	for line in [[-13.1,6.282,13.426,-.051],[11.088,7.141,9.269,.098],[38.606,9.249,12.981,-.143],[-34.25,-8.411,10.437,.074],[41.397,-29.471,11.74,-.213]]:
		var p:=Vector3(line[0],.0,line[1])
		var span:float=line[2]
		g.push_tr(p,line[3])
		d.push_tr(p,line[3])
		var n:=roundi(span/1.847)
		for i in range(n+1):
			var x:=(float(i)/n-.5)*span
			var k:=.974+rng.randf_range(-.071,.071)
			g.cyl("elm",.049,.062,k,Vector3(x,.0,.0),7)
			for t in [.314,.771]:
				d.torus("rope",.066,.007,Vector3(x,t,.0),Basis.IDENTITY,9,4)
		for y in [.314,.771]:
			g.cyl_between("worn",Vector3(-span*.5,y,.057),Vector3(span*.5,y,.057),.033,8)
		_body(Vector3(.0,.424,.0),Vector3(span,.832,.117))
		g.pop()
		d.pop()

func _tree(x:float,z:float,kind:String,k:float)->void:
	var variation:=rng.randi_range(0,2)
	var key:=kind+str(variation)
	if not canopies.has(key):
		canopies[key]=[]
		if hub.mats.d.has("branch_skin") and grove.has_meta(kind):
			trunks[key]=grove.get_meta(kind)[variation]
		else:
			trunks[key]=[Arch.tree_mesh(hub.mats,kind),Arch.tree_mesh(hub.mats,kind,true)]
	var p:=Vector3(x,-.039,z)
	var basis:=Basis(Vector3.UP,rng.randf_range(-PI,PI))*Basis.from_scale(Vector3(k,k*rng.randf_range(.923,1.117),k))
	canopies[key].append(Transform3D(basis,p))
	if kind!="shrub":
		var size:=.268*k if kind=="blossom" else .36*k
		_body(p+Vector3.UP*1.189,Vector3(size,2.474,size))
		if absf(x)<33. and absf(z)<32.:
			_contact(p+Vector3.UP*.068,1.565*k,1.441*k)
	if kind=="blossom" and absf(x)<16. and z> -17. and z<9.:flowers.append(p)

var grove:Resource
func _orchard()->void:
	grove=load("res://assets/crown/boughs.res")
	for row in [[-4.428,-4.881,1.12],[4.629,-4.936,1.01],[5.71,-11.348,.888],[-9.334,-10.998,1.066],[8.962,-8.711,.867],[-14.529,-6.225,.978],[20.824,-7.814,.889],[-5.016,8.214,1.181],[4.284,7.347,1.11],[.614,14.232,.944],[-7.178,14.931,.973],[8.617,14.679,.864],[-62.343,-8.218,1.118],[-46.178,-5.137,.89],[-28.43,-7.711,1.057],[38.544,-7.023,1.11],[58.131,-7.21,.914],[67.221,-8.951,1.07],[-25.11,7.251,1.051],[26.981,7.362,1.079],[56.296,6.481,.943]]:
		_tree(row[0],row[1],"blossom",row[2])
	# Crooked, staggered orchard rows. Trees nearest the lane stand alone.
	for row in [[-46.262,10.92,4,3],[-25.197,24.661,2,4],[6.514,27.78,4,3],[42.916,23.657,3,3],[-60.632,-19.661,3,1],[-17.619,-25.978,3,1],[9.894,-24.245,3,1]]:
		for j in int(row[3]):
			for i in int(row[2]):
				var x:float=row[0]+i*4.252+.539*(j%2)+rng.randf_range(-.479,.479)
				var z:float=row[1]+j*4.016+rng.randf_range(-.507,.507)
				_tree(x,z,"blossom" if rng.randf()>.27 else "round",rng.randf_range(.664,.969))
	for row in [[-69.,-16.],[-69.,11.],[-45.,-18.],[-37.,-34.],[-3.31,-25.13],[-8.9,-22.1],[8.98,-21.14],[24.,-30.],[44.,-19.],[54.,-28.],[72.,-33.],[-55.,36.],[-17.,37.],[18.,36.],[68.,17.],[6.91,20.46],[-33.,19.21],[-14.,23.76]]:
		_tree(row[0],row[1],"round",rng.randf_range(.836,1.17))
	for i in 26:
		var x:=rng.randf_range(-72.,72.)
		var z:=rng.randf_range(44.716,50.01) if i%2 else rng.randf_range(-50.17,-46.53)
		_tree(x,z,"pine" if i%3 else "poplar",rng.randf_range(.87,1.467))
	for side:float in [-1.,1.]:
		for i in 13:
			var z:=rng.randf_range(5.493,46.125)*(1. if i%2 else -1.)
			_tree(side*rng.randf_range(71.759,76.295),z,"pine" if i%3 else "round",rng.randf_range(.879,1.26))
	for p:Vector3 in [Vector3(-5.26,.0,-5.529),Vector3(5.913,.0,-5.288),Vector3(-7.33,.0,7.39),Vector3(10.87,.0,6.509),Vector3(-15.364,.0,-5.29),Vector3(12.468,.0,-5.19),Vector3(49.33,.0,-5.31),Vector3(-46.464,.0,-5.48),Vector3(7.981,.0,-17.586),Vector3(-10.803,.0,-17.495)]:
		for i in 4:
			_tree(p.x+.561*(i-1),p.z+rng.randf_range(-.411,.421),"shrub",rng.randf_range(.533,.874))

func _finish_trees()->void:
	for key:String in canopies:
		var models:Array=trunks[key]
		var near:=41. if key.begins_with("shrub") else 112.
		var far:=156. if key.begins_with("shrub") else 609.
		_many(models[0],canopies[key],"Branches"+key,.0,near)
		_many(models[1],canopies[key],"Crowns"+key,near,far)
	canopies.clear()
	trunks.clear()
	grove=null

func _sprout(pack:Array,id:String,index:int)->void:
	# Extract the local mesh and normalization once per plant variety,
	# then instance it with one draw per species instead of one per blade.
	var template:=_model(id,Vector3.ZERO,1.,.0,index,44.)
	var part:=template.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var xf:=part.transform
	var ancestor:=part.get_parent()
	while ancestor!=self:
		if ancestor is Node3D:xf=ancestor.transform*xf
		ancestor=ancestor.get_parent()
	pack.append([part.mesh,xf,[]])
	template.free()

func _scatter()->void:
	var pack:=[]
	for k in [1,4,7]:_sprout(pack,"grass_bermuda_01",k)
	_sprout(pack,"detail/grass_medium_02",1)
	_sprout(pack,"detail/fern_02",1)
	_sprout(pack,"detail/flower_gazania",4)
	_sprout(pack,"furniture/flower_heliophila",0)
	for strip in [[-15.394,-5.709,12.32,.974,123],[13.717,-5.256,10.14,1.291,108],[-5.399,-4.956,4.227,1.493,131],[5.435,-4.986,4.173,1.492,124],[-6.834,-9.414,.72,5.672,72],[6.799,-9.227,.712,5.716,71],[-5.137,-6.659,3.21,.719,41],[5.393,-6.731,2.774,.729,42],[-4.411,7.91,4.638,3.141,93],[4.632,7.11,5.19,3.17,84],[-25.438,7.614,17.713,1.687,131],[29.7,7.358,14.811,2.144,117],[-48.15,-5.433,16.416,1.676,187],[51.73,-5.613,24.313,1.791,211]]:
		for i in int(strip[4]):
			var t:=rng.randf()-.5
			var x:float=strip[0]+strip[2]*t
			var z:float=strip[1]+strip[3]*(rng.randf()-.5)
			if absf(z)<3.893:continue
			var k:=rng.randi_range(0,2)
			if i%9==0:k=3
			elif i%17==0:k=rng.randi_range(4,6)
			var height:=rng.randf_range(.028,.089) if k<3 else rng.randf_range(.134,.337)
			var ground:=.019 if z< -3.96 and absf(x)<8.33 else .0
			var p:=Vector3(x,ground-.012,z)
			var orientation:=Basis(Vector3.UP,rng.randf_range(-PI,PI))*Basis.from_scale(Vector3.ONE*height)
			pack[k][2].append(Transform3D(orientation,p)*pack[k][1])
	for i in pack.size():
		_many(pack[i][0],pack[i][2],"WallGarden"+str(i),.0,27. if i<3 else 35.)
	for i in 12:
		var x:=rng.randf_range(3.787,6.958)*(1. if i%2 else -1.)
		var z:=rng.randf_range(-5.613,-4.491)
		var r:=rng.randf_range(.128,.369)
		_model("rock_moss_set_01",Vector3(x,-r*.369,z),r,rng.randf()*TAU,i%6,23.)
	_petals()

func _petals()->void:
	var fall:=ShaderMaterial.new()
	fall.shader=preload("res://scripts/west_hamlet_fall.gdshader")
	m.fall=fall
	var petal:=Geo.new(m)
	var rim:=[Vector3(.0,.0,-.011),Vector3(-.007,.002,-.003),Vector3(-.009,.003,.005),Vector3(-.006,.002,.011),Vector3(.0,.001,.009),Vector3(.005,.003,.011),Vector3(.009,.003,.006),Vector3(.007,.002,-.004)]
	for j in rim.size():petal.tri("fall",Vector3.ZERO,rim[j],rim[(j+1)%rim.size()])
	var mesh:=petal.to_mesh()
	var places:=[]
	for root:Vector3 in flowers:
		for j in 39:
			var a:=rng.randf()*TAU
			var r:=rng.randf_range(.321,2.198)
			var p:=Vector3(root.x+r*sin(a),rng.randf_range(2.917,4.732),root.z+r*cos(a))
			var k:=rng.randf_range(.691,1.138)
			places.append(Transform3D(Basis(Vector3.UP,a)*Basis.from_scale(Vector3.ONE*k),p))
	_many(mesh,places,"LoosePetals",.0,37.,fall)
	var flurry:=get_node("LoosePetals") as MultiMeshInstance3D
	flurry.extra_cull_margin=5.
	flurry.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _update_day(force:=false)->void:
	var hour:float=hub.main.daylight.hour
	var night:=maxf(1.-smoothstep(5.3,7.87,hour),smoothstep(16.28,18.94,hour))
	var wet:=1 if hub.world.weather==3 else 0
	if rain!=wet:
		rain=wet
		for key in ["pantile","wash","soot","apron","fall"]:
			m[key].set_shader_parameter("wet",float(wet))
	if force or absf(glow-night)>.008:
		glow=night
		m.paperpane.emission_energy_multiplier=.04+.423*night
		m.ember.emission_energy_multiplier=.194+1.074*night
		m.honey.emission_energy_multiplier=.137+1.078*night
		for l in warm:l.light_energy=float(l.get_meta("power"))*lerpf(.142,1.,night)
	var lit:=hour>=5. and hour<=8.32 or hour>=11.39 and hour<=13.3 or hour>=16.25 and hour<=20.01
	for stack in chimneys:stack.visible=lit

func _process(dt:float)->void:
	_timer-=dt
	if _timer>.0:return
	_timer=.491
	if hub.player.global_position.distance_squared_to(O)<501.*501. or hub.player.camera.global_position.distance_squared_to(O)<501.*501.:
		_update_day()
