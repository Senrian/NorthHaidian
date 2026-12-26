extends SceneTree
# Offline tool to keep the verge plantings clear of all built surfaces.
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var scene:=load("res://assets/streets.scn") as PackedScene
	var w:Node=scene.instantiate()
	root.add_child(w)
	var out:=FileAccess.open(ProjectSettings.globalize_path("res://../cover.raw"),FileAccess.WRITE)
	var count:=0
	for node in w.find_children("*","MeshInstance3D",true,false):
		if not node.mesh is ArrayMesh:continue
		var bounds:AABB=node.global_transform*node.get_aabb()
		if bounds.position.z> -2618. or bounds.size.x*bounds.size.z<.24:continue
		var m:ArrayMesh=node.mesh
		var xf:Transform3D=node.global_transform
		var batch:=PackedVector2Array()
		for i in m.get_surface_count():
			var mat:=m.surface_get_material(i)
			if mat and mat.resource_name in ["grass","field","island_grass","garden_hill","mountain_far","mountain_near"]:continue
			var t:=m.surface_get_arrays(i)
			var verts:PackedVector3Array=t[Mesh.ARRAY_VERTEX]
			var ix:PackedInt32Array
			if t[Mesh.ARRAY_INDEX]!=null:ix=t[Mesh.ARRAY_INDEX]
			var indexed:=not ix.is_empty()
			var n:=ix.size() if indexed else verts.size()
			for j in range(0,n-2,3):
				var a:=xf*verts[ix[j] if indexed else j]
				if a.z> -2600.:continue
				var b:=xf*verts[ix[j+1] if indexed else j+1]
				var c:=xf*verts[ix[j+2] if indexed else j+2]
				if absf((b-a).cross(c-a).y)<.46:continue
				batch.append(Vector2(a.x,a.z))
				batch.append(Vector2(b.x,b.z))
				batch.append(Vector2(c.x,c.z))
		if not batch.is_empty():
			out.store_buffer(batch.to_byte_array())
			count+=batch.size()/3
	print("[Coverage] ",count," ground triangles")
	out.close()
	quit()
