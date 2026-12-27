extends Node3D
const Electric=preload("res://scripts/electric.gd")
const U=Vector3.UP
var w
var moped:=Electric.new()
var chasing:=false
var deployed:=false
var last:=Vector3.INF
var heading:=.0
var previous:=.0
var started:=false
var look:=Vector3.FORWARD
var lens:=0.
var parked:=Vector3.INF
var parked_look:=0.
var throttle:=0.
func build(world):
	w=world
	add_child(moped)
	moped.setup(w)
	moped.stow()
	moped.muted=w.silent or w.testing
func swap():
	chasing=not chasing
	moped.set_view_mode(chasing)
	w.pitch=-.164 if chasing else -.13
	w.cam.reset_physics_interpolation()
	w.message("跟车视角" if chasing else "第一人称骑行")
func _mount():
	deployed=true
	heading=w.yaw
	last=w.player.position
	previous=.0
	parked=Vector3.INF
	moped.mount(chasing)
	lens=-.154
	w.pitch=-.117
func _down():
	deployed=false
	if w.guide or w.active or last.distance_squared_to(w.player.position)>9. or last.y<.4:
		moped.stow()
		parked=Vector3.INF
		return
	var side:=Basis(U,heading).x
	var from:Vector3=w.player.position+U*.64
	var dx:=side*.917
	var test:=_hit(from,from+dx)
	if test:dx*=-1.
	test=_hit(from+dx,from+dx-U*1.49)
	if test and absf(test.position.y-w.player.position.y)<.348:
		parked=test.position
		parked_look=heading
		moped.park(parked,heading)
	else:
		moped.stow()
		parked=Vector3.INF
func _hit(a:Vector3,b:Vector3)->Dictionary:
	var ray:=PhysicsRayQueryParameters3D.create(a,b,1,[w.player.get_rid()])
	return w.get_world_3d().direct_space_state.intersect_ray(ray)
func hint(p:Vector3)->String:
	return "骑上电动车" if not w.riding and p.distance_squared_to(parked)<4.23 else ""
func interact(_p:Vector3)->String:
	w.bike()
	if w.riding:w.yaw=parked_look
	return ""
func step(dt:float):
	if not w.riding:
		if deployed:_down()
		if parked!=Vector3.INF and parked.distance_squared_to(w.player.position)>289.:
			parked=Vector3.INF
			moped.stow()
		return
	if not deployed:_mount()
	var foot:Vector3=w.player.position
	var velocity:Vector3=w.player.velocity
	var delta:=foot-last
	var v:=Vector2(velocity.x,velocity.z).length()
	var rev:bool=not w.testing and Input.is_physical_key_pressed(KEY_S) and not Input.is_physical_key_pressed(KEY_W)
	var d:=.0
	if v>.046:d=atan2(-velocity.x,-velocity.z)+(PI if rev else .0)
	else:d=w.yaw
	var steer:=clampf(angle_difference(heading,d)*-.92,-1.,1.)
	heading=lerp_angle(heading,d,1.-exp(-17.*dt))
	rotation.y=heading
	position=foot
	var grade:=.0
	if w.player.is_on_floor():
		var plane:Vector3=w.player.get_floor_normal()
		grade=asin(clampf(plane.dot(basis.z),-.612,.612))
	var speed:=v*(-1. if rev else 1.)
	var fast:bool=w.wheel>11.51
	var braking:bool=w.brake or v<previous-dt*3.1
	moped.drive(dt,delta.length()*signf(speed),speed,steer,braking,fast,grade,.031)
	if moped.muted!=bool(w.silent or w.testing):moped.muted=w.silent or w.testing
	moped.update_sound(dt,v,v>previous-.04 and not braking)
	last=foot
	previous=v
func camera()->Transform3D:
	var p:Vector3=w.player.position
	var angle:float=w.yaw
	var r:=Basis.from_euler(Vector3(w.pitch,angle,-moped.rotation.z*.127))
	var eye:=p+U*1.529+basis.z*.249
	if not chasing:return Transform3D(r,eye)
	var pivot:=p+U*1.39
	var anchor:=pivot+r.z*4.56+U*.83
	var hit:=_hit(pivot,anchor)
	if hit:anchor=hit.position+hit.normal*.166
	var forward:Vector3=(pivot-r.z*1.02-anchor).normalized()
	return Transform3D(Basis.looking_at(forward),anchor)
