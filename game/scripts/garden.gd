extends Node3D
## Moveable courtyard furniture. Footprints use the same dimensions as collision.
const ITEMS:=[
 ["石砌火塘",1.563,1.521,.385,"点火或熄火"],
 ["长木凳",1.376,.632,.926,"坐下看湖"],
 ["满天星花箱",1.413,.567,.589,"浇花"],
 ["落地风灯",.563,.553,1.53,"开关灯"],
 ["藤荫餐桌",2.642,2.144,.805,"围桌小坐"],
 ["海棠树",1.46,1.46,3.941,"花木"],
 ["菜圃",2.416,1.504,.458,"播种、浇水、采收"],
 ["太湖石",1.426,1.282,1.456,"庭石"],
 ["院中茶座",2.42,1.912,.815,"坐下赏景"],
 ["木围栏",2.01,.234,.894,"划分庭院"],
 ["晾衣架",2.671,.721,2.12,"随风摆动"],
 ["柴薪架",1.516,.731,1.247,"旧木与柴薪"]
]
const SAVE:="user://garden.cfg"
const MAX_COUNT:=44
const PAD:=.046
const BASE:=[
 [0,-5.0,9.845,0.],[1,-5.332,11.571,172.],[1,-6.984,9.238,68.],
 [2,3.682,12.16,0.],[2,5.253,12.16,0.],[2,6.834,12.16,0.],
 [3,-2.627,8.976,0.],[3,2.428,8.88,0.],[4,10.876,9.865,0.],
 [5,6.297,9.45,-52.],[6,-13.483,11.34,0.],[6,-13.483,9.442,0.],
 [7,14.187,11.38,14.],[8,-9.665,9.811,-18.],[9,-11.796,12.737,0.],
 [9,-13.945,12.737,0.],[10,-15.976,5.416,89.],[11,-9.836,-2.836,0.]
]
const BAN:=[
 [-.03,4.342,3.176,19.828],[.1,.14,15.934,9.172],[12.55,.45,9.252,8.673],
 [-.46,6.43,27.53,2.13],[12.606,5.752,2.588,4.232],[-8.715,4.191,3.206,1.387],
 [-13.,1.06,5.263,5.142],[-15.05,-4.29,2.169,2.3],[-16.073,10.859,1.879,1.933],
 [16.897,9.756,1.964,1.799],[16.421,2.928,1.894,5.166],
 [-6.462,4.32,.691,.687],[4.495,4.452,.711,.718],[9.202,4.621,.717,.716],[15.6,4.52,.685,.713]
]
var site
var h
var records:Array=[]
var history:Array=[]
var nodes:Array[Node3D]=[]
var effects:Array[Dictionary]=[]
var active:=false
var selected:=1
var degrees:=0.
var at:=Vector2.ZERO
var ok:=false
var reason:=""
var pointed:=-1
var picked:=-1
var ghost:Node3D
var line_mat:=StandardMaterial3D.new()
var tools_panel:PanelContainer
var detail:Label
var status:Label
var _last_tick:=0.
var _sleep:=false
var timer:=0.
var _fire_audio:AudioStreamPlayer3D
var _pending:=false
var _test:=false
var harvest:=0
var spent:=0
var meal_stage:=0
var grower:=preload("res://scripts/wok_patch.gd").new()
var _serial:=0
var plot_seed:=FastNoiseLite.new()
var flame:=ShaderMaterial.new()
var _palette:Dictionary={}
var _model_trees={}


static func install(garden):
	var n:=new()
	n.name="GardenFurniture"
	n.site=garden
	n.h=garden.h
	garden.add_child(n)
	n._init_editor()
	return n

func _init_editor()->void:
	_test=h.main._shot_mode or h.main._selftest
	flame.shader=preload("res://shaders/yard_flame.gdshader")
	line_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	line_mat.albedo_color=Color("ced9a3")
	_palette=site.mats.duplicate()
	_palette["layout"]=line_mat
	for r in [["cotton","f0e1c4"],["indigo","29435a"],["moss","54722d"],["cabbage","9eac4e"],["gold","d69335"],["radish","a71c32"],["ash","332e27"]]:
		var a:=StandardMaterial3D.new()
		a.albedo_color=Color(r[1])
		a.roughness=.922
		_palette[r[0]]=a
	var data:Array=BASE.duplicate(true)
	if not _test and FileAccess.file_exists(SAVE):
		var c:=ConfigFile.new()
		if c.load(SAVE)==OK and c.get_value("layout","version",0)==1:
			var saved=c.get_value("layout","items",null)
			if saved is Array:data=saved
			harvest=maxi(0,int(c.get_value("layout","picked",0)))
			spent=clampi(int(c.get_value("layout","spent",0)),0,harvest)
			meal_stage=clampi(int(c.get_value("layout","meal",0)),0,4) if spent>0 else 0
	for row in data:
		if not row is Array or row.size()<4 or records.size()>=MAX_COUNT:continue
		var k:=int(row[0])
		if k<0 or k>=ITEMS.size():continue
		var p:=Vector2(float(row[1]),float(row[2]))
		var rot:=float(row[3])
		if not p.is_finite() or not is_finite(rot):continue
		var issue:=check(k,p,rot,-1,false)
		if not issue.is_empty():
			print("[Garden] skip ",row," ",issue)
			continue
		var row_data:=[k,p.x,p.y,rot,int(row[4]) if row.size()>4 else (1 if k in [3,6] else 0)]
		if k==6:
			_serial+=1
			row_data[4]=clampi(row_data[4],0,2)
			row_data.append(_serial)
		records.append(row_data)
	_ui()
	_rebuild()
	_tell_kitchen()
	_fire_audio=AudioStreamPlayer3D.new()
	var s=h.acoustics.bank.fire.duplicate()
	s.loop=true
	_fire_audio.stream=s
	_fire_audio.bus=&"Exterior"
	_fire_audio.unit_size=3.8
	_fire_audio.max_distance=22.
	_fire_audio.volume_db=-13.
	add_child(_fire_audio)
	print("[Garden] ",records.size()," objects, ",harvest," crops collected")

func _tell_kitchen()->void:
	if site.kitchen and site.kitchen.has_method("produce"):site.kitchen.produce(self)

func stock()->int:
	return maxi(0,harvest-spent)

# The first step puts a basket in the pot. Persist its use and the new meal
# together, so leaving mid-animation never spends a second basket on reload.
func meal_advance(expected:int)->bool:
	if meal_stage!=expected or expected<0 or expected>4:return false
	if expected==0:
		if stock()==0:return false
		spent+=1
	meal_stage=(expected+1)%5
	if _save():return true
	meal_stage=expected
	if expected==0:spent-=1
	return false

func _save()->bool:
	if _test:return true
	var c:=ConfigFile.new()
	c.set_value("layout","version",1)
	c.set_value("layout","items",records)
	c.set_value("layout","picked",harvest)
	c.set_value("layout","spent",spent)
	c.set_value("layout","meal",meal_stage)
	if c.save(SAVE)==OK:return true
	h.hud.show_toast("庭院未能保存，请检查磁盘空间")
	return false

func _ui()->void:
	var anchor:=CenterContainer.new()
	anchor.mouse_filter=Control.MOUSE_FILTER_IGNORE
	anchor.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	anchor.offset_top=-199.
	anchor.offset_bottom=-47.
	anchor.grow_horizontal=Control.GROW_DIRECTION_BOTH
	anchor.grow_vertical=Control.GROW_DIRECTION_BEGIN
	h.ui.add_child(anchor)
	tools_panel=PanelContainer.new()
	tools_panel.add_theme_stylebox_override("panel",h.hud._sb(Color("10211ff2"),11,Color("a0885d"),1,28.,16.))
	anchor.add_child(tools_panel)
	var lines:=VBoxContainer.new()
	lines.add_theme_constant_override("separation",8)
	tools_panel.add_child(lines)
	var row:=HBoxContainer.new()
	lines.add_child(row)
	detail=h.hud._lbl("","serif_bold",23,Color("f6d49a"))
	row.add_child(detail)
	row.add_child(h.hud._spacer())
	status=h.hud._lbl("","sans_medium",18,Color("e6d7b8"))
	row.add_child(status)
	lines.add_child(HSeparator.new())
	lines.add_child(h.hud._lbl("滚轮 / Q E  选物件        R  旋转        左键  放置        右键  搬动        Delete  收回        Z  撤销        Esc  离开","sans_medium",16,Color("dfebdf")))
	tools_panel.hide()

func inside()->bool:
	var p:Vector3=h.player.global_position-site.O
	return absf(p.x)<18.3 and p.z> -5.3 and p.z<14.3 and absf(p.y)<1.33 and h.zone_at(h.player.camera.global_position)=="" and not h.player.flying and not h.player.riding

func start()->void:
	if active or not inside() or h.seated:return
	active=true
	h.hint.hide()
	picked=-1
	selected=1
	degrees=180.
	tools_panel.show()
	_redraw()
	_preview()

func stop()->void:
	if not active:return
	_cancel_pick()
	active=false
	tools_panel.hide()
	if ghost:
		ghost.queue_free()
		ghost=null

func _cancel_pick()->void:
	if picked>=0 and picked<nodes.size():
		nodes[picked].show()
		_solid(nodes[picked],true)
	picked=-1

func consume(event:InputEvent)->bool:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.alt_pressed or event.ctrl_pressed or event.keycode in [KEY_F11,KEY_END]:return false
		if not active:
			if event.keycode==KEY_B and inside() and not h.seated:
				start()
				return true
			return false
		match event.keycode:
			KEY_B,KEY_ESCAPE:
				if picked!=-1:
					_cancel_pick()
					_redraw()
				else:stop()
			KEY_R:degrees=fposmod(degrees+(-15. if event.shift_pressed else 15.),360.)
			KEY_Q:_change(-1)
			KEY_E:_change(1)
			KEY_Z:_undo()
			KEY_DELETE,KEY_BACKSPACE:_remove()
			KEY_W,KEY_A,KEY_S,KEY_D,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_SHIFT,KEY_SPACE:return false
			_:
				if event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0,KEY_MINUS,KEY_EQUAL]:
					_select([KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0,KEY_MINUS,KEY_EQUAL].find(event.keycode))
		if active:_preview()
		return true
	if active and event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and not _test:return false
		_preview()
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:_change(-1)
			MOUSE_BUTTON_WHEEL_DOWN:_change(1)
			MOUSE_BUTTON_LEFT:_put()
			MOUSE_BUTTON_RIGHT:_pick()
		return true
	return false

func _select(k:int)->void:
	_cancel_pick()
	selected=k
	_redraw()

func _change(delta:int)->void:_select(posmod(selected+delta,ITEMS.size()))

static func _span(k:int)->Vector2:return Vector2(ITEMS[k][1],ITEMS[k][2])

static func _meet(a:Vector2,sa:Vector2,ra:float,b:Vector2,sb:Vector2,rb:float)->bool:
	var v:=b-a
	if v.length_squared()>pow((sa.length()+sb.length())*.5+.08,2.):return false
	var u:=Vector2.from_angle(-ra)
	var w:=Vector2.from_angle(-rb)
	for ax in [u,u.orthogonal(),w,w.orthogonal()]:
		var aa:=absf(u.dot(ax))*sa.x+absf(u.orthogonal().dot(ax))*sa.y
		var bb:=absf(w.dot(ax))*sb.x+absf(w.orthogonal().dot(ax))*sb.y
		if absf(v.dot(ax))>(aa+bb)*.5+PAD:return false
	return true

func check(k:int,p:Vector2,angle:float,skip:=-1,test_player:=true)->String:
	var sa:=_span(k)
	var a:=deg_to_rad(angle)
	var half:=Vector2(absf(cos(a))*sa.x+absf(sin(a))*sa.y,absf(cos(a))*sa.y+absf(sin(a))*sa.x)*.5
	if absf(p.x)+half.x>17.011 or p.y+half.y>13.08 or p.y-half.y< -4.354:return "超出内院"
	for r in BAN:
		if _meet(p,sa,a,Vector2(r[0],r[1]),Vector2(r[2],r[3]),0.):return "留出通行空间"
	if test_player:
		var local:Vector3=h.player.global_position-site.O
		if _meet(p,sa,a,Vector2(local.x,local.z),Vector2(1.137,1.137),0.):return "稍微后退一点"
	for i in records.size():
		if i==skip:continue
		var r:Array=records[i]
		if _meet(p,sa,a,Vector2(r[1],r[2]),_span(r[0]),deg_to_rad(r[3])):return "与"+str(ITEMS[r[0]][0])+"重叠"
	return ""

func _aim()->int:
	var c:Camera3D=h.player.camera
	var eye:Vector3=c.global_position-site.O-Vector3.UP*site.G
	var aim:=-c.global_basis.z
	var score:=8.51
	var index:=-1
	for i in records.size():
		var r:Array=records[i]
		var a:=Basis(Vector3.UP,-deg_to_rad(r[3]))
		var o:Vector3=a*(eye-Vector3(r[1],0.,r[2]))
		var dims:=Vector3(ITEMS[r[0]][1],ITEMS[r[0]][3],ITEMS[r[0]][2])
		var hit=AABB(Vector3(-dims.x*.5,0,-dims.z*.5),dims).grow(.086).intersects_ray(o,a*aim)
		if hit is Vector3 and hit.distance_to(o)<score:
			score=hit.distance_to(o)
			index=i
	return index

func _preview()->void:
	if not ghost or not active:return
	var c:Camera3D=h.player.camera
	var eye:Vector3=c.global_position-site.O
	var v:=-c.global_basis.z
	var dist:=clampf((eye.y-site.G)/maxf(.014,-v.y),1.232,5.033)
	var dest:=eye+v*dist
	at=Vector2(dest.x,dest.z).snapped(Vector2(.125,.125))
	pointed=_aim()
	reason=check(selected,at,degrees,picked)
	if records.size()>=MAX_COUNT and picked==-1:reason="庭院已满"
	ok=reason==""
	ghost.position=Vector3(at.x,site.G+.01,at.y)
	ghost.rotation.y=deg_to_rad(degrees)
	line_mat.albedo_color=Color("bada8b" if ok else "ef7052")
	var label:String=ITEMS[selected][0]
	if picked!=-1:label="搬动  "+label
	detail.text="%02d / %02d    %s     %d°     ·     %s"%[selected+1,ITEMS.size(),label,roundi(degrees),ITEMS[selected][4]]
	var tip:="可以放置" if ok else reason
	if pointed>=0:tip+="    选中 "+str(ITEMS[records[pointed][0]][0])
	status.text="%s       %d / %d"%[tip,records.size(),MAX_COUNT]
	status.add_theme_color_override("font_color",Color("d3e8b8" if ok else "f7ad89"))

func _redraw()->void:
	if ghost:ghost.queue_free()
	ghost=Node3D.new()
	add_child(ghost)
	_prop(ghost,selected,0,true)
	for n in ghost.find_children("*","MeshInstance3D",true,false):
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.transparency=.465
	var s:=_span(selected)
	var g:=Geo.new(_palette)
	for a in [-1.,1.]:
		g.box("layout",Vector3(.037,.012,s.y+.033),Vector3(a*s.x*.5,.037,0.))
		g.box("layout",Vector3(s.x+.035,.012,.037),Vector3(0.,.037,a*s.y*.5))
		g.box("layout",Vector3(.217,.014,.028),Vector3(.081*a,.04,s.y*.5+.129),a*.669)
	site.mesh(g,ghost,"Footprint",20.)

func _remember()->void:
	history.append(records.duplicate(true))
	if history.size()>26:history.pop_front()

func _put()->void:
	if not ok:
		h.hud.show_toast(reason,1.6)
		return
	_remember()
	var idx:=records.size() if picked<0 else picked
	if picked<0:
		var row:=[selected,at.x,at.y,degrees,1 if selected==3 else 0]
		if selected==6:
			_serial+=1
			row.append(_serial)
		records.append(row)
	else:
		records[picked][1]=at.x
		records[picked][2]=at.y
		records[picked][3]=degrees
		picked=-1
	_update_slot(idx)
	_save()
	h.sound("hammer",site.O+Vector3(at.x,.36,at.y))
	h.hud.show_toast("已摆好    "+str(ITEMS[selected][0]),1.66)

func _pick()->void:
	if picked!=-1:
		_cancel_pick()
		_redraw()
		return
	if pointed<0:
		h.hud.show_toast("看向要搬动的物件，再按右键",1.77)
		return
	picked=pointed
	nodes[picked].hide()
	_solid(nodes[picked],false)
	selected=records[picked][0]
	degrees=records[picked][3]
	_redraw()

func _remove()->void:
	var i:=picked if picked!=-1 else pointed
	if i<0:
		h.hud.show_toast("对准要收回的物件",1.44)
		return
	_remember()
	h.hud.show_toast("已收回    "+str(ITEMS[records[i][0]][0])+"       Z  撤销")
	h.sound("click",nodes[i].global_position)
	records.remove_at(i)
	picked=-1
	pointed=-1
	_rebuild()
	_save()

func _undo()->void:
	if not history.size():
		h.hud.show_toast("这次还没有改动")
		return
	var actor:Vector3=h.player.position-site.O
	for row in history[-1]:
		if row in records:continue
		if _meet(Vector2(row[1],row[2]),_span(row[0]),deg_to_rad(row[3]),Vector2(actor.x,actor.z),Vector2(.618,.618),0.):
			h.hud.show_toast("站远一点再撤销，别让家具挡住你")
			return
	picked=-1
	records=history.pop_back()
	_rebuild()
	_save()
	h.hud.show_toast("已撤销上一步")

func _solid(node:Node3D,enabled:bool)->void:
	for c in node.find_children("*","StaticBody3D",true,false):c.collision_layer=1 if enabled else 0

func _rebuild()->void:
	for i in nodes.size():
		remove_child(nodes[i])
		nodes[i].queue_free()
		h.actions.erase("yard_entry"+str(i))
	nodes.clear()
	effects.clear()
	for j in records.size():_update_slot(j)

func _update_slot(i:int)->void:
	var row:Array=records[i]
	var key:="yard_entry"+str(i)
	h.actions.erase(key)
	var n:=Node3D.new()
	var fx:Dictionary={}
	if i>=nodes.size():
		nodes.append(n)
		effects.append(fx)
	else:
		var old:=nodes[i]
		remove_child(old)
		old.queue_free()
		nodes[i]=n
		effects[i]=fx
	add_child(n)
	n.position=Vector3(row[1],site.G,row[2])
	n.rotation.y=deg_to_rad(row[3])
	var k:int=row[0]
	if k==6:n.set_meta("crop_number",row[5])
	_prop(n,k,row[4],false,fx)
	var size:=_span(k)
	if k==5:size=Vector2(.498,.491)
	if k==7:size*=.84
	var tall:float=ITEMS[k][3]
	if k==6:tall=.23
	site.body(n,Vector3.UP*tall*.5,Vector3(size.x,tall,size.y))
	if k in [0,1,2,3,4,6,8]:
		var word:=""
		var v:int=row[4]
		match k:
			0:word="添柴点火" if v==0 else "熄灭火塘"
			1:word="坐到木凳上"
			2:word="给花箱浇水" if v==0 else "再浇一点水"
			3:word="点亮风灯" if v==0 else "熄灭风灯"
			4,8:word="在桌边坐一会儿"
			6:word=["播下小白菜种子","给菜苗浇水","采收小白菜"][clampi(v,0,2)]
		h.action(key,n.global_position+Vector3.UP*minf(1.21,tall),2.276 if k in [4,6,8] else 1.8,word,_use.bind(i))

func _use(i:int)->String:
	if i>=records.size() or active:return ""
	var r:Array=records[i]
	var k:int=r[0]
	var n:=nodes[i]
	var pos:=n.global_position
	var msg:=""
	if k in [1,4,8]:
		var eye:=Vector3(0,1.313,-.02)
		var look:=Vector3(0,1.153,4.44)
		if k!=1:
			eye.z=-.823
			look.y=.677
		h.sit(n.to_global(eye),n.to_global(look))
		return ""
	if k==0 and h.world.weather==3 and r[4]==0:return "雨还没停，等天晴再点火吧"
	if k==6 and effects[i].get("growing",false):return "等一等，菜心还在舒展"
	if k!=6:_remember()
	if k in [2,6] and (k==2 or r[4]==1):
		h.sound("pour",pos)
		_water(n)
		msg="泥土已经湿润，花叶沾满水珠" if k==2 else "已经浇过水，再来看时可以采收"
	elif k==6:
		h.sound("paper",pos)
		if r[4]==2:
			harvest+=1
			msg="小白菜还有 %d 篮    去东灶房右边的汤锅，焯一盘菜心"%stock()
		else:msg="菜苗冒头了，给它浇点水"
	else:
		h.sound("click" if k==3 else "fire",pos)
	if k==6:
		r[4]=(int(r[4])+1)%3
		# Undo moves the bed, never its harvest. Follow it by id when indices
		# change after deleting a different object.
		for snapshot in history:
			for old in snapshot:
				if old[0]==6 and old[5]==r[5]:old[4]=r[4]
	elif k==2:r[4]=1
	else:r[4]=1-int(r[4])
	_update_slot(i)
	if k==6:
		grower.transition(nodes[i],effects[i],r[4])
		if r[4]==0:grower.collect(self,nodes[i])
		_tell_kitchen()
	_save()
	return msg

func _water(item:Node3D)->void:
	var base:=Node3D.new()
	add_child(base)
	base.transform=item.transform
	var can:Node3D=site.model(base,"watering_can_metal_01",Vector3(.42,1.18,.11),.349,-1.57)
	var flow:=CPUParticles3D.new()
	flow.emitting=true
	flow.amount=102
	flow.lifetime=.44
	flow.direction=Vector3(-.18,-1.,0.)
	flow.initial_velocity_min=.98
	flow.initial_velocity_max=1.41
	flow.gravity=Vector3(0.,-7.,0.)
	flow.spread=14.
	flow.position=Vector3(.025,1.043,.11)
	var drop:=SphereMesh.new()
	drop.radius=.007
	drop.height=.039
	drop.radial_segments=4
	drop.rings=2
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("b6d8e3")
	mat.roughness=.091
	drop.material=mat
	flow.mesh=drop
	base.add_child(flow)
	var t:=create_tween()
	t.tween_property(can,"rotation:z",.68,.37)
	t.tween_property(base,"position",base.position-base.basis.x*.555,1.02)
	t.tween_callback(func():flow.emitting=false)
	t.tween_property(can,"rotation:z",0.,.412)
	t.tween_callback(base.queue_free)

func _process(dt:float)->void:
	if active:
		if not inside() or h.seated or h.modal!="" or h.main.atlas_open:stop()
		elif not h.main.window_guard.active:_preview()
	timer+=dt
	_last_tick-=dt
	if _last_tick>0.:return
	var near:bool=h.player.global_position.distance_squared_to(site.O)<61.*61.
	_last_tick=.048 if near else .37
	grower.weather(effects,h.world.weather)
	if not near:
		if _fire_audio.playing:_fire_audio.stop()
		return
	var best:=INF
	var sound_at:=Vector3.ZERO
	for i in effects.size():
		var fx:=effects[i]
		if not fx.has("light") or i==picked:continue
		if fx.has("fire"):
			fx.light.light_energy=(1.744+.267*sin(timer*8.)+.137*sin(timer*18.)) if h.world.weather!=3 else 0.
			fx.fire.visible=h.world.weather!=3
			var d:=nodes[i].global_position.distance_to(h.player.global_position)
			if d<best and fx.fire.visible:
				best=d
				sound_at=nodes[i].position
		else:fx.light.light_energy=.241+1.51*site.lamp_level
	if best<19. and not h.ambience.muted and not h.ambience.aerial and not _test:
		_fire_audio.position=sound_at+Vector3.UP*.26
		if not _fire_audio.playing:_fire_audio.play()
	elif _fire_audio.playing:_fire_audio.stop()

func _light(n:Node3D,at_:Vector3,fx:Dictionary)->void:
	var l:=OmniLight3D.new()
	l.position=at_
	l.omni_range=4.67
	l.omni_attenuation=1.677
	l.light_color=Color("ffb569")
	l.distance_fade_enabled=true
	l.distance_fade_begin=19.
	l.distance_fade_length=8.
	n.add_child(l)
	fx.light=l
func _prop(parent:Node3D,k:int,state:int,preview:bool,fx:Dictionary={})->void:
	var g:=Geo.new(_palette)
	match k:
		0:
			site.model(parent,"stone_fire_pit",Vector3.ZERO,.407)
			for j in 5:
				var dir:=Vector3(sin(j*1.257),0.,cos(j*1.257))
				g.cyl_between("ash",dir*.453+Vector3.UP*.223,-dir*.174+Vector3.UP*.452,.091,10)
			if state>0 and not preview:
				_light(parent,Vector3(0,.941,0),fx)
				fx.fire=Node3D.new()
				parent.add_child(fx.fire)
				for j in 6:
					var a:=j*TAU/6.
					var mi:=MeshInstance3D.new()
					var q:=QuadMesh.new()
					q.size=Vector2(.649,.685+.237*absf(cos(a*7.8)))
					mi.mesh=q
					mi.material_override=flame
					mi.position=Vector3(.216*cos(a),.261+q.size.y*.5,.178*sin(a))
					mi.rotation.y=-a+.279
					mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					mi.visibility_range_end=36.
					fx.fire.add_child(mi)
		1:
			site.model(parent,"painted_wooden_bench",Vector3.ZERO,.938)
		2:
			site.model(parent,"planter_box_02",Vector3.ZERO,.46)
			g.box("dust",Vector3(1.141,.042,.362),Vector3(0.,.409,0))
			for i in 10:
				var plant:Node3D=site.model(parent,"furniture/flower_gazania",Vector3((i-4.5)*.113,.416,.074*cos(i*2.91)),.23+.088*sin(3.4*i),i*1.747,i,33.)
				if state>0:plant.scale*=1.3
		3:
			g.box("paving",Vector3(.391,.189,.391),Vector3(0,.0945,0))
			g.cyl("worn",.069,.107,.805,Vector3.UP*.187,16)
			g.box("hard",Vector3(.478,.062,.478),Vector3(0,.962,0.))
			site.model(parent,"wooden_lantern_01",Vector3.UP*.998,.611)
			if state>0:
				g.blob("honey",Vector3.UP*1.212,Vector3(.097,.141,.097))
				if not preview:_light(parent,Vector3.UP*1.326,fx)
		4:
			site.model(parent,"wooden_picnic_table",Vector3.ZERO,.684,PI*.5)
			site.model(parent,"wok_props/wooden_bowl_01",Vector3(.38,.684,.052),.107,0.)
			for j in 3:site.model(parent,"wok_props/food_apple_01",Vector3(.387+.055*cos(j*2.09),.754,.05+.054*sin(j*2.09)),.092,j*2.)
			site.model(parent,"furniture/ceramic_vase_04",Vector3(-.496,.684,-.07),.313)
		5:
			if not _model_trees.has("blossom"):_model_trees.blossom=preload("res://scripts/crown.gd").library(h.mats.d).get_meta("blossom")[1][0]
			var tree:=MeshInstance3D.new()
			tree.mesh=_model_trees.blossom
			tree.visibility_range_end=122.
			tree.scale=Vector3.ONE*.812
			parent.add_child(tree)
			for i in 22:
				var a:=i*TAU/22.
				g.blob("paving",Vector3(cos(a)*.684,.069,sin(a)*.684),Vector3(.132,.082,.119),9,4)
			for j in 5:
				site.model(parent,"detail/fern_02",Vector3(sin(j*1.26)*.43,.0,cos(j*1.26)*.43),.216,j*.75,j%3,23.)
		6:
			grower.build(self,parent,g,state,preview,fx)
		7:
			var rock:Node3D=site.model(parent,"rock_moss_set_01",Vector3(0.,-.116,0.),1.384,.147,2)
			var span:Vector3=rock.get_meta("span")
			rock.scale.x*=1.316/span.x
			rock.scale.z*=1.171/span.z
			for i in 3:
				site.model(parent,"detail/fern_02",Vector3((i-1)*.323,0.,.379),.48-.067*i,i*1.66,i,24.)
		8:
			site.model(parent,"outdoor_table_chair_set_01",Vector3.ZERO,.861)
		9:
			for s in [-1.,1.]:
				g.box("worn",Vector3(.105,.947,.105),Vector3(.947*s,.457,0.))
				g.box("oak",Vector3(1.846,.087,.066),Vector3(0.,.497+.245*s,0.))
			for j in 12:
				var x:=(j-5.5)*.151
				g.box("pine",Vector3(.103,.814,.034),Vector3(x,.441,.049))
				for s in [-1.,1.]:g.sphere("zinc",.009,Vector3(x,.496+.24*s,.072),1.,7,5)
		10:
			for s in [-1.,1.]:
				g.cyl("pine",.035,.046,2.225,Vector3(1.257*s,0.,0.),10)
				g.box("paving",Vector3(.193,.144,.56),Vector3(s*1.257,.069,0.))
			g.cyl_between("worn",Vector3(-1.332,2.092,0.),Vector3(1.332,2.092,0.),.037,10)
			for j in 4:
				var px:=(j-1.5)*.563
				var cloth:=PlaneMesh.new()
				var l:=1.366-.177*sin(j*4.42)
				cloth.size=Vector2(.491,l)
				cloth.subdivide_width=14
				cloth.subdivide_depth=18
				var mi:=MeshInstance3D.new()
				mi.mesh=cloth
				mi.position=Vector3(px,2.076-l*.5,.031)
				mi.rotation.x=PI*.5
				var cotton:=ShaderMaterial.new()
				cotton.shader=preload("res://shaders/yard_cotton.gdshader")
				cotton.set_shader_parameter("dye",Color(["294868","d5be8d","8c4239","537687"][j]))
				cotton.set_shader_parameter("offset",j*1.156)
				mi.material_override=cotton
				mi.visibility_range_end=49.
				parent.add_child(mi)
				for s in [-1.,1.]:g.box("pine",Vector3(.019,.101,.107),Vector3(px+.192*s,2.087,.009))
		11:
			for s in [-1.,1.]:g.box("hard",Vector3(.079,1.106,.566),Vector3(.697*s,.55,0.))
			g.box("worn",Vector3(1.638,.085,.838),Vector3(0.,1.147,0),0.,.103)
			for j in 6:
				for i in 7-j%2:
					var v:=Vector3((i-(6.-j%2)*.5)*.181,.103+j*.155,.313+.052*cos(j+i))
					g.cyl_between("elm",v,v-Vector3.BACK*.612,.091,11)
					g.cyl_between("pine",v,v+Vector3.BACK*.008,.075,11)
	if not g.tools.is_empty():site.mesh(g,parent,"Furniture",67.)

