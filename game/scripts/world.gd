class_name CampusWorld
extends Node3D
## Builds the whole Tsinghua campus procedurally: terrain, roads, water, landmarks,
## fields, trees, props, lighting and time-of-day presets.

const MAP_RECT := Rect2(-7680.,-11324.,8190.,11802.)
const CAMPUS_X_MIN := -175.0
const CAMPUS_X_MAX := 225.0
const CAMPUS_Z_MIN := -169.0
const CAMPUS_Z_MAX := 125.0

var weather:=0
var north
var west
var topo:Texture2D
var mats: Mats
var flat_geo: Geo
var colliders_root: Node3D
var buildings_root: Node3D
var water_root: Node3D
var trees_root: Node3D
var props_root: Node3D
var map_data: Dictionary = {}
var lamp_lights: Array = []
var room_lights: Array = []
var lamp_positions: Array = []
var env: Environment
var sun: DirectionalLight3D
var world_env: WorldEnvironment
var time_index := 0
var rng := RandomNumberGenerator.new()
# vegetation exclusion rectangles (x1, x2, z1, z2)
var tree_exclusions: Array = []
# sight-line corridors kept clear of trees
var clear_corridors: Array = []
var tree_specs: Dictionary = {}
# 校外延伸区：动画车辆 / 船只、行人、待种树木
var vehicles: Array = []
var walkers: Array = []
var ymy_trees: Array = []
var planting


func restore(material_lib:Mats)->void:
	var rec:Dictionary=get_meta("record")
	mats=material_lib
	mats.d=rec.materials
	mats.water_material=mats.d.water
	world_env=get_node(rec.world_env)
	env=world_env.environment
	mats.sky_material=env.sky.sky_material
	sun=get_node("Sun")
	props_root=get_node("Props")
	buildings_root=get_node("Buildings")
	water_root=get_node("Water")
	trees_root=get_node("Vegetation")
	colliders_root=get_node("Colliders")
	map_data=rec.map_data
	for key in ["vehicles","walkers"]:
		for data in rec[key]:
			var track:Dictionary=data.duplicate()
			track.node=get_node(data.node)
			get(key).append(track)
	for key in ["lamp_lights","room_lights"]:
		for path in rec[key]:
			get(key).append(get_node(path))
	remove_meta("record")
	process_mode=Node.PROCESS_MODE_INHERIT
	apply_time(0)


func build(material_lib: Mats) -> void:
	mats = material_lib
	if not mats.d.has("water"):
		mats.d["water"] = mats.water_material
	rng.seed = 20260419
	map_data = {
		"paths": [], "ellipses": [], "tracks": [], "waters": [],
		"buildings": [], "courts": [], "lawns": [],
	}
	_init_roots()
	planting=preload("res://scripts/planting.gd").new()
	_setup_environment()
	_build_ground()
	_build_roads()
	_build_water()
	# — landmarks —
	_build_gate()
	_build_xuetang()
	_build_sundial()
	_build_auditorium()
	_build_library()
	_build_new_xuetang()
	_build_shuimu()
	_build_gongzi()
	_build_lotus()
	_build_main_building()
	_build_zijing()
	_build_sports_fields()
	_build_boundary_wall()
	_build_plazas_detail()
	# — 校外延伸：清华西门 · 中关村北大街 · 圆明园 —
	YmyDistrict.build(self)
	# — 海淀全区扩展：路网 · 五道口/中关村 · 北京大学 · 颐和园 · 上地/软件园 · 正觉寺 —
	HaidianDistrict.build(self)
	NorthArc.build(self)
	preload("res://scripts/yuhe_shahe.gd").build(self)
	var district=preload("res://scripts/north_ground.gd").new()
	var frontage=preload("res://scripts/changping.gd").new()
	frontage._assemble(self,district)
	preload("res://scripts/north_wall.gd").build(self,district)
	preload("res://scripts/yanqing_town.gd").build(self,district)
	preload("res://scripts/north_corridor.gd").build(self,district)
	preload("res://scripts/north_infill.gd").build(self,district,frontage)
	preload("res://scripts/jingzhang.gd").build(self,district)
	preload("res://scripts/street_detail.gd").build(self)
	preload("res://scripts/ridge_park.gd").build(self)
	planting.finish(self)
	planting=null
	_build_props_and_lamps()
	_build_vegetation()
	_build_ground_grass()
	_build_mountains()
	flat_geo.commit(self, "GroundSurfaces", false)
	apply_time(0)


func _init_roots() -> void:
	flat_geo = Geo.new(mats.d)
	colliders_root = Node3D.new()
	colliders_root.name = "Colliders"
	add_child(colliders_root)
	buildings_root = Node3D.new()
	buildings_root.name = "Buildings"
	add_child(buildings_root)
	water_root = Node3D.new()
	water_root.name = "Water"
	add_child(water_root)
	trees_root = Node3D.new()
	trees_root.name = "Vegetation"
	add_child(trees_root)
	props_root = Node3D.new()
	props_root.name = "Props"
	add_child(props_root)


# ============================================================ environment

func _setup_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = mats.sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.9
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# filmic AgX tonemapping keeps highlights (white stone, water glints) from clipping
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.12
	env.tonemap_white = 8.0
	# screen-space ambient occlusion + indirect light for grounded contact shadows
	env.ssr_enabled = true
	env.ssr_max_steps = 64
	env.ssao_enabled = true
	env.ssao_radius = 1.9
	env.ssao_intensity = 2.5
	env.ssao_power = 1.7
	env.ssao_detail = 0.6
	env.ssao_light_affect = 0.18
	env.ssil_enabled = true
	env.ssil_radius = 7.0
	env.ssil_intensity = 1.0
	env.ssil_sharpness = 0.98
	env.ssil_normal_rejection = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.32
	env.glow_strength = 0.9
	env.glow_bloom = 0.03
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_hdr_threshold = 1.15
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.22
	env.fog_sky_affect = 0.08
	env.fog_aerial_perspective = 0.15
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.11
	env.adjustment_saturation = 0.95
	env.adjustment_brightness = 1.0
	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 270.0
	sun.directional_shadow_split_1 = 0.05
	sun.directional_shadow_split_2 = 0.15
	sun.directional_shadow_split_3 = 0.38
	sun.directional_shadow_fade_start = 0.86
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = .68
	sun.shadow_blur = 1.6
	sun.light_angular_distance = .55
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY
	add_child(sun)


func apply_time(index: int) -> void:
	time_index = clampi(index, 0, 2)
	mats.set_emission_phase(time_index)
	mats.sky_material.set_shader_parameter("animated",false)
	if north and north.material:
		north.material.set_shader_parameter("use_path",false)
		if north.leaves:north.leaves.set_shader_parameter("use_path",false)
	var dir := Vector3(0.0, 1.0, 0.0)
	match time_index:
		0:  # afternoon
			sun.rotation_degrees = Vector3(-47.99, 46.0, 0.0)
			sun.light_color = Color(1.0, 0.945, 0.85)
			sun.light_energy = 2.55
			_set_sky(Color(0.145, 0.335, 0.635), Color(0.70, 0.80, 0.905), Color(0.47, 0.53, 0.52),
				Color(1.0, 0.88, 0.68), 1.0, Color(1.0, 0.965, 0.915), Color(0.58, 0.66, 0.78), 0.36, 0.0)
			env.fog_light_color = Color(0.69, 0.79, 0.90)
			env.fog_density = 0.000384
			env.fog_sun_scatter = 0.20
			env.ambient_light_energy = 0.73
			env.tonemap_exposure = 1.17
			env.glow_intensity = 0.28
			env.glow_bloom = 0.025
			_set_water(Color(0.026, 0.072, 0.066), Color(0.060, 0.125, 0.105), Color(0.40, 0.50, 0.60), Color(1.0, 0.91, 0.76), 0.42)
			_set_mountains(Color(0.48, 0.56, 0.66), Color(0.30, 0.41, 0.42))
		1:  # golden hour
			sun.rotation_degrees = Vector3(-10.6, -73.0, 0.0)
			sun.light_color = Color(1.0, 0.61, 0.36)
			sun.light_energy = 2.15
			_set_sky(Color(0.15, 0.26, 0.53), Color(0.97, 0.60, 0.35), Color(0.40, 0.32, 0.31),
				Color(1.0, 0.60, 0.28), 1.3, Color(1.0, 0.72, 0.50), Color(0.48, 0.34, 0.50), 0.44, 0.04)
			env.fog_light_color = Color(0.92, 0.61, 0.42)
			env.fog_density = 0.00054
			env.fog_sun_scatter = 0.34
			env.ambient_light_energy = 0.69
			env.tonemap_exposure = 1.20
			env.glow_intensity = 0.52
			env.glow_bloom = 0.08
			_set_water(Color(0.030, 0.050, 0.062), Color(0.11, 0.095, 0.085), Color(0.86, 0.55, 0.36), Color(1.0, 0.72, 0.42), 0.58)
			_set_mountains(Color(0.56, 0.46, 0.55), Color(0.33, 0.28, 0.37))
		2:  # moonlit night
			sun.rotation_degrees = Vector3(-47.0, 30.0, 0.0)
			sun.light_color = Color(0.56, 0.68, 1.0)
			sun.light_energy = 0.74
			_set_sky(Color(0.012, 0.022, 0.070), Color(0.050, 0.075, 0.155), Color(0.020, 0.026, 0.042),
				Color(0.68, 0.78, 1.0), 0.55, Color(0.30, 0.36, 0.54), Color(0.045, 0.060, 0.110), 0.30, 1.0)
			env.fog_light_color = Color(0.055, 0.075, 0.145)
			env.fog_density = 0.0019
			env.fog_sun_scatter = 0.10
			env.ambient_light_energy = 1.09
			env.tonemap_exposure = 1.46
			env.glow_intensity = 0.85
			env.glow_bloom = 0.14
			_set_water(Color(0.006, 0.016, 0.034), Color(0.016, 0.038, 0.065), Color(0.164, 0.228, 0.341), Color(0.62, 0.74, 1.0), 0.46)
			_set_mountains(Color(0.055, 0.075, 0.14), Color(0.030, 0.045, 0.075))
	dir = sun.transform.basis.z.normalized()
	mats.sky_material.set_shader_parameter("sun_dir", dir)
	mats.water_material.set_shader_parameter("sun_dir", dir)
	for l in lamp_lights:
		if is_instance_valid(l):
			l.visible = time_index >= 1
			l.light_energy = 2.4 if time_index == 1 else 3.2
	var room_mult: float = [0.30, 0.92, 1.20][time_index]
	for rl in room_lights:
		if is_instance_valid(rl):
			rl.light_energy = float(rl.get_meta("base", 2.0)) * room_mult


	set_weather_tint()

func set_weather_tint()->void:
	var autumn:=1. if weather==1 else 0.
	var wet:=1. if weather>=2 else 0.
	for key in mats.d:
		if not mats.d[key] is ShaderMaterial:continue
		var mat:ShaderMaterial=mats.d[key]
		if key.begins_with("card_"):
			mat.set_shader_parameter("season",autumn)
			mat.set_shader_parameter("evergreen",1. if key=="card_pine" else 0.)
		if key in ["asphalt","parking","paving","path_light","plaza","plaza_light","line_white","line_yellow"]:
			mat.set_shader_parameter("wet",wet)
			mat.set_shader_parameter("season",autumn)
	if north and north.material:
		north.material.set_shader_parameter("season",autumn)
		north.material.set_shader_parameter("wet",wet)
		north.material.set_shader_parameter("evening",1. if time_index==1 else 0.)
		if north.meadow:
			north.meadow.set_shader_parameter("wet",wet)
			north.meadow.set_shader_parameter("season",autumn)
		if north.leaves:
			north.leaves.set_shader_parameter("season",autumn)
			north.leaves.set_shader_parameter("evening",1. if time_index==1 else 0.)
	if has_node("BaiwangForestPark"):
		get_node("BaiwangForestPark").mesh.surface_get_material(0).set_shader_parameter("season",autumn)
	mats.sky_material.set_shader_parameter("cloudiness",1. if weather==3 else wet*.82)
	mats.sky_material.set_shader_parameter("rain",1. if weather==3 else 0.)
	mats.water_material.set_shader_parameter("wave_strength",.148+wet*.049)
	# Cool skylight scattered by the city keeps riverbanks and paths legible
	# beneath the canopy. The daylight samples still use sky alone.
	env.ambient_light_sky_contribution=.638 if time_index==2 else 1.
	env.ambient_light_color=Color(.192,.249,.342)
	env.adjustment_contrast=1.084 if time_index==0 else (1.118 if time_index==1 else 1.012)
	env.adjustment_saturation=.952+autumn*.057-wet*.118
	env.fog_height=0.
	env.fog_height_density=0.
	if weather==1:
		env.fog_density*=.828
		sun.light_color=sun.light_color.lerp(Color("ffdfae"),.19 if time_index!=2 else 0.)
		env.ambient_light_energy*=1.08
	elif weather>=2:
		env.fog_density*=3.34 if weather==3 else 2.19
		if time_index!=2:
			env.fog_light_color=Color("a3b5bf") if time_index==0 else Color("bfb2ae")
			env.ambient_light_energy*=1.43
			sun.light_energy*=.24 if weather==3 else .533
	env.tonemap_exposure*=1.02

func _set_sky(top: Color, horizon: Color, ground: Color, sun_tint: Color, sun_energy: float, cloud_light: Color, cloud_dark: Color, cover: float, stars: float) -> void:
	var sm := mats.sky_material
	sm.set_shader_parameter("sky_top", top)
	sm.set_shader_parameter("sky_horizon", horizon)
	sm.set_shader_parameter("sky_ground", ground)


func _set_water(deep: Color, shallow: Color, sky_reflect: Color, glint: Color, reflectivity: float) -> void:
	var wm := mats.water_material
	wm.set_shader_parameter("water_deep", deep)
	wm.set_shader_parameter("water_shallow", shallow)
	wm.set_shader_parameter("sky_reflect", sky_reflect)
	wm.set_shader_parameter("sun_glint", glint)
	wm.set_shader_parameter("reflectivity", reflectivity)


func _set_mountains(far: Color, near: Color) -> void:
	var mf: StandardMaterial3D = mats.d["mountain_far"]
	mf.albedo_color = far
	var mn: StandardMaterial3D = mats.d["mountain_near"]
	mn.albedo_color = near


var signal_clock:=0.
var phase_last:=-1
var lanes:Dictionary={}

func _signals(dt:float)->void:
	if not mats.d.has("EWred"):return
	if lanes.is_empty():
		for v in vehicles:
			if not v.has("lane"):continue
			if not lanes.has(v.lane):lanes[v.lane]=[]
			lanes[v.lane].append(v)
	signal_clock=fmod(signal_clock+dt,42.)
	var phase:=0 if signal_clock<16. else (1 if signal_clock<21. else (2 if signal_clock<37. else 3))
	if phase==phase_last:return
	phase_last=phase
	for axis in ["EW","NS"]:
		var go:bool=(phase==0 if axis=="EW" else phase==2)
		for color in ["red","green"]:
			var mat:StandardMaterial3D=mats.d[axis+color]
			var active:bool=(color=="green")==go
			mat.emission_energy_multiplier=2.3 if active else 0.
			mat.albedo_color=mat.emission if active else Color(.08,.08,.085)

func _traffic_speed(v:Dictionary,seg:float,delta:float)->float:
	var left:=INF
	var a:float=v.t*seg
	if phase_last!=(0 if v.axis=="EW" else 2):
		for stop in v.signals:
			if stop>=a-.001:left=minf(left,maxf(0.,stop-a))
	var desired:float=v.speed
	for other in lanes[v.lane]:
		if other.node==v.node:continue
		var d:=fposmod(other.t*seg-a,seg)
		if d<28.:
			left=minf(left,maxf(0.,d-7.2))
			desired=minf(desired,maxf(0.,(d-7.2)*.66))
	var speed:=minf(desired,sqrt(5.*left))
	var vel:=move_toward(float(v.get("velocity",v.speed)),speed,(2. if desired>=v.speed else 3.8)*delta)
	v.velocity=minf(vel,left/maxf(delta,.000001))
	return v.velocity

func _process(delta: float) -> void:
	_signals(delta)
	# — 街道车辆 & 福海游船 —
	for v in vehicles:
		var node: Node3D = v["node"]
		if str(v.get("kind", "car")) == "orbit":
			var ang: float = float(v["ang"]) + float(v["speed"]) * delta
			v["ang"] = ang
			var c: Vector2 = v["center"]
			var rr: Vector2 = v["radii"]
			node.position = Vector3(c.x + cos(ang) * rr.x, 0.10 + sin(ang * 3.0) * 0.025, c.y + sin(ang) * rr.y)
			var tang := Vector2(-sin(ang) * rr.x, cos(ang) * rr.y)
			node.rotation.y = atan2(tang.x, tang.y)
		elif str(v.get("kind", "car")) == "line":
			var la: Vector2 = v["a"]
			var lb: Vector2 = v["b"]
			var lseg := maxf(la.distance_to(lb), 0.1)
			var rate:float=_traffic_speed(v,lseg,delta) if v.has("lane") else float(v.speed)
			var lt:float=float(v.t)+rate*delta/lseg
			if lt>1.:lt=fposmod(lt,1.)
			v["t"] = lt
			var lp := la.lerp(lb, lt)
			node.position = Vector3(lp.x, float(v.get("y", 0.0)), lp.y)
			var ldir := lb - la
			node.rotation.y = atan2(-ldir.x, -ldir.y)
		elif str(v.get("kind", "car")) == "rail":
			var ra: Vector2 = v["a"]
			var rb: Vector2 = v["b"]
			var rseg := maxf(ra.distance_to(rb), 0.1)
			var speed:float=v.speed
			if v.has("stops"):
				var dwell:=maxf(float(v.get("dwell",0.))-delta,0.)
				v.dwell=dwell
				var z:=lerpf(ra.y,rb.y,float(v.t))
				var remaining:=INF
				for stop in v.stops:
					var dist:float=(float(stop)-z)*v.dir
					if dist>.001:remaining=minf(remaining,dist)
				var rate:=minf(speed,minf(sqrt(2.2*remaining),float(v.get("rate",0.))+delta*1.08))
				if dwell>0.:rate=0.
				elif rate*delta>=remaining:
					rate=remaining/maxf(delta,.000001)
					v.dwell=10.5
				speed=rate
				v.rate=rate if float(v.dwell)==0. else 0.
			var rt:float=float(v.t)+float(v.dir)*speed*delta/rseg
			if rt > 1.0:
				rt = 1.0
				v["dir"] = -1.0
			elif rt < 0.0:
				rt = 0.0
				v["dir"] = 1.0
			v["t"] = rt
			var rp := ra.lerp(rb, rt)
			node.position = Vector3(rp.x, float(v.get("y", 0.0)), rp.y)
			if v.has("stops"):node.position.x+=1.65
			var rdir := (rb - ra) * (1. if v.has("stops") else float(v["dir"]))
			node.rotation.y = atan2(-rdir.x, -rdir.y)
		else:
			var dir: float = v["dir"]
			var nz: float = node.position.z + dir * float(v["speed"]) * delta
			if dir < 0.0 and nz < -268.0:
				nz = 232.0
			elif dir > 0.0 and nz > 232.0:
				nz = -268.0
			node.position.z = nz
	# — 步行中的行人 —
	var current_camera:=get_viewport().get_camera_3d()
	var viewer_pos:=current_camera.global_position if current_camera else Vector3.ZERO
	preload("res://scripts/pedestrians.gd").update(walkers,delta,viewer_pos)


# ============================================================ helpers

func _flat_rect(mat: String, x1: float, x2: float, z1: float, z2: float, top: float) -> void:
	var thick := 0.12
	flat_geo.box(mat, Vector3(absf(x2 - x1), thick, absf(z2 - z1)), Vector3((x1 + x2) * 0.5, top - thick * 0.5, (z1 + z2) * 0.5))


func _add_path(x1: float, x2: float, z1: float, z2: float, kind: String) -> void:
	var lx1 := minf(x1, x2)
	var lx2 := maxf(x1, x2)
	var lz1 := minf(z1, z2)
	var lz2 := maxf(z1, z2)
	match kind:
		"road":
			_flat_rect("asphalt", lx1, lx2, lz1, lz2, 0.042)
		"path":
			_flat_rect("paving", lx1, lx2, lz1, lz2, 0.060)
		"path_light":
			_flat_rect("path_light", lx1, lx2, lz1, lz2, 0.060)
		"plaza":
			_flat_rect("plaza", lx1, lx2, lz1, lz2, 0.066)
		"plaza_light":
			_flat_rect("plaza_light", lx1, lx2, lz1, lz2, 0.066)
		"plaza_top":
			_flat_rect("plaza", lx1, lx2, lz1, lz2, 0.080)
		"sand":
			_flat_rect("sand", lx1, lx2, lz1, lz2, 0.058)
	map_data["paths"].append({"rect": Rect2(lx1, lz1, lx2 - lx1, lz2 - lz1), "kind": kind})


func _add_map_ellipse(center: Vector2, outer: Vector2, inner: Vector2, kind: String = "path") -> void:
	map_data["ellipses"].append({"c": center, "outer": outer, "inner": inner, "kind": kind})


func _add_ellipse_path(center: Vector2, outer: Vector2, inner: Vector2, mat: String, top: float, kind: String = "path") -> void:
	flat_geo.ellipse_ring(mat, center, outer, inner, top, 88)
	_add_map_ellipse(center, outer, inner, kind)


func _record_building(rect: Rect2, color: Color, name: String, roof: Color = Color(0.45, 0.22, 0.17)) -> void:
	map_data["buildings"].append({"rect": rect, "color": color, "name": name, "roof": roof})


func _add_box_collider(center: Vector3, size: Vector3, ry: float = 0.0, rx: float = 0.0) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.position = center
	body.rotation = Vector3(rx, ry, 0.0)
	body.add_child(cs)
	colliders_root.add_child(body)


func _add_cyl_collider(center: Vector3, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	cs.shape = shape
	body.position = center
	body.add_child(cs)
	colliders_root.add_child(body)


func _col(o: Vector3, x1: float, x2: float, y1: float, y2: float, z1: float, z2: float) -> void:
	# axis-aligned collider box given in local coordinates of a building rooted at `o`
	_add_box_collider(o + Vector3((x1 + x2) * 0.5, (y1 + y2) * 0.5, (z1 + z2) * 0.5), Vector3(absf(x2 - x1), absf(y2 - y1), absf(z2 - z1)))


func _add_ramp(o: Vector3, xc: float, width: float, z_top: float, y_top: float, z_bot: float, y_bot: float) -> void:
	# invisible stair ramp: walkable slope from (z_top, y_top) down to (z_bot, y_bot) toward +z
	var dz := z_bot - z_top
	var dy := y_top - y_bot
	var run := sqrt(dz * dz + dy * dy)
	var theta := atan2(dy, dz)
	var nrm := Vector3(0.0, cos(theta), sin(theta))
	var p_top := Vector3(o.x + xc, o.y + y_top, o.z + z_top)
	var p_bot := Vector3(o.x + xc, o.y + y_bot, o.z + z_bot)
	var mid := (p_top + p_bot) * 0.5 - nrm * 0.125
	_add_box_collider(mid, Vector3(width, 0.25, run + 0.16), 0.0, theta)


func _room_light(parent: Node3D, local_pos: Vector3, energy: float = 2.4, light_range: float = 13.0, color: Color = Color(1.0, 0.82, 0.60), shadows: bool = false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = local_pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 1.3
	l.shadow_enabled = shadows
	l.set_meta("base", energy)
	parent.add_child(l)
	room_lights.append(l)
	return l


func _add_rect_collider(x1: float, x2: float, z1: float, z2: float, height: float = 14.0) -> void:
	_add_box_collider(Vector3((x1 + x2) * 0.5, height * 0.5, (z1 + z2) * 0.5), Vector3(absf(x2 - x1), height, absf(z2 - z1)))


func _new_root(node_name: String, pos: Vector3 = Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	n.position = pos
	buildings_root.add_child(n)
	return n


func _label(parent: Node3D, text: String, local_pos: Vector3, glyph_h: float, color: Color, font_key: String = "serif_bold", ry: float = 0.0, outline: int = 0, outline_color: Color = Color(0, 0, 0, 0)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = mats.get_font(font_key)
	l.font_size = 96
	l.pixel_size = glyph_h / 96.0 * 1.24
	l.modulate = color
	l.outline_size = outline
	l.outline_modulate = outline_color
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.shaded = false
	l.double_sided = false
	l.no_depth_test = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.position = local_pos
	l.rotation.y = ry
	parent.add_child(l)
	return l


func _add_plaque(parent: Node3D, text: String, local_pos: Vector3, panel_w: float, panel_h: float, panel_mat: String, text_color: Color, glyph_h: float, ry: float = 0.0, border_mat: String = "gold_soft") -> Label3D:
	# A plaque that can be rotated around Y. local_pos is the panel centre.
	var holder := Node3D.new()
	holder.name = "Plaque_" + text
	holder.position = local_pos
	holder.rotation.y = ry
	parent.add_child(holder)
	var gg := Geo.new(mats.d)
	gg.box(panel_mat, Vector3(panel_w, panel_h, 0.14), Vector3.ZERO)
	var bw := 0.09
	gg.box(border_mat, Vector3(panel_w + bw * 2.0, bw, 0.20), Vector3(0.0, panel_h * 0.5 + bw * 0.5, 0.02))
	gg.box(border_mat, Vector3(panel_w + bw * 2.0, bw, 0.20), Vector3(0.0, -panel_h * 0.5 - bw * 0.5, 0.02))
	gg.box(border_mat, Vector3(bw, panel_h + bw * 2.0, 0.20), Vector3(-panel_w * 0.5 - bw * 0.5, 0.0, 0.02))
	gg.box(border_mat, Vector3(bw, panel_h + bw * 2.0, 0.20), Vector3(panel_w * 0.5 + bw * 0.5, 0.0, 0.02))
	gg.commit(holder, "PlaquePanel")
	return _label(holder, text, Vector3(0.0, 0.0, 0.10), glyph_h, text_color, "serif_bold")


# ============================================================ ground & roads

func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	ground.name = "GroundPlane"
	var pm := PlaneMesh.new()
	pm.size = Vector2(7200.0, 6220.0)
	pm.center_offset.z=490.
	ground.mesh = pm
	ground.material_override = mats.d["grass"]
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	# physics floor (infinite plane at y = 0)
	var floor_body := StaticBody3D.new()
	floor_body.name = "GroundBody"
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(cs)
	colliders_root.add_child(floor_body)


func _build_roads() -> void:
	# — main north-south promenade through the Second Gate —
	_add_path(-5.5, 5.5, 23.0, 115.0, "path")
	_add_path(-9.0, 9.0, 115.0, 127.30, "plaza")
	# — sundial lawn loop & links —
	_add_ellipse_path(Vector2(0.0, 12.0), Vector2(22.5, 13.5), Vector2(18.5, 9.5), "paving", 0.056)
	_add_path(-24.0, 24.0, -10.7, -1.2, "plaza")
	# — Tsinghua Road (east-west) —
	_add_path(-76.0, 111.0, 60.5, 67.5, "road")
	# — Xuexiao link: west of Xuetang, along its front, then north between auditorium & library —
	_add_path(7.0, 12.5, 30.0, 60.5, "path")
	_add_path(7.0, 31.5, 27.5, 32.5, "path")
	_add_path(26.5, 31.5, -74.0, 27.5, "path")
	# — north road across the campus —
	_add_path(-86.0, 205.0, -77.5, -70.5, "road")
	# — Gongziting paths —
	_add_path(-92.5, -87.5, -16.0, 60.5, "path")
	_add_path(-92.5, -24.0, 1.5, 6.5, "path")
	_add_path(-48.5, -43.5, -3.5, 2.0, "path")
	_add_path(-90.5, -85.5, -74.0, -34.0, "path")
	# — Shuimu Tsinghua pond loop —
	_add_ellipse_path(Vector2(-46.0, -18.0), Vector2(21.5, 15.5), Vector2(18.2, 12.2), "paving", 0.058)
	# — Lotus pond loop and access —
	_add_path(-122.5, -117.5, -82.0, -70.5, "path")
	_add_ellipse_path(Vector2(-120.0, -112.0), Vector2(47.5, 32.5), Vector2(44.7, 29.7), "path_light", 0.056)
	# — West playground ring and viewing terrace —
	_add_ellipse_path(Vector2(-122.0, 62.0), Vector2(52.4, 34.0), Vector2(49.4, 31.2), "paving", 0.055)
	_add_path(-77.5, -68.5, 60.5, 66.2, "path")
	_add_path(-130.0, -114.0, 95.0, 107.0, "plaza")
	# — Old library forecourt —
	_add_path(31.5, 75.0, -21.5, -6.5, "plaza")
	# — New Tsinghua Xuetang forecourt —
	_add_path(60.5, 105.5, 54.5, 60.5, "plaza")
	# — Main Building plaza —
	_add_path(109.0, 211.0, 33.0, 104.0, "plaza_light")
	_add_path(153.5, 166.5, 33.0, 104.0, "plaza_top")
	_add_path(109.0, 153.5, 60.5, 67.5, "plaza_top")
	_add_path(166.5, 211.0, 60.5, 67.5, "plaza_top")
	for lx1: float in [121.0, 170.0]:
		_flat_rect("grass", lx1, lx1 + 29.0, 44.0, 93.0, 0.105)
		map_data["lawns"].append(Rect2(lx1, 44.0, 29.0, 49.0))
	# — Zijing quarter paths —
	_add_path(126.5, 132.0, -114.0, -70.5, "path")
	_add_path(132.0, 178.0, -133.0, -104.0, "plaza")
	_add_path(178.0, 211.0, -136.0, -102.0, "plaza")
	_flat_rect("court_blue", 180.0, 206.0, -127.0, -111.0, 0.078)
	map_data["courts"].append(Rect2(180.0, -127.0, 26.0, 16.0))
	# — Zijing playground ring & access —
	_add_ellipse_path(Vector2(62.0, -118.0), Vector2(40.5, 25.5), Vector2(38.3, 23.3), "paving", 0.055)
	_add_path(60.0, 64.0, -95.5, -70.5, "path")


func _build_water() -> void:
	# Shuimu Tsinghua pond (ellipse)
	var c1 := Vector2(-46.0, -18.0)
	var r1 := Vector2(17.0, 10.0)
	flat_geo.disc("water", c1, r1, 0.108, 0.10, 80)
	flat_geo.ellipse_ring("curb", c1, r1 + Vector2(0.38, 0.38), r1 - Vector2(0.08, 0.08), 0.18, 80)
	map_data["waters"].append({"c": c1, "r": r1, "island": Vector2.ZERO, "name": "shuimu"})
	# tiny rock islet in the Shuimu pond
	flat_geo.disc("island_grass", Vector2(-52.5, -15.0), Vector2(2.1, 1.6), 0.16, 0.08, 24)
	# Lotus pond (ring with island)
	var c2 := Vector2(-120.0, -112.0)
	var r2 := Vector2(44.0, 29.0)
	var isl := Vector2(16.0, 10.0)
	flat_geo.ellipse_ring("water", c2, r2, isl, 0.105, 110)
	flat_geo.ellipse_ring("curb", c2, r2 + Vector2(0.38, 0.38), r2 - Vector2(0.08, 0.08), 0.18, 110)
	flat_geo.ellipse_ring("curb", c2, isl + Vector2(0.30, 0.30), isl - Vector2(0.12, 0.12), 0.165, 84)
	flat_geo.disc("island_grass", c2, isl - Vector2(0.05, 0.05), 0.085, 0.10, 84)
	map_data["waters"].append({"c": c2, "r": r2, "island": isl, "name": "lotus"})
	# invisible collision walls around the banks
	_water_wall_ellipse(c1, r1 + Vector2(0.15, 0.15), 26, 0.0)
	_water_wall_ellipse(c2, r2 + Vector2(0.15, 0.15), 44, 2.6)
	_water_wall_ellipse(c2, isl + Vector2(0.1, 0.1), 26, 2.4)


func _water_wall_ellipse(center: Vector2, radii: Vector2, segs: int, south_gap_half: float) -> void:
	var pts: Array = []
	for i in range(segs):
		var a := float(i) / float(segs) * TAU
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	for i in range(segs):
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[(i + 1) % segs]
		var mid := (p0 + p1) * 0.5
		if south_gap_half > 0.0 and mid.y > center.y and absf(mid.x - center.x) < south_gap_half:
			continue
		var d := p1 - p0
		var length := d.length()
		if length < 0.01:
			continue
		var ry := atan2(d.x, d.y)
		_add_box_collider(Vector3(mid.x, 1.5, mid.y), Vector3(0.5, 3.0, length + 0.35), ry)


# ============================================================ 二校门

func _arch_spandrel(g: Geo, cx: float, half_w: float, spring_y: float, top_y: float, depth: float, slices: int, mat: String, trim_mat: String) -> void:
	var sw := 2.0 * half_w / float(slices)
	for i in range(slices):
		var xr := -half_w + (float(i) + 0.5) * sw
		var arch_y := spring_y + sqrt(maxf(0.0, half_w * half_w - xr * xr))
		var h := top_y - arch_y
		if h > 0.02:
			g.box(mat, Vector3(sw + 0.02, h, depth), Vector3(cx + xr, arch_y + h * 0.5, 0.0))
	# decorative archivolts on both faces
	for side: float in [-1.0, 1.0]:
		var n := 13
		var rr := half_w + 0.15
		var seg_len := rr * PI / float(n) + 0.07
		for k in range(n):
			var a := (float(k) + 0.5) * PI / float(n)
			g.box(trim_mat, Vector3(seg_len, 0.30, 0.14), Vector3(cx + cos(a) * rr, spring_y + sin(a) * rr, side * (depth * 0.5 + 0.04)), 0.0, 0.0, a + PI * 0.5)
		g.box(trim_mat, Vector3(0.34, 0.46, 0.20), Vector3(cx, spring_y + half_w + 0.20, side * (depth * 0.5 + 0.06)))
		g.box(trim_mat, Vector3(0.40, 0.28, 0.20), Vector3(cx - half_w - 0.13, spring_y + 0.04, side * (depth * 0.5 + 0.06)))
		g.box(trim_mat, Vector3(0.40, 0.28, 0.20), Vector3(cx + half_w + 0.13, spring_y + 0.04, side * (depth * 0.5 + 0.06)))


func _build_gate() -> void:
	var root := _new_root("SecondGate", Vector3(0.0, 0.0, 82.0))
	var g := Geo.new(mats.d)
	var depth := 2.8
	var spring_y := 3.5
	var top_y := 6.5
	# piers
	for pc: float in [-7.6, -3.25, 3.25, 7.6]:
		var pw := 1.35
		g.box_b("gate_white", pc - pw * 0.5, pc + pw * 0.5, 0.0, top_y, -depth * 0.5, depth * 0.5)
		g.box_b("gate_trim", pc - pw * 0.5 - 0.16, pc + pw * 0.5 + 0.16, 0.0, 0.72, -depth * 0.5 - 0.16, depth * 0.5 + 0.16)
		# pilasters front & back
		for sz: float in [-1.0, 1.0]:
			g.box_b("gate_trim", pc - pw * 0.28, pc + pw * 0.28, 0.72, spring_y - 0.28, sz * depth * 0.5, sz * (depth * 0.5 + 0.10))
			g.box_b("gate_trim", pc - pw * 0.36, pc + pw * 0.36, spring_y - 0.30, spring_y, sz * depth * 0.5, sz * (depth * 0.5 + 0.16))
		# moulding band at springing
		g.box_b("gate_trim", pc - pw * 0.5 - 0.10, pc + pw * 0.5 + 0.10, spring_y, spring_y + 0.20, -depth * 0.5 - 0.10, depth * 0.5 + 0.10)
	# central & side openings
	_arch_spandrel(g, 0.0, 2.575, spring_y, top_y, depth - 0.12, 26, "gate_white", "gate_trim")
	for sx: float in [-1.0, 1.0]:
		_arch_spandrel(g, sx * 5.425, 1.5, spring_y, top_y, depth - 0.12, 18, "gate_white", "gate_trim")
	# entablature
	g.box_b("gate_white", -8.55, 8.55, top_y, top_y + 0.62, -1.55, 1.55)
	g.box_b("gate_trim", -8.75, 8.75, top_y + 0.62, top_y + 0.98, -1.68, 1.68)
	# frieze ornaments (triglyph-like blocks)
	for i in range(29):
		var tx := -8.2 + float(i) * (16.4 / 28.0)
		for sz: float in [-1.0, 1.0]:
			g.box("gate_white", Vector3(0.20, 0.26, 0.10), Vector3(tx, top_y + 0.80, sz * 1.72))
	g.box_b("gate_white", -9.15, 9.15, top_y + 0.98, top_y + 1.24, -2.02, 2.02)
	for i in range(37):
		var dx := -8.6 + float(i) * (17.2 / 36.0)
		for sz: float in [-1.0, 1.0]:
			g.box("gate_trim", Vector3(0.20, 0.15, 0.14), Vector3(dx, top_y + 0.90, sz * 1.84))
	g.box_b("gate_trim", -8.75, 8.75, top_y + 1.24, top_y + 1.42, -1.75, 1.75)
	var deck_y := top_y + 1.42  # 7.92
	# balustrades along the attic
	for sz: float in [-1.0, 1.0]:
		for sx: float in [-1.0, 1.0]:
			Arch.balustrade(g, Vector3(sx * 3.0, deck_y, sz * 1.35), Vector3(sx * 8.45, deck_y, sz * 1.35), "gate_white", 0.86, 1.85, true)
	for sx: float in [-1.0, 1.0]:
		Arch.balustrade(g, Vector3(sx * 8.45, deck_y, -1.35), Vector3(sx * 8.45, deck_y, 1.35), "gate_white", 0.86, 1.4, true)
		# corner pedestals with urns
		g.box_b("gate_white", sx * 8.25 - 0.34, sx * 8.25 + 0.34, deck_y, deck_y + 1.05, -1.45, -0.75)
		g.box_b("gate_white", sx * 8.25 - 0.34, sx * 8.25 + 0.34, deck_y, deck_y + 1.05, 0.75, 1.45)
	# central pedestal carrying the plaque
	g.box_b("gate_trim", -3.0, 3.0, deck_y, deck_y + 1.72, -0.86, 0.86)
	g.box_b("gate_white", -3.25, 3.25, deck_y, deck_y + 0.24, -1.08, 1.08)
	g.box_b("gate_white", -3.28, 3.28, deck_y + 1.72, deck_y + 1.98, -1.12, 1.12)
	g.prism("gate_trim", Vector3(6.9, 0.95, 0.86), Vector3(0.0, deck_y + 1.98, 0.0))
	g.sphere("gold_soft", 0.20, Vector3(0.0, deck_y + 2.95, 0.0), 1.0, 12, 6)
	# main plaque "清华园" on both sides
	_add_plaque(root, "清华园", Vector3(0.0, deck_y + 0.86, 0.94), 4.8, 1.12, "gate_white", Color(0.10, 0.085, 0.07), 0.66, 0.0, "gate_trim")
	_add_plaque(root, "清华园", Vector3(0.0, deck_y + 0.86, -0.94), 4.8, 1.12, "gate_white", Color(0.10, 0.085, 0.07), 0.66, PI, "gate_trim")
	g.commit(root, "SecondGateMesh")
	# colliders on the four piers only — visitors walk through the three arches
	for pc: float in [-7.6, -3.25, 3.25, 7.6]:
		_add_box_collider(Vector3(pc, 3.2, 82.0), Vector3(1.55, 6.4, 3.1))
	_record_building(Rect2(-8.4, 80.6, 16.8, 2.8), Color(0.86, 0.84, 0.78), "二校门", Color(0.72, 0.69, 0.62))


# ============================================================ 清华学堂

func _pick_glass(i: int) -> String:
	var m := i % 9
	if m == 2 or m == 6:
		return "glass_warm"
	if m == 4:
		return "glass_soft"
	return "glass_cool"


func _build_xuetang() -> void:
	var root := _new_root("TsinghuaXuetang", Vector3(36.0, 0.0, 44.0))
	var g := Geo.new(mats.d)
	var top := 13.65
	# podium and steps
	g.box_b("pale_stone", -22.2, 22.2, 0.0, 0.85, -10.2, 10.2)
	Arch.steps(g, 0.0, 10.2, 9.4, 0.85, 0.17, 0.36, "cream_stone")
	# main volume — a real hollow shell with a doorway cut through the front wall
	g.hollow_box("red_brick", "plaster_cream", -21.0, 21.0, 0.85, top, -9.0, 9.0, 0.50, [-1.52, 1.52, 0.85, 4.37], [], [], [])
	# stone plinth band built as perimeter strips so the interior stays open
	g.box_b("pale_stone", -21.16, -5.5, 0.85, 2.10, 9.0, 9.16)
	g.box_b("pale_stone", 5.5, 21.16, 0.85, 2.10, 9.0, 9.16)
	g.box_b("pale_stone", -21.16, 21.16, 0.85, 2.10, -9.16, -9.0)
	g.box_b("pale_stone", -21.16, -21.0, 0.85, 2.10, -9.0, 9.0)
	g.box_b("pale_stone", 21.0, 21.16, 0.85, 2.10, -9.0, 9.0)
	# string courses on the wings only (so the entrance bay stays open)
	for band_y: float in [5.22, 9.18, 12.32]:
		for sx: float in [-1.0, 1.0]:
			var x1 := sx * 5.35 if sx > 0.0 else -21.16
			var x2 := 21.16 if sx > 0.0 else sx * 5.35
			g.box_b("pale_stone", x1, x2, band_y, band_y + 0.16, 9.0, 9.16)
			g.box_b("pale_stone", x1, x2, band_y, band_y + 0.16, -9.16, -9.0)
			if sx > 0.0:
				g.box_b("pale_stone", x1, x1 + 0.16, band_y, band_y + 0.16, -9.0, 9.0)
				g.box_b("pale_stone", 21.0, 21.16, band_y, band_y + 0.16, -9.0, 9.0)
			else:
				g.box_b("pale_stone", x2 - 0.16, x2, band_y, band_y + 0.16, -9.0, 9.0)
				g.box_b("pale_stone", -21.16, -21.0, band_y, band_y + 0.16, -9.0, 9.0)
	# top cornice & dentils
	g.box_b("pale_stone", -21.65, 21.65, 13.22, 13.80, -9.65, 9.65)
	g.box_b("pale_stone", -21.35, 21.35, 13.02, 13.22, -9.35, 9.35)
	for i in range(56):
		var dx := -20.8 + float(i) * (41.6 / 55.0)
		g.box("cream_stone", Vector3(0.22, 0.18, 0.14), Vector3(dx, 13.02, 9.25))
	# corner pilasters
	for sx: float in [-1.0, 1.0]:
		g.box_b("pale_stone", sx * 20.25 - 0.45, sx * 20.25 + 0.45, 2.10, 13.22, 9.0, 9.16)
		g.box_b("pale_stone", sx * 20.25 - 0.45, sx * 20.25 + 0.45, 2.10, 13.22, -9.16, -9.0)
		g.box_b("pale_stone", sx * 21.0, sx * 21.16, 2.10, 13.22, -8.7, -7.8)
		g.box_b("pale_stone", sx * 21.0, sx * 21.16, 2.10, 13.22, 7.8, 8.7)
	# central projecting bay — hollow entrance vestibule linking porch and hall
	g.hollow_box("red_brick", "plaster_cream", -5.35, 5.35, 0.85, top, 8.95, 10.06, 0.32, [-1.52, 1.52, 0.85, 4.37], [-1.52, 1.52, 0.85, 4.37], [], [])
	g.box_b("pale_stone", -5.5, -1.56, 0.85, 2.10, 8.95, 10.06)
	g.box_b("pale_stone", 1.56, 5.5, 0.85, 2.10, 8.95, 10.06)
	for px: float in [-5.0, -2.4, 2.4, 5.0]:
		g.box_b("pale_stone", px - 0.30, px + 0.30, 2.10, 13.22, 9.95, 10.14)
		g.box_b("gold_soft", px - 0.40, px + 0.40, 12.92, 13.22, 9.95, 10.20)
	g.box_b("pale_stone", -5.85, 5.85, 13.22, 13.80, 8.75, 10.35)
	# open entrance portal & plaque
	Arch.portal(g, 0.0, 0.85, 10.06, 2.6, 3.30, "pale_stone", "wood_dark", 0.0, true, false)
	_add_plaque(root, "清华学堂", Vector3(0.0, 6.74, 10.08), 4.45, 0.92, "plaque_blue", Color(0.95, 0.82, 0.52), 0.55)
	# —— interior: entrance hall with exhibition cases ——
	Interiors.hall_xuetang(g, rng)
	# front windows — wings
	var wx := [7.6, 10.8, 14.0, 17.2, 19.9]
	var idx := 0
	for sx: float in [-1.0, 1.0]:
		for k in range(wx.size()):
			var x: float = sx * wx[k]
			Arch.window(g, x, 3.55, 9.07, 1.55, 2.45, _pick_glass(idx), "pale_stone", 0.0, 2)
			idx += 1
			Arch.arched_window(g, x, 7.40, 9.07, 1.68, 3.10, _pick_glass(idx), "pale_stone", 0.0, 0.15, true)
			idx += 1
			Arch.window(g, x, 10.95, 9.07, 1.55, 2.15, _pick_glass(idx), "pale_stone", 0.0, 2)
			idx += 1
	# front windows — central bay ground floor flanks
	for sx: float in [-1.0, 1.0]:
		Arch.window(g, sx * 3.72, 3.55, 10.05, 1.35, 2.45, _pick_glass(idx), "pale_stone", 0.0, 2)
		idx += 1
	# side facades
	for sx: float in [-1.0, 1.0]:
		var ry := sx * PI * 0.5
		for k in range(5):
			var wz := -6.0 + float(k) * 3.0
			Arch.window(g, sx * 21.07, 3.55, wz, 1.45, 2.45, _pick_glass(idx), "pale_stone", ry, 2)
			idx += 1
			Arch.arched_window(g, sx * 21.07, 7.40, wz, 1.58, 3.05, _pick_glass(idx), "pale_stone", ry, 0.14, true)
			idx += 1
			Arch.window(g, sx * 21.07, 10.95, wz, 1.45, 2.15, _pick_glass(idx), "pale_stone", ry, 2)
			idx += 1
	# back facade
	for k in range(6):
		var bx := -17.5 + float(k) * 7.0
		Arch.window(g, bx, 3.55, -9.07, 1.55, 2.45, _pick_glass(idx), "pale_stone", PI, 2)
		idx += 1
		Arch.arched_window(g, bx, 7.40, -9.07, 1.68, 3.05, _pick_glass(idx), "pale_stone", PI, 0.14, true)
		idx += 1
		Arch.window(g, bx, 10.95, -9.07, 1.55, 2.15, _pick_glass(idx), "pale_stone", PI, 2)
		idx += 1
	# roofs of the two wings
	for sx: float in [-1.0, 1.0]:
		g.push(Transform3D(Basis.IDENTITY, Vector3(sx * 12.78, 0.0, 0.0)))
		Arch.roof(g, 16.45, 19.4, 13.74, 16.05, "roof_slate", "red_brick", 0.65, 0.22, true)
		g.pop()
	# dormers on the front slope
	for dx: float in [-17.0, -10.4, 10.4, 17.0]:
		g.box_b("red_brick", dx - 0.65, dx + 0.65, 14.10, 15.25, 8.0, 9.25)
		Arch.window(g, dx, 14.72, 9.26, 0.72, 0.82, _pick_glass(int(absf(dx))), "pale_stone", 0.0, 1, 0.09)
		g.prism("roof_slate", Vector3(1.62, 0.55, 1.5), Vector3(dx, 15.25, 8.65))
	# tower shaft above the central bay
	g.box_b("red_brick", -4.25, 4.25, 13.55, 19.70, 2.2, 9.95)
	g.box_b("pale_stone", -4.4, 4.4, 13.30, 13.78, 2.1, 10.15)
	for sx: float in [-1.0, 1.0]:
		g.box_b("pale_stone", sx * 4.05 - 0.32, sx * 4.05 + 0.32, 13.78, 19.60, 9.95, 10.14)
		g.box_b("pale_stone", sx * 4.09, sx * 4.25, 13.78, 19.60, 2.3, 2.95)
		g.box_b("pale_stone", sx * 4.09, sx * 4.25, 13.78, 19.60, 9.0, 9.9)
		g.box_b("pale_stone", sx * 4.25, sx * 4.38, 13.78, 19.60, 5.6, 6.55)
	for by: float in [15.35, 18.72]:
		g.box_b("pale_stone", -4.38, 4.38, by, by + 0.18, 2.12, 10.16)
	Arch.arched_window(g, 0.0, 15.55, 10.14, 2.05, 3.25, "glass_cool", "pale_stone", 0.0, 0.17, true)
	for sx: float in [-1.0, 1.0]:
		Arch.arched_window(g, sx * 4.26, 15.55, 6.1, 1.5, 2.6, "glass_cool", "pale_stone", sx * PI * 0.5, 0.12, false)
	g.box_b("pale_stone", -4.95, 4.95, 19.58, 20.05, 1.6, 10.55)
	# belfry with clock and corner columns
	g.box_b("pale_stone", -3.25, 3.25, 20.05, 22.95, 2.95, 9.35)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [2.78, 9.52]:
			Arch.column(g, sx * 2.95, 20.05, sz, 2.9, 0.24, "white_stone", 12, "gold_soft")
	for sx: float in [-1.0, 1.0]:
		Arch.arched_window(g, sx * 3.26, 21.35, 6.15, 1.45, 2.05, "glass_warm", "pale_stone", sx * PI * 0.5, 0.11, false)
	# clock
	_round_window(g, 0.0, 21.38, 9.38, 0.98, "clock_face", "gold", 0.0, true)
	_clock_hands(g, 0.0, 21.38, 9.62, 0.62, 1.75, 2.15, 10.35)
	g.box_b("pale_stone", -3.55, 3.55, 22.95, 23.32, 2.65, 9.65)
	# green dome, ribs, lantern, flagpole
	g.sphere("roof_green", 3.28, Vector3(0.0, 23.30, 6.15), 1.08, 32, 16)
	for phi: float in [0.0, PI * 0.25, PI * 0.5, PI * 0.75]:
		g.push(Transform3D(Basis.from_scale(Vector3(1.0, 1.08, 1.0)), Vector3(0.0, 23.30, 6.15)))
		g.torus("bronze_gold", 3.31, 0.055, Vector3.ZERO, Basis(Vector3.UP, phi) * Basis(Vector3.RIGHT, PI * 0.5), 48, 6)
		g.pop()
	g.cyl("pale_stone", 0.82, 0.95, 1.25, Vector3(0.0, 26.50, 6.15), 16)
	g.cyl("roof_green", 0.05, 1.18, 0.9, Vector3(0.0, 27.75, 6.15), 16)
	g.sphere("gold_soft", 0.26, Vector3(0.0, 28.80, 6.15), 1.0, 12, 6)
	g.cyl("metal_lamp", 0.028, 0.05, 5.6, Vector3(0.0, 28.95, 6.15), 8)
	g.box("flag_purple", Vector3(1.7, 0.95, 0.04), Vector3(0.88, 28.95 + 5.08, 6.15), 0.0, 0.0, 0.06)
	g.box("gold_soft", Vector3(1.74, 0.07, 0.05), Vector3(0.88, 28.95 + 5.56, 6.15))
	g.sphere("gold_soft", 0.11, Vector3(0.0, 34.62, 6.15), 1.0, 10, 5)
	g.commit(root, "XuetangMesh")
	# interior signage
	_add_plaque(root, "清华学堂", Vector3(0.0, 4.86, 8.38), 3.2, 0.66, "plaque_blue", Color(0.95, 0.82, 0.52), 0.44, PI)
	_label(root, "自 强 不 息    厚 德 载 物", Vector3(0.0, 3.52, -8.36), 0.50, Color(0.95, 0.84, 0.56), "serif_bold")
	_label(root, "1911", Vector3(0.0, 2.52, -8.36), 0.42, Color(0.95, 0.84, 0.56), "serif_bold")
	# —— collision: podium, entrance ramp, wall ring with a doorway gap ——
	var o := Vector3(36.0, 0.0, 44.0)
	_col(o, -22.2, 22.2, 0.0, 0.85, -10.2, 10.2)
	_add_ramp(o, 0.0, 9.4, 10.2, 0.85, 12.0, 0.0)
	_col(o, -5.35, -1.52, 0.85, 4.6, 9.70, 10.06)
	_col(o, 1.52, 5.35, 0.85, 4.6, 9.70, 10.06)
	_col(o, -5.35, -5.03, 0.85, 4.6, 9.0, 9.74)
	_col(o, 5.03, 5.35, 0.85, 4.6, 9.0, 9.74)
	_col(o, -21.0, -5.35, 0.85, 4.6, 8.5, 9.0)
	_col(o, 5.35, 21.0, 0.85, 4.6, 8.5, 9.0)
	_col(o, -21.0, 21.0, 0.85, 4.6, -9.0, -8.5)
	_col(o, -21.0, -20.5, 0.85, 4.6, -8.5, 8.5)
	_col(o, 20.5, 21.0, 0.85, 4.6, -8.5, 8.5)
	for cp: Array in [[-7.4, -4.6], [7.4, -4.6], [-7.4, 0.6], [7.4, 0.6], [-7.4, 5.6], [7.4, 5.6]]:
		_col(o, cp[0] - 0.40, cp[0] + 0.40, 0.85, 4.4, cp[1] - 0.40, cp[1] + 0.40)
	_col(o, -15.4, -10.6, 0.85, 1.95, -7.9, -7.0)
	# —— interior lighting ——
	_room_light(root, Vector3(-14.2, 5.4, 0.0), 2.4, 14.0)
	_room_light(root, Vector3(-7.4, 5.4, 0.0), 2.6, 14.0)
	_room_light(root, Vector3(7.4, 5.4, 0.0), 2.6, 14.0)
	_room_light(root, Vector3(14.2, 5.4, 0.0), 2.4, 14.0)
	_room_light(root, Vector3(0.0, 3.8, 8.6), 1.4, 8.0)
	_record_building(Rect2(15.0, 35.0, 42.0, 19.0), Color(0.63, 0.28, 0.21), "清华学堂", Color(0.34, 0.38, 0.38))


func _round_window(g: Geo, x: float, y: float, z: float, r: float, glass_mat: String = "clock_face", frame_mat: String = "gold", ry: float = 0.0, ornament: bool = true) -> void:
	g.push_tr(Vector3(x, y, z), ry)
	g.cyl(frame_mat, r + 0.18, r + 0.18, 0.16, Vector3(0.0, -0.08, 0.0), 28, 0.0, PI * 0.5, 0.0)
	g.cyl(glass_mat, r, r, 0.08, Vector3(0.0, -0.04, 0.09), 28, 0.0, PI * 0.5, 0.0)
	if ornament:
		g.torus(frame_mat, r + 0.08, 0.07, Vector3(0.0, 0.0, 0.15), Basis(Vector3.RIGHT, PI * 0.5), 32, 6)
	if glass_mat == "clock_face":
		for k in range(12):
			var a := float(k) / 12.0 * TAU
			g.box("gold_soft", Vector3(0.07, 0.24 if k % 3 == 0 else 0.13, 0.05), Vector3(sin(a) * r * 0.80, cos(a) * r * 0.80, 0.16), 0.0, 0.0, -a)
	g.pop()


func _clock_hands(g: Geo, x: float, y: float, z: float, hour_len: float, min_len: float, hour_angle: float, min_angle: float) -> void:
	# angles in degrees clockwise from 12 o'clock
	var ah := deg_to_rad(hour_angle)
	var am := deg_to_rad(min_angle)
	var dh := Vector3(sin(ah), cos(ah), 0.0)
	var dm := Vector3(sin(am), cos(am), 0.0)
	g.box("ink", Vector3(0.13, hour_len, 0.07), Vector3(x, y, z) + dh * (hour_len * 0.34), 0.0, 0.0, -ah)
	g.box("ink", Vector3(0.09, min_len, 0.07), Vector3(x, y, z) + dm * (min_len * 0.42), 0.0, 0.0, -am)
	g.sphere("gold", 0.14, Vector3(x, y, z + 0.06), 1.0, 12, 6)


# ============================================================ 日晷

func _build_sundial() -> void:
	var root := _new_root("Sundial", Vector3(0.0, 0.0, 12.0))
	var g := Geo.new(mats.d)
	g.cyl("light_stone", 2.35, 2.45, 0.2, Vector3(0.0, 0.0, 0.0), 8)
	g.cyl("pale_stone", 1.85, 1.95, 0.2, Vector3(0.0, 0.2, 0.0), 8)
	g.cyl("light_stone", 1.38, 1.45, 0.2, Vector3(0.0, 0.4, 0.0), 8)
	g.cyl("pale_stone", 0.64, 0.84, 1.5, Vector3(0.0, 0.60, 0.0), 8)
	g.box("pale_stone", Vector3(1.52, 0.18, 1.52), Vector3(0.0, 2.19, 0.0))
	g.cyl("pale_stone", 0.78, 0.56, 0.18, Vector3(0.0, 2.28, 0.0), 8)
	# tilted bronze dial
	var dial_basis := Basis(Vector3.RIGHT, deg_to_rad(48.0))
	g.push(Transform3D(dial_basis, Vector3(0.0, 3.55, 0.15)))
	g.cyl("plaque_blue", 1.40, 1.40, 0.14, Vector3(0.0, -0.07, 0.0), 40)
	g.torus("gold", 1.40, 0.08, Vector3.ZERO, Basis.IDENTITY, 40, 8)
	g.torus("gold_soft", 0.92, 0.026, Vector3(0.0, 0.075, 0.0), Basis.IDENTITY, 36, 6)
	g.torus("gold_soft", 0.52, 0.022, Vector3(0.0, 0.075, 0.0), Basis.IDENTITY, 30, 6)
	for k in range(12):
		var a := float(k) / 12.0 * TAU
		var long := k % 3 == 0
		g.box("gold_soft", Vector3(0.06, 0.035, 0.27 if long else 0.15), Vector3(sin(a) * 1.10, 0.085, cos(a) * 1.10), a)
	g.sphere("gold", 0.15, Vector3(0.0, 0.08, 0.0), 1.0, 12, 6)
	g.cyl("gold", 0.035, 0.06, 1.48, Vector3(0.0, 0.08, 0.0), 10)
	g.sphere("gold", 0.075, Vector3(0.0, 1.58, 0.0), 1.0, 10, 5)
	g.pop()
	g.commit(root, "SundialMesh")
	_add_box_collider(Vector3(0.0, 1.6, 12.0), Vector3(3.6, 3.2, 3.6))


# ============================================================ 大礼堂

func _build_auditorium() -> void:
	var root := _new_root("GrandAuditorium", Vector3(0.0, 0.0, -32.0))
	var g := Geo.new(mats.d)
	# podium & steps
	g.box_b("cream_stone", -22.7, 22.7, 0.0, 0.62, -12.7, 15.8)
	g.box_b("light_stone", -22.3, 22.3, 0.62, 1.25, -12.5, 15.55)
	Arch.steps(g, 0.0, 15.55, 21.4, 1.25, 0.25, 0.95, "cream_stone")
	# main brick body — hollow shell with the entrance cut through the front wall
	g.hollow_box("red_brick", "plaster_cream", -20.0, 20.0, 1.25, 15.65, -12.0, 12.0, 0.55, [-1.67, 1.67, 1.25, 4.97], [], [], [])
	# stone plinth band as perimeter strips (keeps the auditorium floor clear)
	g.box_b("pale_stone", -20.18, -1.67, 1.25, 2.65, 12.0, 12.18)
	g.box_b("pale_stone", 1.67, 20.18, 1.25, 2.65, 12.0, 12.18)
	g.box_b("pale_stone", -20.18, 20.18, 1.25, 2.65, -12.18, -12.0)
	g.box_b("pale_stone", -20.18, -20.0, 1.25, 2.65, -12.0, 12.0)
	g.box_b("pale_stone", 20.0, 20.18, 1.25, 2.65, -12.0, 12.0)
	g.box_b("cream_stone", -20.9, 20.9, 14.95, 15.65, -12.9, 12.9)
	g.box_b("pale_stone", -20.5, 20.5, 14.55, 14.95, -12.5, 12.5)
	# corner pilasters
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			g.box_b("pale_stone", sx * 19.25 - 0.62, sx * 19.25 + 0.62, 2.65, 14.95, sz * 12.0, sz * 12.18)
			g.box_b("pale_stone", sx * 20.0, sx * 20.16, 2.65, 14.95, sz * 11.35 - 0.62, sz * 11.35 + 0.62)
	# front facade windows either side of the portico
	var idx := 0
	for sx: float in [-1.0, 1.0]:
		for wx_abs: float in [13.2, 16.7]:
			var x: float = sx * wx_abs
			Arch.window(g, x, 4.35, 12.07, 1.65, 2.45, _pick_glass(idx), "pale_stone", 0.0, 2)
			idx += 1
			Arch.arched_window(g, x, 9.30, 12.07, 2.15, 5.5, _pick_glass(idx), "pale_stone", 0.0, 0.18, true)
			idx += 1
			Arch.window(g, x, 13.75, 12.07, 1.25, 1.15, _pick_glass(idx), "pale_stone", 0.0, 1, 0.11)
			idx += 1
	# side facades: tall arched windows & brick pilasters
	for sx: float in [-1.0, 1.0]:
		var ry := sx * PI * 0.5
		for k in range(5):
			var wz := -8.6 + float(k) * 4.3
			Arch.arched_window(g, sx * 20.08, 8.40, wz, 2.45, 7.0, _pick_glass(idx), "pale_stone", ry, 0.2, true)
			idx += 1
			Arch.window(g, sx * 20.08, 3.55, wz, 1.35, 1.15, _pick_glass(idx), "pale_stone", ry, 1, 0.11)
			idx += 1
		for k in range(6):
			var pz := -10.75 + float(k) * 4.3
			g.box_b("red_brick", sx * 20.0, sx * (20.0 + 0.18), 2.65, 14.9, pz - 0.4, pz + 0.4)
			g.box_b("pale_stone", sx * 20.0, sx * (20.0 + 0.24), 14.35, 14.95, pz - 0.5, pz + 0.5)
			g.box_b("pale_stone", sx * 20.0, sx * (20.0 + 0.24), 2.65, 3.15, pz - 0.5, pz + 0.5)
	# back facade
	for bx: float in [-11.0, 0.0, 11.0]:
		Arch.arched_window(g, bx, 8.40, -12.07, 2.6, 7.0, _pick_glass(idx), "pale_stone", PI, 0.2, true)
		idx += 1
		Arch.window(g, bx, 3.55, -12.07, 1.5, 1.15, _pick_glass(idx), "pale_stone", PI, 1, 0.11)
		idx += 1
	# main entrance behind the portico — an open portal into the auditorium
	Arch.portal(g, 0.0, 1.25, 12.0, 2.9, 3.50, "pale_stone", "wood_dark", 0.0, true, false)
	# —— interior: raked seating, stage, proscenium ——
	Interiors.hall_auditorium(g, rng)
	for sx: float in [-1.0, 1.0]:
		Arch.arched_window(g, sx * 7.1, 5.45, 12.07, 1.95, 5.3, _pick_glass(4), "pale_stone", 0.0, 0.18, true)
	# portico columns & pedestals
	var col_x := [-8.35, -5.0, -1.7, 1.7, 5.0, 8.35]
	for cx in col_x:
		g.box_b("cream_stone", cx - 0.82, cx + 0.82, 1.25, 2.35, 14.45, 16.05)
		g.box_b("pale_stone", cx - 0.92, cx + 0.92, 2.35, 2.50, 14.35, 16.15)
		Arch.column(g, cx, 2.50, 15.2, 10.18, 0.68, "pale_stone", 18, "gold_soft")
	# portico entablature
	g.box_b("pale_stone", -9.9, 9.9, 12.65, 13.40, 12.0, 17.55)
	g.box_b("cream_stone", -10.05, 10.05, 13.40, 14.02, 11.9, 17.65)
	g.box_b("pale_stone", -10.85, 10.85, 14.02, 14.38, 11.6, 18.25)
	for i in range(20):
		var tx := -9.6 + float(i) * (19.2 / 19.0)
		g.box("pale_stone", Vector3(0.24, 0.22, 0.12), Vector3(tx, 13.22, 17.68))
	# pediment
	g.prism("pale_stone", Vector3(21.3, 3.95, 6.6), Vector3(0.0, 14.38, 14.9))
	# tympanum medallion
	_round_window(g, 0.0, 15.85, 18.25, 0.72, "plaque_blue", "gold", 0.0, true)
	g.sphere("gold", 0.30, Vector3(0.0, 18.52, 14.9), 1.0, 14, 7)
	g.cyl("gold_soft", 0.05, 0.16, 0.6, Vector3(0.0, 18.74, 14.9), 8)
	# portico ceiling
	g.box_b("cream_stone", -9.7, 9.7, 12.50, 12.66, 12.0, 17.5)
	# plaque on frieze
	_add_plaque(root, "大礼堂", Vector3(0.0, 13.72, 17.72), 6.0, 0.82, "plaque_blue", Color(0.95, 0.82, 0.52), 0.5)
	# dome drum
	var drum_c := Vector3(0.0, 15.65, 0.0)
	g.cyl("cream_stone", 9.30, 9.45, 5.50, Vector3(0.0, 15.65, 0.0), 48)
	g.cyl("pale_stone", 9.80, 9.95, 0.48, Vector3(0.0, 15.65, 0.0), 48)
	g.cyl("pale_stone", 9.95, 9.90, 0.42, Vector3(0.0, 21.15, 0.0), 48)
	# drum colonnade + windows
	for k in range(12):
		var a := deg_to_rad(float(k) * 30.0)
		var col_pos := Vector3(sin(a) * 9.62, 0.0, cos(a) * 9.62)
		Arch.column(g, col_pos.x, 16.13, col_pos.z, 4.62, 0.26, "pale_stone", 12, "gold_soft")
		var a2 := a + deg_to_rad(15.0)
		Arch.arched_window(g, sin(a2) * 9.40, 18.15, cos(a2) * 9.40, 1.5, 3.7, _pick_glass(k + 3), "pale_stone", a2, 0.13, true)
	# dome shell & ribs
	g.sphere("roof_green", 9.20, Vector3(0.0, 21.55, 0.0), 1.08, 40, 20)
	for phi: float in [0.0, PI * 0.25, PI * 0.5, PI * 0.75]:
		g.push(Transform3D(Basis.from_scale(Vector3(1.0, 1.08, 1.0)), Vector3(0.0, 21.55, 0.0)))
		g.torus("bronze_gold", 9.26, 0.085, Vector3.ZERO, Basis(Vector3.UP, phi) * Basis(Vector3.RIGHT, PI * 0.5), 64, 6)
		g.pop()
	# lantern and finial
	g.cyl("pale_stone", 0.85, 1.10, 0.55, Vector3(0.0, 31.30, 0.0), 16)
	g.sphere("gold", 0.62, Vector3(0.0, 32.48, 0.0), 1.0, 16, 8)
	g.sphere("gold_soft", 0.36, Vector3(0.0, 33.36, 0.0), 1.0, 12, 6)
	g.cyl("gold_soft", 0.04, 0.15, 1.8, Vector3(0.0, 33.55, 0.0), 10)
	g.sphere("gold", 0.20, Vector3(0.0, 35.40, 0.0), 1.0, 12, 6)
	g.commit(root, "AuditoriumMesh")
	_label(root, "自 强 不 息    厚 德 载 物", Vector3(0.0, 9.28, -5.68), 0.60, Color(0.96, 0.84, 0.52), "serif_bold")
	_label(root, "大 礼 堂", Vector3(0.0, 8.22, -5.66), 0.42, Color(0.96, 0.84, 0.52), "serif_bold")
	# —— collision: podium tiers, front steps ramp, wall ring, stage and seating blocks ——
	var o := Vector3(0.0, 0.0, -32.0)
	_col(o, -22.7, 22.7, 0.0, 0.62, -12.7, 15.8)
	_col(o, -22.3, 22.3, 0.62, 1.25, -12.5, 15.55)
	_add_ramp(o, 0.0, 21.4, 15.55, 1.25, 20.3, 0.0)
	_col(o, -20.0, -1.67, 1.25, 5.0, 11.45, 12.0)
	_col(o, 1.67, 20.0, 1.25, 5.0, 11.45, 12.0)
	_col(o, -20.0, 20.0, 1.25, 5.0, -12.0, -11.45)
	_col(o, -20.0, -19.45, 1.25, 5.0, -11.45, 11.45)
	_col(o, 19.45, 20.0, 1.25, 5.0, -11.45, 11.45)
	# raised stage (front face) and the two seating blocks
	_col(o, -19.0, 19.0, 1.25, 2.45, -11.45, -6.30)
	_col(o, -10.05, -1.62, 1.25, 2.15, -4.75, 7.0)
	_col(o, 1.62, 10.05, 1.25, 2.15, -4.75, 7.0)
	# —— interior lighting: house chandeliers + stage wash ——
	_room_light(root, Vector3(0.0, 7.6, 6.2), 3.2, 18.0)
	_room_light(root, Vector3(-8.6, 8.2, 2.6), 2.2, 14.0)
	_room_light(root, Vector3(8.6, 8.2, 2.6), 2.2, 14.0)
	_room_light(root, Vector3(-8.6, 8.2, -3.4), 2.0, 14.0)
	_room_light(root, Vector3(8.6, 8.2, -3.4), 2.0, 14.0)
	_room_light(root, Vector3(0.0, 6.4, -8.6), 2.4, 16.0, Color(1.0, 0.88, 0.70))
	_record_building(Rect2(-20.0, -44.0, 40.0, 24.0), Color(0.62, 0.27, 0.20), "大礼堂", Color(0.25, 0.47, 0.40))


# ============================================================ 老图书馆

func _build_library() -> void:
	var root := _new_root("OldLibrary", Vector3(54.0, 0.0, -36.0))
	var g := Geo.new(mats.d)
	# podium & steps
	g.box_b("cream_stone", -19.2, 19.2, 0.0, 0.85, -9.8, 9.8)
	Arch.steps(g, 0.0, 9.8, 9.2, 0.85, 0.17, 0.36, "cream_stone")
	# main body — hollow shell with the doorway cut through front wall and entrance bay
	g.hollow_box("red_brick", "plaster_cream", -18.0, 18.0, 0.85, 14.25, -9.0, 9.0, 0.50, [-1.55, 1.55, 0.85, 4.60], [], [], [])
	g.box_b("pale_stone", -18.16, -5.5, 0.85, 2.10, 9.0, 9.16)
	g.box_b("pale_stone", 5.5, 18.16, 0.85, 2.10, 9.0, 9.16)
	g.box_b("pale_stone", -18.16, 18.16, 0.85, 2.10, -9.16, -9.0)
	g.box_b("pale_stone", -18.16, -18.0, 0.85, 2.10, -9.0, 9.0)
	g.box_b("pale_stone", 18.0, 18.16, 0.85, 2.10, -9.0, 9.0)
	for band_y: float in [7.20, 12.75]:
		for sx: float in [-1.0, 1.0]:
			var x1 := sx * 6.4 if sx > 0.0 else -18.16
			var x2 := 18.16 if sx > 0.0 else sx * 6.4
			g.box_b("pale_stone", x1, x2, band_y, band_y + 0.16, -9.16, 9.16)
	g.box_b("pale_stone", -18.65, 18.65, 13.82, 14.34, -9.65, 9.65)
	g.box_b("cream_stone", -18.4, 18.4, 13.62, 13.82, -9.4, 9.4)
	for i in range(48):
		var dx := -17.9 + float(i) * (35.8 / 47.0)
		g.box("cream_stone", Vector3(0.22, 0.18, 0.14), Vector3(dx, 13.62, 9.3))
	# corner pilasters
	for sx: float in [-1.0, 1.0]:
		g.box_b("pale_stone", sx * 17.35 - 0.45, sx * 17.35 + 0.45, 2.10, 13.82, 9.0, 9.16)
		g.box_b("pale_stone", sx * 17.35 - 0.45, sx * 17.35 + 0.45, 2.10, 13.82, -9.16, -9.0)
		g.box_b("pale_stone", sx * 18.0, sx * 18.16, 2.10, 13.82, -7.9, -7.0)
		g.box_b("pale_stone", sx * 18.0, sx * 18.16, 2.10, 13.82, 7.0, 7.9)
	# central projecting bay — hollow entrance vestibule linking porch and hall
	g.hollow_box("red_brick", "plaster_cream", -6.4, 6.4, 0.85, 15.75, 8.6, 9.9, 0.40, [-1.55, 1.55, 0.85, 4.60], [-1.55, 1.55, 0.85, 4.60], [], [])
	g.box_b("pale_stone", -6.56, -1.55, 0.85, 2.10, 8.6, 10.02)
	g.box_b("pale_stone", 1.55, 6.56, 0.85, 2.10, 8.6, 10.02)
	g.box_b("wood_floor", -6.0, 6.0, 0.83, 0.872, 8.5, 9.5)
	g.box_b("wood_floor", -1.6, 1.6, 0.83, 0.872, 9.45, 9.92)
	for px: float in [-5.9, -2.35, 2.35, 5.9]:
		g.box_b("pale_stone", px - 0.32, px + 0.32, 2.10, 14.95, 9.9, 10.08)
		g.box_b("gold_soft", px - 0.42, px + 0.42, 14.62, 14.95, 9.9, 10.14)
	g.box_b("cream_stone", -7.1, 7.1, 14.90, 15.75, 8.35, 10.35)
	g.box_b("cream_stone", -7.35, 7.35, 15.75, 16.10, 8.20, 10.5)
	g.prism("pale_stone", Vector3(14.9, 3.05, 2.0), Vector3(0.0, 16.10, 9.35))
	_round_window(g, 0.0, 17.25, 10.37, 0.80, "plaque_blue", "gold", 0.0, true)
	g.sphere("gold", 0.24, Vector3(0.0, 19.28, 9.35), 1.0, 12, 6)
	# entrance & central bay windows — open portal instead of a glazed arch
	Arch.portal(g, 0.0, 0.85, 10.02, 2.7, 3.55, "pale_stone", "wood_dark", 0.0, true, false)
	for sx: float in [-1.0, 1.0]:
		Arch.arched_window(g, sx * 4.12, 4.25, 10.0, 1.75, 6.8, _pick_glass(3), "pale_stone", 0.0, 0.17, true)
	_round_window(g, 0.0, 10.05, 10.02, 1.02, "glass_cool", "pale_stone", 0.0, true)
	# —— interior: reading room with bookcases and banker's lamps ——
	Interiors.hall_library(g, rng)
	# plaque on bay entablature
	_add_plaque(root, "图书馆", Vector3(0.0, 15.32, 10.42), 4.4, 0.66, "plaque_blue", Color(0.95, 0.82, 0.52), 0.42)
	# wing windows
	var idx := 0
	for sx: float in [-1.0, 1.0]:
		for wx_abs: float in [8.1, 11.6, 15.1]:
			var x: float = sx * wx_abs
			Arch.arched_window(g, x, 4.45, 9.07, 2.05, 5.0, _pick_glass(idx), "pale_stone", 0.0, 0.17, true)
			idx += 1
			Arch.arched_window(g, x, 10.35, 9.07, 2.05, 4.35, _pick_glass(idx), "pale_stone", 0.0, 0.16, true)
			idx += 1
	# side & back facades
	for sx: float in [-1.0, 1.0]:
		var ry := sx * PI * 0.5
		for k in range(4):
			var wz := -6.3 + float(k) * 4.2
			Arch.arched_window(g, sx * 18.07, 4.45, wz, 1.9, 5.0, _pick_glass(idx), "pale_stone", ry, 0.16, true)
			idx += 1
			Arch.arched_window(g, sx * 18.07, 10.35, wz, 1.9, 4.35, _pick_glass(idx), "pale_stone", ry, 0.16, true)
			idx += 1
	for bx: float in [-13.5, -9.0, 9.0, 13.5]:
		Arch.arched_window(g, bx, 4.45, -9.07, 2.0, 5.0, _pick_glass(idx), "pale_stone", PI, 0.16, true)
		idx += 1
		Arch.arched_window(g, bx, 10.35, -9.07, 2.0, 4.35, _pick_glass(idx), "pale_stone", PI, 0.16, true)
		idx += 1
	# gable roof
	Arch.roof(g, 36.0, 19.6, 14.27, 17.05, "roof_slate", "red_brick", 0.72, 0.24, true)
	# roof ridge ornaments / chimneys
	for sx: float in [-1.0, 1.0]:
		g.box_b("red_brick", sx * 15.0 - 0.45, sx * 15.0 + 0.45, 14.9, 17.4, -0.5, 0.5)
		g.box_b("pale_stone", sx * 15.0 - 0.58, sx * 15.0 + 0.58, 17.4, 17.62, -0.62, 0.62)
	# dormers on front slope
	for dx: float in [-13.6, -8.8, 8.8, 13.6]:
		g.box_b("red_brick", dx - 0.62, dx + 0.62, 14.55, 15.65, 8.95, 10.1)
		Arch.window(g, dx, 15.12, 10.11, 0.70, 0.80, _pick_glass(int(absf(dx))), "pale_stone", 0.0, 1, 0.09)
		g.prism("roof_slate", Vector3(1.58, 0.52, 1.5), Vector3(dx, 15.65, 9.55))
	g.commit(root, "LibraryMesh")
	_label(root, "图书馆", Vector3(0.0, 4.42, -8.40), 0.46, Color(0.95, 0.83, 0.52), "serif_bold")
	_label(root, "1912", Vector3(0.0, 3.78, -8.40), 0.26, Color(0.90, 0.80, 0.58), "serif_bold")
	# —— collision: podium, entrance ramp, bay & shell walls, bookcases, tables, counter ——
	var o := Vector3(54.0, 0.0, -36.0)
	_col(o, -19.2, 19.2, 0.0, 0.85, -9.8, 9.8)
	_add_ramp(o, 0.0, 9.2, 9.8, 0.85, 9.8 + 5.0 * 0.36, 0.0)
	_col(o, -6.4, -1.55, 0.85, 4.6, 9.5, 9.9)
	_col(o, 1.55, 6.4, 0.85, 4.6, 9.5, 9.9)
	_col(o, -6.4, -6.0, 0.85, 4.6, 8.6, 9.5)
	_col(o, 6.0, 6.4, 0.85, 4.6, 8.6, 9.5)
	_col(o, -18.0, -1.55, 0.85, 4.8, 8.5, 9.0)
	_col(o, 1.55, 18.0, 0.85, 4.8, 8.5, 9.0)
	_col(o, -18.0, 18.0, 0.85, 4.8, -9.0, -8.5)
	_col(o, -18.0, -17.5, 0.85, 4.8, -8.5, 8.5)
	_col(o, 17.5, 18.0, 0.85, 4.8, -8.5, 8.5)
	_col(o, -17.5, -16.7, 0.85, 3.2, -8.2, 6.9)
	_col(o, 16.7, 17.5, 0.85, 3.2, -8.2, 6.9)
	_col(o, -15.4, -7.5, 0.85, 3.2, -8.5, -7.9)
	_col(o, 7.5, 15.4, 0.85, 3.2, -8.5, -7.9)
	for tx: float in [-8.6, -3.0, 3.0, 8.6]:
		for tz: float in [-3.6, 1.2, 5.6]:
			_col(o, tx - 2.05, tx + 2.05, 0.85, 1.62, tz - 1.14, tz + 1.14)
	_col(o, 4.6, 9.4, 0.85, 1.95, 6.9, 7.75)
	_col(o, -12.4, -6.0, 0.85, 1.6, 7.2, 8.5)
	_add_cyl_collider(o + Vector3(-13.4, 1.6, 6.6), 0.45, 2.4)
	# —— interior lighting ——
	_room_light(root, Vector3(0.0, 4.5, 0.0), 3.0, 15.0)
	_room_light(root, Vector3(-8.0, 4.4, -4.0), 2.2, 12.0)
	_room_light(root, Vector3(8.0, 4.4, -4.0), 2.2, 12.0)
	_room_light(root, Vector3(-8.0, 4.4, 4.0), 2.2, 12.0)
	_room_light(root, Vector3(8.0, 4.4, 4.0), 2.2, 12.0)
	_room_light(root, Vector3(0.0, 3.4, 8.0), 1.5, 8.0)
	_record_building(Rect2(36.0, -45.0, 36.0, 18.0), Color(0.62, 0.27, 0.20), "图书馆", Color(0.33, 0.38, 0.38))


# ============================================================ 新清华学堂

func _build_new_xuetang() -> void:
	var root := _new_root("NewTsinghuaXuetang", Vector3(83.0, 0.0, 38.0))
	var g := Geo.new(mats.d)
	var rc := Vector3(5.0, 0.0, -1.5)
	# plinth & main rotunda
	g.cyl("cream_stone", 12.95, 13.25, 0.9, Vector3(rc.x, 0.0, rc.z), 48)
	g.hollow_cyl("terracotta","plaster_cream",rc.x,rc.z,12.7,12.25,11.95,.85,17.35,-.327,.191,.85,5.01,104)
	# vertical fins wrapping the front of the rotunda
	for k in range(29):
		var a := deg_to_rad(-104.0 + float(k) * (208.0 / 28.0))
		if absf(a+.327)<.2:continue
		var r := 12.58
		g.box("terracotta_dark", Vector3(0.24, 16.1, 0.26), Vector3(rc.x + sin(a) * r, 8.95, rc.z + cos(a) * r), a)
	# horizontal rings / cornice
	g.torus("gold_soft", 12.72, 0.16, Vector3(rc.x, 10.15, rc.z), Basis.IDENTITY, 64, 8)
	g.torus("cream_stone", 12.80, 0.30, Vector3(rc.x, 17.45, rc.z), Basis.IDENTITY, 64, 8)
	g.cyl("cream_stone", 12.6, 12.9, 0.5, Vector3(rc.x, 17.20, rc.z), 48)
	g.sphere("roof_metal", 11.8, Vector3(rc.x, 17.65, rc.z), 0.27, 48, 14)
	g.sphere("gold", 0.30, Vector3(rc.x, 20.95, rc.z), 1.0, 14, 7)
	# fly tower
	g.box_b("terracotta_dark", -19.2, -7.22, 0.0, 27.0, -13.0, -2.2)
	g.box_b("cream_stone", -19.5, -5.9, 27.0, 27.6, -13.3, -1.9)
	for k in range(6):
		var fx := -17.6 + float(k) * 1.9
		Arch.window(g, fx, 20.6, -2.14, 0.62, 9.6, "glass_cool", "bronze", 0.0, 1, 0.09)
	for k in range(3):
		g.box("terracotta_dark", Vector3(13.4, 0.30, 0.22), Vector3(-12.7, 15.6 + float(k) * 2.2, -2.12))
	# west/east lower wings
	g.box_b("terracotta", 17.18, 19.2, 0.3, 10.4, -8.5, 6.8)
	g.box_b("cream_stone", 12.4, 19.4, 10.25, 10.75, -8.7, 7.0)
	for k in range(3):
		Arch.window(g, 19.24, 4.6, -5.6 + float(k) * 4.4, 2.0, 3.0, _pick_glass(k + 2), "bronze", PI * 0.5, 2, 0.10)
	
	# glass foyer
	g.box_b("cream_stone",-11.,13.,0.,.876,9.,14.6)
	g.hollow_box("glass_cool","glass_soft",-11.,13.,.65,10.15,9.2,14.6,.111,[-1.6,3.6,.65,5.19],[-2.6,4.6,.65,5.21])
	Interiors.foyer_new_xuetang(g)
	Interiors.hall_new_xuetang(g,rng)
	g.box_b("wood_dark", -10.4, 12.4, 10.15, 10.32, 8.9, 14.8)
	# curtain wall mullions — front
	for k in range(17):
		var mx := -10.6 + float(k) * (23.2 / 16.0)
		if absf(mx-1.)<2.6:g.box("bronze",Vector3(.11,4.9,.18),Vector3(mx,7.7,14.66))
		else:g.box("bronze", Vector3(0.11, 9.5, 0.18), Vector3(mx, 5.4, 14.66))
	for my: float in [1.1, 3.9, 6.7, 9.75]:
		if my>5.:g.box("bronze", Vector3(24.2, 0.12, 0.18), Vector3(1.0, my, 14.66))
		else:
			for side in [-1.,1.]:g.box("bronze",Vector3(9.5,.12,.18),Vector3(1.+side*7.35,my,14.66))
	for sx: float in [-1.0, 1.0]:
		for k in range(4):
			var mz := 9.4 + float(k) * 1.72
			g.box("bronze", Vector3(0.16, 9.5, 0.11), Vector3(1.0 + sx * 12.02, 5.4, mz))
		for my: float in [1.1, 3.9, 6.7, 9.75]:
			g.box("bronze", Vector3(0.16, 0.12, 5.5), Vector3(1.0 + sx * 12.02, my, 11.9))
	# glass canopy roof with copper fascia
	g.box_b("roof_metal", -13.2, 15.2, 10.35, 10.95, 8.2, 16.0)
	g.box_b("gold_soft", -13.25, 15.25, 10.82, 11.0, 16.0, 16.12)
	g.box_b("cream_stone", -13.2, 15.2, 10.25, 10.38, 8.2, 16.0)
	# entrance door & canopy columns
	Arch.portal(g,1.,.88,14.72,5.2,4.29,"bronze","wood_dark",0.,false,false)
	for cx: float in [-11.0, 13.0]:
		Arch.column(g, cx, 0.25, 15.55, 10.0, 0.25, "pale_stone", 12, "gold_soft")
	Arch.steps(g,1.,14.58,15.,.88,.147,.45,"cream_stone")
	# plaque on canopy fascia
	_add_plaque(root, "新清华学堂", Vector3(1.0, 10.66, 16.15), 5.6, 0.58, "plaque_blue", Color(0.96, 0.83, 0.52), 0.39)
	g.commit(root, "NewXuetangMesh")
	var o:=root.position
	_add_cyl_collider(o+Vector3(5.,.425,-1.5),12.51,.89)
	_add_box_collider(o+Vector3(1.,.42,11.89),Vector3(24.,.9,5.56))
	_add_ramp(o,1.,15.,14.58,.875,17.28,.01)
	for side in [-1.,1.]:
		_add_box_collider(o+Vector3(1.+side*7.29,5.,14.59),Vector3(9.39,10.,.22))
		_add_box_collider(o+Vector3(1.+side*11.96,5.,11.87),Vector3(.22,10.,5.4))
		_add_box_collider(o+Vector3(1.+side*7.75,4.,9.18),Vector3(8.53,8.,.23))
	for i in 64:
		var a:=(i+.5)*TAU/64.
		if absf(wrapf(a+.327,-PI,PI))<.191:continue
		_add_box_collider(o+Vector3(5.+sin(a)*12.28,4.,-1.5+cos(a)*12.28),Vector3(1.26,8.,.63),a)
	_add_rect_collider(63.8,75.76,25.,35.8,27.)
	_add_rect_collider(100.2,102.2,29.5,44.8,10.)
	_room_light(root,Vector3(1.,6.,12.),3.4,12.)
	_room_light(root,Vector3(5.,6.,-1.5),4.7,17.)
	for i in 5:
		var a:=i*TAU/5.
		_room_light(root,Vector3(5.+cos(a)*7.5,5.,-1.5+sin(a)*7.5),2.49,10.)
	_record_building(Rect2(64.0, 25.0, 38.0, 27.0), Color(0.72, 0.40, 0.29), "新清华学堂", Color(0.38, 0.56, 0.50))


# ============================================================ 水木清华

func _build_shuimu() -> void:
	var root := _new_root("ShuimuTsinghua", Vector3(-46.0, 0.0, -30.0))
	var g := Geo.new(mats.d)
	# marble platform & steps
	g.box_b("cream_stone", -4.45, 4.45, -0.28, 0.24, -3.0, 3.0)
	g.box_b("pale_stone", -4.3, 4.3, 0.24, 0.55, -2.9, 2.9)
	Arch.steps(g, 0.0, 2.9, 3.4, 0.55, 0.14, 0.34, "cream_stone")
	# balustrades around the platform (open at the stair)
	Arch.balustrade(g, Vector3(-4.15, 0.55, -2.78), Vector3(4.15, 0.55, -2.78), "pale_stone", 0.85, 2.05, true)
	Arch.balustrade(g, Vector3(-4.15, 0.55, -2.78), Vector3(-4.15, 0.55, 2.78), "pale_stone", 0.85, 1.85, true)
	Arch.balustrade(g, Vector3(4.15, 0.55, -2.78), Vector3(4.15, 0.55, 2.78), "pale_stone", 0.85, 1.85, true)
	for sx: float in [-1.0, 1.0]:
		Arch.balustrade(g, Vector3(sx * 4.15, 0.55, 2.78), Vector3(sx * 2.15, 0.55, 2.78), "pale_stone", 0.85, 1.0, true)
	# double-eaved pavilion
	Arch.pavilion(g, 0.0, 0.0, 0.55, 2.5, 3.8, 3.0, "cinnabar", "roof_green_glaze", "gold", 1.45, 1.0, true, "beam_painted")
	# hanging name board under the front eave
	_add_plaque(root, "水木清华", Vector3(0.0, 4.08, 2.98), 3.5, 0.80, "plaque_blue", Color(0.95, 0.82, 0.52), 0.53)
	for sx: float in [-1.0, 1.0]:
		g.cyl_between("gold_soft", Vector3(sx * 1.35, 4.48, 2.95), Vector3(sx * 1.35, 4.92, 2.95), 0.025, 6)
	g.commit(root, "ShuimuPavilionMesh")
	# walk-in pavilion: platform, balustrade (open at the stair) and the four columns
	var po := Vector3(-46.0, 0.0, -30.0)
	_col(po, -4.45, 4.45, 0.0, 0.55, -3.0, 3.0)
	_add_ramp(po, 0.0, 3.4, 2.9, 0.55, 2.9 + 4.0 * 0.34, 0.0)
	_col(po, -4.3, 4.3, 0.55, 1.5, -3.0, -2.62)
	_col(po, -4.3, -3.98, 0.55, 1.5, -2.62, 2.92)
	_col(po, 3.98, 4.3, 0.55, 1.5, -2.62, 2.92)
	_col(po, -4.3, -2.1, 0.55, 1.5, 2.62, 2.92)
	_col(po, 2.1, 4.3, 0.55, 1.5, 2.62, 2.92)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_add_cyl_collider(po + Vector3(sx * 2.5, 2.45, sz * 2.5), 0.30, 3.8)
	# covered corridor linking the pavilion with the west shore
	var croot := _new_root("ShuimuCorridor", Vector3(-56.6, 0.0, -31.35))
	var cg := Geo.new(mats.d)
	cg.box_b("cream_stone", -6.45, 6.45, -0.25, 0.42, -1.5, 1.5)
	var cx_list := [-6.0, -3.0, 0.0, 3.0, 6.0]
	for cx in cx_list:
		for sz: float in [-1.12, 1.12]:
			Arch.column(cg, cx, 0.42, sz, 3.05, 0.20, "cinnabar", 12, "gold_soft")
	cg.box_b("beam_painted", -6.45, 6.45, 3.34, 3.66, -1.28, -0.96)
	cg.box_b("beam_painted", -6.45, 6.45, 3.34, 3.66, 0.96, 1.28)
	for cx in cx_list:
		cg.box_b("beam_painted", cx - 0.14, cx + 0.14, 3.28, 3.64, -1.25, 1.25)
		cg.box_b("cinnabar_dark", cx - 0.14, cx + 0.14, 2.72, 3.0, -1.12, 1.12)
	# low benches along the back of the corridor
	for k in range(4):
		var bx := -4.5 + float(k) * 3.0
		cg.box_b("wood_mid", bx - 1.05, bx + 1.05, 0.86, 0.96, 0.72, 1.12)
		cg.box_b("cinnabar_dark", bx - 0.9, bx - 0.8, 0.42, 0.86, 0.86, 0.98)
		cg.box_b("cinnabar_dark", bx + 0.8, bx + 0.9, 0.42, 0.86, 0.86, 0.98)
	Arch.roof(cg, 13.7, 3.6, 3.95, 5.15, "roof_tile_gray", "cinnabar_dark", 0.58, 0.2, true)
	cg.commit(croot, "CorridorMesh")
	# open-sided corridor: raised deck with a gentle ramp either side, two rows of columns, benches
	var co := Vector3(-56.6, 0.0, -31.35)
	_col(co, -6.45, 6.45, 0.0, 0.42, -1.5, 1.5)
	_add_ramp(co, 0.0, 12.5, -1.5, 0.42, -2.35, 0.0)
	_add_ramp(co, 0.0, 12.5, 1.5, 0.42, 2.35, 0.0)
	for cx2: float in [-6.0, -3.0, 0.0, 3.0, 6.0]:
		for sz2: float in [-1.12, 1.12]:
			_add_cyl_collider(co + Vector3(cx2, 1.95, sz2), 0.22, 3.1)
	_col(co, -5.6, 5.6, 0.42, 0.98, 0.68, 1.16)


# ============================================================ 工字厅

func _build_gongzi() -> void:
	var root := _new_root("Gongziting", Vector3(-90.0, 0.0, -26.0))
	var g := Geo.new(mats.d)
	var floor_y := 0.45
	# plinth & central steps
	g.box_b("light_stone", -16.6, 16.6, 0.0, floor_y, -9.6, 10.3)
	Arch.steps(g, 0.0, 10.3, 6.4, floor_y, 0.15, 0.5, "cream_stone")
	# ---------- front hall (south bar of 工) — hollow, open toward the stem ----------
	g.hollow_box("wall_red", "plaster_cream", -16.0, 16.0, floor_y, 4.80, 3.6, 9.2, 0.40, [-1.35, 1.35, floor_y, 3.97], [-4.0, 4.0, floor_y, 4.42], [], [])
	g.box_b("pale_stone", -16.12, -1.35, floor_y, 1.32, 9.2, 9.32)
	g.box_b("pale_stone", 1.35, 16.12, floor_y, 1.32, 9.2, 9.32)
	g.box_b("pale_stone", -16.12, 16.12, floor_y, 1.32, 3.48, 3.6)
	g.box_b("pale_stone", -16.12, -16.0, floor_y, 1.32, 3.6, 9.2)
	g.box_b("pale_stone", 16.0, 16.12, floor_y, 1.32, 3.6, 9.2)
	g.box_b("wood_dark", -16.0, 16.0, 4.55, 5.05, 3.6, 9.2)
	# front veranda columns & beams
	for cx: float in [-15.0, -12.0, -9.0, -6.0, -3.0, 3.0, 6.0, 9.0, 12.0, 15.0]:
		Arch.column(g, cx, floor_y, 10.0, 4.25, 0.24, "cinnabar", 14, "gold_soft")
		g.box("gold_soft", Vector3(0.52, 0.20, 0.52), Vector3(cx, floor_y + 4.06, 10.0))
	g.box_b("beam_painted", -15.65, 15.65, 4.62, 4.98, 9.86, 10.14)
	g.box_b("cinnabar_dark", -15.5, 15.5, 4.30, 4.52, 9.88, 10.10)
	for cx: float in [-13.5, -10.5, -7.5, -4.5, 0.0, 4.5, 7.5, 10.5, 13.5]:
		g.box("gold_soft", Vector3(0.30, 0.24, 0.34), Vector3(cx, 4.62, 10.0))
	# central doorway (timber surround, red lacquer leaves swung open) & lattice windows on the front wall
	Arch.portal(g, 0.0, floor_y, 9.2, 2.6, 3.30, "wood_dark", "cinnabar", 0.0, false, false)
	g.box_b("gold_soft", -1.66, 1.66, 4.09, 4.23, 9.20, 9.30)
	# —— interior: three linked halls of the 工 plan ——
	Interiors.hall_gongzi(g, rng)
	for wx: float in [-13.5, -10.5, -7.5, -4.5, 4.5, 7.5, 10.5, 13.5]:
		Arch.window(g, wx, 2.85, 9.27, 2.0, 2.25, "glass_warm", "wood_dark", 0.0, 3, 0.13)
	# side windows of the front hall
	for sx: float in [-1.0, 1.0]:
		var ry := sx * PI * 0.5
		for wz: float in [5.1, 7.6]:
			Arch.window(g, sx * 16.06, 2.9, wz, 1.55, 2.1, _pick_glass(int(wz) + 1), "wood_dark", ry, 2, 0.12)
	# plaque
	_add_plaque(root, "工字厅", Vector3(0.0, 4.46, 9.52), 3.5, 0.76, "plaque_blue", Color(0.95, 0.82, 0.52), 0.50)
	# front roof
	g.push(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 6.75)))
	Arch.roof(g, 33.2, 8.3, 4.98, 7.25, "roof_tile_gray", "wall_red", 1.15, 0.22, true)
	g.pop()
	for sx: float in [-1.0, 1.0]:
		g.box("roof_tile_gray", Vector3(0.42, 0.62, 0.44), Vector3(sx * 16.5, 7.55, 6.75))
		g.cyl_between("roof_tile_gray", Vector3(sx * 16.5, 7.65, 6.75), Vector3(sx * 16.95, 7.98, 6.75), 0.15, 8)
	# ---------- back hall (north bar) — hollow, open toward the stem ----------
	g.hollow_box("wall_red", "plaster_cream", -15.0, 15.0, floor_y, 4.85, -9.2, -3.6, 0.40, [-4.0, 4.0, floor_y, 4.45], [], [], [])
	g.box_b("pale_stone", -15.12, 15.12, floor_y, 1.32, -9.32, -9.2)
	g.box_b("pale_stone", -15.12, -4.0, floor_y, 1.32, -3.6, -3.48)
	g.box_b("pale_stone", 4.0, 15.12, floor_y, 1.32, -3.6, -3.48)
	g.box_b("pale_stone", -15.12, -15.0, floor_y, 1.32, -9.2, -3.6)
	g.box_b("pale_stone", 15.0, 15.12, floor_y, 1.32, -9.2, -3.6)
	g.box_b("wood_dark", -15.0, 15.0, 4.60, 5.10, -9.2, -3.6)
	for bx: float in [-12.0, -8.0, -4.0, 0.0, 4.0, 8.0, 12.0]:
		for sz: float in [-9.5, -3.2]:
			g.box_b("wood_dark", bx - 0.18, bx + 0.18, floor_y, 4.65, sz - 0.16, sz + 0.16)
	for bx: float in [-12.0, -8.0, -4.0, 4.0, 8.0, 12.0]:
		Arch.window(g, bx, 2.9, -9.27, 2.1, 2.3, _pick_glass(int(absf(bx))), "wood_dark", PI, 3, 0.13)
	Arch.window(g, 0.0, 2.8, -9.27, 2.2, 2.5, "glass_warm", "wood_dark", PI, 2, 0.14)
	for sx: float in [-1.0, 1.0]:
		var ry2 := sx * PI * 0.5
		for wz: float in [-7.7, -5.1]:
			Arch.window(g, sx * 15.06, 2.9, wz, 1.55, 2.1, _pick_glass(int(absf(wz))), "wood_dark", ry2, 2, 0.12)
	g.push(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -6.45)))
	Arch.roof(g, 31.2, 8.1, 5.02, 7.25, "roof_tile_gray", "wall_red", 1.1, 0.22, true)
	g.pop()
	for sx: float in [-1.0, 1.0]:
		g.box("roof_tile_gray", Vector3(0.42, 0.62, 0.44), Vector3(sx * 15.5, 7.55, -6.45))
		g.cyl_between("roof_tile_gray", Vector3(sx * 15.5, 7.65, -6.45), Vector3(sx * 15.95, 7.98, -6.45), 0.15, 8)
	# ---------- connecting stem hall — an open tube linking both halls ----------
	g.hollow_box("wall_red", "plaster_cream", -4.4, 4.4, floor_y, 5.02, -4.0, 4.0, 0.40, [-4.4, 4.4, floor_y, 5.05], [-4.4, 4.4, floor_y, 5.05], [], [])
	g.box_b("pale_stone", -4.52, -4.4, floor_y, 1.32, -3.6, 3.6)
	g.box_b("pale_stone", 4.4, 4.52, floor_y, 1.32, -3.6, 3.6)
	for sx: float in [-1.0, 1.0]:
		for wz: float in [-2.4, 0.0, 2.4]:
			Arch.window(g, sx * 4.46, 2.9, wz, 1.65, 2.3, _pick_glass(int(absf(wz)) + 2), "wood_dark", sx * PI * 0.5, 2, 0.12)
	Arch.roof(g, 12.0, 9.4, 5.05, 6.95, "roof_tile_gray", "wall_red", 0.95, 0.2, false)
	# rear porch columns
	for cx: float in [-12.0, -8.0, -4.0, 0.0, 4.0, 8.0, 12.0]:
		Arch.column(g, cx, floor_y, -9.42, 4.2, 0.22, "cinnabar", 12, "gold_soft")
	g.box_b("beam_painted", -15.2, 15.2, 4.60, 4.94, -9.56, -9.28)
	g.commit(root, "GongzitingMesh")
	# —— collision: plinth, entrance ramp, shell walls of the three halls, veranda columns, furniture ——
	var o := Vector3(-90.0, 0.0, -26.0)
	_col(o, -16.6, 16.6, 0.0, floor_y, -9.6, 10.3)
	_add_ramp(o, 0.0, 6.4, 10.3, floor_y, 10.3 + 3.0 * 0.5, 0.0)
	_col(o, -16.0, -1.35, floor_y, 4.1, 8.8, 9.2)
	_col(o, 1.35, 16.0, floor_y, 4.1, 8.8, 9.2)
	_col(o, -16.0, -15.6, floor_y, 4.1, 4.0, 8.8)
	_col(o, 15.6, 16.0, floor_y, 4.1, 4.0, 8.8)
	_col(o, -16.0, -4.0, floor_y, 4.1, 3.6, 4.0)
	_col(o, 4.0, 16.0, floor_y, 4.1, 3.6, 4.0)
	_col(o, -4.4, -4.0, floor_y, 4.4, -4.0, 4.0)
	_col(o, 4.0, 4.4, floor_y, 4.4, -4.0, 4.0)
	_col(o, -15.0, -4.0, floor_y, 4.4, -4.0, -3.6)
	_col(o, 4.0, 15.0, floor_y, 4.4, -4.0, -3.6)
	_col(o, -15.0, -14.6, floor_y, 4.4, -8.8, -4.0)
	_col(o, 14.6, 15.0, floor_y, 4.4, -8.8, -4.0)
	_col(o, -15.0, 15.0, floor_y, 4.4, -9.2, -8.8)
	for cx2: float in [-15.0, -12.0, -9.0, -6.0, -3.0, 3.0, 6.0, 9.0, 12.0, 15.0]:
		_col(o, cx2 - 0.28, cx2 + 0.28, floor_y, 4.7, 9.72, 10.28)
	for cx2: float in [-12.0, -8.0, -4.0, 0.0, 4.0, 8.0, 12.0]:
		_col(o, cx2 - 0.26, cx2 + 0.26, floor_y, 4.6, -9.68, -9.16)
	_col(o, -3.0, 3.0, floor_y, 1.75, 4.6, 6.9)
	_col(o, -4.45, 4.45, floor_y, 1.35, -7.4, -5.4)
	for sx: float in [-1.0, 1.0]:
		_col(o, sx * 12.6 - 0.4, sx * 12.6 + 0.4, floor_y, 1.55, -7.95, -4.85)
		_col(o, sx * 10.2 - 1.1, sx * 10.2 + 1.1, 0.45, 1.8, -0.75, 0.75)
	# —— interior lighting: warm paper lanterns in every hall ——
	_room_light(root, Vector3(0.0, 3.3, 6.0), 2.2, 11.0, Color(1.0, 0.76, 0.52))
	_room_light(root, Vector3(-7.8, 3.3, 6.0), 1.8, 10.0, Color(1.0, 0.76, 0.52))
	_room_light(root, Vector3(7.8, 3.3, 6.0), 1.8, 10.0, Color(1.0, 0.76, 0.52))
	_room_light(root, Vector3(0.0, 3.3, 0.0), 2.0, 9.5, Color(1.0, 0.76, 0.52))
	_room_light(root, Vector3(0.0, 3.3, -6.4), 2.2, 11.0, Color(1.0, 0.76, 0.52))
	_room_light(root, Vector3(-9.5, 3.3, -6.4), 1.7, 10.0, Color(1.0, 0.76, 0.52))
	_room_light(root, Vector3(9.5, 3.3, -6.4), 1.7, 10.0, Color(1.0, 0.76, 0.52))
	_record_building(Rect2(-106.0, -35.5, 32.0, 19.7), Color(0.58, 0.27, 0.21), "工字厅", Color(0.32, 0.34, 0.35))


# ============================================================ 荷塘月色 · 近春园

func _build_lotus() -> void:
	# island pavilion
	var root := _new_root("LotusPavilion", Vector3(-120.0, 0.0, -113.8))
	var g := Geo.new(mats.d)
	g.box_b("cream_stone", -4.35, 4.35, -0.2, 0.24, -3.95, 3.95)
	g.box_b("pale_stone", -4.2, 4.2, 0.24, 0.55, -3.8, 3.8)
	Arch.steps(g, 0.0, 3.8, 3.3, 0.55, 0.14, 0.32, "cream_stone")
	Arch.balustrade(g, Vector3(-4.05, 0.55, -3.68), Vector3(4.05, 0.55, -3.68), "pale_stone", 0.85, 2.0, true)
	Arch.balustrade(g, Vector3(-4.05, 0.55, -3.68), Vector3(-4.05, 0.55, 3.68), "pale_stone", 0.85, 1.8, true)
	Arch.balustrade(g, Vector3(4.05, 0.55, -3.68), Vector3(4.05, 0.55, 3.68), "pale_stone", 0.85, 1.8, true)
	for sx: float in [-1.0, 1.0]:
		Arch.balustrade(g, Vector3(sx * 4.05, 0.55, 3.68), Vector3(sx * 2.05, 0.55, 3.68), "pale_stone", 0.85, 1.0, true)
	Arch.pavilion(g, 0.0, 0.0, 0.55, 2.3, 3.7, 3.2, "cinnabar", "roof_green_glaze", "gold", 1.42, 0.98, true, "beam_painted")
	_add_plaque(root, "荷塘月色", Vector3(0.0, 4.04, 2.78), 3.45, 0.80, "plaque_blue", Color(0.95, 0.82, 0.52), 0.53)
	for sx: float in [-1.0, 1.0]:
		g.cyl_between("gold_soft", Vector3(sx * 1.35, 4.44, 2.75), Vector3(sx * 1.35, 4.92, 2.75), 0.025, 6)
	g.commit(root, "LotusPavilionMesh")
	# walk-in pavilion: platform, balustrade (open at the stair) and the four columns
	var po := Vector3(-120.0, 0.0, -113.8)
	_col(po, -4.35, 4.35, 0.0, 0.55, -3.95, 3.95)
	_add_ramp(po, 0.0, 3.3, 3.8, 0.55, 3.8 + 4.0 * 0.32, 0.0)
	_col(po, -4.2, 4.2, 0.55, 1.5, -3.95, -3.54)
	_col(po, -4.3, -3.88, 0.55, 1.5, -3.54, 3.85)
	_col(po, 3.88, 4.3, 0.55, 1.5, -3.54, 3.85)
	_col(po, -4.3, -2.0, 0.55, 1.5, 3.52, 3.85)
	_col(po, 2.0, 4.3, 0.55, 1.5, 3.52, 3.85)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_add_cyl_collider(po + Vector3(sx * 2.3, 2.4, sz * 2.3), 0.30, 3.7)

	# arched stone bridge linking the south bank with the island
	var b := Geo.new(mats.d)
	var bx := -120.0
	var z_s := -82.3
	var z_m := -92.3
	var z_n := -102.3
	var y_end := 0.085
	var y_apex := 1.32
	var run := 10.0
	var rise := y_apex - y_end
	var ang := atan2(rise, run)
	var ramp_len := sqrt(run * run + rise * rise) + 0.14
	var deck_t := 0.34
	var top_mid_y := (y_end + y_apex) * 0.5
	var cy := top_mid_y - deck_t * 0.5 * cos(ang)
	for south: bool in [true, false]:
		var zc := (z_s + z_m) * 0.5 if south else (z_n + z_m) * 0.5
		var rx := ang if south else -ang
		b.box("pale_stone", Vector3(3.6, deck_t, ramp_len), Vector3(bx, cy, zc), 0.0, rx, 0.0)
		for sx: float in [-1.0, 1.0]:
			b.box("cream_stone", Vector3(0.30, 0.44, ramp_len + 0.05), Vector3(bx + sx * 1.68, cy - 0.05, zc), 0.0, rx, 0.0)
			b.box("pale_stone", Vector3(0.14, 0.13, ramp_len + 0.02), Vector3(bx + sx * 1.72, top_mid_y + 0.98, zc), 0.0, rx, 0.0)
			b.box("pale_stone", Vector3(0.09, 0.09, ramp_len + 0.02), Vector3(bx + sx * 1.72, top_mid_y + 0.52, zc), 0.0, rx, 0.0)
		# newel posts and balusters
		for ti in range(7):
			var t := float(ti) / 6.0
			var zp := lerpf(z_s, z_m, t) if south else lerpf(z_n, z_m, t)
			var yp := lerpf(y_end, y_apex, t) - 0.04
			for sx: float in [-1.0, 1.0]:
				b.box("pale_stone", Vector3(0.22, 1.08, 0.22), Vector3(bx + sx * 1.72, yp + 0.54, zp))
				b.sphere("pale_stone", 0.16, Vector3(bx + sx * 1.72, yp + 1.18, zp), 1.0, 10, 5)
		for ti in range(1, 10):
			var t2 := float(ti) / 10.0
			var zp2 := lerpf(z_s, z_m, t2) if south else lerpf(z_n, z_m, t2)
			var yp2 := lerpf(y_end, y_apex, t2) + 0.12
			for sx: float in [-1.0, 1.0]:
				b.box("pale_stone", Vector3(0.08, 0.78, 0.08), Vector3(bx + sx * 1.72, yp2 + 0.39, zp2))
		# staggered collider matching the ramp deck
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(3.55, deck_t, ramp_len)
		cs.shape = shape
		body.position = Vector3(bx, cy, zc)
		body.rotation.x = rx
		body.add_child(cs)
		colliders_root.add_child(body)
	# piers standing in the water
	for pz: float in [-84.9, -88.9, -95.7, -99.7]:
		var top_y := y_end + (z_s - pz) / run * rise if pz < z_m else y_end + (pz - z_n) / run * rise
		b.box_b("cream_stone", bx - 1.6, bx + 1.6, -0.35, top_y - 0.10, pz - 0.5, pz + 0.5)
		b.box_b("pale_stone", bx - 1.85, bx + 1.85, -0.35, 0.05, pz - 0.66, pz + 0.66)
	# tall newel posts at both landings
	for pz: float in [-81.85, -102.75]:
		for sx: float in [-1.0, 1.0]:
			b.box("cream_stone", Vector3(0.55, 1.25, 0.55), Vector3(bx + sx * 2.05, 0.62, pz))
			b.box("pale_stone", Vector3(0.68, 0.14, 0.68), Vector3(bx + sx * 2.05, 1.31, pz))
			b.sphere("pale_stone", 0.24, Vector3(bx + sx * 2.05, 1.56, pz), 1.0, 12, 6)
	b.commit(buildings_root, "LotusBridgeMesh")


# ============================================================ 主楼

func _star(g: Geo, cx: float, cy: float, z: float, r_outer: float, r_inner: float, mat: String) -> void:
	var c := Vector3(cx, cy, z)
	for k in range(10):
		var a0 := deg_to_rad(90.0 - float(k) * 36.0)
		var a1 := deg_to_rad(90.0 - float(k + 1) * 36.0)
		var r0 := r_outer if k % 2 == 0 else r_inner
		var r1 := r_outer if (k + 1) % 2 == 0 else r_inner
		var p0 := Vector3(cx + cos(a0) * r0, cy + sin(a0) * r0, z)
		var p1 := Vector3(cx + cos(a1) * r1, cy + sin(a1) * r1, z)
		g.tri(mat, c, p0, p1)


func _build_main_building() -> void:
	var root := _new_root("MainBuilding", Vector3(160.0, 0.0, 12.0))
	var g := Geo.new(mats.d)
	# grand podium and steps
	g.box_b("cream_stone", -54.8, 54.8, 0.0, 0.9, -10.8, 14.9)
	g.box_b("light_stone", -54.3, 54.3, 0.9, 1.5, -10.6, 14.55)
	Arch.steps(g, 0.0, 14.55, 33.0, 1.5, 0.1875, 0.78, "cream_stone")
	# wing podium balustrades
	for sx: float in [-1.0, 1.0]:
		var ax := sx * 18.2
		var bx2 := sx * 53.8
		Arch.balustrade(g, Vector3(ax, 1.5, 14.28), Vector3(bx2, 1.5, 14.28), "pale_stone", 0.86, 3.0, true)
		Arch.balustrade(g, Vector3(sx * 53.8, 1.5, -10.3), Vector3(sx * 53.8, 1.5, 14.28), "pale_stone", 0.86, 3.0, true)
	# wings
	var rows := [4.30, 8.40, 12.50, 16.60, 20.60]
	var idx := 0
	for sx: float in [-1.0, 1.0]:
		var wx1 := sx * 12.0
		var wx2 := sx * 52.0
		g.box_b("main_stone", wx1, wx2, 1.5, 23.5, -10.0, 10.0)
		g.box_b("pale_stone", wx1, wx2, 1.5, 2.70, -10.12, 10.12)
		g.box_b("pale_stone", minf(wx1, wx2) - 0.35, maxf(wx1, wx2) + 0.35, 22.75, 23.5, -10.35, 10.35)
		for band_y: float in [6.25, 10.35, 14.45, 18.55]:
			g.box_b("pale_stone", minf(wx1, wx2) - 0.08, maxf(wx1, wx2) + 0.08, band_y, band_y + 0.15, -10.1, 10.1)
		# end pavilion cornice
		g.box_b("pale_stone", sx * 49.9 - 3.5, sx * 49.9 + 3.5, 23.5, 24.15, -10.6, 10.6)
		g.box_b("main_stone", sx * 49.9 - 3.2, sx * 49.9 + 3.2, 24.15, 24.55, -10.3, 10.3)
		# corner pilasters
		for px: float in [sx * 51.35, sx * 12.65]:
			g.box_b("pale_stone", px - 0.36, px + 0.36, 2.70, 22.75, 10.0, 10.18)
			g.box_b("pale_stone", px - 0.36, px + 0.36, 2.70, 22.75, -10.18, -10.0)
		for pz: float in [-7.2, 7.2]:
			g.box_b("pale_stone", sx * 52.0, sx * 52.18, 2.70, 22.75, pz - 0.36, pz + 0.36)
		# wing windows: front, back and sides
		for k in range(11):
			var wx: float = sx * (14.5 + float(k) * 3.5)
			for ri in range(rows.size()):
				Arch.window(g, wx, rows[ri], 10.07, 1.95, 2.55, _pick_glass(idx), "pale_stone", 0.0, 2, 0.14)
				idx += 1
				Arch.window(g, wx, rows[ri], -10.07, 1.95, 2.55, _pick_glass(idx + 2), "pale_stone", PI, 2, 0.14)
				idx += 1
		for k in range(5):
			var wz := -7.2 + float(k) * 3.6
			for ri in range(rows.size()):
				Arch.window(g, sx * 52.07, rows[ri], wz, 1.75, 2.55, _pick_glass(idx), "pale_stone", sx * PI * 0.5, 2, 0.14)
				idx += 1
		# wing roof
		g.push(Transform3D(Basis.IDENTITY, Vector3(sx * 32.0, 0.0, 0.0)))
		Arch.roof(g, 40.0, 20.4, 23.5, 25.15, "roof_slate", "main_stone", 0.5, 0.2, true)
		g.pop()
	# central lower block — hollow lobby with the doorway cut through the front wall
	g.hollow_box("main_stone", "plaster_cream", -13.0, 13.0, 1.5, 23.5, -12.0, 10.0, 0.60, [-1.85, 1.85, 1.5, 5.52], [], [], [])
	g.box_b("pale_stone", -13.08, -1.85, 1.5, 2.70, 10.0, 10.08)
	g.box_b("pale_stone", 1.85, 13.08, 1.5, 2.70, 10.0, 10.08)
	g.box_b("pale_stone", -13.08, 13.08, 1.5, 2.70, -12.08, -12.0)
	g.box_b("pale_stone", -13.08, -13.0, 1.5, 2.70, -12.0, 10.0)
	g.box_b("pale_stone", 13.0, 13.08, 1.5, 2.70, -12.0, 10.0)
	g.box_b("pale_stone", -13.4, 13.4, 22.75, 23.5, -12.4, 10.4)
	# portico columns
	var col_x := [-15.3, -10.9, -6.5, -2.2, 2.2, 6.5, 10.9, 15.3]
	for cx in col_x:
		g.box_b("cream_stone", cx - 1.1, cx + 1.1, 1.5, 2.55, 12.9, 15.1)
		g.box_b("pale_stone", cx - 1.25, cx + 1.25, 2.55, 2.75, 12.75, 15.25)
		Arch.column(g, cx, 2.75, 14.0, 16.36, 0.94, "pale_stone", 20, "gold_soft")
	# main entrance behind the portico — an open portal into the central lobby
	Arch.portal(g, 0.0, 1.5, 10.0, 3.2, 3.8, "cream_stone", "wood_dark", 0.0, true, false)
	# —— interior: marble lobby with coffered ceiling and motto wall ——
	Interiors.hall_main(g, rng)
	# entablature & cornice
	g.box_b("pale_stone", -17.3, 17.3, 19.11, 19.78, 10.6, 17.6)
	g.box_b("main_stone", -17.5, 17.5, 19.78, 20.36, 10.5, 17.8)
	g.box_b("pale_stone", -18.7, 18.7, 20.36, 20.78, 10.2, 18.45)
	g.box_b("pale_stone", -17.2, 17.2, 20.50, 20.64, 10.6, 17.5)
	for i in range(30):
		var tx := -16.8 + float(i) * (33.6 / 29.0)
		g.box("cream_stone", Vector3(0.26, 0.24, 0.12), Vector3(tx, 20.07, 17.84))
	Arch.balustrade(g, Vector3(-17.6, 20.78, 17.9), Vector3(17.6, 20.78, 17.9), "pale_stone", 0.88, 2.5, false)
	_add_plaque(root, "主楼", Vector3(0.0, 20.07, 17.9), 5.4, 0.60, "plaque_blue", Color(0.95, 0.82, 0.52), 0.38)
	# central tower
	g.box_b("main_stone", -11.0, 11.0, 20.9, 44.5, -12.0, 10.5)
	g.box_b("pale_stone", -11.3, 11.3, 20.78, 21.25, -12.3, 10.8)
	for px: float in [-10.2, -6.0, -2.0, 2.0, 6.0, 10.2]:
		g.box_b("pale_stone", px - 0.56, px + 0.56, 21.25, 43.85, 10.5, 10.74)
		g.box_b("gold_soft", px - 0.68, px + 0.68, 43.25, 43.80, 10.5, 10.80)
	for ri in range(4):
		var wy2: float = 23.25 + float(ri) * 3.95
		for bx2: float in [-8.1, -4.0, 4.0, 8.1]:
			Arch.window(g, bx2, wy2, 10.58, 1.8, 2.45, _pick_glass(idx + int(bx2) + ri), "pale_stone", 0.0, 2, 0.15)
			idx += 1
	# clock on the tower
	_round_window(g, 0.0, 39.40, 10.76, 2.86, "clock_face", "gold", 0.0, true)
	_clock_hands(g, 0.0, 39.40, 11.04, 1.55, 2.15, 302.0, 58.0)
	# tower crown
	g.box_b("pale_stone", -12.3, 12.3, 44.2, 45.1, -13.2, 11.8)
	g.box_b("cream_stone", -12.7, 12.7, 44.8, 45.25, -13.6, 12.2)
	# setback upper tier
	g.box_b("main_stone", -8.0, 8.0, 45.1, 53.5, -9.2, 7.2)
	g.box_b("pale_stone", -8.15, 8.15, 45.1, 45.75, -9.35, 7.35)
	g.box_b("pale_stone", -8.7, 8.7, 52.95, 53.6, -9.9, 7.9)
	for px: float in [-7.2, 7.2]:
		g.box_b("pale_stone", px - 0.42, px + 0.42, 45.75, 52.95, 7.2, 7.42)
	for bx3: float in [-5.0, -2.5, 0.0, 2.5, 5.0]:
		Arch.window(g, bx3, 49.25, 7.28, 0.98, 5.35, "glass_cool", "pale_stone", 0.0, 2, 0.12)
	for sx: float in [-1.0, 1.0]:
		for wz: float in [-4.6, -1.0, 2.6]:
			Arch.window(g, sx * 8.07, 49.25, wz, 1.1, 4.9, _pick_glass(idx), "pale_stone", sx * PI * 0.5, 2, 0.12)
	# octagonal crown, spire and red star
	g.torus("gold", 3.55, 0.22, Vector3(0.0, 54.55, -1.0), Basis.IDENTITY, 40, 8)
	g.cyl("cream_stone", 2.7, 3.45, 4.0, Vector3(0.0, 54.7, -1.0), 8)
	g.torus("gold", 2.85, 0.18, Vector3(0.0, 58.0, -1.0), Basis.IDENTITY, 36, 8)
	g.cyl("roof_metal", 0.09, 2.55, 6.7, Vector3(0.0, 58.5, -1.0), 8)
	g.torus("gold_soft", 1.35, 0.10, Vector3(0.0, 62.15, -1.0), Basis.IDENTITY, 24, 6)
	g.cyl("metal_lamp", 0.07, 0.09, 1.7, Vector3(0.0, 65.0, -1.0), 8)
	_star(g, 0.0, 66.55, -0.84, 3.05, 1.25, "gold_soft")
	_star(g, 0.0, 66.55, -0.74, 2.65, 1.08, "star_red")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-9.0, 7.0]:
			g.box("pale_stone", Vector3(0.85, 1.7, 0.85), Vector3(sx * 7.4, 53.55 + 0.85, sz * 1.0 + 0.0))
			g.sphere("gold_soft", 0.34, Vector3(sx * 7.4, 55.50, sz), 1.0, 12, 6)
	g.commit(root, "MainBuildingMesh")
	_label(root, "自 强 不 息    厚 德 载 物", Vector3(0.0, 4.28, -10.94), 0.44, Color(0.96, 0.84, 0.52), "serif_bold")
	_label(root, "清 华 大 学 主 楼", Vector3(0.0, 3.12, -10.94), 0.28, Color(0.95, 0.86, 0.64), "serif_bold")
	# —— collision: podium tiers, front steps ramp, portico pedestals, lobby shell, columns, desk, cases ——
	var o := Vector3(160.0, 0.0, 12.0)
	_col(o, -54.8, 54.8, 0.0, 0.9, -10.8, 14.9)
	_col(o, -54.3, 54.3, 0.9, 1.5, -10.6, 14.55)
	_add_ramp(o, 0.0, 33.0, 14.55, 1.5, 14.55 + 8.0 * 0.78, 0.0)
	for cx2: float in [-15.3, -10.9, -6.5, -2.2, 2.2, 6.5, 10.9, 15.3]:
		_col(o, cx2 - 1.15, cx2 + 1.15, 1.5, 4.0, 12.85, 15.15)
	_col(o, -13.0, -1.74, 1.5, 5.6, 9.4, 10.0)
	_col(o, 1.74, 13.0, 1.5, 5.6, 9.4, 10.0)
	_col(o, -13.0, 13.0, 1.5, 5.6, -12.0, -11.4)
	_col(o, -13.0, -12.4, 1.5, 5.6, -11.4, 9.4)
	_col(o, 12.4, 13.0, 1.5, 5.6, -11.4, 9.4)
	for sx: float in [-1.0, 1.0]:
		for cz2: float in [-2.6, 2.4]:
			_col(o, sx * 4.6 - 0.95, sx * 4.6 + 0.95, 1.5, 6.0, cz2 - 0.95, cz2 + 0.95)
		_col(o, sx * 9.9 - 0.92, sx * 9.9 + 0.92, 1.5, 3.1, 4.6 - 0.42, 4.6 + 0.42)
		_col(o, sx * 9.9 - 0.92, sx * 9.9 + 0.92, 1.5, 3.1, -5.0 - 0.42, -5.0 + 0.42)
	_col(o, 1.4, 8.6, 1.5, 2.6, -8.3, -7.2)
	_col(o, -4.65, 4.65, 1.5, 5.0, -11.4, -10.95)
	# —— interior lighting ——
	_room_light(root, Vector3(0.0, 5.4, 1.0), 3.2, 17.0)
	_room_light(root, Vector3(-7.8, 5.2, 1.0), 2.0, 13.0)
	_room_light(root, Vector3(7.8, 5.2, 1.0), 2.0, 13.0)
	_room_light(root, Vector3(-7.8, 5.2, -6.0), 2.0, 13.0)
	_room_light(root, Vector3(7.8, 5.2, -6.0), 2.0, 13.0)
	_room_light(root, Vector3(0.0, 4.0, 8.4), 1.5, 9.0)
	_record_building(Rect2(108.0, 1.0, 104.0, 21.0), Color(0.76, 0.69, 0.56), "主楼", Color(0.36, 0.43, 0.43))


# ============================================================ 紫荆学生公寓 & 紫荆园

func _dorm_building(cx: float, cz: float, body_mat: String, accent_mat: String, floors: int, balcony_dir: float, title: String, map_color: Color) -> void:
	var root := _new_root("Dorm_" + title, Vector3(cx, 0.0, cz))
	var g := Geo.new(mats.d)
	var body_h := float(floors) * 3.05
	var top_y := 0.5 + body_h
	# plinth as perimeter strips so the lobby floor stays open
	g.box_b("cream_stone", -11.3, -1.45, 0.0, 0.55, 6.5, 6.8)
	g.box_b("cream_stone", 1.45, 11.3, 0.0, 0.55, 6.5, 6.8)
	g.box_b("cream_stone", -11.3, 11.3, 0.0, 0.55, -6.8, -6.5)
	g.box_b("cream_stone", -11.3, -11.0, 0.0, 0.55, -6.5, 6.5)
	g.box_b("cream_stone", 11.0, 11.3, 0.0, 0.55, -6.5, 6.5)
	# hollow body with the doorway cut through the south wall
	g.hollow_box(body_mat, "plaster_cream", -11.0, 11.0, 0.5, top_y, -6.5, 6.5, 0.40, [-1.45, 1.45, 0.5, 3.72], [], [], [])
	g.box_b("pale_stone", -11.14, -1.45, 0.5, 1.28, 6.5, 6.64)
	g.box_b("pale_stone", 1.45, 11.14, 0.5, 1.28, 6.5, 6.64)
	g.box_b("pale_stone", -11.14, 11.14, 0.5, 1.28, -6.64, -6.5)
	g.box_b("pale_stone", -11.14, -11.0, 0.5, 1.28, -6.5, 6.5)
	g.box_b("pale_stone", 11.0, 11.14, 0.5, 1.28, -6.5, 6.5)
	# parapet & vertical accent strips
	g.box_b(accent_mat, -11.15, 11.15, top_y - 0.45, top_y + 0.12, -6.66, 6.66)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			g.box_b(accent_mat, sx * 10.35 - 0.45, sx * 10.35 + 0.45, 1.28, top_y - 0.45, sz * 6.5, sz * 6.68)
	for sz: float in [-1.0, 1.0]:
		var strip_y0: float = 3.90 if sz > 0.0 else 1.28
		g.box_b(accent_mat, -0.6, 0.6, strip_y0, top_y - 0.45, sz * 6.5, sz * 6.68)
	# roof slab & rooftop plant
	g.box_b("main_stone_dark", -10.8, 10.8, top_y + 0.02, top_y + 0.22, -6.3, 6.3)
	g.box_b(body_mat, -0.5, 5.5, top_y + 0.2, top_y + 2.25, -3.2, 0.6)
	g.box_b(accent_mat, -0.75, 5.75, top_y + 2.25, top_y + 2.46, -3.45, 0.85)
	g.cyl("pale_stone", 1.1, 1.1, 1.9, Vector3(-6.0, top_y + 0.2, -2.0), 16)
	g.box_b("cream_stone", -6.0, -2.6, top_y + 0.2, top_y + 0.95, 1.6, 2.8)
	g.box_b("cream_stone", -2.3, -1.0, top_y + 0.2, top_y + 0.85, 2.2, 3.2)
	# windows front & back
	var cols := [-7.4, -3.7, 0.0, 3.7, 7.4]
	var idx := 0
	for f in range(floors):
		var wy := 2.28 + float(f) * 3.05
		for c in cols:
			if not (f == 0 and absf(float(c)) < 0.1):
				Arch.window(g, c, wy, 6.56, 1.55, 1.68, _pick_glass(idx), "bronze", 0.0, 2, 0.10)
			idx += 1
			Arch.window(g, c, wy, -6.56, 1.55, 1.68, _pick_glass(idx + 3), "bronze", PI, 2, 0.10)
			idx += 1
	# side windows
	for sx: float in [-1.0, 1.0]:
		for f in range(floors):
			var wy2 := 2.28 + float(f) * 3.05
			for wz: float in [-2.7, 2.7]:
				Arch.window(g, sx * 11.06, wy2, wz, 1.3, 1.6, _pick_glass(idx), "bronze", sx * PI * 0.5, 1, 0.10)
				idx += 1
	# balconies on the courtyard side
	var s := balcony_dir
	for f in range(floors):
		var slab_top := 0.5 + float(f) * 3.05 + 0.05
		var z1 := minf(s * 6.5, s * 7.84)
		var z2 := maxf(s * 6.5, s * 7.84)
		g.box_b(accent_mat, -10.2, 10.2, slab_top - 0.15, slab_top, z1, z2)
		var zr := s * 7.78
		g.box("glass_cool", Vector3(20.1, 0.72, 0.045), Vector3(0.0, slab_top + 0.48, zr))
		g.box("bronze", Vector3(20.3, 0.07, 0.11), Vector3(0.0, slab_top + 0.88, zr))
		g.box("bronze", Vector3(20.2, 0.06, 0.09), Vector3(0.0, slab_top + 0.12, zr))
		for bi in range(13):
			var bx := -10.1 + float(bi) * (20.2 / 12.0)
			g.box("bronze", Vector3(0.065, 0.98, 0.07), Vector3(bx, slab_top + 0.49, zr))
		for sx: float in [-1.0, 1.0]:
			g.box("glass_cool", Vector3(0.045, 0.72, 1.2), Vector3(sx * 10.14, slab_top + 0.48, s * 7.16))
			g.box("bronze", Vector3(0.08, 0.07, 1.34), Vector3(sx * 10.2, slab_top + 0.88, s * 7.16))
			g.box("bronze", Vector3(0.08, 0.98, 0.08), Vector3(sx * 10.2, slab_top + 0.49, s * 6.56))
			g.box("bronze", Vector3(0.08, 0.98, 0.08), Vector3(sx * 10.2, slab_top + 0.49, s * 7.78))
	# entrance on the south side — glazed double door standing open into the lobby
	g.box_b(accent_mat, -2.7, 2.7, 3.55, 3.78, 6.5, 8.8)
	g.box("glass_cool", Vector3(5.1, 0.06, 2.1), Vector3(0.0, 3.80, 7.65))
	Arch.portal(g, 0.0, 0.5, 6.5, 2.5, 2.95, "cream_stone", "bronze", 0.0, false, true)
	g.box_b("floor_terrazzo", -1.5, 1.5, 0.48, 0.52, 6.06, 6.84)
	for sx: float in [-1.0, 1.0]:
		g.cyl("bronze", 0.07, 0.07, 3.12, Vector3(sx * 2.3, 0.44, 8.45), 8)
	_add_plaque(root, title, Vector3(0.0, 3.67, 8.83), 2.9, 0.42, "plaque_blue", Color(0.95, 0.82, 0.52), 0.27)
	# —— interior: lobby with lift doors, duty desk, parcel lockers and notices ——
	Interiors.hall_dorm(g, rng, accent_mat, int(cz))
	g.commit(root, "DormMesh")
	# —— collision: plinth, entry ramp, lobby shell, stair block, duty desk, sofa, lockers ——
	var o := Vector3(cx, 0.0, cz)
	_col(o, -11.3, 11.3, 0.0, 0.5, -6.8, 6.8)
	_add_ramp(o, 0.0, 4.6, 6.8, 0.5, 8.2, 0.0)
	_col(o, -11.0, -1.45, 0.5, 3.8, 6.1, 6.5)
	_col(o, 1.45, 11.0, 0.5, 3.8, 6.1, 6.5)
	_col(o, -11.0, 11.0, 0.5, 3.8, -6.5, -6.1)
	_col(o, -11.0, -10.6, 0.5, 3.8, -6.1, 6.1)
	_col(o, 10.6, 11.0, 0.5, 3.8, -6.1, 6.1)
	_col(o, 4.5, 8.5, 0.5, 2.7, -0.6, 3.2)
	_col(o, -8.6, -4.6, 0.5, 1.6, -4.2, -3.4)
	_col(o, 6.1, 8.4, 0.5, 1.25, -5.0, -4.15)
	_col(o, -10.6, -9.95, 0.5, 2.45, 2.3, 5.4)
	for sx: float in [-1.0, 1.0]:
		_add_cyl_collider(Vector3(cx + sx * 2.3, 2.0, cz + 8.45), 0.12, 3.2)
	# —— interior lighting ——
	_room_light(root, Vector3(-5.2, 2.7, 1.9), 2.2, 10.0)
	_room_light(root, Vector3(5.2, 2.7, 1.9), 2.2, 10.0)
	_room_light(root, Vector3(-5.2, 2.7, -2.2), 2.0, 10.0)
	_room_light(root, Vector3(5.2, 2.7, -2.2), 2.0, 10.0)
	_room_light(root, Vector3(0.0, 2.5, 5.0), 1.3, 7.0)
	_record_building(Rect2(cx - 11.0, cz - 6.5, 22.0, 13.0), map_color, title, Color(0.42, 0.30, 0.25))


func _build_dining_hall(cx: float, cz: float) -> void:
	var root := _new_root("ZijingDiningHall", Vector3(cx, 0.0, cz))
	var g := Geo.new(mats.d)
	g.box_b("cream_stone", -12.4, 12.4, 0.0, 0.5, -7.8, 7.8)
	# hollow body with the doorway cut through the glazed south front
	g.hollow_box("terracotta", "plaster_cream", -12.0, 12.0, 0.5, 13.4, -7.5, 7.5, 0.45, [-1.50, 1.50, 0.5, 4.12], [], [], [])
	for by: float in [4.55, 8.75, 13.05]:
		g.box_b("cream_stone", -12.18, 12.18, by, by + 0.38, -7.68, 7.68)
	g.box_b("cream_stone", -12.3, 12.3, 13.4, 13.85, -7.8, 7.8)
	g.box_b("main_stone_dark", -11.7, 11.7, 13.85, 14.05, -7.2, 7.2)
	# big glazed south front — pane by pane, with an open doorway in the middle
	g.box("glass_cool", Vector3(6.85, 10.6, 0.16), Vector3(-5.375, 6.55, 7.58))
	g.box("glass_cool", Vector3(6.85, 10.6, 0.16), Vector3(5.375, 6.55, 7.58))
	g.box("glass_cool", Vector3(3.9, 7.67, 0.16), Vector3(0.0, 8.015, 7.58))
	for k in range(12):
		var mx := -9.2 + float(k) * (18.4 / 11.0)
		if absf(mx) > 1.7:
			g.box("bronze", Vector3(0.14, 10.7, 0.22), Vector3(mx, 6.55, 7.68))
	for my: float in [1.3, 4.55, 6.6, 8.75, 10.4]:
		if my < 4.0:
			g.box("bronze", Vector3(7.35, 0.13, 0.22), Vector3(-5.575, my, 7.68))
			g.box("bronze", Vector3(7.35, 0.13, 0.22), Vector3(5.575, my, 7.68))
		else:
			g.box("bronze", Vector3(18.5, 0.13, 0.22), Vector3(0.0, my, 7.68))
	Arch.portal(g, 0.0, 0.5, 7.66, 2.7, 3.4, "bronze", "bronze", 0.0, false, true)
	# canopy & steps
	g.box_b("roof_metal", -6.8, 6.8, 4.25, 4.55, 7.5, 10.2)
	g.box_b("gold_soft", -6.85, 6.85, 4.42, 4.58, 10.2, 10.32)
	for sx: float in [-1.0, 1.0]:
		g.cyl("bronze", 0.11, 0.11, 3.9, Vector3(sx * 6.0, 0.42, 9.9), 10)
	Arch.steps(g, 0.0, 7.6, 10.0, 0.45, 0.15, 0.4, "cream_stone")
	# east/west wings with punched windows
	for sx: float in [-1.0, 1.0]:
		for f in range(3):
			for wz: float in [-4.4, 0.0, 4.4]:
				Arch.window(g, sx * 12.07, 2.85 + float(f) * 4.15, wz, 2.0, 2.3, _pick_glass(f + int(wz) + 2), "bronze", sx * PI * 0.5, 2, 0.12)
	# north facade
	for k in range(5):
		var bx := -8.0 + float(k) * 4.0
		for f in range(3):
			Arch.window(g, bx, 2.85 + float(f) * 4.15, -7.57, 2.0, 2.3, _pick_glass(k + f), "bronze", PI, 2, 0.12)
	# rooftop units
	g.box_b("terracotta_dark", -3.0, 4.0, 13.85, 16.0, -4.0, 0.8)
	g.cyl("pale_stone", 1.2, 1.2, 2.0, Vector3(7.5, 14.05, -3.0), 16)
	# —— interior: five serving stalls, round tables with stools, tray return ——
	Interiors.hall_dining(g, rng)
	# name plaque
	_add_plaque(root, "紫荆园", Vector3(0.0, 12.1, 7.72), 4.8, 1.0, "plaque_blue", Color(0.96, 0.83, 0.52), 0.62)
	g.commit(root, "DiningHallMesh")
	# —— collision: plinth, steps ramp, hall shell, counters, tables, canopy posts ——
	var o := Vector3(cx, 0.0, cz)
	_col(o, -12.4, 12.4, 0.0, 0.5, -7.8, 7.8)
	_add_ramp(o, 0.0, 10.0, 7.8, 0.5, 9.0, 0.0)
	_col(o, -12.0, -1.50, 0.5, 4.2, 7.05, 7.5)
	_col(o, 1.50, 12.0, 0.5, 4.2, 7.05, 7.5)
	_col(o, -12.0, 12.0, 0.5, 4.2, -7.5, -7.05)
	_col(o, -12.0, -11.55, 0.5, 4.2, -7.05, 7.05)
	_col(o, 11.55, 12.0, 0.5, 4.2, -7.05, 7.05)
	_col(o, -11.4, 11.4, 0.5, 2.1, -7.05, -4.45)
	for tx: float in [-8.2, -4.9, -1.6, 1.7, 5.0, 8.3]:
		for tz: float in [-1.4, 1.6, 4.6]:
			_col(o, tx - 0.92, tx + 0.92, 0.5, 1.55, tz - 0.92, tz + 0.92)
	_col(o, 8.4, 11.0, 0.5, 1.55, 4.55, 5.45)
	for sx: float in [-1.0, 1.0]:
		_add_cyl_collider(Vector3(cx + sx * 6.0, 2.1, cz + 9.9), 0.16, 3.9)
	# —— interior lighting ——
	_room_light(root, Vector3(-8.2, 3.5, 1.6), 2.2, 11.0)
	_room_light(root, Vector3(0.0, 3.5, 1.6), 2.4, 12.0)
	_room_light(root, Vector3(8.2, 3.5, 1.6), 2.2, 11.0)
	_room_light(root, Vector3(-4.9, 3.5, -1.4), 2.0, 11.0)
	_room_light(root, Vector3(5.0, 3.5, -1.4), 2.0, 11.0)
	_room_light(root, Vector3(-6.0, 3.2, -5.2), 1.8, 9.0)
	_room_light(root, Vector3(4.0, 3.2, -5.2), 1.8, 9.0)
	_room_light(root, Vector3(0.0, 2.8, 6.2), 1.4, 7.0)
	_record_building(Rect2(cx - 12.0, cz - 7.5, 24.0, 15.0), Color(0.74, 0.40, 0.29), "紫荆园", Color(0.44, 0.36, 0.30))


func _build_zijing() -> void:
	# south row (backs to the north road, balconies facing the courtyard)
	_dorm_building(146.0, -96.0, "terracotta", "cream_stone", 6, -1.0, "紫荆 1 号楼", Color(0.80, 0.46, 0.32))
	_dorm_building(172.0, -96.0, "main_stone", "white_stone", 5, -1.0, "紫荆 2 号楼", Color(0.76, 0.68, 0.54))
	_dorm_building(198.0, -96.0, "red_brick", "cream_stone", 6, -1.0, "紫荆 3 号楼", Color(0.62, 0.29, 0.22))
	# north row (balconies facing the courtyard)
	_build_dining_hall(146.0, -142.0)
	_dorm_building(172.0, -142.0, "terracotta_dark", "white_stone", 6, 1.0, "紫荆 5 号楼", Color(0.64, 0.35, 0.26))
	_dorm_building(198.0, -142.0, "cream_stone", "terracotta", 5, 1.0, "紫荆 6 号楼", Color(0.82, 0.76, 0.65))


# ============================================================ sports fields

func _flat_outline(mat: String, x1: float, x2: float, z1: float, z2: float, top: float, th: float = 0.12) -> void:
	_flat_rect(mat, x1, x2, z1, z1 + th, top)
	_flat_rect(mat, x1, x2, z2 - th, z2, top)
	_flat_rect(mat, x1, x1 + th, z1 + th, z2 - th, top)
	_flat_rect(mat, x2 - th, x2, z1 + th, z2 - th, top)


func _floodlight(g: Geo, x: float, z: float, face_yaw: float) -> void:
	g.cyl("metal_lamp", 0.20, 0.30, 15.5, Vector3(x, 0.0, z), 12)
	g.push_tr(Vector3(x, 15.7, z), face_yaw)
	g.box("metal_lamp", Vector3(3.8, 0.26, 0.34), Vector3.ZERO)
	for k in range(4):
		var lx := -1.4 + float(k) * 0.93
		g.box("lamp_glass", Vector3(0.78, 0.46, 0.16), Vector3(lx, -0.02, 0.22), 0.0, 0.32, 0.0)
		g.box("metal_lamp", Vector3(0.86, 0.08, 0.34), Vector3(lx, 0.26, 0.24), 0.0, 0.32, 0.0)
	g.pop()


func _sports_oval(g: Geo, c: Vector2, outer: Vector2, inner: Vector2, lane_factors: Array, pen_depth: float, pen_half_w: float, center_r: float, goal_z_half: float, goal_h: float) -> void:
	flat_geo.disc("track", c, outer, 0.054, 0.10, 96)
	flat_geo.disc("field", c, inner, 0.098, 0.10, 96)
	for f in lane_factors:
		var ff: float = f
		flat_geo.ellipse_ring("line_white", c, Vector2(outer.x * ff + 0.065, outer.y * ff + 0.065), Vector2(outer.x * ff - 0.065, outer.y * ff - 0.065), 0.060, 128)
	# halfway line, centre circle, penalty & goal areas
	_flat_rect("line_white", c.x - 0.065, c.x + 0.065, c.y - inner.y * 0.94, c.y + inner.y * 0.94, 0.103)
	flat_geo.ellipse_ring("line_white", c, Vector2(center_r + 0.065, center_r + 0.065), Vector2(center_r - 0.065, center_r - 0.065), 0.103, 72)
	flat_geo.disc("line_white", c, Vector2(0.3, 0.3), 0.105, 0.012, 12)
	for sx: float in [-1.0, 1.0]:
		var goalline := c.x + sx * (inner.x - 1.2)
		var xa := minf(goalline, goalline - sx * pen_depth)
		var xb := maxf(goalline, goalline - sx * pen_depth)
		_flat_outline("line_white", xa, xb, c.y - pen_half_w, c.y + pen_half_w, 0.103, 0.11)
		var ga := minf(goalline, goalline - sx * pen_depth * 0.36)
		var gb := maxf(goalline, goalline - sx * pen_depth * 0.36)
		_flat_outline("line_white", ga, gb, c.y - pen_half_w * 0.52, c.y + pen_half_w * 0.52, 0.103, 0.11)
		# goal frame
		var gx := goalline
		g.cyl("line_white", 0.075, 0.075, goal_h, Vector3(gx, 0.1, c.y - goal_z_half), 10)
		g.cyl("line_white", 0.075, 0.075, goal_h, Vector3(gx, 0.1, c.y + goal_z_half), 10)
		g.cyl_between("line_white", Vector3(gx, 0.1 + goal_h, c.y - goal_z_half - 0.06), Vector3(gx, 0.1 + goal_h, c.y + goal_z_half + 0.06), 0.075, 10)
		# back stanchions
		var back_x := gx - sx * 1.6
		g.cyl_between("line_white", Vector3(gx, 0.1 + goal_h, c.y - goal_z_half), Vector3(back_x, 0.1 + goal_h * 0.72, c.y - goal_z_half), 0.045, 8)
		g.cyl_between("line_white", Vector3(gx, 0.1 + goal_h, c.y + goal_z_half), Vector3(back_x, 0.1 + goal_h * 0.72, c.y + goal_z_half), 0.045, 8)
		g.cyl_between("line_white", Vector3(back_x, 0.1, c.y - goal_z_half), Vector3(back_x, 0.1 + goal_h * 0.72, c.y - goal_z_half), 0.045, 8)
		g.cyl_between("line_white", Vector3(back_x, 0.1, c.y + goal_z_half), Vector3(back_x, 0.1 + goal_h * 0.72, c.y + goal_z_half), 0.045, 8)
		g.cyl_between("line_white", Vector3(back_x, 0.1 + goal_h * 0.72, c.y - goal_z_half), Vector3(back_x, 0.1 + goal_h * 0.72, c.y + goal_z_half), 0.045, 8)


func _build_sports_fields() -> void:
	var g := Geo.new(mats.d)
	# — west playground —
	var cw := Vector2(-122.0, 62.0)
	var ow := Vector2(48.0, 30.0)
	var iw := Vector2(40.0, 22.5)
	_sports_oval(g, cw, ow, iw, [0.8611, 0.8889, 0.9167, 0.9444, 0.9722, 0.996], 15.0, 11.5, 6.2, 3.66, 2.34)
	map_data["tracks"].append({"c": cw, "outer": ow, "inner": iw})
	for p: Vector2 in [Vector2(-166.0, 34.0), Vector2(-78.0, 34.0), Vector2(-166.0, 90.0), Vector2(-78.0, 90.0)]:
		var yaw := atan2(cw.x - p.x, cw.y - p.y)
		_floodlight(g, p.x, p.y, yaw)
	# — Zijing playground —
	var cz := Vector2(62.0, -118.0)
	var oz := Vector2(38.0, 23.0)
	var iz := Vector2(31.0, 17.0)
	_sports_oval(g, cz, oz, iz, [0.8526, 0.8895, 0.9263, 0.9632, 0.998], 10.0, 8.8, 5.2, 3.0, 2.1)
	map_data["tracks"].append({"c": cz, "outer": oz, "inner": iz})
	for p: Vector2 in [Vector2(28.0, -137.0), Vector2(96.0, -137.0), Vector2(28.0, -99.0), Vector2(96.0, -99.0)]:
		var yaw2 := atan2(cz.x - p.x, cz.y - p.y)
		_floodlight(g, p.x, p.y, yaw2)
	g.commit(props_root, "SportsEquipment")


# ============================================================ boundary wall & south gate

func _build_boundary_wall() -> void:
	var wg := Geo.new(mats.d)
	var wx0 := -176.0
	var wx1 := 228.0
	var wz0 := -172.0
	var wz1 := 128.0
	var wh := 2.25
	# walls
	for seg: Array in [[wx0, -9.6, wz1], [9.6, wx1, wz1], [wx0, wx1, wz0]]:
		wg.box_b("red_brick", seg[0], seg[1], 0.0, wh, seg[2] - 0.25, seg[2] + 0.25)
		wg.box_b("pale_stone", seg[0], seg[1], wh, wh + 0.18, seg[2] - 0.42, seg[2] + 0.42)
	# east wall full height; west wall leaves a 20 m opening for 清华西门 (z 1.9 .. 22.1)
	wg.box_b("red_brick", wx1 - 0.25, wx1 + 0.25, 0.0, wh, wz0, wz1)
	wg.box_b("pale_stone", wx1 - 0.42, wx1 + 0.42, wh, wh + 0.18, wz0, wz1)
	for segz: Array in [[wz0, 1.9], [22.1, wz1]]:
		var gsz1: float = segz[0]
		var gsz2: float = segz[1]
		wg.box_b("red_brick", wx0 - 0.25, wx0 + 0.25, 0.0, wh, gsz1, gsz2)
		wg.box_b("pale_stone", wx0 - 0.42, wx0 + 0.42, wh, wh + 0.18, gsz1, gsz2)
	# pillars along the perimeter
	var nx := int((wx1 - wx0) / 12.0)
	for i in range(nx + 1):
		var px := wx0 + float(i) * 12.0
		for pz: float in [wz0, wz1]:
			if pz == wz1 and absf(px) < 12.0:
				continue
			_pillar(wg, px, pz)
	var nz := int((wz1 - wz0) / 12.0)
	for i in range(1, nz):
		var pz2 := wz0 + float(i) * 12.0
		for px2: float in [wx0, wx1]:
			if px2 == wx0 and pz2 > 0.5 and pz2 < 23.0:
				continue
			_pillar(wg, px2, pz2)
	# — south gate (closed iron gates) —
	var gz := wz1
	for sx: float in [-1.0, 1.0]:
		wg.box_b("red_brick", sx * 10.6 - 1.1, sx * 10.6 + 1.1, 0.0, 6.4, gz - 1.2, gz + 1.2)
		wg.box_b("pale_stone", sx * 10.6 - 1.3, sx * 10.6 + 1.3, 0.0, 0.9, gz - 1.36, gz + 1.36)
		wg.box_b("cream_stone", sx * 10.6 - 1.3, sx * 10.6 + 1.3, 4.4, 4.72, gz - 1.4, gz + 1.4)
		wg.box_b("pale_stone", sx * 10.6 - 1.35, sx * 10.6 + 1.35, 6.4, 7.15, gz - 1.45, gz + 1.45)
		wg.sphere("gold_soft", 0.32, Vector3(sx * 10.6, 7.5, gz), 1.0, 14, 7)
	wg.box_b("cream_stone", -11.8, 11.8, 7.15, 8.15, gz - 1.3, gz + 1.3)
	wg.box_b("pale_stone", -12.2, 12.2, 8.15, 8.45, gz - 1.55, gz + 1.55)
	wg.push(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, gz)))
	Arch.roof(wg, 25.2, 3.4, 8.45, 9.45, "roof_tile_gray", "wall_red", 0.3, 0.16, true)
	wg.pop()
	# plaque facing north (towards the campus)
	_add_plaque(self, "清华园", Vector3(0.0, 7.65, gz - 1.34), 6.4, 0.92, "plaque_blue", Color(0.95, 0.82, 0.52), 0.58, PI)
	wg.commit(buildings_root, "CampusWallMesh")
	# colliders along the boundary (west wall split at 清华西门)
	_add_box_collider(Vector3(wx0 - 0.8, 5.0, (wz0 + 1.9) * 0.5), Vector3(1.4, 10.0, 1.9 - wz0 + 1.4))
	_add_box_collider(Vector3(wx0 - 0.8, 5.0, (22.1 + wz1) * 0.5), Vector3(1.4, 10.0, wz1 - 22.1 + 1.4))
	_add_box_collider(Vector3(wx1 + 0.8, 5.0, -22.0), Vector3(1.4, 10.0, 300.0))
	_add_box_collider(Vector3(26.0, 5.0, wz0 - 0.8), Vector3(410.0, 10.0, 1.4))
	_add_box_collider(Vector3(-94.15,5.,wz1+.8),Vector3(169.7,10.,1.4))
	_add_box_collider(Vector3(120.15,5.,wz1+.8),Vector3(221.7,10.,1.4))


func _pillar(g: Geo, x: float, z: float) -> void:
	g.box_b("red_brick", x - 0.46, x + 0.46, 0.0, 3.05, z - 0.46, z + 0.46)
	g.box_b("pale_stone", x - 0.58, x + 0.58, 0.0, 0.42, z - 0.58, z + 0.58)
	g.box_b("pale_stone", x - 0.58, x + 0.58, 3.05, 3.24, z - 0.58, z + 0.58)
	g.prism("roof_tile_gray", Vector3(1.24, 0.42, 1.24), Vector3(x, 3.24, z))
	g.sphere("gold_soft", 0.11, Vector3(x, 3.76, z), 1.0, 10, 5)


# ============================================================ plaza details

func _flower_patch(g: Geo, cx: float, cz: float, hx: float, hz: float, count: int, y: float = 0.19, size: float = 0.25) -> void:
	planting.scatter(cx,cz,hx,hz,count*2,.633 if y>.5 else .069,1.03)


func _fountain(g: Geo, x: float, z: float) -> void:
	g.cyl("light_stone", 4.35, 4.55, 0.2, Vector3(x, 0.08, z), 40)
	g.cyl("pale_stone", 4.10, 4.22, 0.62, Vector3(x, 0.26, z), 40)
	g.disc("water", Vector2(x, z), Vector2(3.78, 3.78), 0.80, 0.05, 40)
	g.cyl("pale_stone", 0.50, 0.78, 1.55, Vector3(x, 0.35, z), 20)
	g.cyl("pale_stone", 1.60, 0.66, 0.44, Vector3(x, 1.85, z), 32)
	g.disc("water", Vector2(x, z), Vector2(1.44, 1.44), 2.24, 0.05, 32)
	g.cyl("pale_stone", 0.16, 0.36, 0.58, Vector3(x, 2.22, z), 16)
	g.sphere("gold_soft", 0.22, Vector3(x, 2.98, z), 1.0, 14, 7)
	g.cyl("gold_soft", 0.025, 0.07, 0.55, Vector3(x, 3.06, z), 8)
	_add_box_collider(Vector3(x, 1.5, z), Vector3(8.9, 3.0, 8.9))


func _hoop(g: Geo, back_x: float, z: float, dir: float) -> void:
	g.cyl("black_iron", 0.09, 0.12, 3.95, Vector3(back_x - dir * 2.15, 0.0, z), 10)
	g.box("black_iron", Vector3(2.3, 0.09, 0.09), Vector3(back_x - dir * 1.08, 3.74, z))
	g.box("line_white", Vector3(0.09, 1.06, 1.82), Vector3(back_x, 3.56, z))
	g.box("terracotta_dark", Vector3(0.11, 0.06, 0.62), Vector3(back_x + dir * 0.01, 3.22, z))
	g.box("terracotta_dark", Vector3(0.11, 0.48, 0.06), Vector3(back_x + dir * 0.01, 3.40, z - 0.29))
	g.box("terracotta_dark", Vector3(0.11, 0.48, 0.06), Vector3(back_x + dir * 0.01, 3.40, z + 0.29))
	g.torus("terracotta_dark", 0.235, 0.028, Vector3(back_x + dir * 0.96, 3.06, z), Basis.IDENTITY, 20, 6)
	g.cyl("line_white", 0.225, 0.13, 0.42, Vector3(back_x + dir * 0.96, 2.64, z), 14)


func _build_plazas_detail() -> void:
	var g := Geo.new(mats.d)
	# — flower beds flanking the south approach to the Second Gate —
	for sx: float in [-1.0, 1.0]:
		_flat_rect("sand", sx * 11.2, sx * 15.2, 88.0, 112.0, 0.062)
		g.box_b("hedge", sx * 15.45 - 0.32, sx * 15.45 + 0.32, 0.08, 0.66, 88.0, 112.0)
		g.box_b("hedge", sx * 11.2, sx * 15.2, 0.08, 0.62, 87.72, 88.26)
		g.box_b("hedge", sx * 11.2, sx * 15.2, 0.08, 0.62, 111.74, 112.28)
		_flower_patch(g, sx * 13.2, 100.0, 1.55, 11.5, 44, 0.20, 0.28)
	# — Main Building formal lawns —
	for lr: Rect2 in [Rect2(121.0, 44.0, 29.0, 49.0), Rect2(170.0, 44.0, 29.0, 49.0)]:
		var lx1: float = lr.position.x
		var lx2: float = lx1 + lr.size.x
		var lz1: float = lr.position.y
		var lz2: float = lz1 + lr.size.y
		g.box_b("hedge", lx1 - 0.42, lx2 + 0.42, 0.10, 0.86, lz1 - 0.46, lz1 + 0.24)
		g.box_b("hedge", lx1 - 0.42, lx2 + 0.42, 0.10, 0.86, lz2 - 0.24, lz2 + 0.46)
		g.box_b("hedge", lx1 - 0.42, lx1 + 0.24, 0.10, 0.86, lz1 + 0.24, lz2 - 0.24)
		g.box_b("hedge", lx2 - 0.24, lx2 + 0.42, 0.10, 0.86, lz1 + 0.24, lz2 - 0.24)
		var mcx := (lx1 + lx2) * 0.5
		_flower_patch(g, mcx, lz1 + 1.0, 13.5, 0.55, 38, 0.22, 0.27)
		_flower_patch(g, mcx, lz2 - 1.0, 13.5, 0.55, 38, 0.22, 0.27)
		_flower_patch(g, lx1 + 1.0, (lz1 + lz2) * 0.5, 0.55, 21.0, 42, 0.22, 0.27)
		_flower_patch(g, lx2 - 1.0, (lz1 + lz2) * 0.5, 0.55, 21.0, 42, 0.22, 0.27)
	_fountain(g, 135.5, 68.5)
	_fountain(g, 184.5, 68.5)
	# — flags on the plaza —
	Arch.flagpole(g, 150.6, 95.2, 11.5, "flag_purple")
	Arch.flagpole(g, 169.4, 95.2, 11.5, "flag_white")
	Arch.flagpole(g, 150.6, 38.2, 11.0, "flag_white")
	Arch.flagpole(g, 169.4, 38.2, 11.0, "flag_purple")
	# — planters at New Tsinghua Xuetang forecourt —
	for px: float in [62.5, 103.5]:
		g.box_b("pale_stone", px - 1.8, px + 1.8, 0.06, 0.62, 57.3, 59.0)
		_flower_patch(g, px, 58.15, 1.4, 0.55, 14, 0.64, 0.25)
	# — basketball court markings & hoops —
	var cx1 := 180.0
	var cx2 := 206.0
	var cz1 := -127.0
	var cz2 := -111.0
	var top_c := 0.088
	_flat_outline("line_white", cx1 + 0.25, cx2 - 0.25, cz1 + 0.25, cz2 - 0.25, top_c, 0.12)
	_flat_rect("line_white", 192.94, 193.06, cz1 + 0.37, cz2 - 0.37, top_c)
	flat_geo.ellipse_ring("line_white", Vector2(193.0, -119.0), Vector2(1.86, 1.86), Vector2(1.74, 1.74), top_c, 48)
	for sx: float in [-1.0, 1.0]:
		var kx1 := 180.25 if sx < 0.0 else 200.45
		var kx2 := 185.6 if sx < 0.0 else 205.75
		_flat_outline("line_white", kx1, kx2, -121.2, -116.8, top_c, 0.10)
		var ftx := 185.6 if sx < 0.0 else 200.4
		flat_geo.ellipse_ring("line_white", Vector2(ftx, -119.0), Vector2(1.86, 1.86), Vector2(1.74, 1.74), top_c, 44)
	_hoop(g, 181.05, -119.0, 1.0)
	_hoop(g, 204.95, -119.0, -1.0)
	g.commit(props_root, "PlazaDetails")


# ============================================================ street props & lamps

func _lamp(pg: Geo, x: float, z: float, light: bool = false, height: float = 4.7) -> void:
	Arch.street_lamp(pg, x, z, 0.0, height)
	if light:
		var l := OmniLight3D.new()
		l.position = Vector3(x, 5.55, z)
		l.omni_range = 16.0
		l.omni_attenuation = 1.35
		l.light_color = Color(1.0, 0.70, 0.40)
		l.light_energy = 2.4
		l.shadow_enabled = false
		l.visible = false
		props_root.add_child(l)
		lamp_lights.append(l)


func _lamp_polar(pg: Geo, c: Vector2, radii: Vector2, deg: float, light: bool = false) -> void:
	var a := deg_to_rad(deg)
	_lamp(pg, c.x + cos(a) * radii.x, c.y + sin(a) * radii.y, light)


func _build_props_and_lamps() -> void:
	var pg := Geo.new(mats.d)
	# — lamps along the main promenade —
	for sx: float in [-1.0, 1.0]:
		_lamp(pg, sx * 7.1, 90.5, true)
		_lamp(pg, sx * 7.1, 104.0, true)
		_lamp(pg, sx * 7.1, 117.0, false)
		_lamp(pg, sx * 6.8, 75.0, true)
		_lamp(pg, sx * 6.8, 52.0, true)
		_lamp(pg, sx * 6.8, 38.5, false)
	# — Tsinghua Road —
	for lx: float in [-62.0, -42.0, -22.0, 18.0, 36.0, 54.0, 66.0, 86.0, 102.0]:
		_lamp(pg, lx, 58.75, lx in [-42.0, 18.0, 66.0, 102.0])
	for lx: float in [-52.0, -32.0, -12.0, 40.0, 50.0, 100.0]:
		_lamp(pg, lx, 69.25, lx in [-12.0, 50.0])
	# — around the sundial lawn —
	_lamp(pg, -23.6, 6.5, true)
	_lamp(pg, 23.6, 6.5, true)
	_lamp(pg, -23.6, 19.0, false)
	_lamp(pg, 23.6, 19.0, false)
	# — library forecourt —
	_lamp(pg, 35.0, -9.3, true)
	_lamp(pg, 71.0, -9.3, true)
	# — link between auditorium & library —
	_lamp(pg, 24.4, -22.0, false)
	_lamp(pg, 24.4, -50.0, false)
	_lamp(pg, 24.4, -68.0, false)
	# — Shuimu Tsinghua —
	_lamp(pg, -30.0, -6.3, true)
	_lamp(pg, -62.0, -6.3, true)
	_lamp(pg, -30.0, -29.7, false)
	_lamp(pg, -62.0, -29.7, false)
	# — Gongziting approach —
	_lamp(pg, -86.2, -8.0, true)
	_lamp(pg, -86.2, 24.0, false)
	_lamp(pg, -86.2, 46.0, false)
	# — Lotus pond loop —
	_lamp_polar(pg, Vector2(-120.0, -112.0), Vector2(49.9, 34.9), -152.0, false)
	_lamp_polar(pg, Vector2(-120.0, -112.0), Vector2(49.9, 34.9), -112.0, true)
	_lamp_polar(pg, Vector2(-120.0, -112.0), Vector2(49.9, 34.9), -66.0, true)
	_lamp_polar(pg, Vector2(-120.0, -112.0), Vector2(49.9, 34.9), -24.0, false)
	_lamp_polar(pg, Vector2(-120.0, -112.0), Vector2(49.9, 34.9), 158.0, false)
	# — Main Building plaza —
	_lamp(pg, 151.6, 43.0, true)
	_lamp(pg, 168.4, 43.0, true)
	_lamp(pg, 151.6, 86.0, true)
	_lamp(pg, 168.4, 86.0, true)
	_lamp(pg, 151.6, 99.2, false)
	_lamp(pg, 168.4, 99.2, false)
	_lamp(pg, 113.2, 37.0, true)
	_lamp(pg, 206.8, 37.0, true)
	_lamp(pg, 113.2, 82.0, false)
	_lamp(pg, 206.8, 82.0, false)
	# — west playground —
	for p: Vector2 in [Vector2(-171.5, 31.0), Vector2(-72.5, 31.0), Vector2(-171.5, 93.0), Vector2(-72.5, 93.0)]:
		_lamp(pg, p.x, p.y, false)
	_lamp(pg, -131.0, 108.2, true)
	_lamp(pg, -113.0, 108.2, true)
	# — Zijing quarter —
	_lamp(pg, 136.0, -108.0, true)
	_lamp(pg, 136.0, -128.0, false)
	_lamp(pg, 160.0, -108.0, true)
	_lamp(pg, 160.0, -128.5, false)
	_lamp(pg, 176.0, -104.6, true)
	_lamp(pg, 210.0, -104.6, true)
	_lamp(pg, 210.0, -133.2, false)
	_lamp(pg, 176.0, -133.2, false)

	# — benches —
	Arch.bench(pg, -8.2, 72.2, -PI * 0.5)
	Arch.bench(pg, 8.2, 72.2, PI * 0.5)
	Arch.bench(pg, -7.0, 27.2, PI)
	Arch.bench(pg, 7.0, 27.2, PI)
	Arch.bench(pg, -52.0, -1.2, PI)
	Arch.bench(pg, -40.0, -1.2, PI)
	Arch.bench(pg, 44.0, -8.4, 0.0)
	Arch.bench(pg, 64.0, -8.4, 0.0)
	Arch.bench(pg, -74.2, -99.0, -PI * 0.5)
	Arch.bench(pg, -165.8, -99.0, PI * 0.5)
	Arch.bench(pg, 146.0, -105.2, PI)
	Arch.bench(pg, 164.0, -105.2, PI)
	Arch.bench(pg, -127.2, 105.6, PI)
	Arch.bench(pg, -116.8, 105.6, PI)
	# — parked bicycles —
	var bike_frames := ["terracotta", "beam_painted", "metal_lamp", "cinnabar", "bronze"]
	for i in range(7):
		Arch.bicycle(pg, 44.2 + float(i) * 0.62, 58.45, PI * 0.5, bike_frames[i % bike_frames.size()])
	for i in range(6):
		Arch.bicycle(pg, 21.8 + float(i) * 0.62, 58.45, PI * 0.5, bike_frames[(i + 2) % bike_frames.size()])
	for i in range(6):
		Arch.bicycle(pg, 72.2, -19.0 + float(i) * 0.64, 0.0, bike_frames[(i + 1) % bike_frames.size()])
	for i in range(7):
		Arch.bicycle(pg, 134.3, -126.0 + float(i) * 0.66, 0.0, bike_frames[(i + 3) % bike_frames.size()])
	for i in range(5):
		Arch.bicycle(pg, 62.6, 56.4 + float(i) * 0.64, 0.0, bike_frames[(i + 4) % bike_frames.size()])

	# — rocks at Shuimu Tsinghua —
	for rk in [
		[-53.7, 0.62, -15.4, 1.05, 0.95, 0.95], [-52.4, 0.95, -14.8, 0.80, 1.30, 0.72],
		[-51.6, 0.50, -15.6, 0.72, 0.62, 0.78], [-54.5, 0.42, -14.3, 0.62, 0.55, 0.60],
		[-63.9, 0.38, -23.7, 1.25, 0.85, 1.0], [-62.4, 0.52, -24.4, 0.75, 1.05, 0.75],
		[-61.9, 0.30, -9.9, 1.15, 0.70, 0.9], [-30.0, 0.36, -25.2, 1.05, 0.82, 0.86],
		[-29.4, 0.40, -11.2, 0.95, 0.78, 0.80], [-32.0, 0.26, -10.0, 0.70, 0.55, 0.62],
		[-67.0, 0.26, -29.0, 0.9, 0.55, 0.8], [-25.4, 0.24, -27.5, 0.75, 0.50, 0.68],
	]:
		pg.blob("rock", Vector3(rk[0], rk[1], rk[2]), Vector3(rk[3], rk[4], rk[5]), 7, 4)
	# — rocks around the Lotus pond island & bridge —
	for rk in [
		[-128.0, 0.48, -104.6, 1.25, 0.85, 1.05], [-126.2, 0.32, -103.8, 0.72, 0.52, 0.66],
		[-112.2, 0.46, -104.9, 1.15, 0.82, 0.95], [-133.0, 0.50, -115.6, 1.40, 0.95, 1.15],
		[-106.8, 0.50, -115.0, 1.20, 0.90, 1.05], [-125.0, 0.42, -120.2, 1.05, 0.74, 0.92],
		[-114.8, 0.44, -121.0, 1.10, 0.78, 0.96], [-132.4, 0.34, -110.0, 0.86, 0.62, 0.78],
		[-108.2, 0.32, -109.2, 0.82, 0.58, 0.76], [-123.4, 0.36, -81.2, 0.95, 0.66, 0.84],
		[-116.6, 0.34, -80.6, 0.86, 0.60, 0.76], [-124.2, 0.22, -80.2, 0.60, 0.42, 0.58],
	]:
		pg.blob("rock", Vector3(rk[0], rk[1], rk[2]), Vector3(rk[3], rk[4], rk[5]), 7, 4)
	# — lotus pads & blossoms in the Lotus pond —
	var lc := Vector2(-120.0, -112.0)
	var lo := Vector2(44.0, 29.0)
	var li := Vector2(16.0, 10.0)
	for cluster: Array in [[24.0, 0.55, 8], [50.0, 0.72, 9], [122.0, 0.76, 7], [148.0, 0.62, 9], [196.0, 0.78, 8], [232.0, 0.60, 8], [286.0, 0.72, 9], [328.0, 0.52, 8]]:
		var ca := deg_to_rad(float(cluster[0]))
		var ct: float = cluster[1]
		var cnt: int = cluster[2]
		for i in range(cnt):
			var a := ca + rng.randf_range(-0.14, 0.14)
			var t := clampf(ct + rng.randf_range(-0.09, 0.09), 0.22, 0.90)
			var rx := li.x + 1.8 + t * (lo.x - li.x - 4.2)
			var rz := li.y + 1.2 + t * (lo.y - li.y - 2.8)
			var px := lc.x + cos(a) * rx
			var pz := lc.y + sin(a) * rz
			if pz > -105.0 and absf(px + 120.0) < 4.2:
				continue
			var pr := rng.randf_range(0.40, 0.92)
			pg.cyl("lotus_leaf", pr, pr, 0.035, Vector3(px, 0.112, pz), 12)
			if rng.randf() < 0.30:
				pg.sphere("lotus_flower", 0.19, Vector3(px, 0.26, pz), 1.15, 10, 5)
				pg.sphere("lotus_center", 0.065, Vector3(px, 0.39, pz), 1.0, 8, 4)
			elif rng.randf() < 0.25:
				pg.sphere("lotus_flower", 0.11, Vector3(px + 0.15, 0.29, pz), 1.6, 8, 4)
	# — a few lotus pads in the Shuimu pond —
	var sc := Vector2(-46.0, -18.0)
	var sr := Vector2(17.0, 10.0)
	for cluster: Array in [[28.0, 0.62, 5], [152.0, 0.66, 5], [208.0, 0.72, 4], [332.0, 0.58, 5]]:
		var ca2 := deg_to_rad(float(cluster[0]))
		for i in range(int(cluster[2])):
			var a2 := ca2 + rng.randf_range(-0.18, 0.18)
			var t2: float = clampf(float(cluster[1]) + rng.randf_range(-0.08, 0.08), 0.35, 0.82)
			var px2 := sc.x + cos(a2) * sr.x * t2
			var pz2 := sc.y + sin(a2) * sr.y * t2
			if Vector2(px2 + 52.5, pz2 + 15.0).length() < 2.6:
				continue
			if absf(px2 + 46.0) < 3.0 and pz2 < -24.0:
				continue
			var pr2 := rng.randf_range(0.34, 0.72)
			pg.cyl("lotus_leaf", pr2, pr2, 0.035, Vector3(px2, 0.112, pz2), 12)
			if rng.randf() < 0.32:
				pg.sphere("lotus_flower", 0.17, Vector3(px2, 0.25, pz2), 1.15, 10, 5)
				pg.sphere("lotus_center", 0.06, Vector3(px2, 0.37, pz2), 1.0, 8, 4)
	pg.commit(props_root, "StreetProps")


# ============================================================ vegetation

func _add_tree(kind: String, x: float, z: float, scale: float = 1.0, rot: float = -99.0, y: float = 0.0) -> void:
	if not tree_specs.has(kind):
		tree_specs[kind] = []
	var r := rot if rot > -50.0 else rng.randf_range(0.0, TAU)
	tree_specs[kind].append({"p": Vector3(x, y, z), "s": scale, "r": r})


func _tree_allowed(x: float, z: float) -> bool:
	if x < -171.0 or x > 221.0 or z < -165.0 or z > 121.0:
		return false
	for p in map_data["paths"]:
		var r: Rect2 = p["rect"]
		if r.grow(1.2).has_point(Vector2(x, z)):
			return false
	for b in map_data["buildings"]:
		var rb: Rect2 = b["rect"]
		if rb.grow(2.4).has_point(Vector2(x, z)):
			return false
	for lr in map_data["lawns"]:
		var rl: Rect2 = lr
		if rl.grow(1.8).has_point(Vector2(x, z)):
			return false
	for cr in map_data["courts"]:
		var rc: Rect2 = cr
		if rc.grow(2.0).has_point(Vector2(x, z)):
			return false
	for w in map_data["waters"]:
		var c: Vector2 = w["c"]
		var rr: Vector2 = w["r"]
		var pad := 5.5 if str(w.get("name", "")) == "shuimu" else 4.2
		if (pow((x - c.x) / (rr.x + pad), 2.0) + pow((z - c.y) / (rr.y + pad), 2.0)) < 1.0:
			return false
	for tr in map_data["tracks"]:
		var tc: Vector2 = tr["c"]
		var to: Vector2 = tr["outer"]
		if (pow((x - tc.x) / (to.x + 4.5), 2.0) + pow((z - tc.y) / (to.y + 4.5), 2.0)) < 1.0:
			return false
	for cl in clear_corridors:
		if cl.has_point(Vector2(x, z)):
			return false
	return true


func _build_vegetation() -> void:
	tree_specs.clear()
	# sight-line corridors derived from every landmark's curated viewpoint
	for lm in Landmarks.LIST:
		var v: Vector3 = lm["view"]
		var lk: Vector3 = lm["look"]
		clear_corridors.append(Rect2(Vector2(minf(v.x, lk.x) - 4.5, minf(v.z, lk.z) - 4.5), Vector2(absf(v.x - lk.x) + 9.0, absf(v.z - lk.z) + 9.0)))

	# ---------- Second Gate avenue & central axis ----------
	for sz: float in [91.0, 100.0, 109.0]:
		_add_tree("round", -9.8, sz, 1.02)
		_add_tree("poplar" if int(sz) % 20 == 11 else "round", 9.8, sz, 1.0)
	for zz: float in [118.2, 124.0]:
		_add_tree("ginkgo", -13.6, zz, 0.95)
		_add_tree("ginkgo", 13.6, zz, 0.95)
	for sx: float in [-1.0, 1.0]:
		_add_tree("round", sx * 7.9, 74.2, 0.95)
	_add_tree("poplar", -8.2, 54.5, 1.0)
	_add_tree("round", -8.2, 44.5, 0.95)
	_add_tree("ginkgo", -8.0, 37.0, 0.85)
	# ---------- Tsinghua Road rows ----------
	for item: Array in [[-58.0, "round", 1.02], [-34.0, "ginkgo", 0.95], [-14.0, "poplar", 1.0]]:
		_add_tree(item[1], item[0], 57.2, item[2])
	for item: Array in [[-68.0, "poplar", 1.0], [-58.0, "round", 0.98], [-44.0, "ginkgo", 0.95], [-24.0, "round", 1.0], [44.0, "round", 0.95], [60.0, "ginkgo", 0.92], [96.0, "round", 1.0], [106.0, "ginkgo", 0.92]]:
		_add_tree(item[1], item[0], 69.35, item[2])
	_add_tree("ginkgo", 60.0, 55.6, 0.72)
	_add_tree("round", 107.6, 55.0, 0.75)
	# ---------- auditorium & library green ----------
	for p: Array in [[-26.0, -56.0, "pine", 1.0], [-26.0, -66.0, "pine", 1.05], [24.2, -64.5, "pine", 0.95], [-8.0, -52.5, "ginkgo", 0.95], [8.5, -53.0, "round", 0.95], [46.0, -58.0, "round", 1.0], [60.0, -62.5, "ginkgo", 0.95], [74.0, -56.0, "round", 1.0]]:
		_add_tree(p[2], p[0], p[1], p[3])
	_add_tree("ginkgo", 35.2, -3.8, 0.92)
	_add_tree("ginkgo", 72.4, -3.8, 0.92)
	for p: Array in [[77.0, -42.0, "round", 1.0], [77.2, -32.0, "ginkgo", 0.9], [77.0, -22.0, "ginkgo", 0.88]]:
		_add_tree(p[2], p[0], p[1], p[3])
	# ---------- Zijing quarter ----------
	for p: Array in [[137.0, -84.0, "round", 0.95], [150.0, -83.5, "ginkgo", 0.92], [164.0, -84.0, "round", 0.98], [180.0, -83.5, "ginkgo", 0.95], [196.0, -84.0, "round", 0.95], [210.0, -83.5, "ginkgo", 0.92]]:
		_add_tree(p[2], p[0], p[1], p[3])
	for p: Array in [[137.0, -113.5, "round", 0.88], [141.5, -128.5, "ginkgo", 0.92], [151.0, -109.5, "ginkgo", 0.88], [152.5, -125.5, "round", 0.9], [152.0, -131.5, "maple", 0.82]]:
		_add_tree(p[2], p[0], p[1], p[3])
	# ---------- Lotus pond: willows & maples around the shore ----------
	var lc := Vector2(-120.0, -112.0)
	for deg in range(0, 360, 16):
		if deg >= 64 and deg <= 116:
			continue
		var a := deg_to_rad(float(deg))
		var x := lc.x + cos(a) * 50.6
		var z := lc.y + sin(a) * 35.6
		if x < -171.0 or z < -165.0:
			continue
		var kind := "willow"
		if deg % 48 == 26:
			kind = "maple"
		elif deg % 48 == 42:
			kind = "autumn"
		_add_tree(kind, x, z, rng.randf_range(0.92, 1.14) if kind == "willow" else 0.92)
	# island trees
	_add_tree("willow", -129.4, -114.0, 0.78, -99.0, 0.08)
	_add_tree("willow", -110.5, -114.2, 0.80, -99.0, 0.08)
	_add_tree("maple", -123.5, -119.4, 0.72, -99.0, 0.08)
	# ---------- Shuimu Tsinghua ----------
	for p: Array in [[-66.5, -24.5, "willow", 1.05], [-66.0, -9.0, "willow", 1.0], [-46.0, -36.4, "willow", 1.1], [-27.0, -27.0, "maple", 0.9], [-62.0, -30.0, "maple", 0.92]]:
		_add_tree(p[2], p[0], p[1], p[3])
	_add_tree("willow", -52.5, -15.0, 0.56, -99.0, 0.14)
	# ---------- Gongziting ----------
	for p: Array in [[-110.0, -36.0, "ginkgo", 0.95], [-110.5, -12.0, "round", 0.95], [-71.0, -38.5, "round", 1.0], [-101.0, -41.0, "pine", 0.95], [-78.5, -41.0, "pine", 0.9]]:
		_add_tree(p[2], p[0], p[1], p[3])
	# ---------- West playground tree ring ----------
	for deg in range(0, 360, 12):
		if deg < 26 or deg > 334 or (deg >= 76 and deg <= 104):
			continue
		var a2 := deg_to_rad(float(deg))
		var tx := -122.0 + cos(a2) * 54.4
		var tz := 62.0 + sin(a2) * 36.0
		if tx < -171.3:
			continue
		var kk := "round"
		var kpick := (deg / 12) % 5
		if kpick == 2:
			kk = "ginkgo"
		elif kpick == 4:
			kk = "maple"
		_add_tree(kk, tx, tz, rng.randf_range(0.9, 1.1))
	for p: Array in [[-169.5, 27.0, "pine", 1.0], [-75.0, 27.2, "pine", 1.0], [-169.5, 98.5, "pine", 1.0], [-75.2, 98.0, "pine", 0.98]]:
		_add_tree(p[2], p[0], p[1], p[3])
	# ---------- Zijing playground ring ----------
	for deg in range(0, 360, 18):
		if deg >= 252 and deg <= 288:
			continue
		var a3 := deg_to_rad(float(deg))
		var zx := 62.0 + cos(a3) * 43.4
		var zz := -118.0 + sin(a3) * 28.6
		if zx > 124.0:
			continue
		var kz := "round"
		if (deg / 18) % 4 == 1:
			kz = "ginkgo"
		elif (deg / 18) % 4 == 3:
			kz = "poplar"
		_add_tree(kz, zx, zz, rng.randf_range(0.88, 1.05))
	# ---------- Main Building plaza ----------
	for sx: float in [-1.0, 1.0]:
		var px := sx * 43.5  # relative to 160
		var zs := [40.5, 47.0, 57.0, 75.5, 90.0, 100.0]
		for i in range(zs.size()):
			var k2 := "ginkgo" if i % 2 == 0 else "round"
			_add_tree(k2, 160.0 + px, zs[i], 0.95 if k2 == "ginkgo" else 0.9)
		_add_tree("pine", 160.0 + sx * 39.0, 37.0, 0.78)
		_add_tree("pine", 160.0 + sx * 39.0, 100.4, 0.82)
	# ---------- shrubs ----------
	for p: Array in [[-10.9, 81.5, 1.7], [10.9, 81.5, 1.7], [-9.8, 84.6, 1.15], [9.8, 84.6, 1.15], [-12.4, -11.0, 1.5], [12.4, -11.0, 1.5], [47.4, -23.0, 1.35], [60.6, -23.0, 1.35], [-50.9, -27.2, 1.5], [-41.1, -27.2, 1.5], [141.2, 34.1, 1.6], [178.8, 34.1, 1.6], [150.2, 34.2, 1.2], [169.8, 34.2, 1.2], [61.2, 55.4, 1.3], [104.8, 55.4, 1.3], [135.0, -132.6, 1.35], [157.0, -132.6, 1.35]]:
		_add_tree("shrub", p[0], p[1], p[2])

	# ---------- forest belt outside the walls ----------
	var belt_kinds := ["round", "round", "poplar", "ginkgo", "round", "pine", "poplar", "ginkgo"]
	var bi := 0
	for zz in range(-166, 126, 11):
		# 西侧林带已让位于中关村北大街，只保留东、南、北三面
		for bx: float in [235.5, 243.5]:
			_add_tree(belt_kinds[bi % belt_kinds.size()], bx + rng.randf_range(-1.8, 1.8), float(zz) + rng.randf_range(-2.5, 2.5), rng.randf_range(1.05, 1.32))
			bi += 1
	for xx in range(-168, 224, 11):
		for bz: float in [-180.0, -188.5]:
			_add_tree(belt_kinds[bi % belt_kinds.size()], float(xx) + rng.randf_range(-2.5, 2.5), bz + rng.randf_range(-1.8, 1.8), rng.randf_range(1.05, 1.32))
			bi += 1
		for bz: float in [136.0, 144.5]:
			_add_tree(belt_kinds[bi % belt_kinds.size()], float(xx) + rng.randf_range(-2.5, 2.5), bz + rng.randf_range(-1.8, 1.8), rng.randf_range(1.05, 1.32))
			bi += 1

	# ---------- random infill trees on open lawns ----------
	var infill_kinds := ["round", "round", "round", "ginkgo", "ginkgo", "poplar", "pine", "autumn", "maple", "round"]
	var placed := 0
	var attempts := 0
	while placed < 185 and attempts < 6000:
		attempts += 1
		var x2 := rng.randf_range(-171.0, 221.0)
		var z2 := rng.randf_range(-165.0, 121.0)
		if not _tree_allowed(x2, z2):
			continue
		var k3: String = infill_kinds[rng.randi_range(0, infill_kinds.size() - 1)]
		_add_tree(k3, x2, z2, rng.randf_range(0.82, 1.12))
		placed += 1

	# ---------- 校外延伸区：人行道、西门大道、圆明园 ----------
	for yt in ymy_trees:
		_add_tree(str(yt["kind"]), float(yt["x"]), float(yt["z"]), float(yt["s"]), 0.0, float(yt.get("y", 0.0)))

	# Tile the batches so a distant district does not redraw every twig.
	for kind in tree_specs:
		var cells:Dictionary={}
		var models:=[Arch.tree_mesh(mats,kind),Arch.tree_mesh(mats,kind,true)]
		for sp in tree_specs[kind]:
			var p:Vector3=sp.p
			var key:=Vector2i(floori(p.x/66.),floori(p.z/66.))
			if not cells.has(key):cells[key]=[]
			var size:float=sp.s
			var bas:=Basis(Vector3.UP,float(sp.r)+rng.randf_range(-PI,PI)).scaled(Vector3(size,size*rng.randf_range(.92,1.15),size))
			var tint:=Color(rng.randf_range(.82,1.13),rng.randf_range(.86,1.1),rng.randf_range(.78,1.02))
			cells[key].append([Transform3D(bas,p),tint])
		for key in cells:
			var arr:Array=cells[key]
			for lod in 2:
				var mm:=MultiMesh.new()
				mm.transform_format=MultiMesh.TRANSFORM_3D
				mm.use_colors=true
				mm.mesh=models[lod]
				mm.instance_count=arr.size()
				for i in arr.size():
					mm.set_instance_transform(i,arr[i][0])
					mm.set_instance_color(i,arr[i][1])
				var batch:=MultiMeshInstance3D.new()
				batch.multimesh=mm
				batch.visibility_range_end=133. if lod==0 else 900.
				if lod==1:
					batch.visibility_range_begin=133.
				trees_root.add_child(batch)

# ============================================================ ground-cover grass

func _grass_tuft_mesh() -> ArrayMesh:
	# Three crossed, slightly leaning cards rooted at y = 0 (base = UV.y 1).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.46
	var h := 0.40
	for i in range(3):
		var a := PI * float(i) / 3.0
		var dir := Vector3(cos(a), 0.0, sin(a))
		var lean := Vector3(sin(a), 0.0, -cos(a)) * 0.07
		var b0 := -dir * w * 0.5
		var b1 := dir * w * 0.5
		var t0 := -dir * w * 0.5 + lean + Vector3(0.0, h, 0.0)
		var t1 := dir * w * 0.5 + lean + Vector3(0.0, h, 0.0)
		var verts: Array = [[b0, Vector2(0.0, 1.0)], [b1, Vector2(1.0, 1.0)], [t1, Vector2(1.0, 0.0)], [b0, Vector2(0.0, 1.0)], [t1, Vector2(1.0, 0.0)], [t0, Vector2(0.0, 0.0)]]
		for v in verts:
			st.set_normal(Vector3.UP)
			st.set_uv(v[1])
			st.add_vertex(v[0])
	return st.commit()


func _grass_allowed(x: float, z: float, block_rects: Array, lawns: Array) -> bool:
	if x < -958.0 or x > 470.0 or z < -660.0 or z > 470.0:
		return false
	var pt := Vector2(x, z)
	for r: Rect2 in block_rects:
		if r.has_point(pt):
			return false
	for w in map_data["waters"]:
		var c: Vector2 = w["c"]
		var rr: Vector2 = w["r"]
		var isl: Vector2 = w.get("island", Vector2.ZERO)
		var inside_outer := (pow((x - c.x) / (rr.x + 0.10), 2.0) + pow((z - c.y) / (rr.y + 0.10), 2.0)) < 1.0
		if inside_outer:
			if isl == Vector2.ZERO:
				return false
			var inside_isl := (pow((x - c.x) / (isl.x - 0.15), 2.0) + pow((z - c.y) / (isl.y - 0.15), 2.0)) < 1.0
			if not inside_isl:
				return false
	for tr in map_data["tracks"]:
		var tc: Vector2 = tr["c"]
		var to: Vector2 = tr["outer"]
		if (pow((x - tc.x) / (to.x + 0.2), 2.0) + pow((z - tc.y) / (to.y + 0.2), 2.0)) < 1.0:
			return false
	# 圆明园环湖路等椭圆环路不長草
	for el in map_data["ellipses"]:
		var ec: Vector2 = el["c"]
		var eo: Vector2 = el["outer"]
		var ei: Vector2 = el["inner"]
		if ec.x < -200.0:
			var qo := pow((x - ec.x) / (eo.x + 0.25), 2.0) + pow((z - ec.y) / (eo.y + 0.25), 2.0)
			var qi := pow((x - ec.x) / maxf(ei.x - 0.25, 1.0), 2.0) + pow((z - ec.y) / maxf(ei.y - 0.25, 1.0), 2.0)
			if qo <= 1.0 and qi >= 1.0:
				return false
	return true


func _build_ground_grass() -> void:
	var t0 := Time.get_ticks_msec()
	# — rectangles where no grass may grow (paths, buildings, courts) —
	var block_rects: Array = []
	for p in map_data["paths"]:
		var r: Rect2 = p["rect"]
		block_rects.append(r.grow(0.06))
	for b in map_data["buildings"]:
		var rb: Rect2 = b["rect"]
		block_rects.append(rb.grow(2.9))
	for cr in map_data["courts"]:
		var rc: Rect2 = cr
		block_rects.append(rc.grow(0.15))
	var lawns: Array = []
	for lr in map_data["lawns"]:
		lawns.append(lr)

	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 771203
	var xs: PackedFloat32Array = PackedFloat32Array()
	var zs: PackedFloat32Array = PackedFloat32Array()
	var rots: PackedFloat32Array = PackedFloat32Array()
	var scls: PackedFloat32Array = PackedFloat32Array()

	# (x1, x2, z1, z2, tufts per m²)
	var zones: Array = [
		[-46.0, 46.0, 66.0, 126.0, 4.2],
		[-28.0, 28.0, -14.0, 24.0, 4.6],
		[-70.0, -20.0, -32.0, 2.0, 2.6],
		[-112.0, -68.0, -42.0, -8.0, 2.2],
		[-30.0, 30.0, -62.0, -14.0, 2.8],
		[28.0, 80.0, -24.0, 8.0, 2.2],
		[130.0, 214.0, 40.0, 100.0, 1.8],
		[128.0, 214.0, -110.0, -80.0, 1.2],
		[-170.0, -70.0, 30.0, 104.0, 0.6],
		[30.0, 110.0, -140.0, -90.0, 0.6],
		[-171.0, 221.5, -166.0, 122.0, 0.28],
		# — 圆明园园区（墙内空地、福海沿岸、西洋楼周边）—
		[-566.0, -228.0, -254.0, 218.0, 0.42],
		[-548.0, -382.0, 34.0, 148.0, 0.55],
		[-506.0, -232.0, -96.0, 24.0, 0.50],
		# — 海淀全区扩展：北大 · 颐和园 · 五道口/中关村 · 上地 —
		[-166.0, 22.0, 168.0, 372.0, 0.30],
		[-958.0, -604.0, -166.0, 268.0, 0.20],
		[-566.0, -520.0, 146.0, 188.0, 0.30],
		[222.0, 470.0, -170.0, 470.0, 0.22],
		[-640.0, -200.0, 290.0, 470.0, 0.16],
		[22.0, 222.0, 290.0, 470.0, 0.14],
		[-540.0, -204.0, -660.0, -288.0, 0.15],
	]
	var cap := 260000
	for zone in zones:
		var x1: float = zone[0]
		var x2: float = zone[1]
		var z1: float = zone[2]
		var z2: float = zone[3]
		var dens: float = zone[4]
		var n := int((x2 - x1) * (z2 - z1) * dens)
		for i in range(n):
			if xs.size() >= cap:
				break
			var x := rng2.randf_range(x1, x2)
			var z := rng2.randf_range(z1, z2)
			if not _grass_allowed(x, z, block_rects, lawns):
				continue
			xs.append(x)
			zs.append(z)
			rots.append(rng2.randf_range(0.0, TAU))
			scls.append(rng2.randf_range(0.78, 1.30))

	var mesh := _grass_tuft_mesh()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in range(xs.size()):
		var x := xs[i]
		var z := zs[i]
		var s := scls[i]
		var y := 0.0
		var pt := Vector2(x, z)
		for lr: Rect2 in lawns:
			if lr.has_point(pt):
				y = 0.10
				break
		var basis := Basis(Vector3.UP, rots[i]).scaled(Vector3(s, s * rng2.randf_range(0.85, 1.25), s))
		mm.set_instance_transform(i, Transform3D(basis, Vector3(x, y, z)))
		# natural colour variation: lush green to sun-bleached, occasional dry patch
		var dry := rng2.randf()
		var tint := Color(rng2.randf_range(0.80, 1.08), rng2.randf_range(0.88, 1.08), rng2.randf_range(0.72, 1.0), 1.0)
		if dry > 0.90:
			tint = Color(rng2.randf_range(1.05, 1.22), rng2.randf_range(0.95, 1.05), rng2.randf_range(0.62, 0.78), 1.0)
		mm.set_instance_color(i, tint)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "GroundGrass"
	mmi.multimesh = mm
	mmi.material_override = mats.grass_blade_material
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trees_root.add_child(mmi)
	print("[Campus] grass tufts %d · %d ms" % [xs.size(), Time.get_ticks_msec() - t0])


# ============================================================ distant scenery

func add_relief()->void:
	var plane:=PlaneMesh.new()
	plane.size=Vector2(11220.,11020.)
	plane.subdivide_width=700
	plane.subdivide_depth=700
	plane.center_offset=Vector3(-1140.,0,-1060.)
	var hills:=MeshInstance3D.new()
	hills.name="WesternHills"
	if "--legacy-render" in OS.get_cmdline_user_args():hills.mesh=plane
	var material:=ShaderMaterial.new()
	material.shader=load("res://shaders/west_hills.gdshader")
	var dem:=Image.create_from_data(1001,2001,false,Image.FORMAT_RG8,FileAccess.get_file_as_bytes("res://assets/relief.bin"))
	var photo:=Image.create_from_data(4000,8000,false,Image.FORMAT_RGB8,FileAccess.get_file_as_bytes("res://assets/sentinel.bin"))
	photo.generate_mipmaps()
	material.set_shader_parameter("elevation",ImageTexture.create_from_image(dem))
	material.set_shader_parameter("land",ImageTexture.create_from_image(photo))
	hills.material_override=material
	hills.custom_aabb=AABB(Vector3(-6800,-6,-6590),Vector3(11260,340,11060))
	hills.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hills)
	if not hills.mesh:preload("res://scripts/landscape_lod.gd").relief(self,hills,material)

func _build_mountains() -> void:
	var city:=MeshInstance3D.new()
	city.name="DistantStreets"
	city.mesh=preload("res://scripts/atlas.gd").build_city(true)
	var exterior:=ShaderMaterial.new()
	exterior.shader=load("res://shaders/distant_city.gdshader")
	city.material_override=exterior
	city.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(city)
