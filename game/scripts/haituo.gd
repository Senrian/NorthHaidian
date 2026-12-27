extends Node3D
## Haituo summer valley. The resort is built in the local tangent plane,
## while the lake outline and physical shoreline share the north height grid.
const O:=Vector3(-3968,115,-9904)
const C:=Vector2(-24.,8.)
const R:=Vector2(82.,54.)
const U:=Vector3.UP
const LEVEL:=-.36
const TOP:=.157
const BANK=preload("res://scripts/islets.gd")
const COFFEE:=Vector3(-18.,.94,67.)
const STOOL:=Vector3(44.,.62,-57.)
var h
var y
var shore:=Node3D.new()
var m:Dictionary
var water:=ShaderMaterial.new()
var lawn:=ShaderMaterial.new()
var rng:=RandomNumberGenerator.new()
var solid:=StaticBody3D.new()
var grove:={}
var beds:={}
var plant_mats:Array[ShaderMaterial]=[]
var flowers:Array=[]
var check:=.0
var weather:=-1
var last_eye:=Vector3.INF
var lamps:Array[OmniLight3D]=[]
var night:=-1.
var corner:Mesh
var cap:Mesh
var bungalow:Mesh
var balcony:Mesh
var coach:Mesh
var gear:Mesh

func install(hub)->void:
	var start:=Time.get_ticks_msec()
	h=hub
	y=h.yard
	position=O
	name="Haituo"
	rng.seed=168814
	shore.name="Shore"
	add_child(shore)
	add_child(solid)
	_colours()
	_basin()
	_cafe()
	_resort()
	_meadow()
	_bank()
	h.action("haituo_coffee",O+COFFEE,2.8,"坐下喝杯湖畔咖啡",_sip)
	h.action("haituo_camp",O+STOOL,2.65,"坐到天幕下歇脚",_rest)
	print("[Haituo] shore, lodge and camp ",Time.get_ticks_msec()-start," ms")

func _sip()->String:
	h.sit(O+Vector3(-18.12,1.426,67.93),O+Vector3(-28.,1.813,-39.))
	h.player.camera.fov=57.
	h.sound("click",O+COFFEE)
	return ""

func _rest()->String:
	h.sit(O+Vector3(44.,1.329,-57.),O+Vector3(12.,.67,-16.))
	h.player.camera.fov=63.
	return ""

func _colours()->void:
	m=y.mats.duplicate()
	for row in [["pinewood","a57952"],["chestnut","65412e"],["bark","3f3127"],["cladding","c59565"],["barn","9f4329"],["umberroof","7c3924"],["deck","ad8765"],["skirt","f7ead3"]]:
		var a:StandardMaterial3D=m.worn.duplicate()
		a.albedo_color=Color(row[1])
		a.roughness=.793
		m[row[0]]=a
	for row in [["aluminium","e7e3da",.47],["stripe","417a77",.67],["rim","989894",.41],["rubber","282425",.97],["frame","332c27",.728],["glaze","243e44",.093],["dusk","3c5961",.154],["sunlit","ecad65",.252],["china","fcf6da",.258],["coffee","3c1708",.137],["twine","b2a384",.877],["stripe_red","a94939",.79]]:
		var a:=StandardMaterial3D.new()
		a.albedo_color=Color(row[1])
		a.roughness=row[2]
		m[row[0]]=a
	m.glaze.metallic=.318
	m.dusk.metallic=.277
	m.rim.metallic=.513
	m.twine.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.sunlit.emission_enabled=true
	m.sunlit.emission=Color("ffac56")
	m.sunlit.emission_energy_multiplier=1.21
	m.sunlit.cull_mode=BaseMaterial3D.CULL_DISABLED
	for row in [["cloth","fff9ec"],["hem","dac9ae"],["rope","f2e6ce"]]:
		var cloth:StandardMaterial3D=h.yard.kitchen.m.linen.duplicate()
		cloth.albedo_color=Color(row[1])
		cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
		m[row[0]]=cloth
	water.shader=preload("res://scripts/haituo_water.gdshader")
	lawn.shader=preload("res://scripts/haituo_lawn.gdshader")
	var current=h.get_node("Creek").stream.get_shader_parameter("current_map")
	water.set_shader_parameter("terrain",h.world.north.material.get_shader_parameter("grid"))
	water.set_shader_parameter("current_map",current)
	lawn.set_shader_parameter("current_map",current)
	for pair in [["turf","surface/grass_ground"],["path","yard/grass_path_3"],["pebble","yard/gravel_floor_02"]]:
		lawn.set_shader_parameter(pair[0],load("res://assets/"+pair[1]+"_Diffuse.jpg"))
		if pair[0]!="pebble":lawn.set_shader_parameter(pair[0]+"_n",load("res://assets/"+pair[1]+"_nor_gl.jpg"))

func _process(dt:float)->void:
	check-=dt
	if check>0.:return
	check=.108
	var cam:=get_viewport().get_camera_3d()
	if not cam:return
	var eye:=cam.global_position
	var close:=eye.distance_squared_to(O)<790.*790.
	if visible!=close:visible=close
	if not close:return
	if last_eye.distance_squared_to(eye)>.04:
		for mat in plant_mats:mat.set_shader_parameter("eye",eye)
		last_eye=eye
	if h.world.weather!=weather:
		weather=h.world.weather
		var wet:=1. if weather>=2 else .0
		var cold:=1. if weather==1 else .0
		lawn.set_shader_parameter("wet",wet)
		lawn.set_shader_parameter("season",cold)
		for mat in plant_mats:
			mat.set_shader_parameter("wet",wet)
			mat.set_shader_parameter("season",cold)
		for key in ["chestnut","cladding","barn","deck","umberroof"]:
			m[key].roughness=.802-.39*wet
	for field in ["sky_reflect","sun_glint","sun_dir","breeze","shower"]:
		var value=h.mats.water_material.get_shader_parameter(field)
		if value!=null:water.set_shader_parameter(field,value)
	var hour:float=h.main.daylight.hour
	var light:=1.-smoothstep(5.66,7.1,hour)+smoothstep(16.88,18.76,hour)
	if absf(light-night)>.01:
		night=light
		m.sunlit.emission_energy_multiplier=.094+2.48*night
		for lamp in lamps:
			lamp.visible=night>.02
			lamp.light_energy=1.767*night

func _lamp(pos:Vector3)->void:
	var lamp:=OmniLight3D.new()
	lamp.position=pos
	lamp.light_color=Color("ffbe7c")
	lamp.omni_range=6.2
	lamp.omni_attenuation=1.32
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=32.
	lamp.distance_fade_length=16.
	shore.add_child(lamp)
	lamps.append(lamp)

func _box(pt:Vector3,size0:Vector3,angle:=0.)->void:
	var slab:=CollisionShape3D.new()
	var body:=BoxShape3D.new()
	body.size=size0
	slab.shape=body
	slab.position=pt
	slab.rotation.y=angle
	solid.add_child(slab)

func _model(key:String,p:Vector3,height:float,yaw:=0.,reach:=42.)->Node3D:
	return y.model(shore,key,p,height,yaw,-1,reach)

func _place(mesh:Mesh,p:Vector3,angle:float,reach:float,s:=1.,cast:=true)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.position=p
	node.rotation.y=angle
	node.scale=Vector3.ONE*s
	node.visibility_range_end=reach
	node.visibility_range_end_margin=reach*.064
	if not cast:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shore.add_child(node)
	return node

func _edge(a:float,frac:float)->Vector2:
	return C+R*Vector2.from_angle(a)*(frac-.058*sin(3.*a)-.043*cos(5.*a)+.036*sin(2.*a))

func _p(p:Vector2,level:float)->Vector3:
	return Vector3(p.x,level,p.y)

func _elevation(p:Vector2)->float:
	return h.world.north.height(O.x+p.x,O.z+p.y)-O.y

func _basin()->void:
	var ground:=PlaneMesh.new()
	ground.size=Vector2(320.,270.)
	ground.material=lawn
	var turf:=MeshInstance3D.new()
	turf.mesh=ground
	turf.position.y=.026
	turf.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	turf.visibility_range_end=605.
	add_child(turf)
	var deck:=Geo.new({"pool":water})
	var shoreline:=PackedVector2Array()
	for i in 96:shoreline.append(Vector2(O.x,O.z)+_edge(TAU*i/96.,.973))
	h.world.map_data.haituo=shoreline
	var boundary:=PackedVector3Array()
	for i in 320:
		var a:=TAU*i/320.
		var b:=TAU*(i+1)/320.
		deck.tri("pool",_p(C,LEVEL),_p(_edge(a,1.082),LEVEL),_p(_edge(b,1.082),LEVEL))
		var pt:=_p(_edge(a,.973),LEVEL-.04)
		var end:=_p(_edge(b,.973),LEVEL-.04)
		boundary.append_array(PackedVector3Array([pt,end,pt-U*2.63,pt-U*2.63,end,end-U*2.63]))
	var node:=deck.commit(self,"HaituoWater",false)
	node.visibility_range_end=741.
	var form:=ConcavePolygonShape3D.new()
	form.backface_collision=true
	form.set_faces(boundary)
	var edge:=CollisionShape3D.new()
	edge.shape=form
	solid.add_child(edge)

func _shade(g:Geo,p:Vector3,r:float)->void:
	g.cyl("chestnut",.034,.043,2.78,p,10)
	g.cyl("frame",.196,.284,.126,p,16)
	var head:=p+U*2.81
	for j in 12:
		var a:=j*TAU/12.
		var b:=(j+1)*TAU/12.
		var edge_a:=p+_p(Vector2.from_angle(a)*r,2.151)
		var edge_b:=p+_p(Vector2.from_angle(b)*r,2.151)
		var v:=edge_a.lerp(edge_b,.5)-U*.059
		g.tri("cloth",head,edge_a,v)
		g.tri("cloth",head,v,edge_b)
		g.quad("hem",edge_a,edge_b,edge_b-U*.112,edge_a-U*.112)
		g.cyl_between("chestnut",head-U*.079,edge_a-U*.013,.013,6)
		g.cyl_between("chestnut",head-U*.923,head.lerp(edge_a,.38)-U*.073,.012,6)
	g.sphere("chestnut",.067,head,1.2,8,4)

func _cup(g:Geo,p:Vector3)->void:
	g.cyl("china",.093,.091,.011,p,20)
	g.cyl("china",.057,.041,.082,p+U*.012,22)
	g.cyl("coffee",.052,.052,.002,p+U*.094,18)
	g.torus("china",.031,.007,p+Vector3(.054,.058,0),Basis(Vector3.RIGHT,PI*.5),13,5)
	g.torus("flax",.019,.0021,p+U*.095,Basis.IDENTITY,19,4)

func _cafe()->void:
	var g:=Geo.new(m)
	var n:=Geo.new(m)
	# Broad landward walk joined to a deck on piles.
	for row in 94:
		var z:=58.1+.223*row
		var wide:=z<70.1
		var width:=17.84 if wide else 3.372
		var x:=-21. if wide else -24.
		g.box("deck",Vector3(width,.094,.217),Vector3(x,TOP-.047,z))
		for k:float in [-1.,1.]:n.cyl("rim",.011,.011,.002,Vector3(x+k*(width*.5-.173),TOP,z),6)
	_box(Vector3(-21.,TOP-.18,64.03),Vector3(17.84,.36,12.09))
	_box(Vector3(-24.,TOP-.093,74.588),Vector3(3.37,.186,9.16))
	for j in 9:
		var x:=-29.641+2.16*j
		g.box("chestnut",Vector3(.185,.28,12.18),Vector3(x,TOP-.228,64.03))
		for z:float in [58.34,62.2,65.9,69.81]:
			var root:=minf(-.48,_elevation(Vector2(x,z))-.156)
			g.cyl("elm",.135,.16,TOP-root-.061,Vector3(x,root,z),10)
			g.cyl("frame",.149,.149,.068,Vector3(x,-.221,z),10)
		if j%2==0:
			g.cyl("chestnut",.096,.102,1.06,Vector3(x,TOP,58.31),9)
			g.cyl("sunlit",.083,.083,.152,Vector3(x,TOP+1.056,58.31),10)
			g.cyl("frame",.056,.116,.061,Vector3(x,TOP+1.208,58.31),10)
	for k in 3:
		for j in 32:
			var a:=Vector3(-29.64+.54*j,TOP+.23+.308*k-.117*sin(PI*(j%8)/8.),58.31)
			var b:=Vector3(-29.64+.54*(j+1),TOP+.23+.308*k-.117*sin(PI*((j+1)%8)/8.),58.31)
			g.cyl_between("twine",a,b,.016,6)
	_box(Vector3(-21.,TOP+.496,58.31),Vector3(17.66,1.09,.112))
	for p:Vector3 in [Vector3(-16.9,TOP,66.63),Vector3(-27.78,TOP,61.73)]:
		_shade(g,p,2.327)
		_box(p+U*1.09,Vector3(.107,2.2,.107))
	for p:Vector3 in [Vector3(-18,TOP,67),Vector3(-15.5,TOP,61.22),Vector3(-26.36,TOP,62.18)]:
		g.cyl("frame",.184,.276,.052,p,15)
		g.cyl("frame",.051,.067,.656,p+U*.04,11)
		g.cyl("worn",.549,.548,.069,p+U*.686,32)
		g.torus("chestnut",.538,.014,p+U*.746,Basis.IDENTITY,32,5)
		_box(p+U*.376,Vector3(.79,.75,.79))
		_cup(n,p+Vector3(-.23,.756,.132))
		_cup(n,p+Vector3(.21,.756,-.135))
		for j in [-1.,1.]:
			var at:=p+Vector3(0,0,.938*j)
			var node:=_model("folding_wooden_stool",at,.464,PI*.5*j,62.)
			node.rotation.y+=.058
			_box(at+U*.211,Vector3(.405,.433,.405))
	_model("furniture/binder_notebook",Vector3(-18.13,TOP+.758,66.75),.045,.34,21.)
	_model("wooden_lantern_01",Vector3(-23.036,TOP,69.38),.51,.523,52.)
	_model("furniture/potted_plant_02",Vector3(-29.3,TOP,69.1),.945,.289,67.)
	_lamp(Vector3(-17.,TOP+1.98,66.57))
	_lamp(Vector3(-27.9,TOP+1.98,61.7))
	# The coffee bar opens toward the south pier entrance.
	var kiosk:=Vector3(-16.,0,82.5)
	_cabin(kiosk,PI,1.04,true)
	_cabin(Vector3(-45,0,87.3),PI-.184,.945)
	var sign_:Label3D=h.world._label(shore,"海 坨   ·   湖 畔 咖 啡",kiosk+Vector3(0,3.413,-6.062),.354,Color("ffe9bd"),"serif_bold",PI)
	sign_.visibility_range_end=71.
	y.mesh(g,shore,"CoffeePier",392.)
	y.mesh(n,shore,"CupAndSaucer",24.)

func _frames(g:Geo,p:Vector3,w:float,height:float,glow:bool)->void:
	g.box("frame",Vector3(w+.123,height+.137,.11),p-Vector3.BACK*.031)
	g.box("sunlit" if glow else "dusk",Vector3(w,height,.079),p)
	for side:float in [-1.,1.]:
		g.box("chestnut",Vector3(.092,height+.198,.141),p+Vector3(side*(w*.5+.055),0,.018))
		g.box("skirt",Vector3(w+.291,.128,.181),p+Vector3(0,side*(height*.5+.051),.024))
	g.box("skirt",Vector3(.059,height,.064),p+Vector3.BACK*.064)
	g.box("skirt",Vector3(w,.059,.064),p+Vector3(0,.181*height,.064))

func _cabin_mesh()->void:
	var g:=Geo.new(m)
	var d:=Geo.new(m)
	g.box("brick",Vector3(11.41,.676,7.612),Vector3(0,.275,0))
	g.box("cladding",Vector3(11.206,5.734,7.443),Vector3(0,3.313,0))
	for side:float in [-1.,1.]:
		var z:=side*3.715
		g.push_tr(Vector3(0,0,z),0. if side>0. else PI)
		g.tri("pinewood",Vector3(-5.609,6.17,0),Vector3(0,9.613,0),Vector3(5.609,6.17,0))
		for x in [-5.462,-2.34,2.34,5.462]:
			g.box("bark",Vector3(.216,5.862,.223),Vector3(x,3.317,.016))
		for x in [-3.931,3.931]:
			for lvl in 2:_frames(g,Vector3(x,1.961+lvl*2.727,.123),1.792,1.737,lvl==0 and x<0.)
		g.box("bark",Vector3(4.482,7.461,.21),Vector3(0,4.293,.078))
		for i in range(-3,4):
			var x:=i*.584
			var height:=8.267-absf(x)*.39
			g.box("sunlit" if i%3==1 else "glaze",Vector3(.52,height-.62,.104),Vector3(x,(height+.62)*.5,.208))
		for high in [2.837,3.487,5.71,6.97]:
			g.box("chestnut",Vector3(4.48,.121,.18),Vector3(0,high,.224))
		for j in 3:
			var xx:=(j-1)*1.11
			g.box("chestnut",Vector3(.093,7.09,.166),Vector3(xx,4.02,.256))
		g.box("chestnut",Vector3(11.787,.245,.417),Vector3(0,3.25,.167))
		g.box("chestnut",Vector3(11.923,.253,.32),Vector3(0,6.103,.107))
		# Deep balcony and a central cross brace below the eaves.
		g.box("pinewood",Vector3(5.967,.176,1.94),Vector3(0,3.264,1.04))
		for j in [-1.,1.]:
			g.cyl("bark",.117,.144,3.287,Vector3(2.682*j,0,1.723),8)
			g.cyl_between("chestnut",Vector3(2.68*j,2.327,1.723),Vector3(1.817*j,3.217,1.723),.069,7)
			g.box("chestnut",Vector3(.121,.122,1.988),Vector3(j*2.857,4.387,.998))
			g.cyl_between("bark",Vector3(j*3.752,6.14,.166),Vector3(0.,8.599,.166),.09,7)
		g.box("bark",Vector3(5.851,.124,.15),Vector3(0,4.387,1.886))
		for i in 19:g.box("chestnut",Vector3(.096,1.046,.094),Vector3((i-9)*.318,3.847,1.886))
		g.pop()
		d.push_tr(Vector3(0,0,z),0. if side>0. else PI)
		for j in 19:
			for k in [-1.,1.]:
				d.box("pinewood",Vector3(3.284,.026,.087),Vector3(k*3.991,.743+.277*j,.023))
		for k in [-1.,1.]:
			d.box("rim",Vector3(.032,.42,.052),Vector3(.194*k,1.545,.317))
			for q in 7:d.box("bark",Vector3(.068,1.044,.076),Vector3(k*2.86,3.856,q*.241+.251))
		d.pop()
		# Each roof panel follows the true ridge pitch. A deep fascia and
		# standing seams make the roof read from the opposite shore.
		var pitch:=-side*.55
		var axis:=Basis(Vector3.BACK,pitch)
		var origin:=Vector3(3.233*side,7.694,0)
		g.box("barn",Vector3(7.588,.254,9.278),origin,0,0,pitch)
		for j in [-1.,1.]:
			g.box("skirt",Vector3(7.652,.266,.139),origin+Vector3(0,-.034,j*4.66),0,0,pitch)
			g.box("bark",Vector3(7.588,.133,.118),origin+Vector3(0,-.157,j*4.71),0,0,pitch)
		for j in 17:d.box("umberroof",Vector3(7.631,.034,.065),origin+axis*Vector3(0,.133,(j-8)*.554),0.,0.,pitch)
		g.box("bark",Vector3(.215,.248,9.586),Vector3(6.391*side,5.68,0))
		g.push_tr(Vector3(5.604*side,0,0),side*PI*.5)
		for a in [-1.928,1.928]:
			for j in 2:_frames(g,Vector3(a,2.057+j*2.784,.089),1.647,1.472,false)
		g.pop()
	g.cyl_between("umberroof",Vector3(0,9.694,-4.727),Vector3(0,9.694,4.727),.156,9)
	g.box("brick",Vector3(.809,3.42,.986),Vector3(-3.452,8.158,-1.48))
	g.box("bark",Vector3(.98,.17,1.134),Vector3(-3.452,9.941,-1.48))
	for k in 4:
		g.box("paving",Vector3(3.284,(4-k)*.132,.432),Vector3(0,(4-k)*.066,3.978+k*.396))
	bungalow=g.to_mesh()
	balcony=d.to_mesh()

func _cabin(p:Vector3,angle:float,s:float,shop:=false)->void:
	if bungalow==null:_cabin_mesh()
	_place(bungalow,p,angle,638.,s)
	_place(balcony,p,angle,88.,s)
	_box(p+U*(2.951*s),Vector3(11.392,6.,7.789)*s,angle)
	for sign_:float in [-1.,1.]:
		for side:float in [-1.,1.]:
			var pos:=p+Vector3(2.68*side,1.572,5.432*sign_).rotated(U,angle)*s
			_box(pos,Vector3(.217,3.16,.217)*s,angle)
		for k in 4:
			var c:=Vector3(0,(4-k)*.066,(3.978+k*.396)*sign_).rotated(U,angle)*s
			if sign_>0.:_box(p+c,Vector3(3.277,(4-k)*.132,.434)*s,angle)
	if shop:
		_lamp(p+Vector3(.0,2.316,-5.16))
		for a in [-1.,1.]:
			_model("furniture/potted_plant_04",p+Vector3(2.038*a,0,-5.94),1.38,a,67.)
		# Cafe plaque on the outer edge of the balcony.
		var board:=Geo.new(m)
		board.box("chestnut",Vector3(4.969,.737,.157),p+Vector3(0,3.421,-5.974))
		board.box("skirt",Vector3(5.173,.106,.28),p+Vector3(0,3.829,-5.98))
		y.mesh(board,shore,"CoffeeSign",119.)

# Rounded aluminium-bodied travel trailers. The arched outer contour is
# extruded across Z; panels, marker lights and wheel wells vary by model.
func _coach_mesh()->void:
	var g:=Geo.new(m)
	var d:=Geo.new(m)
	var shell:=PackedVector2Array()
	for k in 4:
		var centre:Vector2=[Vector2(2.719,2.42),Vector2(-2.719,2.42),Vector2(-2.719,1.218),Vector2(2.719,1.218)][k]
		for i in 8:
			shell.append(centre+Vector2.from_angle((k+i/7.)*PI*.5)*Vector2(.861,.639))
	for j in shell.size():
		var a:=shell[j]
		var b:=shell[(j+1)%shell.size()]
		var left:=Vector3(a.x,a.y,-1.226)
		var right:=Vector3(b.x,b.y,-1.226)
		var offset:=Vector3.BACK*2.452
		g.quad("aluminium",left,left+offset,right+offset,right)
		g.tri("aluminium",Vector3(0,1.826,1.226),right+offset,left+offset)
		g.tri("aluminium",Vector3(0,1.826,-1.226),left,right)
		for k in [0.,1.]:d.cyl_between("rim",left+k*offset,right+k*offset,.019,5)
	g.box("rubber",Vector3(5.624,.153,2.257),Vector3(0,.584,0))
	for side:float in [-1.,1.]:
		var z:=side*1.237
		for wheel in [-.527,.528]:
			var center:=Vector3(wheel,.456,z)
			g.torus("rubber",.346,.112,center,Basis(Vector3.RIGHT,PI*.5),20,8)
			g.cyl_between("rim",center-Vector3.BACK*.13,center+Vector3.BACK*.13,.251,14)
			d.cyl_between("frame",center-Vector3.BACK*.143,center+Vector3.BACK*.143,.127,12)
			for j in 6:d.sphere("rim",.027,center+Vector3(cos(j*PI/3.)*.084,sin(j*PI/3.)*.084,side*.147),1.,6,3)
		g.box("frame",Vector3(2.274,.104,.216),Vector3(0,.938,z))
		g.box("stripe",Vector3(6.86,.174,.034),Vector3(0,1.368,z))
		d.box("frame",Vector3(6.912,.047,.039),Vector3(0,1.194,z))
		for x:float in [-1.921,.295,2.438]:
			if x>1. and side>0.:continue
			var width:=1.841 if x<1. else 1.139
			g.box("rubber",Vector3(width,.93,.043),Vector3(x,2.014,z))
			g.box("glaze",Vector3(width-.104,.84,.061),Vector3(x,2.014,z+side*.024))
			g.box("rim",Vector3(.047,.819,.078),Vector3(x,2.014,z+.049*side))
			d.box("dusk",Vector3(width-.123,.104,.018),Vector3(x,2.31,z+.065*side))
		for x:float in [-2.66,2.65]:
			d.cyl_between("frame",Vector3(x,.612,z*.817),Vector3(x+.12,0.,z*.824),.037,6)
			d.box("rubber",Vector3(.227,.06,.196),Vector3(x+.12,.026,z*.824))
			g.box("stripe_red",Vector3(.131,.078,.085),Vector3(x,2.789,z))
		g.box("glaze",Vector3(.054,.738,1.867),Vector3(3.582*side,1.914,0))
	g.box("frame",Vector3(.941,2.126,.098),Vector3(2.23,1.702,1.241))
	g.box("aluminium",Vector3(.851,2.039,.099),Vector3(2.23,1.702,1.264))
	g.box("glaze",Vector3(.622,.821,.104),Vector3(2.23,2.03,1.288))
	d.box("rubber",Vector3(.103,.17,.076),Vector3(1.968,1.433,1.329))
	for k in 2:g.box("rim",Vector3(.987,.073,.387),Vector3(2.233,.42-.195*k,1.433+.382*k))
	g.box("rim",Vector3(1.27,.244,1.164),Vector3(-.531,3.097,0))
	for k in 10:d.box("frame",Vector3(.057,.071,1.181),Vector3(-.998+k*.105,3.107,0))
	for side in [-1.,1.]:d.cyl_between("rim",Vector3(2.81,.566,.887*side),Vector3(4.531,.481,0),.067,8)
	d.cyl("rubber",.065,.065,.531,Vector3(4.211,0,0),9)
	# Slung awning with fine stainless braces and flexible ties.
	g.cyl_between("frame",Vector3(-2.811,2.838,1.31),Vector3(2.81,2.838,1.31),.067,8)
	for j in 8:
		var x:=-2.803+.701*j
		g.quad("cloth" if j%2 else "hem",Vector3(x,2.805,1.281),Vector3(x+.702,2.805,1.281),Vector3(x+.702,2.375,3.671),Vector3(x,2.375,3.671))
		g.quad("hem",Vector3(x,2.375,3.67),Vector3(x+.702,2.375,3.67),Vector3(x+.702,2.268,3.692),Vector3(x,2.268,3.692))
	for side:float in [-1.,1.]:
		g.cyl("rim",.023,.023,2.391,Vector3(2.756*side,0,3.636),7)
		d.cyl_between("frame",Vector3(2.756*side,2.373,3.658),Vector3(2.756*side,2.786,1.294),.021,7)
	coach=g.to_mesh()
	gear=d.to_mesh()

func _tent_mesh()->void:
	var g:=Geo.new(m)
	var d:=Geo.new(m)
	var peak:=Vector3(0,3.51,0)
	g.cyl("worn",2.707,2.71,.106,Vector3.ZERO,32)
	g.cyl("elm",.046,.06,3.57,U*.103,8)
	for j in 32:
		var a:=Vector3(sin(j*TAU/32.),0,cos(j*TAU/32.))
		var b:=Vector3(sin((j+1)*TAU/32.),0,cos((j+1)*TAU/32.))
		var end:=a*2.41+U*1.4
		var next:=b*2.41+U*1.4
		var waist:=a*1.23+U*2.303
		var waist2:=b*1.23+U*2.303
		var cloth:="hem" if j%8==0 else "cloth"
		g.tri(cloth,peak,waist2,waist)
		g.quad(cloth,waist,waist2,next,end)
		if j>=2 and j<30:
			g.quad("cloth",end,next,b*2.543+U*.087,a*2.543+U*.087)
			g.quad("hem",a*2.521+U*.289,b*2.521+U*.289,b*2.561+U*.089,a*2.561+U*.089)
		if j%4==2:
			var stake:=a*3.507
			d.cyl_between("rope",stake+U*.134,end,.012,5)
			d.cyl("bark",.033,.041,.218,stake,6)
			d.cyl_between("rope",waist,peak,.016,5)
			d.cyl_between("rope",waist,end,.016,5)
	for side:float in [-1.,1.]:
		g.tri("cloth",Vector3(0,2.095,2.47),Vector3(1.04*side,1.42,2.133),Vector3(.953*side,.089,2.329))
		g.cyl_between("pinewood",Vector3(.861*side,.113,2.409),Vector3(0.,2.044,2.47),.035,7)
		d.box("hem",Vector3(.835,.293,1.759),Vector3(1.07*side,.243,-.436))
		d.box("cloth",Vector3(.692,.146,.433),Vector3(1.07*side,.431,-1.031),.21*side)
	corner=g.to_mesh()
	cap=d.to_mesh()

func _sail(a:float,b:float)->Vector3:
	var sag:=(1.-a*a)*.371+(1.-b*b)*.386
	return Vector3(44.+a*(4.-(1.-b*b)*.421),3.365+a*b*.373-sag,-57.+b*(3.136-(1.-a*a)*.434))

func _canopy()->void:
	var g:=Geo.new(m)
	for i in 16:
		for j in 12:
			var a:=i/8.-1.
			var b:=j/6.-1.
			g.quad("cloth",_sail(a,b),_sail(a+.125,b),_sail(a+.125,b+1./6.),_sail(a,b+1./6.))
	for a:float in [-1.,1.]:
		for b:float in [-1.,1.]:
			var pos:=_sail(a,b)
			g.cyl("pinewood",.047,.062,pos.y+.13,Vector3(pos.x,0,pos.z),9)
			g.cyl_between("rope",pos,Vector3(pos.x+a*1.365,.0,pos.z+b*.894),.014,6)
		for j in 18:
			var t:=j/9.-1.
			var pos:=_sail(t,a)-U*.089
			g.cyl_between("frame",pos,_sail(t+1./9.,a)-U*.089,.009,5)
			if j%2:continue
			g.cyl("frame",.023,.027,.104,pos-U*.087,7)
			g.sphere("sunlit",.054,pos-U*.127,1.352,9,5)
	y.mesh(g,shore,"LinenFly",128.)
	_lamp(Vector3(43.,2.11,-56.))
	_model("folding_wooden_stool",Vector3(44,.026,-57),.459,2.121)
	_model("wooden_crate_02",Vector3(42.4,.026,-57),.453)
	_model("wooden_lantern_01",Vector3(42.4,.479,-57),.436)
	_model("wooden_picnic_table",Vector3(46.518,.024,-57.22),.828,.147,62.)
	_box(Vector3(44,.222,-57),Vector3(.462,.443,.462))

func _resort()->void:
	_canopy()
	_coach_mesh()
	_tent_mesh()
	for i in 7:
		_cabin(Vector3(-116.+i*20.,0,-76.+3.*sin(i*1.78)),rng.randf_range(-.238,.227),rng.randf_range(.77,1.061))
	for i in 5:
		_cabin(Vector3(-117.+i*29.,0,-104.+6.*cos(i*1.13)),rng.randf_range(-.189,.207),rng.randf_range(1.213,1.52))
	for i in 6:
		_cabin(Vector3(-139.+5.68*sin(i*.913),0,-46.+i*22.),PI*.5+rng.randf_range(-.26,.249),rng.randf_range(.823,1.211))
	for i in 4:
		_cabin(Vector3(-121.+i*21.,0,89.+sin(i*1.845)*5.),PI-.387,.961)
	for i in 19:
		var pos:=Vector3(24.+(i%5)*13.425,0,-73.-floorf(i/5.)*19.+sin(i*1.66)*2.502)
		var angle:=rng.randf_range(-.183,.223)
		if i>=10:
			pos=Vector3(75.612+sin(i*2.05)*1.97,0,-32.+(i-10)*14.11)
			angle-=PI*.5
		_place(coach,pos,angle,303.)
		_place(gear,pos,angle,66.)
		_box(pos+U*1.48,Vector3(7.13,2.96,2.46),angle)
		if i%3==1:_model("folding_wooden_stool",pos+Vector3(1.592,.023,2.627).rotated(U,angle),.469,angle+.342)
	for i in 17:
		var pos:=Vector3(9.+(i%5)*12.5,0,76.+floorf(i/5.)*14.52+sin(i*2.765)*1.825)
		var angle:=PI+rng.randf_range(-.563,.391)
		if i>=10:
			pos=Vector3(14.+(i-10)*7.71,0,-52.431+sin(i*1.76)*1.379)
			if i>=13:pos=Vector3(56.51 if i==13 else 66.28,0,-42.81+maxi(0,i-14)*10.14)
			angle=-.774
		var s:=rng.randf_range(.942,1.071)
		_place(corner,pos,angle,254.,s)
		_place(cap,pos,angle,63.,s)
		_box(pos+U*.914,Vector3(.126,1.826,.126))

func _sector(p:Vector2)->int:
	return int(p.x>C.x)+2*int(p.y>C.y)

func _stand(kind:String,p:Vector2,height:float)->void:
	if p.x>=87. and p.x<103.:return
	var src:Resource=h.world.west.library
	if not src.has_meta(kind):return
	var sector:=_sector(p)
	var key:=kind+str(sector)
	if not grove.has(key):grove[key]=[src.get_meta(kind)[sector%3],[]]
	var mesh:Mesh=grove[key][0][0]
	var s:=height/mesh.get_aabb().size.y
	var scatter:=s*rng.randf_range(.824,1.117)
	var basis0:=Basis(U,rng.randf()*TAU).scaled_local(Vector3(scatter,s,scatter))
	var pt:=_p(p,_elevation(p)-.087)
	grove[key][1].append(Transform3D(basis0,pt))
	if kind!="shrub" and absf(p.x)<126. and absf(p.y)<104.:_box(pt+U*1.194,Vector3(.265,2.386,.265))

func _many(mesh:Mesh,poses:Array,id:String,near:float,far:float,cast:bool,mat=null)->void:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.use_custom_data=mat!=null
	mm.instance_count=poses.size()
	for i in poses.size():
		mm.set_instance_transform(i,poses[i])
		if mat:
			var hue:=rng.randf_range(.178,.419) if id.begins_with("Lawn") else rng.randf_range(.86,1.)
			mm.set_instance_custom_data(i,Color(rng.randf_range(.711,1.051),rng.randf(),hue,1.))
	var node:=MultiMeshInstance3D.new()
	node.name=id
	node.multimesh=mm
	if mat:node.material_override=mat
	node.visibility_range_begin=near
	node.visibility_range_end=far
	node.visibility_range_begin_margin=.8 if near>0. else 0.
	node.visibility_range_end_margin=.8
	node.lod_bias=.571
	node.extra_cull_margin=.331
	if not cast:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shore.add_child(node)

func _meadow()->void:
	for sn:float in [-1.,1.]:
		for i in 75:
			var v:=Vector2(-160.+4.24*i+rng.randfn(0,.933),sn*rng.randf_range(120.,136.))
			if v.y>0. and v.x> -24. and v.x<96.:continue
			_stand("pine" if i%4 else "poplar",v,rng.randf_range(8.017,22.74))
		for i in 58:
			var v:=Vector2(sn*rng.randf_range(151.,166.),-132.+4.48*i+rng.randfn(0,.933))
			_stand("pine" if i%4 else "round",v,rng.randf_range(9.03,19.91))
	for i in 54:
		var a:=i*TAU/54.+rng.randfn(.0,.032)
		var p:=_edge(a,1.109)
		if (p.y>49. and p.x> -34. and p.x< -8.) or (p.y< -18. and p.x>8.):continue
		if i%5==2:continue
		_stand("willow" if i%4==1 else ("poplar" if i%2 else "round"),p,rng.randf_range(6.1,12.73))
		for j in rng.randi_range(1,4):
			_stand("shrub",p+Vector2(rng.randfn(.0,.866),rng.randfn(.0,.866)),rng.randf_range(.82,2.15))
	for i in 14:
		var p:=Vector2(82.+sin(i*.665)*2.39,-95.+i*13.49)
		_stand("pine" if i%2 else "poplar",p,rng.randf_range(8.497,15.32))
	for x in [-104.,-86.,-65.,-47.,-27.,-6.,12.,30.,45.,61.,71.]:
		_stand("pine",Vector2(x,-83.+rng.randfn(0.,2.1)),rng.randf_range(8.,16.23))
	for pt:Vector2 in [Vector2(-32.,73.),Vector2(-7.,74.),Vector2(-13.,94.),Vector2(-27.,86.),Vector2(36.,-57.),Vector2(50.,-54.),Vector2(61.,-55.),Vector2(35.,-39.)]:
		_stand("round",pt,rng.randf_range(6.642,9.582))
	for key in grove:
		var entry:Array=grove[key]
		var near:=97. if key.begins_with("shrub") else 117.
		var far:=205. if key.begins_with("shrub") else 686.
		_many(entry[0][0],entry[1],"Lakeside"+key,.0,near,true)
		_many(entry[0][1],entry[1],"Distant"+key,near,far,false)
	grove.clear()

func _seed(k:int,p:Vector2,width:float,stretch:=1.)->void:
	if not flowers[k]:return
	var form:Array=flowers[k]
	var ratio:float=width/form[2]
	var basis0:=Basis(U,rng.randf()*TAU).scaled_local(Vector3(ratio,ratio*stretch,ratio))
	var pos:Vector3=_p(p,_elevation(p)-width*.034)-basis0*form[3]
	var key:=k*4+_sector(p)
	if not beds.has(key):beds[key]=[]
	beds[key].append(Transform3D(basis0,pos))

func _bank()->void:
	var bank=h.get_node_or_null("Islets")
	if not bank or not bank.grove or not bank.forms.size():return
	for k in bank.forms.size():
		if not bank.forms[k]:
			flowers.append(null)
			continue
		var form:Array=bank.forms[k].duplicate()
		if k in [BANK.REED,BANK.STRAW,BANK.SEDGE,BANK.BUSH,BANK.OVERHANG,BANK.FERN,BANK.FLOWER]:
			var material:ShaderMaterial=form[1].duplicate()
			form[1]=material
			plant_mats.append(material)
			bank.grove.motion.bind(material)
		flowers.append(form)
	for i in 584:
		var a:=TAU*i/584.
		var p:=_edge(a,1.023)
		if p.y>43. and p.x> -31.15 and p.x< -11.23:continue
		var spread:=.51+.311*sin(a*19.)-.223*cos(a*7.)+.118*cos(a*42.)
		if i%3==1:
			_seed(BANK.BOULDER,_edge(a,rng.randf_range(1.007,1.047)),rng.randf_range(.343,1.584),rng.randf_range(.64,1.17))
		if spread<.31:continue
		for j in ceili(5.*spread):
			var point:=p+Vector2(rng.randfn(0.,1.033),rng.randfn(0.,1.4))
			_seed(BANK.SEDGE if j%3==2 else (BANK.REED if i%4 else BANK.STRAW),point,rng.randf_range(.513,1.081),rng.randf_range(.668,1.158))
		for j in 3:
			var v:=_edge(a+rng.randfn(0.,.012),rng.randf_range(1.061,1.122))
			_seed(BANK.FLOWER if j==2 else (BANK.OVERHANG if i%3 else BANK.FERN),v,rng.randf_range(.492,1.359))
		if i%5==3:_seed(BANK.BUSH,_edge(a,1.069),rng.randf_range(1.054,2.172))
	for pt:Vector2 in [Vector2(-31.63,71.5),Vector2(-10.5,69.8),Vector2(-28.8,76.9),Vector2(37.8,-53.),Vector2(49.8,-52.9),Vector2(51.,-58.),Vector2(34.,-46.)]:
		for j in 96:
			var p:=pt+Vector2(rng.randfn(0.,.718),rng.randfn(0.,1.435))
			_seed(BANK.FLOWER if j%3==1 else BANK.OVERHANG,p,rng.randf_range(.415,1.065),rng.randf_range(.72,1.278))

	# Leave the hard-worn footpaths and each tent pad clear. Vary seed
	# density and height along the verge, with little uncut islands in it.
	for j in 390:
		var a:=j*TAU/390.
		var p:=_edge(a,rng.randf_range(1.064,1.132))
		if p.y>49. and p.x> -31. and p.x< -10.:continue
		for t in rng.randi_range(4,13):
			var q:=p+Vector2(rng.randfn(.0,.75),rng.randfn(.0,.67))
			_seed(BANK.GRASS,q,rng.randf_range(.608,1.487),rng.randf_range(.57,1.02))
	for j in 286:
		var x:=rng.randf_range(-117.,79.)
		var z:=-61.-2.16*sin(.087*x)-1.14*sin(.151*x)+(1. if j%2==1 else -1.)*rng.randf_range(2.721,4.484)
		var pt:=Vector2(x,z)
		if x>34. and x<52.:continue
		for k in 7:
			var p:=pt+Vector2(rng.randfn(.0,1.081),rng.randfn(.0,.366))
			_seed(BANK.FLOWER if k==1 and j%6==3 else BANK.GRASS,p,rng.randf_range(.751,1.321),rng.randf_range(.652,.91))
	for j in 43:
		var pt:=Vector2(-24.+(-1. if j%2 else 1.)*rng.randf_range(2.37,4.616),rng.randf_range(72.19,76.814))
		for k in 6:
			var p:=pt+Vector2(rng.randfn(.0,.287),rng.randfn(.0,.567))
			_seed(BANK.GRASS,p,rng.randf_range(.615,1.057),rng.randf_range(.613,.943))
	for key:int in beds:
		var k:=floori(key/4.)
		var form:Array=flowers[k]
		_many(form[0],beds[key],("Lawn" if k==BANK.GRASS else "Bog")+str(key),.0,form[4]+78.,k in [BANK.BOULDER,BANK.BUSH],form[1])
	beds.clear()
	flowers.clear()
