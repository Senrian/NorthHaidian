extends RefCounted
## Anchor hanging extensions to the branching points from each scanned crown.
## A curved strip carries two or three secondary shoots, while small, actual
## lanceolate leaves remain on the outer tips in the near camera.
const Surface=preload("res://scripts/royal_gardens_surface.gd")
const U:=Vector3.UP
var s:Surface
var rng:=RandomNumberGenerator.new()

func build(shape:Mesh,seed0:int,mat:Material)->ArrayMesh:
	rng.seed=93395+seed0*1377
	s=Surface.new()
	var verts:PackedVector3Array=shape.surface_get_arrays(shape.get_surface_count()-1)[Mesh.ARRAY_VERTEX]
	var shoots:=PackedVector3Array()
	for i in range(0,verts.size(),6):
		var root:Vector3=(verts[i]+verts[i+5])*.5
		var outer:Vector3=(verts[i+1]+verts[i+2])*.5
		var r:=Vector2(root.x,root.z).length()
		if r<1.94 or root.y>7.15:continue
		if outer.y>root.y+.37 and r<2.96:continue
		var distinct:=true
		for other in shoots:
			if other.distance_squared_to(root)<.125:
				distinct=false
				break
		if not distinct:continue
		shoots.append(root)
		var outward:=Vector3(root.x,0,root.z).normalized()
		var side:=U.cross(outward)
		var reach:=rng.randf_range(.8,1.88)
		var angle:=rng.randf_range(-.38,.38)
		var drop:=rng.randf_range(.45,1.83)
		for n in rng.randi_range(2,3):
			var dir:=outward.rotated(U,angle+.217*(n-1))
			var height:=clampf(root.y-drop+rng.randf_range(-1.28,.18),1.31,root.y-.16)
			var stem:=(dir*reach+side*rng.randf_range(-.29,.29))*rng.randf_range(.691,1.25)
			_strand(root,stem,height,rng.randf_range(.168,.338),rng.randf(),n==0)
	return s.finish(mat)

func _strand(base:Vector3,stretch:Vector3,drop:float,width:float,seed:float,leaves:bool)->void:
	var axis:=stretch.normalized()
	var side:=axis.cross(U)
	var offset:=s.positions.size()
	var tile:=rng.randi_range(0,3)/3.
	var spin:=rng.randf_range(-.87,.78)
	const DIV:=9
	var points:=PackedVector3Array()
	for j in DIV+1:
		var u:=j/float(DIV)
		var out:=stretch*(1.-pow(1.-u,4.16))
		var y:=.414*sin(1.547*PI*u)-drop*u*u*.61-drop*u*.39+.418*u
		var drift:=side*(.124*sin(u*PI*1.167+seed)*u)
		var p:=base+out+drift+U*y
		points.append(p)
		var dir:=side.rotated(U,spin+.51*sin(u*3.2+seed))
		var n:=(axis+.37*U+drift*1.862).normalized()
		var w:=width*(.83+.34*sin(u*PI))
		var c:=Color(.0,seed,tile,u)
		s.vertex(p-dir*w,n,Vector2(u,0.),c)
		s.vertex(p+dir*w,n,Vector2(u,1.),c)
	s.stitch(offset,DIV+1,2)
	if not leaves:return
	for j in range(5,DIV):
		var a:=points[j]
		var b:=points[j+1]
		var step:=(b-a).normalized()
		var tint:=Color(.5,seed,.0,j/float(DIV))
		var next:=Color(.5,seed,.0,(j+1.)/DIV)
		s.tube(a,b,.0047-.00029*j,.00441-.00029*j,tint,next,3)
		var count:=clampi(roundi(a.distance_to(b)*11.),3,7)
		for i in count:
			var t:=i/float(count)
			var p:=a.lerp(b,t)
			var dir:=side.rotated(U,(j*count+i)*2.39996+seed*5.18)
			var q:=dir*rng.randf_range(.061,.147)+step*rng.randf_range(.119,.23)
			var rib:=(q.cross(dir)).normalized()
			var mid:=p+q*.43+U*.013
			var ink:=Color(1.,seed,float(i)/count,(j+t)/DIV)
			var start:=s.positions.size()
			var norm:=(dir+U*.47).normalized()
			var w:=.0072+.0063*sin(seed*PI)
			s.vertex(p,norm,Vector2(.5,0),ink)
			s.vertex(mid-rib*w,norm,Vector2(0,.41),ink)
			s.vertex(mid+rib*w,norm,Vector2(1,.41),ink)
			s.vertex(p+q,norm,Vector2(.5,1.),ink)
			s.stitch(start,2,2)
