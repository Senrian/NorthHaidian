extends RefCounted
## Each mesh keeps its import-time LODs and a shared normal-mapped material.
const WALK_SHADER := preload("res://shaders/pedestrian.gdshader")
const FILES := ["asian-man","realistic-young-woman","realistic-young-man","asian-woman","chinese-woman-in-casual-clothes"]
const PAL := {
	"cloth_navy":Color("29344b"), "cloth_red":Color("8b4140"), "cloth_white":Color("d8d7cd"),
	"cloth_khaki":Color("a6957f"), "cloth_pink":Color("cb9792"), "cloth_green":Color("446454"),
	"cloth_black":Color("28282c"), "cloth_denim":Color("506681"), "cloth_yellow":Color("c39659")
}
const STRIDE := 1.29
var catalog: Array[Mesh] = []
var wardrobe: Array[ShaderMaterial] = []
var rand := RandomNumberGenerator.new()

func _init() -> void:
	rand.seed = 6179528
	for index in FILES.size():
		var scene: PackedScene = load("res://assets/people/%s.glb" % FILES[index])
		var model := scene.instantiate()
		var instance := model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		var source := instance.mesh.surface_get_material(0) as StandardMaterial3D
		var cloth := ShaderMaterial.new()
		cloth.shader = WALK_SHADER
		cloth.set_shader_parameter("outfit",index)
		cloth.set_shader_parameter("fabric",source.albedo_texture)
		cloth.set_shader_parameter("detail",source.normal_texture)
		catalog.append(instance.mesh)
		wardrobe.append(cloth)
		model.free()

func add(w, a:Vector2, b:Vector2, top:String, bottom:String, speed:float, opt:Dictionary, yaw:float=0.0, timing:Vector2=Vector2(-1,-1)) -> void:
	# Detour around the fountain, benches and stone edging in Software Park.
	if a.x>=-502.0 and a.x<=-476.0 and a.y<=-525.0 and a.y>=-578.0:
		if speed<0.15 and a.distance_to(Vector2(-489,-552))<7.0:
			a.y=-543.15 if a.y>-551.0 else -561.84
		elif speed>0.15 and a.x in [-489.0,-486.0,-490.0,-490.5,-478.0]:
			var side_x:float={-489.0:-497.78,-486.0:-480.47,-490.0:-500.98,-490.5:-501.89,-478.0:-476.75}[a.x]
			a.x=side_x
			b.x=side_x
		elif a.y==-560.0 or a.y==-546.0:
			a.y=-563.15 if a.y==-560.0 else -539.04
			b.y=a.y
	elif a.x==-490.5 and b.y==-560.0:
		a.x=-501.89
		b.x=-501.89
	elif a==Vector2(-185.2,9.6):
		a=Vector2(-177.82,10.4)
	elif a==Vector2(-190.4,14.0):
		a=Vector2(-178.08,13.0)
	elif a.y==-958.0 and b.y==-886.0:
		a.y=-956.0
		b.y=-890.7
	var mobile := speed > 0.15 and a.distance_to(b)>0.9
	var female := bool(opt.get("long_hair",false)) or bool(opt.get("skirt",false))
	var index := 1 if female else (2 if rand.randf()<0.20 else 0)
	if not mobile and female:
		var choice:=rand.randf()
		index = 3 if bool(opt.get("skirt",false)) or choice<0.27 else (4 if choice<0.77 else 1)
	if not mobile and speed>0.0:
		yaw = rand.randf_range(-PI,PI)
	var length := maxf(a.distance_to(b),0.01)
	var heading := (b-a)/length if mobile else Vector2.ZERO
	var t := (timing.x if timing.x>=0.0 else rand.randf_range(0.025,0.975)) if mobile else 0.0
	var origin := a.lerp(b,t)
	var direction := -1.0 if rand.randf()<0.49 else 1.0
	var height := rand.randf_range(1.576,1.717) if female else rand.randf_range(1.685,1.858)
	var size := height/catalog[index].get_aabb().size.y
	var dn := MeshInstance3D.new()
	dn.name = "Commuter" if mobile else "Visitor"
	dn.mesh = catalog[index]
	dn.material_override = wardrobe[index]
	dn.visibility_range_end = 82.0
	dn.visibility_range_end_margin = 3.0
	dn.extra_cull_margin = 0.42
	dn.position = Vector3(origin.x,0.064,origin.y)
	dn.scale = Vector3(rand.randf_range(0.937,1.076),1.0,rand.randf_range(0.963,1.06))*size
	dn.rotation.y = atan2(heading.x*direction,heading.y*direction) if mobile else yaw
	var coat: Color = PAL.get(top,Color("727877"))
	var pants: Color = PAL.get(bottom,Color("4f5461"))
	if index == 0 and coat.v>0.73: coat = coat.darkened(0.38)
	if index == 1 and coat.v<0.36: coat = coat.lightened(0.19)
	if pants.v>0.66: pants = pants.darkened(0.26)
	coat = coat.srgb_to_linear()*rand.randf_range(0.72,1.15)
	pants = pants.srgb_to_linear()*rand.randf_range(0.71,1.09)
	dn.set_instance_shader_parameter("coat",Vector3(coat.r,coat.g,coat.b))
	dn.set_instance_shader_parameter("pants",Vector3(pants.r,pants.g,pants.b))
	dn.set_instance_shader_parameter("offset",rand.randf_range(-10.0,10.0))
	w.props_root.add_child(dn)
	var track := {"node":dn, "base":origin, "mobile":mobile}
	if mobile:
		track.merge({"a":a,"heading":heading,"length":length,"dist":length*t,
			"speed":speed,"dir":direction,"stride":STRIDE*size,"phase":timing.y if timing.y>=0.0 else rand.randf(),
			"drift":0.0})
		pose(dn,track.phase)
	w.walkers.append(track)

# The stance foot travels backwards at pavement speed for 56% of the cycle.
# In swing, the heel rises before the toe. Solve a two-segment leg in the YZ plane.
static func leg_pose(t:float, drop:float) -> Vector4:
	var swing := clampf((t-0.56)/0.44,0.0,1.0)
	var rise := smoothstep(0.478,0.598,t)
	var down := 1.0-smoothstep(0.56,0.975,t)
	var ankle := -0.113*(1.0-smoothstep(0.0,0.097,t)) + 0.43*rise*down - 0.113*smoothstep(0.83,1.0,t)
	var forward := STRIDE*(0.28-t+smoothstep(0.0,1.0,swing))
	var lift := 0.171*maxf(ankle,0.0) + 0.064*maxf(-ankle,0.0) + 0.061*sin(swing*PI)
	var dy := 0.85 + drop - lift
	var bend := acos(clampf(Vector2(dy,forward).length()/0.85,-1.0,1.0))
	var hip := -atan2(forward,dy)-bend
	return Vector4(hip,bend*2.0,ankle-hip-2.0*bend,0.202*cos(TAU*(t-0.045)))

static func pose(dn:MeshInstance3D,t:float)->void:
	var drop := -0.041-0.033*cos(2.0*TAU*(t-0.028))
	dn.set_instance_shader_parameter("left_pose",leg_pose(t,drop))
	dn.set_instance_shader_parameter("right_pose",leg_pose(fmod(t+0.5,1.0),drop))
	dn.set_instance_shader_parameter("body",Vector4(drop,-0.029*sin(TAU*t),0.067*cos(TAU*(t-0.04)),1.0))

static func update(tracks:Array,delta:float,viewer:Vector3)->void:
	var eye := Vector2(viewer.x,viewer.z)
	var near: Array[Dictionary] = []
	var stagger:=Engine.get_process_frames()%8
	for track:Dictionary in tracks:
		stagger=(stagger+1)%8
		if track.get("city_off",false):continue
		var dn: MeshInstance3D = track.node
		if track.get("cycling",false):
			_ride(track,delta,eye)
			continue
		if track.get("speaking",false):
			# Dialogue owns the actor's yaw. Stand on both feet, retaining
			# the old gait phase and route distance for when they part.
			if track.mobile and not track.get("waiting",false):
				dn.set_instance_shader_parameter("body",Vector4.ZERO)
				if track.has("accessory"):_fit_extra(track,false)
				track.waiting=true
			if eye.distance_squared_to(track.base)<7744.0:
				near.append(track)
			continue
		# Hidden routes beyond visibility need only coarse progression. Keep
		# elapsed time, then immediately resample after a fast travel or turn.
		var travel:=delta
		if track.mobile and not dn.visible:
			travel+=float(track.get("city_lag",.0))
			if stagger!=0 and travel<.686 and eye.distance_squared_to(track.base)>9216.:
				track.city_lag=travel
				continue
			track.city_lag=.0
		if track.has("city_trip"):
			track.city_trip.advance(track,travel)
		elif track.mobile:
			if track.get("waiting",false):track.waiting=false
			var step:float = track.speed*travel*track.get("city_pace",1.)
			var distance:float = track.dist + track.dir*step
			if distance<0.0 or distance>track.length:
				distance = clampf(-distance if distance<0.0 else 2.0*track.length-distance,0.0,track.length)
				track.dir = -track.dir
				track.drift = -track.drift
			track.dist=distance
			# Shorten the last step into a turn, then lengthen the first step out.
			var end:float=minf(distance,track.length-distance)
			var u:=clampf(end/0.56,0.0,1.0)
			var correction:=end*(1.0-u)*(1.0-u)
			distance += -correction if distance<track.length*0.5 else correction
			if track.has("path"):
				var route:Curve2D=track.path
				track.base=route.sample_baked(distance)
				track.heading=(route.sample_baked(minf(distance+.94,track.length))-route.sample_baked(maxf(distance-.94,0.))).normalized()
			else:
				track.base = track.a + track.heading*distance
			track.phase=fmod(track.phase+step/track.stride,1.0)
		if eye.distance_squared_to(track.base)<7744.0:
			near.append(track)
		elif track.mobile and dn.visible:
			dn.visible=false
			track.erase("city_pace")
			track.erase("city_halt")
	# For a busy pavement only inspect the neighbouring three-metre cells.
	# A small crowd costs less to scan directly.
	var cells:Dictionary={}
	if near.size()>23:
		for entry:Dictionary in near:
			var location:Vector2=entry.base
			var cell:=Vector2i((location/3.).floor())
			if not cells.has(cell):cells[cell]=[]
			cells[cell].append(entry)
	for track in near:
		if not track.mobile or track.get("speaking",false):continue
		var dn:MeshInstance3D = track.node
		var p:Vector2 = track.base
		var dir:Vector2 = track.heading*track.dir
		var normal := Vector2(-dir.y,dir.x)
		var drift:=0.0
		var pace:=1.
		var floor_y:float=track.get("ground_y",dn.position.y)
		# Pass on opposite sides of the centre line. Ease back after passing.
		var candidates:Array=near
		if not cells.is_empty():
			var key:=Vector2i((p/3.).floor())
			candidates=[]
			for dx in range(-1,2):
				for dz in range(-1,2):
					var cell:=key+Vector2i(dx,dz)
					if cells.has(cell):candidates.append_array(cells[cell])
		for other:Dictionary in candidates:
			var gap:Vector2 = other.base-p
			var d2 := gap.length_squared()
			if d2>7.84 or other.node==dn: continue
			if absf(floor_y-float(other.get("ground_y",other.node.position.y)))>1.65:continue
			var along := dir.dot(gap)
			var aside := normal.dot(gap)
			# Let the person entering a crossing first go ahead. On the same
			# lane a faster walker eases to their companion's pace. Head-on
			# passers use opposite sides instead of both stopping.
			if other.mobile and along>0. and along<2.14:
				var toward:Vector2=other.heading*other.dir
				var alignment:=dir.dot(toward)
				if alignment>.81 and absf(aside)<.553:
					var safe:=smoothstep(.647,1.36,along)
					pace=minf(pace,maxf(.02,safe))
				elif absf(alignment)<.714:
					var arrival:float=-gap.dot(toward)
					if arrival>-.31 and arrival<1.99:
						var order:float=along/track.speed-arrival/other.speed
						var later:bool=order>.096 or (absf(order)<=.096 and dn.get_instance_id()>other.node.get_instance_id())
						if later and order<.716:pace=minf(pace,smoothstep(.58,1.87,along))
			if along < -0.62 or absf(aside)>0.82: continue
			var weight:=smoothstep(-0.62,-0.08,along)*(1.0-smoothstep(0.4,2.8,along))
			var room:=0.88 if not other.mobile else 0.511
			var offset:float = maxf(0.0,room-absf(aside)*0.5)*weight
			if absf(aside)<0.025 and other.mobile and dir.dot(other.heading*other.dir)>0.98:
				if dn.get_instance_id()>other.node.get_instance_id(): offset=-offset
			elif aside>0.02:
				offset=-offset
			if other.mobile and absf(aside)<.553 and dir.dot(other.heading*other.dir)>.98:
				if minf(other.dist,other.length-other.dist)>.784:offset*=.112
			if absf(offset)>absf(drift): drift=offset
		if track.has("city_look"):
			var to_player:=eye-p
			if to_player.length_squared()<8.41 and absf(dn.position.y-viewer.y)<2.48:
				var ahead:=dir.dot(to_player)
				var across:=normal.dot(to_player)
				var yield0:=smoothstep(-.71,-.09,ahead)*(1.-smoothstep(.39,2.68,ahead))
				var give:=maxf(.0,.862-absf(across))*yield0*(-1. if across>.0 else 1.)
				if absf(give)>absf(drift):drift=give
			var spare:float=track.get("city_space",.772)
			var middle:float=track.get("offset_lane",.0)*track.dir
			drift=clampf(drift,middle-spare,middle+spare)
			var next_pace:=move_toward(float(track.get("city_pace",1.)),pace,delta*(4.3 if pace<.5 else 2.23))
			track.city_pace=next_pace
			track.city_halt=next_pace<.126
		track.drift=move_toward(track.drift,drift,delta*1.591)
		p+=normal*float(track.drift)
		var turn:float=1.0-smoothstep(0.0,0.56,minf(track.dist,track.length-track.dist))
		var yaw:float=atan2(dir.x,dir.y)+turn*track.dir*PI*0.5
		dn.rotation.y=lerp_angle(dn.rotation.y,yaw,1.-exp(-delta*18.)) if dn.visible and track.has("city_trip") and delta>0. else yaw
		dn.position=Vector3(p.x,preload("res://scripts/baiwang.gd").height(p.x,p.y) if track.has("path") else float(track.get("ground_y",.064)),p.y)
		if track.has("west_hike"):
			var land=track.west_hike
			var ground:float=land.height(p.x,p.y)
			var dx:=Vector2(cos(dn.rotation.y),-sin(dn.rotation.y))*.36
			var dz:=Vector2(-dx.y,dx.x)
			var gx:float=land.height(p.x+dx.x,p.y+dx.y)-land.height(p.x-dx.x,p.y-dx.y)
			var gz:float=land.height(p.x+dz.x,p.y+dz.y)-land.height(p.x-dz.x,p.y-dz.y)
			track.slope=Vector2(gx,gz)/.72
			dn.position.y=ground+.004
		if not dn.visible: dn.visible=true
		if track.get("city_stop",false) or track.get("city_halt",false):dn.set_instance_shader_parameter("body",Vector4.ZERO)
		else:pose(dn,track.phase)
		if track.has("accessory"):_fit_extra(track,true)

# Plaza queues align with the five lanes between the handrails at both entrances.
func populate(w) -> void:
	for item in [[-3.77,86.2,2.30,3],[ -4.73,86.8,1.45,0],[-3.96,89.1,2.95,4],
			[4.09,87.58,-1.27,4],[3.05,87.96,1.86,0],[4.76,75.86,2.34,3],
			[-484.45,-533.5,-1.46,4],[-485.7,-533.36,1.76,0],[-493.87,-541.6,2.65,3],
			[-634.87,-807.04,1.71,4],[-633.66,-807.27,-1.18,0],[-621.46,-809.4,2.22,3],
			[-620.42,-810.15,-1.23,0],[-616.33,-796.5,-2.71,4]]:
		var pt:=Vector2(item[0],item[1])
		add(w,pt,pt,"cloth_khaki" if item[3]==4 else "cloth_navy","cloth_denim",0.0,
			{"long_hair":item[3]>2,"skirt":item[3]==3},item[2])
	var tops:=["cloth_navy","cloth_khaki","cloth_white","cloth_green","cloth_denim","cloth_black","cloth_red"]
	for z:float in [-963.0,-884.0]:
		for lane in 5:
			var lane_z:=z+(lane-2)*1.35
			for i in (2 if lane%2==1 else 3):
				var pt:=Vector2(-359.58+rand.randf_range(0.0,0.67)+i*1.66,lane_z+rand.randf_range(-0.11,0.11))
				add(w,pt,pt,tops[rand.randi()%7],"cloth_black",0.0,
					{"long_hair":rand.randf()<0.42},-PI*0.5+rand.randf_range(-0.15,0.15))
			add(w,Vector2(-352.95,lane_z),Vector2(-335.9,lane_z),tops[lane],"cloth_navy",
				rand.randf_range(0.93,1.34),{"long_hair":lane%2==1})
	for i in 10:
		var x:float=-360.04+i*1.51
		add(w,Vector2(x,-947.56),Vector2(x,-895.0),tops[i%7],"cloth_denim",
			rand.randf_range(1.03,1.40),{"long_hair":i%3==0})
	for x:float in [-1.67,1.48,-4.92,4.98,-492.21,-490.72,-487.18,-483.42,-494.57,
			-637.78,-636.37,-634.55,-632.38,-630.56,-628.95,-626.18,-623.25,-619.07,-617.35]:
		var from_z:=69.6
		var to_z:=103.32
		if x< -600.0:
			from_z=-803.63
			to_z=rand.randf_range(-837.0,-824.0)
		elif x< -400.0:
			from_z=-525.23
			to_z=-545.25
		elif absf(x)>4.0:
			to_z=79.55
		add(w,Vector2(x,from_z),Vector2(x,to_z),tops[rand.randi()%7],"cloth_black",
			rand.randf_range(1.0,1.42),{"long_hair":rand.randf()<0.45})

# Runtime dress pass also covers walkers restored from the baked world.
# The original route positions and speed schedule are preserved.
static func street_life(w)->void:
	if w.has_meta("street_clothes") or w.walkers.is_empty():return
	w.set_meta("street_clothes",true)
	var cache:={}
	var colors:=["cloth_navy","cloth_khaki","cloth_green","cloth_black","cloth_red","cloth_white"]
	var rnd:=RandomNumberGenerator.new()
	rnd.seed=47176
	for track:Dictionary in w.walkers:
		var body:MeshInstance3D=track.node
		if not is_instance_valid(body) or not body.material_override is ShaderMaterial:continue
		var clothes:=body.material_override as ShaderMaterial
		if clothes.shader!=WALK_SHADER and clothes.get_shader_parameter("outfit")==null:continue
		var outfit:int=int(clothes.get_shader_parameter("outfit"))
		var choice:=rnd.randf()
		var swatch:String=colors[rnd.randi()%colors.size()]
		var tone:Color=PAL[swatch]
		if choice<.21:
			var cut:=clampf(rnd.randf_range(.57,.9),.55,.9)
			tone=Color.from_hsv(fposmod(tone.h+rnd.randf_range(-.048,.048),1.),tone.s*cut,clampf(tone.v,.31,.78))
			if outfit==0:tone=tone.darkened(.24)
			tone=tone.srgb_to_linear()
			body.set_instance_shader_parameter("coat",Vector3(tone.r,tone.g,tone.b))
		var cap:=choice>.745
		var bag:=choice>.342 and choice<=.541 and outfit<3
		if not bag and not cap:continue
		var key:=("Visor" if cap else "Daypack")+swatch
		if not cache.has(key):cache[key]=_accessory(w.mats.d,swatch,cap)
		var extra:=MeshInstance3D.new()
		extra.name=key
		extra.mesh=cache[key]
		extra.visibility_range_end=31.
		extra.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(extra)
		track.accessory=extra
		track.cap=cap
		track.busy_phase=rnd.randf_range(-PI,PI)
	var scene:=load("res://assets/people/asian-man.glb") as PackedScene
	var model:=scene.instantiate()
	var scan:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
	var path:=_avenue()
	var tire:=_wheel(w.mats.d)
	var cycling:=Shader.new()
	cycling.code=PEDALLING
	for j in 2:
		var body:=MeshInstance3D.new()
		body.name="CampusBicycle"
		body.mesh=scan.mesh
		var material:=ShaderMaterial.new()
		material.shader=cycling
		var source:=scan.mesh.surface_get_material(0) as StandardMaterial3D
		material.set_shader_parameter("fabric",source.albedo_texture)
		material.set_shader_parameter("detail",source.normal_texture)
		material.set_shader_parameter("coat",Vector3(.16,.053,.035) if j else Vector3(.031,.12,.118))
		body.material_override=material
		body.extra_cull_margin=.91
		body.visibility_range_end=78.
		w.props_root.add_child(body)
		var track:=_bicycle(body,w.mats.d,tire,j)
		track.merge({"node":body,"base":Vector2.ZERO,"cycling":true,"mobile":true,
			"path":path,"dist":(104.7 if j else 249.2),"speed":3.87,"phase":.0})
		_ride(track,0.,Vector2(-126.,12.))
		w.walkers.append(track)
	model.free()

static func _accessory(materials:Dictionary,color:String,cap:bool)->ArrayMesh:
	var g:=Geo.new(materials)
	var accent:="cloth_black" if color!="cloth_black" else "cloth_denim"
	if cap:
		var crown:=SphereMesh.new()
		crown.is_hemisphere=true
		crown.radius=.124
		crown.height=.12
		crown.radial_segments=26
		crown.rings=7
		g.append_mesh(color,crown,Transform3D(Basis.from_scale(Vector3(1.,1.,1.192)),Vector3(0.,1.815,.002)))
		g.push(Transform3D(Basis.from_scale(Vector3(1.,1.,1.19)),Vector3(0.,1.804,.002)))
		g.cyl(color,.124,.124,.019,Vector3.ZERO,28)
		g.torus(accent,.124,.0025,Vector3.UP*.005,Basis.IDENTITY,28,4)
		g.pop()
		g.push_tr(Vector3(.0,1.797,.127),0.,.092)
		g.sphere(color,.098,Vector3.ZERO,.065,24,4)
		g.pop()
		g.sphere(accent,.0072,Vector3(.0,1.934,.004),.63,8,4)
		for j in 6:
			var a:=TAU*j/6.
			var last:=Vector3(sin(a)*.124,1.815,cos(a)*.148+.002)
			for n in range(1,8):
				var v:=PI*.5*n/7.
				var pt:=Vector3(sin(a)*.124*cos(v),1.815+.12*sin(v),cos(a)*.148*cos(v)+.002)
				g.cyl_between(accent,last,pt,.0013,4)
				last=pt
	else:
		g.push(Transform3D(Basis.from_scale(Vector3(1.,1.,.72)),Vector3(.0,1.29,-.157)))
		g.sphere(color,.186,Vector3.ZERO,1.263,14,8)
		g.sphere(accent,.147,Vector3(0.,-.08,-.107),.848,14,6)
		g.sphere(color,.144,Vector3(0.,-.079,-.115),.81,14,6)
		g.pop()
		for side in [-1.,1.]:
			var last:=Vector3(.069*side,1.478,-.162)
			for p in [Vector3(.105,1.55,-.071),Vector3(.119,1.559,.015),Vector3(.14,1.505,.082),
					Vector3(.166,1.381,.119),Vector3(.195,1.244,.088),Vector3(.186,1.172,-.029),Vector3(.137,1.16,-.141)]:
				p.x*=side
				g.cyl_between(accent,last,p,.019,7)
				last=p
		g.cyl_between(accent,Vector3(-.047,1.521,-.153),Vector3(.047,1.521,-.153),.008,6)
	return g.to_mesh()

static func _fit_extra(track:Dictionary,moving:bool)->void:
	var rest:float=track.busy_phase
	var t:float=track.phase if moving else 0.
	var drop:float=-.041-.033*cos(2.*TAU*(t-.028)) if moving else 0.
	var side:float=-.029*sin(t*TAU) if moving else 0.
	var twist:float=.067*cos(TAU*(t-.04)) if moving else 0.
	var item:MeshInstance3D=track.accessory
	item.position=Vector3(side,drop,(.017 if track.cap else .007) if moving else .0)
	item.rotation.y=twist*(.16 if track.cap else 1.)+.016*sin(t*TAU+rest)

# The road inside the west gate is 7.2 m wide. Two long straights separated by
# the tactile strip are joined with easy turns, clear of the entrance itself.
static func _avenue()->Curve2D:
	var c:=Curve2D.new()
	var r:=2.61
	var k:=.55228475*r
	c.add_point(Vector2(-158.,12.+r),Vector2(-k,0.))
	c.add_point(Vector2(-32.,12.+r),Vector2.ZERO,Vector2(k,0.))
	c.add_point(Vector2(-32.+r,12.),Vector2(0.,k),Vector2(0.,-k))
	c.add_point(Vector2(-32.,12.-r),Vector2(k,0.))
	c.add_point(Vector2(-158.,12.-r),Vector2.ZERO,Vector2(-k,0.))
	c.add_point(Vector2(-158.-r,12.),Vector2(0.,-k),Vector2(0.,k))
	c.add_point(Vector2(-158.,12.+r),Vector2(-k,0.))
	c.bake_interval=.12
	return c

static func _wheel(materials:Dictionary)->ArrayMesh:
	var g:=Geo.new(materials)
	var wheel:=Basis(Vector3.BACK,PI*.5)
	g.torus("tire",.31,.027,Vector3.ZERO,wheel,36,8)
	g.torus("chrome",.283,.011,Vector3.ZERO,wheel,36,6)
	g.cyl_between("chrome",Vector3(-.061,0.,0.),Vector3(.061,0.,0.),.024,12)
	for i in 24:
		var a:=TAU*i/24.
		var x:=.031 if i%2==0 else -.031
		g.cyl_between("chrome",Vector3(x,0.,.018*signf(x)),Vector3(.0,.284*cos(a),.284*sin(a)),.00165,4)
	g.box("bike_yellow",Vector3(.016,.044,.014),Vector3(0.,.228,0.))
	return g.to_mesh()

static func _bicycle(body:MeshInstance3D,materials:Dictionary,tire:ArrayMesh,index:int)->Dictionary:
	var g:=Geo.new(materials)
	var color:="bike_yellow" if index else "bike_blue"
	var rear:=Vector3(0.,.337,-.536)
	var front:=Vector3(0.,.337,.555)
	var hub:=Vector3(0.,.318,0.)
	var seat:=Vector3(0.,.788,-.137)
	var bar:=Vector3(0.,.871,.391)
	g.cyl_between(color,hub,seat,.021)
	g.cyl_between(color,hub,Vector3(0.,.698,.426),.028)
	g.cyl_between(color,Vector3(0.,.62 if index else .753,-.10),bar,.018)
	g.cyl_between("chrome",seat,Vector3(0.,.899,-.17),.015)
	g.push(Transform3D(Basis.from_scale(Vector3(.72,1.,1.32)),Vector3(0.,.898,-.171)))
	g.sphere("tire",.102,Vector3.ZERO,.302,14,6)
	g.pop()
	g.cyl_between(color,Vector3(0.,.658,.438),bar,.025)
	g.cyl_between("chrome",bar,Vector3(0.,1.087,.355),.014)
	g.cyl_between("black_iron",Vector3(0.,1.082,.355),Vector3(0.,1.14,.414),.015)
	g.cyl_between("chrome",Vector3(-.267,1.14,.414),Vector3(.267,1.14,.414),.013)
	var wheels:=[]
	var pedals:=[]
	for side:float in [-1.,1.]:
		var dx:=Vector3.RIGHT*side*.054
		g.cyl_between(color,rear+dx,seat,.011)
		g.cyl_between(color,rear+dx,hub+dx*.59,.012)
		g.cyl_between(color,front+dx,Vector3(side*.035,.685,.431),.015)
		g.cyl_between("tire",Vector3(side*.174,1.14,.414),Vector3(side*.29,1.14,.414),.020)
		g.cyl_between("chrome",Vector3(.053,.337+side*.04,-.536),Vector3(.053,.318+side*.086,0.),.0045)
		var wheel:=MeshInstance3D.new()
		wheel.mesh=tire
		wheel.position=rear if side<0. else front
		wheel.visibility_range_end=71.
		body.add_child(wheel)
		wheels.append(wheel)
	g.torus("black_iron",.086,.009,hub+Vector3.RIGHT*.053,Basis(Vector3.BACK,PI*.5),24,5)
	if index:
		for k in 15:
			var angle:=k*TAU/15.
			var ax:=Vector3(cos(angle)*.151,.0,sin(angle)*.104)
			g.cyl_between("black_iron",Vector3(0.,.817,.548)+ax*.746,Vector3(0.,1.039,.548)+ax,.004)
		for height in [.814,.934,1.037]:
			g.push(Transform3D(Basis.from_scale(Vector3(1.,1.,.696)),Vector3(.0,height,.548)))
			g.torus("black_iron",.151*lerpf(.746,1.,(height-.814)/.223),.006,Vector3.ZERO,Basis.IDENTITY,18,5)
			g.pop()
	var frame:=g.commit(body,"StepThrough")
	frame.visibility_range_end=75.
	var c:=Geo.new(materials)
	for side:float in [-1.,1.]:
		c.cyl_between("black_iron",Vector3(side*.052,0.,0.),Vector3(side*.061,0.,side*.157),.012)
		var pedal:=MeshInstance3D.new()
		var plate:=BoxMesh.new()
		plate.size=Vector3(.101,.017,.077)
		pedal.mesh=plate
		pedal.material_override=materials.black_iron
		pedal.visibility_range_end=38.
		body.add_child(pedal)
		pedals.append(pedal)
	var crank:=c.commit(body,"PedalCrank")
	crank.visibility_range_end=54.
	crank.position=hub
	return {"wheels":wheels,"crank":crank,"pedals":pedals}

static func _ride(track:Dictionary,dt:float,viewer:Vector2)->void:
	var c:Curve2D=track.path
	var actor:MeshInstance3D=track.node
	var length:=c.get_baked_length()
	var d:float=track.dist
	var distance_to_bend:=minf(absf(d-126.),minf(absf(d-260.2),minf(d,length-d)))
	var ease:=smoothstep(0.,8.,distance_to_bend)
	if (d>=126. and d<=134.2) or d>=260.2:ease=0.
	if d>134.2 and d<142.2:ease=smoothstep(0.,8.,d-134.2)
	var step:float=dt*lerpf(2.18,track.speed,ease)
	d=fposmod(d+step,length)
	track.dist=d
	track.phase=fposmod(track.phase+step/3.98,1.)
	var p:=c.sample_baked(d)
	track.base=p
	if viewer.distance_squared_to(p)>6724.:
		actor.visible=false
		return
	var tip:=c.sample_baked(fposmod(d+.39,length))-c.sample_baked(fposmod(d-.39,length))
	actor.rotation=Vector3(.0,atan2(tip.x,tip.y),-(1.-ease)*.137)
	actor.position=Vector3(p.x,.068,p.y)
	actor.visible=true
	var theta:float=track.phase*TAU
	actor.set_instance_shader_parameter("stroke",-theta)
	for wheel:MeshInstance3D in track.wheels:
		wheel.rotation.x=fposmod(wheel.rotation.x+step/.337,TAU)
	track.crank.rotation.x=theta
	for i in 2:
		var s:float=-1. if i==0 else 1.
		track.pedals[i].position=Vector3(s*.107,.318-s*.157*sin(theta),s*.157*cos(theta))

const PEDALLING:="""
shader_type spatial;
render_mode cull_back, diffuse_burley;
uniform sampler2D fabric: source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D detail: hint_normal,filter_linear_mipmap;
uniform vec3 coat;
instance uniform float stroke;
varying float height;
varying float arms;
mat2 bend(float angle){
	float c=cos(angle);
	float s=sin(angle);
	return mat2(vec2(c,s),vec2(-s,c));
}
void vertex(){
	vec3 p=VERTEX;
	height=p.y;
	float side=sign(p.x);
	arms=mix(step(.425,COLOR.r),smoothstep(.1,.72,COLOR.r),smoothstep(1.32,1.488,p.y));
	float leg=(1.-smoothstep(.783,.973,height))*(1.-arms);
	float phi=stroke+(side<0.?3.14159265:0.);
	float dy=(.977-(.318+.157*sin(phi)+.085))/.918;
	float dz=(.157*cos(phi)-.103+.155)/.918;
	float fold=acos(clamp(length(vec2(dy,dz))/.85,.1,1.));
	float hip=-atan(dz,dy)-fold;
	float ankle=(-2.*fold-hip)*(1.-smoothstep(.06,.168,height));
	float knee=fold*2.*(1.-smoothstep(.432,.56,height));
	vec2 a=vec2(.09,0.);
	vec2 k=vec2(.515,0.);
	vec2 h=vec2(.94,0.);
	vec2 foot=a+bend(ankle)*(p.yz-a);
	vec2 shin=k+bend(knee)*(foot-k);
	vec2 thigh=h+bend(hip)*(shin-h);
	float elbow=-.69*(1.-smoothstep(1.12,1.27,height));
	vec2 e=vec2(1.19,-.024);
	vec2 s=vec2(1.493,-.018);
	vec2 hand=e+bend(elbow)*(p.yz-e);
	hand=s+bend(-.785)*(hand-s);
	vec2 torso=h+bend(.282)*(mix(p.yz,hand,arms)-h);
	vec2 neck=vec2(1.557,.166);
	float nod=-.21*smoothstep(1.55,1.66,height);
	torso=neck+bend(nod)*(torso-neck);
	p.x=p.x*.918+side*(leg*(-.02)*(1.-smoothstep(.09,.88,height))+arms*.012);
	p.yz=(mix(torso,thigh,leg)-h)*.918+vec2(.977,-.155);
	float curl=arms*(1.-smoothstep(.863,.944,height));
	vec3 grip=vec3(side*.234,1.152,.414);
	p=mix(p,grip+(p-grip)*vec3(.91,.52,.525),curl);
	VERTEX=p;
	mat2 pitch=bend(mix(.282+nod+arms*(elbow-.785),ankle+knee+hip,leg));
	NORMAL.yz=pitch*NORMAL.yz;
	TANGENT.yz=pitch*TANGENT.yz;
	BINORMAL.yz=pitch*BINORMAL.yz;
}
void fragment(){
	if(height<1.32 && arms>.002 && arms<.998)discard;
	vec3 c=texture(fabric,UV).rgb;
	float luma=dot(c,vec3(.212,.716,.072));
	float jacket=smoothstep(.89,.972,height)*(1.-smoothstep(1.573,1.622,height))*(1.-smoothstep(.03,.088,luma));
	c=mix(c,coat*(.23+44.*luma),jacket);
	ALBEDO=c;
	NORMAL_MAP=texture(detail,UV).rgb;
	NORMAL_MAP_DEPTH=.65;
	ROUGHNESS=.73;
	SPECULAR=.26;
}
"""
