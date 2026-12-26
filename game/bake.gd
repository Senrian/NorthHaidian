extends SceneTree
## Bake the deterministic street scene once before exporting. Scripts remain editable.
func _initialize()->void:
	call_deferred("_build")

func _owned(root_node:Node,parent:Node)->void:
	for child in parent.get_children():
		child.owner=root_node
		_owned(root_node,child)

func _build()->void:
	if DisplayServer.get_name()=="headless":
		push_error("Use the desktop renderer to preserve MultiMesh transforms")
		quit(1)
		return
	var start:=Time.get_ticks_msec()
	var mats:=Mats.new()
	var w:=CampusWorld.new()
	w.name="Campus"
	root.add_child(w)
	w.build(mats)
	w.process_mode=Node.PROCESS_MODE_DISABLED
	var record:={}
	record["world_env"]=w.get_path_to(w.world_env)
	record["materials"]=mats.d
	record["map_data"]=w.map_data
	for k in ["vehicles","walkers"]:
		var tracks:Array=[]
		for track in w.get(k):
			var entry:Dictionary=track.duplicate()
			entry.node=w.get_path_to(track.node)
			tracks.append(entry)
		record[k]=tracks
	for k in ["lamp_lights","room_lights"]:
		var paths:Array=[]
		for light in w.get(k):paths.append(w.get_path_to(light))
		record[k]=paths
	w.set_meta("record",record)
	_owned(w,w)
	var packed:=PackedScene.new()
	var err:=packed.pack(w)
	print("[Bake] pack ",err," ",w.get_child_count()," roots, ",w.walkers.size()," walkers")
	if err==OK:
		err=ResourceSaver.save(packed,"res://assets/streets.scn",ResourceSaver.FLAG_COMPRESS)
	print("[Bake] scene ",err," / ",Time.get_ticks_msec()-start," ms")
	quit(err)
