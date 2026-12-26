extends Node3D
## All deck geometry uses a common datum. Collisions follow the same curve as the stringers.
const Sites = preload("res://scripts/lake_sites.gd")
const U := Vector3.UP
var h
var lake
var mats:Dictionary
var lamps:Array[OmniLight3D]=[]
var signals:Array[MeshInstance3D]=[]
var posts:Array[Node3D]=[]
var wheel:=Node3D.new()
var chimes:=Node3D.new()
var gong:=Node3D.new()
var faces:=PackedVector3Array()
var clock:=0.
var struck:=0.
var last_bits:=-1
var last_time:=-1
var last_weather:=-1

func install(host)->void:
	h=host.h
	lake=host
	lake.add_child(self)
	position=Sites.ORIGIN+U*Sites.DECK
	mats=h.mats.d.duplicate()
	mats.merge(h.yard.mats,true)
	for pair in [["wood","a67c53"],["oak","78523b"],["barkwood","553b2c"],["paint","275754"],["lacquer","a33c24"],["linen","f8dfaa"]]:
		var a:StandardMaterial3D=mats.worn.duplicate()
		a.albedo_color=Color(pair[1])
		a.cull_mode=BaseMaterial3D.CULL_DISABLED
		mats[pair[0]]=a
	var glass:=StandardMaterial3D.new()
	glass.albedo_color=Color("fff2c9")
	glass.emission_enabled=true
	glass.emission=Color("ffb657")
	glass.emission_energy_multiplier=3.
	mats["lit"]=glass
	_walk()
	for i in Sites.PIERS.size():_pier(i)
	_floating_gardens()
	_sync()

func _face(a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	faces.append_array(PackedVector3Array([a,b,c,c,d,a]))

func _walk()->void:
	var g:=Geo.new(mats)
	var prev:=Vector3.ZERO
	var span:=0.
	for i in range(1,257):
		var a:=Sites.ring((i-1)/64.)
		var b:=Sites.ring(i/64.)
		var x:=Vector3(a.x,0,a.y)
		var y:=Vector3(b.x,0,b.y)
		var d:=(y-x).normalized()
		var right:=d.cross(U)
		var mid:=(x+y)*.5
		span+=x.distance_to(y)
		var skip:=absf(mid.x)<3.42 and mid.z>60.
		for j in 4:
			var q:Vector2=Vector2(mid.x,mid.z)-Sites.PIERS[j]
			if absf(q.x)<5.5 and absf(q.y)<5.:skip=true
		if not skip:
			var yaw:=atan2(-d.z,d.x)
			var length:=x.distance_to(y)
			var n:=ceili(length/.245)
			if prev==Vector3.ZERO:prev=right
			_face(x-prev*1.23,x+prev*1.23,y+right*1.23,y-right*1.23)
			for j in n:
				var p:=x.lerp(y,(j+.5)/n)
				g.box("wood" if (i+j)%4 else "oak",Vector3(length/n-.006,.108,2.49),p-U*.062,yaw)
			for s:float in [-1.,1.]:
				var post:=x+prev*1.137*s
				var end:=y+right*1.137*s
				g.box("barkwood",Vector3(.145,2.76,.145),post-U*.35,yaw)
				g.box("paint",Vector3(.18,.063,.18),post+U*1.047,yaw)
				g.box("oak",Vector3(length+.08,.234,.155),mid+right*.948*s-U*.216,yaw)
				g.cyl_between("oak",post+U*.971,end+U*.971,.055,7)
				g.cyl_between("linen",post+U*.48,end+U*.48,.018,6)
				_face(post,end,end+U*1.04,post+U*1.04)
				if i%9==0 and s<0.:
					g.cyl("lit",.074,.074,.214,post+U*1.08,8)
					g.cyl("paint",.06,.157,.093,post+U*1.294,8)
		else:
			# Deck overlaps at junctions prevent gaps at the tangent transition.
			if absf(mid.x)>3.42 or mid.z<60.:
				var n:=ceili(x.distance_to(y)/.245)
				for j in n:
					g.box("oak",Vector3(x.distance_to(y)/n-.005,.11,2.49),x.lerp(y,(j+.5)/n)-U*.066,atan2(-d.z,d.x))
				_face(x-right*1.23,x+right*1.23,y+right*1.23,y-right*1.23)
		prev=right
		if i%16==0:
			var section:=g.commit(self,"Causeway")
			section.visibility_range_end=lake.rules.jettyDrawM
			g=Geo.new(mats)
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(faces)
	faces.clear()
	var body:=StaticBody3D.new()
	var collider:=CollisionShape3D.new()
	collider.shape=shape
	body.add_child(collider)
	add_child(body)
	print("[Tarn] boardwalk ",snappedf(span,.1)," m")

func _sign(parent:Node3D,txt:String,p:Vector3,sz:float,turn:=PI)->void:
	var sign_:Label3D=h.world._label(parent,txt,p,sz,Color("ffedbc"),"serif_bold",turn)
	sign_.visibility_range_end=lake.rules.pierLabelM

func _floating_gardens()->void:
	var bank=h.get_node_or_null("Islets")
	if not bank:return
	var pad:=preload("res://scripts/islets.gd").PAD
	if not bank.forms[pad]:return
	# The petal material already follows sunlight, wind, rain and the seasons.
	for i in 4:
		for side:float in [-1.,1.]:
			if i==1 and side>0.:continue
			if i==0 and side>0.:continue
			var spot:=Node3D.new()
			posts[i].add_child(spot)
			spot.position=Vector3(side*5.6,-Sites.DECK,-6.06)
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=bank.forms[pad][0]
			mm.instance_count=4
			for j in 4:
				var turn:=i*4.61+j*2.42+side
				var width:=.72+.11*cos(turn)
				var offset:=Vector3(side*(j*1.32-1.22),0,-.47+.71*sin(turn))
				mm.set_instance_transform(j,Transform3D(Basis(U,turn).scaled(Vector3(width,1.,width)),offset))
			var rafts:=MultiMeshInstance3D.new()
			rafts.multimesh=mm
			rafts.visibility_range_end=bank.forms[pad][4]
			rafts.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			spot.add_child(rafts)

func _pier(i:int)->void:
	var dock:=Node3D.new()
	var q:Vector2=Sites.PIERS[i]
	dock.position=Vector3(q.x,0,q.y)
	dock.rotation.y=Sites.YAW[i]
	dock.name="Pier%d"%i
	add_child(dock)
	posts.append(dock)
	var g:=Geo.new(mats)
	for j in 40:
		var z:=-4.875+j*.25
		for s:float in [-1.,1.]:
			g.box("wood" if (i+j)%5 else "oak",Vector3(5.49,.108,.241),Vector3(2.75*s,-.06,z))
			for x:float in [.14,5.24]:
				g.cyl("char",.013,.013,.008,Vector3(s*x,-.007,z),6)
	g.box("barkwood",Vector3(10.92,.25,9.96),Vector3(0,-.24,0))
	h.yard.body(dock,-U*.155,Vector3(11,.31,10))
	for side:float in [-1.,1.]:
		for x:float in [-5.16,-1.89,1.89,5.16]:
			var p:=Vector3(x,0,side*4.76)
			g.cyl("barkwood",.129,.16,3.,p-U*2.,12)
			for j in 4:g.torus("linen",.135,.018,p+U*(.74+.035*j),Basis.IDENTITY,12,5)
			if absf(x)<2. and side<0.:
				g.cyl("lit",.089,.093,.29,p+U,8)
				g.cyl("paint",.043,.175,.123,p+U*1.29,8)
				g.torus("lacquer",.292,.066,p+Vector3(0,.424,-.162),Basis(Vector3.RIGHT,PI*.5))
				for j in 4:
					var ang:=j*PI*.5
					g.box("flax",Vector3(.154,.112,.153),p+Vector3(cos(ang)*.291,.424+sin(ang)*.291,-.162),0,0,ang)
			h.yard.body(dock,p+U*.51,Vector3(.26,1.02,.26))
		for side2:float in [-1.,1.]:
			var r:=Vector3(side2*3.55,.62,side*4.76)
			g.box("oak",Vector3(3.26,.104,.114),r+U*.28)
			g.cyl_between("linen",r-Vector3(1.66,.218,0),r+Vector3(1.66,.218,0),.021)
			h.yard.body(dock,r-U*.15,Vector3(3.25,.94,.12))
		# Low fender at the embarkation gap. Never let a walking player step into the lake.
		g.box("paint",Vector3(3.74,.107,.137),Vector3(0,.049,4.91*side))
		h.yard.body(dock,Vector3(0,.44,4.94*side),Vector3(3.76,.88,.1))
		for s:float in [-1.,1.]:
			var p:=Vector3(side*5.32,.148,s*3.25)
			g.box("barkwood",Vector3(.12,.246,3.1),p)
			h.yard.body(dock,p+U*.25,Vector3(.116,.84,3.1))
		if i==4:
			g.box("barkwood",Vector3(.12,.246,3.5),Vector3(side*5.32,.148,0))
			h.yard.body(dock,Vector3(side*5.32,.42,0),Vector3(.13,.84,3.59))
	# Painted nameboards face the boat. A separate light indicates the station's state.
	var pole:=Vector3(-3.54,0,-4.72)
	g.box("oak",Vector3(.122,2.79,.122),pole+U*1.395)
	g.box("paint",Vector3(2.33,.58,.152),pole+U*2.32)
	g.box("oak",Vector3(2.58,.09,.35),pole+U*2.64)
	_sign(dock,Sites.NAMES[i],pole+Vector3(0,2.32,-.081),.319)
	_sign(dock,Sites.NAMES[i],pole+Vector3(0,2.32,.081),.319,0.)
	var bulb:=Geo.new(mats)
	bulb.blob("lit",Vector3.ZERO,Vector3(.18,.263,.18))
	var glow:=bulb.commit(dock,"Signal",false)
	glow.position=pole+U*2.977
	signals.append(glow)
	var lamp:=OmniLight3D.new()
	lamp.position=Vector3(0,2.72,-1.22)
	lamp.light_color=Color("ffb464")
	lamp.omni_range=8.
	lamp.light_energy=3.3
	dock.add_child(lamp)
	lamps.append(lamp)
	var action:=Vector3(0,1.,.34)
	match i:
		0:_office(g,dock)
		1:
			_mill(g,dock)
			action=Vector3(3.5,1.,-1.91)
		2:_tea(g,dock)
		3:_canopy(g,dock)
		4:_beacon(g,dock)
	g.commit(dock,"Landing").visibility_range_end=lake.rules.jettyDrawM
	h.action("tarn_task%d"%i,dock.to_global(action),lake.rules.interactionM,Sites.TASKS[i],lake.activate.bind(i))
	h.action("tarn_boat%d"%i,dock.to_global(Vector3(0,.65,-5.07)),lake.rules.interactionM,"登船掌舵　·　"+Sites.NAMES[i],lake.skiff.board.bind(i))

func _office(g:Geo,dock:Node3D)->void:
	for s:float in [-1.,1.]:
		g.box("barkwood",Vector3(.15,2.83,.15),Vector3(s*1.6,1.41,.48))
		g.box("oak",Vector3(3.96,.123,1.),Vector3(0,2.87,s*.43+.48),0,s*.31)
		g.box("paint",Vector3(4.13,.089,.15),Vector3(0,2.73,s*.915+.48))
		h.yard._lantern(g,Vector3(s*1.94,2.14,.46),.72)
	g.box("paint",Vector3(3.26,1.6,.18),Vector3(0,1.63,.48))
	_sign(dock,"芦 雪 船 行",Vector3(0,2.087,.38),.344)
	_sign(dock,"东湾水车   ·   北汀钟   ·   西滩风铃",Vector3(0,1.55,.38),.147)
	_sign(dock,"走木道，或在灯桩前按 E 上船",Vector3(0,1.165,.38),.146)
	_sign(dock,"自 助 借 船",Vector3(0,1.74,.58),.319,0.)
	h.yard.body(dock,Vector3(0,1.31,.48),Vector3(3.4,2.62,.26))
	for j in 3:
		h.yard.model(dock,"wok_props/wicker_basket_01",Vector3(2.56+j*.63,0,2.2+sin(j)),.41,j*.77,-1,36.)
		for k in 4:g.torus("linen",.28,.038,Vector3(-3.21-j*.55,.04+k*.074,2.38+.7*j))

func _mill(g:Geo,dock:Node3D)->void:
	dock.add_child(wheel)
	# The axle and supports sit to the water side of the through path.
	wheel.position=Vector3(6.65,1.4,-3.27)
	g.push_tr(Vector3(0,0,-3.27))
	var rotor:=Geo.new(mats)
	for s:float in [-1.,1.]:
		rotor.torus("oak",2.24,.119,Vector3(0,0,s*.44),Basis(Vector3.RIGHT,PI*.5),48,8)
		rotor.torus("paint",1.97,.059,Vector3(0,0,s*.44),Basis(Vector3.RIGHT,PI*.5),48,8)
		for side:float in [-1.,1.]:
			g.cyl_between("oak",Vector3(6.65,1.4,1.04*s),Vector3(6.65+side*1.13,-1.61,1.04*s),.122)
	for j in 24:
		rotor.push_tr(Vector3.ZERO,0,0,j*TAU/24.)
		if j%2==0:rotor.box("barkwood",Vector3(.135,2.19,.798),Vector3(0,1.092,0))
		rotor.box("wood",Vector3(.09,.48,1.13),Vector3(0,2.269,0),0,0,.32)
		rotor.pop()
	g.cyl_between("barkwood",Vector3(6.65,1.4,-1.38),Vector3(6.65,1.4,1.38),.225,16)
	rotor.commit(wheel,"Buckets")
	for s:float in [-1.,1.]:
		g.cyl_between("brass",Vector3(6.65,1.4,s*.99),Vector3(6.65,1.4,s*1.16),.296,16)
		g.box("barkwood",Vector3(3.13,.2,.24),Vector3(6.65,-.12,s*1.04))
	g.pop()
	h.yard.model(dock,"wooden_bucket_02",Vector3(4.53,0,-3.22),.5,.73)
	h.yard.model(dock,"wooden_barrels_01",Vector3(-3.6,0,3.51),1.04,-.53)
	g.box("paint",Vector3(1.32,.97,.7),Vector3(3.5,.48,-1.91))
	g.cyl_between("brass",Vector3(3.5,.86,-1.91),Vector3(3.5,1.31,-1.91),.057)
	g.torus("lacquer",.343,.04,Vector3(3.5,1.31,-1.91))
	_sign(dock,"开   闸",Vector3(3.5,.63,-2.27),.21)
	h.yard.body(dock,Vector3(3.5,.51,-1.91),Vector3(1.33,1.06,.71))
	for s:float in [-1.,1.]:
		g.box("oak",Vector3(.194,3.42,.19),Vector3(s*2.15,1.71,3.16))
		h.yard.body(dock,Vector3(s*2.15,1.71,3.16),Vector3(.194,3.42,.19))
		h.yard._lantern(g,Vector3(s*1.78,2.36,3.16),.87)
	g.box("barkwood",Vector3(4.82,.218,.217),Vector3(0,3.1,3.16))
	for j in 6:
		var p:=Vector3(-1.34+.528*j,.12,3.16)
		g.cyl("wood",.036,.03,2.84,p,8)
		g.box("paint" if j%2 else "lacquer",Vector3(.202,.824,.053),p+U*.45)
	h.yard.body(dock,Vector3(0,1.5,3.16),Vector3(4.3,3.,.21))

func _tea(g:Geo,dock:Node3D)->void:
	Arch.pavilion(g,0,.65,0,2.47,3.64,1.76,"lacquer","tiled","brass",.92,.724,false,"paint")
	for s:float in [-1.,1.]:
		for z:float in [-1.,1.]:h.yard.body(dock,Vector3(s*2.47,1.8,.65+z*2.47),Vector3(.56,3.6,.56))
		g.cyl("oak",.154,.175,2.32,Vector3(s*.89,0,.38))
	# A teapot, two cups and low stools on the quiet side of the pavilion.
	var table:=Vector3(3.78,0,-1.16)
	h.yard.body(dock,table+U*.38,Vector3(1.04,.76,1.21))
	g.cyl("oak",.19,.28,.69,table)
	g.cyl("wood",.57,.55,.072,table+U*.69,24)
	g.torus("brass",.556,.012,table+U*.74)
	g.blob("persimmon",table+U*.85,Vector3(.136,.095,.112))
	g.cyl("persimmon",.059,.091,.029,table+U*.937,16)
	g.sphere("char",.024,table+U*.974)
	g.cyl_between("persimmon",table+Vector3(-.09,.83,0),table+Vector3(-.23,.95,0),.034,12)
	g.torus("persimmon",.073,.017,table+Vector3(.118,.865,0),Basis(Vector3.RIGHT,PI*.5))
	for s:float in [-1.,1.]:
		var cup:=table+Vector3(-.12,.762,s*.261)
		g.cyl("flax",.059,.037,.077,cup,16)
		g.cyl("umber",.052,.052,.002,cup+U*.077,16)
		h.yard.model(dock,"folding_wooden_stool",table+Vector3(0,0,s*.86),.429,s*.12)
	g.box("paint",Vector3(2.3,.199,.285),Vector3(0,2.26,.38))
	dock.add_child(gong)
	gong.position=Vector3(0,2.24,.38)
	var bell:=Geo.new(mats)
	bell.cyl("brass",.29,.441,.778,Vector3(0,-1.05,0),32)
	for j in 3:bell.torus("brass",.456-.032*j,.032,Vector3(0,-1.+j*.16,0))
	bell.cyl("char",.028,.05,.739,Vector3(0,-1.53,0))
	bell.sphere("oak",.108,Vector3(0,-1.29,0))
	bell.commit(gong,"Bronze")
	h.yard.body(dock,Vector3(0,1.2,.38),Vector3(1.98,2.35,.49))
	_bench(dock,Vector3(0,0,3.73))

func _bench(dock:Node3D,p:Vector3)->void:
	h.yard.model(dock,"painted_wooden_bench",p,.89,PI,-1,85.)
	h.yard.body(dock,p+U*.39,Vector3(1.91,.78,.62))
	var eye:=dock.to_global(p+U*1.26)
	h.action("rest_"+str(dock.name),eye,lake.rules.interactionM,"坐下看湖",func():h.sit(eye,dock.to_global(Vector3(2.8,.94,-5.))))

func _canopy(g:Geo,dock:Node3D)->void:
	for s:float in [-1.,1.]:
		for z:float in [-1.,1.]:
			var p:=Vector3(3.3*s,0,2.91*z)
			g.cyl("barkwood",.083,.115,3.31,p)
			h.yard.body(dock,p+U*1.65,Vector3(.22,3.3,.22))
			h.yard._lantern(g,p+Vector3(-.4*s,2.39,0),.69)
		g.cyl_between("oak",Vector3(-3.41,3.1,s*2.91),Vector3(3.41,3.1,s*2.91),.086)
		for j in 14:
			var x:=-3.65+.52*j
			g.box("linen" if j%3 else "paint",Vector3(.515,.046,3.57),Vector3(x+.258,3.401,s*1.707),0,s*.265)
			g.box("linen" if j%3 else "paint",Vector3(.515,.276,.042),Vector3(x+.258,2.808,s*3.41))
	dock.add_child(chimes)
	chimes.position=Vector3(0,3.72,.34)
	var rods:=Geo.new(mats)
	rods.cyl("oak",.39,.39,.083,Vector3(0,-.87,0))
	rods.cyl("linen",.019,.019,2.33,Vector3(0,-2.33,0))
	rods.box("lacquer",Vector3(.144,.354,.028),Vector3(0,-2.44,0))
	for j in 8:
		var p:=Vector3(sin(j*PI*.25),0,cos(j*PI*.25))*.31
		rods.cyl("linen",.009,.009,.427,p-U*1.29)
		var length:=.41+.08*j
		rods.cyl("brass",.039,.039,length,p-U*(1.29+length),10)
	rods.commit(chimes,"Chimes")
	_bench(dock,Vector3(-1.46,0,2.86))
	_bench(dock,Vector3(1.46,0,2.86))

func _beacon(g:Geo,dock:Node3D)->void:
	# A timber gallery with bronze stanchions protects the lamp chamber.
	for j in 8:
		var a:=j*PI/4.
		var v:=Vector3(cos(a),0,sin(a))*1.37
		var b:=Vector3(cos(a+PI/4.),0,sin(a+PI/4.))*1.37
		g.cyl("brass",.027,.036,.83,v+U*6.33,8)
		for rise:float in [6.71,7.13]:
			g.cyl_between("oak",v+U*rise,b+U*rise,.035)
	g.cyl("brickcap",1.21,1.52,.69,Vector3.ZERO,12)
	g.cyl("paving",1.02,1.13,.28,U*.69,12)
	for j in 8:
		g.push_tr(Vector3.ZERO,j*PI/4.)
		g.cyl_between("lacquer",Vector3(0,.96,.93),Vector3(0,6.,.612),.097,10)
		g.cyl_between("oak",Vector3(0,1.,.94),Vector3(.48,5.72,.46),.046)
		g.pop()
	g.cyl("paint",1.42,.72,.48,U*5.77,8)
	g.cyl("brass",1.451,1.451,.083,U*6.25,8)
	g.cyl("paint",.15,1.73,1.27,U*8.11,8)
	g.cyl("brass",.05,.165,.92,U*9.32,8)
	for j in 8:
		var p:=Vector3(cos(j*PI/4.),6.3,sin(j*PI/4.))*Vector3(1.12,1,1.12)
		g.cyl("oak",.062,.063,1.82,p,8)
	signals[4].position=U*7.18
	signals[4].scale=Vector3(4.3,3.,4.3)
	lamps[4].position=U*7.22
	lamps[4].omni_range=15.
	lamps[4].light_energy=8.
	h.yard.body(dock,U*1.28,Vector3(2.58,2.56,2.58))
	g.box("paint",Vector3(1.32,.56,.18),Vector3(0,1.19,-1.31))
	_sign(dock,"芦 雪 灯 台",Vector3(0,1.19,-1.409),.197)
	_bench(dock,Vector3(0,0,3.49))

func _sync()->void:
	var bits:int=h.market.account.data.lake_lights
	if last_weather!=h.world.weather:
		last_weather=h.world.weather
		for k in ["wood","oak","barkwood","paint","lacquer"]:
			var mat:StandardMaterial3D=mats[k]
			mat.roughness=.43 if last_weather>=2 else .92
			mat.metallic_specular=.51 if last_weather>=2 else .29
	if bits==last_bits and last_time==h.world.time_index:return
	last_bits=bits
	lake.skiff.water.set_shader_parameter("sluice",1. if (bits&1) else 0.)
	last_time=h.world.time_index
	for i in lamps.size():
		var on:=i==0 or bool(bits & (1<<(i-1)))
		signals[i].visible=on
		lamps[i].visible=on and h.world.time_index>0
		if on and i>0:h.label("tarn_task%d"%i,["","看看转动的水车","再敲一声钟","听听风铃","登灯台远眺"][i])

func _process(dt:float)->void:
	if h.player.camera.global_position.distance_squared_to(Sites.ORIGIN)>lake.rules.jettyDrawM*lake.rules.jettyDrawM:return
	clock+=dt
	_sync()
	if signals[1].visible:wheel.rotation.z-=TAU*dt*lake.rules.wheelRpm/60.
	if signals[3].visible:chimes.rotation.z=.094*sin(clock*TAU*lake.rules.windChimeHz)*(.51+.43*sin(clock*1.3))
	struck=move_toward(struck,0.,dt)
	gong.rotation.z=sin(struck*TAU*lake.rules.lampSwingHz)*struck*.053
