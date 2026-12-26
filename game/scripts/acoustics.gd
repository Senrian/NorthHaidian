extends Node
## Route sound through a separate exterior, room and close-effects bus.
var hub
var fx_room:AudioEffectReverb
var outside:AudioEffectLowPassFilter
var room:AudioEffectReverb
var indoor:=0.
var zone_id:=""
var night:=0.
var night_bed:AudioStreamPlayer
var roof_bed:AudioStreamPlayer
var bank:Dictionary={}
var close_fx:Array[AudioStreamPlayer3D]=[]
var cursor:=0
var silent:=false
var levels:=[.85,.86,.88,.88]
const NAMES:=["Exterior","Indoor","Hand","Ride"]
const GAINS:={"door":-6.,"pour":-8.,"click":-9.,"bell":-9.,"paper":-12.,"fire":-5.,"hammer":-8.,"camera":-6.}
var prefs:=ConfigFile.new()

func setup(host)->void:
	hub=host
	silent=not hub.ambience.is_processing()
	for name_ in NAMES:
		if AudioServer.get_bus_index(name_)<0:
			var n:=AudioServer.bus_count
			AudioServer.add_bus()
			AudioServer.set_bus_name(n,name_)
			AudioServer.set_bus_send(n,"Master")
	outside=AudioEffectLowPassFilter.new()
	outside.cutoff_hz=18800.
	outside.resonance=.25
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Exterior"),outside)
	room=AudioEffectReverb.new()
	room.wet=.037
	room.dry=.99
	room.room_size=.29
	room.damping=.58
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Indoor"),room)
	# A separate effects return keeps the interaction fader independent of music.
	var close_room:=room.duplicate() as AudioEffectReverb
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Hand"),close_room)
	fx_room=close_room
	hub.player.bike._motor.bus=&"Ride"
	hub.player.bike._wind.bus=&"Ride"
	var limiter:=AudioEffectLimiter.new()
	limiter.ceiling_db=-1.4
	limiter.threshold_db=-2.3
	AudioServer.add_bus_effect(0,limiter)
	if not hub.main._shot_mode and not silent and FileAccess.file_exists("user://sounds.cfg"):prefs.load("user://sounds.cfg")
	for i in levels.size():
		level(i,float(prefs.get_value("levels",str(i),levels[i])),false)
	for clip in ["dusk","roof","door","pour","bell","fire","paper","click","hammer","camera","board0","board1","board2"]:
		var path:String="res://assets/life_"+clip+".bin"
		var stream:=AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(path))
		if stream:bank[clip]=stream
		else:push_error("Sound missing "+clip)
	for track in hub.ambience.tracks:track.bus=&"Exterior"
	night_bed=_loop("dusk","Exterior")
	roof_bed=_loop("roof","Indoor")
	for i in 8:
		var fx:=AudioStreamPlayer3D.new()
		fx.bus="Hand"
		fx.unit_size=1.67
		fx.max_distance=17.
		fx.max_db=0.
		fx.panning_strength=.74
		fx.attenuation_filter_cutoff_hz=11500.
		add_child(fx)
		close_fx.append(fx)
	print("[LifeAudio] ",bank.size()," streams, buses ",AudioServer.bus_count)

func _loop(key:String,b:String)->AudioStreamPlayer:
	var a:=AudioStreamPlayer.new()
	var stream:AudioStreamOggVorbis=bank[key]
	stream.loop=true
	a.stream=stream
	a.bus=b
	a.volume_db=-80.
	add_child(a)
	return a

func level(idx:int,v:float,save:=true)->void:
	levels[idx]=clampf(v,0.,1.)
	if save and not silent and not hub.main._shot_mode:
		prefs.set_value("levels",str(idx),levels[idx])
		prefs.save("user://sounds.cfg")
	_set_gain()

func _set_gain()->void:
	for i in NAMES.size():
		var value:float=levels[i]
		if i==0:value*=lerpf(1.,.38,indoor)
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(NAMES[i]),linear_to_db(maxf(.0001,value)))

func play(kind:String,at:Vector3)->void:
	if silent or hub.ambience.muted or hub.ambience.aerial or not bank.has(kind):return
	var a:=close_fx[cursor]
	cursor=(cursor+1)%close_fx.size()
	a.stop()
	a.global_position=at
	a.stream=bank[kind]
	a.volume_db=GAINS.get(kind,-9.)
	a.pitch_scale=randf_range(.958,1.039)
	a.play()

func _mix(a:AudioStreamPlayer,target:float,dt:float)->void:
	if silent:return
	if target>.001 and not a.playing:a.play()
	a.volume_linear=maxf(.00001,lerpf(a.volume_linear,target,1.-exp(-dt*2.7)))
	if target<.0001 and a.volume_linear<.0004 and a.playing:a.stop()

func _process(dt:float)->void:
	var eye:Vector3=hub.ears.global_position if hub.photograph else hub.player.camera.global_position
	var loc:String=hub.zone_at(eye)
	zone_id=loc
	var closed:=not loc.is_empty()
	indoor=lerpf(indoor,1. if closed else 0.,1.-exp(-dt*4.4))
	var big:=loc in ["campus_auditorium","qingchuan","city_gallery"]
	var lib:=loc=="campus_library"
	room.room_size=lerpf(.27,.91 if big else (.67 if lib else .49),indoor)
	room.wet=lerpf(.029,.29 if big else (.133 if lib else .102),indoor)
	fx_room.wet=room.wet*.78
	fx_room.room_size=room.room_size
	outside.cutoff_hz=exp(lerpf(log(18800.),log(1330.),indoor))
	_set_gain()
	var quiet:bool=hub.ambience.muted or hub.ambience.aerial
	for b in NAMES:
		AudioServer.set_bus_mute(AudioServer.get_bus_index(b),quiet)
	var hour:float=hub.main.daylight.hour
	night=1.-smoothstep(5.,7.,hour)+smoothstep(17.7,19.35,hour)
	hub.ambience.night=night
	var water:float=hub.ambience.mix.z
	var air:float=clampf(.89-hub.ambience.mix.y+.36*water,.07,1.)
	_mix(night_bed,0. if quiet else air*(.035+.274*night)*(.27 if hub.world.weather==3 else 1.),dt)
	_mix(roof_bed,0. if quiet or hub.world.weather!=3 else indoor*(.35 if big else .65),dt)
	if quiet:
		for a in close_fx:
			if a.playing:a.stop()

