class_name Interiors
extends RefCounted
## Furnishing and interior architecture for every enterable campus building.
## All functions work in the building's local coordinates (metres).


# ============================================================ generic helpers

static func pendant(g: Geo, x: float, z: float, y_ceil: float, drop: float, r: float = 0.30) -> void:
	var y_bot := y_ceil - drop
	g.cyl("gold_soft", 0.018, 0.018, drop - 0.30, Vector3(x, y_bot + 0.30, z), 6)
	g.cyl("gold_soft", 0.08, 0.15, 0.12, Vector3(x, y_bot + 0.24, z), 10)
	g.cyl("gold_soft", r * 0.42, r, 0.10, Vector3(x, y_bot + 0.16, z), 14)
	g.cyl("fixture_glow", r * 0.55, r * 0.96, 0.26, Vector3(x, y_bot, z), 14)
	g.cyl("gold_soft", 0.045, 0.05, 0.07, Vector3(x, y_bot - 0.06, z), 8)


static func chandelier(g: Geo, x: float, z: float, y_ceil: float, drop: float, radius: float = 1.2) -> void:
	var y := y_ceil - drop
	g.cyl("gold_soft", 0.03, 0.03, drop, Vector3(x, y, z), 6)
	g.sphere("gold", 0.15, Vector3(x, y + 0.06, z), 1.0, 10, 5)
	g.torus("gold", radius, 0.055, Vector3(x, y, z), Basis.IDENTITY, 32, 6)
	g.torus("gold_soft", radius * 0.55, 0.04, Vector3(x, y + 0.24, z), Basis.IDENTITY, 24, 6)
	for i in range(8):
		var a := TAU * float(i) / 8.0
		var px := x + cos(a) * radius
		var pz := z + sin(a) * radius
		g.cyl("gold_soft", 0.03, 0.03, 0.20, Vector3(px, y + 0.04, pz), 6)
		g.sphere("fixture_glow", 0.145, Vector3(px, y + 0.06, pz), 1.25, 10, 5)
	for i in range(4):
		var a2 := TAU * float(i) / 4.0 + 0.4
		g.sphere("fixture_glow", 0.11, Vector3(x + cos(a2) * radius * 0.55, y + 0.30, z + sin(a2) * radius * 0.55), 1.2, 8, 4)
	g.sphere("gold", 0.13, Vector3(x, y - 0.20, z), 1.0, 8, 4)
	g.cyl("gold_soft", 0.02, 0.07, 0.26, Vector3(x, y - 0.44, z), 6)


static func ceiling_trim(g: Geo, x1: float, x2: float, z1: float, z2: float, y: float, mat: String = "plaster_white", h: float = 0.20, t: float = 0.24) -> void:
	# cornice strip running around the top of the room
	g.box_b(mat, x1, x2, y - h, y, z1, z1 + t)
	g.box_b(mat, x1, x2, y - h, y, z2 - t, z2)
	g.box_b(mat, x1, x1 + t, y - h, y, z1 + t, z2 - t)
	g.box_b(mat, x2 - t, x2, y - h, y, z1 + t, z2 - t)
	g.box_b(mat, x1 + t, x2 - t, y - h * 0.45, y, z1 + t, z1 + t + 0.14)
	g.box_b(mat, x1 + t, x2 - t, y - h * 0.45, y, z2 - t - 0.14, z2 - t)
	g.box_b(mat, x1 + t, x1 + t + 0.14, y - h * 0.45, y, z1 + t, z2 - t)
	g.box_b(mat, x2 - t - 0.14, x2 - t, y - h * 0.45, y, z1 + t, z2 - t)


static func wainscot(g: Geo, x1: float, x2: float, z1: float, z2: float, y0: float, h: float, mat: String = "wood_mid", cap: String = "wood_dark", t: float = 0.07, door_x: float = -999.0, door_half: float = 1.5) -> void:
	# timber panelling along the inner faces of a room, optionally interrupted at a doorway in the front (+z) wall
	g.box_b(mat, x1, x1 + t, y0, y0 + h, z1, z2)
	g.box_b(mat, x2 - t, x2, y0, y0 + h, z1, z2)
	g.box_b(mat, x1 + t, x2 - t, y0, y0 + h, z1, z1 + t)
	if door_x < -900.0:
		g.box_b(mat, x1 + t, x2 - t, y0, y0 + h, z2 - t, z2)
	else:
		g.box_b(mat, x1 + t, door_x - door_half, y0, y0 + h, z2 - t, z2)
		g.box_b(mat, door_x + door_half, x2 - t, y0, y0 + h, z2 - t, z2)
	# cap rail
	g.box_b(cap, x1, x1 + t + 0.05, y0 + h, y0 + h + 0.07, z1, z2)
	g.box_b(cap, x2 - t - 0.05, x2, y0 + h, y0 + h + 0.07, z1, z2)
	g.box_b(cap, x1, x2, y0 + h, y0 + h + 0.07, z1, z1 + t + 0.05)
	if door_x < -900.0:
		g.box_b(cap, x1, x2, y0 + h, y0 + h + 0.07, z2 - t - 0.05, z2)
	else:
		g.box_b(cap, x1, door_x - door_half, y0 + h, y0 + h + 0.07, z2 - t - 0.05, z2)
		g.box_b(cap, door_x + door_half, x2, y0 + h, y0 + h + 0.07, z2 - t - 0.05, z2)
	# baseboard
	g.box_b(cap, x1, x1 + t + 0.03, y0, y0 + 0.14, z1, z2)
	g.box_b(cap, x2 - t - 0.03, x2, y0, y0 + 0.14, z1, z2)
	g.box_b(cap, x1, x2, y0, y0 + 0.14, z1, z1 + t + 0.03)
	if door_x < -900.0:
		g.box_b(cap, x1, x2, y0, y0 + 0.14, z2 - t - 0.03, z2)
	else:
		g.box_b(cap, x1, door_x - door_half, y0, y0 + 0.14, z2 - t - 0.03, z2)
		g.box_b(cap, door_x + door_half, x2, y0, y0 + 0.14, z2 - t - 0.03, z2)


static func column_sq(g: Geo, x: float, z: float, y0: float, h: float, sz: float = 0.66, mat: String = "pale_stone", base: String = "cream_stone", cap: String = "gold_soft") -> void:
	g.box(base, Vector3(sz + 0.30, 0.28, sz + 0.30), Vector3(x, y0 + 0.14, z))
	g.box(mat, Vector3(sz + 0.10, 0.16, sz + 0.10), Vector3(x, y0 + 0.36, z))
	g.box(mat, Vector3(sz, h - 0.95, sz), Vector3(x, y0 + 0.44 + (h - 0.95) * 0.5, z))
	g.box(cap, Vector3(sz + 0.14, 0.16, sz + 0.14), Vector3(x, y0 + h - 0.43, z))
	g.box(base, Vector3(sz + 0.36, 0.35, sz + 0.36), Vector3(x, y0 + h - 0.175, z))


static func column_round(g: Geo, x: float, z: float, y0: float, h: float, radius: float = 0.34, mat: String = "pale_stone", cap: String = "gold_soft") -> void:
	g.box(mat, Vector3(radius * 2.9, 0.26, radius * 2.9), Vector3(x, y0 + 0.13, z))
	g.cyl(mat, radius * 1.12, radius * 1.30, 0.14, Vector3(x, y0 + 0.26, z), 20)
	g.cyl(mat, radius * 0.86, radius, h - 0.95, Vector3(x, y0 + 0.40, z), 20)
	g.cyl(cap, radius * 1.32, radius * 0.95, 0.24, Vector3(x, y0 + h - 0.55, z), 20)
	g.box(cap, Vector3(radius * 2.9, 0.30, radius * 2.9), Vector3(x, y0 + h - 0.16, z))


static func plant(g: Geo, x: float, z: float, y0: float, scale: float = 1.0, pot_mat: String = "plant_pot") -> void:
	g.cyl(pot_mat, 0.30 * scale, 0.22 * scale, 0.52 * scale, Vector3(x, y0, z), 14)
	g.cyl("ink", 0.26 * scale, 0.26 * scale, 0.04, Vector3(x, y0 + 0.50 * scale, z), 12)
	g.cyl("bark", 0.045 * scale, 0.07 * scale, 0.9 * scale, Vector3(x, y0 + 0.45 * scale, z), 8)
	for i in 16:
		var a:=i*2.3999
		var v:=Vector3(cos(a),0,sin(a))
		var stem:=Vector3(x,y0+scale*(1.008+i*.063),z)
		var lift:=(v*(.92-i*.028)+Vector3.UP*(.44+i*.035)).normalized()
		g.card("card_green",stem+lift*.29*scale,v.cross(Vector3.UP),lift,.286*scale,.41*scale)


static func bench_wood(g: Geo, x: float, z: float, y0: float, ry: float, length: float = 1.9) -> void:
	g.push_tr(Vector3(x, y0, z), ry)
	g.box("wood_mid", Vector3(length, 0.07, 0.46), Vector3(0.0, 0.44, 0.0))
	for sx: float in [-1.0, 1.0]:
		g.box("black_iron", Vector3(0.06, 0.42, 0.42), Vector3(sx * (length * 0.5 - 0.12), 0.21, 0.0))
	g.pop()


static func bench_soft(g: Geo, x: float, z: float, y0: float, ry: float, length: float = 2.0, fabric: String = "carpet_blue") -> void:
	g.push_tr(Vector3(x, y0, z), ry)
	g.box("wood_dark", Vector3(length, 0.10, 0.62), Vector3(0.0, 0.30, 0.0))
	g.box(fabric, Vector3(length - 0.12, 0.14, 0.56), Vector3(0.0, 0.42, 0.0))
	g.box("wood_dark", Vector3(length, 0.62, 0.10), Vector3(0.0, 0.72, -0.28), 0.0, -0.10, 0.0)
	g.box(fabric, Vector3(length - 0.12, 0.50, 0.10), Vector3(0.0, 0.74, -0.21), 0.0, -0.10, 0.0)
	for sx: float in [-1.0, 1.0]:
		g.box("wood_dark", Vector3(0.08, 0.56, 0.58), Vector3(sx * (length * 0.5 - 0.04), 0.28, 0.0))
		g.box("wood_dark", Vector3(0.10, 0.34, 0.66), Vector3(sx * (length * 0.5 + 0.0), 0.60, 0.0))
	g.pop()


static func table_rect(g: Geo, x: float, z: float, y0: float, ry: float, w: float, d: float, h: float = 0.76, top_mat: String = "wood_mid", leg_mat: String = "wood_dark", top_t: float = 0.06) -> void:
	g.push_tr(Vector3(x, y0, z), ry)
	g.box(top_mat, Vector3(w, top_t, d), Vector3(0.0, h - top_t * 0.5, 0.0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			g.box(leg_mat, Vector3(0.07, h - top_t, 0.07), Vector3(sx * (w * 0.5 - 0.12), (h - top_t) * 0.5, sz * (d * 0.5 - 0.09)))
	g.pop()


static func chair(g: Geo, x: float, z: float, y0: float, ry: float, seat_mat: String = "carpet_red", frame_mat: String = "wood_dark") -> void:
	g.push_tr(Vector3(x, y0, z), ry)
	g.box(seat_mat, Vector3(0.46, 0.09, 0.44), Vector3(0.0, 0.46, 0.0))
	g.box(frame_mat, Vector3(0.46, 0.05, 0.44), Vector3(0.0, 0.40, 0.0))
	g.box(frame_mat, Vector3(0.46, 0.55, 0.06), Vector3(0.0, 0.76, -0.20), 0.0, 0.08, 0.0)
	g.box(seat_mat, Vector3(0.40, 0.32, 0.05), Vector3(0.0, 0.80, -0.15), 0.0, 0.08, 0.0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			g.box(frame_mat, Vector3(0.05, 0.40, 0.05), Vector3(sx * 0.20, 0.20, sz * 0.19))
	g.pop()


static func table_round(g: Geo, x: float, z: float, y0: float, r: float = 0.72, h: float = 0.74, top_mat: String = "wood_mid", leg_mat: String = "metal_lamp") -> void:
	g.cyl(top_mat, r, r, 0.055, Vector3(x, y0 + h - 0.055, z), 20)
	g.cyl(leg_mat, 0.06, 0.08, h - 0.10, Vector3(x, y0, z), 10)
	g.cyl(leg_mat, 0.30, 0.34, 0.05, Vector3(x, y0, z), 16)


static func stool(g: Geo, x: float, z: float, y0: float, mat: String = "wood_mid") -> void:
	g.cyl(mat, 0.19, 0.17, 0.05, Vector3(x, y0 + 0.42, z), 12)
	g.cyl("metal_lamp", 0.035, 0.05, 0.42, Vector3(x, y0, z), 8)
	g.cyl("metal_lamp", 0.17, 0.19, 0.03, Vector3(x, y0, z), 12)


static func bookshelf(g: Geo, x: float, z: float, y0: float, ry: float, width: float, height: float, depth: float, rows: int, rng: RandomNumberGenerator) -> void:
	# Timber shelving unit packed with colour-varied books.
	g.push_tr(Vector3(x, y0, z), ry)
	var side_t := 0.06
	var board_t := 0.05
	g.box("wood_dark", Vector3(side_t, height, depth), Vector3(-width * 0.5 + side_t * 0.5, height * 0.5, 0.0))
	g.box("wood_dark", Vector3(side_t, height, depth), Vector3(width * 0.5 - side_t * 0.5, height * 0.5, 0.0))
	g.box("wood_dark", Vector3(width, board_t, depth + 0.03), Vector3(0.0, height - board_t * 0.5, 0.0))
	g.box("wood_dark", Vector3(width, 0.16, depth + 0.02), Vector3(0.0, 0.08, 0.0))
	g.box("wood_dark", Vector3(width - side_t * 2.0, height - 0.12, 0.03), Vector3(0.0, height * 0.5, -depth * 0.5 + 0.02))
	var book_mats: Array = ["book_red", "book_blue", "book_green", "book_cream", "book_brown", "book_dark", "book_ochre"]
	var inner_w := width - side_t * 2.0 - 0.06
	var shelf_h := (height - 0.20) / float(rows)
	for r in range(rows):
		var by := 0.16 + float(r) * shelf_h
		if r > 0:
			g.box("wood_dark", Vector3(width - side_t * 2.0, board_t, depth), Vector3(0.0, by - board_t * 0.5, 0.0))
		# a row of upright books
		var cursor := -inner_w * 0.5
		var open_slot := rng.randf_range(0.0, 0.5)
		while cursor < inner_w * 0.5 - 0.05:
			var bw := rng.randf_range(0.028, 0.058)
			if cursor + bw > inner_w * 0.5:
				break
			if cursor > open_slot and cursor < open_slot + 0.24:
				cursor = open_slot + 0.24  # gap between groups of books
				continue
			var bh := shelf_h * rng.randf_range(0.62, 0.86)
			var bm: String = book_mats[rng.randi_range(0, book_mats.size() - 1)]
			g.box(bm, Vector3(bw - 0.004, bh, depth * rng.randf_range(0.62, 0.80)), Vector3(cursor + bw * 0.5, by + bh * 0.5, 0.0))
			cursor += bw
		open_slot = -1e9
	g.pop()


static func vitrine(g: Geo, x: float, z: float, y0: float, ry: float, w: float = 1.5, d: float = 0.8) -> void:
	# glass display case on a timber plinth
	g.push_tr(Vector3(x, y0, z), ry)
	g.box("wood_dark", Vector3(w, 0.78, d), Vector3(0.0, 0.39, 0.0))
	g.box("wood_mid", Vector3(w + 0.06, 0.06, d + 0.06), Vector3(0.0, 0.81, 0.0))
	g.box("glass_cool", Vector3(w - 0.04, 0.66, d - 0.04), Vector3(0.0, 1.17, 0.0))
	g.box("gold_soft", Vector3(w + 0.02, 0.04, d + 0.02), Vector3(0.0, 1.50, 0.0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			g.box("gold_soft", Vector3(0.04, 0.68, 0.04), Vector3(sx * (w * 0.5 - 0.02), 1.17, sz * (d * 0.5 - 0.02)))
	# exhibit
	g.box("carpet_red", Vector3(w - 0.3, 0.02, d - 0.24), Vector3(0.0, 0.86, 0.0))
	g.sphere("gold", 0.13, Vector3(-w * 0.22, 0.99, 0.0), 1.15, 12, 6)
	g.cyl("gold_soft", 0.10, 0.12, 0.14, Vector3(0.05, 0.86, 0.05), 12)
	g.box("canvas_cream", Vector3(0.30, 0.20, 0.03), Vector3(w * 0.24, 0.97, 0.0), 0.4, -0.3, 0.0)
	g.pop()


static func screen_panel(g: Geo, x: float, z: float, y0: float, ry: float, w: float, h: float, frame_mat: String = "wood_dark", panel_mat: String = "canvas_cream") -> void:
	# framed wall board / painting / notice panel hung on the wall
	g.push_tr(Vector3(x, y0, z), ry)
	g.box(frame_mat, Vector3(w, h, 0.06), Vector3(0.0, h * 0.5, 0.0))
	g.box(panel_mat, Vector3(w - 0.16, h - 0.16, 0.075), Vector3(0.0, h * 0.5, 0.01))
	g.pop()


static func sconce(g: Geo, x: float, y: float, z: float, ry: float) -> void:
	g.push_tr(Vector3(x, y, z), ry)
	g.box("gold_soft", Vector3(0.14, 0.30, 0.05), Vector3(0.0, 0.0, 0.03))
	g.box("gold_soft", Vector3(0.05, 0.05, 0.16), Vector3(0.0, 0.06, 0.11))
	g.cyl("gold_soft", 0.10, 0.06, 0.10, Vector3(0.0, 0.08, 0.16), 10)
	g.cyl("fixture_glow", 0.065, 0.095, 0.22, Vector3(0.0, 0.18, 0.16), 10)
	g.sphere("gold_soft", 0.035, Vector3(0.0, 0.42, 0.16), 1.0, 8, 4)
	g.pop()


static func counter(g: Geo, x1: float, x2: float, z1: float, z2: float, y0: float, h: float = 1.05, body: String = "wood_mid", top: String = "wood_dark") -> void:
	g.box_b(body, x1, x2, y0, y0 + h - 0.06, z1, z2)
	g.box_b(top, x1 - 0.06, x2 + 0.06, y0 + h - 0.06, y0 + h, z1 - 0.06, z2 + 0.06)
	g.box_b("gold_soft", x1 + 0.04, x2 - 0.04, y0 + h - 0.14, y0 + h - 0.10, z2, z2 + 0.02)


static func rug(g: Geo, x1: float, x2: float, z1: float, z2: float, y: float, mat: String = "carpet_red", th: float = 0.018) -> void:
	g.box_b(mat, x1, x2, y, y + th, z1, z2)
	if mat == "carpet_red":
		g.box_b("gold_soft", x1 + 0.10, x2 - 0.10, y + th, y + th + 0.004, z1 + 0.10, z1 + 0.16)
		g.box_b("gold_soft", x1 + 0.10, x2 - 0.10, y + th, y + th + 0.004, z2 - 0.16, z2 - 0.10)


# ============================================================ 清华学堂 · 门厅

static func hall_xuetang(g: Geo, rng: RandomNumberGenerator) -> void:
	var x1 := -20.5
	var x2 := 20.5
	var z1 := -8.5
	var z2 := 8.5
	var fy := 0.85
	var cy := 6.95
	# floor + carpet runner + suspended ceiling
	g.box_b("wood_floor", x1, x2, fy - 0.02, fy + 0.022, z1, z2)
	rug(g, -1.45, 1.45, -6.6, 8.5, fy + 0.022)
	g.box_b("plaster_white", x1, x2, cy, cy + 0.16, z1, z2)
	ceiling_trim(g, x1, x2, z1, z2, cy, "plaster_cream", 0.26, 0.34)
	# timber beams across the hall
	for bz: float in [-7.0, -3.5, 0.0, 3.5, 7.0]:
		g.box_b("plaster_cream", x1, x2, cy - 0.34, cy, bz - 0.17, bz + 0.17)
	for bx: float in [-14.0, -7.0, 7.0, 14.0]:
		g.box_b("plaster_cream", bx - 0.13, bx + 0.13, cy - 0.18, cy, z1, z2)
	wainscot(g, x1, x2, z1, z2, fy + 0.022, 1.28, "wood_mid", "wood_dark", 0.07, 0.0, 1.6)
	# interior columns
	var col_pos: Array = [[-7.4, -4.6], [7.4, -4.6], [-7.4, 0.6], [7.4, 0.6], [-7.4, 5.6], [7.4, 5.6]]
	for cp: Array in col_pos:
		column_sq(g, cp[0], cp[1], fy + 0.022, cy - fy, 0.62, "pale_stone", "cream_stone", "gold_soft")
		# ceiling rose around the column head
		g.box_b("plaster_cream", cp[0] - 0.60, cp[0] + 0.60, cy - 0.42, cy, cp[1] - 0.60, cp[1] + 0.60)
	# chandeliers
	for cx: float in [-14.2, -7.4, 7.4, 14.2]:
		chandelier(g, cx, 0.0, cy, 1.55, 0.95)
	# registration desk at the back-left
	counter(g, -15.4, -10.6, -7.9, -7.0, fy + 0.022, 1.06)
	g.box("wood_dark", Vector3(0.55, 0.10, 0.55), Vector3(-12.0, fy + 1.12, -7.3))
	g.box("fixture_glow", Vector3(0.34, 0.03, 0.24), Vector3(-12.0, fy + 1.19, -7.3), 0.3, 0.0, 0.0)
	# glass display cases along the hall
	for vx: float in [-13.2, -10.4, 10.4, 13.2]:
		vitrine(g, vx, -5.2, fy + 0.022, 0.0, 1.7, 0.78)
	for vx: float in [-13.2, 13.2]:
		vitrine(g, vx, 4.4, fy + 0.022, 0.0, 1.7, 0.78)
	# benches along the side walls
	for bz: float in [-2.4, 2.2]:
		for sx: float in [-1.0, 1.0]:
			bench_wood(g, sx * 19.3, bz, fy + 0.022, sx * PI * 0.5, 2.2)
	# wall panels with school history (text added by the world builder)
	for pz: float in [-6.4, -2.4, 1.6, 5.6]:
		for sx: float in [-1.0, 1.0]:
			screen_panel(g, sx * 20.38, pz, 2.55, sx * PI * 0.5, 2.5, 1.7, "wood_dark", "canvas_cream")
	# potted palms flanking the doorway
	plant(g, -2.5, 7.45, fy + 0.022, 1.55)
	plant(g, 2.5, 7.45, fy + 0.022, 1.55)
	plant(g, -19.2, 7.6, fy + 0.022, 1.35)
	plant(g, 19.2, 7.6, fy + 0.022, 1.35)
	# wall sconces on the pilasters
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-6.0, -2.0, 2.0, 6.0]:
			sconce(g, sx * 20.36, 3.05, sz, sx * PI * 0.5)
	# back wall: honour roll cabinet flanked by boards
	screen_panel(g, 0.0, -8.42, 1.95, 0.0, 5.6, 2.3, "wood_dark", "plaque_blue")
	counter(g, 4.6, 8.0, -8.42, -8.05, fy + 0.022, 0.86, "wood_mid", "wood_dark")
	bench_soft(g, -4.2, -7.7, fy + 0.022, 0.0, 2.2, "carpet_red")
	bench_soft(g, 4.2, -7.7, fy + 0.022, 0.0, 2.2, "carpet_red")


# ============================================================ 大礼堂 · 观众厅

static func hall_auditorium(g: Geo, rng: RandomNumberGenerator) -> void:
	var x1 := -19.45
	var x2 := 19.45
	var z1 := -11.45
	var z2 := 11.45
	var fy := 1.25
	var cy := 9.6
	var stage_z := -6.4
	# floor: timber boards in the house, timber stage, red carpet aisles
	g.box_b("wood_floor", x1, x2, fy - 0.02, fy + 0.022, z1, z2)
	rug(g, -1.15, 1.15, stage_z + 0.9, z2, fy + 0.022)
	for sx: float in [-1.0, 1.0]:
		rug(g, sx * 9.1 - 0.55, sx * 9.1 + 0.55, stage_z + 0.9, z2, fy + 0.022)
	# suspended ceiling with cove and dark timber coffer grid
	g.box_b("plaster_cream", x1, x2, cy, cy + 0.2, z1, z2)
	ceiling_trim(g, x1, x2, z1, z2, cy, "plaster_white", 0.34, 0.5)
	for bz: float in [-9.5, -5.5, -1.5, 2.5, 6.5, 10.0]:
		g.box_b("plaster_white", x1, x2, cy - 0.30, cy, bz - 0.18, bz + 0.18)
	for bx: float in [-14.0, -7.0, 0.0, 7.0, 14.0]:
		g.box_b("plaster_white", bx - 0.14, bx + 0.14, cy - 0.16, cy, z1, z2)
	# glowing cove strip around the ceiling edge
	g.box_b("fixture_glow", x1 + 0.55, x2 - 0.55, cy - 0.52, cy - 0.44, z1 + 0.55, z1 + 0.70)
	g.box_b("fixture_glow", x1 + 0.55, x2 - 0.55, cy - 0.52, cy - 0.44, z2 - 0.70, z2 - 0.55)
	g.box_b("fixture_glow", x1 + 0.55, x1 + 0.70, cy - 0.52, cy - 0.44, z1 + 0.55, z2 - 0.55)
	g.box_b("fixture_glow", x2 - 0.70, x2 - 0.55, cy - 0.52, cy - 0.44, z1 + 0.55, z2 - 0.55)
	# walls: plaster with green wainscot and pilasters
	wainscot(g, x1, x2, z1, z2, fy + 0.022, 2.35, "plaster_green", "wood_dark", 0.10, 0.0, 1.7)
	for sx: float in [-1.0, 1.0]:
		for pz: float in [-9.6, -5.2, -0.8, 3.6, 8.0]:
			g.box_b("plaster_white", sx * 19.45, sx * 18.61, fy, cy - 0.3, pz - 0.42, pz + 0.42)
			g.box_b("gold_soft", sx * 19.36, sx * 18.58, cy - 1.04, cy - 0.92, pz - 0.5, pz + 0.5)
			# tall blind arch with warm glow between pilasters
			var ax: float = sx * 19.40
			g.box("plaster_blue", Vector3(0.06, 3.4, 1.9), Vector3(ax, 6.1, pz + 2.2))
			g.box("gold_soft", Vector3(0.09, 0.10, 2.1), Vector3(ax, 7.86, pz + 2.2))
			g.box("gold_soft", Vector3(0.09, 0.10, 2.1), Vector3(ax, 4.34, pz + 2.2))
			sconce(g, sx * 19.32, 5.0, pz, sx * PI * 0.5)
	# back wall of the house (entrance wall) treatment
	g.box_b("wood_floor", x1 + 0.12, x2 - 0.12, fy, fy + 0.022, z2 - 0.12, z2)
	screen_panel(g, 0.0, z2 - 0.07, 4.2, PI, 6.4, 3.2, "wood_dark", "canvas_cream")
	for sx: float in [-1.0, 1.0]:
		sconce(g, sx * 6.2, 4.2, z2 - 0.10, PI)
		sconce(g, sx * 11.0, 4.2, z2 - 0.10, PI)
	# ---- stage ----
	g.box_b("wood_floor_dark", x1 + 0.3, x2 - 0.3, fy + 0.02, fy + 1.02, z1 + 0.3, stage_z)
	g.box_b("wood_dark", x1 + 0.3, x2 - 0.3, fy + 0.02, fy + 1.06, stage_z - 0.12, stage_z + 0.06)
	# stage apron trim & footlights
	g.box_b("gold_soft", -7.4, 7.4, fy + 0.98, fy + 1.07, stage_z + 0.04, stage_z + 0.10)
	for fx: float in [-5.6, -3.2, -0.9, 1.4, 3.7, 6.0]:
		g.sphere("fixture_glow", 0.10, Vector3(fx, fy + 1.10, stage_z + 0.22), 1.0, 8, 4)
	# proscenium: piers, entablature and curtains
	for sx: float in [-1.0, 1.0]:
		g.box_b("plaster_cream", sx * 8.6, sx * 9.45, fy, fy + 6.4, stage_z, stage_z + 0.62)
		g.box_b("gold_soft", sx * 8.55, sx * 9.50, fy + 6.34, fy + 6.46, stage_z, stage_z + 0.74)
		# heavy stage curtain gathered at each side
		for k in range(7):
			var cx2: float = sx * (6.5 + float(k) * 0.28)
			g.cyl("curtain_red", 0.20, 0.26, 6.3, Vector3(cx2, fy + 1.04, stage_z - 0.22), 10)
	g.box_b("plaster_cream", -9.05, 9.05, fy + 6.35, fy + 7.6, stage_z, stage_z + 0.66)
	g.box_b("gold_soft", -9.1, 9.1, fy + 6.32, fy + 6.44, stage_z + 0.02, stage_z + 0.70)
	g.box_b("gold_soft", -9.1, 9.1, fy + 7.50, fy + 7.62, stage_z + 0.02, stage_z + 0.70)
	# valance drapery along the top
	for k in range(21):
		var vx := -8.6 + float(k) * 0.86
		g.cyl("curtain_red", 0.34, 0.42, 1.05, Vector3(vx, fy + 5.75, stage_z - 0.02), 8)
	# backdrop curtain with vertical pleats
	for k in range(36):
		var bx3 := -8.75 + float(k) * 0.5
		g.cyl("curtain_red", 0.27, 0.30, 8.2, Vector3(bx3, fy + 1.04, z1 + 0.5), 8)
	g.box_b("ink", x1 + 0.3, x2 - 0.3, fy + 9.0, fy + 9.25, z1 + 0.25, z1 + 0.9)
	# ---- seating ----
	var mats_list: Array = ["seat_red", "wood_dark"]
	var row_z0 := -4.35
	for row in range(13):
		var rz := row_z0 + float(row) * 0.92
		for sx: float in [-1.0, 1.0]:
			for i in range(14):
				var sx_seat: float = sx * (1.95 + float(i) * 0.60)
				g.box(mats_list[0], Vector3(0.50, 0.11, 0.46), Vector3(sx_seat, fy + 0.47, rz))
				g.box(mats_list[1], Vector3(0.52, 0.62, 0.075), Vector3(sx_seat, fy + 0.79, rz - 0.25), 0.0, -0.14, 0.0)
				g.box(mats_list[1], Vector3(0.44, 0.44, 0.05), Vector3(sx_seat, fy + 0.24, rz - 0.22))
	# stage fronts / house lighting
	chandelier(g, 0.0, 7.2, cy, 2.3, 1.7)
	for cx: float in [-8.6, 8.6]:
		chandelier(g, cx, 2.6, cy, 1.9, 1.15)
		chandelier(g, cx, -3.4, cy, 1.9, 1.15)
	# exit doors (closed decorative pairs) on the side walls
	for sx: float in [-1.0, 1.0]:
		for dz: float in [1.5, 6.0]:
			g.box_b("wood_dark", sx * 19.45, sx * 19.36, fy, fy + 2.9, dz - 0.95, dz + 0.95)
			g.box_b("gold_soft", sx * 19.45, sx * 19.37, fy + 2.9, fy + 3.02, dz - 1.05, dz + 1.05)


# ============================================================ 老图书馆 · 阅览室

static func hall_library(g: Geo, rng: RandomNumberGenerator) -> void:
	var x1 := -17.5
	var x2 := 17.5
	var z1 := -8.5
	var z2 := 8.5
	var fy := 0.85
	var cy := 5.55
	g.box_b("wood_floor", x1, x2, fy - 0.02, fy + 0.022, z1, z2)
	rug(g, -1.3, 1.3, -6.8, 8.5, fy + 0.022)
	g.box_b("plaster_white", x1, x2, cy, cy + 0.16, z1, z2)
	ceiling_trim(g, x1, x2, z1, z2, cy, "plaster_cream", 0.24, 0.36)
	for bz: float in [-6.0, -2.0, 2.0, 6.0]:
		g.box_b("wood_mid", x1, x2, cy - 0.30, cy, bz - 0.17, bz + 0.17)
		g.box_b("wood_dark", x1, x2, cy - 0.36, cy - 0.30, bz - 0.07, bz + 0.07)
	# walls: plaster above, timber wainscot, pilasters with green panels
	wainscot(g, x1, x2, z1, z2, fy + 0.022, 1.30, "wood_mid", "wood_dark", 0.07, 0.0, 1.55)
	# tall bookshelves on both side walls and the back wall
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-6.9, -4.4, -1.9, 0.6, 3.1, 5.6]:
			bookshelf(g, sx * 16.95, sz, fy + 0.022, sx * -PI * 0.5, 2.35, 2.95, 0.42, 6, rng)
			g.box_b("gold_soft", sx * 17.30, sx * 17.22, fy + 3.02, fy + 3.12, sz - 1.2, sz + 1.2)
	for bx: float in [-14.0, -11.4, -8.8, 8.8, 11.4, 14.0]:
		bookshelf(g, bx, -8.14, fy + 0.022, 0.0, 2.35, 2.95, 0.42, 6, rng)
	# gallery balcony running along the side walls above the shelves
	for sx: float in [-1.0, 1.0]:
		g.box_b("wood_dark", sx * 15.7 if sx < 0.0 else 15.9, -15.9 if sx < 0.0 else 15.7, fy + 3.28, fy + 3.42, z1, z2)
		g.box_b("gold_soft", sx * 15.64 if sx < 0.0 else 15.66, -15.66 if sx < 0.0 else 15.64, fy + 4.20, fy + 4.28, z1, z2)
		for k in range(17):
			var pz2 := z1 + 0.5 + float(k) * 1.0
			g.box("wood_dark", Vector3(0.06, 0.80, 0.06), Vector3(sx * 15.65, fy + 3.80, pz2))
	# reading tables with green-shaded lamps
	var lamp_spots: Array = []
	for tx: float in [-8.6, -3.0, 3.0, 8.6]:
		for tz: float in [-3.6, 1.2, 5.6]:
			table_rect(g, tx, tz, fy + 0.022, 0.0, 4.0, 1.35, 0.76, "wood_mid", "wood_dark", 0.06)
			g.box("wood_dark", Vector3(4.0, 0.05, 1.35), Vector3(tx, 0.70, tz))
			for side: float in [-1.0, 1.0]:
				for k in range(3):
					var cxp := tx - 1.3 + float(k) * 1.3
					chair(g, cxp, tz + side * 0.92, fy + 0.022, 0.0 if side < 0.0 else PI, "carpet_red", "wood_dark")
			for k in range(2):
				var lx := tx - 1.0 + float(k) * 2.0
				# banker's lamp: brass stem + glowing shade
				g.cyl("gold_soft", 0.09, 0.11, 0.03, Vector3(lx, fy + 0.80, tz), 10)
				g.cyl("gold_soft", 0.02, 0.025, 0.26, Vector3(lx, fy + 0.83, tz), 8)
				g.box("fixture_glow", Vector3(0.34, 0.07, 0.14), Vector3(lx, fy + 1.11, tz))
				g.box("book_green", Vector3(0.38, 0.11, 0.09), Vector3(lx, fy + 1.19, tz))
				lamp_spots.append(Vector3(lx, fy + 1.15, tz))
	# circulation counter near the entrance, card catalogue, globe
	counter(g, 4.6, 9.4, 6.9, 7.75, fy + 0.022, 1.08)
	g.box("wood_mid", Vector3(0.6, 0.08, 0.5), Vector3(7.0, fy + 1.0, 7.55))
	g.box("fixture_glow", Vector3(0.36, 0.03, 0.24), Vector3(7.0, fy + 1.06, 7.55))
	for k in range(6):
		g.box("wood_dark", Vector3(0.46, 1.22, 0.56), Vector3(-9.6 + float(k) * 0.52, fy + 0.65, 7.8))
		g.box("brass" if false else "gold_soft", Vector3(0.26, 0.06, 0.02), Vector3(-9.6 + float(k) * 0.52, fy + 0.95, 7.51))
	# reading posters / portraits on the pilasters between shelves
	for sx: float in [-1.0, 1.0]:
		for pz3: float in [-3.2, 1.4, 5.0]:
			screen_panel(g, sx * 17.44, pz3, 3.9, sx * PI * 0.5, 1.5, 1.0, "gold_soft", "canvas_cream")
	# globe on a stand
	var gx := -13.4
	var gz := 6.6
	g.cyl("wood_dark", 0.30, 0.38, 0.72, Vector3(gx, fy + 0.022, gz), 14)
	g.torus("gold_soft", 0.40, 0.03, Vector3(gx, fy + 1.20, gz), Basis(Vector3.RIGHT, 0.42), 24, 6)
	g.sphere("plaster_blue", 0.36, Vector3(gx, fy + 1.20, gz), 1.0, 20, 10)
	g.sphere("gold_soft", 0.45, Vector3(gx, fy + 0.72, gz), 0.12, 14, 4)
	# pendant lamps on the beams
	for lx2: float in [-8.0, 0.0, 8.0]:
		for lz2: float in [-4.0, 0.0, 4.0]:
			pendant(g, lx2, lz2, cy, 1.05, 0.42)
	# plants & benches at the entrance
	plant(g, -2.7, 7.5, fy + 0.022, 1.5)
	plant(g, 2.7, 7.5, fy + 0.022, 1.5)
	bench_soft(g, -5.2, 7.7, fy + 0.022, PI, 2.0, "carpet_red")
	bench_soft(g, 12.8, 4.0, fy + 0.022, PI * 0.5, 2.0, "carpet_red")


# ============================================================ 新清华学堂 · 圆形门厅

static func hall_new_xuetang(g: Geo, rng: RandomNumberGenerator) -> void:
	var c := Vector2(5.0, -1.5)
	var fy := 0.88
	var cy := 7.7
	# marble floor, ceiling
	g.disc("floor_marble", c, Vector2(11.95, 11.95), fy + 0.02, 0.06, 56)
	g.disc("plaster_cream", c, Vector2(11.95, 11.95), cy + 0.18, 0.18, 56)
	# radial ceiling ribs + concentric light rings
	for k in range(12):
		var a := TAU * float(k) / 12.0
		g.box("wood_mid", Vector3(0.18, 0.20, 10.6), Vector3(c.x + sin(a) * 6.0, cy - 0.06, c.y + cos(a) * 6.0), a)
	g.torus("fixture_glow", 3.1, 0.10, Vector3(c.x, cy - 0.20, c.y), Basis.IDENTITY, 48, 6)
	g.torus("fixture_glow", 6.4, 0.10, Vector3(c.x, cy - 0.16, c.y), Basis.IDENTITY, 64, 6)
	g.cyl("gold_soft", 0.85, 1.0, 0.22, Vector3(c.x, cy - 0.40, c.y), 24)
	g.cyl("fixture_glow", 0.95, 1.35, 0.10, Vector3(c.x, cy - 0.26, c.y), 28)
	# ring of round columns + warm cove
	for k in range(8):
		var a2 := TAU * float(k) / 8.0 + 0.066
		var px := c.x + sin(a2) * 10.2
		var pz := c.y + cos(a2) * 10.2
		column_round(g, px, pz, fy + 0.02, cy - fy - 0.1, 0.36, "pale_stone", "gold_soft")
	# low round reception desk off-centre
	var dx := c.x - 6.82
	var dz := c.y + 4.6
	for k in range(14):
		var a3 := -PI * 0.75 + float(k) / 13.0 * PI * 1.5
		g.box("wood_mid", Vector3(1.0, 1.02, 0.22), Vector3(dx + sin(a3) * 2.3, fy + 0.53, dz + cos(a3) * 2.3), a3)
		g.box("floor_marble", Vector3(1.05, 0.06, 0.30), Vector3(dx + sin(a3) * 2.3, fy + 1.06, dz + cos(a3) * 2.3), a3)
		g.box("fixture_glow", Vector3(0.9, 0.03, 0.05), Vector3(dx + sin(a3) * 2.18, fy + 0.86, dz + cos(a3) * 2.18), a3)
	g.cyl("wood_dark", 0.35, 0.42, 1.12, Vector3(dx, fy + 0.02, dz), 16)
	# red carpet leading from the doorway to the auditorium portal
	var ang_door := -0.327
	var dir := Vector2(sin(ang_door), cos(ang_door))
	for k in range(9):
		var t := 1.0 + float(k) * 1.15
		g.box("carpet_red", Vector3(2.4, 0.02, 1.2), Vector3(c.x + dir.x * t, fy + 0.035, c.y + dir.y * t), ang_door)
	# auditorium portal on the far side (dark opening with warm glow)
	var back_dir := Vector2(sin(ang_door + PI), cos(ang_door + PI))
	g.push_tr(Vector3(c.x + back_dir.x * 11.3, fy, c.y + back_dir.y * 11.3), ang_door + PI)
	g.box("plaster_cream", Vector3(5.4, 5.4, 0.30), Vector3(0.0, 2.7, 0.0))
	g.box("ink", Vector3(3.4, 4.2, 0.34), Vector3(0.0, 2.1, 0.04))
	g.box("plaster_cream", Vector3(0.42, 4.4, 0.42), Vector3(-1.9, 2.2, 0.12))
	g.box("plaster_cream", Vector3(0.42, 4.4, 0.42), Vector3(1.9, 2.2, 0.12))
	g.box("gold_soft", Vector3(4.6, 0.14, 0.44), Vector3(0.0, 4.42, 0.12))
	g.box("fixture_glow", Vector3(3.0, 0.07, 0.10), Vector3(0.0, 4.2, 0.2))
	g.pop()
	# lounge seating & poster stands
	for k in range(4):
		var a4 := ang_door + PI * 0.55 + float(k) * PI * 0.12
		var bx := c.x + sin(a4) * 8.4
		var bz := c.y + cos(a4) * 8.4
		bench_soft(g, bx, bz, fy + 0.02, a4 + PI, 1.9, "carpet_red")
	for k in range(3):
		var a5 := ang_door - PI * 0.35 - float(k) * 0.5
		var px2 := c.x + sin(a5) * 7.6
		var pz2 := c.y + cos(a5) * 7.6
		g.push_tr(Vector3(px2, fy + 0.02, pz2), a5 + PI)
		g.box("bronze", Vector3(0.9, 2.1, 0.09), Vector3(0.0, 1.05, 0.0))
		g.box("canvas_cream", Vector3(0.78, 1.10, 0.10), Vector3(0.0, 1.48, 0.01))
		g.box("plaque_blue", Vector3(0.78, 0.50, 0.10), Vector3(0.0, 0.62, 0.01))
		g.box("metal_lamp", Vector3(0.6, 0.06, 0.42), Vector3(0.0, 0.03, 0.0))
		g.pop()
	plant(g, c.x + sin(ang_door - 0.42) * 6.2, c.y + cos(ang_door - 0.42) * 6.2, fy + 0.02, 1.7)
	plant(g, c.x + sin(ang_door + 0.42) * 6.2, c.y + cos(ang_door + 0.42) * 6.2, fy + 0.02, 1.7)
	plant(g, c.x + sin(ang_door - 0.9) * 6.6, c.y + cos(ang_door - 0.9) * 6.6, fy + 0.02, 1.45)
	plant(g, c.x + sin(ang_door + 0.9) * 6.6, c.y + cos(ang_door + 0.9) * 6.6, fy + 0.02, 1.45)


static func foyer_new_xuetang(g: Geo) -> void:
	# glazed foyer between the outer doors and the rotunda (floor 0.88, ceiling 10.1)
	var fy := 0.88
	g.box_b("floor_marble", -11.0, 13.0, fy - 0.05, fy + 0.02, 9.1, 14.55)
	rug(g, 0.0 - 1.15, 0.0 + 1.15, 9.2, 14.55, fy + 0.02)
	# ceiling of the foyer under the glass roof
	g.box_b("wood_mid", -10.9, 12.9, 9.9, 10.05, 9.3, 14.5)
	for lx: float in [-6.0, 1.0, 8.0]:
		pendant(g, lx, 12.0, 9.9, 1.6, 0.5)
	# ticket / info counter
	counter(g, 8.6, 11.8, 10.2, 11.0, fy + 0.02, 1.08, "wood_mid", "floor_marble")
	# poster stands
	for pz: float in [10.4, 12.6]:
		for px: float in [-7.4, -4.6]:
			g.push_tr(Vector3(px, fy + 0.02, pz), 0.0)
			g.box("bronze", Vector3(0.9, 2.0, 0.09), Vector3(0.0, 1.0, 0.0))
			g.box("canvas_cream", Vector3(0.78, 1.06, 0.10), Vector3(0.0, 1.4, 0.01))
			g.box("plaque_blue", Vector3(0.78, 0.46, 0.10), Vector3(0.0, 0.60, 0.01))
			g.pop()
	plant(g, -9.4, 13.6, fy + 0.02, 1.6)
	plant(g, 11.4, 13.6, fy + 0.02, 1.6)
	plant(g, 3.4, 10.0, fy + 0.02, 1.4)


# ============================================================ 工字厅 · 三进厅堂

static func hall_gongzi(g: Geo, rng: RandomNumberGenerator) -> void:
	var fy := 0.47
	# ---------- front hall (south bar) ----------
	var fx1 := -15.6
	var fx2 := 15.6
	var fz1 := 4.0
	var fz2 := 8.8
	g.box_b("wood_floor_dark", fx1, fx2, fy - 0.02, fy + 0.022, fz1, fz2)
	rug(g, -1.2, 1.2, 1.6, fz2, fy + 0.022, "carpet_red")
	g.box_b("wood_dark", fx1, fx2, 4.36, 4.56, fz1, fz2)
	for bz: float in [-7.0, -5.2, -3.4, -1.6, 0.2, 6.4]:
		g.box_b("wood_dark", fx1, fx2, 4.12, 4.36, bz - 0.12, bz + 0.12)
	wainscot(g, fx1, fx2, fz1, fz2, fy + 0.022, 1.15, "wood_dark", "wood_dark", 0.06, 0.0, 1.55)
	# red lacquer columns along the walls
	for cx: float in [-12.6, -9.4, -6.2, 6.2, 9.4, 12.6]:
		g.cyl("cinnabar", 0.20, 0.22, 4.36 - fy, Vector3(cx, fy + 0.02, fz2 - 0.42), 14)
		g.cyl("cinnabar", 0.20, 0.22, 4.36 - fy, Vector3(cx, fy + 0.02, fz1 + 0.42), 14)
		g.box("gold_soft", Vector3(0.56, 0.20, 0.56), Vector3(cx, 4.16, fz2 - 0.42))
		g.box("gold_soft", Vector3(0.56, 0.20, 0.56), Vector3(cx, 4.16, fz1 + 0.42))
	# central altar table with ornaments + hall plaque wall
	table_rect(g, 0.0, fz1 + 1.1, fy + 0.022, 0.0, 3.4, 0.85, 0.98, "wood_dark", "cinnabar_dark", 0.08)
	g.box("gold_soft", Vector3(0.9, 0.36, 0.06), Vector3(0.0, fy + 1.32, fz1 + 0.92))
	g.cyl("gold", 0.16, 0.20, 0.42, Vector3(0.0, fy + 1.06, fz1 + 1.0), 14)
	for sx: float in [-1.0, 1.0]:
		g.cyl("cinnabar_dark", 0.09, 0.12, 0.40, Vector3(sx * 1.1, fy + 1.06, fz1 + 1.05), 10)
		g.sphere("gold", 0.14, Vector3(sx * 1.1, fy + 1.52, fz1 + 1.05), 1.1, 10, 5)
	# traditional armchairs flanking the altar
	for sx: float in [-1.0, 1.0]:
		for k in range(2):
			var ax: float = sx * (1.6 + float(k) * 1.15)
			g.box("wood_dark", Vector3(0.86, 0.08, 0.70), Vector3(ax, fy + 0.52, fz1 + 1.75))
			g.box("wood_dark", Vector3(0.86, 0.62, 0.09), Vector3(ax, fy + 0.86, fz1 + 2.07))
			g.box("wood_dark", Vector3(0.06, 0.74, 0.70), Vector3(ax - 0.40, fy + 0.64, fz1 + 1.75))
			g.box("wood_dark", Vector3(0.06, 0.74, 0.70), Vector3(ax + 0.40, fy + 0.64, fz1 + 1.75))
		# tea tables
		table_rect(g, sx * 2.0, fz1 + 1.85, fy + 0.022, 0.0, 0.6, 0.5, 0.62, "wood_dark", "cinnabar_dark", 0.05)
	# lattice screens hung on the side walls
	for sx: float in [-1.0, 1.0]:
		for pz: float in [-4.6, -1.4, 6.0]:
			g.push_tr(Vector3(sx * 15.5, 1.75, pz), sx * PI * 0.5)
			g.box("cinnabar_dark", Vector3(1.9, 1.6, 0.06), Vector3(0.0, 0.8, 0.0))
			for i in range(5):
				g.box("wood_dark", Vector3(0.05, 1.5, 0.08), Vector3(-0.75 + float(i) * 0.375, 0.8, 0.02))
			for j in range(3):
				g.box("wood_dark", Vector3(1.8, 0.05, 0.08), Vector3(0.0, 0.25 + float(j) * 0.55, 0.02))
			g.pop()
	# hanging lanterns
	for lx: float in [-7.8, 0.0, 7.8]:
		g.cyl("gold_soft", 0.02, 0.02, 0.34, Vector3(lx, 4.02, 5.4), 6)
		g.sphere("lantern_red", 0.34, Vector3(lx, 3.72, 5.4), 1.18, 14, 7)
		g.cyl("gold_soft", 0.03, 0.06, 0.42, Vector3(lx, 3.24, 5.4), 6)
	# ---------- connecting stem hall ----------
	var sx1 := -4.0
	var sx2 := 4.0
	var sz1 := -4.0
	var sz2 := 4.0
	g.box_b("wood_floor_dark", sx1, sx2, fy - 0.02, fy + 0.022, sz1, sz2)
	g.box_b("wood_dark", sx1, sx2, 4.44, 4.62, sz1, sz2)
	for bz2: float in [-1.5, 1.0]:
		g.box_b("cinnabar_dark", sx1, sx2, 4.24, 4.44, bz2 - 0.10, bz2 + 0.10)
	wainscot(g, sx1, sx2, sz1, sz2, fy + 0.022, 1.10, "wood_dark", "wood_dark", 0.05, 0.0, 9.0)
	rug(g, -1.15, 1.15, -4.0, 4.0, fy + 0.022, "carpet_red")
	for sz: float in [-2.0, 2.0]:
		for sx: float in [-1.0, 1.0]:
			g.push_tr(Vector3(sx * 3.75, 1.70, sz), sx * -PI * 0.5)
			g.box("cinnabar_dark", Vector3(1.7, 1.5, 0.06), Vector3(0.0, 0.75, 0.0))
			for i in range(4):
				g.box("wood_dark", Vector3(0.05, 1.4, 0.08), Vector3(-0.60 + float(i) * 0.40, 0.75, 0.02))
			for j in range(3):
				g.box("wood_dark", Vector3(1.6, 0.05, 0.08), Vector3(0.0, 0.22 + float(j) * 0.52, 0.02))
			g.pop()
	for lz: float in [-2.0, 0.0, 2.0]:
		g.cyl("gold_soft", 0.02, 0.02, 0.30, Vector3(0.0, 4.10, lz), 6)
		g.sphere("lantern_red", 0.30, Vector3(0.0, 3.82, lz), 1.18, 14, 7)
		g.cyl("gold_soft", 0.03, 0.06, 0.38, Vector3(0.0, 3.38, lz), 6)
	# ---------- back hall (north bar) ----------
	var bx1 := -14.6
	var bx2 := 14.6
	var bz1 := -8.8
	var bz2 := -4.0
	g.box_b("wood_floor_dark", bx1, bx2, fy - 0.02, fy + 0.022, bz1, bz2)
	g.box_b("wood_dark", bx1, bx2, 4.42, 4.64, bz1, bz2)
	for bz3: float in [-8.2, -6.4, -4.6]:
		g.box_b("cinnabar_dark", bx1, bx2, 4.22, 4.42, bz3 - 0.11, bz3 + 0.11)
	wainscot(g, bx1, bx2, bz1, bz2, fy + 0.022, 1.15, "wood_dark", "wood_dark", 0.06, 0.0, 4.0)
	# long meeting table with chairs
	table_rect(g, 0.0, -6.4, fy + 0.022, 0.0, 8.4, 1.5, 0.78, "wood_dark", "cinnabar_dark", 0.07)
	for k in range(5):
		var cxp := -3.2 + float(k) * 1.6
		chair(g, cxp, -5.35, fy + 0.022, 0.0, "carpet_red", "wood_dark")
		chair(g, cxp, -7.45, fy + 0.022, PI, "carpet_red", "wood_dark")
	chair(g, -4.8, -6.4, fy + 0.022, PI * 0.5, "carpet_red", "wood_dark")
	chair(g, 4.8, -6.4, fy + 0.022, -PI * 0.5, "carpet_red", "wood_dark")
	for k in range(2):
		var tx2 := -1.8 + float(k) * 3.6
		g.cyl("gold_soft", 0.06, 0.09, 0.03, Vector3(tx2, fy + 0.82, -6.4), 10)
		g.cyl("gold", 0.10, 0.13, 0.28, Vector3(tx2, fy + 0.85, -6.4), 10)
		g.sphere("gold_soft", 0.09, Vector3(tx2, fy + 1.18, -6.4), 1.2, 10, 5)
	# display consoles along the side walls
	for sx: float in [-1.0, 1.0]:
		table_rect(g, sx * 12.6, -6.4, fy + 0.022, PI * 0.5, 3.0, 0.7, 0.92, "wood_dark", "cinnabar_dark", 0.07)
		for k in range(3):
			var pz3 := -6.4 - 1.0 + float(k) * 1.0
			g.cyl("floor_marble", 0.20, 0.24, 0.34, Vector3(sx * 12.6, fy + 0.95, pz3), 14)
			g.sphere("plaster_green", 0.17, Vector3(sx * 12.6, fy + 1.36, pz3), 0.9, 12, 6)
		for k in range(3):
			g.push_tr(Vector3(sx * 14.5, 1.7, -7.7 + float(k) * 1.3), sx * -PI * 0.5)
			g.box("cinnabar_dark", Vector3(1.15, 1.45, 0.06), Vector3(0.0, 0.72, 0.0))
			g.box("canvas_cream", Vector3(1.0, 1.26, 0.075), Vector3(0.0, 0.72, 0.01))
			g.pop()
	# courtyard: two stone planters with flowering shrubs
	for sx: float in [-1.0, 1.0]:
		var px3: float = sx * 10.2
		g.box_b("pale_stone", px3 - 1.1, px3 + 1.1, 0.45, 0.95, -0.75, 0.75)
		g.box_b("ink", px3 - 0.95, px3 + 0.95, 0.90, 0.97, -0.6, 0.6)
		g.blob("hedge", Vector3(px3, 1.35, 0.0), Vector3(0.95, 0.62, 0.62), 12, 6)
		for k in range(7):
			var fa := float(k) / 7.0 * TAU
			g.sphere("flower_red" if k % 2 == 0 else "flower_white", 0.085, Vector3(px3 + cos(fa) * 0.62, 1.52 + sin(fa * 2.0) * 0.08, sin(fa) * 0.42), 1.0, 8, 4)


# ============================================================ 主楼 · 中央大厅

static func hall_main(g: Geo, rng: RandomNumberGenerator) -> void:
	var x1 := -12.4
	var x2 := 12.4
	var z1 := -11.4
	var z2 := 9.4
	var fy := 1.5
	var cy := 6.4
	g.box_b("floor_marble", x1, x2, fy - 0.02, fy + 0.022, z1, z2)
	rug(g, -1.7, 1.7, -9.4, z2, fy + 0.022)
	g.box_b("plaster_white", x1, x2, cy, cy + 0.18, z1, z2)
	ceiling_trim(g, x1, x2, z1, z2, cy, "plaster_cream", 0.28, 0.4)
	# deep coffered ceiling beams
	for bz: float in [-8.2, -4.6, -1.0, 2.6, 6.2]:
		g.box_b("plaster_cream", x1, x2, cy - 0.46, cy, bz - 0.24, bz + 0.24)
		g.box_b("gold_soft", x1, x2, cy - 0.50, cy - 0.46, bz - 0.10, bz + 0.10)
	for bx: float in [-8.4, -4.2, 0.0, 4.2, 8.4]:
		g.box_b("plaster_cream", bx - 0.20, bx + 0.20, cy - 0.22, cy, z1, z2)
	# stone wainscot + pilasters on the side walls
	wainscot(g, x1, x2, z1, z2, fy + 0.022, 1.55, "plaster_cream", "cream_stone", 0.10, 0.0, 2.0)
	for sx: float in [-1.0, 1.0]:
		for pz: float in [-8.6, -4.8, -1.0, 2.8, 6.6]:
			g.box_b("cream_stone", sx * 12.3 if sx < 0.0 else 12.1, -12.1 if sx < 0.0 else 12.3, fy, cy - 0.4, pz - 0.48, pz + 0.48)
			g.box_b("gold_soft", sx * 12.22 if sx < 0.0 else 12.14, -12.14 if sx < 0.0 else 12.22, cy - 1.10, cy - 0.98, pz - 0.56, pz + 0.56)
			g.box("plaster_red", Vector3(0.06, 2.2, 1.6), Vector3(sx * 12.30, 4.0, pz + 1.9))
			sconce(g, sx * 12.28, 4.3, pz, sx * PI * 0.5)
	# four grand columns framing the central aisle
	for sx: float in [-1.0, 1.0]:
		for cz: float in [-2.6, 2.4]:
			column_sq(g, sx * 4.6, cz, fy + 0.022, cy - fy, 0.92, "floor_marble", "cream_stone", "gold_soft")
			g.box_b("plaster_cream", sx * 4.6 - 0.72, sx * 4.6 + 0.72, cy - 0.56, cy, cz - 0.72, cz + 0.72)
	# chandeliers
	chandelier(g, 0.0, 6.8, cy, 2.1, 1.35)
	for sx: float in [-1.0, 1.0]:
		chandelier(g, sx * 7.8, 1.0, cy, 1.8, 1.0)
		chandelier(g, sx * 7.8, -6.0, cy, 1.8, 1.0)
	# motto wall / backdrop at the rear of the lobby
	g.box_b("wood_dark", -4.6, 4.6, fy + 0.022, fy + 3.5, z1 + 0.05, z1 + 0.35)
	g.box_b("plaque_blue", -4.3, 4.3, fy + 0.3, fy + 3.2, z1 + 0.35, z1 + 0.42)
	g.box_b("gold_soft", -4.5, 4.5, fy + 3.5, fy + 3.62, z1 + 0.02, z1 + 0.44)
	g.box_b("gold_soft", -4.5, -4.36, fy + 0.3, fy + 3.62, z1 + 0.02, z1 + 0.44)
	g.box_b("gold_soft", 4.36, 4.5, fy + 0.3, fy + 3.62, z1 + 0.02, z1 + 0.44)
	# reception desk opposite the entrance
	counter(g, 1.4, 8.6, -8.3, -7.2, fy + 0.022, 1.10, "wood_dark", "cream_stone")
	g.box("gold_soft", Vector3(3.2, 0.06, 0.06), Vector3(5.0, fy + 1.08, -7.18))
	g.box("fixture_glow", Vector3(0.34, 0.28, 0.06), Vector3(3.2, fy + 1.30, -7.26))
	# school-history display boards along the side walls
	for sx: float in [-1.0, 1.0]:
		for pz2: float in [-6.6, -2.8, 1.0, 4.8]:
			screen_panel(g, sx * 12.32, pz2, 2.85, sx * PI * 0.5, 2.9, 1.9, "wood_dark", "canvas_cream")
	# benches & plants
	for sx: float in [-1.0, 1.0]:
		bench_soft(g, sx * 2.9, 7.6, fy + 0.022, PI, 2.2, "carpet_red")
		bench_soft(g, sx * 10.6, -0.2, fy + 0.022, -sx * PI * 0.5, 2.2, "carpet_red")
		plant(g, sx * 3.4, 8.6, fy + 0.022, 1.8)
		plant(g, sx * 11.0, 8.4, fy + 0.022, 1.6)
		plant(g, sx * 11.2, -9.8, fy + 0.022, 1.6)
		vitrine(g, sx * 9.9, 4.6, fy + 0.022, 0.0, 1.8, 0.8)
		vitrine(g, sx * 9.9, -5.0, fy + 0.022, 0.0, 1.8, 0.8)


# ============================================================ 紫荆学生公寓 · 宿舍大堂

static func hall_dorm(g: Geo, rng: RandomNumberGenerator, accent: String = "terracotta", idx: int = 0) -> void:
	var x1 := -10.6
	var x2 := 10.6
	var z1 := -6.1
	var z2 := 6.1
	var fy := 0.5
	var cy := 3.15
	g.box_b("floor_terrazzo", x1, x2, fy - 0.02, fy + 0.02, z1, z2)
	rug(g, -1.15, 1.15, -3.0, z2, fy + 0.02, "carpet_red")
	g.box_b("plaster_white", x1, x2, cy, cy + 0.16, z1, z2)
	ceiling_trim(g, x1, x2, z1, z2, cy, "plaster_cream", 0.16, 0.24)
	for px: float in [-5.2, 0.0, 5.2]:
		pendant(g, px, 1.9, cy, 0.75, 0.26)
		pendant(g, px, -2.4, cy, 0.75, 0.26)
	wainscot(g, x1, x2, z1, z2, fy + 0.02, 1.10, accent, "cream_stone", 0.05, 0.0, 1.5)
	# back wall: lift doors + floor indicator
	for sx: float in [-1.0, 1.0]:
		g.box_b("bronze", sx * 1.5 - 0.62, sx * 1.5 + 0.62, fy + 0.02, fy + 2.25, z1 + 0.06, z1 + 0.14)
		g.box_b("gold_soft", sx * 1.5 - 0.62, sx * 1.5 + 0.62, fy + 2.25, fy + 2.34, z1 + 0.05, z1 + 0.16)
		g.box_b("gold_soft", sx * 1.5 - 0.02, sx * 1.5 + 0.02, fy + 0.3, fy + 2.0, z1 + 0.14, z1 + 0.155)
		g.box("fixture_glow", Vector3(0.16, 0.10, 0.03), Vector3(sx * 1.5 + 1.05, fy + 1.25, z1 + 0.16))
		g.box_b("cream_stone", sx * 1.5 - 0.82, sx * 1.5 + 0.82, fy + 0.02, fy + 2.62, z1 + 0.02, z1 + 0.10)
	g.box_b("plaque_blue", -0.9, 0.9, fy + 2.42, fy + 2.86, z1 + 0.06, z1 + 0.14)
	# notice boards + mailboxes on the walls
	for sx: float in [-1.0, 1.0]:
		for k in range(3):
			var bz: float = -4.0 + float(k) * 2.7
			g.push_tr(Vector3(sx * (x2 - 0.06) if sx > 0.0 else x1 + 0.06, 1.55, bz), -sx * PI * 0.5)
			g.box("wood_dark", Vector3(1.9, 1.15, 0.05), Vector3.ZERO)
			g.box("canvas_cream", Vector3(1.76, 1.0, 0.065), Vector3(0.0, 0.0, 0.01))
			for j in range(3):
				g.box("book_red" if j % 2 == 0 else "book_blue", Vector3(0.36, 0.30, 0.075), Vector3(-0.55 + float(j) * 0.55, 0.22 - float(j % 2) * 0.06, 0.01), 0.0, 0.0, rng.randf_range(-0.05, 0.05))
			g.pop()
	# mailboxes near the door
	for sx: float in [-1.0, 1.0]:
		for r in range(3):
			for c in range(4):
				var mx: float = sx * (6.2 + float(c) * 0.42)
				g.box("bronze", Vector3(0.38, 0.28, 0.12), Vector3(mx, fy + 1.15 + float(r) * 0.32, 5.86))
				g.box("gold_soft", Vector3(0.16, 0.03, 0.03), Vector3(mx, fy + 1.24 + float(r) * 0.32, 5.80))
	# reception / duty desk
	counter(g, -8.6, -4.6, -4.2, -3.4, fy + 0.02, 1.06, accent, "cream_stone")
	g.box("wood_dark", Vector3(0.55, 0.09, 0.55), Vector3(-7.4, fy + 1.12, -3.85))
	g.box("fixture_glow", Vector3(0.32, 0.03, 0.22), Vector3(-7.4, fy + 1.19, -3.85), 0.3, 0.0, 0.0)
	chair(g, -7.4, -4.7, fy + 0.02, 0.0, "carpet_red", "wood_dark")
	# stairs going up on the right (decorative, lead to the upper floors)
	for k in range(9):
		g.box_b("cream_stone", 4.6, 8.4, fy + 0.02 + float(k) * 0.18, fy + 0.02 + float(k) * 0.18 + 0.18, 1.6 + float(k) * 0.30 - 1.2, 1.6 + float(k) * 0.30 - 0.9)
		if k % 2 == 0:
			g.box("gold_soft", Vector3(0.05, 1.0, 0.05), Vector3(8.3, fy + 0.5 + float(k) * 0.18, 1.6 + float(k) * 0.30 - 1.05))
	g.box_b("wood_dark", 8.25, 8.38, fy + 0.02 + 1.01, fy + 0.02 + 1.12, -0.1, 1.75)
	g.box_b("cream_stone", 4.5, 8.5, fy + 0.02 + 8 * 0.18, fy + 0.02 + 8 * 0.18 + 0.2, -0.6, 1.2)
	# lounge corner: sofa + coffee table + plants
	bench_soft(g, 7.2, -4.6, fy + 0.02, 0.0, 2.1, "carpet_blue")
	table_rect(g, 7.2, -3.3, fy + 0.02, 0.0, 1.1, 0.6, 0.44, "wood_mid", "metal_lamp", 0.05)
	plant(g, 4.2, -5.4, fy + 0.02, 1.35)
	plant(g, 9.8, -5.4, fy + 0.02, 1.3)
	plant(g, -2.4, 5.5, fy + 0.02, 1.3)
	plant(g, 2.4, 5.5, fy + 0.02, 1.3)
	# parcel lockers along the left wall
	for k in range(4):
		g.box("cream_stone", Vector3(0.52, 1.9, 0.95), Vector3(x1 + 0.36, fy + 0.97, 2.4 + float(k) * 0.98))
		g.box("plaque_blue", Vector3(0.03, 0.22, 0.22), Vector3(x1 + 0.63, fy + 1.38, 2.4 + float(k) * 0.98))


# ============================================================ 紫荆园 · 学生食堂

static func hall_dining(g: Geo, rng: RandomNumberGenerator) -> void:
	var x1 := -11.55
	var x2 := 11.55
	var z1 := -7.05
	var z2 := 7.05
	var fy := 0.5
	var cy := 4.0
	g.box_b("floor_terrazzo", x1, x2, fy - 0.02, fy + 0.022, z1, z2)
	g.box_b("plaster_white", x1, x2, cy, cy + 0.16, z1, z2)
	ceiling_trim(g, x1, x2, z1, z2, cy, "plaster_cream", 0.18, 0.28)
	for bz: float in [-4.6, -1.4, 1.8, 5.0]:
		g.box_b("plaster_cream", x1, x2, cy - 0.26, cy, bz - 0.15, bz + 0.15)
	wainscot(g, x1, x2, z1, z2, fy + 0.022, 1.25, "terracotta", "cream_stone", 0.06, 0.0, 1.85)
	# ---- serving counters along the back wall ----
	var stalls: Array = [["面食", -9.4, -5.2], ["米饭套餐", -4.8, -1.2], ["风味小炒", -0.8, 3.0], ["汤粥饮品", 3.4, 7.2], ["水果点心", 7.6, 10.6]]
	for st in stalls:
		var sx1: float = st[1]
		var sx2: float = st[2]
		# back wall cabinet with warm menu light box
		g.box_b("cream_stone", sx1, sx2, fy + 0.022, fy + 2.55, z1 + 0.02, z1 + 0.62)
		g.box_b("wood_mid", sx1, sx2, fy + 2.55, fy + 2.72, z1 + 0.02, z1 + 0.72)
		g.box_b("fixture_glow", sx1 + 0.25, sx2 - 0.25, fy + 1.75, fy + 2.45, z1 + 0.62, z1 + 0.66)
		g.box_b("plaque_blue", sx1 + 0.25, sx2 - 0.25, fy + 1.95, fy + 2.30, z1 + 0.66, z1 + 0.70)
		for k in range(3):
			g.box_b("wood_dark", sx1 + 0.2, sx2 - 0.2, fy + 1.70, fy + 1.74, z1 + 0.62, z1 + 0.68)
		# glass sneeze guard on the counter
		counter(g, sx1 + 0.1, sx2 - 0.1, z1 + 1.85, z1 + 2.55, fy + 0.022, 0.98, "cream_stone", "gold_soft")
		g.box_b("glass_cool", sx1 + 0.12, sx2 - 0.12, fy + 1.0, fy + 1.55, z1 + 2.36, z1 + 2.40)
		g.box_b("metal_lamp", sx1 + 0.1, sx2 - 0.1, fy + 1.55, fy + 1.60, z1 + 1.85, z1 + 1.93)
		# trays and warmers on the counter
		for k in range(4):
			var px: float = sx1 + 0.7 + float(k) * ((sx2 - sx1 - 1.2) / 3.0)
			g.box("metal_lamp", Vector3(0.72, 0.10, 0.42), Vector3(px, fy + 1.04, z1 + 2.16))
			g.box("wood_mid", Vector3(0.76, 0.02, 0.46), Vector3(px, fy + 1.10, z1 + 2.16))
	# tray return & condiment station
	counter(g, 8.4, 11.0, 4.6, 5.4, fy + 0.022, 0.95, "metal_lamp", "gold_soft")
	for k in range(3):
		g.box("cream_stone", Vector3(0.6, 0.34, 0.42), Vector3(9.5, fy + 1.14, 4.75 + float(k) * 0.0), 0.0, 0.0, 0.0)
	g.box("carpet_red", Vector3(0.7, 0.34, 0.42), Vector3(8.9, fy + 1.14, 4.9))
	# ---- dining tables ----
	var table_pos: Array = []
	for tz: float in [-1.4, 1.6, 4.6]:
		for tx: float in [-8.2, -4.9, -1.6, 1.7, 5.0, 8.3]:
			table_pos.append([tx, tz])
	for tp: Array in table_pos:
		var tx2: float = tp[0]
		var tz2: float = tp[1]
		table_round(g, tx2, tz2, fy + 0.022, 0.70, 0.74, "wood_mid", "metal_lamp")
		for k in range(4):
			var sa := PI * 0.25 + float(k) * PI * 0.5
			stool(g, tx2 + cos(sa) * 0.98, tz2 + sin(sa) * 0.98, fy + 0.022, "cinnabar_dark" if k % 2 == 0 else "wood_mid")
		# table caddy
		g.cyl("cream_stone", 0.07, 0.08, 0.16, Vector3(tx2, fy + 0.96, tz2), 10)
		g.cyl("gold_soft", 0.05, 0.06, 0.14, Vector3(tx2 + 0.2, fy + 0.96, tz2 + 0.1), 8)
		# pendant over every pair table row
	for px2: float in [-8.2, -4.9, -1.6, 1.7, 5.0, 8.3]:
		for pz2: float in [-1.4, 1.6, 4.6]:
			pendant(g, px2, pz2, cy, 1.05, 0.34)
	# queue line posts at the serving counters
	for qx: float in [-8.4, -3.6, 0.6, 4.2, 8.2]:
		g.cyl("gold_soft", 0.035, 0.05, 0.95, Vector3(qx, fy + 0.022, z1 + 3.2), 10)
		g.sphere("gold", 0.07, Vector3(qx, fy + 1.0, z1 + 3.2), 1.0, 10, 5)
	for qx2: float in [-6.0, -1.5, 2.4, 6.2]:
		g.cyl("gold_soft", 0.035, 0.05, 0.95, Vector3(qx2, fy + 0.022, z1 + 3.2), 10)
		g.sphere("gold", 0.07, Vector3(qx2, fy + 1.0, z1 + 3.2), 1.0, 10, 5)
	# plants & menu boards near the entrance
	plant(g, -2.6, 6.3, fy + 0.022, 1.35)
	plant(g, 2.6, 6.3, fy + 0.022, 1.35)
	for sx: float in [-1.0, 1.0]:
		screen_panel(g, sx * 2.9, 6.72, 1.5, PI, 1.6, 1.1, "wood_dark", "plaque_blue")
