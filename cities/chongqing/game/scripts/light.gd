extends Node
var env:=Environment.new()
var sun:=DirectionalLight3D.new()
var sky:=ShaderMaterial.new()
var water:=ShaderMaterial.new()
var mirror:SubViewport
var water_cam:Camera3D
var sea:=MeshInstance3D.new()
var camera:Camera3D
var weather:=0
var dark:=.0
var hour:=18.96
var high:=false
var simple:=false
var host
var tick:=0
var last_position:=Vector3.INF
var last_heading:=Vector3.INF
var last_fov:=.0
var repaint:=0
var stand:=false
const TIMES:=[18.96,21.,6.85,10.55,16.46,18.22]
const TITLES:=["蓝调初夜","万家灯火","山城破晓","江畔晴日","午后风起","金色晚霞"]
const CLIMATE:=["晴","薄雾","雨"]
func build(w):
	host=w
	camera=w.cam
	simple=w.quality==0
	high=w.quality==2
	sky.shader=preload("res://shaders/sky.gdshader")
	sky.set_shader_parameter("noon",load("res://assets/surface/kloofendal_48d_partly_cloudy_puresky_hdri.hdr"))
	sky.set_shader_parameter("dusk",load("res://assets/surface/qwantani_dusk_2_puresky_hdri.hdr"))
	env.sky=Sky.new()
	env.sky.sky_material=sky
	env.sky.radiance_size=Sky.RADIANCE_SIZE_128
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_sky_contribution=.32
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_white=4.
	env.fog_enabled=true
	env.glow_enabled=true
	env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_intensity=.63
	env.glow_strength=.94
	env.glow_hdr_threshold=.87
	env.ssao_radius=1.73
	env.ssao_intensity=1.7
	env.ssao_power=1.24
	env.ssao_horizon=.082
	env.ssao_detail=.68
	env.ssao_light_affect=.36
	var world:=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	sun.shadow_enabled=true
	sun.light_angular_distance=.64
	sun.shadow_bias=.045
	sun.shadow_normal_bias=1.8
	sun.directional_shadow_blend_splits=true
	sun.directional_shadow_split_1=.041
	sun.directional_shadow_split_2=.136
	sun.directional_shadow_split_3=.4
	add_child(sun)
	water.shader=preload("res://shaders/river.gdshader")
	var plane:=PlaneMesh.new()
	plane.size=Vector2(9400,8000)
	sea.mesh=plane
	sea.layers=4
	sea.material_override=water
	sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	if DisplayServer.get_name()!="headless":
		mirror=SubViewport.new()
		mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
		mirror.own_world_3d=false
		mirror.handle_input_locally=false
		mirror.gui_disable_input=true
		mirror.positional_shadow_atlas_size=0
		add_child(mirror)
		mirror.world_3d=get_viewport().world_3d
		water_cam=Camera3D.new()
		water_cam.cull_mask=1
		water_cam.near=.28
		water_cam.far=4700.
		mirror.add_child(water_cam)
		water_cam.current=true
		water.set_shader_parameter("reflection",mirror.get_texture())
	quality(w.quality)
	set_process(false)

func quality(i:int):
	simple=i==0
	high=i==2
	env.ssao_enabled=not simple
	sun.directional_shadow_max_distance=85. if simple else (260. if high else 164.)
	if mirror:
		repaint=0
		var w:=[480,815,1152][i] as int
		mirror.size=Vector2i(w,roundi(float(w)*9./16.))

func apply(i:int,rain:int):
	repaint=0
	weather=rain
	hour=TIMES[i]
	dark=[.82,1.,.19,0.,.0,.34][i]
	var haze:Color=Color(["647fa3","3a5882","e8b799","bbd8e5","d5dedd","f0aa82"][i])
	var illumination:Color=Color(["9caed1","91a8db","d8c3b0","b2c8db","c8cee1","dcbcae"][i])
	var sun_dir:=Vector3(-.79,[.09,.56,.13,.84,.446,.151][i],.29).normalized()
	if i in [2,3]:sun_dir.x*=-1
	if i==1:sun_dir=Vector3(-.63,.428,-.647).normalized()
	var cloud:float=[.07,.67,1.][weather]
	sky.set_shader_parameter("animated",true)
	sky.set_shader_parameter("orbit_sun",sun_dir)
	sky.set_shader_parameter("sky_mix",[Vector3(.018,.115,.867),Vector3(0,0,1),Vector3(.21,.79,0),Vector3(1,0,0),Vector3(.94,.06,.0),Vector3(.056,.944,0)][i])
	sky.set_shader_parameter("aureole",.005 if i in [0,1] else .57)
	sky.set_shader_parameter("sky_horizon",haze)
	sky.set_shader_parameter("sky_ground",haze.darkened(.4))
	sky.set_shader_parameter("cloudiness",cloud)
	sky.set_shader_parameter("rain",1. if weather==2 else 0.)
	env.ambient_light_color=illumination
	env.ambient_light_energy=[.79,.64,.76,.86,.8,.74][i]
	env.background_energy_multiplier=[.83,1.17,.86,.81,.77,.91][i]
	env.tonemap_exposure=1.05 if dark>.62 else 1.
	env.fog_light_color=haze
	env.fog_density=[.00037,.00117,.00109][weather]
	env.fog_light_energy=.88 if dark<.7 else .45
	env.fog_sky_affect=.19
	env.fog_aerial_perspective=.36
	env.fog_sun_scatter=.076
	sun.look_at_from_position(sun_dir*60.,Vector3.ZERO)
	sun.light_color=Color(["ffc997","a8bcff","ffca91","fff4e2","ffe0bc","ffb372"][i])
	sun.light_energy=[.42,.35,1.73,2.14,1.92,1.72][i]*[1.,.65,.25][weather]
	water.set_shader_parameter("night",dark)
	water.set_shader_parameter("river_color",Color("466254").darkened(dark*.64))
	water.set_shader_parameter("haze",haze)
	water.set_shader_parameter("sun",sun_dir)
	water.set_shader_parameter("wet",1. if rain==2 else 0.)

func reflect_view():
	if not mirror:return
	var pos:=camera.global_position
	var v:=-camera.global_basis.z
	var water_visible:=v.y<.61 and (pos.y>100. or pos.z<76. or pos.z>440. or pos.x>520. or pos.x< -1480.)
	if pos.y<57.:
		if pos.z>1134. or pos.z< -486.:water_visible=false
		elif pos.z> -36. and pos.z<67. and v.z>.863 and pos.x<492.:water_visible=false
		elif pos.z>443. and pos.z<578. and v.z<-.861 and pos.x<485.:water_visible=false
		elif pos.z< -376. and v.z<-.84:water_visible=false
		elif pos.z>998. and v.z>.85:water_visible=false
	if not water_visible:
		if stand:water.set_shader_parameter("mirror_ok",0.)
		repaint=0
		stand=false
		return
	if not stand:water.set_shader_parameter("mirror_ok",1.)
	stand=true
	tick+=1
	var now:=Time.get_ticks_msec()
	var idle:=last_position.is_finite() and last_position.distance_squared_to(pos)<.0018 and last_heading.dot(v)>.999998 and absf(last_fov-camera.fov)<.02
	if repaint>0 and (last_heading.dot(v)>.994 and simple and tick%2==0 or idle and now<repaint):return
	last_position=pos
	last_heading=v
	last_fov=camera.fov
	repaint=now+(85 if simple else (20 if high else 48))
	var flip:=Vector3(1,-1,1)
	var f:=(v*flip).normalized()
	water_cam.global_transform=Transform3D(Basis.looking_at(f,-camera.global_basis.y*flip),pos*flip)
	water_cam.fov=camera.fov
	mirror.render_target_update_mode=SubViewport.UPDATE_ONCE
