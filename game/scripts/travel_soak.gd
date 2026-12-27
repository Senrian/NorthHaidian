extends RefCounted
## Interactive-speed regression. Use --shots=... --travel-soak=1 without
## --fixed-fps, either in a real renderer or without video output. No saves.
const NE=preload("res://scripts/ne_sites.gd")
var m
var h
var p:PlayerController
var laps:=1
var rendered:=false
var limit:=16
var run_started:=0
var node_sample:=0
var base_mb:=0
var captures:=0
var resumes:=0
var cycle:=0
var leg_name:=""
var previous_update:=0
var stop:=false
var base_gpu:=0
var dry:=false
var snapshots:=0
var next_stop_check:=0

func run(host)->void:
	m=host
	p=m.player
	h=m.life
	rendered=DisplayServer.get_name()!="headless"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--travel-soak="):laps=clampi(int(arg.get_slice("=",1)),1,12)
		if arg.begins_with("--pace="):limit=clampi(int(arg.get_slice("=",1)),10,90)
		if arg=="--soak-smoke":dry=true
	DirAccess.make_dir_recursive_absolute(m._shot_dir)
	Engine.max_fps=limit
	run_started=Time.get_ticks_msec()
	m._input_ready=true
	p.use_test_drive=true
	p.frozen=false
	p.test_drive=Vector2.ZERO
	m.hud.skip_intro()
	h.reset()
	await m._wait_physics(14)
	_report("start")
	for index in laps:
		cycle=index+1
		m.daylight.set_weather([0,1,2,3][index%4])
		m.daylight.render_hour([8.7,16.49,10.3,14.3][index%4])
		for branch in [6,7,8,9]:
			await _hike(branch)
			if stop:break
			await _break()
		if stop:break
		for station in [9,10]:
			NE.arrive(h,station)
			await m._wait_physics(24)
			var v=h.highlands.lift
			var up:bool=station==9
			var key:="lift_up" if up else "lift_down"
			m._expect(h.choose()==key,"cable car button "+str(station))
			v._board(not up)
			await _ride(key,v)
			if stop:break
			m._expect(p.global_position.distance_to(NE.landing(10 if up else 9))<.48,"cabin exit "+key)
		if stop:break
		for i in [0,1,2]:
			h.reset()
			var ship=h.cruise
			p.set_view(ship.FEET[i],ship.MOORS[i]+Vector3.UP*1.61)
			await m._wait_physics(18)
			var id:String=["kunming_launch","fuhai_launch","fuhai_return"][i]
			m._expect(h.choose()==id,"ferry control "+str(i))
			ship._board(i)
			await _ride(id,ship)
			if stop:break
			m._expect(p.global_position.distance_to(ship.FEET[ship.ARRIVALS[i]])<.49,"ferry arrival "+id)
		if stop:break
		await _inspect()
		if stop:break
		var nodes:int=m.get_tree().get_node_count()
		var mem:=int(OS.get_static_memory_usage()/1048576)
		var vram:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576
		if not node_sample:
			node_sample=nodes
			base_mb=mem
			base_gpu=vram
		else:
			m._expect(nodes<node_sample+1320,"node growth across traversals "+str(nodes-node_sample))
			m._expect(mem<base_mb+360,"static memory grew "+str(mem-base_mb)+" MiB")
			m._expect(vram<base_gpu+320,"GPU usage grew "+str(vram-base_gpu)+" MiB")
		_report("lap-end")
	print("[Endurance] completed ",cycle," stopped ",stop," snapshots ",snapshots," focus resets ",resumes," failures ",m.failures)

func _report(where:String)->void:
	var now:=Time.get_ticks_msec()
	print("[Endurance] %ds lap=%d %s %s at %s scene=%d resources=%d static=%dMiB video=%dMiB fps=%d errs=%d"%[(now-run_started)/1000,cycle,leg_name,where,str(p.global_position.snapped(Vector3.ONE*.1)),m.get_tree().get_node_count(),int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),OS.get_static_memory_usage()/1048576,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576,Engine.get_frames_per_second(),m.failures.size()])
	previous_update=now
	# End gracefully if an operator needs this machine back for play.
	stop=FileAccess.file_exists(m._shot_dir.path_join("finish.txt")) or m.failures.size()>=12

func _interrupted(now:int)->bool:
	if now>=next_stop_check:
		next_stop_check=now+1000
		stop=FileAccess.file_exists(m._shot_dir.path_join("finish.txt")) or m.failures.size()>=12
	return stop

func _break()->void:
	m.window_guard.lost()
	m._expect(m.get_tree().paused,"paused after losing focus")
	await m._wait_frames(3)
	m.window_guard.regained()
	m.window_guard.resume()
	Engine.max_fps=limit
	resumes+=1
	await m._wait_frames(4)
	m._expect(not m.get_tree().paused and p.camera.current and p.camera.global_transform.is_finite(),"recovered camera")
	if rendered:await _image(false)

func _image(save:bool)->void:
	if not rendered:return
	await RenderingServer.frame_post_draw
	var img:=m.get_viewport().get_texture().get_image() as Image
	if not img or img.is_empty():
		m._expect(false,"unreadable viewport "+leg_name)
		return
	if save and captures<48:
		img.save_png(m._shot_dir.path_join("route_%02d_%d_%s.png"%[captures,cycle,leg_name]))
		captures+=1
	img.resize(27,16,Image.INTERPOLATE_BILINEAR)
	var lo:=1.
	var hi:=0.
	var avg:=.0
	for j in 16:
		for i in 27:
			var v:=img.get_pixel(i,j).get_luminance()
			hi=maxf(hi,v)
			lo=minf(lo,v)
			avg+=v/432.
	m._expect(hi-lo>.029 and avg<.967 and avg>.009,"invalid frame "+leg_name+" range "+str(Vector3(lo,hi,avg)))
	snapshots+=1

func _hike(which:int)->void:
	h.reset()
	var terrain=m.world.north
	var path:PackedVector2Array=terrain.alpine if which>=8 else terrain.valley
	var reverse:=which%2==1
	var start:=path[-1 if reverse else 0]
	var end:=path[0 if reverse else -1]
	var aim:=path[-6 if reverse else 5]
	leg_name="trail"+str(which)
	p.set_view(Vector3(start.x,terrain.height(start.x,start.y)+.12,start.y),Vector3(aim.x,terrain.height(aim.x,aim.y)+1.571,aim.y))
	h.highlands.refresh()
	p.frozen=false
	await m._wait_physics(22)
	m._expect(p.west_hike(reverse) and p.guided and p.branch==which,"trail starts "+leg_name)
	var last:=Time.get_ticks_msec()
	var prev:=-1
	var shot_mark:=0
	_report("walking")
	while p.guided and not stop:
		await m._wait_frames(5)
		var now:=Time.get_ticks_msec()
		if _interrupted(now):break
		if now-previous_update>60000:_report("progress-"+str(p.leg))
		if now-last>11000:
			if p.leg==prev:
				m._expect(false,"stuck "+leg_name+" section "+str(p.leg)+" at "+str(p.position))
				break
			prev=p.leg
			last=now
		if p.leg*4>=shot_mark*path.size():
			shot_mark+=1
			if rendered:await _image(shot_mark==3)
		if dry and p.leg>=10:break
	var d:=Vector2(p.position.x,p.position.z).distance_to(end)
	if not dry and not stop:m._expect(not p.guided and d<1.49,"trail exit "+leg_name+" remaining "+str(d))
	p.guided=false
	p.velocity=Vector3.ZERO
	await m._wait_physics(15)
	_report("landed")

func _ride(label:String,v)->void:
	leg_name=label
	var cabin:=label.begins_with("lift_")
	var started:=Time.get_ticks_msec()
	var captured:=false
	_report("started")
	while h.seated and not stop:
		await m._wait_frames(4)
		var now:=Time.get_ticks_msec()
		if dry:
			var remaining:float=46. if cabin else v.time
			for i in 70:
				if not h.seated:break
				if v.elapsed>remaining*.42 and not captured:break
				v._process(.1)
		var fraction:float=v.elapsed/(46. if cabin else v.time)
		if fraction>.42 and not captured and h.seated:
			captured=true
			await _break()
			if rendered:await _image(true)
		if _interrupted(now):
			h.stand()
			break
		if now-previous_update>45000:_report("underway")
		if now-started>210000:
			m._expect(false,"ride stalled "+label)
			h.stand()
			break
	await m._wait_physics(26)
	m._expect(not h.seated and not p.camera.top_level and p.is_on_floor(),"restore after "+label)
	_report("landed")

func _inspect()->void:
	leg_name="map"
	for slot in [28,15,136,142,152,29,131,126,139]:
		if stop:return
		m.hud.set_bigmap_visible(true,slot)
		m._update_mouse()
		await m._wait_frames(3)
		m._expect(p.frozen and m.hud.book.selected==slot,"preview selected "+str(slot))
		if m.hud.book.picture.texture==null and not dry:m._expect(false,"missing travel preview "+str(slot))
		m.hud.book.confirm()
		await m._wait_physics(27)
		m._expect(not m.hud.bigmap_visible and p.is_on_floor() and p.position.is_finite(),"map travel "+str(slot))
		if rendered:await _image(false)
		if slot==142:await _break()
	_report("fast-travel")
	leg_name="fishing"
	await h.fishing.verify(m)
	h.reset()
	NE.arrive(h,2)
	await m._wait_physics(33)
	await _break()
	_report("released")
