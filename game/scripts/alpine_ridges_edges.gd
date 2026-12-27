extends RefCounted
## Grounded skirts at the lift stations and shore. Widths in metres. The
## margins follow the walkable rectangles, including the elevated deck's apron.
const Surface=preload("res://scripts/royal_gardens_surface.gd")
const U:=Vector3.UP
const FOOT:=Vector2(-2492.,-8912.)
const RIDGE:=Vector2(-3016.,-8912.)
const LAKE:=Vector2(-3968.,-9904.)
const DECK:=Rect2(-29.96,57.91,17.94,12.28)
const WALK:=Rect2(-25.73,70.03,3.46,9.32)
const PLATFORM:=Rect2(21.55,-17.72,15.85,11.01)
const STAIRS:=Rect2(17.83,-14.06,4.05,3.71)
const TRAIL_SIGN:=Vector2(-3871.6,-9790.)
enum {LOWER,UPPER,PIER,CAMP,PATH,CLOUD,CREST}
var site
var batch
var decal:ShaderMaterial
var ground:Surface
var rng:=RandomNumberGenerator.new()
var zone:=0
var pieces:=0
var patches:=0
var atlas:=0
var margin_count:=0

func install(s)->void:
	site=s
	batch=s.layers
	decal=ShaderMaterial.new()
	decal.shader=preload("res://scripts/alpine_ridges_margin.gdshader")
	decal.set_shader_parameter("humus",s.n.material.get_shader_parameter("soil"))
	decal.set_shader_parameter("leaves",s.n.material.get_shader_parameter("litter"))
	batch.weather.append(decal)
	var herbs:=preload("res://scripts/baiwang_paths_herbs.gd").new()
	var turf_mat:Material=batch.specs["globe"].mesh.surface_get_material(0)
	for i in [1,2]:
		batch.register("woodflower"+str(i),herbs._flowers(i,false,turf_mat),null,19.,41.,false,
			herbs._flowers(i,true,turf_mat),12.87)
	for i in 6:
		var f=batch.specs.get("stone"+str(i))
		if not f or not f.proxy:continue
		batch.register("flint"+str(i),f.proxy,null,37.,39.,false,null,.0,f.span,f.center)
	# The same broad shrub also serves larger groves. Keep the close model
	# local to these footpaths and give the shadowless proxy a short horizon.
	for i in 2:
		var key:="alpineshrub"+str(i)
		if not batch.specs.has(key):continue
		var f=batch.specs[key]
		batch.register("woodedge"+str(i),f.mesh,null,22.,98.,true,f.proxy,22.)
	var start:int=batch.count
	for i in 7:
		zone=i
		ground=Surface.new()
		rng.seed=281272+zone*77
		match i:
			LOWER:_lower()
			UPPER:_upper()
			PIER:_pier()
			CAMP:_camp()
			PATH:_path()
			CLOUD:_cloud()
			CREST:_crest()
		_flush()
		if i%2==0:await site.get_tree().process_frame
	pieces=batch.count-start

func _flush()->void:
	if ground.positions.is_empty():return
	var mi:=MeshInstance3D.new()
	mi.name="LeafLitter"+str(zone)+"_"+str(atlas)
	atlas+=1
	mi.mesh=ground.finish(decal)
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	mi.visibility_range_end=68.
	site.add_child(mi)
	ground=Surface.new()

func _rf(a:float,b:float)->float:return rng.randf_range(a,b)
func _radius(r:float)->Vector2:return Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*r
func _walk(q:Vector2,a:Vector2,b:Vector2,d:float)->bool:
	return q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,a,b))<d*d
func _no_step(q:Vector2,r:float,solid:bool)->bool:
	match zone:
		LOWER:
			var p:=q-FOOT
			if absf(p.y)<(8.56 if solid else 5.08)+r:return true
			if p.x> -8.41-r and absf(p.y)<13.56+r:return true
			if p.x>15.85-r or (p.x> -3.1-r and absf(p.y)>29.5-r):return true
		UPPER:
			var p:=q-RIDGE
			if absf(p.y)<4.65+r:return true
			if p.x<19.67+r and p.x> -8.66-r and absf(p.y)<15.09+r:return true
			if PLATFORM.grow(r).has_point(p) or STAIRS.grow(r).has_point(p):return true
			if solid and site.STEPS[0].grow(r).has_point(q):return true
		PIER:
			var p:=q-LAKE
			if DECK.grow(r).has_point(p) or WALK.grow(r).has_point(p):return true
			if p.y>74.8-r:return true
			if site.height(q)<114.79:return true
		CAMP:
			var p:=q-LAKE
			if Rect2(38.31,-61.48,11.43,8.96).grow(r).has_point(p):return true
			if _walk(p,Vector2(42.,-51.),Vector2(43.,-103.),1.83+r):return true
			if _walk(p,Vector2(32.,-45.),Vector2(87.,-51.),1.97+r):return true
			if absf(p.y+61.+2.16*sin(.087*p.x)+1.14*sin(.151*p.x))<1.96+r:return true
		PATH:
			if q.distance_squared_to(TRAIL_SIGN)<pow(.391+r,2.):return true
			if q.x< -3877. and q.y< -9775.14 and q.y> -9782.1:return true
			if site.n.valley_distance(q)<(2.41 if solid else 1.78)+r:return true
		CLOUD,CREST:
			if site._lane(q,1.646+r):return true
			for rect:Rect2 in site.STEPS:
				if rect.grow(r).has_point(q):return true
	return false

func _pos(q:Vector2)->Vector3:
	var p:Vector3=site.land(q)
	if zone in [PIER,CAMP] and p.y>=114.99:p.y+=.024
	return p

func _litter(q:Vector2,w:float,depth:float)->void:
	if _no_step(q,w*(.724 if zone==PATH else .387),false):return
	var corner:=ground.positions.size()
	var paint:=Color(_rf(.16,.882),_rf(.13,.947),_rf(.071,.78))
	var up:Vector3=site.slope(q)
	var twist:=rng.randf()*TAU
	var pivot:=_pos(q)+U*.019
	ground.vertex(pivot,up,Vector2.ONE,paint)
	for i in 10:
		var edge:=Vector2.from_angle(i*TAU/10.)*Vector2(w,depth)*_rf(.741,1.06)
		var p:=_pos(q+edge.rotated(twist))
		ground.vertex(p+U*.016,up,Vector2.ZERO,paint)
		ground.faces.append_array(PackedInt32Array([corner,corner+i+1,corner+(i+1)%10+1]))
	margin_count+=1

func _sprig(q:Vector2,style:String,width:float,h:float)->void:
	if _no_step(q,.49*width,false):return
	var color:=Color(_rf(.768,1.023),_rf(.05,.819),rng.randf())
	var tilt:=U.lerp(site.slope(q),.673).normalized()
	batch.place(style,_pos(q)-U*.015,width,h,rng.randf()*TAU,color,tilt)

func _pebble(q:Vector2,width:float,ratio:float)->void:
	if _no_step(q,width*.67,true):return
	var color:=Color(rng.randf(),_rf(.431,.953),rng.randf(),_rf(.49,.933))
	var n:=U.lerp(site.slope(q),.771).normalized()
	var id:=str(rng.randi_range(0,5))
	var key:="flint"+id if width<.798 and batch.specs.has("flint"+id) else "riprap"+id
	batch.place(key,_pos(q)-U*.048*width,width,ratio,rng.randf()*TAU,color,n)
	if width>.334:_litter(q,width*.726,width*.584)

func _copse(q:Vector2,w:float)->void:
	if _no_step(q,w*.66,true) or site._reserved(q,w*.315):return
	var key:="woodedge"+str(rng.randi_range(0,1))
	if not batch.specs.has(key):return
	var spec=batch.specs[key]
	var width:float=w/maxf(.1,spec.mesh.get_aabb().size.y)
	batch.place(key,_pos(q)-U*.067,width,_rf(.733,.998),rng.randf()*TAU,Color.WHITE)
	site.reserve(q,w*.369)
	_litter(q,w*1.08,w*.798)

func _drift(q:Vector2,r:float,num:int,herb:String,scale:=1.)->void:
	patches+=1
	if r<2.4:_litter(q,r*1.033,r*.727)
	for j in num:
		var dominant:=j%5==0
		var root:=q+_radius(r)
		var width:=_rf(.49,1.263)*scale
		var key:="tussock" if not dominant else herb
		if key=="violet" and (j>0 or patches%5!=1):key="woodflower1"
		if key=="briar":key="woodflower2"
		if key=="fern" and (j>0 or patches%2==0):key="woodflower2"
		_sprig(root,key,width*(_rf(.76,1.) if key in ["globe","burnet","tussock","woodflower1","woodflower2"] else .625),_rf(.713,1.119))

func _knoll(q:Vector2,w:float,style:String)->void:
	_pebble(q,w,_rf(.573,1.136))
	for j in 6:
		var at:=q+_radius(w*.823)
		_pebble(at,w*_rf(.123,.476),_rf(.413,1.212))
		if j==2:_copse(at+_radius(.586),w*.674)
	_drift(q,w*1.12,21,style)


func _lower()->void:
	# Banks on each side of the lift rise into the wooded cut. Keep one
	# long, open swathe beneath the ascending and descending cabins.
	for side:float in [-1.,1.]:
		for i in 121:
			var s:float=i/120.
			var at:=FOOT+Vector2(-10.1-152.*s+_rf(-2.46,2.38),side*_rf(10.68,45.76+46.*s))
			if _no_step(at,3.31,true):continue
			if site.climate(at*.636)<-.272:continue
			var tree:String=["pine0","juniper0","round0","pine1","poplar0"][rng.randi_range(0,4)]
			site._plant(at,tree,_rf(6.374,14.74))
		for i in 57:
			var at:=FOOT+Vector2(_rf(-62.,11.),side*_rf(12.1,30.))
			if i%9==1:_knoll(at,_rf(.86,2.244),"fern")
			else:
				_copse(at,_rf(.69,1.81))
				if i%2==1:_drift(at,1.93,14,"aster" if i%3 else "briar")
	for pos in [[-15.1,-16.77,9.5],[-9.4,-17.5,8.26],[-3.96,-20.4,10.42],[2.87,-18.5,8.93],
			[13.53,-21.47,11.12],[-7.33,21.6,9.41]]:
		site._plant(FOOT+Vector2(pos[0],pos[1]),"pine1" if pos[1]< -20. else "juniper0",pos[2],true)
	for pos in [[-3.74,-14.8,1.71],[-1.93,-15.36,1.38],[2.47,-16.5,1.53],[7.,-14.99,.97],
			[13.91,-15.71,1.047],[-11.31,-9.12,1.75],[-9.73,11.19,1.45],[-16.23,11.4,1.96]]:
		_knoll(FOOT+Vector2(pos[0],pos[1]),pos[2],"fern")
	for i in 65:
		var at:=FOOT+Vector2(_rf(-16.9,14.46),_rf(-17.,-13.83))
		_drift(at,_rf(.616,1.246),9,"aster" if i%4 else "violet",.815)
	for i in 39:
		var at:=FOOT+Vector2(_rf(-13.7,9.51),_rf(13.42,16.7))
		_drift(at,_rf(.71,1.262),8,"violet",.841)

func _upper()->void:
	# The step cut itself remains open. Short fescue and meadow flowers
	# wrap the stone footing, with larger rocks only beyond its corners.
	for pt in [[19.97,-18.64,1.43],[21.35,-20.53,1.87],[23.1,-20.83,1.62],[30.2,-19.43,1.36],
			[34.74,-20.74,1.79],[30.81,-5.81,.77],[38.53,-6.86,.82],[21.25,8.77,1.89],
			[21.783,-5.864,1.093],[23.034,-5.67,1.188],[24.09,-5.556,.818],
			[4.48,17.7,1.21],[1.47,-11.36,.74],[-8.93,-11.34,.663],[-10.3,10.3,1.697]]:
		_knoll(RIDGE+Vector2(pt[0],pt[1]),pt[2],"aster")
	for row in [[20.49,-16.98,1.62],[20.64,-15.11,.813],[20.704,-9.03,1.19],[20.68,-6.47,1.614],
			[26.64,-5.71,1.32],[23.1,-18.58,1.741],[14.78,-16.96,1.664],[24.2,7.97,1.686]]:
		_drift(RIDGE+Vector2(row[0],row[1]),row[2],27,"globe",1.086)
	for i in 136:
		var q:=RIDGE+Vector2(_rf(14.9,44.6),_rf(-21.36,-4.197))
		if i%8==1:_copse(q,_rf(.526,1.092))
		_drift(q,_rf(.611,1.32),10,"violet" if i%4==2 else "burnet",.928)
	for i in 28:
		var q:=RIDGE+Vector2(_rf(20.1,43.1),_rf(7.42,16.79))
		_drift(q,1.628,16,"aster")
		if i%2==1:_copse(q,_rf(.733,1.67))

func _pier()->void:
	for sign0:float in [-1.,1.]:
		for i in 47:
			var p:=Vector2(-24.+sign0*_rf(2.09,10.12),_rf(70.41,74.55))
			if sign0>0. and p.x> -20. and p.y>72.5:continue
			var q:=LAKE+p
			if i%17==1:_copse(q,_rf(.37,.717))
			if i%6==1:_pebble(q,_rf(.267,.69),_rf(.472,.871))
			_drift(q,_rf(.526,1.12),9,"violet" if i%3 else "aster",_rf(.711,.979))
		for j in 21:
			var p:=Vector2((-30.1 if sign0<0. else -11.69)+sign0*_rf(.53,4.62),_rf(64.6,71.64))
			var q:=LAKE+p
			if j%6==1:_knoll(q,_rf(.53,.968),"fern")
			for k in 5:
				var style:="rush" if k%3 else "straw"
				_sprig(q+_radius(.666),style,_rf(.45,.917),_rf(.401,.737))
	for p in [[-27.8,71.11,.82],[-26.91,71.41,.513],[-20.98,70.85,.662],[-19.64,71.21,.429]]:
		_knoll(LAKE+Vector2(p[0],p[1]),p[2],"fern")

func _camp()->void:
	for p in [[35.9,-55.41,.81],[37.,-55.8,.64],[48.6,-52.05,.553],[51.37,-53.7,.854],
			[52.77,-54.24,1.18],[32.556,-52.46,.621]]:
		var q:=LAKE+Vector2(p[0],p[1])
		_knoll(q,p[2],"violet")
	for row in [[35.,-55.8],[36.18,-49.47],[51.1,-53.2],[33.291,-52.9],[47.,-52.112]]:
		var c:=LAKE+Vector2(row[0],row[1])
		for i in 11:
			var at:=c+_radius(2.11)
			if i%5==4:_copse(at,_rf(.522,.873))
			_drift(at,.876,12,"globe" if i%2==1 else "aster",.931)

func _path()->void:
	# Follow the first two switchbacks with clusters just outside the
	# trampled shoulder. Keep the trailhead board visible from its marker.
	var line:PackedVector2Array=site.n.alpine
	for i in range(4,mini(156,line.size()-1),2):
		if i==50 or i==100:_flush()
		var d:=(line[i+1]-line[i-1]).normalized()
		for side:float in [-1.,1.]:
			var edge:=d.orthogonal()*side
			var q:=line[i]+edge*_rf(2.176,3.746)
			if site.climate(q*2.371)<-.35:continue
			if i%8==2:_copse(q+edge*_rf(.46,1.97),_rf(.677,1.41))
			if i%12==0:_knoll(q+edge*.946,_rf(.674,1.625),"fern")
			if i%4==2:
				_pebble(q,_rf(.178,.419),_rf(.48,.719))
				_sprig(q+edge*.491,"chips",.473,.54)
			_drift(q,_rf(.891,1.487),14,"burnet" if i%6==4 else "globe",.87)
	for k in 89:
		var q:=Vector2(-3875.+(-1. if k%2==1 else 1.)*_rf(4.4,16.83),_rf(-9791.,-9732.))
		if q.x< -3887. and q.y< -9777.:continue
		if k%6==2 and q.y> -9781.:
			site._plant(q,["pine0","round0","juniper0"][rng.randi_range(0,2)],_rf(5.2,9.461))
		if k%8==1:_knoll(q,_rf(1.07,2.66),"fern")
		else:_copse(q,_rf(.758,1.409))
	for row in [[4.3,4.4,.73],[2.74,6.68,.49],[3.71,7.23,1.023],[-4.7,6.91,1.34],
			[-3.87,4.47,.87],[-6.269,8.72,1.93],[-6.5,13.27,1.264],[5.6,12.41,1.34]]:
		var q:=Vector2(-3875.,-9796.)+Vector2(row[0],row[1])
		_knoll(q,row[2],"fern")
		_drift(q,1.221,21,"aster")

func _cloud()->void:
	for i in 58:
		var q:Vector2=site.CLOUD+Vector2(_rf(-17.1,3.146),_rf(3.62,12.98))
		_drift(q,1.103,14,"globe" if i%3 else "burnet",.794)
		if i%6==3:_copse(q,_rf(.538,.754))

func _crest()->void:
	for j in 82:
		var q:Vector2=site.MEADOW+Vector2(_rf(-35.64,-1.43),_rf(-21.86,3.132))
		if site.n.valley_distance(q)>3.13:continue
		_pebble(q,_rf(.169,.413),_rf(.42,.81))
		_sprig(q,"chips",_rf(.23,.537),.674)
