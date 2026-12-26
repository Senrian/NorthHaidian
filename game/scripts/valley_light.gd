extends Node3D
## Forward+ haze uses the scene's shadow maps. Wetland mist and the valley
## below the ridge are separate layers so the upper slopes can stay clear.
const Mist=preload("res://shaders/valley_air.gdshader")
var h
var e:Environment
var sun:DirectionalLight3D
var climate:ShaderMaterial
var jade:ShaderMaterial
var tarn:ShaderMaterial
var woods:ShaderMaterial
var time:=.0
var _stamp:=Vector4.INF
var _inside:=false
var _area:=-1.
var _eye:=Vector3.INF
var _quality:=-1
var _clearing:=1.
var previous:=0.
var _next:=0.
var gust:=Vector2.ZERO
var bands:Array=[]
var can_render:=false
var locked:=false
var _sky:ShaderMaterial
var _water:ShaderMaterial
var _last_sun:=0.
var _zone:=""
var _breeze:=0.
var _delay:=0.

static func install(life):
	var n:=new()
	n.name="ValleyLight"
	n.h=life
	life.world.add_child(n)
	n._start()
	return n

func _start()->void:
	e=h.world.env
	sun=h.world.sun
	_sky=h.world.mats.sky_material
	_water=h.world.mats.water_material
	can_render=DisplayServer.get_name()!="headless" and RenderingServer.get_current_rendering_method()=="forward_plus"
	locked=OS.get_cmdline_user_args().has("--air-off")
	if not can_render or locked:
		set_process(false)
		return
	e.volumetric_fog_albedo=Color(.895,.946,.979)
	e.volumetric_fog_length=92.
	e.volumetric_fog_detail_spread=1.88
	e.volumetric_fog_temporal_reprojection_enabled=true
	e.volumetric_fog_temporal_reprojection_amount=.852
	e.volumetric_fog_ambient_inject=.60
	e.volumetric_fog_gi_inject=0.
	e.volumetric_fog_sky_affect=.17
	e.volumetric_fog_anisotropy=.426
	sun.light_volumetric_fog_energy=1.18
	sun.directional_shadow_blend_splits=true
	sun.shadow_normal_bias=.52
	sun.shadow_blur=1.31
	e.fog_aerial_perspective=.28
	e.ssao_radius=1.18
	e.ssao_intensity=2.37
	e.ssao_power=1.66
	e.ssao_detail=.78
	e.ssao_light_affect=.19
	climate=ShaderMaterial.new()
	climate.shader=Mist
	woods=climate.duplicate()
	woods.set_shader_parameter("depth_scale",19.)
	woods.set_shader_parameter("floor_height",16.)
	woods.set_shader_parameter("wisp",.79)
	# Yuhu, southern wetlands, reservoir, old gardens, the lake in the valley.
	for lake in [[-978.,-1980.,216.,136.],[-117.,-111.,43.,35.],[211.,-2144.,159.,81.]]:
		_drift(Vector3(lake[0],2.6,lake[1]),Vector3(2.*lake[2],10.,2.*lake[3]),climate)
	tarn=climate.duplicate() as ShaderMaterial
	tarn.set_shader_parameter("floor_height",168.42)
	_drift(Vector3(-5910.,171.,-2085.),Vector3(320.,8.,176.),tarn)
	jade=climate.duplicate() as ShaderMaterial
	jade.set_shader_parameter("floor_height",93.1)
	_drift(Vector3(-6088.,95.7,-10218.),Vector3(390.,10.,126.),jade)
	_drift(Vector3(-1440.,25.,-70.),Vector3(704.,115.,773.),woods)
	_process(.16)
	print("[Valley] shadowed air ",e.volumetric_fog_enabled,", mist bands ",bands.size())

func _drift(p:Vector3,s:Vector3,m:ShaderMaterial)->void:
	var f:=FogVolume.new()
	f.shape=RenderingServer.FOG_VOLUME_SHAPE_BOX
	f.size=s
	f.material=m
	f.position=p
	f.visible=false
	add_child(f)
	bands.append(f)

func _process(dt:float)->void:
	if not can_render or locked:return
	time+=minf(.125,dt)
	_next-=dt
	if _next>0.:return
	_next=.065
	var frame_delta:=minf(.35,time-previous)
	previous=time
	var p:Vector3=h.player.camera.global_position
	var idx:int=h.world.time_index
	var wet:int=h.world.weather
	var mode:int=0 if h.main.window_guard.compact else 1
	var v:=sun.transform.basis.z.normalized()
	var alt:=v.y
	var ray:=clampf(sun.light_energy/2.45,0.,1.)
	var solar:float=h.main.daylight.hour
	var early:=smoothstep(4.5,5.86,solar)*(1.-smoothstep(6.7,9.1,solar))
	var dark:=smoothstep(18.19,19.22,solar)+(1.-smoothstep(4.7,5.94,solar))
	var evening:=smoothstep(15.42,17.4,solar)*(1.-smoothstep(18.,19.7,solar))
	var gold:=maxf(early,evening)
	var rain:=1. if wet>1 else 0.
	var movement:=(.25+.25*rain+.091*sin(time*.12))*frame_delta
	gust+=Vector2(.97,.39)*movement
	climate.set_shader_parameter("advection",gust)
	woods.set_shader_parameter("advection",gust*.62)
	jade.set_shader_parameter("advection",gust)
	tarn.set_shader_parameter("advection",gust)
	var dispersal:=clampf(early+.38*evening+.65*rain+.13*dark,0.,1.)
	if p.distance_squared_to(_eye)>.018 or mode!=_quality or not is_equal_approx(_area,dispersal):
		for f:FogVolume in bands:
			var outside:Vector3=(p-f.position).abs()-f.size*.5
			f.visible=mode>0 and dispersal>.005 and outside.max(Vector3.ZERO).length_squared()<10609.
		_eye=p
		_area=dispersal
		_zone=h.zone_at(p)
	var indoor:=not _zone.is_empty()
	var old:=_clearing
	_clearing=move_toward(_clearing,.084 if indoor else 1.,frame_delta*1.93)
	var k:=Vector4(alt,early,evening,float(wet)+.22*dark)
	if mode==_quality and _stamp==k and is_equal_approx(old,_clearing):return
	_stamp=k
	_quality=mode
	e.volumetric_fog_enabled=mode>0
	var daylight:=1.-dark
	e.volumetric_fog_density=(.00082+.00057*daylight+.00168*gold+.00111*rain)*_clearing
	e.volumetric_fog_anisotropy=lerpf(.403,.537,gold)*(1.-rain*.26)
	e.volumetric_fog_ambient_inject=.56-.19*gold+.12*rain
	sun.light_volumetric_fog_energy=(1.04+.37*gold)*(.62+.38*ray)
	climate.set_shader_parameter("density",(.0023+.013*early+.003*evening+.006*rain)*dispersal)
	tarn.set_shader_parameter("density",(.001+.014*early+.004*evening+.005*rain)*dispersal)
	jade.set_shader_parameter("density",(.0023+.013*early+.003*evening+.006*rain)*dispersal)
	woods.set_shader_parameter("density",(.002+.0028*gold+.003*rain)*dispersal)
	if h.world.mats.d.has("branch_skin"):h.world.mats.d.branch_skin.set_shader_parameter("rain",rain)
	_water.set_shader_parameter("breeze",.33+.43*rain+.39*(1.-early))
	_sky.set_shader_parameter("aureole",.64*daylight*(1.-rain))
