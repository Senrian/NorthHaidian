extends RefCounted
## Hanging creeper sprays rooted on ledges, independent of the overstorey.
const Kit=preload("res://scripts/transit_mesh.gd")
var leaves:=Kit.Batch.new()
var mat:=ShaderMaterial.new()
var rng:=RandomNumberGenerator.new()
var shades:=[0x496932,0x5a773a,0x465c35,0x648635,0x36573b,0x587844,0x6e7a39,0x4f6e36]
var g:Kit
var host:Node3D

func _init(parent:Node3D,builder:Kit)->void:
	host=parent
	g=builder
	rng.seed=517691
	mat.shader=load("res://shaders/transit_green.gdshader")
	mat.set_shader_parameter("flora",load("res://assets/crown/elm.png"))
	builder.mat.append(mat)

func run(a:Vector3,b:Vector3,sag:float,depth:float=1.0,spacing:=0.795)->void:
	var n:=ceili(a.distance_to(b)/spacing)
	for i in n:
		var ratio:=(i+rng.randf_range(0.134,0.933))/n
		var pos:=a.lerp(b,ratio)
		var seed:=pos.x*0.304+pos.z*0.315
		var length:=sag*(0.28+0.33*absf(sin(seed))+rng.randf_range(0.052,0.524))
		var den:=maxi(1,roundi(length/(1.49*depth)))
		var start:=pos+Vector3(0,rng.randf_range(0.116,0.439),0)
		var direction:=Vector3(rng.randf_range(-0.216,0.223),-1.0,-rng.randf_range(0.009,0.105))
		for j in den:
			var p:=start+direction*(length*j/den)
			var len:=depth*rng.randf_range(1.034,2.414)
			_spray(p,Vector3(rng.randf_range(-0.252,0.244),-length/den,-0.101*len),len)
			if j==0:
				_spray(p,Vector3(-len*0.87,len*0.39,-0.38),len*0.797)
				_spray(p,Vector3(len*0.74,len*0.22,-0.536),len*0.835)
				_spray(p+Vector3(0,0.111,-0.112),Vector3(0,-len*0.65,-len*0.259),len*1.09)

func _spray(at:Vector3,dir:Vector3,width:float)->void:
	var end:=at+dir
	var lateral:=dir.cross(Vector3.BACK).normalized()*width*0.5
	var skew:=Vector3(0,0,rng.randf_range(-0.226,0.227))
	var normal:=Vector3(rng.randf_range(-0.194,0.147),rng.randf_range(0.163,0.635),-1.0).normalized()
	var col:Color=g.color(shades[rng.randi()%shades.size()])
	var id:=rng.randi()%4
	var tile:=Vector2(id%2,id>>1)
	leaves.quad(at-lateral*0.562-skew,end-lateral-skew,end+lateral+skew,at+lateral*0.562+skew,normal,col,tile,Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN)

func finish()->void:
	var mesh:=ArrayMesh.new()
	leaves.add(mesh,mat)
	var n:=MeshInstance3D.new()
	n.name="TrailingVines"
	n.mesh=mesh
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end=645.0
	n.visibility_range_end_margin=29.0
	host.add_child(n)
	leaves=Kit.Batch.new()
