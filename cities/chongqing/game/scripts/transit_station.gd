extends RefCounted
## Street and upper entrances, concourse, two separately walkable platforms.
const Kit=preload("res://scripts/transit_mesh.gd")
const Track=preload("res://scripts/transit_track.gd")
const Train=preload("res://scripts/transit_stock.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const STEEL:=0x829595
const RAIL:=0xb8c7c5
const FRAME:=0x45585f
const IVORY:=0xe9e5d9
const FOG:=0xb9bcb4
const STONE:=0x858c85
const INK:=0x1e3036
const BLACK:=0x122329
const JADE:=0x09825d
const GOLD:=0xf4bc37
const BULB:=0xfef6db
const CONCOURSE:=32.70
const DEPTH:=9.65
const HALF:=Track.HALF
const FLOOR:=27.0
const EDGE:=4.045
const LIFTS:=7.81

var g:Kit
var host:Node3D
var screens:Array=[]
var display:Array=[]
var last_seconds:Array=[-1,-1,-1,-1]
var font:FontFile

func _init(parent:Node3D,palette:Array)->void:
	host=parent
	g=Kit.new(palette)
	if ResourceLoader.exists("res://assets/sans.ttf"):font=load("res://assets/sans.ttf")
	for st in range(2):
		g.push(Vector3(Track.CENTERS[st],0,Track.DEPTHS[st]))
		_substructure(st)
		_lobby(st)
		_caps(st)
		_high_exit(st)
		for j in range(2):
			_platform(st,j)
			_screen_doors(j)
		g.pop()

func doors(amount:PackedFloat32Array)->void:
	for k in screens.size():
		var a:MeshInstance3D=screens[k][0]
		var b:MeshInstance3D=screens[k][1]
		a.position.x=-amount[k]*0.748
		b.position.x=amount[k]*0.748

func countdown(k:int,seconds:int)->void:
	if last_seconds[k]==seconds:return
	last_seconds[k]=seconds
	var notice:String=("列车靠站    请先下后上" if seconds>2 else "车门关闭    请勿抢上") if seconds<=10 else "下一班    %02d 秒"%(seconds-10)
	for sign:Label3D in display[k]:
		sign.text=notice
		sign.modulate=Color("ffad48") if seconds>10 or seconds<=2 else Color("82ec93")

func _substructure(st:int)->void:
	var color:=0xe6c9ab if not st else 0xc8d0c9
	# Split around a recessed, collision-free pedestrian entrance.
	g.b(0,17.98,0,65.4,12.43,19.30,color,2,0.046)
	g.b(0,9.37,3.78,65.4,4.77,11.73,0x687075,4,0.08)
	g.wall(0,9.34,3.78,65.4,4.68,11.73)
	for s:float in [-1.0,1.0]:
		g.b(s*19.54,9.377,-5.826,26.31,4.754,7.648,0x4f5d5a,12,0.066)
		g.wall(s*19.54,9.37,-5.826,26.31,4.74,7.648)
		for level in range(3):
			var y:=13.73+level*3.946
			g.b(s*32.742,y,0,0.113,2.477,18.94,0x527077,5,0.14 if level==1 else 0.0)
			g.b(s*32.866,y+1.404,0,0.34,0.275,19.41,0xb8baaf,9,0.103)
			g.b(s*32.851,y+0.676,0,0.114,0.061,19.24,RAIL,6)
			for i in range(13):
				g.b(s*32.823,y,-9.249+i*1.541,0.146,2.634,0.088,0xb8c2b8,6)
		for z in [-8.26,0.0,8.26]:
			g.b(s*32.875,15.505,z,0.389,16.982,0.86,color,2,0.094)
		for level in range(3):
			var y:=13.659+level*3.96
			g.b(0,y,s*9.698,65.04,2.76,0.11,0x466b73,5,0.12 if level==0 else 0.0)
			g.b(0,y+1.578,s*9.771,65.59,0.363,0.307,FOG,6,0.065)
			g.b(0,y-1.465,s*9.739,65.559,0.146,0.241,0xd4d3c8,9,0.118)
			g.b(0,y+0.722,s*9.784,65.358,0.065,0.089,0x9aaba9,6)
			for i in range(41):
				g.b(-32.2+i*1.61,y,s*9.786,0.072,2.811,0.098,0xb9c3c3,6)
		for i in range(11):
			var x:float=(i-5)*6.41
			g.b(x,17.879,s*9.86,0.493,12.119,0.496,color,2,0.096)
			g.b(x,s*0.01+17.88,s*10.126,0.143,11.99,0.045,0xe8c296,9,0.65)
	g.b(0,23.963,0,66.058,0.549,20.523,0x989d97,1,0.095)
	g.b(0,23.687,-10.286,65.941,0.113,0.108,0xffd992,9,1.49)
	g.b(0,23.256,-10.138,65.796,0.336,0.246,0x666d70,6)
	g.put(host,"StationPodium")

func _lobby(st:int)->void:
	var front:=-DEPTH
	g.b(0,7.012,-5.972,12.79,0.034,7.776,0xbdbfb9,7,-0.235)
	g.b(0,11.679,-5.972,12.71,0.122,7.786,0xcbd6d3,9,-0.194)
	g.b(0,9.319,-2.14,12.714,4.61,0.13,IVORY,7,-0.223)
	for s:float in [-1.0,1.0]:
		g.b(s*6.261,9.302,-5.968,0.174,4.604,7.816,FOG,7,-0.192)
		g.b(s*6.16,8.61,-5.968,0.078,0.194,7.816,JADE,9,-0.293)
		g.b(s*6.152,10.497,-5.968,0.081,0.387,7.816,0x55605f,6)
		g.b(s*6.454,9.388,-9.804,0.886,4.75,1.084,FOG,1,0.14)
		g.b(s*6.454,7.359,-9.804,0.957,0.682,1.183,0x5e6663,1)
		g.b(s*5.634,9.097,-9.818,0.584,4.161,0.668,STEEL,6)
		g.wall(s*5.985,8.894,-9.787,1.576,3.801,1.071)
		g.b(s*4.769,9.877,-2.318,2.181,1.773,0.115,FRAME,9,-0.29)
		g.panel(Vector3(s*4.769,9.902,-2.389),-Z,1.141,1.621,49 if s>0 else 51,-0.436)
		for k in range(2):_ticket(s*(3.687+k*1.075),-3.107)
		g.wall(s*4.18,8.218,-3.111,2.307,2.426,1.356)
		g.b(s*4.179,9.525,-3.293,2.288,0.41,0.204,JADE,9,-0.273)
		g.panel(Vector3(s*4.179,9.525,-3.421),-Z,2.255,0.385,11,-0.27)
		for dz in [0.0,2.0,4.0,6.0]:
			g.b(s*3.149,11.567,front+0.883+dz,5.189,0.114,0.201,STEEL,6)
			g.b(s*3.149,11.507,front+0.883+dz,5.101,0.048,0.157,BULB,9,-2.206)
	for k in range(6):
		var x:float=(k-2.5)*1.189
		g.b(x,7.565,-6.802,0.259,1.071,1.416,0x869b9e,6,0.16)
		g.b(x,7.103,-6.802,0.298,0.148,1.438,FRAME,6)
		g.b(x,8.123,-6.802,0.269,0.081,1.419,INK,9)
		g.b(x,8.173,-7.173,0.193,0.043,0.267,0x38b28f,9,-1.41)
		g.b(x,7.88,-7.517,0.121,0.111,0.034,0x59f49a,9,-0.469)
		g.wall(x,7.573,-6.801,0.28,1.145,1.478)
	g.b(0,9.72,-6.845,3.568,0.734,0.17,BLACK,9,-0.31)
	g.panel(Vector3(0,9.726,-6.957),-Z,3.513,0.684,12,-0.36)
	for s in [-1.0,1.0]:
		g.b(s*1.517,10.861,-6.835,0.043,1.653,0.071,FRAME,6)
		g.b(s*1.152,8.285,-2.313,1.997,2.525,0.221,FRAME,6)
		for n in [-0.442,0.442]:
			g.b(s*1.152+n,8.215,-2.452,0.869,2.386,0.123,RAIL,6,-0.17)
	g.panel(Vector3(0,9.916,-2.434),-Z,3.68,0.69,43,-0.39)
	g.b(0,11.348,front-1.118,14.102,0.371,3.548,0x646f72,6,0.129)
	g.b(0,11.059,front-1.089,13.981,0.204,3.668,STEEL,6)
	for s in [-1.0,1.0]:
		g.b(s*3.371,10.941,front-1.683,6.482,0.066,0.149,BULB,9,-1.84)
		g.b(s*5.921,11.725,front-2.931,2.124,1.491,0.268,0x126c59,9,-0.39)
		g.panel(Vector3(s*5.921,11.719,front-3.073),-Z,2.026,0.691,44,-0.44)
	g.b(0,11.738,front-2.956,9.786,1.592,0.315,INK,9,-0.21)
	g.panel(Vector3(0,11.755,front-3.134),-Z,9.674,1.518,4+st,-0.416)
	g.b(0,12.611,front-2.953,14.311,0.133,0.436,0xdfddcf,9,0.474)
	if not st:
		g.panel(Vector3(6.44,8.93,-10.384),-Z,1.581,0.468,45,0.47)
	_hall_fittings(st)
	g.put(host,"EntranceConcourse",470.0)

func _ticket(x:float,z:float)->void:
	g.b(x,8.056,z,0.926,2.081,0.888,0xb6c1b9,6,-0.13)
	g.b(x,8.492,z-0.464,0.787,0.828,0.082,FRAME,9)
	g.b(x,8.513,z-0.517,0.616,0.419,0.052,0x77babd,9,-0.838)
	g.b(x-0.123,8.517,z-0.55,0.258,0.277,0.015,0xc2eee9,9,-1.22)
	for j in 4:
		g.b(x+0.145,8.634-j*0.074,z-0.55,0.173,0.033,0.017,0x1e7076,9,-0.654)
	g.b(x,7.921,z-0.517,0.855,0.174,0.244,0x364544,6)
	g.b(x+0.193,7.984,z-0.626,0.142,0.056,0.086,0xf0b555,9,-0.45)
	g.b(x,7.556,z-0.462,0.487,0.183,0.075,0x243432,9)

func _caps(st:int)->void:
	var arch:=0xe4bf9a if st==0 else 0xd6dfdc
	g.b(0,31.238,0,65.525,0.502,19.813,0xc9cabf,12,-0.144)
	if st==0:
		g.b(0,32.606,0,65.873,2.361,20.164,0xe8c7aa,2,0.135)
		g.b(0,33.862,0,66.258,0.221,20.439,0xb67451,9,0.115)
	else:
		# The second stop has a separate light aluminium barrel canopy.
		for j in range(18):
			var a:=float(j)/18.0*PI
			var b:=float(j+1)/18.0*PI
			var p:=Vector3(-33.7,31.34+sin(a)*3.31,cos(a)*10.75)
			var q:=Vector3(-33.7,31.34+sin(b)*3.31,cos(b)*10.75)
			g.q(p,p+X*67.4,q+X*67.4,q,0xdce1df if j<6 or j>11 else 0x90aeb5,6,0.18)
			for i in range(12):
				g.beam(p+X*(i*6.045),q+X*(i*6.045),0.181,0.251,0x687f83,6)
		for s in [-1.0,1.0]:
			g.b(s*32.806,32.278,0,0.401,2.664,12.02,0xd8e6e3,12,0.154)
			g.panel(Vector3(s*33.041,32.613,0),s*X,8.96,1.699,39,0.55)
	for s:float in [-1.0,1.0]:
		# Dark bevels at the track mouth make the two rail beams read as a void.
		g.b(s*32.809,31.254,0,0.688,0.935,20.527,arch,2,0.105)
		g.b(s*33.197,30.831,0,0.197,0.204,9.461,0x615c52,6)
		g.b(s*33.275,31.953,0,0.212,0.062,19.697,0xffdb91,9,1.48)
		g.b(s*32.761,23.965,0,0.935,0.456,20.134,0x93938a,1)
		for d in [-1.0,1.0]:
			g.b(s*32.833,27.584,d*4.382,0.749,7.053,0.633,arch,2,0.15)
			g.b(s*33.185,27.584,d*4.178,0.227,6.768,0.199,0x5c605e,6)
			g.b(s*32.812,25.44,d*7.241,0.608,2.764,5.196,arch,2,0.108)
			g.b(s*32.872,28.829,d*9.503,0.629,4.197,0.859,arch,2,0.15)
			g.pane(Vector3(s*32.607,28.919,d*6.918),4.802,4.226,0.336,0x5d8186,X)
			for k in 5:g.b(s*32.811,28.921,d*(4.645+k*1.114),0.189,4.263,0.072,STEEL,6)
			g.b(s*32.788,27.665,d*7.015,0.206,0.458,4.72,0x0f7054,9,0.32)
	for s:float in [-1.0,1.0]:
		g.b(0,31.134,s*10.175,66.225,0.722,0.402,arch,2,0.121)
		g.b(0,31.511,s*10.296,66.558,0.101,0.176,0xffdf9a,9,1.72)
		if not st:
			g.b(0,32.59,s*10.105,19.423,1.555,0.27,0x396d64,9,0.226)
			g.panel(Vector3(0,32.604,s*10.256),s*Z,8.831,1.323,38+st,0.846)
	g.put(host,"StationProngs")

func _high_exit(st:int)->void:
	var z:float=58.15-Track.DEPTHS[st]
	g.push(Vector3(0,53,z))
	g.b(0,1.995,-2.037,12.71,4.016,6.778,0x536262,6)
	g.wall(0,2.031,-2.065,12.711,4.101,6.87)
	g.b(0,3.97,0.103,14.66,0.35,11.093,STEEL,6)
	g.b(0,3.93,5.47,14.91,0.57,0.509,JADE,9,0.471)
	g.b(0,3.413,5.589,8.927,1.316,0.223,INK,9,-0.195)
	g.panel(Vector3(0,3.419,5.731),Z,8.74,1.177,4+st,-0.39)
	for s:float in [-1.0,1.0]:
		g.b(s*6.11,1.96,3.229,0.402,3.932,4.055,FRAME,6)
		g.b(s*5.878,1.95,3.203,0.064,3.501,3.66,0x759799,5,0.164)
		g.wall(s*6.085,1.916,3.1,0.533,3.953,4.207)
		g.b(s*4.028,1.698,1.453,3.967,3.397,0.214,0x66878a,5,0.184)
		g.b(s*0.928,1.334,1.499,1.782,2.696,0.196,RAIL,6,0.134)
		g.b(s*0.944,1.577,1.61,1.484,1.72,0.043,0x4c777b,5,0.118)
		g.b(s*3.177,3.716,3.379,5.342,0.129,0.198,BULB,9,-2.08)
	g.pop()
	g.put(host,"HillsideEntrance",514.0)

func _platform(st:int,j:int)->void:
	var s:=1.0 if j==0 else -1.0
	var outer:=s*9.76
	g.push(Vector3(0,27,0))
	g.b(0,-1.421,s*6.943,65.462,2.794,5.995,0xb4b6ae,1,0.135)
	g.b(0,-0.056,s*6.884,65.384,0.114,5.876,0xc9c8bd,7,-0.334)
	g.wall(0,-0.417,s*6.873,65.319,0.836,5.811)
	g.wall(0,1.631,s*4.067,65.371,3.286,0.143)
	g.wall(0,1.924,s*9.564,65.316,3.87,0.225)
	for end in [-1.0,1.0]:
		g.wall(end*32.367,1.946,s*6.829,0.313,3.942,5.661)
	g.b(0,1.237,s*9.833,65.372,0.522,0.182,0x1d8268,9,0.375)
	g.b(0,-0.956,s*9.998,65.586,1.858,0.212,0x417378,5,0.12)
	g.b(0,-2.366,s*9.982,65.55,0.894,0.173,0xc4c8b9,9,0.122)
	g.b(0,0.517,s*9.549,65.39,1.004,0.358,0xbdc8be,7,-0.268)
	g.b(0,1.053,s*9.489,65.479,0.137,0.577,0x7c8d86,6,-0.18)
	g.b(0,3.591,s*9.641,65.4,0.778,0.369,0xd4dfd9,9,-0.23)
	g.b(0,0.009,s*4.507,64.663,0.019,0.215,GOLD,9,-0.53)
	g.b(0,0.011,s*5.025,64.746,0.021,0.352,0xc5a251,9,-0.28)
	for d in [-0.094,0.0,0.094]:
		g.b(0,0.026,s*(5.025+d),64.75,0.022,0.042,0xe1c470,9,-0.38)
	for k in range(18):
		var x:float=(k-8.5)*3.608
		g.pane(Vector3(x,2.129,s*9.619),3.578,2.311,0.198,0x79969c)
		g.b(x-1.80,1.848,s*9.672,0.142,4.233,0.206,STEEL,6)
		g.b(x-1.80,-0.986,s*10.131,0.112,1.935,0.144,RAIL,6)
		g.b(x,2.757,s*9.618,3.61,0.091,0.18,RAIL,6)
		g.b(x,3.749,s*6.831,0.094,0.439,5.584,RAIL,6)
		if k%2==0:
			g.b(x-1.81,1.821,s*9.327,0.401,4.109,0.746,0xd3d1c7,7,-0.24)
			g.b(x-1.81,1.36,s*9.298,0.428,0.461,0.805,JADE,9,-0.26)
		if absf(x)>9.5:
			if k%3==0:
				g.b(x,1.914,s*8.929,1.351,2.001,0.136,FRAME,6)
				g.panel(Vector3(x,1.909,s*8.846),-s*Z,1.276,1.919,49+k%3,-0.626)
				g.panel(Vector3(x,1.909,s*9.013),s*Z,1.276,1.919,50,0.427)
			elif k%3==1:
				g.b(x,1.885,s*8.915,3.417,0.82,0.139,JADE,9,-0.21)
				g.panel(Vector3(x,1.885,s*8.809),-s*Z,3.376,0.759,38+st,-0.49)
	for z in [4.754,6.828,8.903]:
		g.b(0,3.601,s*z,65.069,0.208,0.32,0x84928c,6,-0.13)
		for k in range(11):
			g.b((k-5)*5.922,3.454,s*z,5.619,0.086,0.231,0xf3fffa,9,-1.947)
	for i in 3:
		var cx:=7.0*(i-1)
		_lift(cx,s,[8,10,9][i])
	for d:float in [-1.0,1.0]:
		_bench(d*21.75,s)
		var cx:=d*12.864
		g.b(cx,2.929,s*6.647,0.134,0.724,3.415,BLACK,9,-0.225)
		g.b(cx,3.339,s*6.647,0.099,0.148,3.641,JADE,9,-0.379)
		for f:float in [-1.0,1.0]:
			g.panel(Vector3(cx+f*0.085,2.925,s*6.647),f*X,3.335,0.653,7-j if j==st else 10,-0.509)
			g.b(cx,3.662,s*6.647+f*1.462,0.073,0.622,0.071,FRAME,6)
	g.pop()
	g.put(host,"PlatformGallery",720.0)
	_led(st,j,s)

func _lift(x:float,s:float,num:int)->void:
	var z:=s*LIFTS
	g.b(x,1.937,s*8.817,3.445,3.86,1.917,0x83918f,6,-0.175)
	g.wall(x,1.917,s*8.694,3.645,3.82,1.993)
	g.b(x,1.31,z,2.323,2.611,0.206,0x334545,6)
	for d:float in [-1.0,1.0]:
		var center:=x+d*0.489
		g.b(center,1.248,z-s*0.117,0.964,2.481,0.091,RAIL,16,-0.314)
		g.b(center,0.189,z-s*0.168,0.962,0.314,0.014,0x778688,16,-0.231)
		g.b(center,1.592,z-s*0.167,0.452,0.842,0.024,0x768583,16,-0.277)
		g.b(center,1.592,z-s*0.181,0.398,0.787,0.017,0x223435,6,-0.223)
		g.b(center,1.592,z-s*0.191,0.359,0.755,0.016,0x364d56,9,-0.244)
		g.b(center,1.236,z-s*0.201,0.358,0.023,0.014,0x62787d,16,-0.211)
		for i in 3:
			var h:=1.383+i*0.218
			g.beam(Vector3(center-0.16,h,z-s*0.205),Vector3(center+0.16,h+0.099,z-s*0.205),0.008,0.012,0x5b7279,16,-0.21)
		g.panel(Vector3(center,1.04,z-s*0.179),-s*Z,0.638,0.119,13,-0.51)
		g.b(x+d*0.034,1.25,z-s*0.173,0.023,2.461,0.019,0x667375,6,-0.221)
		g.b(x+d*1.063,1.29,z-s*0.129,0.129,2.559,0.118,0x757f7f,16,-0.288)
		g.b(x+d*1.064,1.828,z-s*0.196,0.043,1.358,0.018,0xa5edca,9,-1.19)
		for w in range(3):
			g.b(center,0.056,z-s*(0.259+0.081*w),0.938,0.012,0.036,0x6a7474,16,-0.187)
	g.panel(Vector3(x-1.41,1.714,z-s*0.083),-s*Z,0.423,0.081,44,-0.507)
	g.panel(Vector3(x-1.41,1.526,z-s*0.084),-s*Z,0.468,0.091,43,-0.512)
	g.b(x-1.41,1.217,z-s*0.071,0.232,0.358,0.046,0x3b4849,16,-0.209)
	g.b(x-1.41,1.224,z-s*0.101,0.187,0.167,0.034,0x983420,9,-0.26)
	g.b(x-1.41,1.223,z-s*0.123,0.048,0.106,0.014,0xf8ecdd,9,-0.46)
	g.b(x-1.41,1.224,z-s*0.124,0.111,0.048,0.012,0xf8ecdd,9,-0.46)
	g.b(x,2.983,z,3.538,0.798,0.295,INK,9,-0.187)
	g.panel(Vector3(x,2.983,z-s*0.173),-s*Z,3.465,0.726,num,-0.614)
	g.b(x+1.41,1.399,z-s*0.022,0.224,0.771,0.124,0x647171,16,-0.253)
	g.b(x+1.41,1.398,z-s*0.085,0.169,0.701,0.026,BLACK,6,-0.178)
	for d:float in [-1.0,1.0]:
		var pivot:=Vector3(x+1.41,1.299+d*0.107,z-s*0.103)
		g.rod(pivot,pivot-Z*s*0.02,0.058,RAIL,16,-0.356,10,0.053,true)
		var face:=pivot-Z*s*0.027
		for u:float in [-1.0,1.0]:
			g.beam(face+X*u*0.026-Y*d*0.012,face+Y*d*0.015,0.01,0.011,0xfff8cf,9,-0.92)
	var mark:=Vector3(x+1.41,1.604,z-s*0.113)
	var sign_dir:=-1.0 if num==8 else 1.0
	for u:float in [-1.0,1.0]:
		g.beam(mark+X*u*0.047-Y*sign_dir*0.009,mark+Y*sign_dir*0.043,0.016,0.014,0x87ffac,9,-1.625)
	g.beam(mark-Y*sign_dir*0.068,mark+Y*sign_dir*0.035,0.017,0.014,0x87ffac,9,-1.621)
	g.b(x,0.039,s*7.396,2.016,0.046,0.446,0x97a3a5,6,-0.129)

func _bench(x:float,s:float)->void:
	g.b(x,0.248,s*8.408,3.889,0.222,0.392,STEEL,6)
	for d in [-1.0,1.0]:
		g.b(x+d*1.432,0.142,s*8.396,0.085,0.282,0.554,FRAME,6)
	for i in 6:
		var px:=x+(i-2.5)*0.636
		g.b(px,0.454,s*8.351,0.601,0.109,0.533,0xb8c8c3,6,-0.253)
		g.b(px,0.693,s*8.597,0.601,0.492,0.083,0xb8c8c3,6,-0.234,Basis(X,0.084*s))
	g.wall(x,0.473,s*8.461,3.942,0.955,0.717)

func _led(st:int,j:int,s:float)->void:
	var signs:Array=[]
	for x in [-20.914,20.914]:
		var pos:=Vector3(x,29.938,s*4.706)
		g.b(pos.x,pos.y,pos.z,3.476,0.544,0.166,BLACK,9,-0.142)
		for f in [-1.0,1.0]:
			g.b(pos.x+f*1.39,30.534,pos.z,0.051,0.789,0.048,FRAME,6)
		if font==null: continue
		var label:=Label3D.new()
		label.name="TrainETA"
		label.font=font
		label.font_size=80
		label.pixel_size=0.00372
		label.outline_size=0
		label.double_sided=false
		label.visibility_range_end=54.0
		label.modulate=Color("ffb553")
		label.text="列车即将到达"
		label.position=g.xf*(pos+Z*s*0.106)
		label.rotation.y=PI if s<0 else 0.0
		host.add_child(label)
		signs.append(label)
	display.append(signs)
	g.put(host,"PlatformDisplays",172.0,false)

func _screen_doors(j:int)->void:
	var s:=1.0 if j==0 else -1.0
	var z:=s*EDGE
	g.push(Vector3(0,FLOOR,z))
	var starts:Array[float]=[]
	for i in range(4):
		var x:float=(i-1.5)*Train.GAP
		for d in Train.DOORS:starts.append(x+d)
	var left:=-32.426
	for k in starts.size()+1:
		var right:float=starts[k]-0.763 if k<starts.size() else 32.426
		var cx:=(left+right)*0.5
		var width:=right-left
		g.b(cx,0.229,0,width,0.433,0.14,0xb5c1bb,6,-0.187)
		g.b(cx,1.465,0,width,0.139,0.149,FRAME,6,-0.231)
		g.b(cx,0.74,0,width,0.081,0.118,JADE,9,-0.385)
		g.pane(Vector3(cx,0.919,0),width,0.992,0.264,0x759da2)
		g.b(cx,0.907,0,0.074,1.039,0.115,STEEL,6)
		for x in [left+0.054,right-0.054]:
			g.b(x,0.732,0,0.116,1.521,0.17,0x5a696b,6)
			g.b(x,1.531,0,0.107,0.077,0.131,0xf5ba4a,9,-1.09)
		left=right+1.526
	for x in starts:
		g.panel(Vector3(x,0.034,s*1.542),Y,1.569,0.271,40,-0.43,-s*Z)
		for d in [-1.0,1.0]:
			g.b(x+d*0.807,0.017,s*0.638,0.066,0.021,1.122,GOLD,9,-0.397)
	g.put(host,"PlatformBarriers",415.0)
	var parts:=[]
	for d in [-1.0,1.0]:
		for x in starts:
			var cx:float=x+d*0.381
			g.b(cx,0.101,s*0.127,0.751,0.189,0.057,0x91a7a3,6,-0.16)
			g.b(cx,1.413,s*0.127,0.751,0.124,0.067,0x43595b,6,-0.22)
			g.b(cx-d*0.346,0.758,s*0.127,0.055,1.324,0.061,0x26393b,6)
			g.pane(Vector3(cx,0.787,s*0.122),0.733,1.167,0.189)
			g.panel(Vector3(cx,1.215,s*0.144),s*Z,0.576,0.11,13,-0.28)
		parts.append(g.put(host,"RetractingBarrier",282.0,false))
	screens.append(parts)
	g.pop()

func _hall_fittings(st:int)->void:
	# Tactile path, suspended soffit, directional inlay and instrumented fare gates.
	for j in range(20):
		var x:=(j-9.5)*0.616
		g.b(x,11.627,-5.984,0.032,0.069,7.401,0x747d77,6,-0.129)
	for s:float in [-1.0,1.0]:
		g.b(s*6.142,7.176,-5.97,0.265,0.227,7.71,0x4c5150,7,-0.137)
		g.b(s*6.125,10.913,-5.97,0.291,0.161,7.71,0x99a19a,6,-0.163)
		g.b(s*6.116,11.14,-5.97,0.239,0.127,7.71,BULB,9,-1.47)
		for j in range(3):
			var z:=-8.546+j*2.208
			g.b(s*6.135,8.969,z,0.199,1.871,1.411,FRAME,6,-0.325)
			g.panel(Vector3(s*6.029,8.973,z),-s*X,1.198,1.761,49+(j+st)%3,-0.47)
		for x in [0.0,0.072,0.144,0.216]:
			g.b(s*(1.08+x),7.038,-8.847,0.041,0.012,3.323,0xcfad49,9,-0.437)
		for j in range(4):
			g.b(s*2.158,7.041,-5.327+j*0.074,3.349,0.019,0.039,0xcfad49,9,-0.431)
		g.b(s*2.923,9.08,-2.379,0.126,3.879,0.243,0x8c9892,6)
		g.b(s*1.146,9.39,-2.536,0.506,0.193,0.098,INK,9,-0.189)
		g.b(s*1.146,9.39,-2.599,0.268,0.067,0.041,0xff9642,9,-1.486)
		g.b(s*2.548,8.256,-2.271,0.152,0.628,0.097,FRAME,6)
		for j in [0.0,0.15]:g.b(s*2.548,8.391-j,-2.337,0.081,0.086,0.035,BULB,9,-0.864)
		g.b(s*1.144,8.191,-2.528,0.025,2.348,0.026,0x394444,6)
		g.b(s*1.144,7.061,-2.664,2.19,0.069,0.389,0x909c96,6,-0.338)
		g.b(s*1.142,7.104,-2.749,2.156,0.018,0.069,0xe3b44c,9,-0.496)
		# A bank of notices and a fire equipment case beneath the exit signs.
		g.b(s*5.774,7.565,-4.006,0.714,1.101,0.452,0x9a261d,9,-0.422)
		g.b(s*5.774,7.686,-4.24,0.571,0.574,0.039,0x362827,9,-0.196)
		for side in [-1.0,1.0]:
			g.b(s*5.774+side*0.107,7.663,-4.271,0.144,0.467,0.034,0xb92619,9,-0.381)
			g.b(s*5.774+side*0.107,7.749,-4.293,0.131,0.128,0.016,IVORY,9,-0.382)
		g.wall(s*5.774,7.555,-4.006,0.756,1.127,0.521)
		g.b(s*4.801,10.556,-8.37,2.086,0.399,0.139,JADE,9,-0.313)
		g.panel(Vector3(s*4.801,10.556,-8.457),-Z,1.997,0.361,44,-0.59)
		for dx in [-0.796,0.796]:
			g.b(s*4.801+dx,11.19,-8.372,0.039,0.941,0.054,FRAME,6)
		# Slim overhead security cameras.
		g.rod(Vector3(s*3.753,10.952,-5.291),Vector3(s*3.753,11.559,-5.291),0.047,FRAME,6)
		g.b(s*3.753,10.937,-5.413,0.23,0.177,0.416,IVORY,9,-0.125,Basis(X,-0.218))
		g.b(s*3.753,10.893,-5.636,0.166,0.117,0.054,INK,9,-0.157)
	for k in range(6):
		var x:float=(k-2.5)*1.189
		g.b(x,7.057,-6.801,0.407,0.046,1.52,0x565f5a,6)
		g.b(x,7.542,-7.523,0.17,0.28,0.038,0x2b3d3a,9,-0.25)
		g.b(x,7.882,-7.534,0.182,0.175,0.027,BLACK,6,-0.122)
		g.b(x,7.867,-7.558,0.023,0.127,0.015,0x79ffba,9,-1.783)
		for d in [-1.0,1.0]:
			g.beam(Vector3(x,7.947,-7.564),Vector3(x+d*0.058,7.879,-7.564),0.018,0.021,0x59f58a,9,-1.892)
			g.b(x+d*0.136,7.562,-6.798,0.033,0.781,0.054,FRAME,6)
			g.b(x+d*0.137,7.956,-6.802,0.029,0.028,1.364,0xf2ce78,9,-0.542)
		g.b(x,8.178,-6.623,0.198,0.056,0.234,FRAME,9,-0.216)
		g.b(x,8.214,-6.623,0.151,0.019,0.172,0x46c085,9,-0.842)
		g.b(x,8.191,-7.169,0.167,0.039,0.204,0x274742,9,-0.381)
		g.rod(Vector3(x,8.211,-7.179),Vector3(x,8.218,-7.179),0.058,0x80f0ca,9,-1.17,10,0.058,true)
		if k<5:
			g.pane(Vector3(x+0.304,7.679,-6.743),0.298,0.591,0.374,0x619d9b)
			g.pane(Vector3(x+0.877,7.679,-6.743),0.298,0.591,0.374,0x619d9b)
			for d in [-1.0,1.0]:
				g.beam(Vector3(x+0.597,7.046,-8.218),Vector3(x+0.597+d*0.134,7.046,-8.409),0.059,0.012,0x188467,9,-0.48)
			g.b(x+0.597,7.046,-8.466,0.062,0.014,0.428,0x188467,9,-0.48)
	# X-ray baggage belt and rubber curtains on one side. The opposite side
	# is a staffed information counter with a display, glass and queue rails.
	g.b(-4.643,7.492,-6.715,1.278,0.933,2.887,0x61767c,6,-0.246)
	g.b(-4.643,7.978,-6.715,1.446,0.105,3.125,0x39433e,6,-0.175)
	g.b(-4.643,8.421,-6.722,1.518,1.131,1.425,0xc0c9c5,9,-0.251)
	g.b(-4.643,8.401,-7.458,1.167,0.802,0.114,BLACK,9,-0.163)
	for n in range(9):
		g.b(-5.113+n*0.118,8.4,-7.529,0.103,0.708,0.021,0x283333,9,-0.19)
		g.rod(Vector3(-5.229,8.095,-7.513-n*0.079),Vector3(-4.067,8.095,-7.513-n*0.079),0.035,RAIL,6,-0.142,6)
	g.b(-4.643,8.877,-7.459,1.344,0.096,0.065,0xeac658,9,-0.411)
	g.b(-4.643,7.662,-8.197,1.135,0.217,0.101,0x264444,9,-0.153)
	g.wall(-4.642,7.88,-6.797,1.495,1.741,3.078)
	g.b(4.681,7.573,-6.848,2.097,1.115,1.322,0xe2e4d9,9,-0.238)
	g.b(4.681,8.157,-6.848,2.226,0.172,1.438,0x718984,7,-0.324)
	g.b(4.681,7.631,-7.533,1.93,0.428,0.077,JADE,9,-0.227)
	g.panel(Vector3(4.681,7.632,-7.585),-Z,1.892,0.386,41,-0.362)
	g.pane(Vector3(4.686,8.746,-7.104),2.12,1.063,0.353,0x77a6a4)
	g.b(4.328,8.481,-6.926,0.588,0.379,0.073,BLACK,9,-0.138)
	g.b(4.328,8.339,-6.892,0.085,0.229,0.114,FRAME,6)
	g.wall(4.681,7.802,-6.848,2.155,1.679,1.401)
