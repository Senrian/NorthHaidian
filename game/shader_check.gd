extends SceneTree
func _initialize()->void:
	var count:=0
	for item in DirAccess.get_files_at("res://shaders"):
		if not item.ends_with(".gdshader"):continue
		var shader:Shader=load("res://shaders/"+item)
		var params:=shader.get_shader_uniform_list()
		if params.is_empty():print("Check ",item," No uniforms")
		count+=1
	print("[Shaders] ",count," checked")
	quit()
