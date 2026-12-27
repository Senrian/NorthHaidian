extends RefCounted
## Water iris. Three pendant sepals and three raised inner petals rise
## above a fan of pleated leaves. The two variants grow in small groups.
const Surface=preload("res://scripts/royal_gardens_surface.gd")
const U:=Vector3.UP
var rng:=RandomNumberGenerator.new()

func prepare(batch)->void:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/royal_shore_iris.gdshader")
	batch.weather.append(mat)
	for kind in 2:
		batch.register("iris" if kind else "flag",_form(kind,false,mat),null,25.,58.,false,_form(kind,true,mat),18.)

func _rf(a:float,b:float)->float:return rng.randf_range(a,b)
func _axis(a:float)->Vector3:return Vector3(cos(a),0.,sin(a))

func _form(kind:int,low:bool,mat:Material)->Mesh:
	var s:=Surface.new()
	rng.seed=7036+kind*9375
	for i in (9 if low else 18):
		var angle:=i*2.39996
		var axis:=_axis(angle)
		var p:=axis*_rf(.014,.134)-U*.093
		var size:=_rf(.38,.841)
		var radius:=_rf(.014,.026)
		var edge:=axis.cross(U)
		var bend:=_rf(.107,.391)
		var first:=s.positions.size()
		var n:=4 if low else 8
		var strength:=_rf(.628,1.201)
		for j in n:
			var f:=j/float(n-1)
			var dir:=edge.rotated(U,.717*f)
			var q:=p+U*(f*size-.21*bend*f*f)+axis*f*f*bend
			var w:=radius*(.879+.21*sin(f*PI))*(1.-pow(f,5.)*.93)
			var tone:=strength*(.36+.622*f)
			for k in range(-1,2):
				var normal:=(axis+dir*.349*k+U*.69*f).normalized()
				var value:=tone*(1.207 if k==0 else .882)
				var c:=Color(.084*value,.219*value,.056*value,.04)
				var v:=q+dir*w*k-axis*.307*w*absf(k)
				s.vertex(v,normal,Vector2(k*.5+.5,f),c)
		s.stitch(first,n,3)
	for k in 3:
		var axis:=_axis(k*2.39996+.747)
		var start:=axis*.061-U*.082
		var stop:=start+axis*(.087+k*.037)+U*(.916-k*.111)
		var foot:=Color(.024,.09,.027,.064)
		var neck:=Color(.177,.301,.092,.064)
		s.tube(start,stop,.0083,.0057,foot,neck,4 if low else 7)
		var base:=stop.lerp(start,.027)
		var tip:=stop+U*.016
		s.tube(base,tip,.014,.009,foot,neck,5)
		_bloom(s,tip,k*.613+kind*.49,kind,low)
	return s.finish(mat)

func _bloom(s:Surface,tip:Vector3,turn:float,kind:int,low:bool)->void:
	var tint:=Color(.723,.46,.013,.421) if kind==0 else Color(.263,.13,.386,.421)
	var bud:=Color(.929,.671,.083,.614) if kind==0 else Color(.51,.377,.689,.614)
	for j in 6:
		var throat:=j%2==1
		var axis:=_axis(turn+PI*j/3.)
		var side:=axis.cross(U)
		var n:=4 if low else 8
		var width:=.014 if throat else .023
		var first:=s.positions.size()
		var bend:=.017*sin(j*4.637)
		for i in n:
			var f:=i/float(n-1)
			var curve:=sin(f*PI)
			var lift:=.074*f+.011*curve if throat else .017*f+.053*curve
			var reach:=.026*f if throat else .071*f+.016*f*curve
			var q:=tip+axis*reach+U*lift+side*bend*f*f
			var w:=width*(.124+.951*pow(maxf(.0,sin(PI*f)),.622))*(.748+.49*f)
			for k in range(-1,2):
				var normal:=(U+axis*(-1.54 if throat else -.996*cos(PI*f))+side*.379*k).normalized()
				var v:=q+side*w*k+U*w*.26*absf(k)*(.679+.367*sin(f*15.+j))
				var shade:=bud if throat else tint
				s.vertex(v,normal,Vector2(k*.5+.5,f),shade)
		s.stitch(first,n,3)
