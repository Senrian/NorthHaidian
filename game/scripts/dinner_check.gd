extends RefCounted
## Isolated test layout. Use the player's actual movement, line of sight and
## interaction dispatcher. Animation checks use game time and tween progress.
const EAST:=Vector3(2.318,.152,-.893)
const SEAT:=Vector3(2.378,.152,-.029)
const UP:=Vector3.UP
var m
var h
var p
var e
var k
var dish
var tree:SceneTree
var yard:Vector3
var room:Vector3
var scenes:=false
var index:=-1
var key:=""
var failed:=false

func run(app)->void:
	m=app
	h=m.life
	p=m.player
	e=h.yard.editor
	k=h.yard.kitchen
	dish=k.greens
	tree=m.get_tree()
	yard=h.yard.global_position
	room=k.global_position
	scenes=OS.get_cmdline_user_args().has("--dinner-scenes")
	if not e._test:
		m._expect(false,"dinner test requires an isolated layout")
		return
	# Choose the vegetable bed nearest the cross path, regardless of the
	# order of other courtyard furniture.
	for j in e.records.size():
		var r:Array=e.records[j]
		if r[0]!=6:continue
		if index==-1 or r[2]<e.records[index][2]:index=j
	if index<0:
		m._expect(false,"courtyard has no vegetable bed")
		return
	key="yard_entry"+str(index)
	print("[Dinner] bed ",index," at ",e.records[index]," shots ",scenes)
	if scenes:
		DirAccess.make_dir_recursive_absolute(m._shot_dir)
		m.hud.set_clean_mode(true)
		var hour:float=m._shot_times[0] if m._shot_times.size()>0 else .0
		if hour<4.:m.daylight.go_preset(int(hour))
		else:m.daylight.render_hour(hour/60.)
	p.frozen=false
	p.use_test_drive=true
	p.test_drive=Vector2.ZERO
	m._input_ready=true
	await _grow()
	if not failed:await _enter()
	if not failed:await _cook()
	p.test_drive=Vector2.ZERO
	m._input_ready=false
	print("[Dinner] harvested ",e.harvest," spent ",e.spent," stage ",dish.stage," failures ",m.failures)

func _check(condition:bool,what:String)->bool:
	if condition:return true
	failed=true
	m._expect(false,"dinner "+what)
	return false

func _delay(seconds:float)->void:
	await tree.create_timer(seconds).timeout

func _until(condition:Callable,seconds:float,reason:String)->bool:
	var limit:=tree.create_timer(seconds)
	while not condition.call() and limit.time_left>0.:
		await tree.process_frame
	return _check(bool(condition.call()),reason)

func _aim(point:Vector3)->void:
	p._look_from(p.camera.global_position,point,p.BASE_FOV)

func _walk(target:Vector3)->bool:
	var d:Vector3=target-p.global_position
	d.y=.0
	if d.length()<.149:return true
	var dir:=d.normalized()
	_aim(p.camera.global_position+dir*3.-UP*.49)
	var limit:=tree.create_timer(2.1+d.length()*.347,true,true)
	p.test_drive=Vector2(0.,1.)
	while limit.time_left>0.:
		# The actual controller coasts after releasing W. Brake early based
		# on measured speed, even on a GPU running several ticks per draw.
		var remaining:float=(target-p.global_position).dot(dir)
		var speed:float=maxf(.0,p.velocity.dot(dir))
		if remaining<=maxf(.041,speed*.09):break
		await tree.physics_frame
	p.test_drive=Vector2.ZERO
	await _delay(.426)
	var miss:Vector3=p.global_position-target
	var clear:bool=Vector2(miss.x,miss.z).length()<.31 and p.is_on_floor()
	print("[Dinner] walk ",p.global_position-yard," error ",miss)
	return _check(clear,"walk to "+str(target-yard)+" miss "+str(miss))

func _press(id:String)->bool:
	if not _check(h.actions.has(id),"missing "+id):return false
	_aim(h.actions[id].point)
	var answer:String=h.choose()
	print("[Dinner] E ",id," chose ",answer," at ",p.global_position-yard)
	if not _check(answer==id,"expected "+id+" got "+answer):return false
	h._last_tick=-1
	return _check(h.interact(),"interaction "+id)

func _growing()->bool:
	return await _until(func():return not e.effects[index].get("growing",false),3.4,"leaf animation stalled")

func _grow()->void:
	var base:Vector3=e.nodes[index].global_position
	var path:=Vector3(base.x,yard.y+.048,yard.z+6.429)
	p.set_view(path,base)
	await _delay(.45)
	if not await _walk(base+Vector3(.0,.0,-1.372)):return
	if not _check(e.stock()==0 and not h.actions.wok_greens.enabled,"empty stove before picking"):return
	if e.records[index][4]==0:
		if not _press(key) or not await _growing():return
	if e.records[index][4]==1:
		if not _press(key):return
		if not _check(e.effects[index].get("growing",false),"watering begins"):return
		if not await _growing():return
		await _delay(.231)
	var fx:Dictionary=e.effects[index]
	if not _check(e.records[index][4]==2 and fx.greens.get_shader_parameter("growth")>.99 and fx.soil.get_shader_parameter("wet")>.99,"wet mature crop"):return
	if scenes:
		await _photo("dinner_crop",base+Vector3(1.932,1.083,-1.779),base+Vector3(.121,.347,-.021),43.)
		await _photo("dinner_leaf",base+Vector3(.773,.619,-.962),base+Vector3(.448,.312,-.314),41.)
		await _photo("dinner_marker",base+Vector3(1.423,.698,-1.181),base+Vector3(.765,.437,-.432),39.)
	if not _press(key):return
	if not _check(e.stock()==1 and e.harvest==1 and e.records[index][4]==0 and dish.leaves.visible,"harvest to kitchen"):return
	if scenes and _wanted("dinner_pick"):
		var item:Node=e.nodes[index].get_node_or_null("FreshHarvest")
		if item:
			var pickup:Tween=item.get_meta("pickup")
			await _delay(.831)
			if pickup.is_running():
				pickup.pause()
				await m._capture("dinner_pick")
				pickup.play()
	# Reseeding must not award more food.
	if not _press(key) or not await _growing():return
	if not _check(e.records[index][4]==1 and e.stock()==1,"replant"):return
	if not await _walk(path):return
	await _walk(Vector3(room.x,path.y,path.z))

func _enter()->void:
	if not await _walk(room+Vector3(0.,.04,4.514)):return
	if not _press("wok_door"):return
	if not await _until(func():return k.door_open and not k.door_busy,3.27,"kitchen door"):return
	if not await _walk(room+Vector3(.0,.152,-.872)):return
	_aim(h.actions.wok_stove.point)
	if not _check(h.zone_at(p.camera.global_position)=="wok_room" and h.choose()=="wok_stove","unobstructed pancake stove"):return
	if not await _walk(room+EAST):return
	if scenes:
		if not await _until(func():return k._all_ready,12.,"kitchen props"):return
		await _photo("dinner_prep",room+Vector3(2.036,1.655,-1.079),room+Vector3(2.259,1.102,-2.097),46.)


func _cook()->void:
	for i in 5:
		if i==3:
			if not await _walk(room+SEAT):return
			if not _check(dish.plate.visible and k.hands[0].visible and k.hands[1].visible,"plate held on walk to table"):return
		if not _check(dish.stage==i and not dish.busy,"ready to cook step "+str(i)):return
		if not _press("wok_greens"):return
		if not _check(dish.busy and not h.actions.wok_greens.enabled and e.spent==1 and e.stock()==0 and e.harvest==1,"single basket step "+str(i)):return
		if scenes:
			match i:
				0:await _gesture("dinner_sieve",.419,Vector3(2.392,1.71,-1.013),Vector3(2.06,1.219,-2.104),44.)
				1:await _gesture("dinner_drizzle",.769,Vector3(1.561,1.566,-1.263),Vector3(1.807,1.133,-2.042),39.)
				3:await _gesture("dinner_serve",.573,Vector3(2.378,1.753,-.026),Vector3(2.402,1.112,.833),52.)
				4:await _gesture("dinner_taste",.371,Vector3(2.382,1.745,.017),Vector3(2.431,1.167,.886),46.)
		if not await _until(func():return not dish.busy,dish.TIMES[i]+2.37,"cooking stalled "+str(i)):return
		var expected:=(i+1)%5
		if not _check(e.meal_stage==expected and dish.stage==expected,"recipe step "+str(i)):return
		match i:
			0:
				if not _check(dish.steam.visible and dish._boil>.99,"steam"):return
				if scenes:await _photo("dinner_simmer",room+Vector3(2.089,1.642,-1.578),room+Vector3(2.343,1.201,-2.083),43.)
			1:
				if not _check(dish.garnish.visible and not dish.steam.visible,"garlic sauce"):return
				if scenes:await _photo("dinner_dressed",room+Vector3(1.926,1.359,-1.555),room+Vector3(1.744,1.038,-2.011),37.)
			3:
				if not _check(dish.plate.position.distance_to(dish.TABLE)<.002 and not k.hands[0].visible,"on table"):return
				if scenes:await _photo("dinner_window",room+Vector3(2.694,1.366,.271),room+Vector3(2.396,1.066,.991),42.)
	if not _check(not h.actions.wok_greens.enabled and not dish.leaves.visible and e.stock()==0,"finished dish"):return
	if not await _walk(room+Vector3(.103,.152,-.946)):return
	_aim(h.actions.wok_stove.point)
	_check(h.choose()=="wok_stove" and k.recipe==0,"pancake recipe still available")

func _wanted(tag:String)->bool:
	return m._shot_only.is_empty() or tag in m._shot_only

func _gesture(tag:String,phase:float,eye:Vector3,look:Vector3,fov:float)->void:
	if not _wanted(tag):return
	# Keep one instant of the same real gesture for all of the capture's
	# antialiasing frames. No assumptions about a fixed frame rate.
	if not await _until(func():return dish.progress>=phase or not dish.busy,dish.TIMES[dish.stage]+1.,"photo "+tag):return
	if not dish.busy:return
	dish.gesture.pause()
	var actual:float=dish.progress
	await _photo(tag,room+eye,room+look,fov,phase)
	dish._work(actual)
	dish.gesture.play()

func _photo(tag:String,eye:Vector3,look:Vector3,fov:float,phase:=-1.)->void:
	if not _wanted(tag):return
	var pos:Vector3=p.global_position
	var rot:Vector2=Vector2(p.yaw,p.pitch)
	var head:Vector3=p.head.position
	var lens:float=p.camera.fov
	var speed:Vector3=p.velocity
	p.frozen=true
	p.place_free(eye,look,fov)
	p.reset_physics_interpolation()
	if phase>=.0:dish._work(phase)
	await m._capture(tag)
	p.global_position=pos
	p.yaw=rot.x
	p.pitch=rot.y
	p._apply_look()
	p.head.position=head
	p.velocity=speed
	p.camera.fov=lens
	p._fov_now=lens
	p.reset_physics_interpolation()
	p.frozen=false
