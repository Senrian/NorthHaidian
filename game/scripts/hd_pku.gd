class_name HdPku
extends RefCounted
## 北京大学：西校门、北门、围墙、未名湖、博雅塔、静园草坪、图书馆与教学楼群。


static func build(w: CampusWorld) -> void:
	_build_outer_ground(w)
	_build_walls(w)
	_build_west_gate(w)
	_build_north_gate(w)
	_build_lake(w)
	_build_boya_pagoda(w)
	_build_library(w)
	_build_buildings(w)
	_build_paths(w)
	_build_props(w)
	_plant_trees(w)
	_build_people(w)


static func _lc(root_pos: Vector3, ry: float, lx: float, ly: float, lz: float) -> Vector3:
	return root_pos + Basis(Vector3.UP, ry) * Vector3(lx, ly, lz)


static func _build_outer_ground(w: CampusWorld) -> void:
	# 西门外小广场（连接圆明园路东侧人行道与西校门）
	w._add_path(-183.0, -164.0, 216.0, 244.0, "plaza_light")
	# 北门外缓冲铺装
	w._add_path(-41.0, -27.0, 168.2, 170.5, "path_light")


# ============================================================ 围墙

static func _wall_geo(g: Geo, x1: float, x2: float, z1: float, z2: float) -> void:
	g.box_b("main_stone", x1 - 0.12, x2 + 0.12, 0.0, 0.85, z1 - 0.12, z2 + 0.12)
	g.box_b("wall_red", x1, x2, 0.85, 3.05, z1, z2)
	g.box_b("pale_stone", x1 - 0.06, x2 + 0.06, 2.92, 3.08, z1 - 0.06, z2 + 0.06)
	g.box_b("roof_tile_gray", x1 - 0.42, x2 + 0.42, 3.08, 3.30, z1 - 0.42, z2 + 0.42)
	g.box_b("roof_tile_dark", x1 - 0.10, x2 + 0.10, 3.30, 3.44, z1 - 0.10, z2 + 0.10)


static func _wall_col(w: CampusWorld, x1: float, x2: float, z1: float, z2: float) -> void:
	w._add_box_collider(Vector3((x1 + x2) * 0.5, 1.65, (z1 + z2) * 0.5), Vector3(x2 - x1, 3.3, z2 - z1))


static func _build_walls(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	# 北墙（z=170，北门开口 x -40..-28）
	_wall_geo(g, -164.35, -40.0, 169.65, 170.35)
	_wall_geo(g, -28.0, 20.35, 169.65, 170.35)
	_wall_col(w, -164.35, -40.0, 169.6, 170.4)
	_wall_col(w, -28.0, 20.35, 169.6, 170.4)
	# 南墙
	_wall_geo(g, -164.35, 20.35, 367.65, 368.35)
	_wall_col(w, -164.35, 20.35, 367.6, 368.4)
	# 西墙（x=-164，西门开口 z 222..238）
	_wall_geo(g, -164.35, -163.65, 170.35, 222.0)
	_wall_col(w, -164.4, -163.6, 170.35, 222.0)
	_wall_geo(g, -164.35, -163.65, 238.0, 367.65)
	_wall_col(w, -164.4, -163.6, 238.0, 367.65)
	# 东墙
	_wall_geo(g, 19.65, 20.35, 170.35, 367.65)
	_wall_col(w, 19.6, 20.4, 170.35, 367.65)
	# 角墩
	for c in [[-164.0, 170.0], [20.0, 170.0], [-164.0, 368.0], [20.0, 368.0]]:
		var cxp: float = c[0]
		var czp: float = c[1]
		g.box_b("red_brick", cxp - 0.85, cxp + 0.85, 0.0, 3.85, czp - 0.85, czp + 0.85)
		g.box_b("pale_stone", cxp - 0.95, cxp + 0.95, 3.75, 3.98, czp - 0.95, czp + 0.95)
		g.box_b("roof_tile_gray", cxp - 1.1, cxp + 1.1, 3.98, 4.24, czp - 1.1, czp + 1.1)
		w._add_box_collider(Vector3(cxp, 2.0, czp), Vector3(1.8, 4.0, 1.8))
	# 墙段之间的小壁柱
	for px in range(-148, 16, 24):
		if absf(float(px) - (-34.0)) < 12.0:
			continue
		for pz: float in [170.0, 368.0]:
			g.box_b("red_brick", float(px) - 0.55, float(px) + 0.55, 0.0, 3.5, pz - 0.55, pz + 0.55)
			g.box_b("pale_stone", float(px) - 0.66, float(px) + 0.66, 3.42, 3.62, pz - 0.66, pz + 0.66)
	for pz2 in range(190, 364, 26):
		if absf(float(pz2) - 230.0) < 12.0:
			continue
		for px2: float in [-164.0, 20.0]:
			g.box_b("red_brick", px2 - 0.55, px2 + 0.55, 0.0, 3.5, float(pz2) - 0.55, float(pz2) + 0.55)
			g.box_b("pale_stone", px2 - 0.66, px2 + 0.66, 3.42, 3.62, float(pz2) - 0.66, float(pz2) + 0.66)
	g.commit(w.props_root, "PkuWalls", true)


# ============================================================ 北京大学 西校门

static func _build_west_gate(w: CampusWorld) -> void:
	var root := w._new_root("PkuWestGate", Vector3(-164.0, 0.0, 230.0))
	root.rotation.y = -PI * 0.5
	var g := Geo.new(w.mats.d)
	# 台基与踏步
	g.box_b("main_stone", -8.6, 8.6, 0.0, 0.32, -3.2, 3.2)
	g.box_b("pale_stone", -8.3, 8.3, 0.32, 0.50, -2.9, 2.9)
	# 外侧（朝西）台阶
	g.box_b("pale_stone", -5.4, 5.4, 0.0, 0.26, 2.9, 4.0)
	g.box_b("pale_stone", -5.8, 5.8, 0.0, 0.13, 4.0, 5.0)
	# 内侧台阶
	g.box_b("pale_stone", -5.4, 5.4, 0.0, 0.26, -4.0, -2.9)
	# 左右翼墙
	for side: float in [-1.0, 1.0]:
		var a := side * 2.3
		var b := side * 8.2
		var xlo := minf(a, b)
		var xhi := maxf(a, b)
		g.box_b("main_stone", xlo, xhi, 0.50, 1.25, -1.85, 1.85)
		g.box_b("wall_red", xlo, xhi, 1.25, 4.85, -1.65, 1.65)
		g.box_b("pale_stone", xlo - 0.04, xhi + 0.04, 4.72, 4.94, -1.75, 1.75)
		g.box_b("roof_tile_gray", xlo - 0.25, xhi + 0.25, 4.94, 5.24, -2.15, 2.15)
		g.box_b("roof_tile_dark", xlo - 0.05, xhi + 0.05, 5.24, 5.42, -0.35, 0.35)
		# 翼墙上的砖雕纹饰（浅色线脚）
		for k in range(3):
			var dx := side * (3.6 + float(k) * 1.55)
			g.box_b("pale_stone", dx - 0.55, dx + 0.55, 1.75, 3.95, 1.66, 1.76)
			g.box_b("pale_stone", dx - 0.55, dx + 0.55, 1.75, 3.95, -1.76, -1.66)
	# 明间四柱（朱红圆柱 + 石柱础）
	for cx: float in [-2.32, 2.32]:
		for cz: float in [-1.45, 1.45]:
			g.cyl("pale_stone", 0.56, 0.62, 0.34, Vector3(cx, 0.50, cz), 14)
			g.cyl("wall_red", 0.40, 0.45, 4.55, Vector3(cx, 0.84, cz), 14)
	# 额枋与斗拱示意
	g.box_b("wall_red", -2.9, 2.9, 4.72, 5.22, -1.72, 1.72)
	g.box_b("wood_dark", -2.95, 2.95, 4.62, 4.76, -1.78, 1.78)
	g.box_b("steel_blue", -2.6, 2.6, 4.80, 5.12, 1.72, 1.80)
	g.box_b("steel_blue", -2.6, 2.6, 4.80, 5.12, -1.80, -1.72)
	for i in range(9):
		var bx := -2.4 + float(i) * 0.6
		g.box_b("gold_soft", bx - 0.12, bx + 0.12, 5.20, 5.36, 1.55, 1.68)
		g.box_b("gold_soft", bx - 0.12, bx + 0.12, 5.20, 5.36, -1.68, -1.55)
	# 朱门与碰撞体由 auto_gates.gd 同步安装。
	# 歇山灰瓦屋顶（Arch.roof 双坡 + 翘角示意）
	Arch.roof(g, 17.6, 7.6, 5.36, 8.35, "roof_tile_gray", "wall_red", 1.15, 0.28, true)
	# 屋脊与吻兽
	g.box_b("roof_tile_dark", -8.6, 8.6, 8.28, 8.60, -0.16, 0.16)
	for side3: float in [-1.0, 1.0]:
		g.box_b("roof_tile_dark", side3 * 8.35 - 0.22, side3 * 8.35 + 0.22, 8.60, 9.25, -0.24, 0.24)
		g.sphere("gold_soft", 0.17, Vector3(side3 * 8.35, 9.30, 0.0), 1.0, 10, 5)
	# 垂脊（四角）
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p0 := Vector3(sx * 2.6, 8.25, sz * 0.2)
			var p1 := Vector3(sx * 9.25, 5.48, sz * 4.4)
			g.cyl_between("roof_tile_dark", p0, p1, 0.13, 6)
	# 匾额“北京大学”（正面朝西 + 背面朝校内）
	w._add_plaque(root, "北京大学", Vector3(0.0, 4.72, 1.90), 4.9, 1.42, "plaque_blue", Color(0.95, 0.80, 0.40), 1.02, 0.0, "gold_soft")
	w._add_plaque(root, "北京大学", Vector3(0.0, 4.72, -1.90), 4.9, 1.42, "plaque_blue", Color(0.95, 0.80, 0.40), 1.02, PI, "gold_soft")
	# 门牌号
	w._add_plaque(root, "海淀区颐和园路5号", Vector3(3.6, 1.85, 1.84), 2.4, 0.42, "plaque_black", Color(0.92, 0.90, 0.82), 0.20, 0.0, "gold_soft")
	# 抱鼓石
	for side4: float in [-1.0, 1.0]:
		g.box("pale_stone", Vector3(0.55, 0.85, 0.34), Vector3(side4 * 2.86, 0.90, 1.78))
		g.cyl("pale_stone", 0.46, 0.46, 0.34, Vector3(side4 * 2.86, 1.45, 1.78), 16, 0.0, 0.0, PI * 0.5)
	g.commit(root, "PkuWestGateMesh", true)
	# 碰撞：两翼墙（明间通道留空）
	var rp := Vector3(-164.0, 0.0, 230.0)
	for side5: float in [-1.0, 1.0]:
		var mx := side5 * 5.25
		w._add_box_collider(_lc(rp, -PI * 0.5, mx, 2.5, 0.0), Vector3(5.9, 5.0, 4.0), -PI * 0.5)
		# 明间柱子
		for cz2: float in [-1.45, 1.45]:
			w._add_cyl_collider(_lc(rp, -PI * 0.5, side5 * 2.32, 2.6, cz2), 0.55, 5.2)
	# 石狮：外侧一对面朝西，内侧一对面朝东
	var lg := Geo.new(w.mats.d)
	YmyDistrict._lion(lg, -169.6, 233.4, -PI * 0.5, 1.22)
	YmyDistrict._lion(lg, -169.6, 226.6, -PI * 0.5, 1.22)
	YmyDistrict._lion(lg, -158.6, 232.6, PI * 0.5, 1.05)
	YmyDistrict._lion(lg, -158.6, 227.4, PI * 0.5, 1.05)
	lg.commit(w.props_root, "PkuGateLions", true)
	# 门口导览牌
	var ig := Geo.new(w.mats.d)
	YmyPark._info_board(w, ig, -175.0, 242.0, 0.0, "北京大学", "北京大学创办于 1898 年，初名京师大学堂。西校门原为燕京大学校友于 1926 年捐资兴建，古典三开间朱门灰瓦，是北大最具代表性的校门。")
	YmyPark._kiosk(w, ig, Vector3(-173.2, 0.0, 217.0), PI, "保卫部", "入校登记 · 参观咨询")
	ig.commit(w.props_root, "PkuGateKiosk", true)


# ============================================================ 北京大学 北门

static func _build_north_gate(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	var gz := 170.0
	for side: float in [-1.0, 1.0]:
		var px: float = -34.0 + side * 4.3
		g.box_b("red_brick", px - 1.05, px + 1.05, 0.0, 4.9, gz - 0.95, gz + 0.95)
		g.box_b("pale_stone", px - 1.18, px + 1.18, 0.0, 0.9, gz - 1.08, gz + 1.08)
		g.box_b("pale_stone", px - 1.18, px + 1.18, 4.75, 5.05, gz - 1.08, gz + 1.08)
		g.sphere("gold_soft", 0.28, Vector3(px, 5.34, gz), 1.0, 12, 6)
		# 铁艺门扇由 auto_gates.gd 安装。
		w._add_box_collider(Vector3(px, 2.45, gz), Vector3(2.15, 4.9, 1.95))
	# 门楣
	g.box_b("cream_stone", -39.2, -28.8, 4.1, 4.95, gz - 0.85, gz + 0.85)
	g.box_b("pale_stone", -39.5, -28.5, 4.95, 5.18, gz - 1.05, gz + 1.05)
	g.push_tr(Vector3(-34.0, 0.0, gz), 0.0)
	Arch.roof(g, 13.0, 4.6, 5.2, 7.0, "roof_tile_gray", "red_brick", 0.85, 0.24, true)
	g.pop()
	g.box_b("roof_tile_dark", -39.6, -28.4, 6.94, 7.26, gz - 0.15, gz + 0.15)
	# 门旁翼墙衔接
	for side2: float in [-1.0, 1.0]:
		var x0: float = -34.0 + side2 * 5.2
		var x1: float = -34.0 + side2 * 6.2
		g.box_b("wall_red", minf(x0, x1), maxf(x0, x1), 0.0, 4.2, gz - 0.5, gz + 0.5)
		g.box_b("roof_tile_gray", minf(x0, x1) - 0.2, maxf(x0, x1) + 0.2, 4.2, 4.48, gz - 0.8, gz + 0.8)
	g.commit(w.props_root, "PkuNorthGate", true)
	w._add_plaque(w.props_root, "北京大学", Vector3(-34.0, 4.58, gz + 0.87), 5.4, 0.92, "plaque_blue", Color(0.95, 0.80, 0.40), 0.62, 0.0, "gold_soft")
	w._add_plaque(w.props_root, "北京大学", Vector3(-34.0, 4.58, gz - 0.87), 5.4, 0.92, "plaque_blue", Color(0.95, 0.80, 0.40), 0.62, PI, "gold_soft")
	# 北门内小广场
	w._add_path(-39.0, -29.0, 170.5, 176.0, "plaza_light")


# ============================================================ 未名湖

static func _build_lake(w: CampusWorld) -> void:
	var c := Vector2(-64.0, 262.0)
	var r := Vector2(38.0, 26.0)
	var ir := Vector2(6.3, 4.4)
	# 湖面（环形水面）与湖心岛
	w.flat_geo.ellipse_ring("water", c, r, ir, 0.105, 110)
	# 岸边草坡与石岸
	w.flat_geo.ellipse_ring("grass", c, r + Vector2(2.2, 1.9), r, 0.075, 100)
	w.flat_geo.ellipse_ring("curb", c, r + Vector2(0.85, 0.82), r, 0.155, 96)
	# 湖心岛
	w.flat_geo.disc("grass", c, ir, 0.44, 0.34, 40)
	w.flat_geo.ellipse_ring("main_stone", c, ir + Vector2(0.4, 0.34), ir, 0.46, 44)
	w.map_data["waters"].append({"c": c, "r": r, "island": ir, "name": "weiming_lake"})
	w.map_data["lawns"].append(Rect2(-88.0, -40.0, 48.0, 32.0))
	# 湖岸碰撞（整圈封闭，游鱼和柳树在岸上）
	HdUtil.ellipse_wall_gap(w, c, r + Vector2(0.32, 0.32), 72, [])
	# 湖心岛景物
	var g := Geo.new(w.mats.d)
	# 岛石与翻尾石鱼
	g.blob("lake_rock", Vector3(c.x - 2.4, 0.65, c.y + 1.2), Vector3(1.7, 1.1, 1.3), 12, 6)
	g.blob("lake_rock", Vector3(c.x + 2.8, 0.58, c.y - 1.1), Vector3(1.2, 0.75, 1.0), 10, 5)
	g.cyl("main_stone", 0.95, 1.1, 0.6, Vector3(c.x + 0.6, 0.44, c.y + 1.9), 16)
	# 翻尾石鱼（青铜色）
	g.blob("gold_soft", Vector3(c.x + 0.6, 1.42, c.y + 1.9), Vector3(0.42, 0.62, 1.15), 12, 6)
	g.box("gold_soft", Vector3(0.5, 0.95, 0.18), Vector3(c.x + 0.6, 1.68, c.y + 2.92), 0.0, 0.45, 0.0)
	# 临湖石舫（湖东南岸）
	var bx := -34.0
	var bz := 286.2
	g.box("pale_stone", Vector3(7.2, 0.7, 2.9), Vector3(bx, 0.35, bz))
	g.box("main_stone", Vector3(6.2, 0.55, 2.3), Vector3(bx, 0.92, bz))
	g.box("wood_dark", Vector3(3.8, 1.9, 1.9), Vector3(bx - 0.6, 2.1, bz))
	g.box("roof_tile_gray", Vector3(4.5, 0.28, 2.5), Vector3(bx - 0.6, 3.2, bz))
	for fx in [-2.2, 1.0]:
		g.cyl("wood_dark", 0.10, 0.10, 1.9, Vector3(bx + fx, 1.1, bz + 0.8), 8)
		g.cyl("wood_dark", 0.10, 0.10, 1.9, Vector3(bx + fx, 1.1, bz - 0.8), 8)
	g.commit(w.props_root, "WeimingLakeIsland", true)
	# 湖畔四角亭（东南岸，静园北侧）
	var pg := Geo.new(w.mats.d)
	Arch.pavilion(pg, -24.0, 282.0, 0.30, 2.2, 2.9, 1.7, "wall_red", "roof_tile_gray", "gold_soft", 0.75, 0.28, false)
	w._add_path(-28.5, -19.5, 278.0, 286.0, "plaza_light")
	pg.commit(w.props_root, "WeimingLakePavilion", true)
	# 湖畔带文字说明牌（构建在 props）
	var ig := Geo.new(w.mats.d)
	YmyPark._info_board(w, ig, -56.0, 226.6, 0.0, "未名湖", "未名湖是北京大学校园内最大的人工湖，原为燕京大学规划的水系核心。湖心岛、翻尾石鱼与湖畔博雅塔共同构成“一塔湖图”的经典景致。")
	YmyPark._info_board(w, ig, -95.2, 258.0, -PI * 0.5, "翻尾石鱼", "湖畔的翻尾石鱼为圆明园遗物，因造型奇异成为未名湖畔的标志性景物之一。")
	ig.commit(w.props_root, "WeimingLakeBoards", true)


# ============================================================ 博雅塔

static func _build_boya_pagoda(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	var bx := -22.0
	var bz := 244.0
	# 须弥座台基
	g.box_b("main_stone", bx - 6.2, bx + 6.2, 0.0, 0.75, bz - 6.2, bz + 6.2)
	g.box_b("pale_stone", bx - 5.4, bx + 5.4, 0.75, 1.15, bz - 5.4, bz + 5.4)
	g.box_b("main_stone", bx - 4.8, bx + 4.8, 1.15, 1.55, bz - 4.8, bz + 4.8)
	# 台基四角望柱
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			g.box("pale_stone", Vector3(0.34, 1.0, 0.34), Vector3(bx + sx * 5.1, 1.65, bz + sz * 5.1))
			g.sphere("pale_stone", 0.20, Vector3(bx + sx * 5.1, 2.25, bz + sz * 5.1), 1.0, 10, 5)
	# 一层塔身（八角）
	var y := 1.55
	g.cyl("tower_brick", 3.95, 4.3, 4.7, Vector3(bx, y, bz), 8)
	# 四面券门（木门）
	for dir in [[4.24, 0.0], [-4.24, 0.0], [0.0, 4.24], [0.0, -4.24]]:
		var dx: float = dir[0]
		var dz: float = dir[1]
		g.box("wood_dark", Vector3(1.35 if dz != 0.0 else 0.34, 2.55, 0.34 if dz != 0.0 else 1.35), Vector3(bx + dx, y + 1.32, bz + dz))
		g.box("gold_soft", Vector3(1.55 if dz != 0.0 else 0.38, 0.16, 0.38 if dz != 0.0 else 1.55), Vector3(bx + dx, y + 2.68, bz + dz))
	# 一层腰檐
	g.cyl("roof_tile_gray", 5.15, 4.35, 0.52, Vector3(bx, y + 4.55, bz), 8)
	g.cyl("roof_tile_dark", 5.22, 5.16, 0.10, Vector3(bx, y + 4.42, bz), 8)
	g.box("tower_brick", Vector3(8.0, 0.28, 8.0), Vector3(bx, y + 4.80, bz), PI * 0.125)
	y += 5.08
	# 2—13 层密檐
	var tops: Array = []
	for i in range(12):
		var f := float(i) / 11.0
		var r_top := lerpf(3.48, 1.68, f)
		var r_bot := r_top + 0.05
		var lh := lerpf(2.02, 1.36, f)
		# 塔身
		g.cyl("tower_brick", r_top, r_bot, lh, Vector3(bx, y, bz), 8)
		# 壁面盲窗（四面小方框）
		for a in [0.0, PI * 0.5, PI, PI * 1.5]:
			var wxp := bx + cos(a) * (r_top + 0.02)
			var wzp := bz + sin(a) * (r_top + 0.02)
			g.box("pale_stone", Vector3(0.52, lh * 0.42, 0.10) if absf(sin(a)) > 0.5 else Vector3(0.10, lh * 0.42, 0.52), Vector3(wxp, y + lh * 0.55, wzp))
		# 密檐（挑出灰瓦）
		var ey := y + lh
		g.cyl("roof_tile_gray", r_top + 1.05, r_top + 0.10, 0.40, Vector3(bx, ey - 0.02, bz), 8)
		g.cyl("roof_tile_dark", r_top + 1.10, r_top + 1.04, 0.09, Vector3(bx, ey - 0.10, bz), 8)
		y = ey + 0.38
		tops.append(r_top)
	# 塔顶攒尖与铁刹
	g.cyl("roof_tile_gray", 0.22, 2.15, 2.55, Vector3(bx, y, bz), 8)
	y += 2.55
	g.cyl("gold_soft", 0.08, 0.42, 0.55, Vector3(bx, y, bz), 10)
	y += 0.55
	g.cyl("gold_soft", 0.055, 0.12, 3.7, Vector3(bx, y, bz), 8)
	for k in range(5):
		g.torus("gold_soft", 0.28 - float(k) * 0.035, 0.055, Vector3(bx, y + 0.35 + float(k) * 0.62, bz), Basis.IDENTITY, 14, 6)
	g.sphere("gold_soft", 0.24, Vector3(bx, y + 3.86, bz), 1.0, 10, 6)
	g.commit(w.props_root, "BoyaPagoda", true)
	# 碰撞
	w._add_cyl_collider(Vector3(bx, 3.0, bz), 5.3, 6.0)
	w._add_box_collider(Vector3(bx, 0.8, bz), Vector3(12.4, 1.6, 12.4))
	# 塔前铺装与说明牌
	w._add_path(-28.0, -16.0, 249.5, 256.0, "plaza_light")
	w._add_path(-25.0, -19.0, 256.0, 292.0, "path_light")
	var ig := Geo.new(w.mats.d)
	YmyPark._info_board(w, ig, -28.4, 252.2, PI, "博雅塔", "博雅塔建于 1924 年，原为燕京大学供水水塔，仿北京通州燃灯塔形制，十三层八角密檐砖塔，高约 37 米，取“博雅”二字命名。")
	ig.commit(w.props_root, "BoyaBoard", true)
	# 塔身夜景轮廓灯（灯具点位）
	for i in range(4):
		var a2 := float(i) * PI * 0.5 + PI * 0.25
		YmyDistrict._street_light(w, bx + cos(a2) * 8.2, bz + sin(a2) * 8.2)


# ============================================================ 图书馆与楼群

static func _build_library(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	HdUtil.tower(w, g, -96.0, -42.0, 184.0, 210.0, 23.0, "cream_stone", "glass_cool", {
		"style": "classic", "face": "s", "name": "北京大学图书馆", "sign": "北京大学图书馆", "sign_panel_mat": "sign_blue",
		"sign_gh": 1.25, "base_h": 5.6, "trim": "pale_stone", "crown_h": 1.4, "map_color": Color(0.62, 0.55, 0.46)})
	# 传统大屋顶（重檐绿瓦）
	g.push_tr(Vector3(-69.0, 0.0, 197.0), 0.0)
	Arch.roof(g, 56.4, 28.0, 24.55, 28.2, "roof_green", "cream_stone", 1.05, 0.26, true)
	g.box_b("roof_green_glaze", -25.4, 25.4, 28.12, 28.44, -0.18, 0.18)
	# 入口门廊柱
	for i in range(6):
		var cx := -11.0 + float(i) * 4.4
		g.cyl("pale_stone", 0.42, 0.48, 5.2, Vector3(cx, 0.0, 15.9), 14)
		g.box_b("pale_stone", cx - 0.62, cx + 0.62, 0.0, 0.42, 15.3, 16.5)
	g.box_b("pale_stone", -12.6, 12.6, 5.2, 5.75, 14.9, 17.4)
	g.box_b("roof_green", -13.4, 13.4, 5.75, 6.05, 14.2, 18.0)
	for i in range(3):
		g.box_b("pale_stone", -10.0 - float(i) * 0.6, 10.0 + float(i) * 0.6, 0.0, 0.16 + float(i) * 0.16, 16.6 + float(i) * 0.55, 17.2 + float(i) * 0.55)
	g.pop()
	g.commit(w.props_root, "PkuLibrary", true)


static func _build_buildings(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	# 静园草坪及周边矮楼（先铺草，后建楼）
	w._add_path(-98.0, -30.0, 298.0, 304.0, "path_light")
	w._add_path(-98.0, -30.0, 340.0, 346.0, "path_light")
	w._add_path(-94.0, -88.0, 304.0, 340.0, "path_light")
	w._add_path(-40.0, -34.0, 304.0, 340.0, "path_light")
	w._add_path(-40.0, -14.0, 324.0, 330.0, "path_light")
	w._flat_rect("grass", -88.0, -40.0, 306.0, 338.0, 0.088)
	w.map_data["lawns"].append(Rect2(-88.0, -40.0, 48.0, 32.0))
	# 静园草坪题字石
	g.push_tr(Vector3(-64.0, 0.0, 323.5), 0.0)
	g.blob("lake_rock", Vector3(0.0, 0.45, 0.0), Vector3(2.3, 0.72, 0.8), 12, 6)
	g.pop()
	HdUtil.text(w, "静园草坪", Vector3(-64.0, 0.72, 324.42), 0.52, Color(0.92, 0.80, 0.50), 0.0, "serif_bold", 5, Color(0.10, 0.08, 0.05, 0.75))
	w._add_box_collider(Vector3(-64.0, 0.45, 323.5), Vector3(4.4, 0.9, 1.6))

	# 静园二院 / 三院（中西合璧小楼）
	HdUtil.tower(w, g, -110.0, -94.0, 306.0, 319.0, 9.0, "red_brick", "glass_cool", {
		"style": "classic", "face": "e", "name": "静园二院", "sign": "静园二院", "sign_panel_mat": "sign_blue", "sign_gh": 0.55,
		"base_h": 3.4, "trim": "pale_stone", "sign_panel": false, "crown_h": 0.9, "map_color": Color(0.55, 0.42, 0.36)})
	HdUtil.tower(w, g, -110.0, -94.0, 325.0, 338.0, 9.0, "red_brick", "glass_cool", {
		"style": "classic", "face": "e", "name": "静园三院", "sign": "静园三院", "sign_panel_mat": "sign_blue", "sign_gh": 0.55,
		"base_h": 3.4, "trim": "pale_stone", "sign_panel": false, "crown_h": 0.9, "map_color": Color(0.55, 0.42, 0.36)})

	# 理科楼群
	HdUtil.tower(w, g, -152.0, -106.0, 190.0, 224.0, 20.0, "red_brick", "glass_cool", {
		"style": "classic", "face": "e", "name": "理科楼群", "sign": "理科楼群", "sign_panel_mat": "sign_blue", "sign_gh": 1.05,
		"base_h": 4.4, "trim": "pale_stone", "map_color": Color(0.55, 0.42, 0.36)})
	# 文史楼
	HdUtil.tower(w, g, -152.0, -114.0, 256.0, 288.0, 18.0, "red_brick", "glass_cool", {
		"style": "classic", "face": "e", "name": "文史楼", "sign": "文史楼", "sign_panel_mat": "sign_blue", "sign_gh": 0.95,
		"base_h": 4.2, "trim": "pale_stone", "map_color": Color(0.55, 0.42, 0.36)})
	# 哲学楼
	HdUtil.tower(w, g, -152.0, -114.0, 306.0, 334.0, 16.0, "red_brick", "glass_cool", {
		"style": "classic", "face": "e", "name": "哲学楼", "sign": "哲学楼", "sign_panel_mat": "sign_blue", "sign_gh": 0.9,
		"base_h": 4.0, "trim": "pale_stone", "map_color": Color(0.55, 0.42, 0.36)})
	# 经济学院
	HdUtil.tower(w, g, -14.0, 16.0, 268.0, 298.0, 20.0, "cream_stone", "glass_cool", {
		"style": "classic", "face": "w", "name": "经济学院", "sign": "经济学院", "sign_panel_mat": "sign_blue", "sign_gh": 0.9,
		"base_h": 4.6, "trim": "pale_stone", "map_color": Color(0.62, 0.55, 0.46)})
	# 第一教学楼
	HdUtil.tower(w, g, -14.0, 16.0, 306.0, 338.0, 18.0, "gray_brick", "glass_cool", {
		"style": "classic", "face": "w", "name": "第一教学楼", "sign": "第一教学楼", "sign_panel_mat": "sign_blue", "sign_gh": 0.85,
		"base_h": 4.2, "trim": "pale_stone", "map_color": Color(0.50, 0.50, 0.48)})
	# 李兆基人文学苑（南侧四合院式小院，红柱灰瓦）
	HdUtil.tower(w, g, -92.0, -46.0, 352.0, 366.0, 11.0, "red_brick", "glass_cool", {
		"style": "classic", "face": "n", "name": "人文学苑", "sign": "人文学苑", "sign_panel_mat": "sign_blue", "sign_gh": 0.7,
		"base_h": 3.8, "trim": "pale_stone", "crown_h": 0.9, "map_color": Color(0.55, 0.42, 0.36)})
	# 燕南园小屋（东南角草坪中的几栋小楼）
	HdUtil.tower(w, g, -42.0, -22.0, 348.0, 362.0, 7.5, "gray_brick", "glass_cool", {
		"style": "classic", "face": "n", "name": "燕南园", "sign": "", "base_h": 3.2, "trim": "pale_stone", "crown_h": 0.8,
		"map_color": Color(0.52, 0.48, 0.42)})
	# 未名湖北侧：全斋 / 临湖轩
	HdUtil.tower(w, g, -100.0, -84.0, 174.0, 180.0, 6.5, "red_brick", "glass_cool", {
		"style": "classic", "face": "s", "name": "临湖轩", "sign": "", "base_h": 3.0, "trim": "pale_stone", "crown_h": 0.8,
		"map_color": Color(0.55, 0.42, 0.36)})
	# 东侧学生宿舍楼（两栋，给校园以纵深）
	HdUtil.tower(w, g, -6.0, 16.0, 180.0, 204.0, 24.0, "cream_stone", "glass_cool", {
		"style": "strip", "face": "w", "name": "学生宿舍30楼", "sign": "", "base_h": 4.0, "trim": "pale_stone", "map_color": Color(0.58, 0.52, 0.44)})
	HdUtil.tower(w, g, -6.0, 16.0, 218.0, 252.0, 22.0, "facade_warm", "glass_cool", {
		"style": "residential", "face": "w", "name": "学生宿舍31楼", "sign": "", "base_h": 4.0, "trim": "pale_stone", "map_color": Color(0.58, 0.52, 0.44)})
	# 未名湖西南：民主楼 / 俄文楼
	HdUtil.tower(w, g, -152.0, -122.0, 228.0, 248.0, 13.0, "red_brick", "glass_cool", {
		"style": "classic", "face": "e", "name": "民主楼", "sign": "民主楼", "sign_panel_mat": "sign_blue", "sign_gh": 0.7,
		"base_h": 3.8, "trim": "pale_stone", "crown_h": 0.9, "map_color": Color(0.55, 0.42, 0.36)})
	HdUtil.tower(w, g, -152.0, -122.0, 214.0, 224.0, 11.0, "gray_brick", "glass_cool", {
		"style": "classic", "face": "e", "name": "俄文楼", "sign": "俄文楼", "sign_panel_mat": "sign_blue", "sign_gh": 0.6,
		"base_h": 3.4, "trim": "pale_stone", "crown_h": 0.9, "map_color": Color(0.55, 0.42, 0.36)})
	g.commit(w.props_root, "PkuBuildingsExtra", true)


# ============================================================ 校内道路

static func _build_paths(w: CampusWorld) -> void:
	# 西校门内东西主轴（直达图书馆南广场）
	w._add_path(-164.0, -96.0, 227.0, 233.0, "path_light")
	# 图书馆南广场
	w._add_path(-94.0, -38.0, 212.0, 228.0, "plaza")
	# 北门内南北路（避开图书馆与宿舍楼）
	w._add_path(-37.0, -31.0, 170.5, 212.0, "path_light")
	# 广场 ↔ 未名湖环湖路
	w._add_path(-67.0, -61.0, 211.0, 231.0, "path_light")
	# 环湖路（椭圆环）
	w._add_ellipse_path(Vector2(-64.0, 262.0), Vector2(44.0, 32.0), Vector2(40.5, 29.0), "paving", 0.065)
	# 环湖路 ↔ 静园草坪
	w._add_path(-67.0, -61.0, 293.0, 302.0, "path_light")
	# 静园草坪周边环路（补西侧与南侧相接）
	w._add_path(-34.0, -30.0, 304.0, 324.0, "path_light")
	# 未名湖东侧 ↔ 图书馆广场连接
	w._add_path(-38.0, -32.0, 228.0, 232.0, "path_light")
	# 静园 ↔ 东侧教学楼
	w._add_path(-34.0, 16.0, 299.0, 304.0, "path_light")
	# 博雅塔周边
	w._add_path(-30.0, -14.0, 238.0, 250.0, "plaza_light")
	# 理学院内小径（东西向贯穿）
	w._add_path(-104.0, -96.0, 202.0, 208.0, "path_light")
	# 文史楼与哲学楼之间通道
	w._add_path(-114.0, -96.0, 292.0, 298.0, "path_light")
	# 南侧院落步道
	w._add_path(-94.0, -42.0, 346.0, 350.5, "path_light")
	w._add_path(-88.0, -82.0, 338.0, 352.0, "path_light")
	w._add_path(-52.0, -46.0, 338.0, 352.0, "path_light")


# ============================================================ 校园家具

static func _on_path(w: CampusWorld, x: float, z: float, margin: float = 0.9) -> bool:
	var p := Vector2(x, z)
	for pr in w.map_data["paths"]:
		var r: Rect2 = pr["rect"]
		if r.grow(margin).has_point(p):
			return true
	for el in w.map_data["ellipses"]:
		var c: Vector2 = el["c"]
		var outer: Vector2 = el["outer"]
		var inner: Vector2 = el["inner"]
		var k := pow((x - c.x) / outer.x, 2.0) + pow((z - c.y) / outer.y, 2.0)
		var ki := pow((x - c.x) / inner.x, 2.0) + pow((z - c.y) / inner.y, 2.0)
		if k <= 1.0 and ki >= 1.0:
			return true
	return false


static func _build_props(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	# 环湖路外侧长椅、垃圾桶
	for i in range(10):
		var a := float(i) / 10.0 * TAU + 0.31
		var bx := -64.0 + cos(a) * 47.0
		var bz := 262.0 + sin(a) * 35.0
		if _on_path(w, bx, bz, 1.0):
			continue
		if HdEast._tree_ok(w, bx, bz, 0.2):
			Arch.bench(g, bx, bz, -a + PI * 0.5)
	for a2 in [0.6, 2.1, 3.7, 5.2]:
		var tx := -64.0 + cos(a2) * 45.6
		var tz := 262.0 + sin(a2) * 33.6
		YmyDistrict._trash_bin(g, tx, tz, 0.0)
	# 静园草坪周边长椅与书卷雕塑
	for bx2 in [-80.0, -64.0, -48.0]:
		Arch.bench(g, bx2, 301.3, PI)
		Arch.bench(g, bx2, 342.8, 0.0)
	# 西校门内自行车棚与共享单车
	w._add_path(-160.0, -140.0, 222.0, 226.0, "plaza_light")
	HdUtil.bike_row(w, g, -150.0, 233.8, 0.0, 12, 0.72)
	HdUtil.bike_row(w, g, -140.0, 224.8, PI, 10, 0.72)
	# 北门内单车
	HdUtil.bike_row(w, g, -41.0, 178.0, PI * 0.5, 8, 0.72)
	# 湖畔灯笼路灯
	for a3 in [0.0, 0.8, 1.6, 2.4, 3.2, 4.0, 4.8, 5.6]:
		var lx := -64.0 + cos(a3) * 42.2
		var lz := 262.0 + sin(a3) * 30.6
		YmyDistrict._street_light(w, lx, lz)
	# 静园草坪与主轴路灯
	for lx2 in [-152.0, -132.0, -112.0]:
		YmyDistrict._street_light(w, lx2, 226.0)
		YmyDistrict._street_light(w, lx2, 234.2)
	g.commit(w.props_root, "PkuProps", true)


# ============================================================ 植被

static func _try(w: CampusWorld, kind: String, x: float, z: float, s: float = 0.85) -> void:
	if x > -162.0 and x < 18.0 and z > 172.0 and z < 366.0:
		HdEast._try_tree(w, kind, x, z, s, 1.4)


static func _plant_trees(w: CampusWorld) -> void:
	# 环湖垂柳（避开博雅塔与建筑、道路）
	for i in range(34):
		var a := float(i) / 34.0 * TAU
		if a > TAU - 0.72 or a < 0.05:
			continue
		var rr := Vector2(49.5, 37.5)
		var tx := -64.0 + cos(a) * rr.x
		var tz := 262.0 + sin(a) * rr.y
		_try(w, "willow" if i % 3 != 0 else "blossom", tx, tz, 0.78 + float(i % 3) * 0.07)
	# 湖心岛垂柳
	YmyDistrict.add_tree(w, "willow", -67.2, 259.6, 0.55)
	YmyDistrict.add_tree(w, "willow", -61.2, 264.6, 0.48)
	# 西校门内银杏夹道
	for i in range(7):
		var gx := -158.0 + float(i) * 9.0
		_try(w, "ginkgo", gx, 223.8, 0.86)
		_try(w, "ginkgo", gx + 4.0, 236.4, 0.82)
	# 图书馆前雪松
	for sx in [-90.0, -80.0, -50.0, -42.0]:
		_try(w, "pine", sx, 214.0 if sx < -60.0 else 214.5, 0.72)
	# 静园草坪四周
	for p in [[-86.0, 308.0], [-42.0, 308.0], [-86.0, 336.0], [-42.0, 336.0], [-78.0, 306.8], [-50.0, 337.2], [-64.0, 306.8]]:
		_try(w, "blossom" if int(absf(p[0])) % 3 == 0 else "ginkgo", p[0], p[1], 0.72)
	for p2 in [[-74.0, 321.0], [-54.0, 318.0], [-60.0, 331.0]]:
		_try(w, "round", p2[0], p2[1], 0.66)
	# 博雅塔周边松柏
	for p3 in [[-31.0, 238.0], [-13.0, 251.0], [-14.0, 236.0], [-30.0, 258.0]]:
		_try(w, "pine", p3[0], p3[1], 0.7)
	# 北大校园散布乔木（多次采样，避开道路、水面与建筑）
	var rng := YmyDistrict.rng
	var kinds := ["ginkgo", "round", "plane", "pine", "blossom", "willow", "autumn", "juniper"]
	for i in range(190):
		var tx2 := rng.randf_range(-160.0, 17.0)
		var tz2 := rng.randf_range(174.0, 364.0)
		_try(w, kinds[i % kinds.size()], tx2, tz2, rng.randf_range(0.72, 1.05))
	# 西门外广场树阵
	for p4 in [[-180.0, 220.0], [-180.0, 240.0], [-168.0, 245.0], [-168.0, 215.0]]:
		HdEast._try_tree(w, "ginkgo", p4[0], p4[1], 0.8, 1.2)


# ============================================================ 行人

static func _build_people(w: CampusWorld) -> void:
	var tops := ["cloth_navy", "cloth_white", "cloth_denim", "cloth_red", "cloth_green", "cloth_yellow", "cloth_black", "cloth_pink", "cloth_khaki"]
	var bots := ["cloth_denim", "cloth_black", "cloth_khaki", "cloth_navy", "cloth_black"]
	var rng := YmyDistrict.rng
	var routes: Array = [
		# 西校门主轴
		[-160.0, 230.0, -100.0, 230.0, 1.2], [-110.0, 231.5, -160.0, 231.5, 1.15], [-150.0, 228.2, -98.0, 228.2, 1.1],
		# 图书馆广场与北门路
		[-90.0, 219.0, -44.0, 219.0, 1.15], [-48.0, 223.0, -88.0, 223.0, 1.1], [-34.0, 175.0, -34.0, 209.0, 1.2], [-34.0, 208.0, -34.0, 172.0, 1.12],
		# 未名湖环湖（八段折线）
		[-64.0, 231.5, -34.0, 240.0, 1.0], [-34.0, 240.0, -22.0, 262.0, 1.0], [-22.0, 262.0, -34.0, 284.0, 0.95],
		[-64.0, 291.0, -34.0, 284.0, 1.0], [-64.0, 231.5, -94.0, 240.0, 1.0], [-94.0, 240.0, -106.0, 262.0, 0.95],
		[-106.0, 262.0, -94.0, 284.0, 1.0], [-94.0, 284.0, -64.0, 291.0, 0.95], [-84.0, 232.0, -44.0, 232.0, 0.9],
		[-80.0, 290.0, -46.0, 290.0, 0.9],
		# 静园草坪与周边
		[-66.0, 296.0, -66.0, 343.0, 1.05], [-60.0, 342.0, -60.0, 298.0, 1.1], [-94.0, 330.0, -36.0, 330.0, 1.1],
		[-50.0, 312.0, -12.0, 312.0, 1.1], [-30.0, 252.0, -30.0, 296.0, 1.05],
		# 博雅塔
		[-24.0, 250.0, -12.0, 262.0, 0.95], [-12.0, 262.0, -24.0, 250.0, 0.9],
	]
	for r in routes:
		var ax: float = r[0]
		var az: float = r[1]
		var bx: float = r[2]
		var bz: float = r[3]
		var sp: float = r[4]
		var top: String = tops[rng.randi_range(0, tops.size() - 1)]
		var bot: String = bots[rng.randi_range(0, bots.size() - 1)]
		var opt := {"bag": rng.randf() < 0.7, "long_hair": rng.randf() < 0.4, "bag_mat": "cloth_black" if rng.randf() < 0.6 else "cloth_khaki"}
		YmyDistrict.add_walker(w, ax, az, bx, bz, top, bot, sp * rng.randf_range(0.9, 1.1), opt)
	# 静园草坪与湖畔读书、野餐的学生（静态、微动）
	var spots := [[-78.0, 314.0], [-54.0, 316.0], [-68.0, 326.0], [-52.0, 332.0], [-76.0, 333.0], [-64.0, 310.5]]
	for i in range(spots.size()):
		var sp2: Array = spots[i]
		var top2: String = tops[rng.randi_range(0, tops.size() - 1)]
		var bot2: String = bots[rng.randi_range(0, bots.size() - 1)]
		YmyDistrict.add_walker(w, sp2[0], sp2[1], sp2[0] + 0.5, sp2[1] + 0.3, top2, bot2, 0.015, {"bag": i % 2 == 0})
	# 草坪上的野餐布
	var g := Geo.new(w.mats.d)
	g.box("cloth_red", Vector3(2.2, 0.03, 1.6), Vector3(-72.0, 0.11, 318.0), 0.4)
	g.box("cloth_white", Vector3(1.4, 0.035, 1.2), Vector3(-56.0, 0.11, 331.0), -0.3)
	g.commit(w.props_root, "JingyuanPicnic", true)
