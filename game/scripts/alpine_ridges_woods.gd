extends RefCounted
## The existing forest atlas ends east of Haituo. Continue its birch and pine
## belts along the outlying crests only. The original woodland material shares
## the time of day, canopy colour, ground height and atmospheric attenuation.
const STEP:=12.66
const N:=22
const EDGE:=N*STEP
const FIRST:=Vector2(-3030.,-11174.)
const WEST:=Vector2(-4875.,-10385.)
const SPECIES:=[0,0,3,2,6,0,6,1,1,1,5]
const AERIAL:=Rect2(-4450.,-11040.,3750.,2580.)
const LIGHT_PARAMS:=["season","evening","use_path","path_light"]
var rng:=RandomNumberGenerator.new()
var shade:=FastNoiseLite.new()
var quad:=QuadMesh.new()
var count:=0
var draws:=0
var adjusted:=0
var original:ShaderMaterial
var crown:ShaderMaterial

func refresh()->void:
	if not original or not crown:return
	for key:String in LIGHT_PARAMS:
		var value=original.get_shader_parameter(key)
		if value!=null and value!=crown.get_shader_parameter(key):
			crown.set_shader_parameter(key,value)

func _anchors()->PackedVector3Array:
	# Some rendering backends cannot return an AABB for an uploaded batch.
	# Read only one transform from each source chunk, in north_ground order.
	# Store its population too, so changed or reordered batches are skipped.
	var roots:=PackedVector3Array()
	var f:=FileAccess.open("res://assets/forest.bin",FileAccess.READ)
	if not f:return roots
	var total:=f.get_32()
	var nearby:=f.get_32()
	f.seek(8+nearby*32)
	while f.get_position()+52<=f.get_length():
		var n:=f.get_32()
		var end:=f.get_position()+64*n
		if n==0 or n>total or end>f.get_length():break
		var xf:=f.get_buffer(48)
		roots.append(Vector3(xf.decode_float(12),float(n),xf.decode_float(44)))
		f.seek(end)
	f.close()
	return roots

func _aerial(site)->void:
	var material:=ShaderMaterial.new()
	material.shader=preload("res://scripts/alpine_ridges_crown.gdshader")
	for key:String in ["ridge_grid","valley","horizon","mountain_sun","pages"]:
		material.set_shader_parameter(key,original.get_shader_parameter(key))
	crown=material
	refresh()
	if not site.n.terrain:return
	var baked=site.n.terrain.get_node_or_null("YanshanWoods")
	if not baked:return
	var anchors:=PackedVector3Array()
	var index:=-1
	for node in baked.get_children():
		if not node is MultiMeshInstance3D:continue
		var mm:MultiMesh=node.multimesh
		if not mm or not mm.mesh is QuadMesh or mm.mesh.material!=original:continue
		index+=1
		if node.material_override:continue
		# An explicit bound takes precedence over a server readback. The
		# north terrain also assigns a wide margin to valley cells to cover
		# their displacement when the renderer has not returned a box yet.
		var bounds:AABB=node.custom_aabb
		if not bounds.has_volume():bounds=mm.custom_aabb
		if not bounds.has_volume():bounds=mm.get_aabb()
		var p:=bounds.get_center()
		if not bounds.has_volume() or p.z> -2000.:
			if anchors.is_empty():anchors=_anchors()
			if index<anchors.size() and int(anchors[index].y)==mm.instance_count:p=anchors[index]
		if AERIAL.has_point(Vector2(p.x,p.z)) or (not bounds.has_volume() and node.extra_cull_margin>100.):
			node.material_override=material
			adjusted+=1

func plant(site)->int:
	original=site.n.leaves
	if not original:return 0
	_aerial(site)
	rng.seed=3431775
	shade.seed=93812
	shade.frequency=.00651
	shade.fractal_octaves=3
	quad.size=Vector2(26.,31.)
	quad.material=crown
	for iz in 9:
		for ix in 10:
			_batch(site,FIRST+Vector2(ix,iz)*EDGE,false)
	for iz in 6:
		for ix in 2:
			_batch(site,WEST+Vector2(ix,iz)*EDGE,true)
	# Broken belts along folds facing the resort. Trees go in groups of
	# four or five rather than being spaced like a plantation.
	for row in [[-4281.,-10586.,4,2],[-4073.,-9741.,3,2],[-2859.,-9330.,3,2],
			[-2098.,-10419.,2,2],[-2296.,-8960.,2,1]]:
		for j in row[3]:
			for i in row[2]:
				_batch(site,Vector2(row[0],row[1])+Vector2(i,j)*EDGE,false,true)
	return count

func _batch(site,root:Vector2,west:bool,stand_only:=false)->void:
	var buf:=PackedFloat32Array()
	buf.resize(N*N*16*(5 if stand_only else 1))
	var at:=0
	for row in N:
		for j in N:
			var q:=root+STEP*Vector2(j+rng.randf_range(.061,.943),row+rng.randf_range(.059,.95))
			var y:float=site.height(q)
			if y<(121. if stand_only else 170.):continue
			if site.n.valley_clear(q) or site.n.valley_distance(q)<9.63:continue
			if q.distance_squared_to(site.CLOUD)<25800. or q.distance_squared_to(site.TEA)<7900.:continue
			if absf(q.y+8912.)<26. and q.x< -2430.:continue
			var relief:=shade.get_noise_2dv(q)
			var fertile:=shade.get_noise_2dv(q*2.73)
			var windward:=relief*.66+.34*fertile
			var limit:=415. if west else 370.
			var floor_h:=smoothstep(122.,172.,y) if stand_only else smoothstep(173.,228.,y)
			var belt:=floor_h*(1.-smoothstep(limit-54.,limit+53.,y-87.*relief))
			var cover:=belt*(.14+.832*smoothstep(-.375,.255,windward))
			if west:cover*=.78
			if stand_only:cover*=.496
			if rng.randf()>cover:continue
			var conifer:=rng.randf()<.383+.444*relief+.17*belt
			var kind:int=SPECIES[rng.randi_range(7,10) if conifer else rng.randi_range(0,6)]
			var size:=rng.randf_range(.81,1.18)*(.734+.237*belt+.163*relief)
			# The second half of the shader's species indices applies a near
			# fade at 107–133 m. Never show a flat card at walking distance.
			for k in (rng.randi_range(3,5) if stand_only else 1):
				var base:=q
				var scale_factor:=size
				if k:
					base+=Vector2.from_angle(2.39996*k+.14*q.y)*rng.randf_range(3.55,9.31)
					if site.n.valley_clear(base) or site.n.valley_distance(base)<10.:continue
					if absf(base.y+8912.)<26. and base.x< -2430.:continue
					scale_factor*=rng.randf_range(.69,1.06)
				buf[at]=1.
				buf[at+5]=1.
				buf[at+10]=1.
				buf[at+3]=base.x
				buf[at+7]=site.height(base)-1.13 if k else y-1.13
				buf[at+11]=base.y
				buf[at+12]=float(kind+8)
				buf[at+13]=scale_factor*rng.randf_range(.957,1.327)
				buf[at+14]=scale_factor*rng.randf_range(.733,.953)
				buf[at+15]=(rng.randf_range(.801,1.124)-.16*relief)*(.87 if stand_only else 1.)
				at+=16
	if at==0:return
	buf.resize(at)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=quad
	mm.instance_count=at/16
	mm.buffer=buf
	var stand:=MultiMeshInstance3D.new()
	stand.name="OuterRidge"+str(draws)
	stand.multimesh=mm
	stand.extra_cull_margin=14.
	stand.visibility_range_end=1896.
	stand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stand.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	site.add_child(stand)
	draws+=1
	count+=mm.instance_count
