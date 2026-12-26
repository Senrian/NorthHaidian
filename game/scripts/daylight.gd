extends Node
## The route preset follows actual travel. Free time advances by half a game
## minute per second. Manual times are stable for photos and navigation.
enum Pace { HOLD, PLAY, ROUTE }
const PRESETS:=[14.,17.5,20.5,6.25]
const ENV_VALUES:=["fog_density","fog_sun_scatter","ambient_light_sky_contribution","ambient_light_energy","tonemap_exposure","glow_intensity","glow_bloom","adjustment_contrast","adjustment_saturation"]
const SKY_COLORS:=["sky_top","sky_horizon","sky_ground"]
const WATER_COLORS:=["water_deep","water_shallow","sky_reflect","sun_glint"]
var w:CampusWorld
var p:PlayerController
var hud:CampusHud
var pace:=Pace.HOLD
var hour:=14.
var preset:=0
var progress:=0.
var orbit:=false
var _samples:Array[Dictionary]=[]
var _weather:=-1
var _elapsed:=0.
var _age:=0.
var _last_applied:=-100.
var _bays:Array[ShaderMaterial]=[]
var _lamps_level:=-1.
var _minutes:=-1

func setup(world:CampusWorld,actor:PlayerController,ui:CampusHud)->void:
	w=world
	p=actor
	hud=ui
	w.env.sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	for key in w.mats.d:
		if key.begins_with("bay_") and w.mats.d[key] is ShaderMaterial:_bays.append(w.mats.d[key])

func _capture()->void:
	_samples.clear()
	for i in 3:
		w.apply_time(i)
		var s:={"fog":w.env.fog_light_color,"lamp":w.sun.light_color,"sun":w.sun.light_energy}
		for k in ENV_VALUES:s[k]=w.env.get(k)
		for k in SKY_COLORS:s[k]=w.mats.sky_material.get_shader_parameter(k)
		for k in WATER_COLORS:s[k]=w.mats.water_material.get_shader_parameter(k)
		s.far_hill=w.mats.d["mountain_far"].albedo_color
		s.near_hill=w.mats.d["mountain_near"].albedo_color
		s.reflectivity=w.mats.water_material.get_shader_parameter("reflectivity")
		_samples.append(s)
	_weather=w.weather
	_lamps_level=-1.

func set_weather(index:int)->void:
	w.weather=clampi(index,0,3)
	if orbit:render_hour(hour)
	else:
		_weather=-1
		_lamps_level=-1.
		w.apply_time(w.time_index)

func go_preset(i:int)->void:
	preset=posmod(i,PRESETS.size())
	pace=Pace.HOLD
	hour=PRESETS[preset]
	orbit=preset==3
	if orbit:render_hour(hour)
	else:
		w.apply_time(preset)
		_lamps_level=-1.
		hud.set_time(preset)
	_minutes=-1

func toggle()->void:
	if pace==Pace.HOLD:
		pace=Pace.PLAY
		orbit=true
		render_hour(hour)
		hud.show_toast("时间流动    每分钟经过半小时    Shift+T 定格")
	else:
		pace=Pace.HOLD
		hud.show_toast("光线已定格    Shift+T 继续    T 切换时段")
		_display(true)

func start_journey()->void:
	pace=Pace.ROUTE
	orbit=true
	progress=0.
	render_hour(route_hour(0.))

func detach_route()->void:
	if pace==Pace.ROUTE:
		pace=Pace.PLAY
		_display(true)

func route_hour(u:float)->float:
	# Late light reaches the pass. The last stretch descends into the blue hour.
	if u<.51:return lerpf(15.32,17.15,u/.51)
	if u<.72:return lerpf(17.15,17.82,(u-.51)/.21)
	if u<.92:return lerpf(17.82,18.70,(u-.72)/.20)
	return lerpf(18.70,19.6,clampf((u-.92)/.08,0.,1.))

func _process(delta:float)->void:
	if not orbit or pace==Pace.HOLD or not w or not w.visible or p.frozen:return
	var step:=minf(.16,delta)
	_elapsed+=step
	_age+=step
	if _elapsed<.143:return
	var dt:=_elapsed
	_elapsed=0.
	if pace==Pace.ROUTE:
		if p.riding and p.touring and not p.reverse_route:
			progress=maxf(progress,clampf(float(p.route_index)/float(p.north.road.size()-5),0.,1.))
			hour=route_hour(progress)
		elif not p.riding or (p.reverse_route and p.touring) or (not p.touring and absf(p.bike_speed)>.3):
			detach_route()
		elif p.route_index>=p.north.road.size()-8:
			hour=route_hour(1.)
			detach_route()
	elif pace==Pace.PLAY:
		hour=fposmod(hour+dt/120.,24.)
	if absf(hour-_last_applied)<.0005:return
	render_hour(hour)

func _display(force:=false)->void:
	var t:=posmod(roundi(hour*60.),1440)
	if t==_minutes and not force:return
	_minutes=t
	var part:="深夜"
	if t>=315 and t<450:part="晨光"
	elif t>=450 and t<720:part="上午"
	elif t>=720 and t<999:part="午后"
	elif t>=999 and t<1092:part="日落"
	elif t>=1092 and t<1146:part="暮色"
	elif t>=1146:part="夜晚"
	hud.time_chip.text="%s · %02d:%02d"%[part,t/60,t%60]

func _lights(val:float)->void:
	if absf(_lamps_level-val)<.006 and val>0. and val<2.:return
	if is_equal_approx(_lamps_level,val):return
	_lamps_level=val
	var a:=mini(1,floori(val))
	var k:=val-a
	for key in Mats.EMISSIVE_PROFILES:
		if not w.mats.d.has(key):continue
		var profile:Array=Mats.EMISSIVE_PROFILES[key]
		w.mats.d[key].emission_energy_multiplier=lerpf(profile[a],profile[a+1],k)
	for mat in _bays:mat.set_shader_parameter("lights",lerpf([.035,.85,1.75][a],[.035,.85,1.75][a+1],k))
	var strength:=lerpf([0.,2.4,3.2][a],[0.,2.4,3.2][a+1],k)
	for lamp in w.lamp_lights:
		if not is_instance_valid(lamp):continue
		var light:Light3D=lamp
		var offset:=absf(sin(light.position.x*.71+light.position.z*.311))*.292
		var energy:=strength*smoothstep(offset,offset+.46,strength)
		light.visible=energy>.018
		light.light_energy=energy
	for lamp in w.room_lights:
		if is_instance_valid(lamp):lamp.light_energy=float(lamp.get_meta("base",2.))*lerpf([.3,.92,1.2][a],[.3,.92,1.2][a+1],k)

func render_hour(hours:float)->void:
	if _weather!=w.weather or _samples.is_empty():_capture()
	orbit=true
	hour=fposmod(hours,24.)
	_last_applied=hour
	var ha:=(hour-12.)*PI/12.
	var lat:=deg_to_rad(40.3)
	var sun:=Vector3(-sin(ha),cos(lat)*cos(ha),sin(lat)*cos(ha)).normalized()
	var altitude:=asin(sun.y)
	var azimuth:=rad_to_deg(atan2(sun.x,sun.z))
	var moon:=Vector3(-sun.x*.83+.15,maxf(.142,-sun.y+.27),-.63*sun.z-.4).normalized()
	var day:=smoothstep(.117,.53,altitude)
	var night:=1.-smoothstep(-.187,.041,altitude)
	var gold:=maxf(0.,1.-night-day)
	var key:=2 if night>.59 else (0 if day>.52 else 1)
	w.time_index=key
	preset=3 if hour>=4.8 and hour<9.0 else key
	var s0:Dictionary=_samples[0]
	var s1:Dictionary=_samples[1]
	var s2:Dictionary=_samples[2]
	var blend:=Vector3(day,gold,night)
	var light:=sun if altitude>=-.004 else moon
	var sky:=w.mats.sky_material
	var lake:=w.mats.water_material
	var direct:=w.sun
	direct.rotation=Vector3(-asin(clampf(light.y,.025,.999)),atan2(light.x,light.z),0.)
	var sun_power:float=s0.sun*day+s1.sun*gold
	var moon_power:float=s2.sun*smoothstep(.048,.99,night)
	direct.light_energy=sun_power*smoothstep(0.,.133,altitude) if altitude>=-.004 else moon_power*smoothstep(.004,.109,-altitude)
	direct.light_color=s1.lamp.lerp(s0.lamp,day) if altitude>=-.004 else s2.lamp
	for k in ENV_VALUES:w.env.set(k,float(s0[k])*day+float(s1[k])*gold+float(s2[k])*night)
	var first_light:float=gold*smoothstep(.26,.86,sun.x)
	if first_light>.0:direct.light_color=direct.light_color.lerp(Color("ffcb92"),first_light*.73)
	var blue_hour:=smoothstep(.0,.42,night)*(1.-smoothstep(.77,1.,night))
	w.env.fog_light_color=(s0.fog*day+s1.fog*gold+s2.fog*night).lerp(Color(.296,.366,.496),blue_hour*.63)
	w.env.fog_light_color=w.env.fog_light_color.lerp(Color("afc5d1"),.73*first_light)
	w.env.fog_density*=1.+.15*blue_hour+.82*first_light
	w.env.ambient_light_energy*=1.+.26*blue_hour
	w.env.tonemap_exposure*=1.+.087*blue_hour
	for k in SKY_COLORS:sky.set_shader_parameter(k,s0[k]*day+s1[k]*gold+s2[k]*night)
	sky.set_shader_parameter("sun_dir",light)
	sky.set_shader_parameter("orbit_sun",sun)
	sky.set_shader_parameter("moon_dir",moon)
	sky.set_shader_parameter("animated",true)
	sky.set_shader_parameter("sky_mix",blend)
	sky.set_shader_parameter("wind_offset",_age*.016)
	for k in WATER_COLORS:lake.set_shader_parameter(k,s0[k]*day+s1[k]*gold+s2[k]*night)
	lake.set_shader_parameter("sun_dir",light)
	lake.set_shader_parameter("reflectivity",s0.reflectivity*day+s1.reflectivity*gold+s2.reflectivity*night)
	w._set_mountains(s0.far_hill*day+s1.far_hill*gold+s2.far_hill*night,s0.near_hill*day+s1.near_hill*gold+s2.near_hill*night)
	var energy:=smoothstep(-.01,.056,altitude)*(1. if w.weather<2 else (.16 if w.weather==3 else .56))
	var info:=Vector4((azimuth+100.)*.06,altitude,energy,0.)
	for shader in [w.north.material,w.north.leaves]:
		if shader:
			shader.set_shader_parameter("use_path",true)
			shader.set_shader_parameter("evening",gold)
			shader.set_shader_parameter("path_light",info)
	_lights(clampf(1.-smoothstep(.051,.233,altitude)+1.-smoothstep(-.155,.063,altitude),0.,2.))
	_display()

