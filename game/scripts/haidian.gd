class_name HaidianDistrict
extends RefCounted
## 海淀全区扩展总入口：五道口/中关村（HdEast）、北京大学（HdPku）、颐和园（HdWest）、
## 上地/中关村软件园（HdNorth）、全区路网（HdRoads），以及圆明园正觉寺补充。


static func build(w: CampusWorld) -> void:
	var t0 := Time.get_ticks_msec()
	# 地图分区底色
	if not w.map_data.has("zones"):
		w.map_data["zones"] = []
	var zc: Array = w.map_data["zones"]
	zc.append({"rect": Rect2(-166.0, 168.0, 188.0, 204.0), "color": Color(0.145, 0.190, 0.145)})
	zc.append({"rect": Rect2(-962.0, -170.0, 360.0, 440.0), "color": Color(0.120, 0.185, 0.125)})
	zc.append({"rect": Rect2(222.0, -170.0, 250.0, 470.0), "color": Color(0.135, 0.155, 0.180)})
	zc.append({"rect": Rect2(470.0, -170.0, 60.0, 640.0), "color": Color(0.135, 0.155, 0.180)})
	zc.append({"rect": Rect2(-470.0, 170.0, 248.0, 300.0), "color": Color(0.135, 0.155, 0.180)})
	zc.append({"rect": Rect2(-540.0, -660.0, 340.0, 372.0), "color": Color(0.145, 0.165, 0.190)})
	# 颐和园 / 上地公园 水系与草地登记在各自模块中
	HdRoads.build(w)
	HdEast.build(w)
	HdPku.build(w)
	HdWest.build(w)
	HdNorth.build(w)
	_build_zhengjue_temple(w)
	print("[haidian] district built in %d ms" % (Time.get_ticks_msec() - t0))


# ============================================================ 圆明园 · 正觉寺

static func _build_zhengjue_temple(w: CampusWorld) -> void:
	var x1 := -552.0
	var x2 := -516.0
	var z1 := 150.0
	var z2 := 186.0
	var ax := -534.0
	# 铺装与通路（从福海东南岸入园路接入）
	w._add_path(x1, x2, z1, z2, "plaza_light")
	w._add_path(-543.0, -525.0, 184.0, 199.0, "plaza")
	w._add_path(ax - 2.4, ax + 2.4, 199.0, 203.0, "path_light")
	w._add_path(x2, -468.0, 191.0, 195.0, "path_light")
	w._add_path(-472.0, -468.0, 154.0, 195.0, "path_light")
	# 从东路接福海东南环湖路
	w._add_path(-490.0, -468.0, 150.0, 154.0, "path_light")
	YmyDistrict.no_tree.append(Rect2(x1 - 3.0, z1 - 3.0, (x2 - x1) + 8.0, (z2 - z1) + 20.0))

	var g := Geo.new(w.mats.d)
	# —— 院墙（红墙灰瓦，山门处留口 x -537..-531）——
	HdWest._wall_geo(g, x1, x2, z1 - 0.6, z1)
	HdWest._wall_col(w, x1, x2, z1 - 0.6, z1)
	HdWest._wall_geo(g, x1, x1 + 0.6, z1, z2)
	HdWest._wall_col(w, x1, x1 + 0.6, z1, z2)
	HdWest._wall_geo(g, x2 - 0.6, x2, z1, z2)
	HdWest._wall_col(w, x2 - 0.6, x2, z1, z2)
	HdWest._wall_geo(g, x1, -537.0, z2 - 0.6, z2)
	HdWest._wall_col(w, x1, -537.0, z2 - 0.6, z2)
	HdWest._wall_geo(g, -531.0, x2, z2 - 0.6, z2)
	HdWest._wall_col(w, -531.0, x2, z2 - 0.6, z2)
	g.commit(w.props_root, "ZhengjueWalls", true)

	# —— 山门（重檐灰瓦门楼，朱门向内敞开）——
	var sg := Geo.new(w.mats.d)
	g = sg
	g.box_b("pale_stone", -538.0, -530.0, 0.0, 0.28, z2 - 1.4, z2 + 1.5)
	for sx: float in [-537.3, -530.7]:
		g.box_b("cinnabar", sx - 0.34, sx + 0.34, 0.28, 5.6, z2 - 1.0, z2 + 0.2)
	g.box_b("wall_red", -543.0, -537.6, 0.0, 5.2, z2 - 0.9, z2 + 0.3)
	g.box_b("wall_red", -530.4, -525.0, 0.0, 5.2, z2 - 0.9, z2 + 0.3)
	g.box_b("pale_stone", -543.2, -537.0, 0.0, 1.0, z2 - 1.0, z2 + 0.6)
	g.box_b("pale_stone", -531.0, -524.8, 0.0, 1.0, z2 - 1.0, z2 + 0.6)
	g.box_b("beam_painted", -543.4, -524.6, 4.85, 5.55, z2 - 1.1, z2 + 0.4)
	g.box_b("plaque_blue", -537.0, -531.0, 5.15, 5.78, z2 + 0.34, z2 + 0.48)
	# 正觉寺山门的活动门扇及碰撞体由 auto_gates.gd 装配。
	g.push_tr(Vector3(ax, 0.0, z2 - 0.35), 0.0)
	Arch.roof(g, 22.0, 5.6, 5.6, 8.1, "roof_tile_gray", "wall_red", 1.2, 0.26, true)
	g.pop()
	g.commit(w.props_root, "ZhengjueGate", true)
	w._add_box_collider(Vector3(-540.3, 2.6, z2 - 0.3), Vector3(5.6, 5.4, 1.4))
	w._add_box_collider(Vector3(-527.7, 2.6, z2 - 0.3), Vector3(5.6, 5.4, 1.4))
	w._add_box_collider(Vector3(ax - 2.6, 2.6, z2 - 0.3), Vector3(0.8, 5.4, 1.4))
	w._add_box_collider(Vector3(ax + 2.6, 2.6, z2 - 0.3), Vector3(0.8, 5.4, 1.4))
	w._add_plaque(w.props_root, "正觉寺", Vector3(ax, 5.46, z2 + 0.50), 3.6, 0.82, "plaque_blue", Color(0.96, 0.82, 0.42), 0.58, 0.0, "gold_soft")
	# 石狮一对
	var lg := Geo.new(w.mats.d)
	YmyDistrict._lion(lg, ax - 6.6, z2 + 3.4, 0.0, 1.05)
	YmyDistrict._lion(lg, ax + 6.6, z2 + 3.4, 0.0, 1.05)
	# 旗杆与灯笼
	for px: float in [ax - 4.4, ax + 4.4]:
		lg.cyl("wood_dark", 0.09, 0.12, 6.4, Vector3(px, 0.0, z2 + 3.8), 10)
		lg.sphere("lantern_red", 0.34, Vector3(px, 4.0, z2 + 3.8), 0.95, 12, 6)
		lg.cyl("gold_soft", 0.08, 0.08, 0.16, Vector3(px, 4.42, z2 + 3.8), 8)
		lg.cyl("gold_soft", 0.08, 0.08, 0.16, Vector3(px, 3.58, z2 + 3.8), 8)
	lg.commit(w.props_root, "ZhengjueLionsLanterns", true)

	# —— 钟鼓楼（前院东西两角）——
	var tg := Geo.new(w.mats.d)
	for c in [[-550.0, 182.2], [-518.0, 182.2]]:
		Arch.pavilion(tg, c[0], c[1], 0.36, 1.7, 2.7, 1.45, "cinnabar", "roof_tile_gray", "gold_soft", 0.85, 0.42, false, "beam_painted")
		tg.box_b("pale_stone", float(c[0]) - 2.0, float(c[0]) + 2.0, 0.0, 0.36, float(c[1]) - 2.0, float(c[1]) + 2.0)
		w._add_box_collider(Vector3(c[0], 2.0, c[1]), Vector3(3.8, 4.0, 3.8))
	tg.commit(w.props_root, "ZhengjueBellDrumTowers", true)

	# —— 天王殿 ——
	HdWest._add_hall(w, "ZhengjueTianwangHall", Vector3(ax, 0.0, 175.2), 12.0, 7.4, 5.0, "天王殿", false, "roof_tile_gray")
	# —— 大雄宝殿 ——
	HdWest._add_hall(w, "ZhengjueMainHall", Vector3(ax, 0.0, 157.6), 18.0, 9.8, 6.6, "大雄宝殿", false, "roof_tile_gray")
	# —— 东西配殿 ——
	HdWest._add_hall(w, "ZhengjueSideWest", Vector3(-549.5, 0.0, 169.4), 2.2, 10.0, 3.7, "", false, "roof_tile_gray")
	HdWest._add_hall(w, "ZhengjueSideEast", Vector3(-518.5, 0.0, 169.4), 2.2, 10.0, 3.7, "", false, "roof_tile_gray")

	# —— 院落香炉、石灯、供桌 ——
	var pg := Geo.new(w.mats.d)
	# 铜香炉（大殿前）
	pg.cyl("main_stone", 0.9, 1.05, 0.45, Vector3(ax, 0.0, 166.6), 14)
	pg.cyl("bronze", 0.42, 0.55, 0.85, Vector3(ax, 0.45, 166.6), 14)
	pg.cyl("bronze", 0.62, 0.5, 0.18, Vector3(ax, 1.30, 166.6), 14)
	pg.sphere("gold_soft", 0.14, Vector3(ax, 1.56, 166.6), 1.0, 10, 6)
	for sx2: float in [ax - 0.42, ax + 0.42]:
		pg.cyl("bronze", 0.06, 0.08, 0.55, Vector3(sx2, 1.48, 166.6), 8)
	w._add_cyl_collider(Vector3(ax, 0.9, 166.6), 1.0, 1.8)
	# 石灯四座（山门内）
	for p in [[ax - 3.6, 181.4], [ax + 3.6, 181.4], [ax - 3.6, 170.4], [ax + 3.6, 170.4]]:
		pg.cyl("pale_stone", 0.30, 0.38, 0.95, Vector3(p[0], 0.0, p[1]), 10)
		pg.box("pale_stone", Vector3(0.56, 0.16, 0.56), Vector3(p[0], 1.0, p[1]))
		pg.box("lantern_red", Vector3(0.34, 0.40, 0.34), Vector3(p[0], 1.28, p[1]))
		pg.cyl("roof_tile_gray", 0.10, 0.40, 0.30, Vector3(p[0], 1.50, p[1]), 4, PI * 0.25)
		w._add_cyl_collider(Vector3(p[0], 0.9, p[1]), 0.42, 1.8)
	# 院内古银杏两棵
	YmyDistrict.add_tree(w, "ginkgo", ax - 6.8, 177.2, 1.28)
	YmyDistrict.add_tree(w, "ginkgo", ax + 6.8, 177.2, 1.22)
	YmyDistrict.add_tree(w, "ginkgo", ax - 8.6, 187.8, 1.1)
	YmyDistrict.add_tree(w, "ginkgo", ax + 8.6, 187.8, 1.1)
	# 说明牌与入口指示
	YmyPark._info_board(w, pg, ax + 7.4, 191.2, 0.0, "正觉寺", "正觉寺位于绮春园正宫门西侧，是圆明园内保存较为完整的藏传佛教寺院遗址。寺院坐北朝南，沿中轴线依次为山门、天王殿、大雄宝殿，两侧设钟鼓楼与配殿。")
	YmyPark._wood_sign(w, pg, x2 + 1.0, 193.0, PI * 0.5, "正觉寺", "山门朝南 · 由此向西")
	for lx in [ax - 9.0, ax + 9.0]:
		YmyDistrict._street_light(w, lx, 192.0)
	pg.commit(w.props_root, "ZhengjueProps", true)
