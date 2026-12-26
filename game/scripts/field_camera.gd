extends Node
## A portable viewfinder that works from any walkable location. It reuses
## the seated camera lifecycle, leaving the physics body on its original floor.
const Routes=preload("res://scripts/routes.gd")
const CLOTH:=Color("f9eaca")
const CLOUD:=Color("e4ebe7")
const HEAD:=Color("192424ca")
const PATH:="user://field_notes.cfg"
const DIRECTORY:="user://screenshots/"
const MAX_RECENT:=120
const FIELD_STOPS:=[
	["buck","百望山 · 林间母鹿",Vector3(-1590.18,105.05,-86.672),Vector3(-1592.47,105.95,-92.45),20.,375],
	["doe","关沟 · 松下见鹿",Vector3(-5088.246,101.68,-6943.523),Vector3(-5091.52,102.08,-6947.09),24.,375],
	["fawn","八达岭 · 幼鹿",Vector3(-5501.807,132.51,-7562.179),Vector3(-5506.92,133.12,-7565.72),19.,375],
	["red_tail","百望山 · 树桩上的松鼠",Vector3(-1421.365,54.42,64.9697),Vector3(-1422.55,54.8386,62.5051),15.,480],
	["goose","沙河 · 雁群起飞",Vector3(212.,.248,-2072.34),Vector3(208.,1.611,-2085.8),39.,375],
	["egret","近春园 · 荷塘水鸟",Vector3(-74.65,.056,-112.),Vector3(-77.56,.31,-112.),34.,524],
	["brook","百望山 · 石隙山泉",Vector3(-1541.24,88.31,22.047),Vector3(-1544.53,89.20,17.37),58.,524],
	["dusk","玉湖 · 萤火与蛙鸣",Vector3(-934.1782,.07,-2116.003),Vector3(-938.3,.77,-2112.12),50.,1112]
]
var h
var cam:Camera3D
var active:=false
var lens:CameraAttributesPractical
var old:CameraAttributes
var focal:=28.
var focus:=18.
var target:=18.
var iris:=1
var watching:=""
var grid:=true
var overlay:Control
var frame:ColorRect
var info:Label
var tip:Label
var refresh:=.0
var timer:=.0
var history:Array=[]
var store_path:=""
var folder:=""
var trial:=false
var testing:=false
var docs:=ConfigFile.new()
var presets:=["全景深","自然虚化","浅景深"]

static func install(hub):
	var n:=new()
	n.name="FieldCamera"
	n.h=hub
	n.cam=hub.player.camera
	hub.add_child(n)
	n.testing=hub.main._shot_mode or hub.main._selftest
	n.store_path=PATH
	n.folder=DIRECTORY
	if n.testing:
		n.store_path=hub.main._shot_dir.path_join("trial_notes.cfg")
		n.folder=hub.main._shot_dir.path_join("trial_album")+"/"
		n.trial=OS.get_cmdline_user_args().has("--lens-test")
	if not n.testing or n.trial:n.restore()
	n._overlay()
	n.set_process(false)
	n.set_physics_process(false)
	return n

func frame_stop(index:int)->void:
	if index>=FIELD_STOPS.size() or index<0:return
	h.reset()
	if h.main.atlas_open:h.main._toggle_atlas()
	var row:Array=FIELD_STOPS[index]
	var j:=0
	var best:=INF
	for k in Landmarks.count():
		var d:float=row[2].distance_squared_to(Landmarks.LIST[k].view)
		if d<best:
			best=d
			j=k
	h.main._focus_landmark(j,false,true)
	h.world.weather=0
	h.main.daylight.pace=h.main.daylight.Pace.HOLD
	h.main.daylight.render_hour(row[5]/60.)
	h.player.set_view(row[2],row[3])
	h.player.reset_physics_interpolation()
	h.hud.skip_intro()
	var message:="安静等候片刻    右键取景    左键拍照"
	if row[0]=="brook":message="看向水边按 E 蹲下听泉    右键取景"
	if row[0]=="dusk":message="在岸边稍等一会儿    留意芦苇深处的蛙声"
	h.hud.arrival(row[1],message)
	h.player.zoom=clampf(61./float(row[4]),1.,3.)

func restore()->void:
	history=[]
	if not FileAccess.file_exists(store_path) or docs.load(store_path)!=OK:return
	var payload=docs.get_value("camera","frames",[])
	if payload is Array:
		for row in payload:
			if not row is Dictionary:continue
			var file:String=str(row.get("file",""))
			if not file.begins_with("haidian_") and not file.begins_with("hill_"):continue
			if file==file.get_file() and file.ends_with(".png") and FileAccess.file_exists(folder.path_join(file)):
				history.append(row)
			if history.size()>=MAX_RECENT:break

func _overlay()->void:
	overlay=Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	h.ui.add_child(overlay)
	frame=ColorRect.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.color=Color.WHITE
	frame.material=ShaderMaterial.new()
	frame.material.shader=preload("res://shaders/viewfinder.gdshader")
	overlay.add_child(frame)
	var col:=CenterContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	col.offset_bottom=-39.
	col.offset_top=-79.
	col.grow_horizontal=Control.GROW_DIRECTION_BOTH
	col.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.add_child(col)
	var block:=PanelContainer.new()
	block.add_theme_stylebox_override("panel",h.hud._sb(HEAD,4,Color.TRANSPARENT,0,24.,8.))
	col.add_child(block)
	info=h.hud._lbl("","sans_medium",16,CLOTH,1)
	block.add_child(info)
	tip=h.hud._lbl("滚轮变焦    左键拍照    R 景深    C 构图线    右键收起","sans_medium",16,CLOUD,5)
	overlay.add_child(tip)
	tip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	tip.position.y=38.
	tip.grow_horizontal=Control.GROW_DIRECTION_BOTH
	overlay.hide()

func open(fov:float=-1.)->void:
	if active or h.seated or h.decorating() or h.player.frozen:return
	if h.player.flying or h.player.riding:
		h.hud.show_toast("按 F12 直接留影，步行时可用右键取景",2.1)
		return
	var pt:=cam.global_position
	var f:=-cam.global_basis.z
	focal=clampf(cam.fov if fov<0. else fov,8.,76.)
	h.sit(pt,pt+f*24.)
	cam.fov=focal
	old=cam.attributes
	lens=CameraAttributesPractical.new()
	cam.attributes=lens
	h.hint.hide()
	h.hud._arrive_time=.0
	h.hud._arrival.hide()
	active=true
	refresh=.0
	timer=0.
	target=22.
	focus=target
	grid=true
	set_physics_process(true)
	set_process(true)
	_overlay_state()

func release()->void:
	if not active:return
	active=false
	set_process(false)
	set_physics_process(false)
	overlay.hide()
	cam.attributes=old
	old=null
	lens=null
	watching=""

func _overlay_state()->void:
	overlay.visible=active and h.hud.hud_root.visible and not h.main.window_guard.active and not h.main.atlas_open
	frame.material.set_shader_parameter("grid",grid)
	tip.visible=grid and timer<6.4
	info.visible=grid
	frame.visible=grid

func _process(dt:float)->void:
	if not active:return
	if not h.seated:
		release()
		return
	timer+=dt
	_overlay_state()
	cam.fov=lerpf(cam.fov,focal,1.-exp(-dt*13.6))
	focus=lerpf(focus,target,1.-exp(-dt*7.))
	var strength:=.0 if iris==0 else (.079 if iris==1 else .231)
	strength*=(1.-smoothstep(30.,66.,cam.fov))
	if h.main.window_guard.compact:strength*=.6
	var far:=focus*(1.155 if iris==2 else 1.38)
	var front:=maxf(.16,focus*(.88 if iris==2 else .68))
	lens.dof_blur_amount=strength
	lens.dof_blur_far_enabled=strength>.001 and focus<80.
	lens.dof_blur_near_enabled=strength>.001 and front>1.
	lens.dof_blur_far_distance=far
	lens.dof_blur_far_transition=clampf(focus*(.65 if iris==2 else 1.37),1.2,24.)
	lens.dof_blur_near_distance=front
	lens.dof_blur_near_transition=front*.81
	var equivalent:=roundi(11.98/tan(deg_to_rad(cam.fov*.5)))
	var distance:="远景" if focus>=78. else ("%.1f m"%focus)
	info.text="%s     %d mm    /    %s     %s"%[watching if watching!="" else "取景",equivalent,distance,presets[iris]]

func _physics_process(dt:float)->void:
	refresh-=dt
	if refresh>.0:return
	refresh=.108
	var p:=cam.global_position
	var axis:=-cam.global_basis.z
	var ray:=PhysicsRayQueryParameters3D.create(p,p+axis*127.,1,[h.player.get_rid()])
	var hit:=cam.get_world_3d().direct_space_state.intersect_ray(ray)
	var dist:=p.distance_to(hit.position) if not hit.is_empty() else 115.
	var value:=subject()
	watching=value[0]
	target=clampf(value[1] if watching!="" and (value[1]<dist+1.5 or dist<.22) else dist,.43,116.)
	if watching!="" and target<value[1]-.78:watching=""

func _candidate(list:Array,label:String,node:Node3D,dy:float,span:float)->void:
	if not node or not node.is_visible_in_tree():return
	var p:=node.global_position+Vector3.UP*dy
	var vec:=p-cam.global_position
	var distance:=vec.length()
	if distance<.1 or distance>span:return
	var facing:=-cam.global_basis.z.dot(vec/distance)
	if facing<=.0:return
	var d:=acos(clampf(facing,-1.,1.))/deg_to_rad(cam.fov)
	if d<=.479 and d<list[2] and cam.is_position_in_frustum(p):
		list[0]=label
		list[1]=distance
		list[2]=d

func subject()->Array:
	var list:=["",0.,1.]
	var sq=h.world.get_node_or_null("Squirrel")
	if sq and sq.visible and sq.site>=0:_candidate(list,"松鼠",sq.rig,.159,17.)
	var group=h.world.get_node_or_null("Roe")
	if group and group.visible and group.site>=0:
		_candidate(list,"林间小鹿",group.doe,.55,64.)
		if group.pair:_candidate(list,"幼鹿",group.fawn,.39,57.)
	var sky=h.world.get_node_or_null("Migrants")
	if sky and sky.active>=0:
		for bird in sky.actors:_candidate(list,"雁群",bird,.0,111.)
	var birds=h.get_node_or_null("Wildlife")
	if birds and birds.visible and birds._site>=0:
		_candidate(list,"白鹭",birds._egret,.31,48.)
		_candidate(list,"绿头鸭",birds._drake,.125,36.)
		_candidate(list,"绿头鸭",birds._hen,.125,36.)
	return list

func consume(ev:InputEvent)->bool:
	if h.main.atlas_open or h.modal!="" or h.hud.guide_visible or h.hud.bigmap_visible or h.decorating():return false
	if ev is InputEventMouseButton and ev.pressed:
		if not h.main._shot_mode and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:return false
		if ev.button_index==MOUSE_BUTTON_RIGHT and not (h.seated and not active):
			if active:h.stand()
			else:open()
			return true
		if not active:return false
		if ev.button_index==MOUSE_BUTTON_LEFT:
			h.shoot(true)
			return true
		if ev.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			focal=clampf(focal*(.843 if ev.button_index==MOUSE_BUTTON_WHEEL_UP else 1.186),8.,76.)
			return true
	if not active:return false
	if ev is InputEventMouseMotion:
		if not h.main._shot_mode and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:return true
		var rate:=.00195*clampf(cam.fov/61.,.127,1.12)
		h._view_angles.x=clampf(h._view_angles.x-ev.relative.y*rate,-1.49,1.49)
		h._view_angles.y-=ev.relative.x*rate
		cam.rotation=Vector3(h._view_angles.x,h._view_angles.y,.0)
		return true
	if ev is InputEventKey and ev.pressed and not ev.ctrl_pressed and not ev.alt_pressed:
		if ev.keycode==KEY_C:
			if not ev.echo:
				grid=not grid
				timer=.0
				_overlay_state()
			return true
		if ev.keycode==KEY_R:
			if not ev.echo:
				iris=(iris+1)%3
				grid=true
				timer=.0
			return true
	return false

func write_photo(im:Image,field:bool)->bool:
	if testing and not trial:return true
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:return false
	var stamp:=Time.get_datetime_string_from_system().replace(":","").replace("T","_")
	var file:=("haidian_" if field else "hill_")+stamp+"_%03d.png"%(Time.get_ticks_msec()%1000)
	var path:=folder.path_join(file)
	if im.save_png(path)!=OK:return false
	var what:String=subject()[0]
	var where:=""
	var d:=INF
	var pos:=cam.global_position
	for s in h.stops.values():
		var gap:=pos.distance_to(s.pos)
		if gap<d and gap<13.:
			d=gap
			where=s.name
	for row in Routes.SCENES:
		var gap:=pos.distance_to(row[3])
		if gap<d and gap<108.:
			d=gap
			where=row[1]+" · "+row[2]
	for row in FIELD_STOPS:
		var gap:=pos.distance_to(row[2])
		if row[0]=="dusk" and h.main.daylight.hour<17.7 and h.main.daylight.hour>5.4:continue
		if gap<d+.12 and gap<21.:
			where=row[1]
			d=gap
	if h.ferry.passage:
		where="玉湖 · 舟中"
		d=0.
	for landmark in Landmarks.LIST:
		var gap:=pos.distance_to(landmark.view)
		if gap<d:
			d=gap
			where=landmark.name
	if d>245.:where="京北漫游"
	var city=preload("res://scripts/city_district.gd")
	var district:int=city.around(pos)
	if district>=0:where=city.NAMES[district]
	elif h.world.west and h.world.west.AREA.has_point(Vector2(pos.x,pos.z)):
		var west=h.world.west.Sites
		where="西山 · "+str(west.STOPS[west.closest(Vector2(pos.x,pos.z))][0])
	elif h.world.west and (h.world.north.ridge_distance(Vector2(pos.x,pos.z))<11. or Vector2(pos.x+6324.,pos.z+6836.).length()<75.):
		var west=h.world.west.Sites
		where="北岭 · "+str(west.STOPS[west.closest(Vector2(pos.x,pos.z))][0])
	var minutes:int=posmod(roundi(h.main.daylight.hour*60.),1440)
	history.push_front({"file":file,"where":where,"subject":what,"when":"%02d:%02d"%[minutes/60,minutes%60],"weather":Routes.CONDITIONS[h.world.weather],"lens":roundi(11.98/tan(deg_to_rad(cam.fov*.5)))})
	if history.size()>MAX_RECENT:history.resize(MAX_RECENT)
	docs.set_value("camera","frames",history)
	return docs.save(store_path)==OK
