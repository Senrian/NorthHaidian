extends RefCounted
## Façades, window bays, service balconies, shopfronts and restaurant fittings.
const Kit=preload("res://scripts/transit_mesh.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const IRON:=0x526369
const INK:=0x21363e
const CLOUD:=0xe0dfce
const CERAMIC:=0xe9d2ba
const PEACH:=0xe39973
const ORANGE:=0xc47857
const DRAIN:=0xcbcbc1
const JADE:=0x02755a
const AMBER:=0xffcf78
const LAMP:=0xffe7ab
const WOOD:=0x895537
const TAN:=0xca9862
const DUSK:=0x352820
const STEEL:=0xa9b7b6
const GLAZING:=[0x41545d,0x516574,0x526670,0x354558,0x52615e,0x688089,0x3c525c,0x35525b,0x526a71]
const DRAPE:=[0xd9c4ad,0x93867b,0x8e9696,0xc1b8bd,0x96988a,0xa8a7a0]
const LINEN:=[0x304764,0xd1cac6,0xb75e52,0x6b9498,0xe5d8b2,0xcacebf,0x465664]
const BRANDS:=[0xad3f26,0x264f64,0x563a2b,0xb44829,0x324244,0xc68856,0x98332a,0x257663,0x82594a,0xd9cbb2,0x803924,0x304f65,0x175347,0xc88743,0x397253,0x913020]

var g:Kit
var host:Node3D
var rng:=RandomNumberGenerator.new()
func _init(parent:Node3D,builder:Kit)->void:
	g=builder
	host=parent
	rng.seed=391998

func _random(items:Array)->int:
	return items[rng.randi_range(0,items.size()-1)]

func _power()->float:
	if rng.randf()<0.39:return 0.0
	return rng.randf_range(0.14,0.62) if rng.randf()<0.85 else rng.randf_range(0.7,0.835)

func _window(x:float,y:float,z:float,w:float,h:float,full:bool,curtain:bool=false)->void:
	var ke:=_power()
	g.b(x,y,z-0.024,w+0.157,h+0.144,0.124,0x646e6b,6)
	g.b(x,y,z-0.094,w,h,0.021,_random(GLAZING),5,ke)
	g.b(x,y,z-0.14,0.056,h,0.065,STEEL,6,0.084)
	if full:
		g.b(x,y+h*0.237,z-0.143,w,0.058,0.069,STEEL,6)
		if w>1.98:
			for m in [-1.0,1.0]:g.b(x+m*0.271*w,y-h*0.128,z-0.154,0.047,h*0.745,0.052,STEEL,6)
		g.b(x,y-h*0.5-0.092,z-0.178,w+0.325,0.09,0.364,0xc7beb0,1,0.091)
		if curtain:
			var s:=1 if rng.randf()>0.5 else -1
			g.b(x+s*w*0.389,y-h*0.132,z-0.128,w*rng.randf_range(0.16,0.21),h*0.703,0.028,_random(DRAPE),9,ke*0.61)
			for j in 3:
				g.b(x+s*w*(0.319+0.052*j),y-h*0.132,z-0.147,w*0.014,h*0.693,0.021,0x867e72,9,ke*0.25)

func _air(x:float,y:float,z:float,full:=true)->void:
	g.b(x,y,z-0.214,0.941,0.578,0.388,0xd4d4c7,9,0.075)
	g.b(x,y-0.317,z-0.197,1.049,0.071,0.485,0x89918c,6)
	g.b(x+0.327,y,z-0.419,0.158,0.477,0.034,0xb4b8ad,6,0.073)
	g.b(x+0.324,y+0.195,z-0.442,0.154,0.039,0.022,0x45566c,9,0.069)
	var c:=Vector3(x-0.096,y,z-0.414)
	g.rod(c,c-Z*0.03,0.238,0x525e5e,0,0.078,12,0.238,true)
	if not full:return
	g.rod(c-Z*0.027,c-Z*0.05,0.061,STEEL,6,0,8,0.061,true)
	for j in 5:
		var a:=j*TAU/5.0
		g.beam(c-Z*0.041,c+Vector3(cos(a)*0.216,sin(a)*0.216,-0.045),0.023,0.017,STEEL,6)
	for j in [-1.0,1.0]:
		g.beam(Vector3(x+j*0.326,y-0.348,z-0.379),Vector3(x+j*0.326,y-0.563,z-0.011),0.048,0.065,IRON,6)

func _balcony(x:float,y:float,z:float,w:float)->void:
	g.push(Vector3(x,y,z))
	g.b(0,0.062,-0.576,w,0.181,1.274,0xdecbb7,2,0.107)
	g.b(0,0.314,-1.143,w,0.423,0.158,0xdda17c,2,0.15)
	g.b(0,0.538,-1.138,w,0.052,0.202,0xe0d2bb,9,0.117)
	g.b(0,1.095,-1.141,w,0.069,0.076,IRON,6)
	for side:float in [-1.0,1.0]:
		g.b(side*(w*0.5-0.08),1.534,-0.556,0.159,3.068,1.115,0xe2bf9f,2,0.15)
		g.b(side*(w*0.5-0.188),0.841,-1.146,0.042,0.641,0.044,STEEL,6)
	g.pane(Vector3(0,0.795,-1.151),w-0.251,0.538,0.354,0x75a3a0)
	for j in 3:g.b((j-1)*w*0.233,0.826,-1.141,0.036,0.585,0.046,STEEL,6)
	_window(0,1.492,0,w-0.518,2.44,true,true)
	if rng.randf()<0.43:
		g.rod(Vector3(-w*0.5+0.066,2.474,-0.876),Vector3(w*0.5-0.066,2.474,-0.876),0.019,STEEL)
		for j in range(rng.randi_range(1,4)):
			var xx:float=-w*0.335+0.536*j
			var c:=_random(LINEN)
			g.beam(Vector3(xx,2.473,-0.876),Vector3(xx,2.311,-0.876),0.016,0.019,IRON,6)
			g.b(xx,2.052,-0.876,0.396,rng.randf_range(0.563,0.742),0.045,c,12,0.081,Basis(Z,rng.randf_range(-0.09,0.09)))
			if j%2==0:g.b(xx,2.193,-0.876,0.505,0.166,0.04,c,12,0.073)
	if rng.randf()<0.48:
		_plant(w*0.312,0.539,-1.14,0.176)
	g.pop()

func _plant(x:float,y:float,z:float,r:float)->void:
	var origin:=Vector3(x,y,z)
	g.rod(origin,origin+Y*r*1.289,r*0.72,0xa45737,12,0.116,8,r,true)
	g.rod(origin+Y*r*1.134,origin+Y*r*1.316,r*1.075,0xb86b49,12,0.137,8,r*1.1)
	for j in 7:
		var a:=float(j)*TAU/7.0
		var tip:=origin+Vector3(cos(a)*r*1.447,r*rng.randf_range(2.201,3.22),sin(a)*r*1.447)
		var lateral:=Vector3(-sin(a),0,cos(a))*r*0.41
		var mid:=origin.lerp(tip,0.784)+Y*r*0.48
		g.q(origin+Y*r*1.139,mid+lateral,tip,mid-lateral,_random([0x496639,0x65793b,0x596b3b,0x42522d]),0,0.21)

func landmark()->void:
	g.push(Vector3(-1280.0,33.97,18.5))
	var step:=3.137
	var height:=11.0*step
	# Peach ceramic end walls, bands of bay windows and recessed pale balconies.
	g.b(0,height*0.5,0,64.783,height,18.96,0xe4b795,2,0.106)
	for side:float in [-1.0,1.0]:
		g.push(Vector3(0,0,side*9.486),0.0 if side<0 else PI)
		for i in 16:
			var cx:float=(i-7.5)*4.003
			var bay:=i%4==1 or i%4==2
			var orange:=i%4==0 or i%4==3
			g.b(cx,height*0.5,-0.19,3.982,height,0.427,0xd68962 if orange else 0xe4cfaf,2,0.112)
			if bay:
				g.b(cx,height*0.5,-0.596,3.527,height,0.518,0xecddbf,2,0.118)
			if i%2==0:
				g.rod(Vector3(cx-1.83,0,-0.602),Vector3(cx-1.83,height+0.28,-0.602),0.057,DRAIN,9,0.115)
			for k in 11:
				var y:=k*step
				if orange and i%3!=0 and side<0:
					_balcony(cx,y,-0.406,3.64)
				else:
					var f:=-0.851 if bay else -0.413
					_window(cx+(-0.151 if bay else 0.214),y+1.525,f,2.581 if bay else 1.944,1.835,side<0 or k%2==0,rng.randf()<0.61)
					g.b(cx,y+2.893,f-0.038,3.952,0.117,0.162,0xf0dbc2,2,0.129)
					if (i+k)%3!=0 and side<0:
						_air(cx+(1.269 if bay else -1.354),y+0.392,f-0.372 if bay else f,k<4)
		for i in range(5):
			var x:float=(i-2)*16.0
			g.b(x,height*0.5,-0.929,0.312,height+0.615,0.238,0xd29573,2,0.173)
			g.b(x,height*0.5,-1.071,0.062,height+0.115,0.046,0xffc481,9,1.235)
		g.b(0,height+0.084,-0.314,65.269,0.344,2.267,CERAMIC,2,0.16)
		g.b(0,height+0.305,-0.263,65.607,0.159,2.579,ORANGE,2,0.169)
		g.pop()
		g.put(host,"LizibaHomes")
	for side:float in [-1.0,1.0]:
		g.push(Vector3(side*32.397,0,0),-side*PI*0.5)
		g.b(0,height*0.5,-0.136,18.928,height,0.318,0xdd8e5e,2,0.115)
		for s:float in [-1.0,1.0]:
			g.b(s*7.573,height*0.5,-0.392,3.548,height,0.391,0xe5b290,2,0.152)
			g.b(s*5.623,height*0.5,-0.339,0.278,height,0.276,0xefdbbb,2,0.108)
			g.rod(Vector3(s*9.194,0,-0.743),Vector3(s*9.194,height+0.544,-0.743),0.081,0xdeb498,9,0.15)
			g.b(s*9.416,height*0.5,-0.707,0.083,height,0.086,0xffd592,9,1.473)
			for k in range(11):
				var y:=k*step
				_window(s*7.66,y+1.569,-0.601,1.62,1.768,true,k%3==0)
				if rng.randf()<0.69:_air(s*6.669,y+0.384,-0.767,k<6)
				if k>2 and k<10:
					_window(s*3.971,y+1.665,-0.291,0.839,1.562,true)
		g.b(0,height+0.175,-0.441,20.737,0.452,1.319,CERAMIC,2,0.142)
		g.b(0,height-0.214,-0.834,20.53,0.076,0.182,0xffdc9f,9,1.467)
		# Station letters over the bore, with raised, enamelled CRT badge.
		_staircore(side,height,step)
		g.panel(Vector3(0,3.596,-0.456),-Z,12.127,3.873,0,1.215)
		g.panel(Vector3(0,1.017,-0.454),-Z,10.757,1.619,2,1.119)
		g.panel(Vector3(0,5.833,-0.479),-Z,9.261,0.891,20,0.832)
		for s in [-1.0,1.0]:
			g.b(s*4.211,5.497,-0.368,1.552,0.076,0.083,0x185d47,9,0.796)
		g.pop()
	for i in 4:
		var x:float=(i-1.5)*15.97
		g.b(x,height+1.319,1.116,8.357,2.684,6.146,0xe9be97,2,0.125)
		g.b(x,height+2.753,1.116,9.22,0.278,6.964,0x9e826c,1)
		g.b(x,height+2.557,-2.267,8.981,0.077,0.178,0xffd38d,9,1.225)
		for s in [-1.0,1.0]:
			g.b(x+s*2.139,height+1.312,-1.979,2.466,1.265,0.171,0x4f5856,6)
			g.rod(Vector3(x+s*2.14,height+2.753,1.166),Vector3(x+s*2.14,height+5.876,1.166),0.049,IRON,6)
		g.b(x,height+0.172,0,15.981,0.358,18.951,0x8f9689,1)
	g.put(host,"LizibaCrown")
	g.pop()

func apartment(at:Vector3,width:float,depth:float,levels:int,finish:int,trim:int,angle:=0.0)->void:
	g.push(at,angle)
	var ht:=levels*3.05
	var bays:=maxi(3,roundi(width/3.741))
	var bw:=width/bays
	g.b(0,ht*0.5,0,width,ht,depth,finish,12,0.085)
	for s:float in [-1.0,1.0]:
		g.push(Vector3(0,0,depth*0.5*s),0.0 if s<0 else PI)
		for j in bays:
			var x:float=(j-(bays-1)*0.5)*bw
			var ledge:=j%3==0
			var z:=-0.648 if ledge else -0.032
			if ledge:g.b(x,ht*0.5,-0.299,bw*0.907,ht,0.651,trim,2,0.122)
			for i in levels:
				var y:=i*3.05
				if s>0 and i%2!=0 and levels>8:continue
				_window(x,y+1.566,z,bw*0.594,1.604,i<5 and s<0,i<3)
				if s<0 and (i+j)%4==0:
					g.b(x,y+2.634,z-0.311,bw*0.712,0.111,0.753,trim,1,0.084)
					for t in range(4):
						g.b(x,y+0.735+0.168*t,z-0.579,bw*0.654,0.039,0.042,IRON,6)
				if i<7 and (j+i)%4==0 and s<0:_air(x+bw*0.274,y+0.421,z-0.229,false)
			if j%3==1:g.b(x-bw*0.42,ht*0.5,-0.129,0.103,ht,0.168,DRAIN,9)
		for i in range(0,levels,3):
			g.b(0,i*3.05+0.081,-0.257,width+0.124,0.241,0.785,trim,1,0.133)
		g.pop()
		g.push(Vector3(width*0.5*s,0,0),-PI*0.5*s)
		for j in range(2):
			for i in levels:
				_window((j-0.5)*depth*0.527,i*3.05+1.54,-0.011,1.452,1.587,false)
		g.b(0,ht*0.5,-0.051,depth*0.185,ht,0.159,trim,2,0.09)
		g.pop()
	g.b(0,ht+0.153,0,width+1.218,0.409,depth+1.793,0xd9c4a9,1,0.112)
	g.b(0,ht+0.358,-depth*0.5-0.83,width+1.046,0.081,0.112,0xffdeae,9,1.029)
	g.b(-width*0.223,ht+1.463,0,width*0.363,2.331,depth*0.466,trim,12,0.079)
	g.b(-width*0.223,ht+2.716,0,width*0.383,0.234,depth*0.507,0x78796b,1)
	for j in range(3):
		g.rod(Vector3(width*0.23,ht+0.241,(j-1)*2.824),Vector3(width*0.23,ht+1.935,(j-1)*2.824),1.091,0x858d89,6,0.0,12,1.091,true)
	_roof_terrace(width,ht,depth)
	g.put(host,"TerraceHouses",925.0)
	g.pop()

func shops(a:float,b:float,z:float,names:Array,terrace:=false,stalls:=false)->void:
	var w:=(b-a)/float(names.size())
	for i in names.size():
		var x:=a+(i+0.5)*w
		g.push(Vector3(x,7,z))
		var no:int=names[i]
		var c:int=BRANDS[(no+10)%16]
		var trim:=0x2b3530 if i%2==0 else 0x50453b
		# Recessed doors and paired display windows, stock on shelves behind glass.
		g.b(0,1.483,-0.074,w-0.076,2.964,0.191,0x312e26,11,-0.184)
		g.b(0,3.502,-0.233,w-0.09,1.108,0.526,c,9,-0.147)
		g.b(0,4.226,-0.268,w,0.239,0.795,trim,6,0.17)
		g.b(0,4.061,-0.615,w-0.191,0.064,0.148,0xffdb95,9,1.673)
		g.panel(Vector3(0,3.509,-0.519),-Z,w-0.277,1.01,no,0.752)
		for s:float in [-1.0,1.0]:
			g.b(s*(w*0.5-0.169),2.06,-0.431,0.309,4.121,0.826,trim,1,0.113)
			g.b(s*0.949,1.411,-0.712,0.121,2.807,0.176,0x1f2e2e,6)
			g.b(s*0.528,1.363,-0.368,0.835,2.615,0.129,0x475b5b,5,0.156)
			g.b(s*0.089,1.399,-0.524,0.033,0.616,0.051,STEEL,6)
			var cx:float=s*(w*0.25+0.328)
			var width:=w*0.5-1.374
			g.b(cx,0.421,-0.556,width,0.826,0.801,0x8c5840,11,0.205)
			g.b(cx,0.869,-0.561,width+0.079,0.107,0.962,0xcdb28b,11,-0.178)
			g.b(cx,2.781,-0.481,width,0.101,0.741,0xceb989,11,-0.167)
			g.b(cx,2.715,-0.479,width*0.916,0.059,0.104,LAMP,9,-2.019)
			g.b(cx,1.807,-0.836,0.056,1.81,0.076,trim,6)
			g.pane(Vector3(cx,1.793,-0.874),width,1.825,0.231,0x899e9a)
			for row in 2:
				var y:=1.002+row*0.843
				g.b(cx,y,-0.499,width,0.046,0.622,TAN,11,-0.277)
				for item in range(6):
					var x0:float=cx+(item-2.5)*width*0.139
					var h:=rng.randf_range(0.16,0.452)
					var ww:=width*rng.randf_range(0.054,0.104)
					var col:=_random([0xb15937,0xb6984e,0xc4bbb0,0xa6382c,0x977346,0x617874,0x7a9069,0xd0b49e])
					g.b(x0,y+h*0.5,-0.492,ww,h,0.204,col,9,-0.386)
					g.b(x0,y+h*0.55,-0.604,ww*0.855,h*0.215,0.019,0xf1e0c6,9,-0.337)
			if terrace and i%2==0:_lantern(s*(w*0.5-0.688),2.48,-1.368)
		g.wall(0,1.399,-0.473,w,2.798,0.939)
		g.b(0,2.915,-0.703,w-0.078,0.172,0.65,trim,6)
		if terrace:
			var rot:=Basis(X,-0.266)
			for j in range(11):
				var f:=c if j%2==0 or i%2==0 else 0xefddba
				g.b((j-5)*(w-0.24)/11,2.873,-1.159,(w-0.24)/11.0,0.061,1.411,f,12,0.242,rot)
				g.b((j-5)*(w-0.24)/11,2.626,-1.842,(w-0.24)/11.0,0.202,0.066,f,12,0.259)
		g.panel(Vector3(w*0.5-0.828,1.701,-0.902),-Z,0.713,1.103,52 if (i+1)%3 else 50,-0.296)
		if stalls and i%2==0:
			_table(-w*0.228,0,-2.144)
			_plant(w*0.322,0,-1.623,0.359)
		g.pop()
	g.put(host,"StreetShopWindows",442.0)

func _table(x:float,y:float,z:float)->void:
	g.push(Vector3(x,y,z))
	g.b(0,0.746,0,1.148,0.083,0.679,TAN,11,0.176)
	for k in [-1.0,1.0]:
		for j in [-1.0,1.0]:
			g.b(k*0.419,0.351,j*0.26,0.082,0.709,0.083,WOOD,11)
		g.b(k*0.874,0.361,0,0.399,0.092,0.402,0xa33926,9,0.176)
		g.b(k*0.874,0.189,0,0.289,0.372,0.299,0x8b3021,9,0.183)
		g.rod(Vector3(k*0.3,0.784,0),Vector3(k*0.3,0.919,0),0.065,0xeee2c8,9,0.21,10,0.124,true)
		g.rod(Vector3(k*0.3,0.92,0),Vector3(k*0.3,0.928,0),0.108,0x863822,9,0.225,10,0.108,true)
	g.b(0.0,0.879,0.173,0.158,0.187,0.121,0x6a472e,11)
	for j in range(5):
		g.rod(Vector3(-0.06+0.028*j,0.966,0.172),Vector3(-0.056+0.031*j,1.092+rng.randf_range(-0.031,0.023),0.17),0.008,TAN,11,0.15,4)
	g.wall(0,0.388,0,2.19,0.797,0.738)
	g.pop()

func _lantern(x:float,y:float,z:float)->void:
	var p:=Vector3(x,y,z)
	g.rod(p+Y*0.123,p+Y*0.472,0.013,IRON,6)
	var points:=[[-0.257,0.127],[-0.167,0.212],[0,0.246],[0.167,0.212],[0.257,0.127]]
	for j in 4:
		g.rod(p+Y*points[j][0],p+Y*points[j+1][0],points[j][1],0xdb3019,9,-0.965,12,points[j+1][1])
	for side in [-1.0,1.0]:
		g.rod(p+Y*(side*0.259-0.031),p+Y*(side*0.259+0.031),0.117,0xe6a743,6,0.87,10,0.113,true)
	g.rod(p-Y*0.282,p-Y*0.472,0.031,0xad261d,9,0.645,8,0.046)

func _staircore(side:float,height:float,step:float)->void:
	# The vertical stair lightwell and paired concrete sunbreakers stand proud
	# of the tiled gable. Round service pipes and hanging baskets break the grid.
	var base:=9.097
	var hh:=height-base
	g.b(0,base+hh*0.5,-0.519,5.398,hh,0.478,0xd78660,2,0.128)
	for s:float in [-1.0,1.0]:
		g.b(s*2.443,base+hh*0.5,-0.902,0.354,hh,0.579,0xf3d2ac,2,0.109)
		g.b(s*2.798,base+hh*0.5,-0.823,0.169,hh,0.218,0xb77653,9,0.085)
		g.rod(Vector3(s*2.934,base+0.31,-0.526),Vector3(s*2.934,height,-0.526),0.079,0xf1c9a1,9,0.154)
		for j in range(3,11):
			var y:=j*step
			g.b(s*2.968,y+0.302,-0.526,0.224,0.119,0.282,0x936749,6)
			if (s>0 and j%2==0) or (s<0 and j%3==1):
				_air(s*3.977,y+0.477,-0.658,j==4)
			for h in [1.045,1.332,1.618]:
				g.b(s*3.969,y+h,-0.738,1.121,0.036,0.043,0x394546,6)
			for f in [-0.487,0.487]:
				g.b(s*3.969+f,y+1.326,-0.709,0.043,0.827,0.045,IRON,6)
	for k in range(3,11):
		var y:=k*step
		g.b(0,y+0.245,-0.987,4.618,0.622,0.425,0xeac5a0,2,0.111)
		g.b(0,y+0.655,-1.045,4.741,0.183,0.541,0x976143,2,0.127)
		g.b(0,y+1.831,-0.836,4.479,2.316,0.241,0x394e4f,5,_power())
		for post in range(7):
			g.b((post-3)*0.723,y+1.842,-1.018,0.069,2.274,0.119,0xe8d5af,9,0.13)
		g.b(0,y+2.36,-1.008,4.421,0.081,0.093,CLOUD,6)
		for j in range(4):
			g.b(0,y+0.806+j*0.167,-1.203,4.363,0.041,0.045,0x3b524c,6)
		if k%3==1:
			for n in range(4):_plant(rng.randf_range(-1.64,1.617),y+0.724,-1.069,rng.randf_range(0.128,0.206))
	for s:float in [-1.0,1.0]:
		for k in range(11):
			var y:=k*step
			if k%3!=2:
				g.b(s*7.638,y+2.668,-0.997,2.407,0.142,0.911,0xc77e54,1,0.123)
			if k%4==2:
				g.b(s*7.744,y+0.703,-0.992,2.084,0.193,0.665,0xac6841,2)
				for j in range(3):_plant(s*7.744+(j-1)*0.596,y+0.807,-1.012,0.153)
	g.b(0,base,-0.815,6.347,0.352,1.052,0xc17956,2,0.156)
	g.b(0,height+0.793,-0.718,5.668,1.443,0.651,0xc57b58,2,0.145)
	g.b(0,height+1.581,-0.679,6.62,0.279,1.483,0xf1d3aa,2,0.136)
	# A simple, original double-rail badge faces both approaches.
	g.rod(Vector3(0,7.264,-0.436),Vector3(0,7.264,-0.559),1.031,0x007d5c,9,0.58,24,1.031,true)
	g.rod(Vector3(0,7.264,-0.562),Vector3(0,7.264,-0.58),0.924,0xece0bf,9,0.393,24,0.924,true)
	for d in [-1.0,1.0]:
		g.b(d*0.205,7.315,-0.614,0.199,1.549,0.058,0x00704e,9,0.767,Basis(Z,-0.196))
		g.b(0,7.305+d*0.345,-0.636,1.298,0.152,0.069,0x00704e,9,0.64)
	# Service ledges on the riverside corner anchor the side wall.
	if side>0:
		for j in range(2,10):
			var y:=j*step
			for n in range(4):
				var xx:=-7.487+(n-1.5)*0.435
				g.b(xx,y+1.487,-1.074,0.029,1.501,0.044,0x465c5b,6)

func _roof_terrace(width:float,height:float,depth:float)->void:
	for j in range(4):
		var cx:=width*(-0.364+0.221*j)
		g.b(cx,height+0.962,-depth*0.456,0.076,1.301,0.073,0x6d7771,6)
		if j==0:continue
		g.b(cx-width*0.111,height+1.506,-depth*0.456,width*0.222,0.039,0.055,0x65736f,6)
		if j%2==1:
			for i in range(5):
				var x:=cx-width*0.179+i*0.613
				g.b(x,height+1.164,-depth*0.456,0.471,rng.randf_range(0.453,0.852),0.05,_random(LINEN),12,0.103)
