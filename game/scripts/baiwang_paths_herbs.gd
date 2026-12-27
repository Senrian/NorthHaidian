extends RefCounted
## Small understory plants. Paired pine needles, scales and petals are geometry,
## so these are still visible from the side when crouching beside the trail.
const Surface=preload("res://scripts/royal_gardens_surface.gd")
const U:=Vector3.UP
var rng:=RandomNumberGenerator.new()

func prepare(layers)->void:
	var leaf:=ShaderMaterial.new()
	leaf.shader=preload("res://scripts/baiwang_paths_botany.gdshader")
	layers.weather.append(leaf)
	var fall:=leaf.duplicate() as ShaderMaterial
	fall.set_shader_parameter("litter",true)
	layers.weather.append(fall)
	rng.seed=87236
	layers.register("needles",_needles(fall),null,23.,21.,false)
	layers.register("cone",_pinecone(fall),null,23.,24.,false)
	for i in 3:
		var fine:=_flowers(i,false,leaf)
		var cheap:=_flowers(i,true,leaf)
		layers.register("wild"+str(i),fine,null,22.,43.,false,cheap,13.)

func _rf(a:float,b:float)->float:return rng.randf_range(a,b)
func _axis(theta:float)->Vector3:return Vector3(cos(theta),0.,sin(theta))

func _needles(mat:ShaderMaterial)->Mesh:
	var s:=Surface.new()
	for j in 22:
		var origin:=Vector3(_rf(-.123,.109),_rf(.0,.0032),_rf(-.233,.214))
		var theta:=_rf(-1.84,2.14)+(PI if j%2==0 else .0)
		var opening:=_rf(.054,.337)
		var length:=_rf(.067,.143)
		var shade:=_rf(.52,1.14)
		var straw:=Color(.294*shade,.13*shade,.038*shade,.01)
		var base:=Color(.074*shade,.041*shade,.013*shade,.01)
		for side in [-1.,1.]:
			var first:=s.positions.size()
			var dir:=_axis(theta+side*opening)
			var edge:=dir.cross(U)
			var bend:=_rf(-.011,.011)
			var radius:=_rf(.00072,.00128)
			var stand:=_rf(.001,.0078)
			for i in 4:
				var f:=i/3.
				var curve:=sin(f*PI)
				var m:=origin+dir*length*f+edge*(bend*curve)+U*stand*curve
				var color:=base.lerp(straw,smoothstep(.0,.31,f))
				var half_width:=radius*(1.-f*f*.943)
				s.vertex(m-edge*half_width,(U-edge*.41).normalized(),Vector2(.0,f),color)
				s.vertex(m+edge*half_width,(U+edge*.41).normalized(),Vector2(1.,f),color)
			s.stitch(first,4,2)
	return s.finish(mat)

func _pinecone(mat:ShaderMaterial)->Mesh:
	var s:=Surface.new()
	var base:=U*.0218-Vector3.BACK*.033
	var point:=U*.013+Vector3.BACK*.037
	var axis:=(point-base).normalized()
	var side:=axis.cross(Vector3.RIGHT)
	var bark:=Color(.052,.025,.011,.153)
	var pale:=Color(.218,.099,.033,.203)
	s.tube(base-Vector3.BACK*.009,point,.0118,.0031,bark,bark,9)
	for i in 53:
		var f:=i/53.
		var theta:=i*2.399963
		var wave:=pow(maxf(.0,sin(pow(f,.774)*PI)),.682)
		var dir:=Vector3.RIGHT*cos(theta)+side*sin(theta)
		var ortho:=dir.cross(axis)
		var width:=(.0039+.0042*wave)*_rf(.794,1.029)
		var radius:=.0047+.0166*wave
		var center:=base.lerp(point,f)
		var tint:=bark.lerp(pale,_rf(.64,1.))
		var first:=s.positions.size()
		for k in 3:
			var a:=k*.5
			var edge:=width*(.429+.71*sin(a*2.199))
			var mid:=center+dir*radius*(.297+.743*a)+axis*(.0154*pow(a,1.41)-.005)
			var shade:=bark.lerp(tint,a)
			for j in range(-1,2):
				var v:=mid+ortho*edge*j-dir*.002*absf(j)-axis*.0015*absf(j)
				var n:=(dir*(.243+.957*a)+ortho*j*.615+axis*(a-.765)).normalized()
				s.vertex(v,n,Vector2(j*.5+.5,a),shade)
		s.stitch(first,3,3)
	return s.finish(mat)

func _flowers(kind:int,low:bool,mat:ShaderMaterial)->Mesh:
	# Five-lobed yellow blooms, lilac asters and small white anemones.
	var s:=Surface.new()
	var plan:=RandomNumberGenerator.new()
	plan.seed=9375+kind*2043
	rng.seed=5381+kind
	var n:int=[4,3,3][kind]
	var shade:Color=[Color(.723,.379,.016,.663),Color(.317,.195,.493,.663),Color(.745,.729,.598,.663)][kind]
	var stem:=Color(.068,.118,.026,.368)
	var leaf:=Color(.091,.183,.033,.501)
	for i in n:
		# A separate stream keeps flower tips registered across both LODs.
		var theta:=i*2.39996+plan.randf_range(-.43,.43)
		var axis:=_axis(theta)
		var foot:=axis*plan.randf_range(.004,.053)-U*.037
		var height:float=plan.randf_range(.232,.397)*[.826,1.246,.894][kind]
		var end:=foot+axis*plan.randf_range(.039,.143)+U*height
		var mid:=foot.lerp(end,.597)-axis*.0176
		var up:=(U+axis*plan.randf_range(.142,.768)+axis.cross(U)*plan.randf_range(-.261,.164)).normalized()
		var radius:float=plan.randf_range(.017,.028)*[.947,1.121,.873][kind]
		if low:
			s.tube(foot,end,.0032,.0019,stem,stem,3)
		else:
			s.tube(foot,mid,.0029,.0018,stem,leaf,4)
			s.tube(mid,end,.0018,.0012,leaf,stem,4)
		for b in (3 if low else 6):
			var f:=.162+b*(.206 if low else .119)
			var root:=foot.lerp(end,f) if low else (foot.lerp(mid,f/.597) if f<.597 else mid.lerp(end,(f-.597)/.403))
			var facing:=_axis(theta+b*2.397)
			_blade(s,root,facing,_rf(.064,.126)*(1.26-f*.718),low,kind)
		_corolla(s,end,up,radius,shade,kind,low)
	return s.finish(mat)

func _blade(s:Surface,p:Vector3,axis:Vector3,size:float,low:bool,kind:int)->void:
	var x:=axis.cross(U)
	var width:float=size*[.159,.081,.171][kind]
	var first:=s.positions.size()
	var count:=3 if low else 7
	var tint:=_rf(.613,1.073)
	var lift:=_rf(.127,.731)
	for i in count:
		var f:=i/float(count-1)
		var curl:=sin(f*PI)
		var q:=p+size*(axis*f+U*(f*lift+.19*curl))
		var leaf:=(.064+.945*curl)*width
		if not low and i%2==1:leaf*=.738
		for j in range(-1,2):
			var n:=(U-axis*(lift+.396*cos(f*PI))+x*j*.33).normalized()
			var brightness:=tint*(.526+.566*f+.164*curl)
			if j==0:brightness*=1.127
			var ink:=Color(.069*brightness,.172*brightness,.027*brightness,.512)
			var v:=q+x*(j*leaf)-U*(leaf*.311*absf(j))
			s.vertex(v,n,Vector2(j*.5+.5,f),ink)
	s.stitch(first,count,3)

func _corolla(s:Surface,p:Vector3,up:Vector3,r:float,dye:Color,kind:int,low:bool)->void:
	var x:=up.cross(Vector3.RIGHT).normalized()
	var z:=x.cross(up)
	var petals:int=[5,14,7][kind]
	var parts:=7 if low else petals
	var pollen:=Color(.763,.364,.021,.813)
	var base:=s.positions.size()
	s.vertex(p+up*r*.248,up,Vector2(.5,.5),pollen)
	for i in parts+1:
		var theta:=TAU*i/parts
		var dir:=x*cos(theta)+z*sin(theta)
		var radius:=r*(.364 if not low else 1.04)
		var rim:=p+dir*radius+up*r*(.138 if not low else .321)
		s.vertex(rim,(up+dir*.316).normalized(),Vector2(.43,.46),dye if low else pollen)
		if i>0:
			s.faces.append(base)
			s.faces.append(base+i)
			s.faces.append(base+i+1)
	if low:return
	for i in petals:
		var theta:=TAU*i/petals+_rf(-.047,.047)
		var axis:=x*cos(theta)+z*sin(theta)
		var broad:=axis.cross(up)
		var first:=s.positions.size()
		var width:float=[.496,.145,.338][kind]
		var size:=r*_rf(.891,1.084)
		var pitch:=_rf(.175,.52)
		for k in 4:
			var f:=k/3.
			var w:=width*(.27+.921*sin(f*2.608))
			if k==3 and kind==1:w*=.43
			var core:=p+axis*size*(.142+.865*f)+up*r*(.173+pitch*f*f-.173*sin(f*PI))
			for j in range(-1,2):
				var edge:=absf(j)*.069*w
				var q:=core+r*(broad*j*w+up*edge)
				if k==3:q+=axis*r*(.063*absf(j)-.073 if kind==0 else -.117*absf(j))
				var n:=(up+axis*(.378-pitch*f*1.31)-broad*.31*j).normalized()
				var tint:=.646+.358*f+.083*absf(j)
				var color:=Color(dye.r*tint,dye.g*tint,dye.b*tint,dye.a)
				s.vertex(q,n,Vector2(.5+j*.5,f),color)
		s.stitch(first,4,3)
	for i in 6:
		var theta:=TAU*i/6.
		var bud:=p+(x*cos(theta)+z*sin(theta))*r*.243
		s.tube(bud+up*r*.066,bud+up*r*.337,r*.026,r*.065,Color(.133,.077,.011,.813),pollen,3)
