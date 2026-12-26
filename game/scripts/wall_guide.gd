extends RefCounted
## 步行时由 PlayerController 逐帧取世界坐标行走方向。
## 不改位置、碰撞、重力或鼠标捕获。进度与暂停只对本次徒步有效。
signal notice(text:String)
var active:=false
var paused:=false
var destination:=""
var meters_left:=0.
var path:=PackedVector3Array()
var leg:=0

# 顺序与 great_wall.bin 的 West / East / North / South 一致。
const NAMES:=["居庸关西峰敌楼","居庸关东峰敌楼","八达岭北八楼","八达岭南七楼"]
const LAST_TOWER:=[102,112,8,-7]
const GATES:=[6007,8230]
const DECK_Y:=11.72
const STAIR_X:=13.26
const LANDING_Z:=6.64
const FOOT_Z:=29.
const OUTSIDE_Z:=32.8
const TERRAIN=preload("res://scripts/north_ground.gd")

var _ridges:Array[PackedVector3Array]=[]
var _remaining:=PackedFloat32Array()
var _best:=INF
var _stall:=0.

func cancel()->void:
	active=false
	paused=false
	meters_left=0.
	leg=0
	_stall=0.
	_best=INF
	path.clear()
	_remaining.clear()
	destination=""

func _load_ridges()->bool:
	if _ridges.size()==4:return true
	_ridges.clear()
	# Same surveyed tread centres and tower IDs used by the collision mesh.
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://assets/great_wall.bin"))
	if not data is Array or data.is_empty() or data[0].size()<4:return false
	for i in 4:
		var rows:Array=data[0][i][2]
		if i==0:rows.reverse()
		var ridge:=PackedVector3Array()
		var found:=false
		for row:Array in rows:
			ridge.append(Vector3(row[0],row[2],row[1]))
			if int(row[5])==LAST_TOWER[i]:
				found=true
				break
		if not found:return false
		_ridges.append(ridge)
	return true

func _gate(north:TERRAIN,q:int)->Transform3D:
	var d:Vector2=(north.road[q-5]-north.road[q+5]).normalized()
	return Transform3D(Basis(Vector3.UP,atan2(d.x,d.y)),north.location(q))

func _ground(north:TERRAIN,tf:Transform3D,x:float,z:float)->Vector3:
	var p:=tf*Vector3(x,0.,z)
	p.y=north.height(p.x,p.z)
	return p

func _line(to:Vector3,spacing:=1.45)->void:
	var a:=path[-1]
	var n:=ceili(a.distance_to(to)/spacing)
	for i in range(1,n+1):
		path.append(a.lerp(to,float(i)/n))

func _approach(north:TERRAIN,tf:Transform3D,start:Vector3)->bool:
	var here:=tf.inverse()*start
	var x:=absf(here.x)
	var z:=absf(here.z)
	if x>21. or z>57.:return false
	path.append(start)
	# On the deck, centre the walk inside the open colonnade.
	if absf(here.y-DECK_Y)<1.2 and x<16. and z<6.5:
		_line(tf*Vector3(here.x,DECK_Y,0.))
		return true
	# Both towers share a deck. Use the nearer stair instead of walking in
	# motor traffic through the gate to reach the staircase on the far side.
	var s:=1. if here.z>=0. else -1.
	var sx:=-s*STAIR_X
	var foot:=_ground(north,tf,sx,s*FOOT_Z)
	var landing:=tf*Vector3(sx,DECK_Y,s*LANDING_Z)
	var t:=clampf((FOOT_Z-z)/(FOOT_Z-LANDING_Z),0.,1.)
	var on_stair:=absf(here.x-sx)<1.84 and z<=FOOT_Z+.52 and z>=LANDING_Z-.33 and absf(start.y-lerpf(foot.y,landing.y,t))<1.15
	if not on_stair:
		if absf(start.y-north.height(start.x,start.z))>1.55:return false
		if z<7. and x>9.75:return false
		# Reach the outside of the rail before turning through the stair arch.
		if z<FOOT_Z+1.:
			var lane:=clampf(here.x,-6.,6.)
			if here.x*sx>0. and x>15.:lane=-s*16.57
			if absf(here.x-lane)>1.:
				_line(_ground(north,tf,lane,here.z))
			_line(_ground(north,tf,lane,s*OUTSIDE_Z))
		_line(_ground(north,tf,sx,s*OUTSIDE_Z))
		_line(foot)
	_line(landing,.92)
	_line(tf*Vector3(sx,DECK_Y,0.))
	return true

func _route(player,alternate:bool)->int:
	var north:TERRAIN=player.north
	var start:Vector3=player.position
	if not north or start.z> -5800. or start.z< -8100.:return -1
	var gate:=0 if start.z> -7000. else 1
	var tf:=_gate(north,GATES[gate])
	if start.distance_squared_to(tf.origin)>340.*340. or not _load_ridges():return -1
	var base:=gate*2
	# After manual control, Enter can rejoin the current ridge. Match in 3D
	# so a trek cannot be started beneath an elevated battlement.
	var match_route:=-1
	var next:=0
	var best:=2.44*2.44
	for i in range(base,base+2):
		var pts:=_ridges[i]
		for j in range(1,pts.size()):
			var closest:=Geometry3D.get_closest_point_to_segment(start,pts[j-1],pts[j])
			var d:=closest.distance_squared_to(start)
			if d<best and absf(start.y-closest.y)<1.24:
				match_route=i
				next=j
				best=d
	if match_route>=0:
		path.append(start)
		path.append_array(_ridges[match_route].slice(next))
		return match_route
	var choice:=base+int(alternate)
	if not _approach(north,tf,start):return -1
	_line(_ridges[choice][0])
	path.append_array(_ridges[choice].slice(1))
	return choice

func toggle(player,alternate:=false)->bool:
	if player.flying or player.balcony or player.riding or player.guided:return false
	if active:
		paused=not paused
		player.velocity.x=0.
		player.velocity.z=0.
		notice.emit(("已暂停登城    Enter 继续" if paused else "继续前往"+destination)+"    WASD 接管")
		return true
	cancel()
	var idx:=_route(player,alternate)
	if idx<0:
		cancel()
		return false
	destination=NAMES[idx]
	_remaining.resize(path.size())
	_remaining[-1]=0.
	for j in range(path.size()-2,-1,-1):
		_remaining[j]=_remaining[j+1]+path[j].distance_to(path[j+1])
	meters_left=_remaining[0]
	leg=1
	active=true
	player.glance=0.
	notice.emit("步行前往"+destination+"    Shift 加速    Enter 暂停    WASD 接管")
	return true

func _look(player,dt:float,loc:Vector3)->void:
	player.glance-=dt
	if player.glance>0.:return
	var reach:=clampf(Vector2(player.velocity.x,player.velocity.z).length()*.72,2.8,4.75)
	var k:=leg
	while k<path.size()-1 and _remaining[leg]-_remaining[k]<reach:k+=1
	var aim:=path[k]-loc
	var horizontal:=Vector2(aim.x,aim.z).length()
	if horizontal<.78:return
	var heading:=atan2(-aim.x,-aim.z)
	var turn:=angle_difference(player.yaw,heading)*(1.-exp(-dt*4.7))
	player.yaw+=clampf(turn,-2.65*dt,2.65*dt)
	var pitch:=clampf(atan2(aim.y,horizontal)*.77-.079,-.51,.39)
	player.pitch=lerpf(player.pitch,pitch,1.-exp(-dt*3.1))
	player._apply_look()

func step(player,dt:float)->Vector3:
	if not active or paused:return Vector3.ZERO
	var loc:Vector3=player.position
	while leg<path.size():
		var d:=path[leg]-loc
		if Vector2(d.x,d.z).length()>.47 or absf(d.y)>1.24:break
		leg+=1
	if leg>=path.size():
		var name_of_tower:=destination
		cancel()
		notice.emit("已抵达"+name_of_tower+"    可自由走动观景")
		return Vector3.ZERO
	var delta:=path[leg]-loc
	var left:=_remaining[leg]+delta.length()
	if left<_best-.06:
		_best=left
		_stall=0.
	else:_stall+=dt
	if _stall>2.25 or delta.length_squared()>36.:
		cancel()
		notice.emit("已停止自动登城    请走回步道中央再按 Enter")
		return Vector3.ZERO
	meters_left=minf(meters_left,left)
	_look(player,dt,loc)
	return Vector3(delta.x,0.,delta.z).normalized()

