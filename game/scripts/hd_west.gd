class_name HdWest
extends RefCounted
## 颐和园全园：东宫门—仁寿殿宫廷区、昆明湖、南湖岛与十七孔桥、万寿山与佛香阁、长廊、清晏舫、铜牛、后山景区。

const LAKE_C := Vector2(-792.0, 128.0)
const LAKE_R := Vector2(120.0, 82.0)
const ISLAND_R := Vector2(16.0, 11.0)
const HILL_C := Vector2(-792.0, -14.0)
const HILL_R := Vector2(92.0, 30.0)
const HILL_H := 24.0


static func z_edge(x: float) -> float:
	var t := clampf((x - LAKE_C.x) / LAKE_R.x, -1.0, 1.0)
	return LAKE_C.y - LAKE_R.y * sqrt(maxf(0.0, 1.0 - t * t))


static func hill_y(x: float, z: float) -> float:
	var k := 1.0 - pow((x - HILL_C.x) / HILL_R.x, 2.0) - pow((z - HILL_C.y) / HILL_R.y, 2.0)
	if k <= 0.0:
		return 0.0
	return HILL_H * sqrt(k)


static func build(w: CampusWorld) -> void:
	_build_walls(w)
	_build_east_gate(w)
	_build_courtyard(w)
	_build_paths(w)
	_build_lake(w)
	_build_corridor(w)
	_build_wanshoushan(w)
	_build_lakeside_props(w)
	_build_boats(w)
	_plant_trees(w)
	_build_people(w)


# ============================================================ 宫墙

static func _wall_geo(g: Geo, x1: float, x2: float, z1: float, z2: float) -> void:
	g.box_b("main_stone", x1 - 0.22, x2 + 0.22, 0.0, 1.15, z1 - 0.22, z2 + 0.22)
	g.box_b("wall_red", x1, x2, 1.15, 4.45, z1, z2)
	g.box_b("pale_stone", x1 - 0.10, x2 + 0.10, 4.32, 4.52, z1 - 0.10, z2 + 0.10)
	g.box_b("roof_tile_gray", x1 - 0.58, x2 + 0.58, 4.52, 4.82, z1 - 0.58, z2 + 0.58)
	g.box_b("roof_tile_dark", x1 - 0.14, x2 + 0.14, 4.82, 5.02, z1 - 0.14, z2 + 0.14)


static func _wall_col(w: CampusWorld, x1: float, x2: float, z1: float, z2: float) -> void:
	w._add_box_collider(Vector3((x1 + x2) * 0.5, 2.4, (z1 + z2) * 0.5), Vector3(x2 - x1, 4.8, z2 - z1))


static func _build_walls(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	# 北墙 z=-168
	_wall_geo(g, -960.6, -603.4, -168.6, -167.4)
	_wall_col(w, -960.6, -603.4, -168.6, -167.4)
	# 南墙 z=268
	_wall_geo(g, -960.6, -603.4, 267.4, 268.6)
	_wall_col(w, -960.6, -603.4, 267.4, 268.6)
	# 西墙 x=-960
	_wall_geo(g, -960.6, -959.4, -167.4, 267.4)
	_wall_col(w, -960.6, -959.4, -167.4, 267.4)
	# 东墙 x=-604（东宫门开口 z 28..52）
	_wall_geo(g, -604.6, -603.4, -167.4, 28.0)
	_wall_col(w, -604.6, -603.4, -167.4, 28.0)
	_wall_geo(g, -604.6, -603.4, 52.0, 267.4)
	_wall_col(w, -604.6, -603.4, 52.0, 267.4)
	# 角墩
	for c in [[-960.0, -168.0], [-604.0, -168.0], [-960.0, 268.0], [-604.0, 268.0]]:
		var cxp: float = c[0]
		var czp: float = c[1]
		g.box_b("red_brick", cxp - 1.1, cxp + 1.1, 0.0, 5.2, czp - 1.1, czp + 1.1)
		g.box_b("pale_stone", cxp - 1.25, cxp + 1.25, 5.1, 5.4, czp - 1.25, czp + 1.25)
		g.box_b("roof_tile_gray", cxp - 1.55, cxp + 1.55, 5.4, 5.78, czp - 1.55, czp + 1.55)
		g.box_b("roof_tile_dark", cxp - 1.6, cxp + 1.6, 5.78, 6.0, czp - 0.22, czp + 0.22)
		w._add_box_collider(Vector3(cxp, 2.8, czp), Vector3(2.5, 5.6, 2.5))
	# 墙面壁柱
	var px := -940.0
	while px < -610.0:
		for pz: float in [-168.0, 268.0]:
			g.box_b("red_brick", px - 0.7, px + 0.7, 0.0, 5.0, pz - 0.75, pz + 0.75)
			g.box_b("pale_stone", px - 0.85, px + 0.85, 4.9, 5.2, pz - 0.9, pz + 0.9)
		px += 30.0
	var pz2 := -140.0
	while pz2 < 260.0:
		if absf(pz2 - 40.0) > 18.0:
			for px2: float in [-960.0, -604.0]:
				g.box_b("red_brick", px2 - 0.75, px2 + 0.75, 0.0, 5.0, pz2 - 0.7, pz2 + 0.7)
				g.box_b("pale_stone", px2 - 0.9, px2 + 0.9, 4.9, 5.2, pz2 - 0.85, pz2 + 0.85)
		pz2 += 30.0
	g.commit(w.props_root, "SummerPalaceWalls", true)


# ============================================================ 东宫门

static func _build_east_gate(w: CampusWorld) -> void:
	var root := w._new_root("SummerPalaceEastGate", Vector3(-604.0, 0.0, 40.0))
	root.rotation.y = PI * 0.5
	var g := Geo.new(w.mats.d)
	# 台基与御路踏跺
	g.box_b("main_stone", -12.2, 12.2, 0.0, 0.36, -3.2, 3.4)
	g.box_b("pale_stone", -11.8, 11.8, 0.36, 0.56, -2.8, 3.0)
	g.box_b("pale_stone", -5.0, 5.0, 0.0, 0.40, 3.0, 4.4)
	g.box_b("pale_stone", -5.4, 5.4, 0.0, 0.27, 4.4, 5.6)
	g.box_b("pale_stone", -5.8, 5.8, 0.0, 0.14, 5.6, 6.6)
	# 中央御路石雕丹陛
	g.box_b("marble_white", -1.6, 1.6, 0.0, 0.43, 3.0, 6.9)
	g.box_b("gold_soft", -1.15, 1.15, 0.43, 0.46, 3.4, 6.5)
	g.box_b("pale_stone", -5.0, 5.0, 0.0, 0.38, -4.2, -3.0)
	# 两翼宫墙
	for side: float in [-1.0, 1.0]:
		var a := side * 5.7
		var b := side * 12.2
		var xlo := minf(a, b)
		var xhi := maxf(a, b)
		g.box_b("wall_red", xlo, xhi, 0.56, 5.15, -1.75, 1.75)
		g.box_b("pale_stone", xlo - 0.05, xhi + 0.05, 5.02, 5.26, -1.88, 1.88)
		g.box_b("roof_tile_gray", xlo - 0.25, xhi + 0.25, 5.26, 5.62, -2.2, 2.2)
		g.box_b("roof_tile_dark", xlo - 0.05, xhi + 0.05, 5.62, 5.85, -0.3, 0.3)
		# 徽砖纹饰
		for k in range(3):
			var dx := side * (7.1 + float(k) * 1.7)
			g.box_b("pale_stone", dx - 0.62, dx + 0.62, 1.5, 4.4, 1.76, 1.86)
			g.box_b("pale_stone", dx - 0.62, dx + 0.62, 1.5, 4.4, -1.86, -1.76)
	# 两侧次间槛墙与槛窗
	for side2: float in [-1.0, 1.0]:
		var x0 := minf(side2 * 2.55, side2 * 5.65)
		var x1 := maxf(side2 * 2.55, side2 * 5.65)
		g.box_b("wall_red", x0, x1, 0.56, 2.2, -0.85, 0.85)
		g.box_b("wood_dark", x0 + 0.15, x1 - 0.15, 2.2, 4.75, -0.72, 0.72)
		for wz: float in [-0.74, 0.74]:
			g.box_b("glass_warm", x0 + 0.35, x1 - 0.35, 2.3, 4.55, wz - 0.03, wz + 0.03)
			for k in range(1, 4):
				var lx := lerpf(x0 + 0.35, x1 - 0.35, float(k) / 4.0)
				g.box_b("wood_dark", lx - 0.04, lx + 0.04, 2.3, 4.55, wz - 0.05, wz + 0.05)
			for k in range(1, 4):
				var ly := lerpf(2.3, 4.55, float(k) / 4.0)
				g.box_b("wood_dark", x0 + 0.35, x1 - 0.35, ly - 0.04, ly + 0.04, wz - 0.05, wz + 0.05)
	# 明间四柱（朱漆大柱）
	for cx: float in [-2.55, 2.55]:
		for cz: float in [-1.55, 1.55]:
			g.cyl("pale_stone", 0.62, 0.68, 0.40, Vector3(cx, 0.56, cz), 16)
			g.cyl("cinnabar", 0.44, 0.50, 4.55, Vector3(cx, 0.96, cz), 16)
	# 次间柱
	for cx2: float in [-5.65, 5.65]:
		for cz2: float in [-1.55, 1.55]:
			g.cyl("pale_stone", 0.56, 0.62, 0.36, Vector3(cx2, 0.56, cz2), 14)
			g.cyl("cinnabar", 0.40, 0.46, 4.55, Vector3(cx2, 0.92, cz2), 14)
	# 额枋、彩画与斗拱
	g.box_b("beam_painted", -6.1, 6.1, 5.12, 5.62, 1.60, 1.82)
	g.box_b("beam_painted", -6.1, 6.1, 5.12, 5.62, -1.82, -1.60)
	g.box_b("cinnabar", -6.2, 6.2, 5.58, 5.86, 1.52, 1.88)
	g.box_b("cinnabar", -6.2, 6.2, 5.58, 5.86, -1.88, -1.52)
	for i in range(13):
		var bx := -5.8 + float(i) * 0.966
		g.box_b("gold_soft", bx - 0.22, bx + 0.22, 5.86, 6.12, 1.55, 1.78)
		g.box_b("gold_soft", bx - 0.22, bx + 0.22, 5.86, 6.12, -1.78, -1.55)
	g.box_b("beam_painted", -6.0, -5.65, 5.12, 5.86, -1.70, 1.70)
	g.box_b("beam_painted", 5.65, 6.0, 5.12, 5.86, -1.70, 1.70)
	# 铜钉朱门由 auto_gates.gd 安装。
	# 匾额“颐和园”（蓝底金字，面向园外东侧与园内西侧）
	w._add_plaque(root, "颐和园", Vector3(0.0, 5.58, 1.95), 4.4, 1.28, "plaque_blue", Color(0.96, 0.82, 0.42), 0.95, 0.0, "gold_soft")
	w._add_plaque(root, "颐和园", Vector3(0.0, 5.58, -1.95), 4.4, 1.28, "plaque_blue", Color(0.96, 0.82, 0.42), 0.95, PI, "gold_soft")
	# 歇山灰瓦屋顶
	Arch.roof(g, 25.2, 8.6, 6.12, 9.55, "roof_tile_gray", "wall_red", 1.25, 0.30, true)
	g.box_b("roof_tile_dark", -12.4, 12.4, 9.48, 9.86, -0.2, 0.2)
	for side4: float in [-1.0, 1.0]:
		g.box_b("roof_tile_dark", side4 * 12.2 - 0.26, side4 * 12.2 + 0.26, 9.86, 10.65, -0.28, 0.28)
		g.sphere("gold_soft", 0.20, Vector3(side4 * 12.2, 10.72, 0.0), 1.0, 10, 5)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			g.cyl_between("roof_tile_dark", Vector3(sx * 3.7, 9.45, sz * 0.2), Vector3(sx * 13.1, 6.28, sz * 4.95), 0.15, 6)
	# 檐下宫灯
	for lx: float in [-4.2, 4.2]:
		for lz: float in [-2.25, 2.25]:
			g.cyl("wood_dark", 0.02, 0.02, 0.55, Vector3(lx, 5.55, lz), 6)
			g.sphere("lantern_red", 0.46, Vector3(lx, 5.15, lz), 1.18, 14, 7)
			g.cyl("gold_soft", 0.16, 0.20, 0.10, Vector3(lx, 5.66, lz), 10)
			g.cyl("gold_soft", 0.03, 0.06, 0.36, Vector3(lx, 4.48, lz), 6)
	# 两侧灯柱
	for sz2: float in [-2.3, 2.3]:
		for sx2: float in [-9.0, 9.0]:
			g.box_b("pale_stone", sx2 - 0.35, sx2 + 0.35, 0.45, 0.95, sz2 - 0.35, sz2 + 0.35)
			g.cyl("metal_lamp", 0.07, 0.10, 3.6, Vector3(sx2, 0.95, sz2), 10)
			g.sphere("lamp_glass", 0.34, Vector3(sx2, 4.72, sz2), 1.1, 12, 6)
	g.commit(root, "SummerPalaceGateMesh", true)
	# 门内匾额外框等细节留给碰撞
	var rp := Vector3(-604.0, 0.0, 40.0)
	for side5: float in [-1.0, 1.0]:
		w._add_box_collider(rp + Basis(Vector3.UP, PI * 0.5) * Vector3(side5 * 7.3, 2.7, 0.0), Vector3(9.8, 5.4, 3.8), PI * 0.5)
		for cz3: float in [-1.55, 1.55]:
			w._add_cyl_collider(rp + Basis(Vector3.UP, PI * 0.5) * Vector3(side5 * 2.55, 2.6, cz3), 0.6, 5.6)
	# 台基由 auto_gates.gd 的缓坡碰撞覆盖，避免御路末端的垂直碰撞。
	# 铜狮一对（面朝东，镇守宫门）
	var lg := Geo.new(w.mats.d)
	YmyDistrict._lion(lg, -599.0, 34.4, PI * 0.5, 1.42)
	YmyDistrict._lion(lg, -599.0, 45.6, PI * 0.5, 1.42)
	lg.commit(w.props_root, "SummerPalaceLions", true)
	w._add_box_collider(Vector3(-599.0, 1.3, 34.4), Vector3(1.5, 2.6, 1.4))
	w._add_box_collider(Vector3(-599.0, 1.3, 45.6), Vector3(1.5, 2.6, 1.4))
	# 宫门外服务设施：售票处、游客中心、导览牌
	var kg := Geo.new(w.mats.d)
	YmyPark._kiosk(w, kg, Vector3(-598.4, 0.0, 60.2), PI * 0.5, "售票处", "颐和园门票 · 联票")
	YmyPark._kiosk(w, kg, Vector3(-598.4, 0.0, 17.4), PI * 0.5, "游客中心", "咨询 · 寄存 · 讲解服务")
	YmyPark._info_board(w, kg, -598.6, 52.4, PI * 0.5, "颐和园", "颐和园是中国现存规模最大、保存最完整的皇家园林，1998 年列入《世界遗产名录》。全园以昆明湖、万寿山为基址，占地约 3 平方公里。")
	kg.commit(w.props_root, "SummerPalaceOuterKiosks", true)


# ============================================================ 仁寿殿宫廷区

static func _build_courtyard(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	# —— 仁寿门（第二道门，x=-632，面向东）——
	for side: float in [-1.0, 1.0]:
		var z0 := 40.0 + side * 4.75
		var z1 := 40.0 + side * 11.0
		var zlo := minf(z0, z1)
		var zhi := maxf(z0, z1)
		g.box_b("wall_red", -632.8, -631.2, 0.0, 4.75, zlo, zhi)
		g.box_b("roof_tile_gray", -633.25, -630.75, 4.75, 5.06, zlo - 0.25, zhi + 0.25)
		g.box_b("roof_tile_dark", -632.3, -631.7, 5.06, 5.26, zlo, zhi)
		w._add_box_collider(Vector3(-632.0, 2.45, (zlo + zhi) * 0.5), Vector3(1.7, 4.9, zhi - zlo))
		for zc: float in [40.0 + side * 4.35, 40.0 + side * 5.15]:
			g.cyl("pale_stone", 0.50, 0.56, 0.36, Vector3(-632.0, 0.0, zc), 14)
			g.cyl("cinnabar", 0.34, 0.40, 4.35, Vector3(-632.0, 0.36, zc), 14)
	g.box_b("beam_painted", -632.9, -631.1, 4.55, 5.18, 33.6, 46.4)
	g.box_b("cinnabar", -632.8, -631.2, 5.18, 5.55, 33.2, 46.8)
	g.push_tr(Vector3(-632.0, 0.0, 40.0), 0.0)
	Arch.roof(g, 4.8, 21.0, 5.55, 7.35, "roof_tile_gray", "wall_red", 0.85, 0.22, false)
	g.pop()
	# 门扇半开
	for side2: float in [-1.0, 1.0]:
		g.push_tr(Vector3(-631.5, 0.0, 40.0 + side2 * 3.7), side2 * 0.9)
		g.box_b("cinnabar", -0.06, 0.06, 0.2, 4.25, -1.5 if side2 > 0 else 0.0, 0.0 if side2 > 0 else 1.5)
		g.pop()
	w._add_plaque(w.props_root, "仁寿门", Vector3(-630.65, 5.05, 40.0), 3.2, 0.86, "plaque_blue", Color(0.96, 0.82, 0.42), 0.55, PI * 0.5, "gold_soft")

	# —— 仁寿殿月台 ——
	g.box_b("main_stone", -812.0, -772.0, 0.0, 1.85, 17.0, 39.0)
	g.box_b("pale_stone", -810.0, -774.0, 1.85, 2.20, 18.0, 38.0)
	# 月台前御路踏跺（南侧）
	for i in range(4):
		g.box_b("pale_stone", -800.0 + float(i) * 0.0, -784.0, 0.0, 2.0 - float(i) * 0.5, 39.0 + float(i) * 1.0, 40.0 + float(i) * 1.0)
	g.box_b("marble_white", -795.4, -788.6, 0.0, 2.02, 39.0, 43.4)
	# 月台栏板望柱（南侧，中间留踏跺口）
	for seg in [[-810.0, -800.0], [-784.0, -774.0]]:
		var xa: float = seg[0]
		var xb: float = seg[1]
		g.box_b("pale_stone", xa, xb, 2.20, 2.72, 37.65, 37.95)
		var n := int((xb - xa) / 2.2)
		for k in range(n + 1):
			var qx := lerpf(xa, xb, float(k) / float(maxi(n, 1)))
			g.box("pale_stone", Vector3(0.24, 1.05, 0.24), Vector3(qx, 2.72, 37.8))
			g.sphere("pale_stone", 0.15, Vector3(qx, 3.30, 37.8), 1.0, 8, 4)
	# 东西两侧栏板
	for sx: float in [-810.0, -774.0]:
		g.box_b("pale_stone", sx - 0.16, sx + 0.16, 2.20, 2.72, 18.2, 37.8)
		var n2 := 9
		for k in range(n2 + 1):
			var qz := lerpf(18.2, 37.8, float(k) / float(n2))
			g.box("pale_stone", Vector3(0.22, 1.0, 0.22), Vector3(sx, 2.70, qz))
	# —— 仁寿殿主体 ——
	g.box_b("wall_red", -806.0, -778.0, 2.20, 11.8, 22.0, 36.0)
	g.box_b("pale_stone", -806.3, -777.7, 2.20, 2.9, 21.7, 36.3)
	g.box_b("cream_stone", -806.2, -777.8, 11.55, 12.05, 21.8, 36.2)
	# 前檐八柱
	for i in range(9):
		var cx := -805.0 + float(i) * 3.25
		g.cyl("pale_stone", 0.52, 0.58, 0.42, Vector3(cx, 2.20, 37.0), 14)
		g.cyl("cinnabar", 0.33, 0.38, 9.2, Vector3(cx, 2.62, 37.0), 14)
		if i < 8:
			# 隔扇门窗
			g.box_b("wood_dark", cx + 0.45, cx + 2.75, 2.65, 8.9, 36.06, 36.26)
			g.box_b("glass_warm", cx + 0.72, cx + 2.48, 4.7, 8.5, 36.26, 36.30)
			g.box_b("wood_dark", cx + 1.52, cx + 1.68, 4.6, 8.6, 36.28, 36.34)
			g.box_b("wood_dark", cx + 1.58, cx + 1.62, 2.7, 8.8, 36.27, 36.33)
	# 前檐额枋
	g.box_b("beam_painted", -806.0, -778.0, 10.9, 11.55, 36.75, 37.25)
	g.box_b("gold_soft", -806.0, -778.0, 10.78, 10.86, 37.26, 37.30)
	# 匾额
	w._add_plaque(w.props_root, "仁寿殿", Vector3(-792.0, 12.6, 37.35), 3.8, 1.0, "plaque_blue", Color(0.96, 0.82, 0.42), 0.72, 0.0, "gold_soft")
	# 殿顶（黄琉璃瓦歇山）
	g.push_tr(Vector3(-792.0, 0.0, 29.0), 0.0)
	Arch.roof(g, 33.6, 21.0, 12.15, 16.4, "roof_gold_glaze", "wall_red", 1.55, 0.34, true)
	g.box_b("roof_gold_glaze", -15.6, 15.6, 16.3, 16.72, -0.24, 0.24)
	for side3: float in [-1.0, 1.0]:
		g.box_b("roof_gold_glaze", side3 * 15.3 - 0.32, side3 * 15.3 + 0.32, 16.72, 17.55, -0.3, 0.3)
		g.sphere("gold_soft", 0.26, Vector3(side3 * 15.3, 17.66, 0.0), 1.0, 10, 5)
	g.pop()
	g.commit(w.props_root, "RenshouHall", true)
	# 碰撞
	w._add_box_collider(Vector3(-792.0, 1.1, 28.0), Vector3(40.0, 2.2, 22.0))
	w._add_box_collider(Vector3(-792.0, 7.0, 29.0), Vector3(28.0, 9.6, 14.0))

	# —— 南北配殿 ——
	var pg := Geo.new(w.mats.d)
	for zc: float in [8.0, 72.0]:
		pg.box_b("pale_stone", -661.0, -641.0, 0.0, 0.6, zc - 7.0, zc + 7.0)
		pg.box_b("wall_red", -659.5, -643.5, 0.6, 5.6, zc - 5.6, zc + 5.6)
		for i in range(6):
			var px := -658.8 + float(i) * 2.64
			pg.cyl("cinnabar", 0.24, 0.28, 4.7, Vector3(px, 0.6, zc + 5.95), 12)
			pg.box_b("glass_warm", px + 0.45, px + 2.2, 1.8, 4.6, zc + 5.62, zc + 5.68)
		pg.box_b("beam_painted", -659.6, -643.4, 5.1, 5.62, zc + 5.7, zc + 6.2)
		pg.push_tr(Vector3(-651.5, 0.0, zc), 0.0)
		Arch.roof(pg, 19.6, 13.8, 5.75, 8.35, "roof_gold_glaze", "wall_red", 0.95, 0.24, true)
		pg.pop()
		w._add_box_collider(Vector3(-651.5, 3.0, zc), Vector3(19.0, 6.0, 15.0))
	# 铜鼎（香炉）一对
	for dz2: float in [27.0, 53.0]:
		var bx := -630.0
		pg.box_b("pale_stone", bx - 0.85, bx + 0.85, 0.0, 0.55, dz2 - 0.85, dz2 + 0.85)
		pg.cyl("bronze", 0.62, 0.78, 1.15, Vector3(bx, 0.55, dz2), 16)
		pg.cyl("bronze", 0.72, 0.68, 0.22, Vector3(bx, 1.70, dz2), 16)
		pg.cyl("bronze", 0.30, 0.55, 0.55, Vector3(bx, 1.92, dz2), 14)
		pg.sphere("bronze", 0.22, Vector3(bx, 2.58, dz2), 1.2, 12, 6)
		for hx: float in [-0.82, 0.82]:
			pg.torus("bronze", 0.20, 0.05, Vector3(bx + hx, 1.45, dz2), Basis(Vector3(1, 0, 0), PI * 0.5), 12, 6)
		w._add_cyl_collider(Vector3(bx, 1.4, dz2), 0.9, 2.8)
	# 庭院太湖石与古柏树池
	YmyPark._rock(w, -614.0, 60.0, 2.6, "lake_rock")
	YmyPark._rock(w, -612.5, 9.5, 2.0, "lake_rock")
	w._add_cyl_collider(Vector3(-614.0, 1.3, 60.0), 1.7, 2.6)
	w._add_cyl_collider(Vector3(-612.5, 1.0, 9.5), 1.3, 2.0)
	# 庭院御路甬道与路灯
	for lx: float in [-620.0, -608.0]:
		YmyDistrict._street_light(w, lx, 20.0)
		YmyDistrict._street_light(w, lx, 34.0)
		YmyDistrict._street_light(w, lx, 46.0)
		YmyDistrict._street_light(w, lx, 60.0)
	pg.commit(w.props_root, "RenshouCourtyard", true)


# ============================================================ 园内道路

static func _build_paths(w: CampusWorld) -> void:
	# 东宫门内宫廷前庭与甬道
	w._add_path(-640.0, -604.0, 22.0, 58.0, "plaza_light")
	w._add_path(-640.0, -632.0, 36.0, 44.0, "path_light")
	# 仁寿殿南、北侧绕行路
	w._add_path(-672.0, -636.0, 12.0, 19.0, "path_light")
	w._add_path(-672.0, -636.0, 61.0, 68.0, "path_light")
	w._add_path(-672.0, -668.0, 12.0, 68.0, "path_light")
	# 宫廷区 → 昆明湖东岸
	w._add_path(-652.0, -644.0, 68.0, 84.0, "path_light")
	w._add_path(-670.0, -644.0, 80.0, 86.0, "path_light")
	w._add_path(-668.0, -660.0, 84.0, 214.0, "path_light")
	# 东岸 → 十七孔桥桥头广场 → 南堤
	w._add_path(-694.0, -662.0, 162.0, 174.0, "plaza_light")
	w._add_path(-694.0, -686.0, 174.0, 216.0, "path_light")
	# 长廊东端 ↔ 东岸
	w._add_path(-710.0, -668.0, 60.0, 68.0, "path_light")
	# 南堤与西堤
	w._add_path(-902.0, -692.0, 214.0, 222.0, "path_light")
	w._add_path(-908.0, -900.0, 66.0, 216.0, "path_light")
	w._add_path(-900.0, -880.0, 66.0, 74.0, "path_light")
	# 石舫连接
	w._add_path(-900.0, -882.0, 62.0, 72.0, "plaza_light")
	# 后山与后溪河一带
	w._add_path(-930.0, -920.0, -150.0, 66.0, "path_light")
	w._add_path(-930.0, -714.0, -150.0, -142.0, "path_light")
	w._add_path(-722.0, -714.0, -150.0, -44.0, "path_light")
	w._add_path(-798.0, -786.0, -144.0, -101.0, "path_light")
	w._add_path(-798.0, -786.0, -61.0, -45.0, "path_light")
	w._add_path(-880.0, -760.0, -96.0, -88.0, "path_light")
	w._add_path(-826.0, -800.0, -96.0, -90.0, "path_light")
	w._add_path(-780.0, -754.0, -96.0, -90.0, "path_light")
	# 西侧游园小径（通往石舫、水面西岸）
	w._add_path(-920.0, -912.0, 74.0, 86.0, "path_light")
	w._add_path(-910.0, -902.0, 58.0, 72.0, "path_light")


# ============================================================ 昆明湖 · 南湖岛 · 十七孔桥 · 清晏舫 · 铜牛

static func _build_lake(w: CampusWorld) -> void:
	var c := LAKE_C
	var r := LAKE_R
	var ir := ISLAND_R
	# 湖面（环形，中央为南湖岛）
	w.flat_geo.ellipse_ring("water", c, r, ir, 0.105, 160)
	# 石砌岸线、草坡
	w.flat_geo.ellipse_ring("curb", c, r + Vector2(1.0, 0.9), r, 0.165, 140)
	w.flat_geo.ellipse_ring("grass", c, r + Vector2(4.6, 3.8), r + Vector2(1.0, 0.9), 0.076, 130)
	w.map_data["waters"].append({"c": c, "r": r, "island": ir, "name": "kunming_lake"})
	# 外岸碰撞（十七孔桥桥头开口）
	HdUtil.ellipse_wall_gap(w, c, r + Vector2(0.3, 0.3), 104, [[0.505, 0.062]])
	# 南湖岛岸线与草地
	w.flat_geo.disc("grass", c, ir, 0.40, 0.34, 56)
	w.flat_geo.ellipse_ring("main_stone", c, ir + Vector2(0.55, 0.48), ir, 0.445, 56)
	# 岛岸碰撞（桥头开口，角度约 0.664）
	HdUtil.ellipse_wall_gap(w, c, ir + Vector2(0.3, 0.26), 56, [[0.664, 0.24]])
	# 岸线点石
	var rg := Geo.new(w.mats.d)
	for i in range(26):
		var a := float(i) / 26.0 * TAU + 0.12
		if absf(angle_difference(a, 0.505)) < 0.09:
			continue
		var px := c.x + cos(a) * (r.x + 1.25)
		var pz := c.y + sin(a) * (r.y + 1.1)
		if cos(a) > 0.1 and sin(a) < -0.1 and pz < z_edge(px) + 1.5:
			continue
		YmyPark._rock(w, px, pz, 0.75 + 0.55 * absf(sin(float(i) * 1.7)), "lake_rock")
	# —— 十七孔桥 ——
	var A := Vector2(-779.0, 135.0)
	var B := Vector2(-686.0, 168.0)
	var dirv := (B - A).normalized()
	var L := (B - A).length()
	var yaw := atan2(dirv.x, dirv.y)
	var bg := Geo.new(w.mats.d)
	bg.push_tr(Vector3(A.x, 0.0, A.y), yaw)
	var y_end := 0.28
	var rise := 2.0
	var segs := 40
	var seg_len := L / float(segs)
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var y0 := y_end + rise * sin(PI * t0)
		var y1 := y_end + rise * sin(PI * t1)
		var ym := (y0 + y1) * 0.5
		var zc := (float(i) + 0.5) * seg_len
		var sl := sqrt(seg_len * seg_len + (y1 - y0) * (y1 - y0)) + 0.06
		var rx := -atan2(y1 - y0, seg_len)
		# 桥面板
		bg.box("pale_stone", Vector3(3.8, 0.26, sl), Vector3(0.0, ym - 0.13, zc), 0.0, rx, 0.0)
		# 两侧栏板 + 望柱
		for sx: float in [-1.0, 1.0]:
			bg.box("main_stone", Vector3(0.24, 0.72, sl), Vector3(sx * 1.70, ym + 0.30, zc), 0.0, rx, 0.0)
			bg.box("pale_stone", Vector3(0.34, 0.14, sl), Vector3(sx * 1.70, ym + 0.72, zc), 0.0, rx, 0.0)
			if i % 2 == 0:
				bg.box("pale_stone", Vector3(0.34, 1.02, 0.34), Vector3(sx * 1.70, ym + 0.38, zc))
				bg.sphere("pale_stone", 0.17, Vector3(sx * 1.70, ym + 0.98, zc), 1.0, 8, 4)
	# 17 个石拱券（半环随桥面起伏）
	var span := L / 17.0
	for i in range(17):
		var tc := (float(i) + 0.5) / 17.0
		var zd := tc * L
		var yd := y_end + rise * sin(PI * tc)
		var R := clampf((yd - 0.25) * 0.80, 0.42, 1.82)
		var cy := yd - 0.35 - R
		bg.torus("pale_stone", R, 0.30, Vector3(0.0, cy, zd), Basis(Vector3(0, 0, 1), PI * 0.5), 22, 8)
	# 分水尖桥墩
	for i in range(1, 17):
		var zp := float(i) * span
		var yd2 := y_end + rise * sin(PI * float(i) / 17.0)
		var bh := maxf(0.5, yd2 - 0.25)
		bg.box("main_stone", Vector3(3.0, bh, 1.15), Vector3(0.0, bh * 0.5, zp))
		bg.box("pale_stone", Vector3(1.1, bh * 0.8, 1.8), Vector3(0.0, bh * 0.5 - 0.1, zp))
	# 两端桥台
	bg.box("main_stone", Vector3(4.2, 0.36, 2.2), Vector3(0.0, 0.10, -0.9))
	bg.box("main_stone", Vector3(4.2, 0.36, 2.2), Vector3(0.0, 0.10, L + 0.9))
	bg.pop()
	bg.commit(w.props_root, "SeventeenArchBridge", true)
	# 桥面碰撞体（每两段合一）+ 栏板碰撞 + 引桥坡道
	var bA := Basis(Vector3.UP, yaw)
	var base_p := Vector3(A.x, 0.0, A.y)
	for i in range(0, segs, 2):
		var t_a := float(i) / float(segs)
		var t_b := float(i + 2) / float(segs)
		var y_a := y_end + rise * sin(PI * t_a)
		var y_b := y_end + rise * sin(PI * t_b)
		var z_mid := (float(i) + 1.0) * seg_len
		var sl2 := sqrt(pow(2.0 * seg_len, 2.0) + pow(y_b - y_a, 2.0)) + 0.1
		var rx2 := -atan2(y_b - y_a, 2.0 * seg_len)
		var wc := base_p + bA * Vector3(0.0, (y_a + y_b) * 0.5 - 0.13, z_mid)
		w._add_box_collider(wc, Vector3(3.9, 0.28, sl2), yaw, rx2)
		for sx2: float in [-1.0, 1.0]:
			var wc2 := base_p + bA * Vector3(sx2 * 1.70, (y_a + y_b) * 0.5 + 0.38, z_mid)
			w._add_box_collider(wc2, Vector3(0.24, 1.0, sl2), yaw, rx2)
	# 桥头引道（低缓坡）
	for endi in [0, 1]:
		var sgn := -1.0 if endi == 0 else 1.0
		var zc2 := (0.0 if endi == 0 else L) + sgn * 1.6
		var c3 := base_p + bA * Vector3(0.0, 0.10, zc2)
		var rxs := -sgn * 0.0
		# 引道顺着进桥方向抬升
		var rx3 := (-1.0 if endi == 0 else 1.0) * atan2(y_end, 3.2)
		w._add_box_collider(c3, Vector3(3.9, 0.20, 3.4), yaw, rx3)
	# 南湖岛：涵虚堂、望蟾阁、垂柳、石灯
	_add_hall(w, "HanxuHall", Vector3(-794.0, 0.0, 124.0), 22.0, 10.0, 10.5, "涵虚堂", false, "roof_green_glaze")
	# 岛上假山与临水石凳
	for p in [[-784.0, 133.0], [-800.0, 132.0], [-783.5, 121.0], [-801.0, 117.0]]:
		YmyPark._rock(w, p[0], p[1], 1.4, "lake_rock")
	rg.commit(w.props_root, "KunmingLakeShoreRocks", true)
	# —— 清晏舫（石舫）——
	_build_stone_boat(w)
	# —— 铜牛 ——
	_build_bronze_ox(w)
	# 湖畔说明牌
	var ig := Geo.new(w.mats.d)
	YmyPark._info_board(w, ig, -691.0, 160.0, PI, "昆明湖", "昆明湖原为北京西北郊众多泉水汇聚成的天然湖泊，元代称瓮山泊。乾隆年间仿杭州西湖疏浚扩展，成为颐和园“以水取胜”的园林格局核心。")
	YmyPark._info_board(w, ig, -661.0, 148.0, -PI * 0.5, "十七孔桥", "十七孔桥横跨昆明湖，连接东堤与南湖岛，始建于清乾隆十五年（1750 年），全长约 150 米，桥栏望柱上雕有神态各异的石狮五百余只。")
	ig.commit(w.props_root, "KunmingBoards", true)


static func _add_hall(w: CampusWorld, node_name: String, center: Vector3, wx: float, wz: float, h: float, plaque_txt: String, face_east: bool, roof_mat: String) -> void:
	# 通用古典殿堂（面向东侧为 true，否则面向南侧）
	var g := Geo.new(w.mats.d)
	var x1 := center.x - wx * 0.5
	var x2 := center.x + wx * 0.5
	var z1 := center.z - wz * 0.5
	var z2 := center.z + wz * 0.5
	g.box_b("pale_stone", x1 - 2.0, x2 + 2.0, 0.0, 1.05, z1 - 2.0, z2 + 2.0)
	var floor_y := 1.05
	g.box_b("wall_red", x1, x2, floor_y, floor_y + h, z1, z2)
	g.box_b("cream_stone", x1 - 0.18, x2 + 0.18, floor_y + h - 0.32, floor_y + h + 0.12, z1 - 0.18, z2 + 0.18)
	if face_east:
		var n := int(wz / 3.4)
		for i in range(n + 1):
			var pz := lerpf(z1 + 1.0, z2 - 1.0, float(i) / float(n))
			g.cyl("pale_stone", 0.42, 0.48, 0.36, Vector3(x2 + 1.1, floor_y, pz), 14)
			g.cyl("cinnabar", 0.28, 0.32, h - 0.3, Vector3(x2 + 1.1, floor_y + 0.36, pz), 14)
		for i in range(n):
			var za := lerpf(z1 + 1.0, z2 - 1.0, (float(i) + 0.18) / float(n))
			var zb := lerpf(z1 + 1.0, z2 - 1.0, (float(i) + 0.82) / float(n))
			g.box_b("wood_dark", x2 - 0.02, x2 + 0.08, floor_y + 0.5, floor_y + h - 0.7, za, zb)
			g.box_b("glass_warm", x2 + 0.08, x2 + 0.12, floor_y + 1.2, floor_y + h - 1.5, za + 0.3, zb - 0.3)
		g.box_b("beam_painted", x1 - 0.2, x2 + 1.5, floor_y + h - 0.85, floor_y + h, z1 - 0.2, z2 + 0.2)
		g.push_tr(Vector3(center.x + 0.3, 0.0, center.z), PI * 0.5)
		Arch.roof(g, wz + 3.6, wx + 3.4, floor_y + h + 0.15, floor_y + h + 4.2, roof_mat, "wall_red", 1.25, 0.28, true)
		g.pop()
		w._add_plaque(w.props_root, plaque_txt, Vector3(x2 + 1.52, floor_y + h - 0.38, center.z), 4.2, 1.0, "plaque_blue", Color(0.96, 0.82, 0.42), 0.72, PI * 0.5, "gold_soft")
		# 台阶
		for i in range(3):
			g.box_b("pale_stone", x2 + 2.0 + float(i) * 0.65, x2 + 2.65 + float(i) * 0.65, 0.0, 0.8 - float(i) * 0.26, center.z - 4.0 - float(i) * 0.3, center.z + 4.0 + float(i) * 0.3)
	else:
		var n2 := int(wx / 3.6)
		for i in range(n2 + 1):
			var px := lerpf(x1 + 1.0, x2 - 1.0, float(i) / float(n2))
			g.cyl("pale_stone", 0.42, 0.48, 0.36, Vector3(px, floor_y, z2 + 1.1), 14)
			g.cyl("cinnabar", 0.28, 0.32, h - 0.3, Vector3(px, floor_y + 0.36, z2 + 1.1), 14)
		for i in range(n2):
			var xa := lerpf(x1 + 1.0, x2 - 1.0, (float(i) + 0.18) / float(n2))
			var xb := lerpf(x1 + 1.0, x2 - 1.0, (float(i) + 0.82) / float(n2))
			g.box_b("wood_dark", xa, xb, floor_y + 0.5, floor_y + h - 0.7, z2 - 0.08, z2 + 0.02)
			g.box_b("glass_warm", xa + 0.3, xb - 0.3, floor_y + 1.2, floor_y + h - 1.5, z2 - 0.12, z2 - 0.08)
		g.box_b("beam_painted", x1 - 0.2, x2 + 0.2, floor_y + h - 0.85, floor_y + h, z1 - 0.2, z2 + 1.5)
		g.push_tr(Vector3(center.x, 0.0, center.z + 0.3), 0.0)
		Arch.roof(g, wx + 3.6, wz + 3.4, floor_y + h + 0.15, floor_y + h + 4.2, roof_mat, "wall_red", 1.3, 0.28, true)
		g.pop()
		w._add_plaque(w.props_root, plaque_txt, Vector3(center.x, floor_y + h - 0.38, z2 + 1.52), 4.2, 1.0, "plaque_blue", Color(0.96, 0.82, 0.42), 0.72, 0.0, "gold_soft")
		for i in range(3):
			g.box_b("pale_stone", center.x - 4.0 - float(i) * 0.3, center.x + 4.0 + float(i) * 0.3, 0.0, 0.8 - float(i) * 0.26, z2 + 2.0 + float(i) * 0.65, z2 + 2.65 + float(i) * 0.65)
	g.commit(w.props_root, node_name, true)
	w._add_box_collider(Vector3(center.x, 0.5, center.z), Vector3(wx + 4.0, 1.0, wz + 4.0))
	w._add_box_collider(Vector3(center.x, floor_y + h * 0.5, center.z), Vector3(wx, h, wz))


static func _build_stone_boat(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	# 船体石基（x -901..-879，z 72..91）
	g.box_b("main_stone", -901.0, -879.0, 0.0, 1.25, 73.0, 90.0)
	g.box_b("pale_stone", -902.4, -899.0, 0.0, 1.45, 78.5, 86.5)
	g.box_b("pale_stone", -900.2, -879.0, 1.25, 1.55, 74.0, 89.0)
	# 船头（东侧）石雕翘头
	g.box("pale_stone", Vector3(3.0, 0.5, 3.4), Vector3(-878.4, 1.55, 84.0), 0.0, 0.0, 0.22)
	# 西洋式舱楼（下层）
	g.box_b("cream_stone", -897.0, -883.0, 1.55, 4.0, 76.0, 87.5)
	g.box_b("pale_stone", -897.3, -882.7, 3.9, 4.22, 75.7, 87.8)
	# 舱楼下层拱窗（南、北、东三面）
	for wx in [-894.5, -891.5, -888.5, -885.5]:
		for wz: float in [75.95, 87.55]:
			g.box("glass_cool", Vector3(1.25, 1.65, 0.12), Vector3(wx, 2.85, wz))
			g.box("pale_stone", Vector3(1.65, 0.18, 0.18), Vector3(wx, 2.00, wz))
			g.sphere("pale_stone", 0.62, Vector3(wx, 3.67, wz), 0.4, 10, 5)
	# 上层露台与回廊
	g.box_b("wood_dark", -895.5, -881.5, 4.22, 4.42, 77.5, 89.5)
	g.box_b("cream_stone", -893.5, -883.5, 4.42, 6.2, 78.2, 85.8)
	for wx2 in [-891.5, -888.5, -885.5]:
		for wz2: float in [78.08, 85.92]:
			g.box("glass_cool", Vector3(1.05, 1.25, 0.10), Vector3(wx2, 5.35, wz2))
	# 露台廊柱与栏杆
	for px in range(-895, -880, 2):
		for pz: float in [89.2, 77.8]:
			g.cyl("pale_stone", 0.12, 0.14, 2.55, Vector3(float(px), 4.42, pz), 10)
	for px2 in [-881.6, -895.4]:
		g.box_b("pale_stone", px2 - 0.12, px2 + 0.12, 6.35, 6.55, 77.6, 89.4)
	# 平顶与女儿墙
	g.box_b("roof_modern", -896.2, -880.6, 6.55, 6.80, 77.0, 90.2)
	g.box_b("pale_stone", -896.2, -880.6, 6.80, 7.15, 89.9, 90.2)
	g.box_b("pale_stone", -896.2, -880.6, 6.80, 7.15, 77.0, 77.3)
	g.box_b("pale_stone", -896.2, -895.9, 6.80, 7.15, 77.3, 89.9)
	# 石阶从岸上登船
	for i in range(3):
		g.box_b("pale_stone", -886.0, -880.0, 0.0, 0.5 + float(i) * 0.38, 71.2 - float(i) * 0.6, 73.0)
	w._add_box_collider(Vector3(-890.0, 2.0, 81.5), Vector3(22.0, 4.0, 17.0))
	w._add_box_collider(Vector3(-888.0, 5.6, 83.6), Vector3(15.0, 3.2, 12.4))
	g.commit(w.props_root, "QingyanFangStoneBoat", true)
	var ig := Geo.new(w.mats.d)
	YmyPark._info_board(w, ig, -893.0, 68.4, PI, "清晏舫（石舫）", "清晏舫原为明代圆静寺放生台，乾隆年间仿江南画舫建石船，上建中式舱楼。1860 年焚毁后，光绪年间重建为西洋式舱楼，取“河清海晏”之意更名清晏舫。")
	ig.commit(w.props_root, "StoneBoatBoard", true)


static func _build_bronze_ox(w: CampusWorld) -> void:
	var root := w._new_root("BronzeOx", Vector3(-674.0, 0.0, 152.0))
	root.rotation.y = -PI * 0.5
	var g := Geo.new(w.mats.d)
	g.box_b("pale_stone", -1.8, 1.8, 0.0, 0.72, -1.3, 2.6)
	g.box_b("main_stone", -1.5, 1.5, 0.72, 0.92, -1.0, 2.3)
	# 牛身（朝本地 +z，面向湖）
	g.blob("bronze", Vector3(0.0, 1.62, 0.1), Vector3(0.82, 0.78, 1.48), 16, 8)
	g.blob("bronze", Vector3(0.0, 1.98, -0.62), Vector3(0.86, 0.42, 0.72), 14, 6)
	g.blob("bronze", Vector3(0.0, 1.98, 1.20), Vector3(0.56, 0.62, 0.72), 14, 7)
	g.blob("bronze", Vector3(0.0, 1.80, 1.82), Vector3(0.38, 0.38, 0.46), 12, 6)
	for lx: float in [-0.44, 0.44]:
		for lz: float in [-0.72, 0.86]:
			g.cyl("bronze", 0.17, 0.20, 0.78, Vector3(lx, 0.90, lz), 10)
	for sx: float in [-1.0, 1.0]:
		# 牛角
		g.cyl_between("gold_soft", Vector3(sx * 0.32, 2.38, 1.62), Vector3(sx * 0.78, 2.68, 1.60), 0.085, 8)
		g.cyl_between("gold_soft", Vector3(sx * 0.78, 2.68, 1.60), Vector3(sx * 0.82, 2.95, 1.96), 0.06, 8)
		# 牛耳
		g.blob("bronze", Vector3(sx * 0.66, 2.22, 1.72), Vector3(0.18, 0.10, 0.24), 8, 4)
	# 牛尾
	g.cyl_between("bronze", Vector3(0.0, 2.05, -1.32), Vector3(0.0, 1.35, -1.78), 0.075, 8)
	g.blob("bronze", Vector3(0.0, 1.22, -1.82), Vector3(0.13, 0.26, 0.13), 8, 4)
	g.commit(root, "BronzeOxMesh", true)
	w._add_box_collider(Vector3(-674.0, 1.4, 152.0), Vector3(3.8, 2.8, 4.2))
	w._add_plaque(w.props_root, "铜牛", Vector3(-672.25, 0.95, 152.0), 2.2, 0.62, "plaque_blue", Color(0.96, 0.82, 0.42), 0.40, PI * 0.5, "gold_soft")
	var ig := Geo.new(w.mats.d)
	YmyPark._info_board(w, ig, -659.0, 153.0, -PI * 0.5, "铜牛", "铜牛铸于清乾隆二十年（1755 年），卧于昆明湖东堤，牛背有乾隆御制《金牛铭》篆书铭文，用以镇水，与西岸织女图遥相呼应。")
	ig.commit(w.props_root, "BronzeOxBoard", true)


# ============================================================ 长廊

static func _build_corridor(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	var x_start := -884.0
	var x_end := -706.0
	var n_seg := 17
	var step := (x_end - x_start) / float(n_seg)
	for i in range(n_seg):
		var xa := x_start + float(i) * step
		var xb := xa + step
		var za := z_edge(xa) - 4.7
		var zb := z_edge(xb) - 4.7
		var dx := xb - xa
		var dz := zb - za
		var sl := sqrt(dx * dx + dz * dz)
		var midx := (xa + xb) * 0.5
		var midz := (za + zb) * 0.5
		var ry := atan2(dx, dz)
		g.push_tr(Vector3(midx, 0.0, midz), ry)
		# 地面与侧石
		g.box("pale_stone", Vector3(3.6, 0.22, sl + 0.12), Vector3(0.0, 0.11, 0.0))
		g.box("main_stone", Vector3(0.22, 0.30, sl + 0.12), Vector3(-1.72, 0.15, 0.0))
		g.box("main_stone", Vector3(0.22, 0.30, sl + 0.12), Vector3(1.72, 0.15, 0.0))
		# 朱红廊柱
		for lz: float in [-sl * 0.38, 0.0, sl * 0.38]:
			for sx: float in [-1.25, 1.25]:
				g.cyl("pale_stone", 0.22, 0.25, 0.16, Vector3(sx, 0.22, lz), 10)
				g.cyl("cinnabar", 0.14, 0.165, 2.92, Vector3(sx, 0.38, lz), 10)
		# 挂落、额枋与彩画
		for sx2: float in [-1.25, 1.25]:
			g.box("beam_painted", Vector3(0.20, 0.34, sl), Vector3(sx2, 3.26, 0.0))
			g.box("gold_soft", Vector3(0.24, 0.06, sl), Vector3(sx2, 3.05, 0.0))
			g.box("cinnabar", Vector3(0.16, 0.10, sl), Vector3(sx2, 2.74, 0.0))
		# 坐凳栏杆
		for sx3: float in [-1.25, 1.25]:
			g.box("wood_dark", Vector3(0.36, 0.10, sl - 0.4), Vector3(sx3, 0.72, 0.0))
			for lz2: float in [-sl * 0.38, 0.0, sl * 0.38]:
				g.box("wood_dark", Vector3(0.10, 0.42, 0.10), Vector3(sx3, 0.46, lz2))
		# 绿琉璃瓦双坡廊顶
		Arch.roof(g, 4.1, sl + 0.5, 3.46, 4.32, "roof_green_glaze", "wall_red", 0.52, 0.14, false)
		# 宫灯
		for lz3: float in [-sl * 0.25, sl * 0.25]:
			g.cyl("gold_soft", 0.03, 0.05, 0.38, Vector3(0.0, 2.80, lz3), 6)
			g.sphere("lantern_red", 0.29, Vector3(0.0, 2.60, lz3), 1.2, 12, 6)
			g.cyl("gold_soft", 0.12, 0.15, 0.07, Vector3(0.0, 2.96, lz3), 8)
		g.pop()
		# 可行走桥面碰撞
		w._add_box_collider(Vector3(midx, 0.11, midz), Vector3(3.6, 0.24, sl + 0.2), ry)
	g.commit(w.props_root, "LongCorridor", true)


# ============================================================ 万寿山 · 排云殿 · 佛香阁 · 后山

static func _build_wanshoushan(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	# Relief and collision use exactly the same sampled surface.
	var hill:=SurfaceTool.new()
	hill.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts:=PackedVector3Array()
	for j in 71:
		for i in 191:
			var p:=Vector2(HILL_C.x+i-95,HILL_C.y+j-35)
			var value:=hill_y(p.x,p.y)
			var relief:=(.94*sin(p.x*.32+p.y*.21)+.71*cos(p.y*.64)+.3*sin(p.x*1.73+p.y)) * smoothstep(0.,5.,value)
			var h:=-.19 if value<=.0 else value+relief
			var v:=Vector3(p.x,h,p.y)
			verts.append(v)
			hill.set_uv(p*.15)
			hill.add_vertex(v)
			if i>0 and j>0:
				var m:=j*191+i
				for idx in [m-192,m-191,m,m-192,m,m-1]:hill.add_index(idx)
	hill.generate_normals()
	var surface:=hill.commit()
	var mesh:=MeshInstance3D.new()
	mesh.mesh=surface
	mesh.material_override=w.mats.d.garden_hill
	mesh.name="LongevityHill"
	w.buildings_root.add_child(mesh)
	mesh.create_trimesh_collision()
	var rand_hill:=RandomNumberGenerator.new()
	rand_hill.seed=7261
	for i in 580:
		var p:=verts[rand_hill.randi_range(0,verts.size()-1)]
		if p.y<.1 or absf(p.x+792.)<19.:continue
		if i%4==0:w.planting.place(6,p-Vector3.UP*.41,rand_hill.randf_range(2.1,7.5))
		else:w.ymy_trees.append({"kind":["pine","poplar","plane","shrub"][i%4],"x":p.x,"z":p.z,"s":rand_hill.randf_range(.73,1.41),"y":p.y-.45})

	# —— 排云殿（山脚，面向南侧昆明湖）——
	g.box_b("main_stone", -812.0, -772.0, 0.0, 1.9, 17.0, 39.0)
	g.box_b("pale_stone", -810.0, -774.0, 1.9, 2.2, 18.0, 38.0)
	for i in range(3):
		g.box_b("pale_stone", -799.0 - float(i) * 0.5, -785.0 + float(i) * 0.5, 0.0, 1.9 - float(i) * 0.63, 39.0 + float(i) * 1.1, 40.1 + float(i) * 1.1)
	g.box_b("marble_white", -795.0, -789.0, 0.0, 1.92, 39.0, 42.4)
	# 月台栏板（南侧留踏跺口）
	for seg in [[-810.0, -800.0], [-784.0, -774.0]]:
		var xa: float = seg[0]
		var xb: float = seg[1]
		g.box_b("pale_stone", xa, xb, 2.2, 2.72, 37.55, 37.85)
		for k in range(6):
			var qx := lerpf(xa, xb, float(k) / 5.0)
			g.box("pale_stone", Vector3(0.22, 1.0, 0.22), Vector3(qx, 2.72, 37.7))
	g.box_b("pale_stone", -810.0, -773.8, 2.2, 2.72, 18.1, 18.4)
	# 大殿
	g.box_b("wall_red", -806.0, -778.0, 2.2, 11.9, 22.0, 36.0)
	g.box_b("cream_stone", -806.2, -777.8, 11.65, 12.15, 21.8, 36.2)
	for i in range(10):
		var cx := -805.0 + float(i) * 3.0
		g.cyl("pale_stone", 0.50, 0.56, 0.40, Vector3(cx, 2.2, 37.1), 14)
		g.cyl("cinnabar", 0.32, 0.37, 9.3, Vector3(cx, 2.6, 37.1), 14)
		if i < 9:
			g.box_b("wood_dark", cx + 0.42, cx + 2.55, 2.65, 9.6, 36.06, 36.22)
			g.box_b("glass_warm", cx + 0.68, cx + 2.30, 4.6, 9.2, 36.22, 36.26)
	g.box_b("beam_painted", -806.0, -778.0, 11.05, 11.75, 36.75, 37.35)
	g.box_b("gold_soft", -806.0, -778.0, 10.92, 11.02, 37.36, 37.40)
	w._add_plaque(w.props_root, "排云殿", Vector3(-792.0, 12.65, 37.46), 4.2, 1.08, "plaque_blue", Color(0.96, 0.82, 0.42), 0.82, 0.0, "gold_soft")
	g.push_tr(Vector3(-792.0, 0.0, 29.0), 0.0)
	Arch.roof(g, 33.8, 21.4, 12.25, 16.55, "roof_gold_glaze", "wall_red", 1.55, 0.34, true)
	g.box_b("roof_gold_glaze", -15.8, 15.8, 16.45, 16.9, -0.24, 0.24)
	for side: float in [-1.0, 1.0]:
		g.box_b("roof_gold_glaze", side * 15.5 - 0.32, side * 15.5 + 0.32, 16.9, 17.75, -0.3, 0.3)
		g.sphere("gold_soft", 0.26, Vector3(side * 15.5, 17.86, 0.0), 1.0, 10, 5)
	g.pop()
	# 殿前铜香炉一对
	for bx: float in [-804.0, -780.0]:
		g.box_b("pale_stone", bx - 0.55, bx + 0.55, 2.2, 2.65, 33.9, 35.0)
		g.cyl("bronze", 0.42, 0.52, 0.9, Vector3(bx, 2.65, 34.45), 14)
		g.cyl("bronze", 0.50, 0.46, 0.16, Vector3(bx, 3.55, 34.45), 14)
		g.cyl("bronze", 0.18, 0.38, 0.50, Vector3(bx, 3.71, 34.45), 12)
		g.sphere("bronze", 0.17, Vector3(bx, 4.34, 34.45), 1.2, 10, 5)
	# 佛香阁八棱大台阶（北面直上，视觉石阶）
	for i in range(30):
		var sy := 2.2 + float(i + 1) * 0.69
		var sz := 15.4 - float(i) * 0.28
		g.box("pale_stone", Vector3(7.4, 0.86, 0.34), Vector3(-792.0, sy - 0.43, sz))
	for sx2: float in [-3.85, 3.85]:
		g.cyl_between("pale_stone", Vector3(-792.0 + sx2, 3.0, 15.6), Vector3(-792.0 + sx2, 23.2, 7.2), 0.24, 8)
	g.commit(w.props_root, "PaiyunHallAndHill", true)

	# —— 佛香阁 ——
	var pg := Geo.new(w.mats.d)
	var tx := -792.0
	var tz := 2.0
	# 山顶须弥座平台
	pg.box_b("main_stone", -806.0, -778.0, 19.4, 22.7, -11.0, 15.0)
	pg.box_b("pale_stone", -804.0, -780.0, 22.7, 23.35, -9.0, 13.0)
	pg.box_b("pale_stone", -805.2, -778.8, 22.9, 23.6, 14.0, 14.4)
	pg.box_b("pale_stone", -805.2, -778.8, 22.9, 23.6, -10.4, -10.0)
	# 平台栏板望柱
	for k in range(11):
		var qx := lerpf(-805.0, -779.0, float(k) / 10.0)
		pg.box("pale_stone", Vector3(0.26, 1.05, 0.26), Vector3(qx, 23.85, 14.2))
		if k > 0 and k < 10:
			pg.sphere("pale_stone", 0.16, Vector3(qx, 24.44, 14.2), 1.0, 8, 4)
		pg.box("pale_stone", Vector3(0.26, 1.05, 0.26), Vector3(qx, 23.85, -10.2))
	for k in range(7):
		var qz := lerpf(-9.6, 13.6, float(k) / 6.0)
		pg.box("pale_stone", Vector3(0.26, 1.05, 0.26), Vector3(-805.0, 23.85, qz))
		pg.box("pale_stone", Vector3(0.26, 1.05, 0.26), Vector3(-779.0, 23.85, qz))
	# 平台正面（南）台阶（下至排云殿后山坡）
	for i in range(5):
		pg.box("pale_stone", Vector3(9.0, 0.5, 0.5), Vector3(tx, 22.95 - float(i) * 0.5, 14.5 + float(i) * 0.55))
	# 一层：白台基 + 朱红八角塔身
	pg.cyl("pale_stone", 9.6, 10.4, 1.15, Vector3(tx, 23.35, tz), 8)
	pg.cyl("wall_red", 8.5, 9.15, 9.6, Vector3(tx, 24.5, tz), 8)
	# 一层外廊朱柱（八面）
	for k in range(8):
		var a := float(k) / 8.0 * TAU + PI * 0.125
		pg.cyl("pale_stone", 0.50, 0.56, 0.36, Vector3(tx + cos(a) * 9.25, 23.35, tz + sin(a) * 9.25), 12)
		pg.cyl("cinnabar", 0.30, 0.35, 9.2, Vector3(tx + cos(a) * 9.25, 23.71, tz + sin(a) * 9.25), 12)
	# 一层四正面槛窗
	for fd in [[0.0, 8.95], [8.95, 0.0], [-8.95, 0.0], [0.0, -8.95]]:
		var fx: float = fd[0]
		var fz: float = fd[1]
		pg.box("wood_dark", Vector3(4.6 if fz != 0.0 else 0.26, 5.2, 0.26 if fz != 0.0 else 4.6), Vector3(tx + fx * 0.96, 28.2, tz + fz * 0.96))
		pg.box("glass_warm", Vector3(3.6 if fz != 0.0 else 0.28, 3.1, 0.28 if fz != 0.0 else 3.6), Vector3(tx + fx * 1.0, 28.6, tz + fz * 1.0))
	pg.box_b("beam_painted", tx - 8.6, tx + 8.6, 33.55, 34.25, tz - 8.6, tz + 8.6)
	# 一层檐
	pg.cyl("roof_gold_glaze", 7.2, 11.6, 1.55, Vector3(tx, 33.85, tz), 8)
	pg.cyl("roof_gold_glaze", 11.6, 11.9, 0.26, Vector3(tx, 33.72, tz), 8)
	# 二层
	pg.cyl("wall_red", 6.0, 6.6, 7.6, Vector3(tx, 35.4, tz), 8)
	for k in range(8):
		var a2 := float(k) / 8.0 * TAU + PI * 0.125
		pg.cyl("cinnabar", 0.24, 0.28, 7.3, Vector3(tx + cos(a2) * 6.85, 35.4, tz + sin(a2) * 6.85), 10)
	pg.cyl("roof_gold_glaze", 4.7, 8.7, 1.45, Vector3(tx, 42.7, tz), 8)
	pg.cyl("roof_gold_glaze", 8.7, 8.95, 0.24, Vector3(tx, 42.58, tz), 8)
	# 三层
	pg.cyl("wall_red", 4.1, 4.6, 6.6, Vector3(tx, 44.15, tz), 8)
	for fd2 in [[0.0, 4.5], [4.5, 0.0], [-4.5, 0.0], [0.0, -4.5]]:
		var fx2: float = fd2[0]
		var fz2: float = fd2[1]
		pg.box("glass_warm", Vector3(2.4 if fz2 != 0.0 else 0.24, 2.9, 0.24 if fz2 != 0.0 else 2.4), Vector3(tx + fx2 * 0.95, 47.2, tz + fz2 * 0.95))
	pg.cyl("roof_gold_glaze", 0.35, 6.4, 4.5, Vector3(tx, 50.55, tz), 8)
	# 宝顶
	pg.sphere("gold_soft", 0.95, Vector3(tx, 55.55, tz), 1.15, 16, 8)
	for k in range(3):
		pg.torus("gold_soft", 0.78 - float(k) * 0.16, 0.09, Vector3(tx, 55.2 + float(k) * 0.55, tz), Basis.IDENTITY, 18, 6)
	pg.cyl("gold_soft", 0.07, 0.30, 3.8, Vector3(tx, 55.3, tz), 10)
	pg.sphere("gold_soft", 0.36, Vector3(tx, 59.2, tz), 1.1, 12, 6)
	# 匾额“佛香阁”（南向）
	w._add_plaque(w.props_root, "佛香阁", Vector3(tx, 31.3, tz + 9.28), 4.2, 1.15, "plaque_blue", Color(0.96, 0.82, 0.42), 0.86, 0.0, "gold_soft")
	# 檐角风铃
	for k in range(8):
		var a3 := float(k) / 8.0 * TAU + PI * 0.125
		pg.cyl("gold_soft", 0.06, 0.10, 0.55, Vector3(tx + cos(a3) * 11.6, 33.2, tz + sin(a3) * 11.6), 8)
	pg.commit(w.props_root, "FoxiangGe", true)
	w._add_box_collider(Vector3(tx, 21.3, 2.0), Vector3(28.0, 3.9, 26.0))
	w._add_cyl_collider(Vector3(tx, 35.5, tz), 10.6, 24.0)

	# —— 智慧海（山顶琉璃殿）——
	var zg := Geo.new(w.mats.d)
	zg.box_b("pale_stone", -801.0, -783.0, 19.6, 21.6, -37.0, -23.0)
	zg.box_b("wall_red", -799.5, -784.5, 21.6, 26.4, -35.4, -24.6)
	for i in range(5):
		var qx2 := -798.4 + float(i) * 2.6
		zg.box_b("glass_warm", qx2, qx2 + 1.5, 22.5, 25.6, -24.62, -24.52)
	zg.push_tr(Vector3(-792.0, 0.0, -30.0), 0.0)
	Arch.roof(zg, 17.4, 12.6, 26.5, 29.2, "roof_gold_glaze", "wall_red", 0.95, 0.24, true)
	zg.box_b("roof_gold_glaze", -7.4, 7.4, 29.05, 29.45, -0.18, 0.18)
	zg.sphere("gold_soft", 0.38, Vector3(0.0, 29.65, 0.0), 1.15, 12, 6)
	zg.pop()
	w._add_plaque(w.props_root, "智慧海", Vector3(-792.0, 25.2, -23.48), 3.2, 0.86, "plaque_blue", Color(0.96, 0.82, 0.42), 0.55, PI, "gold_soft")
	zg.commit(w.props_root, "Zhihuihai", true)
	w._add_box_collider(Vector3(-792.0, 24.5, -30.0), Vector3(17.0, 9.8, 14.0))

	# —— 景福阁（后山小亭，带高台）——
	var jg := Geo.new(w.mats.d)
	jg.cyl("main_stone", 5.0, 6.2, 16.6, Vector3(-842.0, 0.0, -28.0), 20)
	jg.cyl("pale_stone", 5.3, 5.3, 0.28, Vector3(-842.0, 16.6, -28.0), 20)
	Arch.pavilion(jg, -842.0, -28.0, 16.88, 3.0, 3.3, 2.2, "cinnabar", "roof_gold_glaze", "gold_soft", 1.0, 0.55, false, "beam_painted")
	jg.commit(w.props_root, "JingfuPavilion", true)
	w._add_cyl_collider(Vector3(-842.0, 8.3, -28.0), 6.1, 16.6)

	# —— 后山四大部洲（藏式建筑群）——
	var sg := Geo.new(w.mats.d)
	sg.box_b("pale_stone", -812.0, -768.0, 0.0, 2.0, -98.0, -62.0)
	# 中央白塔
	sg.box_b("pale_stone", -800.0, -784.0, 2.0, 4.0, -86.0, -74.0)
	sg.cyl("marble_white", 2.6, 3.6, 11.0, Vector3(-792.0, 4.0, -80.0), 16)
	sg.cyl("marble_white", 3.6, 3.2, 0.45, Vector3(-792.0, 15.0, -80.0), 16)
	sg.cyl("gold_soft", 0.18, 0.9, 4.2, Vector3(-792.0, 15.45, -80.0), 12)
	sg.sphere("gold_soft", 0.36, Vector3(-792.0, 19.8, -80.0), 1.1, 12, 6)
	# 四角红殿（金顶）
	for c in [[-805.0, -92.0], [-779.0, -92.0], [-805.0, -68.0], [-779.0, -68.0]]:
		var bx3: float = c[0]
		var bz3: float = c[1]
		sg.box_b("wall_red", bx3 - 3.4, bx3 + 3.4, 2.0, 8.6, bz3 - 3.4, bz3 + 3.4)
		sg.box_b("cream_stone", bx3 - 3.6, bx3 + 3.6, 8.3, 8.9, bz3 - 3.6, bz3 + 3.6)
		sg.cyl("roof_gold_glaze", 0.45, 4.6, 2.9, Vector3(bx3, 8.85, bz3), 8)
		sg.sphere("gold_soft", 0.28, Vector3(bx3, 11.95, bz3), 1.15, 10, 5)
		for wx3: float in [-1.8, 1.8]:
			sg.box_b("glass_warm", bx3 + wx3 - 0.55, bx3 + wx3 + 0.55, 4.2, 6.4, bz3 + 3.38, bz3 + 3.46)
	sg.commit(w.props_root, "FourGreatContinents", true)
	w._add_box_collider(Vector3(-790.0, 1.0, -80.0), Vector3(44.0, 2.0, 36.0))
	w._add_cyl_collider(Vector3(-792.0, 9.8, -80.0), 3.8, 16.0)
	for c2 in [[-805.0, -92.0], [-779.0, -92.0], [-805.0, -68.0], [-779.0, -68.0]]:
		w._add_box_collider(Vector3(c2[0], 5.4, c2[1]), Vector3(6.8, 6.8, 6.8))

	# —— 万寿山松柏（带高程写入 ymy_trees）——
	var rng := YmyDistrict.rng
	var placed := 0
	var tries := 0
	while placed < 44 and tries < 320:
		tries += 1
		var tx2 := rng.randf_range(-874.0, -710.0)
		var tz2 := rng.randf_range(-40.0, 13.0)
		var hy2 := hill_y(tx2, tz2)
		if hy2 < 3.0:
			continue
		if Vector2(tx2 + 792.0, tz2 - 2.0).length() < 17.5:
			continue
		if absf(tx2 + 792.0) < 15.0 and tz2 > -4.0:
			continue
		if Vector2(tx2 + 792.0, tz2 + 30.0).length() < 12.0:
			continue
		if Vector2(tx2 + 842.0, tz2 + 28.0).length() < 9.0:
			continue
		var kind: String = ["pine", "pine", "juniper", "pine", "round"][placed % 5]
		w.ymy_trees.append({"kind": kind, "x": tx2, "z": tz2, "s": rng.randf_range(0.78, 1.12), "y": hy2 - 0.55})
		placed += 1


# ============================================================ 湖畔家具与灯饰

static func _build_lakeside_props(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	# 东堤长椅、垃圾桶、路灯
	for lz in [92.0, 112.0, 132.0, 192.0, 206.0]:
		Arch.bench(g, -667.4, lz, -PI * 0.5)
		g.box("curb", Vector3(0.6, 0.4, 0.6), Vector3(-667.0, 0.2, lz + 2.6))
	for lz2 in [96.0, 120.0, 144.0, 194.0, 210.0]:
		YmyDistrict._street_light(w, -659.0, lz2)
	# 南堤与西堤座椅、灯
	for lx in [-740.0, -770.0, -800.0, -830.0, -860.0]:
		Arch.bench(g, lx, 221.6, PI)
		YmyDistrict._street_light(w, lx + 6.0, 222.6)
	for lz3 in [100.0, 130.0, 160.0, 190.0]:
		Arch.bench(g, -907.0, lz3, -PI * 0.5)
		YmyDistrict._street_light(w, -900.6, lz3 + 8.0)
	# 长廊沿线外侧路灯与垃圾桶
	for i in range(8):
		var lx2 := -878.0 + float(i) * 22.0
		var lz4 := z_edge(lx2) - 8.6
		YmyDistrict._street_light(w, lx2, lz4)
		if i % 3 == 0:
			Arch.bench(g, lx2 + 6.0, z_edge(lx2 + 6.0) - 7.6, 0.0)
	# 后山小径路灯与坐凳
	for lx3 in [-924.0, -870.0, -820.0, -770.0, -720.0]:
		YmyDistrict._street_light(w, lx3, -146.0)
		Arch.bench(g, lx3 + 5.0, -141.4, PI)
	for lz5 in [-120.0, -90.0, -60.0, -30.0, 0.0, 30.0]:
		YmyDistrict._street_light(w, -914.0, lz5)
	# 庭院内石桌石凳（东宫门内广场）
	for p in [[-612.0, 28.0], [-610.0, 52.0]]:
		var sx: float = p[0]
		var sz: float = p[1]
		g.cyl("pale_stone", 0.95, 1.05, 0.72, Vector3(sx, 0.0, sz), 16)
		for a in [0.0, PI * 0.5, PI, PI * 1.5]:
			g.cyl("pale_stone", 0.32, 0.38, 0.42, Vector3(sx + cos(a) * 1.55, 0.0, sz + sin(a) * 1.55), 10)
		w._add_cyl_collider(Vector3(sx, 0.5, sz), 1.05, 1.0)
	# 铜牛附近的观景石栏
	for k in range(7):
		var bz2 := 143.0 + float(k) * 2.4
		if absf(bz2 - 152.0) < 2.8:
			continue
		g.box("pale_stone", Vector3(0.24, 0.95, 0.24), Vector3(-678.4, 0.48, bz2))
		g.box("pale_stone", Vector3(0.12, 0.16, 2.4), Vector3(-678.4, 0.82, bz2 + 1.2))
	# 十七孔桥西/东桥头石狮望柱
	for bx2: float in [-686.0, -779.0]:
		var sgn := 1.0 if bx2 > -700.0 else -1.0
	g.commit(w.props_root, "SummerPalaceLakesideProps", true)


static func _build_boats(w: CampusWorld) -> void:
	YmyPark._add_boat_node(w, LAKE_C, Vector2(74.0, 46.0), 2.1, 0.55)
	YmyPark._add_boat_node(w, LAKE_C, Vector2(74.0, 46.0), 2.1, 2.75)
	YmyPark._add_boat_node(w, LAKE_C, Vector2(58.0, 35.0), 1.6, 4.4)


# ============================================================ 植被

static func _tree_ok(w: CampusWorld, x: float, z: float, margin: float = 1.5) -> bool:
	if x < -956.0 or x > -606.0 or z < -165.0 or z > 265.0:
		return false
	var p := Vector2(x, z)
	for pr in w.map_data["paths"]:
		var r: Rect2 = pr["rect"]
		if r.grow(margin).has_point(p):
			return false
	for b in w.map_data["buildings"]:
		var rb: Rect2 = b["rect"]
		if rb.grow(2.2).has_point(p):
			return false
	for wa in w.map_data["waters"]:
		var c2: Vector2 = wa["c"]
		var rr: Vector2 = wa["r"]
		if rr.x > 20.0 and (pow((x - c2.x) / (rr.x + 4.4), 2.0) + pow((z - c2.y) / (rr.y + 4.0), 2.0)) < 1.0:
			return false
	# 避开万寿山山体
	if pow((x - HILL_C.x) / (HILL_R.x + 2.0), 2.0) + pow((z - HILL_C.y) / (HILL_R.y + 2.0), 2.0) < 1.0:
		return false
	# 避开长廊
	if x > -888.0 and x < -702.0 and absf(z - (z_edge(x) - 4.7)) < 4.2:
		return false
	# 避开主要建筑群脚线（宫廷区、石舫、四大部洲、后山亭）
	if x > -818.0 and x < -604.0 and z > 0.0 and z < 80.0:
		return false
	if x > -904.0 and x < -876.0 and z > 68.0 and z < 94.0:
		return false
	if x > -816.0 and x < -764.0 and z > -102.0 and z < -58.0:
		return false
	if Vector2(x + 842.0, z + 28.0).length() < 8.0:
		return false
	return true


static func _try(w: CampusWorld, kind: String, x: float, z: float, s: float = 0.85, margin: float = 1.5) -> void:
	if _tree_ok(w, x, z, margin):
		YmyDistrict.add_tree(w, kind, x, z, s)


static func _plant_trees(w: CampusWorld) -> void:
	var rng := YmyDistrict.rng
	# 昆明湖岸垂柳（环湖）
	for i in range(56):
		var a := float(i) / 56.0 * TAU + 0.05
		if absf(angle_difference(a, 0.505)) < 0.07:
			continue
		if absf(angle_difference(a, 0.664)) < 0.1:
			continue
		var rx := LAKE_R.x + 8.2
		var rz := LAKE_R.y + 7.2
		var tx := LAKE_C.x + cos(a) * rx
		var tz := LAKE_C.y + sin(a) * rz
		_try(w, "willow" if i % 4 != 0 else "blossom", tx, tz, 0.82 + 0.1 * absf(sin(float(i) * 2.3)), 1.2)
	# 南湖岛垂柳（直接放置，跳过水面检查）
	w.ymy_trees.append({"kind": "willow", "x": -784.0, "z": 136.0, "s": 0.72, "y": 0.38})
	w.ymy_trees.append({"kind": "willow", "x": -802.0, "z": 131.6, "s": 0.68, "y": 0.38})
	w.ymy_trees.append({"kind": "blossom", "x": -783.2, "z": 118.0, "s": 0.62, "y": 0.38})
	# 宫廷区古柏、银杏
	for p in [[-668.0, 6.0], [-638.0, 6.0], [-610.0, 68.0], [-664.0, 78.0], [-622.0, 76.0], [-606.5, 62.5]]:
		_try(w, "juniper" if absf(p[0] + 620.0) < 30.0 else "pine", p[0], p[1], 0.9, 1.0)
	for p2 in [[-642.0, 64.0], [-656.0, 2.0], [-620.0, 2.0]]:
		_try(w, "ginkgo", p2[0], p2[1], 0.95, 1.0)
	# 后山与后溪河松林
	for i in range(120):
		var tx2 := rng.randf_range(-954.0, -610.0)
		var tz2 := rng.randf_range(-164.0, -50.0)
		var kind: String = ["pine", "pine", "juniper", "round", "ginkgo", "autumn", "plane"][i % 7]
		_try(w, kind, tx2, tz2, rng.randf_range(0.8, 1.15), 1.8)
	# 湖西、湖南外围
	for i in range(110):
		var tx3 := rng.randf_range(-956.0, -610.0)
		var tz3 := rng.randf_range(60.0, 264.0)
		var kind2: String = ["willow", "round", "plane", "ginkgo", "pine", "autumn", "blossom"][i % 7]
		_try(w, kind2, tx3, tz3, rng.randf_range(0.8, 1.12), 2.0)
	# 山北脚与长廊西端花木
	for p3 in [[-896.0, 58.0], [-876.0, 52.0], [-760.0, 42.0], [-736.0, 42.0], [-712.0, 48.0]]:
		_try(w, "blossom", p3[0], p3[1], 0.8, 1.2)
		_try(w, "pine", p3[0] + 3.5, p3[1] - 4.0, 0.85, 1.2)


# ============================================================ 游人

static func _build_people(w: CampusWorld) -> void:
	var tops := ["cloth_red", "cloth_white", "cloth_navy", "cloth_yellow", "cloth_pink", "cloth_denim", "cloth_black", "cloth_green", "cloth_khaki"]
	var bots := ["cloth_black", "cloth_denim", "cloth_khaki", "cloth_navy", "cloth_black"]
	var rng := YmyDistrict.rng
	var routes: Array = [
		# 东宫门外广场
		[-601.0, 30.0, -576.0, 30.0, 1.0], [-578.0, 48.0, -602.0, 48.0, 1.05], [-598.0, 28.0, -596.0, 52.0, 0.9],
		[-590.0, 52.0, -586.0, 27.0, 0.95], [-584.0, 36.0, -600.0, 36.0, 1.0],
		# 宫廷区
		[-628.0, 40.0, -606.0, 40.0, 1.05], [-624.0, 34.0, -625.0, 48.0, 0.95], [-616.0, 26.0, -616.0, 54.0, 0.95],
		[-636.0, 68.0, -646.0, 84.0, 1.0], [-648.0, 82.0, -662.0, 100.0, 1.0],
		# 东岸
		[-664.0, 88.0, -664.0, 160.0, 1.05], [-664.0, 158.0, -664.0, 96.0, 1.0], [-664.0, 170.0, -664.0, 206.0, 1.0],
		[-668.0, 140.0, -668.0, 166.0, 0.9], [-688.0, 168.0, -692.0, 214.0, 1.0],
		# 南堤、西堤
		[-890.0, 218.0, -760.0, 218.0, 1.15], [-720.0, 218.5, -860.0, 218.5, 1.1], [-860.0, 217.2, -700.0, 217.2, 1.05],
		[-904.0, 92.0, -904.0, 150.0, 1.0], [-904.0, 180.0, -904.0, 110.0, 1.05],
		# 石舫一带
		[-894.0, 66.0, -872.0, 66.0, 0.95], [-884.0, 64.0, -884.0, 72.0, 0.85],
		# 后山
		[-926.0, -120.0, -926.0, 30.0, 1.05], [-820.0, -146.0, -730.0, -146.0, 1.0], [-792.0, -140.0, -792.0, -100.0, 0.95],
		[-870.0, -92.0, -760.0, -92.0, 1.0], [-760.0, -92.0, -870.0, -92.0, 1.0],
		# 南湖岛（桥头附近，静态漫步）
		[-782.0, 136.4, -784.0, 133.6, 0.35], [-786.0, 132.0, -790.0, 135.0, 0.35],
	]
	for r in routes:
		var ax: float = r[0]
		var az: float = r[1]
		var bx: float = r[2]
		var bz: float = r[3]
		var sp: float = r[4]
		var top: String = tops[rng.randi_range(0, tops.size() - 1)]
		var bot: String = bots[rng.randi_range(0, bots.size() - 1)]
		var opt := {"bag": rng.randf() < 0.65, "long_hair": rng.randf() < 0.4, "bag_mat": "cloth_black" if rng.randf() < 0.5 else "cloth_khaki", "hat": rng.randf() < 0.35}
		YmyDistrict.add_walker(w, ax, az, bx, bz, top, bot, sp * rng.randf_range(0.9, 1.1), opt)
	# 长廊漫步（沿长廊折线取四点）
	for k in range(5):
		var xa := -870.0 + float(k) * 32.0
		var xb := xa + 26.0
		var za := z_edge(xa) - 4.7
		var zb := z_edge(xb) - 4.7
		var top2: String = tops[rng.randi_range(0, tops.size() - 1)]
		var bot2: String = bots[rng.randi_range(0, bots.size() - 1)]
		var opt2 := {"bag": k % 2 == 0, "long_hair": k % 3 == 0, "bag_mat": "cloth_black"}
		if k % 2 == 0:
			YmyDistrict.add_walker(w, xa, za, xb, zb, top2, bot2, 0.85, opt2)
		else:
			YmyDistrict.add_walker(w, xb, zb, xa, za, top2, bot2, 0.85, opt2)
	# 十七孔桥桥头广场驻足远眺的游客
	for k in range(4):
		var px4 := -690.0 + float(k % 2) * 3.5
		var pz4 := 164.5 + float(k) * 2.2
		var top3: String = tops[rng.randi_range(0, tops.size() - 1)]
		var bot3: String = bots[rng.randi_range(0, bots.size() - 1)]
		YmyDistrict.add_walker(w, px4, pz4, px4 + 0.5, pz4 + 0.2, top3, bot3, 0.015, {"bag": k % 2 == 0, "long_hair": k % 2 == 1})
