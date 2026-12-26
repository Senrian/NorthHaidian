extends RefCounted
static func _key(h,k:int)->bool:
	var ev:=InputEventKey.new()
	ev.keycode=k
	ev.pressed=true
	return h.consume(ev)

static func run(m)->void:
	var h=m.life
	h.travel_page=1
	var a=h.acoustics
	var b=h.hand
	var p=m.player
	p.use_test_drive=true
	m._input_ready=true
	var o:Vector3=b.O
	DirAccess.make_dir_recursive_absolute(m._shot_dir)
	m._expect(h.actions.size()>=31 and h.stops.size()==10,"visit catalog")
	m._expect(a.bank.size()==13 and b.tape.stream.get_length()>25.,"audio bank")
	m._expect(str(p.bike._motor.bus)=="Ride" and str(p.bike._wind.bus)=="Ride","bike mixer")
	for i in a.NAMES.size():
		var old:float=a.levels[i]
		a.level(i,.27,false)
		var db:float=AudioServer.get_bus_volume_db(AudioServer.get_bus_index(a.NAMES[i]))
		m._expect(absf(db-linear_to_db(.27))<.01,"volume "+str(i))
		a.level(i,old,false)
	for i in 7:
		_key(h,KEY_COMMA)
		m._expect(h.modal=="guide" and p.frozen,"open guide")
		var index:int=h.guide_ids.find(h.stops.keys()[i])
		h.itinerary.select(index)
		m._expect(m.hud.book.selected==80+index and p.frozen,"room preview")
		m.hud.book.confirm()
		await m._wait_physics(19)
		var s:Dictionary=h.stops[h.stops.keys()[i]]
		print("[VisitQA] ",s.name," ",p.position," ",p.is_on_floor()," ",h.choose())
		m._expect(h.modal=="" and not p.frozen and m.hud.hud_root.visible,"close guide")
		m._expect(p.is_on_floor() and p.position.distance_to(s.pos)<.7,s.name+" footing")
	for i in 4:
		m._expect(h.choose()=="hut_build","face bench "+str(i))
		h._last_tick=-1
		h.interact()
		await m._wait_physics(58)
		m._expect(b.progress==i+1 and not b.busy and b.steps[i+1].visible,"building stage "+str(i+1))
		print("[VisitQA] built ",b.progress)
	m._expect(h.zones.has("hut_studio"),"studio roof")
	h._last_tick=-1
	h.interact()
	m._expect(b.variant==1,"restain")
	p.set_view(o+Vector3(0.,.04,-4.76),o+Vector3(0.,1.3,-2.55))
	await m._wait_physics(12)
	p.test_drive=Vector2(0,1)
	await m._wait_physics(57)
	p.test_drive=Vector2.ZERO
	print("[VisitQA] closed ",p.position-o," ",h.choose())
	m._expect(p.position.z<o.z-2.52 and h.choose()=="hut_door","closed door")
	h._last_tick=-1
	h.interact()
	await m._wait_physics(45)
	m._expect(b.shutter and b.entry.collision_layer==0,"open door")
	p.test_drive=Vector2(0,1)
	await m._wait_physics(46)
	p.test_drive=Vector2.ZERO
	await m._wait_physics(22)
	print("[VisitQA] inside ",p.position-o," ",a.zone_id," lowpass ",a.outside.cutoff_hz)
	m._expect(a.zone_id=="hut_studio" and a.indoor>.93 and a.outside.cutoff_hz<1800. and p.is_on_floor(),"enter and hear room")
	p.test_drive=Vector2(0,-1)
	await m._wait_physics(67)
	p.test_drive=Vector2.ZERO
	await m._wait_physics(55)
	print("[VisitQA] outside ",p.position-o)
	m._expect(p.position.z<o.z-3.5 and a.indoor<.1,"leave studio")
	m.daylight.go_preset(2)
	m.daylight.set_weather(3)
	a.silent=false
	for item in [["lamp",-1.16,-1.25],["show",1.314,-.948],["photo",-2.16,.37],["tape",-.13,1.06],["notes",-1.49,.92],["shade",2.5,.035],["seat",.57,1.14],["camera",1.45,-1.25]]:
		var id:String="hut_"+item[0]
		p.set_view(o+Vector3(item[1],.142,item[2]),h.actions[id].point)
		await m._wait_physics(18)
		print("[VisitQA] ",id," ",h.choose()," ",p.position-o)
		m._expect(h.choose()==id and p.is_on_floor(),"reach "+id)
		h._last_tick=-1
		h.interact()
		match item[0]:
			"lamp":m._expect(not b.indoor_light,"lamps off")
			"show":
				m._expect(b.showing and b.spools.size()==2,"projector")
				b._play_slides(5.77)
				m._expect(b.current==1,"advance film")
			"photo":m._expect(b.current==1,"change print")
			"tape":m._expect(b.track_on,"tape")
			"notes":
				m._expect(h.modal=="page","notebook")
				_key(h,KEY_E)
			"shade":
				await m._wait_physics(54)
				m._expect(b._shade.scale.y>.99,"blinds")
			"seat","camera":
				m._expect(h.seated and p.frozen and p.camera.top_level,"take seat "+id)
				m.window_guard.pause()
				m._expect(m.get_tree().paused,"pause")
				m.window_guard.resume()
				m._expect(not m.get_tree().paused and h.seated,"resume stays seated")
				if h.photograph:
					for q in [1,2,0]:
						_key(h,KEY_C)
						m._expect(h.ears.is_current() and b.lens==q and h.photograph and p.camera.global_position.distance_to(b.SIGHTS[q][1])<.01,"lens "+str(q))
				if h.photograph and DisplayServer.get_name()!="headless":
					b._slats()
					m.daylight.set_weather(0)
					m.daylight.go_preset(1)
					await m._wait_physics(65)
					await m._wait_physics(8)
					await h.shoot()
					m._expect(b._last_print!=null and b.current==5,"take photo")
					if b._last_print:b._last_print.get_image().save_png(m._shot_dir.path_join("framed.png"))
					m.daylight.go_preset(2)
					m.daylight.set_weather(3)
					await m._wait_physics(67)
					m._expect(a.zone_id=="hut_studio" and a.indoor>.95 and a.roof_bed.volume_linear>.44,"sound stays indoors when using rooftop camera")
				_key(h,KEY_E)
				m._expect(not h.ears.is_current() and not h.seated and not p.frozen and not p.camera.top_level,"release "+id)
	await m._wait_physics(15)
	var drops=m.world.get_node("Showers")
	drops._refresh_patch(p.camera.global_position)
	m._expect(drops._dry(o+Vector3.UP*1.6),"roof shelter")
	print("[VisitQA] rain ",a.roof_bed.volume_linear," night ",a.night," ambience ",a.night_bed.volume_linear)
	m._expect(a.roof_bed.playing and a.roof_bed.volume_linear>.31 and a.night>.85 and a.night_bed.playing,"night / rain")
	m._handle_key(KEY_END)
	await m._wait_physics(4)
	for key in a.NAMES:m._expect(AudioServer.is_bus_mute(AudioServer.get_bus_index(key)),"mute "+key)
	m._handle_key(KEY_END)
	await m._wait_physics(5)
	for key in a.NAMES:m._expect(not AudioServer.is_bus_mute(AudioServer.get_bus_index(key)),"unmute "+key)
	h.stop_at("campus_auditorium")
	p.place_free(Vector3(0,2.94,-27.55),Vector3(0,3.,-39.6))
	p.frozen=true
	await m._wait_physics(78)
	print("[VisitQA] hall ",a.zone_id," wet ",a.room.wet)
	m._expect(a.room.wet>.257 and a.fx_room.wet>.16,"auditorium reverb")
	h.guide()
	h.close()
	m._input_ready=false

