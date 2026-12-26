extends Node3D
## One shared flock is moved between separated water bodies. Coordinates below
## are the centre of the near water edge, y is the actual rendered water plane.
## Local +Z points toward the observer and local +X follows the shoreline.
const FLOCK=preload("res://assets/wild_flock.res")
const PONDS:=[
	Vector3(-76.,.105,-112.),          # east bank of the lotus pond
	Vector3(212.,.099,-2073.),         # reservoir bird hide
	Vector3(-903.685,.102,-2027.),     # west parapet, eastern Yuhe causeway
	Vector3(-6088.,93.103,-10180.70)   # Xiadu boardwalk
]
const ORIENT:=[PI*.5,0.,PI*.5,0.]
const FOOT:=Vector3(-74.65,.056,-112.)
const PIER:=Vector3(212.,.248,-2072.34)
const ROCK:=Vector3(-1.39,0.,-1.39)
const DUCK_PIVOT:=Vector3(.112,.096,0.)
const REST:=Vector3(.145,.596,0.)
const PROBE:=Vector3(.352,.272,0.)
const STRIKE:=Vector3(.261,.114,0.)
const TIP:=Vector3(.168,-.02,0.)
const WAVE_COUNT:=6

var _hub
var _library:Dictionary
var _site:=-1
var _timer:=0.
var _time:=0.
var _pace:=.29
var _orbit:=.46
var _caution:=0.
var _observing:=0.
var _stalk:=.0
var _hit:=false
var _strike_number:=0
var _cove:=Node3D.new()
var _egret:=Node3D.new()
var _neck:MeshInstance3D
var _skull:MeshInstance3D
var _drake:Mallard
var _hen:Mallard
var _dragon:Node3D
var _wings:Node3D
var _wings_left:Node3D
var _lotus:Array[MeshInstance3D]=[]
var _pulses:Array[MeshInstance3D]=[]
var _ages:=PackedFloat32Array()
var _drops:=AudioStreamPlayer3D.new()
var _next_wave:=0
var _fly_route:=PackedVector3Array([
	Vector3(-1.97,.39,-1.76),Vector3(-1.87,.412,-2.25),
	Vector3(-.83,.27,-2.26),Vector3(.53,.18,-2.62),
	Vector3(.90,.29,-2.2),Vector3(1.65,.45,-1.39),
	Vector3(1.74,.27,-1.12),Vector3(.68,.247,-.82),
	Vector3(-.24,.29,-.75),Vector3(-1.47,.72,-1.18)
])

class Mallard extends Node3D:
	var bird:MeshInstance3D
	var head:MeshInstance3D
	var wake:MeshInstance3D
	var shadow:MeshInstance3D
	var dipped:=false

static func install(hub)->void:
	var flock:=new()
	flock.name="Wildlife"
	hub.add_child(flock)
	flock._build(hub)

func _part(tag:String,parent:Node3D,at:Vector3=Vector3.ZERO,yaw:float=0.,size:float=1.)->MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	mesh.name=tag.capitalize().replace(" ","")
	mesh.mesh=_library[tag]
	mesh.position=at
	mesh.rotation.y=yaw
	mesh.scale=Vector3.ONE*size
	mesh.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	if tag in ["wake","ripple","shadow","darter","wing","wing_left"]:
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh

func _mallard(tag:String,size:float)->Mallard:
	var duck:=Mallard.new()
	duck.name=tag.capitalize()
	_cove.add_child(duck)
	duck.scale=Vector3.ONE*size
	duck.bird=_part(tag,duck)
	duck.head=_part(tag+"_head",duck.bird,DUCK_PIVOT)
	duck.shadow=_part("shadow",duck)
	duck.wake=_part("wake",duck)
	return duck

func _build(hub)->void:
	_hub=hub
	_library=FLOCK.get_meta("parts")
	visible=false
	add_child(_cove)
	_cove.name="Shallows"
	_drake=_mallard("drake",1.11)
	_hen=_mallard("hen",1.035)
	_cove.add_child(_egret)
	_egret.name="LittleEgret"
	_egret.position=ROCK
	_egret.rotation.y=-.36
	_part("shoal",_egret)
	_part("egret_legs",_egret)
	_part("egret",_egret)
	_neck=_part("neck",_egret)
	# Include the full reach of the extended neck when the camera is close.
	_neck.extra_cull_margin=.42
	_skull=_part("egret_head",_egret,REST)
	_part("bank",_cove,Vector3(-2.39,0.,-.81),.27,1.04)
	_part("bank",_cove,Vector3(2.43,0.,-.76),-.19,.88)
	_part("bank",_cove,Vector3(-3.58,0.,-1.53),.29,.79)
	_part("bank",_cove,Vector3(3.62,0.,-1.11),-.31,1.12)
	_lotus.append(_part("lotus0",_cove,Vector3(-2.01,0.,-2.36),.24,1.04))
	_lotus.append(_part("lotus1",_cove,Vector3(2.52,0.,-1.72),1.13,.97))
	_lotus.append(_part("lotus1",_cove,Vector3(-.21,0.,-3.93),-.63,.93))
	_lotus.append(_part("lotus0",_cove,Vector3(1.36,0.,-4.01),2.58,1.19))
	_lotus.append(_part("lotus1",_cove,Vector3(-1.30,0.,-4.37),1.12,.88))
	_dragon=_part("darter",_cove)
	_wings=_part("wing",_dragon)
	_wings_left=_part("wing_left",_dragon)
	_ages.resize(WAVE_COUNT)
	for i in WAVE_COUNT:
		var ripple:=_part("ripple",_cove)
		ripple.visible=false
		_pulses.append(ripple)
		_ages[i]=5.
	_setup_sound()
	hub.add_stop("wild_lotus","近春园 · 荷塘观水鸟",FOOT,Vector3(-77.56,.31,-112.),"沿东岸到荷花旁，蹲下看绿头鸭觅食、白鹭下喙。")
	hub.action("wild_watch",Vector3(-76.,.43,-112.),3.21,"在荷塘边蹲下观鸟",_watch_lotus)
	hub.add_stop("wild_shahe","沙河水库 · 白鹭浅滩",PIER,Vector3(211.52,.33,-2076.02),"走到观鸟台前端，隔着栏杆看白鹭在浅滩候鱼。")
	hub.action("wild_egret",Vector3(212.,.83,-2073.),2.37,"倚栏静看白鹭",_watch_egret)
	_select_site()

func _watch_lotus()->String:
	_start_watching(0)
	_hub.sit(Vector3(-75.42,.816,-112.04),Vector3(-77.63,.275,-111.91))
	return "停下脚步，看看绿头鸭收起的翅膀上那道蓝紫色羽斑。"

func _watch_egret()->String:
	_start_watching(1)
	_hub.sit(Vector3(211.53,1.657,-2072.84),Vector3(210.90,.49,-2075.78))
	return "白鹭收起了长颈。留意它探向水面的喙尖。"

func _start_watching(index:int)->void:
	if _site!=index:_set_site(index)
	_observing=15.
	# Start only from rest to avoid cutting a strike short on a second visit.
	if _stalk<.7 or _stalk>5.64:
		_stalk=.47
		_hit=false

func _select_site()->void:
	var p:Vector3=_hub.player.global_position
	var chosen:=-1
	for i in PONDS.size():
		if (PONDS[i] as Vector3).distance_squared_to(p)<(4096. if i==_site else 3025.):
			chosen=i
			break
	if _site!=chosen:_set_site(chosen)

func _set_site(i:int)->void:
	_site=i
	visible=i>=0
	_drops.stop()
	if i<0:return
	position=PONDS[i]
	rotation.y=ORIENT[i]
	# Front railings are waist high. Leave a belt of open water below them.
	_cove.position.z=.0 if i==0 else -1.32
	for j in _lotus.size():_lotus[j].visible=i==0 or (i==2 and j<2)
	_caution=0.
	_observing=0.
	_hit=false
	_stalk=.02
	_orbit=.33
	_pace=.29
	_time=0.
	for j in WAVE_COUNT:
		_ages[j]=5.
		_pulses[j].visible=false
	_update(0.)
	reset_physics_interpolation()

func _process(delta:float)->void:
	_timer-=delta
	if _timer<=0.:
		_select_site()
		_timer=.157
	if _site<0:return
	_update(minf(delta,.083))

func _update(dt:float)->void:
	var d2:=global_position.distance_squared_to(_hub.player.global_position)
	var watching:=_observing>0.
	var near:=d2<26.
	if near and _hub.player.velocity.length_squared()>8.4 and not watching:
		_caution=minf(1.,_caution+dt*.79)
	else:
		_caution=maxf(0.,_caution-dt*(.49 if watching else .124))
	_observing=maxf(0.,_observing-dt)
	_time+=dt
	var glide:=.289+.051*sin(_time*.79)+.031*cos(_time*1.434)
	if watching:glide*=.73
	_pace=lerpf(_pace,glide+.283*_caution,1.-exp(-2.25*dt))
	_orbit+=_pace*dt
	_swim(_drake,_orbit,.0)
	_swim(_hen,_orbit-1.43,1.)
	_fish(dt)
	for j in WAVE_COUNT:
		if _ages[j]>1.56:continue
		var t:=_ages[j]+dt
		_ages[j]=t
		var wave:=_pulses[j]
		wave.visible=t<1.56
		wave.scale=Vector3.ONE*(.037+.48*sqrt(t))
		wave.transparency=smoothstep(.1,1.56,t)
	var summer:bool=_hub.world.weather!=1 and _hub.world.weather!=3 and _hub.world.time_index!=2
	_dragon.visible=summer and d2<182.
	if _dragon.visible:_hover()

func _swim(duck:Mallard,phase:float,sex:float)->void:
	var t:=_time+7.6*sex
	var off:=.61*cos(phase)
	duck.position=Vector3(.416+1.04*sin(phase),0.,-1.48+off-.72*_caution)
	duck.rotation.y=atan2(.61*sin(phase),1.04*cos(phase))
	# A dip brings the tip below the water. A preen turns the bill backwards
	# into the scapular feathers without translating the neck joint.
	var event:=fposmod(t+1.84,17.77)
	var dip:=(smoothstep(2.52,3.20,event)-smoothstep(3.88,4.58,event))*(1.-_caution)
	var preen:=(smoothstep(9.77,10.98,event)-smoothstep(12.32,13.34,event))*(1.-_caution)
	var turn:=.22*sin(.81*t)+.17*sin(2.12*t)+.08*cos(3.82*t)
	if _observing>10.:
		var gaze:=wrapf(-PI*.5-duck.rotation.y,-PI,PI)
		turn+=clampf(gaze,-.63,.63)*smoothstep(10.,11.,_observing)*smoothstep(0.,1.,15.-_observing)
	duck.bird.position.y=.0037*sin(t*2.71)+.0019*cos(t*3.93)
	duck.bird.rotation=Vector3(.031*sin(t*3.46),0.,.024*sin(t*3.48)-.144*dip)
	duck.head.rotation=Vector3(.076*sin(t*2.32)-preen*.19,lerpf(turn*.87,2.42+.178*sin(7.3*t),preen),-.887*dip-.204*preen+.036*sin(t*3.76)+.035*sin(t*6.4))
	duck.wake.transparency=clampf(.76-_pace*1.52+.225*dip,.13,.74)
	var bill:=duck.transform*(duck.bird.transform*(duck.head.transform*Vector3(.165,.052,0.)))
	if bill.y<.005 and not duck.dipped:
		duck.dipped=true
		_wave(bill,false)
	elif bill.y>.031:duck.dipped=false

func _fish(dt:float)->void:
	_stalk+=dt
	if _stalk>14.3+float(_strike_number%3)*1.67:
		_strike_number+=1
		_stalk=0.
		_hit=false
	var t:=_stalk
	var bend:=smoothstep(.84,2.83,t)-smoothstep(4.06,5.47,t)
	var thrust:=smoothstep(3.22,3.416,t)-smoothstep(3.71,4.03,t)
	var probe:=bend*(1.-thrust)
	_neck.set_blend_shape_value(0,probe)
	_neck.set_blend_shape_value(1,thrust)
	_skull.position=REST*(1.-probe-thrust)+PROBE*probe+STRIKE*thrust
	var scan:=.36*sin(_time*1.22)+.227*sin(_time*2.09)+.08*sin(_time*3.27)
	_skull.rotation=Vector3(.042*sin(_time*2.38),scan*(1.-bend),-.097+.055*cos(_time*2.65)-.326*probe-1.02*thrust)
	var tip:=_egret.transform*(_skull.transform*TIP)
	if not _hit and tip.y<.003:
		_hit=true
		_wave(tip,true)

func _wave(p:Vector3,large:bool)->void:
	var j:=_next_wave
	_next_wave=(j+1)%WAVE_COUNT
	_ages[j]=0.
	_pulses[j].position=Vector3(p.x,.0018,p.z)
	if _hub.ambience and (_hub.ambience.muted or _hub.ambience.aerial or not _hub.ambience.is_processing()):return
	if not is_instance_valid(_hub.player.bike) or not _hub.player.bike.muted:
		_drops.position=Vector3(p.x,.021,p.z)
		_drops.pitch_scale=.93 if large else 1.32
		_drops.volume_db=-12. if large else -18.
		_drops.play()

func _hover()->void:
	var key:=fposmod(.58*_time+2.33,float(_fly_route.size()))
	var j:=floori(key)
	var n:=_fly_route.size()
	var s:=smoothstep(.083,.73,key-j)
	var a:=_fly_route[j]
	var b:=_fly_route[(j+1)%n]
	_dragon.position=a.cubic_interpolate(b,_fly_route[(j+n-1)%n],_fly_route[(j+2)%n],s)
	_dragon.position+=Vector3(.009*cos(10.*_time),.016*sin(8.67*_time),.012*sin(8.3*_time))
	_dragon.rotation.y=lerp_angle(_dragon.rotation.y,atan2(a.z-b.z,b.x-a.x),.178)
	_wings.rotation.x=.33*sin(126.68*_time)
	_wings_left.rotation.x=-_wings.rotation.x

func _setup_sound()->void:
	# A soft impulse followed by the decaying, rising resonance of droplets.
	# This short mono sample is generated once and respects the ambient mute.
	var rng:=RandomNumberGenerator.new()
	rng.seed=1927
	var bytes:=PackedByteArray()
	bytes.resize(12288)
	var rough:=0.
	for j in 6144:
		var t:=float(j)/22050.
		var value:=0.
		rough=lerpf(rough,rng.randf_range(-1.,1.),.52)
		for k in 4:
			var delay:float=t-[.0,.031,.071,.102][k]
			if delay<0.:continue
			var pitch:=468.+k*147.
			value+=(.61*sin(TAU*pitch*delay*(1.+3.4*delay))+.43*rough)*exp(-32.*delay)*smoothstep(0.,.004,delay)*pow(.67,k)
		bytes.encode_s16(2*j,clampi(roundi(value*24192.),-32767,32767))
	var clip:=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=22050
	clip.data=bytes
	_drops.stream=clip
	_drops.bus=&"Exterior"
	_drops.max_distance=13.
	_drops.unit_size=1.8
	_cove.add_child(_drops)

