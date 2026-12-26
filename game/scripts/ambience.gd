extends Node
## Ambient layers follow the current position in the walking world.
var tracks:Array[AudioStreamPlayer]=[]
var roads:Array[Rect2]=[]
var waters:Array=[]
var listener:PlayerController
var muted:=false
var night:=0.
var acoustics
var aerial:=false
var interval:=0.
var mix:=Vector3.ZERO

func setup(world:CampusWorld,player:PlayerController,silent:bool)->void:
	listener=player
	for p in world.map_data.paths:
		if p.kind=="road":roads.append(p.rect)
	waters=world.map_data.waters
	for stem in ["garden","road","water"]:
		var sound:=AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes("res://assets/%s.bin"%stem))
		if not sound or sound.get_length()<2.:
			push_error("Invalid audio "+stem)
			set_process(false)
			return
		sound.loop=true
		var track:=AudioStreamPlayer.new()
		track.stream=sound
		track.volume_db=-80.
		add_child(track)
		tracks.append(track)
		print("[Sound] ",stem," ",snappedf(sound.get_length(),.01),"s")
		if not silent:track.play()
	set_process(not silent)

func target(pos:Vector3)->Vector3:
	var p:=Vector2(pos.x,pos.z)
	var road:=60.
	var lake:=45.
	for rect in roads:
		road=minf(road,p.distance_to(p.clamp(rect.position,rect.end)))
	for w in waters:
		var v:Vector2=p-w.c
		var r:Vector2=w.r
		var d:=v.length()
		var shore:=d-d/maxf(.00001,(v/r).length())
		lake=minf(lake,maxf(0.,shore))
	if listener.north and pos.z< -2620.:
		pos.y-=listener.north.height(pos.x,pos.z)
		road=minf(60.,listener.north.road_distance(pos.x,pos.z)+24.)
	if listener.west and listener.west.AREA.has_point(p):
		# Height above the path governs attenuation. The high passes are still ground level.
		pos.y-=listener.west.height(p.x,p.y)
		road=60.
		var pool_distance:=((p+Vector2(5910.,2085.))/Vector2(159.,87.)).length()
		lake=minf(lake,maxf(0.,(pool_distance-1.)*99.))
	elif pos.x< -1146. and pos.z> -385.:
		pos.y-=preload("res://scripts/baiwang.gd").height(pos.x,pos.z)
		road=60.
	var traffic:=1.-smoothstep(1.,60.,road)
	var waves:=1.-smoothstep(1.,45.,lake)
	var birds:=(1.-.91*traffic)*(1.-.49*waves)
	return Vector3(.47*birds,.64*traffic,.6*waves)*(1.-smoothstep(6.,150.,pos.y))

func _process(dt:float)->void:
	interval-=dt
	if interval<=0.:
		interval=.14
		mix=target(listener.camera.global_position if listener.camera.top_level else listener.global_position)
	for i in tracks.size():
		var a:=tracks[i].volume_linear
		var b:=0. if muted or aerial else mix[i]*(1.-night*.92 if i==0 else 1.)
		tracks[i].volume_linear=maxf(.00001,lerpf(a,b,1.-exp(-dt*(10. if muted or aerial else 1.7))))
