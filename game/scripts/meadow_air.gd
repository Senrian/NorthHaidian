extends Node3D
## Small colonies live in the damp margins. Frogs call from fixed points and
## fall silent nearby when someone runs along the bank. The sparse motes above
## the two trails can be seen chiefly when looking into the light.
const Upper=preload("res://scripts/baiwang.gd")
const GLEAM=preload("res://shaders/meadow_air.gdshader")
const PLACES:=[
	Vector3(-934.7,.124,-2114.52),Vector3(-1012.46,.132,-1844.2),
	Vector3(-948.,.112,-2115.38),Vector3(-984.,.11,-2117.16),
	Vector3(-1102.,.119,-1867.6),Vector3(212.,.113,-2074.2),
	Vector3(-660.32,.122,-2174.),Vector3(-77.,.118,-112.),
	Vector3(-1419.,.094,-914.),Vector3(-6088.,93.125,-10181.2)
]
const BANK_DIR:=[.117,-.281,.105,-.194,-.42,.0,.25,1.57,.0,.0]
const WOODLANDS:=[
	Vector3(-1251.,10.1,85.),Vector3(-1239.,17.,-8.),
	Vector3(-1449.,49.,96.),Vector3(-1423.,53.6,61.),
	Vector3(-1542.,88.2,21.),Vector3(-1593.,105.6,-92.)
]
var h
var random:=RandomNumberGenerator.new()
var element:=ShaderMaterial.new()
var calls:Array[AudioStreamOggVorbis]=[]
var sources:Array[AudioStreamPlayer3D]=[]
var relative:Array[Vector3]=[]
var stations:Array[Node3D]=[]
var hours:=.0
var next:=.0
var until:=.0
var quiet:=.0
var where:=-1
var phrase:=0
var last_voice:=-1
var preview:=false
var near_group:=false

static func install(hub):
	if DisplayServer.get_name()=="headless":return
	var n:=new()
	n.name="BankAir"
	n.h=hub
	n.preview=hub.acoustics.silent
	hub.add_child(n)
	n._start()

func _start()->void:
	random.seed=63409
	element.shader=GLEAM
	for i in PLACES.size():
		_patch(PLACES[i],i,false)
	for i in WOODLANDS.size():
		_patch(WOODLANDS[i],i,true)
	if preview:return
	for i in 8:
		var raw:=FileAccess.get_file_as_bytes("res://assets/frog%d.bin"%i)
		var take:=AudioStreamOggVorbis.load_from_buffer(raw)
		if take:calls.append(take)
	for i in 3:
		var voice:=AudioStreamPlayer3D.new()
		voice.unit_size=3.14
		voice.max_distance=32.
		voice.attenuation_filter_cutoff_hz=5200.
		voice.attenuation_filter_db=-19.
		voice.panning_strength=1.1
		voice.bus=&"Exterior"
		add_child(voice)
		sources.append(voice)
		relative.append([Vector3(-3.81,.184,.206),Vector3(5.7,.103,.422),Vector3(-9.22,.196,-.044)][i])

func _range(lo:float,hi:float)->float:return random.randf_range(lo,hi)

func _patch(p:Vector3,which:int,hill:bool)->void:
	var obj:=MultiMeshInstance3D.new()
	obj.multimesh=MultiMesh.new()
	var mm:=obj.multimesh
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	var plane:=QuadMesh.new()
	plane.size=Vector2.ONE
	plane.material=element
	mm.mesh=plane
	var bright:=31 if hill else 68
	mm.instance_count=bright+(114 if hill else 59)
	obj.position=p
	add_child(obj)
	var radius:=17. if hill else 14.
	for i in mm.instance_count:
		var luminous:=i<bright
		var point:=Vector3.ZERO
		if hill:
			var theta:=_range(.0,TAU)
			var delta:=Vector2(cos(theta),sin(theta))*_range(1.62,14.)
			var at:=Vector2(p.x,p.z)+delta
			if luminous and Upper.path_distance(at.x,at.y)<2.52:
				delta*=1.42
				at=Vector2(p.x,p.z)+delta
			point=Vector3(delta.x,Upper.height(at.x,at.y)-p.y,delta.y)
		else:
			point=Vector3(_range(-10.33,10.33),0.,_range(-2.17,1.83)).rotated(Vector3.UP,BANK_DIR[which])
		point.y+=_range(.358,1.17) if luminous else _range(.934,4.57)
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,point))
		mm.set_instance_custom_data(i,Color(_range(.0,1.),_range(.0,1.),_range(.0,1.),1. if luminous else .0))
	obj.custom_aabb=AABB(Vector3(-radius,-13.,-radius),Vector3(radius*2.,28.,radius*2.))
	obj.name=("ForestMotes" if hill else "MarshLights")+str(which)
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.visible=false
	obj.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	stations.append(obj)

func _chorus(dt:float,eye:Vector3,dusk:float,mist:float)->void:
	if preview or sources.is_empty() or calls.size()<3:return
	until-=dt
	quiet-=dt
	if where==-1 or dusk<.12 or h.ambience.muted or h.main.atlas_open:
		phrase=0
		return
	var pace:float=h.player.velocity.length()
	if h.ferry and h.ferry.passage:pace=h.ferry.speed
	if pace>4.3 and eye.distance_squared_to(PLACES[where])<125.:
		quiet=maxf(quiet,2.64)
		phrase=0
	if quiet>.0 or until>.0:return
	var index:=random.randi_range(0,2)
	if phrase>0 and last_voice>=0:index=(last_voice+random.randi_range(1,2))%3
	last_voice=index
	var speaker:=sources[index]
	if speaker.playing:return
	var spot:Vector3=PLACES[where]+relative[index].rotated(Vector3.UP,BANK_DIR[where])
	if pace>1.61 and eye.distance_squared_to(spot)<19.:
		until=.663
		return
	speaker.global_position=spot
	if phrase<=0:phrase=random.randi_range(2,5)
	var take:=0 if phrase>2 and random.randf()<.326 else random.randi_range(1,calls.size()-1)
	speaker.stream=calls[take]
	speaker.pitch_scale=[.825,1.071,.93][index]*_range(.909,1.063)
	speaker.volume_db=(-18.4 if take==0 else -19.3)+linear_to_db(dusk)+mist*1.67+_range(-2.5,1.2)
	speaker.play()
	phrase-=1
	until=_range(.467,1.493) if phrase>0 else _range(5.17,12.12)

func _process(dt:float)->void:
	hours+=minf(dt,.146)
	if near_group:element.set_shader_parameter("flow",hours)
	next-=dt
	if next>0.:return
	var span:=clampf(.174-next,.174,.397)
	next=.174
	var cam:Camera3D=h.player.camera
	var eye:=cam.global_position
	var sun:DirectionalLight3D=h.world.sun
	var time:float=h.main.daylight.hour
	var wet:int=h.world.weather
	var dusk:=maxf(smoothstep(17.732,18.98,time),1.-smoothstep(4.62,6.4,time))
	var mist:=1. if wet>1 else 0.
	var high:=time>21.75 or time<4.61
	var night:=dusk*(.388 if high else 1.)*(.0 if wet==3 or wet==1 else 1.)
	var dust:=.0 if wet>1 else (1.-dusk)*smoothstep(.01,.64,sun.light_energy)
	var allow:bool=cam.current and not h.main.atlas_open and not h.player.flying and h.zone_at(eye).is_empty()
	var render:bool=allow and not h.main.window_guard.compact and (night>.01 or dust>.01)
	var nearest:=32.*32.
	var region:=-1
	near_group=false
	for i in stations.size():
		var node:=stations[i]
		var length:=node.global_position.distance_squared_to(eye)
		node.visible=render and length<39.*39.
		near_group=near_group or node.visible
		if allow and i<PLACES.size() and length<nearest:
			region=i
			nearest=length
	if region!=where:
		where=region
		until=_range(1.47,3.72)
		phrase=0
	if near_group:
		element.set_shader_parameter("twilight",night)
		element.set_shader_parameter("dust",dust)
		element.set_shader_parameter("sunshine",sun.global_basis.z.normalized())
		element.set_shader_parameter("warmth",1.-smoothstep(.1,.537,sun.global_basis.z.y))
	_chorus(span,eye,dusk if wet!=1 else 0.,mist)
