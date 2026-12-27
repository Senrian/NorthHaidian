extends RefCounted
## Three colour families of pelargonium and alpine daisies. Bloom normals
## radiate from the centre of each flower, petals lighten towards their edges.
## One vertex-colour surface per batch for near plants, one for distance.
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
var st:SurfaceTool
var seedling:=RandomNumberGenerator.new()
var surface:=StandardMaterial3D.new()

func fill(t,poses:Array[Transform3D])->void:
	if poses.is_empty():return
	seedling.seed=233028
	surface.vertex_color_use_as_albedo=true
	surface.vertex_color_is_srgb=true
	surface.roughness=.739
	surface.cull_mode=BaseMaterial3D.CULL_DISABLED
	surface.backlight_enabled=true
	surface.backlight=Color(.124,.118,.096)
	var batches:={}
	for pose:Transform3D in poses:
		var p:=pose.origin
		var code:=Vector2i(floori((p.x+20.)/42.),floori((p.z+42.)/84.))
		if not batches.has(code):batches[code]=[]
		batches[code].append(pose)
	var high:=[]
	var low:=[]
	for j in 3:
		high.append(_clump(j,true))
		low.append(_clump(j,false))
	for key:Vector2i in batches:
		var rows:=[[],[],[]]
		for pose:Transform3D in batches[key]:
			var p:=pose.origin
			var hue:=sin(p.x*1.616+p.z*.324+p.y*.681)+seedling.randf_range(-.32,.32)
			var choice:=0 if hue<-.337 else (1 if hue<.586 else 2)
			rows[choice].append(pose)
		for j in 3:
			t._many(high[j],rows[j],.0,53.,"PetalClusters")
			t._many(low[j],rows[j],53.,152.,"BalconyBlooms")

func _vertex(p:Vector3,n:Vector3,colour:Color)->void:
	st.set_normal(n)
	st.set_color(colour)
	st.add_vertex(p)

func _leaf(p:Vector3,dir:Vector3,k:float,near:bool)->void:
	var top:=p+dir*k+U*k*seedling.randf_range(.07,.37)
	var center:=p.lerp(top,.58)+U*.12*k
	var wing:=dir.cross(U)*k*.342
	var green:=Color("304e23").lerp(Color("90af4c"),seedling.randf_range(.04,.96))
	for side:float in [-1.,1.]:
		var edge:=center+wing*side
		var normal:=(U+dir*.26+wing*side*.81).normalized()
		if near:
			_vertex(p,U,green.darkened(.43))
			_vertex(edge,normal,green)
			_vertex(top,normal,green.lightened(.12))
		elif side>0.:
			_vertex(center-wing,normal,green)
			_vertex(center+wing,normal,green)
			_vertex(top,normal,green.lightened(.15))

func _stem(p:Vector3,q:Vector3)->void:
	var col:=Color("65813b")
	for v:Vector3 in [X,Z]:
		_vertex(p-v*.016,v,col)
		_vertex(p+v*.016,v,col)
		_vertex(q,U,col)

func _flower(p:Vector3,n:Vector3,k:float,col:Color,near:bool,daisy:bool)->void:
	var x:=n.cross(X).normalized()
	var z:=n.cross(x).normalized()
	var count:=8 if daisy else 5
	if not near:count=6
	var angle:=seedling.randf()*TAU
	var heart:=Color("f5b82d") if daisy else col.darkened(.46)
	for i in count:
		var a:=angle+TAU*i/count
		var b:=angle+TAU*(i+1)/count
		var mid:=.5*(a+b)
		var dir:=x*sin(mid)+z*cos(mid)
		var face:=(n+dir*.57).normalized()
		var r:=k*(.59 if near else .911)
		var q:=p+(x*sin(a)+z*cos(a))*r
		var u:=p+(x*sin(b)+z*cos(b))*r
		var tip:=p+dir*k*seedling.randf_range(.931,1.142)+n*k*.168
		_vertex(p,n,heart)
		_vertex(q,face,col)
		_vertex(u,face,col)
		if near:
			_vertex(q,face,col)
			_vertex(tip,(n+dir*.26).normalized(),col.lightened(.13))
			_vertex(u,face,col)

func _clump(variant:int,near:bool)->Mesh:
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in (22 if near else 10):
		var a:=i*2.3999
		var dir:=Vector3(sin(a),0.,cos(a))
		var base:=U*seedling.randf_range(.0,.391)+dir*seedling.randf_range(-.24,.18)
		_leaf(base,dir,seedling.randf_range(.413,.75),near)
	var mids:=[["c92d42","f4494f","fca069"],["bd3279","f0659c","f9c4e0"],["f6b42b","ffdc40","fff4c3"]]
	for i in 5:
		var a:=TAU*i/5.
		var dir:=Vector3(sin(a),0.,cos(a))
		var p:=dir*(.44 if i<4 else .08)+U*(.646+.147*sin(a*2.01)+(.296 if i==4 else .0))
		var col:=Color(mids[variant][i%3])
		if near:_stem(dir*.174,p)
		var daisy:=variant==2
		if daisy or not near:
			_flower(p,(dir*.718+U).normalized(),.184 if daisy else .243,col,near,daisy)
		else:
			for j in 5:
				var angle:=j*PI*.5
				var n:=(Vector3(sin(angle),.382,cos(angle))+dir*.46).normalized() if j<4 else U
				_flower(p+n*.121,n,.121,col,near,false)
	st.index()
	var mesh:=st.commit()
	mesh.surface_set_material(0,surface)
	return mesh
