extends RefCounted
## Apply to an instance, never to the v1.2 asset bundle. The same code runs
## after a fresh bake. Select by name, position and shape rather than node IDs.
const FOUNTAINS:=[Vector2(-296,-48.5),Vector2(-338,-54),Vector2(-492,-48.5)]
const ORNAMENTALS:=[Vector2(-784,136),Vector2(-802,131.6),Vector2(-783.2,118),Vector2(-458,97),Vector2(-478,88),Vector2(-469,100.5),Vector2(-460,86),Vector2(-476,99),Vector2(-468,81)]
const OLD_STONE:=[Vector2(-470.5,-119.2),Vector2(-784,133),Vector2(-800,132),Vector2(-783.5,121),Vector2(-801,117),Vector2(-470.2,81.4),Vector2(-614,60),Vector2(-612.5,9.5),Vector2(-540.8,-7.6),Vector2(-541.8,-13.6),Vector2(-536.4,-5.4)]
const WESTERN:=[Rect2(-311.5,-90.5,31,54.5),Rect2(-355.8,-90.5,35.6,53.6),Rect2(-384,-74,16,18),Rect2(-506,-74,28,34)]
const REPLACED:=[
	"Zhihuihai","Plaque_智慧海","QingyanFangStoneBoat","ParkPeople","SummerPalaceLions","HanxuHall","Plaque_涵虚堂",
	"Hanjingtang","KunmingBoards","Huanghuazhen","HuanghuazhenSigns",
	"SeventeenArchBridge","Shizilin","MooredBoats","FuhaiStructures","FuhaiLotus","LongCorridor","PaiyunHallAndHill","FoxiangGe",
	"Plaque_排云殿","Plaque_佛香阁","Plaque_仁寿殿","Plaque_铜牛","Dashuifa",
	"Haiyantang","Plaque_海晏堂","Fangwaiguan","Plaque_方外观","Xieqiqu","Plaque_谐奇趣"]
const A:=Vector2(-779,135)
const B:=Vector2(-686,168)

static func clear(w:CampusWorld)->void:
	var start:=Time.get_ticks_usec()
	var counts:={}
	for id in REPLACED:
		var node:=w.props_root.get_node_or_null(id)
		if node:node.free()
		elif id!="ParkPeople":push_warning("Missing prior garden geometry "+id)
	for id in ["BronzeOx","YmyEastGate","SummerPalaceEastGate"]:
		var original:=w.buildings_root.get_node_or_null(id)
		if original:original.free()
		else:push_warning("Missing prior garden structure "+id)
	var props:=w.props_root.get_node_or_null("YmyGateProps") as MeshInstance3D
	if props:_keep_foregate(props,true)
	var hall:=w.props_root.get_node_or_null("RenshouHall") as MeshInstance3D
	if hall:_keep_foregate(hall)
	for item in w.props_root.get_children():
		if not item is Label3D:continue
		var pos:=Vector2(item.position.x,item.position.z)
		if (pos.distance_squared_to(Vector2(-430.3,-40.75))<.006
		or pos.distance_squared_to(Vector2(-421.4,-40.22))<.006
		or pos.distance_squared_to(Vector2(-691.,159.83))<.012
		or pos.distance_squared_to(Vector2(-661.17,148.))<.012
		or pos.distance_squared_to(Vector2(-470.5,-119.))<.012):
			item.free()
	for node:Node in w.colliders_root.get_children():
		if not node is StaticBody3D or not node.get_child_count() or not node.get_child(0) is CollisionShape3D:continue
		var p:Vector3=node.position
		if p.x> -270. or p.x< -905. or p.z< -163. or p.z>182.:continue
		var key:=_region(p,node.get_child(0).shape)
		if key.is_empty():continue
		counts[key]=int(counts.get(key,0))+1
		node.free()
	var boards:=Geo.new(w.mats.d)
	YmyPark._info_board(w,boards,-675.,158.6,PI*.5,"昆明湖","从东堤向西北看，近处是南湖岛，远处万寿山下的长廊沿着曲折的岸线向两侧延伸。往北沿岸可到画舫码头。")
	YmyPark._info_board(w,boards,-661.,148.,-PI*.5,"十七孔桥","桥身从东堤伸向南湖岛，正中间的桥洞最高。沿桥面缓坡登上桥顶，看看两侧望柱上姿态各异的石狮。")
	boards.commit(w.props_root,"LakeGuides",true)
	preload("res://scripts/cycle_stands.gd").install(w)
	var planting:=w.props_root.get_node_or_null("BotanicalDetails")
	if planting:counts["stones"]=_rocks(planting)
	counts["trees"]=_gaps(w.trees_root)
	var ground:=w.get_node("GroundSurfaces") as MeshInstance3D
	counts["basins"]=_dry(ground,w.mats.water_material)
	w.map_data.waters=w.map_data.waters.filter(func(q):return q.c not in FOUNTAINS)
	print("[Palaces] removed ",counts," in ",snappedf((Time.get_ticks_usec()-start)*.001,.1)," ms")

static func _region(p:Vector3,shape:Shape3D)->String:
	var q:=Vector2(p.x,p.z)
	if Rect2(-492.1,-162.1,60.2,37.2).has_point(q) and p.y>.3:return "hanjing"
	if shape is BoxShape3D:
		if p.distance_squared_to(Vector3(-691.,1.2,160.))<.01 or p.distance_squared_to(Vector3(-661.,1.2,148.))<.01:return "boards"
		if absf(p.y-.8)<.01 and absf(shape.size.y-1.6)<.01 and Rect2(-446.74,-83.74,41.48,41.48).has_point(q):return "maze"
		if p.distance_squared_to(Vector3(-430.3,1.2,-40.9))<.01 or p.distance_squared_to(Vector3(-421.4,1.2,-40.4))<.01:return "maze"
	if shape is CylinderShape3D and absf(p.y-1.7)<.01 and q.distance_squared_to(Vector2(-426,-63))<4.45 and absf(shape.radius-.21)<.01:return "maze"
	for i in WESTERN.size():
		if WESTERN[i].has_point(q):return "ruins"+str(i)
	if shape is BoxShape3D:
		if p.distance_squared_to(Vector3(-672.2483,1.5,120.5553))<.02:return "dock"
		if absf(p.x+468.)<5.93 and absf(p.z-34.01)<.52 and absf(p.y-1.5)<.01:return "dock"
		if absf(absf(p.x+468.)-5.8)<.06 and absf(p.z-35.5)<.04:return "old_pier"
	if p.x> -641.:return ""
	if p.distance_squared_to(Vector3(-674,1.4,152))<.01:return "bronze"
	for point:Vector3 in [Vector3(-792,24.5,-30),Vector3(-794,.5,124),Vector3(-794,6.3,124),Vector3(-890,2,81.5),Vector3(-888,5.6,83.6),Vector3(-892.9777,1.5,83.3357)]:
		if p.distance_squared_to(point)<.01:return "pavilions"
	for point:Vector3 in [Vector3(-792,1.1,28),Vector3(-792,7,29),Vector3(-792,21.3,2),Vector3(-792,35.5,2)]:
		if p.distance_squared_to(point)<.001:return "halls"
	if not shape is BoxShape3D:return ""
	var size:Vector3=shape.size
	if absf(size.x-3.6)<.01 and absf(size.y-.24)<.01 and absf(p.y-.11)<.02 and p.x> -886. and p.x< -703. and p.z>=40. and p.z<72.:
		return "corridor"
	var dir:=(B-A).normalized()
	var along:=(q-A).dot(dir)
	var side:=absf((q-A).dot(dir.orthogonal()))
	if along> -2. and along<A.distance_to(B)+2. and side<1.85:
		if absf(size.x-3.9)<.01 and size.y<.3:return "deck"
		if absf(size.x-.24)<.01 and absf(size.y-1.)<.01:return "rails"
	return ""

static func _gaps(root:Node)->int:
	# Keep detailed and distant foliage in sync. Explicitly preserve the
	# colour attached to each instance when compacting an occupied cell.
	var total:=0
	for item in root.get_children():
		if not item is MultiMeshInstance3D or item.visibility_range_end not in [133.,900.]:continue
		var mm:MultiMesh=item.multimesh
		var box:=mm.get_aabb()
		if box.has_volume() and (box.position.x> -451. or box.end.x< -812. or box.position.z>145. or box.end.z<73.):continue
		var n:=0
		for i in mm.instance_count:
			var xf:=mm.get_instance_transform(i)
			var q:=Vector2(xf.origin.x,xf.origin.z)
			var removed:=false
			for pos:Vector2 in ORNAMENTALS:
				if q.distance_squared_to(pos)<.91:
					removed=true
					break
			if removed:
				total+=1
				continue
			if n!=i:
				mm.set_instance_transform(n,xf)
				if mm.use_colors:mm.set_instance_color(n,mm.get_instance_color(i))
				if mm.use_custom_data:mm.set_instance_custom_data(n,mm.get_instance_custom_data(i))
			n+=1
		if n<mm.instance_count:mm.visible_instance_count=n
	return total

static func _rocks(root:Node)->int:
	var n:=0
	for item in root.get_children():
		if not item is MultiMeshInstance3D or item.visibility_range_end!=235.:continue
		var mm:MultiMesh=item.multimesh
		var box:=mm.get_aabb()
		if box.has_volume() and (box.position.x> -260. or box.end.x< -809. or box.position.z>139. or box.end.z< -122.):continue
		var offset:=mm.mesh.get_aabb().get_center()
		offset.y=0.
		var kept:=0
		for i in mm.instance_count:
			var xf:=mm.get_instance_transform(i)
			var point:=xf*offset
			var q:=Vector2(point.x,point.z)
			var remove:=Rect2(-548.,-21.,15.,18.).has_point(q)
			for site:Vector2 in OLD_STONE:
				if q.distance_squared_to(site)<.55*.55:remove=true
			for area:Rect2 in WESTERN:
				if area.has_point(q):remove=true
			if remove:
				n+=1
				continue
			if kept!=i:mm.set_instance_transform(kept,xf)
			kept+=1
		if kept<mm.instance_count:mm.visible_instance_count=kept
	return n

static func _dry(ground:MeshInstance3D,water:ShaderMaterial)->int:
	var mesh:=ground.mesh as ArrayMesh
	var count:=0
	for id in range(mesh.get_surface_count()-1,-1,-1):
		if mesh.surface_get_material(id)!=water:continue
		var a:=mesh.surface_get_arrays(id)
		var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		if a[Mesh.ARRAY_INDEX]==null:continue
		var index:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		if index.is_empty():continue
		var next:=PackedInt32Array()
		for i in range(0,index.size(),3):
			var p:=vertices[index[i]]
			if p.z< -39. and p.z> -64. and p.y>.35 and p.y<.53 and (absf(p.x+296.)<10. or absf(p.x+338.)<15. or absf(p.x+492.)<9.):
				count+=1
				continue
			next.append(index[i])
			next.append(index[i+1])
			next.append(index[i+2])
		if next.size()==index.size():continue
		a[Mesh.ARRAY_INDEX]=next
		mesh.surface_remove(id)
		if not next.is_empty():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			mesh.surface_set_material(mesh.get_surface_count()-1,water)
	return count

static func _keep_foregate(item:MeshInstance3D,gate_lions:=false)->void:
	# The baked Hall of Benevolence is part of the second gate mesh, but is
	# mistakenly superimposed on the Hall of Dispelling Clouds 160 m west.
	var src:=item.mesh as ArrayMesh
	var dest:=ArrayMesh.new()
	for id in src.get_surface_count():
		var a:=src.surface_get_arrays(id)
		var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var indices:=PackedInt32Array()
		if a[Mesh.ARRAY_INDEX]!=null:indices=a[Mesh.ARRAY_INDEX]
		if indices.is_empty():
			indices.resize(verts.size())
			for j in indices.size():indices[j]=j
		var remain:=PackedInt32Array()
		for j in range(0,indices.size(),3):
			var p:=verts[indices[j]]
			if gate_lions:
				if absf(p.z+30.)<9.8 and absf(p.x+217.)<2.5:continue
			elif p.x< -705.:continue
			remain.append(indices[j])
			remain.append(indices[j+1])
			remain.append(indices[j+2])
		if remain.is_empty():continue
		a[Mesh.ARRAY_INDEX]=remain
		dest.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		dest.surface_set_material(dest.get_surface_count()-1,src.surface_get_material(id))
	item.mesh=dest
