extends RefCounted
## Rice, waterside reeds and bulrushes. Blade width and grain position travel
## in the UVs. The simpler distant index buffer shares the exact same roots.
const UP:=Vector3.UP
enum { RICE, GREEN, DRY, CATTAIL }
var points:=PackedVector3Array()
var normal:=PackedVector3Array()
var color:=PackedColorArray()
var coord:=PackedVector2Array()
var basal:=PackedVector2Array()
var _root:=Vector2.ZERO
var near:=PackedInt32Array()
var far:=PackedInt32Array()
var rng:=RandomNumberGenerator.new()

func build(kind:int,mat:ShaderMaterial)->ArrayMesh:
	rng.seed=28117+kind*19
	match kind:
		RICE:_paddy()
		GREEN,DRY:_reeds(kind==DRY)
		CATTAIL:_typha()
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_NORMAL]=normal
	data[Mesh.ARRAY_COLOR]=color
	data[Mesh.ARRAY_TEX_UV]=coord
	data[Mesh.ARRAY_TEX_UV2]=basal
	data[Mesh.ARRAY_INDEX]=near
	var output:=ArrayMesh.new()
	var lods:={}
	if kind!=CATTAIL:lods[.022 if kind==RICE else .037]=far
	output.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],lods)
	output.surface_set_material(0,mat)
	return output

func _dir(t:float)->Vector3:return Vector3(sin(t),0.,cos(t))

func _point(p:Vector3,n:Vector3,tint:Color,s:float,t:float)->void:
	points.append(p)
	normal.append(n)
	color.append(tint)
	coord.append(Vector2(s,t))
	basal.append(_root)

func _quad(i:int)->void:
	near.append_array(PackedInt32Array([i,i+2,i+1,i+1,i+2,i+3]))

func _leaf(origin:Vector3,axis:Vector3,rise:float,span:float,droop:float,width:float,tint:Color)->void:
	# A continuous bend is visible even at eye level. Both edges of each
	# ribbon receive their own normal to give the central vein some depth.
	var edge:=UP.cross(axis)
	var i:=points.size()
	var turn:=rng.randf_range(-1.03,1.03)
	for j in 3:
		var t:=j*.337
		var side:=edge.rotated(UP,turn*t)
		var c:=origin+UP*rise*(t*(1.+droop)-t*t*droop)+axis*span*t*t
		var n:=Vector3(0.,.38+t*t*.68,0.)-axis*(.81-t)
		var w:=width*(.77+.82*t-1.29*t*t)
		var dye:=tint.lerp(Color(.554,.421,.129),.129*t*t)
		_point(c-side*w,(n-side*.31).normalized(),dye,-1.,t)
		_point(c+side*w,(n+side*.31).normalized(),dye,1.,t)
		if j:_quad(i+(j-1)*2)
	_point(origin+UP*rise+axis*span,UP,tint.lerp(Color(.56,.38,.095),.31),.0,1.)
	near.append_array(PackedInt32Array([i+4,i+6,i+5]))
	far.append_array(PackedInt32Array([i,i+2,i+1,i+1,i+2,i+3,i+2,i+6,i+3]))

func _shaft(a:Vector3,b:Vector3,axis:Vector3,width:float,tint:Color,distant:=true)->void:
	var edge:=UP.cross(axis)
	var i:=points.size()
	var n:=(axis+UP*.37).normalized()
	_point(a-edge*width,n,tint,-1.,.0)
	_point(a+edge*width,n,tint,1.,.0)
	_point(b-edge*width*.64,n,tint,-1.,1.)
	_point(b+edge*width*.64,n,tint,1.,1.)
	_quad(i)
	if distant:far.append_array(PackedInt32Array([i,i+2,i+1,i+1,i+2,i+3]))

func _ear(origin:Vector3,axis:Vector3,h:float,span:float,tint:Color,fluffy:bool)->void:
	# Rice panicles have heavy hanging tips. Reeds branch upwards and curl.
	var radial:=axis.cross(UP)
	tint.a=.52 if fluffy else .73
	var base:=points.size()
	var layers:=3 if fluffy else 2
	for l in layers:
		var side:=radial.rotated(UP,l*1.96)
		var i:=points.size()
		var width:=(.032 if fluffy else .0128)*rng.randf_range(.83,1.1)
		for j in 4:
			var t:=j/3.
			var w:=width*(.157+sin(PI*t))
			var offset:Vector3=side.cross(UP)*w*.414*l
			var n:=(side.cross(UP)+UP*.783).normalized()
			var y:float=h*(t+.78*t*(1.-t) if fluffy else 2.17*t-2.89*t*t)
			var c:=origin+offset+axis*span*(.491*t+.509*t*t)+UP*y
			var col:=tint*lerpf(.683,1.126,t)
			col.a=tint.a
			_point(c-side*w,n,col,-1.,t)
			_point(c+side*w,n,col,1.,t)
			if j:_quad(i+(j-1)*2)
		if i==base:far.append_array(PackedInt32Array([i,i+2,i+1,i+1,i+2,i+3,i+2,i+6,i+3]))

func _rice_leaf(origin:Vector3,axis:Vector3,rise:float,span:float,sag:float,width:float,base:Color,long_range:bool)->void:
	# Arch each leaf along its own line of growth. A twist presents the dark
	# underside as the tip bows under its own weight.
	var side:=UP.cross(axis)
	var start:=points.size()
	var curl:=rng.randf_range(-.21,.23)
	var fold:=rng.randf_range(-.98,.98)
	for j in 6:
		var t:=j*.2
		var w:=width*(.717+.586*sin(PI*t*.82))*(1.-.981*pow(t,2.93))
		var edge:=side.rotated(UP,t*fold)
		var body:=origin+UP*rise*(t*(1.+sag)-t*t*sag)+axis*span*pow(t,1.81)+side*curl*span*t*t
		var aim:=UP*rise*(1.+sag-2.*sag*t)+axis*span*1.81*pow(t,.81)+2.*side*curl*span*t
		var n:=edge.cross(aim).normalized()
		if n.y<0.:n=-n
		var tint:=base.lerp(Color(.38,.255,.051),.28*t*t)*(.52+.633*t)
		tint.a=1.
		_point(body-edge*w,(n-edge*.274).normalized(),tint,-1.,t)
		_point(body+edge*w,(n+edge*.274).normalized(),tint,1.,t)
		if j:_quad(start+2*(j-1))
	if long_range:
		var i:=start
		far.append_array(PackedInt32Array([i,i+6,i+1,i+1,i+6,i+7,i+6,i+10,i+7]))

func _paddy()->void:
	for i in 11:
		var c:=Vector3(rng.randf_range(-.427,.426),-.021,rng.randf_range(-.422,.432))
		_root=Vector2(c.x,c.z)
		var height:=rng.randf_range(.664,1.041)
		var green:=Color("485326").lerp(Color("929435"),rng.randf()).srgb_to_linear()
		var direction:=i*2.399
		for j in 6:
			var t:=direction+2.399*j+rng.randf_range(-.25,.25)
			var reach:=rng.randf_range(.154,.431)
			var h:=height*rng.randf_range(.342,.864)
			var edge:=_dir(t)
			_rice_leaf(c+edge*.018,edge,h,reach,rng.randf_range(.76,2.29),rng.randf_range(.0076,.0154),green,j<4)
		var axis:=_dir(direction+.421)
		var head:=c+axis*rng.randf_range(.069,.163)+UP*height
		_shaft(c,head,axis,.0046,green)
		var gold:=Color("b88a38").lerp(Color("e5c574"),rng.randf()).srgb_to_linear()
		_ear(head,axis,rng.randf_range(.074,.126),rng.randf_range(.101,.207),gold,false)
		var branch:=_dir(direction-1.03)
		var second:=c+branch*.132+UP*height*.879
		_shaft(c,second,branch,.0036,green,false)
		_ear(second,branch,.089,.151,gold.lerp(green,.27),false)


func _reeds(dry:bool)->void:
	for i in 12:
		var d:=_dir(i*2.3999)
		var c:=d*rng.randf_range(.04,.342)-UP*.027
		_root=Vector2(c.x,c.z)
		var top:=c+UP*rng.randf_range(.826,1.915)+d*rng.randf_range(.041,.31)
		var tint:=Color("6d7c35").lerp(Color("baa856"),rng.randf()*.88)
		if dry:tint=Color("87693b").lerp(Color("b8a567"),rng.randf())
		tint=tint.srgb_to_linear()
		_shaft(c,top,d,.009,tint)
		_shaft(c,top,d.cross(UP),.0084,tint,false)
		for j in 4:
			var axis:=d.rotated(UP,rng.randf_range(-.55,.55))
			if j%2==0:axis=-axis
			var h:=rng.randf_range(.14,.351)
			_leaf(c.lerp(top,.108+.175*j),axis,h,rng.randf_range(.216,.49),rng.randf_range(1.12,3.1),rng.randf_range(.0131,.024),tint)
		if i%4==0:continue
		var gold:=Color("bf995c").lerp(Color("e0ceaa"),rng.randf()).srgb_to_linear()
		_ear(top,d,rng.randf_range(.172,.34),rng.randf_range(.125,.298),gold,true)

func _typha()->void:
	for j in 34:
		var d:=_dir(j*2.399)
		var tint:=Color("657235").lerp(Color("aaa34e"),rng.randf()).srgb_to_linear()
		var c:=d*rng.randf_range(.018,.194)-UP*.05
		_root=Vector2(c.x,c.z)
		_leaf(c,d,rng.randf_range(.323,.984),rng.randf_range(.066,.356),rng.randf_range(.47,1.4),rng.randf_range(.008,.017),tint)
	for j in 4:
		var d:=_dir(j*1.741)
		var root:=d*.085-UP*.05
		_root=Vector2(root.x,root.z)
		var base:=root+UP*rng.randf_range(.74,1.218)+d*rng.randf_range(.035,.216)
		var axis:=(base-root).normalized()
		var side:=axis.cross(d).normalized()
		var green:=Color("939555").srgb_to_linear()
		_shaft(root,base,d,.0047,green)
		_shaft(root,base,side,.0047,green)
		var radius:=rng.randf_range(.012,.017)
		var span:=rng.randf_range(.17,.261)
		var tone:=Color("4d2f20").lerp(Color("885135"),rng.randf()).srgb_to_linear()
		tone.a=.23
		var start:=points.size()
		for u in 4:
			var y:float=[0.,.054,.917,1.][u]
			var w:float=[.27,.93,1.,.15][u]
			for k in 7:
				var n:=side.rotated(axis,TAU*k/6.)
				_point(base+axis*(span*y)+n*w*radius,n,tone,k/3.-1.,y)
				if u>0 and k>0:
					var j0:=start+(u-1)*7+k-1
					near.append_array(PackedInt32Array([j0,j0+1,j0+7,j0+1,j0+8,j0+7]))
		var end:=base+axis*span
		_shaft(end,end+axis*.049,d,.0029,green)

