extends Node3D
## Courtyard cooking room. Origin is the centre of the footprint at grade.
## +Z is the outer face of the south wall. All prop and recipe poses are local.
const Cloth:=preload("res://scripts/pleated_fabric.gd")
const F:=.152
const H:=3.046
const SIDE:=3.763
const ZW:=2.641
const DOOR:=Vector3(0.,1.329,2.647)
const GRIDDLE:=Vector3(0.,1.063,-1.907)
const BOARD:=Vector3(-.681,1.011,-1.904)
const DISH:=Vector3(.658,.997,-1.867)
const NAMES:=["点起柴灶","擀开葱油面胚","把饼送上热铛","翻面，烙至金黄","盛到青花盘里","尝一口葱花饼"]
const COMMENTS:=["柴火正旺，左边的面已醒好。","面擀匀了，热锅里抹一点油。","等饼边鼓起，就可以翻面。","葱花香出来了，两面都烙熟了。","关了灶火，趁热尝一口。","外酥里软。案板上还有一团面。"]
const LENGTH:=[.87,2.82,2.95,2.89,2.14,2.52]
const SPOTS:=[GRIDDLE,BOARD,BOARD,GRIDDLE,GRIDDLE,DISH]
var h
var m:Dictionary={}
var rng:=RandomNumberGenerator.new()
var body:=StaticBody3D.new()
var leaves:Array[AnimatableBody3D]=[]
var door_open:=false
var door_busy:=false
var _closing:Tween
var light_on:=true
var lamps:Array[OmniLight3D]=[]
var fire_lamp:OmniLight3D
var switch:Node3D
var flame:Node3D
var mist:Node3D
var plume:Node3D
var greens
var recipe:=0
var cooking:=false
var fired:=false
var cake:=Node3D.new()
var point:=Node3D.new()
var peel:=Node3D.new()
var pin:=Node3D.new()
var pair:=Node3D.new()
var hands:Array[Node3D]=[]
var arms:Array[Node3D]=[]
var _sizzle:=AudioStreamPlayer3D.new()
var _coals:=AudioStreamPlayer3D.new()
var _clink:=AudioStreamPlayer3D.new()
var _bank:Dictionary={}
var _clock:=0.
var _prop_check:=0.
var _burning:=0.
var _frying:=0.
var _last_sound:=0
var _started:=false
var _bite_end:=false
var _far:=false
var _loaded:Dictionary={}
var _requested:Dictionary={}
var _layouts:Dictionary={}
var _models:Array[Node3D]=[]
var _close_to_room:=false
var _all_ready:=false
var _cycle:=0

static func install(hub,origin:Vector3)->Node3D:
	var k:=new()
	k.name="CountryKitchen"
	k.h=hub
	k.position=origin
	hub.add_child(k)
	k._make()
	return k

func _make()->void:
	var tic:=Time.get_ticks_msec()
	rng.seed=584003
	body.name="FoundationAndCasework"
	add_child(body)
	_palette()
	var g:=Geo.new(m)
	_shell(g)
	_roof(g)
	_batch(g,"GrayTilesAndMasonry",186.)
	_facade(g)
	_windows(g)
	_beams(g)
	_batch(g,"CarvedScreens",93.)
	_sliders()
	_lighting(g)
	_stove(g)
	_casework(g)
	_batch(g,"CounterAndCupboards",53.)
	_shelf(g)
	_cure(g)
	_table(g)
	_market(g)
	_herb_mug(g)
	_drying_cloth(g)
	_kitchen_shadows(g)
	_batch(g,"ProduceAndTableware",32.)
	_tools(g)
	_batch(g,"ReadyToCook",22.)
	_animations()
	_audio()
	h.zone("wok_room",AABB(position+Vector3(-SIDE,-.1,-ZW),Vector3(SIDE*2.,4.24,ZW*2.)))
	h.action("wok_door",position+DOOR,2.428,"推开灶房木门",_door)
	h.action("wok_stove",position+GRIDDLE,1.674,NAMES[0],_cook)
	h.action("wok_card",position+Vector3(-3.56,1.58,-.21),1.84,"翻看姥姥的烙饼手记",_read)
	h.action("wok_lamp",position+Vector3(1.199,1.502,1.794),1.352,"关灶房吊灯",_toggle)
	h.action("wok_sit",position+Vector3(1.651,.786,.908),1.58,"坐到窗边歇一会儿",_seat)
	greens=preload("res://scripts/wok_greens.gd").install(self)
	print("[Kitchen] ready ",Time.get_ticks_msec()-tic," ms at ",position)

func _batch(g:Geo,title:String,dist:float,parent:Node=null,cast:=true)->MeshInstance3D:
	var piece:=g.commit(parent if parent else self,title,cast)
	if piece:
		piece.visibility_range_end=dist
		piece.visibility_range_end_margin=minf(7.,dist*.17)
	return piece

func _solid(pt:Vector3,size:Vector3,parent:Node=null,rx:=0.)->void:
	var cs:=CollisionShape3D.new()
	var hull:=BoxShape3D.new()
	hull.size=size
	cs.shape=hull
	cs.position=pt
	cs.rotation.x=rx
	if parent:parent.add_child(cs)
	else:body.add_child(cs)

func _txt(t:String,pt:Vector3,size:float,ink:="f4d7a2",yaw:=0.,node:Node3D=null)->Label3D:
	var l:=Label3D.new()
	l.text=t
	l.font=h.mats.fonts.serif_bold
	l.font_size=92
	l.line_spacing=-18.
	l.pixel_size=size/91.
	l.modulate=Color(ink)
	l.position=pt
	l.rotation.y=yaw
	l.outline_size=0
	l.double_sided=false
	l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.visibility_range_end=clampf(size*167.,5.,66.)
	if node:node.add_child(l)
	else:add_child(l)
	return l

func _contact(pt:Vector3,size:Vector2,alpha:=.56,parent:Node3D=null)->Node3D:
	var a:=MeshInstance3D.new()
	var mesh:=PlaneMesh.new()
	mesh.size=size
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/lake_shadow.gdshader")
	mat.set_shader_parameter("density",alpha)
	mesh.material=mat
	a.mesh=mesh
	a.position=pt+Vector3.UP*.0018
	a.visibility_range_end=17.
	a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parent:parent.add_child(a)
	else:add_child(a)
	return a

func _tint(key:String,col:String,rough:=.73,metal:=0.,lum:=0.)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(col)
	mat.roughness=rough
	mat.metallic=metal
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	if lum>0.:
		mat.emission_enabled=true
		mat.emission=Color(col)
		mat.emission_energy_multiplier=lum
	m[key]=mat
	return mat

func _palette()->void:
	m=h.mats.d.duplicate()
	for item in [["post","life_dark_wood",.594,"e3bd91"],["lacquer","life_kitchen_wood",.65,"885339"],["door","life_japanese_cedar_planks",.746,"864627"],["oak","life_rough_wood",.844,"9f633c"],["bamboo","life_kitchen_wood",.827,"e9c690"],["elm","life_old_wooden_floor_02",.657,"b38357"],["ceiling","life_japanese_cedar_planks",.487,"97613c"],["lime","white_plaster_02",.61,"fff2d3"],["stone","concrete_wall_004",.74,"797363"],["slab","concrete_pavement_02",.495,"ada796"],["char","bark_brown_02",2.44,"383030"],["log","bark_brown_02",1.65,"936745"]]:
		var mat:=_tint(item[0],item[3],.72)
		var tag:String="res://assets/surface/"+item[1]
		mat.albedo_texture=load(tag+"_Diffuse.jpg")
		mat.normal_enabled=true
		mat.normal_texture=load(tag+"_nor_gl.jpg")
		mat.normal_scale=.58
		if String(item[1]).begins_with("life_"):
			mat.roughness_texture=load(tag+"_Rough.jpg")
			mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.uv1_scale=Vector3.ONE*item[2]
		mat.uv1_triplanar=true
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for row in [["tin","7a807e",.28,.76],["enamel","d9dfd0",.192,0.],["soy","3f2520",.27,0.],["iron","424446",.45,.76],["blue","244f72",.235,0.],["black","241c19",.64,0.],["cream","ede3c7",.31,0.],["copper","b1703e",.35,.77],["brass","cea156",.32,.69],["red","9d2617",.59,0.],["teal","335954",.37,0.],["jar","694437",.27,0.],["clay","8a4b32",.69,0.],["blood","872518",.57,0.],["wine","61211d",.41,0.],["chili","b13518",.43,0.],["leaf","53642b",.63,0.],["seeds","90a04c",.71,0.],["green","406124",.56,0.],["husk","c99343",.71,0.],["rope","bf985f",.84,0.],["grain","ebba61",.52,0.],["garlic","efdfbc",.59,0.],["scroll","d5c39d",.87,0.],["flour","f9edcb",.92,0.],["linen","a8a396",.95,0.],["rag","4e6161",.97,0.],["indigo","2f424b",.98,0.],["skin","c58f6b",.63,0.],["knuckle","d49873",.61,0.],["nail","deaa88",.56,0.]]:
		_tint(row[0],row[1],row[2],row[3])
	_tint("opal","ffe0a2",.28,0.,1.73)
	_tint("lamp","ffba72",.73,0.,.611)
	_tint("coal","ff5417",.72,0.,2.1)
	var glass:=_tint("pane","8caaa8",.125,.172)
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(.63,.746,.739,.104)
	glass.metallic=.013
	glass.normal_enabled=true
	glass.normal_texture=m.lime.normal_texture
	glass.normal_scale=.036
	glass.roughness=.178
	glass.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var upright:=ShaderMaterial.new()
	upright.shader=preload("res://shaders/farm_joinery.gdshader")
	upright.set_shader_parameter("albedo",m.oak.albedo_texture)
	upright.set_shader_parameter("normal_tex",m.oak.normal_texture)
	upright.set_shader_parameter("rough",m.oak.roughness_texture)
	upright.set_shader_parameter("finish",1)
	m["upright"]=upright
	var touch:=ShaderMaterial.new()
	touch.shader=preload("res://shaders/lake_shadow.gdshader")
	touch.set_shader_parameter("density",.437)
	m["touch"]=touch
	m.linen.albedo_color=Color("d2cbb5")
	m.linen.albedo_texture=m.lime.albedo_texture
	m.linen.uv1_triplanar=true
	m.linen.uv1_scale=Vector3.ONE*3.11
	for row in [["iron","3f403f",0],["pan","333637",1],["cream","e5ddca",2],["jar","75442a",3],["soy","582c20",3],["teal","365954",3],["splash","dddccf",4]]:
		var finish:=ShaderMaterial.new()
		finish.shader=preload("res://shaders/wok_cookware.gdshader")
		finish.set_shader_parameter("finish",row[2])
		finish.set_shader_parameter("pigment",Color(row[1]))
		m[row[0]]=finish
	var board:=ShaderMaterial.new()
	board.shader=preload("res://shaders/wok_board.gdshader")
	board.set_shader_parameter("timber",m.bamboo.albedo_texture)
	board.set_shader_parameter("n_tex",m.bamboo.normal_texture)
	board.set_shader_parameter("rough_tex",m.bamboo.roughness_texture)
	m["board"]=board
	# Match the grey masonry on the neighbouring north house.
	var brick:=ShaderMaterial.new()
	brick.shader=preload("res://shaders/farm_stone.gdshader")
	var prefix:="res://assets/farm_dark_brick_wall"
	brick.set_shader_parameter("albedo",load(prefix+"_Diffuse.jpg"))
	brick.set_shader_parameter("normal_tex",load(prefix+"_nor_gl.jpg"))
	brick.set_shader_parameter("rough",load(prefix+"_Rough.jpg"))
	brick.set_shader_parameter("scale",Vector3(.764,.879,.764))
	brick.set_shader_parameter("tint",Color("eadfca"))
	brick.set_shader_parameter("contrast",.646)
	brick.set_shader_parameter("strength",.713)
	m["gray_brick"]=brick
	var rime:=_tint("paper","fff0d1",.92)
	rime.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	rime.albedo_color=Color(.86,.81,.71,.682)
	for k in ["cake","slice"]:
		var dough_mat:=ShaderMaterial.new()
		dough_mat.shader=preload("res://shaders/wok_bread.gdshader")
		dough_mat.set_shader_parameter("part",["dough","cake","slice"].find(k))
		m[k]=dough_mat

func _shell(g:Geo)->void:
	# Grade to floor is fifteen centimetres. The tread ramp ends under the transom.
	g.box("stone",Vector3(7.957,.198,5.732),Vector3(0,.024,0.))
	g.box("black",Vector3(7.862,.04,5.66),Vector3(0,.107,0))
	for iz in range(-4,5):
		for ix in range(-6,7):
			g.box("slab",Vector3(.599,.034,.622),Vector3(ix*.604,F-.017,iz*.628))
	_solid(Vector3(0.,.021,0.),Vector3(7.954,.262,5.712))
	for i in 2:
		for j in range(-1,2):
			g.box("slab",Vector3(.775,.128,.312),Vector3(j*.779,F-.111-i*.054,2.975+i*.311))
	var rx:=atan2(.157,.688)
	_solid(Vector3(0,.031,3.162),Vector3(2.363,.106,.80),null,rx)
	for s in [-1.,1.]:
		var x:float=s*SIDE
		g.box("gray_brick",Vector3(.201,H,5.571),Vector3(x,H*.5,0.))
		g.box("lime",Vector3(.023,H-1.158,5.237),Vector3(s*(SIDE-.112),(H+1.158)*.5,0))
		g.box("oak",Vector3(.072,.087,5.231),Vector3(s*(SIDE-.12),1.144,0.))
		for j in 18:
			var w:=5.421-j*.299
			g.box("gray_brick",Vector3(.216,.093,w),Vector3(x,H+.042+j*.081,0.))
		_solid(Vector3(x,1.913,0.),Vector3(.245,3.879,5.573))
		# Front and rear assemblies are built around real openings.
		for z in [ZW,-ZW]:
			var z1:float=z+(.104 if z<0 else -.104)
			g.box("gray_brick",Vector3(2.715,1.046,.172),Vector3(2.345*s,.57,z))
			g.box("lime",Vector3(2.715,.107,.216),Vector3(2.345*s,1.053,z))
			g.box("lime",Vector3(2.715,.36,.18),Vector3(2.345*s,H-.176,z))
			for k in [-1.,1.]:
				var edge:float=s*(2.334+k*1.199)
				g.box("gray_brick",Vector3(.347,1.693,.172),Vector3(edge,1.892,z))
				g.box("upright",Vector3(.195,2.88,.215),Vector3(edge,1.57,z1))
		_solid(Vector3(2.354*s,1.577,ZW),Vector3(2.755,3.06,.221))
	g.box("gray_brick",Vector3(2.016,2.983,.172),Vector3(0.,1.524,-ZW))
	g.box("lime",Vector3(2.023,1.447,.073),Vector3(0.,2.213,-ZW+.118))
	_solid(Vector3(0,1.577,-ZW),Vector3(7.71,3.136,.354))
	g.box("post",Vector3(2.142,.587,.243),Vector3(0,2.763,ZW))
	_solid(Vector3(0,2.806,ZW),Vector3(2.284,.631,.241))
	_solid(Vector3(0.,3.661,0.),Vector3(7.87,.29,5.414))

func _roof(g:Geo)->void:
	for s in [-1.,1.]:
		var pitch:float=s*.414
		g.push_tr(Vector3(0.,3.686,1.78*s),0.,pitch)
		g.box("ceiling",Vector3(8.202,.125,3.832),Vector3.ZERO)
		g.box("roof_tile_dark",Vector3(8.295,.067,3.881),Vector3.UP*.096)
		for j in range(-22,23):
			var x:=j*.183
			g.cyl_between("roof_tile_gray",Vector3(x,.139,-1.94),Vector3(x,.139,1.94),.051,10)
			g.cyl_between("roof_tile_dark",Vector3(x,.139,s*1.88),Vector3(x,.139,s*1.983),.063,16)
			g.cyl_between("roof_tile_gray",Vector3(x,.139,s*1.979),Vector3(x,.139,s*1.99),.048,12)
			if j%2==0:g.box("post",Vector3(.099,.104,3.794),Vector3(x,-.093,0.))
		for j in range(-5,6):
			g.box("roof_slate",Vector3(8.212,.028,.038),Vector3(0.,.128,j*.341))
		g.box("oak",Vector3(8.347,.126,.105),Vector3(0.,-.06,s*1.912))
		g.box("lacquer",Vector3(8.357,.031,.113),Vector3(0.,-.115,s*1.911))
		for d in [-1.,1.]:
			g.box("gray_brick",Vector3(.16,.207,3.892),Vector3(d*4.124,.159,0.))
			g.box("roof_slate",Vector3(.191,.058,3.957),Vector3(d*4.124,.271,0.))
		g.pop()
	g.box("gray_brick",Vector3(8.302,.23,.214),Vector3(0.,4.538,0))
	g.cyl_between("roof_slate",Vector3(-4.217,4.682,0.),Vector3(4.217,4.682,0.),.108,14)
	for s in [-1.,1.]:
		g.box("stone",Vector3(.255,.162,.334),Vector3(4.107*s,4.694,0.))
		g.box("roof_tile_gray",Vector3(.271,.11,.366),Vector3(4.127*s,4.799,0.))
	g.box("gray_brick",Vector3(.53,1.92,.539),Vector3(.076,4.066,-2.175))
	for y in [4.138,4.827,5.]:
		g.box("stone",Vector3(.613,.089,.626),Vector3(.076,y,-2.175))
	g.box("black",Vector3(.431,.036,.416),Vector3(.076,5.046,-2.175))
	for i in [-1.,1.]:
		for j in [-1.,1.]:
			g.box("gray_brick",Vector3(.077,.268,.077),Vector3(.076+.221*i,5.141,-2.175+.221*j))
	g.box("stone",Vector3(.697,.051,.673),Vector3(.076,5.296,-2.175))

func _facade(g:Geo)->void:
	# Painted spring couplets flank a weathered horizontal shop sign.
	const WALL:=2.781
	g.box("post",Vector3(2.223,.463,.118),Vector3(0.,2.736,WALL+.044))
	g.box("teal",Vector3(2.126,.375,.01),Vector3(0.,2.737,WALL+.106))
	for s in [-1.,1.]:
		g.box("brass",Vector3(2.091,.01,.008),Vector3(0.,2.737+s*.174,WALL+.112))
		var x:float=s*1.158
		g.box("upright",Vector3(.22,2.371,.24),Vector3(x,1.336,WALL))
		g.box("red",Vector3(.182,1.792,.011),Vector3(x,1.32,WALL+.125))
		g.box("stone",Vector3(.274,.226,.295),Vector3(x,F+.113,WALL))
		for y in [.387,2.349]:
			g.box("copper",Vector3(.231,.042,.249),Vector3(x,y,WALL+.003))
		_txt("一\n灶\n烟\n霞\n千\n里\n暖" if s>0 else "满\n庭\n花\n月\n四\n时\n香",Vector3(x,1.32,WALL+.135),.154,"372218")
		for e in [-1.,1.]:
			g.sphere("brass",.013,Vector3(x+e*.069,2.189,WALL+.135),1.,8,4)
	_txt("柴  火  灶  房",Vector3(0.,2.738,WALL+.125),.265)
	# A tied bundle of kindling rests off to the south-west of the door.
	for z in [2.982,3.298]:
		g.box("oak",Vector3(1.855,.049,.083),Vector3(-2.641,.036,z))
	for layer in 6:
		for k in 11-layer:
			var p:=Vector3(-3.446+k*.161+.082*layer,.114+layer*.117,3.143)
			var edge:=p+Vector3(.014,0.,.266+rng.randf_range(-.033,.054))
			var r:=rng.randf_range(.067,.082)
			g.cyl_between("log",p-Vector3(0,0,.298),edge,r,10)
			g.cyl_between("oak",edge,edge+Vector3(0,0,.009),r*.901,10)
			if (k+layer)%3==1:g.cyl_between("bamboo",edge,edge+Vector3(0,0,.011),r*.68,10)
	for x in [-3.619,-1.922]:
		g.box("post",Vector3(.057,.655,.064),Vector3(x,.352,3.351))
	_solid(Vector3(-2.747,.356,3.137),Vector3(1.823,.714,.637))
	_turn(g,"jar",Vector3(2.727,.012,3.158),[[.2,0.],[.279,.186],[.312,.501],[.282,.659],[.252,.711],[.257,.744],[.229,.73],[.201,.53],[.19,.325]],24)
	g.cyl("teal",.232,.231,.021,Vector3(2.727,.686,3.158),24)
	g.torus("soy",.254,.017,Vector3(2.727,.733,3.158))
	g.cyl_between("bamboo",Vector3(2.653,.806,3.134),Vector3(3.213,.681,3.256),.014,9)
	g.blob("husk",Vector3(2.653,.795,3.134),Vector3(.119,.049,.108),18,8)
	_solid(Vector3(2.727,.383,3.158),Vector3(.58,.772,.58))
	_contact(Vector3(2.727,.013,3.158),Vector2(1.031,.913))

func _windows(g:Geo)->void:
	for z in [-ZW,ZW]:
		for x in [-2.334,2.334]:
			g.push_tr(Vector3(x,0.,z))
			g.card("pane",Vector3(0.,1.891,0.),Vector3.RIGHT*signf(z),Vector3.UP,1.068,.7815)
			for i in range(-3,4):
				var k:=i*.337
				g.box("upright",Vector3(.065 if i%3==0 else .029,1.643,.067),Vector3(k,1.901,0))
			for y in [1.121,1.46,2.26,2.645]:
				g.box("post",Vector3(2.074,.057,.066),Vector3(0,y,0))
			for y in [1.29,2.45]:
				for j in range(6):
					var k:=(j-2.5)*.337
					for a in [-1.,1.]:
						for side in [-1.,1.]:
							g.box("lacquer",Vector3(.017,.222,.034),Vector3(k+side*.081,y+a*.075,0.),0.,0.,a*side*PI*.25)
			g.box("oak",Vector3(2.154,.063,.372),Vector3(0.,1.112,0.))
			g.box("lacquer",Vector3(2.196,.037,.191),Vector3(0.,2.655,0))
			g.pop()

func _beams(g:Geo)->void:
	for z in [-2.677,2.677]:
		g.box("post",Vector3(8.22,.198,.285),Vector3(0.,3.011,z))
		g.box("oak",Vector3(8.229,.069,.326),Vector3(0.,2.953,z))
	g.box("post",Vector3(8.318,.191,.223),Vector3(0.,4.299,0))
	for x in [-3.582,-1.206,1.206,3.582]:
		g.box("post",Vector3(.175,.175,5.782),Vector3(x,3.074,0))
		g.box("oak",Vector3(.13,1.189,.163),Vector3(x,3.72,0))
		for s in [-1.,1.]:
			g.cyl_between("post",Vector3(x,3.113,1.672*s),Vector3(x,3.916,0.),.062,8)
			g.cyl_between("oak",Vector3(x,2.803,2.673*s),Vector3(x,3.01,3.184*s),.056,8)
			for d in [-1.,1.]:
				g.box("lacquer",Vector3(.32,.067,.343),Vector3(x+d*.052,2.859,2.68*s))
				g.box("brass",Vector3(.334,.016,.344),Vector3(x+d*.051,2.83,2.68*s))

func _sliders()->void:
	for s in [-1.,1.]:
		var n:=AnimatableBody3D.new()
		n.sync_to_physics=false
		n.position=Vector3(s*.509,F,ZW-.224)
		add_child(n)
		leaves.append(n)
		_solid(Vector3(0.,1.167,0.),Vector3(1.002,2.332,.107),n)
		var g:=Geo.new(m)
		g.box("door",Vector3(1.01,.957,.071),Vector3(0,.487,0))
		g.box("lacquer",Vector3(.837,.616,.084),Vector3(0,.473,0))
		g.box("door",Vector3(.747,.524,.09),Vector3(0,.473,0))
		for i in [-1.,1.]:
			g.box("upright",Vector3(.084,2.343,.111),Vector3(i*.461,1.189,0.))
		for y in [.094,.901,2.218,2.328]:
			g.box("post",Vector3(1.016,.105,.112),Vector3(0,y,0))
		g.box("paper",Vector3(.917,1.341,.017),Vector3(0,1.594,0.))
		for j in range(-2,3):
			g.box("lacquer",Vector3(.027,1.308,.065),Vector3(.14*j,1.59,0))
		for y in [1.068,1.318,1.568,1.818,2.068]:
			g.box("lacquer",Vector3(.888,.029,.067),Vector3(0,y,0))
		for a in [-1.,1.]:
			var p:=Vector3(-s*.367,1.064,.051*a)
			g.box("brass",Vector3(.157,.252,.026),p)
			for i in [-1.,1.]:
				g.cyl_between("copper",p+Vector3(0.,.092*i,0.),p+Vector3(0.,.092*i,.069*a),.012,12)
			g.cyl_between("copper",p+Vector3(0.,.098,.069*a),p+Vector3(0.,-.098,.069*a),.016,12)
		_batch(g,"WoodenPanel",74.,n)
	set_physics_process(false)

func _near_threshold()->bool:
	var p:Vector3=h.player.global_position-global_position
	return absf(p.x)<1.526 and absf(p.z-ZW+.224)<.854 and p.y<2.532 and p.y>-.52

func _physics_process(_delta:float)->void:
	if not door_open and door_busy and _near_threshold():
		_closing.kill()
		door_busy=false
		_door()

func _door()->String:
	if door_busy:return ""
	if door_open and _near_threshold():return "从门槛上退开一点再合门。"
	door_busy=true
	door_open=not door_open
	h.sound("door",global_position+DOOR)
	h.label("wok_door","合上灶房的门" if door_open else "推开灶房木门")
	set_physics_process(not door_open)
	_closing=create_tween().set_parallel(true).set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_closing.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in 2:_closing.tween_property(leaves[i],"position:x",(i*2-1)*(1.522 if door_open else .509),.64)
	_closing.chain().tween_callback(func():
		door_busy=false
		set_physics_process(false)
	)
	return "直走到灶台前，低头看铁铛。" if door_open else ""

func _lamp(pt:Vector3,reach:float,energy:float,tint:String,controlled:=true)->OmniLight3D:
	var l:=OmniLight3D.new()
	l.light_color=Color(tint)
	l.light_energy=energy
	l.omni_range=reach
	l.omni_attenuation=1.41
	l.position=pt
	l.distance_fade_enabled=true
	l.distance_fade_begin=16.
	l.distance_fade_length=11.
	add_child(l)
	if controlled:
		l.set_meta("power",energy)
		lamps.append(l)
	return l

func _lighting(g:Geo)->void:
	for x in [-1.796,1.796]:
		g.push_tr(Vector3(x,2.257,3.117))
		g.box("post",Vector3(.073,.054,.489),Vector3(0,.527,-.188))
		g.cyl("iron",.014,.014,.197,Vector3.UP*.333,10)
		g.cyl("copper",.049,.117,.088,Vector3.UP*.271,16)
		g.cyl("red",.143,.142,.059,Vector3.UP*.218,16)
		g.cyl("red",.143,.142,.059,Vector3.UP*-.279,16)
		_turn(g,"lamp",Vector3.ZERO,[[.112,-.225],[.161,-.166],[.193,.0],[.161,.166],[.112,.225]],18)
		for j in range(-3,4):
			var dy:=j*.061
			g.torus("brass",.191-.046*(dy/.183)**2,.003,Vector3.UP*dy,Basis.IDENTITY,18,5)
		for i in range(11):
			g.cyl("red",.005,.009,.143,Vector3(.041*sin(i*1.327),-.43,.041*cos(i*1.327)),6)
		g.pop()
		_lamp(Vector3(x,2.189,3.17),3.339,.743,"ffb86b",false)
	for p:Vector3 in [Vector3(-1.204,2.429,-1.177),Vector3(1.203,2.37,.963)]:
		g.push_tr(p)
		g.cyl("iron",.007,.007,.704,Vector3(0,.031,0),8)
		g.cyl("brass",.048,.04,.107,Vector3(0,.098,0),16)
		_turn(g,"teal",Vector3.ZERO,[[.045,.118],[.116,.078],[.231,.025],[.247,.009],[.249,-.018],[.235,-.018],[.221,.011],[.089,.058],[.035,.092]],32)
		g.torus("cream",.243,.006,Vector3.UP*-.019,Basis.IDENTITY,26,6)
		g.sphere("opal",.071,Vector3.UP*.01,1.39,21,9)
		g.pop()
		_lamp(p+Vector3.UP*-.197,4.451,2.094,"ffe1b7")
	_lamp(Vector3(.292,2.016,-1.514),3.04,1.62,"ffe2bd")
	_lamp(Vector3(2.845,2.153,-1.113),3.527,.431,"f4f7f3")
	fire_lamp=_lamp(Vector3(0,.568,-1.406),1.978,0.,"ff6d20",false)
	switch=Node3D.new()
	switch.position=Vector3(1.199,1.502,1.794)
	add_child(switch)
	g.cyl("rope",.0036,.0036,1.521,Vector3(1.199,1.502,1.794),7)
	g.cyl("copper",.066,.041,.063,Vector3(1.199,2.924,1.794),14)
	var gs:=Geo.new(m)
	_turn(gs,"bamboo",Vector3.ZERO,[[.001,-.088],[.021,-.071],[.026,-.046],[.014,-.022],[.009,.022]],15)
	gs.cyl("brass",.012,.013,.017,Vector3.UP*.012,12)
	gs.cyl("brass",.022,.022,.009,Vector3.UP*-.072,12)
	_batch(gs,"Switch",18.,switch)

func _toggle()->String:
	light_on=not light_on
	for l in lamps:l.light_energy=float(l.get_meta("power")) if light_on else 0.
	m.opal.emission_energy_multiplier=1.32 if light_on else .0
	var tug:=create_tween()
	tug.tween_property(switch,"position:y",1.474,.112)
	tug.tween_property(switch,"position:y",1.502,.26).set_trans(Tween.TRANS_ELASTIC)
	h.label("wok_lamp","关灶房吊灯" if light_on else "开灶房吊灯")
	h.sound("click",global_position+switch.position)
	return ""

func _turn(g:Geo,key:String,base:Vector3,profile:Array,segs:=24)->void:
	# Folded profiles allow a real inner rim and an open interior. Use smooth
	# normals on adjacent rings except at seams with a sharp bevel.
	var st:=g._tool(key+"|raw")
	var xf:=g._cur()
	var rings:=PackedVector2Array()
	var normals:=PackedVector2Array()
	for p in profile:rings.append(Vector2(p[0],p[1]))
	for j in range(1,rings.size()):
		var d:=rings[j]-rings[j-1]
		normals.append(Vector2(d.y,-d.x).normalized())
	var dirs:=PackedVector3Array()
	for i in segs+1:dirs.append(Vector3(cos(TAU*i/segs),0.,sin(TAU*i/segs)))
	for j in normals.size():
		var n0:=normals[j]
		var n1:=n0
		if j>0 and n0.dot(normals[j-1])>.44:n0=(n0+normals[j-1]).normalized()
		if j+1<normals.size() and n1.dot(normals[j+1])>.44:n1=(n1+normals[j+1]).normalized()
		for i in segs:
			for k in [0,1,3,0,3,2]:
				var side:=dirs[i+k%2]
				var p:=rings[j] if k<2 else rings[j+1]
				var normal:=n0 if k<2 else n1
				st.set_normal((xf.basis*(side*normal.x+Vector3.UP*normal.y)).normalized())
				st.set_uv(Vector2((i+k%2)/float(segs),p.y))
				st.add_vertex(xf*(base+side*p.x+Vector3.UP*p.y))

func _prop(key:String,at:Vector3,height:float,yaw:=0.,one:=-1,rx:=0.)->void:
	if not _layouts.has(key):_layouts[key]=[]
	_layouts[key].append([at,height,yaw,one,rx])

func _stream_props(dt:float)->void:
	# Hero objects (hearth, rolling pin, dough, plate, spatula) are always
	# available. Defer the 13 imported background scans until the lake comes
	# into view. Drain worker requests even if the visitor leaves mid-load.
	_prop_check-=dt
	if _prop_check<=0.:
		_prop_check=.214
		var d:float=h.player.camera.global_position.distance_squared_to(global_position)
		_close_to_room=d<12321. if not _close_to_room else d<27889.
		if not _close_to_room and _models.size() and _requested.is_empty():
			for node in _models:node.queue_free()
			_models.clear()
			_loaded.clear()
			_cycle=0
			_all_ready=false
	if _all_ready or (_requested.is_empty() and not _close_to_room):return
	if _close_to_room:
		while _requested.size()<2 and _cycle<_layouts.size():
			var key:String=_layouts.keys()[_cycle]
			_cycle+=1
			var path:="res://assets/wok_props/"+key+".glb"
			if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path,"PackedScene",false)==OK:
				_requested[key]=path
	for key in _requested.keys():
		var path:String=_requested[key]
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		_requested.erase(key)
		if status==ResourceLoader.THREAD_LOAD_LOADED:
			var source:=ResourceLoader.load_threaded_get(path)
			if source:
				_loaded[key]=source
				for args:Array in _layouts[key]:
					_models.append(_model(key,args[0],args[1],args[2],args[3],args[4]))
		break
	_all_ready=(_cycle>=_layouts.size() and _requested.is_empty())

func _model(key:String,at:Vector3,height:float,yaw:float,one:int,rx:float)->Node3D:
	var n:=Node3D.new()
	n.name=key
	add_child(n,true)
	var source:Node3D=_loaded[key].instantiate()
	n.add_child(source)
	source.rotation.x=rx
	var first:=true
	var bounds:=AABB()
	var chunks:=source.find_children("*","MeshInstance3D",true,false)
	for i in chunks.size():
		var mi:MeshInstance3D=chunks[i]
		if one>=0 and i!=one:
			mi.free()
			continue
		var xf:Transform3D=n.global_transform.affine_inverse()*mi.global_transform
		var box:AABB=xf*mi.mesh.get_aabb()
		bounds=box if first else bounds.merge(box)
		first=false
		mi.visibility_range_end=29.
		mi.visibility_range_end_margin=3.
	var c:=bounds.get_center()
	c.y=bounds.position.y
	source.position-=c
	n.scale=Vector3.ONE*height/maxf(.001,bounds.size.y)
	n.rotation.y=yaw
	n.position=at
	return n

func _stove(g:Geo)->void:
	# Deep rectangular hearth under the round casting. Firebox is inset so
	# the charcoal and poker remain visible even when looking down from above.
	g.box("gray_brick",Vector3(2.611,.74,.634),Vector3(0.,.536,-2.162))
	g.box("stone",Vector3(2.78,.089,.94),Vector3(0.,.197,-1.993))
	for s in [-1.,1.]:
		g.box("gray_brick",Vector3(1.034,.77,.337),Vector3(.826*s,.543,-1.717))
		g.box("slab",Vector3(.944,.067,.984),Vector3(.892*s,.919,-1.979))
		g.box("stone",Vector3(.959,.024,1.0),Vector3(.889*s,.869,-1.975))
		g.box("iron",Vector3(.027,.365,.053),Vector3(.32*s,.61,-1.52))
		for i in range(3):
			g.box("clay",Vector3(.096,.095,.081),Vector3(.378*s,.5+.099*i,-1.543))
	g.box("gray_brick",Vector3(.696,.204,.322),Vector3(0.,.321,-1.71))
	g.box("gray_brick",Vector3(.691,.139,.396),Vector3(0.,.851,-1.713))
	g.box("black",Vector3(.608,.348,.041),Vector3(0.,.605,-1.82))
	g.box("char",Vector3(.594,.061,.303),Vector3(0.,.439,-1.691))
	g.box("iron",Vector3(.714,.043,.074),Vector3(0.,.782,-1.539))
	g.box("iron",Vector3(.742,.057,.129),Vector3(0.,.419,-1.524))
	for i in range(-2,3):
		g.cyl_between("char",Vector3(.109*i,.482,-1.772),Vector3(.089*i,.492,-1.496+rng.randf_range(-.067,.045)),.047,9)
		g.cyl_between("iron",Vector3(.107*i,.43,-1.502),Vector3(.112*i,.579,-1.483),.011,9)
	g.box("stone",Vector3(.846,.069,.978),Vector3(0.,.926,-1.978))
	g.box("iron",Vector3(.854,.024,.993),Vector3(0.,.948,-1.979))
	for x in [-.398,.398]:
		for z in [-2.429,-1.526]:
			g.cyl("tin",.012,.013,.005,Vector3(x,.958,z),8)
	g.cyl("iron",.358,.379,.062,Vector3(0.,.962,-1.907),39)
	g.torus("black",.33,.025,Vector3(0.,1.021,-1.907),Basis.IDENTITY,42,7)
	g.torus("tin",.339,.007,Vector3(0.,1.033,-1.907),Basis.IDENTITY,44,6)
	g.push_tr(GRIDDLE)
	_turn(g,"pan",Vector3.ZERO,[[.0,-.055],[.203,-.05],[.245,-.039],[.281,.007],[.293,.039],[.291,.046],[.279,.046],[.261,.016],[.229,-.003],[.196,-.007],[.0,-.007]],48)
	g.torus("tin",.286,.005,Vector3(0.,.046,0.),Basis.IDENTITY,47,6)
	for s in [-1.,1.]:
		for d in [-1.,1.]:
			var pt:=Vector3(.266*s,.025,.035*d)
			g.cyl_between("tin",pt,pt+Vector3(.024*s,0.,0.),.012,11)

	for s in [-1.,1.]:
		var previous:=Vector3(.275*s,.026,-.045)
		for i in range(15):
			var theta:=PI*i/14.
			var pt:=Vector3((.28+.075*sin(theta))*s,.029+.046*sin(theta),-.048*cos(theta))
			g.cyl_between("iron",previous,pt,.009,9)
			previous=pt
	g.pop()
	# Smokestained hood, copper apron and flue disappear into the chimney.
	# Single folded metal shell with raised seams and hammered copper rivets.
	var low:=[Vector3(-.672,2.026,-1.551),Vector3(.672,2.026,-1.551),Vector3(.672,2.026,-2.442),Vector3(-.672,2.026,-2.442)]
	var high:=[Vector3(-.262,2.655,-1.997),Vector3(.262,2.655,-1.997),Vector3(.262,2.655,-2.441),Vector3(-.262,2.655,-2.441)]
	for i in 4:
		var j:=(i+1)%4
		g.quad("iron",high[i],high[j],low[j],low[i])
		g.cyl_between("tin",low[i],high[i],.009,8)
		g.cyl_between("copper",high[i],high[j],.014,9)
	g.box("iron",Vector3(.545,.046,.483),Vector3(.0,2.664,-2.224))
	for i in 11:
		var x:=.123*(i-5)
		g.sphere("tin",.009,Vector3(x,2.011,-1.512),1.,8,4)
	for x in [-.181,.181]:
		g.cyl_between("iron",Vector3(x,2.052,-1.561),Vector3(x,2.63,-1.973),.009,8)
	g.box("copper",Vector3(1.419,.066,.955),Vector3(.0,2.01,-1.993))
	g.box("black",Vector3(1.372,.049,.913),Vector3(.0,1.974,-1.993))
	g.box("opal",Vector3(.762,.019,.067),Vector3(.0,1.939,-1.616))
	g.cyl("iron",.182,.2,.833,Vector3(.036,2.626,-2.226),23)
	for y in [2.673,3.023,3.408]:g.cyl("copper",.202,.205,.036,Vector3(.036,y,-2.226),24)
	# Glazed tile splashback and a dark green ceramic edge.
	for y in 3:
		for x in range(-5,6):
			g.box("splash",Vector3(.166,.161,.043),Vector3(x*.171,1.034+y*.167,-2.451))
			if y==2 and x%2==0:
				g.box("teal",Vector3(.053,.053,.007),Vector3(x*.171,1.368,-2.426),0.,0.,.785)
				g.box("cream",Vector3(.032,.032,.007),Vector3(x*.171,1.368,-2.422),0.,0.,.785)
	g.box("teal",Vector3(1.892,.044,.059),Vector3(0.,1.462,-2.449))
	g.box("stone",Vector3(1.918,.532,.028),Vector3(0.,1.201,-2.48))
	g.box("board",Vector3(.585,.057,.626),BOARD-Vector3.UP*.029)
	_contact(Vector3(BOARD.x,.953,BOARD.z),Vector2(.858,.887))
	g.box("oak",Vector3(.536,.048,.644),BOARD-Vector3.UP*.031)
	for k in [-1.,1.]:
		g.box("copper",Vector3(.058,.057,.646),BOARD+Vector3(k*.225,-.033,0.))
	# Flour, fresh chopped chives and dry scallion skin on the kneading board.
	for i in 87:
		var a:=rng.randf_range(0.,TAU)
		var r:=rng.randf_range(.071,.266)
		var p:=BOARD+Vector3(r*cos(a),.001,r*sin(a))
		if i%6==0:
			g.box("green" if i%4 else "leaf",Vector3(.005,.002,.014),p,a)
		else:
			var grain:=rng.randf_range(.00077,.0029)
			g.blob("flour",p,Vector3(grain,.00097,grain*1.294),6,3)
	_plate(g,Vector3(DISH.x,.954,DISH.z))
	_contact(Vector3(DISH.x,.953,DISH.z),Vector2(.582,.54))
	_contact(Vector3(0.,F,-1.719),Vector2(4.05,1.46))
	_solid(Vector3(0.,.556,-1.976),Vector3(2.75,.884,.989))
	_solid(Vector3(0.,1.006,-1.935),Vector3(.7,.201,.755))

func _plate(g:Geo,p:Vector3)->void:
	_turn(g,"cream",p,[[.118,0.],[.123,.013],[.156,.021],[.222,.052],[.235,.071],[.228,.078],[.184,.055],[.142,.042],[.09,.041],[.001,.041]],44)
	for r in [.164,.218,.231]:
		g.torus("blue",r,.0023,p+Vector3.UP*(.05+(r-.164)*.377),Basis.IDENTITY,42,4)
	for i in 16:
		var ang:=TAU*i/16.
		var px:=p+Vector3(sin(ang)*.197,.063,cos(ang)*.197)
		g.push_tr(px,ang,-.4)
		g.blob("blue",Vector3.ZERO,Vector3(.004,.003,.011),8,4)
		for d in [-1.,1.]:
			g.push_tr(Vector3(d*.009,.0,.001),d*.576)
			g.blob("blue",Vector3.ZERO,Vector3(.003,.002,.009),8,4)
			g.pop()
		g.pop()

func _casework(g:Geo)->void:
	for x in [-2.411,2.411]:
		g.push_tr(Vector3(x,0.,-2.106))
		g.box("post",Vector3(2.01,.694,.586),Vector3(0.,.553,.0))
		for z in [-.28,.28]:
			for a in [-1.,1.]:
				g.box("oak",Vector3(.07,.786,.062),Vector3(a*.973,.544,z))
		for i in 3:
			var dx:=(i-1)*.64
			g.box("door",Vector3(.612,.423,.066),Vector3(dx,.499,.319))
			g.box("lacquer",Vector3(.533,.334,.047),Vector3(dx,.499,.37))
			g.box("door",Vector3(.478,.281,.035),Vector3(dx,.499,.392))
			g.box("oak",Vector3(.619,.141,.063),Vector3(dx,.797,.351))
			for y in [.577,.81]:
				g.cyl_between("brass",Vector3(dx,y,.382),Vector3(dx,y,.464),.013,11)
				g.sphere("brass",.024,Vector3(dx,y,.464),1.,10,5)
		g.box("elm",Vector3(2.085,.082,.731),Vector3(0.,.91,.019))
		g.box("bamboo",Vector3(2.094,.032,.739),Vector3(0.,.934,.019))
		g.pop()
		_solid(Vector3(x,.532,-2.079),Vector3(2.092,.846,.792))
		_contact(Vector3(x,F,-1.832),Vector2(2.812,1.267))
	# Plate dresser with open upper racks and paneled kickboards.
	g.push_tr(Vector3(3.341,0.,-.736),-PI*.5)
	g.box("door",Vector3(1.795,2.211,.056),Vector3(0,1.319,-.224))
	g.box("post",Vector3(1.787,.623,.481),Vector3(0.,.508,.025))
	for x in [-.878,.878]:
		g.box("oak",Vector3(.076,2.368,.521),Vector3(x,1.37,.013))
		for a in [-1.,1.]:g.box("post",Vector3(.097,.276,.09),Vector3(x,.281,a*.212))
	for i in 5:
		var y:=.839+i*.404
		g.box("bamboo",Vector3(1.802,.044,.537),Vector3(0.,y,.014))
		g.box("post",Vector3(1.924,.022,.558),Vector3(0.,y-.015,.019))
	for x in [-.411,.411]:
		g.box("oak",Vector3(.762,.496,.084),Vector3(x,.522,.281))
		g.box("door",Vector3(.662,.411,.028),Vector3(x,.522,.329))
		g.box("brass",Vector3(.076,.129,.016),Vector3(.136*signf(x),.583,.356))
		g.torus("brass",.044,.006,Vector3(.136*signf(x),.541,.389),Basis(Vector3.RIGHT,PI*.5),16,5)
	g.pop()
	_solid(Vector3(3.342,1.278,-.736),Vector3(.619,2.486,1.857))
	_contact(Vector3(3.164,F,-.736),Vector2(1.19,2.32))

func _bowl(g:Geo,p:Vector3,glaze:="cream",stripe:="blue")->void:
	_turn(g,glaze,p,[[.033,0.],[.036,.007],[.046,.012],[.069,.036],[.083,.069],[.086,.084],[.081,.085],[.076,.067],[.064,.037],[.043,.017],[.0,.016]],21)
	for y in [.072,.081]:
		g.torus(stripe,.085,.0015,p+Vector3.UP*y,Basis.IDENTITY,21,4)

func _pot(g:Geo,p:Vector3,glaze:String,mark:="",yaw:=0.)->void:
	g.push_tr(p,yaw)
	_turn(g,glaze,Vector3.ZERO,[[.072,0.],[.088,.021],[.101,.082],[.094,.16],[.074,.198],[.052,.208],[.052,.224],[.061,.225],[.061,.24],[.041,.24]],19)
	g.cyl("soy",.074,.066,.025,Vector3.UP*.24,20)
	g.cyl("jar",.059,.074,.011,Vector3.UP*.265,20)
	g.sphere("soy",.028,Vector3.UP*.282,.66,13,6)
	if not mark.is_empty():
		g.box("scroll",Vector3(.092,.106,.007),Vector3(0.,.122,.101),0.,0.,PI*.25)
		var xf:=g._cur()
		_txt(mark,xf*Vector3(0.,.121,.108),.057,"492214",xf.basis.get_euler().y)
	g.pop()

func _shelf(g:Geo)->void:
	g.push_tr(Vector3(3.341,0.,-.736),-PI*.5)
	for i in range(6):
		var x:float=(i-2.5)*.268
		var glaze:String=["jar","teal","soy"][i%3]
		_pot(g,Vector3(x,.863,.133),glaze,["米","面","盐","醋","酱","糖"][i],rng.randf_range(-.122,.103))
	for i in range(4):
		var p:=Vector3(-.699+i*.234,1.266,.124)
		for j in range(3+i%2):
			_bowl(g,p+Vector3.UP*.043*j,"enamel" if i%2 else "cream","teal" if i%2 else "blue")
	for i in range(7):
		g.push_tr(Vector3(.321+i*.068,1.411,.035),0.,0.,1.456)
		g.push(Transform3D(Basis.from_scale(Vector3.ONE*.619),Vector3.ZERO))
		_plate(g,Vector3.ZERO)
		g.pop()
		g.pop()
		g.box("oak",Vector3(.014,.124,.344),Vector3(.329+i*.068,1.316,.03))
	for i in range(7):
		var x:=i*.249-.738
		var p:=Vector3(x,1.669,.058)
		if i<4:
			_turn(g,"teal" if i%2 else "cream",p,[[.036,.0],[.052,.017],[.047,.104],[.038,.136],[.044,.189],[.048,.216],[.043,.221],[.037,.18]],18)
			g.torus("blue",.044,.003,p+Vector3.UP*.211,Basis.IDENTITY,18,4)
		else:_pot(g,p,"jar" if i%2 else "soy")
	for i in 4:
		var p:=Vector3(-.604+.399*i,2.074,.022)
		_turn(g,"teal" if i%2 else "jar",p,[[.087,.0],[.134,.043],[.143,.127],[.127,.223],[.086,.272],[.097,.306],[.082,.303]],18)
		g.cyl("red",.111,.124,.024,p+Vector3.UP*.306,16)
		g.cyl("rope",.119,.117,.01,p+Vector3.UP*.295,17)
	g.pop()
	for i in range(2):
		var p:=Vector3(.957+i*.231,.955,-2.248)
		_pot(g,p,"soy" if i else "jar","醋" if i else "油",-.214)
		_contact(Vector3(p.x,.953,p.z),Vector2(.295,.274),.862)

func _cure(g:Geo)->void:
	# Strings of dried red peppers, braided garlic and corn hung from the eaves.
	for pos:Vector3 in [Vector3(-3.331,2.787,3.037),Vector3(3.331,2.787,3.037),Vector3(-3.347,2.773,-1.412),Vector3(2.119,2.767,-2.329)]:
		for k in 3:
			var p:=pos+Vector3((k-1)*.209,-.073*k,0)
			g.cyl_between("rope",p+Vector3.UP*.34,p-Vector3.UP*.792,.006,7)
			for j in range(11):
				var a:=rng.randf_range(-.18,.21)+j*2.398
				var r:=Vector3(.038*cos(a),0.,.038*sin(a))
				var b:=p+Vector3.DOWN*(.163+j*.052)
				g.cyl_between("rope",b+Vector3.UP*.023,b+r,.003,5)
				g.push_tr(b+r,a,.122*sin(a),.61*cos(a))
				if k==2:
					g.blob("garlic",Vector3(0,-.033,0),Vector3(.033,.032,.032),9,5)
					for i in 5:
						var clove:=Vector3(.024*cos(i*1.257),-.035,.022*sin(i*1.257))
						g.blob("garlic",clove,Vector3(.017,.024,.012),7,4)
					g.cyl("rope",.009,.006,.026,Vector3.UP*-.011,6)
				else:
					var key:String=["chili","blood","red"][j%3]
					g.cyl("leaf",.005,.013,.026,Vector3.UP*-.021,6)
					_turn(g,key,Vector3(0,-.129,0),[[.001,.0],[.006,.029],[.012,.061],[.017,.097],[.015,.113],[.008,.114]],7)
				g.pop()
	# A recipe written on paper in a timber frame above the preparation shelf.
	g.push_tr(Vector3(-3.583,1.67,-.193),PI*.5)
	g.box("door",Vector3(.733,1.029,.052),Vector3.ZERO)
	g.box("scroll",Vector3(.651,.952,.009),Vector3(0.,0.,.03))
	for i in [-1.,1.]:
		g.box("blood",Vector3(.581,.004,.005),Vector3(0.,i*.432,.038))
		g.box("blood",Vector3(.004,.867,.005),Vector3(i*.29,0.,.038))
	g.box("red",Vector3(.096,.096,.01),Vector3(.217,-.349,.043))
	g.pop()
	_txt("葱  花  饼",Vector3(-3.543,1.964,-.193),.095,"5c3024",PI*.5)
	_txt("温水和面，醒透\n\n抹油撒葱，卷层\n\n热铛慢烙，两面金黄",Vector3(-3.542,1.653,-.193),.047,"3a2a22",PI*.5)
	_txt("家传",Vector3(-3.532,1.32,-.41),.039,"f3c896",PI*.5)

func _table(g:Geo)->void:
	# Round elm table, low square stools and a bowl of autumn fruit by the window.
	var p:=Vector3(2.416,F,1.299)
	g.push_tr(p)
	for i in [-1.,1.]:
		for j in [-1.,1.]:
			var leg:=Vector3(.303*i,0.,.303*j)
			_turn(g,"post",leg,[[.042,.0],[.04,.047],[.027,.058],[.041,.081],[.035,.297],[.034,.591],[.066,.692],[.057,.737]],11)
		for y in [.196,.61]:
			g.box("oak",Vector3(.051,.068,.61),Vector3(.303*i,y,0.))
			g.box("oak",Vector3(.61,.068,.051),Vector3(0.,y,.303*i))
	g.cyl("oak",.604,.56,.087,Vector3.UP*.661,36)
	g.cyl("elm",.638,.648,.049,Vector3.UP*.744,48)
	g.torus("post",.636,.012,Vector3.UP*.781,Basis.IDENTITY,44,5)
	for i in [-1.,1.]:
		_bowl(g,Vector3(.359*i,.794,-.117))
		_contact(p+Vector3(.359*i,.793,-.117),Vector2(.208,.178),.631)
		for j in [-1.,1.]:
			g.cyl_between("bamboo",Vector3(.323*i,.803,.132+j*.011),Vector3(.071*i,.804,.128+j*.014),.004,6)
		g.box("teal",Vector3(.014,.012,.061),Vector3(.103*i,.799,.13))
	g.pop()
	_prop("wooden_bowl_01",p+Vector3(0.,.795,-.061),.109)
	_contact(p+Vector3(0.,.793,-.061),Vector2(.398,.36))
	for i in 4:
		var a:=i*1.571
		_prop("food_apple_01" if i%2 else "food_pomegranate_01",p+Vector3(.083*cos(a),.864,-.061+.08*sin(a)),.091,a)
	_prop("food_pears_asian_01",p+Vector3(0.,.914,-.061),.112,.75,0)
	_solid(p+Vector3.UP*.397,Vector3(1.189,.794,1.154))
	_contact(p,Vector2(2.367,1.722),.481)
	for foot:Vector3 in [Vector3(1.651,F,.908),Vector3(2.99,F,1.884)]:
		g.push_tr(foot,.399)
		for s in [-1.,1.]:
			for j in [-1.,1.]:
				g.box("post",Vector3(.048,.417,.048),Vector3(.145*s,.213,.15*j))
			g.box("oak",Vector3(.343,.041,.043),Vector3(0,.164,s*.151))
			g.box("oak",Vector3(.041,.041,.325),Vector3(s*.149,.186,0.))
		g.box("elm",Vector3(.407,.063,.409),Vector3.UP*.446)
		g.pop()
		_solid(foot+Vector3.UP*.231,Vector3(.467,.49,.459))
		_contact(foot,Vector2(.708,.661))
	# Workspace by the western gable.
	g.push_tr(Vector3(-3.25,F,.193))
	for s in [-1.,1.]:
		for j in [-1.,1.]:
			g.box("post",Vector3(.067,.739,.063),Vector3(s*.243,.373,j*1.329))
		g.box("oak",Vector3(.683,.133,.049),Vector3(0.,.61,s*1.333))
	g.box("elm",Vector3(.691,.077,2.809),Vector3(0.,.777,0.))
	g.box("oak",Vector3(.603,.051,2.722),Vector3(0.,.215,0.))
	g.pop()
	_solid(Vector3(-3.25,.578,.193),Vector3(.72,.827,2.812))
	_contact(Vector3(-3.19,F,.22),Vector2(1.11,3.63))

func _market(g:Geo)->void:
	const TOP:=.969
	_prop("wicker_basket_01",Vector3(-3.249,TOP,.652),.139,-.128)
	_contact(Vector3(-3.249,TOP,.652),Vector2(.588,.465))
	for i in 7:
		var a:=TAU*i/7.
		_prop("yellow_onion" if i%3 else "sweet_potato",Vector3(-3.247+.112*sin(a),TOP+.045,.647+.098*cos(a)),.105,a)
	_prop("food_ginger_01",Vector3(-3.225,TOP+.128,.674),.071,.239,-1,PI*.5)
	_prop("wooden_broom",Vector3(-3.459,F,1.973),1.197,-.966)
	_prop("wooden_cutting_board",Vector3(-3.213,TOP,-.69),.055,1.452)
	_prop("brass_pan_01",Vector3(-3.203,TOP,1.273),.061,.633)
	_prop("pot_enamel_01",Vector3(-3.269,.395,.508),.22,-.224)
	_prop("wooden_bowl_01",Vector3(-3.231,.395,-.374),.112)
	_prop("wooden_spoon",Vector3(-3.253,TOP,-.19),.028,-.174)
	_prop("pot_enamel_01",Vector3(-3.232,.395,-.886),.217,.213)
	_prop("brass_pan_01",Vector3(-3.251,.395,1.026),.049,1.537)
	_prop("wicker_basket_01",Vector3(-2.611,.952,-2.046),.133,-.083)
	_contact(Vector3(-2.611,.952,-2.046),Vector2(.549,.403),.834)
	for j in 5:
		var a:=TAU*j/5.
		_prop("sweet_potato",Vector3(-2.605+.115*sin(a),.995,-2.046+.072*cos(a)),.131,a)
	_prop("wooden_cutting_board",Vector3(-1.854,.954,-2.056),.045,.286)
	_prop("food_ginger_01",Vector3(-1.896,1.,-2.122),.043,.088,-1,PI*.5)
	# Chopping cleaver, spring onions, brush jar and hand-thrown pickle crocks.
	g.push_tr(Vector3(-1.932,1.011,-1.992),.283)
	g.box("tin",Vector3(.204,.009,.095),Vector3(0,0,0.))
	g.box("iron",Vector3(.208,.012,.011),Vector3(0.,0.,-.047))
	g.cyl_between("post",Vector3(.087,0.,-.021),Vector3(.251,0.,-.022),.016,11)
	for x in [.13,.21]:g.sphere("brass",.005,Vector3(x,.013,-.02),.4,7,4)
	g.pop()
	for i in range(7):
		var a:=rng.randf_range(-.1,.13)
		var b:=Vector3(-3.294+.027*i,1.034,-.49)
		g.cyl_between("cream",b,b+Vector3(0,.008,-.152),.012,8)
		for s in [-1.,1.]:
			g.cyl_between("green" if i%2 else "leaf",b+Vector3(.0,.008,-.144),b+Vector3(a,.031+.014*s,-.37+.026*s),.009,7)
	for i in 3:
		var p:=Vector3(-2.632+.477*i,F,2.047)
		_turn(g,"jar" if i%2 else "soy",p,[[.122,.0],[.193,.13],[.213,.36],[.19,.478],[.128,.526],[.12,.573]],21)
		g.cyl("red",.152,.175,.039,p+Vector3.UP*.55,21)
		g.torus("rope",.153,.008,p+Vector3.UP*.572,Basis.IDENTITY,19,5)
		_contact(p,Vector2(.634,.542))
	_solid(Vector3(-2.138,.429,2.052),Vector3(1.367,.572,.447))

func _herb_mug(g:Geo)->void:
	# An enamel mug of scallion ends re-rooting on the deep inner sill.
	var p:=Vector3(-2.762,1.144,-2.533)
	_turn(g,"enamel",p,[[.041,.0],[.046,.004],[.048,.013],[.049,.095],[.052,.097],[.052,.102],[.046,.103],[.044,.089],[.043,.012],[.0,.009]],22)
	g.torus("blue",.05,.003,p+Vector3.UP*.1,Basis.IDENTITY,21,5)
	g.torus("blue",.046,.0017,p+Vector3.UP*.012,Basis.IDENTITY,19,4)
	g.torus("enamel",.03,.004,p+Vector3(.064,.054,.0),Basis(Vector3.RIGHT,PI*.5),17,5)
	g.cyl("teal",.043,.042,.003,p+Vector3.UP*.083,20)
	var shadow:=p+Vector3.UP*.002
	g.card("touch",shadow,Vector3.RIGHT,Vector3.FORWARD,.08,.062)
	for j in 4:
		var r:=Vector3(.022*cos(j*1.57),0.,.022*sin(j*1.57))
		var bulb:=p+r+Vector3.UP*.091
		g.blob("garlic",bulb,Vector3(.014,.028,.014),9,5)
		var neck:=bulb+Vector3.UP*(.053+.009*sin(j*2.74))+r*.4
		g.cyl_between("cream",bulb,neck,.009,8)
		for leaf in 3:
			var a:=j*2.398+leaf*1.46
			var reach:=Vector3(.074*cos(a),.19+.075*sin(a*2.175),.068+.053*sin(a))
			var prev:=neck
			for k in range(1,6):
				var t:=k*.2
				var tip:=neck+Vector3(t*t*reach.x,reach.y*t-.04*pow(t,4.),reach.z*t*t)
				var key:="seeds" if k==1 else ("green" if j%2 else "leaf")
				g.cyl_between(key,prev,tip,.0061-.0037*t,6)
				prev=tip

func _drying_cloth(g:Geo)->void:
	# Support arms are fixed to the rail between drawer knobs. Both
	# overlapping ends of the towel hang clear of the lower doors.
	var p:=Vector3(-2.73,.818,-1.609)
	g.cyl_between("copper",p+Vector3.LEFT*.193,p+Vector3.RIGHT*.193,.012,10)
	for side in [-1.,1.]:
		var foot:=p+Vector3(side*.188,0.,-.088)
		g.cyl_between("brass",foot,foot+Vector3.BACK*.014,.026,11)
		g.cyl_between("copper",foot+Vector3.BACK*.009,foot+Vector3.BACK*.092,.011,10)
	var grid:=[]
	for i in 21:
		var u:=i*.05
		var row:=[]
		var folds:=.008*sin(TAU*3.45*u)+.004*cos(TAU*6.08*u)
		for j in 21:
			var arc:=clampf((j-7)/6.,0.,1.)*PI
			var v:=(j-7)/7. if j<7 else maxf(0.,(j-13)/7.)
			var t:=absf(v)
			var shift:=.012*t*sin(u*5.+v*1.74)
			var x:=(u-.5)*(.273+.018*t)+shift
			var y:=.019*sin(arc)-t*(.198 if v<0. else .351)+t*.012*cos(u*7.09+v)
			var z:=-.019*cos(arc)+folds*(.22+t)+.009*t*sin(PI*v)
			row.append(p+Vector3(x,y,z))
		grid.append(row)
	Cloth.sew(g,grid,"linen",{1:"indigo",3:"rag",16:"rag",18:"indigo"})
	for j in 7:
		var a:Vector3=grid[j*3+1][20]
		g.cyl_between("linen",a,a+Vector3(.002,-.011,.003),.0018,5)
	g.card("touch",p+Vector3(0.,-.172,-.078),Vector3.RIGHT,Vector3.UP,.243,.281)

func _kitchen_shadows(g:Geo)->void:
	# Reuse one batched soft contact material instead of a light or a
	# separate transparent mesh for every glass, plate and cupboard foot.
	for sign in [-1.,1.]:
		g.card("touch",Vector3(sign*2.414,F+.003,-1.728),Vector3.RIGHT,Vector3.FORWARD,1.298,.27)
		for j in [-1.,1.]:
			g.card("touch",Vector3(2.416+.303*sign,F+.004,1.299+.303*j),Vector3.RIGHT,Vector3.FORWARD,.133,.127)
	for j in range(6):
		var p:=Vector3(3.207,.864,-.736+(j-2.5)*.268)
		g.card("touch",p,Vector3.RIGHT,Vector3.FORWARD,.141,.123)
	for j in 4:
		g.card("touch",Vector3(3.22,1.268,-1.435+j*.234),Vector3.RIGHT,Vector3.FORWARD,.119,.103)
		g.card("touch",Vector3(3.317,2.076,-1.34+j*.399),Vector3.RIGHT,Vector3.FORWARD,.21,.195)
	g.card("touch",Vector3(.015,F+.004,-1.512),Vector3.RIGHT,Vector3.FORWARD,1.91,.336)

func _tools(g:Geo)->void:
	for i in range(2):
		var p:=Vector3(-1.166+i*.251,.956,-2.272)
		_bowl(g,p)
		_contact(Vector3(p.x,.953,p.z),Vector2(.208,.181),.568)
		if i:
			g.blob("flour",p+Vector3.UP*.062,Vector3(.066,.025,.066),18,7)
		else:
			g.cyl("leaf",.072,.068,.009,p+Vector3.UP*.064,17)
			for k in 54:
				var a:=k*2.39
				var v:=sqrt(k/54.)*.063
				g.box("green" if k%3 else "seeds",Vector3(.01,.005,.014),p+Vector3(cos(a)*v,.075+sin(k*2.11)*.004,sin(a)*v),a)
	for i in range(2):
		var x:float=-.747 if i==0 else .734
		g.cyl_between("iron",Vector3(x-.202,1.796,-2.374),Vector3(x+.181,1.796,-2.374),.011,10)
		for side in [-1.,1.]:
			g.cyl_between("iron",Vector3(x+side*.155,1.796,-2.374),Vector3(x+side*.155,1.796,-2.529),.009,8)
		for j in 3:
			var at:=Vector3(x+(j-1)*.146,1.768,-2.367)
			g.torus("brass",.029,.006,at,Basis(Vector3.RIGHT,PI*.5),14,5)
			g.cyl_between("post",at-Vector3.UP*.029,at-Vector3.UP*.154,.015,10)
			g.cyl_between("tin",at-Vector3.UP*.132,at-Vector3.UP*.284,.009,10)
			if (i+j)%2==0:
				g.blob("tin",at-Vector3.UP*.306,Vector3(.042,.051,.018),14,7)
			else:
				g.box("tin",Vector3(.083,.094,.012),at-Vector3.UP*.316,0.,.09)
	_turn(g,"teal",Vector3(1.173,.954,-1.84),[[.044,.0],[.061,.013],[.068,.149],[.073,.161],[.061,.164],[.056,.116],[.001,.084]],23)
	for i in 9:
		var p:=Vector3(.043*cos(i*2.399),0.,.042*sin(i*2.399))
		var start:=Vector3(1.173,1.055,-1.84)
		g.cyl_between("bamboo" if i%3 else "post",start+p*.51,start+p*1.531+Vector3.UP*(.195+.022*sin(i)),.005,6)

func _billboard(parent:Node3D,p:Vector3,sz:Vector2,fire:=false)->void:
	var plane:=QuadMesh.new()
	plane.size=sz
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/wok_fire.gdshader") if fire else preload("res://shaders/lake_vapour.gdshader")
	plane.material=mat
	var o:=MeshInstance3D.new()
	o.mesh=plane
	o.position=p
	o.extra_cull_margin=sz.y
	o.visibility_range_end=38. if sz.y<1. else 95.
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(o)

func _animations()->void:
	flame=Node3D.new()
	mist=Node3D.new()
	plume=Node3D.new()
	for n in [flame,mist,plume,cake,point,peel,pin,pair]:
		add_child(n)
		n.hide()
	for i in range(3):
		_billboard(mist,Vector3(.089*(i-1),.281-.034*i,.064*cos(i)),Vector2(.328,.478-.042*i))
	for i in range(2):
		_billboard(plume,Vector3(-.022+.217*i,5.876-.114*i,-2.182),Vector2(1.927,1.818))
	_billboard(flame,Vector3(0.,.576,-1.566),Vector2(.589,.381),true)
	_billboard(flame,Vector3(.053,.584,-1.691),Vector2(.446,.42),true)
	var g:=Geo.new(m)
	for i in 19:
		var a:=rng.randf_range(-.276,.276)
		var b:=rng.randf_range(-1.736,-1.525)
		g.blob("coal",Vector3(a,.499,b),Vector3(.033,.017,.029),7,4)
	_batch(g,"HotCinders",12.,flame,false)
	for item in [["cake",cake],["slice",point]]:
		var key:String=item[0]
		_flatbread(g,key,key=="slice")
		_batch(g,"ScallionFlatbread",16.,item[1])
	# The rolling pin sits just outside the board when not in use.
	g.cyl_between("bamboo",Vector3(-.177,0.,0.),Vector3(.177,0.,0.),.026,22)
	for s in [-1.,1.]:
		g.cyl_between("oak",Vector3(.17*s,0.,0.),Vector3(.264*s,0.,0.),.014,14)
		for k in [1.,2.]:g.cyl_between("lacquer",Vector3((.162-.007*k)*s,0.,0.),Vector3((.158-.007*k)*s,0.,0.),.0265,16)
	_batch(g,"RollingPin",19.,pin)
	# Round broad peel with a slight downturned lip.
	g.cyl("tin",.144,.141,.006,Vector3.UP*-.004,31)
	g.cyl_between("tin",Vector3(0.,0.,.102),Vector3(0.,.114,.31),.009,12)
	g.cyl_between("post",Vector3(0.,.114,.302),Vector3(0.,.18,.507),.017,14)
	g.cyl_between("brass",Vector3(0.,.122,.32),Vector3(0.,.126,.331),.018,12)
	_batch(g,"Spatula",12.,peel)
	# The tips close around a triangular piece.
	for i in [-1.,1.]:
		var q:=Vector3(.187,i*.034+.046,.282)
		g.cyl_between("bamboo",Vector3(.03,i*.013,.104),q,.0046,9)
		g.cyl_between("lacquer",q,q+Vector3(.043,.012,.04),.006,10)
	_batch(g,"Chopsticks",11.,pair)
	_rig_hands()
	_reset_board()

func _flatbread(g:Geo,key:String,portion:bool)->void:
	# Many concentric rings let pockets of steam actually lift the sheet.
	# Closing the two radial faces also exposes layers inside the first bite.
	var ring:=[]
	for i in 15:
		var r:=.0001+i*.0106
		ring.append([r,-.012+.00087*pow(r/.149,3.)])
	ring.append_array([[.162,-.009],[.169,-.006],[.172,-.003],[.172,.004],[.168,.009],[.157,.011]])
	for i in range(14,-1,-1):
		var r:=.0001+i*.0106
		ring.append([r,.0124-.00072*pow(r/.149,3.)])
	_turn(g,key,Vector3.ZERO,ring,86)
	var st:=g._tool(key+"|raw")
	for s:float in [-1.,1.]:
		var d:=Vector3(.415*s,.0,1. if portion else -1.).normalized()
		var normal:=Vector3(s,.0,-.415*d.z/absf(d.z)).normalized()*(1. if portion else -1.)
		for j in 19:
			for vertex in [0,1,3,0,3,2]:
				var t:float=(j+vertex%2)/19.
				var y:=(-.0115 if vertex<2 else .012)*(1.-.49*smoothstep(.896,1.,t))
				st.set_normal(normal)
				st.set_uv(Vector2(-1.,t))
				st.add_vertex(d*(.0001+.1703*t)+Vector3.UP*y)

func _rig_hands()->void:
	# Keep the same tool grip and wrist anchors while sharing the ferryman's
	# continuous hand mesh and sewn lower sleeves across all first-person work.
	for s:float in [1.,-1.]:
		var hand:=Node3D.new()
		var arm:=Node3D.new()
		add_child(hand)
		add_child(arm)
		hands.append(hand)
		arms.append(arm)
		var tailor:=preload("res://scripts/oarsman.gd").new()
		tailor.side=s
		var glove:=MeshInstance3D.new()
		glove.mesh=tailor.PAIR.get_meta("right" if s>0. else "left")
		glove.name="Grip"
		glove.visibility_range_end=4.7
		glove.position=Vector3(.012*s,.006,.007)
		hand.add_child(glove)
		var cuff:=MeshInstance3D.new()
		cuff.mesh=tailor._sew(true)
		cuff.name="CottonSleeve"
		cuff.visibility_range_end=4.7
		arm.add_child(cuff)
		hand.hide()
		arm.hide()

func _grasp(i:int,world_pt:Vector3,basis:Basis,alpha:float)->void:
	var camera:=h.player.camera as Camera3D
	var view:=camera.global_transform
	view.origin-=global_position
	var signx:=1. if i==0 else -1.
	var hand:=hands[i]
	var arm:=arms[i]
	if _far or alpha<.002 or view.origin.distance_squared_to(world_pt)>5.:
		hand.hide()
		arm.hide()
		return
	var home:=view*Vector3(signx*.269,-.387,-.099)
	var anchor:=home.lerp(world_pt,alpha)+Vector3.UP*(.087*sin(alpha*PI))
	hand.transform=Transform3D(basis,anchor)
	var wrist:=hand.transform*Vector3(.032*signx,.026,.086)
	var elbow:=view*Vector3(signx*.232,-.352,.128)
	var axis:=elbow-wrist
	var rot:=Basis(Quaternion(Vector3.UP,axis.normalized()))
	arm.transform=Transform3D(rot*Basis.from_scale(Vector3(1.,clampf(axis.length(),.1,1.37),1.)),wrist)
	hand.show()
	arm.show()

func _reset_board()->void:
	cake.show()
	cake.position=BOARD+Vector3.UP*.045
	cake.scale=Vector3(.459,3.633,.459)
	point.hide()
	pin.position=BOARD+Vector3(.018,.026,.268)
	pin.show()
	m.cake.set_shader_parameter("cut",false)
	m.cake.set_shader_parameter("baked",.0)
	m.slice.set_shader_parameter("baked",1.)
	peel.hide()
	pair.hide()
	flame.hide()
	mist.hide()
	plume.hide()
	fired=false
	_bite_end=false
	fire_lamp.light_energy=0.
	_burning=0.
	_frying=0.
	for n in arms+hands:n.hide()

func produce(editor)->void:
	greens.supply(editor)

func _cook()->String:
	if cooking or greens.busy:return ""
	cooking=true
	_started=true
	_last_sound=0
	_far=false
	match recipe:
		0:
			h.sound("fire",global_position+GRIDDLE-Vector3.UP*.512)
		1:_clatter("roll",BOARD,-11.)
		2,3,4:_clatter("scrape",GRIDDLE,-11.)
		5:_clatter("plate",DISH,-8.)
	var tween:=create_tween()
	tween.tween_method(_work,0.,1.,LENGTH[recipe])
	tween.tween_callback(_done)
	return ""

func _done()->void:
	_work(1.)
	for n in arms+hands:n.hide()
	pair.hide()
	peel.hide()
	point.hide()
	var message:String=COMMENTS[recipe]
	if recipe==4 and not _far:
		var paid:String=h.market.cooking_feedback()
		if paid!="":message=paid
	recipe=(recipe+1)%NAMES.size()
	h.label("wok_stove",NAMES[recipe])
	h.actions["wok_stove"].point=global_position+SPOTS[recipe]
	if recipe==0:_reset_board()
	cooking=false
	if not _far and h.player.global_position.distance_to(global_position)<5.1:
		h.hud.show_toast(message,1.97)

func _work(t:float)->void:
	if _far or h.player.global_position.distance_squared_to(global_position)>36.:
		_far=true
		for n in arms+hands:n.hide()
	match recipe:
		0:
			if t>.13:
				fired=true
				flame.show()
				plume.show()
				_burning=smoothstep(.13,.71,t)
		1:_roll(t)
		2,3,4:_turn_over(t)
		5:_taste(t)

func _roll(t:float)->void:
	var grip:=smoothstep(0.,.156,t)*(1.-smoothstep(.857,1.,t))
	var roll:=smoothstep(.142,.876,t)
	var r:=smoothstep(.131,.715,t)
	var w:=lerpf(.459,1.,r)
	var sy:=lerpf(3.633,1.,r)
	cake.position=BOARD+Vector3.UP*(.012*sy+.001)
	cake.scale=Vector3(w,sy,w)
	var a:=lerpf(.268,.121,smoothstep(.146,.184,t)*(1.-smoothstep(.831,.866,t)))
	var travel:=a*cos(TAU*3.0*roll)
	var top:=1.-smoothstep(.129,.223,absf(travel))
	pin.position=BOARD+Vector3(0.,.026+top*.024*sy,travel)
	pin.rotation.x=(travel-.268)*26.1
	for i in 2:_grasp(i,pin.position+Vector3.RIGHT*(.214 if i==0 else -.214),Basis.IDENTITY,grip)

func _turn_over(t:float)->void:
	var src:Vector3=BOARD+Vector3.UP*.013 if recipe==2 else GRIDDLE+Vector3.UP*.014
	var dst:Vector3=DISH+Vector3.UP*.014 if recipe==4 else GRIDDLE+Vector3.UP*.014
	var sweep:=smoothstep(.221,.568,t)
	var carry:=smoothstep(.022,.209,t)*(1.-smoothstep(.601,.78,t))
	var air:=sin(sweep*PI)
	if recipe==3:dst.y+=.003
	var cur:=src.lerp(dst,sweep)+Vector3.UP*air*(.292 if recipe==3 else .158)
	cake.position=cur
	cake.rotation.x=(sweep*PI if recipe==3 else (PI if recipe==4 else 0.))
	cake.rotation.z=-.054*sin(sweep*TAU)
	peel.position=cur-Vector3.UP*.014+Vector3(.159,-.183,.561)*(1.-carry)
	peel.visible=t>.016 and t<.779
	if recipe==3:
		peel.position.y-=.164*air
		peel.rotation.x=-.16*air
	var basis:=Basis(Vector3.RIGHT,-.265)*Basis(Vector3.UP,-1.383)
	_grasp(0,peel.position+Vector3(0.,.151,.423),basis,carry)
	if t>.553 and _last_sound==0:
		_last_sound=1
		_clatter("plate" if recipe==4 else "scrape",dst,-10.)
	if recipe==2:
		_frying=smoothstep(.587,.715,t)
		m.cake.set_shader_parameter("baked",.493*smoothstep(.614,.997,t))
		mist.visible=t>.614
	elif recipe==3:
		m.cake.set_shader_parameter("baked",.493+.507*smoothstep(.407,.947,t))
		mist.visible=t<.249 or t>.493
	else:
		_burning=1.-smoothstep(.144,.758,t)
		_frying=1.-smoothstep(.187,.761,t)
		if t>.737:
			fired=false
			plume.hide()
			flame.hide()
			fire_lamp.light_energy=0.
	mist.position=cur+Vector3.UP*.032

func _taste(t:float)->void:
	if _far:return
	var view:Transform3D=h.player.camera.global_transform
	view.origin-=global_position
	var start:=DISH+Vector3.UP*.015
	var eye:=view.origin
	if eye.distance_squared_to(start)>6.25:
		_far=true
		pair.hide()
		point.hide()
		return
	var pickup:=smoothstep(.192,.548,t)
	var grip:=smoothstep(.019,.198,t)*(1.-smoothstep(.744,.951,t))
	var target:=view*Vector3(.0,-.087,-.204)
	var arc:=sin(PI*pickup)*.116
	var pos:=start.lerp(target,pickup)+Vector3.UP*arc
	var facing:=view.basis.z
	var yaw:=lerp_angle(0.,atan2(facing.x,facing.z),pickup)
	var basis:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-.176*pickup)
	pair.transform=Transform3D(basis,pos+view.basis*Vector3(.214,-.189,.014)*(1.-grip))
	pair.visible=t>.033 and t<.943
	point.transform=Transform3D(basis,pos)
	if t>.189:
		m.cake.set_shader_parameter("cut",true)
		point.visible=t<.588
	_grasp(0,pair.position+basis*Vector3(.178,.042,.272),basis*Basis(Vector3.UP,-.788),grip)
	if t>.318:mist.hide()
	if t>.536 and not _bite_end:
		_bite_end=true
		_clatter("crisp",eye-view.basis.z*.291,-7.)

func _read()->String:
	h.sound("paper",global_position+Vector3(-3.42,1.54,-.31))
	h.note("姥姥的烙饼手记","温水和面，让面团在盆里多歇一会儿。抹上葱油，撒盐，再把葱末卷进层里。\n\n我把醒好的面放在铁铛左边。站到灶前，看着铁铛和案板，按 E 生火，再照着提示一步一步做。\n\n第一面烙得有点鼓，铲子从边上进去，翻过来。香味出来了，趁热夹一角尝尝。")
	return ""

func _seat()->String:
	h.sit(global_position+Vector3(1.621,1.383,.927),global_position+Vector3(2.664,1.208,1.983))
	return ""

func _audio()->void:
	for name_:String in ["scrape","roll","coals","sizzle","plate","crisp","simmer","leafbite"]:
		var wav:=AudioStreamWAV.new()
		wav.mix_rate=24000
		wav.stereo=false
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.data=FileAccess.get_file_as_bytes("res://assets/wok_"+name_+".bin")
		if name_ in ["sizzle","coals","simmer"]:
			wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
			wav.loop_end=wav.data.size()/2
		_bank[name_]=wav
	for track:AudioStreamPlayer3D in [_clink,_coals,_sizzle]:
		add_child(track)
		track.bus=&"Hand" if track==_clink else &"Indoor"
		track.unit_size=1.466
		track.max_distance=12.
		track.panning_strength=.821
		track.volume_db=-80.
		track.attenuation_filter_cutoff_hz=8200.
		track.position=GRIDDLE
	_coals.stream=_bank.coals
	_coals.position=Vector3(0.,.53,-1.581)
	_sizzle.stream=_bank.sizzle

func _muted()->bool:
	return h.ambience.muted or h.ambience.aerial or not h.ambience.is_processing()

func _clatter(key:String,p:Vector3,db:float)->void:
	if _muted() or _far:return
	_clink.stop()
	_clink.stream=_bank[key]
	_clink.position=p
	_clink.pitch_scale=rng.randf_range(.946,1.051)
	_clink.volume_db=db
	_clink.play()

func _bed(track:AudioStreamPlayer3D,gain:float,dt:float)->void:
	if gain<.0001 and track.volume_linear<.0007:
		if track.playing:track.stop()
		return
	if not track.playing:track.play()
	track.volume_linear=maxf(.00001,lerpf(track.volume_linear,gain,1.-exp(-dt*6.79)))

func _process(dt:float)->void:
	_stream_props(dt)
	if not _started:return
	_clock+=dt
	var far:bool=h.player.global_position.distance_squared_to(global_position)>169.
	m.pan.set_shader_parameter("heat",_burning)
	m.pan.set_shader_parameter("fry",_frying)
	if fired:
		var glow:=.882+.081*sin(_clock*17.7)+.092*sin(_clock*13.23)+.041*cos(_clock*53.)
		fire_lamp.light_energy=glow*_burning*1.337
		m.coal.emission_energy_multiplier=glow*_burning*2.27
	var quiet:=far or _muted()
	_bed(_coals,0. if quiet else .249*_burning,dt)
	_bed(_sizzle,0. if quiet else .296*_frying,dt)
	if quiet and _clink.playing:_clink.stop()
	if not cooking and not fired and not _clink.playing and not _sizzle.playing and not _coals.playing:_started=false
