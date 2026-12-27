extends Node3D
const X:=Vector3.RIGHT
const Vessel=preload("res://scripts/river_liner.gd")
const DOCKS:=[Vector3(-210.,1.35,-65.36),Vector3(-42.5,1.35,-350.64)]
const TITLES:=["洪崖洞","江北嘴"]
const FOCUS:=["船头甲板","观景长廊","船尾露台"]
const VIEW:=[Vector3(.82,8.953,-13.23),Vector3(3.86,8.961,6.759),Vector3(-1.433,8.951,16.11)]
const SHORT:=[Vector2(-210,-74.57),Vector2(-189,-74.8),Vector2(-149,-100.),Vector2(-94,-146),Vector2(9,-153),Vector2(130,-155),Vector2(265,-141),Vector2(459,-127),Vector2(731,-108),Vector2(1030,-57),Vector2(1210,59),Vector2(1236,205),Vector2(1190,349),Vector2(1050,500),Vector2(904,577)]
const FULL:=[Vector2(804,626),Vector2(546,717),Vector2(384,722),Vector2(201,734),Vector2(56,750),Vector2(-17,786),Vector2(-41,830),Vector2(7,878),Vector2(171,892),Vector2(339,883),Vector2(570,869),Vector2(821,846),Vector2(1084,764),Vector2(1273,600)]
const CUT:=[Vector2(830,579),Vector2(796,621),Vector2(806,681),Vector2(891,712),Vector2(1035,680),Vector2(1183,584)]
const RETURN:=[Vector2(1332,424),Vector2(1375,203),Vector2(1324,19),Vector2(1208,-99),Vector2(963,-189),Vector2(737,-240),Vector2(426,-238),Vector2(235,-216),Vector2(137,-231),Vector2(65,-292),Vector2(1,-339),Vector2(-25,-341.58),Vector2(-42.5,-341.58)]
var w
var boat:=Vessel.new()
var escort:=Node3D.new()
var paths:Array[Curve3D]=[]
var lengths:Array[float]=[]
var riding:=false
var arrival:=Vector3.INF
var berth:=0
var long_trip:=false
var speed:=.0
var along:=.0
var t:=.0
var channel:=0
var pivot:=0
var passage:=-1
var canoe_s:=600.
func build(world):
	w=world
	paths.append(_smooth(SHORT+CUT+RETURN))
	paths.append(_smooth(SHORT+FULL+RETURN))
	lengths=[paths[0].get_baked_length(),paths[1].get_baked_length()]
	add_child(boat)
	boat.prepare("山 城 明 月")
	add_child(escort)
	boat.adopt(escort)
	for n in escort.get_children():
		if n is Label3D:n.text=n.text.replace("山 城 明 月","嘉 陵 夜 雨")
	_pose()
	_distant()
	print("[Sail] ",lengths," m")
func update_time(_hour:float,dark:float):
	boat.update_time(dark)
func _smooth(poly:Array)->Curve3D:
	var path:=Curve3D.new()
	path.bake_interval=1.025
	for i in poly.size():
		var a:Vector2=poly[i]
		var b:Vector2=poly[maxi(0,i-1)]
		var c:Vector2=poly[mini(i+1,poly.size()-1)]
		var dir:=(c-b).normalized()
		var out:=Vector3(dir.x,0.,dir.y)*.328
		path.add_point(Vector3(a.x,0,a.y),-out*b.distance_to(a),out*c.distance_to(a))
	return path
func _station(p:Vector3)->int:
	for i in 2:
		var d:Vector3=(DOCKS[i]-p).abs()
		if d.x<5.74 and d.z<4.79 and d.y<1.39:return i
	return -1
func hint(p:Vector3)->String:
	if riding:return "返岸    C 换机位   ·   Shift 加速"
	var i:=_station(p)
	if i<0:return ""
	return "登船去"+TITLES[1-i]+"    长线经南滨路请按 Shift + E"
func interact(p:Vector3)->String:
	var i:=_station(p)
	if i<0:return ""
	long_trip=Input.is_key_pressed(KEY_SHIFT) if not w.testing else w.opt("sail")=="long"
	channel=1 if long_trip else 0
	riding=true
	berth=i
	arrival=DOCKS[1-berth]
	along=0.
	t=.0
	speed=.0
	pivot=0
	passage=-1
	_pose()
	if w.sounds:w.sounds.cue("horn",boat.position,-13.)
	return "山城明月号　·　"+TITLES[i]+"  →  "+TITLES[1-i]+"     C 切换观景位"
func leave()->Vector3:
	riding=false
	speed=.0
	along=.0
	_pose()
	return DOCKS[berth]
func swap():
	pivot=(pivot+1)%3
	w.yaw=0.
	w.pitch=0.
	w.cam.reset_physics_interpolation()
	w.message("山城明月   ·   "+FOCUS[pivot])
func ride_view()->Transform3D:
	var heading:Vector3=[Vector3(.235,.034,-1.),Vector3(1.,-.041,-.136),Vector3(-.32,-.207,1.)][pivot]
	var position_here:Vector3=VIEW[pivot]
	if berth==1 and pivot!=2:
		heading.x*=-1.
		position_here.x*=-1.
	return boat.global_transform*Transform3D(Basis.looking_at(heading.normalized(),Vector3.UP),position_here)
func _process(dt:float):
	if not riding:
		var close_to:=_station(w.player.position)
		if close_to<0:
			for i in 2:
				if w.player.position.distance_squared_to(DOCKS[i])<7900.:close_to=i
		if close_to>=0 and close_to!=berth:
			berth=close_to
			along=0.
		t+=dt
		if w.cam.global_position.distance_squared_to(DOCKS[berth])<282000.:_pose()
		_distant(dt)
		return
	var rate:=3.25 if not w.testing and Input.is_physical_key_pressed(KEY_SHIFT) else 1.
	_travel(minf(dt,.14)*rate)
	_distant(dt)
func _travel(delta:float):
	if not riding:return
	t+=delta
	var length:float=lengths[channel]
	var remain:float=length-along
	var slow:=smoothstep(6.,100.,minf(along,remain))
	var target:=lerpf(5.8,16.2,slow)
	target=minf(target,sqrt(2.*remain*1.84))
	speed=move_toward(speed,target,delta*(1.62 if speed<target else 1.94))
	along=minf(length,along+maxf(.27,speed)*delta)
	if length-along<=.014:
		riding=false
		berth=1-berth
		along=.0
		speed=.0
		if w.sounds:w.sounds.cue("bell",boat.global_position)
	_pose()
	var pos:=boat.position
	var area:=0
	if pos.z>0.:
		if pos.x>991.:area=2
		elif pos.x>646.:area=3
		elif pos.x>304.:area=4
		else:area=5
	elif pos.x>423.:area=1
	if area!=passage:
		passage=area
		if t>10.:w.message(["嘉陵江    ·    千厮门","朝天门    ·    风帆入云","两江交汇    ·    回望渝中","长江    ·    东水门大桥","上新街    ·    长江索道","南岸    ·    龙门浩"][area],3.9)
func _transform(path:Curve3D,l:float,dist:float,back:bool,sec:float)->Transform3D:
	var p:=path.sample_baked(dist,true)
	var a:=path.sample_baked(maxf(.0,dist-6.),true)
	var b:=path.sample_baked(minf(l,dist+6.),true)
	var dir:Vector3=(b-a if not back else a-b).normalized()
	var roll:=sin(sec*1.041)*.0076+.0013*sin(4.55*sec)
	var heave:=sin(1.096*sec+.4)*.047
	return Transform3D(Basis.looking_at(dir)*Basis.from_euler(Vector3(.00253*cos(sec*1.31),.0,roll)),p+Vector3.UP*heave)
func _pose():
	var l:=lengths[channel]
	boat.global_transform=_transform(paths[channel],l,along if berth==0 else l-along,berth==1,t)
	var steer:=-boat.global_basis.z
	var wake:=boat.position-steer*9.
	w.light.water.set_shader_parameter("wake",Vector2(wake.x,wake.z))
	w.light.water.set_shader_parameter("travel",Vector2(steer.x,steer.z)*smoothstep(.1,3.,speed))
func _distant(dt:=.0):
	# A second sightseeing boat passes between the two piers without occupying a berth.
	canoe_s=fposmod(canoe_s+dt*8.86,lengths[1]+485.)
	var d:=canoe_s
	var rear:=lengths[1]
	var point:Vector3
	var face:Vector3
	if d<=rear:
		escort.transform=_transform(paths[1],rear,d,false,canoe_s/8.86)
	else:
		var v:=(d-rear)/485.
		var a:=paths[1].sample_baked(rear)
		var b:=paths[1].sample_baked(0.)
		var c:=a-X*242.
		var e:=b-X*138.
		point=a.bezier_interpolate(c,e,b,v)
		face=a.bezier_derivative(c,e,b,v)
		escort.transform=Transform3D(Basis.looking_at(face.normalized()),point)
	var pos:=escort.position
	var dir:=escort.basis.x
	var lane:=clampf(minf(d,rear-d)*.3,13.,29.)
	escort.position-=dir*lane
	if riding and pos.distance_squared_to(boat.position)<16.*16.:escort.position-=dir*5.
	const FAR:=1800.
	escort.visible=w.cam.position.distance_squared_to(escort.position)<FAR*FAR
