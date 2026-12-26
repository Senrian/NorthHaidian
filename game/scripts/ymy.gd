class_name YmyDistrict
extends RefCounted
## 校外延伸区：清华西门 — 中关村北大街 — 圆明园（长春园 · 西洋楼遗址 · 福海）
## 由 CampusWorld.build() 调用，在植被生成之前登记路网、在 flat_geo 提交之前铺设地面。

const STREET_X_E := -183.0
const STREET_X_W := -207.0
const MEDIAN_X1 := -196.2
const MEDIAN_X2 := -193.8
const GATE_Z := 12.0
const YMY_GATE_Z := -30.0
const YMY_X1 := -570.0
const YMY_X2 := -224.0
const YMY_Z1 := -258.0
const YMY_Z2 := 222.0
const Z_ROAD_N := -262.0
const Z_ROAD_S := 226.0

static var rng := RandomNumberGenerator.new()
static var no_tree: Array = []

# ============================================================ entry

static func build(w: CampusWorld) -> void:
	_pedestrian_world = w
	_crowd = preload("res://scripts/pedestrians.gd").new()
	_crowd.populate(w)
	var t0 := Time.get_ticks_msec()
	rng.seed = 20261219
	no_tree.clear()
	no_tree.append(Rect2(-555.0, 147.0, 50.0, 58.0))  # 正觉寺院落（由 HaidianDistrict 营造）
	_build_avenue(w)
	_build_street(w)
	_build_qinghua_west_gate(w)
	# 圆明园景区（路网 / 水面 / 建筑 / 园内设施）
	YmyPark.build(w)
	_build_ymy_boundary_wall(w)
	# 植被：人行道行道树、西门大道银杏、园内密林
	_plant_street_trees(w)
	_plant_avenue_trees(w)
	_plant_park_trees(w)
	# 行人：街道与西门
	_build_people(w)
	print("[ymy] extension built in %d ms" % (Time.get_ticks_msec() - t0))


# ============================================================ 西门大道（校内）

static func _build_avenue(w: CampusWorld) -> void:
	# 从西校门笔直向东，直抵日晷草坪西缘
	w._add_path(-176.0, -22.5, 8.4, 15.6, "plaza_light")
	for zz: float in [8.22, 15.78]:
		w.flat_geo.box_b("curb", -176.0, -22.6, 0.0, 0.15, zz - 0.13, zz + 0.13)
	# 中轴导盲砖带（细细一条暖黄色）
	w.flat_geo.box_b("line_yellow", -175.0, -23.0, 0.066, 0.072, 11.78, 12.22)


# ============================================================ 中关村北大街

static func _build_street(w: CampusWorld) -> void:
	# 车行道与人行道
	w._add_path(STREET_X_W, STREET_X_E, Z_ROAD_N, Z_ROAD_S, "road")
	w._add_path(STREET_X_E, -176.3, Z_ROAD_N, Z_ROAD_S, "plaza")
	w._add_path(-214.0, STREET_X_W, Z_ROAD_N, Z_ROAD_S, "plaza")
	# 路缘石
	w.flat_geo.box_b("curb", -183.22, -183.0, 0.0, 0.155, Z_ROAD_N, Z_ROAD_S)
	w.flat_geo.box_b("curb", -207.0, -206.78, 0.0, 0.155, Z_ROAD_N, Z_ROAD_S)

	var g := Geo.new(w.mats.d)
	var m_y := 0.0435
	var m_y2 := 0.0445
	# 车道虚线与实线：双向六车道
	for xline: float in [-203.4, -199.8, -190.2, -186.6]:
		var z := Z_ROAD_N + 2.0
		while z < Z_ROAD_S - 2.0:
			var skip := false
			for cz: float in [GATE_Z, YMY_GATE_Z]:
				if absf(z + 2.0 - cz) < 5.6:
					skip = true
			if not skip:
				g.box("line_white", Vector3(0.15, 0.012, 4.0), Vector3(xline, m_y2, z + 2.0))
			z += 9.0
	# 双黄线（中央分隔带两侧）与路缘实线
	g.box("line_yellow", Vector3(0.14, 0.012, Z_ROAD_S - Z_ROAD_N), Vector3(-193.55, m_y2, (Z_ROAD_N + Z_ROAD_S) * 0.5))
	g.box("line_yellow", Vector3(0.14, 0.012, Z_ROAD_S - Z_ROAD_N), Vector3(-196.45, m_y2, (Z_ROAD_N + Z_ROAD_S) * 0.5))
	g.box("line_white", Vector3(0.15, 0.012, Z_ROAD_S - Z_ROAD_N), Vector3(-183.42, m_y2, (Z_ROAD_N + Z_ROAD_S) * 0.5))
	g.box("line_white", Vector3(0.15, 0.012, Z_ROAD_S - Z_ROAD_N), Vector3(-206.58, m_y2, (Z_ROAD_N + Z_ROAD_S) * 0.5))
	# 斑马线 + 停止线
	for cz: float in [GATE_Z, YMY_GATE_Z]:
		for cx1: float in [-206.4, -193.7]:
			var bx := cx1 + 0.5
			while bx < cx1 + 9.4:
				g.box("line_white", Vector3(0.45, 0.013, 4.4), Vector3(bx, m_y2 + 0.001, cz))
				bx += 0.95
		# 停止线（东半幅北行在斑马线南侧，西半幅南行在斑马线北侧）
		g.box("line_white", Vector3(9.8, 0.013, 0.4), Vector3(-188.6, m_y2 + 0.001, cz + 3.4))
		g.box("line_white", Vector3(9.8, 0.013, 0.4), Vector3(-201.4, m_y2 + 0.001, cz - 3.4))
	# 导向箭头（简化：直行箭头杆+三角）
	for ax: float in [-198.2, -201.8, -188.2, -191.8]:
		var south := ax < -196.0
		for az: float in [GATE_Z + 12.0, GATE_Z + 42.0, GATE_Z - 14.0, GATE_Z - 46.0, YMY_GATE_Z - 22.0, YMY_GATE_Z + 16.0]:
			var dir := 1.0 if south else -1.0
			g.box("line_white", Vector3(0.20, 0.012, 2.4), Vector3(ax, m_y2, az + dir * 1.1))
			g.prism("line_white", Vector3(0.8, 0.012, 1.1), Vector3(ax, m_y2 - 0.006, az + dir * -1.0), 0.0 if not south else PI, 0.5)

	# 中央绿化分隔带（斑马线处断开）
	var segs: Array = [[Z_ROAD_N, YMY_GATE_Z - 4.4], [YMY_GATE_Z + 4.4, GATE_Z - 6.4], [GATE_Z + 6.4, Z_ROAD_S]]
	for sg in segs:
		var z1: float = sg[0]
		var z2: float = sg[1]
		if z2 - z1 < 1.0:
			continue
		var zc := (z1 + z2) * 0.5
		var zl := z2 - z1
		g.box_b("curb", MEDIAN_X1 - 0.14, MEDIAN_X1, 0.0, 0.24, z1, z2)
		g.box_b("curb", MEDIAN_X2, MEDIAN_X2 + 0.14, 0.0, 0.24, z1, z2)
		g.box_b("hedge", MEDIAN_X1, MEDIAN_X2, 0.05, 0.78, z1 + 0.5, z2 - 0.5)
		g.box_b("sand", MEDIAN_X1, MEDIAN_X2, 0.20, 0.26, z1, z2)
		w._add_box_collider(Vector3(-195.0, 0.55, zc), Vector3(2.6, 1.1, zl))

	# 红绿灯 × 2 个路口
	for cz: float in [GATE_Z, YMY_GATE_Z]:
		_traffic_light(w, -182.4, cz - 6.2, 0.0, true)
		_traffic_light(w, -207.6, cz + 6.2, PI, false)

	# 路灯（双臂 LED 路灯，每隔 24 m）
	var li := 0
	for lz: float in range(-250, 222, 24):
		_road_lamp(g, -181.1, float(lz) + 12.0, 1.0)
		_road_lamp(g, -208.9, float(lz) + 12.0 + 12.0, -1.0)
		if li % 2 == 0:
			_street_light(w, -181.1, float(lz) + 12.0)
		li += 1
	g.commit(w.props_root, "StreetFurniture", true)

	# 公交站 · 路牌 · 垃圾桶 · 护栏 · 共享单车
	var p2 := Geo.new(w.mats.d)
	_bus_stop(w, p2)
	_road_sign(p2, "中关村北大街", "Zhongguancun North St.", Color(0.08, 0.28, 0.60), Vector3(-182.1, 3.1, 23.0), 0.0)
	_road_sign(p2, "中关村北大街", "Zhongguancun North St.", Color(0.08, 0.28, 0.60), Vector3(-207.9, 3.1, -70.0), PI)
	_road_sign(p2, "清华西门", "Tsinghua University West Gate", Color(0.10, 0.32, 0.20), Vector3(-182.3, 2.7, 2.2), 0.0)
	_road_sign(p2, "圆明园东门", "Yuanmingyuan East Gate  →", Color(0.32, 0.20, 0.10), Vector3(-182.3, 2.7, -40.5), 0.0)
	_road_sign(p2, "圆明园东门", "←  Yuanmingyuan East Gate", Color(0.32, 0.20, 0.10), Vector3(-207.7, 2.7, -19.5), PI)
	# 西门两侧人行道护栏
	_guardrail(p2, -183.3, 22.5, 58.0, 0.0)
	_guardrail(p2, -183.3, 82.0, 116.0, 0.0)
	_guardrail(p2, -183.3, -150.0, -46.0, 0.0)
	_guardrail(p2, -206.7, -150.0, -48.0, 0.0)
	# 垃圾桶
	for bz: float in [24.5, -18.5, -58.0, -120.0, 96.0]:
		_trash_bin(p2, -181.3, bz, 0.0)
		_trash_bin(p2, -208.7, bz - 14.0, PI)
	# 阻车桩（校门两侧）
	for i in range(7):
		var pz := GATE_Z - 6.0 + float(i) * 2.0
		if absf(pz - GATE_Z) > 1.2:
			_bollard(p2, -177.4, pz)
	# 自行车（共享单车停在公交站与校门旁）
	for i in range(7):
		Arch.bicycle(p2, -179.6, 44.0 + float(i) * 1.05, PI * 0.5 + rng.randf_range(-0.12, 0.12), "bike_blue")
	for i in range(6):
		Arch.bicycle(p2, -179.6, 1.2 + float(i) * 1.05, PI * 0.5 + rng.randf_range(-0.12, 0.12), "bike_yellow")
	for i in range(5):
		Arch.bicycle(p2, -210.6, -22.0 - float(i) * 1.05, PI * 0.5 + rng.randf_range(-0.12, 0.12), "bike_yellow" if i % 2 == 0 else "bike_blue")
	p2.commit(w.props_root, "StreetProps", true)

	# 车辆：行驶中的 7 辆轿车 + 1 辆公交；路边停靠 5 辆
	var paints: Array = ["car_white", "car_black", "car_silver", "car_blue", "car_red", "car_gray"]
	# 东半幅：北行（dir = -1），车道 x = -191.8 / -188.2 / -184.9
	_add_car(w, -188.2, 60.0, 0.0, "car_white", -11.5, true)
	_add_car(w, -191.8, 140.0, 0.0, "car_black", -12.5, true)
	_add_car(w, -184.9, -110.0, 0.0, "car_silver", -10.0, true)
	_add_car(w, -188.2, -190.0, 0.0, "car_red", -11.0, true)
	# 西半幅：南行（dir = +1），车道 x = -198.2 / -201.8 / -205.1
	_add_car(w, -198.2, -160.0, PI, "car_blue", 11.0, true)
	_add_car(w, -201.8, -40.0, PI, "car_gray", 10.5, true)
	_add_car(w, -198.2, 96.0, PI, "car_white", 11.8, true)
	_add_bus(w, -201.8, -215.0, PI, 7.5, true)
	# 停靠车辆（有碰撞体）
	_add_car(w, -205.1, -72.0, PI, "car_black", 0.0, false)
	_add_car(w, -205.1, -78.0, PI, "car_white", 0.0, false)
	_add_car(w, -205.1, 62.0, PI, "car_silver", 0.0, false)
	_add_car(w, -184.9, 92.0, 0.0, "car_gray", 0.0, false)
	_add_car(w, -184.9, 97.5, 0.0, "car_blue", 0.0, false)


static func _traffic_light(w: CampusWorld, x: float, z: float, ry: float, green_for_ns: bool) -> void:
	var g := Geo.new(w.mats.d)
	g.push_tr(Vector3(x, 0.0, z), ry)
	g.cyl("metal_lamp", 0.13, 0.16, 6.4, Vector3.ZERO, 12)
	g.box("metal_lamp", Vector3(6.0, 0.14, 0.14), Vector3(-3.0, 6.05, 0.0))
		# 灯箱（面向本地 +z）
	g.box("black_iron", Vector3(0.46, 1.34, 0.36), Vector3(-5.2, 5.42, 0.0))
	g.box("sig_off", Vector3(0.34, 1.18, 0.05), Vector3(-5.2, 5.42, 0.185))
	var green_mat: String = "sig_green" if green_for_ns else "sig_off"
	var red_mat: String = "sig_red" if not green_for_ns else "sig_off"
	g.cyl(red_mat, 0.13, 0.13, 0.06, Vector3(-5.2, 5.93, 0.16), 14, 0.0, PI * 0.5, 0.0)
	g.cyl("sig_off", 0.13, 0.13, 0.06, Vector3(-5.2, 5.54, 0.16), 14, 0.0, PI * 0.5, 0.0)
	g.cyl(green_mat, 0.13, 0.13, 0.06, Vector3(-5.2, 5.15, 0.16), 14, 0.0, PI * 0.5, 0.0)
	# 行人灯
	g.box("black_iron", Vector3(0.30, 0.62, 0.22), Vector3(0.0, 2.75, 0.14))
	g.box("sig_green" if green_for_ns else "sig_red", Vector3(0.20, 0.22, 0.04), Vector3(0.0, 2.90, 0.26))
	g.box("sig_red" if green_for_ns else "sig_off", Vector3(0.20, 0.22, 0.04), Vector3(0.0, 2.60, 0.26))
	g.pop()
	g.commit(w.props_root, "TrafficLight", true)
	w._add_cyl_collider(Vector3(x, 3.2, z), 0.26, 6.4)


static func _road_lamp(g: Geo, x: float, z: float, arm_dir: float) -> void:
	# arm_dir = +1 表示灯臂伸向 +x，-1 伸向 -x
	g.cyl("metal_lamp", 0.095, 0.165, 10.6, Vector3(x, 0.0, z), 12)
	g.cyl("metal_lamp", 0.24, 0.28, 0.55, Vector3(x, 0.0, z), 12)
	g.cyl_between("metal_lamp", Vector3(x, 10.3, z), Vector3(x + arm_dir * 2.6, 10.9, z), 0.07, 8)
	g.cyl_between("metal_lamp", Vector3(x + arm_dir * 2.6, 10.9, z), Vector3(x + arm_dir * 3.3, 10.92, z), 0.07, 8)
	# 灯头
	g.box("metal_lamp", Vector3(0.82, 0.13, 0.34), Vector3(x + arm_dir * 3.75, 10.92, z))
	g.box("lamp_glass", Vector3(0.66, 0.05, 0.26), Vector3(x + arm_dir * 3.75, 10.84, z))


static func _street_light(w: CampusWorld, x: float, z: float) -> void:
	var l := OmniLight3D.new()
	l.position = Vector3(x, 10.2, z)
	l.omni_range = 22.0
	l.omni_attenuation = 1.35
	l.light_color = Color(1.0, 0.78, 0.52)
	l.light_energy = 2.6
	l.shadow_enabled = false
	l.visible = false
	w.props_root.add_child(l)
	w.lamp_lights.append(l)


static func _bus_stop(w: CampusWorld, g: Geo) -> void:
	var bx := -181.2
	var bz := 34.0
	# 候车亭：4 根立柱 + 顶棚 + 背板广告位 + 长凳
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			g.cyl("metal_lamp", 0.07, 0.08, 2.8, Vector3(bx + sx * 0.9, 0.0, bz + sz * 3.2), 10)
	g.box("metal_lamp", Vector3(2.4, 0.10, 7.2), Vector3(bx, 2.86, bz))
	g.box("glass_cool", Vector3(2.0, 0.05, 6.9), Vector3(bx, 2.80, bz))
	g.box("glass_cool", Vector3(0.06, 1.9, 6.6), Vector3(bx - 0.88, 1.55, bz))
	g.box("metal_lamp", Vector3(0.09, 2.0, 0.09), Vector3(bx - 0.88, 1.55, bz - 1.65))
	g.box("metal_lamp", Vector3(0.09, 2.0, 0.09), Vector3(bx - 0.88, 1.55, bz + 1.65))
	# 长凳
	g.box("metal_lamp", Vector3(0.48, 0.07, 3.4), Vector3(bx - 0.45, 0.48, bz))
	g.box("metal_lamp", Vector3(0.08, 0.46, 0.08), Vector3(bx - 0.45, 0.24, bz - 1.4))
	g.box("metal_lamp", Vector3(0.08, 0.46, 0.08), Vector3(bx - 0.45, 0.24, bz + 1.4))
	# 站牌：立杆 + 圆牌 + 线路表
	g.cyl("metal_lamp", 0.06, 0.07, 3.4, Vector3(bx + 1.5, 0.0, bz - 4.2), 10)
	g.box("sign_blue", Vector3(0.9, 0.9, 0.07), Vector3(bx + 1.5, 3.0, bz - 4.2), PI * 0.5)
	g.box("sign_blue", Vector3(0.72, 1.5, 0.07), Vector3(bx + 1.5, 1.55, bz - 4.2), PI * 0.5)
	g.box("sign_white", Vector3(0.62, 1.32, 0.03), Vector3(bx + 1.5, 1.55, bz - 4.16), PI * 0.5)
	_add_plaque_abs(w, "公交站", Vector3(bx + 1.53, 3.02, bz - 4.2), 0.60, 0.60, "sign_blue", Color(0.96, 0.96, 0.92), 0.34, PI * 0.5)
	# 线路表文字（朝向人行道 / 东）
	var routes := "清华大学西门\n331路  432路\n601路  特4路\n夜8路"
	var lb := w._label(w.props_root, routes, Vector3(bx + 1.55, 1.55, bz - 4.2), 0.145, Color(0.10, 0.16, 0.30), "sans_medium", PI * 0.5)
	lb.width = 620.0
	lb.autowrap_mode = TextServer.AUTOWRAP_OFF
	w._add_box_collider(Vector3(bx - 0.88, 1.2, bz), Vector3(0.12, 2.4, 6.6))


static func _add_plaque_abs(w: CampusWorld, text: String, pos: Vector3, pw: float, ph: float, pmat: String, tcol: Color, gh: float, ry: float) -> void:
	var holder := Node3D.new()
	holder.name = "AbsPlaque_" + text
	holder.position = pos
	holder.rotation.y = ry
	w.props_root.add_child(holder)
	var gg := Geo.new(w.mats.d)
	gg.box(pmat, Vector3(pw, ph, 0.12), Vector3.ZERO)
	gg.box("gold_soft", Vector3(pw + 0.10, 0.05, 0.15), Vector3(0.0, ph * 0.5 + 0.025, 0.0))
	gg.box("gold_soft", Vector3(pw + 0.10, 0.05, 0.15), Vector3(0.0, -ph * 0.5 - 0.025, 0.0))
	gg.commit(holder, "AbsPlaquePanel")
	w._label(holder, text, Vector3(0.0, 0.0, 0.08), gh, tcol, "serif_bold")


static func _road_sign(g: Geo, title: String, sub: String, col: Color, pos: Vector3, ry: float) -> void:
	# 路名牌：双立杆 + 蓝底白字牌（两面）
	g.push_tr(pos, ry)
	g.cyl("metal_lamp", 0.045, 0.05, 2.6, Vector3(-1.05, 0.0, 0.0), 8)
	g.cyl("metal_lamp", 0.045, 0.05, 2.6, Vector3(1.05, 0.0, 0.0), 8)
	g.box("sign_blue" if col.r < 0.2 else "sign_brown", Vector3(2.5, 0.86, 0.08), Vector3(0.0, 2.35, 0.0))
	g.box("line_white", Vector3(2.3, 0.035, 0.02), Vector3(0.0, 2.52, 0.05))
	g.box("sign_blue" if col.r < 0.2 else "sign_brown", Vector3(2.5, 0.86, 0.08), Vector3(0.0, 2.35, -0.08))
	g.pop()


static func _guardrail(g: Geo, x: float, z1: float, z2: float, ry: float) -> void:
	# 人行道护栏（沿 z 方向）：立柱 + 上下横杆 + 竖棂
	var z := z1
	while z <= z2 + 0.01:
		g.box("metal_lamp", Vector3(0.07, 1.05, 0.07), Vector3(x, 0.525, z))
		g.sphere("metal_lamp", 0.055, Vector3(x, 1.08, z), 1.0, 8, 4)
		z += 2.0
	g.box("metal_lamp", Vector3(0.055, 0.06, z2 - z1), Vector3(x, 1.0, (z1 + z2) * 0.5))
	g.box("metal_lamp", Vector3(0.045, 0.05, z2 - z1), Vector3(x, 0.52, (z1 + z2) * 0.5))
	var zz := z1 + 0.25
	while zz < z2:
		g.box("metal_lamp", Vector3(0.03, 0.46, 0.03), Vector3(x, 0.76, zz))
		zz += 0.42


static func _trash_bin(g: Geo, x: float, z: float, ry: float) -> void:
	g.push_tr(Vector3(x, 0.0, z), ry)
	g.box("metal_lamp", Vector3(0.95, 0.92, 0.46), Vector3(0.0, 0.46, 0.0))
	g.box("sign_blue", Vector3(0.42, 0.30, 0.03), Vector3(-0.22, 0.66, 0.24))
	g.box("sign_green", Vector3(0.42, 0.30, 0.03), Vector3(0.22, 0.66, 0.24))
	g.box("black_iron", Vector3(0.32, 0.12, 0.03), Vector3(-0.22, 0.44, 0.24))
	g.box("black_iron", Vector3(0.32, 0.12, 0.03), Vector3(0.22, 0.44, 0.24))
	g.box("metal_lamp", Vector3(1.0, 0.06, 0.52), Vector3(0.0, 0.95, 0.0))
	g.pop()


static func _bollard(g: Geo, x: float, z: float) -> void:
	g.cyl("metal_lamp", 0.075, 0.085, 0.86, Vector3(x, 0.0, z), 10)
	g.sphere("gold_soft", 0.085, Vector3(x, 0.90, z), 1.0, 10, 5)
	g.cyl("gold_soft", 0.09, 0.09, 0.06, Vector3(x, 0.66, z), 10)


# ============================================================ 车辆 / 船只 / 行人

static func _body_slice(w:float,y:float,front:float,back:float,r:float)->PackedVector3Array:
	var ring:=PackedVector3Array()
	for corner in 4:
		var x:float=(w-r)*(1. if corner==0 or corner==3 else -1.)
		var z:float=back-r if corner<2 else front+r
		for j in 5:
			var a:float=(corner+j*.25)*PI*.5
			ring.append(Vector3(x+r*cos(a),y,z+r*sin(a)))
	return ring

static func _add_car(w: CampusWorld, x: float, z: float, ry: float, paint: String, speed: float, moving: bool, dir: float = 0.0) -> void:
	var node := Node3D.new()
	node.name = "Car_" + paint
	node.position = Vector3(x, 0.0, z)
	node.rotation.y = ry
	w.props_root.add_child(node)
	var g := Geo.new(w.mats.d)
	# Rounded body sections are shared by stationary and circulating vehicles.
	var hatch:=paint in ["car_blue","car_gray"]
	var rear:=1.61 if hatch else 1.07
	var high:=1.59 if hatch else 1.42
	var rings:=[
		_body_slice(.785,.234,-2.17,2.17,.29),
		_body_slice(.884,.383,-2.275,2.25,.31),
		_body_slice(.915,.68,-2.27,2.24,.34),
		_body_slice(.872,.832,-2.13,2.21,.33),
		_body_slice(.835,.922,-1.25,1.92 if hatch else 1.72,.28),
		_body_slice(.81,.978,-1.17,1.88 if hatch else 1.67,.23),
		_body_slice(.694,high,-.432,rear,.23),
		_body_slice(.597,high+.052,-.345,rear-.111,.224)]
	for j in range(1,rings.size()):
		var prev:PackedVector3Array=rings[j-1]
		var row:PackedVector3Array=rings[j]
		for i in row.size():
			var k:=(i+1)%row.size()
			g.quad("car_glass" if j==6 else paint,prev[i],prev[k],row[k],row[i])
			if j==7:g.tri(paint,Vector3(0.,high+.052,.27),row[i],row[k])
	for side in [-1.,1.]:
		g.cyl_between(paint,Vector3(side*.808,.957,-1.035),Vector3(side*.694,high,-.365),.04,7)
		g.cyl_between("black_iron",Vector3(side*.818,.97,.267),Vector3(side*.695,high,.27),.048,7)
		g.cyl_between(paint,Vector3(side*.811,.969,1.73 if hatch else 1.53),Vector3(side*.695,high,rear-.08),.068,7)
		g.cyl_between("chrome",Vector3(side*.815,.951,-.93),Vector3(side*.816,.951,1.51),.013,6)
		g.box("black_iron",Vector3(.13,.029,.056),Vector3(side*.87,1.012,-.785))
		g.blob(paint,Vector3(side*.972,1.044,-.79),Vector3(.112,.066,.078),10,4)
		g.blob("chrome",Vector3(side*.972,1.049,-.744),Vector3(.099,.051,.041),9,4)
		for dz in [.09,1.11]:
			g.blob("chrome",Vector3(side*.882,.81,dz),Vector3(.033,.026,.091),8,4)
		for z0 in [-1.425,1.426]:
			g.cyl("tire",.334,.334,.226,Vector3(side*.838,.383-.113,z0),20,0.,0.,PI*.5)
			g.cyl("chrome",.222,.222,.025,Vector3(side*.953,.383-.0125,z0),18,0.,0.,PI*.5)
			g.cyl("black_iron",.196,.196,.024,Vector3(side*.957,.383-.012,z0),18,0.,0.,PI*.5)
			for h in 7:
				var a:=TAU*h/7.
				g.cyl_between("chrome",Vector3(side*.975,.383,z0),Vector3(side*.975,.383+.201*cos(a),z0+.201*sin(a)),.022,5)
			g.blob("chrome",Vector3(side*.979,.383,z0),Vector3(.013,.074,.074),8,4)
		g.blob("headlight",Vector3(side*.61,.696,-2.222),Vector3(.219,.062,.082),12,5)
		g.blob("taillight",Vector3(side*.602,.73,2.212),Vector3(.241,.06,.081),12,5)
		g.cyl_between("tire",Vector3(side*.92,.345,-1.04),Vector3(side*.92,.345,1.04),.026)
	g.box("black_iron",Vector3(.97,.216,.079),Vector3(0,.51,-2.247))
	for hk in 3:g.box("chrome",Vector3(.95,.012,.03),Vector3(0,.436+hk*.067,-2.286))
	g.box("plate_blue",Vector3(.45,.143,.033),Vector3(0,.533,-2.3))
	g.box("plate_blue",Vector3(.45,.143,.033),Vector3(0,.57,2.25))
	g.commit(node, "CarMesh", true)
	if moving:
		w.vehicles.append({"node": node, "kind": "car", "dir": dir, "speed": speed})
	else:
		w._add_box_collider(Vector3(x, 0.8, z), Vector3(1.95, 1.55, 4.75), ry)


static func _add_bus(w: CampusWorld, x: float, z: float, ry: float, speed: float, moving: bool, route: String = "432路") -> void:
	var node := Node3D.new()
	node.name = "Bus"
	node.position = Vector3(x, 0.0, z)
	node.rotation.y = ry
	w.props_root.add_child(node)
	var g := Geo.new(w.mats.d)
	# 车身：上白下蓝（北京公交涂装）
	g.box("bus_white", Vector3(2.50, 1.55, 11.2), Vector3(0.0, 2.05, 0.0))
	g.box("bus_blue", Vector3(2.52, 0.85, 11.2), Vector3(0.0, 0.98, 0.0))
	g.box("bus_white", Vector3(2.44, 0.16, 11.1), Vector3(0.0, 2.90, 0.0))
	# 车窗带
	g.box("car_glass", Vector3(2.54, 0.82, 9.8), Vector3(0.0, 2.08, 0.35))
	g.box("car_glass", Vector3(2.20, 1.25, 0.08), Vector3(0.0, 2.02, -5.61))
	g.box("bus_white", Vector3(2.30, 0.12, 0.10), Vector3(0.0, 2.74, -5.60))
	# 车门框线
	for dz: float in [-3.6, 0.2]:
		g.box("bus_blue", Vector3(2.56, 1.28, 0.10), Vector3(0.0, 1.55, dz))
	# 车轮
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-3.6, 3.4]:
			g.cyl("tire", 0.52, 0.52, 0.32, Vector3(sx * 1.12 - 0.16, 0.24, sz), 18, 0.0, 0.0, PI * 0.5)
			g.cyl("chrome", 0.28, 0.28, 0.34, Vector3(sx * 1.12 - 0.17, 0.32, sz), 14, 0.0, 0.0, PI * 0.5)
	# 顶置空调与非空调车顶
	g.box("bus_white", Vector3(1.7, 0.24, 2.8), Vector3(0.0, 3.08, 1.0))
	# 灯、牌
	for sx: float in [-1.0, 1.0]:
		g.box("headlight", Vector3(0.44, 0.18, 0.06), Vector3(sx * 0.84, 0.86, -5.60))
		g.box("taillight", Vector3(0.42, 0.22, 0.06), Vector3(sx * 0.86, 0.96, 5.61))
	g.box("plate_blue", Vector3(0.50, 0.15, 0.05), Vector3(0.0, 0.62, -5.62))
	g.commit(node, "BusMesh", true)
	# 车头电子路牌
	var lb := Label3D.new()
	lb.text = route
	lb.font = w.mats.get_font("sans_bold")
	lb.font_size = 64
	lb.pixel_size = 0.009
	lb.modulate = Color(1.0, 0.62, 0.18)
	lb.shaded = false
	lb.position = Vector3(0.0, 2.74, -5.66)
	lb.rotation.y = PI
	node.add_child(lb)
	if moving:
		w.vehicles.append({"node": node, "kind": "car", "dir": 1.0, "speed": speed})


static var _pedestrian_world: CampusWorld
static var _crowd

static func person(_g: Geo, x: float, z: float, ry: float, top_mat: String, bottom_mat: String, opt: Dictionary = {}) -> void:
	var position := Vector2(x,z)
	_crowd.add(_pedestrian_world,position,position,top_mat,bottom_mat,0.0,opt,ry)

static func add_walker(w:CampusWorld,ax:float,az:float,bx:float,bz:float,top_mat:String,bottom_mat:String,speed:float=1.15,opt:Dictionary={})->void:
	# Preserve the two draws shared with district generation.
	var timing := Vector2(rng.randf(),rng.randf())
	_crowd.add(w,Vector2(ax,az),Vector2(bx,bz),top_mat,bottom_mat,speed,opt,0.0,timing)

# ============================================================ 清华西门

static func _build_qinghua_west_gate(w: CampusWorld) -> void:
	var root := w._new_root("TsinghuaWestGate", Vector3(-176.0, 0.0, GATE_Z))
	root.rotation.y = PI * 0.5
	var g := Geo.new(w.mats.d)
	var depth := 3.4
	var spring_y := 4.6
	var top_y := 7.3
	# 四座石墩（两座大门垛夹中央大拱，两侧为小拱）
	for pc: float in [-6.95, -2.95, 2.95, 6.95]:
		var pw := 1.9 if absf(pc) > 5.0 else 1.8
		g.box_b("gate_white", pc - pw * 0.5, pc + pw * 0.5, 0.0, top_y, -depth * 0.5, depth * 0.5)
		g.box_b("gate_trim", pc - pw * 0.5 - 0.18, pc + pw * 0.5 + 0.18, 0.0, 0.95, -depth * 0.5 - 0.18, depth * 0.5 + 0.18)
		# 柱式壁柱与线脚
		for sz: float in [-1.0, 1.0]:
			g.box_b("gate_trim", pc - pw * 0.30, pc + pw * 0.30, 0.95, spring_y + 0.1, sz * depth * 0.5, sz * (depth * 0.5 + 0.12))
			g.box_b("gate_trim", pc - pw * 0.38, pc + pw * 0.38, top_y - 0.45, top_y - 0.15, sz * depth * 0.5, sz * (depth * 0.5 + 0.18))
		# 石鼓抱鼓石
		for sz: float in [-1.0, 1.0]:
			g.box("gate_trim", Vector3(pw * 0.72, 0.55, 0.55), Vector3(pc, 0.28, sz * (depth * 0.5 + 0.42)))
			g.cyl("gate_trim", 0.36, 0.36, 0.22, Vector3(pc, 0.55, sz * (depth * 0.5 + 0.44)), 18, 0.0, PI * 0.5, 0.0)
	# 中央大拱与两侧小拱的拱肩
	w._arch_spandrel(g, 0.0, 2.05, spring_y, top_y, depth, 26, "gate_white", "gate_trim")
	for cc: float in [-4.95, 4.95]:
		w._arch_spandrel(g, cc, 1.05, spring_y - 0.7, top_y, depth, 14, "gate_white", "gate_trim")
	# 额枋、檐口
	g.box_b("gate_white", -9.05, 9.05, top_y, top_y + 0.52, -depth * 0.5 - 0.12, depth * 0.5 + 0.12)
	g.box_b("gate_trim", -9.35, 9.35, top_y + 0.52, top_y + 0.86, -depth * 0.5 - 0.32, depth * 0.5 + 0.32)
	g.box_b("gate_trim", -8.75, 8.75, top_y + 0.90, top_y + 1.02, -depth * 0.5 - 0.16, depth * 0.5 + 0.16)
	# 青绿琉璃歇山顶
	g.push_tr(Vector3(0.0, 0.0, 0.0))
	Arch.roof(g, 19.6, 6.6, top_y + 1.02, top_y + 3.0, "roof_green_glaze", "wall_red", 1.05, 0.24, true)
	# 正脊吻兽、垂脊端头
	g.cyl("gold", 0.20, 0.26, 0.78, Vector3(-9.9, top_y + 3.0, 0.0), 10, 0.0, 0.0, 0.35)
	g.cyl("gold", 0.20, 0.26, 0.78, Vector3(9.9, top_y + 3.0, 0.0), 10, 0.0, 0.0, -0.35)
	g.pop()
	# 门扇与门钉由 auto_gates.gd 挂到活动门轴。
	g.commit(root, "WestGateMesh", true)
	# 匾额：两面皆书「清华大学」
	w._add_plaque(root, "清华大学", Vector3(0.0, top_y + 0.56, depth * 0.5 + 0.32), 4.6, 1.02, "plaque_blue", Color(0.96, 0.84, 0.55), 0.62, 0.0)
	w._add_plaque(root, "清华大学", Vector3(0.0, top_y + 0.56, -depth * 0.5 - 0.32), 4.6, 1.02, "plaque_blue", Color(0.96, 0.84, 0.55), 0.62, PI)
	# 碰撞体：石墩（local x -> world z = GATE_Z - lx）
	for item in [[-6.95, 1.9], [-2.95, 1.8], [2.95, 1.8], [6.95, 1.9]]:
		var pc: float = item[0]
		var pw: float = item[1]
		w._add_box_collider(Vector3(-176.0, top_y * 0.5, GATE_Z - pc), Vector3(depth + 0.5, top_y, pw + 0.35))
	# 石狮两对：门外（临街）与门内各一对
	var sg := Geo.new(w.mats.d)
	_lion(sg, -181.6, GATE_Z - 4.6, PI * 0.5, 1.0)
	_lion(sg, -181.6, GATE_Z + 4.6, PI * 0.5, 1.0)
	_lion(sg, -170.2, GATE_Z - 4.6, -PI * 0.5, 1.0)
	_lion(sg, -170.2, GATE_Z + 4.6, -PI * 0.5, 1.0)
	sg.commit(w.props_root, "WestGateLions", true)
	for lz: float in [GATE_Z - 4.6, GATE_Z + 4.6]:
		w._add_box_collider(Vector3(-181.6, 1.2, lz), Vector3(1.45, 2.4, 2.05))
		w._add_box_collider(Vector3(-170.2, 1.2, lz), Vector3(1.45, 2.4, 2.05))
	w._record_building(Rect2(-178.5, GATE_Z - 8.5, 5.0, 17.0), Color(0.80, 0.77, 0.69), "清华西门", Color(0.25, 0.42, 0.36))


static func _lion(g: Geo, x: float, z: float, ry: float, sc: float = 1.0) -> void:
	# 汉白玉石狮：须弥座 + 坐狮（面朝本地 +z）
	g.push_tr(Vector3(x, 0.0, z), ry)
	g.push(Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sc, sc)), Vector3.ZERO))
	# 须弥座
	g.box("light_stone", Vector3(1.62, 0.20, 2.16), Vector3(0.0, 0.10, 0.0))
	g.box("marble_white", Vector3(1.30, 0.86, 1.86), Vector3(0.0, 0.63, 0.0))
	g.box("light_stone", Vector3(1.46, 0.14, 2.02), Vector3(0.0, 1.13, 0.0))
	# 束腰浮雕线脚
	g.box("gate_trim", Vector3(1.34, 0.10, 1.90), Vector3(0.0, 0.30, 0.0))
	g.box("gate_trim", Vector3(1.34, 0.10, 1.90), Vector3(0.0, 0.96, 0.0))
	var m := "marble_white"
	# 后胯与身
	g.blob(m, Vector3(0.0, 1.62, 0.34), Vector3(0.60, 0.56, 0.76), 12, 6)
	# 胸
	g.blob(m, Vector3(0.0, 1.86, -0.20), Vector3(0.50, 0.58, 0.52), 12, 6)
	# 前腿
	for sx: float in [-1.0, 1.0]:
		g.cyl(m, 0.13, 0.15, 0.78, Vector3(sx * 0.26, 1.22, -0.52), 10)
		g.sphere(m, 0.17, Vector3(sx * 0.27, 1.24, -0.66), 0.72, 10, 5)
		# 后腿蜷坐
		g.blob(m, Vector3(sx * 0.40, 1.42, 0.30), Vector3(0.24, 0.34, 0.42), 10, 5)
		g.sphere(m, 0.15, Vector3(sx * 0.44, 1.24, 0.02), 0.7, 10, 5)
		# 耳朵
		g.sphere(m, 0.085, Vector3(sx * 0.24, 2.62, -0.22), 1.1, 8, 4)
	# 头
	g.sphere(m, 0.37, Vector3(0.0, 2.48, -0.24), 1.02, 14, 7)
	# 鬃毛（脑后一圈螺髻）
	for i in range(10):
		var a := float(i) / 10.0 * PI + PI * 0.5
		g.sphere(m, 0.135, Vector3(cos(a) * 0.34, 2.48 + sin(a) * 0.34, -0.10), 1.0, 8, 4)
	for i in range(6):
		var a2 := float(i) / 6.0 * PI - PI * 0.5
		g.sphere(m, 0.12, Vector3(cos(a2) * 0.26, 2.30 - absf(sin(a2)) * 0.10, 0.06), 1.0, 8, 4)
	# 口鼻
	g.blob(m, Vector3(0.0, 2.36, -0.58), Vector3(0.23, 0.19, 0.19), 10, 5)
	g.sphere("ink", 0.075, Vector3(0.0, 2.41, -0.76), 0.8, 8, 4)
	for sx: float in [-1.0, 1.0]:
		g.sphere("ink", 0.035, Vector3(sx * 0.15, 2.57, -0.585), 1.0, 6, 3)
		g.box(m, Vector3(0.09, 0.03, 0.06), Vector3(sx * 0.14, 2.33, -0.72), 0.0, 0.0, sx * 0.25)
	# 绣球与尾
	g.sphere(m, 0.24, Vector3(0.30, 1.44, -0.60), 1.0, 12, 6)
	g.cyl(m, 0.07, 0.11, 0.72, Vector3(0.0, 1.72, 0.86), 8, 0.0, -0.35, 0.0)
	g.sphere(m, 0.14, Vector3(0.0, 2.40, 0.98), 1.0, 8, 4)
	# 颈圈与铃铛
	g.torus("gate_trim", 0.42, 0.075, Vector3(0.0, 2.10, -0.20), Basis(Vector3(1.0, 0.0, 0.0), 0.35), 20, 6)
	g.sphere("gold_soft", 0.10, Vector3(0.0, 1.96, -0.66), 1.0, 8, 4)
	g.pop()
	g.pop()


# ============================================================ 圆明园围墙

static func _build_ymy_boundary_wall(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	var h := 2.9
	var t := 0.32
	var cap_h := 0.36
	var cap_w := 0.78
	# 北、南、西三面整墙
	g.box_b("wall_red", YMY_X1, YMY_X2, 0.0, h, YMY_Z1 - t, YMY_Z1 + t)
	g.box_b("roof_tile_gray", YMY_X1 - 0.2, YMY_X2 + 0.2, h, h + cap_h, YMY_Z1 - cap_w, YMY_Z1 + cap_w)
	g.box_b("wall_red", YMY_X1, YMY_X2, 0.0, h, YMY_Z2 - t, YMY_Z2 + t)
	g.box_b("roof_tile_gray", YMY_X1 - 0.2, YMY_X2 + 0.2, h, h + cap_h, YMY_Z2 - cap_w, YMY_Z2 + cap_w)
	g.box_b("wall_red", YMY_X1 - t, YMY_X1 + t, 0.0, h, YMY_Z1, YMY_Z2)
	g.box_b("roof_tile_gray", YMY_X1 - cap_w, YMY_X1 + cap_w, h, h + cap_h, YMY_Z1 - 0.2, YMY_Z2 + 0.2)
	# 东墙：在东门处断开
	for seg in [[YMY_Z1, YMY_GATE_Z - 10.0], [YMY_GATE_Z + 10.0, YMY_Z2]]:
		var z1: float = seg[0]
		var z2: float = seg[1]
		g.box_b("wall_red", YMY_X2 - t, YMY_X2 + t, 0.0, h, z1, z2)
		g.box_b("roof_tile_gray", YMY_X2 - cap_w, YMY_X2 + cap_w, h, h + cap_h, z1 - 0.2, z2 + 0.2)
	# 墙垛（每 18 m 一座砖垛，压顶小檐）
	var px := YMY_X1 + 9.0
	while px < YMY_X2 - 4.0:
		for pz: float in [YMY_Z1, YMY_Z2]:
			g.box_b("red_brick_dark", px - 0.55, px + 0.55, 0.0, h + 0.42, pz - 0.55, pz + 0.55)
			g.box_b("roof_tile_dark", px - 0.75, px + 0.75, h + 0.42, h + 0.58, pz - 0.75, pz + 0.75)
		px += 18.0
	var pz2 := YMY_Z1 + 9.0
	while pz2 < YMY_Z2 - 4.0:
		g.box_b("red_brick_dark", YMY_X1 - 0.55, YMY_X1 + 0.55, 0.0, h + 0.42, pz2 - 0.55, pz2 + 0.55)
		g.box_b("roof_tile_dark", YMY_X1 - 0.75, YMY_X1 + 0.75, h + 0.42, h + 0.58, pz2 - 0.75, pz2 + 0.75)
		if absf(pz2 - YMY_GATE_Z) > 12.0:
			g.box_b("red_brick_dark", YMY_X2 - 0.55, YMY_X2 + 0.55, 0.0, h + 0.42, pz2 - 0.55, pz2 + 0.55)
			g.box_b("roof_tile_dark", YMY_X2 - 0.75, YMY_X2 + 0.75, h + 0.42, h + 0.58, pz2 - 0.75, pz2 + 0.75)
		pz2 += 18.0
	g.commit(w.buildings_root, "YmyBoundaryWall", true)
	# 碰撞体
	w._add_box_collider(Vector3((YMY_X1 + YMY_X2) * 0.5, h * 0.5, YMY_Z1), Vector3(YMY_X2 - YMY_X1, h, 1.0))
	w._add_box_collider(Vector3((YMY_X1 + YMY_X2) * 0.5, h * 0.5, YMY_Z2), Vector3(YMY_X2 - YMY_X1, h, 1.0))
	w._add_box_collider(Vector3(YMY_X1, h * 0.5, (YMY_Z1 + YMY_Z2) * 0.5), Vector3(1.0, h, YMY_Z2 - YMY_Z1))
	for seg in [[YMY_Z1, YMY_GATE_Z - 10.0], [YMY_GATE_Z + 10.0, YMY_Z2]]:
		var z1: float = seg[0]
		var z2: float = seg[1]
		w._add_box_collider(Vector3(YMY_X2, h * 0.5, (z1 + z2) * 0.5), Vector3(1.0, h, z2 - z1))


# ============================================================ 植被

static func tree_fits(w: CampusWorld, x: float, z: float, margin: float = 1.8) -> bool:
	if x < YMY_X1 + 5.0 or x > YMY_X2 - 3.0 or z < YMY_Z1 + 5.0 or z > YMY_Z2 - 5.0:
		return false
	var p := Vector2(x, z)
	for r in no_tree:
		if (r as Rect2).has_point(p):
			return false
	if p.distance_to(Vector2(-468.0, 92.0)) < 0.0:
		return false
	for pr in w.map_data["paths"]:
		var rect: Rect2 = pr["rect"]
		if rect.grow(margin).has_point(p):
			return false
	for el in w.map_data["ellipses"]:
		var c: Vector2 = el["c"]
		var ro: Vector2 = el["outer"]
		var ri: Vector2 = el["inner"]
		if ro.x < 150.0 and absf(c.x - (-468.0)) < 2.0 and absf(c.y - 92.0) < 2.0:
			# 福海环湖路：不在环形路面上
			var qo := pow((x - c.x) / (ro.x + margin), 2.0) + pow((z - c.y) / (ro.y + margin), 2.0)
			var qi := pow((x - c.x) / maxf(ri.x - margin, 1.0), 2.0) + pow((z - c.y) / maxf(ri.y - margin, 1.0), 2.0)
			if qo < 1.0 and qi > 1.0:
				return false
	for wa in w.map_data["waters"]:
		var c2: Vector2 = wa["c"]
		var rr: Vector2 = wa["r"]
		if (pow((x - c2.x) / (rr.x + 4.0), 2.0) + pow((z - c2.y) / (rr.y + 4.0), 2.0)) < 1.0:
			return false
	return true


static func add_tree(w: CampusWorld, kind: String, x: float, z: float, s: float = 1.0) -> void:
	w.ymy_trees.append({"kind": kind, "x": x, "z": z, "s": s})


static func _plant_street_trees(w: CampusWorld) -> void:
	# 人行道行道树：东侧（校园围墙外）与西侧（圆明园围墙外），避开路口与公交站
	var kinds: Array = ["plane", "plane", "ginkgo", "round", "plane", "ginkgo"]
	var idx := 0
	var z := -246.0
	while z < 214.0:
		var blocked := false
		for cz: float in [GATE_Z, YMY_GATE_Z]:
			if absf(z - cz) < 11.0:
				blocked = true
		if z > 24.0 and z < 44.0:
			blocked = true
		if not blocked:
			add_tree(w, kinds[idx % kinds.size()], -178.9, z, 0.92 + rng.randf_range(-0.06, 0.08))
		# 西侧：圆明园东门两侧与停靠车区域留空
		var blocked_w := absf(z - YMY_GATE_Z) < 16.0 or absf(z - GATE_Z) < 8.0
		if not blocked_w:
			add_tree(w, kinds[(idx + 3) % kinds.size()], -211.0, z + 5.5, 0.90 + rng.randf_range(-0.06, 0.08))
		z += 11.0
		idx += 1
	# 中央分隔带：矮圆柏与海棠交替
	var mz := -250.0
	while mz < 218.0:
		var ok := true
		for cz: float in [GATE_Z, YMY_GATE_Z]:
			if absf(mz - cz) < 8.0:
				ok = false
		if ok and absf(mz) > 2.0:
			var k := "juniper" if (int(mz) % 2 == 0) else "blossom"
			add_tree(w, k, -195.0, mz, 0.46 if k == "juniper" else 0.40)
		mz += 14.0


static func _plant_avenue_trees(w: CampusWorld) -> void:
	# 西门大道两侧：银杏与法桐列植
	var x := -166.0
	var i := 0
	while x < -26.0:
		if absf(x - (-91.0)) > 7.0:
			var k := "ginkgo" if i % 2 == 0 else "plane"
			add_tree(w, k, x, 6.0, 0.95 + rng.randf_range(-0.05, 0.06))
			add_tree(w, "ginkgo" if i % 2 == 1 else "plane", x, 18.0, 0.95 + rng.randf_range(-0.05, 0.06))
		x += 11.5
		i += 1


static func _plant_park_trees(w: CampusWorld) -> void:
	# 1) 西入口至西洋楼主轴两侧的行道树（国槐 / 银杏交替）
	var x := -240.0
	var i := 0
	while x > -512.0:
		var k1: String = "round" if i % 2 == 0 else "ginkgo"
		if tree_fits(w, x, -37.5, 1.4):
			add_tree(w, k1, x, -37.5, 1.0 + rng.randf_range(-0.08, 0.10))
		if tree_fits(w, x, -22.5, 1.4) and not (x < -398.0 and x > -450.0):
			add_tree(w, k1, x, -22.5, 1.0 + rng.randf_range(-0.08, 0.10))
		x -= 11.0
		i += 1
	# 2) 福海环湖垂柳、白皮松、海棠
	var c := Vector2(-468.0, 92.0)
	for j in range(40):
		var a := float(j) / 40.0 * TAU
		if absf(a - TAU * 0.25) < 0.14 or absf(a - TAU * 0.75) < 0.10:
			continue
		var rr := Vector2(96.5 + rng.randf_range(-1.5, 2.5), 70.0 + rng.randf_range(-1.5, 2.5))
		var px := c.x + cos(a) * rr.x
		var pz := c.y + sin(a) * rr.y
		if not tree_fits(w, px, pz, 0.4) and (pz < 50.0 or pz > 140.0):
			continue
		var kk: String = "willow"
		if j % 5 == 1:
			kk = "pine"
		elif j % 5 == 3:
			kk = "blossom"
		elif j % 7 == 0:
			kk = "ginkgo"
		add_tree(w, kk, px, pz, (0.95 if kk == "willow" else 1.0) + rng.randf_range(-0.08, 0.12))
	# 3) 湖心岛：垂柳与松柏
	for pt in [[-458.0, 97.0, "willow", 0.95], [-478.0, 88.0, "willow", 0.9], [-469.0, 100.5, "pine", 0.8], [-460.0, 86.0, "blossom", 0.75], [-476.0, 99.0, "ginkgo", 0.8], [-468.0, 81.0, "juniper", 0.7]]:
		add_tree(w, pt[2], pt[0], pt[1], pt[3])
	# 4) 园内自然种植（按权重、带最小间距与避让）
	var placed: Array = []
	for t in w.ymy_trees:
		if float(t["x"]) < -214.0:
			placed.append(Vector2(float(t["x"]), float(t["z"])))
	var kinds: Array = ["round", "round", "round", "plane", "plane", "ginkgo", "ginkgo", "pine", "pine", "juniper", "juniper", "blossom", "blossom", "autumn", "maple", "willow", "willow"]
	var tries := 0
	var want := 430
	while placed.size() < want and tries < 6000:
		tries += 1
		var tx := rng.randf_range(YMY_X1 + 6.0, YMY_X2 - 4.0)
		var tz := rng.randf_range(YMY_Z1 + 6.0, YMY_Z2 - 6.0)
		if not tree_fits(w, tx, tz, 2.0):
			continue
		var near := false
		var p := Vector2(tx, tz)
		for q in placed:
			if p.distance_squared_to(q) < 30.0:
				near = true
				break
		if near:
			continue
		var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
		# 福海以北、大水法核心区多松柏银杏，南园多杨柳槐
		if tz > -20.0 and kind == "pine":
			kind = "round" if rng.randf() < 0.5 else "willow"
		var sc := rng.randf_range(0.86, 1.22)
		add_tree(w, kind, tx, tz, sc)
		placed.append(p)
	# 5) 东门外两株古柏，点题
	add_tree(w, "juniper", -214.6, -21.3, 1.15)
	add_tree(w, "juniper", -214.6, -38.7, 1.15)


# ============================================================ 行人

static func _build_people(w: CampusWorld) -> void:
	var g := Geo.new(w.mats.d)
	# 机动车道外的行人：人行道、公交站、校门口、圆明园门口
	person(g, -180.6, 31.5, 0.4, "cloth_red", "cloth_black", {"long_hair": true, "bag": true, "bag_mat": "cloth_khaki"})
	person(g, -180.9, 35.8, -2.2, "cloth_white", "cloth_denim", {"hat": "hat_straw"})
	person(g, -181.1, 24.2, 0.9, "cloth_navy", "cloth_khaki", {"bag": true})
	person(g, -179.4, 37.6, -1.4, "cloth_pink", "cloth_white", {"long_hair": true, "skirt": true})
	person(g, -185.2, 9.6, 1.4, "cloth_yellow", "cloth_black", {})
	person(g, -190.4, 14.0, 2.6, "cloth_denim", "cloth_black", {"bag": true, "shoe": "shoe_dark"})
	person(g, -178.0, 15.0, -0.6, "cloth_green", "cloth_khaki", {"hat": "hat_white"})
	person(g, -179.7, 6.0, 1.9, "cloth_white", "cloth_black", {"long_hair": true})
	# 圆明园东门售票处与入口
	person(g, -217.6, -23.6, 1.2, "cloth_denim", "cloth_black", {"bag": true})
	person(g, -218.3, -36.8, -0.8, "cloth_yellow", "cloth_white", {"hat": "hat_straw", "long_hair": true})
	person(g, -211.6, -30.2, 1.5, "cloth_red", "cloth_black", {"bag": true})
	g.commit(w.props_root, "StreetPeople", true)
	# 行走中的人：街道两侧、西门大道、圆明园主路
	add_walker(w, -180.0, -16.0, -180.0, 22.0, "cloth_white", "cloth_denim", 1.15, {"long_hair": true, "bag": true})
	add_walker(w, -181.4, 70.0, -181.4, -10.0, "cloth_navy", "cloth_khaki", 1.25, {})
	add_walker(w, -208.8, -10.0, -208.8, -60.0, "cloth_red", "cloth_black", 1.1, {"hat": "hat_straw"})
	add_walker(w, -209.4, -36.0, -209.4, 14.0, "cloth_green", "cloth_black", 1.2, {"bag": true})
	# 西门大道（校内段，x 已在校内）
	add_walker(w, -150.0, 10.3, -40.0, 10.3, "cloth_yellow", "cloth_black", 1.3, {"bag": true})
	add_walker(w, -60.0, 13.8, -160.0, 13.8, "cloth_white", "cloth_denim", 1.15, {"long_hair": true, "skirt": true})
	add_walker(w, -128.0, 13.8, -30.0, 13.8, "cloth_denim", "cloth_black", 1.2, {"bag": true})
