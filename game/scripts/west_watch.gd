extends Node3D
## Ridge lookout in metres relative to the timber deck. Four landings
## take the north stairs across, rather than directly down the steep face.
const X:=-6324.
const Z:=-6836.
const TOP:=266.146875
const GLASS:=Vector3(.96,1.543,-1.824)
var h
var ground
var m:Dictionary
var bird:Node3D
var wings:Array[Node3D]=[]
var fingers:Array[Node3D]=[]
var sock:Node3D
var binoculars:Node3D
var mask:ColorRect
var observing:=false
var glass_eye:=Vector3.ZERO
var clock:=.0
var far_left:=.0

static func install(hub,west)->void:
	if not hub.world.north:return
	var ridge:=new()
	ridge.h=hub
	ridge.ground=hub.world.north
	ridge.name="YingbeiRidge"
	ridge.position=Vector3(X,TOP,Z)
	west.add_child(ridge)
	ridge._build()

func _build()->void:
	m=h.yard.mats.duplicate()
	var rustic:Dictionary=h.yard.kitchen.m
	m["beam"]=rustic.post
	m["end"]=rustic.oak
	m["pad"]=rustic.stone
	m["foot"]=rustic.slab
	m["touch"]=rustic.touch
	for row in [["pine_a","b68657"],["pine_b","a77d5b"],["pine_c","b78662"],["dark","60412f"],["rust","d9762b"]]:
		var timber:=m.worn.duplicate() as StandardMaterial3D
		timber.albedo_color=Color(row[1])
		timber.roughness=.81
		m[row[0]]=timber
	for row in [["steel","494d49",.56,.63],["wire","a19883",.43,.69],["enamel","334e50",.43,.58],["glass","153b51",.138,.52],["rubber","242526",.826,.01],["light","efb44e",.562,.14],["brown","473327",.937,.0],["saddle","5e4330",.94,.0],["down","936f43",.94,.0],["sooty","2b2420",.93,.0],["ochre","c69e4b",.68,.0]]:
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(row[1])
		mat.roughness=row[2]
		mat.metallic=row[3]
		m[row[0]]=mat
	var g:=Geo.new(m)
	var trim:=Geo.new(m)
	_deck(g,trim,Vector3(0,0,1.4),11.6,8.,4,3)
	_fence(g,trim,Vector3(-5.64,0,-2.443),Vector3(-4.792,0,-2.443))
	_fence(g,trim,Vector3(-2.499,0,-2.443),Vector3(5.64,0,-2.443))
	_fence(g,trim,Vector3(-5.64,0,5.244),Vector3(5.64,0,5.244))
	for sign_:float in [-1.,1.]:
		_fence(g,trim,Vector3(sign_*5.64,0,-2.443),Vector3(sign_*5.64,0,5.244))
	_stairway(g,trim)
	_seat(g,trim,Vector3(-3.487,0,3.899))
	_seat(g,trim,Vector3(3.671,0,3.899))
	_marker(g,trim)
	_windsock(g,trim)
	_scope(g,trim)
	_outcrop()
	h.yard.mesh(g,self,"TrestlesAndPlanks",345.)
	h.yard.mesh(trim,self,"CleatsAndCables",81.)
	_eagle()
	_motion()

func _node(parent:Node3D,pt:Vector3,title:String)->Node3D:
	var obj:=Node3D.new()
	obj.position=pt
	obj.name=title
	parent.add_child(obj)
	return obj

func _height(x:float,z:float)->float:
	return ground.height(X+x,Z+z)-TOP

func _box(g:Geo,key:String,a:Vector3,b:Vector3,w:float,d:float)->void:
	var unit:=(b-a).normalized()
	var normal:=Vector3.UP.cross(unit)
	if normal.length_squared()<.000001:normal=Vector3.RIGHT
	normal=normal.normalized()
	var basis:=Basis(normal,unit,normal.cross(unit))
	g.box_m(key,Vector3(w,a.distance_to(b),d),(a+b)*.5,basis)

func _solid(pt:Vector3,size:Vector3,turn:=.0)->Node3D:
	return h.yard.body(self,pt,size,turn)

func _text(line:String,pt:Vector3,size:float,turn:=.0,pitch:=.0)->void:
	var label:Label3D=h.world._label(self,line,pt,size,Color("f1d89d"),"serif_bold",turn)
	label.rotation.x=pitch
	label.visibility_range_end=clampf(size*211.,6.,37.)
	label.visibility_range_end_margin=1.
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _deck(g:Geo,trim:Geo,pt:Vector3,w:float,d:float,cols:int,rows:int)->void:
	var n:=ceili(d/.194)
	var sp:=d/n
	g.box("dark",Vector3(w-.07,.119,d-.07),pt-Vector3.UP*.142)
	_solid(pt-Vector3.UP*.126,Vector3(w,.252,d))
	for i in n:
		var z:=(i+.5)*sp-d*.5
		var pieces:=3 if cols>2 else 1
		for j in pieces:
			var x:=w*((j+.5)/pieces-.5)
			var key:String=["pine_a","pine_b","pine_c"][(i*7+j*11+(i*j)%4)%3]
			g.box(key,Vector3(w/pieces-.009,.094,sp-.008),pt+Vector3(x,-.048,z))
			for s:float in [-1.,1.]:
				trim.cyl("steel",.008,.01,.005,pt+Vector3(x+s*(w/pieces*.5-.062),-.002,z),7)
	var wc:=w-.697
	var dc:=d-.693
	for j in rows:
		var z:=dc*(float(j)/(rows-1)-.5)
		g.box("beam",Vector3(w,.272,.238),pt+Vector3(0,-.311,z))
		if cols>2:
			g.box("dark",Vector3(w,.133,.183),pt+Vector3(0,-.526,z))
		for i in cols:
			var x:=wc*(float(i)/(cols-1)-.5)
			var head:=pt+Vector3(x,-.369,z)
			_trestle(g,trim,head)
			if j==0:g.box("beam",Vector3(.244,.203,d),pt+Vector3(x,-.225,0))
			if i!=0:
				var start:=head-Vector3.RIGHT*(wc/(cols-1))
				_cross(g,start,head)
			if j!=0:
				var prev:=head-Vector3.BACK*(dc/(rows-1))
				_cross(g,prev,head)
	for s:float in [-1.,1.]:
		g.box("beam",Vector3(.114,.241,d+.04),pt+Vector3(s*(w*.5-.066),-.195,0))
		g.box("beam",Vector3(w,.237,.116),pt+Vector3(0,-.191,s*(d*.5-.06)))

func _trestle(g:Geo,trim:Geo,p:Vector3)->void:
	var base:=Vector3(p.x,_height(p.x,p.z)-.276,p.z)
	if base.y>p.y-.114:return
	g.box("pad",Vector3(.624,.446,.624),base+Vector3.UP*.223)
	g.box("foot",Vector3(.454,.144,.454),base+Vector3.UP*.474)
	g.box("steel",Vector3(.342,.033,.342),base+Vector3.UP*.559)
	var rise:=p.y-base.y-.463
	if rise<.054:return
	g.box("beam",Vector3(.25,rise,.25),base+Vector3.UP*(.541+rise*.5))
	for y:float in [p.y-.095,base.y+.657]:
		g.box("steel",Vector3(.268,.151,.268),Vector3(p.x,y,p.z))
		trim.cyl_between("wire",Vector3(p.x,y,p.z-.153),Vector3(p.x,y,p.z+.153),.027,6)
	if rise>.588:
		_solid(base+Vector3.UP*(rise*.5+.482),Vector3(.248,rise,.248))

func _cross(g:Geo,a:Vector3,b:Vector3)->void:
	var foot:=maxf(_height(a.x,a.z),_height(b.x,b.z))+.317
	if a.y-foot<.539:return
	var side:=Vector3.UP.cross((b-a).normalized())*.091
	_box(g,"dark",a+side,Vector3(b.x,foot,b.z)+side,.13,.148)
	_box(g,"dark",b-side,Vector3(a.x,foot,a.z)-side,.13,.148)

func _fence(g:Geo,trim:Geo,a:Vector3,b:Vector3)->void:
	var delta:=b-a
	var span:=Vector2(delta.x,delta.z).length()
	var n:=ceili(span/1.827)
	for i in n+1:
		var p:=a+delta*float(i)/n
		g.box("beam",Vector3(.101,1.128,.101),p+Vector3.UP*.479)
		g.box("steel",Vector3(.142,.098,.142),p+Vector3.UP*.059)
		trim.box("wire",Vector3(.13,.033,.13),p+Vector3.UP*.918)
		if i==n:continue
		var q:=a+delta*((i+1.)/n)
		for y:float in [.237,.468,.701,.91]:
			var t:=Vector3.UP*y
			var mid:=(p+q)*.5+t-Vector3.UP*.022
			trim.cyl_between("wire",p+t,mid,.009,5)
			trim.cyl_between("wire",mid,q+t,.009,5)
			trim.cyl_between("steel",p+t,p.lerp(q,.073)+t,.019,6)
	_box(g,"end",a+Vector3.UP*1.054,b+Vector3.UP*1.054,.132,.085)
	_box(g,"dark",a+Vector3.UP*.112,b+Vector3.UP*.112,.076,.091)
	var coll:=_solid((a+b)*.5+Vector3.UP*.489,Vector3(.112,1.139,delta.length()+.069),atan2(delta.x,delta.z))
	coll.rotation.x=-atan2(delta.y,span)

func _stairway(g:Geo,trim:Geo)->void:
	var tail:=_height(-3.65,-29.5)-.035
	var a:=Vector3(-3.65,261.786875-TOP,-11.7)
	var b:=Vector3(3.65,259.716875-TOP,-11.7)
	var c:=Vector3(3.65,255.586875-TOP,-20.9)
	var d:=Vector3(-3.65,251.791875-TOP,-20.9)
	var right:=Vector3.RIGHT*1.1
	var back:=Vector3.BACK*1.1
	for p:Vector3 in [a,b,c,d]:
		_deck(g,trim,p,2.2,2.2,2,2)
	_flight(g,trim,Vector3(-3.65,0,-2.6),a+back,25)
	_flight(g,trim,a+right,b-right,14)
	_flight(g,trim,b-back,c+back,23)
	_flight(g,trim,c-right,d+right,21)
	_flight(g,trim,d-back,Vector3(-3.65,tail,-29.5),27)
	# Each return has precisely two open sides. Clearance between posts
	# is just over 1.9 m, including the bottom turn into the mountain trail.
	for p:Vector3 in [a,b,c,d]:
		var s:=signf(p.x)
		var q:=p+right*s*.944
		_fence(g,trim,q-back*.944,q+back*.944)
		var side:=p+back*(-.944 if p==a or p==c else .944)
		_fence(g,trim,side-right*.944,side+right*.944)

func _flight(g:Geo,trim:Geo,high:Vector3,low:Vector3,n:int)->void:
	var dir:=low-high
	var span:=Vector2(dir.x,dir.z).length()
	var along:=Vector3(dir.x,0,dir.z).normalized()
	var across:=Vector3.UP.cross(along)
	var yaw:=atan2(dir.x,dir.z)
	var pitch:=-atan2(dir.y,span)
	var run:=span/n
	var start:=Transform3D(Basis(Vector3.UP,yaw),high)
	var rot:=Basis.from_euler(Vector3(pitch,yaw,0))
	var hit:=_solid((high+low)*.5-rot.y*.088,Vector3(2.159,.233,dir.length()+.042))
	hit.rotation=Vector3(pitch,yaw,0)
	g.push(start)
	trim.push(start)
	for i in n:
		var level:=dir.y*(i+.5)/n
		var z:=(i+.5)*run
		g.box("pine_b" if i%4==1 else "pine_a",Vector3(2.126,.08,run-.007),Vector3(0,level-.041,z))
		g.box("beam",Vector3(2.068,-dir.y/n,.055),Vector3(0,level-dir.y/n*.5-.056,z-run*.5))
		trim.box("steel",Vector3(2.094,.026,.067),Vector3(0,level-.009,z+run*.5-.045))
		if i==0 or i==n-1:
			trim.box("light",Vector3(1.885,.003,.016),Vector3(0,level+.005,z+run*.5-.047))
	g.pop()
	trim.pop()
	for s:float in [-1.,1.]:
		var off:=across*s*.994
		_fence(g,trim,high+off,low+off)
		for x:float in [.401,.903]:
			var strut:=across*x*s-Vector3.UP*.234
			_box(g,"beam",high+strut,low+strut,.121,.264)
		for prop in 2:
			var head:=high.lerp(low,(prop+1.)/3.)+off-Vector3.UP*.264
			_trestle(g,trim,head)
			if s>0.:
				_box(g,"beam",head,head-off*2.,.169,.171)

func _seat(g:Geo,trim:Geo,pt:Vector3)->void:
	g.push_tr(pt)
	trim.push_tr(pt)
	for i in 4:
		g.box("end",Vector3(2.655,.052,.122),Vector3(0,.449,(i-1.5)*.132))
		g.box("end",Vector3(2.655,.109,.043),Vector3(0,.561+i*.119,.256+i*.025),0.,.193)
	for side:float in [-1.,1.]:
		var x:=side*.981
		_box(g,"steel",Vector3(x,.034,.162),Vector3(x,.94,.369),.075,.061)
		_box(g,"steel",Vector3(x,.034,-.175),Vector3(x,.431,-.103),.074,.062)
		g.box("steel",Vector3(.079,.061,.548),Vector3(x,.397,0))
		g.box("steel",Vector3(.135,.038,.539),Vector3(x,.023,0))
		trim.card("touch",Vector3(x,.007,0),Vector3.RIGHT,Vector3.FORWARD,.298,.484)
		for i in 4:
			trim.cyl_between("wire",Vector3(x,.561+i*.119,.223+i*.025),Vector3(x,.561+i*.119,.291+i*.025),.014,7)
	g.pop()
	trim.pop()
	_solid(pt+Vector3.UP*.267,Vector3(2.619,.534,.53))
	h.action("west_watch_seat_"+("e" if pt.x>0 else "w"),to_global(pt+Vector3.UP*.795),1.969,"坐下看山鹰",_sit.bind(pt))

func _sit(pt:Vector3)->void:
	h.sit(to_global(pt+Vector3(0,1.332,-.056)),to_global(Vector3(2.15,-1.959,-35.)))

func _marker(g:Geo,trim:Geo)->void:
	var p:=Vector3(4.42,.0,.67)
	var yaw:=-1.114
	g.push_tr(p,yaw)
	trim.push_tr(p,yaw)
	for s:float in [-1.,1.]:
		g.box("beam",Vector3(.105,1.128,.109),Vector3(s*.713,.581,.0))
		g.box("steel",Vector3(.171,.162,.17),Vector3(s*.713,.086,.0))
	g.box("end",Vector3(1.894,.866,.103),Vector3(0.,1.17,.0))
	g.box("enamel",Vector3(1.793,.787,.018),Vector3(0,1.169,.061))
	# Engraved ridge profile on a weatherproof enamel sign.
	for i in 36:
		var a:=(i-18)*.043
		var b:=a+.043
		trim.cyl_between("wire",Vector3(a,_profile(a),.078),Vector3(b,_profile(b),.078),.005,5)
	for s:float in [-1.,1.]:
		for side:float in [-1.,1.]:
			trim.cyl_between("wire",Vector3(.831*s,1.17+side*.337,.072),Vector3(.831*s,1.17+side*.337,.084),.016,6)
	g.pop()
	trim.pop()
	var normal:=Vector3.BACK.rotated(Vector3.UP,yaw)
	_text("鹰   背   岭",p+normal*.081+Vector3.UP*1.365,.178,yaw)
	_text("北坡步道    ·    由西北角下阶",p+normal*.081+Vector3.UP*.887,.068,yaw)
	_solid(p+Vector3.UP*.814,Vector3(1.875,1.627,.127),yaw)
	h.action("west_watch_info",to_global(p+normal*.082+Vector3.UP*1.233),2.238,"读鹰背岭观鸟牌",_read)

func _profile(x:float)->float:
	return 1.018+.123*(1.-absf(x))+.043*sin(x*11.)+.021*sin(x*19.)+.017*sin(x*38.)

func _read()->void:
	h.sound("paper",h.player.global_position)
	h.note("鹰背岭 · 观鸟记","山鹰借山坡上的上升气流盘旋，常常好一会儿才扇一次翅膀。找它时，先看北边的林梢，再把目光缓缓往上移。\n\n北栏旁有一架观景镜，转动鼠标环顾，滚轮调远近。留意风向袋，布尾飘向风吹去的方向。\n\n从西北角的木阶下山，过四处折返平台，就能接上北坡的山路。")

func _outcrop()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=603473
	# Keep the northern sightline and switchbacks free. The pine groups
	# flank the exposed rock on the west and east shoulders of the hill.
	var db:Resource=load("res://assets/crown/boughs.res")
	for row in [[-9.7,3.782,8.54,"pine"],[-8.51,5.023,4.37,"juniper"],[-9.49,-7.38,7.16,"pine"],[9.04,1.694,7.97,"pine"],[9.69,-1.45,4.83,"juniper"],[8.96,-15.78,7.17,"pine"],[-9.67,-21.37,6.81,"pine"],[8.45,-22.13,5.93,"juniper"],[3.758,9.34,5.94,"pine"]]:
		var x:float=row[0]
		var z:float=row[1]
		var species:String=row[3]
		var shapes:Array=db.get_meta(species)
		var instance:=MeshInstance3D.new()
		instance.mesh=shapes[rng.randi_range(0,shapes.size()-1)][0]
		instance.visibility_range_end=144.
		instance.visibility_range_end_margin=18.
		instance.scale=Vector3.ONE*(float(row[2])/maxf(1.,instance.mesh.get_aabb().size.y))
		instance.rotation.y=rng.randf_range(-PI,PI)
		instance.position=Vector3(x,_height(x,z)-.297,z)
		add_child(instance)
		_solid(instance.position+Vector3.UP*1.42,Vector3(.272,2.736,.272))
	for row in [[-7.24,3.214],[6.543,-3.328],[7.414,4.528],[-6.751,-12.483],[6.97,-16.322],[-1.741,-25.357]]:
		for j in 4:
			var x:=float(row[0])+rng.randf_range(-1.183,1.276)
			var z:=float(row[1])+rng.randf_range(-1.291,1.269)
			var y:=_height(x,z)
			var size:=rng.randf_range(.42,1.381)
			h.yard.model(self,"rock_moss_set_01",Vector3(x,y-size*.369,z),size,rng.randf_range(-PI,PI),j,78.)
			if j%2==0:
				x+=.482
				h.yard.model(self,"shrub_03",Vector3(x,_height(x,z)-.132,z),rng.randf_range(.614,1.31),rng.randf_range(-PI,PI),-1,64.)

func _scope(g:Geo,trim:Geo,action_id:="west_watch_scope")->void:
	var base:=Vector3(GLASS.x,0.,GLASS.z)
	g.cyl("steel",.183,.226,.094,base,24)
	g.cyl("wire",.141,.176,.081,base+Vector3.UP*.087,24)
	g.cyl("enamel",.071,.103,1.031,base+Vector3.UP*.159,24)
	trim.card("touch",base+Vector3.UP*.005,Vector3.RIGHT,Vector3.FORWARD,.422,.423)
	for i in 8:
		var a:=i*PI*.25
		trim.cyl("wire",.014,.015,.023,base+Vector3(sin(a)*.161,.096,cos(a)*.161),6)
	for y:float in [.279,1.011,1.139]:
		g.cyl("wire",.109,.109,.036,base+Vector3.UP*y,18)
	g.cyl("steel",.139,.094,.134,base+Vector3.UP*1.167,18)
	for s:float in [-1.,1.]:
		var p:=base+Vector3(.226*s,1.522,.0)
		_box(g,"enamel",p,base+Vector3(s*.079,1.247,0),.123,.088)
		g.cyl_between("wire",p-Vector3.RIGHT*.068,p+Vector3.RIGHT*.068,.077,18)
	_solid(base+Vector3.UP*.799,Vector3(.414,1.6,.443))
	binoculars=_node(self,GLASS,"PanoramicGlass")
	binoculars.rotation.x=-.139
	var opt:=Geo.new(m)
	opt.box("enamel",Vector3(.334,.124,.427),Vector3(0,0,-.051))
	for sign_:float in [-1.,1.]:
		var p:=Vector3(.103*sign_,.0,.0)
		_barrel(opt,"steel",p,-.327,.129,.095)
		_barrel(opt,"enamel",p,-.219,.078,.102)
		_barrel(opt,"wire",p,-.274,-.237,.106)
		_barrel(opt,"rubber",p,-.335,-.278,.101)
		_barrel(opt,"glass",p,-.339,-.333,.083)
		opt.torus("wire",.093,.006,p+Vector3.FORWARD*.341,Basis(Vector3.RIGHT,PI*.5),26,5)
		opt.blob("glass",p+Vector3.FORWARD*.339,Vector3(.081,.081,.014),18,8)
		var eye:=Vector3(.041*sign_,.0,.0)
		_barrel(opt,"steel",eye,.126,.208,.041)
		_barrel(opt,"wire",eye,.168,.184,.046)
		_barrel(opt,"rubber",eye,.201,.242,.041)
		_barrel(opt,"glass",eye,.242,.244,.031)
		var outer:=p+Vector3(.076*sign_,-.07,.16)
		opt.cyl_between("wire",outer,outer+Vector3(0,-.188,.119),.017,10)
		opt.cyl_between("rubber",outer+Vector3(0,-.123,.076),outer+Vector3(0,-.216,.136),.031,12)
	for i in 21:
		var a:=TAU*i/21.
		var p:=Vector3(.029*sin(a),.067+.029*cos(a),.062)
		opt.cyl_between("wire",p,p+Vector3.BACK*.041,.0031,6)
	_barrel(opt,"rubber",Vector3(0,.067,.0),.058,.109,.029)
	h.yard.mesh(opt,binoculars,"BrassAndGlass",61.)
	h.action(action_id,to_global(GLASS+Vector3.BACK*.182),2.241,"用观景镜找山鹰",_look)
	mask=ColorRect.new()
	mask.mouse_filter=Control.MOUSE_FILTER_IGNORE
	mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var coating:=ShaderMaterial.new()
	coating.shader=preload("res://shaders/west_watch_lens.gdshader")
	mask.material=coating
	mask.hide()
	h.ui.add_child(mask)

func _barrel(g:Geo,key:String,p:Vector3,back:float,front:float,r:float)->void:
	g.cyl_between(key,p+Vector3.BACK*back,p+Vector3.BACK*front,r,22)

func _look()->void:
	if h.seated:return
	glass_eye=to_global(GLASS+Vector3(.0,-.029,-.356))
	h.sit(glass_eye,to_global(_orbit(clock+.308)))
	h.player.camera.fov=27.
	observing=true
	binoculars.hide()
	mask.show()
	far_left=.0

func _windsock(g:Geo,trim:Geo)->void:
	var base:=Vector3(-5.157,0.,.624)
	g.cyl("steel",.125,.183,.134,base,16)
	g.cyl("wire",.028,.068,4.681,base+Vector3.UP*.099,13)
	for i in 7:
		g.cyl("rust",.066-i*.005,.067-i*.005,.154,base+Vector3.UP*(.392+i*.597),14)
	g.sphere("wire",.058,base+Vector3.UP*4.791,.84,10,5)
	_solid(base+Vector3.UP*1.827,Vector3(.119,3.654,.122))
	trim.card("touch",base+Vector3.UP*.007,Vector3.RIGHT,Vector3.FORWARD,.316,.328)
	sock=_node(self,base+Vector3.UP*4.346,"Windsock")
	var ring:=Geo.new(m)
	ring.cyl("steel",.057,.057,.157,Vector3(0,-.078,0),12)
	ring.torus("wire",.283,.012,Vector3(.64,0,0),Basis(Vector3.BACK,PI*.5),28,6)
	for i in 5:
		var a:=i*TAU/5.
		ring.cyl_between("steel",Vector3.ZERO,Vector3(.64,.283*sin(a),.283*cos(a)),.005,5)
	h.yard.mesh(ring,sock,"Swivel",92.)
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var idx:=PackedInt32Array()
	for i in 37:
		var u:=i/36.
		var radius:=lerpf(.284,.116,u)
		for j in 25:
			var a:=j*TAU/24.
			var v:=Vector3(.0,cos(a),sin(a))
			vertices.append(Vector3(.64+1.933*u,0,0)+v*radius)
			normals.append((v+Vector3.RIGHT*.087).normalized())
			uv.append(Vector2(u,j/24.))
			if i==36 or j==24:continue
			var k:=i*25+j
			idx.append_array(PackedInt32Array([k,k+25,k+1,k+1,k+25,k+26]))
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_INDEX]=idx
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var cloth:=ShaderMaterial.new()
	cloth.shader=preload("res://shaders/west_watch_fabric.gdshader")
	cloth.set_shader_parameter("weave",h.yard.kitchen.m.linen.albedo_texture)
	var sleeve:=MeshInstance3D.new()
	sleeve.mesh=mesh
	sleeve.material_override=cloth
	sleeve.visibility_range_end=153.
	sleeve.extra_cull_margin=.921
	sock.add_child(sleeve)

# The eagle looks along -Z. Each wing has a rocking shoulder, a flexing
# wrist and a staggered fan of flight feathers on both surfaces.
func _eagle()->void:
	bird=_node(self,Vector3.ZERO,"RidgeThermal")
	var body:=Geo.new(m)
	body.blob("brown",Vector3(.0,.0,.041),Vector3(.112,.103,.267),16,9)
	body.blob("saddle",Vector3(0,.033,-.137),Vector3(.087,.077,.16),14,9)
	body.blob("down",Vector3(0,.047,-.243),Vector3(.069,.063,.098),13,8)
	body.blob("brown",Vector3(0,.035,-.284),Vector3(.064,.056,.069),13,8)
	body.blob("ochre",Vector3(0,.023,-.341),Vector3(.026,.021,.044),11,6)
	body.cyl_between("sooty",Vector3(0,.023,-.375),Vector3(0,-.009,-.389),.009,7)
	for s:float in [-1.,1.]:
		body.sphere("sooty",.009,Vector3(.056*s,.046,-.306),1.,7,4)
		body.blob("sooty",Vector3(.041*s,-.051,.17),Vector3(.038,.037,.087),9,4)
	for i in range(-5,6):
		var root:=Vector3(.007*i,.001,.161)
		var tip:=Vector3(.031*i,-.019,.454-.002*i*i)
		_quill(body,"brown" if i%2 else "sooty",root,tip,Vector3.RIGHT*.031)
	h.yard.mesh(body,bird,"GoldenNape",163.)
	for sign_:float in [-1.,1.]:
		var joint:=_node(bird,Vector3(.064*sign_,.029,-.114),"Shoulder")
		var hand:=_node(joint,Vector3(.537*sign_,.043,.001),"Wrist")
		wings.append(joint)
		fingers.append(hand)
		var upper:=Geo.new(m)
		var tips:=Geo.new(m)
		upper.blob("brown",Vector3(.241*sign_,.023,.052),Vector3(.308,.042,.117),12,6)
		upper.blob("saddle",Vector3(.411*sign_,.041,.018),Vector3(.156,.034,.109),11,6)
		for i in 14:
			var u:=i/13.
			var p:=Vector3(sign_*(.509*u),.047*u,.017)
			var q:=Vector3(sign_*(.057+.53*u),.058*u-.02,.293+.084*sin(PI*u)-u*.022)
			_quill(upper,"sooty" if i%3==0 else "brown",p,q,Vector3.RIGHT*.044)
			_quill(upper,"saddle" if i%2==0 else "brown",p+Vector3.UP*.014,p.lerp(q,.613)+Vector3.UP*.018,Vector3.RIGHT*.046)
		tips.blob("brown",Vector3(.139*sign_,.004,.074),Vector3(.19,.03,.154),12,6)
		for i in 10:
			var u:=i/9.
			var a:=Vector3(sign_*.01,.019,.137*u-.059)
			var b:=Vector3(sign_*(.353+.114*sin(u*5.+.42)-.163*pow(u,4.)),.106-.152*u,.368*u-.074)
			_quill(tips,"sooty" if i%2==0 else "brown",a,b,Vector3(.017*sign_,.0,.041))
		for i in 5:
			_quill(tips,"saddle",Vector3(0,.024,.034*i-.05),Vector3(.227*sign_,.051,.063*i-.035),Vector3(.01,.0,.037))
		h.yard.mesh(upper,joint,"Secondaries",161.)
		h.yard.mesh(tips,hand,"SlottedPrimaries",161.)

func _quill(g:Geo,key:String,base:Vector3,tip:Vector3,offset:Vector3)->void:
	var left:=base-offset*.392
	var right:=base+offset*.392
	for i in 3:
		var u:float=[.41,.834,1.][i]
		var width:float=[1.,.823,.16][i]
		var q:=base.lerp(tip,u)+Vector3.UP*(.012*sin(PI*u))
		var a:=q-offset*width
		var b:=q+offset*width
		g.quad(key,left,right,b,a)
		g.quad(key,a,b,right,left)
		left=a
		right=b

func _orbit(t:float)->Vector3:
	return Vector3(.916+17.681*sin(t*.514),-.815+3.17*sin(t*.334+.412),-41.4+14.236*cos(t*.514))

func _motion()->void:
	var p:=_orbit(clock)
	var aim:=_orbit(clock+.044)-p
	bird.position=p
	bird.basis=Basis.looking_at(aim,Vector3.UP)*Basis(Vector3.BACK,.386+.089*sin(clock*.914))
	var power:=smoothstep(.563,.974,sin(clock*.934-.838))
	for i in 2:
		var s:=1.-i*2.
		wings[i].rotation.z=s*(.101+.019*cos(clock*2.61)+power*.314*sin(11.81*clock))
		fingers[i].rotation.z=s*(-.133+.033*cos(clock*1.703)+power*.322*sin(11.81*clock-1.34))
	sock.rotation.y=2.884+.327*sin(clock*.482)+.098*sin(clock*1.413)

func _process(dt:float)->void:
	far_left-=dt
	if far_left>.0:return
	var camera:Camera3D=h.player.camera
	if observing:
		if not h.seated or glass_eye.distance_squared_to(camera.global_position)>.052:
			binoculars.show()
			mask.hide()
			observing=false
		else:
			mask.visible=h.hud.hud_root.visible and not h.main.window_guard.active and not h.main.atlas_open
	if camera.global_position.distance_squared_to(global_position)>220.*220.:
		far_left=.37
		return
	clock+=minf(dt,.079)
	_motion()
