extends RefCounted
## World-space construction kit for the peninsula. All geometry is built once.
## Store metres along each facade in UV, not world X/Z. This keeps window bays
## continuous around bevels, podiums, the sails and the roof of the Crystal.

const UP := Vector3.UP
const E := Vector3.RIGHT
const S := Vector3.BACK
const N := Vector3.FORWARD
const W := Vector3.LEFT
const GOLD := Color("ffd082")
const WHITE := Color("ffedcd")
const INK := Color("29363b")
const STEEL := Color("899399")
const BRASS := Color("b58a58")
const PALE := Color("cfc5b0")
const BLUE := Color("8cdcff")

# Opaque surface finishes / emitted radiance. Packed in the instance alpha byte.
enum {CAST, METAL, TIMBER, STONE, IVORY, GILT, TRIM, BULB, LENS, WASH, LEAF, SOIL, SLATE, RED, SILL, COPPER}
# Facade profiles. The millimetric detail lives in the material.
enum {OFFICE, CRYSTAL, FLATS, HOTEL, MALL, THEATRE, GALLERY, LED, TERRACE, CLASSIC, MATRIX}
# Mesh bins and solid primitive bins.
enum {SURFACE, FACADE, PRINT, FLOOR, SHOP, GLASS, PAPER, BOX, ROD, BALL, PETALS}
enum {FAR, BLOCK, STREET, CLOSE}

class Sheet:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var s := PackedVector2Array()
	var idx := PackedInt32Array()

	func quad(a:Vector3,b:Vector3,f:Vector3,d:Vector3,col:Color,uv0:Vector2,uv1:Vector2,attr:Vector2,local:bool=false)->void:
		var k := v.size()
		var normal := (f-a).cross(b-a).normalized()
		if normal.length_squared() < .5:
			normal=(d-a).cross(b-a).normalized()
			if normal.length_squared() < .5:return
		v.push_back(a)
		v.push_back(b)
		v.push_back(f)
		v.push_back(d)
		for i in 4:
			n.push_back(normal)
			c.push_back(col)
			if not local:s.push_back(attr)
		u.push_back(uv0)
		u.push_back(Vector2(uv0.x,uv1.y))
		u.push_back(uv1)
		u.push_back(Vector2(uv1.x,uv0.y))
		if local:
			s.push_back(Vector2(0,1))
			s.push_back(Vector2.ZERO)
			s.push_back(Vector2(1,0))
			s.push_back(Vector2.ONE)
		idx.push_back(k)
		idx.push_back(k+1)
		idx.push_back(k+2)
		idx.push_back(k)
		idx.push_back(k+2)
		idx.push_back(k+3)

	func tri(a:Vector3,b:Vector3,f:Vector3,col:Color)->void:
		var normal := (f-a).cross(b-a).normalized()
		if normal.length_squared()<.5:return
		for pt:Vector3 in [a,b,f]:
			idx.push_back(v.size())
			v.push_back(pt)
			n.push_back(normal)
			c.push_back(col)
			u.push_back(Vector2(pt.x,pt.z))
			s.push_back(Vector2.ZERO)

	func done()->ArrayMesh:
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=v
		arrays[Mesh.ARRAY_NORMAL]=n
		arrays[Mesh.ARRAY_COLOR]=c
		arrays[Mesh.ARRAY_TEX_UV]=u
		arrays[Mesh.ARRAY_TEX_UV2]=s
		arrays[Mesh.ARRAY_INDEX]=idx
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		return m

class Cluster:
	var data:=PackedFloat32Array()
	func put(at:Vector3,b:Basis,c:Color)->void:
		data.append_array(PackedFloat32Array([
			b.x.x,b.y.x,b.z.x,at.x,
			b.x.y,b.y.y,b.z.y,at.y,
			b.x.z,b.y.z,b.z.z,at.z,
			c.r,c.g,c.b,c.a
		]))

var host:Node3D
var world:Node
var rng:=RandomNumberGenerator.new()
var _materials:Array[ShaderMaterial]=[]
var _kernels:Array[Mesh]=[]
var _bins:Dictionary={}
var _grid:Dictionary={}
var _body:StaticBody3D
var _owner:int
var _zone:="解放碑"
var _is_headless:=false
var _test_count:=0
var _lights:Array[OmniLight3D]=[]
var _energy:=PackedFloat32Array()

func _begin(root:Node3D,w:Node)->void:
	host=root
	world=w
	rng.seed=21940811
	_is_headless=DisplayServer.get_name()=="headless"
	for file in ["surface","facade","print","square","shop","glass"]:
		var mat:=ShaderMaterial.new()
		mat.shader=load("res://shaders/skyline_"+file+".gdshader")
		mat.resource_name="Skyline "+file
		_materials.append(mat)
	_tex(SURFACE,"rock","assets/surface/concrete_wall_004_Diffuse.jpg")
	_tex(SURFACE,"wood","assets/surface/life_dark_wood_Diffuse.jpg")
	_tex(PRINT,"sheet","art/skyline/boulevard.png")
	_tex(FLOOR,"paving","assets/surface/concrete_pavement_02_Diffuse.jpg")
	_tex(FLOOR,"grains","assets/surface/pavement_04_nor_gl.jpg")
	_tex(SHOP,"shop_wall","art/skyline/shopwalls.jpg")
	var paper:=ShaderMaterial.new()
	paper.shader=_materials[PRINT].shader
	paper.resource_name="山城小读"
	_materials.append(paper)
	_tex(PAPER,"sheet","art/skyline/bookroom.png")
	var r:=CylinderMesh.new()
	r.radial_segments=10
	r.rings=0
	r.height=1.
	r.top_radius=.5
	r.bottom_radius=.5
	var bulb:=SphereMesh.new()
	bulb.radial_segments=10
	bulb.rings=5
	_kernels=[BoxMesh.new(),r,bulb,_flowers()]

func _tex(which:int,param:String,where:String)->void:
	if not _is_headless:
		_materials[which].set_shader_parameter(param,load("res://"+where))

func set_time(hour:float,dark:float)->void:
	for mat in _materials:
		mat.set_shader_parameter("dark",dark)
	_materials[PRINT].set_shader_parameter("hour",hour)
	for i in _lights.size():
		_lights[i].visible=dark>.07
		_lights[i].light_energy=_energy[i]*dark

func _fill(pos:Vector3,c:Color,radius:float,energy:float)->void:
	var l:=OmniLight3D.new()
	l.position=pos
	l.omni_range=radius
	l.omni_attenuation=1.26
	l.light_color=c
	l.shadow_enabled=false
	l.light_specular=.44
	l.distance_fade_enabled=true
	l.distance_fade_begin=63.
	l.distance_fade_length=30.
	l.visible=false
	host.add_child(l)
	_lights.append(l)
	_energy.push_back(energy)

func _set_zone(area:String)->void:
	_flush()
	_zone=area
	_body=StaticBody3D.new()
	_body.name=area+"·建筑"
	_body.collision_layer=1
	_body.collision_mask=0
	host.add_child(_body)
	_owner=_body.create_shape_owner(_body)

func _flush()->void:
	for id:int in _bins:
		var kind:=id%16
		var lod:=id>>4
		var mi:GeometryInstance3D
		if kind<BOX:
			var s:Sheet=_bins[id]
			if s.idx.is_empty():continue
			var mesh:=MeshInstance3D.new()
			mesh.mesh=s.done()
			mesh.material_override=_materials[kind]
			mi=mesh
		else:
			var group:Cluster=_bins[id]
			if group.data.is_empty():continue
			var batch:=MultiMesh.new()
			batch.transform_format=MultiMesh.TRANSFORM_3D
			batch.use_colors=true
			batch.mesh=_kernels[kind-BOX]
			batch.instance_count=group.data.size()>>4
			batch.buffer=group.data
			var boxes:=MultiMeshInstance3D.new()
			boxes.multimesh=batch
			boxes.material_override=_materials[SURFACE]
			mi=boxes
		mi.name=_zone+"_"+str(id)
		if kind in [PRINT,SHOP,FLOOR,GLASS,PAPER,PETALS,BALL] or lod>=STREET:
			mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if lod>0:
			mi.visibility_range_end=[0.,760.,360.,175.][lod]
			mi.visibility_range_end_margin=12.
		host.add_child(mi)
	_bins.clear()

func _finish()->void:
	_flush()
	_kernels.clear()
	world=null
	host=null

func _sheet(kind:int,lod:int=FAR)->Sheet:
	var key:=kind+(lod<<4)
	if not _bins.has(key):_bins[key]=Sheet.new()
	return _bins[key]

func _inst(kind:int,p:Vector3,b:Basis,c:Color,style:int,lod:int)->void:
	var key:=kind+(lod<<4)
	if not _bins.has(key):_bins[key]=Cluster.new()
	var g:Cluster=_bins[key]
	g.put(p,b,_ink(c,style))

func _ink(c:Color,style:int)->Color:
	return Color(c.r,c.g,c.b,style/255.)

func _dir(ang:float)->Vector3:
	return Vector3(sin(ang),0,cos(ang))

func _r(n:Vector3)->Vector3:
	return Vector3(n.z,0,-n.x)

func _basis(n:Vector3)->Basis:
	return Basis(_r(n),UP,n)

func _box(p:Vector3,size:Vector3,c:Color,style:int=CAST,z:Vector3=S,lod:int=BLOCK)->void:
	_inst(BOX,p,Basis(_r(z)*size.x,UP*size.y,z*size.z),c,style,lod)

func _beam(a:Vector3,b:Vector3,width:float,c:Color,style:int=METAL,lod:int=BLOCK,depth:float=0.)->void:
	var along:=b-a
	if along.length_squared()<.0000001:return
	var up:=along.normalized()
	var zref:=S if absf(up.z)<.9 else E
	var xvec:=up.cross(zref).normalized()
	_inst(BOX,(a+b)*.5,Basis(xvec*width,along,xvec.cross(up)*(width if depth==0. else depth)),c,style,lod)

func _rod(a:Vector3,b:Vector3,r:float,c:Color,style:int=METAL,lod:int=STREET)->void:
	var v:=b-a
	if v.length_squared()<.0000001:return
	if r<.045:
		_beam(a,b,r*1.72,c,style,lod)
		return
	var along:=v.normalized()
	var xref:=along.cross(S if absf(along.z)<.9 else E).normalized()
	_inst(ROD,(a+b)*.5,Basis(xref*r*2.,v,xref.cross(along)*r*2.),c,style,lod)

func _ball(p:Vector3,size:Vector3,c:Color,style:int=METAL,lod:int=STREET)->void:
	_inst(BALL,p,Basis.from_scale(size),c,style,lod)

func _plate(p:Vector3,z:Vector3,w:float,h:float,c:Color,style:int=CAST,lod:int=BLOCK)->void:
	var t:=_r(z)*w*.5
	var dy:=UP*h*.5
	_sheet(SURFACE,lod).quad(p-t-dy,p-t+dy,p+t+dy,p+t-dy,_ink(c,style),Vector2.ZERO,Vector2(w,h),Vector2.ZERO)

func _wall(p:Vector3,z:Vector3,w:float,h:float,c:Color,style:int,attr:Vector2,lod:int=FAR)->void:
	var t:=_r(z)*w*.5
	var dy:=UP*h*.5
	_sheet(FACADE,lod).quad(p-t-dy,p-t+dy,p+t+dy,p+t-dy,_ink(c,style),Vector2.ZERO,Vector2(w,h),attr)

func _solid(a:Vector3,b:Vector3,f:Vector3,d:Vector3,c:Color,style:int=CAST,lod:int=FAR)->void:
	_sheet(SURFACE,lod).quad(a,b,f,d,_ink(c,style),Vector2.ZERO,Vector2.ONE,Vector2.ZERO)

func _circle(p:Vector3,r:float,sides:int,rot:float=0.)->PackedVector3Array:
	var path:=PackedVector3Array()
	for i in sides:path.append(p+_dir(rot+i*TAU/sides)*r)
	return path

# All closed rings run from south towards east, seen from above.
func _bevel(p:Vector3,w:float,d:float,cut:float,z:Vector3=S,fillet:int=1)->PackedVector3Array:
	var path:=PackedVector3Array()
	var x:=_r(z)
	var s:=Vector2(w*.5,d*.5)
	var c:=minf(maxf(cut,.0),minf(s.x,s.y)*.99)
	for i in 4:
		var sx:=1 if i<2 else -1
		var sz:=1 if i==0 or i==3 else -1
		var mid:=p+x*sx*(s.x-c)+z*sz*(s.y-c)
		if c<.001:
			path.append(mid)
		else:
			for k in fillet+1:
				var ang:=(i+float(k)/fillet)*PI*.5
				path.append(mid+c*(x*sin(ang)+z*cos(ang)))
	return path

func _cap(path:PackedVector3Array,c:Color,style:int=CAST,lod:int=FAR,top:bool=true)->void:
	var s:=_sheet(SURFACE,lod)
	var ink:=_ink(c,style)
	for k in range(1,path.size()-1):
		if top:s.tri(path[0],path[k+1],path[k],ink)
		else:s.tri(path[0],path[k],path[k+1],ink)

func _lift(path:PackedVector3Array,delta:Vector3)->PackedVector3Array:
	var raised:=PackedVector3Array()
	for pt in path:raised.append(pt+delta)
	return raised

func _belt(lo:PackedVector3Array,hi:PackedVector3Array,c:Color,style:int=CAST,lod:int=FAR)->void:
	var ink:=_ink(c,style)
	var s:=_sheet(SURFACE,lod)
	for i in lo.size():
		var j:=(i+1)%lo.size()
		s.quad(lo[i],hi[i],hi[j],lo[j],ink,Vector2.ZERO,Vector2.ONE,Vector2.ZERO)

func _shell(lo:PackedVector3Array,hi:PackedVector3Array,c:Color,style:int,seed_value:float,storey:float,bottom:float=0.,lod:int=FAR,reference:PackedVector3Array=PackedVector3Array(),skip_face:int=-1)->void:
	var ink:=_ink(c,style)
	var s:=_sheet(FACADE,lod)
	var attr:=Vector2(seed_value,storey)
	var u:=0.
	for i in lo.size():
		var j:=(i+1)%lo.size()
		var w:=(lo[i].distance_to(lo[j])+hi[i].distance_to(hi[j]))*.5
		if not reference.is_empty():w=reference[i].distance_to(reference[j])
		if i==skip_face:
			u+=w
			continue
		s.quad(lo[i],hi[i],hi[j],lo[j],ink,Vector2(u,bottom),Vector2(u+w,bottom+hi[i].y-lo[i].y),attr)
		u+=w

func _drum(p:Vector3,bottom:float,top:float,h:float,sides:int,c:Color,style:int=CAST,rot:float=0.,lod:int=FAR)->void:
	var lo:=_circle(p,bottom,sides,rot)
	var hi:=_circle(p+UP*h,top,sides,rot)
	_belt(lo,hi,c,style,lod)
	_cap(hi,c,style,lod)
	if top>bottom+.03:_cap(lo,c,style,lod,false)

func _clad(path:PackedVector3Array,h:float,c:Color,style:int=METAL,lod:int=FAR,seal:bool=true)->void:
	var hi:=_lift(path,UP*h)
	_belt(path,hi,c,style,lod)
	if seal:
		_cap(hi,c,style,lod)
		_cap(path,c,style,lod,false)


func _atlas(id:int)->Rect2:
	var area:Rect2
	if id<96:
		area=Rect2(512*(id%6),128*floorf(id/6.),512,128)
	elif id>=100 and id<108:
		area=Rect2(1024*((id-100)%4),2048+1024*floorf((id-100)/4.),1024,1024)
	elif id==110 or id==111:
		area=Rect2(3072+(id-110)*256,0,256,1728)
	elif id==112:
		area=Rect2(3584,0,512,512)
	elif id>=113 and id<=115:
		area=Rect2(3584,512*(id-112),512,512)
	else:
		area=Rect2(3072+256*(id-116),1728,256,320)
	return area.grow(-2.)

func _print_quad(a:Vector3,b:Vector3,f:Vector3,d:Vector3,id:int,c:Color,style:int,lod:int,u_from:float=0.,u_to:float=1.)->void:
	var rect:=_atlas(id)
	var u0:=Vector2(rect.position.x+u_from*rect.size.x,rect.end.y)/4096.
	var u1:=Vector2(rect.position.x+u_to*rect.size.x,rect.position.y)/4096.
	_sheet(PRINT,lod).quad(a,b,f,d,_ink(c,style),u0,u1,Vector2.ZERO,true)

func _sign(p:Vector3,z:Vector3,w:float,h:float,id:int,c:Color=WHITE,style:int=0,lod:int=STREET)->void:
	var t:=_r(z)*(w*.5)
	var dy:=UP*(h*.5)
	_print_quad(p-t-dy,p-t+dy,p+t+dy,p+t-dy,id,c,style,lod)

func _window(p:Vector3,z:Vector3,w:float,h:float,id:int,c:Color=Color.WHITE,lod:int=BLOCK)->void:
	var t:=_r(z)*w*.5
	var dy:=UP*h*.5
	_sheet(SHOP,lod).quad(p-t-dy,p-t+dy,p+t+dy,p+t-dy,_ink(c,id),Vector2.ZERO,Vector2(w,h),Vector2(w,h))

func _square(p:Vector3,width:float,depth:float,mode:int,z:Vector3=S)->void:
	var x:=_r(z)*width*.5
	var dz:=z*depth*.5
	_sheet(FLOOR).quad(p-x+dz,p-x-dz,p+x-dz,p+x+dz,_ink(Color.WHITE,mode),Vector2.ZERO,Vector2(width,depth),Vector2(width,depth))

# The route planner uses a coarse spatial bin followed by metre-scale exclusion
# bounds. The first-person controller sees oriented solids, drums and hulls.
func _mark(box:Rect2)->void:
	var r:=box.grow(.52)
	for x in range(floori(r.position.x/25.),floori(r.end.x/25.)+1):
		for z in range(floori(r.position.y/25.),floori(r.end.y/25.)+1):
			var key:=Vector2i(x,z)
			if not _grid.has(key):_grid[key]=[]
			_grid[key].append(r)

func clear(p:Vector3)->bool:
	var cell:=Vector2i(floori(p.x/25.),floori(p.z/25.))
	if _grid.has(cell):
		var xz:=Vector2(p.x,p.z)
		for bounds:Rect2 in _grid[cell]:
			if bounds.has_point(xz):return false
	return true

func _collide(p:Vector3,b:Basis,shape:Shape3D)->void:
	var owner:=_body.create_shape_owner(_body)
	_body.shape_owner_set_transform(owner,Transform3D(b,p))
	_body.shape_owner_add_shape(owner,shape)
	_test_count+=1

func _block(p:Vector3,size:Vector3,z:Vector3=S,mark:bool=true)->void:
	var shape:=BoxShape3D.new()
	shape.size=size
	_collide(p,_basis(z),shape)
	if mark:
		var sz:=_r(z).abs()*size.x+z.abs()*size.z
		var xz:=Vector2(sz.x,sz.z)
		_mark(Rect2(Vector2(p.x,p.z)-xz*.5,xz))

func _bollard(p:Vector3,r:float,h:float,mark:bool=true)->void:
	var shape:=CylinderShape3D.new()
	shape.height=h
	shape.radius=r
	_collide(p+UP*h*.5,Basis.IDENTITY,shape)
	if mark:_mark(Rect2(p.x-r,p.z-r,r*2.,r*2.))

func _hull(lo:PackedVector3Array,hi:PackedVector3Array,mark:bool=true)->void:
	if lo.size()<3:return
	var centre:=Vector3.ZERO
	for p in lo:centre+=p
	centre/=lo.size()
	var data:=_lift(lo,-centre)
	data.append_array(_lift(hi,-centre))
	var shape:=ConvexPolygonShape3D.new()
	shape.points=data
	_collide(centre,Basis.IDENTITY,shape)
	if mark:
		var bounds:=Rect2(lo[0].x,lo[0].z,0,0)
		for v in lo:bounds=bounds.expand(Vector2(v.x,v.z))
		_mark(bounds)

func _stair(foot:Vector3,z:Vector3,width:float,steps:int,tread:float,rise:float,c:Color,lod:int=BLOCK)->void:
	# z points outwards from the building, towards the first step.
	var t:=_r(z)*width*.5
	for k in steps:
		var at:=foot-z*(k+.5)*tread
		var h:=(k+1)*rise
		_box(at+UP*(h*.5-.015),Vector3(width,h+.03,tread),c,STONE,z,lod)
		_box(at+UP*(h-.025)+z*tread*.5,Vector3(width,.041,.033),GOLD,SILL,z,lod)
	var mid:=foot-z*tread*steps
	var dy:=UP*steps*rise
	var lo:=PackedVector3Array([foot-t,foot+t,mid+t,mid-t])
	var hi:=PackedVector3Array([foot-t+UP*.018,foot+t+UP*.018,mid+t+dy,mid-t+dy])
	_hull(_lift(lo,-UP*.2),hi)

func _tree(p:Vector3,height:float,kind:int=0)->void:
	if world and world.has_method("tree"):world.call("tree",p,height,kind)
	_mark(Rect2(p.x-.34,p.z-.34,.68,.68))

func _flowers()->ArrayMesh:
	# A clump is actual foliage viewed from any angle. The instance tint changes
	# only the flower colour. A raised centre catches the lights from the clock.
	var sheet:=Sheet.new()
	for j in 13:
		var a:=j*2.39996
		var axis:=_dir(a)
		var side:=_r(axis)
		var x:=axis*rng.randf_range(.03,.13)
		var mid:=x+axis*.061+UP*rng.randf_range(.075,.137)
		var tip:=mid+axis*.07+UP*rng.randf_range(-.018,.09)
		var tint:=_ink(Color("77a43c").darkened(rng.randf_range(.0,.34)),LEAF)
		sheet.quad(x,mid+side*.044,tip,mid-side*.044,tint,Vector2.ZERO,Vector2.ONE,Vector2.ZERO)
	for i in 7:
		var axis:=_dir(i*2.39996)
		var bloom:=axis*sqrt(float(i)/8.)*.187+UP*rng.randf_range(.146,.217)
		for k in 5:
			var out:=_dir(k*TAU/5.+i)
			var side:=_r(out)*.022
			var mid:=bloom+out*.037+UP*.017
			var tip:=bloom+out*.056+UP*rng.randf_range(.012,.04)
			sheet.quad(bloom,mid+side,tip,mid-side,_ink(Color.WHITE,SILL),Vector2.ZERO,Vector2.ONE,Vector2.ZERO)
	return sheet.done()

func _bloom(p:Vector3,sz:float,tint:Color)->void:
	var b:=Basis(UP,rng.randf_range(-PI,PI)).scaled(Vector3.ONE*sz)
	_inst(PETALS,p,b,tint,255,CLOSE)
