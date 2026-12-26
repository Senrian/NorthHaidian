extends Node3D
## Three small, independently culled additions to the original baked interiors.
## The host owns interaction prompts, seating and all changes to the player.
const L:=Vector3(54.,.85,-36.)
const A:=Vector3(0.,1.25,-32.)
const X:=Vector3(36.,.85,44.)
const BOOK:=Vector3(55.715,1.634,-34.40)
const LAMP:=Vector3(56.,1.635,-34.8)
const DESK:=Vector3(31.84,.873,44.4)
const STAGE:=Vector3(0.,2.272,-40.32)
const LETTERING:=preload("res://scripts/scene_lettering.gd")
const INK_SURFACES:=["spread0","spread1","spread2","recital","plaque","chalk0","chalk1","ticket","ticket_clean","clock","score"]
const CTRL:=Vector3(1.415,2.27,-26.28)
const TITLES:=["老馆的绿灯","大礼堂的穹顶","学堂里的制图课"]
const NOTES:=[
	"拉一下灯链，黄铜底座在桌上留下一小圈光。沿着书桌望过去，绿灯一盏接一盏，像给每个人划出了一块安静的地方。\n\n老馆东翼于 1919 年落成。如今阅览室里的绿色台灯和长桌，仍延续着老一辈读者记忆里的模样。",
	"走到草坪尽头，在速写本上先画一条水平线，再标出四根柱子的位置。顺着它们向上画三角形的山花，最后才是穹顶。\n\n大礼堂于 1921 年落成。下次经过舞台，抬头找找那方写着「人文日新」的匾。",
	"把纸的下沿与丁字尺对齐，在中间画出一条细细的垂线。画完第一根柱子，再从另一侧反推一下，就知道开间有没有画偏。\n\n清华学堂曾经设有制图教室。到学堂门厅去，试试转动桌上的建筑模型，看看图纸里的侧面藏在什么地方。"
]
var hub
var library:=Node3D.new()
var auditorium:=Node3D.new()
var studio:=Node3D.new()
var mats:Dictionary
var lamp:SpotLight3D
var lit:=true
var sheet:=0
var book_faces:Array[Node3D]=[]
var flap:Node3D
var turning:=false
var chalk:MeshInstance3D
var chalk_index:=0
var model:Node3D
var swivel:Tween
var beam:Array[SpotLight3D]=[]
var keys:Array[Node3D]=[]
var music:AudioStreamPlayer3D
var cue:Tween
var live:=false
var key_number:=-1
var status:StandardMaterial3D
var rng:=RandomNumberGenerator.new()
var seal:Node3D
var seal_rest:Vector3
var stamping:=false
var clean_card:MeshInstance3D

static func install(host)->void:
	if host.has_node("CampusInteriors"):return
	var module:=new()
	module.name="CampusInteriors"
	module.hub=host
	host.add_child(module)
	module._build()

func _build()->void:
	_fix_legacy_kiosk()
	library.name="ReadingRoom"
	auditorium.name="RecitalHall"
	studio.name="DrawingStudio"
	for room in [library,auditorium,studio]:add_child(room)
	mats=hub.mats.d.duplicate()
	rng.seed=90942
	_finish("bronze","b8894b",.29,.68)
	_finish("jade","14573b",.18,.13)
	_finish("green_lit","1a8450",.17,.13,.28)
	_finish("opal","fceed0",.3,.07,1.4)
	_finish("opal_lit","fceed0",.3,.07,1.4)
	_finish("pull","ac7a35",.29,.75)
	_finish("ivory","f3e6ce",.33)
	_finish("sheet","deca9f",.81)
	_finish("saffron","cb8b37",.51)
	_finish("blackwood","211918",.22,.21)
	_finish("polish","101013",.15,.27)
	_finish("felt","85312b",.93)
	_finish("wine","6d1820",.86)
	_finish("mahogany","613c24",.4)
	_finish("nail","504533",.43,.56)
	_finish("indicator","fad987",.35,0.,1.3)
	status=mats.indicator
	_finish("china","eee9da",.21)
	_finish("tea","753814",.095)
	_finish("cobalt","1d406d",.31)
	_finish("crimson","a31d1f",.68)
	_contact_material()
	for key in ["spread0","spread1","spread2","walnut","recital","plaque","chalk0","chalk1","ticket","ticket_clean","clock","score","print0","print1","print2"]:
		var image:=Image.new()
		var err:=image.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://assets/campus_"+key+".bin"))
		if err!=OK:
			mats[key]=mats.sheet
			continue
		image.generate_mipmaps()
		var texture:=ImageTexture.create_from_image(image)
		if key in INK_SURFACES:
			mats[key]=LETTERING.printed_material(texture)
			continue
		var surface:=_finish(key,"ffffff",.76)
		if key=="walnut":
			surface.albedo_color=Color("bd9b80")
			surface.roughness=.512
		surface.albedo_texture=texture
		surface.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		surface.cull_mode=BaseMaterial3D.CULL_DISABLED
	_library()
	_auditorium()
	_studio()
	hub.action("campus_stamp",seal_rest+Vector3.UP*.049,2.27,"在阅览卡上盖章",_stamp)
	_process(0.)

func _finish(id:String,hex:String,rough:float,metal:=0.,glow:=0.)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(hex)
	mat.metallic=metal
	mat.roughness=rough
	if glow>0.:
		mat.emission_enabled=true
		mat.emission=mat.albedo_color
		mat.emission_energy_multiplier=glow
	mats[id]=mat
	return mat

func _process(_dt:float)->void:
	var p:Vector3=hub.player.position
	library.visible=p.distance_squared_to(L)<2500.
	auditorium.visible=p.distance_squared_to(A)<2500.
	studio.visible=p.distance_squared_to(X)<2500.
	if live:
		if not auditorium.visible:
			_play(false)
			return
		var quiet:bool=hub.ambience.muted or hub.ambience.aerial or not hub.ambience.is_processing()
		music.volume_db=-80. if quiet else -7.
		var t:=music.get_playback_position()
		var next:=floori(t/.72)
		if next!=key_number:
			key_number=next
			var notes:=[0,4,6,4,2,4,5,2,6,2,4,3,1,0,6,3,4,0,4,6,5,4,2,0,1,3,6,4,2,6,4,2]
			if next>=0 and next<notes.size():
				var k:=keys[notes[next]]
				var strike:=create_tween()
				strike.tween_property(k,"position:y",-.008,.045)
				strike.tween_property(k,"position:y",0.,.34)

# Old bakes carried two unbalanced kiosk transforms into the auditorium
# and eastern campus. Rebase only that mesh, leaving its material slots and
# the existing, correctly positioned physics shapes and signs intact.
func _fix_legacy_kiosk()->void:
	var prop:MeshInstance3D=hub.world.get_node_or_null("Props/YmyGateProps")
	if not prop or not prop.mesh or prop.mesh.get_aabb().end.x< -180.:return
	var first:=Transform3D(Basis(Vector3.UP,PI),Vector3(-219.2,0.,-45.6))
	var second:=Transform3D(Basis.IDENTITY,Vector3(-219.2,0.,-14.4))
	var one:=first.affine_inverse()
	var two:=(first*second).affine_inverse()
	var repaired:=ArrayMesh.new()
	for i in prop.mesh.get_surface_count():
		var a:=prop.mesh.surface_get_arrays(i)
		var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var tan4=a[Mesh.ARRAY_TANGENT]
		for j in verts.size():
			var pos:=verts[j]
			if pos.x< -10.:continue
			var xf:=one if pos.x<10. else two
			verts[j]=xf*pos
			normals[j]=xf.basis*normals[j]
			if tan4!=null:
				tan4[4*j]*=-1.
				tan4[4*j+2]*=-1.
		a[Mesh.ARRAY_VERTEX]=verts
		a[Mesh.ARRAY_NORMAL]=normals
		a[Mesh.ARRAY_TANGENT]=tan4
		repaired.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		repaired.surface_set_material(i,prop.mesh.surface_get_material(i))
	prop.mesh=repaired

func _spot(room:Node3D,origin:Vector3,target:Vector3,hue:Color,energy:float,reach:float,angle:float)->SpotLight3D:
	var light:=SpotLight3D.new()
	light.position=origin
	light.spot_range=reach
	light.spot_angle=angle
	light.spot_attenuation=1.27
	light.spot_angle_attenuation=.73
	light.light_energy=energy
	light.light_color=hue
	light.light_specular=.55
	light.shadow_enabled=false
	room.add_child(light)
	light.look_at(target,Vector3.UP if absf((target-origin).normalized().y)<.96 else Vector3.FORWARD)
	return light

func _body(room:Node3D,center:Vector3,size:Vector3)->void:
	var body:=StaticBody3D.new()
	body.position=center
	var shape:=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	body.add_child(shape)
	room.add_child(body)

func _sit(eye:Vector3,target:Vector3)->String:
	hub.sit(eye,target)
	return ""

func _book_stack(g:Geo,point:Vector3,count:int)->void:
	_shadow(g,point,.139,.173)
	for n in count:
		var w:=rng.randf_range(.144,.183)
		var l:=rng.randf_range(.212,.264)
		var h:=rng.randf_range(.023,.043)
		var color:String=["book_red","book_dark","book_ochre","book_blue","book_brown","book_green"][rng.randi_range(0,5)]
		g.push_tr(point,rng.randf_range(-.26,.25))
		g.box("sheet",Vector3(w-.009,h-.006,l-.008),Vector3(0,h*.5,0))
		for y in [.002,h-.002]:
			g.box(color,Vector3(w,.004,l),Vector3(0,y,0))
		g.box(color,Vector3(.009,h,l),Vector3(-w*.5,h*.5,0))
		for z in [-.39,.39]:
			g.box("bronze",Vector3(.01,h+.0005,.003),Vector3(-w*.5,h*.5,z*l))
		g.box("bronze",Vector3(.051,.001,.078),Vector3(.014,h+.0006,-.016))
		g.box(color,Vector3(.046,.001,.073),Vector3(.014,h+.0012,-.016))
		g.pop()
		point.y+=h+.001

func _lamp(g:Geo,at:Vector3,hero:bool)->void:
	g.push_tr(at)
	_shadow(g,Vector3.UP*.002,.214,.182)
	g.cyl("bronze",.126,.136,.019,Vector3.ZERO,24)
	g.cyl("blackwood",.121,.128,.016,Vector3.UP*.017,24)
	g.cyl("bronze",.045,.112,.027,Vector3.UP*.033,24)
	for y:float in [.065,.085,.256,.282]:
		g.cyl("bronze",.036,.037,.009,Vector3.UP*y,14)
	g.cyl("bronze",.013,.029,.978*.27,Vector3.UP*.056,16)
	for side:float in [-1.,1.]:
		g.cyl_between("bronze",Vector3(0,.265,0),Vector3(.223*side,.295,0),.008,10)
		g.cyl_between("bronze",Vector3(.223*side,.295,0),Vector3(.223*side,.357,0),.008,10)
		g.cyl_between("bronze",Vector3(.207*side,.358,0),Vector3(.235*side,.358,0),.019,12)
		g.blob("jade",Vector3(.202*side,.369,0),Vector3(.016,.121,.136),12,6)
	# Enamel shade and brass lip hide the square lamp of the original model.
	var shade:="green_lit" if hero else "jade"
	_shade(g,shade)
	for s in [-1.,1.]:g.box("bronze",Vector3(.416,.009,.011),Vector3(0,.304,s*.135))
	g.box("opal_lit" if hero else "opal",Vector3(.356,.032,.174),Vector3(0,.295,0))
	var chain:=Vector3(.151,.29,.063)
	g.cyl_between("pull",chain,chain-Vector3.UP*.172,.0019,6)
	g.blob("bronze",chain-Vector3.UP*.172,Vector3(.008,.014,.008),8,4)
	g.pop()

func _library()->void:
	hub.zone("campus_library",AABB(Vector3(36.52,.72,-44.5),Vector3(34.96,4.86,18.03)))
	hub.add_stop("campus_library","老图书馆 · 阅览室",Vector3(54.32,.85,-32.92),Vector3(55.78,1.76,-34.44),"试试绿灯的拉链，翻开桌上的《清华园写生簿》，或在长桌旁坐一会儿。")
	var g:=Geo.new(mats)
	for sx:float in [-8.6,-3.,3.,8.6]:
		for z:float in [-3.6,1.2,5.6]:
			var t:=Vector3(54.+sx,1.633,-36.+z)
			g.box("walnut",Vector3(4.018,.009,1.356),t-Vector3.UP*.003)
			for side in [-1.,1.]:
				_lamp(g,t+Vector3(side,0.,0.),sx==3. and z==1.2 and side<0.)
				g.box("bronze",Vector3(3.88,.001,.004),t+Vector3(0,.003,side*.63))
				g.box("mahogany",Vector3(3.8,.077,.041),t+Vector3(0,-.082,side*.55))
			_book_stack(g,t+Vector3(.43,.004,-.31),rng.randi_range(1,4))
			if rng.randf()>.35:_book_stack(g,t+Vector3(1.64,.004,.29),rng.randi_range(1,3))
			if sx!=3. or z!=1.2:
				if rng.randf()>.47:
					g.push_tr(t+Vector3(-1.25,.004,.366),rng.randf_range(-.18,.12))
					g.card("spread"+str(rng.randi_range(0,2)),Vector3.UP*.005,Vector3.RIGHT,Vector3.FORWARD,.201,.134)
					g.box("book_brown",Vector3(.412,.006,.28),Vector3.ZERO)
					g.pop()
			# Curved back rails and turned finials on the original chairs.
			for side in [-1.,1.]:
				for k in [-1,0,1]:
					var back:=t+Vector3(k*1.3,.258,side*1.113)
					g.cyl_between("mahogany",back-Vector3.RIGHT*.247,back+Vector3.RIGHT*.247,.021,8)
					for j in [-1.,1.]:
						var q:=back+Vector3(j*.231,0,0)
						g.cyl_between("mahogany",q,q-Vector3.UP*.544,.018,7)
						g.sphere("bronze",.023,q,1.,8,4)
	for sx in [-1.,1.]:
		for i in 6:
			var x:float=54.+sx*(2.14+i*.93)
			var y:=2.24
			var z:=-44.34
			g.box("mahogany",Vector3(.88,1.36,.095),Vector3(x,y,z))
			for n in 4:
				var pt:=Vector3(x,y-.48+n*.32,z+.073)
				g.box("walnut",Vector3(.837,.284,.094),pt)
				g.box("bronze",Vector3(.20,.078,.016),pt+Vector3.BACK*.053)
				g.box("sheet",Vector3(.168,.05,.017),pt+Vector3.BACK*.054)
				g.cyl_between("bronze",pt+Vector3(-.087,-.074,.088),pt+Vector3(.087,-.074,.088),.009)
				for j in [-1,1]:g.cyl_between("bronze",pt+Vector3(.087*j,-.074,.041),pt+Vector3(.087*j,-.074,.089),.01)
	g.push_tr(BOOK)
	g.box("book_brown",Vector3(.477,.016,.329),Vector3.UP*.011)
	g.box("sheet",Vector3(.462,.024,.315),Vector3.UP*.029)
	g.box("wine",Vector3(.014,.002,.396),Vector3(.008,.042,.040))
	g.cyl_between("saffron",Vector3(.277,.009,.125),Vector3(.322,.009,-.081),.005,7)
	g.cyl_between("nail",Vector3(.322,.009,-.081),Vector3(.325,.009,-.096),.003)
	g.pop()
	_stationery(g)
	g.commit(library,"WalnutReadingDesks")
	for i in 3:
		var page:=Geo.new(mats)
		for s in [-1.,1.]:
			var half:=Rect2(0. if s<0 else .5,0,.5,1)
			page.card("spread"+str(i),Vector3(.115*s,.048,0),Vector3(1,.035*s,0),Vector3.FORWARD,.115,.154,half)
		var face:=page.commit(library,"Sketchbook"+str(i),false)
		face.position=BOOK
		face.visible=i==0
		book_faces.append(face)
	var leaf:=Geo.new(mats)
	leaf.card("spread0",Vector3(.114,0.,0.),Vector3.RIGHT,Vector3.FORWARD,.114,.154,Rect2(.5,0,.5,1))
	flap=leaf.commit(library,"TurningLeaf",false)
	flap.position=BOOK+Vector3.UP*.056
	flap.visible=false
	lamp=_spot(library,LAMP+Vector3(0,.267,.052),BOOK+Vector3.RIGHT*.154,Color("ffda94"),.847,1.02,67.)
	_spot(library,Vector3(54.,4.74,-40.2),Vector3(54.,3.47,-44.3),Color("ffd49c"),2.8,6.,44.)
	hub.action("campus_lamp",LAMP+Vector3.UP*.387,2.85,"拉链关灯",_switch)
	hub.action("campus_book",BOOK+Vector3.UP*.048,2.55,"翻阅《清华园写生簿》",_read)
	hub.action("campus_reader",Vector3(57.,1.49,-33.88),2.05,"坐到阅览桌旁",_sit.bind(Vector3(57.,2.09,-33.88),Vector3(55.71,1.71,-34.43)))
	hub.action("campus_archive",Vector3(51.86,2.25,-44.18),2.6,"查阅馆藏目录",_catalog)

func _catalog()->String:
	hub.sound("paper",Vector3(51.86,2.25,-44.18))
	hub.note("阅览室目录卡","TU244.3    校园建筑速写\n\n《清华园写生簿》    三幅立面习作\n阅览位置    中央走廊东侧第二张长桌，绿灯下。\n\n从入口走来，向右数到第二排。书里夹着一条红丝带，读完记得留在桌上。")
	return ""

func _switch()->String:
	lit=not lit
	lamp.visible=lit
	mats.green_lit.emission_enabled=lit
	mats.opal_lit.emission_enabled=lit
	mats.opal_lit.albedo_color=Color("fceed0") if lit else Color("84796a")
	mats.green_lit.albedo_color=Color("1a8450") if lit else Color("0e3527")
	hub.sound("click",LAMP)
	hub.label("campus_lamp","拉链关灯" if lit else "拉链开灯")
	return "台灯已亮" if lit else "台灯已关"

func _read()->String:
	if turning:return ""
	turning=true
	hub.sound("paper",BOOK)
	flap.visible=true
	flap.rotation.z=.04
	flap.set_surface_override_material(0,mats["spread"+str(sheet)])
	var tw:=create_tween()
	tw.tween_property(flap,"rotation:z",PI*.51,.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		book_faces[sheet].visible=false
		sheet=(sheet+1)%3
		book_faces[sheet].visible=true
	)
	tw.tween_property(flap,"rotation:z",PI-.04,.27).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		flap.visible=false
		turning=false
	)
	var i:=sheet
	hub.label("campus_book","翻到下一页")
	hub.note("清华园写生簿    %d / 3    %s"%[i+1,TITLES[i]],NOTES[i])
	return ""

func _auditorium()->void:
	hub.zone("campus_auditorium",AABB(Vector3(-19.45,1.1,-43.45),Vector3(38.9,8.5,23.51)))
	hub.add_stop("campus_auditorium","大礼堂 · 钢琴排练",Vector3(.14,1.25,-24.73),Vector3(.13,3.84,-39.38),"中央过道右手边有一台调光台。打开演出灯，听一段钢琴小品。过道两侧可以入座。")
	var g:=Geo.new(mats)
	# Inlaid historic plaque, festoon cords and the brass edge of the valance.
	g.box("mahogany",Vector3(3.77,1.16,.108),Vector3(0.,8.228,-37.55))
	g.card("plaque",Vector3(0.,8.228,-37.49),Vector3.RIGHT,Vector3.UP,1.84,.548)
	for s:float in [-1.,1.]:
		for j in 22:
			var at:=Vector3(s*(6.28+j*.1),3.76,-38.21)
			g.cyl_between("bronze",at,at+Vector3(s*.101,.023,0.),.026)
			g.cyl_between("bronze",at+Vector3.UP*.076,at+Vector3(s*.101,.102,0.),.011)
		# A brass strip and curved upholstered bolsters soften each seat back.
		for row in 13:
			var z:=-36.35+row*.92
			for i in 14:
				var x:float=s*(1.95+i*.60)
				g.box("seat_red",Vector3(.493,.458,.048),Vector3(x,2.052,z-.191),0.,-.14)
				g.cyl_between("felt",Vector3(x-.236,2.321,z-.28),Vector3(x+.236,2.321,z-.28),.038,7)
				g.box("bronze",Vector3(.077,.034,.007),Vector3(x,2.169,z-.142))
				if i==0:
					g.box("mahogany",Vector3(.075,.055,.426),Vector3(x-.262*s,1.982,z))
					g.box("blackwood",Vector3(.043,.662,.211),Vector3(x-.262*s,1.612,z-.034))
					g.box("opal",Vector3(.014,.027,.125),Vector3(x-.289*s,1.50,z))
		# House-side programme posters.
		var poster:=Vector3(s*4.62,3.05,-20.685)
		g.box("mahogany",Vector3(1.26,1.72,.1),poster)
		g.card("recital",poster+Vector3.FORWARD*.059,Vector3.LEFT,Vector3.UP,.556,.788)
	for x:float in [-4.68,4.68]:
		var spot_at:=Vector3(x,7.9,-35.43)
		var target:=STAGE+Vector3(-x*.09,.67,.11)
		var axis:=(target-spot_at).normalized()
		g.cyl_between("blackwood",spot_at,spot_at+Vector3.UP*1.46,.048)
		g.cyl_between("metal_lamp",spot_at-axis*.23,spot_at+axis*.32,.193,16)
		g.cyl_between("bronze",spot_at+axis*.31,spot_at+axis*.347,.21,16)
		g.cyl_between("opal",spot_at+axis*.347,spot_at+axis*.36,.155,16)
		beam.append(_spot(auditorium,spot_at+axis*.372,target,Color("ffd297") if x<0. else Color("c5dbff"),1.15,12.,23.))
	for x:float in [-5.95,0.,5.95]:
		var light:=_spot(auditorium,Vector3(x,2.54,-40.84),Vector3(x,6.06,-42.78),Color("fd974f") if x!=0. else Color("f5cc9c"),1.21,7.4,29.)
		beam.append(light)
		g.cyl("blackwood",.139,.13,.23,Vector3(x,2.274,-40.84),16)
		g.cyl("bronze",.121,.131,.014,Vector3(x,2.503,-40.84),16)
	for x:float in [-4.96,4.96]:
		# Music stands on the sides of the stage, with pages and retaining clips.
		var foot:=Vector3(x,2.28,-39.48)
		g.cyl("blackwood",.014,.024,1.14,foot)
		for j in 3:
			g.cyl_between("blackwood",foot+Vector3.UP*.21,foot+Vector3(.24,0,0).rotated(Vector3.UP,j*TAU/3.),.013)
		g.push_tr(foot+Vector3.UP*1.23,-signf(x)*.27,-.227)
		g.box("blackwood",Vector3(.57,.35,.026),Vector3.ZERO)
		g.box("mahogany",Vector3(.59,.023,.137),Vector3(0,-.172,.04))
		for s in [-1.,1.]:
			g.card("score",Vector3(.108*s,0,.015),Vector3.RIGHT,Vector3.UP,.101,.142)
		g.pop()
	# A low manual dimmer desk at the end of the aisle, clear of the corridor.
	g.push_tr(CTRL)
	g.box("blackwood",Vector3(.464,.064,.342),Vector3.ZERO)
	g.box("nail",Vector3(.372,.009,.268),Vector3.UP*.035)
	g.box("mahogany",Vector3(.115,.949,.125),Vector3(0,-.498,0))
	g.box("blackwood",Vector3(.401,.045,.343),Vector3(0,-.998,0))
	for i in 4:
		var x:float=-.12+i*.047
		g.box("polish",Vector3(.009,.007,.13),Vector3(x,.04,.019))
		g.box("ivory",Vector3(.026,.013,.021),Vector3(x,.047,-.019+.043*sin(i*3.41)))
		g.cyl("bronze",.014,.015,.021,Vector3(x,.04,-.086),10)
	g.cyl("bronze",.049,.053,.017,Vector3(.107,.042,.005),16)
	g.cyl("indicator",.037,.038,.019,Vector3(.107,.057,.005),16)
	g.box("indicator",Vector3(.072,.004,.011),Vector3(.108,.042,-.091))
	g.pop()
	_body(auditorium,CTRL-Vector3.UP*.51,Vector3(.461,1.064,.34))
	_decor_theatre(g)
	g.commit(auditorium,"RecitalHouse")
	_piano()
	music=AudioStreamPlayer3D.new()
	music.position=STAGE+Vector3.UP*.84
	music.unit_size=7.8
	music.max_distance=29.
	music.volume_db=-80.
	music.bus="Indoor"
	auditorium.add_child(music)
	music.finished.connect(_finish_music)
	hub.action("campus_light",CTRL+Vector3.UP*.067,2.72,"亮起舞台灯，播放《暮色》",_recital)
	hub.action("campus_front",Vector3(-1.84,2.16,-29.90),2.57,"落座 · 七排一座",_sit.bind(Vector3(-1.95,2.49,-29.91),STAGE+Vector3.UP*1.78))
	hub.action("campus_back",Vector3(-1.91,2.16,-25.31),2.50,"落座 · 十二排一座",_sit.bind(Vector3(-1.95,2.49,-25.31),STAGE+Vector3.UP*1.89))
	hub.action("campus_program",Vector3(4.62,3.,-20.8),2.72,"查看音乐会节目单",_program)

func _program()->String:
	hub.sound("paper",Vector3(4.62,3.,-20.8))
	hub.note("琴声入夜    /    《暮色》","钢琴小品    ·    八小节\n\n左手从低音区起步，右手的旋律在上方盘旋。听到第二次展开的上行音型时，留意最后几拍怎样慢慢回到开头。\n\n这是为漫游器创作的一段排练曲。在过道右侧的调光台按下黄铜按钮，就能点亮舞台并播放。")
	return ""

func _piano()->void:
	var mount:=Node3D.new()
	mount.position=STAGE
	mount.rotation.y=-1.19
	auditorium.add_child(mount)
	var g:=Geo.new(mats)
	var rim:=PackedVector2Array([Vector2(-.772,.912),Vector2(-.772,-1.167),Vector2(-.744,-1.321),Vector2(-.652,-1.414),Vector2(-.496,-1.481),Vector2(-.28,-1.487),Vector2(-.115,-1.413),Vector2(.03,-1.279),Vector2(.154,-1.033),Vector2(.24,-.81),Vector2(.357,-.642),Vector2(.609,-.401),Vector2(.739,-.208),Vector2(.772,.035),Vector2(.772,.912)])
	rim.append(rim[0])
	for j in rim.size()-1:
		var a:=Vector3(rim[j].x,.635,rim[j].y)
		var b:=Vector3(rim[j+1].x,.635,rim[j+1].y)
		var axis:=b-a
		var turn:=atan2(axis.x,axis.z)
		if j<rim.size()-2:
			g.box("polish",Vector3(.075,.324,axis.length()+.023),(a+b)*.5+Vector3.UP*.162,turn)
			g.cyl_between("bronze",a+Vector3.UP*.316,b+Vector3.UP*.316,.007)
		for lid in [false,true]:
			var center:=Vector3(-.195,.773,-.138)
			var aa:=a+Vector3.UP*.138
			var bb:=b+Vector3.UP*.138
			if lid:
				aa.z=minf(aa.z,.604)
				bb.z=minf(bb.z,.604)
				center.y=1.027+(center.x+.779)*.481
				aa.y=1.027+(a.x+.779)*.481
				bb.y=1.027+(b.x+.779)*.481
				g.cyl_between("blackwood",aa,bb,.025)
			if not lid:
				aa.z=minf(aa.z,.584)
				bb.z=minf(bb.z,.584)
			var mat:="polish" if lid else "bronze"
			g.tri(mat,center,aa,bb)
			g.tri(mat,center,bb,aa)
	g.cyl_between("mahogany",Vector3(.679,.95,.181),Vector3(.203,1.5,.27),.016)
	for k in 35:
		var x:float=k*.032-.623
		g.cyl_between("ivory",Vector3(x,.78,.476),Vector3(x,.78,-1.314+(x+.63)*.902),.0025,5)
	for pos:Vector3 in [Vector3(-.67,0,.672),Vector3(.67,0,.672),Vector3(-.36,0,-1.18)]:
		g.cyl("bronze",.058,.051,.064,pos,12)
		g.cyl("polish",.083,.038,.56,pos+Vector3.UP*.06,12)
		g.cyl("blackwood",.099,.075,.072,pos+Vector3.UP*.583,12)
	g.box("blackwood",Vector3(1.51,.091,.371),Vector3(0,.687,.776))
	g.box("polish",Vector3(1.45,.219,.077),Vector3(0,.842,.587))
	g.box("felt",Vector3(1.22,.016,.011),Vector3(0,.791,.636))
	for k in 52:
		var x:float=(k-25.5)*.02348
		var ivory:=Vector3(x,.754,.78)
		if k>=21 and k<28:
			var key:=Geo.new(mats)
			key.box("ivory",Vector3(.02234,.029,.262),ivory)
			keys.append(key.commit(mount,"Key"+str(k),false))
		else:g.box("ivory",Vector3(.02234,.029,.262),ivory)
		if k<51 and (k+5)%7 in [0,1,3,4,5]:
			g.box("polish",Vector3(.0124,.039,.153),ivory+Vector3(.0117,.025,-.06))
	for x:float in [-.077,0.,.077]:
		g.cyl_between("bronze",Vector3(x,.631,.59),Vector3(x,.084,.681),.011)
		g.blob("bronze",Vector3(x,.084,.737),Vector3(.031,.012,.09))
	for s in [-1.,1.]:
		g.cyl_between("blackwood",Vector3(.112*s,.641,.589),Vector3(.112*s,.072,.685),.022)
		for j in [-1.,1.]:
			g.cyl("blackwood",.028,.023,.45,Vector3(.273*s,0.,1.34+j*.116),8)
	g.box("blackwood",Vector3(.672,.071,.333),Vector3(0,.447,1.34))
	g.blob("polish",Vector3(0,.483,1.34),Vector3(.357,.047,.185))
	g.commit(mount,"ConcertGrand")

func _recital()->String:
	hub.sound("click",CTRL)
	_play(not live)
	return "钢琴小品《暮色》    可在过道左侧入座" if live else "已关闭舞台灯"

func _finish_music()->void:
	_play(false)

func _play(on:bool)->void:
	live=on
	key_number=-1
	if cue:cue.kill()
	cue=create_tween().set_parallel()
	for j in beam.size():
		var energy:float=[7.8,5.87,4.45,5.01,4.45][j] if on else 1.15
		cue.tween_property(beam[j],"light_energy",energy,.83)
	status.emission_energy_multiplier=3. if on else 1.3
	hub.label("campus_light","结束排练，收起舞台灯" if on else "亮起舞台灯，播放《暮色》")
	if not on:
		music.stop()
		return
	if not music.stream:
		var track:=AudioStreamWAV.new()
		track.format=AudioStreamWAV.FORMAT_16_BITS
		track.mix_rate=32000
		track.stereo=false
		track.data=FileAccess.get_file_as_bytes("res://assets/campus_recital_pcm.bin")
		music.stream=track
	music.volume_db=-80.
	music.play()

func _studio()->void:
	hub.zone("campus_xuetang",AABB(Vector3(15.5,.75,35.5),Vector3(41.,6.22,18.51)))
	hub.add_stop("campus_xuetang","清华学堂 · 制图课",Vector3(33.5,.85,46.3),Vector3(31.84,2.158,42.9),"转动桌上的大礼堂模型，看看立面和侧面。走到黑板旁，可以切换第二讲的轴线标注。")
	var g:=Geo.new(mats)
	var board:=Vector3(DESK.x,2.77,41.84)
	g.push_tr(board)
	g.box("mahogany",Vector3(4.72,2.061,.093),Vector3.ZERO)
	g.box("bronze",Vector3(4.568,1.94,.064),Vector3.BACK*.036)
	g.box("walnut",Vector3(4.71,.053,.254),Vector3(0.,-1.006,.079))
	for s in [-1.,1.]:
		var x:float=s*1.936
		g.box("walnut",Vector3(.089,2.89,.081),Vector3(x,-.36,-.11))
		g.box("walnut",Vector3(.141,.076,.719),Vector3(x,-1.81,-.11))
		g.cyl_between("bronze",Vector3(x,-1.764,.219),Vector3(x,-1.349,-.081),.012)
		g.cyl_between("bronze",Vector3(x,-1.764,-.438),Vector3(x,-1.349,-.081),.012)
		for j in [-1.,1.]:
			g.cyl_between("metal_lamp",Vector3(x,-1.86,-.11+j*.28),Vector3(x+.03,-1.86,-.11+j*.28),.038)
	for n in 7:
		var start:=Vector3(-1.63+n*.151,-.969,.126)
		g.cyl_between("ivory" if n%3 else "saffron",start,start+Vector3(.082,.0,.051*sin(n*4.)),.008)
	g.box("felt",Vector3(.19,.03,.067),Vector3(1.276,-.956,.14),.086)
	g.box("walnut",Vector3(.19,.022,.067),Vector3(1.276,-.932,.14),.086)
	g.pop()
	var face:=Geo.new(mats)
	face.card("chalk0",board+Vector3.BACK*.074,Vector3.RIGHT,Vector3.UP,2.257,.938)
	chalk=face.commit(studio,"Blackboard",false)
	_body(studio,Vector3(board.x,2.282,board.z),Vector3(4.72,2.834,.234))
	_spot(studio,board+Vector3(0.,2.75,2.49),board,Color("ffe2ae"),3.1,6.4,42.)
	g.push_tr(DESK)
	g.box("walnut",Vector3(2.84,.11,1.026),Vector3.UP*.802)
	for s in [-1.,1.]:
		for end in [-1.,1.]:
			g.cyl_between("mahogany",Vector3(s*1.187,0.,end*.419),Vector3(s*1.187,.783,end*.216),.048)
		g.box("mahogany",Vector3(.096,.108,.71),Vector3(s*1.187,.218,0.))
		g.box("mahogany",Vector3(2.624,.141,.042),Vector3(0.,.697,s*.332))
		for j in [-1.,1.]:
			g.box("walnut",Vector3(1.097,.124,.062),Vector3(j*.55,.698,s*.366))
			g.box("bronze",Vector3(.166,.021,.049),Vector3(j*.55,.686,s*.41))
	g.box("mahogany",Vector3(2.484,.075,.053),Vector3.UP*.243)
	g.push_tr(Vector3(-.754,.859,.051),-.127)
	g.card("spread2",Vector3.UP*.006,Vector3.RIGHT,Vector3.FORWARD,.354,.236)
	g.box("ivory",Vector3(.718,.004,.483),Vector3.ZERO)
	g.box("walnut",Vector3(.842,.009,.034),Vector3(.008,.013,.145))
	g.box("blackwood",Vector3(.046,.024,.361),Vector3(-.426,.014,.141))
	for n in 67:
		g.box("ivory",Vector3(.0013,.0016,.008 if n%5 else .018),Vector3(-.34+.01*n,.018,.151))
	g.pop()
	g.cyl("bronze",.077,.065,.139,Vector3(-1.232,.857,-.299),14)
	g.cyl("blackwood",.069,.069,.002,Vector3(-1.232,.997,-.299),14)
	for k in 13:
		var b:=Vector3(-1.232+rng.randf_range(-.03,.03),.997,-.299+rng.randf_range(-.03,.03))
		var tip:=b+Vector3(rng.randf_range(-.05,.044),rng.randf_range(.07,.168),rng.randf_range(-.055,.061))
		g.cyl_between("saffron" if k%2 else "wine",b,tip,.0058,6)
		g.cyl_between("sheet",tip,tip+Vector3.UP*.012,.003,6)
	g.cyl("blackwood",.506,.526,.037,Vector3(.586,.857,0.),48)
	g.cyl("bronze",.495,.499,.017,Vector3(.586,.894,0.),48)
	g.pop()
	_body(studio,DESK+Vector3.UP*.424,Vector3(2.839,.865,1.011))
	var podium:=DESK+Vector3(.586,.911,0.)
	_miniature(podium)
	_spot(studio,podium+Vector3(.8,3.,1.8),podium,Color("fff0c2"),2.34,5.2,39.)
	_spot(studio,Vector3(36.,5.93,39.16),Vector3(36.,3.16,35.84),Color("ffd695"),3.4,6.4,41.)
	_decor_studio(g)
	g.commit(studio,"DraughtingRoom")
	hub.action("campus_dome",podium+Vector3.UP*.197,2.63,"转动大礼堂模型",_rotate_model)
	hub.action("campus_lesson",board+Vector3.BACK*.14,2.86,"制图课 · 标出柱心轴线",_lesson)
	hub.action("campus_drawing",DESK+Vector3(-.673,.892,.095),2.44,"查看制图笔记",_notebook)
	hub.action("campus_bench",Vector3(40.2,1.668,36.31),2.29,"坐到木长椅上",_sit.bind(Vector3(40.2,2.094,36.43),Vector3(35.42,2.33,47.73)))

func _miniature(at:Vector3)->void:
	var g:=Geo.new(mats)
	g.cyl("walnut",.483,.483,.022,Vector3.ZERO,48)
	g.box("sheet",Vector3(.775,.023,.461),Vector3.UP*.034)
	g.box("book_red",Vector3(.717,.209,.401),Vector3.UP*.15)
	g.box("ivory",Vector3(.741,.017,.42),Vector3.UP*.258)
	g.box("jade",Vector3(.748,.013,.43),Vector3.UP*.273)
	for sx in [-1.,1.]:
		for z in [-.139,-.046,.046,.139]:
			g.box("sheet",Vector3(.009,.14,.056),Vector3(.361*sx,.131,z))
			g.box("book_dark",Vector3(.01,.121,.045),Vector3(.362*sx,.131,z))
		for sx2 in [-1.,1.]:
			for i in 3:
				var x:float=sx*(.204+.057*i)
				g.box("ivory",Vector3(.037,.121,.01),Vector3(x,.127,sx2*.203))
				g.box("book_dark",Vector3(.03,.11,.01),Vector3(x,.127,sx2*.205))
				g.cyl_between("ivory",Vector3(x,.072,sx2*.211),Vector3(x,.18,sx2*.211),.0012,5)
	for i in 5:
		g.box("sheet",Vector3(.388-i*.006,.008,.161-i*.015),Vector3(0.,.027+.007*i,.269))
	for i in 4:
		var x:float=-.144+.096*i
		g.cyl("ivory",.012,.014,.175,Vector3(x,.057,.284),12)
		for y in [.058,.223]:g.box("ivory",Vector3(.033,.011,.033),Vector3(x,y,.284))
	for x:float in [-.096,0.,.096]:
		g.box("blackwood",Vector3(.054,.113,.013),Vector3(x,.113,.204))
		g.cyl_between("bronze",Vector3(x,.062,.213),Vector3(x,.169,.213),.0015)
	g.box("ivory",Vector3(.353,.02,.128),Vector3(0.,.238,.255))
	g.prism("ivory",Vector3(.365,.052,.125),Vector3(0.,.247,.259))
	g.cyl("sheet",.127,.127,.068,Vector3.UP*.279,32)
	for j in 24:
		var p:=Vector3(.123,0.,0.).rotated(Vector3.UP,j*TAU/24.)
		g.cyl("ivory",.006,.006,.056,p+Vector3.UP*.285,8)
	g.cyl("ivory",.139,.136,.011,Vector3.UP*.345,32)
	g.blob("jade",Vector3.UP*.356,Vector3(.134,.114,.134),32,12)
	for j in 12:
		for k in 6:
			var a:=PI*k/12.
			var b:=a+PI/12.
			var p:=Vector3(.134*cos(a),.114*sin(a),0.).rotated(Vector3.UP,j*PI/6.)
			var q:=Vector3(.134*cos(b),.114*sin(b),0.).rotated(Vector3.UP,j*PI/6.)
			g.cyl_between("bronze",Vector3.UP*.356+p,Vector3.UP*.356+q,.0014,5)
	g.cyl("bronze",.014,.016,.029,Vector3.UP*.467,12)
	g.sphere("bronze",.01,Vector3.UP*.499,1.,8,4)
	model=g.commit(studio,"AuditoriumModel")
	model.position=at
	model.rotation.y=-.239

func _rotate_model()->String:
	hub.sound("click",model.position)
	if swivel:swivel.kill()
	swivel=create_tween()
	swivel.tween_property(model,"rotation:y",model.rotation.y+PI*.5,.96).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return "观察柱廊、山花和穹顶的相对位置"

func _lesson()->String:
	chalk_index=1-chalk_index
	chalk.set_surface_override_material(0,mats["chalk"+str(chalk_index)])
	hub.sound("paper",DESK-Vector3.BACK*2.)
	hub.label("campus_lesson","制图课 · 擦除辅助线" if chalk_index else "制图课 · 标出柱心轴线")
	return "先定中轴线，再量相邻两根柱子的中心距。" if chalk_index else "正立面图"

func _notebook()->String:
	hub.sound("paper",DESK)
	hub.note("学堂制图课    /    大礼堂","正立面图把眼前的建筑平行投影到一张竖直的纸上。近处的柱廊和后面的穹顶，都会落在同一张图上。\n\n转动桌上的模型九十度，试着找出山花离穹顶有多远。再到黑板前切换辅助线，辨认柱心和檐口的位置。")
	return ""

# Lower-contrast contact under small tabletop objects is preserved even when
# the player has disabled real-time shadows to save graphics memory.
func _contact_material()->void:
	var im:=Image.create(64,64,false,Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d:=Vector2(x-31.5,y-31.5).length()/31.5
			im.set_pixel(x,y,Color(.124,.067,.025,.48*(1.-smoothstep(.24,1.,d))))
	im.generate_mipmaps()
	var contact:=_finish("contact","ffffff",1.)
	contact.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	contact.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	contact.albedo_texture=ImageTexture.create_from_image(im)
	contact.cull_mode=BaseMaterial3D.CULL_DISABLED

func _shadow(g:Geo,at:Vector3,w:float,d:float)->void:
	g.card("contact",at+Vector3.UP*.0012,Vector3.RIGHT,Vector3.FORWARD,w,d)

func _shade(g:Geo,id:String)->void:
	var st:=g._tool(id+"|raw")
	var xf:=g._cur()
	for i in 28:
		for edge in [Vector2(-1,0),Vector2(1,0),Vector2(1,1),Vector2(-1,0),Vector2(1,1),Vector2(-1,1)]:
			var a:float=PI*((i+edge.y)/28.-.5)
			var ring:=Vector3(.204*edge.x,.303+.184*cos(a),.135*sin(a))
			st.set_normal(xf.basis*Vector3(0,cos(a)/.184,sin(a)/.135).normalized())
			st.set_uv(Vector2((1.+edge.x)*.5,a/PI+.5))
			st.add_vertex(xf*ring)

func _china(g:Geo,pos:Vector3,angle:float)->void:
	g.push_tr(pos,angle)
	_shadow(g,Vector3.ZERO,.143,.104)
	g.cyl("china",.083,.047,.009,Vector3.UP*.002,28)
	g.torus("cobalt",.079,.002,Vector3.UP*.011,Basis.IDENTITY,32,5)
	g.cyl("china",.031,.033,.012,Vector3.UP*.011,24)
	g.cyl("china",.047,.031,.082,Vector3.UP*.021,28)
	g.torus("cobalt",.046,.0023,Vector3.UP*.096,Basis.IDENTITY,28,6)
	g.torus("china",.045,.0028,Vector3.UP*.104,Basis.IDENTITY,28,6)
	g.cyl("tea",.042,.042,.0018,Vector3.UP*.103,28)
	g.torus("bronze",.041,.0009,Vector3.UP*.105,Basis.IDENTITY,26,5)
	for i in 14:
		var a:=float(i)*PI/14.
		var b:=float(i+1)*PI/14.
		g.cyl_between("china",Vector3(.034+.034*sin(a),.062+.026*cos(a),0.),Vector3(.034+.034*sin(b),.062+.026*cos(b),0.),.005,7)
	for j in 5:
		g.push_tr(Vector3.ZERO,TAU*j/5.)
		for k in 4:
			var theta:=TAU*k/4.
			g.blob("cobalt",Vector3(.006*sin(theta),.065+.006*cos(theta),.039+.001*cos(theta)),Vector3(.0037,.004,.0018),7,4)
		g.pop()
	g.pop()

func _pen(g:Geo,pos:Vector3,angle:float)->void:
	g.push_tr(pos,angle)
	_shadow(g,Vector3.ZERO,.024,.128)
	g.cyl_between("blackwood",Vector3(0,.007,.076),Vector3(0,.007,-.063),.0064,10)
	g.cyl_between("bronze",Vector3(0,.007,.082),Vector3(0,.007,.074),.0065,10)
	g.cyl_between("bronze",Vector3(0,.007,.029),Vector3(0,.007,.034),.007,10)
	g.cyl_between("bronze",Vector3(0,.014,.071),Vector3(0,.014,.037),.0017,6)
	g.blob("bronze",Vector3(0,.007,-.071),Vector3(.004,.003,.012),10,4)
	g.pop()

func _pot(g:Geo,pos:Vector3)->void:
	g.push_tr(pos)
	_shadow(g,Vector3.ZERO,.096,.093)
	g.cyl("walnut",.052,.048,.123,Vector3.ZERO,16)
	g.cyl("blackwood",.048,.048,.002,Vector3.UP*.123,16)
	for h in [.001,.114]:
		g.cyl("bronze",.053,.053,.009,Vector3.UP*h,16)
	for n in 8:
		var b:=Vector3(.03,.118,0).rotated(Vector3.UP,TAU*n/8.)
		var tip:=b*1.67+Vector3.UP*rng.randf_range(-.019,.046)
		var hue:String=["saffron","book_dark","wine","saffron"][n%4]
		g.cyl_between(hue,b,tip,.0048,6)
		g.cyl_between("ivory",tip,tip+Vector3.UP*.008,.004,6)
		g.cyl_between("blackwood",tip+Vector3.UP*.008,tip+Vector3.UP*.011,.0023,6)
	g.pop()

func _papers(g:Geo,at:Vector3,angle:float,printed:=true)->void:
	g.push_tr(at,angle)
	_shadow(g,Vector3.ZERO,.205,.177)
	g.box("sheet",Vector3(.246,.002,.162),Vector3.UP*.003,-.133)
	g.box("ivory",Vector3(.241,.002,.166),Vector3.UP*.005,.106)
	g.card("ticket" if printed else "score",Vector3.UP*.007,Vector3.RIGHT,Vector3.FORWARD,.118,.081)
	g.pop()

func _seal(g:Geo,at:Vector3)->void:
	g.push_tr(at)
	_shadow(g,Vector3.ZERO,.066,.056)
	g.cyl("wine",.029,.028,.007,Vector3.ZERO,18)
	g.cyl("mahogany",.028,.03,.014,Vector3.UP*.007,20)
	g.cyl("bronze",.019,.026,.01,Vector3.UP*.021,20)
	g.cyl("mahogany",.012,.017,.041,Vector3.UP*.028,16)
	g.blob("mahogany",Vector3.UP*.073,Vector3(.024,.022,.024),18,8)
	g.torus("bronze",.013,.002,Vector3.UP*.05,Basis.IDENTITY,20,6)
	g.pop()

func _ink(g:Geo,at:Vector3)->void:
	g.push_tr(at,.28)
	_shadow(g,Vector3.ZERO,.126,.079)
	g.box("polish",Vector3(.113,.019,.077),Vector3.UP*.0095)
	g.box("crimson",Vector3(.104,.007,.069),Vector3.UP*.021)
	g.box("blackwood",Vector3(.113,.013,.078),Vector3(0,.017,-.083),0.,.264)
	g.box("bronze",Vector3(.104,.005,.069),Vector3(0,.025,-.083),0.,.264)
	g.pop()

func _frame(g:Geo,at:Vector3,id:String,width:float,angle:=0.)->void:
	g.push_tr(at,angle)
	var h:=width*.671875
	g.box("mahogany",Vector3(width+.157,h+.157,.081),Vector3.ZERO)
	g.box("bronze",Vector3(width+.089,h+.089,.023),Vector3.BACK*.044)
	g.box("sheet",Vector3(width+.071,h+.071,.008),Vector3.BACK*.056)
	g.card(id,Vector3.BACK*.061,Vector3.RIGHT,Vector3.UP,width*.5,h*.5)
	g.pop()

func _clock(g:Geo,at:Vector3)->void:
	g.push_tr(at)
	g.cyl_between("blackwood",Vector3(0,0,-.065),Vector3(0,0,.046),.368,40)
	g.torus("bronze",.337,.019,Vector3.BACK*.063,Basis(Vector3.RIGHT,PI/2.),40,8)
	var face:=g._tool("clock|raw")
	var xf:=g._cur()
	for j in 48:
		for v in [Vector2.ZERO,Vector2.RIGHT.rotated(-j*TAU/48.),Vector2.RIGHT.rotated(-(j+1)*TAU/48.)]:
			face.set_normal(xf.basis*Vector3.BACK)
			face.set_uv(Vector2(.5+.5*v.x,.5-.5*v.y))
			face.add_vertex(xf*Vector3(.333*v.x,.333*v.y,.052))
	g.torus("mahogany",.365,.013,Vector3.BACK*.073,Basis(Vector3.RIGHT,PI/2.),40,6)
	g.cyl_between("blackwood",Vector3(0,0,.065),Vector3(.205,.123,.065),.006,6)
	g.cyl_between("blackwood",Vector3(0,0,.071),Vector3(-.152,.109,.071),.011,6)
	g.cyl_between("bronze",Vector3(0,0,.066),Vector3(0,0,.084),.016,10)
	g.pop()

func _stationery(g:Geo)->void:
	var at:=Vector3(57.,1.636,-34.8)
	_china(g,at+Vector3(-1.694,0.,.086),-.48)
	_pot(g,at+Vector3(-1.54,0.,-.209))
	_papers(g,at+Vector3(-1.724,0.,.417),-.212)
	_pen(g,at+Vector3(-1.547,0.,.436),-.212)
	_papers(g,at+Vector3(-.469,0.,.371),.063)
	_ink(g,at+Vector3(-.634,0.,.025))
	_seal(g,at+Vector3(-.671,0.,.154))
	_pen(g,at+Vector3(-.287,0.,.345),.29)
	_shadow(g,BOOK+Vector3.UP*.002,.332,.238)
	# Charcoal-rim spectacles beside the reader's notes.
	g.push_tr(at+Vector3(.192,.011,.29),.478)
	for s in [-1.,1.]:
		g.torus("nail",.026,.0019,Vector3(.034*s,0.,0.),Basis.IDENTITY,22,6)
		g.cyl_between("nail",Vector3(.061*s,0.,0.),Vector3(.065*s,.004,-.113),.0018,6)
		g.cyl_between("mahogany",Vector3(.065*s,.004,-.113),Vector3(.059*s,-.002,-.142),.003,6)
	g.cyl_between("nail",Vector3(-.011,0.,0.),Vector3(.011,0.,0.),.0019,6)
	g.pop()
	var counter:=Vector3(59.24,1.956,-28.733)
	_papers(g,counter,.07)
	var fresh:=Geo.new(mats)
	fresh.card("ticket_clean",Vector3.UP*.009,Vector3.RIGHT,Vector3.FORWARD,.118,.081)
	clean_card=fresh.commit(library,"CardToStamp",false)
	clean_card.position=counter
	clean_card.rotation.y=.07
	_ink(g,counter+Vector3(.212,0.,.08))
	_pot(g,counter+Vector3(-.352,0.,-.123))
	_book_stack(g,counter+Vector3(.584,0.,.06),4)
	_book_stack(g,counter+Vector3(.843,0.,.011),2)
	var hand:=Geo.new(mats)
	_seal(hand,Vector3.ZERO)
	seal=hand.commit(library,"LibrarySeal")
	seal.position=counter+Vector3(-.193,0.,.033)
	seal_rest=seal.position
	for sx in [-1.,1.]:
		var cx:float=54.+sx*4.463
		g.box("walnut",Vector3(5.544,.713,.228),Vector3(cx,1.218,-44.293))
		g.box("mahogany",Vector3(5.659,.12,.293),Vector3(cx,.938,-44.27))
		g.box("mahogany",Vector3(5.659,.064,.31),Vector3(cx,2.955,-44.238))
		g.box("bronze",Vector3(5.67,.013,.303),Vector3(cx,2.913,-44.231))
		for j in 6:
			g.box("mahogany",Vector3(.829,.448,.04),Vector3(54.+sx*(2.14+j*.93),1.267,-44.172))
		_frame(g,Vector3(cx,3.908,-44.402),"print0" if sx<0 else "print2",2.04)
		_spot(library,Vector3(cx,4.87,-42.41),Vector3(cx,3.43,-44.21),Color("ffe0a7"),1.57,4.62,39.)
	_clock(g,Vector3(54.,2.847,-44.29))
	for z:float in [-39.6,-34.8,-30.4]:
		for x:float in [45.4,51.,57.,62.6]:
			if x==57. and z== -34.8:continue
			var p:=Vector3(x,1.636,z)
			var n:=rng.randf()
			if n<.38:_china(g,p+Vector3(-.57,0.,.299),n*6.)
			if n>.46:_pot(g,p+Vector3(-.47,0.,-.04))
			if n>.20:_papers(g,p+Vector3(.27,0.,.352),rng.randf_range(-.29,.29))
			_pen(g,p+Vector3(.463,0.,.358),rng.randf_range(-.55,.55))
			if n<.48:_spot(library,p+Vector3(-1.,.258,0.),p+Vector3(-1.176,0.,.284),Color("ffdc98"),.61,.973,64.)

func _stamp()->String:
	if stamping:return ""
	stamping=true
	clean_card.show()
	var tw:=create_tween()
	tw.tween_property(seal,"position",seal_rest+Vector3(.185,.088,-.029),.223)
	tw.tween_property(seal,"position",seal_rest+Vector3(.254,.008,-.001),.106)
	tw.tween_callback(func():
		clean_card.hide()
		hub.sound("click",seal_rest)
	)
	tw.tween_interval(.16)
	tw.tween_property(seal,"position",seal_rest+Vector3(.162,.085,-.017),.156)
	tw.tween_property(seal,"position",seal_rest,.206)
	tw.tween_callback(func():stamping=false)
	return "阅览卡已盖章    书目《清华园写生簿》"

func _decor_studio(g:Geo)->void:
	_china(g,DESK+Vector3(-1.159,.861,.328),-.38)
	_shadow(g,DESK+Vector3(-1.232,.859,-.299),.093,.091)
	_shadow(g,DESK+Vector3(.586,.86,0.),.641,.583)
	_papers(g,DESK+Vector3(-.29,.862,-.269),.051)
	_pen(g,DESK+Vector3(-.339,.861,.216),.46)
	_book_stack(g,DESK+Vector3(1.201,.861,-.247),3)
	for sx in [-1.,1.]:
		var sign_angle:float=-sx*PI*.5
		for z:float in [-6.4,-2.4,1.6,5.6]:
			var idx:=int(z+6.4)%3
			_frame(g,Vector3(36.+sx*20.284,3.4,44.+z),"print"+str(idx),2.272,sign_angle)
		for j in 3:
			var x:float=36.+sx*(8.99+j*4.224)
			_frame(g,Vector3(x,3.524,35.608),"print"+str(j),2.85)
	for x:float in [22.8,25.6,46.4,49.2]:
		_frame(g,Vector3(x,2.043,39.201),"print0" if x<24 else "print2",.739)
	_clock(g,Vector3(36.,5.074,35.779))

func _decor_theatre(g:Geo)->void:
	var original:=hub.world.get_node_or_null("Buildings/GrandAuditorium") as Node3D
	if original:
		for child in original.get_children():
			if child is Label3D and child.position.y>9. and child.position.z<0.:child.hide()
	# Velvet swags hang beneath the fly loft. Each span has a curved weighted
	# hem, a fresh fold at either hook and a line of fine gold piping.
	for i in 7:
		for j in 48:
			var u:=float(j)/48.
			var v:=u+1./48.
			var a:=Vector3(-8.4+i*2.4+u*2.4,7.634,-37.844+.046*cos(u*PI*14.))
			var b:=Vector3(-8.4+i*2.4+v*2.4,7.634,-37.844+.046*cos(v*PI*14.))
			var c:=b+Vector3(0.,-.694-.271*sin(v*PI),.121)
			var d:=a+Vector3(0.,-.694-.271*sin(u*PI),.121)
			g.quad("wine",a,b,c,d)
			g.cyl_between("bronze",c,d,.014,6)
			g.cyl_between("bronze",c+Vector3.UP*.058,d+Vector3.UP*.058,.008,5)
			if j%3==0:g.cyl("bronze",.006,.012,.059,d-Vector3.UP*.06,6)
	for s in [-1.,1.]:
		for k in 4:
			var tip:=Vector3(s*(6.69+k*.024),3.08-k*.075,-38.074)
			g.cyl_between("bronze",Vector3(6.62*s,3.91,-38.19),tip,.014,7)
			g.cyl("bronze",.023,.048,.141,tip-Vector3.UP*.14,11)
		for x in [4.38,5.19,6.]:
			var side:float=x*s
			g.box("mahogany",Vector3(.8,.57,.038),Vector3(side,1.816,-38.286))
			g.box("bronze",Vector3(.637,.46,.033),Vector3(side,1.816,-38.261))
			g.box("walnut",Vector3(.611,.441,.027),Vector3(side,1.816,-38.239))
		var seat:=Vector3(2.59*s,1.779,-26.37)
		g.push_tr(seat,.144*s)
		g.card("recital",Vector3.UP*.007,Vector3.RIGHT,Vector3.FORWARD,.087,.123)
		g.pop()
		_shadow(g,Vector3(4.96*s,2.273,-39.48),.53,.41)
	_shadow(g,STAGE,2.166,1.22)
	_spot(auditorium,Vector3(0.,6.38,-36.65),STAGE+Vector3.UP*.7,Color("ffe7b9"),2.9,7.73,23.)
	_spot(auditorium,Vector3(0.,8.73,-34.62),Vector3(0.,8.228,-37.55),Color("ffdda3"),2.1,5.87,32.)

