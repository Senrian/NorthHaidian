extends Node3D
## Light two-way traffic on the northern pass. Each car follows the centreline
## by arc length. No collision bodies or forces are applied to the player.
const LANE:=1.95
const SHY:=4.086
const AXLE:=1.375
const TRACK:=.794
const RADIUS:=.337
const VISIBLE:=264.
const SOUND_RANGE:=49.
const COUNT:=18
const SIGNS:=[-1.,1.]
const PAINT:=["e5e7e5","637d8b","32444e","dedad3","99635e","abb5c1"]
const Wheels:=[Vector2(-TRACK,-AXLE),Vector2(TRACK,-AXLE),Vector2(-TRACK,AXLE),Vector2(TRACK,AXLE)]

class Travel:
	var m:float
	var direction:int
	var v:float
	var cruise:float
	var paint:int
	var lane:=LANE
	var yielding:=false
	var braking:=false
	var unseen:=false
	var roll:=0.
	var steering:=0.
	var shift:=0.
	var cooldown:=0.
	var body:MeshInstance3D
	var wheels:Array[MeshInstance3D]=[]
	var beam:SpotLight3D
	var sound:AudioStreamPlayer3D
	var stop:MeshInstance3D
	var indicators:Array[MeshInstance3D]=[]
	var blink:=0.
	var side_light:=0

var world:CampusWorld
var rider:PlayerController
var ground
var road:PackedVector2Array
var fleet:Array[Travel]=[]
var muted:=false:
	set(value):
		muted=value
		if muted:_quiet()
var _driver_s:=0.
var _driver_side:=0.
var _driver_v:=0.
var _driver_idx:=-1
var _driver_active:=true
var _driver_pos:=Vector2.INF
var _anchor:=Vector2.INF
var _assets:Dictionary={}
var _painted:Array[ArrayMesh]=[]
var _wheel_mesh:ArrayMesh
var _brake_mesh:ArrayMesh
var _indicators:Array[ArrayMesh]=[]
var _road_sound:AudioStreamWAV
var _ready_to_run:=false
var _parked:=true
var _test:=false
var _night:=-1

static func install(w:CampusWorld,player:PlayerController,north)->Node3D:
	var state:=new()
	state.name="NorthernRoadTraffic"
	state.visible=false
	state.world=w
	state.rider=player
	state.ground=north
	state.road=north.road
	var args:=OS.get_cmdline_user_args()
	state._test=player.use_test_drive or args.has("--ride") or args.has("--audit") or args.has("--selftest")
	w.add_child(state)
	if state._test:state.set_physics_process(false)
	return state

func _prepare()->void:
	if _ready_to_run:return
	_ready_to_run=true
	var file:="res://assets/north_vehicles.res"
	if ResourceLoader.exists(file):
		var kit:=load(file) as Resource
		_assets=kit.get_meta("palette")
		_wheel_mesh=kit.get_meta("wheel")
		_brake_mesh=kit.get_meta("stop")
		_road_sound=kit.get_meta("noise")
		_painted.assign(kit.get_meta("bodies"))
	else:
		_materials()
		_wheel_mesh=_make_tire()
		_brake_mesh=_make_brake()
		_road_sound=_noise()
		for high in [false,true]:
			_painted.append(_make_car(high))
	var amber:=_surface("amber","ff9b21",.25,.166,1.74)
	for sign_ in SIGNS:
		var g:=Geo.new({"turn":amber})
		g.cyl_between("turn",Vector3(sign_*.679,.797,-2.343),Vector3(sign_*.8,.809,-2.283),.021,7)
		g.cyl_between("turn",Vector3(sign_*.639,.838,2.348),Vector3(sign_*.791,.839,2.297),.019,7)
		g.blob("turn",Vector3(sign_*1.071,1.074,-.847),Vector3(.057,.015,.014),10,5)
		_indicators.append(g.to_mesh())
	var length:=float(road.size()-1)
	var rng:=RandomNumberGenerator.new()
	rng.seed=9151662
	for i in COUNT:
		var car:=Travel.new()
		car.m=(i+.365+rng.randf_range(-.115,.181))*length/COUNT
		car.direction=1 if i%2 else -1
		car.cruise=rng.randf_range(11.6,15.18)
		car.v=car.cruise
		car.paint=(i*5+i/4)%PAINT.size()
		fleet.append(car)

func _physics_process(delta:float)->void:
	if _test:return
	if rider.use_test_drive or rider.position.z> -2460.:
		if not _parked or visible:
			_parked=true
			_quiet()
			visible=false
		return
	if rider.frozen:
		_quiet()
		return
	_prepare()
	_parked=false
	visible=true
	_tick(minf(delta,.071))

func _tick(dt:float)->void:
	_driver()
	if _night!=world.time_index:
		_night=world.time_index
		_assets.day.emission_energy_multiplier=[.51,1.06,1.92][_night]
		_assets.tail.emission_energy_multiplier=[.32,.78,1.09][_night]
	var length:=float(road.size()-1)
	for car in fleet:
		var raw:=road[clampi(roundi(car.m),0,road.size()-1)]
		var dist2:=raw.distance_squared_to(_driver_pos)
		var near:=dist2<(VISIBLE+20.)*(VISIBLE+20.)
		_move(car,dt,near)
		if car.m<.5 or car.m>length-.5:
			car.m=.51 if car.direction>0 else length-.51
			car.lane=LANE
			car.yielding=false
			car.v=car.cruise
			car.unseen=true
			car.cooldown=1.
			_sleep(car)
			continue
		if not near:
			_sleep(car)
			continue
		# When teleporting, never spawn a vehicle around the rider.
		if car.cooldown>0.:
			car.cooldown=maxf(0.,car.cooldown-dt)
			continue
		if not car.body and dist2<20.*20.:car.unseen=true
		if car.unseen:
			if dist2<35.*35.:continue
			car.unseen=false
		if not car.body:_spawn(car)
		_pose(car,dt)
		if not car.body.visible:continue
		var dist:=sqrt(dist2)
		var edge:=minf(car.m,length-car.m)
		var fade:=1.-smoothstep(4.,34.,edge)*(1.-smoothstep(VISIBLE-28.,VISIBLE,dist))
		if absf(car.body.transparency-fade)>.007 or (fade==0. and car.body.transparency>0.):
			car.body.transparency=fade
			car.stop.transparency=fade
			for wheel in car.wheels:wheel.transparency=fade
		car.beam.visible=_night>=1 and fade<.15 and dist<93.
		if car.beam.visible:car.beam.light_energy=2.3 if _night==1 else 5.9
		_audio(car,dt,dist,fade)

func _driver()->void:
	var p:=Vector2(rider.position.x,rider.position.z)
	if _driver_idx<0 or p.distance_squared_to(_driver_pos)>14.*14.:
		_driver_idx=ground.nearest_index(p)
		_anchor=p
	else:
		var best:=INF
		for j in range(maxi(0,_driver_idx-5),mini(road.size(),_driver_idx+6)):
			var d:=road[j].distance_squared_to(p)
			if d<best:
				_driver_idx=j
				best=d
		if best>16.*16. and p.distance_squared_to(_anchor)>27.*27.:
			_driver_idx=ground.nearest_index(p)
			_anchor=p
	_driver_pos=p
	_driver_active=not rider.flying and absf(rider.position.y-ground.height(p.x,p.y))<3.4
	var axis:=_axis(_driver_idx)
	var rel:=p-road[_driver_idx]
	_driver_s=_driver_idx+clampf(rel.dot(axis),-1.,1.)
	_driver_side=-rel.dot(axis.orthogonal())
	_driver_v=Vector2(rider.velocity.x,rider.velocity.z).dot(axis)

func _axis(index:int)->Vector2:
	return road[maxi(index-2,0)].direction_to(road[mini(index+2,road.size()-1)])

func _move(car:Travel,dt:float,close:bool)->void:
	var target:=car.cruise
	var desired:=LANE
	var turn:=0.
	var gap:=INF
	var dir:=car.direction
	var lead:=(_driver_s-car.m)*dir
	var user_speed:=_driver_v*dir
	var side:=_driver_side*dir
	# Same-direction separation remains valid while both cars are off screen.
	for other in fleet:
		if car.direction!=other.direction or other==car:continue
		var ahead:=(other.m-car.m)*dir
		if ahead<0.:ahead+=road.size()-1
		if ahead<149.:
			# Keep queues sparse when the rider is parked in this lane.
			if ahead<145. and other.v<10.6:
				target=minf(target,maxf(0.,other.v+(ahead-86.)*.164))
			gap=minf(gap,ahead)
			target=minf(target,maxf(0.,other.v+(ahead-8.-car.v*1.22)*.515))
	var passing:=false
	if close:
		var j:=roundi(car.m)
		var forward:=_axis(j)
		var advance:=clampi(j+dir*16,0,road.size()-1)
		turn=absf(forward.angle_to(_axis(advance)))
		target=minf(target,lerpf(car.cruise,5.72,smoothstep(.147,.954,turn)))
		var on_lane:=_driver_active and absf(side-LANE)<1.827
		var wrong_way:=user_speed< -1.05
		# Pull to the shoulder before a faster rider catches up. The same offset
		# lets a wrong-way rider pass a car that has already braked to a standstill.
		if lead> -64. and lead<7.2 and (user_speed>car.v+.41 or (rider.touring and lead> -15. and user_speed>car.v-.3)) and on_lane:
			car.yielding=true
		if wrong_way and lead> -9. and lead<104. and on_lane:car.yielding=true
		if not _driver_active or lead< -79. or lead>111. or (lead>12. and not wrong_way) or (wrong_way and lead< -12.):car.yielding=false
		if car.yielding:
			passing=true
			desired=SHY if side<2.42 else .79
			if wrong_way and lead> -5.:target=minf(target,maxf(0.,(lead-12.2+user_speed*1.61)*.295))
			elif absf(user_speed)<.39 and lead> -7.:target=0.
			elif user_speed>=0.:target=minf(target,maxf(3.,user_speed-.91))
		if lead>0. and lead<87. and on_lane and not passing:
			var want:=6.88+1.29*car.v
			var follow:=maxf(0.,maxf(user_speed,0.)+(lead-want)*.514)
			target=minf(target,follow)
			target=minf(target,sqrt(7.2*maxf(lead-5.8,0.)))
			gap=minf(gap,lead)
		if _driver_active and absf(lead)<14. and absf(side-car.lane)<1.56 and not on_lane:
			desired=.79 if side>LANE else SHY
		# Prevent a stopped vehicle sliding sideways while waiting for the rider.
		var room:=minf(1.48,.246*car.v)
		if absf(desired-car.lane)>.174 and car.v>.56:
			var next_light:=1 if desired>car.lane else -1
			if next_light!=car.side_light:car.blink=0.
			car.side_light=next_light
			car.blink=fposmod(car.blink+dt,.741)
		else:car.side_light=0
		var requested:=clampf((desired-car.lane)*1.156,-room,room)
		car.shift=move_toward(car.shift,requested,dt*2.31)
		car.lane=clampf(car.lane+car.shift*dt,.79,SHY)
	else:
		car.yielding=false
		car.lane=LANE
		car.shift=0.
	if target<.125 and absf(user_speed)<.25:target=0.
	car.braking=target<car.v-.43 or car.v<.21
	car.v=move_toward(car.v,target,dt*(4.92 if car.v>target else 1.69))
	var step:=minf(car.v*dt,maxf(gap-5.42,0.))
	if step<car.v*dt:car.v=step/maxf(dt,.00001)
	car.m+=step*dir
	car.roll=fposmod(car.roll-step/RADIUS,TAU)

func _lane(s:float,offset:float)->Vector2:
	var x:=clampf(s,0.,road.size()-1.001)
	var i:=floori(x)
	var q:=road[i].lerp(road[i+1],x-i)
	var axis:=_axis(i).lerp(_axis(i+1),x-i).normalized()
	return q-axis.orthogonal()*offset

func _pose(car:Travel,dt:float)->void:
	var dir:=car.direction
	var side:=car.lane*dir
	var a:=_lane(car.m-dir*AXLE,side-car.shift*AXLE*dir/maxf(3.,car.v))
	var b:=_lane(car.m+dir*AXLE,side+car.shift*AXLE*dir/maxf(3.,car.v))
	var pos:=_lane(car.m,side)
	var forward:=a.direction_to(b)
	var right:=-forward.orthogonal()
	var heights:=Vector4()
	for i in 4:
		var u:Vector2=pos+right*Wheels[i].x-forward*Wheels[i].y
		heights[i]=ground.height(u.x,u.y)
	var rise:=(heights[0]+heights[1]-heights[2]-heights[3])*.5
	var bank:=(heights[1]+heights[3]-heights[0]-heights[2])*.5
	var front:=Vector3(forward.x,rise/(2.*AXLE),forward.y).normalized()
	var across:=Vector3(right.x,bank/(2.*TRACK),right.y).normalized()
	var basis:=Basis.looking_at(front,across.cross(front).normalized())
	var low:=heights.dot(Vector4.ONE)*.25+.012
	var center:=Vector3(pos.x,low,pos.y)
	var transform_car:=Transform3D(basis,center)
	# Last-resort guard for abrupt teleports or a player running directly into
	# a stopped vehicle. Ordinary overtaking is handled by the lane model above.
	var local:=transform_car.affine_inverse()*rider.position
	var lateral_margin:=1.51 if rider.riding else 1.39
	var longitudinal_margin:=3.45 if rider.riding else 2.94
	if _driver_active and absf(local.x)<lateral_margin and absf(local.z)<longitudinal_margin and absf(local.y)<2.28:
		_sleep(car)
		car.unseen=true
		return
	car.body.transform=transform_car
	car.body.visible=true
	var next:=_lane(car.m+dir*4.1,side)
	var curve:=forward.angle_to(pos.direction_to(next))
	var steer:=-clampf(curve*1.31,-.431,.431)
	car.steering=lerpf(car.steering,steer,1.-exp(-dt*12.))
	for i in 4:
		var wheel:=car.wheels[i]
		var mount:=Vector3(Wheels[i].x,0.,Wheels[i].y)
		var tire_y:float=(heights[i]+RADIUS-(transform_car*mount).y)/basis.y.y
		mount.y=clampf(tire_y,RADIUS-.097,RADIUS+.083)
		var turn:=car.steering if i<2 else 0.
		wheel.transform=Transform3D(Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,car.roll)*Basis(Vector3.UP,PI if i%2==0 else 0.),mount)
	car.stop.visible=car.braking
	for i in 2:
		car.indicators[i].visible=car.side_light==i*2-1 and car.blink<.385

func _sleep(car:Travel)->void:
	if car.body:car.body.visible=false
	if car.sound and car.sound.playing:car.sound.stop()

func _quiet()->void:
	for car in fleet:
		if car.sound and car.sound.playing:car.sound.stop()

func _noise()->AudioStreamWAV:
	# Seamless, deterministic tyre hiss over a low four-cylinder idle.
	var rate:=16000
	var samples:=PackedByteArray()
	samples.resize(rate*2)
	var random:=RandomNumberGenerator.new()
	random.seed=65822
	var slow:=0.
	var broad:=0.
	var fast:=0.
	for i in rate:
		var phase:=TAU*i/rate
		var spin:=47.*phase+.217*sin(4.*phase)+.044*sin(11.*phase)
		var engine:=.096*sin(spin)+.038*sin(2.*spin)+.024*sin(3.*spin)+.011*sin(6.*spin)
		var white:=random.randf_range(-1.,1.)
		slow=lerpf(slow,white,.067)
		broad=lerpf(broad,white,.28)
		fast=lerpf(fast,white,.839)
		var hiss:=(broad-slow)*.711+(fast-broad)*.118
		var wrap:=smoothstep(0.,.008,minf(float(i),float(rate-i))/rate)
		var sample:=engine+wrap*hiss*(1.+.128*sin(9.*phase)+.079*sin(14.*phase))
		samples.encode_s16(i*2,roundi(clampf(sample,-1.,1.)*32160.))
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=rate
	stream.data=samples
	stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin=0
	stream.loop_end=rate
	return stream

func _audio(car:Travel,dt:float,distance:float,fade:float)->void:
	var source:=car.sound
	var silent:=muted or not rider.camera or not rider.camera.current or (rider.bike and rider.bike.muted)
	if silent or distance>SOUND_RANGE or fade>.94:
		if source.playing:source.stop()
		return
	if not source.playing:
		source.volume_db=-72.
		source.play(fposmod(car.m*.011,1.))
	var speed:=clampf(car.v/15.,0.,1.)
	source.pitch_scale=.703+.617*speed
	var level:=(1.-fade)*(.052+.391*pow(speed,1.42))
	source.volume_linear=lerpf(source.volume_linear,level,1.-exp(-dt*9.))

func _spawn(car:Travel)->void:
	var body:=MeshInstance3D.new()
	var model:=_painted[car.paint%2]
	body.mesh=model
	body.name="Crossover" if car.paint%2 else "Sedan"
	for i in model.get_surface_count():
		if model.surface_get_material(i)==_assets.paint:
			body.set_surface_override_material(i,_assets["finish"+str(car.paint)])
	add_child(body)
	car.body=body
	body.visible=false
	for side in SIGNS:
		var plate:=Label3D.new()
		plate.text="京A·%s%dR%dC%d"%["D" if car.paint%2 else "F",car.paint+1,int(car.cruise*10.)%10,roundi(car.m)%10]
		plate.font=world.mats.fonts.sans_bold
		plate.font_size=56
		plate.pixel_size=.001397
		plate.modulate=Color("162938")
		plate.outline_size=0
		plate.double_sided=false
		plate.shaded=true
		plate.visibility_range_end=18.
		plate.position=Vector3(0.,.565,-2.438 if side<0. else 2.387)
		plate.rotation.y=PI if side<0. else 0.
		body.add_child(plate)
	for i in 4:
		var node:=MeshInstance3D.new()
		node.mesh=_wheel_mesh
		node.name="Wheel_%d"%i
		node.visibility_range_end=VISIBLE+2.
		node.visibility_range_end_margin=8.
		body.add_child(node)
		car.wheels.append(node)
	car.stop=MeshInstance3D.new()
	car.stop.mesh=_brake_mesh
	car.stop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(car.stop)
	for i in 2:
		var lamp:=MeshInstance3D.new()
		lamp.mesh=_indicators[i]
		lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.visible=false
		lamp.visibility_range_end=92.
		body.add_child(lamp)
		car.indicators.append(lamp)
	car.beam=SpotLight3D.new()
	car.beam.position=Vector3(0.,.785,-2.393)
	car.beam.rotation.x=-.127
	car.beam.light_color=Color("ffefd9")
	car.beam.spot_range=25.
	car.beam.spot_angle=28.
	car.beam.spot_attenuation=1.33
	car.beam.shadow_enabled=false
	car.beam.visible=false
	body.add_child(car.beam)
	car.sound=AudioStreamPlayer3D.new()
	car.sound.stream=_road_sound
	if AudioServer.get_bus_index("Exterior")>=0:car.sound.bus=&"Exterior"
	car.sound.max_distance=SOUND_RANGE
	car.sound.unit_size=3.2
	car.sound.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	car.sound.attenuation_filter_cutoff_hz=5400.
	car.sound.attenuation_filter_db=-15.
	car.sound.volume_db=-72.
	car.sound.position=Vector3(0.,.47,-.748)
	body.add_child(car.sound)

func _surface(key:String,html:String,rough:float,metal:=0.,glow:=0.)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(html)
	mat.roughness=rough
	mat.metallic=metal
	mat.metallic_specular=.51
	if glow>0.:
		mat.emission_enabled=true
		mat.emission=Color(html)
		mat.emission_energy_multiplier=glow
	_assets[key]=mat
	return mat

func _materials()->void:
	_surface("paint","dbdfe0",.205,.325)
	for i in PAINT.size():
		var paint:=_surface("finish"+str(i),PAINT[i],.205,.289)
		paint.clearcoat_enabled=true
		paint.clearcoat=.84
		paint.clearcoat_roughness=.116
	_surface("glass","1a2b33",.112,.536)
	_surface("tire","252628",.816)
	_surface("tread","353536",.841)
	_surface("edge","17191b",.439,.178)
	_surface("chrome","cbd3d6",.191,.791)
	_surface("rim","697173",.24,.637)
	_surface("disc","343b40",.396,.469)
	_surface("reflector","a1afbb",.183,.574)
	_surface("day","eff8ff",.18,.167,.55)
	_surface("tail","ce301e",.173,.273,.27)
	_surface("brake","ff3118",.169,.192,1.98)
	_surface("marker","e89525",.221,.167,.25)
	_surface("tag","92cfa9",.34,.084)
	_surface("trim","364044",.284,.512)

func _make_tire()->ArrayMesh:
	var g:=Geo.new(_assets)
	var axis:=Basis(Vector3.BACK,PI*.5)
	g.cyl_between("tire",Vector3(-.096,0.,0.),Vector3(.096,0.,0.),.324,32)
	g.torus("tire",.301,.036,Vector3(.068,0.,0.),axis,34,9)
	g.torus("tire",.301,.036,Vector3(-.068,0.,0.),axis,34,9)
	for x in [-.049,0.,.049]:
		g.cyl_between("tire",Vector3(x-.021,0.,0.),Vector3(x+.021,0.,0.),RADIUS,32)
	g.torus("tread",.283,.005,Vector3(.102,0.,0.),axis,34,5)
	g.torus("tread",.251,.005,Vector3(.097,0.,0.),axis,34,5)
	g.cyl_between("disc",Vector3(.096,0.,0.),Vector3(.103,0.,0.),.231,30)
	g.torus("chrome",.224,.011,Vector3(.106,0.,0.),axis,34,7)
	g.torus("rim",.199,.008,Vector3(.106,0.,0.),axis,30,6)
	for i in 5:
		g.push_tr(Vector3.ZERO,0.,i*TAU/5.)
		for sign_ in SIGNS:
			g.cyl_between("chrome",Vector3(.111,.048,sign_*.01),Vector3(.107,.216,sign_*.049),.017,6)
		g.cyl_between("rim",Vector3(.129,.047,.014),Vector3(.112,.213,.059),.009,6)
		g.cyl_between("edge",Vector3(.114,.042,0.),Vector3(.123,.042,0.),.008,6)
		g.pop()
	g.cyl_between("rim",Vector3(.1,0.,0.),Vector3(.124,0.,0.),.068,16)
	g.cyl_between("chrome",Vector3(.124,0.,0.),Vector3(.127,0.,0.),.038,14)
	return g.to_mesh()

func _make_brake()->ArrayMesh:
	var g:=Geo.new(_assets)
	for side in SIGNS:
		g.box("brake",Vector3(.411,.059,.026),Vector3(side*.499,.805,2.335),side*.083)
	g.box("brake",Vector3(.38,.039,.02),Vector3(0.,.953,2.181))
	return g.to_mesh()

# Horizontal section, clockwise in XZ. Side vertices follow the wheel opening;
# corresponding vertices in every ring keep the specular highlights continuous.
func _ring(w:float,y:float,front:float,rear:float,r:float,arch:=false)->PackedVector3Array:
	var ring:=PackedVector3Array()
	for corner in 4:
		var sign_:=1. if corner==0 or corner==3 else -1.
		var z0:=rear-r if corner<2 else front+r
		for j in 8:
			var a:=(corner+j/7.)*PI*.5
			ring.append(Vector3(sign_*(w-r)+r*cos(a),y,z0+r*sin(a)))
		if corner%2 and arch:
			for half in [-1.,1.]:
				for i in 17:
					var phi:=i*PI/16.
					var z:float=sign_*(half*AXLE-.401*cos(phi))
					var edge:=RADIUS+.404*sin(phi)
					var bulge:=smoothstep(.31,.656,y)*.014*sin(phi)
					ring.append(Vector3(sign_*(w+bulge),y+(edge-.203)*clampf((.912-y)/.709,0.,1.),z))
	return ring

func _loft(g:Geo,key:String,contours:Array,arches:=false)->void:
	var loops:Array[PackedVector3Array]=[]
	for q in contours:loops.append(_ring(q[0],q[1],q[2],q[3],q[4],arches))
	var n:=loops[0].size()
	var end:=loops.size()-1
	var verts:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	for j in loops.size():
		var section:=loops[j]
		for i in n:
			var across:=section[(i+1)%n]-section[(i+n-1)%n]
			var along:=loops[mini(j+1,end)][i]-loops[maxi(j-1,0)][i]
			var normal:=along.cross(across).normalized()
			if normal.length_squared()<.2:normal=Vector3.UP
			verts.append(section[i])
			normals.append(normal)
			uv.append(Vector2(float(i)/n,float(j)/end))
			if j==end:continue
			var a:=n*j+i
			var b:=n*j+(i+1)%n
			indices.append_array(PackedInt32Array([a,b,a+n,b,b+n,a+n]))
	var midpoint:=verts.size()
	for index in [0,end]:
		verts.append(Vector3(0.,contours[index][1],(contours[index][2]+contours[index][3])*.5))
		normals.append(Vector3.DOWN if index==0 else Vector3.UP)
		uv.append(Vector2.ZERO)
	for i in n:
		var j:=(i+1)%n
		indices.append_array(PackedInt32Array([midpoint,j,i,midpoint+1,n*end+i,n*end+j]))
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	g.append_mesh(key,mesh)

func _make_car(crossover:bool)->ArrayMesh:
	var g:=Geo.new(_assets)
	# 2.75 m wheelbase, 4.68 m overall. Two cabin profiles use the same running gear.
	_loft(g,"paint",[
		[.819,.203,-2.232,2.192,.298],[.867,.275,-2.327,2.272,.324],
		[.899,.481,-2.356,2.324,.326],[.911,.642,-2.343,2.322,.291],
		[.915,.728,-2.322,2.316,.269],[.899,.863,-2.273,2.301,.274],
		[.851,.933,-2.124,2.21,.251],[.797,.969,-1.247,1.889,.225]],true)
	var top:=1.594 if crossover else 1.421
	var tail:=1.436 if crossover else .845
	_loft(g,"glass",[
		[.834,.917,-1.268,1.893,.183],[.811,1.002,-1.141,1.804,.178],
		[.731,top-.064,-.532,tail+.208,.191],[.666,top+.012,-.379,tail,.192]])
	_loft(g,"paint",[
		[.666,top-.012,-.427,tail+.036,.187],[.653,top+.022,-.415,tail+.021,.177],
		[.573,top+.054,-.301,tail-.093,.18],[.42,top+.066,-.169,tail-.228,.15]])
	g.box("edge",Vector3(1.369,.11,4.083),Vector3(0.,.254,0.))
	for s:float in SIGNS:
		for end:float in SIGNS:
			g.cyl_between("edge",Vector3(s*.441,RADIUS,end*AXLE),Vector3(s*.686,RADIUS,end*AXLE),.383,28)
			for i in 18:
				var a:=i*PI/18.
				var b:=(i+1)*PI/18.
				var u:=Vector3(.881*s,RADIUS+.387*sin(a),end*AXLE+.381*cos(a))
				var v:=Vector3(.881*s,RADIUS+.387*sin(b),end*AXLE+.381*cos(b))
				g.cyl_between("edge",u,v,.022,7)
				g.cyl_between("paint",u+Vector3.UP*.028,v+Vector3.UP*.028,.017,7)
			
		# Side sill, character line, shut lines, pillars, window surrounds.
		g.box("edge",Vector3(.157,.194,2.012),Vector3(s*.824,.271,0.))
		g.box("chrome",Vector3(.019,.019,1.829),Vector3(s*.901,.249,0.))
		g.cyl_between("rim",Vector3(s*.911,.757,-1.773),Vector3(s*.911,.812,1.851),.004,5)
		g.cyl_between("chrome",Vector3(s*.849,.957,-1.097),Vector3(s*.847,.957,1.624),.015,7)
		_pillars(g,s,top,tail)
		g.cyl_between("paint",Vector3(s*.675,top-.003,-.239),Vector3(s*.675,top-.003,tail-.137),.024,7)
		for z in [.021,1.213]:
			g.blob("edge",Vector3(s*.9,.837,z),Vector3(.019,.036,.116),12,6)
			g.blob("chrome",Vector3(s*.917,.842,z),Vector3(.024,.023,.096),12,5)
		# Mirror on a swept stem.
		g.cyl_between("edge",Vector3(s*.816,.969,-.873),Vector3(s*1.009,1.037,-.786),.033)
		g.blob("paint",Vector3(s*.992,1.067,-.794),Vector3(.136,.071,.071),14,7)
		g.blob("chrome",Vector3(s*.995,1.066,-.749),Vector3(.113,.054,.021),12,6)
		g.blob("marker",Vector3(s*1.068,1.069,-.845),Vector3(.048,.011,.014),9,4)
		if crossover:
			g.cyl_between("rim",Vector3(s*.568,top+.112,-.195),Vector3(s*.568,top+.112,tail-.139),.031,7)
			for z in [-.191,tail-.146]:
				g.cyl_between("edge",Vector3(s*.568,top+.017,z),Vector3(s*.568,top+.113,z),.043,7)
		# LED housings sweep around the bumper corners.
		_front_lamp(g,s)
		g.box("edge",Vector3(.214,.197,.08),Vector3(s*.692,.407,-2.292),-s*.291)
		g.box("chrome",Vector3(.179,.023,.021),Vector3(s*.692,.34,-2.339),-s*.291)
		g.blob("tail",Vector3(s*.637,.805,2.263),Vector3(.239,.082,.064),14,6)
		g.box("tail",Vector3(.398,.065,.068),Vector3(s*.51,.803,2.304),s*.082)
		g.box("tail",Vector3(.213,.031,.042),Vector3(s*.61,.34,2.272),s*.136)
	# Recessed lower intake, bumper lips, centre plate and connecting rear light bar.
	g.box("edge",Vector3(1.039,.262,.06),Vector3(0.,.405,-2.342))
	for j in 5:
		g.box("trim",Vector3(.976+j*.019,.023,.036),Vector3(0.,.308+j*.048,-2.375))
	g.box("chrome",Vector3(.764,.022,.025),Vector3(0.,.758,-2.325))
	g.blob("edge",Vector3(0.,.751,-2.339),Vector3(.081,.041,.014),14,6)
	g.blob("chrome",Vector3(0.,.751,-2.347),Vector3(.059,.024,.009),14,6)
	g.box("tail",Vector3(1.374,.026,.014),Vector3(0.,.833,2.316))
	g.box("chrome",Vector3(1.185,.014,.028),Vector3(0.,.752,2.329))
	g.box("edge",Vector3(1.417,.073,.058),Vector3(0.,.233,2.249))
	for end in SIGNS:
		var z:float=-2.397 if end<0. else 2.346
		g.box("edge",Vector3(.511,.179,.037),Vector3(0.,.563,z))
		g.box("tag",Vector3(.472,.147,.019),Vector3(0.,.563,z+end*.024))
		_tag(g,end,z)
	if crossover:
		g.box("paint",Vector3(1.317,.052,.119),Vector3(0.,top+.02,tail+.069))
	return g.to_mesh()

func _tag(g:Geo,side:float,frame_z:float)->void:
	for x in [-.197,.197]:
		g.cyl_between("chrome",Vector3(x,.621,frame_z+side*.035),Vector3(x,.621,frame_z+side*.04),.006,6)

# A strip follows each pressed body section. Unlike a freestanding trim tube,
# the lower edge meets the belt line and the upper edge meets the roof seam.
func _panel(g:Geo,side:float,mat:String,rows:Array)->void:
	for i in range(1,rows.size()):
		var p:Vector4=rows[i-1]
		var q:Vector4=rows[i]
		var a:=Vector3(p.x*side,p.y,p.z)
		var b:=Vector3(p.x*side,p.y,p.w)
		var c:=Vector3(q.x*side,q.y,q.w)
		var d:=Vector3(q.x*side,q.y,q.z)
		if side>0:g.quad(mat,a,b,c,d)
		else:g.quad(mat,d,c,b,a)

func _pillars(g:Geo,s:float,top:float,tail:float)->void:
	_panel(g,s,"paint",[
		Vector4(.841,.938,-1.115,-.961),Vector4(.822,1.003,-1.016,-.872),
		Vector4(.739,top-.064,-.405,-.286),Vector4(.689,top+.001,-.272,-.182)])
	_panel(g,s,"paint",[
		Vector4(.841,.938,1.368,1.721),Vector4(.822,1.003,1.314,1.666),
		Vector4(.739,top-.064,tail-.206,tail+.062),Vector4(.689,top+.001,tail-.327,tail-.11)])
	_panel(g,s,"edge",[
		Vector4(.84,.942,.099,.233),Vector4(.819,1.003,.111,.235),
		Vector4(.738,top-.064,.164,.246),Vector4(.69,top+.001,.17,.253)])
	_panel(g,s,"trim",[
		Vector4(.845,.945,.159,.169),Vector4(.823,1.003,.167,.178),
		Vector4(.742,top-.064,.203,.211),Vector4(.694,top+.001,.205,.213)])
	for z:float in [-.91,.191,.927]:
		_panel(g,s,"trim",[
			Vector4(.891,.366,z-.003,z+.004),Vector4(.903,.482,z-.004,z+.004),
			Vector4(.915,.643,z-.004,z+.004),Vector4(.919,.729,z-.003,z+.004),
			Vector4(.903,.863,z-.004,z+.003),Vector4(.854,.934,z-.003,z+.003)])

func _front_lamp(g:Geo,s:float)->void:
	var stations:=[
		Vector3(.274,.671,-2.339),Vector3(.36,.671,-2.34),Vector3(.483,.663,-2.342),
		Vector3(.611,.666,-2.342),Vector3(.704,.695,-2.332),Vector3(.797,.741,-2.284),Vector3(.859,.786,-2.207)]
	var lens:=[.062,.094,.112,.127,.111,.072,.019]
	for j in range(1,stations.size()):
		var a:Vector3=stations[j-1]
		var b:Vector3=stations[j]
		var c:Vector3=b+Vector3.UP*lens[j]
		var d:Vector3=a+Vector3.UP*lens[j-1]
		a.x*=s
		b.x*=s
		c.x*=s
		d.x*=s
		if s>0.:g.quad("edge",a,b,c,d)
		else:g.quad("edge",a,d,c,b)
		g.cyl_between("day",c+Vector3.FORWARD*.007,d+Vector3.FORWARD*.007,.012,7)
		g.cyl_between("rim",a+Vector3.FORWARD*.006,b+Vector3.FORWARD*.006,.008,6)
	for j in 3:
		var x:=.398+j*.092
		g.cyl_between("reflector",Vector3(s*x,.719,-2.337),Vector3(s*x,.719,-2.353),.031,10)
		g.cyl_between("day",Vector3(s*x,.719,-2.351),Vector3(s*x,.719,-2.355),.019,10)
