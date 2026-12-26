class_name HdUtil
extends RefCounted
## 海淀扩展区通用建筑 / 街道家具工具：现代楼宇、沿街商铺、车站、路牌、人行横道等。

# ============================================================ 文字与招牌

static func text(w: CampusWorld, txt: String, pos: Vector3, gh: float, col: Color, ry: float, font_key: String = "sans_bold", outline: int = 0, outline_col: Color = Color(0, 0, 0, 0)) -> Label3D:
	return w._label(w.props_root, txt, pos, gh, col, font_key, ry, outline, outline_col)


static func facade_face_pos(face: String, x1: float, x2: float, z1: float, z2: float, y: float, out: float) -> Dictionary:
	var cx := (x1 + x2) * 0.5
	var cz := (z1 + z2) * 0.5
	match face:
		"n":
			return {"p": Vector3(cx, y, z1 - out), "ry": PI}
		"w":
			return {"p": Vector3(x1 - out, y, cz), "ry": -PI * 0.5}
		"e":
			return {"p": Vector3(x2 + out, y, cz), "ry": PI * 0.5}
		_:
			return {"p": Vector3(cx, y, z2 + out), "ry": 0.0}


static func facade_sign(w: CampusWorld, txt: String, face: String, x1: float, x2: float, z1: float, z2: float, y: float, gh: float, panel_mat: String = "sign_blue", text_col: Color = Color(0.97, 0.96, 0.92), panel: bool = true) -> void:
	# Small metal lettering mounted directly on the stone spandrel or mullions.
	if txt.is_empty() or txt in ["软件园A座","软件园B座","上地国际","软件园展示中心","西二旗站   地铁入口","上地科技大厦","上地软件大厦","上地国际科技大厦","上地金融大厦"]:return
	var fp:=facade_face_pos(face,x1,x2,z1,z2,y,.26)
	var pigment:="b64a3e" if panel_mat=="sign_red" else ("dac9a8" if panel else text_col.to_html(false))
	letters(w,txt,fp.p,gh*.83,fp.ry,pigment)

static var _type:Dictionary={}
static func letters(w:CampusWorld,txt:String,p:Vector3,gh:float,yaw:float,hex:String)->void:
	var key:="letter_"+hex
	if not w.mats.d.has(key):w.mats._std(key,Color(hex),.359,.32)
	# Outline intersections are united before triangulation in glyph.py.
	if _type.is_empty():_type=JSON.parse_string(FileAccess.get_file_as_string("res://assets/glyphs.bin"))
	var width:=0.
	for ch in txt:
		if not _type.has(ch):
			text(w,txt,p,gh,Color(hex),yaw)
			print("[Letters] missing ",ch," in ",txt)
			return
		width+=float(_type[ch][0])+.048
	var cursor:=-(width-.048)*.5
	var g:=Geo.new(w.mats.d)
	for ch in txt:
		var glyph:Array=_type[ch]
		var tri:Array=glyph[1]
		for i in range(0,tri.size(),6):
			var a:=Vector3(cursor+tri[i],tri[i+1]-.383,.065)
			var b:=Vector3(cursor+tri[i+2],tri[i+3]-.383,.065)
			var c:=Vector3(cursor+tri[i+4],tri[i+5]-.383,.065)
			g.tri(key,a,b,c)
			g.tri(key,c-Vector3.BACK*.125,b-Vector3.BACK*.125,a-Vector3.BACK*.125)
		for ring in glyph[2]:
			for k in range(0,ring.size()-2,2):
				var a:=Vector3(cursor+ring[k],ring[k+1]-.383,.065)
				var b:=Vector3(cursor+ring[k+2],ring[k+3]-.383,.065)
				g.quad(key,a,b,b-Vector3.BACK*.125,a-Vector3.BACK*.125)
		cursor+=float(glyph[0])+.048
	var obj:=g.commit(w.props_root,"Letterform",true)
	obj.position=p
	obj.rotation.y=yaw
	obj.scale=Vector3.ONE*gh
	obj.visibility_range_end=maxf(105.,gh*225.)

# ============================================================ 现代楼宇

static func tower(w: CampusWorld, g: Geo, x1: float, x2: float, z1: float, z2: float, h: float, body: String, glass: String, opt: Dictionary = {}) -> void:
	var style: String = str(opt.get("style", "curtain"))
	var face: String = str(opt.get("face", "n"))
	var name_t: String = str(opt.get("name", ""))
	var sign_t: String = str(opt.get("sign", ""))
	var sign_face: String = str(opt.get("sign_face", face))
	var sign_y: float = float(opt.get("sign_y", 0.0))
	var roof_mat: String = str(opt.get("roof_mat", "roof_modern"))
	var base_h: float = float(opt.get("base_h", 4.8))
	var trim: String = str(opt.get("trim", "steel_gray"))
	var wx := x2 - x1
	var wz := z2 - z1
	var cx := (x1 + x2) * 0.5
	var cz := (z1 + z2) * 0.5
	var rec_col: Color = opt.get("map_color", Color(0.42, 0.47, 0.52))
	if w.mats.d.has("bay_"+glass): glass="bay_"+glass
	# —— 裙房 ——
	g.box_b(body, x1, x2, 0.0, base_h, z1, z2)
	g.box_b(glass, x1 + 0.55, x2 - 0.55, 0.95, base_h - 0.65, z2, z2 + 0.09)
	g.box_b(glass, x1 + 0.55, x2 - 0.55, 0.95, base_h - 0.65, z1 - 0.09, z1)
	g.box_b(glass, x1 - 0.09, x1, 0.95, base_h - 0.65, z1 + 0.55, z2 - 0.55)
	g.box_b(glass, x2, x2 + 0.09, 0.95, base_h - 0.65, z1 + 0.55, z2 - 0.55)
	g.box_b(trim, x1 - 0.24, x2 + 0.24, base_h - 0.36, base_h + 0.06, z1 - 0.24, z2 + 0.24)

	# —— 标准层 ——
	if style == "curtain":
		g.box_b(glass, x1 + 0.28, x2 - 0.28, base_h, h, z1 + 0.28, z2 - 0.28)
		var fl := float(opt.get("floor_h", 3.9))
		var y := base_h + fl
		while y < h - 1.4:
			g.box_b(body, x1 + 0.10, x2 - 0.10, y, y + 0.34, z2 - 0.60, z2 - 0.10)
			g.box_b(body, x1 + 0.10, x2 - 0.10, y, y + 0.34, z1 + 0.10, z1 + 0.60)
			g.box_b(body, x1 + 0.10, x1 + 0.60, y, y + 0.34, z1 + 0.10, z2 - 0.10)
			g.box_b(body, x2 - 0.60, x2 - 0.10, y, y + 0.34, z1 + 0.10, z2 - 0.10)
			y += fl
		# 竖向装饰肋
		var bays := maxi(2, int(wx / 6.0))
		for i in range(1, bays):
			var fx := lerpf(x1 + 0.28, x2 - 0.28, float(i) / float(bays))
			g.box_b(body, fx - 0.10, fx + 0.10, base_h, h, z2 - 0.36, z2 - 0.02)
			g.box_b(body, fx - 0.10, fx + 0.10, base_h, h, z1 + 0.02, z1 + 0.36)
		var bays_z := maxi(2, int(wz / 6.0))
		for i in range(1, bays_z):
			var fz := lerpf(z1 + 0.28, z2 - 0.28, float(i) / float(bays_z))
			g.box_b(body, x2 - 0.36, x2 - 0.02, base_h, h, fz - 0.10, fz + 0.10)
			g.box_b(body, x1 + 0.02, x1 + 0.36, base_h, h, fz - 0.10, fz + 0.10)
		# 四角柱
		for sx: float in [x1 + 0.16, x2 - 0.16]:
			for sz: float in [z1 + 0.16, z2 - 0.16]:
				g.box("steel_gray", Vector3(0.62, h - base_h, 0.62), Vector3(sx, (base_h + h) * 0.5, sz))
	elif style == "strip":
		g.box_b(body, x1, x2, base_h, h, z1, z2)
		var fl2 := float(opt.get("floor_h", 3.8))
		var y2 := base_h + 0.9
		while y2 < h - 1.9:
			g.box_b(glass, x1 + 0.35, x2 - 0.35, y2, y2 + 1.55, z2, z2 + 0.07)
			g.box_b(glass, x1 + 0.35, x2 - 0.35, y2, y2 + 1.55, z1 - 0.07, z1)
			g.box_b(glass, x1 - 0.07, x1, y2, y2 + 1.55, z1 + 0.35, z2 - 0.35)
			g.box_b(glass, x2, x2 + 0.07, y2, y2 + 1.55, z1 + 0.35, z2 - 0.35)
			y2 += fl2
		var piers := maxi(3, int(wx / 7.5))
		for i in range(1, piers):
			var px := lerpf(x1, x2, float(i) / float(piers))
			g.box("trim" if trim == "" else trim, Vector3(0.55, h - base_h, 0.22), Vector3(px, (base_h + h) * 0.5, z2 + 0.11))
			g.box("trim" if trim == "" else trim, Vector3(0.55, h - base_h, 0.22), Vector3(px, (base_h + h) * 0.5, z1 - 0.11))
	elif style == "residential":
		g.box_b(body, x1, x2, base_h, h, z1, z2)
		var fl3 := 3.0
		var floors := int((h - base_h) / fl3)
		var bays_x := maxi(2, int(wx / 4.2))
		var bays_z := maxi(1, int(wz / 5.0))
		for fi in range(floors):
			var fy := base_h + float(fi) * fl3 + 1.1
			for bi in range(bays_x):
				var bx := lerpf(x1 + 1.3, x2 - 1.3, (float(bi) + 0.5) / float(bays_x))
				g.box_b(glass, bx - 0.85, bx + 0.85, fy, fy + 1.5, z2, z2 + 0.07)
				g.box_b(glass, bx - 0.85, bx + 0.85, fy, fy + 1.5, z1 - 0.07, z1)
				if bi % 2 == 0:
					# 阳台：外挑板 + 玻璃栏板
					g.box_b("facade_white", bx - 1.15, bx + 1.15, fy - 0.42, fy - 0.28, z2, z2 + 1.05)
					g.box_b("glass_cool", bx - 1.15, bx + 1.15, fy - 0.28, fy + 0.62, z2 + 0.98, z2 + 1.05)
				if (bi + fi) % 3 == 0:
					g.box_b("facade_gray", bx + 1.20, bx + 1.85, fy - 0.35, fy + 0.25, z2, z2 + 0.32)
			for bi in range(bays_z):
				var bz := lerpf(z1 + 1.5, z2 - 1.5, (float(bi) + 0.5) / float(bays_z))
				g.box_b(glass, x2, x2 + 0.07, fy, fy + 1.4, bz - 0.7, bz + 0.7)
				g.box_b(glass, x1 - 0.07, x1, fy, fy + 1.4, bz - 0.7, bz + 0.7)
		# 深色屋顶压顶，单元分隔墙
		var units := maxi(1, int(wx / 12.0))
		for i in range(1, units):
			var ux := lerpf(x1, x2, float(i) / float(units))
			g.box("facade_warm", Vector3(0.5, h - base_h, wz + 0.16), Vector3(ux, (base_h + h) * 0.5, cz))
	elif style == "classic":
		g.box_b(body, x1, x2, base_h, h, z1, z2)
		var fl4 := 4.0
		var y4 := base_h + 1.0
		while y4 < h - 2.2:
			g.box_b(glass, x1 + 1.4, x2 - 1.4, y4, y4 + 2.2, z2, z2 + 0.06)
			g.box_b(glass, x1 + 1.4, x2 - 1.4, y4, y4 + 2.2, z1 - 0.06, z1)
			var mull := maxi(2, int(wx / 3.6))
			for i in range(1, mull):
				var mx := lerpf(x1 + 1.4, x2 - 1.4, float(i) / float(mull))
				g.box("pale_stone", Vector3(0.22, 2.2, 0.16), Vector3(mx, y4 + 1.1, z2 + 0.08))
				g.box("pale_stone", Vector3(0.22, 2.2, 0.16), Vector3(mx, y4 + 1.1, z1 - 0.08))
			g.box("pale_stone", Vector3(wx + 0.3, 0.26, 0.22), Vector3(cx, y4 - 0.35, z2 + 0.05))
			g.box("pale_stone", Vector3(wx + 0.3, 0.26, 0.22), Vector3(cx, y4 - 0.35, z1 - 0.05))
			y4 += fl4
		# 壁柱
		var cols := maxi(2, int(wx / 6.5))
		for i in range(cols + 1):
			var qx := lerpf(x1 + 0.3, x2 - 0.3, float(i) / float(cols))
			g.box("pale_stone", Vector3(0.62, h - base_h - 0.6, 0.30), Vector3(qx, (base_h + h - 0.6) * 0.5, z2 + 0.08))
	else:
		g.box_b(body, x1, x2, base_h, h, z1, z2)

	# —— 女儿墙 / 屋顶 / 设备 ——
	g.box_b(trim, x1 - 0.12, x2 + 0.12, h - 0.5, h + 0.55, z1 - 0.12, z1 + 0.45)
	g.box_b(trim, x1 - 0.12, x2 + 0.12, h - 0.5, h + 0.55, z2 - 0.45, z2 + 0.12)
	g.box_b(trim, x1 - 0.12, x1 + 0.45, h - 0.5, h + 0.55, z1 + 0.45, z2 - 0.45)
	g.box_b(trim, x2 - 0.45, x2 + 0.12, h - 0.5, h + 0.55, z1 + 0.45, z2 - 0.45)
	g.box_b(roof_mat, x1 + 0.45, x2 - 0.45, h + 0.02, h + 0.18, z1 + 0.45, z2 - 0.45)
	var crown_h: float = float(opt.get("crown_h", 0.0))
	if crown_h > 0.0:
		g.box_b(glass, x1 + wx * 0.20, x2 - wx * 0.20, h + 0.55, h + 0.55 + crown_h, z1 + wz * 0.20, z2 - wz * 0.20)
		g.box_b(trim, x1 + wx * 0.18, x2 - wx * 0.18, h + 0.55 + crown_h - 0.25, h + 0.75 + crown_h, z1 + wz * 0.18, z2 - wz * 0.18)
	else:
		var eq_w := minf(wx * 0.30, 7.0)
		var eq_d := minf(wz * 0.28, 6.0)
		g.box_b("facade_gray", cx - wx * 0.22 - eq_w * 0.5, cx - wx * 0.22 + eq_w * 0.5, h + 0.18, h + 1.85, cz - eq_d * 0.5, cz + eq_d * 0.5)
		g.box_b("facade_gray", cx + wx * 0.16 - eq_w * 0.42, cx + wx * 0.16 + eq_w * 0.42, h + 0.18, h + 1.45, cz + wz * 0.12 - eq_d * 0.4, cz + wz * 0.12 + eq_d * 0.4)
		# 太阳能板 / 冷却塔
		g.box_b("solar_panel", cx + wx * 0.05, cx + wx * 0.38, h + 0.55, h + 0.66, cz - wz * 0.30, cz - wz * 0.10)
		if h > 42.0:
			g.cyl("steel_gray", 0.08, 0.14, 7.5, Vector3(cx, h + 0.55, cz), 8)
			g.sphere("sig_red", 0.22, Vector3(cx, h + 8.1, cz), 1.0, 10, 5)

	# —— 入口雨棚 ——
	var front_width := wz if face in ["e","w"] else wx
	var cw := minf(front_width * 0.42, 11.0)
	match face:
		"n":
			g.box_b(trim, cx - cw * 0.5, cx + cw * 0.5, base_h - 0.55, base_h - 0.30, z1 - 2.6, z1)
			g.cyl(trim, 0.14, 0.16, base_h - 0.55, Vector3(cx - cw * 0.5 + 0.35, 0.0, z1 - 2.35), 10)
			g.cyl(trim, 0.14, 0.16, base_h - 0.55, Vector3(cx + cw * 0.5 - 0.35, 0.0, z1 - 2.70 + 0.35), 10)
		"s":
			g.box_b(trim, cx - cw * 0.5, cx + cw * 0.5, base_h - 0.55, base_h - 0.30, z2, z2 + 2.6)
			g.cyl(trim, 0.14, 0.16, base_h - 0.55, Vector3(cx - cw * 0.5 + 0.35, 0.0, z2 + 2.35), 10)
			g.cyl(trim, 0.14, 0.16, base_h - 0.55, Vector3(cx + cw * 0.5 - 0.35, 0.0, z2 + 2.35), 10)
		"w":
			g.box_b(trim, x1 - 2.6, x1, base_h - 0.55, base_h - 0.30, cz - cw * 0.5, cz + cw * 0.5)
			g.cyl(trim, 0.14, 0.16, base_h - 0.55, Vector3(x1 - 2.35, 0.0, cz - cw * 0.5 + 0.35), 10)
			g.cyl(trim, 0.14, 0.16, base_h - 0.55, Vector3(x1 - 2.35, 0.0, cz + cw * 0.5 - 0.35), 10)
		"e":
			g.box_b(trim, x2, x2 + 2.6, base_h - 0.55, base_h - 0.30, cz - cw * 0.5, cz + cw * 0.5)
			g.cyl(trim, 0.14, 0.16, base_h - 0.55, Vector3(x2 + 2.35, 0.0, cz - cw * 0.5 + 0.35), 10)
			g.cyl(trim, 0.14, 0.16, base_h - 0.55, Vector3(x2 + 2.35, 0.0, cz + cw * 0.5 - 0.35), 10)
	# 入口门套
	var dp := facade_face_pos(face, x1, x2, z1, z2, 2.1, 0.10)
	var dr: float = dp["ry"]
	var dpos: Vector3 = dp["p"]
	# Local +Z points out of the entrance. The slab and door share that basis.
	g.push_tr(Vector3(dpos.x, 0., dpos.z),dr)
	var leaf := minf(1.09,cw*.21)
	var surround := leaf*1.91
	var head := minf(base_h-.73,3.87)
	g.box_b("main_stone_dark",-cw*.49,cw*.49,.012,.134,.0,2.11)
	g.box_b("curb",-cw*.49,cw*.49,.02,.092,2.11,2.41)
	g.box_b("black_iron",-1.18*leaf,1.18*leaf,.13,.143,.35,1.48)
	g.box_b(trim,-surround-.12,surround+.12,.13,head,.0,.17)
	for side:float in [-1.,1.]:
		g.box_b("glass_deep",side*.021,side*leaf,.18,2.73,.15,.249)
		g.box_b("glass_cool",side*(leaf+.09),side*surround,.29,2.73,.15,.223)
		g.box_b("glass_soft",side*.044,side*surround,2.83,head-.05,.15,.207)
		g.box("steel_gray",Vector3(.082,2.59,.16),Vector3(side*(leaf+.043),1.47,.206))
		g.box("chrome",Vector3(.028,2.57,.08),Vector3(side*.026,1.47,.239))
		g.cyl("chrome",.021,.021,.85,Vector3(side*.162,.8,.351),8)
		for yy in [.86,1.59]:
			g.box("chrome",Vector3(.042,.044,.124),Vector3(side*.162,yy,.31))
		for yy in [1.18,1.32]:
			g.box("sign_white",Vector3(leaf-.103,.044,.013),Vector3(side*leaf*.5,yy,.26))
			g.box("sign_white",Vector3(surround-leaf-.13,.044,.013),Vector3(side*(surround+leaf+.09)*.5,yy,.233))
		g.box("lamp_glass",Vector3(.106,.72,.073),Vector3(side*(surround+.14),1.99,.158))
		g.box("lamp_glass",Vector3(cw*.33,.018,.1),Vector3(side*cw*.233,base_h-.56,1.81))
	g.box("steel_gray",Vector3(surround*2.+.21,.119,.213),Vector3(0.,2.785,.171))
	g.box("black_iron",Vector3(.31,.075,.11),Vector3(0.,2.788,.321))
	g.pop()
	# 立面招牌
	var sy := sign_y if sign_y > 0.0 else base_h + 0.55
	if sign_t != "":
		var pm: String = str(opt.get("sign_panel_mat", "sign_blue"))
		facade_sign(w, sign_t, sign_face, x1, x2, z1, z2, sy, float(opt.get("sign_gh", 1.15)), pm, Color(0.98, 0.96, 0.92), bool(opt.get("sign_panel", true)))
	# 碰撞与地图
	w._add_box_collider(Vector3(cx, h * 0.5, cz), Vector3(wx, h, wz))
	if name_t != "":
		w._record_building(Rect2(x1, z1, wx, wz), rec_col, name_t, Color(0.30, 0.33, 0.37))


# ============================================================ 沿街商铺

static func shop_row(w: CampusWorld, g: Geo, cx: float, cz: float, length: float, depth: float, h: float, ry: float, titles: Array, body_mat: String = "facade_warm") -> void:
	# 本地 +z 为店面正面；建筑从 z=-depth 延伸到 z=0
	g.push_tr(Vector3(cx, 0.0, cz), ry)
	g.box_b(body_mat, -length * 0.5, length * 0.5, 0.0, h, -depth, 0.0)
	g.box_b("steel_gray", -length * 0.5 - 0.15, length * 0.5 + 0.15, h, h + 0.35, -depth - 0.1, 0.25)
	g.box_b("roof_modern", -length * 0.5, length * 0.5, h, h + 0.10, -depth, 0.0)
	var n := maxi(1, titles.size())
	var seg := length / float(n)
	for i in range(n):
		var sx := -length * 0.5 + (float(i) + 0.5) * seg
		var title:=str(titles[i])
		var palette:=absi(hash(title))
		var aw_mat:String=["sign_red","cream_stone","sign_green","wood_dark","wood_mid","roof_green"][palette%6]
		var sg_mat:String=["sign_red","wood_dark","sign_green","steel_gray","wood_dark","black_iron"][palette%6]
		var trim:="steel_gray" if palette%3 else "wood_mid"
		var light:="glass_soft" if palette%4==0 else "glass_warm"
		var frontage:=seg*.43
		var door:=minf(.98,seg*.13)
		var pane:=(frontage-door)/3.
		g.box_b("main_stone_dark",sx-frontage,sx+frontage,.10,2.89,.01,.12)
		for side in [-1.,1.]:
			for j in 3:
				var px:float=sx+side*(door+(j+.5)*pane)
				g.box(light if j!=2 else "glass_cool",Vector3(pane-.048,1.88,.095),Vector3(px,1.51,.153))
				g.box("glass_cool",Vector3(pane-.048,.31,.081),Vector3(px,2.64,.144))
				g.box(trim,Vector3(.052,2.39,.18),Vector3(px+side*.5*pane,1.61,.212))
				g.box(trim,Vector3(pane,.061,.18),Vector3(px,2.47,.192))
				if j!=2:
					for level in 2:
						var y:=.63+level*.51
						g.box("wood_mid",Vector3(pane,.045,.24),Vector3(px,y,.31))
						for slot in 5:
							var pos:=Vector3(px+(slot-2)*pane*.179,y+.135,.296)
							var thing:String=["cream_stone","gold_soft","sign_red","roof_green","wood_mid"][(slot+i+level+j)%5]
							if (i+j)%2==1:g.box(thing,Vector3(pane*.154,.2+(slot%3)*.047,.155),pos)
							else:
								g.cyl(thing,.066,.079,.205,Vector3(pos.x,y+.026,pos.z),6)
								g.cyl("chrome",.037,.04,.05,Vector3(pos.x,y+.229,pos.z),6)
				elif palette%2==0:
					g.box(sg_mat,Vector3(pane*.77,.88,.034),Vector3(px,1.76,.253))
					for k in 6:
						g.box("pale_stone",Vector3(pane*(.44+.12*(k%2)),.038,.023),Vector3(px,2.06-k*.12,.278))
			g.box("glass_cool",Vector3(door-.043,2.49,.088),Vector3(sx+side*.5*door,1.41,.189))
			g.box(trim,Vector3(.063,2.63,.191),Vector3(sx+side*door,1.45,.205))
			g.box("chrome",Vector3(.014,2.49,.09),Vector3(sx+side*.014,1.41,.224))
			g.box(aw_mat,Vector3(door-.054,.107,.024),Vector3(sx+side*.5*door,1.35,.252))
			g.cyl("chrome",.019,.019,.66,Vector3(sx+side*.141,.89,.321),8)
			for yy in [.94,1.49]:
				g.box("chrome",Vector3(.038,.04,.107),Vector3(sx+side*.141,yy,.29))
			var pillar:float=sx+side*(frontage+.075)
			g.box("light_stone",Vector3(.16,2.8,.31),Vector3(pillar,1.49,.134))
			g.box("lamp_glass",Vector3(.115,.42,.17),Vector3(pillar,2.26,.295))
			for yy in [2.04,2.475]:
				g.box("black_iron",Vector3(.15,.043,.2),Vector3(pillar,yy,.295))
			g.cyl_between("steel_gray",Vector3(pillar,3.62,.09),Vector3(pillar,2.84,1.21),.026,5)
		for side in [-1.,1.]:g.box("light_stone",Vector3(frontage-door,.16,.356),Vector3(sx+side*(frontage+door)*.5,.47,.288))
		g.box_b("black_iron",sx-door,sx+door,.156,.58,.111,.234)
		g.box_b("wood_dark",sx-door,sx+door,.14,.17,.11,.78)
		g.box(aw_mat,Vector3(frontage*2.09,.074,1.41),Vector3(sx,2.972,.718),0.,.189)
		var folds:=maxi(7,int(seg*2.))
		var sw:=frontage*2.09/folds
		for j in folds:
			var px:=sx+(j-(folds-1)*.5)*sw
			var fabric:="cream_stone" if palette%2==1 and j%3==1 else aw_mat
			g.box(fabric,Vector3(sw,.209,.056),Vector3(px,2.737,1.398))
			if fabric!=aw_mat:g.box(fabric,Vector3(sw,.016,1.413),Vector3(px,3.019,.724),0.,.189)
		g.box("lamp_glass",Vector3(seg*.74,.048,.133),Vector3(sx,2.865,.66))
		g.box_b(sg_mat,sx-seg*.464,sx+seg*.464,3.224,4.361,.0,.232)
		for y in [3.26,4.33]:
			g.box("gold_soft",Vector3(.919*seg,.03,.03),Vector3(sx,y,.235))
		var b:=Basis(Vector3.UP,ry)
		var lp:=Vector3(cx,0.,cz)+b*Vector3(sx,3.84,.253)
		w._label(w.props_root,title,lp,minf(.57,seg*.64/title.length()),Color(.99,.98,.93),"sans_bold",ry)
		g.box("paving",Vector3(seg*.954,.145,1.4),Vector3(sx,.074,.7))
		if i%2==1:
			var xx:=sx+frontage-.24
			var pot_pos:=g._cur()*Vector3(xx,.145,1.05)
			w.planting.pot(pot_pos.x,pot_pos.z,pot_pos.y,.96)
		else:
			var xx:=sx+frontage-.55
			g.box("wood_mid",Vector3(.77,1.08,.081),Vector3(xx,.701,1.1),0.,-.23)
			g.box("black_iron",Vector3(.67,.93,.065),Vector3(xx,.72,1.147),0.,-.23)
			g.box("wood_mid",Vector3(.77,1.08,.081),Vector3(xx,.701,.85),0.,.23)
			for j in 6:g.box("cream_stone",Vector3(.32+(j%3)*.062,.023,.014),Vector3(xx,.471+.106*j,1.243-.025*j))
	g.pop()
	w._add_box_collider(Vector3(cx, h * 0.5, cz) + Basis(Vector3.UP, ry) * Vector3(0.0, 0.0, -depth * 0.5), Vector3(length, h, depth), ry)
	# 地图建筑矩形（按 90° 朝向近似）
	var b2 := Basis(Vector3.UP, ry)
	var corners := [Vector3(-length * 0.5, 0, -depth), Vector3(length * 0.5, 0, -depth), Vector3(length * 0.5, 0, 0), Vector3(-length * 0.5, 0, 0)]
	var minx := 1e9
	var maxx := -1e9
	var minz := 1e9
	var maxz := -1e9
	for c in corners:
		var q: Vector3 = Vector3(cx, 0, cz) + b2 * c
		minx = minf(minx, q.x)
		maxx = maxf(maxx, q.x)
		minz = minf(minz, q.z)
		maxz = maxf(maxz, q.z)
	w._record_building(Rect2(minx, minz, maxx - minx, maxz - minz), Color(0.60, 0.50, 0.38), str(titles[0]) + "商铺", Color(0.25, 0.27, 0.30))


# ============================================================ 道路细节

static func crosswalk(w: CampusWorld, g: Geo, cx: float, cz: float, walk_axis: String, road_width: float, band: float = 4.2) -> void:
	# walk_axis="x"：行人沿 x 横穿南北向道路，条纹沿 z 拉长、沿 x 重复
	var sw := 0.46
	var gap := 0.62
	var count := int(road_width / (sw + gap))
	var total := float(count) * (sw + gap) - gap
	var start := -total * 0.5
	if walk_axis == "x":
		for i in range(count):
			var ox := start + float(i) * (sw + gap) + sw * 0.5
			g.box("line_white", Vector3(sw, 0.016, band), Vector3(cx + ox, 0.050, cz))
	else:
		for i in range(count):
			var oz := start + float(i) * (sw + gap) + sw * 0.5
			g.box("line_white", Vector3(band, 0.016, sw), Vector3(cx, 0.050, cz + oz))


static func bus_shelter(w: CampusWorld, x: float, z: float, ry: float, title: String, routes_text: String, route_disp: String = "") -> void:
	# 本地 +z 为面向道路一侧；候车亭在 z 负侧，站牌在 z 正侧
	var g := Geo.new(w.mats.d)
	g.push_tr(Vector3(x, 0.0, z), ry)
	# 顶棚与立柱
	for sx: float in [-3.3, 3.3]:
		g.cyl("metal_lamp", 0.075, 0.085, 2.85, Vector3(sx, 0.0, -0.85), 10)
		g.cyl("metal_lamp", 0.075, 0.085, 2.85, Vector3(sx, 0.0, 0.85), 10)
	g.box("metal_lamp", Vector3(7.2, 0.12, 2.5), Vector3(0.0, 2.92, 0.0))
	g.box("glass_cool", Vector3(6.7, 0.06, 2.15), Vector3(0.0, 2.84, 0.0))
	g.box("steel_blue", Vector3(7.25, 0.14, 0.12), Vector3(0.0, 2.86, 1.2))
	# 背板广告位
	g.box("glass_cool", Vector3(6.4, 1.95, 0.07), Vector3(0.0, 1.55, -0.95))
	g.box("metal_lamp", Vector3(6.5, 0.10, 0.10), Vector3(0.0, 2.56, -0.95))
	g.box("metal_lamp", Vector3(6.5, 0.10, 0.10), Vector3(0.0, 0.52, -0.95))
	g.box("sign_red", Vector3(2.0, 1.4, 0.10), Vector3(0.0, 1.55, -0.88))
	# 长凳
	g.box("metal_lamp", Vector3(4.6, 0.08, 0.46), Vector3(0.0, 0.48, -0.55))
	g.box("metal_lamp", Vector3(4.6, 0.08, 0.06), Vector3(0.0, 0.92, -0.78))
	for sx2: float in [-2.1, 0.0, 2.1]:
		g.box("metal_lamp", Vector3(0.08, 0.46, 0.42), Vector3(sx2, 0.24, -0.55))
		g.box("metal_lamp", Vector3(0.06, 0.48, 0.06), Vector3(sx2, 0.72, -0.78))
	# 站牌
	g.cyl("metal_lamp", 0.06, 0.07, 3.5, Vector3(4.4, 0.0, 1.15), 10)
	g.box("sign_blue", Vector3(0.95, 0.95, 0.08), Vector3(4.4, 3.1, 1.15))
	g.box("sign_blue" if route_disp == "" else "sign_green", Vector3(0.78, 1.6, 0.08), Vector3(4.4, 1.7, 1.15))
	g.box("sign_white", Vector3(0.66, 1.42, 0.03), Vector3(4.4, 1.7, 1.205))
	g.pop()
	g.commit(w.props_root, "BusShelter", true)
	var b := Basis(Vector3.UP, ry)
	var c := Vector3(x, 0.0, z)
	w._add_plaque(w.props_root, "公交站", c + b * Vector3(4.4, 3.10, 1.20), 0.68, 0.68, "sign_blue", Color(0.96, 0.96, 0.92), 0.38, ry)
	var lb := w._label(w.props_root, routes_text, c + b * Vector3(4.4, 1.72, 1.23), 0.145, Color(0.10, 0.16, 0.30), "sans_medium", ry)
	lb.width = 640.0
	w._label(w.props_root, title, c + b * Vector3(0.0, 2.55, 1.25), 0.30, Color(0.96, 0.96, 0.92), "sans_bold", ry, 4, Color(0.02, 0.03, 0.05, 0.7))
	w._add_box_collider(c + b * Vector3(0.0, 1.3, -0.9), Vector3(6.4, 2.6, 0.24), ry)


static func bike_row(w: CampusWorld, g: Geo, x: float, z: float, ry: float, count: int, spacing: float = 0.72) -> void:
	# 共享单车停放带：本地 x 方向排开
	var b := Basis(Vector3.UP, ry)
	for i in range(count):
		var lp := Vector3(x, 0.0, z) + b * Vector3((float(i) - float(count - 1) * 0.5) * spacing, 0.0, 0.0)
		var mat := "bike_yellow" if i % 3 != 0 else "bike_blue"
		Arch.bicycle(g, lp.x, lp.z, ry + PI * 0.5 + PI, mat)


static var planters:Array[Vector4] = []

static func _box_planter(g: Geo, x: float, z: float, sx: float = 1.7, sz: float = 1.7) -> void:
	var hx := sx * 0.5
	var hz := sz * 0.5
	g.box_b("main_stone_dark", x - hx, x + hx, 0., .46, z - hz, z + hz)
	g.box_b("curb", x - hx-.022, x + hx+.022, .45, .505, z - hz-.022, z + hz+.022)
	g.box_b("street_soil", x - hx+.103, x + hx-.103, .49, .512, z - hz+.103, z + hz-.103)
	planters.append(Vector4(x,z,hx,hz))

static func finish_planters(w:CampusWorld)->void:
	for p in planters:
		var n := ceili(p.z*p.w*17.)
		for i in n:
			var angle := 2.39996*i+p.x
			var distance := sqrt(float(i)/n)
			var pos := Vector3(p.x+sin(angle)*distance*(p.z-.19),.51,p.y+cos(angle)*distance*(p.w-.19))
			w.planting.place(2 if i%3==0 else i%2,pos,.7+.14*cos(i*3.7),angle,1.15)
	planters.clear()


static func manhole(g: Geo, x: float, z: float) -> void:
	g.push_tr(Vector3(x,0.,z),fmod(z,PI))
	g.cyl("grate_iron",.392,.4,.046,Vector3(0,.03,0),32)
	g.cyl("black_iron",.355,.362,.01,Vector3(0,.07,0),32)
	g.cyl("grate_iron",.334,.339,.01,Vector3(0,.074,0),32)
	for radius in [.118,.181,.263,.311]:
		g.torus("grate_iron",radius,.008,Vector3(0,.084,0),Basis.IDENTITY,32,5)
	for i in 24:
		g.push_tr(Vector3.ZERO,TAU*i/24.)
		g.box("grate_iron",Vector3(.012,.012,.133),Vector3(0,.088,.245))
		if i%12==0: g.box("tire",Vector3(.066,.012,.021),Vector3(0,.085,.149))
		g.pop()
	g.pop()


static func hydrant(g: Geo, x: float, z: float) -> void:
	g.cyl("sign_red", 0.11, 0.13, 0.62, Vector3(x, 0.0, z), 10)
	g.sphere("sign_red", 0.12, Vector3(x, 0.66, z), 1.0, 10, 5)
	g.cyl("sign_red", 0.055, 0.055, 0.42, Vector3(x, 0.42, z), 8, 0.0, 0.0, PI * 0.5)
	g.cyl("gold_soft", 0.14, 0.14, 0.05, Vector3(x, 0.62, z), 10)


static func ellipse_wall_gap(w: CampusWorld, center: Vector2, radii: Vector2, segs: int, gaps: Array) -> void:
	# 沿椭圆岸线布置碰撞墙；gaps 为若干 [参数角中心, 半宽]（弧度）
	var pts: Array = []
	for i in range(segs):
		var a := float(i) / float(segs) * TAU
		pts.append([a, center + Vector2(cos(a) * radii.x, sin(a) * radii.y)])
	for i in range(segs):
		var a0: float = pts[i][0]
		var a1: float = pts[(i + 1) % segs][0]
		if a1 < a0:
			a1 += TAU
		var am := (a0 + a1) * 0.5
		var skip := false
		for gp in gaps:
			var gc: float = gp[0]
			var gh: float = gp[1]
			var d := absf(angle_difference(am, gc))
			if d < gh:
				skip = true
				break
		if skip:
			continue
		var p0: Vector2 = pts[i][1]
		var p1: Vector2 = pts[(i + 1) % segs][1]
		var d2 := p1 - p0
		var length := d2.length()
		if length < 0.01:
			continue
		var ry := atan2(d2.x, d2.y)
		var mid := (p0 + p1) * 0.5
		w._add_box_collider(Vector3(mid.x, 1.5, mid.y), Vector3(0.5, 3.0, length + 0.35), ry)
