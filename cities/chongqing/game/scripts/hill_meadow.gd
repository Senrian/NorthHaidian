extends RefCounted
## Low ground cover at the edges of the two lookouts. The height limit for
## each clump is a sloping plane below the view towards the river. Broad
## crowns, dark rocks and small seed heads get separate distance cutoffs.

const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const SEED:=351997
const Craft=preload("res://scripts/craft.gd")
var h:Node3D
var rng:=RandomNumberGenerator.new()
var view_low:=Vector3.ZERO
var view_high:=Vector3.ZERO
var q:Craft

func plant(host:Node3D)->void:
	h=host
	q=host.q
	rng.seed=SEED
	view_low=h.places.vista
	view_high=h.TOP+Vector3(-6.761,.122,-15.584)
	var width:=q.patch_width
	q.patch_width=79.
	q.meshes["gorse"]=_shrub()
	q.meshes["reeds"]=_stalk()
	# Forest margins descending from the summit, then the smaller wooded
	# shoulder beneath the halfway turnout. Detail rises towards the eyes.
	_patch(207.,371.,1521.,1624.,597,4.871,view_high)
	_patch(247.,331.,1597.,1648.,336,3.737,view_high)
	_patch(266.,297.,1622.,1648.,257,1.956,view_high)
	_patch(269.,287.,1640.,1648.,126,.896,view_high)
	_patch(159.,389.,1352.,1460.,733,4.826,view_low)
	_patch(210.,332.,1290.,1377.,295,4.216,view_low)
	_patch(254.,327.,1441.,1475.,295,2.412,view_low)
	_patch(278.,301.,1460.,1477.,117,1.461,view_low)
	_patch(242.,347.,1680.,1738.,152,3.414,Vector3.ZERO)
	_patch(421.,489.,1182.,1211.,119,2.455,Vector3.ZERO)
	_patch(327.,379.,1309.,1337.,115,1.772,Vector3.ZERO)
	_wild_bank()
	q.patch_width=width

func apply()->void:
	# Reuse the project's original leaf atlas and the same wind response as
	# the canopy. The meadow clusters have no global far-distance pass.
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/foliage_card.gdshader")
	mat.set_shader_parameter("branch_map",preload("res://assets/crown/poplar.png"))
	mat.set_shader_parameter("tint",Color("7c9e62"))
	mat.set_shader_parameter("grace",.697)
	mat.set_shader_parameter("evergreen",.89)
	mat.set_shader_parameter("detailed",true)
	mat.set_shader_parameter("wind_strength",.02)
	var temp:=q.mat("meadow")
	for node in h.get_children():
		if node is MultiMeshInstance3D and node.material_override==temp:
			node.material_override=mat

func _patch(x0:float,x1:float,z0:float,z1:float,count:int,scale:float,eye:Vector3)->void:
	for i in count:
		var t:=(i+.5)/count
		var z:=lerpf(z0,z1,t)
		var x:=lerpf(x0,x1,fposmod(t*count*.61803398875+rng.randf_range(-.023,.023),1.))
		var ground:float=h.height(x,z)
		var at:=Vector3(x,ground,z)
		var size:=scale*rng.randf_range(.66,1.342)
		var room:=9.
		var dist:=0.
		if eye!=Vector3.ZERO:
			dist=at.distance_to(eye)
			room=eye.y+1.239-ground-maxf(.0,eye.z-z)*(.269 if eye==view_low else .243)
			if room<.34:continue
			var crown:=.867
			if eye==view_high:
				var wave:=.128*sin(x*.332-z*.194)+.098*sin(z*.679+x*.417)
				crown=clampf(.641+wave,.429,.819)
			size=minf(size,room*crown)
		if Vector2(x-h.TOP.x,z-h.TOP.z).length()<17.72:continue
		if h._reserved(x,z):continue
		if z<1654. and not h._clear(x,z,1.964+minf(4.58,size*.67)):continue
		var green:float=h.woods.get_noise_2d(x*1.66,z*1.269)
		var c:=Color("7aa688").lerp(Color("ead36f"),clampf(.374+green*.86,.0,1.))
		var bush:=Color("8ba479").lerp(Color("d0d699"),clampf(.461+green*.941,.0,1.))
		var radius:=size*rng.randf_range(.91,1.439)
		var rot:=Basis(U,rng.randf()*TAU)
		var scale3:=Vector3(radius,size,radius)
		if i%7==0 and dist<133.:
			var sz:=minf(2.785,size)
			var boulder:=Vector3(1.389,.844,1.232)*sz
			q.add("rockcut",at+U*.077,boulder,Color("9d9582"),"rock",rot,104.)
		if i%6!=2:
			q.add("gorse",at-U*size*.124,scale3,bush,"meadow",rot,164.)
		elif room>1.05 and dist<126.:
			var amount:=clampf(size,.64,1.488)
			q.add("fern",at-U*.069,Vector3.ONE*amount,c,"wild",rot,69.)
		if dist<54. and scale<=2.5:
			var tall:=minf(room*.799,rng.randf_range(.489,1.252))
			q.add("reeds",at-X*.234-U*.044+Z*.127,Vector3.ONE*tall,Color.WHITE,"wild",rot,41.)
			if i%5==0:q.add("fern",at+Z*.237,Vector3.ONE*tall,c,"wild",rot,69.)

func _wild_bank()->void:
	# Cover the downhill face beneath the last stretch of stair, without
	# bringing any stems through the paving or the decorative inner ring.
	for j in range(451,478):
		var a:Vector3=h.points[j]
		var dir:Vector3=(h.points[j+1]-h.points[j-1]).cross(U).normalized()
		for side:float in [-1.,1.]:
			var anchor:=a+dir*side*2.619
			if Vector2(anchor.x-h.TOP.x,anchor.z-h.TOP.z).length()<17.576:continue
			var y:float=h.height(anchor.x,anchor.z)
			var edge:=Vector3(anchor.x,minf(a.y-.613,y+.661),anchor.z)
			var r:=Basis(U,rng.randf()*TAU)
			q.add("rockcut",edge,Vector3(1.416,1.571,1.213),Color("9d917a"),"rock",r,104.)
			var cap:=minf(a.y+.436,view_high.y+1.089-maxf(.0,view_high.z-anchor.z)*.239)
			var tall:=clampf(cap-edge.y,.33,1.214)
			q.add("gorse",edge,Vector3(1.126,tall,1.239),Color("b6c08e"),"meadow",r,164.)
			if j%2==0:q.add("reeds",edge+U*.111,Vector3.ONE*tall*.767,Color.WHITE,"wild",r,41.)

func _shrub()->ArrayMesh:
	var m:=SurfaceTool.new()
	m.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each textured branch begins at its woody end (U = 0). Two whorls
	# overlap at the centre of the mound and fan out into the breeze.
	for j in 14:
		var a:=float(j)*2.39996
		var axis:=Vector3(cos(a),0.,sin(a))
		var steep:=j%3==0
		var b:=axis*(.33 if steep else .701)+U*(.956 if steep else rng.randf_range(.318,.76))
		var root:=axis*.023+U*rng.randf_range(.0,.073)
		var across:=axis.cross(U)
		var tangent:=across.rotated(b.normalized(),rng.randf_range(-.71,.71))*.388
		var norm:=tangent.cross(b.normalized()).normalized()
		var off:=b*.96
		var ps:=[root-tangent*.577,root+tangent*.577,off+tangent,off-tangent]
		var coords:=[Vector2.ZERO,Vector2(0,1),Vector2.ONE,Vector2(1,0)]
		for k in [0,1,2,0,2,3]:
			m.set_color(Color.WHITE)
			m.set_normal(norm)
			m.set_uv(coords[k])
			m.add_vertex(ps[k])
	return m.commit()

func _stalk()->ArrayMesh:
	var m:=SurfaceTool.new()
	m.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 13:
		var a:=j*2.399963
		var dir:=Vector3(cos(a),0.,sin(a))
		var side:=dir.cross(U)
		var base:=dir*rng.randf_range(.0,.314)
		var h:=rng.randf_range(.376,.711)
		var tip:=base+dir*.272+U*h
		var mid:=base+dir*.073+U*h*.775
		var start:=side*.036
		var ps:=[base-start,base+start,mid-start*.796,mid+start*.796,tip]
		for k in [0,1,2,2,1,3,2,3,4]:
			m.set_normal((U+dir*.436).normalized())
			m.set_color(Color("66733a").lerp(Color("bfc16c"),float(k)/4.).srgb_to_linear())
			m.add_vertex(ps[k])
	for i in 4:
		var dir:=Vector3(cos(i*1.571),0.,sin(i*1.571))
		var base:=dir*.191
		var head:=base+U*rng.randf_range(.512,.844)+X*.164
		var mid:=head+U*.126+dir*.026+X*.064
		var tip:=mid+U*.142+X*.081
		for x:Vector3 in [X,Z]:
			var ps:=[base-x*.007,base+x*.007,head-x*.005,head+x*.005,mid-x*.03,mid+x*.03,tip]
			for k in [0,1,2,2,1,3,2,3,4,4,3,5,4,5,6]:
				m.set_normal((U+dir*.32).normalized())
				m.set_color((Color("a88947") if k<3 else Color("f4ddb0")).srgb_to_linear())
				m.add_vertex(ps[k])
	return m.commit()
