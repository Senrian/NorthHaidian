extends MultiMeshInstance3D
var west
var paint:=ShaderMaterial.new()
var radius:=-1.
var last:=Vector2i(500,500)
func install(root)->void:
 west=root
 name="WesternGrasses"
 var rng:=RandomNumberGenerator.new()
 rng.seed=93142
 var g:=SurfaceTool.new()
 g.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 11:
  var angle:=rng.randf()*TAU
  var side:=Vector3(cos(angle),0.,sin(angle))
  var bend:=side.cross(Vector3.UP)
  var base:=side*rng.randf_range(-.128,.128)+bend*rng.randf_range(-.147,.147)
  var dx:=side*rng.randf_range(.006,.013)
  var length:=rng.randf_range(.096,.368)
  var mid:=base+Vector3.UP*length*.53+bend*.049
  var edge:=base+Vector3.UP*length+bend*rng.randf_range(.125,.306)
  var v:=[base-dx,base+dx,mid-dx*.64,mid+dx*.64,edge]
  for j in [0,1,2,1,3,2,2,3,4]:
   g.set_uv(Vector2(float(i)/8.,[0.,0.,.53,.53,1.][j]))
   g.set_normal(Vector3.UP)
   g.add_vertex(v[j])
 var mm:=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=g.commit()
 # Submit the inner disc first. Changing quality only adjusts the visible count.
 var offsets:=PackedVector2Array()
 for j in range(-77,78):
  for i in range(-77,78):
   var cell:=Vector2(i,j)*.391
   if cell.length_squared()<30.5*30.5:offsets.append(cell)
 var sorted:=Array(offsets)
 sorted.sort_custom(func(a:Vector2,b:Vector2):return a.length_squared()<b.length_squared())
 mm.instance_count=sorted.size()
 for i in mm.instance_count:
  mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(sorted[i].x,0.,sorted[i].y)))
 multimesh=mm
 paint.shader=preload("res://shaders/west_sward.gdshader")
 paint.set_shader_parameter("grid",west.material.get_shader_parameter("grid"))
 material_override=paint
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 custom_aabb=AABB(Vector3(-34,-2,-34),Vector3(68,520,68))
 root.add_child(self)
 _process(0.)
func _process(_dt:float)->void:
 var cam:=get_viewport().get_camera_3d()
 if not cam:return
 var loc:=cam.global_position
 var p:=Vector2(loc.x,loc.z)
 var on:bool=west.AREA.grow(26.).has_point(p) and absf(loc.y-west.height(loc.x,loc.z))<34.
 if on:
  var guard=west.hub.main.window_guard
  var target:float=guard.rules[guard._profile()+"GrassM"]
  if radius!=target:
   radius=target
   paint.set_shader_parameter("reach",radius)
   multimesh.visible_instance_count=mini(multimesh.instance_count,ceili(PI*pow((radius+.5)/.391,2)))
  # Don't submit submerged tufts beneath open water.
  on=((p+Vector2(5910.,2085.))/Vector2(159.,87.)).length()+radius/87.>.84
 if visible!=on:visible=on
 if not on:return
 var cell:=Vector2i((p/.391).round())
 if cell==last:return
 last=cell
 position=Vector3(cell.x*.391,0.,cell.y*.391)
 paint.set_shader_parameter("season",1. if west.hub.world.weather==1 else .0)
