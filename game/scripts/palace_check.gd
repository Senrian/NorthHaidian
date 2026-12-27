extends RefCounted
## Run only in capture mode. Exercises real terrain, automatic gates,
## dynamic overlays, the player's capsule and the map's public travel path.
const Stops=preload("res://scripts/palace_sites.gd")
const ORIGINAL:=[14,15,16,17,18,19,20,21,22,28,29,30]
var m
var p:PlayerController
var graphics:=false
var benchmark:=false
var comparison:=false
var photo_only:=false

func run(game)->void:
	m=game
	p=m.player
	var args:=OS.get_cmdline_user_args()
	graphics=DisplayServer.get_name()!="headless"
	benchmark="--garden-bench" in args
	comparison="--old-parks" in args
	photo_only="--photos" in args
	DirAccess.make_dir_recursive_absolute(m._shot_dir)
	m._input_ready=true
	m.hud.skip_intro()
	m.life.reset()
	p.set_physics_process(true)
	p.frozen=false
	p.use_test_drive=true
	p.test_drive=Vector2.ZERO
	p.guided=false
	if "--dawn" in args:m.daylight.go_preset(3)
	if "--sunset" in args:m.daylight.go_preset(1)
	if "--night" in args:m.daylight.go_preset(2)
	await m._wait_physics(8)
	print("[Garden] start ",args)
	if not benchmark and not comparison:
		var meshes:=preload("res://scripts/imperial_stone.gd").figures
		m._expect(meshes.size()==6,"carved stone and bronze detail meshes")
		for mesh in meshes:m._expect(mesh.get_surface_count()==1 and mesh.get_aabb().has_volume(),"carving geometry")
		m.preview_stop("garden",0)
		var book=m.hud.book
		book._filter(book.CATEGORIES.find("园林"))
		m._expect(book.filtered.size()==ORIGINAL.size()+Stops.STOPS.size(),"park directory size "+str(book.filtered))
		for word in ["圆明园","颐和园","万寿山","铜牛","远瀛观","彩画"]:
			book._query(word)
			m._expect(book.filtered.size()>0,"park query "+word)
		m._set_bigmap(false)
	var sites:=ORIGINAL.duplicate()
	if not comparison:
		for i in Stops.STOPS.size():sites.append(Stops.FIRST+i)
	if benchmark:sites=[28,15,22,29,30,16,39]
	for arg in args:
		if arg.begins_with("--parks="):
			sites.clear()
			for id in arg.trim_prefix("--parks=").split(","):sites.append(int(id))
	for id in sites:
		await _land(id)
	if not photo_only and not benchmark and not comparison:
		await _routes()
	if not comparison and ((not benchmark and not photo_only) or "--boarding" in args):
		await _cruise()
	if graphics and not benchmark and "--angles" in args:
		await _angles()
	if "--map-photo" in args:
		p.frozen=false
		m.hud.set_clean_mode(false)
		m.life.ui.show()
		m.preview_stop("garden",0)
		await m._wait_frames(6)
		await m._capture("palace_map")
		m._set_bigmap(false)
	print("[Garden] failures ",m.failures)

func _land(id:int)->void:
	var ground:Vector3=Landmarks.LIST[id].view if id<70 else Stops.landing(id-Stops.FIRST)
	p.frozen=false
	if id<70:m._focus_landmark(id,false,true)
	elif photo_only:Stops.arrive(m.life,id-Stops.FIRST)
	else:
		m.preview_stop("garden",id-Stops.FIRST)
		m._expect(m.hud.book.selected==id,"park preview "+str(id))
		m.hud.book.confirm()
		m._expect(not m.hud.bigmap_visible,"park confirm "+str(id))
		if m.hud.bigmap_visible:m._set_bigmap(false)
	await m._wait_physics(28)
	var diff:=p.position.distance_to(ground)
	print("[Landing] ",id," ",p.position," ",snappedf(diff,.01)," m ",p.is_on_floor()," action ",m.life.choose())
	if not comparison and not photo_only:m._expect(p.is_on_floor() and diff<.41,"park landing "+str(id))
	if not graphics:return
	m.hud.set_clean_mode(true)
	m.life.ui.hide()
	p.frozen=true
	p.camera.fov=53.
	if id in [30,22,15,21,29,144,149]:p.camera.fov=34.5
	if id==18:p.camera.fov=49.
	if id in [158,159]:p.camera.fov=67.
	if id in [143,142,147,148,151,152,154,155,156]:p.camera.fov=66.
	await m._wait_frames(26)
	if benchmark:await _sample(str(id))
	if "--garden-profile" in OS.get_cmdline_user_args():await _profile(id)
	await m._capture("park_"+str(id))
	p.frozen=false

func _profile(id:int)->void:
	var w=m.world
	var targets:=[m.life.get_node_or_null("Heritage"),w.trees_root,w.buildings_root,w.props_root,
		w.get_node_or_null("GroundSurfaces"),w.get_node_or_null("Grass"),w.get_node_or_null("Habitat"),w.sun]
	var district=m.life.get_node_or_null("Heritage")
	if district:targets.append_array(district.get_children())
	var base:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var calls:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var parts:={}
	for item in targets:
		if not item or not item.visible:continue
		if item==w.sun:item.shadow_enabled=false
		else:item.visible=false
		await m._wait_frames(6)
		var tris:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var draw:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		parts[item.name]=[roundi((base-tris)*.001),calls-draw]
		if item==w.sun:item.shadow_enabled=true
		else:item.visible=true
	print("[ParkLoad] ",id," base ",base/1000," / ",calls," ",parts)
	await m._wait_frames(6)

func _sample(id:String)->void:
	var ms:=PackedFloat64Array()
	var previous:=Time.get_ticks_usec()
	var total:=0.
	var draws:=0
	var triangles:=0
	for i in 108:
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		var dt:=.001*(now-previous)
		ms.append(dt)
		total+=dt
		previous=now
		draws+=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		triangles+=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	ms.sort()
	print("[GardenBench] %s fps=%.1f p50=%.2f p95=%.2f p99=%.2f max=%.2f draws=%d triK=%d VRAM=%d"%[id,108000./total,ms[54],ms[102],ms[106],ms[-1],draws/108,triangles/108000,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576])

func _walk(id:String,start:Vector3,end:Vector3,tolerance:=.62)->void:
	m.life.reset()
	p.test_drive=Vector2.ZERO
	p.frozen=false
	p.set_view(start,end+Vector3.UP*1.61)
	await m._wait_physics(25)
	var dst:=Vector2(end.x,end.z)
	var frames:=ceili(Vector2(start.x,start.z).distance_to(dst)*18.)+96
	var distance:=INF
	for k in frames:
		var diff:=dst-Vector2(p.position.x,p.position.z)
		distance=diff.length()
		if distance<.3:break
		p.yaw=atan2(-diff.x,-diff.y)
		p._apply_look()
		p.test_drive=Vector2(0.,1.)
		await m.get_tree().physics_frame
	p.test_drive=Vector2.ZERO
	await m._wait_physics(30)
	print("[Path] ",id," ",p.position," goal ",end)
	m._expect(p.is_on_floor() and p.position.distance_to(end)<tolerance,id+" blocked at "+str(p.position))

func _routes()->void:
	for i in 2:
		var spot:Vector3=preload("res://scripts/cycle_stands.gd").BAYS[i]
		var dir:=Vector3.FORWARD if i==0 else Vector3.BACK
		m.life.reset()
		p.frozen=false
		p.set_view(spot+dir*2.53+Vector3.UP*.069,spot+Vector3.UP*.896)
		await m._wait_physics(23)
		m._expect(p.is_on_floor() and m.life.choose()=="rental_"+str(i),"bike parking "+str(i))
		m.life._last_tick=-1
		m.life.interact()
		await m._wait_physics(12)
		m._expect(p.riding,"collect bike "+str(i))
		if p.riding:p.toggle_bike()
		await m._wait_physics(8)
		m._expect(not p.riding and p.is_on_floor(),"park bike "+str(i))
	await _walk("East gate",Vector3(-593,.11,40),Vector3(-615,0,40))
	await _walk("Garden gate",Vector3(-212,.09,-30),Vector3(-235,0,-30))
	var bridge=m.life.get_node("Heritage/SeventeenArches")
	var a:Vector3=bridge.to_global(Vector3(0,.12,102.3))
	var b:Vector3=bridge.to_global(Vector3(0,.49,-3.))
	await _walk("Crossing west",a,b)
	await _walk("Crossing east",b,a)
	await _walk("Boarding",Vector3(-897.5565,.1,79.0084),Vector3(-867.7183,1.58,107.2077))
	await _walk("Upper deck",Vector3(-880.862,1.66,97.0975),Vector3(-887.2185,5.05,91.0902))
	await _walk("Island steps",Vector3(-792.,.49,117.93),Vector3(-792.,1.104,123.2))
	await _walk("North gate",Vector3(-792.,26.08,-11.18),Vector3(-792.,25.982,-22.91))
	await _walk("Hall",Vector3(-792,.21,41.1),Vector3(-792,2.254,30.39))
	for s in [-1.,1.]:
		for j in 3:
			var rise:=7.90933
			var z:float=20.188-3.016*j
			var x1:=15.78 if j%2==0 else 2.01
			var x2:=15.78 if j%2!=0 else 2.01
			await _walk("Hill %d %d"%[s,j],Vector3(-792.+x1*s,2.334+rise*j,z),Vector3(-792.+x2*s,2.254+rise*(j+1),z))

func _cruise()->void:
	var c=m.life.cruise
	var h=m.life
	var entries:=["kunming_launch","fuhai_launch","fuhai_return"]
	for i in 3:
		var at:Vector3=c.FEET[i]
		var key:String=entries[i]
		h.reset()
		p.frozen=false
		p.set_view(at,c.MOORS[i]+Vector3.UP*1.62)
		await m._wait_physics(27)
		var choice:String=h.choose()
		print("[Board] ",i," at ",p.position," chose ",choice)
		m._expect(p.is_on_floor() and choice==key,"pier "+str(i)+" at "+str(p.position))
		if choice!=key:continue
		h._last_tick=-1
		h.interact()
		m._expect(h.seated and c.active==i,"boarding "+str(i))
		var checked:=false
		for j in 1450:
			if c.active<0:break
			c._process(.1)
			if not checked and c.elapsed>c.time*.29:
				checked=true
				m._expect(p.camera.global_position.is_finite() and p.camera.global_position.y>1.55,"deck camera "+str(i))
				if graphics:
					await m._wait_frames(12)
					await m._capture("sailing"+str(i))
		await m._wait_physics(20)
		m._expect(c.active<0 and not h.seated and not p.camera.top_level and p.is_on_floor() and p.position.distance_to(c.FEET[c.ARRIVALS[i]])<.46,"landing by boat "+str(i)+" at "+str(p.position))
		c._board(c.ARRIVALS[i])
		h.stand()
		m._expect(not h.seated and c.active<0 and not p.frozen,"abort trip "+str(i))
	if not graphics:
		await _walk("Fuhai pier",Vector3(-468.,.09,27.1),Vector3(-468.,.38,39.8))
		await _walk("Kunming pier",Vector3(-663.,.09,121.5),Vector3(-675.3,.38,121.5))
		await _walk("Island",Vector3(-468.,.49,78.31),Vector3(-468.,.6,90.18))

func _angles()->void:
	p.frozen=true
	m.hud.set_clean_mode(true)
	m.life.ui.hide()
	var views:=[
		["cycles",Vector3(-591.13,1.54,46.36),Vector3(-594.92,.86,49.59),46.],
		["maze",Vector3(-405,37,-36),Vector3(-426,1.673,-63),51.],
		["maze_eye",Vector3(-427,1.62,-43.1),Vector3(-426,2.15,-63),47.],
		["shell",Vector3(-326.5,1.65,-43.),Vector3(-339.,3.,-59.),42.],
		["wing",Vector3(-383.,1.71,-54.),Vector3(-375.,3.,-64.),50.],
		["daisy",Vector3(-485.,2.16,-49.),Vector3(-492.,3.,-63.),48.],
		["marble",Vector3(-844.922,6.2,106.737),Vector3(-880.622,3.61,95.012),42.],
		["wisdom",Vector3(-788.,28.,-14.),Vector3(-792.,30.,-28.),60.],
		["lake",Vector3(-736.,2.95,118.),Vector3(-793.,22.5,10.),35.],
		["barge",Vector3(-690.,2.35,112.4),Vector3(-679.,2.263,121.4),47.],
		["fuhai",Vector3(-453.,2.6,51.),Vector3(-468.,4.32,92.),31.],
		["lake2",Vector3(-781.,1.54,110.),Vector3(-797.,23.,8.),37.],
		["lake3",Vector3(-854.,1.42,119.),Vector3(-795.,23.,6.),34.],
		["arch",Vector3(-712.,1.4,117.),Vector3(-733.,1.82,151.),48.],
		["arch2",Vector3(-700.,1.15,135.),Vector3(-743.,1.86,150.),42.],
		["carvings",Vector3(-816.,2.28,43.273),Vector3(-829.,5.79,46.79),43.],
		["pillar",Vector3(-300.,2.33,-50.),Vector3(-296.,3.07,-63.),56.],
		["fountain",Vector3(-291.,2.,-51.),Vector3(-297.,3.5,-63.),53.],
		["tower",Vector3(-797.,24.69,22.35),Vector3(-792.,38.9,-.41),67.],
		["court",Vector3(-800.,2.,46.),Vector3(-792.,5.,28.),63.]]
	for v in views:
		p.place_free(v[1],v[2],v[3])
		p.reset_physics_interpolation()
		await m._wait_frames(21)
		await m._capture(v[0])
