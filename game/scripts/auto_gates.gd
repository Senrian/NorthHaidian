extends Node3D
## Moving portals attach after the cached city has been loaded.
## Local +Z is outside. The open fraction controls both mesh and physics.
const CLEARANCE_TIME:=1.1
const CARDINAL_X:=Vector3.RIGHT
const CARDINAL_Z:=Vector3.BACK
const IRON:="black_iron"
const METAL:="gate_steel"
const RED:="gate_lacquer"
const TRIM:="gate_gold"

class Link:
	var node:StaticBody3D
	var origin:Vector3
	var travel:Vector3
	var rotation:Vector3
	func apply(f:float)->void:
		node.transform=Transform3D(Basis.from_euler(rotation*f),origin+travel*f)
		node.force_update_transform()

class Scissors:
	var body:StaticBody3D
	var struts:MultiMesh
	var posts:MultiMesh
	var width:float
	var side:float
	var count:int
	var box:BoxShape3D
	var collider:CollisionShape3D
	func apply(f:float)->void:
		var pitch:=lerpf((width-.126)/count,.101,f)
		var rise:=sqrt(.68*.68-pitch*pitch)
		var reach:=pitch*count
		var turn:=atan2(rise,pitch)
		collider.position.x=-side*(reach+.063)*.5
		box.size=Vector3(reach+.218,1.03,.285)
		collider.force_update_transform()
		for i in count+1:
			var x:float=-side*pitch*i
			posts.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(x,0,0)))
			if i==count:break
			for j in 4:
				var sign:float=1. if j%2==0 else -1.
				var b:=Basis(Vector3.BACK,sign*turn)
				var mid:=Vector3(x-pitch*.5*side,.422 if j<2 else .778,sign*.075)
				struts.set_instance_transform(i*4+j,Transform3D(b,mid))

class Portal:
	var id:String
	var root:Node3D
	var entry:Vector3
	var half_width:float
	var probe:float
	var seconds:float
	var links:Array[Link]=[]
	var concertinas:Array[Scissors]=[]
	var green:Array[MeshInstance3D]=[]
	var red:Array[MeshInstance3D]=[]
	var clear:=0.
	var fraction:=0.
	var applied:=-1.
	func apply()->void:
		if applied==fraction:return
		var f:=smoothstep(0.,1.,fraction)
		for l in links:l.apply(f)
		for wing in concertinas:wing.apply(f)
		if applied<0. or (applied>=.84)!=(fraction>=.84):
			for l in green:l.visible=fraction>=.84
			for l in red:l.visible=fraction<.84
		applied=fraction

var _player:PlayerController
var _portals:Dictionary={}
var _paint:Dictionary={}
var _slider_mesh:ArrayMesh
var _post_mesh:ArrayMesh

static func install(w:CampusWorld,player:PlayerController):
	var obj:=new()
	obj.name="AutomaticGates"
	obj.process_physics_priority=-32
	obj._player=player
	w.add_child(obj)
	obj._build(w.mats.d)
	return obj

func gate_ids()->Array:
	return _portals.keys()

func center(id:String)->Vector3:
	return _portals[id].root.global_position

func axis(id:String)->Vector3:
	return _portals[id].entry

func probe_height(id:String)->float:
	return _portals[id].probe

func openness(id:String)->float:
	return smoothstep(0.,1.,_portals[id].fraction)

func _physics_process(dt:float)->void:
	advance(dt)

func advance(dt:float)->void:
	var pos:=_player.global_position
	var velocity:=_player.velocity
	for gate:Portal in _portals.values():
		var local:=gate.root.to_local(pos)
		var normal:=absf(local.z)
		var across:=absf(local.x)
		var engaged:=gate.fraction>0.
		var level:=absf(local.y)<3.25 and not _player.flying
		var near:=across<gate.half_width+1.28 and normal<9.6
		var keep:=engaged and normal<13.9 and across<gate.half_width+3.2
		# At riding speed, predict whether the current course crosses the opening.
		var approaching:=false
		if level and not near and not keep and normal<43.:
			var v:=gate.root.global_basis.transposed()*velocity
			if local.z*v.z<0. and absf(v.z)>2.:
				var eta:=-local.z/v.z
				approaching=eta<gate.seconds+.61 and absf(local.x+v.x*eta)<gate.half_width+1.9
		if level and (near or keep or approaching):
			gate.clear=CLEARANCE_TIME
			gate.fraction=minf(1.,gate.fraction+dt/gate.seconds)
			# A teleport or resumed game may put the player directly in the sweep.
			if normal<3.35 and across<gate.half_width+.63:gate.fraction=1.
		elif gate.clear>0.:
			gate.clear=maxf(0.,gate.clear-dt)
		else:
			gate.fraction=maxf(0.,gate.fraction-dt/1.42)
		gate.apply()

func _painted(key:String,color:Color,metal:float,rough:float)->void:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.metallic=metal
	m.roughness=rough
	_paint[key]=m

func _build(source:Dictionary)->void:
	_paint=source.duplicate()
	_painted(RED,Color("9d3023"),.065,.425)
	_painted("gate_aged",Color("922d24"),.07,.47)
	_painted(TRIM,Color("d6a34f"),.55,.34)
	_painted(METAL,Color("acb3b0"),.68,.295)
	_painted("gate_signal",Color("e65c28"),.08,.43)
	_painted("gate_strip",Color("e9ece8"),.2,.34)
	_painted("gate_warn",Color("b33624"),.12,.29)
	var west:=_gate("tsinghua_west",Vector3(-176.,0.,12.),CARDINAL_X,1.79,1.3,1.03)
	_iron(west,2.86,12)
	var south:=_gate("tsinghua_south",Vector3(0.,0.,128.),-CARDINAL_Z,9.08,1.33,1.31)
	_rail(south)
	var ymy:=_gate("ymy_east",Vector3(-225.7,0.,-30.),-CARDINAL_X,2.31,.80,.925)
	_concertina(ymy,5)
	var west_pku:=_gate("pku_west",Vector3(-164.,0.,230.),CARDINAL_X,1.67,1.25,1.1)
	_plinth(west_pku,.5,2.9,2.9,5.17,4.32)
	_wood(west_pku,.50,4.08,5,7,false)
	var north_pku:=_gate("pku_north",Vector3(-34.,0.,170.),CARDINAL_Z,3.02,1.25,1.19)
	_iron(north_pku,3.26,18)
	var palace:=_gate("summer_east",Vector3(-604.,0.,40.),-CARDINAL_X,1.78,1.34,1.16)
	_plinth(palace,.56,3.,2.8,7.1,4.56)
	_wood(palace,.56,4.45,9,9,true)
	var monastery:=_gate("zhengjue",Vector3(-534.,0.,185.65),-CARDINAL_Z,2.06,1.25,1.18)
	_plinth(monastery,.28,1.75,1.04,2.76,2.08)
	_wood(monastery,.28,4.5,5,5,false)
	_concertina(_gate("baiwang",Vector3(-1169.8,0.,90.),-CARDINAL_X,3.38,.8,1.),7)
	_boom(_gate("software",Vector3(-489.,0.,-523.5),-CARDINAL_Z,3.15,1.10,.89))
	for side:float in [-1.,1.]:
		var point:=Vector3(-769.+side*9.19,1.29,-2717.)
		_concertina(_gate("beihang_w" if side<0. else "beihang_e",point,-CARDINAL_Z,3.064,.8,.95),7)
	_posts(_gate("second_west",Vector3(-5.425,0.,80.),-CARDINAL_Z,1.22,.55,.73))
	_posts(_gate("second_east",Vector3(5.425,0.,80.),-CARDINAL_Z,1.22,.55,.73))
	for gate:Portal in _portals.values():gate.apply()

func _gate(key:String,position_m:Vector3,dir:Vector3,extent:float,h:float,opening:float)->Portal:
	var portal:=Portal.new()
	portal.id=key
	portal.root=Node3D.new()
	portal.root.name=key
	portal.entry=dir
	portal.half_width=extent
	portal.probe=h
	portal.seconds=opening
	portal.root.position=position_m
	portal.root.rotation.y=atan2(-dir.x,-dir.z)
	add_child(portal.root)
	_portals[key]=portal
	return portal

func _box(parent:Node3D,p:Vector3,size:Vector3)->CollisionShape3D:
	var shp:=BoxShape3D.new()
	shp.size=size
	var c:=CollisionShape3D.new()
	c.shape=shp
	c.position=p
	parent.add_child(c)
	return c

func _static(parent:Node3D)->StaticBody3D:
	var body:=StaticBody3D.new()
	body.collision_mask=2
	parent.add_child(body)
	return body

func _act(gate:Portal,origin:Vector3,travel:Vector3,turn:Vector3)->StaticBody3D:
	var item:=Link.new()
	item.origin=origin
	item.travel=travel
	item.rotation=turn
	item.node=StaticBody3D.new()
	item.node.position=origin
	item.node.collision_layer=1
	item.node.collision_mask=2
	gate.root.add_child(item.node)
	gate.links.append(item)
	return item.node

func _commit(g:Geo,parent:Node3D,key:String)->void:
	var mesh:=g.commit(parent,key)
	mesh.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	mesh.visibility_range_end=160.

func _plinth(gate:Portal,height:float,front:float,back:float,start:float,end:float)->void:
	var points:=PackedVector3Array()
	for x in [-2.24,2.24]:
		points.append(Vector3(x,-.1,start))
		points.append(Vector3(x,-.1,-end))
		points.append(Vector3(x,height,front))
		points.append(Vector3(x,height,-back))
	var ramp:=ConvexPolygonShape3D.new()
	ramp.points=points
	var c:=CollisionShape3D.new()
	c.shape=ramp
	_static(gate.root).add_child(c)

func _wood(gate:Portal,y:float,height:float,cols:int,rows:int,imperial:bool)->void:
	var trim:=TRIM if imperial else "bronze_gold"
	var width:=gate.half_width
	var jambs:=Geo.new(_paint)
	var full_h:=height+.08
	for s:float in [-1.,1.]:
		var side:=s*width
		var mid:=-s*width*.5
		var body:=_act(gate,Vector3(side,y+.029,0.),Vector3.ZERO,Vector3.UP*(-s*1.54))
		_box(body,Vector3(mid,height*.5,0.),Vector3(width+.023,height,.225))
		var g:=Geo.new(_paint)
		jambs.box("cinnabar_dark",Vector3(.224,full_h,.29),Vector3(side+s*.114,y+full_h*.5,0))
		for j in 3:
			var cy:=height*(.102+j*.398)
			jambs.cyl("bronze_dark",.096,.096,.23,Vector3(side,cy+y-.112,0.),12)
			jambs.cyl(trim,.086,.086,.042,Vector3(side,cy+y+.119,0),12)
			g.box("bronze",Vector3(.23,.116,.212),Vector3(-s*.112,cy,0))
		g.box("cinnabar_dark",Vector3(width-.006,height,.151),Vector3(mid,height*.5,0.))
		var seed:=4 if imperial else 7
		for j in seed:
			var x:=-s*((j+.5)*width/seed)
			g.box("gate_aged" if j%4==1 else RED,Vector3(width/seed-.003,height-.007,.177),Vector3(x,height*.5,0.))
		for xx in [-s*.068,-s*(width-.072)]:
			g.box("cinnabar",Vector3(.121,height,.195),Vector3(xx,height*.5,0))
		g.box("bronze",Vector3(width-.01,.149,.196),Vector3(mid,.109,0))
		g.box("bronze_gold",Vector3(width-.011,.018,.202),Vector3(mid,.183,0))
		for row in rows:
			var yy:=lerpf(.31,height-.185,float(row)/(rows-1))
			for col in cols:
				var xx:=-s*lerpf(.172,width-.173,float(col)/(cols-1))
				if absf(yy-1.48)<.25 and col>=cols-2:continue
				g.sphere(trim,.049 if imperial else .043,Vector3(xx,yy,.085),1.,9,5)
		for j in 4:
			var yy:=lerpf(.41,height-.28,j/3.)
			g.box("cinnabar_dark",Vector3(width-.023,.108,.134),Vector3(mid,yy,-.142))
			for xx in [-s*.194,-s*(width-.191)]:
				g.sphere("bronze_gold",.028,Vector3(xx,yy,-.203),1.,7,4)
		var knob:=Vector3(-s*(width-.241),1.486,.096)
		g.cyl_between("bronze",knob,knob+Vector3.BACK*.042,.166,16)
		g.cyl_between(trim,knob+Vector3.BACK*.042,knob+Vector3.BACK*.052,.132,12)
		for j in 10:
			var angle:=j*TAU/10.
			g.sphere(trim,.027,knob+Vector3(cos(angle)*.142,sin(angle)*.142,.061),1.,8,4)
		g.sphere("bronze_gold",.084,knob+Vector3.BACK*.101,1.,12,6)
		g.torus(trim,.135,.021,knob+Vector3(0,-.143,.149),Basis(Vector3.RIGHT,PI*.455),22,7)
		g.cyl_between("bronze",knob-Vector3.BACK*.142,knob-Vector3.BACK*.26,.064,12)
		g.torus("bronze_gold",.11,.015,knob+Vector3(0,-.105,-.242),Basis(Vector3.RIGHT,PI*.51),18,6)
		_commit(g,body,"LacqueredLeaf")
	jambs.box("cinnabar_dark",Vector3(width*2+.43,.218,.315),Vector3(0,y+height+.164,0))
	jambs.box("gold_soft",Vector3(width*2+.41,.035,.335),Vector3(0,y+height+.086,0.))
	_commit(jambs,gate.root,"PortalFrame")

func _bars(width:float,height:float,count:int,s:float,arched:bool)->ArrayMesh:
	var g:=Geo.new(_paint)
	var mid:=-s*width*.5
	for j in count+1:
		var k:=float(j)/count
		var x:=-s*lerpf(.048,width-.052,k)
		var h:=height+.208*smoothstep(0.,1.,k) if arched else height
		var d:=.081 if j==0 or j==count else .039
		g.box(IRON,Vector3(d,h-.071,d),Vector3(x,(h+.071)*.5,0))
		g.cyl("bronze_dark",.046,.047,.044,Vector3(x,h-.026,0),8)
		if arched:
			g.cyl(TRIM,.006,.041,.13,Vector3(x,h+.015,0),8)
		else:
			g.sphere("gold_soft",.044,Vector3(x,h+.037,0),1.,8,5)
		if j<count:
			var xx:=-s*lerpf(.048,width-.052,(j+.5)/count)
			if arched:
				g.torus("bronze_gold",.051,.012,Vector3(xx,height-.435,0),Basis(Vector3.RIGHT,PI*.5),12,5)
				g.cyl_between("bronze",Vector3(xx,height-.364,0),Vector3(xx,height-.308,0),.012,6)
				g.cyl_between("bronze",Vector3(xx,height-.492,0),Vector3(xx,height-.548,0),.012,6)
			else:
				g.cyl_between(IRON,Vector3(xx-.079,.23,0),Vector3(xx+.079,.492,0),.013,6)
				g.cyl_between(IRON,Vector3(xx-.079,.492,.018),Vector3(xx+.079,.23,.018),.013,6)
	for y:float in [.193,.542,1.09,height-.559,height-.307]:
		g.box(IRON,Vector3(width-.021,.071,.084),Vector3(mid,y,0))
	for y:float in [.215,height-.293]:
		g.box("bronze_gold",Vector3(width-.027,.018,.094),Vector3(mid,y,0))
	g.box("bronze_dark",Vector3(.117,.26,.118),Vector3(-s*(width-.081),1.18,0.))
	for z in [-.072,.072]:
		g.box("bronze_gold",Vector3(.162,.022,.035),Vector3(-s*(width-.141),1.241,z))
	return g.to_mesh()

func _mesh(body:Node3D,mesh:ArrayMesh)->void:
	var instance:=MeshInstance3D.new()
	instance.mesh=mesh
	instance.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	instance.visibility_range_end=140.
	body.add_child(instance)

func _iron(gate:Portal,height:float,count:int)->void:
	var g:=Geo.new(_paint)
	var w:=gate.half_width
	for s:float in [-1.,1.]:
		var body:=_act(gate,Vector3(s*w,.062,0),Vector3.ZERO,Vector3.UP*(-s*1.534))
		_box(body,Vector3(-s*w*.5,height*.5,0),Vector3(w+.023,height,.14))
		_mesh(body,_bars(w,height,count,s,true))
		g.box(IRON,Vector3(.13,height+.35,.16),Vector3(s*(w+.071),height*.5+.18,0))
		for y in [.324,1.29,height-.23]:
			g.cyl("bronze",.052,.052,.214,Vector3(s*w,y-.11,0),10)
			g.cyl(TRIM,.061,.061,.041,Vector3(s*w,y+.106,0),10)
	_commit(g,gate.root,"CastIronPivots")

func _rail(gate:Portal)->void:
	var g:=Geo.new(_paint)
	var w:=gate.half_width
	var panel:=w/3.
	# The south portal has three sliding panels on each side, on staggered rails.
	for j in 3:
		g.box("steel_gray",Vector3(w*2,.009,.059),Vector3(0,.068,.208*(j-1)))
	var base:=_static(gate.root)
	for s:float in [-1.,1.]:
		g.box(IRON,Vector3(.334,3.12,.64),Vector3(s*(w+.167),1.57,0))
		g.sphere(TRIM,.139,Vector3(s*(w+.167),3.15,0),1.08,12,6)
		_box(base,Vector3(s*(w+.167),1.57,0),Vector3(.334,3.12,.64))
		var mesh:=_bars(panel,2.681,17,s,false)
		for j in 3:
			var start:=s*panel*(j+1)
			var body:=_act(gate,Vector3(start,.051,.208*(j-1)),Vector3(s*(w-.094*(2-j))-start,0,0),Vector3.ZERO)
			_mesh(body,mesh)
			_box(body,Vector3(-s*panel*.5,1.36,0),Vector3(panel+.023,2.71,.12))
			var wheels:=Geo.new(_paint)
			for k in [.137,.853]:
				var p:=Vector3(-s*panel*k,.086,0)
				wheels.cyl_between(IRON,p-Vector3.BACK*.042,p+Vector3.BACK*.042,.081,12)
				wheels.cyl_between("steel_gray",p-Vector3.BACK*.046,p+Vector3.BACK*.046,.052,12)
			_commit(wheels,body,"RailRollers")
	_commit(g,gate.root,"RailAssembly")

func _signal(gate:Portal,p:Vector3,yaw:float)->void:
	# Separate UIs on both sides of a cabinet, visible at dusk as well.
	for k in 2:
		var g:=Geo.new(_paint)
		g.push_tr(p,yaw)
		if k==0:
			g.box("sig_red",Vector3(.137,.031,.007),Vector3(0,0,.004))
		else:
			for sx:float in [-1.,1.]:
				g.cyl_between("sig_green",Vector3(.056*sx,-.006,.006),Vector3(0,.048,.006),.012,7)
			g.cyl_between("sig_green",Vector3(0.,-.053,.006),Vector3(0,.05,.006),.012,7)
		g.pop()
		var mi:=g.commit(gate.root,"Go" if k else "Wait",false)
		mi.visibility_range_end=59.
		if k:gate.green.append(mi)
		else:gate.red.append(mi)

func _boom(gate:Portal)->void:
	var base:=_static(gate.root)
	var g:=Geo.new(_paint)
	var span:=gate.half_width
	for s:float in [-1.,1.]:
		var x:=span*s
		g.box("main_stone_dark",Vector3(.69,.156,1.51),Vector3(x,.106,-.085))
		g.box("gate_signal",Vector3(.389,1.19,.392),Vector3(x,.765,-.16))
		g.box(IRON,Vector3(.403,.052,.41),Vector3(x,1.376,-.16))
		g.box("steel_gray",Vector3(.411,.092,.411),Vector3(x,.216,-.16))
		_box(base,Vector3(x,.714,-.16),Vector3(.46,1.42,.415))
		for j in 6:
			g.box(IRON,Vector3(.198,.013,.006),Vector3(x,.412+.036*j,.039))
		g.cyl_between(IRON,Vector3(x,1.105,.033),Vector3(x,1.105,.157),.109,16)
		g.cyl_between(METAL,Vector3(x,1.105,.144),Vector3(x,1.105,.173),.064,14)
		g.box(IRON,Vector3(.19,.17,.032),Vector3(x,.887,.045))
		g.box(IRON,Vector3(.19,.17,.032),Vector3(x,.887,-.361))
		_signal(gate,Vector3(x,.887,.063),0)
		_signal(gate,Vector3(x,.887,-.379),PI)
		g.cyl("steel_gray",.054,.054,1.37,Vector3(x,.14,-.63),12)
		g.box("gate_strip",Vector3(.23,.197,.36),Vector3(x,1.51,-.56),0,.122)
		g.box(IRON,Vector3(.188,.156,.04),Vector3(x,1.488,-.379),0,.122)
		g.cyl_between("car_glass",Vector3(x,1.488,-.366),Vector3(x,1.487,-.35),.063,12)
		var arm:=Geo.new(_paint)
		var body:=_act(gate,Vector3(x,1.105,.107),Vector3.ZERO,Vector3.BACK*(-s*1.47))
		arm.box("gate_strip",Vector3(span-.011,.108,.061),Vector3(-x*.5,0,0))
		arm.box(IRON,Vector3(.39,.133,.073),Vector3(-s*.16,0,0))
		arm.box("steel_gray",Vector3(span-.021,.018,.065),Vector3(-x*.5,-.059,0.))
		for i in 7:
			arm.box("gate_warn",Vector3(.197,.103,.065),Vector3(-s*(.49+.396*i),0,0))
		_box(body,Vector3(-x*.5,0.,0.),Vector3(span+.032,.133,.097))
		_commit(arm,body,"BarrierArm")
		for i in 5:
			var px:=s*(span+1.32+i*1.92)
			g.cyl("steel_gray",.073,.079,1.02,Vector3(px,.055,-.17),12)
			g.cyl(METAL,.05,.088,.048,Vector3(px,1.073,-.17),10)
			g.cyl("gate_warn",.083,.083,.076,Vector3(px,.814,-.17),10)
			_box(base,Vector3(px,.55,-.17),Vector3(.151,1.1,.151))
	_commit(g,gate.root,"SmartBarrier")

func _posts(gate:Portal)->void:
	var base:=Geo.new(_paint)
	for x in [-.912,0.,.912]:
		base.cyl(IRON,.186,.186,.027,Vector3(x,.054,0),24)
		base.cyl(METAL,.159,.159,.011,Vector3(x,.078,0),24)
		base.cyl(IRON,.119,.119,.012,Vector3(x,.083,0),24)
		for j in 6:
			var a:=j*TAU/6.
			base.cyl("steel_gray",.011,.011,.008,Vector3(x+.138*cos(a),.088,.138*sin(a)),6)
		var body:=_act(gate,Vector3(x,0,0),Vector3.DOWN*.759,Vector3.ZERO)
		var g:=Geo.new(_paint)
		g.cyl(METAL,.099,.101,.809,Vector3(x,.011,0),20)
		for h in [.53,.653]:
			g.cyl("gate_warn",.101,.101,.07,Vector3(x,h,0),20)
		g.cyl("steel_gray",.105,.105,.026,Vector3(x,.785,0),20)
		g.cyl("lamp_glass",.106,.106,.016,Vector3(x,.808,0),20)
		g.cyl(METAL,.085,.105,.022,Vector3(x,.823,0),20)
		_box(body,Vector3(x,.407,0),Vector3(.207,.68,.207))
		_commit(g,body,"Bollard")
	_commit(base,gate.root,"BollardSleeves")

func _repeat(parent:Node3D,mesh:ArrayMesh,count:int)->MultiMesh:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=count
	var instance:=MultiMeshInstance3D.new()
	instance.multimesh=mm
	instance.visibility_range_end=94.
	instance.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(instance)
	return mm

func _concertina(gate:Portal,n:int)->void:
	if not _slider_mesh:
		var rod:=Geo.new(_paint)
		rod.box(METAL,Vector3(.698,.037,.022),Vector3.ZERO)
		for x in [-.305,0.,.305]:
			rod.cyl_between("bronze_dark",Vector3(x,0,-.016),Vector3(x,0,.016),.023,8)
		_slider_mesh=rod.to_mesh()
		var u:=Geo.new(_paint)
		u.box("steel_gray",Vector3(.064,1.022,.081),Vector3(0,.645,0))
		u.box(METAL,Vector3(.046,1.007,.086),Vector3(0,.645,0))
		u.box("bronze_black",Vector3(.08,.056,.092),Vector3(0,1.159,0))
		u.box("gold_soft",Vector3(.081,.013,.093),Vector3(0,1.139,0))
		u.box("steel_gray",Vector3(.094,.12,.20),Vector3(0,.178,0))
		u.cyl_between(IRON,Vector3(0,.13,-.129),Vector3(0,.13,.129),.066,11)
		_post_mesh=u.to_mesh()
	var g:=Geo.new(_paint)
	var base:=_static(gate.root)
	for s:float in [-1.,1.]:
		var x:=gate.half_width*s
		g.box("steel_gray",Vector3(.27,1.242,.39),Vector3(x,.667,0))
		g.box("bronze_dark",Vector3(.28,.077,.41),Vector3(x,1.283,0))
		g.box(METAL,Vector3(.198,.781,.401),Vector3(x,.553,0))
		_box(base,Vector3(x,.663,0),Vector3(.28,1.307,.433))
		for side:float in [-1.,1.]:
			g.box(IRON,Vector3(.19,.181,.016),Vector3(x,1.093,side*.199))
			_signal(gate,Vector3(x,1.093,side*.209),PI if side<0. else 0.)
		var wing:=Scissors.new()
		wing.body=StaticBody3D.new()
		wing.body.position=Vector3(x,0,0)
		wing.body.collision_mask=2
		gate.root.add_child(wing.body)
		wing.side=s
		wing.width=gate.half_width
		wing.count=n
		wing.collider=_box(wing.body,Vector3(0,.615,0),Vector3.ONE)
		wing.box=wing.collider.shape
		wing.posts=_repeat(wing.body,_post_mesh,n+1)
		wing.struts=_repeat(wing.body,_slider_mesh,n*4)
		gate.concertinas.append(wing)
	g.box(METAL,Vector3(2.*gate.half_width,.007,.052),Vector3(0,.069,0))
	_commit(g,gate.root,"RetractableGate")

