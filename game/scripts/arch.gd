class_name Arch
extends RefCounted
## Reusable architectural helpers built on top of Geo.


# ------------------------------------------------------------------ windows

static func window(g: Geo, x: float, y: float, z: float, w: float, h: float, glass_mat: String = "glass_cool", frame_mat: String = "white_stone", ry: float = 0.0, mullions: int = 2, ft: float = 0.13) -> void:
	g.push_tr(Vector3(x, y, z), ry)
	g.box(glass_mat, Vector3(w, h, 0.08), Vector3(0.0, 0.0, 0.02))
	# outer frame
	g.box(frame_mat, Vector3(ft, h + ft * 2.0, 0.22), Vector3(-w * 0.5 - ft * 0.5, 0.0, 0.06))
	g.box(frame_mat, Vector3(ft, h + ft * 2.0, 0.22), Vector3(w * 0.5 + ft * 0.5, 0.0, 0.06))
	g.box(frame_mat, Vector3(w + ft * 2.0, ft, 0.24), Vector3(0.0, h * 0.5 + ft * 0.5, 0.06))
	g.box(frame_mat, Vector3(w + ft * 2.0, ft * 1.15, 0.30), Vector3(0.0, -h * 0.5 - ft * 0.57, 0.08))
	# bottom sill
	g.box(frame_mat, Vector3(w + ft * 3.4, 0.12, 0.36), Vector3(0.0, -h * 0.5 - ft - 0.04, 0.10))
	# crown moulding
	g.box(frame_mat, Vector3(w + ft * 3.0, 0.11, 0.32), Vector3(0.0, h * 0.5 + ft + 0.045, 0.08))
	# mullions & transom
	for i in range(1, mullions + 1):
		var xm := -w * 0.5 + w * float(i) / float(mullions + 1)
		g.box(frame_mat, Vector3(0.065, h, 0.16), Vector3(xm, 0.0, 0.07))
	if h > 1.4:
		g.box(frame_mat, Vector3(w, 0.07, 0.16), Vector3(0.0, h * 0.20, 0.07))
	g.pop()


static func arched_window(g: Geo, x: float, y: float, z: float, w: float, h_total: float, glass_mat: String = "glass_cool", frame_mat: String = "white_stone", ry: float = 0.0, ft: float = 0.17, mullion: bool = true) -> void:
	# y is the vertical centre of the whole arched opening
	g.push_tr(Vector3(x, y, z), ry)
	var r := w * 0.5
	var top_c := h_total * 0.5 - r
	var rect_h := h_total - r
	var rect_cy := -h_total * 0.5 + rect_h * 0.5
	# stone surround
	g.box(frame_mat, Vector3(w + ft * 2.0, rect_h + ft * 0.9, 0.16), Vector3(0.0, rect_cy - ft * 0.15, 0.02))
	g.cyl(frame_mat, r + ft, r + ft, 0.16, Vector3(0.0, top_c - 0.08, 0.02), 24, 0.0, PI * 0.5, 0.0)
	# glass
	g.box(glass_mat, Vector3(w, rect_h, 0.08), Vector3(0.0, rect_cy, 0.11))
	g.cyl(glass_mat, r, r, 0.08, Vector3(0.0, top_c - 0.04, 0.11), 24, 0.0, PI * 0.5, 0.0)
	# mullions
	if mullion:
		g.box(frame_mat, Vector3(0.075, h_total - 0.10, 0.13), Vector3(0.0, 0.0, 0.16))
	if rect_h > 1.2:
		g.box(frame_mat, Vector3(w, 0.075, 0.13), Vector3(0.0, top_c, 0.16))
	# keystone & sill
	g.box(frame_mat, Vector3(w * 0.20, r * 0.34, 0.22), Vector3(0.0, top_c + r + ft * 0.2, 0.06))
	g.box(frame_mat, Vector3(w + ft * 3.2, 0.14, 0.38), Vector3(0.0, -h_total * 0.5 - ft * 0.55, 0.12))
	g.pop()


# ------------------------------------------------------------------ classical orders

static func column(g: Geo, x: float, base_y: float, z: float, height: float, radius: float = 0.55, mat: String = "white_stone", segs: int = 16, cap_mat: String = "") -> void:
	if cap_mat == "":
		cap_mat = mat
	g.box(mat, Vector3(radius * 2.8, 0.20, radius * 2.8), Vector3(x, base_y + 0.10, z))
	g.cyl(mat, radius * 1.12, radius * 1.28, 0.14, Vector3(x, base_y + 0.20, z), segs)
	var shaft_h := maxf(height - 0.62, 0.1)
	g.cyl(mat, radius * 0.86, radius, shaft_h, Vector3(x, base_y + 0.34, z), segs)
	g.cyl(cap_mat, radius * 1.32, radius * 0.95, 0.24, Vector3(x, base_y + 0.34 + shaft_h, z), segs)
	g.box(cap_mat, Vector3(radius * 2.9, 0.18, radius * 2.9), Vector3(x, base_y + height - 0.09, z))


static func steps(g: Geo, center_x: float, front_z: float, width: float, podium_h: float, step_h: float, step_d: float, mat: String) -> float:
	# Steps descend toward +Z from the plinth front edge. Returns total run.
	var n := maxi(1, roundi(podium_h / step_h))
	var sh := podium_h / float(n)
	for i in range(1, n + 1):
		var top := podium_h - float(i) * sh
		var depth := float(i) * step_d
		g.box(mat, Vector3(width, top, depth), Vector3(center_x, top * 0.5, front_z + depth * 0.5))
	return float(n) * step_d


static func balustrade(g: Geo, a: Vector3, b: Vector3, mat: String = "white_stone", height: float = 1.0, post_every: float = 2.2, panel: bool = true) -> void:
	var dx := b.x - a.x
	var dz := b.z - a.z
	var flat_len := sqrt(dx * dx + dz * dz)
	if flat_len < 0.05:
		return
	var segs := maxi(1, roundi(flat_len / post_every))
	var seg_len := flat_len / float(segs)
	var ry := atan2(dx, dz)
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var p := a.lerp(b, t)
		g.box(mat, Vector3(0.24, height + 0.12, 0.24), Vector3(p.x, p.y + height * 0.5 + 0.06, p.z))
		g.box(mat, Vector3(0.32, 0.10, 0.32), Vector3(p.x, p.y + height + 0.16, p.z))
		g.sphere(mat, 0.12, Vector3(p.x, p.y + height + 0.30, p.z), 1.0, 10, 5)
		if i < segs:
			var t2 := (float(i) + 0.5) / float(segs)
			var mid := a.lerp(b, t2)
			g.box(mat, Vector3(0.16, 0.12, seg_len - 0.22), Vector3(mid.x, mid.y + height - 0.02, mid.z), ry)
			g.box(mat, Vector3(0.10, 0.08, seg_len - 0.22), Vector3(mid.x, mid.y + height * 0.56, mid.z), ry)
			if panel:
				g.box(mat, Vector3(0.07, height * 0.46, seg_len - 0.22), Vector3(mid.x, mid.y + height * 0.52, mid.z), ry)


# ------------------------------------------------------------------ roofs

static func _roof_x_impl(g: Geo, width: float, depth: float, eave_y: float, ridge_y: float, roof_mat: String, gable_mat: String, overhang: float, thick: float) -> void:
	var hw := width * 0.5
	var hd := depth * 0.5
	var rise := ridge_y - eave_y
	var ang := atan2(rise, hd)
	var eave_out_z := hd + overhang
	var eave_out_y := eave_y - overhang * rise / hd
	var slope_len := eave_out_z / cos(ang)
	var z_c := eave_out_z * 0.5
	var y_c := (ridge_y + eave_out_y) * 0.5 + thick * 0.5
	for s: float in [1.0, -1.0]:
		g.box(roof_mat, Vector3(width + overhang * 2.0, thick, slope_len + 0.10), Vector3(0.0, y_c, z_c * s), 0.0, ang * s, 0.0)
	# ridge cap
	g.box(roof_mat, Vector3(width + overhang * 2.0 + 0.12, 0.16, 0.34), Vector3(0.0, ridge_y + 0.08, 0.0))
	# gable walls
	g.tri(gable_mat, Vector3(hw, ridge_y, 0.0), Vector3(hw, eave_y, -hd), Vector3(hw, eave_y, hd))
	g.tri(gable_mat, Vector3(-hw, ridge_y, 0.0), Vector3(-hw, eave_y, hd), Vector3(-hw, eave_y, -hd))


static func roof(g: Geo, width: float, depth: float, eave_y: float, ridge_y: float, roof_mat: String, gable_mat: String, overhang: float = 0.7, thick: float = 0.22, ridge_along_x: bool = true) -> void:
	if ridge_along_x:
		_roof_x_impl(g, width, depth, eave_y, ridge_y, roof_mat, gable_mat, overhang, thick)
	else:
		g.push(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO))
		_roof_x_impl(g, depth, width, eave_y, ridge_y, roof_mat, gable_mat, overhang, thick)
		g.pop()


static func _chinese_roof_point(u: float, v: float, half: float, eave_y: float, height: float, corner_lift: float) -> Vector3:
	var edge := 1.0 - pow(v, 1.22)
	var corner := pow(absf(u), 3.0) * pow(1.0 - v, 1.5)
	var x := u * (half * edge + corner * 0.30)
	var z := half * edge + corner * 0.30
	var y := eave_y + corner_lift * pow(absf(u), 2.6) * pow(1.0 - v, 1.5) + height * pow(v, 1.55)
	return Vector3(x, y, z)


static func _roof_side_point(side: int, u: float, v: float, half: float, eave_y: float, height: float, corner_lift: float) -> Vector3:
	var p := _chinese_roof_point(u, v, half, eave_y, height, corner_lift)
	var b := Basis(Vector3.UP, float(side) * PI * 0.5)
	return b * p


static func chinese_roof(g: Geo, base_half: float, eave_y: float, height: float, roof_mat: String = "roof_green_glaze", ridge_mat: String = "gold", overhang: float = 1.35, corner_lift: float = 0.95, finial: bool = true) -> void:
	var half := base_half + overhang
	var n := 10
	var m := 7
	for s in range(4):
		var basis := Basis(Vector3.UP, float(s) * PI * 0.5)
		var positions: Array = []
		var normals: Array = []
		var uvs: Array = []
		for j in range(m + 1):
			var v := float(j) / float(m)
			for i in range(n + 1):
				var u := -1.0 + 2.0 * float(i) / float(n)
				var p := _chinese_roof_point(u, v, half, eave_y, height, corner_lift)
				var du := 0.02
				var dv := 0.02
				var ua := clampf(u - du, -1.0, 1.0)
				var ub := clampf(u + du, -1.0, 1.0)
				var va := clampf(v - dv, 0.0, 1.0)
				var vb := clampf(v + dv, 0.0, 1.0)
				var duv: Vector3
				var dvv: Vector3
				if ub - ua < 0.0001:
					duv = _chinese_roof_point(0.02, v, half, eave_y, height, corner_lift) - _chinese_roof_point(-0.02, v, half, eave_y, height, corner_lift)
				else:
					duv = _chinese_roof_point(ub, v, half, eave_y, height, corner_lift) - _chinese_roof_point(ua, v, half, eave_y, height, corner_lift)
				if vb - va < 0.0001:
					dvv = _chinese_roof_point(u, 0.96, half, eave_y, height, corner_lift) - _chinese_roof_point(u, 0.90, half, eave_y, height, corner_lift)
				else:
					dvv = _chinese_roof_point(u, vb, half, eave_y, height, corner_lift) - _chinese_roof_point(u, va, half, eave_y, height, corner_lift)
				var nrm := duv.cross(dvv).normalized()
				if nrm.length() < 0.5 or nrm.y < 0.0:
					nrm = Vector3(0.0, 1.0, 0.0)
				positions.append(basis * p)
				normals.append((basis * nrm).normalized())
				uvs.append(Vector2(u * half, v*half))
		var indices: Array = []
		for j in range(m):
			for i in range(n):
				var a := j * (n + 1) + i
				var b := a + 1
				var c := a + (n + 1)
				var d := c + 1
				indices.append_array([a, c, b, b, c, d])
		var mesh := g.grid_mesh(positions, normals, uvs, indices)
		g.append_mesh(roof_mat, mesh)
		# Curved fascia and fired clay tile rolls.
		var ribs:=clampi(roundi(half*7.1),14,48)
		var last_edge:=Vector3.ZERO
		for k in ribs+1:
			var u:=2.*float(k)/ribs-1.
			var edge:=basis*_chinese_roof_point(u,0.,half,eave_y,height,corner_lift)
			if k>0:
				g.cyl_between(ridge_mat,last_edge-Vector3.UP*.048,edge-Vector3.UP*.048,.078,7)
			last_edge=edge
			var prev:=edge+basis*Vector3(0,.016,.073)
			for seg in range(1,7):
				var pt:=basis*_chinese_roof_point(u,.125*seg,half,eave_y,height,corner_lift)+Vector3.UP*.018
				g.cyl_between(roof_mat,prev,pt,.051,6)
				prev=pt
	# hip ridges along the four corners
	for s in range(4):
		var prev := Vector3.ZERO
		var pts: Array = []
		var b := Basis(Vector3.UP, float(s) * PI * 0.5)
		var corner0 := _roof_side_point(s, 1.0, 0.0, half, eave_y, height, corner_lift)
		var tip := corner0 + b * Vector3(0.42, 0.34, 0.42)
		pts.append(tip)
		for k in range(0, 9):
			var v := float(k) / 9.0 * 0.90
			pts.append(_roof_side_point(s, 1.0, v, half, eave_y, height, corner_lift) + Vector3(0.0, 0.05, 0.0))
		for k in range(1, pts.size()):
			g.cyl_between(ridge_mat, pts[k - 1], pts[k], 0.105, 7)
	if finial:
		var top_y := eave_y + height
		g.cyl(ridge_mat, 0.26, 0.34, 0.36, Vector3(0.0, top_y - 0.14, 0.0), 10)
		g.sphere(ridge_mat, 0.42, Vector3(0.0, top_y + 0.48, 0.0), 1.05, 14, 7)
		g.sphere(ridge_mat, 0.24, Vector3(0.0, top_y + 1.02, 0.0), 1.0, 12, 6)
		g.cyl(ridge_mat, 0.03, 0.10, 0.9, Vector3(0.0, top_y + 1.12, 0.0), 8)


static func pavilion(g: Geo, cx: float, cz: float, base_y: float, half: float, column_h: float, roof_h: float, col_mat: String = "cinnabar", roof_mat: String = "roof_green_glaze", ridge_mat: String = "gold", overhang: float = 1.35, corner_lift: float = 0.95, double_eave: bool = true, beam_mat: String = "beam_painted") -> void:
	g.push_tr(Vector3(cx, 0.0, cz))
	var col_r := 0.27
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			column(g, sx * half, base_y, sz * half, column_h, col_r, col_mat, 14, "gold_soft")
	# tie beams around the column tops
	var by := base_y + column_h
	g.box(beam_mat, Vector3(half * 2.0 + 0.7, 0.36, 0.28), Vector3(0.0, by - 0.24, half))
	g.box(beam_mat, Vector3(half * 2.0 + 0.7, 0.36, 0.28), Vector3(0.0, by - 0.24, -half))
	g.box(beam_mat, Vector3(0.28, 0.36, half * 2.0 + 0.7), Vector3(half, by - 0.24, 0.0))
	g.box(beam_mat, Vector3(0.28, 0.36, half * 2.0 + 0.7), Vector3(-half, by - 0.24, 0.0))
	# lower lintels
	for sz: float in [-1.0, 1.0]:
		g.box("cinnabar_dark", Vector3(half * 2.0, 0.20, 0.20), Vector3(0.0, by - 0.95, sz * half))
		g.box("gold_soft", Vector3(0.34, 0.24, 0.26), Vector3(0.0, by - 0.24, sz * half))
	# brackets
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			g.box("gold_soft", Vector3(0.62, 0.20, 0.62), Vector3(sx * half, by - 0.02, sz * half))
			g.box(beam_mat, Vector3(0.9, 0.18, 0.22), Vector3(sx * half, by - 0.12, sz * half))
			g.box(beam_mat, Vector3(0.22, 0.18, 0.9), Vector3(sx * half, by - 0.12, sz * half))
	# hanging red lanterns on the front corners
	for sx: float in [-1.0, 1.0]:
		var lp := Vector3(sx * (half - 0.28), by - 1.05, half + 0.10)
		g.cyl("gold_soft", 0.03, 0.03, 0.34, lp + Vector3(0.0, 0.38, 0.0), 6)
		g.sphere("lantern_red", 0.34, lp, 1.18, 14, 7)
		g.cyl("gold_soft", 0.15, 0.15, 0.07, lp + Vector3(0.0, 0.34, 0.0), 10)
		g.cyl("gold_soft", 0.15, 0.15, 0.07, lp + Vector3(0.0, -0.40, 0.0), 10)
		g.cyl("lantern_red", 0.025, 0.05, 0.42, lp + Vector3(0.0, -0.82, 0.0), 6)
	var eave_y := by + 0.06
	if double_eave:
		chinese_roof(g, half + 0.12, eave_y, roof_h * 0.76, roof_mat, ridge_mat, overhang, corner_lift, false)
		chinese_roof(g, (half + 0.12) * 0.50, eave_y + roof_h * 0.64, roof_h * 0.50, roof_mat, ridge_mat, overhang * 0.52, corner_lift * 0.55, true)
	else:
		chinese_roof(g, half + 0.12, eave_y, roof_h, roof_mat, ridge_mat, overhang, corner_lift, true)
	g.pop()


# ------------------------------------------------------------------ doorways

static func portal(g: Geo, x: float, y0: float, z: float, w: float, h: float, frame_mat: String = "pale_stone", leaf_mat: String = "wood_dark", ry: float = 0.0, arch: bool = true, glass_leaf: bool = false, open_angle: float = 1.86) -> void:
	# A real doorway: stone/bronze surround with two leaves propped open inward.
	# Local +z is outdoors, the wall face plane is z = 0, the opening is x-w/2..x+w/2, y0..y0+h.
	g.push_tr(Vector3(x, y0, z), ry)
	var jt := 0.24
	for sx: float in [-1.0, 1.0]:
		g.box(frame_mat, Vector3(jt, h + 0.30, 0.36), Vector3(sx * (w * 0.5 + jt * 0.5), (h + 0.30) * 0.5, 0.08))
		g.box(frame_mat, Vector3(jt + 0.14, 0.20, 0.50), Vector3(sx * (w * 0.5 + jt * 0.5 + 0.02), 0.10, 0.08))
		g.box(frame_mat, Vector3(jt + 0.10, 0.16, 0.44), Vector3(sx * (w * 0.5 + jt * 0.5), h + 0.08, 0.08))
	# lintel and threshold
	g.box(frame_mat, Vector3(w + jt * 2.0 + 0.16, 0.30, 0.40), Vector3(0.0, h + 0.15, 0.09))
	g.box("cream_stone", Vector3(w + 0.10, 0.05, 0.56), Vector3(0.0, 0.025, 0.04))
	# relieving arch of voussoirs above the lintel
	if arch:
		var r := w * 0.5 + 0.22
		for k in range(9):
			var a := deg_to_rad(180.0 - float(k) * 22.5)
			g.box(frame_mat, Vector3(0.30, 0.24, 0.24), Vector3(cos(a) * r, h + 0.30 + sin(a) * r, 0.07), 0.0, 0.0, a - PI * 0.5)
	# open door leaves, hinged at the jambs and swung into the building
	var leaf_th := 0.075
	var leaf_w := w * 0.5 - 0.035
	var leaf_h := h - 0.08
	for sx: float in [-1.0, 1.0]:
		var hinge := Vector3(sx * (w * 0.5 - 0.03), 0.04, -0.04)
		var dir := Vector3(-sx * cos(open_angle), 0.0, -sin(open_angle))
		var ry_leaf := (PI - open_angle) if sx > 0.0 else open_angle
		var c := hinge + dir * (leaf_w * 0.5)
		c.y += leaf_h * 0.5
		g.push_tr(c, ry_leaf)
		g.box(leaf_mat, Vector3(leaf_w, leaf_h, leaf_th), Vector3.ZERO)
		# recessed panels / glazing
		if glass_leaf:
			g.box("glass_warm", Vector3(leaf_w - 0.26, leaf_h - 0.70, leaf_th + 0.02), Vector3(0.0, -0.10, 0.0))
			g.box(leaf_mat, Vector3(leaf_w - 0.16, 0.09, leaf_th + 0.03), Vector3(0.0, leaf_h * 0.5 - 0.22, 0.0))
			g.box(leaf_mat, Vector3(leaf_w - 0.16, 0.09, leaf_th + 0.03), Vector3(0.0, -leaf_h * 0.5 + 0.22, 0.0))
		else:
			for py: float in [leaf_h * 0.22, -leaf_h * 0.22]:
				g.box(frame_mat if frame_mat != "wood_dark" else "wood_mid", Vector3(leaf_w - 0.34, leaf_h * 0.34, leaf_th + 0.02), Vector3(0.0, py, 0.0))
		# brass pull handle on both faces near the free edge
		var hx := sx * (leaf_w * 0.5 - 0.16)
		g.box("gold", Vector3(0.05, 0.46, leaf_th + 0.12), Vector3(hx, 0.0, 0.0))
		g.pop()
	g.pop()


# ------------------------------------------------------------------ street furniture

static func street_lamp(g: Geo, x: float, z: float, ry: float = 0.0, height: float = 4.7, warm_globe: bool = true) -> void:
	g.push_tr(Vector3(x, 0.0, z), ry)
	g.cyl("metal_lamp", 0.30, 0.38, 0.46, Vector3.ZERO, 12)
	g.cyl("metal_lamp", 0.14, 0.24, 0.20, Vector3(0.0, 0.46, 0.0), 12)
	g.cyl("metal_lamp", 0.065, 0.10, height, Vector3(0.0, 0.62, 0.0), 10)
	g.cyl("gold_soft", 0.12, 0.12, 0.10, Vector3(0.0, 0.62 + height, 0.0), 10)
	g.box("metal_lamp", Vector3(0.92, 0.055, 0.055), Vector3(0.0, 0.62 + height - 0.46, 0.0))
	g.sphere("gold_soft", 0.075, Vector3(0.46, 0.62 + height - 0.46, 0.0), 1.0, 8, 4)
	g.sphere("gold_soft", 0.075, Vector3(-0.46, 0.62 + height - 0.46, 0.0), 1.0, 8, 4)
	if warm_globe:
		g.cyl("lamp_glass", 0.36, 0.24, 0.52, Vector3(0.0, 0.62 + height + 0.10, 0.0), 10)
		g.cyl("metal_lamp", 0.04, 0.50, 0.24, Vector3(0.0, 0.62 + height + 0.62, 0.0), 10)
		g.sphere("gold_soft", 0.09, Vector3(0.0, 0.62 + height + 0.92, 0.0), 1.0, 10, 5)
	g.pop()


static func bench(g: Geo, x: float, z: float, ry: float = 0.0) -> void:
	g.push_tr(Vector3(x, 0.0, z), ry)
	for i in range(4):
		g.box("wood_mid", Vector3(2.1, 0.06, 0.12), Vector3(0.0, 0.46, -0.18 + float(i) * 0.13))
	for i in range(2):
		g.box("wood_mid", Vector3(2.1, 0.10, 0.055), Vector3(0.0, 0.70 + float(i) * 0.16, -0.30 - float(i) * 0.03), 0.0, -0.12, 0.0)
	for sx: float in [-0.82, 0.82]:
		g.box("black_iron", Vector3(0.07, 0.46, 0.07), Vector3(sx, 0.23, 0.14))
		g.box("black_iron", Vector3(0.07, 0.92, 0.07), Vector3(sx, 0.46, -0.28), 0.0, -0.10, 0.0)
		g.box("black_iron", Vector3(0.07, 0.06, 0.52), Vector3(sx, 0.44, -0.02))
	g.pop()


static func bicycle(g: Geo, x: float, z: float, ry: float = 0.0, frame_mat: String = "terracotta_dark") -> void:
	g.push_tr(Vector3(x, 0.0, z), ry)
	var wheel_basis := Basis(Vector3.RIGHT, PI * 0.5)
	g.torus("black_iron", 0.33, 0.032, Vector3(-0.54, 0.35, 0.0), wheel_basis, 20, 6)
	g.torus("black_iron", 0.33, 0.032, Vector3(0.54, 0.35, 0.0), wheel_basis, 20, 6)
	var rear := Vector3(-0.54, 0.35, 0.0)
	var front := Vector3(0.54, 0.35, 0.0)
	var bb := Vector3(-0.02, 0.36, 0.0)
	var seat_top := Vector3(-0.20, 0.92, 0.0)
	var head_top := Vector3(0.40, 0.96, 0.0)
	g.cyl_between(frame_mat, rear, seat_top, 0.026, 6)
	g.cyl_between(frame_mat, rear, bb, 0.024, 6)
	g.cyl_between(frame_mat, bb, seat_top, 0.028, 6)
	g.cyl_between(frame_mat, bb, head_top, 0.030, 6)
	g.cyl_between(frame_mat, seat_top, head_top, 0.028, 6)
	g.cyl_between(frame_mat, head_top, front, 0.026, 6)
	g.cyl_between("black_iron", head_top, Vector3(0.42, 1.08, 0.0), 0.022, 6)
	g.cyl_between("black_iron", Vector3(0.42, 1.09, -0.27), Vector3(0.42, 1.09, 0.27), 0.022, 6)
	g.box("black_iron", Vector3(0.26, 0.06, 0.15), Vector3(-0.23, 0.97, 0.0))
	g.box("black_iron", Vector3(0.08, 0.04, 0.22), Vector3(-0.02, 0.38, 0.10))
	g.pop()


static func flagpole(g: Geo, x: float, z: float, height: float = 10.0, flag_mat: String = "flag_purple") -> void:
	g.cyl("pale_stone", 0.55, 0.75, 0.5, Vector3(x, 0.0, z), 8)
	g.cyl("metal_lamp", 0.08, 0.13, height, Vector3(x, 0.5, z), 10)
	g.sphere("gold", 0.22, Vector3(x, 0.5 + height + 0.12, z), 1.0, 12, 6)
	# stylised gently waving banner made of three offset panels
	g.box(flag_mat, Vector3(1.9, 1.15, 0.05), Vector3(x + 1.02, 0.5 + height - 0.75, z), 0.0, 0.0, 0.04)
	g.box(flag_mat, Vector3(0.9, 1.15, 0.05), Vector3(x + 2.42, 0.5 + height - 0.82, z + 0.12), 0.32, 0.0, 0.09)
	g.box(flag_mat, Vector3(0.62, 1.12, 0.05), Vector3(x + 3.16, 0.5 + height - 0.96, z + 0.34), 0.62, 0.0, 0.14)
	g.box("gold_soft", Vector3(0.15, 0.15, 0.07), Vector3(x + 0.55, 0.5 + height - 0.40, z), 0.0, 0.0, 0.785)


# ------------------------------------------------------------------ trees

static func _canopy(g: Geo, mat: String, center: Vector3, base_scale: Vector3, spread: float, count: int, rng: RandomNumberGenerator) -> void:
	# A loose cluster of lobes: several large masses plus smaller fringe clumps
	# that break up the outline so the crown reads as foliage rather than a ball.
	var lobes := count + 3
	for i in range(lobes):
		var ang := float(i) / float(lobes) * TAU + rng.randf_range(-0.5, 0.5)
		var ring := rng.randf_range(0.42, 1.02)
		var rad := spread * ring
		var yoff := rng.randf_range(-0.60, 0.52) * base_scale.y * 0.72
		var p := center + Vector3(cos(ang) * rad, yoff, sin(ang) * rad)
		var k := rng.randf_range(0.46, 0.72) * (1.10 - ring * 0.26)
		var sc := Vector3(base_scale.x * k * rng.randf_range(0.9, 1.2), base_scale.y * k * rng.randf_range(0.8, 1.05), base_scale.z * k * rng.randf_range(0.9, 1.2))
		g.blob(mat, p, sc, 12, 6)
	g.blob(mat, center + Vector3(0.0, 0.22 * base_scale.y, 0.0), base_scale * 0.84, 14, 7)
	g.blob(mat, center + Vector3(base_scale.x * 0.12, base_scale.y * 0.60, -base_scale.z * 0.08), base_scale * 0.64, 12, 6)
	for i in range(count):
		var ang2 := float(i) / float(count) * TAU + 0.45 + rng.randf_range(-0.4, 0.4)
		var rr := spread * rng.randf_range(0.92, 1.2)
		var p2 := center + Vector3(cos(ang2) * rr, rng.randf_range(-0.52, 0.30) * base_scale.y, sin(ang2) * rr)
		g.blob(mat, p2, base_scale * rng.randf_range(0.30, 0.44), 9, 5)


static func _cards(g: Geo, mat: String, center: Vector3, radii: Vector3, count: int, size: float, rng: RandomNumberGenerator) -> void:
	# Scatter randomly oriented leaf-spray cards over the surface of an ellipsoid
	# crown so the silhouette breaks into foliage rather than a smooth ball.
	for i in range(count):
		var d := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.85, 0.95), rng.randf_range(-1.0, 1.0))
		if d.length() < 0.15:
			d = Vector3.UP
		d = d.normalized()
		var rr := rng.randf_range(0.74, 1.16)
		var p := center + Vector3(d.x * radii.x, d.y * radii.y, d.z * radii.z) * rr
		var nrm := (d * 1.6 + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.6, 0.6), rng.randf_range(-0.8, 0.8))).normalized()
		var right := nrm.cross(Vector3.UP)
		if right.length() < 0.25:
			right = nrm.cross(Vector3.RIGHT)
		right = right.normalized().rotated(nrm, rng.randf_range(0.0, TAU))
		var up := nrm.cross(right).normalized()
		var s := size * rng.randf_range(0.72, 1.22)
		g.card(mat, p, right, up, s, s * rng.randf_range(0.85, 1.12))


static func _pine_cards(g: Geo, layers: int, y0: float, step_y: float, r0: float, r_step: float, size: float, rng: RandomNumberGenerator) -> void:
	for i in range(layers):
		var y := y0 + float(i) * step_y
		var rr := maxf(0.5, r0 - float(i) * r_step)
		var n := 11 - i
		for k in range(n):
			var a := float(k) / float(n) * TAU + float(i) * 0.7 + rng.randf_range(-0.25, 0.25)
			var dir := Vector3(cos(a), rng.randf_range(-0.22, 0.30), sin(a)).normalized()
			var p := Vector3(dir.x * rr * rng.randf_range(0.72, 1.05), y + rng.randf_range(-0.30, 0.30), dir.z * rr * rng.randf_range(0.72, 1.05))
			var right := Vector3(-sin(a), rng.randf_range(-0.4, 0.35), cos(a)).normalized()
			var nrm := (dir + Vector3(rng.randf_range(-0.5, 0.5), -0.35, rng.randf_range(-0.5, 0.5))).normalized()
			right = (right - nrm * right.dot(nrm)).normalized()
			var up := nrm.cross(right).normalized()
			var s := size * rng.randf_range(0.75, 1.15)
			g.card("card_pine", p, right, up, s * 1.15, s * 0.85)


# Species crown height, radius, depth, first fork, foliage tint.
const CROWNS := {
	"round":[7.2,3.4,2.65,2.9,"green"],"plane":[7.5,4.0,3.0,2.75,"plane"],
	"maple":[4.7,2.4,1.9,1.55,"maple"],"ginkgo":[8.0,2.8,3.65,3.3,"ginkgo"],
	"willow":[6.0,3.35,2.15,2.1,"willow"],"poplar":[8.6,1.95,4.55,3.45,"dark"],
	"pine":[5.5,3.05,3.9,1.6,"pine"],"juniper":[4.3,1.75,3.85,0.7,"pine"],
	"shrub":[.68,1.10,.65,.08,"dark"],"blossom":[4.45,2.5,1.85,1.4,"blossom"],
	"autumn":[6.7,3.1,2.4,2.55,"autumn"]
}

static func tree_mesh(mats: Mats, kind: String, distant: bool = false) -> ArrayMesh:
	var g:=Geo.new(mats.d)
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(kind)%99991+13
	var cfg:Array=CROWNS.get(kind,CROWNS.round)
	var h:float=cfg[0]
	var r:float=cfg[1]
	var d:float=cfg[2]
	var fork:float=cfg[3]
	var conifer:=kind in ["juniper","pine"]
	var bush:=kind=="shrub"
	var mat:="card_"+str(cfg[4])
	var rad:=minf(.24,h*.031)
	if distant:
		if not bush:g.cyl("bark",rad*.68,rad,h,Vector3.ZERO,5)
		var lm:="leaf_"+str(cfg[4])
		if bush:lm="hedge"
		if kind=="blossom":lm="leaf_green"
		for i in 4:
			var a:=i*2.4
			var t:=float(i)/3.
			var width:=r*(.74-.40*t if conifer else .70)
			g.blob(lm,Vector3(cos(a)*width*.43,h+d*(t-.5),sin(a)*width*.44),Vector3(width*.87,d*.63,width*.84),6,3)
		for i in 17:
			var a:=i*2.39996
			var t:=(i+.5)/17.
			var out:=Vector3(sin(a),0.,cos(a))
			var p:=out*r*(.96-.76*t if conifer else sqrt(1.-pow(1.72*t-.86,2.))*.82)+Vector3.UP*(h+d*(t-.5)*1.63)
			var axis:=(out+Vector3.UP*rng.randf_range(-.55,1.32)).normalized()
			g.card(mat,p,axis,axis.cross(Vector3.UP).normalized(),r*.52,r*.44)
			g.card(mat,p,Vector3.UP,out,r*.63,r*.47)
		return g.to_mesh()
	var top:=h+d*.55
	var tilt:=Vector3(.20,0.,-.15)*rad*4.
	if not bush:
		g.cyl("bark",rad*.81,rad*1.19,fork+.1,Vector3.ZERO,11)
		g.cyl("bark",rad*.15,rad*.83,top-fork,Vector3.UP*fork,9)
		for i in 6:
			var a:=i*2.4
			g.cyl_between("bark",Vector3.UP*rad*1.5,Vector3(cos(a)*rad*1.7,-.025,sin(a)*rad*1.7),rad*.42,5)
	var count:=8 if bush else (22 if conifer else 15)
	for i in count:
		var t:=(i+.5)/float(count)
		var a:=i*2.39996+rng.randf_range(-.28,.28)
		var out:=Vector3(cos(a),0.,sin(a))
		var side:=out.cross(Vector3.UP)
		var y:=h+(.83*d*(2.*t-1.))
		var distance:=r*(1.03-.91*t if conifer else sqrt(1.-pow(t*1.8-.9,2.)))*rng.randf_range(.79,1.06)
		var start:=Vector3.UP*(fork+(top-fork)*t*.92)
		var end:=out*distance+Vector3.UP*y+tilt
		var elbow:=start.lerp(end,.47)+side*rng.randf_range(-.14,.14)*r
		if not bush:
			g.cyl_between("bark",start,elbow,rad*(.42-.27*t),6)
			g.cyl_between("bark",elbow,end,rad*(.17-.10*t),5)
		for j in (3 if conifer else 4):
			var target:=end+side*(j-1.5)*r*.155+Vector3.UP*rng.randf_range(-.24,.24)*d
			if j==0:target=elbow.lerp(end,.24)+Vector3.UP*d*.26
			if not bush and j!=1:g.cyl_between("bark",elbow,target,.024,4)
			var span:=minf(1.22,r*.41)*rng.randf_range(.72,1.25)
			if conifer:span*=1.05-.48*t
			for k in 3:
				var v:=(out*rng.randf_range(.24,1.)+side*(k-1)*1.1+Vector3.UP*rng.randf_range(-.55,1.1)).normalized()
				var u:=v.cross(Vector3.UP).normalized().rotated(v,rng.randf_range(-1.6,1.6))
				g.card(mat,target+v*span*.29,v,u,span,span*.73)
			if kind=="willow" and t<.63:
				var trail:=target+out*.52
				for k in 3:
					g.card(mat,trail-Vector3.UP*(.55+k*.93),Vector3.DOWN,side.rotated(Vector3.UP,k*.83),.88,.44)
	return g.to_mesh()
