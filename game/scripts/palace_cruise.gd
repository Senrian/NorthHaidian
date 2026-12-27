extends Node3D
## Scenic passages in two parks. Keep the capsule on its starting pier
## until arrival. Closing the view always leaves the player on solid stone.
const Boat=preload("res://scripts/palace_boat.gd")
const X:=Vector3.RIGHT
const U:=Vector3.UP
const Z:=Vector3.BACK
const MOORS:=[Vector3(-679.11,.105,121.5),Vector3(-468.,.105,43.202),Vector3(-468.,.105,75.426)]
const FEET:=[Vector3(-675.4,.43,121.5),Vector3(-468.,.43,39.82),Vector3(-468.,.43,78.27)]
const ROUTES:=[
	[Vector2(-679.11,121.5),Vector2(-687.,103.),Vector2(-716.,82.),Vector2(-759.,68.),
		Vector2(-805.,65.),Vector2(-850.,82.),Vector2(-869.,104.),Vector2(-851.,126.),
		Vector2(-818.,114.),Vector2(-786.,102.),Vector2(-752.,114.),Vector2(-719.,137.),
		Vector2(-693.,145.),Vector2(-679.11,121.5)],
	[Vector2(-468.,43.202),Vector2(-433.,51.),Vector2(-408.,78.),Vector2(-419.,102.),
		Vector2(-438.,91.),Vector2(-447.,80.),Vector2(-468.,75.426)],
	[Vector2(-468.,75.426),Vector2(-493.,81.),Vector2(-509.,108.),Vector2(-530.,101.),
		Vector2(-523.,68.),Vector2(-501.,51.),Vector2(-468.,43.202)]]
const ARRIVALS:=[0,2,1]
const RATE:=[4.52,3.47,3.47]
var h
var barges:Array[Node3D]=[]
var wakes:Array[MeshInstance3D]=[]
var routes:Array[Curve3D]=[]
var active:=-1
var island:=false
var elapsed:=0.
var time:=0.
var angle:=0.
var audio:AudioStreamPlayer3D
var last_water:=.0
var clock:=.0

func install(hub)->void:
	h=hub
	name="PalaceCruises"
	h.cruise=self
	for row in h.world.vehicles:
		if row.get("kind","")=="orbit" and (row.center==Vector2(-792.,128.) or row.center==Vector2(-468.,92.)):
			row.node.hide()
	for i in 3:
		routes.append(_path(i))
		if i<2:
			var ship:=Boat.new().launch(self,h,i==0)
			barges.append(ship)
			_wake()
			_docked(i)
	h.action("kunming_launch",FEET[0]+Vector3(-.53,1.254,0),3.22,"乘画舫看万寿山和石舫",_board.bind(0))
	h.action("fuhai_launch",FEET[1]+Vector3(0,1.17,.516),3.25,"乘画舫去蓬岛瑶台",_board.bind(1))
	h.action("fuhai_return",FEET[2]+Vector3(0,1.16,-.516),3.25,"乘画舫返回福海北岸",_board.bind(2))
	audio=AudioStreamPlayer3D.new()
	audio.bus=&"Exterior"
	audio.unit_size=2.941
	audio.max_distance=21.
	add_child(audio)
	print("[PalaceCruise] route lengths ",routes.map(func(c):return roundi(c.get_baked_length())))

func _path(i:int)->Curve3D:
	var nodes:Array=ROUTES[i]
	var c:=Curve3D.new()
	c.bake_interval=.213
	c.up_vector_enabled=false
	for j in nodes.size():
		var q:Vector2=nodes[j]
		var d:Vector2
		var reach:=7.
		if j==0 or j==nodes.size()-1:
			d=Vector2.UP if i==0 else (Vector2.RIGHT if (i==1)==(j==0) else Vector2.LEFT)
		else:
			var before:Vector2=nodes[j-1]
			var after:Vector2=nodes[j+1]
			d=(after-before).normalized()
			reach=minf(q.distance_to(before),q.distance_to(after))*.363
		var tangent:=Vector3(d.x,0,d.y)*reach
		c.add_point(Vector3(q.x,.105,q.y),-tangent,tangent)
	return c

func _wake()->void:
	var plane:=PlaneMesh.new()
	plane.size=Vector2(13.9,18.9)
	plane.subdivide_width=28
	plane.subdivide_depth=34
	var wake:=MeshInstance3D.new()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/palace_wake.gdshader")
	mat.set_shader_parameter("ripples",h.world.north.material.get_shader_parameter("cloud_noise"))
	wake.mesh=plane
	wake.material_override=mat
	wake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wake.visible=false
	add_child(wake)
	wakes.append(wake)

func _docked(i:int)->void:
	var n:=mini(i,1)
	barges[n].position=MOORS[i]
	barges[n].rotation=Vector3(0.,[PI,PI*.5,-PI*.5][i],0.)
	wakes[n].visible=false

func _eye(ship:Node3D)->Vector3:
	return ship.to_global(Vector3(.13,1.993,4.067))

func _board(i:int)->String:
	if active>=0:return ""
	active=i
	island=i==2
	_docked(i)
	var boat:=barges[mini(i,1)]
	angle=boat.rotation.y
	var eye:=_eye(boat)
	var dir:=boat.basis.z
	h.sit(eye,eye+dir*18.-U*.987)
	h.player.camera.fov=63.
	elapsed=.0
	time=routes[i].get_baked_length()/RATE[i]+3.
	last_water=0.
	return ["画舫离岸，沿昆明湖北岸绕行一周","沿福海东岸，前往蓬岛瑶台","沿福海西岸，返回北岸码头"][i]

func abort()->void:
	if active<0:return
	_docked(active)
	active=-1
	audio.stop()

func _process(dt:float)->void:
	if active<0:
		if not is_visible_in_tree():return
		clock+=dt
		if clock<.19:return
		clock=.0
		var eye:Vector3=h.player.position
		var near_island:=Vector2(eye.x+468.,eye.z-92.).length_squared()<25.*25.
		if near_island!=island and not h.seated:
			island=near_island
			_docked(2 if island else 1)
		return
	if not h.seated:
		abort()
		return
	if h.hud.bigmap_visible or h.main.window_guard.active or h.main.atlas_open:return
	elapsed+=minf(dt,.1)
	var n:=mini(active,1)
	var vessel:=barges[n]
	var path:=routes[active]
	var total:=path.get_baked_length()
	var ramp:=3.
	var remaining:=maxf(.0,time-elapsed)
	var speed:=clampf(minf(remaining,elapsed)/ramp,.0,1.)
	var meters:float=RATE[active]*(elapsed-.5*ramp)
	if elapsed<ramp:meters=RATE[active]*elapsed*elapsed/(2.*ramp)
	elif remaining<ramp:meters=total-RATE[active]*remaining*remaining/(2.*ramp)
	var pos:=path.sample_baked(meters,true)
	var tangent:=path.sample_baked(minf(total,meters+.824),true)-path.sample_baked(maxf(.0,meters-.824),true)
	var heading:=atan2(tangent.x,tangent.z)
	var turn:=angle_difference(angle,heading)
	angle=heading
	var sway:=minf(1.,speed*2.)
	vessel.position=pos+U*(.021*sin(elapsed*1.35)+.013*sin(elapsed*2.15))*sway
	vessel.rotation=Vector3(.005*sin(elapsed*1.077)*sway,heading,.01*sin(elapsed*1.563)*sway)
	h._view_angles.y+=turn
	var camera:Camera3D=h.player.camera
	camera.global_position=_eye(vessel)
	camera.rotation=Vector3(h._view_angles.x,h._view_angles.y,vessel.rotation.z*.24)
	var wake:=wakes[n]
	wake.visible=speed>.016
	wake.rotation.y=heading
	wake.position=pos-vessel.basis.z*13.06
	wake.position.y=.131
	wake.material_override.set_shader_parameter("speed",speed)
	last_water-=dt
	if speed>.23 and last_water<.0 and not h.main._shot_mode and h.ferry and not h.ferry.rustle.is_empty():
		last_water=2.08+.463*sin(elapsed*.57)
		audio.position=pos+vessel.basis.z*5.42
		audio.stream=h.ferry.rustle[int(elapsed)%h.ferry.rustle.size()]
		audio.pitch_scale=.716+.043*cos(.721*elapsed)
		audio.volume_db=-21.+speed*6.
		audio.play()
	if elapsed>=time:
		var dest:int=ARRIVALS[active]
		abort()
		h.stand()
		island=dest==2
		_docked(dest)
		var look:Vector3=[Vector3(-790,20,2),Vector3(-468,2,21),Vector3(-468,3,92)][dest]
		h.player.set_view(FEET[dest],look)
		h.hud.show_toast("已到蓬岛瑶台，回北侧码头可乘船返程" if island else "画舫靠岸，可以继续步行游览",3.7)

func hint()->String:
	return "画舫  ·  "+["昆明湖","去蓬岛瑶台","回福海北岸"][active]+"    鼠标环顾    E 提前返回"
