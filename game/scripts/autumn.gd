extends MultiMeshInstance3D
## Small groups of bilobed ginkgo leaves. Spawn clear of ceilings, follow a
## world-space breeze, then slide over the ground or stir behind a rear tyre.
const N:=64
class Leaf:
	var pos:Vector3
	var floor_y:float
	var twist:float
	var size:float
	var velocity:=Vector3.ZERO
	var tilt:float
	var age:=0.
	var phase:float
	var ttl:float
	var tint:Color
	var raised:=false

var leaves:Array[Leaf]=[]
var hub
var player:PlayerController
var world:CampusWorld
var wind:=0.
var away:=Vector3(0.,-100.,0.)
var rng:=RandomNumberGenerator.new()
var debt:=0.

static func install(w:CampusWorld,p:PlayerController)->void:
	var a:=new()
	a.name="Ginkgo"
	a.player=p
	a.world=w
	w.add_child(a)
	a.rng.seed=20060923
	a.multimesh=MultiMesh.new()
	a.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	a.multimesh.use_colors=true
	a.multimesh.mesh=a._leaf()
	a.multimesh.instance_count=N
	a.multimesh.visible_instance_count=0
	a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _vertex(s:SurfaceTool,p:Vector3,v:float)->void:
	s.set_normal(Vector3.UP)
	s.set_color(Color(v,v,v))
	s.add_vertex(p)

func _leaf()->ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paper:=StandardMaterial3D.new()
	paper.vertex_color_use_as_albedo=true
	paper.cull_mode=BaseMaterial3D.CULL_DISABLED
	paper.roughness=.783
	s.set_material(paper)
	var prev:=Vector3.ZERO
	for i in 25:
		var a:=(i-12)*.092
		var len:=(.058+.012*cos(a*2.8))*(.97+.035*sin(i*17.))*(.71 if i==12 else 1.)
		var tip:=Vector3(sin(a)*len,.014*a*a+.003*cos(i*1.5),cos(a)*len-.021)
		if i>0:
			_vertex(s,Vector3(0.,-.004,-.021),.58)
			_vertex(s,prev,.72 if i%2==1 else .94)
			_vertex(s,tip,1.)
		prev=tip
	_vertex(s,Vector3(-.002,-.004,-.018),.75)
	_vertex(s,Vector3(.002,-.004,-.018),.82)
	_vertex(s,Vector3(.005,.001,-.059),.51)
	return s.commit()

func _place(eye:Vector3,drift:Vector3,early:bool)->void:
	var a:=rng.randf_range(0.,TAU)
	var span:=rng.randf_range(3.1,13.7)
	var spot:=eye+Vector3(cos(a)*span,0.,sin(a)*span)+drift*rng.randf_range(.18,1.02)
	var query:=PhysicsRayQueryParameters3D.create(spot+Vector3.UP*5.8,spot-Vector3.UP*7.,1,[player.get_rid()])
	var ground:=get_world_3d().direct_space_state.intersect_ray(query)
	if ground.is_empty() or ground.normal.y<.76 or ground.position.y>eye.y+.44:return
	var l:=Leaf.new()
	l.floor_y=ground.position.y+.018
	var high:=rng.randf_range(2.8,7.)
	if early:high*=rng.randf_range(.18,.92)
	l.pos=Vector3(spot.x,l.floor_y+high,spot.z)
	l.size=rng.randf_range(.69,1.46)
	l.twist=rng.randf_range(0.,TAU)
	l.phase=rng.randf_range(-PI,PI)
	l.tilt=1.
	l.ttl=rng.randf_range(8.,13.)
	l.tint=[Color(.84,.424,.036),Color(.74,.201,.024),Color(.94,.643,.114),Color(.5,.257,.031)][rng.randi_range(0,3)]
	leaves.append(l)

func _physics_process(dt:float)->void:
	var cam:=player.camera
	if world.weather!=1 or not world.visible or not cam.current or player.flying or (hub and not hub.zone_at(cam.global_position).is_empty()):
		if visible:
			visible=false
			leaves.clear()
			away=Vector3(0.,-100.,0.)
		return
	var eye:=cam.global_position
	if away.distance_squared_to(eye)>225.:
		leaves.clear()
		debt=17.
	if custom_aabb.size.x<1. or custom_aabb.get_center().distance_squared_to(eye)>400.:
		custom_aabb=AABB(eye-Vector3(60.,40.,60.),Vector3(120.,80.,120.))
	visible=true
	away=eye
	wind+=dt
	var gust:=.62+.32*sin(wind*.798)+.18*sin(wind*1.743)
	var drift:=player.velocity.limit_length(16.)
	debt+=dt*(2.1+maxf(0.,gust)*4.1+drift.length()*1.11)
	var early:=debt>4.
	while debt>=1.:
		debt-=1.
		if leaves.size()<N:_place(eye,drift,early)
	var rear:=player.global_position+player.global_basis.z*.56
	for i in range(leaves.size()-1,-1,-1):
		var l:=leaves[i]
		l.age+=dt
		if l.age>l.ttl or l.pos.distance_squared_to(eye)>1100.:
			leaves.remove_at(i)
			continue
		var oscillation:=sin(l.phase+l.age*4.9)
		var dist:=l.pos.distance_squared_to(rear)
		if player.riding and absf(player.bike_speed)>4. and dist<1.1 and not l.raised:
			l.raised=true
			l.velocity=Vector3(rng.randf_range(-1.,1.),2.2,0.)+drift*.24
			l.ttl=maxf(l.age+2.,l.ttl)
		if l.pos.y>l.floor_y or l.velocity.y>0.:
			var flow:=Vector3(.75*gust+oscillation*.38,-.787+oscillation*.211,.32*cos(wind+l.phase))
			l.velocity=l.velocity.lerp(flow,dt*2.42)
			l.pos+=l.velocity*dt
			l.pos.y=maxf(l.floor_y,l.pos.y)
			l.twist+=dt*(1.66+oscillation*1.3)
			l.tilt=.64+sin(5.1*l.age+l.phase)*.92
			if (i+Engine.get_physics_frames())%12==0:
				var hit:=player._ride_ray(l.pos+Vector3.UP*.18,l.pos-Vector3.UP*8.)
				if not hit.is_empty():l.floor_y=hit.position.y+.019
		else:l.tilt=move_toward(l.tilt,0.,8.*dt)
	for i in leaves.size():
		var l:=leaves[i]
		var scale_leaf:=l.size*minf(1.,minf(l.age*5.,(l.ttl-l.age)*1.74))*smoothstep(.31,1.1,l.pos.distance_to(eye))
		var rot:=Basis.from_euler(Vector3(l.tilt,l.twist,.53*l.tilt))
		multimesh.set_instance_transform(i,Transform3D(rot.scaled(Vector3.ONE*maxf(.001,scale_leaf)),l.pos))
		multimesh.set_instance_color(i,l.tint)
	multimesh.visible_instance_count=leaves.size()

