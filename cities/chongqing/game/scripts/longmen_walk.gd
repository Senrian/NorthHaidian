extends RefCounted
## Longmenhao occupies five stone benches. Every open flight leaves enough
## room to pass lengthwise along the lane and joins the next bench at grade.
const Detail=preload("res://scripts/longmen_detail.gd")
const Kit=preload("res://scripts/transit_mesh.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const WEST:=-48.0
const EAST:=313.0
const ROAD:=1064.0
const DROP:=7.0
const DEEP:=10.2
const TOP:=1115.0
const RUN:=15.0
const LAND:=4.6
const STAIR_Z:=7.435
const WIDTH:=4.804
const SAND:=0xb3a995
const INK:=0x3d443c
const BRICK:=0x817665
const COPPER:=0x91623d
const GILT:=0xffcf7e
const WARM:=0xffcf99
const RAIL:=0x53301f
const LANES:=[
	[[-24.0,1.0],[111.0,-1.0],[250.0,-1.0]],
	[[-4.1,-1.0],[95.0,1.0],[228.0,-1.0]],
	[[-24.3,1.0],[116.0,1.0],[206.0,-1.0]],
	[[-3.7,-1.0],[134.0,1.0],[184.0,1.0]],
	[[-24.1,1.0],[151.0,-1.0],[206.0,1.0]]
]
var f:Detail
var g:Kit

func _init(detail:Detail)->void:
	f=detail
	g=f.g
	_terraces()
	_stairs()
	_glass_deck()

static func path(which:int)->Array[Vector3]:
	var p:Array[Vector3]=[]
	for k in 5:
		var x:float=LANES[k][which][0]
		var s:float=LANES[k][which][1]
		var z:=ROAD+k*DEEP
		var y:=7.0+DROP*k
		var foot:=Vector3(x,y,z+STAIR_Z)
		var a:=foot-X*s*1.529
		var b:=foot+X*s*RUN+Y*DROP
		var c:=b+X*s*LAND*0.5
		p.append(Vector3(a.x,a.y,z+2.192))
		p.append(a)
		p.append(foot)
		p.append(b)
		p.append(c)
		p.append(Vector3(c.x,c.y,z+DEEP+2.192))
	return p

func _terraces()->void:
	var cx:=(WEST+EAST)*0.5
	var length:=EAST-WEST
	for i in range(6):
		var z:=ROAD+i*DEEP
		var y:=7.0+DROP*i
		if i>0:
			g.b(cx,y-3.601,z+0.187,length,6.818,0.377,BRICK,4,0.126)
			g.b(cx,y-6.61,z-0.088,length,0.793,0.335,0x868372,14,0.163)
			g.b(cx,y-0.129,z+0.068,length,0.319,0.619,SAND,1,0.223)
			g.b(cx,y-0.349,z-0.127,length,0.034,0.177,0xcfa35b,9,0.605)
			g.wall(cx,y-3.576,z+0.081,length,6.826,0.161)
			var last:=WEST
			for j in 3:
				var x:float=LANES[i-1][j][0]
				var side:float=LANES[i-1][j][1]
				var end:=x+side*RUN
				var a:=minf(end,end+LAND*side)
				var b:=maxf(end,end+LAND*side)
				if i==5 and j==2:
					_guard(last,158.44,z,y)
					last=175.56
				_guard(last,a,z,y)
				last=b
			_guard(last,EAST,z,y)
		if i<5:
			var base:=z+DEEP*0.5
			var ht:=y-7.0
			if i>0:
				g.b(cx,y-ht*0.5-0.129,base,length,ht-0.248,DEEP-0.092,BRICK,4,0.133)
				g.wall(cx,y-ht*0.5,base,length,ht,DEEP)
				for side in [WEST+0.046,EAST-0.046]:
					f.porch_rail(Vector3(side,y,z),Vector3(side,y,z+DEEP),1.162,true)
			g.b(cx,y-0.043,base,length,0.128,DEEP,0xaa9f88,18,0.122)
			for dx in [0.428,0.801]:
				g.b(cx,y+0.028,z+dx,length,0.019,0.082,0x6e7167,1,0.084)
			for j in range(23):
				var x:=WEST+8.135+j*15.621
				g.b(x,y+0.026,z+0.625,0.371,0.022,0.438,0x444940,6,0.156)
				for k in 5:g.b(x+(k-2)*0.063,y+0.041,z+0.625,0.019,0.014,0.405,0x79796d,6,0.138)
		else:
			g.b(130,41.912,1138.447,356,0.221,46.862,0xb2a791,18,0.114)
		f.emit("LongmenTerrace",923.0)

func _guard(a:float,b:float,z:float,y:float)->void:
	if b-a<0.25:return
	var n:=maxi(1,roundi((b-a)/4.601))
	var width:=(b-a)/n
	g.wall((a+b)*0.5,y+0.721,z+0.126,b-a,1.472,0.207)
	g.b((a+b)*0.5,y+0.179,z+0.126,b-a,0.279,0.312,SAND,14,0.167)
	g.b((a+b)*0.5,y+1.147,z+0.126,b-a,0.106,0.163,RAIL,11,0.287)
	g.b((a+b)*0.5,y+1.081,z+0.064,b-a,0.036,0.094,GILT,9,1.478)
	for i in range(n+1):
		var x:=a+i*width
		g.b(x,y+0.642,z+0.137,0.232,1.223,0.258,0x938c78,14,0.175)
		g.b(x,y+1.287,z+0.137,0.371,0.107,0.366,SAND,1,0.186)
		if i<n:
			for k in 2:
				var left:float=x+width*0.5*k
				g.beam(Vector3(left,y+0.268,z+0.121),Vector3(left+width*0.5,y+1.016,z+0.121),0.052,0.062,INK,6,0.105)
				g.beam(Vector3(left+width*0.5,y+0.268,z+0.121),Vector3(left,y+1.016,z+0.121),0.051,0.046,INK,6,0.125)
			g.b(x+width*0.5,y+0.639,z+0.121,0.096,0.866,0.093,INK,6,0.198)
		if i%3==1:
			g.b(x,y+1.451,z+0.138,0.227,0.238,0.238,WARM,9,1.518)
			g.b(x,y+1.613,z+0.138,0.322,0.066,0.327,INK,6,0.207)
			f.pool(Vector3(x,y+1.486,z+0.134),X*0.536,Y*0.543,0xffba58,0.168)

func _stairs()->void:
	for j in 3:
		for k in 5:
			var x:float=LANES[k][j][0]
			var d:float=LANES[k][j][1]
			var foot:=Vector3(x,7.0+k*DROP,ROAD+k*DEEP+STAIR_Z)
			var top:=foot+X*d*RUN+Y*DROP
			_flight(foot,top,d,k,j)
		f.emit("StoneSwitchbacks",815.0)
		f.flush()

func _flight(a:Vector3,b:Vector3,d:float,k:int,j:int)->void:
	var mid:=(a+b)*0.5
	var rot:=Basis(Z,atan2(DROP*d,RUN))
	var stair_len:=a.distance_to(b)
	var count:=44
	var floor_center:=mid-rot.y*0.163
	g.wall(floor_center.x,floor_center.y,floor_center.z,stair_len+0.011,0.39,WIDTH,rot)
	g.b(mid.x,mid.y-0.302,mid.z,stair_len+0.054,0.488,WIDTH+0.083,0x857b6d,14,0.153,rot)
	for i in count:
		var p:=a.lerp(b,(i+0.5)/count)
		var col:int=[0xb3aa97,0xb6ae9e,0xa79c8f,0xb4a591][(i+i/7)%4]
		g.b(p.x,p.y-0.119,p.z,RUN/count+0.007,0.271,WIDTH,col,1,0.232)
		if i%4==0:
			g.b(p.x-d*0.168,p.y-0.082,p.z,0.034,0.043,WIDTH*0.84,0xffc279,9,1.168)
		if i%9==5:
			var q:=p-Z*2.04
			g.b(q.x,q.y+0.267,q.z,0.248,0.525,0.269,0x514736,6,0.15)
			g.b(q.x,q.y+0.608,q.z,0.236,0.186,0.238,0xffcb84,9,1.533)
			g.b(q.x,q.y+0.728,q.z,0.313,0.073,0.311,INK,6)
			f.pool(q+Y*0.664,X*0.552,Y*0.561,0xffae49,0.172)
	for side:float in [-1.0,1.0]:
		var off:=Z*side*(WIDTH*0.5-0.074)
		var c:=mid+off
		g.b(c.x,c.y+0.133,c.z,stair_len+0.122,0.261,0.279,0x938c78,14,0.276,rot)
		g.wall(c.x,c.y+0.475,c.z,stair_len,1.432,0.195,rot)
		g.rod(a+off+Y*1.074,b+off+Y*1.074,0.055,RAIL,11,0.256,7)
		g.beam(a+off+Y*0.987,b+off+Y*0.987,0.055,0.043,GILT,9,1.14)
		g.beam(a+off+Y*0.692,b+off+Y*0.692,0.033,0.033,INK,6,0.199)
		for i in range(9):
			var p:=a.lerp(b,i/8.0)+off
			g.b(p.x,p.y+0.631,p.z,0.059,0.897,0.064,INK,6,0.192)
	# Brick cheek and side collision blocks follow the continuous stair ramp.
	var low:=a-Z*(WIDTH*0.5+0.026)
	var high:=b-Z*(WIDTH*0.5+0.026)
	g.q(low,high,Vector3(high.x,low.y-0.116,high.z),low-Y*0.116,0x8e867b,4,0.164)
	var toe:=low+X*d*(RUN+1.373)*0.5-Z*0.077
	g.b(toe.x,toe.y+0.238,toe.z,RUN-1.372,0.458,0.231,0x716552,14,0.178)
	g.b(toe.x,toe.y+0.514,toe.z,RUN-1.371,0.097,0.266,SAND,1,0.187)
	if j==1 or k==2:
		var front_sign:=low+X*d*10.889+Y*2.363-Z*0.111
		f.plaque(44 if d<0 else 45,front_sign,2.917,0.628,1.173)
		for t in [-1.0,1.0]:
			var lamp:Vector3=front_sign+X*t*1.716
			g.b(lamp.x,lamp.y+0.697,lamp.z-0.207,0.069,0.092,0.713,INK,6)
			f.lantern(lamp-Z*0.521,0.313,false)
		for i in range(3):
			f.basket(low+X*d*(8.043+1.891*i)-Z*0.462,0.254+0.043*(i%2),true)
	for j0 in 10:
		var p:=a.lerp(b,(j0+0.5)/10.0)
		var h:=p.y-a.y-0.349
		if h>0.08:g.wall(p.x,a.y+0.5*h,p.z,RUN*0.101,h,WIDTH)
	var landing:=b+X*d*LAND*0.5+Z*0.276
	g.b(landing.x,b.y-3.621,landing.z,LAND,6.716,5.351,BRICK,4,0.172)
	g.b(landing.x,b.y-0.13,landing.z,LAND+0.105,0.304,5.389,SAND,3,0.215)
	g.wall(landing.x,b.y-3.501,landing.z,LAND,7.008,5.351)
	var front:=b-Z*(WIDTH*0.5-0.082)
	f.porch_rail(front,front+X*d*LAND,1.123,true)
	f.porch_rail(front+X*d*LAND,front+X*d*LAND+Z*5.048,1.122,true)
	f.ivy.run(low+X*d*4.615+Y*1.812-Z*0.134,high-Z*0.139-Y*0.271,1.251,0.678,0.584)
	f.ivy.run(front-Z*0.242,front+X*d*LAND-Z*0.244,2.26,0.899,0.521)
	var way:=Vector3(a.x-d*1.832,a.y,a.z+1.966)
	g.b(way.x,way.y+1.057,way.z,0.12,2.118,0.119,INK,6,0.144)
	f.plaque(44 if d<0 else 45,way+Y*1.922,1.84,0.381,1.014)
	g.wall(way.x,way.y+0.988,way.z,0.173,1.976,0.172)
	if j==1 or k%2==1:
		f.strings(a-Z*1.894+Y*3.672,b-Z*1.894+Y*3.672,0.355,j==1)
		for p0:Vector3 in [a,b]:
			g.b(p0.x,p0.y+1.826,p0.z-1.894,0.087,3.669,0.091,RAIL,11,0.169)

func _glass_deck()->void:
	# Walk-on laminated panels, thin mullions and corbelled iron brackets.
	var width:=17.12
	for i in range(9):
		var x:=158.44+i*width/8.0
		g.b(x,41.902,1112.031,0.155,0.296,6.126,INK,6,0.225)
		g.beam(Vector3(x,37.618,1114.78),Vector3(x,41.731,1109.126),0.237,0.324,INK,6,0.196)
		g.b(x,42.621,1109.033,0.065,1.231,0.096,INK,6,0.213)
		if i==8:break
		var a:=Vector3(x,42.019,1109.035)
		var dx:=X*(width/8.0)
		g.q(a,a+Z*5.984,a+Z*5.984+dx,a+dx,0x81a6ad,15,0.377)
		g.pane(a+dx*0.5+Y*0.621,width/8.0,1.163,0.215,0x7ba29f)
	for i in range(4):
		g.b(167,41.932,1109.064+i*1.99,width+0.194,0.166,0.136,INK,6,0.224)
	g.b(167,43.247,1109.029,width+0.153,0.089,0.092,COPPER,6,0.317)
	g.b(167,43.187,1109.037,width+0.163,0.047,0.073,0xffbf68,9,1.639)
	g.wall(167,41.869,1112.033,width,0.302,5.986)
	g.wall(167,42.828,1109.025,width,1.693,0.128)
	for s:float in [-1.0,1.0]:
		var x:=167.0+s*width*0.5
		g.pane(Vector3(x,42.622,1112.027),5.929,1.161,0.259,0x88aaa6,X)
		g.b(x,43.247,1112.012,0.088,0.089,6.068,COPPER,6,0.283)
		g.wall(x,42.829,1112.019,0.113,1.714,6.095)
	g.b(163.791,42.896,1109.128,1.904,0.436,0.101,COPPER,6,0.53)
	g.panel(Vector3(163.791,42.897,1109.187),Z,1.818,0.37,33,0.85)
	f.plaque(33,Vector3(167.0,41.246,1108.849),4.957,0.992,1.241)
	f.emit("RiverOverlook",808.0)
