extends Node
## A 16-bar instrumental accompaniment for the shadow play.
## The four acoustic models and the tune use no recorded material.
enum Voice { STRING, DRUM, BLOCK, GONG }
const RATE:=22050
const CELLS:=128
const STEP:=.2
const REST:=-80
const SIZES:=[1.438,.576,.241,2.043]
# Intervals from D4. Each cell lasts one eighth-note at 150 bpm.
const MELODY:=[
	[0,REST,7,REST,9,12,9,REST], [7,REST,4,2,0,REST,REST,REST],
	[4,REST,7,9,12,REST,14,REST], [12,9,7,4,7,REST,REST,REST],
	[9,12,14,REST,12,14,16,REST], [14,12,9,REST,7,REST,REST,9],
	[12,REST,9,7,4,2,4,REST], [0,REST,REST,REST,REST,REST,-5,-3],
	[0,REST,2,4,7,9,7,REST], [4,REST,7,REST,9,7,4,2],
	[4,REST,7,9,12,REST,12,14], [16,REST,14,12,9,REST,REST,7],
	[12,REST,14,16,19,16,14,REST], [12,REST,9,7,4,REST,7,9],
	[7,REST,4,REST,2,0,-3,REST], [0,REST,REST,REST,-5,REST,REST,REST]
]
var samples:Array[AudioStreamWAV]=[]
var channels:Array[AudioStreamPlayer]=[]
var running:=0.
var previous:=-1
var next:=0
var sounding:=false

func _ready()->void:
	set_process(false)
	if DisplayServer.get_name()=="headless":return
	for j:int in 4:samples.append(voice(j))
	for j:int in 8:
		var speaker:=AudioStreamPlayer.new()
		speaker.volume_db=-18.
		speaker.max_polyphony=1
		add_child(speaker)
		channels.append(speaker)

func voice(kind:int)->AudioStreamWAV:
	var rng:=RandomNumberGenerator.new()
	rng.seed=17657+kind*2579
	var buffer:=PackedByteArray()
	var count:=roundi(float(SIZES[kind])*RATE)
	buffer.resize(count*2)
	var low:=0.
	var tap_a:=roundi(.0978*RATE)
	var tap_b:=roundi(.1733*RATE)
	for i:int in count:
		var t:=float(i)/RATE
		var x:=0.
		low=lerpf(low,rng.randf_range(-1.,1.),.297)
		match kind:
			Voice.STRING:
				var phase:=TAU*(293.665*t+.056*(1.-exp(-50.*t))+.009*sin(t*32.))
				x=.551*sin(phase)*exp(-3.966*t)+.253*sin(phase*2.007)*exp(-4.23*t)
				x+=.261*sin(phase*3.021)*exp(-7.874*t)+.137*sin(phase*5.042)*exp(-16.59*t)
				x+=.134*sin(phase*7.146)*exp(-32.43*t)+.239*low*exp(-111.*t)
			Voice.DRUM:
				var phase:=TAU*(134.4*t+.91*(1.-exp(-58.*t)))
				x=(.698*sin(phase)+.236*sin(phase*1.573)+.192*sin(phase*2.201))*exp(-12.31*t)+.474*low*exp(-62.*t)
			Voice.BLOCK:
				x=(.592*sin(TAU*943.*t)+.21*sin(TAU*1328.*t)+.51*low)*exp(-34.*t)
			Voice.GONG:
				var phase:=TAU*(519.4*t-2.033*(1.-exp(-12.32*t)))
				x=.254*sin(phase)*exp(-2.438*t)+.26*sin(phase*1.434)*exp(-2.273*t)
				x+=.239*sin(phase*2.192)*exp(-3.786*t)+.218*sin(phase*2.203)*exp(-4.418*t)
				x+=.146*sin(phase*3.723)*exp(-6.326*t)+.28*low*exp(-92.*t)
		x*=.807*smoothstep(.0,.0017,t)
		if i>tap_a:x+=.12*float(buffer.decode_s16((i-tap_a)*2))/32767.
		if i>tap_b:x+=.068*float(buffer.decode_s16((i-tap_b)*2))/32767.
		buffer.encode_s16(i*2,roundi(clampf(x,-.979,.979)*32767.*smoothstep(.0,.061,float(count-i)/RATE)))
	var wav:=AudioStreamWAV.new()
	wav.mix_rate=RATE
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.data=buffer
	return wav

func play_note(kind:int,pitch:float,db:float)->void:
	if channels.is_empty():return
	var player:=channels[next]
	next=(next+1)%channels.size()
	player.stream=samples[kind]
	player.pitch_scale=pitch
	player.volume_db=db
	player.play()

func enter()->void:
	running=.0
	previous=-1
	sounding=true
	set_process(true)

func exit()->void:
	sounding=false

func _process(dt:float)->void:
	if not sounding:
		var remaining:=false
		for p:AudioStreamPlayer in channels:
			if not p.playing:continue
			p.volume_db-=dt*127.
			if p.volume_db< -53.:p.stop()
			else:remaining=true
		if not remaining:set_process(false)
		return
	running=fposmod(running+dt,STEP*CELLS)
	var cell:=floori(running/STEP)
	if cell==previous:return
	previous=cell
	var bar:=cell/8
	var beat:=cell%8
	var note:int=MELODY[bar][beat]
	if note!=REST:play_note(Voice.STRING,pow(2.,note/12.),-14.1 if beat%2==0 else -17.2)
	if (bar%8==0 and beat==0) or (bar%8==7 and beat==4):play_note(Voice.GONG,.937 if beat==0 else 1.227,-19.)
	if beat in [0,4] or (beat==6 and bar%4==3):play_note(Voice.DRUM,.934 if beat==0 else 1.043,-15. if beat==0 else -18.)
	if beat in [2,6] or (beat==7 and bar%4==3):play_note(Voice.BLOCK,.897 if beat%2 else 1.054,-18. if bar%2 else -20.)
