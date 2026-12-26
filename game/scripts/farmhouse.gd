extends Node3D
## Three-bay courtyard house. Local +Z faces the yard. Keep the portico,
## thresholds, doors and between-room passages at the same feet height.
const Cloth:=preload("res://scripts/pleated_fabric.gd")
const STONE:=preload("res://shaders/farm_stone.gdshader")
const WASH:=preload("res://shaders/farm_ink.gdshader")
const FLAME:=preload("res://shaders/farm_fire.gdshader")
const W:=6.71
const PART:=2.34
const F:=.337
const FRONT:=2.48
const BACK:=-3.4
const PORCH:=3.53
const DOOR:=Vector3(0.,1.607,FRONT)
const BED:=Vector3(4.66,1.06,-1.52)
const STOVE:=Vector3(-1.732,1.041,1.381)
const PAINT:=Vector3(-4.466,1.182,-2.36)
const CABINET:=Vector3(6.101,1.396,.475)
const BOARD:=Vector3(.022,.946,-1.045)
const NIGHT:=Vector3(1.671,1.665,2.213)
const GOLD:=Color("ecd197")
const INK:=Color("413934")
var o:Vector3
var h
var m:Dictionary={}
var static_body:=StaticBody3D.new()
var rng:=RandomNumberGenerator.new()
var doors:Array[Node3D]=[]
var wings:Array[StaticBody3D]=[]
var catch:StaticBody3D
var open:=false
var turning:=false
var chamber_lights:Array[OmniLight3D]=[]
var house_lit:=true
var outdoor_mats:Array[ShaderMaterial]=[]
var porch_lights:Array[OmniLight3D]=[]
var _last_wet:=-1.
var _last_glow:=-1.
var _sun_poll:=.0
var ash_lamp:OmniLight3D
var fire:Node3D
var fuel:=0.
var stove_on:=false
var clock:=0.
var cabinet_open:=false
var cabinet_motion:Tween
var cabinet_doors:Array[Node3D]=[]
var hinged_cabinet:Array[float]=[]
var ink:ShaderMaterial
var painting:=false
var painted:=false
const PAINT_EYE:=Vector3(-4.449,1.837,-1.893)
const WRIST:=Vector3(.138,-.009,.017)
var brush:Node3D
var grip:Node3D
var sleeve:Node3D
var print_stamp:Node3D
var shades:Array[Node3D]=[]
var shade_low:=false
var shade_tween:Tween
var snooze:Tween
var drowse:ColorRect
var bells:=Vector3(2.046,2.217,-1.514)
var hearth:=AudioStreamPlayer3D.new()
var stones:Array[Node3D]=[]
var joseki:=0
var stones_busy:=false
var room_checks:Dictionary={}
var _last_room:=-97
var _immediate:=false
var _queue_order:Array[String]=[]
var _pending:Dictionary={}
var _in_flight:Array[String]=[]

static func install(hub,origin:Vector3)->Node3D:
	var house:=new()
	house.name="Farmhouse"
	house.position=origin
	house.o=origin
	house.h=hub
	hub.add_child(house)
	house._build()
	return house

func _build()->void:
	var args:=OS.get_cmdline_user_args()
	_immediate=args.has("--field") or (DisplayServer.get_name()=="headless" and (args.has("--visit=farm_house") or args.has("--field-test")))
	rng.seed=186051
	m=h.mats.d.duplicate()
	static_body.name="PlinthAndRooms"
	add_child(static_body)
	_palette()
	var g:=Geo.new(m)
	_platform(g)
	_shell(g)
	_batch(g,"LimewashAndMasonry",181.)
	g=Geo.new(m)
	_roof(g)
	_batch(g,"Pantiles",201.)
	g=Geo.new(m)
	_woodwork(g)
	_pendants(g)
	_batch(g,"JoineryAndEaves",86.)
	_doorway()
	g=Geo.new(m)
	_lounge(g)
	_study(g)
	_bedroom(g)
	_window_life(g)
	_hearth(g)
	_board(g)
	_batch(g,"Handwork",48.)
	_contact()
	_register()
	_update_room()
	_update_lights()
	# Only nearby player movement needs to drive the animations.
	set_physics_process(false)

func _batch(g:Geo,title:String,reach:float,parent:Node3D=null,cast:=true)->MeshInstance3D:
	var b:=g.commit(self if not parent else parent,title,cast)
	b.visibility_range_end=reach
	b.visibility_range_end_margin=reach*.115
	return b

func _std(key:String,color:String,rough:=.72,metal:=0.)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mat.roughness=rough
	mat.metallic=metal
	m[key]=mat
	return mat

func _surface(key:String,path:String,tile:Vector3,tint:String,relief:=.57)->void:
	var mat:=_std(key,tint,.82)
	var prefix:="res://assets/"+path
	_bind(mat,prefix+"_Diffuse.jpg","albedo_texture")
	mat.normal_enabled=true
	_bind(mat,prefix+"_nor_gl.jpg","normal_texture")
	mat.normal_scale=relief
	if ResourceLoader.exists(prefix+"_Rough.jpg"):
		_bind(mat,prefix+"_Rough.jpg","roughness_texture")
		mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.uv1_triplanar=true
	mat.uv1_scale=tile

func _stone(key:String,path:String,tile:Vector3,tint:String,contrast:float,strength:float)->void:
	var mat:=ShaderMaterial.new()
	mat.shader=STONE
	if key in ["kiln","blue_stone","plinth"]:
		mat.shader=preload("res://shaders/farm_masonry.gdshader")
		mat.set_shader_parameter("kind",0 if key=="kiln" else 1)
		outdoor_mats.append(mat)
	var prefix:="res://assets/"+(path if path.begins_with("surface/") else "farm_"+path)
	_bind(mat,prefix+"_Diffuse.jpg","albedo")
	_bind(mat,prefix+"_nor_gl.jpg","normal_tex")
	var rough_path:=prefix+"_Rough.jpg"
	if not ResourceLoader.exists(rough_path):rough_path="res://assets/farm_slate_floor_03_Rough.jpg"
	_bind(mat,rough_path,"rough")
	mat.set_shader_parameter("scale",tile)
	mat.set_shader_parameter("tint",Color(tint))
	mat.set_shader_parameter("contrast",contrast)
	mat.set_shader_parameter("strength",strength)
	m[key]=mat

func _cladding(key:String,shader:Shader,path:String)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	var prefix:="res://assets/"+path
	_bind(mat,prefix+"_Diffuse.jpg","albedo")
	_bind(mat,prefix+"_nor_gl.jpg","normal_tex")
	_bind(mat,prefix+"_Rough.jpg","rough")
	m[key]=mat
	outdoor_mats.append(mat)
	return mat

func _facade()->void:
	# All finishes reuse scans already streamed for the furniture & stonework.
	_cladding("clay",preload("res://shaders/farm_clay.gdshader"),"farm_slate_floor_03")
	var surfaces:=["rail","stile","column","leaf_wood","door_rails","frieze","patina"]
	for i in surfaces.size():
		var mat:=_cladding(surfaces[i],preload("res://shaders/farm_joinery.gdshader"),"surface/life_rough_wood")
		mat.set_shader_parameter("finish",i)
	var glass:=ShaderMaterial.new()
	glass.shader=preload("res://shaders/farm_pane.gdshader")
	_bind(glass,"res://assets/surface/life_rough_wood_Rough.jpg","dust")
	m.pane=glass
	outdoor_mats.append(glass)
	var silk:=ShaderMaterial.new()
	silk.shader=preload("res://shaders/farm_lantern.gdshader")
	_bind(silk,"res://assets/farm_fabric_pattern_07_Rough.jpg","weave")
	m.red_silk=silk

func _palette()->void:
	_stone("kiln","dark_brick_wall",Vector3(1.041,1.21,1.041),"faf6f5",.48,.58)
	_stone("blue_stone","slate_floor_03",Vector3.ONE*.52,"fbfcff",.63,.73)
	_stone("roof","slate_floor_03",Vector3.ONE*.83,"b7c4c5",.58,.58)
	_stone("crest","slate_floor_03",Vector3.ONE*1.03,"b0b8ba",.63,.59)
	_stone("plinth","surface/concrete_wall_004",Vector3.ONE*.69,"e2ded5",.833,.709)
	_surface("lime","surface/white_plaster_02",Vector3.ONE*.51,"eadcc4",.66)
	_surface("beam","surface/life_dark_wood",Vector3(.71,.61,.71),"ddbcaf")
	_surface("frame","surface/life_kitchen_wood",Vector3.ONE*.744,"a67857")
	_surface("elm","surface/life_rough_wood",Vector3.ONE*.74,"dbc1a8")
	_surface("board","surface/life_old_wooden_floor_02",Vector3.ONE*.496,"e9d4bd")
	_surface("pine","surface/life_japanese_cedar_planks",Vector3.ONE*.71,"9d7656")
	_surface("rush","farm_bamboo_wall_03",Vector3.ONE*1.17,"d0ad86")
	_surface("damask","farm_quatrefoil_jacquard_fabric",Vector3.ONE*2.37,"dddbbc",1.07)
	m.damask.cull_mode=BaseMaterial3D.CULL_DISABLED
	_surface("gingham","farm_fabric_pattern_07",Vector3.ONE*1.183,"e3d8bd",.64)
	for row in [["oxide","873521"],["red","a51a11"],["silk","f8e3be"],["sash","89312a"],["sea","224549"],["turq","395f5e"],["char","201c1b"],["amber","925b32"],["ink","38312a"],["flax","b09a6f"],["parch","ddcbaa"],["leaves","546735"],["ash","5d594d"]]:
		_std(row[0],row[1])
	_std("brass","bd8e4b",.374,.734)
	_std("lacquer","672916",.27,.109)
	_std("iron","313233",.504,.608)
	_std("copper","af6c36",.306,.783)
	_std("jade","50746b",.2)
	_std("black","1b1c20",.151)
	_std("white","efe5d3",.215)
	_facade()
	for row in [["paper_light","f6ddbc","ffb15d",.76],["coals","ba370b","ff4a06",2.42]]:
		var lit:=_std(row[0],row[1],.83)
		lit.emission_enabled=true
		lit.emission=Color(row[2])
		lit.emission_energy_multiplier=row[3]
	var flicker:=ShaderMaterial.new()
	flicker.shader=FLAME
	m["flame"]=flicker
	var scene:=ShaderMaterial.new()
	scene.shader=WASH
	m["shanshui"]=scene
	var panorama:=scene.duplicate() as ShaderMaterial
	panorama.set_shader_parameter("shift",4.781)
	m["panorama"]=panorama
	ink=scene.duplicate()
	ink.set_shader_parameter("shift",3.31)
	ink.set_shader_parameter("reveal",.0)
	m["scroll"]=ink

func _type(parent:Node3D,line:String,pt:Vector3,sz:float,yaw:=0.,tint:=GOLD,tilt:=0.)->Label3D:
	var lb:=Label3D.new()
	lb.font=h.mats.get_font("serif_bold")
	lb.text=line
	lb.font_size=84
	lb.pixel_size=sz/84.
	lb.line_spacing=-18
	lb.outline_size=0
	lb.modulate=tint
	lb.position=pt
	lb.rotation=Vector3(tilt,yaw,0.)
	lb.double_sided=false
	lb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lb.visibility_range_end=clampf(sz*183.,7.,62.)
	parent.add_child(lb)
	return lb

func _light(pt:Vector3,reach:float,power:float,tint:String,inside:=true)->OmniLight3D:
	var light:=OmniLight3D.new()
	light.position=pt
	light.light_color=Color(tint)
	light.light_energy=power
	light.omni_range=reach
	light.omni_attenuation=1.653
	light.distance_fade_enabled=true
	light.distance_fade_begin=35.
	light.distance_fade_length=16.
	light.light_specular=.538
	if inside:
		light.set_meta("power",power)
		chamber_lights.append(light)
	add_child(light)
	return light

func _queue(path:String,ready_fn:Callable)->void:
	if _immediate or ResourceLoader.has_cached(path):
		ready_fn.call(load(path))
		return
	if not _pending.has(path):
		_pending[path]=[]
		_queue_order.append(path)
	_pending[path].append(ready_fn)

func _bind(mat:Material,path:String,param:String)->void:
	if mat is ShaderMaterial:
		_queue(path,func(t):mat.set_shader_parameter(param,t))
	else:
		_queue(path,func(t):mat.set(param,t))

func _stream()->void:
	# Queue heavy meshes and textile scans only on approach. No blocking
	# waits on in-flight threaded loads. Limit uploads on each frame.
	var near:bool=h.player.global_position.distance_squared_to(o)<196.*196. or h.player.camera.global_position.distance_squared_to(o)<196.*196.
	if not near and _in_flight.is_empty():return
	var installed:=0
	for path:String in _in_flight.duplicate():
		if installed>=4:break
		var state:=ResourceLoader.load_threaded_get_status(path)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		var res=ResourceLoader.load_threaded_get(path) if state==ResourceLoader.THREAD_LOAD_LOADED else null
		if res:
			for fn:Callable in _pending[path]:fn.call(res)
		else:push_warning("Courtyard asset not available: "+path)
		_in_flight.erase(path)
		_pending.erase(path)
		installed+=1
	while near and _in_flight.size()<4 and not _queue_order.is_empty():
		var path:String=_queue_order.pop_front()
		var result:=ResourceLoader.load_threaded_request(path)
		if result==OK:_in_flight.append(path)
		else:
			_pending.erase(path)
			push_warning("Could not queue courtyard asset: "+path)
	if _pending.is_empty():print("[Farm] Decor ready")

func _model(key:String,origin:Vector3,height:float,yaw:=0.,part:=-1)->Node3D:
	var path:="res://assets/"+(key if key.begins_with("farm_") else "furniture/"+key)+".glb"
	var obj:=Node3D.new()
	obj.name=key
	add_child(obj,true)
	obj.position=origin
	obj.rotation.y=yaw
	_queue(path,func(scene):_place_model(scene,obj,height,part))
	return obj

func _place_model(scene:PackedScene,obj:Node3D,height:float,part:int)->void:
	var src:Node3D=scene.instantiate()
	obj.add_child(src)
	var meshes:=src.find_children("*","MeshInstance3D",true,false)
	var box:=AABB()
	var found:=false
	for i in meshes.size():
		var mi:MeshInstance3D=meshes[i]
		if part>=0 and i!=part:
			mi.free()
			continue
		var xf:=mi.transform
		var ancestor:=mi.get_parent()
		while ancestor!=obj:
			if ancestor is Node3D:xf=ancestor.transform*xf
			ancestor=ancestor.get_parent()
		var bounds:=xf*mi.mesh.get_aabb()
		box=box.merge(bounds) if found else bounds
		found=true
		mi.visibility_range_end=32. if height<.69 else 51.
		mi.visibility_range_end_margin=6.
		if obj.name.begins_with("farm_chinese_cabinet") and obj.position.x>0. and "_door" in mi.name:
			cabinet_doors.append(mi)
			hinged_cabinet.append(mi.rotation.y)
			if cabinet_open:mi.rotate_y(-1.476 if mi.position.x<0. else 1.476)
	var bottom:=box.get_center()
	bottom.y=box.position.y
	src.position-=bottom
	obj.scale=Vector3.ONE*height/maxf(box.size.y,.001)

func _solid(p:Vector3,volume:Vector3,pitch:=0.,host:Node3D=null)->void:
	var s:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=volume
	s.shape=box
	s.position=p
	s.rotation.x=pitch
	if host:host.add_child(s)
	else:static_body.add_child(s)

func _platform(g:Geo)->void:
	g.box("kiln",Vector3(13.87,.374,7.166),Vector3(0,.07,.037))
	g.box("plinth",Vector3(13.938,.085,7.212),Vector3(0,.264,.041))
	g.box("board",Vector3(13.399,.058,5.87),Vector3(0,F-.029,-.459))
	_solid(Vector3(0,F-.254,0),Vector3(13.776,.508,7.061))
	for i in range(-9,10):
		g.box("blue_stone",Vector3(.726,.064,1.196),Vector3(.729*i,F-.032,2.97))
	for x in [-1.,1.]:
		g.box("blue_stone",Vector3(.279,.065,6.021),Vector3(x*6.808,F-.032,-.477))
	for i in 3:
		var z:=PORCH+.133+i*.268
		var top:=F-.071-.115*i
		for j in 3:
			g.box("plinth",Vector3(.898,.125,.278),Vector3(.9*(j-1),top-.062,z))
			g.box("blue_stone",Vector3(.898,.026,.303),Vector3(.9*(j-1),top-.009,z+.015))
		for s in [-1.,1.]:g.box("blue_stone",Vector3(.134,.182,.289),Vector3(s*1.419,top-.056,z))
	var incline:=atan2(F+.009,.845)
	_solid(Vector3(0,.169,3.921)-Vector3(0,cos(incline),sin(incline))*.103,Vector3(2.961,.206,.995),incline)

func _shell(g:Geo)->void:
	g.box("kiln",Vector3(13.67,3.287,.146),Vector3(0,1.945,BACK))
	g.box("lime",Vector3(13.421,2.576,.126),Vector3(0,2.283,BACK+.129))
	g.box("pine",Vector3(13.424,.766,.127),Vector3(0,.713,BACK+.13))
	g.box("beam",Vector3(13.637,.087,.158),Vector3(0,1.127,BACK+.146))
	_solid(Vector3(0,1.877,BACK+.051),Vector3(13.56,3.438,.296))
	g.box("rush",Vector3(13.485,.112,5.932),Vector3(0,3.613,-.427))
	_solid(Vector3(0,3.649,-.445),Vector3(13.46,.123,5.941))
	for i in range(-8,9):
		g.box("beam",Vector3(.092,.111,6.012),Vector3(i*.797,3.492,-.44))
	for z in [-2.87,-1.18,.57,2.18]:
		g.box("frame",Vector3(13.388,.122,.152),Vector3(0,3.379,z))
	for s in [-1.,1.]:
		g.box("kiln",Vector3(.184,3.295,6.01),Vector3(s*W,1.944,-.436))
		g.box("lime",Vector3(.102,2.48,5.848),Vector3(s*(W-.124),2.328,-.44))
		g.box("pine",Vector3(.112,.813,5.867),Vector3(s*(W-.124),.724,-.44))
		g.box("beam",Vector3(.187,.087,5.872),Vector3(s*(W-.131),1.127,-.44))
		_solid(Vector3(s*(W-.05),1.868,-.434),Vector3(.309,3.527,6.034))
		g.box("beam",Vector3(.312,.18,5.91),Vector3(s*PART,3.22,-.461))
		for span in [[-3.29,-1.06],[.738,2.476]]:
			var length:float=span[1]-span[0]
			var z:float=(span[1]+span[0])*.5
			g.box("lime",Vector3(.153,2.994,length),Vector3(s*PART,1.812,z))
			g.box("pine",Vector3(.183,.784,length),Vector3(s*PART,.732,z))
			g.box("beam",Vector3(.204,.093,length),Vector3(s*PART,1.124,z))
			_solid(Vector3(s*PART,1.859,z),Vector3(.192,3.224,length))
			for edge in span:g.box("stile",Vector3(.237,2.991,.146),Vector3(s*PART,1.828,edge))
		g.box("rail",Vector3(.243,.152,1.853),Vector3(s*PART,2.773,-.161))
		g.box("rush",Vector3(.156,.324,1.661),Vector3(s*PART,2.981,-.161))
		for i in range(-6,7):
			g.box("stile",Vector3(.205,.352,.029),Vector3(s*PART,2.98,-.161+i*.123))
		_solid(Vector3(s*PART,3.,-.161),Vector3(.224,.609,1.82))
		g.box("kiln",Vector3(5.695,.722,.213),Vector3(s*3.922,.685,FRONT))
		g.box("blue_stone",Vector3(5.68,.067,.263),Vector3(s*3.923,.375,FRONT))
		g.box("blue_stone",Vector3(5.675,.028,.291),Vector3(s*3.923,1.032,FRONT))
		g.box("plinth",Vector3(5.726,.084,.318),Vector3(s*3.94,1.079,FRONT))
		g.box("pine",Vector3(5.629,.696,.063),Vector3(s*3.896,.681,FRONT-.129))
		g.box("rail",Vector3(5.706,.566,.164),Vector3(s*3.913,3.318,FRONT))
		_solid(Vector3(s*3.933,1.895,FRONT),Vector3(5.741,3.156,.246))
		for x in [1.115,2.34,4.48,6.621]:
			g.box("stile",Vector3(.156,3.129,.251),Vector3(s*x,1.894,FRONT))
		for fields in [[1.712,1.071],[3.407,1.986],[5.552,1.986]]:
			_lattice(g,s*fields[0],fields[1])

func _lattice(g:Geo,x:float,w:float)->void:
	var bands:=4 if w>1.6 else 2
	var span:=w/bands
	g.push_tr(Vector3(x,0.,FRONT))
	for y in [1.143,1.382,2.72,3.021]:
		g.box("rail",Vector3(w,.069,.137),Vector3(0,y,0))
	g.card("pane",Vector3(0,2.067,0),Vector3.RIGHT,Vector3.UP,w*.5,.943)
	for i in range(bands+1):
		g.box("stile",Vector3(.047,1.891,.104),Vector3(-w*.5+span*i,2.072,0))
	for i in bands:
		var cx:=span*(i+.5)-.5*w
		for sy in [1.259,2.868]:
			for j in [-1.,1.]:
				g.box("stile",Vector3(.024,.213,.074),Vector3(cx+.125*j,sy,0))
			g.box("rail",Vector3(.119,.12,.041),Vector3(cx,sy,0),0.,0.,PI*.25)
			g.box("turq",Vector3(.076,.076,.052),Vector3(cx,sy,0),0.,0.,PI*.25)
		for side in [-1.,1.]:
			g.box("stile",Vector3(.019,1.298,.043),Vector3(cx+side*(span*.5-.088),2.05,0))
			for y in [1.463,2.631]:g.box("rail",Vector3(.151,.019,.053),Vector3(cx+side*(span*.5-.097),y,0))
		g.box("rail",Vector3(span-.022,.031,.059),Vector3(cx,2.461,0))
		g.box("stile",Vector3(.026,.269,.051),Vector3(cx,2.581,0))
	g.pop()

func _tile(x:float,z:float)->Vector3:
	var u:=absf(z)/4.139
	var rim:=pow(maxf(0.,(absf(x)-6.116)/1.18),2.37)
	return Vector3(x,5.613-1.949*u-.237*sin(u*PI)+.162*rim*u*u,z)

func _roof(g:Geo)->void:
	# Prejoined clay courses include their own lapped ends, water channels,
	# eave seals and drip aprons. Only the exposed wooden rafters are needed.
	var sheet:=MeshInstance3D.new()
	sheet.name="CoursedClay"
	sheet.mesh=preload("res://assets/farm_eaves.res")
	sheet.material_override=m.clay
	sheet.visibility_range_end=201.
	sheet.visibility_range_end_margin=23.115
	add_child(sheet)
	for s in [-1.,1.]:
		for j in 11:
			var z0:float=s*j*.376
			var z1:float=s*(j+1)*.376
			if (s>0 and j>=6) or (s<0 and j>=8):
				for i in range(-32,33,2):
					var x:=i*.226
					var p:=_tile(x,z0)-Vector3.UP*.157
					var q:=_tile(x,z1)-Vector3.UP*.157
					g.cyl_between("rail",p,q,.069,8)
			if j>=8:
				# Decking beneath the clay. Reverse winding on the back slope.
				for k in range(-16,16):
					var a:=_tile(k*.452,z0)-Vector3.UP*.061
					var b:=_tile(k*.452,z1)-Vector3.UP*.061
					var c:=_tile((k+1)*.452,z1)-Vector3.UP*.061
					var d:=_tile((k+1)*.452,z0)-Vector3.UP*.061
					if s>0.:g.quad("rail",a,b,c,d)
					else:g.quad("rail",a,d,c,b)
			if j==10:
				for idx in range(-16,16):
					var a:=_tile(idx*.452,z1)
					var b:=_tile((idx+1)*.452,z1)
					var mid:=(a+b)*.5
					var pitch:=atan2(b.y-a.y,.452)
					g.box("rail",Vector3(.455,.199,.108),mid-Vector3(0,.13,s*.063),.0,.0,pitch)
					g.cyl_between("rail",a-Vector3.UP*.208,b-Vector3.UP*.208,.044,8)
			for sign_x in [-1.,1.]:
				var a:=_tile(sign_x*W,z0)
				var b:=_tile(sign_x*W,z1)
				g.quad("kiln",a-Vector3.UP*.028,b-Vector3.UP*.027,Vector3(b.x,3.452,b.z),Vector3(a.x,3.452,a.z))
				g.cyl_between("crest",a,b,.102,9)
				var c:=_tile(sign_x*7.233,z0)
				var d:=_tile(sign_x*7.233,z1)
				g.cyl_between("roof",c,d,.121,12)
				g.cyl_between("rail",c-Vector3.UP*.164,d-Vector3.UP*.164,.1,9)
		g.cyl_between("rail",Vector3(-6.924,3.557,s*3.441),Vector3(6.924,3.557,s*3.441),.116,14)
		g.box("rail",Vector3(13.774,.159,.239),Vector3(0,3.387,s*3.441))
		g.box("sea",Vector3(13.774,.115,.252),Vector3(0,3.384,s*3.439))
		g.box("patina",Vector3(13.778,.015,.254),Vector3(0,3.342,s*3.441))
		for sign in [-1.,1.]:
			for k in range(6):
				var u:=k/6.
				var v:=(k+1)/6.
				var p:=Vector3(s*(6.61+u*.75),5.764+.344*u*u,sign*.116)
				var q:=Vector3(s*(6.61+v*.75),5.764+.344*v*v,sign*.116)
				g.cyl_between("roof",p,q,.119-.079*u,10)
				g.cyl_between("crest",p-Vector3.UP*.136,q-Vector3.UP*.136,.096-.063*u,10)
			g.torus("roof",.135,.046,Vector3(s*7.04,5.992,sign*.095),Basis(Vector3.RIGHT,PI*.5),20,8)
	g.box("kiln",Vector3(13.818,.26,.345),Vector3(0,5.717,0))
	g.box("roof",Vector3(13.844,.088,.404),Vector3(0,5.827,0))
	g.cyl_between("crest",Vector3(-6.992,5.887,0),Vector3(6.992,5.887,0),.114,14)
	for s in [-1.,1.]:
		g.box("kiln",Vector3(.191,3.158,1.02),Vector3(s*W,1.905,3.012))
		g.box("blue_stone",Vector3(.277,.078,1.097),Vector3(s*W,.76,3.012))
		g.box("blue_stone",Vector3(.261,.127,1.129),Vector3(s*W,3.297,3.012))
		_solid(Vector3(s*W,1.91,3.015),Vector3(.23,3.096,1.009))

# Saw-cut spandrels carry the purlin from the column heads. The return
# bevel catches a very narrow rim of light under the curved lower edge.
const CORBEL:=[
	Vector2(.068,2.421),Vector2(.137,2.422),Vector2(.16,2.443),
	Vector2(.163,2.482),Vector2(.179,2.515),Vector2(.213,2.534),
	Vector2(.247,2.535),Vector2(.264,2.558),Vector2(.269,2.596),
	Vector2(.289,2.629),Vector2(.32,2.659),Vector2(.37,2.682),
	Vector2(.444,2.697),Vector2(.491,2.694),Vector2(.528,2.686),
	Vector2(.559,2.697),Vector2(.578,2.727),Vector2(.574,2.761),
	Vector2(.599,2.799),Vector2(.645,2.813),Vector2(.719,2.816),
	Vector2(.775,2.847),Vector2(.821,2.897),Vector2(.904,2.93)]
func _bracket(g:Geo,p:Vector3,side:float)->void:
	for i in range(CORBEL.size()-1):
		var r:Vector2=CORBEL[i]
		var q:Vector2=CORBEL[i+1]
		var a:=p+Vector3(side*r.x,r.y,0.)
		var b:=p+Vector3(side*q.x,q.y,0.)
		var face:=Vector3.BACK*(.051*side)
		g.quad("rail",a-face,a+face,b+face,b-face)
		for view in [-1.,1.]:
			var d:Vector3=Vector3.BACK*view
			var f:=a if side==view else b
			var j:=b if side==view else a
			var outer:=f+d*.069+Vector3.UP*.017
			var inner:=j+d*.069+Vector3.UP*.017
			var cap:=p.y+2.976
			g.quad("rail",f+d*.051,outer,inner,j+d*.051)
			g.quad("rail",outer,Vector3(outer.x,cap,outer.z),Vector3(inner.x,cap,inner.z),inner)
		if i==CORBEL.size()-2:
			var end:=b+Vector3.UP*.046
			g.quad("rail",b-face,b+face,end+face,end-face)

func _woodwork(g:Geo)->void:
	for s in [-1.,1.]:
		for x in [2.34,6.491]:
			var p:=Vector3(s*x,F,3.359)
			g.box("plinth",Vector3(.418,.138,.405),p+Vector3.UP*.069)
			g.cyl("blue_stone",.178,.201,.037,p+Vector3.UP*.137,20)
			g.cyl("blue_stone",.183,.173,.052,p+Vector3.UP*.174,20)
			g.cyl("blue_stone",.16,.183,.061,p+Vector3.UP*.226,20)
			g.cyl("blue_stone",.167,.167,.033,p+Vector3.UP*.287,20)
			g.cyl("column",.119,.138,2.748,p+Vector3.UP*.316,24)
			g.cyl("iron",.142,.143,.116,p+Vector3.UP*.337,24)
			for y in [.349,.447]:g.cyl("patina",.147,.147,.013,p+Vector3.UP*y,24)
			g.cyl("column",.157,.123,.12,p+Vector3.UP*2.577,24)
			g.cyl("patina",.133,.129,.014,p+Vector3.UP*2.586,24)
			_solid(p+Vector3.UP*1.507,Vector3(.32,3.046,.32))
			g.box("rail",Vector3(.343,.132,.371),p+Vector3.UP*2.755)
			g.box("sea",Vector3(.427,.051,.44),p+Vector3.UP*2.846)
			g.box("rail",Vector3(.598,.133,.498),p+Vector3.UP*2.938)
			for side in [-1.,1.]:
				if x>6. and s==side:continue
				_bracket(g,p,side)
		var strip:=Vector3(s*1.123,1.665,2.624)
		g.box("oxide",Vector3(.179,2.331,.037),strip)
		for j in [-1.,1.]:g.box("patina",Vector3(.009,2.319,.009),strip+Vector3(.078*j,0,.023))
		var text:String="一 庭 春 色 随 云 入" if s>0. else "满 室 书 香 伴 月 来"
		_type(self,text.replace(" ","\n"),strip+Vector3.BACK*.026,.139)
		g.box("frieze",Vector3(4.273,.344,.183),Vector3(4.475*s,3.092,2.574))
		# Narrow joins sit directly above the window mullions.
		for x in [2.433,4.48,6.511]:
			g.box("rail",Vector3(.104,.318,.028),Vector3(x*s,3.09,2.672))
			for y in [3.004,3.174]:
				g.cyl_between("patina",Vector3(x*s,y,2.684),Vector3(x*s,y,2.693),.012,9)
		for i in 2:g.box("rail",Vector3(4.299,.062,.243),Vector3(4.466*s,2.903+i*.372,2.593))
	g.box("rail",Vector3(2.149,.824,.186),Vector3(0.,3.173,FRONT))
	_solid(Vector3(0.,3.141,FRONT),Vector3(2.209,.792,.224))
	g.box("rail",Vector3(2.189,.491,.131),Vector3(0.,3.011,2.666))
	g.box("sea",Vector3(2.097,.411,.105),Vector3(0.,3.011,2.699))
	for s in [-1.,1.]:
		g.box("patina",Vector3(2.057,.009,.011),Vector3(0.,3.011+s*.184,2.755))
		g.box("patina",Vector3(.009,.379,.011),Vector3(1.021*s,3.011,2.755))
	_type(self,"听  风  小  筑",Vector3(0,3.015,2.764),.281)
	g.box("blue_stone",Vector3(2.047,.032,.136),Vector3(0,F-.005,2.598))
	# Low benches with carved aprons, stool-height granite footings.
	for s in [-1.,1.]:
		var p:=Vector3(4.464*s,F,3.222)
		for d in [-1.,1.]:
			var leg:=p+Vector3(1.021*d,0,0)
			g.box("plinth",Vector3(.172,.29,.331),leg+Vector3.UP*.181)
			for high in [.024,.347]:
				g.box("blue_stone",Vector3(.217,.046,.369),leg+Vector3.UP*high)
		for i in [-1.,1.]:
			g.box("rail",Vector3(2.641,.068,.191),p+Vector3(0,.402,.099*i))
			g.cyl_between("rail",p+Vector3(-1.318,.391,.192*i),p+Vector3(1.318,.391,.192*i),.011,7)
			for x in [-1.021,1.021]:
				g.cyl("iron",.008,.008,.004,p+Vector3(x,.433,.099*i),8)
		g.box("rail",Vector3(2.389,.068,.302),p+Vector3(0,.323,0))
		_solid(p+Vector3.UP*.21,Vector3(2.64,.432,.391))
	for x in [-5.901,5.921]:
		_solid(Vector3(x,F+.183,3.191),Vector3(.342,.366,.338))
	_model("potted_plant_02",Vector3(-5.901,F,3.211),.954,-.194)
	_model("potted_plant_04",Vector3(5.921,F,3.173),.925,.214)
	_model("farm_wicker_basket_02",Vector3(-4.869,F+.435,3.221),.278,.342)
	_model("farm_wooden_lantern_01",Vector3(5.287,F+.435,3.223),.486,.393)

func _pendants(g:Geo)->void:
	for s in [-1.,1.]:
		for k in 2:
			var p:=Vector3((1.819+k*3.913)*s,2.604,3.638)
			g.cyl_between("iron",p+Vector3.UP*.301,p+Vector3.UP*.943,.012,8)
			g.blob("red_silk",p,Vector3(.231,.302,.231),26,16)
			for a in range(12):
				var phi:=a*PI/6.
				for j in range(7):
					var v:=PI*(.12+j*.109)
					var w:=v+.342
					g.cyl_between("oxide",p+Vector3(.234*sin(v)*cos(phi),.304*cos(v),.234*sin(v)*sin(phi)),p+Vector3(.234*sin(w)*cos(phi),.304*cos(w),.234*sin(w)*sin(phi)),.005,5)
			for i in [-1.,1.]:
				g.cyl("iron",.119,.119,.077,p+Vector3.UP*(i*.292-.041),19)
				g.cyl("patina",.129,.129,.018,p+Vector3.UP*(i*.29-.01),19)
				g.torus("patina",.179,.006,p+Vector3.UP*(.192*i),Basis.IDENTITY,22,6)
			g.cyl("patina",.023,.026,.109,p-Vector3.UP*.428,10)
			g.sphere("red",.046,p-Vector3.UP*.441,1.2,14,6)
			g.cyl("sash",.036,.058,.204,p-Vector3.UP*.69,15)
			g.cyl("patina",.032,.04,.019,p-Vector3.UP*.514,13)
			for i in 11:
				var a:=i*TAU/11.
				g.cyl_between("red",p+Vector3(.026*cos(a),-.507,.026*sin(a)),p+Vector3(.064*cos(a),-.718,.064*sin(a)),.006,6)
			var lamp:=_light(p-Vector3.UP*.228,3.127,.583,"ffab69",false)
			lamp.light_specular=.234
			porch_lights.append(lamp)
	for x in [-4.45,0.,4.449]:
		var p:=Vector3(x,2.642,-.343)
		_model("farm_chinese_chandelier",p,.687)
		g.cyl("iron",.012,.012,.224,p+Vector3.UP*.639,10)
		g.cyl("paper_light",.138,.143,.323,p+Vector3.UP*.153,24)
		_light(p-Vector3.UP*.175,4.849,2.731,"ffdbab")

func _doorway()->void:
	for s in [-1.,1.]:
		var leaf:=Node3D.new()
		leaf.position=Vector3(s*1.041,F,FRONT-.021)
		add_child(leaf)
		doors.append(leaf)
		var g:=Geo.new(m)
		g.push_tr(Vector3(-s*.52,0.,0.))
		g.box("leaf_wood",Vector3(1.026,2.411,.061),Vector3(0,1.21,0))
		for d in [-1.,1.]:
			for edge in [-1.,1.]:
				g.box("leaf_wood",Vector3(.085,2.428,.099),Vector3(edge*.472,1.216,.011*d))
			for y in [.082,.594,.736,2.324]:
				g.box("door_rails",Vector3(.936,.107,.043),Vector3(0,y,.046*d))
			for i in range(-3,4):
				g.box("leaf_wood",Vector3(.041,1.47,.027),Vector3(.119*i,1.522,.053*d))
			for i in 5:
				g.box("door_rails",Vector3(.891,.027,.033),Vector3(0,.916+i*.294,.057*d))
			for y in [.347,1.554]:
				g.box("lacquer",Vector3(.334,.334,.026),Vector3(0,y,.083*d),0.,0.,PI*.25)
				g.box("patina",Vector3(.27,.27,.028),Vector3(0,y,.089*d),0.,0.,PI*.25)
				g.box("red",Vector3(.254,.254,.03),Vector3(0,y,.094*d),0.,0.,PI*.25)
			# Worn hinge bands and a turned boss under the loose knocker.
			for y in [.594,2.324]:
				g.box("iron",Vector3(.216,.057,.014),Vector3(s*.418,y,d*.074))
				g.cyl("iron",.019,.019,.107,Vector3(s*.512,y-.054,d*.063),10)
				for dx in [.339,.455]:
					g.cyl_between("patina",Vector3(s*dx,y,d*.079),Vector3(s*dx,y,d*.088),.011,8)
			var p:=Vector3(-s*.351,1.033,d*.08)
			g.cyl_between("iron",p-Vector3.BACK*d*.042,p+Vector3.BACK*d*.007,.082,22)
			g.torus("patina",.076,.006,p+Vector3(0,0,d*.009),Basis(Vector3.RIGHT,PI*.5),24,6)
			g.cyl_between("patina",p,p+Vector3.BACK*d*.036,.066,14)
			g.torus("patina",.078,.012,p+Vector3(0,-.063,d*.056),Basis(Vector3.RIGHT,PI*.5),23,8)
			_type(leaf,"福",Vector3(-s*.52,1.552,.112*d),.201,0. if d>0. else PI)
			_type(leaf,"安",Vector3(-s*.52,.342,.112*d),.149,0. if d>0. else PI)
		g.pop()
		_batch(g,"DreamDoor",81.,leaf)
		var wing:=StaticBody3D.new()
		wing.position=Vector3(s*1.053,1.561,1.937)
		add_child(wing)
		_solid(Vector3.ZERO,Vector3(.109,2.448,1.039),0.,wing)
		wing.collision_layer=0
		wings.append(wing)
	catch=StaticBody3D.new()
	catch.position=DOOR
	add_child(catch)
	_solid(Vector3.ZERO,Vector3(2.133,2.484,.164),0.,catch)

func _near_leaf()->bool:
	var p:Vector3=h.player.global_position-o
	return p.z>1.062 and p.z<2.991 and absf(p.x)<1.479 and p.y<2.831

func _door()->String:
	if turning:return ""
	if open and _near_leaf():return "走出门扇转动的范围再关门"
	open=not open
	turning=true
	h.sound("door",o+DOOR)
	var tw:=create_tween().set_parallel(true)
	for i in 2:
		tw.tween_property(doors[i],"rotation:y",PI*.5*(1-i*2) if open else 0.,.677).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_callback(_door_done)
	return ""

func _door_done()->void:
	turning=false
	if not open and _near_leaf():
		_door()
		return
	catch.collision_layer=0 if open else 1
	for wing in wings:wing.collision_layer=1 if open else 0
	h.label("farm_door","合拢堂屋木门" if open else "推开堂屋木门")

func _lounge(g:Geo)->void:
	# An ink landscape, two flanking calligraphy rolls and a console.
	var wall:float=BACK+.261
	g.box("sea",Vector3(1.16,1.891,.036),Vector3(0.,2.242,wall))
	g.box("parch",Vector3(1.039,1.756,.026),Vector3(0.,2.242,wall+.023))
	g.card("shanshui",Vector3(0.,2.242,wall+.039),Vector3.RIGHT,Vector3.UP,.495,.822)
	_type(self,"西\n山\n图",Vector3(-.319,2.804,wall+.047),.073,0.,INK)
	g.box("red",Vector3(.057,.055,.002),Vector3(-.319,2.62,wall+.046))
	for s in [-1.,1.]:
		var x:float=.836*s
		var y:float=2.245+s*.964
		g.cyl_between("beam",Vector3(-.653,y,wall),Vector3(.653,y,wall),.029,11)
		g.box("turq",Vector3(.249,1.703,.029),Vector3(x,2.255,wall))
		g.box("parch",Vector3(.217,1.548,.021),Vector3(x,2.254,wall+.02))
		for side in [-1.,1.]:
			var fy:float=2.256+side*.858
			g.cyl_between("beam",Vector3(x-.157,fy,wall),Vector3(x+.157,fy,wall),.026,9)
		_type(self,"松\n风\n吹\n解\n带" if s>0. else "山\n月\n照\n弹\n琴",Vector3(x,2.277,wall+.034),.159,0.,INK)
		_model("chinese_armchair",Vector3(s*1.609,F,-2.053),1.082,-s*.266)
		_solid(Vector3(s*1.609,F+.47,-2.053),Vector3(.659,.952,.633))
		_model("antique_ceramic_vase_01",Vector3(s*1.792,F,-2.879),.687,.779*s)
		_flower(g,Vector3(s*1.792,1.01,-2.879),.75)
		_solid(Vector3(s*1.792,F+.327,-2.879),Vector3(.326,.653,.324))
	_model("chinese_console_table",Vector3(0.,F,-2.858),.831)
	_solid(Vector3(0.,.733,-2.86),Vector3(2.163,.862,.456))
	_model("farm_mantel_clock_01",Vector3(0,1.168,-2.798),.218)
	_model("brass_vase_03",Vector3(.717,1.168,-2.885),.333)
	_model("ceramic_vase_04",Vector3(-.696,1.168,-2.871),.355,.298)
	_flower(g,Vector3(-.696,1.49,-2.871),.547)
	_model("potted_plant_04",Vector3(1.764,F,1.458),1.09,-.433)
	_solid(Vector3(1.764,F+.329,1.458),Vector3(.462,.65,.47))
	# Brass pull on a round porcelain ceiling-lamp switch, by the door.
	g.box("frame",Vector3(.181,.19,.043),Vector3(1.671,1.867,2.316))
	g.cyl_between("white",Vector3(1.671,1.867,2.288),Vector3(1.671,1.867,2.252),.078,24)
	g.cyl_between("brass",Vector3(1.671,1.867,2.25),Vector3(1.671,1.867,2.211),.034,18)
	g.cyl_between("flax",Vector3(1.671,1.867,2.211),NIGHT-Vector3.UP*.124,.005,7)
	g.sphere("brass",.024,NIGHT-Vector3.UP*.144,1.79,14,7)
	# A pair of carved lintels over the side rooms.
	for s in [-1.,1.]:
		g.box("beam",Vector3(.094,.311,1.092),Vector3(2.166*s,2.967,-.161))
		g.box("sea",Vector3(.066,.264,1.057),Vector3(2.143*s,2.967,-.161))
		_type(self,"东  暖  阁" if s>0. else "西  书  斋",Vector3(2.103*s,2.967,-.161),.16,-s*PI*.5)
	_rug(g,Vector3(0,F+.007,-1.613),3.92,2.312)
	# A wall-mounted sounding box.
	g.box("elm",Vector3(.088,.677,.379),Vector3(2.164,2.214,-1.518))
	for i in 5:
		var d:=.459+.054*cos(i*1.053)
		g.cyl("brass",.015,.015,d,Vector3(2.096,2.411-d,-1.664+i*.074),12)
	g.cyl_between("frame",Vector3(2.114,2.47,-1.721),Vector3(2.114,2.47,-1.309),.026,12)
	g.cyl_between("frame",Vector3(2.088,1.913,-1.699),Vector3(2.088,2.284,-1.416),.009,6)
	g.sphere("pine",.031,Vector3(2.088,2.284,-1.416),1.,11,6)

func _rug(g:Geo,p:Vector3,w:float,d:float)->void:
	g.box("damask",Vector3(w,.013,d),p)
	for s in [-1.,1.]:
		for t in range(3):
			var dx:float=.037+t*.044
			var mat:="sea" if t==1 else "flax"
			var size:=.041 if t==1 else .012
			g.box(mat,Vector3(size,.003,d-2.*dx),p+Vector3((w*.5-dx)*s,.008,0))
			g.box(mat,Vector3(w-2.*dx,.003,size),p+Vector3(0,.008,(d*.5-dx)*s))
		for i in range(65):
			var x:float=(i-32)*(w-.04)/64.
			g.box("flax",Vector3(.012,.004,rng.randf_range(.067,.113)),p+Vector3(x,-.003,d*.5*s),rng.randf_range(-.087,.087))
		for i in range(12):
			var x:float=(i-5.5)*(w-.213)/12.
			g.box("flax",Vector3(.081,.003,.081),p+Vector3(x,.008,s*(d*.5-.199)),PI*.25)
			g.box("sash",Vector3(.057,.004,.057),p+Vector3(x,.009,s*(d*.5-.199)),PI*.25)
			g.box("turq",Vector3(.032,.004,.032),p+Vector3(x,.011,s*(d*.5-.199)),PI*.25)

func _flower(g:Geo,p:Vector3,scale_:float)->void:
	# Blossom sprigs in glazed vases.
	g.push(Transform3D(Basis.from_scale(Vector3.ONE*scale_),p))
	for k in range(4):
		var v:=Vector3.ZERO
		var a:=k*2.42+rng.randf_range(-.533,.533)
		for i in range(5):
			var t:float=(i+1)*.2
			var q:=Vector3(cos(a)*t*(.26+.091*sin(k)),t*(.457+rng.randf_range(.021,.138)+.139*sin(k*3.28+1.39)),sin(a)*t*.174)
			q.x+=rng.randf_range(-.032,.032)
			g.cyl_between("beam",v,q,.009-.005*t,6)
			if i>1:
				for sign in [-1.,1.]:
					if sign<0. and rng.randf()<.47:continue
					var b:=q+Vector3(sign*rng.randf_range(.048,.128),rng.randf_range(.032,.081),rng.randf_range(-.029,.037))
					g.cyl_between("elm",q,b,.003,5)
					var side:=q.lerp(b,.46)
					g.blob("leaves",side+Vector3(.017*sign,.003,.004),Vector3(.029,.013,.013),8,4)
					for j in range(5):
						var theta:=j*TAU/5.
						g.blob("silk" if k%2 else "white",b+Vector3(.021*cos(theta),.021*sin(theta),0.),Vector3(.018,.017,.014),6,3)
					g.sphere("amber",.011,b+Vector3.BACK*.014,1.,6,4)
			v=q
	g.pop()

func _study(g:Geo)->void:
	# The horizontal landscape over the daybed has its own skyline.
	var mural:=Vector3(-6.493,2.157,-.274)
	g.box("beam",Vector3(.077,1.021,2.176),mural)
	g.box("parch",Vector3(.046,.94,2.083),mural+Vector3.RIGHT*.03)
	g.card("panorama",mural+Vector3.RIGHT*.056,Vector3.FORWARD,Vector3.UP,.962,.407)
	for side in [-1.,1.]:
		g.box("brass",Vector3(.017,.015,2.121),mural+Vector3(.038,.49*side,0.))
		g.box("brass",Vector3(.017,.98,.014),mural+Vector3(.038,0.,1.059*side))
	_type(self,"长\n堤\n烟\n树",mural+Vector3(.061,.217,.787),.046,PI*.5,INK)
	g.box("red",Vector3(.003,.035,.033),mural+Vector3(.062,.069,.787))
	_model("farm_chinese_sofa",Vector3(-6.048,F,-.227),.867,PI*.5)
	_solid(Vector3(-6.042,F+.409,-.222),Vector3(.886,.871,2.169))
	_model("farm_throw_pillows_01",Vector3(-6.124,F+.49,.472),.269,PI*.5)
	_model("chinese_tea_table",Vector3(-4.773,F,-.088),.438)
	_solid(Vector3(-4.771,F+.224,-.087),Vector3(.857,.456,.842))
	_model("binder_notebook",Vector3(-4.802,F+.438,-.108),.021,.344,0)
	_model("farm_wicker_basket_02",Vector3(-4.546,F+.438,.133),.192,.482)
	_rug(g,Vector3(-5.114,F+.007,-.211),2.303,2.357)
	_model("chinese_console_table",Vector3(-4.389,F,-2.427),.811)
	_solid(Vector3(-4.389,.742,-2.427),Vector3(2.107,.816,.412))
	_model("vintage_oil_lamp",Vector3(-5.203,1.148,-2.371),.498,-.706)
	_light(Vector3(-5.159,1.487,-2.357),1.574,.689,"ffbf81")
	var l:=Vector3(-5.208,1.404,-2.373)
	g.sphere("paper_light",.033,l,1.4)
	# Handscroll on the desk, brushes in a pot, carved inkstone, cinnabar seal.
	g.box("elm",Vector3(1.379,.022,.535),Vector3(-4.33,1.155,-2.396))
	g.box("sea",Vector3(1.091,.011,.423),Vector3(-4.443,1.171,-2.373))
	g.box("silk",Vector3(.753,.009,.369),Vector3(-4.461,1.178,-2.367))
	g.card("scroll",PAINT+Vector3.UP*.002,Vector3.RIGHT,Vector3.FORWARD,.366,.174)
	for side in [-1.,1.]:
		var p:=Vector3(-4.461+.393*side,1.196,-2.367)
		g.cyl_between("elm",p-Vector3.BACK*.209,p+Vector3.BACK*.209,.022,16)
		g.cyl_between("parch",p-Vector3.BACK*.18,p+Vector3.BACK*.18,.028,18)
	g.cyl("jade",.069,.052,.137,Vector3(-3.723,1.167,-2.473),22)
	for i in range(6):
		var p:=Vector3(-3.728+.024*cos(i*1.29),1.247,-2.476+.027*sin(i*1.255))
		var q:=p+Vector3(.038*cos(i),.212+.047*cos(i*2.05),.039*sin(i))
		g.cyl_between("elm",p,q,.008,8)
		g.cyl_between("black",q,q+(q-p)*.114,.009,9)
	g.box("black",Vector3(.143,.033,.095),Vector3(-3.786,1.183,-2.273),-.179)
	g.box("red",Vector3(.056,.049,.054),Vector3(-3.974,1.193,-2.286))
	g.sphere("jade",.021,Vector3(-3.974,1.236,-2.286),1.18)
	brush=Node3D.new()
	add_child(brush)
	var bg:=Geo.new(m)
	bg.cyl("black",.013,.002,.067,Vector3.ZERO,13)
	bg.cyl("brass",.013,.013,.028,Vector3.UP*.066,13)
	bg.cyl("elm",.011,.013,.263,Vector3.UP*.094,13)
	bg.cyl("brass",.012,.012,.027,Vector3.UP*.353,12)
	_batch(bg,"Brush",17.,brush)
	_brush_grip()
	_brush_stow()
	print_stamp=_type(self,"西山晴岚",Vector3(-4.675,1.19,-2.409),.033,0.,INK,-PI*.5)
	print_stamp.hide()
	# High cabinet and a hinged screen, facing into the room.
	_model("farm_chinese_cabinet",Vector3(-5.963,F,-2.841),2.555)
	_shelf_objects(g,Vector3(-5.963,F,-2.841),0.,2.555,false)
	_solid(Vector3(-5.963,1.594,-2.841),Vector3(1.167,2.614,.533))
	_model("farm_chinese_screen_panels",Vector3(-2.914,F,-2.777),1.802,-.232)
	_solid(Vector3(-2.914,1.228,-2.777),Vector3(1.271,1.754,.483))
	_model("farm_chinese_commode",Vector3(-5.229,F,1.892),.925,PI)
	_solid(Vector3(-5.229,.816,1.892),Vector3(2.018,.955,.509))
	_model("potted_plant_02",Vector3(-5.796,1.262,1.869),.594,.19)
	_model("book_encyclopedia_set_01",Vector3(-4.963,1.262,1.899),.246,PI)
	_model("chinese_armchair",Vector3(-3.488,F,1.337),1.081,-.234)
	_solid(Vector3(-3.488,.791,1.337),Vector3(.671,.901,.689))
	for i in range(3):
		var x:float=-4.463+(i-1)*.471
		g.box("frame",Vector3(.381,1.363,.061),Vector3(x,2.38,BACK+.206))
		g.box("parch",Vector3(.334,1.301,.039),Vector3(x,2.38,BACK+.224))
		var verse:String=["一\n窗\n明\n月","半\n榻\n清\n风","满\n庭\n花\n影"][i]
		_type(self,verse,Vector3(x,2.417,BACK+.251),.177,0.,INK)
		g.box("red",Vector3(.051,.049,.013),Vector3(x+.059,1.858,BACK+.241))
	# Narrow wall shelves and stitched thread-bound folios.
	_solid(Vector3(-2.561,1.916,1.571),Vector3(.288,1.234,1.359))
	for i in range(3):
		var y:float=1.313+i*.466
		g.box("elm",Vector3(.299,.047,1.353),Vector3(-2.558,y,1.571))
		for k in range(9):
			var height:=rng.randf_range(.235,.361)
			var z:=1.041+k*.077
			g.box(["turq","sea","amber","ink"][k%4],Vector3(.211,height,.074),Vector3(-2.595,y+.023+height*.5,z))
			g.box("silk",Vector3(.006,.088,.037),Vector3(-2.701,y+height-.051,z))
			for j in range(3):
				g.box("cream_stone",Vector3(.011,.004,.067),Vector3(-2.702,y+.052+j*.016,z))
		_model("ceramic_vase_04",Vector3(-2.58,y+.024,1.983),.279+.032*i,.69*i)

func _tea_form(g:Geo,p:Vector3,profile:PackedVector2Array)->void:
	# One continuous profile from a thrown foot to the inside lip.
	var tool:=g._tool("white|raw")
	const SEG:=22
	for j in range(1,profile.size()):
		var a:=profile[j-1]
		var b:=profile[j]
		var n:=Vector2(b.y-a.y,a.x-b.x).normalized()
		for i in SEG:
			for k in [0,1,3,0,3,2]:
				var phase:=float(i+int(k)%2)/SEG
				var dir:=Vector3(cos(phase*TAU),0.,sin(phase*TAU))
				var ring:=a if k<2 else b
				tool.set_normal(dir*n.x+Vector3.UP*n.y)
				tool.set_uv(Vector2(phase,ring.y))
				tool.add_vertex(p+dir*ring.x+Vector3.UP*ring.y)

func _window_life(g:Geo)->void:
	# The books end at x=-4.678. A small tea tray sits in the remaining
	# space, turned toward the armchair, clear of the view from the seat.
	var centre:=Vector3(-4.456,1.262,1.862)
	g.box("elm",Vector3(.347,.015,.236),centre+Vector3.UP*.0075)
	for s in [-1.,1.]:
		g.box("frame",Vector3(.347,.023,.011),centre+Vector3(0,.018,.114*s))
		g.box("frame",Vector3(.013,.023,.221),centre+Vector3(.167*s,.018,0))
	for i in 7:g.box("elm",Vector3(.309,.004,.023),centre+Vector3(0,.017,(i-3)*.029))
	var cup:=centre+Vector3(-.062,.019,.008)
	_tea_form(g,cup,PackedVector2Array([Vector2(.031,0.),Vector2(.036,.007),Vector2(.052,.009),Vector2(.075,.023),Vector2(.075,.026),Vector2(.05,.014),Vector2(.031,.012),Vector2(0.,.012)]))
	_tea_form(g,cup,PackedVector2Array([Vector2(.026,.012),Vector2(.028,.023),Vector2(.039,.032),Vector2(.051,.051),Vector2(.06,.082),Vector2(.064,.09),Vector2(.061,.091),Vector2(.055,.082),Vector2(.047,.053),Vector2(.035,.037),Vector2(.0,.03)]))
	g.torus("sea",.063,.0017,cup+Vector3.UP*.089,Basis.IDENTITY,22,5)
	g.torus("sea",.073,.0016,cup+Vector3.UP*.024,Basis.IDENTITY,22,5)
	g.cyl("amber",.053,.052,.003,cup+Vector3.UP*.072,20)
	# The lid is resting off centre, with a visible crescent of tea.
	var lid:=cup+Vector3(-.014,.088,.007)
	g.push_tr(lid,.0,.061,-.158)
	g.cyl("white",.034,.058,.011,Vector3.ZERO,24)
	g.cyl("white",.013,.034,.007,Vector3.UP*.011,20)
	g.cyl("white",.019,.01,.014,Vector3.UP*.018,18)
	g.torus("sea",.017,.0015,Vector3.UP*.032,Basis.IDENTITY,17,5)
	g.torus("sea",.053,.0013,Vector3.UP*.003,Basis.IDENTITY,22,5)
	g.pop()
	var tiny:=centre+Vector3(.083,.019,-.021)
	_tea_form(g,tiny,PackedVector2Array([Vector2(.019,0.),Vector2(.019,.006),Vector2(.028,.013),Vector2(.036,.031),Vector2(.039,.046),Vector2(.036,.048),Vector2(.033,.032),Vector2(.025,.016),Vector2(.0,.011)]))
	g.torus("sea",.038,.0015,tiny+Vector3.UP*.046,Basis.IDENTITY,18,5)
	g.cyl("amber",.032,.029,.003,tiny+Vector3.UP*.029,18)
	# In the eastern vase a few curved stems of dried grass reach toward
	# the light. The sweep stays inside z=2.20 even with the blinds down.
	var neck:=Vector3(5.331,1.617,1.951)
	for j in 7:
		var angle:=j*2.39996
		var wind:=Vector3(.168*cos(angle),0.,.105*sin(angle))
		var length:=.237+.119*sin(angle*1.76)+.026*j
		var lower:=neck+wind*.037
		for k in range(1,6):
			var t:=k*.20
			var end:=neck+wind*(.037+t*t)+Vector3.UP*(length*t)+Vector3.RIGHT*.043*t
			g.cyl_between("amber",lower,end,.0026,5)
			lower=end
		var tip:=lower+Vector3.UP*.11+wind*.329
		g.cyl_between("flax",lower,tip,.0031,6)
		for k in range(10):
			var p:=lower.lerp(tip,k*.093)
			var outward:=Vector3(.018*sin(k*2.391),.034,.017*cos(k*2.391))
			g.cyl_between("flax",p,p+outward,.0031,5)
			g.cyl_between("flax",p+outward,p+outward*1.44,.0014,4)
	# Inside catches sit on the existing crossbars, behind the blind.
	for x in [-5.552,-3.407,3.407,5.552]:
		var latch:=Vector3(x,1.384,FRONT-.078)
		g.box("iron",Vector3(.044,.054,.017),latch)
		g.cyl_between("brass",latch,latch+Vector3.FORWARD*.027,.012,10)
		g.cyl_between("brass",latch+Vector3.FORWARD*.023,latch+Vector3(.064,.008,-.023),.007,8)
		g.box("iron",Vector3(.012,.024,.029),latch+Vector3(.052,.009,-.016))

func _curtain(g:Geo,x:float,s:float)->void:
	# The cloth is gathered around the original tie, with tension folds
	# above the cord and a looser flare below it.
	var weave:=[]
	for i in 25:
		var t:=i/24.
		var u:=t if s<0. else 1.-t
		var edge:=[]
		for j in 17:
			var k:=(j-10)/10.
			var drop:=k if k<0. else k/.6
			var flare:=smoothstep(.0,1.,absf(drop))
			var span:=lerpf(.085,.424 if k<0. else .237,flare)
			var centre:=lerpf(.064,.211 if k<0. else .106,flare)
			var x1:=x-s*(centre+span*(u-.5)+.021*sin(PI*drop))
			var y1:=1.701-drop*(1.098 if k<0. else .681)
			var fold:=sin(TAU*u*4.07+.23*drop+.37*s)+.22*sin(TAU*u*7.+drop)
			var z1:=-1.192+(.014+.029*flare)*fold+.027*sin(absf(drop)*PI)
			edge.append(Vector3(x1,y1,z1))
		weave.append(edge)
	Cloth.sew(g,weave,"damask")
	for flank in [0,24]:
		for j in 16:
			g.cyl_between("sash",weave[flank][j],weave[flank][j+1],.0038,5)

func _bedroom(g:Geo)->void:
	# Heated brick bed, woven reed mat, rolled edge, quilt and indigo tie-backs.
	g.box("kiln",Vector3(3.717,.555,2.081),Vector3(4.572,.606,-2.155))
	g.box("beam",Vector3(3.762,.093,2.112),Vector3(4.572,.933,-2.144))
	g.box("rush",Vector3(3.69,.031,2.071),Vector3(4.577,.991,-2.146))
	_solid(Vector3(4.57,.714,-2.149),Vector3(3.769,.783,2.112))
	for s in [-1.,1.]:
		var x:float=4.569+s*1.804
		g.box("stile",Vector3(.094,1.928,.104),Vector3(x,1.964,-1.157))
		g.box("brass",Vector3(.111,.039,.118),Vector3(x,1.152,-1.157))
		g.box("pine",Vector3(.117,.373,2.023),Vector3(x,1.19,-2.146))
		g.box("beam",Vector3(.121,.084,2.024),Vector3(x,1.418,-2.151))
		g.box("frame",Vector3(.113,.113,2.109),Vector3(x,2.889,-2.165))
		g.box("beam",Vector3(.105,.064,2.038),Vector3(x,2.521,-2.167))
		for k in range(13):
			var z:=.151*k-3.053
			g.box("frame",Vector3(.087,.319,.041),Vector3(x,2.679,z))
			g.box("brass",Vector3(.091,.058,.056),Vector3(x,2.674,z))
		_curtain(g,x,s)
		g.cyl("brass",.074,.074,.068,Vector3(x-.064*s,1.676,-1.194),16)
		g.cyl_between("flax",Vector3(x-.08*s,1.698,-1.129),Vector3(x-.15*s,1.397,-1.119),.008,8)
		g.cyl("flax",.027,.041,.121,Vector3(x-.15*s,1.304,-1.119),13)
		_solid(Vector3(x,1.763,-1.159),Vector3(.139,2.146,.177))
	g.box("beam",Vector3(3.772,.146,.184),Vector3(4.571,2.898,-1.183))
	g.box("damask",Vector3(3.555,.297,.06),Vector3(4.569,2.706,-1.209))
	g.box("flax",Vector3(3.553,.019,.069),Vector3(4.569,2.589,-1.206))
	for i in range(-9,10):
		var x:=4.569+i*.173
		g.box("flax",Vector3(.074,.074,.014),Vector3(x,2.693,-1.168),0.,0.,PI*.25)
		g.box("sash",Vector3(.056,.056,.018),Vector3(x,2.693,-1.161),0.,0.,PI*.25)
		g.cyl("flax",.009,.011,.094,Vector3(x,2.493,-1.195),8)
		g.sphere("jade",.016,Vector3(x,2.493,-1.195),1.21,9,5)
	g.box("pine",Vector3(3.603,.726,.079),Vector3(4.575,1.421,-3.131))
	g.box("lime",Vector3(3.356,.913,.051),Vector3(4.575,2.319,-3.154))
	g.box("frame",Vector3(1.41,.731,.046),Vector3(4.575,2.287,-3.113))
	g.card("shanshui",Vector3(4.575,2.287,-3.087),Vector3.RIGHT,Vector3.UP,.66,.326)
	_quilt(g)
	_model("farm_throw_pillows_01",Vector3(5.947,1.024,-2.21),.469,PI*.5)
	_model("farm_wicker_basket_02",Vector3(3.153,1.012,-2.711),.311,.286)
	_model("chinese_stool",Vector3(4.584,F,-.772),.389,-.103)
	_solid(Vector3(4.584,.534,-.772),Vector3(.42,.418,.434))
	_rug(g,Vector3(4.527,F+.007,-.032),2.565,1.722)
	_model("farm_chinese_cabinet",Vector3(6.209,F,.481),2.633,-PI*.5)
	_shelf_objects(g,Vector3(6.209,F,.481),-PI*.5,2.633,true)
	_solid(Vector3(6.199,1.636,.481),Vector3(.564,2.631,1.27))
	for i in 4:
		g.box("gingham" if i%2 else "turq",Vector3(.249,.071,.502),Vector3(6.209,.664+i*.072,.492))
	_model("farm_chinese_commode",Vector3(4.609,F,1.918),.912,PI)
	_solid(Vector3(4.611,.784,1.92),Vector3(2.033,.913,.539))
	_model("farm_wooden_lantern_01",Vector3(3.896,1.249,1.872),.592,-.447)
	_model("farm_wicker_basket_02",Vector3(4.662,1.249,1.881),.199,-.125)
	_model("antique_ceramic_vase_01",Vector3(5.331,1.249,1.951),.381,-.839)
	_light(Vector3(3.863,1.537,1.698),1.686,.717,"ffbb72")
	_model("potted_plant_04",Vector3(3.021,F,1.694),1.065,-.489)
	_solid(Vector3(3.021,F+.249,1.694),Vector3(.349,.498,.346))
	# Two independently aligned bamboo rolls joined to one cord.
	for x in [3.412,5.551]:
		var n:=Node3D.new()
		add_child(n)
		n.position=Vector3(x,2.999,2.293)
		var bg:=Geo.new(m)
		bg.box("rush",Vector3(1.976,1.778,.019),Vector3(0,-.887,0))
		for i in range(49):bg.box("elm",Vector3(1.982,.007,.025),Vector3(0,-.037*i,0))
		for dx in [-.634,.634]:bg.box("flax",Vector3(.026,1.772,.032),Vector3(dx,-.887,0))
		bg.cyl_between("beam",Vector3(-1.021,-1.789,0),Vector3(1.021,-1.789,0),.036,12)
		_batch(bg,"Shade",38.,n)
		shades.append(n)
		n.scale.y=.104
	g.cyl("flax",.005,.005,1.259,Vector3(3.042,1.733,2.213),8)
	g.sphere("brass",.029,Vector3(3.042,1.717,2.213),1.467)

func _quilt(g:Geo)->void:
	# A curved cotton cover, folded back at the pillow end. The angular folds
	# follow the two raised bolsters instead of cutting straight through them.
	g.box("sash",Vector3(2.193,.051,1.273),Vector3(4.497,1.036,-2.032))
	var top:=[]
	for i in range(51):
		var t:=i/50.
		var row:=[]
		for j in range(37):
			var u:=j/36.
			var x:=lerpf(3.226,5.674,t)+.012*cos(19.*u+11.*t)
			var z:=lerpf(-2.836,-1.247,u)+.016*sin(13.*t+19.*u)
			var y:=1.155+.029*sin(t*13.+u*27.)*sin(u*3.1)+.018*sin(t*27.+u*6.)
			y+=.024*cos(u*13.+t*.12)+.062*sin(PI*u)
			y+=.061*smoothstep(.741,.859,t)
			y=lerpf(1.011,y,smoothstep(0.,.087,minf(u,1.-u))*smoothstep(0.,.061,t))
			row.append(Vector3(x,y,z))
		top.append(row)
	var trim:={42:"flax"}
	for i in range(43,50):trim[i]="gingham"
	Cloth.sew(g,top,"damask",trim)
	for j in range(36):
		var a:Vector3=top[50][j]
		var b:Vector3=top[50][j+1]
		g.quad("gingham",a,b,Vector3(b.x,1.012,b.z),Vector3(a.x,1.012,a.z))

func _hearth(g:Geo)->void:
	# Cast iron stove with a perforated brass draught control and a flue.
	var base:=Vector3(STOVE.x,F,STOVE.z)
	var yaw:=PI*.738
	var flux:=Basis(Vector3.UP,yaw)
	g.push_tr(base,yaw)
	g.box("blue_stone",Vector3(.836,.041,.884),Vector3(0,.021,0))
	g.box("iron",Vector3(.638,.058,.566),Vector3(0,.154,0))
	for a in [-1.,1.]:
		for b in [-1.,1.]:
			g.cyl("iron",.032,.047,.109,Vector3(a*.239,.031,b*.211),11)
	g.box("iron",Vector3(.581,.192,.533),Vector3(0,.261,0))
	g.box("char",Vector3(.486,.338,.464),Vector3(0,.521,-.014))
	g.box("ash",Vector3(.438,.267,.034),Vector3(0,.264,.276))
	for i in range(-4,5):
		g.box("ink",Vector3(.016,.063,.039),Vector3(.041*i,.245,.285))
	g.cyl_between("brass",Vector3(0,.296,.298),Vector3(0,.296,.349),.021,12)
	for s in [-1.,1.]:
		g.box("iron",Vector3(.089,.372,.537),Vector3(s*.246,.536,0))
		g.cyl("brass",.018,.018,.348,Vector3(s*.252,.364,.267),11)
		g.box("iron",Vector3(.627,.059,.575),Vector3(0,.526+.186*s,0))
		g.box("brass",Vector3(.632,.012,.577),Vector3(0,.529+.186*s,0))
	for i in range(-3,4):
		g.cyl("iron",.011,.011,.316,Vector3(i*.058,.371,.271),8)
	g.cyl("iron",.211,.209,.024,Vector3(0,.74,.055),32)
	g.cyl("brass",.094,.117,.132,Vector3(0,.776,.056),23)
	g.blob("copper",Vector3(0,.838,.061),Vector3(.147,.092,.139),24,11)
	g.cyl("brass",.072,.103,.032,Vector3(0,.923,.065),24)
	g.sphere("ink",.023,Vector3(0,.972,.069),1.141)
	g.cyl_between("copper",Vector3(.1,.832,.06),Vector3(.201,.847,.061),.041,17)
	g.cyl_between("brass",Vector3(.195,.844,.061),Vector3(.244,.963,.061),.025,17)
	g.torus("iron",.129,.011,Vector3(0.,.919,.071),Basis(Vector3.RIGHT,PI*.5),36,9)
	g.cyl("iron",.062,.072,3.933,Vector3(0,.732,-.176),16)
	for y in [.799,1.425,2.367,3.033,3.967]:g.cyl("brass",.079,.079,.032,Vector3(0,y,-.176),17)
	g.pop()
	var chimney:=base+flux*Vector3(0,4.238,-.176)
	g.box("kiln",Vector3(.542,1.324,.528),chimney+Vector3.UP*.602)
	g.box("crest",Vector3(.626,.092,.611),chimney+Vector3.UP*1.246)
	g.cyl("iron",.14,.147,.337,chimney+Vector3.UP*1.29,17)
	for i in 3:
		var a:=i*TAU/3.
		g.cyl("iron",.013,.013,.233,chimney+Vector3(.12*cos(a),1.58,.12*sin(a)),8)
	g.cyl("iron",.036,.223,.103,chimney+Vector3.UP*1.781,18)
	fire=Node3D.new()
	fire.position=base
	fire.rotation.y=yaw
	add_child(fire)
	var flames:=Geo.new(m)
	for i in range(3):
		flames.card("flame",Vector3(0,.521,.242-.045*i),Vector3.RIGHT,Vector3.UP,.207,.151)
	for i in range(7):
		flames.blob("coals",Vector3((i-3)*.054,.387,.218+sin(i)*.021),Vector3(.053,.023,.037),8,5)
	_batch(flames,"Brazier",27.,fire,false)
	_vapour(fire,Vector3(.244,1.175,.061),Vector2(.296,.439),16.)
	_vapour(fire,Vector3(0.,7.69,-.176),Vector2(1.913,3.358),88.)
	fire.hide()
	_solid(base+Vector3.UP*.454,Vector3(.761,.924,.757))
	ash_lamp=_light(base+flux*Vector3(0,.582,.35),2.87,0.,"ff8d3d",false)
	hearth.position=base+flux*Vector3(0,.619,.215)
	hearth.bus=&"Indoor"
	hearth.max_distance=8.
	hearth.unit_size=1.855
	hearth.volume_db=-18.
	hearth.stream=h.acoustics.bank.fire.duplicate()
	hearth.stream.loop=true
	add_child(hearth)

func _board(g:Geo)->void:
	var pt:=Vector3(BOARD.x,F,BOARD.z)
	_model("chinese_tea_table",pt,.532)
	_solid(pt+Vector3.UP*.264,Vector3(.948,.537,.872))
	var t:=BOARD.y
	g.box("elm",Vector3(.605,.074,.646),Vector3(pt.x,t-.039,pt.z))
	for i in range(-9,10):
		g.box("ink",Vector3(.0017,.002,.59),BOARD+Vector3(i*.03,0.,0))
		g.box("ink",Vector3(.541,.002,.0017),BOARD+Vector3(0.,0.,i*.03275))
	for x in [-6.,0.,6.]:
		for z in [-6.,0.,6.]:
			g.cyl("ink",.0047,.0047,.0025,BOARD+Vector3(x*.03,0.,z*.03275),12)
	for s in [-1.,1.]:
		var p:=Vector3(.36*s+pt.x,t-.075,pt.z+s*.119)
		g.blob("lacquer",p+Vector3.UP*.047,Vector3(.081,.061,.076),16,8)
		g.cyl("lacquer",.081,.079,.019,p+Vector3.UP*.086,18)
		g.cyl("char",.073,.073,.005,p+Vector3.UP*.104,18)
		for i in range(21):
			var a:=i*2.397
			var r:=sqrt(float(i))*.013
			g.blob("black" if s<0. else "white",p+Vector3(r*cos(a),.111+rng.randf_range(.0,.009),r*sin(a)),Vector3(.014,.007,.014),8,4)
	for set_ in [["black",[-6,-7],[-4,-6],[6,-6],[5,-5],[2,-4],[-1,4],[-3,4],[-4,5],[3,5],[4,6],[4,7],[-4,-1],[-2,1],[-1,0],[0,-1],[1,1]],["white",[-5,-7],[-3,-7],[-1,-7],[6,-5],[4,-6],[3,-4],[-6,6],[-5,5],[-4,4],[-2,5],[5,6],[5,5],[5,3],[3,2],[2,1],[-1,3]]]:
		for j in range(1,set_.size()):
			var q:Array=set_[j]
			g.blob(set_[0],BOARD+Vector3(q[0]*.03,.0075,q[1]*.03275),Vector3(.014,.007,.014),12,6)
	# Black's final liberty is filled and the surrounded pair is removed.
	for pair in [["white",0,0],["white",0,1],["black",1,0],["black",-1,1],["black",0,2]]:
		var n:=Node3D.new()
		n.position=BOARD+Vector3(pair[1]*.03,.0075,pair[2]*.03275)
		add_child(n)
		var one:=Geo.new(m)
		one.blob(pair[0],Vector3.ZERO,Vector3(.014,.007,.014),16,8)
		_batch(one,"Stone",17.,n)
		n.visible=stones.size()<2
		stones.append(n)

func _register()->void:
	h.zone("farm_room",AABB(o+Vector3(-W,-.08,BACK),Vector3(W*2.,4.14,FRONT-BACK+.066)))
	h.zone("farm_porch",AABB(o+Vector3(-W,-.078,FRONT+.066),Vector3(W*2.,3.598,1.454)))
	h.action("farm_door",o+DOOR,2.61,"推开堂屋木门",_door)
	_register_in("farm_heat",STOVE,1.818,"点起暖炉",_burn,0)
	_register_in("farm_bell",Vector3(2.067,2.14,-1.514),1.735,"轻敲铜管风铃",_chime,0)
	_register_in("farm_lights",NIGHT,1.72,"熄灭屋里的灯",_switch,0)
	_register_in("farm_board",BOARD,1.856,"执黑落子，围住两颗白棋",_play,0)
	_register_in("farm_brush",PAINT,1.925,"提笔画一卷西山",_paint,-1)
	_register_in("farm_seat",Vector3(-3.473,1.026,1.349),1.737,"坐在西窗前",_seat,-1)
	_register_in("farm_scroll",Vector3(-4.812,.89,-.111),1.432,"翻开窗下的旧手札",_read,-1)
	_register_in("farm_sleep",BED,2.081,"在炕上休息至清晨",_rest,1)
	_register_in("farm_cabinet",CABINET,1.628,"打开立柜",_cabinet,1)
	_register_in("farm_blind",Vector3(3.042,1.715,2.213),1.698,"落下东窗竹帘",_blind,1)
	drowse=ColorRect.new()
	drowse.color=Color("131610")
	drowse.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	drowse.mouse_filter=Control.MOUSE_FILTER_IGNORE
	h.ui.add_child(drowse)
	drowse.hide()

func _register_in(id:String,pt:Vector3,reach:float,description:String,action:Callable,room:int)->void:
	h.action(id,o+pt,reach,description,action)
	room_checks[id]=room

func _update_room()->void:
	var local:Vector3=h.player.global_position-o
	var room:=99 if absf(local.x)>9. or local.z>5.5 or local.z< -5.16 else (-1 if local.x< -PART else (1 if local.x>PART else 0))
	if room==_last_room:return
	_last_room=room
	for key in room_checks:h.actions[key].enabled=room_checks[key]==room

func _switch()->String:
	house_lit=not house_lit
	_update_lights()
	h.sound("click",o+NIGHT)
	return ""

func _facade_light(force:=false)->void:
	if not force and h.player.global_position.distance_squared_to(o)>215.*215. and h.player.camera.global_position.distance_squared_to(o)>215.*215.:return
	var world=h.get("world")
	var main=h.get("main")
	var hour:float=main.daylight.hour if main and main.daylight else 14.
	var rain:=1. if world and world.weather==3 else .0
	var dusk:=maxf(1.-smoothstep(5.29,7.71,hour),smoothstep(15.91,18.61,hour))
	var changed:=rain!=_last_wet
	if changed:
		for mat in outdoor_mats:mat.set_shader_parameter("wet",rain)
		_last_wet=rain
	if not force and not changed and absf(_last_glow-dusk)<.003:return
	_last_glow=dusk
	# Switch off the transmitted warm light with the indoor lamps, while
	# leaving the outer paper shades lit at dusk to guide arrivals.
	m.pane.set_shader_parameter("warmth",(.163+.419*dusk+.112*rain) if house_lit else .0)
	m.red_silk.set_shader_parameter("flame",.269+.423*dusk+.074*rain)
	for lamp in porch_lights:lamp.light_energy=.351+.473*dusk+.112*rain

func _update_lights()->void:
	_facade_light(true)
	for l in chamber_lights:l.light_energy=float(l.get_meta("power")) if house_lit else 0.
	m.paper_light.emission_energy_multiplier=.864 if house_lit else 0.
	h.label("farm_lights","熄灭屋里的灯" if house_lit else "点亮屋里的灯")

func _burn()->String:
	stove_on=not stove_on
	if stove_on:fire.show()
	h.sound("fire" if stove_on else "click",o+STOVE)
	h.label("farm_heat","熄灭炉火" if stove_on else "点起暖炉")
	return "炭火渐旺，壶里响起细小的水声。" if stove_on else ""

func _chime()->String:
	if h.ambience.muted:return "按 End 开启声音"
	h.sound("bell",o+bells)
	return "风铃轻响"

func _play()->String:
	if stones_busy:return ""
	if joseki>=3:
		for i in stones.size():stones[i].visible=i<2
		joseki=0
		h.label("farm_board","执黑落子，围住两颗白棋")
		return "棋盘已复原"
	h.sound("click",o+BOARD)
	var piece:=stones[2+joseki]
	piece.show()
	piece.position.y=BOARD.y+.192
	stones_busy=true
	var tw:=create_tween()
	tw.tween_property(piece,"position:y",BOARD.y+.0075,.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(_move_finished)
	joseki+=1
	h.label("farm_board",["","再落一子","最后一气，提子","摆回残局"][joseki])
	return ["","堵住右侧。","还差最后一气。","提走两颗白子。"][joseki]

func _move_finished()->void:
	if joseki>=3:
		for i in 2:stones[i].hide()
		h.sound("click",o+BOARD)
	stones_busy=false

func _cabinet()->String:
	if cabinet_doors.is_empty():return "木柜正在就位，稍候再试"
	if cabinet_motion and cabinet_motion.is_running():return ""
	cabinet_open=not cabinet_open
	h.sound("door",o+CABINET)
	cabinet_motion=create_tween().set_parallel(true)
	for i in cabinet_doors.size():
		var node:=cabinet_doors[i]
		var angle:=(-1.476 if node.position.x<0. else 1.476) if cabinet_open else 0.
		cabinet_motion.tween_property(node,"rotation:y",hinged_cabinet[i]+angle,.661).set_trans(Tween.TRANS_SINE)
	h.label("farm_cabinet","关好立柜" if cabinet_open else "打开立柜")
	return ""

func _blind()->String:
	if shade_tween and shade_tween.is_running():return ""
	h.sound("paper",o+Vector3(3.042,1.715,2.213))
	shade_low=not shade_low
	shade_tween=create_tween().set_parallel(true)
	for item in shades:
		shade_tween.tween_property(item,"scale:y",1. if shade_low else .104,.977).set_trans(Tween.TRANS_SINE)
	h.label("farm_blind","卷起东窗竹帘" if shade_low else "落下东窗竹帘")
	return ""

func _seat()->String:
	h.sit(o+Vector3(-3.487,1.599,1.412),o+Vector3(-7.,1.267,14.))
	return ""

func _read()->String:
	h.sound("paper",o+Vector3(-4.82,.884,-.108))
	h.note("窗下小记","霜降前后\n\n天凉了，把炉筒接好，铜壶里的水添到七分。关上木门，暖气能留到半夜。\n\n西窗光线好。起风的时候，等云影从水面移开再落笔。新磨的松烟墨，画远山记得多添一滴水。\n\n东屋的花被子晒过两日，已经收进立柜里。")
	return ""

func _brush_stow()->void:
	if grip:
		grip.hide()
		sleeve.hide()
	brush.rotation=Vector3(.0,-.093,-PI*.49)
	brush.position=Vector3(-4.646,1.201,-2.187)

func _paint()->String:
	if painting:return ""
	if painted:
		painted=false
		print_stamp.hide()
		ink.set_shader_parameter("reveal",0.)
		h.label("farm_brush","提笔画一卷西山")
		h.sound("paper",o+PAINT)
		return "换上一张素笺"
	painting=true
	h.sound("paper",o+PAINT)
	h.sit(o+PAINT_EYE,o+PAINT)
	h.player.camera.fov=44.
	var tw:=create_tween()
	tw.tween_method(_paint_stroke,.0,1.,4.223)
	tw.tween_callback(_paint_done)
	return "落墨    《西山晴岚》"

func _paint_stroke(t:float)->void:
	brush.rotation=Vector3(.44+.079*sin(t*TAU*5.),.177,-.36+.13*sin(t*TAU*9.))
	brush.position=PAINT+Vector3(.328*sin(t*TAU*3.73),.006+.018*pow(cos(t*TAU*3.73),2.),lerpf(-.157,.153,t))
	_grip_pose(t)
	ink.set_shader_parameter("reveal",t)

func _paint_done()->void:
	painting=false
	painted=true
	_brush_stow()
	print_stamp.show()
	h.label("farm_brush","换一张素笺")
	if h.player.position.distance_to(o)<8.:
		h.sound("click",o+PAINT)
		h.hud.show_toast("画卷已成    E 起身" if h.seated else "画卷已成")

func _rest()->String:
	if snooze and snooze.is_running():return ""
	h.sit(o+Vector3(4.919,1.496,-2.192),o+Vector3(3.718,1.917,2.854))
	h.sound("paper",o+BED)
	drowse.modulate.a=.0
	drowse.show()
	snooze=create_tween()
	snooze.tween_property(drowse,"modulate:a",1.,.651).set_trans(Tween.TRANS_SINE)
	snooze.tween_callback(_sunrise)
	snooze.tween_interval(.122)
	snooze.tween_property(drowse,"modulate:a",.0,.937).set_trans(Tween.TRANS_SINE)
	snooze.tween_callback(drowse.hide)
	return ""

func _sunrise()->void:
	if not h.seated or h.player.camera.global_position.distance_to(o+Vector3(4.919,1.496,-2.192))>.34:return
	h.main.daylight.go_preset(3)
	house_lit=false
	_update_lights()
	h.hud.show_toast("清晨    天边微亮，东窗渐白。    E 起身",3.97)

func _process(delta:float)->void:
	if not _pending.is_empty():_stream()
	_sun_poll-=delta
	if _sun_poll<=.0:
		_sun_poll=.348
		_facade_light()
	_update_room()
	if _last_room==99:
		if hearth.playing:hearth.stop()
		if not stove_on and fuel>.0:
			fuel=.0
			ash_lamp.light_energy=0.
			fire.hide()
		return
	clock+=delta
	if not stove_on and fuel<=.0001:return
	fuel=move_toward(fuel,1. if stove_on else .0,delta*(1.01 if stove_on else .82))
	var pulse:=.89+.132*sin(clock*7.943)+.062*cos(clock*13.91)+.046*sin(clock*27.353)
	m.flame.set_shader_parameter("alive",fuel)
	m.coals.emission_energy_multiplier=2.443*pulse*fuel
	ash_lamp.light_energy=pulse*fuel*1.422
	if fuel<=.0001:fire.hide()
	if fuel>.05 and not h.ambience.muted and not h.ambience.aerial and not h.acoustics.silent:
		if not hearth.playing:hearth.play()
		hearth.volume_linear=maxf(.001,.193*fuel*pulse)
	elif hearth.playing:hearth.stop()


func _brush_grip()->void:
	# Reuse the procedural finger sweep so clothing and proportions match the
	# hands that lift a cup at the lakeside. The wrist stays on the brush.
	var anatomy=h.get_node_or_null("LakeHouse")
	if not anatomy or not anatomy.has_method("_finger"):return
	m["skin"]=anatomy.m.skin
	m["nail"]=anatomy.m.nail
	m["linen"]=anatomy.m.twill
	m["cuff"]=anatomy.m.cuff
	grip=Node3D.new()
	grip.position=Vector3.UP*.124
	brush.add_child(grip)
	sleeve=Node3D.new()
	add_child(sleeve)
	grip.hide()
	sleeve.hide()
	var g:=Geo.new(m)
	g.push_tr(Vector3(.093,.004,.003),.333,.37,.167)
	g.blob("skin",Vector3.ZERO,Vector3(.053,.046,.029),24,16)
	g.pop()
	g.blob("skin",Vector3(.071,.009,.019),Vector3(.034,.029,.023),22,13)
	g.cyl_between("skin",Vector3(.102,-.001,.0),WRIST,.028,20)
	anatomy._finger(g,[Vector3(.066,.029,.002),Vector3(.041,.033,-.015),Vector3(.015,.029,-.024),Vector3(-.005,.021,-.021),Vector3(-.018,.008,-.005)],[.014,.011,.01,.0095,.0089])
	anatomy._finger(g,[Vector3(.068,.01,-.009),Vector3(.047,.012,-.027),Vector3(.014,.005,-.025),Vector3(-.005,-.003,-.019),Vector3(-.016,-.013,-.009)],[.013,.011,.01,.0094,.0086])
	anatomy._finger(g,[Vector3(.061,-.01,-.013),Vector3(.036,-.009,-.028),Vector3(.023,-.014,-.029),Vector3(.016,-.024,-.016),Vector3(.021,-.027,-.002)],[.012,.01,.0098,.0094,.0086])
	anatomy._finger(g,[Vector3(.069,-.024,-.012),Vector3(.046,-.032,-.021),Vector3(.032,-.033,-.019),Vector3(.028,-.034,-.006),Vector3(.032,-.029,.003)],[.011,.0094,.0088,.0078,.0065])
	anatomy._finger(g,[Vector3(.081,.003,.026),Vector3(.058,.014,.028),Vector3(.036,.015,.026),Vector3(.02,.005,.021),Vector3(.004,-.003,.02)],[.017,.015,.012,.011,.01])
	g.push_tr(Vector3(.006,.001,.028),.192,-.312,.208)
	g.blob("nail",Vector3.ZERO,Vector3(.008,.006,.0015),15,7)
	g.pop()
	g.push_tr(Vector3(-.017,.012,-.004),-.935,.4,.07)
	g.blob("nail",Vector3.ZERO,Vector3(.006,.005,.0014),14,7)
	g.pop()
	_batch(g,"BrushHand",5.,grip)
	g.cyl("cuff",.072,.037,1.,Vector3.ZERO,22)
	g.cyl("linen",.042,.036,.119,Vector3.ZERO,22)
	for i in 8:
		var r:=.037+.00068*i
		g.cyl("cuff",r,r,.004,Vector3.UP*(.011+i*.0126),19)
	g.cyl("linen",.049,.044,.029,Vector3.UP*.112,21)
	g.cyl("cuff",.047,.049,.038,Vector3.UP*.144,21)
	_batch(g,"BrushCuff",5.,sleeve)

func _grip_pose(t:float)->void:
	if not grip:return
	var camera:Camera3D=h.player.camera
	var on_page:bool=h.seated and camera.global_position.distance_squared_to(o+PAINT_EYE)<.07
	grip.visible=on_page and t>.001 and t<.999
	sleeve.visible=grip.visible
	if not on_page:return
	var forearm:=brush.transform*(grip.transform*WRIST)
	var elbow:=PAINT_EYE+Vector3(.359,-.446,.254)
	var arm_axis:=elbow-forearm
	var rotation:=Basis(Quaternion(Vector3.UP,arm_axis.normalized()))
	sleeve.transform=Transform3D(rotation*Basis.from_scale(Vector3(1.,arm_axis.length(),1.)),forearm)

func _contact()->void:
	var geom:=Geo.new(m)
	for pair in [["umber",.493],["fade",.317]]:
		var shadow:=ShaderMaterial.new()
		shadow.shader=preload("res://shaders/lake_shadow.gdshader")
		shadow.set_shader_parameter("density",pair[1])
		m[pair[0]]=shadow
	# Carpet pile is 14 mm high and the porch sits flush with the floor.
	for rec in [
			[0.,-1.061,1.04,.96],[.0,-2.823,1.733,.592],
			[-1.617,-2.064,.721,.678],[1.617,-2.064,.721,.678],
			[-1.718,1.411,.712,.694],[1.762,1.451,.582,.543],
			[-4.44,-2.334,1.553,.547],[-5.994,-2.807,.963,.567],
			[-5.192,1.943,1.415,.599],[-3.49,1.337,.6,.574],
			[-4.763,-.088,.767,.779],[-5.942,-.184,.794,1.62],
			[4.586,-.733,.506,.534],[6.193,.481,.549,.9],
			[4.588,-1.141,2.567,.624],[4.63,1.881,1.437,.622],
			[3.021,1.699,.531,.54]]:
		geom.card("umber",Vector3(rec[0],F+.021,rec[1]),Vector3.RIGHT,Vector3.FORWARD,rec[2],rec[3])
	for s in [-1.,1.]:
		var mat:="fade"
		for x in [2.34,6.49]:
			geom.card("umber",Vector3(s*x,F+.006,3.323),Vector3.RIGHT,Vector3.FORWARD,.512,.28)
		geom.card(mat,Vector3(s*4.433,F+.007,3.158),Vector3.RIGHT,Vector3.FORWARD,1.681,.437)
		for x in [3.426,5.486]:
			geom.card("umber",Vector3(s*x,F+.006,3.158),Vector3.RIGHT,Vector3.FORWARD,.341,.371)
		geom.card("umber",Vector3(5.91*s,F+.007,3.173),Vector3.RIGHT,Vector3.FORWARD,.421,.397)
		geom.card(mat,Vector3(s*1.229,.013,4.313),Vector3.RIGHT,Vector3.FORWARD,.316,.317)
		geom.card(mat,Vector3(s*2.208,F+.02,-2.06),Vector3.RIGHT,Vector3.FORWARD,.424,1.186)
		geom.card(mat,Vector3(s*4.46,F+.006,-3.173),Vector3.RIGHT,Vector3.FORWARD,2.586,.768)
	for item in [[-.696,1.172,-2.87,.173],[.717,1.173,-2.88,.134],[0.,1.173,-2.801,.264],[-5.209,1.154,-2.37,.183],[-3.723,1.172,-2.47,.133]]:
		geom.card("umber",Vector3(item[0],item[1],item[2]),Vector3.RIGHT,Vector3.FORWARD,item[3],item[3]*.79)
	# Shade the objects on the commodes, the china tray and its two cups.
	for s in [-1.,1.]:
		geom.card("umber",Vector3(s*1.792,F+.019,-2.879),Vector3.RIGHT,Vector3.FORWARD,.342,.27)
	for item in [[-5.796,1.265,1.869,.248,.208],[-4.963,1.265,1.899,.375,.148],[-4.456,1.265,1.862,.236,.16],[-4.518,1.283,1.87,.104,.091],[-4.373,1.283,1.841,.061,.06],[3.896,1.252,1.872,.221,.19],[4.662,1.252,1.881,.246,.146],[5.331,1.252,1.951,.146,.129]]:
		geom.card("umber",Vector3(item[0],item[1],item[2]),Vector3.RIGHT,Vector3.FORWARD,item[3],item[4])
	_batch(geom,"RoomContact",23.,self,false)

func _shelf_objects(g:Geo,origin:Vector3,yaw:float,total:float,east:bool)->void:
	# Heights measured from the horizontal surfaces of the carved cabinet.
	var ratio:=total/2.872
	var at:=Transform3D(Basis(Vector3.UP,yaw),origin)
	var top:=ratio*2.15
	var low:=ratio*1.493
	var half:=.512*ratio
	g.push(at)
	for i in 11:
		var x:float=-half+.034+i*.048
		var y:float=low
		var high:float=.303+.076*cos(i*.689)
		var v:float=rng.randf_range(-.021,.031)
		var mat:String=["sea","turq","ink","sash","amber","beam"][(i+int(east)*3)%6]
		g.box(mat,Vector3(.046,high,.217),Vector3(x,y+high*.5,v))
		g.box("parch",Vector3(.023,.159,.005),Vector3(x,y+high-.106,v+.11))
		for j in 5:
			g.box("ink",Vector3(.012,.009,.006),Vector3(x,y+high-.06-j*.019,v+.11))
		for j in 2:g.box("flax",Vector3(.044,.007,.009),Vector3(x,y+.048+j*.022,v+.107))
	for i in 5:
		var x:=.249+.04*cos(i*1.79)
		var y:=low+.036+i*.071
		g.box("silk" if i%2 else "gingham",Vector3(.258,.069,.213),Vector3(x,y,-.014))
		g.box("flax",Vector3(.021,.073,.221),Vector3(x+.078,y,-.014))
	# A tied bundle of rolled scrolls tucked into the upper shelf.
	for i in range(6):
		var x:float=-.357+(i%3)*.092
		var y:float=top+.058+(i/3)*.097
		g.cyl_between("elm",Vector3(x,y,-.185),Vector3(x,y,.141),.029,13)
		g.cyl_between("parch",Vector3(x,y,-.151),Vector3(x,y,.136),.048,17)
		g.cyl_between("sash",Vector3(x,y,.017),Vector3(x,y,.043),.05,14)
	g.pop()
	if east:
		_model("antique_ceramic_vase_01",at*Vector3(.217,top,.0),.464,yaw+.166)
	else:
		_model("brass_vase_03",at*Vector3(.081,top,.0),.346,yaw+.174)
		_model("ceramic_vase_04",at*Vector3(.312,top,.0),.419,yaw-.164)

func _vapour(parent:Node3D,point:Vector3,size:Vector2,reach:float)->void:
	var mesh:=QuadMesh.new()
	mesh.size=size
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/lake_vapour.gdshader")
	mesh.material=mat
	var plume:=MeshInstance3D.new()
	plume.mesh=mesh
	plume.position=point
	plume.extra_cull_margin=size.x
	plume.visibility_range_end=reach
	plume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(plume)

