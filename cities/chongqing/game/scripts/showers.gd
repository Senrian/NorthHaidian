extends Node3D
## Light pools follow the street furniture nearest to the current camera.
const RAIN=preload("res://shaders/rain.gdshader")
const STREET=preload("res://shaders/asphalt.gdshader")
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const TINT:=Color("ffcd86")
const SURFACE:=Color("dfecff")
var w
var sources:=[]
var glass:=ShaderMaterial.new()
var paving:=[]
var drops:=MultiMeshInstance3D.new()
var dynamic_lights:Array[SpotLight3D]=[]
var scatter:=RandomNumberGenerator.new()
var angle:=.0
var wet:=false
var dark:=.0
var slant:=1.
var retune:=0.
var wet_update:=0.
var rim:=[]
var canopy:=false
var flash:=1.
var last:=Vector3.INF
var q_time:=.0
var spare:=[]
func build(host):
	w=host
	scatter.seed=980315
	glass.shader=RAIN
	_cloud()
	_floor()
	# These are actual lamp heads in the scene, plus a few shuttered shop windows.
	for point in w.district.lit:
		sources.append(point)
	for x in range(-113,121,13):
		for y in [7.,20.8]:
			if x>23 and x<64:continue
			sources.append([Vector3(x,y+3.718,6.2 if y<14. else 11.63),TINT,7.3,2.92])
	for corner in [Vector3(-79.,12.,-25.),Vector3(53.,12.3,-25.),Vector3(-1216.,12.52,-22.),Vector3(27.,12.,-384.),Vector3(738.,24.,227.),Vector3(-7.,60.,248.),Vector3(236.,12.,-33.)]:
		sources.append([corner,TINT,11.26,3.87])
	for k in 4:
		var loc:Vector3=w.district.POSTS[k%3] if k<3 else Vector3(289.,265.,1659.)
		sources.append([loc+U*4.3,TINT,11.64,4.18])
	if w.hill:
		for k in range(8,479,28):sources.append([w.hill.points[k]+U*2.32,TINT,5.92,2.82])
	for j in 15:
		var light:=SpotLight3D.new()
		light.visible=false
		light.shadow_enabled=false
		light.light_specular=.52
		light.spot_angle=52.6
		light.spot_angle_attenuation=.831
		light.spot_attenuation=.94
		light.rotation.x=-PI*.5
		light.light_cull_mask=3
		add_child(light)
		dynamic_lights.append(light)
	q_time=.13
func _cloud():
	var rain:=MultiMesh.new()
	var drop:=QuadMesh.new()
	rain.transform_format=MultiMesh.TRANSFORM_3D
	rain.use_custom_data=true
	rain.mesh=drop
	rain.instance_count=4900
	for i in rain.instance_count:
		var p:=Vector3(scatter.randf_range(-13.4,11.6),.0,scatter.randf_range(-12.48,12.5))
		rain.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
		rain.set_instance_custom_data(i,Color(scatter.randf(),scatter.randf(),scatter.randf(),scatter.randf()))
	drops.multimesh=rain
	drops.material_override=glass
	drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.layers=2
	drops.extra_cull_margin=11.
	drops.visible=false
	add_child(drops)
func _floor():
	for key in ["road","stone","tile"]:
		var pool=w.district.q if key=="road" else w.district.flooring
		var old:StandardMaterial3D=pool.mat(key)
		var mat:=ShaderMaterial.new()
		mat.shader=STREET
		mat.set_shader_parameter("grain",old.albedo_texture)
		mat.set_shader_parameter("bumps",old.normal_texture)
		mat.set_shader_parameter("concrete",.0 if key=="road" else 1.)
		for a in pool.root.get_children():
			if a is MultiMeshInstance3D and a.material_override==old:a.material_override=mat
		paving.append(mat)
func update_time(_hour:float,d:float):
	wet=w.weather==2
	dark=d
	for p in paving:
		p.set_shader_parameter("rain",1. if wet else .0)
		p.set_shader_parameter("night",dark)
	glass.set_shader_parameter("twilight",dark)
	last=Vector3.INF
	wet_update=0.
	retune=.0
	_detail()
func _detail():
	var wants:bool=wet and w.quality>0
	w.light.env.ssr_enabled=wants
	if wants:
		w.light.env.ssr_max_steps=64 if w.quality==2 else 36
		w.light.env.ssr_depth_tolerance=.65
		w.light.env.ssr_fade_in=.268
		w.light.env.ssr_fade_out=1.711
	drops.multimesh.visible_instance_count=[2050,3690,4900][w.quality]
func _inside(pos:Vector3):
	var org:Vector3=pos+U*.047
	var ray:=PhysicsRayQueryParameters3D.create(org,org+U*65.,1,[w.player.get_rid()])
	var solid:=get_world_3d().direct_space_state.intersect_ray(ray)
	canopy=not solid.is_empty()
	if w.active and w.active in [w.modules.get("cable"),w.modules.get("transit"),w.modules.get("huiguan"),w.modules.get("longmen")]:
		canopy=true
	if w.active and w.active==w.modules.get("cruise") and w.active.pivot==1:canopy=true
func _retune(pos:Vector3):
	if w.weather==2:_inside(pos)
	var count:int=[5,10,15][w.quality]
	var groups:=[]
	if dark>.071 or wet:
		for q in sources:
			var dist:float=pos.distance_squared_to(q[0])
			if dist>6116.:continue
			groups.append([dist,q])
		groups.sort_custom(func(a,b):return a[0]<b[0])
	for i in dynamic_lights.size():
		var spot:=dynamic_lights[i]
		if i>=mini(count,groups.size()):
			spot.visible=false
			continue
		var group:Array=groups[i]
		var info:Array=group[1]
		spot.spot_range=info[2]
		spot.global_position=info[0]
		spot.light_color=info[1]
		var energy:float=(dark*.838+.371 if wet else dark)
		spot.light_energy=float(info[3])*energy*(1.-smoothstep(36.,78.,sqrt(group[0])))
		spot.visible=spot.light_energy>.013
func _process(dt:float):
	if not w.ready_for_play:return
	var pos:Vector3=w.cam.global_position
	retune-=dt
	wet_update-=dt
	q_time-=dt
	if q_time<.0:
		_detail()
		q_time=.54
	if retune<=0. or last.distance_squared_to(pos)>180.:
		_retune(pos)
		retune=.258
		last=pos
	if wet_update<=0.:
		slant=move_toward(slant,.0 if wet and canopy else 1.,.372)
		wet_update=.049
		glass.set_shader_parameter("density",slant)
		if w.sounds:w.sounds.rain_factor=slant
	drops.visible=wet and slant>.047
	if drops.visible:
		var base:Vector3=pos-w.cam.global_basis.z*2.24
		drops.global_position=base
