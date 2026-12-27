class_name CampusMapView
extends Control
## 手绘风格的校园示意地图：读取 CampusWorld.map_data，叠加地标与玩家位置。
## 世界坐标：x 向东，z 向南（地图上方为北，即 -z 朝上）。

const MAP_RECT := CampusWorld.MAP_RECT
signal picked(index:int)
var center:=MAP_RECT.get_center()
var zoom:=1.
var dragging:=false
var origin:=Vector2.ZERO
var hits:Array=[]
var last_draw:=0.

const C_BASE := Color(0.085, 0.105, 0.125, 1.0)
const C_GROUND := Color(0.150, 0.200, 0.165, 1.0)
const C_PATCH := Color(0.150, 0.200, 0.165, 1.0)
const C_LAWN := Color(0.290, 0.440, 0.290, 1.0)
const C_COURT := Color(0.250, 0.420, 0.600, 1.0)
const C_TRACK := Color(0.690, 0.360, 0.260, 1.0)
const C_FIELD := Color(0.300, 0.520, 0.330, 1.0)
const C_WATER := Color(0.330, 0.570, 0.720, 1.0)
const C_ISLAND := Color(0.260, 0.420, 0.290, 1.0)
const C_GOLD := Color(0.945, 0.805, 0.535, 1.0)
const C_TEXT := Color(0.975, 0.950, 0.900, 1.0)
const PATH_COLORS := {
	"road": Color(0.430, 0.465, 0.520),
	"path": Color(0.630, 0.585, 0.505),
	"path_light": Color(0.710, 0.660, 0.550),
	"plaza": Color(0.560, 0.530, 0.480),
	"plaza_light": Color(0.650, 0.600, 0.510),
	"plaza_top": Color(0.530, 0.500, 0.450),
	"sand": Color(0.720, 0.640, 0.470),
}

var world: CampusWorld
var player: PlayerController
var large := false
var active_index := -1
var font_bold: Font
var font_sans: Font

var _s := 1.0
var _ox := 0.0
var _oy := 0.0
var _t := 0.0


const Lake = preload("res://scripts/lake_sites.gd")
const Hill = preload("res://scripts/baiwang.gd")
const NORTH_BOUNDS:=Rect2(-7680.,-11324.,8192.,8704.)
const HILL_BOUNDS:=Rect2(-1790.,-382.,642.,812.)
const INK:=Color("142727")
const CREAM:=Color("fff6df")
const HIGHLIGHT:=Color("ffcf75")
const MAX_ZOOM:=72.
const COLORS:={
	"peak":Color("bcd49d"),"tree":Color("94d5a1"),"water":Color("86cdec"),
	"bird":Color("a6dccc"),"house":Color("efb78e"),"boat":Color("8fdcde"),
	"camera":Color("c9bae8"),"bike":Color("9cd3a9"),"wall":Color("e4c79b"),
	"gate":Color("ecd899"),"food":Color("ffa589"),"train":Color("eaa994"),
	"bookmark":Color("ffcf75"),"shop":Color("ffb79b")
}
# A stable order keeps clusters in place while the selection changes.
const MAJOR:=[0,37,41,42,46,48,50,52,55,54,45,29,23,34,39,47,60,64,57,62,35]
var sites:Array=[]
var selected_site:int=-1
var filter_group:String=""
var screen_ids:Array=[]
var _fallback:Array=[]
var _pins:Array=[]
var _hover:=-1
var _serif:Font
var _caption:StyleBoxFlat
var _chosen:StyleBoxFlat
var _panel:StyleBoxFlat
var _badges:Dictionary={}
var _pan_start:=Vector2.ZERO
var _pan_delta:=Vector2.ZERO
var _has_moved:=false
var _button:=0
var _spring:=PackedVector2Array()
var _lanes:=PackedVector2Array()
var _housing:Array=[]
var _contour_region:=Rect2()
var _contour_scale:=.0
var _contours:=PackedVector2Array()

func _plate(fill:Color,edge:Color,radius:int)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=fill
	s.border_color=edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.anti_aliasing=true
	return s

func _prepare_atlas(mats:Mats)->void:
	_serif=mats.get_font("serif_bold")
	_caption=_plate(Color("132423ed"),Color("94aaa049"),6)
	_chosen=_plate(HIGHLIGHT,Color("fff0bc"),7)
	_panel=_plate(Color("112424ed"),Color("90aa9945"),10)
	for key in COLORS:
		_badges[key]=_plate(INK,COLORS[key],9)
	for index in Landmarks.count():
		var lm:Dictionary=Landmarks.LIST[index]
		var kind:="gate"
		if index in [37,22,27,29,42,44,57,58,7]:kind="water"
		elif index in [39,40,41,60]:kind="peak"
		elif index in [50,51,52,53,67,68,69]:kind="wall"
		elif index in [23,34,45,48,54,62]:kind="train"
		elif index==46:kind="bird"
		elif index==59:kind="bike"
		elif index in [5,18,21,38,55,65]:kind="tree"
		_fallback.append({"pos":lm.pos,"name":lm.name,"group":"地标","category":kind})
	var f:=FileAccess.open("res://assets/habitat_creek.bin",FileAccess.READ)
	if f and f.get_buffer(4).get_string_from_ascii()=="HCK1":
		var n:=f.get_32()
		if f.get_length()==8+n*48:
			var profile:=f.get_buffer(n*48).to_float32_array()
			for k in range(0,profile.size(),36):_spring.append(Vector2(profile[k],profile[k+1]))
	var town=JSON.parse_string(FileAccess.get_file_as_string("res://assets/changping.bin"))
	if town is Dictionary:
		for lane in town.get("lanes",[]):
			_lanes.append(Vector2(lane[0],lane[1]))
			_lanes.append(Vector2(lane[2],lane[3]))
		_housing=town.get("homes",[]).duplicate()
	var villages=JSON.parse_string(FileAccess.get_file_as_string("res://assets/rural.bin"))
	if villages is Array:_housing.append_array(villages)
	mouse_exited.connect(_leave)
	visibility_changed.connect(_stop_pan)

func _fit_scale()->float:
	return maxf(.0001,minf((size.x-84.)/MAP_RECT.size.x,(size.y-78.)/MAP_RECT.size.y))

func _site_data()->Array:
	return sites if not sites.is_empty() else _fallback

func _world_detail(region:Rect2)->void:
	# A quiet survey grid uses game metres and stays anchored when panning.
	var step:=_unit(118./_s)
	var color:=Color(.711,.859,.773,.052)
	var x:=ceilf(region.position.x/step)*step
	while x<region.end.x:
		var sx:=_m(Vector2(x,.0)).x
		draw_line(Vector2(sx,0.),Vector2(sx,size.y),color,1.)
		x+=step
	var z:=ceilf(region.position.y/step)*step
	while z<region.end.y:
		var sy:=_m(Vector2(.0,z)).y
		draw_line(Vector2(.0,sy),Vector2(size.x,sy),color,1.)
		z+=step
	if _s>.086 and (region.intersects(HILL_BOUNDS) or region.intersects(NORTH_BOUNDS) or (world.west and region.intersects(world.west.AREA))):
		if not _contour_region.encloses(region) or not is_equal_approx(_s,_contour_scale):
			_contour_region=region.grow(72./_s)
			_contour_scale=_s
			_contours.clear()
			_trace_relief(HILL_BOUNDS,true)
			if world.north:_trace_relief(NORTH_BOUNDS,false)
			if world.west and _s>.16:_trace_relief(world.west.AREA,false,true)
		if _contours.size()>=2:draw_multiline(_points(_contours),Color(.811,.884,.627,.205),1.,true)
	if _s>.174 and region.intersects(NORTH_BOUNDS):
		var paths:=PackedVector2Array()
		for k in range(0,_lanes.size(),2):
			if not region.has_point(_lanes[k]) and not region.has_point(_lanes[k+1]):continue
			paths.append(_m(_lanes[k]))
			paths.append(_m(_lanes[k+1]))
		if paths.size()>1:draw_multiline(paths,Color("b7aa8e9b"),clampf(_s*3.,1.,5.),true)
		if _s>.385:
			for building in _housing:
				var c:=Vector2(building[0],building[1])
				if not region.has_point(c):continue
				var dim:=Vector2(building[2],building[3])*_s
				draw_set_transform(_m(c),-float(building[5]))
				draw_rect(Rect2(-dim*.5,dim),Color("d2ae88ad"))
			draw_set_transform(Vector2.ZERO)
	if _s>.37 and _spring.size()>1 and region.intersects(HILL_BOUNDS):
		var line:=_points(_spring)
		draw_polyline(line,Color("183a3b"),maxf(3.,_s*1.77),true)
		draw_polyline(line,Color("99dbdf"),maxf(1.6,_s*1.01),true)

func _trace_relief(bounds:Rect2,hill:bool,west:=false)->void:
	# Contours come from the actual two walking surfaces. Sample only the
	# current view plus a small margin, retaining the mesh during short drags.
	if not bounds.intersects(_contour_region):return
	var crop:=bounds.intersection(_contour_region)
	var step:=maxi(4,ceili(16./_s))
	var stride:=10. if hill else (20. if _s>.29 else 40.)
	var x0:=maxi(int(bounds.position.x),floori(crop.position.x/step)*step)
	var z0:=maxi(int(bounds.position.y),floori(crop.position.y/step)*step)
	var cols:=ceili((crop.end.x-x0)/step)+1
	var rows:=ceili((crop.end.y-z0)/step)+1
	var heights:=PackedFloat32Array()
	heights.resize(cols*rows)
	for j in rows:
		var z:=minf(bounds.end.y,z0+j*step)
		for i in cols:
			var x:=minf(bounds.end.x,x0+i*step)
			heights[j*cols+i]=Hill.height(x,z) if hill else (world.west.height(x,z) if west else world.north.height(x,z))
	for j in range(rows-1):
		var z:=float(z0+j*step)
		var h:=minf(step,bounds.end.y-z)
		for i in range(cols-1):
			var x:=float(x0+i*step)
			var w:=minf(step,bounds.end.x-x)
			var k:=j*cols+i
			var a:=heights[k]
			var b:=heights[k+1]
			var c:=heights[k+cols+1]
			var d:=heights[k+cols]
			var low:=minf(minf(a,b),minf(c,d))
			var high:=maxf(maxf(a,b),maxf(c,d))
			var level:=(floorf(low/stride)+1.)*stride
			while level<=high:
				if (a<level)!=(b<level):_contours.append(Vector2(x+w*(level-a)/(b-a),z))
				if (b<level)!=(c<level):_contours.append(Vector2(x+w,z+h*(level-b)/(c-b)))
				if (c<level)!=(d<level):_contours.append(Vector2(x+w*(level-d)/(c-d),z+h))
				if (d<level)!=(a<level):_contours.append(Vector2(x,z+h*(level-a)/(d-a)))
				level+=stride

func setup(world_ref: CampusWorld, player_ref: PlayerController, mats: Mats, is_large: bool) -> void:
	world = world_ref
	if not world.topo:
		var image:=Image.create_from_data(1024,1088,false,Image.FORMAT_RGB8,FileAccess.get_file_as_bytes("res://assets/topo.bin"))
		image.generate_mipmaps()
		world.topo=ImageTexture.create_from_image(image)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	player = player_ref
	large = is_large
	font_bold = mats.get_font("sans_bold")
	font_sans = mats.get_font("sans_medium")
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP if large else Control.MOUSE_FILTER_IGNORE
	if large:_prepare_atlas(mats)


func _process(delta: float) -> void:
	_t += delta
	if world != null and player != null and is_visible_in_tree() and _t-last_draw>.08:
		last_draw=_t
		queue_redraw()


func _m(p: Vector2) -> Vector2:
	return Vector2(_ox + p.x * _s, _oy + p.y * _s)


func _mrect(r: Rect2) -> Rect2:
	return Rect2(_ox + r.position.x * _s, _oy + r.position.y * _s, r.size.x * _s, r.size.y * _s)


func _ellipse_pts(c: Vector2, r: Vector2, n: int = 56) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(n):
		var a := TAU * float(i) / float(n)
		pts.append(_m(c + Vector2(cos(a) * r.x, sin(a) * r.y)))
	return pts


func _points(source:PackedVector2Array)->PackedVector2Array:
	var xf:=Transform2D(Vector2(_s,0),Vector2(0,_s),Vector2(_ox,_oy))
	return xf*source

func _overview_line(source:PackedVector2Array)->PackedVector2Array:
	# The main road contains a sample per metre. Skip subpixel segments
	# outside street scale, keeping the original endpoints and alignment.
	if not large or source.size()<1300 or _s>.76:return _points(source)
	var skip:=maxi(1,floori(1.26/_s))
	var simplified:=PackedVector2Array()
	for i in range(0,source.size()-1,skip):simplified.append(_m(source[i]))
	simplified.append(_m(source[-1]))
	return simplified

func _draw() -> void:
	if world == null:
		return
	var md: Dictionary = world.map_data
	if md.is_empty():
		return
	var pad := 10.0 if large else 4.0
	_s = minf((size.x - pad * 2.0) / MAP_RECT.size.x, (size.y - pad * 2.0) / MAP_RECT.size.y)
	if large:
		if size.x<186. or size.y<146.:return
		_s=_fit_scale()*zoom
	else:
		_s=minf(size.x,size.y)/385.
		center=Vector2(player.position.x,player.position.z)
	_ox=size.x*.5-center.x*_s
	_oy=size.y*.5-center.y*_s
	hits.clear()
	var region:=Rect2(center-size*.5/_s,size/_s).grow(8.)

	# —— 底图与校园边界 ——
	draw_rect(Rect2(Vector2.ZERO,size), Color("132528") if large else Color("172329"))
	if region.position.y< -2620.:
		draw_texture_rect(world.topo,_mrect(Rect2(-7680.,-11324.,8192.,8704.)),false,Color("accec4") if large else Color.WHITE)
	draw_rect(_mrect(Rect2(-1810.,-2620.,2320.,3098.)),Color("253b37") if large else C_BASE)
	if world.west and region.intersects(world.west.AREA):
		draw_texture_rect(world.west.topo,_mrect(world.west.AREA),false,Color("bed6ce"))
	var campus := Rect2(
		Vector2(CampusWorld.CAMPUS_X_MIN, CampusWorld.CAMPUS_Z_MIN),
		Vector2(CampusWorld.CAMPUS_X_MAX - CampusWorld.CAMPUS_X_MIN, CampusWorld.CAMPUS_Z_MAX - CampusWorld.CAMPUS_Z_MIN))
	draw_rect(_mrect(campus), Color("355646") if large else C_GROUND)
	draw_rect(_mrect(campus), Color(1.0, 1.0, 1.0, 0.16), false, 1.0)

	# —— 扩展片区底色（圆明园园区、方河等）——
	if md.has("zones"):
		for z in md["zones"]:
			var zr: Rect2 = z["rect"]
			var zc: Color = z["color"]
			draw_rect(_mrect(zr),zc.lerp(Color("314940"),.39) if large else zc)
	draw_rect(_mrect(Rect2(-1790,-382,642,812)),Color("294438"))
	for i in 15:
		var x:=-1706.+34.*i
		draw_rect(_mrect(Rect2(x,-1091,32.,207.)),Color("516334") if i%2 else Color("766834"))
	for strip in [Rect2(-1775,-1750,630,530),Rect2(-1737,-746,598,353),Rect2(-1711,-879,548,87)]:
		draw_rect(_mrect(strip),C_PATCH)
	if large:_world_detail(region)

	for water_key in ["river_polygon","yanqing_water"]:
		if water_key=="yanqing_water" and not region.intersects(NORTH_BOUNDS):continue
		if md.has(water_key):
			var outline:=_points(md[water_key])
			if outline.size()>=3:draw_colored_polygon(outline,C_WATER)
	# —— 道路、广场 ——
	for p in md["paths"]:
		var r: Rect2 = p["rect"]
		if not region.intersects(r) or maxf(r.size.x,r.size.y)*_s<.7:continue
		var col: Color = PATH_COLORS.get(p["kind"], PATH_COLORS["path"])
		if large:
			col=col.lerp(Color("cfbb93") if p["kind"]!="road" else Color("c6bcb2"),.64)
		draw_rect(_mrect(r),col)
	if world.west and region.intersects(world.west.AREA):
		var line:=_overview_line(world.west.road)
		var width:=clampf(5.5*_s,2.35,8.5)
		draw_polyline(line,Color("1a2c29"),width+2.1,true)
		draw_polyline(line,Color("ffcd80"),width,true)
		if _s>.109:
			var spur:=PackedVector2Array([_m(Vector2(-2085.,-1007.)),_m(Vector2(-2073.,-1021.)),_m(Vector2(-2060.,-1023.)),_m(Vector2(-2060.,-1037.))])
			draw_polyline(spur,Color("22352d"),width+1.4,true)
			draw_polyline(spur,Color("efd9ad"),width*.806,true)
			var arcade:=PackedVector2Array([_m(Vector2(-2107.,-1033.)),_m(Vector2(-2013.,-1033.))])
			draw_polyline(arcade,Color("eac090"),width,true)
		if large and selected_site>=Lake.FIRST+Lake.PIERS.size() and selected_site<Lake.FIRST+Lake.PIERS.size()+Lake.RACES.size():
			var row:Array=Lake.RACES[selected_site-Lake.FIRST-Lake.PIERS.size()]
			var start:Vector3=Lake.WEST.landing(row[1])
			var end:Vector3=Lake.WEST.landing(row[2])
			var first:int=world.west.nearest_index(Vector2(start.x,start.z))
			var last:int=world.west.nearest_index(Vector2(end.x,end.z))
			var route:=_overview_line(world.west.road.slice(first,last+1))
			draw_polyline(route,Color("133632"),width+5.,true)
			draw_polyline(route,Color("7be6c7"),width+1.6,true)
			draw_circle(route[-1],8.,Color("fff2c9"),true,-1.,true)
		if _s>.65 and region.has_point(Vector2(Lake.ORIGIN.x,Lake.ORIGIN.z)):
			var walk:=PackedVector2Array()
			for j in 129:walk.append(_m(Vector2(Lake.ORIGIN.x,Lake.ORIGIN.z)+Lake.ring(j/32.)))
			draw_polyline(walk,Color("efd5a4"),2.,true)
		if not large:
			for stop in world.west.Sites.STOPS:
				var p:=_m(Vector2(stop[2].x,stop[2].z))
				draw_circle(p,4.3,Color("233127"))
				draw_circle(p,2.8,Color("ffe3a4"))
	var trails:Array=md.get("trails",[])
	for j in trails.size():
		var line:=PackedVector2Array()
		for pt in trails[j]:line.append(_m(pt))
		draw_polyline(line,Color("f5c571") if j==0 else Color("9dd9d0"),clampf(_s*3.6,1.85,5.),true)
	for e in md["ellipses"]:
		var ec: Vector2 = e["c"]
		var eo: Vector2 = e["outer"]
		var ei: Vector2 = e["inner"]
		var ecol: Color = PATH_COLORS.get(e["kind"], PATH_COLORS["path"])
		draw_colored_polygon(_ellipse_pts(ec, eo), ecol)
		draw_colored_polygon(_ellipse_pts(ec, ei), C_PATCH)

	# —— 草坪、球场 ——
	for lr in md["lawns"]:
		var rl: Rect2 = lr
		draw_rect(_mrect(rl), C_LAWN)
	for cr in md["courts"]:
		var rc: Rect2 = cr
		draw_rect(_mrect(rc), C_COURT)
		draw_rect(_mrect(rc), Color(1.0, 1.0, 1.0, 0.35), false, 1.0)
		var mid := rc.position + rc.size * 0.5
		draw_line(_m(mid + Vector2(0.0, -rc.size.y * 0.5)), _m(mid + Vector2(0.0, rc.size.y * 0.5)), Color(1.0, 1.0, 1.0, 0.35), 1.0)

	# —— 运动场（跑道 + 内场） ——
	for tr in md["tracks"]:
		var tc: Vector2 = tr["c"]
		var to: Vector2 = tr["outer"]
		var ti: Vector2 = tr["inner"]
		draw_colored_polygon(_ellipse_pts(tc, to), C_TRACK)
		draw_colored_polygon(_ellipse_pts(tc, ti), C_FIELD)

	# —— 水系 ——
	for w in md["waters"]:
		var wc: Vector2 = w["c"]
		var wr: Vector2 = w["r"]
		var wi: Vector2 = w["island"]
		if not region.intersects(Rect2(wc-wr,wr*2.)):continue
		draw_colored_polygon(_ellipse_pts(wc, wr), C_WATER)
		draw_polyline(_closed(_ellipse_pts(wc, wr)), Color(1.0, 1.0, 1.0, 0.22), 1.0, true)
		if wi != Vector2.ZERO:
			draw_colored_polygon(_ellipse_pts(wc, wi), C_ISLAND)

	for isle in md.get("yuhe_islands",[]):
		if not region.has_point(isle[0]) and _s<.4:continue
		var rim:=_ellipse_pts(isle[0],isle[1])
		draw_colored_polygon(rim,C_ISLAND)
		if large and _s>.385:draw_polyline(_closed(rim),Color("b6cb92b6"),1.12,true)
	for path in md.get("cycleways",[]):
		if path.size()>1:draw_polyline(_points(path),Color("90c9af"),clampf(4.*_s,1.25,6.),true)
	if region.intersects(NORTH_BOUNDS):
		for rail in md.get("railway",[]):
			if rail.size()>1:
				var track:=_overview_line(rail)
				draw_polyline(track,Color("131f26"),3.4,true)
				draw_polyline(track,Color("859393"),1.25,true)
		for wall in md.get("walls",[]):
			if wall.size()>1:draw_polyline(_points(wall),Color("dbc8a7"),clampf(4.*_s,1.6,6.),true)
		if world.north and region.intersects(world.north.VALLEY):
			for path in [world.north.valley,world.north.alpine]:
				var route_ne:=_overview_line(path)
				draw_polyline(route_ne,Color("202e29"),5.4,true)
				draw_polyline(route_ne,Color("f3c47e"),2.85,true)
		if world.north and world.north.ridge.size()>0 and region.intersects(Rect2(-6848.,-8076.,896.,1328.)):
			var hike:=_overview_line(world.north.ridge)
			draw_polyline(hike,Color("142821"),4.6,true)
			draw_polyline(hike,Color("bce6a2"),2.48,true)
		if md.has("north_route"):
			var line:=_overview_line(md.north_route)
			var width:=clampf(11.*_s,2.6,15.)
			draw_polyline(line,Color("13252c"),width+2.,true)
			draw_polyline(line,Color("f5c57e"),width,true)

	if _s>.165:_regional_paths(md,region)
	# —— 建筑 ——
	for b in md["buildings"]:
		var rb: Rect2 = b["rect"]
		if not region.intersects(rb) or maxf(rb.size.x,rb.size.y)*_s<1.3:continue
		var bc: Color = b["color"]
		var srect := _mrect(rb)
		if large:
			bc=bc.lerp(Color("bb8662"),.358)
			if srect.size.x>6.:
				draw_rect(Rect2(srect.position+Vector2(1.7,2.2),srect.size),Color("0b201f9c"))
		draw_rect(srect,bc)
		draw_rect(srect, Color(0.02, 0.02, 0.03, 0.55), false, 1.0)
		if large and srect.size.x > 40.0 and srect.size.y > 14.0:
			draw_rect(srect.grow(-2.0), Color(1.0, 1.0, 1.0, 0.07), false, 1.0)

	# Overview names stay clear of the interactive label layer.
	if large:
		if zoom<1.94:
			for area in [["延  庆",Vector2(-4150.,-10320.)],["关  沟",Vector2(-6450.,-6490.)],
					["昌  平",Vector2(-2560.,-4720.)],["海  淀",Vector2(-3330.,-980.)]]:
				var sp:=_m(area[1])
				draw_string(_serif,sp,str(area[0]),HORIZONTAL_ALIGNMENT_CENTER,106.,25,Color("c6d8c495"))
		_draw_pins(_m(Vector2(player.position.x,player.position.z)))
	else:
		for i in Landmarks.count():
			var sp:=_m(Landmarks.LIST[i].pos)
			if not Rect2(Vector2.ZERO,size).has_point(sp):continue
			if i==active_index:draw_circle(sp,10.,Color(.94,.74,.35,.42))
			draw_circle(sp,4.6,Color(.04,.06,.095))
			draw_circle(sp,3.,Color.WHITE if i==active_index else C_GOLD)

	# —— 玩家位置与视野方向 ——
	if player != null and (not large or Rect2(Vector2.ZERO,size).has_point(_m(Vector2(player.position.x,player.position.z)))):
		var pp: Vector3 = player.camera.global_position if player.camera.top_level else player.global_position
		var p2 := _m(Vector2(pp.x, pp.z))
		p2.x = clampf(p2.x, 4.0, size.x - 4.0)
		p2.y = clampf(p2.y, 4.0, size.y - 4.0)
		var yaw: float = player.camera.global_rotation.y if player.camera.top_level else player.rotation.y
		var f := Vector2(-sin(yaw), -cos(yaw))
		if f.length_squared() < 0.01:
			f = Vector2(0.0, -1.0)
		f = f.normalized()
		var cone_r := 34.0 if large else 22.0
		var half := 0.62
		var cone := PackedVector2Array([
			p2,
			p2 + f.rotated(half) * cone_r,
			p2 + f.rotated(half * 0.5) * cone_r * 1.04,
			p2 + f * cone_r * 1.08,
			p2 + f.rotated(-half * 0.5) * cone_r * 1.04,
			p2 + f.rotated(-half) * cone_r,
		])
		draw_colored_polygon(cone, Color(0.945, 0.805, 0.535, 0.17))
		if large:
			draw_circle(p2,11.5,INK,true,-1.,true)
			draw_arc(p2,11.5,.0,TAU,32,HIGHLIGHT,1.65,true)
		var pulse := 10.0 + 2.4 * sin(_t * 3.0)
		draw_arc(p2, pulse, 0.0, TAU, 24, Color(0.945, 0.805, 0.535, 0.30 + 0.12 * sin(_t * 3.0)), 1.4, true)
		var side := Vector2(-f.y, f.x)
		var tip := p2 + f * 9.0
		var b1 := p2 - f * 5.2 + side * 5.2
		var b2 := p2 - f * 5.2 - side * 5.2
		var arrow := PackedVector2Array([tip, b1, b2])
		draw_colored_polygon(arrow, Color(1.0, 0.88, 0.56, 1.0))
		draw_polyline(_closed(arrow), Color(0.08, 0.07, 0.05, 0.95), 1.5, true)

	if large:
		_instruments()
	else:
		var nx:=size.x-15.
		var ny:=9.
		draw_colored_polygon(PackedVector2Array([Vector2(nx,ny),Vector2(nx-3.1,ny+6.5),Vector2(nx+3.1,ny+6.5)]),C_GOLD)
		draw_string(font_bold,Vector2(nx-5.,ny+17.5),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,10,C_GOLD)
	draw_rect(Rect2(Vector2.ZERO,size),Color(1.,1.,1.,.12),false,1.)

# Elevation and water symbols in the old atlas predate the walkable
# structures. Reuse the constructed route curves, including their endpoints.
func _regional_paths(md:Dictionary,region:Rect2)->void:
	if region.intersects(Rect2(-4090.,-9976.,195.,155.)) and md.has("haituo"):
		var shore:=_points(md.haituo)
		draw_colored_polygon(shore,Color("327389"))
		draw_polyline(_closed(shore),Color("b4d5b3"),1.35,true)
		draw_line(_m(Vector2(-3992.,-9818.)),_m(Vector2(-3992.,-9838.)),Color("ebce95"),clampf(_s*4.1,1.85,9.),true)
	if region.intersects(Rect2(-3030.,-8960.,761.,108.)):
		var a:=_m(Vector2(-2492.,-8912.))
		var b:=_m(Vector2(-3016.,-8912.))
		draw_line(a,_m(Vector2(-2305.,-8912.)),Color("f6daaa"),clampf(_s*7.,1.84,11.),true)
		draw_line(a,b,Color("2c3935"),4.9,true)
		draw_line(a,b,Color("f3b375"),1.88,true)
		for j in 9:
			var q:=a.lerp(b,j/8.)
			if not Rect2(Vector2.ZERO,size).has_point(q):continue
			draw_line(q-Vector2(0,4),q+Vector2(0,4),Color("302b20"),4.,true)
			draw_line(q-Vector2(0,3),q+Vector2(0,3),Color("ffc782"),1.8,true)
	if region.intersects(Rect2(-1150.,245.,760.,240.)):
		for lane in md.get("south_paths",[]):
			draw_polyline(_points(lane),Color("bcd7a79a"),clampf(_s*2.4,1.,4.),true)
	if not region.intersects(Rect2(-927.,-80.,565.,312.)) or not md.has("gallery"):return
	if _s>.48:
		for j in 5:
			var loop:=_ellipse_pts(Vector2(-792.,-12.+j*2.),Vector2(91.-j*14.,42.-j*5.))
			draw_polyline(_closed(loop),Color("b4d09f43"),1.,true)
	for i in md.cruises.size():
		var route:=_points(md.cruises[i])
		var selected:bool=selected_site==154+i or (i==2 and selected_site==155)
		var tint:=Color("ffdf91") if selected else Color("d8fbf2bd")
		if large and _s>.45:
			for j in range(0,route.size()-1,3):
				draw_polyline(route.slice(j,mini(route.size(),j+3)),tint,2.4 if selected else 1.34,true)
			draw_circle(route[0],3.47 if selected else 2.7,tint,true,-1.,true)
	var line:=_points(md.gallery)
	draw_polyline(line,Color("4a352d"),clampf(_s*4.4,3.,10.2),true)
	draw_polyline(line,Color("f6c082"),clampf(_s*2.76,1.67,7.8),true)
	var bridge:=_points(md.crossing)
	var width:=clampf(_s*5.12,2.48,13.6)
	draw_polyline(bridge,Color("354444"),width+2.,true)
	draw_polyline(bridge,Color("ffe7bc"),width,true)
	if _s>.87:
		var perpendicular:Vector2=(bridge[0]-bridge[1]).normalized().orthogonal()*(width*.5)
		for j in 18:
			var q:Vector2=bridge[0].lerp(bridge[1],j/17.)
			draw_line(q-perpendicular,q+perpendicular,Color("695d4ca3"),1.,true)

func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array(pts)
	if pts.size() > 0:
		out.append(pts[0])
	return out



func _pen(path:Array,tint:Color,width:=1.75)->void:
	var pts:=PackedVector2Array()
	for j in range(0,path.size(),2):pts.append(Vector2(path[j],path[j+1]))
	draw_polyline(pts,tint,width,true)

func _icon(kind:String,point:Vector2,scale0:float,tint:Color)->void:
	draw_set_transform(point,0.,Vector2.ONE*scale0)
	match kind:
		"peak":
			_pen([-9,6,-2,-7,5,6,-9,6],tint)
			_pen([-4,-2,-2,0,0,-2],tint,1.36)
			_pen([2,0,5,-4,9,6,5,6],tint)
		"tree":
			_pen([-6,4,-7,0,-5,-4,-1,-6,7,-7,6,-1,4,3,0,5,-5,5],tint)
			_pen([-7,8,3,-3],tint)
			_pen([-1,1,3,1],tint,1.4)
		"water":
			draw_arc(Vector2(0,-2),4.2,PI,TAU,16,tint,1.7,true)
			for y in [-1,4]:
				_pen([-9,y,-6,y+1,-3,y+1,0,y-1,3,y+1,6,y+1,9,y],tint)
		"bird":
			_pen([-8,-1,-4,0,1,-1,0,-5,2,-7,5,-6,6,-4,9,-3,5,-2,5,1,3,4,-2,4,-5,3,-8,-1],tint,1.65)
			_pen([-8,7,-4,6,1,7,7,6],tint,1.3)
			draw_circle(Vector2(3,-4),.77,tint,true,-1.,true)
		"boat":
			_pen([-8,3,8,3,5,7,-5,7,-8,3],tint)
			_pen([-1,2,-1,-8,6,0,1,0],tint)
			_pen([-4,-4,-7,0,-4,0],tint,1.4)
		"camera":
			_pen([-8,-4,-4,-4,-3,-6,3,-6,4,-4,8,-4,8,6,-8,6,-8,-4],tint)
			draw_arc(Vector2(0,1),3.2,.0,TAU,18,tint,1.6,true)
			draw_circle(Vector2(5.5,-1.7),.82,tint,true,-1.,true)
		"bike":
			for x in [-5.6,5.6]:draw_arc(Vector2(x,3),3.54,.0,TAU,18,tint,1.47,true)
			_pen([-5.6,3,-2,-2,3,-2,0,3,-5.6,3],tint,1.43)
			_pen([0,3,-3,-5,-5,-5,-1,-5],tint,1.47)
			_pen([5.6,3,2,-6,5,-6],tint,1.45)
		"wall":
			_pen([-8,6,-8,-6,-5,-6,-5,-3,-2,-3,-2,-6,2,-6,2,-3,5,-3,5,-6,8,-6,8,6,3,6,3,3,1,1,-1,1,-3,3,-3,6,-8,6],tint,1.58)
		"house":
			_pen([-9,-1,0,-8,9,-1],tint,2.)
			_pen([-6,-2,-6,6,-2,6,-2,1,2,1,2,6,6,6,6,-2],tint)
		"food":
			_pen([-8,0,8,0,7,3,3,6,-3,6,-7,3,-8,0],tint)
			_pen([-4,7,4,7],tint)
			for x in [-4,0,4]:_pen([x,-2,x-1,-4,x+1,-7],tint,1.47)
		"train":
			_pen([-6,5,-6,-5,-4,-7,4,-7,6,-5,6,5,-6,5],tint)
			_pen([-5,0,5,0],tint,1.47)
			_pen([0,-7,0,0],tint,1.47)
			for side in [-1,1]:
				draw_circle(Vector2(side*3,2.5),1.1,tint,true,-1.,true)
				_pen([side*3,5,side*6,8],tint)
		"shop":
			_pen([-8,-1,-6,-7,6,-7,8,-1,5,1,2,-1,0,1,-2,-1,-5,1,-8,-1],tint,1.65)
			_pen([-6,0,-6,7,6,7,6,0],tint,1.7)
			_pen([-2,6,-2,3,2,3,2,6],tint,1.6)
		"bookmark":
			_pen([-5,7,-5,-7,5,-7,5,7,0,3,-5,7],tint,1.9)
			_pen([-2,-3,2,-3],tint,1.48)
		_:
			# Swept eaves and the three bays of an old gate.
			_pen([-9,-5,-6,-4,0,-7,6,-4,9,-5],tint)
			_pen([-8,-2,8,-2],tint)
			_pen([-8,6,8,6],tint)
			for x in [-6,-2,2,6]:_pen([x,-2,x,6],tint,1.55)
	draw_set_transform(Vector2.ZERO)

func _unit(value:float)->float:
	var base:=pow(10.,floorf(log(maxf(.0001,value))/log(10.)))
	var x:=value/base
	return base*(1. if x<1.5 else (2. if x<3.5 else (5. if x<7.5 else 10.)))

func _hud_bounds()->Array[Rect2]:
	var boxes:Array[Rect2]=[Rect2(size.x-78.,8.,70.,80.),Rect2(9.,size.y-64.,234.,56.)]
	return boxes

func _instruments()->void:
	var north:=Vector2(size.x-42.,46.)
	draw_circle(north,31.,Color("102322ed"),true,-1.,true)
	draw_arc(north,30.,.0,TAU,52,Color("a4c6b66d"),1.2,true)
	for i in 24:
		var d:=Vector2.RIGHT.rotated(i*TAU/24.)
		draw_line(north+d*(23. if i%6==0 else 26.),north+d*28.,Color("c5ded292"),1.,true)
	draw_string(font_bold,north+Vector2(-14.,-9.),"北",HORIZONTAL_ALIGNMENT_CENTER,28.,14,CREAM)
	var q:=north+Vector2(0.,7.)
	draw_colored_polygon(PackedVector2Array([q+Vector2(0.,-12.),q+Vector2(7.,5.),q,q+Vector2(-7.,5.)]),HIGHLIGHT)
	draw_colored_polygon(PackedVector2Array([q+Vector2(0.,14.),q+Vector2(6.,7.),q+Vector2(.0,3.),q+Vector2(-6.,7.)]),Color("a9c3b9"))
	var metres:=_unit(96./_s)
	var span:=metres*_s
	var caption:=str(roundi(metres))+" 米" if metres<1000. else str(metres*.001)+" 千米"
	var fs:=14
	var tw:=font_sans.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
	var a:=Vector2(29.,size.y-32.)
	draw_style_box(_panel,Rect2(a-Vector2(14.,19.),Vector2(span+tw+38.,37.)))
	draw_line(a,a+Vector2(span,0.),CREAM,2.1,true)
	for j in 5:
		var pos:=a+Vector2(span*j*.25,0.)
		draw_line(pos+Vector2(0.,2.),pos-Vector2(0.,6. if j%2==0 else 3.),CREAM,1.5,true)
	draw_string(font_sans,a+Vector2(span+11.,5.),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,CREAM)


func _free(box:Rect2,others:Array[Rect2])->bool:
	for taken in others:
		if box.intersects(taken):return false
	return true

func _layout(data:Array,person:Vector2)->void:
	_pins.clear()
	var safe:=Rect2(Vector2(7.,7.),size-Vector2(14.,14.))
	var blocked:=_hud_bounds()
	var boxes:Array[Rect2]=blocked.duplicate()
	if safe.has_point(person):
		boxes.append(Rect2(person-Vector2(14.,14.),Vector2(28.,28.)))
	var order:=MAJOR.duplicate()
	for i in data.size():
		if not i in MAJOR:order.append(i)
	# Low zoom groups nearby sites. At street scale give each one a
	# nearby free position with a thin connector to its true location.
	var packing:=_s<.31
	for idx in order:
		if idx<0 or idx>=data.size():continue
		if not screen_ids.is_empty() and not screen_ids.has(idx):continue
		var site:Dictionary=data[idx]
		if filter_group!="" and site.get("group","地标")!=filter_group:continue
		var anchor:=_m(site.pos)
		if not Rect2(Vector2.ZERO,size).has_point(anchor):continue
		var p:=anchor.clamp(Vector2(26.,30.),size-Vector2(40.,26.))
		var nearest:=-1
		var dist:=INF
		for j in _pins.size():
			var d:float=_pins[j].at.distance_squared_to(p)
			if d<dist:
				nearest=j
				dist=d
		var radius:=55. if _s<.103 else 43.
		if packing and nearest>=0 and dist<radius*radius:
			_pins[nearest].ids.append(idx)
			continue
		var dest:=Vector2.INF
		var offsets:=[Vector2.ZERO]
		if not _free(Rect2(p-Vector2(17.,22.),Vector2(48.,40.)),boxes):
			for r in ([40.] if packing else [39.,56.,78.]):
				for a in [0,4,2,6,1,5,3,7]:
					offsets.append(Vector2.RIGHT.rotated(a*PI*.25)*r)
		for delta in offsets:
			var proposed:Vector2=(p+delta).round()
			var area:=Rect2(proposed-Vector2(17.,22.),Vector2(48.,40.))
			if safe.encloses(area) and _free(area,boxes):
				dest=proposed
				break
		if not dest.is_finite():
			if nearest>=0 and dist<124.*124.:
				_pins[nearest].ids.append(idx)
				continue
			# A lone site underneath the compass or scale still needs a hit.
			for corner in [Vector2(0.,-68.),Vector2(0.,79.),Vector2(-84.,0.),Vector2(84.,0.)]:
				var q:Vector2=(p+corner).clamp(Vector2(26.,30.),size-Vector2(40.,26.))
				var test:=Rect2(q-Vector2(17.,22.),Vector2(48.,40.))
				if _free(test,boxes):
					dest=q
					break
			if not dest.is_finite():
				if nearest>=0:_pins[nearest].ids.append(idx)
				continue
		boxes.append(Rect2(dest-Vector2(17.,22.),Vector2(48.,40.)))
		_pins.append({"at":dest,"ids":[idx],"label":Rect2(),"text":"","fs":16})
	var first:=-1
	var selected:=selected_site if selected_site>=0 else active_index
	var order_pins:=range(_pins.size())
	for k in _pins.size():
		var pin:Dictionary=_pins[k]
		var ids:Array=pin.ids
		pin.focus=ids.has(selected)
		pin.id=selected if pin.focus else ids[0]
		pin.true_at=_m(data[pin.id].pos)
		pin.symbol=str(data[pin.id].get("category","gate"))
		pin.hot=Rect2(pin.at-Vector2(16.,16.),Vector2(32.,32.))
		if ids.size()>1:pin.hot=Rect2(pin.at-Vector2(16.,21.),Vector2(48.,37.))
		for index in ids:hits.append([pin.hot,index])
		if pin.focus:first=k
	if first>=0:
		order_pins.erase(first)
		order_pins.push_front(first)
	for k in order_pins:
		var pin:Dictionary=_pins[k]
		var caption:=str(data[pin.id].name)
		if not pin.focus and _s<.235 and caption.contains(" · "):
			var parts:=caption.split(" · ")
			caption=parts[1] if pin.id in [51,53,56,59,62,67,68,69] else parts[0]
		var fs:=19 if pin.focus else (16 if _s<.13 else 17)
		var dims:=Vector2(ceilf(font_bold.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x)+16.,fs+11.)
		var xgap:=35.
		var offsets:=[Vector2(xgap,-dims.y*.5),Vector2(-dims.x-21.,-dims.y*.5),
				Vector2(-dims.x*.5,-dims.y-24.),Vector2(-dims.x*.5,22.),
				Vector2(xgap,7.),Vector2(-dims.x-21.,7.),Vector2(xgap,-dims.y-12.),Vector2(-dims.x-21.,-dims.y-12.)]
		for offset in offsets:
			var box:=Rect2((pin.at+offset).round(),dims)
			if not safe.encloses(box) or not _free(box.grow(2.),boxes):continue
			pin.label=box
			pin.text=caption
			pin.fs=fs
			boxes.append(box)
			hits.append([box,pin.id])
			break

func _pin_hit(p:Vector2)->int:
	for k in _pins.size():
		var pin:Dictionary=_pins[k]
		if pin.hot.has_point(p) or pin.label.has_point(p):return k
	return -1

func _choose(at:Vector2)->void:
	var hit:=_pin_hit(at)
	if hit<0:
		# Displaced icons retain a second, small hit at the true map point.
		# An actual label or icon always takes precedence over this fallback.
		var data:=_site_data()
		var best:=49.
		var real:=-1
		for group in _pins:
			for idx in group.ids:
				if idx>=data.size():continue
				var distance:=_m(data[idx].pos).distance_squared_to(at)
				if distance<best:
					best=distance
					real=idx
		if real>=0:picked.emit(real)
		return
	var pin:Dictionary=_pins[hit]
	var ids:Array=pin.ids
	var index:int=pin.id
	if ids.size()>1 and ids.has(selected_site):
		index=ids[(ids.find(selected_site)+1)%ids.size()]
	picked.emit(index)

func _label(rect:Rect2,title:String,fs:int,bright:bool)->void:
	draw_style_box(_chosen if bright else _caption,rect)
	var y:=rect.position.y+(rect.size.y-font_bold.get_height(fs))*.5+font_bold.get_ascent(fs)
	draw_string(font_bold,Vector2(rect.position.x+8.,roundf(y)),title,HORIZONTAL_ALIGNMENT_LEFT,-1.,fs,INK if bright else CREAM)

func _draw_pins(person:Vector2)->void:
	var data:=_site_data()
	if size.x<186. or size.y<146.:return
	_layout(data,person)
	var cursor:=get_local_mouse_position()
	_hover=-1 if dragging else _pin_hit(cursor)
	if not dragging:mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if _hover>=0 else Control.CURSOR_ARROW
	for pin in _pins:
		var pos:Vector2=pin.at
		var anchor:Vector2=pin.true_at
		if anchor.distance_squared_to(pos)>289.:
			draw_line(anchor,pos,Color("142724c4"),3.2,true)
			draw_line(anchor,pos,Color("fbe8bdda"),1.27,true)
			draw_circle(anchor,3.1,INK,true,-1.,true)
			draw_circle(anchor,1.83,HIGHLIGHT,true,-1.,true)
	for k in _pins.size():
		var pin:Dictionary=_pins[k]
		var pos:Vector2=pin.at
		var lit:bool=pin.focus or _hover==k
		var kind:String=pin.symbol
		if not COLORS.has(kind):kind="gate"
		var dye:Color=HIGHLIGHT if pin.focus else COLORS[kind]
		var r:=14. if lit else 12.7
		if lit:
			draw_circle(pos,r+5.2,Color(dye,.235),true,-1.,true)
			draw_arc(pos,r+3.7,.0,TAU,36,CREAM,1.45,true)
		draw_circle(pos+Vector2(.0,1.7),r+2.8,Color("030c0c92"),true,-1.,true)
		draw_circle(pos,r+1.83,INK,true,-1.,true)
		draw_circle(pos,r,dye,true,-1.,true)
		_icon(kind,pos,1. if lit else .94,INK)
		if pin.ids.size()>1:
			var num:=str(pin.ids.size())
			var badge:=Rect2(pos+Vector2(7.,-22.),Vector2(25. if num.length()>1 else 19.,19.))
			draw_style_box(_badges[kind],badge)
			draw_string(font_bold,badge.position+Vector2(0.,14.),num,HORIZONTAL_ALIGNMENT_CENTER,badge.size.x,13,CREAM)
		if pin.text!="":_label(pin.label,pin.text,pin.fs,lit)
	if _hover>=0:
		var pin:Dictionary=_pins[_hover]
		var title:=str(data[pin.id].name)
		if pin.ids.size()>1:
			title+="   "+str(pin.ids.find(pin.id)+1)+"/"+str(pin.ids.size())+"  再点切换"
		elif pin.text==title:return
		var w:=font_bold.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+16.
		var above:=cursor.y>85.
		var xy:=Vector2(clampf(cursor.x-w*.5,8.,size.x-w-8.),cursor.y+(-63. if above else 34.))
		_label(Rect2(xy.round(),Vector2(w,31.)),title,17,false)


func _leave()->void:
	_hover=-1
	if not dragging:mouse_default_cursor_shape=Control.CURSOR_ARROW
	queue_redraw()

func _stop_pan()->void:
	dragging=false
	_has_moved=false
	_button=0
	_pan_delta=Vector2.ZERO
	mouse_default_cursor_shape=Control.CURSOR_ARROW

func region_focus(index:int)->void:
	_stop_pan()
	if index==-1:
		zoom=1.
		center=MAP_RECT.get_center()
	elif index==-2 and player:
		center=Vector2(player.position.x,player.position.z)
		zoom=12.2 if center.y> -2620. else 7.9
	elif index==preload("res://scripts/palace_sites.gd").FIRST:
		center=Vector2(-562.,25.)
		zoom=clampf(864./(_fit_scale()*750.),1.,MAX_ZOOM)
	elif index==124:
		center=Vector2(-1110.,-9926.)
		zoom=clampf(535./(_fit_scale()*1200.),1.,MAX_ZOOM)
	elif index==113:
		center=Vector2(-865.,-480.)
		zoom=5.17
	elif index==110:
		center=Vector2(-6326.,-7410.)
		zoom=8.3
	elif index==101:
		center=Vector2(-4810.,-1650.)
		zoom=2.93
	elif index>=0 and index<Landmarks.count():
		center=Landmarks.LIST[index].pos
		zoom=19. if index==0 else 10.8
	queue_redraw()

func focus_site(index:int)->void:
	var data:=_site_data()
	if index<0 or index>=data.size():return
	_stop_pan()
	selected_site=index
	center=data[index].pos
	var target:=14.6 if center.y> -2620. else 10.9
	if data[index].get("group","") in ["室内","摄影","山水","足迹"]:target=24.
	if data[index].get("group","") in ["东北","山镇","钓鱼"]:
		zoom=31. if index in [124,125,126,127] else 19.
		queue_redraw()
		return
	if data[index].get("group","")=="园林":target=29.
	if data[index].get("group","")=="西山":target=6.8
	if data[index].get("group","")=="山湖":
		if data[index].category=="boat":
			center=Vector2(Lake.ORIGIN.x,Lake.ORIGIN.z)
			zoom=46.
		else:
			var trip:Array=Lake.RACES[index-Lake.FIRST-Lake.PIERS.size()]
			var first:Vector3=Lake.WEST.landing(trip[1])
			var last:Vector3=Lake.WEST.landing(trip[2])
			center=Vector2(first.x+last.x,first.z+last.z)*.5
			zoom=clampf(720./(_fit_scale()*first.distance_to(last)),2.93,18.)
			if index==Lake.FIRST+7:
				center=Vector2(-4810.,-1500.)
				zoom=3.52
		queue_redraw()
		return
	if index<13:target=22.
	zoom=clampf(maxf(target,zoom),1.,MAX_ZOOM)
	queue_redraw()

func _bounded(where:Vector2)->Vector2:
	var margin:=size*.297/(_fit_scale()*zoom)
	return where.clamp(MAP_RECT.position-margin,MAP_RECT.end+margin)

func _zoom_under(multiplier:float,point:Vector2)->void:
	if multiplier<=.0 or not is_finite(multiplier):return
	var old:=zoom
	zoom=clampf(old*multiplier,1.,MAX_ZOOM)
	if is_equal_approx(zoom,old):return
	var anchor:=(point-size*.5)/_fit_scale()
	center=_bounded(center+anchor*(1./old-1./zoom))
	if zoom<=1.:center=MAP_RECT.get_center()
	if dragging:
		_pan_start=center
		_pan_delta=Vector2.ZERO
		_has_moved=true
	queue_redraw()

func zoom_step(multiplier:float)->void:
	_zoom_under(multiplier,size*.5)

func _gui_input(event:InputEvent)->void:
	if not large:return
	if event is InputEventMouseMotion:
		if dragging:
			_pan_delta+=event.relative
			if _pan_delta.length_squared()>=20.:_has_moved=true
			if _has_moved:
				center=_bounded(_pan_start-_pan_delta/(_fit_scale()*zoom))
				mouse_default_cursor_shape=Control.CURSOR_MOVE
				queue_redraw()
		elif _hover!=_pin_hit(event.position):
			queue_redraw()
		else:return
	elif event is InputEventMouseButton:
		var p:Vector2=event.position
		if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
			region_focus(-1)
		elif event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE]:
			if event.pressed:
				origin=p
				_pan_start=center
				_pan_delta=Vector2.ZERO
				_has_moved=false
				_button=event.button_index
				dragging=true
			elif dragging and _button==event.button_index:
				var select:=not _has_moved and _button==MOUSE_BUTTON_LEFT and p.distance_to(origin)<5.
				_stop_pan()
				if select:_choose(p)
				queue_redraw()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var ticks:float=event.factor if event.factor>.0 else 1.
			_zoom_under(pow(1.285,ticks if event.button_index==MOUSE_BUTTON_WHEEL_UP else -ticks),p)
		else:return
	elif event is InputEventMagnifyGesture:
		_zoom_under(event.factor,event.position)
	elif event is InputEventPanGesture:
		center=_bounded(center+event.delta*27./(_fit_scale()*zoom))
		queue_redraw()
	else:return
	accept_event()
