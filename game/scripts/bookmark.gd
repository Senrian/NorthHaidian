extends RefCounted
## Keep one explicit, local stop. No automatic writes on quit or teleport.
const SLOT:="user://north_trip.json"
const SANDBOX:="user://check_north_trip.json"

static func path(m)->String:
	return SANDBOX if m._shot_mode or m._selftest else SLOT

static func store(m)->bool:
	var p:PlayerController=m.player
	var d=m.daylight
	if p.balcony or p.flying or not p.is_on_floor() or not p.position.is_finite():
		m.hud.show_toast("请回到地面或步道上，再记录位置")
		return false
	var z:=p.global_position
	var record:={"v":1,"x":z.x,"y":z.y,"z":z.z,"yaw":p.yaw,"pitch":p.pitch,"bike":p.riding,
		"third":p.bike_third_person,"landmark":m.hud.active_index,"weather":m.world.weather,
		"hour":d.hour,"preset":d.preset,"orbit":d.orbit,"pace":d.pace,"road":p.route_index}
	var slot:=path(m)
	var tmp:=slot+".tmp"
	var data:=JSON.stringify(record,"",true,true)
	var out:=FileAccess.open(tmp,FileAccess.WRITE)
	if out:
		out.store_string(data)
		out.close()
		if FileAccess.get_file_as_string(tmp)==data and DirAccess.rename_absolute(tmp,slot)==OK:
			m.hud.show_toast("已记录此处    打开地图，选「足迹」返回",3.)
			return true
	m.hud.show_toast("记录失败，请检查可用磁盘空间")
	return false

static func _read(m)->Dictionary:
	var slot:=path(m)
	if not FileAccess.file_exists(slot):return {}
	var text:=FileAccess.get_file_as_string(slot)
	var a=JSON.parse_string(text)
	if not a is Dictionary or a.get("v",0)!=1:return {}
	for k in ["x","y","z","yaw","pitch","landmark","weather","hour","preset","pace","road"]:
		if not (a.get(k) is float or a.get(k) is int) or not is_finite(a[k]):return {}
	for k in ["bike","third","orbit"]:
		if not a.get(k) is bool:return {}
	if not CampusWorld.MAP_RECT.has_point(Vector2(a.x,a.z)) or absf(a.y)>1200.:return {}
	if a.hour<0. or a.hour>=24. or a.weather<0 or a.weather>3 or a.preset<0 or a.preset>3:return {}
	return a

static func recall(m)->bool:
	var a:=_read(m)
	if a.is_empty():
		m.hud.show_toast("还没有可用的记录    Ctrl + F9 记录此处")
		return false
	var p:PlayerController=m.player
	var pos:=Vector3(a.x,a.y,a.z)
	if m.world.west:m.world.west.sync(Vector2(pos.x,pos.z))
	var ray:=PhysicsRayQueryParameters3D.create(pos+Vector3.UP*.38,pos-Vector3.UP*.56,1,[p.get_rid()])
	var ground:=p.get_world_3d().direct_space_state.intersect_ray(ray)
	if ground.is_empty() or ground.normal.y<.42:
		m.hud.show_toast("此处暂时无法落脚，已留在原地")
		return false
	m.hud.set_bigmap_visible(false)
	m.life.reset()
	var d=m.daylight
	d._weather=-1
	m.world.weather=int(a.weather)
	if a.orbit:
		d.render_hour(a.hour)
		d.pace=clampi(int(a.pace),0,2)
		d.progress=clampf(float(a.road)/float(p.north.road.size()-5),0.,1.)
		d._display(true)
	else:d.go_preset(int(a.preset))
	p.set_view(pos,pos+Vector3.UP*p.EYE_HEIGHT+Vector3.FORWARD)
	p.bike_third_person=a.third
	if a.bike:p.toggle_bike()
	p.route_index=clampi(int(a.road),0,p.north.road.size()-1)
	p.yaw=a.yaw
	p.pitch=clampf(a.pitch,-p.PITCH_LIMIT,p.PITCH_LIMIT)
	p._apply_look()
	p.reset_physics_interpolation()
	m.hud.set_active(clampi(int(a.landmark),0,Landmarks.count()-1))
	m.hud.set_guide_visible(false)
	m.hud.set_bigmap_visible(false)
	m._mouse_free=false
	m._update_mouse()
	m.hud.show_toast("已回到记录点    公路上按 Enter 继续骑行" if a.bike else "已回到记录点",3.)
	return true

