extends AudioStreamPlayer3D
## Eleven irregular ratchet clicks per revolution. The spring's shorter
## second contact and the lower resonance of the housing decay separately.
const RATE:=22050
const TEETH:=11
const STEPS:=1372

func setup()->void:
	name="ReelPawl"
	bus=&"Exterior"
	max_distance=4.6
	unit_size=.73
	position=Vector3(.091,-.079,0.)
	volume_db=-17.

func _sample()->AudioStreamWAV:
	var rng:=RandomNumberGenerator.new()
	rng.seed=894531
	var pcm:=PackedByteArray()
	var count:=TEETH*STEPS
	pcm.resize(2*count)
	for j in TEETH:
		var first:=j*STEPS
		var shift:=rng.randi_range(18,95)
		var metal:=rng.randf_range(2180.,2630.)
		var strength:=rng.randf_range(.71,1.)*(.86+.14*cos(TAU*j/TEETH))
		for i in range(shift,STEPS):
			var t:=(i-shift)/float(RATE)
			var hit:=sin(TAU*metal*t)*exp(-497.*t)+.48*sin(TAU*1128.*t)*exp(-221.*t)
			var second:=maxf(.0,t-.0054)
			var shell:=.41*sin(TAU*587.*second)*exp(-196.*second)
			var fizz:=rng.randf_range(-.95,.95)*exp(-303.*t)
			var attack:=smoothstep(0.,.00021,t)
			var y:=(.42*hit+shell+.25*fizz)*strength*attack
			pcm.encode_s16((first+i)*2,roundi(clampf(y,-1.,1.)*32764.))
	var clip:=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=RATE
	clip.data=pcm
	clip.loop_begin=0
	clip.loop_end=count
	clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
	return clip

func turn(winding:bool,tension:float)->void:
	if not winding:
		if playing:stop()
		return
	# Match crank angular velocity (rad/s) to sample revolutions per second.
	pitch_scale=(12.62-4.13*tension)*TEETH*STEPS/(TAU*RATE)
	volume_db=-17.6+2.3*tension
	if not playing:
		if not stream:stream=_sample()
		play()
