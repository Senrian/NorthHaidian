extends RefCounted
## Arc-length parametrisation keeps bogies, lead car and cab on the same spline.
const Kit=preload("res://scripts/transit_mesh.gd")
const START:=-1470
const END:=-310
const CENTERS:=[-1280,-400]
const DEPTHS:=[18.5,12.65]
const HALF:=2.40
const LEVEL:=27.0
const Z:=Vector3.BACK
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const DARK:=0x455456
const GRAY:=0xb0b1a9

var g:Kit
var lane:Array[PackedVector3Array]=[]
var meter:Array[PackedFloat32Array]=[]

func _init(parent:Node3D,materials:Array)->void:
	g=Kit.new(materials)
	for j in range(2):
		var points:=PackedVector3Array()
		var arc:=PackedFloat32Array()
		var length:=0.0
		for x in range(START,END+1):
			var v:=(axis(x+0.25)-axis(x-0.25)).normalized()
			var p:=axis(x)+v.cross(Y).normalized()*(HALF if j==0 else -HALF)
			if not points.is_empty():length+=points[-1].distance_to(p)
			points.append(p)
			arc.append(length)
		lane.append(points)
		meter.append(arc)
	_build_rail(parent)
	_build_piers(parent)
	_portal(-1384,1,86)
	_portal(-367,-1,57)
	g.put(parent,"BeamPortals")

func axis(x:float)->Vector3:
	var w:=1.0
	var a:=smoothstep(-1244.0,-1090.0,x)
	var b:=smoothstep(-550.0,-435.0,x)
	var mid:=sin(smoothstep(-1090.0,-550.0,x)*TAU)
	var z:=34.8+(18.5-34.8)*w-44.5*a+mid*2.2+(12.65+26.0)*b
	var y:=LEVEL+1.8*(1.0-w)+3.2*a+1.9*mid-3.2*b
	return Vector3(x,y,z)

func distance(j:int,x:int)->float:
	return meter[j][x-START]

func point(j:int,s:float)->Vector3:
	var i:=clampi(meter[j].bsearch(s)-1,0,lane[j].size()-2)
	var t:=(s-meter[j][i])/(meter[j][i+1]-meter[j][i])
	return lane[j][i].lerp(lane[j][i+1],t)

func pose(j:int,s:float)->Transform3D:
	var p:=point(j,s-4.52)
	var q:=point(j,s+4.52)
	var tangent:=(q-p).normalized()*(1.0 if j==0 else -1.0)
	var side:=tangent.cross(Y).normalized()
	return Transform3D(Basis(tangent,side.cross(tangent),side),(p+q)*0.5)

func _build_rail(parent:Node3D)->void:
	# Single broad concrete beam for each direction. Contact strips are attached
	# to the flanks. The narrow maintenance catwalk runs between the beams.
	var profile:=[
		[-0.42,-2.565,0x737d7a], [0.42,-2.565,GRAY],
		[0.42,-1.07,0x878d85], [0.36,-1.018,0x535c58],
		[-0.36,-1.018,0x8d968f],[-0.42,-1.07,GRAY]
	]
	for start in range(START,END,145):
		var last:=mini(start+145,END)
		for j in range(2):
			var s:=1.0 if j==0 else -1.0
			var x:=start
			while x<last:
				var x1:=mini(x+4,last)
				var a:=lane[j][x-START]
				var b:=lane[j][x1-START]
				var za:=(axis(x+0.25)-axis(x-0.25)).cross(Y).normalized()
				var zb:=(axis(x1+0.25)-axis(x1-0.25)).cross(Y).normalized()
				for i in profile.size():
					var p:Array=profile[i]
					var q:Array=profile[(i+1)%profile.size()]
					g.q(a+za*p[0]+Y*p[1], b+zb*p[0]+Y*p[1],b+zb*q[0]+Y*q[1],a+za*q[0]+Y*q[1],p[2],1,0,Vector2(x,p[1]))
				for o in [-1.0,1.0]:
					for y in [-2.14,-1.64]:
						var f:Vector3=a+za*o*0.432+Y*y
						var t:Vector3=b+zb*o*0.432+Y*y
						g.q(f,t,t+Y*0.126,f+Y*0.126,0x565f5f,6)
					g.beam(a+za*o*0.443-Y*2.322,b+zb*o*0.443-Y*2.322,0.063,0.062,0xa8976f,6)
				var away:=za*s
				var left:=a-away*HALF
				var right:=b-zb*s*HALF
				if j==0:
					g.beam(left-Y*1.94,right-Y*1.94,1.04,0.136,0x53615e,6)
				g.beam(left+away*0.50-Y*1.85,right+zb*s*0.50-Y*1.85,0.092,0.218,DARK,6)
				g.beam(left+away*0.50-Y*0.96,right+zb*s*0.50-Y*0.96,0.044,0.048,0xb8b6a4,6)
				if x%2==0:
					g.b(left.x+away.x*0.5,left.y-1.43,left.z+away.z*0.50,0.051,0.96,0.054,0x8b9188,6)
				if (x-start)%12==0:
					g.beam(a-away*0.46-Y*2.28,left-Y*2.015,0.21,0.16,0x697171,6)
					g.beam(a-away*0.47-Y*1.80,a+away*0.47-Y*1.80,0.137,1.45,0x6d7976,6)
				x=x1
		g.put(parent,"StraddleBeam")

func _build_piers(parent:Node3D)->void:
	var piers:=[-1376,-1345,-1318,-1242,-1218,-1195,-1158,-1131,-1103]
	for x in range(-1074,-515,29):
		piers.append(x)
	piers.append_array([-515,-466,-438,-366])
	for i in piers.size():
		var x:int=piers[i]
		var p:=axis(x)
		var h:=p.y-7.0
		var t:=(axis(x+0.5)-axis(x-0.5)).normalized()
		var foot:=7.0
		# Where the route crosses the road, the edge pier has a cantilever
		# over the carriageway. The foot stays on one of the two pavements.
		var z0:=p.z
		if p.z<1.9 and p.z>-20:
			z0=2.25 if p.z>-9 else -22.25
		var offset:=(z0-p.z)/maxf(0.75,t.x)
		g.push(Vector3(p.x,foot,p.z),-atan2(t.z,t.x))
		var dh:=h-4.7
		g.rod(Vector3(0,0,offset),Vector3(0,dh,offset),1.12,0xacaba0,1,0,12,0.935)
		g.rod(Vector3(0,0,offset),Vector3(0,0.73,offset),1.283,0x787e77,1,0,12,1.21)
		g.wall(0,dh*0.50,offset,2.036,dh,2.036)
		g.rod(Vector3(0,dh-0.19,offset),Vector3(0,dh+0.694,offset),0.944,0x979c92,1,0,12,1.22)
		g.b(0,h-3.507,offset*0.5,1.985,0.967,7.518+absf(offset),GRAY,1)
		g.b(0,h-3.035,offset*0.5,2.075,0.166,7.769+absf(offset),0x88877e,1)
		for s:float in [-1.0,1.0]:
			g.beam(Vector3(0,h-5.94,offset),Vector3(0,h-3.621,s*2.903),1.651,0.77,0x9ea298,1)
			g.b(0,h-2.857,HALF*s,1.49,0.243,1.326,0x677072,6)
			g.b(0,h-2.666,HALF*s,1.32,0.182,1.127,0x272f30,6)
			g.b(0,h-2.926,s*3.239,0.216,0.428,0.25,0x59615d,6)
			g.b(0,h-2.534,s*3.239,0.142,0.376,0.15,0xfab153,0,2.7)
		for dy in [1.14,1.43,1.72]:
			g.rod(Vector3(0,dy,offset),Vector3(0,dy+0.116,offset),1.154,0xe6b63e,9,0,12,1.145)
		g.pop()
		if i%6==5 or i==piers.size()-1: g.put(parent,"BridgePiers")

func _portal(x:int,facing:int,length:float)->void:
	var p:=axis(x)
	g.push(Vector3(x,0,p.z),PI*0.5*facing)
	var y:=p.y
	var z:=-0.5*length
	var depth:=43.0 if facing==1 else 19.8
	var offset_x:=-7.99 if facing==1 else 0.0
	# The eastern bore is backed by a ridge. The upper roadway is level with
	# the top of the mountain, far above the rail deck.
	g.b(offset_x,15.47,z,depth,16.94,length,0x686762,4)
	g.wall(offset_x,15.47,z,depth,16.94,length)
	g.b(offset_x,36.85,z,depth,10.55,length,0x666d60,4)
	g.b(offset_x,42.38,z,depth+0.49,0.66,length+0.248,0x62714c,10)
	g.b(0,23.794,z,10.62,0.711,length,0x393f3e,1)
	g.b(0,31.676,z,10.62,0.781,length,0x353d3b,1)
	for s in [-1.0,1.0]:
		var wx:float=depth*0.5+offset_x*s-5.65
		g.b(s*(5.65+wx*0.5),27.62,z,wx,8.11,length,0x656d64,4)
		g.b(s*5.37,27.62,z,0.84,8.11,length,0x404a46,1)
		g.b(s*5.37,27.62,0.224,1.31,8.295,0.634,0xbcbdb3,1)
		g.beam(Vector3(s*3.378,31.321,0.239),Vector3(s*4.919,29.84,0.239),0.585,0.69,0x969991,1)
		g.b(s*4.731,27.6,z,0.086,0.128,length,0xefffdf,0,-1.45)
		for i in 8:
			g.b(s*4.87,24.186+i*0.921,0.622,0.214,0.45,0.175,0xf4cb66,9,0.19)
	g.b(0,31.865,0.349,12.219,1.077,0.722,0xc0bbb1,1)
	g.b(0,32.522,0.25,12.971,0.367,0.9,0x858a85,1)
	g.b(0,23.689,0.371,12.342,0.485,0.646,0x9ca09b,1)
	g.b(0,27.615,-length+0.25,12.116,8.211,0.45,0x141b19,0)
	for r in range(6,int(length),6):
		g.pane(Vector3(0,27.68,-r),10.1,7.45,0.38,0x131718)
	# Lining rings taper into darkness. A staggered dark baffle masks the
	# rolling-stock reset beyond the visible end of the running line.
	for r in range(5,roundi(length),5):
		g.b(0,31.199,-r,10.02,0.187,0.317,0x2d3938,1)
		for s in [-1.0,1.0]:
			g.b(4.911*s,27.7,-r,0.17,7.12,0.347,0x2d3938,1)
	g.pop()
