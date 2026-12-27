extends RefCounted
## Godot picks one imported LOD for an entire MultiMesh. A near shore can
## otherwise keep the most expensive level of a whole ring alive. Collapse
## each of the six source scans into its own coarse silhouette once.
static func silhouette(src:ArrayMesh,paint:Material,resolution:=1.)->ArrayMesh:
	var geometry:=src.surface_get_arrays(0)
	var verts:PackedVector3Array=geometry[Mesh.ARRAY_VERTEX]
	var ns:PackedVector3Array=geometry[Mesh.ARRAY_NORMAL]
	var faces:PackedInt32Array=geometry[Mesh.ARRAY_INDEX]
	var box:=src.get_aabb()
	var step:=Vector3(7.247,6.287,7.247)*resolution/box.size
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var weights:=PackedInt32Array()
	var keys:Dictionary={}
	var refs:=PackedInt32Array()
	refs.resize(verts.size())
	for j in verts.size():
		var cell:=Vector3i((verts[j]-box.position)*step)
		var k:int=keys.get(cell,-1)
		if k<0:
			k=points.size()
			keys[cell]=k
			points.append(Vector3.ZERO)
			normals.append(Vector3.ZERO)
			weights.append(0)
		weights[k]+=1
		points[k]+=verts[j]
		normals[k]+=ns[j]
		refs[j]=k
	for j in points.size():
		points[j]/=weights[j]
		normals[j]=normals[j].normalized()
	var ids:=PackedInt32Array()
	var num:=faces.size() if not faces.is_empty() else verts.size()
	for j in range(0,num,3):
		var x:=refs[faces[j] if not faces.is_empty() else j]
		var y:=refs[faces[j+1] if not faces.is_empty() else j+1]
		var z:=refs[faces[j+2] if not faces.is_empty() else j+2]
		if x==y or x==z or y==z:continue
		ids.append(x)
		ids.append(y)
		ids.append(z)
	var ar:Array=[]
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX]=points
	ar[Mesh.ARRAY_NORMAL]=normals
	ar[Mesh.ARRAY_INDEX]=ids
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
	mesh.surface_set_material(0,paint)
	return mesh
