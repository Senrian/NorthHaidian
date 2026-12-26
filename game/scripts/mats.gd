class_name Mats
extends RefCounted
## All materials, fonts and procedural textures used by the campus.

var d: Dictionary = {}
var fonts: Dictionary = {}
var tex: Dictionary = {}
var sky_material: ShaderMaterial
var water_material: ShaderMaterial
var grass_blade_material: ShaderMaterial

# emission energy at [下午, 黄昏, 夜晚]
const EMISSIVE_PROFILES := {
	"ptfe": [.035,.41,1.15],
	"glass_warm": [0.10, 0.85, 2.7],
	"glass_soft": [0.04, 0.55, 1.7],
	"glass_cool": [0.06, 0.25, 0.55],
	"lamp_glass": [0.15, 2.6, 5.6],
	"lantern_red": [0.20, 1.7, 3.4],
	"star_red": [0.08, 0.35, 1.2],
	"fixture_glow": [0.80, 1.70, 2.60],
}


func _init(from_bake:=false) -> void:
	_load_fonts()
	if from_bake:return
	_make_textures()
	_make_materials()
	_surfaces()


# ------------------------------------------------------------------ fonts

static func text_face(base: Font, weight:int) -> FontVariation:
	var fv := FontVariation.new()
	fv.base_font = base
	fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return fv

func _load_fonts() -> void:
	var serif: Font = load("res://assets/fonts/NotoSerifSC-VF.ttf")
	var sans: Font = load("res://assets/fonts/NotoSansSC-VF.ttf")
	fonts["serif"] = text_face(serif,450)
	fonts["serif_bold"] = text_face(serif,650)
	fonts["title"] = text_face(serif,740)
	fonts["sans"] = text_face(sans,420)
	fonts["sans_medium"] = text_face(sans,500)
	fonts["sans_bold"] = text_face(sans,630)

# ------------------------------------------------------------------ textures

func _hash(x: float, y: float, seed: float = 0.0) -> float:
	var n := sin(x * 127.1 + y * 311.7 + seed * 74.7) * 43758.5453
	return n - floor(n)


func _noise_tex(key: String, stops: Array, freq: float, seed: int, size: int = 256, mow_stripes: float = 0.0) -> ImageTexture:
	if tex.has(key):
		return tex[key]
	var grad := Gradient.new()
	if stops.size() == 2:
		grad.offsets = PackedFloat32Array([0.0, 1.0])
		grad.colors = PackedColorArray([stops[0], stops[1]])
	else:
		grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		grad.colors = PackedColorArray([stops[0], stops[1], stops[2]])
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = freq
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.5
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		for x in range(size):
			var n := noise.get_noise_2d(float(x), float(y))
			var t := clampf(n * 0.62 + 0.5, 0.0, 1.0)
			t = clampf((t - 0.5) * 1.35 + 0.5, 0.0, 1.0)
			var c := grad.sample(t)
			if mow_stripes > 0.0:
				var s := 1.0 + sin(float(y) / float(size) * TAU * 6.0) * mow_stripes
				c = Color(c.r * s, c.g * s, c.b * s)
			var grain := (_hash(float(x), float(y), float(seed)) - 0.5) * 0.05
			img.set_pixel(x, y, Color(clampf(c.r + grain, 0.0, 1.0), clampf(c.g + grain, 0.0, 1.0), clampf(c.b + grain, 0.0, 1.0)))
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	tex[key] = t
	return t


func _brick_tex() -> ImageTexture:
	if tex.has("brick"):
		return tex["brick"]
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		var row := y / 32
		for x in range(size):
			var off := 32 if (row % 2) == 1 else 0
			var xx := (x + off) % size
			var col := xx / 64
			var fy := float(y % 32)
			var fx := float(xx % 64)
			var r := _hash(float(col), float(row), 1.3)
			var c: Color
			if fy < 2.0 or fx < 2.0:
				var m := 0.60 + (_hash(float(x), float(y), 5.0) - 0.5) * 0.08
				c = Color(m, m * 0.93, m * 0.84)
			else:
				var n := _hash(float(x) * 0.31, float(y) * 0.27, 2.0) - 0.5
				var base := Color(0.48, 0.215, 0.17).lerp(Color(0.64, 0.31, 0.24), r * 0.75 + 0.12)
				var v := 1.0 + n * 0.14 + sin(float(y) * 0.4 + r * 9.0) * 0.03
				c = Color(base.r * v, base.g * v, base.b * v)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	tex["brick"] = t
	return t


func _slab_tex(key: String, base_color: Color, joint_color: Color, cells: int, joint_px: int) -> ImageTexture:
	if tex.has(key):
		return tex[key]
	var size := 256
	var step := size / cells
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		for x in range(size):
			var cx := x / step
			var cy := y / step
			var jx := x % step
			var jy := y % step
			var r := _hash(float(cx), float(cy), 3.1)
			var n := _hash(float(x) * 0.23, float(y) * 0.29, 7.0) - 0.5
			# large scale weathering blotches so the paving does not look freshly printed
			var blot := (_pfbm(float(x) / float(size), float(y) / float(size), 2, 3, 4.4) - 0.5)
			var k := 1.0 + (r - 0.5) * 0.13 + n * 0.09 + blot * 0.20
			var c := Color(base_color.r * k, base_color.g * k, base_color.b * k, 1.0)
			if jx < joint_px or jy < joint_px:
				var jk := 1.0 + n * 0.10 + blot * 0.15
				c = Color(joint_color.r * jk, joint_color.g * jk, joint_color.b * jk, 1.0)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	tex[key] = t
	return t


# ------------------------------------------------------------------ natural (periodic) textures

func _pvnoise(x: float, y: float, period: int, seed: float) -> float:
	# Value noise on a lattice that wraps every `period` cells, so the resulting
	# texture tiles seamlessly in both directions.
	var xi := int(floor(x))
	var yi := int(floor(y))
	var fx := x - float(xi)
	var fy := y - float(yi)
	var ux := fx * fx * (3.0 - 2.0 * fx)
	var uy := fy * fy * (3.0 - 2.0 * fy)
	var x0 := posmod(xi, period)
	var x1 := posmod(xi + 1, period)
	var y0 := posmod(yi, period)
	var y1 := posmod(yi + 1, period)
	var a := _hash(float(x0), float(y0), seed)
	var b := _hash(float(x1), float(y0), seed)
	var c := _hash(float(x0), float(y1), seed)
	var d := _hash(float(x1), float(y1), seed)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uy)


func _pfbm(u: float, v: float, period: int, octaves: int, seed: float, gain: float = 0.5) -> float:
	var total := 0.0
	var amp := 1.0
	var norm := 0.0
	var p := period
	for o in range(octaves):
		total += _pvnoise(u * float(p), v * float(p), p, seed + float(o) * 13.7) * amp
		norm += amp
		amp *= gain
		p *= 2
	return total / norm


func _weather_tex() -> ImageTexture:
	# Soft stains and vertical run-off streaks for stone, plaster and painted walls.
	if tex.has("weather"):
		return tex["weather"]
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		var v := float(y) / float(size)
		for x in range(size):
			var u := float(x) / float(size)
			var blotch := _pfbm(u, v, 4, 4, 3.7)
			var streak := _pfbm(u * 3.0, v, 4, 3, 9.1)
			var t := clampf(0.52 + (blotch - 0.5) * 0.80 + (streak - 0.5) * 0.42, 0.0, 1.0)
			var c := Color(0.70, 0.68, 0.63).lerp(Color(1.0, 0.985, 0.95), t)
			var g := (_hash(float(x), float(y), 4.2) - 0.5) * 0.035
			img.set_pixel(x, y, Color(clampf(c.r + g, 0.0, 1.0), clampf(c.g + g, 0.0, 1.0), clampf(c.b + g, 0.0, 1.0)))
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	tex["weather"] = t
	return t


func _leaf_tex() -> ImageTexture:
	# Mottled light / shade clusters used on all foliage materials.
	if tex.has("leaf"):
		return tex["leaf"]
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		var v := float(y) / float(size)
		for x in range(size):
			var u := float(x) / float(size)
			var big := _pfbm(u, v, 4, 3, 5.3)
			var small := _pfbm(u, v, 16, 3, 8.9)
			var t := clampf(0.34 + (big - 0.5) * 0.95 + (small - 0.5) * 0.85, 0.0, 1.0)
			var c := Color(0.60, 0.64, 0.56).lerp(Color(1.0, 1.0, 0.93), t)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	tex["leaf"] = t
	return t


func _roof_tile_tex() -> ImageTexture:
	# Shaded rows of overlapping tiles (neutral grey, tinted by material colour).
	if tex.has("roof_tile"):
		return tex["roof_tile"]
	var size := 256
	var cols := 12
	var rows := 10
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		var fy := float(y) / float(size) * float(rows)
		var row := int(floor(fy))
		var ry := fy - float(row)
		for x in range(size):
			var fx := float(x) / float(size) * float(cols)
			var cx := fx + (0.5 if row % 2 == 1 else 0.0)
			var col := int(floor(cx))
			var rx := cx - float(col)
			var rnd := _hash(float(posmod(col, cols)), float(row % rows), 6.1)
			var edge := smoothstep(0.0, 0.20, rx) * smoothstep(0.0, 0.20, 1.0 - rx)
			var lip := smoothstep(0.78, 0.99, ry)
			var val := (0.74 + 0.20 * rnd) * (0.74 + 0.26 * edge) * (1.0 - 0.30 * lip) * (0.90 + 0.14 * (1.0 - ry))
			val += (_hash(float(x) * 0.5, float(y) * 0.5, 2.4) - 0.5) * 0.05
			val = clampf(val, 0.0, 1.0)
			img.set_pixel(x, y, Color(val, val, val))
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	tex["roof_tile"] = t
	return t


func _grass_tex(key: String, dark: Color, mid: Color, light: Color, stripes: float, seed: int, size: int = 256) -> ImageTexture:
	if tex.has(key):
		return tex[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		var v := float(y) / float(size)
		for x in range(size):
			var u := float(x) / float(size)
			var big := _pfbm(u, v, 3, 4, float(seed))
			var fine := _pfbm(u, v, 24, 2, float(seed) + 5.0)
			# keep the low-frequency variation subtle so tiling never shows as bands
			var t := clampf((big - 0.5) * 0.70 + 0.5 + (fine - 0.5) * 0.80, 0.0, 1.0)
			var c: Color
			if t < 0.5:
				c = dark.lerp(mid, t * 2.0)
			else:
				c = mid.lerp(light, (t - 0.5) * 2.0)
			if stripes > 0.0:
				var s := 1.0 + sin(v * TAU * 5.0) * stripes
				c = Color(c.r * s, c.g * s, c.b * s)
			var grain := (_hash(float(x), float(y), float(seed) + 1.7) - 0.5) * 0.06
			img.set_pixel(x, y, Color(clampf(c.r + grain, 0.0, 1.0), clampf(c.g + grain, 0.0, 1.0), clampf(c.b + grain, 0.0, 1.0)))
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	tex[key] = t
	return t


# ------------------------------------------------------------------ vegetation & interior textures

func _draw_leaf(img: Image, cx: float, cy: float, ang: float, length: float, width: float, shade: float, tint: Color) -> void:
	# Rasterise one pointed, slightly ribbed leaf into an RGBA image.
	var ca := cos(ang)
	var sa := sin(ang)
	var r := int(length * 0.55) + 2
	var x0 := maxi(int(cx) - r, 0)
	var x1 := mini(int(cx) + r, img.get_width() - 1)
	var y0 := maxi(int(cy) - r, 0)
	var y1 := mini(int(cy) + r, img.get_height() - 1)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var dx := float(x) - cx
			var dy := float(y) - cy
			var u := (dx * ca + dy * sa) / length
			if absf(u) > 1.0:
				continue
			var v := (-dx * sa + dy * ca) / width
			var wprof := pow(1.0 - u * u, 0.60)
			if absf(v) > wprof:
				continue
			var across := absf(v) / maxf(wprof, 0.001)
			var rib := 0.74 + 0.26 * across
			var vein := 0.93 + 0.07 * sin(u * 20.0 + across * 2.6)
			var sh := shade * rib * vein * (0.90 + 0.10 * (1.0 - u * u))
			img.set_pixel(x, y, Color(clampf(tint.r * sh, 0.0, 1.0), clampf(tint.g * sh, 0.0, 1.0), clampf(tint.b * sh, 0.0, 1.0), 1.0))


func _leaf_cluster_tex(key: String, seed: int, clusters: int, per_cluster: int, leaf_ratio: float) -> ImageTexture:
	# Transparent-edged spray of leaves used on canopy cards (tinted by material colour).
	if tex.has(key):
		return tex[key]
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.45, 0.55, 0.40, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for ci in range(clusters):
		var ac := TAU * float(ci) / float(clusters) + rng.randf_range(-0.35, 0.35)
		var dist := sqrt(rng.randf()) * 0.31 * float(size)
		var ccx := float(size) * 0.5 + cos(ac) * dist
		var ccy := float(size) * 0.5 + sin(ac) * dist
		for li in range(per_cluster):
			var a := rng.randf_range(0.0, TAU)
			var rr := sqrt(rng.randf()) * 0.145 * float(size)
			var lx := ccx + cos(a) * rr
			var ly := ccy + sin(a) * rr
			var la := a + rng.randf_range(-1.3, 1.3)
			var ll := rng.randf_range(0.075, 0.125) * float(size)
			var lw := ll * leaf_ratio * rng.randf_range(0.8, 1.2)
			var shade := rng.randf_range(0.62, 1.0)
			var tint := Color(0.93, 1.0, 0.86).lerp(Color(1.0, 0.96, 0.80), rng.randf())
			_draw_leaf(img, lx, ly, la, ll, lw, shade, tint)
	# crisp alpha for alpha-scissor sampling
	for y in range(size):
		for x in range(size):
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				c.a = 1.0
				img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	tex[key] = t
	return t


func _grass_blade_tex() -> ImageTexture:
	# A tuft of blades fanning up from the bottom centre, RGBA with alpha.
	if tex.has("grassblade"):
		return tex["grassblade"]
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.30, 0.42, 0.22, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in range(96):
		var bx := float(size) * 0.5 + rng.randf_range(-0.12, 0.12) * float(size)
		var ang := -PI * 0.5 + rng.randf_range(-0.55, 0.55)
		var ll := rng.randf_range(0.30, 0.84) * float(size) * (1.0 - absf(ang + PI * 0.5) * 0.32)
		var lw := rng.randf_range(0.006, 0.011) * float(size)
		var shade := rng.randf_range(0.68, 1.05)
		var dry := rng.randf()
		var tint := Color(0.56, 0.84, 0.44).lerp(Color(0.90, 0.90, 0.52), dry * dry * 0.45)
		if i % 11 == 0:
			tint = Color(0.88, 0.86, 0.50)
		# blades grow from below the edge so the root stays hidden in the ground
		var cy := float(size) + ll * .052
		_draw_leaf(img, bx, cy, ang, ll, lw, shade, tint)
	for y in range(size):
		for x in range(size):
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				c.a = 1.0
				img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	tex["grassblade"] = t
	return t


func _plank_tex() -> ImageTexture:
	# Staggered timber floorboards (neutral brown, tinted by material colour).
	if tex.has("plank"):
		return tex["plank"]
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		var row := y / 32
		var fy := float(y % 32)
		for x in range(size):
			var off := 96 if (row % 3) == 1 else (160 if (row % 3) == 2 else 0)
			var xx := (x + off) % size
			var col := xx / 128
			var fx := float(xx % 128)
			var rnd := _hash(float(col), float(row), 9.3)
			var grain := sin(fy * 0.9 + rnd * 18.0 + sin(fx * 0.06 + rnd * 9.0) * 2.2) * 0.5 + 0.5
			var streak := _pfbm(float(xx) / 128.0 * 1.0, float(y % 32) / 32.0, 8, 2, 3.3)
			var v := 0.78 + rnd * 0.20 + (grain - 0.5) * 0.10 + (streak - 0.5) * 0.16
			var c := Color(0.40 * v, 0.255 * v, 0.155 * v)
			if fy < 1.5 or fx < 1.5:
				c = Color(0.055, 0.040, 0.030)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	tex["plank"] = t
	return t


func _terrazzo_tex() -> ImageTexture:
	# Speckled polished terrazzo for lobbies and canteens.
	if tex.has("terrazzo"):
		return tex["terrazzo"]
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		for x in range(size):
			var u := float(x) / float(size)
			var v := float(y) / float(size)
			var cloud := _pfbm(u, v, 3, 3, 6.7)
			var k := 0.90 + (cloud - 0.5) * 0.16
			var c := Color(0.70 * k, 0.685 * k, 0.63 * k)
			var chip := _hash(float(x) * 0.83, float(y) * 0.77, 12.1)
			if chip > 0.88:
				var ck := 0.55 + (chip - 0.88) * 8.0
				c = c.lerp(Color(0.42, 0.40, 0.36), clampf(ck, 0.0, 0.8))
			elif chip < 0.10:
				c = c.lerp(Color(0.86, 0.84, 0.79), 0.55)
			# 2 m grid joints
			if (x % 128) < 2 or (y % 128) < 2:
				c = c * 0.72
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	tex["terrazzo"] = t
	return t


func _marble_tex() -> ImageTexture:
	# Warm veined marble for grand lobbies.
	if tex.has("marble"):
		return tex["marble"]
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		var v := float(y) / float(size)
		for x in range(size):
			var u := float(x) / float(size)
			var base := _pfbm(u, v, 2, 3, 2.9)
			var warp := _pfbm(u, v, 4, 3, 8.2)
			var vein := absf(sin((u * 2.2 + v * 1.3 + warp * 1.6) * 6.28318))
			vein = pow(vein, 0.30)
			var k := 0.86 + (base - 0.5) * 0.18
			var c := Color(0.80 * k, 0.775 * k, 0.72 * k)
			c = c.lerp(Color(0.58, 0.54, 0.50), (1.0 - vein) * 0.55)
			# checker of 1 m slabs with thin joints
			var cx := x / 128
			var cy := y / 128
			if ((cx + cy) % 2) == 1:
				c = c * 0.955
			if (x % 128) < 2 or (y % 128) < 2:
				c = c * 0.66
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	tex["marble"] = t
	return t


func _make_textures() -> void:
	# natural lawn & sports turf (no repeating mowing bands)
	_grass_tex("grass", Color(0.150, 0.235, 0.105), Color(0.240, 0.345, 0.145), Color(0.365, 0.425, 0.205), 0.0, 71, 512)
	_grass_tex("field", Color(0.125, 0.285, 0.125), Color(0.205, 0.385, 0.175), Color(0.285, 0.45, 0.215), 0.022, 73, 256)
	_grass_blade_tex()
	_leaf_cluster_tex("leafspray", 90210, 6, 17, 0.34)
	_leaf_cluster_tex("needles", 55117, 9, 26, 0.10)
	_plank_tex()
	_terrazzo_tex()
	_marble_tex()
	# asphalt, running track, terracotta, limestone, bark, rock
	_noise_tex("asphalt", [Color(0.20, 0.21, 0.23), Color(0.27, 0.28, 0.30), Color(0.34, 0.35, 0.37)], 0.12, 31, 192)
	_noise_tex("track", [Color(0.46, 0.185, 0.145), Color(0.58, 0.25, 0.19), Color(0.66, 0.31, 0.23)], 0.09, 33, 192)
	_noise_tex("terracotta", [Color(0.56, 0.28, 0.20), Color(0.65, 0.34, 0.245), Color(0.72, 0.40, 0.285)], 0.055, 41, 192)
	_noise_tex("main_stone", [Color(0.62, 0.555, 0.445), Color(0.71, 0.645, 0.53), Color(0.78, 0.72, 0.61)], 0.035, 43, 192)
	_noise_tex("bark", [Color(0.20, 0.16, 0.12), Color(0.29, 0.23, 0.18), Color(0.37, 0.30, 0.23)], 0.10, 47, 128)
	_noise_tex("rock", [Color(0.37, 0.39, 0.38), Color(0.48, 0.50, 0.48), Color(0.59, 0.60, 0.57)], 0.07, 53, 128)
	_noise_tex("sand", [Color(0.66, 0.58, 0.43), Color(0.75, 0.67, 0.52), Color(0.82, 0.75, 0.61)], 0.05, 57, 128)
	# handed surfaces & natural detail maps
	_brick_tex()
	_slab_tex("paving", Color(0.655, 0.615, 0.555), Color(0.425, 0.395, 0.355), 4, 2)
	_slab_tex("plaza", Color(0.695, 0.655, 0.595), Color(0.455, 0.425, 0.385), 2, 3)
	_slab_tex("plaza_light", Color(0.745, 0.705, 0.645), Color(0.505, 0.475, 0.430), 4, 2)
	_weather_tex()
	_leaf_tex()
	_roof_tile_tex()


# ------------------------------------------------------------------ materials

func _std(name: String, color: Color, rough: float = 0.85, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = name
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if metal > 0.01:
		m.metallic_specular = 0.7
	d[name] = m
	return m


func _tex_std(name: String, texture: ImageTexture, world_scale: float, rough: float = 0.9, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = name
	m.albedo_color = tint
	m.albedo_texture = texture
	m.roughness = rough
	m.metallic = 0.0
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(world_scale, world_scale, world_scale)
	m.uv1_triplanar_sharpness = 2.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	d[name] = m
	return m


func _emissive(name: String, albedo: Color, emission: Color, rough: float = 0.3, metal: float = 0.2, day_energy: float = 0.1) -> StandardMaterial3D:
	var m := _std(name, albedo, rough, metal)
	m.emission_enabled = true
	m.emission = emission
	m.emission_energy_multiplier = day_energy
	return m


func _glass(name: String, albedo: Color, emission: Color, day_energy: float, metal: float = 0.55, rough: float = 0.1) -> StandardMaterial3D:
	var m := _std(name, albedo, rough, metal)
	m.emission_enabled = true
	m.emission = emission
	m.emission_energy_multiplier = day_energy
	m.metallic_specular = 0.85
	return m


func _matte(name: String, color: Color, rough: float = 0.9) -> StandardMaterial3D:
	return _std(name, color, rough, 0.0)


func _card_mat(name: String, tex_key: String, color: Color, wind_mult: float = 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = name
	m.shader = load("res://shaders/foliage_card.gdshader")
	m.set_shader_parameter("leaves",load("res://assets/surface/jacaranda_tree_leaves_diff_1k.jpg"))
	m.set_shader_parameter("cutout",load("res://assets/surface/jacaranda_tree_leaves_alpha_1k.jpg"))
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("wind_strength", 0.055 * wind_mult)
	d[name] = m
	return m


func _foliage(name: String, color: Color, world_scale: float = 0.42, rough: float = 0.95) -> StandardMaterial3D:
	# Mottled, softly backlit foliage that still picks up per-instance tint.
	var m := _tex_std(name, tex["leaf"], world_scale, rough, color)
	m.vertex_color_use_as_albedo = true
	m.metallic_specular = 0.22
	m.backlight_enabled = true
	m.backlight = Color(0.24, 0.27, 0.10)
	return m


func _make_materials() -> void:
	# — stone & masonry (weathered, slightly warm) —
	var weather: ImageTexture = tex["weather"]
	_tex_std("gate_white", weather, 0.16, 0.84, Color(0.985, 0.955, 0.895))
	_tex_std("gate_trim", weather, 0.20, 0.86, Color(0.93, 0.885, 0.805))
	_tex_std("white_stone", weather, 0.16, 0.86, Color(0.975, 0.95, 0.895))
	_tex_std("cream_stone", weather, 0.16, 0.88, Color(0.98, 0.915, 0.805))
	_tex_std("light_stone", weather, 0.18, 0.90, Color(0.95, 0.895, 0.80))
	_tex_std("pale_stone", weather, 0.16, 0.88, Color(0.99, 0.955, 0.885))
	_tex_std("red_brick", _brick_tex(), 0.5, 0.9)
	_tex_std("red_brick_dark", _brick_tex(), 0.5, 0.92, Color(0.82, 0.80, 0.80))
	_tex_std("wall_red", weather, 0.16, 0.9, Color(0.64, 0.275, 0.215))
	_tex_std("terracotta", tex["terracotta"], 0.16, 0.82)
	_tex_std("terracotta_dark", tex["terracotta"], 0.16, 0.84, Color(0.82, 0.78, 0.78))
	_tex_std("main_stone", tex["main_stone"], 0.12, 0.86)
	_tex_std("main_stone_dark", tex["main_stone"], 0.12, 0.88, Color(0.84, 0.82, 0.80))
	# — roofs: tiled surfaces with neutral shaded tiles tinted per material —
	var rtile: ImageTexture = tex["roof_tile"]
	_tex_std("roof_green", rtile, 0.30, 0.62, Color(0.36, 0.58, 0.50))
	_std("roof_metal", Color(0.36, 0.52, 0.46), 0.42, 0.55)
	var glaze := _tex_std("roof_green_glaze", rtile, 0.34, 0.42, Color(0.27, 0.54, 0.45))
	glaze.metallic = 0.2
	glaze.cull_mode = BaseMaterial3D.CULL_DISABLED
	_tex_std("roof_slate", rtile, 0.32, 0.74, Color(0.42, 0.46, 0.47))
	var tile := _tex_std("roof_tile_dark", rtile, 0.32, 0.70, Color(0.33, 0.37, 0.40))
	tile.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tile2 := _tex_std("roof_tile_gray", rtile, 0.30, 0.78, Color(0.43, 0.46, 0.47))
	tile2.cull_mode = BaseMaterial3D.CULL_DISABLED
	# — glass & frames —
	_glass("glass_cool", Color(0.07, 0.14, 0.20), Color(0.18, 0.32, 0.44), 0.06, 0.6, 0.08)
	_glass("glass_warm", Color(0.36, 0.27, 0.15), Color(1.0, 0.67, 0.34), 0.10, 0.35, 0.18)
	_glass("glass_soft", Color(0.25, 0.29, 0.31), Color(0.86, 0.88, 0.82), 0.04, 0.45, 0.14)
	_std("bronze", Color(0.28, 0.21, 0.15), 0.42, 0.65)
	_std("gold", Color(0.80, 0.62, 0.28), 0.28, 0.85)
	_std("gold_soft", Color(0.72, 0.57, 0.31), 0.4, 0.7)
	_std("bronze_gold", Color(0.62, 0.46, 0.23), 0.35, 0.75)
	# — wood & paint —
	_std("cinnabar", Color(0.52, 0.135, 0.105), 0.44, 0.05)
	_std("cinnabar_dark", Color(0.34, 0.10, 0.09), 0.5, 0.05)
	_std("beam_painted", Color(0.12, 0.26, 0.29), 0.5, 0.05)
	_std("wood_dark", Color(0.22, 0.14, 0.10), 0.64, 0.05)
	_std("wood_mid", Color(0.42, 0.27, 0.17), 0.6, 0.05)
	_std("plaque_blue", Color(0.07, 0.12, 0.21), 0.42, 0.1)
	_std("ink", Color(0.07, 0.06, 0.05), 0.45, 0.1)
	_std("black_iron", Color(0.10, 0.11, 0.13), 0.42, 0.65)
	_std("metal_lamp", Color(0.12, 0.13, 0.15), 0.4, 0.7)
	# — ground surfaces —
	_tex_std("grass", tex["grass"], 0.085, 1.0)
	_tex_std("island_grass", tex["grass"], 0.085, 1.0, Color(0.94, 0.99, 0.92))
	_tex_std("field", tex["field"], 0.11, 1.0)
	_tex_std("asphalt", tex["asphalt"], 0.22, 0.94)
	_tex_std("track", tex["track"], 0.16, 0.86)
	_tex_std("paving", tex["paving"], 0.5, 0.88)
	_tex_std("plaza", tex["plaza"], 0.34, 0.86)
	_tex_std("plaza_light", tex["plaza_light"], 0.45, 0.86)
	_tex_std("path_light", tex["plaza_light"], 0.42, 0.9, Color(0.95, 0.91, 0.83))
	_tex_std("sand", tex["sand"], 0.3, 0.95)
	_tex_std("curb", tex["main_stone"], 0.2, 0.88, Color(0.82, 0.81, 0.78))
	_matte("line_white", Color(0.86, 0.85, 0.80), 0.85)
	_matte("island_top", Color(0.90, 0.86, 0.76), 0.9)
	_matte("court_green", Color(0.15, 0.35, 0.31), 0.85)
	_matte("court_blue", Color(0.16, 0.32, 0.46), 0.85)
	_tex_std("rock", tex["rock"], 0.35, 0.96)
	_tex_std("bark", tex["bark"], 0.6, 0.95)
	# — vegetation: mottled foliage with soft translucency —
	_foliage("leaf_green", Color(0.30, 0.445, 0.21))
	_foliage("leaf_dark", Color(0.21, 0.34, 0.205))
	_foliage("leaf_ginkgo", Color(0.86, 0.685, 0.245))
	_foliage("leaf_willow", Color(0.49, 0.60, 0.285))
	_foliage("leaf_maple", Color(0.68, 0.30, 0.185))
	_foliage("leaf_pine", Color(0.155, 0.315, 0.235))
	_foliage("leaf_autumn", Color(0.70, 0.50, 0.195))
	_foliage("leaf_blossom", Color(0.83, 0.60, 0.62))
	_foliage("leaf_plane", Color(0.36, 0.50, 0.24))
	_tex_std("hedge", tex["leaf"], 0.6, 0.96, Color(0.27, 0.44, 0.225))
	d["hedge"].vertex_color_use_as_albedo = true
	_matte("lotus_leaf", Color(0.255, 0.40, 0.215), 0.82)
	_matte("lotus_flower", Color(0.86, 0.62, 0.70), 0.78)
	_matte("lotus_center", Color(0.82, 0.68, 0.27), 0.82)
	_matte("flower_purple", Color(0.36, 0.24, 0.50), 0.86)
	_matte("flower_gold", Color(0.78, 0.62, 0.26), 0.86)
	_matte("flower_white", Color(0.86, 0.85, 0.80), 0.86)
	_matte("flower_red", Color(0.64, 0.24, 0.22), 0.86)
	# — lights & emblems —
	_emissive("lamp_glass", Color(1.0, 0.88, 0.64), Color(1.0, 0.72, 0.42), 0.3, 0.1, 0.15)
	_emissive("lantern_red", Color(0.68, 0.12, 0.09), Color(1.0, 0.25, 0.12), 0.5, 0.0, 0.2)
	_emissive("star_red", Color(0.72, 0.08, 0.10), Color(1.0, 0.15, 0.12), 0.35, 0.3, 0.08)
	_glass("clock_face", Color(0.07, 0.11, 0.16), Color(0.55, 0.50, 0.36), 0.28, 0.3, 0.2)
	_std("flag_purple", Color(0.36, 0.16, 0.52), 0.8, 0.0)
	d["flag_purple"].cull_mode = BaseMaterial3D.CULL_DISABLED
	_matte("flag_white", Color(0.90, 0.87, 0.80), 0.85)
	# — distant scenery —
	var mfar := _matte("mountain_far", Color(0.45, 0.53, 0.63), 1.0)
	mfar.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mfar.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mnear := _matte("mountain_near", Color(0.30, 0.41, 0.42), 1.0)
	mnear.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mnear.cull_mode = BaseMaterial3D.CULL_DISABLED
	# — foliage cards (leafy canopy layers with alpha cut-out & wind) —
	_card_mat("card_green", "leafspray", Color(0.34, 0.50, 0.235))
	_card_mat("card_dark", "leafspray", Color(0.235, 0.375, 0.225))
	_card_mat("card_ginkgo", "leafspray", Color(0.65, 0.64, 0.20), 0.9)
	_card_mat("card_willow", "leafspray", Color(0.46, 0.56, 0.215), 1.25)
	_card_mat("card_maple", "leafspray", Color(0.74, 0.32, 0.19))
	_card_mat("card_autumn", "leafspray", Color(0.66, 0.46, 0.16))
	_card_mat("card_pine", "needles", Color(0.17, 0.34, 0.25))
	_card_mat("card_blossom", "leafspray", Color(0.49, 0.58, 0.23), 0.85)
	_card_mat("card_plane", "leafspray", Color(0.40, 0.55, 0.27))
	# — ground-cover grass tufts —
	var gbm := ShaderMaterial.new()
	gbm.shader = load("res://shaders/grass.gdshader")
	gbm.set_shader_parameter("albedo_tex", tex["grassblade"])
	grass_blade_material = gbm
	# — interior finishes & furnishings —
	_tex_std("plaster_cream", weather, 0.22, 0.94, Color(0.86, 0.82, 0.73))
	_tex_std("plaster_white", weather, 0.22, 0.94, Color(0.92, 0.90, 0.86))
	_tex_std("plaster_green", weather, 0.24, 0.92, Color(0.40, 0.50, 0.42))
	_tex_std("plaster_red", weather, 0.24, 0.92, Color(0.52, 0.215, 0.18))
	_tex_std("plaster_blue", weather, 0.24, 0.92, Color(0.22, 0.30, 0.42))
	_tex_std("wood_floor", tex["plank"], 0.42, 0.52)
	_tex_std("wood_floor_dark", tex["plank"], 0.42, 0.50, Color(0.74, 0.66, 0.62))
	_tex_std("floor_terrazzo", tex["terrazzo"], 0.40, 0.30)
	_tex_std("floor_marble", tex["marble"], 0.26, 0.20)
	_matte("carpet_red", Color(0.37, 0.085, 0.085), 0.98)
	_matte("carpet_blue", Color(0.13, 0.17, 0.30), 0.98)
	_matte("seat_red", Color(0.44, 0.105, 0.11), 0.95)
	_matte("curtain_red", Color(0.36, 0.075, 0.075), 0.96)
	_matte("book_red", Color(0.48, 0.14, 0.13), 0.86)
	_matte("book_blue", Color(0.16, 0.25, 0.42), 0.86)
	_matte("book_green", Color(0.17, 0.33, 0.24), 0.86)
	_matte("book_cream", Color(0.78, 0.72, 0.58), 0.86)
	_matte("book_brown", Color(0.36, 0.23, 0.15), 0.86)
	_matte("book_dark", Color(0.14, 0.13, 0.15), 0.86)
	_matte("book_ochre", Color(0.66, 0.45, 0.17), 0.86)
	_matte("plant_pot", Color(0.46, 0.29, 0.21), 0.88)
	_matte("canvas_cream", Color(0.80, 0.76, 0.66), 0.94)
	_emissive("fixture_glow", Color(1.0, 0.94, 0.82), Color(1.0, 0.82, 0.58), 0.45, 0.0, 0.75)
	# — 圆明园 / 街道 extension materials —
	_tex_std("ruin_stone", weather, 0.15, 0.93, Color(0.88, 0.84, 0.755))
	_tex_std("ruin_stone_dark", weather, 0.17, 0.94, Color(0.70, 0.665, 0.60))
	_tex_std("ruin_moss", weather, 0.20, 0.97, Color(0.50, 0.545, 0.42))
	_tex_std("maze_brick", weather, 0.16, 0.94, Color(0.60, 0.575, 0.525))
	_tex_std("marble_white", tex["weather"], 0.14, 0.72, Color(0.955, 0.94, 0.905))
	_std("bronze_patina", Color(0.33, 0.435, 0.36), 0.54, 0.55)
	_std("bronze_dark", Color(0.235, 0.205, 0.165), 0.5, 0.62)
	_std("bronze_black", Color(0.13, 0.13, 0.125), 0.46, 0.6)
	# 喷泉水柱：半透明冷白，带一点自发光，夜里也看得见
	var jet := StandardMaterial3D.new()
	jet.resource_name = "jet_water"
	jet.albedo_color = Color(0.86, 0.93, 1.0, 0.58)
	jet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	jet.roughness = 0.08
	jet.metallic = 0.15
	jet.emission_enabled = true
	jet.emission = Color(0.72, 0.84, 0.96)
	jet.emission_energy_multiplier = 0.35
	jet.cull_mode = BaseMaterial3D.CULL_DISABLED
	jet.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	d["jet_water"] = jet
	# 车辆
	_std("car_white", Color(0.88, 0.89, 0.90), 0.30, 0.35)
	_std("car_black", Color(0.075, 0.08, 0.09), 0.26, 0.45)
	_std("car_silver", Color(0.60, 0.63, 0.66), 0.28, 0.60)
	_std("car_gray", Color(0.29, 0.31, 0.34), 0.30, 0.45)
	_std("car_blue", Color(0.12, 0.24, 0.46), 0.30, 0.40)
	_std("car_red", Color(0.55, 0.11, 0.10), 0.30, 0.40)
	_std("car_glass", Color(0.045, 0.07, 0.10), 0.06, 0.60)
	_std("tire", Color(0.045, 0.045, 0.05), 0.92, 0.0)
	_std("chrome", Color(0.74, 0.76, 0.78), 0.16, 0.90)
	_std("plate_blue", Color(0.09, 0.22, 0.54), 0.45, 0.10)
	_emissive("headlight", Color(0.95, 0.95, 0.88), Color(1.0, 0.95, 0.80), 0.3, 0.2, 0.35)
	_emissive("taillight", Color(0.55, 0.06, 0.05), Color(1.0, 0.10, 0.06), 0.4, 0.1, 0.30)
	_std("bus_white", Color(0.86, 0.88, 0.87), 0.36, 0.22)
	_std("bus_blue", Color(0.10, 0.33, 0.56), 0.36, 0.25)
	_matte("line_yellow", Color(0.85, 0.69, 0.20), 0.86)
	_std("bike_yellow", Color(0.90, 0.74, 0.13), 0.45, 0.30)
	_std("bike_blue", Color(0.13, 0.42, 0.78), 0.45, 0.30)
	# 标识与告示牌
	_std("sign_blue", Color(0.07, 0.27, 0.58), 0.55, 0.12)
	_std("sign_brown", Color(0.32, 0.21, 0.13), 0.72, 0.0)
	_std("sign_white", Color(0.90, 0.90, 0.87), 0.62, 0.05)
	_std("sign_red", Color(0.56, 0.12, 0.10), 0.60, 0.05)
	var membrane:=_emissive("ptfe",Color(.91,.93,.94),Color(.97,.88,.75),.75,.03)
	membrane.cull_mode=BaseMaterial3D.CULL_DISABLED
	_std("transit",Color(.094,.35,.387),.32,.52)
	var glazing:=_std("roof_transit",Color(.09,.55,.59,.75),.23,.19)
	glazing.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glazing.cull_mode=BaseMaterial3D.CULL_DISABLED
	glazing.emission_enabled=true
	glazing.emission=Color(.0,.32,.36)
	glazing.emission_energy_multiplier=.52
	_std("park_yellow",Color(.95,.708,.068),.79,.015).metallic_specular=.14
	_std("sign_green", Color(0.10, 0.40, 0.24), 0.58, 0.05)
	_emissive("sig_red", Color(0.50, 0.07, 0.06), Color(1.0, 0.12, 0.08), 0.4, 0.1, 0.15)
	_emissive("sig_green", Color(0.08, 0.48, 0.30), Color(0.20, 1.0, 0.62), 0.4, 0.1, 1.2)
	_matte("sig_off", Color(0.10, 0.10, 0.10), 0.7)
	_std("wood_boat", Color(0.46, 0.32, 0.20), 0.66, 0.02)
	_std("boat_canopy", Color(0.26, 0.38, 0.44), 0.7, 0.0)
	# 游客 / 行人配色
	_matte("cloth_red", Color(0.62, 0.16, 0.14), 0.92)
	_matte("cloth_navy", Color(0.12, 0.17, 0.30), 0.92)
	_matte("cloth_white", Color(0.86, 0.85, 0.81), 0.92)
	_matte("cloth_denim", Color(0.20, 0.31, 0.46), 0.92)
	_matte("cloth_yellow", Color(0.80, 0.63, 0.20), 0.92)
	_matte("cloth_green", Color(0.20, 0.36, 0.26), 0.92)
	_matte("cloth_pink", Color(0.80, 0.55, 0.58), 0.92)
	_matte("cloth_black", Color(0.10, 0.10, 0.11), 0.92)
	_matte("cloth_khaki", Color(0.60, 0.53, 0.40), 0.92)
	_matte("skin", Color(0.80, 0.61, 0.49), 0.82)
	_std("hair", Color(0.075, 0.065, 0.06), 0.72, 0.0)
	_matte("hat_straw", Color(0.80, 0.70, 0.47), 0.92)
	_matte("hat_white", Color(0.88, 0.87, 0.83), 0.92)
	_matte("shoe_dark", Color(0.11, 0.11, 0.12), 0.88)
	_matte("shoe_white", Color(0.85, 0.84, 0.80), 0.88)
	# — 海淀全区扩展：现代楼宇、轨道、皇家建筑、园区 —
	_glass("glass_teal", Color(0.06, 0.16, 0.20), Color(0.22, 0.55, 0.58), 0.08, 0.62, 0.08)
	_glass("glass_bronze", Color(0.22, 0.16, 0.10), Color(0.95, 0.66, 0.34), 0.08, 0.65, 0.10)
	_glass("glass_deep", Color(0.035, 0.07, 0.13), Color(0.12, 0.26, 0.46), 0.06, 0.70, 0.06)
	_std("facade_white", Color(0.84, 0.84, 0.80), 0.55, 0.10)
	_std("facade_gray", Color(0.44, 0.46, 0.49), 0.60, 0.18)
	_std("facade_warm", Color(0.72, 0.64, 0.52), 0.72, 0.05)
	_std("facade_red", Color(0.46, 0.20, 0.16), 0.74, 0.05)
	_std("steel_blue", Color(0.20, 0.32, 0.45), 0.42, 0.60)
	_std("steel_gray", Color(0.34, 0.36, 0.39), 0.46, 0.55)
	_std("rail_concrete", Color(0.61, 0.60, 0.56), 0.92, 0.0)
	_std("roof_modern", Color(0.24, 0.26, 0.29), 0.65, 0.25)
	_std("train_white", Color(0.88, 0.89, 0.88), 0.35, 0.25)
	_std("train_red", Color(0.64, 0.13, 0.11), 0.40, 0.15)
	_std("train_blue", Color(0.10, 0.30, 0.56), 0.40, 0.20)
	_std("solar_panel", Color(0.08, 0.13, 0.24), 0.24, 0.45)
	_tex_std("tower_brick", _brick_tex(), 0.5, 0.92, Color(0.66, 0.60, 0.52))
	_tex_std("gray_brick", _brick_tex(), 0.55, 0.92, Color(0.72, 0.70, 0.66))
	_std("plaque_black", Color(0.055, 0.055, 0.06), 0.58, 0.15)
	_tex_std("garden_hill", tex["grass"], 0.07, 1.0, Color(0.70, 0.82, 0.64))
	_tex_std("lake_rock", tex["rock"], 0.22, 0.95, Color(0.80, 0.80, 0.76))
	var gglaze := _tex_std("roof_gold_glaze", rtile, 0.34, 0.42, Color(0.80, 0.58, 0.22))
	gglaze.metallic = 0.22
	gglaze.cull_mode = BaseMaterial3D.CULL_DISABLED
	# — sky & water shaders —
	sky_material = ShaderMaterial.new()
	sky_material.shader = load("res://shaders/sky.gdshader")
	water_material = ShaderMaterial.new()
	water_material.shader = load("res://shaders/water.gdshader")


func set_emission_phase(phase: int) -> void:
	sky_material.set_shader_parameter("phase",phase)
	for k in d:
		if str(k).begins_with("bay_"):
			d[k].set_shader_parameter("lights",[.035,.85,1.75][phase])
	for key in EMISSIVE_PROFILES.keys():
		if d.has(key):
			var m: StandardMaterial3D = d[key]
			m.emission_energy_multiplier = float(EMISSIVE_PROFILES[key][phase])


func get_font(key: String) -> Font:
	return fonts.get(key, fonts["sans"])

func _surface(names: String, stem: String, scale_m: float, color: Color, bump: float, rough: float) -> void:
	var base := "res://assets/surface/"+stem
	var albedo: Texture2D = load(base+"_Diffuse.jpg")
	var normals: Texture2D = load(base+"_nor_gl.jpg")
	for key in names.split(" "):
		if not d.has(key): continue
		var m: StandardMaterial3D = d[key]
		m.albedo_color *= color
		m.albedo_texture = albedo
		m.normal_enabled = true
		m.normal_texture = normals
		m.normal_scale = bump
		m.roughness = rough
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_triplanar_sharpness = 6.
		m.uv1_scale = Vector3.ONE / scale_m
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

func _street_surfaces() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 220315
	noise.frequency = .012
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 6
	var pattern := noise.get_seamless_image(512, 512, false, false, .18)
	pattern.generate_mipmaps()
	var wear := ImageTexture.create_from_image(pattern)
	for s in [
		["asphalt",0,"asphalt_02",4.37,Vector3(.58,.60,.69)],
		["parking",4,"asphalt_02",3.55,Vector3(.68,.68,.74)],
		["paving",1,"pavement_04",3.15,Vector3(1.66,1.64,1.63)],
		["path_light",1,"pavement_04",3.42,Vector3(1.96,1.97,2.03)],
		["plaza",2,"concrete_pavement_02",2.58,Vector3(.75,.77,.80)],
		["plaza_light",2,"concrete_pavement_02",2.02,Vector3(.84,.87,.92)],
		["line_white",3,"asphalt_02",4.37,Vector3(.68,.67,.61)],
		["line_yellow",3,"asphalt_02",4.37,Vector3(.76,.469,.048)],
	]:
		var m := ShaderMaterial.new()
		m.resource_name = s[0]
		m.shader = load("res://shaders/street.gdshader")
		m.set_shader_parameter("finish", s[1])
		var base: String = "res://assets/surface/"+s[2]
		m.set_shader_parameter("aggregate", load(base+"_Diffuse.jpg"))
		m.set_shader_parameter("relief", load(base+"_nor_gl.jpg"))
		m.set_shader_parameter("weather", wear)
		m.set_shader_parameter("span", s[3])
		m.set_shader_parameter("tint", s[4])
		d[s[0]] = m
	_std("grate_iron", Color(.307,.296,.27), .59, .59)
	_std("tactile", Color(.72,.557,.294), .72)
	_std("tactile_rib", Color(.836,.678,.39), .67)
	_std("street_soil", Color(.27,.201,.143), .95)
	_surface("street_soil","grass_ground",1.8,Color(2.15,1.89,1.76),.93,.91)
	_surface("tactile tactile_rib","white_plaster_02",1.22,Color(1.16,1.16,1.14),.83,.71)
	for entry in [["dry_ochre","b17630"],["dry_amber","d09c39"],["dry_brown","77502d"],["dry_green","9d8d43"]]:
		_std(entry[0], Color(entry[1]), .81).cull_mode = BaseMaterial3D.CULL_DISABLED

func _surfaces() -> void:
	_surface("red_brick red_brick_dark tower_brick","red_brick_03",1.24,Color(1.05,.93,.84),.95,.8)
	_surface("gate_white gate_trim white_stone light_stone pale_stone cream_stone facade_warm facade_white facade_gray wall_red","white_plaster_02",2.4,Color(1.13,1.12,1.10),.65,.78)
	_street_surfaces()
	_surface("main_stone main_stone_dark curb roof_modern","concrete_wall_004",4.2,Color(1.15,1.11,1.01),.65,.82)
	_surface("grass field","leafy_grass",3.3,Color(.61,.77,.58),.74,.96)
	_surface("garden_hill island_grass","grass_ground",3.2,Color(1.,1.1,.9),.7,.93)
	_surface("bark","bark_brown_02",1.7,Color(.84,.85,.78),.92,.87)
	for k in d.keys():
		if not str(k).begins_with("glass_"):continue
		var mat := ShaderMaterial.new()
		mat.shader=load("res://shaders/facade.gdshader")
		mat.set_shader_parameter("color_glass",d[k].albedo_color)
		mat.set_shader_parameter("storey",3.9)
		mat.set_shader_parameter("bay_width",{"glass_bronze":1.24,"glass_teal":1.67,"glass_deep":1.43,"glass_cool":1.86}.get(k,1.54))
		d["bay_"+k]=mat
	sky_material.set_shader_parameter("noon",load("res://assets/surface/kloofendal_48d_partly_cloudy_puresky_hdri.hdr"))
	sky_material.set_shader_parameter("dusk",load("res://assets/surface/qwantani_dusk_2_puresky_hdri.hdr"))
