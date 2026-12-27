extends RefCounted
## Street, river overlook, hillside steps and the residential tower.
const Kit=preload("res://scripts/transit_mesh.gd")
const Green=preload("res://scripts/transit_green.gd")
const Fabric=preload("res://scripts/transit_fabric.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const STONE:=0x938e80
const LIGHT:=0xd4c6ae
const IRON:=0x566867
const LAMP:=0xffd992
const GREY:=0xb1b7b2
const PLANT:=0x636d44
const JADE:=0x156e59
const BRICK:=0xbca285
const HILL:=50.50

var host:Node3D
var g:Kit
var fabric:Fabric
var w
var rng:=RandomNumberGenerator.new()
func _init(parent:Node3D,palette:Array,world)->void:
	host=parent
	w=world
	g=Kit.new(palette)
	fabric=Fabric.new(parent,g)
	rng.seed=201118
	_land(-1470,-1110,-1241)
	_land(-490,-310,-488)
	_overlook()
	_west()
	_east()
	fabric.landmark()
	_hanging_gardens()

func _land(a:float,b:float,stairs:float)->void:
	var cx:=(a+b)*0.5
	var dx:=b-a
	# Keep a continuous seam with the two adjacent public walkways.
	g.b(cx,6.396,31.5,dx,1.204,63.0,0xbdb7ab,3,0.082)
	g.wall(cx,6.398,31.5,dx,1.204,63.0)
	g.b(cx,29.893,56.75,dx,45.79,12.50,STONE,4,0.143)
	g.wall(cx,29.92,56.75,dx,45.86,12.50)
	g.b(cx,52.829,56.75,dx,0.343,12.50,0xcbc1b1,3,0.082)
	g.wall(cx,52.782,56.75,dx,0.436,12.50)
	for k in range(1,int(dx/11.0)):
		var x:=a+k*11.0
		g.b(x,29.75,HILL-0.124,0.432,45.5,0.307,STONE,1,0.14)
		if absf(x-stairs-5.0)>4.5:
			g.b(x,52.853,HILL-0.073,0.834,0.256,0.341,0x87897d,1)
		if k%4==0 and absf(x+1280)>9.0 and absf(x+400)>10.0:
			_treebox(x,53,58.28,rng.randf_range(5.6,9.5),5 if k%3 else 1)
	g.put(host,"HillsideStreet")
	_rail(Vector3(a,53,HILL),Vector3(stairs+3.001,53,HILL))
	_rail(Vector3(stairs+7.082,53,HILL),Vector3(b,53,HILL))
	_rail(Vector3(a,53,HILL),Vector3(a,53,63))
	_rail(Vector3(b,53,HILL),Vector3(b,53,63))
	g.put(host,"HillsideRail",495.0)
	_steps(stairs)
	var stx:=-1280.0 if a< -1000 else -400.0
	for i in range(12):
		g.b(stx,7.043,-19.011+i*1.065,5.305,0.015,0.492,0xe6e1cf,9,0.221)
	for s:float in [-1.0,1.0]:
		g.b(stx+4.416*s,7.05,-13.1,0.306,0.015,6.233,0xe0d7c2,9,0.136)
	g.put(host,"PedestrianCrossing",260.0,false)

func _rail(a:Vector3,b:Vector3)->void:
	var v:=b-a
	var n:=maxi(1,ceili(v.length()/2.83))
	var rot:=Basis.looking_at(v)
	var p:=(a+b)*0.5
	g.wall(p.x,p.y+0.696,p.z,0.138,1.443,v.length(),rot)
	g.beam(a+Y*1.151,b+Y*1.151,0.077,0.078,IRON,6)
	g.beam(a+Y*1.193,b+Y*1.193,0.044,0.042,LAMP,9,1.388)
	g.beam(a+Y*0.118,b+Y*0.118,0.137,0.197,STONE,1)
	g.beam(a+Y*0.679,b+Y*0.679,0.058,0.054,IRON,6)
	g.beam(a+Y*0.402,b+Y*0.402,0.058,0.054,IRON,6)
	for i in n+1:
		var point:=a.lerp(b,float(i)/n)
		g.b(point.x,point.y+0.596,point.z,0.083,1.19,0.079,IRON,6)

func _landing(x1:float,x2:float,z1:float,z2:float,y:float)->void:
	var x:=(x1+x2)*0.5
	var z:=(z1+z2)*0.5
	g.b(x,y-0.153,z,x2-x1,0.306,z2-z1,LIGHT,3,0.143)
	g.b(x,(y+7.0)*0.5-0.135,z,x2-x1-0.18,y-7.269,z2-z1-0.213,0x877462,4,0.235)
	g.wall(x,(y+7.0)*0.5,z,x2-x1,y-7.0,z2-z1)

func _steps(base:float)->void:
	# Three traverses link the lower pavement to the ridge. The rendered treads
	# and the continuous player ramps have identical pitch and endpoints.
	var rise:=46.0/3.0
	for k in 3:
		var y:=7.0+rise*k
		var z:=31.43+k*5.75
		var x:=base+(46.0 if k!=1 else 7.0)
		var d:=-1.0 if k!=1 else 1.0
		var a:=Vector3(x,y,z)
		var b:=Vector3(x+39*d,y+rise,z)
		var axis:=(b-a).normalized()
		var rot:=Basis(Z,atan2(rise*d,39.0))
		var mid:=(a+b)*0.5
		var width:=4.107
		var length:=a.distance_to(b)
		var count:=96
		for i in count:
			var p:=a.lerp(b,(i+0.5)/count)
			g.b(p.x,p.y-0.116,p.z,39.0/count+0.008,0.25,width,LIGHT,1,0.194)
			g.b(p.x-d*0.172,p.y+0.017,p.z,0.055,0.019,width-0.181,0xce9a44,9,0.216)
			if i%8==3:
				g.b(p.x-d*0.215,p.y-0.097,p.z,0.028,0.028,2.67,0xffe8b0,9,1.623)
		var foot:=mid-rot.y*0.148
		g.wall(foot.x,foot.y,foot.z,length+0.035,0.338,width,rot)
		g.b(mid.x,mid.y-0.347,mid.z,length+0.125,0.492,width+0.066,0x767b6d,1,0.16,rot)
		for s in [-1.0,1.0]:
			var off:Vector3=Z*s*2.014
			var p:=a+off
			var q:=b+off
			var center:Vector3=mid+off
			g.wall(center.x,center.y+0.42,center.z,length,1.445,0.112,rot)
			g.rod(p+Y*1.074,q+Y*1.074,0.052,IRON,6)
			g.rod(p+Y*1.016,q+Y*1.016,0.023,LAMP,9,1.117)
			g.beam(p+Y*0.535,q+Y*0.535,0.048,0.041,IRON,6)
			for i in range(16):
				var pole:=p.lerp(q,i/15.0)
				g.b(pole.x,pole.y+0.466,pole.z,0.064,1.205,0.064,IRON,6)
			g.q(p,q,Vector3(q.x,6.912,q.z),Vector3(p.x,6.912,p.z),0x887c6e,4,0.139)
		if k!=0:
			g.wall(mid.x,(y+7.0)*0.5-0.166,z,39.01,y-7.332,width)
		# The solid wall under each flight prevents access behind the visible stair cheek.
		for j in 8:
			var mid0:=a.lerp(b,(j+0.5)/8.0)
			var h:=mid0.y-rise/16.0-7.0
			if h>0.3:g.wall(mid0.x,h*0.5+6.86,mid0.z,39.0/8.0+0.02,h,width)
		match k:
			0:
				_landing(base+3,base+7,z-2.054,z+7.804,y+rise)
				_rail(Vector3(base+3,y+rise,z-2.054),Vector3(base+3,y+rise,z+7.804))
				_rail(Vector3(base+3,y+rise,z-2.054),Vector3(base+7,y+rise,z-2.054))
				_rail(Vector3(base+3,y+rise,z+7.804),Vector3(base+7,y+rise,z+7.804))
			1:
				_landing(base+46,base+50,z-2.054,z+7.804,y+rise)
				_rail(Vector3(base+50,y+rise,z-2.054),Vector3(base+50,y+rise,z+7.804))
				_rail(Vector3(base+46,y+rise,z-2.054),Vector3(base+50,y+rise,z-2.054))
				_rail(Vector3(base+46,y+rise,z+7.804),Vector3(base+50,y+rise,z+7.804))
			2:
				_landing(base+3,base+7,z-2.054,HILL,53.0)
				_rail(Vector3(base+3,53,z-2.054),Vector3(base+3,53,HILL))
				_rail(Vector3(base+3,53,z-2.054),Vector3(base+7,53,z-2.054))
				_rail(Vector3(base+7,53,z+2.054),Vector3(base+7,53,HILL))
	g.put(host,"MountainSteps",580.0)

func _ledge(a:float,b:float,z1:float,z2:float,top:float,color:int,green:=true)->void:
	var x:=(a+b)*0.5
	var z:=(z1+z2)*0.5
	var height:=top-7.0
	g.b(x,7+height*0.5-0.206,z,b-a,height-0.377,z2-z1,color,4,0.121)
	g.b(x,top-0.218,z,b-a+0.437,0.268,z2-z1+0.414,0xb0ad97,1,0.162)
	g.b(x,top-0.046,z,b-a+0.216,0.142,z2-z1+0.195,PLANT if green else 0x959889,10 if green else 1,0.145)
	g.wall(x,7.0+height*0.5,z,b-a,height,z2-z1)
	g.b(x,7.369,z1-0.051,b-a+0.156,0.725,0.177,0x666e60,1)
	for i in int((b-a)/6.1):
		g.b(a+2.18+i*6.1,top-0.601,z1-0.158,0.706,0.105,0.106,0xffc576,9,1.067)

func _treebox(x:float,y:float,z:float,h:float,kind:int)->void:
	g.b(x,y+0.248,z,2.22,0.514,2.089,STONE,1)
	g.b(x,y+0.54,z,2.37,0.115,2.224,LIGHT,1)
	g.b(x,y+0.628,z,1.986,0.066,1.796,0x786442,10)
	g.wall(x,y+0.314,z,2.33,0.617,2.22)
	w.tree(Vector3(x,y+0.641,z),h,kind)

func _overlook()->void:
	# Continuous glass guardrail between the public quay rail segments.
	g.b(-1215.0,7.032,-31.898,50.0,0.056,7.898,0xc4bdaf,7,0.151)
	g.wall(-1215.0,7.002,-31.898,50.0,0.108,7.898)
	g.b(-1215.0,7.149,-35.685,50.0,0.241,0.314,GREY,1)
	g.wall(-1215.0,7.824,-35.646,50.1,1.767,0.227)
	for i in range(21):
		var x:=-1240.0+i*2.5
		g.b(x,7.776,-35.631,0.078,1.167,0.076,IRON,6)
		g.b(x,7.325,-35.635,0.197,0.138,0.161,0x747e76,6)
		if i<20:g.pane(Vector3(x+1.25,7.793,-35.643),2.441,1.091,0.294,0x7daaad)
	for dz in [-34.132,-31.467,-28.788]:
		g.b(-1215,7.063,dz,49.823,0.01,0.046,0x737f78,6)
	g.rod(Vector3(-1240.0,8.362,-35.65),Vector3(-1190.0,8.362,-35.65),0.066,0xa5b0aa,6)
	g.b(-1215,8.298,-35.65,50,0.049,0.046,LAMP,9,1.978)
	for x in [-1237.031,-1193.271]:
		g.b(x,7.317,-34.029,3.72,0.453,0.631,STONE,1)
		g.wall(x,7.349,-34.029,3.811,0.538,0.786)
		for j in range(5):
			g.b(x,7.564,-34.328+j*0.148,3.848,0.078,0.117,0x996648,11,0.174)
	for x in [-1227.67,-1200.458]:
		g.b(x,7.603,-35.298,6.638,1.115,0.142,JADE,9,0.296)
		g.panel(Vector3(x,7.64,-35.196),Z,6.511,1.012,19,0.864)
	for x in [-1234.547,-1195.92]:
		g.b(x,8.094,-29.37,1.573,2.088,0.203,0x334a49,6)
		g.b(x,9.18,-29.37,1.611,0.119,0.355,0x87a28f,6)
		g.b(x,9.113,-29.586,1.466,0.049,0.063,LAMP,9,1.651)
		g.panel(Vector3(x,8.261,-29.496),-Z,1.01,1.542,50,0.477)
		g.panel(Vector3(x,8.261,-29.229),Z,1.01,1.542,51,0.477)
		g.wall(x,8.136,-29.37,1.626,2.211,0.349)
	g.put(host,"GlassViewingTerrace",475.0)

func _west()->void:
	# Tiled last-mile path on Liziba Main Street under the monorail.
	for s:float in [-1.0,1.0]:
		for j in 3:
			g.b(-1280+s*4.389,7.018,4.428+j*0.171,8.738,0.046,0.073,0xcea664,9,0.236)
		for d in [16.31,28.81]:
			_treebox(-1280+s*d,7,2.508,rng.randf_range(5.121,7.35),1)
		g.b(-1280+s*29.01,8.65,0.683,0.082,3.31,0.083,IRON,6)
		g.b(-1280+s*29.01,10.042,0.673,2.396,0.594,0.097,0x27528b,9,0.146)
		g.panel(Vector3(-1280+s*29.01,10.034,0.599),-Z,2.318,0.534,16,0.544)
	g.put(host,"LizibaStreet")
	fabric.shops(-1312.09,-1286.49,8.85,[18,30,23],true,true)
	fabric.shops(-1273.49,-1247.91,8.85,[22,28,31],true,true)
	# Western tunnel, retail ribbon and roof garden.
	fabric.shops(-1467.66,-1387.39,4.994,[36,23,32,26,34,35,33,29,25,28],true,false)
	g.b(-1427,18.165,4.917,85.91,12.874,0.202,0xb59e82,2,0.129)
	for j in range(16):
		var x:float=-1466.94+j*5.292
		g.b(x,17.966,4.725,0.282,13.09,0.319,STONE,1)
		for level in range(3):
			var y:=13.528+3.703*level
			g.b(x+2.582,y,4.731,4.632,2.161,0.209,0x4d6064,5,rng.randf_range(0.0,0.346))
			for col in [0.91,2.582,4.249]:g.b(x+col,y,4.592,0.067,2.173,0.12,GREY,6)
	for i in range(14):
		w.tree(Vector3(-1467.0+i*5.752,42.705,9.416),rng.randf_range(4.37,8.472),i%2)
	g.put(host,"LizibaArcade",585.0)
	fabric.apartment(Vector3(-1448.11,42.715,26.881),30.24,16.91,13,0xcbbf9d,0x9a866a,-0.085)
	fabric.apartment(Vector3(-1408.006,42.715,26.26),26.892,17.617,9,0xbcbfaf,0x8a9d93,0.055)
	_ledge(-1381.0,-1320.4,9.882,28.87,12.535,0xb7a48c)
	_ledge(-1383.44,-1311.47,29.798,HILL,23.628,STONE)
	for i in range(12):
		w.tree(Vector3(-1379.0+i*4.96,12.56,rng.randf_range(10.86,12.26)),rng.randf_range(3.306,5.506),i%2)
		w.tree(Vector3(-1379.0+i*5.46,23.64,31.966),rng.randf_range(4.557,8.681),5 if i%3==0 else 1)
	g.put(host,"BambooTerrace")
	fabric.shops(-1380.62,-1320.71,9.841,[22,27,23,24,31,28,26],true,true)
	fabric.apartment(Vector3(-1352.6,23.663,41.883),31.136,14.747,13,0xd1b993,0xabc0b1,-0.071)
	# A gallery wall immediately beneath the curved, exposed rail deck.
	_ledge(-1245.645,-1205.968,8.369,26.736,17.568,0xb69574)
	g.b(-1225.8,12.42,8.237,39.618,8.891,0.358,0xc58b68,12,0.186)
	g.panel(Vector3(-1225.83,12.529,8.029),-Z,39.388,8.746,48,0.366)
	for j in range(11):
		var x:float=-1244.4+3.627*j
		g.b(x,8.065,7.979,1.489,0.106,0.262,IRON,6)
		g.b(x,8.127,7.949,1.367,0.061,0.155,0xffd4a0,9,1.028)
		if x< -1216:
			w.tree(Vector3(x,17.598,10.065),rng.randf_range(2.427,4.924),1)
	for i in range(10):
		w.tree(Vector3(-1244.61+i*3.816,17.6,24.543),rng.randf_range(3.988,7.494),i%2)
	_kerb_garden(-1245.836,-1205.96,6.582)
	g.put(host,"MuralSlope")
	_ledge(-1183.553,-1111.226,10.44,24.981,12.39,BRICK,false)
	_ledge(-1186.882,-1110.117,25.486,HILL,26.626,STONE)
	for i in range(10):
		w.tree(Vector3(-1184.03+i*7.095,26.699,rng.randf_range(26.96,28.532)),rng.randf_range(5.387,9.247),i%2)
	for i in range(8):_treebox(-1180.186+i*9.002,7.0,3.576,rng.randf_range(4.831,8.872),1)
	_kerb_garden(-1191.651,-1186.141,10.343)
	g.put(host,"EastSlope")
	fabric.shops(-1183.4,-1111.45,10.412,[28,25,27,37,33,36,29,30,34],true,true)
	fabric.apartment(Vector3(-1159.42,12.397,17.79),28.071,12.301,7,0xbcac94,0x94755c)
	fabric.apartment(Vector3(-1133.292,26.686,39.383),30.373,15.633,16,0xe0c7a3,0xa09682,-0.084)
	fabric.apartment(Vector3(-1171.25,26.681,39.574),24.103,14.393,11,0xb9bdb0,0x848f87,-0.139)
	for x in [-1302.0,-1295.0,-1268.17,-1257.166]:
		_treebox(x,7,40.56,19.32,5)
	g.put(host,"RearGrove",584.0)

func _east()->void:
	fabric.shops(-432.153,-406.617,2.996,[35,37,29],false,false)
	fabric.shops(-393.16,-367.695,2.996,[32,24,30],false,false)
	_ledge(-488.45,-447.801,13.252,25.791,12.27,BRICK)
	for j in range(8):
		w.tree(Vector3(-486.19+j*5.111,12.288,17.161),rng.randf_range(4.711,7.556),j%2)
	_ledge(-431.88,-311.386,27.279,HILL,21.616,STONE)
	for i in range(18):
		w.tree(Vector3(-429.11+6.491*i,21.694,29.349),rng.randf_range(6.184,11.154),1 if i%4 else 5)
	g.put(host,"LinjiangRetaining")
	fabric.shops(-488.027,-448.155,13.221,[27,23,36,22,24],true,true)
	fabric.shops(-365.559,-310.715,2.732,[30,24,23,26,25,28,31],false,false)
	fabric.apartment(Vector3(-391.014,21.637,40.353),32.978,15.791,11,0xd2b498,0xa69877,0.112)
	fabric.apartment(Vector3(-336.178,21.646,39.024),25.463,17.184,13,0xb1b1a5,0x828c82,0.007)
	fabric.apartment(Vector3(-337.314,42.692,12.741),26.961,14.931,8,0xb6b097,0x998067)

func _hanging_gardens()->void:
	var ivy:=Green.new(host,g)
	# Vines rooted along the ends of the stepped retaining walls and over
	# the shotcrete reinforcement below the two public staircase runs.
	for base in [-1241.0,-488.0]:
		for i in 3:
			var a:=Vector3(base+7,7+46.0*(i+1)/3.0,29.07+i*5.75)
			var b:=Vector3(base+46,7+46.0*i/3.0,29.07+i*5.75)
			if i==1:
				a.y=7+46.0/3.0
				b.y=7+92.0/3.0
			ivy.run(a-Y*0.34,b-Y*0.34,3.329 if i==0 else 6.012,1.49,0.816)
			if i==0:continue
			var foot:float=7.0+46.0*i/3.0
			for k in range(10):
				var p:=a.lerp(b,k/10.0)-Y*0.62
				var q:=a.lerp(b,(k+1)/10.0)-Y*0.62
				var low:=Vector3(p.x,foot-0.234,p.z)
				var low2:=Vector3(q.x,foot-0.234,q.z)
				if p.y<foot+0.35 or q.y<foot+0.35:continue
				g.beam(p,low,0.294,0.308,0x8e8d78,1,0.174)
				g.beam(q,low2,0.294,0.308,0x8e8d78,1,0.174)
				for step in range(4):
					var v:=step*0.25
					g.beam(p.lerp(low,v),q.lerp(low2,v+0.25),0.224,0.237,0x999481,1,0.126)
					g.beam(q.lerp(low2,v),p.lerp(low,v+0.25),0.224,0.237,0x999481,1,0.126)
		ivy.run(Vector3(base+3.1,52.4,40.428),Vector3(base+7.15,52.4,40.428),12.611,2.09,0.637)
		ivy.run(Vector3(base+45.7,36.86,34.81),Vector3(base+50.3,36.86,34.81),12.23,1.729,0.533)
		ivy.finish()
	g.put(host,"SlopeReinforcement",568.0)
	for row in [
		[-1469.5,-1385.2,42.69,4.45,13.2,2.54],
		[-1381.5,-1313.9,52.72,49.55,23.74,3.24],
		[-1382.5,-1316.6,23.58,29.161,9.296,1.77],
		[-1380.6,-1320.6,12.512,9.216,0.963,0.793],
		[-1245.2,-1206.09,17.551,7.719,1.603,0.892],
		[-1245.31,-1206.096,53.002,49.513,16.342,3.694],
		[-1194.817,-1110.252,52.913,49.379,20.83,3.28],
		[-1186.362,-1111.419,26.683,25.019,10.82,2.412],
		[-1183.4,-1111.3,12.382,9.676,1.157,0.886],
		[-488.15,-446.98,12.247,12.464,0.931,0.817],
		[-432.6,-311.17,53.098,49.686,14.76,2.843],
		[-431.73,-312.6,21.621,26.533,9.74,2.579],
		[-366.4,-310.5,42.711,2.14,12.883,2.054]
	]:
		ivy.run(Vector3(row[0],row[2],row[3]),Vector3(row[1],row[2],row[3]),row[4],row[5],maxf(0.823,row[5]*0.48))
		if row[1]>-1300:ivy.finish()
	# Broad layered crowns, flowering trees in pockets by the stairwells.
	for base in [-1241.0,-488.0]:
		for j in range(7):
			var top:float=base+9.846+j*5.595
			w.tree(Vector3(top,53.0,52.142+rng.randf_range(-0.849,1.759)),rng.randf_range(7.918,17.04),1 if j%2 else 5)
		for j in range(6):
			var x:float=base+8.774+j*6.21
			w.tree(Vector3(x,7.0,48.217),rng.randf_range(34.966,54.14),5 if j%2 else 1)
		for j in range(5):
			w.tree(Vector3(base+49.183,7.0,7.727+j*4.191),rng.randf_range(5.521,12.267),4 if j%3==0 else 5)
		for j in range(6):
			w.tree(Vector3(base+8.016+j*6.21,7.0,28.117),rng.randf_range(6.78,12.637),1 if j%2 else 5)
	for j in range(11):
		w.tree(Vector3(-1381.306+j*6.611,23.717,32.164+rng.randf_range(-0.954,1.429)),rng.randf_range(10.142,19.987),5 if j%4 else 4)
		w.tree(Vector3(-1380.685+j*5.743,53,52.849),rng.randf_range(9.649,16.731),5 if j%3 else 3)
	for j in range(14):
		w.tree(Vector3(-1380.06+j*4.318,12.577,rng.randf_range(10.871,12.612)),rng.randf_range(5.782,10.551),1 if j%4 else 4)
		w.tree(Vector3(-1245.77+j*2.892,17.651,rng.randf_range(9.441,10.973)),rng.randf_range(1.15,2.447),8)
	for j in range(11):
		w.tree(Vector3(-1467.19+j*7.341,42.785,rng.randf_range(6.983,10.469)),rng.randf_range(6.78,13.772),3 if j%3 else 4)
		w.tree(Vector3(-1184.2+j*6.681,26.708,27.139),rng.randf_range(8.631,16.296),5 if j%3 else 4)

func _kerb_garden(a:float,b:float,z:float)->void:
	var center:=(a+b)*0.5
	var len:=b-a
	g.b(center,7.408,z,len,0.786,1.162,0x877960,1,0.124)
	g.b(center,7.819,z,len+0.145,0.141,1.292,0xc1b496,1,0.14)
	g.b(center,7.916,z,len-0.238,0.117,0.981,0x475430,10,0.101)
	g.wall(center,7.432,z,len+0.111,0.892,1.26)
	for i in int(len/1.29):
		var x:=a+0.591+i*1.29
		w.tree(Vector3(x,7.954,z+rng.randf_range(-0.168,0.186)),rng.randf_range(0.729,1.681),8)
		if i%4==2:g.b(x,7.523,z-0.625,0.982,0.065,0.175,LAMP,9,1.646)
