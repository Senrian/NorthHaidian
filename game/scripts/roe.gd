extends Node3D
## A doe and an occasional fawn on short, surveyed forest transects.
## World space follows the terrain. The skeleton's +X axis faces the muzzle.
const Hill=preload("res://scripts/baiwang.gd")
const COAT=preload("res://shaders/roe.gdshader")
const SHADOW=preload("res://shaders/roe_contact.gdshader")
const Foley=preload("res://scripts/local_sound.gd")
const Ground=preload("res://scripts/foley_ground.gd")
const MODEL:="res://assets/roe.res"
const UP:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
# Guanggou, the southern Badaling valley and woodland west of Wangjing Tower.
# Each line was checked against trunks, boulders, walls, rail and paving.
const CLEARINGS:=[Vector3(-5092.,101.531,-6946.75),Vector3(-5507.25,132.575,-7565.25),Vector3(-1593.,105.383,-92.25)]
const BEARINGS:=[Vector2(-.83147,.55557),Vector2(-.707107,.707107),Vector2(-.980785,.19509)]
const AHEAD:=[13.91,13.32,8.51]
const BACK:=[-5.75,-5.37,-6.27]
const COLOURS:=[Vector3(.862,.945,1.026),Vector3(.778,.923,1.037),Vector3(.923,.995,.978)]
const MARKS:=[Vector4(.27,.571,.148,.226),Vector4(1.22,.128,.276,-.136),Vector4(2.17,.029,.089,.089)]
const BEARING:=[.169,-.318,-.044]
const FAWN_FACE:=[-.21,.254,.093]
const PAIR:=[.0,.501,.537,.037]
const STANCE:=.461
const REST:=[-.048,.047,-.04,.034]
enum { BROWSE, LISTEN, WITHDRAW, SHELTER }

class Deer extends Skeleton3D:
	var coat:=ShaderMaterial.new()
	var mesh_instance:=MeshInstance3D.new()
	var fine:ArrayMesh
	var distant:ArrayMesh
	var joints:PackedVector3Array
	var young:=false
	var graze:=.0
	var neck_turn:=.0
	var clock:=.0
	var cycle:=.0
	var last_pos:=Vector3.INF
	var face:=.0
	var near_lod:=false
	var hooves:=PackedVector3Array()
	var lifts:=PackedFloat32Array()
	var slants:=PackedFloat32Array()
	var rests:=PackedVector3Array()
	var lengths:=PackedFloat32Array()
	var angles:=PackedFloat32Array()
	var shade:=MultiMesh.new()
	var voice:AudioStreamPlayer3D
	var last_sound:=-10.
	var last_sample:=-1
	var variant:=.0
	var mouth_y:=.0
	var body_y:=.0
	var ground_pitch:=.0
	var scuff:=.0

	func setup(model:Resource,juvenile:bool)->void:
		young=juvenile
		name="Fawn" if young else "Doe"
		var names:PackedStringArray=model.get_meta("names")
		var parents:PackedInt32Array=model.get_meta("parents")
		joints=model.get_meta("joints")
		hooves.resize(4)
		lifts.resize(4)
		slants.resize(4)
		for j in names.size():
			add_bone(names[j])
			var p:=parents[j]
			if p>=0:set_bone_parent(j,p)
			var off:=joints[j] if p<0 else joints[j]-joints[p]
			set_bone_rest(j,Transform3D(Basis.IDENTITY,off))
			rests.append(off)
			lengths.append(Vector2(off.x,off.y).length())
			angles.append(atan2(off.y,off.x))
		reset_bone_poses()
		fine=model.get_meta("high")
		distant=model.get_meta("low")
		mesh_instance.name="Pelage"
		add_child(mesh_instance)
		mesh_instance.skeleton=NodePath("..")
		mesh_instance.skin=model.get_meta("skin")
		mesh_instance.mesh=distant
		coat.shader=COAT
		mesh_instance.material_override=coat
		mesh_instance.extra_cull_margin=.44
		mesh_instance.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		var occlusion:=MultiMeshInstance3D.new()
		var plane:=PlaneMesh.new()
		plane.size=Vector2.ONE
		var contact:=ShaderMaterial.new()
		contact.shader=SHADOW
		plane.material=contact
		shade.transform_format=MultiMesh.TRANSFORM_3D
		shade.use_custom_data=true
		shade.mesh=plane
		shade.instance_count=5
		occlusion.multimesh=shade
		occlusion.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		occlusion.visibility_range_end=17.
		occlusion.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		occlusion.name="FootContact"
		add_child(occlusion)

	func shadow(j:int,p:Vector3,forward_slope:float,cross_slope:float,opacity:float)->void:
		var n:=Vector3(-forward_slope,1.,-cross_slope).normalized()
		var along:=Vector3(1.,forward_slope,0.).normalized()
		var normal_frame:=Basis(along,n,along.cross(n).normalized())
		var size:=Vector3(.208,1.,.139) if j<4 else Vector3(1.187,1.,.539)
		if young:size*=.644
		shade.set_instance_transform(j,Transform3D(normal_frame.scaled_local(size),p+n*(.0046 if j<4 else .008)))
		shade.set_instance_custom_data(j,Color(opacity,0.,0.,0.))

	func detail(d2:float)->void:
		var high:=d2<(256. if near_lod else 169.)
		if near_lod==high:return
		near_lod=high
		mesh_instance.mesh=fine if high else distant

	func rot(bone:int,pitch_angle:float)->void:
		set_bone_pose_rotation(bone,Quaternion(Z,pitch_angle))

var host
var north
var hill:StaticBody3D
var ray:=PhysicsRayQueryParameters3D.new()
var doe:Deer
var fawn:Deer
var started:=false
var loaded:=false
var gate:=0.
var site:=-1
var origin:=Vector2.ZERO
var tangent:=Vector2.RIGHT
var lateral:=Vector2.DOWN
var pair:=false
var weather:=-1
var state:=BROWSE
var age:=.0
var time:=.0
var station:=.0
var velocity:=.0
var goal:=.0
var turn:=.0
var facing:=1.
var alert:=.0
var stationary:=.0
var stride:=.0
var follower:=-1.464
var step_at:=12.4
var last_eye:=Vector3.INF
var last_alarm:=-10.
var foley:Foley
var variation:=RandomNumberGenerator.new()

static func install(hub)->Node3D:
	var lair:=new()
	lair.name="Roe"
	lair.host=hub
	lair.north=hub.world.north
	lair.hill=hub.world.get_node_or_null("Colliders/BaiwangTrails")
	lair.ray.collision_mask=1
	if hub.player is CollisionObject3D:lair.ray.exclude=[hub.player.get_rid()]
	lair.visible=false
	hub.world.add_child(lair)
	return lair

func _request()->void:
	if not started:
		started=true
		if ResourceLoader.load_threaded_request(MODEL)!=OK:
			push_warning("Roe deer mesh unavailable")
			set_physics_process(false)
		return
	var status:=ResourceLoader.load_threaded_get_status(MODEL)
	if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
	if status!=ResourceLoader.THREAD_LOAD_LOADED:
		push_warning("Failed to stream woodland animals")
		set_physics_process(false)
		return
	var skin:Resource=ResourceLoader.load_threaded_get(MODEL)
	doe=Deer.new()
	doe.setup(skin.get_meta("doe"),false)
	add_child(doe)
	fawn=Deer.new()
	fawn.setup(skin.get_meta("fawn"),true)
	add_child(fawn)
	_sound_setup()
	loaded=true
	gate=0.

func _sound_setup()->void:
	# The existing footfall bank already contains field recordings of leaf
	# litter and grass. Borrow only its clips, never the player's channels.
	if not host.main is Node:return
	for node in host.main.get_children():
		if node is Foley:
			foley=node
			break
	if not foley or foley.silent:return
	variation.seed=678972
	for animal:Deer in [doe,fawn]:
		animal.voice=AudioStreamPlayer3D.new()
		animal.voice.name="LeafContact"
		if AudioServer.get_bus_index("Exterior")>=0:animal.voice.bus="Exterior"
		animal.voice.unit_size=2.17
		animal.voice.max_distance=16.27
		animal.voice.max_db=-9.
		animal.voice.panning_strength=.829
		animal.voice.attenuation_filter_cutoff_hz=8100.
		animal.add_child(animal.voice)

func _rustle(animal:Deer,graze:bool)->void:
	if not animal.voice or animal.voice.playing or not is_instance_valid(foley):return
	if host.acoustics.silent or host.ambience.muted or host.ambience.aerial:return
	if animal.clock-animal.last_sound<(.842 if graze else .269):return
	var kind:=Ground.BRUSH if graze else Ground.LITTER
	if not graze and weather!=1 and variation.randf()<.566:kind=Ground.GRASS
	if not foley._groups.has(kind):return
	var bank:Array=foley._groups[kind]
	if bank.is_empty():return
	var which:=variation.randi_range(0,bank.size()-1)
	if which==animal.last_sample:which=(which+1)%bank.size()
	animal.last_sample=which
	animal.last_sound=animal.clock
	var voice:=animal.voice
	voice.stream=bank[which]
	voice.pitch_scale=variation.randf_range(1.32,1.67)*(.87 if graze else 1.)*(1.18 if animal.young else 1.)
	voice.volume_db=(-23.7 if graze else -20.5+minf(2.31,velocity)*1.69)+variation.randf_range(-1.21,.76)-(2.8 if animal.young else .0)
	voice.position=Vector3(.532,.097,0.) if graze else Vector3(.088,.052,0.)
	if animal.young:voice.position*=.611
	voice.play()

func _climate()->void:
	if weather==host.world.weather:return
	weather=host.world.weather
	for deer:Deer in [doe,fawn]:
		deer.coat.set_shader_parameter("colour",COLOURS[site])
		var mark:Vector4=MARKS[site]
		if not deer.young:mark.y=0.
		else:
			mark.x+=.874
			mark.z*=.59
		deer.coat.set_shader_parameter("markings",mark)
		deer.coat.set_shader_parameter("wet",.594 if weather>=2 else .0)
		deer.coat.set_shader_parameter("autumn",1. if weather==1 else .0)

func _visible_at(index:int,hour:float)->bool:
	# Keep the clearings empty for most of the day. Visits to the mountain
	# near dusk are solitary, while a spotted fawn follows its mother at dawn.
	if host.world.weather>=3:return false
	match index:
		0:return (hour>=5.18 and hour<8.68) or (hour>16.96 and hour<19.48)
		1:return (hour>5.67 and hour<7.84) or (hour>16.44 and hour<18.42)
		_:return (hour>5.81 and hour<8.18) or (hour>17.06 and hour<18.11)

func _check(eye:Vector3)->void:
	var hour:float=host.main.daylight.hour
	var nearest:=-1
	for j in CLEARINGS.size():
		if (j==2 and not hill) or (j!=2 and not north):continue
		var d2:=eye.distance_squared_to(CLEARINGS[j])
		if d2>12100. or not _visible_at(j,hour):continue
		if not started:_request()
		if loaded and d2<(4761. if site==j else 3136.):
			nearest=j
			break
	if site==nearest:return
	site=-1
	visible=false
	if doe and doe.voice:
		doe.voice.stop()
		fawn.voice.stop()
	if nearest>=0:_arrive(nearest,hour)

func _arrive(index:int,hour:float)->void:
	site=index
	var center:Vector3=CLEARINGS[index]
	origin=Vector2(center.x,center.z)
	tangent=BEARINGS[index].normalized()
	lateral=Vector2(-tangent.y,tangent.x)
	pair=(index==0 and hour<10.) or (index==1 and (hour>16.85 or hour<6.67)) or (index==2 and hour>6.04 and hour<6.91)
	fawn.visible=pair
	weather=-1
	_climate()
	state=BROWSE
	age=0.
	time=0.
	station=0.
	stride=0.
	follower=-1.464
	goal=0.
	velocity=0.
	turn=0.
	facing=1.
	last_alarm=-10.
	alert=.0
	stationary=0.
	step_at=12.74+index*1.27
	last_eye=Vector3.INF
	for deer:Deer in [doe,fawn]:
		deer.clock=(.091 if deer.young else .337+site*.511)
		if index==0 and deer.young:deer.clock=3.585
		if index==1 and deer.young:deer.clock=2.785
		deer.cycle=.0
		deer.graze=.181 if deer.young and index==0 else 1.
		deer.neck_turn=.0
		deer.last_pos=Vector3.INF
		deer.scuff=.0
		deer.face=0.
		deer.last_sound=-10.
		deer.variant=.474+site*1.19+(.857 if deer.young else .0)
	visible=true

func _physics_process(dt:float)->void:
	if started and not loaded:_request()
	gate-=dt
	if gate>0. and site<0:return
	var cam:=get_viewport().get_camera_3d()
	if not cam:return
	var eye:=cam.global_position
	if gate<=0.:
		_check(eye)
		gate=.211 if site>=0 else .413
	if site<0:return
	_climate()
	var fresh:=last_eye==Vector3.INF
	var player=host.player
	var speed:=.0
	if not player.frozen and not player.flying:speed=player.velocity.length()
	_update(minf(dt,.075),eye,speed,player.riding)
	last_eye=eye
	if fresh:reset_physics_interpolation()

func _offset(s:float)->float:
	var bend:=.117*sin(.562*s)
	# The lower Guanggou line threads the gap between the large mossy
	# outcrop and a smaller boulder. Swing round the sapling on return.
	if site==0:
		bend+=1.38*smoothstep(-.43,1.85,s)*(1.-smoothstep(1.89,5.55,s))
		return bend+1.255*(1.-smoothstep(-6.35,-3.1,s))
	# A pair of small trees on the rail side and the broken scree above.
	if site==1:
		bend-=1.623*(1.-smoothstep(-2.46,-.37,s))*smoothstep(-7.49,-4.93,s)
		return bend+1.421*smoothstep(6.35,10.12,s)*(1.-smoothstep(10.41,14.64,s))
	# Skirt the two trunks and the low shrub west of the summit.
	return bend+1.397*(1.-smoothstep(-5.31,-1.19,s))+.302*(1.-smoothstep(.07,1.84,s))

func _track(s:float,young:bool)->Vector2:
	return origin+tangent*s+lateral*(_offset(s)+(.264 if young else 0.))

func _height(p:Vector2)->float:
	if site==2:
		# The hillside collider is constructed from the rendered triangles.
		# Exclude the player, especially while the animal sidesteps past them.
		var y:=Hill.height(p.x,p.y)
		ray.from=Vector3(p.x,y+4.,p.y)
		ray.to=Vector3(p.x,y-4.,p.y)
		var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() and hit.collider==hill:return hit.position.y
		return y
	# At close range the northern PlaneMesh uses a four-metre grid split
	# from (0,1) to (1,0). Bilinear elevation would leave a hoof floating.
	var f:Vector2=(p-north.ORIGIN)*.25
	var ix:=floori(f.x)
	var iz:=floori(f.y)
	f-=Vector2(ix,iz)
	var k:=(iz*2049+ix)*4
	var a:float=north.grid.decode_u16(k)
	var b:float=north.grid.decode_u16(k+4)
	var c:float=north.grid.decode_u16(k+8196)
	var d:float=north.grid.decode_u16(k+8200)
	return (a+(b-a)*f.x+(c-a)*f.y+(d-b-c+a)*maxf(.0,f.x+f.y-1.))/128.

func _set_state(next:int)->void:
	state=next
	age=.0

func _avoid(down:float)->void:
	# Both ends stop well before the railway, road, trail and old walls.
	# If the approach comes from ahead they turn in place before moving.
	var sense:=1. if down<.727 else -1.
	var end:float=AHEAD[site] if sense>0. else BACK[site]
	if absf(station-end)<.65:
		if absf(down)>1.36:return
		sense=-sense
		end=AHEAD[site] if sense>0. else BACK[site]
	goal=end
	facing=sense
	last_alarm=time
	_set_state(LISTEN)

func _update(dt:float,eye:Vector3,speed:float,riding:bool)->void:
	time+=dt
	age+=dt
	var p:=_track(station,false)
	var q:=Vector2(eye.x,eye.z)
	var gap:=q.distance_to(p)
	var height_delta:=absf(eye.y-CLEARINGS[site].y)
	if pair:gap=minf(gap,q.distance_to(_track(follower,true)))
	var along:=(q-p).dot(tangent)
	if speed<.175:stationary+=dt
	else:stationary=.0
	var close:=gap<3.79 or (speed>3.5 and gap<9.12) or (riding and speed>.7 and gap<13.93)
	var audible:=height_delta<5.41 and (gap<4.99 or (gap<8.71 and stationary<2.41) or (speed>1.45 and gap<12.5))
	close=close and height_delta<4.29
	if close and state!=LISTEN and state!=WITHDRAW and time-last_alarm>1.31:_avoid(along)
	var watch:=audible or close or state==LISTEN or state==WITHDRAW or (state==SHELTER and age<2.31)
	alert=move_toward(alert,1. if watch else 0.,dt*(3.69 if watch else .723))
	var speed_goal:=.0
	var difference:=goal-station
	match state:
		BROWSE:
			# A few quiet steps between successive patches of grass.
			if time>step_at and gap>5.48:
				goal=minf(station+1.24,AHEAD[site]-.36)
				step_at=time+16.19+1.7*cos(time*.463)
			if difference>.023 and not audible:
				speed_goal=minf(.631,sqrt(2.1*difference))
		LISTEN:
			if age>.582 and absf(sin(turn))<.089 and cos(turn)*facing>.95:
				_set_state(WITHDRAW)
		WITHDRAW:
			var stop:=absf(difference)
			if stop<.013:
				station=goal
				velocity=.0
				_set_state(SHELTER)
			else:
				speed_goal=minf(2.31,sqrt(stop*5.91))
		SHELTER:
			# Resume browsing under cover. Never loop back towards the observer.
			if age>5.2 and not audible and not close:alert=move_toward(alert,0.,dt*.53)
	var old_turn:=turn
	turn=move_toward(turn,0. if facing>0. else PI,dt*3.89)
	var rotating:=absf(turn-old_turn)>.0001
	velocity=move_toward(velocity,speed_goal,dt*(3.18 if speed_goal>0. else 4.76))
	var advance:=minf(velocity*dt,absf(goal-station)) if not rotating and state!=LISTEN else .0
	station+=advance*signf(goal-station)
	stride+=advance
	var moving:=clampf(velocity/.58,0.,1.)
	_act(doe,station,eye,dt,advance,moving,rotating)
	if pair:
		# Allow some space for the dam to set off and the fawn to catch up.
		var previous:=follower
		var lag:=velocity*(.096+.037*sin(stride*2.044))
		follower=move_toward(follower,station-1.464-lag,dt*2.93)
		_act(fawn,follower,eye,dt,absf(follower-previous),moving,rotating)

func _act(deer:Deer,s:float,eye:Vector3,dt:float,advance:float,moving:float,rotating:bool)->void:
	var young:=deer.young
	var p:=_track(s,young)
	var slope:=(_offset(s+.127)-_offset(s-.127))/.254
	var rest_heading:float=FAWN_FACE[site] if young else BEARING[site]
	var local:=turn+atan(slope)*moving+rest_heading*(1.-moving)
	var heading:=tangent.rotated(local)
	var front:=Vector3(heading.x,.0,heading.y)
	var side:=front.cross(UP)
	var basis_actor:=Basis(front,UP,side)
	var at:=Vector3(p.x,.0,p.y)
	var update:bool=deer.last_pos!=at or absf(deer.face-local)>.00001 or moving>.0001 or rotating
	if update:
		deer.body_y=_height(p)
		var dist:=.171 if young else .293
		var h1:=_height(p+heading*dist)
		var h2:=_height(p-heading*dist)
		deer.ground_pitch=clampf(atan2(h1-h2,2.*dist),-.38,.38)
		deer.mouth_y=_height(p+heading*(.387 if young else .624))-deer.body_y
		var across:=Vector2(side.x,side.z)*dist*.572
		var cross_gradient:=(_height(p+across)-_height(p-across))/(1.144*dist)
		deer.shadow(4,Vector3.ZERO,tan(deer.ground_pitch),cross_gradient,.231)
		deer.last_pos=at
		deer.face=local
	at.y=deer.body_y
	deer.transform=Transform3D(basis_actor,at)
	var to_eye:=eye-at
	deer.detail(to_eye.length_squared())
	var dt_scale:=1.198 if young else 1.
	deer.clock+=dt*dt_scale
	var period:=7.561 if young else 10.32
	var browse:=fposmod(deer.clock,period)
	var chewing:=1.-smoothstep(period*.415,period*.527,browse)*(1.-smoothstep(period*.86,period,browse))
	# The youngster takes its cue from its mother. A quiet observer can
	# watch it keep feeding while the doe scans the treeline first.
	var wary:=alert
	if state==BROWSE and pair and (young!=(site==0)):
		wary*=smoothstep(2.15,2.74,time)
	var graze_goal:=maxf(.0,chewing*(1.-wary)*(1.-moving*.853))
	if state==LISTEN or state==WITHDRAW:graze_goal=.0
	var feeding:=deer.graze>.904
	deer.graze=move_toward(deer.graze,graze_goal,dt*dt_scale*(2.93 if graze_goal<deer.graze else .916))
	if not feeding and deer.graze>.904 and to_eye.length_squared()<132.:_rustle(deer,true)
	var look:=atan2(-to_eye.dot(side),to_eye.dot(front))
	var gaze:=clampf(look,-1.62,1.62)
	var scan:=.523*sin(.759*deer.clock+.34)+.226*sin(1.39*deer.clock)
	var attention:=maxf(wary,.483 if to_eye.length_squared()<162. else .18)
	if site==1 and state==BROWSE:attention*=.331 if young else .388
	var aim:=lerpf(scan,gaze,attention)*(1.-moving*.914)*(1.-deer.graze*.973)
	deer.neck_turn=rotate_toward(deer.neck_turn,aim,dt*(2.68 if alert>.42 else .845))
	var cycle:=.637 if young else .953
	var last_step:=floori(deer.cycle*2.)
	deer.cycle+=advance*sqrt(1.+slope*slope)/cycle
	if rotating:deer.cycle+=dt*2.397
	if moving>.38 and not rotating and floori(deer.cycle*2.)!=last_step and to_eye.length_squared()<245.:_rustle(deer,false)
	var step_phase:=TAU*deer.cycle
	var drop:=(-.030-.0069*cos(2.*step_phase-.193))*moving-.014*deer.graze
	var bounce:=.00321*sin(deer.clock*3.09)+.00196*sin(deer.clock*4.98+.84)
	var off:=(drop+bounce+.008*cos(deer.variant))*(.636 if young else 1.)
	var tilt:=deer.ground_pitch-.033*deer.graze+.012*sin(deer.variant*3.)+.014*sin(step_phase)*moving
	var hips:=deer.joints[1]+UP*off
	deer.set_bone_pose_position(1,hips)
	deer.rot(1,tilt)
	if update or deer.scuff>.0001 or deer.hooves[0]==Vector3.ZERO:
		_footfalls(deer,at,basis_actor,cycle,moving,rotating)
	deer.scuff=1. if moving>.0001 or rotating else .0
	for i in 4:
		_support(deer,i,hips,tilt)
	_head(deer,hips,tilt,moving,step_phase,rotating)

func _footfalls(deer:Deer,at:Vector3,local:Basis,cycle:float,moving:float,rotating:bool)->void:
	var young:=deer.young
	var toe:=.017 if young else .031
	var dir:=Vector2(local.x.x,local.x.z)
	for j in 4:
		var idx:=14+j*4
		var ankle:=deer.joints[idx]
		var phase:=fposmod(deer.cycle+PAIR[j],1.)
		var swing:=clampf((phase-STANCE)/(1.-STANCE),.0,1.)
		# During support the offset retreats exactly one metre per metre
		# of forward travel. A cubic swing then carries the hoof forward.
		var step:=STANCE*.5-phase
		if swing>0.:
			step=STANCE*(smoothstep(.0,1.,swing)-.5)-(1.-STANCE)*swing*(1.-swing)*(1.-2.*swing)
		var knee:=sin(PI*swing)
		var lift:=knee*(.623+.377*knee)
		lift*=.064 if rotating else (.049+.048*smoothstep(.22,2.31,velocity))*moving
		if young:lift*=.712
		var stagger:=.0
		if (site==1 and not young or site==0 and young) and j>1:stagger=-.038 if j==2 else .038
		var rest:float=(REST[j]+stagger+.021*cos(deer.variant*2.21+j*1.76))*(.596 if young else 1.)
		# Place the support polygon on the actual inclined plane. The
		# downhill hoof would otherwise pull the elbow past extension.
		var length:=deer.joints[idx-3].y-ankle.y
		var lead:=sin(deer.ground_pitch)*length+(.007 if young else .011)
		var x:=ankle.x+toe+lerpf(rest,cycle*step+lead,moving)
		var spot:=at+local.x*x+local.z*ankle.z
		var pt:=Vector2(spot.x,spot.z)
		var ground:=_height(pt)-at.y
		var a:=clampf(atan2(_height(pt+dir*toe)-_height(pt-dir*toe),toe*2.),-.429,.429)
		var flat:=a-(.334+.187*cos(PI*swing))*knee*moving
		var heel:=Vector2(-toe,ankle.y).rotated(flat)
		deer.hooves[j]=Vector3(x+heel.x,ground+heel.y+lift-.0024,ankle.z)
		var across:=Vector2(local.z.x,local.z.z)*toe
		var dz:=(_height(pt+across)-_height(pt-across))/(2.*toe)
		deer.shadow(j,Vector3(x,ground,ankle.z),tan(a),dz,.581*(1.-smoothstep(.0,.069,lift)))
		deer.lifts[j]=lift
		deer.slants[j]=flat

func _support(deer:Deer,j:int,hips:Vector3,tilt:float)->void:
	var bone:=11+j*4
	var shoulder:=hips+(deer.joints[bone]-deer.joints[1]).rotated(Z,tilt)
	var ankle:=deer.hooves[j]
	var v:=Vector2(ankle.x-shoulder.x,ankle.y-shoulder.y)
	var reach:=v.length()
	var length_a:=deer.lengths[bone+1]
	var length_b:=deer.lengths[bone+2]
	var length_c:=deer.lengths[bone+3]
	# The scapula glides against the ribcage as the supporting leg
	# reaches the end of its stride. Never stretch the skinned bones.
	var span:=length_a+length_b+length_c-(.003 if deer.young else .005)
	if reach>span:
		var slide:=(reach-span)*v/reach
		shoulder+=Vector3(slide.x,slide.y,0.)
		v-=slide
		reach=span
	var side:=-1. if j<2 else 1.
	var lift:=deer.lifts[j]/length_c
	# Keep the cannon almost vertical at rest. Blend towards the line of
	# extension if the step would overreach on a sharp change of slope.
	var pitch:=deer.angles[bone+3]+.566*(v.x-(deer.joints[bone+3].x-deer.joints[bone].x))/reach+side*.407*lift
	var max_bend:=acos(clampf((reach*reach+length_c*length_c-pow(length_a+length_b-.0005,2.))/(2.*reach*length_c),-1.,1.))
	pitch=clampf(pitch,v.angle()-max_bend,v.angle()+max_bend)
	var joint:=v-Vector2.from_angle(pitch)*length_c
	var distance:=joint.length()
	var delta:=acos(clampf((length_a*length_a+distance*distance-length_b*length_b)/(2.*length_a*distance),-1.,1.))
	var upper:=joint.angle()+side*delta
	var lower:=joint-Vector2.from_angle(upper)*length_a
	var a0:=upper-deer.angles[bone+1]
	var a1:=lower.angle()-deer.angles[bone+2]
	var a2:=pitch-deer.angles[bone+3]
	deer.set_bone_pose_position(bone,shoulder)
	deer.rot(bone,a0)
	deer.rot(bone+1,a1-a0)
	deer.rot(bone+2,a2-a1)
	deer.rot(bone+3,deer.slants[j]-a2)


func _head(deer:Deer,hips:Vector3,tilt:float,moving:float,step_phase:float,rotating:bool)->void:
	var t:=deer.clock
	var young:=deer.young
	var chew:=sin(17.39*t+.254*sin(11.51*t))
	var eat:=smoothstep(.0,1.,deer.graze)
	var nibble:=(.017*sin(7.78*t)+.012*cos(10.344*t)+.006*chew)*eat
	var listen:=(1.-eat)*alert*(1.-moving)
	var nod:=.032*sin(2.224*t+deer.variant)+.014*sin(4.711*t)+moving*.045*cos(2.*step_phase+.283)
	var shoulder:=hips+deer.rests[2].rotated(Z,tilt)
	var nib_height:=(.048 if young else .074)+nibble
	var nose_to_eye:=.154 if young else .251
	var length:=deer.lengths[3]+deer.lengths[4]
	# The bite height follows the same surface the fore hooves touch. This
	# keeps the nose just above ground even while feeding down a gradient.
	var dip:=asin(clampf((deer.mouth_y+nib_height+nose_to_eye-shoulder.y)/(length*.986),-.956,.37))
	var lower:=lerpf(-.142+nod*.61+.131*listen-.22*moving,dip+.164-deer.angles[3],eat)
	var upper:=lerpf(.027+nod+.085*listen-.316*moving,dip-.164-deer.angles[4],eat)
	var skull:=lerpf(.028+nod+.116*listen-.112*moving+.058*sin(deer.variant*1.55),-.722 if young else -.911,eat)
	var yaw:=deer.neck_turn+.049*sin(t*2.29)*eat
	deer.set_bone_pose_rotation(2,Quaternion(UP,yaw*.272)*Quaternion(Z,lower-tilt))
	deer.set_bone_pose_rotation(3,Quaternion(UP,yaw*.317)*Quaternion(Z,upper-lower))
	deer.set_bone_pose_rotation(4,Quaternion(UP,yaw*.411)*Quaternion(Z,skull-upper)*Quaternion(X,.039*cos(1.78*t)))
	var munch:=(.52+.48*chew)*maxf(eat,.604*(1.-listen)*(1.-moving))
	deer.set_bone_pose_rotation(5,Quaternion(Z,-.063*munch)*Quaternion(UP,.021*sin(t*9.7)*munch))
	for j in 2:
		var side:=1. if j==0 else -1.
		var tau:=fposmod(t+2.317*j,5.344)-1.377
		var twitch:=exp(-tau*tau*49.)*sin(36.*tau)
		var pin:=.184*sin(deer.variant*1.47+j*2.1)+.09*sin(2.221*t+3.67*j)+.267*twitch+.263*listen-.349*moving
		deer.set_bone_pose_rotation(6+j,Quaternion(Z,-pin)*Quaternion(X,side*(.044+.333*twitch-.13*listen-.169*eat))*Quaternion(UP,side*(-.156+.32*listen)+.22*yaw))
		var blink:=minf(absf(fposmod(t+.089,5.615)-1.71),absf(fposmod(t+.629,7.394)-3.817))
		deer.set_bone_pose_scale(8+j,Vector3(1.,.119+.881*smoothstep(.018,.084,blink),1.))
	var flick:=fposmod(t+.866,4.451)-.821
	var flag:=.211*sin(28.*flick)*exp(-flick*flick*14.7)
	var lift:=.276*listen+.577*moving+(.265 if rotating else .0)
	deer.set_bone_pose_rotation(10,Quaternion(Z,-lift+flag)*Quaternion(X,.11*sin(5.242*t)+.549*flag))
