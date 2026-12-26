extends Node3D
## 京张铁路关沟段 · 青龙桥站
## Surveyed alignment resampled at one metre. Railhead height is the datum
## for both bogies and track meshes. The historic switchback shares its tail.
const UP:=Vector3.UP
const SIDE:=.7175
const WHITE:=Color(.989,.971,.855)
const INK:=Color(.092,.084,.073)
const RUST:="track_web"
const CROWN:="track_rail"
const STONE:="track_ashlar"
const BALLAST:="track_gravel"
const CREAM:="track_cream"
const SLATE:="track_slate"
const WINE:="track_wine"
const TEAL:="track_truss"
const COACH_BLUE:="coach_blue"
const GLASS:="coach_glass"
const CAB:="coach_white"
const SPACING:=11.78
const UNIT:=5
const LIMIT:=920.

var w:CampusWorld
var ground
var mats:Dictionary={}
var lines:Array[PackedVector3Array]=[]
var has_faces:=PackedVector3Array()
var trains:Array=[]
var rng:=RandomNumberGenerator.new()
var arch:=preload("res://scripts/north_wall.gd").new()
var rail_root:Node3D

static func build(world:CampusWorld,north)->void:
	var builder:=new()
	builder._init_assets(world,north)
	builder._build()
	builder.free()

static func install(world:CampusWorld,north):
	var runner:=new()
	runner._init_assets(world,north)
	runner.name="JingzhangTrains"
	world.add_child(runner)
	runner._spawn()
	return runner

func _init_assets(world:CampusWorld,north)->void:
	w=world
	ground=north
	rng.seed=19090428
	mats=w.mats.d.duplicate()
	var list:Array=JSON.parse_string(FileAccess.get_file_as_string("res://assets/jingzhang.bin"))
	for section:Array in list:
		var line:=PackedVector3Array()
		for p:Array in section:line.append(Vector3(p[0],p[1],p[2]))
		lines.append(line)
	_solid(RUST,Color(.319,.214,.162),.76,.35)
	_solid(CROWN,Color(.58,.613,.638),.31,.82)
	_solid(WINE,Color(.477,.099,.039),.51,.095)
	_solid(TEAL,Color(.166,.265,.246),.61,.447)
	_solid(CREAM,Color(.87,.827,.723),.81,.01)
	_solid(COACH_BLUE,Color(.043,.266,.603),.33,.25)
	_solid(CAB,Color(.883,.893,.884),.284,.294)
	_solid(GLASS,Color(.055,.102,.133),.112,.512)
	_copy(BALLAST,"asphalt",Color(.94,.907,.813))
	_copy(STONE,"main_stone_dark",Color(.761,.735,.684))
	_copy(SLATE,"main_stone",Color(.794,.832,.816))

func _copy(key:String,other:String,tint:Color)->void:
	var m:Material=mats[other].duplicate()
	if m is StandardMaterial3D:
		m.albedo_color=tint
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
	mats[key]=m

func _solid(key:String,c:Color,rough:float,metal:float)->void:
	var m:=StandardMaterial3D.new()
	m.roughness=rough
	m.metallic=metal
	m.albedo_color=c
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	mats[key]=m

func _group(g:Geo,name_:String,limit:float,shadows:=true)->void:
	var m:=g.commit(rail_root,name_,shadows)
	if m:m.visibility_range_end=limit

func _tag(text:String,p:Vector3,yaw:float,size:float,c:Color,limit:=118.)->void:
	var l:=w._label(rail_root,text,p,size,c,"serif_bold",yaw)
	l.visibility_range_end=limit

func _yaw(t:Vector3)->float:
	return atan2(-t.z,t.x)

func _right(t:Vector3)->Vector3:
	return Vector3(-t.z,0.,t.x).normalized()

func _ground(p:Vector3,offset:float=0.)->Vector3:
	return Vector3(p.x,ground.height(p.x,p.z)+offset,p.z)

func _hit(a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	has_faces.append_array(PackedVector3Array([a,b,c,a,c,d]))

func _collider()->void:
	if has_faces.is_empty():return
	var body:=StaticBody3D.new()
	body.name="RailwaySurface"
	body.position=has_faces[0].round()
	var shape:=ConcavePolygonShape3D.new()
	for i in has_faces.size():has_faces[i]-=body.position
	shape.backface_collision=true
	shape.set_faces(has_faces)
	has_faces=PackedVector3Array()
	var c:=CollisionShape3D.new()
	c.shape=shape
	body.add_child(c)
	w.colliders_root.add_child(body)

func _build()->void:
	var start:=Time.get_ticks_msec()
	rail_root=Node3D.new()
	rail_root.name="Jingzhang"
	w.buildings_root.add_child(rail_root)
	var paths:Array[PackedVector2Array]=[]
	for k in lines.size():
		var line:=PackedVector2Array()
		for p:Vector3 in lines[k]:line.append(Vector2(p.x,p.z))
		paths.append(line)
		_track(k,lines[k])
	w.map_data.railway=paths
	_portals()
	_qinglongqiao()
	_station_extras()
	_overlook()
	_collider()
	print("[Jingzhang] ",lines.size()," sections, ",Time.get_ticks_msec()-start," ms")

func _bridge(id:int,i:int)->bool:
	match id:
		0:return (i>=936 and i<1000) or (i>=2438 and i<2518) or (i>=2810 and i<2883) or (i>=3044 and i<3090)
		2:return i>=40 and i<201
		3:return i>=130 and i<168
	return false

func _covered(id:int,i:int)->bool:
	match id:
		0:return i>=1671 and i<1757
		4:return i>=15 and i<57
	return false

func _track(id:int,line:PackedVector3Array)->void:
	var civil:=Geo.new(mats)
	var rail:=Geo.new(mats)
	var detail:=Geo.new(mats)
	var run:=.17
	for i in line.size()-1:
		var a:=line[i]
		var b:=line[i+1]
		var d:=b-a
		var f:=(d).normalized()
		var r:=_right(line[i+1]-line[maxi(0,i-1)])
		var s:=_right(line[mini(i+2,line.size()-1)]-line[i])
		var bridge:=_bridge(id,i)
		var covered:=_covered(id,i)
		var blade:=id==2 and i<22
		var overlap:=id==2 and i<6
		var lo:=a-UP*.248
		var hi:=b-UP*.248
		var span:=1.945 if not blade else 1.74
		if blade:
			lo.y-=.022
			hi.y-=.022
		# The rails are narrow, with a brown web under the polished crown.
		if not covered and not overlap:
			civil.quad(BALLAST,lo-r*span,hi-s*span,hi+s*span,lo+r*span)
			_hit(a-r*span,b-s*span,b+s*span,a+r*span)
			for sign_:float in [-1.,1.]:
				var side_a:=r*sign_
				var side_b:=s*sign_
				var p:=lo+side_a*span
				var q:=hi+side_b*span
				if bridge:
					var u:=p+side_a*.34
					var v:=q+side_b*.34
					civil.quad(SLATE,p,q,v,u)
					civil.quad(TEAL,u,v,v-UP*.812,u-UP*.812)
					civil.quad(SLATE,u,v,v+UP*.13,u+UP*.13)
					var j:=u-side_a*.163
					var k:=v-side_b*.163
					rail.cyl_between(TEAL,j+UP*1.026,k+UP*1.026,.041,6)
					rail.cyl_between(TEAL,j+UP*.583,k+UP*.583,.032,5)
					rail.cyl_between(TEAL,j,j+UP*1.073,.038,6)
					_hit(j,k,k+UP*1.26,j+UP*1.26)
				else:
					var u:=_ground(p+side_a*.661,-.464)
					var v:=_ground(q+side_b*.661,-.464)
					var foot:=p+side_a*.399-UP*.315
					var toe:=q+side_b*.399-UP*.315
					civil.quad(BALLAST,p,q,toe,foot)
					civil.quad(STONE,foot,toe,v,u)
					if not blade:
						_hit(p+UP*.248,q+UP*.248,v,u)
				var x:=a+side_a*SIDE
				var y:=b+side_b*SIDE
				rail.quad(CROWN,x-side_a*.038,y-side_b*.038,y+side_b*.038,x+side_a*.038)
				for j:float in [-1.,1.]:
					var u:=x+side_a*j*.035
					var v:=y+side_b*j*.035
					rail.quad(RUST,u,v,v-UP*.16,u-UP*.16)
			if bridge:
				civil.quad(TEAL,lo-r*2.285-UP*.811,lo+r*2.285-UP*.811,hi+s*2.285-UP*.811,hi-s*2.285-UP*.811)
				if i%14==0 and ground.road_distance(a.x,a.z)>11.87:
					_pier(civil,a,f)
				if id==2 and i>=78 and i<194:_truss(rail,a,b,r,s,i)
		if not covered and not blade:
			var yaw:=_yaw(f)
			while run<d.length():
				var p:=a+f*run
				detail.box("rail_concrete",Vector3(.206,.137,2.557),p-UP*.192,yaw)
				if id!=0 or i%3==0:
					for j:float in [-1.,1.]:
						detail.box("bronze_dark",Vector3(.184,.05,.272),p+_right(f)*j*SIDE-UP*.133,yaw)
				run+=.661
			if not bridge and i%68==32:
				var p:=_ground(a-r*3.331)
				if ground.road_distance(p.x,p.z)>10. and id==0:
					_milepost(detail,p,_yaw(f),i)
		elif i%2==0:run=.18
		run=maxf(0.,run-d.length())
		if i%126==125 or i==line.size()-2:
			_group(civil,"Embankment",787.)
			_group(rail,"Rails",432.)
			_group(detail,"Sleepers",112.,false)
			civil=Geo.new(mats)
			rail=Geo.new(mats)
			detail=Geo.new(mats)
			_collider()

func _pier(g:Geo,p:Vector3,dir:Vector3)->void:
	var base:=_ground(p,-1.66)
	var h:=p.y-base.y
	if h<1.63:return
	var yaw:=_yaw(dir)
	g.push_tr(base,yaw)
	g.box(STONE,Vector3(1.723,h-1.01,2.757),UP*(h-1.01)*.5)
	g.box(SLATE,Vector3(2.246,.398,4.186),UP*(h-1.196))
	g.box(STONE,Vector3(1.947,.341,3.317),UP*(h-1.48))
	g.box(SLATE,Vector3(2.121,1.2,3.196),UP*.879)
	g.pop()
	w._add_box_collider(base+UP*(h-1.01)*.5,Vector3(1.723,h-1.01,2.757),yaw)

func _truss(g:Geo,a:Vector3,b:Vector3,r:Vector3,s:Vector3,i:int)->void:
	# riveted through-girder over the mountain road
	var top:=4.547
	for j:float in [-1.,1.]:
		var u:=a+r*j*2.19
		var v:=b+s*j*2.19
		var base:=u-UP*.56
		var end:=v-UP*.56
		g.cyl_between(TEAL,u+UP*top,v+UP*top,.166,6)
		g.cyl_between(TEAL,base,end,.126,6)
		if (i-78)%4==0:
			g.cyl_between(TEAL,u+UP*top,base,.117,6)
			g.cyl_between(TEAL,u+UP*top,a-r*j*2.19+UP*top,.107,6)
		var t:=absf(float((i-78)%8-4)*.25)
		var t1:=absf(float((i-77)%8-4)*.25)
		g.cyl_between(TEAL,base.lerp(u+UP*top,t),end.lerp(v+UP*top,t1),.094,6)

func _milepost(g:Geo,p:Vector3,yaw:float,i:int)->void:
	g.box("white_stone",Vector3(.38,1.368,.188),p+UP*.318,yaw)
	g.box("sign_red",Vector3(.393,.075,.195),p+UP*.796,yaw)
	_tag(str(41+roundi(i*.00455)),p+UP*.561+Basis(UP,yaw).z*.101,yaw,.167,INK,47.)

func _portals()->void:
	for spec:Array in [[0,1671,1,"居庸关隧道"],[0,1757,-1,"居庸关隧道"],[2,210,1,"八达岭隧道"],[4,15,1,"青龙桥隧道"],[4,57,-1,"青龙桥隧道"],[3,0,-1,"京包线"]]:
		var line:=lines[int(spec[0])]
		var i:=int(spec[1])
		var sign_:=int(spec[2])
		var p:=line[i]
		var out:=line[i-4*sign_]-p
		var yaw:=atan2(out.x,out.z)
		var frame:=Transform3D(Basis(UP,yaw),p)
		_tunnel(frame,str(spec[3]),spec[0]!=0)
	for which:int in [0,1,3,4]:
		var line:=lines[which]
		var p:=line[0] if which==0 else line[-1]
		var dir:=line[1]-line[0] if which==0 else line[-2]-line[-1]
		_stop(Transform3D(Basis(UP,atan2(dir.x,dir.z)),p))

func _stop(tf:Transform3D)->void:
	var g:=Geo.new(mats)
	g.push(tf)
	for s:float in [-SIDE,SIDE]:
		g.cyl_between(RUST,Vector3(s,0.,1.48),Vector3(s,.865,.55),.123,6)
		g.cyl_between(RUST,Vector3(s,0.,-.22),Vector3(s,.865,.55),.122,6)
	g.box(WINE,Vector3(2.02,.267,.215),Vector3(0,.95,.55))
	g.box(CREAM,Vector3(.53,.253,.229),Vector3(0,.95,.55))
	g.pop()
	_group(g,"BufferStop",130.)

func _tunnel(tf:Transform3D,title:String,cap:bool)->void:
	var g:=Geo.new(mats)
	var yaw:=tf.basis.get_euler().y
	g.push(tf)
	g.push_tr(Vector3(0,0,-1.53))
	arch._vault(g,STONE,SLATE,2.435,2.49,2.16,6.14,3.19,.397,21,-1.5)
	g.pop()
	for side:float in [-1.,1.]:
		var pier:=Vector3(3.638*side,2.01,-1.53)
		g.box(STONE,Vector3(2.406,8.26,3.19),pier)
		g.box(SLATE,Vector3(.577,7.73,3.363),Vector3(side*4.589,2.286,-1.529))
		g.box(SLATE,Vector3(.689,.284,3.56),Vector3(side*4.588,5.637,-1.529))
		g.box(BALLAST,Vector3(.849,.657,3.697),Vector3(side*4.588,.274,-1.529))
		w._add_box_collider(tf*pier,Vector3(2.403,8.26,3.19),yaw)
		var wing:=Vector3(side*5.973,1.12,-1.3)
		g.box(STONE,Vector3(3.352,5.54,1.25),wing,side*.87)
		g.box(SLATE,Vector3(3.35,.15,1.39),wing+UP*2.793,side*.87)
		w._add_box_collider(tf*wing,Vector3(3.29,5.39,1.25),yaw+side*.87)
		g.box(RUST,Vector3(.066,.167,4.14),Vector3(side*SIDE,-.087,-2.))
		g.box(CROWN,Vector3(.081,.024,4.14),Vector3(side*SIDE,-.009,-2.))
	g.box(STONE,Vector3(9.73,.312,3.454),Vector3(0.,6.227,-1.53))
	g.box(SLATE,Vector3(10.08,.211,3.54),Vector3(0.,6.43,-1.53))
	g.box(STONE,Vector3(3.49,.951,.224),Vector3(0.,5.557,.148))
	g.box("white_stone",Vector3(3.31,.806,.242),Vector3(0.,5.557,.158))
	_tag(title,tf*Vector3(0.,5.54,.286),yaw,.422,INK,139.)
	g.box(BALLAST,Vector3(5.223,.546,4.4),Vector3(0.,-.459,-2.168))
	g.box("black_iron",Vector3(5.118,5.56,.124),Vector3(0.,2.127,-3.224))
	w._add_box_collider(tf*Vector3(0.,2.13,-3.18),Vector3(5.06,5.51,.214),yaw)
	if cap:
		for i in 9:
			var x:=(i-4.)*1.47
			var q:=Vector3(x,2.64-absf(x)*.264,-6.17+rng.randf_range(-1.,.71))
			# Layer irregular scanned rock instead of smooth primitives at cuts.
			if w.planting:
				for shelf in 4:
					var u:=q+UP*(shelf*1.647-2.543)+Vector3(rng.randf_range(-.63,.631),0.,rng.randf_range(-.94,.87))
					w.planting.place(6,tf*u,rng.randf_range(4.51,6.09),-90.,rng.randf_range(.78,1.15))
			if i%2==0:
				var tree:=MeshInstance3D.new()
				tree.mesh=Arch.tree_mesh(w.mats,"pine",true)
				tree.position=tf*(q+UP*2.719)
				tree.rotation.y=rng.randf_range(-PI,PI)
				tree.scale=Vector3.ONE*rng.randf_range(.736,1.086)
				tree.visibility_range_end=396.
				rail_root.add_child(tree)
	g.pop()
	if w.planting:
		for side:float in [-1.,1.]:
			for j in 7:
				var foot:=_ground(tf*Vector3(side*rng.randf_range(5.84,9.741),0,rng.randf_range(-4.716,2.76)))
				if ground.road_distance(foot.x,foot.z)>11.:
					w.planting.place(6,foot-UP*.215,rng.randf_range(1.87,4.77),-90.,rng.randf_range(.683,1.29))
	_group(g,"Tunnel",677.)

func _station_frame()->Transform3D:
	var line:=lines[1]
	return Transform3D(Basis(UP,_yaw(line[85]-line[31])),line[52]+UP*.411)

func _platform(g:Geo,tf:Transform3D,x0:float,x1:float,z0:float,z1:float,edge:bool)->void:
	var width:=x1-x0
	var depth:=z1-z0
	var p:=Vector3((x1+x0)*.5,0.,(z0+z1)*.5)
	g.box(STONE,Vector3(width,7.15,depth),p-UP*3.733)
	g.box("plaza",Vector3(width,.186,depth),p-UP*.093)
	if edge:
		g.box("line_white",Vector3(width,.141,.292),Vector3(p.x,-.067,z1-.106))
		g.box("line_yellow",Vector3(width,.017,.108),Vector3(p.x,.006,z1-.882))
		g.box("tactile",Vector3(width,.019,.333),Vector3(p.x,.007,z1-1.121))
	w._add_box_collider(tf*(p-UP*3.534),Vector3(width,7.064,depth),tf.basis.get_euler().y)

func _brick_arch(g:Geo,p:Vector3,r:float,spring:float,rise:float,door:bool)->void:
	# Segmental relieving arch with a fanlight and a beaded timber surround.
	g.push_tr(p)
	var y0:=.05 if door else .93
	g.box("wood_dark",Vector3(2.*r+.049,spring-y0+.042,.082),Vector3(0,(spring+y0)*.5,.031))
	g.box(WINE,Vector3(2.*r,spring-y0,.115),Vector3(0,(spring+y0)*.5,.074))
	var y1:=.949 if door else 1.039
	g.box(GLASS,Vector3(2.*r-.171,spring-y1-.067,.128),Vector3(0,(spring+y1)*.5,.094))
	g.box(WINE,Vector3(.079,spring-y0,.177),Vector3(0,(spring+y0)*.5,.127))
	for s:float in [-1.,1.]:
		g.box(SLATE,Vector3(.156,spring-y0,.179),Vector3(s*(r+.08),(spring+y0)*.5,.052))
		g.box(WINE,Vector3(.037,spring-y1,.094),Vector3(s*r*.509,(spring+y1)*.5,.122))
		g.box(CREAM,Vector3(.247,.135,.274),Vector3(s*(r+.082),spring-.029,.084))
		if door:
			g.box("wood_dark",Vector3(r-.103,.694,.051),Vector3(s*r*.5,.505,.142))
			g.box(WINE,Vector3(r-.19,.596,.07),Vector3(s*r*.5,.505,.142))
			g.cyl("bronze_gold",.017,.017,.258,Vector3(s*.142,1.03,.182),6)
	for j in 3:
		var t:=lerpf(y1,spring,.251*(j+1))
		g.box(WINE,Vector3(2.*r-.134,.038,.087),Vector3(0,t,.129))
	g.box(WINE,Vector3(2.*r,.086,.187),Vector3(0,spring,.121))
	var center:=Vector3(0,spring,.109)
	for i in 13:
		var angle:=PI*float(i)/13.
		var b:=PI*float(i+1)/13.
		var u:=Vector3(cos(angle),sin(angle),0)
		var v:=Vector3(cos(b),sin(b),0)
		var a0:=center+Vector3(r*u.x,rise*u.y,0)
		var a1:=center+Vector3(r*v.x,rise*v.y,0)
		var inset:=Vector3.BACK*.067
		g.tri(GLASS,center,a0,a1)
		g.cyl_between(WINE,a0+inset,a1+inset,.038,6)
		var h:=.22 if i==6 else .165
		g.quad(CREAM if i%3==0 else SLATE,a0+inset,a1+inset,a1+inset+v*h,a0+inset+u*h)
		if i in [2,4,6,7,9,11]:g.cyl_between(WINE,center+inset,a0+inset,.026,5)
	if not door:g.box(CREAM,Vector3(2.*r+.492,.135,.326),Vector3(0,y0-.044,.103))
	g.pop()

func _station_building(g:Geo,tf:Transform3D,post:bool)->void:
	var yaw:=tf.basis.get_euler().y
	var span:=5.62 if post else 12.247
	var height:=4.16
	var depth:=3.69
	g.push(tf)
	g.box(STONE,Vector3(span*2.,height,depth*2.),UP*height*.5)
	g.box(SLATE,Vector3(span*2.+.217,.585,depth*2.+.208),UP*.322)
	g.box(CREAM,Vector3(span*2.+.261,.13,depth*2.+.288),UP*.651)
	g.box(SLATE,Vector3(span*2.+.211,.22,depth*2.+.243),UP*3.673)
	g.box(STONE,Vector3(span*2.+.119,.108,depth*2.+.16),UP*3.5)
	Arch.roof(g,span*2.,depth*2.,height,5.941,"red_brick_dark",STONE,.294,.185)
	for side:float in [-1.,1.]:
		g.box(STONE,Vector3(.482,.938,depth*2.+.312),Vector3(side*span,height-.078,0.))
		for j in 7:
			g.box(STONE,Vector3(.493,.36,.68),Vector3(side*span,height+.514,(j-3)*1.137))
		for sign_:float in [-1.,1.]:
			g.box(SLATE,Vector3(.501,4.38,.441),Vector3(span*side,2.185,sign_*depth))
			g.box(CREAM,Vector3(.538,.192,.534),Vector3(span*side,3.97,sign_*depth))
			for j in 9:g.box(STONE,Vector3(.581,.16,.499),Vector3(span*side,.94+j*.263,sign_*depth))
		g.box(STONE,Vector3(.754,2.02,.712),Vector3(side*(span-2.376),5.16,.952))
		g.box(CREAM,Vector3(.931,.14,.83),Vector3(side*(span-2.376),6.146,.952))
		g.cyl("bronze_black",.184,.203,.337,Vector3(side*(span-2.376),6.187,.952),9)
		for j in 2:
			g.push_tr(Vector3(side*span,0.,j*3.4-1.7),PI*.5*side)
			_brick_arch(g,Vector3.ZERO,.611,2.351,.569,false)
			g.pop()
	# Projecting three-bay entrance, castellated crest and station sign.
	var wing:=2.31 if post else 4.022
	g.box(STONE,Vector3(2.*wing,4.576,.771),Vector3(0.,2.289,depth+.286))
	var face:=depth+.681
	g.box(SLATE,Vector3(2.*wing+.293,.235,.948),Vector3(0.,3.452,depth+.315))
	for side:float in [-1.,1.]:
		g.box(SLATE,Vector3(.377,4.712,.861),Vector3(side*wing,2.357,depth+.364))
		g.box(CREAM,Vector3(.487,.193,.973),Vector3(side*wing,4.656,depth+.364))
	var bays:=1 if post else 3
	for j in bays:
		var x:=(j-(bays-1)*.5)*2.51
		_brick_arch(g,Vector3(x,0.,face),.874,2.344,.72,true)
	for s:float in [-1.,1.]:
		var count:=1 if post else 3
		for i in count:
			var x:=lerpf(wing,span,(float(i)+.5)/count)*s
			_brick_arch(g,Vector3(x,0.,depth+.008),.651,2.359,.569,false)
			if not post:
				g.box(STONE,Vector3(.241,3.179,.261),Vector3(x+1.147*s,1.992,depth+.057))
	for j in 8:
		g.box(STONE,Vector3(wing*.134,.328,.734),Vector3(wing*(j-3.5)*.251,4.727,depth+.312))
	g.box(SLATE,Vector3(2.*wing+.201,.135,.872),Vector3(0.,4.529,depth+.364))
	var panel:=Vector3(0.,4.133,face+.137)
	g.box(CREAM,Vector3(4.39,1.332,.197),panel)
	g.box("white_stone",Vector3(4.201,1.166,.223),panel)
	if not post:
		_tag("橋  龍  青",tf*(panel+Vector3(0,.174,.127)),yaw,.435,INK,147.)
		_tag("CHINGLUNGCHIAO",tf*(panel+Vector3(0,-.319,.127)),yaw,.194,INK,81.)
	else:
		_tag("青龙桥邮局",tf*(panel+Vector3(0,.145,.127)),yaw,.363,INK,97.)
		_tag("POST OFFICE",tf*(panel+Vector3(0,-.311,.127)),yaw,.174,INK,68.)
	g.pop()
	w._add_box_collider(tf*Vector3(0.,2.068,0.),Vector3(2.*span,4.14,7.561),yaw)
	w._add_box_collider(tf*Vector3(0.,1.96,depth+.435),Vector3(2.*wing,3.923,1.08),yaw)

func _clock(g:Geo,tf:Transform3D)->void:
	g.push(tf)
	g.box("black_iron",Vector3(.093,.112,1.252),Vector3(0.,3.318,.568))
	g.cyl_between("black_iron",Vector3(0.,2.69,0.),Vector3(0.,3.317,.913),.037,7)
	for s:float in [-1.,1.]:
		g.push_tr(Vector3(0.,2.887,1.053),s*PI*.5)
		g.cyl_between("black_iron",Vector3.ZERO,Vector3.BACK*.098,.389,36)
		g.cyl_between(CREAM,Vector3.BACK*.092,Vector3.BACK*.104,.347,36)
		for i in 12:
			g.push_tr(Vector3.ZERO,0.,0.,i*TAU/12.)
			g.box("bronze_black",Vector3(.014,.069,.014),Vector3(0.,.294,.113))
			g.pop()
		g.box("bronze_black",Vector3(.026,.237,.014),Vector3(.081,.079,.12),0.,0.,-.798)
		g.box("bronze_black",Vector3(.016,.294,.014),Vector3(-.024,-.144,.12),0.,0.,-.16)
		g.pop()
	g.pop()

func _rail_bell(g:Geo,tf:Transform3D)->void:
	# Original warning bell was a piece of rail suspended on two iron links.
	g.push(tf)
	for s:float in [-1.,1.]:
		g.cyl_between("bronze_black",Vector3(s*.56,2.72,0.),Vector3(s*.56,2.72,.554),.048,7)
		g.cyl_between("bronze",Vector3(s*.56,2.72,.507),Vector3(s*.56,2.183,.507),.017,6)
	g.box(RUST,Vector3(1.683,.144,.056),Vector3(0.,2.149,.507))
	g.box(RUST,Vector3(1.683,.038,.131),Vector3(0.,2.217,.507))
	g.box(RUST,Vector3(1.683,.046,.09),Vector3(0.,2.081,.507))
	g.pop()

func _statue(g:Geo,tf:Transform3D)->void:
	# A cast bronze railway memorial on a granite plinth.
	g.push(tf)
	for spec:Array in [[1.964,.143,0.],[1.721,.191,.143],[1.597,.158,.334],[1.306,1.637,.492],[1.403,.139,2.129],[1.527,.107,2.268]]:
		g.box(SLATE,Vector3(spec[0],spec[1],spec[0]),UP*(float(spec[2])+float(spec[1])*.5))
	g.box(STONE,Vector3(.529,1.42,.089),Vector3(0,1.303,.667))
	_tag("詹\n天\n佑\n先\n生",tf*Vector3(0,1.305,.724),tf.basis.get_euler().y,.143,INK,47.)
	g.push_tr(UP*2.375)
	for s:float in [-1.,1.]:
		var foot:=Vector3(s*.156,.054,s*.094)
		var knee:=Vector3(s*.127,.57,.045)
		var pelvis:=Vector3(s*.107,1.,0.)
		g.blob("bronze_black",foot+Vector3.BACK*.047,Vector3(.111,.095,.201),10,6)
		g.cyl_between("bronze",foot,knee,.123,10)
		g.cyl_between("bronze",knee,pelvis,.143,10)
		g.blob("bronze",knee,Vector3(.122,.148,.129),8,5)
		var shoulder:=Vector3(s*.272,1.508,0.)
		var elbow:=Vector3(s*.346,1.241,.041)
		var wrist:=Vector3(s*.311,.949,.123)
		if s<0:
			elbow.z=.215
			wrist=Vector3(-.216,1.558,.287)
		g.blob("bronze",shoulder,Vector3(.131,.137,.146),10,6)
		g.cyl_between("bronze",shoulder,elbow,.111,10)
		g.cyl_between("bronze",elbow,wrist,.097,10)
		g.blob("bronze",elbow,Vector3(.121,.119,.123),9,5)
		g.blob("bronze_gold",wrist,Vector3(.076,.107,.079),8,5)
		if s>0.:g.cyl_between("bronze_dark",wrist,wrist+Vector3(.068,-.374,.154),.056,8)
	g.blob("bronze",Vector3(0.,1.292,0.),Vector3(.32,.476,.219),14,9)
	g.cyl("bronze",.23,.303,.376,UP*.836,12)
	g.cyl("bronze_dark",.118,.129,.176,UP*1.61,12)
	g.blob("bronze",UP*1.829,Vector3(.157,.206,.18),16,10)
	g.blob("bronze_dark",Vector3(0.,1.924,-.036),Vector3(.173,.144,.178),12,7)
	g.blob("bronze",Vector3(0.,1.824,.181),Vector3(.036,.066,.027),8,5)
	g.blob("bronze_dark",Vector3(0.,1.766,.171),Vector3(.094,.021,.029),10,5)
	g.pop()
	g.pop()
	w._add_box_collider(tf.origin+UP,Vector3(1.57,2.153,1.57),tf.basis.get_euler().y)

func _lantern(g:Geo,tf:Transform3D)->void:
	g.push(tf)
	g.cyl("black_iron",.171,.207,.445,Vector3.ZERO,9)
	g.cyl("black_iron",.057,.112,2.768,UP*.416,10)
	g.cyl("bronze_gold",.093,.13,.109,UP*2.711,10)
	for s:float in [-1.,1.]:
		g.cyl_between("black_iron",UP*2.804,Vector3(s*.533,3.105,0),.035,8)
		g.cyl_between("black_iron",UP*3.063,Vector3(s*.611,3.113,0),.041,8)
		var v:=Vector3(s*.546,3.071,0.)
		g.cyl("bronze_black",.137,.062,.107,v,7)
		g.cyl("lamp_glass",.157,.116,.276,v+UP*.107,7)
		g.cyl("black_iron",.043,.214,.141,v+UP*.383,7)
		g.cyl("bronze_black",.016,.047,.092,v+UP*.521,7)
	g.pop()
	w._add_cyl_collider(tf.origin+UP*1.544,.117,3.078)

func _signal(g:Geo,p:Vector3,dir:Vector3,green:bool)->void:
	var yaw:=atan2(dir.x,dir.z)
	g.push_tr(p,yaw)
	g.box(STONE,Vector3(.729,.478,.644),UP*.038)
	g.cyl("steel_gray",.057,.095,3.07,UP*.268,9)
	g.box("bronze_black",Vector3(.484,1.398,.232),UP*3.076)
	for k in 3:
		var center:=UP*(2.637+k*.429)
		g.cyl_between("black_iron",center,center+Vector3.BACK*.238,.193,14)
		var color:="sig_off"
		if green and k==2:color="sig_green"
		elif not green and k==1:color="sig_red"
		g.cyl_between(color,center+Vector3.BACK*.221,center+Vector3.BACK*.277,.138,16)
		g.box("black_iron",Vector3(.407,.041,.423),center+Vector3(0,.192,.257),0.,.136)
	g.pop()

func _qinglongqiao()->void:
	var g:=Geo.new(mats)
	var tf:=_station_frame()
	var yaw:=tf.basis.get_euler().y
	g.push(tf)
	_platform(g,tf,-30.,43.,-17.22,-1.866,true)
	g.box(STONE,Vector3(37.,3.751,.416),Vector3(25.,1.769,-16.92))
	# Hand laid edging stones, raised platform name board, railings.
	for x:float in [1.039,7.018]:
		g.cyl("black_iron",.049,.062,2.595,Vector3(x,0,-4.373),8)
	g.box("sign_blue",Vector3(6.707,1.32,.173),Vector3(4.029,2.153,-4.379))
	g.box("sign_white",Vector3(6.56,1.197,.192),Vector3(4.029,2.154,-4.379))
	g.box("sign_blue",Vector3(6.47,.289,.212),Vector3(4.029,1.736,-4.379))
	_tag("青 龙 桥",tf*Vector3(4.029,2.448,-4.267),yaw,.339,INK,96.)
	_tag("Qinglongqiao",tf*Vector3(4.029,2.049,-4.267),yaw,.133,INK,76.)
	_tag("居庸关              八达岭",tf*Vector3(4.029,1.733,-4.259),yaw,.149,WHITE,57.)
	for i in range(-29,44,3):
		if i in [-26,-23]:continue
		g.cyl(TEAL,.038,.052,1.083,Vector3(i,0,-16.94),7)
		if i<41:
			for h:float in [.35,.95]:g.cyl_between(TEAL,Vector3(i,h,-16.94),Vector3(i+3.,h,-16.94),.036,6)
	# Postal box and notice case.
	g.cyl("sign_green",.263,.264,1.298,Vector3(18.266,.041,-6.01),16)
	g.cyl("sign_green",.266,.324,.129,Vector3(18.266,1.339,-6.01),16)
	g.box("bronze_black",Vector3(.292,.082,.077),Vector3(18.266,1.14,-5.754))
	_tag("邮政",tf*Vector3(18.266,.837,-5.737),yaw,.103,WHITE,34.)
	g.box("wood_dark",Vector3(2.386,1.32,.109),Vector3(26.17,1.638,-6.99))
	g.box(CREAM,Vector3(2.26,1.23,.119),Vector3(26.17,1.638,-6.99))
	for i in 2:g.box("wood_mid",Vector3(.119,2.117,.132),Vector3(25.174+i*1.986,1.057,-7.029))
	_tag("京张铁路  ·  关沟段",tf*Vector3(26.17,2.031,-6.916),yaw,.117,INK,49.)
	_tag("青龙桥车站\n一九〇九年通车",tf*Vector3(26.17,1.535,-6.916),yaw,.141,INK,39.)
	g.pop()
	var station:=tf.translated_local(Vector3(-7.49,0.,-11.645))
	var post:=tf.translated_local(Vector3(16.419,0.,-11.52))
	_station_building(g,station,false)
	_station_building(g,post,true)
	_clock(g,station.translated_local(Vector3(4.194,0,4.106)))
	_rail_bell(g,station.translated_local(Vector3(-4.432,0,4.127)))
	_statue(g,tf.translated_local(Vector3(-24.715,0.,-8.313)))
	for x:float in [-28.57,-19.18,-.23,9.757,21.979,34.3,41.215]:
		_lantern(g,tf.translated_local(Vector3(x,0.,-3.74)))
		if w.planting:
			var v:=tf*Vector3(x+.631,0.,-4.127)
			w.planting.pot(v.x,v.z,v.y,.857)
	if w.planting:
		for x:float in [-27.008,-20.433,-14.41,2.823,7.778,23.036,29.119,34.]:
			w.planting.place(4,tf*Vector3(x,.016,-6.417),2.037,yaw,.932)
	_signals(g)
	_group(g,"Qinglongqiao",537.)

func _signals(g:Geo)->void:
	for setup:Array in [[0,3374,1],[0,3572,1],[1,27,-1],[2,25,1],[2,190,-1],[3,258,1],[3,333,-1]]:
		var line:=lines[int(setup[0])]
		var i:=int(setup[1])
		var d:=(line[i+1]-line[i-1]).normalized()
		var p:=line[i]+_right(d)*2.46*int(setup[2])
		if p.distance_to(_ground(p))<2.25:_signal(g,_ground(p),-d*int(setup[2]),i%2==0)

func _stairs(g:Geo,a:Vector3,b:Vector3,right:Vector3)->void:
	var high:=a
	var low:=b
	if a.y<b.y:
		high=b
		low=a
	var n:=maxi(1,ceili((high.y-low.y)/.164))
	var h:=(high.y-low.y)/n
	var offset:=(low-high)/n
	offset.y=0.
	var width:=right.length()*2.
	var yaw:=_yaw(right)
	for i in n:
		var center:=high+offset*(i+.5)-UP*(i+.5)*h
		g.box(SLATE,Vector3(width,h+.014,offset.length()+.018),center-UP*.073,yaw)
	for s:float in [-1.,1.]:
		var p:=a+s*right
		var q:=b+s*right
		g.quad(STONE,p,q,q-UP*1.738,p-UP*7.13)
		g.cyl_between(TEAL,p+UP*.964,q+UP*.964,.052,7)
		for j in 8:
			var c:=p.lerp(q,float(j)/7.)
			g.cyl(TEAL,.033,.033,.964,c,7)
	_hit(a-right,b-right,b+right,a+right)

func _station_extras()->void:
	var tf:=_station_frame()
	var g:=Geo.new(mats)
	var yaw:=tf.basis.get_euler().y
	_stairs(g,tf*Vector3(43.,0.,-5.27),_ground(tf*Vector3(54.34,0.,-5.27),-.021),tf.basis.z*1.373)
	_stairs(g,tf*Vector3(-24.,0.,-17.221),_ground(tf*Vector3(-24.,0.,-24.824),-.04),tf.basis.x*1.423)
	for k in 7:
		var base:=tf*Vector3(-30.+k*10.13,0.,-14.4)
		if k>3:base+=UP*1.416
		var p:=_ground(base+tf.basis.z*(-9.),.151)
		var q:=_ground(base+tf.basis.z*(-11.7),.151)
		if k!=0:
			var house:=Transform3D(tf.basis,Vector3(q.x,p.y+.27,q.z))
			g.push(house)
			g.box(STONE,Vector3(8.67,7.65,5.159),UP*(-.944))
			Arch.roof(g,8.67,5.159,2.875,4.39,"roof_tile_dark",STONE,.385,.148)
			g.box("wood_dark",Vector3(1.476,2.216,.155),Vector3(0.,1.113,2.592))
			for side:float in [-1.,1.]:
				g.box(WINE,Vector3(1.75,1.31,.165),Vector3(2.578*side,1.445,2.591))
				for j in 4:g.box(GLASS,Vector3(.333,1.024,.173),Vector3(2.578*side+(j-1.5)*.39,1.473,2.602))
			g.pop()
			w._add_box_collider(house.origin-UP*.944,Vector3(8.67,7.65,5.159),yaw)
	if w.planting:
		for j in 150:
			var p:=tf*Vector3(rng.randf_range(-35.,49.),0.,rng.randf_range(7.61,14.3))
			if j%10==0:w.planting.place(6,_ground(p,-.267),rng.randf_range(1.82,3.71),-90.,.752)
			else:w.planting.place(rng.randi_range(0,3),_ground(p),rng.randf_range(.49,.977))
	var trees:=[Arch.tree_mesh(w.mats,"pine"),Arch.tree_mesh(w.mats,"blossom")]
	for j in 22:
		var p:=tf*Vector3(-27.+float(j%11)*6.307,0.,rng.randf_range(11.,17.) if j<11 else rng.randf_range(-21.,-19.06))
		if j==11 or j==12 or j in [0,1,2,3]:continue
		var obj:=MeshInstance3D.new()
		obj.mesh=trees[0 if j%3==0 else 1]
		obj.position=_ground(p,-.21)
		obj.rotation.y=rng.randf_range(-PI,PI)
		obj.scale=Vector3.ONE*rng.randf_range(.828,1.197)
		obj.visibility_range_end=278.
		rail_root.add_child(obj)
	_group(g,"Depot",462.)
	var west:=Geo.new(mats)
	var center:=lines[3][lines[3].size()-76]
	var station_west:=Transform3D(Basis(UP,_yaw(lines[3][-41]-lines[3][-96])),center+UP*.58)
	var wy:=station_west.basis.get_euler().y
	west.push(station_west)
	_platform(west,station_west,-21.21,22.71,-11.69,-2.034,true)
	west.box(STONE,Vector3(15.224,3.79,5.932),Vector3(0.,1.846,-8.515))
	west.push_tr(Vector3(0.,0.,-8.515))
	Arch.roof(west,15.224,5.932,3.69,5.27,"roof_tile_gray",STONE,.347,.123)
	west.pop()
	for i in 7:
		_brick_arch(west,Vector3((i-3)*2.124,0.,-5.542),.731,2.144,.449,i==3)
	west.box("white_stone",Vector3(4.131,.691,.201),Vector3(0.,3.253,-5.349))
	_tag("青 龙 桥 西",station_west*Vector3(0.,3.252,-5.228),wy,.389,INK,133.)
	west.pop()
	w._add_box_collider(station_west*Vector3(0.,1.77,-8.515),Vector3(15.224,3.7,5.932),wy)
	_group(west,"QinglongqiaoWest",553.)


# Reduced five-unit sightseeing set. The two driving cabs are mirror images,
# so the driver changes ends at Qinglongqiao without turning the train around.
func _truck(g:Geo,x:float)->void:
	var c:=Vector3(x,0.,0.)
	g.box("bronze_black",Vector3(2.112,.288,1.831),c+UP*.487)
	for i:float in [-1.,1.]:
		var center:=c+Vector3(i*.711,.321,0.)
		g.cyl_between("black_iron",center+Vector3.BACK*.99,center-Vector3.BACK*.99,.093,8)
		for s:float in [-1.,1.]:
			var axle:=center+Vector3.BACK*s*SIDE
			g.cyl_between("steel_gray",axle-Vector3.BACK*.064,axle+Vector3.BACK*.064,.323,14)
			g.cyl_between("black_iron",axle-Vector3.BACK*s*.088,axle-Vector3.BACK*s*.061,.349,14)
			g.box("black_iron",Vector3(.282,.196,.182),center+Vector3.BACK*s*.977)
			g.cyl_between("steel_gray",center+Vector3.BACK*s*1.011,center+Vector3.BACK*s*1.092,.082,9)
			g.cyl("steel_gray",.068,.068,.186,axle+Vector3(.154,.054,s*.273),7)
	for s:float in [-1.,1.]:
		g.box("car_gray",Vector3(2.16,.107,.121),c+Vector3(0.,.367,s*.998))
		g.box("black_iron",Vector3(1.712,.088,.119),c+Vector3(0.,.561,s*.989))

func _nose_point(angle:float,row:int)->Vector3:
	var y:float=[.523,.682,.908,1.248,1.407,1.566,1.618,1.694,1.983,2.164,2.848,3.032,3.159,3.206][row]
	var length:float=[5.016,5.402,5.52,5.666,5.693,5.724,5.73,5.713,5.616,5.512,4.646,4.278,3.756,3.196][row]
	var width:float=[1.038,1.138,1.207,1.239,1.241,1.241,1.241,1.241,1.239,1.224,1.178,1.061,.783,.41][row]
	return Vector3(3.136+(length-3.136)*cos(angle),y,width*sin(angle))

func _nose_normal(angle:float,row:int)->Vector3:
	var across:=_nose_point(angle+.006,row)-_nose_point(angle-.006,row)
	var lift:=_nose_point(angle,mini(13,row+1))-_nose_point(angle,maxi(0,row-1))
	return lift.cross(across).normalized()

func _driving_end(g:Geo)->void:
	var intervals:=48
	for j in 13:
		for i in intervals:
			var a:=-PI*.5+PI*i/intervals
			var b:=-PI*.5+PI*(i+1)/intervals
			var p:=_nose_point(a,j)
			var q:=_nose_point(b,j)
			var r:=_nose_point(a,j+1)
			var s:=_nose_point(b,j+1)
			var finish:=CAB
			if j in [4,7]:finish=COACH_BLUE
			elif j<2:finish="car_gray"
			elif j in [9,10] and i>=9 and i<=38:finish=GLASS
			# Neighbouring rings share their normals even across the stripe.
			var surface:=g._tool(finish+"|raw")
			var normals:=[_nose_normal(a,j),_nose_normal(b,j),_nose_normal(b,j+1),_nose_normal(a,j+1)]
			var verts:=[p,q,s,r]
			for v:int in [0,1,2,0,2,3]:
				surface.set_normal(normals[v])
				surface.set_uv(Vector2.ZERO)
				surface.add_vertex(verts[v])
			if j==9 and i in [9,24,39]:g.cyl_between("black_iron",p,r,.027,6)
			if j==9 and i>=9 and i<=38:g.cyl_between("black_iron",p,q,.029,6)
			if j==10 and i>=9 and i<=38:g.cyl_between("black_iron",r,s,.023,6)
	for side:float in [-1.,1.]:
		var a:=Vector3(5.351,2.185,.531*side)
		g.cyl_between("black_iron",a,a+Vector3(.094,.027,-.286*side),.016,6)
		g.cyl_between("steel_gray",a+Vector3(.112,.035,-.313*side),a+Vector3(-.096,.181,-.134*side),.012,6)
		var p:=Vector3(5.225,1.377,.748*side)
		var dir:=Vector3(.57,0.,.821*side)
		g.cyl_between("black_iron",p-dir*.104,p+dir*.153,.177,13)
		g.cyl_between("chrome",p+dir*.147,p+dir*.175,.143,13)
		g.cyl_between(GLASS,p+dir*.17,p+dir*.182,.107,12)
		g.cyl_between("black_iron",p-UP*.319,p-UP*.319+dir*.107,.073,10)
		g.box("steel_gray",Vector3(.272,.051,.329),Vector3(5.496,.837,.362*side))
	g.box("black_iron",Vector3(.373,.264,.528),Vector3(5.581,.821,0.))
	g.box("steel_gray",Vector3(.217,.154,.338),Vector3(5.786,.834,0.))
	g.blob(COACH_BLUE,Vector3(5.623,1.969,0.),Vector3(.029,.124,.143),12,7)
	g.box(CAB,Vector3(.049,.05,.154),Vector3(5.661,1.989,0.))
	g.box(CAB,Vector3(.049,.097,.037),Vector3(5.662,1.936,0.))

func _direction_lamps(leading:bool)->ArrayMesh:
	var g:=Geo.new(mats)
	for s:float in [-1.,1.]:
		var p:=Vector3(5.225,1.377,.748*s)
		var d:=Vector3(.57,0.,.821*s)
		if leading:g.cyl_between("lamp_glass",p+d*.182,p+d*.189,.102,12)
		else:g.cyl_between("sig_red",p-UP*.319+d*.107,p-UP*.319+d*.117,.059,10)
	return g.to_mesh()

func _car_mesh(driving:bool)->ArrayMesh:
	var g:=Geo.new(mats)
	var x0:=-5.6
	var x1:=3.136 if driving else 5.6
	var center:=(x0+x1)*.5
	var length:=x1-x0
	var ys:=[.523,.682,.908,1.248,1.407,1.566,1.618,1.694,1.983,2.164,2.848,3.032,3.159,3.206]
	var zs:=[1.038,1.138,1.207,1.239,1.241,1.241,1.241,1.241,1.239,1.224,1.178,1.061,.783,.41]
	for sign_:float in [-1.,1.]:
		for j in 13:
			var a:=Vector3(x0,ys[j],float(zs[j])*sign_)
			var b:=Vector3(x1,a.y,a.z)
			var c:=Vector3(x0,ys[j+1],float(zs[j+1])*sign_)
			var d:=Vector3(x1,c.y,c.z)
			var finish:=COACH_BLUE if j in [4,7] else CAB
			if j<2:finish="car_gray"
			g.quad(finish,a,b,d,c)
		if driving:
			for i in 3:
				var x:=-4.16+i*1.427
				g.box(GLASS,Vector3(1.179,.701,.047),Vector3(x,2.374,sign_*1.217),0.,-sign_*.063)
				for j in 6:
					g.box("steel_gray",Vector3(1.153,.029,.059),Vector3(x,2.118+j*.106,sign_*(1.232-j*.004)),0.,-sign_*.061)
				g.box("black_iron",Vector3(1.033,.179,.058),Vector3(x,1.127,sign_*1.222))
			g.box("car_silver",Vector3(.855,1.979,.056),Vector3(.718,1.858,sign_*1.226))
			g.box(CAB,Vector3(.79,1.9,.065),Vector3(.718,1.858,sign_*1.232))
			g.box(GLASS,Vector3(.633,.698,.092),Vector3(.718,2.359,sign_*1.226))
			g.box(GLASS,Vector3(1.437,.722,.056),Vector3(2.311,2.411,sign_*1.211),0.,-sign_*.066)
			g.box("chrome",Vector3(.046,.253,.07),Vector3(.436,1.679,sign_*1.269))
			g.box(COACH_BLUE,Vector3(.749,.15,.081),Vector3(.718,1.49,sign_*1.242))
		else:
			for i in 8:
				var x:=(i-3.5)*1.037
				g.box("car_gray",Vector3(.929,.902,.087),Vector3(x,2.312,sign_*1.201),0.,-sign_*.062)
				g.box(GLASS,Vector3(.849,.811,.091),Vector3(x,2.317,sign_*1.207),0.,-sign_*.062)
				g.box("steel_blue",Vector3(.784,.036,.095),Vector3(x,2.628,sign_*1.192),0.,-sign_*.062)
			for j:float in [-1.,1.]:
				var x:=4.851*j
				g.box("steel_gray",Vector3(.968,1.974,.075),Vector3(x,1.837,sign_*1.217))
				g.box(CAB,Vector3(.901,1.918,.081),Vector3(x,1.843,sign_*1.22))
				g.box(COACH_BLUE,Vector3(.901,.147,.083),Vector3(x,1.49,sign_*1.227))
				g.box(GLASS,Vector3(.555,.746,.097),Vector3(x,2.315,sign_*1.222))
				g.box("steel_gray",Vector3(.182,.051,.097),Vector3(x-.25,1.793,sign_*1.244))
				g.box("bronze_black",Vector3(.946,.113,.209),Vector3(x,.824,sign_*1.178))
		if driving and sign_>0.:continue
		var rear:=x0 if sign_<0. else x1
		g.box(CAB,Vector3(.114,2.382,2.362),Vector3(rear,1.874,0.))
		g.box(GLASS,Vector3(.599,1.867,1.283),Vector3(rear,1.77,0.))
		for i in 4:
			g.box("black_iron",Vector3(.055,1.932,1.386),Vector3(rear+sign_*i*.09,1.775,0.))
		g.box("bronze_black",Vector3(.596,.184,.379),Vector3(rear,.671,0.))
	g.box(CAB,Vector3(length,.067,.831),Vector3(center,3.176,0.))
	g.box("bronze_black",Vector3(length,.209,1.883),Vector3(center,.548,0.))
	for x:float in [-3.824,3.824]:_truck(g,x)
	for x:float in [-1.22,0.,1.22]:
		g.box("car_gray",Vector3(1.146,.362,1.757),Vector3(x,.415,0.))
	if driving:
		_driving_end(g)
		for fan:float in [-4.21,-2.674,-1.135]:
			g.cyl("steel_gray",.567,.603,.106,Vector3(fan,3.17,0.),18)
			g.cyl("black_iron",.48,.48,.069,Vector3(fan,3.226,0.),18)
			for j in 6:g.box("steel_gray",Vector3(.75,.027,.03),Vector3(fan,3.308,(j-2.5)*.121))
	else:
		for j:float in [-1.,1.]:
			g.box("car_silver",Vector3(1.71,.176,1.117),Vector3(j*3.451,3.197,0.))
			for i in 5:g.box("steel_gray",Vector3(1.336,.024,.065),Vector3(j*3.451,3.293,(i-2.)*.138))
	return g.to_mesh()

var paths:Array[PackedVector3Array]=[]

func _spawn()->void:
	var lower:=lines[0].duplicate()
	var upper:=lines[2].duplicate()
	upper.reverse()
	for j in range(1,lines[1].size()):
		lower.append(lines[1][j])
		upper.append(lines[1][j])
	paths=[lower,upper]
	var engine:=_car_mesh(true)
	var coach:=_car_mesh(false)
	var lamps:=[_direction_lamps(true),_direction_lamps(false)]
	# The local turnback and the two valley services occupy disjoint blocks.
	for train in 3:
		var stock:=Node3D.new()
		stock.name="S2_"+str(train+1)
		add_child(stock)
		var cars:Array[Node3D]=[]
		for j in UNIT:
			var unit:=MeshInstance3D.new()
			var driving:=j==0 or j==UNIT-1
			unit.mesh=engine if driving else coach
			unit.visibility_range_end=LIMIT
			stock.add_child(unit)
			cars.append(unit)
			if driving:
				for k in 2:
					var light:=MeshInstance3D.new()
					light.mesh=lamps[k]
					light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					light.visibility_range_end=333.
					unit.add_child(light)
				for side:float in [-1.,1.]:
					var decal:=w._label(unit,"长 城 号",Vector3(-2.66,1.825,1.252*side),.174,Color(.085,.173,.293),"serif_bold",PI if side<0 else 0.)
					decal.visibility_range_end=86.
				var badge:=w._label(unit,"和 谐",Vector3(5.751,1.48,0.),.122,WHITE,"title",PI*.5)
				badge.visibility_range_end=64.
			else:
				for side:float in [-1.,1.]:
					var decal:=w._label(unit,"市郊铁路    S2",Vector3(0.,1.171,1.256*side),.138,Color(.124,.211,.368),"sans_bold",PI if side<0 else 0.)
					decal.visibility_range_end=59.
		var service:={root=stock,cars=cars,track=0,index=train,cursor=[819.,2599.,lower.size()-50.][train],speed=0.,dwell=7.5 if train==2 else 0.,sign=1.}
		trains.append(service)
		_position(service,true)
	# The baked world owns its static materials. Drop temporary references.
	mats.clear()
	set_process(true)

func _sample(path:PackedVector3Array,t:float)->Vector3:
	var k:=clampi(floori(t),0,path.size()-2)
	return path[k].lerp(path[k+1],t-k)

func _position(train:Dictionary,force:=false)->void:
	var path:=paths[int(train.track)]
	var camera:=get_viewport().get_camera_3d()
	var show:=force or (camera and camera.global_position.distance_squared_to(_sample(path,train.cursor))<LIMIT*LIMIT)
	if train.root.visible!=show:train.root.visible=show
	if not show:return
	var coupler:=Vector3.ZERO
	for j in UNIT:
		var car:Node3D=train.cars[j]
		if j==0 or j==UNIT-1:
			var leading:bool=(j==0)==(train.sign>0.)
			car.get_child(0).visible=leading
			car.get_child(1).visible=not leading
		var at:float=train.cursor+((UNIT-1)*.5-j)*SPACING
		var head:=_sample(path,at+3.824)
		var tail:=_sample(path,at-3.824)
		var t:=(head-tail).normalized()
		if j>0:
			# Pull following cars up to the preceding coupler on tight curves.
			var front_hitch:=(head+tail)*.5+t*(SPACING*.5)
			at+=clampf((coupler-front_hitch).dot(t),-1.77,1.77)
			head=_sample(path,at+3.824)
			tail=_sample(path,at-3.824)
			t=(head-tail).normalized()
		coupler=(head+tail)*.5-t*(SPACING*.5)
		var s:=_right(t)
		var basis:=Basis(t,s.cross(t).normalized(),s)
		if j==UNIT-1:basis=Basis(-basis.x,basis.y,-basis.z)
		car.transform=Transform3D(basis,(head+tail)*.5)
		car.visible=(at> -4.5) and not (train.track==0 and at>1679. and at<1748.)

func _advance(train:Dictionary,delta:float)->void:
	if train.dwell>0.:
		train.dwell=maxf(0.,train.dwell-delta)
		if train.dwell<=0.:
			if train.index==2 and train.sign>0.:
				# Both approaches use the same platform tail. Change references
				# only with the full train stopped beyond the points.
				train.track=1-train.track
				train.cursor=float(paths[int(train.track)].size())-50.
			train.sign=-train.sign
		return
	var low:float=[36.,1805.,-37. if train.track==1 else 3186.][int(train.index)]
	var high:float=[1714.,3090.,paths[int(train.track)].size()-50.][int(train.index)]
	var dest:=high if train.sign>0. else low
	var remaining:=absf(dest-train.cursor)
	var cruise:=10.7 if train.index==2 else 16.8
	var goal:=minf(cruise,sqrt(2.38*remaining))
	train.speed=move_toward(train.speed,goal,delta*1.37)
	var step:float=train.speed*delta
	if remaining<=maxf(.006,step):
		train.cursor=dest
		train.speed=0.
		train.dwell=8.7 if train.index==2 and train.sign>0. else 4.2
	else:
		train.cursor+=train.sign*step

func _process(delta:float)->void:
	# A focus change can produce a very large frame delta.
	var dt:=clampf(delta,0.,.125)
	for train:Dictionary in trains:
		_advance(train,dt)
		_position(train)

func _overlook()->void:
	# A raised viewpoint opposite the station, accessed from the east slope.
	var tf:=_station_frame().translated_local(Vector3(-18.,1.747,10.092))
	var g:=Geo.new(mats)
	g.push(tf)
	g.box(STONE,Vector3(10.669,6.351,6.953),UP*(-3.294))
	g.box(SLATE,Vector3(10.844,.223,7.136),UP*(-.121))
	g.box("plaza",Vector3(10.757,.042,7.051),UP*(-.022))
	for k in 3:
		var radius:=5.17 if k!=1 else 3.313
		var depth:=3.313 if k!=1 else 5.17
		g.push_tr(Vector3.ZERO,float(k)*PI*.5)
		var n:=8 if k!=1 else 5
		for j in n+1:
			var x:=lerpf(-radius,radius,float(j)/n)
			g.cyl("bronze_black",.038,.047,1.01,Vector3(x,0.,-depth),8)
			g.cyl("bronze_gold",.059,.052,.066,Vector3(x,.929,-depth),8)
		for h:float in [.223,.487,.749,.987]:
			g.cyl_between("bronze_black",Vector3(-radius,h,-depth),Vector3(radius,h,-depth),.032 if h<.9 else .046,6)
		g.pop()
		var a:=tf*(Basis(UP,float(k)*PI*.5)*Vector3(-radius,0.,-depth))
		var b:=tf*(Basis(UP,float(k)*PI*.5)*Vector3(radius,0.,-depth))
		_hit(a,b,b+UP*1.04,a+UP*1.04)
	g.pop()
	w._add_box_collider(tf.origin-UP*3.23,Vector3(10.781,6.455,7.029),tf.basis.get_euler().y)
	_stairs(g,tf*Vector3(5.445,0.,0.),_ground(tf*Vector3(13.866,0.,0.),-.057),tf.basis.z*1.479)
	if w.planting:
		for x:float in [-4.514,4.515]:
			var v:=tf*Vector3(x,.01,-2.638)
			w.planting.pot(v.x,v.z,v.y,.859)
		w.planting.place(4,tf*Vector3(-.771,.018,2.315),2.228,tf.basis.get_euler().y+PI,.963)
	_group(g,"Overlook",333.)
