extends RefCounted
## Batch survey objects by species and neighbourhood. Heights and widths in metres.
const ASSETS:=["flower_gazania","flower_heliophila","fern_02","grass_medium_02","painted_wooden_bench","planter_pot_clay","rock_moss_set_01"]
const LIMITS:=[68.,59.,68.,33.,134.,87.,235.]
var forms:Array=[]
var batches:Dictionary={}
var rng:=RandomNumberGenerator.new()
func _init()->void:
	rng.seed=357504
	for name in ASSETS:
		var scene:PackedScene=load("res://assets/detail/"+name+".glb")
		if not scene:push_error("Missing prop "+name)
		var src:=scene.instantiate()
		var nodes:=src.find_children("*","MeshInstance3D",true,false)
		if src is MeshInstance3D:nodes.append(src)
		var variants:Array=[]
		for n in nodes:
			var mesh:Mesh=n.mesh
			if mesh:
				var box:=mesh.get_aabb()
				var width:=maxf(box.size.x,box.size.z)
				var offset:=box.get_center()
				offset.y=box.position.y if name!="rock_moss_set_01" else 0.
				var model:=[mesh,width,offset]
				variants.append(model)
		print("[Planting] ",name," ",variants.size())
		forms.append(variants)
		src.free()

func place(kind:int,p:Vector3,width:float,angle:float=-90.,height:float=1.)->void:
	var n:=rng.randi_range(0,forms[kind].size()-1)
	if angle< -10.:angle=rng.randf_range(-PI,PI)
	var model:Array=forms[kind][n]
	var s:float=width/model[1]
	var basis:=Basis(Vector3.UP,angle).scaled(Vector3(s,s*height,s))
	var key:=Vector4i(kind,n,floori(p.x/57.),floori(p.z/57.))
	if not batches.has(key):batches[key]=[]
	batches[key].append(Transform3D(basis,p-basis*model[2]))

func scatter(x:float,z:float,wx:float,wz:float,count:int,y:float,scale:float=1.)->void:
	for i in count:
		var p:=Vector3(x+rng.randf_range(-wx,wx),y,z+rng.randf_range(-wz,wz))
		var kind:int=[0,1,2,3,2,3,3][rng.randi_range(0,6)]
		place(kind,p,rng.randf_range(.49,.94)*scale if kind!=3 else rng.randf_range(.21,.36)*scale)

func pot(x:float,z:float,base:float=.08,scale:float=1.)->void:
	place(5,Vector3(x,base,z),.81*scale)
	for i in 5:
		var a:=i*2.4
		var p:=Vector3(x+cos(a)*.16*scale,base+.617*scale,z+sin(a)*.16*scale)
		place(2 if i%2 else 0,p,.75*scale)

func finish(w:CampusWorld)->void:
	for side in [-1.,1.]:
		pot(side*3.44,84.45,.025,1.02)
		pot(side*7.72,84.45,.025,1.16)
		scatter(side*6.6,96.,.9,11.8,172,.017,.88)
		for z in [89.,96.,103.]:
			place(4,Vector3(side*9.,.035,z),1.51,-PI*.5*side,.78)
		for z in [-798.5,-820.]:
			for x in [-748.,-677.,-577.,-505.]:scatter(x,z+side*1.44,9.,.57,62,.65)
	for i in 36:
		var a:=i*TAU/36.
		var p:=Vector3(3.51*cos(a),.07,12.+3.51*sin(a))
		place(i%2,p,.77)
	for x in [-354.,-360.]:
		for z in [-889.,-957.]:pot(x,z)
	for z in [-953.,-936.5,-920.,-903.5,-887.]:
		scatter(-365.3,z,.56,5.,27,.67,1.65)
	for i in 450:
		var a:=TAU*i/450.
		var dir:=Vector2(cos(a),sin(a))
		var p:=NorthArc.LAKE+dir*(Vector2(242,148)+Vector2.ONE*6.3)
		if absf(p.x+1465.)<6 or absf(p.y+1440.)<4:continue
		scatter(p.x,p.y,.46,.51,4,.043,1.14)
		var q:=NorthArc.LAKE+dir*(Vector2(242,148)-Vector2.ONE*rng.randf_range(.3,1.29))
		if i%6 not in [1,2]:
			place(6,Vector3(q.x,.011,q.y),rng.randf_range(.51,1.95),-90.,.69)
	for i in 52:
		var a:=i*2.4
		var p:=NorthArc.LAKE+Vector2(cos(a),sin(a))*Vector2(37,20)
		place(6,Vector3(p.x,.16,p.y),4.1,-90.,.57)
	for x in [-1420.2,-1414.74]:
		for i in 520:
			var z:=rng.randf_range(-1092.,-884.)
			place(3,Vector3(x+rng.randf_range(-.48,.48),.01,z),rng.randf_range(.28,.47))
	for i in 21:
		var z:=-374.+i*3.
		scatter(-437.4,z,.88,1.53,14,.032,.78)
	for i in 180:
		var a:=i*TAU/180.
		var p:=Vector2(-64.,262.)+Vector2(cos(a)*39.3,sin(a)*27.25)
		if i%6<4:place(6,Vector3(p.x,.075,p.y),rng.randf_range(.39,1.41),-90.,.51)
		scatter(p.x,p.y,.31,.25,3,.069,.86)
	var root:=Node3D.new()
	root.name="BotanicalDetails"
	w.props_root.add_child(root)
	for key in batches:
		var arr:Array=batches[key]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=forms[key.x][key.y][0]
		mm.instance_count=arr.size()
		for i in arr.size():mm.set_instance_transform(i,arr[i])
		var batch:=MultiMeshInstance3D.new()
		batch.multimesh=mm
		batch.visibility_range_end=LIMITS[key.x]
		batch.visibility_range_end_margin=3.
		if key.x<4:batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(batch)
	print("[Planting] batches ",batches.size())
