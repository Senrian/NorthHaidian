extends RefCounted
## Foot and wheel contact is sampled at physics rate, independently of the
## render camera. A short strip of real travel is sent once per drawn frame.
const HISTORY:=96
const OFFSETS:=[.0,.084,.172,.272,.394,.553,.754]
const PACKET:=10
var _stamps:=PackedFloat64Array()
var _positions:=PackedVector4Array()
var _samples:=PackedVector4Array()
var _materials:Array[ShaderMaterial]=[]
var _cursor:=-1
var _count:=0
var _clock:=0.
var _speed:=.0
var _last:=Vector3.INF
var _direction:=Vector2.RIGHT
var _slope:=.0
var _bike:=false
var _active:=false
var _dirty:=false
var _interrupted:=true
var _width:=.0

func _init()->void:
	_stamps.resize(HISTORY)
	_positions.resize(HISTORY)
	_samples.resize(PACKET)

func bind(mat:ShaderMaterial)->void:
	if mat in _materials:return
	_materials.append(mat)
	mat.set_shader_parameter("stem_path",_samples)

func flush()->void:
	if not _dirty:return
	if _active:_encode()
	for mat in _materials:mat.set_shader_parameter("stem_path",_samples)
	_dirty=false

func reset()->void:
	_count=0
	_speed=0.
	_last=Vector3.INF
	_interrupted=true
	if _active:
		_samples.fill(Vector4.ZERO)
		_active=false
		_dirty=true

func advance(where:Vector3,allowed:bool,bike:bool,dt:float)->void:
	if dt<=.0:return
	_clock+=dt
	if not _last.is_finite() or dt>.145 or bike!=_bike or _last.distance_squared_to(where)>maxf(1.96,dt*dt*576.):
		reset()
		_bike=bike
		_last=where
		return
	var shift:=where-_last
	_last=where
	var travel:=Vector2(shift.x,shift.z)
	var length_m:=travel.length()
	var raw:=length_m/dt
	var moved:=allowed and raw>.153 and length_m>.001
	_speed=lerpf(_speed,raw if moved else 0.,1.-exp(-dt*14.))
	if moved and _speed>.248:
		if _interrupted or (_count and _clock-_stamps[_cursor]>.147):_count=0
		var run:=smoothstep(2.28,6.69,_speed)
		var power:=.54+.241*run
		if bike:power=.752+.237*smoothstep(1.45,13.6,_speed)
		power*=smoothstep(.234,1.557,_speed)
		_direction=travel/length_m
		_slope=lerpf(_slope,clampf(shift.y/length_m,-.537,.537),.271) if _count else .0
		_width=.358+.096*run if not bike else .582+.063*run
		_cursor=(_cursor+1)%HISTORY
		_count=mini(_count+1,HISTORY)
		_stamps[_cursor]=_clock
		_positions[_cursor]=Vector4(where.x,where.y,where.z,power)
		_active=true
		_interrupted=false
	elif not allowed:_interrupted=true
	if not _active:return
	if _clock-_stamps[_cursor]>.76:
		reset()
		_last=where
		return
	_dirty=true

func _spring(age:float)->float:
	# The first part stays pressed through the stride/wheelbase. The following
	# small reverse deflection settles gently as the stem rights itself.
	var t:=age*(1. if _bike else 1.231)
	return 1.-smoothstep(.069,.386,t)-.113*smoothstep(.293,.445,t)*(1.-smoothstep(.445,.658,t))+.018*smoothstep(.546,.658,t)*(1.-smoothstep(.654,.75,t))

func _encode()->void:
	var newest:=_stamps[_cursor]
	var j:=0
	for i in OFFSETS.size():
		var sample_time:=newest-float(OFFSETS[i])
		while j+1<_count and _stamps[(_cursor+HISTORY-j-1)%HISTORY]>sample_time:j+=1
		var a:=(_cursor+HISTORY-j)%HISTORY
		var b:=(a+HISTORY-1)%HISTORY if j+1<_count else a
		var f:=clampf((_stamps[a]-sample_time)/maxf(.0001,_stamps[a]-_stamps[b]),0.,1.)
		var value:=_positions[a].lerp(_positions[b],f)
		value.w*=_spring(_clock-lerpf(_stamps[a],_stamps[b],f))
		_samples[i+3]=value
	var lead:=.576 if _bike else .126
	_samples[2]=_samples[3]+Vector4(_direction.x,_slope,_direction.y,0.)*lead
	var fore:=Vector2(_samples[2].x,_samples[2].z)
	var back:=Vector2(_samples[9].x,_samples[9].z)
	var center:=(fore+back)*.5
	var side:=(fore-back).normalized().orthogonal()
	var radius2:=.0
	var width:=.0
	for k in range(2,PACKET):
		var d:=Vector2(_samples[k].x,_samples[k].z)-center
		radius2=maxf(radius2,d.length_squared())
		width=maxf(width,absf(side.dot(d)))
	var range_m:=sqrt(radius2)+_width+1.53
	_samples[0]=Vector4(center.x,center.y,_width,range_m*range_m)
	_samples[1]=Vector4(side.x,side.y,1. if _bike else 0.,width+_width)

