extends Node3D
## The three other Western Mansions stops share the metric stone renderer.
## Their positions remain tied to the park's existing compressed route.
const Masonry=preload("res://scripts/yuanming_ruins.gd")
const HAIYAN:=Vector3(-338.,0.,-66.)
const FANGWAI:=Vector3(-376.,0.,-64.)
const XIEQIQU:=Vector3(-492.,0.,-59.)
const PLACES:=[
	["gallery_shell","望向贝壳与石座",HAIYAN,Vector3(1.612,.875,18.301),2.834,
		Vector3(.46,1.933,19.498),Vector3(.064,1.644,5.137),24.61],
	["gallery_quoin","细看片石上的卷叶纹",FANGWAI,Vector3(3.387,1.246,4.493),3.828,
		Vector3(3.812,1.657,7.372),Vector3(3.359,1.243,4.512),34.4],
	["gallery_hall","端详谐奇趣遗址说明",XIEQIQU,Vector3(-3.915,1.143,1.917),2.736,
		Vector3(-3.928,2.688,3.471),Vector3(-3.912,1.078,1.893),31.],
	["gallery_daisy","俯看菊花池石刻",XIEQIQU,Vector3(.0,1.018,-12.707),2.914,
		Vector3(-.803,2.467,-14.397),Vector3(.0,.49,-10.108),46.4]
]
var hub
var rng:=RandomNumberGenerator.new()
var surfaces
var crowns:Resource
var blossoms:MultiMeshInstance3D
var time_left:=0.
var tree_batches:={}
var cluster:=[]

func install(h)->void:
	hub=h
	name="YuanmingGallery"
	rng.seed=176002
	var now:=Time.get_ticks_msec()
	if h.world.west:
		crowns=h.world.west.library
	else:
		crowns=load("res://assets/crown/boughs.res")
	var hall:=_mount("haiyan",HAIYAN)
	_sea(hall)
	var bell:=_mount("fangwai",FANGWAI)
	_quadrangle(bell)
	var springs:=_mount("xieqiqu",XIEQIQU)
	_fountains(springs)
	for item in PLACES:
		h.action(item[0],item[2]+item[3],item[4],item[1],_inspect.bind(item))
	_process(.0)
	print("[Gallery] Haiyantang, Fangwaiguan, Xieqiqu ",Time.get_ticks_msec()-now," ms")

func _mount(site:String,center:Vector3)->Node3D:
	var layer:=Masonry.new()
	layer.name=site.capitalize()
	layer.position=center
	layer.hub=hub
	layer.rng.seed=rng.randi()
	if surfaces:
		layer.stone=surfaces.stone
		layer.grass=surfaces.grass
		layer.set_process(false)
	else:
		surfaces=layer
		layer._surface()
		layer._process(.0)
	add_child(layer)
	if not layer._load_stones("res://scripts/ymy_gallery_"+site+".bin"):
		push_error("Missing gallery mesh "+site)
	return layer

func _inspect(item:Array)->String:
	hub.sit(item[2]+item[5],item[2]+item[6])
	hub.player.camera.fov=item[7]
	return ""

func _process(dt:float)->void:
	time_left-=dt
	if time_left>.0:return
	time_left=.7
	if blossoms:blossoms.visible=hub.world.weather!=1

func _seed(layer,pt:Vector3,count:int,dx:float,dz:float,vigor:=1.)->void:
	for i in count:
		var pos:=pt+Vector3(dx*rng.randf_range(-1.,1.),0.,dz*rng.randf_range(-1.,1.))
		layer._sprig(cluster,pos,rng.randf_range(.362,.843),rng.randf_range(.192,.776)*vigor)

func _tree(code:String,pt:Vector3,height:float,x_stretch:=1.,angle:=0.,flower:=false)->void:
	if not crowns or not crowns.has_meta(code):return
	var items:Array=crowns.get_meta(code)
	var slot:=0 if code=="shrub" else rng.randi_range(0,items.size()-1)
	var name0:=code+str(slot)
	var models:Array=items[slot]
	var mesh:Mesh=models[0]
	var size0:=height/mesh.get_aabb().size.y
	var b:=Basis(Vector3.UP,angle).scaled_local(Vector3(x_stretch,1.,1.)*size0)
	var trans:=Transform3D(b,pt-Vector3.UP*.083)
	if not tree_batches.has(name0):tree_batches[name0]=[models,[]]
	tree_batches[name0][1].append(trans)
	if flower:_white_petals(mesh,trans)

func _draw_batch(parent,model:Mesh,poses:Array,near:float,far:float,cast:bool)->MultiMeshInstance3D:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=model
	mm.instance_count=poses.size()
	for i in poses.size():mm.set_instance_transform(i,poses[i])
	var n:=MultiMeshInstance3D.new()
	n.multimesh=mm
	n.visibility_range_begin=near
	n.visibility_range_end=far
	n.visibility_range_begin_margin=.57 if near>.0 else .0
	n.visibility_range_end_margin=.57
	n.extra_cull_margin=.527
	n.lod_bias=.673
	if not cast:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

func _finish(layer)->void:
	for key in tree_batches:
		var entry:Array=tree_batches[key]
		var large:=58. if key.begins_with("shrub") else 88.
		_draw_batch(layer,entry[0][0],entry[1],.0,large,true)
		_draw_batch(layer,entry[0][1],entry[1],large,214.,false)
	tree_batches.clear()
	layer._finish_sprigs(cluster)
	cluster.clear()

func _white_petals(mesh:Mesh,xf:Transform3D)->void:
	# Sample the real leafy twigs so the blooms follow the irregular crown.
	var candidates:=PackedVector3Array()
	for idx in mesh.get_surface_count():
		if mesh is ArrayMesh and mesh.surface_get_name(idx)=="bark":continue
		var points:PackedVector3Array=mesh.surface_get_arrays(idx)[Mesh.ARRAY_VERTEX]
		for k in range(0,points.size(),maxi(1,points.size()/1341)):
			var p:=points[k]
			if p.y>1.684 and Vector2(p.x,p.z).length()>.513:candidates.append(p)
	if candidates.is_empty():return
	var mat:=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.albedo_color=Color("fff2e2")
	mat.roughness=.916
	mat.backlight_enabled=true
	mat.backlight=Color(.393,.251,.198)
	var g:=Geo.new({"blossom":mat})
	for j in 5:
		var a:=j*TAU/5.
		var v:=Vector3(cos(a),0.,sin(a))
		var q:=Vector3(-v.z,.0,v.x)
		g.quad("blossom",Vector3.ZERO,v*.025+q*.014+Vector3.UP*.011,v*.037+Vector3.UP*.014,v*.025-q*.014+Vector3.UP*.011)
	var poses:=[]
	for k in 1046:
		var target:=xf*candidates[rng.randi_range(0,candidates.size()-1)]
		var b:=Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-1.718,1.43))
		b=b.scaled_local(Vector3.ONE*rng.randf_range(.61,1.351))
		poses.append(Transform3D(b,target))
	blossoms=_draw_batch(surfaces,g.to_mesh(),poses,.0,61.,false)

func _sea(layer)->void:
	# Boxwood borders are clipped by drawing overlapping oval crowns.
	for s:float in [-1.,1.]:
		for k in 12:
			_tree("shrub",Vector3(s*(12.617+.843*k),.0,2.014+sin(k*.92)*.18),
				rng.randf_range(.71,.884),1.11,rng.randf_range(-.263,.221))
		for k in 10:
			_tree("shrub",Vector3(s*(13.63+.742*k),0.,-13.674-.123*k),.826,1.221,.831)
		for k in 8:
			_seed(layer,Vector3(s*(2.12+.692*k),.0,8.536+.361*k),19,.456,.297,.911)
		_seed(layer,Vector3(s*11.355,.0,5.873),242,.582,5.19)
		_seed(layer,Vector3(s*5.514,.0,19.371),146,2.29,.81,.631)
		_seed(layer,Vector3(s*12.791,.0,-7.563),322,3.67,3.846,1.116)
		_seed(layer,Vector3(s*8.461,0.,-16.447),141,3.58,.97,.985)
		_seed(layer,Vector3(s*4.863,.0,14.32),213,2.164,1.739,.536)
		# Small grass roots between the broken faces of the cascade.
		for j in 6:
			_seed(layer,Vector3(s*1.072,.162+.117*j,8.826-.438*j),17,.47,.178,.663)
	_seed(layer,Vector3(.0,.0,12.751),513,3.547,2.49,.442)
	_tree("blossom",Vector3(-11.962,0.,5.819),5.387,1.071,.645,true)
	_tree("round",Vector3(20.28,0.,-5.736),6.12,.974,.347)
	for p:Vector3 in [Vector3(-11.962,0.,5.819),Vector3(20.28,0.,-5.736)]:
		_trunk(layer,p)
	var sign0:=Vector3(1.617,.899,18.362)
	var title:Label3D=hub.world._label(layer,"请 勿 入 内",sign0,.072,Color("f8ebd1"),"sans_medium",.092)
	var sub:Label3D=hub.world._label(layer,"KEEP OUT",sign0-Vector3.UP*.117,.038,Color("e6ddd1"),"sans_medium",.092)
	title.visibility_range_end=34.
	sub.visibility_range_end=23.
	_finish(layer)

func _trunk(layer,p:Vector3)->void:
	var s:=CollisionShape3D.new()
	var c:=CylinderShape3D.new()
	c.radius=.161
	c.height=2.658
	s.shape=c
	s.position=p+Vector3.UP*1.291
	layer.body.add_child(s)

func _quadrangle(layer)->void:
	for s:float in [-1.,1.]:
		for k in 8:
			_tree("shrub",Vector3(s*9.643,.0,4.983-k*1.357),.947,1.067,rng.randf()*TAU)
		for k in 6:
			_tree("shrub",Vector3(s*(7.03+.421*k),.0,-6.126),.917,1.189,.126)
		_seed(layer,Vector3(s*6.248,0.,5.837),169,2.53,.713,.763)
		_seed(layer,Vector3(s*7.986,.0,-1.735),278,.652,3.786)
		_seed(layer,Vector3(s*5.268,.439,1.776),89,.884,.96,.749)
		_seed(layer,Vector3(s*4.439,.439,-4.076),111,2.171,1.238,.884)
		_seed(layer,Vector3(s*3.104,.0,4.952),86,1.271,.712,.799)
	_finish(layer)

func _fountains(layer)->void:
	for s:float in [-1.,1.]:
		_seed(layer,Vector3(s*8.453,.0,-6.337),316,1.622,1.83)
		_seed(layer,Vector3(s*6.448,.0,8.942),164,.54,2.233,.834)
		_seed(layer,Vector3(s*3.732,.0,12.166),184,1.638,.956,.596)
		_seed(layer,Vector3(s*6.711,.0,2.124),129,1.88,.572)
		_seed(layer,Vector3(s*3.22,.0,-12.624),56,.931,.413,.927)
		for i in 6:
			_tree("shrub",Vector3(s*(12.148+.266*sin(i)),.0,2.313-.977*i),.899,1.,rng.randf()*TAU)
	_seed(layer,Vector3(-2.184,.0,.132),146,.886,1.566,.861)
	_seed(layer,Vector3(2.148,.0,1.856),167,2.41,.761,.781)
	# The interpretation slab tilts toward the path. Keep all text as native
	# high-resolution Label3D glyphs so it remains crisp in inspection mode.
	var board:=Node3D.new()
	layer.add_child(board)
	board.position=Vector3(-3.912,1.082,1.857)
	board.rotation.x=-.886
	var c:=Color("514438")
	var title:Label3D=hub.world._label(board,"谐 奇 趣",Vector3(0.,.261,.062),.131,c,"serif_bold")
	var body:Label3D=hub.world._label(board,
		"清乾隆十六年（1751 年），谐奇趣建成。\n主楼南有海棠式喷水池，北有菊花式喷水池。\n沿遗址两侧绕到北面，可看池沿上的卷叶石刻。",
		Vector3(.0,-.094,.061),.058,c,"sans_medium")
	title.visibility_range_end=29.
	body.visibility_range_end=18.
	_finish(layer)
