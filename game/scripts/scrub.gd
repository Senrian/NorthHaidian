extends Node3D
## Runtime understory on the Shahe–Yanqing corridor. Each grove belongs to a
## deterministic ground cell. Far cells are discarded, not stored in the bake.
const CELL:=48.
const RADIUS:=3
const UP:=Vector3.UP
const SURVEY:=["fern_02","rock_moss_set_01","flower_gazania"]
const CLEAR:=[
	Rect2(-6988.,-10631.,1393.,1136.), # Yanqing and Expo Park
	Rect2(-947.,-2833.,343.,214.),    # Shahe university precinct
	Rect2(-2145.,-4696.,699.,731.),   # Changping old town
	Rect2(-3717.,-5433.,701.,708.),   # Nankou, station and railway works
	Rect2(-4588.,-6260.,348.,364.),   # Juyongguan
	Rect2(-6065.,-8115.,526.,512.)    # Badaling and Chadao
]
var _north
var _player:PlayerController
var _mats:Dictionary
var _forms:Array=[]
var _tiles:Dictionary={}
var _reserve:Dictionary={}
var _pending:Array[Vector2i]=[]
var _cell:=Vector2i(900,900)
var _rng:=RandomNumberGenerator.new()
var _cover:Image
var _verges:Dictionary={}
var _loading:Thread
var _noise:=FastNoiseLite.new()
var _running:=false
var _setup:=false
var _order:Array[Vector2i]=[]

static func install(world:CampusWorld,player:PlayerController)->Node3D:
	if world.has_node("NorthernUnderstory"):return world.get_node("NorthernUnderstory")
	var layer:=new()
	layer.name="NorthernUnderstory"
	layer._player=player
	layer._north=world.north
	layer._mats=world.mats.d
	layer._noise.seed=9856
	layer._noise.frequency=.041
	layer._noise.fractal_octaves=3
	for r in CLEAR:layer._exclude(r)
	layer._exclude(Rect2(-6356.,-6868.,64.,64.))
	layer._exclude(Rect2(-6351.,-7946.,14.,16.))
	layer._exclude(Rect2(-6280.,-7387.,20.,18.))
	for j in range(0,world.north.ridge.size(),4):
		layer._exclude(Rect2(world.north.ridge[j]-Vector2.ONE*3.1,Vector2.ONE*6.2))
	for group in ["buildings","paths"]:
		for row in world.map_data.get(group,[]):
			var r:Rect2=row.rect
			if r.position.y> -2616. or r.end.y< -9530.:continue
			if group=="paths" and minf(r.size.x,r.size.y)>41.:continue
			if maxf(r.size.x,r.size.y)<2630.:layer._exclude(r.grow(2.4))
	for group in ["walls","railway","cycleways"]:
		for line in world.map_data.get(group,[]):
			if line.size()<2:continue
			if line[0].y> -2550. and line[-1].y> -2550.:continue
			var a:Vector2=line[0]
			for j in range(1,line.size()):
				var b:Vector2=line[j]
				if j<line.size()-1 and a.distance_squared_to(b)<58.:continue
				if minf(a.y,b.y)< -2600. and maxf(a.y,b.y)> -9510.:
					layer._exclude(Rect2(a,b-a).abs().grow(6.35 if group!="cycleways" else 4.6))
				a=b
	for x in range(-RADIUS,RADIUS+1):
		for z in range(-RADIUS,RADIUS+1):
			if x*x+z*z<=11:layer._order.append(Vector2i(x,z))
	layer._order.sort_custom(func(a:Vector2i,b:Vector2i):return a.length_squared()<b.length_squared())
	layer._edge_samples()
	world.add_child(layer)
	return layer

static func _read_cover()->Image:
	var im:=Image.new()
	if im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/landcover.bin"))==OK:return im
	return null

var _requested:Dictionary={}
func _request_survey()->void:
	_loading=Thread.new()
	if _loading.start(_read_cover,Thread.PRIORITY_LOW)!=OK:_cover=_read_cover()
	for source in SURVEY:
		var path:="res://assets/detail/"+str(source)+".glb"
		if ResourceLoader.load_threaded_request(path,"PackedScene")==OK:_requested[path]=true

func _exit_tree()->void:
	if _loading and _loading.is_started():_loading.wait_to_finish()
	for path in _requested:ResourceLoader.load_threaded_get(path)
	_requested.clear()

func _edge_samples()->void:
	var road:PackedVector2Array=_north.road
	_rng.seed=14972
	for i in range(13,mini(10974,road.size()-4),3):
		var tangent:=(road[i+3]-road[i-3]).normalized()
		for sign_x:float in [-1.,1.]:
			var chain:=sin(i*.061+sign_x)+cos(i*.153+sign_x*2.72)
			if chain< -1.241:continue
			var p:=road[i]+tangent.orthogonal()*sign_x*_rng.randf_range(7.76,12.31)+tangent*_rng.randf_range(-1.1,1.1)
			var key:=Vector2i((p/CELL).floor())
			if not _verges.has(key):_verges[key]=[]
			_verges[key].append(p)

func _exclude(r:Rect2)->void:
	var lo:=Vector2i((r.position/CELL).floor())
	var hi:=Vector2i((r.end/CELL).floor())
	for i in range(lo.x,hi.x+1):
		for j in range(lo.y,hi.y+1):
			var k:=Vector2i(i,j)
			if not _reserve.has(k):_reserve[k]=[]
			_reserve[k].append(r)

func _process(_delta:float)->void:
	if not is_instance_valid(_player) or not _north:return
	var pos:=_player.global_position
	if pos.z> -2500. or (pos.z< -9660. and not _north.VALLEY.has_point(Vector2(pos.x,pos.z))):
		if _running:
			_running=false
			_pending.clear()
			for node in _tiles.values():
				if node:node.queue_free()
			_tiles.clear()
			_cell=Vector2i(900,900)
		return
	if not _setup:
		if not _loading:_request_survey()
		if _loading.is_alive():return
		for path in _requested:
			if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
		if _loading.is_started():_cover=_loading.wait_to_finish()
		_prepare()
		_setup=true
	var key:=Vector2i(floori(pos.x/CELL),floori(pos.z/CELL))
	if key!=_cell:
		_running=true
		_cell=key
		_pending.clear()
		for old:Vector2i in _tiles.keys():
			if (old-key).length_squared()>16:
				var node:Node3D=_tiles[old]
				if node:node.queue_free()
				_tiles.erase(old)
		for delta in _order:
			var k:=key+delta
			if not _tiles.has(k):_pending.append(k)
	# Limit generation to the nearest missing sectors. A teleport replaces
	# the unfinished queue immediately. There is no per-instance frame work.
	var end:=Time.get_ticks_usec()+1040
	for i in 3:
		if _pending.is_empty():return
		var k:Vector2i=_pending.pop_front()
		_tiles[k]=_populate(k)
		if Time.get_ticks_usec()>=end:return

func _prepare()->void:
	_rng.seed=2771961
	# Custom woody stems use the same photographed leaf sprays and seasonal
	# shader as the mature canopy. No crossed, camera-facing tree impostors.
	for i in 5:
		var mesh:=_woody(i)
		_forms.append([mesh,1.,Vector3.ZERO])
	# Reuse the project's survey meshes for fern, moss and flowers.
	for name in SURVEY:
		var path:="res://assets/detail/"+str(name)+".glb"
		var scene:PackedScene=ResourceLoader.load_threaded_get(path) if _requested.has(path) else load(path)
		_requested.erase(path)
		var src:=scene.instantiate()
		var nodes:=src.find_children("*","MeshInstance3D",true,false)
		if src is MeshInstance3D:nodes.append(src)
		# Prefer the lightest real specimen so clustered flowers and broken
		# stone do not multiply the triangle cost of an entire scan set.
		var best:=2147483647
		var selected:Mesh
		for mi in nodes:
			var count:int=mi.mesh.surface_get_array_index_len(0)
			if count<best:
				selected=mi.mesh
				best=count
		var box:=selected.get_aabb()
		var offset:=box.get_center()
		offset.y=box.position.y
		if name=="rock_moss_set_01":offset.y+=box.size.y*.334
		_forms.append([selected,maxf(box.size.x,box.size.z),offset])
		if name=="rock_moss_set_01":_forms.append([_scree(),1.,Vector3.ZERO])
		src.free()
	_forms.append([_aster(),1.,Vector3.ZERO])

func _woody(kind:int)->ArrayMesh:
	var g:=Geo.new(_mats)
	var leaves:String=["card_green","card_plane","card_willow","card_dark","card_green"][kind]
	var trunk:="bark"
	var tree:=kind>=3
	var height:float=[.69,1.22,.53,2.37,3.56][kind]
	var radius:float=[.731,.65,.926,.961,1.117][kind]
	var arms:=10 if tree else 8
	var lean:=Vector3(_rng.randf_range(-.21,.16),0,_rng.randf_range(-.19,.22))
	if tree:
		g.cyl_between(trunk,-UP*.21,UP*height*.423+lean*.447,.048 if kind==3 else .068,7)
		g.cyl_between(trunk,UP*height*.423+lean*.447,UP*height*.939+lean,.027,6)
	for j in arms:
		var t:=(j+.46)/arms
		var angle:=2.39996*j+kind
		var outward:=Vector3(cos(angle),0,sin(angle))
		var cross:=outward.cross(UP)
		var base:=lerpf(.27,.76,t) if tree else -.106
		var stem:=UP*(height*base)+lean*base
		var span:=radius*(1.-t*.59)*_rng.randf_range(.783,1.157)
		var target:=UP*height*(.514+.471*t)+outward*span+lean
		var bend:=stem.lerp(target,.559)-outward*.079
		g.cyl_between(trunk,stem,bend,.022 if tree else .012,5)
		g.cyl_between(trunk,bend,target,.013 if tree else .008,4)
		for k in 3:
			var a:=bend.lerp(target,.233+k*.294)
			var side:=cross*(1. if (j+k)%2==0 else -1.)
			var sprig:=a+outward*.144+side*_rng.randf_range(.118,.303)+UP*_rng.randf_range(.042,.257)
			g.cyl_between(trunk,a,sprig,.007 if tree else .005,4)
			for q in 3:
				var rot:=angle+q*2.06+k*.871
				var axis:=Vector3(cos(rot),_rng.randf_range(-.28,.8),sin(rot)).normalized()
				var half:=_rng.randf_range(.198,.359)*(1.624 if tree else 1.)
				var back:=axis.cross(UP).normalized().rotated(axis,.41+q*.745)
				var point:=sprig.lerp(a,.21*q)+axis*half*.299
				g.card(leaves,point,axis,back,half,half*_rng.randf_range(.617,.941))
	return g.to_mesh()

func _available(p:Vector2,bounds:Array)->bool:
	if _north.valley_clear(p):return false
	for r:Rect2 in bounds:
		if r.has_point(p):return false
	return true

func _populate(key:Vector2i)->Node3D:
	var origin:=Vector2(key)*CELL
	if origin.y> -2620. or (origin.y+CELL< -9502. and not _north.VALLEY.intersects(Rect2(origin,Vector2.ONE*CELL))):return null
	var bounds:Array=_reserve.get(key,[])
	for r:Rect2 in bounds:
		if r.encloses(Rect2(origin,Vector2.ONE*CELL)):return null
	_rng.seed=903841+key.x*73259+key.y*5881
	var buckets:={}
	# Seed irregular islands on both the upper and lower shoulders. Densities
	# respond to local drainage, slope, a large-scale patch field and survey color.
	for iz in 8:
		for ix in 8:
			var p:=origin+Vector2(ix+_rng.randf(),iz+_rng.randf())*6.
			if p.y> -2624. or (p.y< -9498. and not _north.VALLEY.has_point(p)) or not _available(p,bounds):continue
			var dis:float=_north.road_distance(p.x,p.y)
			if dis<8.13 or dis>159.:continue
			var cover:=Color(.41,.0,.0,.0)
			if _cover:
				var uv:Vector2=(p-_north.ORIGIN)/_north.STEP
				if uv.x>=0. and uv.y>=0. and uv.x<_cover.get_width()-1 and uv.y<_cover.get_height()-1:
					cover=_cover.get_pixel(roundi(uv.x),roundi(uv.y))
					if cover.b>.34 or cover.g>.548:continue
			var patch:=_noise.get_noise_2dv(p)
			var near:=dis<29.
			var odds:=clampf(.391+.222*cover.r+patch*.771+(.243 if near else .0),.08,.964)
			if _rng.randf()>odds:continue
			var dy_x:float=(_north.height(p.x+2.,p.y)-_north.height(p.x-2.,p.y))*.25
			var dy_z:float=(_north.height(p.x,p.y+2.)-_north.height(p.x,p.y-2.))*.25
			var steep:=Vector2(dy_x,dy_z).length()
			var crag:=steep>.364 or _rng.randf()<.123
			var dry:=crag or patch<-.186
			var bloom:=not crag and dis<67. and _rng.randf()<.296
			var species:=_rng.randi_range(0,2)
			var radius:=_rng.randf_range(1.12,3.78)
			var count:=_rng.randi_range(6,12) if near else _rng.randi_range(4,8)
			if bloom:count+=6
			for j in count:
				var theta:=2.39996*j+ix*2.31
				var dir:=Vector2(cos(theta),sin(theta))
				var q:=p+dir*(radius*sqrt(j/float(count))*_rng.randf_range(.59,1.211))
				if floori(q.x/CELL)!=key.x or floori(q.y/CELL)!=key.y:continue
				if not _available(q,bounds):continue
				var kind:=species
				var size:=_rng.randf_range(.54,1.091)
				if j==0 and not dry and dis>11. and _rng.randf()<.54:
					kind=3+_rng.randi_range(0,1)
					size=_rng.randf_range(.659,1.188)
				elif crag and j%3!=2:
					kind=6 if (j==0 and dis<51.) or (j==3 and dis<16.) else 7
					size=_rng.randf_range(.39,1.613) if j>0 else _rng.randf_range(1.632,3.541)
				elif bloom and j>3:
					kind=8+(ix%2)
					size=_rng.randf_range(.381,.823)
				elif j%3==2 or (j>5 and not near):
					kind=5
					size=_rng.randf_range(.411,1.15)
				elif j>0 and _rng.randf()<.32:
					kind=_rng.randi_range(0,2)
				if steep>.935 and kind<6:continue
				if dis<13. and _north.road_distance(q.x,q.y)<7.02+size*.94:continue
				var model:Array=_forms[kind]
				var scale:float=size/model[1]
				var pos:=Vector3(q.x,_north.height(q.x,q.y),q.y)
				var angle:=_rng.randf_range(-PI,PI)
				var basis:=Basis(UP,angle)
				if kind in [5,6,7,8,9]:
					var normal:=Vector3(-dy_x,1.,-dy_z).normalized()
					basis=Basis(Quaternion(UP,normal))*basis
				basis=basis.scaled(Vector3(scale,scale*_rng.randf_range(.786,1.184),scale))
				var embedded:=.021+minf(.231,steep*.162)*size
				if kind in [6,7]:embedded+=size*.039
				pos.y-=embedded
				if not buckets.has(kind):buckets[kind]=[]
				buckets[kind].append(Transform3D(basis,pos-basis*model[2]))
	for p:Vector2 in _verges.get(key,[]):
		if p.y> -2624. or not _available(p,bounds):continue
		var cluster:=_noise.get_noise_2dv(p*.69)
		var flower:=cluster>-.016
		var plant:=8 if _rng.randf()<.56 else 9
		for i in (11 if flower else 7):
			var q:=p+Vector2(cos(i*2.4),sin(i*2.4))*(.692*sqrt(i))*_rng.randf_range(.56,1.367)
			if Vector2i((q/CELL).floor())!=key or not _available(q,bounds):continue
			var width:=_rng.randf_range(.397,.841)
			var kind:=plant if flower and i%3 else (5 if i%2 else 7)
			if i==0:
				kind=2 if cluster<.167 else 0
				width=_rng.randf_range(.574,1.082)
			elif i==1 and not flower:
				kind=1
				width=_rng.randf_range(.419,.724)
			elif i==2 and not flower:
				kind=6 if _rng.randf()<.82 else 7
				width=_rng.randf_range(.792,1.527)
			if _north.road_distance(q.x,q.y)<6.78+width*.912:continue
			var model:Array=_forms[kind]
			var s0:float=width/model[1]
			var embed:=.097 if kind in [6,7] else .036
			var at:=Vector3(q.x,_north.height(q.x,q.y)-embed,q.y)
			var b:=Basis(UP,_rng.randf_range(-PI,PI)).scaled(Vector3(s0,s0*_rng.randf_range(.74,1.14),s0))
			if not buckets.has(kind):buckets[kind]=[]
			buckets[kind].append(Transform3D(b,at-b*model[2]))
	if buckets.is_empty():return null
	var tile:=Node3D.new()
	for kind:int in buckets:
		var transforms:Array=buckets[kind]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=_forms[kind][0]
		mm.use_colors=kind<5
		mm.instance_count=transforms.size()
		for j in transforms.size():
			mm.set_instance_transform(j,transforms[j])
			if kind<5:
				var warm:=_rng.randf_range(.866,1.448)
				mm.set_instance_color(j,Color(warm,_rng.randf_range(.932,1.183),_rng.randf_range(.77,1.123)))
		var mi:=MultiMeshInstance3D.new()
		mi.multimesh=mm
		mi.visibility_range_end=[88.,98.,82.,133.,146.,43.,59.,91.,39.,51.][kind]
		mi.visibility_range_end_margin=8.
		if kind in [5,8,9]:mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tile.add_child(mi)
	add_child(tile)
	return tile


# Fractured local outcrops share the mountain's mineral material. Real moss
# scans are retained at the head of a clump, then taper into smaller shards.
func _scree()->ArrayMesh:
	var g:=Geo.new(_mats)
	var mat:="fort_verge" if _mats.has("fort_verge") else "main_stone_dark"
	var prev:=PackedVector3Array()
	const N:=13
	for k in 6:
		var ring:=PackedVector3Array()
		for j in N:
			var a:float=(j+k*.184)*TAU/N
			var r:float=[.372,.516,.503,.431,.317,.143][k]
			r*=.967+.092*sin(a*4.13)+.099*cos(a*2.871)+_rng.randf_range(-.093,.111)
			var h:float=[-.222,-.013,.117,.245,.319,.374][k]
			var p:=Vector3(cos(a)*r+.019*k,h+sin(a)*.082+_rng.randf_range(-.033,.036),sin(a)*r*.777)
			ring.append(p)
		if k>0:
			for j in N:
				var i:=(j+1)%N
				g.quad(mat,prev[j],prev[i],ring[i],ring[j])
		prev=ring
	for j in N:g.tri(mat,prev[j],prev[(j+1)%N],Vector3(.106,.392,.0))
	var mesh:=g.to_mesh()
	# The same photographed cliff texture as the cut bank, in world metres.
	# An isolated material keeps the shared city library untouched.
	var source:Texture2D=_north.material.get_shader_parameter("rock")
	if source:
		var granite:=StandardMaterial3D.new()
		granite.albedo_texture=source
		granite.albedo_color=Color("c4b7a8")
		granite.roughness=.893
		granite.uv1_triplanar=true
		granite.uv1_world_triplanar=true
		granite.uv1_scale=Vector3.ONE*.729
		mesh.surface_set_material(0,granite)
	return mesh

func _aster()->ArrayMesh:
	var g:=Geo.new(_mats)
	for j in 7:
		var a:=j*2.4
		var d:=Vector3(cos(a),.0,sin(a))
		var base:=d*.064
		var top:=d*(.099+.037*j)+UP*_rng.randf_range(.419,.732)
		g.cyl_between("leaf_willow",base,top,.006,4)
		for k in 4:
			var p:=base.lerp(top,.16+k*.161)
			var v:=d.rotated(UP,k*2.133)
			var side:=v.cross(UP)*.038
			g.quad("leaf_green",p,p+v*.067+UP*.063-side,p+v*.213+UP*.093,p+v*.067+UP*.063+side)
		for k in 8:
			var dir:=Vector3(cos(k*TAU/8.),.173,sin(k*TAU/8.))
			var wing:=dir.cross(UP)*.023
			var middle:=top+dir*.059
			g.quad("flower_white" if j%4 else "flower_purple",top,middle-wing,top+dir*.081,middle+wing)
		g.cyl("flower_gold",.022,.028,.018,top,6)
	return g.to_mesh()

