extends RefCounted
## Plantings across the old 1 metre hill grid. The game's horizontal distances
## are compressed, so station sight lines take precedence over tree density.
const U:=Vector3.UP
const Batch=preload("res://scripts/royal_gardens_batch.gd")
const Stone=preload("res://scripts/royal_gardens_stone.gd")
const Surface=preload("res://scripts/royal_gardens_surface.gd")
const Hill=preload("res://scripts/hd_west.gd")
const REGION:=Rect2(-957.,-235.,749.,493.)
const SIGHT:=[
	[Vector2(-442.,31.),Vector2(-468.,92.),6.1],
	[Vector2(-665.5,122.),Vector2(-792.,2.),5.6],
	[Vector2(-672.,170.),Vector2(-776.,138.),6.9],
	[Vector2(-572.,40.),Vector2(-628.,40.),6.9],
	[Vector2(-206.2,-27.4),Vector2(-233.,-30.),5.61],
	[Vector2(-281.5,-40.5),Vector2(-296.5,-60.),6.5],
	[Vector2(-510.,-12.5),Vector2(-534.,-9.),5.2]]
const RESTRICT:=[
	Rect2(-815.,-59.,46.,106.),Rect2(-851.,-37.,18.,18.),
	Rect2(-815.,-100.,49.,43.),Rect2(-909.,64.,39.,35.),
	Rect2(-699.,144.,46.,32.),Rect2(-315.,-94.,38.,61.),
	Rect2(-487.,24.,39.,18.),Rect2(-462.,-171.,38.,57.),
	Rect2(-551.,-21.,49.,34.),Rect2(-678.,7.,77.,67.),
	Rect2(-363.,-97.,50.,62.),Rect2(-388.,-73.,24.,18.),Rect2(-507.,-75.,30.,32.)]
const HILL_START:=Vector2(-887.,-49.)
const REAR_GROVES:=[
	[Rect2(-947.,-134.,74.,76.),34,["pine","juniper","round","pine","ginkgo"]],
	[Rect2(-865.,-136.,95.,73.),33,["juniper","pine","juniper","round"]],
	[Rect2(-778.,-138.,74.,87.),28,["poplar","round","pine","maple"]],
	[Rect2(-701.,-149.,68.,102.),21,["juniper","round","blossom","maple"]],
	[Rect2(-954.,-38.,55.,97.),17,["pine","juniper","ginkgo","round"]],
	[Rect2(-954.,95.,32.,101.),26,["pine","round","blossom","willow"]],
	[Rect2(-941.,224.,283.,33.),52,["round","willow","poplar","pine"]],
	[Rect2(-651.,85.,41.,143.),31,["pine","round","juniper","ginkgo"]]]
const RUINS_GROVES:=[
	[Rect2(-356.,-118.,123.,22.),54,["poplar","pine","round","poplar","juniper"]],
	[Rect2(-367.,-162.,133.,49.),63,["round","poplar","pine","round","ginkgo"]],
	[Rect2(-539.,-186.,171.,17.),31,["round","poplar","pine"]],
	[Rect2(-402.,-125.,39.,34.),11,["pine","round","poplar"]],
	[Rect2(-561.,-153.,40.,119.),37,["poplar","pine","juniper","ginkgo"]],
	[Rect2(-550.,171.,178.,42.),41,["willow","round","poplar","juniper"]],
	[Rect2(-354.,29.,110.,144.),52,["round","willow","ginkgo","poplar"]]]

var h
var batch:Batch
var rng:=RandomNumberGenerator.new()
var rough:=FastNoiseLite.new()
var paths:Array[Rect2]=[]
var baked:Dictionary={}
var stems:=PackedVector2Array()
var terrain:=PackedVector3Array()
var tree_count:=0
var shrub_count:=0
var willow_count:=0
var karst_count:=0

func prepare(hub,layers:Batch)->void:
	h=hub
	batch=layers
	rng.seed=445179
	rough.seed=2081
	rough.frequency=.14
	rough.fractal_octaves=3
	for row in h.world.map_data.paths:
		var box:Rect2=row.rect
		if box.intersects(REGION):paths.append(box.grow(.432))
	for row in h.world.map_data.buildings:
		var box:Rect2=row.rect
		if box.intersects(REGION):paths.append(box.grow(1.372))
	var grove=h.world.get_node("Habitat")
	baked=grove.trees
	var mountain:=h.world.buildings_root.get_node_or_null("LongevityHill") as MeshInstance3D
	if mountain and mountain.mesh:
		mountain.material_override=batch.hill
		var points:PackedVector3Array=mountain.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		if points.size()==191*71 and Vector2(points[0].x,points[0].z).distance_to(HILL_START)<.02:
			terrain=points

func _rf(a:float,b:float)->float:return rng.randf_range(a,b)
func _noise(p:Vector2)->float:return rough.get_noise_2d(p.x,p.y)
func _at(p:Vector2,y:float)->Vector3:return Vector3(p.x,y,p.y)

func _crown_ok(q:Vector2,space:float)->bool:
	if not REGION.has_point(q):return false
	for zone:Rect2 in RESTRICT:
		if zone.has_point(q):return false
	for view in SIGHT:
		var p:=Geometry2D.get_closest_point_to_segment(q,view[0],view[1])
		if p.distance_to(q)<view[2]:return false
	for box in paths:
		if box.has_point(q):return false
	if q.x> -884. and q.x< -706. and absf(Hill.z_edge(q.x)-q.y-4.7)<2.96:return false
	for x:float in [-866.8,-823.9,-760.1,-717.2]:
		if q.distance_squared_to(Vector2(x,Hill.z_edge(x)-4.7))<23.04:return false
	for place in stems:
		if place.distance_squared_to(q)<space*space:return false
	var tile:=Vector2i((q/16.).floor())
	for dz in range(-1,2):
		for dx in range(-1,2):
			var key:=tile+Vector2i(dx,dz)
			if not baked.has(key):continue
			for tree:Vector3 in baked[key]:
				if q.distance_squared_to(Vector2(tree.x,tree.y))<space*space*.682:return false
	return true

func tree(kind:String,q:Vector2,y:float,size:float,spacing:=3.3,trust:=false)->void:
	if not trust and not _crown_ok(q,spacing):return
	var variant:=rng.randi_range(0,1)
	var key:=kind+str(variant)
	if not batch.specs.has(key):return
	var root:=_at(q,y)
	var turn:=rng.randf()*TAU
	var height:=_rf(.93,1.13)
	var tint:=Color.WHITE
	batch.place(key,root,size,height,turn,tint)
	stems.append(q)
	tree_count+=1
	if kind=="willow":
		willow_count+=1
		batch.place("switch"+str(variant),root,size,height,turn,tint)

func herb(kind:String,q:Vector2,y:float,span:float,tall:=.86,up:=U)->void:
	var c:=Color(_rf(.713,1.147),rng.randf(),_rf(.781,.926),1.)
	batch.place(kind,_at(q,y),span,tall,rng.randf()*TAU,c,up)
	shrub_count+=1

func _rock(p:Vector3,w:float,rise:float,up:=U)->void:
	var tint:=Color(rng.randf(),_rf(.45,.92),rng.randf(),_rf(.312,.913))
	var key:="riprap" if w<1.071 else "stone"
	batch.place(key+str(rng.randi_range(0,5)),p,w,rise,rng.randf()*TAU,tint,up)

func _grid(i:int,j:int)->float:
	if terrain.size()==191*71:return terrain[j*191+i].y
	# Compatibility for custom scene exports with re-ordered vertex buffers.
	var p:=HILL_START+Vector2(i,j)
	var y:=Hill.hill_y(p.x,p.y)
	var relief:=.94*sin(p.x*.32+p.y*.21)+.71*cos(p.y*.64)+.3*sin(p.x*1.73+p.y)
	return y+relief*smoothstep(.0,5.,y) if y>0. else -.19

func _height(p:Vector2)->float:
	var cell:=p-HILL_START
	var i:=floori(cell.x)
	var j:=floori(cell.y)
	if i<0 or i>=190 or j<0 or j>=70:return -.19
	var f:=cell-Vector2(i,j)
	var h00:=_grid(i,j)
	var h11:=_grid(i+1,j+1)
	if f.x>=f.y:return (1.-f.x)*h00+(f.x-f.y)*_grid(i+1,j)+f.y*h11
	return (1.-f.y)*h00+(f.y-f.x)*_grid(i,j+1)+f.x*h11

func slopes()->void:
	for j in 2186:
		var q:=Vector2(_rf(-884.,-700.),_rf(-44.,16.))
		if absf(q.x+792.)<23.8 or q.distance_to(Vector2(-842.,-28.))<9.38:continue
		var y:=_height(q)
		if y<.124:continue
		var n:=Vector3(_height(q-Vector2(.32,0))-_height(q+Vector2(.32,0)),.64,
			_height(q-Vector2(0,.32))-_height(q+Vector2(0,.32))).normalized()
		var rugged:=_noise(q)
		var south:=q.y> -14.
		var exposed:=.60*n.y+.82*rugged
		if j<426 and n.y>.43 and rugged>-.29:
			var species:Array=["pine","pine","juniper","round","ginkgo"] if south else ["juniper","maple","blossom","round"]
			tree(species[rng.randi_range(0,species.size()-1)],q,y-.267,_rf(.49,1.04),2.42)
		elif exposed<.093 and j%3==0:
			var span:=_rf(.84,3.71)
			_rock(_at(q,y)-n*.076*span,span,_rf(.72,1.13),U.lerp(n,.71).normalized())
		elif n.y>.24 and exposed>.316 and j%3!=1:
			var up:=U.lerp(n,.508).normalized()
			var width:=_rf(.569,1.527)
			var kind:="fern" if j%4==0 else ("briar" if j%7==0 else "blade")
			herb(kind,q,y-.056,width,_rf(.693,.95),up)
			if j%5==0:
				herb("shrub"+str(j%2),q,y-.132,_rf(.418,.763),.807)
		elif n.y<.5 and rugged>.12:
			herb("drape",q,y-.067,_rf(.757,1.117),.989,U.lerp(n,.491).normalized())
	# Projecting outcrops and irregular planting screen the sharp base of
	# the elliptical source mesh. Keep the temple stairs and summit open.
	for i in 164:
		var a:=TAU*(i+rng.randf())/164.
		var d:=Vector2(cos(a),sin(a))
		var q:=Hill.HILL_C+d*(Hill.HILL_R+Vector2.ONE*_rf(-.51,.45))
		if absf(q.x+792.)<25.33 or q.distance_to(Vector2(-842.,-28.))<8.33:continue
		var w:=_rf(1.26,4.21)
		if i%6!=0:_rock(_at(q,.21),w,_rf(.67,1.26))
		if i%5==0:tree("juniper",q+d*2.09,-.11,_rf(.547,.77),2.63)
		var low:=q+d*_rf(2.05,2.46)
		if not _crown_ok(low,.641):continue
		herb("fern" if i%2==0 else "briar",low,.02,_rf(.921,1.721),.754)
		herb("violet",low+d*.39,.019,.51,.849)
	_groves(REAR_GROVES)

func _groves(patches:Array)->void:
	for row in patches:
		var box:Rect2=row[0]
		var palette:Array=row[2]
		for j in row[1]:
			var q:=box.position+Vector2(rng.randf(),rng.randf())*box.size
			var shade:=_noise(q)
			var label:String=palette[rng.randi_range(0,palette.size()-1)]
			tree(label,q,-.069,_rf(.636,1.233)+.223*shade,3.419)
			if j%2==0:
				var base:=q+Vector2.from_angle(rng.randf()*TAU)*2.84
				if _crown_ok(base,1.2):
					herb("shrub"+str((j/2)%2),base,-.104,_rf(.387,.837),_rf(.641,.943))
					herb("fern",base+Vector2(.645,.237),.012,_rf(.462,.921))

func waterside()->void:
	for k in 2:
		var c:=Vector2(-468.,92.) if k==0 else Hill.LAKE_C
		var r:=Vector2(84.,58.) if k==0 else Hill.LAKE_R
		var rows:=71 if k==0 else 93
		for j in rows:
			var a:=TAU*(j+_rf(-.207,.218))/rows
			var d:=Vector2.from_angle(a)
			var offset:=_rf(8.99,12.76) if k==0 else _rf(1.56,2.121)
			var q:=c+d*(r+Vector2.ONE*offset)
			var species:="willow" if j%5!=0 else "round"
			var leaf:=_rf(.67,.94)
			if k==0:
				if q.y<38. and absf(q.x+467.)<11.:continue
				if j%7==1:species="poplar"
			else:
				# West Causeway, mountain peach and willow. The central gate,
				# corridor eaves and bridge approaches remain clear.
				if q.x< -877. and j%2==0:
					species="blossom"
					leaf*=_rf(.71,.89)
				if sin(a)<-.62 and q.x< -702.:
					if j%4!=1:continue
					leaf*=.87
				if absf(angle_difference(a,.505))<.159:continue
				if q.y>88. and q.y<185. and absf(q.x+672.)<7.:leaf*=.82
			if j%6!=2:tree(species,q,.036 if k==0 else .059,leaf,4.96)
			if k==0 and j%4!=0:
				var bank:=c+d*(r+Vector2.ONE*.549)
				if _crown_ok(bank,.643) and absf(bank.x+465.)>9.:
					herb("blade",bank,.136,.66,.54)
	# Additional off-axis trees framing the Fuhai boat landing and pavilion.
	for row in [[-432.1,39.2,.037,.77],[-457.7,34.31,.037,.834],
		[-482.28,34.76,.038,.681],[-448.47,95.47,.078,.51],
		[-485.31,88.85,.078,.66],[-453.31,86.51,.078,.584]]:
		var q:=Vector2(row[0],row[1])
		var free:=true
		for p in stems:
			if q.distance_to(p)<3.17:free=false
		if free:tree("willow",q,row[2],row[3],2.56,true)

func heritage()->void:
	_groves(RUINS_GROVES)
	# Narrow screen behind the Western Mansions. The north opening of the
	# grotto looks into taller poplars with juniper screening the sky below.
	for j in 29:
		var p:=Vector2(-350.8+4.16*j,_rf(-103.75,-97.38))
		tree("pine" if j%3==1 else "poplar",p,-.083,_rf(.892,1.227),2.385)
		var b:=p+Vector2(_rf(-.51,2.),_rf(1.32,3.81))
		if _crown_ok(b,1.211):herb("shrub"+str(j%2),b,-.089,_rf(.854,1.31),.89)
	# Shade along the outer walls and alley edges, never across the avenue.
	for wall in [[-362.,-316.,-98.86],[-387.,-365.,-74.71],[-505.8,-477.6,-76.72]]:
		var n:=ceili((wall[1]-wall[0])/2.327)
		for j in n+1:
			var q:=Vector2(lerpf(wall[0],wall[1],j/float(n)),wall[2]+.281*sin(j*2.12))
			if not _crown_ok(q,.78):continue
			if j==0 or j==n:
				tree("blossom",q,-.053,_rf(.677,.879),1.317)
			elif j%3==1:
				tree("juniper",q-Vector2(.0,1.8),-.062,_rf(.69,.91),1.45)
			herb("shrub"+str(j%2),q,-.121,_rf(.861,1.092),_rf(.681,.931))
	for row in [[-390.19,-64.87,"blossom",.741],[-509.25,-54.11,"blossom",.811],
		[-473.21,-64.57,"blossom",.654],[-273.81,-75.52,"pine",.834],
		[-267.8,-87.2,"poplar",1.142],[-263.1,-74.71,"willow",.823],
		[-257.4,-38.86,"willow",.696],[-229.29,-52.68,"pine",.739],
		[-489.,18.3,"willow",.717],[-554.6,-4.7,"juniper",.914],
		[-529.9,-24.6,"willow",.701],[-516.8,15.7,"blossom",.81],
		[-609.8,14.9,"juniper",.763],[-619.,67.49,"pine",1.182],
		[-638.7,70.06,"blossom",.729],[-611.74,79.7,"ginkgo",.863],
		[-647.2,6.16,"pine",1.014],[-675.85,54.13,"pine",.738]]:
		tree(row[2],Vector2(row[0],row[1]),-.06,row[3],2.48)
	for j in 84:
		var x:=_rf(-501.,-235.)
		var q:=Vector2(x,-23.6+_rf(-.72,.48))
		if not _crown_ok(q,1.066):continue
		if j%7==1:tree("juniper",q,-.071,_rf(.567,.91),3.449)
		if _noise(q)>.013:
			herb("briar",q,-.036,_rf(.721,1.235),.681)
			for k in 3:
				herb("blade" if k else "aster",q+Vector2(_rf(-.917,.77),_rf(-.684,.269)),.015,_rf(.456,.851),.759)
	# The Lion Grove lotuses are placed against its own irregular shore.
	# The raised square pond uses a different water datum.
	for j in 57:
		var a:=TAU*rng.randf()
		var level:=.406
		var q:=Vector2(-247.,-56.)+Vector2(_rf(-11.35,11.32),_rf(-11.28,-9.03))
		if j%2==1:q=Vector2(-247.,-56.)+Vector2(_rf(-11.29,-9.193),_rf(-9.32,9.812))
		batch.place("lotus"+str(j%6 if j%3 else 2),_at(q,level),_rf(.678,1.19),.826,a,Color(1.,rng.randf(),1.,1.))


func porous_rocks()->void:
	var karst:=ShaderMaterial.new()
	karst.shader=preload("res://scripts/royal_gardens_karst.gdshader")
	karst.set_shader_parameter("chips",batch.bank.get_shader_parameter("shingles"))
	karst.set_shader_parameter("detail",batch.bank.get_shader_parameter("shingles_n"))
	karst.set_shader_parameter("moss",batch.bank.get_shader_parameter("clover"))
	karst.set_shader_parameter("grain",batch.noise)
	batch.weather.append(karst)
	var cutter:=Stone.new()
	for i in 3:
		var mesh:=cutter.build(i,karst)
		batch.register("karst"+str(i),mesh,null,26.,193.,true)
	# Feet in the bake's original five collision footprints. Rotate the
	# tunnel axes toward the promenade, then interlock smaller footstones.
	for row in [[-614.,60.,3.94,.812,.83,0],[-612.5,9.5,3.179,.887,1.741,1],
		[-540.8,-7.6,3.869,1.042,1.596,2],[-541.8,-13.6,3.544,.956,1.819,0],
		[-536.4,-5.4,1.989,.814,1.285,1],[-537.64,-9.6,3.544,.848,1.538,1],
		[-534.39,-4.68,1.186,.551,1.646,0],[-533.34,-10.55,1.819,.861,1.28,1],
		[-532.25,-11.32,1.072,.816,1.92,2],[-482.46,90.54,2.859,.894,.188,1],
		[-454.8,86.868,2.476,1.123,2.774,2],[-515.72,45.74,1.154,.839,1.971,1],
		[-388.39,80.51,1.371,1.16,1.173,0],[-900.53,108.73,1.594,.896,1.227,2],
		[-867.4,188.49,2.191,.79,.461,1],[-849.3,62.29,1.583,.913,.338,0]]:
		var q:=Vector2(row[0],row[1])
		var width:float=row[2]
		var p:=_at(q,.042)
		batch.place("karst"+str(row[5]),p,width,row[3],row[4],Color(.74,1.,.85,rng.randf()))
		karst_count+=1
		for j in 6:
			var axis:=Vector2.from_angle(j*2.4+row[4])
			var base:=q+axis*width*_rf(.18,.309)
			_rock(_at(base,.092),width*_rf(.154,.465),_rf(.48,1.26))
			var at:=base+axis*.433
			if j%2==1 and _crown_ok(at,.76):
				herb("fern",at,.021,_rf(.552,1.219))
				herb("violet",at+Vector2.from_angle(j*1.759)*.476,.027,.37,.819)

func xianfa(parent:Node3D)->void:
	# Keep the original summit columns and hide the six stepped cylinders
	# under a single eroded slope. Do not extend the west toe into the ruins.
	const C:=Vector2(-272.,-58.)
	const N:=162
	const PROFILE:=[Vector2(2.43,7.243),Vector2(3.6,7.411),Vector2(4.422,7.357),
		Vector2(4.886,6.923),Vector2(5.826,6.268),Vector2(6.447,5.719),
		Vector2(7.147,5.184),Vector2(7.78,4.447),Vector2(8.521,3.964),
		Vector2(9.32,3.154),Vector2(9.823,2.668),Vector2(10.625,1.917),
		Vector2(11.224,1.456),Vector2(11.753,.951),Vector2(12.76,.014)]
	var skin:=Surface.new()
	for i in N+1:
		var a:=TAU*i/N
		var d:=Vector2.from_angle(a)
		for j in PROFILE.size():
			var pair:Vector2=PROFILE[j]
			var coarse:=.49+.205*sin(3.*a)+.139*cos(a*7.138+j*.472)+.118*sin(a*14.+j*1.626)
			var fine:=_noise(C+d*pair.x*3.35)
			var apron:=smoothstep(1.,12.,float(j))
			var spread:=maxf(.0,coarse+.272*fine)*(.23+.79*apron)
			if d.x<-.58:spread*=smoothstep(-.964,-.58,d.x)
			var q:=C+d*(pair.x+spread)
			if q.x< -283.1:
				q.x=maxf(q.x,-283.1-.627*smoothstep(-61.,-59.38,q.y))
			if q.y> -45.37:q.y=-45.37
			var y:=pair.y+(.27*coarse+.169*fine)*smoothstep(0.,4.,j)*(1.-smoothstep(12.,14.,j))
			var n:=Vector3(d.x*apron,1.-.54*apron,d.y*apron).normalized()
			skin.vertex(_at(q,y),n,Vector2(a,pair.x),Color.WHITE)
			if q.x< -281.15 or pair.x<4.129 or j>=14:continue
			if i%17==1 and j==7 and q.y< -51.:tree("pine" if i%3 else "juniper",q,y-.189,_rf(.491,.676),2.04,true)
			if (i+2*j)%7==1:
				if coarse>.51 and j%4==2:_rock(_at(q,y-.118),_rf(.824,1.929),.96,n)
				elif j%3==1:herb("briar",q,y-.092,_rf(.79,1.143),.748)
				else:herb("fern",q,y-.036,_rf(.77,1.146),.986,U.lerp(n,.32).normalized())
	skin.stitch(0,N+1,PROFILE.size())
	var node:=MeshInstance3D.new()
	node.mesh=skin.finish(batch.hill)
	node.name="XianfaRelief"
	node.visibility_range_end=384.
	node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(node)
