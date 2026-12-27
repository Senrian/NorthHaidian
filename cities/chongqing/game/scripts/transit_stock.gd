extends RefCounted
## Four-car straddle-beam set. Local X points forward, Y=0 is the sill.
## Cabin glazing is real open geometry behind separate sheets of glass.
const Kit=preload("res://scripts/transit_mesh.gd")
const GREEN:=0x008951
const DARK:=0x005c48
const WHITE:=0xf1f3e8
const BLACK:=0x142128
const ALLOY:=0xb5c1bd
const JADE:=0x4eae74
const Y:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const GAP:=14.5
const DOORS:=[-3.62,3.62]

var g:Kit
var body_mesh:Array[ArrayMesh]=[]
var trim_mesh:Array[ArrayMesh]=[]
var leaves:Array[ArrayMesh]=[]
var destin:Array[ArrayMesh]=[]

func _init(materials:Array)->void:
	g=Kit.new(materials)
	for i in range(3):
		var nose:=(i==0 or i==2)
		_shell(nose)
		if nose: _visor(i==0)
		_basic_cabin(nose)
		# Only the platform-side doors open. The rear vehicle is rotated
		# by 180 degrees so its fixed doors face the opposite local side.
		for d:float in [-1.0,1.0]:
			for x in DOORS:_door(x,d,1.0 if i==2 else -1.0)
		body_mesh.append(g.mesh())
		_cabin_details(nose)
		_exterior_details(nose)
		trim_mesh.append(g.mesh())
	for j in 2:
		g.panel(Vector3(6.937,2.045,0),X,1.25,0.174,15-j,-1.9)
		destin.append(g.mesh())
	for side:float in [1.0,-1.0]:
		for d:float in [-1.0,1.0]:
			for x in DOORS:_door(x,d,side)
			leaves.append(g.mesh())

func make_car(kind:int,direction:int)->MeshInstance3D:
	var root:=MeshInstance3D.new()
	root.mesh=body_mesh[kind]
	root.name="MonorailCar"
	for j in range(2):
		var leaf:=MeshInstance3D.new()
		leaf.name="Door"
		leaf.mesh=leaves[j+(2 if kind==2 else 0)]
		root.add_child(leaf)
	var trim:=MeshInstance3D.new()
	trim.mesh=trim_mesh[kind]
	trim.visibility_range_end=95.0
	trim.visibility_range_end_margin=15.0
	trim.name="Interior"
	trim.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(trim)
	if kind!=1:
		var dest:=MeshInstance3D.new()
		dest.mesh=destin[direction]
		dest.visibility_range_end=165.0
		dest.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(dest)
	return root

func _shell(nose:bool)->void:
	# Pultruded body sides, chamfered white roof and deep carriage skirt.
	var front:=6.43 if nose else 6.96
	var a:=(front-6.96)*0.5
	var w:=front+6.96
	g.b(a,-0.108,0,w,0.205,2.68,0x767a73,9)
	g.b(a,-0.013,0,w,0.026,2.64,0xc1bfb1,14,-0.24)
	g.b(a,2.397,0,w,0.118,2.515,0xe3e5de,0,-0.32)
	g.b(a,2.55,0,w,0.255,2.18,WHITE,9,0.11)
	for s:float in [-1.0,1.0]:
		# Roof gutter and skirts are extruded along the full body.
		var profile:=[
			[1.18,-0.93,0xb1bfbb],[1.37,-0.75,WHITE],
			[1.44,-0.26,0xddeae5],[1.44,-0.13,DARK],
			[1.44,0.005,GREEN],[1.44,0.565,0xe5f5dc],
			[1.44,0.621,DARK],[1.44,0.69,BLACK],
			[1.44,0.78,BLACK],[1.44,1.976,GREEN],
			[1.44,2.115,WHITE],[1.415,2.27,WHITE],
			[1.32,2.46,WHITE],[1.22,2.58,WHITE],[1.08,2.683,WHITE]
		]
		for j in profile.size()-1:
			if j==8: continue
			var p:Array=profile[j]
			var t:Array=profile[j+1]
			var a1:=Vector3(-6.96,p[1],s*p[0])
			var a2:=Vector3(-6.96,t[1],s*t[0])
			if j<4 or j>9:
				g.q(a1,a1+X*w,a2+X*w,a2,p[2],9,0.16)
			else:
				for span in [[-6.96,-4.34],[-2.90,2.90],[4.34,front]]:
					var d1:Vector3=X*(span[0]+6.96)
					var d2:Vector3=X*(span[1]+6.96)
					g.q(a1+d1,a1+d2,a2+d2,a2+d1,p[2],9,0.16)
		for k in [[-6.96,-6.58],[-4.54,-4.34],[-2.90,-2.68],[-0.052,0.052],[2.68,2.90],[4.34,4.54],[front-0.17,front]]:
			g.b((k[0]+k[1])*0.5,1.345,s*1.385,k[1]-k[0],1.33,0.114,BLACK,9)
		for k in [[-6.58,-4.54],[-2.68,-0.05],[0.05,2.68],[4.54,front-0.17]]:
			var cx:float=(k[0]+k[1])*0.5
			var dx:float=k[1]-k[0]
			g.pane(Vector3(cx,1.38,s*1.405),dx+0.02,1.22,0.115,0x567e8a)
			g.b(cx,0.761,s*1.353,dx,0.067,0.16,0x40464a,9)
			g.b(cx,1.95,s*1.36,dx,0.074,0.146,0x26373c,9)
		for x in [-5.25,0.0,5.25]:
			g.b(x,0.365,s*1.318,3.05 if x else 5.72,0.727,0.08,0xdde1d9,9,-0.24)
		g.b(a,2.13,s*1.325,w,0.27,0.14,0xd8ddd8,9,-0.32)
		g.b(a,2.312,s*1.235,w,0.165,0.22,0xdfe4dd,9,-0.33,Basis(X,s*0.42))
		# Lower panels, not a second rail beneath the straddle beam.
		g.b(a,-0.67,s*1.175,w,0.56,0.048,0x707976,6)
		g.b(a,-0.894,s*0.92,w,0.065,0.53,0x626a6a,6)
		for x in [-4.58,4.58]:
			g.b(x,-0.72,s*0.852,2.48,0.79,0.34,0x344045,6)
			for j:float in [-0.76,0.76]:
				g.rod(Vector3(x+j,-1.30,s*0.55),Vector3(x+j,-0.96,s*0.55),0.145,0x26292b,0,0,10)
				g.b(x+j,-1.34,s*0.684,0.31,0.12,0.3,0x6e7979,6)
		g.b(a,-0.34,s*1.431,w,0.038,0.025,0x839491,6)
		for x in [-5.78,-2.15,2.15,5.78]:
			g.b(x,-0.532,s*1.417,0.018,0.36,0.024,0x778380,6)
		g.panel(Vector3(0.0,0.29,s*1.449),Z*s,2.3,0.327,21,0.56)
	for x in [-3.43,3.04]:
		g.b(x,2.78,0,3.12,0.215,1.91,0xacb5af,6)
		g.b(x,2.896,0,2.94,0.08,1.81,0xdae2dc,9)
		for z in [-0.49,0.49]:
			g.b(x,2.95,z,2.5,0.05,0.73,0x515c5b,6)
	for d in [-1.0,1.0]:
		if nose and d>0.0: continue
		g.b(d*6.935,-0.41,0,0.06,1.02,2.64,0x65716f,6)
		g.b(d*6.94,2.348,0,0.07,0.49,2.54,0xb4b8b1,9)
		for s in [-1.0,1.0]:
			g.b(d*6.931,1.03,s*1.045,0.1,2.18,0.742,0xd7dfd8,9,-0.18)
			g.b(d*6.891,1.04,s*0.695,0.085,2.1,0.08,0x283941,6)
			g.b(d*7.155,1.035,s*0.751,0.453,2.08,0.137,0x333d41,9)
		g.b(d*7.153,0,0,0.464,0.029,1.35,0x5b6164,6)
		g.b(d*7.153,2.091,0,0.464,0.039,1.35,0x4d5859,6)

func _visor(lead:bool)->void:
	# Curved nose: each level has a different rake and section radius.
	var rows:=[
		[-0.95,6.71,1.15,0x444f54],
		[-0.8,6.88,1.29,WHITE],
		[-0.57,7.064,1.375,GREEN],
		[-0.409,7.117,1.41,DARK],
		[-0.196,7.149,1.435,GREEN],
		[0.318,7.17,1.44,0xe3f1eb],
		[0.415,7.17,1.44,0x233b3d],
		[0.63,7.147,1.44,BLACK],
		[0.745,7.13,1.44,BLACK],
		[1.945,6.87,1.44,BLACK],
		[2.179,6.815,1.428,GREEN],
		[2.36,6.744,1.359,WHITE],
		[2.562,6.631,1.233,WHITE],
		[2.68,6.515,1.079,WHITE]
	]
	var section:=[[-1.0,0.0],[-0.987,0.47],[-0.943,0.75],[-0.842,0.91],[-0.66,0.964],[-0.36,0.989],[0.0,1.0],[0.36,0.989],[0.66,0.964],[0.842,0.91],[0.943,0.75],[0.987,0.47],[1.0,0.0]]
	var prev:Array[Vector3]=[]
	for i in rows.size():
		var rr:Array=rows[i]
		var curr:Array[Vector3]=[]
		for seg in section:
			curr.append(Vector3(lerpf(6.43,rr[1],seg[1]),rr[0],rr[2]*seg[0]))
		if i>0:
			for j in section.size()-1:
				var glaze:=i==9 and j>=3 and j<=8
				var rgb:int=rows[i-1][3]
				if i>=8 and i<=10 and (j<2 or j>9): rgb=GREEN
				g.q(prev[j],prev[j+1],curr[j+1],curr[j],0x70959d if glaze else rgb,15 if glaze else 9,0.088 if glaze else 0.165)
		prev=curr
	g.b(6.461,2.653,0,0.09,0.052,2.15,WHITE,9)
	g.b(6.882,2.042,0,0.09,0.222,1.44,BLACK,9)
	g.b(7.182,-0.291,0,0.051,0.135,1.227,0x162e2d,9)
	g.panel(Vector3(7.211,-0.296,0),X,1.12,0.119,21,0.9)
	g.b(7.022,-0.70,0,0.23,0.36,0.793,0x3d4848,6)
	g.b(7.187,-0.66,0,0.16,0.20,0.282,0x1d2729,6)
	for s:float in [-1.0,1.0]:
		g.push(Vector3(7.117,0.039,s*0.996),-s*0.195)
		g.b(0,0,0,0.14,0.33,0.43,BLACK,9)
		for m in [-0.092,0.092]:
			g.rod(Vector3(0.067,0,m),Vector3(0.086,0,m),0.079,0xfff9e4 if lead else 0xff3916,0,-3.4,12,0.077,true)
		g.pop()
		g.rod(Vector3(7.167,0.62,s*0.93),Vector3(7.115,0.93,s*0.28),0.009,0x263231,6)
		g.rod(Vector3(7.106,0.945,s*0.09),Vector3(7.099,0.945,s*0.82),0.011,BLACK)
		g.b(6.453,1.35,s*1.301,0.185,1.35,0.194,0x21333b,9)
		g.b(6.325,1.333,s*1.29,0.062,1.33,0.089,0x718282,9,-0.23)

func _door(cx:float,s:float,side:float)->void:
	var x:=cx+s*0.359
	var z:=side*1.464
	g.b(x,0.365,z,0.718,0.757,0.056,0xe0e7e2,9,-0.17)
	g.b(x,0.291,z+side*0.034,0.72,0.56,0.021,GREEN,9,0.12)
	g.b(x,1.989,z,0.718,0.204,0.056,0xe9ebe3,9,-0.15)
	g.b(x,2.046,z+side*0.035,0.72,0.141,0.021,GREEN,9,0.12)
	g.b(x,0.79,z,0.718,0.151,0.064,0x233338,9)
	g.pane(Vector3(x,1.343,z),0.594,1.028,0.18)
	for d in [-1.0,1.0]:
		g.b(x+d*0.322,1.369,z,0.076,1.123,0.071,BLACK,9)
	g.b(x,1.859,z,0.718,0.087,0.07,BLACK,9)
	g.b(x-s*0.354,1.042,z,0.021,2.092,0.089,0x1c2927,9)
	g.panel(Vector3(x,1.66,z+side*0.006),Z*side,0.51,0.091,13,0.35)
	g.panel(Vector3(x,1.66,z-side*0.006),-Z*side,0.51,0.091,13,0.35)

func _basic_cabin(nose:bool)->void:
	for side:float in [-1.0,1.0]:
		g.b(0,2.308,side*0.773,13.03,0.055,0.221,0xfffbed,0,-1.6)
		g.b(0,2.283,side*0.569,13.08,0.035,0.08,0x898e86,6)
		for x in [-2.51,2.51,-4.74,4.74]:
			if x>4.0 and nose:continue
			g.rod(Vector3(x,0.06,side*0.778),Vector3(x,2.326,side*0.778),0.022,ALLOY)
		for tier in [-1,0,1]:
			if tier==1 and nose:continue
			var length:=2.04 if tier else 4.84
			var cx:float=tier*5.793
			g.b(cx,0.186,side*1.136,length-0.065,0.338,0.34,0xdadfd7,9,-0.25)
			g.b(cx,0.392,side*1.073,length,0.084,0.484,JADE,9,-0.25)
			g.b(cx,0.614,side*1.269,length,0.419,0.067,JADE,9,-0.24,Basis(X,side*0.164))
		for xx in DOORS:
			g.b(xx,0.012,side*1.366,1.52,0.024,0.189,0xbfbeb4,6)
			g.b(xx,0.015,side*1.269,1.433,0.012,0.047,0xe3ab45,9,-0.23)
	if nose:
		g.b(6.413,0.367,0,0.754,0.710,2.464,0x515e61,9,-0.22)
		g.b(6.42,0.704,0,0.85,0.073,2.456,0x2e4044,9,-0.2)
		g.b(6.885,0.585,0,0.466,0.265,2.327,0x26383d,9)
		g.b(6.284,0.774,0,0.484,0.091,1.24,0x18242a,9,0.19,Basis(Z,0.153))
		g.b(6.242,0.823,0,0.323,0.016,0.562,0x28748b,0,-0.71,Basis(Z,0.153))

func _cabin_details(nose:bool)->void:
	if nose:_instrument_hood()
	for side:float in [-1.0,1.0]:
		g.rod(Vector3(-6.7,1.984,side*0.743),Vector3(4.51 if nose else 6.7,1.984,side*0.743),0.022,ALLOY)
		g.b(0,2.306,side*0.933,13.108,0.045,0.058,0xc3c5be,6)
		g.b(0,2.298,side*1.008,13.108,0.018,0.024,0x656968,6)
		for j in range(21):
			var x:=-6.174+j*0.592
			if x>4.65 and nose:continue
			var z:float=side*0.743
			if j%5==0:
				g.rod(Vector3(x,1.964,z),Vector3(x,2.30,z),0.016,ALLOY)
				continue
			g.b(x,1.932,z,0.04,0.11,0.021,0x3e524e,9,-0.12)
			var a:=Vector3(x-0.074,1.746,z)
			var b:=a+X*0.148
			g.rod(Vector3(x,1.89,z),a,0.013,0xe2ece0,9,-0.2,6)
			g.rod(a,b,0.015,JADE,9,-0.27,6)
			g.rod(b,Vector3(x,1.89,z),0.013,0xe2ece0,9,-0.2,6)
		for x in DOORS:
			var z:float=side*1.239
			g.b(x,2.166,z,1.614,0.222,0.043,0xc1cbc8,9,-0.2)
			g.panel(Vector3(x,2.159,z-side*0.024),-side*Z,1.532,0.179,44,-0.31)
			for d in [-0.784,0.784]:
				g.b(x+d,1.04,side*1.333,0.091,2.079,0.136,0xcbd6d2,9,-0.25)
				g.rod(Vector3(x+d,0.61,side*1.18),Vector3(x+d,1.55,side*1.18),0.017,0xc9b152,9,-0.12)
		for tier in [-1,0,1]:
			if tier==1 and nose:continue
			var n:=4 if tier else 10
			var cx:float=tier*5.793
			for j in n:
				var x:float=cx+0.479*(j-(n-1)*0.5)
				g.b(x,0.44,side*1.066,0.457,0.033,0.424,0x65c18a,9,-0.27,Basis(X,-side*0.108))
				g.b(x,0.623,side*1.213,0.462,0.377,0.054,0x5fb980,9,-0.33,Basis(X,side*0.16))
		for x in [-2.509,2.509,-4.742,4.742]:
			if x>4.0 and nose:continue
			for h in [0.065,2.277]:
				g.rod(Vector3(x,h-0.045,side*0.778),Vector3(x,h+0.041,side*0.778),0.036,0x76898b,6)
			for y in [0.6,1.04]:
				g.rod(Vector3(x,y,side*0.778),Vector3(x,y,side*1.3),0.021,ALLOY)
			g.pane(Vector3(x,0.679,side*1.043),0.52,0.639,0.28,0xbcd9cd,X)
		for j in range(6):
			g.b(-5.25+2.05*j,2.33,0,0.018,0.03,1.02,0x96a59f,6)
		if nose:
			for i in range(6):
				g.b(6.11+0.063*i,0.832+0.01*i,side*0.417,0.038,0.031,0.088,0x61c682 if i<4 else 0xfbb749,9,-1.14)
			g.b(6.43,0.736,side*0.94,0.26,0.06,0.242,0x14252a,6)
			g.rod(Vector3(6.42,0.756,side*0.94),Vector3(6.37,0.872,side*0.94),0.021,0x91a5a3,6)
			g.rod(Vector3(6.37,0.872,side*0.848),Vector3(6.37,0.872,side*1.032),0.026,0x1b3039,6)
			g.panel(Vector3(6.028,0.361,side*0.71),-X,0.306,0.459,49,-0.27)

func _exterior_details(nose:bool)->void:
	for s in [-1.0,1.0]:
		for x in [-5.598,-1.223,1.223,5.598]:
			for j in 4:
				g.b(x,-0.414-j*0.059,s*(1.421-j*0.009),1.25,0.021,0.038,0x546363,6)
		for j in [-1.0,1.0]:
			if nose and j>0.0:continue
			for i in range(5):
				g.b((6.97+i*0.052)*j,1.017,s*0.835,0.018,2.04,0.057,0x1b2930,6)
	for x in [-3.43,3.04]:
		for i in 12:
			g.b(x-1.22+0.221*i,2.983,0,0.061,0.026,1.69,0xa4aea8,6)

func _instrument_hood()->void:
	# Sloping instrument pod with speed tape, two pressure gauges, tell-tales
	# and a contrasting surround. The readout is mounted on the leading car.
	g.b(6.431,0.879,0,0.183,0.304,0.937,0x142025,9,-0.273,Basis(Z,-0.213))
	g.b(6.392,1.027,0,0.314,0.047,0.953,0x293537,9,-0.28)
	g.b(6.432,0.928,0,0.166,0.159,1.081,0x17282b,9,-0.19)
	for side:float in [-1.0,1.0]:
		var c:=Vector3(6.303,0.917,side*0.278)
		g.rod(c+X*0.061,c-X*0.001,0.086,0x859392,6,-0.214,20,0.086,true)
		g.rod(c-X*0.003,c-X*0.006,0.078,0x16252b,9,-0.275,20,0.078,true)
		for k in range(13):
			var a:=0.733+4.811*k/12.0
			var d:=Vector3(0,-cos(a),sin(a))
			g.beam(c+d*0.053-X*0.008,c+d*0.07-X*0.008,0.003,0.004,0xf6754c if k>10 else 0xebffe0,9,-0.61)
		g.beam(c-X*0.013,c+Vector3(-0.013,0.048,0.031*side),0.006,0.006,0xff8b43,9,-1.19)
		g.rod(c-X*0.009,c-X*0.017,0.012,0x879592,6,-0.21,8,0.012,true)
		for j in 3:
			g.b(6.313,0.842+j*0.053,side*0.408,0.027,0.026,0.051,0x9beaa9 if j!=2 else 0xffbd56,9,-0.771)
		g.rod(Vector3(6.41,0.751,side*0.65),Vector3(6.41,0.778,side*0.65),0.061,0xe4c961,6,-0.276,10,0.061,true)
		g.rod(Vector3(6.41,0.775,side*0.65),Vector3(6.41,0.801,side*0.65),0.044,0xbb2a19,9,-0.216,10,0.044,true)
	g.b(6.327,0.917,0,0.055,0.161,0.326,0x253e43,9,-0.437)
	g.b(6.293,0.917,0,0.014,0.144,0.297,0x153038,9,-0.717)
	g.b(6.283,0.856,0,0.006,0.006,0.275,0x6ec9bc,9,-0.78)
