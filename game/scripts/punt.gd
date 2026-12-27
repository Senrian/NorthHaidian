extends Node3D
## The trail through the islets is measured by arc length. Camera yaw can
## follow turns without erasing the rider's independent look direction.
const Pond=preload("res://scripts/yuhe_shahe.gd")
const NORTH:=Vector3(-925.74,0.,-2113.031)
const SOUTH:=Vector3(-1023.,0.,-1845.93)
const P:=[NORTH,SOUTH]
const SURFACE:=.102
const WAY:=[
	Vector2(-925.74,-2109.154),Vector2(-925.74,-2103.51),Vector2(-928.8,-2085.1),
	Vector2(-929.1,-2056.2),Vector2(-918.2,-2032.4),Vector2(-913.4,-2011.),
	Vector2(-918.3,-1986.),Vector2(-932.6,-1968.),Vector2(-953.6,-1947.55),
	Vector2(-972.5,-1928.31),Vector2(-991.3,-1908.57),Vector2(-1002.76,-1885.4),
	Vector2(-1016.3,-1869.27),Vector2(-1023.,-1857.2),Vector2(-1023.,-1849.813)]
var h
var skiff:=Node3D.new()
var boat=preload("res://scripts/punt_model.gd").new()
var path:=Curve3D.new()
var distance:=0.
var maximum:=0.
var head:=0.
var speed:=0.
var cycle:=0.
var passage:=false
var at_anchor:=false
var swift:=false
var direction:=1.
var pier:=0
var aim:=0.
var last_heading:=.0
var clock_s:=0.
var paddles:Array[Node3D]=[]
var hands:Array=[]
var effort:=0.
var clothes
var lamps:Array[OmniLight3D]=[]
var water:ShaderMaterial
var rustle:Array[AudioStreamOggVorbis]=[]
var pull:Array[AudioStreamPlayer3D]=[]
var splash:=-10.
var count:=0
var was_wet:=false
var reported:=false
var _near:=true
var _timer:=.0
var _preview:=false
var _preview_dir:=0.
var _start_angle:=0.
var _remaining:=0.
var _was_lit:=false

static func install(hub):
	var n:=new()
	n.name="LakeCrossing"
	n.h=hub
	hub.add_child(n)
	n._build()
	return n

func _build()->void:
	water=h.world.mats.water_material
	boat.init(h)
	path.bake_interval=.22
	for j in WAY.size():
		var p:=WAY[j] as Vector2
		var next:Vector2=WAY[mini(WAY.size()-1,j+1)]
		var last:Vector2=WAY[maxi(0,j-1)]
		var arm:=(next-last).normalized()
		var tangent:=Vector3(arm.x,0.,arm.y)*.326
		path.add_point(Vector3(p.x,SURFACE,p.y),-tangent*last.distance_to(p),tangent*next.distance_to(p))
	maximum=path.get_baked_length()
	for j in 2:
		var moor:=Node3D.new()
		moor.position=P[j]
		moor.rotation.y=PI if j==0 else 0.
		add_child(moor)
		boat.landing(moor,j)
		h.action("scull"+str(j),moor.to_global(Vector3(0.,.71,-.43)),3.71,["泛舟去南岸茶舍","泛舟回北岸小院"][j],board.bind(j))
		h.yard.model(moor,"wooden_lantern_01",Vector3(.872,.756,1.638),.329,.714,-1,47.)
		var lamp:=OmniLight3D.new()
		moor.add_child(lamp)
		lamp.position=Vector3(.842,.985,1.56)
		lamp.omni_range=5.6
		lamp.light_color=Color("ffbb6b")
		lamp.light_energy=2.64
		lamp.visible=false
		lamps.append(lamp)
	_build_vessel()
	_moor(0)
	print("[Skiff] ",snappedf(maximum,.1)," m · strokes ",rustle.size())

func _build_vessel()->void:
	add_child(skiff)
	boat.hull(skiff)
	for j in 2:
		paddles.append(boat.paddle(skiff,1. if j==0 else -1.))
	for i in 4:
		var file:="res://assets/scull_%d.bin"%i
		var sound:=AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(file))
		if sound:rustle.append(sound)
	for j in 2:
		var fx:=AudioStreamPlayer3D.new()
		skiff.add_child(fx)
		fx.unit_size=1.83
		fx.max_distance=17.
		fx.bus=&"Exterior"
		fx.position=Vector3(.54 if j==0 else -.54,.17,.0)
		pull.append(fx)

func _make_hands()->void:
	if not hands.is_empty():return
	clothes=preload("res://scripts/seated_coat.gd").new()
	clothes.build(skiff,boat)
	for j in 2:
		var arm=preload("res://scripts/oarsman.gd").new()
		arm.init(skiff,j)
		hands.append(arm)

func _moor(j:int)->void:
	pier=j
	direction=1. if j==0 else -1.
	distance=0. if j==0 else maximum
	at_anchor=false
	speed=0.
	cycle=.63
	effort=0.
	was_wet=false
	splash=-10.
	_update_boat(.0)

func board(j:int)->String:
	if passage or h.player.riding or h.player.flying:return ""
	_make_hands()
	_moor(j)
	if h.seated:h.stand()
	swift=false
	passage=true
	_near=true
	skiff.visible=true
	var view:=skiff.global_transform*Vector3(.0,1.215,.569)
	var look:=skiff.global_transform*Vector3(.0,.355,-4.66)
	h.sit(view,look)
	h.player.camera.fov=67.
	_start_angle=h._view_angles.y
	last_heading=head
	h._next=0.
	_update_boat(0.)
	return "木舟顺着水道前行    空格停船看景    鼠标环顾    滚轮变焦"

func abort()->void:
	if not passage:return
	passage=false
	for a in pull:a.stop()
	_moor(pier)
	_clear()
	h._next=.0
func _clear()->void:
	water.set_shader_parameter("scull_speed",0.)
	water.set_shader_parameter("oar_age",12.)
func _finish()->void:
	var to:=1-pier
	abort()
	h.stand()
	_moor(to)
	h.player.set_view(P[to]+Vector3(0.,.201,-.693 if to==0 else .693),Vector3(-934.,1.91,-2134.) if to==0 else Vector3(-1014.5,1.739,-1839.8))
	h.player.reset_physics_interpolation()
	h.hud.show_toast("已靠岸    玉湖小院在前方" if to==0 else "已靠岸    往左前方走，绕到茶舍正门",3.3)
	h._next=.22
func read_key(ev:InputEvent)->bool:
	if not passage:return false
	if ev is InputEventKey and ev.pressed:
		if ev.keycode in [KEY_SPACE,KEY_W,KEY_S,KEY_UP,KEY_DOWN,KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT,KEY_E,KEY_ENTER,KEY_KP_ENTER] and not ev.ctrl_pressed:
			if ev.echo:return true
			if ev.keycode==KEY_SPACE:
				at_anchor=not at_anchor
				h._next=0.
			elif ev.keycode in [KEY_E,KEY_ENTER,KEY_KP_ENTER]:
				swift=not swift
				at_anchor=false
				h._next=0.
			elif ev.keycode in [KEY_W,KEY_UP]:
				at_anchor=false
			return true
	if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT:
		if not h.main._shot_mode:h.shoot(true)
		return true
	return false

func hint()->String:
	var left:=int(ceil(maximum-distance if direction>0. else distance))
	var destination:="南岸" if direction>0. else "北岸"
	return ("空格  继续划船" if at_anchor else "W  加速    S  慢行    空格  停船")+"    ·    左键  拍照    ·    E  %s    ·    %s  %d m"%["常速" if swift else "快划",destination,left]

func _process(delta:float)->void:
	var dt:=minf(.1,delta)
	clock_s+=dt
	if not passage:
		_timer-=dt
		if _timer<0.:
			_timer=.32
			var eye:Vector3=h.player.camera.global_position
			var a:=eye.distance_squared_to(NORTH)
			var b:=eye.distance_squared_to(SOUTH)
			_near=minf(a,b)<156.*156.
			skiff.visible=_near
			if _near and pier!=(0 if a<b else 1):_moor(0 if a<b else 1)
			var lit:bool=h.world.time_index>0 and _near
			if lit!=_was_lit:
				_was_lit=lit
				for l in lamps:l.visible=lit
		if _near:_update_boat(dt)
		return
	if not h.seated:
		abort()
		return
	if h.hud.bigmap_visible:return
	if _preview:
		_update_boat(dt)
		return
	var fast:bool=not h.main._shot_mode and (Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	var slow:bool=not h.main._shot_mode and (Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	_advance(dt,fast,slow)

func _advance(dt:float,fast:bool,slow:bool)->void:
	var left:=maximum-distance if direction>0. else distance
	var target:=1.095 if slow else (4.84 if fast or swift else 2.68)
	target=minf(target,maxf(.59,sqrt(maxf(.0,left)*2.06)))
	if at_anchor:target=.0
	speed=move_toward(speed,target,dt*(1.557 if speed>target else 1.058))
	cycle=fposmod(cycle+dt*(.173+.122*speed)*smoothstep(.03,.59,speed),1.)
	var glide:=speed*(.949+.12*sin(TAU*cycle))
	distance=clampf(distance+dt*glide*direction,0.,maximum)
	_update_boat(dt)
	if left<.024 and passage:_finish()

func _update_boat(_dt:float)->void:
	var p:=path.sample_baked(distance,true)
	var a:=path.sample_baked(maxf(0.,distance-1.75),true)
	var b:=path.sample_baked(minf(maximum,distance+1.75),true)
	var f:=(b-a).normalized()*direction
	_pose_boat(p,f,SURFACE,_dt)

func _rowing_input()->float:
	return 1. if passage and not at_anchor else 0.

func _oar_bias()->float:
	return 0.

func _pose_boat(p:Vector3,f:Vector3,surface_y:float,_dt:float)->void:
	head=atan2(-f.x,-f.z)
	var motion:=smoothstep(.04,1.54,absf(speed))
	var pitch:=.0037*sin(clock_s*1.724)+.0064*motion*sin(cycle*TAU)
	var roll:=.0111*sin(clock_s*1.543)+.0062*sin(clock_s*2.733+.11)+.0089*motion*cos(cycle*TAU)
	skiff.global_position=p+Vector3.UP*(.0086*sin(clock_s*1.93)+.0068*sin(clock_s*4.74)+.0047*motion*sin(cycle*TAU))
	skiff.global_rotation=Vector3(pitch,head,roll)
	effort=move_toward(effort,_rowing_input(),_dt*1.82)
	if _preview and passage:effort=1.
	var splash_now:=false
	var phase:=TAU*cycle
	if not hands.is_empty():
		clothes.lap.visible=passage
		clothes.coat.visible=passage
		if passage:clothes.bend(cos(phase)*effort)
	var bias:=_oar_bias()
	for j in 2:
		var signx:=1. if j==0 else -1.
		var o:=paddles[j]
		# Shorten the stroke on the inside of a turn. The hands follow the actual grips.
		var reach_scale:=1.-.79*maxf(0.,bias*signx)
		var dip:=lerpf(.157 if passage else .224,.277+.156*sin(phase),effort*reach_scale)
		var sweep:=lerpf(-.297,.325*cos(phase)+.048,effort*reach_scale)*signx
		var feather:=smoothstep(.0,.54,sin(phase)+.066)
		# Move the blade from feathered recovery to square at entry.
		var basis:=Basis(Vector3.UP,sweep)*Basis(Vector3.BACK,-dip*signx)
		o.basis=basis*Basis(Vector3.RIGHT,signx*(.213+1.28*feather))
		if passage:
			var crest:=o.global_transform*Vector3(1.616*signx,0.,0.)
			if crest.y<surface_y:splash_now=true
		if hands.size()>j:
			if passage:
				var grip:=o.transform*Vector3(-.618*signx,0.,0.)
				hands[j].pose(basis,grip,phase,effort)
			else:hands[j].hide()
	if not passage:return
	if splash_now and not was_wet:
		splash=clock_s
		var oars:=[]
		for j in 2:
			var q:=paddles[j].global_transform*Vector3(1.6 if j==0 else -1.6,0.,0.)
			oars.append(q)
		water.set_shader_parameter("oar_tips",Vector4(oars[0].x,oars[0].z,oars[1].x,oars[1].z))
		if not h.ambience.muted and not h.acoustics.silent and rustle.size()>0:
			var shot:=pull[count%2]
			shot.stream=rustle[count%rustle.size()]
			shot.volume_db=-7.6+motion*1.77
			shot.pitch_scale=.871+.042*absf(speed)
			shot.play()
		count+=1
	was_wet=splash_now
	water.set_shader_parameter("vessel",Vector4(p.x,p.z,f.x,f.z))
	water.set_shader_parameter("scull_speed",speed)
	water.set_shader_parameter("oar_age",maxf(.0,clock_s-splash))
	var pan:=wrapf(head-last_heading,-PI,PI)
	last_heading=head
	h._view_angles.y+=pan
	var camera:Camera3D=h.player.camera
	# Rotate around the neck, so looking down over either shoulder clears
	# the collar. The camera keeps the same heading relative to the hull.
	var yaw:=wrapf(h._view_angles.y-head,-PI,PI)
	var turn:=smoothstep(.47,2.27,absf(yaw))
	var neck:=Vector3(.0,1.218,.72+.027*motion*cos(phase))
	var reach:=.16+.066*turn+.027*smoothstep(.722,1.161,-h._view_angles.x)
	var origin:=neck+Vector3.FORWARD.rotated(Vector3.UP,yaw)*reach
	camera.global_position=skiff.global_transform*origin
	var tilt:=maxf(h._view_angles.x,lerpf(-1.242,-1.03,turn))
	camera.global_rotation=Vector3(tilt+pitch*.48,h._view_angles.y,roll*.285)
