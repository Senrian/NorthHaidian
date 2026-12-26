extends RefCounted
const Routes=preload("res://scripts/routes.gd")
func _key(h,code:int)->void:
	var k:=InputEventKey.new()
	k.pressed=true
	k.keycode=code
	h.consume(k)

func run(m)->void:
	var h=m.life
	var p=m.player
	m._input_ready=true
	p.use_test_drive=true
	var shots:bool=DisplayServer.get_name()!="headless"
	DirAccess.make_dir_recursive_absolute(m._shot_dir)
	await m._wait_physics(11)
	Routes.arrive(h,0)
	h.guide(0)
	var it=h.itinerary
	m._expect(h.modal=="guide" and p.frozen and it.page==0 and it.entries.size()==10,"open")
	_key(h,KEY_DOWN)
	m._expect(it.chosen==1 and it.title.text==Routes.SCENES[1][2],"down")
	_key(h,KEY_UP)
	if shots:await m._capture("guide")
	for j in [0,6,7]:
		var fast:Button=h.paper.find_child("Observe"+str(j),true,false)
		m._expect(fast!=null,"observation shortcut")
		if fast:
			fast.pressed.emit()
			m._expect(m.hud.book.selected==90+j and p.frozen,"photo map preview")
			m.hud.book.confirm()
			m._expect(h.modal=="" and not p.frozen and p.position.distance_to(h.lens.FIELD_STOPS[j][2])<.31,"observation destination "+str(j))
		h.guide(0)
	Routes.arrive(h,0)
	h.guide(0)
	_key(h,KEY_TAB)
	m._expect(it.page==1 and it.entries.size()==10 and it.title.text==h.stops["farm_house"].name,"indoor tab")
	if shots:await m._capture("indoors")
	_key(h,KEY_TAB)
	m._expect(it.page==2 and h.modal=="guide","audio")
	if shots:await m._capture("levels")
	_key(h,KEY_TAB)
	m._expect(it.page==3,"album")
	if shots:await m._capture("empty_album")
	_key(h,KEY_TAB)
	m._expect(it.page==0,"back")
	for i in 10:
		var s:Array=Routes.SCENES[i]
		if not m._shot_only.is_empty() and s[0] not in m._shot_only:continue
		if h.modal!="guide":_key(h,KEY_COMMA)
		if i==0:_key(h,KEY_ENTER)
		else:it.select(i)
		m._expect(m.hud.book.selected==70+i and p.frozen,"map "+str(i))
		m.hud.book.confirm()
		await m._wait_physics(32)
		var foot:Vector3=p.global_position
		print("[Roam] ",s[0]," ",foot," floor ",p.is_on_floor()," ",h.choose()," target ",p.camera.global_position)
		m._expect(h.modal=="" and not p.frozen,"close "+s[0])
		m._expect(foot.distance_to(s[3])<.82 and p.is_on_floor(),"floor "+s[0])
		m._expect(m.world.weather==s[6] and absf(m.daylight.hour*60.-s[5])<.1,"sky "+s[0])
		if s[0]=="north_pier":m._expect(h.choose()=="scull0","north action")
		if s[0]=="waterlily":m._expect(h.choose()=="bank_watch0","lily action")
		if shots:
			if s[0] in ["canopy","north_pier","forest"]:
				m.hud.set_mouse_captured(true)
				await m._capture("arrival_"+s[0])
				if s[0]=="canopy":
					m.hud.toggle_controls()
					await m._capture("help")
					m.hud.toggle_controls()
			m.hud.set_clean_mode(true)
			h.hint.hide()
			if s[0] in ["migrants","guishui"]:
				var birds=m.world.get_node("Migrants")
				for k in 186:
					if birds.active>=0 and birds.elapsed>5.1:break
					await m.get_tree().process_frame
			if s[0] in ["canopy","forest","paddy","rampart","pass"]:await m.get_tree().create_timer(1.4).timeout
			await m._capture(s[0])
			if s[0]=="forest":m._expect(h.choose()=="squirrel_watch","squirrel")
			if s[0] in ["waterlily","forest"] and h.choose()!="":
				h._last_tick=-1
				h.interact()
				await m.get_tree().create_timer(1.62).timeout
				await m._capture("detail_"+s[0])
				h.stand()
			m.hud.set_clean_mode(false)
		if s[0]=="pass":
			p.toggle_bike()
			p.begin_tour()
			await m._wait_physics(96)
			m._expect(p.riding and p.touring and p.position.distance_to(foot)>1.2,"pass drive")
			h.guide(0)
	_key(h,KEY_COMMA)
	if h.modal=="guide":_key(h,KEY_COMMA)
	m._expect(not p.frozen and h.modal=="","back to walk")
