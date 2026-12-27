extends Node3D
## World interaction controller. Sitting and inspecting never move the player's
## physics shape, and restore the camera before map travel, walking or riding.
var main
var player:PlayerController
var world:CampusWorld
var hud:CampusHud
var mats:Mats
var ambience
var acoustics:=preload("res://scripts/acoustics.gd").new()
var stops:Dictionary={}
var actions:Dictionary={}
var zones:Dictionary={}
var active:=""
var near:=""
var seated:=false
var photograph:=false
var busy_capture:=false
var ears:=AudioListener3D.new()
var modal:=""
var ui:=CanvasLayer.new()
var veil:ColorRect
var paper:VBoxContainer
var hint:PanelContainer
var prompt:Label
var sign:Label
var _saved_cam:Transform3D
var _saved_fov:float
var _held:=false
var _left:=0.
var _next:=0.
var _last_item:=""
var _last_tick:=-1
var _cue_time:=0.
var _last_cue:=""
var _view_angles:=Vector2.ZERO
var _remember_hud:=false
var _frozen:=false
var _shade:PanelContainer
var _atlas_hint:=false
var hand
var yard
var ferry
var fishing
var highlands
var lake=preload("res://scripts/lake_journey.gd").new()
var lantern
var lens
var market=preload("res://scripts/neighbourhood.gd").new()
var guide_ids:Array=[]
var travel_page:=0
var itinerary=preload("res://scripts/itinerary.gd").new()
const NUMBERS:=[KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0]
func decorating()->bool:return yard and yard.editor and yard.editor.active
const ACCENT:=Color("f2c685")
const PROMPT_GOLD:=Color("ffdb98")
const INK:=Color("f6f2df")
const SUB:=Color("bccac4")
const SURFACE:=Color("192922")
const SUBTLE:=Color("385044")

func install(m)->void:
	main=m
	name="Life"
	world=m.world
	player=m.player
	mats=m.mats
	hud=m.hud
	ambience=m.ambience
	world.add_child(self)
	player.head.add_child(ears)
	ears.clear_current()
	add_child(acoustics)
	acoustics.setup(self)
	ambience.acoustics=acoustics
	world.get_node("Ginkgo").hub=self
	ui.layer=15
	add_child(ui)
	_widgets()
	preload("res://scripts/lake_house.gd").install(self)
	preload("res://scripts/campus_life.gd").install(self)
	preload("res://scripts/wild_life.gd").install(self)
	preload("res://scripts/studio.gd").install(self)
	await main.load_stage(60,"水鸟与林下植被")
	preload("res://scripts/habitat.gd").install(self)
	await main.load_stage(64,"湖畔小院与灶房")
	yard=preload("res://scripts/yard.gd").install(self)
	lantern=preload("res://scripts/lantern.gd").install(self)
	await main.load_stage(68,"树冠与山路")
	if not OS.get_cmdline_user_args().has("--old-canopy"):preload("res://scripts/crown.gd").install(world)
	preload("res://scripts/clearance.gd").install(world)
	preload("res://scripts/valley_light.gd").install(self)
	preload("res://scripts/hill_trail.gd").install(self)
	preload("res://scripts/trail_wear.gd").install(self)
	preload("res://scripts/squirrel.gd").install(self)
	preload("res://scripts/roe.gd").install(self)
	await main.load_stage(72,"湖岸和浅滩")
	preload("res://scripts/lake_edge.gd").install(self)
	preload("res://scripts/islets.gd").install(self)
	preload("res://scripts/creek.gd").install(self)
	await main.load_stage(77,"西山道、山村与古寺")
	await preload("res://scripts/west_ground.gd").new().install(self)
	if "--old-parks" not in OS.get_cmdline_user_args():
		await main.load_stage(79,"万寿山、十七孔桥与西洋楼")
		var courts=preload("res://scripts/palace_district.gd").new()
		add_child(courts)
		await courts.install(self)
		var outskirts:=preload("res://scripts/summer_outskirts.gd").new()
		add_child(outskirts)
		await outskirts.install(self)
		await main.load_stage(81,"百望山岩壁和林下草木")
		var paths:=preload("res://scripts/baiwang_paths.gd").new()
		add_child(paths)
		await paths.install(self)
	await main.load_stage(83,"北岭步道与渡船")
	preload("res://scripts/meadow_air.gd").install(self)
	ferry=preload("res://scripts/punt.gd").install(self)
	preload("res://scripts/migrants.gd").install(self)
	lens=preload("res://scripts/field_camera.gd").install(self)
	guide_ids=stops.keys().slice(7)+stops.keys().slice(0,7)
	market.prepare(self)
	await main.load_stage(85,"环湖栈道与船行")
	lake.install(self)
	await main.load_stage(86,"槐溪山道与高山草甸")
	highlands=preload("res://scripts/ne_district.gd").new()
	add_child(highlands)
	await highlands.install(self)
	var ridges:=preload("res://scripts/alpine_ridges.gd").new()
	add_child(ridges)
	await ridges.install(self)
	fishing=preload("res://scripts/valley_fishing.gd").new()
	add_child(fishing)
	fishing.install(self)
	await main.load_stage(87,"湖面倒影")
	preload("res://scripts/looking_glass.gd").install(self)
	await main.load_stage(88,"街区与行人")
	await preload("res://scripts/city_district.gd").install(self)
	preload("res://scripts/landscape_lod.gd").configure(self)
	print("[Life] stops ",stops.size()," activities ",actions.size()," roofs ",zones.size())

func add_stop(id:String,title:String,spawn:Vector3,look:Vector3,description:String)->void:
	stops[id]={"name":title,"pos":spawn,"look":look,"story":description}

func action(id:String,center:Vector3,radius:float,title:String,callback:Callable)->void:
	actions[id]={"point":center,"d":radius,"title":title,"use":callback,"enabled":true}

func label(id:String,title:String)->void:
	if actions.has(id):actions[id].title=title

func zone(id:String,box:AABB)->void:
	zones[id]=box
	var rain=world.get_node_or_null("Showers")
	if rain:
		rain._roof(Rect2(box.position.x,box.position.z,box.size.x,box.size.z),box.end.y)

func zone_at(p:Vector3)->String:
	for id:String in zones:
		var bounds:AABB=zones[id]
		if bounds.has_point(p):return id
	return ""

func sound(kind:String,at:Vector3)->void:acoustics.play(kind,at)

func stop_at(id:String)->void:
	if not stops.has(id):return
	reset()
	if main.atlas_open:main._toggle_atlas()
	var stop:Dictionary=stops[id]
	var best:=INF
	var idx:=0
	for j in Landmarks.count():
		var d:float=stop.pos.distance_squared_to(Landmarks.LIST[j].view)
		if d<best:
			best=d
			idx=j
	main._focus_landmark(idx,false,true)
	player.set_view(stop.pos,stop.look)
	player.reset_physics_interpolation()
	hud.skip_intro()
	hud.arrival(stop.name,"走近后按 E 或点击左键    / 查看按键")
	_next=0.
	_last_item=""
	_left=0.

func sit(pos:Vector3,look:Vector3)->void:
	if seated:stand()
	_saved_cam=player.camera.transform
	_saved_fov=player.camera.fov
	_frozen=player.frozen
	player.guided=false
	player.wall_guide.cancel()
	player.frozen=true
	player.velocity=Vector3.ZERO
	player.camera.top_level=true
	player.camera.global_position=pos
	player.camera.look_at(look)
	player.camera.fov=54.
	player.camera.reset_physics_interpolation()
	_view_angles=Vector2(player.camera.rotation.x,player.camera.rotation.y)
	seated=true
	active=""

var cruise
func stand()->void:
	if cruise:cruise.abort()
	if fishing:fishing.cancel()
	if highlands:highlands.cancel()
	if not seated:return
	if ferry and ferry.passage:ferry.abort()
	if lake.skiff.passage:lake.skiff.abort()
	if lens and lens.active:lens.release()
	seated=false
	if photograph:ears.clear_current()
	photograph=false
	player.camera.top_level=false
	player.camera.transform=_saved_cam
	player.camera.fov=_saved_fov
	player.camera.reset_physics_interpolation()
	player.frozen=_frozen
	_next=.1

func reset()->void:
	if fishing:fishing.cancel()
	lake.cancel()
	if decorating():yard.editor.stop()
	if modal!="":close()
	stand()
	active=""
	_last_cue=""
	_cue_time=.0
	hint.hide()

func choose()->String:
	if decorating() or player.flying or player.balcony or player.riding or seated or modal!="":return ""
	var eye:=player.camera.global_position
	var axis:=-player.camera.global_basis.z
	var best:=-INF
	var key:=""
	var here:=zone_at(eye)
	for id:String in actions:
		var a:Dictionary=actions[id]
		if not a.enabled:continue
		var to:Vector3=a.point-eye
		var flat:=Vector2(to.x,to.z).length()
		if flat>a.d or absf(to.y)>2.12:continue
		var facing:float=axis.dot(to.normalized())
		if facing<.46 and flat>.73:continue
		if facing< -.06:continue
		if id.begins_with("pick") and (here!="" or facing<.52):continue
		if id.begins_with("wok_") and id!="wok_door" and here!="wok_room":continue
		if id.begins_with("farm_") and id!="farm_door" and here!="farm_room":continue
		if id.begins_with("yard_") and here!="":continue
		if id.begins_with("lake_") and id!="lake_door" and here!="lake_room":continue
		if id.begins_with("hut_") and id not in ["hut_build","hut_door"] and here!="hut_studio":continue
		var score:=facing*2.42-.33*flat-.035*absf(to.y)+(.044 if id==active else 0.)
		if id=="ask_local":score-=.45
		if score>best:
			best=score
			key=id
	return key

func interact()->bool:
	if seated:
		stand()
		return true
	active=choose()
	if active=="":return false
	if Time.get_ticks_msec()-_last_tick<220 and _last_tick>0:return true
	_last_tick=Time.get_ticks_msec()
	_last_item=active
	var a:Dictionary=actions[active]
	var result=a.use.call()
	if result is String and not result.is_empty() and modal=="":hud.show_toast(result,2.65)
	_next=0.
	return true

func _process(delta:float)->void:
	if (fishing and fishing.active) or lake.skiff.passage or busy_capture or decorating() or (lens and lens.active):return
	_cue_time=maxf(.0,_cue_time-delta)
	if hint:hint.modulate.a=move_toward(hint.modulate.a,1. if _cue_time>.0 else .0,delta*3.)
	if not main._input_ready and not main._shot_mode:return
	if modal!="" or main.window_guard.active or main.atlas_open or not hud.hud_root.visible or hud.guide_visible or hud.bigmap_visible or (not main._shot_mode and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED):
		hint.hide()
		return
	_next-=delta
	if _next>0.:return
	_next=.062
	active=choose()
	var line:=""
	if seated:
		line="左键   按快门      ·      C   换机位      ·      滚轮变焦      ·      E   收起" if photograph else "E   起身      ·      鼠标环顾      ·      滚轮变焦"
	elif active!="":
		line="E    "+String(actions[active].title)+"       /       左键"
	else:
		var best:=INF
		var key:=""
		for id:String in actions:
			var a:Dictionary=actions[id]
			if not a.enabled:continue
			var dst:float=player.camera.global_position.distance_to(a.point)
			if dst<best and dst<7.5:
				best=dst
				key=id
		if key!="" and not player.riding and not player.flying and not player.balcony:
			var v:Vector3=player.camera.to_local(actions[key].point)
			var arrow:="身后" if v.z>0. and absf(v.x)<v.z else ("左侧" if v.x< -absf(v.z)*.57 else ("右侧" if v.x>absf(v.z)*.57 else "前方"))
			line="%s   %.1f m    ·    %s"%[arrow,best,actions[key].title]
	if highlands and highlands.in_lift():line="缆车行进中   ·   鼠标环顾   ·   E 返回出发站"
	if ferry and ferry.passage:line=ferry.hint()
	if cruise and cruise.active>=0:line=cruise.hint()
	var cue:="seat" if seated else active
	if ferry and ferry.passage:cue="anchor" if ferry.at_anchor else "crossing"
	if not seated and active=="" and line!="":cue=line.get_slice(" · ",1).strip_edges()
	if cue!=_last_cue:
		_last_cue=cue
		_cue_time=6.5 if seated else (4.8 if active!="" else 2.5)
	if (hud._controls_pin or decorating()) and cue!="":_cue_time=1.
	if line.is_empty():
		hint.hide()
		return
	prompt.text=line
	prompt.add_theme_color_override("font_color",PROMPT_GOLD if active!="" or seated else INK)
	hint.show()

func consume(event:InputEvent)->bool:
	if fishing and fishing.consume(event):return true
	if lake.consume(event):return true
	if lens and lens.consume(event):return true
	if ferry and ferry.passage and ferry.read_key(event):
		_cue_time=4.36
		return true
	if not seated and modal=="" and not hud.guide_visible and not hud.bigmap_visible and yard and yard.editor:
		if event is InputEventKey and event.ctrl_pressed and event.pressed and decorating() and event.keycode not in [KEY_Q,KEY_BACKSPACE]:
			yard.editor.stop()
		if yard.editor.consume(event):return true
	if event is InputEventKey and event.pressed and not event.echo:
		var k:int=event.keycode
		if k in [KEY_ESCAPE,KEY_F11] or event.alt_pressed or event.ctrl_pressed and k in [KEY_Q,KEY_BACKSPACE]:return false
		if k==KEY_F12:return modal!=""
		if modal!="":
			if k==KEY_G and event.ctrl_pressed:close()
			elif modal=="market":market.menu.key(k)
			elif k==KEY_I and modal=="guide":market.menu.bag()
			elif modal=="guide":itinerary.key(k,event.shift_pressed)
			elif k in [KEY_COMMA,KEY_E,KEY_ENTER,KEY_KP_ENTER]:close()
			elif k==KEY_END:main._handle_key(KEY_END)
			return true
		if k==KEY_I and not event.ctrl_pressed and not hud.guide_visible and not hud.bigmap_visible and not seated and not decorating():
			market.menu.bag()
			return true
		if k==KEY_COMMA or (k==KEY_G and event.ctrl_pressed):
			guide()
			return true
		if hud.guide_visible or hud.bigmap_visible:return false
		if seated:
			if photograph and k==KEY_C and not event.ctrl_pressed:
				hand.next_lens()
				return true
			if k in [KEY_E,KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_LEFT,KEY_RIGHT,KEY_DOWN,KEY_SPACE,KEY_ENTER]:
				stand()
				return true
			if k not in [KEY_END,KEY_T,KEY_TAB,KEY_SHIFT,KEY_CTRL]:stand()
		if k==KEY_E and not event.ctrl_pressed and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
			if interact():return true
			if zone_at(player.camera.global_position)!="":
				hud.show_toast("靠近物件并看向它    按 M 打开地图")
				return true
			for id in stops:
				if player.global_position.distance_to(stops[id].pos)<15.:
					hud.show_toast("靠近物件并看向它    按 M 打开地图")
					return true
	if modal!="":return false
	if event is InputEventMouseMotion and seated and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		_view_angles.x=clampf(_view_angles.x-event.relative.y*.002,-1.32,1.32)
		_view_angles.y-=event.relative.x*.002
		player.camera.rotation=Vector3(_view_angles.x,_view_angles.y,0.)
		return true
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if photograph:
				shoot()
				return true
			return interact()
		if seated and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			player.camera.fov=clampf(player.camera.fov+(-4. if event.button_index==MOUSE_BUTTON_WHEEL_UP else 4.),23.,72.)
			return true
	return false

func _widgets()->void:
	var dock:=CenterContainer.new()
	dock.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dock.grow_horizontal=Control.GROW_DIRECTION_BOTH
	dock.grow_vertical=Control.GROW_DIRECTION_BEGIN
	dock.offset_top=-107.
	dock.offset_bottom=-55.
	dock.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(dock)
	hint=PanelContainer.new()
	hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hint.add_theme_stylebox_override("panel",hud._sb(Color("0d1a18f6"),8,Color("7b7657"),1,22.,9.))
	dock.add_child(hint)
	prompt=hud._lbl("","sans_bold",21,PROMPT_GOLD)
	hint.add_child(prompt)
	hint.hide()
	veil=ColorRect.new()
	veil.color=Color(.023,.039,.035,.594)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(veil)
	var center:=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.add_child(center)
	_shade=PanelContainer.new()
	_shade.add_theme_stylebox_override("panel",hud._sb(Color("11211ffb"),14,Color("766c4e"),1,32.,26.))
	center.add_child(_shade)
	paper=VBoxContainer.new()
	paper.add_theme_constant_override("separation",13)
	_shade.add_child(paper)
	veil.hide()

func _open(kind:String)->void:
	if modal=="market" and kind!="market":close()
	if modal=="":
		_held=player.frozen
		_remember_hud=hud.hud_root.visible
	modal=kind
	hud.skip_intro()
	if hud.bigmap_visible:hud.set_bigmap_visible(false)
	if hud.guide_visible:hud.set_guide_visible(false)
	player.frozen=true
	hud.hud_root.visible=false
	hud.set_mouse_captured(false)
	hint.hide()
	for n in paper.get_children():
		paper.remove_child(n)
		n.queue_free()
	veil.show()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func close()->void:
	if modal=="":return
	if modal=="guide":itinerary.hide()
	if modal=="market":market.menu.leave()
	modal=""
	player.frozen=_held
	hud.hud_root.visible=_remember_hud and not hud.hud_hidden
	veil.hide()
	main._mouse_free=false
	main._update_mouse()

func _button(title:String,fn:Callable,parent:Container)->Button:
	var b:=Button.new()
	b.text=title
	b.add_theme_font_override("font",mats.get_font("sans_medium"))
	b.add_theme_font_size_override("font_size",17)
	for pair in [["normal",SURFACE],["hover",SUBTLE],["focus",SUBTLE],["pressed",Color("516748")]]:
		var style:=hud._sb(pair[1],6,Color("ffffff10"),1,15.,8.)
		style.shadow_size=0
		b.add_theme_stylebox_override(pair[0],style)
	b.add_theme_color_override("font_color",INK)
	b.pressed.connect(fn)
	parent.add_child(b)
	return b

func _heading(kicker:String,title:String)->void:
	paper.add_child(hud._lbl(kicker,"sans_medium",13,ACCENT))
	var row:=HBoxContainer.new()
	paper.add_child(row)
	row.add_child(hud._lbl(title,"serif_bold",32,INK))
	row.add_child(hud._spacer())
	_button("返回    Esc",close,row)

func _body(parent,txt:String,width:float,sz:int)->void:
	var l:=hud._lbl(txt,"sans_medium",sz,SUB)
	l.custom_minimum_size.x=width
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing",7)
	parent.add_child(l)

func note(title:String,body:String)->void:
	_open("page")
	paper.custom_minimum_size.x=648.
	_heading("海 淀 北 部    /    随 身 札 记",title)
	_body(paper,body,632.,19)
	paper.add_child(HSeparator.new())
	_button("合上    E",close,paper)

func guide(page:=-1)->void:
	if seated:stand()
	if decorating():yard.editor.stop()
	itinerary.show(self,travel_page if page<0 else page)

func shoot(field:=false)->void:
	if busy_capture or modal!="":return
	busy_capture=true
	hint.hide()
	var prev:=hud.visible
	hud.hide()
	ui.hide()
	await RenderingServer.frame_post_draw
	var im:=get_viewport().get_texture().get_image()
	if im and not im.is_empty() and not main.window_guard.active and not main.atlas_open:
		var framed:bool=hand.photo_taken(im)
		var ok:bool=lens.write_photo(im,field)
		framed=framed and ok
		var msg:="留影已保存    逗号键打开摄影手记" if field else "已冲印并挂上西墙    E 收起相机"
		hud.show_toast(msg if framed else "照片未能全部保存，请检查磁盘空间",2.9)
	ui.show()
	hud.visible=prev and not main.atlas_open
	busy_capture=false
