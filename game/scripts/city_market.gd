extends Node3D
## Xingxili, an original neighbourhood market on the approach to Xishan.
## Local +Z is the sunny side. Portal, stairs and shopfronts share one datum.
const O:=Vector3(-2060.,22.,-1040.)
const L:=.072
const U:=4.384
const FRONT:=1.074
const BACK:=-10.914
const STAIR_X:=15.897
const NOZZLE:=Vector3(.214,.072,.0)
const RISE:=U-L
const RUN:=10.348
const LANDING:=-5.174
const BOOK:=0
const OVEN:=1
const CLAY:=2
const TEA:=3
const FRUIT:=4
const FLORIST:=5
const PHOTO:=6
const CYCLE:=7
const X:=[-8.4,8.4,-23.6,23.6,-34.33,34.33,-45.06,45.06]
const SIGN:=["山隅书局","杏溪饼房","素坯陶社","小满山茶","坡上果圃","春信花房","落日暗房","谷间骑行"]
const SUB:=["HILLSIDE  BOOKS","XINGXI  BAKERY","EARTH  &  FIRE","XIAOMAN  TEA","HILL  ORCHARD","STEMS  &  LEAVES","DUSK  STUDIO","VALLEY  CYCLES"]
const COAT:=["deep","clayred","deep","lichen","clayred","lichen","deep","indigo"]
const ART:=[13,12,15,11,10,14,17,18]
const CAPTION:=["荷影","稻香","松子","晚渡","林声","雁行","山弯","斜照"]
const Cloth:=preload("res://scripts/pleated_fabric.gd")
var h
var yard
var lake
var m:Dictionary
var rng:=RandomNumberGenerator.new()
var hull:=StaticBody3D.new()
var g:Geo
var d:Geo
var glass:Geo
var goods:Geo
var glow:Geo
var shade:Geo
var windows:Geo
var lights:Array[OmniLight3D]=[]
var art:Array[StandardMaterial3D]=[]
var trees:Dictionary={}
var foliage:Dictionary={}
var specimens:Dictionary={}
var _last_sun:=-1.
var _last_wet:=-1
var _timer:=.0
var _turning:=false
var table:=Node3D.new()
var clay_piece:=Node3D.new()
var print_idx:=0
var proof:StandardMaterial3D
var bouquet:=Node3D.new()
var flower_mood:=0
var loaves:Array=[]
var outdoors:Array=[]
var _last_order:=-1
var _terminals:Dictionary={}
var _cakes:Array[MeshInstance3D]=[]
var _sold:=0
var _cake_steam:MeshInstance3D
var _tea_arm:=Node3D.new()
var _fill:=Node3D.new()
var _mist:MeshInstance3D
var _bowl:=Vector3.ZERO
var _jet:Array[MeshInstance3D]=[]
var _pouring:=false

static func install(hub)->void:
	if hub.has_node("Xingxili"):return
	var market:=new()
	market.name="Xingxili"
	market.position=O
	market.h=hub
	market.yard=hub.yard
	market.lake=hub.get_node("LakeHouse")
	hub.add_child(market)
	market._build()

func _build()->void:
	rng.seed=730024
	add_child(hull)
	hull.name="ArcadesAndRooms"
	_palette()
	g=Geo.new(m)
	d=Geo.new(m)
	glass=Geo.new(m)
	goods=Geo.new(m)
	glow=Geo.new(m)
	shade=Geo.new(m)
	windows=Geo.new(m)
	_promenade()
	_portal()
	_upper_walk()
	_commit("MarketArcade")
	for s:float in [-1.,1.]:
		_stairs(s)
		_upper_wing(s)
		_directory(s)
		_commit("WestTerrace" if s<0. else "EastTerrace")
	# Stock and counters are culled by shop. A view inside the bakery does
	# not submit the florist's bouquets on the opposite side of the block.
	for i:int in [0,1,2,4,6,3,5,7]:
		_shop(i)
		_mesh(windows,"Display"+str(i),48.)
		_mesh(goods,"Stock"+str(i),26.,false)
		if i in [1,6,7]:_commit("Boutiques"+str(i))
	_exhibition()
	_commit("SkyGallery")
	_courtyard()
	_bistro()
	_garden()
	_commit("Alfresco")
	_mesh(shade,"Contact",54.,false)
	_mesh(glow,"IlluminatedTrim",113.,false)
	_finish_plants()
	_finish_bread()
	_actions()
	_day(true)
	g=null
	d=null
	glass=null
	goods=null
	shade=null
	glow=null
	windows=null

func _mat(id:String,col:String,rough:=.78,metal:=.0)->StandardMaterial3D:
	var a:=StandardMaterial3D.new()
	a.albedo_color=Color(col)
	a.roughness=rough
	a.metallic=metal
	m[id]=a
	return a

func _scan(id:String,key:String,tint:String,uv:float,normal:=.571)->void:
	var a:=_mat(id,tint,.836)
	var prefix:="res://assets/"+key
	a.albedo_texture=load(prefix+"_Diffuse.jpg")
	a.normal_enabled=true
	a.normal_texture=load(prefix+"_nor_gl.jpg")
	a.normal_scale=normal
	if ResourceLoader.exists(prefix+"_Rough.jpg"):
		a.roughness_texture=load(prefix+"_Rough.jpg")
		a.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
	a.uv1_triplanar=true
	a.uv1_scale=Vector3.ONE*uv
	a.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	a.cull_mode=BaseMaterial3D.CULL_DISABLED

func _palette()->void:
	m=yard.mats.duplicate()
	m.yixing=lake.m.clay
	for key in ["glaze","ivory","blue","fired","tea","paper","jade","wire","post","sprout","petal","steel"]:m[key]=lake.m[key]
	_scan("firedbrick","surface/red_brick_03","e2c5b0",.619,.827)
	_scan("chalk","surface/white_plaster_02","efe3ca",.481)
	_scan("humus","yard/brown_mud_leaves_01","e3d6c1",.533,.628)
	_scan("warmstone","surface/concrete_wall_004","f1ddbf",.41,.374)
	_scan("travertine","surface/concrete_pavement_02","ffeeda",.419,.329)
	_scan("slab","surface/pavement_04","d6d0c8",.451,.563)
	_scan("walnut","surface/life_rough_wood","795238",.636,.257)
	_scan("cypress","surface/life_japanese_cedar_planks","bc986d",.428,.49)
	_scan("charwood","surface/life_dark_wood","977769",.612,.363)
	_scan("linen","farm_fabric_pattern_07","f9e9ca",.734,.322)
	_scan("cotton","farm_quatrefoil_jacquard_fabric","c78a56",1.117,.224)
	for r in [["deep","313a37"],["clayred","96472c"],["lichen","426459"],["indigo","34485a"],["bone","ede3cf"],["leafy","47623b"],["fern","768936"],["blush","edb196"],["bloom","f4d9d2"],["chalkink","323a38"],["tan","be9255"],["cream","efcc7d"],["yam","c16021"],["sage","8da292"],["oliveoil","8a8632"],["sand","d8b383"],["wheat","c68742"],["husk","957049"],["glint","f7e8cb"]]:
		_mat(r[0],r[1])
	for id in ["leafy","fern","bloom","blush","bone","clayred","lichen","indigo","deep"]:
		m[id].cull_mode=BaseMaterial3D.CULL_DISABLED
	_mat("rail","363a38",.47,.62)
	_mat("alloy","938d7c",.394,.73)
	_mat("antique","b58856",.42,.61)
	_mat("pewter","415250",.19,.173)
	_mat("wax","ece6cf",.23)
	for r in [["lamp","fff0cf","ffcc8e"],["coin","e8c987","ffbb5d"],["daywhite","eee2c6","fff7e6"]]:
		var light:=_mat(r[0],r[1],.503)
		light.emission_enabled=true
		light.emission=Color(r[2])
	var clear:=ShaderMaterial.new()
	clear.shader=preload("res://scripts/city_market_window.gdshader")
	clear.set_shader_parameter("dust",load("res://assets/surface/life_rough_wood_Rough.jpg"))
	m.clear=clear
	var cast:=ShaderMaterial.new()
	cast.shader=preload("res://shaders/lake_shadow.gdshader")
	cast.set_shader_parameter("density",.532)
	m.ao=cast
	for i in ART.size():
		var picture:=_mat("print"+str(i),"fff9ea",.664)
		var path:="res://assets/trips/%d.png"%ART[i]
		picture.albedo_texture=load(path)
		picture.emission_enabled=true
		picture.emission_texture=picture.albedo_texture
		picture.emission=Color("fff9ef")
		picture.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
		picture.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		art.append(picture)
	proof=art[0].duplicate()
	m.proof=proof

func _mesh(b:Geo,title:String,reach:float,cast:=true,owner_:Node3D=null)->void:
	var mi:=b.commit(owner_ if owner_ else self,title,cast)
	if mi:
		mi.visibility_range_end=reach
		mi.visibility_range_end_margin=minf(11.,reach*.093)

func _commit(title:String)->void:
	_mesh(g,title,429.)
	_mesh(d,title+"Handwork",74.,title in ["MarketArcade","WestTerrace","EastTerrace"])
	_mesh(glass,title+"Glass",109.,false)
	_mesh(windows,title+"Displays",71.)
	_mesh(goods,title+"Stock",45.,false)

func _body(p:Vector3,size:Vector3,yaw:=.0,pitch:=.0)->void:
	var col:=CollisionShape3D.new()
	var b:=BoxShape3D.new()
	b.size=size
	col.shape=b
	col.transform=Transform3D(Basis.from_euler(Vector3(pitch,yaw,.0)),p)
	hull.add_child(col)

func _model(key:String,p:Vector3,height:float,turn:=.0,index:=-1,reach:=46.)->Node3D:
	var prop:Node3D=yard.model(self,key,p,height,turn,index,reach)
	# Small items under solid ceilings receive lighting and contact marks.
	# They do not need to render again into the sun's cascades.
	if p.z<1. and p.y<U:
		for part:MeshInstance3D in prop.find_children("*","MeshInstance3D",true,false):
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return prop

func _ao(p:Vector3,w:float,z:float,yaw:=.0)->void:
	shade.card("ao",p+Vector3.UP*.006,Vector3.RIGHT.rotated(Vector3.UP,yaw),Vector3.FORWARD.rotated(Vector3.UP,yaw),w,z)

func _label(line:String,p:Vector3,height:float,color:="f6dfad",yaw:=.0,font:="serif_bold",tilt:=.0,lit:=false)->Label3D:
	var lab:=Label3D.new()
	lab.font=h.mats.get_font(font)
	lab.text=line
	lab.font_size=120
	lab.pixel_size=height/120.
	lab.position=p
	lab.rotation=Vector3(tilt,yaw,.0)
	lab.modulate=Color(color)
	lab.shaded=not lit
	lab.outline_size=0
	lab.double_sided=false
	lab.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	lab.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lab.visibility_range_end=clampf(height*216.,10.,128.)
	lab.visibility_range_end_margin=2.8
	add_child(lab)
	return lab

func _light(p:Vector3,reach:float,watts:float,indoor:=true,promenade:=false)->void:
	var lamp:=OmniLight3D.new()
	lamp.light_color=Color("ffdda5" if indoor else "ffcb87")
	lamp.omni_range=reach
	lamp.omni_attenuation=1.19
	lamp.light_specular=.234
	lamp.position=p
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=28. if promenade else 14.
	lamp.distance_fade_length=13.
	lamp.set_meta("power",watts)
	lamp.set_meta("day",.521 if indoor else .0)
	lamp.shadow_enabled=false
	lights.append(lamp)
	add_child(lamp)

func _day(force:=false)->void:
	var hour:float=h.main.daylight.hour
	var night:=maxf(1.-smoothstep(5.41,7.273,hour),smoothstep(15.721,18.672,hour))
	var wet:=1 if h.world.weather==3 else 0
	if force or _last_wet!=wet:
		_last_wet=wet
		m.clear.set_shader_parameter("wet",float(wet))
		m.flooring.set_shader_parameter("wet",float(wet))
	if force or absf(_last_sun-night)>.006:
		_last_sun=night
		m.lamp.emission_energy_multiplier=.656+1.357*night
		m.coin.emission_energy_multiplier=.236+1.228*night
		m.daywhite.emission_energy_multiplier=.412+1.174*night
		for picture in art:picture.emission_energy_multiplier=.273+night*.104
		proof.emission_energy_multiplier=.341+night*.113
		for lamp in lights:
			lamp.light_energy=float(lamp.get_meta("power"))*lerpf(float(lamp.get_meta("day")),1.,night)
			lamp.visible=lamp.light_energy>.016

func _process(dt:float)->void:
	_timer-=dt
	if _timer>.0:return
	_timer=.367
	if h.player.global_position.distance_squared_to(O)<462.*462. or h.player.camera.global_position.distance_squared_to(O)<462.*462.:
		_day()

func _promenade()->void:
	var paving:=ShaderMaterial.new()
	paving.shader=preload("res://scripts/city_market_floor.gdshader")
	paving.set_shader_parameter("granite",load("res://assets/surface/pavement_04_Diffuse.jpg"))
	paving.set_shader_parameter("veins",load("res://assets/surface/pavement_04_nor_gl.jpg"))
	paving.set_shader_parameter("clay",load("res://assets/yard/brick_pavement_03_Diffuse.jpg"))
	paving.set_shader_parameter("brick",load("res://assets/yard/brick_pavement_03_nor_gl.jpg"))
	paving.set_shader_parameter("mineral",load("res://assets/surface/concrete_wall_004_Diffuse.jpg"))
	m.flooring=paving
	var ground:=PlaneMesh.new()
	ground.size=Vector2(110.397,39.784)
	ground.material=paving
	var path:=MeshInstance3D.new()
	path.name="PavedPromenade"
	path.position=Vector3.UP*(L-.009)
	path.mesh=ground
	path.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	path.visibility_range_end=327.
	add_child(path)
	_body(Vector3(6.787,-.041,.0),Vector3(96.717,.207,39.773))
	_body(Vector3(-48.365,-.041,-6.091),Vector3(13.616,.206,27.54))
	for s:float in [-1.,1.]:
		g.box("warmstone",Vector3(.213,.116,39.86 if s>0. else 27.649),Vector3(s*55.16,.017,.0 if s>0. else -6.039))
		for j in 16:
			g.box("slab",Vector3(3.419,.11,.167),Vector3(1.734*s+j*3.444*s,.017,-19.858))
		# Long slot drain with brushed steel crosspieces in the gaps.
		for x in [6.,23.,40.]:
			g.box("rail",Vector3(3.619,.043,.13),Vector3(s*x,.049,5.454))
			for i in 36:d.box("alloy",Vector3(.014,.008,.112),Vector3(s*x+(i-17.5)*.1,.075,5.454))
	h.zone("xingxi_galleria",AABB(O+Vector3(-13.674,-.053,-11.139),Vector3(27.348,4.294,15.273)))

func _portal()->void:
	# Reclaimed brick voussoirs on a warm lime-mortar backing frame the tree.
	var spring:=3.542
	var r:=2.974
	var top:=8.427
	var front:=4.582
	var rise:=Vector3.UP*spring
	for s:float in [-1.,1.]:
		g.box("firedbrick",Vector3(1.096,spring,.911),Vector3(s*3.522,spring*.5,front-.444))
		g.box("warmstone",Vector3(1.163,.459,.996),Vector3(s*3.522,.237,front-.437))
		_body(Vector3(s*3.522,1.911,front-.444),Vector3(1.102,3.788,.911))
		d.box("antique",Vector3(.057,3.,.064),Vector3(s*3.259,1.989,front+.044))
		glow.box("coin",Vector3(.017,2.784,.012),Vector3(s*3.259,1.97,front+.081))
		_light(Vector3(s*3.379,2.887,front+.25),3.531,1.433,false)
		# A discreet bronze street number sits at hand height.
		d.box("deep",Vector3(.452,.729,.048),Vector3(s*3.649,1.463,front+.046))
		_label("西 山 道",Vector3(s*3.649,1.659,front+.081),.071,"eecb92")
		_label("16",Vector3(s*3.649,1.477,front+.082),.192,"f1dbb6",.0,"sans_bold")
		_label("杏溪里",Vector3(s*3.649,1.293,front+.085),.084,"e3c994")
		_ao(Vector3(s*3.522,L,4.101),1.434,1.273)
	var center:=Vector3(.0,spring,front)
	var thickness:=Vector3.FORWARD*.928
	for i in 41:
		var a:=PI*i/41.
		var b:=PI*(i+1)/41.
		var l:=Vector3(cos(a),sin(a),.0)
		var u:=Vector3(cos(b),sin(b),.0)
		var p:=center+l*r
		var q:=center+u*r
		var p1:=Vector3(p.x,top,front)
		var q1:=Vector3(q.x,top,front)
		g.quad("firedbrick",p,q,q1,p1)
		g.quad("chalk",p1+thickness,q1+thickness,q+thickness,p+thickness)
		g.quad("firedbrick",p,p+thickness,q+thickness,q)
		var tail:=Vector3.BACK*.066
		var m0:=center+l*(r+.376)+tail
		var m1:=center+u*(r+.376)+tail
		g.quad("firedbrick",p+tail,q+tail,m1,m0)
		d.cyl_between("warmstone",p+tail,m0,.008,6)
		d.cyl_between("antique",p+tail,q+tail,.019,7)
		d.cyl_between("antique",m0,m1,.016,7)
		glow.cyl_between("coin",p+Vector3.FORWARD*.287,q+Vector3.FORWARD*.287,.021,7)
	for s:float in [-1.,1.]:
		g.box("firedbrick",Vector3(1.097,top-spring,.928),Vector3(s*3.522,(top+spring)*.5,front-.464))
	g.box("antique",Vector3(8.255,.088,1.053),Vector3(.0,top,front-.426))
	g.box("deep",Vector3(8.346,.071,1.115),Vector3(.0,top+.068,front-.426))
	# Layered lettering without a billboard above the shops.
	_label("杏  溪  里",Vector3(.0,7.843,front+.106),.704,"ffdfa1",.0,"serif_bold",.0,true)
	_label("X I N G X I    M A R K E T",Vector3(.0,7.289,front+.108),.154,"ffe5bc",.0,"sans_medium",.0,true)
	for side:float in [-1.,1.]:
		d.box("antique",Vector3(1.317,.026,.037),Vector3(side*2.117,7.843,front+.051))
		d.torus("antique",.082,.019,Vector3(side*2.827,7.843,front+.061),Basis(Vector3.RIGHT,PI*.5),16,6)
		glow.box("lamp",Vector3(1.289,.009,.009),Vector3(side*2.117,7.843,front+.071))
	# Underpass soffit. Store returns have a side entrance halfway through.
	for j in 29:
		var x:=(j-14)*.207
		d.box("cypress",Vector3(.139,.114,12.374),Vector3(x,U-.482,-4.93))
	for z in [.809,-3.863,-8.459]:
		d.box("rail",Vector3(1.747,.062,.091),Vector3(0.,U-.564,z))
		glow.box("daywhite",Vector3(1.623,.017,.063),Vector3(0.,U-.601,z))
		_light(Vector3(.0,3.326,z),5.613,2.481,true,true)

func _flat(x1:float,x2:float,z1:float,z2:float)->void:
	var size:=Vector3(x2-x1,.314,z2-z1)
	var center:=Vector3((x1+x2)*.5,U-.157,(z1+z2)*.5)
	g.box("warmstone",size,center)
	_body(center,size)
	g.box("slab",Vector3(size.x-.031,.029,size.z-.031),center+Vector3.UP*.149)

func _guard(a:Vector3,b:Vector3,wood:=false)->void:
	var delta:=b-a
	var len_:=delta.length()
	var axis:=delta/len_
	var yaw:=atan2(-axis.z,axis.x)
	var mid:=(a+b)*.5
	var count:=maxi(1,ceili(len_/1.636))
	g.box("rail",Vector3(len_,.052,.049),mid+Vector3.UP*1.058,yaw)
	d.box("cypress",Vector3(len_,.024,.072),mid+Vector3.UP*1.088,yaw)
	d.box("rail",Vector3(len_,.042,.037),mid+Vector3.UP*.127,yaw)
	for j in range(count+1):
		var p:=a+axis*(j*len_/count)
		g.box("rail",Vector3(.046,1.066,.046),p+Vector3.UP*.534,yaw)
		d.box("alloy",Vector3(.098,.025,.068),p+Vector3.UP*.026,yaw)
	if wood:
		var slats:=maxi(2,roundi(len_/.138))
		for i in slats:
			d.box("walnut",Vector3(.036,.911,.055),a+axis*((i+.5)*len_/slats)+Vector3.UP*.594,yaw)
	else:
		glass.card("clear",mid+Vector3.UP*.593,axis,Vector3.UP,(len_-.017)*.5,.4415)
	_body(mid+Vector3.UP*.547,Vector3(len_,1.107,.103),yaw)

func _upper_walk()->void:
	_flat(-13.747,13.747,-11.207,3.653)
	_guard(Vector3(-13.633,U,-11.084),Vector3(13.633,U,-11.084))
	_guard(Vector3(-13.635,U,3.429),Vector3(13.635,U,3.429))
	g.box("charwood",Vector3(27.597,.258,.063),Vector3(.0,U-.141,3.682))
	glow.box("lamp",Vector3(27.583,.023,.027),Vector3(.0,U-.242,3.716))
	for s:float in [-1.,1.]:
		var left:=13.747 if s>0. else -18.081
		_flat(left,left+4.334,-11.207,LANDING)
		_guard(Vector3(13.65*s,U,-11.079),Vector3(18.15*s,U,-11.079))
		_guard(Vector3(13.639*s,U,3.412),Vector3(13.639*s,U,LANDING))
		_flat(18.081 if s>0. else -50.691,50.691 if s>0. else -18.081,-11.207,4.247)
		_guard(Vector3(18.189*s,U,LANDING),Vector3(18.189*s,U,4.108))
		_guard(Vector3(18.189*s,U,4.108),Vector3(50.563*s,U,4.108),s<0.)
		_guard(Vector3(18.148*s,U,-11.081),Vector3(50.561*s,U,-11.081))
		_guard(Vector3(50.562*s,U,4.105),Vector3(50.562*s,U,-11.081))
		g.box("rail",Vector3(32.73,.33,.117),Vector3(s*34.39,U-.147,4.305))
		glow.box("lamp",Vector3(32.616,.028,.028),Vector3(s*34.39,U-.223,4.373))
		# A slender pergola rather than a second opaque shop behind the portal.
		for x:float in [3.509,8.377,13.209]:
			for z in [-10.126,-4.306,1.509]:
				var foot:=Vector3(x*s,U,z)
				g.box("rail",Vector3(.182,3.184,.219),foot+Vector3.UP*1.583)
				_body(foot+Vector3.UP*1.579,Vector3(.2,3.201,.227))
			g.box("rail",Vector3(.197,.202,12.616),Vector3(x*s,U+3.19,-4.29))
		for z in [-10.126,-4.306,1.509]:
			g.box("rail",Vector3(10.446,.15,.202),Vector3(8.414*s,U+3.248,z))
		for j in 35:
			var x:=s*(3.424+.293*j)
			d.box("cypress",Vector3(.129,.224,12.372),Vector3(x,U+3.421,-4.29),.0,.0,.193)
		g.box("warmstone",Vector3(10.588,.357,.126),Vector3(8.406*s,U+3.302,1.976))
		for j in 6:
			var x:=s*(4.437+j*1.616)
			d.box("walnut",Vector3(.159,.147,.94),Vector3(x,U+3.193,1.767))
		h.zone("xingxi_wing"+str(int(s)),AABB(O+Vector3(18.074 if s>0. else -50.707,-.037,-11.123),Vector3(32.623,U-.053,15.31)))

func _stairs(s:float)->void:
	var start:=Vector3(STAIR_X*s,L,LANDING)
	var center:=start+Vector3(.0,RISE*.5,RUN*.5)
	var angle:=atan2(RISE,RUN)
	var length:=Vector2(RISE,RUN).length()
	var normal:=Vector3.UP.rotated(Vector3.RIGHT,angle)
	_body(center-normal*.092,Vector3(3.947,.262,length+.078),.0,angle)
	var depth:=RUN/28.
	for j in 28:
		var y:=RISE*(28.-j)/28.
		var p:=start+Vector3(0.,y,(j+.5)*depth)
		g.box("warmstone",Vector3(3.981,.161,depth+.009),p-Vector3.UP*.089)
		d.box("travertine",Vector3(3.879,.043,depth+.046),p-Vector3.UP*.018)
		d.box("alloy",Vector3(3.791,.005,.017),p+Vector3(.0,.006,depth*.5-.03))
		if j%4==1:
			for side:float in [-1.,1.]:
				glow.box("lamp",Vector3(.214,.027,.012),p+Vector3(side*1.528,-.076,depth*.5+.009))
	# Closed, stone-faced stringers carry the two continuous handrails.
	for t:float in [-1.,1.]:
		var x:=1.917*t
		var foot:=start+Vector3(x,.0,.0)
		g.box("firedbrick",Vector3(.219,.388,length+.093),center+Vector3(x,-.031,.0),.0,angle)
		g.box("warmstone",Vector3(.249,.066,length+.084),center+Vector3(x,.182,.0),.0,angle)
		_body(center+Vector3(x,.293,.0),Vector3(.244,1.482,length),.0,angle)
		var low:=foot+Vector3.BACK*RUN
		var high:=foot+Vector3.UP*RISE
		g.cyl_between("rail",low+Vector3.UP,high+Vector3.UP,.038,9)
		d.cyl_between("cypress",low+Vector3.UP*1.032,high+Vector3.UP*1.032,.031,10)
		for i in range(0,29,2):
			var p:=high.lerp(low,i/28.)
			g.cyl("rail",.024,.026,.894,p+Vector3.UP*.129,8)
			d.cyl("antique",.039,.043,.077,p+Vector3.UP*.184,8)
		g.box("firedbrick",Vector3(.289,3.976,.317),foot+Vector3.UP*1.997)
	# Stepped substrate makes the stair solid from beneath as well.
	g.box("warmstone",Vector3(3.979,.187,length-.15),center-Vector3.UP*.206,.0,angle)
	_body(center-normal*.264,Vector3(3.914,.211,length-.156),.0,angle)
	# Keep the ground underneath fully closed so there is no low-headroom trap.
	g.box("chalk",Vector3(4.133,3.924,.173),start+Vector3(0.,1.974,.094))
	for j in 7:
		var y:=maxf(.0,RISE*(6.-j)/7.-.087)
		if y>.02:_body(start+Vector3(.0,y*.5,RUN*(j+.5)/7.),Vector3(4.074,y,RUN/7.))
	for side:float in [-1.,1.]:
		var a:=start+Vector3(2.033*side,-.038,.0)
		var b:=a+Vector3.UP*(RISE-.069)
		var c:=a+Vector3.BACK*(RUN-.147)
		g.tri("firedbrick",a,b,c)
	# Accessible wayfinding at the newel.
	d.box("deep",Vector3(.371,.819,.113),start+Vector3(-1.913*s,.527,RUN+.042))
	_label("2F",start+Vector3(-1.913*s,.727,RUN+.112),.134,"ffdcad",.0,"sans_bold",.0,true)
	_label("山廊\n影展",start+Vector3(-1.913*s,.457,RUN+.113),.107,"f4d8b2",.0,"serif_bold",.0,true)
	_light(start+Vector3(.0,1.231,RUN-.727),3.421,1.224,false)

func _upper_wing(s:float)->void:
	# Louver rhythm, recessed parapets and tall clerestory windows.
	# The walk all the way around each wing is continuous.
	var west:=s<0.
	var shell:="warmstone" if west else "firedbrick"
	var finish:="chalk" if west else "cypress"
	var z:=-1.082 if west else -.518
	var rise:=3.583 if west else 3.243
	var x:=s*34.348
	var depth:=8.112+z
	var center:=Vector3(x,U+rise*.5,z-depth*.5)
	g.box("charwood",Vector3(28.344,rise,depth),center)
	_body(center,Vector3(28.576,rise,depth+.18))
	g.box(shell,Vector3(28.614,rise+.174,.278),Vector3(x,center.y,-8.139))
	for side:float in [-1.,1.]:
		g.box(shell,Vector3(.29,rise+.143,depth+.175),center+Vector3(side*14.214,.0,.0))
	for i in 3:
		var cx:=s*(24.886+9.459*i)
		var ht:=rise+(.884 if i==1 and not west else .297 if i!=1 and west else .0)
		var roof:=Vector3(cx,U+ht,z)
		g.box(shell,Vector3(9.456,ht-rise+.27,depth+.46),roof+Vector3(.0,-(ht-rise)*.5,-depth*.5))
		g.box("rail",Vector3(10.188,.148,depth+1.669),roof+Vector3(.0,.177,-depth*.5+.448))
		g.box("cypress",Vector3(10.189,.096,1.448),roof+Vector3(.0,.061,.877))
		g.box(finish,Vector3(10.223,.491,.261),roof+Vector3(.0,.093,1.449))
		glow.box("coin",Vector3(10.162,.016,.029),roof+Vector3(.0,-.148,1.31))
		# A transparent reveal, curtain rail and individual bronze fins.
		for bay in 6:
			var bx:=cx+(bay-2.5)*1.438
			var p:=Vector3(bx,U+rise*.478,z)
			g.box("glass_soft",Vector3(1.423,rise-.594,.084),p+Vector3.BACK*.058)
			g.box("rail",Vector3(.056,rise-.511,.138),p+Vector3(.706,.0,.096))
			d.box("alloy",Vector3(1.403,.037,.027),p+Vector3(0.,rise*.232,.116))
			if (bay+i)%3!=1:
				for fin in 4:
					var u:=(fin-1.5)*.371
					d.box("walnut" if west else "cypress",Vector3(.073,rise-.437,.282),p+Vector3(u,.0,.252),s*.382)
			else:
				# Narrow warm curtains are drawn to alternating sides.
				for j in 4:
					d.box("linen",Vector3(.106,rise-.677,.053),p+Vector3((.491+.077*j)*s,.0,.12+.022*sin(j*1.19)),s*.419)
		for k:float in [-1.,1.]:
			g.box(shell,Vector3(.516,rise,.648),Vector3(cx+k*4.553,U+rise*.5,z+.196))
		g.box(shell,Vector3(9.456,.439,.399),Vector3(cx,U+.196,z+.13))
		g.box("warmstone",Vector3(9.453,.117,.47),Vector3(cx,U+.417,z+.14))
		# Staggered perforated brick screens, open between the courses.
		if i==(0 if west else 2):
			var screen:=Vector3(cx+3.437*s,U,z+.683)
			for j in 17:
				for k in 5:
					var bx:=(k-2)*.439+.118*(j%2)
					d.box("firedbrick",Vector3(.283 if j%2 else .417,.151,.191),screen+Vector3(bx,.219+j*.172,.0))
			g.box("warmstone",Vector3(2.317,.165,.352),screen+Vector3.UP*.086)
			_body(screen+Vector3.UP*1.582,Vector3(2.331,3.161,.36))
		_light(Vector3(cx,U+2.74,z+1.264),4.79,1.567,false)
	# Two quiet breaks in the long rail.
	for i in 3:
		var center_x:=s*(22.489+i*11.077)
		_planter(Vector3(center_x,U,3.467),Vector2(3.577,.771),.373)

func _directory(s:float)->void:
	# Enamel directory on the solid return wall, across the stair opening.
	var yaw:=-s*PI*.5
	var axis:=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var normal:=Vector3.BACK.rotated(Vector3.UP,yaw)
	var p:=Vector3(19.954*s,U+1.767,-4.589)
	d.box("antique",Vector3(3.282,1.776,.082),p,yaw)
	d.box("deep",Vector3(3.233,1.728,.051),p+normal*.029,yaw)
	d.box("rail",Vector3(3.31,.091,.287),p+normal*.093+Vector3.UP*.961,yaw)
	glow.box("lamp",Vector3(3.21,.019,.047),p+normal*.189+Vector3.UP*.912,yaw)
	_label("杏 溪 里   /   商 铺 指 南",p+normal*.063+Vector3.UP*.583,.188,"ffda98",yaw,"serif_bold",.0,true)
	for y in [.357,-.414]:
		d.box("antique",Vector3(2.86,.013,.011),p+normal*.057+Vector3.UP*y,yaw)
	for row in 2:
		var row_y:=.164-.357*row
		var at:=p+normal*.067+Vector3.UP*row_y
		_label("西街" if row==0 else "东街",at-axis*1.219,.149,"eab96f",yaw,"serif_bold",.0,true)
		for j in 4:
			var id:=2*j+row
			var x:=-.727+.611*j
			d.box(COAT[id],Vector3(.585,.269,.022),at+axis*x,yaw)
			_label(SIGN[id],at+axis*x+normal*.018,.119,"fff0da",yaw,"sans_medium",.0,true)
	_label("2F      山野影展    ·    观景露台",p+normal*.068-Vector3.UP*.627,.141,"f8d5a9",yaw,"serif_bold",.0,true)

func _shop(i:int)->void:
	var x:float=X[i]
	var half:=5.197 if i<2 else 5.365
	var style:String=COAT[i]
	var fill:="firedbrick" if i in [OVEN,FRUIT,PHOTO] else "chalk"
	var depth:=FRONT-BACK
	var center:=Vector3(x,2.041,(BACK+FRONT)*.5)
	g.box("cypress" if i in [BOOK,TEA,PHOTO] else "travertine",Vector3(half*2.,.068,depth),Vector3(x,L-.034,center.z))
	g.box("chalk",Vector3(half*2.,.081,depth),center+Vector3.UP*1.954)
	g.box(fill,Vector3(half*2.,4.063,.231),Vector3(x,2.026,BACK))
	_body(Vector3(x,2.027,BACK),Vector3(half*2.,4.063,.254))
	# Narrow battens and metal ceiling tracks repeat across the reveal.
	for j in 5:
		var z:=.417-j*2.521
		d.box("walnut",Vector3(half*2.-.084,.151,.159),Vector3(x,3.853,z))
		for s:float in [-1.,1.]:
			d.cyl("rail",.068,.066,.182,Vector3(x+s*3.102,3.598,z),9)
			glow.cyl("daywhite",.062,.061,.009,Vector3(x+s*3.102,3.593,z),9)
	for s:float in [-1.,1.]:
		var wall_x:=x+s*(half-.098)
		if i<2 and s*x<0.:
			# A second entrance from the sheltered lane opens to the bookshop and bakery.
			for seg in [[BACK,-5.678],[-3.381,FRONT]]:
				var len_:float=seg[1]-seg[0]
				var p:=Vector3(wall_x,2.038,(seg[1]+seg[0])*.5)
				g.box("warmstone",Vector3(.189,.49,len_),p-Vector3.UP*1.814)
				g.box(fill,Vector3(.189,1.138,len_),p+Vector3.UP*1.481)
				glass.card("clear",p-Vector3.UP*.322,Vector3.FORWARD,Vector3.UP,len_*.5,1.2685)
				for k in 4:
					d.box("rail",Vector3(.103,2.681,.054),p+Vector3(.0,-.331,(k/3.-.5)*len_))
				_body(p,Vector3(.204,4.071,len_))
			g.box("walnut",Vector3(.206,1.238,2.354),Vector3(wall_x,3.424,-4.528))
		else:
			g.box("chalk",Vector3(.194,4.071,depth),Vector3(wall_x,2.021,center.z))
			_body(Vector3(wall_x,2.021,center.z),Vector3(.193,4.073,depth))
			g.box("walnut",Vector3(.209,.251,depth),Vector3(wall_x,.185,center.z))
		var w:=half-1.148
		var pane:=Vector3(x+s*(1.148+w*.5),1.526,FRONT)
		g.box("warmstone",Vector3(w,.273,.249),pane-Vector3.UP*1.393)
		glass.card("clear",pane+Vector3.UP*.117,Vector3.RIGHT,Vector3.UP,w*.5,1.378)
		_body(pane,Vector3(w,3.056,.142))
		for k in 3:
			var rail_x:=pane.x+(k-1)*s*w*.5
			g.box("rail",Vector3(.072,2.822,.121),Vector3(rail_x,1.626,FRONT))
		for y in [.281,2.514,2.983]:
			d.box("rail",Vector3(w,.057,.113),Vector3(pane.x,y,FRONT))
		g.box(fill,Vector3(.352,4.031,.483),Vector3(wall_x,2.016,FRONT-.033))
		# Slid back, full-height glazed leaves and satin bronze pulls.
		var entry:=Vector3(x+s*1.239,1.391,FRONT+.139)
		d.box("alloy",Vector3(.055,2.648,.068),entry)
		glass.card("clear",entry+Vector3.RIGHT*s*.424,Vector3.RIGHT,Vector3.UP,.4185,1.2635)
		d.box("alloy",Vector3(.045,2.649,.049),entry+Vector3.RIGHT*s*.865)
		for yy in [.147,2.691]:
			d.box("alloy",Vector3(.872,.068,.062),Vector3(entry.x+s*.43,yy,entry.z))
		d.cyl("antique",.021,.021,.784,Vector3(entry.x,.826,entry.z+.081),9)
		for y in [.917,1.53]:
			d.cyl_between("antique",Vector3(entry.x,y,entry.z),Vector3(entry.x,y,entry.z+.081),.015,7)
		var mullion_z:=3.119 if i<2 else 3.743
		var axis:=x+s*(half-.137)
		if not (i<2 and x*s<0.):
			g.box("rail",Vector3(.197,4.12,.214),Vector3(axis,2.061,mullion_z))
			d.box("walnut",Vector3(.218,2.541,.237),Vector3(axis,1.35,mullion_z))
			d.box("warmstone",Vector3(.279,.248,.31),Vector3(axis,.153,mullion_z))
			_body(Vector3(axis,2.019,mullion_z),Vector3(.251,4.023,.254))
			_ao(Vector3(axis,L,mullion_z),.63,.58)
		_display(i,s,pane.x)
	g.box(style,Vector3(2.*half-.388,1.078,.313),Vector3(x,3.502,FRONT-.016))
	g.box("charwood",Vector3(2.*half-.241,.162,.648),Vector3(x,3.021,FRONT+.103))
	glow.box("lamp",Vector3(2.*half-.667,.029,.031),Vector3(x,2.954,FRONT+.354))
	# A shadowed transom behind the sign keeps both lines readable on the approach.
	for k in 31:
		d.box("charwood",Vector3(.063,.823,.039),Vector3(x+(k-15)*.314,3.521,FRONT+.157))
	for yy in [3.136,3.924]:
		d.box("antique",Vector3(2.*half-.449,.023,.045),Vector3(x,yy,FRONT+.174))
	d.box("charwood",Vector3(2.44,.056,.836),Vector3(x,L-.022,FRONT+.442))
	for j in 13:
		d.box("rail",Vector3(2.392,.007,.017),Vector3(x,L+.008,FRONT+.096+.059*j))
	# Fascia is visible from across the plaza. A perpendicular blade sign
	# stays legible to people walking under the continuous arcade.
	var sign_z:=3.802 if i<2 else 4.446
	for s:float in [-1.,1.]:
		var suspension:=Vector3(x+s*1.46,3.981,sign_z)
		d.cyl_between("rail",suspension-Vector3.UP*.373,suspension+Vector3.UP*.167,.019,8)
		d.cyl_between("rail",suspension,suspension-Vector3.BACK*.357,.019,8)
	d.box("antique",Vector3(3.829,.764,.178),Vector3(x,3.367,sign_z))
	d.box(style,Vector3(3.787,.722,.19),Vector3(x,3.367,sign_z))
	_label("  ".join(SIGN[i].split("")),Vector3(x,3.454,sign_z+.109),.364,"ffe6b9",.0,"serif_bold",.0,true)
	_label(SUB[i],Vector3(x,3.191,sign_z+.112),.109,"ffeacc",.0,"sans_medium",.0,true)
	var blade:=Vector3(x+3.813,2.302,FRONT+.717)
	d.box("rail",Vector3(.063,.057,1.36),blade+Vector3(0.,.481,-.099))
	d.cyl_between("rail",blade-Vector3.BACK*.612,blade+Vector3.UP*.507,.016,8)
	d.cyl_between("antique",blade-Vector3.RIGHT*.069,blade+Vector3.RIGHT*.069,.408,29)
	d.cyl_between(style,blade-Vector3.RIGHT*.081,blade+Vector3.RIGHT*.081,.38,29)
	for s:float in [-1.,1.]:
		var face:=blade+Vector3.RIGHT*s*.091
		_label(SIGN[i].left(2),face-Vector3.UP*.156,.155,"fff3d7",PI*.5*s,"serif_bold",.0,true)
		d.push_tr(face+Vector3.UP*.122,PI*.5*s)
		_emblem(i)
		d.pop()
	_light(Vector3(x,2.667,-1.591),6.21,2.538)
	_light(Vector3(x,2.671,-7.607),5.971,1.926)
	_light(Vector3(x,2.735,1.673),4.441,1.692)
	# A night-only pool reaches the public footpath beyond each soffit.
	var soffit:=Vector3(x,3.967,sign_z-.559)
	d.cyl("rail",.159,.172,.117,soffit,15)
	glow.cyl("lamp",.137,.138,.014,soffit-Vector3.UP*.013,15)
	_light(soffit+Vector3(.0,-.51,1.27),6.377,2.648,false,i<4)
	_counter(i,x)
	_backbar(i,x)
	_interior(i,x)

# Individual bent-brass shop marks face both directions along the street.
func _line(points:Array)->void:
	for k in range(2,points.size(),2):
		d.cyl_between("coin",Vector3(points[k-2],points[k-1],.0),Vector3(points[k],points[k+1],.0),.009,6)

func _rim(x:float,y:float,r:float)->void:
	d.torus("coin",r,.009,Vector3(x,y,.0),Basis(Vector3.RIGHT,PI*.5),17,5)

func _emblem(i:int)->void:
	match i:
		BOOK:
			_line([-.167,.086,-.082,.093,.0,.064,.082,.093,.167,.086,.167,-.066,.087,-.063,.0,-.091,-.087,-.063,-.167,-.066,-.167,.086])
			_line([.0,.064,.0,-.091])
		OVEN:
			_line([-.077,-.128,.091,.109])
			for j in 3:
				var x:=.041*j-.046
				var y:=.058*j-.079
				_line([x-.087,y+.053,x-.033,y+.044,x,y,x+.061,y-.014,x+.097,y+.014])
		CLAY:
			_line([-.064,.127,.064,.127,.051,.069,.112,.0,.117,-.058,.074,-.115,-.074,-.115,-.117,-.058,-.112,.0,-.051,.069,-.064,.127])
			_line([-.11,-.031,.109,-.031])
		TEA:
			_line([-.136,.038,.109,.038,.097,-.042,.049,-.089,-.071,-.089,-.122,-.042,-.136,.038])
			_line([.109,.027,.159,.027,.154,-.008,.101,-.027])
			_line([-.153,-.106,.133,-.106])
			_line([-.059,.066,-.068,.099,-.048,.143])
			_line([.016,.066,.004,.099,.023,.143])
		FRUIT:
			_line([.0,.07,-.06,.091,-.101,.079,-.127,.046,-.119,-.016,-.084,-.097,-.044,-.124,.0,-.111,.044,-.124,.084,-.097,.119,-.016,.127,.046,.101,.079,.06,.091,.0,.07])
			_line([.0,.07,.027,.129,.096,.144])
		FLORIST:
			for j in 5:
				var a:=TAU*j/5.
				_rim(.081*sin(a),.081*cos(a),.05)
			_rim(.0,.0,.036)
		PHOTO:
			_line([-.157,-.093,.157,-.093,.157,.066,.084,.066,.051,.106,-.053,.106,-.082,.066,-.157,.066,-.157,-.093])
			_rim(.0,-.008,.057)
			_line([-.122,.033,-.083,.033])
		CYCLE:
			_rim(-.119,-.042,.071)
			_rim(.119,-.042,.071)
			_line([-.119,-.042,.0,-.042,.078,.067,-.056,.067,-.119,-.042])
			_line([.0,-.042,-.062,.101,-.097,.101])
			_line([.119,-.042,.062,.111,.121,.111])

func _counter(i:int,x:float)->void:
	var z:=-3.917
	var wood:="walnut" if i in [OVEN,FRUIT,TEA,CLAY] else "cypress"
	var finish:="travertine" if i%2 else "charwood"
	var length:=3.771
	var p:=Vector3(x,L,z)
	windows.box(wood,Vector3(length,.871,.792),p+Vector3.UP*.461)
	windows.box(finish,Vector3(length+.098,.093,.902),p+Vector3.UP*.937)
	windows.box("rail",Vector3(length-.098,.087,.71),p+Vector3.UP*.048)
	for j in 31:
		goods.box(wood,Vector3(.075,.784,.038),p+Vector3((j-15)*.119,.469,.409))
	glow.box("lamp",Vector3(length-.267,.017,.014),p+Vector3(.0,.868,.437))
	_body(p+Vector3.UP*.49,Vector3(length,.976,.861))
	_ao(p,2.451,.826)
	# Tilted payment terminal with a brass base. No real payment codes.
	var machine:=p+Vector3(-1.276,.981,.038)
	_ao(machine,.218,.161)
	d.box("rail",Vector3(.291,.023,.216),machine+Vector3.UP*.013)
	d.box("rail",Vector3(.081,.186,.081),machine+Vector3.UP*.092)
	d.box("deep",Vector3(.381,.248,.042),machine+Vector3.UP*.233,.0,-.181)
	var screen:=machine+Vector3(.0,.236,.028)
	d.box("pewter",Vector3(.339,.206,.014),screen,.0,-.181)
	d.push(Transform3D(Basis(Vector3.RIGHT,-.181),screen))
	d.box("sage",Vector3(.304,.012,.002),Vector3(.0,-.074,.009))
	d.box("sage",Vector3(.073,.011,.002),Vector3(-.111,.069,.009))
	d.box("antique",Vector3(.025,.011,.002),Vector3(.129,.069,.009))
	d.pop()
	var line:="¥ 5.00" if i==OVEN else ("¥ 3.00" if i==TEA else "杏  溪  里")
	var price:=_label(line,screen+Vector3(.0,.002,.011),.046,"d3f4e9",.0,"sans_medium",-.181,true)
	if i in [OVEN,TEA]:
		price.set_meta("amount",line)
		_terminals[i]=price
	var card:=p+Vector3(.992,1.166,.157)
	_ao(card+Vector3(.0,-.181,-.045),.344,.142)
	d.box("antique",Vector3(.651,.331,.033),card,.0,-.154)
	d.box(COAT[i],Vector3(.62,.305,.035),card+Vector3.BACK*.006,.0,-.154)
	d.box("antique",Vector3(.469,.029,.18),card+Vector3(.0,-.176,-.051))
	var name_:String=["本周新书","热饼  5 元","拉坯体验","山茶  3 元","当季山果","花枝搭配","山野底片","骑行手记"][i]
	_label(name_,card+Vector3(0.,.002,.034),.091,"ffebc9",.0,"sans_bold",-.154,true)
	for side:float in [-1.,1.]:
		var at:=p+Vector3(side*.969,2.641,.0)
		d.cyl("rail",.009,.009,1.266,at,9)
		d.cyl("antique",.048,.068,.108,at-Vector3.UP*.076,11)
		d.cyl(COAT[i],.083,.262,.173,at-Vector3.UP*.231,18)
		glow.cyl("lamp",.23,.232,.016,at-Vector3.UP*.238,18)
		d.torus("antique",.263,.01,at-Vector3.UP*.227,Basis.IDENTITY,21,5)

func _backbar(i:int,x:float)->void:
	var wall:=Vector3(x,L,-10.382)
	var tint:String=COAT[i]
	g.box(tint,Vector3(9.851,3.822,.078),wall+Vector3(0.,1.909,-.329))
	_label(SIGN[i],wall+Vector3(.0,2.755,-.252),.438,"ffdfad",.0,"serif_bold",.0,true)
	_label(SUB[i],wall+Vector3(.0,2.409,-.251),.115,"f4dfbd",.0,"sans_medium",.0,true)
	for side:float in [-1.,1.]:
		var p:=wall+Vector3.RIGHT*side*3.511
		g.box("cypress",Vector3(2.194,.842,.653),p+Vector3.UP*.428)
		g.box("warmstone",Vector3(2.278,.082,.724),p+Vector3.UP*.886)
		for s:float in [-1.,1.]:
			d.box("walnut",Vector3(.078,2.991,.464),p+Vector3(1.078*s,1.497,-.028))
		for k in 3:
			var shelf:=p+Vector3(.0,.936+.679*k,-.031)
			windows.box("walnut",Vector3(2.142,.063,.479),shelf)
			glow.box("lamp",Vector3(1.999,.013,.017),shelf+Vector3(0.,-.036,.202))
			_shelf(i,shelf+Vector3.UP*.032,k)
		_body(p+Vector3.UP*1.331,Vector3(2.211,2.663,.662))
		_ao(p,1.48,.643)
	var frame:=wall+Vector3(.0,1.496,-.271)
	_picture(frame,2.971,1.527,"print"+str(0 if i==FLORIST else i),.0)

func _picture(p:Vector3,w:float,ht:float,key:String,yaw:float)->void:
	var right:=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var front:=Vector3.BACK.rotated(Vector3.UP,yaw)
	windows.box("charwood",Vector3(w+.138,ht+.138,.061),p,yaw)
	windows.box("bone",Vector3(w+.086,ht+.086,.023),p+front*.039,yaw)
	# The frames borrow landscape photographs, including for portrait book covers.
	var ratio:=w/ht*9./16.
	var uv:=Vector2(minf(1.,ratio),minf(1.,1./ratio))
	windows.card(key,p+front*.055,right,Vector3.UP,w*.5,ht*.5,Rect2((Vector2.ONE-uv)*.5,uv))

func _books(p:Vector3,count:int,seed:int)->void:
	var series:=["deep","sand","clayred","indigo","lichen","bone","cotton","sage","slab","tan"]
	var step:=1.854/count
	for i in count:
		var height:=.209+.073*(1.+sin(i*1.427+seed*.249))
		var x:=(i+.5)*step-.927
		var at:=p+Vector3(x,height*.5,rng.randf_range(-.034,.033))
		var tint:String=series[(i*7+seed*(i%3+1))%series.size()]
		goods.box(tint,Vector3(step-.006,height,.206),at)
		goods.box("paper",Vector3(step-.013,.003,.189),at+Vector3(.0,height*.5,-.007))
		goods.box("antique",Vector3(step*.714,.009,.004),at+Vector3(0.,height*.334,.104))
		if i%3!=0:
			goods.box("ivory",Vector3(step*.594,.029,.004),at+Vector3(0.,-.054,.104))

func _loaf(p:Vector3,yaw:float)->void:
	var seed:=p.x*21.55+p.z*15.87+p.y*8.123
	var w:=.128+.017*sin(seed)
	var tall:=.079+.009*cos(seed*1.53)
	var deep:=.077+.008*cos(seed)
	var angle:=yaw+.097*sin(seed*2.11)
	var at:=p+Vector3(.009*cos(seed),.0,.008*sin(seed*1.368))
	# Separate bedding so patio service does not move the shop AABB.
	var shape:=Basis(Vector3.UP,angle)*Basis.from_scale(Vector3(w,tall,deep))
	var pose:=Transform3D(shape,at+Vector3.UP*tall*.51)
	if p.z>3.:outdoors.append(pose)
	else:loaves.append(pose)
	_ao(at,w*1.317,deep*1.41,angle)

func _finish_bread()->void:
	var crust:=ShaderMaterial.new()
	crust.shader=preload("res://scripts/city_market_crust.gdshader")
	crust.set_shader_parameter("noise_map",load("res://assets/surface/life_rough_wood_Rough.jpg"))
	var loaf:=SphereMesh.new()
	loaf.radius=1.
	loaf.height=2.
	loaf.radial_segments=15
	loaf.rings=8
	loaf.material=crust
	_many(loaf,loaves,"BreadShelves",.0,40.,false)
	_many(loaf,outdoors,"BreadPatio",.0,54.,false)
	loaves.clear()
	outdoors.clear()

func _jug(b:Geo,p:Vector3,size:float,k:int)->void:
	var hue:String=["ivory","pewter","fired","wax","sage","glaze"][k%6]
	var coat:String="alloy" if k%2==0 else "antique"
	b.push(Transform3D(Basis.from_scale(Vector3.ONE*size),p))
	if k%3==0:
		lake._turn(b,hue,Vector3.ZERO,[[.186,.0],[.196,.076],[.337,.266],[.342,.458],[.311,.611],[.132,.837],[.124,.969],[.144,.997],[.096,.992],[.092,.862]],16)
		b.torus(coat,.128,.011,Vector3.UP*.944,Basis.IDENTITY,16,4)
	elif k%3==1:
		lake._turn(b,hue,Vector3.ZERO,[[.251,.0],[.274,.049],[.399,.083],[.467,.352],[.478,.617],[.423,.764],[.202,.893],[.223,.976],[.191,.989],[.16,.867]],16)
		b.torus(coat,.473,.014,Vector3.UP*.484,Basis.IDENTITY,16,4)
	else:
		lake._turn(b,hue,Vector3.ZERO,[[.237,.0],[.242,.089],[.332,.121],[.639,.392],[.734,.713],[.756,.971],[.699,.94],[.574,.521],[.286,.181],[.0,.173]],16)
		b.torus(coat,.727,.019,Vector3.UP*.882,Basis.IDENTITY,16,4)
	b.pop()

func _bunch(b:Geo,p:Vector3,s:float,k:int)->void:
	var tone:String=["bloom","blush","glint","sand"][k%4]
	for i in 9:
		var a:=TAU*i/9.+.377*k
		var axis:=Vector3(cos(a),.0,sin(a))
		var side:=Vector3(-axis.z,.0,axis.x)
		var hgt:=.396+.167*sin(i*1.733+k)
		var end:=p+(axis*.176+Vector3.UP*hgt)*s
		b.cyl_between("leafy",p,end,.0036*s,5)
		for j in 2:
			var start:=p.lerp(end,.264+.232*j)
			var tip:=start+axis*.19*s+Vector3.UP*.094*s+side*.027*sin(i*1.265)*s
			var mid:=start.lerp(tip,.554)+Vector3.UP*.016*s
			b.quad("fern" if j else "leafy",start,mid+side*.061*s,tip,mid-side*.047*s)
		b.blob(tone,end,Vector3(.041,.037,.038)*s,7,4)
		for j in 4:
			var t:=a+j*PI*.5
			b.blob(tone,end+Vector3(sin(t)*.028,.018,cos(t)*.028)*s,Vector3(.027,.023,.028)*s,6,3)
		b.blob("tan",end+Vector3.UP*.036*s,Vector3(.015,.011,.013)*s,7,3)

func _tin(p:Vector3,idx:int)->void:
	var tint:String=["lichen","tan","indigo","deep","oxblood","sage"][idx%6]
	var height:=.196+.026*(idx%3)
	goods.push_tr(p,.153*sin(p.x*27.193+idx))
	goods.cyl(tint,.084,.084,height,Vector3.ZERO,15)
	goods.cyl("antique",.087,.087,.023,Vector3.UP*(height-.011),15)
	goods.cyl("brass",.086,.086,.009,Vector3.ZERO,15)
	var sticker:=Vector3(.0,height*.512,.084)
	goods.box("paper",Vector3(.071,.132,.004),sticker)
	goods.box("antique",Vector3(.059,.004,.003),sticker+Vector3(0.,.051,.003))
	goods.box("lichen",Vector3(.015,.039,.002),sticker+Vector3(.009,.014,.004),.0,.0,-.629)
	goods.box("leafy",Vector3(.011,.025,.002),sticker+Vector3(-.012,.007,.004),.0,.0,.731)
	goods.box("oxblood",Vector3(.017,.018,.002),sticker+Vector3(.0,-.033,.004))
	goods.pop()

func _parcel(p:Vector3,tea:bool,angle:float)->void:
	# Folded kraft sleeves with a rolled closure and paper band.
	var tall:=.269+.047*sin(p.x*7.181)
	var stock:="tan" if tea else "sand"
	var tag:="lichen" if tea else "clayred"
	goods.push_tr(p,angle)
	goods.box(stock,Vector3(.217,tall,.117),Vector3.UP*tall*.5)
	for s:float in [-1.,1.]:
		var a:=Vector3(-.108,tall,s*.058)
		var b:=Vector3(.108,tall,s*.058)
		var c:=Vector3(.099,tall+.057,.0)
		var e:=Vector3(-.099,tall+.057,.0)
		goods.quad("sand",e,c,b,a)
		goods.quad("sand",a,b,c,e)
		var side:=.107*s
		goods.tri("tan",Vector3(side,tall,.058),Vector3(side,tall,-.058),Vector3(.099*s,tall+.057,.0))
		goods.tri("tan",Vector3(side,tall,-.058),Vector3(side,tall,.058),Vector3(.099*s,tall+.057,.0))
	goods.box("tan",Vector3(.205,.032,.017),Vector3(.0,tall+.054,.003))
	goods.box("paper",Vector3(.219,.119,.119),Vector3.UP*tall*.573)
	goods.cyl_between(tag,Vector3(.0,tall*.573,.059),Vector3(.0,tall*.573,.062),.049,16)
	goods.box("bone",Vector3(.017,.049,.002),Vector3(.0,tall*.573,.064),.0,.0,-.483)
	goods.box(tag,Vector3(.041,.034,.021),Vector3(.0,tall+.054,.003))
	goods.pop()
	_ao(p,.169,.094,angle)

func _tea_tools(p:Vector3)->void:
	lake._turn(goods,"jade",p,[[.044,.0],[.049,.011],[.058,.149],[.062,.16],[.061,.165],[.052,.165],[.049,.137],[.043,.023],[.001,.021]],20)
	goods.torus("antique",.059,.0027,p+Vector3.UP*.158,Basis.IDENTITY,21,5)
	for j in 5:
		var a:=TAU*j/5.
		var dir:=Vector3(cos(a),.0,sin(a))
		var base:=p+Vector3.UP*.027+dir*.016
		var tip:=p+Vector3.UP*(.271+.024*sin(j*4.231))+dir*.068
		goods.cyl_between("tan",base,tip,.005,8)
		if j%2==0:
			goods.blob("sand",tip,Vector3(.016,.031,.006),9,5)
			goods.cyl_between("antique",base.lerp(tip,.757),base.lerp(tip,.791),.006,7)
	_ao(p,.084,.089)

func _bread_tools(p:Vector3)->void:
	_parcel(p+Vector3(-.767,.0,-.206),false,.144)
	_parcel(p+Vector3(-.515,.0,-.223),false,-.176)
	var cloth:=p+Vector3(-.647,.0,.098)
	_ao(cloth,.316,.198,-.273)
	goods.push_tr(cloth,-.273)
	goods.box("linen",Vector3(.389,.009,.245),Vector3.UP*.006)
	goods.box("linen",Vector3(.369,.009,.223),Vector3.UP*.014,.018)
	goods.box("paper",Vector3(.016,.002,.221),Vector3(-.148,.019,.0))
	for side:float in [-1.,1.]:
		var jaw:=Vector3(-.126,.029,.037*side)
		goods.cyl_between("alloy",Vector3(.134,.028,.003*side),jaw,.006,8)
		goods.box("tan",Vector3(.102,.014,.018),Vector3(.046,.028,.014*side),.141*side)
		goods.blob("alloy",jaw,Vector3(.046,.009,.016),11,5)
		for j in 4:
			goods.box("steel",Vector3(.003,.003,.023),jaw+Vector3(-.022+j*.012,.008,.0))
	goods.pop()

func _shelf(i:int,p:Vector3,k:int)->void:
	match i:
		BOOK:
			_books(p,19+(k%3)*4,k+ceili(absf(p.x)))
		CLAY:
			for j in 4:_jug(goods,p+Vector3((j-1.5)*.51,.0,.014),.258+.151*absf(sin(j*1.762+.832*k)),k*2+j)
		TEA:
			for j in 8:
				var at:=p+Vector3((j-3.5)*.236,.0,.026*sin(j*2.172))
				var wrapped:=(p.x<23.6 and k==1 and j<3) or (p.x>23.6 and k==2 and j>4)
				if wrapped:_parcel(at,true,.138*sin(j))
				else:_tin(at,k+floori(j/3.))
		OVEN:
			for j in 5:
				var at:=p+Vector3((j-2)*.382,.0,.031*sin(j*3.718+k))
				if (j+k*2+(1 if p.x>8.4 else 0))%4==0:
					_parcel(at,false,.161*cos(j))
				else:_loaf(at,.187*sin(j*2.337+k))
		PHOTO:
			var id:int=posmod(k+roundi(p.x),ART.size())
			_picture(p+Vector3(-.478,.257,.063),.756,.402,"print"+str(id),.0)
			_picture(p+Vector3(.478,.257,.071),.756,.402,"print"+str((id+3)%ART.size()),.0)
		FLORIST:
			for j in 4:
				var pos:=p+Vector3((j-1.5)*.5,.0,.0)
				_jug(goods,pos,.213,j*2+1)
				_bunch(goods,pos+Vector3.UP*.181,.567,k+j)
		FRUIT:
			for j in 6:
				var point:=p+Vector3((j-2.5)*.311,.0,.0)
				goods.box("cypress",Vector3(.261,.277,.293),point+Vector3.UP*.14)
				goods.box("paper",Vector3(.097,.089,.005),point+Vector3(.0,.149,.147))
				goods.blob("yam" if k==1 else "leafy",point+Vector3(.0,.15,.151),Vector3(.028,.029,.005),7,4)
		CYCLE:
			for j in 5:
				var point:=p+Vector3((j-2)*.39,.0,.0)
				goods.cyl("alloy" if j%2 else "deep",.068,.078,.273,point,11)
				goods.cyl("rail",.053,.067,.056,point+Vector3.UP*.271,10)
				goods.cyl("antique",.054,.054,.013,point+Vector3.UP*.322,11)

func _display(i:int,side:float,x:float)->void:
	var p:=Vector3(x,L,.237)
	var ht:=.528 if i!=CYCLE else .191
	var tint:String="cypress" if i%2==0 else "warmstone"
	windows.box(tint,Vector3(3.247,ht,1.047),p+Vector3.UP*ht*.5)
	windows.box("charwood",Vector3(3.307,.046,1.071),p+Vector3.UP*(ht+.023))
	glow.box("lamp",Vector3(3.277,.023,.021),p+Vector3(.0,ht-.012,.53))
	_body(p+Vector3.UP*(ht*.5+.179),Vector3(3.239,ht+.378,1.127))
	_ao(p,2.374,.911)
	p.y+=ht+.046
	match i:
		BOOK:
			for j in 4:
				var at:=p+Vector3((j-1.5)*.672,.0,-.117)
				var count:=2+(j%3)
				for k in count:
					var angle:=.133*sin(3.71*k+j)
					var mid:=at+Vector3(.0,.031+.062*k,.167)
					goods.box("paper",Vector3(.386,.055,.513),mid,angle)
					goods.box("deep" if k%2 else "clayred",Vector3(.406,.007,.53),mid+Vector3.UP*.027,angle)
				var sample:=at+Vector3(.0,.276+count*.062,.141)
				_picture(sample,.373,.421,"print"+str(j if side<0. else j+4),.0)
				goods.box("antique",Vector3(.151,.209,.017),at+Vector3(.0,.112+count*.062,.056),.0,.412)
				goods.box("deep",Vector3(.341,.091,.003),sample+Vector3(.0,-.142,.057))
				_label(CAPTION[j if side<0. else j+4],sample+Vector3(.0,-.142,.061),.061,"fff5dd",.0,"serif_bold",.0,true)
			_model("furniture/book_encyclopedia_set_01",p+Vector3(-1.184,.0,-.332),.225,-.184,-1,17.)
		OVEN:
			windows.box("alloy",Vector3(3.029,.052,.872),p+Vector3.UP*1.031)
			glass.card("clear",p+Vector3(.0,.493,.414),Vector3.RIGHT,Vector3.UP,1.508,.493)
			for t:float in [-1.,1.]:
				glass.card("clear",p+Vector3(t*1.493,.5,.0),Vector3.FORWARD,Vector3.UP,.418,.4985)
				goods.cyl("alloy",.018,.018,1.007,p+Vector3(t*1.493,.0,.412),8)
			for k in 3:
				var shelf:=p+Vector3(.0,.034+.331*k,.0)
				windows.box("walnut",Vector3(2.969,.057,.771),shelf)
				glow.box("lamp",Vector3(2.908,.011,.02),shelf+Vector3(.0,-.027,.329))
				for j in 7:
					for row in 2:_loaf(shelf+Vector3((j-3)*.394,.03,(row-.5)*.347),rng.randf_range(-.211,.239))
		CLAY:
			for j in 5:
				var q:=p+Vector3((j-2)*.61,.0,.0)
				var lift:=.119+.183*(j%2)
				windows.cyl("travertine",.276,.276,lift,q,19)
				_jug(windows,q+Vector3.UP*lift,.357+.129*(j%2),j+(1 if side<0. else 0))
		TEA:
			for j in 3:
				var pos:=p+Vector3((j-1)*.891,.0,.0)
				windows.box("walnut",Vector3(.819,.107,.539),pos+Vector3.UP*.054)
				for k in 3:_tin(pos+Vector3((k-1)*.204,.109,.104),j*2+k)
				_jug(windows,pos+Vector3(.0,.108,-.128),.427,j*3)
		FRUIT:
			for j in 3:
				_crate(p+Vector3((j-1)*.929,.0,.0),(j+int(side)+2)%3)
		FLORIST:
			for j in 5:
				var pt:=p+Vector3((j-2)*.58,.0,.128*sin(j*2.33))
				var hgt:=.347+.229*absf(cos(j*1.073))
				_jug(windows,pt,hgt,3*(j%2))
				_bunch(windows,pt+Vector3.UP*hgt*.903,1.147,j)
		PHOTO:
			_picture(p+Vector3(-.649,.681,.0),1.443,1.206,"print2" if side>0. else "print6",.0)
			var pedestal:=p+Vector3(.779,.0,.0)
			windows.cyl("warmstone",.429,.429,.514,pedestal,24)
			_model("furniture/Camera_01",pedestal+Vector3.UP*.514,.273,.278*side,-1,48.)
		CYCLE:
			_bike(p,"clayred" if side<0. else "lichen",.153*side)

func _crate(p:Vector3,kind:int)->void:
	windows.box("cypress",Vector3(.86,.051,.681),p+Vector3.UP*.027)
	for s:float in [-1.,1.]:
		for j in 3:
			goods.box("oak",Vector3(.862,.061,.027),p+Vector3(.0,.054+j*.079,.33*s))
			goods.box("oak",Vector3(.034,.061,.681),p+Vector3(.41*s,.054+j*.079,.0))
		for t:float in [-1.,1.]:windows.box("walnut",Vector3(.041,.266,.047),p+Vector3(.402*s,.136,.311*t))
	for row in 4:
		for k in 5:
			var tint:String=["yam","clayred","cream"][kind]
			var point:=p+Vector3((k-2)*.148,.159+.054*sin(row*.966)+(k%2)*.024,(row-1.5)*.149)
			goods.blob(tint,point,Vector3(.079,.088,.08),9,5)
			goods.cyl_between("leafy",point+Vector3.UP*.079,point+Vector3(.008,.107,.0),.004,6)
			if (row+k)%2==1:goods.blob("leafy",point+Vector3(.031,.089,.0),Vector3(.027,.006,.014),7,4)

func _bike(p:Vector3,style:String,yaw:=.0)->void:
	windows.push_tr(p,yaw)
	goods.push_tr(p,yaw)
	Arch.bicycle(windows,.0,.0,.0,style)
	for s:float in [-1.,1.]:
		var hub:=Vector3(s*.54,.35,.0)
		goods.torus("alloy",.305,.009,hub,Basis(Vector3.RIGHT,PI*.5),27,5)
		goods.cyl_between("alloy",hub-Vector3.BACK*.053,hub+Vector3.BACK*.053,.042,12)
		for j in 22:
			var a:=TAU*j/22.
			goods.cyl_between("alloy",hub+Vector3.BACK*(.037 if j%2 else -.036),hub+Vector3(.301*cos(a),.301*sin(a),.0),.0019,4)
		goods.cyl_between("rail",Vector3(-.524,.35+s*.033,.061),Vector3(-.023,.377+s*.086,.061),.006,6)
	goods.torus("rail",.073,.012,Vector3(-.02,.371,.06),Basis(Vector3.RIGHT,PI*.5),16,5)
	goods.cyl_between("rail",Vector3(-.147,.389,.0),Vector3(-.213,.0,.22),.013,6)
	goods.pop()
	windows.pop()

func _interior(i:int,x:float)->void:
	# Clear floor between the counter and back display for customers and staff.
	var top:=Vector3(x,L+.984,-3.917)
	var spot:=Vector3(x,L,-7.847)
	var height:=.811
	var finish:="cypress" if i%2 else "walnut"
	windows.box(finish,Vector3(3.267,.087,1.218),spot+Vector3.UP*(height-.043))
	windows.box("rail",Vector3(2.99,.089,.998),spot+Vector3.UP*(height-.131))
	_body(spot+Vector3.UP*height*.5,Vector3(3.224,height,1.167))
	for s:float in [-1.,1.]:
		for t:float in [-1.,1.]:
			windows.box(finish,Vector3(.091,height-.048,.096),spot+Vector3(s*1.457,height*.5,t*.473))
		var along:=Vector3(x+s*4.768,L,-5.173)
		var side:=.5*PI*-s
		# A painted timber wall return carries the frame, except at the passages.
		if i<2 and x*s<0.:
			continue
		_picture(along+Vector3.UP*2.079,2.602,1.533,"print"+str((i+1)%ART.size()),side)
		windows.box("charwood",Vector3(.344,2.327,2.903),along+Vector3(s*.188,1.849,.0))
		var bench:=along+Vector3(-.58*s,.0,.0)
		windows.box("warmstone",Vector3(.738,.387,2.693),bench+Vector3.UP*.214)
		d.box("cypress",Vector3(.752,.056,2.747),bench+Vector3.UP*.434)
		_body(bench+Vector3.UP*.241,Vector3(.728,.458,2.68))
		_ao(bench,1.021,2.139)
		_model("furniture/potted_plant_04" if i%2 else "furniture/potted_plant_02",along+Vector3(-.477*s,.0,-2.677),1.417,s*.567,-1,33. if i%2 else 19.)
		_body(along+Vector3(-.477*s,.438,-2.677),Vector3(.564,.932,.56))
	_ao(spot,2.182,1.179)
	spot.y+=height
	match i:
		BOOK:
			_model("furniture/binder_notebook",top+Vector3(.037,.0,.108),.027,.186,0)
			_model("furniture/desk_lamp_arm_01",spot+Vector3(1.287,.0,-.198),.527,-.429)
			_books(spot+Vector3(.0,.0,-.31),27,3)
			_model("furniture/book_encyclopedia_set_01",spot+Vector3(-1.193,.0,.266),.231,.187,-1,16.)
			for j in 5:
				var cover:=spot+Vector3(-.629+j*.394,.038,.193)
				var yaw:=.117*sin(j)
				goods.box("paper",Vector3(.266,.058,.387),cover,yaw)
				goods.box("indigo" if j%2 else "lichen",Vector3(.27,.006,.406),cover+Vector3.UP*.032,yaw)
				goods.card("print"+str(j),cover+Vector3.UP*.036,Vector3.RIGHT.rotated(Vector3.UP,yaw),Vector3.FORWARD.rotated(Vector3.UP,yaw),.112,.132,Rect2(.261,.0,.478,1.))
		OVEN:
			_bread_tools(top)
			_ao(top,.351,.262,.123)
			_model("wok_props/wooden_cutting_board",top+Vector3(.0,.0,.034),.046,.123)
			var bread:=ShaderMaterial.new()
			bread.shader=preload("res://shaders/wok_bread.gdshader")
			bread.set_shader_parameter("part",1)
			bread.set_shader_parameter("baked",.978)
			var dough:=Geo.new({"bake":bread})
			dough.cyl("bake",.168,.167,.021,Vector3.DOWN*.009,32)
			dough.torus("bake",.165,.0067,Vector3.ZERO,Basis.IDENTITY,26,5)
			var mesh:=dough.to_mesh()
			for j in 4:
				var loaf:=MeshInstance3D.new()
				loaf.mesh=mesh
				loaf.position=top+Vector3(-.036+.004*cos(j),.055+j*.019,.032)
				loaf.rotation.y=.746*j
				loaf.visibility_range_end=31.
				add_child(loaf)
				_cakes.append(loaf)
			_cake_steam=_vapour(top+Vector3(.0,.127,.0))
			for j in 4:
				var tray:=spot+Vector3((j-1.5)*.761,.0,.0)
				windows.box("warmstone",Vector3(.656,.041,.949),tray+Vector3.UP*.021)
				for k in 4:
					for r in 2:_loaf(tray+Vector3(.142*(r*2-1),.042,.224*(k-1.5)),PI*.282)
		CLAY:
			_potter(top)
			for j in 5:_jug(windows,spot+Vector3((j-2)*.616,.0,.081*sin(j*3.)),.469+.147*cos(j*1.771),j+1)
			_model("furniture/antique_ceramic_vase_01",Vector3(x+4.474,L,-8.774),.914,.733)
		TEA:
			_tea_tools(top+Vector3(-.691,.0,.066))
			_tin(top+Vector3(-.507,.0,-.141),3)
			_service(top+Vector3(.119,.0,.0))
			_model("wok_props/pot_enamel_01",spot+Vector3(-1.121,.0,.12),.229,.322)
			for j in 5:
				var base:=spot+Vector3((j-1.274)*.391,.0,.171)
				_tin(base,j+2)
				_jug(windows,base-Vector3.BACK*.489,.341,j+3)
		FRUIT:
			for j in 3:_crate(spot+Vector3((j-1)*.994,.0,.0),j)
			_model("wok_props/wicker_basket_01",top,.151,-.112)
			for j in 5:
				var a:=TAU*j/5.
				_model("wok_props/food_apple_01",top+Vector3(.114*sin(a),.04,.077*cos(a)),.104,a,-1,29.)
			_model("wok_props/food_pears_asian_01",top+Vector3(.0,.121,.0),.132,.017,0,29.)
		FLORIST:
			for j in 4:
				var v:=spot+Vector3((j-1.5)*.724,.0,.0)
				_jug(windows,v,.42,j%2)
				_bunch(windows,v+Vector3.UP*.361,1.061,j)
			_jug(windows,top,.335,3)
			bouquet.position=top+Vector3.UP*.307
			add_child(bouquet)
			for k in 3:
				var stem:=Geo.new(m)
				_bunch(stem,Vector3.ZERO,.937+.083*k,k)
				_mesh(stem,"Arrangement"+str(k),46.,true,bouquet)
				bouquet.get_child(k).visible=k==0
			_model("garden_gloves_01",top+Vector3(.561,.0,.0),.083,.173)
		PHOTO:
			_model("furniture/Camera_01",top+Vector3(.497,.0,.081),.132,.141,-1,15.)
			_picture(top+Vector3(-.101,.321,.071),.881,.506,"proof",.0)
			_model("furniture/filmstrip_projector_8mm",spot+Vector3(-.72,.0,.0),.583,-.467,-1,21.)
			_picture(spot+Vector3(.693,.52,.091),1.429,.897,"print4",.0)
			for j in 3:goods.cyl("rail",.127,.132,.037,spot+Vector3(.0,.039*j,-.285),17)
		CYCLE:
			_model("furniture/binder_notebook",top,.028,-.132,0)
			_bike(spot,"indigo",-.23)
			_model("wooden_hammer_01",spot+Vector3(-1.167,.0,.0),.115,.734)
			_model("garden_gloves_01",spot+Vector3(1.197,.0,.0),.071,-.39)

func _service(p:Vector3)->void:
	goods.box("walnut",Vector3(.73,.036,.511),p+Vector3.UP*.018)
	for j in 13:
		goods.box("cypress",Vector3(.68,.016,.027),p+Vector3(.0,.043,(j-6)*.036))
	for side:float in [-1.,1.]:
		goods.box("antique",Vector3(.013,.021,.469),p+Vector3(.344*side,.041,.0))
		goods.box("walnut",Vector3(.709,.032,.022),p+Vector3(.0,.039,.244*side))
	_ao(p, .452,.315)
	var sample:=p+Vector3(-.241,.053,.124)
	lake._saucer(goods,sample)
	lake._cup(goods,sample+Vector3.UP*.012)
	goods.cyl("tea",.052,.049,.007,sample+Vector3.UP*.065,22)
	_vapour(sample+Vector3.UP*.078)
	_bowl=p+Vector3(.191,.065,-.013)
	lake._saucer(goods,_bowl-Vector3.UP*.012)
	lake._cup(goods,_bowl)
	var drink:=Geo.new(m)
	drink.cyl("tea",.049,.049,.004,Vector3.DOWN*.002,23)
	drink.torus("tea",.049,.0017,Vector3.ZERO,Basis.IDENTITY,22,5)
	_fill.position=_bowl+Vector3.UP*.062
	add_child(_fill)
	_mesh(drink,"Infusion",13.,false,_fill)
	_mist=_vapour(_bowl+Vector3.UP*.065)

	# An axle carries the teapot in a fixed double brass stand.
	# All coordinates are relative to the tray so a camera cut cannot pull
	# the kettle, the stream, or any furniture away from the counter.
	var pin:=p+Vector3(-.051,.298,-.013)
	goods.box("rail",Vector3(.202,.017,.324),pin-Vector3.UP*.237)
	goods.box("antique",Vector3(.189,.004,.318),pin-Vector3.UP*.227)
	for s:float in [-1.,1.]:
		var eye:=pin+Vector3.BACK*.134*s
		for wing:float in [-1.,1.]:
			var start:=eye+Vector3(.081*wing,-.225,.0)
			var bend:=eye+Vector3(.032*wing,-.164,.0)
			goods.cyl_between("brass",start,bend,.0068,8)
			goods.cyl_between("rail",bend,eye,.0068,8)
			goods.sphere("brass",.01,bend,1.,9,5)
		goods.torus("brass",.021,.004,eye,Basis(Vector3.RIGHT,PI*.5),21,6)
		goods.cyl_between("wire",eye-Vector3.BACK*.011,eye+Vector3.BACK*.011,.017,12)
	_tea_arm.position=pin
	_tea_arm.name="TiltBrewer"
	add_child(_tea_arm)
	var pot:=Geo.new(m)
	pot.push_tr(Vector3.DOWN*.074)
	lake._turn(pot,"yixing",Vector3.ZERO,[[.0,.0],[.067,.0],[.069,.012],[.092,.019],[.11,.045],[.113,.071],[.108,.097],[.092,.117],[.068,.131],[.064,.139],[.0,.139]],30)
	pot.torus("fired",.064,.004,Vector3.UP*.137,Basis.IDENTITY,26,5)
	pot.sphere("yixing",.066,Vector3.UP*.142,.266,26,8)
	pot.cyl("fired",.01,.015,.017,Vector3.UP*.153,11)
	pot.sphere("yixing",.022,Vector3.UP*.173,.681,15,6)
	pot.torus("yixing",.059,.012,Vector3(-.112,.077,.0),Basis(Vector3.RIGHT,PI*.5),23,8)
	pot.torus("fired",.073,.003,Vector3.UP*.012,Basis.IDENTITY,22,5)
	var line:=[Vector3(.086,.053,.0),Vector3(.129,.071,.0),Vector3(.152,.109,.0),Vector3(.181,.139,.0),NOZZLE+Vector3.UP*.074]
	var width:=[.033,.024,.018,.013,.012]
	for j in 4:
		var start:Vector3=line[j]
		var axis:Vector3=line[j+1]-start
		pot.push(Transform3D(Basis(Quaternion(Vector3.UP,axis.normalized())),start))
		pot.cyl("yixing",width[j+1],width[j],axis.length()+.002,Vector3.ZERO,14)
		pot.pop()
	pot.cyl_between("charwood",line[4],line[4]+Vector3(.003,.001,.0),.008,11)
	# Same passive fittings as the lake-house pot. The shop keeps its own axle.
	lake._harness(pot)
	pot.pop()
	var lever:=Vector3(-.083,.0,.168)
	pot.cyl_between("brass",Vector3.BACK*.117,Vector3.BACK*.168,.009,10)
	pot.cyl_between("wire",Vector3.BACK*.168,lever,.006,9)
	pot.sphere("yixing",.017,lever,.91,12,5)
	_mesh(pot,"RedClay",22.,false,_tea_arm)
	var tube:=CylinderMesh.new()
	tube.top_radius=.0045
	tube.bottom_radius=.0042
	tube.radial_segments=8
	tube.rings=0
	tube.height=1.
	tube.material=m.tea
	for i in 4:
		var section:=MeshInstance3D.new()
		section.mesh=tube
		section.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		section.visibility_range_end=12.
		section.visible=false
		add_child(section)
		_jet.append(section)

func _tip_pot(time:float)->void:
	var tilt:=smoothstep(.0,.307,time)*(1.-smoothstep(.781,1.,time))
	_tea_arm.rotation.z=-tilt*(.661+.032*sin(PI*time))
	var level:=smoothstep(.312,.789,time)
	_fill.visible=level>.003
	_fill.position.y=_bowl.y+.018+.044*level
	_fill.scale=Vector3.ONE*lerpf(.804,1.,level)
	_mist.visible=level>.381
	var open:=time>.263 and time<.82
	for part in _jet:part.visible=open
	if not open:return
	var origin:=_tea_arm.transform*NOZZLE
	var dest:=_fill.position
	var thickness:=maxf(.047,smoothstep(.263,.358,time)*(1.-smoothstep(.723,.82,time)))
	var start:=origin
	for i in _jet.size():
		var t:=(i+1.)/_jet.size()
		# Equal time intervals give a shallow, free-falling arc of amber tea.
		var end:=origin.lerp(dest,t)
		end.y=lerpf(origin.y,dest.y,.24*t+.76*t*t)
		var axis:=end-start
		var scale_:=Vector3(thickness,axis.length()+.001,thickness)
		var b:=Basis(Quaternion(Vector3.UP,axis.normalized()))*Basis.from_scale(scale_)
		_jet[i].transform=Transform3D(b,(end+start)*.5)
		start=end

func _pour_tea()->void:
	_pouring=true
	var tw:=create_tween()
	tw.tween_method(_tip_pot,.0,.271,.481)
	tw.tween_callback(func():h.sound("pour",_tea_arm.global_position))
	tw.tween_method(_tip_pot,.271,.787,1.096)
	tw.tween_method(_tip_pot,.787,1.,.527)
	tw.tween_callback(func():_pouring=false)

func _vapour(p:Vector3)->MeshInstance3D:
	var quad:=QuadMesh.new()
	quad.size=Vector2(.179,.295)
	var shader:=ShaderMaterial.new()
	shader.shader=preload("res://shaders/lake_vapour.gdshader")
	quad.material=shader
	var steam:=MeshInstance3D.new()
	steam.mesh=quad
	steam.position=p+Vector3.UP*.143
	steam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	steam.visibility_range_end=11.
	add_child(steam)
	return steam

func _potter(p:Vector3)->void:
	d.cyl("warmstone",.321,.316,.057,p,28)
	d.torus("steel",.318,.014,p+Vector3.UP*.046,Basis.IDENTITY,26,5)
	table.position=p+Vector3.UP*.063
	add_child(table)
	var wheel:=Geo.new(m)
	wheel.cyl("walnut",.241,.254,.046,Vector3.ZERO,24)
	for i in 5:
		wheel.torus("warmstone",.119+.026*i,.002,Vector3.UP*.046,Basis.IDENTITY,24,4)
	wheel.blob("clay",Vector3(.204,.05,.0),Vector3(.029,.004,.017),7,3)
	_mesh(wheel,"Wheel",59.,true,table)
	clay_piece.position=Vector3.UP*.047
	table.add_child(clay_piece)
	_jug(wheel,Vector3.ZERO,.39,1)
	_mesh(wheel,"ClayVessel",61.,true,clay_piece)
	clay_piece.scale=Vector3(.804,.513,.804)

func _exhibition()->void:
	# Free-standing, double-sided photographic screens on the open gallery.
	for s:float in [-1.,1.]:
		for j in 2:
			var p:=Vector3((5.947+j*4.836)*s,U,-4.306)
			var w:=3.528
			windows.box("warmstone",Vector3(w,2.587,.206),p+Vector3.UP*1.295)
			d.box("walnut",Vector3(w+.066,.151,.345),p+Vector3.UP*.083)
			_body(p+Vector3.UP*1.282,Vector3(w,2.57,.219))
			_ao(p,2.364,.858)
			for side:float in [-1.,1.]:
				var yaw:=PI if side<0. else .0
				var id:=(4 if s>0. else 0)+j*2+(1 if side<0. else 0)
				_picture(p+Vector3(.0,1.469,.137*side),2.592,1.467,"print"+str(id),yaw)
				d.box("deep",Vector3(1.017,.188,.022),p+Vector3(.0,.451,.123*side))
				_label("0"+str(id+1)+"   /   "+CAPTION[id],p+Vector3(.0,.45,.144*side),.096,"eed6ae",yaw,"serif_bold",.0,true)
				d.box("rail",Vector3(1.723,.051,.07),p+Vector3(.0,2.629,.297*side))
				glow.box("daywhite",Vector3(1.676,.015,.061),p+Vector3(.0,2.597,.297*side))
			for side:float in [-1.,1.]:
				d.box("rail",Vector3(.041,.047,.621),p+Vector3(side*.687,2.62,.0))
		var bench:=Vector3(s*8.469,U,-1.685)
		_bench(bench,2.734,.0)
		h.action("xingxi_print"+str(int(s)),O+bench+Vector3.UP*.614,1.712,"在二楼坐看山野影展",_gallery_view.bind(s))
		# Track lamps pick out the screen recesses under the slatted roof.
		_light(Vector3(8.36*s,U+2.566,-3.004),5.189,1.751,false)
		_label("山 野 影 展",Vector3(8.414*s,U+3.307,2.058),.171,"352820",.0,"serif_bold")
		var deep:=Vector3(s*11.686,U,2.743)
		_planter(deep,Vector2(2.417,.921),.401)
	# A ribbon of brass wayfinding set into the landing, clear of headroom.
	for s:float in [-1.,1.]:
		var p:=Vector3(s*STAIR_X,U,-10.793)
		d.box("deep",Vector3(2.683,1.289,.173),p+Vector3.UP*.713)
		_body(p+Vector3.UP*.684,Vector3(2.701,1.373,.218))
		_label("山 野 影 展",p+Vector3(.0,.946,.107),.259,"f8e9cf",.0,"serif_bold",.0,true)
		_label("←  展  廊    /    观景露台  →" if s>0. else "←  观景露台    /    展  廊  →",p+Vector3(.0,.527,.102),.117,"edd3a9",.0,"sans_medium",.0,true)
		g.box("warmstone",Vector3(4.279,3.917,.189),Vector3(s*STAIR_X,1.952,-11.073))
		_body(Vector3(s*STAIR_X,2.01,-11.069),Vector3(4.31,4.09,.204))

func _gallery_view(s:float)->String:
	h.sit(O+Vector3(s*8.519,U+1.194,-1.637),O+Vector3(s*5.946,U+1.457,-4.27))
	return ""

func _bench(p:Vector3,w:float,yaw:float)->void:
	g.push_tr(p,yaw)
	d.push_tr(p,yaw)
	for s:float in [-1.,1.]:
		g.box("warmstone",Vector3(.264,.409,.551),Vector3(s*(w*.5-.36),.205,.0))
		d.box("rail",Vector3(.343,.069,.57),Vector3(s*(w*.5-.36),.412,.0))
	for j in 6:
		g.box("cypress",Vector3(w,.059,.087),Vector3(.0,.471,(j-2.5)*.102))
	for s:float in [-1.,1.]:
		for j in 6:
			d.cyl("alloy",.008,.008,.005,Vector3(s*(w*.5-.36),.497,(j-2.5)*.102),6)
	d.pop()
	g.pop()
	_body(p+Vector3.UP*.244,Vector3(w,.497,.604),yaw)
	_ao(p,w*.74,.703,yaw)

func _courtyard()->void:
	# A pocket of foliage framed by the arch, visible through both store returns.
	var tree:=Vector3(.0,L,-15.66)
	g.cyl("warmstone",2.238,2.291,.451,tree,53)
	g.torus("cypress",2.178,.119,tree+Vector3.UP*.449,Basis.IDENTITY,55,8)
	g.cyl("humus",2.049,2.049,.052,tree+Vector3.UP*.429,54)
	_body(tree+Vector3.UP*.246,Vector3(3.737,.511,3.671))
	_ao(tree,3.117,3.064)
	_tree(tree+Vector3.UP*.429,"blossom",1.312)
	for j in 47:
		var a:=j*2.4
		var r:=1.834*sqrt((j+1.)/47.)
		_herb(tree+Vector3(r*sin(a),.463,r*cos(a)),rng.randf_range(.223,.558),j%7==0)
	for s:float in [-1.,1.]:
		_bench(Vector3(s*5.927,L,-15.646),2.633,PI*.5)
		var uplight:=tree+Vector3(s*1.917,.456,-.055)
		d.cyl("rail",.109,.12,.129,uplight,15)
		glow.cyl("lamp",.088,.09,.018,uplight+Vector3.UP*.126,15)
		_light(uplight+Vector3.UP*.726,4.831,2.429,false,true)
		_planter(Vector3(12.31*s,L,-16.26),Vector2(6.61,2.419),.402)
		_tree(Vector3(12.18*s,L+.362,-16.262),"round",1.187)
		for j in 4:
			var x:=(22.479+j*9.436)*s
			var p:=Vector3(x,L,-16.422+.317*sin(j))
			_tree(p,"round" if j%2 else "blossom",.958+.143*sin(j*1.081))
			g.box("warmstone",Vector3(3.418,.222,2.473),p+Vector3.UP*.103)
			g.box("humus",Vector3(3.13,.23,2.168),p+Vector3.UP*.112)
			_body(p+Vector3.UP*.091,Vector3(3.301,.223,2.441))
			for k in 12:_herb(p+Vector3(rng.randf_range(-1.36,1.36),.216,rng.randf_range(-1.,1.)),rng.randf_range(.351,.719),k%3==0)
			_bench(p+Vector3.BACK*1.866,2.033,.0)
	# Bronze wall plaque and a genuinely accessible side path.
	h.action("xingxi_court",O+Vector3(5.927,L+.53,-15.646),1.417,"在花树下歇脚",_garden_view)

func _garden_view()->String:
	h.sit(O+Vector3(5.91,L+1.19,-15.671),O+Vector3(-.124,2.193,-14.49))
	return ""

func _canopy(p:Vector3,k:float,idx:int)->void:
	# Twelve gently scalloped fabric bays with ferrules and tension rods.
	g.cyl("rail",.031,.047,2.983*k,p,11)
	g.cyl("rail",.283,.314,.064,p,16)
	d.cyl("antique",.063,.063,.12,p+Vector3.UP*(2.81*k),11)
	d.blob("antique",p+Vector3.UP*(3.026*k),Vector3(.057,.091,.057)*k,10,6)
	var tone:="linen" if idx%3 else "cotton"
	for j in 12:
		var patch:=[]
		for i in 5:
			var u:=i*.25
			var a:=(j+u)*TAU/12.
			var dir:=Vector3(cos(a),.0,sin(a))
			var line:=[]
			for t:float in [.019,.219,.483,.732,1.,1.007]:
				var billow:=sin(PI*u)
				var roof:=2.988-.589*t+.073*sin(PI*t)-billow*.061*t
				if t>1.:roof-=.144+.033*billow
				var r:=1.783*t*(1.-.027*billow)
				line.append(p+(dir*r+Vector3.UP*roof)*k)
			patch.append(line)
		Cloth.sew(g,patch,tone)
		var rib:Vector3=patch[0][4]
		var halfway:Vector3=patch[0][2]
		d.cyl_between("alloy",p+Vector3.UP*(2.924*k),halfway-Vector3.UP*.016,.011,6)
		d.cyl_between("alloy",halfway-Vector3.UP*.016,rib,.012,6)
		d.cyl_between("alloy",p+Vector3.UP*(2.267*k),halfway,.012,6)
		d.sphere("antique",.027,rib,.874,7,4)

func _chair(p:Vector3,yaw:float)->void:
	windows.push_tr(p,yaw)
	goods.push_tr(p,yaw)
	for side:float in [-1.,1.]:
		for leg:float in [-1.,1.]:
			var foot:=Vector3(side*.234,.0,leg*.241)
			var top:=Vector3(side*.201,.449,leg*.207)
			windows.cyl_between("rail",foot,top,.018,7)
			goods.cyl("deep",.023,.022,.033,foot,7)
		windows.cyl_between("rail",Vector3(side*.206,.422,-.203),Vector3(side*.231,.861,-.266),.016,7)
		windows.cyl_between("rail",Vector3(side*.203,.399,-.179),Vector3(side*.203,.399,.194),.018,7)
	for i in 5:windows.box("cypress",Vector3(.47,.042,.083),Vector3(.0,.446,(i-2)*.091))
	for j in 3:windows.box("cypress",Vector3(.497,.074,.033),Vector3(.0,.656+.084*j,-.225-.009*j),.0,-.14)
	windows.pop()
	goods.pop()
	_body(p+Vector3.UP*.344,Vector3(.487,.72,.515),yaw)
	_ao(p,.507,.51)

func _bistro()->void:
	for j in 8:
		var x:float=[-35.028,-23.84,-6.848,6.848,21.024,26.148,36.438,46.172][j]
		var z:=11.341+.43*sin(j*2.463)
		var p:=Vector3(x,L,z)
		_canopy(p,.941+.081*sin(3.357*j),j)
		g.cyl("rail",.089,.109,.746,p,11)
		g.cyl("cypress",.646,.654,.072,p+Vector3.UP*.744,28)
		d.torus("alloy",.637,.012,p+Vector3.UP*.805,Basis.IDENTITY,29,5)
		_body(p+Vector3.UP*.431,Vector3(1.206,.846,1.201))
		_ao(p,1.183,1.087)
		var angle:=rng.randf_range(-.314,.318)
		for k in 3:
			var a:=angle+k*TAU/3.
			var axis:=Vector3(sin(a),.0,cos(a))
			var chair:=p+axis*(1.031+.057*sin(k*2.2))
			_chair(chair,a+PI+.143*sin(k*2.841))
			if k==0 and j==3:h.action("xingxi_umbrella",O+chair+Vector3.UP*.614,1.581,"在遮阳伞下坐一会儿",_rest.bind(chair))
			if k==2:continue
			var cup:=p+axis*.419+Vector3.UP*.816
			lake._saucer(goods,cup)
			lake._cup(goods,cup+Vector3.UP*.012)
			goods.cyl("tea",.052,.05,.006,cup+Vector3.UP*.073,17)
		if j%2:_loaf(p+Vector3(-.278,.817,-.163),-.916)
		glow.cyl("lamp",.061,.052,.106,p+Vector3.UP*2.181,9)
		d.cyl("alloy",.074,.077,.013,p+Vector3.UP*2.278,9)
		_light(p+Vector3.UP*2.183,3.287,1.071,false)

func _rest(pt:Vector3)->String:
	h.sit(O+pt+Vector3.UP*1.204,O+Vector3(.618,2.731,4.081))
	return ""

func _planter(p:Vector3,size:Vector2,tall:float)->void:
	var w:=size.x
	var z:=size.y
	var center:=p+Vector3.UP*tall*.5
	g.box("warmstone",Vector3(w,tall,z),center)
	g.box("humus",Vector3(w-.167,.049,z-.158),p+Vector3.UP*(tall-.01))
	for side:float in [-1.,1.]:
		g.box("travertine",Vector3(w+.073,.059,.122),p+Vector3(0.,tall,(z*.5-.027)*side))
		g.box("travertine",Vector3(.127,.059,z-.164),p+Vector3((w*.5-.027)*side,tall,.0))
		d.box("rail",Vector3(w+.021,.052,.019),p+Vector3(.0,.057,side*z*.5))
	_body(center,Vector3(w+.027,tall+.039,z+.047))
	_ao(p,w*.813,z*.993)
	var count:=ceili(w*maxf(.657,z)*3.1)
	for j in count:
		var at:=p+Vector3(rng.randf_range(-.47,.47)*(w-.221),tall,rng.randf_range(-.421,.421)*(z-.203))
		_herb(at,rng.randf_range(.246,.527),j%4==1)
	if p.y>=U-.03:
		# A few trailing stems curl over the public side of the balustrade.
		for j in 6:
			var x:=(j/5.-.5)*(w-.312)
			var start:=p+Vector3(x,tall-.027,z*.38)
			for k in 5:
				var u:=(k+1.)*.2
				var end:=p+Vector3(x+.14*sin(u*4.4+j*1.167),tall+.173*sin(PI*u)-.321*u*u,z*.398+.287*u)
				d.cyl_between("leafy",start,end,.006,5)
				d.blob("leafy" if k%2 else "fern",end,Vector3(.072,.036,.058),7,4)
				start=end

func _herb(p:Vector3,tall:float,flower:bool)->void:
	var species:="detail/flower_gazania" if flower else "detail/fern_02"
	# The scan contains leafy rosettes and individual blooming plants.
	# Mix the two at real heights, preserving the fern cut-out shader.
	var sample:=2
	if flower:sample=3 if tall>.381 else 0
	var key:=species+"_"+str(sample)
	if not specimens.has(key):
		var template:=_model(species,Vector3.ZERO,1.,.0,sample)
		var leaf:=template.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		var xf:=leaf.transform
		var parent:=leaf.get_parent()
		while parent!=self:
			if parent is Node3D:xf=parent.transform*xf
			parent=parent.get_parent()
		specimens[key]=[leaf.mesh,xf,leaf.material_override]
		foliage[key]={}
		template.free()
	# Distance is measured from each batch's AABB centre by the renderer.
	# Separate the two gardens so interior views cull the beds behind the camera.
	var cell:=Vector2i(roundi(p.x/19.),roundi(p.z/12.))
	if not foliage[key].has(cell):foliage[key][cell]=[]
	var pose:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(Vector3.ONE*tall),p)
	foliage[key][cell].append(pose*specimens[key][1])

func _tree(p:Vector3,kind:String,size:float)->void:
	if not trees.has(kind):trees[kind]=[]
	var pose:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(Vector3(size,size*rng.randf_range(.963,1.109),size)),p-Vector3.UP*.046)
	trees[kind].append(pose)
	_body(p+Vector3.UP*1.394,Vector3(.327,2.802,.327)*size)

func _many(mesh:Mesh,poses:Array,title:String,lo:float,hi:float,cast:=true,skin:Material=null)->void:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=poses.size()
	for i in poses.size():mm.set_instance_transform(i,poses[i])
	var layer:=MultiMeshInstance3D.new()
	layer.multimesh=mm
	if skin:layer.material_override=skin
	layer.name=title
	layer.visibility_range_begin=lo
	layer.visibility_range_begin_margin=3. if lo>.0 else .0
	layer.visibility_range_end=hi
	layer.visibility_range_end_margin=3.
	if not cast or lo>75.:layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(layer)

func _finish_plants()->void:
	for key:String in foliage:
		for cell:Vector2i in foliage[key]:
			_many(specimens[key][0],foliage[key][cell],key.get_file(),.0,36.,false,specimens[key][2])
	var library:Resource=load("res://assets/crown/boughs.res")
	var variation:=0
	for key:String in trees:
		if not library.has_meta(key):continue
		var pair:Array=library.get_meta(key)[variation]
		_many(pair[0],trees[key],key,.0,108.)
		_many(pair[1],trees[key],key+"Far",108.,432.)
		variation=(variation+1)%3
	foliage.clear()
	specimens.clear()
	trees.clear()

func _garden()->void:
	for s:float in [-1.,1.]:
		var p:=Vector3(s*10.43,L,11.471)
		_planter(p,Vector2(2.537,3.699),.449)
		_tree(p+Vector3.UP*.421,"blossom",1.148)
		_bench(Vector3(10.39*s,L,13.911),2.463,.0)
		_light(p+Vector3.UP*2.342,4.762,.931,false)
		for x in [5.743,11.522]:
			var pot:=Vector3(s*x,L,2.241)
			_model("detail/planter_pot_clay",pot,.568,.247*s,0,67.)
			d.cyl("humus",.273,.267,.041,pot+Vector3.UP*.433,18)
			for i in 8:
				var a:=TAU*i/8.
				_herb(pot+Vector3(.116*cos(a),.469,.116*sin(a)),rng.randf_range(.439,.684),i%2==0)
			_body(pot+Vector3.UP*.279,Vector3(.511,.586,.511))
			_ao(pot,.584,.56)
		for j in 3:
			var x:=(22.687+j*9.38)*s
			var bed:=Vector3(x,L,16.321)
			_planter(bed,Vector2(5.744,1.721),.473)
			_tree(bed+Vector3.UP*.443,"round" if j%2 else "blossom",.842+.082*j)
			var lamp:=Vector3(x+3.727*s,L,15.376)
			_streetlight(lamp)
			if j!=0:_bench(bed-Vector3.BACK*1.431,3.037,PI)
		_streetlight(Vector3(s*17.524,L,14.842))
		for j in 3:
			var z:=-7.823+6.731*j
			_tree(Vector3(53.372*s,L,z),"poplar" if j%2 else "plane",.803)
			_planter(Vector3(53.372*s,L,z),Vector2(1.937,3.779),.322)
	# Brass bicycle hoops by the eastern storefront.
	for j in 4:
		var p:=Vector3(40.177+.937*j,L,10.421)
		for side:float in [-1.,1.]:
			d.cyl("rail",.03,.031,.783,p+Vector3.BACK*.352*side,8)
			d.cyl("alloy",.071,.078,.033,p+Vector3.BACK*.352*side,9)
		d.cyl_between("rail",p+Vector3(.0,.768,-.359),p+Vector3(.0,.768,.359),.031,9)
		_body(p+Vector3.UP*.376,Vector3(.137,.797,.765))
		if j!=2:
			_bike(p+Vector3(.195,.0,.276),"clayred" if j==0 else "lichen",PI*.49)
			_body(p+Vector3(.193,.517,.249),Vector3(.321,1.034,1.747))

func _streetlight(p:Vector3)->void:
	g.cyl("rail",.051,.081,3.973,p,11)
	d.cyl("rail",.107,.129,.526,p,12)
	d.cyl("antique",.108,.108,.029,p+Vector3.UP*.512,12)
	g.cyl_between("rail",p+Vector3.UP*3.928,p+Vector3(.0,3.991,-.772),.047,8)
	var point:=p+Vector3(.0,3.861,-.613)
	g.cyl("rail",.135,.267,.141,point,15)
	glow.cyl("daywhite",.226,.231,.041,point-Vector3.UP*.029,17)
	_body(p+Vector3.UP*1.971,Vector3(.147,3.944,.14))
	_ao(p,.371,.432)
	_light(point-Vector3.UP*.253,6.479,1.671,false)

func _actions()->void:
	var labels:=["翻开书局的手写选书签","买一张热饼    ·    5 元","试着拉一只陶瓶","买一份山茶    ·    3 元","看果农写的采收历","重配一束花","换一张山景底片","翻看山道骑行手记"]
	for i in X.size():
		# From the far edge of the queue, looking at staff also selects the counter.
		var reach:=2.622 if i in [OVEN,TEA] else 2.031
		h.action("xingxi_"+str(i),O+Vector3(X[i],1.187,-3.699),reach,labels[i],_use.bind(i))

func _reset_receipt(price:Label3D,stamp:int)->void:
	if price.get_meta("stamp")!=stamp:return
	price.text=String(price.get_meta("amount"))
	price.modulate=Color("d3f4e9")

func _sale(i:int,stamp:int)->void:
	# The account is committed once, before the visual receipt and serving.
	var price:Label3D=_terminals[i]
	price.set_meta("stamp",stamp)
	price.text="已收 5 元" if i==OVEN else "已收 3 元"
	price.modulate=Color("ddffa9")
	var delay:=create_tween()
	delay.tween_interval(2.21)
	delay.tween_callback(_reset_receipt.bind(price,stamp))
	if i==TEA:
		_pour_tea()
	else:
		_sold=(_sold+1)%_cakes.size()
		for j in _cakes.size():_cakes[j].visible=j<_cakes.size()-_sold
		_cake_steam.position.y=_cakes[_cakes.size()-1-_sold].position.y+.158

func _use(i:int)->String:
	var pos:=O+Vector3(X[i],1.186,-3.766)
	match i:
		OVEN,TEA:
			if i==TEA and _pouring:return "茶还没倒完，请稍等。"
			var account=h.market.account
			if not account or not account.data.has("inventory"):return "还没开市"
			var now:=Time.get_ticks_msec()
			if _last_order>=0 and now-_last_order<806:return ""
			_last_order=now
			var res:String=account.buy(0,0,SIGN[i]) if i==OVEN else account.buy(2,2,SIGN[i])
			if account.last_ok:
				h.sound("click",pos)
				_sale(i,now)
			return res
		BOOK:
			h.sound("paper",pos)
			h.note("山隅书局 · 杏花开的星期三","给下一位读者\n\n昨晚下了场雨。我来开门，石板缝里夹着一张淡红色的杏花瓣。山路上已经有人骑车，铃铛隔着树响了两声。\n\n书放在窗边最矮的架子上。读到写老磨盘的那一页，若是天还早，就沿着路往山里走走。杏花坞的小院里还留着一盘。")
		CLAY:
			if _turning:return ""
			_turning=true
			h.sound("click",pos)
			var tw:=create_tween()
			tw.tween_property(table,"rotation:y",TAU*3.,3.427).from(.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.parallel().tween_property(clay_piece,"scale",Vector3(.736,1.138,.736),1.723).from(Vector3(.809,.47,.809)).set_delay(.46)
			tw.parallel().tween_property(clay_piece,"scale",Vector3(.873,1.027,.873),.797).from(Vector3(.736,1.138,.736)).set_delay(2.217)
			tw.tween_callback(func():_turning=false)
		FRUIT:
			h.sound("paper",pos)
			h.note("坡上果圃 · 摘果人的年历","六月，早杏。果肩转黄，柄边还带一点绿，最经得起山路颠簸。\n\n九月，梨。用棉布垫住筐底，最多码两层。\n\n秋深了收山苹果。留几只在最高的枝上，冬天给来过路的鸟。")
		FLORIST:
			flower_mood=(flower_mood+1)%3
			h.sound("paper",pos)
			for j in 3:bouquet.get_child(j).visible=j==flower_mood
			return ["粉杏和新叶","橘红的晚霞","一把白花"][flower_mood]
		PHOTO:
			print_idx=(print_idx+1)%art.size()
			proof.albedo_texture=art[print_idx].albedo_texture
			proof.emission_texture=proof.albedo_texture
			h.sound("camera",pos)
			return "西山旅行底片 · %s    %02d / %02d"%[CAPTION[print_idx],print_idx+1,art.size()]
		CYCLE:
			h.sound("paper",pos)
			h.note("谷间骑行 · 山路手记","从街边西口上山，沿途先到杏花坞，再往上是青石涧。想听钟声，留一段时间给松风古寺。\n\n翻过白桦坡以后路边有风。到了风口草甸，记得回头看一眼山梁。\n\n我们把那天最喜欢的照片洗了出来，挂在二层的连廊上。")
	return ""
