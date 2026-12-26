extends Node3D
## A local rain volume, a small world-space pool of splashes and pond impulses.
## Only the three moving-camera batches follow the observer. Splash transforms
## stay fixed in world space, even when accelerating on the bike.
const STREAKS := preload("res://shaders/rain_streaks.gdshader")
const IMPACTS := preload("res://shaders/rain_impacts.gdshader")
const RAINDROPS := "res://assets/showers.bin"
const POOL_SIZE := 128
const PATCH := 96.
const SCALE := 2.
const TINT := [Color("d4e2ec"), Color("c6c6d1"), Color("7f91ab")]

var _world:CampusWorld
var _listener:PlayerController
var _ambience
var _rng := RandomNumberGenerator.new()
var _rain:Node3D
var _materials:Array[ShaderMaterial] = []
var _puddles:MultiMesh
var _splashes:MultiMeshInstance3D
var _shimmer:ShaderMaterial
var _water:ShaderMaterial
var _sound:AudioStreamPlayer
var _requested_audio := false
var _enabled := false
var _clock := 0.
var _strength := 0.
var _exposure := 1.
var _sky_blocked := false
var _until_check := 0.
var _previous := Vector3.ZERO
var _velocity := Vector3.ZERO
var _budget := 0.
var _cursor := 0
var _paths:Array = []
var _roofs:Array[Rect2] = []
var _elevations:PackedFloat32Array = PackedFloat32Array()
var _patch_center := Vector2(INF, INF)
var _shadow:Image
var _sky:ImageTexture
var _ray := PhysicsRayQueryParameters3D.new()

static func install(world:CampusWorld,player:PlayerController,ambience)->Node:
	if world.has_node("Showers"):
		return world.get_node("Showers")
	var system := new()
	system.name = "Showers"
	system._world = world
	system._listener = player
	system._ambience = ambience
	system.process_priority = 40
	system.visible = false
	world.add_child(system)
	system.set_physics_process(false)
	return system

func _batch(parent:Node3D, mesh:Mesh, count:int, material:ShaderMaterial) -> MultiMeshInstance3D:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = mesh
	m.instance_count = count
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = m
	batch.material_override = material
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	batch.custom_aabb = AABB(Vector3.ONE * -36.,Vector3.ONE * 72.)
	parent.add_child(batch)
	return batch

func _layer(count:int,extent:Vector3,band:Vector4)->void:
	var mat := ShaderMaterial.new()
	mat.shader = STREAKS
	mat.set_shader_parameter("extent",extent)
	mat.set_shader_parameter("band",band)
	mat.set_shader_parameter("roof_height",_sky)
	var mm := _batch(_rain,QuadMesh.new(),count,mat).multimesh
	for i in count:
		mm.set_instance_transform(i,Transform3D.IDENTITY)
		mm.set_instance_custom_data(i,Color(_rng.randf(),_rng.randf(),_rng.randf(),_rng.randf()))
	_materials.append(mat)

func _create()->void:
	_rng.seed = 79442026
	_ray.collision_mask = 1
	_ray.hit_from_inside = true
	_water = _world.mats.water_material if _world.mats else null
	_rain = Node3D.new()
	add_child(_rain)
	_shadow = Image.create_empty(int(PATCH*SCALE),int(PATCH*SCALE),false,Image.FORMAT_RF)
	_sky = ImageTexture.create_from_image(_shadow)
	_layer(670,Vector3(10.,10.,10.),Vector4(.62,1.72,3.62,4.95))
	_layer(1960,Vector3(27.,26.,27.),Vector4(3.62,4.95,9.3,12.95))
	_layer(3580,Vector3(62.,62.,62.),Vector4(9.3,12.95,21.,30.))
	var plane := PlaneMesh.new()
	plane.size = Vector2(.42,.42)
	_shimmer = ShaderMaterial.new()
	_shimmer.shader = IMPACTS
	_splashes = _batch(self,plane,POOL_SIZE,_shimmer)
	_puddles = _splashes.multimesh
	_puddles.visible_instance_count = 0
	_prepare_roofs()

func _roof(rect:Rect2,y:float)->void:
	_patch_center=Vector2(INF,INF)
	_roofs.append(rect)
	_elevations.append(y)

func _prepare_roofs()->void:
	# Several public halls have open interiors and a visual roof only.
	# Use the same ground plans as the campus map, plus covered walkways.
	for item in _world.map_data.get("buildings",[]):
		var rect:Rect2 = item.rect
		if rect.get_center().y < -2620.:
			continue
		var height := 13.
		match item.get("name",""):
			"二校门": height = 6.5
			"大礼堂": height = 19.
			"工字厅": height = 5.3
			"主楼": height = 24.
		_roof(rect,height)
	_roof(Rect2(70.,52.,28.,2.4),10.5)
	_roof(Rect2(-49.65,-33.65,7.3,7.3),4.5)
	_roof(Rect2(-123.5,-117.3,7.,7.),4.5)
	for p in [Vector2(118.,139.8),Vector2(392.,139.8),Vector2(-300.,-259.8),Vector2(-448.,-784.)]:
		_roof(Rect2(p - Vector2(3.6,1.25),Vector2(7.2,2.5)),2.94)
	for p in [Vector2(271.8,300.),Vector2(240.4,232.),Vector2(333.6,-20.),Vector2(-394.4,-468.),Vector2(-430.6,-356.)]:
		_roof(Rect2(p - Vector2(1.25,3.6),Vector2(2.5,7.2)),2.94)
	_roof(Rect2(-1094.,-1942.,8.,74.),5.5)
	_roof(Rect2(-1094.,-2078.,8.,64.),5.5)
	_roof(Rect2(-905.,-1997.,8.,32.),5.5)
	_roof(Rect2(-6227.,-9645.,142.,51.),105.)
	_roof(Rect2(-6390.,-9588.,280.,12.),98.5)
	_roof(Rect2(-6778.,-9666.,80.,64.),106.)
	# Curved pavilions use narrow strips instead of blocking the courtyard.
	for i in range(-96,96,2):
		var dx := float(i)+1.
		var outer := sqrt(98.*98.-dx*dx)
		var inner := maxf(absf(dx)*.29,sqrt(maxf(0.,60.*60.-dx*dx)))
		if outer>inner:
			_roof(Rect2(-6672.+i,-9804.-outer,2.,outer-inner),107.)
		if absf(dx)<70.:
			var half_depth := 51.*sqrt(1.-dx*dx/(70.*70.))
			_roof(Rect2(-6443.+i,-9890.-half_depth,2.,half_depth*2.),105.)

func _refresh_patch(cam:Vector3)->void:
	var at := Vector2(cam.x,cam.z)
	if _patch_center.distance_squared_to(at)<196.:
		return
	_patch_center = at.round()
	var patch := Rect2(_patch_center - Vector2.ONE*(PATCH*.5),Vector2.ONE*PATCH)
	_shadow.fill(Color(-1000.,0.,0.))
	for i in _roofs.size():
		var r := patch.intersection(_roofs[i])
		if r.has_area():
			var offset := ((r.position-patch.position)*SCALE).round()
			var end := ((r.end-patch.position)*SCALE).round()
			_shadow.fill_rect(Rect2i(Vector2i(offset),Vector2i(end-offset)),Color(_elevations[i],0.,0.))
	_sky.update(_shadow)
	for mat in _materials:
		mat.set_shader_parameter("roof_origin",patch.position)
	_paths.clear()
	for path in _world.map_data.get("paths",[]):
		if patch.intersects(path.rect):
			_paths.append(path)
	_splashes.custom_aabb = AABB(cam - Vector3.ONE*34.,Vector3.ONE*68.)

func _dry(at:Vector3)->bool:
	var uv := (Vector2(at.x,at.z) - _patch_center + Vector2.ONE*(PATCH*.5)) * SCALE
	if uv.x<0. or uv.y<0. or uv.x>=PATCH*SCALE or uv.y>=PATCH*SCALE:
		return false
	return _shadow.get_pixel(int(uv.x),int(uv.y)).r > at.y

func _camera()->Camera3D:
	var cam := get_viewport().get_camera_3d()
	return cam if cam else _listener.camera

func _refresh_water()->void:
	if _water:
		_water.set_shader_parameter("shower",_strength)
		_water.set_shader_parameter("storm_clock",_clock)

func _volume(dt:float,eye:Vector3)->void:
	var audible:bool = _ambience and _ambience.is_processing() and not _ambience.muted and not _ambience.aerial and (not _listener.frozen or (_ambience.acoustics and _ambience.acoustics.hub.seated))
	if not audible:
		if _sound and _sound.playing:
			_sound.stop()
		return
	if not _requested_audio:
		_requested_audio = true
		if FileAccess.file_exists(RAINDROPS):
			var sound := AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(RAINDROPS))
			if sound:
				sound.loop = true
				_sound = AudioStreamPlayer.new()
				_sound.stream = sound
				if AudioServer.get_bus_index("Exterior")>=0:_sound.bus=&"Exterior"
				add_child(_sound)
	if not _sound:
		return
	if not _sound.playing:
		_sound.volume_db = -80.
		_sound.play()
	var heard_exposure:=_exposure
	if _ambience.acoustics and _ambience.acoustics.hub.photograph:
		eye=_ambience.acoustics.hub.ears.global_position
		heard_exposure=0.
	var altitude := eye.y
	if eye.z < -2620. and _world.north:
		altitude -= _world.north.height(eye.x,eye.z)
	elif eye.x < -1146. and eye.z > -385.:
		altitude -= preload("res://scripts/baiwang.gd").height(eye.x,eye.z)
	var gain := .41 * _strength * lerpf(.12,1.,heard_exposure) * (1.-smoothstep(8.,125.,altitude))
	_sound.volume_linear = maxf(.00001,lerpf(_sound.volume_linear,gain,1.-exp(-dt*4.)))

func _disable()->void:
	_enabled = false
	visible = false
	set_physics_process(false)
	_strength = 0.
	_refresh_water()
	if _sound:
		_sound.stop()

func _process(dt:float)->void:
	if _world.weather!=3 or not _world.is_visible_in_tree() or (_ambience and _ambience.aerial):
		if _enabled:
			_disable()
		return
	var cam := _camera()
	if not cam or not cam.is_inside_tree():
		if _enabled:
			_disable()
		return
	if not _rain:
		_create()
	var eye := cam.global_position
	_refresh_patch(eye)
	var displacement := eye-_previous
	var reset := not _enabled or displacement.length_squared()>16. or dt>.25
	if reset:
		_velocity = Vector3.ZERO
		_until_check = 0.
		_sky_blocked = false
		_cursor = 0
		_budget = 0.
		_puddles.visible_instance_count = 0
		_enabled = true
		visible = true
		set_physics_process(true)
	else:
		_velocity = _velocity.lerp((displacement/maxf(.001,dt)).limit_length(28.),1.-exp(-dt*14.))
	_previous = eye
	_clock += minf(.08,dt)
	_strength = .78 + .11*sin(.42*_clock) + .1*cos(.73*_clock) + .03*sin(1.64*_clock)
	_refresh_water()
	_rain.global_position = eye
	var blocked := _dry(eye) or _sky_blocked
	_exposure = 0. if blocked else (1. if reset else move_toward(_exposure,1.,dt*5.5))
	var pixel_span := 2.*tan(deg_to_rad(cam.fov)*.5) / maxf(1.,cam.get_viewport().get_visible_rect().size.y)
	var gust := Vector3(.82*sin(.87*_clock)+.23*sin(2.4*_clock),0.,.45*cos(.97*_clock))
	var tint:Color = TINT[clampi(_world.time_index,0,2)]
	for mat in _materials:
		mat.set_shader_parameter("tint",tint)
		mat.set_shader_parameter("exposure",_exposure)
		mat.set_shader_parameter("storm_clock",_clock)
		mat.set_shader_parameter("density",_strength)
		mat.set_shader_parameter("pixel_span",pixel_span)
		mat.set_shader_parameter("movement",_velocity)
		mat.set_shader_parameter("wind_shift",gust)
	_shimmer.set_shader_parameter("storm_clock",_clock)
	_shimmer.set_shader_parameter("tint",tint)
	_volume(dt,eye)

func _physics_process(dt:float)->void:
	if not _enabled or _world.weather!=3:
		return
	var cam := _camera()
	if not cam:
		return
	var eye := cam.global_position
	if eye.distance_squared_to(_previous)>64.:
		return
	var space := get_world_3d().direct_space_state
	_until_check -= dt
	if _until_check<=0.:
		_until_check = .09
		_ray.from = eye
		_ray.to = eye+Vector3.UP*38.
		_sky_blocked = not space.intersect_ray(_ray).is_empty()
	if _sky_blocked or _dry(eye):
		return
	_budget = minf(5.,_budget+dt*148.*_strength)
	var ahead := -cam.global_basis.z
	ahead.y = 0.
	while _budget>=1.:
		_budget -= 1.
		var heading := _rng.randf()*TAU
		var radius := .38 + 6.7*pow(_rng.randf(),.72)
		var sample_pos := eye + Vector3(sin(heading),0.,cos(heading))*radius + ahead*2.5
		_try_impact(space,sample_pos)

func _try_impact(space:PhysicsDirectSpaceState3D,at:Vector3)->void:
	_ray.from = at+Vector3.UP*1.
	_ray.to = at-Vector3.UP*14.
	var hit := space.intersect_ray(_ray)
	if hit.is_empty():
		return
	var normal:Vector3 = hit.normal
	var pos:Vector3 = hit.position
	if normal.y<.77 or _dry(pos):
		return
	var strength := .21
	var lift := .012
	var p := Vector2(pos.x,pos.z)
	if p.y < -2620. and _world.north:
		if _world.north.road_distance(p.x,p.y)<5.5:
			strength = .9
		if absf(pos.y-93.)<.02:
			for path in _paths:
				if path.rect.has_point(p):
					strength = .78
					lift = .087
					break
	elif absf(pos.y)<.02:
		for path in _paths:
			if path.rect.has_point(p):
				strength = .98 if path.kind=="road" else .82
				lift = .057 if path.kind=="road" else (.077 if path.kind=="path" else .091)
				break
		if strength<.25:
			lift = .03
	else:
		strength = .48
	var seed := _rng.randf()
	var size := lerpf(.30,.79,seed) * (.6 if strength<.3 else 1.)
	var rot := Basis(Quaternion(Vector3.UP,normal)).scaled(Vector3.ONE*size)
	var xform := Transform3D(rot,pos+normal*lift)
	_puddles.set_instance_transform(_cursor,xform)
	_puddles.set_instance_custom_data(_cursor,Color(_clock,seed,strength,1.))
	_cursor = (_cursor+1)%POOL_SIZE
	if _puddles.visible_instance_count<POOL_SIZE:
		_puddles.visible_instance_count += 1

func _exit_tree()->void:
	if _enabled and _water:
		_water.set_shader_parameter("shower",0.)


