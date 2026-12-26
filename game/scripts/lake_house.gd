extends Node3D
## 听荷茶舍 · 玉湖南岸
## Local coordinates are measured from the centre of the finished oak floor.
## The two neighbouring trunks are at (-1006.41,-1836.44), (-1020,-1840.38).
const ORIGIN := Vector3(-1013.1,.58,-1838.1)
const TIMBER := preload("res://shaders/lake_wood.gdshader")
const MIST := preload("res://shaders/lake_vapour.gdshader")
const FRONT := 2.65
const BACK := -2.65
const SIDE := 3.48
const TILE := .187
const TABLE := Vector3(-.15,.762,-1.34)
const GOLD := Color("ffe3a5")
const PAPER := Color("ece1bf")
const INK := Color("38342a")
var h
var m:Dictionary
var rng := RandomNumberGenerator.new()
var body:StaticBody3D
var doors:Array[AnimatableBody3D] = []
var opened := false
var sliding := false
var door_motion:Tween
var shades:Array[Node3D] = []
var rolls:Array[Node3D] = []
var shade_level := .13
var lowered := false
var drawing := false
var kettle:Node3D
var cup:Node3D
var infusion:Node3D
var vapour:Node3D
var stream:MeshInstance3D
var pouring := false
var hand:Node3D
var arm:Node3D
var fingertips:Node3D
var thumb:Node3D
var counterweight:Node3D
var hand_angle := 0.
var interrupted := false
var arm_axis := Basis.IDENTITY
var full := false
var lamp:OmniLight3D
var lit := true
var chain:Node3D
var book:Node3D
var reading := false

static func install(hub)->void:
	if hub.has_node("LakeHouse"):return
	var place := new()
	place.name = "LakeHouse"
	place.h = hub
	place.position = ORIGIN
	hub.add_child(place)
	place._build()

func _build()->void:
	rng.seed = 184455
	body = StaticBody3D.new()
	body.name = "WallsAndFurniture"
	add_child(body)
	_palette()
	_clear_eaves()
	var g := Geo.new(m)
	_base(g)
	_frame(g)
	_roof(g)
	_shell(g)
	_decorate(g)
	_batch(g,"Courtyard",224.)
	_screen()
	_blinds()
	_lanterns()
	var detail := Geo.new(m)
	_tables(detail)
	_tea(detail)
	_shelves(detail)
	_flora(detail)
	_batch(detail,"Teaware",42.)
	_booklet()
	_fingers()
	_shadows()
	_register()
	set_process(false)
	set_physics_process(false)

func _register()->void:
	h.add_stop("lake_house","玉河湿地 · 听荷茶舍",Vector3(-1013.1,.08,-1830.65),Vector3(-1013.1,2.35,-1837.4),
		"推开玉湖南岸的木格门，在铜壶旁斟一盏茉莉花茶。坐到窗边，远处就是湖心岛。")
	h.zone("lake_room",AABB(ORIGIN+Vector3(-3.481,-.1,-2.651),Vector3(6.962,4.17,5.442)))
	h.zone("lake_porch",AABB(ORIGIN+Vector3(-3.86,-.12,2.791),Vector3(7.72,3.57,1.366)))
	h.action("lake_door",ORIGIN+Vector3(0,1.22,FRONT+.093),2.48,"推开木格门",_door)
	h.action("lake_tea",ORIGIN+TABLE+Vector3(.22,.13,.15),2.04,"轻拨壶架，斟一盏茉莉花茶",_pour)
	h.action("lake_shade",ORIGIN+Vector3(1.61,1.44,-2.32),1.922,"放下竹帘",_curtain)
	h.action("lake_lamp",ORIGIN+Vector3(2.58,1.37,1.87),1.52,"熄灭茶灯",_toggle_lamp)
	h.action("lake_seat",ORIGIN+Vector3(-.93,.69,-.32),1.41,"临窗坐看玉湖",_sit)
	h.action("lake_book",ORIGIN+Vector3(-2.91,.91,1.25),1.52,"翻开茶舍手记",_read)

func _batch(g:Geo,title:String,distance:float,parent:Node=null)->MeshInstance3D:
	var obj := g.commit(parent if parent else self,title)
	if obj:
		obj.visibility_range_end = distance
		obj.visibility_range_end_margin = minf(7.,distance*.1)
	return obj

func _std(id:String,colour:String,roughness:float=.63,metal:float=0.) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(colour)
	mat.roughness = roughness
	mat.metallic = metal
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m[id] = mat
	return mat

func _palette()->void:
	m = h.world.mats.d.duplicate()
	for pair in [["chestnut","77422a",0,.47],["post","66351f",1,.45],["oak","a26a40",0,.42],
			["floor","ae764e",2,.56],["edge","45291e",0,.46],["rafter","643b28",2,.57],
			["dark","3b211a",1,.42],["bamboo","ca9658",0,.58],["lath","986134",1,.59]]:
		var mat := ShaderMaterial.new()
		mat.shader = TIMBER
		mat.set_shader_parameter("heart",Color(pair[1]))
		mat.set_shader_parameter("axis",pair[2])
		mat.set_shader_parameter("polish",pair[3])
		m[pair[0]] = mat
	for d in [["glaze","4b5c56",.31],["clay","88432c",.57],["fired","502b20",.65],["lip","a75635",.49],
			["ivory","f6edd9",.23],["blue","2d5268",.21],["jade","98b9a8",.25],["olive","7f904a",.67],
			["leaf","39563a",.55],["sprout","93a953",.48],["twig","513a22",.81],["petal","ffdfda",.5],
			["ink","203733",.49],["crease","241d18",.85],["paper","e8dcbf",.73],["runner","657367",.83],
			["russet","a53b29",.73],["cushion","8e5341",.93],["tea","bb631d",.17],["ash","64665f",.67]]:
		_std(d[0],d[1],d[2])
	_std("skin","ce926a",.61)
	_std("pad","cc8866",.64)
	_std("nail","d99783",.39)
	_std("cuff","374641",.89)
	_std("twill","596660",.83)
	_std("brass","c9954b",.32,.64)
	_std("wire","6d512d",.52,.66)
	_std("steel","393b37",.4,.73)
	var glass := _std("glass","b0d0cc",.13)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(.72,.84,.83,.039)
	var rice := _std("silk","edc488",.89)
	rice.emission_enabled = true
	rice.emission = Color("ffad58")
	rice.emission_energy_multiplier = .55
	var lantern := _std("warm","f3d194",.74)
	lantern.emission_enabled = true
	lantern.emission = Color("ffc278")
	lantern.emission_energy_multiplier = 1.52
	var stream_mat := _std("stream","dc8b35",.14)
	stream_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stream_mat.albedo_color = Color(.82,.45,.16,.76)
	var label := _std("washi","deca99",.69)
	label.emission_enabled = true
	label.emission = Color("eba952")
	label.emission_energy_multiplier = .049

func _tag(text:String,p:Vector3,glyph:float,colour:Color=GOLD,yaw:float=0.,parent:Node=null,tilt:float=0.)->void:
	var item := Label3D.new()
	item.text = text
	item.font = h.world.mats.fonts.serif_bold
	item.font_size = 80
	item.pixel_size = glyph/76.
	item.line_spacing = -19.
	item.outline_size = 0
	item.modulate = colour
	item.double_sided = false
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.visibility_range_end = clampf(glyph*169.,6.,53.)
	item.position = p
	item.rotation = Vector3(tilt,yaw,0.)
	if parent:parent.add_child(item)
	else:add_child(item)

func _solid(center:Vector3,size:Vector3,rx:float=0.,parent:Node=null)->void:
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collider.shape = box
	collider.position = center
	collider.rotation.x = rx
	if parent:parent.add_child(collider)
	else:body.add_child(collider)

func _base(g:Geo)->void:
	# Masonry plinth with a flush threshold. A shallow invisible ramp follows
	# the treads, so the 34 cm player capsule doesn't catch on a riser.
	g.box("gray_brick",Vector3(7.51,.51,6.8),Vector3(0,-.395,.52))
	g.box("main_stone_dark",Vector3(7.72,.105,6.97),Vector3(0,-.136,.52))
	g.box("crease",Vector3(7.59,.062,6.91),Vector3(0,-.072,.52))
	_solid(Vector3(0,-.325,.52),Vector3(7.6,.65,6.9))
	for i in 39:
		var x := (i-19)*.194
		var start := -2.925
		for split in [-1.36+.31*(i%5),1.21+.33*(i%4),3.97]:
			var part := float(split)-start
			g.box("floor" if i%6 else "oak",Vector3(.191,.058,part-.004),Vector3(x,-.029,start+part*.5))
			start = split
	g.box("edge",Vector3(7.66,.084,.091),Vector3(0,-.041,3.99))
	g.box("wire",Vector3(7.64,.018,.012),Vector3(0,-.025,4.042))
	for i in 5:
		var top := -.116*i-.06
		for j in 3:
			g.box("main_stone",Vector3(.868,.169,.318),Vector3((j-1)*.871,top-.081,4.176+i*.316))
			g.box("main_stone_dark",Vector3(.868,.024,.052),Vector3((j-1)*.871,top-.019,4.317+i*.316))
		for side in [-1.,1.]:
			g.box("main_stone_dark",Vector3(.24,.245,.316),Vector3(side*1.43,top-.04,4.176+i*.316))
	var angle := atan2(.596,1.677)
	var normal := Vector3(0,cos(angle),sin(angle))
	_solid(Vector3(0,-.286,4.793)-normal*.088,Vector3(3.08,.176,1.83),angle)
	for s in [-1.,1.]:
		for j in 3:
			var x:float = s*(1.89+j*.696)
			g.box("main_stone_dark",Vector3(.671,.118,.36),Vector3(x,-.42,4.25))
		g.box("gray_brick",Vector3(2.2,.32,.68),Vector3(s*2.681,-.481,4.39))
		g.box("main_stone_dark",Vector3(2.27,.087,.744),Vector3(s*2.681,-.323,4.39))
		_solid(Vector3(s*2.681,-.368,4.37),Vector3(2.27,.264,.744))
		for j in 23:
			var p := Vector3(s*2.681+rng.randf_range(-1.,1.),-.322,4.39+rng.randf_range(-.237,.239))
			g.blob("ash" if j%3 else "main_stone",p,Vector3(.067,.068,.051),6,4)
	for side in [-1.,1.]:
		_solid(Vector3(side*SIDE,1.7,0),Vector3(.221,3.52,5.42))
		_solid(Vector3(side*2.321,1.7,FRONT),Vector3(2.454,3.52,.246))
	_solid(Vector3(0,1.7,BACK),Vector3(7.04,3.52,.221))
	_solid(Vector3(0,2.86,FRONT),Vector3(2.29,.91,.3))
	_solid(Vector3(0,3.61,0),Vector3(7.2,.13,5.46))

func _frame(g:Geo)->void:
	for z in [BACK,FRONT]:
		for x in [-SIDE,-1.2,1.2,SIDE]:
			g.cyl("main_stone_dark",.168,.229,.144,Vector3(x,.001,z),16)
			g.cyl("main_stone",.179,.161,.064,Vector3(x,.142,z),16)
			g.cyl("post",.119,.145,3.19,Vector3(x,.196,z),24)
			for y in [.216,.286,2.625,2.903,3.132]:
				var r := .15 if y<1. else .134
				g.cyl("brass" if y<.26 or y>3. else "edge",r,r,.021,Vector3(x,y,z),20)
			for k in 3:
				g.box("post" if k!=1 else "edge",Vector3(.297+.167*k,.084,.28+.11*k),Vector3(x,2.952+k*.085,z))
			for s in [-1.,1.]:
				var a := Vector3(x+s*.115,2.68,z)
				var b := Vector3(x+s*.53,3.12,z)
				g.cyl_between("chestnut",a,b,.064,8)
				g.cyl_between("post",a+Vector3.UP*.179,b,.052,8)
		g.box("chestnut",Vector3(7.51,.25,.263),Vector3(0,3.259,z))
		g.box("edge",Vector3(7.5,.049,.297),Vector3(0,3.134,z))
		g.box("brass",Vector3(7.513,.015,.292),Vector3(0,3.185,z))
		for x in [-2.34,0.,2.34]:
			for k in range(-4,5):
				g.box("post",Vector3(.039,.412,.063),Vector3(x+k*.222,2.848,z))
				g.box("oak",Vector3(.14,.14,.054),Vector3(x+k*.222,2.937,z+.035),0.,0.,PI*.25)
			g.box("chestnut",Vector3(2.28,.083,.174),Vector3(x,2.632,z))
			g.box("washi",Vector3(2.287,.504,.02),Vector3(x,2.855,z-.049))
	for x in [-SIDE,-1.2,1.2,SIDE]:
		g.box("rafter",Vector3(.204,.19,6.916),Vector3(x,3.399,.367))
		g.box("rafter",Vector3(.164,.224,3.749),Vector3(x,3.956,0))
		g.box("post",Vector3(.161,.907,.18),Vector3(x,4.469,0))
		for s in [-1.,1.]:
			g.box("post",Vector3(.151,.438,.193),Vector3(x,3.67,s*1.57))
			g.cyl_between("post",Vector3(x,3.48,s*2.386),Vector3(x,3.925,s*1.51),.081,8)
			g.cyl_between("post",Vector3(x,4.045,s*.88),Vector3(x,4.655,0),.06,8)
	for s in [-1.,1.]:
		g.box("rafter",Vector3(.165,.149,6.59),Vector3(s*SIDE,3.083,.148))
		g.box("rafter",Vector3(.165,.149,6.59),Vector3(s*SIDE,2.69,.148))
		# Porch posts with subtly flared stone shoes and brass binding.
		for x in [s*1.58,s*3.465]:
			g.box("main_stone_dark",Vector3(.387,.097,.387),Vector3(x,.048,3.672))
			g.cyl("main_stone",.143,.183,.163,Vector3(x,.089,3.672),12)
			g.cyl("post",.099,.12,2.894,Vector3(x,.248,3.672),22)
			g.cyl("brass",.126,.126,.044,Vector3(x,.264,3.672),20)
			g.box("edge",Vector3(.337,.117,.339),Vector3(x,3.022,3.672))
			for k in [-1.,1.]:
				g.cyl_between("chestnut",Vector3(x,2.693,3.672),Vector3(x+k*.467,3.121,3.672),.06)
			_solid(Vector3(x,1.48,3.669),Vector3(.269,3.,.269))
		# Low rail and a bench on each side of the entrance.
		g.box("oak",Vector3(1.951,.068,.382),Vector3(s*2.522,.416,3.58))
		g.box("chestnut",Vector3(1.814,.099,.136),Vector3(s*2.522,.339,3.592))
		g.box("chestnut",Vector3(1.84,.074,.101),Vector3(s*2.522,.803,3.68))
		for i in range(8):
			g.box("post",Vector3(.038,.36,.038),Vector3(s*2.522+(i-3.5)*.198,.607,3.68))
		_solid(Vector3(s*2.522,.46,3.57),Vector3(1.86,.939,.44))
	g.box("chestnut",Vector3(7.532,.169,.244),Vector3(0,3.138,3.672))

func _pitch(x:float,u:float,side:float)->Vector3:
	var z := (4.34 if side>0. else 3.61)*u*side
	var tip := pow(maxf(0.,(absf(x)-2.93)/1.349),2.78)
	var y := lerpf(4.99,3.43,u)-.315*sin(u*PI)+tip*(.116+.287*u*u)
	return Vector3(x,y,z)

func _roof(g:Geo)->void:
	# Short, overlapping clay pantiles follow the same concave eave as the
	# exposed underside. Both ends of the ridge curl up above the gables.
	for side in [-1.,1.]:
		for j in range(7):
			var t0 := j/7.
			var t1 := (j+1)/7.
			for i in range(-23,24):
				var x := i*TILE
				var a := _pitch(x,t0,side)
				var b := _pitch(x,t1,side)
				g.cyl_between("roof_tile_gray",a,b,.054,8)
				if j==6:
					g.cyl_between("roof_tile_gray",b,b+Vector3(0,-.013,.054*side),.064,12)
					g.cyl_between("ash",b+Vector3(0,-.013,.055*side),b+Vector3(0,-.013,.069*side),.041,11)
				if i%2==0:
					g.cyl_between("rafter",a-Vector3.UP*.137,b-Vector3.UP*.137,.067,8)
				if i==23:continue
				var c := _pitch(x+TILE,t1,side)
				var d := _pitch(x+TILE,t0,side)
				if side>0.:g.quad("roof_tile_dark",a,d,c,b)
				else:g.quad("roof_tile_dark",b,c,d,a)
				g.quad("rafter",a-Vector3.UP*.074,b-Vector3.UP*.074,c-Vector3.UP*.074,d-Vector3.UP*.074)
				g.cyl_between("ash",b,c,.016,5)
				if j==6:
					g.quad("edge",b,c,c-Vector3.UP*.214,b-Vector3.UP*.214)
					g.cyl_between("oak",b-Vector3.UP*.18,c-Vector3.UP*.18,.025,7)
		for edge in [-1.,1.]:
			var x:float = edge*SIDE
			for j in 9:
				var t0 := (j/9.)*(FRONT/(4.34 if side>0. else 3.61))
				var t1 := ((j+1)/9.)*(FRONT/(4.34 if side>0. else 3.61))
				var a := _pitch(x,t0,side)
				var b := _pitch(x,t1,side)
				# Seal the gable below the curved roof.
				for xo in [-.059,.059]:
					var ab := Vector3(x+xo,a.y-.069,a.z)
					var bb := Vector3(x+xo,b.y-.069,b.z)
					g.quad("paper",ab,bb,Vector3(x+xo,3.109,b.z),Vector3(x+xo,3.109,a.z))
				g.cyl_between("rafter",a-Vector3.UP*.212,b-Vector3.UP*.212,.098,8)
			for j in 7:
				var a := _pitch(edge*23.*TILE,j/7.,side)
				var b := _pitch(edge*23.*TILE,(j+1)/7.,side)
				g.cyl_between("roof_tile_dark",a,b,.115,10)
				g.cyl_between("edge",a-Vector3.UP*.181,b-Vector3.UP*.181,.101,8)
			g.cyl("post",.113,.113,.455,Vector3(x,2.729,side*2.56),14)
	g.box("roof_tile_dark",Vector3(7.6,.197,.235),Vector3(0,5.062,0))
	g.cyl_between("roof_tile_gray",Vector3(-3.71,5.188,0),Vector3(3.71,5.188,0),.097,14)
	g.cyl_between("rafter",Vector3(-4.28,4.801,0),Vector3(4.28,4.801,0),.112,14)
	for s in [-1.,1.]:
		for j in 8:
			var t := j/8.
			var v := (j+1)/8.
			var a := Vector3(s*(3.673+.681*t),5.18+.311*t*t,0)
			var b := Vector3(s*(3.673+.681*v),5.18+.311*v*v,0)
			g.cyl_between("roof_tile_gray",a,b,.108-.05*t,12)
			g.cyl_between("roof_tile_dark",a-Vector3.UP*.151,b-Vector3.UP*.151,.12-.047*t,10)
		g.torus("roof_tile_dark",.127,.049,Vector3(s*4.034,5.35,0),Basis(Vector3.RIGHT,PI*.5),21,7)
		g.sphere("ash",.051,Vector3(s*4.034,5.35,0),1.,9,5)

func _shell(g:Geo)->void:
	for s in [-1.,1.]:
		var x:float = 2.34*s
		for z in [FRONT,BACK]:
			g.box("gray_brick",Vector3(2.31,.565,.155),Vector3(x,.282,z))
			g.box("cream_stone",Vector3(2.214,.474,.178),Vector3(x,.348,z))
			g.box("oak",Vector3(2.28,.091,.25),Vector3(x,.63,z))
			g.box("chestnut",Vector3(2.2,.143,.18),Vector3(x,2.529,z))
			# The water side is almost completely clear below eye height.
			if z==BACK:
				g.box("glass",Vector3(2.14,1.821,.006),Vector3(x,1.551,z))
				_transom(g,x,z,2.08)
			else:
				for i in 3:
					var cx:float = x+(i-1)*.7
					g.box("washi",Vector3(.683,1.83,.015),Vector3(cx,1.55,z))
					for k in [-1.,1.]:
						g.box("post",Vector3(.043,1.835,.097),Vector3(cx+.326*k,1.55,z))
						g.box("post",Vector3(.026,1.826,.082),Vector3(cx+.191*k,1.55,z))
					for y in [.79,1.046,2.105,2.362]:
						g.box("oak",Vector3(.664,.028,.096),Vector3(cx,y,z))
					for y in [.919,2.233]:
						g.box("chestnut",Vector3(.172,.172,.065),Vector3(cx,y,z),0.,0.,PI*.25)
						g.box("brass",Vector3(.047,.047,.068),Vector3(cx,y,z),0.,0.,PI*.25)
	g.box("gray_brick",Vector3(2.287,.47,.231),Vector3(0,.231,BACK))
	g.box("oak",Vector3(2.418,.12,.267),Vector3(0,.519,BACK))
	g.box("glass",Vector3(2.29,2.005,.008),Vector3(0,1.594,BACK))
	_transom(g,0,BACK,2.268)
	for s in [-1.,1.]:
		g.box("gray_brick",Vector3(.163,.431,5.227),Vector3(s*SIDE,.215,0))
		g.box("edge",Vector3(.24,.131,5.328),Vector3(s*SIDE,.449,0))
		g.box("cream_stone",Vector3(.147,.585,5.233),Vector3(s*SIDE,2.965,0))
		g.box("rafter",Vector3(.222,.091,5.31),Vector3(s*SIDE,2.853,0))
	g.box("cream_stone",Vector3(.164,2.367,5.235),Vector3(SIDE,1.63,0))
	# Round moon window in the west gable. Actual opening through both sides.
	var center := Vector3(-SIDE,1.599,-.778)
	for z in [-2.194,1.465]:
		g.box("cream_stone",Vector3(.164,2.257,.691 if z<0. else 2.356),Vector3(-SIDE,1.583,z))
	for j in 48:
		var a := j*TAU/48.
		var b := (j+1)*TAU/48.
		var va := Vector3(0,cos(a),sin(a))
		var vb := Vector3(0,cos(b),sin(b))
		var ea := va*1.079/maxf(absf(va.y),absf(va.z))
		var eb := vb*1.079/maxf(absf(vb.y),absf(vb.z))
		for s in [-1.,1.]:
			var o := center+Vector3(s*.081,0,0)
			g.quad("paper",o+va*.958,o+vb*.958,o+eb,o+ea)
	g.torus("chestnut",.966,.123,center,Basis(Vector3.BACK,PI*.5),64,12)
	g.torus("brass",.931,.012,center+Vector3(.118,0,0),Basis(Vector3.BACK,PI*.5),64,6)
	for i in [-2.,-1.,1.,2.]:
		var z:float = i*.32
		var ht := sqrt(.86*.86-z*z)
		g.box("post",Vector3(.051,ht*2.,.036),center+Vector3(0,0,z))
		for s in [-1.,1.]:
			g.box("oak",Vector3(.041,.039,.232),center+Vector3(0,s*(ht-.127),z))
	g.cyl_between("glass",center-Vector3(.004,0,0),center+Vector3(.004,0,0),.928,45)
	g.box("brass",Vector3(2.39,.014,.171),Vector3(0,.008,FRONT+.063))
	g.box("edge",Vector3(2.51,.191,.203),Vector3(0,2.518,FRONT+.06))

func _transom(g:Geo,x:float,z:float,width:float)->void:
	for y in [2.162,2.436]:
		g.box("chestnut",Vector3(width,.047,.078),Vector3(x,y,z))
	for i in 12:
		var dx := x+(i-5.5)*width/12.
		g.box("post",Vector3(.031,.262,.063),Vector3(dx,2.301,z))
		g.box("oak",Vector3(width/12.,.024,.054),Vector3(dx+width/24.,2.298,z))
	for s in [-1.,1.]:
		for gap in [.0,.123]:
			g.box("post",Vector3(.045,1.566,.081),Vector3(x+s*(width*.5-gap),1.384,z))
		for y in [.792,1.892,2.031]:
			g.box("oak",Vector3(.243,.034,.067),Vector3(x+s*(width*.5-.088),y,z))
func _decorate(g:Geo)->void:
	g.box("edge",Vector3(2.217,.66,.076),Vector3(0,2.769,3.76))
	g.box("ink",Vector3(2.11,.581,.04),Vector3(0,2.769,3.809))
	for s in [-1.,1.]:
		g.box("brass",Vector3(2.087,.014,.015),Vector3(0,2.769+s*.271,3.836))
		g.box("brass",Vector3(.014,.539,.015),Vector3(s*1.031,2.769,3.836))
		for t in [-1.,1.]:
			g.box("brass",Vector3(.112,.012,.013),Vector3(s*.982,2.769+t*.17,3.837))
			g.box("brass",Vector3(.012,.11,.013),Vector3(s*.932,2.769+t*.222,3.837))
		g.box("ink",Vector3(.204,1.754,.061),Vector3(s*1.578,1.568,3.791))
		g.box("brass",Vector3(.163,.018,.014),Vector3(s*1.578,2.393,3.828))
		g.box("brass",Vector3(.163,.018,.014),Vector3(s*1.578,.74,3.828))
		var verse:String = "一盏春茶留客坐" if s>0. else "半窗湖色入帘来"
		for i in 7:
			_tag(verse[i],Vector3(s*1.578,2.194-.209*i,3.831),.144)
	for i in 4:
		_tag("听荷茶舍"[i],Vector3((i-1.5)*.432,2.782,3.843),.369)
	g.box("russet",Vector3(.109,.109,.011),Vector3(.861,2.649,3.837))
	_tag("玉",Vector3(.862,2.653,3.845),.075,PAPER)
	# Silk mounting, scroll rods and hanging cord. The small brush landscape
	# is drawn by the ink shader in the flat UV coordinates of the paper.
	var canvas := ShaderMaterial.new()
	canvas.shader = preload("res://shaders/lake_ink.gdshader")
	m["inkwash"] = canvas
	g.push_tr(Vector3(-3.365,0,1.308),PI*.5)
	g.box("runner",Vector3(.898,1.576,.018),Vector3(0,1.845,0))
	g.box("paper",Vector3(.806,1.335,.014),Vector3(0,1.862,.016))
	g.box("inkwash",Vector3(.766,1.234,.005),Vector3(0,1.824,.027))
	for y in [1.052,2.636]:
		g.cyl_between("edge",Vector3(-.511,y,.016),Vector3(.511,y,.016),.026,12)
		for side in [-1.,1.]:
			g.cyl_between("brass",Vector3(side*.48,y,.016),Vector3(side*.52,y,.016),.027,11)
	for side in [-1.,1.]:g.cyl_between("wire",Vector3(side*.392,2.652,.019),Vector3(0,2.873,.019),.004,6)
	g.pop()
	for i in 4:
		_tag("烟雨玉湖"[i],Vector3(-3.327,2.38-i*.072,1.005),.059,INK,PI*.5)
	g.box("russet",Vector3(.01,.076,.046),Vector3(-3.33,2.076,1.006))

func _screen()->void:
	for s in [-1.,1.]:
		var node := AnimatableBody3D.new()
		node.name = "WestLeaf" if s<0. else "EastLeaf"
		node.position = Vector3(s*.56,0,FRONT+.166)
		node.sync_to_physics = false
		add_child(node)
		doors.append(node)
		_solid(Vector3(0,1.225,0),Vector3(1.12,2.45,.094),0.,node)
		var g := Geo.new(m)
		g.box("chestnut",Vector3(1.11,.611,.074),Vector3(0,.318,0))
		g.box("oak",Vector3(.874,.382,.089),Vector3(0,.321,0))
		g.box("edge",Vector3(.752,.311,.096),Vector3(0,.321,0))
		g.box("chestnut",Vector3(.724,.278,.101),Vector3(0,.321,0))
		for j in [-1.,1.]:
			g.box("post",Vector3(.093,2.418,.104),Vector3(j*.511,1.212,0))
			g.box("post",Vector3(.053,1.782,.078),Vector3(j*.387,1.501,0))
		for y in [.125,.585,.738,2.215,2.388]:
			g.box("edge",Vector3(1.073,.084,.107),Vector3(0,y,0))
		g.box("glass",Vector3(.957,1.777,.006),Vector3(0,1.499,0))
		# Interlocking lattice, with a clear panel at eye level.
		for i in range(-2,3):
			var x := i*.142
			g.box("post",Vector3(.029,1.371,.052),Vector3(x,1.473,0))
			for y in [.925,2.014]:
				g.box("oak",Vector3(.029,.192,.054),Vector3(x,y,0),0.,0.,PI*.25)
				g.box("oak",Vector3(.029,.192,.054),Vector3(x,y,0),0.,0.,-PI*.25)
		for y in [.823,1.028,1.928,2.113]:
			g.box("edge",Vector3(.91,.034,.06),Vector3(0,y,0))
		for side in [-1.,1.]:
			var x:float = -s*.455
			g.box("brass",Vector3(.155,.238,.027),Vector3(x,1.126,side*.058))
			g.cyl_between("wire",Vector3(x,1.156,side*.071),Vector3(x,1.156,side*.117),.026,12)
			g.torus("brass",.064,.012,Vector3(x,1.097,side*.112),Basis(Vector3.RIGHT,PI*.5),24,8)
			for dx in [-.051,.051]:
				for dy in [-.087,.087]:
					g.sphere("wire",.009,Vector3(x+dx,1.126+dy,side*.074),1.,7,4)
		_batch(g,"InlaidScreen",121.,node)

func _in_doorway()->bool:
	var p:Vector3 = h.player.global_position-ORIGIN
	return absf(p.x)<1.55 and absf(p.z-FRONT-.166)<.669 and p.y<2.48 and p.y>-.7

func _physics_process(_dt:float)->void:
	# A visitor can start crossing after pressing close. Reverse before the
	# two moving colliders can pinch the capsule, including during a sprint.
	if sliding and not opened and _in_doorway():
		door_motion.kill()
		sliding = false
		_door()

func _door()->String:
	if sliding:return "门扇正在滑动。"
	if opened and _in_doorway():
		return "请先让开门槛，再合上门。"
	opened = not opened
	sliding = true
	h.sound("door",ORIGIN+Vector3(0,1.12,FRONT))
	h.label("lake_door","合上木格门" if opened else "推开木格门")
	set_physics_process(not opened)
	door_motion = create_tween().set_parallel(true).set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	door_motion.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in 2:
		door_motion.tween_property(doors[i],"position:x",(1.681 if opened else .56)*(2*i-1),.69)
	door_motion.chain().tween_callback(func():
		sliding = false
		set_physics_process(false)
	)
	return "木门已开，往里走就是临窗茶席。" if opened else "木门已合。"

func _blinds()->void:
	for i in range(-1,2):
		var anchor := Vector3(i*2.34,2.55,BACK+.173)
		var w := 2.101 if i else 2.237
		var panel := Node3D.new()
		panel.position = anchor
		add_child(panel)
		shades.append(panel)
		var g := Geo.new(m)
		for j in 68:
			g.box("bamboo" if j%4 else "oak",Vector3(w,.021,.012),Vector3(0,-.013-j*.0275,0))
		for j in range(-2,3):
			g.box("wire",Vector3(.009,1.855,.023),Vector3(j*.423,-.929,0))
		_batch(g,"SplitBamboo",43.,panel)
		var roller := Node3D.new()
		roller.position = anchor
		add_child(roller)
		rolls.append(roller)
		g.cyl_between("bamboo",Vector3(-w*.5,0,0),Vector3(w*.5,0,0),.052,18)
		for side in [-1.,1.]:
			g.cyl_between("edge",Vector3(side*(w*.5-.025),0,0),Vector3(side*(w*.5+.041),0,0),.054,14)
		_batch(g,"BlindRoll",49.,roller)
	var pull := Geo.new(m)
	for x in [1.595,1.628]:
		pull.cyl_between("wire",Vector3(x,2.56,-2.327),Vector3(x,1.39,-2.327),.006,6)
	pull.torus("brass",.056,.009,Vector3(1.611,1.359,-2.327),Basis(Vector3.RIGHT,PI*.5),19,7)
	pull.cyl("russet",.017,.031,.116,Vector3(1.611,1.189,-2.327),10)
	_batch(pull,"BlindPull",28.)
	_draw_blind(.13)

func _draw_blind(t:float)->void:
	shade_level = t
	for i in 3:
		shades[i].scale.y = t
		rolls[i].position.y = 2.55-1.853*t
		rolls[i].scale = Vector3(1.,1.43-.81*t,1.43-.81*t)

func _curtain()->String:
	if drawing:return "竹帘在动。"
	drawing = true
	lowered = not lowered
	h.sound("paper",ORIGIN+Vector3(1.61,1.33,-2.327))
	h.label("lake_shade","卷起竹帘" if lowered else "放下竹帘")
	var tween := create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_method(_draw_blind,shade_level,1. if lowered else .13,1.06)
	tween.tween_callback(func():drawing=false)
	return "竹帘落下，窗前有了些阴凉。" if lowered else "竹帘卷起，可以看见玉湖了。"

func _lantern(g:Geo,p:Vector3,scale_factor:float,shade:String)->void:
	g.push(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale_factor),p))
	var prev := Vector3(.113,.295,0)
	for i in range(1,15):
		var a := i*PI/14.
		var q := Vector3(.115+.149*sin(a),.295*cos(a),0)
		g.cyl(shade,prev.x,q.x,prev.y-q.y,Vector3(0,q.y,0),24)
		g.torus("bamboo" if i%4 else "wire",q.x,.004,Vector3(0,q.y,0),Basis.IDENTITY,24,4)
		prev = q
	for side in [-1.,1.]:
		g.cyl("edge",.145,.145,.035,Vector3(0,.304*side-.017,0),24)
		g.cyl("brass",.124,.124,.017,Vector3(0,.328*side-.009,0),24)
	g.torus("wire",.058,.009,Vector3(0,-.366,0),Basis(Vector3.RIGHT,PI*.5),16,7)
	g.sphere("russet",.038,Vector3(0,-.424,0),1.12,11,6)
	g.cyl("brass",.027,.028,.036,Vector3(0,-.473,0),12)
	g.cyl("russet",.023,.049,.171,Vector3(0,-.642,0),16)
	g.pop()

func _light(p:Vector3,energy:float,reach:float)->OmniLight3D:
	var light := OmniLight3D.new()
	light.position = p
	light.light_color = Color("ffcf92")
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.18
	light.distance_fade_enabled = true
	light.distance_fade_begin = 24.
	light.distance_fade_length = 13.
	add_child(light)
	return light

func _lanterns()->void:
	var g := Geo.new(m)
	for s in [-1.,1.]:
		var p := Vector3(s*2.47,2.474,3.72)
		_lantern(g,p,.773,"silk")
		g.cyl("wire",.011,.011,.335,p+Vector3.UP*.251,8)
		_light(p-Vector3.UP*.265,.74,2.63)
	var top := Vector3(-.15,2.666,-.708)
	g.cyl("wire",.014,.014,1.859,top+Vector3.UP*.363,10)
	_lantern(g,top,1.045,"warm")
	lamp = _light(top-Vector3.UP*.328,2.12,5.41)
	_light(Vector3(2.86,1.79,-.83),.261,2.5)
	_batch(g,"Lanterns",108.)
	chain = Node3D.new()
	chain.position = Vector3(2.58,1.396,1.87)
	add_child(chain)
	g.cyl("wire",.006,.006,1.913,Vector3.ZERO,6)
	g.torus("brass",.079,.009,Vector3(0,-.063,0),Basis(Vector3.RIGHT,PI*.5),22,8)
	g.cyl("russet",.021,.041,.188,Vector3(0,-.336,0),16)
	g.cyl("brass",.026,.026,.047,Vector3(0,-.171,0),14)
	_batch(g,"BellPull",35.,chain)
	_tag("灯",Vector3(0,-.066,.004),.077,GOLD,PI,chain)

func _toggle_lamp()->String:
	lit = not lit
	h.sound("click",chain.global_position)
	h.label("lake_lamp","熄灭茶灯" if lit else "点亮茶灯")
	var pull := create_tween()
	pull.tween_property(chain,"position:y",1.266,.126)
	pull.tween_property(chain,"position:y",1.396,.322).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(lamp,"light_energy",2.12 if lit else 0.,.23)
	tween.tween_property(m.warm,"emission_energy_multiplier",1.52 if lit else 0.,.23)
	return "茶灯点亮了。" if lit else "茶灯已熄。"

func _sit()->String:
	h.sit(ORIGIN+Vector3(-.922,1.191,-.353),ORIGIN+Vector3(.114,.97,-2.482))
	return "坐在窗边，听听水声。"
func _tables(g:Geo)->void:
	g.push_tr(TABLE)
	g.box("edge",Vector3(2.315,.071,.938),Vector3(0,-.064,0))
	g.box("oak",Vector3(2.346,.059,.961),Vector3(0,-.0295,0))
	g.box("chestnut",Vector3(2.206,.112,.818),Vector3(0,-.138,0))
	for side in [-1.,1.]:
		g.box("brass",Vector3(2.316,.007,.009),Vector3(0,-.056,side*.482))
		g.box("edge",Vector3(2.103,.048,.06),Vector3(0,-.573,side*.352))
		for s in [-1.,1.]:
			var p := Vector3(s*.992,-.76,side*.352)
			g.cyl("post",.049,.031,.623,p,14)
			g.cyl("wire",.033,.038,.057,p,14)
			g.cyl("edge",.061,.051,.116,p+Vector3.UP*.429,12)
			g.cyl_between("chestnut",p+Vector3.UP*.366,p+Vector3(-s*.282,.6,0),.034,8)
			g.cyl_between("chestnut",p+Vector3.UP*.366,p+Vector3(0,.6,-side*.189),.032,8)
	# Linen strip with contrasting woven selvedges and fringed ends.
	g.box("runner",Vector3(2.371,.006,.542),Vector3(0,.003,.028))
	for s in [-1.,1.]:
		for j in 3:
			g.box("paper",Vector3(2.367,.001,.003),Vector3(0,.0067,.028+s*(.214+.012*j)))
		g.box("runner",Vector3(.008,.214,.541),Vector3(s*1.185,-.103,.028))
		for j in 22:
			g.cyl("paper",.002,.002,.047,Vector3(s*1.185,-.247,.028+(j-10.5)*.024),4)
	g.pop()
	_solid(TABLE-Vector3.UP*.381,Vector3(2.336,.761,.954))
	_chair(g,Vector3(-.922,0,-.339),0.)
	_chair(g,Vector3(2.088,0,-1.237),PI*.42)
	_chair(g,Vector3(-1.984,0,-1.248),-PI*.43)
	for x in [-.922,2.088,-1.984]:
		_solid(Vector3(x,.372,-.339 if x==-.922 else (-1.237 if x>0. else -1.248)),Vector3(.58,.758,.574))

func _chair(g:Geo,p:Vector3,yaw:float)->void:
	g.push_tr(p,yaw)
	g.box("edge",Vector3(.554,.077,.507),Vector3(0,.41,0))
	g.box("chestnut",Vector3(.49,.042,.458),Vector3(0,.362,0))
	g.box("cushion",Vector3(.469,.051,.433),Vector3(0,.469,-.011))
	for i in range(-2,3):
		g.box("runner",Vector3(.008,.002,.426),Vector3(i*.085,.495,-.011))
	for s in [-1.,1.]:
		g.cyl_between("post",Vector3(s*.242,.003,.215),Vector3(s*.225,.913,.249),.024,10)
		g.cyl_between("post",Vector3(s*.242,.003,-.215),Vector3(s*.222,.651,-.206),.024,10)
		g.cyl_between("oak",Vector3(s*.231,.143,-.205),Vector3(s*.231,.143,.226),.018,8)
		g.cyl_between("oak",Vector3(s*.237,.653,-.235),Vector3(s*.237,.662,.242),.026,11)
		g.cyl_between("edge",Vector3(-.241,.163,s*.208),Vector3(.241,.163,s*.208),.019,10)
	for i in range(-4,5):
		var x := i*.049
		g.cyl_between("post",Vector3(x,.433,.219),Vector3(x,.884+.36*x*x,.239),.009,7)
	for i in range(-6,6):
		var x := i*.049
		var x1 := x+.049
		g.cyl_between("chestnut",Vector3(x,.884+.36*x*x,.246-.55*x*x),Vector3(x1,.884+.36*x1*x1,.246-.55*x1*x1),.034,12)
	g.pop()

# Surface of revolution. The profile can fold back inwards to form a true
# hollow vessel. Porcelain cups, jars, ewers and the vase all use this.
func _turn(g:Geo,mat:String,base:Vector3,profile:Array,segs:int=24)->void:
	var st := g._tool(mat+"|raw")
	var xf := g._cur()
	var normals := PackedVector2Array()
	var rings := PackedVector2Array()
	for v in profile:rings.append(Vector2(v[0],v[1]))
	for j in range(1,rings.size()):
		var d := rings[j]-rings[j-1]
		normals.append(Vector2(d.y,-d.x).normalized())
	var dirs := PackedVector3Array()
	for i in segs+1:
		var angle := i*TAU/segs
		dirs.append(Vector3(cos(angle),0,sin(angle)))
	for j in normals.size():
		var n0 := normals[j]
		var n1 := n0
		if j>0 and n0.dot(normals[j-1])>.39:n0 = (n0+normals[j-1]).normalized()
		if j+1<normals.size() and n1.dot(normals[j+1])>.39:n1 = (n1+normals[j+1]).normalized()
		for i in segs:
			for k in [0,1,3,0,3,2]:
				var dir := dirs[i+k%2]
				var point := rings[j] if k<2 else rings[j+1]
				var normal := n0 if k<2 else n1
				st.set_normal((xf.basis*(dir*normal.x+Vector3.UP*normal.y)).normalized())
				st.set_uv(Vector2((i+k%2)/float(segs),point.y))
				st.add_vertex(xf*(base+dir*point.x+Vector3.UP*point.y))

func _cup(g:Geo,p:Vector3)->void:
	g.push(Transform3D(Basis.IDENTITY.scaled(Vector3(.873,1.,.873)),Vector3(p.x*.127,0,p.z*.127)))
	_turn(g,"ivory",p,[[.034,0.],[.035,.009],[.049,.014],[.059,.029],[.066,.051],[.068,.074],[.063,.075],[.059,.037],[.045,.017],[.001,.011]],32)
	for y in [.059,.068]:
		g.torus("blue",.066,.0017,p+Vector3.UP*y,Basis.IDENTITY,27,4)
	for i in 12:
		var a := i*TAU/12.
		g.sphere("blue",.0029,p+Vector3(cos(a)*.063,.047,sin(a)*.063),1.57,6,4)
	g.pop()

func _saucer(g:Geo,p:Vector3)->void:
	g.cyl("blue",.062,.061,.007,p,24)
	_turn(g,"ivory",p,[[.051,.005],[.081,.01],[.096,.019],[.092,.02],[.077,.016],[.052,.011],[.001,.011]],28)
	g.torus("blue",.093,.002,p+Vector3.UP*.02,Basis.IDENTITY,29,5)

# The axle threads two trunnions on the brass cradle. Keep the support
# stationary in tray space and rotate the pot around the axle in its belly.
const PIVOT := Vector3(.153,.317,.114)
const PIN := Vector3(0.,.074,0.)
const POT_HOME := PIVOT-PIN
const SPOUT := Vector3(.211,.146,0)
const BOWL := Vector3(.364,.071,.114)

func _tea(g:Geo)->void:
	g.push_tr(TABLE)
	g.box("edge",Vector3(.764,.032,.396),Vector3(.175,.024,.094))
	for j in 13:
		g.box("chestnut" if j%3 else "oak",Vector3(.739,.021,.026),Vector3(.175,.049,.094+(j-6)*.029))
	for s in [-1.,1.]:
		g.box("edge",Vector3(.018,.062,.396),Vector3(.175+s*.381,.041,.094))
		g.box("edge",Vector3(.774,.062,.014),Vector3(.175,.041,.094+s*.196))
		g.box("brass",Vector3(.041,.004,.411),Vector3(.175+s*.362,.072,.094))
	_saucer(g,BOWL-Vector3.UP*.011)
	_cradle(g)
	for at in [Vector3(-.392,.008,.084),Vector3(.713,.008,.049)]:
		_saucer(g,at)
		_cup(g,at+Vector3.UP*.012)
	# Green-bean cakes on a fluted celadon plate and a few scattered petals.
	var plate := Vector3(-.736,.008,.021)
	_turn(g,"jade",plate,[[.116,.0],[.163,.016],[.179,.038],[.172,.041],[.15,.022],[.117,.017],[.001,.016]],28)
	for j in 3:
		var a := j*TAU/3.
		var p := plate+Vector3(.075*cos(a),.018,.075*sin(a))
		g.cyl("paper",.056,.057,.037,p,12)
		for k in 9:
			var b := k*TAU/9.
			g.cyl("washi",.015,.016,.036,p+Vector3(.046*cos(b),0,.046*sin(b)),8)
		g.torus("washi",.029,.004,p+Vector3.UP*.037,Basis.IDENTITY,12,4)
		g.sphere("russet",.006,p+Vector3.UP*.039,.4,6,4)
	for i in 2:
		g.cyl_between("bamboo",Vector3(-.874,.012,.236+i*.016),Vector3(-.554,.012,.23+i*.02),.005,8)
	g.pop()
	kettle = Node3D.new()
	kettle.position = TABLE+POT_HOME
	add_child(kettle)
	var pot := Geo.new(m)
	_turn(pot,"clay",Vector3.ZERO,[[.069,.0],[.071,.012],[.093,.021],[.109,.043],[.113,.071],[.107,.095],[.094,.115],[.068,.127],[.064,.143],[.002,.143]],36)
	pot.torus("fired",.065,.005,Vector3(0,.137,0),Basis.IDENTITY,29,6)
	pot.torus("lip",.107,.002,Vector3(0,.093,0),Basis.IDENTITY,32,6)
	pot.sphere("clay",.068,Vector3(0,.144,0),.26,32,10)
	pot.cyl("fired",.011,.013,.019,Vector3(0,.154,0),14)
	pot.sphere("clay",.021,Vector3(0,.174,0),.69,17,7)
	pot.torus("clay",.057,.012,Vector3(-.113,.081,0),Basis(Vector3.RIGHT,PI*.5),27,9)
	var path := [Vector3(.085,.054,0),Vector3(.127,.069,0),Vector3(.155,.107,0),Vector3(.174,.138,0),SPOUT]
	for j in 4:
		var x:Vector3 = path[j]
		var y:Vector3 = path[j+1]
		var r:float = [.032,.023,.016,.012][j]
		var r2:float = [.023,.016,.012,.012][j]
		pot.push(Transform3D(Basis(Quaternion(Vector3.UP,(y-x).normalized())),x))
		pot.cyl("clay",r2,r,x.distance_to(y)+.005,Vector3.ZERO,16)
		pot.pop()
	pot.cyl_between("crease",SPOUT,SPOUT+Vector3(.006,.0013,0),.008,12)
	_harness(pot)
	_batch(pot,"Yixing",29.,kettle)
	cup = Node3D.new()
	cup.position = TABLE+BOWL
	add_child(cup)
	_cup(pot,Vector3.ZERO)
	_batch(pot,"BluePorcelain",29.,cup)
	infusion = Node3D.new()
	cup.add_child(infusion)
	pot.cyl("tea",.061,.061,.004,Vector3.ZERO,29)
	pot.torus("lip",.058,.002,Vector3(0,.004,0),Basis.IDENTITY,29,5)
	for i in 4:
		pot.blob("ivory",Vector3(.027+i*.004,.005,.011-i*.003),Vector3(.002,.001,.004),6,4)
	_batch(pot,"Jasmine",14.,infusion)
	infusion.visible = false
	vapour = _steam(cup,Vector3(0,.233,0))
	vapour.visible = false
	var mesh := CylinderMesh.new()
	mesh.top_radius = .0065
	mesh.bottom_radius = .004
	mesh.height = 1.
	mesh.radial_segments = 9
	mesh.material = m.stream
	stream = MeshInstance3D.new()
	stream.mesh = mesh
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stream)
	stream.visible = false

func _steam(parent:Node,p:Vector3)->MeshInstance3D:
	var plane := QuadMesh.new()
	plane.size = Vector2(.23,.349)
	var mat := ShaderMaterial.new()
	mat.shader = MIST
	plane.material = mat
	var obj := MeshInstance3D.new()
	obj.mesh = plane
	obj.position = p
	obj.extra_cull_margin = .26
	obj.visibility_range_end = 9.5
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
	return obj

func _pour()->String:
	if pouring:return "等茶汤落稳。"
	pouring = true
	if full:
		h.sound("click",cup.global_position)
		var offset:Vector3 = h.player.camera.global_position-cup.global_position
		interrupted = false
		hand_angle = atan2(offset.x,offset.z)
		arm_axis = Basis(Vector3.UP,hand_angle)
		var sip := create_tween()
		sip.tween_method(_sip_pose,0.,1.,2.34)
		sip.tween_callback(_finish_sip)
		return "轻啜一口，茉莉香从杯沿透出来。"
	var tween := create_tween()
	tween.tween_method(_pour_pose,0.,.31,.589)
	tween.tween_callback(func():h.sound("pour",kettle.global_position))
	tween.tween_method(_pour_pose,.31,.76,1.377)
	tween.tween_method(_pour_pose,.76,1.,.563)
	tween.tween_callback(_finish_pour)
	return "铜架微倾，茉莉花茶注入杯中。"

func _pour_pose(t:float)->void:
	var rising := smoothstep(.012,.35,t)
	var settling := 1.-smoothstep(.714,1.,t)
	var angle := rising*settling
	kettle.rotation.z = -angle*(.693+.033*sin(PI*smoothstep(.34,.742,t)))
	kettle.position = TABLE+PIVOT-kettle.basis*PIN
	counterweight.rotation.z = kettle.rotation.z
	var level := smoothstep(.322,.747,t)
	infusion.visible = level>.001
	infusion.position.y = .016+.044*level
	infusion.scale = Vector3(.873,1.,.873)*lerpf(.733,1.,level)
	vapour.visible = level>.542
	stream.visible = t>.306 and t<.761
	if stream.visible:
		var upper := kettle.transform*SPOUT
		var lower := TABLE+BOWL+Vector3.UP*(infusion.position.y+.001)
		var thick := maxf(.032,smoothstep(.304,.372,t)*(1.-smoothstep(.721,.765,t)))
		var axis := upper-lower
		var basis := Basis(Quaternion(Vector3.UP,axis.normalized()))*Basis.from_scale(Vector3(thick,axis.length(),thick))
		stream.transform = Transform3D(basis,upper.lerp(lower,.5))

func _finish_pour()->void:
	_pour_pose(1.)
	pouring = false
	full = true
	h.label("lake_tea","端杯品茶")
	h.sound("click",kettle.global_position)

func _sip_pose(t:float)->void:
	var cam:Camera3D = h.player.camera
	var camera_xf := cam.global_transform
	camera_xf.origin -= ORIGIN
	var base := TABLE+BOWL
	# Map travel or a camera cut can occur during a sip. Never stretch the
	# sleeve across the world, even for one frame.
	if interrupted or camera_xf.origin.distance_squared_to(base)>8.41:
		interrupted = true
		hand.visible = false
		arm.visible = false
		infusion.visible = false
		vapour.visible = false
		cup.transform = Transform3D(Basis.IDENTITY,base)
		return
	var approach := smoothstep(0.,.211,t)*(1.-smoothstep(.785,1.,t))
	var raised := smoothstep(.216,.452,t)*(1.-smoothstep(.58,.782,t))
	var grip := smoothstep(.141,.216,t)*(1.-smoothstep(.761,.82,t))
	var tilt := smoothstep(.409,.512,t)*(1.-smoothstep(.524,.611,t))
	# First lift vertically clear of the saucer, then follow an arc to the
	# moving camera. The last few centimetres are just below the eye.
	var aim := camera_xf*Vector3(.006,-.097+.035*tilt,-.301+.053*tilt)
	var center := base.lerp(aim,raised)+Vector3.UP*.071*sin(PI*raised)
	var facing := -camera_xf.basis.z
	var yaw := lerp_angle(hand_angle,atan2(-facing.x,-facing.z),raised)
	var orient := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,.672*tilt)
	cup.transform = Transform3D(orient,center)
	if t>.465:
		infusion.visible = false
		vapour.visible = false
	if t>.315:vapour.visible = false
	if t>.399:infusion.position.y = lerpf(.06,.009,tilt)
	# The thumb contacts the near rim and three fingers curl behind it.
	# Both the hand and the cup share a grip frame until the cup is back.
	var rest := camera_xf*Vector3(.259,-.347,-.086)
	var reach := rest.lerp(center,approach)
	reach += arm_axis*Vector3(.065,.104,.033)*sin(PI*approach)
	hand.transform = Transform3D(orient,reach)
	thumb.position.z = .025*(1.-grip)
	fingertips.position.z = -.021*(1.-grip)
	hand.visible = t>.004 and t<.998
	arm.visible = hand.visible
	var wrist := hand.transform*Vector3(.129,.047,.061)
	var elbow := camera_xf*Vector3(.219,-.292,.113)
	var axis := elbow-wrist
	var rotation := Basis(Quaternion(Vector3.UP,axis.normalized()))
	arm.transform = Transform3D(rotation*Basis.from_scale(Vector3(1.,maxf(.085,axis.length()),1.)),wrist)
	if t>.995:cup.rotation = Vector3.ZERO

func _finish_sip()->void:
	_sip_pose(1.)
	pouring = false
	full = false
	h.label("lake_tea","再斟一盏")
	h.sound("click",cup.global_position)
func _shelves(g:Geo)->void:
	# A shallow chest on the east wall. The doors, runners and pulls are
	# modelled separately so light catches the edges of the joinery.
	g.push_tr(Vector3(3.063,0,-.247),-PI*.5)
	g.box("edge",Vector3(3.54,.738,.605),Vector3(0,.423,0))
	g.box("oak",Vector3(3.642,.07,.675),Vector3(0,.827,0))
	g.box("ink",Vector3(3.373,1.793,.042),Vector3(0,1.724,-.247))
	for i in range(-2,3):
		g.box("post",Vector3(.058,1.84,.419),Vector3(i*.853,1.773,-.051))
		if i<2:
			for j in 2:
				var p := Vector3(i*.853+.428,.248+j*.335,.318)
				g.box("chestnut",Vector3(.815,.311,.042),p)
				g.box("oak",Vector3(.712,.23,.033),p+Vector3.BACK*.024)
				g.box("edge",Vector3(.681,.197,.027),p+Vector3.BACK*.035)
				g.box("chestnut",Vector3(.662,.178,.024),p+Vector3.BACK*.041)
				g.sphere("brass",.031,p+Vector3.BACK*.074,.71,12,7)
				g.torus("brass",.049,.007,p+Vector3(0,-.046,.082),Basis(Vector3.RIGHT,PI*.5),15,6)
	for y in [1.45,1.984,2.673]:
		g.box("oak",Vector3(3.516,.058,.45),Vector3(0,y,-.046))
		g.box("edge",Vector3(3.544,.071,.051),Vector3(0,y,.178))
	for i in 4:
		for j in 2:
			var x := (i-1.5)*.853+(j-.5)*.37
			var p := Vector3(x,1.483,-.02)
			var mat:String = ["clay","jade","fired","ink"][i]
			_turn(g,mat,p,[[.096,.0],[.129,.062],[.136,.229],[.125,.256],[.089,.284],[.09,.31]],18)
			g.cyl("edge",.103,.103,.039,p+Vector3.UP*.304,18)
			g.sphere("brass",.023,p+Vector3.UP*.344,.82,11,6)
			g.box("paper",Vector3(.098,.139,.009),p+Vector3(0,.16,.137))
			for k in 2:
				var title:String = ["茉莉","龙井","白毫","普洱","桂花","春芽","红茶","菊花"][i*2+j]
				_tag(title[k],Vector3(2.941,p.y+.029-k*.059+.16,p.x-.247),.052,INK,-PI*.5)
			if i%2:
				var base := Vector3(x,2.014,-.046)
				g.cyl("jade",.088,.089,.271,base,16)
				g.cyl("ivory",.1,.101,.022,base+Vector3.UP*.279,16)
				g.torus("blue",.09,.006,base+Vector3.UP*.214,Basis.IDENTITY,16,5)
			else:
				for k in 6:
					var b := Vector3(x+(k-2.5)*.045,2.183-.018*(k%3),.032)
					g.box("paper",Vector3(.039,.332-.036*(k%3),.21),b)
					g.box(["ink","runner","cushion"][k%3],Vector3(.04,.334-.036*(k%3),.01),b+Vector3.BACK*.11)
					g.box("washi",Vector3(.026,.087,.005),b+Vector3(0,.063,.118))
	for i in 3:
		var base := Vector3(-1.334+.245*i,.863,.068)
		for j in 3:
			var loc := base+Vector3.UP*(.051*j)
			g.cyl("ivory",.089,.056,.068,loc,20)
			g.torus("blue",.086,.004,loc+Vector3.UP*.065,Basis.IDENTITY,20,5)
			if j==2:g.cyl("jade",.079,.079,.002,loc+Vector3.UP*.068,20)
	for x in [-.502,1.24]:
		var loc := Vector3(x,.866,.016)
		g.cyl("bamboo",.094,.086,.193,loc,16)
		g.torus("edge",.095,.007,loc+Vector3.UP*.171,Basis.IDENTITY,16,5)
		for i in 8:
			var dx := rng.randf_range(-.053,.053)
			var tip := loc+Vector3(dx*1.63,rng.randf_range(.28,.44),rng.randf_range(-.044,.044))
			g.cyl_between("oak" if i%2 else "bamboo",loc+Vector3(dx,.116,0),tip,.008,7)
			if i%3==0:g.blob("bamboo",tip,Vector3(.021,.046,.012),9,5)
	var stove := Vector3(.373,.864,.048)
	g.cyl("steel",.184,.164,.067,stove,24)
	g.cyl("wire",.155,.166,.04,stove+Vector3.UP*.06,24)
	_turn(g,"steel",stove,[[.126,.097],[.156,.134],[.161,.207],[.136,.262],[.081,.29]],28)
	g.cyl("edge",.099,.106,.033,stove+Vector3.UP*.278,20)
	g.sphere("brass",.025,stove+Vector3.UP*.312,1.,13,8)
	g.torus("steel",.166,.012,stove+Vector3.UP*.289,Basis(Vector3.RIGHT,PI*.5),32,7)
	g.cyl_between("steel",stove+Vector3(-.111,.182,0),stove+Vector3(-.22,.282,0),.026,12)
	_steam(self,Vector3(2.996,1.313,-.11))
	g.pop()
	_solid(Vector3(3.04,1.291,-.247),Vector3(.682,2.681,3.581))
	# Writing desk underneath the hanging scroll.
	g.box("edge",Vector3(.586,.112,1.642),Vector3(-3.042,.73,1.341))
	g.box("oak",Vector3(.653,.045,1.718),Vector3(-3.042,.803,1.341))
	for j in [-1.,1.]:
		for s in [-1.,1.]:
			g.cyl("post",.043,.03,.721,Vector3(-3.042+j*.212,0,1.341+s*.699),10)
	g.cyl("jade",.079,.069,.177,Vector3(-3.,.827,1.828),16)
	for j in 5:
		var b := Vector3(-3.+rng.randf_range(-.041,.041),.873,1.83+rng.randf_range(-.031,.031))
		var e := b+Vector3(rng.randf_range(-.066,.066),.243+rng.randf_range(0,.12),rng.randf_range(-.065,.065))
		g.cyl_between("bamboo",b,e,.007,7)
		g.cyl_between("ink",e,e+Vector3.UP*.026,.008,7)
	_solid(Vector3(-3.042,.41,1.341),Vector3(.635,.828,1.711))

func _flora(g:Geo)->void:
	# A slender plum branch in a celadon bottle on the far corner of the tea table.
	var foot := TABLE+Vector3(.994,.009,-.244)
	_turn(g,"jade",foot,[[.064,.0],[.077,.031],[.093,.089],[.09,.164],[.043,.214],[.028,.286],[.037,.309],[.032,.31],[.021,.287]],28)
	g.torus("blue",.035,.003,foot+Vector3.UP*.31,Basis.IDENTITY,24,5)
	for k in 3:
		var a := foot+Vector3.UP*.264
		for j in 4:
			var b := a+Vector3((k-.9)*.083,.087+.028*k,rng.randf_range(-.041,.021))
			g.cyl_between("twig",a,b,.0054-.00082*j,7)
			var sprig := b+Vector3(rng.randf_range(-.066,.056),rng.randf_range(.027,.091),rng.randf_range(-.061,.061))
			g.cyl_between("twig",b,sprig,.0025,6)
			g.blob("leaf",b+Vector3(.008,0,.005),Vector3(.029,.007,.012),7,4)
			for i in 5:
				var t := TAU*i/5.
				g.sphere("petal",.011,sprig+Vector3(sin(t)*.012,cos(t)*.012,0),.99,7,4)
			g.sphere("brass",.006,sprig+Vector3.BACK*.008,1.,6,4)
			a = b
	for s in [-1.,1.]:
		var p := Vector3(s*2.725,-.28,4.365)
		_turn(g,"glaze",p,[[.146,.0],[.212,.084],[.239,.287],[.205,.341],[.228,.365],[.217,.396],[.193,.396],[.192,.319]],22)
		g.cyl("crease",.194,.17,.031,p+Vector3.UP*.315,22)
		for j in 47:
			var angle := j*2.39996
			var dir := Vector3(sin(angle),0,cos(angle))
			var side := dir.cross(Vector3.UP)*rng.randf_range(.018,.041)
			var a := p+dir*.091+Vector3.UP*.328
			var b := a+dir*.178+Vector3.UP*rng.randf_range(.252,.564)
			var c := b+dir*rng.randf_range(.193,.358)+Vector3.UP*rng.randf_range(-.231,.091)
			var mat := "leaf" if j%3 else "olive"
			g.quad(mat,a-side*.29,a+side*.29,b+side,b-side)
			g.tri(mat,b-side,b+side,c)
			if j%6==0:
				var tip := b+Vector3.UP*.173
				g.cyl_between("sprout",a,tip,.005,5)
				for i in 6:
					var f := TAU*i/6.
					g.blob("ivory",tip+Vector3(cos(f)*.034,0,sin(f)*.034),Vector3(.025,.012,.025),7,4)
				g.sphere("brass",.018,tip,.736,8,4)
	# Inkwell at the end of the writing desk.
	g.cyl("ink",.066,.074,.092,Vector3(-2.98,.826,.782),16)
	g.torus("brass",.064,.006,Vector3(-2.98,.916,.782),Basis.IDENTITY,20,6)

func _booklet()->void:
	book = Node3D.new()
	book.position = Vector3(-3.031,.853,1.041)
	add_child(book)
	var g := Geo.new(m)
	g.box("paper",Vector3(.347,.027,.247),Vector3(-3.031,.839,1.167))
	g.box("ink",Vector3(.357,.006,.261),Vector3(-3.031,.826,1.167))
	_batch(g,"Leaves",19.)
	g.box("ink",Vector3(.357,.008,.262),Vector3(0,.003,.126))
	g.box("paper",Vector3(.249,.003,.059),Vector3(0,.008,.191))
	for i in 4:
		g.box("washi",Vector3(.006,.013,.024),Vector3((i-1.5)*.085,.005,.013))
	_batch(g,"JournalCover",19.,book)
	_tag("听 荷 手 记",Vector3(0,.012,.191),.031,INK,PI*.5,book,-PI*.5)

func _read()->String:
	reading = not reading
	h.label("lake_book","合上手记" if reading else "翻开茶舍手记")
	h.sound("paper",book.global_position)
	create_tween().tween_property(book,"rotation:x",-2.963 if reading else 0.,.447).set_trans(Tween.TRANS_SINE)
	if reading:
		h.note("听荷手记 · 玉湖南岸","午后，风把柳条送到了窗前。\n\n今天用的是茉莉花茶。先温杯，投一小撮茶，水略放凉再冲。花香浮起来时，别急着喝，等茶汤透亮。\n\n从窗边往左看，木廊在树后露了一角。黄昏的湖面最静，等灯一亮，就能看见自己坐在水里。")
	return "翻到湖边的这一页。" if reading else "轻轻合上手记。"




func _clear_eaves()->void:
	# Keep both LODs of the willow at the western corner. Only this instance
	# needs a slightly narrower crown next to the new eave. Godot's dummy
	# renderer doesn't retain the baked multimesh transforms.
	if DisplayServer.get_name()=="headless" or not h.world.trees_root:return
	var at := Vector3(-1020.,0.,-1840.375)
	var bounds := AABB(at-Vector3(1.09,.71,1.09),Vector3(2.18,8.,2.18))
	for batch in h.world.trees_root.get_children():
		if not batch is MultiMeshInstance3D:continue
		var mm:MultiMesh = batch.multimesh
		if not mm:continue
		var xf:Transform3D = batch.global_transform
		if not (xf*batch.get_aabb()).intersects(bounds):continue
		for i in mm.instance_count:
			var item := mm.get_instance_transform(i)
			var root_pos := xf*item.origin
			if root_pos.distance_squared_to(at)>1.16:continue
			var revised := mm.duplicate(false) as MultiMesh
			item.basis = item.basis.scaled(Vector3(.77,1.,.77))
			item.origin += Vector3(-1.24,0.,-.83)
			revised.set_instance_transform(i,item)
			batch.multimesh = revised
			break

func _shade(p:Vector3,r:Vector2,opacity:float,parent:Node=null)->void:
	var mesh := PlaneMesh.new()
	mesh.size = r*2.
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/lake_shadow.gdshader")
	mat.set_shader_parameter("density",opacity)
	mesh.material = mat
	var o := MeshInstance3D.new()
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.mesh = mesh
	o.position = p
	o.visibility_range_end = 20.
	if parent:parent.add_child(o)
	else:add_child(o)

func _shadows()->void:
	# Diffuse contact around the feet and on the linen. These short-range
	# soft shadows stay in place when the room lamp or weather changes.
	_shade(Vector3(-.15,.003,-1.34),Vector2(1.92,.997),.42)
	for p in [Vector3(-.922,.004,-.339),Vector3(-1.984,.004,-1.248),Vector3(2.088,.004,-1.237)]:
		_shade(p,Vector2(.59,.59),.48)
	for p in [Vector3(-3.04,.003,1.34),Vector3(3.13,.003,-.213)]:
		_shade(p,Vector2(.756,1.587),.57)
	var linen := TABLE+Vector3.UP*.0077
	for x in [-.392,.713]:_shade(linen+Vector3(x,0,.06),Vector2(.16,.149),.52)
	_shade(linen+Vector3(-.736,0,.021),Vector2(.269,.233),.63)
	_shade(linen+Vector3(.175,0,.094),Vector2(.652,.356),.6)
	_shade(TABLE+Vector3(.994,.008,-.228),Vector2(.162,.149),.65)
	_shade(TABLE+Vector3(.364,.0608,.114),Vector2(.148,.124),.67)
	_shade(TABLE+Vector3(.138,.0606,.114),Vector2(.165,.183),.7)

func _cradle(g:Geo)->void:
	var base := Vector3(PIVOT.x,.06,PIVOT.z)
	g.box("edge",Vector3(.211,.018,.335),base+Vector3.UP*.009)
	g.box("brass",Vector3(.207,.003,.33),base+Vector3.UP*.019)
	g.box("glaze",Vector3(.187,.011,.315),base+Vector3.UP*.025)
	for side in [-1.,1.]:
		var pin := PIVOT+Vector3(0,0,.135*side)
		var foot := base+Vector3(0,.031,.135*side)
		for s in [-1.,1.]:
			var a := foot+Vector3(.071*s,0,0)
			var b := a+Vector3(-.038*s,.065,0)
			var c := pin+Vector3(.012*s,-.04,0)
			g.cyl_between("brass",a,b,.008,11)
			g.cyl_between("wire",b,c,.008,11)
			g.cyl_between("brass",c,pin,.008,12)
			g.sphere("brass",.0083,b,1.,9,6)
		g.box("wire",Vector3(.171,.012,.037),foot)
		g.box("brass",Vector3(.169,.004,.036),foot+Vector3.UP*.007)
		g.torus("brass",.021,.0055,foot+Vector3.UP*.092,Basis(Vector3.RIGHT,PI*.5),24,7)
		g.cyl_between("steel",pin-Vector3(0,0,.014),pin+Vector3(0,0,.014),.023,20)
		g.torus("brass",.023,.0041,pin+Vector3(0,0,.012*side),Basis(Vector3.RIGHT,PI*.5),22,6)
	# The front pivot carries a short counterweighted lever and a thumb knob.
	counterweight = Node3D.new()
	counterweight.position = TABLE+PIVOT
	add_child(counterweight)
	var knob := Geo.new(m)
	var end := Vector3(-.095,.008,.165)
	knob.cyl_between("brass",Vector3(0,0,.121),Vector3(0,0,.167),.0117,14)
	knob.cyl_between("wire",Vector3(0,0,.164),end,.0073,11)
	knob.cyl_between("brass",end-Vector3(0,0,.012),end+Vector3(0,0,.026),.0077,11)
	knob.sphere("glaze",.017,end+Vector3(0,0,.026),1.,19,11)
	knob.sphere("brass",.011,Vector3(0,0,.172),1.,11,7)
	_batch(knob,"PourLever",12.,counterweight)

func _harness(g:Geo)->void:
	g.torus("brass",.113,.0034,PIN,Basis.IDENTITY,38,6)
	g.torus("wire",.072,.004,Vector3.UP*.008,Basis.IDENTITY,32,6)
	for s in [-1.,1.]:
		g.cyl_between("wire",PIN+Vector3(0,0,.102*s),PIN+Vector3(0,0,.136*s),.009,12)
		var lower := Vector3(0,.009,.072*s)
		var middle := Vector3(0,.032,.102*s)
		var upper := PIN+Vector3(0,0,.114*s)
		g.cyl_between("brass",lower,middle,.0042,9)
		g.cyl_between("brass",middle,upper,.0042,9)
		g.sphere("brass",.006,middle,1.,9,5)

func _finger(g:Geo,path:Array,radii:Array,mat:String="skin")->void:
	# Smooth, tapering elliptical sections follow the knuckle centreline.
	# Transport the cross section along each finger instead of overlapping
	# cylinders and spheres at the joints.
	var trail := PackedVector3Array()
	var widths := PackedFloat32Array()
	for i in range(path.size()-1):
		var a:Vector3 = path[maxi(0,i-1)]
		var b:Vector3 = path[i]
		var c:Vector3 = path[i+1]
		var d:Vector3 = path[mini(path.size()-1,i+2)]
		for j in 3:
			trail.append(b.cubic_interpolate(c,a,d,j/3.))
			widths.append(lerpf(radii[i],radii[i+1],j/3.))
	trail.append(path[-1])
	widths.append(radii[-1])
	var axis := (trail[-1]-trail[-2]).normalized()
	for j in range(1,5):
		var t := j*PI*.125
		trail.append(path[-1]+axis*radii[-1]*sin(t))
		widths.append(maxf(.00001,radii[-1]*cos(t)))
	var pos := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var prev := Vector3.UP
	var sides := 12
	for j in trail.size():
		var tangent := (trail[mini(j+1,trail.size()-1)]-trail[maxi(j-1,0)]).normalized()
		var u := tangent.cross(prev).normalized()
		var v := u.cross(tangent)
		prev = v
		for i in sides:
			var t := TAU*i/sides
			var radial := u*cos(t)+v*sin(t)
			var n := radial
			if j>=trail.size()-4:
				var a := (j-trail.size()+5)*PI*.125
				n = radial*cos(a)+axis*sin(a)
			pos.append(trail[j]+radial*widths[j])
			normals.append(n)
			uv.append(Vector2(i/float(sides),j/float(trail.size())))
	var st := g._tool(mat+"|raw")
	for j in range(trail.size()-1):
		for i in sides:
			var a := sides*j+i
			var b := sides*j+(i+1)%sides
			for k in [a,b,b+sides,a,b+sides,a+sides]:
				st.set_normal(normals[k])
				st.set_uv(uv[k])
				st.add_vertex(pos[k])

func _fingers()->void:
	hand = Node3D.new()
	hand.name = "RightHand"
	add_child(hand)
	hand.visible = false
	arm = Node3D.new()
	arm.name = "CuffedSleeve"
	add_child(arm)
	arm.visible = false
	fingertips = Node3D.new()
	thumb = Node3D.new()
	hand.add_child(fingertips)
	hand.add_child(thumb)
	var g := Geo.new(m)
	# Four metacarpals merge into a continuous tapered palm at the wrist.
	g.push_tr(Vector3(.105,.04,.019),.693,.037,-.038)
	g.blob("skin",Vector3.ZERO,Vector3(.032,.038,.066),28,14)
	g.pop()
	g.blob("skin",Vector3(.085,.04,-.008),Vector3(.028,.038,.034),23,12)
	g.blob("skin",Vector3(.099,.047,.042),Vector3(.034,.032,.029),20,11)
	g.cyl_between("skin",Vector3(.105,.042,.034),Vector3(.14,.047,.07),.031,23)
	_batch(g,"Palm",4.,hand)
	var starts := [Vector3(.094,.062,-.017),Vector3(.087,.044,-.018),Vector3(.087,.028,-.014),Vector3(.092,.015,-.002)]
	for i in 4:
		var y:float = [.061,.044,.029,.015][i]
		var r:float = [.00932,.00918,.00856,.00762][i]
		var z:float = [-.069,-.065,-.055,-.044][i]
		var end:float = [.006,.003,.011,.029][i]
		var base:Vector3 = starts[i]
		var knuckle := Vector3(.066,y+.003,-.029+.004*i)
		var joint := Vector3(.046,y+.005,z*.784)
		var tip := Vector3(end,y,z)
		_finger(g,[base,knuckle,joint,joint.lerp(tip,.655)-Vector3(0,0,.0042),tip],[r*1.42,r*1.18,r*1.06,r*.942,r*.89])
		g.blob("nail",tip+Vector3(.001,.001,-r*.877),Vector3(r*.77,r*.535,.0014),12,6)
	_batch(g,"Grip",4.,fingertips)
	_finger(g,[Vector3(.107,.055,.038),Vector3(.085,.058,.05),Vector3(.06,.056,.055),Vector3(.036,.053,.063),Vector3(.015,.054,.066)],[.019,.015,.013,.011,.0104])
	g.push_tr(Vector3(.015,.056,.0755),.076,-.148)
	g.blob("nail",Vector3.ZERO,Vector3(.0081,.0067,.00156),16,7)
	g.pop()
	_batch(g,"Thumb",4.,thumb)
	g.cyl("cuff",.069,.036,1.,Vector3.ZERO,27)
	g.cyl("twill",.041,.036,.094,Vector3.ZERO,27)
	for j in 8:
		var at := .007+j*.0114
		g.cyl("cuff",.0372+.00051*j,.0367+.00051*j,.003,Vector3(0,at,0),23)
	g.cyl("paper",.0367,.0363,.003,Vector3(0,.003,0),25)
	g.cyl("twill",.046,.041,.024,Vector3(0,.093,0),25)
	g.cyl("cuff",.048,.045,.023,Vector3(0,.115,0),25)
	g.cyl("twill",.046,.047,.017,Vector3(0,.139,0),25)
	_batch(g,"LinenSleeve",5.,arm)

