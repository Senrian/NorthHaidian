extends RefCounted
## Move the two rows off the axial pedestrian routes. The cached street
## furniture also contains benches and signs, so remove only parked frames.
const People=preload("res://scripts/pedestrians.gd")
const OLD:=[
	["HdFurniture",Rect2(-598.43,42.99,7.26,2.02)],
	["StreetProps",Rect2(-211.13,-27.22,1.06,6.24)]
]
const BAYS:=[Vector3(-594.5,.052,49.63),Vector3(-211.92,.054,-22.37)]

static func install(w:CampusWorld)->void:
	var wheel:=People._wheel(w.mats.d)
	var templates:Array[MeshInstance3D]=[]
	var kits:Array=[]
	for i in 2:
		var frame:=MeshInstance3D.new()
		templates.append(frame)
		kits.append(People._bicycle(frame,w.mats.d,wheel,i))
	for i in OLD.size():
		var source:=w.props_root.get_node_or_null(OLD[i][0]) as MeshInstance3D
		if not source:continue
		var removed:=_trim(source,OLD[i][1])
		if removed>0:_rack(w,i,templates,kits)
		print("[Plaza] ",source.name," old bicycle faces ",removed)
	for temp in templates:temp.free()

static func _trim(source:MeshInstance3D,bounds:Rect2)->int:
	var original:=source.mesh
	var next:=ArrayMesh.new()
	var removed:=0
	for i in original.get_surface_count():
		var a:=original.surface_get_arrays(i)
		var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var indices:=PackedInt32Array()
		if a[Mesh.ARRAY_INDEX]!=null:indices=a[Mesh.ARRAY_INDEX]
		if indices.is_empty():
			indices.resize(vertices.size())
			for j in vertices.size():indices[j]=j
		var kept:=PackedInt32Array()
		for j in range(0,indices.size(),3):
			var p:=vertices[indices[j]]
			if p.y<=1.143 and bounds.has_point(Vector2(p.x,p.z)):
				removed+=1
			else:
				kept.append(indices[j])
				kept.append(indices[j+1])
				kept.append(indices[j+2])
		if kept.is_empty():continue
		a[Mesh.ARRAY_INDEX]=kept
		next.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		next.surface_set_material(next.get_surface_count()-1,original.surface_get_material(i))
	if removed:source.mesh=next
	return removed

static func _rack(w:CampusWorld,slot:int,templates:Array[MeshInstance3D],kits:Array)->void:
	var rack:=Node3D.new()
	rack.name="PalaceCycles"+str(slot)
	w.props_root.add_child(rack)
	rack.position=BAYS[slot]
	var batches:Dictionary={}
	var paints:Dictionary={}
	var line:=Geo.new(w.mats.d)
	var length:=5.38
	for side:float in [-1.,1.]:
		line.box("line_white",Vector3(length,.003,.048),Vector3(.0,.008,side*1.109))
		line.box("line_white",Vector3(.048,.003,2.196),Vector3(side*length*.5,.008,.0))
	var offsets:=[-2.246,-1.478,-.691,.782,1.485,2.251]
	for i in offsets.size():
		var style:=1 if i in [0,2,3,5] else 0
		var kit:Dictionary=kits[style]
		var theta:=float(i)*1.71
		var yaw:float=PI+.074*sin(theta) if slot==0 else .123*cos(theta)
		var xf:=Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,.048),Vector3(offsets[i],.0,.102*sin(theta)))
		kit.crank.rotation.x=theta
		for side in 2:
			var sign_:float=side*2.-1.
			kit.pedals[side].position=Vector3(sign_*.107,.318-sign_*.157*sin(theta),sign_*.157*cos(theta))
		for part:MeshInstance3D in templates[style].get_children():
			if not batches.has(part.mesh):
				batches[part.mesh]=[]
				paints[part.mesh]=part.material_override
			batches[part.mesh].append(xf*part.transform)
		var foot:=xf*Vector3(-.123,.0,-.123)
		line.cyl_between("black_iron",foot,xf*Vector3(-.042,.28,-.042),.009,6)
	for mesh in batches:
		var lot:=MultiMesh.new()
		lot.mesh=mesh
		lot.transform_format=MultiMesh.TRANSFORM_3D
		lot.instance_count=batches[mesh].size()
		for j in lot.instance_count:lot.set_instance_transform(j,batches[mesh][j])
		var group:=MultiMeshInstance3D.new()
		group.multimesh=lot
		group.material_override=paints[mesh]
		group.visibility_range_end=76.
		rack.add_child(group)
	line.commit(rack,"CycleParking",false).visibility_range_end=77.
	w._add_box_collider(BAYS[slot]+Vector3.UP*.51,Vector3(4.96,1.02,1.53))

static func offer(h)->void:
	for j in BAYS.size():
		var direction:=Vector3.FORWARD if j==0 else Vector3.BACK
		h.action("rental_"+str(j),BAYS[j]+Vector3.UP*.91+direction*.858,2.37,"在停车区骑上电动车",_mount.bind(h))

static func _mount(h)->String:
	if not h.player.riding:h.player.toggle_bike()
	return "W 加速    ·    空格刹车    ·    C 换视角    ·    Ctrl + E 下车"
