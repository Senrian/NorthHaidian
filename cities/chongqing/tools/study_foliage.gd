extends SceneTree
func _init():
	for stem in ["detail/grass_medium_02","habitat_plants/shrub_02","habitat_plants/periwinkle_plant"]:
		var model:Node3D=load("res://assets/"+stem+".glb").instantiate()
		var parts:=model.find_children("*","MeshInstance3D",true,false)
		if model is MeshInstance3D:parts.append(model)
		parts.sort_custom(func(a,b):return a.mesh.surface_get_array_index_len(0)<b.mesh.surface_get_array_index_len(0))
		for j in mini(2,parts.size()):
			var mesh=parts[j].mesh
			print(stem,"  ",parts.size(),"  ",mesh.surface_get_array_index_len(0)/3,"  ",mesh.get_aabb()," surfaces ",mesh.get_surface_count())
		model.free()
	quit()
