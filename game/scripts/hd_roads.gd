class_name HdRoads
extends RefCounted
## 海淀扩展区路网：成府路、中关村大街、学院路、信息路、上地信息路与上地各街，
## 含车道标线、斑马线、红绿灯、路灯、公交站、路牌、绿化、车辆与行人。

const CF_Z1 := 142.0
const CF_Z2 := 162.0
const ZGC_X1 := 244.0
const ZGC_X2 := 268.0
const XY_X1 := 336.0
const XY_X2 := 360.0
const SD_X1 := -424.0
const SD_X2 := -400.0

static func build(w: CampusWorld) -> void:
	_roads(w)
	_sidewalks(w)
	_markings(w)
	_lamps_and_lights(w)
	_signs_and_shelters(w)
	_furniture(w)
	_plant_street_trees(w)
	_vehicles(w)
	_people(w)


# ============================================================ 路面

static func _roads(w: CampusWorld) -> void:
	# 成府路（东西向）
	w._add_path(-183.0, 470.0, CF_Z1, CF_Z2, "road")
	# 中关村大街（南北向，自南侧接入成府路）
	w._add_path(ZGC_X1, ZGC_X2, 162.0, 470.0, "road")
	# 学院路（南北向，穿过成府路）
	w._add_path(XY_X1, XY_X2, -170.0, CF_Z1, "road")
	w._add_path(XY_X1, XY_X2, CF_Z2, 470.0, "road")
	# 信息路（上地南缘，连接中关村北大街北端）
	w._add_path(-424.0, -183.0, -286.0, -262.0, "road")
	# 上地信息路
	w._add_path(SD_X1, SD_X2, -660.0, -286.0, "road")
	# 上地三街 / 四街 / 五街 / 六街（被上地信息路分成东西两段）
	for band in [[-390.0, -378.0], [-456.0, -444.0], [-522.0, -510.0], [-596.0, -584.0]]:
		var z1: float = band[0]
		var z2: float = band[1]
		w._add_path(-540.0, SD_X1, z1, z2, "road")
		w._add_path(SD_X2, -250.0, z1, z2, "road")
	# 颐和园路（圆明园西墙外）与清华西路（圆明园南墙外）
	w._add_path(-594.0, -578.0, -160.0, 24.0, "road")
	w._add_path(-594.0, -578.0, 56.0, 226.0, "road")
	w._add_path(-604.0, -183.0, 226.0, 248.0, "road")
	# 颐和园东宫门广场（打断颐和园路，形成门前步行广场）
	w._add_path(-604.0, -570.0, 24.0, 56.0, "plaza_light")


static func _sidewalks(w: CampusWorld) -> void:
	# 成府路：北侧 z137..142、南侧 z162..167，避开两个路口
	var cf_walk := [[-183.0, 244.0], [268.0, 336.0], [360.0, 470.0]]
	for seg in cf_walk:
		var xa: float = seg[0]
		var xb: float = seg[1]
		w._add_path(xa, xb, CF_Z1 - 5.0, CF_Z1, "path_light")
		w._add_path(xa, xb, CF_Z2, CF_Z2 + 5.0, "path_light")
	# 中关村大街两侧（z 167..470）
	w._add_path(ZGC_X1 - 6.0, ZGC_X1, 167.0, 470.0, "path_light")
	w._add_path(ZGC_X2, ZGC_X2 + 6.0, 167.0, 470.0, "path_light")
	# 学院路两侧
	for zr in [[-170.0, 137.0], [167.0, 470.0]]:
		var za: float = zr[0]
		var zb: float = zr[1]
		w._add_path(XY_X1 - 6.0, XY_X1, za, zb, "path_light")
		w._add_path(XY_X2, XY_X2 + 6.0, za, zb, "path_light")
	# 信息路北侧人行道 + 南侧（圆明园北墙外窄带）
	w._add_path(-424.0, -183.0, -292.0, -286.0, "path_light")
	w._add_path(-424.0, -214.0, -262.0, -258.0, "path_light")
	# 上地信息路两侧
	w._add_path(SD_X1 - 6.0, SD_X1, -660.0, -286.0, "path_light")
	w._add_path(SD_X2, SD_X2 + 6.0, -660.0, -286.0, "path_light")
	# 上地各街人行道
	for band in [[-390.0, -378.0], [-456.0, -444.0], [-522.0, -510.0], [-596.0, -584.0]]:
		var z1: float = band[0]
		var z2: float = band[1]
		w._add_path(-540.0, SD_X1 - 6.0, z1 - 3.0, z1, "path_light")
		w._add_path(-540.0, SD_X1 - 6.0, z2, z2 + 3.0, "path_light")
		w._add_path(SD_X2 + 6.0, -250.0, z1 - 3.0, z1, "path_light")
		w._add_path(SD_X2 + 6.0, -250.0, z2, z2 + 3.0, "path_light")
	# 颐和园路两侧与清华西路北侧
	w._add_path(-604.0, -594.0, -160.0, 24.0, "path_light")
	w._add_path(-578.0, -570.0, -160.0, 24.0, "path_light")
	w._add_path(-604.0, -594.0, 56.0, 226.0, "path_light")
	w._add_path(-578.0, -570.0, 56.0, 226.0, "path_light")
	w._add_path(-604.0, -183.0, 222.0, 226.0, "path_light")


# ============================================================ 标线

static func _dash_x(g: Geo, x1: float, x2: float, z: float, dash: float = 4.0, gap: float = 5.0) -> void:
	var x := x1
	while x + dash <= x2:
		g.box("line_white", Vector3(dash, 0.014, 0.15), Vector3(x + dash * 0.5, 0.050, z))
		x += dash + gap


static func _dash_z(g: Geo, z1: float, z2: float, x: float, dash: float = 4.0, gap: float = 5.0) -> void:
	var z := z1
	while z + dash <= z2:
		g.box("line_white", Vector3(0.15, 0.014, dash), Vector3(x, 0.050, z + dash * 0.5))
		z += dash + gap


static func _markings(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	# —— 成府路：双黄线 + 车道虚线 + 停止线 + 斑马线 ——
	for seg in [[-183.0, 240.0], [272.0, 332.0], [364.0, 466.0]]:
		var xa: float = seg[0]
		var xb: float = seg[1]
		for dz: float in [-0.22, 0.22]:
			g.box("line_yellow", Vector3(xb - xa, 0.014, 0.13), Vector3((xa + xb) * 0.5, 0.050, 152.0 + dz))
		_dash_x(g, xa, xb, 147.0)
		_dash_x(g, xa, xb, 157.0)
	# 成府路斑马线（横穿成府路）
	for cx: float in [-177.0, 239.0, 273.0, 331.0, 365.0, 301.0, 456.0]:
		HdUtil.crosswalk(w, g, cx, 152.0, "z", 20.0, 4.2)
	# 停止线：西向东在南半幅（z 152..162），东向西在北半幅
	g.box("line_white", Vector3(0.35, 0.014, 9.2), Vector3(236.0, 0.050, 157.0))
	g.box("line_white", Vector3(0.35, 0.014, 9.2), Vector3(276.0, 0.050, 147.0))
	g.box("line_white", Vector3(0.35, 0.014, 9.2), Vector3(328.0, 0.050, 157.0))
	g.box("line_white", Vector3(0.35, 0.014, 9.2), Vector3(368.0, 0.050, 147.0))
	g.box("line_white", Vector3(0.35, 0.014, 9.2), Vector3(-184.0 + 8.0, 0.050, 157.0))

	# —— 中关村大街 ——
	for seg in [[166.0, 262.0], [270.0, 466.0]]:
		var za: float = seg[0]
		var zb: float = seg[1]
		for dx: float in [-0.22, 0.22]:
			g.box("line_yellow", Vector3(0.13, 0.014, zb - za), Vector3(256.0 + dx, 0.050, (za + zb) * 0.5))
		_dash_z(g, za, zb, 250.0)
		_dash_z(g, za, zb, 262.0)
	for cz: float in [170.0, 266.0, 340.0, 455.0]:
		HdUtil.crosswalk(w, g, 256.0, cz, "x", 24.0, 4.2)
	g.box("line_white", Vector3(10.0, 0.014, 0.35), Vector3(250.0, 0.050, 165.0))
	g.box("line_white", Vector3(10.0, 0.014, 0.35), Vector3(262.0, 0.050, 272.0))
	g.box("line_white", Vector3(10.0, 0.014, 0.35), Vector3(250.0, 0.050, 265.5))

	# —— 学院路 ——
	for seg in [[-166.0, 134.0], [164.0, 466.0]]:
		var za2: float = seg[0]
		var zb2: float = seg[1]
		for dx2: float in [-0.22, 0.22]:
			g.box("line_yellow", Vector3(0.13, 0.014, zb2 - za2), Vector3(348.0 + dx2, 0.050, (za2 + zb2) * 0.5))
		_dash_z(g, za2, zb2, 342.0)
		_dash_z(g, za2, zb2, 354.0)
	for cz2: float in [-150.0, -40.0, 130.0, 172.0, 300.0, 404.0]:
		HdUtil.crosswalk(w, g, 348.0, cz2, "x", 24.0, 4.2)
	g.box("line_white", Vector3(11.0, 0.014, 0.35), Vector3(342.0, 0.050, 133.0))
	g.box("line_white", Vector3(11.0, 0.014, 0.35), Vector3(354.0, 0.050, 167.0))
	g.box("line_white", Vector3(11.0, 0.014, 0.35), Vector3(342.0, 0.050, 165.0))

	# —— 信息路 ——
	for dz2: float in [-274.22, -273.78]:
		g.box("line_yellow", Vector3(236.0, 0.014, 0.13), Vector3(-301.0, 0.050, dz2))
	_dash_x(g, -420.0, -188.0, -279.5)
	_dash_x(g, -420.0, -188.0, -268.5)
	for cx2: float in [-420.0, -310.0, -198.0]:
		HdUtil.crosswalk(w, g, cx2, -274.0, "z", 24.0, 4.0)

	# —— 上地信息路 ——
	for dx3: float in [-412.22, -411.78]:
		g.box("line_yellow", Vector3(0.13, 0.014, 370.0), Vector3(dx3, 0.050, -476.0))
	_dash_z(g, -656.0, -290.0, -418.0)
	_dash_z(g, -656.0, -290.0, -406.0)
	for cz3: float in [-393.5, -441.0, -507.5, -581.0, -298.0]:
		HdUtil.crosswalk(w, g, -412.0, cz3, "x", 24.0, 4.0)

	# —— 上地三至六街 ——
	for band in [[-390.0, -378.0], [-456.0, -444.0], [-522.0, -510.0], [-596.0, -584.0]]:
		var z1: float = band[0]
		var z2: float = band[1]
		var zc := (z1 + z2) * 0.5
		for seg2 in [[-540.0, -430.0], [-394.0, -250.0]]:
			var xa2: float = seg2[0]
			var xb2: float = seg2[1]
			g.box("line_yellow", Vector3(xb2 - xa2, 0.014, 0.13), Vector3((xa2 + xb2) * 0.5, 0.050, zc))
			_dash_x(g, xa2, xb2, zc - 3.0, 3.0, 4.5)
			_dash_x(g, xa2, xb2, zc + 3.0, 3.0, 4.5)
		HdUtil.crosswalk(w, g, -427.5, zc, "z", 12.0, 3.6)
		HdUtil.crosswalk(w, g, -396.5, zc, "z", 12.0, 3.6)

	# —— 颐和园路 / 清华西路 ——
	for seg3 in [[-156.0, 20.0], [60.0, 222.0]]:
		var za3: float = seg3[0]
		var zb3: float = seg3[1]
		for dx4: float in [-0.2, 0.2]:
			g.box("line_yellow", Vector3(0.12, 0.014, zb3 - za3), Vector3(-586.0 + dx4, 0.050, (za3 + zb3) * 0.5))
		_dash_z(g, za3, zb3, -590.0, 3.5, 4.5)
		_dash_z(g, za3, zb3, -582.0, 3.5, 4.5)
	HdUtil.crosswalk(w, g, -586.0, 62.0, "x", 16.0, 4.0)
	HdUtil.crosswalk(w, g, -590.0, 236.5, "z", 22.0, 4.2)
	HdUtil.crosswalk(w, g, -400.0, 236.5, "z", 22.0, 4.2)
	_dash_x(g, -574.0, -188.0, 234.0)
	_dash_x(g, -574.0, -188.0, 240.0)
	for dx5: float in [239.78, 240.22]:
		g.box("line_yellow", Vector3(420.0, 0.014, 0.13), Vector3(-392.0, 0.050, dx5))
	g.commit(w.props_root, "HdRoadMarkings", false)


# ============================================================ 路灯、信号灯

static func _lamp_z(g: Geo, x: float, z: float, arm_dir: float) -> void:
	# 东西向道路上的路灯：灯臂沿 z 伸向路面（arm_dir=+1 → +z）
	g.cyl("metal_lamp", 0.095, 0.165, 10.6, Vector3(x, 0.0, z), 12)
	g.cyl("metal_lamp", 0.24, 0.28, 0.55, Vector3(x, 0.0, z), 12)
	g.cyl_between("metal_lamp", Vector3(x, 10.3, z), Vector3(x, 10.9, z + arm_dir * 2.6), 0.07, 8)
	g.cyl_between("metal_lamp", Vector3(x, 10.9, z + arm_dir * 2.6), Vector3(x, 10.92, z + arm_dir * 3.3), 0.07, 8)
	g.box("metal_lamp", Vector3(0.34, 0.13, 0.82), Vector3(x, 10.92, z + arm_dir * 3.75))
	g.box("lamp_glass", Vector3(0.26, 0.05, 0.66), Vector3(x, 10.84, z + arm_dir * 3.75))
	# 灯笼 / 道旗挂件，增加中国城市街道辨识度
	g.cyl("metal_lamp", 0.035, 0.035, 0.5, Vector3(x, 9.1, z), 6)
	g.box("lantern_red", Vector3(0.42, 0.52, 0.42), Vector3(x, 8.75, z))


static func _lamps_and_lights(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	var light_spots: Array = []
	# 成府路（避开路口：中关村大街 244..268，学院路 336..360）
	var lx := -170.0
	var li := 0
	while lx < 464.0:
		var blocked := (lx > 236.0 and lx < 274.0) or (lx > 328.0 and lx < 368.0)
		if not blocked:
			_lamp_z(g, lx, 140.4, 1.0)
			if li % 3 == 0:
				light_spots.append(Vector3(lx + 2.0, 10.2, 144.0))
		var lx2 := lx + 13.0
		var blocked2 := (lx2 > 236.0 and lx2 < 274.0) or (lx2 > 328.0 and lx2 < 368.0)
		if not blocked2 and lx2 < 464.0:
			_lamp_z(g, lx2, 163.6, -1.0)
		lx += 26.0
		li += 1
	# 中关村大街
	var lz := 174.0
	while lz < 466.0:
		YmyDistrict._road_lamp(g, 242.2, lz, 1.0)
		YmyDistrict._road_lamp(g, 269.8, lz + 13.0, -1.0)
		if int(lz) % 3 == 0:
			light_spots.append(Vector3(244.0, 10.2, lz))
		lz += 26.0
	# 学院路
	lz = -160.0
	while lz < 462.0:
		if absf(lz - 152.0) > 18.0:
			YmyDistrict._road_lamp(g, 333.8, lz, 1.0)
			YmyDistrict._road_lamp(g, 362.2, lz + 13.0, -1.0)
			if int(lz) % 4 == 0:
				light_spots.append(Vector3(336.0, 10.2, lz))
		lz += 26.0
	# 上地信息路
	lz = -650.0
	while lz < -292.0:
		YmyDistrict._road_lamp(g, -429.2, lz, 1.0)
		YmyDistrict._road_lamp(g, -394.8, lz + 13.0, -1.0)
		if int(lz) % 4 == 0:
			light_spots.append(Vector3(-424.0, 10.2, lz))
		lz += 26.0
	# 信息路
	var lx3 := -414.0
	while lx3 < -190.0:
		_lamp_z(g, lx3, -290.6, 1.0)
		_lamp_z(g, lx3 + 13.0, -259.0, -1.0)
		lx3 += 26.0
	# 上地各街
	for band in [[-390.0, -378.0], [-456.0, -444.0], [-522.0, -510.0], [-596.0, -584.0]]:
		var z1: float = band[0]
		var z2: float = band[1]
		var xx := -534.0
		while xx < -252.0:
			if absf(xx - (-412.0)) > 16.0:
				_lamp_z(g, xx, z1 - 1.4, 1.0)
				if xx + 13.0 < -252.0 and absf(xx + 13.0 - (-412.0)) > 16.0:
					_lamp_z(g, xx + 13.0, z2 + 1.4, -1.0)
			xx += 26.0
	# 清华西路 / 颐和园路
	lx = -600.0
	while lx < -196.0:
		_lamp_z(g, lx, 227.0, 1.0)
		lx += 26.0
	lz = -150.0
	while lz < 220.0:
		if absf(lz - 40.0) > 18.0:
			YmyDistrict._road_lamp(g, -592.8, lz, 1.0)
			YmyDistrict._road_lamp(g, -579.2, lz + 13.0, -1.0)
		lz += 26.0
	# 红绿灯
	YmyDistrict._traffic_light(w, 240.2, 140.2, 0.0, true)
	YmyDistrict._traffic_light(w, 271.8, 140.2, -PI * 0.5, false)
	YmyDistrict._traffic_light(w, 332.0, 140.2, 0.0, true)
	YmyDistrict._traffic_light(w, 364.0, 140.2, PI * 0.5, true)
	YmyDistrict._traffic_light(w, 332.0, 163.8, PI, false)
	YmyDistrict._traffic_light(w, 364.0, 163.8, -PI * 0.5, false)
	YmyDistrict._traffic_light(w, 240.2, 168.2, PI * 0.5, false)
	YmyDistrict._traffic_light(w, 271.8, 168.2, 0.0, true)
	for band in [[-390.0, -378.0], [-456.0, -444.0], [-522.0, -510.0], [-596.0, -584.0]]:
		var z1b: float = band[0]
		var z2b: float = band[1]
		YmyDistrict._traffic_light(w, -428.2, z1b - 1.8, 0.0, true)
		YmyDistrict._traffic_light(w, -395.8, z2b + 1.8, PI, false)
		YmyDistrict._traffic_light(w, -400.2, z1b - 1.8, PI * 0.5, true)
		YmyDistrict._traffic_light(w, -423.8, z2b + 1.8, -PI * 0.5, false)
	YmyDistrict._traffic_light(w, -183.0 + 0.0, 140.2, 0.0, true)
	YmyDistrict._traffic_light(w, -416.0, -289.8, 0.0, true)
	YmyDistrict._traffic_light(w, -416.0, -258.2, PI, true)
	YmyDistrict._traffic_light(w, -590.2, 60.8, 0.0, true)
	g.commit(w.props_root, "HdStreetLamps", true)
	# 夜间照明：稀疏的全向灯（控制总量）
	var idx := 1
	for sp: Vector3 in light_spots:
		if idx % 2 == 1:
			YmyDistrict._street_light(w, sp.x, sp.z)
		idx += 1


# ============================================================ 路牌、公交站

static func _road_sign_text(w: CampusWorld, g: Geo, title: String, sub: String, x: float, z: float, ry: float) -> void:
	YmyDistrict._road_sign(g, title, sub, Color(0.07, 0.27, 0.58), Vector3(x, 0.060, z), ry)
	var b := Basis(Vector3.UP, ry)
	var p := Vector3(x, 0.060, z)
	w._label(w.props_root, title, p + b * Vector3(0.0, 2.46, 0.085), 0.30, Color(0.97, 0.97, 0.93), "sans_bold", ry)
	w._label(w.props_root, sub, p + b * Vector3(0.0, 2.19, 0.085), 0.16, Color(0.92, 0.94, 0.95), "sans_medium", ry)
	w._label(w.props_root, title, p + b * Vector3(0.0, 2.46, -0.085), 0.30, Color(0.97, 0.97, 0.93), "sans_bold", ry + PI)
	w._label(w.props_root, sub, p + b * Vector3(0.0, 2.19, -0.085), 0.16, Color(0.92, 0.94, 0.95), "sans_medium", ry + PI)


static func _signs_and_shelters(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	# 路名牌
	_road_sign_text(w, g, "成府路", "CHENGFU RD", -150.0, 139.0, 0.0)
	_road_sign_text(w, g, "成府路", "CHENGFU RD", 150.0, 139.0, 0.0)
	_road_sign_text(w, g, "成府路", "CHENGFU RD", 318.0, 164.2, 0.0)
	_road_sign_text(w, g, "成府路", "CHENGFU RD", 420.0, 139.0, 0.0)
	_road_sign_text(w, g, "中关村大街", "ZHONGGUANCUN ST", 240.5, 200.0, PI * 0.5)
	_road_sign_text(w, g, "中关村大街", "ZHONGGUANCUN ST", 271.5, 360.0, PI * 0.5)
	_road_sign_text(w, g, "学院路", "XUEYUAN RD", 333.5, 40.0, 0.0)
	_road_sign_text(w, g, "学院路", "XUEYUAN RD", 362.5, 240.0, 0.0)
	_road_sign_text(w, g, "信息路", "XINXI RD", -330.0, -290.8, 0.0)
	_road_sign_text(w, g, "上地信息路", "SHANGDI XINXI RD", -430.6, -340.0, PI * 0.5)
	_road_sign_text(w, g, "上地信息路", "SHANGDI XINXI RD", -393.4, -540.0, PI * 0.5)
	_road_sign_text(w, g, "上地三街", "SHANGDI 3RD ST", -500.0, -392.6, 0.0)
	_road_sign_text(w, g, "上地四街", "SHANGDI 4TH ST", -300.0, -458.6, 0.0)
	_road_sign_text(w, g, "上地五街", "SHANGDI 5TH ST", -523.8, -524.6, 0.0)
	_road_sign_text(w, g, "上地六街", "SHANGDI 6TH ST", -300.0, -598.6, 0.0)
	_road_sign_text(w, g, "颐和园路", "YIHEYUAN RD", -604.5, 120.0, -PI * 0.5)
	_road_sign_text(w, g, "清华西路", "QINGHUA WEST RD", -420.0, 222.0, 0.0)
	g.commit(w.props_root, "HdRoadSigns", true)
	# 公交站
	HdUtil.bus_shelter(w, 118.0, 139.8, 0.0, "成府路 · 清华园", "331路  375路  438路\n549路  579路  601路\n夜8路", "")
	HdUtil.bus_shelter(w, 392.0, 139.8, 0.0, "成府路 · 五道口", "307路  331路  375路\n398路  630路  专15路", "")
	HdUtil.bus_shelter(w, 271.8, 300.0, -PI * 0.5, "中关村大街 · 中关村南", "302路  320路  332路\n355路  365路  614路", "")
	HdUtil.bus_shelter(w, 240.4, 232.0, PI * 0.5, "中关村大街 · 海淀黄庄北", "304路  386路  611路\n671路  夜9路", "")
	HdUtil.bus_shelter(w, 333.6, -20.0, PI * 0.5, "学院路 · 成府路口北", "392路  398路  490路\n632路  夜14路", "")
	HdUtil.bus_shelter(w, -394.4, -468.0, -PI * 0.5, "上地信息路 · 上地站", "447路  521路  603路\n运通114路  专14路", "")
	HdUtil.bus_shelter(w, -430.6, -356.0, PI * 0.5, "上地信息路 · 上地三街", "365路  393路  447路\n642路  运通105路", "")
	HdUtil.bus_shelter(w, -300.0, -259.8, PI, "信息路 · 上地南口", "320路  393路  432路\n614路  681路", "")


# ============================================================ 街道家具

static func _furniture(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	# 井盖
	for p in [[-100.0, 148.5], [30.0, 156.0], [180.0, 149.0], [402.0, 156.5], [250.5, 220.0], [261.0, 330.0], [272.5, 410.0], [341.5, 80.0], [354.0, -90.0], [-417.5, -380.0], [-407.5, -500.0], [-340.0, -272.0], [-586.5, 100.0], [-360.0, 233.0]]:
		HdUtil.manhole(g, p[0], p[1])
	# 消防栓
	for p in [[-60.0, 140.8], [200.0, 164.0], [271.0, 192.0], [240.8, 390.0], [362.5, 120.0], [-430.2, -472.0], [-393.8, -300.0], [-590.2, 180.0]]:
		HdUtil.hydrant(g, p[0], p[1])
	# 垃圾桶
	for p in [[-176.0, 141.0, 0.0], [100.0, 165.2, PI], [236.0, 140.8, 0.0], [270.0, 166.0, PI], [238.2, 240.0, 0.0], [272.0, 310.0, PI], [330.2, 30.0, 0.0], [362.2, 190.0, PI], [-428.2, -330.0, 0.0], [-393.8, -420.0, PI], [-560.0, -394.2, PI], [-330.0, -456.2, 0.0], [-586.0, 20.0, PI], [-380.0, 224.8, 0.0]]:
		YmyDistrict._trash_bin(g, p[0], p[1], p[2])
	# 人行护栏：成府路靠近学校与路口处
	for seg in [[-176.0, -60.0], [90.0, 200.0], [400.0, 462.0]]:
		var xa: float = seg[0]
		var xb: float = seg[1]
		var x := xa
		while x <= xb + 0.01:
			g.box("metal_lamp", Vector3(0.07, 1.05, 0.07), Vector3(x, 0.525, 165.8))
			g.sphere("metal_lamp", 0.055, Vector3(x, 1.08, 165.8), 1.0, 8, 4)
			x += 2.0
		g.box("metal_lamp", Vector3(xb - xa, 0.06, 0.055), Vector3((xa + xb) * 0.5, 1.0, 165.8))
		g.box("metal_lamp", Vector3(xb - xa, 0.05, 0.045), Vector3((xa + xb) * 0.5, 0.52, 165.8))
		var xx := xa + 0.25
		while xx < xb:
			g.box("metal_lamp", Vector3(0.03, 0.46, 0.03), Vector3(xx, 0.76, 165.8))
			xx += 0.42
	# 共享单车成排停放
	HdUtil.bike_row(w, g, 148.0, 139.6, PI, 12, 0.72)
	HdUtil.bike_row(w, g, 214.0, 139.6, PI, 10, 0.72)
	HdUtil.bike_row(w, g, 310.0, 164.4, 0.0, 14, 0.72)
	HdUtil.bike_row(w, g, 386.0, 164.4, 0.0, 12, 0.72)
	HdUtil.bike_row(w, g, 272.4, 205.0, -PI * 0.5, 12, 0.72)
	HdUtil.bike_row(w, g, 239.6, 286.0, PI * 0.5, 10, 0.72)
	HdUtil.bike_row(w, g, 362.4, 158.0 + 26.0, -PI * 0.5, 12, 0.72)
	HdUtil.bike_row(w, g, -399.4 + 5.0, -450.0, -PI * 0.5, 12, 0.72)
	HdUtil.bike_row(w, g, -594.8, 44.0, 0.0, 10, 0.72)
	HdUtil.bike_row(w, g, 40.0, 139.6, PI, 10, 0.72)
	# 石球隔离墩（校园门区 / 地铁口 / 广场入口）
	for p in [[-176.0, 139.2], [-170.0, 139.2], [-164.0, 139.2], [286.0, 170.0], [292.0, 170.0], [298.0, 170.0], [304.0, 170.0], [310.0, 170.0], [-592.0, 26.0], [-590.0, 26.0], [-588.0, 26.0], [-592.0, 54.0], [-590.0, 54.0], [-588.0, 54.0]]:
		YmyDistrict._bollard(g, p[0], p[1])
	g.commit(w.props_root, "HdFurniture", true)


# ============================================================ 行道树

static func _plant_street_trees(w: CampusWorld) -> void:
	var kinds := ["plane", "plane", "ginkgo", "round", "plane", "ginkgo"]
	var ki := 0
	# 成府路北侧 & 南侧
	var x := -176.0
	while x < 464.0:
		var blocked_n := (x > 232.0 and x < 276.0) or (x > 326.0 and x < 370.0) or (x > 108.0 and x < 128.0) or (x > 382.0 and x < 402.0) or (x > 300.0 and x < 318.0) or (x > 272.0 and x < 288.0)
		if not blocked_n:
			var ymy := YmyDistrict.rng
			YmyDistrict.add_tree(w, kinds[ki % 6], x, 139.5, 0.86 + ymy.randf_range(-0.06, 0.08))
		var blocked_s := (x > 232.0 and x < 276.0) or (x > 326.0 and x < 370.0) or (x > 302.0 and x < 320.0) or (x > 372.0 and x < 392.0) or (x > 4.0 and x < 24.0)
		if not blocked_s:
			YmyDistrict.add_tree(w, kinds[(ki + 2) % 6], x + 5.5, 164.5, 0.86 + YmyDistrict.rng.randf_range(-0.06, 0.08))
		x += 11.0
		ki += 1
	# 中关村大街
	var z := 176.0
	while z < 462.0:
		var blocked2 := (z > 254.0 and z < 278.0) or (z > 290.0 and z < 310.0)
		if not blocked2:
			YmyDistrict.add_tree(w, kinds[ki % 6], 240.8, z, 0.88)
			YmyDistrict.add_tree(w, kinds[(ki + 3) % 6], 271.2, z + 5.5, 0.88)
		z += 11.0
		ki += 1
	# 学院路
	z = -160.0
	while z < 462.0:
		if absf(z - 152.0) > 22.0:
			YmyDistrict.add_tree(w, kinds[ki % 6], 332.8, z, 0.88)
			YmyDistrict.add_tree(w, kinds[(ki + 1) % 6], 363.2, z + 5.5, 0.88)
		z += 11.0
		ki += 1
	# 上地信息路
	z = -652.0
	while z < -296.0:
		YmyDistrict.add_tree(w, kinds[ki % 6], -427.0, z, 0.84)
		YmyDistrict.add_tree(w, kinds[(ki + 2) % 6], -397.0, z + 5.5, 0.84)
		z += 12.0
		ki += 1
	# 信息路
	x = -416.0
	while x < -192.0:
		YmyDistrict.add_tree(w, kinds[ki % 6], x, -289.0, 0.86)
		if x < -214.0:
			YmyDistrict.add_tree(w, kinds[(ki + 1) % 6], x + 5.0, -260.0, 0.78)
		x += 11.0
		ki += 1
	# 上地各街
	for band_z in [-376.0, -442.0, -508.0, -582.0]:
		x = -536.0
		while x < -254.0:
			if absf(x - (-412.0)) > 14.0:
				YmyDistrict.add_tree(w, "plane" if ki % 2 == 0 else "ginkgo", x, band_z, 0.82)
			x += 14.0
			ki += 1
	# 清华西路 & 颐和园路
	x = -598.0
	while x < -192.0:
		YmyDistrict.add_tree(w, kinds[ki % 6], x, 224.4, 0.82)
		x += 12.0
		ki += 1
	z = -150.0
	while z < 220.0:
		if absf(z - 40.0) > 18.0:
			YmyDistrict.add_tree(w, "willow" if ki % 3 == 0 else "plane", -601.6, z, 0.88)
		z += 12.0
		ki += 1


# ============================================================ 车辆

static func _moving_car(w: CampusWorld, a: Vector2, b: Vector2, t0: float, paint: String, speed: float) -> void:
	var d := (b - a).normalized()
	var ry := atan2(-d.x, -d.y)
	var pos := a.lerp(b, t0)
	YmyDistrict._add_car(w, pos.x, pos.y, ry, paint, 0.0, true, 1.0)
	var v: Dictionary = w.vehicles[w.vehicles.size() - 1]
	v["kind"] = "line"
	v["a"] = a
	v["b"] = b
	v["t"] = t0
	v["dir"] = 1.0
	v["speed"] = speed
	v["y"] = 0.0
	(v["node"] as Node3D).rotation.y = ry


static func _moving_bus(w: CampusWorld, a: Vector2, b: Vector2, t0: float, speed: float, route: String) -> void:
	var d := (b - a).normalized()
	var ry := atan2(-d.x, -d.y)
	var pos := a.lerp(b, t0)
	YmyDistrict._add_bus(w, pos.x, pos.y, ry, 0.0, true, route)
	var v: Dictionary = w.vehicles[w.vehicles.size() - 1]
	v["kind"] = "line"
	v["a"] = a
	v["b"] = b
	v["t"] = t0
	v["dir"] = 1.0
	v["speed"] = speed
	v["y"] = 0.0
	(v["node"] as Node3D).rotation.y = ry


static func _vehicles(w: CampusWorld) -> void:
	# 成府路：东行（z=157）/ 西行（z=147）
	_moving_car(w, Vector2(-178.0, 157.2), Vector2(466.0, 157.2), 0.10, "car_white", 8.5)
	_moving_car(w, Vector2(-178.0, 157.2), Vector2(466.0, 157.2), 0.38, "car_black", 9.0)
	_moving_car(w, Vector2(-178.0, 157.2), Vector2(466.0, 157.2), 0.66, "car_silver", 8.0)
	_moving_bus(w, Vector2(-178.0, 158.6), Vector2(466.0, 158.6), 0.25, 7.2, "331路")
	_moving_car(w, Vector2(466.0, 146.8), Vector2(-178.0, 146.8), 0.08, "car_blue", 8.8)
	_moving_car(w, Vector2(466.0, 146.8), Vector2(-178.0, 146.8), 0.44, "car_red", 8.2)
	_moving_car(w, Vector2(466.0, 146.8), Vector2(-178.0, 146.8), 0.74, "car_gray", 9.2)
	_moving_bus(w, Vector2(466.0, 145.4), Vector2(-178.0, 145.4), 0.55, 7.0, "375路")
	# 中关村大街：南行（x=250）/ 北行（x=262）
	_moving_car(w, Vector2(250.2, 166.0), Vector2(250.2, 466.0), 0.15, "car_black", 9.0)
	_moving_car(w, Vector2(250.2, 166.0), Vector2(250.2, 466.0), 0.55, "car_white", 8.6)
	_moving_bus(w, Vector2(250.2, 166.0), Vector2(250.2, 466.0), 0.35, 7.4, "320路")
	_moving_car(w, Vector2(261.8, 466.0), Vector2(261.8, 166.0), 0.22, "car_silver", 9.0)
	_moving_car(w, Vector2(261.8, 466.0), Vector2(261.8, 166.0), 0.70, "car_blue", 8.4)
	# 学院路：南行（x=342）/ 北行（x=354）
	_moving_car(w, Vector2(342.2, -164.0), Vector2(342.2, 466.0), 0.30, "car_white", 10.0)
	_moving_car(w, Vector2(342.2, -164.0), Vector2(342.2, 466.0), 0.80, "car_gray", 9.5)
	_moving_car(w, Vector2(353.8, 466.0), Vector2(353.8, -164.0), 0.12, "car_black", 9.8)
	_moving_car(w, Vector2(353.8, 466.0), Vector2(353.8, -164.0), 0.62, "car_red", 9.0)
	_moving_bus(w, Vector2(353.8, 466.0), Vector2(353.8, -164.0), 0.85, 7.4, "398路")
	# 上地信息路：南行（x=-418）/ 北行（x=-406）
	_moving_car(w, Vector2(-418.0, -654.0), Vector2(-418.0, -290.0), 0.20, "car_silver", 9.0)
	_moving_car(w, Vector2(-418.0, -654.0), Vector2(-418.0, -290.0), 0.66, "car_white", 8.6)
	_moving_bus(w, Vector2(-418.0, -654.0), Vector2(-418.0, -290.0), 0.45, 7.6, "447路")
	_moving_car(w, Vector2(-406.0, -290.0), Vector2(-406.0, -654.0), 0.12, "car_black", 9.4)
	_moving_car(w, Vector2(-406.0, -290.0), Vector2(-406.0, -654.0), 0.58, "car_blue", 8.8)
	_moving_bus(w, Vector2(-406.0, -290.0), Vector2(-406.0, -654.0), 0.82, 7.2, "521路")
	# 信息路：东行 / 西行
	_moving_car(w, Vector2(-418.0, -270.8), Vector2(-188.0, -270.8), 0.40, "car_white", 8.0)
	_moving_car(w, Vector2(-188.0, -277.2), Vector2(-418.0, -277.2), 0.15, "car_gray", 8.0)
	# 清华西路
	_moving_car(w, Vector2(-598.0, 240.4), Vector2(-188.0, 240.4), 0.35, "car_white", 9.0)
	_moving_car(w, Vector2(-188.0, 233.6), Vector2(-598.0, 233.6), 0.65, "car_black", 9.0)
	# 路侧停车
	var parked := [
		[-120.0, 160.9, PI * 0.5, "car_white"], [-86.0, 160.9, PI * 0.5, "car_black"], [-40.0, 160.9, PI * 0.5, "car_silver"],
		[60.0, 160.9, PI * 0.5, "car_gray"], [150.0, 160.9, PI * 0.5, "car_blue"], [206.0, 160.9, PI * 0.5, "car_red"],
		[408.0, 143.1, PI * 0.5, "car_white"], [424.0, 143.1, PI * 0.5, "car_black"],
		[247.0, 196.0, 0.0, "car_silver"], [247.0, 212.0, 0.0, "car_white"], [265.0, 344.0, PI, "car_black"], [265.0, 360.0, PI, "car_blue"],
		[339.0, 54.0, 0.0, "car_gray"], [339.0, 108.0, 0.0, "car_white"], [357.0, 224.0, PI, "car_red"], [357.0, 242.0, PI, "car_black"],
		[-434.4, -336.0, 0.0, "car_white"], [-434.4, -352.0, 0.0, "car_silver"], [-389.6, -512.0, PI, "car_black"], [-389.6, -530.0, PI, "car_red"],
		[-480.0, -376.1, PI * 0.5, "car_white"], [-330.0, -379.9, PI * 0.5, "car_gray"], [-340.0, -588.1, PI * 0.5, "car_silver"],
	]
	for p in parked:
		YmyDistrict._add_car(w, p[0], p[1], p[2], p[3], 0.0, false)


# ============================================================ 行人

static func _people(w: CampusWorld) -> void:
	var tops := ["cloth_white", "cloth_black", "cloth_navy", "cloth_denim", "cloth_red", "cloth_yellow", "cloth_green", "cloth_pink", "cloth_khaki"]
	var bots := ["cloth_black", "cloth_denim", "cloth_khaki", "cloth_navy", "cloth_black"]
	var rng := YmyDistrict.rng
	# [ax, az, bx, bz, 速度]
	var routes := [
		[-160.0, 139.5, 100.0, 139.5, 1.25], [-100.0, 139.5, 180.0, 139.5, 1.3], [60.0, 139.5, 232.0, 139.5, 1.2],
		[280.0, 139.5, 460.0, 139.5, 1.25], [372.0, 139.5, 456.0, 139.5, 1.15],
		[-170.0, 164.5, 60.0, 164.5, 1.2], [40.0, 164.5, 230.0, 164.5, 1.28],
		[278.0, 164.5, 455.0, 164.5, 1.2], [300.0, 164.5, 395.0, 164.5, 1.1],
		[241.0, 180.0, 241.0, 450.0, 1.22], [241.0, 300.0, 241.0, 200.0, 1.15],
		[271.5, 190.0, 271.5, 452.0, 1.25], [271.5, 420.0, 271.5, 280.0, 1.2],
		[333.2, -150.0, 333.2, 120.0, 1.25], [333.2, 170.0, 333.2, 440.0, 1.2],
		[362.8, -60.0, 362.8, 120.0, 1.15], [362.8, 175.0, 362.8, 430.0, 1.22],
		[-427.0, -640.0, -427.0, -320.0, 1.2], [-397.2, -310.0, -397.2, -630.0, 1.22],
		[-520.0, -385.0, -270.0, -385.0, 1.1], [-450.0, -450.0, -280.0, -450.0, 1.12],
		[-510.0, -516.0, -280.0, -516.0, 1.08], [-400.0, -590.0, -270.0, -590.0, 1.1],
		[-410.0, -289.0, -200.0, -289.0, 1.15], [-300.0, -259.5, -420.0, -259.5, 1.1],
		[-590.0, 70.0, -590.0, 215.0, 1.1], [-430.0, 223.5, -210.0, 223.5, 1.15],
		[288.0, 180.0, 322.0, 260.0, 1.05], [322.0, 260.0, 318.0, 236.0, 0.95],
		[296.0, 140.5, 332.0, 140.5, 1.2], [302.0, 163.5, 334.0, 163.5, 1.25],
	]
	for r in routes:
		var ax: float = r[0]
		var az: float = r[1]
		var bx: float = r[2]
		var bz: float = r[3]
		var sp: float = r[4]
		var top: String = tops[rng.randi_range(0, tops.size() - 1)]
		var bot: String = bots[rng.randi_range(0, bots.size() - 1)]
		var opt := {"bag": rng.randf() < 0.55, "long_hair": rng.randf() < 0.35, "bag_mat": "cloth_black" if rng.randf() < 0.5 else "cloth_khaki"}
		if rng.randf() < 0.12:
			opt["hat"] = "hat_white"
		YmyDistrict.add_walker(w, ax, az, bx, bz, top, bot, sp * rng.randf_range(0.9, 1.12), opt)