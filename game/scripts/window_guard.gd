extends CanvasLayer
## Keep the close path responsive while paused or loading. On Windows keep one
## swapchain mode and a fixed internal framebuffer across Alt+Tab and F11.
var main
var w:Window
var active:=false
var desktop:=false
var inactive:=false
var closing:=false
var old_rect:=Rect2i()
var was_maximized:=false
var resizing:=false
var pending_size:=false
var testing:=false
var rules:Dictionary
var compact:=false
var balanced:=false
var _scale_queued:=false
var resume_button:Button
var size_button:Button
var quality_button:Button
var elapsed:=0.
var watch:=0
var switches:=0
var restores:=0
var surface
var _last_intervention:=-22000
var _fault_count:=0
var _manual_test_rate:=false
var _verify_in:=-1.
var _white_reads:=0
var _home_size:=Vector2i.ZERO
var _during_size:=Vector2i.ZERO
var _ticks_left:=0
var _pending_rebuild:=false
var _probe_count:=0
var rebuilt:=0
var _in_review:=false

func install(owner_node)->void:
	main=owner_node
	w=main.get_window()
	layer=90
	process_mode=Node.PROCESS_MODE_ALWAYS
	hide()
	testing=main._shot_mode or main._selftest
	_manual_test_rate=testing and ("--recovery-test" in OS.get_cmdline_user_args() or "--window-test" not in OS.get_cmdline_user_args())
	compact=OS.get_cmdline_user_args().has("--safe")
	rules=main.life.lake.rules
	balanced=not compact and ("--balanced" in OS.get_cmdline_user_args() or (bool(rules.balancedByDefault) and not testing and not "--high" in OS.get_cmdline_user_args()))
	if not testing or OS.get_cmdline_user_args().has("--window-test"):
		surface=preload("res://scripts/present_log.gd").new()
		OS.add_logger(surface)
		w.focus_exited.connect(lost)
		w.focus_entered.connect(regained)
		w.size_changed.connect(_on_size)
		w.close_requested.connect(quit_game)
		w.min_size=Vector2i(768,432)
		if not testing:
			w.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
			w.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
			w.content_scale_size=Vector2i(1600,900)
			if compact:
				w.size=Vector2i(1152,648)
				w.move_to_center()
		Engine.max_fps=rules.maxFps
	else:
		set_process(false)
		set_process_input(false)

func build_menu()->void:
	var shade:=ColorRect.new()
	shade.color=Color(.016,.025,.024,.54)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center:=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var panel:=PanelContainer.new()
	var bg:=StyleBoxFlat.new()
	bg.bg_color=Color("15211ff9")
	bg.border_color=Color("57685c")
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(18)
	bg.set_content_margin_all(32.)
	panel.add_theme_stylebox_override("panel",bg)
	center.add_child(panel)
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",12)
	v.custom_minimum_size.x=385
	panel.add_child(v)
	v.add_child(_label("都市漫记",30,true))
	v.add_child(_label("漫游已暂停　·　按 Esc 继续",16,false))
	v.add_child(HSeparator.new())
	resume_button=_button(v,"继续漫游",resume)
	var records:=HBoxContainer.new()
	records.add_theme_constant_override("separation",10)
	v.add_child(records)
	var write:=_button(records,"记录此处   Ctrl+F9",_location.bind(false))
	var read:=_button(records,"地图查看记录点",_location.bind(true))
	write.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	read.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_button(v,"湖畔小院　去处与声音　  ,",_destinations)
	size_button=_button(v,"全屏　 F11",toggle)
	quality_button=_button(v,"画面精度",_next_quality)
	_button(v,"恢复窗口画面　 Ctrl + Backspace",recover)
	_button(v,"退出游戏　 Ctrl + Q",quit_game)
	_set_quality()
	_text()

func _label(t:String,sz:int,title:bool)->Label:
	var label:=Label.new()
	label.text=t
	label.add_theme_font_override("font",main.mats.get_font("serif_bold" if title else "sans_medium"))
	label.add_theme_font_size_override("font_size",sz)
	label.add_theme_color_override("font_color",Color("f8ebcd") if title else Color("a8bcb4"))
	return label

func _button(box:BoxContainer,t:String,callback:Callable)->Button:
	var b:=Button.new()
	b.text=t
	b.custom_minimum_size.y=48.
	b.add_theme_font_override("font",main.mats.get_font("sans_medium"))
	b.add_theme_font_size_override("font_size",18)
	for pair in [["normal","253834"],["hover","466456"],["pressed","517763"]]:
		var sb:=StyleBoxFlat.new()
		sb.bg_color=Color(pair[1])
		sb.set_corner_radius_all(7)
		b.add_theme_stylebox_override(pair[0],sb)
	b.pressed.connect(callback)
	box.add_child(b)
	return b

func _text()->void:
	if size_button:size_button.text="退出全屏　 F11" if desktop else "全屏　 F11"
	if quality_button:
		var preset:="轻量" if compact else ("均衡" if balanced else "高清")
		var following:="高清" if compact else ("轻量" if balanced else "均衡")
		quality_button.text="画面　%s　·　文字原生　　切到%s"%[preset,following]

func _destinations()->void:
	if inactive or closing:return
	resume()
	if main.atlas_open:main._toggle_atlas()
	if main.hud.bigmap_visible:main._set_bigmap(false)
	main.life.reset()
	main.life.guide()

func _location(load_stop:bool)->void:
	if inactive or closing:return
	resume()
	if main.atlas_open:main._toggle_atlas()
	if main.hud.bigmap_visible:main._set_bigmap(false)
	if load_stop:main.preview_stop("bookmark",0)
	else:main._handle_key(KEY_F9,true)

func _next_quality()->void:
	if compact:
		compact=false
		balanced=false
	elif balanced:
		balanced=false
		compact=true
	else:balanced=true
	_set_quality()

# Scale ONLY the 3D pass. Preserve the same 1600 x 900 logical canvas,
# input transforms, native glyph rasterization and aspect in every mode.
func _scene_scale()->void:
	_scale_queued=false
	if not w or closing or w.size.x<32 or w.size.y<32 or w.mode==Window.MODE_MINIMIZED:return
	if w.content_scale_mode!=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS:return
	var used:=minf(float(w.size.x)/16.,float(w.size.y)/9.)
	var target:float=rules[_profile()+"HeightPx"]/9.
	var factor:=clampf(target/maxf(used,1.),.375,1.)
	if absf(factor-1.)<.002:factor=1.
	# Mobile has no FSR1 pass. A window resize must also keep its FXAA enabled.
	var advanced:=RenderingServer.get_current_rendering_method()=="forward_plus"
	var algorithm:=Viewport.SCALING_3D_MODE_FSR if advanced and factor<.999 else Viewport.SCALING_3D_MODE_BILINEAR
	if w.scaling_3d_mode!=algorithm:w.scaling_3d_mode=algorithm
	if not is_equal_approx(w.scaling_3d_scale,factor):w.scaling_3d_scale=factor
	if algorithm==Viewport.SCALING_3D_MODE_FSR:w.fsr_sharpness=.33
	w.texture_mipmap_bias=-.16 if not compact else .0
	w.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if compact or not advanced else Viewport.SCREEN_SPACE_AA_DISABLED
	print("[Display] window ",w.size," canvas ",w.content_scale_size," scene ",snappedf(factor,.001)," balanced ",balanced," compact ",compact)

func _swap_quality()->void:
	compact=not compact
	_set_quality()

func _profile()->String:
	return "light" if compact else ("balanced" if balanced else "high")

func _set_quality()->void:
	if not main.world:return
	if not testing or "--balanced" in OS.get_cmdline_user_args() or "--window-test" in OS.get_cmdline_user_args() or "--map-test" in OS.get_cmdline_user_args() or "--shop-test" in OS.get_cmdline_user_args():
		w.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		w.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
		w.content_scale_size=Vector2i(1600,900)
		_scene_scale()
	var advanced:=RenderingServer.get_current_rendering_method()=="forward_plus"
	var profile:=_profile()
	w.mesh_lod_threshold=rules[profile+"MeshLodPx"]
	main.player.camera.far=rules[profile+"FarM"]
	w.use_taa=advanced and not compact
	if not advanced:w.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	main.world.env.ssil_enabled=false
	main.world.env.ssr_enabled=advanced and not (compact or balanced)
	main.world.env.ssao_enabled=advanced and not compact
	main.world.env.glow_enabled=not compact
	main.world.sun.directional_shadow_max_distance=rules[profile+"ShadowM"]
	main.world.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if profile=="high" else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_text()

func pause()->void:
	if active or closing or not main._input_ready:return
	active=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	show()
	if main.player and main.player.bike:main.player.bike.silence()
	get_tree().paused=true
	if resume_button:resume_button.grab_focus()

func resume()->void:
	if not active or closing or inactive:return
	get_tree().paused=false
	hide()
	active=false
	if main.atlas_open:
		if not testing:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	else:
		main._mouse_free=false
		main._update_mouse()
	_rebind()
	# Do the last check on the unobstructed game, not under the pause shade.
	_schedule_probe(.48)

func lost()->void:
	if closing:return
	inactive=true
	Engine.max_fps=6 if main._input_ready else 12
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if main._input_ready and not resizing:pause()
	print("[Window] focus out ",Time.get_ticks_msec()," ms, paused ",active)

func regained()->void:
	if closing:return
	inactive=false
	Engine.max_fps=rules.maxFps
	restores+=1
	_schedule_probe()
	watch=3
	if main._input_ready and not resizing and not active:pause()
	print("[Window] focus in ",Time.get_ticks_msec()," ms, size ",w.size)

func _on_size()->void:
	if not _scale_queued and not _in_review and not closing:
		_scale_queued=true
		_scene_scale.call_deferred()
	if w.size.x>=32 and w.size.y>=32:
		watch=3
		if not resizing and not _in_review:_schedule_probe(.59)

func _rebind()->void:
	if not main._input_ready or closing or not main.player:return
	if main.atlas_open:
		main.atlas.visible=true
		main.atlas.aerial.visible=true
		main.atlas.cam.make_current()
	else:
		main.world.visible=true
		main.player.camera.make_current()
		if not main.player.position.is_finite() or main.player.position.y< -15.:
			main._focus_landmark(0,false,true)
	main.hud.map_view.queue_redraw()
	main.hud.bigmap_view.queue_redraw()

func _exit_tree()->void:
	if surface!=null:
		OS.remove_logger(surface)
		surface=null

func _schedule_probe(at:=.34)->void:
	_verify_in=at
	_white_reads=0

func _measure(simulated:Image=null)->void:
	# One small luminance check after a display change. The image never
	# leaves memory. It is not a check on the player's other desktop apps.
	if main.life.busy_capture or not w.get_texture():
		_verify_in=.26
		return
	var frame:Image=simulated if testing and simulated!=null else w.get_texture().get_image()
	_probe_count+=1
	var blank:=not frame or frame.is_empty()
	if not blank:
		frame.resize(16,9,Image.INTERPOLATE_BILINEAR)
		var floor_level:=1.
		for row in 9:
			for col in 16:
				var c:=frame.get_pixel(col,row)
				floor_level=minf(floor_level,minf(c.r,minf(c.g,c.b)))
		blank=floor_level>.966
	if blank:
		_white_reads+=1
		_verify_in=.31 if _white_reads<3 else -1.
		if _white_reads>=3:_pending_rebuild=true
	else:
		_white_reads=0
		_verify_in=-1.

func _surface_step(dt:float)->void:
	if surface==null:return
	var now:=Time.get_ticks_msec()
	var lost_count:int=surface.take_count()
	if lost_count>0:
		_pending_rebuild=true
		_schedule_probe()
	if not main._input_ready or inactive or w.mode==Window.MODE_MINIMIZED or w.size.x<64 or w.size.y<64:return
	if _ticks_left>0:
		_ticks_left-=1
		if _ticks_left==0:
			# A deliberate resize made by the player takes priority.
			if w.size==_during_size and w.mode==Window.MODE_WINDOWED:w.size=_home_size
			_in_review=false
			_rebind()
			watch=3
			_schedule_probe()
		return
	if resizing:return
	if _pending_rebuild and now-_last_intervention>3400:
		_pending_rebuild=false
		if _fault_count>2 and now-_last_intervention<22000:
			# Stop constant refresh attempts, then check again once the
			# display settles. An unresolved white frame must not be lost.
			_schedule_probe((22300-now+_last_intervention)/1000.)
			return
		if now-_last_intervention>=22000:_fault_count=0
		_fault_count+=1
		_last_intervention=now
		rebuilt+=1
		_in_review=true
		if _fault_count>=2 or w.mode!=Window.MODE_WINDOWED:
			# Preserve the actual room, skiff, camera, and return point.
			# This path deliberately does not call _focus_landmark.
			_return_window(true)
			balanced=false
			compact=true
			_set_quality()
		_home_size=w.size
		_during_size=Vector2i(_home_size.x+1 if _home_size.x<=w.min_size.x else _home_size.x-1,_home_size.y)
		w.size=_during_size
		_ticks_left=2
		_rebind()
		print("[Window] refresh display ",rebuilt," compact ",compact)
		return
	if _verify_in>=0. and not active:
		_verify_in-=minf(dt,.11)
		if _verify_in<=0. and watch<=0:
			_verify_in=-1.
			_measure()
		elif _verify_in<0.:_verify_in=.04

func _limit_background_work()->void:
	if not main._input_ready:return
	if _manual_test_rate:return
	# Keep the viewport and swapchain intact on focus loss. Drawing the same
	# paused frame at the outdoor rate wastes time on a shared laptop GPU.
	var cap:=int(rules.maxFps)
	if inactive or w.mode==Window.MODE_MINIMIZED:cap=6
	elif active:cap=24
	elif main.hud and main.hud.bigmap_visible:cap=30
	if Engine.max_fps!=cap:Engine.max_fps=cap

func _process(dt:float)->void:
	if closing:return
	_limit_background_work()
	_surface_step(dt)
	if watch>0 and w.mode!=Window.MODE_MINIMIZED and w.size.x>30 and w.size.y>30:
		watch-=1
		if watch==0:_rebind()
	elapsed+=dt
	if elapsed>30. and main._input_ready:
		elapsed=0.
		print("[Window] alive fps ",Engine.get_frames_per_second()," size ",w.size," memory ",int(OS.get_static_memory_usage()/1048576.)," MiB, focus ",not inactive)

func toggle()->void:
	if _ticks_left>0:
		if w.mode==Window.MODE_WINDOWED and w.size==_during_size:w.size=_home_size
		_ticks_left=0
		_in_review=false
	if resizing:
		pending_size=not pending_size
		return
	resizing=true
	switches+=1
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var screen:=w.current_screen
	if not desktop:
		was_maximized=w.mode==Window.MODE_MAXIMIZED
		if w.mode!=Window.MODE_WINDOWED:w.mode=Window.MODE_WINDOWED
		old_rect=Rect2i(w.position,w.size)
		w.borderless=true
		w.position=DisplayServer.screen_get_position(screen) if not testing else Vector2i(-6500,-4200)
		w.size=DisplayServer.screen_get_size(screen)
		desktop=true
	else:
		_return_window(false)
	_text()
	print("[Window] desktop ",desktop," ",w.size," layout ",w.content_scale_size)
	await get_tree().process_frame
	await get_tree().process_frame
	if closing:return
	resizing=false
	_schedule_probe()
	_rebind()
	if not active and not inactive and main._input_ready and not testing:
		if main.atlas_open:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		else:main._update_mouse()
	# A focus event can arrive during either of the two resize frames.
	# Leave pointer capture released if Alt+Tab landed in another app.
	if inactive and not active:pause()
	if pending_size:
		pending_size=false
		if not inactive:toggle.call_deferred()

func _return_window(reset:bool)->void:
	var screen:=w.current_screen
	var usable:=DisplayServer.screen_get_usable_rect(screen)
	desktop=false
	w.mode=Window.MODE_WINDOWED
	w.borderless=false
	if reset or old_rect.size.x<200:
		w.size=Vector2i(1152,648).min(usable.size-Vector2i(56,86))
		w.position=usable.position+(usable.size-w.size)/2 if not testing else Vector2i(-6000,-4000)
	else:
		w.size=old_rect.size.min(usable.size-Vector2i(12,48))
		w.position=old_rect.position
		if was_maximized:w.mode=Window.MODE_MAXIMIZED
	_text()

func recover()->void:
	if not main._input_ready or closing:return
	pending_size=false
	_ticks_left=0
	_pending_rebuild=false
	_in_review=false
	_return_window(true)
	balanced=false
	compact=true
	_set_quality()
	if main.atlas_open:main._toggle_atlas()
	main.hud.set_hud_visible(true)
	var idx:int=maxi(0,main.hud.active_index)
	_rebind()
	resume()
	print("[Window] safe reset ",idx)

func quit_game()->void:
	if closing:return
	closing=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	# Hide the last rendered frame while the engine unloads the large scene.
	if not testing and w.mode!=Window.MODE_MINIMIZED:w.mode=Window.MODE_MINIMIZED
	print("[Window] normal exit")
	get_tree().paused=false
	get_tree().quit()

func _input(event:InputEvent)->void:
	if not (event is InputEventKey) or not event.pressed or event.echo:return
	var k:InputEventKey=event
	if ((k.ctrl_pressed or k.meta_pressed) and k.keycode==KEY_Q) or (k.alt_pressed and k.keycode==KEY_F4):
		get_viewport().set_input_as_handled()
		quit_game()
	elif k.keycode==KEY_BACKSPACE and k.ctrl_pressed:
		get_viewport().set_input_as_handled()
		recover()
	elif (k.keycode==KEY_F11 or (k.alt_pressed and k.keycode==KEY_ENTER)) and main._input_ready:
		get_viewport().set_input_as_handled()
		toggle()
	elif k.keycode==KEY_ESCAPE and main._input_ready:
		if not active and not main.atlas_open and main.hud.bigmap_visible:return
		if not active and not main.atlas_open and main.life.decorating():
			main.life.yard.editor.stop()
			get_viewport().set_input_as_handled()
			return
		if not active and not main.atlas_open and main.life.modal!="":
			main.life.close()
			get_viewport().set_input_as_handled()
			return
		if not active and not main.atlas_open and main.life.seated:
			main.life.stand()
			get_viewport().set_input_as_handled()
			return
		if not active and not main.atlas_open and (main.hud.guide_visible or main.hud.bigmap_visible):return
		get_viewport().set_input_as_handled()
		if active:resume()
		else:pause()
	elif k.alt_pressed:
		get_viewport().set_input_as_handled()

