class_name PlayerController
extends CharacterBody3D
## 第一人称漫游控制器：鼠标视角、WASD / 方向键行走、Shift 奔跑、Space 跳跃、重力与碰撞。

const WALK_SPEED := 2.5
const RUN_SPEED := 6.5
const ACCEL_GROUND := 11.0
const ACCEL_AIR := 2.4
const JUMP_SPEED := 5.4
const GRAVITY := 17.0
const EYE_HEIGHT := 1.62
const MOUSE_SENS := 0.0021
const PITCH_LIMIT := 1.45
const BASE_FOV := 61.0
const RUN_FOV := 66.0

var head: Node3D
var camera: Camera3D
var yaw := 0.0
var pitch := 0.0
var frozen := false
# automated walk test: (x = strafe, y = forward) in local space, used only by --selftest
var north
var west
var western_tour:=false
var touring:=false
var wall_guide:=preload("res://scripts/wall_guide.gd").new()
var route_index:=0
var reverse_route:=false
var _stalled:=0.
var test_boost:=false
signal tour_ended(complete:bool)
var use_test_drive := false
var test_drive := Vector2.ZERO
var _bob_phase := 0.0
var _bob_amp := 0.0
var _fov_now := BASE_FOV
var flying:=false
var balcony:=false
var trail_boost:=1.
var _home:Vector3
var _heading:Vector2
var zoom:=1.

const Hill=preload("res://scripts/baiwang.gd")
var guided:=false
var hike:=PackedVector2Array()
var leg:=0
var glance:=0.
var branch:=0
var remaining:=PackedFloat32Array()
signal arrived

const Moped=preload("res://scripts/ebike.gd")
const RIDE_SPEED:=10.5
const BOOST_SPEED:=16.5
const REVERSE_SPEED:=2.35
var riding:=false
var bike_speed:=0.
var bike_third_person:=false
var bike:Moped
var _bike_look:=0.
var _bike_straighten:=0.
var _bike_steering:=0.
var _bike_follow_distance:=3.53
var _bike_near_cam:=false
var _bike_slope:=0.
var _bike_body:Array[CollisionShape3D]=[]
var _cam_shape:=SphereShape3D.new()
var _parking_shape:=BoxShape3D.new()

func setup_bike(mats:Mats)->void:
	if bike:return
	bike=Moped.new()
	add_child(bike)
	bike.setup(mats)
	# Keep the rider's swept capsule and extend both ends to the wheelbase.
	# The wheel colliders sit above kerbs, so steep ground does not stop motion.
	for z:float in [-.566,.566]:
		var wheel:=CollisionShape3D.new()
		wheel.shape=SphereShape3D.new()
		wheel.shape.radius=.21
		wheel.position=Vector3(0,.528,z)
		wheel.disabled=true
		add_child(wheel)
		_bike_body.append(wheel)
	_cam_shape.radius=.152
	_parking_shape.size=Vector3(.78,1.26,1.82)

func _map_limit()->void:
	var lo:=CampusWorld.MAP_RECT.position+Vector2(9.,7.)
	var hi:=CampusWorld.MAP_RECT.end-Vector2(7.,8.)
	position.x=clampf(position.x,lo.x,hi.x)
	position.z=clampf(position.z,lo.y,hi.y)

func _ride_ray(a:Vector3,b:Vector3)->Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

# Test both sides. No room beside a wall or a steep verge means we stow it.
func _park_moped()->void:
	var state:=get_world_3d().direct_space_state
	for side:float in [1.,-1.]:
		var loc:=global_position+global_basis.x*side*1.02
		var foot:=_ride_ray(loc+Vector3.UP*.37,loc-Vector3.UP*.39)
		if foot.is_empty() or foot.normal.y<.976:continue
		loc=foot.position
		var query:=PhysicsShapeQueryParameters3D.new()
		query.shape=_parking_shape
		query.transform=Transform3D(global_basis,loc+Vector3.UP*.783)
		query.collision_mask=1
		if not state.intersect_shape(query,1).is_empty():continue
		if not _ride_ray(global_position+Vector3.UP*.55,loc+Vector3.UP*.55).is_empty():continue
		bike.park(loc+Vector3.UP*.046,yaw)
		return
	bike.stow()

func _exit_bike(park:=false)->void:
	wall_guide.cancel()
	touring=false
	if not riding:
		if bike and not park and bike.parked:bike.stow()
		return
	riding=false
	for wheel in _bike_body:wheel.disabled=true
	if park and is_on_floor():_park_moped()
	else:bike.stow()
	bike_speed=0.
	velocity=Vector3.ZERO
	floor_snap_length=.4
	zoom=1.
	camera.position=Vector3.ZERO
	camera.rotation=Vector3.ZERO
	camera.near=.08
	camera.fov=BASE_FOV
	_fov_now=BASE_FOV
	head.position=Vector3.UP*EYE_HEIGHT
	head.rotation=Vector3.ZERO
	yaw+=_bike_look
	pitch=clampf(pitch,-.37,.25)
	_apply_look()
	_bob_amp=0.
	_bob_phase=0.
	reset_physics_interpolation()

func toggle_bike()->void:
	wall_guide.cancel()
	if riding:
		_exit_bike(true)
		return
	if not bike:return
	if flying:toggle_flight()
	if balcony:toggle_balcony()
	guided=false
	riding=true
	bike_speed=0.
	_bike_look=0.
	_bike_straighten=0.
	_bike_steering=0.
	_bike_slope=0.
	velocity=Vector3.ZERO
	floor_snap_length=.51
	for wheel in _bike_body:wheel.disabled=false
	bike.mount(bike_third_person)
	_reset_ride_view()

func _reset_ride_view()->void:
	zoom=1.
	_bike_look=0.
	_bike_near_cam=false
	_bike_follow_distance=3.53
	pitch=-.206 if bike_third_person else -.178
	camera.near=.056
	head.position=Vector3(0.,1.21,0.) if bike_third_person else Vector3(0.,1.51,.135)
	head.rotation=Vector3(pitch,0.,0.)
	camera.position=Vector3(0.,0.,_bike_follow_distance if bike_third_person else 0.)
	camera.fov=58. if bike_third_person else 68.
	bike.set_view_mode(bike_third_person)
	reset_physics_interpolation()

func toggle_bike_camera()->void:
	if not riding:return
	bike_third_person=not bike_third_person
	_reset_ride_view()

func _ride_view(dt:float)->void:
	var speed_ratio:=clampf(absf(bike_speed)/BOOST_SPEED,0.,1.)
	_bike_straighten-=dt
	if absf(bike_speed)>1. and _bike_straighten<=0.:
		_bike_look=lerp_angle(_bike_look,0.,1.-exp(-dt*3.4))
	var fov:=(58. if bike_third_person else 68.)+speed_ratio*3.7
	camera.fov=lerpf(camera.fov,fov/zoom,1.-exp(-8.*dt))
	if not bike_third_person:
		# Move the eye with the same wheel slope as the dash, without bobbing.
		head.position=Vector3(0,1.51,.135).rotated(Vector3.RIGHT,bike.rotation.x)+Vector3.UP*bike.position.y
		head.rotation=Vector3(pitch+bike.rotation.x,_bike_look,bike.rotation.z*.11)
		return
	head.position=Vector3(0,1.21,.0)
	head.rotation=Vector3(pitch+_bike_slope*.75,_bike_look,0.)
	var desired:=3.53+.53*speed_ratio
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=_cam_shape
	q.transform=Transform3D(Basis.IDENTITY,head.global_position)
	q.motion=head.global_basis.z*desired
	q.collision_mask=1
	var fractions:=get_world_3d().direct_space_state.cast_motion(q)
	if not fractions.is_empty():desired=maxf(0.,fractions[0]*desired-.09)
	_bike_follow_distance=minf(desired,lerpf(_bike_follow_distance,desired,1.-exp(-6.*dt)))
	# In narrow passages bring the camera inside the helmet instead of looking
	# through a wall. Hysteresis avoids alternating views at a doorway.
	var near:=_bike_follow_distance<(.91 if _bike_near_cam else .71)
	if near!=_bike_near_cam:
		_bike_near_cam=near
		bike.set_view_mode(not near)
	if near:
		head.position=Vector3(0,1.504,.118)
		camera.position=Vector3.ZERO
	else:camera.position=Vector3(0.,0.,_bike_follow_distance)

func begin_tour(reverse:bool=false)->bool:
	if not riding:return false
	var p:=Vector2(position.x,position.z)
	western_tour=west!=null and west.AREA.grow(10.).has_point(p) and west.trail(p)<8.
	if not western_tour and (not north or position.z> -2609.):return false
	var track=west if western_tour else north
	route_index=track.nearest_index(p)
	if track.road[route_index].distance_to(p)>(5.4 if western_tour else 8.6):return false
	reverse_route=reverse
	var step:=-1 if reverse else 1
	if route_index+step*9<0 or route_index+step*9>=track.road.size():return false
	var dif:Vector2=track.road[route_index+step*5]-track.road[route_index]
	yaw=atan2(-dif.x,-dif.y)
	rotation.y=yaw
	bike_speed=0.
	velocity=Vector3.ZERO
	_bike_steering=0.
	touring=true
	_stalled=0.
	return true

func _autopilot(dt:float,fast:bool)->Vector2:
	var direction:=-1 if reverse_route else 1
	var pos:=Vector2(position.x,position.z)
	var road:PackedVector2Array=west.road if western_tour else north.road
	var best:=INF
	var idx:=route_index
	for j in range(maxi(0,idx-3),mini(road.size(),idx+4)):
		var d:=pos.distance_squared_to(road[j])
		if d<best:
			best=d
			route_index=j
	var ended:=route_index<=4 if reverse_route else route_index>=road.size()-5
	if bike_speed<.75:_stalled+=dt
	else:_stalled=0.
	if ended or _stalled>2.5 or best>138.:
		touring=false
		bike_speed=0.
		tour_ended.emit(ended)
		return Vector2.ZERO
	var start:=road[route_index]
	var ahead:=clampi(route_index+direction*8,0,road.size()-1)
	var long_range:=clampi(route_index+direction*24,0,road.size()-1)
	var axis:=(road[ahead]-start).normalized()
	var bend:=absf(axis.angle_to(road[long_range]-start))
	var aim:=clampi(route_index+direction*roundi(4.+maxf(bike_speed,0.)*.244),0,road.size()-1)
	var target:=road[aim]-axis.orthogonal()*(.52 if western_tour else 1.95)
	var angle:=Vector2(-sin(yaw),-cos(yaw)).angle_to(target-pos)
	var steer:=clampf(angle*3.5,-1.,1.)
	var speed:=(BOOST_SPEED if fast else RIDE_SPEED)
	var limit:=lerpf(speed,5.65,smoothstep(.082,.46,bend))
	if absf(angle)>.37:limit=minf(5.1,limit)
	if (road.size()-1-route_index if direction>0 else route_index)<19:limit=3.
	if bike_speed>limit+.05:bike_speed=move_toward(bike_speed,limit,dt*3.5)
	return Vector2(steer,limit/speed)

func _ride_step(dt:float,captured:bool,ix:float,throttle:float)->void:
	var brake:=not captured or (not use_test_drive and Input.is_key_pressed(KEY_SPACE))
	var boost:=captured and ((use_test_drive and test_boost) or (not use_test_drive and Input.is_key_pressed(KEY_SHIFT)))
	if touring and captured:
		if brake or ix!=0. or throttle!=0.:touring=false
		else:
			var control:=_autopilot(dt,boost)
			ix=control.x
			throttle=control.y
	throttle=clampf(throttle,-1.,1.)
	ix=clampf(ix,-1.,1.)
	var goal:=throttle*((BOOST_SPEED if boost else RIDE_SPEED) if throttle>0. else REVERSE_SPEED)
	var opposite:=throttle*bike_speed<-.02
	var decel:=absf(goal)<absf(bike_speed)
	var acceleration:=4.3 if boost else 3.68
	if opposite:acceleration=8.5
	elif decel:acceleration=1.82
	elif throttle<0.:acceleration=2.2
	if brake:
		goal=0.
		acceleration=12.3
	elif not is_on_floor():acceleration=.41
	if not captured:bike_speed=0.
	bike_speed=move_toward(bike_speed,goal,dt*acceleration)
	var steer:=ix if captured else 0.
	_bike_steering=lerpf(_bike_steering,steer,1.-exp(-dt*9.6))
	# Bicycle model. Low-speed steering is tighter than at cruising speed.
	var v:=absf(bike_speed)
	var angular:=minf(v*.64,lerpf(1.92,.81,smoothstep(2.,BOOST_SPEED,v)))
	yaw-=_bike_steering*angular*signf(bike_speed)*dt
	rotation.y=yaw
	var forward:=-global_basis.z
	velocity.x=forward.x*bike_speed
	velocity.z=forward.z*bike_speed
	var start:=global_position
	move_and_slide()
	_map_limit()
	var distance:=(global_position-start).dot(forward)
	if absf(distance)<v*dt*.65 and v>.07:
		bike_speed=clampf(distance/maxf(dt,.0001),-v,v)
	# Sample each axle for smooth incline changes. Ignore abrupt ledges and
	# roof hits, which must be resolved by the actual collision shapes.
	var offset:=.046
	if is_on_floor():
		var a:=global_position+forward*.558
		var b:=global_position-forward*.556
		var f:=_ride_ray(a+Vector3.UP*.45,a-Vector3.UP*.58)
		var r:=_ride_ray(b+Vector3.UP*.45,b-Vector3.UP*.58)
		if not f.is_empty() and not r.is_empty() and f.normal.y>.66 and r.normal.y>.66:
			var rise:float=f.position.y-r.position.y
			_bike_slope=clampf(atan2(rise,1.114),-.684,.684)
			var elevation:float=(f.position.y+r.position.y)*.5-global_position.y
			offset=clampf(elevation+(.018 if global_position.y>.086 else .046),-.042,.115)
		else:
			_bike_slope=0.
	else:_bike_slope=move_toward(_bike_slope,0.,dt*1.9)
	bike.drive(dt,distance,bike_speed,_bike_steering,brake or opposite,boost,_bike_slope,offset)
	if captured and not use_test_drive and camera.current:bike.update_sound(dt,absf(bike_speed),not brake and not opposite and throttle!=0.)
	else:bike.silence()
	_ride_view(dt)




func west_hike(reverse:bool)->bool:
	if not west or flying:return false
	var p:=Vector2(position.x,position.z)
	if north and north.VALLEY.has_point(p):
		var route_ne:PackedVector2Array=north.alpine if p.x< -2000. else north.valley
		var nearest:=-1
		var best:=5.4*5.4
		for i in route_ne.size():
			var d:=p.distance_squared_to(route_ne[i])
			if d<best:
				best=d
				nearest=i
		if nearest<0 or (reverse and nearest<2) or (not reverse and nearest>route_ne.size()-3):return false
		_exit_bike()
		hike=route_ne.duplicate()
		if reverse:
			hike.reverse()
			nearest=hike.size()-1-nearest
		branch=(8 if p.x< -2000. else 6)+int(reverse)
		return _follow(nearest)
	if north and north.ridge_distance(p)<4.:
		var nearest:=-1
		var found:=4.25
		for index in north.ridge.size():
			var step:=p.distance_to(north.ridge[index])
			if step<found:
				found=step
				nearest=index
		if nearest<0:return false
		if (reverse and nearest<2) or (not reverse and nearest>north.ridge.size()-3):return false
		_exit_bike()
		hike=north.ridge.duplicate()
		if reverse:
			hike.reverse()
			nearest=hike.size()-1-nearest
		branch=5 if reverse else 4
		return _follow(nearest)
	if not west.AREA.grow(7.).has_point(p) or west.trail(p)>6.5:return false
	var start:int=west.nearest_index(p)
	if p.distance_to(west.road[start])>5.35:return false
	if (start<2 and reverse) or (not reverse and start>west.road.size()-3):return false
	_exit_bike()
	hike=west.road.duplicate()
	if reverse:
		hike.reverse()
		start=hike.size()-1-start
	branch=3 if reverse else 2
	return _follow(start)

func begin_hike(paths:Array,prefer:int)->bool:
	if flying or paths.size()!=2 or position.y>109.75:return false
	var loc:=Vector2(position.x,position.z)
	var best:=17.
	var choice:=-1
	var start:=0
	for side in [prefer,1-prefer]:
		var pts:PackedVector2Array=paths[side]
		for j in pts.size():
			var d:=loc.distance_to(pts[j])
			if d<best-.16:
				best=d
				choice=side
				start=j
	if choice<0 or (best>4.5 and loc.distance_to(Vector2(-1168,90))>17.):return false
	_exit_bike()
	hike=paths[choice]
	branch=choice
	return _follow(start)

func _follow(start:int)->bool:
	leg=start
	remaining.resize(hike.size())
	remaining[hike.size()-1]=0.
	for i in range(hike.size()-2,-1,-1):
		remaining[i]=remaining[i+1]+hike[i].distance_to(hike[i+1])
	glance=0.
	guided=true
	return true

func _guide(dt:float)->Vector3:
	var loc:=Vector2(position.x,position.z)
	while leg<hike.size() and loc.distance_to(hike[leg])<.89:leg+=1
	if leg>=hike.size():
		guided=false
		arrived.emit()
		return Vector3.ZERO
	var goal:=hike[mini(leg+2,hike.size()-1)]
	var view:=goal-loc
	glance-=dt
	if glance<=0.:
		var target_y:float=north.height(goal.x,goal.y) if branch>=4 else west.height(goal.x,goal.y) if branch>=2 else Hill.height(goal.x,goal.y)
		var slope:=atan2(target_y-position.y,maxf(1.,view.length()))
		yaw=lerp_angle(yaw,atan2(-view.x,-view.y),1.-exp(-dt*3.8))
		pitch=lerpf(pitch,clampf(slope-.028,-.22,.31),1.-exp(-dt*2.3))
		_apply_look()
	return Vector3(hike[leg].x-loc.x,0.,hike[leg].y-loc.y).normalized()

func on_summit()->bool:
	return not flying and position.y>=109.6 and Vector2(position.x,position.z).distance_to(Vector2(-1550.,-95.))<22.5

func toggle_balcony()->void:
	_exit_bike()
	guided=false
	velocity=Vector3.ZERO
	zoom=1.
	head.position=Vector3.UP*EYE_HEIGHT
	if balcony:
		balcony=false
		position=_home
		yaw=_heading.x
		pitch=_heading.y
		_apply_look()
		_fov_now=BASE_FOV
		camera.fov=BASE_FOV
	elif on_summit():
		balcony=true
		_home=position
		_heading=Vector2(yaw,pitch)
		place_free(Vector3(-1551.99,120.665,-102.74),Vector3(-720.,12.,-145.),42.)
	reset_physics_interpolation()

func toggle_flight()->void:
	wall_guide.cancel()
	_exit_bike()
	if balcony:toggle_balcony()
	guided=false
	flying=not flying
	velocity=Vector3.ZERO
	head.position=Vector3.UP*EYE_HEIGHT
	if flying:
		_home=position
		_heading=Vector2(yaw,pitch)
		position.y+=4.
	else:
		position=_home
		yaw=_heading.x
		pitch=_heading.y
		_apply_look()
	zoom=1.



func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_stop_on_slope = true
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.4
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.78
	var cs := CollisionShape3D.new()
	cs.name = "Body"
	cs.shape = cap
	cs.position = Vector3(0.0, 0.89, 0.0)
	add_child(cs)
	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.0, EYE_HEIGHT, 0.0)
	add_child(head)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = BASE_FOV
	camera.near = 0.08
	camera.far = 5200.0
	camera.current = true
	head.add_child(camera)


func _unhandled_input(event: InputEvent) -> void:
	if frozen:
		return
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=minf(3.,zoom*1.17)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=maxf(1.,zoom/1.17)
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm: InputEventMouseMotion = event
		if riding:
			_bike_straighten=1.74
			var span:=PI if bike_third_person else 1.48
			_bike_look=clampf(_bike_look-mm.relative.x*MOUSE_SENS/zoom,-span,span)
			pitch=clampf(pitch-mm.relative.y*MOUSE_SENS/zoom,-1.12,.68)
			return
		if (guided or wall_guide.active) and mm.relative.length()>1.:glance=3.2
		yaw -= mm.relative.x * MOUSE_SENS/zoom
		pitch = clampf(pitch - mm.relative.y * MOUSE_SENS/zoom, -PITCH_LIMIT, PITCH_LIMIT)
		_apply_look()


func _apply_look() -> void:
	rotation.y = yaw
	if head != null:
		head.rotation.x = pitch


func _physics_process(delta: float) -> void:
	if riding:
		bike.visible=camera.current
		if frozen or not camera.current:bike.silence()
	elif bike and bike.parked:
		bike.visible=camera.current and bike.global_position.distance_squared_to(global_position)<6400.
	if frozen:
		return
	if balcony:
		camera.fov=lerpf(camera.fov,42./zoom,1.-exp(-8.*delta))
		return
	var captured := (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED) or use_test_drive
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	var ix := 0.0
	var iz := 0.0
	if use_test_drive:
		ix = test_drive.x
		iz = -test_drive.y
	elif captured:
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			iz -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			iz += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			ix -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			ix += 1.0
		if not riding and Input.is_key_pressed(KEY_SPACE) and is_on_floor():
			velocity.y = JUMP_SPEED

	if riding:
		_ride_step(delta,captured,ix,-iz)
		return
	if flying:
		var fly:=Vector3(ix,float(Input.is_key_pressed(KEY_SPACE))-float(Input.is_key_pressed(KEY_CTRL)) if captured else 0.,iz)
		var speed_f:=110. if Input.is_key_pressed(KEY_SHIFT) else 22.
		velocity=velocity.lerp(fly.normalized().rotated(Vector3.UP,yaw)*speed_f,1.-exp(-6.*delta))
		position+=velocity*delta
		_map_limit()
		position.y=clampf(position.y,.22,590.)
		if west and west.AREA.has_point(Vector2(position.x,position.z)):position.y=maxf(position.y,west.height(position.x,position.z)+.58)
		if position.z< -2620. and north:position.y=maxf(position.y,north.height(position.x,position.z)+.63)
		if position.x< -1146. and position.z> -385.:position.y=maxf(position.y,Hill.height(position.x,position.z)+.25)
		camera.fov=lerpf(camera.fov,BASE_FOV/zoom,1.-exp(-8.*delta))
		return
	var running := captured and (Input.is_key_pressed(KEY_SHIFT)) and (ix != 0.0 or iz != 0.0)
	var dir := Vector3(ix, 0.0, iz)
	if dir.length_squared() > 0.0:
		dir = dir.normalized().rotated(Vector3.UP, rotation.y)
	if wall_guide.active and captured:
		if ix!=0. or iz!=0. or (not use_test_drive and Input.is_key_pressed(KEY_SPACE)):
			wall_guide.cancel()
		else:
			dir=wall_guide.step(self,delta)
			running=not use_test_drive and Input.is_key_pressed(KEY_SHIFT)
	elif guided and captured:
		if ix!=0. or iz!=0. or (not use_test_drive and Input.is_key_pressed(KEY_SPACE)):guided=false
		else:
			dir=_guide(delta)
			running=not use_test_drive and Input.is_key_pressed(KEY_SHIFT)
	var speed := 5.2 if use_test_drive else (RUN_SPEED*trail_boost if running else WALK_SPEED)
	var target := dir * speed
	var accel := ACCEL_GROUND if is_on_floor() else ACCEL_AIR
	var k := 1.0 - exp(-accel * delta)
	velocity.x = lerpf(velocity.x, target.x, k)
	velocity.z = lerpf(velocity.z, target.z, k)

	move_and_slide()
	_map_limit()

	# —— 轻微的步行起伏与奔跑视野 ——
	var hspeed := Vector2(velocity.x, velocity.z).length()
	var bob_target := 0.0
	if is_on_floor() and hspeed > 0.6:
		bob_target = clampf(hspeed / WALK_SPEED, 0.0, 1.5)
		_bob_phase += delta * (7.0 + 3.2 * bob_target)
	_bob_amp = lerpf(_bob_amp, bob_target, 1.0 - exp(-9.0 * delta))
	if head != null:
		head.position.y = EYE_HEIGHT + sin(_bob_phase * 2.0) * 0.022 * _bob_amp
		head.position.x = cos(_bob_phase) * 0.012 * _bob_amp
	var fov_target := RUN_FOV if (running and hspeed > WALK_SPEED * 1.3) else BASE_FOV
	_fov_now = lerpf(_fov_now, fov_target/zoom, 1.0 - exp(-6.0 * delta))
	if camera != null:
		camera.fov = _fov_now


## 将玩家（双脚）放到地面上的某一点，并朝向 look 目标。
func set_view(ground_pos: Vector3, look: Vector3) -> void:
	if west:west.sync(Vector2(ground_pos.x,ground_pos.z))
	_exit_bike()
	guided=false
	balcony=false
	flying=false
	zoom=1.
	global_position = ground_pos + Vector3(0.0, 0.04, 0.0)
	velocity = Vector3.ZERO
	_bob_amp = 0.0
	_bob_phase = 0.0
	if head != null:
		head.position = Vector3(0.0, EYE_HEIGHT, 0.0)
	_look_from(global_position + Vector3(0.0, EYE_HEIGHT, 0.0), look, BASE_FOV)
	reset_physics_interpolation()


## 把相机直接放到任意空间位置（用于截图巡览的空中机位），不依赖地面。
func place_free(eye_pos: Vector3, look: Vector3, fov: float = BASE_FOV) -> void:
	_exit_bike()
	global_position = eye_pos - Vector3(0.0, EYE_HEIGHT, 0.0)
	velocity = Vector3.ZERO
	_bob_amp = 0.0
	if head != null:
		head.position = Vector3(0.0, EYE_HEIGHT, 0.0)
	_look_from(eye_pos, look, fov)


func _look_from(eye_pos: Vector3, look: Vector3, fov: float) -> void:
	var d := look - eye_pos
	yaw = atan2(-d.x, -d.z)
	pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -PITCH_LIMIT, PITCH_LIMIT)
	_apply_look()
	_fov_now = fov
	if camera != null:
		camera.fov = fov
