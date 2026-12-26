extends Node3D
## Resident tree squirrels at three existing trees. Their local +X is the
## direction of the muzzle, and the origin lies between the hind paws.
const Hill=preload("res://scripts/baiwang.gd")
const COAT=preload("res://shaders/squirrel.gdshader")
const CUT=preload("res://shaders/squirrel_stump.gdshader")
const ANIMAL:="res://assets/squirrel.res"
const STUMP:="res://assets/habitat_plants/tree_stump_02.glb"
const ACTION:="squirrel_watch"
const UP:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
# Positions are the baked vegetation origins. Radius and first fork are
# measured in world metres, including the original anisotropic tree scale.
const STEMS:=[Vector3(-1422.9062,54.0844,61.71869),Vector3(-1516.1813,85.1191,38.24503),
	Vector3(-1389.4561,58.4466,-104.9372)]
const BANKS:=[Vector3(.428358,0,.903609),Vector3(.048307,0,-.998833),Vector3(.1545,0,-.987993)]
const RADII:=[.2569,.2685,.2309]
const FORKS:=[3.3302,4.1891,2.6217]
const PERCH:=[.874,.903,.891]
const POSE:=[.951,-1.005,1.12]
const TINT:=[Vector3(1.,1.,1.),Vector3(.865,.898,.953),Vector3(.962,.915,.814)]
const SIZE:=[1.014,.965,1.038]
const CLIMB:=[1.81,2.14,1.67]
enum { FEED, LISTEN, LEAP, ASCEND, WATCH, DESCEND, LAND }
var host
var terrain:StaticBody3D
var rig:Skeleton3D
var body:MeshInstance3D
var perch:MeshInstance3D
var coat:ShaderMaterial
var wood:ShaderMaterial
var scan:PackedScene
var asset:Resource
var started:=false
var ready_mesh:=false
var poll:=0.
var site:=-1
var phase:=FEED
var time:=0.
var age:=0.
var still:=0.
var alarm:=0.
var quiet:=false
var watching:=false
var top:=Vector3.ZERO
var pad:=Vector3.ZERO
var near_eye:=Vector3.ZERO
var near_look:=Vector3.ZERO
var radial:=X
var meal:=Basis.IDENTITY
var weather:=-1
var ground_ray:=PhysicsRayQueryParameters3D.new()
var food_local:=Vector3.ZERO
var paw_contact:=.0
var anxious:=.0
var interested:=.0

static func install(h)->Node3D:
	var layer:=new()
	layer.name="Squirrel"
	layer.host=h
	layer.terrain=h.world.get_node_or_null("Colliders/BaiwangTrails")
	layer.ground_ray.collision_mask=1
	if h.player is CollisionObject3D:layer.ground_ray.exclude=[h.player.get_rid()]
	layer.visible=false
	h.world.add_child(layer)
	h.action(ACTION,STEMS[0],3.95,"蹲下看松鼠",layer._observe)
	h.actions[ACTION].enabled=false
	return layer

func _observe()->String:
	if site<0 or not quiet or phase!=FEED:return ""
	host.sit(near_eye,near_look)
	host.player.camera.fov=39.
	watching=true
	interested=1.
	return ""

func _prepare()->void:
	var src:=scan.instantiate()
	var parts:=src.find_children("*","MeshInstance3D",true,false)
	if parts.is_empty():
		src.free()
		set_physics_process(false)
		return
	# Allocate only when streaming has succeeded. Unvisited clearings
	# leave no unattached skeletons or draw resources at shutdown.
	rig=Skeleton3D.new()
	body=MeshInstance3D.new()
	perch=MeshInstance3D.new()
	coat=ShaderMaterial.new()
	wood=ShaderMaterial.new()
	perch.mesh=parts[0].mesh
	src.free()
	scan=null
	var mat:=perch.mesh.surface_get_material(0) as StandardMaterial3D
	wood.shader=CUT
	wood.set_shader_parameter("wood",mat.albedo_texture)
	wood.set_shader_parameter("grain",mat.normal_texture)
	wood.set_shader_parameter("finish",mat.roughness_texture)
	perch.material_override=wood
	perch.lod_bias=.595
	perch.name="OldStump"
	perch.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	add_child(perch)
	var keys:PackedStringArray=asset.get_meta("names")
	var parents:PackedInt32Array=asset.get_meta("parents")
	var joints:PackedVector3Array=asset.get_meta("joints")
	for j in keys.size():
		rig.add_bone(keys[j])
		var parent:=parents[j]
		if parent>=0:rig.set_bone_parent(j,parent)
		var offset:=joints[j]-joints[parent] if parent>=0 else joints[j]
		rig.set_bone_rest(j,Transform3D(Basis.IDENTITY,offset))
	rig.reset_bone_poses()
	food_local=rig.get_bone_rest(30).origin
	rig.name="RedSquirrel"
	body.name="WinterCoat"
	rig.add_child(body)
	body.skeleton=NodePath("..")
	body.mesh=asset.get_meta("high")
	body.skin=asset.get_meta("skin")
	coat.shader=COAT
	body.material_override=coat
	body.extra_cull_margin=.36
	body.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	add_child(rig)
	asset=null
	ready_mesh=true
	poll=0.

func _fetch()->void:
	if not started:
		started=true
		if ResourceLoader.load_threaded_request(ANIMAL)!=OK or ResourceLoader.load_threaded_request(STUMP)!=OK:
			push_warning("Missing squirrel or tree stump")
			set_physics_process(false)
		return
	for path in [ANIMAL,STUMP]:
		if path==ANIMAL and asset or path==STUMP and scan:continue
		var state:=ResourceLoader.load_threaded_get_status(path)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		if state!=ResourceLoader.THREAD_LOAD_LOADED:
			push_warning("Unable to load woodland model "+path)
			set_physics_process(false)
			return
		if path==ANIMAL:asset=ResourceLoader.load_threaded_get(path)
		else:scan=ResourceLoader.load_threaded_get(path)
	if asset and scan:_prepare()

func _check(eye:Vector3)->void:
	var nearest:=-1
	for i in STEMS.size():
		var d2:=eye.distance_squared_to(STEMS[i])
		if d2<4624. and not started:_fetch()
		if ready_mesh and d2<(841. if i==site else 625.):
			nearest=i
			break
	if nearest==site:return
	host.actions[ACTION].enabled=false
	site=-1
	visible=false
	watching=false
	if nearest>=0:_enter(nearest)

func _enter(index:int)->void:
	radial=BANKS[index].normalized()
	var p:Vector3=STEMS[index]+radial*PERCH[index]
	p.y=Hill.height(p.x,p.z)
	ground_ray.from=p+UP*1.33
	ground_ray.to=p-UP*1.68
	var hit:=get_world_3d().direct_space_state.intersect_ray(ground_ray)
	if hit.is_empty() or hit.collider!=terrain:return
	site=index
	pad=hit.position
	var base:=pad-UP*.011
	var face:=Basis(UP,POSE[site])*radial
	meal=Basis(face,UP,face.cross(UP).normalized())
	var sy:=1.621-.048*site
	perch.transform=Transform3D(meal.scaled_local(Vector3(.926,sy,.926)),base)
	# The saw cut is surveyed at 219.5 mm in the stump's local frame.
	# Keep the pads slightly below the wood while the claws sit on the rim.
	top=base+UP*(.2195*sy-.0087)
	near_eye=top+radial*.873+UP*.371
	near_look=top+UP*.148-meal.x*.019
	host.actions[ACTION].point=near_look
	coat.set_shader_parameter("pelage",TINT[site])
	visible=true
	phase=FEED
	time=.0
	age=.0
	still=.0
	anxious=0.
	interested=0.
	quiet=false
	alarm=.0
	weather=-1
	reset_physics_interpolation()

func _physics_process(delta:float)->void:
	var cam:=get_viewport().get_camera_3d()
	if not cam:return
	var eye:=cam.global_position
	var dt:=minf(delta,.085)
	if started and not ready_mesh:_fetch()
	poll-=dt
	if poll<=0.:
		_check(eye)
		poll=.131 if site>=0 or started and not ready_mesh else .287
	if site<0:return
	var climate:int=host.world.weather
	if weather!=climate:
		weather=climate
		coat.set_shader_parameter("damp",1. if climate>=2 else 0.)
		wood.set_shader_parameter("damp",1. if climate>=2 else 0.)
	var hour:float=host.main.daylight.hour
	watching=watching and host.seated
	var available:bool=(hour>5.38 and hour<19.35 and weather<3) or watching
	var range2:=eye.distance_squared_to(top)
	rig.visible=available and range2<400.
	if not rig.visible:
		_contact(.0)
		host.actions[ACTION].enabled=false
		return
	var speed:float=host.player.velocity.length()
	var d:=sqrt(range2)
	var approach:float=Vector2(eye.x-top.x,eye.z-top.z).length()
	var moving:bool=not watching and not host.player.flying and not host.player.frozen
	var fright:bool=moving and ((speed>3.61 and d<7.3) or (approach<1.34 and speed>.21) or (host.player.riding and speed>.82 and d<6.38))
	_step(dt,eye,speed,fright)

func _contact(weight:float)->void:
	if absf(weight-paw_contact)<.001:return
	paw_contact=weight
	wood.set_shader_parameter("contact",weight)

func _change(next:int)->void:
	phase=next
	age=0.

func _step(dt:float,eye:Vector3,speed:float,fright:bool)->void:
	time+=dt
	age+=dt
	var distance:=eye.distance_to(top)
	if fright:alarm=4.75
	else:alarm=maxf(0.,alarm-dt)
	if speed<.15 and not fright:still+=dt
	else:still=0.
	quiet=still>.98
	var attentive:bool=distance<5.4 and speed>.21
	anxious=move_toward(anxious,1. if attentive else 0.,dt*(5.15 if attentive else 1.01))
	interested=move_toward(interested,1. if distance<3.91 and still<2.19 else 0.,dt*1.37)
	match phase:
		FEED:
			if fright:_change(LISTEN)
		LISTEN:
			if age>=.255:_change(LEAP)
		LEAP:
			if age>=.36:_change(ASCEND)
		ASCEND:
			if age>=.99:_change(WATCH)
		WATCH:
			if age>3.82 and alarm<=0. and (distance>5.1 or still>3.66):_change(DESCEND)
		DESCEND:
			if age>=1.377:_change(LAND)
		LAND:
			if age>=.436:_change(FEED)
	host.actions[ACTION].enabled=phase==FEED and quiet and distance<5.21 and not watching
	_pose(eye)

# Follow the same tapered bark as Arch.tree_mesh. The final climb curls
# around the side of the existing trunk so the animal can peer back out.
func _bark(height:float)->Transform3D:
	var stem:Vector3=STEMS[site]
	var y:=pad.y+lerpf(.839,CLIMB[site],height)
	var radial_axis:=Basis(UP,signf(POSE[site])*lerpf(.194,1.128,height))*radial
	var taper:=clampf((y+.09-stem.y)/FORKS[site],0.,1.)
	var r:float=.979*RADII[site]*lerpf(1.19,.81,taper)
	var base:Vector3=Vector3(stem.x,y,stem.z)+radial_axis*(r+.0982*SIZE[site])
	return Transform3D(Basis(-radial_axis,UP,(-radial_axis).cross(UP).normalized()),base)

func _pose(eye:Vector3)->void:
	var hold:=0.
	var carry:=0.
	var bound:=0.
	var step:=0.
	var contact:=0.
	var footing:=Transform3D(meal,top)
	match phase:
		FEED:
			var turn:=.092*sin(.889*time)*smoothstep(.0,.5,age)
			footing.basis=meal*Basis(UP,turn)
		LISTEN:
			carry=smoothstep(.005,.171,age)
			var jump:=smoothstep(.087,.255,age)
			footing.basis=meal.slerp(_bark(0.).basis,jump)
		LEAP:
			var u:=clampf(age/.36,0.,1.)
			var target:=_bark(0.)
			footing.basis=target.basis
			footing.origin=top.lerp(target.origin,u)+UP*4.905*.36*.36*u*(1.-u)
			bound=sin(PI*u)
			hold=smoothstep(.49,.98,u)
			carry=1.
		ASCEND,WATCH,DESCEND:
			var t:=1.
			var strength:=.0
			if phase==ASCEND:
				t=clampf(age/.99,0.,1.)
				strength=smoothstep(.0,.113,t)*(1.-smoothstep(.885,1.,t))
			elif phase==DESCEND:
				t=clampf(1.-age/1.377,0.,1.)
				strength=smoothstep(.0,.134,t)*(1.-smoothstep(.846,1.,t))
			# Three quick bounds with alternating plant and drive, then a
			# slower descent once the path has fallen quiet.
			var theta:=TAU*t*3.
			var u:=t-.042*sin(theta)
			step=sin(theta-.41)*strength
			contact=cos(theta)*strength
			footing=_bark(u)
			footing.origin-=footing.basis.x*.012*(1.-cos(theta))*strength
			hold=1.
			carry=1.
		LAND:
			var u:=clampf(age/.436,0.,1.)
			var start:=_bark(0.)
			footing.origin=start.origin.lerp(top,u)+UP*4.905*.436*.436*u*(1.-u)
			footing.basis=start.basis.slerp(meal,smoothstep(0.,.617,u))
			bound=sin(PI*u)
			hold=1.-smoothstep(.108,.438,u)
			carry=1.-smoothstep(.748,1.,u)
	_contact(1.-smoothstep(.0,.152,footing.origin.y-top.y))
	rig.transform=Transform3D(footing.basis.scaled(Vector3.ONE*SIZE[site]),footing.origin)
	var view:=eye-footing.origin
	var turn:=clampf(atan2(-view.dot(footing.basis.z),view.dot(footing.basis.x)),-1.39,1.39)
	var chew_time:=fposmod(time+.293*site,5.83)
	var rest:=smoothstep(2.45,3.09,chew_time)*(1.-smoothstep(4.83,5.45,chew_time))
	var notice:=maxf(rest,maxf(anxious,interested))
	var lift:=clampf(1.-notice,0.,1.)*(1.-carry)
	var bite:=lift*(.5+.5*sin(33.6*time+.44*sin(19.*time)))
	var tilt:=.014*sin(6.77*time)+.026*sin(1.51*time)
	var pitch:=.083*hold-.84*bound+tilt+.078*lift
	var sniff:=(.032*sin(2.66*time)+.017*cos(7.25*time))*(1.-hold)
	var gaze:=lerpf(turn*.69*notice,turn*.937,hold)+sniff
	var breath:=.013*sin(7.21*time)
	rot(1,Z,pitch)
	rot(2,Z,breath+.075*lift-.115*bound-.074*step)
	rig.set_bone_pose_rotation(3,Quaternion(UP,gaze*.316)*Quaternion(Z,-.092*lift+.19*bound+.23*hold))
	rig.set_bone_pose_rotation(4,Quaternion(UP,gaze*.684)*Quaternion(Z,-.129*lift+.101*notice+.19*bound+.049*bite-.16*hold)*Quaternion(X,.071*sin(2.14*time)))
	rot(7,Z,-.161*bite-.058*carry)
	for j in 2:
		var side:=1. if j==0 else -1.
		var twitch:=exp(-pow((fposmod(time+1.51*j,3.89)-1.327)/.114,2.))
		rig.set_bone_pose_rotation(5+j,Quaternion(X,side*(.014+.182*twitch*sin(63.*time)))*Quaternion(Z,.093*notice+.247*bound+.16*hold))
		var blink:=minf(absf(fposmod(time+1.27,4.104)-.5),absf(fposmod(time+.51,7.734)-3.272))
		rig.set_bone_pose_scale(28+j,Vector3(1.,.114+.886*smoothstep(.011,.075,blink),1.))
		_paws(j,side,lift,bite,bound,hold,step,contact)
	var roll:=.066*sin(time*3.15)+.018*cos(time*12.2)
	var food:=food_local+Vector3(.0,.008*lift+.002*bite,.0009*sin(time*3.16))
	if carry>.0:
		# During a climb, the kernel changes from the forepaws to the teeth.
		# Convert the mouth pose into the ribcage space of the kernel joint.
		var muzzle:Vector3=rig.get_bone_global_pose(4)*Vector3(.049,-.026,0.)
		var mouth:Vector3=rig.get_bone_global_pose(2).affine_inverse()*muzzle
		food=food.lerp(mouth,carry)
	rig.set_bone_pose_position(30,food)
	rot(30,X,roll)
	_brush(hold,bound,step,notice)

func rot(bone:int,axis:Vector3,angle:float)->void:
	rig.set_bone_pose_rotation(bone,Quaternion(axis,angle))

func _paws(j:int,side:float,lift:float,bite:float,bound:float,hold:float,step:float,contact:float)->void:
	var scapula:=8+3*j
	var thigh:=14+3*j
	var seek:=.014*sin(4.36*time+side)
	var pull:=step*side
	var out:=.22*hold+.119*bound
	var angle:=.116*lift+.034*bite+seek
	var shoulder:=lerpf(angle,.667+.249*pull,hold)+.403*bound
	var forearm:=lerpf(.016*lift,-.208+.134*pull-.103*contact,hold)+.18*bound
	rig.set_bone_pose_rotation(scapula,Quaternion(UP,-side*out)*Quaternion(Z,shoulder))
	rot(scapula+1,Z,forearm)
	rig.set_bone_pose_rotation(scapula+2,Quaternion(Z,-.081*lift-.14*bound-.129*hold)*Quaternion(UP,-side*.105*hold))
	var kick:=-.325*bound
	rot(thigh,Z,.421*hold+kick-.229*pull)
	rot(thigh+1,Z,.572*hold+kick*.64-.145*contact)
	rot(thigh+2,Z,-.516*hold+.225*bound+.183*pull)

func _brush(hold:float,bound:float,step:float,notice:float)->void:
	var flick_t:=fposmod(time+.7,6.951)
	var flick:=exp(-pow((flick_t-2.13)/.327,2.))
	for j in 8:
		var lag:=time-.039*j
		var u:=j/7.
		var sway:=(.034+.067*notice)*sin(lag*2.17+site*.76)+.026*cos(lag*4.06)
		var wave:=(.025+.102*flick)*sin(lag*6.216+.76)+.015*sin(lag*3.43)
		var pitch:=wave*(1.-.65*hold)+.032*step*sin(u*PI)
		if j==0:pitch+=1.31*hold+1.21*bound*(1.-hold*.48)
		else:pitch+=.596*hold+.417*bound*(1.-hold)
		rig.set_bone_pose_rotation(20+j,Quaternion(Z,pitch)*Quaternion(X,sway*(1.-hold*.55)))
