extends RefCounted
var f
var m
var h
var p
func key(code:int)->bool:
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	return h.consume(event)
func _berth(j:int)->void:
	var pos:Vector3=f.P[j]
	var dir:=Vector3.BACK if j==0 else Vector3.FORWARD
	p.set_view(pos-dir*3.732+Vector3.UP*.036,pos+dir*1.12+Vector3.UP*.782)
	await m._wait_physics(21)
	p.test_drive=Vector2(0.,1.)
	await m._wait_physics(45)
	p.test_drive=Vector2.ZERO
	await m._wait_physics(8)
	print("[Pier] ",j," on quay ",p.global_position," ",h.choose()," floor ",p.is_on_floor())
	m._expect(h.choose()=="scull"+str(j),"pier entry "+str(j))
	m._expect(p.is_on_floor() and p.position.y<.35 and p.position.distance_to(pos)<2.12,"walk pier "+str(j))
	h._last_tick=-1
	h.interact()
	m._expect(f.passage and h.seated and p.frozen,"seated on skiff "+str(j))
func run(main)->void:
	m=main
	h=m.life
	p=m.player
	f=h.ferry
	p.use_test_drive=true
	m._input_ready=true
	m.hud.set_clean_mode(true)
	DirAccess.make_dir_recursive_absolute(m._shot_dir)
	await m._wait_physics(8)
	var min_gap:=1e6
	var where:=Vector3.ZERO
	var dist:=0.
	var last:=Vector3.ZERO
	var angle:=.0
	while dist<f.maximum:
		var pos:Vector3=f.path.sample_baked(dist,true)
		var line:Vector3=f.path.sample_baked(minf(f.maximum,dist+.25),true)-pos
		if last!=Vector3.ZERO and line.length()>.11:angle=maxf(angle,last.angle_to(line))
		last=line
		for island in m.world.map_data.yuhe_islands:
			var offset:Vector2=Vector2(pos.x,pos.z)-island[0]
			var gap:float=(float((offset/island[1]).length())-1.105)*minf(island[1].x,island[1].y)
			if gap<min_gap:
				min_gap=gap
				where=pos
		m._expect(pos.x< -906.7 and pos.x> -1085.,"dike")
		dist+=.25
	print("[Pier] island margin ",min_gap," at ",where,", max yaw ",rad_to_deg(angle))
	m._expect(min_gap>3.35 and angle<.114,"clear passage")
	f.set_process(false)
	for j in 2:
		await _berth(j)
		if not f.passage:
			h.stand()
			f.board(j)
		for frame in 131:
			f.clock_s+=.04
			f._advance(.04,true,false)
		key(KEY_SPACE)
		for frame in 172:f._advance(.04,false,false)
		var stopped:float=f.distance
		for frame in 33:f._advance(.04,false,false)
		m._expect(f.at_anchor and absf(stopped-f.distance)<.005,"hold still")
		key(KEY_SPACE)
		for frame in 4321:
			f.clock_s+=.04
			f._advance(.04,true,false)
			if not f.passage:break
			if not p.camera.global_transform.is_finite():
				m._expect(false,"camera finite")
				break
		m._expect(not f.passage and not h.seated and not p.frozen,"leave boat")
		await m._wait_physics(24)
		m._expect(p.is_on_floor() and p.position.distance_to(f.P[1-j])<1.91,"other side "+str(j))
		print("[Pier] landed ",p.position," strokes ",f.count," hands ",f.hands.size())
	m._expect(f.hands.size()==2 and f.count>40 and f.rustle.size()==4,"rig and sounds")
	f.board(0)
	f._advance(.1,false,true)
	m.window_guard._input(_esc())
	m._expect(not h.seated and not f.passage and not p.camera.top_level,"exit sailing")
	f.board(0)
	key(KEY_E)
	m._expect(f.swift and f.passage and f.distance<.1,"speed change only")
	for step in 3300:
		f._advance(.04,false,false)
		if not f.passage:break
	m._expect(p.position.distance_to(f.P[1])<1.6 and not f.passage,"fast journey")
	m._input_ready=false
func _esc()->InputEventKey:
	var e:=InputEventKey.new()
	e.keycode=KEY_ESCAPE
	e.pressed=true
	return e

func photos(main)->void:
	m=main
	h=m.life
	p=m.player
	f=h.ferry
	m.hud.set_clean_mode(true)
	DirAccess.make_dir_recursive_absolute(m._shot_dir)
	p.frozen=true
	await m._wait_physics(7)
	for t in m._shot_times:
		if t<4:m.daylight.go_preset(t)
		else:m.daylight.render_hour(t/60.)
		for j in 2:
			var code:="quay"+str(j)
			if m._shot_only.size() and code not in m._shot_only:continue
			var pos:Vector3=f.P[j]
			var d:=Vector3.BACK if j==0 else Vector3.FORWARD
			p.place_free(pos-d*4.172+Vector3.UP*1.71,pos+d*3.412+Vector3.UP*.826,57.)
			f._moor(j)
			await m._capture(code+"_"+str(t))
			p.place_free(pos+d*2.727+Vector3.UP*1.463+Vector3.RIGHT*3.,pos+d*3.612+Vector3.UP*.381,54.)
			await m._capture("skiff"+str(j)+"_"+str(t))
		f._preview=true
		f.board(0)
		for shot in [["bow",.02,-.237,0.,68.],["row",.095,-.745,0.,73.],["catch",.117,-.945,0.,72.],["release",.134,-.727,0.,72.],["clasp",.18,-.658,-.251,33.],["back",.194,-1.206,2.542,71.],["lap",.208,-1.318,.035,77.],["left",.15,-.544,.871,64.],["arches",.324,-.089,-1.7,56.],["turn",.410,-.169,0.,64.],["palace",.556,-.098,1.31,48.],["narrows",.715,-.122,.016,64.],["approach",.934,-.145,.0,62.]]:
			if m._shot_only.size() and shot[0] not in m._shot_only:continue
			f.distance=f.maximum*shot[1]
			f.speed=2.21
			f.cycle={"catch":.021,"release":.497,"clasp":.356}.get(shot[0],.21)
			f._update_boat(0.)
			h._view_angles=Vector2(shot[2],f.head+shot[3])
			p.camera.fov=shot[4]
			f._update_boat(0.)
			await m._capture(shot[0]+"_"+str(t))
			if shot[0]=="turn":
				var trans:Transform3D=f.skiff.global_transform
				p.camera.global_position=trans*Vector3(.521,2.25,5.261)
				p.camera.look_at(trans*Vector3(0.,.477,.36))
				f.set_process(false)
				await m._capture("astern_"+str(t))
				f.set_process(true)
		h.stand()
		f._preview=false
