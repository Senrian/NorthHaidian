extends RefCounted
const DT:=1./60.
static func snap(m,tag:String)->void:
	if DisplayServer.get_name()=="headless":return
	m.player.reset_physics_interpolation()
	await m._capture(tag)
	await m.get_tree().physics_frame

static func run(m)->void:
	DirAccess.make_dir_recursive_absolute(m._shot_dir)
	var p:PlayerController=m.player
	var clock=m.daylight
	p.frozen=false
	p.use_test_drive=true
	p.set_physics_process(false)
	m.gates.set_physics_process(false)
	m.hud.set_clean_mode(true)
	clock.set_process(false)
	await m._wait_physics(4)
	clock.set_weather(1)
	for site in [50,52]:
		m._focus_landmark(site,false,false)
		clock.go_preset(3 if site==50 else 1)
		m._handle_key(KEY_ENTER)
		m._expect(p.wall_guide.active,"start at gate")
		if not p.wall_guide.active:continue
		var target:Vector3=p.wall_guide.path[-1]
		var total:float=p.wall_guide.meters_left
		var n:=0
		var mark:=0
		var ratios:=[.027,.09,.28,.55,.81,.954]
		while p.wall_guide.active and n<26000:
			p._physics_process(DT)
			n+=1
			if n%1000==0:await m.get_tree().physics_frame
			if mark<ratios.size() and p.wall_guide.meters_left<total*(1.-ratios[mark]):
				await snap(m,"wall_%d_%d"%[site,mark])
				mark+=1
		print("[Journey] gate ",site," frames ",n," offset ",target.distance_to(p.position))
		m._expect(target.distance_to(p.position)<1.3,"wall finish %d"%site)
	for t in [5.97,6.01,12.,17.99,18.01,19.66,23.99,24.01]:
		clock.render_hour(t)
		m._expect(is_finite(m.world.sun.light_energy) and m.world.sun.light_energy>=0.,"sun")
	clock.start_journey()
	var track=m.world.north
	for q in [1330,4488,5760,7182,8240,9370,10044,10990,11335,11410]:
		p.set_view(track.location(q,-1.93)+Vector3.UP*.095,track.location(q+24,-1.93)+Vector3.UP*2.7)
		for j in 24:p._physics_process(DT)
		p.bike_third_person=q in [1330,5760,8240,10044,11335]
		m._handle_key(KEY_INSERT)
		m._expect(p.begin_tour(false),"tour %d"%q)
		for j in 180:p._physics_process(DT)
		if q==11335:clock.set_weather(3)
		clock._process(.15)
		m._expect(absf(clock.hour-clock.route_hour(float(p.route_index)/float(track.road.size()-5)))<.01,"journey time")
		if q==11410:
			p.pitch=-.42
			p._apply_look()
		await snap(m,"tour_%05d"%q)
		if q in [1330,11335]:
			var point:=p.position
			var hour:float=clock.hour
			m._handle_key(KEY_F9,true)
			m._focus_landmark(0,false,false)
			clock.go_preset(0)
			clock.set_weather(0)
			m._handle_key(KEY_F10,true)
			m._expect(p.riding and p.bike_third_person and not p.touring and p.bike_speed==0.,"load ride")
			m._expect(p.position.distance_to(point)<.09 and absf(clock.hour-hour)<.005 and clock.pace==2,"load time")
			m._expect(m.world.weather==(1 if q==1330 else 3),"load weather")
			m._expect(is_equal_approx(float(track.material.get_shader_parameter("season")),1. if q==1330 else 0.),"restore foliage")
			m._handle_key(KEY_ENTER)
			m._expect(p.touring,"resume road")
	m._handle_key(KEY_T,false,true)
	m._expect(clock.pace==0,"hold")
	m._handle_key(KEY_T,false,true)
	m._expect(clock.pace==1,"tick")
	m._handle_key(KEY_T,true)
	m._expect(m.world.weather==0,"shower to sunny")


	m._focus_landmark(50,false,false)
	for j in 32:p._physics_process(DT)
	var old:=p.position
	clock.go_preset(3)
	m._handle_key(KEY_F9,true)
	m._focus_landmark(52,false,false)
	clock.go_preset(2)
	m._handle_key(KEY_F10,true)
	m._expect(not p.riding and p.position.distance_to(old)<.09 and clock.preset==3,"load walk")
