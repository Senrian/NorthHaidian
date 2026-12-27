class_name Geo
extends RefCounted
## Lightweight geometry batcher: accumulates primitives into a few merged surfaces
## (one per material) so each building renders in a handful of draw calls.

var mats: Dictionary
var tools: Dictionary = {}
var stack: Array[Transform3D] = [Transform3D.IDENTITY]
var cache: Dictionary = {}


func _init(material_dict: Dictionary) -> void:
	mats = material_dict


func _cur() -> Transform3D:
	return stack[stack.size() - 1]


func push(xf: Transform3D) -> void:
	stack.append(_cur() * xf)


func push_tr(pos: Vector3, ry: float = 0.0, rx: float = 0.0, rz: float = 0.0) -> void:
	push(Transform3D(Basis.from_euler(Vector3(rx, ry, rz)), pos))


func pop() -> void:
	stack.pop_back()


func _tool(key: String) -> SurfaceTool:
	if not tools.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[key] = st
	return tools[key]


func _m(mat_name: String) -> String:
	assert(mats.has(mat_name), "Geo: unknown material '%s'" % mat_name)
	return mat_name


class BatchSource extends Mesh:
	# SurfaceTool.append_from() normally asks RenderingServer for the same
	# vertex data on every repeat. This read-only view is never rendered.
	static var cube: Array = []
	var data: Array
	var extent: AABB
	var material: Material
	var format: int

	func _init(shape: PrimitiveMesh) -> void:
		if shape is BoxMesh:
			# Geo builds unsubdivided boxes with the same face layout. Only the
			# vertex positions depend on size. Do not scale the tangent basis.
			if cube.is_empty(): cube = BoxMesh.new().get_mesh_arrays()
			data = cube.duplicate()
			var size: Vector3 = shape.size
			var corners: PackedVector3Array = cube[Mesh.ARRAY_VERTEX]
			data[Mesh.ARRAY_VERTEX] = Transform3D(Basis.from_scale(size), Vector3.ZERO) * corners
			extent = AABB(size * -.5, size)
		else:
			data = shape.get_mesh_arrays()
			extent = shape.get_aabb()
		material = shape.material
		for i in data.size():
			if data[i] != null: format |= 1 << i

	func _get_surface_count() -> int: return 1
	func _surface_get_array_len(_i: int) -> int: return data[Mesh.ARRAY_VERTEX].size()
	func _surface_get_array_index_len(_i: int) -> int: return data[Mesh.ARRAY_INDEX].size()
	func _surface_get_arrays(_i: int) -> Array: return data
	func _surface_get_blend_shape_arrays(_i: int) -> Array[Array]: return []
	func _surface_get_lods(_i: int) -> Dictionary: return {}
	func _surface_get_format(_i: int) -> int: return format
	func _surface_get_primitive_type(_i: int) -> int: return Mesh.PRIMITIVE_TRIANGLES
	func _surface_set_material(_i: int, value: Material) -> void: material = value
	func _surface_get_material(_i: int) -> Material: return material
	func _get_blend_shape_count() -> int: return 0
	func _get_blend_shape_name(_i: int) -> StringName: return &""
	func _set_blend_shape_name(_i: int, _n: StringName) -> void: pass
	func _get_aabb() -> AABB: return extent


func _append(mat_name: String, mesh_key: String, mesh: Mesh, local: Transform3D) -> void:
	# Cache only primitives constructed by Geo. A caller's mesh can change
	# between uses, so append_mesh always reads that surface when submitted.
	if mesh_key != "custom" and mesh is PrimitiveMesh:
		if not cache.has(mesh):
			cache[mesh] = BatchSource.new(mesh)
		mesh = cache[mesh]
	_tool(_m(mat_name)).append_from(mesh, 0, _cur() * local)


# ---------------------------------------------------------------- primitives

func box(mat: String, size: Vector3, pos: Vector3, ry: float = 0.0, rx: float = 0.0, rz: float = 0.0) -> void:
	var key := "box_%.3f_%.3f_%.3f" % [size.x, size.y, size.z]
	var mesh: BoxMesh
	if cache.has(key):
		mesh = cache[key]
	else:
		mesh = BoxMesh.new()
		mesh.size = size
		cache[key] = mesh
	_append(mat, key, mesh, Transform3D(Basis.from_euler(Vector3(rx, ry, rz)), pos))


func box_b(mat: String, x1: float, x2: float, y1: float, y2: float, z1: float, z2: float) -> void:
	box(mat, Vector3(absf(x2 - x1), absf(y2 - y1), absf(z2 - z1)), Vector3((x1 + x2) * 0.5, (y1 + y2) * 0.5, (z1 + z2) * 0.5))


func box_m(mat: String, size: Vector3, center: Vector3, basis: Basis) -> void:
	var key := "box_%.3f_%.3f_%.3f" % [size.x, size.y, size.z]
	var mesh: BoxMesh
	if cache.has(key):
		mesh = cache[key]
	else:
		mesh = BoxMesh.new()
		mesh.size = size
		cache[key] = mesh
	_append(mat, key, mesh, Transform3D(basis, center))


func cyl(mat: String, r_top: float, r_bot: float, height: float, base_pos: Vector3, segs: int = 16, ry: float = 0.0, rx: float = 0.0, rz: float = 0.0) -> void:
	var key := "cyl_%.3f_%.3f_%.3f_%d" % [r_top, r_bot, height, segs]
	var mesh: CylinderMesh
	if cache.has(key):
		mesh = cache[key]
	else:
		mesh = CylinderMesh.new()
		mesh.top_radius = r_top
		mesh.bottom_radius = r_bot
		mesh.height = height
		mesh.radial_segments = segs
		mesh.rings = 1
		cache[key] = mesh
	var c := base_pos + Vector3(0.0, height * 0.5, 0.0)
	_append(mat, key, mesh, Transform3D(Basis.from_euler(Vector3(rx, ry, rz)), c))


func cyl_between(mat: String, a: Vector3, b: Vector3, radius: float, segs: int = 8) -> void:
	var key := "unitcyl_%d" % segs
	var mesh: CylinderMesh
	if cache.has(key):
		mesh = cache[key]
	else:
		mesh = CylinderMesh.new()
		mesh.top_radius = 1.0
		mesh.bottom_radius = 1.0
		mesh.height = 1.0
		mesh.radial_segments = segs
		mesh.rings = 1
		cache[key] = mesh
	var d := b - a
	var length := d.length()
	if length < 0.0001:
		return
	var q := Quaternion(Vector3.UP, d.normalized())
	var basis := Basis(q) * Basis.from_scale(Vector3(radius, length, radius))
	_append(mat, key, mesh, Transform3D(basis, (a + b) * 0.5))


func sphere(mat: String, radius: float, center: Vector3, hscale: float = 1.0, segs: int = 16, rings: int = 8) -> void:
	var key := "sph_%.3f_%.3f_%d_%d" % [radius, hscale, segs, rings]
	var mesh: SphereMesh
	if cache.has(key):
		mesh = cache[key]
	else:
		mesh = SphereMesh.new()
		mesh.radius = radius
		mesh.height = radius * 2.0 * hscale
		mesh.radial_segments = segs
		mesh.rings = rings
		cache[key] = mesh
	_append(mat, key, mesh, Transform3D(Basis.IDENTITY, center))


func prism(mat: String, size: Vector3, base_center: Vector3, ry: float = 0.0, left_to_right: float = 0.5) -> void:
	var key := "prism_%.3f_%.3f_%.3f_%.2f" % [size.x, size.y, size.z, left_to_right]
	var mesh: PrismMesh
	if cache.has(key):
		mesh = cache[key]
	else:
		mesh = PrismMesh.new()
		mesh.size = size
		mesh.left_to_right = left_to_right
		cache[key] = mesh
	var c := base_center + Vector3(0.0, size.y * 0.5, 0.0)
	_append(mat, key, mesh, Transform3D(Basis.from_euler(Vector3(0.0, ry, 0.0)), c))


func blob(mat: String, center: Vector3, scale: Vector3, segs: int = 12, rings: int = 6) -> void:
	# Smooth ellipsoid built from a unit sphere, varied per cluster for organic canopies.
	var key := "blob_%d_%d" % [segs, rings]
	var mesh: SphereMesh
	if cache.has(key):
		mesh = cache[key]
	else:
		mesh = SphereMesh.new()
		mesh.radius = 1.0
		mesh.height = 2.0
		mesh.radial_segments = segs
		mesh.rings = rings
		cache[key] = mesh
	_append(mat, key, mesh, Transform3D(Basis.from_scale(scale), center))


func disc(mat: String, c: Vector2, radii: Vector2, top_y: float, thickness: float = 0.08, segs: int = 64) -> void:
	# Flat elliptical slab (unit cylinder scaled in X/Z), top surface at top_y.
	var key := "unitdisc_%d" % segs
	var mesh: CylinderMesh
	if cache.has(key):
		mesh = cache[key]
	else:
		mesh = CylinderMesh.new()
		mesh.top_radius = 1.0
		mesh.bottom_radius = 1.0
		mesh.height = 1.0
		mesh.radial_segments = segs
		mesh.rings = 1
		cache[key] = mesh
	var basis := Basis.from_scale(Vector3(radii.x, thickness, radii.y))
	_append(mat, key, mesh, Transform3D(basis, Vector3(c.x, top_y - thickness * 0.5, c.y)))


func ellipse_ring(mat: String, c: Vector2, outer: Vector2, inner: Vector2, top_y: float, segs: int = 72) -> void:
	# Flat elliptical annulus facing up, built from raw triangles so that the
	# winding is explicit (viewed from above, the visible side is clockwise).
	var n_seg := maxi(segs, 3)
	for i in range(n_seg):
		var a0 := float(i) / float(n_seg) * TAU
		var a1 := float(i + 1) / float(n_seg) * TAU
		var in0 := Vector3(c.x + cos(a0) * inner.x, top_y, c.y + sin(a0) * inner.y)
		var out0 := Vector3(c.x + cos(a0) * outer.x, top_y, c.y + sin(a0) * outer.y)
		var in1 := Vector3(c.x + cos(a1) * inner.x, top_y, c.y + sin(a1) * inner.y)
		var out1 := Vector3(c.x + cos(a1) * outer.x, top_y, c.y + sin(a1) * outer.y)
		tri(mat, in0, out0, out1)
		tri(mat, in0, out1, in1)


func torus(mat: String, major_r: float, tube: float, pos: Vector3, basis: Basis = Basis.IDENTITY, rings: int = 32, ring_segs: int = 8) -> void:
	var key := "torus_%.3f_%.3f_%d_%d" % [major_r, tube, rings, ring_segs]
	var mesh: TorusMesh
	if cache.has(key):
		mesh = cache[key]
	else:
		mesh = TorusMesh.new()
		mesh.inner_radius = major_r - tube
		mesh.outer_radius = major_r + tube
		mesh.rings = rings
		mesh.ring_segments = ring_segs
		cache[key] = mesh
	_append(mat, key, mesh, Transform3D(basis, pos))


# ---------------------------------------------------------------- walls & shells

func _panel_xy(mat: String, x1: float, x2: float, y1: float, y2: float, z1: float, z2: float, cut: Array) -> void:
	# Wall lying in the XY plane (thickness along Z); cut = [cx1, cx2, cy1, cy2] opens a doorway.
	if cut.is_empty():
		box_b(mat, x1, x2, y1, y2, z1, z2)
		return
	var cx1: float = cut[0]
	var cx2: float = cut[1]
	var cy1: float = cut[2]
	var cy2: float = cut[3]
	if cx1 > x1:
		box_b(mat, x1, cx1, y1, y2, z1, z2)
	if cx2 < x2:
		box_b(mat, cx2, x2, y1, y2, z1, z2)
	if cy2 < y2:
		box_b(mat, maxf(cx1, x1), minf(cx2, x2), cy2, y2, z1, z2)
	if cy1 > y1:
		box_b(mat, maxf(cx1, x1), minf(cx2, x2), y1, cy1, z1, z2)


func _panel_zy(mat: String, z1: float, z2: float, y1: float, y2: float, x1: float, x2: float, cut: Array) -> void:
	# Wall lying in the ZY plane (thickness along X); cut = [cz1, cz2, cy1, cy2].
	if cut.is_empty():
		box_b(mat, x1, x2, y1, y2, z1, z2)
		return
	var cz1: float = cut[0]
	var cz2: float = cut[1]
	var cy1: float = cut[2]
	var cy2: float = cut[3]
	if cz1 > z1:
		box_b(mat, x1, x2, y1, y2, z1, cz1)
	if cz2 < z2:
		box_b(mat, x1, x2, y1, y2, cz2, z2)
	if cy2 < y2:
		box_b(mat, x1, x2, cy2, y2, maxf(cz1, z1), minf(cz2, z2))
	if cy1 > y1:
		box_b(mat, x1, x2, y1, cy1, maxf(cz1, z1), minf(cz2, z2))


func hollow_box(mat: String, liner: String, x1: float, x2: float, y1: float, y2: float, z1: float, z2: float, th: float = 0.45, front_cut: Array = [], back_cut: Array = [], left_cut: Array = [], right_cut: Array = []) -> void:
	# A solid-walled building shell of thickness `th`: outer faces keep `mat`,
	# inner faces (facing into the room) show `liner`. Openings are rectangular.
	var mz := th * 0.5
	# front (+z) wall
	_panel_xy(mat, x1, x2, y1, y2, z2 - mz, z2, front_cut)
	_panel_xy(liner, x1, x2, y1, y2, z2 - th, z2 - mz, front_cut)
	# back (-z) wall
	_panel_xy(mat, x1, x2, y1, y2, z1, z1 + mz, back_cut)
	_panel_xy(liner, x1, x2, y1, y2, z1 + mz, z1 + th, back_cut)
	# left (-x) wall
	_panel_zy(mat, z1 + th, z2 - th, y1, y2, x1, x1 + mz, left_cut)
	_panel_zy(liner, z1 + th, z2 - th, y1, y2, x1 + mz, x1 + th, left_cut)
	# right (+x) wall
	_panel_zy(mat, z1 + th, z2 - th, y1, y2, x2 - mz, x2, right_cut)
	_panel_zy(liner, z1 + th, z2 - th, y1, y2, x2 - th, x2 - mz, right_cut)
	# roof slab (ceiling seen from inside)
	box_b(mat, x1, x2, y2 - mz, y2, z1, z2)
	box_b(liner, x1, x2, y2 - th, y2 - mz, z1, z2)


func _raw_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2) -> void:
	# p0-p1-p2-p3 clockwise as seen from the visible side; n is the outward normal.
	var xf := _cur()
	var wn := (xf.basis * n).normalized()
	for k in range(6):
		var p: Vector3 = [p0, p1, p2, p0, p2, p3][k]
		var t: Vector2 = [uv0, uv1, uv2, uv0, uv2, uv3][k]
		st.set_normal(wn)
		st.set_uv(t)
		st.add_vertex(xf * p)


func _raw_quad_ds(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2) -> void:
	# double-sided quad (thin reveals of a doorway cut through a shell)
	_raw_quad(st, p0, p1, p2, p3, n, uv0, uv1, uv2, uv3)
	_raw_quad(st, p1, p0, p3, p2, -n, uv1, uv0, uv3, uv2)


func hollow_cyl(mat: String, liner: String, cx: float, cz: float, r_bot: float, r_top: float, r_in: float, y1: float, y2: float, gap_ang: float, gap_half: float, gap_y1: float, gap_y2: float, segs: int = 96) -> void:
	# Round building shell: outer radius tapers from r_bot (at y1) to r_top (at y2), inner face at r_in.
	# A doorway is cut through it at angle gap_ang (radians; 0 = +Z, positive toward +X) with
	# half-angle gap_half and height gap_y1..gap_y2; the wall stays closed above / below the opening.
	var st_out := _tool(_m(mat) + "|raw")
	var st_in := _tool(_m(liner) + "|raw")
	var r_ref := (r_bot + r_top) * 0.5
	var step := TAU / float(segs)
	var n_arc := int(round((TAU - 2.0 * gap_half) / step))
	var arc_start := gap_ang + gap_half
	var arc_span := TAU - 2.0 * gap_half
	for i in range(n_arc + 1):
		var a0: float
		var a1: float
		var clipped: bool = i >= n_arc
		if not clipped:
			a0 = arc_start + arc_span * float(i) / float(n_arc)
			a1 = arc_start + arc_span * float(i + 1) / float(n_arc)
		else:
			a0 = gap_ang - gap_half
			a1 = gap_ang + gap_half
		var am := (a0 + a1) * 0.5
		var spans: Array = []
		if not clipped:
			spans.append([y1, y2])
		else:
			if gap_y1 > y1 + 0.002:
				spans.append([y1, gap_y1])
			if gap_y2 < y2 - 0.002:
				spans.append([gap_y2, y2])
		for sp: Array in spans:
			var ya: float = sp[0]
			var yb: float = sp[1]
			var ra0: float = lerpf(r_bot, r_top, (ya - y1) / (y2 - y1))
			var rab: float = lerpf(r_bot, r_top, (yb - y1) / (y2 - y1))
			var n_out := Vector3(sin(am), 0.0, cos(am))
			# outer skin (faces outward)
			var o00 := Vector3(cx + sin(a0) * ra0, ya, cz + cos(a0) * ra0)
			var o10 := Vector3(cx + sin(a1) * ra0, ya, cz + cos(a1) * ra0)
			var o01 := Vector3(cx + sin(a0) * rab, yb, cz + cos(a0) * rab)
			var o11 := Vector3(cx + sin(a1) * rab, yb, cz + cos(a1) * rab)
			_raw_quad(st_out, o01, o11, o10, o00, n_out, Vector2(a0 * r_ref / 4.0, yb / 3.0), Vector2(a1 * r_ref / 4.0, yb / 3.0), Vector2(a1 * r_ref / 4.0, ya / 3.0), Vector2(a0 * r_ref / 4.0, ya / 3.0))
			# inner skin (faces the room)
			var i00 := Vector3(cx + sin(a0) * r_in, ya, cz + cos(a0) * r_in)
			var i10 := Vector3(cx + sin(a1) * r_in, ya, cz + cos(a1) * r_in)
			var i01 := Vector3(cx + sin(a0) * r_in, yb, cz + cos(a0) * r_in)
			var i11 := Vector3(cx + sin(a1) * r_in, yb, cz + cos(a1) * r_in)
			_raw_quad(st_in, i11, i01, i00, i10, -n_out, Vector2(a1 * r_in / 4.0, yb / 3.0), Vector2(a0 * r_in / 4.0, yb / 3.0), Vector2(a0 * r_in / 4.0, ya / 3.0), Vector2(a1 * r_in / 4.0, ya / 3.0))
	# doorway reveals: two jambs and the soffit above the opening (double-sided)
	var r_open: float = lerpf(r_bot, r_top, (gap_y2 - y1) / (y2 - y1))
	for sgn: float in [-1.0, 1.0]:
		var ae: float = gap_ang + sgn * gap_half
		var rad := Vector3(sin(ae), 0.0, cos(ae))
		var tvec := Vector3(cos(ae), 0.0, -sin(ae))
		var p_o_b := Vector3(cx, gap_y1, cz) + rad * r_open
		var p_o_t := Vector3(cx, gap_y2, cz) + rad * r_open
		var p_i_b := Vector3(cx, gap_y1, cz) + rad * r_in
		var p_i_t := Vector3(cx, gap_y2, cz) + rad * r_in
		if sgn > 0.0:
			_raw_quad_ds(st_out, p_o_t, p_o_b, p_i_b, p_i_t, tvec, Vector2(0.0, gap_y2 / 3.0), Vector2(0.0, gap_y1 / 3.0), Vector2(0.5, gap_y1 / 3.0), Vector2(0.5, gap_y2 / 3.0))
		else:
			_raw_quad_ds(st_out, p_i_t, p_i_b, p_o_b, p_o_t, -tvec, Vector2(0.0, gap_y2 / 3.0), Vector2(0.0, gap_y1 / 3.0), Vector2(0.5, gap_y1 / 3.0), Vector2(0.5, gap_y2 / 3.0))
	var a_s := gap_ang - gap_half
	var a_e := gap_ang + gap_half
	var nr := 5
	for k in range(nr):
		var t0 := float(k) / float(nr)
		var t1 := float(k + 1) / float(nr)
		var b0 := a_s + (a_e - a_s) * t0
		var b1 := a_s + (a_e - a_s) * t1
		var ro0 := Vector3(cx + sin(b0) * r_open, gap_y2, cz + cos(b0) * r_open)
		var ro1 := Vector3(cx + sin(b1) * r_open, gap_y2, cz + cos(b1) * r_open)
		var ri0 := Vector3(cx + sin(b0) * r_in, gap_y2, cz + cos(b0) * r_in)
		var ri1 := Vector3(cx + sin(b1) * r_in, gap_y2, cz + cos(b1) * r_in)
		_raw_quad_ds(st_out, ro0, ro1, ri1, ri0, Vector3(0.0, -1.0, 0.0), Vector2(0.0, 0.0), Vector2(0.3, 0.0), Vector2(0.3, 0.4), Vector2(0.0, 0.4))


# ---------------------------------------------------------------- raw geometry

func card(mat: String, center: Vector3, right: Vector3, up: Vector3, half_w: float, half_h: float, uv: Rect2 = Rect2(0.0, 0.0, 1.0, 1.0)) -> void:
	# Textured, UV-mapped quad used for foliage cards (alpha cut-out shaders).
	var xf := _cur()
	var nrm := (right.cross(up)).normalized()
	var w := xf.basis * nrm
	var st := _tool(_m(mat) + "|raw")
	var pts: Array = [Vector2(-1.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0), Vector2(1.0, -1.0), Vector2(-1.0, -1.0)]
	for q: Vector2 in pts:
		var p := center + right * (q.x * half_w) + up * (q.y * half_h)
		var tuv := Vector2(uv.position.x + (q.x * 0.5 + 0.5) * uv.size.x, uv.position.y + (1.0 - q.y) * 0.5 * uv.size.y)
		st.set_normal(w)
		st.set_uv(tuv)
		st.add_vertex(xf * p)


func tri(mat: String, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Vertices are given clockwise as seen from the visible side.
	var xf := _cur()
	var wa := xf * a
	var wb := xf * b
	var wc := xf * c
	var n := (wc - wa).cross(wb - wa).normalized()
	var st := _tool(_m(mat) + "|raw")
	for p: Vector3 in [wa, wb, wc]:
		st.set_normal(n)
		st.set_uv(Vector2(p.x + p.z, p.y))
		st.add_vertex(p)


func quad(mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	# a-b-c-d clockwise as seen from the visible side.
	tri(mat, a, b, c)
	tri(mat, a, c, d)


func append_mesh(mat: String, mesh: Mesh, xf: Transform3D = Transform3D.IDENTITY) -> void:
	_append(mat, "custom", mesh, xf)


func grid_mesh(positions: Array, normals: Array, uvs: Array, indices: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(indices.size()):
		var k: int = indices[i]
		st.set_normal(normals[k])
		st.set_uv(uvs[k])
		st.add_vertex(positions[k])
	# Primitive meshes are indexed. Unindexed curves disappear when batched with them.
	st.index()
	return st.commit()


# ---------------------------------------------------------------- finish

func to_mesh() -> ArrayMesh:
	if tools.is_empty():
		return null
	var mesh := ArrayMesh.new()
	for key in tools.keys():
		var mat_name: String = key
		if mat_name.ends_with("|raw"):
			mat_name = mat_name.trim_suffix("|raw")
		var st: SurfaceTool = tools[key]
		st.commit(mesh)
		var idx := mesh.get_surface_count() - 1
		if idx >= 0:
			mesh.surface_set_material(idx, mats[mat_name])
	tools.clear()
	return mesh


func commit(parent: Node, node_name: String, cast_shadow: bool = true) -> MeshInstance3D:
	var mesh := to_mesh()
	if mesh == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	if not cast_shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	parent.add_child(mi)
	return mi
