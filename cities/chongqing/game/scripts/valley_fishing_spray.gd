extends RefCounted
## Reuse wake sheets and a single instanced batch of stretched beads.
## Velocity, not elapsed time, controls the length and direction of each drop.
const COUNT:=168
var _pool:Array[Dictionary]=[]
var _ring:=0
var _next:=0
var _seed:=RandomNumberGenerator.new()
var _position:=PackedVector3Array()
var _speed:=PackedVector3Array()
var _age:=PackedFloat32Array()
var _width:=PackedFloat32Array()
var _drops:=MultiMesh.new()
var _node:=MultiMeshInstance3D.new()

func prepare(parent:Node3D)->void:
	_seed.seed=698101
	var plane:=PlaneMesh.new()
	for i in 9:
		var n:=MeshInstance3D.new()
		n.name="Wake"
		n.mesh=plane
		var wet:=ShaderMaterial.new()
		wet.shader=preload("res://scripts/valley_fishing_wake.gdshader")
		wet.render_priority=2
		n.material_override=wet
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.hide()
		parent.add_child(n)
		_pool.append({"node":n,"age":0.,"power":1.})
	var bead:=SphereMesh.new()
	bead.radius=1.
	bead.height=2.
	bead.radial_segments=6
	bead.rings=3
	var wet:=StandardMaterial3D.new()
	wet.vertex_color_use_as_albedo=true
	wet.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.albedo_color=Color("e5f6fa")
	wet.roughness=.119
	wet.metallic_specular=.858
	wet.render_priority=3
	bead.material=wet
	_drops.transform_format=MultiMesh.TRANSFORM_3D
	_drops.use_colors=true
	_drops.instance_count=COUNT
	_drops.visible_instance_count=0
	_drops.mesh=bead
	_drops.custom_aabb=AABB(Vector3(-6.,-3.,-16.),Vector3(12.,8.,18.))
	_node.name="Splash"
	_node.multimesh=_drops
	_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(_node)
	_position.resize(COUNT)
	_age.resize(COUNT)
	_speed.resize(COUNT)
	_width.resize(COUNT)
	reset()

func reset()->void:
	for entry in _pool:entry.node.hide()
	_age.fill(-1.)
	_drops.visible_instance_count=0
	_node.hide()

func burst(origin:Vector3,power:=1.,drift:=Vector3.ZERO)->void:
	var e:=_pool[_ring]
	_ring=(_ring+1)%_pool.size()
	var ring:MeshInstance3D=e.node
	e.age=.0
	e.power=power
	ring.position=origin+Vector3.UP*.027
	ring.scale=Vector3(.093,1.,.093)
	ring.rotation.y=_seed.randf_range(-PI,PI)
	ring.material_override.set_shader_parameter("age",0.)
	ring.material_override.set_shader_parameter("power",power)
	ring.show()
	if power<.88:return
	for i in roundi(24.*power):
		var k:=_next
		_next=(_next+1)%COUNT
		var angle:=_seed.randf_range(0.,TAU)
		var lateral:=Vector3(cos(angle),0.,sin(angle))
		var radial:=_seed.randf_range(.17,1.46)*power
		var high:=_seed.randf_range(.49,2.72)*sqrt(power)-.32*radial
		_position[k]=origin+lateral*_seed.randf_range(.01,.133)+Vector3.UP*.039
		_speed[k]=lateral*radial+Vector3.UP*high+drift*_seed.randf_range(.14,.89)
		_width[k]=_seed.randf_range(.0048,.0189)*sqrt(power)
		_age[k]=0.

func step(dt:float,level:float)->void:
	for e in _pool:
		var ring:MeshInstance3D=e.node
		if not ring.visible:continue
		e.age+=dt
		var t:float=e.age
		if t>=1.27:
			ring.hide()
			continue
		var width:float=.108+t*(1.16-.189*t)*e.power
		ring.scale=Vector3(width,1.,width*.946)
		ring.material_override.set_shader_parameter("age",t)
	var visible:=0
	for k in COUNT:
		if _age[k]<0.:continue
		var t:=_age[k]+dt
		_age[k]=t
		var p:=_position[k]+_speed[k]*t-Vector3.UP*(4.905*t*t)
		if p.y<level:
			_age[k]=-1.
			continue
		var v:=_speed[k]-Vector3.UP*(9.81*t)
		var w:=_width[k]*(1.-.47*t)
		var b:=Basis(Quaternion(Vector3.UP,v.normalized()))
		var scale:=Vector3(w,w+minf(.051,v.length()*.0092),w)
		_drops.set_instance_transform(visible,Transform3D(b*Basis.from_scale(scale),p))
		_drops.set_instance_color(visible,Color(1.,1.,1.,.89-.43*t))
		visible+=1
	_drops.visible_instance_count=visible
	_node.visible=visible>0
