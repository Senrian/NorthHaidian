extends RefCounted
const S = preload("res://scripts/lake_sites.gd")

func run(m)->void:
	var p:PlayerController=m.player
	var h=m.life
	var lake=h.lake
	var boat=lake.skiff
	var book=m.hud.book
	var wallet=h.market.account
	var graphics:=DisplayServer.get_name()!="headless"
	m._input_ready=true
	p.use_test_drive=true
	DirAccess.make_dir_recursive_absolute(m._shot_dir)
	if not "--lake" in OS.get_cmdline_user_args():m._focus_landmark(0,false,true)
	await m._wait_physics(12)
	m.preview_stop("lake",0)
	m._expect(book.filtered.size()==8 and book.selected==S.FIRST,"lake map")
	if graphics:await m._capture("tarn_map")
	book.confirm()
	await m._wait_physics(18)
	m._expect(h.choose()=="tarn_boat0","boarding prompt on arrival")
	m._expect(h.interact() and boat.passage and p.frozen,"embark")
	var old:Vector2=boat.at
	var key:=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_N
	m._expect(boat.read_key(key) and boat.guide_pier==0,"choose home pier")
	key.keycode=KEY_H
	m._expect(boat.read_key(key) and boat.quiet,"hide boat overlay")
	boat.read_key(key)
	m._expect(not boat.quiet,"restore boat overlay")
	key.keycode=KEY_N
	boat.read_key(key)
	key.keycode=KEY_M
	m._expect(boat.read_key(key) and lake.suspended() and book.selected==S.FIRST+1,"map from boat")
	await m._wait_frames(3)
	m._expect(boat.at==old and boat.passage,"boat paused")
	book._close()
	boat.set_process(false)
	m._expect(boat.passage and not lake.suspended(),"resume without landing")
	# Compare a one-second glide with a deliberate stop from the same speed.
	for j in 120:boat.steer(1./60.,1.,0.,false)
	for j in 60:boat.steer(1./60.,0.,0.,false)
	m._expect(boat.speed>1. and boat.drive<.01,"glide with feathered oars")
	boat.at_anchor=true
	for j in 60:boat.steer(1./60.,0.,0.,false)
	m._expect(boat.speed==0.,"skiff brake")
	boat._moor(0)
	for j in 110:boat.steer(1./60.,-1.,0.,false)
	m._expect(boat.bump and boat.reverse_bump and boat._allowed(boat.at),"stern contact")
	boat._moor(0)
	m._expect(m.world.west.copses.size()>0,"load hillside forest")
	for j in 2:
		lake.start_water(j)
		if graphics:
			m.hud.set_mouse_captured(true)
			h._view_angles.x=-.32
			boat._pose(0.)
			boat._pose(.2)
			await m._capture("regatta"+str(j))
			if j==0:
				await _measure(m,"南埠起桨")
				lake.cancel()
				boat.guide_pier=1
				await m._capture("navigator")
				boat.quiet=true
				await m._capture("rowing")
				lake.start_water(j)
		var count:=0
		while lake.race>=0 and count<18000:
			var aim:Vector2=lake.gates[lake.index]-boat.at
			var diff:=Vector2(-sin(boat.head),-cos(boat.head)).angle_to(aim)
			boat.steer(1./60.,1. if absf(diff)<.9 else 0.,clampf(diff*2.,-1.,1.),true)
			count+=1
		print("[LakeCheck] regatta ",j," frames ",count," at ",boat.at," index ",lake.index)
		m._expect(lake.race<0 and wallet.data.lake_times.has(str(j)),"water course "+str(j))
		h.stand()
		boat.board(0)
	h.stand()
	var coins:int=wallet.data.coins
	lake.activate(4)
	m._expect(wallet.data.coins==coins and wallet.data.lake_lights==0,"locked beacon")
	for i in S.PIERS.size():
		m.preview_stop("lake",i)
		book.confirm()
		await m._wait_physics(15)
		m._expect(p.is_on_floor() and p.position.distance_to(S.landing(i))<.18,"pier floor "+str(i))
		boat.board(i)
		m._expect(boat._allowed(boat.at) and boat.dock()==i,"valid berth "+str(i))
		boat.land()
		await m._wait_physics(10)
		m._expect(not p.frozen and not h.seated and book.visited(S.FIRST+i),"shore "+str(i))
		if i>0:
			var obj:Vector3=h.actions["tarn_task%d"%i].point
			p.set_view(obj+Vector3.FORWARD.rotated(Vector3.UP,S.YAW[i])*1.95+Vector3.UP*(S.landing(i).y-obj.y),obj)
			await m._wait_physics(10)
			m._expect(h.choose()=="tarn_task%d"%i,"task accessible "+str(i))
			lake.activate(i)
	m._expect(wallet.data.coins==coins+lake.rules.beaconRewardYuan and wallet.data.lake_lights==15,"beacon reward")
	wallet.lake_light(4,lake.rules.beaconRewardYuan)
	m._expect(wallet.data.coins==coins+lake.rules.beaconRewardYuan,"no duplicate payout")
	if graphics:
		boat.set_process(true)
		await photos(m)
	if not graphics:await _walk_ring(m)
	for j in 3:
		m.preview_stop("lake",j+5)
		book.confirm()
		await m._wait_physics(16)
		m._expect(p.riding and lake.race==j+2 and p.is_on_floor(),"start ride "+str(j))
		m._expect(not lake.rolling,"wait for first pedal")
		p.test_drive=Vector2(0,1)
		await m._wait_physics(12)
		p.test_drive=Vector2.ZERO
		m._expect(lake.rolling and lake.index==0,"timing "+str(j))
		if graphics:
			m.hud.set_mouse_captured(true)
			await m._capture("ride"+str(j))
			if j==1:await _measure(m,"松林越岭")
		print("[LakeCheck] bike ",j," gates ",lake.gates.size())
		if OS.get_cmdline_user_args().has("--drive") and not graphics:
			await _drive(m)
		else:
			for gate in lake.gates:lake.check_gate(gate,1.)
		m._expect(lake.race==-1 and wallet.data.lake_times.has(str(j+2)),"bike finish "+str(j))
	_test_save(m)
	print("[LakeCheck] ",wallet.data.lake_times," errors ",m.failures)

func _test_save(m)->void:
	var wallet=preload("res://scripts/life_account.gd").new()
	var path:String=m._shot_dir.path_join("lake-ledger.json")
	wallet.load_slot("")
	var old:Dictionary=wallet.data.duplicate(true)
	old.erase("lake_lights")
	old.erase("lake_times")
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	wallet.load_slot(path)
	m._expect(not wallet.blocked and wallet.data.lake_lights==0,"old ledger migration")
	wallet.lake_light(2,48)
	wallet.race_result(3,4230,m.life.lake.rules)
	wallet.load_slot(path)
	m._expect(wallet.data.lake_lights==2 and wallet.data.lake_times["3"]==4230,"saved progress and time")

func photos(m)->void:
	var p:PlayerController=m.player
	var h=m.life
	p.set_physics_process(false)
	m.hud.set_clean_mode(true)
	h.ui.hide()
	for row in [
		["harbour",Vector3(-21,3.36,56),Vector3(-6,1.8,72),50.,0],
		["morning",Vector3(-18,1.21,57),Vector3(-5,2.28,71),49.,3],
		["bell",Vector3(4,1.76,-66),Vector3(1,2.84,-73),59.,1],
		["mill",Vector3(120,2.4,-15),Vector3(135,1.92,0),51.,3],
		["tea",Vector3(9,2.7,-58),Vector3(0,2.62,-72),48.,0],
		["camp",Vector3(-124,2.61,9),Vector3(-138,1.96,0),50.,1],
		["light",Vector3(15,2.21,19),Vector3(0,4.74,0),45.,1],
		["lake",Vector3(-99,82,137),Vector3(0,0,-15),58.,0],
		["evening",Vector3(6,2.38,-26),Vector3(0,3.62,0),44.,2],
		["causeway",Vector3(44,2.36,69.7),Vector3(72,1.5,62),58.,3],
		["inlet",Vector3(-14.8,.74,63.4),Vector3(-9,1.64,70),63.,0],
		["rainmill",Vector3(125,2.31,-13),Vector3(131,1.99,-5),46.,0]
	]:
		if row[0]=="rainmill":m.daylight.set_weather(3)
		m.daylight.go_preset(row[4])
		p.place_free(S.ORIGIN+row[1],S.ORIGIN+row[2],row[3])
		await m._wait_frames(12)
		await m._capture(row[0])
		if row[0]=="mill":await _measure(m,"东湾水车")
	p.set_physics_process(true)
	m.daylight.set_weather(0)
	m.daylight.go_preset(0)
	m.hud.set_clean_mode(false)
	h.ui.show()

func _walk_ring(m)->void:
	var p:PlayerController=m.player
	p.set_view(S.world_point(S.ring(0.),S.DECK),S.world_point(S.ring(.1),S.DECK+1.5))
	await m._wait_physics(15)
	p.set_physics_process(false)
	var steps:=0
	var passed:=0
	for i in range(1,1025):
		var point:=S.ring(i/256.)
		# Pass on the lake side of the notice board and the bell.
		if point.y>60.:point.y-=1.06*(1.-smoothstep(2.,4.5,absf(point.x+9.)))
		if point.y< -60.:point.y+=.82*(1.-smoothstep(1.21,2.28,absf(point.x)))
		var target:=S.world_point(point,S.DECK)
		for k in 45:
			var diff:=target-p.position
			if diff.length()<.33:break
			p.yaw=atan2(-diff.x,-diff.z)
			p.rotation.y=p.yaw
			p.test_drive=Vector2(0,1)
			p._physics_process(1./60.)
			steps+=1
		if target.distance_to(p.position)>.6:
			print("[Tarn] blocked ",i," ",p.position," target ",target)
			break
		passed=i
	p.test_drive=Vector2.ZERO
	p.set_physics_process(true)
	m._expect(passed==1024,"boardwalk loop")
	print("[Tarn] walk ",passed," / 1024  steps ",steps)

func _drive(m)->void:
	var p:PlayerController=m.player
	var lake=m.life.lake
	var w=m.world.west
	p.set_physics_process(false)
	lake.set_physics_process(false)
	p.test_boost=true
	var steps:=0
	p.western_tour=true
	p.reverse_route=false
	p.route_index=w.nearest_index(Vector2(p.position.x,p.position.z))
	while lake.race>=0 and steps<45000:
		var input:=p._autopilot(1./60.,true)
		p.test_drive=input
		p._physics_process(1./60.)
		lake._physics_process(1./60.)
		steps+=1
		if steps%480==0:
			w.sync(Vector2(p.position.x,p.position.z))
			await m.get_tree().physics_frame
	print("[Tarn] ride ",lake.index," / ",lake.gates.size()," steps ",steps)
	p.test_boost=false
	p.test_drive=Vector2.ZERO
	p.set_physics_process(true)
	lake.set_physics_process(true)

func _measure(m,location:String)->void:
	if not "--lake-bench" in OS.get_cmdline_user_args():return
	var timings:=PackedFloat32Array()
	var before:=Time.get_ticks_usec()
	for frame in m._shot_frames:
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		if frame>0:timings.append((now-before)*.001)
		before=now
	if timings.is_empty():return
	timings.sort()
	var middle:=timings[timings.size()/2]
	print("[LakeBench] %s %d frames median %.2f ms p95 %.2f ms, %.1f fps equivalent"%[location,timings.size(),middle,timings[floori(timings.size()*.95)],1000./maxf(middle,.001)])
