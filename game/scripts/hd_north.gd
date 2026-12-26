class_name HdNorth
extends RefCounted
## 上地信息产业基地 / 中关村软件园：地铁13号线高架上地站、企业总部楼群、上地公园、上地嘉园、华联广场与小吃亭。

const ST_CX := -386.0
const ST_Z1 := -493.0
const ST_Z2 := -447.0
const ST_ZC := -470.0
const PARK_L := Vector2(-324.0, -552.0)
const PARK_LR := Vector2(26.0, 14.0)
const PARK_LI := Vector2(7.0, 4.0)


static func build(w: CampusWorld) -> void:
	_build_station(w)
	_build_west_blocks(w)
	_build_east_blocks(w)
	_build_huolian_plaza(w)
	_build_shangdi_park(w)
	_build_residential(w)
	_plant_trees(w)
	_build_people(w)


# ============================================================ 地铁13号线 · 上地站

static func _build_station(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	var cx := ST_CX
	var z1 := ST_Z1
	var z2 := ST_Z2
	# —— 高架桥面（北段 z -700..-493，南段 -447..-292，南端落地引桥至 -250）——
	for seg in [[-700.0, z1], [z2, -292.0]]:
		var a: float = seg[0]
		var b: float = seg[1]
		g.box_b("rail_concrete", cx - 3.7, cx + 3.7, 7.18, 7.56, a, b)
		g.box_b("rail_concrete", cx - 3.86, cx - 3.42, 7.56, 8.24, a, b)
		g.box_b("rail_concrete", cx + 3.42, cx + 3.86, 7.56, 8.24, a, b)
	# 车站段桥面
	g.box_b("rail_concrete", cx - 3.7, cx + 3.7, 7.18, 7.56, z1, z2)
	# 轨道与轨枕
	for seg2 in [[-700.,-292.]]:
		var a2: float = seg2[0]
		var b2: float = seg2[1]
		for rx: float in [-2.39,-.91,.91,2.39]:
			g.box_b("steel_gray", cx + rx - 0.07, cx + rx + 0.07, 7.80, 7.90, a2, b2)
		var zz := a2 + 1.0
		while zz < b2:
			g.box_b("rail_concrete", cx - 3.19, cx + 3.19, 7.60, 7.78, zz - 0.12, zz + 0.12)
			zz += 2.4
	# 南端落地引桥（混凝土阶梯状坡道）
	for i in range(12):
		var t0 := float(i) / 12.0
		var t1 := float(i + 1) / 12.0
		var y0 := 7.18 * (1.0 - t0)
		var y1 := 7.18 * (1.0 - t1)
		g.box_b("rail_concrete", cx - 3.2, cx + 3.2, y1 - 0.9, maxf(y1, 0.05), -292.0 + t0 * 42.0, -292.0 + t1 * 42.0 + 0.05)
		g.box_b("rail_concrete", cx - 3.35, cx - 3.05, y1, maxf(y1, 0.0) + 0.7, -292.0 + t0 * 42.0, -292.0 + t1 * 42.0 + 0.05)
		g.box_b("rail_concrete", cx + 3.05, cx + 3.35, y1, maxf(y1, 0.0) + 0.7, -292.0 + t0 * 42.0, -292.0 + t1 * 42.0 + 0.05)
	# 桥墩（避开车站段）
	var pz := -688.0
	while pz < -294.0:
		if pz < z1 - 8.0 or pz > z2 + 8.0:
			g.cyl("rail_concrete", 1.0, 1.15, 6.4, Vector3(cx, 0.0, pz), 14)
			g.box("rail_concrete", Vector3(7.4, 0.72, 2.2), Vector3(cx, 6.72, pz))
			g.box("steel_gray", Vector3(6.8, 0.14, 1.9), Vector3(cx, 6.28, pz))
			w._add_cyl_collider(Vector3(cx, 3.2, pz), 1.25, 6.4)
		pz += 26.0
	# —— 站台层 ——
	g.box_b("rail_concrete", cx - 9.8, cx - 3.3, 7.56, 8.10, z1, z2)
	g.box_b("rail_concrete", cx + 3.3, cx + 9.8, 7.56, 8.10, z1, z2)
	g.box_b("paving", cx - 9.75, cx - 3.36, 8.10, 8.14, z1, z2)
	g.box_b("paving", cx + 3.36, cx + 9.75, 8.10, 8.14, z1, z2)
	g.box_b("line_yellow", cx - 4.05, cx - 3.78, 8.14, 8.16, z1 + 0.6, z2 - 0.6)
	g.box_b("line_yellow", cx + 3.78, cx + 4.05, 8.14, 8.16, z1 + 0.6, z2 - 0.6)
	# 雨棚立柱与屋顶
	for zc: float in [-478.0, -466.0, -454.0]:
		for sx: float in [cx - 10.4, cx + 10.4]:
			g.cyl("steel_blue", 0.26, 0.30, 8.05, Vector3(sx, 0.0, zc), 12)
			w._add_cyl_collider(Vector3(sx, 4.0, zc), 0.42, 8.0)
	g.box_b("steel_blue", cx - 11.2, cx + 11.2, 13.05, 13.42, z1 - 5.0, z2 + 5.0)
	g.box_b("facade_white", cx - 10.9, cx + 10.9, 13.02, 13.10, z1 - 4.6, z2 + 4.6)
	g.box_b("glass_cool", cx - 9.6, cx + 9.6, 13.42, 13.50, z1 - 3.0, z2 + 3.0)
	for hz: float in [-478.0, -470.0, -462.0]:
		g.box_b("steel_blue", cx - 10.4, cx + 10.4, 12.72, 13.05, float(hz) - 0.25, float(hz) + 0.25)
		g.box_b("lamp_glass", cx - 8.0, cx + 8.0, 12.66, 12.72, float(hz) - 0.16, float(hz) + 0.16)
	# 玻璃围挡
	g.box_b("glass_cool", cx - 9.78, cx - 9.70, 8.14, 10.9, z1 + 1.0, z2 - 1.0)
	g.box_b("glass_cool", cx + 9.70, cx + 9.78, 8.14, 10.9, z1 + 1.0, z2 - 1.0)
	g.box_b("steel_blue", cx - 9.85, cx - 9.65, 10.9, 11.12, z1 + 1.0, z2 - 1.0)
	g.box_b("steel_blue", cx + 9.65, cx + 9.85, 10.9, 11.12, z1 + 1.0, z2 - 1.0)
	# 站台候车座椅
	for bz in [z1 + 6.0, z1 + 20.0, z2 - 20.0, z2 - 6.0]:
		for sx2: float in [cx - 8.8, cx + 8.8]:
			g.box("steel_gray", Vector3(0.45, 0.08, 3.0), Vector3(float(sx2), 8.60, bz))
			g.box("steel_gray", Vector3(0.08, 0.47, 0.08), Vector3(float(sx2), 8.36, float(bz) - 1.2))
			g.box("steel_gray", Vector3(0.08, 0.47, 0.08), Vector3(float(sx2), 8.36, float(bz) + 1.2))
	# —— 西侧楼梯（沿 z 向，x=-394.2，向北上站台；上端 z=-484，下端 z=-506）——
	var wx := -394.2
	var wz_top := -484.0
	for i in range(24):
		var sy := 8.10 - float(i) * 8.10 / 24.0
		g.box_b("rail_concrete", wx - 1.2, wx + 1.2, sy - 0.34, sy, wz_top - float(i + 1) * 0.92, wz_top - float(i) * 0.92)
	for sx3: float in [wx - 1.26, wx + 1.26]:
		g.box("rail_concrete", Vector3(0.20, 1.5, 24.0), Vector3(float(sx3), 4.5, wz_top - 11.6), 0.0, -0.345, 0.0)
		g.box("steel_gray", Vector3(0.06, 0.10, 24.0), Vector3(float(sx3), 5.35, wz_top - 11.6), 0.0, -0.345, 0.0)
	HdEast._stair_collider(w, wx, 2.4, wz_top - 22.0, 0.0, wz_top, 8.10)
	# 西侧高空连廊（平台西缘 → 楼梯顶）
	g.box_b("rail_concrete", -396.2, cx - 3.3, 7.74, 8.10, -489.0, -483.0)
	g.box_b("steel_blue", -396.2, -396.0, 8.10, 9.2, -489.0, -483.0)
	g.box_b("steel_blue", -396.2, cx - 3.3, 8.10, 9.2, -483.2, -483.0)
	g.box_b("steel_blue", -396.2, cx - 3.3, 8.10, 9.2, -489.0, -488.8)
	w._add_cyl_collider(Vector3(-395.6, 3.8, -486.0), 0.35, 7.6)
	g.cyl("steel_blue", 0.22, 0.26, 7.74, Vector3(-395.6, 0.0, -486.0), 12)
	# —— 东侧楼梯（自站台南端 x=-379.5 向南下行，z=-447 → -425）——
	var ex := -379.5
	var ez_top := z2
	for i in range(24):
		var sy2 := 8.10 - float(i) * 8.10 / 24.0
		g.box_b("rail_concrete", ex - 1.2, ex + 1.2, sy2 - 0.34, sy2, ez_top + float(i) * 0.92, ez_top + float(i + 1) * 0.92)
	for sx4: float in [ex - 1.26, ex + 1.26]:
		g.box("rail_concrete", Vector3(0.20, 1.5, 24.0), Vector3(float(sx4), 4.5, ez_top + 11.6), 0.0, 0.345, 0.0)
		g.box("steel_gray", Vector3(0.06, 0.10, 24.0), Vector3(float(sx4), 5.35, ez_top + 11.6), 0.0, 0.345, 0.0)
	HdEast._stair_collider(w, ex, 2.4, ez_top - 0.8, 8.10, ez_top + 22.0, 0.0)
	# 站台 / 桥面 / 连廊碰撞体 + 站台中央防坠挡板
	w._add_box_collider(Vector3(cx - 6.55, 7.82, ST_ZC), Vector3(6.5, 0.64, z2 - z1))
	w._add_box_collider(Vector3(cx + 6.55, 7.82, ST_ZC), Vector3(6.5, 0.64, z2 - z1))
	w._add_box_collider(Vector3(cx, 7.36, ST_ZC), Vector3(7.4, 0.42, z2 - z1))
	w._add_box_collider(Vector3(cx - 3.42, 8.78, ST_ZC), Vector3(0.14, 1.35, z2 - z1))
	w._add_box_collider(Vector3(cx + 3.42, 8.78, ST_ZC), Vector3(0.14, 1.35, z2 - z1))
	w._add_box_collider(Vector3(-394.2, 7.90, -486.0), Vector3(3.8, 0.40, 6.2))
	g.commit(w.props_root, "ShangdiStation", true)
	# 站名牌
	for s in [-1.,1.]:HdUtil.letters(w,"上地  SHANGDI",Vector3(cx+s*11.28,11.8,ST_ZC),1.31,PI*.5*s,"e9e2d1")
	w._add_plaque(w.props_root, "地铁13号线", Vector3(cx - 11.3, 10.3, ST_ZC + 12.0), 4.6, 0.92, "line_yellow", Color(0.10, 0.10, 0.10), 0.52, -PI * 0.5, "black_iron")
	w._add_plaque(w.props_root, "地铁13号线", Vector3(cx + 11.3, 10.3, ST_ZC - 12.0), 4.6, 0.92, "line_yellow", Color(0.10, 0.10, 0.10), 0.52, PI * 0.5, "black_iron")
	# 地面广场与出入口
	w._add_path(-397.0, -372.0, -509.0, -436.0, "plaza_light")
	w._add_path(-386.0, -371.0, -440.0, -420.0, "path_light")
	HdEast._exit_pylon(w, -390.2, -506.8, 0.0, "A口", "地铁13号线 上地站")
	HdEast._exit_pylon(w, -384.8, -427.2, 0.0, "B口", "地铁13号线 上地站")
	# 站前广场家具
	var pg := Geo.new(w.mats.d)
	HdUtil.bike_row(w, pg, -382.0, -505.0, 0.0, 12, 0.72)
	HdUtil.bike_row(w, pg, -374.2, -486.0, PI * 0.5, 9, 0.72)
	HdUtil.bike_row(w, pg, -374.2, -462.0, PI * 0.5, 9, 0.72)
	for bz2 in [-500.0, -480.0, -458.0]:
		Arch.bench(pg, -374.8, bz2, PI * 0.5)
	for tz in [-503.0, -487.0]:
		YmyDistrict._trash_bin(pg, -392.6, tz, 0.0)
		YmyDistrict._trash_bin(pg, -373.0, tz, 0.0)
	YmyPark._info_board(w, pg, -391.8, -452.0, PI * 0.5, "上地信息产业基地", "上地信息产业基地是 1991 年经北京市政府批准建立的高新技术产业基地，被誉为“中国硅谷”的发源地之一。如今聚集了联想、百度、华为等众多科技企业。")
	# 站前小吃亭（煎饼、咖啡、便利店）
	YmyPark._kiosk(w, pg, Vector3(-391.6, 0.0, -493.0), PI * 0.5, "煎饼 · 早点", "杂粮煎饼 · 豆浆 · 小笼包")
	YmyPark._kiosk(w, pg, Vector3(-391.6, 0.0, -464.0), PI * 0.5, "便利蜂", "便利店 · 咖啡 · 热饮")
	YmyPark._kiosk(w, pg, Vector3(-391.4, 0.0, -444.0), PI * 0.5, "咖啡", "现磨咖啡 · 轻食")
	pg.commit(w.props_root, "ShangdiStationPlaza", true)
	# 站台路灯
	YmyDistrict._street_light(w, -376.4, -470.0)
	YmyDistrict._street_light(w, -376.4, -488.0)
	# —— 列车（3 节编组）——
	_add_train_b(w, Vector2(cx, -688.0), Vector2(cx, -300.0), 0.24, 15.0)


static func _add_train_b(w: CampusWorld, a: Vector2, b: Vector2, t0: float, speed: float) -> void:
	var node := Node3D.new()
	node.name = "MetroLine13TrainNorth"
	w.props_root.add_child(node)
	var g := Geo.new(w.mats.d)
	var base_y := 8.02
	for ci in range(3):
		var cz := (float(ci) - 1.0) * 16.9
		g.box("train_white", Vector3(2.86, 2.95, 16.2), Vector3(0.0, base_y + 1.75, cz))
		g.box("train_red", Vector3(2.90, 0.42, 16.22), Vector3(0.0, base_y + 1.45, cz))
		g.box("glass_cool", Vector3(2.90, 0.92, 14.6), Vector3(0.0, base_y + 2.45, cz))
		g.box("train_red", Vector3(2.92, 0.16, 15.2), Vector3(0.0, base_y + 0.52, cz))
		for dx in [-6.0, -2.0, 2.0, 6.0]:
			g.box("steel_gray", Vector3(2.92, 2.0, 0.12), Vector3(0.0, base_y + 1.95, cz + dx))
			g.box("glass_cool", Vector3(2.94, 1.75, 1.25), Vector3(0.0, base_y + 1.92, cz + dx + 0.78))
			g.box("glass_cool", Vector3(2.94, 1.75, 1.25), Vector3(0.0, base_y + 1.92, cz + dx - 0.78))
		g.box("facade_gray", Vector3(1.8, 0.28, 3.4), Vector3(0.0, base_y + 3.36, cz + 4.6))
		g.box("facade_gray", Vector3(1.8, 0.28, 3.4), Vector3(0.0, base_y + 3.36, cz - 4.6))
		for bz in [-6.0, 6.0]:
			g.box("black_iron", Vector3(2.2, 0.42, 2.6), Vector3(0.0, base_y + 0.10, cz + bz))
			for wx2 in [-0.72, 0.72]:
				for wz2 in [-0.9, 0.9]:
					g.cyl("tire", 0.43, 0.43, 0.16, Vector3(wx2 - 0.08, base_y - 0.14, cz + bz + wz2), 14, 0.0, 0.0, PI * 0.5)
		if ci < 2:
			g.box("black_iron", Vector3(2.2, 2.5, 0.6), Vector3(0.0, base_y + 1.75, cz + 8.45))
	g.box("headlight", Vector3(0.5, 0.26, 0.08), Vector3(-0.8, base_y + 1.15, -25.45))
	g.box("headlight", Vector3(0.5, 0.26, 0.08), Vector3(0.8, base_y + 1.15, -25.45))
	g.box("taillight", Vector3(0.5, 0.26, 0.08), Vector3(-0.8, base_y + 1.15, 25.45))
	g.box("taillight", Vector3(0.5, 0.26, 0.08), Vector3(0.8, base_y + 1.15, 25.45))
	g.commit(node, "TrainMeshB", true)
	w.vehicles.append({"node": node, "kind": "rail", "a": a, "b": b, "t": t0, "dir": 1.0, "speed": speed, "y": 0.0})
	var lp := a.lerp(b, t0)
	node.position = Vector3(lp.x, 0.0, lp.y)


# ============================================================ 上地信息路以西楼群

static func _build_west_blocks(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	HdUtil.tower(w, g, -530.0, -494.0, -362.0, -326.0, 46.0, "facade_warm", "glass_bronze", {
		"style": "strip", "face": "e", "name": "神州数码大厦", "sign": "神州数码", "sign_panel_mat": "sign_blue", "sign_gh": 1.25})
	HdUtil.tower(w, g, -486.0, -442.0, -364.0, -324.0, 56.0, "steel_gray", "glass_teal", {
		"style": "curtain", "face": "e", "name": "上地科技大厦", "sign": "上地科技大厦", "sign_panel_mat": "sign_blue", "sign_gh": 1.2, "crown_h": 3.0})
	HdUtil.tower(w, g, -532.0, -498.0, -434.0, -400.0, 42.0, "facade_white", "glass_cool", {
		"style": "strip", "face": "e", "name": "用友大厦", "sign": "用友大厦", "sign_panel_mat": "sign_red", "sign_gh": 1.2})
	HdUtil.tower(w, g, -490.0, -444.0, -436.0, -398.0, 52.0, "steel_gray", "glass_deep", {
		"style": "curtain", "face": "e", "name": "华为北研所", "sign": "华为", "sign_panel_mat": "sign_red", "sign_gh": 1.55, "crown_h": 2.5})
	HdUtil.tower(w, g, -530.0, -494.0, -504.0, -462.0, 50.0, "facade_white", "glass_cool", {
		"style": "curtain", "face": "e", "name": "联想大厦", "sign": "联想大厦", "sign_panel_mat": "sign_blue", "sign_gh": 1.3, "crown_h": 2.5})
	HdUtil.tower(w, g, -486.0, -442.0, -504.0, -464.0, 44.0, "steel_gray", "glass_teal", {
		"style": "curtain", "face": "e", "name": "百度大厦", "sign": "百度大厦", "sign_panel_mat": "sign_blue", "sign_gh": 1.3})
	HdUtil.tower(w, g, -530.0, -494.0, -644.0, -606.0, 38.0, "facade_warm", "glass_bronze", {
		"style": "strip", "face": "e", "name": "方正大厦", "sign": "方正大厦", "sign_panel_mat": "sign_red", "sign_gh": 1.2})
	HdUtil.tower(w, g, -486.0, -442.0, -644.0, -606.0, 54.0, "steel_gray", "glass_deep", {
		"style": "curtain", "face": "e", "name": "上地国际大厦", "sign": "上地国际", "sign_panel_mat": "sign_blue", "sign_gh": 1.25, "crown_h": 3.0})
	g.commit(w.buildings_root, "ShangdiWestBuildings", true)
	# 园区内部小径与停车带（企业之间）
	for pz in [-370.0, -440.0, -508.0, -650.0]:
		w._add_path(-494.0, -486.0, pz, pz + 3.6, "path_light")
	w._add_path(-436.0, -430.0, -650.0, -300.0, "path_light")
	var pg := Geo.new(w.mats.d)
	# 沿内部通道的访客停车位与路灯
	for pz2 in [-350.0, -416.0, -480.0, -548.0, -624.0]:
		HdUtil.bike_row(w, pg, -433.0, pz2, PI * 0.5, 8, 0.70)
		YmyDistrict._street_light(w, -432.0, pz2 + 6.0)
	pg.commit(w.props_root, "ShangdiWestFurniture", true)

	# —— 中关村软件园展示中心 + 入口大门 + 水景 ——
	var sg := Geo.new(w.mats.d)
	HdUtil.tower(w, sg, -532.0, -504.0, -572.0, -532.0, 16.0, "facade_white", "glass_cool", {
		"style": "classic", "face": "e", "name": "中关村软件园展示中心", "sign": "软件园展示中心", "sign_panel_mat": "sign_blue", "sign_gh": 0.85,
		"base_h": 5.0, "trim": "steel_blue", "crown_h": 1.0})
	HdUtil.tower(w, sg, -474.0, -442.0, -574.0, -532.0, 48.0, "steel_gray", "glass_teal", {
		"style": "curtain", "face": "e", "name": "软件园塔楼", "sign": "中关村软件园", "sign_panel_mat": "sign_blue", "sign_gh": 1.05, "crown_h": 3.5})
	# 软件园南入口：索网玻璃采光顶与吊挂内环
	w._add_path(-502.0, -476.0, -582.0, -526.0, "plaza_light")
	# 入口广场（五街北侧）
	w._add_path(-506.0, -472.0, -526.0, -524.0, "plaza")
	var sheet:=w.mats._std("canopy_glass",Color(.42,.69,.72,.24),.18,.31)
	sheet.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	sheet.cull_mode=BaseMaterial3D.CULL_DISABLED
	w.mats._std("ring_steel",Color("618581"),.29,.69)
	var cc:=Vector3(-489,10.64,-529.2)
	for side in [-1.,1.]:
		for t in range(0,5):
			var z:float=-527.9-5.56*t
			var x:float=-489.+side*(12.25 if t>0 else 15.3)
			sg.box("curb",Vector3(2.51,.28,3.04),Vector3(x,.178,z))
			sg.box("garden_hill",Vector3(2.32,.26,2.87),Vector3(x,.216,z))
			sg.box("hedge",Vector3(2.12,.44,2.63),Vector3(x,.51,z))
			YmyDistrict.add_tree(w,"plane" if t%3 else "round",x,z,.73+.031*t)
			w.planting.scatter(x,z,1.1,1.34,18,.47,.91)
	for dx in [-1.,1.]:
		for dz in [-1.,1.]:
			var foot:=Vector3(cc.x+dx*10.24,0.,cc.z+dz*6.46)
			sg.cyl("facade_white",.383,.51,10.81,foot,24)
			sg.cyl("steel_gray",.49,.58,.57,foot,24)
			for y in [1.32,4.54,7.8,9.9,10.27]:sg.cyl("chrome",.51-.011*y,.517-.011*y,.051,foot+Vector3.UP*y,20)
			sg.cyl("facade_white",.022,.164,3.73,foot+Vector3.UP*10.81,16)
			w._add_cyl_collider(foot+Vector3.UP*5.4,.51,10.8)
			for da in [-.65,-.29,.29,.65]:
				var ang:float=atan2(dx*10.24,dz*6.46)+da
				for r in [6.4,16.53]:
					sg.cyl_between("steel_gray",foot+Vector3.UP*13.,cc+Vector3(sin(ang)*r,0,cos(ang)*r),.029,5)
	for i in 96:
		var a:=TAU*i/96.
		var b:=TAU*(i+1)/96.
		var v:=Vector3(sin(a),0,cos(a))
		var u:=Vector3(sin(b),0,cos(b))
		var unit:=(v+u).normalized()
		sg.quad("canopy_glass",cc+v*6.,cc+v*16.52,cc+u*16.52,cc+u*6.)
		sg.cyl_between("steel_gray",cc+v*5.94,cc+v*17.84,.05 if i%4==0 else .026,6)
		sg.cyl_between("chrome",cc+v*6.22,cc+v*6.22-Vector3.UP*1.21,.046,7)
		sg.cyl_between("black_iron",cc+v*6.22,cc+u*6.22-Vector3.UP*1.21,.02,5)
		for r in [6.,8.24,10.12,12.,13.8,15.35,16.44]:
			sg.cyl_between("steel_gray",cc+v*r,cc+u*r,.087 if r in [6.,16.44] else .023,6)
		var yaw:=(a+b)/2.
		sg.box("ring_steel",Vector3(1.18,.4,.47),cc+unit*17.64,yaw)
		sg.box("steel_gray",Vector3(1.16,.18,1.21),cc+unit*16.96-Vector3.UP*.11,yaw)
		sg.box("ring_steel",Vector3(.425,.16,1.75),cc+unit*5.52-Vector3.UP*1.16,yaw)
		sg.box("chrome",Vector3(.42,.12,.27),cc+unit*6.19-Vector3.UP*.06,yaw)
		if i%4==0:sg.box("lamp_glass",Vector3(.34,.043,.67),cc+unit*16.94-Vector3.UP*.212,yaw)
	for x in [-503.,-501.,-498.,-480.,-477.,-475.]:
		sg.cyl("steel_gray",.084,.114,.84,Vector3(x,.06,-518.),12)
		for y in [.56,.72]:sg.cyl("gold_soft",.103,.108,.07,Vector3(x,y,-518.),12)
	# 园区水景（椭圆小池，带喷泉与景石）
	var pc := Vector2(-489.0, -552.0)
	sg.commit(w.props_root, "SoftwareParkGateStructures", true)
	w.flat_geo.disc("water", pc, Vector2(6.8, 4.4), 0.115, 0.10, 44)
	w.flat_geo.ellipse_ring("curb", pc, Vector2(7.3, 4.85), Vector2(6.7, 4.3), 0.20, 44)
	w.map_data["waters"].append({"c": pc, "r": Vector2(6.8, 4.4), "island": Vector2.ZERO, "name": "software_pool"})
	var wg := Geo.new(w.mats.d)
	for i in range(4):
		wg.cyl("jet_water", 0.05, 0.08, 1.1 + 0.35 * float(i % 2), Vector3(pc.x - 3.0 + float(i) * 2.0, 0.11, pc.y), 8)
	YmyPark._rock(w, -499.6, -549.0, 1.6, "lake_rock")
	YmyPark._rock(w, -478.4, -555.2, 1.3, "lake_rock")
	for bz2 in [-544.0, -560.0]:
		Arch.bench(wg, -495.6, bz2, -PI * 0.5)
		Arch.bench(wg, -482.4, bz2, PI * 0.5)
	for lz in [-537.0, -546.0, -558.0, -567.0]:
		YmyDistrict._street_light(w, -495.6 if int(lz) % 2 == 0 else -482.4, float(lz))
	YmyPark._info_board(w, wg, -480.0, -530.6, 0.0, "中关村软件园", "中关村软件园位于上地信息产业基地北侧，聚集了众多软件与信息服务企业，是北京软件和信息服务业的重要集聚区。")
	wg.commit(w.props_root, "SoftwareParkPoolAndSigns", true)


# ============================================================ 上地信息路以东楼群

static func _build_east_blocks(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	# 上地华联购物中心
	HdUtil.tower(w, g, -368.0, -310.0, -364.0, -324.0, 22.0, "facade_warm", "glass_warm", {
		"style": "strip", "face": "s", "name": "上地华联购物中心", "sign": "上地华联", "sign_panel_mat": "sign_red",
		"sign_gh": 1.45, "base_h": 6.2, "trim": "steel_blue", "floor_h": 4.4, "map_color": Color(0.58, 0.48, 0.44)})
	HdUtil.text(w, "BHG MALL", Vector3(-339.0, 9.2, -323.82), 1.15, Color(0.97, 0.88, 0.52), 0.0, "sans_bold", 8, Color(0.32, 0.08, 0.08, 0.86))
	# 上地软件大厦
	HdUtil.tower(w, g, -370.0, -310.0, -434.0, -400.0, 48.0, "steel_gray", "glass_teal", {
		"style": "curtain", "face": "s", "name": "上地软件大厦", "sign": "上地软件大厦", "sign_panel_mat": "sign_blue", "sign_gh": 1.2, "crown_h": 2.5})
	# 金隅嘉华大厦
	HdUtil.tower(w, g, -300.0, -262.0, -434.0, -400.0, 40.0, "facade_warm", "glass_bronze", {
		"style": "strip", "face": "s", "name": "金隅嘉华大厦", "sign": "金隅嘉华", "sign_panel_mat": "sign_red", "sign_gh": 1.15})
	# 软件园 A 座 / B 座
	HdUtil.tower(w, g, -368.0, -322.0, -504.0, -464.0, 60.0, "steel_gray", "glass_teal", {
		"style": "curtain", "face": "s", "name": "软件园A座", "sign": "软件园A座", "sign_panel_mat": "sign_blue", "sign_gh": 1.2, "crown_h": 3.2})
	HdUtil.tower(w, g, -314.0, -264.0, -504.0, -464.0, 42.0, "facade_white", "glass_warm", {
		"style": "strip", "face": "s", "name": "软件园B座", "sign": "软件园B座", "sign_panel_mat": "sign_green", "sign_gh": 1.2})
	# 上地国际科技大厦 / 上地金融大厦
	HdUtil.tower(w, g, -368.0, -312.0, -644.0, -606.0, 52.0, "facade_gray", "glass_deep", {
		"style": "curtain", "face": "s", "name": "上地国际科技大厦", "sign": "上地国际科技大厦", "sign_panel_mat": "sign_blue", "sign_gh": 1.0, "crown_h": 3.0})
	HdUtil.tower(w, g, -304.0, -262.0, -644.0, -606.0, 38.0, "facade_warm", "glass_cool", {
		"style": "strip", "face": "s", "name": "上地金融大厦", "sign": "上地金融大厦", "sign_panel_mat": "sign_blue", "sign_gh": 1.05})
	# 上地实验小学（街角低层连廊校舍）
	HdUtil.tower(w, g, -300.0, -266.0, -360.0, -330.0, 15.0, "cream_stone", "glass_cool", {
		"style": "classic", "face": "w", "name": "上地实验小学", "sign": "上地实验小学", "sign_panel_mat": "sign_green", "sign_gh": 0.72,
		"base_h": 4.0, "trim": "pale_stone", "crown_h": 0.8, "map_color": Color(0.62, 0.55, 0.46)})
	# 楼间通道
	w._add_path(-370.0, -260.0, -364.0, -340.0, "path_light")
	w._add_path(-370.0, -260.0, -442.0, -436.0, "path_light")
	w._add_path(-370.0, -260.0, -510.0, -504.0, "path_light")
	g.commit(w.props_root, "ShangdiEastBuildings", true)


static func _build_huolian_plaza(w: CampusWorld) -> void:
	# 华联购物中心正门前的小广场（连接信息路北侧人行道）
	w._add_path(-372.0, -304.0, -323.0, -288.0, "plaza_light")
	var g := Geo.new(w.mats.d)
	# 花坛、树池、坐凳、共享单车
	for bx in [-362.0, -344.0, -328.0]:
		HdUtil._box_planter(g, bx, -306.0, 3.4, 3.4)
		Arch.bench(g, bx - 2.5, -312.0, PI * 0.5)
		Arch.bench(g, bx + 2.5, -312.0, -PI * 0.5)
	HdUtil.bike_row(w, g, -312.0, -318.0, PI, 14, 0.72)
	HdUtil.bike_row(w, g, -366.0, -314.0, 0.0, 10, 0.72)
	for lx in [-364.0, -348.0, -332.0, -314.0]:
		YmyDistrict._street_light(w, lx, -296.0)
	for bx2 in [-356.0, -338.0]:
		YmyDistrict._trash_bin(g, bx2, -318.8, PI)
	HdUtil.bike_row(w,g,-335.,-303.,0.,9)
	for side in [-1.,1.]:w.planting.pot(-335.+side*4.,-303.)
	g.commit(w.props_root, "HualianPlaza", true)
	# 小吃亭与奶茶店
	var kg := Geo.new(w.mats.d)
	YmyPark._kiosk(w, kg, Vector3(-357.0, 0.0, -294.4), 0.0, "奶茶 · 甜品", "鲜果茶 · 冰淇淋")
	YmyPark._kiosk(w, kg, Vector3(-338.5, 0.0, -294.4), 0.0, "便利店", "24 小时便利 · 关东煮")
	YmyPark._kiosk(w, kg, Vector3(-320.0, 0.0, -294.4), 0.0, "煎饼果子", "现摊煎饼 · 烤肠")
	kg.commit(w.props_root, "HualianKiosks", true)


# ============================================================ 上地公园

static func _build_shangdi_park(w: CampusWorld) -> void:
	# 公园园路骨架（外环 + 跨湖曲桥连接）
	w._add_path(-378.0, -374.0, -576.0, -530.0, "path_light")
	w._add_path(-274.0, -270.0, -576.0, -530.0, "path_light")
	w._add_path(-374.0, -274.0, -576.0, -572.0, "path_light")
	w._add_path(-374.0, -274.0, -534.0, -530.0, "path_light")
	w._add_path(-364.0, -356.0, -546.0, -530.0, "path_light")
	w._add_path(-328.0, -320.0, -576.0, -564.0, "path_light")
	var c := PARK_L
	var lr := PARK_LR
	var li := PARK_LI
	w.flat_geo.ellipse_ring("water", c, lr, li, 0.108, 100)
	w.flat_geo.ellipse_ring("grass", c, lr + Vector2(3.2, 2.6), lr, 0.080, 96)
	w.flat_geo.ellipse_ring("curb", c, lr + Vector2(0.95, 0.9), lr, 0.165, 90)
	w._add_ellipse_path(c, lr + Vector2(4.6, 4.0), lr + Vector2(3.4, 2.8), "paving", 0.068)
	w.flat_geo.disc("grass", c, li, 0.40, 0.32, 36)
	w.flat_geo.ellipse_ring("main_stone", c, li + Vector2(0.45, 0.38), li, 0.445, 40)
	w.map_data["waters"].append({"c": c, "r": lr, "island": li, "name": "shangdi_park_lake"})
	HdUtil.ellipse_wall_gap(w, c, lr + Vector2(0.3, 0.3), 80, [[-PI * 0.5, 0.13]])
	# 湖心岛小亭与假山
	var g := Geo.new(w.mats.d)
	Arch.pavilion(g, c.x, c.y, 0.44, 1.55, 2.3, 1.15, "cinnabar", "roof_green_glaze", "gold_soft", 0.65, 0.35, false, "beam_painted")
	YmyPark._rock(w, c.x - 4.2, c.y + 1.6, 1.35, "lake_rock")
	YmyPark._rock(w, c.x + 4.0, c.y - 1.5, 1.1, "lake_rock")
	# 曲桥（北岸 ↔ 湖心岛，可行走）
	var bz0 := c.y - li.y - 0.2
	var bz1 := c.y - lr.y - 0.4
	g.box_b("pale_stone", c.x - 1.1, c.x + 1.1, 0.22, 0.34, bz1, bz0)
	for bx: float in [c.x - 1.15, c.x + 1.15]:
		g.box_b("main_stone", bx - 0.10, bx + 0.10, 0.34, 0.88, bz1, bz0)
		for k in range(5):
			var pz := lerpf(bz1, bz0, float(k) / 4.0)
			g.box("pale_stone", Vector3(0.24, 0.95, 0.24), Vector3(bx, 0.40, pz))
	w._add_box_collider(Vector3(c.x, 0.23, (bz0 + bz1) * 0.5), Vector3(2.2, 0.24, absf(bz1 - bz0)))
	for bx2: float in [c.x - 1.15, c.x + 1.15]:
		w._add_box_collider(Vector3(bx2, 0.64, (bz0 + bz1) * 0.5), Vector3(0.2, 0.54, absf(bz1 - bz0)))
	HdEast._stair_collider(w, c.x, 2.0, bz1 - 3.2, 0.07, bz1, 0.34)
	HdEast._stair_collider(w, c.x, 2.0, bz0, 0.34, bz0 + 2.8, 0.44)
	# 南岸四角亭
	Arch.pavilion(g, -352.0, -560.0, 0.66, 2.3, 2.9, 1.65, "cinnabar", "roof_green_glaze", "gold_soft", 0.8, 0.4, false, "beam_painted")
	w._add_path(-356.5, -347.5, -564.5, -555.5, "plaza_light")
	# 公园管理房 / 公厕（简中式小屋）
	g.box_b("wall_red", -374.0, -364.0, 0.0, 3.4, -574.0, -568.0)
	g.box_b("roof_tile_gray", -374.8, -363.2, 3.4, 3.9, -574.8, -567.2)
	w._add_box_collider(Vector3(-369.0, 1.8, -571.0), Vector3(10.0, 3.6, 6.0))
	# 公园景石与题字
	g.blob("lake_rock", Vector3(-372.0, 0.95, -532.4), Vector3(2.2, 1.35, 1.15), 12, 6)
	w._add_box_collider(Vector3(-372.0, 0.9, -532.4), Vector3(4.2, 1.8, 2.2))
	g.commit(w.props_root, "ShangdiParkArt", true)
	HdUtil.text(w, "上地公园", Vector3(-372.0, 1.15, -531.05), 0.8, Color(0.96, 0.82, 0.46), 0.12, "serif_bold", 7, Color(0.10, 0.07, 0.04, 0.85))
	# 环湖长椅、垃圾桶、路灯
	var pg := Geo.new(w.mats.d)
	for i in range(8):
		var a := float(i) / 8.0 * TAU + 0.39
		var bx2 := c.x + cos(a) * (lr.x + 5.6)
		var bz2 := c.y + sin(a) * (lr.y + 4.9)
		if bx2 < -376.0 or bx2 > -272.0 or bz2 < -578.0 or bz2 > -528.0:
			continue
		Arch.bench(pg, bx2, bz2, -a + PI * 0.5)
	for lx in [-362.0, -346.0, -318.0, -296.0, -280.0]:
		YmyDistrict._street_light(w, lx, -576.0)
		YmyDistrict._street_light(w, lx, -530.0)
	for bz3 in [-566.0, -544.0, -538.0]:
		YmyDistrict._trash_bin(pg, -374.2, bz3, 0.0)
	YmyPark._info_board(w, pg, -368.0, -578.4, PI, "上地公园", "上地公园位于上地信息产业基地腹地，是园区职工与周边居民休憩、健身的城市公园，园内有中心湖面、亭廊与环湖步道。")
	YmyDistrict._street_light(w, -350.0, -560.0)
	pg.commit(w.props_root, "ShangdiParkFurniture", true)


# ============================================================ 上地嘉园住宅区

static func _build_residential(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	var units := [[-246.0, -212.0, -646.0, -616.0, 72.0], [-246.0, -212.0, -606.0, -576.0, 66.0], [-246.0, -212.0, -566.0, -536.0, 70.0]]
	for i in range(units.size()):
		var u: Array = units[i]
		HdUtil.tower(w, g, u[0], u[1], u[2], u[3], u[4], "facade_warm" if i % 2 == 0 else "cream_stone", "glass_cool", {
			"style": "residential", "face": "w", "name": "上地嘉园%d号楼" % (i + 1), "trim": "facade_white",
			"base_h": 4.4, "map_color": Color(0.58, 0.50, 0.42)})
	# 小区入口与花园
	g.box_b("wall_red", -250.4, -249.2, 0.0, 4.2, -590.0, -586.0)
	g.box_b("wall_red", -250.4, -249.2, 0.0, 4.2, -570.0, -566.0)
	g.box_b("roof_modern", -250.8, -249.0, 4.2, 4.55, -590.5, -565.5)
	w._add_path(-249.0, -212.0, -585.0, -579.0, "path_light")
	w._add_path(-230.0, -224.0, -648.0, -534.0, "path_light")
	HdUtil.text(w, "上地嘉园", Vector3(-250.95, 3.1, -578.0), 0.7, Color(0.96, 0.83, 0.48), -PI * 0.5, "serif_bold", 6, Color(0.08, 0.05, 0.04, 0.8))
	for i in range(4):
		var fz := -630.0 + float(i) * 22.0
		HdUtil._box_planter(g, -240.0, fz, 3.0, 3.0)
		Arch.bench(g, -234.0, fz, PI * 0.5)
	g.commit(w.props_root, "ShangdiJiayuan", true)


# ============================================================ 植被

static func _tree_ok(w: CampusWorld, x: float, z: float, margin: float = 1.5) -> bool:
	if x < -540.0 or x > -204.0 or z < -660.0 or z > -288.0:
		return false
	var p := Vector2(x, z)
	for pr in w.map_data["paths"]:
		var r: Rect2 = pr["rect"]
		if r.grow(margin).has_point(p):
			return false
	for b in w.map_data["buildings"]:
		var rb: Rect2 = b["rect"]
		if rb.grow(2.0).has_point(p):
			return false
	# 避让高架车站与楼梯
	if x > -400.0 and x < -371.0 and z > -512.0 and z < -420.0:
		return false
	# 避让高架桥全线
	if absf(x - ST_CX) < 6.0:
		return false
	return true


static func _try(w: CampusWorld, kind: String, x: float, z: float, s: float = 0.85, margin: float = 1.4) -> void:
	if _tree_ok(w, x, z, margin):
		YmyDistrict.add_tree(w, kind, x, z, s)


static func _plant_trees(w: CampusWorld) -> void:
	var rng := YmyDistrict.rng
	# 上地公园环湖垂柳 + 松柏银杏（避开水面）
	var c := PARK_L
	for i in range(22):
		var a := float(i) / 22.0 * TAU + 0.11
		var tx := c.x + cos(a) * (PARK_LR.x + 7.6)
		var tz := c.y + sin(a) * (PARK_LR.y + 6.8)
		if tx < -376.0 or tx > -272.0 or tz < -578.0 or tz > -528.0:
			continue
		if absf(angle_difference(a, -PI * 0.5)) < 0.22:
			continue
		_try(w, "willow" if i % 3 != 0 else "blossom", tx, tz, 0.86 + 0.08 * float(i % 3), 0.9)
	# 公园周边与园路树
	for p in [[-374.0, -574.0], [-374.0, -556.0], [-374.0, -540.0], [-298.0, -576.5], [-276.0, -574.0], [-276.0, -546.0], [-294.0, -529.0], [-342.0, -529.0]]:
		_try(w, "ginkgo" if int(absf(p[0])) % 3 == 0 else "round", p[0], p[1], 0.82, 0.9)
	# 上地嘉园内部
	for p2 in [[-240.0, -612.0], [-222.0, -610.0], [-240.0, -572.0], [-222.0, -572.0], [-238.0, -532.0], [-218.0, -532.0], [-216.0, -658.0], [-236.0, -654.0]]:
		_try(w, "blossom" if int(absf(p2[1])) % 2 == 0 else "round", p2[0], p2[1], 0.82, 0.9)
	# 园区企业楼间绿化
	for i in range(90):
		var tx2 := rng.randf_range(-538.0, -208.0)
		var tz2 := rng.randf_range(-654.0, -292.0)
		var kind: String = ["ginkgo", "round", "plane", "pine", "blossom", "juniper", "autumn"][i % 7]
		_try(w, kind, tx2, tz2, rng.randf_range(0.74, 1.0), 2.0)
	# 软件园入口与水池周边
	_try(w, "ginkgo", -507.0, -531.0, 0.84, 1.0)
	_try(w, "ginkgo", -471.0, -531.0, 0.84, 1.0)
	# 上地站广场外侧树池
	for p4 in [[-372.5, -502.0], [-372.5, -470.0], [-372.5, -444.0]]:
		_try(w, "ginkgo", p4[0], p4[1], 0.72, 0.7)
	# 华联广场树阵
	for p5 in [[-368.0, -298.0], [-352.0, -298.0], [-324.0, -298.0], [-308.0, -298.0]]:
		_try(w, "ginkgo" if int(absf(p5[0])) % 2 == 0 else "blossom", p5[0], p5[1], 0.78, 0.8)


# ============================================================ 行人

static func _build_people(w: CampusWorld) -> void:
	var tops := ["cloth_navy", "cloth_white", "cloth_black", "cloth_denim", "cloth_khaki", "cloth_red", "cloth_green", "cloth_yellow", "cloth_navy"]
	var bots := ["cloth_black", "cloth_denim", "cloth_khaki", "cloth_navy", "cloth_black"]
	var rng := YmyDistrict.rng
	var routes: Array = [
		# 上地站广场与上地信息路东侧人行道
		[-391.0, -439.0, -391.0, -506.0, 1.2], [-390.0, -504.0, -390.0, -444.0, 1.15], [-384.0, -458.0, -384.0, -438.0, 1.05],
		[-374.0, -432.0, -382.0, -452.0, 1.1], [-376.0, -500.0, -389.0, -500.0, 1.05], [-387.0, -462.0, -375.0, -462.0, 1.05],
		# 华联广场
		[-364.0, -296.0, -314.0, -296.0, 1.15], [-316.0, -311.0, -362.0, -311.0, 1.1], [-356.0, -320.0, -318.0, -320.0, 1.05],
		# 企业楼前的人行道（沿 x=-431 与 x=-401 一带）
		[-429.0, -650.0, -429.0, -300.0, 1.25], [-429.5, -330.0, -429.5, -640.0, 1.2], [-395.0, -360.0, -395.0, -440.0, 1.2],
		# 软件园入口广场与主步道
		[-489.0, -528.0, -489.0, -578.0, 1.15], [-500.0, -560.0, -478.0, -560.0, 1.05], [-486.0, -574.0, -496.0, -534.0, 1.05],
		[-478.0, -540.0, -478.0, -574.0, 1.0], [-502.0, -546.0, -476.0, -546.0, 1.0],
		# 上地公园环湖与园路
		[-350.0, -576.0, -350.0, -530.0, 1.05], [-350.5, -532.0, -350.5, -576.0, 1.0],
		[-372.0, -570.0, -374.0, -534.0, 1.0], [-270.5, -530.0, -270.5, -576.0, 1.0],
		[-362.0, -548.0, -286.0, -548.0, 1.05], [-288.0, -566.0, -360.0, -566.0, 1.0],
		[-324.0, -562.0, -324.0, -542.0, 0.95],
		# 园区支路 / 小区
		[-490.0, -572.0, -490.0, -420.0, 1.05], [-490.5, -430.0, -490.5, -560.0, 1.0],
		[-360.0, -438.0, -270.0, -438.0, 1.05], [-320.0, -506.0, -320.0, -442.0, 1.0],
		[-260.0, -322.0, -260.0, -368.0, 1.0],
		[-240.0, -580.0, -240.0, -640.0, 1.05], [-224.0, -644.0, -224.0, -570.0, 1.0], [-244.0, -540.0, -244.0, -610.0, 0.95],
	]
	for r in routes:
		var ax: float = r[0]
		var az: float = r[1]
		var bx: float = r[2]
		var bz: float = r[3]
		var sp: float = r[4]
		var top: String = tops[rng.randi_range(0, tops.size() - 1)]
		var bot: String = bots[rng.randi_range(0, bots.size() - 1)]
		var opt := {"bag": rng.randf() < 0.72, "long_hair": rng.randf() < 0.36, "bag_mat": "cloth_black" if rng.randf() < 0.6 else "cloth_khaki", "laptop": rng.randf() < 0.25}
		YmyDistrict.add_walker(w, ax, az, bx, bz, top, bot, sp * rng.randf_range(0.92, 1.1), opt)
	# 广场静态吃早点 / 等车人群
	var g := Geo.new(w.mats.d)
	var statics := [[-386.0, -494.0], [-382.0, -493.2], [-388.0, -465.0], [-384.0, -460.0], [-390.0, -444.5], [-376.0, -498.0], [-365.0, -300.0], [-338.0, -300.4], [-321.0, -300.0], [-489.0, -548.0], [-484.0, -554.0], [-492.0, -556.0]]
	for i in range(statics.size()):
		var st: Array = statics[i]
		var top2: String = tops[rng.randi_range(0, tops.size() - 1)]
		var bot2: String = bots[rng.randi_range(0, bots.size() - 1)]
		YmyDistrict.add_walker(w, st[0], st[1], st[0] + 0.35, st[1] + 0.2, top2, bot2, 0.012, {"bag": i % 2 == 0, "long_hair": i % 3 == 0})
	# 软件园广场与公园长椅上的静态人物（配长椅模型）
	for sp2 in [[-496.2, -543.8, PI * 0.5], [-481.8, -560.2, -PI * 0.5], [-344.0, -560.0, 0.0]]:
		Arch.bench(g, sp2[0], sp2[1], sp2[2])
	g.commit(w.props_root, "ShangdiStaticBenches", true)