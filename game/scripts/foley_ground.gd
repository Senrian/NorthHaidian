extends RefCounted
## A metre-scale surface query shared by the two feet. The vegetation index,
## water curves, road masks and heightfields already belong to the live scene.
## No collision rays or extra copies of the forest data are needed.
const Hill=preload("res://scripts/baiwang.gd")
const River=preload("res://scripts/yuhe_shahe.gd")
const CELL:=16.
const UP:=Vector3.UP
const YARD:=Vector2(-935.,-2148.)
const LAKE_WEST:=-1090.
const XIADU:=Rect2(-6102.,-10180.7,28.,9.71)
const BRUSH_TYPES:=["sedge","fern_02","nettle_plant","shrub_02","feather","flower_gazania"]
enum { PAVING, SOIL, BOARD, GRASS, LITTER, GRIT, DAMP, SHALLOW, BRUSH, CROWN }

var world:CampusWorld
var habitat
var ginkgo
var shelter:=.0
var shade:=.0
var source:=Vector3.ZERO
var brush_point:=Vector3.ZERO
var _roads:Dictionary={}
var _cached:Dictionary={}
var _waters:Array=[]
var _sample:=Vector2.INF
var _local:=Vector2i(100000,100000)
var _boardwalk_end:=-10143.

func install(w:CampusWorld)->void:
	world=w
	habitat=w.get_node_or_null("Habitat")
	ginkgo=w.get_node_or_null("Ginkgo")
	_waters=w.map_data.get("waters",[])
	# Long avenues are indexed only along Z. A step tests the handful
	# of nearby paths instead of traversing the city data on every contact.
	for way in w.map_data.get("paths",[]):
		var r:Rect2=way.rect
		if absf(r.position.x+6091.)<.01 and absf(r.position.y+10171.)<.01:
			_boardwalk_end=r.end.y-2.8
		for line in range(floori(r.position.y/32.),floori(r.end.y/32.)+1):
			if not _roads.has(line):_roads[line]=[]
			_roads[line].append(r)

func _path(p:Vector2)->bool:
	for rect:Rect2 in _roads.get(floori(p.y/32.),[]):
		if rect.has_point(p):return true
	if not habitat:return false
	if p.y< -2620.:
		if not world.north:return false
		var local:Vector2=(p-world.north.ORIGIN)*.5
		var k:=roundi(local.y)*4097+roundi(local.x)
		if k<0 or (k>>3)>=habitat.north_mask.size():return false
		return (habitat.north_mask[k>>3]&(1<<(k&7)))!=0
	var at:=Vector2i((p+Vector2(1810.,2620.)).floor())
	var mask:Image=habitat.south_mask
	if mask and at.x>=0 and at.y>=0 and at.x<mask.get_width() and at.y<mask.get_height() and mask.get_pixelv(at).r>.5:return true
	var sub:=Vector2i(((p-habitat.CORNER)*2.).round())
	if sub.x<0 or sub.y<0 or sub.x>=habitat.MAP.x or sub.y>=habitat.MAP.y:return false
	var bit:int=sub.y*habitat.MAP.x+sub.x
	if (bit>>3)>=habitat.coverage.size():return false
	return (habitat.coverage[bit>>3]&(1<<(bit&7)))!=0

func _planks(p:Vector2,elevation:float)->bool:
	if p.y< -10000.:
		return XIADU.has_point(p) or (absf(p.x+6088.)<3.12 and p.y>=-10171. and p.y<_boardwalk_end)
	if elevation<.061:return false
	if absf(p.x-212.)<6.02 and p.y>=-2073.2 and p.y<River._river_at(212.).y+12.46:return true
	if absf(p.y+1980.)>163.:return false
	for x:float in River.DYKES:
		var width:=3.38 if x==LAKE_WEST else 2.72
		var reach:=River.LOOP.y*sqrt(1.-pow((x-River.LAKE.x)/River.LOOP.x,2.))-.917
		if absf(x-p.x)<width and absf(p.y-River.LAKE.y)<reach:return true
	# Raised wooden boarding stages at the two ferry landings.
	if absf(p.x+925.74)<1.079 and p.y> -2115.91 and p.y< -2111.69:return true
	if absf(p.x+1023.)<1.079 and p.y> -1847.26 and p.y< -1843.05:return true
	return false

func _water_edge(p:Vector2)->float:
	# Signed distance along the local normal of the ellipse. This avoids a
	# broad artificial band near the ends of long, narrow bodies of water.
	var best:=INF
	for pool in _waters:
		var v:Vector2=p-pool.c
		var r:Vector2=pool.r
		if absf(v.x)>r.x+3. or absf(v.y)>r.y+3. or minf(r.x,r.y)<=.001:continue
		var uv:=v/r
		var n:=uv.length()
		var d:=(n-1.)*n/maxf(.000001,(uv/r).length()) if n>.001 else -minf(r.x,r.y)
		var island:Vector2=pool.get("island",Vector2.ZERO)
		if island.x>.01 and island.y>.01:
			var inner:=v/island
			var w:=inner.length()
			if w>.001:d=maxf(d,(1.-w)*w/maxf(.000001,(inner/island).length()))
			else:d=maxf(d,minf(island.x,island.y))
		if absf(d)<absf(best):best=d
	if p.y< -2016. and p.y> -2431. and p.x>=-1810. and p.x<=510.:
		var banks:=River._river_at(p.x)
		var d:=maxf(banks.x-p.y,p.y-banks.y)
		if absf(d)<absf(best):best=d
	return best

func _yard_material(q:Vector2)->int:
	# Same cross paths, thresholds and loose gravel shoulders as yard_floor.
	var way:=q.distance_to(q.clamp(Vector2(0.,1.2),Vector2(0.,18.)))-1.15
	way=minf(way,q.distance_to(q.clamp(Vector2(.0,6.42),Vector2(12.65,6.42)))-.99)
	way=minf(way,q.distance_to(q.clamp(Vector2(12.62,1.81),Vector2(12.62,6.42)))-1.01)
	way=minf(way,q.distance_to(q.clamp(Vector2(-12.78,6.39),Vector2(-.49,6.39)))-.79)
	if way<=.0 or (absf(q.x)<7.22 and absf(q.y-2.)<3.11) or (absf(q.x-12.6)<4.09 and absf(q.y-4.3)<2.85):return PAVING
	if way<.49:return GRIT
	return LITTER if world.weather==1 or shade>.41 else SOIL

func _fallen(p:Vector3)->bool:
	if world.weather!=1 or not ginkgo:return false
	# Actual leaves resting on a paved path can be stepped on too.
	for leaf in ginkgo.leaves:
		if leaf.pos.y<leaf.floor_y+.03 and p.distance_squared_to(leaf.pos)<.152:return true
	return false

func _west_surface(pos:Vector3,p:Vector2,n:Vector3)->int:
	var road:float=world.west.trail(p)
	var height:float=pos.y-world.west.height(p.x,p.y)
	var dock:=p+Vector2(5910.,1980.)
	if absf(pos.y-169.157)<.085 and absf(dock.x)<150. and absf(dock.y+105.)<82.:return BOARD
	if dock.y< -4.97 and dock.y> -34.32 and absf(dock.x)<(2.4 if dock.y< -29.86 else 1.47):return BOARD
	if absf(p.x+5540.)<9.23 and p.y> -1152.58 and p.y< -1140.1 and height>.87:return BOARD
	if absf(p.x+2060.)<55.33 and absf(p.y+1040.)<20.23:return PAVING
	if (absf(p.x+3790.)<23. and p.y< -945. and p.y> -984.) or height>.20:return PAVING
	if n.y<.873:return GRIT
	if road<3.42:return GRIT if road>1.932 else SOIL
	var d:=((p+Vector2(5910.,2085.))/Vector2(159.,87.)).length()
	if d<1.114 and pos.y<168.91:return SHALLOW
	if d<1.155 and pos.y<169.34:return GRIT
	if shade>.47 or (world.weather==1 and shelter>.12):return LITTER
	return GRASS

func _outdoor(pos:Vector3,n:Vector3)->int:
	var p:=Vector2(pos.x,pos.z)
	if world.west and world.west.AREA.has_point(p):return _west_surface(pos,p,n)
	if world.north and p.y< -2620.:
		if absf(p.x+6324.)<5.485 and absf(p.y+6836.)<6.01 and pos.y>264.46:return BOARD
		if absf(p.x+6270.)<5.31 and absf(p.y+7378.)<4.63 and pos.y>=165.24:return BOARD
		if world.north.valley_distance(p)<3.:
			if absf(p.y+10080.)<12.2 and absf(p.x+1064.)<3.9:return PAVING
			return GRIT
		if world.north.ridge_distance(p)<1.81:return GRIT
	if _planks(p,pos.y):return BOARD
	var q:=p-YARD
	if absf(q.x)<18.12 and q.y> -5.78 and q.y<14.26:return _yard_material(q)
	if _fallen(pos):return LITTER
	if p.x< -1148. and p.y> -382. and p.y<430.:
		var height:=Hill.height(p.x,p.y)
		var distance:=Hill.path_distance(p.x,p.y)
		if pos.y-height>.324 or Hill._in_clearing(p):return PAVING
		if distance<1.49:return PAVING
		if distance<2.37:return LITTER if world.weather==1 else GRIT
		if n.y<.823:return GRIT
		if shade>.16 or world.weather==1:return LITTER
		return SOIL
	var elevation:=pos.y
	if p.y< -2620. and world.north:elevation-=world.north.height(p.x,p.y)
	if elevation>.279:return PAVING
	if p.y< -2000. and p.y> -2432. and (absf(p.x+457.)<3.93 or absf(p.x-345.)<3.93) and elevation>.04:return PAVING
	var water:=_water_edge(p)
	if elevation<.124 and water>-.226 and water<1.52:
		if water<.59:return SHALLOW
		return GRIT
	if _path(p):return PAVING
	if p.y< -2620. and world.north:
		var road:float=world.north.road_distance(p.x,p.y)
		if road<4.82:return PAVING
		if road<7.36:return GRIT
		if n.y<.832:return GRIT
	if shade>.707 or (world.weather==1 and shelter>.116):return LITTER
	return GRASS

func surface(pos:Vector3,zone:String,normal:=UP)->int:
	if not zone.is_empty():
		if zone in ["campus_xuetang","wok_room","farm_porch","city_gallery","qingchuan"] or zone.begins_with("xingxi_"):return PAVING
		return BOARD
	var at:=Vector2(pos.x,pos.z)
	if at.distance_squared_to(_sample)>2.89:canopy(pos)
	var surface_id:=_outdoor(pos,normal)
	if world.weather>=2 and surface_id==PAVING:return DAMP
	return surface_id

func canopy(pos:Vector3)->void:
	var p:=Vector2(pos.x,pos.z)
	_sample=p
	shade=0.
	shelter=0.
	source=pos+Vector3(2.,4.,1.)
	if world.west and world.west.AREA.has_point(p):
		var canopy_density:float=world.west.tree_cover(p)
		shade=canopy_density*smoothstep(2.79,6.53,world.west.trail(p))
		shelter=clampf(.18+canopy_density*.63+smoothstep(163.,295.,pos.y)*.206,.0,.92)
		return
	if not habitat:return
	var woods:Dictionary=habitat.poles if p.y< -2620. else habitat.trees
	var cell:=Vector2i((p/CELL).floor())
	var sum:=.0
	var strongest:=.0
	for x in range(cell.x-1,cell.x+2):
		for z in range(cell.y-1,cell.y+2):
			var k:=Vector2i(x,z)
			if not woods.has(k):continue
			var trees:PackedVector3Array=woods[k]
			for trunk in trees:
				if trunk.z<1.39:continue
				var d2:=p.distance_squared_to(Vector2(trunk.x,trunk.y))
				if d2>245.:continue
				var r:=clampf(1.87+.348*trunk.z,2.62,7.91)
				var local:=maxf(0.,1.-d2/(r*r))
				shade=maxf(shade,local)
				var proximity:=1.-smoothstep(3.,245.,d2)
				var weight:=proximity*proximity*minf(1.,r*.207)
				sum+=weight
				if weight>strongest:
					strongest=weight
					source=Vector3(trunk.x,pos.y+clampf(trunk.z*.468,2.24,6.82),trunk.y)
	shelter=1.-exp(-.377*sum)

func _read_plants(tile:Node3D)->PackedVector4Array:
	var found:=PackedVector4Array()
	for batch in tile.get_children():
		if not batch is MultiMeshInstance3D or String(batch.name) not in BRUSH_TYPES:continue
		var instances:MultiMesh=batch.multimesh
		if not instances or not instances.mesh:continue
		var bounds:=instances.mesh.get_aabb()
		var center:=bounds.get_center()
		var spread:=maxf(bounds.size.x,bounds.size.z)*.357
		var base:Transform3D=batch.global_transform
		for i in instances.instance_count:
			var xf:=base*instances.get_instance_transform(i)
			var height:=xf.basis.y.length()*bounds.size.y
			if height<.231:continue
			var p:=xf*center
			var radius:=clampf(spread*xf.basis.x.length()+.18,.237,.847)
			found.append(Vector4(p.x,p.y,p.z,radius))
	return found

func brush(pos:Vector3)->float:
	if not habitat:return 0.
	# Only inspect the resident 16 m cells touching the player's sleeves.
	# Cache compact bounds once per tile and invalidate on cell replacement.
	var p:=Vector2(pos.x,pos.z)
	var cell:=Vector2i((p/CELL).floor())
	if cell!=_local:
		_local=cell
		for k:Vector2i in _cached.keys():
			if (cell-k).length_squared()>2:_cached.erase(k)
	var nearest:=.0
	for x in range(floori((p.x-1.16)/CELL),floori((p.x+1.16)/CELL)+1):
		for z in range(floori((p.y-1.16)/CELL),floori((p.y+1.16)/CELL)+1):
			var key:=Vector2i(x,z)
			var tile:Node3D=habitat.tiles.get(key)
			if not is_instance_valid(tile):continue
			var id:=tile.get_instance_id()
			if not _cached.has(key) or _cached[key][0]!=id:
				_cached[key]=[id,_read_plants(tile)]
			var plants:PackedVector4Array=_cached[key][1]
			for plant in plants:
				var delta:=plant.y-pos.y
				if delta<-.127 or delta>1.68:continue
				var d2:=p.distance_squared_to(Vector2(plant.x,plant.z))
				if d2>=plant.w*plant.w:continue
				var pressure:=(1.-d2/(plant.w*plant.w))*clampf(delta+.39,.36,1.)
				if pressure>nearest:
					nearest=pressure
					brush_point=Vector3(plant.x,plant.y,plant.z)
	return nearest
