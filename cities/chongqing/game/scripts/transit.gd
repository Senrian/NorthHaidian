extends Node3D
## Liziba • two-way simulated service, public walk/ride interface.

const Kit=preload("res://scripts/transit_mesh.gd")
const Track=preload("res://scripts/transit_track.gd")
const Cars=preload("res://scripts/transit_stock.gd")
const District=preload("res://scripts/transit_town.gd")
const Rooms=preload("res://scripts/transit_station.gd")
const NAMES:=["李子坝","临江"]
const X:=Track.CENTERS
const Z:=Track.DEPTHS
const PERIOD:=109.0
const DWELL:=10.0
const TIME:=58.0
const RAMP:=10.0
const DRIVE:=[29.0,22.0]
const OFFSETS:=[31.85,86.35,38.0,92.5]
const LOBBY:=1
const HIGH:=2
const DOWN:=3
const UP:=4
const SWITCH:=5
const BOARD:=6

var riding:=false
var arrival:=Vector3.INF
var teleport:=Vector3.INF
var line:Track
var materials:Array
var stations:Rooms
var _stock:Cars
var _time:=0.0
var _ride:=0
var _destination:=1
var _cars:Array=[]
var _audio:Array[AudioStreamPlayer3D]=[]
var _motors:Array[AudioStreamPlayer3D]=[]
var _speaker:=AudioStreamPlayer.new()
var _bell:AudioStreamWAV
var _gong:AudioStreamWAV
var _speed:=0.0
var _readouts:Array[Label3D]=[]
var _kmh:=[-1,-1,-1,-1]
var _enabled:=false

func build(w)->void:
	process_priority=-10
	materials=Kit.palette()
	line=Track.new(self,materials)
	stations=Rooms.new(self,materials)
	District.new(self,materials,w)
	_stock=Cars.new(materials)
	_audio_bank()
	for i in 4:
		var consist:Array[MeshInstance3D]=[]
		for k in 4:
			var m:=_stock.make_car(0 if k==0 else (2 if k==3 else 1),i>>1)
			add_child(m)
			consist.append(m)
		_cars.append(consist)
		var label:=Label3D.new()
		label.name="CabSpeed"
		label.position=Vector3(6.274,0.927,0.0)
		label.rotation.y=-PI*0.5
		label.font_size=64
		label.pixel_size=0.000794
		label.outline_size=0
		label.double_sided=false
		label.modulate=Color("b6ffe0")
		label.visibility_range_end=6.6
		if stations.font:label.font=stations.font
		consist[0].add_child(label)
		_readouts.append(label)
	_enabled=true
	_motion()

func stops()->Array:
	return [
		{"name":"李子坝 · 单轨穿楼","pos":Vector3(-1202.5,7.09,-32.65),"look":Vector3(-1241.0,28.65,17.35),"desc":"在江边看列车驶出居民楼。过街进李子坝站，乘单轨去临江。"},
		{"name":"李子坝 · 2号线","pos":Vector3(-1284.11,7.10,1.85),"look":Vector3(-1280,10.0,11),"desc":"从正街进站，坐电梯上楼，在站台边候车。"},
		{"name":"临江 · 换乘站","pos":Vector3(-402.98,7.10,-4.5),"look":Vector3(-400,10.0,5),"desc":"滨江观光线的东端。在这里登车，沿嘉陵江驶进李子坝。"}
	]

func update_time(_hour:float,dark:float)->void:
	for mat:ShaderMaterial in materials:
		mat.set_shader_parameter("night",dark)

func _station(p:Vector3)->int:
	return 0 if p.x < -840.0 else 1

func _action(p:Vector3,j:int)->int:
	var x:float=p.x-X[j]
	if absf(x)>31.0:return 0
	if absf(x)<6.15 and absf(p.y-7.0)<1.3 and p.z>(1.0 if j==0 else -4.69) and p.z<(13.5 if j==0 else 8.5):return LOBBY
	if absf(x)<5.8 and absf(p.y-53.0)<1.35 and p.z>57.5 and p.z<65.8:return HIGH
	if absf(p.y-27.0)>1.45:return 0
	var z:float=absf(p.z-Z[j])
	if z<3.95 or z>9.54:return 0
	var boarding:bool=(p.z>Z[j])==(j==0)
	if z>6.31:
		if absf(x+7.0)<2.27:return DOWN
		if absf(x-7.0)<2.27:return UP
		if absf(x)<2.7:return SWITCH
	if boarding:
		if z<7.34 or absf(x)>9.2:return BOARD
	else:
		# At the terminating side passengers transfer by the central lift.
		if absf(x)<4.1:return SWITCH
		if absf(x+7.0)<3.0:return DOWN
		if absf(x-7.0)<3.0:return UP
		return SWITCH
	return 0

func hint(p:Vector3)->String:
	if riding:
		var left:=ceili(DRIVE[1-_destination]+TIME-_phase(_ride))
		if left>TIME:
			return "2 号线  ·  即将开往"+NAMES[_destination]+"    提前下车"
		if left<6:
			return NAMES[_destination]+"站即将到达    下车"
		return "下一站  "+NAMES[_destination]+"    约 %d 秒    下车"%left
	var j:=_station(p)
	var act:=_action(p,j)
	match act:
		LOBBY,HIGH:return NAMES[j]+"站  ·  乘电梯到 2 号线站台"
		DOWN:return "1 号出口  ·  下到滨江路"
		UP:return "2 号出口  ·  上到山城步道"
		SWITCH:
			if (p.z>Z[j])==(j==0):return "乘电梯前往对面站台"
			return "换乘往"+NAMES[1-j]+"方向的列车"
		BOARD:
			var i:=_nearest(j)
			var dt:float=DRIVE[j]-_phase(i)
			if dt<0.0:dt+=PERIOD
			return ("登车" if dt<DWELL-0.8 else "候车并登车")+"  ·  开往"+NAMES[1-j]
	return ""

func _landing(st:int,lane:int)->Vector3:
	return Vector3(X[st],27.072,Z[st]+(5.66 if lane==0 else -5.66))

func interact(p:Vector3)->String:
	if riding:return ""
	var j:=_station(p)
	var act:=_action(p,j)
	match act:
		LOBBY,HIGH:
			teleport=_landing(j,j)
			_chime(_bell)
			return "往"+NAMES[1-j]+"方向  ·  靠近屏蔽门上车"
		DOWN:
			teleport=Vector3(X[j],7.09,0.73 if j==0 else -5.11)
			_chime(_bell)
			return NAMES[j]+"站  ·  滨江路"
		UP:
			teleport=Vector3(X[j],53.09,62.84)
			_chime(_bell)
			return NAMES[j]+"站  ·  山城步道"
		SWITCH:
			var side:=1 if p.z>Z[j] else 0
			teleport=_landing(j,side)
			_chime(_bell)
			return "往"+NAMES[1-j]+"方向  ·  站台候车" if side==j else "到达站台  ·  两侧电梯可出站"
		BOARD:
			_ride=_nearest(j)
			_destination=1-j
			var target:float=DRIVE[j]-2.73
			# Skip the unattended headway, then close the physical car doors.
			_time=fposmod(target-OFFSETS[_ride],PERIOD)
			arrival=Vector3.INF
			riding=true
			_motion()
			_chime(_gong)
			return "2 号线  ·  "+NAMES[j]+"  →  "+NAMES[1-j]
	return ""

func _nearest(j:int)->int:
	var k:=j*2
	var a:=fposmod(DRIVE[j]-_phase(k),PERIOD)
	var b:=fposmod(DRIVE[j]-_phase(k+1),PERIOD)
	return k if a<=b else k+1

func ride_view()->Transform3D:
	var car:MeshInstance3D=_cars[_ride][0]
	var side:=-1.0 if _destination==1 else 1.0
	var velocity:=clampf(_speed/15.0,0,1)
	var lateral:=velocity*(0.008*sin(_time*3.21)+0.006*sin(_time*6.71))
	var y:=1.422+velocity*(0.006*sin(_time*8.04)+0.004*sin(_time*12.19))
	var at:=Vector3(5.715,y,side*0.314+lateral)
	var look:=Vector3(0.925,-0.101,side*0.288).normalized()
	return car.global_transform*Transform3D(Basis.looking_at(look,Vector3.UP),at)

func leave()->Vector3:
	if riding:
		var near_station:=_destination if _phase(_ride)>=DRIVE[1-_destination]+TIME*0.5 else 1-_destination
		arrival=_landing(near_station,1-_destination)
		riding=false
		_chime(_bell)
	if not arrival.is_finite():arrival=_landing(0,0)
	return arrival

func _process(delta:float)->void:
	if not _enabled:return
	var before:=_phase(_ride)
	_time=fposmod(_time+delta,PERIOD)
	_motion()
	if riding:
		var at:float=DRIVE[1-_destination]+TIME
		var now:=_phase(_ride)
		if before<at-5.6 and now>=at-5.6:_chime(_bell)
		if now>=at+1.1 or now<before:
			arrival=_landing(_destination,1-_destination)
			riding=false
			_chime(_bell)

func _phase(i:int)->float:
	return fposmod(_time+OFFSETS[i],PERIOD)

func _s(j:int,t:float)->float:
	# Absolute arc coordinate in the direction of increasing world X.
	var u:=t if j==0 else PERIOD-t
	var a:=line.distance(j,-1280)
	var b:=line.distance(j,-400)
	if u<19.0:
		return lerpf(a,line.distance(j,-1432),pow((19.0-u)/19.0,2))
	if u<=29.0:return a
	if u<87.0:
		var d:=u-29.0
		var cruise:=TIME-RAMP
		var part:=d-0.5*RAMP
		if d<RAMP:part=0.5*d*d/RAMP
		if d>TIME-RAMP:part=cruise-0.5*(TIME-d)*(TIME-d)/RAMP
		return lerpf(a,b,part/cruise)
	if u<=97.0:return b
	return lerpf(b,line.distance(j,-339),pow((u-97.0)/12.0,2))

func _door(t:float,start:float)->float:
	return smoothstep(0.18,1.29,t-start)*(1.0-smoothstep(8.21,9.69,t-start))

func _motion()->void:
	var open:=PackedFloat32Array([0.0,0.0,0.0,0.0])
	for i in 4:
		var j:=i>>1
		var time:=_phase(i)
		var u:=time if j==0 else PERIOD-time
		var d:=_s(j,time)
		var speed:=absf(_s(j,time+0.023)-d)/0.023
		var door_a:=_door(time,DRIVE[j]-DWELL)
		var door_b:=_door(time,DRIVE[j]+TIME)
		var slide:=(door_a+door_b)*0.717
		open[3*j]+=door_a
		open[2-j]+=door_b
		if i==_ride:_speed=speed
		var kmh:=roundi(speed*3.6)
		if kmh!=_kmh[i]:
			_readouts[i].text="%02d  km/h"%kmh
			_kmh[i]=kmh
		for k in range(4):
			var car:MeshInstance3D=_cars[i][k]
			var offset:=(1.5-k)*Cars.GAP*(1.0 if j==0 else -1.0)
			car.transform=line.pose(j,d+offset)
			if k==3:car.transform=car.transform.rotated_local(Vector3.UP,PI)
			car.get_child(0).position.x=-slide
			car.get_child(1).position.x=slide
		var motor:=_motors[i]
		var air:=_audio[i]
		var center:=line.point(j,d)
		air.position=center+Vector3.UP*0.24
		motor.position=center+Vector3.UP*0.03
		air.volume_db=-37.5+clampf(speed*1.17,0.0,22.2)
		motor.volume_db=-45.0+clampf(speed*1.85,0.0,24.0)
		motor.pitch_scale=0.40+0.044*speed
		air.pitch_scale=0.78+0.023*speed
		var hide:=u<0.3 or u>PERIOD-0.3
		for car in _cars[i]: car.visible=not hide
	stations.doors(open)
	for j in 2:
		var a:=minf(fposmod(DRIVE[j]-_phase(j*2),PERIOD),fposmod(DRIVE[j]-_phase(j*2+1),PERIOD))
		var b:=minf(fposmod(DRIVE[j]+TIME+DWELL-_phase(j*2),PERIOD),fposmod(DRIVE[j]+TIME+DWELL-_phase(j*2+1),PERIOD))
		stations.countdown(3*j,ceili(a))
		stations.countdown(2-j,ceili(b))

func _audio_bank()->void:
	var wind:=_sound(0)
	var traction:=_sound(1)
	_bell=_sound(2)
	_gong=_sound(3)
	_speaker.volume_db=-16.0
	add_child(_speaker)
	for i in 4:
		for layer in 2:
			var s:=AudioStreamPlayer3D.new()
			s.stream=wind if layer==0 else traction
			s.max_distance=134.0
			s.unit_size=24.0
			s.max_db=-11.0
			add_child(s)
			if layer==0:_audio.append(s)
			else:_motors.append(s)
			if DisplayServer.get_name()!="headless":s.play()

func _chime(wav:AudioStreamWAV)->void:
	_speaker.stream=wav
	if DisplayServer.get_name()!="headless":_speaker.play()

func _sound(kind:int)->AudioStreamWAV:
	var random:=RandomNumberGenerator.new()
	random.seed=23162+kind
	var rate:=22050
	var n:=rate*2
	var pcm:=PackedByteArray()
	pcm.resize(n*2)
	var low:=0.0
	var high:=0.0
	for i in n:
		var t:=float(i)/rate
		var sample:=0.0
		if kind==0:
			var noise:=random.randf_range(-1.0,1.0)
			low=lerpf(low,noise,0.024)
			high=lerpf(high,noise,0.19)
			sample=(2.56*low+0.33*high)*(0.85+0.12*sin(t*TAU*2.0))
			sample*=smoothstep(0.0,0.028,minf(t,2.0-t))
		elif kind==1:
			sample=0.211*sin(t*TAU*91.0)+0.075*sin(t*TAU*186.0)+0.066*sin(t*TAU*465.0)+0.046*sin(t*TAU*681.5)
			sample*=0.87+0.12*sin(t*TAU*7.5)
		elif kind==2:
			for j in 3:
				var elapsed:=t-j*0.185
				if elapsed>0:
					var pitch:float=[659.25,783.99,523.25][j]
					sample+=sin(elapsed*TAU*pitch)*0.353*exp(-4.0*elapsed)*smoothstep(0.0,0.046,elapsed)
		else:
			var d:=fposmod(t,0.48)
			sample=0.36*sin(t*TAU*881.0)*smoothstep(0.0,0.035,d)*(1.0-smoothstep(0.098,0.205,d))*(1.0-smoothstep(1.69,1.76,t))
		pcm.encode_s16(i*2,roundi(clampf(sample,-0.96,0.96)*32767.0))
	var wav:=AudioStreamWAV.new()
	wav.mix_rate=rate
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.data=pcm
	if kind<2:
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_end=n
	return wav

func teleport_look()->Vector3:
	if not teleport.is_finite():return Vector3.INF
	if teleport.y<15.0:return teleport+Vector3(0,1.607,-14.0)
	if teleport.y>40.0:return teleport+Vector3(6.0,1.608,17.0)
	var side:=1.0 if teleport.z>Z[_station(teleport)] else -1.0
	return teleport+Vector3(side*8.75,1.409,-side*2.9)
