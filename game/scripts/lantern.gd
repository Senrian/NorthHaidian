extends Node3D
## A single physical lantern, borrowed at the eastern kitchen. Ownership,
## the user's carry preference and temporary suspension are separate states.
const KEY:="yard_lantern"
const HOOK:=Vector3(1.533,1.496,3.132)
const UP:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const HEIGHT:=.336
const TOP:=-.033
# The imported wick ends .213 m above the base of the .530 m scan.
const WICK:=Vector3(0.,TOP-HEIGHT*(1.-.213/.53),0.)
const HAND_LAYER:=1<<17
const REACH:=1.413
const TITLE:="从廊下取风灯"
const RETURN:="把风灯挂回廊下"
var h
var room
var p:PlayerController
var home:Vector3
var lamp:=Node3D.new()
var flame:=Node3D.new()
var hand:Node3D
var sleeve:Node3D
var pool:=SpotLight3D.new()
var ambient:=OmniLight3D.new()
var wick:=OmniLight3D.new()
var glass:StandardMaterial3D
var wood:StandardMaterial3D
var amber:=StandardMaterial3D.new()
var core:=StandardMaterial3D.new()
var glow:=StandardMaterial3D.new()
var owned:=false
var raised:=false
var suspended:=false
var _forced:=false
var _transfer:=0
var _phase:=.0
var _draw:=.0
var _lift_from:=.0
var _ring:=false
var _elapsed:=.0
var _dark:=.0
var _dormant:=.0
var _pace:=.0
var _stride:=.0
var _angle:=Vector2.ZERO
var _spin:=Vector2.ZERO
var _last_yaw:=.0
var _yaw_speed:=.0
var _last_velocity:=Vector3.ZERO
var _clear:=1.
var _reach:=1.
var _close_wall:=false
var _test_clear:PhysicsRayQueryParameters3D
var _last_view:=Vector3.INF
var _lit:=false

static func install(hub):
	var n:=new()
	n.name="WalkingLantern"
	n.h=hub
	n.room=hub.yard.kitchen
	n.p=hub.player
	hub.add_child(n)
	n.global_position=n.room.global_position
	n.home=n.to_global(HOOK)
	n._make()
	return n

func _make()->void:
	process_priority=11
	lamp.name="CandleLantern"
	add_child(lamp)
	_hook()
	_scan()
	_candle()
	_lights()
	# Use the same cuff and grip as the kitchen. Do not borrow live hands.
	hand=room.hands[0].duplicate(0)
	sleeve=room.arms[0].duplicate(0)
	add_child(hand)
	add_child(sleeve)
	for part in [hand,sleeve]:
		part.hide()
		for mi in part.find_children("*","MeshInstance3D",true,false):
			mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.layers=HAND_LAYER
	_test_clear=PhysicsRayQueryParameters3D.create(Vector3.ZERO,X,1,[p.get_rid()])
	_test_clear.hit_from_inside=true
	_dark=_night()
	_rest()
	_light(.0,.0,.0)
	h.action(KEY,home-UP*.207,REACH,TITLE,_use)
	set_physics_process(false)

func _hook()->void:
	var g:=Geo.new(room.m)
	# The bracket is pegged to the side of the door post. The hook is lower
	# than the tassels of the red lamp and clear of the door's swing.
	g.box("post",Vector3(.063,.402,.131),Vector3(1.284,1.461,2.808))
	g.box("oak",Vector3(.314,.066,.083),Vector3(1.412,1.632,2.808))
	g.box("lacquer",Vector3(.091,.059,.426),Vector3(1.529,1.634,2.965))
	g.box("brass",Vector3(.098,.065,.014),Vector3(1.529,1.634,3.154))
	g.box("oak",Vector3(.094,.06,.025),Vector3(1.529,1.634,3.178))
	g.cyl_between("post",Vector3(1.285,1.344,2.824),Vector3(1.527,1.619,2.961),.026,12)
	for y in [1.339,1.562,1.639]:
		g.cyl_between("iron",Vector3(1.268,y,2.82),Vector3(1.268,y,2.884),.013,12)
		g.sphere("brass",.008,Vector3(1.268,y,2.884),1.,12,6)
	g.cyl("iron",.021,.022,.015,Vector3(1.533,1.591,3.103),16)
	# Bent metal hook and hammered end.
	var wire:=[Vector3(.0,.115,-.029),Vector3(.0,.013,-.029),Vector3(.0,-.009,-.025),Vector3(.0,-.016,-.011),Vector3(.0,-.016,.008),Vector3(.0,-.009,.019),Vector3(.0,.008,.022)]
	for i in range(1,wire.size()):
		g.cyl_between("iron",HOOK+wire[i-1],HOOK+wire[i],.0054,9)
		g.sphere("iron",.0054,HOOK+wire[i],1.,9,5)
	g.sphere("brass",.0083,HOOK+wire.back(),1.,11,6)
	# Small wood tag below the window, readable after the lamp is borrowed.
	var card:=Vector3(1.619,1.006,2.777)
	g.box("post",Vector3(.303,.114,.042),card)
	g.box("oak",Vector3(.288,.102,.012),card+Z*.024)
	for s:float in [-1.,1.]:
		g.sphere("brass",.006,card+Vector3(s*.124,.0,.031),1.,9,5)
	room._txt("夜 行 借 灯",card+Z*.031,.039,"f1d9ad",.0,self)
	room._batch(g,"CedarPegAndHook",24.,self)

func _scan()->void:
	var model:Node3D=h.yard.model(lamp,"wooden_lantern_01",UP*(TOP-HEIGHT),HEIGHT,0.,-1,39.)
	for mi:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		mi.layers=HAND_LAYER
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for j in mi.mesh.get_surface_count():
			var source:=mi.get_active_material(j) as StandardMaterial3D
			if not source:continue
			if j>0 or source.resource_name.contains("glass"):
				if not glass:
					# A thin, smoke-stained pane, with the original dirt and normal maps.
					glass=source.duplicate()
					glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
					glass.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
					glass.cull_mode=BaseMaterial3D.CULL_BACK
					glass.albedo_color=Color(.953,.829,.666,.198)
					glass.metallic=.113
					glass.roughness=.459
					glass.normal_scale=.72
					glass.emission_enabled=true
					glass.emission=Color("ffb165")
					glass.emission_energy_multiplier=.0
					glass.render_priority=1
				mi.set_surface_override_material(j,glass)
			else:
				if not wood:
					wood=source.duplicate()
					wood.emission_enabled=true
					wood.emission_texture=wood.albedo_texture
					wood.emission=Color("ffc486")
					wood.emission_energy_multiplier=.0
				mi.set_surface_override_material(j,wood)
	var g:=Geo.new(room.m)
	# A bamboo grip and two brass loops carry the lantern by the scanned bail.
	g.cyl_between("post",-X*.057,X*.057,.012,14)
	for side:float in [-1.,1.]:
		g.cyl_between("brass",X*(.047*side),X*(.054*side),.013,15)
		g.cyl_between("copper",X*(.037*side),Vector3(.022*side,TOP-.002,.0),.0027,8)
		g.torus("brass",.0061,.0017,Vector3(.021*side,TOP-.004,-.003),Basis(Z,PI*.5),13,5)
	for i in 22:
		g.torus("rope",.012,.0009,X*(.0036*i-.0378),Basis(Z,PI*.5),14,4)
	var carrier:MeshInstance3D=room._batch(g,"WrappedGrip",8.,lamp,false)
	carrier.layers=HAND_LAYER


func _candle()->void:
	lamp.add_child(flame)
	flame.name="Candle"
	flame.position=WICK
	var mats:Dictionary=room.m.duplicate()
	for m:StandardMaterial3D in [amber,core]:
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.emission_enabled=true
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		m.emission_energy_multiplier=1.156
	amber.emission=Color("ff822b")
	amber.albedo_color=Color("ff7113")
	amber.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	amber.albedo_color.a=.737
	core.emission=Color("ffdc86")
	core.albedo_color=Color("fff6ce")
	mats.ember=core
	mats.flame=amber
	var g:=Geo.new(mats)
	room._turn(g,"ember",Vector3.ZERO,[[.0006,.0],[.00357,.002],[.00376,.007],[.00136,.014],[.0002,.019]],12)
	room._turn(g,"flame",Vector3.ZERO,[[.0007,.0],[.0049,.004],[.0058,.011],[.0032,.016],[.00083,.024],[.00024,.031]],13)
	var mi:MeshInstance3D=room._batch(g,"Wick",24.,flame,false)
	mi.layers=HAND_LAYER
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([.0,.061,.183,.381,.694,1.])
	ramp.colors=PackedColorArray([Color(1.,1.,1.,.95),Color(1.,.86,.56,.72),Color(1.,.76,.32,.34),Color(1.,.55,.21,.093),Color(1.,.38,.11,.024),Color(1.,.29,.1,.0)])
	var halo:=GradientTexture2D.new()
	halo.gradient=ramp
	halo.width=96
	halo.height=96
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(.5,.5)
	halo.fill_to=Vector2(1.,.5)
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	glow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	glow.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
	glow.albedo_texture=halo
	glow.albedo_color=Color("ffc66e")
	var plane:=QuadMesh.new()
	plane.size=Vector2(.117,.145)
	plane.material=glow
	var glass_light:=MeshInstance3D.new()
	glass_light.mesh=plane
	glass_light.position=UP*.012
	glass_light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass_light.layers=HAND_LAYER
	glass_light.visibility_range_end=19.
	flame.add_child(glass_light)

func _lights()->void:
	add_child(pool)
	lamp.add_child(ambient)
	lamp.add_child(wick)
	for l:Light3D in [pool,ambient,wick]:
		l.light_color=Color("ffbf7e")
		l.light_specular=.422
		l.light_volumetric_fog_energy=.0
		l.light_indirect_energy=.0
		l.light_energy=.0
		l.visible=false
		l.light_cull_mask=1
	pool.name="PathLight"
	pool.spot_range=6.73
	pool.spot_angle=68.
	pool.spot_attenuation=.891
	pool.spot_angle_attenuation=.643
	pool.shadow_enabled=true
	pool.shadow_bias=.062
	pool.shadow_normal_bias=.42
	pool.shadow_opacity=.76
	pool.light_size=.025
	ambient.name="NearField"
	ambient.omni_range=2.74
	ambient.omni_attenuation=1.063
	ambient.position=WICK
	ambient.distance_fade_enabled=true
	ambient.distance_fade_begin=19.
	ambient.distance_fade_length=9.
	# A separate short-range light keeps the sleeve, fingers and wood at
	# candle exposure without dazzling them with the longer-range light.
	wick.name="InnerGlow"
	wick.omni_range=.526
	wick.omni_attenuation=.731
	wick.light_cull_mask=HAND_LAYER
	wick.position=WICK
	wick.light_color=Color("ffab68")
	wick.distance_fade_enabled=true
	wick.distance_fade_begin=8.
	wick.distance_fade_length=7.

func _night()->float:
	var hour:float=h.main.daylight.hour
	return 1.-smoothstep(5.49,7.36,hour)+smoothstep(16.673,18.741,hour)

func _light(dt:float,yaw:float,pitch:float)->void:
	_dark=lerpf(_dark,_night(),1.-exp(-dt*5.71))
	var moving:=_draw if owned or _transfer else 0.
	if _transfer!=0:
		var f:=smoothstep(.198,.877,_phase)
		moving*=f if _transfer>0 else 1.-f
	var level:=_dark
	if owned and _transfer==0:level*=smoothstep(.024,.626,_draw)
	var show_light:=level>.007 and lamp.visible
	if not show_light and not _lit and not flame.visible:return
	if _lit!=show_light or not _lit:
		_lit=show_light
		flame.visible=_lit
		wick.visible=_lit
		ambient.visible=_lit
		if not _lit:
			pool.hide()
			pool.light_energy=.0
			ambient.light_energy=.0
			wick.light_energy=.0
			if wood:wood.emission_energy_multiplier=.0
			if glass:glass.emission_energy_multiplier=.0
			return
	var damp:=.943+.036*sin(_elapsed*13.82)+.029*cos(_elapsed*29.51)+.021*sin(_elapsed*18.27)
	flame.scale=Vector3(1.,.98+.084*cos(16.24*_elapsed)+.047*sin(_elapsed*34.1),1.)
	flame.rotation.z=.063*sin(17.89*_elapsed)-.42*_angle.y
	flame.rotation.x=.077*cos(10.73*_elapsed)-.42*_angle.x
	core.emission_energy_multiplier=1.84*damp*level
	amber.emission_energy_multiplier=1.53*damp*level
	if wood:wood.emission_energy_multiplier=.028*level*damp
	if glass:glass.emission_energy_multiplier=.873*level*damp
	wick.light_energy=.194*level*damp
	ambient.light_energy=.892*level*(.621+.379*damp)
	pool.visible=moving>.108
	if pool.visible:
		# Point the broad pool at the ground ahead, with a little of the
		# pendulum motion but without steering it vertically like a torch.
		var aim:=Basis(UP,yaw+.086-.17*_angle.y)*Basis(X,-.758+.194*pitch+.172*_angle.x)
		pool.global_transform=Transform3D(aim,lamp.global_transform*WICK)
		pool.light_energy=3.169*level*(.86+.14*damp)*smoothstep(.108,.841,moving)
	else:pool.light_energy=.0


func _use()->String:
	if _transfer!=0:return ""
	_transfer=-1 if owned else 1
	owned=not owned
	raised=owned
	_phase=.0
	_ring=false
	_lift_from=_draw
	_close_wall=false
	_clear=1.
	_reach=1.
	_last_view=Vector3.INF
	h.actions[KEY].enabled=false
	h.label(KEY,RETURN if owned else TITLE)
	if not owned:return "风灯挂回原处。"
	if _night()<.08:return "带上风灯，天暗会亮起    按句号键 . 收放"
	return "提起木风灯    按句号键 . 收放，回到门廊可挂回"

func suspend(value:=true)->void:
	_forced=value

func toggle()->bool:
	if not owned:return false
	raised=not raised
	if not suspended:h.sound("click",p.camera.global_position)
	return raised

func _input(event:InputEvent)->void:
	if not (event is InputEventKey and event.pressed and not event.echo):return
	if event.keycode!=KEY_PERIOD and event.physical_keycode!=KEY_PERIOD:return
	if event.alt_pressed or event.ctrl_pressed or event.meta_pressed:return
	if not h.main._input_ready or h.main._shot_mode or h.main.atlas_open or h.main.window_guard.active:return
	if h.modal!="" or h.hud.bigmap_visible or h.hud.guide_visible:return
	if h.decorating() or h.seated or h.photograph or (h.ferry and h.ferry.passage):
		get_viewport().set_input_as_handled()
		return
	if not owned:
		h.hud.show_toast("在柴火灶房门外右手边，按 E 借一盏风灯",2.64)
	else:
		toggle()
		if not raised:h.hud.show_toast("收起风灯    按句号键 . 再提起",1.83)
		elif suspended:h.hud.show_toast("回到室外步行时，风灯会自动提起",1.96)
		elif _night()<.08:h.hud.show_toast("风灯会在天色暗下来时点亮",1.82)
	get_viewport().set_input_as_handled()

func _busy(eye:Vector3)->bool:
	if _forced or h.seated or h.photograph or h.busy_capture or h.decorating():return true
	if h.ferry and h.ferry.passage:return true
	if h.main.atlas_open or h.main.window_guard.active or h.modal!="":return true
	if p.riding or p.balcony or p.flying or not p.camera.current:return true
	if h.hud.bigmap_visible or h.hud.guide_visible:return true
	if h._last_item.begins_with("yard_entry") and h._last_tick>=0 and Time.get_ticks_msec()-h._last_tick<1740:return true
	var zone:String=h.zone_at(eye)
	return zone!="" and not zone.ends_with("_porch")

func _rest()->void:
	hand.hide()
	sleeve.hide()
	lamp.show()
	var sway:=.011*sin(_elapsed*1.93)+.006*sin(_elapsed*3.257)
	lamp.transform=Transform3D(Basis(UP,-.102)*Basis(Z,sway),HOOK)
	_draw=.0

func _hide_hand()->void:
	hand.hide()
	sleeve.hide()
	lamp.hide()
	pool.hide()
	pool.light_energy=.0
	ambient.light_energy=.0
	ambient.hide()
	wick.hide()
	wick.light_energy=.0
	_lit=false
	flame.hide()
	if wood:wood.emission_energy_multiplier=.0
	if glass:glass.emission_energy_multiplier=.0
	_draw=.0
	_last_view=Vector3.INF

func _finish_transfer()->void:
	_transfer=0
	h.actions[KEY].enabled=true
	if not owned:_rest()

func _offset()->Vector3:
	var area:=p.camera.get_viewport().get_visible_rect().size
	var aspect:=area.aspect() if area.x>1. and area.y>1. else 1.77778
	var span:=.616*tan(deg_to_rad(p.camera.fov)*.5)*aspect
	return Vector3(clampf(span*.646,.241,.454),-.035,-.616)

func _physics_process(_dt:float)->void:
	# Test only the volume in front of the real hand. A nearby wall lowers
	# the lantern, a step away lets it rise again. Ignore the player's body.
	var view:=p.camera.global_transform
	if not view.is_finite():return
	var start:=view.origin-UP*.179
	var axis:=view.basis*_offset()-UP*.041
	var len:=axis.length()
	_test_clear.from=start
	_test_clear.to=start+axis*(1.+.154/len)
	var hit:=get_world_3d().direct_space_state.intersect_ray(_test_clear)
	_clear=1. if hit.is_empty() else clampf((start.distance_to(hit.position)-.136)/len,.0,1.)
	# Hysteresis avoids raising and lowering on alternate steps along a wall.
	_close_wall=_clear<(.692 if _close_wall else .614)

func _integrate(delta:float,view:Transform3D,yaw:float)->void:
	var dt:=clampf(delta,.0001,.089)
	var level:=Basis(UP,-yaw)
	if not _last_view.is_finite() or _last_view.distance_squared_to(view.origin)>6.25:
		_angle=Vector2.ZERO
		_spin=Vector2.ZERO
		_last_velocity=p.velocity
		_last_yaw=yaw
		_yaw_speed=.0
	var accel:=level*(p.velocity-_last_velocity)/dt
	var speed:float=Vector2(p.velocity.x,p.velocity.z).length()
	var turning:=clampf(angle_difference(_last_yaw,yaw)/dt,-5.1,5.1)
	_yaw_speed=lerpf(_yaw_speed,turning,1.-exp(-dt*9.87))
	_pace=lerpf(_pace,clampf(speed/4.8,.0,1.44),1.-exp(-dt*9.6))
	_stride+=dt*(7.96+speed*.382)
	_elapsed=fposmod(_elapsed,973.)
	_stride=fposmod(_stride,TAU)
	# Linearized two-axis pendulum. The wrist damps large accelerations at
	# the start of a stride. The suspended body trails turns and settles at rest.
	var aim:=Vector2(.0058*accel.z,-.0061*accel.x).limit_length(.168)
	aim+=Vector2(.081*sin(_stride),.064*cos(_stride*.999))*_pace
	aim+=Vector2(.009*sin(_elapsed*1.52),.011*cos(_elapsed*1.11)+.046*_yaw_speed)
	var steps:=ceili(dt*120.)
	var ds:=dt/steps
	for i in steps:
		_spin+=((aim-_angle)*51.12-_spin*6.74)*ds
		_angle=(_angle+_spin*ds).limit_length(.287)
	_last_velocity=p.velocity
	_last_view=view.origin
	_last_yaw=yaw

func _pose(view:Transform3D,yaw:float)->void:
	var lift:=smoothstep(.0,1.,_draw)
	var contact:=1.
	var f:=1.
	if _transfer:
		var t:=_phase if _transfer>0 else 1.-_phase
		f=smoothstep(.253,.932,t)
		contact=smoothstep(.018,.293,t)
		lift=1. if _transfer>0 else lerpf(_lift_from,1.,smoothstep(.0,.257,_phase))
	var movement:=sin(_stride)
	var at:=_offset()
	at.x+=.013*_pace*movement+.006*cos(_elapsed*1.82)+.012*_yaw_speed
	at.y+=.017*_pace*cos(_stride*2.)+.007*sin(_elapsed*1.86)-.154*(1.-_reach)
	at.z+=.04*movement*_pace+.004*cos(_elapsed*1.12)
	at*=lerpf(.86,1.,_reach)
	at+=Vector3(.131,-.51,.293)*(1.-lift)
	var carried:=view*at
	var centre:=home.lerp(carried,f)
	centre+=UP*(.109*sin(f*PI))
	var turn:=lerp_angle(-.102,yaw+.097+.036*_yaw_speed,f)
	var rot:=Basis(UP,turn)
	var swing:=Basis(X,_angle.x*f)*Basis(Z,_angle.y*f)
	lamp.global_transform=Transform3D(rot*swing,centre)
	lamp.show()
	hand.visible=contact>.006 and lift>.062
	sleeve.visible=hand.visible
	if not hand.visible:return
	var near:=view*Vector3(.316,-.42,-.102)
	var anchor:=near.lerp(centre,contact)+UP*.047*sin(PI*contact)
	hand.global_transform=Transform3D(rot*Basis(X,-.14)*Basis(Z,-.09),anchor)
	var wrist:=hand.global_transform*Vector3(.016,.023,.084)
	var elbow:=view*Vector3(.314,-.348,.071)
	var arm:=elbow-wrist
	var along:=arm.normalized()
	var forward:=hand.global_basis.x.cross(along).normalized()
	if forward.length_squared()<.6:
		var pole:=UP if absf(along.y)<.936 else Z
		forward=pole.cross(along).normalized()
	sleeve.global_transform=Transform3D(Basis(along.cross(forward),arm,forward),wrist)

func _process(dt:float)->void:
	_elapsed+=dt
	if not owned and _transfer==0:
		_dormant-=dt
		if _dormant>.0:return
		if p.global_position.distance_squared_to(home)>43.*43.:
			_dormant=.328
			if lamp.visible:_hide_hand()
			return
		_rest()
		_light(dt,.0,.0)
		return
	var view:=p.camera.global_transform
	if not view.is_finite():
		if lamp.visible:_hide_hand()
		return
	suspended=_busy(view.origin)
	var can_scan:=not suspended and owned and raised and _transfer==0
	if is_physics_processing()!=can_scan:set_physics_process(can_scan)
	if _transfer and (suspended or view.origin.distance_squared_to(home)>6.25):_finish_transfer()
	if suspended:
		if owned and lamp.visible:_hide_hand()
		return
	if not owned and not _transfer:return
	if not can_scan:
		_close_wall=false
		_clear=1.
		_reach=1.
	_reach=lerpf(_reach,_clear,1.-exp(-dt*(28. if _clear<_reach else 8.)))
	if _transfer:
		_phase=minf(1.,_phase+dt/(.812 if _transfer>0 else .916))
		_draw=1.
		if not _ring and ((_transfer>0 and _phase>.319) or (_transfer<0 and _phase>.701)):
			_ring=true
			h.sound("click",home)
	else:
		var goal:=1. if raised and not _close_wall else .0
		if _draw==.0 and goal>.0:_dark=_night()
		_draw=move_toward(_draw,goal,dt*(3.15 if goal>.5 else 4.34))
		if _draw<=.0 or _clear<.446:
			if lamp.visible:_hide_hand()
			return
	var axis:=view.basis.z
	var yaw:=atan2(axis.x,axis.z)
	_integrate(dt,view,yaw)
	_pose(view,yaw)
	_light(dt,yaw,asin(clampf(-axis.y,-1.,1.)))
	if _transfer and _phase>=1.:_finish_transfer()
