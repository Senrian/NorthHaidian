extends Node3D
const Sites = preload("res://scripts/lake_sites.gd")
var h
var rules := preload("res://scripts/lake_rules.gd").read()
var skiff := preload("res://scripts/lake_skiff.gd").new()
var structures := preload("res://scripts/lake_build.gd").new()
var overlay := preload("res://scripts/lake_hud.gd").new()
var race := -1
var gates := PackedVector2Array()
var index := 0
var elapsed := 0.
var rolling := false
var flags := Node3D.new()
var buoy := Node3D.new()
var clock := 0.

func install(hub)->void:
	h=hub
	name="LakeJourney"
	h.add_child(self)
	skiff.prepare(self)
	structures.install(self)
	overlay.install(self)
	_marks()

func _marks()->void:
	add_child(flags)
	add_child(buoy)
	flags.hide()
	buoy.hide()
	# A pair of striped spars on the water, pennants on the verge on land.
	for boat in [false,true]:
		var g:=Geo.new(structures.mats)
		var span:float=rules.gateRadiusM if boat else 3.41
		for side:float in [-1.,1.]:
			var p:=Vector3(side*span,0,0)
			if boat:
				g.cyl("persimmon",.21,.494,.62,p-U*.12,14)
				g.torus("flax",.344,.047,p+U*.22)
			g.cyl("paint",.041,.064,3.61,p-U*.42,10)
			for j in 6:g.cyl("flax" if j%2 else "persimmon",.078,.078,.231,p+U*(.4+j*.232),8)
			g.box("lacquer",Vector3(.638,1.146,.073),p+Vector3(.32*side,2.55,0))
			for sign_:float in [-1.,1.]:
				g.box("lit",Vector3(.384,.096,.087),p+Vector3(.32*side,2.55+.109*sign_,0),0,0,sign_*side*.71)
			g.sphere("lit",.121,p+U*3.21)
		g.commit(buoy if boat else flags,"Markers")

const U := Vector3.UP

func suspended()->bool:
	return h.hud.bigmap_visible or h.hud.guide_visible or h.main.window_guard.active or h.main.atlas_open or h.modal!=""

func arrive(i:int,from_water:=false)->void:
	h.reset()
	h.main.daylight.detach_route()
	h.main._mouse_free=false
	h.main._update_mouse()
	var p:Vector3=Sites.landing(i)
	h.hud.skip_intro()
	if i>=Sites.PIERS.size():
		_start_bike(i-Sites.PIERS.size())
		return
	var aim:=Sites.world_point(Sites.PIERS[i],Sites.DECK+1.34)
	if i==1:aim=structures.posts[i].to_global(Vector3(4.9,1.56,-.4))
	if i==0 and not from_water:aim=Sites.world_point(Vector2(-10,54),.014)
	h.player.set_view(p,aim)
	skiff._moor(i)
	h.hud.arrival("芦雪潭   /   "+Sites.NAMES[i],"E 上船    R 短线    Shift + R 环湖" if i==0 else "E 互动    在两根灯桩之间可再次登船")
	if from_water:h.hud.book.entered(Sites.FIRST+i)
	h._next=0.
	h._last_cue=""

func status()->String:
	var bits:int=h.market.account.data.lake_lights
	if bits==15:return "四盏灯已亮　·　到湖心登高看夜景"
	if bits==7:return "三岸已亮　·　去湖心灯台点主灯"
	var todo:=PackedStringArray()
	for j in 3:
		if not bits & (1<<j):todo.append(["水车","铜钟","风铃"][j])
	return "巡湖  %d / 3    还差 "%(3-todo.size())+"、".join(todo)

func activate(i:int)->String:
	if i==0:
		h.note("船行的值班簿","小满，今晚劳你替我走一趟。东边开水车，北边敲钟，西滩解开风铃。三处灯都亮了，划到湖心点主灯，抽屉里给你留了 %d 元。\n\n%s\n\n走木道也能到三岸。登船后按 R 参加绕灯练习，Shift + R 挑战环潭长桨。按 M 选「山湖」参加西山骑行。"%[rules.beaconRewardYuan,status()])
		return ""
	var wallet=h.market.account
	var lit:=bool(int(wallet.data.lake_lights)&(1<<(i-1)))
	if not lit:
		var msg:String=wallet.lake_light(i,rules.beaconRewardYuan)
		if not wallet.last_ok:return msg
		structures._sync()
		h.sound(["","hammer","bell","bell","click"][i],h.player.position)
		if i==2:structures.struck=rules.noticeSec
		return msg if i==4 else msg+"　·　"+status()
	match i:
		1:h.sit(structures.posts[1].to_global(Vector3(2.14,1.52,-4.2)),structures.wheel.global_position)
		2:
			structures.struck=rules.noticeSec
			h.sound("bell",h.player.position)
		3:h.sound("bell",h.player.position)
		4:h.sit(Sites.world_point(Vector2(0,-1.62),8.07),Sites.world_point(Sites.PIERS[2],1.6))
	return status()

func _start_bike(j:int)->void:
	var road=h.world.west
	var row:Array=Sites.RACES[j]
	var p:Vector3=Sites.WEST.landing(row[1])
	var b:Vector3=Sites.WEST.landing(row[2])
	var first:int=road.nearest_index(Vector2(p.x,p.z))
	var last:int=road.nearest_index(Vector2(b.x,b.z))
	var start:Vector2=road.road[first]
	var front:Vector2=road.road[first+5]
	h.player.set_view(Vector3(start.x,road.height(start.x,start.y)+.06,start.y),Vector3(front.x,road.height(front.x,front.y)+1.43,front.y))
	h.player.toggle_bike()
	gates.clear()
	var span:=0.
	for k in range(first+1,last+1):
		span+=road.road[k].distance_to(road.road[k-1])
		if (span>=rules.courseSpacingM and last-k>rules.bikeGateRadiusM) or k==last:
			gates.append(road.road[k])
			span=0.
	_start(j+2)
	h.hud.arrival(row[0],"W 起步计时    A / D 转向    Shift 加速    空格刹车    R 退赛")

func start_water(id:int)->void:
	if not skiff.passage:return
	if skiff.dock()!=0:
		h.hud.show_toast("请回到南埠船行，从灯桩前出发",rules.noticeSec)
		return
	skiff._moor(0)
	skiff.quiet=false
	skiff.guide_pier=-1
	h._view_angles=Vector2(-.16,0)
	gates=PackedVector2Array(Sites.WATER[id])
	_start(id)

func _start(id:int)->void:
	race=id
	index=0
	elapsed=0.
	rolling=false
	_show_gate()

func cancel()->void:
	race=-1
	flags.hide()
	buoy.hide()

func _show_gate()->void:
	var q:=gates[index]
	var v:Vector2
	if race<2:
		buoy.show()
		buoy.position=Sites.world_point(q)
		v=q-(gates[index-1] if index>0 else skiff.at)
		buoy.rotation.y=atan2(v.x,v.y)
	else:
		var road=h.world.west
		var k:int=road.nearest_index(q)
		v=road.road[mini(k+3,road.road.size()-1)]-road.road[maxi(0,k-3)]
		flags.show()
		flags.position=Vector3(q.x,road.height(q.x,q.y),q.y)
		flags.rotation.y=atan2(v.x,v.y)

func check_gate(p:Vector2,dt:float)->void:
	if race<0:return
	if not rolling:
		if absf(skiff.speed if race<2 else h.player.bike_speed)<.01:return
		rolling=true
	elapsed+=dt
	if p.distance_to(gates[index])>(rules.gateRadiusM if race<2 else rules.bikeGateRadiusM):return
	index+=1
	h.sound("click",h.player.camera.global_position)
	if index<gates.size():
		_show_gate()
		return
	var time_ms:=maxi(1,roundi(elapsed*1000.))
	var msg:String=h.market.account.race_result(race,time_ms,rules)
	h.hud.show_toast(Sites.TITLES[race]+"    "+duration(time_ms)+"    "+msg,rules.noticeSec)
	cancel()

static func duration(ms:int)->String:
	return "%02d:%02d.%02d"%[ms/60000,(ms/1000)%60,(ms/10)%100]

func consume(ev:InputEvent)->bool:
	if suspended():return false
	if skiff.passage:return skiff.read_key(ev)
	if race>=2 and ev is InputEventKey and ev.pressed:
		if ev.keycode==KEY_R and not ev.echo:
			cancel()
			h.hud.show_toast("已结束计时，可继续自由骑行")
			return true
		if ev.keycode in [KEY_ENTER,KEY_KP_ENTER]:
			h.hud.show_toast("计时中请手动骑行    R 退赛后可开自动巡游")
			return true
	return false

func _physics_process(dt:float)->void:
	if race<2 or suspended():return
	var p:PlayerController=h.player
	if not p.riding or p.touring or p.flying:
		cancel()
		return
	check_gate(Vector2(p.position.x,p.position.z),dt)

func _process(dt:float)->void:
	if suspended():return
	clock+=dt
	if buoy.visible:
		buoy.position.y=Sites.ORIGIN.y+.044*sin(clock*2.75)
		buoy.rotation.z=.012*sin(clock*1.53)
