extends RefCounted
## Each peony has compound leaves on six branches, with one or two open
## flowers. The close flower is made of cupped, overlapping whorls.
const PETAL=preload("res://scripts/ymy_hanjing_peony.gdshader")
const BEDS:=[
	[2.337,4.032,8.105,17.524],[6.061,11.237,8.105,17.524],[2.431,7.866,-.653,5.128],
	[13.613,15.616,-.833,4.892],[13.956,26.523,16.413,18.791]]
const COLORS:=["ffd4d9","fa9cb2","d73969","a32970","ffebcc","f5b1ce","fef7ed","ed7394"]
var _rng:=RandomNumberGenerator.new()
var _leaves:=ShaderMaterial.new()
var _petals:=ShaderMaterial.new()
var _blooms:Array[MultiMeshInstance3D]=[]
var _st:SurfaceTool

func _v(p:Vector3,color:Color)->void:
	_st.set_color(color)
	_st.add_vertex(p)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,base:Color,top:Color)->void:
	_v(a,base)
	_v(b,top)
	_v(c,top)
	_v(a,base)
	_v(c,top)
	_v(d,base)

func _face(a:Vector3,b:Vector3,c:Vector3,base:Color,top:Color)->void:
	_v(a,base)
	_v(b,top)
	_v(c,base)

func _start()->void:
	_st=SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st.set_uv(Vector2.ZERO)

func _mesh(m:ShaderMaterial)->ArrayMesh:
	_st.generate_normals()
	_st.set_material(m)
	return _st.commit()

func _flower(detail:bool)->ArrayMesh:
	_start()
	var count:=3 if detail else 1
	for k in count:
		var petals:=10-k if detail else 7
		var span:=.112-.027*k
		for j in petals:
			var theta:=TAU*j/petals+.347*k
			var out:=Vector3(cos(theta),0.,sin(theta))
			var tangent:=Vector3(-out.z,0.,out.x)
			var tint:=Color(.98,.924,.919)*_rng.randf_range(.773,1.)
			tint.a=1.
			var start:=out*(span*.058)
			var mid:=start+out*span*.683+Vector3.UP*(.016+.011*k)
			var end:=out*span+Vector3.UP*(.041+.022*k+_rng.randf_range(-.008,.014))
			var depth:=Color(.593,.309,.417)
			if not detail:
				var edge:=tangent*.061
				_quad(start-edge*.26,end-edge,end+edge,start+edge*.26,depth,tint)
				continue
			var last_mid:=Vector3.ZERO
			var last_end:=Vector3.ZERO
			for i in 5:
				var u:=(i-2.)*.5
				var rim:=end+tangent*(.047-.007*k)*u
				rim+=Vector3.UP*(.009*cos(7.1*u+theta)-.017*u*u)+out*(.007*sin(6.81*u+theta)-.022*u*u)
				var fold:=mid+tangent*(.048-.009*k)*u+Vector3.UP*(.016*u*u+.006*cos(7.*u+theta))
				if i>0:
					var moist:=tint.lerp(depth,.43)
					_face(last_mid,start,fold,moist,depth)
					_quad(last_mid,last_end,rim,fold,moist,tint)
				last_mid=fold
				last_end=rim
	if detail:
		_st.set_uv(Vector2.ONE)
		for j in 17:
			var t:=TAU*j/17.
			var p:=Vector3(cos(t),.0,sin(t))*.014
			var q:=Vector3(-p.z,0.,p.x)*.226
			_face(p-q,p*1.19+Vector3.UP*_rng.randf_range(.052,.083),p+q,Color.WHITE,Color.WHITE)
	return _mesh(_petals)

func _branch(j:int)->Vector3:
	var theta:=j*2.401
	var width:=.107+.056*j
	return Vector3(cos(theta)*width,.99-.052*j+.042*sin(j*1.812),sin(theta)*width)

func _bush(detail:bool)->ArrayMesh:
	_start()
	for j in 6:
		var tip:=_branch(j)
		var root:=Vector3.UP*.002
		var out:=Vector3(tip.x,.0,tip.z).normalized()
		var bark:=Color("776045").srgb_to_linear()
		if detail:
			var axis:=(tip-root).normalized()
			var tangent:=axis.cross(out).normalized()
			var normal:=axis.cross(tangent).normalized()
			for k in 3:
				var a:=k*TAU/3.
				var b:=(k+1)*TAU/3.
				var du:=.009*(cos(a)*tangent+sin(a)*normal)
				var dv:=.009*(cos(b)*tangent+sin(b)*normal)
				_quad(root+du,tip+du*.36,tip+dv*.36,root+dv,bark,bark)
		var layers:=3 if detail else 2
		for k in layers:
			var stem:=root.lerp(tip,.397+.264*k if detail else .43+.39*k)
			var spread:=out.rotated(Vector3.UP,j*.251+(k-1)*1.972)
			var leaf_count:=3 if detail else 2
			for l in leaf_count:
				var angle:=(l-(leaf_count-1.)*.5)*.927
				var ray:=spread.rotated(Vector3.UP,angle)
				var side:=ray.cross(Vector3.UP)
				var len:=_rng.randf_range(.214,.307)*(.919 if detail else 1.38)
				var dir:=len*(ray+Vector3.UP*_rng.randf_range(.13,.49))
				var apex:=stem+dir-Vector3.UP*.067
				var middle:=stem+dir*.55
				var edge:=side*(.071 if detail else .129)
				var dark:=Color("304c23").srgb_to_linear()
				var tone:=Color("789744").srgb_to_linear().lerp(dark,_rng.randf_range(.13,.81))
				if detail:
					for sign0 in [-1.,1.]:
						var wing:Vector3=middle+edge*sign0-Vector3.UP*.037
						_face(stem,middle,wing,dark,tone)
						_face(middle,apex,wing,tone,tone.lerp(dark,.163))
				else:
					_face(stem,middle+edge,apex,dark,tone)
					_face(stem,middle-edge,apex,dark,tone)
	return _mesh(_leaves)

func _batch(root:Node3D,model:Mesh,instances:Array,near:float,far:float,flower:bool)->void:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=model
	mm.instance_count=instances.size()
	for i in instances.size():
		mm.set_instance_transform(i,instances[i][0])
		mm.set_instance_color(i,instances[i][1])
	var n:=MultiMeshInstance3D.new()
	n.name="Blooms" if flower else "Shoots"
	n.multimesh=mm
	n.visibility_range_begin=near
	n.visibility_range_end=far
	n.visibility_range_end_margin=.47
	n.visibility_range_begin_margin=.47 if near>.0 else .0
	n.extra_cull_margin=.23
	if near>.0 or flower:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(n)
	if flower:_blooms.append(n)

func install(root:Node3D)->void:
	_rng.seed=175924
	_leaves.shader=PETAL
	_petals.shader=PETAL
	_petals.set_shader_parameter("blossom",true)
	var full:=_flower(true)
	var far_flower:=_flower(false)
	var bush:=_bush(true)
	var far_bush:=_bush(false)
	var patches:=0
	for sign0:float in [-1.,1.]:
		for rect in BEDS:
			var leaves:=[]
			var flowers:=[]
			var nx:=maxi(1,roundi((rect[1]-rect[0])/.757))
			var nz:=maxi(1,roundi((rect[3]-rect[2])/.757))
			for j in nx:
				for k in nz:
					var x:=lerpf(rect[0],rect[1],(j+_rng.randf_range(.26,.74))/nx)*sign0
					var z:=lerpf(rect[2],rect[3],(k+_rng.randf_range(.26,.74))/nz)
					var p:=Vector3(x,.126,z)
					var size:=_rng.randf_range(.788,1.24)
					var height:=size*(.928+.133*sin(z*1.24+x*.621)+.062*cos(x*2.17))
					var b:=Basis(Vector3.UP,_rng.randf()*TAU).scaled_local(Vector3(1.06,height,1.06))
					var pose:=Transform3D(b,p)
					var tint:=Color.WHITE.darkened(_rng.randf_range(.0,.261))
					leaves.append([pose,tint])
					if _rng.randf()<.227:continue
					var color:=posmod(floori(j*.46)+floori(k*.43)+patches,COLORS.size())
					if _rng.randf()<.21:color=_rng.randi_range(0,COLORS.size()-1)
					for i in (2 if _rng.randf()<.59 else 1):
						var flower:=pose*_branch(i)
						var petals:=Basis(Vector3.UP,_rng.randf()*TAU)*Basis(Vector3.RIGHT,_rng.randf_range(.127,1.067))
						petals=petals.scaled(Vector3.ONE*_rng.randf_range(.719,1.214))
						flowers.append([Transform3D(petals,flower),Color(COLORS[color]).srgb_to_linear()])
			_batch(root,bush,leaves,0.,31.6,false)
			_batch(root,far_bush,leaves,31.6,92.,false)
			_batch(root,full,flowers,0.,18.9,true)
			_batch(root,far_flower,flowers,18.9,76.,true)
			patches+=1

func season(autumn:bool,wet:bool)->void:
	for n in _blooms:n.visible=not autumn
	_leaves.set_shader_parameter("autumn",1. if autumn else .0)
	_leaves.set_shader_parameter("wet",1. if wet else .0)
	_petals.set_shader_parameter("wet",1. if wet else .0)
