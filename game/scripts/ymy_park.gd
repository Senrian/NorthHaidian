class_name YmyPark
extends RefCounted
## 圆明园景区：东门、方河·线法山、大水法·远瀛观·观水法、海晏堂与十二生肖兽首、
## 方外观、养雀笼、黄花阵、谐奇趣、含经堂遗址、狮子林、福海·蓬岛瑶台。

const X1 := -570.0
const X2 := -224.0
const Z1 := -258.0
const Z2 := 222.0
const GATE_Z := -30.0

static var rng := RandomNumberGenerator.new()

# ============================================================ entry

static func build(w: CampusWorld) -> void:
	rng.seed = 20261220
	if not w.map_data.has("zones"):
		w.map_data["zones"] = []
	w.map_data["zones"].append({"rect": Rect2(X1, Z1, X2 - X1, Z2 - Z1), "color": Color(0.135, 0.205, 0.130)})
	_build_paths(w)
	_build_east_gate(w)
	_build_fanghe_xianfashan(w)
	_build_dashuifa(w)
	_build_haiyantang(w)
	_build_fangwaiguan(w)
	_build_yangquelong(w)
	_build_huanghuazhen(w)
	_build_xieqiqu(w)
	_build_hanjingtang(w)
	_build_shizilin(w)
	_build_fuhai(w)
	_build_furniture(w)


# ============================================================ 园路

static func _build_paths(w: CampusWorld) -> void:
	# 东门入口广场
	w._add_path(-226.0, -214.0, -42.0, -18.0, "plaza")
	# 西洋楼东西主轴（6 m 宽石板路）
	w._add_path(-516.0, -226.0, -33.0, -27.0, "path_light")
	# 各景点支路
	w._add_path(-310.0, -282.0, -38.0, -27.0, "plaza_light")
	w._add_path(-344.0, -332.0, -42.0, -27.0, "plaza_light")
	w._add_path(-379.0, -373.0, -58.0, -27.0, "path_light")
	w._add_path(-430.0, -422.0, -44.0, -27.0, "plaza")
	w._add_path(-497.0, -487.0, -44.0, -27.0, "path_light")
	# 含经堂
	w._add_path(-494.0, -430.0, -164.0, -122.0, "plaza")
	w._add_path(-490.0, -434.0, -122.0, -116.0, "plaza")
	w._add_path(-464.0, -460.0, -118.0, -27.0, "path_light")
	# 狮子林
	w._add_path(-518.0, -512.0, -27.0, -2.0, "path_light")
	w._add_path(-512.0, -500.0, -4.0, 10.0, "plaza")
	w._add_path(-516.0, -510.0, 10.0, 34.0, "path_light")
	# 南园路
	w._add_path(-471.0, -222.0, 2.0, 8.0, "path_light")
	w._add_path(-303.0, -297.0, -27.0, 2.0, "path_light")
	w._add_path(-228.0, -222.0, -18.0, 2.0, "path_light")
	# 福海北岸连接与环湖路
	w._add_path(-471.0, -465.0, 8.0, 34.0, "path_light")
	w._add_ellipse_path(Vector2(-468.0, 92.0), Vector2(90.5, 64.5), Vector2(85.0, 59.0), "path_light", 0.056)


# ============================================================ 通用小件

static func _pool(w: CampusWorld, g: Geo, center: Vector2, radii: Vector2, rim_h: float, rim_t: float, water_y: float, segs: int = 44, rim_mat: String = "pale_stone") -> void:
	# 水面（放在 flat_geo）
	w.flat_geo.disc("water", center, radii - Vector2(0.1, 0.1), water_y, 0.12, 64)
	# 池沿：沿椭圆排列的石块 + 压顶
	for i in range(segs):
		var a0 := float(i) / float(segs) * TAU
		var a1 := float(i + 1) / float(segs) * TAU
		var am := (a0 + a1) * 0.5
		var p0 := center + Vector2(cos(a0) * radii.x, sin(a0) * radii.y)
		var p1 := center + Vector2(cos(a1) * radii.x, sin(a1) * radii.y)
		var d := p1 - p0
		var length := d.length()
		var ry := atan2(d.x, d.y)
		var out := Vector2(cos(am), sin(am))
		var mid := (p0 + p1) * 0.5 + out * rim_t * 0.32
		g.box(rim_mat, Vector3(rim_t, rim_h, length + 0.16), Vector3(mid.x, rim_h * 0.5, mid.y), ry)
		g.box("marble_white", Vector3(rim_t + 0.14, 0.10, length + 0.18), Vector3(mid.x, rim_h + 0.05, mid.y), ry)
	# 池内壁水面到压顶之间补一圈（防止看穿）
	w.map_data["waters"].append({"c": center, "r": radii, "island": Vector2.ZERO, "name": "pool"})
	var rx := radii.x + rim_t + 0.15
	var rz := radii.y + rim_t + 0.15
	w._add_box_collider(Vector3(center.x, 0.8, center.y), Vector3(rx * 2.0, 1.6, rz * 2.0))


static func _rock(w: CampusWorld, x: float, z: float, size: float, _mat: String = "rock") -> void:
	w.planting.place(6,Vector3(x,-.15*size,z),size*2.68,x*1.33+z*.36,size*1.86)


static func _info_board(w: CampusWorld, g: Geo, x: float, z: float, ry: float, title: String, body: String) -> void:
	# 木质导览解说牌：两柱 + 斜顶木牌 + 标题与说明文字（朝本地 +z）
	g.push_tr(Vector3(x, 0.0, z), ry)
	g.box("wood_dark", Vector3(0.14, 2.35, 0.14), Vector3(-1.15, 1.17, 0.0))
	g.box("wood_dark", Vector3(0.14, 2.35, 0.14), Vector3(1.15, 1.17, 0.0))
	g.box("wood_dark", Vector3(2.55, 1.28, 0.12), Vector3(0.0, 1.86, 0.08))
	g.box("wood_mid", Vector3(2.42, 1.14, 0.04), Vector3(0.0, 1.86, 0.15))
	# 小披檐
	g.box("roof_slate", Vector3(2.84, 0.08, 0.56), Vector3(0.0, 2.60, 0.02), 0.0, 0.20, 0.0)
	g.box("wood_dark", Vector3(2.60, 0.10, 0.16), Vector3(0.0, 2.52, 0.0))
	g.pop()
	w._label(w.props_root, title, Vector3(x + sin(ry) * 0.17, 2.28, z + cos(ry) * 0.17), 0.27, Color(0.96, 0.91, 0.78), "serif_bold", ry)
	var lb := w._label(w.props_root, body, Vector3(x + sin(ry) * 0.18, 1.72, z + cos(ry) * 0.18), 0.104, Color(0.94, 0.89, 0.78), "sans_medium", ry)
	lb.width = 1560.0
	lb.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	w._add_box_collider(Vector3(x, 1.2, z), Vector3(2.5, 2.4, 0.5), ry)


static func _signpost(w: CampusWorld, g: Geo, x: float, z: float, ry: float, items: Array) -> void:
	# 景区指路牌：深色木柱 + 3 块箭头木牌（items: [[文字, 角度偏移(相对本地), 箭头], ...]）
	g.push_tr(Vector3(x, 0.0, z), ry)
	g.cyl("wood_dark", 0.10, 0.13, 2.9, Vector3.ZERO, 10)
	g.sphere("wood_dark", 0.14, Vector3(0.0, 2.92, 0.0), 1.0, 8, 4)
	g.pop()
	var idx := 0
	for it in items:
		var txt: String = it[0]
		var off: float = it[1]
		var yy: float = 2.42 - float(idx) * 0.34
		var r2: float = ry + off
		var dx := sin(r2)
		var dz := cos(r2)
		var len := 1.35
		g.push_tr(Vector3(x + dx * len * 0.42, 0.0, z + dz * len * 0.42), r2)
		g.box("sign_brown", Vector3(1.55, 0.28, 0.07), Vector3(0.0, yy, 0.0))
		# 箭头尖
		g.box("sign_brown", Vector3(0.22, 0.28, 0.07), Vector3(0.88, yy, 0.0), 0.0, 0.0, -PI * 0.25)
		g.pop()
		var lpos := Vector3(x + dx * len * 0.45 + sin(r2) * 0.06, yy, z + dz * len * 0.45 + cos(r2) * 0.06)
		w._label(w.props_root, txt, lpos, 0.155, Color(0.95, 0.88, 0.70), "sans_bold", r2)
		idx += 1


static func _wood_sign(w: CampusWorld, g: Geo, x: float, z: float, ry: float, title: String, sub: String = "") -> void:
	# 横匾式木牌（景点名牌）
	g.push_tr(Vector3(x, 0.0, z), ry)
	g.box("wood_dark", Vector3(0.15, 2.75, 0.15), Vector3(-1.35, 1.37, 0.0))
	g.box("wood_dark", Vector3(0.15, 2.75, 0.15), Vector3(1.35, 1.37, 0.0))
	g.box("wood_dark", Vector3(3.25, 0.86, 0.12), Vector3(0.0, 2.48, 0.05))
	g.box("sign_brown", Vector3(3.08, 0.70, 0.05), Vector3(0.0, 2.48, 0.12))
	g.box("roof_slate", Vector3(3.55, 0.09, 0.62), Vector3(0.0, 2.98, 0.02), 0.0, 0.18, 0.0)
	g.pop()
	w._label(w.props_root, title, Vector3(x + sin(ry) * 0.16, 2.48, z + cos(ry) * 0.16), 0.42, Color(0.97, 0.86, 0.58), "serif_bold", ry, 10, Color(0.10, 0.07, 0.04))
	if sub != "":
		w._label(w.props_root, sub, Vector3(x + sin(ry) * 0.15, 1.62, z + cos(ry) * 0.15), 0.16, Color(0.86, 0.80, 0.66), "sans", ry)
	w._add_box_collider(Vector3(x, 1.2, z), Vector3(2.9, 2.4, 0.4), ry)


# ============================================================ 圆明园东门

static func _build_east_gate(w: CampusWorld) -> void:
	var root := w._new_root("YmyEastGate", Vector3(X2, 0.0, GATE_Z))
	root.rotation.y = PI * 0.5
	var g := Geo.new(w.mats.d)
	var depth := 2.5
	var top_y := 6.6
	# 实墙段（本地 x）
	var solid: Array = [[-10.2, -7.6], [-5.2, -2.6], [2.6, 5.2], [7.6, 10.2]]
	for seg in solid:
		var a: float = seg[0]
		var b: float = seg[1]
		g.box_b("wall_red", a, b, 0.0, top_y, -depth, depth)
		g.box_b("pale_stone", a - 0.06, b + 0.06, 0.0, 0.92, -depth - 0.14, depth + 0.14)
		g.box_b("pale_stone", a - 0.12, b + 0.12, 0.86, 1.0, -depth - 0.18, depth + 0.18)
		# 前后朱红立柱 + 石柱础
		for sz: float in [-1.0, 1.0]:
			var cx := (a + b) * 0.5
			g.cyl("light_stone", 0.44, 0.50, 0.42, Vector3(cx, 0.0, sz * (depth + 0.32)), 14)
			g.cyl("cinnabar", 0.27, 0.31, 5.55, Vector3(cx, 0.42, sz * (depth + 0.32)), 14)
			g.cyl("gold_soft", 0.32, 0.32, 0.10, Vector3(cx, 0.98, sz * (depth + 0.32)), 14)
			g.box("gold_soft", Vector3(0.72, 0.22, 0.72), Vector3(cx, 5.93, sz * (depth + 0.32)))
	# 门洞上方过梁墙
	g.box_b("wall_red", -2.6, 2.6, 4.9, top_y, -depth, depth)
	g.box_b("wall_red", -7.6, -5.2, 3.5, top_y, -depth, depth)
	g.box_b("wall_red", 5.2, 7.6, 3.5, top_y, -depth, depth)
	# 白石券脸（中央大拱、两侧小拱，前后两面）
	for sz: float in [-1.0, 1.0]:
		_arch_ring(g, 0.0, 4.9, 2.6, 0.20, sz * (depth + 0.02), 15, "pale_stone")
		_arch_ring(g, -6.4, 3.5, 1.2, 0.16, sz * (depth + 0.02), 11, "pale_stone")
		_arch_ring(g, 6.4, 3.5, 1.2, 0.16, sz * (depth + 0.02), 11, "pale_stone")
		for jx: float in [-2.6, 2.6, -7.6, -5.2, 5.2, 7.6]:
			g.box_b("pale_stone", jx - 0.14, jx + 0.14, 0.92, 5.0 if absf(jx) < 3.0 else 3.5, sz * (depth + 0.02), sz * (depth + 0.16))
	# 额枋彩画与斗栱
	g.box_b("beam_painted", -10.6, 10.6, top_y, top_y + 0.42, -depth - 0.22, depth + 0.22)
	g.box_b("cinnabar_dark", -10.75, 10.75, top_y + 0.42, top_y + 0.62, -depth - 0.30, depth + 0.30)
	var bx := -10.2
	while bx <= 10.21:
		for sz: float in [-1.0, 1.0]:
			g.box("gold_soft", Vector3(0.36, 0.20, 0.34), Vector3(bx, top_y + 0.54, sz * (depth + 0.30)))
			g.box("gold_soft", Vector3(0.22, 0.18, 0.50), Vector3(bx, top_y + 0.68, sz * (depth + 0.36)))
		bx += 0.85
	# 绿琉璃歇山顶
	Arch.roof(g, 22.8, 7.4, top_y + 0.86, top_y + 2.95, "roof_green_glaze", "wall_red", 1.15, 0.26, true)
	# 正脊吻兽与宝瓶
	g.cyl("gold", 0.24, 0.32, 0.95, Vector3(-11.5, top_y + 2.95, 0.0), 10, 0.0, 0.0, 0.40)
	g.cyl("gold", 0.24, 0.32, 0.95, Vector3(11.5, top_y + 2.95, 0.0), 10, 0.0, 0.0, -0.40)
	g.sphere("gold", 0.34, Vector3(0.0, top_y + 3.25, 0.0), 1.15, 12, 6)
	# 檐下大红灯笼
	for lx: float in [-4.0, 4.0]:
		for sz: float in [1.0]:
			var lp := Vector3(lx, 5.45, sz * (depth + 0.95))
			g.cyl("gold_soft", 0.03, 0.03, 0.46, Vector3(lp.x, lp.y + 0.55, lp.z), 6)
			g.sphere("lantern_red", 0.44, lp, 1.18, 16, 8)
			g.cyl("gold_soft", 0.19, 0.19, 0.08, Vector3(lp.x, lp.y + 0.44, lp.z), 10)
			g.cyl("gold_soft", 0.19, 0.19, 0.08, Vector3(lp.x, lp.y - 0.52, lp.z), 10)
			g.cyl("lantern_red", 0.03, 0.07, 0.55, Vector3(lp.x, lp.y - 1.06, lp.z), 6)
	g.commit(root, "YmyEastGateMesh", true)
	# 匾额
	w._add_plaque(root, "圆明园", Vector3(0.0, 5.72, depth + 0.52), 4.6, 1.06, "plaque_blue", Color(0.96, 0.82, 0.44), 0.70, 0.0)
	w._add_plaque(root, "圆明园", Vector3(0.0, 5.72, -depth - 0.52), 4.6, 1.06, "plaque_blue", Color(0.96, 0.82, 0.44), 0.70, PI)
	# 碰撞体：实墙段
	for seg in solid:
		var a: float = seg[0]
		var b: float = seg[1]
		w._add_box_collider(Vector3(X2, top_y * 0.5, GATE_Z - (a + b) * 0.5), Vector3(depth * 2.0 + 0.6, top_y, b - a + 0.3))
	w._record_building(Rect2(X2 - 3.0, GATE_Z - 10.5, 6.0, 21.0), Color(0.72, 0.30, 0.24), "圆明园东门", Color(0.24, 0.42, 0.36))
	YmyDistrict.no_tree.append(Rect2(-230.0, -52.0, 18.0, 44.0))

	# 售票处 / 游客中心（两座小亭）
	var pg := Geo.new(w.mats.d)
	_kiosk(w, pg, Vector3(-219.2, 0.0, -45.6), PI, "售票处", "售 票 · 检 票")
	_kiosk(w, pg, Vector3(-219.2, 0.0, -14.4), 0.0, "游客中心", "咨询 · 讲解 · 寄存")
	# 入口石狮
	YmyDistrict._lion(pg, -217.0, GATE_Z - 5.4, PI * 0.5, 0.92)
	YmyDistrict._lion(pg, -217.0, GATE_Z + 5.4, PI * 0.5, 0.92)
	w._add_box_collider(Vector3(-217.0, 1.1, GATE_Z - 5.4), Vector3(1.4, 2.2, 1.9))
	w._add_box_collider(Vector3(-217.0, 1.1, GATE_Z + 5.4), Vector3(1.4, 2.2, 1.9))
	# 世界遗产石碑（景石 + 红字）
	pg.blob("rock", Vector3(-215.0, 0.85, -46.8), Vector3(1.25, 1.25, 0.75), 12, 6)
	pg.blob("rock", Vector3(-214.6, 0.45, -45.7), Vector3(0.8, 0.62, 0.6), 10, 5)
	pg.box_b("pale_stone", -216.5, -213.5, 0.0, 0.18, -48.0, -45.4)
	pg.commit(w.props_root, "YmyGateProps", true)
	w._add_box_collider(Vector3(-215.0, 1.0, -46.6), Vector3(2.6, 2.0, 1.6))
	w._label(w.props_root, "圆明园遗址公园", Vector3(-214.30, 1.02, -46.55), 0.30, Color(0.66, 0.12, 0.10), "serif_bold", PI * 0.5, 8, Color(0.95, 0.9, 0.8))
	w._label(w.props_root, "全国重点文物保护单位", Vector3(-214.28, 0.55, -46.55), 0.13, Color(0.66, 0.12, 0.10), "sans_bold", PI * 0.5)
	# 导览牌与指路牌
	var fg := Geo.new(w.mats.d)
	_info_board(w, fg, -220.8, -34.2, PI * 0.5, "圆明园 · 长春园", "长春园始建于乾隆十年（1745），为圆明园三园之一。\n北部的西洋楼景区由郎世宁、蒋友仁等设计，融汇中西。\n1860 年遭英法联军焚毁，今存石构遗址。")
	_signpost(w, fg, -213.0, -36.6, PI * 0.5, [["大水法  170m", 0.0], ["黄花阵  270m", -0.35], ["福海  260m", 0.4]])
	fg.commit(w.props_root, "YmyGateSigns", true)


static func _arch_ring(g: Geo, cx: float, spring_y: float, r: float, thick: float, z: float, n: int, mat: String) -> void:
	# 拱券脸：半圆排列的楔形石块（朝向 +z 的立面）
	var seg_len := r * PI / float(n) + 0.06
	for k in range(n):
		var a := float(k) * PI / float(n) + PI / float(2.0 * float(n))
		g.box(mat, Vector3(seg_len, thick, 0.18), Vector3(cx + cos(a) * (r + thick * 0.35), spring_y + sin(a) * (r + thick * 0.35), z), 0.0, 0.0, a + PI * 0.5)
	g.box(mat, Vector3(0.44, thick + 0.16, 0.22), Vector3(cx, spring_y + r + thick * 0.42, z))


static func _kiosk(w: CampusWorld, g: Geo, pos: Vector3, ry: float, title: String, sub: String) -> void:
	g.push_tr(pos, ry)
	g.box_b("cream_stone", -2.7, 2.7, 0.0, 3.0, -1.65, 1.65)
	g.box_b("red_brick_dark", -2.78, 2.78, 0.0, 0.62, -1.73, 1.73)
	# 窗与营业台（本地 +z 为正面）
	g.box_b("wood_dark", -2.05, 2.05, 1.05, 2.55, 1.66, 1.76)
	g.box_b("glass_warm", -1.92, 1.92, 1.15, 2.45, 1.68, 1.78)
	g.box_b("wood_dark", -1.92, 1.92, 1.74, 1.82, 1.66, 1.84)
	g.box_b("wood_dark", -0.06, 0.06, 1.15, 2.45, 1.68, 1.80)
	g.box_b("pale_stone", -2.2, 2.2, 0.92, 1.06, 1.64, 2.05)
	# 檐下牌匾
	g.box_b("sign_red", -2.25, 2.25, 2.62, 3.16, 1.68, 1.80)
	g.push_tr(Vector3.ZERO, 0.0)
	Arch.roof(g, 6.2, 4.3, 3.05, 4.05, "roof_tile_gray", "wall_red", 0.65, 0.2, true)
	g.pop()
	g.pop()
	w._add_plaque(w.props_root, title, pos + Basis(Vector3.UP, ry) * Vector3(0.0, 2.89, 1.86), 2.4, 0.5, "sign_red", Color(0.97, 0.90, 0.68), 0.30, ry)
	w._label(w.props_root, sub, pos + Basis(Vector3.UP, ry) * Vector3(0.0, 1.48, 1.80), 0.14, Color(0.95, 0.92, 0.82), "sans_medium", ry)
	w._add_box_collider(pos + Vector3(0.0, 1.6, 0.0), Vector3(5.6, 3.2, 3.6), ry)
	YmyDistrict.no_tree.append(Rect2(pos.x - 4.5, pos.z - 3.5, 9.0, 7.0))


# ============================================================ 方河 · 线法山

static func _build_fanghe_xianfashan(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	# — 方河：26 m 见方的方池 —
	var fx1 := -260.0
	var fx2 := -234.0
	var fz1 := -69.0
	var fz2 := -43.0
	var cx := (fx1 + fx2) * 0.5
	var cz := (fz1 + fz2) * 0.5
	# 池底石砌、水面
	w.flat_geo.box_b("roof_slate", fx1, fx2, 0.03, 0.06, fz1, fz2)
	w.flat_geo.box_b("water", fx1 + 0.4, fx2 - 0.4, 0.06, 0.40, fz1 + 0.4, fz2 - 0.4)
	# 石岸：四边矮墙 + 压顶
	for side in 4:
		var ys := 0.55
		if side == 0:
			g.box_b("pale_stone", fx1 - 0.45, fx2 + 0.45, 0.0, ys, fz1 - 0.45, fz1 + 0.05)
			g.box_b("marble_white", fx1 - 0.55, fx2 + 0.55, ys, ys + 0.10, fz1 - 0.55, fz1 + 0.12)
		elif side == 1:
			g.box_b("pale_stone", fx1 - 0.45, fx2 + 0.45, 0.0, ys, fz2 - 0.05, fz2 + 0.45)
			g.box_b("marble_white", fx1 - 0.55, fx2 + 0.55, ys, ys + 0.10, fz2 - 0.12, fz2 + 0.55)
		elif side == 2:
			g.box_b("pale_stone", fx1 - 0.45, fx1 + 0.05, 0.0, ys, fz1 - 0.45, fz2 + 0.45)
			g.box_b("marble_white", fx1 - 0.55, fx1 + 0.12, ys, ys + 0.10, fz1 - 0.55, fz2 + 0.55)
		else:
			g.box_b("pale_stone", fx2 - 0.05, fx2 + 0.45, 0.0, ys, fz1 - 0.45, fz2 + 0.45)
			g.box_b("marble_white", fx2 - 0.12, fx2 + 0.55, ys, ys + 0.10, fz1 - 0.55, fz2 + 0.55)
	# 四角望柱
	for px: float in [fx1 - 0.3, fx2 + 0.3]:
		for pz: float in [fz1 - 0.3, fz2 + 0.3]:
			g.box("marble_white", Vector3(0.62, 1.15, 0.62), Vector3(px, 0.575, pz))
			g.sphere("marble_white", 0.26, Vector3(px, 1.30, pz), 1.0, 12, 6)
	# 西岸残存的汉白玉栏杆（断续）
	Arch.balustrade(g, Vector3(fx1 - 0.25, 0.6, fz1 + 1.5), Vector3(fx1 - 0.25, 0.6, fz1 + 9.0), "marble_white", 0.85, 2.0)
	Arch.balustrade(g, Vector3(fx2 + 0.25, 0.6, fz2 - 8.5), Vector3(fx2 + 0.25, 0.6, fz2 - 1.5), "marble_white", 0.85, 2.0)
	# 水中的残荷与喷泉遗迹
	for i in range(14):
		var lx := rng.randf_range(fx1 + 2.0, fx2 - 2.0)
		var lz := rng.randf_range(fz1 + 2.0, fz2 - 2.0)
		var rr := rng.randf_range(0.30, 0.55)
		g.cyl("lotus_leaf", rr, rr, 0.025, Vector3(lx, 0.405, lz), 9)
		if i % 4 == 0:
			g.sphere("lotus_flower", 0.13, Vector3(lx + 0.1, 0.52, lz), 0.9, 10, 5)
			g.sphere("lotus_center", 0.05, Vector3(lx + 0.1, 0.60, lz), 1.0, 8, 4)
	g.commit(w.props_root, "Fanghe", true)
	# 碰撞：方河四周
	var hh := 1.2
	w._add_box_collider(Vector3(cx, 1.0, fz1 - 0.15), Vector3(27.2, 2.0, 0.9))
	w._add_box_collider(Vector3(cx, 1.0, fz2 + 0.15), Vector3(27.2, 2.0, 0.9))
	w._add_box_collider(Vector3(fx1 - 0.15, 1.0, cz), Vector3(0.9, 2.0, 27.2))
	w._add_box_collider(Vector3(fx2 + 0.15, 1.0, cz), Vector3(0.9, 2.0, 27.2))
	w.map_data["waters"].append({"c": Vector2(cx, cz), "r": Vector2(13.2, 13.2), "island": Vector2.ZERO, "name": "fanghe"})
	if not w.map_data.has("zones"):
		w.map_data["zones"] = []
	w.map_data["zones"].append({"rect": Rect2(fx1, fz1, 26.0, 26.0), "color": Color(0.20, 0.36, 0.44)})
	YmyDistrict.no_tree.append(Rect2(fx1 - 2.0, fz1 - 2.0, 30.0, 30.0))

	# — 线法山：圆形土山，环山蹬道，山顶石亭遗迹 —
	var hx := -272.0
	var hz := -58.0
	var layers := 6
	for i in range(layers):
		var f := float(i) / float(layers)
		var rr := 11.6 * (1.0 - f * 0.72)
		var yy := float(i) * 1.18
		g.cyl("grass" if i < 4 else "rock", rr * 0.90, rr, 1.22, Vector3(hx, yy, hz), 26)
	# 山顶残柱与小亭基址
	g.cyl("pale_stone", 2.4, 2.7, 0.3, Vector3(hx, 7.08, hz), 8)
	for k in range(4):
		var a := float(k) * PI * 0.5 + PI * 0.25
		Arch.column(g, hx + cos(a) * 1.7, 7.38, hz + sin(a) * 1.7, 2.1 + (0.7 if k % 2 == 0 else 0.0), 0.16, "ruin_stone", 10, "ruin_stone_dark")
	_rock(w, hx + 0.9, hz - 0.4, 0.55, "rock")
	_rock(w, hx - 0.8, hz + 0.6, 0.44, "ruin_moss")
	g.commit(w.props_root, "Xianfashan", true)
	w._add_cyl_collider(Vector3(hx, 3.5, hz), 11.4, 7.0)
	YmyDistrict.no_tree.append(Rect2(hx - 13.0, hz - 13.0, 26.0, 26.0))


# ============================================================ 大水法 · 远瀛观 · 观水法

static func _build_dashuifa(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	# —— 远瀛观高台 ——
	var tx1 := -311.0
	var tx2 := -281.0
	var tz1 := -90.0
	var tz2 := -70.0
	var th := 3.4
	g.box_b("ruin_stone_dark", tx1, tx2, 0.0, th, tz1, tz2)
	g.box_b("ruin_stone", tx1 - 0.35, tx2 + 0.35, th - 0.38, th, tz1 - 0.35, tz2 + 0.35)
	g.box_b("ruin_stone", tx1 - 0.22, tx2 + 0.22, 0.0, 0.9, tz1 - 0.22, tz2 + 0.22)
	g.box_b("plaza", tx1 + 0.3, tx2 - 0.3, th, th + 0.04, tz1 + 0.3, tz2 - 0.3)
	# 台基壁柱与浮雕板
	for px: float in [-309.0, -304.0, -299.8, -292.2, -288.0, -283.0]:
		g.box_b("ruin_stone", px - 0.35, px + 0.35, 0.0, th - 0.3, tz2 - 0.05, tz2 + 0.16)
	# 正面大台阶（宽 6 m）
	var run := Arch.steps(g, -296.0, tz2, 6.0, th, 0.34, 0.5, "ruin_stone")
	w._add_ramp(Vector3.ZERO, -296.0, 6.0, tz2, th, tz2 + run, 0.0)
	# 台上栏杆（局部残缺）
	Arch.balustrade(g, Vector3(tx1 + 0.35, th + 0.04, tz2 - 0.3), Vector3(-299.4, th + 0.04, tz2 - 0.3), "marble_white", 0.92, 2.15)
	Arch.balustrade(g, Vector3(-292.6, th + 0.04, tz2 - 0.3), Vector3(tx2 - 0.35, th + 0.04, tz2 - 0.3), "marble_white", 0.92, 2.15)
	Arch.balustrade(g, Vector3(tx1 + 0.35, th + 0.04, tz2 - 0.5), Vector3(tx1 + 0.35, th + 0.04, tz1 + 0.8), "marble_white", 0.92, 2.4)
	Arch.balustrade(g, Vector3(tx2 - 0.35, th + 0.04, tz1 + 0.8), Vector3(tx2 - 0.35, th + 0.04, tz2 - 8.6), "marble_white", 0.92, 2.4)

	# —— 远瀛观主楼遗址（台上） ——
	var by := th + 0.04
	var bx1 := -308.0
	var bx2 := -284.0
	var bz1 := -89.0
	var bz2 := -79.0
	var bh := 9.0
	g.box_b("ruin_stone", bx1, bx2, by, by + bh, bz1, bz2)
	g.box_b("ruin_stone_dark", bx1 - 0.2, bx2 + 0.2, by + bh - 0.35, by + bh, bz1 - 0.2, bz2 + 0.2)
	# 正面门窗（内凹深色）
	Arch.arched_window(g, -296.0, by + 4.55, bz2 + 0.06, 5.0, 8.7, "ink", "ruin_stone_dark", 0.0, 0.26, true)
	Arch.arched_window(g, -304.3, by + 5.4, bz2 + 0.06, 1.9, 3.2, "ink", "ruin_stone_dark", 0.0, 0.2, true)
	Arch.arched_window(g, -287.7, by + 5.4, bz2 + 0.06, 1.9, 3.2, "ink", "ruin_stone_dark", 0.0, 0.2, true)
	for wx: float in [-305.5, -301.6, -290.4, -286.5]:
		Arch.arched_window(g, wx, by + 7.8, bz2 + 0.06, 1.5, 1.9, "ink", "ruin_stone_dark", 0.0, 0.16, false)
	# 侧墙高窗
	for wz: float in [-85.5, -82.0]:
		Arch.arched_window(g, bx1 - 0.05, by + 6.2, wz, 1.8, 3.2, "ink", "ruin_stone_dark", -PI * 0.5, 0.2, true)
		Arch.arched_window(g, bx2 + 0.05, by + 6.2, wz, 1.8, 3.2, "ink", "ruin_stone_dark", PI * 0.5, 0.2, true)
	# 巨柱（部分折断）
	var col_xs: Array = [-307.0, -303.4, -299.8, -292.2, -288.6, -285.0]
	for i in range(col_xs.size()):
		var cx: float = col_xs[i]
		var ch := 8.3
		if i == 1 or i == 4:
			ch = 5.4
		elif i == 2 or i == 3:
			ch = 6.6
		Arch.column(g, cx, by + 0.04, bz2 + 1.35, ch, 0.50, "ruin_stone", 14, "ruin_stone_dark")
	# 额枋（中段坍塌，只余左右两段）
	g.box_b("ruin_stone", bx1 - 0.5, -298.2, by + 8.05, by + 9.0, bz2 - 0.2, bz2 + 1.85)
	g.box_b("ruin_stone_dark", bx1 - 0.7, -298.0, by + 9.0, by + 9.22, bz2 - 0.4, bz2 + 2.05)
	g.box_b("ruin_stone", -293.8, bx2 + 0.5, by + 7.6, by + 8.55, bz2 - 0.2, bz2 + 1.85)
	g.box_b("ruin_stone_dark", -294.0, bx2 + 0.7, by + 8.55, by + 8.77, bz2 - 0.4, bz2 + 2.05)
	# 残破山花与栏杆
	g.prism("ruin_stone", Vector3(6.4, 2.3, 1.1), Vector3(-302.2, by + 9.22, bz2 + 0.75), 0.0, 0.5)
	g.prism("ruin_stone", Vector3(2.2, 0.9, 1.0), Vector3(-287.2, by + 8.77, bz2 + 0.75), 0.0, 0.5)
	g.sphere("ruin_stone_dark", 0.36, Vector3(-302.2, by + 11.7, bz2 + 0.8), 1.0, 10, 5)
	Arch.balustrade(g, Vector3(bx1 + 0.3, by + bh, bz2 - 0.35), Vector3(-301.8, by + bh, bz2 - 0.35), "marble_white", 0.85, 2.1)
	Arch.balustrade(g, Vector3(-286.8, by + bh - 0.45, bz2 - 0.35), Vector3(bx2 - 0.3, by + bh - 0.45, bz2 - 0.35), "marble_white", 0.85, 2.1)
	# 墙面浮雕线脚与苔痕
	for ry0: float in [by + 3.3, by + 6.6]:
		g.box_b("ruin_stone_dark", bx1 - 0.06, bx2 + 0.06, ry0, ry0 + 0.18, bz2, bz2 + 0.08)
	for mx: float in [-300.5, -291.5]:
		g.box_b("ruin_moss", mx - 0.35, mx + 0.35, by, by + 2.4, bz2, bz2 + 0.04)

	# —— 大水法石龛 ——
	var ax := -296.0
	var az := -63.0
	var ad := 1.25
	# 主墩两座
	g.box_b("ruin_stone_dark", ax - 6.2, ax - 3.2, 0.0, 0.85, az - ad - 0.15, az + ad + 0.15)
	g.box_b("ruin_stone", ax - 6.2, ax - 3.2, 0.85, 9.7, az - ad, az + ad)
	g.box_b("ruin_stone_dark", ax + 3.2, ax + 6.2, 0.0, 0.85, az - ad - 0.15, az + ad + 0.15)
	g.box_b("ruin_stone", ax + 3.2, ax + 6.2, 0.85, 8.7, az - ad, az + ad)
	# 翼墙（低一些，开拱形壁龛）
	g.box_b("ruin_stone", ax - 9.4, ax - 6.2, 0.0, 6.9, az - ad + 0.1, az + ad - 0.1)
	g.box_b("ruin_stone", ax + 6.2, ax + 9.4, 0.0, 6.0, az - ad + 0.1, az + ad - 0.1)
	# 壁柱与线脚
	for px: float in [ax - 6.05, ax - 3.35, ax + 3.35, ax + 6.05]:
		for sz: float in [-1.0, 1.0]:
			g.box_b("ruin_stone_dark", px - 0.26, px + 0.26, 0.85, 8.9, az + sz * ad, az + sz * (ad + 0.14))
	for yy: float in [5.15, 6.55]:
		g.box_b("ruin_stone_dark", ax - 6.25, ax - 3.15, yy, yy + 0.22, az - ad - 0.08, az + ad + 0.08)
		g.box_b("ruin_stone_dark", ax + 3.15, ax + 6.25, yy, yy + 0.22, az - ad - 0.08, az + ad + 0.08)
	# 中央大拱
	w._arch_spandrel(g, ax, 3.2, 5.2, 9.7, ad * 2.0, 30, "ruin_stone", "ruin_stone_dark")
	# 券顶拱心石
	g.box_b("ruin_stone_dark", ax - 0.38, ax + 0.38, 8.20, 8.86, az - ad - 0.12, az + ad + 0.12)
	# 顶部残檐：左半保留，右半断裂
	g.box_b("ruin_stone", ax - 6.6, ax - 1.4, 9.7, 10.55, az - ad - 0.2, az + ad + 0.2)
	g.box_b("ruin_stone_dark", ax - 6.8, ax - 1.2, 10.55, 10.82, az - ad - 0.42, az + ad + 0.42)
	g.box_b("ruin_stone", ax - 0.6, ax + 5.0, 8.7, 9.25, az - ad + 0.1, az + ad - 0.1)
	g.box("ruin_stone", Vector3(0.8, 0.5, 0.8), Vector3(ax + 4.6, 9.35, az + 0.25), 0.3, 0.2, 0.35)
	# 拱内雕饰与两侧壁龛（正面、背面）
	for sz: float in [-1.0, 1.0]:
		Arch.arched_window(g, ax - 7.8, 3.95, az + sz * (ad - 0.04), 1.9, 3.3, "ink", "ruin_stone_dark", 0.0 if sz > 0.0 else PI, 0.2, true)
		Arch.arched_window(g, ax + 7.8, 3.6, az + sz * (ad - 0.14), 1.7, 2.8, "ink", "ruin_stone_dark", 0.0 if sz > 0.0 else PI, 0.18, true)
		# 浮雕圆饰
		g.sphere("ruin_stone_dark", 0.34, Vector3(ax - 4.7, 6.6, az + sz * (ad + 0.02)), 0.5, 12, 6)
		g.sphere("ruin_stone_dark", 0.34, Vector3(ax + 4.7, 6.6, az + sz * (ad + 0.02)), 0.5, 12, 6)
	# 石缝间的苔藓与残块
	_rock(w, ax - 10.4, az + 2.0, 0.55, "ruin_stone_dark")
	_rock(w, ax + 10.3, az + 1.7, 0.62, "ruin_stone")
	_rock(w, ax + 5.6, az + 2.5, 0.42, "ruin_stone")
	_rock(w, ax - 4.0, az + 2.9, 0.36, "ruin_moss")

	# —— 大水法前水池与铜鹿喷泉 ——
	var pc := Vector2(ax, -48.5)
	var pr := Vector2(9.5, 5.0)
	_pool(w, g, pc, pr, 0.66, 0.42, 0.50, 44, "pale_stone")
	_rock(w, pc.x - 0.2, pc.y + 0.2, 0.85, "rock")
	_rock(w, pc.x + 0.7, pc.y - 0.3, 0.55, "ruin_stone_dark")
	# 铜鹿（面朝南）
	_deer(g, pc.x, 1.72, pc.y + 0.35, 0.0, 0.95)
	# 中央主喷泉 + 周围小喷泉
	g.cyl("jet_water", 0.075, 0.12, 2.9, Vector3(pc.x, 2.9, pc.y), 8)
	g.sphere("jet_water", 0.26, Vector3(pc.x, 5.85, pc.y), 0.8, 10, 5)
	for k in range(6):
		var a := float(k) / 6.0 * TAU + 0.3
		var bx := pc.x + cos(a) * 7.4
		var bz := pc.y + sin(a) * 3.6
		g.cyl("jet_water", 0.045, 0.075, 1.5, Vector3(bx, 0.5, bz), 7)
		g.sphere("jet_water", 0.14, Vector3(bx, 2.05, bz), 0.85, 8, 4)

	# —— 观水法（御座与石屏风） ——
	g.box_b("pale_stone", -304.5, -287.5, 0.0, 0.14, -42.2, -36.4)
	g.box_b("marble_white", -304.5, -302.9, 0.14, 0.85, -42.2, -36.4)
	g.box_b("marble_white", -289.1, -287.5, 0.14, 0.85, -42.2, -36.4)
	# 屏风墙（坐南朝北，正面朝北）
	g.box_b("ruin_stone_dark", -300.4, -291.6, 0.0, 0.75, -37.6, -36.7)
	g.box_b("ruin_stone", -300.2, -291.8, 0.75, 3.5, -37.4, -36.8)
	g.box_b("ruin_stone_dark", -300.9, -291.1, 3.5, 3.85, -37.65, -36.55)
	g.box_b("ruin_stone_dark", -300.9, -291.1, 0.75, 1.0, -37.62, -36.58)
	for pi in range(5):
		var px2 := -299.0 + float(pi) * 1.5
		g.box_b("ruin_stone_dark", px2 - 0.56, px2 + 0.56, 1.25, 3.15, -37.48, -37.38)
		g.box_b("ruin_stone", px2 - 0.44, px2 + 0.44, 1.37, 3.03, -37.44, -37.34)
		g.sphere("ruin_stone_dark", 0.22, Vector3(px2, 2.2, -37.35), 0.55, 10, 5)
	# 御座
	g.box("marble_white", Vector3(1.55, 0.16, 0.95), Vector3(-296.0, 0.46, -39.55))
	g.box("pale_stone", Vector3(1.3, 0.36, 0.8), Vector3(-296.0, 0.32, -39.55))
	g.box("marble_white", Vector3(1.55, 1.35, 0.2), Vector3(-296.0, 1.15, -39.9))
	g.box("marble_white", Vector3(1.7, 0.16, 0.3), Vector3(-296.0, 1.9, -39.9))
	for sx: float in [-1.0, 1.0]:
		g.box("marble_white", Vector3(0.18, 0.62, 0.85), Vector3(-296.0 + sx * 0.80, 0.84, -39.55))
		g.sphere("marble_white", 0.16, Vector3(-296.0 + sx * 0.80, 1.2, -39.2), 1.0, 10, 5)
	g.box_b("pale_stone", -297.3, -294.7, 0.0, 0.12, -38.9, -38.2)
	g.commit(w.props_root, "Dashuifa", true)

	# 碰撞体
	w._add_box_collider(Vector3((tx1 + tx2) * 0.5, th * 0.5, (tz1 + tz2) * 0.5), Vector3(tx2 - tx1, th, tz2 - tz1))
	w._add_box_collider(Vector3((bx1 + bx2) * 0.5, by + bh * 0.5, (bz1 + bz2) * 0.5), Vector3(bx2 - bx1 + 0.3, bh, bz2 - bz1 + 0.3))
	for cx in col_xs:
		w._add_cyl_collider(Vector3(cx, by + 3.0, bz2 + 1.35), 0.62, 6.0)
	# 大水法石龛
	w._add_box_collider(Vector3(ax - 4.7, 4.85, az), Vector3(3.0, 9.7, 2.5))
	w._add_box_collider(Vector3(ax + 4.7, 4.35, az), Vector3(3.0, 8.7, 2.5))
	w._add_box_collider(Vector3(ax - 7.8, 3.45, az), Vector3(3.2, 6.9, 2.5))
	w._add_box_collider(Vector3(ax + 7.8, 3.0, az), Vector3(3.2, 6.0, 2.5))
	# 观水法
	w._add_box_collider(Vector3(-296.0, 1.9, -37.1), Vector3(8.6, 3.8, 0.9))
	w._add_box_collider(Vector3(-296.0, 0.9, -39.55), Vector3(1.7, 1.8, 1.1))
	YmyDistrict.no_tree.append(Rect2(-313.0, -92.0, 34.0, 58.0))
	w._record_building(Rect2(tx1, tz1, tx2 - tx1, tz2 - tz1), Color(0.70, 0.66, 0.58), "远瀛观", Color(0.55, 0.52, 0.46))
	w._record_building(Rect2(ax - 9.4, az - 1.4, 18.8, 2.8), Color(0.80, 0.76, 0.68), "大水法")


static func _deer(g: Geo, x: float, base_y: float, z: float, ry: float, sc: float = 1.0) -> void:
	# 青铜鹿（大水法“猎狗逐鹿”中的鹿），面朝本地 +z
	g.push_tr(Vector3(x, base_y, z), ry)
	g.push(Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sc, sc)), Vector3.ZERO))
	var m := "bronze_patina"
	g.blob(m, Vector3(0.0, 0.72, 0.0), Vector3(0.34, 0.30, 0.62), 12, 6)
	g.blob(m, Vector3(0.0, 0.92, -0.30), Vector3(0.28, 0.26, 0.32), 10, 5)
	for sx: float in [-1.0, 1.0]:
		g.cyl(m, 0.055, 0.07, 0.62, Vector3(sx * 0.2, 0.0, 0.36), 8)
		g.cyl(m, 0.055, 0.075, 0.62, Vector3(sx * 0.2, 0.0, -0.36), 8)
		# 鹿角
		g.cyl_between(m, Vector3(sx * 0.08, 1.42, 0.42), Vector3(sx * 0.20, 1.78, 0.34), 0.032, 6)
		g.cyl_between(m, Vector3(sx * 0.14, 1.62, 0.38), Vector3(sx * 0.34, 1.74, 0.50), 0.028, 6)
		g.cyl_between(m, Vector3(sx * 0.17, 1.70, 0.36), Vector3(sx * 0.30, 1.92, 0.26), 0.028, 6)
		g.sphere(m, 0.075, Vector3(sx * 0.15, 1.38, 0.30), 1.0, 8, 4)
	# 颈、头
	g.cyl_between(m, Vector3(0.0, 0.92, 0.42), Vector3(0.0, 1.34, 0.50), 0.10, 8)
	g.blob(m, Vector3(0.0, 1.40, 0.56), Vector3(0.115, 0.13, 0.22), 10, 5)
	g.blob(m, Vector3(0.0, 1.32, 0.73), Vector3(0.075, 0.08, 0.10), 8, 4)
	g.sphere("bronze_black", 0.025, Vector3(0.08, 1.44, 0.62), 1.0, 6, 3)
	g.sphere("bronze_black", 0.025, Vector3(-0.08, 1.44, 0.62), 1.0, 6, 3)
	g.pop()
	g.pop()


# ============================================================ 海晏堂 · 十二生肖兽首喷泉

static func _build_haiyantang(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	var cx := -338.0
	# —— 台基与台阶 ——
	var tx1 := -354.0
	var tx2 := -322.0
	var tz1 := -90.0
	var tz2 := -73.0
	var th := 1.8
	g.box_b("ruin_stone_dark", tx1, tx2, 0.0, th, tz1, tz2)
	g.box_b("ruin_stone", tx1 - 0.3, tx2 + 0.3, th - 0.26, th, tz1 - 0.3, tz2 + 0.3)
	g.box_b("ruin_stone", tx1 - 0.16, tx2 + 0.16, 0.0, 0.7, tz1 - 0.16, tz2 + 0.16)
	g.box_b("plaza", tx1 + 0.3, tx2 - 0.3, th, th + 0.04, tz1 + 0.3, tz2 - 0.3)
	var run := Arch.steps(g, cx, tz2, 12.0, th, 0.30, 0.55, "ruin_stone")
	w._add_ramp(Vector3.ZERO, cx, 12.0, tz2, th, tz2 + run, 0.0)
	# 台基正面壁柱
	for px: float in [-352.0, -348.0, -344.0, -332.0, -328.0, -324.0]:
		g.box_b("ruin_stone", px - 0.38, px + 0.38, 0.0, th - 0.24, tz2 - 0.04, tz2 + 0.14)
	# 台上栏杆（留出台阶口）
	Arch.balustrade(g, Vector3(tx1 + 0.35, th + 0.04, tz2 - 0.35), Vector3(-345.0, th + 0.04, tz2 - 0.35), "marble_white", 0.95, 2.2)
	Arch.balustrade(g, Vector3(-331.0, th + 0.04, tz2 - 0.35), Vector3(tx2 - 0.35, th + 0.04, tz2 - 0.35), "marble_white", 0.95, 2.2)
	Arch.balustrade(g, Vector3(tx1 + 0.35, th + 0.04, tz1 + 0.7), Vector3(tx1 + 0.35, th + 0.04, tz2 - 0.55), "marble_white", 0.95, 2.4)
	Arch.balustrade(g, Vector3(tx2 - 0.35, th + 0.04, tz1 + 0.7), Vector3(tx2 - 0.35, th + 0.04, tz2 - 0.55), "marble_white", 0.95, 2.4)

	# —— 海晏堂主楼（面南坐北） ——
	var by := th + 0.04
	var bx1 := -351.0
	var bx2 := -325.0
	var bz1 := -88.0
	var bz2 := -78.0
	var bh := 10.4
	g.box_b("ruin_stone", bx1, bx2, by, by + bh, bz1, bz2)
	g.box_b("ruin_stone_dark", bx1 - 0.25, bx2 + 0.25, by + bh - 0.45, by + bh, bz1 - 0.25, bz2 + 0.25)
	# 门窗
	Arch.arched_window(g, cx, by + 4.1, bz2 + 0.06, 4.2, 7.8, "ink", "ruin_stone_dark", 0.0, 0.28, true)
	Arch.arched_window(g, -348.6, by + 3.9, bz2 + 0.06, 2.2, 4.4, "ink", "ruin_stone_dark", 0.0, 0.22, true)
	Arch.arched_window(g, -327.4, by + 3.9, bz2 + 0.06, 2.2, 4.4, "ink", "ruin_stone_dark", 0.0, 0.22, true)
	for wx: float in [-349.6, -345.4, -330.6, -326.4]:
		Arch.arched_window(g, wx, by + 8.9, bz2 + 0.06, 1.8, 2.3, "ink", "ruin_stone_dark", 0.0, 0.16, true)
	# 侧墙窗
	for wz: float in [-85.2, -81.0]:
		Arch.arched_window(g, bx1 - 0.06, by + 5.6, wz, 2.0, 4.0, "ink", "ruin_stone_dark", -PI * 0.5, 0.22, true)
		Arch.arched_window(g, bx2 + 0.06, by + 5.6, wz, 2.0, 4.0, "ink", "ruin_stone_dark", PI * 0.5, 0.22, true)
	# 巨柱六根
	var col_xs: Array = [-350.2, -346.2, -342.4, -333.6, -329.8, -325.8]
	for i in range(col_xs.size()):
		var px: float = col_xs[i]
		var ch := 8.6
		if i == 2:
			ch = 6.2
		elif i == 3:
			ch = 7.4
		Arch.column(g, px, by + 0.04, bz2 + 1.45, ch, 0.52, "ruin_stone", 14, "ruin_stone_dark")
	# 额枋、檐口（中部略有残破）
	g.box_b("ruin_stone", bx1 - 0.55, -340.6, by + 8.72, by + 9.72, bz2 - 0.2, bz2 + 1.95)
	g.box_b("ruin_stone", -335.4, bx2 + 0.55, by + 8.72, by + 9.72, bz2 - 0.2, bz2 + 1.95)
	g.box_b("ruin_stone_dark", bx1 - 0.75, -340.4, by + 9.72, by + 9.96, bz2 - 0.42, bz2 + 2.15)
	g.box_b("ruin_stone_dark", -335.6, bx2 + 0.75, by + 9.72, by + 9.96, bz2 - 0.42, bz2 + 2.15)
	# 山花、宝瓶与屋顶栏杆
	g.prism("ruin_stone", Vector3(8.6, 2.3, 1.10), Vector3(cx, by + 9.96, bz2 + 0.72), 0.0, 0.5)
	g.sphere("ruin_stone_dark", 0.38, Vector3(cx, by + 12.55, bz2 + 0.76), 1.0, 12, 6)
	g.cyl("ruin_stone_dark", 0.18, 0.26, 0.5, Vector3(cx, by + 12.85, bz2 + 0.76), 8)
	Arch.balustrade(g, Vector3(bx1 + 0.4, by + bh, bz2 - 0.35), Vector3(-340.4, by + bh, bz2 - 0.35), "marble_white", 0.9, 2.2)
	Arch.balustrade(g, Vector3(-335.6, by + bh, bz2 - 0.35), Vector3(bx2 - 0.4, by + bh, bz2 - 0.35), "marble_white", 0.9, 2.2)
	# 墙面装饰：线脚、浮雕框、苔痕
	for ry0: float in [by + 6.55, by + 1.0]:
		g.box_b("ruin_stone_dark", bx1 - 0.06, bx2 + 0.06, ry0, ry0 + 0.20, bz2, bz2 + 0.09)
	for mx: float in [-347.2, -328.8]:
		g.box_b("ruin_moss", mx - 0.4, mx + 0.4, by, by + 3.2, bz2, bz2 + 0.04)
		g.box_b("ruin_moss", mx + 1.0, mx + 1.5, by, by + 1.4, bz2, bz2 + 0.04)

	# —— 十二生肖兽首喷泉池 ——
	var pc := Vector2(cx, -54.0)
	var pr := Vector2(14.0, 8.5)
	_pool(w, g, pc, pr, 0.72, 0.46, 0.50, 56, "pale_stone")
	# 池北侧的大理石叠水台阶（水法）
	for i in range(5):
		var ww := 9.0 - float(i) * 1.4
		g.box_b("marble_white", cx - ww * 0.5, cx + ww * 0.5, 0.50 + float(i) * 0.32, 0.66 + float(i) * 0.32, -63.0 + float(i) * 0.9, -62.2 + float(i) * 0.9)
		g.box_b("jet_water", cx - ww * 0.5 + 0.25, cx + ww * 0.5 - 0.25, 0.66 + float(i) * 0.32, 0.70 + float(i) * 0.32, -62.35 + float(i) * 0.9, -62.2 + float(i) * 0.9)
	g.cyl("jet_water", 0.09, 0.14, 1.6, Vector3(cx, 2.25, -62.5), 8)
	g.sphere("jet_water", 0.30, Vector3(cx, 3.95, -62.5), 0.85, 10, 5)

	# 十二尊兽首石像：沿池南沿弧线排列（自东向西：鼠、牛、虎、兔、龙、蛇、马、羊、猴、鸡、狗、猪）
	var stat_r := Vector2(pr.x + 2.4, pr.y + 1.9)
	for k in range(12):
		var deg := 6.0 + float(k) * (168.0 / 11.0)
		var a := deg_to_rad(deg)
		var sx := pc.x + cos(a) * stat_r.x
		var sz := pc.y + sin(a) * stat_r.y
		# 面向池心：本地 +z 指向池心
		var ry := atan2(-cos(a), -sin(a))
		_zodiac_statue(w, g, sx, sz, k, ry, pc, 0.50)

	g.commit(w.props_root, "Haiyantang", true)
	# 匾额
	w._add_plaque(w.props_root, "海晏堂", Vector3(cx, by + 9.30, bz2 + 2.22), 4.2, 0.96, "plaque_blue", Color(0.96, 0.82, 0.44), 0.60, 0.0)
	# 碰撞体
	w._add_box_collider(Vector3((tx1 + tx2) * 0.5, th * 0.5, (tz1 + tz2) * 0.5), Vector3(tx2 - tx1, th, tz2 - tz1))
	w._add_box_collider(Vector3((bx1 + bx2) * 0.5, by + bh * 0.5, (bz1 + bz2) * 0.5), Vector3(bx2 - bx1 + 0.3, bh, bz2 - bz1 + 0.3))
	for px in col_xs:
		w._add_cyl_collider(Vector3(px, by + 3.0, bz2 + 1.45), 0.64, 6.0)
	YmyDistrict.no_tree.append(Rect2(-362.0, -96.0, 48.0, 60.0))
	w._record_building(Rect2(tx1, tz1, tx2 - tx1, tz2 - tz1), Color(0.72, 0.68, 0.60), "海晏堂", Color(0.55, 0.52, 0.46))


static func _zodiac_statue(w: CampusWorld, g: Geo, sx: float, sz: float, kind: int, ry: float, pool_c: Vector2, water_y: float) -> void:
	# 石雕人形底座 + 青铜兽首
	g.box("pale_stone", Vector3(1.05, 0.66, 1.05), Vector3(sx, 0.33, sz), ry)
	g.box("marble_white", Vector3(1.20, 0.10, 1.20), Vector3(sx, 0.71, sz), ry)
	g.push_tr(Vector3(sx, 0.76, sz), ry)
	# 长袍石身
	g.cyl("marble_white", 0.24, 0.38, 1.26, Vector3(0.0, 0.0, 0.0), 12)
	g.cyl("pale_stone", 0.30, 0.30, 0.10, Vector3(0.0, 0.02, 0.0), 12)
	g.blob("marble_white", Vector3(0.0, 1.32, 0.0), Vector3(0.34, 0.20, 0.26), 12, 5)
	# 双臂托举
	for sxx: float in [-1.0, 1.0]:
		g.cyl_between("marble_white", Vector3(sxx * 0.30, 1.34, 0.02), Vector3(sxx * 0.24, 1.62, 0.14), 0.075, 8)
		g.cyl_between("marble_white", Vector3(sxx * 0.24, 1.62, 0.14), Vector3(sxx * 0.15, 1.74, 0.05), 0.07, 8)
	# 肩披帛带
	g.box("pale_stone", Vector3(0.74, 0.09, 0.34), Vector3(0.0, 1.46, 0.0))
	# 青铜兽首（头顶于 y≈1.92）
	_zodiac_head(g, kind, Vector3(0.0, 1.96, 0.02))
	# 口中喷出的水柱（朝向池心）
	var mouth := Vector3(0.0, 1.90, 0.34)
	var to_world := Basis(Vector3.UP, ry) * Vector3(0.0, 0.0, 1.0)
	var start := Vector3(sx, 0.76, sz) + Basis(Vector3.UP, ry) * mouth
	var to_c := Vector3(pool_c.x - start.x, 0.0, pool_c.y - start.z)
	var dist := to_c.length()
	var dirn := to_c / maxf(dist, 0.01)
	var end := Vector3(pool_c.x - dirn.x * 2.0, water_y + 0.06, pool_c.y - dirn.z * 2.0)
	g.pop()
	var prev := start
	for i in range(1, 6):
		var t := float(i) / 5.0
		var p := start.lerp(end, t) + Vector3(0.0, 1.15 * sin(t * PI) * (0.55 + 0.45 * (1.0 - t)), 0.0)
		g.cyl_between("jet_water", prev, p, 0.036, 7)
		prev = p
	g.sphere("jet_water", 0.16, end + Vector3(0.0, 0.06, 0.0), 0.55, 8, 4)
	g.sphere("jet_water", 0.10, end + Vector3(0.22, 0.12, 0.1), 0.6, 7, 4)
	w._add_cyl_collider(Vector3(sx, 1.1, sz), 0.62, 2.2)


static func _zodiac_head(g: Geo, kind: int, pos: Vector3) -> void:
	g.push_tr(pos, 0.0)
	var m := "bronze_patina"
	var d := "bronze_dark"
	var eye := "bronze_black"
	match kind:
		0:  # 鼠
			g.blob(m, Vector3(0.0, 0.0, 0.0), Vector3(0.22, 0.23, 0.25), 12, 6)
			for s: float in [-1.0, 1.0]:
				g.sphere(m, 0.115, Vector3(s * 0.17, 0.19, -0.02), 0.85, 10, 5)
				g.sphere(d, 0.065, Vector3(s * 0.17, 0.20, 0.05), 0.6, 8, 4)
			g.blob(m, Vector3(0.0, -0.08, 0.23), Vector3(0.11, 0.10, 0.15), 10, 5)
			g.sphere(eye, 0.035, Vector3(0.0, -0.06, 0.375), 1.0, 6, 3)
		1:  # 牛
			g.blob(m, Vector3(0.0, 0.0, 0.0), Vector3(0.25, 0.24, 0.27), 12, 6)
			g.blob(m, Vector3(0.0, -0.14, 0.24), Vector3(0.16, 0.13, 0.13), 10, 5)
			for s: float in [-1.0, 1.0]:
				g.cyl_between(m, Vector3(s * 0.20, 0.14, -0.02), Vector3(s * 0.36, 0.40, 0.04), 0.05, 8)
				g.cyl_between(d, Vector3(s * 0.36, 0.40, 0.04), Vector3(s * 0.44, 0.52, 0.12), 0.03, 8)
				g.sphere(m, 0.085, Vector3(s * 0.26, 0.04, -0.04), 0.6, 8, 4)
		2:  # 虎
			g.blob(m, Vector3(0.0, 0.0, 0.0), Vector3(0.25, 0.23, 0.25), 12, 6)
			g.blob(m, Vector3(0.0, -0.11, 0.21), Vector3(0.16, 0.12, 0.12), 10, 5)
			for s: float in [-1.0, 1.0]:
				g.sphere(m, 0.085, Vector3(s * 0.19, 0.20, -0.03), 1.0, 8, 4)
				g.sphere(d, 0.06, Vector3(s * 0.20, 0.21, 0.02), 0.5, 8, 4)
				# 虎纹
				g.box(d, Vector3(0.22, 0.03, 0.05), Vector3(s * 0.09, 0.21, 0.06), 0.0, 0.0, s * 0.5)
			g.sphere(eye, 0.05, Vector3(0.0, -0.07, 0.31), 1.0, 8, 4)
		3:  # 兔
			g.blob(m, Vector3(0.0, 0.0, 0.0), Vector3(0.22, 0.21, 0.24), 12, 6)
			g.blob(m, Vector3(0.0, -0.10, 0.19), Vector3(0.12, 0.10, 0.12), 10, 5)
			for s: float in [-1.0, 1.0]:
				g.box(m, Vector3(0.085, 0.50, 0.07), Vector3(s * 0.11, 0.40, -0.05), 0.0, -0.16, s * 0.14)
				g.box(d, Vector3(0.045, 0.36, 0.075), Vector3(s * 0.11, 0.41, -0.04), 0.0, -0.16, s * 0.14)
		4:  # 龙
			g.blob(m, Vector3(0.0, 0.02, 0.0), Vector3(0.24, 0.22, 0.27), 12, 6)
			g.blob(m, Vector3(0.0, -0.08, 0.27), Vector3(0.14, 0.11, 0.20), 10, 5)
			for s: float in [-1.0, 1.0]:
				g.cyl_between(d, Vector3(s * 0.15, 0.16, -0.04), Vector3(s * 0.28, 0.44, -0.12), 0.04, 8)
				g.cyl_between(d, Vector3(s * 0.28, 0.44, -0.12), Vector3(s * 0.22, 0.58, -0.02), 0.03, 8)
				# 龙须
				g.cyl_between(d, Vector3(s * 0.10, -0.06, 0.35), Vector3(s * 0.36, -0.16, 0.42), 0.018, 6)
				g.sphere(m, 0.07, Vector3(s * 0.22, 0.10, 0.0), 1.0, 8, 4)
			g.sphere(eye, 0.045, Vector3(0.0, -0.02, 0.44), 1.0, 8, 4)
		5:  # 蛇
			g.sphere(m, 0.20, Vector3(0.0, -0.30, -0.10), 1.0, 12, 6)
			g.sphere(m, 0.18, Vector3(0.0, -0.02, -0.16), 1.0, 12, 6)
			g.sphere(m, 0.17, Vector3(0.0, 0.24, -0.06), 1.0, 12, 6)
			g.blob(m, Vector3(0.0, 0.44, 0.08), Vector3(0.15, 0.11, 0.24), 12, 6)
			g.sphere(d, 0.075, Vector3(0.0, 0.44, 0.31), 0.8, 8, 4)
			g.cyl_between(d, Vector3(0.0, 0.40, 0.33), Vector3(0.0, 0.32, 0.50), 0.02, 6)
			g.cyl_between(d, Vector3(0.0, 0.32, 0.50), Vector3(0.10, 0.28, 0.46), 0.012, 6)
		6:  # 马
			g.blob(m, Vector3(0.0, 0.02, 0.0), Vector3(0.22, 0.25, 0.25), 12, 6)
			g.blob(m, Vector3(0.0, -0.16, 0.26), Vector3(0.145, 0.15, 0.20), 10, 5)
			g.box(d, Vector3(0.08, 0.32, 0.20), Vector3(0.0, 0.24, -0.12), 0.0, 0.35, 0.0)
			for s: float in [-1.0, 1.0]:
				g.box(m, Vector3(0.065, 0.16, 0.06), Vector3(s * 0.11, 0.27, -0.02), 0.0, 0.0, s * 0.2)
			g.sphere(d, 0.05, Vector3(0.0, -0.10, 0.44), 0.9, 8, 4)
		7:  # 羊
			g.blob(m, Vector3(0.0, 0.0, 0.0), Vector3(0.22, 0.23, 0.25), 12, 6)
			g.blob(m, Vector3(0.0, -0.11, 0.21), Vector3(0.13, 0.11, 0.13), 10, 5)
			for s: float in [-1.0, 1.0]:
				g.cyl_between(m, Vector3(s * 0.15, 0.18, -0.02), Vector3(s * 0.30, 0.34, -0.10), 0.05, 8)
				g.cyl_between(m, Vector3(s * 0.30, 0.34, -0.10), Vector3(s * 0.28, 0.16, -0.22), 0.04, 8)
				g.cyl_between(m, Vector3(s * 0.28, 0.16, -0.22), Vector3(s * 0.18, 0.08, -0.26), 0.03, 8)
				g.sphere(m, 0.075, Vector3(s * 0.22, 0.04, 0.0), 0.6, 8, 4)
			g.cyl(d, 0.045, 0.02, 0.20, Vector3(0.0, -0.34, 0.20), 8)
		8:  # 猴
			g.blob(m, Vector3(0.0, 0.0, 0.0), Vector3(0.23, 0.23, 0.23), 12, 6)
			g.blob(m, Vector3(0.0, -0.11, 0.18), Vector3(0.16, 0.12, 0.13), 10, 5)
			for s: float in [-1.0, 1.0]:
				g.sphere(m, 0.115, Vector3(s * 0.26, 0.02, 0.0), 0.45, 10, 5)
			g.box(d, Vector3(0.36, 0.06, 0.07), Vector3(0.0, 0.10, 0.20))
			g.sphere(d, 0.055, Vector3(0.0, -0.05, 0.31), 1.0, 8, 4)
		9:  # 鸡
			g.blob(m, Vector3(0.0, 0.0, 0.0), Vector3(0.19, 0.21, 0.22), 12, 6)
			for i in range(3):
				g.sphere(d, 0.09, Vector3(-0.02 + 0.02 * float(i), 0.22 + 0.07 * float(i), -0.03 - 0.04 * float(i)), 1.25, 8, 4)
			g.prism(d, Vector3(0.11, 0.14, 0.20), Vector3(0.0, -0.04, 0.18), PI * 0.5)
			g.sphere(d, 0.07, Vector3(0.0, -0.16, 0.18), 1.15, 8, 4)
			g.sphere(m, 0.045, Vector3(0.09, 0.05, 0.19), 1.0, 6, 3)
			g.sphere(m, 0.045, Vector3(-0.09, 0.05, 0.19), 1.0, 6, 3)
		10:  # 狗
			g.blob(m, Vector3(0.0, 0.0, 0.0), Vector3(0.22, 0.23, 0.24), 12, 6)
			g.blob(m, Vector3(0.0, -0.11, 0.24), Vector3(0.14, 0.12, 0.18), 10, 5)
			for s: float in [-1.0, 1.0]:
				g.box(m, Vector3(0.09, 0.28, 0.15), Vector3(s * 0.24, 0.02, -0.03), 0.0, 0.0, s * 0.22)
			g.sphere(d, 0.055, Vector3(0.0, -0.07, 0.43), 1.0, 8, 4)
		11:  # 猪
			g.blob(m, Vector3(0.0, 0.02, 0.0), Vector3(0.26, 0.23, 0.25), 12, 6)
			g.cyl(d, 0.115, 0.135, 0.13, Vector3(0.0, -0.11, 0.265), 12, 0.0, PI * 0.5, 0.0)
			g.sphere(eye, 0.03, Vector3(0.045, -0.06, 0.40), 1.0, 6, 3)
			g.sphere(eye, 0.03, Vector3(-0.045, -0.06, 0.40), 1.0, 6, 3)
			for s: float in [-1.0, 1.0]:
				g.blob(m, Vector3(s * 0.21, 0.19, 0.0), Vector3(0.13, 0.15, 0.06), 8, 4)
	if kind != 5:
		for s: float in [-1.0, 1.0]:
			g.sphere(eye, 0.04, Vector3(s * 0.105, 0.05, 0.20), 1.0, 7, 4)
	g.pop()


# ============================================================ 方外观

static func _build_fangwaiguan(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	var cx := -376.0
	var x1 := -383.0
	var x2 := -369.0
	var z1 := -69.0
	var z2 := -60.0
	var y0 := 0.6
	var top := 9.3
	g.box_b("pale_stone", x1 - 0.25, x2 + 0.25, 0.0, y0, z1 - 0.25, z2 + 0.25)
	g.box_b("ruin_stone", x1, x2, y0, top, z1, z2)
	g.box_b("ruin_stone_dark", x1 - 0.18, x2 + 0.18, 4.72, 5.02, z1 - 0.18, z2 + 0.18)
	g.box_b("ruin_stone_dark", x1 - 0.25, x2 + 0.25, top - 0.34, top, z1 - 0.25, z2 + 0.25)
	# 正立面（朝南 z2）
	var fz := z2 + 0.06
	Arch.arched_window(g, cx, y0 + 1.72, fz, 2.2, 3.44, "ink", "ruin_stone_dark", 0.0, 0.22, true)
	Arch.arched_window(g, -380.2, y0 + 1.72, fz, 1.5, 2.7, "ink", "ruin_stone_dark", 0.0, 0.18, true)
	Arch.arched_window(g, -371.8, y0 + 1.72, fz, 1.5, 2.7, "ink", "ruin_stone_dark", 0.0, 0.18, true)
	for wx: float in [-380.3, -376.0, -371.7]:
		Arch.arched_window(g, wx, 7.2, fz, 1.55, 2.5, "ink", "ruin_stone_dark", 0.0, 0.16, true)
	# 壁柱
	for px: float in [-382.55, -378.3, -373.7, -369.45]:
		g.box_b("ruin_stone_dark", px - 0.26, px + 0.26, y0, top - 0.34, z2, z2 + 0.12)
		g.box_b("ruin_stone", px - 0.36, px + 0.36, y0, y0 + 0.4, z2, z2 + 0.20)
		g.box_b("ruin_stone", px - 0.34, px + 0.34, top - 0.75, top - 0.34, z2, z2 + 0.18)
	# 侧立面窗
	for wz: float in [-66.8, -63.2]:
		Arch.arched_window(g, x1 - 0.06, 2.35, wz, 1.5, 2.7, "ink", "ruin_stone_dark", -PI * 0.5, 0.18, true)
		Arch.arched_window(g, x2 + 0.06, 2.35, wz, 1.5, 2.7, "ink", "ruin_stone_dark", PI * 0.5, 0.18, true)
		Arch.arched_window(g, x1 - 0.06, 7.1, wz, 1.4, 2.2, "ink", "ruin_stone_dark", -PI * 0.5, 0.16, true)
		Arch.arched_window(g, x2 + 0.06, 7.1, wz, 1.4, 2.2, "ink", "ruin_stone_dark", PI * 0.5, 0.16, true)
	# 入口石阶与门廊双柱
	g.box_b("pale_stone", cx - 2.2, cx + 2.2, 0.0, 0.30, z2 + 0.25, z2 + 1.0)
	g.box_b("pale_stone", cx - 2.5, cx + 2.5, 0.0, 0.15, z2 + 1.0, z2 + 1.55)
	Arch.column(g, -378.9, y0, z2 + 1.25, 4.0, 0.28, "marble_white", 12, "ruin_stone_dark")
	Arch.column(g, -373.1, y0, z2 + 1.25, 4.0, 0.28, "marble_white", 12, "ruin_stone_dark")
	g.box_b("ruin_stone", -380.4, -371.6, 4.68, 5.0, z2 + 0.2, z2 + 2.0)
	# 屋顶栏杆（局部残缺）
	Arch.balustrade(g, Vector3(x1 + 0.35, top, z2 - 0.4), Vector3(-379.2, top, z2 - 0.4), "marble_white", 0.86, 2.0)
	Arch.balustrade(g, Vector3(-373.0, top, z2 - 0.4), Vector3(x2 - 0.35, top, z2 - 0.4), "marble_white", 0.86, 2.0)
	Arch.balustrade(g, Vector3(x1 + 0.35, top, z1 + 0.6), Vector3(x1 + 0.35, top, z2 - 2.6), "marble_white", 0.86, 2.2)
	Arch.balustrade(g, Vector3(x2 - 0.35, top, z1 + 0.6), Vector3(x2 - 0.35, top, z2 - 2.6), "marble_white", 0.86, 2.2)
	# 墙面浮雕圆饰与苔痕
	for px: float in [-380.3, -376.0, -371.7]:
		g.sphere("ruin_stone_dark", 0.24, Vector3(px, 5.55, z2 + 0.04), 0.5, 10, 5)
	g.box_b("ruin_moss", -382.4, -381.5, y0, 3.6, z2, z2 + 0.04)
	g.box_b("ruin_moss", -369.9, -369.2, y0, 2.2, z2, z2 + 0.04)
	g.commit(w.props_root, "Fangwaiguan", true)
	w._add_plaque(w.props_root, "方外观", Vector3(cx, 4.28, z2 + 1.15), 2.6, 0.6, "ruin_stone_dark", Color(0.22, 0.17, 0.10), 0.38, 0.0, "ruin_stone")
	w._add_box_collider(Vector3(cx, 4.8, (z1 + z2) * 0.5), Vector3(14.5, 9.4, 9.5))
	w._add_cyl_collider(Vector3(-378.9, 2.6, z2 + 1.25), 0.38, 4.4)
	w._add_cyl_collider(Vector3(-373.1, 2.6, z2 + 1.25), 0.38, 4.4)
	YmyDistrict.no_tree.append(Rect2(-387.0, -72.0, 22.0, 16.0))
	w._record_building(Rect2(x1, z1, x2 - x1, z2 - z1), Color(0.80, 0.76, 0.68), "方外观", Color(0.58, 0.55, 0.50))


# ============================================================ 养雀笼

static func _build_yangquelong(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	var cx := -394.0
	var cz := -63.0
	var d := 1.0
	# 两座石墩
	g.box_b("ruin_stone_dark", cx - 3.5, cx - 1.75, 0.0, 0.8, cz - d - 0.14, cz + d + 0.14)
	g.box_b("ruin_stone", cx - 3.5, cx - 1.75, 0.8, 5.1, cz - d, cz + d)
	g.box_b("ruin_stone_dark", cx + 1.75, cx + 3.5, 0.0, 0.8, cz - d - 0.14, cz + d + 0.14)
	g.box_b("ruin_stone", cx + 1.75, cx + 3.5, 0.8, 5.1, cz - d, cz + d)
	# 中央拱
	w._arch_spandrel(g, cx, 1.75, 3.1, 5.1, d * 2.0, 16, "ruin_stone", "ruin_stone_dark")
	g.box_b("ruin_stone_dark", cx - 3.75, cx + 3.75, 5.1, 5.42, cz - d - 0.18, cz + d + 0.18)
	g.box_b("ruin_stone", cx - 3.95, cx + 3.95, 5.42, 5.62, cz - d - 0.30, cz + d + 0.30)
	# 顶部铁艺鸟笼穹顶
	g.cyl("ruin_stone_dark", 1.45, 1.55, 0.28, Vector3(cx, 5.62, cz), 14)
	for i in range(8):
		var a := float(i) / 8.0 * TAU
		var p0 := Vector3(cx + cos(a) * 1.35, 5.88, cz + sin(a) * 1.35)
		var p1 := Vector3(cx + cos(a) * 0.95, 6.85, cz + sin(a) * 0.95)
		var p2 := Vector3(cx + cos(a) * 0.30, 7.55, cz + sin(a) * 0.30)
		g.cyl_between("black_iron", p0, p1, 0.028, 6)
		g.cyl_between("black_iron", p1, p2, 0.028, 6)
	g.torus("black_iron", 1.42, 0.035, Vector3(cx, 5.90, cz), Basis.IDENTITY, 20, 6)
	g.torus("black_iron", 1.02, 0.035, Vector3(cx, 6.72, cz), Basis.IDENTITY, 18, 6)
	g.torus("black_iron", 0.52, 0.035, Vector3(cx, 7.34, cz), Basis.IDENTITY, 14, 6)
	g.sphere("gold", 0.22, Vector3(cx, 7.82, cz), 1.1, 12, 6)
	g.cyl("gold", 0.04, 0.10, 0.45, Vector3(cx, 8.0, cz), 8)
	# 笼中铜鸟
	g.blob("bronze_patina", Vector3(cx - 0.4, 6.55, cz + 0.2), Vector3(0.16, 0.13, 0.24), 8, 4)
	g.blob("bronze_patina", Vector3(cx + 0.45, 6.35, cz - 0.25), Vector3(0.15, 0.12, 0.22), 8, 4)
	# 两侧铁栅栏（通透的雀笼回廊意象）
	for sx: float in [-1.0, 1.0]:
		for k in range(5):
			var gz := cz - 0.75 + float(k) * 0.375
			g.cyl("black_iron", 0.022, 0.022, 1.9, Vector3(cx + sx * 3.0, 1.0, gz), 6)
	g.commit(w.props_root, "Yangquelong", true)
	w._add_box_collider(Vector3(cx - 2.62, 2.55, cz), Vector3(1.9, 5.1, 2.4))
	w._add_box_collider(Vector3(cx + 2.62, 2.55, cz), Vector3(1.9, 5.1, 2.4))
	w._label(w.props_root, "养雀笼", Vector3(cx, 4.35, cz + d + 0.16), 0.40, Color(0.27, 0.20, 0.12), "serif_bold", 0.0, 0, Color(0, 0, 0, 0))
	YmyDistrict.no_tree.append(Rect2(cx - 5.0, cz - 3.0, 10.0, 6.0))


# ============================================================ 黄花阵（砖墙迷宫）

static func _build_huanghuazhen(w: CampusWorld) -> void:
	var cols := 9
	var cell := 4.6
	var cx := -426.0
	var cz := -63.0
	var x1 := cx - float(cols) * cell * 0.5
	var z1 := cz - float(cols) * cell * 0.5
	var x2 := x1 + float(cols) * cell
	var z2 := z1 + float(cols) * cell
	# 墙：v_open[j][i] 表示 cell(i,j) 与 cell(i+1,j) 之间已打通；h_open[j][i] 表示 cell(i,j) 与 cell(i,j+1) 之间已打通
	var v_open: Array = []
	for j in range(cols):
		var row: Array = []
		for i in range(cols - 1):
			row.append(false)
		v_open.append(row)
	var h_open: Array = []
	for j in range(cols - 1):
		var row2: Array = []
		for i in range(cols):
			row2.append(false)
		h_open.append(row2)
	# 递归回溯生成完美迷宫（入口固定在南侧正中的第 4 列）
	var visited := {Vector2i(4, cols - 1): true}
	var stack: Array = [Vector2i(4, cols - 1)]
	while stack.size() > 0:
		var cur: Vector2i = stack[stack.size() - 1]
		var nbrs: Array = []
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = cur.x + d.x
			var ny: int = cur.y + d.y
			if nx >= 0 and nx < cols and ny >= 0 and ny < cols:
				var np := Vector2i(nx, ny)
				if not visited.has(np):
					nbrs.append(np)
		if nbrs.size() == 0:
			stack.pop_back()
			continue
		var nxt: Vector2i = nbrs[rng.randi_range(0, nbrs.size() - 1)]
		if nxt.x == cur.x + 1:
			v_open[cur.y][cur.x] = true
		elif nxt.x == cur.x - 1:
			v_open[cur.y][nxt.x] = true
		elif nxt.y == cur.y + 1:
			h_open[cur.y][cur.x] = true
		else:
			h_open[nxt.y][cur.x] = true
		visited[nxt] = true
		stack.append(nxt)
	# 中心 (4,4) 周围四面打开作为亭心
	v_open[4][3] = true
	v_open[4][4] = true
	h_open[3][4] = true
	h_open[4][4] = true

	var g := Geo.new(w.mats.d)
	var wall_h := 1.42
	var wt := 0.48
	# 内部纵墙（沿 z 方向，位于格线 x = x1 + (i+1)*cell）
	for j in range(cols):
		for i in range(cols - 1):
			if not v_open[j][i]:
				var wx := x1 + float(i + 1) * cell
				var wz1 := z1 + float(j) * cell
				var wz2 := wz1 + cell
				g.box_b("maze_brick", wx - wt * 0.5, wx + wt * 0.5, 0.0, wall_h, wz1, wz2)
				g.box_b("pale_stone", wx - wt * 0.5 - 0.06, wx + wt * 0.5 + 0.06, wall_h, wall_h + 0.12, wz1 - 0.02, wz2 + 0.02)
				w._add_box_collider(Vector3(wx, 0.8, (wz1 + wz2) * 0.5), Vector3(wt + 0.06, 1.6, cell))
	# 内部横墙（沿 x 方向，位于格线 z = z1 + (j+1)*cell）
	for j in range(cols - 1):
		for i in range(cols):
			if not h_open[j][i]:
				var wz := z1 + float(j + 1) * cell
				var wx1 := x1 + float(i) * cell
				var wx2 := wx1 + cell
				g.box_b("maze_brick", wx1, wx2, 0.0, wall_h, wz - wt * 0.5, wz + wt * 0.5)
				g.box_b("pale_stone", wx1 - 0.02, wx2 + 0.02, wall_h, wall_h + 0.12, wz - wt * 0.5 - 0.06, wz + wt * 0.5 + 0.06)
				w._add_box_collider(Vector3((wx1 + wx2) * 0.5, 0.8, wz), Vector3(cell, 1.6, wt + 0.06))
	# 外围砖墙：北、西、东整墙；南墙正中留 2.2 m 入口
	g.box_b("maze_brick", x1 - wt * 0.5, x2 + wt * 0.5, 0.0, wall_h, z1 - wt * 0.5, z1 + wt * 0.5)
	g.box_b("pale_stone", x1 - wt * 0.5 - 0.08, x2 + wt * 0.5 + 0.08, wall_h, wall_h + 0.15, z1 - wt * 0.5 - 0.08, z1 + wt * 0.5 + 0.08)
	g.box_b("maze_brick", x1 - wt * 0.5, x1 + wt * 0.5, 0.0, wall_h, z1, z2)
	g.box_b("pale_stone", x1 - wt * 0.5 - 0.08, x1 + wt * 0.5 + 0.08, wall_h, wall_h + 0.15, z1, z2)
	g.box_b("maze_brick", x2 - wt * 0.5, x2 + wt * 0.5, 0.0, wall_h, z1, z2)
	g.box_b("pale_stone", x2 - wt * 0.5 - 0.08, x2 + wt * 0.5 + 0.08, wall_h, wall_h + 0.15, z1, z2)
	var gap_half := 1.15
	for seg in [[x1 - wt * 0.5, cx - gap_half], [cx + gap_half, x2 + wt * 0.5]]:
		var sx1: float = seg[0]
		var sx2: float = seg[1]
		g.box_b("maze_brick", sx1, sx2, 0.0, wall_h, z2 - wt * 0.5, z2 + wt * 0.5)
		g.box_b("pale_stone", sx1 - 0.02, sx2 + 0.02, wall_h, wall_h + 0.15, z2 - wt * 0.5 - 0.08, z2 + wt * 0.5 + 0.08)
		w._add_box_collider(Vector3((sx1 + sx2) * 0.5, 0.8, z2), Vector3(sx2 - sx1, 1.6, wt + 0.1))
	w._add_box_collider(Vector3(cx, 0.8, z1), Vector3(x2 - x1 + 0.6, 1.6, wt + 0.1))
	w._add_box_collider(Vector3(x1, 0.8, cz), Vector3(wt + 0.1, 1.6, z2 - z1))
	w._add_box_collider(Vector3(x2, 0.8, cz), Vector3(wt + 0.1, 1.6, z2 - z1))
	# 入口门柱
	for s: float in [-1.0, 1.0]:
		g.box("pale_stone", Vector3(0.62, 1.9, 0.62), Vector3(cx + s * (gap_half + 0.12), 0.95, z2))
		g.sphere("pale_stone", 0.26, Vector3(cx + s * (gap_half + 0.12), 2.02, z2), 1.0, 12, 6)

	# —— 亭心：八角石亭 ——
	g.cyl("pale_stone", 3.15, 3.25, 0.14, Vector3(cx, 0.0, cz), 8)
	g.cyl("marble_white", 2.55, 2.65, 0.12, Vector3(cx, 0.14, cz), 8)
	for k in range(8):
		var a := float(k) / 8.0 * TAU + PI / 8.0
		var px := cx + cos(a) * 1.82
		var pz := cz + sin(a) * 1.82
		Arch.column(g, px, 0.26, pz, 2.95, 0.165, "marble_white", 12, "light_stone")
		w._add_cyl_collider(Vector3(px, 1.7, pz), 0.21, 3.0)
	g.cyl("pale_stone", 2.08, 2.08, 0.34, Vector3(cx, 3.20, cz), 8)
	g.cyl("ruin_stone_dark", 2.30, 2.30, 0.12, Vector3(cx, 3.54, cz), 8)
	g.cyl("beam_painted", 1.90, 1.90, 0.16, Vector3(cx, 3.06, cz), 8)
	# 绿色琉璃穹顶 + 鎏金宝顶
	g.sphere("roof_green_glaze", 1.66, Vector3(cx, 4.30, cz), 0.74, 18, 9)
	g.cyl("gold", 0.30, 0.40, 0.30, Vector3(cx, 5.50, cz), 12)
	g.sphere("gold", 0.34, Vector3(cx, 5.92, cz), 1.1, 12, 6)
	g.sphere("gold", 0.16, Vector3(cx, 6.38, cz), 1.0, 10, 5)
	g.cyl("gold", 0.02, 0.07, 0.55, Vector3(cx, 6.42, cz), 8)
	g.commit(w.props_root, "Huanghuazhen", true)
	# 入口匾额
	var fg := Geo.new(w.mats.d)
	_wood_sign(w, fg, cx - 4.3, z2 + 1.4, 0.0, "黄花阵", "万花阵 · 迷宫")
	# 说明牌与指路牌
	_info_board(w, fg, cx + 4.6, z2 + 1.9, 0.0, "黄花阵", "仿欧洲巴洛克式迷宫而建，砖墙高约 1.5 米，\n呈正方形，中心为八角石亭。\n盛时中秋之夜，宫人于此提灯竞走。")
	fg.commit(w.props_root, "HuanghuazhenSigns", true)
	YmyDistrict.no_tree.append(Rect2(x1 - 3.0, z1 - 3.0, float(cols) * cell + 6.0, float(cols) * cell + 8.0))
	w._record_building(Rect2(x1, z1, float(cols) * cell, float(cols) * cell), Color(0.62, 0.58, 0.51), "黄花阵", Color(0.48, 0.46, 0.42))


# ============================================================ 谐奇趣

static func _build_xieqiqu(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	var cx := -492.0
	# 台基
	var tx1 := -501.0
	var tx2 := -483.0
	var tz1 := -63.0
	var tz2 := -58.4
	var th := 1.5
	g.box_b("ruin_stone_dark", tx1, tx2, 0.0, th, tz1, tz2)
	g.box_b("ruin_stone", tx1 - 0.3, tx2 + 0.3, th - 0.24, th, tz1 - 0.3, tz2 + 0.3)
	g.box_b("plaza", tx1 + 0.3, tx2 - 0.3, th, th + 0.04, tz1 + 0.3, tz2 - 0.3)
	var run := Arch.steps(g, cx, tz2, 8.0, th, 0.30, 0.5, "ruin_stone")
	w._add_ramp(Vector3.ZERO, cx, 8.0, tz2, th, tz2 + run, 0.0)
	Arch.balustrade(g, Vector3(tx1 + 0.4, th + 0.04, tz2 - 0.3), Vector3(-497.0, th + 0.04, tz2 - 0.3), "marble_white", 0.9, 2.1)
	Arch.balustrade(g, Vector3(-487.0, th + 0.04, tz2 - 0.3), Vector3(tx2 - 0.4, th + 0.04, tz2 - 0.3), "marble_white", 0.9, 2.1)

	# 主楼（面南）
	var bx1 := -503.0
	var bx2 := -481.0
	var bz1 := -72.0
	var bz2 := -63.0
	var by := 0.0
	var top := 10.4
	g.box_b("ruin_stone", bx1, bx2, by, top, bz1, bz2)
	g.box_b("ruin_stone_dark", bx1 - 0.24, bx2 + 0.24, top - 0.42, top, bz1 - 0.24, bz2 + 0.24)
	Arch.arched_window(g, cx, 4.8, bz2 + 0.06, 4.6, 6.6, "ink", "ruin_stone_dark", 0.0, 0.28, true)
	Arch.arched_window(g, -499.6, 3.95, bz2 + 0.06, 2.2, 4.2, "ink", "ruin_stone_dark", 0.0, 0.22, true)
	Arch.arched_window(g, -484.4, 3.95, bz2 + 0.06, 2.2, 4.2, "ink", "ruin_stone_dark", 0.0, 0.22, true)
	for wx: float in [-499.6, -495.8, -488.2, -484.4]:
		Arch.arched_window(g, wx, 8.7, bz2 + 0.06, 1.7, 2.2, "ink", "ruin_stone_dark", 0.0, 0.16, true)
	for wz: float in [-69.3, -66.0]:
		Arch.arched_window(g, bx1 - 0.06, 5.4, wz, 1.9, 3.6, "ink", "ruin_stone_dark", -PI * 0.5, 0.2, true)
		Arch.arched_window(g, bx2 + 0.06, 5.4, wz, 1.9, 3.6, "ink", "ruin_stone_dark", PI * 0.5, 0.2, true)
	# 巨柱四根（局部折断）
	var col_xs: Array = [-501.6, -497.4, -486.6, -482.4]
	for i in range(col_xs.size()):
		var px: float = col_xs[i]
		var ch := 8.9
		if i == 0:
			ch = 6.0
		elif i == 3:
			ch = 7.4
		Arch.column(g, px, th + 0.04, bz2 + 1.45, ch, 0.52, "ruin_stone", 14, "ruin_stone_dark")
	# 额枋残段
	g.box_b("ruin_stone", bx1 - 0.6, -495.2, by + 9.0, by + 10.0, bz2 - 0.2, bz2 + 2.0)
	g.box_b("ruin_stone", -488.8, bx2 + 0.6, by + 8.7, by + 9.75, bz2 - 0.2, bz2 + 2.0)
	g.box_b("ruin_stone_dark", bx1 - 0.8, -495.0, by + 10.0, by + 10.26, bz2 - 0.42, bz2 + 2.2)
	g.box_b("ruin_stone_dark", -489.0, bx2 + 0.8, by + 9.75, by + 10.0, bz2 - 0.42, bz2 + 2.2)
	g.prism("ruin_stone", Vector3(3.2, 1.4, 1.05), Vector3(-499.2, by + 10.26, bz2 + 0.78), 0.0, 0.5)
	g.prism("ruin_stone", Vector3(2.0, 0.9, 1.0), Vector3(-485.4, by + 10.0, bz2 + 0.78), 0.0, 0.5)
	Arch.balustrade(g, Vector3(bx1 + 0.4, top, bz2 - 0.4), Vector3(-496.6, top, bz2 - 0.4), "marble_white", 0.88, 2.2)
	Arch.balustrade(g, Vector3(-487.4, top - 0.42, bz2 - 0.4), Vector3(bx2 - 0.4, top - 0.42, bz2 - 0.4), "marble_white", 0.88, 2.2)
	for mx: float in [-500.6, -483.4]:
		g.box_b("ruin_moss", mx - 0.5, mx + 0.5, by, 3.4, bz2, bz2 + 0.04)
	for ry0: float in [6.2, 1.1]:
		g.box_b("ruin_stone_dark", bx1 - 0.06, bx2 + 0.06, ry0, ry0 + 0.2, bz2, bz2 + 0.09)
	# 池
	var pc := Vector2(cx, -48.5)
	var pr := Vector2(8.2, 5.2)
	_pool(w, g, pc, pr, 0.66, 0.42, 0.50, 40, "pale_stone")
	_rock(w, pc.x, pc.y, 0.95, "rock")
	_rock(w, pc.x + 0.6, pc.y + 0.4, 0.5, "ruin_stone_dark")
	g.cyl("jet_water", 0.06, 0.10, 2.6, Vector3(pc.x, 3.2, pc.y), 8)
	g.sphere("jet_water", 0.24, Vector3(pc.x, 5.85, pc.y), 0.8, 10, 5)
	for k in range(4):
		var a := float(k) / 4.0 * TAU + PI * 0.25
		var bx := pc.x + cos(a) * 6.2
		var bz := pc.y + sin(a) * 3.9
		g.cyl("jet_water", 0.04, 0.07, 1.3, Vector3(bx, 0.5, bz), 7)
		g.sphere("jet_water", 0.13, Vector3(bx, 1.85, bz), 0.85, 8, 4)
	g.commit(w.props_root, "Xieqiqu", true)
	w._add_plaque(w.props_root, "谐奇趣", Vector3(cx, 6.0, bz2 + 2.25), 3.4, 0.8, "plaque_blue", Color(0.96, 0.82, 0.44), 0.50, 0.0)
	w._add_box_collider(Vector3((tx1 + tx2) * 0.5, th * 0.5, (tz1 + tz2) * 0.5), Vector3(tx2 - tx1, th, tz2 - tz1))
	w._add_box_collider(Vector3((bx1 + bx2) * 0.5, 5.2, (bz1 + bz2) * 0.5), Vector3(bx2 - bx1 + 0.4, 10.4, bz2 - bz1 + 0.4))
	for px in col_xs:
		w._add_cyl_collider(Vector3(px, 3.0, bz2 + 1.45), 0.64, 6.0)
	YmyDistrict.no_tree.append(Rect2(-506.0, -74.0, 28.0, 30.0))
	w._record_building(Rect2(bx1, bz1, bx2 - bx1, bz2 - bz1), Color(0.80, 0.76, 0.68), "谐奇趣", Color(0.58, 0.55, 0.50))


# ============================================================ 含经堂遗址

static func _build_hanjingtang(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	# 台明石板（略高于铺地）
	var row := 0
	var z := -160.0
	while z <= -125.0:
		var col := 0
		var x := -490.0
		while x <= -434.0:
			var mat: String = "pale_stone" if (row + col) % 2 == 0 else "light_stone"
			g.box(mat, Vector3(3.86, 0.14, 3.86), Vector3(x, 0.13, z))
			x += 4.0
			col += 1
		z += 4.0
		row += 1
	# 南入口踏跺
	for i in range(2):
		g.box_b("pale_stone", -469.0 - float(i) * 0.5, -455.0 + float(i) * 0.5, 0.0, 0.22 - float(i) * 0.07, -121.2 - float(i) * 0.55, -120.4 - float(i) * 0.55)
	# 柱础阵列（6 × 4）
	var grid_x: Array = [-486.0, -476.0, -466.0, -456.0, -446.0, -436.0]
	var grid_z: Array = [-156.0, -146.0, -136.0, -127.0]
	for gx in grid_x:
		for gz in grid_z:
			var px: float = gx
			var pz: float = gz
			g.box("marble_white", Vector3(1.16, 0.26, 1.16), Vector3(px, 0.32, pz))
			g.box("pale_stone", Vector3(1.28, 0.10, 1.28), Vector3(px, 0.22, pz))
			var drum_h: float = [0.0, 0.38, 0.82, 1.28, 0.55][rng.randi_range(0, 4)]
			if drum_h > 0.0:
				g.cyl("ruin_stone", 0.33, 0.36, drum_h, Vector3(px, 0.45, pz), 10)
			w._add_box_collider(Vector3(px, 0.75, pz), Vector3(1.16, 1.1, 1.16))
	# 残墙基址（不同高度，带缺口）
	var walls: Array = [
		# [x1, x2, z1, z2, h, mat]
		[-490.0, -482.5, -159.6, -159.0, 0.85, "maze_brick"],
		[-480.0, -471.0, -159.6, -159.0, 0.45, "ruin_stone"],
		[-462.0, -452.5, -159.6, -159.0, 0.95, "maze_brick"],
		[-450.0, -441.0, -159.6, -159.0, 0.52, "ruin_stone"],
		[-438.0, -434.0, -159.6, -159.0, 0.72, "maze_brick"],
		[-489.8, -489.2, -157.5, -150.0, 0.70, "maze_brick"],
		[-489.8, -489.2, -146.0, -136.0, 0.48, "ruin_stone"],
		[-489.8, -489.2, -133.0, -126.5, 0.82, "maze_brick"],
		[-434.8, -434.2, -157.0, -148.0, 0.60, "ruin_stone"],
		[-434.8, -434.2, -144.0, -132.0, 0.86, "maze_brick"],
		[-434.8, -434.2, -129.5, -126.5, 0.40, "ruin_stone"],
		[-488.0, -480.0, -143.3, -142.7, 0.62, "maze_brick"],
		[-476.0, -467.0, -143.3, -142.7, 0.76, "ruin_stone"],
		[-458.5, -448.0, -143.3, -142.7, 0.50, "maze_brick"],
		[-444.5, -436.0, -143.3, -142.7, 0.90, "ruin_stone"],
		[-490.0, -480.5, -127.4, -126.8, 0.45, "ruin_stone"],
		[-476.5, -468.5, -127.4, -126.8, 0.64, "maze_brick"],
		[-455.5, -447.5, -127.4, -126.8, 0.52, "ruin_stone"],
		[-446.0, -436.5, -127.4, -126.8, 0.70, "maze_brick"],
	]
	for wd in walls:
		var wx1: float = wd[0]
		var wx2: float = wd[1]
		var wz1: float = wd[2]
		var wz2: float = wd[3]
		var wh: float = wd[4]
		var wm: String = wd[5]
		g.box_b(wm, wx1, wx2, 0.2, 0.2 + wh, wz1, wz2)
		g.box_b("pale_stone", wx1 - 0.03, wx2 + 0.03, 0.2 + wh, 0.2 + wh + 0.08, wz1 - 0.03, wz2 + 0.03)
		w._add_box_collider(Vector3((wx1 + wx2) * 0.5, 0.5 + wh * 0.5, (wz1 + wz2) * 0.5), Vector3(wx2 - wx1, wh + 0.4, wz2 - wz1))
	# 几根较高的断柱，为遗址补上竖向轮廓
	for item: Array in [[-466.0, -146.0, 2.7], [-456.0, -136.0, 3.5], [-446.0, -146.0, 2.1], [-476.0, -127.0, 1.9], [-486.0, -136.0, 2.4]]:
		var ttx: float = item[0]
		var ttz: float = item[1]
		var tth: float = item[2]
		g.cyl("ruin_stone", 0.34, 0.40, tth, Vector3(ttx, 0.45, ttz), 12)
		g.cyl("ruin_stone_dark", 0.37, 0.36, 0.22, Vector3(ttx, 0.45 + tth, ttz), 12)
		g.box("ruin_moss", Vector3(0.5, 0.5, 0.42), Vector3(ttx + 0.12, 0.45 + tth + 0.36, ttz - 0.08), 0.5, 0.25, 0.2)
	# 散落的石构件
	for i in range(10):
		var rx := rng.randf_range(-488.0, -436.0)
		var rz := rng.randf_range(-157.0, -128.0)
		if absf(rx + 462.0) < 5.0:
			continue
		g.box("ruin_stone" if i % 2 == 0 else "marble_white", Vector3(rng.randf_range(0.5, 1.3), rng.randf_range(0.25, 0.5), rng.randf_range(0.4, 0.9)), Vector3(rx, 0.4, rz), rng.randf_range(0.0, PI))
	# 御笔石碑（景石）与说明牌
	_rock(w, -470.5, -119.2, 0.85, "rock")
	g.box("marble_white", Vector3(0.85, 1.25, 0.24), Vector3(-470.5, 1.55, -119.2), 0.0, 0.0, -0.06)
	g.commit(w.props_root, "Hanjingtang", true)
	var fg := Geo.new(w.mats.d)
	_wood_sign(w, fg, -455.5, -117.2, PI, "含经堂遗址", "长春园中心建筑群基址")
	_info_board(w, fg, -478.0, -115.2, PI, "含经堂", "含经堂为长春园中规模最大的建筑群，始建于乾隆十二年（1747）。\n正中为七开间大殿，两侧有配殿、廊庑与庭院。\n今存台基、柱础与残墙，可辨昔日格局。")
	_signpost(w, fg, -462.0, -30.5, 0.0, [["含经堂  90m", 0.0], ["黄花阵  40m", -0.55], ["大水法  105m", 0.75]])
	fg.commit(w.props_root, "HanjingtangSigns", true)
	w._label(w.props_root, "含经堂遗址", Vector3(-470.5, 2.28, -119.0), 0.19, Color(0.62, 0.12, 0.10), "serif_bold", 0.0)
	YmyDistrict.no_tree.append(Rect2(-496.0, -166.0, 68.0, 52.0))
	w._record_building(Rect2(-494.0, -164.0, 64.0, 42.0), Color(0.72, 0.68, 0.60), "含经堂遗址", Color(0.62, 0.58, 0.52))


# ============================================================ 狮子林

static func _build_shizilin(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	var pc := Vector2(-527.0, -6.0)
	var pr := Vector2(14.0, 9.0)
	w.flat_geo.disc("water", pc, pr - Vector2(0.12, 0.12), 0.10, 0.12, 64)
	for i in range(36):
		var a0 := float(i) / 36.0 * TAU
		var a1 := float(i + 1) / 36.0 * TAU
		var am := (a0 + a1) * 0.5
		var p0 := pc + Vector2(cos(a0) * pr.x, sin(a0) * pr.y)
		var p1 := pc + Vector2(cos(a1) * pr.x, sin(a1) * pr.y)
		var dd := p1 - p0
		var ry := atan2(dd.x, dd.y)
		var mid := (p0 + p1) * 0.5 + Vector2(cos(am), sin(am)) * 0.22
		g.box("pale_stone", Vector3(0.62, 0.42, dd.length() + 0.15), Vector3(mid.x, 0.21, mid.y), ry)
		g.box("rock", Vector3(0.50, 0.38, dd.length() + 0.05), Vector3(mid.x, 0.58, mid.y), ry)
	w._water_wall_ellipse(pc, pr + Vector2(0.35, 0.35), 30, 0.0)
	w.map_data["waters"].append({"c": pc, "r": pr, "island": Vector2.ZERO, "name": "shizilin"})
	# 假山群（太湖石意象）
	var rocks: Array = [
		[-541.0, -11.5, 1.25], [-542.6, -9.4, 1.55], [-540.8, -7.6, 2.15], [-538.6, -4.6, 1.35],
		[-539.6, -14.4, 1.15], [-541.8, -13.6, 1.85], [-538.8, -16.4, 1.55], [-536.2, -15.4, 1.0],
		[-533.8, -16.8, 0.9], [-543.2, -18.6, 1.3], [-544.8, -15.0, 0.75], [-536.4, -5.4, 0.85],
		[-546.0, -10.4, 1.05], [-535.2, -19.2, 0.7],
	]
	for rk in rocks:
		_rock(w, rk[0], rk[1], rk[2], "rock" if rng.randf() < 0.7 else "ruin_moss")
	for rk in rocks:
		var sz: float = rk[2]
		if sz >= 1.15:
			w._add_cyl_collider(Vector3(rk[0], sz, rk[1]), sz * 1.2, sz * 2.1)
	# 藏经洞式的石洞拱（两块巨石之间）
	g.blob("rock", Vector3(-537.6, 2.3, -9.6), Vector3(2.2, 0.9, 1.3), 12, 6)
	# 六角/四方亭（绿琉璃攒尖顶）
	Arch.pavilion(g, -505.0, 5.0, 0.16, 2.85, 3.55, 2.45, "cinnabar", "roof_green_glaze", "gold", 1.38, 1.0, false)
	g.box_b("pale_stone", -508.4, -501.6, 0.0, 0.16, 1.6, 8.4)
	g.box_b("curb", -509.0, -501.0, 0.0, 0.10, 1.0, 9.0)
	w._add_cyl_collider(Vector3(-505.0 - 2.85, 1.9, 5.0 - 2.85), 0.32, 3.8)
	w._add_cyl_collider(Vector3(-505.0 + 2.85, 1.9, 5.0 - 2.85), 0.32, 3.8)
	w._add_cyl_collider(Vector3(-505.0 - 2.85, 1.9, 5.0 + 2.85), 0.32, 3.8)
	w._add_cyl_collider(Vector3(-505.0 + 2.85, 1.9, 5.0 + 2.85), 0.32, 3.8)
	# 池中残荷、汀步石
	for i in range(16):
		var a := rng.randf() * TAU
		var f := rng.randf_range(0.55, 0.92)
		var lx := pc.x + cos(a) * pr.x * f
		var lz := pc.y + sin(a) * pr.y * f
		var rr := rng.randf_range(0.28, 0.5)
		g.cyl("lotus_leaf", rr, rr, 0.025, Vector3(lx, 0.105, lz), 9)
		if i % 3 == 0:
			g.sphere("lotus_flower", 0.12, Vector3(lx + 0.08, 0.22, lz), 0.9, 10, 5)
			g.sphere("lotus_center", 0.04, Vector3(lx + 0.08, 0.30, lz), 1.0, 8, 4)
	# 池边石凳与碑刻
	Arch.bench(g, -502.5, -2.2, -PI * 0.5)
	g.commit(w.props_root, "Shizilin", true)
	var fg := Geo.new(w.mats.d)
	_wood_sign(w, fg, -513.4, -24.0, 0.0, "狮子林", "仿苏州狮子林而建")
	_info_board(w, fg, -509.4, 11.4, PI * 0.15, "狮子林", "长春园东北隅的园中之园，仿倪瓒《狮子林图》意境叠石理水。\n池西太湖石假山错落，曲径幽深；东岸方亭临水，绿瓦朱柱。")
	fg.commit(w.props_root, "ShizilinSigns", true)
	YmyDistrict.no_tree.append(Rect2(-549.0, -20.0, 42.0, 22.0))


# ============================================================ 福海 · 蓬岛瑶台

static func _build_fuhai(w: CampusWorld) -> void:
	var c := Vector2(-468.0, 92.0)
	var rr := Vector2(84.0, 58.0)
	var isl := Vector2(22.0, 14.0)
	# 水面与湖心岛
	w.flat_geo.ellipse_ring("water", c, rr, isl, 0.105, 128)
	w.flat_geo.disc("grass", c, isl - Vector2(0.2, 0.2), 0.09, 0.12, 64)
	w.flat_geo.ellipse_ring("curb", c, rr + Vector2(0.45, 0.45), rr - Vector2(0.15, 0.15), 0.17, 128)
	w.flat_geo.ellipse_ring("curb", c, isl + Vector2(0.3, 0.3), isl - Vector2(0.15, 0.15), 0.17, 72)
	w._water_wall_ellipse(c, rr + Vector2(0.15, 0.15), 64, 0.0)
	w.map_data["waters"].append({"c": c, "r": rr, "island": isl, "name": "fuhai"})

	var g := Geo.new(w.mats.d)
	# —— 蓬岛瑶台：湖心岛上的重檐方亭 ——
	Arch.pavilion(g, c.x, c.y, 0.14, 5.2, 4.6, 3.0, "cinnabar", "roof_green_glaze", "gold", 1.65, 1.12, true)
	g.cyl("pale_stone", 7.9, 8.3, 0.18, Vector3(c.x, 0.06, c.y), 8)
	g.cyl("marble_white", 6.9, 7.1, 0.12, Vector3(c.x, 0.22, c.y), 8)
	# 岛南侧临水栏杆
	Arch.balustrade(g, Vector3(c.x - 12.0, 0.16, c.y + 10.2), Vector3(c.x - 3.5, 0.16, c.y + 10.2), "marble_white", 0.86, 2.3)
	Arch.balustrade(g, Vector3(c.x + 3.5, 0.16, c.y + 10.2), Vector3(c.x + 12.0, 0.16, c.y + 10.2), "marble_white", 0.86, 2.3)
	# 岛上叠石
	_rock(w, c.x - 16.0, c.y - 3.0, 1.1, "rock")
	_rock(w, c.x - 14.0, c.y - 6.2, 0.8, "ruin_moss")
	_rock(w, c.x + 15.2, c.y + 3.2, 0.95, "rock")
	_rock(w, c.x + 13.4, c.y - 4.6, 0.65, "rock")
	_rock(w, c.x - 2.2, c.y - 10.6, 0.75, "rock")

	# —— 北岸游船码头 ——
	var dx := c.x
	var deck_z1 := 31.8
	var deck_z2 := 39.2
	g.box_b("wood_boat", dx - 6.0, dx + 6.0, 0.18, 0.36, deck_z1, deck_z2)
	for k in range(6):
		var px := dx - 5.8 + float(k) * 2.3
		g.box("wood_mid", Vector3(0.12, 0.04, deck_z2 - deck_z1 - 0.1), Vector3(px, 0.38, (deck_z1 + deck_z2) * 0.5))
	for sx: float in [-1.0, 1.0]:
		for pz: float in [deck_z1 + 0.25, deck_z2 - 0.25, (deck_z1 + deck_z2) * 0.5]:
			g.cyl("wood_dark", 0.14, 0.16, 1.5, Vector3(dx + sx * 5.85, -0.4, pz), 10)
			g.sphere("wood_dark", 0.17, Vector3(dx + sx * 5.85, 1.12, pz), 1.0, 8, 4)
	# 码头栏杆
	for sx: float in [-1.0, 1.0]:
		g.box("wood_dark", Vector3(0.08, 0.08, deck_z2 - deck_z1), Vector3(dx + sx * 5.8, 1.0, (deck_z1 + deck_z2) * 0.5))
		g.box("wood_dark", Vector3(0.08, 0.64, deck_z2 - deck_z1), Vector3(dx + sx * 5.8, 0.68, (deck_z1 + deck_z2) * 0.5))
		w._add_box_collider(Vector3(dx + sx * 5.8, 0.7, (deck_z1 + deck_z2) * 0.5), Vector3(0.3, 1.4, deck_z2 - deck_z1))
	# 码头入口木牌
	_wood_sign_hint(w, g, dx - 8.4, deck_z1 - 1.4, PI, "福海", "蓬岛瑶台 · 游船码头")
	g.commit(w.props_root, "FuhaiStructures", true)

	# —— 停泊的游船（静态） ——
	var bg := Geo.new(w.mats.d)
	_boat(bg, -458.6, 43.6, 0.55)
	_boat(bg, -478.2, 45.2, -0.42)
	_boat(bg, -447.0, 67.0, 1.15)
	bg.commit(w.props_root, "MooredBoats", true)

	# —— 湖面游船（缓行） ——
	_add_boat_node(w, Vector2(-468.0, 92.0), Vector2(60.0, 38.0), 2.1, 0.6)
	_add_boat_node(w, Vector2(-468.0, 92.0), Vector2(49.0, 31.0), -1.7, 3.4)

	# —— 湖面荷叶（近岸浅水区） ——
	var lg := Geo.new(w.mats.d)
	for i in range(64):
		var a := rng.randf() * TAU
		var f := rng.randf_range(0.88, 0.975)
		var lx := c.x + cos(a) * rr.x * f
		var lz := c.y + sin(a) * rr.y * f
		# 避开北岸码头
		if absf(lx - dx) < 9.0 and lz < 45.0:
			continue
		var pr2 := rng.randf_range(0.34, 0.62)
		lg.cyl("lotus_leaf", pr2, pr2, 0.03, Vector3(lx, 0.115, lz), 10, rng.randf() * TAU)
		if i % 5 == 0:
			lg.sphere("lotus_flower", 0.14, Vector3(lx + 0.1, 0.26, lz), 0.9, 10, 5)
			lg.sphere("lotus_center", 0.05, Vector3(lx + 0.1, 0.35, lz), 1.0, 8, 4)
	lg.commit(w.props_root, "FuhaiLotus", false)

	# 环湖置石
	var rg := Geo.new(w.mats.d)
	for i in range(26):
		var a := float(i) / 26.0 * TAU + 0.12
		var lx := c.x + cos(a) * (rr.x + 1.4)
		var lz := c.y + sin(a) * (rr.y + 1.4)
		if absf(lx - dx) < 11.0 and lz < 44.0:
			continue
		_rock(w, lx, lz, rng.randf_range(0.45, 0.95), "rock" if i % 3 != 0 else "ruin_moss")
	rg.commit(w.props_root, "FuhaiShoreRocks", true)
	# 蓬岛瑶台匾牌（岛上亭前）
	w._add_plaque(w.props_root, "蓬岛瑶台", Vector3(c.x, 6.55, c.y + 7.4), 3.4, 0.86, "plaque_blue", Color(0.96, 0.82, 0.44), 0.52, 0.0)


static func _wood_sign_hint(w: CampusWorld, g: Geo, x: float, z: float, ry: float, title: String, sub: String) -> void:
	g.push_tr(Vector3(x, 0.0, z), ry)
	g.box("wood_dark", Vector3(0.14, 2.3, 0.14), Vector3(-1.15, 1.15, 0.0))
	g.box("wood_dark", Vector3(0.14, 2.3, 0.14), Vector3(1.15, 1.15, 0.0))
	g.box("wood_dark", Vector3(2.8, 0.80, 0.12), Vector3(0.0, 2.1, 0.04))
	g.box("sign_brown", Vector3(2.64, 0.66, 0.05), Vector3(0.0, 2.1, 0.11))
	g.box("roof_slate", Vector3(3.1, 0.08, 0.56), Vector3(0.0, 2.56, 0.02), 0.0, 0.18, 0.0)
	g.pop()
	w._label(w.props_root, title, Vector3(x + sin(ry) * 0.15, 2.15, z + cos(ry) * 0.15), 0.34, Color(0.97, 0.86, 0.58), "serif_bold", ry, 8, Color(0.10, 0.07, 0.04))
	w._label(w.props_root, sub, Vector3(x + sin(ry) * 0.15, 1.72, z + cos(ry) * 0.15), 0.15, Color(0.92, 0.86, 0.70), "sans", ry)
	w._add_box_collider(Vector3(x, 1.2, z), Vector3(2.5, 2.4, 0.35), ry)


static func _boat(g: Geo, x: float, z: float, ry: float) -> void:
	# 画舫式木游船：船头朝本地 +z
	g.push_tr(Vector3(x, 0.0, z), ry)
	g.blob("wood_boat", Vector3(0.0, 0.32, 0.0), Vector3(1.05, 0.46, 3.15), 14, 6)
	g.blob("wood_boat", Vector3(0.0, 0.42, 2.85), Vector3(0.62, 0.36, 0.95), 12, 5)
	g.box("wood_mid", Vector3(1.70, 0.07, 4.6), Vector3(0.0, 0.62, -0.2))
	g.box("wood_dark", Vector3(2.06, 0.10, 4.9), Vector3(0.0, 0.70, -0.2))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.6, 1.3]:
			g.cyl("wood_dark", 0.055, 0.06, 1.85, Vector3(sx * 0.72, 0.66, sz), 8)
	# 船篷
	g.box("boat_canopy", Vector3(2.15, 0.10, 3.2), Vector3(0.0, 2.56, -0.15))
	g.box("boat_canopy", Vector3(2.22, 0.08, 2.3), Vector3(0.0, 2.70, -0.15))
	g.box("wood_dark", Vector3(2.26, 0.09, 0.16), Vector3(0.0, 2.78, -0.15))
	for sx: float in [-1.0, 1.0]:
		g.box("wood_dark", Vector3(0.06, 0.46, 3.2), Vector3(sx * 1.02, 2.36, -0.15))
	# 长凳与灯笼
	g.box("wood_mid", Vector3(1.5, 0.08, 0.34), Vector3(0.0, 0.98, -0.6))
	g.sphere("lantern_red", 0.20, Vector3(0.86, 2.12, 1.55), 1.15, 12, 6)
	g.cyl("gold_soft", 0.03, 0.03, 0.30, Vector3(0.86, 2.42, 1.55), 6)
	g.pop()


static func _add_boat_node(w: CampusWorld, center: Vector2, radii: Vector2, speed: float, ang0: float) -> void:
	var node := Node3D.new()
	node.name = "CruiseBoat"
	var g := Geo.new(w.mats.d)
	_boat(g, 0.0, 0.0, 0.0)
	g.commit(node, "BoatMesh", true)
	w.props_root.add_child(node)
	var ang := ang0
	node.position = Vector3(center.x + cos(ang) * radii.x, 0.12, center.y + sin(ang) * radii.y)
	w.vehicles.append({"node": node, "kind": "orbit", "center": center, "radii": radii, "speed": speed / maxf(radii.x, 1.0), "ang": ang})


# ============================================================ 园内设施：路灯、座椅、垃圾桶、解说牌、游客

static func _build_furniture(w: CampusWorld) -> void:
	var pg := Geo.new(w.mats.d)
	# —— 园灯 ——
	var li := 0
	var x := -238.0
	while x > -512.0:
		var light := li % 3 == 0
		w._lamp(pg, x, -34.4, light)
		w._lamp(pg, x - 11.0, -25.6, false)
		x -= 22.0
		li += 1
	# 南园路
	for lx: float in [-450.0, -410.0, -370.0, -330.0, -290.0, -250.0]:
		w._lamp(pg, lx, 9.0, lx in [-410.0, -330.0, -250.0])
	# 含经堂、狮子林、东门广场
	w._lamp(pg, -480.0, -117.0, true)
	w._lamp(pg, -444.0, -117.0, false)
	w._lamp(pg, -512.6, 7.6, true)
	w._lamp(pg, -500.6, 12.2, false)
	w._lamp(pg, -218.0, -39.6, true)
	w._lamp(pg, -213.4, -20.4, true)
	w._lamp(pg, -308.0, -29.4, true)
	w._lamp(pg, -285.0, -36.6, true)
	w._lamp(pg, -345.0, -29.2, true)
	w._lamp(pg, -331.0, -29.2, false)
	# 福海环湖
	for k in range(10):
		var a := float(k) / 10.0 * TAU + 0.3
		if absf(a - TAU * 0.75) < 0.26:
			continue
		w._lamp(pg, -468.0 + cos(a) * 93.6, 92.0 + sin(a) * 67.2, k % 3 == 0)

	# —— 长椅与垃圾桶 ——
	var bench_spots: Array = [
		[-248.0, -25.2, PI], [-270.0, -34.8, 0.0], [-316.0, -34.8, 0.0], [-356.0, -25.2, PI],
		[-404.0, -25.2, PI], [-452.0, -34.8, 0.0], [-384.0, -38.6, PI], [-500.0, -34.8, 0.0],
		[-320.0, 9.6, PI], [-376.0, 9.6, PI], [-430.0, 0.4, PI], [-492.0, -34.8, 0.0],
		[-478.0, -116.2, 0.0], [-446.0, -116.2, 0.0], [-503.6, 9.4, PI],
		[-436.0, 48.0, PI], [-502.0, 46.0, PI], [-392.0, 90.0, -PI * 0.5], [-468.0, 150.0, 0.0],
	]
	for b in bench_spots:
		Arch.bench(pg, b[0], b[1], b[2])
	for tb in [[-256.0, -35.2], [-300.0, -25.0], [-368.0, -34.8], [-414.0, -25.0], [-460.0, -35.0], [-470.0, 9.6], [-350.0, 9.6], [-475.0, -118.2], [-505.0, 12.6], [-211.0, -44.0], [-215.4, -20.6]]:
		YmyDistrict._trash_bin(pg, tb[0], tb[1], 0.0)

	# —— 指路牌 ——
	_signpost(w, pg, -252.0, -26.0, 0.0, [["大水法  45m", 0.35], ["黄花阵  180m", -0.25], ["福海  230m", 0.9]])
	_signpost(w, pg, -306.0, -35.4, 0.0, [["海晏堂  30m", -0.5], ["大水法", 0.25], ["含经堂  100m", 0.75]])
	_signpost(w, pg, -346.0, -26.2, 0.0, [["方外观  35m", -0.35], ["黄花阵  80m", 0.25]])
	_signpost(w, pg, -420.0, -26.0, 0.0, [["谐奇趣  70m", 0.35], ["福海  90m", -0.45]])
	_signpost(w, pg, -466.0, 2.6, 0.0, [["福海码头  30m", 0.0], ["狮子林  50m", -0.45], ["含经堂  90m", 0.65]])
	_signpost(w, pg, -474.0, 30.0, 0.0, [["游船码头", -0.35], ["环湖路", 0.5]])
	pg.commit(w.props_root, "ParkFurniture", true)

	# —— 解说牌 ——
	var ig := Geo.new(w.mats.d)
	_info_board(w, ig, -300.8, -29.6, PI * 0.5, "大水法 · 远瀛观", "乾隆二十四年（1759）前后建成。\n大水法为大型巴洛克式石龛，前设喷泉；\n北面高台上的远瀛观为主殿，南面观水法为御座。\n1860 年木构焚毁，仅余石构残迹。")
	_info_board(w, ig, -331.6, -30.6, PI * 0.5, "海晏堂 · 十二生肖兽首", "海晏堂建成于乾隆二十五年（1760）前后，\n取“河清海晏”之意。楼前大型水法，\n十二时辰各由对应生肖兽首喷水报时，\n正午十二兽首齐喷，蔚为奇观。")
	_info_board(w, ig, -378.6, -30.4, PI * 0.5, "方外观", "两层西式石楼，仿西洋建筑而建。\n相传为容妃（香妃）礼拜之所。")
	_info_board(w, ig, -487.4, -30.4, PI * 0.5, "谐奇趣", "西洋楼最早建成的一组建筑（1747 年），\n主楼前设叠水池与喷泉，为皇家宴饮赏乐之处。")
	ig.commit(w.props_root, "ParkInfoBoards", true)

	# —— 游客（静态） ——
	var tg := Geo.new(w.mats.d)
	YmyDistrict.person(tg, -296.0, -39.0, 0.0, "cloth_white", "cloth_denim", {"hat": "hat_straw", "bag": true, "bag_mat": "cloth_khaki"})
	YmyDistrict.person(tg, -298.4, -38.6, 0.0, "cloth_pink", "cloth_white", {"long_hair": true, "skirt": true})
	YmyDistrict.person(tg, -292.4, -41.8, 0.25, "cloth_black", "cloth_black", {"bag": true})
	YmyDistrict.person(tg, -303.6, -40.4, -0.6, "cloth_red", "cloth_black", {"long_hair": true, "hat": "hat_white"})
	YmyDistrict.person(tg, -289.4, -50.6, 1.2, "cloth_yellow", "cloth_denim", {"bag": true})
	YmyDistrict.person(tg, -335.4, -41.6, PI, "cloth_white", "cloth_khaki", {"hat": "hat_straw"})
	YmyDistrict.person(tg, -341.2, -42.8, PI - 0.3, "cloth_green", "cloth_black", {"bag": true})
	YmyDistrict.person(tg, -330.6, -44.2, PI + 0.3, "cloth_pink", "cloth_white", {"long_hair": true, "skirt": true})
	YmyDistrict.person(tg, -337.4, -40.6, PI + 0.1, "cloth_navy", "cloth_denim", {"bag": true})
	YmyDistrict.person(tg, -374.2, -56.2, 0.4, "cloth_denim", "cloth_black", {})
	YmyDistrict.person(tg, -379.6, -55.2, -0.3, "cloth_white", "cloth_black", {"long_hair": true, "hat": "hat_white"})
	YmyDistrict.person(tg, -425.4, -41.2, 0.0, "cloth_red", "cloth_khaki", {"hat": "hat_straw"})
	YmyDistrict.person(tg, -428.2, -40.4, 0.2, "cloth_white", "cloth_denim", {"long_hair": true})
	YmyDistrict.person(tg, -423.0, -49.0, 0.4, "cloth_yellow", "cloth_black", {"bag": true})
	YmyDistrict.person(tg, -478.0, 30.6, PI, "cloth_navy", "cloth_khaki", {"hat": "hat_straw"})
	YmyDistrict.person(tg, -480.4, 30.2, PI + 0.2, "cloth_pink", "cloth_white", {"long_hair": true, "skirt": true})
	YmyDistrict.person(tg, -458.4, 32.6, PI * 0.5, "cloth_green", "cloth_black", {"bag": true})
	YmyDistrict.person(tg, -505.8, 9.4, PI + 0.5, "cloth_white", "cloth_denim", {"hat": "hat_straw"})
	YmyDistrict.person(tg, -466.4, -114.2, 0.2, "cloth_red", "cloth_black", {"long_hair": true})
	YmyDistrict.person(tg, -488.0, -55.4, 0.3, "cloth_denim", "cloth_black", {"bag": true})
	tg.commit(w.props_root, "ParkPeople", true)

	# —— 行走中的游客 ——
	YmyDistrict.add_walker(w, -240.0, -30.0, -300.0, -30.0, "cloth_white", "cloth_denim", 0.95, {"hat": "hat_straw", "bag": true})
	YmyDistrict.add_walker(w, -308.0, -25.4, -400.0, -25.4, "cloth_red", "cloth_black", 0.9, {"long_hair": true})
	YmyDistrict.add_walker(w, -410.0, -30.8, -320.0, -30.8, "cloth_navy", "cloth_khaki", 1.0, {"bag": true})
	YmyDistrict.add_walker(w, -338.0, -30.2, -338.0, -44.0, "cloth_yellow", "cloth_black", 0.8, {})
	YmyDistrict.add_walker(w, -466.0, -28.0, -466.0, -110.0, "cloth_green", "cloth_black", 1.05, {"hat": "hat_white"})
	YmyDistrict.add_walker(w, -470.0, 12.0, -470.0, 30.0, "cloth_pink", "cloth_white", 0.85, {"long_hair": true, "skirt": true})
	YmyDistrict.add_walker(w, -360.0, 5.0, -450.0, 5.0, "cloth_denim", "cloth_black", 1.0, {"bag": true})
	YmyDistrict.add_walker(w, -500.0, 5.2, -448.0, 5.2, "cloth_white", "cloth_black", 0.95, {"hat": "hat_straw"})