extends Node3D
## Original neighbourhood mall on the east side of the elevated line.
## Local +Z looks west to the plaza. Both the arcade and the mezzanine
## are contiguous, walkable spaces, with a single public entrance.
const ORIGIN:=Vector3(395.,0.,231.)
const F:=.061
const L:=4.861
const FONT:=Color("ffedc4")
const CORNER:=Vector2(363.75,207.6)
const LOT:=Vector2(48.,46.8)
var h
var y
var m:Dictionary={}
var rng:=RandomNumberGenerator.new()
var wings:Array[Node3D]=[]
var entrance:StaticBody3D
var doors:=.0
var auto_open:=false
var lamps:Array[OmniLight3D]=[]
var mobile:Node3D
var espresso:Node3D
var brewed:=false
var album:Node3D
var page:=0
var notices:Array[Node3D]=[]
var _later:=.0
var _phase:=.0
var _lighting:=-1.
var _busy:=false
var _arrivals:Array[Node3D]=[]
var _walk_count:=-1

static func install(hub)->void:
	var arc:=new()
	arc.name="CityGallery"
	arc.h=hub
	arc.y=hub.yard
	arc.position=ORIGIN
	arc.rotation.y=-PI*.5
	hub.add_child(arc)
	arc._assemble()

func _assemble()->void:
	rng.seed=586153
	_clear_site()
	_palette()
	var shell:=Geo.new(m)
	var edge:=Geo.new(m)
	_structure(shell,edge)
	_front(shell,edge)
	_piazza(shell,edge)
	y.mesh(shell,self,"PorcelainAndBronze",458.)
	y.mesh(edge,self,"DoorCanopyAndEdging",137.)
	var interior:=Geo.new(m)
	var details:=Geo.new(m)
	_stair(interior,details)
	_gallery(interior,details)
	_cameras(interior,details)
	_bookshop(interior,details)
	_cafe(interior,details)
	y.mesh(interior,self,"Merchants",99.)
	var fine:MeshInstance3D=y.mesh(details,self,"BooksOpticsAndCeramics",46.)
	fine.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The imported display sets have detailed lens, book and stem meshes.
	# Use the GLTF LODs before the object is smaller than a screen pixel.
	for part:MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		if part.mesh and part.mesh.resource_path.begins_with("res://assets/"):
			part.lod_bias=.471
			if part.visibility_range_end<=34.:
				part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.world._record_building(Rect2(381.5,209.5,27.,43.),Color("b28f72"),"栖光里",Color("d2c2a9"))
	h.zone("city_gallery",AABB(Vector3(381.47,-.17,209.5),Vector3(27.05,15.167,43.)))
	var showers=h.world.get_node_or_null("Showers")
	if showers:showers._roof(Rect2(377.22,223.69,4.38,14.62),4.26)
	_refresh_light()

func _clear_site()->void:
	# The baked block is green infill between two roads. Keep both LODs of
	# every existing tree, transplanting them to the rear and side gardens.
	var footprint:=Rect2(CORNER,LOT)
	var habitat=h.world.get_node_or_null("Habitat")
	var botanical=h.world.get_node_or_null("Props/BotanicalDetails")
	var items:Array=h.world.trees_root.get_children()
	if botanical:items.append_array(botanical.get_children())
	for instance in items:
		if not instance is MultiMeshInstance3D or not instance.multimesh:continue
		var batch:MultiMesh=instance.multimesh
		if batch.instance_count==0:continue
		var tree:bool=instance.visibility_range_end in [133.,900.]
		if tree:
			var origin:=batch.get_instance_transform(0).origin
			if absf(origin.x-395.)>106. or absf(origin.z-231.)>101.:continue
		elif instance.name!=&"GroundGrass" and instance.get_parent()!=botanical:continue
		for i in batch.instance_count:
			var pose:=batch.get_instance_transform(i)
			var p:=Vector2(pose.origin.x,pose.origin.z)
			if not footprint.has_point(p):continue
			if tree:
				var edge:=Vector2(p.x,204.7 if p.y<231. else 257.17)
				if absf(p.y-231.)<13.:edge=Vector2(414.712+fposmod(p.x,7.),p.y)
				pose.origin.x=edge.x
				pose.origin.z=edge.y
				if habitat and instance.visibility_range_end==133.:habitat.move_stem(p,edge)
			else:
				pose.origin.x=412.86+fposmod(p.x+sin(p.y)*.88,16.4)
			batch.set_instance_transform(i,pose)
	if habitat and not habitat.coverage.is_empty():
		var mask:PackedByteArray=habitat.coverage
		var base:=Vector2i(((CORNER-habitat.CORNER)*2.).floor())
		for j in ceili(LOT.y*2.)+1:
			var first: int=(base.y+j)*habitat.MAP.x+base.x
			for i in ceili(LOT.x*2.)+1:
				var bit:=first+i
				mask[bit>>3]|=1<<(bit&7)
		habitat.coverage=mask

func _palette()->void:
	m=y.mats.duplicate()
	var stock:Dictionary=y.kitchen.m
	m["grit"]=stock.slab
	m["sand"]=stock.stone
	m["timber"]=stock.bamboo
	m["walnut"]=stock.post
	m["shadow"]=stock.touch
	var mulch:=stock.log.duplicate() as StandardMaterial3D
	mulch.roughness=.957
	mulch.albedo_color=Color("675746")
	mulch.uv1_scale=Vector3.ONE*2.48
	m["mulch"]=mulch
	m["vine"]=y.mats.vine
	m["reed"]=y.mats.reed
	m["olive"]=y.mats.olive
	m["ash"]=stock.ceiling
	m["bond"]=stock.linen
	m["green"]=stock.leaf
	m["radiant"]=y.main_room.m.shanshui
	m["ridge"]=y.main_room.m.panorama
	for row in [["brushed","96836c",.327,.739],["champagne","cba671",.312,.761],["anodised","363b3b",.369,.655],["silver","b3bab8",.278,.712],["enamel","f3e7d3",.34,.0],["espresso","37251b",.301,.0],["ruby","88362c",.532,.0],["bronze","925d38",.452,.692],["black","192327",.493,.15],["leather","945f40",.604,.0],["pages","ebd8ad",.81,.0],["claret","792e30",.691,.0],["saffron","cc7331",.659,.0],["teal","156567",.613,.018],["petrol","22373d",.623,.0],["sky","7999a3",.584,.016],["sage","657658",.735,.0],["graphite","272a28",.881,.0],["rubber","171919",.737,.0],["optical","203654",.09,.571],["opal","fde7bc",.42,.0],["milk","f9f4e9",.454,.0],["loaf","d8a363",.72,.0],["crust","b66f30",.737,.0],["chocolate","533123",.543,.0]]:
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(row[1])
		mat.roughness=row[2]
		mat.metallic=row[3]
		m[row[0]]=mat
	for row in [["china","f8eedf"],["pearl","e2ded4"],["greige","baafa1"],["grey","757a79"]]:
		var stone:=stock.lime.duplicate() as StandardMaterial3D
		stone.albedo_color=Color(row[1])
		stone.normal_scale=.089
		stone.uv1_scale=Vector3.ONE*.176
		stone.roughness=.644
		m[row[0]]=stone
	for row in [["clear","99cbd4",.122],["bronzed","c8c2a4",.254],["rail","93bdc4",.215],["roofglass","6c9ca9",.378]]:
		var pane:=StandardMaterial3D.new()
		pane.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		pane.albedo_color=Color(Color(row[1]),row[2])
		pane.metallic=.124
		pane.roughness=.261 if row[0]=="rail" else .184
		pane.specular_mode=BaseMaterial3D.SPECULAR_SCHLICK_GGX
		pane.cull_mode=BaseMaterial3D.CULL_BACK
		m[row[0]]=pane
	for row in [["opal","ffcb88",1.762],["milk","fff3d5",1.226]]:
		var mat:StandardMaterial3D=m[row[0]]
		mat.emission_enabled=true
		mat.emission=Color(row[1])
		mat.emission_energy_multiplier=row[2]
	var floor_mat:=ShaderMaterial.new()
	floor_mat.shader=preload("res://shaders/city_gallery_floor.gdshader")
	floor_mat.set_shader_parameter("stone",stock.slab.albedo_texture)
	floor_mat.set_shader_parameter("grain",stock.slab.normal_texture)
	m["terrazzo"]=floor_mat
	var art:=y.main_room.m.panorama.duplicate() as ShaderMaterial
	art.set_shader_parameter("shift",2.931)
	m["wash"]=art

func _node(parent:Node3D,pt:Vector3,title:String,turn:=0.)->Node3D:
	var n:=Node3D.new()
	n.name=title
	n.position=pt
	n.rotation.y=turn
	parent.add_child(n)
	return n

func _body(pt:Vector3,size:Vector3,yaw:=.0)->StaticBody3D:
	return y.body(self,pt,size,yaw)

func _label(txt:String,pt:Vector3,sz:float,turn:=.0,tint:=FONT,font:="sans_medium",pitch:=.0,holder:Node3D=null)->Label3D:
	var lb:Label3D=h.world._label(self if not holder else holder,txt,pt,sz,tint,font,turn)
	lb.rotation.x=pitch
	lb.visibility_range_end=clampf(253.*sz,7.,151.)
	lb.visibility_range_end_margin=lb.visibility_range_end*.078
	lb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return lb

func _light(pt:Vector3,range_:float,strength:float,tint:="ffdfb2")->void:
	var lamp:=OmniLight3D.new()
	lamp.position=pt
	lamp.light_color=Color(tint)
	lamp.omni_attenuation=1.113
	lamp.omni_range=range_
	lamp.light_specular=.526
	lamp.light_energy=strength
	lamp.set_meta("base",strength)
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=37.
	lamp.distance_fade_length=14.
	add_child(lamp)
	lamps.append(lamp)

func _refresh_light()->void:
	var time:float=h.main.daylight.hour
	var dusk:=1.-smoothstep(5.72,7.39,time)+smoothstep(17.5,19.3,time)
	if absf(_lighting-dusk)<.018:return
	_lighting=dusk
	for lamp in lamps:
		var base:float=lamp.get_meta("base")
		lamp.light_energy=base*lerpf(.73 if lamp.position.z>13.4 else 1.,1.471,dusk)
	m.opal.emission_energy_multiplier=1.47+dusk*.621
	m.milk.emission_energy_multiplier=1.174+dusk*.447

func _bar(g:Geo,key:String,a:Vector3,b:Vector3,w:float,d:float)->void:
	var axis:=(b-a).normalized()
	var side:=Vector3.UP.cross(axis).normalized()
	if side.length_squared()<.1:side=Vector3.RIGHT
	g.box_m(key,Vector3(w,a.distance_to(b)+.002,d),(a+b)*.5,Basis(side,axis,side.cross(axis)))

func _tile(g:Geo,pt:Vector3,w:float,d:float,surface:="terrazzo")->void:
	g.box(surface,Vector3(w,.167,d),pt-Vector3.UP*.084)
	_body(pt-Vector3.UP*.106,Vector3(w,.212,d))

func _contact(g:Geo,pt:Vector3,w:float,d:float)->void:
	g.card("shadow",pt+Vector3.UP*.005,Vector3.RIGHT,Vector3.FORWARD,w,d)

func _structure(g:Geo,t:Geo)->void:
	_tile(g,Vector3(0,F,0),43.,27.19)
	# Porcelain rainscreen, bronze reveals and a ribbon of office glazing.
	g.box("pearl",Vector3(42.97,14.421,.46),Vector3(0,7.21,-13.333))
	_body(Vector3(0,7.21,-13.333),Vector3(43.,14.421,.461))
	for s:float in [-1.,1.]:
		g.box("china",Vector3(.422,14.424,26.927),Vector3(21.276*s,7.209,0))
		_body(Vector3(21.276*s,7.209,0),Vector3(.432,14.415,26.91))
		g.box("glass_cool",Vector3(.121,7.71,23.941),Vector3(s*21.507,9.489,.202))
		for j in 19:
			g.box("brushed",Vector3(.43,7.91,.087),Vector3(s*21.711,9.562,-11.58+1.306*j))
		g.box("champagne",Vector3(.49,.187,26.921),Vector3(s*21.637,13.391,.017))
		g.box("glass_cool",Vector3(15.34,7.784,.118),Vector3(s*10.286,9.361,-13.612))
		g.box("grey",Vector3(.83,14.826,.793),Vector3(21.093*s,7.414,-13.175))
		# Two shop-lined galleries open onto the triple-height atrium.
		_tile(g,Vector3(s*14.379,L,.0),14.184,26.856)
		g.box("china",Vector3(14.243,.488,26.861),Vector3(s*14.373,L-.409,0))
		g.box("timber",Vector3(14.211,.077,26.785),Vector3(s*14.342,L-.67,0))
		g.box("china",Vector3(14.452,.698,26.917),Vector3(s*14.29,9.416,.0))
		g.box("timber",Vector3(14.241,.079,26.79),Vector3(s*14.298,9.077,0))
		for j in 6:
			var z:=-11.66+j*4.567
			for x:float in [7.687,19.632]:
				var p:=Vector3(s*x,F,z)
				g.cyl("pearl",.217,.262,13.861,p,18)
				_body(p+Vector3.UP*5.195,Vector3(.495,10.397,.495))
				for ht:float in [F,L]:
					t.cyl("brushed",.277,.277,.147,Vector3(p.x,ht,z),18)
					t.cyl("champagne",.272,.272,.034,Vector3(p.x,ht+.176,z),18)
					_contact(t,Vector3(p.x,ht,z),.566,.562)
		for k in 2:
			var level:=L+4.86*k
			# The upper-level shop backs close off the service zone.
			g.box("greige",Vector3(.311,4.33,25.97),Vector3(s*14.162,level+2.151,-.113))
			g.box("timber",Vector3(.081,3.263,25.683),Vector3(s*13.956,level+1.721,-.087))
			g.box("brushed",Vector3(.133,.239,25.824),Vector3(s*13.867,level+.121,-.087))
			g.box("anodised",Vector3(.33,.146,25.824),Vector3(s*13.775,level+3.386,-.087))
			g.box("opal",Vector3(.053,.018,25.807),Vector3(s*13.692,level+3.306,-.087))
			for j in 12:
				t.box("brushed",Vector3(.121,3.574,.076),Vector3(s*13.889,level+1.797,-12.461+2.263*j))
			# Display a continuous ink panorama as three framed panels.
			for j in 3:
				var wall:=Vector3(s*13.787,level+1.856,-8.692+8.413*j)
				g.push_tr(wall,-s*PI*.5)
				g.box("anodised",Vector3(7.691,2.469,.101),Vector3.ZERO)
				g.box("enamel",Vector3(7.613,2.393,.037),Vector3(0.,0.,.061))
				var paper:String=["wash","radiant","ridge"][(j+k+int(s>0))%3]
				g.card(paper,Vector3(0.,0.,.084),Vector3.RIGHT,Vector3.UP,3.598,1.033)
				g.pop()
			if k==0:
				_body(Vector3(s*13.954,level+2.117,-.129),Vector3(.554,4.231,26.259))
				_body(Vector3(14.1*s,level+2.12,13.165),Vector3(14.514,4.242,.16))
			_guard(g,t,Vector3(7.226*s,level,-5.371),Vector3(7.226*s,level,13.125),k==0)
		for j in 12:
			var x:=8.374+j*.961
			for ht:float in [L-.702,9.025]:
				t.box("walnut",Vector3(.098,.104,25.918),Vector3(s*x,ht,-.254))
				if j%3==1:t.box("opal",Vector3(.058,.011,25.832),Vector3(s*x,ht-.054,-.29))
		for ht:float in [L-.584,9.14]:
			g.box("opal",Vector3(.079,.081,26.812),Vector3(7.155*s,ht,.016))
			g.box("champagne",Vector3(.139,.107,26.812),Vector3(7.211*s,ht+.114,.016))
		_light(Vector3(s*12.52,3.366,6.294),8.7,1.887)
		_light(Vector3(s*12.36,3.382,-5.633),8.1,1.69)
		_light(Vector3(s*10.57,8.32,1.34),9.8,1.534)
	_tile(g,Vector3(0,L,-9.421),14.652,7.817)
	g.box("china",Vector3(14.674,.496,7.811),Vector3(0,L-.409,-9.421))
	g.box("timber",Vector3(14.608,.054,7.789),Vector3(0,L-.679,-9.421))
	g.box("china",Vector3(14.691,.698,7.881),Vector3(0,9.416,-9.422))
	_guard(g,t,Vector3(-3.63,L,-5.601),Vector3(7.213,L,-5.601))
	_guard(g,t,Vector3(-7.183,L,-5.601),Vector3(-6.634,L,-5.601))
	_guard(g,t,Vector3(-7.183,9.76,-5.601),Vector3(7.213,9.76,-5.601),false)
	for ht:float in [L-.576,9.159]:
		g.box("opal",Vector3(14.645,.067,.059),Vector3(0,ht,-5.493))
		g.box("champagne",Vector3(14.623,.118,.092),Vector3(0,ht+.13,-5.486))
	# Clear skylight over the central opening. Exposed bows are
	# paired with slender tension rods and a warm, recessed cove.
	for s:float in [-1.,1.]:
		g.box("pearl",Vector3(14.57,.516,27.212),Vector3(14.26*s,14.124,.0))
		g.box("china",Vector3(.272,.531,27.371),Vector3(21.42*s,14.537,0))
		g.box("opal",Vector3(.124,.099,26.934),Vector3(s*6.917,13.958,.0))
	g.box("roofglass",Vector3(14.137,.042,27.19),Vector3(0,14.395,.0))
	for j in 12:
		var z:=-13.229+2.411*j
		g.box("pearl",Vector3(14.587,.249,.153),Vector3(0,14.218,z))
		for s:float in [-1.,1.]:
			_bar(t,"brushed",Vector3(s*7.16,13.991,z),Vector3(0.,13.181,z),.066,.076)
		t.cyl_between("silver",Vector3(0,13.186,z),Vector3(0,14.117,z),.027,8)
	for x in range(-6,7,2):
		g.box("anodised",Vector3(.061,.121,27.036),Vector3(x,14.337,0))
	g.box("greige",Vector3(43.129,.585,.47),Vector3(0,14.613,-13.381))
	_light(Vector3(0,5.493,6.091),10.56,1.503,"fff3d5")
	_light(Vector3(0,3.376,-8.691),8.01,1.878)
	_light(Vector3(0,8.316,-8.467),7.87,1.576)

func _front(g:Geo,t:Geo)->void:
	for s:float in [-1.,1.]:
		# Projecting white ledges at different depths, with open bronze fins
		# in front of the high display windows. Warm light behind the edge.
		var x:=s*14.089
		var forward:=.0 if s<0 else .633
		for k in 2:
			var sill:=L+4.86*k
			var z:=13.307+forward-k*.477
			g.box("glass_warm",Vector3(14.703,4.198,.23),Vector3(x,sill+2.072,z))
			# Recessed end walls with a wash of light over turned slats.
			g.box("petrol" if s<0 else "claret",Vector3(6.957,3.979,.105),Vector3(s*10.421,sill+2.051,12.649-.476*k))
			for i in 19:
				t.box("brushed",Vector3(.063,3.583,.118),Vector3(s*(7.428+i*.331),sill+2.029,12.551-.476*k),s*.439)
			g.box("opal",Vector3(6.591,.042,.051),Vector3(s*10.421,sill+3.826,12.508-.476*k))
			if k==0:
				g.box("timber",Vector3(4.339,.953,.082),Vector3(s*10.421,sill+2.079,12.437))
				_label("光 影   /   镜 头" if s<0 else "纸 上   /   山 河",Vector3(s*10.421,sill+2.079,12.374),.331,PI,FONT,"serif_bold")
				_body(Vector3(s*10.421,sill+1.975,12.639),Vector3(6.957,3.951,.408))
			g.box("pearl",Vector3(14.994,.82,1.74),Vector3(x,sill-.173,z+.164))
			g.box("brushed",Vector3(15.04,.137,1.788),Vector3(x,sill-.564,z+.186))
			g.box("opal",Vector3(14.968,.072,.082),Vector3(x,sill-.424,z+1.041))
			for j in 23:
				var u:=j/22.
				var depth:=.337+.459*(.5+.5*sin(u*5.369+1.12*k+s))
				var xx:=s*(6.972+u*14.149)
				g.box("champagne" if j%4==0 else "brushed",Vector3(.099,4.023,depth),Vector3(xx,sill+2.191,z+.133+depth*.5),s*(.334+.212*sin(PI*u)))
			g.box("china",Vector3(.219,4.896,1.823),Vector3(s*21.467,sill+1.865,z+.137))
			g.box("pearl",Vector3(.277,4.879,1.669),Vector3(s*6.807,sill+1.857,z+.171))
		g.box("china",Vector3(14.988,1.094,1.902),Vector3(x,14.365,13.064+forward))
		g.box("champagne",Vector3(15.018,.118,1.951),Vector3(x,14.816,13.086+forward))
		# The vestibule has sidelights on both sides of the moving leaves.
		g.box("clear",Vector3(4.017,3.493,.04),Vector3(s*4.741,1.824,13.517))
		for xx:float in [2.769,4.741,6.729]:
			g.box("anodised",Vector3(.067,4.121,.132),Vector3(s*xx,2.066,13.52))
		for j in 13:
			t.cyl_between("milk",Vector3(s*(2.986+j*.287),1.178,13.487),Vector3(s*(2.986+j*.287),1.178,13.551),.021,7)
		_leaf(s)
		# Two shop windows backed by genuine displays rather than decals.
		g.box("clear",Vector3(14.501,3.626,.03),Vector3(x,1.863,13.4))
		_body(Vector3(x,2.134,13.392),Vector3(14.576,4.209,.125))
		g.box("anodised",Vector3(14.482,.146,.224),Vector3(x,.127,13.416))
		g.box("petrol" if s<0. else "ruby",Vector3(14.608,.731,.657),Vector3(x,3.941,13.542))
		g.box("opal",Vector3(14.601,.044,.078),Vector3(x,3.613,13.891))
		for j in 8:
			var u:=s*(6.814+j*2.078)
			g.box("brushed",Vector3(.076,3.674,.198),Vector3(u,1.892,13.414))
			t.box("champagne",Vector3(.026,3.678,.024),Vector3(u,1.892,13.525))
		_label("取景社    /    光 学 · 影 像" if s<0 else "山外书局    /    BOOKS",Vector3(x,3.953,13.896),.286,.0,FONT,"sans_bold")
		# Folded triangular glazing around the tall portal.
		for j in 4:
			var a:=Vector3(s*6.675,4.247+j*2.488,13.462)
			var b:=a+Vector3.UP*2.488
			var c:=Vector3(0.,b.y,14.965)
			var d:=Vector3(0.,a.y,14.965)
			var centre:=(a+b+c+d)*.25
			var turn:=atan2(a.z-d.z,d.x-a.x)
			g.box("rail",Vector3(a.distance_to(d),2.455,.031),centre,turn)
			_bar(g,"brushed",a,d,.134,.081)
			_bar(g,"anodised",b,d,.095,.132)
			t.cyl_between("champagne",a,c,.026,8)
			for k in range(1,4):
				var u:=k*.25
				_bar(t,"brushed",a.lerp(d,u),b.lerp(c,u),.046,.066)
			if j==3:_bar(g,"champagne",b,c,.147,.129)
		g.box("china",Vector3(.374,10.522,.493),Vector3(6.735*s,9.393,13.564))
		g.box("opal",Vector3(.088,10.132,.094),Vector3(6.68*s,9.443,13.858))
		_body(Vector3(s*4.723,1.852,13.498),Vector3(3.943,3.581,.105))
		for j in 2:
			var hang:=s*(5.113+j*1.353)
			t.cyl_between("silver",Vector3(hang,6.711,13.811-j*.267),Vector3(hang,4.172,17.671),.035,9)
	g.box("anodised",Vector3(.121,10.212,.142),Vector3(0,9.224,14.968))
	g.box("anodised",Vector3(13.56,.646,.369),Vector3(0,3.839,13.491))
	g.box("opal",Vector3(13.546,.038,.049),Vector3(0,3.557,13.705))
	_label("西 门    01      /      WELCOME",Vector3(0,3.816,13.695),.177)
	# Backlit marquee and glass-and-timber awning. The two centre thirds
	# stay translucent to give a clear view from the upper gallery.
	g.box("petrol",Vector3(8.93,2.599,.276),Vector3(0.,6.368,15.159))
	g.box("brushed",Vector3(9.027,2.693,.223),Vector3(0.,6.368,15.083))
	_label("栖  光  里",Vector3(0,6.737,15.319),.938,.0,FONT,"serif_bold")
	_label("Q I G U A N G    G A L L E R I A",Vector3(0,5.673,15.319),.236)
	for sign_:float in [-1.,1.]:
		g.box("champagne",Vector3(8.922,.046,.066),Vector3(0.,6.368+1.228*sign_,15.316))
		g.box("champagne",Vector3(.042,2.474,.066),Vector3(sign_*4.399,6.368,15.316))
		for j in 5:
			var p:=Vector3(sign_*(3.876-.17*j),6.382,15.322)
			t.box("opal",Vector3(.061,1.071-j*.093,.04),p,0.,0.,-.338*sign_)
		for dy:float in [-1.,1.]:
			g.box("brushed",Vector3(.092,.135,1.757),Vector3(sign_*3.291,6.388+.948*dy,14.119))
	# Reverse of the entrance beacon seen from the gallery.
	g.box("brushed",Vector3(8.944,2.522,.179),Vector3(0,6.404,13.213))
	g.box("petrol",Vector3(8.821,2.429,.091),Vector3(0,6.404,13.102))
	_label("西 门    ·    中 关 村",Vector3(0,6.683,13.029),.473,PI,FONT,"serif_bold")
	_label("01    /    WEST EXIT    /    1F",Vector3(0,5.883,13.029),.204,PI)
	g.box("roofglass",Vector3(14.628,.044,4.403),Vector3(0,4.201,15.599))
	g.box("brushed",Vector3(14.801,.264,.313),Vector3(0,4.116,17.703))
	g.box("opal",Vector3(14.484,.049,.059),Vector3(0,4.063,17.865))
	for j in range(-7,8):
		g.box("timber",Vector3(.114,.254,4.374),Vector3(j*1.038,4.066,15.548))
		t.box("opal",Vector3(.063,.027,1.396),Vector3(j*1.038,3.937,16.497))
	_light(Vector3(0.,3.421,15.238),6.83,1.341)
	entrance=_body(Vector3(.0,1.805,13.518),Vector3(5.61,3.601,.103))
	_tile(g,Vector3(0,F,21.283),43.302,15.328,"grit")
	# One hidden slope bridges the 6 cm kerb to the ordinary pavement.
	var curb:=_body(Vector3(.0,-.078,29.492),Vector3(43.311,.219,1.183))
	curb.rotation.x=.053
	g.box("grit",Vector3(43.261,.091,1.249),Vector3(.0,-.016,29.51),.0,.053)
	t.box("graphite",Vector3(5.774,.017,1.376),Vector3(0,F+.009,12.677))
	for j in 18:
		t.box("anodised",Vector3(5.748,.008,.021),Vector3(0,F+.019,12.041+.074*j))

func _leaf(s:float)->void:
	var door:=_node(self,Vector3(s*1.374,0,13.663),"SlidingGlass")
	wings.append(door)
	var g:=Geo.new(m)
	g.box("clear",Vector3(2.736,3.421,.036),Vector3(0.,1.801,.0))
	for z:float in [-1.,1.]:
		g.box("brushed",Vector3(.047,3.447,.089),Vector3(1.338*z,1.802,.0))
		g.box("brushed",Vector3(2.728,.092,.094),Vector3(.0,1.802+1.684*z,.0))
	g.box("enamel",Vector3(2.688,.034,.049),Vector3(0,1.166,0))
	g.box("petrol",Vector3(1.103,.271,.051),Vector3(.0,1.38,.0))
	for sign_:float in [-1.,1.]:
		_label("自动门  ›  ›" if s*sign_>0 else "‹  ‹  自动门",Vector3(0,1.38,.033*sign_),.093,0. if sign_>0 else PI,FONT,"sans_medium",.0,door)
	y.mesh(g,door,"LowIronGlass",87.)

func _piazza(g:Geo,t:Geo)->void:
	for s:float in [-1.,1.]:
		for j in 2:
			var p:=Vector3(s*(10.563+j*7.739),F,23.214)
			g.box("sand",Vector3(4.811,.508,2.134),p+Vector3.UP*.249)
			g.box("pearl",Vector3(4.949,.109,2.242),p+Vector3.UP*.523)
			g.box("mulch",Vector3(4.645,.054,1.983),p+Vector3.UP*.564)
			_body(p+Vector3.UP*.282,Vector3(4.899,.573,2.22))
			_groundcover(t,p+Vector3.UP*.591,j)
			for k in 7:
				var q:=p+Vector3((k-3)*.636,.548,.192*sin(k*.932+j*1.716))
				if k%3:
					y.model(self,"shrub_03",q,.883+.131*cos(k*3.172),k*1.819,(k+j)%4,39.)
				else:
					y.model(self,"detail/fern_02",q,.547+.093*cos(k*1.817),k*1.819,k%4,36.)
			for k in 6:
				var q:=p+Vector3((k-2.5)*.736,.578,.658+.137*cos(j+k*1.623))
				y.model(self,"furniture/flower_gazania",q,.371+.053*sin(k),k*1.647,(j*3+k)%8,27.)
			for k in 4:
				g.box("timber",Vector3(4.342,.074,.102),p+Vector3(0.,.425,1.19+k*.112))
			for edge:float in [-1.,1.]:
				g.box("anodised",Vector3(.103,.379,.429),p+Vector3(edge*1.731,.198,1.337))
			_body(p+Vector3(0,.236,1.331),Vector3(4.319,.472,.443))
			t.box("opal",Vector3(4.716,.027,.081),p+Vector3(.0,.437,-1.079))
			_contact(t,p,3.263,1.726)
			if j==0:h.action("gallery_piazza_"+("a" if s<0 else "b"),to_global(p+Vector3(0,.787,1.339)),1.744,"坐在花台旁看列车",_seat.bind(p+Vector3(0,1.337,1.36),Vector3(2.,7.769,48.72)))
		for i in 8:
			var p:=Vector3(s*(4.216+2.301*i),F,28.41)
			g.cyl("brushed",.078,.08,.679,p,12)
			t.cyl("opal",.082,.082,.059,p+Vector3.UP*.568,12)
			t.cyl("anodised",.089,.114,.068,p,12)
			_body(p+Vector3.UP*.351,Vector3(.148,.704,.148))
		for i in 8:
			t.box("grey",Vector3(.045,.013,15.249),Vector3(s*(3.483+2.548*i),F,21.264))
		for i in 7:
			t.box("grey",Vector3(21.638,.014,.035),Vector3(s*10.826,F,14.838+2.145*i))
		_light(Vector3(s*10.92,2.923,14.608),6.265,1.147)
	# Wayfinding pylons frame the axial entrance, never blocking it.
	for s:float in [-1.,1.]:
		var p:=Vector3(5.389*s,F,18.624)
		g.box("brushed",Vector3(.883,2.514,.148),p+Vector3.UP*1.257)
		g.box("petrol",Vector3(.821,2.41,.056),p+Vector3(0.,1.269,.076))
		t.box("opal",Vector3(.651,.025,.051),p+Vector3(0.,1.654,.099))
		_label("栖光里",p+Vector3(0.,2.046,.111),.153)
		_label("2F  影展 · 阅读",p+Vector3(.0,1.373,.111),.073)
		_label("1F  选物 · 咖啡",p+Vector3(.0,1.179,.111),.073)
		_label("西 门    /    01",p+Vector3(.0,.496,.111),.084)
		_body(p+Vector3.UP*1.24,Vector3(.849,2.48,.172))

func _groundcover(g:Geo,base:Vector3,which:int)->void:
	# Bent leaves in interlocking clumps cover the foreground of each bed.
	var r:=RandomNumberGenerator.new()
	r.seed=444+which+int(base.x*10.)
	for i in 91:
		var root:=base+Vector3(r.randf_range(-2.196,2.196),.002,r.randf_range(-.835,.835))
		var height:=r.randf_range(.093,.244)
		for k in 7:
			var a:=k*2.399+root.x
			var normal:=Vector3(cos(a),0.,sin(a))
			var lateral:=Vector3(-sin(a),0.,cos(a))*r.randf_range(.007,.034)
			var tip:=root+normal*r.randf_range(.059,.223)+Vector3.UP*height*r.randf_range(.42,1.)
			var knee:=root.lerp(tip,.43)+Vector3.UP*.078
			var key:String=["reed","vine","olive","vine"][(k+i)%4]
			g.quad(key,root,knee-lateral,tip,knee+lateral)
			g.quad(key,root,knee+lateral,tip,knee-lateral)

func _guard(g:Geo,t:Geo,a:Vector3,b:Vector3,collision:=true)->void:
	var delta:=b-a
	var span:=Vector2(delta.x,delta.z).length()
	var pieces:=ceili(span/1.647)
	var yaw:=atan2(delta.x,delta.z)
	var pitch:=-atan2(delta.y,span)
	_bar(g,"walnut",a+Vector3.UP*1.126,b+Vector3.UP*1.126,.092,.083)
	_bar(g,"champagne",a+Vector3.UP*1.069,b+Vector3.UP*1.069,.061,.029)
	_bar(g,"anodised",a+Vector3.UP*.057,b+Vector3.UP*.057,.103,.129)
	for j in pieces+1:
		var p:=a+delta*float(j)/pieces
		g.box("brushed",Vector3(.048,1.1,.048),p+Vector3.UP*.544)
		t.cyl("silver",.046,.059,.068,p+Vector3.UP*.102,10)
		if j==pieces:continue
		var mid:=p+delta*.5/pieces+Vector3.UP*.567
		g.box("rail",Vector3(.023,.968*cos(pitch),delta.length()/pieces-.033),mid,yaw,pitch)
	if collision:
		var guard:=_body((a+b)*.5+Vector3.UP*.537,Vector3(.123,1.167,delta.length()+.031),yaw)
		guard.rotation.x=pitch

func _stair(g:Geo,t:Geo)->void:
	# 28 broad treads over a single continuous walkable collider.
	var span:=9.817
	var rise:=L-F
	var left:=-5.123
	var z:=-5.512
	var p:=Vector3(left,F,z)
	var pitch:=atan2(rise,span)
	var run:=Vector2(span,rise).length()
	var mid:=p+Vector3(0,rise*.5,span*.5)
	var ramp:=_body(mid-Vector3.UP.rotated(Vector3.RIGHT,pitch)*.102,Vector3(2.94,.277,run+.046))
	ramp.rotation.x=pitch
	g.box("greige",Vector3(2.916,.34,run),mid-Vector3.UP*.231,.0,pitch)
	for j in 28:
		var pos:=p+Vector3(0,rise*(1.-(j+.35)/28.),span*((j+.5)/28.))
		g.box("china",Vector3(2.915,.203,.343),pos-Vector3.UP*.103)
		t.box("brushed",Vector3(2.919,.031,.038),pos+Vector3(0,-.012,.163))
		t.box("opal",Vector3(2.817,.023,.024),pos+Vector3(0,-.061,.169))
	for s:float in [-1.,1.]:
		var x:=left+s*1.429
		_guard(g,t,Vector3(x,L,z),Vector3(x,F,z+span))
		g.box("champagne",Vector3(.11,.316,run),mid+Vector3(s*1.429,-.19,0),0.,pitch)
	# The space with low clearance under the stair is a planted bed.
	var bed:=p+Vector3(0,.0,6.355)
	g.box("greige",Vector3(2.823,.303,2.426),bed+Vector3.UP*.157)
	g.box("mulch",Vector3(2.674,.032,2.311),bed+Vector3.UP*.319)
	_body(bed+Vector3.UP*.372,Vector3(2.839,.744,2.465))
	for i in 13:
		var u:=i/12.
		y.model(self,"detail/fern_02",bed+Vector3(.857*sin(i*7.438),.292,1.818*u-.931),.237+.433*(1.-u),i*2.417,i%4,32.)
	var guide:=Vector3(-6.938,1.431,4.395)
	g.box("brushed",Vector3(.081,1.573,.095),guide-Vector3.UP*.615)
	g.box("petrol",Vector3(.823,.964,.159),guide)
	_label("2F   ↑",guide+Vector3(0,.19,.086),.213)
	_label("山水影廊",guide+Vector3(0,-.161,.086),.119)
	_body(guide-Vector3.UP*.443,Vector3(.761,1.862,.158))

func _gallery(g:Geo,t:Geo)->void:
	# One softly turning suspension of folded brass leaves. The steel
	# rigging sits under the fixed skylight, above both circulation routes.
	mobile=_node(self,Vector3(1.261,13.428,2.297),"DriftingLeaves")
	var art:=Geo.new(m)
	art.torus("brushed",2.43,.055,Vector3.ZERO,Basis.IDENTITY,54,6)
	for i in 8:
		var a:=TAU*i/8.
		art.cyl_between("brushed",Vector3(.0,.0,.0),Vector3(sin(a)*2.413,0,cos(a)*2.413),.021,6)
	art.cyl("brushed",.157,.143,.926,Vector3(0,-.086,.0),16)
	for j in 51:
		var u:=(j+.271)/51.
		var a:=u*TAU*2.346
		var r:=1.344+1.063*(.5+.5*sin(a*.684))
		var anchor:=Vector3(sin(a)*r,.0,cos(a)*r)
		var p:=anchor-Vector3.UP*(1.432+8.126*u)
		art.cyl_between("brushed",anchor,p,.004,5)
		art.push_tr(p,a+.153,.781+.433*sin(a),.649*sin(1.339*a))
		# Fold a scalloped fan of brass into a ginkgo leaf, with a short
		# stem and a pair of gently parted lobes at the tip.
		var key:="opal" if j%4==0 else "champagne"
		var base:=Vector3(0.,.013,.137)
		art.cyl_between("champagne",Vector3.ZERO,base,.009,7)
		var prev:=base
		for i in 25:
			var theta:=(i-12)*.103
			var reach:=(.383+.061*cos(a))*(1.-.217*exp(-theta*theta*65.)+.029*sin(23.*theta+a))
			var tip:=base+Vector3(sin(theta)*reach,.041*sin(theta*2.)+.055*theta*theta+.019*cos(31.*theta),cos(theta)*reach)
			if i>0:
				art.tri(key,base,tip,prev)
				art.tri(key,base,prev,tip)
			if i%4==0:art.cyl_between("brushed",base,tip,.004,5)
			prev=tip
		art.pop()
	var leaves:MeshInstance3D=y.mesh(art,mobile,"HangingInstallation",66.)
	leaves.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for j in 3:
		var x:=(j-1)*4.091
		g.box("greige",Vector3(3.918,3.956,.19),Vector3(x,L+2.056,-12.341))
		g.box("anodised",Vector3(3.284,2.097,.072),Vector3(x,L+2.126,-12.2))
		g.box("enamel",Vector3(3.211,2.021,.021),Vector3(x,L+2.126,-12.159))
		var key:String=["radiant","wash","ridge"][j]
		g.card(key,Vector3(x,L+2.126,-12.143),Vector3.RIGHT,Vector3.UP,1.521,.928)
		var title:String=["春山微雨","岭上流云","远岫入暮"][j]
		_label("0%d      /      "%[j+1]+title,Vector3(x,L+.843,-12.227),.089,0.,Color("594c40"))
		for dx:float in [-1.17,1.17]:
			var pt:=Vector3(x+dx,8.792,-11.379)
			t.cyl_between("black",pt,pt+Vector3(0,-.239,-.134),.078,11)
			t.cyl_between("milk",pt+Vector3(0,-.239,-.134),pt+Vector3(0,-.251,-.14),.067,11)
		h.action("gallery_art"+str(j),to_global(Vector3(x,L+1.694,-12.111)),2.938,"近看《"+title+"》",_seat.bind(Vector3(x,L+1.928,-9.983),Vector3(x,L+2.112,-12.16)))
	_body(Vector3(0,L+2.047,-12.366),Vector3(12.157,4.111,.352))
	g.box("walnut",Vector3(14.487,.091,.064),Vector3(0,8.83,-11.39))
	g.box("petrol",Vector3(14.18,2.961,.248),Vector3(0,11.919,-12.35))
	_label("山 水 之 间",Vector3(.0,12.266,-12.191),.792,0.,FONT,"serif_bold")
	_label("春   ·   夏   ·   秋     /     水 墨 季",Vector3(.0,11.082,-12.191),.251)
	for s:float in [-1.,1.]:
		for j in 4:
			var z:=10.754-j*4.289
			var p:=Vector3(10.949*s,L,z)
			if j%2==0:
				_greenery(g,p,1.09+.184*j)
			else:
				_sofa(g,t,p)
				var goal:=Vector3(1.21,L+.769,z-.713) if s>0. else Vector3(.61,L+.891,z+.841)
				h.action("gallery_sofa_"+str(j)+("w" if s<0 else "e"),to_global(p+Vector3.UP*.779),2.04,"坐看中庭装置",_seat.bind(p+Vector3(-s*.176,1.339,.0),goal))
		for j in 7:
			var p:=Vector3(10.11*s,9.761,10.815-j*3.162)
			if j%2==0:_greenery(g,p,.876)
			else:_planter(g,p,.719)
		var ring:=Vector3(s*10.421,8.217,-2.217)
		t.torus("champagne",1.478,.077,ring,Basis.IDENTITY,38,7)
		t.torus("milk",1.478,.054,ring-Vector3.UP*.061,Basis.IDENTITY,38,6)
		for i in 3:
			var p:=ring+Vector3(cos(i*2.094)*1.472,0,sin(i*2.094)*1.472)
			t.cyl("anodised",.009,.009,.877,p,6)

func _greenery(g:Geo,p:Vector3,sz:float)->void:
	y.model(self,"furniture/potted_plant_04",p,sz*1.518,rng.randf_range(-PI,PI),-1,64.)
	_body(p+Vector3.UP*.479,Vector3(.581,.941,.581))
	_contact(g,p,.581,.581)

func _planter(g:Geo,p:Vector3,sz:float)->void:
	g.cyl("enamel",.418,.328,.523,p,18)
	g.cyl("mulch",.385,.385,.025,p+Vector3.UP*.51,14)
	y.model(self,"detail/fern_02",p+Vector3.UP*.479,sz*.841,.271,0,46.)

func _sofa(g:Geo,t:Geo,p:Vector3)->void:
	g.box("walnut",Vector3(1.011,.144,2.518),p+Vector3.UP*.147)
	for j in 3:
		var q:=p+Vector3(.0,.336,(j-1)*.829)
		g.box("leather",Vector3(1.143,.268,.818),q)
		for side:float in [-1.,1.]:
			t.cyl_between("bronze",q+Vector3(.547*side,.108,-.363),q+Vector3(.547*side,.108,.363),.021,8)
	for sign_:float in [-1.,1.]:
		g.box("leather",Vector3(1.107,.306,.147),p+Vector3(0,.491,1.217*sign_))
	_body(p+Vector3.UP*.243,Vector3(1.111,.487,2.581))
	_contact(t,p,.97,1.929)

func _seat(eye:Vector3,aim:Vector3)->void:
	if not h.seated:h.sit(to_global(eye),to_global(aim))

func _cabinet(g:Geo,t:Geo,pt:Vector3,width:float,depth:float,ht:float,clear:=false)->void:
	var base:=ht-.337 if clear else ht
	g.box("anodised",Vector3(width-.146,.109,depth-.119),pt+Vector3.UP*.064)
	g.box("timber",Vector3(width-.027,base-.102,depth-.018),pt+Vector3.UP*(base*.5+.039))
	g.box("pearl",Vector3(width,.052,depth),pt+Vector3.UP*(base-.026))
	for j in ceili(width/.66):
		var x:=.5*width-(j+.5)*width/ceili(width/.66)
		t.box("walnut",Vector3(.009,base-.177,depth+.008),pt+Vector3(x,base*.5+.023,.0))
	if clear:
		for s:float in [-1.,1.]:
			t.box("clear",Vector3(width,.344,.018),pt+Vector3(0,base+.172,s*depth*.49))
			t.box("opal",Vector3(width-.053,.016,.022),pt+Vector3(.0,base+.303,s*(depth*.5-.048)))
			t.box("brushed",Vector3(width,.047,.044),pt+Vector3(0,ht-.036,s*depth*.497))
			for sign_:float in [-1.,1.]:
				t.box("brushed",Vector3(.029,.34,.029),pt+Vector3(sign_*(width*.5-.019),base+.167,s*(depth*.5-.017)))
		t.box("clear",Vector3(width,.026,depth),pt+Vector3.UP*(ht-.013))
	_contact(t,pt,width*.693,depth*.923)
	_body(pt+Vector3.UP*(ht*.5),Vector3(width,ht,depth))

func _register(g:Geo,t:Geo,p:Vector3)->void:
	t.box("anodised",Vector3(.274,.021,.192),p+Vector3.UP*.013)
	t.cyl("silver",.023,.027,.207,p+Vector3.UP*.023,10)
	t.box("black",Vector3(.443,.262,.034),p+Vector3.UP*.266,.0,-.186)
	g.box("petrol",Vector3(.422,.241,.037),p+Vector3.UP*.266,.0,-.186)
	_label("栖 光 里",p+Vector3(.0,.262,.027),.038,.0,FONT,"sans_medium",-.186)
	t.box("graphite",Vector3(.311,.027,.135),p+Vector3(.0,.019,-.211))

func _pedestal(g:Geo,t:Geo,p:Vector3,r:float,ht:float)->void:
	g.cyl("brushed",r*.96,r*.96,.088,p,24)
	g.cyl("china",r,r,ht-.087,p+Vector3.UP*.086,24)
	t.torus("champagne",r*.997,.013,p+Vector3.UP*(ht-.027),Basis.IDENTITY,24,5)
	_body(p+Vector3.UP*ht*.5,Vector3(r*1.72,ht,r*1.72))
	_contact(t,p,r*1.43,r*1.43)

func _shop_sign(g:Geo,pt:Vector3,title:String,sub:String,key:String)->void:
	g.box(key,Vector3(5.298,1.011,.121),pt)
	g.box("opal",Vector3(5.249,.034,.129),pt-Vector3.UP*.461)
	_label(title,pt+Vector3(0,.132,.074),.312,0.,FONT,"sans_bold")
	_label(sub,pt+Vector3(0,-.232,.074),.105)

func _cameras(g:Geo,t:Geo)->void:
	var front:=Vector3(-14.019,F,3.131)
	_cabinet(g,t,front,5.034,.956,1.079,true)
	_register(g,t,front+Vector3(-1.997,1.079,.0))
	for j in 7:
		var p:=front+Vector3(-1.975+j*.66,.751,.003)
		if j%2==0:
			y.model(self,"furniture/Camera_01",p,.173,.106*sin(j),-1,27.)
		else:
			_objective(t,p,.079,.211)
		_contact(t,p,.218,.146)
		t.box("enamel",Vector3(.137,.016,.081),p+Vector3(.0,.014,.221),0.,-.197)
	var trial:=front+Vector3(.796,1.08,.113)
	y.model(self,"furniture/Camera_01",trial,.184,-.092,-1,46.)
	_contact(t,trial,.242,.167)
	_label("试镜",trial+Vector3(.0,-.033,.371),.044)
	h.action("gallery_trial",to_global(trial+Vector3.UP*.174),2.38,"试用相机  ·  取景拍照",_trial)
	_shop_sign(g,Vector3(-14.1,3.424,-2.096),"取 景 社","CAMERA   /   DARKROOM","petrol")
	g.box("greige",Vector3(10.211,4.119,.39),Vector3(-14.282,2.076,-2.421))
	_body(Vector3(-14.282,2.073,-2.421),Vector3(10.199,4.153,.482))
	for side:float in [-1.,1.]:
		var p:=Vector3(-14.117+side*3.812,F,-1.93)
		_shelving(g,t,p,1.921,3.371,5)
		for j in 5:
			for i in 4:
				var q:=p+Vector3((i-1.5)*.408,.159+j*.642,.0)
				if j%2==0:
					t.box("petrol" if (i+j)%3 else "enamel",Vector3(.328,.31,.289),q+Vector3.UP*.155)
					t.box("bronze",Vector3(.323,.026,.011),q+Vector3(0,.073,.146))
					t.cyl_between("champagne",q+Vector3(.0,.171,.143),q+Vector3(.0,.171,.153),.043,10)
				else:
					_objective(t,q,.081+.011*(i%3),.203+.091*((i+j)%3))
	# Aperture emblem and a wall-mounted film enlargement.
	var art:=Vector3(-14.087,1.913,-2.2)
	g.box("black",Vector3(4.922,2.007,.078),art)
	t.card("wash",art+Vector3.BACK*.043,Vector3.RIGHT,Vector3.UP,2.346,.894)
	t.torus("milk",.449,.017,art+Vector3.BACK*.067,Basis(Vector3.RIGHT,PI*.5),34,6)
	for j in 6:
		var a:=j*PI/3.
		t.cyl_between("milk",art+Vector3(cos(a)*.451,sin(a)*.451,.069),art+Vector3(cos(a+1.18)*.21,sin(a+1.18)*.21,.069),.011,6)
	# Window installation, an analogue movie camera and a 35 mm exhibit.
	for j in 5:
		var x:=-18.727+2.262*j
		var ht:=.419+.241*((j+1)%3)
		var p:=Vector3(x,F,11.844+.351*sin(j*1.836))
		_pedestal(g,t,p,.65,ht)
		var top:=p+Vector3.UP*ht
		if j%2==0:y.model(self,"furniture/filmstrip_projector_8mm",top,.754,-.679+.221*j,-1,47.)
		else:
			y.model(self,"furniture/Camera_01",top,.412,.216*j,-1,52.)
			_objective(t,top+Vector3(-.343,0,.234),.091,.216)
		_contact(t,top,.606,.497)
		g.cyl("brushed",.012,.012,.453,Vector3(x,3.464,11.914),7)
		t.cyl("black",.079,.076,.221,Vector3(x,3.265,11.914),12)
		t.cyl("milk",.058,.059,.017,Vector3(x,3.254,11.914),12)
	_light(Vector3(-13.644,2.747,11.724),5.923,1.752,"ffdbac")
	_exhibit(g,t,Vector3(-14.701,F,-8.472),"radiant","静 物","光与影的练习")
	_exhibit(g,t,Vector3(-10.41,F,-8.472),"wash","留 白","云的底片")
	_greenery(t,Vector3(-18.926,F,-9.277),1.472)

func _trial()->void:
	if h.lens:h.lens.open(35.)

func _objective(g:Geo,p:Vector3,r:float,ht:float)->void:
	g.cyl("rubber",r,r*.853,ht,p,16)
	for j in 5:
		g.cyl("anodised",r*1.026,r*1.026,.009,p+Vector3.UP*(ht*(.28+.117*j)),16)
	g.cyl("ruby",r*1.03,r*1.03,.008,p+Vector3.UP*(ht*.823),16)
	g.cyl("optical",r*.843,r*.843,.008,p+Vector3.UP*ht,18)
	g.torus("anodised",r*.94,.008,p+Vector3.UP*ht,Basis.IDENTITY,18,5)

func _exhibit(g:Geo,t:Geo,p:Vector3,key:String,title:String,caption:String)->void:
	g.box("walnut",Vector3(3.886,3.988,.187),p+Vector3.UP*1.994)
	g.box("enamel",Vector3(3.606,3.684,.063),p+Vector3(0.,2.,.124))
	g.card(key,p+Vector3(0.,2.37,.167),Vector3.RIGHT,Vector3.UP,1.686,1.267)
	_label(title,p+Vector3(0,.844,.173),.211,0.,Color("2d3532"),"serif_bold")
	_label(caption,p+Vector3(0,.48,.173),.094,.0,Color("684936"))
	t.box("opal",Vector3(3.853,.032,.209),p+Vector3(.0,3.96,.118))
	_body(p+Vector3.UP*1.991,Vector3(3.896,3.991,.37))

func _shelving(g:Geo,t:Geo,p:Vector3,width:float,height:float,rows:int)->void:
	g.box("walnut",Vector3(width,height,.054),p+Vector3(0,height*.5,-.216))
	for s:float in [-1.,1.]:
		g.box("timber",Vector3(.068,height,.486),p+Vector3(s*(width*.5-.033),height*.5,0))
	for j in rows+1:
		var level:=.137+(height-.161)*j/rows
		g.box("timber",Vector3(width,.044,.447),p+Vector3(0.,level,.0))
		if j>0:t.box("opal",Vector3(width-.185,.014,.029),p+Vector3(.0,level-.03,.176))
	_body(p+Vector3.UP*height*.5,Vector3(width,height,.447))

func _bookshop(g:Geo,t:Geo)->void:
	var front:=Vector3(14.31,F,.123)
	_cabinet(g,t,front,4.748,1.04,.956)
	_register(g,t,front+Vector3(1.679,.956,-.141))
	_book(t,front+Vector3(-1.674,.96,.184),.054,.41,"claret",.139)
	_book(t,front+Vector3(-1.649,1.014,.172),.047,.34,"sage",-.054)
	_shop_sign(g,Vector3(14.138,3.455,-3.232),"山 外 书 局","READING    /    OBJECTS","ruby")
	g.box("pearl",Vector3(10.73,4.071,.261),Vector3(14.371,2.113,-3.463))
	_body(Vector3(14.37,2.113,-3.463),Vector3(10.731,4.071,.276))
	var covers:=["saffron","claret","teal","pages","sky","sage","petrol","china"]
	for j in 5:
		var p:=Vector3(10.173+2.104*j,F,-3.042)
		_shelving(g,t,p,2.056,2.939,5)
		for k in 5:
			var left:=-.93
			var count:=0
			while left<.846 and count<26:
				var key:String=covers[rng.randi_range(0,covers.size()-1)]
				var thick:=minf(.927-left,rng.randf_range(.048,.132))
				var tall:=rng.randf_range(.265,.437)
				var q:=p+Vector3(left+thick*.5,.161+.5556*k,rng.randf_range(-.028,.027))
				t.box(key,Vector3(thick-.004,tall,.278),q+Vector3.UP*tall*.5)
				if count%2==0:
					t.box("champagne",Vector3(thick*.76,.016,.006),q+Vector3(0,tall*.723,.14))
					t.box("pages",Vector3(thick*.43,.035,.006),q+Vector3(0,tall*.274,.14))
				left+=thick
				count+=1
	# Reading island, with a full-size book whose page turns on its spine.
	var desk:=Vector3(13.476,F,3.947)
	_cabinet(g,t,desk,4.792,1.174,.811)
	y.model(self,"furniture/book_encyclopedia_set_01",desk+Vector3(-1.509,.811,.031),.373,-.222,-1,29.)
	y.model(self,"furniture/desk_lamp_arm_01",desk+Vector3(1.813,.811,-.209),.661,-.593,-1,34.)
	var book:=desk+Vector3(.0,.813,.107)
	g.box("claret",Vector3(.906,.017,.603),book+Vector3.UP*.009)
	g.box("pages",Vector3(.871,.066,.574),book+Vector3.UP*.049)
	album=_node(self,book+Vector3.UP*.084,"TravelAlbum")
	for i in 3:
		var holder:=_node(album,Vector3.ZERO,"Spread")
		notices.append(holder)
		holder.visible=i==0
		var leaves:=Geo.new(m)
		var key:String=["wash","ridge","radiant"][i]
		leaves.card(key,Vector3(-.218,.004,.0),Vector3.RIGHT,Vector3.FORWARD,.196,.253)
		var title:String=["松风古寺","听 松 台","鹰 背 岭"][i]
		var story:String=["钟响过一阵，风才到。\n石阶上滚着几粒松子。\n我在西亭的旧碑旁坐下，\n等第二声回音。","一座亭，两道石阶。\n雨还没有停，山谷里\n一条细路却亮起来，\n像有人在林间放了盏灯。","风从木板的缝里穿过。\n那只盘旋的鹰收了翅膀，\n掠过树梢，又乘着气流\n慢慢回到高处。"][i]
		_label(title,Vector3(.208,.005,-.181),.043,0.,Color("48392a"),"serif_bold",-PI*.5,holder)
		_label(story,Vector3(.214,.005,.015),.022,.0,Color("433425"),"serif_bold",-PI*.5,holder)
		_label("西山手记     /     0%d"%(i+1),Vector3(.211,.005,.206),.015,.0,Color("813a2d"),"sans_medium",-PI*.5,holder)
		leaves.box("ruby",Vector3(.071,.002,.004),Vector3(.206,.004,-.117))
		y.mesh(leaves,holder,"PaperAndInk",19.)
	var turner:=_node(album,Vector3.ZERO,"TurningLeaf")
	var leaf:=Geo.new(m)
	leaf.box("pages",Vector3(.428,.002,.569),Vector3(.214,.012,0.))
	y.mesh(leaf,turner,"TurningPage",9.)
	turner.hide()
	h.action("gallery_book",to_global(book+Vector3.UP*.097),2.103,"翻阅《西山手记》",_read_book.bind(book,turner))
	# Staggered window furniture, a mix of stacked and upright covers.
	for j in 5:
		var x:=9.077+2.38*j
		var ht:=.469+((j+1)%3)*.192
		var p:=Vector3(x,F,11.861+.239*cos(j*1.874))
		_pedestal(g,t,p,.853,ht)
		var top:=p+Vector3.UP*ht
		if j%2==0:
			g.push_tr(top+Vector3(.0,0.,-.102),-.119*j)
			for k in 12:
				var key:String=covers[(k+j*2)%covers.size()]
				var book_h:=.427+.131*sin((k+j)*2.479)
				var q:=Vector3((k-5.5)*.079,book_h*.5,.011*cos(k*1.447))
				g.box(key,Vector3(.076,book_h,.345),q)
				g.box("pages",Vector3(.064,book_h-.013,.33),q+Vector3(.0,.007,-.004))
				g.box("champagne",Vector3(.061,.014,.011),q+Vector3(0,book_h*.34,.171))
				g.box("pages",Vector3(.036,.093,.011),q+Vector3(0,book_h*.16,.171))
			g.pop()
			for k in 3:_book(t,top+Vector3(-.312,.063*k,.336),.063,.441,covers[k+j],k*.073)
		else:
			y.model(self,"furniture/desk_lamp_arm_01",top,.816,-1.141,-1,48.)
			_book(t,top+Vector3(.392,.0,.299),.046,.42,"sage",.212)
		_contact(t,top,.724,.598)
	_light(Vector3(14.181,2.857,11.691),6.571,1.708)
	_reading_room(g,t)

func _book(g:Geo,p:Vector3,ht:float,w:float,key:String,turn:float)->void:
	g.push_tr(p,turn)
	g.box("pages",Vector3(w*.967,ht-.008,w*.703),Vector3(.0,ht*.5,.0))
	g.box(key,Vector3(w,.004,w*.732),Vector3(.0,ht-.002,.0))
	g.box(key,Vector3(w,.004,w*.732),Vector3(.0,.002,.0))
	g.box(key,Vector3(.019,ht,w*.729),Vector3(-w*.472,ht*.5,.0))
	g.box("champagne",Vector3(w*.572,.002,.018),Vector3(.0,ht+.001,-w*.139))
	g.pop()

func _read_book(book:Vector3,turner:Node3D)->void:
	if turner.visible:return
	_seat(book+Vector3(0,.804,.327),book+Vector3(0,.081,0))
	h.player.camera.fov=43.
	h.sound("paper",to_global(book))
	turner.rotation.z=.0
	turner.show()
	var tw:=create_tween()
	tw.tween_property(turner,"rotation:z",PI*.5,.277).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_turn)
	tw.tween_property(turner,"rotation:z",PI,.31).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(turner.hide)

func _turn()->void:
	for i in notices.size():notices[i].visible=i==page
	page=(page+1)%notices.size()

func _reading_room(g:Geo,t:Geo)->void:
	# Quiet alcove behind the bookshop. Two low lamps and the actual objects
	# on the coffee tables give this space a human scale after dark.
	for j in 2:
		var x:=11.572+5.633*j
		var p:=Vector3(x,F,-8.691)
		_pedestal(g,t,p,.712,.616)
		var top:=p+Vector3.UP*.616
		_book(t,top+Vector3(.141,.0,.107),.039,.397,"teal",.236)
		_book(t,top+Vector3(.141,.039,.107),.05,.339,"pages",-.087)
		y.model(self,"furniture/desk_lamp_arm_01",top+Vector3(.0,0,-.318),.586,-.614,-1,32.)
		for s:float in [-1.,1.]:
			var seat:=p+Vector3(s*1.594,.0,0)
			_sofa(g,t,seat)
			h.action("gallery_read_"+str(j)+("a" if s<0 else "b"),to_global(seat+Vector3.UP*.804),1.739,"在阅览区歇脚",_seat.bind(seat+Vector3(-.148*s,1.305,.0),top+Vector3(0,.237,.056)))
	_light(Vector3(14.338,2.509,-8.843),6.146,.939)
	var q:=Vector3(14.32,2.31,-13.053)
	g.box("walnut",Vector3(9.712,3.383,.088),q)
	g.card("ridge",q+Vector3.BACK*.05,Vector3.RIGHT,Vector3.UP,4.722,1.547)

func _cafe(g:Geo,t:Geo)->void:
	var desk:=Vector3(1.36,F,-9.539)
	_cabinet(g,t,desk,6.631,1.162,1.026)
	_register(g,t,desk+Vector3(2.77,1.026,-.137))
	_shop_sign(g,Vector3(1.481,3.511,-12.827),"林 间 咖 啡","GALLERY   COFFEE   BAR","teal")
	# Fluted timber back bar and a pair of dark menu boards.
	g.box("timber",Vector3(11.431,3.949,.213),Vector3(.0,2.034,-12.973))
	for i in 54:
		t.box("walnut",Vector3(.034,3.933,.052),Vector3((i-26.5)*.209,2.022,-12.847))
	_cabinet(g,t,Vector3(.0,F,-12.409),10.71,.863,.941)
	for j in 2:
		var back:=Vector3(-.066+j*3.014,2.198,-12.779)
		g.box("petrol",Vector3(2.782,1.35,.081),back)
		var title:="浓  缩   /   手  冲" if j==0 else "现  烤   /   茶  点"
		var menu:="山林拼配       ·       试饮\n桂花拿铁       ·       热饮\n耶加雪菲       ·       手冲" if j==0 else "酥皮牛角       ·       黄油\n蓝莓挞          ·       时令\n栗子卷          ·       奶油"
		_label(title,back+Vector3(.0,.343,.059),.146)
		_label(menu,back+Vector3(.0,-.137,.059),.114)
		for k in 5:
			var q:=Vector3(back.x-.833+.431*k,1.005,-12.201)
			t.cyl("espresso",.119,.119,.329,q,15)
			t.cyl("champagne",.128,.128,.043,q+Vector3.UP*.33,15)
			t.cyl("enamel",.1195,.1195,.134,q+Vector3.UP*.092,14)
			t.cyl("teal",.12,.12,.039,q+Vector3.UP*.141,14)
	for j in 5:
		var pin:=Vector3(-1.733+1.511*j,2.379,-9.37)
		t.cyl("anodised",.012,.012,1.792,pin+Vector3.UP*.08,7)
		t.cyl("bronze",.072,.226,.217,pin,18)
		t.cyl("opal",.206,.206,.017,pin-Vector3.UP*.008,17)
	var bakery:=Vector3(-3.922,F,-9.524)
	_cabinet(g,t,bakery,3.636,1.183,1.29,true)
	for j in 3:
		var tray:=bakery+Vector3((j-1)*1.109,.957,.056)
		t.box("brushed",Vector3(1.009,.033,.81),tray+Vector3.UP*.016)
		t.box("pages",Vector3(.941,.012,.734),tray+Vector3.UP*.037)
		for k in 6:
			var roll:=tray+Vector3(.284*(k%3-1),.103,.332*(floorf(k/3.)-.5))
			if j==0:
				for u in range(-3,4):
					t.blob("crust" if u%2 else "loaf",roll+Vector3(u*.032,-.005*absf(u),u*u*.009),Vector3(.039,.056-.006*absf(u),.082-.012*absf(u)),9,5)
			elif j==1:
				t.cyl("crust",.092,.078,.059,roll-Vector3.UP*.053,14)
				t.cyl("enamel",.078,.072,.009,roll,14)
				for berry in 5:
					var theta:=berry*TAU/5.
					t.sphere("petrol",.021,roll+Vector3(.038*sin(theta),.018,.038*cos(theta)),.958,7,4)
			else:
				t.blob("loaf",roll,Vector3(.112,.058,.081),12,6)
				for u in range(-1,2):t.box("chocolate",Vector3(.01,.009,.092),roll+Vector3(u*.039,.051,.0),.162)
		var name_:String=["黄油牛角","蓝莓挞","栗子卷"][j]
		_label(name_,tray+Vector3(0,.08,.501),.047)
	# Chrome portafilter and a porcelain cup under the service-side nozzle.
	var p:=desk+Vector3(-.664,1.026,.003)
	g.box("anodised",Vector3(1.14,.093,.679),p+Vector3.UP*.047)
	g.box("silver",Vector3(1.11,.453,.314),p+Vector3(.0,.29,-.145))
	g.box("teal",Vector3(1.15,.215,.668),p+Vector3(0,.524,-.011))
	t.box("silver",Vector3(1.168,.034,.719),p+Vector3(.0,.648,.0))
	t.box("opal",Vector3(.997,.014,.015),p+Vector3(.0,.431,.313))
	for s:float in [-1.,1.]:
		var q:=p+Vector3(s*.236,.324,.182)
		t.cyl("silver",.091,.067,.093,q,18)
		t.cyl("brushed",.019,.019,.037,q-Vector3.UP*.035,12)
		t.cyl_between("rubber",q+Vector3(0,.052,.0),q+Vector3(-.221,.043,.117),.02,9)
		t.cyl_between("champagne",q+Vector3(.0,.196,.129),q+Vector3(.0,.196,.165),.073,16)
		t.cyl_between("enamel",q+Vector3(.0,.196,.161),q+Vector3(0,.196,.174),.061,15)
		t.cyl_between("black",q+Vector3(.0,.196,.176),q+Vector3(.037,.221,.176),.004,6)
	for j in 14:
		t.box("silver",Vector3(.023,.018,.263),p+Vector3(.076*(j-6.5),.096,.179))
	for j in 4:
		var q:=p+Vector3(.231*(j-1.5),.671,-.02)
		t.cyl("enamel",.054,.072,.082,q,18)
		t.torus("enamel",.025,.005,q+Vector3(.069,.036,.0),Basis(Vector3.RIGHT,PI*.5),13,5)
	var cup:=p+Vector3(.236,.106,.184)
	t.cyl("enamel",.069,.043,.094,cup,24)
	t.torus("enamel",.065,.007,cup+Vector3.UP*.094,Basis.IDENTITY,24,6)
	t.torus("enamel",.034,.007,cup+Vector3(.068,.054,.0),Basis(Vector3.RIGHT,PI*.5),18,6)
	espresso=_node(self,cup,"TastingCup")
	var liquid:=Geo.new(m)
	liquid.cyl("espresso",.062,.06,.005,Vector3.UP*.094,24)
	liquid.torus("loaf",.052,.006,Vector3.UP*.1,Basis.IDENTITY,24,5)
	for j in 4:
		for s:float in [-1.,1.]:
			liquid.blob("enamel",Vector3(s*.011,.101,j*.008-.013),Vector3(.011-j*.001,.0016,.007),9,4)
	y.mesh(liquid,espresso,"Crema",14.)
	espresso.hide()
	var stream:=_node(self,cup+Vector3.UP*.184,"CoffeeStream")
	var pour:=Geo.new(m)
	pour.cyl("espresso",.004,.0026,.091,Vector3.DOWN*.091,8)
	y.mesh(pour,stream,"Brew",14.)
	stream.hide()
	h.action("gallery_coffee",to_global(p+Vector3(.236,.264,.239)),2.29,"萃一杯咖啡  ·  免费试饮",_brew.bind(stream))
	_label("免 费 试 饮",desk+Vector3(-.468,.734,.602),.147,0.,Color("512c23"))
	_label("1F     /     咖 啡 吧",desk+Vector3(-.468,.452,.602),.063,0.,Color("512c23"))

func _brew(stream:Node3D)->String:
	if _busy:return ""
	if brewed:
		h.sound("click",espresso.global_position)
		espresso.hide()
		brewed=false
		h.label("gallery_coffee","萃一杯咖啡  ·  免费试饮")
		return "喝完杯底最后一口，舌尖留下一点坚果的甜味。"
	_busy=true
	h.sound("click",stream.global_position)
	h.label("gallery_coffee","咖啡正在萃取")
	var tw:=create_tween()
	tw.tween_interval(.304)
	tw.tween_callback(h.sound.bind("pour",stream.global_position))
	tw.tween_callback(stream.show)
	tw.tween_property(stream,"scale:y",1.,.21).from(.034)
	tw.tween_interval(1.736)
	tw.tween_callback(espresso.show)
	tw.tween_property(stream,"scale:y",.014,.239)
	tw.tween_callback(stream.hide)
	tw.tween_callback(_ready_cup)
	return ""

func _ready_cup()->void:
	brewed=true
	_busy=false
	h.label("gallery_coffee","端起小杯，尝一口咖啡")
	h.sound("click",espresso.global_position)

func _arriving()->bool:
	# A passer-by on either side of the threshold can trigger the same
	# motion detector as the player. Cache only nearby customer routes.
	if _walk_count!=h.world.walkers.size():
		_walk_count=h.world.walkers.size()
		_arrivals.clear()
		for track:Dictionary in h.world.walkers:
			if not track.has("city_trip"):continue
			var actor:=track.node as Node3D
			if is_instance_valid(actor) and actor.global_position.distance_squared_to(ORIGIN)<71.*71.:
				_arrivals.append(actor)
	for actor in _arrivals:
		if not is_instance_valid(actor):continue
		var local:=to_local(actor.global_position)
		if local.y<3.04 and absf(local.x)<2.779 and absf(local.z-13.519)<3.384:return true
	return false

func _process(dt:float)->void:
	_later-=dt
	if _later>.0:return
	var p:=to_local(h.player.global_position)
	if p.length_squared()>103.*103. and doors<=.0:
		_later=.454
		return
	_phase+=minf(dt,.063)
	mobile.rotation.y=.037*_phase+.079*sin(_phase*.243)
	_refresh_light()
	var near:=absf(p.z-13.519)
	var open:=(p.y<3.83 and p.y> -1.6 and absf(p.x)<4.83 and near<(6.74 if auto_open else 5.78)) or _arriving()
	if open!=auto_open:
		auto_open=open
		if near<7.14 and absf(p.x)<5.679:h.sound("click",to_global(Vector3(.0,2.712,13.574)))
	var next:=move_toward(doors,1. if auto_open else .0,dt*(2.417 if auto_open else 1.353))
	if next==doors:return
	doors=next
	entrance.collision_layer=0 if auto_open or doors>.247 else 1
	for j in 2:
		wings[j].position.x=(j*2.-1.)*(1.374+smoothstep(.0,1.,doors)*2.816)
