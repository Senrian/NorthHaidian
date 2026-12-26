extends Node3D
## The south edge of the summit plateau, clear of both real hiking splines.
const O:=Vector3(-1548.8,110.,-84.55)
const F:=.125
const FRONT:=-2.55
const W:=3.83
const BACK:=2.55
const BENCH:=Vector3(-2.42,.0,-3.76)
const NAMES:=["铺设木地台","立起木柱与屋架","装上屋面和格窗","布置摄影工作室","换一套室内木色"]
const PLATES:=[21,14,24,17,23]
const PLATE_NAMES:=["望京楼晨光","玉河的芦苇","西峰晚照","二校门前的雨","长城入秋"]
const MOODS:=["原木","胡桃木","青灰"]
const PATH:="user://studio.cfg"
var h
var m:Dictionary={}
var steps:Array[Node3D]=[]
var shapes:Dictionary={}
var progress:=0
var current:=0
var variant:=0
var busy:=false
var shutter:=false
var indoor_light:=true
var screen:MeshInstance3D
var print_mat:=StandardMaterial3D.new()
var caption:Label3D
var house_lamps:Array[Light3D]=[]
var doors:Array[Node3D]=[]
var entry:StaticBody3D
var setup_sign:Label3D
var tape:=AudioStreamPlayer3D.new()
var track_on:=false
var vol:=0.
var _test:=false
var _glow:StandardMaterial3D
var _glass:StandardMaterial3D
var _last_print:Texture2D
var _frosted:StandardMaterial3D
var _shade:Node3D
var _blind:=false
var _trees:=RandomNumberGenerator.new()
var _assets:Dictionary={}
var beam:OmniLight3D
var spools:Array[Node3D]=[]
var slide_clock:=0.
var slide_index:=0
var saved_index:=0
var showing:=false
var lens:=0
const SIGHTS:=[
	["望京楼远眺",Vector3(-1551.99,120.665,-102.74),Vector3(-720.,12.,-145.),42.],
	["山顶观景台",Vector3(-1534.25,111.78,-94.),Vector3(-723.,53.,-205.),43.],
	["照相馆东窗",O+Vector3(2.73,1.557,-.976),O+Vector3(632.,-15.,327.),48.],
]

static func install(hub)->void:
	var n:=new()
	n.position=O
	n.h=hub
	n.name="HillStudio"
	hub.hand=n
	hub.add_child(n)
	n._build()

func _palette()->void:
	m=h.mats.d.duplicate()
	for row in [["cedar","japanese_cedar_planks",.52,"dcb68d"],["floor","old_wooden_floor_02",.39,"ead0a8"],["hard","dark_wood",.72,"f5dfc6"],["pine","kitchen_wood",.76,"c69a72"],["oak","rough_wood",.74,"a07e5e"]]:
		var a:=StandardMaterial3D.new()
		var stem:String="res://assets/surface/life_"+row[1]
		a.albedo_texture=load(stem+"_Diffuse.jpg")
		a.normal_enabled=true
		a.normal_texture=load(stem+"_nor_gl.jpg")
		a.normal_scale=.65
		a.roughness_texture=load(stem+"_Rough.jpg")
		a.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
		a.uv1_triplanar=true
		a.uv1_scale=Vector3.ONE*float(row[2])
		a.albedo_color=Color(row[3])
		a.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m[row[0]]=a
	for row in [["cast","273130",.47,.72],["zinc","4b5859",.5,.61],["felt","324846",.95,0.],["copper","bd844f",.3,.74],["brass","d8b776",.23,.75],["parchment","e0ceb2",.92,0.],["lid","232325",.4,.38],["clay","874935",.91,0.],["leaf","47532a",.83,0.],["lumen","fff3d5",.36,0.],["rope","a78c60",.91,0.]]:
		var a:=StandardMaterial3D.new()
		a.albedo_color=Color(row[1])
		a.roughness=row[2]
		a.metallic=row[3]
		m[row[0]]=a
	_glow=m.lumen
	_glow.emission_enabled=true
	_glow.emission=Color("ffd795")
	_glow.emission_energy_multiplier=2.4
	_glass=StandardMaterial3D.new()
	_glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass.albedo_color=Color(.76,.902,.907,.094)
	_glass.roughness=.09
	_glass.metallic=.11
	_glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	m["studio_glass"]=_glass
	_frosted=_glass.duplicate()
	_frosted.albedo_color=Color(.767,.841,.793,.29)
	_frosted.roughness=.37
	m["studio_diffuser"]=_frosted
	var textile:=ShaderMaterial.new()
	textile.shader=preload("res://scripts/wool.gdshader")
	m["wool"]=textile

func _label(parent:Node3D,txt:String,pt:Vector3,size:float,rot:=PI,tint:=Color("ffe8b7"))->Label3D:
	return h.world._label(parent,txt,pt,size,tint,"serif_bold",rot)

func _box(body:Node3D,center:Vector3,s:Vector3,angle:=0.)->StaticBody3D:
	var b:=StaticBody3D.new()
	b.position=center
	b.rotation.y=angle
	body.add_child(b)
	var hull:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=s
	hull.shape=box
	b.add_child(hull)
	if not shapes.has(body):shapes[body]=[]
	shapes[body].append(b)
	return b

func _merge(g:Geo,parent:Node3D,title:String,reach:=134.)->MeshInstance3D:
	var batch:=g.commit(parent,title)
	batch.visibility_range_end=reach
	batch.visibility_range_end_margin=reach*.12
	return batch

func _light(parent:Node3D,point:Vector3,size:float,power:float,col:String,inside:=true)->OmniLight3D:
	var l:=OmniLight3D.new()
	l.position=point
	l.light_color=Color(col)
	l.light_energy=power
	l.omni_range=size
	l.omni_attenuation=1.52
	l.distance_fade_enabled=true
	l.distance_fade_begin=28.
	l.distance_fade_length=13.
	parent.add_child(l)
	if inside:
		l.set_meta("power",power)
		house_lamps.append(l)
	return l

func _asset(parent:Node3D,key:String,base:Vector3,high:float,yaw:=0.,only:=-1)->Node3D:
	if not _assets.has(key):_assets[key]=load("res://assets/furniture/"+key+".glb")
	var source:Node3D=_assets[key].instantiate()
	var n:=Node3D.new()
	n.name=key
	parent.add_child(n,true)
	n.add_child(source)
	if only>=0:
		var parts:=source.find_children("*","MeshInstance3D",true,false)
		for i in parts.size():
			if i!=only:parts[i].free()
	var bounds:=AABB()
	var found:=false
	for mi in source.find_children("*","MeshInstance3D",true,false):
		var xf:Transform3D=n.global_transform.affine_inverse()*mi.global_transform
		var box:AABB=xf*mi.mesh.get_aabb()
		bounds=bounds.merge(box) if found else box
		found=true
		mi.visibility_range_end=35. if high<.6 else 72.
		mi.visibility_range_end_margin=6.
	var c:=bounds.get_center()
	c.y=bounds.position.y
	source.position-=c
	n.position=base
	n.rotation.y=yaw
	n.scale=Vector3.ONE*high/maxf(bounds.size.y,.001)
	return n

func _build()->void:
	_palette()
	_trees.seed=5911
	_test=h.main._shot_mode or h.main._selftest
	var saved:=ConfigFile.new()
	if not _test and FileAccess.file_exists(PATH) and saved.load(PATH)==OK:
		progress=clampi(int(saved.get_value("home","built",0)),0,4)
		current=clampi(int(saved.get_value("home","frame",0)),0,PLATES.size())
		variant=clampi(int(saved.get_value("home","wood",0)),0,2)
		indoor_light=saved.get_value("home","lamps",true)
	if _test and OS.get_cmdline_user_args().has("--finished"):progress=4
	for i in 5:
		var block:=Node3D.new()
		block.name=["Workshop","Platform","Beams","Walls","Furnishing"][i]
		add_child(block)
		steps.append(block)
	_bench()
	_platform()
	_frame()
	_cladding()
	_interior()
	_configure()
	h.add_stop("hut_studio","百望山 · 林间照相馆",O+Vector3(-2.15,.035,-5.91),O+BENCH+Vector3.UP*1.17,"望京楼南侧有张木工台。在台前按 E 逐步搭起照相馆。进屋试试相机、磁带机和照片墙。")
	h.action("hut_build",O+BENCH+Vector3(0,.98,-.27),1.97,NAMES[progress],_construct)
	h.action("hut_door",O+Vector3(0,1.32,FRONT),2.36,"推开照相馆木门",_open)
	h.action("hut_lamp",O+Vector3(-1.08,1.37,FRONT+.19),1.68,"关掉吊灯",_lights_switch)
	h.action("hut_photo",O+Vector3(-3.62,1.93,.36),2.53,"换一张墙上的照片",_rotate_art)
	h.action("hut_camera",O+Vector3(2.73,1.42,-.98),1.95,"使用窗前的相机",_camera)
	h.action("hut_seat",O+Vector3(1.46,.82,1.43),1.88,"坐到窗边",_seat)
	h.action("hut_tape",O+Vector3(.08,1.,2.13),1.91,"播放磁带《山窗》",_music)
	h.action("hut_show",O+Vector3(1.89,1.196,-1.972),1.65,"放映风景照片",_slides)
	h.action("hut_notes",O+Vector3(-1.81,.98,2.17),1.59,"读摄影师的工作札记",_read)
	h.action("hut_shade",O+Vector3(3.45,1.7,.42),1.50,"落下竹百叶",_slats)
	_refresh()
	if not _test and FileAccess.file_exists("user://studio_print.png"):
		var last:=Image.load_from_file("user://studio_print.png")
		if last and not last.is_empty():_last_print=ImageTexture.create_from_image(last)
	_hang(current)
	_tint()
	print("[Studio] ",progress," / 4, photo ",current)

func _persist()->void:
	if _test:return
	var cfg:=ConfigFile.new()
	for pair in [["built",progress],["wood",variant],["frame",saved_index if showing else current],["lamps",indoor_light]]:
		cfg.set_value("home",pair[0],pair[1])
	if cfg.save(PATH)!=OK:h.hud.show_toast("小屋进度保存失败，请检查磁盘空间")

func _bench()->void:
	var g:=Geo.new(m)
	var n:=steps[0]
	g.push_tr(BENCH)
	for x in [-.72,.72]:
		for z in [-.292,.292]:
			g.box("oak",Vector3(.094,.896,.094),Vector3(x,.426,z))
			g.box("zinc",Vector3(.101,.102,.101),Vector3(x,.062,z))
		g.box("oak",Vector3(.094,.086,.74),Vector3(x,.274,0))
	for i in 5:g.box("pine",Vector3(1.88,.092,.16),Vector3(0,.845,(i-2)*.165))
	for i in 3:g.box("hard",Vector3(1.59,.067,.14),Vector3(0,.347,(i-1)*.159))
	for i in 2:g.box("oak",Vector3(.073,1.12,.069),Vector3((i-.5)*1.52,1.287,.334))
	g.box("hard",Vector3(1.82,.469,.072),Vector3(0,1.485,.344))
	for i in 2:g.box("brass",Vector3(1.756,.01,.018),Vector3(0,1.306+i*.36,.305))
	# Inked building plan, metal square, claw hammer, rolled drawing tubes.
	g.box("felt",Vector3(.83,.006,.53),Vector3(-.09,.9,-.056))
	for x in range(21):g.box("parchment",Vector3(.0015,.002,.473),Vector3(-.469+x*.038,.904,-.056))
	for z in range(13):g.box("parchment",Vector3(.762,.002,.001),Vector3(-.089,.904,-.285+z*.038))
	for i in [-1.,1.]:
		g.box("brass",Vector3(.56,.004,.012),Vector3(-.09,.906,-.056+i*.167))
		g.box("brass",Vector3(.012,.004,.342),Vector3(-.09+i*.277,.906,-.056))
	g.push_tr(Vector3(.59,.929,-.08),-.54)
	g.cyl_between("pine",Vector3(0,0,-.21),Vector3(0,0,.161),.022,12)
	g.box("cast",Vector3(.178,.067,.06),Vector3(0,0,.132))
	g.cyl_between("zinc",Vector3(-.102,0,.132),Vector3(-.077,0,.132),.038,16)
	for a in [-1.,1.]:g.cyl_between("cast",Vector3(.063,0,.13+a*.02),Vector3(.153,-.02,.104+a*.02),.011,8)
	g.pop()
	for i in 4:g.cyl_between("parchment",Vector3((i%2)*.084-.788,.939+.082*(i/2),-.293),Vector3((i%2)*.084-.788,.939+.082*(i/2),.296),.043,18)
	g.pop()
	for i in 9:
		g.box("oak" if i%2 else "cedar",Vector3(1.99,.081,.147),BENCH+Vector3(.014*(i%3),.045+(i/3)*.083,.642+(i%3)*.15))
	_merge(g,n,"Carpenter",117.)
	_box(n,BENCH+Vector3(0,.49,.11),Vector3(1.91,1.,1.11))
	setup_sign=_label(n,"林 间 照 相 馆",BENCH+Vector3(0,1.487,.293),.169)
	_label(n,"百望山   /   木作台",BENCH+Vector3(0,.84,-.422),.058)
	_light(n,BENCH+Vector3(.26,1.927,-.278),2.55,.74,"ffce91",false)

func _platform()->void:
	var n:=steps[1]
	var g:=Geo.new(m)
	g.box("hard",Vector3(7.91,.258,5.49),Vector3(0,-.046,0))
	g.box("floor",Vector3(7.78,.047,5.32),Vector3(0,F-.0235,0))
	for i in 2:
		g.box("oak",Vector3(2.42,.071,.18),Vector3(0,.027+i*.034,FRONT-.39+i*.18))
	_merge(g,n,"Boards")
	_box(n,Vector3(0,.017,0),Vector3(7.78,.214,5.32))
	_box(n,Vector3(0,.019,FRONT-.35),Vector3(2.4,.095,.39))

func _frame()->void:
	var g:=Geo.new(m)
	var n:=steps[2]
	for x in [-W,-2.48,-1.08,1.08,2.48,W]:
		for z in [FRONT,BACK]:
			g.box("hard",Vector3(.17,3.066,.17),Vector3(x,1.65,z))
			g.box("cast",Vector3(.19,.255,.19),Vector3(x,.25,z))
			for y in [.19,.316,2.78]:
				g.box("copper",Vector3(.197,.021,.197),Vector3(x,y,z))
			_box(n,Vector3(x,1.62,z),Vector3(.18,3.07,.18))
	for z in [FRONT,BACK]:
		g.box("hard",Vector3(8.7,.206,.214),Vector3(0,3.07,z))
		g.box("pine",Vector3(8.45,.034,.234),Vector3(0,3.137,z))
	for x in [-W,W]:
		for z in [-.015]:
			g.box("hard",Vector3(.14,4.2,.168),Vector3(x,2.15,z))
			_box(n,Vector3(x,1.68,z),Vector3(.147,3.4,.178))
		g.box("hard",Vector3(.18,.18,5.71),Vector3(x,3.15,0))
	for i in range(-8,9):
		var x:=i*.496
		for side in [-1.,1.]:
			g.box("hard",Vector3(.115,.153,3.795),Vector3(x,3.46,side*1.764),0.,side*.4)
	for x in [-W,-1.08,1.08,W]:
		g.box("hard",Vector3(.169,.163,5.58),Vector3(x,3.178,0.))
		g.box("pine",Vector3(.125,1.18,.136),Vector3(x,3.75,0.))
		for side in [-1.,1.]:g.cyl_between("pine",Vector3(x,3.24,side*1.68),Vector3(x,3.978,0.),.046,10)
	g.box("pine",Vector3(8.8,.205,.202),Vector3(0,4.18,0))
	_merge(g,n,"Timbers",194.)

func _cladding()->void:
	var g:=Geo.new(m)
	var n:=steps[3]
	for side in [-1.,1.]:
		g.push_tr(Vector3(0.,3.592,side*1.718),0.,side*.4)
		g.box("oak",Vector3(8.68,.094,3.76),Vector3.ZERO)
		g.box("zinc",Vector3(8.81,.061,3.82),Vector3(0,.079,0))
		for i in range(-14,15):
			g.box("cast",Vector3(.026,.042,3.82),Vector3(i*.301,.124,0))
		g.pop()
		g.cyl_between("cast",Vector3(-4.45,2.898,side*3.462),Vector3(4.45,2.898,side*3.462),.059,14)
		g.box("hard",Vector3(8.875,.18,.08),Vector3(0,2.79,side*3.494))
		for dir in [-1.,1.]:
			g.box("hard",Vector3(.085,.243,3.9),Vector3(dir*4.31,3.52,side*1.77),0.,side*.4)
		# Clerestory under the east and west gables.
		for i in 31:
			var z:=(i-15)*.165
			var high:=1.087-absf(z)*.421
			g.box("cedar",Vector3(.106,high,.163),Vector3(W*side,3.15+high*.5,z))
		g.box("hard",Vector3(.226,.113,5.366),Vector3(W*side,3.01,0))
	g.cyl_between("cast",Vector3(-4.48,4.387,0.),Vector3(4.48,4.387,0.),.108,14)
	_box(n,Vector3(0.,3.687,0.),Vector3(7.69,.43,5.19))
	# The west wall and rear wall hold prints, shelves and the writing desk.
	g.box("cedar",Vector3(.15,2.94,5.09),Vector3(-W,1.575,0))
	g.box("cedar",Vector3(7.67,2.94,.138),Vector3(0.,1.575,BACK))
	for i in range(-15,16):
		g.box("oak",Vector3(.023,2.88,.017),Vector3(i*.249,1.57,BACK-.074))
	_box(n,Vector3(-W,1.58,0),Vector3(.15,3.,5.1))
	_box(n,Vector3(0.,1.58,BACK),Vector3(7.72,3.,.15))
	_box(n,Vector3(W,1.58,0),Vector3(.13,3.,5.1))
	for s in [-1.,1.]:
		_window(g,Vector3(s*2.435,0.,FRONT),2.67,0.)
		_window(g,Vector3(W,0.,s*1.24),2.435,-PI*.5)
		_box(n,Vector3(s*2.40,1.58,FRONT),Vector3(2.87,3.,.135))
	g.box("hard",Vector3(2.11,.513,.16),Vector3(0,2.803,FRONT))
	g.box("felt",Vector3(2.,.35,.042),Vector3(0,2.809,FRONT-.096))
	_label(n,"林  间  照  相  馆",Vector3(0,2.818,FRONT-.122),.204)
	for i in [-1.,1.]:
		for j in [-1.,1.]:
			g.sphere("brass",.019,Vector3(.91*i,2.809+j*.112,FRONT-.121),1.,10,5)
		var lamp:=Vector3(1.312*i,2.111,FRONT-.307)
		g.box("cast",Vector3(.063,.061,.342),lamp+Vector3(0,.238,.13))
		g.cyl("copper",.076,.211,.076,lamp+Vector3.UP*.155,24)
		g.cyl("cast",.123,.114,.052,lamp-Vector3.UP*.153,24)
		g.cyl("lumen",.091,.088,.287,lamp-Vector3.UP*.12,24)
		for j in 6:
			g.cyl("cast",.007,.007,.33,lamp+Vector3(.11*cos(j*PI/3.),-.15,.11*sin(j*PI/3.)),6)
		_light(n,lamp-Vector3.UP*.18,3.43,.94,"ffbe78",false)
		var leaf:=Node3D.new()
		leaf.name="Slider"
		n.add_child(leaf,true)
		leaf.position=Vector3(i*.506,0.,FRONT+.095)
		var g2:=Geo.new(m)
		for a in [-1.,1.]:
			g2.box("hard",Vector3(.084,2.444,.082),Vector3(.467*a,1.34,0.))
		g2.box("oak",Vector3(.96,.68,.072),Vector3(0.,.461,0.))
		g2.box("studio_diffuser",Vector3(.904,1.71,.016),Vector3(0.,1.653,0.))
		for j in range(-2,3):g2.box("hard",Vector3(.022,1.706,.05),Vector3(j*.151,1.625,0))
		for j in range(7):g2.box("hard",Vector3(.948,.039,.06),Vector3(0.,.794+j*.292,0))
		for a in [-1.,1.]:
			g2.cyl("brass",.018,.018,.278,Vector3(-i*.354,1.096,.081*a),12)
			for ly in [1.122,1.348]:g2.box("brass",Vector3(.024,.033,.102),Vector3(-i*.354,ly,.039*a))
		_merge(g2,leaf,"WoodenDoor")
		doors.append(leaf)
	entry=_box(n,Vector3(0.,1.33,FRONT+.095),Vector3(1.97,2.46,.14))
	# Roller shade hinged at the window head.
	_shade=Node3D.new()
	_shade.position=Vector3(W-.187,2.933,0.)
	n.add_child(_shade)
	var g3:=Geo.new(m)
	for i in 46:
		g3.box("pine",Vector3(.036,.025,4.747),Vector3(0,-i*.043,0.),0.,0.,-.51)
	for z in [-1.81,-.36,.36,1.81]:g3.cyl("rope",.004,.004,1.987,Vector3(-.024,-1.96,z),6)
	g3.cyl_between("hard",Vector3(0,-1.98,-2.428),Vector3(0,-1.98,2.428),.037,12)
	_merge(g3,_shade,"Blinds",54.)
	_shade.scale.y=.076
	g.cyl("rope",.007,.007,1.32,Vector3(3.532,1.62,.259),8)
	g.sphere("copper",.032,Vector3(3.532,1.615,.259),1.34)
	_merge(g,n,"Cladding",183.)

func _window(g:Geo,pt:Vector3,span:float,yaw:float)->void:
	g.push_tr(pt,yaw)
	g.box("cedar",Vector3(span,.625,.13),Vector3(0,.438,0))
	g.box("studio_glass",Vector3(span,2.201,.012),Vector3(0.,1.846,0.))
	for y in [.212,.751,2.544,2.922]:
		g.box("hard",Vector3(span+.12,.079,.184),Vector3(0,y,0))
	g.box("pine",Vector3(span,.053,.352),Vector3(0,.795,.044))
	for i in range(1,4):g.box("hard",Vector3(.044,2.164,.067),Vector3(span*(i*.25-.5),1.836,0))
	for i in range(1,14):g.box("pine",Vector3(.024,.319,.047),Vector3(span*(i/14.-.5),2.733,0))
	g.pop()

func _interior()->void:
	var g:=Geo.new(m)
	var n:=steps[4]
	# West gallery with a large interchangeable print and two smaller landscapes.
	for i in range(3):
		var z:float=[.36,-1.625,1.94][i]
		var width:float=[2.08,1.106,.782][i]
		var height:=width*9./16.
		var center:=Vector3(-3.701,1.973,z)
		g.box("hard",Vector3(.083,height+.201,width+.201),center)
		g.box("parchment",Vector3(.018,height+.164,width+.164),center+Vector3.RIGHT*.048)
		var art:=MeshInstance3D.new()
		var frame:=QuadMesh.new()
		frame.size=Vector2(width,height)
		art.mesh=frame
		n.add_child(art)
		art.position=center+Vector3.RIGHT*.066
		art.rotation.y=PI*.5
		var ink:=print_mat if i==0 else StandardMaterial3D.new()
		if i>0:ink.albedo_texture=load("res://assets/prints/"+str(PLATES[i+1])+".png")
		ink.roughness=.94
		ink.albedo_color=Color(.75,.75,.75,1.)
		ink.metallic_specular=.12
		ink.emission_enabled=true
		ink.emission=Color.WHITE
		ink.emission_energy_multiplier=.068
		ink.emission_texture=ink.albedo_texture
		ink.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		art.material_override=ink
		art.visibility_range_end=44.
		if i==0:screen=art
	caption=_label(n,"",Vector3(-3.636,1.179,.346),.087,PI*.5,Color("f1d9a7"))
	# Real-scale furnishings, offsets computed from the imported model bounds.
	_asset(n,"chinese_console_table",Vector3(-1.968,F,2.195),.811,PI)
	_asset(n,"chinese_console_table",Vector3(.245,F,2.195),.811,PI)
	_box(n,Vector3(-.887,.501,2.197),Vector3(4.43,.789,.456))
	var top:=F+.811
	_asset(n,"binder_notebook",Vector3(-1.838,top,2.141),.019,PI-.11,0)
	_asset(n,"desk_lamp_arm_01",Vector3(-2.655,top,2.138),.653,-.28)
	_asset(n,"vintage_oil_lamp",Vector3(.913,top,2.159),.488)
	_asset(n,"chinese_stool",Vector3(-1.99,F,1.418),.467,.17)
	_box(n,Vector3(-1.99,.362,1.418),Vector3(.443,.473,.401))
	_asset(n,"portable_cassette_player",Vector3(.098,top,2.143),.202,PI-.074)
	_asset(n,"book_encyclopedia_set_01",Vector3(-1.282,top,2.173),.214,PI)
	_asset(n,"wall_clock",Vector3(.22,2.084,2.357),.562,PI)
	_asset(n,"antique_ceramic_vase_01",Vector3(-3.435,F,-1.461),.714)
	_asset(n,"potted_plant_02",Vector3(3.263,F,2.042),1.01,.764)
	_details(n,g)
	_box(n,Vector3(-2.66,1.036,-2.189),Vector3(1.421,1.825,.442))
	_asset(n,"chinese_armchair",Vector3(1.57,F,1.176),1.219,PI*.5)
	_asset(n,"chinese_tea_table",Vector3(2.778,F,1.044),.524,.13)
	_box(n,Vector3(2.778,.39,1.044),Vector3(.908,.53,.908))
	_box(n,Vector3(1.57,.677,1.176),Vector3(.626,1.11,.62))
	_asset(n,"Camera_01",Vector3(2.73,1.44,-.976),.102,PI*.5)
	_box(n,Vector3(2.73,.832,-.976),Vector3(.548,1.393,.548))
	for i in 3:
		var phi:=i*TAU/3.+.201
		var upper:=Vector3(2.73,1.382,-.976)
		var foot:=Vector3(2.73,F,-.976)+Vector3(cos(phi),0.,sin(phi))*.435
		g.cyl_between("cast",upper,foot,.017,10)
		g.cyl_between("zinc",upper,upper.lerp(foot,.48),.029,12)
		g.cyl_between("copper",upper.lerp(foot,.465),upper.lerp(foot,.501),.031,14)
		g.cyl_between("cast",upper-Vector3.UP*.41,upper.lerp(foot,.39),.013,8)
	g.cyl("cast",.039,.036,.42,Vector3(2.73,.969,-.976),12)
	g.cyl("cast",.074,.079,.067,Vector3(2.73,1.373,-.976),24)
	g.cyl_between("cast",Vector3(2.73,1.355,-.976),Vector3(2.47,1.341,-.914),.017,10)
	# Switch on the entry post. Two enamel shades, bulbs and suspension cable.
	g.box("copper",Vector3(.146,.225,.058),Vector3(-1.08,1.37,-2.41))
	g.box("lid",Vector3(.068,.09,.042),Vector3(-1.08,1.371,-2.365),0.,-.24)
	for y in [1.29,1.448]:g.sphere("brass",.009,Vector3(-1.08,y,-2.375))
	for x in [-1.45,1.67]:
		g.cyl("cast",.012,.012,1.54,Vector3(x,2.665,0),8)
		g.cyl("brass",.045,.063,.178,Vector3(x,2.653,0),16)
		g.cyl("felt",.061,.29,.177,Vector3(x,2.508,0),34)
		g.cyl("lumen",.26,.294,.015,Vector3(x,2.491,0),32)
		g.sphere("lumen",.073,Vector3(x,2.462,0),1.19,18,12)
		_light(n,Vector3(x,2.251,0),4.314,2.36,"ffd59d")
	_light(n,Vector3(-2.566,1.543,1.811),1.78,1.03,"ffe19d")
	_light(n,Vector3(2.993,2.,-.463),4.8,.65,"fff0cb",false)
	# Photographs drying on a cotton cord above the writing desk.
	var prev:=Vector3(-3.265,2.261,2.374)
	for i in 7:
		var x:=-3.201+i*.384
		var y:=2.271-.174*sin(PI*i/6.)
		var pos:=Vector3(x,y,2.331)
		g.cyl_between("rope",prev,pos,.0045,7)
		prev=pos
		g.push_tr(pos,.05*sin(i*1.7),0.,.053*cos(i*1.832))
		g.box("parchment",Vector3(.299,.209,.008),Vector3(0.,-.102,0))
		g.box("pine",Vector3(.019,.084,.025),Vector3(.03,-.005,-.007))
		g.pop()
		var card:=Sprite3D.new()
		card.texture=load("res://assets/prints/%d.png"%PLATES[(i+2)%5])
		card.pixel_size=.271/card.texture.get_width()
		card.position=pos+Vector3(.002,-.092,-.015)
		card.rotation=Vector3(.0,PI+.05*sin(i*1.7),-.053*cos(i*1.832))
		card.double_sided=false
		card.shaded=true
		card.visibility_range_end=23.
		n.add_child(card)
	g.cyl_between("rope",prev,Vector3(-.846,2.303,2.407),.0045,7)
	_merge(g,n,"StudioDetails",73.)
	tape.stream=AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes("res://assets/life_song.bin"))
	tape.unit_size=2.21
	tape.bus=&"Indoor"
	tape.max_distance=19.
	tape.volume_db=-8.
	tape.position=Vector3(.111,1.083,2.086)
	n.add_child(tape)
	tape.finished.connect(_stop_track)

func _stop_track()->void:
	track_on=false
	tape.stop()
	h.label("hut_tape","播放磁带《山窗》")

func _process(_dt:float)->void:
	if showing:_play_slides(_dt)
	if track_on and (h.player.position.distance_squared_to(O)>625. or h.ambience.muted):
		_stop_track()

func _music()->String:
	if track_on:
		_stop_track()
		return "已停止播放"
	if h.ambience.muted:return "按 End 开启声音"
	h.sound("click",O+tape.position)
	track_on=true
	if not _test:tape.play()
	h.label("hut_tape","停止播放磁带")
	return "正在播放    山窗    ·    吉他与竹笛"

func _configure()->void:
	for i in steps.size():
		var n:=steps[i]
		n.visible=i<=progress
		for body in shapes.get(n,[]):body.collision_layer=1 if i<=progress else 0
	entry.collision_layer=1 if progress>=3 and not shutter else 0
	if progress>=3 and not h.zones.has("hut_studio"):
		h.zone("hut_studio",AABB(O+Vector3(-W,-.05,FRONT),Vector3(W*2,3.59,BACK-FRONT)))

func _refresh()->void:
	for key:String in h.actions:
		if not key.begins_with("hut_"):continue
		h.actions[key].enabled=key=="hut_build" or (key=="hut_door" and progress>=3) or progress==4
	var suffix:="    %d / 4"%(progress+1) if progress<4 else ""
	h.label("hut_build",NAMES[progress]+suffix)
	setup_sign.text="林 间 照 相 馆" if progress==4 else "木作工坊    %d / 4"%progress
	h.label("hut_lamp","结束放映并开灯" if showing else ("熄灭吊灯" if indoor_light else "打开吊灯"))
	_glow.emission_energy_multiplier=2.06 if indoor_light and not showing else 0.
	for lamp in house_lamps:lamp.light_energy=float(lamp.get_meta("power")) if indoor_light and not showing else 0.

func _tint()->void:
	m.cedar.albedo_color=Color(["dcb68d","8a5134","869f9f"][variant])
	m.pine.albedo_color=Color(["c69a72","b07a4f","a3aba5"][variant])
	m.felt.albedo_color=Color(["324846","603e38","384458"][variant])

func _construct()->String:
	if busy:return "木作进行中"
	var local:Vector3=h.player.position-O
	if local.z>FRONT-.36:return "请到木工台外侧操作"
	if progress==4:
		h.sound("click",O+BENCH+Vector3.UP*.9)
		variant=(variant+1)%3
		_tint()
		_persist()
		return "已更换木色    "+MOODS[variant]
	h.sound("hammer",O+BENCH+Vector3.UP*.9)
	busy=true
	var n:=steps[progress+1]
	n.visible=true
	n.position=Vector3(0.,-.47 if progress<3 else -.196,0.)
	var anim:=create_tween()
	anim.tween_property(n,"position",Vector3.ZERO,.77).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	anim.tween_callback(_complete)
	return NAMES[progress]+"…"

func _complete()->void:
	progress+=1
	_configure()
	_refresh()
	_persist()
	busy=false
	if h.player.position.distance_to(O)<14.:
		h.hud.show_toast(("照相馆已落成    走到门前按 E 推门" if progress==4 else "已完成 %d / 4    再按 E 继续"%progress),2.4)

func _open()->String:
	if busy:return ""
	var p:Vector3=h.player.global_position-O
	if shutter and absf(p.x)<1.53 and absf(p.z-FRONT)<.89:return "请先离开门槛"
	shutter=not shutter
	busy=true
	h.sound("door",O+Vector3(0.,1.19,FRONT))
	var a:=create_tween().set_parallel(true)
	for i in doors.size():
		a.tween_property(doors[i],"position:x",(i*2-1)*(1.525 if shutter else .506),.61).set_trans(Tween.TRANS_SINE)
	a.chain().tween_callback(_door_done)
	return ""

func _door_done()->void:
	busy=false
	var p:Vector3=h.player.global_position-O
	if not shutter and absf(p.x)<1.46 and absf(p.z-FRONT)<.87:
		_open()
		return
	entry.collision_layer=0 if shutter else 1
	h.label("hut_door","合上照相馆木门" if shutter else "推开照相馆木门")

func _lights_switch()->String:
	indoor_light=true if showing else not indoor_light
	_end_show()
	h.sound("click",O+Vector3(-1.08,1.37,FRONT+.19))
	_refresh()
	_persist()
	return ""

func _slats()->String:
	if busy:return ""
	busy=true
	_blind=not _blind
	h.sound("paper",O+Vector3(3.45,1.76,.42))
	h.label("hut_shade","收起竹百叶" if _blind else "落下竹百叶")
	var a:=create_tween()
	a.tween_property(_shade,"scale:y",1. if _blind else .076,.82).set_trans(Tween.TRANS_SINE)
	a.tween_callback(func():busy=false)
	return ""

func _hang(idx:int)->void:
	var img:Texture2D
	if idx>=PLATES.size() and _last_print:
		img=_last_print
		caption.text="今日留影    /    林间照相馆"
		current=PLATES.size()
	else:
		current=posmod(idx,PLATES.size())
		img=load("res://assets/prints/%d.png"%PLATES[current])
		caption.text="%02d    /    %s"%[current+1,PLATE_NAMES[current]]
	print_mat.albedo_texture=img
	print_mat.emission_texture=img

func _rotate_art()->String:
	_end_show()
	h.sound("paper",O+Vector3(-3.59,1.8,.32))
	_hang((current+1)%(PLATES.size()+int(_last_print!=null)))
	_persist()
	return caption.text

func photo_taken(img:Image)->bool:
	_end_show()
	if img==null or img.is_empty():return false
	var w:int=mini(img.get_width(),roundi(img.get_height()*16./9.))
	var height:int=mini(img.get_height(),roundi(w*9./16.))
	var picture:Image=img.get_region(Rect2i((img.get_width()-w)/2,(img.get_height()-height)/2,w,height))
	var width:=mini(1280,picture.get_width())
	picture.resize(width,roundi(width*9./16.),Image.INTERPOLATE_LANCZOS)
	var saved:=_test or picture.save_png("user://studio_print.png")==OK
	_last_print=ImageTexture.create_from_image(picture)
	_hang(PLATES.size())
	h.sound("camera",h.player.head.global_position-h.player.head.global_basis.z*.51)
	if not _test and saved:_persist()
	return saved

func _camera()->String:
	lens=0
	_lens()
	return "山顶取景    望京楼远眺    C 切换机位    左键拍照挂上墙"

func _lens()->void:
	var row:Array=SIGHTS[lens]
	h.sit(row[1],row[2])
	h.player.camera.fov=row[3]
	h.photograph=true
	h.ears.make_current()

func next_lens()->void:
	lens=(lens+1)%SIGHTS.size()
	_lens()
	h.hud.show_toast("山顶取景    "+str(SIGHTS[lens][0]),2.1)

func _seat()->String:
	h.sit(O+Vector3(1.49,1.304,1.176),O+Vector3(62.,-2.,-4.))
	return ""

func _read()->String:
	h.sound("paper",O+Vector3(-1.825,1.,2.11))
	h.note("从山窗望去","第一卷   /   百望山\n\n天快亮的时候，把百叶帘卷上去。从东窗看，晨雾里的楼群只剩浅浅的一层。\n\n用窗边的相机在三处机位间取景。C 换机位，鼠标左键按下快门。照片会挂上西墙。屋外也能按 F12 留影。门边的老放映机会播放山水风景和你最新的照片。\n\n门外的木工台上，可以重新选一次木色。")
	return ""


func _details(n:Node3D,g:Geo)->void:
	# Shelves of albums and boxes of negatives, backing the front window.
	var back:=Vector3(-2.66,F,-2.214)
	g.push_tr(back)
	g.box("cedar",Vector3(1.411,1.795,.044),Vector3(0,.91,-.158))
	for sign in [-1.,1.]:
		g.box("oak",Vector3(.058,1.813,.411),Vector3(.672*sign,.91,.024))
		for d in [-1.,1.]:g.box("zinc",Vector3(.076,.085,.063),Vector3(.672*sign,.046,d*.148))
	for i in range(6):
		var level:=.092+i*.339
		g.box("pine",Vector3(1.423,.043,.427),Vector3(0.,level,.025))
		if i==5:break
		var x:=-.623
		for j in 28:
			if i==2 and x>-.1 or i==4 and x>-.18 or i==3 and x>.19 or x>.536:break
			var size:=_trees.randf_range(.031,.069)
			var mat:String=["felt","cast","pine","hard","clay","leaf","rope","zinc"][_trees.randi_range(0,7)]
			var height:=_trees.randf_range(.182,.287)
			var z:=_trees.randf_range(.064,.107)
			g.push_tr(Vector3(x+size*.5,level+.022,z),_trees.randf_range(-.06,.06))
			g.box(mat,Vector3(size,height,.213),Vector3(0,height*.5,0))
			for dy in [.021,height-.047,height-.037]:
				g.box("brass" if j%3 else "parchment",Vector3(size*.86,.003,.002),Vector3(0.,dy,.107))
			g.box("parchment",Vector3(size*.49,.051,.002),Vector3(0.,.082,.107))
			for k in 3:g.box("felt",Vector3(.012,.007,.002),Vector3(0.,.069+k*.013,.108))
			g.pop()
			x+=size+.003
	for i in 2:
		var p:=Vector3(.327,.861+i*.136,.053)
		g.box("rope",Vector3(.47,.129,.347),p)
		g.box("hard",Vector3(.483,.032,.359),p+Vector3.UP*.052)
		g.box("brass",Vector3(.166,.057,.011),p+Vector3(0,0,.177))
		g.box("parchment",Vector3(.146,.043,.007),p+Vector3(0,0,.184))
		_label(n,["风景   135","人像   120"][i],back+p+Vector3(0,0,.19),.022,0.,Color("42241b"))
	g.pop()
	_asset(n,"brass_vase_03",back+Vector3(.454,1.131,.055),.246)
	_asset(n,"ceramic_vase_04",back+Vector3(.111,1.47,.07),.272)
	_asset(n,"potted_plant_04",back+Vector3(-.228,1.81,.025),.562,.29)
	_asset(n,"potted_plant_04",Vector3(-3.32,F,1.035),.81,.7)
	# A glazed cup, loose-leaf notebook, case and two rolls of film.
	_asset(n,"binder_notebook",Vector3(2.713,F+.524,1.138),.019,1.93)
	g.push_tr(Vector3(2.561,F+.524,.758))
	g.cyl("parchment",.075,.041,.012,Vector3.ZERO,32)
	g.cyl("felt",.048,.023,.063,Vector3.UP*.01,32)
	g.cyl("brass",.049,.049,.004,Vector3.UP*.072,32)
	g.cyl("hard",.043,.043,.003,Vector3.UP*.075,32)
	g.pop()
	for i in 2:
		g.push_tr(Vector3(-.37+i*.066,F+.811,2.122-i*.032))
		g.cyl("lid",.023,.023,.068,Vector3.ZERO,16)
		g.cyl("rope",.024,.024,.048,Vector3.UP*.011,16)
		g.cyl("clay",.0242,.0242,.013,Vector3.UP*.026,16)
		g.pop()
	# A woven carpet beneath the chair, with a knotted fringe.
	g.box("wool",Vector3(2.531,.012,1.677),Vector3(2.167,F+.006,1.093))
	for s in [-1.,1.]:
		for i in 79:
			g.cyl_between("rope",Vector3(2.167+s*1.26,F+.004,.282+i*.0209),Vector3(2.167+s*_trees.randf_range(1.299,1.35),F+.004,.27+i*.0209),.004,5)
	g.push_tr(Vector3(1.897,0.,-1.974))
	for x in [-.458,.458]:
		for z in [-.232,.232]:
			g.box("hard",Vector3(.052,.833,.052),Vector3(x,F+.414,z))
			g.box("brass",Vector3(.056,.102,.056),Vector3(x,F+.064,z))
	g.box("oak",Vector3(1.046,.056,.57),Vector3(0,F+.809,0))
	g.box("pine",Vector3(.968,.043,.505),Vector3(0,F+.264,0))
	g.box("hard",Vector3(.972,.132,.467),Vector3(0,F+.732,0))
	g.cyl_between("brass",Vector3(0,F+.73,.229),Vector3(0,F+.73,.277),.026,12)
	g.pop()
	_box(n,Vector3(1.897,.521,-1.974),Vector3(1.041,.905,.553))
	var projector:=_asset(n,"filmstrip_projector_8mm",Vector3(1.894,F+.837,-1.947),.421,-1.173)
	for mesh in projector.find_children("*","MeshInstance3D",true,false):
		if "spool_" in mesh.name and not "arm" in mesh.name:spools.append(mesh)
	for i in 4:
		g.cyl("zinc",.179,.18,.033,Vector3(1.683,F+.286+i*.034,-1.957),32)
		g.cyl("brass",.18,.18,.005,Vector3(1.683,F+.31+i*.034,-1.957),32)
	beam=_light(n,Vector3(-3.172,1.983,.36),2.24,0.,"ffdfac",false)
	_label(n,"8 mm     /     山中放映",Vector3(1.899,.866,-1.734),.039,0.)
	# A pair of flower boxes sits under the workshop windows.
	for side in [1.,-1.]:
		var p:=Vector3(3.002*side,.12,-2.978 if side>0 else 2.954)
		g.box("oak",Vector3(1.593,.302,.422),p)
		g.box("hard",Vector3(1.536,.031,.39),p+Vector3.UP*.156)
		for i in [-1.,1.]:
			g.box("copper",Vector3(.037,.312,.436),p+Vector3.RIGHT*(i*.651))
		for i in 6:
			_asset(n,"flower_gazania",p+Vector3(-.682+i*.271,.153,.023*sin(i)),_trees.randf_range(.172,.293),i*3.4,i)
		_box(n,p,Vector3(1.561,.366,.39))
	_asset(n,"potted_plant_04",Vector3(1.628,.012,-3.037),1.053,-.567)
	_asset(n,"potted_plant_02",Vector3(3.83,.012,-2.889),1.354,.116)
	_asset(n,"flower_heliophila",Vector3(-3.76,.012,2.825),.261,.681,1)
	# Choice of wood tints and the screen double as a simple home theatre.


func _slides()->String:
	h.sound("click",O+Vector3(1.89,1.12,-1.97))
	if showing:
		_end_show()
		return "放映结束"
	showing=true
	slide_clock=0.
	saved_index=current
	slide_index=PLATES.size() if _last_print else 0
	_hang(slide_index)
	_refresh()
	h.label("hut_show","停止放映")
	return "开始放映    看向西墙上的大画框"

func _end_show()->void:
	if not showing:return
	showing=false
	beam.light_energy=0.
	print_mat.emission_energy_multiplier=.068
	_hang(saved_index)
	_refresh()
	h.label("hut_show","放映风景照片")

func _play_slides(dt:float)->void:
	if h.player.position.distance_squared_to(O)>110.:
		_end_show()
		return
	for reel in spools:reel.rotate_x(dt*2.1)
	slide_clock+=dt
	if slide_clock>=5.6:
		slide_clock-=5.6
		slide_index=(slide_index+1)%(PLATES.size()+int(_last_print!=null))
		_hang(slide_index)
		h.sound("click",O+Vector3(1.89,1.12,-1.97))
	var gain:=smoothstep(0.,.31,slide_clock)*(1.-smoothstep(5.27,5.6,slide_clock))*(.988+.012*cos(slide_clock*32.))
	beam.light_energy=.268*gain
	print_mat.emission_energy_multiplier=.055+gain*.482
