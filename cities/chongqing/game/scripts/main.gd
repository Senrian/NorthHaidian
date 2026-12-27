extends Node3D
const Craft=preload("res://scripts/craft.gd")
const Daylight=preload("res://scripts/light.gd")
const Green=preload("res://scripts/grove.gd")
const Hills=preload("res://scripts/hill.gd")
const Streets=preload("res://scripts/district.gd")
const UP:=Vector3.UP
const TITLE:="都市漫记 · 重庆"
const SPAWN:=Vector3(177.4,42.93,-114.)
var args:=OS.get_cmdline_user_args()
var output:=""
var testing:=false
var player:=CharacterBody3D.new()
var cam:=Camera3D.new()
var grove:=Green.new()
var light:=Daylight.new()
var district:=Streets.new()
var hill:=Hills.new()
var parts:Array=[]
var modules:Dictionary={}
var sites:Array=[]
var selected:=0
var quality:=1
var ui:=CanvasLayer.new()
var guard:=preload("res://scripts/display.gd").new()
var hud
var intro
var voice
var sounds
var ready_for_play:=false
var boot:=Time.get_ticks_msec()
var yaw:=0.
var pitch:=0.
var bob:=0.
var slant:=.0
var fov:=66.
var original:=Rect2i()
var is_full:=false
var was_zoomed:=false
var suspended:=false
var paused:=false
var closing:=false
var holdoff:=0.
var active
var guide:=false
var reverse:=false
var riding:=false
var brake:=false
var test_ride:=Vector2.ZERO
var test_boost:=false
var wheel:=0.
var tone:=0
var weather:=0
var path_index:=0
var last:=Vector3.ZERO
var probe:=""
var errors:Array[String]=[]
var return_to:=Vector3.ZERO
var running:=false
var movement:=0.
var stable:=.0
var recovering:=.0
var safe_at:=0
var props_root:Node3D
var walkers:Array=[]
var silent:=false
var shots:=0
var toast_message:=""
var toast_clock:=0.
var trail_memory:={}
var footfall:=0.
func opt(key:String,otherwise:String="")->String:
	for a in args:
		if a.begins_with("--"+key+"="):return a.get_slice("=",1)
	return otherwise
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit=false
	add_child(guard)
	guard.install(self)
	add_child(ui)
	ui.layer=60
	var win:=get_window()
	win.title=TITLE+"　|　"+str(ProjectSettings.get_setting("application/config/version"))
	output=opt("shots")
	testing=not output.is_empty()
	if testing:DirAccess.make_dir_recursive_absolute(output)
	win.close_requested.connect(quit_game)
	if not testing:
		win.focus_exited.connect(focus_out)
		win.focus_entered.connect(focus_in)
		win.min_size=Vector2i(880,495)
		win.size_changed.connect(adjust)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	quality=0 if "--safe" in args else (2 if "--high" in args else 1)
	tone=clampi(int(opt("time","0")),0,5)
	weather=clampi(int(opt("weather","0")),0,2)
	set_physics_process(false)
	set_process(false)
	player.process_mode=Node.PROCESS_MODE_PAUSABLE
	_actor()
	add_child(light)
	light.build(self)
	adjust()
	await stage(4,"两江夜色")
	add_child(grove)
	grove.prepare()
	await stage(10,"黄葛树与山城街巷")
	add_part("district",district)
	await stage(23,"朝天门与千厮门大桥")
	add_part("hill",hill)
	await stage(35,"南山石阶")
	if not "--base" in args:
		await stage(39,"洪崖洞与临江城墙")
		_module("hongya")
		await stage(51,"解放碑与江北嘴")
		_module("skyline")
		await stage(62,"李子坝与穿楼轻轨")
		_module("transit")
		_module("longmen")
		_module("huiguan")
		_module("arch")
	await stage(71,"长江索道与游船")
	for m in ["cable","cruise","riverbank","fishing","western","nanbin","shipping"]:_module(m)
	await stage(80,"街道、行人和车流")
	props_root=Node3D.new()
	add_child(props_root)
	for m in ["life","traffic","bike","sounds","showers"]:_module(m)
	if modules.has("sounds"):sounds=modules.sounds
	grove.finish()
	await stage(92,"两岸灯火")
	illum()
	if not "--omit-hud" in args and ResourceLoader.exists("res://scripts/hud.gd"):
		hud=load("res://scripts/hud.gd").new()
		ui.add_child(hud)
		hud.build(self)
	player.global_position=SPAWN
	var spawn:=opt("place","千厮门")
	if "--hongya" in args:spawn="洪崖"
	if "--metro" in args:spawn="李子坝"
	if "--cable" in args:spawn="长江索道"
	if "--peak" in args:spawn="南山 · 一棵树"
	if "--fish" in args:spawn="垂钓"
	var index:=find_stop(spawn)
	if index<0:index=0
	visit(index,false)
	await stage(100,"可以出发了")
	guard.resume()
	if intro:intro.queue_free()
	ready_for_play=true
	set_process(true)
	set_physics_process(true)
	print("[City] ready ",sites.size()," stops in ",Time.get_ticks_msec()-boot," ms at ",player.position)
	if testing:
		await frames(8)
		await load("res://scripts/tests.gd").new().run(self)
		print("[City] auto-check ",errors.size()," errors, ",shots," captures, ",Time.get_ticks_msec()-boot," ms")
		if "--test-exit" in args and errors.is_empty():
			var close_key:=InputEventKey.new()
			close_key.pressed=true
			close_key.keycode=KEY_Q
			close_key.ctrl_pressed=true
			dispatch(close_key)
			if not closing:get_tree().quit(3)
		else:get_tree().quit(0 if errors.is_empty() else 3)
	else:
		if hud and not "--walk" in args and spawn=="千厮门":hud.map_show(true)
		else:message("M  城市地图　·　E  互动　·　T  换时刻　·　Esc  暂停",6.)
		mouse()

func _actor():
	player.floor_snap_length=.53
	player.floor_max_angle=deg_to_rad(55.)
	player.floor_constant_speed=true
	player.safe_margin=.005
	player.max_slides=7
	var cap:=CapsuleShape3D.new()
	cap.height=1.78
	cap.radius=.34
	var collider:=CollisionShape3D.new()
	collider.shape=cap
	collider.position.y=.89
	player.add_child(collider)
	add_child(player)
	add_child(cam)
	cam.near=.046
	cam.far=5340.
	cam.fov=fov
	cam.current=true
	cam.global_position=SPAWN+UP*1.64

func stage(percent:int,detail:String):
	if intro==null and ResourceLoader.exists("res://scripts/arrival.gd") and (not testing or "--cover" in args):
		intro=load("res://scripts/arrival.gd").new()
		ui.add_child(intro)
		intro.build(self)
	if intro:
		intro.progress(percent,detail)
		if percent==62 and testing and "--cover" in args:await photo("opening")
	await get_tree().process_frame
func _module(key:String):
	var path:="res://scripts/"+key+".gd"
	if not ResourceLoader.exists(path):return
	if "--omit-"+key in args:return
	var c=load(path)
	if c and c.can_instantiate():add_part(key,c.new())
	else:check(false,"module "+key)
func add_part(id:String,n):
	var start:=Time.get_ticks_msec()
	n.name=id.capitalize()
	n.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(n)
	modules[id]=n
	parts.append(n)
	n.build(self)
	for item:GeometryInstance3D in n.find_children("*","GeometryInstance3D",true,false):
		if item.layers==1 and item.visibility_range_end>0. and item.visibility_range_end<=407.:item.layers=2
	if n.has_method("stops"):
		for stop:Dictionary in n.stops():
			stop["area"]=id
			sites.append(stop)
	print("[Build] ",id," ",Time.get_ticks_msec()-start," ms ",n.get_child_count()," nodes")
func tree(p:Vector3,height:float,kind:int=0):
	grove.plant(p,height,kind)
func outskirts(rect:Array):grove.outskirts(rect)
func find_stop(key:String)->int:
	if key.is_valid_int():return clampi(int(key),0,sites.size()-1)
	for i in sites.size():
		if str(sites[i].name).contains(key):return i
	return -1
func illum():
	light.apply(tone,weather)
	grove.update_time(light.hour,light.dark)
	for n in parts:
		if n.has_method("update_time"):n.update_time(light.hour,light.dark)
func adjust():
	if not is_inside_tree() or get_window().mode==Window.MODE_MINIMIZED:return
	var size:=get_window().size
	if size.x<240 or size.y<180:return
	var screen_h:=minf(float(size.y),size.x*9./16.)
	var profile:float=[720.,1080.,1620.][quality]
	get_viewport().scaling_3d_scale=clampf(profile/maxf(screen_h,1.),.43,1.)
	if light.env and light.sun.is_inside_tree():light.quality(quality)
	if ready_for_play:guard.resume()
	print("[View] ",size," scale ",get_viewport().scaling_3d_scale," quality ",quality)
func visit(id:int,notify:=true):
	if id<0 or id>=sites.size():return
	if active:leave_ride()
	if hud and hud.opened:hud.map_show(false)
	riding=false
	wheel=0.
	selected=id
	var s:Dictionary=sites[id]
	move_to(s.pos,s.look)
	if notify and hud:hud.arrived(id)
	if notify:message(s.name+"　·　"+s.desc,5.6)
func move_to(p:Vector3,look:=Vector3.INF):
	guide=false
	player.position=p
	player.velocity=Vector3.ZERO
	last=p
	stable=.0
	bob=.0
	holdoff=.16
	if look!=Vector3.INF:
		var dir:Vector3=(look-p-UP*1.63).normalized()
		yaw=atan2(-dir.x,-dir.z)
		pitch=asin(clampf(dir.y,-1.,1.))
	player.reset_physics_interpolation()
	cam.global_transform=Transform3D(Basis.from_euler(Vector3(pitch,yaw,0.)),p+UP*1.63)
	cam.reset_physics_interpolation()
func message(s:String,seconds:=3.):
	if s.is_empty():return
	toast_message=s
	toast_clock=seconds
func ask():
	if active:return active
	var p:=player.position
	for n in parts:
		if n.has_method("hint") and not str(n.hint(p)).is_empty():return n
	return null
func trigger():
	if active:
		leave_ride()
		return
	var n=ask()
	if not n:
		message("靠近入口或站牌后，出现提示时再按 E")
		return
	guide=false
	if riding:
		riding=false
		wheel=0.
	var result=n.interact(player.position)
	if hud:hud.interaction(n)
	if result is String:
		message(result,clampf(float(result.length())*.156,3.,15.))
		if sounds and result.length()>2:
			if result.contains("咖啡") or result.contains("盖碗茶"):sounds.cue("pour",cam.global_position,-12.5)
			elif result.length()>=42:sounds.cue("paper",cam.global_position,-13.9)
			elif result.contains("印章") or result.contains("邮戳"):sounds.cue("click",cam.global_position)
	if "teleport" in n and n.teleport!=Vector3.INF:
		move_to(n.teleport+UP*.055,n.teleport_look() if n.has_method("teleport_look") else Vector3.INF)
		n.teleport=Vector3.INF
	if "riding" in n and n.riding:
		active=n
		return_to=player.position
		player.velocity=Vector3.ZERO
		pitch=0.
		yaw=0.
		cam.reset_physics_interpolation()
func leave_ride():
	if not active:return
	var position_back:Vector3=active.leave() if active.has_method("leave") else return_to
	active=null
	yaw=0.
	pitch=.0
	move_to(position_back+UP*.05)
	message("已恢复步行")
func completed():
	if hud:hud.arrival(active)
	var place:Vector3=active.arrival
	active=null
	move_to(place+UP*.06)
	message("已抵达　·　M 打开城市地图")

func auto_path(back:bool):
	if active:return
	if guide:guide=false;message("已停步");return
	var nc:=0
	var distance:=INF
	for j in hill.points.size():
		var d:=player.position.distance_to(hill.points[j])
		if d<distance:distance=d;nc=j
	if distance>8.:message("打开 M 地图，选择「南山 · 黄葛古道」开始登山");return
	reverse=back
	path_index=nc
	guide=true
	riding=false
	message("沿古道下山　·　WASD 随时接管" if back else "循古道登山　·　WASD 随时接管",3.3)
func _walk(dt:float)->Vector3:
	var target:Vector3=hill.points[path_index]
	var v:=target-player.position
	v.y=0.
	if v.length()<.57:
		path_index+=-1 if reverse else 1
		if path_index<0 or path_index>=hill.points.size():
			guide=false
			if hud and not reverse:hud.reached("summit")
			message("已到达山脚" if reverse else "南山一棵树  ·  到达山顶")
			return Vector3.ZERO
		target=hill.points[path_index]
		v=target-player.position
		v.y=0.
	var next:Vector3=hill.points[clampi(path_index+(-4 if reverse else 4),0,hill.points.size()-1)]-player.position
	yaw=lerp_angle(yaw,atan2(-next.x,-next.z),minf(dt*3.,1.))
	pitch=lerpf(pitch,-.36 if reverse else .056,minf(dt*2.,1.))
	return v.normalized()

func _physics_process(dt:float):
	if not ready_for_play or get_tree().paused or active or closing:return
	if testing and probe=="freeze":return
	var pad:=test_ride if testing else Vector2.ZERO
	if not testing:
		pad=Vector2(int(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))).limit_length()
		if pad.length()>.0:guide=false
	var dir:=Basis(UP,yaw)*Vector3(pad.x,0.,pad.y)
	if guide:dir=_walk(dt)
	var boost:bool=test_boost if testing else Input.is_key_pressed(KEY_SHIFT)
	brake=riding and (Input.is_physical_key_pressed(KEY_SPACE) if not testing else brake)
	var speed:=5.14 if boost else 2.72
	if guide:speed=4.31
	if riding:
		var limit:float=3.87 if pad.y>0. else (16.5 if boost else 11.3)
		wheel=move_toward(wheel,.0 if brake else dir.length()*limit,dt*(24. if brake else (7.2 if pad.length()>.0 else 11.7)))
		if dir.length()<.1:dir=Vector3(player.velocity.x,0,player.velocity.z).normalized()
		speed=wheel
	if holdoff>0.:holdoff-=dt;dir=Vector3.ZERO
	var v:=player.velocity
	var acc:=dt*maxf(19.,speed*6.)
	v.x=move_toward(v.x,dir.x*speed,acc)
	v.z=move_toward(v.z,dir.z*speed,acc)
	if not player.is_on_floor():v.y=maxf(-41.,v.y-dt*22.)
	elif v.y<=0.:v.y=-.3
	player.velocity=v
	player.move_and_slide()
	movement=Vector2(player.velocity.x,player.velocity.z).length()
	if riding:wheel=minf(wheel,movement+.47)
	if player.is_on_floor() and player.position.y>.45:
		stable+=dt
		if stable>.84:
			stable=0.
			last=player.position
	else:stable=.0
	if player.position.y<-.8 or not player.position.is_finite():
		move_to(last+UP*.16)
		riding=false
		message("已回到岸上")
	var step:=dt*movement
	if player.is_on_floor() and not riding:
		bob+=3.68*step
		footfall+=step
		if footfall>.833:
			footfall=.0
			if sounds:sounds.step(player.position)
	slant=lerpf(slant,minf(movement*.011,.049) if player.is_on_floor() and not riding else .0,minf(1.,dt*7.))

func _process(dt:float):
	if not ready_for_play or closing:return
	if get_tree().paused:
		if hud:hud.frame(dt)
		return
	toast_clock=maxf(.0,toast_clock-dt)
	if active and not active.riding:completed()
	if modules.has("bike"):modules.bike.step(dt)
	if active:
		var anchor:Transform3D=active.ride_view()
		cam.global_transform=anchor*Transform3D(Basis.from_euler(Vector3(pitch,yaw,0.)),Vector3.ZERO)
	elif riding and modules.has("bike"):cam.global_transform=modules.bike.camera()
	else:
		var eye:=player.position+UP*(1.61+sin(bob*2.)*slant*.61+(.077 if riding else .0))
		cam.global_transform=Transform3D(Basis.from_euler(Vector3(pitch,yaw,.0016*slant*sin(bob))),eye)
	cam.fov=lerpf(cam.fov,fov+(2. if riding else 0.),minf(1.,dt*7.))
	light.reflect_view()
	if hud:hud.frame(dt)

func blocking()->bool:return paused or suspended or (hud and hud.opened)
func mouse():
	if closing:return
	if testing:
		if probe=="controls":get_tree().paused=blocking()
		return
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if blocking() else Input.MOUSE_MODE_CAPTURED
	get_tree().paused=blocking()
	Engine.max_fps=6 if suspended else (25 if blocking() else 60)
func toggle_pause(show:bool):
	if hud and hud.opened:hud.map_show(false)
	paused=show
	if hud:hud.pause_show(show)
	if show and active and active.has_method("_loose"):active._loose()
	mouse()
func focus_out():
	if closing:return
	suspended=true
	if active and active.has_method("_loose"):active._loose()
	if ready_for_play:
		if hud and hud.opened:mouse()
		else:toggle_pause(true)
func focus_in():
	if closing:return
	suspended=false
	if ready_for_play:
		cam.current=true
		adjust()
		mouse()
func switch_screen():
	if Time.get_ticks_msec()<guard.limit_ms or suspended:return
	guard.limit_ms=Time.get_ticks_msec()+310
	var win:=get_window()
	if not is_full:
		was_zoomed=win.mode==Window.MODE_MAXIMIZED
		var screen:=win.current_screen
		win.mode=Window.MODE_WINDOWED
		original=Rect2i(win.position,win.size)
		win.borderless=true
		if not testing:win.position=DisplayServer.screen_get_position(screen)
		win.size=DisplayServer.screen_get_size(screen) if not testing else Vector2i(1728,972)
	else:
		win.borderless=false
		win.size=original.size
		win.position=original.position
		if was_zoomed:win.mode=Window.MODE_MAXIMIZED
	is_full=not is_full
	adjust()
func repair(manual:=true):
	var win:=get_window()
	win.mode=Window.MODE_WINDOWED
	win.borderless=false
	win.size=Vector2i(1152,648)
	if not testing:win.move_to_center()
	is_full=false
	quality=0
	cam.current=true
	get_viewport().disable_3d=false
	adjust()
	if manual:
		suspended=false
		toggle_pause(false)
	message("已恢复至轻量窗口")
func quit_game():
	if closing:return
	closing=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	get_tree().paused=false
	if hud:hud.save_notes()
	print("[City] quit")
	get_tree().quit()
func _input(event:InputEvent):
	if testing or closing:return
	dispatch(event)

func dispatch(event:InputEvent):
	if closing:return
	if hud and not suspended and (paused or hud.opened) and (event is InputEventMouseButton or event is InputEventMouseMotion):
		hud.pointer(event)
		return
	if active and active.has_method("cast") and not blocking():
		if event is InputEventKey and not event.pressed and event.physical_keycode==KEY_SPACE:active._trigger(1,false)
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:active._trigger(2,event.pressed)
		if event is InputEventMouseMotion or event is InputEventMouseButton:return
	if event is InputEventKey and event.pressed and not event.echo:
		if (event.ctrl_pressed and event.keycode==KEY_Q) or (event.alt_pressed and event.keycode==KEY_F4):quit_game();return
		if not ready_for_play:return
		if event.ctrl_pressed and event.keycode==KEY_BACKSPACE:repair();return
		if event.keycode==KEY_F11 or (event.alt_pressed and event.keycode==KEY_ENTER):switch_screen();return
		if event.keycode==KEY_ESCAPE:
			if hud and hud.opened:hud.map_show(false)
			elif active and not paused:leave_ride()
			else:toggle_pause(not paused)
			get_viewport().set_input_as_handled()
			return
		if suspended:return
		if hud and (hud.opened or paused):
			hud.key(event)
			return
		match event.physical_keycode:
			KEY_M,KEY_TAB:
				if hud:
					hud.map_show(true)
			KEY_I:
				if hud:hud.book_show()
			KEY_E:
				if event.ctrl_pressed:bike()
				else:trigger()
			KEY_INSERT:bike()
			KEY_C:
				if active and active.has_method("swap"):active.swap()
				elif riding and modules.has("bike"):modules.bike.swap()
			KEY_T:
				if event.ctrl_pressed:weather=(weather+1)%3
				else:tone=(tone+1)%6
				illum()
				message(Daylight.TITLES[tone]+"  ·  "+Daylight.CLIMATE[weather])
			KEY_ENTER: auto_path(event.shift_pressed)
			KEY_SPACE:
				if active and active.has_method("cast"):active.cast()
				elif player.is_on_floor() and not riding and not active:player.velocity.y=5.77
			KEY_H:
				if hud:hud.clean=not hud.clean
			KEY_P:save_photo()
			KEY_F2:change_quality()
			KEY_F9:
				if event.ctrl_pressed and player.is_on_floor() and not active:record_stop()
				elif not event.ctrl_pressed:recall()
			KEY_V:
				silent=not silent
				AudioServer.set_bus_mute(0,silent)
				message("静音" if silent else "环境声已开启")
		return
	if not ready_for_play or blocking():return
	if event is InputEventMouseMotion:
		yaw=wrapf(yaw-event.relative.x*.00246*fov/66.,-PI,PI)
		pitch=clampf(pitch-event.relative.y*.00238*fov/66.,-1.46,1.46)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:fov=maxf(24.,fov-4.)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:fov=minf(86.,fov+4.)
		if event.button_index==MOUSE_BUTTON_MIDDLE:fov=66.
func change_quality():
	quality=(quality+1)%3
	adjust()
	message("画面  ·  "+["轻量","均衡","高清"][quality])
func bike():
	if active:return
	riding=not riding
	guide=false
	wheel=.0
	message("电动车　W 行驶   Shift 加速   空格 刹车   C 视角   Ctrl + E 下车" if riding else "步行漫游")
func save_photo():
	if not hud or running:return
	running=true
	if sounds:sounds.cue("camera",cam.global_position,-9.)
	var old:bool=hud.visible
	hud.visible=false
	await RenderingServer.frame_post_draw
	var pth:=output if testing else OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("都市漫记")
	DirAccess.make_dir_recursive_absolute(pth)
	var id:="重庆 "+Time.get_datetime_string_from_system().replace(":","-")+".png"
	var e:=get_viewport().get_texture().get_image().save_png(pth.path_join(id))
	hud.visible=old
	running=false
	message("已拍摄　·　图片 / 都市漫记 / "+id if e==OK else "相册暂不可用")
func stop_file()->String:
	return output.path_join("trial.cfg") if testing else "user://stop.cfg"
func record_stop():
	var cfg:=ConfigFile.new()
	cfg.set_value("chongqing","p",player.position)
	cfg.set_value("chongqing","look",Vector2(yaw,pitch))
	cfg.set_value("chongqing","sky",Vector2i(tone,weather))
	if cfg.save(stop_file())==OK:message("已记录位置　·　按 F9 返回")
	else:message("位置记录失败")
func recall():
	var cfg:=ConfigFile.new()
	if cfg.load(stop_file())!=OK or not cfg.has_section_key("chongqing","p"):
		message("按 Ctrl + F9 可以记录脚下的位置")
		return
	var p=cfg.get_value("chongqing","p")
	var view=cfg.get_value("chongqing","look",Vector2.ZERO)
	var t=cfg.get_value("chongqing","sky",Vector2i.ZERO)
	if not p is Vector3 or not p.is_finite() or p.length()>4150. or not view is Vector2 or not view.is_finite() or not t is Vector2i:return
	if active:leave_ride()
	yaw=view.x
	pitch=clampf(view.y,-1.46,1.46)
	tone=clampi(t.x,0,5)
	weather=clampi(t.y,0,2)
	illum()
	move_to(p+UP*.095)
	message("已回到记录地点")
func frames(n:int):
	for i in n:await get_tree().process_frame
func physics(n:int):
	for i in n:await get_tree().physics_frame
func photo(key:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	if img and not img.is_empty():
		var err:=img.save_png(output.path_join(key+".png"))
		var draws:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var tri:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)/1000
		var mem:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576
		print("[shot] ",key," ",img.get_size()," draws=",draws," triK=",tri," video=",mem,"MB fps=",Engine.get_frames_per_second())
		check(err==OK,"write "+key)
		img.resize(40,24,Image.INTERPOLATE_BILINEAR)
		var lo:=1.
		var hi:=.0
		for i in 40:
			for j in 24:
				var b:=img.get_pixel(i,j).get_luminance()
				lo=minf(lo,b)
				hi=maxf(hi,b)
		check(hi-lo>.043 and lo<.93,"blank "+key)
		shots+=1
	else:check(false,"no viewport")
func check(ok:bool,s:String):
	if not ok:
		print("[FAIL] ",s)
		errors.append(s)
