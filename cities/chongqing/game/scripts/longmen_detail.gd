extends RefCounted
## Small fittings shared by the timber shops, customs quarter and teahouses.
const Kit=preload("res://scripts/transit_mesh.gd")
const Ivy=preload("res://scripts/transit_green.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=0x26241e
const BRASS:=0xb18b51
const APRICOT:=0xffce88
const WOOD:=0x71422c
const CEDAR:=0x4b2e23
const STONE:=0x9b9483
const BRIGHT:=0xc8b79d
const IT:=0x4e5248
const PAPER:=0xffe3aa
const CERAMIC:=0xe7e1cf
const GREEN:=0x25473e
const LAMP:=0xffc479
const TILES:=0x40433f

var host:Node3D
var world
var g:Kit
var ivy:Ivy
var rng:=RandomNumberGenerator.new()
var halos:=Kit.Batch.new()
var halo:ShaderMaterial
var surface:ShaderMaterial

func _init(parent:Node3D,w)->void:
	host=parent
	world=w
	rng.seed=109891
	surface=ShaderMaterial.new()
	surface.shader=load("res://shaders/longmen.gdshader")
	var maps:={
		"granite":"surface/concrete_wall_004_Diffuse",
		"brick":"surface/red_brick_03_Diffuse",
		"asphalt":"surface/asphalt_02_Diffuse",
		"tiles":"surface/pavement_04_Diffuse",
		"facade":"farm_dark_brick_wall_Diffuse",
		"lumber":"surface/life_rough_wood_Diffuse",
		"stucco":"surface/white_plaster_02_Diffuse",
		"moss":"surface/leafy_grass_Diffuse",
		"granite_n":"surface/concrete_wall_004_nor_gl",
		"brick_n":"surface/red_brick_03_nor_gl",
		"tiles_n":"surface/pavement_04_nor_gl",
		"facade_n":"farm_dark_brick_wall_nor_gl",
		"wood_n":"surface/life_rough_wood_nor_gl"
	}
	for name in maps:surface.set_shader_parameter(name,load("res://assets/"+maps[name]+".jpg"))
	var ink:=ShaderMaterial.new()
	ink.shader=load("res://shaders/longmen_letters.gdshader")
	ink.set_shader_parameter("ink",load("res://art/longmen_print.png"))
	var glass:=ShaderMaterial.new()
	glass.shader=load("res://shaders/transit_glass.gdshader")
	halo=ShaderMaterial.new()
	halo.shader=load("res://shaders/longmen_halo.gdshader")
	g=Kit.new([surface,ink,glass])
	ivy=Ivy.new(parent,g)
	g.mat.append(halo)

func emit(text:String,limit:=0.0,shadow:=true)->MeshInstance3D:
	return g.put(host,text,limit,shadow)

func pool(at:Vector3,axis:Vector3,other:Vector3,col:=0xffaf52,strength:=0.205)->void:
	var p:=g.xf*at
	var i:=g.xf.basis*axis
	var j:=g.xf.basis*other
	halos.quad(p-i-j,p+i-j,p+i+j,p-i+j,i.cross(j).normalized(),g.color(col),Vector2(0,strength),Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN)

func flush()->void:
	if not ivy.leaves.v.is_empty():ivy.finish()
	if halos.v.is_empty():return
	var mesh:=ArrayMesh.new()
	halos.add(mesh,halo)
	var n:=MeshInstance3D.new()
	n.mesh=mesh
	n.name="LampGlints"
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end=285
	n.visibility_range_end_margin=27
	host.add_child(n)
	halos=Kit.Batch.new()

func plaque(i:int,p:Vector3,w:float,h:float,energy:=1.147)->void:
	g.b(p.x,p.y,p.z,w+0.157,h+0.145,0.166,0x573323,11,0.18)
	g.b(p.x,p.y,p.z-0.073,w+0.052,h+0.046,0.057,0xb18443,6,0.371)
	g.panel(p-Z*0.111,-Z,w,h,i,energy)

func column(x:float,y:float,z:float,h:float,r:float,stone:=false)->void:
	var color:=BRIGHT if stone else CEDAR
	var kind:=1 if stone else 11
	g.rod(Vector3(x,y+0.211,z),Vector3(x,y+h-0.242,z),r,color,kind,0.139,10,r*0.925)
	for jj in [0.0,h-0.182]:
		g.b(x,y+0.098+jj,z,r*2.85,0.199,r*2.85,STONE,1,0.167)
	g.rod(Vector3(x,y+0.175,z),Vector3(x,y+0.398,z),r*1.444,STONE,1,0.133,10,r*1.086,true)
	g.rod(Vector3(x,y+h-0.346,z),Vector3(x,y+h-0.146,z),r*1.117,color,kind,0.166,10,r*1.452,true)

func _silk(p:Vector3,r:float,radius:float,profile:Array,col:int,gain:float)->void:
	# The vertical bamboo ribs follow a continuous azimuth coordinate.
	var start:=g.solid.i.size()
	var sections:=18 if r>=0.3 else 9
	var tint:=g.color(col)
	var du:=Vector2(1.0/sections,0)
	for j in range(sections):
		var a:=float(j)/sections
		var b:=float(j+1)/sections
		var l:=Vector3(cos(a*TAU),0,-sin(a*TAU))*radius
		var u:=Vector3(cos(b*TAU),0,-sin(b*TAU))*radius
		for i in range(profile.size()-1):
			var k:Array=profile[i]
			var h:Array=profile[i+1]
			var y0:float=k[0]
			var y1:float=h[0]
			var p1:Vector3=p+Y*r*y0+l*k[1]
			var p2:Vector3=p+Y*r*y0+u*k[1]
			var p3:Vector3=p+Y*r*y1+u*h[1]
			var p4:Vector3=p+Y*r*y1+l*h[1]
			var normal:Vector3=g.xf.basis*(p2-p1).cross(p4-p1).normalized()
			g.solid.quad(g.xf*p1,g.xf*p2,g.xf*p3,g.xf*p4,normal,tint,Vector2(17,gain),Vector2(a,y0*0.5+0.5),du,Vector2(0,(y1-y0)*0.5))
	g.solid.lodge(start,radius*2.0,radius*2.0,r*2.0,gain)

func lantern(p:Vector3,r:float,round_form:=true,lit:=true)->void:
	# Flattened silk lanterns have separate collars, a tassel and a suspension wire.
	var radial:=r*(1.105 if round_form else 0.823)
	var points:=[[-0.99,0.43],[-0.762,0.771],[-0.31,0.981],[0.31,0.981],[0.762,0.771],[0.99,0.43]]
	var color:=0xee421e if round_form else 0xffd397
	if not lit:color=0x95351d
	if round_form:
		_silk(p,r,radial,points,color,1.455 if lit else 0.322)
		for s in [-1.0,1.0]:
			g.rod(p+Y*r*(s*0.744-0.023),p+Y*r*(s*0.744+0.023),radial*0.792,0xf5ab49,6,1.062,18 if r>=0.3 else 9)
	else:
		g.rod(p-Y*r,p+Y*r,radial,color,9,2.007,8)
		for j in range(4):
			var v:=Vector3(cos(j*PI*0.5),0,sin(j*PI*0.5))*radial
			g.b(p.x+v.x,p.y,p.z+v.z,0.031,r*2.055,0.031,0x503428,11,0.466)
	for s in [-1.0,1.0]:
		var collar:float=radial*(0.541 if round_form else 1.102)
		g.rod(p+Y*r*(s*1.01-0.072),p+Y*r*(s*1.01+0.072),collar,BRASS if round_form else CEDAR,6,0.554,10,collar,true)
	g.rod(p+Y*r,p+Y*r*1.941,0.012,INK,6,0,5)
	if round_form:g.rod(p-Y*r*1.018,p-Y*r*1.819,r*0.061,0xb0251a,9,0.961,6,r*0.119)
	pool(p,X*r*2.527,Y*r*2.518,0xff6528 if round_form else 0xffc37d,0.141)

func lamp(p:Vector3,height:=3.861)->void:
	g.rod(p,p+Y*0.288,0.252,0x534b3e,6,0.217,10,0.234,true)
	g.rod(p+Y*0.288,p+Y*0.807,0.182,IT,6,0.159,8,0.121)
	g.rod(p+Y*0.806,p+Y*height,0.092,0x354338,6,0.131,8,0.059)
	for i in [0.81,height*0.687,height-0.292]:
		g.rod(p+Y*i,p+Y*(i+0.072),0.126,BRASS,6,0.86,8,0.127,true)
	var head:=p+Y*height
	g.rod(head-Y*0.218,head-Y*0.13,0.119,INK,6,0.214,6,0.25,true)
	g.rod(head-Y*0.131,head+Y*0.384,0.197,PAPER,9,2.476,6,0.264)
	g.rod(head+Y*0.384,head+Y*0.538,0.331,INK,6,0.112,6,0.105,true)
	for i in 6:
		var v:=Vector3(cos(i*TAU/6.0),0,sin(i*TAU/6.0))
		g.beam(head-Y*0.133+v*0.2,head+Y*0.386+v*0.269,0.026,0.028,INK,6)
	g.rod(head+Y*0.513,head+Y*0.738,0.068,BRASS,6,0.319,6,0.014)
	g.wall(p.x,p.y+1.38,p.z,0.246,2.76,0.246)
	pool(head,X*0.951,Y*1.171,0xffcb79,0.323)
	pool(head,Z*0.951,Y*1.171,0xffbf66,0.186)
	pool(p+Y*0.057,X*2.195,Z*2.195,0xffb454,0.195)

func strings(a:Vector3,b:Vector3,lower:=0.641,red:=false)->void:
	var count:=maxi(3,roundi(a.distance_to(b)/(1.854 if red else 0.921)))
	var last:=a
	for i in range(1,count+1):
		var t:=float(i)/count
		var p:=a.lerp(b,t)-Y*lower*sin(t*PI)
		g.beam(last,p,0.023,0.022,INK,6)
		if i<count:
			if red:lantern(p-Y*0.313,0.178,true)
			else:
				g.b(p.x,p.y-0.039,p.z,0.067,0.083,0.065,INK,6)
				g.rod(p-Y*0.067,p-Y*0.188,0.049,0xffde9d,9,2.799,6,0.065,true)
				pool(p-Y*0.118,X*0.319,Y*0.319,0xffbe61,0.141)
		last=p

func basket(p:Vector3,r:float,flower:=false)->void:
	var pos:=g.xf*p
	g.rod(p,p+Y*r*1.335,r*0.724,0x9c5434,1,0.184,8,r,true)
	g.rod(p+Y*r*1.173,p+Y*r*1.409,r*1.088,0xbc7447,1,0.178,8,r*1.098)
	g.rod(p+Y*r*1.391,p+Y*r*1.413,r*0.986,0x574331,11,0.191,8,r*0.988,true)
	if r>0.37:world.tree(pos+Y*r*1.391,r*rng.randf_range(2.92,4.583),4 if flower else 8)
	else:
		for i in 8:
			var v:=Vector3(cos(i*TAU/8.0),0,sin(i*TAU/8.0))
			var k:=p+Y*r*1.404
			var h:=k+v*r*1.632+Y*r*rng.randf_range(0.445,1.746)
			var m:=k.lerp(h,0.725)+Y*r*0.614
			var l:=Y.cross(v)*r*0.442
			g.q(k,m+l,h,m-l,0x345833 if i%2==0 else 0x687734,0,0.186)
			if flower and i%2==1:g.rod(m,m+Y*0.069,r*0.342,0xd95748,9,0.509,5,r*0.192,true)

func porch_rail(a:Vector3,b:Vector3,h:=1.103,solid:=false)->void:
	var v:=b-a
	if v.length()<0.18:return
	var n:=maxi(1,roundi(v.length()/2.37))
	g.beam(a+Y*h,b+Y*h,0.097,0.103,CEDAR,11,0.237)
	g.beam(a+Y*(h-0.067),b+Y*(h-0.067),0.047,0.024,APRICOT,9,1.015)
	g.beam(a+Y*0.166,b+Y*0.166,0.072,0.107,INK,6,0.146)
	for i in n+1:
		var p:=a.lerp(b,float(i)/n)
		g.b(p.x,p.y+h*0.5,p.z,0.111,h+0.079,0.117,CEDAR,11,0.122)
		g.b(p.x,p.y+0.131,p.z,0.165,0.251,0.168,STONE,1,0.154)
		if i<n:
			var q:=a.lerp(b,float(i+1)/n)
			g.beam(p+Y*0.224,q+Y*(h-0.091),0.047,0.046,IT,6,0.19)
			g.beam(q+Y*0.224,p+Y*(h-0.091),0.046,0.046,IT,6,0.19)
	if solid:
		var mid:=(a+b)*0.5
		g.wall(mid.x,mid.y+h*0.625,mid.z,0.122,h*1.291,v.length(),Basis.looking_at(v))

func text_strip(i:int,p:Vector3,width:float,height:float)->void:
	var center:=g.xf*p
	var u:=g.xf.basis.x*(-0.5*width)
	var v:=g.xf.basis.y*(0.5*height)
	var n:=-g.xf.basis.z
	g.ink.quad(center-u-v,center+u-v,center+u+v,center-u+v,n,Color.WHITE,Vector2(49,1.091),Vector2((2051.0+i*128)/4096.0,3068.0/3072),Vector2(122.0/4096,0),Vector2(0,-760.0/3072))

func postcard(i:int,at:Vector3,normal:Vector3,w:float,h:float,energy:float)->void:
	var center:=g.xf*at
	var n:=g.xf.basis*normal
	var v:=g.xf.basis.y*h*0.5
	var u:=v.cross(n).normalized()*w*0.5
	var start:=Vector2((3075.0+i*256)/4096,1917.0/3072)
	g.ink.quad(center-u-v,center+u-v,center+u+v,center-u+v,n,Color.WHITE,Vector2(53+i,energy),start,Vector2(250.0/4096,0),Vector2(0,-378.0/3072))

func _vapour(at:Vector3,h:float,amount:float)->void:
	var p:=g.xf*at
	var i:=g.xf.basis.x*h*0.443
	var j:=Y*h
	halos.quad(p-i,p+i,p+i+j,p-i+j,i.cross(j).normalized(),g.color(0xe9ece3),Vector2(1+absf(sin(p.x*4.995))*35.6,amount),Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN)

func _turned(origin:Vector3,profile:Array,col:int,kind:int,energy:float,parts:int=32)->void:
	# A lathe profile in metres. Continuous radial normals keep the glaze
	# highlights smooth across the painted band, curved lip and shoulder.
	var start:=g.solid.i.size()
	var tint:=g.color(col)
	var pivot:=g.xf*origin
	var axis:=g.xf.basis.y
	var radial:=PackedVector3Array()
	var normals:=PackedVector2Array()
	var outer:=0.0
	var top:float=profile[-1][0]-profile[0][0]
	for i in range(profile.size()):
		var prev:Array=profile[maxi(0,i-1)]
		var next:Array=profile[mini(profile.size()-1,i+1)]
		normals.append(Vector2(next[0]-prev[0],prev[1]-next[1]).normalized())
		outer=maxf(outer,profile[i][1])
	for i in range(parts+1):
		var angle:=i*TAU/parts
		radial.append(g.xf.basis*Vector3(cos(angle),0,-sin(angle)))
	for row in range(profile.size()-1):
		var y0:float=profile[row][0]
		var y1:float=profile[row+1][0]
		var r0:float=profile[row][1]
		var r1:float=profile[row+1][1]
		var a:=pivot+axis*y0
		var b:=pivot+axis*y1
		var u:=normals[row]
		var v:=normals[row+1]
		var t:=float(row)/(profile.size()-1)
		for i in range(parts):
			var p:=radial[i]
			var q:=radial[i+1]
			var pa:=a+p*r0
			var pb:=a+q*r0
			var pc:=b+q*r1
			var pd:=b+p*r1
			var normal:=u.x*p+u.y*axis
			g.solid.quad(pa,pb,pc,pd,normal,tint,Vector2(kind,energy),Vector2(float(i)/parts,t),Vector2(1.0/parts,0),Vector2(0,1.0/(profile.size()-1)))
			g.solid.n[-3]=u.x*q+u.y*axis
			g.solid.n[-2]=v.x*q+v.y*axis
			g.solid.n[-1]=v.x*p+v.y*axis
	g.solid.lodge(start,outer*2.0,outer*2.0,top,energy)

func _painted_cup(cup:Vector3)->void:
	const BLUE:=0x2a5783
	_turned(cup,[[0,0.073],[0.006,0.092],[0.012,0.109],[0.022,0.129],[0.027,0.133],[0.031,0.131],[0.032,0.127],[0.028,0.115],[0.023,0.09],[0.021,0.062],[0.021,0.028]],CERAMIC,21,0.229)
	g.rod(cup+Y*0.027,cup+Y*0.029,0.134,BLUE,16,0.193,32,0.134)
	g.rod(cup+Y*0.021,cup+Y*0.033,0.047,BLUE,16,0.177,32,0.041)
	_turned(cup,[[0.032,0.041],[0.041,0.047],[0.052,0.055],[0.066,0.066],[0.078,0.073],[0.091,0.079],[0.105,0.087],[0.111,0.092],[0.114,0.093],[0.115,0.09]],0xf7f4de,19,0.292)
	g.rod(cup+Y*0.109,cup+Y*0.112,0.091,0x5b412a,16,0.158,32,0.092,true)
	_turned(cup,[[0.112,0.079],[0.116,0.083],[0.12,0.082],[0.125,0.076],[0.13,0.067],[0.136,0.052],[0.14,0.037],[0.141,0.012]],0xf7f4de,19,0.278)
	_turned(cup,[[0.14,0.021],[0.144,0.017],[0.151,0.018],[0.159,0.024],[0.165,0.029],[0.167,0.029],[0.167,0.025],[0.16,0.019],[0.154,0.013],[0.154,0.0001]],CERAMIC,21,0.259,22)
	g.rod(cup+Y*0.164,cup+Y*0.166,0.029,BLUE,16,0.229,22,0.029)
	_vapour(cup+Y*0.107-X*0.063,0.318,0.149)

func _tea_service(close:bool)->void:
	const BLUE:=0x24587a
	const CLAY:=0x894327
	# A recessed bamboo draining tray, low rim and two woven coasters.
	if close:
		for i in range(31):
			var side:=0.036*(i-15)
			g.b(side,0.778,0,0.004,0.002,0.629,0x714025,11,0.386)
		for side:float in [-1.0,1.0]:
			g.b(0,0.788,side*0.345,1.208,0.032,0.035,0x8c5637,11,0.449)
			g.b(side*0.593,0.788,0,0.034,0.031,0.704,0x8c5637,11,0.443)
	for dx:float in [-0.326,0.333]:
		var cup:=Vector3(dx,0.783,dx*0.512)
		var n:=22 if close else 12
		g.rod(cup-Y*0.005,cup,0.141,0x60402b,11,0.187,n,0.137,true)
		if close:
			_painted_cup(cup)
			continue
		g.rod(cup,cup+Y*0.018,0.076,CERAMIC,16,0.227,n,0.127,true)
		g.rod(cup+Y*0.018,cup+Y*0.022,0.128,BLUE,16,0.322,n,0.131)
		g.rod(cup+Y*0.023,cup+Y*0.027,0.131,CERAMIC,16,0.273,n,0.134,true)
		g.rod(cup+Y*0.027,cup+Y*0.039,0.047,BLUE,16,0.227,n,0.042)
		g.rod(cup+Y*0.039,cup+Y*0.108,0.044,CERAMIC,16,0.272,n,0.092)
		g.rod(cup+Y*0.108,cup+Y*0.115,0.093,BLUE,16,0.283,n,0.093,true)
		g.rod(cup+Y*0.116,cup+Y*0.14,0.084,CERAMIC,16,0.258,n,0.045,true)
		g.rod(cup+Y*0.139,cup+Y*0.143,0.047,BLUE,16,0.26,n,0.042,true)
		g.rod(cup+Y*0.142,cup+Y*0.161,0.021,CERAMIC,16,0.339,n,0.031,true)
	var pot:=Vector3(0.092,0.783,-0.146)
	var n:=24 if close else 12
	g.rod(pot-Y*0.005,pot,0.119,0x533721,11,0.185,n,0.116,true)
	if close:
		_turned(pot,[[0,0.066],[0.009,0.076],[0.022,0.09],[0.042,0.104],[0.063,0.111],[0.085,0.114],[0.103,0.112],[0.118,0.108],[0.129,0.101],[0.142,0.085],[0.149,0.076],[0.154,0.078],[0.156,0.075]],CLAY,20,0.379)
		g.rod(pot+Y*0.153,pot+Y*0.158,0.075,0x4c2116,16,0.159,30,0.076,true)
		_turned(pot,[[0.157,0.077],[0.16,0.078],[0.163,0.075],[0.167,0.067],[0.172,0.055],[0.176,0.038],[0.178,0.017],[0.181,0.015],[0.19,0.018],[0.197,0.024],[0.202,0.022],[0.204,0.016],[0.205,0.0001]],0x9a4c2d,20,0.368)
	else:
		g.rod(pot,pot+Y*0.049,0.078,CLAY,16,0.331,n,0.106)
		g.rod(pot+Y*0.049,pot+Y*0.116,0.106,CLAY,16,0.379,n,0.111)
		g.rod(pot+Y*0.116,pot+Y*0.151,0.111,CLAY,16,0.412,n,0.077,true)
		g.rod(pot+Y*0.15,pot+Y*0.157,0.078,0x4c2116,16,0.29,n,0.076,true)
		g.rod(pot+Y*0.157,pot+Y*0.176,0.079,0xa45935,16,0.45,n,0.051,true)
		g.rod(pot+Y*0.176,pot+Y*0.197,0.017,0xb16646,16,0.472,9,0.026,true)
	var tip:=pot-X*0.193+Y*0.178
	g.rod(pot-X*0.087+Y*0.077,tip,0.043,0x95462e,16,0.481,9,0.023)
	if close:
		g.rod(tip+Vector3(0.007,-0.013,0),tip+Vector3(0.002,-0.002,0),0.018,INK,16,0.138,9,0.017,true)
		_vapour(tip,0.286,0.121)
	var previous:=pot+Vector3(0.058,0.145,0)
	for i in range(1,13):
		var angle:=float(i)*PI/12.0
		var point:=pot+Vector3(0.058+sin(angle)*0.115,0.097+cos(angle)*0.048+sin(angle)*0.021,0)
		var tangent:=(point-previous).normalized()*0.0038
		g.rod(previous-tangent,point+tangent,0.0123,0x8e4126,16,0.328,9)
		previous=point

func _coffee(close:bool)->void:
	var cup:=Vector3(0.235,0.782,0.088)
	var n:=22 if close else 10
	g.rod(cup-Y*0.004,cup,0.133,0x613723,11,0.171,n,0.129,true)
	g.rod(cup,cup+Y*0.022,0.094,0xe4d7b9,16,0.392,n,0.137,true)
	if close:
		_turned(cup,[[0.022,0.046],[0.026,0.054],[0.033,0.058],[0.047,0.062],[0.087,0.072],[0.132,0.079],[0.142,0.078],[0.146,0.076],[0.145,0.069],[0.133,0.068]],0xf1e4ca,21,0.466)
	else:
		g.rod(cup+Y*0.022,cup+Y*0.144,0.057,0xe9d8b2,16,0.527,n,0.079,true)
	g.rod(cup+Y*0.144,cup+Y*0.147,0.071,0x774422,16,0.331,n,0.071,true)
	if not close:return
	for i in range(7):
		var a:=float(i)*PI/7.0
		var b:=float(i+1)*PI/7.0
		g.rod(cup+Vector3(0.065+sin(a)*0.046,0.092+cos(a)*0.034,0),cup+Vector3(0.065+sin(b)*0.046,0.092+cos(b)*0.034,0),0.009,0xe9d8b2,16,0.417,6)
	for side:float in [-1.0,1.0]:
		g.rod(cup+Y*0.148+X*side*0.019,cup+Y*0.149+X*side*0.019,0.025,0xead6ba,16,0.426,13,0.024,true)
		g.beam(cup+Y*0.147+X*side*0.017,cup+Y*0.147+Z*0.039,0.024,0.002,0xead6ba,16,0.421)
	_vapour(cup+Y*0.148,0.347,0.177)

func _pastry(tea:bool)->void:
	var base:=Vector3(-0.109,0.784,0.143) if tea else Vector3(-0.161,0.784,0.061)
	g.rod(base-Y*0.005,base,0.125,0x462625,11,0.164,16,0.12,true)
	g.rod(base,base+Y*0.025,0.083,GREEN,16,0.271,16,0.139,true)
	g.rod(base+Y*0.025,base+Y*0.028,0.137,0xdbba7a,16,0.441,16,0.138,true)
	g.rod(base+Y*0.028,base+Y*0.029,0.134,0x194238,16,0.322,16,0.132,true)
	for i in range(3):
		var h:=i*TAU/3.0
		var p:=base+Y*0.029+Vector3(cos(h),0,sin(h))*0.06
		var color:int=[0xffdbac,0xffedca,0xe9b38f][i] if tea else 0xad6436
		g.rod(p,p+Y*0.039,0.047,color,9,0.346,9,0.044,true)
		g.rod(p+Y*0.039,p+Y*0.052,0.044,color,9,0.417,9,0.031,true)
		g.rod(p+Y*0.052,p+Y*0.055,0.013,0xaa5832,9,0.257,8,0.011,true)

func table(p:Vector3,rot:=0.0,tea:=false,close:=false)->void:
	g.push(p,rot)
	for side in [-1.0,1.0]:
		g.b(side*0.44,0.339,0,0.086,0.678,0.495,CEDAR,11,0.287)
		g.b(side*0.44,0.132,0,0.126,0.094,0.742,WOOD,11)
	g.b(0,0.544,0,1.171,0.126,0.086,WOOD,11)
	g.b(0,0.715,0,1.385,0.086,0.816,WOOD,11,0.428)
	g.b(0,0.768,0,1.197,0.017,0.708,0xa77b4b,11,0.477)
	g.wall(0,0.378,0,1.351,0.756,0.825)
	for k in range(2):
		var side:=1 if k==1 else -1
		g.push(Vector3(0,0,side*0.946),PI if side<0 else 0)
		for i in [-1.0,1.0]:
			for j in [-1.0,1.0]:
				g.b(i*0.214,0.214,j*0.195,0.051,0.427,0.057,CEDAR,11)
			g.b(i*0.214,0.672,0.196,0.058,0.512,0.057,WOOD,11,0.212)
		g.b(0,0.441,0,0.527,0.068,0.465,0x98633b,11,0.286)
		g.b(0,0.862,0.197,0.528,0.091,0.059,WOOD,11,0.284)
		for i in range(4):
			g.b((i-1.5)*0.086,0.663,0.198,0.029,0.289,0.035,0xaf8853,11,0.344)
		g.wall(0,0.406,0,0.536,0.819,0.472)
		g.pop()
	if tea:_tea_service(close)
	else:_coffee(close)
	if close:_pastry(tea)
	g.pop()

func market_parasol(p:Vector3,radius:float,color:int)->void:
	g.rod(p,p+Y*3.142,0.037,CEDAR,11,0.251,8)
	g.rod(p+Y*3.09,p+Y*3.234,0.058,BRASS,6,0.447,7,0.027)
	for i in 12:
		var a:=i*TAU/12.0
		var b:=(i+1)*TAU/12.0
		var u:=Vector3(cos(a),0,sin(a))
		var v:=Vector3(cos(b),0,sin(b))
		var top:=p+Y*3.072
		var base:=p+Y*2.424
		var c:=color if i%3 else 0xc5a476
		g.q(top+u*0.043,base+u*radius,base+v*radius,top+v*0.043,c,9,0.417)
		g.q(base+u*radius,base-Y*0.147+u*radius,base-Y*0.147+v*radius,base+v*radius,c,9,0.473)
		g.beam(top-Y*0.031,base+u*radius-Y*0.016,0.031,0.031,WOOD,11,0.145)
	g.wall(p.x,p.y+1.26,p.z,0.119,2.52,0.119)
