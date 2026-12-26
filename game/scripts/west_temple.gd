extends Node3D
## Two walkable timber structures on the west trail. All coordinates inside
## each site are local metres. There are no per-frame proximity searches.
const COURT:=.68
const FLOOR:=1.70
const DECK:=1.12
const BELL:=Vector3(10.46,COURT,-13.19)
const PINE:=Vector3(3.11,DECK,12.73)
const GILT:=Color("edc67c")
var h
var m:Dictionary
var rng:=RandomNumberGenerator.new()
var striker:Node3D
var bronze:Node3D
var voice:AudioStreamPlayer3D
var elapsed:=0.
var struck:=false
var moving:=false
var grove:Resource

static func install(hub,west)->void:
	var pair:=new()
	pair.name="Songfeng"
	pair.h=hub
	west.add_child(pair)
	pair.set_process(false)
	pair._make(west)

func _make(west)->void:
	rng.seed=246635
	m=h.yard.mats.duplicate()
	m.merge(h.yard.main_room.m,true)
	# The north house defers several of its textures until first approach.
	# Always borrow already-bound finishes so a direct map visit works too.
	var kitchen:Dictionary=h.yard.kitchen.m
	m.lime=kitchen.lime
	m.frame=kitchen.bamboo
	m.beam=kitchen.post
	m.board=h.yard.mats.floor
	m.pine=kitchen.ceiling
	m.elm=h.yard.mats.elm
	m.damask=kitchen.linen
	m.gingham=kitchen.linen
	m.rush=kitchen.bamboo
	m.kiln=kitchen.gray_brick
	m["touch"]=kitchen.touch
	for key:String in ["blue_stone","plinth","roof","crest"]:
		var stone:=m[key].duplicate() as ShaderMaterial
		stone.set_shader_parameter("albedo",preload("res://assets/farm_slate_floor_03_Diffuse.jpg"))
		stone.set_shader_parameter("normal_tex",preload("res://assets/farm_slate_floor_03_nor_gl.jpg"))
		stone.set_shader_parameter("rough",preload("res://assets/farm_slate_floor_03_Rough.jpg"))
		m[key]=stone
	m.plinth.set_shader_parameter("albedo",kitchen.stone.albedo_texture)
	m.plinth.set_shader_parameter("normal_tex",kitchen.stone.normal_texture)
	# Tinted, rough cedar under worn mineral paint.
	for r in [["vermilion","ef5234"],["cinnabar2","b73520"],["malachite","4a9992"],["azure","44677d"],["lapis","26353d"],["ochre","eda944"]]:
		var lacquer:=m.frame.duplicate() as StandardMaterial3D
		lacquer.albedo_color=Color(r[1])
		lacquer.uv1_scale=Vector3.ONE*.61
		lacquer.normal_scale=.26
		lacquer.roughness=.64
		m[r[0]]=lacquer
	var bronze_mat:=m.lime.duplicate() as StandardMaterial3D
	bronze_mat.albedo_color=Color("766449")
	bronze_mat.roughness=.61
	bronze_mat.metallic=.58
	bronze_mat.uv1_scale=Vector3.ONE*1.41
	m["bronze"]=bronze_mat
	var green:=bronze_mat.duplicate() as StandardMaterial3D
	green.albedo_color=Color("49665d")
	m["verdigris"]=green
	var ash:=m.plinth.duplicate() as ShaderMaterial
	ash.set_shader_parameter("tint",Color("b0a78d"))
	m["lichen"]=ash
	grove=load("res://assets/crown/boughs.res")
	var courtyard:=_part(self,"SongfengCourtyard",Vector3(-3790.,west.height(-3790.,-940.),-940.))
	var view:=_part(self,"WhisperingPines",Vector3(-5540.,west.height(-5540.,-1160.),-1160.))
	_court(courtyard)
	_hall(courtyard)
	_tower(courtyard,BELL,0)
	_tower(courtyard,Vector3(-10.46,COURT,-13.19),1)
	_terrace(view)
	_tower(view,PINE,2)

func _part(parent:Node3D,title:String,pos:Vector3,turn:=.0)->Node3D:
	var n:=Node3D.new()
	n.name=title
	n.position=pos
	n.rotation.y=turn
	parent.add_child(n)
	return n

func _text(parent:Node3D,line:String,pt:Vector3,size:float,turn:=.0,tint:=GILT)->void:
	var lb:Label3D=h.world._label(parent,line,pt,size,tint,"serif_bold",turn)
	lb.visibility_range_end=clampf(size*192.,12.,77.)
	lb.visibility_range_end_margin=2.
	lb.line_spacing=-14
	lb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _plaque(parent:Node3D,g:Geo,txt:String,pt:Vector3,width:float,height:float,size:float,turn:=.0)->void:
	g.push_tr(pt,turn)
	g.box("beam",Vector3(width+.13,height+.13,.103),Vector3.ZERO)
	g.box("lapis",Vector3(width,height,.051),Vector3(0,.0,.06))
	for s:float in [-1.,1.]:
		g.box("brass",Vector3(width,.022,.025),Vector3(0,s*(height*.5-.025),.09))
		g.box("brass",Vector3(.022,height,.025),Vector3(s*(width*.5-.025),0,.09))
		for t:float in [-1.,1.]:
			g.box("ochre",Vector3(.088,.021,.028),Vector3(s*(width*.5-.09),t*(height*.5-.092),.09))
			g.box("ochre",Vector3(.021,.056,.028),Vector3(s*(width*.5-.123),t*(height*.5-.06),.09))
	g.pop()
	_text(parent,txt,pt+Vector3.BACK.rotated(Vector3.UP,turn)*.109,size,turn)

func _shelter(parent:Node3D,pt:Vector3,w:float,d:float)->void:
	var rain=h.world.get_node_or_null("Showers")
	if not rain:return
	var p:=parent.to_global(pt)
	rain._roof(Rect2(p.x-w*.5,p.z-d*.5,w,d),p.y)

func _lamp(parent:Node3D,g:Geo,pt:Vector3,drop:float)->void:
	g.cyl("iron",.012,.012,drop,pt-Vector3.UP*drop,6)
	h.yard.model(parent,"wooden_lantern_01",pt-Vector3.UP*(drop+.604),.62,.147,-1,68.)
	var light:=OmniLight3D.new()
	light.position=pt-Vector3.UP*(drop+.67)
	light.omni_range=3.84
	light.light_color=Color("ffb65d")
	light.light_energy=.48
	light.distance_fade_enabled=true
	light.distance_fade_begin=23.
	light.distance_fade_length=9.
	parent.add_child(light)

func _beam(g:Geo,surface:String,a:Vector3,b:Vector3,w:float,d:float)->void:
	var basis:=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	g.box_m(surface,Vector3(w,a.distance_to(b)+.01,d),(a+b)*.5,basis)

func _platform(parent:Node3D,g:Geo,pt:Vector3,width:float,depth:float,base:float)->void:
	var rise:=pt.y-base
	g.box("kiln",Vector3(width-.14,rise+.042,depth-.14),pt-Vector3.UP*(rise*.5+.069))
	g.box("plinth",Vector3(width,.188,depth),pt-Vector3.UP*.131)
	g.box("paving",Vector3(width-.36,.063,depth-.36),pt-Vector3.UP*.035)
	h.yard.body(parent,pt-Vector3.UP*(rise*.5+.048),Vector3(width,rise+.096,depth))
	for i in 4:
		var w:=width if i%2==0 else depth
		var d:=depth if i%2==0 else width
		var n:=ceili(w/1.46)
		g.push_tr(pt,i*PI*.5)
		for j in n:
			var x:=w*((j+.5)/n-.5)
			g.box("blue_stone" if j%7 else "lichen",Vector3(w/n-.013,.073,.328),Vector3(x,-.042,d*.5-.154))
		g.pop()

# Walking collision is a continuous slope. The independently cut stone treads,
# shadow seams and overhanging nosings don't trap wheels or the player capsule.
func _steps(parent:Node3D,g:Geo,pt:Vector3,count:int,rise:float,run:float,width:float,turn:=.0)->void:
	var node:=_part(parent,"StoneStairs",pt,turn)
	var tread:=run/count
	var dh:=rise/count
	g.push_tr(pt,turn)
	for i in count:
		var y:=(count-i)*dh
		var z:=tread*(i+.5)
		g.box("plinth",Vector3(width,y+.05,tread),Vector3(0,y*.5-.064,z))
		var seam:=rng.randf_range(-.33,.33)
		for side:float in [-1.,1.]:
			var w:=width*.5-seam*side
			g.box("blue_stone" if (i+int(side))%4 else "lichen",Vector3(w-.009,.069,tread+.038),Vector3(seam+side*w*.5,y-.037,z+.01))
	var pitch:=atan2(rise,run)
	var length:=Vector2(rise,run).length()
	var middle:=Vector3(0,rise*.5,run*.5)
	var ramp:Node3D=h.yard.body(node,middle-Vector3.UP.rotated(Vector3.RIGHT,pitch)*.089,Vector3(width,.24,length+.044))
	ramp.rotation.x=pitch
	for s:float in [-1.,1.]:
		var x:=s*(width*.5+.114)
		var p:=middle+Vector3(x,.067,.0)
		g.box("plinth",Vector3(.257,.312,length+.168),p,0.,pitch)
		g.box("blue_stone",Vector3(.187,.064,length+.079),p+Vector3.UP*.172,0.,pitch)
		var curb:Node3D=h.yard.body(node,p,Vector3(.264,.338,length+.169))
		curb.rotation.x=pitch
		_post(g,Vector3(x,0.,run+.06),.624)
	g.pop()

func _post(g:Geo,pt:Vector3,size:float)->void:
	g.push_tr(pt)
	g.box("plinth",Vector3(.281,.146,.281),Vector3(0,.073,0))
	g.box("plinth",Vector3(.187,size-.11,.187),Vector3(0,size*.5+.028,0))
	g.box("blue_stone",Vector3(.234,.069,.234),Vector3(0,size-.014,0))
	g.cyl("plinth",.073,.125,.086,Vector3(0,size,.0),8)
	g.sphere("plinth",.094,Vector3(0,size+.105,0),1.21,8,4)
	g.pop()

func _rail(parent:Node3D,g:Geo,a:Vector3,b:Vector3,low:=false)->void:
	var span:=a.distance_to(b)
	var n:=ceili(span/2.19)
	var turn:=atan2(a.z-b.z,b.x-a.x)
	var ht:=.57 if low else .78
	g.push_tr(a,turn)
	for i in n+1:
		_post(g,Vector3(i*span/n,0,0),ht+.083)
		if i==n:break
		var dx:=span/n
		var x:=(i+.5)*dx
		g.box("plinth",Vector3(dx,.124,.156),Vector3(x,.088,0))
		g.box("blue_stone",Vector3(dx,.119,.127),Vector3(x,ht-.042,0))
		for j in 4:
			var xx:=x+dx*((j-1.5)*.205)
			g.box("plinth",Vector3(.094,ht-.16,.091),Vector3(xx,ht*.5,0))
			g.box("plinth",Vector3(.137,.054,.124),Vector3(xx,ht-.149,0))
	g.pop()
	h.yard.body(parent,(a+b)*.5+Vector3.UP*(ht*.5),Vector3(span+.17,ht+.12,.152),turn)

func _plant(parent:Node3D,x:float,y:float,z:float,ht:float,species:="pine")->void:
	if not grove or not grove.has_meta(species):return
	var tree:=MeshInstance3D.new()
	tree.mesh=grove.get_meta(species)[rng.randi_range(0,2)][0]
	if tree.mesh.surface_get_material(0)==null:return
	tree.position=Vector3(x,y-.108,z)
	tree.rotation.y=rng.randf_range(-PI,PI)
	tree.scale=Vector3.ONE*(ht/maxf(.6,tree.mesh.get_aabb().size.y))
	tree.visibility_range_end=231.
	tree.visibility_range_end_margin=33.
	parent.add_child(tree)
	h.yard.body(parent,Vector3(x,y+1.32,z),Vector3(.39,2.64,.39))

func _rocks(parent:Node3D,pt:Vector3,size:float,number:int)->void:
	for i in number:
		var p:=pt+Vector3(rng.randf_range(-1.21,1.28),0,rng.randf_range(-.8,.91))*size
		var ht:=size*rng.randf_range(.29,.78)
		h.yard.model(parent,"rock_moss_set_01",p-Vector3.UP*ht*.198,ht,rng.randf_range(-PI,PI),i%5,58.)
		h.yard.model(parent,"detail/fern_02",p+Vector3(.23,-.053,.268)*size,ht*.86,i*2.17,-1,35.)

# Hip roof, in four rotating coordinate frames. The concave sweep along
# the rafter and convex kick at the corner share one continuous elevation.
func _roof_point(w:float,d:float,rise:float,u:float,t:float)->Vector3:
	var tail:=pow(1.-t,2.9)*pow(absf(u),3.92)
	return Vector3(u*(w-d*t),rise*(.36*t+.64*t*t+.276*tail),d*(1.-t))

func _roof(parent:Node3D,g:Geo,trim:Geo,w:float,d:float,eave:float,rise:float)->void:
	var ridge:=w-d
	for i in 4:
		var hw:=w if i%2==0 else d
		var hd:=d if i%2==0 else w
		var frame:=Transform3D(Basis(Vector3.UP,PI*.5*i),Vector3(0,eave,0))
		g.push(frame)
		trim.push(frame)
		# Constant-depth slab below the clay tiles, with boarded soffit.
		var sections:=ceili(hw*2./.87)*2
		for j in sections:
			var l:float=2.*j/sections-1.
			var r:float=2.*(j+1)/sections-1.
			for k in 8:
				var a:=_roof_point(hw,d,rise,l,k*.125)
				var b:=_roof_point(hw,d,rise,l,(k+1)*.125)
				var c:=_roof_point(hw,d,rise,r,(k+1)*.125)
				var e:=_roof_point(hw,d,rise,r,k*.125)
				var back:=Vector3.BACK*(hd-d)
				var thickness:=Vector3.DOWN*.227
				a+=back
				b+=back
				c+=back
				e+=back
				if hw==d and k==7:
					g.tri("roof",a,b,e)
					g.tri("beam",a+thickness,e+thickness,b+thickness)
				else:
					g.quad("roof",a,b,c,e)
					g.quad("beam",a+thickness,e+thickness,c+thickness,b+thickness)
				if k==0:
					g.quad("beam",a,e,e+thickness,a+thickness)
					g.cyl_between("vermilion",a+thickness,e+thickness,.053,8)
					trim.cyl_between("malachite",a+thickness*.64,e+thickness*.64,.029,6)
		# Straight rows stop exactly at their corresponding hip, avoiding
		# the converging triangle fan often seen on pyramidal game roofs.
		var n:=ceili(hw*2./.236)
		for j in n:
			var x:=hw*(2.*(j+.5)/n-1.)
			var stop:=minf(1.,(hw-absf(x))/d)
			var parts:=maxi(1,ceili(stop*6.))
			var before:=_roof_point(hw,d,rise,x/hw,0.)+Vector3(0,.014,hd-d)
			var cap:=before+Vector3(0,-.015,.097)
			trim.cyl_between("crest",before-Vector3.BACK*.061,cap,.094,10)
			trim.cyl_between("blue_stone",cap,cap+Vector3.BACK*.02,.065,10)
			trim.cyl_between("crest",cap+.019*Vector3.BACK,cap+.041*Vector3.BACK,.036,8)
			for k in parts:
				var t:=stop*(k+1)/parts
				var current:=_roof_point(hw,d,rise,x/maxf(.001,hw-d*t),t)+Vector3(0,.014,hd-d)
				trim.cyl_between("crest",before,current,.067,7)
				if k<2 and j%2==0:
					trim.cyl_between("cinnabar2",before-Vector3.UP*.264,current-Vector3.UP*.264,.069,7)
				if k>0 and k%2==0:
					trim.cyl_between("roof",before,before.lerp(current,.055),.076,7)
				before=current
		# Four raised ridges sweep up from the eaves to the central spine.
		var last:=_roof_point(hw,d,rise,1.,0.)+Vector3(0,.102,hd-d)
		var tip:=last
		for k in 12:
			var next:=_roof_point(hw,d,rise,1.,(k+1)/12.)+Vector3(0,.102,hd-d)
			g.cyl_between("crest",last,next,.143,10)
			trim.cyl_between("roof",last+Vector3.UP*.132,next+Vector3.UP*.132,.074,8)
			g.cyl_between("cinnabar2",last-Vector3.UP*.404,next-Vector3.UP*.404,.146,8)
			last=next
		var spur:=tip+Vector3(.197,.25,.197)
		g.cyl_between("crest",tip,spur,.112,9)
		g.cyl_between("crest",spur,spur+Vector3(.022,.32,.022),.064,8)
		trim.sphere("brass",.064,spur+Vector3(.022,.315,.022),1.17,8,4)
		# Wind bell with a split clapper and a narrow leaf sail.
		var p:=tip-Vector3.UP*.53
		trim.cyl("iron",.011,.011,.255,p-Vector3.UP*.191,6)
		trim.cyl("bronze",.039,.099,.128,p-Vector3.UP*.297,12)
		trim.torus("brass",.093,.009,p-Vector3.UP*.293,Basis.IDENTITY,12,5)
		trim.cyl("iron",.006,.006,.135,p-Vector3.UP*.402,6)
		trim.blob("verdigris",p-Vector3.UP*.443,Vector3(.043,.092,.013),7,4)
		trim.pop()
		g.pop()
	var top:=Vector3(0,eave+rise,0)
	if ridge>.012:
		g.box("crest",Vector3(ridge*2.+.11,.384,.344),top+Vector3.UP*.152)
		g.cyl_between("roof",top+Vector3(-ridge,.355,0),top+Vector3(ridge,.355,0),.126,12)
		for s:float in [-1.,1.]:
			var horn:=top+Vector3(s*ridge,.23,0)
			for j in 6:
				var v:=Vector3(s*(.156-.043*j),.136,.0)
				g.cyl_between("crest",horn,horn+v,.19-.02*j,10)
				trim.cyl_between("roof",horn+Vector3(0,.115,.078),horn+v+Vector3(0,.115,.078),.044,7)
				horn+=v
		trim.cyl_between("brass",top+Vector3(-ridge,.235,.18),top+Vector3(ridge,.235,.18),.022,7)
	else:
		g.cyl("crest",.192,.31,.264,top+Vector3.UP*.024,14)
		g.cyl("bronze",.068,.198,.483,top+Vector3.UP*.199,14)
		g.sphere("brass",.128,top+Vector3.UP*.583,1.1,12,6)
		g.cyl("brass",.009,.053,.193,top+Vector3.UP*.687,10)
	_shelter(parent,Vector3(0,eave-.12,0),w*2.-.25,d*2.-.25)

func _pillar(parent:Node3D,g:Geo,trim:Geo,p:Vector3,height:float,r:float)->void:
	trim.card("touch",p+Vector3.UP*.017,Vector3.RIGHT,Vector3.FORWARD,r*3.85,r*3.85)
	g.box("blue_stone",Vector3(r*3.1,.123,r*3.1),p+Vector3.UP*.061)
	g.cyl("plinth",r*1.38,r*1.58,.147,p+Vector3.UP*.122,12)
	g.cyl("blue_stone",r*1.22,r*1.36,.098,p+Vector3.UP*.267,16)
	g.cyl("vermilion",r*.89,r,height-.29,p+Vector3.UP*.323,16)
	for y:float in [.362,height-.573]:
		trim.cyl("cinnabar2",r*1.081,r*1.081,.067,p+Vector3.UP*y,16)
		trim.cyl("brass",r*1.088,r*1.088,.014,p+Vector3.UP*(y+.017),16)
	h.yard.body(parent,p+Vector3.UP*height*.5,Vector3(r*2.09,height,r*2.09))
	# Tiered block-and-arm brackets. Their crosses meet the purlins above.
	var c:=p+Vector3.UP*height
	for i in 3:
		var reach:=.581+i*.487
		var q:=c+Vector3.UP*(.112+.184*i)
		g.box("malachite" if i!=1 else "azure",Vector3(.302,.159,reach),q)
		g.box("cinnabar2",Vector3(reach,.192,.225),q)
		for sign_:float in [-1.,1.]:
			for dir:Vector3 in [Vector3.RIGHT,Vector3.BACK]:
				var end:=q+dir*sign_*(reach*.5-.063)
				trim.box("malachite",Vector3(.168,.156,.168),end+Vector3.UP*.075)
				trim.box("ochre",Vector3(.178,.03,.178),end+Vector3.UP*.118)
				trim.box("azure",Vector3(.201,.081,.201),end+Vector3.UP*.173)
	for dir:Vector3 in [Vector3.RIGHT,Vector3.BACK,Vector3.FORWARD,Vector3.LEFT]:
		_beam(trim,"cinnabar2",c+dir*.18-Vector3.UP*.038,c+dir*.977+Vector3.UP*.598,.133,.131)

func _lintel(g:Geo,trim:Geo,a:Vector3,b:Vector3)->void:
	var dx:=a.distance_to(b)
	var xf:=Transform3D(Basis(Vector3.UP,atan2(a.z-b.z,b.x-a.x)),(a+b)*.5)
	g.push(xf)
	trim.push(xf)
	g.box("azure",Vector3(dx+.084,.48,.232),Vector3(0,-.243,0))
	g.box("vermilion",Vector3(dx+.27,.18,.25),Vector3(0,.57,.0))
	for s:float in [-1.,1.]:
		g.box("malachite",Vector3(dx+.09,.106,.28),Vector3(.0,-.24+s*.205,0))
		trim.box("ochre",Vector3(dx-.27,.019,.301),Vector3(0,-.24+s*.163,0))
		for edge:float in [-1.,1.]:
			if s>0.:_beam(trim,"vermilion",Vector3(edge*(dx*.5-.133),-1.017,0),Vector3(edge*(dx*.5-.767),-.46,0),.117,.132)
			trim.box("ochre",Vector3(.173,.173,.023),Vector3(edge*(dx*.5-.76),-.24,.13*s),0.,0.,PI*.25)
			trim.box("malachite",Vector3(.114,.114,.026),Vector3(edge*(dx*.5-.76),-.24,.141*s),0.,0.,PI*.25)
			trim.box("ochre",Vector3(dx*.5-.917,.022,.025),Vector3(edge*(dx*.25-.405),-.24,.119*s))
		trim.blob("brass",Vector3(0,-.24,.144*s),Vector3(.154,.123,.031),10,5)
		trim.blob("malachite",Vector3(0,-.24,.158*s),Vector3(.122,.095,.031),10,5)
	trim.pop()
	g.pop()

func _court(parent:Node3D)->void:
	var g:=Geo.new(m)
	var trim:=Geo.new(m)
	_platform(parent,g,Vector3(0,COURT,-19.16),31.2,24.52,0.)
	_steps(parent,g,Vector3(0,0,-6.9),4,COURT,2.02,4.92)
	_platform(parent,g,Vector3(0,FLOOR,-25.49),17.67,11.68,COURT)
	_steps(parent,g,Vector3(0,COURT,-19.65),6,FLOOR-COURT,3.03,4.42)
	for j in 3:
		for k in 4:
			g.box("blue_stone" if (k+j)%3 else "lichen",Vector3(1.219,.107,.394),Vector3((k-1.5)*1.24,-.031,-4.64+j*.411),rng.randf_range(-.01,.01))
	for j in 16:
		for k in 3:
			g.box("blue_stone" if (j+k)%7 else "lichen",Vector3(1.13,.071,.576),Vector3((k-1)*1.152,COURT-.024,-7.53-.586*j))
	for s:float in [-1.,1.]:
		_rail(parent,trim,Vector3(2.59*s,FLOOR,-19.849),Vector3(8.613*s,FLOOR,-19.849))
		_rail(parent,trim,Vector3(8.613*s,FLOOR,-20.14),Vector3(8.613*s,FLOOR,-31.05))
		_rail(parent,trim,Vector3(s*2.89,COURT,-7.143),Vector3(s*15.31,COURT,-7.143),true)
		# Plaster perimeter walls on masonry feet, capped with downturned tile.
		var side:=Vector3(s*15.372,COURT,-19.28)
		_wall(parent,g,trim,side,23.94,PI*.5)
		_wall(parent,g,trim,Vector3(s*12.168,COURT,-31.12),6.46,0.)
		_wall(parent,g,trim,Vector3(s*10.88,COURT,-18.97),8.57,.0)
		# Pine planters framing the main approach. Leave broad routes through
		# to both the east bell and the west pavilion behind the root beds.
		var bed:=Vector3(s*4.77,COURT,-9.382)
		_planter(parent,g,bed,3.08,2.688)
		_plant(parent,bed.x,bed.y+.153,bed.z,7.84 if s<0 else 6.74,"pine" if s<0 else "ginkgo")
		_rocks(parent,bed+Vector3.UP*.19,.726,4)
		_plant(parent,s*12.377,COURT,-24.37,9.16 if s<0 else 8.07)
		_rocks(parent,Vector3(s*12.32,COURT,-24.144),1.85,5)
		_plant(parent,s*14.18,COURT,-28.9,6.43,"juniper")
		_rocks(parent,Vector3(s*5.02,COURT,-18.506),.92,4)
		_rocks(parent,Vector3(s*6.11,.0,-5.725),.93,3)
		_stone_lamp(g,trim,Vector3(s*3.196,COURT,-15.65))
		_stone_lamp(g,trim,Vector3(s*3.47,0.,-5.41))
		for z:float in [-15.65,-5.41]:
			h.yard.body(parent,Vector3(s*(3.196 if z< -10 else 3.47),.745+(COURT if z< -10 else 0.),z),Vector3(.591,1.48,.591))
	# Low lacquered directional signs don't obstruct the vista from the trail.
	for s:float in [-1.,1.]:
		var pt:=Vector3(3.288*s,COURT+.834,-11.013)
		g.box("beam",Vector3(.107,.877,.112),pt-Vector3.UP*.393)
		_plaque(parent,trim,"东亭  ·  撞钟" if s>0 else "西亭  ·  读碑",pt+Vector3.BACK*.112,1.445,.36,.118)
		h.yard.body(parent,pt-Vector3.UP*.36,Vector3(.12,.92,.12))
	h.yard.mesh(g,parent,"StairsAndWalls",312.)
	h.yard.mesh(trim,parent,"Parapets",107.)
	_drift(parent)

func _drift(parent:Node3D)->void:
	var source:=h.world.get_node_or_null("Ginkgo") as MultiMeshInstance3D
	if not source or not source.multimesh:return
	var group:=MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.use_colors=true
	group.mesh=source.multimesh.mesh
	group.instance_count=186
	for i in group.instance_count:
		var theta:=rng.randf_range(-PI,PI)
		var x:=4.77+cos(theta)*rng.randf_range(1.79,4.643)
		var z:=-9.382+sin(theta)*rng.randf_range(1.674,3.85)
		var p:=Vector3(x,COURT+(.019 if x<1.728 else .007),minf(z,-7.189))
		var rot:=Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3.ONE*rng.randf_range(.634,1.247))
		group.set_instance_transform(i,Transform3D(rot,p))
		group.set_instance_color(i,Color("e8b042").lerp(Color("92652c"),rng.randf()))
	var scattering:=MultiMeshInstance3D.new()
	scattering.multimesh=group
	scattering.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scattering.visibility_range_end=27.
	parent.add_child(scattering)

func _wall(parent:Node3D,g:Geo,trim:Geo,pt:Vector3,span:float,turn:float)->void:
	g.push_tr(pt,turn)
	g.box("kiln",Vector3(span,.588,.376),Vector3(0,.294,0))
	g.box("lime",Vector3(span,1.457,.306),Vector3(.0,1.288,.0))
	g.box("blue_stone",Vector3(span+.05,.085,.404),Vector3(0,.588,0))
	for s:float in [-1.,1.]:
		g.box("roof",Vector3(span+.219,.117,.438),Vector3(0,2.095,s*.187),0.,s*.318)
	g.box("crest",Vector3(span+.276,.209,.163),Vector3(0,2.206,0))
	var n:=ceili(span/3.77)
	for j in n+1:
		g.box("kiln",Vector3(.372,2.184,.441),Vector3(span*(float(j)/n-.5),1.068,0))
		g.box("crest",Vector3(.468,.167,.456),Vector3(span*(float(j)/n-.5),2.171,0))
	g.pop()
	trim.push_tr(pt,turn)
	n=ceili(span/.26)
	for j in n:
		var x:=span*((j+.5)/n-.5)
		for s:float in [-1.,1.]:
			trim.cyl_between("crest",Vector3(x,2.193,0),Vector3(x,2.063,s*.421),.067,6)
	trim.pop()
	h.yard.body(parent,pt+Vector3.UP,Vector3(span,2.19,.381),turn)

func _planter(parent:Node3D,g:Geo,pt:Vector3,width:float,depth:float)->void:
	g.box("kiln",Vector3(width,.241,depth),pt+Vector3.UP*.127)
	g.box("plinth",Vector3(width+.12,.117,depth+.128),pt+Vector3.UP*.242)
	g.box("elm",Vector3(width-.321,.039,depth-.336),pt+Vector3.UP*.296)
	h.yard.body(parent,pt+Vector3.UP*.165,Vector3(width,.332,depth))

func _stone_lamp(g:Geo,trim:Geo,pt:Vector3)->void:
	g.push_tr(pt)
	trim.push_tr(pt)
	trim.card("touch",Vector3.UP*.009,Vector3.RIGHT,Vector3.FORWARD,.716,.716)
	g.box("blue_stone",Vector3(.66,.146,.66),Vector3(0,.073,0))
	g.cyl("plinth",.16,.303,.214,Vector3(0,.138,0),8)
	g.cyl("plinth",.126,.161,.594,Vector3(0,.325,0),8)
	g.cyl("plinth",.316,.134,.154,Vector3(0,.885,0),8)
	g.box("blue_stone",Vector3(.58,.105,.58),Vector3(0,1.07,0))
	g.box("paper_light",Vector3(.356,.329,.364),Vector3(0,1.265,0))
	for x:float in [-.19,.19]:
		for z:float in [-.19,.19]:
			trim.box("plinth",Vector3(.091,.366,.091),Vector3(x,1.267,z))
		trim.box("iron",Vector3(.017,.356,.419),Vector3(x*.35,1.265,0))
		trim.box("iron",Vector3(.419,.356,.017),Vector3(0,1.265,x*.35))
	g.cyl("blue_stone",.237,.537,.161,Vector3(0,1.421,0),4,PI*.25)
	g.cyl("plinth",.094,.225,.119,Vector3(0,1.568,0),4,PI*.25)
	trim.sphere("plinth",.093,Vector3(0,1.722,0),1.31,10,5)
	g.pop()
	trim.pop()

func _hall(parent:Node3D)->void:
	var hall:=_part(parent,"MeditationHall",Vector3(0,FLOOR,-25.49))
	var g:=Geo.new(m)
	var trim:=Geo.new(m)
	const H:=4.21
	_roof(hall,g,trim,9.68,6.56,H+.88,3.56)
	# Three bays, solid rear wall, deep portico, open central bay.
	g.box("board",Vector3(15.211,.087,7.04),Vector3(0,-.031,-1.181))
	g.box("lime",Vector3(15.533,4.921,.418),Vector3(0,2.457,-4.68))
	g.box("kiln",Vector3(15.697,.906,.506),Vector3(0,.453,-4.68))
	h.yard.body(hall,Vector3(0,2.336,-4.68),Vector3(15.61,4.67,.46))
	for s:float in [-1.,1.]:
		g.box("lime",Vector3(.376,4.94,6.965),Vector3(s*7.56,2.467,-1.191))
		g.box("kiln",Vector3(.476,.906,6.99),Vector3(s*7.56,.453,-1.191))
		h.yard.body(hall,Vector3(s*7.55,2.36,-1.177),Vector3(.461,4.72,7.026))
		for z:float in [-4.691,-1.21,2.281,4.617]:
			_pillar(hall,g,trim,Vector3(7.551*s,0,z),H,.224)
		for z:float in [-4.691,2.281,4.617]:
			_pillar(hall,g,trim,Vector3(2.523*s,0,z),H,.231)
		_lintel(g,trim,Vector3(s*7.552,H,2.281),Vector3(s*7.552,H,4.617))
		g.box("kiln",Vector3(4.934,.731,.311),Vector3(5.029*s,.356,2.281))
		g.box("beam",Vector3(4.911,.144,.383),Vector3(5.029*s,.745,2.281))
		h.yard.body(hall,Vector3(s*5.029,1.849,2.281),Vector3(4.968,3.78,.291))
		for j in 4:
			_lattice(g,trim,Vector3(s*(3.187+1.21*j),2.217,2.281))
		_lamp(hall,trim,Vector3(s*4.881,H-.489,4.596),.169)
		# Open door leaves are folded back into the deep jambs.
		for k in 2:
			var panel:=Vector3(2.249*s,1.734,1.646-k*1.21)
			g.box("cinnabar2",Vector3(.149,3.466,1.208),panel)
			for offset:float in [-.49,.49]:
				trim.box("vermilion",Vector3(.205,3.421,.081),panel+Vector3.BACK*offset)
			for offset:float in [-1.56,-.692,.643,1.51]:
				trim.box("vermilion",Vector3(.217,.092,1.168),panel+Vector3.UP*offset)
				for dz:float in [-.412,.0,.412]:
					trim.sphere("brass",.044,panel+Vector3(-s*.108,offset,dz),1.,8,4)
		h.yard.body(hall,Vector3(s*2.257,1.743,1.049),Vector3(.192,3.456,2.451))
		var scroll:=Vector3(2.525*s,1.985,4.872)
		trim.box("cinnabar2",Vector3(.446,2.975,.087),scroll)
		var couplet:="松\n声\n随\n客\n入" if s>0. else "山\n色\n到\n窗\n前"
		_text(hall,couplet,scroll+Vector3.BACK*.057,.303)
	for z:float in [-4.688,2.281,4.616]:
		for j in 3:
			_lintel(g,trim,Vector3(-7.554+j*5.036,H,z),Vector3(-2.518+j*5.036,H,z))
	g.box("beam",Vector3(15.59,1.08,.292),Vector3(0,H+.193,2.281))
	g.box("pine",Vector3(15.791,.207,9.746),Vector3(0,H+.744,0))
	for s:float in [-1.,1.]:
		g.box("beam",Vector3(15.69,.814,.196),Vector3(0,H+1.038,s*4.617))
		g.box("beam",Vector3(.202,.826,9.531),Vector3(7.55*s,H+1.033,.0))
	# Painted ceiling boards and a suspended coffer over the main bay.
	for j in 17:
		var x:=(j-8)*.936
		trim.box("cinnabar2",Vector3(.169,.223,9.432),Vector3(x,H+.552,0))
	for j in 5:
		var inset:=3.73-j*.47
		trim.box("azure" if j%2==0 else "malachite",Vector3(inset,.085,inset),Vector3(0,4.64-.076*j,-1.055))
		trim.torus("ochre",inset*.482,.03,Vector3(0,4.594-.076*j,-1.055),Basis.IDENTITY,20,5)
	_plaque(hall,trim,"松  风  古  寺",Vector3(0,H-.565,4.949),3.609,1.122,.479)
	_plaque(hall,trim,"静   室",Vector3(0,H-.413,2.462),1.526,.698,.309)
	h.yard.mesh(g,hall,"ThreeBays",412.)
	h.yard.mesh(trim,hall,"TileRowsAndLattice",106.)
	h.zone("west_temple_hall",AABB(hall.to_global(Vector3(-7.43,-.17,-4.542)),Vector3(14.86,4.992,6.804)))
	_study(hall)

func _lattice(g:Geo,trim:Geo,pt:Vector3)->void:
	g.box("silk",Vector3(1.198,2.884,.058),pt)
	for s:float in [-1.,1.]:
		g.box("vermilion",Vector3(.077,2.874,.181),pt+Vector3.RIGHT*(s*.57))
		g.box("vermilion",Vector3(1.178,.09,.178),pt+Vector3.UP*(s*1.401))
		g.box("cinnabar2",Vector3(1.171,.452,.133),pt+Vector3.UP*(s*1.18))
		trim.box("ochre",Vector3(.298,.298,.172),pt+Vector3.UP*(s*1.145),0,0,PI*.25)
		trim.box("vermilion",Vector3(.247,.247,.191),pt+Vector3.UP*(s*1.145),0,0,PI*.25)
	for i in 5:
		trim.box("beam",Vector3(.034,1.921,.126),pt+Vector3.RIGHT*((i-2)*.183))
	for i in 7:
		trim.box("beam",Vector3(1.108,.043,.11),pt+Vector3.UP*((i-3)*.267))
	for i in 3:
		trim.box("beam",Vector3(.378,.378,.126),pt+Vector3.UP*((i-1)*.534),0,0,PI*.25)
		trim.box("ochre",Vector3(.226,.226,.148),pt+Vector3.UP*((i-1)*.534),0,0,PI*.25)

func _study(hall:Node3D)->void:
	var g:=Geo.new(m)
	var smoke:=ShaderMaterial.new()
	smoke.shader=preload("res://shaders/west_temple_incense.gdshader")
	m["incense"]=smoke
	var wisps:=Geo.new(m)
	g.box("malachite",Vector3(1.779,2.85,.079),Vector3(0,2.473,-4.419))
	g.box("parch",Vector3(1.604,2.563,.024),Vector3(0,2.473,-4.37))
	_text(hall,"禅",Vector3(0,2.568,-4.349),.961,0.,Color("302c25"))
	g.box("red",Vector3(.156,.156,.009),Vector3(-.499,1.719,-4.349))
	_text(hall,"山",Vector3(-.499,1.719,-4.341),.089,0.,Color("ead7a9"))
	for s:float in [-1.,1.]:
		var scroll:=Vector3(s*4.819,2.073,-4.398)
		g.box("beam",Vector3(3.492,1.999,.113),scroll)
		g.box("parch",Vector3(3.364,1.86,.027),scroll+Vector3.BACK*.068)
		g.card("panorama" if s>0. else "shanshui",scroll+Vector3.BACK*.087,Vector3.RIGHT,Vector3.UP,1.611,.863)
		var y:=2.473+s*1.449
		g.cyl_between("beam",Vector3(-1.063,y,-4.38),Vector3(1.063,y,-4.38),.041,10)
		g.box("damask",Vector3(.431,2.55,.044),Vector3(s*1.404,2.473,-4.409))
		g.box("parch",Vector3(.372,2.418,.024),Vector3(s*1.404,2.473,-4.368))
		_text(hall,"风\n来\n松\n自\n语" if s>0. else "云\n去\n月\n常\n明",Vector3(s*1.404,2.473,-4.349),.232,0.,Color("493729"))
		for j in 3:
			# Coiled rush cushions, a cloth binding and a dished centre.
			var pad:=Vector3(s*3.986,.023,-2.893+j*1.764)
			_mat(g,pad,.416)
			h.action("west_temple_mat_%s_%d"%[("e" if s>0 else "w"),j],hall.to_global(pad+Vector3.UP*.391),1.891,"坐在蒲团上看山水",_rest.bind(hall,pad+Vector3.UP*1.062,Vector3(-s*3.91,2.034,-4.336)))
		h.yard.model(hall,"furniture/antique_ceramic_vase_01",Vector3(s*2.057,.013,-3.62),.975,-s*.329)
		h.yard.model(hall,"furniture/potted_plant_02",Vector3(s*6.769,.022,1.36),1.074,s*1.217)
		_lamp(hall,g,Vector3(s*2.761,4.47,-2.173),1.172)
		_bench(hall,g,Vector3(s*6.764,.024,-1.324),PI*.5,3.178)
	var table:=Vector3(0,.012,-3.758)
	h.yard.model(hall,"furniture/chinese_console_table",table,.911)
	h.yard.body(hall,table+Vector3.UP*.51,Vector3(2.388,1.024,.501))
	for s:float in [-1.,1.]:
		var candle:=table+Vector3(s*.842,.91,.034)
		g.cyl("bronze",.069,.119,.058,candle,16)
		g.cyl("brass",.027,.044,.228,candle+Vector3.UP*.038,14)
		g.torus("brass",.089,.019,candle+Vector3.UP*.276,Basis.IDENTITY,16,5)
		g.cyl("bronze",.111,.029,.048,candle+Vector3.UP*.225,16)
		g.cyl("red",.041,.048,.214,candle+Vector3.UP*.272,17)
		g.cyl("char",.004,.004,.023,candle+Vector3.UP*.482,6)
		g.blob("paper_light",candle+Vector3.UP*.524,Vector3(.014,.038,.014),9,4)
		# A branch of last winter's red berries.
		var stem:=Vector3(s*2.055,.913,-3.626)
		for j in 5:
			var tip:=stem+Vector3(s*(.334-j*.14),.414+.176*cos(j*2.184),sin(j*3.714)*.162)
			g.cyl_between("beam",stem-Vector3.UP*.071,tip,.008,6)
			for k in 4:
				var point:=stem.lerp(tip,.59+.114*k)
				var bud:=point+Vector3(.084*cos(2.137*k+j),.064,.065*sin(1.174*k))
				g.cyl_between("beam",point,bud,.005,5)
				g.sphere("vermilion",.017,bud,.918,7,4)
	_burner(g,wisps,table+Vector3.UP*.91)
	_mat(g,Vector3(.0,.023,-1.317),.483)
	h.action("west_temple_sit",hall.to_global(Vector3(0,.599,-1.32)),2.294,"坐在蒲团上望庭院",_rest.bind(hall,Vector3(.0,1.161,-1.313),Vector3(0,1.012,13.3)))
	h.yard.mesh(g,hall,"IncenseAndInk",59.)
	var fog:=wisps.commit(hall,"Incense",false)
	fog.visibility_range_end=24.
	fog.visibility_range_end_margin=2.5

func _mat(g:Geo,pt:Vector3,r:float)->void:
	g.card("touch",pt-Vector3.UP*.005,Vector3.RIGHT,Vector3.FORWARD,r*1.752,r*1.752)
	g.cyl("rush",r*.95,r,.112,pt,28)
	g.torus("gingham",r*.977,.031,pt+Vector3.UP*.071,Basis.IDENTITY,24,6)
	for i in 7:
		g.torus("rush",r*(.92-.129*i),r*.069,pt+Vector3.UP*(.116-.0018*i),Basis.IDENTITY,22,5)

func _burner(g:Geo,wisps:Geo,pt:Vector3)->void:
	g.cyl("bronze",.184,.209,.039,pt,24)
	g.cyl("verdigris",.22,.127,.083,pt+Vector3.UP*.033,24)
	g.cyl("bronze",.187,.224,.094,pt+Vector3.UP*.113,24)
	g.torus("brass",.194,.018,pt+Vector3.UP*.201,Basis.IDENTITY,24,6)
	g.cyl("ash",.187,.181,.016,pt+Vector3.UP*.186,24)
	for s:float in [-1.,1.]:
		g.torus("bronze",.074,.012,pt+Vector3(s*.231,.178,0),Basis(Vector3.RIGHT,PI*.5),18,6)
	for i in range(-1,2):
		var fire:=pt+Vector3(.042*i,.556-.032*absf(i),.0)
		g.cyl_between("oxide",pt+Vector3(.026*i,.191,.0),fire,.006,7)
		g.sphere("coals",.0076,fire,.87,7,4)
	for direction:Vector3 in [Vector3.RIGHT,Vector3.BACK]:
		wisps.card("incense",pt+Vector3.UP*.978,direction,Vector3.UP,.274,.452)

func _bench(parent:Node3D,g:Geo,pt:Vector3,yaw:float,span:float)->void:
	g.push_tr(pt,yaw)
	g.card("touch",Vector3.UP*.006,Vector3.RIGHT,Vector3.FORWARD,span*.637,.612)
	for i in 3:
		g.box("frame",Vector3(span,.058,.151),Vector3(0,.469,(i-1)*.158))
	for s:float in [-1.,1.]:
		g.box("beam",Vector3(span-.178,.115,.081),Vector3(0,.389,s*.155))
		g.box("beam",Vector3(.192,.13,.536),Vector3(s*(span*.5-.29),.353,0))
		g.box("plinth",Vector3(.274,.322,.483),Vector3(s*(span*.5-.29),.164,0))
		g.box("blue_stone",Vector3(.369,.084,.551),Vector3(s*(span*.5-.29),.042,0))
	g.pop()
	h.yard.body(parent,pt+Vector3.UP*.245,Vector3(span,.491,.454),yaw)

func _rest(parent:Node3D,pos:Vector3,look:Vector3)->void:
	if h.seated:return
	h.sit(parent.to_global(pos),parent.to_global(look))

func _terrace(parent:Node3D)->void:
	var g:=Geo.new(m)
	var trim:=Geo.new(m)
	_platform(parent,g,Vector3(0,DECK,13.739),18.85,12.478,0.)
	for s:float in [-1.,1.]:
		_steps(parent,g,Vector3(1.937*s,0,7.5),7,DECK,3.191,2.81,PI)
		_rail(parent,trim,Vector3(s*3.789,DECK,7.717),Vector3(s*9.18,DECK,7.717))
		_rail(parent,trim,Vector3(s*9.185,DECK,8.035),Vector3(s*9.185,DECK,19.43))
		_rocks(parent,Vector3(6.09*s,0,5.815),1.06,4)
	_rail(parent,trim,Vector3(-9.182,DECK,19.76),Vector3(9.182,DECK,19.76),true)
	_plant(parent,9.924,0.,6.347,7.481)
	_plant(parent,-10.483,0.,18.923,10.178)
	_planter(parent,g,Vector3(-6.65,DECK,10.282),3.897,2.598)
	_plant(parent,-6.914,DECK+.193,10.212,7.186)
	_rocks(parent,Vector3(-6.49,DECK+.235,10.381),.713,4)
	_rocks(parent,Vector3(-8.11,DECK,8.628),.393,3)
	_bench(parent,trim,Vector3(-4.595,DECK,16.325),.138,3.07)
	_stone_lamp(g,trim,Vector3(-8.24,DECK,18.67))
	_stone_lamp(g,trim,Vector3(8.24,DECK,18.67))
	# Between the two flights, a standing stone inscribed on the road side.
	g.box("blue_stone",Vector3(.737,.222,1.372),Vector3(0,.116,5.651))
	g.box("plinth",Vector3(.667,1.799,.381),Vector3(0,1.067,5.378))
	g.box("blue_stone",Vector3(.812,.155,.477),Vector3(0,1.995,5.378))
	g.cyl("crest",.192,.587,.203,Vector3(0,2.036,5.378),4,PI*.25)
	_text(parent,"听\n松\n台",Vector3(0,1.117,5.173),.314,PI,Color("812e18"))
	h.yard.body(parent,Vector3(0,1.031,5.378),Vector3(.693,2.061,.482))
	h.action("west_temple_view",parent.to_global(Vector3(-4.592,DECK+.78,16.335)),2.05,"坐看山谷",_rest.bind(parent,Vector3(-4.594,DECK+1.352,16.469),Vector3(-1.387,DECK-3.33,56.5)))
	h.action("west_temple_rail",parent.to_global(Vector3(.0,DECK+.891,19.721)),2.365,"倚栏远眺",_rest.bind(parent,Vector3(0.,DECK+1.587,19.294),Vector3(.0,DECK-4.65,62.)))
	h.yard.mesh(g,parent,"TwoFlights",304.)
	h.yard.mesh(trim,parent,"RidgeParapet",127.)

func _tower(parent:Node3D,pt:Vector3,kind:int)->void:
	var node:=_part(parent,["BronzeBell","PineStele","WindPavilion"][kind],pt,PI if kind==2 else 0.)
	var g:=Geo.new(m)
	var trim:=Geo.new(m)
	var w:=2.659 if kind==2 else 2.342
	var ht:=3.588 if kind==2 else 3.439
	_roof(node,g,trim,w+1.396,w+1.396,ht+.793,2.916 if kind==2 else 2.558)
	for i in 4:
		var p:=Vector3(w,0,w).rotated(Vector3.UP,i*PI*.5)
		var q:=p.rotated(Vector3.UP,PI*.5)
		_pillar(node,g,trim,p,ht,.168)
		_lintel(g,trim,p+Vector3.UP*ht,q+Vector3.UP*ht)
		# Upper bearing beam and seated tie bear on the bracket arms.
		g.push_tr(Vector3.ZERO,i*PI*.5)
		g.box("beam",Vector3(2.*w+.251,.642,.234),Vector3(0,ht+.964,w))
		g.box("cinnabar2",Vector3(2.*w+.381,.141,.373),Vector3(0,ht+1.298,w))
		g.pop()
	g.box("pine",Vector3(2.*w+.185,.16,2.*w+.186),Vector3(0,ht+1.273,.0))
	for j in 7:
		var x:=(j-3)*w*.286
		trim.box("beam",Vector3(.125,.18,w*2.),Vector3(x,ht+1.113,0))
	for j in 3:
		var extent:=1.634-j*.31
		trim.box("malachite" if j%2 else "azure",Vector3(extent,.083,extent),Vector3(0,ht+.993-.081*j,.0),0.,0.,0.)
		trim.torus("brass",extent*.384,.025,Vector3(0,ht+.953-.081*j,.0),Basis.IDENTITY,16,5)
	var plaque:String=["暮  钟","山  记","听 松 台"][kind]
	_plaque(node,trim,plaque,Vector3(0,ht-.385,w+.22),2.142,.863,.357)
	for s:float in [-1.,1.]:
		_lamp(node,trim,Vector3(1.418*s,ht-.483,w),.124)
	if kind==0:
		_bell(node,g,trim)
	elif kind==1:
		_stele(node,g,trim)
	else:
		_bench(node,trim,Vector3(0,0,-.997),.0,3.694)
		h.action("west_temple_pavilion",node.to_global(Vector3(.0,.815,-.988)),2.062,"坐在亭下听松",_rest.bind(node,Vector3(.0,1.353,-1.081),Vector3(.0,-1.726,-31.91)))
		for s:float in [-1.,1.]:
			_bench(node,trim,Vector3(s*(w-.212),0,.131),PI*.5,3.579)
	h.yard.mesh(g,node,"SweptEaves",323.)
	h.yard.mesh(trim,node,"Scrollwork",98.)

func _stele(node:Node3D,g:Geo,trim:Geo)->void:
	g.box("blue_stone",Vector3(1.741,.236,.944),Vector3(.0,.118,-.899))
	g.box("plinth",Vector3(1.547,.35,.667),Vector3(.0,.356,-.899))
	g.box("blue_stone",Vector3(1.357,1.633,.347),Vector3(.0,1.295,-.899))
	g.box("plinth",Vector3(1.514,.175,.448),Vector3(.0,2.197,-.899))
	g.cyl("blue_stone",.323,.631,.118,Vector3(.0,2.274,-.899),8)
	for i in 3:
		var poem:String=["风\n穿\n松\n叶","钟\n过\n千\n峰","山\n静\n如\n初"][i]
		_text(node,poem,Vector3(.369-i*.369,1.326,-.715),.177,0.,Color("cebc99"))
	_bench(node,trim,Vector3(-1.83,0,0),PI*.5,3.058)
	h.yard.body(node,Vector3(.0,1.136,-.899),Vector3(1.548,2.277,.686))
	h.action("west_temple_stele",node.to_global(Vector3(.0,1.322,-.712)),2.63,"拂去松针，读石碑",_read)
	h.action("west_temple_west",node.to_global(Vector3(-1.83,.747,.03)),1.821,"坐听东亭钟声",_listen.bind(node))

func _listen(node:Node3D)->void:
	_rest(node,Vector3(-1.787,1.313,.229),Vector3(20.78,1.612,.0))
	if not voice.playing and not moving:_strike()

func _read()->void:
	h.sound("paper",h.player.global_position)
	h.note("松风寺 · 西亭小记","风穿松叶，钟过千峰，山静如初。\n\n走出西亭，穿过石径，对面檐下悬着一口铜钟。木杵轻轻一送，钟声先到庭院，隔一会儿，才听见山那边的回音。\n\n拾级往北，进禅堂坐一坐。从门里望出去，两株树之间，正好框着一段来时的路。")

# A double suspension keeps the oak striker parallel through its arc.
const AXLE:=Vector3(1.009,3.064,-.291)
const ROPE:=1.851
const IMPACT:=.833
var lines:Array[Node3D]=[]

func _bell(node:Node3D,g:Geo,trim:Geo)->void:
	const X:=-.519
	const Z:=-.291
	g.box("beam",Vector3(4.86,.298,.273),Vector3(0,AXLE.y+.149,Z))
	for s:float in [-1.,1.]:
		g.box("beam",Vector3(.213,.216,4.715),Vector3(1.99*s,AXLE.y+.186,.0))
		for i in 2:
			var x:=X+s*(.151+i*.062)
			trim.box("iron",Vector3(.031,.334,.329),Vector3(x,AXLE.y+.141,Z))
	bronze=_part(node,"CastBronze",Vector3(X,AXLE.y,Z))
	var shell:=Geo.new(m)
	shell.push_tr(Vector3(0,-AXLE.y,0))
	# The flared lower edge, re-entrant waist and closed crown form one shell.
	var profile:=[Vector2(.042,2.579),Vector2(.263,2.534),Vector2(.409,2.462),Vector2(.469,2.361),Vector2(.503,2.152),Vector2(.526,1.794),Vector2(.547,1.386),Vector2(.578,1.086),Vector2(.651,.93),Vector2(.673,.823),Vector2(.636,.78),Vector2(.582,.801),Vector2(.572,.918),Vector2(.487,1.136),Vector2(.414,2.27),Vector2(.296,2.418),Vector2(.038,2.441)]
	for i in 40:
		var a:=TAU*i/40.
		var b:=TAU*(i+1)/40.
		for j in profile.size()-1:
			var p:Vector2=profile[j]
			var q:Vector2=profile[j+1]
			var finish:="verdigris" if j in [2,8,12] else "bronze"
			shell.quad(finish,_rim(a,p),_rim(b,p),_rim(b,q),_rim(a,q))
	for row in [[.464,2.382],[.492,2.27],[.516,2.051],[.52,2.003],[.547,1.446],[.551,1.396],[.582,1.094],[.61,1.00]]:
		shell.torus("brass",row[0],.012,Vector3(0,row[1],0),Basis.IDENTITY,32,5)
	for i in 8:
		var yaw:=TAU*i/8.
		shell.push_tr(Vector3.ZERO,yaw)
		shell.cyl_between("brass",Vector3(.176,2.027,.482),Vector3(.194,1.423,.511),.014,6)
		for j in 3:
			var a:=(j-1)*.222
			shell.sphere("brass",.028,Vector3(.504*sin(a),2.155,.504*cos(a)),1.,8,4)
		if i%2==0:
			shell.torus("brass",.122,.018,Vector3(0,1.213,.566),Basis(Vector3.RIGHT,PI*.5),18,5)
			shell.cyl_between("bronze",Vector3(0,1.213,.52),Vector3(0,1.213,.598),.096,18)
		else:
			shell.torus("verdigris",.101,.018,Vector3(0,1.716,.53),Basis(Vector3.RIGHT,PI*.5),12,5)
			shell.sphere("brass",.047,Vector3(0,1.716,.53),.984,8,4)
		shell.pop()
	for i in 4:
		var yaw:=i*PI*.5
		var pt:=Vector3(.0,1.719-AXLE.y,.552).rotated(Vector3.UP,yaw)
		var character:String=["松","风","明","月"][i]
		_text(bronze,character,pt,.193,yaw,Color("d6ad62"))
	shell.cyl("bronze",.107,.228,.124,Vector3(0,2.529,0),18)
	shell.torus("bronze",.152,.043,Vector3(0,2.737,0),Basis(Vector3.RIGHT,PI*.5),20,7)
	trim.torus("iron",.156,.028,Vector3(X,2.963,Z),Basis(Vector3.BACK,PI*.5),18,6)
	shell.pop()
	h.yard.mesh(shell,bronze,"BellAndInscription",76.)
	h.yard.body(node,Vector3(X,1.307,Z),Vector3(1.096,2.334,1.133))
	h.yard.body(node,Vector3(1.006,1.215,Z),Vector3(1.571,.278,.248))
	for s:float in [-1.,1.]:
		var p:=AXLE+Vector3(.511*s,0,0)
		var line:=_part(node,"HempRope",p)
		lines.append(line)
		var rope:=Geo.new(m)
		rope.cyl("flax",.016,.016,ROPE-.089,Vector3.DOWN*(ROPE-.089),8)
		rope.cyl("beam",.024,.024,.119,Vector3.DOWN*.151,8)
		h.yard.mesh(rope,line,"Hemp",51.)
	striker=_part(node,"Pendulum",AXLE-Vector3.UP*ROPE)
	var staff:=Geo.new(m)
	staff.cyl_between("frame",Vector3.LEFT*.755,Vector3.RIGHT*.755,.111,18)
	staff.cyl_between("beam",Vector3.LEFT*.766,Vector3.LEFT*.703,.112,18)
	staff.cyl_between("bronze",Vector3.RIGHT*.679,Vector3.RIGHT*.733,.115,18)
	for s:float in [-1.,1.]:
		for j in range(-3,4):
			staff.torus("gingham" if j%2 else "flax",.114,.009,Vector3(.511*s+.017*j,0,0),Basis(Vector3.BACK,PI*.5),14,5)
	h.yard.mesh(staff,striker,"OakAndCord",68.)
	h.action("west_temple_bell",node.to_global(Vector3(.326,1.43,Z+.078)),2.657,"轻推木杵，听一声山钟",_strike)
	voice=AudioStreamPlayer3D.new()
	node.add_child(voice)
	voice.position=Vector3(X,1.438,Z)
	voice.bus=&"Hand"
	voice.max_distance=69.
	voice.max_db=-3.5
	voice.volume_db=-5.
	voice.unit_size=3.96
	voice.attenuation_model=AudioStreamPlayer3D.ATTENUATION_LOGARITHMIC
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=24000
	wav.data=FileAccess.get_file_as_bytes("res://assets/west_temple_bell.bin")
	voice.stream=wav

func _rim(a:float,p:Vector2)->Vector3:
	return Vector3(sin(a)*p.x,p.y+.047*cos(a*8.)*(1.-smoothstep(.823,1.011,p.y)),cos(a)*p.x)

func _strike()->String:
	if moving and elapsed<3.36:return "等一等，山谷里的回声还没散。"
	elapsed=0.
	moving=true
	struck=false
	set_process(true)
	return ""

func _process(dt:float)->void:
	if not moving:
		set_process(false)
		return
	elapsed+=dt
	var theta:=.0
	var t:=elapsed-IMPACT
	if elapsed<.394:
		theta=.191*smoothstep(.0,.394,elapsed)
	elif t<0.:
		theta=.191-.28*pow((elapsed-.394)/(IMPACT-.394),1.84)
	else:
		if not struck:
			struck=true
			if not h.acoustics.silent and not h.ambience.muted and not h.ambience.aerial:
				voice.pitch_scale=rng.randf_range(.989,1.011)
				voice.play()
		theta=exp(-1.598*t)*(-.089*cos(5.45*t)+.085*sin(5.45*t))
		bronze.rotation.z=-.019*sin(3.866*t)*exp(-1.119*t)
	if t>4.73:
		theta=.0
		bronze.rotation.z=.0
		moving=false
		set_process(false)
	for cord in lines:cord.rotation.z=theta
	striker.position=AXLE+Vector3(sin(theta),-cos(theta),.0)*ROPE
