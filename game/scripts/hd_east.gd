class_name HdEast
extends RefCounted
## 五道口（地铁13号线高架站、清华科技园、华清嘉园）与中关村核心区（双螺旋雕塑、广场、卖场群）。

static func build(w: CampusWorld) -> void:
	_build_wudaokou_station(w)
	_build_tech_park(w)
	_build_huaqing(w)
	_build_xueyuan_east(w)
	_build_zgc(w)
	_build_zgc_plaza(w)
	_build_zgc_subsurface(w)
	_plant_trees(w)
	_build_people(w)


# ============================================================ 地铁13号线 · 五道口站

static func _stair_collider(w: CampusWorld, xc: float, width: float, z_a: float, y_a: float, z_b: float, y_b: float) -> void:
	# 通用斜道碰撞体（z_a < z_b）
	var dz := z_b - z_a
	var dy := y_a - y_b
	var run := sqrt(dz * dz + dy * dy)
	var theta := atan2(dy, dz)
	w._add_box_collider(Vector3(xc, (y_a + y_b) * 0.5, (z_a + z_b) * 0.5), Vector3(width, 0.30, run + 0.12), 0.0, theta)


static func _build_wudaokou_station(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	var cx := 348.0
	# —— 高架桥面（沿学院路中央上方，z -166..462）——
	for seg in [[-166.0, 112.0], [190.0, 462.0]]:
		var z1: float = seg[0]
		var z2: float = seg[1]
		g.box_b("rail_concrete", cx - 3.7, cx + 3.7, 7.18, 7.56, z1, z2)
		g.box_b("rail_concrete", cx - 3.86, cx - 3.42, 7.56, 8.24, z1, z2)
		g.box_b("rail_concrete", cx + 3.42, cx + 3.86, 7.56, 8.24, z1, z2)
	# 车站段桥面
	g.box_b("rail_concrete", cx - 3.7, cx + 3.7, 7.18, 7.56, 112.0, 190.0)
	# 轨道与轨枕
	for seg in [[-166.0, 112.0], [190.0, 462.0]]:
		var z1b: float = seg[0]
		var z2b: float = seg[1]
		for rx: float in [-0.72, 0.72]:
			g.box_b("steel_gray", cx + rx - 0.07, cx + rx + 0.07, 7.80, 7.90, z1b, z2b)
		var zz := z1b + 1.0
		while zz < z2b:
			g.box_b("rail_concrete", cx - 1.25, cx + 1.25, 7.60, 7.78, zz - 0.12, zz + 0.12)
			zz += 2.4
	# 桥墩（路中绿化带内，路口与车站段让开）
	var pz := -160.0
	while pz < 458.0:
		if pz < 100.0 or pz > 204.0:
			g.cyl("rail_concrete", 1.05, 1.2, 6.4, Vector3(cx, 0.0, pz), 14)
			g.box("rail_concrete", Vector3(7.6, 0.72, 2.3), Vector3(cx, 6.72, pz))
			g.box("steel_gray", Vector3(7.0, 0.14, 2.0), Vector3(cx, 6.28, pz))
			w._add_cyl_collider(Vector3(cx, 3.2, pz), 1.25, 6.4)
		pz += 26.0
	# —— 站台层 ——
	# 两侧站台板（中间留出列车通道）
	g.box_b("rail_concrete", cx - 9.8, cx - 3.3, 7.56, 8.10, 112.0, 190.0)
	g.box_b("rail_concrete", cx + 3.3, cx + 9.8, 7.56, 8.10, 190.0 - 78.0, 190.0)
	g.box_b("paving", cx - 9.75, cx - 3.36, 8.10, 8.14, 112.0, 190.0)
	g.box_b("paving", cx + 3.36, cx + 9.75, 8.10, 8.14, 112.0, 190.0)
	# 站台边缘黄色安全线
	g.box_b("line_yellow", cx - 4.05, cx - 3.78, 8.14, 8.16, 112.5, 189.5)
	g.box_b("line_yellow", cx + 3.78, cx + 4.05, 8.14, 8.16, 112.5, 189.5)
	# 站台雨棚
	var roof_z1 := 107.0
	var roof_z2 := 195.0
	for sz in [116.0, 130.0, 150.0, 170.0, 186.0]:
		var zcol: float = sz
		for sx: float in [cx - 10.4, cx + 10.4]:
			g.cyl("steel_blue", 0.26, 0.30, 8.05, Vector3(sx, 0.0, zcol), 12)
	g.box_b("steel_blue", cx - 11.2, cx + 11.2, 13.05, 13.42, roof_z1, roof_z2)
	g.box_b("facade_white", cx - 10.9, cx + 10.9, 13.02, 13.10, roof_z1 + 0.3, roof_z2 - 0.3)
	g.box_b("glass_cool", cx - 9.6, cx + 9.6, 13.42, 13.50, roof_z1 + 2.0, roof_z2 - 2.0)
	# 雨棚下横梁与灯带
	for sz2 in [130.0, 150.0, 170.0]:
		g.box_b("steel_blue", cx - 10.4, cx + 10.4, 12.72, 13.05, float(sz2) - 0.25, float(sz2) + 0.25)
		g.box_b("lamp_glass", cx - 8.0, cx + 8.0, 12.66, 12.72, float(sz2) - 0.16, float(sz2) + 0.16)
	# 站房玻璃围挡（站台外侧）
	g.box_b("glass_cool", cx - 9.78, cx - 9.70, 8.14, 10.9, 113.0, 189.0)
	g.box_b("glass_cool", cx + 9.70, cx + 9.78, 8.14, 10.9, 113.0, 189.0)
	g.box_b("steel_blue", cx - 9.85, cx - 9.65, 10.9, 11.12, 113.0, 189.0)
	g.box_b("steel_blue", cx + 9.65, cx + 9.85, 10.9, 11.12, 113.0, 189.0)
	# 站台候车座椅与指示牌
	for bz in [120.0, 138.0, 164.0, 182.0]:
		g.box("steel_gray", Vector3(0.45, 0.08, 3.2), Vector3(cx - 8.8, 8.60, bz))
		g.box("steel_gray", Vector3(0.08, 0.47, 0.08), Vector3(cx - 8.8, 8.36, bz - 1.3))
		g.box("steel_gray", Vector3(0.08, 0.47, 0.08), Vector3(cx - 8.8, 8.36, bz + 1.3))
		g.box("steel_gray", Vector3(0.45, 0.08, 3.2), Vector3(cx + 8.8, 8.60, bz))
		g.box("steel_gray", Vector3(0.08, 0.47, 0.08), Vector3(cx + 8.8, 8.36, bz - 1.3))
		g.box("steel_gray", Vector3(0.08, 0.47, 0.08), Vector3(cx + 8.8, 8.36, bz + 1.3))
	# 支撑站台的钢柱（位于道路两侧边缘）
	for zc in [116.0, 130.0, 150.0, 170.0, 186.0]:
		for sx2: float in [cx - 10.4, cx + 10.4]:
			w._add_cyl_collider(Vector3(sx2, 4.0, float(zc)), 0.42, 8.0)
	# —— 西侧楼梯（沿学院路西人行道，x=333）——
	var wx := 333.0
	var wz_top := 123.0
	var wz_bot := 101.0
	for i in range(24):
		var sy := 8.10 - float(i) * 8.10 / 24.0
		g.box_b("rail_concrete", wx - 1.3, wx + 1.3, sy - 0.34, sy, wz_bot + float(23 - i) * 0.92, wz_bot + float(24 - i) * 0.92)
	# 楼梯侧面斜梁与栏杆
	for sx3: float in [wx - 1.36, wx + 1.36]:
		g.box("rail_concrete", Vector3(0.20, 1.5, 24.0), Vector3(sx3, 4.5, (wz_top + wz_bot) * 0.5 + 0.6), 0.0, -0.345, 0.0)
		g.box("steel_gray", Vector3(0.06, 0.10, 24.0), Vector3(sx3, 5.35, (wz_top + wz_bot) * 0.5 + 0.6), 0.0, -0.345, 0.0)
	_stair_collider(w, wx, 2.6, wz_bot, 0.0, wz_top + 0.8, 8.10)
	# 西侧高空连廊（平台 → 楼梯顶）
	g.box_b("rail_concrete", 330.0, cx - 3.3, 7.74, 8.10, 122.4, 128.6)
	g.box_b("steel_blue", 330.0, 330.2, 8.10, 9.2, 122.4, 128.6)
	g.box_b("steel_blue", 330.0, cx - 3.3, 8.10, 9.2, 128.4, 128.6)
	g.box_b("steel_blue", 330.0, cx - 3.3, 8.10, 9.2, 122.4, 122.6)
	g.cyl("steel_blue", 0.22, 0.26, 7.74, Vector3(330.6, 0.0, 125.5), 12)
	w._add_cyl_collider(Vector3(330.6, 3.8, 125.5), 0.35, 7.6)
	# —— 东侧楼梯（x=363，向南落地）——
	var ex := 363.0
	var ez_top := 179.0
	var ez_bot := 201.0
	for i in range(24):
		var sy2 := 8.10 - float(i) * 8.10 / 24.0
		g.box_b("rail_concrete", ex - 1.3, ex + 1.3, sy2 - 0.34, sy2, ez_top + float(i) * 0.92, ez_top + float(i + 1) * 0.92)
	for sx4: float in [ex - 1.36, ex + 1.36]:
		g.box("rail_concrete", Vector3(0.20, 1.5, 24.0), Vector3(sx4, 4.5, (ez_top + ez_bot) * 0.5 - 0.6 + 1.3), 0.0, 0.345, 0.0)
		g.box("steel_gray", Vector3(0.06, 0.10, 24.0), Vector3(sx4, 5.35, (ez_top + ez_bot) * 0.5 - 0.6 + 1.3), 0.0, 0.345, 0.0)
	_stair_collider(w, ex, 2.6, ez_top - 0.8, 8.10, ez_bot, 0.0)
	# 站台 / 连廊 / 桥面碰撞体（供玩家上站台行走，边缘设挡板）
	w._add_box_collider(Vector3(cx - 6.55, 7.82, 151.0), Vector3(6.5, 0.64, 78.0))
	w._add_box_collider(Vector3(cx + 6.55, 7.82, 151.0), Vector3(6.5, 0.64, 78.0))
	w._add_box_collider(Vector3(cx, 7.36, 151.0), Vector3(7.4, 0.42, 78.0))
	w._add_box_collider(Vector3(cx - 3.42, 8.78, 151.0), Vector3(0.14, 1.35, 78.0))
	w._add_box_collider(Vector3(cx + 3.42, 8.78, 151.0), Vector3(0.14, 1.35, 78.0))
	w._add_box_collider(Vector3(337.35, 7.90, 125.5), Vector3(14.7, 0.40, 6.2))
	w._add_box_collider(Vector3(358.65, 7.90, 176.5), Vector3(14.7, 0.40, 6.2))
	g.box_b("rail_concrete", cx + 3.3, 366.0, 7.74, 8.10, 173.4, 179.6)
	g.box_b("steel_blue", 365.8, 366.0, 8.10, 9.2, 173.4, 179.6)
	g.box_b("steel_blue", cx + 3.3, 366.0, 8.10, 9.2, 179.4, 179.6)
	g.box_b("steel_blue", cx + 3.3, 366.0, 8.10, 9.2, 173.4, 173.6)
	w._add_cyl_collider(Vector3(365.4, 3.8, 176.5), 0.35, 7.6)
	# 中间绿化带（桥墩脚下），路口与车站段断开
	for mseg in [[-166.0, 100.0], [204.0, 462.0]]:
		var mz1: float = mseg[0]
		var mz2: float = mseg[1]
		g.box_b("curb", cx - 1.85, cx + 1.85, 0.0, 0.24, mz1, mz2)
		g.box_b("grass", cx - 1.55, cx + 1.55, 0.24, 0.28, mz1 + 0.3, mz2 - 0.3)
	g.commit(w.props_root, "WudaokouStation", true)
	# 站名牌（东西两侧雨棚檐口 + 南北两端）
	for side:float in [-1.,1.]:
		HdUtil.letters(w,"五道口  WUDAOKOU",Vector3(cx+side*11.28,11.8,151.),1.29,PI*.5*side,"eee9dc")

	# 地铁13号线标识（黄底黑字，北京地铁13号线标志色）
	w._add_plaque(w.props_root, "地铁13号线", Vector3(cx - 11.3, 10.3, 136.0), 4.6, 0.92, "line_yellow", Color(0.10, 0.10, 0.10), 0.52, -PI * 0.5, "black_iron")
	w._add_plaque(w.props_root, "地铁13号线", Vector3(cx + 11.3, 10.3, 166.0), 4.6, 0.92, "line_yellow", Color(0.10, 0.10, 0.10), 0.52, PI * 0.5, "black_iron")
	# 地面出入口（A口 / B口）
	_exit_pylon(w, wx, 94.0, 0.0, "A口", "地铁13号线 五道口站")
	_exit_pylon(w, ex, 208.0, PI, "B口", "地铁13号线 五道口站")
	# 站台路灯（夜景点缀）
	YmyDistrict._street_light(w, cx, 151.0)
	YmyDistrict._street_light(w, cx, 180.0)
	# —— 列车 ——
	_add_train(w, Vector2(cx, -150.0), Vector2(cx, 450.0), 0.34, 17.0)


static func _exit_pylon(w: CampusWorld, x: float, z: float, ry: float, label: String, sub: String) -> void:
	var g := Geo.new(w.mats.d)
	g.push_tr(Vector3(x, 0.0, z), ry)
	for sx: float in [-1.6, 1.6]:
		for sz: float in [-1.0, 1.0]:
			g.cyl("steel_gray", 0.07, 0.08, 2.9, Vector3(sx, 0.0, sz), 10)
	g.box_b("steel_blue", -1.95, 1.95, 2.86, 3.08, -1.35, 1.35)
	g.box_b("glass_cool", -1.75, 1.75, 0.05, 2.86, 0.95, 1.0)
	g.box_b("glass_cool", -1.75, -1.72, 0.05, 2.86, -1.0, 1.0)
	g.box_b("glass_cool", 1.72, 1.75, 0.05, 2.86, -1.0, 1.0)
	# 下行扶梯示意
	g.box("black_iron", Vector3(2.6, 0.06, 2.0), Vector3(0.0, 0.04, 0.0))
	g.box("glass_cool", Vector3(3.0, 0.06, 0.9), Vector3(0.0, 0.55, -0.2), 0.0, -0.33, 0.0)
	g.pop()
	g.commit(w.props_root, "SubwayExit_" + label, true)
	var b := Basis(Vector3.UP, ry)
	var p := Vector3(x, 0.0, z) + b * Vector3(0.0, 3.56, 1.15)
	w._add_plaque(w.props_root, label + " " + sub, p, 4.9, 1.02, "sign_blue", Color(0.96, 0.96, 0.93), 0.44, ry, "line_yellow")
	w._add_box_collider(Vector3(x, 1.5, z) + b * Vector3(0.0, 0.0, -1.02), Vector3(3.6, 3.0, 0.14), ry)


static func _add_train(w: CampusWorld, a: Vector2, b: Vector2, t0: float, speed: float) -> void:
	var node := Node3D.new()
	node.name = "MetroLine13Train"
	w.props_root.add_child(node)
	var g := Geo.new(w.mats.d)
	var base_y := 8.02
	for ci in range(4):
		var cz := (float(ci) - 1.5) * 16.9
		# 车体
		g.box("train_white", Vector3(2.86, 2.95, 16.2), Vector3(0.0, base_y + 1.75, cz))
		g.box("train_red", Vector3(2.90, 0.42, 16.22), Vector3(0.0, base_y + 1.45, cz))
		g.box("glass_cool", Vector3(2.90, 0.92, 14.6), Vector3(0.0, base_y + 2.45, cz))
		g.box("train_red", Vector3(2.92, 0.16, 15.2), Vector3(0.0, base_y + 0.52, cz))
		# 车门与车窗分隔
		for dx in [-6.0, -2.0, 2.0, 6.0]:
			g.box("steel_gray", Vector3(2.92, 2.0, 0.12), Vector3(0.0, base_y + 1.95, cz + dx), 0.0, 0.0, 0.0)
			g.box("glass_cool", Vector3(2.94, 1.75, 1.25), Vector3(0.0, base_y + 1.92, cz + dx + 0.78))
			g.box("glass_cool", Vector3(2.94, 1.75, 1.25), Vector3(0.0, base_y + 1.92, cz + dx - 0.78))
		# 车顶空调
		g.box("facade_gray", Vector3(1.8, 0.28, 3.4), Vector3(0.0, base_y + 3.36, cz + 4.6))
		g.box("facade_gray", Vector3(1.8, 0.28, 3.4), Vector3(0.0, base_y + 3.36, cz - 4.6))
		# 转向架与车轮
		for bz in [-6.0, 6.0]:
			g.box("black_iron", Vector3(2.2, 0.42, 2.6), Vector3(0.0, base_y + 0.10, cz + bz))
			for wx2 in [-0.72, 0.72]:
				for wz2 in [-0.9, 0.9]:
					g.cyl("tire", 0.43, 0.43, 0.16, Vector3(wx2 - 0.08, base_y - 0.06, cz + bz + wz2), 14, 0.0, 0.0, PI * 0.5)
		# 车厢连接处
		if ci < 3:
			g.box("black_iron", Vector3(2.2, 2.5, 0.6), Vector3(0.0, base_y + 1.75, cz + 8.45))
	# 车头灯
	g.box("headlight", Vector3(0.5, 0.26, 0.08), Vector3(-0.8, base_y + 1.15, -34.42))
	g.box("headlight", Vector3(0.5, 0.26, 0.08), Vector3(0.8, base_y + 1.15, -34.42))
	g.box("taillight", Vector3(0.5, 0.26, 0.08), Vector3(-0.8, base_y + 1.15, 34.42))
	g.box("taillight", Vector3(0.5, 0.26, 0.08), Vector3(0.8, base_y + 1.15, 34.42))
	g.commit(node, "TrainMesh", true)
	w.vehicles.append({"node": node, "kind": "rail", "a": a, "b": b, "t": t0, "dir": 1.0, "speed": speed, "y": 0.0})
	var lp := a.lerp(b, t0)
	node.position = Vector3(lp.x, 0.0, lp.y)


# ============================================================ 清华科技园

static func _build_tech_park(w: CampusWorld) -> void:
	var root := w._new_root("TsinghuaTechPark", Vector3.ZERO)
	var g := Geo.new(w.mats.d)
	# 步行主街与南入口广场
	w._add_path(276.0, 292.0, -48.0, 103.0, "path_light")
	w._add_path(242.0, 330.0, -68.0, -48.0, "plaza")
	# 五道口购物中心（横跨主街，面向成府路）
	HdUtil.tower(w, g, 242.0, 326.0, 104.0, 134.0, 28.0, "facade_white", "glass_cool", {
		"style": "strip", "face": "s", "name": "五道口购物中心", "sign": "五道口购物中心",
		"sign_panel_mat": "sign_red", "sign_gh": 1.75, "base_h": 6.5, "trim": "steel_blue", "floor_h": 4.2,
		"map_color": Color(0.56, 0.50, 0.46)})
	# 面向成府路的大幅 LED 屏（屏幕上用文字模拟滚动广告）
	HdUtil.text(w, "五道口 U-CENTER", Vector3(300.0, 8.9, 134.55), 1.35, Color(1.0, 0.82, 0.42), 0.0, "sans_bold", 10, Color(0.06, 0.08, 0.12, 0.9))
	# 楼顶招牌（远看可见）
	HdUtil.text(w, "五道口购物中心", Vector3(284.0, 32.0, 116.0), 2.6, Color(0.98, 0.93, 0.82), 0.0, "sans_bold", 12, Color(0.5, 0.1, 0.08, 0.9))
	g.box_b("steel_gray", 262.0, 306.0, 29.95, 30.15, 115.8, 116.2)

	# 西列塔楼
	HdUtil.tower(w, g, 242.0, 276.0, 62.0, 94.0, 46.0, "steel_gray", "glass_deep", {
		"style": "curtain", "face": "s", "name": "搜狐网络大厦", "sign": "搜狐网络大厦", "sign_panel_mat": "sign_blue",
		"sign_gh": 1.15, "trim": "facade_white"})
	HdUtil.tower(w, g, 242.0, 276.0, 26.0, 56.0, 44.0, "facade_gray", "glass_cool", {
		"style": "curtain", "face": "s", "name": "清华科技大厦", "sign": "科技大厦", "sign_panel_mat": "sign_blue", "sign_gh": 1.3})
	HdUtil.tower(w, g, 242.0, 276.0, -8.0, 20.0, 38.0, "facade_warm", "glass_bronze", {
		"style": "curtain", "face": "s", "name": "东升大厦", "sign": "东升大厦", "sign_panel_mat": "sign_red", "sign_gh": 1.2})
	HdUtil.tower(w, g, 242.0, 276.0, -44.0, -12.0, 52.0, "steel_gray", "glass_deep", {
		"style": "curtain", "face": "s", "name": "紫光大厦", "sign": "紫光大厦", "sign_panel_mat": "sign_blue", "sign_gh": 1.35, "crown_h": 4.0})
	# 东列塔楼
	HdUtil.tower(w, g, 292.0, 326.0, 62.0, 94.0, 58.0, "facade_white", "glass_teal", {
		"style": "curtain", "face": "s", "name": "威新国际大厦", "sign": "威新国际", "sign_panel_mat": "sign_green", "sign_gh": 1.25, "crown_h": 3.5})
	HdUtil.tower(w, g, 292.0, 326.0, 26.0, 56.0, 34.0, "facade_warm", "glass_bronze", {
		"style": "strip", "face": "s", "name": "创业大厦", "sign": "创业大厦", "sign_panel_mat": "sign_blue", "sign_gh": 1.2})
	HdUtil.tower(w, g, 292.0, 326.0, -8.0, 20.0, 42.0, "facade_white", "glass_cool", {
		"style": "strip", "face": "s", "name": "学研大厦", "sign": "学研大厦", "sign_panel_mat": "sign_green", "sign_gh": 1.2})
	HdUtil.tower(w, g, 292.0, 326.0, -44.0, -12.0, 26.0, "facade_white", "glass_teal", {
		"style": "classic", "face": "s", "name": "清华科技园展示中心", "sign": "清华科技园", "sign_panel_mat": "sign_blue", "sign_gh": 1.25, "base_h": 5.2, "trim": "steel_blue"})

	# 南入口广场：水景、园名石、雕塑
	var pc := Vector2(260.0, -58.0)
	w.flat_geo.disc("water", pc, Vector2(6.4, 4.2), 0.11, 0.10, 52)
	w.flat_geo.ellipse_ring("curb", pc, Vector2(6.82, 4.62), Vector2(6.3, 4.1), 0.20, 52)
	w.map_data["waters"].append({"c": pc, "r": Vector2(6.4, 4.2), "island": Vector2.ZERO, "name": "tech_pool"})
	# 水景喷头
	for i in range(5):
		var fx := 256.0 + float(i) * 2.0
		g.cyl("jet_water", 0.05, 0.08, 1.2 + float(i % 3) * 0.5, Vector3(fx, 0.10, -58.0), 8)
	# 园名石
	g.push_tr(Vector3(282.0, 0.0, -56.0), 0.18)
	g.blob("lake_rock", Vector3(0.0, 1.05, 0.0), Vector3(3.4, 1.75, 1.15), 12, 6)
	g.blob("lake_rock", Vector3(0.0, 0.35, 0.25), Vector3(2.2, 0.75, 1.35), 10, 5)
	g.pop()
	HdUtil.text(w, "清华科技园", Vector3(281.58, 1.35, -54.82), 0.92, Color(0.96, 0.82, 0.46), 0.18, "serif_bold", 8, Color(0.10, 0.07, 0.04, 0.85))
	w._add_box_collider(Vector3(282.0, 1.1, -56.0), Vector3(6.2, 2.2, 2.2), 0.18)
	HdUtil.bike_row(w,g,246.,-58.,0.,8)
	w.planting.pot(242.6,-57.2)
	w.planting.pot(249.4,-57.2)
	# 主街花箱、座椅、导览牌
	for bz2 in [0.0, 28.0, 56.0, 84.0]:
		HdUtil._box_planter(g, 281.0, bz2 + 12.0)
		Arch.bench(g, 278.0, bz2 + 6.0, PI * 0.5)
		Arch.bench(g, 290.0, bz2 + 6.0, -PI * 0.5)
		YmyDistrict._trash_bin(g, 288.5, bz2 + 12.5, 0.0)
	# 咖啡 / 便利店小亭（主街中段）
	YmyPark._kiosk(w, g, Vector3(284.0, 0.0, 40.0), -PI * 0.5, "咖啡", "COFFEE · 轻食")
	YmyPark._info_board(w, g, 270.5, -46.5, 0.0, "清华科技园", "清华科技园成立于 1994 年，是清华大学服务社会、推动科技成果转化的重要平台，聚集了数百家高新技术企业。")
	g.commit(root, "TechParkMesh", true)


# ============================================================ 华清嘉园与学院路东侧

static func _build_huaqing(w: CampusWorld) -> void:
	var root := w._new_root("HuaqingJianyuan", Vector3.ZERO)
	var g := Geo.new(w.mats.d)
	# 华清嘉园六栋高层住宅
	var towers := [
		[368.0, 388.0, 62.0, 82.0, 68.0], [394.0, 414.0, 62.0, 82.0, 74.0], [420.0, 440.0, 62.0, 82.0, 62.0],
		[368.0, 388.0, 92.0, 112.0, 72.0], [394.0, 414.0, 92.0, 112.0, 66.0], [420.0, 440.0, 92.0, 112.0, 70.0],
	]
	for i in range(towers.size()):
		var t: Array = towers[i]
		HdUtil.tower(w, g, t[0], t[1], t[2], t[3], t[4], "facade_warm" if i % 2 == 0 else "cream_stone", "glass_cool", {
			"style": "residential", "face": "w", "name": "华清嘉园%d号楼" % (i + 1), "trim": "facade_white",
			"map_color": Color(0.58, 0.50, 0.42), "base_h": 4.2})
	# 小区门头与中心花园
	g.box_b("wall_red", 366.0, 367.2, 0.0, 4.2, 84.0, 90.0)
	g.box_b("wall_red", 366.0, 367.2, 0.0, 4.2, 112.8, 118.8)
	g.box_b("roof_modern", 365.2, 368.0, 4.2, 4.6, 83.0, 119.8)
	HdUtil.text(w, "华清嘉园", Vector3(365.85, 3.15, 101.4), 0.72, Color(0.96, 0.83, 0.48), -PI * 0.5, "serif_bold", 6, Color(0.08, 0.05, 0.04, 0.8))
	HdUtil.text(w, "HUAQING JIAYUAN", Vector3(365.85, 2.35, 101.4), 0.30, Color(0.92, 0.90, 0.84), -PI * 0.5)
	w._add_path(366.8, 418.0, 86.0, 90.0, "path_light")
	for i in range(6):
		var fx := 374.0 + float(i) * 8.0
		for fz in [58.0, 116.0]:
			g.box_b("curb", fx - 2.4, fx + 2.4, 0.0, 0.42, fz - 2.4, fz + 2.4)
			g.blob("hedge", Vector3(fx, 0.72, fz), Vector3(2.0, 0.55, 2.0), 10, 5)
	# 沿学院路底商（华清嘉园西门南侧）
	HdUtil.shop_row(w, g, 368.0, 30.0, 52.0, 8.0, 7.2, -PI * 0.5, ["便利店", "咖啡", "书店", "理发", "水果", "药店", "奶茶", "打印"])
	HdUtil.shop_row(w, g, 368.0, 124.0, 20.0, 8.0, 6.8, -PI * 0.5, ["银行", "面包房", "眼镜"])
	# 北侧东升科技园（学院路东）
	HdUtil.tower(w, g, 368.0, 396.0, 14.0, 42.0, 40.0, "facade_warm", "glass_bronze", {
		"style": "strip", "face": "w", "name": "东升科技园A座", "sign": "东升科技园", "sign_panel_mat": "sign_red", "sign_gh": 1.15})
	HdUtil.tower(w, g, 404.0, 436.0, 14.0, 42.0, 48.0, "steel_gray", "glass_teal", {
		"style": "curtain", "face": "w", "name": "学院路一号", "sign": "学院路一号", "sign_panel_mat": "sign_blue", "sign_gh": 1.1})
	w._add_path(367.5, 440.0, 48.0, 54.0, "plaza")
	YmyPark._info_board(w, g, 378.0, 52.5, 0.0, "东升科技园", "东升科技园位于五道口北侧，由原东升乡工业区转型升级而来，是海淀区集体科技园区的代表。")
	# 学院路东侧更北的两栋写字楼
	HdUtil.tower(w, g, 368.0, 402.0, -150.0, -112.0, 44.0, "facade_white", "glass_cool", {
		"style": "strip", "face": "w", "name": "学院路科技大厦", "sign": "学院路科技大厦", "sign_panel_mat": "sign_blue", "sign_gh": 1.05})
	HdUtil.tower(w, g, 410.0, 440.0, -150.0, -112.0, 54.0, "steel_gray", "glass_deep", {
		"style": "curtain", "face": "w", "name": "智造大街创新中心", "sign": "创新中心", "sign_panel_mat": "sign_green", "sign_gh": 1.2})
	g.commit(root, "HuaqingMesh", true)


static func _build_xueyuan_east(w: CampusWorld) -> void:
	# 学院路东侧剩余街区：绿地、香氛花园与树阵
	w._add_path(368.0, 438.0, -96.0, -56.0, "plaza")
	var g := Geo.new(w.mats.d)
	var c := Vector2(402.0, -76.0)
	w.flat_geo.ellipse_ring("path_light", c, Vector2(14.0, 10.0), Vector2(11.5, 7.5), 0.062, 40)
	w.flat_geo.disc("grass", c, Vector2(11.5, 7.5), 0.07, 0.06, 40)
	w.flat_geo.ellipse_ring("curb", c, Vector2(14.3, 10.3), Vector2(13.9, 9.9), 0.10, 40)
	for i in range(8):
		var a := float(i) / 8.0 * TAU
		Arch.bench(g, 402.0 + cos(a) * 11.0, -76.0 + sin(a) * 7.2, -a + PI * 0.5)
	HdUtil.text(w, "五道口 · 学院路", Vector3(402.0, 0.55, -76.0), 0.42, Color(0.94, 0.88, 0.72), 0.0, "serif_bold", 4, Color(0.05, 0.06, 0.06, 0.6))
	g.commit(w.props_root, "XueyuanGreen", true)


# ============================================================ 中关村核心区

static func _build_zgc(w: CampusWorld) -> void:
	var root := w._new_root("Zhongguancun", Vector3.ZERO)
	var g := Geo.new(w.mats.d)
	# 广场铺装
	w._add_path(276.0, 330.0, 196.0, 270.0, "plaza")
	# —— 广场北侧：新中关购物中心 ——
	HdUtil.tower(w, g, 276.0, 330.0, 172.0, 194.0, 32.0, "facade_white", "glass_warm", {
		"style": "strip", "face": "s", "name": "新中关购物中心", "sign": "新中关购物中心", "sign_panel_mat": "sign_red",
		"sign_gh": 1.5, "base_h": 6.0, "trim": "steel_blue", "floor_h": 4.4, "map_color": Color(0.58, 0.50, 0.48)})
	HdUtil.text(w, "新中关", Vector3(303.0, 10.0, 194.55), 1.55, Color(0.98, 0.88, 0.56), 0.0, "sans_bold", 10, Color(0.35, 0.10, 0.08, 0.85))
	# —— 广场东侧（面向中关村大街）——
	HdUtil.tower(w, g, 276.0, 330.0, 278.0, 316.0, 64.0, "facade_gray", "glass_deep", {
		"style": "curtain", "face": "w", "name": "中钢国际广场", "sign": "中钢国际广场", "sign_panel_mat": "sign_blue",
		"sign_gh": 1.35, "trim": "facade_white", "crown_h": 3.0})
	# 中钢结构斜撑饰条（几何特征）
	for fi in range(10):
		var fy := 8.0 + float(fi) * 5.6
		if fy < 62.0:
			g.box("facade_white", Vector3(0.34, 0.5, 38.4), Vector3(275.86, fy, 297.0), 0.0, 0.0, 0.0)
	HdUtil.tower(w, g, 276.0, 330.0, 324.0, 354.0, 52.0, "facade_white", "glass_teal", {
		"style": "curtain", "face": "w", "name": "理想国际大厦", "sign": "理想国际大厦", "sign_panel_mat": "sign_blue", "sign_gh": 1.15, "crown_h": 2.5})
	HdUtil.tower(w, g, 276.0, 330.0, 362.0, 392.0, 46.0, "facade_white", "glass_cool", {
		"style": "strip", "face": "w", "name": "中关村SOHO", "sign": "中关村SOHO", "sign_panel_mat": "sign_red", "sign_gh": 1.25})
	HdUtil.tower(w, g, 276.0, 330.0, 400.0, 436.0, 58.0, "facade_gray", "glass_bronze", {
		"style": "curtain", "face": "w", "name": "互联网金融中心", "sign": "互联网金融中心", "sign_panel_mat": "sign_blue", "sign_gh": 1.1, "crown_h": 3.0})

	# —— 中关村大街西侧卖场群 ——
	HdUtil.tower(w, g, 190.0, 236.0, 176.0, 206.0, 34.0, "facade_gray", "glass_cool", {
		"style": "strip", "face": "e", "name": "中关村e世界", "sign": "中关村e世界", "sign_panel_mat": "sign_red", "sign_gh": 1.35, "base_h": 5.4})
	HdUtil.tower(w, g, 190.0, 236.0, 214.0, 244.0, 48.0, "facade_white", "glass_cool", {
		"style": "curtain", "face": "e", "name": "海龙大厦", "sign": "海龙大厦", "sign_panel_mat": "sign_blue", "sign_gh": 1.4, "crown_h": 2.5})
	HdUtil.tower(w, g, 190.0, 236.0, 252.0, 286.0, 42.0, "facade_warm", "glass_bronze", {
		"style": "strip", "face": "e", "name": "鼎好电子商城", "sign": "鼎好电子商城", "sign_panel_mat": "sign_red", "sign_gh": 1.25})
	HdUtil.tower(w, g, 190.0, 236.0, 294.0, 330.0, 44.0, "steel_gray", "glass_teal", {
		"style": "curtain", "face": "e", "name": "中关村科贸中心", "sign": "中关村科贸", "sign_panel_mat": "sign_blue", "sign_gh": 1.2})
	HdUtil.tower(w, g, 190.0, 236.0, 338.0, 376.0, 30.0, "cream_stone", "glass_cool", {
		"style": "classic", "face": "e", "name": "中关村创业大厦", "sign": "创业大厦", "sign_panel_mat": "sign_blue", "sign_gh": 1.15, "base_h": 4.8})
	HdUtil.tower(w, g, 190.0, 236.0, 384.0, 426.0, 36.0, "facade_white", "glass_warm", {
		"style": "strip", "face": "e", "name": "当代商城", "sign": "当代商城", "sign_panel_mat": "sign_red", "sign_gh": 1.3, "base_h": 5.6})
	# 卖场外立面 LED 大屏（深色屏体 + 高饱和文字）
	g.box("black_iron", Vector3(0.18, 5.2, 15.0), Vector3(189.80, 26.5, 270.0))
	g.box("black_iron", Vector3(0.18, 4.2, 13.0), Vector3(189.80, 19.5, 191.0))
	g.box("steel_gray", Vector3(0.10, 5.5, 15.3), Vector3(189.88, 26.5, 270.0))
	HdUtil.text(w, "E世界 · 数码广场", Vector3(189.66, 34.0, 191.0), 1.05, Color(1.0, 0.45, 0.32), -PI * 0.5, "sans_bold", 8, Color(0.05, 0.05, 0.08, 0.9))
	HdUtil.text(w, "海龙电子城", Vector3(189.66, 46.6, 229.0), 1.15, Color(0.55, 0.82, 1.0), -PI * 0.5, "sans_bold", 8, Color(0.05, 0.05, 0.08, 0.9))
	HdUtil.text(w, "鼎好电子商城", Vector3(189.66, 30.0, 269.0), 1.15, Color(1.0, 0.80, 0.36), -PI * 0.5, "sans_bold", 8, Color(0.05, 0.05, 0.08, 0.9))
	# 广场北侧非机动车与街道家具
	HdUtil.bike_row(w, g, 250.0, 170.2, 0.0, 12, 0.72)
	for bx in [286.0, 296.0, 306.0, 316.0]:
		Arch.bench(g, bx, 216.0, PI)
		Arch.bench(g, bx, 250.0, 0.0)
		YmyDistrict._trash_bin(g, bx + 3.0, 217.2, PI)
	w._add_path(305.0, 311.0, 196.0, 204.0, "path")
	w._add_path(305.0, 311.0, 262.0, 270.0, "path")
	g.commit(root, "ZhongguancunMesh", true)


static func _build_zgc_plaza(w: CampusWorld) -> void:
	# 中关村广场中心：双螺旋雕塑、圆形花坛、水景
	w._add_path(295.0, 315.0, 196.0, 270.0, "path_light")
	var root := w._new_root("ZgcPlazaArt", Vector3.ZERO)
	var g := Geo.new(w.mats.d)
	# 中央圆形花坛与台阶
	var c := Vector2(305.0, 232.0)
	g.cyl("pale_stone", 13.5, 14.2, 0.68, Vector3(c.x, 0.0, c.y), 40)
	g.cyl("main_stone", 12.8, 13.0, 0.10, Vector3(c.x, 0.68, c.y), 40)
	w.flat_geo.disc("grass", c, Vector2(11.6, 11.6), 0.72, 0.06, 40)
	w.flat_geo.ellipse_ring("curb", c, Vector2(11.9, 11.9), Vector2(11.5, 11.5), 0.76, 40)
	# 雕塑基座
	g.cyl("marble_white", 3.6, 4.1, 1.1, Vector3(c.x, 0.66, c.y), 28)
	g.cyl("main_stone", 3.9, 4.2, 0.26, Vector3(c.x, 0.66, c.y), 28)
	# 双螺旋：两条相互缠绕的钢管 + 横档
	var base_y := 1.76
	var top_y := 17.6
	var turns := 1.55
	var segs := 60
	var hr := 2.35
	var prev_a := Vector3.ZERO
	var prev_b := Vector3.ZERO
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var ang := t * turns * TAU
		var yy := base_y + t * (top_y - base_y)
		var pa := Vector3(c.x + cos(ang) * hr, yy, c.y + sin(ang) * hr)
		var pb := Vector3(c.x + cos(ang + PI) * hr, yy, c.y + sin(ang + PI) * hr)
		if i > 0:
			g.cyl_between("chrome", prev_a, pa, 0.26, 10)
			g.cyl_between("chrome", prev_b, pb, 0.26, 10)
		if i % 4 == 2 and i < segs - 1:
			g.cyl_between("steel_gray", pa, pb, 0.075, 6)
		prev_a = pa
		prev_b = pb
	# 顶端银球与基座铭牌
	g.sphere("chrome", 0.72, Vector3(c.x, top_y + 0.6, c.y), 1.35, 18, 9)
	g.cyl("steel_gray", 0.12, 0.2, 1.4, Vector3(c.x, top_y - 0.65, c.y), 10)
	w._add_box_collider(Vector3(c.x, 8.0, c.y), Vector3(6.2, 16.0, 6.2))
	w._add_plaque(w.props_root, "双螺旋 · 中关村", Vector3(c.x, 1.0, c.y + 4.35), 4.4, 0.78, "plaque_blue", Color(0.96, 0.84, 0.55), 0.40, 0.0)
	# 四周花坛与座椅、景观灯
	for i in range(8):
		var a := float(i) / 8.0 * TAU + 0.3927
		var fx := c.x + cos(a) * 17.2
		var fz := c.y + sin(a) * 17.2
		if absf(fx - 305.0) < 7.0 and absf(fz - 232.0) > 12.0:
			continue
		HdUtil._box_planter(g, fx, fz, 1.9, 1.9)
		Arch.bench(g, c.x + cos(a + 0.28) * 16.2, c.y + sin(a + 0.28) * 16.2, -a - 0.28 + PI * 0.5)
	# 广场四角景观柱灯
	for sx: float in [282.0, 328.0]:
		for sz: float in [200.0, 266.0]:
			YmyDistrict._street_light(w, sx, sz)
			g.cyl("metal_lamp", 0.09, 0.16, 5.4, Vector3(sx, 0.0, sz), 10)
			g.sphere("lamp_glass", 0.36, Vector3(sx, 5.6, sz), 1.0, 12, 6)
			w._add_cyl_collider(Vector3(sx, 2.7, sz), 0.22, 5.4)
	g.commit(root, "ZgcPlazaMesh", true)


static func _subway_exit(w: CampusWorld, g: Geo, x: float, z: float, ry: float, title: String, sub: String) -> void:
	g.push_tr(Vector3(x, 0.0, z), ry)
	for sx: float in [-2.8, 2.8]:
		for sz: float in [-1.5, 1.5]:
			g.box("steel_gray", Vector3(0.14, 3.1, 0.14), Vector3(sx, 1.55, sz))
	g.box_b("glass_cool", -3.1, 3.1, 3.05, 3.18, -1.8, 1.8)
	g.box_b("steel_blue", -3.2, 3.2, 3.18, 3.42, -1.9, 1.9)
	g.box_b("glass_cool", -2.72, -2.56, 0.1, 3.0, -1.5, 1.5)
	g.box_b("glass_cool", 2.56, 2.72, 0.1, 3.0, -1.5, 1.5)
	g.box_b("black_iron", -2.5, 2.5, 0.0, 0.08, -1.4, 1.4)
	# 下行楼梯示意
	for i in range(5):
		g.box("rail_concrete", Vector3(2.4, 0.16, 0.5), Vector3(0.0, 0.35 - float(i) * 0.16, 0.9 - float(i) * 0.5))
	g.pop()
	w._add_plaque(w.props_root, title, Vector3(x, 0.0, z) + Basis(Vector3.UP, ry) * Vector3(0.0, 2.55, -1.62), 5.6, 0.82, "sign_blue", Color(0.97, 0.97, 0.93), 0.44, ry, "line_yellow")
	w._label(w.props_root, sub, Vector3(x, 0.0, z) + Basis(Vector3.UP, ry) * Vector3(0.0, 1.98, -1.62), 0.27, Color(0.97, 0.96, 0.90), "sans_bold", ry + PI, 4, Color(0.02, 0.03, 0.05, 0.7))
	w._add_box_collider(Vector3(x, 1.4, z) + Basis(Vector3.UP, ry) * Vector3(-2.64, 0.0, 0.0), Vector3(0.2, 2.8, 3.0), ry)
	w._add_box_collider(Vector3(x, 1.4, z) + Basis(Vector3.UP, ry) * Vector3(2.64, 0.0, 0.0), Vector3(0.2, 2.8, 3.0), ry)


static func _build_zgc_subsurface(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	# 海淀黄庄站出入口（中关村广场南侧，面向中关村大街）
	_subway_exit(w, g, 281.5, 268.0, -PI * 0.5, "海淀黄庄站 A口", "地铁4号线 · 10号线")
	_subway_exit(w, g, 241.5, 266.0, PI * 0.5, "海淀黄庄站 B口", "地铁4号线 · 10号线")
	g.commit(w.props_root, "ZgcSubwayExits", true)


# ============================================================ 植被与行人

static func _tree_ok(w: CampusWorld, x: float, z: float, margin: float = 1.6) -> bool:
	var p := Vector2(x, z)
	if x < -170.0 or x > 470.0 or z < -170.0 or z > 468.0:
		return false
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
		if (pow((x - c2.x) / (rr.x + 2.5), 2.0) + pow((z - c2.y) / (rr.y + 2.5), 2.0)) < 1.0:
			return false
	return true


static func _try_tree(w: CampusWorld, kind: String, x: float, z: float, s: float = 0.85, margin: float = 1.6) -> void:
	if _tree_ok(w, x, z, margin):
		YmyDistrict.add_tree(w, kind, x, z, s)


static func _plant_trees(w: CampusWorld) -> void:
	var rng := YmyDistrict.rng
	# 科技园主街与南广场
	for p in [[280.0, 6.0], [288.0, 6.0], [280.0, 32.0], [288.0, 32.0], [280.0, 60.0], [288.0, 60.0], [280.0, 88.0], [288.0, 88.0]]:
		var px: float = p[0]
		var pz: float = p[1]
		if _tree_ok(w, px, pz, 0.8):
			YmyDistrict.add_tree(w, "ginkgo" if int(pz) % 3 == 0 else "blossom", px, pz, 0.62)
	for x in range(244, 328, 10):
		_try_tree(w, "ginkgo" if (x / 10) % 2 == 0 else "plane", float(x), 136.5, 0.7, 1.0)
	# 南广场树阵
	for x in range(244, 328, 12):
		_try_tree(w, "ginkgo", float(x), -70.0, 0.78, 1.0)
	# 中关村广场周围
	for i in range(10):
		var x2 := 280.0 + float(i % 5) * 10.5
		var z2 := 200.0 if i < 5 else 267.5
		_try_tree(w, "ginkgo" if i % 2 == 0 else "plane", x2, z2, 0.62, 0.8)
	# 华清嘉园内院与东升绿地
	for p in [[378.0, 100.0], [402.0, 100.0], [426.0, 100.0], [380.0, 50.0], [396.0, 50.0], [422.0, 50.0]]:
		_try_tree(w, "blossom" if rng.randf() < 0.5 else "round", p[0], p[1], 0.72, 1.0)
	for i in range(14):
		var ang := float(i) / 14.0 * TAU
		_try_tree(w, "willow" if i % 3 == 0 else "round", 402.0 + cos(ang) * 18.0, -76.0 + sin(ang) * 13.0, 0.75, 1.2)
	for i in range(40):
		var tx := rng.randf_range(366.0, 446.0)
		var tz := rng.randf_range(-160.0, 140.0)
		_try_tree(w, ["round", "ginkgo", "plane", "blossom", "pine"][i % 5], tx, tz, rng.randf_range(0.68, 0.95), 2.0)
	# 中关村大街两侧后街
	for i in range(30):
		var tx2 := rng.randf_range(178.0, 238.0)
		var tz2 := rng.randf_range(170.0, 450.0)
		_try_tree(w, ["round", "ginkgo", "plane", "autumn"][i % 4], tx2, tz2, rng.randf_range(0.66, 0.9), 2.2)
	for i in range(24):
		var tx3 := rng.randf_range(332.0, 448.0)
		var tz3 := rng.randf_range(170.0, 450.0)
		_try_tree(w, ["round", "ginkgo", "plane", "autumn", "pine"][i % 5], tx3, tz3, rng.randf_range(0.66, 0.92), 2.2)
	for i in range(14):
		var tx4 := rng.randf_range(240.0, 330.0)
		var tz4 := rng.randf_range(-160.0, -72.0)
		_try_tree(w, ["round", "ginkgo", "plane", "blossom"][i % 4], tx4, tz4, rng.randf_range(0.7, 0.95), 2.2)


static func _build_people(w: CampusWorld) -> void:
	var tops := ["cloth_white", "cloth_black", "cloth_navy", "cloth_denim", "cloth_red", "cloth_yellow", "cloth_green", "cloth_pink", "cloth_khaki"]
	var bots := ["cloth_black", "cloth_denim", "cloth_khaki", "cloth_navy", "cloth_black"]
	var rng := YmyDistrict.rng
	var routes := [
		# 科技园主街与南广场
		[282.0, -42.0, 282.0, 96.0, 1.2], [285.0, 90.0, 285.0, -40.0, 1.15], [288.0, 10.0, 288.0, 100.0, 1.1],
		[250.0, -58.0, 320.0, -58.0, 1.15], [318.0, -52.0, 250.0, -52.0, 1.2],
		[282.0, 150.0 - 8.0, 328.0, 140.0, 1.2], [240.0, 139.0, 278.0, 139.0, 1.25],
		# 五道口站楼梯与华清嘉园门口
		[333.0, 100.0, 333.0, 122.0, 1.0], [363.0, 202.0, 363.0, 180.0, 1.0], [360.0, 100.0, 380.0, 100.0, 1.1], [378.0, 88.0, 410.0, 88.0, 1.05],
		[365.5, 10.0, 365.5, 56.0, 1.15], [366.0, 126.0, 366.0, 160.0, 1.1],
		# 中关村广场
		[305.0, 198.0, 305.0, 266.0, 1.2], [305.0, 264.0, 305.0, 200.0, 1.12],
		[284.0, 232.0, 327.0, 232.0, 1.1], [327.0, 226.0, 288.0, 226.0, 1.15],
		[290.0, 208.0, 320.0, 212.0, 0.95], [318.0, 245.0, 290.0, 250.0, 1.0],
		# 海龙 / 鼎好门前
		[238.0, 190.0, 238.0, 420.0, 1.25], [238.0, 400.0, 238.0, 240.0, 1.18],
		[222.0, 178.0, 222.0, 430.0, 1.1],
	]
	for r in routes:
		var ax: float = r[0]
		var az: float = r[1]
		var bx: float = r[2]
		var bz: float = r[3]
		var sp: float = r[4]
		var top: String = tops[rng.randi_range(0, tops.size() - 1)]
		var bot: String = bots[rng.randi_range(0, bots.size() - 1)]
		var opt := {"bag": rng.randf() < 0.6, "long_hair": rng.randf() < 0.35, "bag_mat": "cloth_black" if rng.randf() < 0.5 else "cloth_khaki"}
		YmyDistrict.add_walker(w, ax, az, bx, bz, top, bot, sp * rng.randf_range(0.9, 1.1), opt)
	# 广场坐着/站立的静态人群
	var g := Geo.new(w.mats.d)
	var sit_pos := [[292.0, 222.0, 0.4], [318.0, 222.0, -0.5], [300.0, 244.0, 2.6], [312.0, 244.0, -2.7], [286.0, 240.0, 1.3], [324.0, 238.0, -1.5]]
	for sp2 in sit_pos:
		var top2: String = tops[rng.randi_range(0, tops.size() - 1)]
		var bot2: String = bots[rng.randi_range(0, bots.size() - 1)]
		Arch.bench(g, sp2[0], sp2[1], sp2[2])
		YmyDistrict.add_walker(w, sp2[0] - 0.2, sp2[1], sp2[0] + 0.2, sp2[1], top2, bot2, 0.02, {"bag": rng.randf() < 0.5})
	# 科技园主街 / 卖场门口静态行人
	for i in range(10):
		var px := rng.randf_range(244.0, 324.0)
		var pz := rng.randf_range(-64.0, -50.0)
		YmyDistrict.add_walker(w, px, pz, px + 0.6, pz + 0.4, tops[i % tops.size()], bots[i % bots.size()], 0.02, {"bag": i % 2 == 0})
	g.commit(w.props_root, "ZgcPeopleBenches", true)