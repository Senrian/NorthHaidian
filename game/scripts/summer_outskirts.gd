extends Node3D
## A wooded foreground between the southern palace wall and the existing
## distant neighbourhood. The mapped limit for the player ends at Z=470.
## The path network skirts the two outside corners of the existing wall.
const Batch=preload("res://scripts/royal_gardens_batch.gd")
const Parkway=preload("res://scripts/summer_outskirts_paths.gd")
const Tea=preload("res://scripts/summer_outskirts_tea.gd")
const U:=Vector3.UP
const VIEW:=Rect2(-1780.,-481.,2070.,1486.)
const PLANTING:=Rect2(-1139.,256.,731.,214.)
const KINDS:=["pine","juniper","round","ginkgo","maple","poplar","blossom"]
var h
var layers:=Batch.new()
var paths:=Parkway.new()
var book:Resource
var rng:=RandomNumberGenerator.new()
var patch:=FastNoiseLite.new()
var stems:Dictionary={}
var species:Dictionary={}
var canopy_count:=0
var brush_count:=0
var update_in:=.0
var info:Dictionary={}

func install(host)->void:
	h=host
	name="SouthGreenway"
	set_process(false)
	if not h.world.north or not h.world.west:return
	var start:=Time.get_ticks_msec()
	rng.seed=561279
	patch.seed=163477
	patch.frequency=.0157
	patch.fractal_octaves=4
	paths.prepare(h)
	_stock()
	for band in 3:
		await get_tree().process_frame
		_forest(band)
	await get_tree().process_frame
	_edge()
	_courtyard()
	paths.emit(self,h,layers)
	layers.emit(self)
	await get_tree().process_frame
	var tea:=Tea.new()
	add_child(tea)
	tea.build(h,paths)
	info={"trees":canopy_count,"shrubs_and_flowers":brush_count,"loop_m":roundi(paths.cycle_length),
		"total_m":roundi(paths.path_length),"batches":layers.draws,"species":species}
	print("[SouthGreenway] ",info," build ",Time.get_ticks_msec()-start," ms")
	paths.under.clear()
	set_process(true)
	_process(.0)

func _process(dt:float)->void:
	update_in-=dt
	if update_in>0.:return
	var cam:=get_viewport().get_camera_3d()
	if not cam:return
	var p:=cam.global_position
	var near:=VIEW.has_point(Vector2(p.x,p.z))
	if near!=visible:visible=near
	if near:layers.refresh(p,h.world.weather)
	update_in=.141 if near else .44

func _stock()->void:
	book=h.world.west.library
	var forest=h.get_node_or_null("Heritage/RoyalGardens")
	if not forest:forest=h.get_node_or_null("RoyalGardens")
	if forest:
		layers.specs=forest.layers.specs.duplicate()
		layers.weather=forest.layers.weather.duplicate()
		layers.grazing=forest.layers.grazing.duplicate()
		layers.noise=forest.layers.noise
	else:layers.prepare(h)
	for kind:String in KINDS+["shrub"]:
		if not book.has_meta(kind):continue
		var stock:Array=book.get_meta(kind)
		var sample:Array=stock[1 if stock.size()>1 and kind in ["poplar","juniper","blossom"] else 0]
		# Far crowns are the original low polygon boughs with their wind,
		# seasonal colour and lighting. Only the near trees cast shadows.
		if kind=="shrub":layers.register("grove_shrub",sample[0],null,54.,114.,true,sample[1],42.)
		else:layers.register("grove_"+kind,sample[0],null,79.,911.,true,sample[1],73.)

func _rf(a:float,b:float)->float:return rng.randf_range(a,b)
func _noise(q:Vector2)->float:return patch.get_noise_2dv(q)
func _pos(q:Vector2,y:float)->Vector3:return Vector3(q.x,y,q.y)

func _free(q:Vector2,d:float)->bool:
	var tile:=Vector2i((q/12.).floor())
	for j in range(-1,2):
		for k in range(-1,2):
			var key:=tile+Vector2i(k,j)
			if not stems.has(key):continue
			for origin:Vector2 in stems[key]:
				if origin.distance_squared_to(q)<d*d:return false
	return true

func _tree(q:Vector2,kind:String,height:float,d:=3.65)->void:
	if not PLANTING.has_point(q) or not paths.clear(q) or not _free(q,d):return
	var key:="grove_"+kind
	if not layers.specs.has(key):return
	var data:Batch.Form=layers.specs[key]
	var size:=height/data.mesh.get_aabb().size.y
	var width:=size*_rf(.797,1.059)
	var yaw:=rng.randf()*TAU
	var lean:=Vector3(_rf(-.047,.034),1.,_rf(-.036,.041)).normalized()
	layers.place(key,_pos(q,-.119),width,size/width,yaw,Color.WHITE,lean)
	var tile:=Vector2i((q/12.).floor())
	if not stems.has(tile):stems[tile]=[]
	stems[tile].append(q)
	var radius:=maxf(.85,width*data.mesh.get_aabb().size.x*.494)
	paths.shade(q,radius*1.13,.678)
	paths.shade(q,.923+.198*radius,.579)
	if rng.randf()<.577:
		var p:=q+Vector2.from_angle(rng.randf()*TAU)*_rf(1.1,2.62)
		if paths.clear(p):_shrub(p,_rf(.647,1.235))
	species[kind]=int(species.get(kind,0))+1
	canopy_count+=1

func _shrub(q:Vector2,width:float)->void:
	if not paths.clear(q,false):return
	layers.place("grove_shrub",_pos(q,-.07),width*.49,_rf(.611,.971),rng.randf()*TAU,Color.WHITE)
	paths.shade(q,width,.49)
	brush_count+=1

func _herb(key:String,at:Vector2,size:float)->void:
	var tone:=Color(_rf(.652,.994),rng.randf(),_rf(.73,.946))
	layers.place(key,_pos(at,-.029),size,_rf(.57,.97),rng.randf()*TAU,tone)
	brush_count+=1

func _forest(band:int)->void:
	# Jittered, unevenly spaced heights resolve to groups of crowns from
	# Longevity Hill. Poplars rise behind the broadleaf and pine understory.
	for j in range(13*band,13*band+13):
		for i in 128:
			var p:=Vector2(-1138.+(i+.41)*5.74,256.+(j+.24)*5.67)
			p+=Vector2(_rf(-2.613,2.65),_rf(-2.58,2.71))
			if not PLANTING.has_point(p) or not paths.clear(p):continue
			if p.y<270.5 and p.x> -965. and p.x< -599.:continue
			if p.y<270.5 and p.x> -599. and p.x< -445.:continue
			var shade:=_noise(p)
			var water:=_noise(p*.51+Vector2(317.,-243.))
			var ridge:=_noise(p*.74-Vector2(.0,417.))
			var height_factor:=smoothstep(-.442,.431,.749*shade+.471*ridge-.211*water)
			var back:=smoothstep(266.,395.,p.y)
			var meadow:=_noise(p*1.277+Vector2(98.,51.))
			var spare:=.516*(1.-smoothstep(-.442,.137,meadow))+.082
			if p.y<313. and p.x< -609. and p.x> -958.:spare*=.554
			if rng.randf()<spare:continue
			var height:=lerpf(8.36,17.74,height_factor)+back*2.31+_rf(-1.932,2.047)
			var roll:=rng.randf()
			var kind:="round"
			if roll<.21+.27*ridge:kind="pine"
			elif roll<.394+.16*water:kind="poplar"
			elif roll<.477:kind="juniper"
			elif roll>.962:kind="blossom"
			elif roll>.80:kind="maple"
			elif roll>.716:kind="ginkgo"
			if kind=="poplar":height*=1.256
			if kind=="pine":height*=.921
			if kind=="blossom":height*=.53
			if kind=="juniper":height*=.768
			# A low clearing opens only over the tea room itself.
			var center:=(p-Vector2(-776.,333.))/Vector2(35.,44.)
			if center.length()<1.3:
				height*=(.58+.381*smoothstep(.0,1.3,center.length()))
				if center.length()<.65 and absf(p.x+776.)<11.:continue
			_tree(p,kind,height)
	# Row edges are deliberately interrupted, especially at the road exits.
	var z:float=[275.61,359.16,459.78][band]
	for j in 81:
		var q:=Vector2(-1135.22+9.02*j,z)+Vector2(_rf(-3.6,3.4),_rf(-5.17,6.514))
		if absf(q.x+776.)<12. and z<282.:continue
		_tree(q,"poplar" if j%4==1 else ("juniper" if j%2 else "pine"),_rf(10.17,18.42),3.29)

func _edge()->void:
	for line in paths.lanes:
		for i in range(3,line.size()-3,4):
			var tangent:=(line[i+1]-line[i-1]).normalized()
			var normal:=tangent.orthogonal()*(1. if rng.randf()<.5 else -1.)
			var center:=line[i]+normal*_rf(3.12,5.26)
			if not PLANTING.has_point(center):continue
			if not paths.clear(center,false):continue
			var field:=_noise(center*1.883)
			if field<-.313:continue
			if field>.067 and rng.randf()<.46:_shrub(center,_rf(.789,1.612))
			if i%17==0:
				var ink:=Color(rng.randf(),_rf(.422,.841),.682,.74)
				layers.place("riprap"+str(rng.randi_range(0,5)),_pos(center,.016),_rf(.326,.973),_rf(.561,.827),
					rng.randf()*TAU,ink)
			for j in rng.randi_range(4,11):
				var q:=center+normal*_rf(-.847,.561)+tangent*_rf(-1.88,1.89)
				if not paths.clear(q,false):continue
				var kind:="fern" if field>.03 else "blade"
				if j%3==0:kind="aster" if field<.1 else "violet"
				_herb(kind,q,_rf(.316,.807))

func _courtyard()->void:
	for row in [[-790.17,333.49,"juniper",8.67],[-789.6,340.21,"blossom",6.78],
		[-762.41,343.69,"maple",8.42],[-759.83,331.8,"pine",12.03],
		[-776.19,317.1,"poplar",12.6],[-764.91,319.08,"juniper",11.56]]:
		_tree(Vector2(row[0],row[1]),row[2],row[3],1.65)
	for signum:float in [-1.,1.]:
		for j in 89:
			var q:=Vector2(-776.+signum*_rf(5.827,13.62),_rf(342.38,353.17))
			if not paths.clear(q,false):continue
			if j%13==2:_shrub(q,_rf(.716,1.39))
			else:_herb("fern" if j%2==1 else "violet",q,_rf(.417,.862))
		for j in 6:
			var q:=Vector2(-776.+signum*_rf(6.427,9.65),_rf(343.217,344.789))
			if not paths.clear(q,false):continue
			var tone:=Color(rng.randf(),_rf(.61,.91),.674,.921)
			layers.place("stone"+str(rng.randi_range(0,5)),_pos(q,.17),_rf(.511,1.843),_rf(.592,1.243),rng.randf()*TAU,tone)
