extends Node3D
## Summer in a mountain resort. +X leads downhill through the entry, -X to the lift.
## Architecture in metres. Frontage helpers use +Z as the visible side of a shop.
const O:=Vector3(-2400,108,-8912)
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const S:=[-1.,1.]
const CHAPEL:=Vector3(-17.,0.,-26.)
const ROPE:=Vector3(-21.3,1.41,-11.6)
const COFFEE:=Vector3(13.,1.,11.5)
const PEW:=Vector3(-15.,.48,-23.)
const Stations=preload("res://scripts/taiwoo_stations.gd")
const Cloth=preload("res://scripts/pleated_fabric.gd")
var host
var m:Dictionary={}
var g:Geo
var d:Geo
var small:Geo
var contact:Geo
var solids:=StaticBody3D.new()
var rng:=RandomNumberGenerator.new()
var lights:Array[OmniLight3D]=[]
var bell:=Node3D.new()
var pull:=Node3D.new()
var dial:Array[Node3D]=[]
var jar:=Node3D.new()
var stream:=Node3D.new()
var cup:=Node3D.new()
var busy:=false
var ringing:=false
var later:=0.
var boxes:Array[Transform3D]=[]
var plantings:Dictionary={}

func install(h)->void:
	host=h
	name="Taiwoo"
	position=O
	rng.seed=117221
	add_child(solids)
	_palette()
	g=Geo.new(m)
	d=Geo.new(m)
	small=Geo.new(m)
	contact=Geo.new(m)
	_square()
	_church()
	_high_street()
	_cafe()
	_furniture()
	_finish(contact,"Shadows",143.,false)
	Stations.new().build(self)
	_connect_lift.call_deferred()
	_plant()
	h.action("taiwoo_bell",O+ROPE,2.56,"拉绳，听山谷里的钟声",_ring)
	h.action("taiwoo_pew",O+PEW,2.16,"坐在长椅上看花窗",_rest)
	h.action("taiwoo_coffee",O+COFFEE,2.45,"在露台试饮一杯手冲",_pour)
	if h.has_method("zone"):h.zone("taiwoo_hall",AABB(O+CHAPEL+Vector3(-6.7,0,-10.8),Vector3(13.4,8.52,21.6)))
	_light()
	g=null
	d=null
	small=null
	contact=null

func _connect_lift()->void:
	var parent:=get_parent()
	if parent:
		Stations.dress(self,parent.get_node_or_null("TaiwooExpress"))

func _look_downhill()->String:
	var eye:Vector3=Stations.RIDGE+Stations.TELESCOPE+Vector3(.702,1.266,.02)
	host.sit(eye,O+Vector3(-17.,14.,-22.))
	host.player.camera.fov=22.
	return "顺着两道缆索，可以看到山谷里的钟楼和步行街。"

func _triplanar(id:String,source:String,scale:Vector3,tint:String,strength:=.7)->void:
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=load("res://assets/"+source+"_Diffuse.jpg")
	mat.normal_enabled=true
	mat.normal_texture=load("res://assets/"+source+"_nor_gl.jpg")
	mat.uv1_triplanar=true
	mat.uv1_scale=scale
	mat.albedo_color=Color(tint)
	mat.normal_scale=strength
	mat.roughness=.907
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	m[id]=mat

func _palette()->void:
	_triplanar("granite","yard/random_bricks_thick",Vector3(.41,.499,.41),"d4c8b5",.92)
	_triplanar("rust","surface/red_brick_03",Vector3.ONE*.516,"c2b19f")
	_triplanar("ashlar","farm_dark_brick_wall",Vector3(.292,.61,.292),"e2d5bf",.79)
	_triplanar("basalt","yard/grey_stone_path",Vector3.ONE*.394,"ad9e89",.84)
	_triplanar("plaza","yard/brick_pavement_03",Vector3.ONE*.352,"c3beb1")
	_triplanar("kerb","surface/pavement_04",Vector3.ONE*.381,"cdc5b6")
	_triplanar("stucco","surface/white_plaster_02",Vector3.ONE*.222,"eadcc6",.34)
	_triplanar("straw","surface/white_plaster_02",Vector3.ONE*.338,"cda97e",.419)
	_triplanar("tie","surface/life_dark_wood",Vector3(.638,.141,.638),"907663",.48)
	_triplanar("plank","surface/life_old_wooden_floor_02",Vector3(.271,.261,.38),"d29d6c",.581)
	_triplanar("fir","surface/life_japanese_cedar_planks",Vector3(.318,.152,.265),"ae8866",.58)
	_triplanar("shingle","farm_slate_floor_03",Vector3(.319,.574,.436),"696763",.76)
	_triplanar("frame","yard/weathered_planks",Vector3.ONE*.439,"71523c",.852)
	for row in [["wine","833633"],["pine","244c43"],["gold","b48045"],["ivory","faeccf"],["trim","4a392d"],["brass","a37b45"],["metal","383634"],["patina","43615e"],["rustic","ab6144"],["leaf","457033"],["pinecone","7a572c"],["ink","1d2e32"],["sky","80b3c2"],["ruby","b8413b"],["glass","33424b"],["sash","85796a"],["lamp","fff0b8"],["rubyglass","8e2031"],["lazuli","163f72"],["sea","1f6767"],["amber","c48c39"],["paper","ffdfad"],["copper","805735"],["coffee","4a2817"],["petal","ed948b"],["cobalt","335275"]]:
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(row[1])
		mat.roughness=.751
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		m[row[0]]=mat
	for key in ["gold","brass","copper","metal","patina"]:
		m[key].metallic=.561
		m[key].roughness=.399
	for key in ["lamp","paper","glass","lazuli","rubyglass","amber","sea","sash"]:
		m[key].emission_enabled=true
		m[key].emission=Color("ffb767") if key in ["lamp","paper","glass","sash"] else m[key].albedo_color
		m[key].roughness=.193
	for key in ["rubyglass","lazuli","amber","sea"]:
		var lead:StandardMaterial3D=m[key]
		lead.albedo_texture=preload("res://assets/surface/white_plaster_02_Diffuse.jpg")
		lead.normal_enabled=true
		lead.normal_texture=preload("res://assets/surface/concrete_wall_004_nor_gl.jpg")
		lead.normal_scale=.914
		lead.uv1_triplanar=true
		lead.uv1_scale=Vector3.ONE*2.174
		lead.emission_texture=lead.albedo_texture
		lead.clearcoat_enabled=true
		lead.clearcoat=.434
		lead.clearcoat_roughness=.114
	m.glass.metallic=.334
	var pane:StandardMaterial3D=m.glass.duplicate()
	pane.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.albedo_color=Color(.53,.692,.77,.234)
	pane.emission_enabled=false
	m["pane"]=pane
	var photo:=ShaderMaterial.new()
	photo.shader=preload("res://shaders/arcade_display.gdshader")
	photo.set_shader_parameter("pictures",load("res://assets/west_interiors.png"))
	photo.set_shader_parameter("exhibit",false)
	m["shop"]=photo
	for key in ["wine","ivory","pine","cobalt"]:
		m[key].albedo_texture=load("res://assets/farm_quatrefoil_jacquard_fabric_Diffuse.jpg")
		m[key].uv1_scale=Vector3.ONE*.843
	var shadow:=ShaderMaterial.new()
	shadow.shader=preload("res://shaders/lake_shadow.gdshader")
	shadow.set_shader_parameter("density",.556)
	m["contact"]=shadow

func _finish(part:Geo,tag:String,far:float,cast:=true,parent:Node3D=null)->void:
	var piece:=part.commit(parent if parent else self,tag,cast)
	if piece:
		piece.visibility_range_end=far
		piece.visibility_range_end_margin=minf(far*.09,14.5)

func _batch(tag:String)->void:
	_finish(g,tag,693.)
	_finish(d,tag+"Trim",182.)
	_finish(small,tag+"Hardware",57.,false)

func _begin(p:Vector3,a:=0.)->void:
	for part:Geo in [g,d,small]:part.push_tr(p,a)

func _end()->void:
	for part:Geo in [g,d,small]:part.pop()

func _body(p:Vector3,size:Vector3,a:=0.)->void:
	var shape:=BoxShape3D.new()
	shape.size=size
	var collider:=CollisionShape3D.new()
	collider.shape=shape
	collider.transform=g._cur()*Transform3D(Basis(U,a),p)
	solids.add_child(collider)

func _ao(p:Vector3,w:float,z:float)->void:
	var xf:=g._cur()
	contact.card("contact",xf*(p+U*.011),xf.basis.x,-xf.basis.z,w,z)

func _label(txt:String,p:Vector3,sz:float,colour:="ffe5a8",yaw:=0.,font:="sans_bold")->Label3D:
	var label:=Label3D.new()
	label.font=host.mats.get_font(font)
	label.font_size=116
	label.pixel_size=sz/116.
	label.text=txt
	label.outline_size=0
	label.modulate=Color(colour)
	label.double_sided=false
	label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.visibility_range_end=clampf(sz*219.,12.,175.)
	label.transform=g._cur()*Transform3D(Basis(U,yaw),p)
	add_child(label)
	return label

func _lamp(p:Vector3,r:float,w:float)->void:
	var light:=OmniLight3D.new()
	light.position=g._cur()*p
	light.light_color=Color("ffcb8e")
	light.omni_range=r
	light.omni_attenuation=1.27
	light.light_specular=.337
	light.distance_fade_enabled=true
	light.distance_fade_begin=34.
	light.distance_fade_length=16.
	light.set_meta("power",w)
	add_child(light)
	lights.append(light)

func _light()->void:
	var hour:float=host.main.daylight.hour
	var night:=maxf(1.-smoothstep(5.45,7.83,hour),smoothstep(16.93,19.22,hour))
	var rain:bool=host.world.weather>=2
	m.shop.set_shader_parameter("evening",night)
	m.plaza.roughness=.49 if rain else .94
	m.shingle.roughness=.38 if rain else .86
	m.lamp.emission_energy_multiplier=.24+night*2.07
	m.paper.emission_energy_multiplier=.173+night*1.15
	m.sash.emission_energy_multiplier=.014+night*.389
	m.glass.emission_energy_multiplier=.0+night*.042
	for key in ["lazuli","rubyglass","amber","sea"]:m[key].emission_energy_multiplier=.734-night*.293
	for lamp in lights:lamp.light_energy=float(lamp.get_meta("power"))*(.023+night)
	for j in dial.size():dial[j].rotation.z=-TAU*hour/(12. if j%2==0 else 1.)

func _process(dt:float)->void:
	later-=dt
	if later>0.:return
	later=.47
	if host.player.camera.global_position.distance_squared_to(O)<712.*712.:_light()

func _square()->void:
	g.box("kerb",Vector3(177,.069,32.),Vector3(16.5,-.014,0))
	g.box("plaza",Vector3(177,.061,9.6),Vector3(16.5,-.004,0))
	g.box("basalt",Vector3(41,.079,35),Vector3(-15,-.003,-22))
	for s:float in S:
		# Back lanes and a branch leading past the chapel to the hotels.
		g.box("kerb",Vector3(169,.058,5.732),Vector3(4.32,-.022,35.817*s))
		g.box("basalt",Vector3(5.828,.068,40.),Vector3(-30.069,-.022,29.818*s))
		g.box("kerb",Vector3(4.467,.067,61.),Vector3(75.,-.023,38.511*s))
		g.box("basalt",Vector3(177,.08,.421),Vector3(16.5,-.011,s*4.8))
		for i in 29:
			d.box("kerb",Vector3(.15,.035,9.41),Vector3(i*6.-69.,.012,0))
		for i in 42:
			var pos:=Vector3(4.2*i-70.,.033,4.8*s)
			d.box("metal",Vector3(.493,.015,.29),pos)
			for j in 8:small.box("sash",Vector3(.019,.009,.265),pos+Vector3(.055*j-.19,.008,0))
	_begin(Vector3(76.,0,0),PI*.5)
	for s:float in S:
		var x:=s*7.2
		var p:=X*x
		g.box("granite",Vector3(2.,2.63,2.),p+U*1.3)
		_body(p+U*2.95,Vector3(2.,6.,2.))
		for y:float in [.21,2.51]:g.box("ashlar",Vector3(2.284,.31,2.284),p+U*y)
		for dz:float in S:
			for dx:float in S:g.box("tie",Vector3(.396,4.,.396),Vector3(x+dx*.451,4.51,dz*.494))
			if s>0.:g.box("frame",Vector3(17.21,.432,.331),Vector3(0,6.132,dz*.511))
			g.box("tie",Vector3(.312,3.17,.312),Vector3(x-s*1.129,5.034,dz*.511),0,0,s*.814)
			d.box("metal",Vector3(1.497,.232,.261),Vector3(x,3.71,dz*.621))
		g.box("plank",Vector3(.632,3.582,.664),Vector3(x,4.419,0))
		g.box("shingle",Vector3(17.86,.247,1.804),Vector3(0,7.842,s*.745),0,s*.458)
		d.box("copper",Vector3(17.91,.17,.134),Vector3(0,7.498,s*1.541))
	g.box("fir",Vector3(16.89,1.122,1.557),U*6.981)
	g.box("pine",Vector3(10.816,1.892,.186),Vector3(0,6.814,.863))
	for s:float in S:
		d.box("brass",Vector3(10.751,.036,.04),Vector3(0,6.814+s*.852,.971))
		for i in 2:d.box("gold",Vector3(.123,1.201,.065),Vector3(s*4.41+(i-.5)*.601,6.797,1.),0,0,-.566+i*1.132)
	_label("太 舞 小 镇    THAIWOO",Vector3(0,6.871,.997),.681)
	_end()
	_batch("VillageGate")

func _roof(w:float,depth:float,h:float,rise:float,wall:String,projection:=1.017)->void:
	var a:=atan2(rise,w)
	var l:=Vector2(rise,w).length()
	var edge:=(projection-1.017-depth)*.5
	g.prism(wall,Vector3(w*2,rise,depth),Vector3(0,h,-depth*.5))
	for s:float in S:
		g.box("shingle",Vector3(l+1.1,.247,depth+1.017+projection),Vector3(s*(w*.5+.354),h+rise*.5-.106,edge),0,0,-s*a)
		g.box("tie",Vector3(l+1.085,.284,.228),Vector3(s*(w*.5+.354),h+rise*.5-.295,projection-.134),0,0,-s*a)
		d.box("copper",Vector3(.145,.153,depth+.953+projection),Vector3(s*(w+.821),h-.561,edge))
		for i in 5:
			var x:=s*(i+.42)*w*.2
			var ht:=rise*(1.-absf(x)/w)
			d.box("tie",Vector3(.146,ht,.184),Vector3(x,h+ht*.5,.044))
			d.box("frame",Vector3(.172,.215,projection+.017),Vector3(x,h+ht-.329,projection*.5-.061))
	g.box("tie",Vector3(2.*w+.68,.337,.348),Vector3(0,h-.11,.105))
	d.box("patina",Vector3(.326,.283,depth+1.063+projection),Vector3(0,h+rise+.103,edge))

func _rose(p:Vector3,r:float)->void:
	var face:=Basis(X,PI*.5)
	d.torus("ashlar",r,.07*r,p,face,42,6)
	d.torus("brass",r*.936,.014*r,p+Z*.025,face,42,5)
	d.torus("metal",r*.781,.022*r,p+Z*.033,face,42,5)
	d.torus("gold",r*.293,.019*r,p+Z*.044,face,36,5)
	for i in 12:
		var a:=TAU*i/12.
		var v:=Vector3(sin(a),cos(a),0.)
		var tangent:=Vector3(cos(a),-sin(a),0.)
		var c:=p+v*r*.551
		var edge:=p+v*r*.856
		var ring:=p+v*r*.139
		for s:float in S:
			var u:=v*cos(PI/12.)+tangent*s*sin(PI/12.)
			var b:=p+u*r*.24
			var k:=p+u*r*.752
			d.tri("lazuli",b,k,c)
			d.tri("lazuli",b,c,p+v*r*.222)
			d.tri("lazuli",k,c,edge)
			d.tri("sea",p+v*r,edge,p+u*r)
			d.tri("sea",k,edge,p+u*r)
			d.tri("lazuli",p,p+v*r*.293,p+u*r*.293)
			d.tri("amber",p+Z*.008,b+Z*.008,ring+Z*.008)
			var strip:=u.cross(Z)*(.017*r)
			d.quad("ink",b-strip+Z*.017,b+strip+Z*.017,k+strip+Z*.017,k-strip+Z*.017)
			var last:=p+v*r*.327
			for j in 6:
				var angle:=(j+1.)*PI/6.
				var next:=c+(v*(-cos(angle)*.224)+tangent*s*(sin(angle)*.117))*r
				d.tri("rubyglass" if j!=2 else "amber",c+Z*.012,last+Z*.012,next+Z*.012)
				var line:=(next-last).cross(Z).normalized()*.013*r
				d.quad("brass",last-line+Z*.022,next-line+Z*.022,next+line+Z*.022,last+line+Z*.022)
				last=next
		for j in 8:
			var f:=TAU*j/8.
			var h:=TAU*(j+1)/8.
			d.tri("amber" if i%2 else "rubyglass",edge+Z*.023,edge+(v*sin(f)+tangent*cos(f))*.065*r+Z*.023,edge+(v*sin(h)+tangent*cos(h))*.065*r+Z*.023)
		d.torus("gold",r*.066,.009*r,edge+Z*.024,face,9,4)
	d.torus("brass",r*.092,.014*r,p+Z*.019,face,18,5)

func _clock_dial()->void:
	# Built into one mesh so the numerals stay legible at the far end of the square.
	var face:=Basis(X,PI*.5)
	d.torus("ink",1.319,.029,Z*.088,face,48,4)
	d.torus("gold",.942,.022,Z*.091,face,48,4)
	d.cyl("brass",.126,.112,.147,Z*.207-U*.0735,16,0.,PI*.5)
	d.blob("gold",Z*.268,Vector3(.119,.119,.049),12,5)
	for i in 60:
		var angle:=TAU*i/60.
		var n:=Vector3(sin(angle),cos(angle),0.)
		d.box("ink",Vector3(.021,.068 if i%5==0 else .039,.017),n*1.368+Z*.119,0.,0.,-angle)
		if i%5!=0:continue
		var num:String=["XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"][i/5]
		d.push(Transform3D(Basis(Z,-angle),n*1.125+Z*.108))
		var width:=.0
		for symbol in num:width+=.093 if symbol=="I" else .177
		var pen:=-width*.5
		for symbol in num:
			var gap:=.093 if symbol=="I" else .177
			var center:=X*(pen+gap*.5)
			if symbol=="I":
				d.box("ink",Vector3(.038,.245,.014),center)
			else:
				for side:float in S:
					var offset:=side*.049 if symbol=="V" else .0
					d.box("ink",Vector3(.032,.256,.014),center+X*offset,0.,0.,-side*.369)
			for side:float in S:d.box("ink",Vector3(gap-.016,.021,.014),center+U*side*.119)
			pen+=gap
		d.pop()

func _church()->void:
	_begin(CHAPEL)
	g.hollow_box("rust","stucco",-7,7,0,9,-11,11,.35,[-1.8,1.8,0,4.1])
	g.box("plank",Vector3(13.7,.102,21.72),U*.016)
	_body(Vector3(0,4.5,-10.82),Vector3(14.,9.,.36))
	for s:float in S:
		_body(Vector3(6.82*s,4.5,0),Vector3(.36,9.,22.))
		_body(Vector3(4.4*s,4.5,10.82),Vector3(5.2,9.,.36))
		g.box("ashlar",Vector3(.59,4.49,.675),Vector3(2.08*s,2.235,10.995))
		g.box("plank",Vector3(.134,3.991,1.704),Vector3(1.728*s,2.,9.731))
		_body(Vector3(1.728*s,2.,9.731),Vector3(.134,3.991,1.704))
		for y:float in [.259,3.751,1.421]:d.box("metal",Vector3(.153,.077,1.67),Vector3(1.728*s,y,9.731))
		for i in 6:
			var z:=i*3.994-9.958
			g.box("granite",Vector3(1.,7.411,.733),Vector3(s*7.,3.698,z))
			g.box("tie",Vector3(.314,8.711,.289),Vector3(s*6.522,4.427,z))
			g.box("tie",Vector3(3.884,.291,.279),Vector3(s*5.24,7.155,z),0,0,-s*.788)
			if i<5:
				for side:float in S:
					_begin(Vector3(s*(6.825+side*.219),0,z+1.997),side*s*PI*.5)
					d.box("ashlar",Vector3(2.005,4.48,.09),U*4.449)
					for j in 5:
						var ht:=4.51-.092*pow(j-2.,2.)
						d.box(["lazuli","rubyglass","amber","rubyglass","lazuli"][j],Vector3(.304,ht,.093),Vector3((j-2)*.358,2.49+ht*.5,.059))
					for k in 7:d.box("metal",Vector3(1.903,.035,.07),Vector3(0,2.817+.565*k,.127))
					_rose(Vector3(0,6.779,.145),.835)
					_end()
			if s>0.:g.box("tie",Vector3(13.227,.325,.279),Vector3(0,8.391,z))
		for i in 6:
			var p:=Vector3(3.645*s,.441,3.+1.496*(i-2))
			_body(p+U*.074,Vector3(4.354,.918,.563))
			d.box("plank",Vector3(4.35,.103,.541),p)
			d.box("fir",Vector3(4.35,.443,.084),p+Vector3(0,.302,.252),0,.128)
			for t:float in S:d.box("tie",Vector3(.141,.711,.55),p+Vector3(t*2.092,-.039,0))
	g.box("ashlar",Vector3(4.689,.391,.667),Vector3(0,4.28,11.))
	d.box("tie",Vector3(3.687,.454,.182),Vector3(0,4.564,11.328))
	_label("山谷礼堂   CHAPEL",Vector3(0,4.589,11.438),.264)
	for i in 11:
		var a:=(i-5)*.137
		d.box("ashlar",Vector3(.288,.297,.238),Vector3(2.134*sin(a),7.021+2.134*cos(a),11.153),0,0,-a)
	_begin(Z*11.)
	_roof(7.,22.,9.,5.961,"stucco",.154)
	for s:float in S:
		d.box("tie",Vector3(.196,3.718,.144),Vector3(1.696*s,10.937,.061),0.,0.,s*.612)
		d.box("copper",Vector3(.387,.151,.214),Vector3(s*.621,12.547,.118))
	d.cyl("frame",.037,.061,1.783,Vector3(.0,14.719,-.463),10)
	d.cyl_between("copper",Vector3(-.791,16.149,-.463),Vector3(.799,16.149,-.463),.028,7)
	d.tri("copper",Vector3(-.739,16.147,-.463),Vector3(-.419,16.259,-.463),Vector3(-.419,16.049,-.463))
	d.box("patina",Vector3(.456,.288,.054),Vector3(.663,16.149,-.463),.0,.0,.056)
	d.blob("brass",Vector3(.0,16.562,-.463),Vector3(.076,.093,.076),9,6)
	_end()
	_rose(Vector3(0,7.021,11.134),1.939)
	_rose(Vector3(0,6.859,-10.532),2.934)
	g.box("fir",Vector3(7.762,.743,.977),Vector3(0,.382,-10.119))
	_body(Vector3(0,1.546,-10.119),Vector3(7.762,3.,1.083))
	for i in 19:
		var x:=(i-9.)*.385
		var height:=6.351-3.19*absf(sin(x*.9))
		d.cyl("brass",.156,.156,height,Vector3(x,.12,-10.11),12)
		small.cyl("ink",.16,.16,.063,Vector3(x,height-.382,-10.11),12)
	for z:float in [-6.,2.,6.]:
		d.cyl_between("metal",Vector3(0,5.242,z),Vector3(0,8.617,z),.052)
		d.torus("metal",1.082,.074,Vector3(0,5.262,z))
		for i in 12:
			var a:=i*TAU/12.
			var p:=Vector3(sin(a)*1.082,5.259,z+cos(a)*1.082)
			d.cyl("lamp",.069,.09,.301,p)
			if i%3==0:d.cyl_between("metal",p,Vector3(0,6.224,z),.023)
		_lamp(Vector3(0,4.879,z),7.1,2.111)
	_end()
	_tower()
	_batch("Chapel")

func _tower()->void:
	_begin(Vector3(-21.3,0,-13.224))
	g.box("rust",Vector3(4.34,14.82,2.996),U*7.41)
	_body(U*7.41,Vector3(4.34,14.82,2.996))
	d.box("pine",Vector3(1.693,.539,.083),Vector3(0,2.189,1.54))
	_label("钟 声",Vector3(0,2.194,1.589),.232)
	for y:float in [.465,3.445,10.163,14.9,18.123]:
		g.box("ashlar",Vector3(4.802,.472,3.452),U*y)
		g.box("tie",Vector3(4.951,.147,3.594),U*(y+.248))
	for s:float in S:
		for t:float in S:
			var p:=Vector3(1.943*s,0,1.31*t)
			d.box("granite",Vector3(.735,14.72,.554),p+U*7.41)
			g.box("tie",Vector3(.451,3.842,.419),p+U*16.477)
	for i in 3:
		g.box("ink",Vector3(.469,3.811,.153),Vector3((i-1)*.714,6.87,1.51))
		for j in 14:d.box("frame",Vector3(.523,.134,.231),Vector3((i-1)*.714,5.132+j*.266,1.602),0,.42)
	for n in 2:
		_begin(Vector3(2.218*n,12.519,1.587*(1.-n)),n*PI*.5)
		g.cyl("paper",1.436,1.436,.093,-U*.046,40,0,PI*.5)
		g.torus("brass",1.433,.097,Z*.075,Basis(X,PI*.5),32,7)
		_clock_dial()
		for i in 2:
			var hand:=Node3D.new()
			add_child(hand)
			hand.transform=g._cur()*Transform3D(Basis.IDENTITY,Z*(.172+i*.054))
			var shape:=Geo.new(m)
			shape.box("ink",Vector3(.077,.92+i*.31,.036),U*(.277+i*.161))
			shape.blob("ink",U*(.521+i*.341),Vector3(.081,.143,.022),9,5)
			shape.blob("gold",U*(.521+i*.341)+Z*.023,Vector3(.039,.074,.012),8,4)
			_finish(shape,"Hand",243.,false,hand)
			dial.append(hand)
		_end()
	for i in 4:
		var a:=PI*.25+PI*.5*i
		var b:=a+PI*.5
		var p:=Vector3(cos(a)*3.942,18.21,sin(a)*2.986)
		var q:=Vector3(cos(b)*3.942,18.21,sin(b)*2.986)
		g.tri("patina",p,U*26.1,q)
		g.cyl_between("copper",p,U*26.1,.071)
	g.cyl("gold",.027,.113,1.662,U*25.894)
	g.sphere("gold",.267,U*26.42)
	_end()
	add_child(bell)
	bell.position=Vector3(-21.3,17.936,-13.224)
	var b:=Geo.new(m)
	b.cyl("brass",.428,.661,1.011,-U*1.096)
	b.cyl("brass",.641,.839,.253,-U*1.319)
	b.torus("copper",.814,.053,-U*1.319)
	b.sphere("metal",.158,-U*1.418)
	_finish(b,"Bell",223.,true,bell)
	add_child(pull)
	pull.position=ROPE
	b=Geo.new(m)
	b.cyl("plank",.032,.032,16.08,U*.152)
	b.torus("brass",.194,.032,Vector3.ZERO,Basis(X,PI*.5))
	_finish(b,"BellPull",64.,true,pull)

func _ring()->String:
	if ringing:return "钟声还在山谷里回荡。"
	ringing=true
	host.sound("bell",O+ROPE)
	var tw:=create_tween()
	tw.tween_method(_swing,.0,1.,3.26)
	tw.tween_callback(func():ringing=false)
	return "绳圈轻轻一沉，钟声越过了步行街。"

func _swing(t:float)->void:
	bell.rotation.z=.652*sin(6.*PI*t)*pow(1.-t,1.521)
	pull.position.y=ROPE.y-.261*sin(PI*minf(t*5.,1.))

func _rest()->String:
	host.sit(O+PEW+U*.757,O+CHAPEL+Vector3(0,4.433,-10.))
	return "木椅对着管风琴，彩窗在背后透着光。"

# Street shops have three real planes. The picture at the back of the window,
# small goods and shelves in the middle, glazing and mullions at the front.
func _boutique(w:float,title:String,key:int,colour:String)->void:
	var panel:=w-1.803
	for s:float in S:
		var cx:=s*(1.353+.5*panel)
		var p:=Vector3(cx,1.695,.05)
		g.card("shop",p,X,U,panel*.5,1.28,Rect2((key%2)*.5+.003,(key>>1)*.5+.003,.494,.494))
		g.box("ashlar",Vector3(panel,.454,.884),Vector3(cx,.224,.378))
		d.card("pane",p+Z*.638,X,U,panel*.5,1.243)
		d.box("tie",Vector3(panel,.109,.139),Vector3(cx,2.492,.68))
		d.box("tie",Vector3(panel,.179,.842),Vector3(cx,3.,.352))
		for j in 4:
			var x:=(j/3.-.5)*panel+cx
			d.box("frame",Vector3(.073,2.543,.164),Vector3(x,1.683,.681))
			if j in [0,3]:g.box("tie",Vector3(.13,2.637,.794),Vector3(x,1.729,.313))
		for y:float in [.492,1.047]:
			small.box("plank",Vector3(panel-.16,.059,.332),Vector3(cx,y,.366))
			for k in 9:
				var x:=cx+(.094*panel)*(k-4)
				var mat:String=["pine","wine","paper","gold","cobalt"][rng.randi()%5]
				var ht:=rng.randf_range(.117,.264)
				var root:=Vector3(x,y+.03,.374)
				match key:
					1,3:
						small.cyl(mat,.089,.055,ht*.61,root,8)
						small.cyl(mat,.058,.089,ht*.39,root+U*ht*.61,8)
						small.torus(mat,.058,.009,root+U*ht,Basis.IDENTITY,8,4)
					2:
						for i in 3:small.box(mat,Vector3(.061,ht,.151),root+Vector3((i-1)*.065,ht*.5,0))
					0:
						small.blob(mat,root+U*.056,Vector3(.124,.068,.108),8,4)
						small.box(mat,Vector3(.183,.021,.112),root+Vector3(0,.026,.095))
		g.box("fir",Vector3(1.089,2.975,.144),Vector3(s*.546,1.505,.174))
		d.box("glass",Vector3(.869,2.044,.041),Vector3(s*.546,1.741,.259))
		d.box("frame",Vector3(.073,2.033,.044),Vector3(s*.546,1.759,.293))
		for y:float in [1.426,2.142]:d.box("frame",Vector3(.867,.065,.044),Vector3(s*.546,y,.292))
		small.cyl("brass",.025,.025,.432,Vector3(s*.143,1.045,.398),8)
		for y:float in [1.067,1.452]:small.cyl_between("brass",Vector3(s*.143,y,.261),Vector3(s*.143,y,.395),.021)
		d.box("granite",Vector3(.535,3.944,.786),Vector3(s*1.256,1.97,.379))
		d.box("granite",Vector3(.525,3.944,.786),Vector3(s*(w-.243),1.97,.379))
		_awning(cx,panel+.313,colour)
	_ao(Vector3(0,.029,.456),w*1.273,1.93)
	g.box("frame",Vector3(w*2.,.786,.936),Vector3(0,3.699,.382))
	d.box(colour,Vector3(6.722,.796,.129),Vector3(0,3.675,.893))
	for s:float in S:d.box("gold",Vector3(6.676,.022,.029),Vector3(0,3.671+s*.345,.966))
	_label(title,Vector3(0,3.691,.989),.421)
	d.box("metal",Vector3(.098,.117,2.343),Vector3(w-1.,3.954,1.179))
	d.box(colour,Vector3(.171,.741,1.058),Vector3(w-1.,3.396,1.76))
	for z:float in [1.411,2.109]:d.cyl("brass",.028,.028,.23,Vector3(w-1.,3.747,z),6)
	for s:float in S:_label(title.left(2),Vector3(w-1.+s*.099,3.419,1.76),.317,"ffedbe",s*PI*.5)

func _awning(cx:float,w:float,key:String)->void:
	var pts:=[]
	var bands:={}
	for i in 31:
		var x:=cx+(.033333333*i-.5)*w
		var wave:=absf(sin(i*PI/3.))
		var col:=[]
		for j in 7:
			var t:=j/6.
			col.append(g._cur()*Vector3(x,3.39-t*.666-.052*sin(t*PI)-.031*wave,.755+t*1.352))
		col.append(g._cur()*Vector3(x,2.583-.095*wave,2.131))
		if i%6>=3:bands[i]="ivory"
		pts.append(col)
	Cloth.sew(d,pts,key,bands)
	for t:float in S:
		var x:=cx+t*w*.451
		d.cyl_between("metal",Vector3(x,2.272,.735),Vector3(x,2.651,2.068),.025)
	d.cyl_between("metal",Vector3(cx-w*.49,2.657,2.063),Vector3(cx+w*.49,2.657,2.063),.031)

func _window(x:float,y:float,shutter:String,close:bool)->void:
	var p:=Vector3(x,y,.058)
	g.box("frame",Vector3(1.707,1.987,.188),p)
	g.box("sash" if rng.randf()>.589 else "glass",Vector3(1.488,1.787,.091),p+Z*.104)
	d.box("plank",Vector3(.075,1.785,.085),p+Z*.154)
	d.box("plank",Vector3(1.495,.075,.085),p+Vector3(0,.244,.154))
	d.box("ashlar",Vector3(1.881,.149,.424),p+Vector3(0,-1.,.091))
	if close:
		for s:float in S:
			var edge:=p+X*s*1.021
			d.box(shutter,Vector3(.334,1.92,.122),edge)
			for dy:float in S:small.box("metal",Vector3(.313,.053,.041),edge+Vector3(0,.692*dy,.061))

func _rail(x:float,y:float,width:float,flowers:bool)->void:
	g.box("tie",Vector3(width,.165,1.267),Vector3(x,y,.591))
	d.box("plank",Vector3(width,.103,.152),Vector3(x,y+.968,1.146))
	for i in 11:
		d.box("fir",Vector3(.14,.914,.107),Vector3(x+width*(i-5.)*.096,y+.449,1.144))
	for s:float in S:
		var edge:=x+s*width*.474
		d.box("tie",Vector3(.126,.125,1.145),Vector3(edge,y+.961,.588))
		d.box("frame",Vector3(.123,.126,1.318),Vector3(edge,y-.391,.57),0,-.535)
	if flowers:
		_trough(Vector3(x,y+.887,1.334),width*.718,.301,.229,false)

func _lodge(p:Vector3,a:float,w:float,depth:float,floors:int,title:String,key:int,style:int)->void:
	_begin(p,a)
	var close:=not title.is_empty()
	var skin:String=["stucco","straw","fir","rust","stucco","plank"][style%6]
	var colour:String=["wine","pine","cobalt","rustic","wine","pine"][style%6]
	var h:=4.15+3.151*floors
	var rise:=w*(.423+.054*(style%4))
	var mid:=-depth*.5
	var half:=w*2.
	g.box("granite" if style%3!=2 else "rust",Vector3(half,4.19,depth),Vector3(0,2.057,mid))
	g.box(skin,Vector3(half,h-4.15,depth),Vector3(0,(h+4.15)*.5,mid))
	_body(Vector3(0,4.,mid+.361),Vector3(half,8.,depth+.722))
	_roof(w,depth,h,rise,"fir" if style%3 else "stucco")
	if close:_boutique(w,title,key,colour)
	else:
		g.box("tie",Vector3(2.654,3.146,.183),Vector3(0,1.53,.033))
		for s:float in S:_window(w*.521*s,1.827,colour,false)
	for s:float in S:
		g.box("tie",Vector3(.238,h-4.,.236),Vector3(s*(w-.091),h*.5+2.,.027))
		d.cyl("copper",.076,.076,h-.317,Vector3(s*(w+.123),0,.016),7)
		if close:
			d.cyl_between("copper",Vector3(s*(w+.123),h-.317,.016),Vector3(s*(w+.82),h-.473,.016),.082)
			d.cyl_between("copper",Vector3(s*(w+.123),.487,.016),Vector3(s*(w+.196),.165,.308),.082)
		if style%3==0:
			d.box("tie",Vector3(.198,rise*.921,.156),Vector3(s*w*.182,h+rise*.369,.095),0,0,s*.736)
	g.box("tie",Vector3(half+.517,.256,depth+.121),Vector3(0,4.164,mid))
	var bays:=maxi(3,floori(w*.632))
	for f in floors:
		var y:=4.155+3.151*f
		d.box("tie",Vector3(half,.132,.154),Vector3(0,y+.191,.051))
		for j in bays:
			var x:=(j+.5-bays*.5)*half/bays
			_window(x,y+1.669,colour,close and style%3!=1)
			if close and (j+f+style)%3==0:_rail(x,y+.282,2.656,f==0)
			if j>0:d.box("frame",Vector3(.154,3.153,.135),Vector3(x-w/bays,y+1.577,.018))
	for s:float in S:
		_begin(Vector3(w*s,0,mid),s*PI*.5)
		for f in floors+1:
			for j in 3:_window((j-1)*depth*.29,1.862+3.154*f+(.796 if f else .0),colour,false)
		_end()
	_begin(Z*(-depth),PI)
	for f in floors+1:
		for j in 3:_window((j-1)*w*.571,1.862+3.154*f+(.796 if f else .0),colour,false)
	_end()
	var chimney:=Vector3(w*.591,h+rise*.751,mid*.586)
	g.box("rust",Vector3(.891,3.862,1.124),chimney)
	g.box("ashlar",Vector3(1.113,.258,1.396),chimney+U*1.939)
	for s:float in S:d.cyl("copper",.189,.189,.511,chimney+Vector3(0,2.029,s*.29),8)
	if rise>3.3:
		g.cyl("glass",.706,.706,.063,Vector3(0,h+rise*.391,.185),16,0,PI*.5)
		d.torus("tie",.711,.087,Vector3(0,h+rise*.391,.213),Basis(X,PI*.5),18,6)
	_end()

func _high_street()->void:
	# Offset buildings in plan to let the ridgelines alternate, opening onto
	# separate courtyards at the chapel, flower market and the outdoor café.
	var rows:=[
		[-62.,-13.646,6.47,15.,2,"雪具工房    SKI WORKS",0,2],
		[-44.,-11.128,8.21,16.,3,"山居书屋    BOOKS",2,0],
		[-1.,-15.87,6.12,17.,2,"窑火    POTTERY",3,4],
		[13.,-12.26,5.63,15.,1,"云朵面包房    BAKERY",1,3],
		[28.6,-10.895,7.457,14.,3,"松野户外    OUTDOOR",0,1],
		[47.3,-13.11,7.617,16.,2,"山间花器    STUDIO",3,5],
		[62.4,-14.782,5.352,13.,1,"旅人手记    POST",2,0],
		[-60.,12.921,8.195,17.,3,"雪线    ALPINE",0,0],
		[-41.,16.173,6.211,15.,2,"柴火披萨    PIZZA",1,5],
		[-23.,13.31,8.299,15.,2,"上坡路    TRAILS",0,4],
		[-6.,14.979,6.335,15.,1,"山色    GALLERY",3,3],
		[12.8,18.376,8.145,17.,2,"初夏咖啡    CAFÉ",1,0],
		[31.,14.621,6.238,13.,1,"禾谷    BISTRO",1,2],
		[46.,12.599,6.514,16.,2,"星河文具    PAPER",2,1],
		[63.,14.976,7.104,16.,3,"骑行驿站    BIKE",0,3]]
	for i in rows.size():
		var row:Array=rows[i]
		_lodge(Vector3(row[0],0,row[1]),PI if row[1]>0. else .0,row[2],row[3],row[4],row[5],row[6],row[7])
		if i in [3,6,10,14]:_batch("Arcade"+str(i))
	for s:float in S:
		for i in 7:
			var pos:=Vector3((i-3)*23.558,0,s*(44.61+5.8*sin(i*2.683)))
			_lodge(pos,(PI if s>0. else 0.)+.067*sin(i),rng.randf_range(7.731,10.251),rng.randf_range(14.151,19.21),rng.randi_range(2,4),"",2,i)
		_batch("AlpineLodges"+str(s))

func _cafe()->void:
	# A gooseneck pot pours onto the paper cone. Liquids are rigged to the
	# moving spout in the stall frame, independent of the camera direction.
	_begin(Vector3(13,0,11.92))
	g.box("fir",Vector3(3.631,.953,.817),U*.5)
	g.box("plank",Vector3(3.796,.096,.986),U*.952)
	_body(U*.5,Vector3(3.796,1.,.986))
	_ao(U*.029,3.083,.927)
	for s:float in S:
		var base:=Vector3(1.745*s,0,.365)
		d.box("tie",Vector3(.082,2.914,.085),base+U*1.491)
		d.box("tie",Vector3(.082,2.601,.085),base+Vector3(0,1.327,-.794))
		d.box("metal",Vector3(.071,.105,1.686),base+Vector3(0,2.696,-.415),0,-.37)
	var pts:=[]
	var colours:={}
	for i in 25:
		var x:=(i-12)*.17
		var wave:=sin(i*PI*.5)
		pts.append([g._cur()*Vector3(x,3.081,.786),g._cur()*Vector3(x,2.887,.227),g._cur()*Vector3(x,2.718,-.362),g._cur()*Vector3(x,2.527,-.842),g._cur()*Vector3(x,2.396-.05*absf(wave),-.869)])
		if i%4>=2:colours[i]="ivory"
	Cloth.sew(d,pts,"wine",colours)
	d.box("pine",Vector3(2.082,.612,.055),Vector3(0,.491,-.426))
	_label("山谷手冲    BREW BAR",Vector3(0,.463,-.46),.159,"ffe1ac",PI)
	for i in 5:
		var root:=Vector3(-1.465+.163*i,1.,-.192)
		small.cyl("brass",.063,.063,.219,root,14)
		small.cyl("copper",.068,.068,.028,root+U*.211,14)
		small.cyl("paper",.064,.064,.088,root+U*.046,14)
	d.box("tie",Vector3(.837,.026,.511),Vector3(1.118,1.013,-.107))
	for i in 6:
		var base:=Vector3(.853+.262*(i%3),1.064,-.223+.228*floorf(i/3.))
		for j in 5:
			var a:=(j-2.)*.416
			small.blob("rustic" if j%2 else "gold",base+Vector3(.133*sin(a),.009*cos(a),.131*(cos(a)-.8)),Vector3(.043,.038,.04+.026*cos(a)),8,5)
	d.box("pane",Vector3(.798,.316,.478),Vector3(1.118,1.189,-.103))
	for s:float in S:
		for t:float in S:d.box("brass",Vector3(.012,.329,.012),Vector3(1.118+s*.396,1.188,-.103+t*.237))
	for i in 3:
		var base:=Vector3(.688,.034*i+1.,.22)
		small.cyl("ivory",.059,.041,.113,base,12)
		small.torus("paper",.058,.004,base+U*.112,Basis.IDENTITY,16,5)
	d.box("ink",Vector3(.304,.026,.306),Vector3(0,1.013,-.249))
	small.cyl("ivory",.063,.048,.117,Vector3(0,1.026,-.248),22)
	small.torus("ivory",.064,.007,Vector3(0,1.144,-.248))
	small.torus("ivory",.033,.009,Vector3(-.069,1.091,-.248),Basis(X,PI*.5),13,6)
	small.cyl("brass",.008,.008,.369,Vector3(.109,1.026,-.243),10)
	small.torus("brass",.072,.006,Vector3(0,1.291,-.248))
	small.cyl_between("brass",Vector3(.064,1.291,-.248),Vector3(.109,1.291,-.248),.008)
	small.cyl("paper",.088,.021,.115,Vector3(0,1.217,-.248),18)
	small.cyl("coffee",.079,.071,.019,Vector3(0,1.313,-.248),18)
	_end()
	add_child(jar)
	add_child(cup)
	add_child(stream)
	var pot:=Geo.new(m)
	pot.cyl("copper",.092,.126,.19,Vector3.ZERO,20)
	pot.cyl("brass",.094,.104,.021,U*.191,18)
	pot.blob("tie",U*.236,Vector3(.036,.031,.037))
	pot.torus("trim",.085,.014,Vector3(-.133,.112,0),Basis(X,PI*.5),20,7)
	var prev:=Vector3(.098,.046,0)
	for i in 13:
		var t:=(i+1.)/13.
		var next:=Vector3(.098+.245*t,.046+.219*smoothstep(.0,.94,t)-.037*t*t*t,0)
		pot.cyl_between("brass",prev,next,.012,8)
		prev=next
	_finish(pot,"Gooseneck",45.,true,jar)
	pot=Geo.new(m)
	pot.cyl("coffee",.059,.045,.018,Vector3.ZERO)
	_finish(pot,"Coffee",27.,false,cup)
	pot=Geo.new(m)
	pot.cyl("amber",.003,.004,1.,Vector3.ZERO,7)
	_finish(pot,"Drip",27.,false,stream)
	_drip(.0)
	_lamp(Vector3(13,2.38,11.527),3.7,1.216)
	for i in 7:
		var p:Array=[[5.,10.1],[8.92,12.383],[17.502,11.058],[21.47,13.367],[-37.,10.94],[-41.12,9.296],[-45.18,11.369]][i]
		var root:=Vector3(p[0],.035,p[1])
		_model("outdoor_table_chair_set_01",root,.968,.157*(i-3),64.)
		_tableset(root,.157*(i-3),i)
		if i%3!=0:_parasol(root,"wine" if i<4 else "pine")
	_terrace()
	_batch("CoffeeTerrace")

func _tableset(origin:Vector3,turn:float,index:int)->void:
	_begin(origin,turn)
	# Each GLB is centred on its chairs. Its actual table top is off-centre.
	_begin(Vector3(-.025,.826,.073))
	for s:float in S:
		var cup_at:=Vector3(.119*s,0.,.194*s)
		var ceramic:="ivory" if s>0. else "pine"
		small.cyl("ivory",.101,.079,.012,cup_at,15)
		small.cyl(ceramic,.062,.044,.075,cup_at+U*.011,16)
		small.torus(ceramic,.059,.004,cup_at+U*.086,Basis.IDENTITY,18,4)
		small.cyl("coffee",.055,.052,.012,cup_at+U*.069,15)
		small.torus(ceramic,.023,.006,cup_at+Vector3(.063*s,.048,0.),Basis(X,PI*.5),11,5)
		small.cyl_between("brass",cup_at+Vector3(.073,-.0,.0)*s+U*.012,cup_at+Vector3(.076,.015,.101)*s+U*(.015-.015*s),.004,5)
	var vase:=Vector3(-.181,0.,.033)
	small.cyl("patina",.028,.066,.146,vase,9)
	small.cyl("gold",.034,.031,.019,vase+U*.145,10)
	for j in 4:
		var a:=j*2.4
		var point:=vase+Vector3(.066*cos(a),.292+sin(a)*.044,.066*sin(a))
		small.cyl_between("leaf",vase+U*.107,point,.003,5)
		for k in 5:
			var theta:=k*TAU/5.
			small.blob("ivory" if index%2 else "petal",point+Vector3(.021*sin(theta),0,.021*cos(theta)),Vector3(.014,.011,.022),5,3)
		small.blob("amber",point+U*.009,Vector3(.012,.012,.012),6,3)
	if index%3!=2:
		small.box("paper",Vector3(.142,.008,.149),Vector3(.191,.007,-.064),.273)
		for i in 6:
			var a:=(i-2.5)*.342
			small.blob("rustic" if i%2 else "gold",Vector3(.191+.071*sin(a),.024,-.095+.051*cos(a)),Vector3(.022,.024,.019+.019*cos(a)),7,4)
	else:
		small.box("wine",Vector3(.136,.018,.215),Vector3(.191,.012,-.062),-.391)
		small.box("paper",Vector3(.137,.009,.214),Vector3(.192,.012,-.062),-.391)
	_end()
	_end()

func _menu(p:Vector3,angle:float,words:String)->void:
	_begin(p,angle)
	_body(U*.611,Vector3(.827,1.178,.481))
	for s:float in S:
		for t:float in S:
			d.box("fir",Vector3(.058,1.291,.059),Vector3(.381*s,.654,.136*t),0,-t*.193)
		d.box("plank",Vector3(.814,.069,.074),Vector3(0.,1.199,.033*s))
		d.box("plank",Vector3(.814,.07,.074),Vector3(0.,.241,.22*s))
		d.cyl_between("brass",Vector3(.383*s,.413,-.194),Vector3(.383*s,.413,.194),.014,6)
	d.box("ink",Vector3(.742,.932,.045),Vector3(0.,.722,.127),0,-.193)
	# The sign tilts with its easel.
	var label:=_label(words,Vector3(0.,.749,.155),.088,"ffecc8")
	label.rotate_object_local(X,-.193)
	label.visibility_range_end=27.
	_ao(U*.034,.638,.479)
	_end()

func _terrace()->void:
	_menu(Vector3(10.583,0.,10.281),PI+.182,"山谷手冲\nBREW BAR\n\n花香浅烘\n果香冰滴\n\n今日 · 可颂")
	_menu(Vector3(-39.413,0.,11.651),PI-.173,"柴火披萨\nPIZZA\n\n罗勒番茄\n山野蘑菇\n\n11 — 20")
	for x:float in [7.312,15.811,18.32]:
		_trough(Vector3(x,.237,15.297),2.142,.742,.433,true)
	# A stepped timber edge leaves a wide open aisle in front of the bar.
	for x:float in [8.241,16.712]:
		_trough(Vector3(x,.219,8.69),2.442,.548,.391,true)
	for x:float in [4.142,21.734]:
		_trough(Vector3(x,.274,14.215),.679,2.933,.481,true)
	# Return plates, grinder with hopper, towels and a slim menu card.
	var grinder:=Vector3(12.392,1.004,12.04)
	small.cyl("ink",.114,.131,.063,grinder,12)
	small.cyl("brass",.096,.082,.214,grinder+U*.06,14)
	small.cyl("pane",.131,.055,.177,grinder+U*.276,18)
	small.cyl("coffee",.111,.049,.134,grinder+U*.278,15)
	small.cyl("ink",.139,.133,.022,grinder+U*.451,15)
	for i in 5:small.cyl("ivory",.117,.089,.017,Vector3(12.891,1.001+.017*i,12.153),18)
	d.box("tie",Vector3(.293,.038,.139),Vector3(13.396,1.016,11.681))
	d.box("paper",Vector3(.238,.297,.018),Vector3(13.396,1.182,11.681),0,.034)
	_label("今日豆单\n日晒 · 花香\n水洗 · 柑橘",Vector3(13.396,1.179,11.664),.031,"412618",PI).visibility_range_end=9.
	for s:float in S:
		_hanging(Vector3(13.+s*1.74,2.182,11.207),.489,.736)
		_lamp(Vector3(13.+s*1.62,2.288,11.18),2.314,.716)

func _hanging(p:Vector3,wires:float,scale_x:float)->void:
	var rim:=.321*scale_x
	d.torus("copper",rim,.022,p,Basis.IDENTITY,14,4)
	d.cyl("rustic",rim,rim*.391,.257*scale_x,p-U*.257*scale_x,12)
	d.cyl("coffee",rim*.931,rim*.935,.029,p-U*.019,12)
	for j in 3:
		var a:=TAU*j/3.
		d.cyl_between("metal",p+U*wires,p+Vector3(sin(a),0.,cos(a))*rim,.012,5)
	for j in 9:
		var a:=TAU*j/9.
		var loc:=p+Vector3(.201*sin(a),-.016,.201*cos(a))*scale_x
		var xf:=Basis(U,a)*Basis.from_scale(Vector3.ONE*scale_x*(.344+sin(j)*.062))
		boxes.append(g._cur()*Transform3D(xf,loc))

func _chapel_square()->void:
	# Stone flower beds frame the square without taking over the bell rope or aisle.
	for loc:Vector3 in [Vector3(-23.843,.251,-10.976),Vector3(-11.897,.251,-14.277),Vector3(-19.246,.251,-6.83)]:
		_trough(loc,3.073,.981,.428,true)
	for sign_x:float in S:
		var x:=-17.+sign_x*2.414
		var p:=Vector3(x,0.,-14.361)
		d.cyl("granite",.354,.418,.304,p,10)
		d.cyl("rustic",.498,.258,.414,p+U*.252,15)
		d.torus("copper",.496,.026,p+U*.666,Basis.IDENTITY,17,4)
		_body(p+U*.342,Vector3(.843,.659,.843))
		for i in 11:
			var a:=i*2.399
			var pos:=p+Vector3(.284*sin(a),.653,.284*cos(a))
			boxes.append(Transform3D(Basis(U,a)*Basis.from_scale(Vector3.ONE*(.472-.111*cos(a))),pos))
	for x:float in [-24.152,-18.475]:
		var dir:=signf(x+21.3)
		d.cyl_between("metal",Vector3(x-dir*.962,4.089,-11.801),Vector3(x,4.089,-11.462),.043,6)
		d.cyl_between("metal",Vector3(x-dir*.839,3.53,-11.801),Vector3(x-dir*.137,4.089,-11.463),.029,6)
		_hanging(Vector3(x,3.352,-11.462),.746,1.189)
	for x:float in [-31.,-8.,2.,24.,38.,54.,70.]:
		for s:float in S:
			var p:=Vector3(x,3.076,s*5.74)
			d.cyl_between("metal",p-X*.633,p+X*.633,.033,7)
			for a:float in S:
				d.cyl_between("metal",p-U*.434,p+X*a*.534,.022,6)
				_hanging(p+Vector3(.577*a,-.579,.0),.59,.836)
	for x:float in [-14.842,-12.67]:
		g.box("granite",Vector3(.414,.543,.411),Vector3(x,.274,-15.073))
		d.cyl("frame",.092,.132,2.403,Vector3(x,.534,-15.07),10)
		d.box("metal",Vector3(.138,.14,.879),Vector3(x,2.839,-14.837))
		d.cyl("paper",.184,.138,.393,Vector3(x,2.304,-14.539),6)
		d.cyl("brass",.071,.22,.188,Vector3(x,2.681,-14.539),6)
		d.cyl("metal",.152,.113,.081,Vector3(x,2.255,-14.539),6)
		_lamp(Vector3(x,2.467,-14.307),3.1,1.26)

func _model(key:String,p:Vector3,h:float,a:float,r:float)->void:
	var item:Node3D=host.yard.model(self,key,p,h,a,-1,r)
	var size:Vector3=item.get_meta("span")
	_body(p+U*size.y*.5,size*Vector3(.91,1.,.91),a)
	_ao(p,maxf(size.x,size.z)*.751,maxf(size.x,size.z)*.607)

func _parasol(p:Vector3,colour:String)->void:
	d.cyl("plank",.033,.043,2.831,p,10)
	d.sphere("brass",.071,p+U*2.873)
	for i in 12:
		var mat:=colour if i%3 else "ivory"
		var a:=i*TAU/12.
		var b:=(i+1)*TAU/12.
		var v:=Vector3(cos(a),0,sin(a))
		var w:=Vector3(cos(b),0,sin(b))
		var x:=p+v*1.618+U*2.108
		var y:=p+w*1.618+U*2.108
		var u:=p+v*.534+U*2.549
		var t:=p+w*.534+U*2.549
		d.tri(mat,p+U*2.827,u,t)
		d.quad(mat,u,x,y,t)
		d.quad(mat,x,x-U*.15,y-U*.15,y)
		small.cyl_between("metal",p+U*2.761,x,.013,5)
		small.cyl_between("metal",p+U*1.983,p+v*.959+U*2.363,.012,5)

func _pour()->String:
	if busy:return "等最后几滴萃完，就能喝了。"
	busy=true
	var tw:=create_tween()
	tw.tween_method(_drip,.0,1.,3.3)
	tw.tween_callback(func():busy=false)
	host.sound("pour",O+COFFEE)
	return "热水慢慢绕着滤杯打圈，闻到了果香和坚果味。"

func _drip(t:float)->void:
	var lift:=smoothstep(.0,.19,t)*(1.-smoothstep(.779,1.,t))
	var tilt:=smoothstep(.168,.31,t)*(1.-smoothstep(.668,.812,t))
	jar.rotation.z=-.52*tilt
	jar.position=Vector3(12.537+.052*lift+.02*tilt*sin(21.*t),1.002+.423*lift,11.672+.022*tilt*cos(21.*t))
	var tip:=jar.transform*Vector3(.343,.228,.0)
	var p:=Vector3(13.,1.332,11.672)
	stream.position=p
	stream.visible=tilt>.607
	stream.basis=Basis(Quaternion(U,(tip-p).normalized()))*Basis.from_scale(Vector3(1.,maxf(.001,tip.distance_to(p)),1.))
	cup.position=Vector3(13.,1.029+.092*smoothstep(.262,.893,t),11.672)

func _pergola()->void:
	# The shade walk frames the side of the church square. A real opening
	# through the trellis also connects the street to the hotel lane.
	_begin(Vector3(-29.914,0,-17.552))
	for sign_x:float in S:
		for sign_z:float in S:
			var post:=Vector3(2.055*sign_x,0,4.184*sign_z)
			_body(post+U*1.671,Vector3(.496,3.359,.496))
			d.box("granite",Vector3(.496,.796,.496),post+U*.398)
			d.box("tie",Vector3(.207,2.657,.207),post+U*2.061)
			d.box("fir",Vector3(.154,1.537,.152),post+Vector3(0,2.731,-.487*sign_z),0,sign_z*.797)
			d.box("fir",Vector3(.154,1.315,.152),post+Vector3(-.414*sign_x,2.829,0),0,0,-sign_x*.797)
			d.box("copper",Vector3(.223,.162,.224),post+U*.888)
			_ao(post+U*.041,.857,.781)
		g.box("tie",Vector3(.216,.229,9.724),Vector3(2.055*sign_x,3.306,0))
		for j in 3:
			var p:=Vector3(2.046*sign_x,2.348,-2.935+j*2.935)
			d.cyl("metal",.019,.019,.937,p,7)
			d.torus("copper",.284,.024,p,Basis.IDENTITY,14,5)
			d.cyl("rustic",.274,.123,.221,p-U*.218,12)
			for k in 8:
				var a:=k*TAU/8.
				var loc:=p+Vector3(.133*sin(a),.011,.133*cos(a))
				boxes.append(g._cur()*Transform3D(Basis(U,a)*Basis.from_scale(Vector3.ONE*rng.randf_range(.241,.397)),loc))
		for z:float in [-2.035,2.035]:_trough(Vector3(2.043*sign_x,.253,z),.691,3.443,.452,true)
	for k in 21:
		var z:=(k-10)*.465
		d.box("plank",Vector3(5.179,.162,.129),Vector3(0,3.512,z))
		for s:float in S:d.box("frame",Vector3(.339,.063,.117),Vector3(s*2.411,3.402,z),0,0,.226*s)
	_end()
	for spot in [Vector3(68.5,0,-7.85),Vector3(-12.981,0,7.9)]:
		_begin(spot,PI*.5)
		_body(U*1.44,Vector3(.201,2.881,.201))
		d.cyl("metal",.067,.092,3.014,Vector3.ZERO,10)
		d.cyl("brass",.147,.142,.107,U*3.014)
		for j in 2:
			var y:=2.734-.479*j
			d.box("pine",Vector3(2.612,.406,.092),Vector3(0,y,.14))
			for s:float in S:d.box("gold",Vector3(2.605,.019,.024),Vector3(0,y+s*.181,.192))
			_label("↑    观景缆车   LIFT" if j==0 else "山谷礼堂    CHAPEL",Vector3(0,y,.203),.197)
		_end()

func _furniture()->void:
	_pergola()
	_chapel_square()
	var prev:=Vector3.ZERO
	for i in 9:
		var x:float=[-65.,-47.,-31.,-8.,2.,24.,38.,54.,70.][i]
		for s:float in S:
			var p:=Vector3(x,0,5.73*s)
			_body(p+U*1.475,Vector3(.335,2.95,.335))
			d.cyl("metal",.074,.115,4.91,p,9)
			d.cyl("metal",.158,.219,.672,p,9)
			d.cyl("brass",.152,.187,.122,p+U*.651,9)
			d.cyl("metal",.32,.081,.258,p+U*4.377,6)
			d.cyl("lamp",.268,.214,.48,p+U*4.591,6)
			d.cyl("metal",.059,.366,.292,p+U*5.069,6)
			d.sphere("brass",.086,p+U*5.376,1.,8,4)
			for j in 6:
				var radial:=Vector3(sin(j*TAU/6),0,cos(j*TAU/6))
				d.cyl_between("metal",p+radial*.214+U*4.59,p+radial*.273+U*5.082,.018,5)
			if (i+(1 if s>0. else 0))%2==0:_lamp(p+U*4.713,7.7,2.43)
			if i%3!=2:
				var u:=p+Vector3(0,4.219,.836*s)
				d.cyl_between("metal",p+U*4.219,u+Z*.661*s,.026)
				var points:=[]
				for k in 9:
					var col:=[]
					for j in 8:
						col.append(u+Vector3(.087*sin(.79*k+.216*j),-.267*j-.069*absf(sin(.395*k)),.129*(k-4)))
					points.append(col)
				Cloth.sew(d,points,"gold" if s<0 else "wine",{0:"ivory",7:"ivory"})
				_label("太\n舞",u+Vector3(.118,-.877,0),.439,"ffeed4",PI*.5)
			if i>0:
				_chain(Vector3(prev.x,4.268,prev.z*s),p+U*4.268,.653)
		if i in [0,2,5,7,8]:_chain(Vector3(x,4.387,-5.73),Vector3(x,4.387,5.73),.728)
		prev=Vector3(x,4.268,5.73)
	for p in [Vector3(-61,0,-6),Vector3(-43,0,-5.411),Vector3(-26.,0,-6.438),Vector3(-4.,0,-6.727),Vector3(9.,0,-6.09),Vector3(33.,0,-5.648),Vector3(49.,0,-6.281),Vector3(64.,0,-6.115),Vector3(-53.,0,5.89),Vector3(-35.,0,5.991),Vector3(-16.,0,5.919),Vector3(6.,0,5.716),Vector3(19.,0,6.049),Vector3(30.,0,6.352),Vector3(43.,0,5.998),Vector3(59.,0,5.965),Vector3(80.,0,6.94),Vector3(80.,0,-6.94)]:
		_trough(p+U*.306,3.452,1.087,.584,true)
	for p in [Vector3(-29.,.042,-8.1),Vector3(-14.,.042,-6.611),Vector3(4.,.037,-7.14),Vector3(-19.,.033,6.349),Vector3(28.,.036,8.463),Vector3(66.,.036,6.949)]:
		_model("painted_wooden_bench",p,.891,PI if p.z>0 else .0,74.)
	for p in [Vector3(-59.,0.,-9.773),Vector3(32.399,0.,-8.562),Vector3(-24.62,0.,9.57)]:
		_begin(p)
		_body(U*.587,Vector3(2.689,1.173,.739))
		_ao(U*.033,2.159,.758)
		for s:float in S:
			for t:float in S:d.box("plank",Vector3(.075,1.233,.061),Vector3(1.302*s,.611,.169*t),0,-.221*t)
			d.box("plank",Vector3(2.786,.163,.074),Vector3(0,1.111,.119*s))
		for j in 12:
			var x:=(j-5.5)*.185
			var surface:String=["wine","gold","pine","ivory","cobalt","wine"][j>>1]
			var ht:=1.679+.141*sin(float(j>>1)*3.47)
			d.box(surface,Vector3(.106,ht,.031),Vector3(x,.5*ht,.047),0,-.136)
			d.box(surface,Vector3(.106,.247,.031),Vector3(x,ht+.092,-.025),0,.43)
			d.box("ink",Vector3(.111,.358,.112),Vector3(x,.716,.149),0,-.136)
			small.box("ivory",Vector3(.107,.077,.039),Vector3(x,ht-.194,-.04),0,-.136)
		_end()
	_batch("Promenade")

func _chain(start:Vector3,end:Vector3,drop:float)->void:
	var n:=ceili(start.distance_to(end)*1.073)
	var last:=start
	for i in range(1,n+1):
		var t:=float(i)/n
		var p:=start.lerp(end,t)-U*4.*drop*t*(1.-t)
		d.cyl_between("metal",last,p,.012,5)
		last=p
		if i!=n:
			d.cyl("metal",.026,.041,.107,p-U*.107,6)
			d.blob("lamp",p-U*.159,Vector3(.064,.084,.064),6,4)

func _trough(p:Vector3,w:float,z:float,h:float,public_space:bool)->void:
	d.box("granite" if public_space else "plank",Vector3(w,h,z),p)
	d.box("ashlar" if public_space else "frame",Vector3(w+.069,.065,z+.064),p+U*h*.5)
	d.box("coffee",Vector3(w-.112,.032,z-.106),p+U*(h*.5+.032))
	if public_space:
		_body(p,Vector3(w,h,z))
		_ao(p-U*(p.y-.039),w*.802,z*1.223)
	var tr:=g._cur()
	for i in maxi(8,int(w*z*9.)):
		var root:=p+Vector3((rng.randf()-.5)*(w-.151),h*.5+.039,(rng.randf()-.5)*(z-.141))
		var height:=rng.randf_range(.212,.499) if public_space else rng.randf_range(.142,.255)
		boxes.append(tr*Transform3D(Basis(U,rng.randf()*TAU)*Basis.from_scale(Vector3.ONE*height),root))

func _many(mesh:Mesh,poses:Array,lo:float,hi:float,title:String)->void:
	if poses.is_empty():return
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=poses.size()
	var extent:=mesh.get_aabb()
	var bounds:AABB=poses[0]*extent
	for i in poses.size():
		mm.set_instance_transform(i,poses[i])
		bounds=bounds.merge(poses[i]*extent)
	mm.custom_aabb=bounds
	var node:=MultiMeshInstance3D.new()
	add_child(node)
	node.name=title
	node.multimesh=mm
	node.visibility_range_begin=lo
	node.visibility_range_begin_margin=3. if lo>0. else .0
	node.visibility_range_end=hi
	node.visibility_range_end_margin=5.
	if lo>0. or hi<77.:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _tree(p:Vector3,kind:String,k:float)->void:
	var key:=kind+str(rng.randi()%2)
	if not plantings.has(key):plantings[key]=[]
	var frame:=Basis(U,rng.randf()*TAU)*Basis.from_scale(Vector3(k,k*rng.randf_range(.931,1.15),k))
	plantings[key].append(Transform3D(frame,p-U*.03))
	if kind!="shrub":
		_body(p+U*1.342,Vector3(.35*k,2.672,.35*k))
		_ao(p+U*.043,1.433*k,1.461*k)

func _plant()->void:
	for p in [Vector3(-68.,0,-7.1),Vector3(-51.,0,-7.9),Vector3(-33.2,0,-10.74),Vector3(-26.3,0,-12.33),Vector3(-9.,0,-14.),Vector3(1.,0,-8.1),Vector3(21.,0,-6.9),Vector3(40.913,0,-9.592),Vector3(56.,0,-8.2),Vector3(72.219,0,-11.3),Vector3(-68.,0,8.),Vector3(-50.5,0,8.),Vector3(-31.,0,11.),Vector3(-12.9,0,8.59),Vector3(-.1,0,7.11),Vector3(24.9,0,11.1),Vector3(39.1,0,9.3),Vector3(54.,0,9.3),Vector3(72.12,0,12.8)]:
		_tree(p,"blossom" if rng.randf()>.75 else "round",rng.randf_range(.721,1.084))
	for s:float in S:
		for i in 23:
			var p:=Vector3(-83.+i*7.871,0,s*rng.randf_range(74.821,91.873))
			_tree(p,"pine" if i%4 else "round",rng.randf_range(.812,1.519))
			for j in 3:_tree(p+Vector3(rng.randf_range(-2.,2.),0,-s*rng.randf_range(1.,4.)),"shrub",rng.randf_range(.63,1.252))
		for i in 10:
			var p:=Vector3(-64.291+14.657*i,0,35.779*s)
			if p.distance_to(CHAPEL)<14. or (s>0. and absf(p.x-12.8)<9.):continue
			_tree(p,"pine",rng.randf_range(.861,1.279))
		for i in 13:
			_tree(Vector3(rng.randf_range(82.147,99.096),0,s*(9.844+i*4.853)),"round" if i%3==0 else "pine",rng.randf_range(.872,1.474))
	var db:Resource=load("res://assets/crown/boughs.res")
	for key:String in plantings:
		var kind:=key.left(-1)
		var meshes:Array=db.get_meta(kind)[int(key.right(1))]
		_many(meshes[0],plantings[key],.0,115.,"Summer"+key)
		_many(meshes[1],plantings[key],115.,734.,"Distant"+key)
	preload("res://scripts/taiwoo_flowers.gd").new().fill(self,boxes)
	# Sparse botanical accents in the closest planters. The procedural
	# flower clusters carry the colour all the way down the street.
	var kinds:=["detail/flower_gazania","detail/fern_02"]
	for i in kinds.size():
		var item:Node3D=host.yard.model(self,kinds[i],Vector3.ZERO,1.,0.,4 if i==0 else 0,44.)
		var part:=item.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		var xf:=part.transform
		var ancestor:=part.get_parent()
		while ancestor!=self:
			if ancestor is Node3D:xf=ancestor.transform*xf
			ancestor=ancestor.get_parent()
		var poses:=[]
		for j in range(i*9,boxes.size(),41):
			var p:=boxes[j].origin
			if absf(p.x)<51. and p.y<1.72:poses.append(boxes[j]*xf)
		_many(part.mesh,poses,.0,51.,"Baskets"+str(i))
		item.free()
	boxes.clear()
	plantings.clear()
