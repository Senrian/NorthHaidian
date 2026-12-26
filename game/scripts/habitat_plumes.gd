extends RefCounted
## Small feather grasses, branching umbels, and cabbage whites.
## A petal, awn and blade are narrow twisted ribbons lit on both faces.
const UP:=Vector3.UP
var rng:=RandomNumberGenerator.new()
var vertex:=PackedVector3Array()
var normals:=PackedVector3Array()
var shade:=PackedColorArray()
var coord:=PackedVector2Array()
var indices:=PackedInt32Array()

func mesh(form:int)->ArrayMesh:
	rng.seed=46823+form
	match form:
		0:_foxtail()
		1:_daisy()
		3:_butterfly()
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertex
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=shade
	data[Mesh.ARRAY_TEX_UV]=coord
	data[Mesh.ARRAY_INDEX]=indices
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return m

func _dir(angle:float)->Vector3:return Vector3(cos(angle),0.,sin(angle))
func _v(p:Vector3,c:Color,n:Vector3)->void:
	vertex.append(p)
	normals.append(n)
	shade.append(c)
	coord.append(Vector2(0.,clampf(p.y*1.37,0.,1.)))

func _petal(a:Vector3,b:Vector3,c:Vector3,side:Vector3,col:Color)->void:
	var n:=side.cross(c-a).normalized()
	if n.y<0.:n=-n
	var i:=vertex.size()
	_v(a,col.darkened(.23),n)
	_v(b-side,col,n)
	_v(b+side,col,n)
	_v(c,col.lightened(.043),n)
	indices.append_array(PackedInt32Array([i,i+1,i+2,i+2,i+1,i+3]))

func _stalk(a:Vector3,b:Vector3,axis:Vector3,col:Color,thick:float,ratio:=.71)->void:
	var edge:=axis.cross(UP)*thick
	var n:=axis.normalized()
	var i:=vertex.size()
	_v(a-edge,col,n)
	_v(a+edge,col,n)
	_v(b-edge*ratio,col,n)
	_v(b+edge*ratio,col,n)
	indices.append_array(PackedInt32Array([i,i+1,i+2,i+2,i+1,i+3]))

func _foxtail()->void:
	for i in 23:
		var t:=2.4*i+rng.randf_range(-.241,.18)
		var d:=_dir(t)
		var span:=rng.randf_range(.018,.214)
		var a:=d*span-UP*.053
		var h:=rng.randf_range(.21,.58)
		var droop:=rng.randf_range(.26,.97)
		var axis:=d.rotated(UP,rng.randf_range(-.7,.64))
		var side:=axis.cross(UP)*rng.randf_range(.0028,.0063)
		var b:=a+UP*(h*.527)+axis*(.053*droop)
		var mid:=a+UP*(h*(.976-droop*.087))+axis*(.232*droop)
		var c:=a+UP*(h*(1.105-droop*.522))+axis*(.49*droop)
		var col:=Color("55642c").lerp(Color("a9b242"),rng.randf()).srgb_to_linear()
		if i%8==1:col=Color("b99a5a").srgb_to_linear()
		var n:=(axis+UP*.54).normalized()
		var j:=vertex.size()
		_v(a-side,col,n)
		_v(a+side,col,n)
		_v(b-side*.857,col,n)
		_v(b+side*.857,col,n)
		side=side.rotated(UP,sin(t)*.647)
		_v(mid-side*.522,col,n)
		_v(mid+side*.522,col,n)
		_v(c,col,n)
		indices.append_array(PackedInt32Array([j,j+2,j+1,j+1,j+2,j+3,j+2,j+4,j+3,j+3,j+4,j+5,j+4,j+6,j+5]))
	for i in 7:
		var t:=2.4*i
		var d:=_dir(t)
		var a:=d*.116-UP*.05
		var h:=rng.randf_range(.379,.704)
		var b:=a+UP*h+d*.109
		var c:=b+UP*.169+d*.067
		var green:=Color("a1a056").srgb_to_linear()
		_stalk(a,b,d,green,.0026)
		_stalk(a,b,d.cross(UP),green,.0022)
		_stalk(b,c,d,green,.0015)
		var gold:=Color("dcbe84").lerp(Color("ae7041"),rng.randf()*.79).srgb_to_linear()
		for j in 12:
			var at:=b.lerp(c,j/12.)
			var fl:=_dir(t+j*2.4)
			var s:=fl.cross(UP)*rng.randf_range(.0029,.0054)
			var span:=rng.randf_range(.012,.028)
			_petal(at,at+fl*span*.48+UP*.019,at+fl*span+UP*rng.randf_range(.039,.067),s,gold)

func _daisy()->void:
	for i in 5:
		var d:=_dir(i*2.392)
		var a:=d*.111-UP*.039
		var b:=a+UP*rng.randf_range(.337,.478)+d*rng.randf_range(.03,.183)
		var green:=Color("828d49").srgb_to_linear()
		_stalk(a,b,d,green,.004)
		_stalk(a,b,d.cross(UP),green,.0038)
		for j in 6:
			var axis:=_dir(i*.917+j*2.4)
			var base:=a.lerp(b,.11+.102*j)
			var tip:=base+axis*(.14-j*.014)+UP*.066
			_petal(base,base.lerp(tip,.52)+UP*.032,tip,axis.cross(UP)*.016,Color("72873b").srgb_to_linear())
		var white:=Color("efeade").lerp(Color("deaee9"),rng.randf()*.327).srgb_to_linear()
		for j in 10:
			var axial:=_dir(j*TAU/10.)
			var length:=rng.randf_range(.027,.042)
			var p:=b+axial*length*.19
			var q:=b+axial*length+UP*(.005+d.dot(axial)*.012)
			_petal(p,p.lerp(q,.58)+UP*.006,q,axial.cross(UP)*.0096,white)
			var k:=vertex.size()
			var yellow:=Color("e4ae30").srgb_to_linear()
			_v(b+UP*.009,yellow,UP)
			_v(b+axial*.013,yellow,UP)
			_v(b+_dir((j+1)*TAU/10.)*.013,yellow,UP)
			indices.append_array(PackedInt32Array([k,k+1,k+2]))

func _butterfly()->void:
	var dark:=Color("4b3422").srgb_to_linear()
	var ivory:=Color("fff4c9").srgb_to_linear()
	for sign_x in [-1.,1.]:
		var center:=Vector3(.002*sign_x,0.,0.)
		for lobe in 2:
			var wing:=[Vector2(.001,.002),Vector2(.009,-.021),Vector2(.026,-.03),Vector2(.041,-.028),Vector2(.039,-.012),Vector2(.029,.001),Vector2(.018,.007),Vector2(.001,.002)] if lobe==0 else [Vector2(.001,.005),Vector2(.021,-.003),Vector2(.032,.005),Vector2(.03,.015),Vector2(.022,.021),Vector2(.013,.023),Vector2(.005,.021),Vector2(.001,.005)]
			var root:=center+Vector3(.016*sign_x,.001,-.007 if lobe==0 else .008)
			for j in range(wing.size()-1):
				var p:=Vector3(wing[j].x*sign_x,.0,wing[j].y)
				var q:=Vector3(wing[j+1].x*sign_x,.0,wing[j+1].y)
				var k:=vertex.size()
				_v(root,ivory,UP)
				_v(p,ivory.lerp(dark,.942 if j in [2,3] else .185),UP)
				_v(q,ivory.lerp(dark,.921 if j in [2,3] else .234),UP)
				indices.append_array(PackedInt32Array([k,k+1,k+2]))
	_stalk(Vector3(0.,0.,-.013),Vector3(0.,0.,.021),Vector3.FORWARD,dark,.0033,.49)

