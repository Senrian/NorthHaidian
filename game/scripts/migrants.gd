extends Node3D
## Migrating swan geese. The flock shares one weighted skin, two geometry
## resolutions and three independent short calls. X points towards the bill,
## +Z is the bird's right wing. Path altitudes are relative to the water.
const MODEL:="res://assets/migrants.res"
const QUILL=preload("res://shaders/migrants.gdshader")
const MIRROR=preload("res://shaders/migrants_reflection.gdshader")
const UP:=Vector3.UP
const FORWARD:=Vector3.RIGHT
const LATERAL:=Vector3.BACK
const COUNT:=7
const CENTERS:=[Vector3(-978.,.102,-1980.),Vector3(212.,.099,-2073.),
	Vector3(-6088.,93.103,-10180.70),Vector3(-1465.,.107,-1440.),preload("res://scripts/lake_sites.gd").ORIGIN]
const LIMITS:=[Vector2(260.,198.),Vector2(169.,172.),Vector2(246.,149.),Vector2(284.,184.),Vector2(210.,151.)]
# The first crossing clears both Yu lake boat landings. The low legs at
# Shahe and Xiadu keep all seven birds outside the ends of the boardwalks.
const PATHS:=[
	[Vector3(-1334.,51.,-2072.),Vector3(-1199.,33.,-1963.),Vector3(-1113.,22.,-1901.),
	Vector3(-1074.,15.,-1879.),Vector3(-1035.,8.4,-1865.),Vector3(-1008.,5.53,-1861.),
	Vector3(-981.,5.07,-1861.),Vector3(-950.,6.3,-1862.),Vector3(-912.,14.,-1871.),
	Vector3(-870.,23.,-1908.),Vector3(-848.,30.,-1968.),Vector3(-855.,25.,-2031.),
	Vector3(-882.,18.,-2073.),Vector3(-918.,11.,-2094.),Vector3(-955.,6.82,-2099.),
	Vector3(-993.,5.11,-2100.),Vector3(-1036.,9.,-2093.),Vector3(-1092.,21.,-2092.),
	Vector3(-1187.,35.,-2127.),Vector3(-1301.,54.,-2193.)],
	[Vector3(-196.,45.,-2296.),Vector3(-73.,34.,-2228.),Vector3(47.,22.,-2155.),
	Vector3(104.,14.,-2112.),Vector3(142.,8.,-2093.),Vector3(181.,3.93,-2086.),
	Vector3(206.,1.12,-2085.8),Vector3(228.,1.32,-2087.),Vector3(257.,4.86,-2098.),
	Vector3(293.,13.6,-2123.),Vector3(332.,23.,-2173.),Vector3(392.,31.,-2238.),
	Vector3(477.,46.,-2285.)],
	[Vector3(-6485.,55.,-10243.),Vector3(-6308.,39.,-10238.),Vector3(-6190.,23.,-10252.),
	Vector3(-6138.,8.42,-10220.),Vector3(-6110.,2.84,-10198.),Vector3(-6088.,1.21,-10194.),
	Vector3(-6064.,2.26,-10197.),Vector3(-6028.,7.32,-10209.),Vector3(-5910.,26.,-10230.),
	Vector3(-5740.,45.,-10260.)],
	[Vector3(-1360.,39.,-1710.),Vector3(-1310.,24.,-1578.),Vector3(-1280.,12.,-1526.),
	Vector3(-1264.,6.,-1479.),Vector3(-1259.,3.4,-1438.),Vector3(-1266.,4.4,-1395.),
	Vector3(-1301.,14.,-1346.),Vector3(-1388.,32.,-1270.),Vector3(-1452.,48.,-1211.)],
	# Luxue Tan: skim between the southern berths and the beacon, climb above
	# the wheel enclosure and pass the tea pavilion on the northern leg.
	[Vector3(-6162.,48.,-2049.),Vector3(-6085.,22.,-2033.),Vector3(-6043.,14.,-2037.),
	Vector3(-6010.,7.4,-2040.),Vector3(-5972.,4.8,-2044.),Vector3(-5925.,3.65,-2046.),
	Vector3(-5881.,3.9,-2047.),Vector3(-5831.,6.1,-2046.),Vector3(-5800.,11.,-2054.),
	Vector3(-5778.,16.,-2080.),Vector3(-5790.,13.,-2127.),Vector3(-5834.,6.3,-2138.),
	Vector3(-5870.,4.1,-2130.),Vector3(-5910.,3.62,-2117.),Vector3(-5965.,4.3,-2111.),
	Vector3(-6010.,7.1,-2117.),Vector3(-6080.,22.,-2143.),Vector3(-6153.,46.,-2194.)]
]
const SIZES:=[1.,.918,.967,.948,.976,.909,.952]
const LAGS:=[0.,2.68,2.09,5.14,4.61,8.115,7.04]
const OFFSETS:=[0.,1.93,-2.03,3.87,-3.96,5.64,-5.89]
const CALLS:=[1.47,2.83,4.79,7.83,11.28,19.76,21.19]
const SINGERS:=[0,3,1,4,0,2,1]
const NOTES:=[0,2,1,2,0,1,2]
var host
var actors:Array[Goose]=[]
var routes:Array[Curve3D]=[]
var close_mesh:Mesh
var far_mesh:Mesh
var calls:Array=[]
var feathers:=ShaderMaterial.new()
var ghost:=ShaderMaterial.new()
var active:=-1
var waiting:=-1
var direction:=1.
var speed:=15.45
var elapsed:=0.
var initial:=.0
var distance:=.0
var limit:=.0
var group:=COUNT
var next_call:=0
var retiring:=0.
var poll:=0.
var cycle:=0
var requested:=false
var prepared:=false
var cooldown:=PackedFloat32Array()
var encounters:=PackedInt32Array()

class Goose extends Skeleton3D:
	var body:=MeshInstance3D.new()
	var reflection:=MeshInstance3D.new()
	var voice:=AudioStreamPlayer3D.new()
	var large:=false
	var calling:=-3.
	var duration:=.8
	var seed:=0.
	var wing_rate:=3.3
	var weight:=1.
	var bank:=0.

static func install(h)->Node3D:
	var sky:=new()
	sky.name="Migrants"
	sky.host=h
	sky.cooldown.resize(CENTERS.size())
	sky.encounters.resize(CENTERS.size())
	sky.visible=false
	h.world.add_child(sky)
	return sky

func _zone(eye:Vector3)->int:
	for i in CENTERS.size():
		var v:Vector3=eye-CENTERS[i]
		if absf(v.y)>58. or absf(v.x)>LIMITS[i].x*1.1:continue
		var flat:Vector2=Vector2(v.x,v.z)/LIMITS[i]
		if flat.length_squared()<(1.156 if i==active else 1.):return i
	return -1

func _season()->int:
	if host.world.weather>=2 or not host.world.is_visible_in_tree():return 0
	var hour:float=host.main.daylight.hour
	if hour>=5.69 and hour<=8.54:return 1
	if hour>=16.31 and hour<18.79:return 2
	return 0

func _scan(eye:Vector3)->void:
	var period:=_season()
	var water:=_zone(eye) if period else -1
	# Let the player actually see the first crossing after closing the map.
	if water==4 and (host.hud.bigmap_visible or host.hud.guide_visible or host.main.atlas_open):
		if active<0:waiting=-1
		return
	if not period and host.world.weather<2 and host.world.is_visible_in_tree():cycle=0
	if period!=0 and period!=cycle:
		if active>=0:_end()
		cycle=period
		cooldown.fill(0.)
		encounters.fill(0)
	if active!=-1:
		if water!=active and retiring<=0.:
			# A map jump drops the old site at once. Changes in rain or light
			# give the flock just over a second to disappear into the distance.
			if _zone(eye)!=active:_end()
			else:retiring=1.38
		elif period and retiring>0. and water==active:retiring=0.
	waiting=water if active<0 and water>=0 and cooldown[water]<=0. else -1
	if waiting==-1:return
	if not prepared and not requested:
		if ResourceLoader.load_threaded_request(MODEL)!=OK:
			push_warning("The migrating goose resource is missing.")
			set_process(false)
			return
		requested=true
	if prepared:_begin(waiting,eye)

func _process(delta:float)->void:
	var camera:=get_viewport().get_camera_3d()
	if not camera:return
	var eye:=camera.global_position
	var dt:=minf(delta,.084)
	for i in cooldown.size():
		if cooldown[i]>0.:cooldown[i]-=dt
	poll-=dt
	if poll<=0.:
		_scan(eye)
		poll=.177 if active>=0 else .267
	if requested:
		var state:=ResourceLoader.load_threaded_get_status(MODEL)
		if state==ResourceLoader.THREAD_LOAD_LOADED:
			_prepare(ResourceLoader.load_threaded_get(MODEL))
			if waiting>=0 and _zone(eye)==waiting and _season():_begin(waiting,eye)
		elif state!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			push_warning("Could not load the migrating goose resource.")
			set_process(false)
			return
	if active<0:return
	if retiring>0.:
		retiring-=dt
		if retiring<=0.:
			_end()
			return
	elapsed+=dt
	distance=initial+direction*elapsed*speed
	if direction*distance>=direction*limit:
		_end()
		return
	_animate(eye)

func _exit_tree()->void:
	if requested:
		ResourceLoader.load_threaded_get(MODEL)
		requested=false

func _prepare(lib:Resource)->void:
	requested=false
	feathers.shader=QUILL
	ghost.shader=MIRROR
	for path:Array in PATHS:routes.append(_curve(path))
	close_mesh=lib.get_meta("high")
	far_mesh=lib.get_meta("far")
	calls=lib.get_meta("calls")
	var names:PackedStringArray=lib.get_meta("names")
	var parents:PackedInt32Array=lib.get_meta("parents")
	var joints:PackedVector3Array=lib.get_meta("joints")
	var skin:Skin=lib.get_meta("skin")
	for k in COUNT:
		var actor:=Goose.new()
		actor.name="SwanGoose"+str(k+1)
		actor.seed=1.71*k+.218*sin(4.9*k)
		actor.wing_rate=(3.186+.113*sin(1.51*k))/SIZES[k]
		for j in names.size():
			actor.add_bone(names[j])
			var parent:=parents[j]
			if parent>=0:actor.set_bone_parent(j,parent)
			var delta:=joints[j]-joints[parent] if parent>=0 else joints[j]
			actor.set_bone_rest(j,Transform3D(Basis.IDENTITY,delta))
		actor.reset_bone_poses()
		for part in [actor.body,actor.reflection]:
			actor.add_child(part)
			part.skeleton=NodePath("..")
			part.skin=skin
			part.mesh=far_mesh
			part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		actor.reflection.name="WaterImage"
		actor.reflection.material_override=ghost
		actor.reflection.extra_cull_margin=21.
		actor.reflection.visible=false
		actor.body.name="Plumage"
		actor.body.material_override=feathers
		actor.body.extra_cull_margin=1.1
		var tint:=Vector3(.962+.083*cos(k*2.96),.961+.075*cos(k*2.96),.975+.112*sin(k*1.22))
		actor.body.set_instance_shader_parameter("plumage",tint)
		actor.add_child(actor.voice)
		actor.voice.position=Vector3(.522,.076,.0)
		actor.voice.bus=&"Exterior"
		actor.voice.max_distance=117.
		actor.voice.unit_size=12.7
		actor.voice.volume_db=-12.65
		actor.voice.panning_strength=.932
		actor.voice.attenuation_filter_cutoff_hz=9390.
		actor.voice.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_IDLE_STEP
		add_child(actor)
		actors.append(actor)
	prepared=true

func _curve(path:Array)->Curve3D:
	var route:=Curve3D.new()
	route.bake_interval=.684
	for j in path.size():
		var p:Vector3=path[j]
		var prev:Vector3=path[maxi(0,j-1)]
		var after:Vector3=path[mini(j+1,path.size()-1)]
		var tangent:=(after-prev).normalized()
		# A horizontal tangent at each low point prevents cubic overshoot.
		if (p.y-prev.y)*(after.y-p.y)<=0.:
			tangent.y=0.
			tangent=tangent.normalized()
		route.add_point(p,-tangent*p.distance_to(prev)*.328,tangent*p.distance_to(after)*.328)
	return route

func _begin(site:int,eye:Vector3)->void:
	active=site
	waiting=-1
	retiring=0.
	position.y=CENTERS[active].y
	ghost.set_shader_parameter("water",position.y)
	ghost.set_shader_parameter("lake",active)
	var n:=encounters[active]
	encounters[active]=n+1
	var course:=routes[active]
	direction=1. if cycle==1 else -1.
	if n%2==1:direction=-direction
	speed=15.45+.482*sin(2.417*n)
	var length:=course.get_baked_length()
	var target:=course.get_closest_offset(eye-position)
	# Arrive from behind the distant treeline, with the first pass centred
	# about six seconds after the visitor reaches the shore.
	var approach:=88.1 if n==0 else 106.+13.*sin(n*1.864)
	initial=clampf(target-direction*approach,12.,length-12.)
	limit=length-2. if direction>0. else 2.
	distance=initial
	group=COUNT if n%3!=1 or host.world.weather==1 else 5
	next_call=0
	elapsed=.0
	for k in COUNT:
		actors[k].visible=k<group
		actors[k].calling=-3.
	visible=true
	_animate(eye)
	reset_physics_interpolation()

func _end()->void:
	if active>=0:
		var delay:=67. if host.world.weather==1 else 92.
		cooldown[active]=delay+27.*sin(active+encounters[active]*2.316)
	active=-1
	waiting=-1
	retiring=0.
	visible=false
	for actor in actors:
		if actor.voice.playing:actor.voice.stop()

func _audible()->bool:
	if not host.ambience or host.ambience.muted or host.ambience.aerial:return false
	if not host.ambience.is_processing() or (host.acoustics and host.acoustics.silent):return false
	return not is_instance_valid(host.player.bike) or not host.player.bike.muted

func _signal(eye:Vector3)->void:
	# A muted or paused sound bus must not build a backlog of calls.
	while next_call<CALLS.size() and elapsed>CALLS[next_call]+.16:next_call+=1
	if not _audible():
		for k in group:
			if actors[k].voice.playing:actors[k].voice.stop()
		return
	if next_call>=CALLS.size() or elapsed<CALLS[next_call]:return
	var singer:=actors[SINGERS[next_call]]
	var note:int=(NOTES[next_call]+encounters[active]-1)%3
	next_call+=1
	if retiring>0. or singer.global_position.distance_squared_to(eye)>11449.:return
	var voice:=singer.voice
	voice.stream=calls[note]
	voice.pitch_scale=.873+.087*sin(singer.seed+next_call*.662)
	singer.calling=elapsed
	singer.duration=voice.stream.get_length()/voice.pitch_scale
	voice.play()

func _animate(eye:Vector3)->void:
	var arrival:=smoothstep(.0,1.46,elapsed)
	var fade:=arrival*smoothstep(0.,31.,absf(distance-limit))
	if retiring>0.:fade*=smoothstep(0.,1.38,retiring)
	feathers.set_shader_parameter("passage",fade)
	ghost.set_shader_parameter("passage",fade)
	var course:=routes[active]
	var focus:=eye-position
	for k in group:
		var actor:=actors[k]
		var seed:=actor.seed
		var rank:=float((k+1)/2)
		var lag:float=LAGS[k]+.072*rank*sin(.928*elapsed+seed)
		var d:=distance-direction*lag
		var at:=course.sample_baked(d,true)
		var back:=course.sample_baked(d-direction*5.42,true)
		var front:=course.sample_baked(d+direction*5.42,true)
		var forward:=(front-back).normalized()
		var right:=forward.cross(UP).normalized()
		var up:=right.cross(forward).normalized()
		var delta:=(front-at).normalized()-(at-back).normalized()
		# Centripetal acceleration gives the bank into the turn. The outer
		# file widens independently, and followers reach the bend in sequence.
		var bank:=atan(delta.dot(right)*speed*speed/(5.42*9.81))
		bank=clampf(bank,-.52,.52)+.032*sin(1.47*elapsed+seed)
		var span:float=OFFSETS[k]*(.988+.044*sin(.557*elapsed+seed)+.096*absf(bank))
		at+=right*span
		at.y+=.076*rank+.092*sin(.914*elapsed+seed)+.061*cos(.41*elapsed+seed)
		# The leader settles first, the following files take turns powering
		# through the low pass. Keep each lowest wingtip clear of the wavelets.
		var segment:=fposmod(elapsed-.791*rank-.36*seed+.231*sin(seed),7.36+.109*sin(seed))
		var coast:=smoothstep(3.98,4.94,segment)*(1.-smoothstep(5.96,7.03,segment))
		var clearance:=smoothstep(.64,1.39,at.y)
		var powered:=(1.-coast)*clearance
		powered*=1.-.43*smoothstep(.291,.489,absf(bank))
		var phase:=TAU*actor.wing_rate*elapsed+seed+.37*sin(1.66*elapsed+seed)
		at.y-=.034*powered*sin(phase+.23)
		var attitude:=Basis(forward,up,right)*Basis(FORWARD,bank)
		attitude*=Basis(LATERAL,.042+.013*powered*sin(phase-.4))
		actor.transform=Transform3D(attitude.scaled(Vector3.ONE*SIZES[k]),at)
		var range2:=focus.distance_squared_to(at)
		var close:=range2<(1217. if actor.large else 874.)
		if actor.large!=close:
			actor.large=close
			actor.body.mesh=close_mesh if close else far_mesh
			actor.body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if close else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		actor.reflection.visible=active!=0 and at.y<4.68 and range2<1936. and focus.y>.251 and focus.y<12.
		actor.bank=bank
		actor.weight=powered
		_pose(actor,phase,powered,bank,forward.y)
	_signal(eye)

# Bones 0–3 are breast, rump and the two half-fans. The neck spans three
# joints and the mandible is separately hinged at the back of the bill.
func _pose(a:Goose,phase:float,power:float,bank:float,slope:float)->void:
	var t:=elapsed
	var seed:=a.seed
	var tail:=.066+.317*absf(bank)+.14*(1.-power)
	a.set_bone_pose_rotation(1,Quaternion(UP,.24*bank)*Quaternion(LATERAL,.22*slope-.07*power*sin(phase-.94)))
	a.set_bone_pose_rotation(2,Quaternion(UP,tail))
	a.set_bone_pose_rotation(3,Quaternion(UP,-tail))
	var note:=(t-a.calling)/a.duration
	var calling:=smoothstep(.019,.164,note)*(1.-smoothstep(.69,.88,note))
	var steady:=.021*cos(2.5*t+seed)+.033*power*sin(phase+.19)
	a.set_bone_pose_rotation(4,Quaternion(LATERAL,steady+.057*calling)*Quaternion(UP,-.082*bank))
	a.set_bone_pose_rotation(5,Quaternion(UP,-.095*bank+.034*sin(1.22*t+seed))*Quaternion(LATERAL,-.57*steady))
	a.set_bone_pose_rotation(6,Quaternion(FORWARD,-bank*.72)*Quaternion(LATERAL,-.37*slope-.035-.48*steady+.062*calling))
	a.set_bone_pose_rotation(7,Quaternion(LATERAL,-calling*(.197+.048*sin(TAU*note))))
	_wing(a,8,1.,phase,power,bank)
	_wing(a,13,-1.,phase+.039*sin(t+seed),power,bank)

# The humerus drives the stroke. On recovery the elbow comes in, the
# carpometacarpus twists and sweeps back, and the outer primaries lag it.
# Each rotation is local to its parent in the weighted skin.
func _wing(a:Goose,start:int,side:float,phase:float,power:float,bank:float)->void:
	var upstroke:=smoothstep(-.35,.92,cos(phase))*power
	var wrist:=power*sin(phase-1.06)
	var trim:=.023*sin(elapsed*2.33+a.seed)+side*bank*.062
	var lift:=.115+trim+power*(.717*sin(phase)+.041*cos(phase*2.))
	var elbow:=.017+power*(.159*sin(phase-.46)-.039)
	var hand:=-.063+.31*wrist-.124*upstroke
	var flex:=-.027+.206*power*sin(phase-1.826)
	var tips:=-.018+power*.104*sin(phase-2.165)+.026*sin(elapsed*3.1+a.seed)
	a.set_bone_pose_rotation(start,Quaternion(FORWARD,-side*lift)*Quaternion(UP,-side*.21*upstroke))
	a.set_bone_pose_rotation(start+1,Quaternion(FORWARD,-side*elbow)*Quaternion(UP,side*.381*upstroke))
	a.set_bone_pose_rotation(start+2,Quaternion(FORWARD,-side*hand)*Quaternion(UP,-side*.418*upstroke)*Quaternion(LATERAL,.128*power*cos(phase-.28)))
	a.set_bone_pose_rotation(start+3,Quaternion(FORWARD,-side*flex)*Quaternion(UP,-side*.197*upstroke)*Quaternion(LATERAL,.088*wrist))
	a.set_bone_pose_rotation(start+4,Quaternion(FORWARD,-side*tips)*Quaternion(UP,-side*.115*upstroke))
