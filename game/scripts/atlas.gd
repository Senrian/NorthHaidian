extends Node3D
## Coordinates are metres from the centre of the satellite crop. UTM 50N.
const PLACES := [
 ["清华园",13795,11760,1050],["圆明园",12825,10668,1280],["颐和园",9509,12202,1270],
 ["未名湖",12733,12834,1070],["上地",13477,8492,1320],["西二旗",12308,6268,1470],
 ["永丰",6552,4125,1450],["稻香湖周边",308,1693,1700],["上庄水库",4398,467,1350],
 ["凤凰岭",-4689,90,1470],["香山",3591,12710,1420],["百望山",8403,8360,1020],
 ["玉河湿地",6200,1500,790],["故宫北院区",5486,1271,770],["南沙河",9660,-2020,1030],
 ["沙河站",10908,-4324,1160],["沙河水库",13100,-3000,1620],["昌平西关",6269,-12385,1200],
 ["南口",-2584,-14546,1150],["居庸关",-7015,-19903,1380],["八达岭",-12849,-27788,1330],
 ["延庆站",-14733,-36539,1180],["世园公园",-17340,-37106,1170],["夏都公园",-15457,-38423,1290]]
const STREET_IDS:=[0,14,28,27,31,34,36,37,-1,-1,-1,39,42,43,44,45,46,47,48,50,52,54,55,57]
var cam:=Camera3D.new()
var aerial:=CanvasLayer.new()
var banner:=Label.new()
var city:=MeshInstance3D.new()
var terrain:=MeshInstance3D.new()
var dem:PackedByteArray
var vel:=Vector3.ZERO
var yaw:=.0
var pitch:=-.94
var fov:=54.
var selected:=0
var pins:Array[Label]=[]
var heading:=Label.new()
var help:=Label.new()
var status:=Label.new()
var nav:=Label.new()
var hud:Control
var height_label:=Label.new()

func _elevation(p:Vector2)->float:
	var s:=(p/40.+Vector2(500,1500)).clamp(Vector2.ZERO,Vector2(999,1999))
	var off:=2*(int(s.y)*1001+int(s.x))
	var a:=lerpf(dem.decode_u16(off),dem.decode_u16(off+2),s.x-floorf(s.x))
	var b:=lerpf(dem.decode_u16(off+2002),dem.decode_u16(off+2004),s.x-floorf(s.x))
	return lerpf(a,b,s.y-floorf(s.y))*.125

func setup(font:Font,serif:Font,scenery:ShaderMaterial)->void:
	dem=FileAccess.get_file_as_bytes("res://assets/relief.bin")
	var roads:=Image.new()
	if roads.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/ways.bin"))!=OK:push_error("Cannot decode OSM vectors")
	roads.convert(Image.FORMAT_RGB8)
	roads.generate_mipmaps()
	var material:=ShaderMaterial.new()
	material.shader=load("res://shaders/relief.gdshader")
	material.set_shader_parameter("ways",ImageTexture.create_from_image(roads))
	var northern:=Image.new()
	if northern.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/north_ways.bin"))!=OK:push_error("Cannot decode northern roads")
	northern.convert(Image.FORMAT_RGB8)
	northern.generate_mipmaps()
	material.set_shader_parameter("north",ImageTexture.create_from_image(northern))
	var shadow:=Image.new()
	if shadow.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/occlusion.bin"))!=OK:push_error("Missing building shadow mask")
	shadow.convert(Image.FORMAT_R8)
	shadow.generate_mipmaps()
	material.set_shader_parameter("shade",ImageTexture.create_from_image(shadow))
	material.set_shader_parameter("scene_rgb",scenery.get_shader_parameter("land"))
	material.set_shader_parameter("relief",scenery.get_shader_parameter("elevation"))
	var pm:=PlaneMesh.new()
	pm.size=Vector2(40000,80000)
	pm.center_offset=Vector3(0,0,-20000)
	pm.subdivide_width=999
	pm.subdivide_depth=1999
	terrain.mesh=pm
	terrain.material_override=material
	terrain.custom_aabb=AABB(Vector3(-20000,0,-60000),Vector3(40000,1800,80000))
	terrain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(terrain)
	city.material_override=material.duplicate()
	city.material_override.set_shader_parameter("buildings",true)
	city.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blocks()
	add_child(city)
	cam.far=64000.
	cam.near=5.
	cam.environment=Environment.new()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.background_color=Color(.729,.803,.885)
	cam.environment.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	add_child(cam)
	add_child(aerial)
	aerial.layer=15
	hud=Control.new()
	aerial.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_panel(hud,Vector2(30,28),Vector2(392,123))
	_label(hud,heading,font,14,Vector2(54,44),Color("f1ca85"))
	heading.text="海淀 至 延庆    /    卫星地形   40 × 80 km"
	_label(hud,banner,serif,31,Vector2(52,65))
	_label(hud,height_label,font,15,Vector2(54,116),Color("dce4e4"))
	var foot:=_panel(hud,Vector2(30,-112),Vector2(840,82))
	foot.set_anchors_preset(Control.PRESET_BOTTOM_LEFT,true)
	_label(foot,help,font,16,Vector2(22,13))
	help.text="WASD 移动    空格 / Ctrl 升降    Shift 加速    滚轮变焦    ← → 换景    F10 返回原位"
	_label(foot,status,font,14,Vector2(22,47),Color("ead8b8"))
	var route:=_panel(hud,Vector2(-247,28),Vector2(217,500))
	route.set_anchors_preset(Control.PRESET_TOP_RIGHT,true)
	_label(route,nav,font,16,Vector2(19,15))
	nav.text="快速定位    /    方向键"
	for i in PLACES.size():
		var l:=Label.new()
		_label(route,l,font,17,Vector2(21,54+35*(i%12)))
		l.text=("%02d      "%(i+1))+str(PLACES[i][0])
		pins.append(l)
	var source:=Label.new()
	aerial.add_child(source)
	source.mouse_filter=Control.MOUSE_FILTER_IGNORE
	source.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	source.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	source.grow_vertical=Control.GROW_DIRECTION_BEGIN
	source.offset_left=-530
	source.offset_top=-62
	source.offset_right=-24
	source.offset_bottom=-18
	source.add_theme_font_override("font",font)
	source.add_theme_color_override("font_color",Color.WHITE)
	source.add_theme_font_size_override("font_size",14)
	source.add_theme_constant_override("outline_size",5)
	source.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	source.text="Contains modified Copernicus Sentinel data 2025 · 09 · 08\n© OpenStreetMap contributors   /   Mapzen · SRTM"
	go(0)

func _panel(parent:Control,p:Vector2,s:Vector2)->Panel:
	var box:=Panel.new()
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(.028,.059,.073,.86)
	style.set_corner_radius_all(12)
	style.border_color=Color(1.,1.,1.,.19)
	style.set_border_width_all(1)
	box.add_theme_stylebox_override("panel",style)
	parent.add_child(box)
	box.position=p
	box.size=s
	return box

func _label(parent:Control,l:Label,font:Font,sz:int,p:Vector2,c:=Color.WHITE)->void:
	parent.add_child(l)
	l.position=p
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",c)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE

func _blocks()->void:
	city.mesh=build_city(false)

static func build_city(fringe:bool)->ArrayMesh:
	var f:=FileAccess.open("res://assets/blocks.bin",FileAccess.READ)
	var pts:=PackedVector3Array()
	var norms:=PackedVector3Array()
	var count:=0
	var second:=false
	while true:
		if f.get_position()>=f.get_length():
			if second or fringe:break
			f.close()
			f=FileAccess.open("res://assets/blocks_n.bin",FileAccess.READ)
			second=true
			continue
		var k:=f.get_32()
		var low:=f.get_float()
		var top:=f.get_float()
		var poly:=PackedVector2Array()
		for i in k:poly.append(Vector2(f.get_float(),f.get_float()))
		if fringe:
			# Distant city beyond the edge of the compressed pedestrian set.
			var usable:=true
			for i in k:
				var v:Vector2=(poly[i]-Vector2(12300.,10100.))*.405
				if (v.x<544. and v.y<522. and v.y> -3170.) or v.x< -2120. or v.x>3230. or absf(v.y)>3050.:
					usable=false
					break
				poly[i]=v
			if not usable:continue
			top=maxf(6.,(top-low)*.84)+maxf(0.,low-45.)*.19+3.
			low=-5.
		if Geometry2D.is_polygon_clockwise(poly):poly.reverse()
		var roof:=Geometry2D.triangulate_polygon(poly)
		if roof.is_empty(): continue
		for i in roof:
			pts.append(Vector3(poly[i].x,top,poly[i].y))
			norms.append(Vector3.UP)
		for i in k:
			var a:=poly[i]
			var b:=poly[(i+1)%k]
			var n:=Vector3(b.y-a.y,0,a.x-b.x).normalized()
			var p:=Vector3(a.x,top,a.y)
			var q:=Vector3(b.x,top,b.y)
			var r:=Vector3(a.x,low,a.y)
			var s:=Vector3(b.x,low,b.y)
			pts.append_array(PackedVector3Array([p,r,q,q,r,s]))
			for m in 6:norms.append(n)
		count+=1
	f.close()
	var mesh:=ArrayMesh.new()
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pts
	arrays[Mesh.ARRAY_NORMAL]=norms
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	print("[City] fringe " if fringe else "[Atlas] buildings ",count," · triangles ",pts.size()/3)
	return mesh

func go(i:int)->void:
	selected=posmod(i,PLACES.size())
	var dest:Array=PLACES[selected]
	var p:=Vector2(dest[1],dest[2])
	yaw=.92 if selected>=7 else .25
	pitch=-.57 if selected>=7 else -.88
	var offset:=Vector3(0,0,float(dest[3])/tan(-pitch)).rotated(Vector3.UP,yaw)
	cam.position=Vector3(p.x,_elevation(p)+dest[3],p.y)+offset
	cam.rotation=Vector3(pitch,yaw,0.)
	cam.fov=54.
	vel=Vector3.ZERO
	fov=54.
	nav.text="海淀    1/2    PgDn 翻页" if selected<12 else "北线    2/2    PgUp 翻页"
	for j in pins.size():
		pins[j].visible=(j<12)==(selected<12)
		pins[j].modulate=Color("f9cc79") if j==selected else Color("d4e0e4")
	banner.text=str(dest[0])
	
	_update()

func control(event:InputEvent)->void:
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		var scale_factor:=.0022*cam.fov/54.
		yaw-=event.relative.x*scale_factor
		pitch=clampf(pitch-event.relative.y*scale_factor,-1.569,-.31)
		cam.rotation=Vector3(pitch,yaw,0.)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:fov=maxf(22.,fov-4)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:fov=minf(74.,fov+4)
		if event.button_index==MOUSE_BUTTON_LEFT:
			if Input.mouse_mode==Input.MOUSE_MODE_VISIBLE and hud.visible:
				for i in pins.size():
					if pins[i].visible and pins[i].get_global_rect().grow(5.).has_point(event.position):
						go(i)
						return
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT:go(selected-1)
			KEY_PAGEDOWN,KEY_PAGEUP:go((selected+12)%24)
			KEY_RIGHT:go(selected+1)
			KEY_TAB:hud.visible=not hud.visible
			KEY_ESCAPE:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
			KEY_B:
				city.visible=not city.visible
				terrain.material_override.set_shader_parameter("show_shadows",city.visible)
			KEY_HOME:go(selected)
			KEY_0:go(9 if selected<12 else 21)
			KEY_MINUS:go(10 if selected<12 else 22)
			KEY_EQUAL:go(11 if selected<12 else 23)
			_:
				if event.keycode>=KEY_1 and event.keycode<=KEY_9: go(event.keycode-KEY_1+(0 if selected<12 else 12))

func _update()->void:
	var p:=cam.position
	var above:=p.y-_elevation(Vector2(p.x,p.z))
	height_label.text="离地约 %d m     航向 %03d°     俯角 %d°"%[roundi(above),posmod(roundi(-rad_to_deg(yaw)),360),roundi(-rad_to_deg(pitch))]
	status.text=("B 隐藏建筑（楼高多为估算）" if city.visible else "B 显示建筑")+"    鼠标右键选点    Home 复位    Tab 界面"
	if selected<STREET_IDS.size() and STREET_IDS[selected]>=0:status.text+="    Enter 在地图查看"+str(PLACES[selected][0])

func _process(dt:float)->void:
	if not visible or not cam.current:return
	var dir:=Vector3.ZERO
	if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		dir=Vector3(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_SPACE))-int(Input.is_key_pressed(KEY_CTRL)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	var speed:=clampf(cam.position.y*.39,110.,780.)*(3. if Input.is_key_pressed(KEY_SHIFT) else 1.)
	vel=vel.lerp(dir.normalized().rotated(Vector3.UP,yaw)*speed,1.-exp(-6.*dt))
	var p:=cam.position+vel*dt
	p.x=clampf(p.x,-17800,17500)
	p.z=clampf(p.z,-56000,16100)
	p.y=clampf(p.y,_elevation(Vector2(p.x,p.z))+215.,6900.)
	cam.position=p
	cam.fov=lerpf(cam.fov,fov,1.-exp(-9.*dt))
	_update()

