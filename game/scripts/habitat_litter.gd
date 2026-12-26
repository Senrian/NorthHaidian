extends RefCounted
## A small windrow at the base of a tree. All of its folded leaves, twigs,
## moss and the occasional flush of mushrooms use a single draw surface.
const UP:=Vector3.UP
var rng:=RandomNumberGenerator.new()
var xyz:=PackedVector3Array()
var normals:=PackedVector3Array()
var tints:=PackedColorArray()
var coords:=PackedVector2Array()
var near:=PackedInt32Array()
var far:=PackedInt32Array()

func build()->ArrayMesh:
	rng.seed=9756321
	for i in 32:
		var t:=rng.randf_range(-1.,1.)
		var c:=Vector3(t*.481,.0046+rng.randf_range(-.003,.008),rng.randf_range(-.273,.273)*(.931-.29*t*t))
		var d:=Vector3.FORWARD.rotated(UP,rng.randf()*TAU)
		_leaf(c,d,rng.randf_range(.059,.164),i)
	for j in 3:
		var p:=Vector3(rng.randf_range(-.278,.11),.007,rng.randf_range(-.171,.18))
		var d:=Vector3.RIGHT.rotated(UP,rng.randf_range(-.9,.9))
		var knee:=p+d*rng.randf_range(.094,.169)+UP*.004
		var end:=knee+d.rotated(UP,.33)*rng.randf_range(.113,.184)-UP*.002
		_twig(p,knee,.0061,.0045)
		_twig(knee,end,.0045,.0024)
		_twig(knee,knee+d.rotated(UP,-.619)*.094+UP*.011,.0037,.0016)
	for j in 3:
		var core:=Vector3((j-1)*.226,0.,rng.randf_range(-.13,.122))
		for i in 9:
			var radius:=rng.randf_range(.033,.099)
			var c:=core+Vector3.FORWARD.rotated(UP,i*2.397)*(.021*i)
			_moss(c,radius)
	for i in 3:
		var c:=Vector3(-.064+.065*i,.0,.034+sin(i*4.71)*.071)
		_mushroom(c,[.098,.072,.052][i],i)
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=xyz
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=tints
	data[Mesh.ARRAY_TEX_UV]=coords
	data[Mesh.ARRAY_INDEX]=near
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{.013:far})
	return mesh

func _v(p:Vector3,n:Vector3,col:Color,x:float,y:float)->void:
	xyz.append(p)
	normals.append(n)
	tints.append(col)
	coords.append(Vector2(x,y))

func _strip(a:int,b:int)->void:
	near.append_array(PackedInt32Array([a,b,a+1,a+1,b,b+1]))

func _leaf(center:Vector3,dir:Vector3,length:float,variant:int)->void:
	var i:=xyz.size()
	var side:=dir.cross(UP)
	var tint:=Color("644126").lerp(Color("c58c3c"),rng.randf()).srgb_to_linear()
	if variant%5==1:tint=Color("858044").srgb_to_linear()
	tint.a=.5
	var w:=length*rng.randf_range(.169,.389)
	var bend:=rng.randf_range(.029,.159)
	var arch:=rng.randf_range(-.167,.11)
	for k in 4:
		var t:=k/3.
		var spine:=center+dir*((t-.5)*length)+side*length*arch*sin(t*PI)+UP*(absf(t-.5)*bend*length)
		var span:float=w*[.061,.923,.848,.031][k]*rng.randf_range(.872,1.095)
		var offset:=UP*(span*rng.randf_range(.166,.516))
		_v(spine-side*span+offset,(UP+side*.39).normalized(),tint,-1.,t)
		_v(spine,UP,tint,.0,t)
		_v(spine+side*span+offset*.818,(UP-side*.337).normalized(),tint,1.,t)
		if k:
			var a:=i+(k-1)*3
			_strip(a,a+3)
			_strip(a+1,a+4)
	far.append_array(PackedInt32Array([i+1,i+3,i+5,i+3,i+6,i+5,i+5,i+6,i+8,i+6,i+10,i+8]))

func _twig(a:Vector3,b:Vector3,r0:float,r1:float)->void:
	var tint:=Color("785336").srgb_to_linear()
	tint.a=.082
	var axis:=(b-a).normalized()
	var i:=xyz.size()
	for j in 5:
		var n:=UP.rotated(axis,j*TAU/4.)
		_v(a+n*r0,n,tint,j/4.,.0)
		_v(b+n*r1,n,tint,j/4.,1.)
		if j:_strip(i+2*j-2,i+2*j)

func _moss(center:Vector3,r:float)->void:
	var tint:=Color("435129").lerp(Color("87924b"),rng.randf()).srgb_to_linear()
	tint.a=.285
	var i:=xyz.size()
	_v(center+UP*r*.437,UP,tint,0.,1.)
	var edge:=tint.darkened(.431)
	for k in 8:
		var d:=Vector3.FORWARD.rotated(UP,k*TAU/7.)
		var pos:=center+d*r*Vector3(1.,.0,.73)*(.91+.166*sin(k*TAU*3./7.+center.x*17.))
		_v(pos-UP*.021,(d+UP).normalized(),edge,k/7.,.0)
		_v(center.lerp(pos,.63)+UP*r*(.232+.058*cos(k*TAU*2./7.+center.z*7.)),(d*.35+UP).normalized(),tint,k/7.,.73)
		if k:
			var j:=i+2*k-1
			_strip(j,j+2)
			near.append_array(PackedInt32Array([i,j+1,j+3]))
			far.append_array(PackedInt32Array([i,j,j+2]))

func _mushroom(c:Vector3,h:float,variant:int)->void:
	var flesh:=Color("decaa1").srgb_to_linear()
	var gill:=Color("cbb698").srgb_to_linear()
	var cap:=Color("a46137").lerp(Color("7b4226"),variant*.313).srgb_to_linear()
	flesh.a=.711
	gill.a=.851
	cap.a=1.
	var tilt:=Vector3(.115*sin(variant*2.21),1.,.138*cos(variant*1.3)).normalized()
	var base:=Basis(Quaternion(UP,tilt))
	var n:=9
	var i:=xyz.size()
	var profile:=[Vector2(.118,-.19),Vector2(.067,.654),Vector2(.178,.714),Vector2(.424,.697),Vector2(.361,.876),Vector2(.182,.981),Vector2(.016,1.)]
	for j in profile.size():
		var ring:Vector2=profile[j]
		for k in n+1:
			var phi:=TAU*k/n
			var axis:=base*Vector3(sin(phi),0.,cos(phi))
			var groove:=1.+.057*sin(3.*phi+variant*.674)
			var pos:=c+axis*(h*ring.x*groove)+tilt*(h*ring.y)
			var normal:=axis
			var tint:=flesh
			if j==2:
				tint=gill
				normal=-tilt
			elif j>=3:
				tint=cap
				normal=(axis*(6.-j)+tilt*(j-3.)).normalized()
			_v(pos,normal,tint,k/float(n),ring.y)
			if k and j:
				var a:=i+(j-1)*(n+1)+k-1
				_strip(a,a+n+1)
