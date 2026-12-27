extends SceneTree
func _initialize():
	var b:=load("res://assets/crown/boughs.res")
	for k in b.get_meta_list():
		var a=b.get_meta(k)
		if not a is Array:continue
		var m=a[0][0]
		var sf:=[]
		for i in m.get_surface_count():sf.append(m.surface_get_name(i))
		print(k," ",a.size()," ",m.get_aabb()," ",sf)
	quit()
