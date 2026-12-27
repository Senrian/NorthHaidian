extends SceneTree
## Bake relief signs from Noto Serif SC. Nonzero-winding scan bands handle
## overlaps between strokes in variable Chinese fonts that TextMesh rejects.
const SCALE:=128.
var curves:Array[Vector4]=[]
var events:Dictionary={}
var vertices:=PackedVector3Array()
var normals:=PackedVector3Array()
var faces:=PackedInt32Array()
var origin:=0.
var middle:=0.
var index:=0

func _initialize()->void:
	var f:=FontVariation.new()
	f.base_font=load("res://assets/serif.ttf")
	var ts:=TextServerManager.get_primary_interface()
	f.variation_opentype={ts.name_to_tag("wght"):735}
	var rid:RID=f.get_rids()[0]
	if "--huiguan" in OS.get_cmdline_user_args():
		_sign(rid,"湖广会馆",1.143,1.209,"title","huiguan")
		quit()
		return
	_sign(rid,"洪崖洞",4.02,4.193,"crown")
	_sign(rid,"洪崖洞民俗风貌区",1.287,1.613,"plaque")
	quit()

func _sign(rid:RID,words:String,em:float,spacing:float,path:String,region:String="hongya")->void:
	var ts:=TextServerManager.get_primary_interface()
	vertices.clear()
	normals.clear()
	faces.clear()
	for j:int in words.length():
		origin=(float(j)-float(words.length()-1)*.5)*spacing
		var id:=ts.font_get_glyph_index(rid,int(SCALE),words.unicode_at(j),0)
		var raw:=ts.font_get_glyph_contours(rid,int(SCALE),id)
		curves.clear()
		events.clear()
		var start:=0
		for end:int in raw.contours:
			var pts:PackedVector3Array=raw.points.slice(start,end+1)
			_outline(pts,em)
			start=end+1
		_fill()
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_INDEX]=faces
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	print(words," ",vertices.size()," points, ",faces.size()/3," triangles. ",mesh.get_aabb())
	var result:=ResourceSaver.save(mesh,"res://art/"+region+"_"+path+".res",ResourceSaver.FLAG_COMPRESS)
	assert(result==OK)

func _outline(points:PackedVector3Array,em:float)->void:
	var n:=points.size()
	var v:=PackedVector2Array()
	for i:int in n:
		var a:=points[(i+n-1)%n]
		var c:=points[i]
		var q:=points[(i+1)%n]
		var x:=Vector2(c.x,c.y)
		if c.z>.5:
			v.append(x)
			continue
		var left:=Vector2(a.x,a.y)
		var right:=Vector2(q.x,q.y)
		if a.z<.5:left=(left+x)*.5
		if q.z<.5:right=(right+x)*.5
		if a.z<.5:v.append(left)
		var segments:=clampi(ceili(sqrt(maxf(.01,(left+right-2.*x).length()*1.28))),2,6)
		for k:int in range(1,segments):
			v.append(left.bezier_interpolate(left.lerp(x,2./3.),right.lerp(x,2./3.),right,float(k)/segments))
	for i:int in v.size():
		var a:=v[i]
		var z:=v[(i+1)%v.size()]
		a=Vector2(origin+(a.x/SCALE-.5)*em,(-a.y/SCALE-.376)*em)
		z=Vector2(origin+(z.x/SCALE-.5)*em,(-z.y/SCALE-.376)*em)
		if a.distance_squared_to(z)<.000000001:continue
		events[a.y]=true
		events[z.y]=true
		if absf(z.y-a.y)>.00001:
			curves.append(Vector4(a.x,a.y,z.x,z.y))
		var normal:=Vector3(z.y-a.y,a.x-z.x,0.).normalized()
		_quad(Vector3(a.x,a.y,.07),Vector3(z.x,z.y,.07),Vector3(z.x,z.y,-.07),Vector3(a.x,a.y,-.07),normal)

func _quad(a:Vector3,c:Vector3,d:Vector3,e:Vector3,n:Vector3)->void:
	var k:=vertices.size()
	vertices.append_array(PackedVector3Array([a,c,d,e]))
	normals.append_array(PackedVector3Array([n,n,n,n]))
	faces.append_array(PackedInt32Array([k,k+1,k+2,k,k+2,k+3]))

func _at(edge:Vector4,y:float)->float:
	return edge.x+(y-edge.y)*(edge.z-edge.x)/(edge.w-edge.y)

func _cmp(a:Vector4,c:Vector4)->bool:
	return _at(a,middle)<_at(c,middle)

func _fill()->void:
	# Include crossing heights before resolving the winding intervals.
	for j:int in curves.size():
		var a:=curves[j]
		for k:int in j:
			var c:=curves[k]
			var lower:=maxf(minf(a.y,a.w),minf(c.y,c.w))
			var upper:=minf(maxf(a.y,a.w),maxf(c.y,c.w))
			if upper<=lower:continue
			var q:=_at(a,lower)-_at(c,lower)
			var r:=_at(a,upper)-_at(c,upper)
			if q*r<-.00000001:
				events[lerpf(lower,upper,q/(q-r))]=true
	var rows:=events.keys()
	rows.sort()
	for i:int in rows.size()-1:
		var low:float=rows[i]
		var high:float=rows[i+1]
		if high-low<.000001:continue
		middle=(low+high)*.5
		var active:Array[Vector4]=[]
		for c:Vector4 in curves:
			if minf(c.y,c.w)<middle and middle<maxf(c.y,c.w):
				active.append(c)
		active.sort_custom(_cmp)
		var winding:=0
		var start:=Vector4.ZERO
		for edge:Vector4 in active:
			if winding==0:start=edge
			winding+=1 if edge.w>edge.y else -1
			if winding!=0:continue
			var a:=Vector3(_at(start,low),low,.07)
			var c:=Vector3(_at(start,high),high,.07)
			var d:=Vector3(_at(edge,high),high,.07)
			var e:=Vector3(_at(edge,low),low,.07)
			var back:=Vector3.FORWARD*.14
			_quad(a,c,d,e,Vector3.BACK)
			_quad(e+back,d+back,c+back,a+back,Vector3.FORWARD)
