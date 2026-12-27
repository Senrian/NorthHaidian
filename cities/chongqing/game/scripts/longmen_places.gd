extends RefCounted
## Hand-built landmarks along the lanes.
const Detail=preload("res://scripts/longmen_detail.gd")
const Kit=preload("res://scripts/transit_mesh.gd")
const House=preload("res://scripts/longmen_house.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const IRON:=0x424c44
const BRASS:=0xa6824c
const GILT:=0xffcb81
const INK:=0x25251d
const TIMBER:=0x523122
const CEDAR:=0x965831
const IVORY:=0xd2c0a8
const RED:=0x91271c
const DARK:=0x3a2118
const ASH:=0x868474
const STONE:=0xa29a84
const JADE:=0x336045
const ROOF:=0x3c403b
const PAPER:=0xffd5a1
const GATE:=Vector3(116.135,7,1065.536)
const DRUM:=Vector3(117.044,7,1066.732)
const TEA:=Vector3(166.44,42.0,1119.68)
const COFFEE:=Vector3(48.12,42.0,1119.823)
const BOAT:=Vector3(267.839,7,1070.722)
const POST:=Vector3(152.725,7,1067.38)
const ARCHIVE:=Vector3(94.3,42,1141.574)
var f:Detail
var g:Kit
var h:House
var drum:MeshInstance3D
var stands:Array[Dictionary]=[]
var impressions:Array[MeshInstance3D]=[]
var rng:=RandomNumberGenerator.new()

func _init(detail:Detail,houses:House)->void:
	f=detail
	g=f.g
	h=houses
	rng.seed=188913
	_arch_gate()
	_moon_relief()
	_drum()
	_postal()
	_skiff()
	_teahouse(TEA,true)
	_teahouse(COFFEE,false)
	_trade_gallery()
	_clock_tower()
	_stamp_desk(POST+Vector3(1.328,0,0.075),0)
	_stamp_desk(BOAT+Vector3(2.494,0,-2.164),1)
	_stamp_desk(ARCHIVE+Vector3(1.206,0,-1.261),2)

func _arch_gate()->void:
	g.push(GATE)
	# Ash-brick street gate framing the drum, matching vertical plaques
	# and curved stone lintels. The 9 m opening is a real passage.
	var r:=4.472
	var spring:=3.859
	var ht:=11.621
	var depth:=2.441
	h.arch(Vector3(0,spring,-0.094),r,0.55,depth+0.126,0x828070,ht,4,31)
	for side:float in [-1.0,1.0]:
		var x:=side*(r+1.55)
		g.b(x,ht*0.5,depth*0.5,3.106,ht,depth,0x8c8879,4,0.203)
		g.wall(x,ht*0.5,depth*0.5,3.145,ht,depth+0.162)
		g.b(x,0.463,depth*0.5,3.442,0.938,depth+0.384,ASH,14,0.195)
		g.b(x,0.946,depth*0.5,3.537,0.136,depth+0.496,STONE,1,0.188)
		g.b(side*(r+0.237),spring*0.5,-0.184,0.477,spring,0.432,IVORY,14,0.286)
		g.b(side*(r+0.243),spring,-0.194,0.813,0.224,0.516,STONE,1,0.226)
		g.b(side*(r+0.112),spring*0.5,-0.418,0.088,spring,0.076,PAPER,9,1.376)
		g.b(x,4.52,-0.203,1.205,6.662,0.441,TIMBER,11,0.333)
		f.text_strip(0 if side>0 else 1,Vector3(x,4.532,-0.448),1.104,6.409)
		for i in range(11):
			g.b(side*7.296,1.634+i*0.912,-0.083,0.423,0.452,0.234,0x746d5e,14,0.225)
		g.b(side*7.113,8.943,-0.809,0.186,0.191,1.818,TIMBER,11,0.204)
		g.beam(Vector3(side*7.113,8.129,-0.089),Vector3(side*7.113,8.893,-1.233),0.154,0.155,TIMBER,11)
		for i in range(3):f.lantern(Vector3(side*7.113,7.721-i*1.735,-1.512),0.573,true)
		g.b(side*7.654,6.463,1.188,0.354,12.929,2.896,0x838275,4,0.227)
		g.b(side*7.673,12.961,1.188,0.763,0.316,3.138,ROOF,1,0.295)
		g.b(side*7.661,13.196,1.183,0.476,0.176,2.856,STONE,1)
		f.pool(Vector3(x,1.871,-0.473),X*1.661,Y*2.891,0xffb14e,0.153)
	g.b(0,10.013,-0.168,10.829,2.464,0.333,0x5a574a,14,0.293)
	for s:float in [-1.0,1.0]:
		g.b(s*5.337,10.014,-0.381,0.038,2.379,0.041,BRASS,6,0.632)
		g.b(0,10.014+s*1.169,-0.387,10.696,0.038,0.046,BRASS,6,0.631)
	g.panel(Vector3(0,10.323,-0.412),-Z,10.091,1.664,0,1.666)
	g.panel(Vector3(0,9.243,-0.414),-Z,8.937,1.674,1,1.339)
	for s in [-1.0,1.0]:
		g.b(0,11.641+s*0.15,1.145,15.639,0.157,3.153,STONE,14,0.274)
	g.b(0,11.853,1.146,16.129,0.174,3.746,ROOF,1,0.213)
	g.b(0,11.747,-0.678,16.053,0.089,0.076,GILT,9,1.74)
	h.roof(15.086,2.44,12.004,0.955,false,true)
	g.push(Vector3(0,10.053,depth+0.107),PI)
	f.plaque(42,Vector3.ZERO,7.43,1.581,1.427)
	g.pop()
	g.pop()
	# An avenue of lanterns follows the natural street axis.
	for s:float in [-1.0,1.0]:
		for j in range(4):
			var x:=GATE.x+s*(8.587+8.138*j)
			var a:=Vector3(x,11.352,1065.879)
			var b:=Vector3(x+8.138*s,11.352,1065.879)
			g.b(x,9.17,1065.88,0.093,4.373,0.084,TIMBER,11,0.132)
			g.wall(x,8.071,1065.88,0.123,2.165,0.139)
			f.strings(a,b,0.563,true)
		var stop:=GATE.x+s*(8.587+8.138*4)
		g.b(stop,9.17,1065.88,0.093,4.373,0.084,TIMBER,11,0.132)
	f.emit("AshBrickWelcomeGate",960.0)
	f.flush()

func _moon_relief()->void:
	# A hammered-brass view of the river and hills under the harvest moon.
	g.push(Vector3(118.81,7.0,1073.982))
	g.b(0,3.45,0,10.669,4.928,0.288,0x44352a,11,0.313)
	g.b(0,3.45,-0.138,10.337,4.59,0.102,0x36483f,6,0.511)
	for side:float in [-1.0,1.0]:
		g.b(side*5.166,3.449,-0.184,0.042,4.629,0.078,BRASS,6,0.661)
		g.b(0,3.448+side*2.293,-0.184,10.361,0.051,0.079,BRASS,6,0.623)
		g.b(side*5.593,5.497,-0.391,0.091,0.114,1.111,IRON,6,0.243)
		for j in 3:f.lantern(Vector3(side*5.593,4.79-j*1.096,-0.909),0.368,true)
		for j in 2:f.basket(Vector3(side*(4.14+j*0.696),0,-0.713),0.297+0.039*j,true)
	var moon:=Vector3(2.855,4.222,-0.202)
	g.rod(moon,moon-Z*0.039,0.945,0xe7be77,6,1.112,43,0.934,true)
	f.pool(moon-Z*0.066,X*1.656,Y*1.656,0xffc078,0.34)
	for row in range(3):
		var z:=-0.236-row*0.071
		var tone:int=[0x8e8557,0x978055,0xd8b472][row]
		var base:=2.04-row*0.107
		var a:=Vector3(-5.02,3.088-row*0.437,z)
		for i in range(37):
			var x:=-5.02+(i+1)*10.04/37.0
			var y:=base+0.408+0.19*row+absf(cos(x*0.476+row))*0.775
			y+=0.241*sin(x*3.144+row*3.091)+rng.randf_range(-0.138,0.179)
			if row==2:y-=0.564
			var b:=Vector3(x,y,z)
			g.q(a,b,Vector3(b.x,base,b.z),Vector3(a.x,base,a.z),tone,6,0.551)
			g.beam(a,b,0.022,0.041,GILT,6,0.873)
			a=b
	for i in range(21):
		var x:=-4.484+i*0.437
		var h:=rng.randf_range(0.294,0.792)
		var col:int=0x403d2b if i%3==1 else 0x61492a
		g.b(x,1.877+h*0.5,-0.388,0.344,h,0.107,col,6,0.731)
		g.b(x,1.889+h,-0.436,0.406,0.046,0.121,BRASS,6,0.742)
		for j in range(2):
			g.b(x+0.151*j-0.078,1.688+h,-0.458,0.061,0.117,0.039,GILT,9,0.971)
	for i in range(29):
		g.b(rng.randf_range(-4.55,4.55),rng.randf_range(1.304,1.74),-0.443,rng.randf_range(0.164,0.812),0.023,0.069,BRASS,6,0.891)
	g.panel(Vector3(-1.227,4.587,-0.351),-Z,5.997,1.232,38,1.437)
	g.pop()
	f.ivy.run(Vector3(113.039,13.953,1073.606),Vector3(124.731,13.952,1073.603),1.166,0.49,0.479)
	f.emit("MoonOverTheWharf",346.0)
	f.flush()

func _stamp_desk(pos:Vector3,idx:int)->void:
	g.push(pos)
	g.b(0,0.478,0,0.694,0.896,0.43,TIMBER,11,0.368)
	g.b(0,0.071,0,0.862,0.145,0.582,ASH,14,0.252)
	g.b(0,0.95,0,0.923,0.097,0.669,CEDAR,11,0.371)
	for side:float in [-1.0,1.0]:
		g.b(side*0.326,0.53,0,0.064,0.785,0.475,BRASS,6,0.399)
		g.b(side*0.347,1.265,0.241,0.043,0.661,0.047,TIMBER,11,0.371)
	f.plaque(43,Vector3(0,1.421,0.241),0.892,0.193,1.113)
	g.b(0.12,1.002,-0.055,0.331,0.022,0.239,IVORY,9,0.518)
	g.b(-0.21,1.019,-0.044,0.163,0.051,0.167,DARK,11,0.255)
	g.b(-0.21,1.048,-0.044,0.142,0.023,0.142,0xb53220,7,0.399)
	g.rod(Vector3(-0.21,1.057,-0.041),Vector3(-0.21,1.202,-0.041),0.052,0x693422,11,0.428,9,0.04,true)
	g.rod(Vector3(-0.21,1.201,-0.041),Vector3(-0.21,1.258,-0.041),0.063,BRASS,6,0.557,10,0.036,true)
	g.rod(Vector3(0,0.534,-0.211),Vector3(0,0.534,-0.233),0.218,BRASS,6,0.651,24,0.203,true)
	g.rod(Vector3(0,0.534,-0.232),Vector3(0,0.534,-0.251),0.178,DARK,11,0.36,24,0.177,true)
	for i in idx+1:
		var x:=(i-idx*0.5)*0.094
		g.b(x,0.534,-0.257,0.039,0.151,0.016,GILT,6,0.936)
	g.wall(0,0.723,0,0.86,1.448,0.613)
	f.emit("StampDesk",123.0)
	g.b(0.118,1.015,-0.074,0.141,0.004,0.143,0xb32819,9,0.499)
	g.b(0.118,1.018,-0.074,0.128,0.003,0.132,IVORY,9,0.592)
	for i in idx+1:
		var x:=0.118+(i-idx*0.5)*0.036
		g.b(x,1.02,-0.074,0.018,0.003,0.104,0xb32819,9,0.582)
	g.b(0,1.534,0.213,0.962,0.019,0.175,0xffb74e,9,-1.13)
	g.pop()
	var node:=f.emit("InkImpression",49.0,false)
	node.visible=false
	impressions.append(node)

func _drum()->void:
	g.push(DRUM)
	for s:float in [-1.0,1.0]:
		g.b(s*1.583,1.527,0,0.193,3.084,0.236,RED,11,0.481)
		g.b(s*1.584,0.223,0,0.402,0.387,1.674,0x7e3520,11,0.345)
		g.b(s*1.582,3.22,0,0.298,0.183,0.307,BRASS,6,0.627)
		for d:float in [-1.0,1.0]:
			g.beam(Vector3(s*1.582,0.313,d*0.624),Vector3(s*1.582,1.541,0),0.124,0.132,RED,11,0.324)
	g.b(0,0.626,0,3.338,0.154,0.244,RED,11,0.392)
	g.b(0,1.942,0,3.295,0.205,0.176,RED,11,0.436)
	g.wall(0,1.572,0,3.436,3.169,1.429)
	g.pop()
	f.emit("DrumStand",488.0)
	for s:float in [-1.0,1.0]:
		g.rod(Vector3.ZERO,Z*(s*0.574),1.389,RED,11,0.545,32,1.223)
		g.rod(Z*(s*0.518),Z*(s*0.645),1.251,0x692c1c,11,0.484,32,1.236,true)
		g.rod(Z*(s*0.638),Z*(s*0.668),1.152,0xe2bd83,9,0.684,32,1.152,true)
		g.panel(Z*(s*0.679),Z*s,2.265,3.398,51,0.846)
		for i in range(26):
			var v:=Vector3(cos(i*TAU/26.0),sin(i*TAU/26.0),0)
			var p:=v*1.192+Z*(s*0.649)
			g.rod(p,p+Z*(s*0.043),0.032,BRASS,6,0.678,5,0.023,true)
	drum=f.emit("LongmenDrum",485.0)
	drum.position=DRUM+Y*1.946

func _postal()->void:
	g.push(POST)
	g.rod(Vector3.ZERO,Y*0.181,0.34,0x253d32,6,0.322,12,0.329,true)
	g.rod(Y*0.175,Y*1.342,0.278,0x165142,6,0.579,12,0.278,true)
	g.rod(Y*1.342,Y*1.477,0.369,0x1b4939,6,0.455,12,0.234,true)
	g.rod(Y*1.474,Y*1.556,0.238,0x235140,6,0.485,12,0.091,true)
	g.b(0,1.133,-0.267,0.338,0.088,0.101,BRASS,6,0.73)
	g.b(0,1.133,-0.324,0.29,0.052,0.026,INK)
	g.b(0,0.821,-0.281,0.342,0.36,0.044,0xead6a9,9,0.536)
	g.panel(Vector3(0,0.846,-0.321),-Z,0.33,0.117,6,0.698)
	g.wall(0,0.731,0,0.616,1.468,0.647)
	g.pop()
	f.emit("PostalKiosk",187.0)

func _skiff()->void:
	g.push(BOAT,-0.117)
	# A decommissioned wooden sampan on trestles, using tapered transverse
	# sections. Ribs, oars and a small woven hood carry the port exhibition.
	for i in range(18):
		var a:=float(i)/18.0*2.0-1.0
		var b:=float(i+1)/18.0*2.0-1.0
		var wa:=1.471-1.312*pow(absf(a),2.46)
		var wb:=1.471-1.312*pow(absf(b),2.46)
		var pa:=Vector3(a*6.782,0.618+0.527*pow(absf(a),3.0),0)
		var pb:=Vector3(b*6.782,0.618+0.527*pow(absf(b),3.0),0)
		g.q(pa-Z*wa*0.35,pb-Z*wb*0.35,pb+Z*wb*0.35,pa+Z*wa*0.35,CEDAR,11,0.261)
		for side:float in [-1.0,1.0]:
			for k in range(4):
				var l:=k/4.0
				var u:=(k+1)/4.0
				var q1:=pa+Y*l*0.933+Z*side*wa*lerpf(0.35,1.0,l)
				var q2:=pb+Y*l*0.933+Z*side*wb*lerpf(0.35,1.0,l)
				var q3:=pb+Y*u*0.933+Z*side*wb*lerpf(0.35,1.0,u)
				var q4:=pa+Y*u*0.933+Z*side*wa*lerpf(0.35,1.0,u)
				g.q(q1,q2,q3,q4,0x955939 if k%2 else 0x724227,11,0.442)
				g.beam(q1,q2,0.044,0.038,DARK,11,0.271)
			g.beam(pa+Y*0.927+Z*wa*side,pb+Y*0.927+Z*wb*side,0.102,0.102,TIMBER,11,0.453)
		if i%3==0:g.beam(pa+Y*0.718-Z*wa*0.894,pa+Y*0.718+Z*wa*0.894,0.272,0.083,CEDAR,11,0.277)
	for i in range(12):
		var a:=TAU*i/24.0
		var b:=TAU*(i+1)/24.0
		var v:=Vector3(-3.219,1.402+1.262*sin(a),1.357*cos(a))
		var u:=Vector3(-3.219,1.402+1.262*sin(b),1.357*cos(b))
		g.q(v,v+X*4.119,u+X*4.119,u,0xb88550 if i%2==0 else 0xb68d63,11,0.345)
		for x in [0.0,2.059,4.119]:g.beam(u+X*x,v+X*x,0.063,0.066,TIMBER,11,0.326)
	for x in [-4.523,-1.872,1.872,4.523]:
		g.b(x,0.345,0,0.284,0.633,2.618,0x754934,11,0.239)
		g.b(x,0.338,0,0.531,0.224,2.041,TIMBER,11,0.213)
	g.wall(0,0.934,0,13.416,1.864,2.883)
	f.plaque(41,Vector3(1.931,0.936,-1.702),3.211,0.652,1.275)
	for k in range(4):
		var x:=7.892+k*1.516
		_crate(Vector3(x,0,-0.421),1.214)
		if k%3==0:_crate(Vector3(x,1.126,-0.422),1.081)
	for x in [-9.529,-12.054]:
		g.rod(Vector3(x,0,-0.686),Vector3(x,1.168,-0.686),0.248,TIMBER,11,0.214,10,0.224,true)
		for j in range(6):
			g.rod(Vector3(x,0.617+j*0.064,-0.686),Vector3(x,0.669+j*0.064,-0.686),0.284,0xbaa067,11,0.316,12,0.287)
		g.wall(x,0.526,-0.686,0.536,1.119,0.536)
	g.pop()
	f.emit("WharfExhibit",385.0)

func _crate(p:Vector3,s:float)->void:
	g.b(p.x,p.y+s*0.445,p.z,s,0.881*s,s*0.911,CEDAR,11,0.19)
	for t:float in [-1.0,1.0]:
		g.b(p.x+s*0.423*t,p.y+s*0.445,p.z,s*0.089,0.908*s,s*0.953,TIMBER,11)
		g.b(p.x,p.y+s*0.445+s*0.358*t,p.z,s,s*0.098,s*0.938,0xb28d62,11,0.19)
	g.beam(p+Vector3(-0.352,0.109,-0.488)*s,p+Vector3(0.352,0.769,-0.488)*s,0.076,0.115,0xac8151,11,0.246)
	g.wall(p.x,p.y+s*0.445,p.z,s,0.886*s,0.928*s)

func _teahouse(origin:Vector3,tea:bool)->void:
	g.push(origin)
	var width:=18.422
	var depth:=11.518
	var color:=0xb69a74 if tea else 0xcdb298
	var key:=3 if tea else 4
	var walltype:=12 if tea else 2
	g.b(0,0.016,depth*0.5,width,0.049,depth,0x875c3c if tea else 0xa79c86,11 if tea else 3,0.378)
	g.b(0,2.159,depth,width,4.316,0.328,color,walltype,0.374)
	g.wall(0,2.157,depth,width,4.31,0.377)
	g.b(0,4.329,depth*0.5,width,0.179,depth,0x795139,11,0.284)
	for side:float in [-1.0,1.0]:
		g.b(width*0.5*side,2.187,depth*0.5,0.288,4.415,depth,color,walltype,0.352)
		g.wall(width*0.5*side,2.206,depth*0.5,0.298,4.417,depth)
		for i in range(3):
			var z:=2.163+i*3.625
			g.b(side*9.015,2.021,z,0.124,2.368,2.629,0x472c1f,11,0.359)
			g.b(side*8.913,2.021,z,0.104,2.217,2.386,0xb47942,5,0.462)
			for j in range(5):
				g.b(side*8.834,2.018,z+(j-2)*0.39,0.059,2.203,0.053,DARK,11,0.247)
			g.b(side*8.765,2.066,z,0.151,0.079,2.405,DARK,11,0.419)
			g.b(side*8.855,0.809,z,0.375,0.148,2.583,TIMBER,11,0.24)
		g.b(side*9.129,1.67,depth*0.5,0.34,0.152,depth,0x805033,11,0.27)
		for i in range(3):
			var x:float=side*(3.109+i*2.981)
			f.column(x,0,0,4.322,0.135,not tea)
			g.wall(x,2.122,0,0.326,4.222,0.32)
			g.beam(Vector3(x,3.09,0),Vector3(x,4.192,-1.037),0.185,0.169,TIMBER,11,0.224)
		f.lantern(Vector3(side*3.173,3.066,-0.827),0.481,tea)
		f.lantern(Vector3(side*8.594,3.006,-0.563),0.409,tea)
		g.b(side*5.851,0.543,0,5.208,1.009,0.229,TIMBER,11,0.351)
		g.b(side*5.851,1.062,0,5.308,0.094,0.339,CEDAR,11,0.389)
		g.wall(side*5.851,0.564,0,5.776,1.163,0.257)
		g.b(side*5.909,2.242,-0.232,1.293,1.966,0.199,INK,6,0.212)
		var outer_card:=(2 if tea else 1) if side<0 else 3
		f.postcard(outer_card,Vector3(side*5.909,2.239,-0.359),-Z,1.226,1.858,1.051)
		f.postcard(outer_card,Vector3(side*5.909,2.239,-0.124),Z,1.226,1.858,0.813)
		f.basket(Vector3(side*3.714,0,-0.717),0.451,true)
	for k in 7:
		g.b(k*2.854-8.562,4.087,depth*0.5-0.628,0.164,0.273,depth+1.271,TIMBER,11,0.31)
	for k in range(4):
		g.b(0,4.124,0.214+k*3.367,width+0.094,0.157,0.213,CEDAR,11,0.42)
	g.b(0,3.872,0,width+0.291,0.464,0.369,DARK,11,0.284)
	f.plaque(key,Vector3(0,3.852,-0.29),5.827,1.047,1.319)
	h.roof(width,depth,4.533,2.497,true,false,not tea)
	# Behind the service counter sit shelves of ceramic jars, tea caddies and
	# stacked porcelain. Leave a wide central aisle to the front sitting area.
	g.b(0,1.711,11.131,10.081,3.436,0.49,0x502f23,11,0.37)
	for i in 4:
		var y:=0.613+i*0.737
		g.b(0,y,10.94,10.137,0.115,0.684,CEDAR,11,0.515)
		for k in 13:
			var x:float=(k-6)*0.717
			var r:=rng.randf_range(0.106,0.181)
			var c:int=[0x968255,0x785332,0xbda374,0x627971,0x92583a,0xe7ddc5][rng.randi()%6]
			var p:=Vector3(x,y+0.062,10.861)
			g.rod(p,p+Y*r*2.127,r,c,16,0.627,8,r*0.923,true)
			g.rod(p+Y*r*2.113,p+Y*r*2.393,r*0.952,BRASS,6,0.666,8,r*0.973,true)
			g.b(x,y+r+0.063,10.855-r,0.111,0.185,0.021,IVORY,9,0.493)
	g.b(0,0.537,9.435,10.053,1.104,0.996,0x70442c,11,0.31)
	g.b(0,1.117,9.435,10.313,0.111,1.207,0xa9835a,11,0.449)
	g.wall(0,0.811,10.121,10.19,1.607,2.566)
	for i in range(11):
		g.b((i-5)*0.971,0.517,8.921,0.092,1.017,0.096,0x502f23,11,0.233)
	f.plaque(47 if tea else 4,Vector3(0,0.631,8.859),3.417,0.609,0.945)
	for i in range(5):
		var x:=float(i-2)*1.921
		g.b(x,3.688,9.013,0.051,0.927,0.054,INK,6)
		f.lantern(Vector3(x,2.886,9.013),0.331,false)
	for x in [-5.603,0.0,5.603]:
		var center:=Vector3(x,0.031,2.976)
		f.table(center,0.0,tea,true)
		stands.append({"at":origin+center,"tea":tea})
		g.b(x,3.821,2.974,0.043,0.684,0.054,INK,6)
		f.lantern(Vector3(x,3.147,2.974),0.356,tea)
		f.pool(center+Y*0.782,X*0.953,Z*0.791,0xffcc84,0.089)
	for side:float in [-1.0,1.0]:
		for dx in [2.97,6.393]:
			f.table(Vector3(side*dx,0.032,6.821),PI*0.5,tea)
		g.b(side*1.578,1.595,0.045,0.392,0.721,0.094,0x87573c,11,0.433)
		for face:float in [-1.0,1.0]:
			var center:=Vector3(side*1.578,1.595,0.044+face*0.054)
			if side<0 and tea:g.panel(center,Z*face,0.372,0.571,52,0.849)
			else:f.postcard((2 if tea else 1) if side>0 else 0,center,Z*face,0.372,0.571,0.87)
		# Menu stands are set on narrow timber legs either side of the entrance.
		g.b(side*1.578,0.668,0.04,0.074,1.277,0.077,TIMBER,11,0.26)
		g.b(side*1.578,0.083,0.04,0.426,0.094,0.362,CEDAR,11,0.32)
		g.wall(side*1.578,0.976,0.039,0.382,1.899,0.146)
	g.pop()
	f.emit("TeaHall" if tea else "Roastery",506.0)
	f.flush()

func _trade_gallery()->void:
	g.push(ARCHIVE)
	g.b(0,2.512,1.576,19.328,5.051,3.264,0xb8a284,2,0.253)
	g.b(0,0.396,0.139,19.642,0.741,0.926,STONE,14,0.257)
	g.wall(0,2.385,1.414,19.477,4.718,3.414)
	g.b(0,2.378,-0.311,11.192,3.457,0.249,TIMBER,11,0.224)
	g.panel(Vector3(0,2.374,-0.464),-Z,10.987,3.293,48,0.792)
	f.plaque(36,Vector3(0,4.653,-0.291),6.227,0.986,1.329)
	for d in [-1.0,1.0]:
		f.column(d*8.916,0,-1.719,5.249,0.187,true)
		g.b(d*7.118,2.161,-0.24,1.698,2.669,0.176,0x52311f,11,0.311)
		g.panel(Vector3(d*7.118,2.161,-0.356),-Z,1.592,2.441,50,0.937)
		f.lantern(Vector3(d*6.012,4.233,-1.641),0.408,false)
	g.b(0,5.14,-0.883,19.957,0.263,3.044,TIMBER,11,0.235)
	g.push(Vector3(0,0,-1.916))
	h.roof(19.674,5.431,5.352,1.783,false,false,true)
	g.pop()
	g.pop()
	f.emit("TradeGallery",584.0)

func _clock_tower()->void:
	g.push(Vector3(262.166,42,1137.637))
	g.b(0,9.132,0,8.966,18.231,9.414,0xbb8965,2,0.224)
	g.wall(0,7.511,0,8.967,15.019,9.412)
	for j in range(4):
		var angle:=j*PI*0.5
		g.push(Vector3.ZERO,angle)
		for d in [-1.0,1.0]:
			g.b(d*3.991,9.027,-4.698,0.461,18.061,0.653,IVORY,14,0.286)
			h._arched_window(d*1.919,8.212,1.916,4.285,TIMBER,false)
		g.b(0,2.043,-4.815,3.681,3.946,0.313,TIMBER,11,0.261)
		g.rod(Vector3(0,14.56,-4.612),Vector3(0,14.56,-4.899),2.531,BRASS,6,0.531,24,2.492,true)
		g.rod(Vector3(0,14.56,-4.902),Vector3(0,14.56,-4.941),2.268,PAPER,9,0.947,24,2.268,true)
		for k in 12:
			var v:=Vector3(cos(k*TAU/12.0),sin(k*TAU/12.0),0)
			var p:=Vector3(0,14.56,-4.974)
			g.beam(p+v*1.821,p+v*2.087,0.079,0.142,INK,6)
		g.beam(Vector3(0,14.56,-5.032),Vector3(-0.765,15.422,-5.032),0.171,0.142,INK,6)
		g.beam(Vector3(0,14.56,-5.035),Vector3(1.303,15.386,-5.035),0.096,0.107,DARK,6)
		g.pop()
	for y in [0.632,4.651,10.931,17.958]:
		g.b(0,y,0,9.979,0.572,10.176,IVORY,14,0.226)
		g.b(0,y+0.399,0,10.26,0.169,10.413,GILT,9,1.348)
	g.push(Vector3(0,0,-4.823))
	h.roof(9.721,9.688,18.502,4.629,true,false,true)
	g.pop()
	g.rod(Y*22.9,Y*26.114,0.102,BRASS,6,0.374,8,0.039)
	g.pop()
	f.emit("HarborClock",1233.0)
