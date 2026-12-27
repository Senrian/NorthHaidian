extends RefCounted
## Surface builder shared by the aquatic perennials and willow shoots.
var positions:=PackedVector3Array()
var normals:=PackedVector3Array()
var tex:=PackedVector2Array()
var dye:=PackedColorArray()
var faces:=PackedInt32Array()

func vertex(p:Vector3,n:Vector3,uv:Vector2,c:Color)->void:
	positions.append(p)
	normals.append(n)
	tex.append(uv)
	dye.append(c)

# Connect rows with an explicit seam. Both sides of these thin skins are lit.
func stitch(start:int,rows:int,cols:int)->void:
	for j in range(1,rows):
		var k:=start+j*cols
		for i in range(1,cols):
			var b:=k+i
			faces.append(b-cols-1)
			faces.append(b-cols)
			faces.append(b)
			faces.append(b-cols-1)
			faces.append(b)
			faces.append(b-1)

func finish(mat:Material)->ArrayMesh:
	var out:=ArrayMesh.new()
	var ar:Array=[]
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX]=positions
	ar[Mesh.ARRAY_NORMAL]=normals
	ar[Mesh.ARRAY_TEX_UV]=tex
	ar[Mesh.ARRAY_COLOR]=dye
	ar[Mesh.ARRAY_INDEX]=faces
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
	out.surface_set_material(0,mat)
	return out

func tube(a:Vector3,b:Vector3,r:float,r_tip:float,c:Color,d:Color,n:=5)->void:
	var axis:=(b-a).normalized()
	var seed:=Vector3.RIGHT if absf(axis.x)<.85 else Vector3.BACK
	var x:=axis.cross(seed).normalized()
	var z:=x.cross(axis)
	var base:=positions.size()
	for j in 2:
		for i in n+1:
			var theta:=i*TAU/n
			var norm:=x*cos(theta)+z*sin(theta)
			vertex((b if j else a)+norm*(r_tip if j else r),norm,Vector2(i/float(n),j),d if j else c)
	stitch(base,2,n+1)
