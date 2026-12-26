extends Node
## Contact sounds follow actual displacement on the ground. Only the wind
## bed is continuous. Brush, wood, grit, rain film and breaking leaves use
## the same Hand and Exterior faders as the original footsteps and trains.
const Ground=preload("res://scripts/foley_ground.gd")
const GROUPS:=[Ground.GRASS,Ground.LITTER,Ground.GRIT,Ground.DAMP,Ground.SHALLOW,Ground.BRUSH,Ground.CROWN,Ground.PAVING,Ground.SOIL]
const SOUNDS:="res://assets/foley_surface.bin"
const WIND:="res://assets/foley_wind.bin"
var actor:PlayerController
var soundscape
var engines
var ground:=Ground.new()
var soles:Array[AudioStreamWAV]=[]
var steps:Array[AudioStreamPlayer3D]=[]
var wheels:Array[AudioStreamPlayer3D]=[]
var silent:=false
var last:=Vector3.ZERO
var distance:=0.
var rng:=RandomNumberGenerator.new()
var sample_count:=0
var _groups:Dictionary={}
var _recent:Dictionary={}
var _material:=Ground.PAVING
var _wind:AudioStreamPlayer
var _crown:AudioStreamPlayer3D
var _sleeve:AudioStreamPlayer3D
var _clock:=0.
var _refresh:=0.
var _next_breeze:=.0
var _wind_gain:=0.
var _brush_wait:=0.
var _last_brush:=Vector3.INF
var _air_time:=.0
var _fall_speed:=.0
var _next_stride:=1.
var _showers

func install(world:CampusWorld,listener:PlayerController,mixer,silent_run:bool)->void:
	actor=listener
	soundscape=mixer
	engines=world.get_node("JingzhangTrains")
	silent=silent_run
	process_mode=Node.PROCESS_MODE_PAUSABLE
	set_process(not silent)
	if silent:return
	rng.seed=6104
	ground.install(world)
	_showers=world.get_node_or_null("Showers")
	_trains()
	var n:=_samples()
	for i in 3:
		steps.append(_speaker("Hand",1.678,7.))
	_sleeve=_speaker("Hand",1.093,5.3)
	_crown=_speaker("Exterior",4.17,23.)
	if FileAccess.file_exists(WIND):
		var loop:=AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(WIND))
		if loop:
			loop.loop=true
			_wind=AudioStreamPlayer.new()
			_wind.stream=loop
			_wind.volume_db=-80.
			if AudioServer.get_bus_index("Exterior")>=0:_wind.bus=&"Exterior"
			add_child(_wind)
	last=actor.global_position
	_next_breeze=rng.randf_range(1.86,4.32)
	print("[Foley] ",n," surface and canopy samples, ",wheels.size()," trains")

func _pcm(bytes:PackedByteArray,hz:int)->AudioStreamWAV:
	var clip:=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=hz
	clip.stereo=false
	clip.data=bytes
	return clip

func _trains()->void:
	# The original soles are retained as fallback, and the last recording
	# in the same file is the rolling stock loop shared by all trains.
	var f:=FileAccess.open("res://assets/footfalls.bin",FileAccess.READ)
	if not f:return
	for i in 13:
		var size:=f.get_32()
		var pcm:=_pcm(f.get_buffer(size),24000)
		if i<12:
			soles.append(pcm)
			continue
		pcm.loop_mode=AudioStreamWAV.LOOP_FORWARD
		pcm.loop_end=size/2
		for service in engines.trains:
			var track:=AudioStreamPlayer3D.new()
			track.stream=pcm
			if AudioServer.get_bus_index("Exterior")>=0:track.bus=&"Exterior"
			track.unit_size=12.
			track.max_distance=194.
			track.attenuation_filter_cutoff_hz=5400.
			track.volume_db=-55.
			add_child(track)
			wheels.append(track)

func _samples()->int:
	var f:=FileAccess.open(SOUNDS,FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="YHF1":return 0
	var hz:=f.get_32()
	if hz!=24000 or f.get_32()!=GROUPS.size():return 0
	var loaded:={}
	var count:=0
	for id:int in GROUPS:
		var size:=f.get_32()
		if size<2 or size>16:return 0
		var clips:Array[AudioStreamWAV]=[]
		for i in size:
			var n:=f.get_32()
			if n<512 or (n&1)!=0 or n>hz*10 or n>f.get_length()-f.get_position():return 0
			clips.append(_pcm(f.get_buffer(n),hz))
			count+=1
		loaded[id]=clips
	_groups=loaded
	return count

func _speaker(bus:String,unit:float,reach:float)->AudioStreamPlayer3D:
	var effect:=AudioStreamPlayer3D.new()
	if AudioServer.get_bus_index(bus)>=0:effect.bus=bus
	effect.unit_size=unit
	effect.max_distance=reach
	effect.max_db=0.
	effect.panning_strength=.729
	effect.attenuation_filter_cutoff_hz=9400.
	add_child(effect)
	return effect

func _pick(id:int)->AudioStream:
	# Keep a separate history for each surface so changing from path to
	# turf and back does not replay the last contact at the junction.
	var space=soundscape.acoustics
	if id==Ground.BOARD and space and space.bank.has("board0"):
		var k:=(int(_recent.get(id,-1))+rng.randi_range(1,2))%3
		_recent[id]=k
		return space.bank["board"+str(k)]
	if _groups.has(id):
		var clips:Array=_groups[id]
		var last_variant:int=_recent.get(id,-1)
		var j:=rng.randi_range(0,clips.size()-1) if last_variant<0 else (last_variant+rng.randi_range(1,clips.size()-1))%clips.size()
		_recent[id]=j
		return clips[j]
	if id in [Ground.CROWN,Ground.BRUSH] or soles.size()<12:return null
	return soles[rng.randi_range(0,5)+(6 if id in [Ground.SOIL,Ground.LITTER,Ground.GRIT,Ground.GRASS] else 0)]

func _rail(pos:Vector3,quiet:bool)->void:
	for i in wheels.size():
		var a:=wheels[i]
		var service:Dictionary=engines.trains[i]
		var car:Node3D=service.cars[2]
		var v:float=service.speed
		if quiet or not service.root.visible or v<.4 or pos.distance_squared_to(car.global_position)>195.*195.:
			if a.playing:a.stop()
			continue
		a.global_position=car.global_position+Vector3.UP*.46
		a.pitch_scale=clampf(v/13.5,.47,1.23)
		a.volume_db=lerpf(-40.,-8.,smoothstep(.35,10.4,v))
		if not a.playing:a.play()

func _atmosphere(pos:Vector3,dt:float,inside:bool)->void:
	_clock+=dt
	_refresh-=dt
	_next_breeze-=dt
	if _refresh<=0.:
		_refresh=.163
		ground.canopy(pos)
	var weather:=ground.world.weather
	var wet:=weather==3
	var leaf_clock:float=ground.ginkgo.wind if weather==1 and ground.ginkgo else _clock
	# The gust envelope follows the autumn leaf simulation. In rain its
	# higher frequencies are kept behind the rain bed on the Exterior bus.
	var breeze:=.62+.32*sin(leaf_clock*.798)+.18*sin(leaf_clock*1.743)
	var shower:=0.
	if wet and _showers:shower=_showers._strength
	var gust:=clampf(breeze*.68+.31*shower,.0,1.)
	var stand:=pow(ground.shelter,.741)
	var target:=stand*(.051+.087*gust)
	if weather==1:target*=1.158
	if wet:target*=.822
	if actor.riding:target*=.62
	if inside:target*=.67
	if actor.flying or actor.balcony:target=0.
	_wind_gain=lerpf(_wind_gain,target,1.-exp(-dt*1.79))
	if _wind:
		_wind.volume_linear=maxf(.00001,_wind_gain)
		if _wind_gain>.002 and not _wind.playing:_wind.play(fposmod(_clock,_wind.stream.get_length()))
		if _wind_gain<.00081 and _wind.playing:_wind.stop()
	if _next_breeze>0. or _crown.playing:return
	if stand<.283 or inside or actor.flying or actor.balcony or actor.riding:
		_next_breeze=.493
		return
	_next_breeze=rng.randf_range(5.117,11.3)*(.81 if weather==1 else 1.)
	var clip:=_pick(Ground.CROWN)
	if not clip:return
	_crown.global_position=ground.source
	_crown.stream=clip
	_crown.pitch_scale=rng.randf_range(.888,1.087)*(.941 if wet else 1.)
	_crown.volume_db=-25.2+5.3*stand+1.84*gust+(-2.4 if wet else 0.)
	_crown.play()

func _foliage(pos:Vector3,rate:float)->void:
	if _brush_wait>0. or _sleeve.playing:return
	_brush_wait=.084
	if pos.distance_squared_to(_last_brush)<.849:return
	var depth:=ground.brush(pos)
	if depth<.042:return
	var clip:=_pick(Ground.BRUSH)
	if not clip:return
	_brush_wait=rng.randf_range(.34,.76)
	_last_brush=pos
	_sleeve.global_position=ground.brush_point+Vector3.UP*.227
	_sleeve.stream=clip
	_sleeve.pitch_scale=rng.randf_range(.889,1.094)+rate*.069
	_sleeve.volume_db=-24.1+depth*5.163+rate*2.06-(1.41 if ground.world.weather>=2 else .0)
	_sleeve.play()

func _step(pos:Vector3,zone:String,rate:float,landing:=0.)->void:
	# Alternating foot centres let the two soles straddle a path or puddle.
	var side:=1. if sample_count%2==0 else -1.
	var foot_pos:=pos+actor.global_basis.x*side*.119
	_material=ground.surface(foot_pos,zone,actor.get_floor_normal())
	var clip:=_pick(_material)
	if not clip:return
	var foot:=steps[sample_count%steps.size()]
	foot.global_position=foot_pos+Vector3.UP*.037
	foot.stream=clip
	foot.pitch_scale=rng.randf_range(.934,1.055)+side*.013+rate*.061-landing*.086
	var level:=rng.randf_range(-19.91,-18.36)+rate*3.87+landing*4.23
	match _material:
		Ground.BOARD:level+=3.28
		Ground.GRASS:level-=.963
		Ground.LITTER:level-=1.23
		Ground.SHALLOW:level-=1.57
	if ground.world.weather==3 and zone.is_empty():level+=4.21
	foot.volume_db=minf(-11.9,level)
	foot.play()
	_next_stride=rng.randf_range(.966,1.033)
	sample_count+=1

func _interrupt(clear_wind:bool)->void:
	distance=0.
	_air_time=0.
	_fall_speed=0.
	_brush_wait=0.
	_last_brush=Vector3.INF
	for step in steps:
		if step.playing:step.stop()
	if _sleeve.playing:_sleeve.stop()
	if clear_wind:
		_refresh=0.
		_wind_gain=0.
		if _wind and _wind.playing:_wind.stop()
		if _crown.playing:_crown.stop()

func _process(dt:float)->void:
	if silent:return
	var pos:=actor.global_position
	var d:=last.distance_to(pos)
	last=pos
	var space=soundscape.acoustics
	var seated:bool=space and space.hub.seated
	var zone:String=space.zone_id if space else ""
	var quiet:bool=soundscape.muted or soundscape.aerial or not soundscape.is_processing() or (actor.frozen and not seated)
	var teleported:=d>2.4 or dt>.382
	_rail(pos,quiet or teleported or actor.frozen)
	if quiet or teleported:
		_interrupt(true)
		return
	var listener:=pos
	if seated:
		listener=space.hub.ears.global_position if space.hub.photograph else actor.camera.global_position
	_atmosphere(listener,dt,not zone.is_empty())
	if actor.frozen or actor.riding or actor.flying or actor.balcony:
		_interrupt(false)
		return
	_brush_wait-=dt
	if not actor.is_on_floor():
		distance=0.
		_air_time+=dt
		_fall_speed=maxf(_fall_speed,-actor.velocity.y)
		return
	var speed:=Vector2(actor.velocity.x,actor.velocity.z).length()
	var rate:=smoothstep(2.1,6.2,speed)
	var landing:=_air_time>.123 and _fall_speed>3.33
	var intensity:=smoothstep(2.722,7.094,_fall_speed)
	_air_time=0.
	_fall_speed=0.
	if landing:
		distance=0.
		_step(pos,zone,rate,intensity)
		return
	if d<.001:return
	if zone.is_empty():_foliage(pos,rate)
	distance+=d
	var stride:=lerpf(.937,1.857,rate)*_next_stride
	if distance<stride:return
	distance=fmod(distance,stride)
	_step(pos,zone,rate)
