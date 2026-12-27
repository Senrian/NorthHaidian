extends Node3D
## Catch-and-release. The field journal never changes inventory or the wallet.
const Rig=preload("res://scripts/valley_fishing_rig.gd")
const FishingHUD=preload("res://scripts/valley_fishing_hud.gd")
const NAMES:=["南滨路 · 江湾","江北嘴 · 旧渡","嘉陵江 · 洪崖洞"]
# Keep all three chairs and the first-person rig on the same anchors.
# The open-water bearings face Hongya Cave and the Jiangbeizui skyline.
const FEET:=[Vector3(483.,1.35,969.7),Vector3(-101.833,1.35,-350.575),Vector3(-264.387,1.35,-65.508)]
const EYES:=[Vector3(483.,2.67,968.14),Vector3(-101.5,2.62,-348.59),Vector3(-264.,2.65,-67.48)]
const DIRECTIONS:=[Vector3(0.,0.,-1.),Vector3(.20791169,0.,.97814760),Vector3(.18652404,0.,-.98245040)]
const REACH:=[8.6,9.1,7.25]
# Name, minimum and maximum length (cm), body depth, characteristic resistance.
const SHOALS:=[
	[["鲫鱼",14.,29.,.37,.82],["草鱼",31.,57.,.236,1.04],["锦鲤",25.,46.,.31,.98]],
	[["宽鳍鱲",11.,19.,.24,.77],["马口鱼",15.,26.,.201,.94],["山鲶",22.,38.,.193,1.13]],
	[["白条",13.,22.,.201,.78],["鲤鱼",26.,52.,.336,1.06],["鳜鱼",24.,41.,.36,1.12]]]
enum {READY,CAST,WAIT,BITE,FIGHT,LANDED,LOST,RELEASE}
var h
var active:=false
var riding:=false
var arrival:=Vector3.ZERO
var layer:=CanvasLayer.new()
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
var _ratchet=preload("res://scripts/valley_fishing_reel.gd").new()
var _previous_focus:=-1
var _pulse:=0.
var _press:int=0

func build(world):
	h=world
	journal.open("" if h.testing else journal.FILE)
	set_process(false)
	_rng.randomize()
	add_child(rig)
	rig.prepare(h)
	rig.handle.add_child(_ratchet)
	_ratchet.setup()
	rig.water_contact.connect(_jump_sound)
	rig.hide()
	add_child(layer)
	layer.layer=7
	layer.add_child(panel)
	panel.install(self)
	get_window().focus_exited.connect(_loose)
	for i in 3:
		var axes:=Basis.looking_at(DIRECTIONS[i],Vector3.UP)
		var at:Vector3=Vector3(EYES[i].x,FEET[i].y+.85,EYES[i].z)-axes.x*1.283-DIRECTIONS[i]*.728
		rig.rack(self,h,at,i)
		rig.rack_nodes[i].basis=axes
func stops()->Array:
	var a:=[]
	for i in 3:
		var look:Vector3=EYES[i]+DIRECTIONS[i]*9.-Vector3.UP*1.54
		var pos:Vector3=FEET[i]+Vector3.UP*.056-DIRECTIONS[i]*(1.34 if i==0 else .82)
		a.append({"name":"垂钓 · "+["南滨路","江北嘴","嘉陵江"][i],"pos":pos,"look":look,"desc":"按 E 坐下，空格或鼠标左键抛竿。见漂沉再提竿，松紧交替控线。"})
	return a
func _at(p:Vector3)->int:
	for i in 3:
		if FEET[i].distance_squared_to(p)<5.1:return i
	return -1
func hint(p:Vector3)->String:
	if active:return "离开钓位"
	return "坐下垂钓" if _at(p)>=0 else ""
func interact(p:Vector3)->String:
	site=_at(p)
	if site<0:return ""
	active=true
	riding=true
	arrival=FEET[site]
	clock=0.
	tally=0
	best=0.
	_loose()
	var dir:Vector3=DIRECTIONS[site]
	var seat:Vector3=EYES[site]
	rig.global_transform=Transform3D(Basis.looking_at(dir,Vector3.UP),seat+dir*.55-Vector3.UP*1.23)
	rig.level=.06-rig.global_position.y
	rig.reset()
	rig.show()
	_state(READY)
	panel.show()
	set_process(true)
	if h.hud:h.hud.clean=false
	h.fov=64.
	_show_scene(0.)
	rig.reset_physics_interpolation()
	return ""
func ride_view()->Transform3D:
	var seat:Vector3=EYES[site]
	return Transform3D(Basis.looking_at(DIRECTIONS[site]*6.-Vector3.UP*seat.y*.64,Vector3.UP),seat)
func leave()->Vector3:
	active=false
	riding=false
	_loose()
	set_process(false)
	panel.hide()
	rig.hide()
	rig.reset()
	return arrival
func _jump_sound(landing:bool):
	_splash(-8. if landing else -12.,.89 if landing else 1.12)
func _splash(vol:float,pitch:float):
	rig.burst()
	if h.sounds:h.sounds.cue("splash",h.cam.global_position,vol,pitch)
func _click(c:String,p:Vector3):
	if h.sounds:h.sounds.cue(c,p)
func cast():_trigger(1,true)
func _process(dt:float):
	if active:_step(minf(dt,.09))

func _loose()->void:
	_ratchet.stop()
	held=false
	_press=0

func _state(next:int)->void:
	state=next
	timer=0.
	_pulse=0.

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
	_click("click",h.cam.global_position)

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

func _trigger(source:int,down:bool)->void:
	if down:
		if _press!=0:return
		_press=source
		held=true
		_strike()
	elif _press==source:_loose()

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
				_click("click",h.cam.global_position)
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
				_click("bell",h.cam.global_position)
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
	var winding:bool=state==FIGHT and held and not h.silent
	_ratchet.turn(winding,tension)
	rig.animate(self,dt)
	panel.visible=not h.paused and not h.running and (not h.hud or not h.hud.clean)
	if panel.visible:panel.queue_redraw()
