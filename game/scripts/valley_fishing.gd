extends Node3D
## Catch-and-release. The field journal never changes inventory or the wallet.
const Rig=preload("res://scripts/valley_fishing_rig.gd")
const FishingHUD=preload("res://scripts/valley_fishing_hud.gd")
const NAMES:=["芦雪潭 · 南埠","石泉峡 · 听泉桥","玉湖 · 北渡"]
const FEET:=[Vector3(-5915.5,169.235,-2015.4),Vector3(-1062.4,110.14,-10077.1),Vector3(-925.74,.24,-2113.2)]
const TARGET:=[Vector3(-5915.5,170.04,-2016.77),Vector3(-1060.23,111.03,-10077.1),Vector3(-926.64,.89,-2112.8)]
const EYES:=[Vector3(-5915.5,170.676,-2016.413),Vector3(-1060.59,111.58,-10077.1),Vector3(-926.32,1.66,-2112.92)]
const WATER:=[168.42,109.702,.102]
const DIRECTIONS:=[Vector3(.078,0.,-1.),Vector3(.986,0.,-.185),Vector3(-.664,0.,.748)]
const REACH:=[8.6,9.1,7.25]
# Name, minimum and maximum length (cm), body depth, characteristic resistance.
const SHOALS:=[
	[["鲫鱼",14.,29.,.37,.82],["草鱼",31.,57.,.236,1.04],["锦鲤",25.,46.,.31,.98]],
	[["宽鳍鱲",11.,19.,.24,.77],["马口鱼",15.,26.,.201,.94],["山鲶",22.,38.,.193,1.13]],
	[["白条",13.,22.,.201,.78],["鲤鱼",26.,52.,.336,1.06],["鳜鱼",24.,41.,.36,1.12]]]
enum {READY,CAST,WAIT,BITE,FIGHT,LANDED,LOST,RELEASE}
var h
var active:=false
var state:=READY
var site:=0
var timer:=0.
var clock:=0.
var delay:=0.
var window:=0.
var held:=false
var tension:=.36
var slack:=0.
var distance_left:=0.
var cast_range:=0.
var fish:Array=[]
var length_cm:=0.
var tally:=0
var journal:=preload("res://scripts/angling_notes.gd").new()
var species:=-1
var observation:=""
var best:=.0
var reason:=""
var rig:=Rig.new()
var panel:=FishingHUD.new()
var _rng:=RandomNumberGenerator.new()
var _sound:=AudioStreamPlayer3D.new()
var _ratchet=preload("res://scripts/valley_fishing_reel.gd").new()
var _previous_focus:=-1
var _pulse:=0.
var _press:int=0

func install(hub)->void:
	h=hub
	name="ValleyFishing"
	journal.open("" if h.main._shot_mode or h.main._selftest else journal.FILE)
	set_process(false)
	_rng.randomize()
	add_child(rig)
	rig.prepare(h)
	rig.handle.add_child(_ratchet)
	_ratchet.setup()
	rig.water_contact.connect(_jump_sound)
	rig.hide()
	h.ui.add_child(panel)
	panel.install(self)
	_sound.bus=&"Exterior"
	_sound.unit_size=6.7
	_sound.max_distance=23.
	rig.add_child(_sound)
	get_window().focus_exited.connect(_loose)
	for i in NAMES.size():
		h.action("ne_fish_"+str(i),TARGET[i],2.61,"垂钓  ·  "+NAMES[i],start.bind(i))
		rig.rack(self,h,TARGET[i],i)

func start(i:int)->String:
	if active or h.seated or h.player.riding or i<0 or i>=NAMES.size():return ""
	site=i
	clock=0.
	tally=0
	best=0.
	_loose()
	var direction:Vector3=DIRECTIONS[i].normalized()
	var seat:Vector3=EYES[i]
	h.sit(seat,seat+direction*6.-Vector3.UP*(seat.y-WATER[i])*.64)
	h.player.camera.fov=54.
	rig.global_transform=Transform3D(Basis.looking_at(direction,Vector3.UP),seat+direction*.55-Vector3.UP*1.23)
	rig.level=WATER[i]-rig.global_position.y
	rig.reset()
	rig.show()
	h.hint.hide()
	h.hud._arrive_time=0.
	active=true
	_previous_focus=h.main.window_guard.restores
	_state(READY)
	panel.show()
	set_process(true)
	_show_scene(0.)
	rig.reset_physics_interpolation()
	return ""

func _loose()->void:
	_ratchet.stop()
	held=false
	_press=0

func cancel()->void:
	if not active:return
	active=false
	_loose()
	set_process(false)
	panel.hide()
	rig.hide()
	rig.reset()
	_sound.stop()
	h._cue_time=0.
	h._last_cue=""
	h._next=0.
	# stand() calls this method at entry too. The guard above makes it idempotent.
	if h.seated:h.stand()

func _state(next:int)->void:
	state=next
	timer=0.
	_pulse=0.

func _jump_sound(landing:bool)->void:
	if h.ambience.muted or h.acoustics.silent:return
	var brook=h.get_node_or_null("Creek")
	if not brook or brook.sprays.is_empty():return
	# Keep visual water impacts independent of the fishing RNG.
	_sound.stream=brook.sprays[(1 if landing else 0)%brook.sprays.size()].stream
	_sound.position=rig.float_pos
	_sound.pitch_scale=.88 if landing else 1.17
	_sound.volume_db=-7.8 if landing else -11.4
	_sound.play()

func _splash(volume:float,pitch:float)->void:
	rig.burst(.78 if state==BITE else 1.)
	var brook=h.get_node_or_null("Creek")
	if not brook or brook.sprays.is_empty() or h.ambience.muted or h.acoustics.silent:return
	_sound.stream=brook.sprays[_rng.randi_range(0,brook.sprays.size()-1)].stream
	_sound.position=rig.float_pos
	_sound.pitch_scale=pitch
	_sound.volume_db=volume
	_sound.play()

func _cast()->void:
	var n:=_rng.randf()
	var slot:=0 if n<.529 else (1 if n<.891 else 2)
	species=site*3+slot
	fish=SHOALS[site][slot]
	length_cm=snappedf(_rng.randf_range(fish[1],fish[2]),.1)
	delay=_rng.randf_range(2.55,5.42)+.39*slot
	window=1.82-.29*fish[4]
	cast_range=REACH[site]+_rng.randf_range(-.65,.94)
	distance_left=cast_range
	reason=""
	tension=.39
	slack=0.
	rig.lateral=_rng.randf_range(-.79,.79)
	rig.species=site*3+slot
	_state(CAST)
	h.sound("click",h.player.camera.global_position)

func _strike()->void:
	match state:
		READY,LOST:_cast()
		WAIT:_miss("提竿早了，等浮漂沉下再提")
		BITE:
			_state(FIGHT)
			_splash(-7.4,.93)
		LANDED:
			_state(RELEASE)
			_loose()

func _miss(message:String)->void:
	rig.reset_fish()
	reason=message
	_state(LOST)
	_loose()
	rig.burst()

func consume(event:InputEvent)->bool:
	if not active:return false
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		cancel()
		return true
	if event is InputEventMouseMotion:return true
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:_trigger(1,event.pressed)
		return true
	if not event is InputEventKey:return false
	if event.keycode==KEY_M:
		if event.pressed and not event.echo:cancel()
		return false
	if event.keycode in [KEY_F11,KEY_F12,KEY_END,KEY_T,KEY_TAB,KEY_ESCAPE] or event.alt_pressed or event.ctrl_pressed or event.meta_pressed:return false
	if not event.echo:
		if event.keycode==KEY_E and event.pressed:cancel()
		elif event.keycode==KEY_SPACE:_trigger(2,event.pressed)
	return true

func _trigger(source:int,down:bool)->void:
	if down:
		if _press!=0:return
		_press=source
		held=true
		_strike()
	elif _press==source:_loose()

func _process(dt:float)->void:
	if not active:return
	if not h.seated or h.hud.bigmap_visible or h.hud.guide_visible or h.main.atlas_open or h.modal!="":
		cancel()
		return
	var guard=h.main.window_guard
	if guard.restores!=_previous_focus:
		_previous_focus=guard.restores
		_loose()
	if guard.inactive or guard.active or h.busy_capture:
		_loose()
		return
	_step(minf(dt,.09))

func _step(dt:float)->void:
	clock+=dt
	timer+=dt
	_pulse-=dt
	match state:
		CAST:
			if timer>=.855:
				_state(WAIT)
				rig.float_pos=Vector3(rig.lateral,rig.level,-cast_range)
				_splash(-9.2,1.07)
		WAIT:
			if timer>=delay:
				_state(BITE)
				h.sound("click",h.player.camera.global_position)
				_splash(-11.,1.24)
			elif _pulse<=0.:
				_pulse=_rng.randf_range(.65,1.28)
				rig.burst(.55)
		BITE:
			if timer>window:_miss("漂又浮起来了，鱼已脱钩")
		FIGHT:
			# A fish surges periodically. Give a little line, then take up slack.
			var surge:=smoothstep(.21,.88,sin(3.77*timer+.4*sin(timer*1.23)))
			var force:float=fish[4]
			tension=clampf(tension+dt*((.258 if held else -.45)+.266*surge*force+.054*force),0.,1.)
			if held:
				distance_left-=dt*(2.26-.47*force*surge+.29*tension)
			else:distance_left+=dt*(.23+.45*surge*force)
			distance_left=minf(cast_range+1.55,distance_left)
			slack=slack+dt if tension<.055 else 0.
			if _pulse<=0.:
				_pulse=.34+.21*(1.-surge)
				if surge>.81:_splash(-12.5,1.113)
				else:rig.burst(.67)
			if tension>=1.:_miss("拉力过大，鱼线断了")
			elif slack>.86:_miss("鱼线松得太久，鱼跑了")
			elif distance_left<=1.38:
				tally+=1
				best=maxf(best,length_cm)
				observation=journal.record(species,length_cm)
				_loose()
				_state(LANDED)
				rig.catch_fish(length_cm,fish[3])
				h.sound("bell",h.player.camera.global_position)
		RELEASE:
			if timer>.72 and _pulse<=0.:
				_pulse=2.
				rig.float_pos=Vector3(0.,rig.level,-2.7)
				_splash(-6.7,1.16)
			if timer>=1.23:
				_state(READY)
				rig.reset_fish()
	_show_scene(dt)

func _show_scene(dt:float)->void:
	var winding:bool=state==FIGHT and held and not h.ambience.muted and not h.acoustics.silent
	_ratchet.turn(winding,tension)
	rig.animate(self,dt)
	panel.visible=h.hud.hud_root.visible and not h.busy_capture
	if panel.visible:panel.queue_redraw()



func _advance(seconds:float)->void:
	for j in ceili(seconds*30.):_step(1./30.)

func _tap()->void:
	var event:=InputEventKey.new()
	event.keycode=KEY_SPACE
	event.pressed=true
	consume(event)
	event.pressed=false
	consume(event)

## Automatic acceptance for the command-line test suite. No permanent rewards.
func verify(m)->void:
	var start_count:=journal.total()
	var old_seed:=_rng.state
	_rng.seed=143126
	for i in NAMES.size():
		h.reset()
		h.player.set_view(FEET[i],TARGET[i])
		await m._wait_physics(15)
		var chosen:String=h.choose()
		m._expect(chosen=="ne_fish_"+str(i),"Fishing target %d, got '%s'"%[i,chosen])
		var cam:Camera3D=h.player.camera
		var was:=cam.transform
		var fov:=cam.fov
		h._last_tick=-1
		if chosen=="ne_fish_"+str(i):h.interact()
		else:start(i)
		m._expect(active and site==i and state==READY and h.seated,"Fishing seat "+str(i))
		if not active:continue
		set_process(false)
		_tap()
		_advance(1.)
		m._expect(state==WAIT,"Fishing float landed")
		await m._capture("fishing_cast_"+str(i))
		if i==0:
			_tap()
			m._expect(state==LOST,"Fishing early strike")
			_tap()
			_advance(delay+window+1.05)
			m._expect(state==LOST,"Fishing missed bite")
			_tap()
			_advance(delay+1.)
			_trigger(1,true)
			_advance(3.)
			m._expect(state==LOST,"Fishing excessive tension")
			_tap()
			_advance(delay+1.)
			_tap()
			_advance(4.)
			m._expect(state==LOST,"Fishing slack")
			_tap()
			_advance(1.)
		_advance(delay)
		m._expect(state==BITE,"Fishing strike window")
		_tap()
		m._expect(state==FIGHT,"Fishing hooked")
		_trigger(1,true)
		_advance(.66)
		if i==1:await m._capture("fishing_reel")
		for j in 900:
			if state!=FIGHT:break
			if held and tension>.69:_trigger(1,false)
			elif not held and tension<.37:_trigger(1,true)
			_step(1./30.)
		m._expect(state==LANDED and tally==1 and rig.catch_node!=null,"Fishing landed "+str(i))
		_advance(.59)
		await m._capture("fishing_catch_"+str(i))
		print("[Fishing] ",NAMES[i]," ",fish[0]," ",length_cm," cm @ ",h.player.global_position)
		_tap()
		_advance(1.5)
		m._expect(state==READY and not rig.catch_node,"Fishing release")
		if i==0:
			var event:=InputEventKey.new()
			event.keycode=KEY_E
			event.pressed=true
			consume(event)
		elif i==1:h.stand()
		else:h.reset()
		m._expect(not active and not h.seated and not panel.visible and cam.transform.is_equal_approx(was) and is_equal_approx(cam.fov,fov),"Fishing camera reset "+str(i))
	_rng.state=old_seed
	m._expect(journal.filename=="" and journal.total()==start_count+3,"angling log totals without player saves")
	if "--fish-book" in OS.get_cmdline_user_args():
		h.market.menu.bag(4)
		await m._wait_frames(6)
		m._expect(h.paper.get_global_rect().end.y<=m.get_viewport().get_visible_rect().size.y,"angling log fits")
		await m._capture("angler")
		h.close()
		for j in 3:
			h.market.menu._fish_map(j)
			m._expect(h.hud.book.selected==139+j and h.hud.bigmap_visible,"angling log link "+str(j))
			m._set_bigmap(false)
		print("[Fishing] notebook ",journal.rows)
