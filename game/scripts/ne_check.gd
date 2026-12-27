extends RefCounted
## Run from the dedicated shot-test launcher. Never write inventory or bookmarks.
const Sites=preload("res://scripts/ne_sites.gd")
const Index=preload("res://scripts/scenery_index.gd")
# Offset from the actual world-space interaction to clear props, and local floor.
const ACTIONS:=[
	["ne_roast",Vector2(-1.46,.49),96.12,"in_pan"],
	["ne_winnow",Vector2(-1.61,.15),96.12,"turning"],
	["ne_spring_listen",Vector2(-1.87,.0),110.14,"seat"],
	["ne_tea",Vector2(.24,1.53),141.13,"seat"],
	["ne_scope",Vector2(.0,-1.45),226.14,"seat"],
	["taiwoo_bell",Vector2(.0,1.43),108.16,"ringing"],
	["taiwoo_scope",Vector2(-1.32,.0),239.91,"seat"],
	["haituo_coffee",Vector2(-1.75,.0),115.24,"seat"],
]
var headless:=false
var quick:=false
var photos:=false

func run(m)->void:
	var args:=OS.get_cmdline_user_args()
	headless=DisplayServer.get_name()=="headless"
	quick=args.has("--quick")
	photos=args.has("--photos") and not headless
	var p:PlayerController=m.player
	var h=m.life
	var before:int=m.failures.size()
	var start:=Time.get_ticks_msec()
	var old:Dictionary={}
	for key in ["transform","velocity","yaw","pitch","zoom","_fov_now","_bob_amp","_bob_phase","flying","balcony","frozen","use_test_drive","test_drive","test_boost","guided","leg","branch","glance"]:
		old[key]=p.get(key)
	old.hike=p.hike.duplicate()
	old.remaining=p.remaining.duplicate()
	var saved_camera:=p.camera.transform
	var saved_head:=p.head.transform
	var fov:=p.camera.fov
	var ticking:=p.is_physics_processing()
	var ready:bool=m._input_ready
	var free:bool=m._mouse_free
	var ui:bool=h.ui.visible
	var hud:bool=m.hud.hud_root.visible
	var hidden:bool=m.hud.hud_hidden
	var last_tick:int=h._last_tick
	DirAccess.make_dir_recursive_absolute(m._shot_dir)
	m._input_ready=true
	h.reset()
	p.set_physics_process(true)
	p.frozen=false
	p.use_test_drive=true
	p.test_drive=Vector2.ZERO
	p.guided=false
	m.hud.skip_intro()
	m.hud.set_hud_visible(true)
	await m._wait_physics(8)
	print("[NE] stations=",Sites.STOPS.size()," quick=",quick," photos=",photos," headless=",headless)
	if not photos:_directory(m)
	for i in Sites.STOPS.size():
		await _station(m,i)
	if not photos:
		for item in ACTIONS:await _interact(m,item)
		for branch in [6,7,8,9]:await _walk(m,branch)
	h.ui.show()
	m.hud.set_hud_visible(true)
	m.hud.set_clean_mode(false)
	await h.fishing.verify(m)
	h.reset()
	if m.hud.bigmap_visible:m._set_bigmap(false)
	for key in old:p.set(key,old[key])
	p.head.transform=saved_head
	p.camera.transform=saved_camera
	p.camera.fov=fov
	p.set_physics_process(ticking)
	p.reset_physics_interpolation()
	if p.west:p.west.sync(Vector2(p.position.x,p.position.z))
	h.highlands.refresh()
	h._last_tick=last_tick
	h.ui.visible=ui
	m.hud.set_hud_visible(not hidden)
	m.hud.hud_root.visible=hud
	m._mouse_free=free
	m._input_ready=ready
	m._update_mouse()
	print("[NE] complete in ",Time.get_ticks_msec()-start," ms; new failures=",m.failures.size()-before," total=",m.failures)

func _directory(m)->void:
	var book=m.hud.book
	var p:PlayerController=m.player
	var start:=p.position
	var end:=Sites.FIRST+Sites.STOPS.size()
	m.preview_stop("valley",0)
	m._expect(book.visible and book.selected==Sites.FIRST,"NE map opens on first station")
	m._expect(Index.Palace.FIRST==end and Index.COUNT>end and book.rows.size()>=end,"NE map index and bookmark boundary")
	for group in ["东北","山镇","钓鱼"]:
		var category:int=book.CATEGORIES.find(group)
		m._expect(category>=0,"NE filter chip "+group)
		if category<0:continue
		book._filter(category)
		var ids:Array=[]
		for j in Sites.STOPS.size():
			if Sites.group(j)==group:ids.append(Sites.FIRST+j)
		m._expect(book.filtered==ids,"NE filter "+group+" got "+str(book.filtered))
		print("[NE] group ",group," ",book.filtered)
	for i in Sites.STOPS.size():
		var id:=Sites.FIRST+i
		if id>=book.rows.size():continue
		var expected:Vector3=Sites.landing(i)
		var ground:=Vector2(expected.x,expected.z)
		var row:Dictionary=book.rows[id]
		m._expect(row.name==Sites.STOPS[i][0] and row.group==Sites.group(i) and row.photo==id,"NE identity "+str(id))
		m._expect(row.pos.distance_to(ground)<.01 and book.map.MAP_RECT.has_point(ground),"NE marker bounds "+str(id))
		if i<Sites.FISH:m._expect(m.world.north.VALLEY.has_point(ground),"NE terrain range "+str(id))
		book._query(Sites.STOPS[i][0])
		m._expect(id in book.filtered and id in book.map.screen_ids,"NE name search "+str(id))
		book._choose(id,true)
		m._expect(book.selected==id and book.map.selected_site==id and p.position.distance_to(start)<.01,"NE preview without travel "+str(id))
	for word in ["村庄","炒货","望远镜","崇礼","海陀山","垂钓"]:
		book._query(word)
		var hits:=0
		for id in book.filtered:
			if id>=Sites.FIRST and id<end:hits+=1
		m._expect(hits>0,"NE search "+word)
		print("[NE] find ",word," ",book.filtered)
	m._set_bigmap(false)

func _station(m,i:int)->void:
	var id:=Sites.FIRST+i
	var p:PlayerController=m.player
	if photos:Sites.arrive(m.life,i)
	else:
		m.preview_stop("valley",i)
		var book=m.hud.book
		m._expect(book.selected==id and id in book.filtered,"NE travel selection "+str(id))
		book.confirm()
		m._expect(not m.hud.bigmap_visible,"NE map closes "+str(id))
		if m.hud.bigmap_visible:m._set_bigmap(false)
	await m._wait_physics(23)
	var offset:=p.position.distance_to(Sites.landing(i))
	print("[NE] ",id," ",Sites.STOPS[i][0]," feet=",p.position," floor=",p.is_on_floor()," error=",snappedf(offset,.001))
	if not photos:
		m._expect(p.is_on_floor() and offset<.39,"NE landing "+str(id)+" "+str(p.position))
	if headless:return
	m.hud.set_clean_mode(true)
	m.life.ui.hide()
	p.frozen=true
	p.camera.fov=56.
	if i==9 or i==10:
		var start:=Vector3(-2472.,110.155,-8906.43) if i==9 else Vector3(-3003.5,240.1,-8924.12)
		var end:=Vector3(-2492.,111.4,-8912.) if i==9 else Vector3(-2984.,241.67,-8923.45)
		p.place_free(start,end,55.)
		p.reset_physics_interpolation()
	if i>=Sites.FISH:
		# Frame the water over the rail, keeping the fishing marker in the foreground.
		var dir:Vector3=m.life.fishing.DIRECTIONS[i-Sites.FISH]
		p.camera.look_at(p.camera.global_position+dir*5.-Vector3.UP*.89)
		p.camera.reset_physics_interpolation()
	await m._wait_frames(18)
	await m._capture("ne_"+str(id))
	p.frozen=false
	m.life.ui.show()
	m.hud.set_clean_mode(false)

func _interact(m,item:Array)->void:
	var h=m.life
	var p:PlayerController=m.player
	var id:String=item[0]
	m._expect(h.actions.has(id),"NE registered "+id)
	if not h.actions.has(id):return
	h.reset()
	var a:Dictionary=h.actions[id]
	var at:Vector3=a.point
	var delta:Vector2=item[1]
	var choice:=""
	for turn in [0.,PI*.5,-PI*.5,PI]:
		var d:=delta.rotated(turn)
		p.set_view(Vector3(at.x+d.x,item[2],at.z+d.y),at)
		h.highlands.refresh()
		await m._wait_physics(21)
		choice=h.choose()
		if p.is_on_floor() and choice==id:break
	print("[NE] action ",id," from ",p.position," chose ",choice," floor=",p.is_on_floor())
	m._expect(choice==id and p.is_on_floor(),"NE reachable "+id)
	if choice!=id:return
	h._last_tick=-1
	m._expect(h.interact(),"NE E interaction "+id)
	if item[3]=="seat":m._expect(h.seated and p.camera.top_level,"NE seated "+id)
	else:
		var cb:Callable=a.use
		m._expect(cb.get_object().get(item[3])==true,"NE motion "+id)
	h.reset()
	m._expect(not h.seated and not p.camera.top_level and not p.frozen,"NE stand "+id)

func _walk(m,branch:int)->void:
	var p:PlayerController=m.player
	var n=m.world.north
	var track:PackedVector2Array=n.alpine if branch>=8 else n.valley
	var down:=branch%2==1
	m._expect(track.size()>8,"NE trail data "+str(branch))
	if track.size()<=8:return
	var first:=track[-1 if down else 0]
	var goal:=track[0 if down else -1]
	var look:=track[-6 if down else 5]
	p.set_view(Vector3(first.x,n.height(first.x,first.y)+.125,first.y),Vector3(look.x,n.height(look.x,look.y)+1.58,look.y))
	m.life.highlands.refresh()
	await m._wait_physics(24)
	var began:=p.west_hike(down)
	m._expect(began and p.guided and p.branch==branch,"NE hike start "+str(branch)+" at "+str(p.position))
	if not began:return
	var full:=headless and not quick
	p.set_physics_process(false)
	var steps:=0
	var limit:=ceili(p.remaining[0]*18.)+1800 if full else 90
	var prev:=-1
	var airborne:=0
	while p.guided and steps<limit:
		p._physics_process(1./60.)
		if not p.is_on_floor():airborne+=1
		steps+=1
		if steps%360==0:
			if prev==p.leg:break
			prev=p.leg
			m.life.highlands.refresh()
			await m.get_tree().physics_frame
	var here:=Vector2(p.position.x,p.position.z)
	var left:=here.distance_to(goal)
	print("[NE] branch=",branch," full=",full," steps=",steps," feet=",p.position," leg=",p.leg,"/",track.size()," air=",airborne," remaining=",snappedf(left,.01))
	if full:
		m._expect(not p.guided and left<1.35,"NE finish branch "+str(branch)+" at "+str(p.position)+" leg "+str(p.leg))
	else:m._expect(p.guided and here.distance_to(first)>2.,"NE trail progress "+str(branch))
	p.guided=false
	p.velocity=Vector3.ZERO
	p.set_physics_process(true)
