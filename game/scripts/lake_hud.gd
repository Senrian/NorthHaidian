extends Control
const Sites = preload("res://scripts/lake_sites.gd")
const PAPER := Color("fff3ce")
const GOLD := Color("ffd088")
const MINT := Color("92e0c7")
const INK := Color("102b2ae8")
var lake
var h
var face:Font
var bold:Font
var panel:StyleBoxFlat
var coast:=PackedVector2Array()

func install(host)->void:
	lake=host
	h=host.h
	h.ui.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	face=h.mats.get_font("sans_medium")
	bold=h.mats.get_font("sans_bold")
	panel=h.hud._sb(INK,9,Color("e7cd9256"),1,0.,0.)
	for j in 129:coast.append(Sites.ring(j/32.))
	hide()

func _process(_dt:float)->void:
	visible=(lake.race>=0 or (lake.skiff.passage and not lake.skiff.quiet)) and not lake.suspended() and h.hud.hud_root.visible and not h.busy_capture
	if visible:queue_redraw()

func _text(origin:Vector2,txt:String,sz:int,ink:Color,strong:=false)->void:
	draw_string(bold if strong else face,origin,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,ink)

func _draw()->void:
	var boat=lake.skiff
	var active:bool=lake.race>=0 and lake.index<lake.gates.size()
	if not active and not boat.passage:return
	var cx:=size.x*.5
	if boat.passage:
		var centre:=Vector2(185,143)
		var guiding:bool=not active and boat.guide_pier>=0
		draw_style_box(panel,Rect2(26,26,318,260 if guiding else 226))
		_text(Vector2(44,56),"芦 雪 潭    /    北 ↑",16,GOLD,true)
		_text(Vector2(218,56),"%4.1f  km/h"%(absf(boat.speed)*3.6),17,PAPER,true)
		draw_set_transform(centre)
		draw_colored_polygon(coast,Color("235054"))
		draw_polyline(coast,Color("b1c8b0"),2.,true)
		for j in Sites.PIERS.size():
			var q:Vector2=Sites.PIERS[j]
			var lit:=j==0 or bool(int(h.market.account.data.lake_lights)&(1<<(j-1)))
			draw_circle(q,5.,GOLD if lit else PAPER,true,-1.,true)
			_text(q+[Vector2(8,14),Vector2(-43,5),Vector2(9,13),Vector2(10,5),Vector2(10,5)][j],["船行","水车","茶亭","风铃","灯台"][j],16,GOLD if lit else PAPER,true)
		if active:
			var path:=PackedVector2Array([boat.at])
			path.append_array(lake.gates.slice(lake.index))
			draw_polyline(path,Color("ffcc7da2"),1.65,true)
			draw_arc(lake.gates[lake.index],7,0,TAU,24,GOLD,2.,true)
		elif guiding:
			var destination:Vector2=Sites.local_point(boat.guide_pier,-8.5)
			draw_arc(Sites.PIERS[boat.guide_pier],9.,0,TAU,32,GOLD,1.7,true)
			draw_set_transform(Vector2.ZERO)
			var bearing:=Vector2(-sin(boat.head),-cos(boat.head)).angle_to(destination-boat.at)
			_text(Vector2(44,269),"%s   %d 米   ·   N 换岸"%[Sites.NAMES[boat.guide_pier],ceili(boat.at.distance_to(destination))],16,PAPER,true)
			draw_set_transform(Vector2(312,263),bearing)
			draw_colored_polygon(PackedVector2Array([Vector2(0,-12),Vector2(-7,8),Vector2(0,4),Vector2(7,8)]),GOLD)
		draw_set_transform(centre+boat.at,-boat.head)
		draw_colored_polygon(PackedVector2Array([Vector2(0,-10),Vector2(-6,7),Vector2(0,4),Vector2(6,7)]),MINT)
		draw_set_transform(Vector2.ZERO)
		var j:int=boat.dock()
		var line:=""
		if boat.bump:
			line="船尾靠岸了    W 向前划离" if boat.reverse_bump else "遇到浅水或木桩    S 倒桨后再转向"
		elif j>=0 and not active:
			line="E 登上%s    W 起桨    A / D 转向    "%Sites.NAMES[j]+("R 短线    Shift + R 环湖" if j==0 else "Esc 返回出发处")
			line+="    H 隐藏提示"
		elif not active and boat.hints_for>0.:
			line="Shift 快划    空格 停船    C 看船头    M 地图    N 选码头    H 隐藏提示    Esc 返回"
		if not line.is_empty():
			var width:=face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+48
			draw_style_box(panel,Rect2(cx-width*.5,size.y-93,width,53))
			_text(Vector2(cx-width*.5+24,size.y-59),line,19,PAPER)
		if not active:
			_text(Vector2(44,238),lake.status(),15,MINT)
			return
	var q:Vector2=lake.gates[lake.index]
	var p:Vector2=boat.at if boat.passage else Vector2(h.player.position.x,h.player.position.z)
	var yaw:float=boat.head if boat.passage else h.player.rotation.y
	var delta:=Vector2(-sin(yaw),-cos(yaw)).angle_to(q-p)
	var point:=Vector2(cx-230,24)
	draw_style_box(panel,Rect2(point,Vector2(460,76)))
	var clock:String=lake.duration(roundi(lake.elapsed*1000.)) if lake.rolling else "等待出发"
	_text(point+Vector2(20,31),Sites.TITLES[lake.race]+"    "+clock,20,PAPER,true)
	var best:=int(h.market.account.data.lake_times.get(str(lake.race),0))
	_text(point+Vector2(20,58),"最佳 "+(lake.duration(best) if best else "待挑战")+"   ·   R 退赛",15,MINT)
	_text(point+Vector2(270,31),"第 %d / %d 标"%[lake.index+1,lake.gates.size()],17,GOLD,true)
	_text(point+Vector2(270,58),"%d 米"%ceili(p.distance_to(q)),18,PAPER)
	var pin:=point+Vector2(417,38)
	draw_arc(pin,22,0,TAU,36,Color("fcd79166"),1.5,true)
	draw_set_transform(pin,delta)
	draw_colored_polygon(PackedVector2Array([Vector2(0,-16),Vector2(-9,11),Vector2(0,6),Vector2(9,11)]),GOLD)
	draw_set_transform(Vector2.ZERO)
