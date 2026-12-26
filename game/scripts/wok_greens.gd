extends Node3D
## Side range in the east kitchen. All staging is in local metres. The
## courtyard owns produce and recipe state, including an unfinished dish.
const Patch=preload("res://scripts/wok_patch.gd")
const POT:=Vector3(2.352,.952,-2.092)
const WATER:=POT+Vector3.UP*.237
const BOARD:=Vector3(1.742,.952,-2.016)
const SAUCE:=Vector3(2.912,.952,-2.014)
const TABLE:=Vector3(2.412,.946,.895)
const SERVE:=Vector3(0.,.052,.0)
const TARGET:=[WATER,WATER,BOARD+SERVE,TABLE+SERVE,TABLE+SERVE]
const TIMES:=[2.49,3.47,.924,.973,1.967]
const LABELS:=["焯小白菜","捞出菜心，浇蒜汁","端起白灼菜心","放到窗边圆桌","夹一筷子尝尝"]
const MSG:=["叶子变深绿了，趁脆捞出。","蒜末、香油和一点生抽，趁热上桌。","转过身，把菜摆到窗边圆桌上。","趁热尝一筷子。","菜心脆甜，蒜香还在。"]
const UP:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
var h
var k
var garden
var stage:=0
var busy:=false
var gesture:Tween
var progress:=.0
var _before_scoop:=Transform3D.IDENTITY
var plate:=Node3D.new()
var leaves:=Node3D.new()
var garnish:=Node3D.new()
var dressing:=Node3D.new()
var drizzle:=Node3D.new()
var cup:=Node3D.new()
var skimmer:=Node3D.new()
var pair:=Node3D.new()
var simmer:=Node3D.new()
var steam:=Node3D.new()
var drops:=Node3D.new()
var picked:MeshInstance3D
var shadow:Node3D
var cup_shadow:Node3D
var raw:=Patch.greens(true)
var water:=ShaderMaterial.new()
var burner:=AudioStreamPlayer3D.new()
var front:Label3D
var _sound:=0
var _pose:=Transform3D.IDENTITY
var _holding:=false
var _far:=false
var _boil:=.0
var _clock:=.0
var _wet:=false

static func install(room):
	var n:=new()
	n.name="WhiteBlanchedPakChoi"
	n.h=room.h
	n.k=room
	room.add_child(n)
	n._make()
	return n

func _make()->void:
	for part in [plate,leaves,dressing,drizzle,cup,skimmer,pair,simmer,steam,drops]:add_child(part)
	leaves.add_child(garnish)
	# A tiny ceramic cooking ring produces a warm reflection in the dark pot.
	k._tint("ring_heat","943f23",.551,.03,1.172)
	var soy:=ShaderMaterial.new()
	soy.shader=preload("res://shaders/wok_cookware.gdshader")
	soy.set_shader_parameter("finish",5)
	soy.set_shader_parameter("pigment",Color("582308"))
	k.m["dark_soy"]=soy
	k._tint("mince","dec894",.311)
	k._tint("sesame","d8993e",.273)
	k._tint("pepper","aa2111",.297)
	water.shader=preload("res://shaders/wok_simmer.gdshader")
	k.m["broth"]=water
	var g:=Geo.new(k.m)
	_range(g)
	_tableware(g)
	_season(g)
	_utensils(g)
	_crop()
	_loop()
	h.action("wok_greens",global_position+WATER,1.535,LABELS[0],_do)
	_restore()

func _range(g:Geo)->void:
	g.push_tr(POT)
	# Enamel casserole with a rolled lip, ear handles, rivets and two
	# pinstripes. The hot plate has a heat shield and a bakelite dial.
	k._turn(g,"iron",Vector3.ZERO,[[.132,0.],[.155,.008],[.161,.015],[.163,.052],[.155,.061],[.122,.062],[.109,.058]],36)
	g.torus("tin",.161,.0026,UP*.034,Basis.IDENTITY,40,5)
	g.cyl("black",.138,.132,.021,UP*.05,34)
	g.cyl_between("black",Vector3(0.,.028,.146),Vector3(0.,.028,.176),.022,18)
	g.cyl_between("jar",Vector3(0.,.028,.166),Vector3(0.,.028,.19),.016,18)
	g.box("enamel",Vector3(.002,.013,.002),Vector3(.004,.035,.19),0.,.0,-.566)
	for i in 4:
		var az:=TAU*i/4.+.7854
		g.push_tr(Vector3.ZERO,az)
		g.box("iron",Vector3(.015,.028,.058),Vector3(0.,.067,.132))
		g.pop()
	g.cyl("iron",.143,.139,.012,UP*.081,40)
	k._turn(g,"cream",Vector3.ZERO,[[.116,.092],[.141,.096],[.16,.109],[.174,.133],[.178,.163],[.18,.247],[.185,.266],[.183,.271],[.174,.268],[.169,.242],[.169,.151],[.157,.128],[.124,.107],[.001,.107]],48)
	g.torus("teal",.183,.006,UP*.269,Basis.IDENTITY,48,6)
	for y in [.233,.241]:g.torus("teal",.179,.002,UP*y,Basis.IDENTITY,44,5)
	for s:float in [-1.,1.]:
		for t:float in [-1.,1.]:
			var p:=Vector3(.171*s,.214,.041*t)
			var b:=Vector3(.218*s,.233,.058*t)
			g.cyl_between("teal",p,b,.012,10)
			g.sphere("teal",.012,b,1.,9,5)
			g.sphere("tin",.011,p,1.,9,5)
			g.cyl_between("teal",b,b+Vector3(.012*s,.0,-.015*t),.012,10)
		g.cyl_between("teal",Vector3(.23*s,.233,-.047),Vector3(.23*s,.233,.047),.012,12)
		g.cyl_between("post",Vector3(.23*s,.233,-.036),Vector3(.23*s,.233,.036),.016,11)
	g.pop()
	# A handwritten recipe is visible even before the first basket arrives.
	g.push_tr(Vector3(2.951,.952,-2.352),-.136)
	g.box("oak",Vector3(.438,.247,.027),Vector3(0.,.132,.0))
	g.box("scroll",Vector3(.389,.197,.007),Vector3(0.,.132,.016))
	for i:float in [-1.,1.]:
		g.cyl_between("post",Vector3(.149*i,.187,-.009),Vector3(.149*i,.007,-.103),.012,7)
		g.cyl_between("post",Vector3(.149*i,.0,.028),Vector3(.149*i,.152,-.015),.013,7)
	g.pop()
	var sign:=Vector3(2.951,.952,-2.352)
	k._txt("白 灼 菜 心",sign+Vector3(-.003,.182,.023),.054,"53200e",-.136,self)
	front=k._txt("西院菜圃摘小白菜",sign+Vector3(-.003,.093,.023),.036,"402813",-.136,self)
	k._batch(g,"EnamelAndCastIron",24.,self)
	k._contact(POT,Vector2(.469,.441),.881,self)
	g.cyl("broth",.17,.17,.006,-UP*.006,47)
	var surface:MeshInstance3D=k._batch(g,"SimmeringWater",10.,self,false)
	surface.position=WATER
	for r in [.131,.14]:g.torus("ring_heat",r,.004,UP*.074,Basis.IDENTITY,36,5)
	k._batch(g,"ElectricRing",9.,simmer,false)
	simmer.position=POT
	for i in 3:
		k._billboard(steam,Vector3((i-1)*.058,.198+.036*i,.029*sin(i)),Vector2(.234,.387+.041*i))
	steam.position=WATER


func _tableware(g:Geo)->void:
	g.push(Transform3D(Basis.from_scale(Vector3.ONE*.768),Vector3.ZERO))
	k._plate(g,Vector3.ZERO)
	g.pop()
	k._batch(g,"HandpaintedPlate",16.,plate)
	shadow=k._contact(BOARD,Vector2(.397,.366),.781,self)
	cup_shadow=k._contact(SAUCE,Vector2(.211,.182),.681,self)
	k._bowl(g,Vector3.ZERO,"teal","cream")
	k._batch(g,"DressingBowl",15.,cup)
	g.cyl("dark_soy",.079,.05,.037,Vector3.UP*.031,28)
	var rng:=RandomNumberGenerator.new()
	rng.seed=937149
	for j in 30:
		var a:=j*2.39983
		var r:=rng.randf_range(.01,.07)
		var p:=Vector3(cos(a)*r,.0685,sin(a)*r)
		if j%3==0:g.blob("sesame",p,Vector3(.0027,.0012,.0039),7,4)
		else:_mince(g,p,a,j)
	k._batch(g,"GarlicOil",8.,dressing)
	g.cyl("dark_soy",.004,.003,1.,Vector3.ZERO,8)
	k._batch(g,"PouringSoy",8.,drizzle,false)
	# Small sauce dishes, crushed cloves and chilies grouped by the window.
	g.push_tr(Vector3(3.168,.952,-2.025),.184)
	k._turn(g,"teal",Vector3.ZERO,[[.063,.001],[.091,.009],[.112,.034],[.108,.039],[.081,.023],[.057,.022],[.001,.021]],19)
	g.torus("cream",.109,.002,UP*.038,Basis.IDENTITY,20,4)
	for j in 8:
		var p:=Vector3(.051*cos(2.4*j),.036+.015*(j%2),.052*sin(2.4*j))
		g.push_tr(p,j*2.4,.162*cos(j))
		g.push_tr(Vector3(0.,.001,-.016),.0,1.384+.103*sin(j))
		k._turn(g,"garlic",Vector3.ZERO,[[.004,.0],[.009,.002],[.013,.009],[.012,.019],[.007,.026],[.0046,.031],[.001,.039]],11)
		g.cyl("mince",.005,.004,.0016,UP*-.001,8)
		g.pop()
		g.pop()
	for j in 4:
		var p:=Vector3(.021*j-.044,.048+.008*j,.049-.017*j)
		g.push_tr(p,j*1.851+.11,1.512+.084*cos(j))
		k._turn(g,"pepper",Vector3.ZERO,[[.002,.0],[.008,.036],[.009,.064],[.005,.068]],10)
		g.cyl("leaf",.003,.004,.023,UP*.067,6)
		g.pop()
	g.pop()
	k._batch(g,"Spices",10.,self)
	k._contact(Vector3(3.168,.952,-2.025),Vector2(.291,.278),.732,self)
	k._contact(Vector3(2.951,.952,-2.352),Vector2(.584,.142),.715,self)

func _mince(g:Geo,p:Vector3,a:float,i:int)->void:
	# Chopped wedges with torn sides and occasional toasted edges.
	var big:=.92+.263*cos(a*2.361)
	g.push_tr(p-UP*.00163,a,.181*sin(a*2.331),.227*cos(a))
	g.push(Transform3D(Basis.from_scale(Vector3(big,1.,.63+.36*absf(sin(a)))),Vector3.ZERO))
	k._turn(g,"garlic" if i%4 else "mince",Vector3.ZERO,[[.0029,.0],[.0044,.0012],[.0034,.0037],[.0011,.0043],[.0001,.0044]],4+i%3)
	g.pop()
	if i%2==0:
		g.push_tr(Vector3(.003,.0,.0021),a+.39,.426,.263)
		k._turn(g,"mince",Vector3.ZERO,[[.0016,.0],[.0021,.0013],[.0001,.0033]],4)
		g.pop()
	g.pop()

func _season(g:Geo)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=27482
	# At rest this is a shallow pool on the dish. A few red chili rings,
	# toasted sesame seeds and minced garlic settle on the wilted leaves.
	k._turn(g,"dark_soy",Vector3(.0,-.017,.004),[[.102,-.003],[.125,.0033],[.121,.0049],[.114,.003],[.0,.003]],48)
	# Precomputed by vertical ray casts against the seven cooked shoots.
	# Values are in tenths of a millimetre above the base of the greens.
	const CONTACT:=[591,288,337,170,373,-300,454,178,318,360,283,149,410,339,215,38,315,368,-63,440,425,336,327,215,404,384,458,306,226,359,358,217,368,425,408,289]
	for i in CONTACT.size():
		var a:=i*2.39996
		var r:=.105*sqrt(rng.randf())
		if CONTACT[i]<0:continue
		var p:=Vector3(r*cos(a)*.735,CONTACT[i]*.0001+.0012,r*sin(a)*.71)
		g.push_tr(p,a,.193*sin(i),.127*cos(a))
		if i%7==0:
			var radius:=.0076+.0013*cos(a*1.79)
			g.torus("pepper",radius,.0021,Vector3.ZERO,Basis.from_scale(Vector3(1.144,.761,.882)),16,6)
			g.torus("chili",radius-.0013,.00072,UP*.0007,Basis.from_scale(Vector3(1.144,.761,.882)),16,4)
			g.blob("grain",Vector3(.004,.001,-.003),Vector3(.002,.001,.0016),6,3)
		elif i%3:
			_mince(g,Vector3.ZERO,a,i)
		elif i%2:g.blob("sesame",Vector3.ZERO,Vector3(.00178,.00113,.0033),7,4)
		else:g.torus("seeds",.0039,.0014,Vector3.ZERO,Basis.from_scale(Vector3(1.247,1.,.846)),11,4)
		g.pop()
	k._batch(g,"GarlicChiliAndSesame",6.,garnish)

func _utensils(g:Geo)->void:
	# Fine brass wire mesh strainer with four radial stays and a bamboo grip.
	for j in range(1,10):
		var r:=j*.014
		g.torus("brass",r,.00132,UP*(-.021+.014*pow(r/.126,2.)),Basis.IDENTITY,32,4)
	g.torus("tin",.128,.0035,UP*-.007,Basis.IDENTITY,34,6)
	for j in 10:
		var a:=j*TAU/10.
		var r:=Vector3(cos(a),0.,sin(a))
		g.cyl_between("tin",UP*-.021,UP*-.007+r*.127,.0015,5)
	var axis:=Vector3(.42,.41,.815).normalized()
	for i:float in [-1.,1.]:
		g.cyl_between("tin",axis*.093+Vector3(.042*i,-.039,-.024*i),axis*.24,.0034,7)
	g.cyl_between("post",axis*.189,axis*.464,.013,11)
	g.cyl_between("brass",axis*.184,axis*.223,.014,11)
	for j in 8:g.cyl_between("rope",axis*(.394+j*.006),axis*(.397+j*.006),.014,9)
	k._batch(g,"WireSieve",6.,skimmer)
	for d:float in [-1.,1.]:
		var a:=Vector3(.005*d,.0,.0)
		var b:=Vector3(.184+.014*d,.073,.257)
		g.cyl_between("bamboo",a,b,.004,8)
		g.cyl_between("post",a.lerp(b,.744),b,.005,8)
		g.cyl_between("brass",a.lerp(b,.851),a.lerp(b,.869),.0055,8)
	k._batch(g,"BambooChopsticks",6.,pair)
	for i in 17:
		var a:=i*2.399
		g.sphere("enamel",.0018+.0006*cos(i),Vector3(.061*cos(a),-.086*fmod(i*.47,1.),.066*sin(a)),2.21,6,4)
	k._batch(g,"Drain",7.,drops,false)

func _crop()->void:
	# The white ends point toward the cook. Three tender shoots are laid over
	# four larger ones, with a slight fan and a different roll on each stem.
	for i in 7:
		var o:=MeshInstance3D.new()
		o.mesh=Patch.leaves(4+i%3)
		o.material_override=raw
		leaves.add_child(o)
		var dx:=(i-1.5)*.043 if i<4 else (i-5)*.052
		var top:=i>3
		var p:=Vector3(dx,.024 if top else .0,.088+.011*cos(i*2.476))
		var basis:=Basis(UP,-dx*1.46)*Basis(X,-1.477-.026*cos(i))*Basis(UP,i*2.36)
		basis=Basis.from_scale(Vector3(.691,.516,.947))*basis
		o.transform=Transform3D(basis,p)
		o.visibility_range_end=8.
		if i==5:picked=o
	_pose=picked.transform

func _loop()->void:
	add_child(burner)
	burner.stream=k._bank.simmer
	burner.bus=&"Indoor"
	burner.position=WATER
	burner.unit_size=1.241
	burner.max_distance=7.
	burner.panning_strength=.798
	burner.volume_db=-80.
	burner.attenuation_filter_cutoff_hz=6400.


func supply(editor)->void:
	garden=editor
	if not busy:_restore()

func _restore()->void:
	stage=int(garden.meal_stage) if garden else 0
	var remaining:int=garden.stock() if garden else 0
	var action:Dictionary=h.actions.wok_greens
	action.enabled=remaining>0 or stage!=0
	action.point=global_position+TARGET[stage]
	action.d=1.552 if stage in [0,1,2] else 1.376
	h.label("wok_greens",LABELS[stage]+("    余 %d 篮"%remaining if stage==0 else ""))
	front.text="西院菜圃摘小白菜" if not action.enabled else ("今摘小白菜  %d 篮"%remaining if stage==0 else "焯至翠绿，淋蒜汁")
	plate.transform=Transform3D(Basis(UP,PI),TABLE) if stage==4 else Transform3D(Basis.IDENTITY,BOARD)
	plate.visible=stage!=3
	shadow.position=plate.position+UP*.0018
	shadow.visible=stage!=3
	skimmer.hide()
	pair.hide()
	drops.hide()
	drizzle.hide()
	dressing.show()
	cup_shadow.show()
	cup.transform=Transform3D(Basis.IDENTITY,SAUCE)
	dressing.transform=cup.transform
	raw.set_shader_parameter("cooked",1. if stage!=0 else .0)
	raw.set_shader_parameter("wet",1. if stage!=0 else .287)
	garnish.visible=stage>=2
	garnish.scale=Vector3.ONE
	picked.transform=_pose
	picked.show()
	leaves.transform=Transform3D(Basis.IDENTITY,WATER-UP*.019) if stage==1 else plate.transform.translated_local(SERVE)
	leaves.visible=action.enabled and stage!=3
	_heat(1. if stage==1 else .0)
	if stage==3:_carry()
	set_process(stage in [1,3] or burner.playing)

func _heat(value:float)->void:
	_boil=value
	water.set_shader_parameter("simmer",value)
	simmer.visible=value>.047
	steam.visible=value>.21
	steam.scale=Vector3.ONE*maxf(.06,value)

func _process(dt:float)->void:
	_clock+=dt
	if not busy:
		if stage==3:_carry()
		elif stage==1:
			var phase:=_clock*2.86
			leaves.position=WATER+UP*(-.019+.004*sin(phase)+.0013*cos(phase*3.17))
			leaves.rotation=Vector3(.019*cos(phase),.169*sin(phase*.37),.031*sin(phase*.71))
	var quiet:bool=k._muted() or h.player.global_position.distance_squared_to(global_position+WATER)>52.
	k._bed(burner,.0 if quiet else .178*_boil,dt)
	if not busy and stage not in [1,3] and not burner.playing:set_process(false)

func _do()->String:
	if busy or k.cooking or not garden:return ""
	if not garden.meal_advance(stage):return ""
	busy=true
	_sound=0
	_far=false
	k._started=true
	k._far=false
	h.actions.wok_greens.enabled=false
	set_process(true)
	progress=.0
	_before_scoop=leaves.transform
	gesture=create_tween()
	gesture.tween_method(_work,.0,1.,TIMES[stage])
	gesture.tween_callback(_done)
	return ""

func _done()->void:
	_work(1.)
	_withdraw()
	if not _far:h.hud.show_toast(MSG[stage],2.24)
	busy=false
	_restore()

func _withdraw()->void:
	for n in k.arms+k.hands:n.hide()
	_holding=false

func _work(t:float)->void:
	progress=t
	if _far:return
	if h.player.global_position.distance_squared_to(global_position+TARGET[stage])>7. or h.seated or h.player.flying:
		_far=true
		_withdraw()
		for n in [skimmer,drops,pair,drizzle]:n.hide()
		return
	match stage:
		0:_blanch(t)
		1:_scoop(t)
		2:_lift(t)
		3:_serve(t)
		4:_bite(t)

func _clink(n:int,key:String,p:Vector3,db:float)->void:
	if _sound>=n:return
	_sound=n
	k._started=true
	k._clatter(key,p,db)

func _hand_on_sieve(at:Vector3,reach:float,tip:float)->void:
	skimmer.visible=reach>.005
	var rot:=Basis(UP,-.052)*Basis(Z,tip)
	var p:=at+Vector3(.134,.053,.473)*(1.-reach)
	skimmer.transform=Transform3D(rot,p)
	var grip:=Vector3(.42,.41,.815).normalized()*.351
	k._grasp(0,p+rot*grip,rot*Basis(UP,-.873),reach)

func _blanch(t:float)->void:
	var in_hand:=smoothstep(.0,.212,t)*(1.-smoothstep(.696,.936,t))
	var u:=smoothstep(.178,.694,t)
	var arc:=sin(u*PI)
	var at:=(BOARD+SERVE).lerp(WATER-UP*.018,u)+UP*(.196*arc)
	# Lift clear of the rolled rim before lowering the greens into the water.
	at.y+=.042*smoothstep(.548,.781,u)*(1.-smoothstep(.781,1.,u))
	leaves.position=at
	leaves.rotation.z=-.116*arc
	_hand_on_sieve(at,in_hand,-.116*arc)
	_heat(smoothstep(.021,.468,t))
	var cook:=smoothstep(.644,.983,t)
	raw.set_shader_parameter("wet",.287+.713*smoothstep(.522,.742,t))
	raw.set_shader_parameter("cooked",cook)
	if t>.144:_clink(1,"plate",BOARD,-17.)
	if t>.592 and _sound<2:
		_sound=2
		h.sound("pour",global_position+WATER)

func _scoop(t:float)->void:
	var in_hand:=smoothstep(.0,.102,t)*(1.-smoothstep(.398,.514,t))
	var lift:=smoothstep(.076,.179,t)
	var u:=smoothstep(.19,.426,t)
	var arc:=sin(PI*u)
	var at:=(WATER-UP*.019).lerp(BOARD+SERVE,u)+UP*(.138*lift*(1.-u)+.122*arc)
	var shake:=sin(81.*t)*.009*smoothstep(.122,.161,t)*(1.-smoothstep(.206,.296,t))
	at.y+=shake
	leaves.transform=_before_scoop.interpolate_with(Transform3D(Basis(Z,.069*arc+shake*1.7),at),smoothstep(.0,.129,t))
	_hand_on_sieve(at,in_hand,.069*arc+shake*1.7)
	drops.visible=t>.127 and t<.287
	drops.position=at-UP*(.013+fmod(t*2.,.046))
	_heat(1.-smoothstep(.112,.363,t))
	if t>.079:_clink(1,"scrape",WATER,-16.)
	if t>.393:_clink(2,"plate",BOARD,-13.)
	if t>.514:_pour(t)

func _pour(t:float)->void:
	# Tip the bowl until the lip sits over the dish. The stream starts at
	# that lip and narrows on the way down. The right hand retrieves the bowl.
	var reach:=smoothstep(.514,.589,t)*(1.-smoothstep(.929,1.,t))
	var u:=smoothstep(.572,.713,t)*(1.-smoothstep(.84,.955,t))
	var tilt:=smoothstep(.678,.758,t)*(1.-smoothstep(.827,.873,t))
	var pour:=smoothstep(.702,.748,t)*(1.-smoothstep(.824,.866,t))
	var b:=Basis(Z,1.101*tilt)
	var pos:=SAUCE.lerp(BOARD+Vector3(.097,.287,.0),u)+UP*.266*sin(PI*u)
	var sweep:=.056*sin((t-.759)*36.)*tilt
	pos.z+=sweep
	cup.transform=Transform3D(b,pos)
	cup_shadow.visible=u<.033
	dressing.visible=t<.831
	dressing.transform=cup.transform*Transform3D(Basis(Z,-.124*tilt).scaled(Vector3(1.,1.-.56*smoothstep(.72,.838,t),1.)),Vector3.ZERO)
	drizzle.visible=pour>.012
	if drizzle.visible:
		var lip:=cup.transform*Vector3(-.079,.081,.0)
		var base:=BOARD+Vector3(lip.x-BOARD.x-.007,.091,sweep)
		var d:=lip-base
		var rotation:=Basis(Quaternion(UP,d.normalized()))
		drizzle.transform=Transform3D(rotation*Basis.from_scale(Vector3(pour,d.length(),pour)),base)
		if _sound<3:
			_sound=3
			h.sound("pour",global_position+BOARD)
	garnish.visible=t>.723
	var radius:=maxf(.001,smoothstep(.723,.838,t))
	garnish.scale=Vector3(radius,1.,radius)
	if t>.941:_clink(4,"plate",SAUCE,-12.)
	k._grasp(0,cup.transform*Vector3(.047,.037,.046),b*Basis(UP,-.279),reach)


func _view()->Transform3D:
	var view:Transform3D=h.player.camera.global_transform
	view.origin-=global_position
	return view

func _held()->Transform3D:
	var view:=_view()
	var axis:=view.basis.z
	var tilt:=Basis(UP,atan2(axis.x,axis.z))*Basis(X,.064+.009*sin(_clock*2.8))
	var at:=view*Vector3(.0,-.256,-.518)
	at.y=maxf(1.319,at.y+.004*cos(_clock*2.59))
	return Transform3D(tilt,at)

func _grip(xf:Transform3D,reach:float)->void:
	plate.visible=true
	plate.transform=xf
	leaves.visible=true
	leaves.transform=xf.translated_local(SERVE)
	for i in 2:
		var s:=1. if i==0 else -1.
		k._grasp(i,xf*Vector3(.152*s,.019,.037),xf.basis*Basis(UP,.34*s)*Basis(Z,.363*s),reach)

func _carry()->void:
	# Free the shared arms immediately while working at the pancake stove.
	var view:=_view()
	var inside:bool=not h.seated and not h.player.flying and not h.player.riding
	inside=inside and absf(view.origin.x)<3.63 and absf(view.origin.z)<2.52 and view.origin.y<3.
	if k.cooking or not inside:
		plate.hide()
		leaves.hide()
		if _holding and not k.cooking:_withdraw()
		_holding=false
		return
	_holding=true
	k._far=false
	_grip(_held(),1.)

func _lift(t:float)->void:
	var reach:=smoothstep(.0,.227,t)
	var u:=smoothstep(.197,.949,t)
	var xf:=Transform3D(Basis.IDENTITY,BOARD).interpolate_with(_held(),u)
	xf.origin.y+=.096*sin(PI*u)
	_grip(xf,reach)
	shadow.visible=t<.294
	if t>.19:_clink(1,"plate",BOARD,-14.)

func _serve(t:float)->void:
	var reach:=1.-smoothstep(.782,1.,t)
	var u:=smoothstep(.0,.786,t)
	var xf:=_held().interpolate_with(Transform3D(Basis(UP,PI),TABLE),u)
	xf.origin.y+=.059*sin(PI*u)
	_grip(xf,reach)
	shadow.position=TABLE+UP*.0018
	shadow.visible=t>.711
	if t>.738:_clink(1,"plate",TABLE,-10.)

func _bite(t:float)->void:
	var view:=_view()
	var grip:=smoothstep(.04,.236,t)*(1.-smoothstep(.664,.917,t))
	var pickup:=smoothstep(.226,.637,t)
	var start:=leaves.transform*_pose
	var pos:=start.origin.lerp(view*Vector3(.0,-.101,-.18),pickup)
	pos.y+=.114*sin(PI*pickup)
	var axis:=view.basis.z
	var b:=Basis(UP,atan2(axis.x,axis.z))*Basis(X,.18*pickup)
	var lift:=Basis(X,.461*pickup)
	var fork:=pos+b*Vector3(.0,.011,-.046)
	pair.transform=Transform3D(b,fork+view.basis*Vector3(.164,-.127,.028)*(1.-grip))
	pair.visible=t>.028 and t<.914
	k._grasp(0,pair.position+b*Vector3(.133,.051,.197),b*Basis(UP,-.786),grip)
	if t>.212:
		picked.transform=leaves.transform.affine_inverse()*Transform3D(lift*start.basis,pos)
		picked.visible=t<.67
	if t>.189:_clink(1,"plate",TABLE,-17.)
	if t>.622:_clink(2,"leafbite",view.origin-view.basis.z*.231,-12.)
