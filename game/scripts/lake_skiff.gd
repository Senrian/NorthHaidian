extends "res://scripts/punt.gd"
## Manual sculling. Keep the on-foot body at its berth so Esc is always a safe return.
const Sites = preload("res://scripts/lake_sites.gd")
var lake
var rules:Dictionary
var at := Vector2.ZERO
var rudder := 0.
var boundary := PackedVector2Array()
var bump := false
var reverse_bump:=false
var bump_clock:=0.
var drive:=0.
var stroke_direction:=1.
var quiet:=false
var guide_pier:=-1
var hints_for:=0.

func prepare(host)->void:
	lake=host
	h=host.h
	rules=host.rules
	name="TarnSkiff"
	host.add_child(self)
	water=h.world.west.get_node("LuxueTan").water
	boat.init(h)
	_build_vessel()
	for i in 192:
		var point:=Sites.ring(i/48.)
		boundary.append(point-point.normalized()*4.)
	_moor(0)

func _moor(j:int)->void:
	pier=j
	at=Sites.local_point(j,-8.5)
	head=Sites.YAW[j]
	last_heading=head
	at_anchor=true
	speed=0.
	rudder=0.
	cycle=.63
	effort=0.
	was_wet=false
	bump=false
	bump_clock=0.
	drive=0.
	stroke_direction=1.
	splash=-10.
	_pose(0.)

func board(j:int)->String:
	if passage or h.player.riding or h.player.flying or h.seated:return ""
	_moor(j)
	quiet=false
	guide_pier=-1
	hints_for=10.
	_make_hands()
	passage=true
	skiff.show()
	var eye:=skiff.global_transform*Vector3(0,1.22,.54)
	h.sit(eye,skiff.global_transform*Vector3(0,.43,-4.7))
	h.player.camera.fov=68.
	_pose(0.)
	h.hint.hide()
	h.hud._arrive_time=0.
	return "W 起桨　 A / D 转向　 靠近灯桩按 E 上岸"

func abort()->void:
	if not passage:return
	lake.cancel()
	super.abort()

func dock()->int:
	for i in Sites.PIERS.size():
		if at.distance_to(Sites.local_point(i,-7.9)) <= rules.moorRadiusM:return i
	return -1

func land()->void:
	var j:=dock()
	if j<0:
		h.hud.show_toast("划到木台前的两根灯桩旁，再按 E 靠岸",rules.noticeSec)
		return
	h.stand()
	lake.arrive(j,true)

func _allowed(q:Vector2)->bool:
	if not Geometry2D.is_point_in_polygon(q,boundary):return false
	for i in Sites.PIERS.size():
		var local:Vector2=(q-Sites.PIERS[i]).rotated(Sites.YAW[i])
		if absf(local.x)<8.1 and absf(local.y)<7.6:return false
		if i==1 and local.distance_to(Vector2(6.6,0))<5.:return false
	# Keep clear of the two mallards at the old observation rail.
	return q.distance_to(Vector2(0,67))>5.

func _pose(dt:float)->void:
	_pose_boat(Sites.world_point(at),Vector3.FORWARD.rotated(Vector3.UP,head),Sites.ORIGIN.y,dt)

func steer(dt:float,throttle:float,turn:float,boost:bool)->void:
	# Integrate through frame spikes in small steps so we cannot skip a mooring.
	# Update the grip, camera and sounds just once for the rendered frame.
	var steps:=clampi(ceili(dt*40.),1,12)
	for i in steps:
		_advance_skiff(dt/steps,throttle,turn,boost)
	_pose(dt)

func _advance_skiff(dt:float,throttle:float,turn:float,boost:bool)->void:
	if throttle!=0.:at_anchor=false
	var goal:float=throttle*(rules.reverseMps if throttle<0. else (rules.sprintMps if boost else rules.cruiseMps))
	var braking:=at_anchor or (speed*goal<0.)
	var drag:=float(rules.accelerationMps2)
	if braking:
		drag=rules.brakeMps2
	elif throttle==0.:
		# The hull glides while the oars are feathered. Resistance grows with speed.
		drag=.29+.158*absf(speed)+.061*speed*speed+.29*absf(rudder)
	speed=move_toward(speed,goal,dt*drag)
	rudder=lerpf(rudder,turn,1.-exp(-dt*rules.rudderResponsePerSec))
	head=wrapf(head-deg_to_rad(rules.turnDegPerSec)*rudder*dt,-PI,PI)
	var stroke:=maxf(absf(speed),absf(rudder)*1.38)
	var rowing:=maxf(absf(throttle),absf(rudder))
	drive=move_toward(drive,rowing,dt*2.3)
	if throttle!=0.:stroke_direction=signf(throttle)
	var rate:float=rules.oarBaseHz+rules.oarGainPerM*stroke
	cycle=fposmod(cycle+dt*rate*drive*stroke_direction,1.)
	var shift:=Vector2(-sin(head),-cos(head))*speed*(.949+.12*drive*sin(TAU*cycle))
	if not at_anchor and h.world.weather==3:
		shift+=Vector2(.91,-.42)*rules.weatherDriftMps
	var q:=at+shift*dt
	if not _allowed(q):
		# Distinguish a reverse collision from running aground bow-first.
		reverse_bump=speed<0.
		bump_clock=1.18
		speed=0.
		at_anchor=true
	else:
		if shift.length_squared()>.04:bump_clock=0.
		at=q
	bump_clock=maxf(.0,bump_clock-dt)
	bump=bump_clock>0.
	if lake.race>=0:lake.check_gate(at,dt)

func _rowing_input()->float:
	return drive if passage else 0.

func _oar_bias()->float:
	return rudder*stroke_direction

func _process(delta:float)->void:
	if not passage:
		var eye:Vector3=h.player.camera.global_position
		var close:=false
		for i in Sites.PIERS.size():
			if eye.distance_squared_to(Sites.landing(i))<rules.boatDrawM*rules.boatDrawM:
				if pier!=i:_moor(i)
				close=true
				break
		skiff.visible=close
		if close:
			clock_s+=delta
			_pose(delta)
		return
	if lake.suspended():return
	hints_for=maxf(.0,hints_for-delta)
	clock_s+=delta
	var forward:=int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))-int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	var turn:=int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	if Input.is_key_pressed(KEY_SPACE):
		at_anchor=true
		forward=0
	steer(delta,forward,turn,Input.is_key_pressed(KEY_SHIFT))

func read_key(ev:InputEvent)->bool:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT:
		if not h.main._shot_mode:h.shoot(true)
		return true
	if not ev is InputEventKey or ev.ctrl_pressed or ev.alt_pressed:return false
	if ev.keycode in [KEY_ESCAPE,KEY_F11,KEY_F12,KEY_TAB,KEY_END,KEY_T]:return false
	if ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_SPACE:at_anchor=true
			KEY_E:land()
			KEY_M:
				# Map preview freezes the skiff and timer. Closing it keeps the seat.
				var target:=guide_pier if guide_pier>=0 else pier
				h.main.preview_stop("lake",target)
			KEY_H:
				quiet=not quiet
				hints_for=0. if quiet else 10.
			KEY_N:
				if lake.race<0:
					quiet=false
					guide_pier=guide_pier+1 if guide_pier<Sites.PIERS.size()-1 else -1
					hints_for=4.
			KEY_R:
				if lake.race>=0:lake.cancel()
				else:lake.start_water(int(ev.shift_pressed))
			KEY_C:
				h._view_angles=Vector2(-.16,head)
	return true
