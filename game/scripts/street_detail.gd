extends RefCounted
## Street-level details in the same world coordinates as the original road mesh.
## Keep the small geometry in short batches and off the global shadow pass.

const AUTUMN := ["dry_ochre","dry_amber","dry_brown","dry_green"]
var rng := RandomNumberGenerator.new()

static func build(w: CampusWorld) -> void:
	var street := new()
	HdUtil.finish_planters(w)
	street._build(w)

func _build(w: CampusWorld) -> void:
	rng.seed = 251239
	var groups := {}
	for tree in w.ymy_trees:
		if tree.kind not in ["plane","round","ginkgo","willow","poplar"]: continue
		var x:float = tree.x
		var z:float = tree.z
		var height := -1.
		if z > -661. and z < -296. and x in [-427.,-397.]:
			height = .06
		elif x > -183 and x < 470 and z in [139.5,164.5]:
			height = .06
		elif z < 470 and z > -170 and (absf(x-332.8)<.02 or absf(x-363.2)<.02 or absf(x-240.8)<.02 or absf(x-271.2)<.02):
			height = .06
		elif z in [-376.,-442.,-508.,-582.] and x < -250. and x > -540.:
			height = .06
		elif z < -866 and z > -974 and x > -357. and x < -324.:
			height = .066
		elif z < -790. and z > -826. and x > -762. and x < -491.:
			if z == -798.5: continue # trees already set in raised beds
			if absf(z+800.)<2.6 and absf(x+627.)<8.: continue
			if absf(z+811.)<1.4 or z < -817.: continue
			height = .066
		if height < 0.: continue
		var key := Vector2i(floori(x/100.),floori(z/100.))
		if not groups.has(key): groups[key] = Geo.new(w.mats.d)
		_well(groups[key],x,z,height)
	for g in groups.values():
		_finish(g,w,"TreePits",72.)

	# The walls of the subway plaza and the shared-bike parking strip collect leaves.
	var g := Geo.new(w.mats.d)
	for i in range(5):
		var z := -953.+i*16.5
		_leaf_drift(g,Vector3(-363.8,.066,z),1.4,5.9,46)
		_leaf_drift(g,Vector3(-358.,.066,z),1.3,2.8,23)
		_leaf_drift(g,Vector3(-337.,.066,z),2.,3.2,36)
	for z in [-895.,-914.,-939.]:
		_trench(g,-348.3,z,.066,PI*.5)
		_leaf_drift(g,Vector3(-351.3,.066,z),2.9,4.9,30)
	for z in [-892.,-916.,-941.]:
		_access(g,-343.4,z,.066)
	_leaf_drift(g,Vector3(-342.6,.066,-893.),2.95,2.77,67)
	_finish(g,w,"StationApron",96.)

	g = Geo.new(w.mats.d)
	for x in [-748.,-677.,-577.,-505.,-627.]:
		for z in [-795.65,-801.3]:
			if x==-627. and z < -800.: continue
			_leaf_drift(g,Vector3(x,.066,z),11.,1.35,64)
		_trench(g,x,-794.9,.066,0.)
	for x in [-614.,-641.]:
		_leaf_drift(g,Vector3(x,.066,-809.),2.4,10.,89)
	_leaf_drift(g,Vector3(-610.8,.066,-796.2),5.4,4.3,97)
	_leaf_drift(g,Vector3(-620.9,.066,-795.7),4.8,2.3,52)
	_access(g,-608.96,-796.13,.066)
	HdUtil.manhole(g,-611.71,-795.43)
	for z in [-805.8,-819.9]: _trench(g,-627.,z,.066,0.)
	# Keep the central pedestrian desire line clear of bike racks and planter edges.
	_tactile(g,-612.9,-807.2,31.2,PI*.5,.066)
	_tactile(g,-630.8,-791.6,35.47,0.,.066)
	_finish(g,w,"SoftwareParkApron",124.)

	for block in [Vector2(-659,-600),Vector2(-577,-526),Vector2(-504,-460),Vector2(-438,-397),Vector2(-374,-302)]:
		g = Geo.new(w.mats.d)
		var a:float = block.x
		var b:float = block.y
		for side:float in [-1.,1.]:
			var edge := -412.+side*12.
			var span := b-a
			var middle := b-span*.5
			_tactile(g,edge+side*1.57,middle,span-.48,PI*.5,.06)
			for k in range(ceili(span)):
				var length := minf(1.,span-k)
				g.box("curb",Vector3(.237,.119,length-.007),Vector3(edge+side*.11,.058,b-k-length*.5))
			for z in [middle-5.,b-3.5]:
				_inlet(g,edge-side*.24,z,.042,PI*.5)
				_leaf_drift(g,Vector3(edge+side*.42,.06,z),.22,4.7,33)
				_leaf_drift(g,Vector3(edge-side*.31,.042,z),.28,5.2,28)
			_access(g,edge+side*4.87,middle-4.,.06)
		_finish(g,w,"ShangdiSidewalk",103.)

	g = Geo.new(w.mats.d)
	for spot in [Vector2(-434.4,-336.), Vector2(-434.4,-352.), Vector2(-389.6,-530.), Vector2(-389.6,-512.)]:
		_parking(g,spot.x,spot.y)
	for x in [-120.,-86.,-40.,60.,150.,206.,408.,424.]:
		var z := 143.1 if x > 400 else 160.9
		g.push_tr(Vector3(x,.042,z),PI*.5)
		_bay(g,1.046)
		g.pop()
	_finish(g,w,"ParkingBays",150.)

func _finish(g:Geo,w:CampusWorld,label:String,limit:float)->void:
	var batch := g.commit(w.props_root,label,false)
	if not batch: return
	batch.visibility_range_end=limit
	batch.visibility_range_end_margin=5.

func _bay(g:Geo,half_width:float)->void:
	for s:float in [-1.,1.]:
		g.box("line_white",Vector3(.087,.008,5.82),Vector3(s*half_width,.006,0))
		g.box("line_white",Vector3(half_width*2.,.008,.085),Vector3(0,.006,s*2.95))

func _parking(g:Geo,x:float,z:float)->void:
	g.push_tr(Vector3(x,.071,z))
	g.box("parking",Vector3(2.55,.06,6.08),Vector3(0,-.03,0))
	_bay(g,1.15)
	_leaf_drift(g,Vector3(-1.04,0,-2.35),.17,.54,13)
	g.pop()

func _well(g:Geo,x:float,z:float,h:float)->void:
	g.push_tr(Vector3(x,h,z))
	g.box("street_soil",Vector3(1.29,.022,1.29),Vector3(0,.002,0))
	for j in range(4):
		g.push_tr(Vector3.ZERO,j*PI*.5)
		g.box("curb",Vector3(1.397,.108,.127),Vector3(-.064,.036,.702))
		g.box("grate_iron",Vector3(1.24,.023,.033),Vector3(0,.025,.618))
		g.pop()
	for s:float in [-1.,1.]:
		for j in range(19):
			var dx := (j-9)*.066
			var reach := .33 if absf(dx)<.32 else .60
			g.box("grate_iron",Vector3(.023,.019,reach),Vector3(dx,.023,s*(.602-reach*.5)))
		g.box("grate_iron",Vector3(.63,.022,.032),Vector3(0,.024,s*.287))
		g.box("grate_iron",Vector3(.03,.022,.567),Vector3(s*.312,.024,0))
	_leaf_drift(g,Vector3(.24,.035,0),.34,.56,17)
	var side:=1. if rng.randf()<.5 else -1.
	_leaf_drift(g,Vector3(side*1.14,0,.47),.36,1.84,rng.randi_range(16,37))
	_leaf_drift(g,Vector3(.37,0,-1.32),1.53,.51,16)
	g.pop()

# Curled leaves sit on either side of a raised midrib. Long, broken clusters
# concentrate along the kerb rather than filling the middle of the footway.
func _leaf_drift(g:Geo,p:Vector3,rx:float,rz:float,count:int)->void:
	for i in count:
		var theta:=rng.randf_range(0.,TAU)
		var size:=rng.randf_range(.036,.092)
		var base:=p+Vector3(rng.randf_range(-rx,rx),.003,rng.randf_range(-rz,rz))
		var twig:=Vector3(sin(theta),0,cos(theta))*size
		var span:=Vector3(twig.z,0,-twig.x)*rng.randf_range(.37,.73)
		var mid:=base+Vector3.UP*size*.102
		var stem:=base-twig*.85
		var tip:=base+twig+Vector3.UP*size*rng.randf_range(.06,.29)
		var mat:String=AUTUMN[rng.randi()%4]
		for s:float in [-1.,1.]:
			var lobe:=base+span*s+twig*.16
			if s>0.:
				g.tri(mat,stem,lobe,mid)
				g.tri(mat,mid,lobe,tip)
			else:
				g.tri(mat,stem,mid,lobe)
				g.tri(mat,mid,tip,lobe)

func _inlet(g:Geo,x:float,z:float,h:float,yaw:float)->void:
	g.push_tr(Vector3(x,h,z),yaw)
	g.box("grate_iron",Vector3(.795,.019,.402),Vector3(0,.001,0))
	g.box("tire",Vector3(.725,.007,.337),Vector3(0,.009,0))
	for i in 13:
		g.box("grate_iron",Vector3(.029,.011,.339),Vector3((i-6)*.055,.015,0))
	g.box("grate_iron",Vector3(.73,.013,.021),Vector3(0,.016,0))
	g.pop()

func _trench(g:Geo,x:float,z:float,h:float,yaw:float)->void:
	g.push_tr(Vector3(x,h,z),yaw)
	g.box("grate_iron",Vector3(4.87,.016,.216),Vector3(0,0,0))
	for i in 4:
		g.box("tire",Vector3(1.173,.004,.137),Vector3((i-1.5)*1.216,.009,0))
	for j in 86:
		g.box("grate_iron",Vector3(.032,.009,.161),Vector3((j-42.5)*.056,.012,0))
	g.pop()

func _access(g:Geo,x:float,z:float,h:float)->void:
	g.push_tr(Vector3(x,h,z))
	g.box("grate_iron",Vector3(.769,.009,.612),Vector3(0,.002,0))
	g.box("black_iron",Vector3(.711,.007,.556),Vector3(0,.006,0))
	g.box("grate_iron",Vector3(.68,.009,.52),Vector3(0,.009,0))
	for i in 12:
		for s:float in [-1.,1.]:
			g.box("steel_gray",Vector3(.015,.007,.096),Vector3((i-5.5)*.053,.015,s*.182))
	for i in [-1.,1.]:
		g.box("tire",Vector3(.03,.009,.069),Vector3(i*.283,.014,0))
	g.pop()

func _tactile(g:Geo,x:float,z:float,length:float,yaw:float,h:float)->void:
	g.push_tr(Vector3(x,h,z),yaw)
	g.box("tactile",Vector3(length,.022,.327),Vector3(0,.001,0))
	for i in range(4):
		g.box("tactile_rib",Vector3(length-.63,.009,.034),Vector3(0,.016,(i-1.5)*.076))
	for i in range(1,int(length/.32)):
		g.box("main_stone_dark",Vector3(.006,.006,.324),Vector3(-length*.5+i*.32,.013,0))
	for s:float in [-1.,1.]:
		for u in range(4):
			for v in range(4):
				g.cyl("tactile_rib",.013,.018,.01,Vector3(s*(length*.5-.155)+(u-1.5)*.076,.012,(v-1.5)*.076),6)
	g.pop()
