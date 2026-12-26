extends RefCounted
var m
var h
var lens
var p
func k(v:int)->void:
	var ev:=InputEventKey.new()
	ev.keycode=v
	ev.pressed=true
	h.consume(ev)
func click(v:int)->void:
	var ev:=InputEventMouseButton.new()
	ev.button_index=v
	ev.pressed=true
	h.consume(ev)
func run(app)->void:
	m=app
	h=m.life
	lens=h.lens
	p=m.player
	var scenes:bool=DisplayServer.get_name()!="headless"
	m._input_ready=true
	p.use_test_drive=true
	DirAccess.make_dir_recursive_absolute(m._shot_dir)
	await m._wait_physics(6)
	m.hud.set_clean_mode(false)
	h.guide(3)
	var it=h.itinerary
	m._expect(it.page==3 and h.modal=="guide","journal")
	if scenes:await m._capture("wildlife")
	var total:int=lens.history.size()
	var made:=0
	for j in lens.FIELD_STOPS.size():
		var row:Array=lens.FIELD_STOPS[j]
		var code:String=row[0]
		if not m._shot_only.is_empty() and code not in m._shot_only:continue
		if h.modal!="guide":h.guide(3)
		it._map("wildlife",j)
		m._expect(m.hud.book.selected==90+j and p.frozen,"lens preview")
		m.hud.book.confirm()
		m.hud.set_mouse_captured(true)
		await m._wait_physics(35)
		var ground:Vector3=p.position
		print("[Lens] ",code," feet ",ground," ref ",row[2]," floor ",p.is_on_floor()," fov ",p.camera.fov)
		m._expect(not p.frozen and p.is_on_floor() and ground.distance_to(row[2])<.95,"foot "+code)
		if code=="brook":
			m._expect(h.choose()=="creek_watch","creek selection")
			h._last_tick=-1
			h.interact()
			m._expect(h.seated,"kneel")
			await m._wait_physics(23)
			h.stand()
			await m._wait_physics(7)
		var old=p.camera.attributes
		click(MOUSE_BUTTON_RIGHT)
		m._expect(lens.active and h.seated and p.frozen and p.camera.top_level,"camera "+code)
		if not lens.active:break
		var angle:float=lens.focal
		click(MOUSE_BUTTON_WHEEL_UP)
		m._expect(lens.focal<angle,"zoom")
		lens.focal=row[4]
		k(KEY_R)
		m._expect(lens.iris==2,"depth")
		k(KEY_R)
		k(KEY_R)
		await m._wait_physics(24)
		if scenes:
			if code=="goose":
				var birds=m.world.get_node("Migrants")
				for tick in 560:
					if birds.active>=0 and birds.elapsed>=5.56:break
					await m.get_tree().process_frame
			if j==0:await m._capture("frame")
			k(KEY_C)
			m._expect(not lens.frame.visible,"grid")
			await m._wait_frames(3)
			click(MOUSE_BUTTON_LEFT)
			for a in 48:
				if not h.busy_capture:break
				await m.get_tree().process_frame
			made+=1
			m._expect(lens.history.size()==mini(lens.MAX_RECENT,total+made) and not h.busy_capture,"photo "+code)
			if lens.history.size():
				var destination:String=lens.folder.path_join(lens.history[0].file)
				print("[Lens] ",code," ",lens.history[0]," focus ",lens.focus)
				m._expect(FileAccess.file_exists(destination),"file "+code)
				DirAccess.copy_absolute(destination,m._shot_dir.path_join("print_"+code+".png"))
		var ev:=InputEventKey.new()
		ev.keycode=KEY_ESCAPE
		ev.pressed=true
		if j%2==0:h.main.window_guard._input(ev)
		else:click(MOUSE_BUTTON_RIGHT)
		await m._wait_physics(4)
		m._expect(not lens.active and not p.frozen and not p.camera.top_level and p.camera.attributes==old,"exit "+code)
		m._expect(p.position.distance_to(ground)<.178,"still "+code)
	lens.restore()
	m._expect(lens.history.size()==mini(lens.MAX_RECENT,total+made),"reload")
	h.guide(3)
	if scenes:await m._capture("album")
	k(KEY_RIGHT)
	if lens.history.size()>1:m._expect(it.album_index==1,"browse")
	k(KEY_LEFT)
	if lens.history.size()>0:m._expect(it.album_index==0,"first")
	h.close()
	m._input_ready=false
