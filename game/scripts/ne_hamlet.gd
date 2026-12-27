extends Node3D
## Huai Xi Cun. Shared timber frames, scanned earthenware, clay tiles and trees
## with Xinghuawu, with its own streets, threshing floor and workshop.
const ORIGIN:=Vector3(-1024.,96.,-9680.)
const POT:=Vector3(-14.2,0,-11.5)
const STOOL:=Vector3(-20.9,0,-14.3)
const FAN:=Vector3(13.7,0,11.3)
const U:=Vector3.UP
const R:=Vector3.RIGHT
const Z:=Vector3.BACK
const SIGNS:=[-1.,1.]
const Architecture=preload("res://scripts/west_hamlet.gd")
var kit:=Architecture.new()
var h
var m:Dictionary
var g:Geo
var d:Geo
var rng:=RandomNumberGenerator.new()
var paddle:=Node3D.new()
var chestnuts:=Node3D.new()
var handle:=Node3D.new()
var grain:=Node3D.new()
var in_pan:=false
var turning:=false
var next_light:=0.

func install(host)->void:
	h=host
	name="Huaixi"
	position=ORIGIN
	rng.seed=19681009
	kit.name="Courts"
	add_child(kit)
	# Reuse construction routines alone. Gameplay, weather and local coordinates
	# of the old tea house must never run in this hamlet.
	kit.set_process(false)
	# This kit normally mounts these nodes on a mill and a well. Its
	# construction-only use here must not leave nodes behind at exit.
	for unused in [kit.kettle,kit.tea_level,kit.stream,kit.wheel,kit.flour,kit.reel,kit.rope,kit.pail]:
		unused.free()
	kit.hub=h
	kit.yard=h.yard
	kit.rng.seed=19860912
	kit._palette()
	m=kit.m
	for row in [["shell","6a311a"],["russet","8e4526"],["straw","bd8741"],["sage","5a6838"],["cinder","332c26"],["patina","2e514b"],["seal","a33a25"],["corn","e6a544"]]:
		kit._std(row[0],row[1])
	m.shell.roughness=.43
	m.russet.roughness=.42
	m.cinder.metallic=.33
	m.cinder.roughness=.49
	kit.add_child(kit.bodies)
	g=Geo.new(m)
	d=Geo.new(m)
	kit.g=g
	kit.d=d
	kit.sh=Geo.new(m)
	kit.grove=load("res://assets/crown/boughs.res")
	_court()
	_iron_stove()
	_threshing_floor()
	_winnower()
	_rows()
	_grove()
	kit._finish_trees()
	kit._batch(kit.sh,"Contact",118.,false)
	h.action("ne_roast",ORIGIN+POT+U*.96,2.45,"翻炒一锅山栗",_roast)
	h.action("ne_rest",ORIGIN+STOOL+U*.5,2.12,"坐在屋檐下歇一会儿",_sit)
	h.action("ne_winnow",ORIGIN+FAN+U*1.03,2.35,"摇动风车，筛一把谷子",_turn)
	_lighting()
	# Batches own the meshes now. Drop construction-only buffers.
	kit.g=null
	kit.d=null
	kit.sh=null
	g=null
	d=null

func _lighting()->void:
	var hour:float=h.main.daylight.hour
	var night:=maxf(1.-smoothstep(5.25,7.62,hour),smoothstep(16.8,19.22,hour))
	var wet:=1. if h.world.weather>=2 else .0
	for key in ["pantile","wash","soot","apron"]:
		m[key].set_shader_parameter("wet",wet)
	m.paperpane.emission_energy_multiplier=.026+.52*night
	m.ember.emission_energy_multiplier=.4+1.46*night
	m.honey.emission_energy_multiplier=.17+1.11*night
	for light in kit.warm:light.light_energy=float(light.get_meta("power"))*lerpf(.086,1.,night)
	for stack in kit.chimneys:stack.visible=(hour>5. and hour<8.7) or (hour>11.2 and hour<13.65) or (hour>16.52 and hour<20.3)

func _process(delta:float)->void:
	next_light-=delta
	if next_light>0.:return
	next_light=.48
	if h.player.camera.global_position.distance_squared_to(ORIGIN)<715.*715.:_lighting()

func _sit()->String:
	h.sit(ORIGIN+STOOL+Vector3(0,1.23,.06),ORIGIN+Vector3(-15.,1.22,-8.))
	return ""

func _begin(p:Vector3,yaw:=0.)->void:
	g.push_tr(p,yaw)
	d.push_tr(p,yaw)

func _end()->void:
	g.pop()
	d.pop()

func _pot(p:Vector3,k:float)->void:
	kit._model("detail/planter_pot_clay",p,k,.23,0,46.)
	d.cyl("dust",.47*k,.44*k,.037*k,p+U*.844*k,17)
	kit._body(p+U*(k*.5),Vector3(.78,1.,.78)*k)
	for i in 3:
		var a:=i*TAU/3.
		var b:=p+Vector3(.15*cos(a),.864,.16*sin(a))*k
		kit._model("detail/flower_gazania" if i==0 else "furniture/flower_heliophila",b,rng.randf_range(.55,.95)*k,a,i,32.)

func _woodpile(p:Vector3,yaw:float,rows:int)->void:
	_begin(p,yaw)
	for j in rows:
		for i in 9-j:
			var v:=Vector3((i-4.+.5*j)*.181,.131+.153*j,rng.randf_range(-.068,.068))
			var tip:=v+Vector3(rng.randf_range(-.033,.033),rng.randf_range(-.018,.018),.413)
			d.cyl_between("elm",v-Z*.418,tip,.092,9)
			d.cyl_between("lath",tip,tip+Z*.015,.078,9)
			if i%3==0:d.cyl_between("worn",tip+Z*.015,tip+Z*.017,.042,7)
	kit._contact(U*.042,1.16,.78)
	kit._body(U*.31,Vector3(1.58,.16*rows,.79))
	_end()

func _court()->void:
	# A gently worn stone path leads through the open double door.
	kit._patio()
	kit.get_node("RakedCourtyard").position+=Vector3(-17.,.009,-1.72)
	kit._house(-17.,-20.1,.0,6.79,3.51,1.72,3)
	kit._wall(-24.62,-13.79,15.86,1.41,PI*.5,true)
	kit._wall(-9.35,-13.79,15.86,1.15,PI*.5,true)
	kit._wall(-17.,-23.84,15.45,1.19)
	kit._wall(-22.,-5.89,5.58,1.57,0.,true)
	kit._wall(-12.,-5.89,5.55,1.57,0.,true)
	_begin(Vector3(-17.,0,-5.89))
	kit._roof(2.89,2.97,.826,1.49)
	for s:float in SIGNS:
		g.box("soot",Vector3(.792,2.96,1.63),Vector3(s*2.28,1.44,0.))
		kit._body(Vector3(s*2.28,1.45,0.),Vector3(.81,2.97,1.65))
		g.box("brickcap",Vector3(.9,.29,1.72),Vector3(s*2.28,.22,0.))
		kit._pier(s*1.71,.59,2.84,.148)
		kit._pier(s*1.71,-.59,2.84,.148)
		g.box("oxblood",Vector3(.109,2.31,1.41),Vector3(1.576*s,1.187,-.038))
		for r in range(-3,4):
			d.box("worn",Vector3(.117,2.22,.177),Vector3(1.56*s,1.18,.193*r-.054))
		for y in [.29,1.12,2.09]:
			d.box("edge",Vector3(.174,.108,1.407),Vector3(1.56*s,y,-.031))
			for j in 4:d.blob("brass",Vector3(1.468*s,y,j*.361-.586),Vector3(.025,.038,.038),9,5)
		g.box("seal",Vector3(.318,1.897,.03),Vector3(s*2.28,1.548,.828))
		kit._sign("满\n院\n金\n风\n迎\n过\n客" if s>0 else "半\n炉\n栗\n火\n照\n归\n人",Vector3(-17.+s*2.28,1.552,-5.028),.186,"f8db93")
		g.box("edge",Vector3(5.52,.27,.236),Vector3(0.,2.796,.612*s))
		h.yard._lantern(d,Vector3(s*1.39,2.135,1.087),.849)
		kit._lamp(Vector3(-17.+s*1.39,2.115,-4.693),3.54,1.163)
		d.cyl_between("wire",Vector3(s*1.39,2.79,1.087),Vector3(s*1.39,2.94,1.087),.011,6)
		g.box("rafter",Vector3(.182,.131,2.64),Vector3(1.727*s,2.855,.0))
	g.box("post",Vector3(3.33,.297,.287),Vector3(0.,2.614,.59))
	g.box("post",Vector3(2.573,.652,.126),Vector3(0.,2.706,.92))
	d.box("brass",Vector3(2.383,.568,.027),Vector3(0.,2.706,.987))
	g.box("patina",Vector3(2.341,.533,.039),Vector3(0.,2.706,1.007))
	kit._sign("栗 香 小 院",Vector3(-17.,2.706,-4.844),.347)
	g.box("paving",Vector3(3.5,.067,1.93),U*.01)
	_end()
	_pot(Vector3(-20.53,.027,-4.466),.696)
	_pot(Vector3(-13.31,.027,-4.688),.563)
	_woodpile(Vector3(-10.07,.032,-14.45),-PI*.5,5)
	kit._model("furniture/chinese_stool",STOOL+U*.032,.468,.418)
	kit._body(STOOL+U*.25,Vector3(.428,.466,.428))
	kit._model("wooden_crate_02",Vector3(-22.61,.036,-15.693),.387,.04,0)
	kit._model("garden_gloves_01",Vector3(-22.57,.441,-15.642),.067,.128)
	kit._model("wok_props/wooden_broom",Vector3(-23.95,.032,-12.366),1.483,.68)
	kit._model("wooden_ladder_02",Vector3(-11.92,.022,-16.24),2.37,.1)
	kit._model("wooden_bucket_02",Vector3(-13.01,.036,-11.481),.327,.342,0)
	kit._model("wok_props/wicker_basket_01",Vector3(-13.23,.038,-10.641),.25,.123)
	kit._tree(-22.424,-10.277,"round",1.259)
	kit._tree(-11.273,-8.15,"blossom",.793)
	kit._group("ChestnutCourt",536.,93.)

func _iron_stove()->void:
	_begin(POT)
	kit._contact(U*.047,1.137,.926)
	kit._body(U*.45,Vector3(1.043,.925,1.043))
	# Two staggered courses are cut back for the fire mouth.
	for j in 5:
		for i in 17:
			var angle:=(float(i)+.49*(j%2))*TAU/17.
			if j in [1,2] and cos(angle)>.921:continue
			angle+=rng.randf_range(-.008,.008)
			var r:=.506-.011*j
			g.box("soot" if i%3 else "brickcap",Vector3(.186-j*.004,.141,.151),Vector3(r*sin(angle),.101+.147*j,r*cos(angle)),angle)
	g.cyl("cinder",.385,.42,.671,U*.021,28)
	g.cyl("soot",.583,.585,.081,U*.735,32)
	g.cyl("cinder",.559,.58,.045,U*.808,32)
	d.cyl_between("char",Vector3(.0,.316,.196),Vector3(.0,.316,.431),.154,18)
	for i in 9:
		d.blob("ember" if i%2 else "char",Vector3(.03*(i-4),.227+.033*sin(i),.46+rng.randf()*.051),Vector3(.054,.045,.074),8,4)
	for i in 3:
		var p:=Vector3((i-1)*.1,.278,.35)
		var q:=Vector3(.17*(i-1),.186,.816+i*.024)
		d.cyl_between("elm",p,q,.053,7)
		d.cyl_between("lath",q,q+Vector3(.0,-.003,.008),.043,7)
	# Cast iron bowl and lift loops. The chestnuts follow a shallower
	# paraboloid than the actual bowl, afloat on the bed of roasting sand.
	var dishes=h.get_node("LakeHouse")
	dishes._turn(d,"cinder",U*.808,[[.001,.0],[.32,.011],[.455,.084],[.508,.19],[.491,.185],[.424,.098],[.296,.03],[.001,.027]],36)
	d.torus("cast",.504,.016,U*.995,Basis.IDENTITY,34,6)
	d.cyl("char",.417,.39,.092,U*.831,32)
	for side:float in SIGNS:
		d.torus("cast",.083,.014,Vector3(.505*side,1.013,0.),Basis(Z,-side*.38),16,7)
		d.cyl_between("steel",Vector3(.039,.89,.477*side),Vector3(.039,.923,.497*side),.016,6)
	_end()
	add_child(chestnuts)
	chestnuts.position=POT+U*.92
	var kernels:=Geo.new(m)
	for i in 79:
		var angle:=2.39996*i
		var radius:=.404*sqrt(float(i)/78.)
		var p:=Vector3(cos(angle)*radius,.013+.18*radius*radius,sin(angle)*radius)
		var s:=rng.randf_range(.034,.044)
		kernels.blob("shell" if i%3 else "russet",p,Vector3(s,s*.765,s*.924),9,5)
		var diagonal:=Vector3(cos(angle)*.019,.0,sin(angle)*.019)
		var slit:=p+U*(s*.723)
		kernels.cyl_between("meal",slit-diagonal,slit+diagonal,.0026,5)
	kit._batch(kernels,"Chestnuts",22.,true,chestnuts)
	add_child(paddle)
	paddle.position=POT+U*.979
	var spoon:=Geo.new(m)
	spoon.box("worn",Vector3(.107,.021,.19),Vector3(.0,.016,.169),.0,-.124)
	spoon.cyl_between("lath",Vector3(0,.025,.239),Vector3(0,.325,.831),.019,10)
	spoon.cyl_between("edge",Vector3(0,.262,.704),Vector3(0,.334,.846),.026,9)
	kit._batch(spoon,"ChestnutSpatula",38.,true,paddle)
	kit._vapour(POT+U*.94,.48,.72)
	kit._lamp(POT+Vector3(.0,.309,.61),1.47,1.66)
	kit._batch(g,"Range",114.)
	kit._batch(d,"RangeDetails",64.)

func _stir(t:float)->void:
	var envelope:=sin(t*PI)
	var phase:=TAU*t*3.
	paddle.rotation.y=envelope*sin(phase)*1.35
	paddle.rotation.x=-envelope*(.115+.082*cos(phase))
	chestnuts.rotation.y=.81*envelope*sin(phase-.69)
	chestnuts.position.y=.921+.019*envelope*absf(sin(phase))

func _roast()->String:
	if in_pan:return "别着急，还得再翻两下。"
	in_pan=true
	h.sound("fire",ORIGIN+POT+U*.552)
	var tw:=create_tween()
	tw.tween_method(_stir,.0,1.,3.225)
	tw.tween_callback(func():in_pan=false)
	return "栗子壳慢慢裂开，糖香混着松柴味飘了出来。"

func _winnower()->void:
	# The handle is on the lane face. The hopper feeds a sloping shoe;
	# heavy grains drop near the axle, light chaff blows past the trough.
	_begin(FAN)
	kit._body(U*.643,Vector3(2.03,1.29,1.08))
	kit._contact(U*.049,1.462,.921)
	for s:float in SIGNS:
		for t:float in SIGNS:
			var foot:=Vector3(.79*s,.036,.394*t)
			var top:=Vector3(.68*s,1.034,.312*t)
			g.cyl_between("edge",foot,top,.053,8)
			d.box("lath",Vector3(.16,.058,.142),foot)
		g.box("worn",Vector3(2.18,.106,.086),Vector3(.0,.626,s*.321))
		g.box("worn",Vector3(1.088,.099,.071),Vector3(.497,1.317,s*.327))
		for j in 6:
			d.box("rafter" if j%2 else "post",Vector3(1.115,.091,.042),Vector3(.511,.742+j*.095,s*.317))
		g.box("lath",Vector3(.084,.723,.047),Vector3(.789,.971,s*.353))
		d.box("worn",Vector3(.766,.081,.072),Vector3(.0,.398,s*.35),.0,.0,s*.507)
	g.cyl_between("worn",Vector3(-.457,1.,-.323),Vector3(-.457,1.,.323),.52,28)
	for j in 25:
		var a:=j*TAU/25.
		g.box("lath" if j%3==1 else "worn",Vector3(.136,.043,.683),Vector3(-.457-.517*sin(a),1.+.517*cos(a),.0),.0,.0,a)
	for s:float in SIGNS:
		d.torus("cinder",.54,.019,Vector3(-.457,1.,s*.237),Basis(R,PI*.5),32,6)
		d.torus("post",.488,.029,Vector3(-.457,1.,s*.346),Basis(R,PI*.5),26,6)
		d.torus("brass",.079,.021,Vector3(-.457,1.,s*.369),Basis(R,PI*.5),18,6)
		g.box("worn",Vector3(.65,.46,.031),Vector3(.562,1.57,s*.253),.0,s*(-.46))
		g.box("rafter",Vector3(.745,.061,.048),Vector3(.562,1.773,s*.366))
		g.box("worn",Vector3(.048,.46,.667),Vector3(.562+s*.274,1.573,.0),.0,.0,-s*.34)
		g.box("lath",Vector3(.06,.067,.736),Vector3(.562+s*.362,1.778,.0))
		for j in range(3):
			d.box("lath",Vector3(.819,.052,.032),Vector3(.418,.64+j*.048,.213*s),.0,.0,.376)
	d.box("meal",Vector3(.644,.047,.637),Vector3(.562,1.706,.0))
	for j in 68:
		d.blob("corn" if j%3 else "straw",Vector3(.562+rng.randf_range(-.3,.3),1.727,rng.randf_range(-.289,.289)),Vector3(.019,.008,.013),6,3)
	g.box("worn",Vector3(.819,.053,.417),Vector3(.412,.611,.0),.0,.0,.376)
	d.cyl_between("cast",Vector3(-.457,1.,-.461),Vector3(-.457,1.,.387),.042,10)
	var dishes=h.get_node("LakeHouse")
	dishes._turn(d,"bamboo",Vector3(.1,.039,-.09),[[.33,.0],[.382,.249],[.369,.249],[.309,.021],[.001,.02]],24)
	for i in 5:d.torus("rafter",.336+.009*i,.008,Vector3(.1,.071+i*.047,-.09),Basis.IDENTITY,22,5)
	d.cyl("meal",.335,.293,.126,Vector3(.1,.078,-.09),24)
	_end()
	add_child(handle)
	handle.position=FAN+Vector3(-.457,1.,-.441)
	var arm:=Geo.new(m)
	arm.cyl_between("cast",Vector3.ZERO,Vector3(.222,.132,.0),.032,7)
	arm.cyl_between("lath",Vector3(.222,.132,.0),Vector3(.222,.132,-.198),.039,9)
	arm.cyl_between("brass",Vector3(.222,.132,-.185),Vector3(.222,.132,-.204),.044,9)
	kit._batch(arm,"Crank",41.,true,handle)
	add_child(grain)
	grain.position=FAN+Vector3(.066,.212,-.072)
	var trickle:=Geo.new(m)
	for j in 84:
		trickle.blob("corn" if j%2 else "meal",Vector3(rng.randf_range(-.026,.026),rng.randf()*.29,rng.randf_range(-.081,.081)),Vector3(.004,.012,.005),6,3)
	kit._batch(trickle,"Millet",16.,false,grain)
	grain.hide()
	kit._batch(g,"ThreshingMachine",95.)
	kit._batch(d,"Sieves",60.)

func _crank(t:float)->void:
	handle.rotation.z=-TAU*6.*t
	grain.visible=t>.096 and t<.962
	grain.scale.y=.938+.121*sin(t*TAU*33.)
	grain.position.x=FAN.x+.042+.027*cos(t*TAU*17.)

func _turn()->String:
	if turning:return "筛里的谷子还没落完。"
	turning=true
	h.sound("door",ORIGIN+FAN+U)
	var tw:=create_tween()
	tw.tween_method(_crank,.0,1.,3.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():turning=false)
	return "风车转了起来，饱满的谷粒落进了竹箩。"

func _dry_rack(centre:Vector3,yaw:float,variant:int)->void:
	_begin(centre,yaw)
	kit._contact(U*.042,2.24,.584)
	kit._body(U*1.064,Vector3(3.61,2.137,.473))
	for s:float in SIGNS:
		var foot:=R*1.793*s
		g.cyl("elm",.063,.09,2.697,foot,9)
		g.cyl("brickcap",.143,.175,.236,foot,8)
		g.cyl_between("worn",foot+U*2.37,foot-R*s*.613+U*1.842,.049,8)
		d.cyl_between("bamboo",foot+U*2.49-Z*.248,foot+U*2.49+Z*.248,.05,8)
		for i in 4:d.torus("rope",.087,.012,foot+U*(2.42+i*.019),Basis.IDENTITY,11,4)
	g.cyl_between("bamboo",Vector3(-2.017,2.44,-.094),Vector3(2.017,2.44,-.094),.067,10)
	for i in 12:
		var x:=(i-5.5)*.251
		var a:=Vector3(x,2.469,-.099)
		var count:=rng.randi_range(5,9)
		var end:=a+Vector3(rng.randf_range(-.05,.05),-.425-count*.122,.154)
		d.cyl_between("rope",a,end,.007,6)
		for j in count:
			var p:=end.lerp(a,(.073+.121*j)/(.425+count*.122))
			var s:=rng.randf_range(.054,.073)
			if variant==0:
				d.blob("persimmon" if j%3 else "apricot",p,Vector3(s,s*.785,s),8,5)
				d.blob("olive",p+U*(s*.741),Vector3(.023,.011,.028),7,4)
			elif variant==1:
				p.x+=(.042 if j%2 else -.042)
				d.blob("corn" if j%3 else "meal",p,Vector3(.043,.121,.048),8,5)
				d.cyl_between("flax",p+U*.08,p+U*.139,.018,5)
			else:
				var q:=p+Vector3(.10*cos(j*1.93),-.112,.083*sin(j*1.93))
				d.cyl_between("sage",p,q.lerp(p,.681),.011,5)
				d.blob("seal" if j%3 else "oxide",q,Vector3(.033,.082,.032),7,4)
			if j==0:d.cyl_between("rope",end,end-U*.104+R*.023,.006,5)
	_end()

func _fruit_trays(p:Vector3,yaw:float)->void:
	_begin(p,yaw)
	kit._body(U*.373,Vector3(2.96,.743,.721))
	kit._contact(U*.044,1.953,.627)
	for s:float in SIGNS:
		for b:float in SIGNS:
			var foot:=Vector3(s*1.246,.024,b*.334)
			g.cyl_between("elm",foot,Vector3(foot.x,.692,foot.z*.739),.047,9)
		g.cyl_between("bamboo",Vector3(-1.563,.679,s*.239),Vector3(1.563,.679,s*.239),.061,9)
		d.cyl_between("worn",Vector3(1.221*s,.192,.334),Vector3(1.221*s,.643,-.245),.033,7)
	for i in 3:
		var hub:=Vector3((i-1)*.993,.741,.0)
		d.cyl("straw",.446,.434,.026,hub,22)
		for j in 4:d.torus("lath" if j%3==0 else "bamboo",.44+j*.006,.0115,hub+U*(.032+j*.018),Basis.IDENTITY,24,5)
		for j in 37:
			var theta:=j*2.39996
			var r:=sqrt(j/36.)*.377
			var q:=hub+Vector3(cos(theta)*r,.062+rng.randf()*.015,sin(theta)*r)
			var k:=rng.randf_range(.043,.057)
			d.blob(["seal","apricot","persimmon"][i],q,Vector3(k,k*.66,k),8,4)
	_end()

func _threshing_floor()->void:
	# Low fieldstone curb and woven baskets flank a walkable threshing yard.
	var surface:=kit.get_node("RakedCourtyard").duplicate() as MeshInstance3D
	surface.position=Vector3(16.66,.028,13.41)
	surface.rotation.y=PI
	surface.scale=Vector3(1.216,1.,1.084)
	kit.add_child(surface)
	kit._wall(26.41,13.801,15.934,.611,-1.576)
	kit._house(15.21,24.788,PI+.017,6.244,3.048,1.474,9)
	kit._house(31.669,18.868,-1.524,5.273,3.14,1.613,16)
	kit._house(38.669,7.83,3.063,5.089,2.971,1.44,7)
	kit._wall(36.74,13.17,7.342,1.02,-.031,true)
	_dry_rack(Vector3(14.188,0,15.084),PI-.042,1)
	_dry_rack(Vector3(18.964,0,15.073),PI+.026,0)
	_dry_rack(Vector3(23.577,0,9.134),-1.716,2)
	_fruit_trays(Vector3(19.773,.0,9.661),-.116)
	_fruit_trays(Vector3(9.178,.0,13.664),1.422)
	kit._model("wooden_barrels_01",Vector3(23.853,.024,13.739),.859,.061,0)
	kit._model("wooden_crate_02",Vector3(21.881,.03,12.362),.511,.174,0)
	kit._model("wooden_crate_02",Vector3(21.799,.546,12.285),.445,.293,0)
	kit._model("wok_props/wicker_basket_01",Vector3(12.162,.041,11.442),.252,.217)
	kit._model("wok_props/wooden_broom",Vector3(16.214,.035,14.884),1.447,.179)
	kit._model("watering_can_metal_01",Vector3(11.727,.018,20.411),.377,-.73)
	_pot(Vector3(8.778,.034,9.66),.587)
	_woodpile(Vector3(19.646,.009,20.091),3.184,4)
	kit._tree(23.931,6.406,"poplar",1.006)
	kit._tree(6.819,18.137,"round",1.06)
	kit._tree(25.137,18.43,"blossom",.924)
	kit._group("HarvestYard",487.,76.)

func _canopy(p:Vector3,yaw:float)->void:
	# Worn blue cloth, supported by a bamboo crossbar and two forward props.
	var transform_=Transform3D(Basis(U,yaw),p)
	_begin(p,yaw)
	for s:float in SIGNS:
		var foot:=Vector3(2.13*s,.0,.705)
		g.cyl("elm",.047,.079,2.722,foot,9)
		g.cyl("brickcap",.139,.186,.216,foot,9)
		g.cyl_between("bamboo",foot+U*2.562,foot+U*3.109-Z*2.493,.059,9)
		kit._body(foot+U*1.298,Vector3(.123,2.61,.123))
		for j in 4:d.torus("rope",.078,.008,foot+U*(2.491+.017*j),Basis.IDENTITY,9,5)
	for z in [.769,-1.68]:
		g.cyl_between("bamboo",Vector3(-2.361,2.715-.226*z,z),Vector3(2.361,2.715-.226*z,z),.05,9)
	var strip:=[]
	var seams:={}
	for i in 48:
		var x:=(i-23.5)*.095
		var line:=[]
		for j in 11:
			var t:=j*.1
			var z:=-1.709+2.622*t
			var wave:=.017*cos(4.72*x+.519*j)
			var y:=2.809-.216*z-.156*sin(t*PI)-.017*(4.72-x*x)+wave
			if j==10:y-=.211+.051*cos(x*17.1)
			line.append(transform_*Vector3(x,y,z))
		strip.append(line)
		if i%5==0:seams[i]="muslin"
	preload("res://scripts/pleated_fabric.gd").sew(d,strip,"indigo",seams)
	_end()

func _gateway()->void:
	# An incised stone by the southern road. No crossbeam over the riding line.
	var p:=Vector3(-6.92,.0,46.83)
	_begin(p,-.296)
	var xf:=g._cur()
	g.box("brickcap",Vector3(3.741,.194,1.219),U*.079)
	g.box("soot",Vector3(3.513,.447,1.013),U*.295)
	g.box("paving",Vector3(3.478,.104,1.041),U*.54)
	g.box("soot",Vector3(3.122,1.419,.873),U*1.293)
	g.box("tiled",Vector3(3.342,.117,.994),U*2.035)
	g.box("brickcap",Vector3(3.471,.118,1.112),U*2.139)
	g.cyl_between("eave",Vector3(-1.665,2.237,0),Vector3(1.665,2.237,0),.087,11)
	for j in 17:
		var x:=(j-8.)*.199
		d.cyl_between("eave",Vector3(x,2.262,0),Vector3(x,2.181,.57),.059,7)
		d.cyl_between("eave",Vector3(x,2.262,0),Vector3(x,2.181,-.57),.059,7)
	g.box("edge",Vector3(2.77,1.049,.064),Vector3(.0,1.31,.443))
	kit._sign("槐 溪 村",xf*Vector3(0,1.32,.491),.596,"dfca9b",-.296)
	kit._body(U*1.18,Vector3(3.44,2.38,1.09))
	_end()
	kit._tree(-9.722,47.729,"round",1.446)
	kit._tree(-8.11,44.119,"blossom",.772)
	kit._tree(6.328,47.944,"poplar",1.089)
	kit._tree(6.833,39.97,"poplar",.918)
	for j in 6:kit._tree(-5.766-j*.733,48.01+rng.randf_range(.0,.9),"shrub",rng.randf_range(.527,.751))

func _rows()->void:
	# The front yards face lanes. The more distant sheds turn with the slope.
	kit._house(-36.91,-11.974,.054,5.81,3.34,1.291,11)
	kit._house(-51.92,-13.17,-.117,5.572,2.789,1.65,5)
	kit._house(-45.292,-28.57,-.14,6.38,3.348,1.591,9)
	kit._house(-29.861,-34.219,1.465,5.817,2.963,1.43,7)
	kit._house(-15.726,-37.946,.051,6.528,3.149,1.721,8)
	kit._wall(-32.46,-5.54,6.118,1.121,.011)
	kit._wall(-47.214,-5.66,9.5,.983,-.09,true)
	kit._wall(-57.9,-8.332,6.226,1.237,1.474)
	kit._wall(-9.024,-30.46,10.064,1.116,1.571)
	_dry_rack(Vector3(-39.521,0,-5.119),.141,2)
	_woodpile(Vector3(-8.8,.0,-21.987),1.56,6)
	kit._group("WestOutbuildings",523.,71.)
	kit._house(10.428,-13.409,-1.508,5.636,3.441,1.49,12)
	kit._house(24.22,-11.574,-.06,6.121,3.332,1.621,1)
	kit._house(41.089,-15.669,.211,5.991,3.118,1.649,4)
	kit._house(32.139,-31.341,.076,6.415,3.174,1.721,6)
	kit._house(16.34,-36.2,-.075,6.032,2.882,1.626,8)
	kit._house(49.38,-33.756,-1.156,6.863,3.119,1.375,11)
	kit._wall(6.761,-27.583,8.27,1.322,1.573)
	kit._wall(18.923,-24.599,11.73,1.185,.026,true)
	kit._wall(39.367,-7.133,11.596,.921,.038)
	_canopy(Vector3(24.576,.0,-6.027),-.043)
	_fruit_trays(Vector3(24.567,.0,-5.702),-.043)
	_woodpile(Vector3(6.014,.0,-18.417),-1.523,4)
	_pot(Vector3(6.116,.0,-8.388),.667)
	kit._group("EastGranary",512.,73.)
	kit._house(-14.027,12.414,3.06,6.102,3.016,1.336,10)
	kit._house(-30.307,11.384,3.077,5.413,2.821,1.76,15)
	kit._house(-40.423,28.43,1.632,6.15,3.31,1.423,7)
	kit._house(-26.619,40.016,3.073,6.94,3.176,1.737,8)
	kit._house(-10.536,30.446,1.503,5.743,2.848,1.463,5)
	kit._house(12.884,39.661,-1.698,4.888,2.932,1.528,12)
	kit._house(30.587,36.258,3.084,6.493,3.318,1.89,18)
	kit._house(48.227,32.988,-1.719,6.014,3.148,1.44,17)
	kit._wall(-24.446,22.558,12.688,1.187,-.043)
	kit._wall(-29.454,27.965,9.11,1.173,1.529,true)
	kit._wall(-5.999,23.235,7.368,.898,1.563)
	kit._wall(7.074,30.77,7.986,1.364,1.587,true)
	kit._wall(25.629,46.196,12.938,1.13,.132)
	_dry_rack(Vector3(-10.874,.0,6.008),3.091,0)
	_gateway()
	kit._group("SouthApproach",564.,83.)

func _grove()->void:
	# Place trees along the back lanes and around the open courts. The axes
	# ±3.6 m around the main roads are left clear for cyclists and villagers.
	for row in [[-27.,-6.24,.894],[-29.22,-13.75,1.05],[-57.,-19.,1.14],[-42.41,-20.846,.912],[-11.765,-29.751,.953],[-22.8,-27.44,.811],[-34.,-40.,1.226],[6.183,-4.968,1.216],[16.128,-6.261,.931],[30.792,-5.915,1.047],[45.59,-6.793,.937],[19.238,-18.563,.836],[33.1,-22.71,1.023],[17.41,-31.245,.741],[6.68,-38.45,1.167],[54.13,-19.22,1.09],[-6.61,5.73,.993],[-22.728,7.39,1.064],[-39.072,9.36,.932],[-41.92,16.74,.91],[-19.436,20.51,.848],[-12.792,22.16,1.146],[-34.62,33.23,.976],[-14.58,38.81,1.117],[7.413,28.237,1.197],[30.81,7.143,.963],[27.812,30.122,.95],[54.63,16.211,1.031],[39.34,38.46,1.232]]:
		kit._tree(row[0],row[1],"round" if rng.randf()>.371 else "blossom",row[2])
	for row in [[-57.,9.,4,3],[-57.,31.,4,3],[-49.,-46.,4,3],[38.,17.7,4,2],[26.,-49.,4,2]]:
		for j in int(row[3]):
			for i in int(row[2]):
				var x:float=row[0]+i*3.632+j*.386+rng.randf_range(-.44,.43)
				var z:float=row[1]+j*3.713+rng.randf_range(-.319,.534)
				kit._tree(x,z,"blossom" if rng.randf()>.189 else "round",rng.randf_range(.616,.842))
	for s:float in SIGNS:
		for j in 20:
			var p:=(j-9.5)*5.275
			if absf(p)<5.:continue
			kit._tree(p+rng.randf_range(-1.1,1.1),s*rng.randf_range(49.86,55.9),"pine" if j%4 else "poplar",rng.randf_range(.681,1.23))
			if j%2==0:kit._tree(s*rng.randf_range(59.2,63.725),p,"round" if j%3 else "pine",rng.randf_range(.695,1.137))
	for p in [Vector3(-24.,0,-4.61),Vector3(-10.222,0,-4.763),Vector3(-6.474,0,-14.27),Vector3(-6.174,0,10.179),Vector3(6.118,0,16.46),Vector3(-31.46,0,-5.939),Vector3(7.,0,-19.211),Vector3(18.,0,-4.712),Vector3(6.71,0,-25.7),Vector3(32.371,0,-5.782),Vector3(6.233,0,21.384),Vector3(-6.714,0,28.375),Vector3(-6.919,0,38.211),Vector3(26.684,0,6.222)]:
		for i in 4:kit._tree(p.x+(.521*i-.782),p.z+rng.randf_range(-.296,.372),"shrub",rng.randf_range(.477,.874))
	var pack:=[]
	for i in [1,4,7]:kit._sprout(pack,"grass_bermuda_01",i)
	kit._sprout(pack,"detail/grass_medium_02",1)
	kit._sprout(pack,"detail/fern_02",1)
	kit._sprout(pack,"detail/flower_gazania",4)
	kit._sprout(pack,"furniture/flower_heliophila",0)
	for strip in [[-22.48,-4.976,4.291,.865],[-11.76,-4.913,4.132,.926],[-23.898,-10.81,.578,6.644],[-10.074,-9.742,.613,5.4],[-13.401,-6.448,3.61,.671],[-20.932,-6.701,4.08,.914],[6.313,9.137,1.56,9.171],[26.067,8.291,1.628,4.818],[-6.607,46.154,4.46,3.334],[-6.184,-18.998,1.241,20.531],[6.231,22.323,1.266,14.426]]:
		for j in 110:
			var x:float=strip[0]+(rng.randf()-.5)*strip[2]
			var z:float=strip[1]+(rng.randf()-.5)*strip[3]
			var k:=rng.randi_range(0,2)
			if j%8==0:k=rng.randi_range(3,6)
			var height:=rng.randf_range(.063,.161) if k<3 else rng.randf_range(.187,.425)
			var base:=.022 if absf(x+17.)<8. or x>6. and z>4. else -.004
			var tr:=Transform3D(Basis(U,rng.randf()*TAU)*Basis.from_scale(Vector3.ONE*height),Vector3(x,base,z))
			pack[k][2].append(tr*pack[k][1])
	for i in pack.size():kit._many(pack[i][0],pack[i][2],"LaneGrass"+str(i),.0,49. if i<3 else 55.)
