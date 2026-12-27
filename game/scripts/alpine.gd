extends Node3D
## Two counterbalanced cabins on a sagging cable. The controller stays at
## the boarding point until the camera completes the trip.
const U:=Vector3.UP
const BOTTOM:=Vector3(-2492.,108.,-8912.)
const TOP:=Vector3(-3016.,238.,-8912.)
const DURATION:=46.
const SITES=preload("res://scripts/ne_sites.gd")
var h
var m:Dictionary
var cabins:Array[Node3D]=[]
var riding:=false
var down:=false
var elapsed:=0.
var phase:=0.
var passenger:=0
var cable:=PackedVector3Array()

func install(host)->void:
	h=host
	name="TaiwooExpress"
	m=h.world.west.get_node("YingbeiRidge").m.duplicate()
	for pair in [["mandarin","ed691a"],["cream","ffe7b8"],["inside","252d31"],["gasket","14191c"],["aluminum","99abb3"],["red","b8321b"],["paint","324342"]]:
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(pair[1])
		mat.metallic=.38 if pair[0] in ["mandarin","aluminum"] else .06
		mat.roughness=.31 if pair[0]=="mandarin" else .63
		m[pair[0]]=mat
	var glass:=StandardMaterial3D.new()
	glass.albedo_color=Color(.115,.225,.245,.205)
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	glass.roughness=.145
	m["tinted"]=glass
	for j in 9:
		var p:=BOTTOM.lerp(TOP,float(j)/8.)
		p.y=h.world.north.height(p.x,p.z)
		var stop:=j==0 or j==8
		var rise:=25. if j==7 else 13.
		var head:=p+U*(4.19 if stop else rise)
		cable.append(head)
		if stop:_station(p,j==8)
		else:_pylon(p,rise)
	_cables()
	_cabins()
	_ridge()
	_pose(0.)
	h.action("lift_up",BOTTOM+Vector3(1.8,1.32,2.7),3.54,"乘缆车上山",_board.bind(false))
	h.action("lift_down",TOP+Vector3(4.52,1.3,-2.7),3.54,"乘缆车回小镇",_board.bind(true))

func _station(p:Vector3,summit:bool)->void:
	var station:=Node3D.new()
	add_child(station)
	station.position=p
	var g:=Geo.new(m)
	for x:float in [-4.45,0.,4.45]:
		for z:float in [-4.67,4.67]:
			var at:=Vector3(x,0,z)
			g.cyl("foot",.33,.36,.59,at-U*.1,10)
			g.box("beam",Vector3(.33,5.2,.33),at+U*2.72)
			g.cyl_between("beam",at+U*3.65,Vector3(x,5.23,z*.62),.14,8)
			h.yard.body(station,at+U*2.4,Vector3(.37,5.,.37))
		g.box("end",Vector3(.24,.32,10.43),Vector3(x,5.135,0))
	for s:float in [-1.,1.]:
		g.box("paint",Vector3(11.96,.144,5.995),Vector3(0,6.28,2.818*s),0.,s*.322)
		g.box("pine_a",Vector3(12.03,.239,.16),Vector3(0,5.31,5.624*s))
		for j in 7:
			g.box("steel",Vector3(11.72,.091,.116),Vector3(0,5.24+.272*j,s*(5.42-.825*j)))
		g.box("paint",Vector3(9.4,.48,.62),Vector3(0,4.64,s*2.7))
		for x in 12:
			g.cyl("rubber",.212,.212,.17,Vector3(-4.24+x*.77,4.383,s*2.7-.084),12,0,PI*.5)
		g.box("light",Vector3(9.3,.022,.13),Vector3(0,.013,s*1.36))
	g.box("end",Vector3(.27,.845,5.39),Vector3(5.36,4.49,0))
	var sign:Label3D=h.world._label(station,"山 顶 站    SUMMIT" if summit else "太 舞    TAIWOO",Vector3(5.504,4.51,0),.405,Color("ffebba"),"sans_medium")
	sign.rotation.y=PI*.5
	sign.visibility_range_end=121.
	g.cyl("steel",.08,.097,1.51,Vector3(4.41,0,-1.15 if summit else 1.15),10)
	g.commit(station,"DouglasFirTerminal").visibility_range_end=782.

func _pylon(p:Vector3,rise:float)->void:
	var g:=Geo.new(m)
	g.cyl("pad",.757,.93,1.24,-U*.82,10)
	g.cyl("paint",.26,.469,12.3,U*.42,13)
	for y in [.54,4.82,9.77,12.42]:
		var r:float=.531-y*.015
		g.cyl("steel",r,r,.104,U*y,14)
	for s:float in [-1.,1.]:
		g.cyl_between("paint",U*10.33,Vector3(0,12.4,s*2.42),.105,8)
		g.box("steel",Vector3(2.88,.21,.25),Vector3(0,12.53,2.7*s))
		for j in 4:
			g.cyl("rubber",.205,.205,.137,Vector3(-1.13+j*.76,12.79,2.7*s-.064),12,0.,PI*.5)
	for i in 35:g.cyl_between("wire",Vector3(.43,.61+.341*i,-.18),Vector3(.43,.61+.341*i,.18),.017,5)
	for z:float in [-.18,.18]:g.cyl_between("steel",Vector3(.43,.47,z),Vector3(.43,12.44,z),.029,6)
	var post:=g.commit(self,"LiftPylon")
	post.position=p
	post.scale.y=rise/13.
	post.visibility_range_end=670.
	h.yard.body(self,p+U*2.,Vector3(.91,5.,.91))

func _point(t:float)->Vector3:
	var j:=clampi(floori(t*8.),0,7)
	var u:=t*8.-j
	return cable[j].lerp(cable[j+1],u)-U*(3.08*u*(1.-u))

func _cables()->void:
	var g:=Geo.new(m)
	for i in 80:
		for side:float in [-2.7,2.7]:
			var offset:=Vector3.BACK*side
			g.cyl_between("steel",_point(i/80.)+offset,_point((i+1)/80.)+offset,.037,6)
	g.commit(self,"HaulRopes",false).visibility_range_end=853.

func _cabins()->void:
	var g:=Geo.new(m)
	# Chamfered cabin perimeter, panoramic panes, benches and suspension yoke.
	var rim:=[Vector3(-.92,0,-1.14),Vector3(.92,0,-1.14),Vector3(1.26,0,-.8),
		Vector3(1.26,0,.8),Vector3(.92,0,1.14),Vector3(-.92,0,1.14),Vector3(-1.26,0,.8),Vector3(-1.26,0,-.8)]
	for j in 8:
		var a:Vector3=rim[j]
		var b:Vector3=rim[(j+1)%8]
		var mid:=(a+b)*.5
		var length:=a.distance_to(b)
		var dir:=atan2(a.z-b.z,b.x-a.x)
		for band in [["gasket",.03,.13],["mandarin",.377,.59],["cream",.702,.076],
			["inside",.786,.094],["tinted",1.461,1.27],["gasket",2.137,.11],["mandarin",2.275,.178]]:
			g.box(band[0],Vector3(length+.019,band[2],.058),mid+U*band[1],dir)
		g.cyl_between("inside",a+U*.64,a+U*2.23,.052,8)
		g.tri("inside",a+U*.086,b+U*.086,U*.086)
		g.tri("inside",b+U*.086,a+U*.086,U*.086)
		g.tri("mandarin",a+U*2.338,b+U*2.338,U*2.434)
		g.tri("inside",b+U*2.333,a+U*2.333,U*2.429)
	for side:float in [-1.,1.]:
		g.box("rubber",Vector3(.538,.16,1.63),Vector3(.88*side,.61,0))
		g.box("inside",Vector3(.16,.67,1.63),Vector3(1.13*side,.64,0))
		g.cyl_between("aluminum",Vector3(1.04*side,.97,-.855),Vector3(1.04*side,.97,.855),.037)
		g.cyl_between("steel",Vector3(0,2.34,.656*side),Vector3(0,2.59,0),.073)
	g.cyl_between("steel",U*2.51,U*3.81,.091)
	g.box("steel",Vector3(.72,.131,.192),U*3.795,0,0,-.238)
	var mesh:=g.to_mesh()
	for i in 2:
		var cabin:=MeshInstance3D.new()
		cabin.mesh=mesh
		cabin.visibility_range_end=721.
		add_child(cabin)
		cabins.append(cabin)

func _ridge()->void:
	var ridge:=preload("res://scripts/west_watch.gd").new()
	ridge.h=h
	ridge.m=m
	add_child(ridge)
	ridge.set_process(false)
	ridge.position=Vector3(-3220,318,-9172)
	var g:=Geo.new(m)
	var d:=Geo.new(m)
	var points:=[Vector2(-19,4),Vector2(-12,8),Vector2(-3,9),Vector2(4,13),Vector2(10,18),Vector2(22,24)]
	for i in points.size()-1:
		var a:Vector2=points[i]
		var b:Vector2=points[i+1]
		var u:float=h.world.north.height(a.x-3220.,a.y-9172.)-318.
		var v:float=h.world.north.height(b.x-3220.,b.y-9172.)-318.
		ridge._fence(g,d,Vector3(a.x,u,a.y),Vector3(b.x,v,b.y))
	g.commit(ridge,"SummitHandrail").visibility_range_end=296.
	d.commit(ridge,"SummitWire").visibility_range_end=74.
	var at:=Vector3(-3222.6,318,-9165.)
	h.yard.model(self,"painted_wooden_bench",at,.91,.18,-1,93.)
	h.yard.body(self,at+U*.31,Vector3(1.98,.69,.59),.18)
	h.action("haituo_meadow",at+U*.8,2.4,"坐看云间山脊",func():h.sit(at+U*1.32,at+Vector3(31,-7,81)))

func _pose(t:float)->void:
	cabins[0].position=_point(t)+Vector3(0,-3.798,2.7)
	cabins[1].position=_point(1.-t)+Vector3(0,-3.798,-2.7)

func _board(reverse:bool)->void:
	if riding or h.seated:return
	down=reverse
	elapsed=0.
	riding=true
	passenger=1 if down else 0
	_pose(0.)
	var eye:=cabins[passenger].global_position+U*1.492
	h.sit(eye,eye+(Vector3(12,-3.61,1.45) if down else Vector3(-12,2.2,-1.41)))
	h.player.camera.fov=70.

func _process(dt:float)->void:
	if not riding:
		if h.player.camera.global_position.distance_squared_to(Vector3(-2754,179,-8912))>810.*810.:return
		phase=fposmod(phase+dt/(DURATION*2.+18.),1.)
		_pose(smoothstep(.055,.945,1.-absf(phase*2.-1.)))
		return
	if h.hud.bigmap_visible or h.main.window_guard.active:return
	elapsed+=minf(dt,.12)
	var t:=minf(elapsed/DURATION,1.)
	# Two seconds of acceleration and braking, almost constant line speed.
	var s:=t*t/.12 if t<.06 else ( .94-pow(1.-t,2.)/.12 if t>.94 else t-.03 )
	_pose(s/.94)
	h.player.camera.global_position=cabins[passenger].global_position+U*1.492
	if t>=1.:
		riding=false
		phase=.5
		h.stand()
		SITES.arrive(h,9 if down else 10)
		h.hud.show_toast("已回到太舞小镇" if down else "已抵达山顶站    向东看小镇",3.)

func verify(mgr)->void:
	for dir in [false,true]:
		SITES.arrive(h,10 if dir else 9)
		await mgr._wait_physics(14)
		mgr._expect(h.choose()==("lift_down" if dir else "lift_up"),"lift call button")
		_board(dir)
		for i in 230:
			_process(.1)
			var p:Vector3=h.player.camera.global_position
			mgr._expect(p.y>h.world.north.height(p.x,p.z)+1.3,"gondola clearance")
		if DisplayServer.get_name()!="headless":await mgr._capture("lift_down" if dir else "lift_up")
		for i in 238:_process(.1)
		await mgr._wait_physics(15)
		mgr._expect(not riding and not h.seated and h.player.is_on_floor() and h.player.position.distance_to(SITES.landing(9 if dir else 10))<.32,"gondola arrival")
	_board(false)
	h.stand()
	mgr._expect(not riding and not h.seated and not h.player.camera.top_level,"gondola exit")
