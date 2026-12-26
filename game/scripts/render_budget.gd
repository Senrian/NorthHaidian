extends RefCounted
## Measure live frame cost and the geometry contribution of each render group.
## All switches are diagnostic, and apply only to --shots --render-budget.
var m
var root:Viewport
var viewport:RID
var w
var eyes:=[]
var sample_count:=12
var detailed:=true
var base:Array=[]
func _group(nodes:Array,name:String)->void:
	var prev:=[]
	for node in nodes:
		prev.append([node.visible,node.process_mode])
		node.process_mode=Node.PROCESS_MODE_DISABLED
		node.visible=false
	await _sample(name)
	for j in nodes.size():
		nodes[j].visible=prev[j][0]
		nodes[j].process_mode=prev[j][1]

func _sample(key:String)->void:
	await m._wait_frames(4)
	var gpu:=PackedFloat32Array()
	var cpu:=PackedFloat32Array()
	var wall:=PackedFloat32Array()
	var prev:=Time.get_ticks_usec()
	for i in sample_count:
		await m.get_tree().process_frame
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport))
		var now:=Time.get_ticks_usec()
		wall.append((now-prev)*.001)
		prev=now
	gpu.sort()
	cpu.sort()
	wall.sort()
	var c:=[RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)*.001,wall[sample_count/2],gpu[sample_count/2],cpu[sample_count/2]]
	if key=="base":base=c.duplicate()
	print("[Budget] %-14s %5d draws %5dk  %.2fms gpu %.2fms cpu %.2fms  delta %+5d draws %+5dk   %.2fms"%[key,c[0],int(c[1]),c[2],c[3],c[4],base[0]-c[0],int(base[1]-c[1]),base[3]-c[3]])

func _gather(root_node,profile:Dictionary)->void:
	for child in root_node.get_children():
		if child is MultiMeshInstance3D:
			var mm:MultiMesh=child.multimesh
			if not mm or not mm.mesh:continue
			var mesh:Mesh=mm.mesh
			var total:=0
			for j in mesh.get_surface_count():
				var a:Material=mesh.surface_get_material(j)
				var name_:=str(a.resource_name) if a else "?"
				if name_.is_empty():name_=child.get_parent().name
				var key:=str(name_)+" / "+str(int(child.visibility_range_begin))+"-"+str(int(child.visibility_range_end))
				if mesh is ArrayMesh:total=mm.instance_count*maxi(mesh.surface_get_array_index_len(j),mesh.surface_get_array_len(j))/3
				var entry:Array=profile.get(key,[0,0,0])
				entry[0]+=1
				entry[1]+=total
				entry[2]+=mm.instance_count
				profile[key]=entry
		elif child.get_child_count()>0:_gather(child,profile)
func run(game)->void:
	m=game
	root=m.get_viewport()
	viewport=root.get_viewport_rid()
	w=game.world
	game.hud.set_clean_mode(true)
	game.player.frozen=true
	var args:=OS.get_cmdline_user_args()
	detailed=not "--brief" in args
	if "--timing" in args:sample_count=52
	if "--groups" in args:sample_count=5
	RenderingServer.viewport_set_measure_render_time(viewport,true)
	await m._wait_frames(4)
	print("[Budget] nodes ",m.get_tree().get_node_count()," root ",w.get_children().map(func(x):return str(x.name)).slice(0,44))
	var profile:={}
	_gather(w,profile)
	var keys:=profile.keys()
	keys.sort_custom(func(a,b):return profile[a][1]>profile[b][1])
	for k in keys.slice(0,26):print("[Meshes] ",k," ",profile[k])
	var groups:={}
	var buckets:Dictionary={}
	for child in w.props_root.find_children("*","MeshInstance3D",true,false):
		var elem:Mesh=child.mesh
		if not elem:continue
		var size:float=child.get_aabb().size.length()
		var code:="other"
		if child.visibility_range_end>0.:code="bounded"
		elif size<6.:code="tiny"
		elif size<20.:code="small"
		elif size<300.:code="medium"
		else:code="huge"
		var list:Array=buckets.get(code,[0,0,[]])
		list[0]+=1
		list[1]+=elem.get_surface_count()
		if list[2].size()<6:list[2].append(str(child.name))
		buckets[code]=list
	for cat in buckets:print("[Props] ",cat," ",buckets[cat])
	for layer in ["Buildings","Water","Props","NorthernTerrain","SouthernMeadow","Habitat","Life","BaiwangTrailEdges","YuLakeEdge","Verge","ValleyLight"]:
		var a=w.get_node_or_null(layer)
		if not a:a=m.life.get_node_or_null(layer)
		if a:groups[layer]=[a]
	var veg:={"Trees":[],"Distant":[],"Understory":[]}
	for child in w.trees_root.get_children():
		if child is MultiMeshInstance3D and child.visibility_range_end==900.:veg.Distant.append(child)
		elif child is MultiMeshInstance3D and child.visibility_range_end in [133.,108.]:veg.Trees.append(child)
		else:veg.Understory.append(child)
	groups.merge(veg)
	for item in preload("res://scripts/field_test.gd").V:
		if not item[0] in m._shot_only:continue
		var origin:=preload("res://scripts/field_test.gd").O
		m.player.place_free(origin+item[1],origin+item[2],item[3])
		print("[View] ",item[0])
		await m._wait_frames(25)
		await _sample("base")
		if not detailed:continue
		for label in groups:
			if groups[label].is_empty() or label=="ValleyLight":continue
			await _group(groups[label],label)
		w.sun.shadow_enabled=false
		await _sample("shadows")
		w.sun.shadow_enabled=true
		var fog:bool=w.env.volumetric_fog_enabled
		w.env.volumetric_fog_enabled=false
		await _sample("volumetric")
		w.env.volumetric_fog_enabled=fog
		if "--effects" in args:
			for property in ["glow_enabled","ssao_enabled","ssr_enabled"]:
				var old:bool=w.env.get(property)
				w.env.set(property,false)
				await _sample(property)
				w.env.set(property,old)
		await _sample("repeat")
	print("[Budget] done")
