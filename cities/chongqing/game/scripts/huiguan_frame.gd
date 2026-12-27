extends "res://scripts/hongya_batch.gd"
## The old guild halls share clay courses, timberwork, brass and type pages
## with the riverside district, but are lit by lanterns and indirect light.
const Sculpture=preload("res://scripts/huiguan_sculpt.gd")
var carving:Sculpture
const LIME=preload("res://shaders/huiguan_lime.gdshader")
const Shell:=6
const Velvet:=7
const U:=Vector3.UP
const ESTONE:=Color("9c927c")
const FOOT:=Color("807866")
const TILE:=Color("38403f")
const YELLOW:=Color("efb83d")
const SAND:=Color("d8a13a")
const DARKWOOD:=Color("43261d")
const FIR:=Color("6f3d25")
const RED:=Color("982a19")
const TEAL:=Color("104c46")
const GILT:=Color("d9a453")
const ECRU:=Color("f6e0a9")

func _init(parent:Node3D):
	super(parent)
	var lime:=ShaderMaterial.new()
	lime.shader=LIME
	lime.set_shader_parameter("plaster",load("res://assets/surface/white_plaster_02_Diffuse.jpg"))
	lime.set_shader_parameter("bump",load("res://assets/surface/white_plaster_02_nor_gl.jpg"))
	lime.set_shader_parameter("stains",load("res://art/hongya_rock.jpg"))
	surfaces.append(lime)
	var silk:=ShaderMaterial.new()
	silk.shader=preload("res://shaders/huiguan_silk.gdshader")
	surfaces.append(silk)
	carving=Sculpture.new(self)
	rng.seed=184613

func put(shape:int,p:Vector3,size:Vector3,paint:int,color:Color,rot:Basis=Basis.IDENTITY,lod:int=0,extra:float=1.)->void:
	if shape==Shape.BLOCK and paint==Paint.LED and extra>1.1:
		paint=Paint.METAL
		color=Color("8b653d")
		lod=maxi(lod,1)
	super(shape,p,size,paint,color,rot,lod,extra)

func set_time(dark:float,rain:float=0.)->void:
	super(dark,rain)
	surfaces[Shell].set_shader_parameter("wet",rain)
	surfaces[Sculpture.SLOT].set_shader_parameter("wet",rain)

func _profile(t:float,style:int)->float:
	var a:=absf(2.*t-1.)
	match style:
		1:
			# A low central wave with softened shoulders.
			return .09+.66*pow(maxf(cos(a*PI*.5),0.),3.2)+.209*exp(-pow(absf(a-.69)*6.4,2.))+.075*pow(a,13.)
		2:
			# Stepped fire walls used in the Yuwang court.
			return .047+.39*(1.-smoothstep(.21,.24,a))+.276*(1.-smoothstep(.544,.571,a))+.19*(1.-smoothstep(.798,.825,a))+.058*a
		3:
			# Serpentine fire wall. The two curling ends lift above a central saddle.
			return .152+.863*exp(-pow(absf(a-.53)*4.78,2.))+.31*exp(-pow(a*4.21,2.))+.253*pow(a,7.)
		4:
			return maxf(.01,1.-a*.961)
		5:
			return .078+.321*(1.-smoothstep(.725,.754,a))+.409*(1.-smoothstep(.362,.389,a))
		_:return 0.

func wall(a:Vector3,end:Vector3,h:float,style:int=0,rise:float=0.,tint:Color=YELLOW,thick:float=.49,guard:bool=true)->void:
	var length:=a.distance_to(end)
	if length<.095:return
	var axis:=(end-a).normalized()
	var normal:=axis.cross(U)
	var rot:=Basis(axis,U,normal)
	var s:=sample(Shell,(a.x+end.x)*.5)
	var count:=1 if style==0 else maxi(27,ceili(length*2.8))
	var c:=tint.srgb_to_linear()
	var prev:=Vector3.ZERO
	for i:int in count+1:
		var t:=float(i)/count
		var H:=h+rise*_profile(t,style)
		var foot:=a.lerp(end,t)
		var p:=foot+U*H
		var start:=s.points.size()
		for side:float in [-1.,1.]:
			var q:=normal*side
			s.add(foot+q*thick*.5,Vector2(t*length,0.),q,c)
			s.add(p+q*thick*.5,Vector2(t*length,H),q,c)
		if i>0:
			s.cell(start-4,start-3,start+1,start)
			s.cell(start-2,start+2,start+3,start-1)
			beam(prev,p,thick+.23,.159,Paint.METAL,TILE)
			beam(prev-U*.186,p-U*.186,thick+.098,.098,Paint.SLATE,FOOT,1)
			beam(prev+U*.109,p+U*.109,thick+.061,.087,Paint.SLATE,Color("554f42"),1)
			if i%2==0:
				box(p+U*.166,Vector3(.106,.119,thick+.097),Paint.METAL,TILE,2,rot)
		if i==0 or i==count:
			box(foot+U*H*.5,Vector3(.074,H,thick+.009),Paint.WHITE,tint,0,rot)
		prev=p
	beam(a+U*.499,end+U*.499,thick+.145,.997,Paint.MASON,ESTONE)
	beam(a+U*1.016,end+U*1.016,thick+.214,.138,Paint.SLATE,FOOT)
	if guard:body((a+end)*.5+U*h*.5,Vector3(length,h,thick),rot)

func arch(p:Vector3,axis:Vector3,radius:float,h:float,top:float,tint:Color=YELLOW)->void:
	# Continuous stone voussoirs above a clear passage.
	var s:=sample(Shell,p.x)
	var normal:=axis.cross(U)
	var head:=p+U*h
	var c:=tint.srgb_to_linear()
	var prev:=Vector3.ZERO
	for j:int in 23:
		var a:=PI*float(j)/22.
		var dx:=-radius*cos(a)
		var y:=h+radius*sin(a)
		var loc:=p+axis*dx
		var base:=loc+U*y
		var id:=s.points.size()
		for side:float in [-1.,1.]:
			var n:=normal*side
			s.add(base+n*.257,Vector2(dx,y),n,c)
			s.add(loc+U*top+n*.257,Vector2(dx,top),n,c)
		if j>0:
			s.cell(id-4,id-3,id+1,id)
			s.cell(id-2,id+2,id+3,id-1)
			beam(prev,base,.709,.326,Paint.SLATE,ESTONE.lerp(FOOT,rng.randf()*.62))
			beam(prev-U*.146,base-U*.146,.765,.076,Paint.SLATE,FOOT,1)
		prev=base
	var wall_h:=top-h-radius
	if wall_h>.09:body(head+U*(radius+wall_h*.5),Vector3(radius*2.,wall_h,.49),Basis(axis,U,normal))
	for side:float in [-1.,1.]:
		var q:=p+axis*radius*side
		box(q+U*h*.5,Vector3(.342,h,.717),Paint.SLATE,ESTONE,0,Basis(axis,U,normal))
		box(q+U*.269,Vector3(.591,.538,.92),Paint.MASON,FOOT,0,Basis(axis,U,normal))
		body(q+U*h*.5,Vector3(.344,h,.708),Basis(axis,U,normal))

func floor_panel(a:Vector3,end:Vector3,tint:Color=ESTONE)->void:
	var span:=end-a
	var h:=a.y-6.939
	solid((a+end)*.5-U*h*.5,Vector3(absf(span.x),h,absf(span.z)),Paint.MASON,ESTONE)
	box((a+end)*.5+U*.003,Vector3(absf(span.x),.015,absf(span.z)),Paint.SLATE,tint)

func steps(a:Vector3,end:Vector3,width:float,guard:bool=true)->void:
	var delta:=end-a
	var count:=ceili(delta.y/.153)
	var run:=Vector2(delta.x,delta.z).length()
	var axis:=Vector3(delta.x,0.,delta.z).normalized()
	var side:=axis.cross(U)
	var rot:=Basis(axis,U,side)
	var dir:=delta.normalized()
	var slope:=Basis(dir,side.cross(dir),side)
	body((a+end)*.5-slope.y*.159,Vector3(delta.length(),.358,width),slope)
	for j:int in count:
		var q:=a.lerp(end,(j+.5)/count)
		var h:=q.y-a.y+.5*delta.y/count
		var center:=Vector3(q.x,a.y+.5*h,q.z)
		box(center,Vector3(run/count+.003,h,width),Paint.SLATE,ESTONE.lerp(Color("b9a98e"),rng.randf()*.56),0,rot)
		box(center+U*(h*.5-.039)-axis*(run/count*.5),Vector3(.086,.081,width+.018),Paint.SLATE,Color("b1a791"),1,rot)
	if not guard:return
	for k:float in [-1.,1.]:
		var offset:=side*k*(width*.5-.107)
		beam(a+offset+U*.179,end+offset+U*.179,.331,.361,Paint.SLATE,FOOT)
		beam(a+offset+U*.996,end+offset+U*.996,.158,.136,Paint.SLATE,ESTONE)
		var segments:=ceili(delta.length()/1.648)
		for j:int in segments+1:
			var foot:=a.lerp(end,float(j)/segments)+offset
			box(foot+U*.597,Vector3(.223,1.194,.223),Paint.SLATE,Color("a79785"))
			post(foot+U*1.255,.162,.147,Paint.SLATE,ESTONE,1)
			orb(foot+U*1.421,Vector3(.233,.245,.233),Paint.SLATE,FOOT,1)
		body((a+end)*.5+offset+U*.519,Vector3(delta.length(),1.128,.217),slope)

func gable(c:Vector3,length:float,depth:float,h:float,axis:Vector3=Vector3.RIGHT,roll:float=.346)->void:
	var side:=axis.cross(U)
	var sheet:=sample(2,c.x)
	var half:=length*.5
	var d:=depth*.5
	var cols:=maxi(9,ceili(length*.79))
	var color:=Color("4a5050").srgb_to_linear()
	var dark:=DARKWOOD.srgb_to_linear()
	dark.a=.78
	for k:float in [-1.,1.]:
		var prev:=Vector3.ZERO
		for j:int in 6:
			var v:=float(j)*.2
			for i:int in cols+1:
				var t:=float(i)/cols*2.-1.
				var flare:=roll*pow(absf(t),4.)
				var q:=c+side*k*d*(1.-v)+axis*t*half+U*(h*v*(.59+.41*v)+flare*(1.-v))
				var normal:Vector3=(U+side*k*h/d*(.59+.82*v)-axis*t*flare*.43).normalized()
				sheet.add(q,Vector2(t*half,v*sqrt(d*d+h*h)),normal,color)
				if j>0 and i>0:
					var idx:=sheet.points.size()-1
					sheet.cell(idx-cols-2,idx-cols-1,idx,idx-1,k<0.)
				if j==0:
					if i>0:
						beam(prev,q,.163,.177,Paint.METAL,TILE)
						beam(prev-U*.181,q-U*.181,.114,.198,Paint.WOOD,DARKWOOD,1)
					prev=q
				if i==0 or i==cols:
					if j>0:
						var before:=sheet.points[sheet.points.size()-cols-2]
						beam(before+U*.076,q+U*.076,.226,.162,Paint.METAL,TILE)
		var outside:=c+axis*half*k
		var idx:=sheet.points.size()
		sheet.add(outside+side*d-U*.051,Vector2(0,0),axis*k,dark)
		sheet.add(outside-side*d-U*.051,Vector2(depth,0),axis*k,dark)
		sheet.add(outside+U*h,Vector2(d,h),axis*k,dark)
		sheet.indices.append_array(PackedInt32Array([idx,idx+1,idx+2]))
		for j:int in 3:
			var q:=outside+U*(h+.137+j*.121)+axis*k*(.092*j)
			box(q,Vector3(.275-j*.056,.157,.224-j*.031),Paint.METAL,TILE)
	box(c-U*.112,Vector3(length,.229,depth),Paint.CEDAR,DARKWOOD,0,Basis(axis,U,side))
	beam(c-axis*(half+.149)+U*h,c+axis*(half+.149)+U*h,.304,.287,Paint.CARVE,TILE)
	beam(c-axis*(half+.246)+U*(h+.164),c+axis*(half+.246)+U*(h+.164),.186,.106,Paint.METAL,Color("5a554a"),1)

func band(p:Vector3,length:float,h:float,c:Color=TEAL,axis:Vector3=Vector3.RIGHT,pattern:bool=true)->void:
	var n:=axis.cross(U)
	var rot:=Basis(axis,U,n)
	box(p,Vector3(length,h,.221),Paint.CARVE,c,0,rot)
	for k:float in [-1.,1.]:
		box(p+U*(h*.43*k),Vector3(length+.077,.048,.255),Paint.METAL,GILT,1,rot)
	if not pattern:return
	var count:=maxi(2,roundi(length/1.38))
	for j:int in count:
		var q:=p+axis*((j+.5)*length/count-length*.5)
		box(q,Vector3(h*.417,h*.417,.26),Paint.METAL,GILT,1,rot*Basis(Vector3.BACK,PI*.25))
		box(q,Vector3(h*.253,h*.253,.287),Paint.ENAMEL,RED,1,rot*Basis(Vector3.BACK,PI*.25))

func rosette(c:Vector3,r:float,n:Vector3=Vector3.BACK,petals:int=8)->void:
	if r>.787:
		carving.ornament(c,r,n,petals)
		return
	var tangent:Vector3=U.cross(n).normalized() if absf(n.y)<.9 else Vector3.RIGHT
	var second:=n.cross(tangent)
	var orient:=Basis(Quaternion(U,n))
	post(c,r,.062,Paint.METAL,GILT,1,orient)
	post(c+n*.041,r*.923,.041,Paint.ENAMEL,TEAL,1,orient)
	for j:int in petals:
		var a:=TAU*float(j)/petals
		var dir:=tangent*cos(a)+second*sin(a)
		var q:=c+n*.082+dir*r*.526
		var rot:=Basis(dir,n.cross(dir),n)
		orb(q,Vector3(.656*r,.307*r,.091),Paint.METAL,GILT,2,rot)
	post(c+n*.087,r*.246,.087,Paint.ENAMEL,RED,1,orient)

func panels(p:Vector3,width:float,h:float,axis:Vector3=Vector3.RIGHT,opening:float=.55)->void:
	var n:=axis.cross(U)
	var rot:=Basis(axis,U,n)
	box(p+U*h*.5,Vector3(width,h,.157),Paint.CEDAR,DARKWOOD,0,rot)
	box(p+U*h*.59+n*.094,Vector3(width-.233,h*.554,.077),Paint.GLASS,ECRU,0,rot,opening)
	box(p+U*h*.17+n*.086,Vector3(width-.189,h*.254,.078),Paint.CARVE,FIR,0,rot)
	for j:int in 5:
		box(p+U*h*.5+axis*(width*(j*.25-.5))+n*.171,Vector3(.079,h,.079),Paint.WOOD,DARKWOOD,1,rot)
	for v:float in [.034,.298,.871,.981]:
		box(p+U*h*v+n*.179,Vector3(width,.102,.092),Paint.WOOD,FIR,1,rot)
