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
var rng:=RandomNumberGenerator.new()
var shade:=FastNoiseLite.new()
var quad:=QuadMesh.new()
var count:=0
var draws:=0

func plant(site)->int:
	var stock:ShaderMaterial=site.n.leaves
	if not stock:return 0
	rng.seed=3431775
	shade.seed=93812
	shade.frequency=.00651
	shade.fractal_octaves=3
	quad.size=Vector2(26.,31.)
	quad.material=stock
	for iz in 9:
		for ix in 10:
			_batch(site,FIRST+Vector2(ix,iz)*EDGE,false)
	for iz in 6:
		for ix in 2:
			_batch(site,WEST+Vector2(ix,iz)*EDGE,true)
	return count

func _batch(site,root:Vector2,west:bool)->void:
	var buf:=PackedFloat32Array()
	buf.resize(N*N*16)
	var at:=0
	for row in N:
		for j in N:
			var q:=root+STEP*Vector2(j+rng.randf_range(.061,.943),row+rng.randf_range(.059,.95))
			var y:float=site.height(q)
			if y<170.:continue
			if site.n.valley_clear(q) or site.n.valley_distance(q)<9.63:continue
			if q.distance_squared_to(site.CLOUD)<25800. or q.distance_squared_to(site.TEA)<7900.:continue
			if absf(q.y+8912.)<26. and q.x< -2430.:continue
			var relief:=shade.get_noise_2dv(q)
			var fertile:=shade.get_noise_2dv(q*2.73)
			var windward:=relief*.66+.34*fertile
			var limit:=415. if west else 370.
			var belt:=smoothstep(173.,228.,y)*(1.-smoothstep(limit-54.,limit+53.,y-87.*relief))
			var cover:=belt*(.14+.832*smoothstep(-.375,.255,windward))
			if west:cover*=.78
			if rng.randf()>cover:continue
			var conifer:=rng.randf()<.383+.444*relief+.17*belt
			var kind:int=SPECIES[rng.randi_range(7,10) if conifer else rng.randi_range(0,6)]
			var size:=rng.randf_range(.81,1.18)*(.734+.237*belt+.163*relief)
			# The second half of the shader's species indices applies a near
			# fade at 107–133 m. Never show a flat card at walking distance.
			buf[at]=1.
			buf[at+5]=1.
			buf[at+10]=1.
			buf[at+3]=q.x
			buf[at+7]=y-1.13
			buf[at+11]=q.y
			buf[at+12]=float(kind+8)
			buf[at+13]=size*rng.randf_range(.957,1.327)
			buf[at+14]=size*rng.randf_range(.733,.953)
			buf[at+15]=rng.randf_range(.911,1.261)-.16*relief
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
