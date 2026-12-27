extends RefCounted
## The shop bays are assembled around plaster, ash-brick or fired brick
## structures. Roof pitches, coping stones and arch soffits are actual relief.
const Detail=preload("res://scripts/longmen_detail.gd")
const Kit=preload("res://scripts/transit_mesh.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const IRON:=0x48534d
const TILE:=0x414340
const INK:=0x211f1a
const WOOD:=0x754633
const TRIM:=0x432c20
const PALE:=0xd2c1a0
const BRASS:=0xa7804a
const STONE:=0x9d9989
const AMBER:=0xffbf64
const GILT:=0xffdc9f
const SHUTTER:=0x365345
const ENAMEL:=0xe8dbc1
const COLORS:=[0x897f70,0xc99e7c,0xd2c4a7,0x958a77,0x99654d,0xc3a986]
const SHADE:=[0x234936,0x90311f,0x504131,0x5c2e28,0x304054]
const PANE:=[0x6c5b46,0x364a49,0x445154,0x79614a,0x43433b,0x4b564e]
var f:Detail
var g:Kit
var rng:=RandomNumberGenerator.new()

func _init(detail:Detail)->void:
	f=detail
	g=f.g
	rng.seed=712845

func pick(list:Array)->int:
	return list[rng.randi_range(0,list.size()-1)]

func arch(origin:Vector3,r:float,band:float,depth:float,skin:int,top:float=0.0,stone:=1,count:=15,fill:=false)->void:
	# Each voussoir has its own inner face, extrados and slightly recessed joint.
	var c:=origin
	for j in range(count):
		var a:=PI*float(j)/count
		var b:=PI*float(j+1)/count
		var a0:=Vector3(cos(a),sin(a),0)
		var b0:=Vector3(cos(b),sin(b),0)
		var u:=c+a0*r
		var v:=c+b0*r
		if top>0:
			var left:=Vector3(v.x,top,v.z+0.051)
			var right:=Vector3(u.x,top,u.z+0.051)
			g.q(u+Z*0.051,v+Z*0.051,left,right,skin,stone,0.193)
			g.q(u+Z*depth,right+Z*(depth-0.051),left+Z*(depth-0.051),v+Z*depth,skin,stone,0.144)
		if fill:g.q(c+Z*0.05,u+Z*0.05,v+Z*0.05,c+Z*0.05,0x514632,5,0.686)
		var outer:=band*(1.307 if j==count>>1 else 1.0)
		var ap:=a+0.012*band/r
		var bp:=b-0.012*band/r
		var s:=Vector3(cos(ap),sin(ap),0)
		var t:=Vector3(cos(bp),sin(bp),0)
		var col:=0xbdac8f if j%3 else 0xc9bda5
		var fr:=c-Z*(0.131 if j==count>>1 else 0.038)
		g.q(fr+s*r,fr+t*r,fr+t*(r+outer),fr+s*(r+outer),col,14,0.256)
		g.q(fr+s*r,u+Z*depth,v+Z*depth,fr+t*r,0x9c8f77,1,0.153)
		g.q(fr+t*(r+outer),c+t*(r+outer)+Z*0.059,c+s*(r+outer)+Z*0.059,fr+s*(r+outer),0x736757,1,0.225)
		g.q(c+Z*depth+t*r,c+Z*depth+s*r,c+Z*depth+s*(r+outer),c+Z*depth+t*(r+outer),col,14,0.186)
		if band>0.2:g.beam(fr+s*r-Z*0.026,fr+t*r-Z*0.026,0.034,0.027,AMBER,9,1.442)

func _arched_window(x:float,y:float,w:float,h:float,trim:int,open:bool)->void:
	var r:=w*0.5
	var base:=y-h*0.5
	var spring:=y+h*0.5-r
	var ht:=h-r
	var power:=rng.randf_range(0.254,0.884)
	g.b(x,base+ht*0.5,-0.073,w,ht,0.113,pick(PANE),5,power)
	arch(Vector3(x,spring,-0.216),r,0.159,0.117,STONE,0,1,9,true)
	for s:float in [-1.0,1.0]:
		g.b(x+s*(r+0.073),base+ht*0.5,-0.164,0.15,ht,0.281,PALE,1,0.154)
		g.b(x+s*(r-0.052),base+ht*0.5,-0.186,0.081,ht,0.112,trim,11,0.167)
		if open:
			var xx:=x+s*(r+0.487)
			g.b(xx,base+ht*0.5,-0.151,0.555,ht,0.221,SHUTTER,11,0.218)
			for j in range(6):g.b(xx,base+0.188+(ht-0.298)*j/5.0,-0.295,0.453,0.053,0.069,0x365649,11,0.231)
	for j in 3:
		var a:=(j+1)*PI*0.25
		g.beam(Vector3(x,spring,-0.227),Vector3(x+r*cos(a),spring+r*sin(a),-0.227),0.036,0.036,trim,11,0.168)
	for j in range(3):g.b(x,base+(j+1)*ht/3.0,-0.196,w,0.047,0.08,trim,11,0.127)
	g.b(x,base+ht*0.5,-0.211,0.063,ht,0.095,trim,11,0.14)
	g.b(x,base-0.081,-0.209,w+0.516,0.166,0.406,PALE,14,0.252)

func _window(x:float,y:float,w:float,h:float,dark:bool,rails:bool)->void:
	var frame:=TRIM if dark else SHUTTER
	var power:=rng.randf_range(0.097,0.837)
	if rng.randf()<0.25:power=0.033
	g.b(x,y,-0.116,w+0.246,h+0.225,0.246,frame,11,0.097)
	g.b(x,y,-0.237,w,h,0.046,pick(PANE),5,power)
	g.b(x,y-h*0.5-0.162,-0.163,w+0.553,0.154,0.493,STONE,1,0.136)
	g.b(x,y+h*0.5+0.104,-0.171,w+0.482,0.169,0.354,PALE,14,0.158)
	for j in range(3):g.b(x+w*(j-1)*0.244,y,-0.276,0.044,h,0.077,frame,11,0.167)
	for j in [-0.237,0.231]:g.b(x,y+h*j,-0.268,w,0.051,0.064,frame,11,0.157)
	if rails:
		for j in range(4):g.b(x+(j-1.5)*w*0.26,y-h*0.5+0.261,-0.506,0.034,0.699,0.043,IRON,6)
		g.b(x,y-h*0.5+0.582,-0.51,w,0.059,0.073,IRON,6)
		for side in [-1.0,1.0]:
			g.b(x+side*w*0.5,y-h*0.5+0.582,-0.353,0.061,0.061,0.333,IRON,6)
		if rng.randf()<0.45:f.basket(Vector3(x+w*0.267,y-h*0.5-0.087,-0.338),0.164,true)

func _store(x:float,w:float,id:int,old:bool,awning:bool,detail:bool)->void:
	var frame:=TRIM if old else 0x283b32
	var pane:=w*0.284
	g.b(x,1.575,-0.116,w-0.128,3.127,0.311,frame,11,0.168)
	g.b(x,0.124,-0.256,w-0.073,0.244,0.667,STONE,14,0.27)
	g.b(x,0.264,-0.404,w-0.152,0.071,0.415,PALE,1,0.174)
	for s:float in [-1.0,1.0]:
		var cx:=x+s*w*0.317
		g.b(cx,1.635,-0.325,pane,1.744,0.151,0x523722,11,0.329)
		var kind:=0 if id in [6,10,12,20,24,29] else (1 if id in [3,4,5,8,14,18,23,27] else 2)
		var center:=Vector3(cx,1.635,-0.409)
		var edge:=X*pane*0.497
		var ht:=Y*0.825
		var warmth:=rng.randf_range(0.559,0.912)
		g.q(center-edge+ht,center+edge+ht,center+edge-ht,center-edge-ht,0xffdeab,22,float(kind)+warmth)
		g.b(cx,0.537,-0.359,pane,0.366,0.137,WOOD,11,0.194)
		g.b(cx,0.798,-0.462,pane+0.169,0.106,0.411,0x805839,11,0.26)
		g.b(cx,2.532,-0.401,pane+0.166,0.147,0.197,frame,11,0.134)
		g.b(cx,2.427,-0.446,pane*0.925,0.048,0.052,GILT,9,1.31)
		for k in range(2):
			g.b(cx+(k-0.5)*pane*0.338,1.614,-0.44,0.045,1.615,0.071,frame,11,0.109)
			g.b(cx,1.321+k*0.679,-0.433,pane,0.047,0.089,frame,11,0.136)
		if detail:
			for j in range(4):
				var xx:float=cx+pane*(j-1.5)*0.205
				var hc:=rng.randf_range(0.113,0.346)
				var tint:=pick([0xdbcc99,0x9a593b,0xbc8a59,0x768077,0xb53123])
				g.b(xx,0.843+hc*0.5,-0.507,0.137,hc,0.123,tint,9,0.488)
				g.b(xx,0.851+hc*0.482,-0.577,0.107,hc*0.453,0.022,0xe1bd83,9,0.569)
		var doorx:=x+s*w*0.078
		g.b(doorx,1.454,-0.351,w*0.144,2.217,0.135,0x67432c,11,0.153)
		g.b(doorx,1.728,-0.435,w*0.121,1.418,0.049,0x523e29,5,0.366)
		g.b(doorx,1.77,-0.487,0.047,1.556,0.054,frame,11,0.115)
		g.b(doorx,1.627,-0.484,w*0.122,0.059,0.051,frame,11,0.143)
		g.b(x+s*0.098,1.319,-0.547,0.033,0.327,0.043,BRASS,6,0.287)
	f.plaque(id,Vector3(x,2.993,-0.357),minf(3.831,w*0.795),0.646,1.007)
	g.b(x,3.477,-0.247,w+0.044,0.137,0.814,TRIM,11,0.21)
	g.b(x,3.389,-0.601,w-0.186,0.028,0.055,GILT,9,1.191)
	if awning:
		var c:=pick(SHADE)
		g.b(x,2.557,-0.897,w*0.925,0.083,1.146,c,9,0.299,Basis(X,-0.218))
		g.b(x,2.359,-1.448,w*0.925,0.189,0.069,c,9,0.251)
		g.b(x,2.283,-1.482,w*0.924,0.023,0.036,0xeac88e,9,0.498)
		for d in [-1.0,1.0]:
			g.beam(Vector3(x+w*0.367*d,2.017,-0.408),Vector3(x+w*0.367*d,2.411,-1.407),0.051,0.048,IRON,6)
	if detail:f.pool(Vector3(x,0.057,-1.212),X*w*0.603,Z*1.253,0xffad65,0.132)

func roof(w:float,depth:float,y:float,rise:float,hip:=false,parapet:=false,clay:=false)->void:
	# Two sloped faces with a shallow concave kick, raised end runs and
	# continuous barrel ridges underlined by the warm roofline illumination.
	var ridge:=Vector3(0,y+rise,depth*0.5)
	var half:=w*0.5+0.473
	var eave:=(depth+1.916)*0.5
	var end_cut:=minf(2.457,w*0.192) if hip else 0.0
	var tile:=0x754236 if clay else TILE
	g.b(0,y-0.084,depth*0.5,w+0.176,0.189,depth+0.23,WOOD,11,0.192)
	for d:float in [-1.0,1.0]:
		for j in range(3):
			# Shorter upper courses and a gentle curve towards the eaves.
			var t0:=j/3.0
			var t1:=(j+1)/3.0
			var y0:=y+rise*pow(1.0-t0,1.51)
			var y1:=y+rise*pow(1.0-t1,1.51)
			var z0:=depth*0.5+eave*t0*d
			var z1:=depth*0.5+eave*t1*d
			var w0:=half-end_cut*(1.0-t0)
			var w1:=half-end_cut*(1.0-t1)
			g.q(Vector3(-w0,y0,z0),Vector3(w0,y0,z0),Vector3(w1,y1,z1),Vector3(-w1,y1,z1),tile,13,0.151,Vector2(0,eave*t0))
			for side:float in [-1.0,1.0]:
				var a:=Vector3(side*w0,y0,z0)
				var b:=Vector3(side*w1,y1,z1)
				g.beam(a,b,0.193,0.194,0x514d44,1,0.193)
				if not hip:
					g.q(a,b,Vector3(b.x,y,b.z),Vector3(a.x,y,a.z),0x918679,4,0.146)
					if parapet:
						g.beam(a+Y*0.198,b+Y*0.198,0.244,0.48,0x918679,4,0.152)
						g.beam(a+Y*0.454,b+Y*0.454,0.342,0.119,0x4d4d44,1,0.142)
				else:
					var p1:=Vector3(half*side,y+0.051,depth*0.5)
					g.q(a,b,p1,p1,tile,13,0.111)
		g.b(0,y-0.067,depth*0.5+eave*d,half*2.039,0.174,0.188,0x34332d,11,0.157)
		g.b(0,y-0.138,depth*0.5+(eave+0.067)*d,half*2.019,0.046,0.069,GILT,9,1.697)
		if d<0:
			var n:=roundi(w/0.593)
			for j in n:
				var x:=w*((j+0.5)/n-0.5)
				g.b(x,y-0.116,-0.418,0.105,0.122,1.064,WOOD,11,0.166)
				g.b(x,y-0.019,-0.967,0.146,0.144,0.122,0x635d4e,1,0.245)
	var length:=half-end_cut
	g.rod(ridge-X*(length+0.219),ridge+X*(length+0.219),0.151,0x59574e,1,0.262,8,0.151,true)
	for side in [-1.0,1.0]:
		g.beam(ridge+X*(side*(length-0.241)),ridge+X*(side*(length+0.217))+Y*0.237,0.154,0.149,0x5c594e,1,0.226)
	if clay:
		g.b(half*0.394,y+rise+0.21,depth*0.5+0.591,0.661,1.561,0.529,0xb58262,2,0.152)
		g.b(half*0.394,y+rise+0.993,depth*0.5+0.591,0.829,0.149,0.672,0xa69a87,1)

func house(center:Vector3,w:float,depth:float,levels:int,style:int,sign_id:int,angle:=0.0,lively:=true)->void:
	# Style 0 ash brick, 1 red brick, 2 limewashed, 3 timber,
	# 4 western arcade, 5 dressed stone with rendered upper storeys.
	g.push(center,angle)
	var ht:=3.728+3.242*(levels-1)
	var col:int=COLORS[style]
	var wallmat:int=[4,2,12,4,2,12][style]
	var n:=maxi(2,roundi(w/4.756))
	var span:=w/n
	var colonial:=style==1 or style==4
	var balcony:=style==3 or (style==2 and levels>1)
	g.b(0,ht*0.5,depth*0.5,w,ht,depth,col,wallmat,0.145)
	g.wall(0,minf(4.16,ht*0.5),depth*0.5-0.149,w,minf(8.32,ht),depth+0.641)
	g.b(0,0.316,depth*0.5,w+0.221,0.656,depth+0.344,STONE,14,0.149)
	g.b(0,3.633,depth*0.5,w+0.375,0.201,depth+0.479,PALE if colonial else TRIM,14 if colonial else 11,0.201)
	for j in n+1:
		var x:=j*span-w*0.5
		if style==3:
			g.b(x,ht*0.5,-0.155,0.221,ht,0.352,TRIM,11,0.189)
		elif colonial:
			g.b(x,ht*0.5,-0.147,0.349,ht+0.127,0.376,0xc7b797,14,0.187)
			g.b(x,0.454,-0.198,0.581,0.925,0.544,STONE,1,0.138)
		else:
			g.b(x,1.898,-0.177,0.176,3.715,0.454,TRIM,11,0.139)
		if j==n:break
		var cx:=x+span*0.5
		var brand:=sign_id if j==0 else 4+(sign_id+j*9+style*3)%28
		_store(cx,span,brand,style%2==1,colonial and (j+style)%2==0,lively)
		for k in range(1,levels):
			var y:=3.691+(k-1)*3.242
			if colonial and k==levels-1:
				_arched_window(cx,y+1.483,minf(2.172,span*0.535),2.295,TRIM,j%2==1)
			else:
				_window(cx,y+1.467,minf(2.971,span*0.697),1.825,not colonial,j%2==0)
			if style==3:g.b(cx,y+2.858,-0.164,span,0.163,0.247,WOOD,11,0.186)
		if (j+style)%2==0 and lively:
			var lx:=x+0.302
			g.b(lx,3.442,-0.702,0.097,0.098,1.422,WOOD,11,0.247)
			f.lantern(Vector3(lx,2.761,-1.281),0.362,not colonial)
		if j%3==1 and lively:f.basket(Vector3(x-0.117,0.037,-0.916),0.321,true)
	if balcony and levels>1:
		g.b(0,3.692,-0.722,w+0.477,0.197,1.664,WOOD,11,0.135)
		g.b(0,3.562,-1.491,w+0.441,0.129,0.139,TRIM,11)
		g.b(0,3.521,-1.549,w+0.331,0.048,0.041,AMBER,9,1.627)
		for j in range(n+1):
			var x:=j*span-w*0.5
			g.b(x,1.786,-1.317,0.164,3.63,0.173,TRIM,11,0.196)
			g.b(x,0.224,-1.317,0.282,0.481,0.297,STONE,1)
			g.beam(Vector3(x,2.764,-0.293),Vector3(x,3.598,-1.289),0.148,0.184,WOOD,11)
			g.b(x,5.113,-1.29,0.117,2.683,0.153,WOOD,11)
		f.porch_rail(Vector3(-w*0.5,3.802,-1.434),Vector3(w*0.5,3.802,-1.434),1.012)
		g.b(0,6.438,-0.802,w+0.532,0.117,2.049,TILE,13,0.186,Basis(X,-0.163))
	for s:float in [-1.0,1.0]:
		g.push(Vector3(s*w*0.5,0,depth*0.5),-s*PI*0.5)
		for j in range(levels):
			if j==0:f.postcard((style+sign_id)%4,Vector3(0,1.759,-0.037),-Z,1.182,1.801,0.716)
			else:_window(0,1.822+j*3.242,minf(1.891,depth*0.452),1.672,true,false)
		g.pop()
	g.push(Vector3(0,0,depth),PI)
	for j in n:
		var x:float=(j-(n-1)*0.5)*span
		for k in range(1,levels):
			var y:=3.74+(k-1)*3.242
			g.b(x,y+1.405,-0.034,2.195,1.603,0.152,pick(PANE),5,rng.randf_range(0.167,0.468))
			g.b(x,y+1.413,-0.163,0.066,1.637,0.088,TRIM,11)
			g.b(x,y+0.587,-0.112,2.404,0.116,0.286,STONE,1)
	g.pop()
	roof(w,depth,ht,clampf(depth*0.282,1.271,2.642),style==3 or style==4,style==0,style==1)
	g.pop()

func arcade(at:Vector3,w:float,depth:float,number:int,sign_id:int)->void:
	g.push(at)
	var span:=w/number
	g.b(0,3.486,depth*0.5,w,6.924,depth,0xa79d83,4,0.198)
	g.wall(0,3.443,depth*0.5,w,6.786,depth)
	g.b(0,6.831,depth*0.5,w+0.405,0.315,depth+0.737,PALE,14,0.213)
	g.b(0,6.597,-0.271,w+0.309,0.078,0.102,AMBER,9,1.88)
	for j in number:
		var cx:float=(j-(number-1)*0.5)*span
		var r:=minf(2.094,span*0.383)
		var center:=Vector3(cx,3.584,-0.861)
		arch(center,r,0.303,0.702,STONE,0.0,14,13,true)
		for d in [-1.0,1.0]:
			var x:float=cx+d*(r+0.144)
			g.b(x,1.791,-0.448,0.324,3.632,0.845,PALE,14,0.239)
			g.b(x,3.497,-0.468,0.527,0.194,0.927,STONE,14,0.262)
			g.b(x,0.37,-0.448,0.466,0.741,0.988,STONE,1,0.197)
			g.wall(x,1.783,-0.498,0.364,3.569,0.828)
		for i in range(7):
			var theta:=PI*(i+1)/8.0
			g.beam(center,center+Vector3(cos(theta)*r,sin(theta)*r,0),0.065,0.066,TRIM,11,0.148)
		_store(cx,r*1.851,sign_id if j==0 else 4+(sign_id+7*j)%28,false,false,true)
		if j%2==0:
			g.b(cx+r+0.19,4.93,-0.754,0.089,0.102,1.507,TRIM,11)
			f.lantern(Vector3(cx+r+0.19,4.161,-1.41),0.389,true)
	g.pop()
