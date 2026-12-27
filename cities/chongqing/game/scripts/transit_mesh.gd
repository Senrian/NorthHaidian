extends RefCounted
## Geometric batching shared by the tramway, stations and street frontage.
## Materials encode surface in UV2.x, intensity in UV2.y.

const CAST = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
const NO_SHADOW = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

class Batch:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector2Array()
	var f := PackedVector2Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()
	var middle:=PackedInt32Array()
	var distant:=PackedInt32Array()

	func quad(a:Vector3,b:Vector3,d:Vector3,e:Vector3,normal:Vector3,col:Color,finish:Vector2,u:Vector2,du:Vector2,dv:Vector2) -> void:
		var o:=v.size()
		v.append(a); v.append(b); v.append(d); v.append(e)
		n.append(normal); n.append(normal); n.append(normal); n.append(normal)
		t.append(u); t.append(u+du); t.append(u+du+dv); t.append(u+dv)
		c.append(col); c.append(col); c.append(col); c.append(col)
		f.append(finish); f.append(finish); f.append(finish); f.append(finish)
		if a!=b and b!=d:
			i.append(o); i.append(o+2); i.append(o+1)
		if a!=e and d!=e:
			i.append(o); i.append(o+3); i.append(o+2)

	# Keep a whole fitting or bay together within each index set. Both
	# lower levels share vertices and materials with the close-up surface.
	func lodge(start:int,w:float,h:float,l:float,energy:float)->void:
		var face:=maxf(w*h,maxf(w*l,h*l))
		var length:=maxf(w,maxf(h,l))
		if face<0.073 and length<1.942 and (absf(energy)<0.993 or face<0.021):return
		var block:=i.slice(start)
		middle.append_array(block)
		if face>=0.366 or length>=3.464 or (absf(energy)>0.993 and face>=0.104):
			distant.append_array(block)

	func add(mesh:ArrayMesh,mat:Material) -> void:
		if v.is_empty(): return
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=v
		arrays[Mesh.ARRAY_NORMAL]=n
		arrays[Mesh.ARRAY_TEX_UV]=t
		arrays[Mesh.ARRAY_TEX_UV2]=f
		arrays[Mesh.ARRAY_COLOR]=c
		arrays[Mesh.ARRAY_INDEX]=i
		var lods:={}
		if not middle.is_empty() and middle.size()*1.061<i.size():
			lods[0.119]=middle
		if not distant.is_empty() and distant.size()*1.06<middle.size():
			lods[0.297]=distant
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lods)
		mesh.surface_set_material(mesh.get_surface_count()-1,mat)

var mat:Array
var xf:=Transform3D.IDENTITY
var stack:Array[Transform3D]=[]
var body:StaticBody3D
var solid:=Batch.new()
var ink:=Batch.new()
var glass:=Batch.new()
var colors:Dictionary={}
var _grouping:=false

static func palette()->Array:
	var skin:=ShaderMaterial.new()
	skin.shader=load("res://shaders/transit.gdshader")
	var files:={
		"concrete":"surface/concrete_wall_004_Diffuse",
		"plaster":"surface/white_plaster_02_Diffuse",
		"pavement":"surface/concrete_pavement_02_Diffuse",
		"brick":"farm_dark_brick_wall_Diffuse",
		"grass":"surface/leafy_grass_Diffuse",
		"wood":"surface/life_rough_wood_Diffuse",
		"asphalt":"surface/asphalt_02_Diffuse",
		"rock_normal":"surface/concrete_wall_004_nor_gl",
		"pave_normal":"surface/concrete_pavement_02_nor_gl"
	}
	for k in files:
		skin.set_shader_parameter(k,load("res://assets/"+files[k]+".jpg"))
	var sign:=ShaderMaterial.new()
	sign.shader=load("res://shaders/transit_print.gdshader")
	sign.set_shader_parameter("ink",load("res://art/transit_print.png"))
	var pane:=ShaderMaterial.new()
	pane.shader=load("res://shaders/transit_glass.gdshader")
	return [skin,sign,pane]

func _init(m:Array) -> void:
	mat=m

func push(pos:Vector3,rot:=0.0,tilt:=0.0,bank:=0.0)->void:
	stack.append(xf)
	xf=xf*Transform3D(Basis.from_euler(Vector3(tilt,rot,bank)),pos)

func pop()->void:
	xf=stack.pop_back()

func color(rgb:int)->Color:
	if not colors.has(rgb):
		colors[rgb]=Color8((rgb>>16)&255,(rgb>>8)&255,rgb&255)
	return colors[rgb]

func b(x:float,y:float,z:float,w:float,h:float,l:float,rgb:int,k:=0,gain:=0.0,rot:=Basis.IDENTITY)->void:
	var center:=xf*Vector3(x,y,z)
	var r:=xf.basis*rot
	var i:=r.x*w*0.5
	var j:=r.y*h*0.5
	var a:=r.z*l*0.5
	var bl:=center-i-j
	var br:=center+i-j
	var tl:=center-i+j
	var tr:=center+i+j
	var c:=color(rgb)
	var f:=Vector2(k,gain)
	var u:=Vector2(x-w*0.5,-y+h*0.5)
	var v:=Vector2(z-l*0.5,-y+h*0.5)
	var p:=Vector2(x-w*0.5,z+l*0.5)
	var du:=Vector2(w,0)
	var dz:=Vector2(l,0)
	var dy:=Vector2(0,h)
	var dv:=Vector2(0,l)
	var start:=solid.i.size()
	solid.quad(tl-a,tr-a,br-a,bl-a,-r.z,c,f,u,du,dy)
	solid.quad(bl+a,br+a,tr+a,tl+a,r.z,c,f,u+dy,du,-dy)
	solid.quad(tr-a,tr+a,br+a,br-a,r.x,c,f,v,dz,dy)
	solid.quad(bl-a,bl+a,tl+a,tl-a,-r.x,c,f,v+dy,dz,-dy)
	solid.quad(tl+a,tr+a,tr-a,tl-a,r.y,c,f,p,du,-dv)
	solid.quad(bl-a,br-a,br+a,bl+a,-r.y,c,f,p-dv,du,dv)
	solid.lodge(start,w,h,l,gain)

func q(a:Vector3,b1:Vector3,c:Vector3,d:Vector3,rgb:int,k:=0,gain:=0.0,uv:=Vector2.ZERO)->void:
	var ab:=b1-a
	var ad:=d-a
	var n:=ab.cross(ad).normalized()
	if n.length_squared()<0.5: n=(c-a).cross(ad).normalized()
	if n.length_squared()<0.5: n=ab.cross(c-a).normalized()
	if n.length_squared()<0.5: return
	var batch:=glass if k==15 else solid
	var start:=batch.i.size()
	batch.quad(xf*a,xf*b1,xf*c,xf*d,xf.basis*n,color(rgb),Vector2(k,gain),uv,Vector2(ab.length(),0),Vector2(0,ad.length()))

	if k!=15 and not _grouping:batch.lodge(start,ab.length(),ad.length(),(b1-c).length(),gain)
	# Project masonry onto the dominant wall plane. A stair cheek may have a
	# near-zero edge at its foot, so an edge-length UV would smear each course.
	if k==4 or k==2:
		var t:=batch.t.size()-4
		var columns:=X if absf(n.z)>absf(n.x) else Z
		var rows:=-Y
		if absf(n.y)>maxf(absf(n.x),absf(n.z)):
			columns=X
			rows=Z
		batch.t[t]=Vector2(a.dot(columns),a.dot(rows))
		batch.t[t+1]=Vector2(b1.dot(columns),b1.dot(rows))
		batch.t[t+2]=Vector2(c.dot(columns),c.dot(rows))
		batch.t[t+3]=Vector2(d.dot(columns),d.dot(rows))

func panel(at:Vector3,normal:Vector3,w:float,h:float,num:int,gain:=0.46,up:=Vector3.UP)->void:
	var p:=xf*at
	var n:=xf.basis*normal
	var j:=xf.basis*up*h*0.5
	var i:=j.cross(n).normalized()*w*0.5
	var x:=float(num%4)*1024.0
	var y:=floorf(float(num)/4.0)*192.0
	var a:=1024.0
	var b1:=192.0
	if num==48:
		x=0; y=2304; a=2048; b1=768
	elif num>48:
		x=2048.0+512.0*(num-49); y=2304; a=512; b1=768
	var sz:=Vector2(4096,3072)
	var u:=Vector2(x+4.0,y+b1-4.0)/sz
	ink.quad(p-i-j,p+i-j,p+i+j,p-i+j,n,Color.WHITE,Vector2(num,gain),u,Vector2((a-8.0)/sz.x,0),Vector2(0,(8.0-b1)/sz.y))

func pane(p:Vector3,w:float,h:float,opacity:=0.22,rgb:=0x83b5bc,normal:=Vector3.FORWARD)->void:
	var i:=Y.cross(normal).normalized()*w*0.5
	var j:=Y*h*0.5
	q(p-i-j,p+i-j,p+i+j,p-i+j,rgb,15,opacity)

func beam(a:Vector3,d:Vector3,w:float,h:float,rgb:int,k:=0,gain:=0.0) -> void:
	var p:=(a+d)*0.5
	var e:=(d-a).normalized()
	var v:=Vector3.BACK if absf(e.y)>0.97 else Y
	var u:=v.cross(e).normalized()
	b(p.x,p.y,p.z,w,h,a.distance_to(d),rgb,k,gain,Basis(u,e.cross(u),e))

func rod(a:Vector3,d:Vector3,radius:float,rgb:int,k:=6,gain:=0.0,sides:=8,top:float=-1.0,cap:=false)->void:
	if top<0.0: top=radius
	var e:=(d-a).normalized()
	var v:=Vector3.BACK if absf(e.y)>0.97 else Y
	var u:=v.cross(e).normalized()
	v=e.cross(u)
	var start:=solid.i.size()
	_grouping=true
	var p:=a+u*radius
	var r:=d+u*top
	for j in range(1,sides+1):
		var angle:=TAU*float(j)/sides
		var step:=cos(angle)*u+sin(angle)*v
		var s:=a+step*radius
		var t:=d+step*top
		q(p,s,t,r,rgb,k,gain)
		if cap:
			q(a,s,p,a,rgb,k,gain)
			q(d,r,t,d,rgb,k,gain)
		p=s; r=t
	_grouping=false
	var diameter:=2.0*maxf(radius,top)
	solid.lodge(start,diameter,diameter,a.distance_to(d),gain)

func wall(x:float,y:float,z:float,w:float,h:float,l:float,rot:=Basis.IDENTITY)->void:
	if body==null:
		body=StaticBody3D.new()
		body.collision_layer=1
		body.collision_mask=1
	var shape:=BoxShape3D.new()
	shape.size=Vector3(w,h,l)
	var si:=CollisionShape3D.new()
	si.shape=shape
	si.transform=xf*Transform3D(rot,Vector3(x,y,z))
	body.add_child(si)

func mesh()->ArrayMesh:
	var m:=ArrayMesh.new()
	solid.add(m,mat[0])
	ink.add(m,mat[1])
	glass.add(m,mat[2])
	solid=Batch.new()
	ink=Batch.new()
	glass=Batch.new()
	return m

func put(parent:Node3D,title:String,dist:=0.0,shadows:=true)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.name=title
	n.mesh=mesh()
	n.cast_shadow=CAST if shadows else NO_SHADOW
	if dist>0:
		n.visibility_range_end=dist
		n.visibility_range_end_margin=minf(25.0,dist*0.15)
	parent.add_child(n)
	if body!=null:
		n.add_child(body)
		body=null
	return n
