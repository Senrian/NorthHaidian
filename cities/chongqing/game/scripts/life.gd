extends Node3D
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
	dn.visibility_range_end = 78.0
	dn.layers=2
	dn.lod_bias=.64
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
		if absf(viewer.y-track.ground_y)>72.0:continue
		var dn: MeshInstance3D = track.node
		# Hidden routes beyond visibility need only coarse progression. Keep
		# elapsed time, then immediately resample after a fast travel or turn.
		var travel:=delta
		if track.mobile and not dn.visible:
			travel+=float(track.get("city_lag",.0))
			if stagger!=0 and travel<.686 and eye.distance_squared_to(track.base)>9216.:
				track.city_lag=travel
				continue
			track.city_lag=.0
		if track.mobile:
			if track.get("waiting",false):track.waiting=false
			var step:float = track.speed*travel*track.get("city_pace",1.)
			var distance:float = track.dist + track.dir*step
			if distance<0.0 or distance>track.length:
				distance = clampf(-distance if distance<0.0 else 2.0*track.length-distance,0.0,track.length)
				track.dir = -track.dir
				track.drift = -track.drift
			track.dist=distance
			if track.has("incline"):track.ground_y=lerpf(track.incline.x,track.incline.y,distance/track.length)
			# Shorten the last step into a turn, then lengthen the first step out.
			var end:float=minf(distance,track.length-distance)
			var u:=clampf(end/0.56,0.0,1.0)
			var correction:=end*(1.0-u)*(1.0-u)
			distance += -correction if distance<track.length*0.5 else correction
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
		dn.rotation.y=lerp_angle(dn.rotation.y,yaw,1.-exp(-delta*18.)) if dn.visible and delta>0. else yaw
		dn.position=Vector3(p.x,float(track.get("ground_y",.064)),p.y)
		if not dn.visible: dn.visible=true
		if track.get("city_stop",false) or track.get("city_halt",false):dn.set_instance_shader_parameter("body",Vector4.ZERO)
		else:pose(dn,track.phase)

var host
var count:=0
var forms:Dictionary={}
var active_cells:=[]
var last_cell:=Vector3.INF
const TOPS:=["navy","red","white","khaki","pink","green","black","denim","yellow","white","navy"]
const BOTTOMS:=["black","navy","denim","khaki","denim"]
func pedestrian(a:Vector3,b:Vector3=Vector3.INF,yaw:float=0.,lane:=.52):
	var mobile:=b!=Vector3.INF
	if not mobile:b=a
	var female:=rand.randf()<.515
	var coat:String="cloth_"+TOPS[rand.randi()%TOPS.size()]
	var trousers:String="cloth_"+BOTTOMS[rand.randi()%BOTTOMS.size()]
	var gender:={"long_hair":female,"skirt":female and rand.randf()<.196}
	var speed:=rand.randf_range(.811,1.524) if mobile else .0
	add(host,Vector2(a.x,a.z),Vector2(b.x,b.z),coat,trousers,speed,gender,yaw)
	var track:Dictionary=host.walkers[-1]
	track.ground_y=a.y+.006
	if absf(a.y-b.y)>.001:
		track.incline=Vector2(a.y+.009,b.y+.009)
		track.ground_y=lerpf(a.y,b.y,track.dist/track.length)+.008
	track.node.position.y=track.ground_y
	track.city_look=true
	track.city_space=lane
	var cx:=(a+b)*.5
	var cell:=Vector3i(floori(cx.x/96.),floori(cx.y/60.),floori(cx.z/96.))
	if not forms.has(cell):forms[cell]=[]
	forms[cell].append(track)
	count+=1

func _promenade(x1:float,x2:float,z1:float,z2:float,h:float,n:int,width:=.53):
	for i in n:
		var a:=Vector3(x1,h,z1)
		var b:=Vector3(x2,h,z2)
		var transverse:=(b-a).normalized().cross(Vector3.UP)
		var side:=transverse*rand.randf_range(-width,width)
		var v1:=a.lerp(b,rand.randf()*.28)+side
		var v2:=a.lerp(b,1.-rand.randf()*.339)+side
		pedestrian(v1,v2,0.,clampf(width*.72,.19,.75))

func _bazaar():
	if "hongya" in host.modules:
		for p in host.modules.hongya.merchants:
			pedestrian(p,Vector3.INF,PI+rand.randf_range(-.36,.36))
			if rand.randf()<.5:pedestrian(p+Vector3(.966,0,-2.989),Vector3.INF,-.34)
		for p in [Vector3(-16.,20.84,9.34),Vector3(-1.2,20.84,9.36),Vector3(-2.2,20.84,9.34),Vector3(63.,7.,-32.88),Vector3(64.2,7.,-33.69)]:
			pedestrian(p,Vector3.INF,rand.randf_range(.1,1.4))
		for span in [[-112.,15.],[63.,110.]]:
			_promenade(span[0],span[1],.73,.73,7.02,6,.614)
	for j in [-129.,-90.,-65.,-7.,38.,98.,128.,152.]:
		var p:=Vector3(j,7.,-34.31)
		pedestrian(p,Vector3.INF,rand.randf_range(-.79,.84))
		if rand.randf()<.58:pedestrian(p+Vector3(1.031,0,.15),Vector3.INF,-.14)
	_promenade(-139.,139.,-27.,-27.,7.,12,1.56)
	_promenade(-232.,-177.,-31.2,-31.2,7.,3)
	_promenade(-127.,43.,-392.,-392.,7.,8,1.36)
	for i in 8:
		var p:=Vector3(rand.randf_range(-25.,67.),7.,rand.randf_range(-383.612,-381.714))
		pedestrian(p,Vector3.INF,rand.randf_range(-.26,.26))
	_promenade(314.,531.,1004.,1004.,7.,11,2.213)
	_promenade(-89.,312.,1010.,1010.,7.,15,1.282)
	for k in [0,1]:
		var p:Vector3=host.district.POSTS[k]
		for i in range(4):
			pedestrian(Vector3(rand.randf_range(5.48,16.),.0,rand.randf_range(-3.299,3.61))+p,Vector3.INF,PI if k==0 else .0)
func _urban():
	if not "skyline" in host.modules:return
	for span in [[-135.,-15.,14],[16.,118.,10],[123.,271.,6],[311.,495.,7]]:
		_promenade(span[0],span[1],285.,285.,53.063,span[2],7.6)
	for span in [[111.,269.,12],[302.,444.,13]]:
		_promenade(.0,.0,span[0],span[1],53.064,span[2],8.44)
	for x in [190.,360.]:
		_promenade(x,x,92.,377.,53.047,8,5.54)
	for i in 16:
		var phi:=i*TAU/16.+rand.randf_range(-.071,.071)
		var p:=Vector3(0.,53.092,285.)+Vector3(sin(phi),0,cos(phi))*rand.randf_range(11.851,19.11)
		if host.modules.skyline.clear(p):pedestrian(p,Vector3.INF,phi+PI+rand.randf_range(-.4,.4))
	_promenade(265.,348.,-510.,-510.,23.052,9,4.1)
	_promenade(701.,762.,222.,222.,16.053,5,3.56)
	_promenade(729.2,750.4,222.96,222.96,262.028,4,.33)
	for x in [728.,730.,733.,743.,746.,750.]:
		pedestrian(Vector3(x,262.018,219.06),Vector3.INF,PI+rand.randf_range(-.9,.9))
	_promenade(914.,1031.,234.,234.,7.046,9,4.)
	for j in [193.,228.,268.,283.,302.]:pedestrian(Vector3(1044.66,7.053,j),Vector3.INF,PI*.5)
func _trains():
	if not "transit" in host.modules:return
	_promenade(-1388.,-1111.,-1.31,-1.31,7.011,12,.877)
	_promenade(-491.,-316.,-1.28,-1.28,7.011,6,.728)
	_promenade(-1229.,-1207.,-28.92,-28.92,7.076,3,.571)
	for i in 9:
		pedestrian(Vector3(-1228.+i*2.192,7.086,rand.randf_range(-31.511,-30.801)),Vector3.INF,rand.randf_range(-1.33,.28))
	for j in 2:
		var x:float=-1280. if j==0 else -400.
		var z:float=18.5 if j==0 else 12.65
		for side:float in [-1.,1.]:
			for dir:float in [-1.,1.]:
				var count_here:=5 if (side>0.)==(j==0) else 2
				for i in count_here:
					var dx:=dir*(11.61+i*3.741+rand.randf_range(-1.,1.))
					var dz:=side*rand.randf_range(5.36,6.328)
					pedestrian(Vector3(x+dx,27.023,z+dz),Vector3.INF,(PI if side>0. else .0)+rand.randf_range(-.82,.82))
				_promenade(x+dir*10.33,x+dir*28.23,z+side*6.693,z+side*6.693,27.016,1,.16)
		for i in 4:
			pedestrian(Vector3(x+rand.randf_range(-3.4,4.1),7.015,rand.randf_range(3.46,7.67)-5.72*j),Vector3.INF,.38)
func _bridges():
	if "arch" in host.modules:
		for side in [1527.25,1562.75]:
			for j in 7:_promenade(side,side,-398.+j*199.,-199.+j*199.,58.,2,.56)
	for row in [[190.,53.,63.36,23.,-460.36],[539.,53.,464.92,42.,1115.2]]:
		var a:=Vector3(row[0],row[1]+.095,row[2])
		var b:=Vector3(row[0],row[3]+.095,row[4])
		for side:float in [-1.,1.]:
			for j in range(5):
				var offset:=Vector3.RIGHT*(12.548+rand.randf_range(-.7,.7))*side
				var v1:=a.lerp(b,j*.18+.051)+offset
				var v2:=a.lerp(b,(j+1)*.18+.034)+offset
				pedestrian(v1,v2)
				pedestrian(v1+Vector3.RIGHT*.675,v2+Vector3.RIGHT*.675)
				if j%2==1:pedestrian((v1+v2)*.5+Vector3.RIGHT*side*.813,Vector3.INF,side*1.56)
	if "cable" in host.modules:
		for p:Vector3 in host.modules.cable.STOPS:
			pedestrian(p+Vector3(-1.056,.028,2.923),Vector3.INF,-1.524)
			pedestrian(p+Vector3(1.069,.023,-2.431),Vector3.INF,1.389)
func build(world):
	host=world
	_bazaar()
	_urban()
	_trains()
	_bridges()
	for level in [[467.9,53.],[485.4,41.5],[502.9,30.],[520.4,18.5],[537.9,7.]]:
		_promenade(-823.,-548.,level[0],level[0],level[1]+.025,9,.325)
	if "huiguan" in host.modules:
		_promenade(396.,502.,536.7,536.7,7.026,5,.24)
		_promenade(477.,477.,516.,533.,7.017,2,.176)
		_promenade(450.,450.,509.,534.,7.017,3,.164)
	if "longmen" in host.modules:
		_promenade(-41.,302.,1063.67,1063.67,7.027,22,.24)
	_process(.0)
	print("[Life] ",count," city residents in ",forms.size()," cells")
func _process(dt:float):
	var pos:Vector3=host.cam.global_position
	if last_cell.distance_squared_to(pos)>14.*14.:
		last_cell=pos
		active_cells=[]
		for key in forms:
			var low:=Vector3(key)*Vector3(96.,60.,96.)
			var box:=AABB(low,Vector3(96.,60.,96.)).grow(142.)
			if box.has_point(pos):active_cells.append_array(forms[key])
	update(active_cells,minf(dt,.12),pos)
