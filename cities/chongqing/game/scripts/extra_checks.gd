extends RefCounted
## Exercise public interactions and sample intermediate views without writing a player's files.
var w
var captures:=false
var times:=8
func run(world):
	w=world
	captures=DisplayServer.get_name()!="headless"
	times=clampi(int(w.opt("frames","9")),3,100)
	for key:String in ["transit","cable","fishing","cruise","bike","life","events","hud","routes","weather","arch","shipping","window","controls","fps"]:
		if w.opt("do")!="" and key not in w.opt("do").split(","):continue
		if not has_method(key):continue
		if not key in ["hud","window","fps","events","routes","weather","controls"] and not key in w.modules:continue
		print("[TEST] ",key)
		await call(key)
		if w.active:w.leave_ride()
		print("[DONE] ",key," failures ",w.errors.size())
func snap(label:String):
	if not captures:return
	await w.frames(times)
	await w.photo(label)
func go(key:String):
	var id:int=w.find_stop(key)
	w.check(id>=0,key+" stop")
	if id<0:return
	w.visit(id,false)
	await w.physics(19)
func landed(label:String,point:Vector3):
	await w.physics(24)
	var dist:float=point.distance_to(w.player.global_position)
	w.check(dist<.66 and w.player.is_on_floor(),label+" arrival "+str(w.player.position))
func transit():
	var rail=w.modules.transit
	rail.set_process(false)
	for i in 2:
		await go("李子坝 · 2" if i==0 else "临江 · 换乘站")
		w.check(w.ask()==rail,"station lift")
		w.trigger()
		await landed("platform",rail._landing(i,i))
		if i==0:await snap("platform")
		w.trigger()
		w.check(w.active==rail and rail.riding,"board "+str(i))
		if not rail.riding:return
		for j in 63:
			rail._process(1.)
			if j in [1,13,31,54] and i==0:await snap("metro_"+str(j))
			elif j==39 and i==1:await snap("metro_west")
			w.check(rail.ride_view().is_finite(),"rail seat")
		if rail.riding:rail._process(.61)
		await w.frames(2)
		w.check(w.active==null,"end of rail trip")
		await landed("station",rail._landing(1-i,i))
		print("[rail] ",i," ",w.player.position)
	rail.set_process(true)
func cable():
	var line=w.modules.cable
	line.set_process(false)
	await go("索道入口")
	w.check(w.ask()==line,"cable lift")
	w.trigger()
	await w.physics(16)
	w.check(w.ask()==line and w.player.position.y>60.,"inside cable lobby")
	for i in 2:
		await go("长江索道 · "+line.TITLE[i])
		if i==0:await snap("boarding")
		w.trigger()
		w.check(w.active==line and line.riding,"board cable")
		if not line.riding:return
		var previous:Vector3=line.ride_view().origin
		for j in range(590):
			line._process(.1)
			if (i==0 and j in [0,125,248,275]) or (i==1 and j in [163,357]):
				if j==248:w.yaw=.36
				else:w.yaw=0.
				await snap("cabin_%d_%d"%[i,j])
			var pt:Vector3=line.ride_view().origin
			w.check(pt.is_finite() and pt.y>=42. and pt.distance_to(previous)<1.87,"cable route")
			previous=pt
		await w.frames(2)
		w.check(w.active==null,"end of cable trip")
		await landed("cable stop",line.STOPS[1-i])
		print("[cable] ",i," ",w.player.position)
	line.set_process(true)
func fishing():
	var f=w.modules.fishing
	for i in 3:
		await go("垂钓 · "+["南滨路","江北嘴","嘉陵江"][i])
		w.check(w.ask()==f,"found bank")
		w.trigger()
		w.check(w.active==f and f.riding and f.active and f.arrival==f.FEET[i],"seat "+str(i))
		if not f.active:return
		f.set_process(false)
		f._rng.seed=8739+i*123
		w.yaw=0.
		if i==0:
			await snap("fishing_start")
			f.cast()
			f._trigger(1,false)
			for j in 72:f._step(1./60.)
			f._trigger(2,true)
			w.check(f.state==f.LOST,"premature strike")
			f._trigger(2,false)
		f.cast()
		f._trigger(1,false)
		for j in 499:
			f._step(1./60.)
			if f.state==f.BITE:break
		w.check(f.state==f.BITE,"bait")
		if i==1:await snap("fishing_bite")
		f._trigger(2,true)
		for j in 740:
			if f.tension>.66:f._trigger(2,false)
			elif f.tension<.3:f._trigger(2,true)
			f._step(1./60.)
			if i==1 and j==37:await snap("fishing_fight")
			if f.state!=f.FIGHT:break
		w.check(f.state==f.LANDED and f.tally==1,"caught "+str(i))
		for j in 72:f._step(1./60.)
		if i in [1,2]:await snap("catch_"+str(i))
		f._trigger(2,false)
		f.cast()
		f._trigger(1,false)
		for j in 96:
			f._step(1./60.)
			if j==34 and i==1:await snap("release")
		w.check(f.state==f.READY and f.journal.rows.size()==i+1,"released "+str(i))
		print("[fish] ",i," ",f.fish[0]," ",f.length_cm)
		w.trigger()
		await landed("back on bank",f.FEET[i])
		w.check(not f.riding and not f.held and not f.panel.visible,"fishing exit")
	if w.hud:w.hud.clean=not "--hud" in w.args

func cruise():
	var c=w.modules.cruise
	c.set_process(false)
	var errs:=0
	for i in 2:
		for extended in [true,false]:
			await go("洪崖洞码头" if i==0 else "江北嘴码头")
			w.check(w.ask()==c,"found pier")
			w.trigger()
			w.check(w.active==c and c.riding,"sail")
			if not c.riding:return
			c.channel=1 if extended else 0
			var d:float=c.lengths[c.channel]
			var step:=0
			var num:=0
			var best:=INF
			var gap:=INF
			var at:=Vector3.ZERO
			var marks:=[.0,.038,.089,.212,.355,.47,.662,.869,.939]
			var leg:=0
			while c.riding and step<12000:
				step+=1
				c._travel(.105)
				var v:Transform3D=c.ride_view()
				if not v.is_finite():errs+=1
				if c.riding:
					var p:Vector3=c.boat.position
					var xz:=Vector2(p.x,p.z)
					var near:=INF
					for pi in [Vector2(190.,-307.),Vector2(190.,26.71),Vector2(190.,-402.74),Vector2(539.,637.),Vector2(539.,951.),Vector2(539.,783.56)]:
						near=minf(near,pi.distance_to(xz))
					if near<best:
						best=near
						at=p
					if near<41.:num+=1
					if p.z<0.:
						if p.z> -50. and p.x<650.:num+=1
					if p.z>30. and p.x<619. and p.z<591.:num+=1
					if extended and i==0 and leg<marks.size() and c.along>=d*float(marks[leg]):
						c.pivot=[0,1,0,1,0,2,1,0,2][leg]
						w.yaw=.0
						await snap("ship_%02d"%leg)
						leg+=1
					if step%421==0:await w.frames(1)
			print("[Sail] ",i," long ",extended," steps ",step," pier clearance center ",best," at ",at," issues ",num)
			w.check(errs==0 and num==0 and not c.riding,"route and sightline")
			await w.frames(2)
			await landed("arrival",c.DOCKS[1-i])
			if w.active:w.leave_ride()
	c.set_process(true)

func life():
	var world=w.get_world_3d().direct_space_state
	var count:=0
	var mis:=0
	var off:=0
	var mobile:=0
	for i in w.walkers.size():
		var t:Dictionary=w.walkers[i]
		var n:=int(ceil(t.length/1.33)) if t.mobile else 0
		if t.mobile:mobile+=1
		var fail:=0
		var first:=Vector3.INF
		var y:=.0
		for j in n+1:
			var pt:Vector3=t.node.position
			if t.mobile:
				var f:=j/float(n)
				var bp:Vector2=t.a+t.heading*t.length*f
				var h:float=lerpf(t.incline.x,t.incline.y,f) if t.has("incline") else t.ground_y
				pt=Vector3(bp.x,h,bp.y)
			var ray=PhysicsRayQueryParameters3D.create(pt+Vector3.UP*1.905,pt-Vector3.UP*.84)
			var hit:Dictionary=world.intersect_ray(ray)
			count+=1
			if not hit.is_empty() and absf(hit.position.y-pt.y)<.138:continue
			fail+=1
			first=pt
			y=hit.position.y if not hit.is_empty() else -INF
		if fail>0:
			off+=1
			mis+=fail
			print("[stride] ",i," ",first.snapped(Vector3.ONE*.01)," height ",snappedf(y,.01)," errors ",fail,"/",n+1)
	print("[Pedestrians] ",w.walkers.size()," walkers, ",mobile," mobile, ",count," checks, ",mis," failed steps across ",off)
	w.check(mis==0,"pedestrian feet and obstacles")

func fps():
	if not captures:return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	var main:RID=w.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(main,true)
	var mirror=w.light.mirror
	RenderingServer.viewport_set_measure_render_time(mirror.get_viewport_rid(),true)
	var env=w.light.env
	var area_names:PackedStringArray=w.opt("perf","千厮门大桥,揽月,食街,解放碑,林间石阶").split(",")
	var groups:PackedStringArray=w.opt("profile","base").split(",")
	for pos in area_names:
		await go(pos)
		await w.frames(28)
		for mode in groups:
			var old_ssao:bool=env.ssao_enabled
			var old_shadows:bool=w.light.sun.shadow_enabled
			var old_scale:float=w.get_viewport().scaling_3d_scale
			var old_glow:bool=env.glow_enabled
			var quality:int=w.quality
			var node:Node3D=null
			if mode in ["no_mirror","plain"]:
				w.light.mirror=null
				mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
			if mode in ["light","plain"]:w.light.sun.shadow_enabled=false
			if mode in ["ssao","plain"]:env.ssao_enabled=false
			if mode in ["glow","plain"]:env.glow_enabled=false
			if mode=="low":w.get_viewport().scaling_3d_scale=.52
			if mode=="cheap":
				w.quality=0
				w.adjust()
			if mode in w.modules:
				node=w.modules[mode]
				if mode=="life":node=w.props_root
			if mode=="grove":node=w.grove
			if node:node.hide()
			await w.frames(10)
			var series:Array[float]=[]
			var cpu:=.0
			var gpu:=.0
			var reflect:=.0
			var n:=int(w.opt("samples","42"))
			for j in n:
				if "--moving" in w.args:w.yaw+=.0041
				var start:=Time.get_ticks_usec()
				await w.get_tree().process_frame
				series.append(float(Time.get_ticks_usec()-start)*.001)
				cpu+=RenderingServer.viewport_get_measured_render_time_cpu(main)
				gpu+=RenderingServer.viewport_get_measured_render_time_gpu(main)
				reflect+=RenderingServer.viewport_get_measured_render_time_gpu(mirror.get_viewport_rid())
			series.sort()
			var calls:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			var tris:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)/1000
			print("[Perf] %s %s %.2f fps   95th %.2f ms  cpu %.2f  gpu %.2f  aux %.2f   %d draw   %d ktri"%[pos,mode,1000./series[n/2],series[floori(n*.95)],cpu/n,gpu/n,reflect/n,calls,tris])
			if node:node.show()
			if w.quality!=quality:
				w.quality=quality
				w.adjust()
			w.light.mirror=mirror
			env.ssao_enabled=old_ssao
			env.glow_enabled=old_glow
			w.light.sun.shadow_enabled=old_shadows
			w.get_viewport().scaling_3d_scale=old_scale
	RenderingServer.viewport_set_measure_render_time(main,false)

func bike():
	var scooter=w.modules.bike
	w.move_to(Vector3(-292.,7.046,-13.),Vector3(120.,8.55,-13.))
	await w.physics(16)
	w.test_ride=Vector2.UP
	w.test_boost=true
	w.bike()
	await w.physics(182)
	w.check(w.riding and scooter.deployed and w.wheel>15.9,"scooter acceleration")
	print("[Motor] ",w.wheel," ",w.player.position)
	await snap("rider1")
	scooter.swap()
	await w.physics(41)
	await snap("rider3")
	w.brake=true
	await w.physics(60)
	w.check(w.wheel<.2 and w.movement<.25,"scooter brake")
	w.test_boost=false
	w.test_ride=Vector2.ZERO
	w.bike()
	w.brake=false
	await w.frames(4)
	var p:Vector3=w.player.position
	var to:Vector3=scooter.parked
	w.check(to.is_finite() and not scooter.deployed,"park")
	if to.is_finite():
		w.move_to(p-Vector3.RIGHT*1.63+Vector3.UP*.03+Vector3.BACK*2.41,to+Vector3.UP*.733)
		await snap("scooter")
		w.move_to(p+Vector3.UP*.036)
		await w.physics(13)
		w.check(w.ask()==scooter,"pick up")
		w.trigger()
		await w.frames(2)
		w.check(w.riding and scooter.deployed,"resume")
		w.bike()
	w.move_to(Vector3(-292.,7.08,-13.))
	await w.frames(3)
	w.check(not scooter.moped.visible,"despawn")

func events():
	if "longmen" in w.modules:
		var street=w.modules.longmen
		for point:Vector3 in [Vector3(152.7,7.06,1066.5),Vector3(269.,7.06,1067.4),Vector3(94.3,42.06,1139.1)]:
			w.move_to(point)
			await w.physics(19)
			w.check(w.ask()==street,"stamp "+str(point))
			w.trigger()
		w.check(street.stamp_mask==7,"three stamps")
		await go("老茶铺")
		w.trigger()
		w.check(w.active==street,"tea")
		await snap("tea")
		w.trigger()
		await w.physics(24)
		w.check(w.player.is_on_floor() and w.active==null,"tea leave")
		for p in [Vector3(49.7,42.09,1123.5),Vector3(117.,7.07,1064.7)]:
			w.move_to(p)
			await w.physics(18)
			w.check(w.ask()==street,"shop "+str(p))
			w.trigger()
			if w.active:
				await snap("hot")
				w.leave_ride()
	if "skyline" in w.modules:
		var city=w.modules.skyline
		w.move_to(Vector3(738.,16.096,211.82))
		await w.physics(18)
		w.check(w.ask()==city,"crystal lower")
		w.trigger()
		await w.physics(18)
		w.check(absf(w.player.position.y-262.)<.18,"roof")
		w.move_to(Vector3(738.,262.079,221.7))
		await w.physics(18)
		w.check(w.ask()==city,"crystal upper")
		w.trigger()
		await w.physics(18)
		w.check(absf(w.player.position.y-16.)<.18,"atrium")

func press(code:int):
	var key:=InputEventKey.new()
	key.keycode=code
	key.physical_keycode=code
	key.pressed=true
	w.hud.key(key)
func point(p:Vector2):
	var ev:=InputEventMouseButton.new()
	ev.pressed=true
	ev.position=p
	ev.button_index=MOUSE_BUTTON_LEFT
	w.hud.pointer(ev)
func hud():
	if not w.hud:return
	await go("千厮门")
	var panel=w.hud
	panel.clean=false
	panel.map_show(true)
	await snap("map")
	w.check(panel.opened and panel.position_id==w.selected,"map opens at current stop")
	for _j in 6:
		press(KEY_D)
		w.check(panel.lineup.size()>0,"map filter")
		var id:int=panel.position_id
		press(KEY_END)
		w.check(panel.index==panel.lineup.size()-1,"end of list")
		press(KEY_DOWN)
		w.check(panel.index==0,"map wrap")
		press(KEY_PAGEUP)
		w.check(panel.offset==0,"page up")
		press(KEY_UP)
		w.check(panel.position_id==panel.lineup[-1],"map reverse wrap")
		for i in panel.lineup.size():
			panel._pick(i)
			if "--require-cards" in w.args:w.check(panel.shot!=null,"missing postcard "+str(panel.position_id))
		panel._entries(id)
	panel._choice("via洪崖洞 · 嘉陵江")
	await snap("map2")
	press(KEY_ENTER)
	w.check(not panel.opened and w.selected==w.find_stop("洪崖洞 · 嘉陵江"),"enter travel")
	await w.physics(22)
	await snap("walking")
	panel.book_show()
	await snap("book")
	w.check(panel.opened and panel.book,"book")
	press(KEY_M)
	w.check(panel.opened and not panel.book,"book to map")
	panel._choice("via老茶铺")
	await snap("cafe")
	if captures:point(Vector2(700.,770.))
	else:press(KEY_ENTER)
	w.check(not panel.opened and w.selected==w.find_stop("老茶铺"),"tea stop")
	await w.physics(22)
	w.trigger()
	w.check(w.active==w.modules.longmen,"seat")
	await snap("seated")
	panel.map_show(true)
	panel.map_show(false)
	w.check(w.active==w.modules.longmen,"map preserves seat")
	w.toggle_pause(true)
	await snap("pause")
	press(KEY_DOWN)
	press(KEY_UP)
	press(KEY_ENTER)
	w.check(not w.paused and w.active==w.modules.longmen,"pause preserves activity")
	w.leave_ride()
	panel.clean=not "--hud" in w.args

func routes():
	await go("龙门浩 · 老街")
	var drum:=Vector3(117.,7.,1064.7)
	w.test_boost=true
	w.yaw=.0
	for i in 360:
		var delta:Vector3=drum-w.player.position
		if delta.length()<.79:break
		w.test_ride=Vector2(delta.x,delta.z).normalized()
		await w.physics(2)
	w.test_boost=false
	w.test_ride=Vector2.ZERO
	await w.physics(18)
	print("[Street] drum ",w.player.position)
	w.check(w.ask()==w.modules.longmen and w.player.position.distance_to(drum)<1.6,"street to drum")
	w.trigger()
	w.check(w.toast_message.contains("鼓"),"play drum")
	await snap("drum")
	if w.modules.has("huiguan"):
		await go("齐安戏楼")
		w.trigger()
		w.check(w.active==w.modules.huiguan,"stage")
		if w.active:
			await snap("opera")
			w.active.swap()
			await snap("opera2")
			w.trigger()
			await w.physics(25)
			w.check(w.player.is_on_floor(),"leave hall")
func weather():
	var material=w.modules.showers
	var old:int=w.weather
	w.weather=2
	w.illum()
	await go("千厮门")
	await w.frames(26)
	material._retune(w.cam.global_position)
	w.check(not material.canopy and material.drops.visible,"bridge exposed")
	await snap("shower")
	for key in ["长江索道 · 新华路","老茶铺","齐安戏楼","李子坝 · 2","洪崖洞码头"]:
		await go(key)
		w.trigger()
		if key.contains("李子坝"):
			await w.physics(22)
			w.trigger()
		w.check(w.active!=null,"indoor "+key)
		if not w.active:continue
		if "码头" in key:w.active.swap()
		await w.frames(7)
		material._retune(w.cam.global_position)
		await w.frames(22)
		w.check(material.canopy and not material.drops.visible,"shelter "+key)
		await snap("inside"+str(w.selected))
		w.leave_ride()
	await go("南滨路 · 长江夜色")
	material._retune(w.cam.global_position)
	await w.frames(22)
	w.check(material.drops.visible,"back outside")
	w.weather=old
	w.illum()
func window():
	if not captures:return
	var win:Window=w.get_window()
	var original:=win.size
	var last_quality:int=w.quality
	var guard=w.guard
	var white:=Image.create(96,54,false,Image.FORMAT_RGB8)
	white.fill(Color.WHITE)
	var black:=Image.create(96,54,false,Image.FORMAT_RGB8)
	black.fill(Color.BLACK)
	var n:=0
	for key in ["长江索道 · 新华路","洪崖洞码头"]:
		await go(key)
		w.trigger()
		var seat=w.active
		w.check(seat!=null,"vehicle into display test")
		if not seat:continue
		for i in 5:
			w.focus_out()
			w.check(w.paused and w.suspended,"lost")
			win.borderless=i%2==0
			win.size=Vector2i(1184+64*(i%4),666+36*(i%4))
			await w.frames(4)
			w.focus_in()
			w.check(w.paused and not w.suspended,"resumed")
			w.toggle_pause(false)
			w.check(w.active==seat and w.cam.current,"preserve active trip")
			await w.frames(3)
		guard.measure(white.duplicate())
		guard.measure(black.duplicate())
		w.check(guard.white_reads==0 and not guard.pending,"transient blank")
		guard.recent=Time.get_ticks_msec()-4500
		if n==0:
			for j in 3:guard.measure(white.duplicate())
		else:
			guard.surface.lost+=1
		n+=1
		await w.frames(8)
		w.check(guard.rebuilt==n and guard.countdown==0,"fault recovery")
		w.check(w.active==seat and w.cam.current,"repair during "+key)
		await snap("repair"+str(n))
		w.leave_ride()
	win.borderless=false
	win.size=original
	w.quality=last_quality
	w.adjust()

func arch():
	var bridge=w.modules.arch
	for x in [1527.25,1562.75]:
		for z in [-404.54,1012.78]:
			var anchor:=Vector3(x,7.082,z)
			w.move_to(anchor)
			await w.physics(18)
			w.check(w.ask()==bridge,"arch lift at "+str(anchor))
			w.trigger()
			await w.physics(18)
			w.check(w.ask()==bridge and absf(w.player.position.y-58.)<.14 and w.player.is_on_floor(),"arch upper "+str(anchor))
			w.trigger()
			await landed("arch descent",anchor)

func dispatch(code:int,ctrl:=false,alt:=false):
	var key:=InputEventKey.new()
	key.keycode=code
	key.physical_keycode=code
	key.pressed=true
	key.ctrl_pressed=ctrl
	key.alt_pressed=alt
	w.dispatch(key)
func controls():
	if not captures:return
	w.probe="controls"
	var panel=w.hud
	panel.clean=false
	await go("黄葛古道")
	dispatch(KEY_F9,true)
	w.check(FileAccess.file_exists(w.stop_file()),"mark")
	var marked:Vector3=w.player.position
	dispatch(KEY_M)
	w.check(w.get_tree().paused and panel.opened and w.get_viewport().disable_3d,"pause world from map")
	await w.frames(3)
	dispatch(KEY_D)
	dispatch(KEY_UP)
	dispatch(KEY_ENTER)
	w.check(not w.get_tree().paused and not panel.opened and not w.get_viewport().disable_3d,"resume travel")
	await w.physics(23)
	dispatch(KEY_F9)
	await landed("recall",marked)
	dispatch(KEY_E,true)
	await w.frames(3)
	dispatch(KEY_C)
	w.check(w.riding,"bike shortcut")
	dispatch(KEY_INSERT)
	await w.frames(4)
	dispatch(KEY_I)
	await w.frames(3)
	w.check(w.get_tree().paused and panel.book,"read book")
	w.focus_out()
	w.focus_in()
	w.check(panel.opened and w.get_tree().paused and w.get_viewport().disable_3d,"journal preserved")
	dispatch(KEY_ESCAPE)
	w.check(not w.get_tree().paused and not w.riding and not w.get_viewport().disable_3d,"close journal")
	await go("齐安戏楼")
	dispatch(KEY_E)
	w.check(w.active==w.modules.huiguan,"take seat")
	var v:Vector3=w.player.position
	dispatch(KEY_M)
	await w.frames(4)
	w.check(w.active==w.modules.huiguan and w.get_tree().paused,"map from theatre")
	dispatch(KEY_M)
	for j in 4:
		w.guard.limit_ms=0
		if j%2==0:dispatch(KEY_F11)
		else:dispatch(KEY_ENTER,false,true)
		await w.frames(7)
		w.check(w.is_full==(j%2==0) and w.cam.current,"switch borderless "+str(j))
		w.focus_out()
		await w.frames(3)
		w.check(w.get_tree().paused,"stop on loss")
		w.focus_in()
		await w.frames(3)
		w.check(w.paused and w.get_tree().paused,"hold for confirmation")
		dispatch(KEY_ESCAPE)
		w.check(not w.get_tree().paused and w.active==w.modules.huiguan and w.player.position.is_equal_approx(v),"seat after toggle")
	dispatch(KEY_C)
	await snap("stage")
	dispatch(KEY_P)
	await w.frames(9)
	w.check(not w.running and w.toast_message.begins_with("已拍摄"),"photo")
	dispatch(KEY_ESCAPE)
	w.check(w.active==null and not w.paused,"leave")
	dispatch(KEY_ESCAPE)
	await w.frames(5)
	w.check(w.get_tree().paused and w.paused,"pause from keyboard")
	dispatch(KEY_DOWN)
	dispatch(KEY_ENTER)
	await w.frames(5)
	w.check(panel.opened and w.get_tree().paused and not w.paused,"pause to map")
	dispatch(KEY_ESCAPE)
	var old_quality:int=w.quality
	var old_tone:int=w.tone
	dispatch(KEY_F2)
	dispatch(KEY_T)
	w.check(w.tone!=old_tone and w.quality!=old_quality,"quality time")
	dispatch(KEY_BACKSPACE,true)
	w.check(not w.paused and not panel.opened and w.quality==0,"recovery key")
	w.tone=old_tone
	w.quality=old_quality
	w.adjust()
	w.illum()
	panel.reached("huiguan")
	panel.changed=true
	panel.save_notes()
	var seen:Dictionary=panel.visits.duplicate()
	panel.pins={}
	panel.visits={}
	panel._load_notes()
	w.check("huiguan" in panel.pins and panel.visits==seen,"journal round trip")
	w.probe=""

func shipping():
	var reach=w.modules.shipping
	reach.set_process(false)
	var low:=INF
	var least:=INF
	for i in reach.TONNAGE.size():
		var course:float=reach.TONNAGE[i][0]
		var spec:Array=reach.ROUTES[int(course)]
		var span:float=2.*(spec[1]-spec[0]+PI*.5*(spec[3]-spec[2]))
		for j in 1200:
			var t:=j*span/(1200.*float(spec[4]))
			var p:Vector3=reach.at(i,t)
			var next:Vector3=reach.at(i,t+.23)
			w.check(p.is_finite() and absf(next.distance_to(p)-spec[4]*.23)<.01,"boat speed")
			var piers:Array=[-311.,-245.,-171.,-105.] if course==0. else [624.,674.,724.,774.,824.,881.,944.]
			var x:float=-1769. if course==0. else -1627.
			if absf(p.x-x)<64.:
				for z:float in piers:low=minf(low,absf(p.z-z))
			for k in range(i+1,reach.TONNAGE.size()):least=minf(least,reach.at(k,t).distance_to(p))
	w.check(low>14. and least>93.,"working channels")
	print("[Tugs] min pier axis ",low," centre gap ",least)
	if captures:
		var t0:float=reach.t
		w.probe="freeze"
		reach.t=.0
		reach._pose()
		for i in [0,2,4]:
			var node=reach.launches[i]
			var look:Vector3=node.global_position+Vector3.UP*4.
			var from:Vector3=node.global_transform*Vector3(-33.,16.,-52.)
			w.move_to(from,look)
			await snap("shipping"+str(i))
		reach.t=t0
		w.probe=""
	reach.set_process(true)
