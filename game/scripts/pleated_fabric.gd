extends RefCounted
## Smooth folded fabric on a rectangular grid. Positions are already in
## the room's local coordinates. Each column can use a different weave.
const TRI:=[0,1,3,0,3,2]

static func sew(g:Geo,points:Array,material:String,trim:Dictionary={})->void:
	var width:=points.size()
	var count:int=points[0].size()
	var normals:=PackedVector3Array()
	normals.resize(width*count)
	for x in width:
		for y in count:
			var tangent:Vector3=points[mini(x+1,width-1)][y]-points[maxi(0,x-1)][y]
			var lengthwise:Vector3=points[x][mini(y+1,count-1)]-points[x][maxi(0,y-1)]
			normals[x*count+y]=lengthwise.cross(tangent).normalized()
	for x in range(width-1):
		var key:String=trim.get(x,material)
		var mesh:=g._tool(key+"|raw")
		for y in range(count-1):
			for corner:int in TRI:
				var i:=x+corner%2
				var j:=y+(corner>>1)
				mesh.set_normal(normals[i*count+j])
				mesh.set_uv(Vector2(float(i)/(width-1),float(j)/(count-1)))
				mesh.add_vertex(points[i][j])
