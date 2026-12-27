extends "res://scripts/hongya_batch.gd"
## Static runs of windows share a mesh with the projecting sills and curtains.
## Fine detail is split into short cells so its range is measured locally.
const Finishes=preload("res://scripts/quayside_finishes.gd")
const BRICK:=15
const CERAMIC:=16
const TILE:=17
const FAN:=18
const SHUTTER:=19
const SCREEN:=20
const CANOPY:=21
const STEP:=22
const FLAT:=23
const FABRIC:=6
const PANE:=9
const BUD:=10
const GABLE:=11
const DRUM:=12
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const PITCH:=[237.,87.,46.,34.,152.]
const GREY:=Color("736b5c")
const STEEL:=Color("364143")
const TERRA:=Color("974b34")
const HONEY:=Color("fbad43")
const BUFF:=Color("d6c8ad")
const FRAME:=Color("73533c")
const LAUNDRY:=[Color("e8e0c9"),Color("9bb8bb"),Color("385f83"),Color("b85641"),Color("cf972e"),Color("e3a797"),Color("37534a"),Color("ddd0b1"),Color("789a80")]
const BLOSSOMS:=[Color("df4a2d"),Color("ce4676"),Color("feab43"),Color("d5422d"),Color("e6cada")]
var form:ShaderMaterial

func _init(parent:Node3D):
	super(parent)
	# A single positive-Z plane per fixed window keeps the backs and sides
	# of buildings legible across the river for two triangles per opening.
	var pane:=QuadMesh.new()
	pane.center_offset=Vector3(.0,.0,.5)
	shapes.append(pane)
	shapes.append(_bud())
	shapes.append(_gable())
	var drum:=CylinderMesh.new()
	drum.height=1.
	drum.top_radius=.5
	drum.bottom_radius=.5
	drum.radial_segments=18
	drum.rings=0
	shapes.append(drum)
	form=ShaderMaterial.new()
	var house:=Shader.new()
	house.code=Finishes.HOUSE
	form.shader=house
	var maps:={
		"paint_tex":"surface/white_plaster_02_Diffuse",
		"mortar_tex":"farm_dark_brick_wall_Diffuse",
		"brick_tex":"surface/red_brick_03_Diffuse",
		"cement_tex":"surface/concrete_wall_004_Diffuse",
		"slab_diff":"farm_slate_floor_03_Diffuse",
		"slab_n":"farm_slate_floor_03_nor_gl",
		"timber_tex":"surface/life_rough_wood_Diffuse",
		"masonry_n":"farm_dark_brick_wall_nor_gl",
		"concrete_n":"surface/concrete_wall_004_nor_gl",
		"timber_n":"surface/life_rough_wood_nor_gl"
	}
	for k:String in maps:
		form.set_shader_parameter(k,load("res://assets/"+maps[k]+".jpg"))
	surfaces[0]=form
	var cloth:=ShaderMaterial.new()
	var shader:=Shader.new()
	shader.code=Finishes.CLOTH
	cloth.shader=shader
	surfaces.append(cloth)

func _bud()->ArrayMesh:
	# Small blossoms and fittings only need the twenty smooth-shaded faces
	# of an icosahedron. Axes are normalised to the same box as the sphere.
	var src:=Sheet.new()
	var a:=.309017
	for v:Vector3 in [Vector3(-a,.5,0),Vector3(a,.5,0),Vector3(-a,-.5,0),Vector3(a,-.5,0),
		Vector3(0,-a,.5),Vector3(0,a,.5),Vector3(0,-a,-.5),Vector3(0,a,-.5),
		Vector3(.5,0,-a),Vector3(.5,0,a),Vector3(-.5,0,-a),Vector3(-.5,0,a)]:
		src.add(v,Vector2(v.x+.5,v.y+.5),v.normalized(),Color.WHITE)
	for face:Vector3i in [Vector3i(0,11,5),Vector3i(0,5,1),Vector3i(0,1,7),Vector3i(0,7,10),Vector3i(0,10,11),
		Vector3i(1,5,9),Vector3i(5,11,4),Vector3i(11,10,2),Vector3i(10,7,6),Vector3i(7,1,8),
		Vector3i(3,9,4),Vector3i(3,4,2),Vector3i(3,2,6),Vector3i(3,6,8),Vector3i(3,8,9),
		Vector3i(4,9,5),Vector3i(2,4,11),Vector3i(6,2,10),Vector3i(8,6,7),Vector3i(9,8,1)]:
		src.indices.append_array(PackedInt32Array([face.x,face.z,face.y]))
	return src.mesh()

func _gable()->ArrayMesh:
	# The roof and the attic floor close the three long sides of this prism.
	var src:=Sheet.new()
	for k:float in [-1.,1.]:
		var n:=X*k
		var start:=src.points.size()
		src.add(n*.5-U*.5-Z*.5*k,Vector2.ZERO,n,Color.WHITE)
		src.add(n*.5-U*.5+Z*.5*k,Vector2.RIGHT,n,Color.WHITE)
		src.add(n*.5+U*.5,Vector2(.5,1.),n,Color.WHITE)
		src.indices.append_array(PackedInt32Array([start,start+1,start+2]))
	return src.mesh()

func set_time(dark:float,rain:float=.0)->void:
	super(dark,rain)
	surfaces[FABRIC].set_shader_parameter("wet",rain)

func put(shape:int,p:Vector3,size:Vector3,paint:int,color:Color,rot:Basis=Basis.IDENTITY,lod:int=0,extra:float=1.)->void:
	var span:=maxf(size.x,maxf(size.y,size.z))
	if lod==0 and span<1.834 and shape!=PANE:lod=4
	if lod==1 and span<.445:lod=2
	if lod==2 and span<.214:lod=3
	if lod==3 and shape==Shape.OVAL:shape=BUD
	if shape==Shape.ROUND and size.x>.5 and paint==Paint.METAL:shape=DRUM
	var key:=Vector3i(shape,floori(p.x/float(PITCH[lod])),lod)
	if not banks.has(key):banks[key]=Group.new(shape,lod)
	var g:Group=banks[key]
	g.xforms.append(Transform3D(rot.scaled_local(size),p))
	g.tints.append(color.srgb_to_linear())
	g.extras.append(Color(float(paint),rng.randf(),float(shape),extra))
	total+=1

func flush()->void:
	super()
	# The glyphs are already culled individually by reach in the type shader.
	for n in holder.get_children():
		if n is MultiMeshInstance3D and n.multimesh.mesh==shapes[PANE]:
			n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if n is MeshInstance3D and lettering.has(n.material_override):
			n.visibility_range_end=.0
			n.layers=2

func cuboid(p:Vector3,w:float,h:float,d:float,axis:Vector3,paint:int,c:Color,lod:int=0,light:float=1.)->void:
	box(p,Vector3(w,h,d),paint,c,lod,Basis(axis,U,axis.cross(U)),light)

func foil(p:Vector3,axis:Vector3,dims:Vector2,points:Array,tint:Color,pattern:float=.0)->void:
	var sheet:=sample(FABRIC,p.x,2)
	var n:=axis.cross(U)
	var vertices:=PackedVector2Array()
	var pigment:=tint.srgb_to_linear()
	pigment.a=pattern
	var base:=sheet.points.size()
	for j:int in range(0,points.size(),2):
		var a:=Vector2(points[j],points[j+1])
		vertices.append(a)
		var pos:=p+axis*(a.x-.5)*dims.x-U*a.y*dims.y+n*(.028*sin(a.x*17.693)+.02*a.y)
		sheet.add(pos,a,n,pigment)
	var tris:=Geometry2D.triangulate_polygon(vertices)
	for id:int in tris:sheet.indices.append(base+id)

func clothes(a:Vector3,end:Vector3,count:int,offset:int=0)->void:
	var axis:=(end-a).normalized()
	var n:=axis.cross(U)
	var size:=a.distance_to(end)/count
	var prev:=a
	for j:int in count:
		var t:=(j+.5)/count
		var point:=a.lerp(end,t)-U*(.147*sin(PI*t))
		beam(prev,point,.015,.014,Paint.METAL,STEEL,2)
		prev=point
		var width:=minf(.964,size*.948)
		var cloth:Color=LAUNDRY[(j*3+offset)%LAUNDRY.size()]
		match (j+offset)%5:
			0,2:
				# Open-necked shirt with separate, downward-pointing sleeves.
				foil(point,axis,Vector2(width,width*1.039),[.382,.0,.441,.106,.552,.108,.627,.0,.787,.093,1.,.354,.846,.525,.749,.414,.794,.998,.503,.982,.193,1.,.218,.419,.123,.529,.0,.367,.203,.091],cloth,.756 if j%2 else .12)
				var top:=point+U*.068
				beam(top,point+axis*width*.278-U*.097,.017,.016,Paint.METAL,GREY,3)
				beam(top,point-axis*width*.271-U*.099,.017,.016,Paint.METAL,GREY,3)
			1:
				foil(point,axis,Vector2(width*.711,width*1.366),[.131,.0,.882,.0,.959,.248,.891,1.,.571,.984,.512,.327,.389,.988,.086,.986,.074,.233],Color("36526a"),.07)
			_:
				foil(point,axis,Vector2(width*.864,width*.832),[.014,.0,.986,.0,1.,.96,.66,1.,.29,.97,.0,.939],cloth,.59 if j%2 else .302)
		for k:int in [-1,1]:
			box(point+axis*width*k*.231+n*.04,Vector3(.032,.079,.037),Paint.WOOD,BUFF,3)
	beam(prev,end,.014,.014,Paint.METAL,STEEL,2)

func pole_clothes(p:Vector3,axis:Vector3,w:float,n:int,index:int)->void:
	for k:float in [-1.,1.]:
		var q:=p+axis*(w*.5*k)
		post(q+U*1.083,.024,2.166,Paint.METAL,GREY,1)
		post(q+U*.18,.069,.36,Paint.MASON,GREY,2)
	clothes(p-axis*w*.5+U*2.076,p+axis*w*.5+U*2.076,n,index)

func planter(p:Vector3,r:float,detail,flowers:bool=false,guard:bool=false)->void:
	var tint:=TERRA.lerp(Color("744636"),rng.randf()*.827)
	var h:=r*1.19
	if guard:body(p+U*.59*r,Vector3(1.781*r,h,r*1.781))
	put(Shape.CUP,p+U*h*.5,Vector3(r*2.,h,r*2.),Paint.ENAMEL,tint,Basis.IDENTITY,2)
	post(p+U*h*.912,r*.87,.082*r,Paint.WOOD,Color("47382b"),2)
	detail.leaves(p+U*(h+.111*r),r*1.712,8,1)
	if not flowers:return
	var petals:Color=BLOSSOMS[rng.randi()%BLOSSOMS.size()]
	for j:int in 4:
		var a:=j*2.4321
		var q:=p+Vector3(cos(a)*.61,1.991+.226*sin(2.134*a),sin(a)*.61)*r
		beam(p+U*h,q,.012,.012,Paint.WOOD,Color("465637"),3)
		for i:int in 3:
			var v:=Vector3(.108*cos(i*2.094),.06,.108*sin(i*2.094))*r
			orb(q+v,Vector3(.286,.229,.291)*r,Paint.ENAMEL,petals.lerp(BUFF,rng.randf()*.277),3)
		orb(q+U*.142*r,Vector3.ONE*.179*r,Paint.ENAMEL,HONEY,3)

func trail(p:Vector3,h:float,detail)->void:
	var last_p:=p
	var count:=maxi(3,ceili(h/.426))
	for j:int in count:
		var t:=(j+1.)/count
		var q:=p+Vector3(sin(t*5.4+p.x)*.188,-h*t,cos(t*2.61+p.z)*.142)
		beam(last_p,q,.021,.024,Paint.WOOD,Color("676241"),2)
		var r:=.789-.289*t
		var stem:=Vector3(.217,.053,.317)*r
		var leaf:=Vector3(.033,-.659,.042)*r
		detail.leaf_card(q,stem,leaf,Color("c1d594"),1)
		detail.leaf_card(q+X*.179,-Z*r*.461+X*.13,leaf,Color("bec889"),1)
		last_p=q

func petals_on_rail(a:Vector3,end:Vector3,detail,chunk:int)->void:
	beam(a-U*.139,end-U*.139,.322,.243,Paint.WOOD,FRAME,1)
	beam(a-U*.055,end-U*.055,.37,.079,Paint.WOOD,Color("b3885c"),1)
	beam(a-U*.081,end-U*.081,.381,.041,Paint.METAL,GREY,1)
	for j:int in 7:
		var p:=a.lerp(end,(j+.5)/7.)
		detail.leaves(p+U*.099,.354,5)
		var tint:Color=BLOSSOMS[(chunk+j/3)%BLOSSOMS.size()]
		for k:int in 4:
			var q:=p+Vector3(rng.randf_range(-.099,.1),rng.randf_range(.139,.243),rng.randf_range(-.136,.11))
			orb(q,Vector3(.129,.091,.113),Paint.ENAMEL,tint,3)
		if j%3==0:trail(p,.827,detail)
