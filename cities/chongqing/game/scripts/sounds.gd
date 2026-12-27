extends Node3D
## Blend original field ambience with local physical contacts. The camera is the listener.
var w
var beds:Dictionary={}
var bank:Dictionary={}
var strips:Array=[]
var pool:Array[AudioStreamPlayer3D]=[]
var tap:=0
var rng:=RandomNumberGenerator.new()
var gait:=0
var quiet:=false
var focus:=1.
var on_deck:=false
var rain_factor:=1.
var time:=.0
const CORE:=["click","bell","camera","board0","board1","board2","dusk","paper","pour","roof"]
func _packed(path:String)->AudioStreamOggVorbis:
	return AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes("res://assets/"+path+".bin"))
func build(world):
	w=world
	rng.seed=774402
	var limit:=AudioEffectLimiter.new()
	limit.ceiling_db=-1.7
	limit.threshold_db=-2.9
	AudioServer.add_bus_effect(0,limit)
	for key in CORE:bank[key]=_packed("life_"+key)
	for key in ["water","steps","forest","rain"]:
		var clip:AudioStreamOggVorbis=load("res://audio/"+key+".ogg")
		_bed(key,clip)
	_bed("dusk",bank.dusk)
	_bed("road",_packed("road"))
	_bed("creek",_packed("water"))
	_bed("roof",bank.roof)
	for j in 9:
		var player:=AudioStreamPlayer3D.new()
		player.max_distance=52.
		player.unit_size=2.03
		player.max_db=-2.
		player.panning_strength=.654
		add_child(player)
		pool.append(player)
	_foley()
	_whistle()
	for key in beds:
		var p:AudioStreamPlayer=beds[key]
		if not w.testing:p.play(rng.randf()*p.stream.get_length()*.9)
func _bed(key:String,clip:AudioStreamOggVorbis):
	var p:=AudioStreamPlayer.new()
	add_child(p)
	clip.loop=true
	p.stream=clip
	p.name=key.capitalize()
	p.volume_db=-80.
	beds[key]=p
func _foley():
	var f:=FileAccess.open("res://assets/foley_surface.bin",FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="YHF1":return
	var hz:=f.get_32()
	var groups:=f.get_32()
	for i in groups:
		var clips:=[]
		for j in f.get_32():
			var stream:=AudioStreamWAV.new()
			stream.mix_rate=hz
			stream.format=AudioStreamWAV.FORMAT_16_BITS
			stream.data=f.get_buffer(f.get_32())
			clips.append(stream)
		strips.append(clips)
	bank["splash"]=strips[4][0]
func _whistle():
	# Three slightly detuned resonances of the vessel's low brass whistle.
	var hz:=22050
	var data:=PackedByteArray()
	data.resize(hz*3)
	for i in data.size()/2:
		var t:=float(i)/hz
		var gate:=smoothstep(.0,.116,t)*(1.-smoothstep(.81,1.474,t))
		var a:=TAU*(t*132.42+sin(t*16.)*.026)
		var y:=.51*sin(a)+.23*sin(a*2.02)+.18*sin(a*1.25)+.119*sin(a*3.0)
		data.encode_s16(2*i,roundi(gate*29180.*y))
	var horn:=AudioStreamWAV.new()
	horn.mix_rate=hz
	horn.format=AudioStreamWAV.FORMAT_16_BITS
	horn.data=data
	bank.horn=horn
func _fx(clip:AudioStream,p:Vector3,gain:float,rate:float):
	if not clip or w.silent or w.testing:return
	var fx:=pool[tap]
	tap=(tap+1)%pool.size()
	fx.global_position=p
	fx.stream=clip
	fx.volume_db=gain
	fx.pitch_scale=rate
	fx.play()
func cue(kind:String,p:Vector3,gain:=-13.,rate:=1.):
	if kind not in bank:return
	_fx(bank[kind],p,gain,rate)
func step(p:Vector3):
	if strips.is_empty() or w.silent or w.testing:return
	gait+=1
	var wet:bool=w.weather==2
	var kind:=3 if wet else 7
	if p.y<2.1 and not wet:
		cue("board"+str(gait%3),p,-14.,rng.randf_range(.878,1.062))
		return
	if p.z>1176.:
		var dx:float=absf(w.hill.line(p.z)-p.x)
		if dx>1.97 and p.z<1635.:kind=1 if wet else 0
		elif not wet:kind=2
	var group:Array=strips[kind]
	var clip:AudioStream=group[(gait+rng.randi_range(0,1))%group.size()]
	_fx(clip,p,-13.53 if w.movement<3.3 else -10.81,rng.randf_range(.893,1.103))
func _mix(key:String,target:float,dt:float):
	var a:AudioStreamPlayer=beds[key]
	var now:=lerpf(a.volume_linear,target*focus,1.-exp(-dt*2.09))
	a.volume_linear=maxf(.000018,now)
func _inside(p:Vector3,left:float,top:float,right:float,bottom:float,reach:float)->float:
	var dx:=maxf(0.,maxf(left-p.x,p.x-right))
	var dz:=maxf(0.,maxf(top-p.z,p.z-bottom))
	return 1.-smoothstep(.0,reach,sqrt(dx*dx+dz*dz))
func _process(dt:float):
	if not w.ready_for_play:return
	var p:Vector3=w.cam.global_position
	var silent:bool=w.silent or w.paused
	var special:bool=w.active and w.active==w.modules.get("huiguan")
	focus=lerpf(focus,.0 if silent else (.132 if special else 1.),minf(1.,dt*4.))
	var green:=smoothstep(1116.,1218.,p.z)
	var night:float=w.light.dark
	var altitude:=1.-smoothstep(42.,174.,p.y)
	var panel:=maxf(_inside(p,-118.,4.,86.,45.,43.),_inside(p,-825.,466.,-550.,535.,32.))
	panel=maxf(panel,_inside(p,-16.,165.,38.,334.,71.))
	panel=maxf(panel,_inside(p,-40.,1064.,308.,1146.,38.))
	var water:=maxf(_inside(p,-2240.,-380.,1863.,-36.,82.),_inside(p,-2140.,575.,1860.,1000.,79.))
	water=maxf(water,_inside(p,1060.,-210.,1845.,749.,138.))
	var wet:=1. if w.weather==2 else .0
	var shore:=water*altitude
	var crowd:=panel*altitude
	var close:=1.-smoothstep(6.,24.,p.y)
	var roof:float=1.-rain_factor
	var storm:=.687*wet
	_mix("forest",green*(.6-.39*night)*(1.-storm),dt)
	_mix("dusk",night*(.09+.63*green)*(1.-storm),dt)
	_mix("rain",wet*(.467-.392*roof),dt)
	_mix("roof",wet*roof*.3,dt)
	_mix("steps",crowd*(.645-.25*wet),dt)
	_mix("road",(.023+.25*altitude)*(1.-.58*crowd)*(1.-.71*shore)*(1.-green)*(1.-.63*wet),dt)
	_mix("water",(.6-.338*wet)*shore,dt)
	_mix("creek",.484*shore*close,dt)
