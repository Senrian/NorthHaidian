extends RefCounted
## Timber lift halls follow alpine.gd's pillar grid. The cable, controller,
## boarding targets and station collision posts remain owned by the lift.
const O:=Vector3(-2400.,108.,-8912.)
const FOOT:=Vector3(-2492.,108.,-8912.)
const RIDGE:=Vector3(-3016.,238.,-8912.)
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const S:=[-1.,1.]
const D:=1.849
const TELESCOPE:=Vector3(36.17,D,-10.94)
var town
var g:Geo
var d:Geo
var f:Geo

func build(t)->void:
	town=t
	g=t.g
	d=t.d
	f=t.small
	_materials(t.m)
	for high in [false,true]:
		t._begin((RIDGE if high else FOOT)-O)
		_station(high)
		_office(high)
		_tree_edge(high)
		t._batch("JadeSummitStation" if high else "VillageGondola")
		if high:
			_summit()
			_deck()
			t._batch("RidgeOverlook")
		else:
			_valley()
			t._batch("GondolaLane")
		t._end()
		t._finish(t.contact,"LiftHallContact",123.,false)
	_chalet()
	t._batch("MidSlopeChalet")
	t._finish(t.contact,"ChaletContact",132.,false)
	t.host.action("taiwoo_scope",RIDGE+TELESCOPE+U*1.213,2.534,"用望远镜看山下的小镇",t._look_downhill)

func _materials(m:Dictionary)->void:
	for opt in [["orange","ea611a",.243,.31],["piston","bac3c5",.386,.642],["enamel","fcf2da",.293,.193],["dark","22292b",.694,.031],["rubber","161a1b",.829,.02],["vinyl","39474b",.413,.033],["forest","195a4f",.52,.167],["trail","197692",.58,.19],["ochre","ecaa36",.47,.224],["berry","a13642",.57,.13]]:
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(opt[1])
		mat.roughness=opt[2]
		mat.metallic=opt[3]
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		m[opt[0]]=mat
	var padding:StandardMaterial3D=m.vinyl
	padding.albedo_texture=preload("res://assets/farm_quatrefoil_jacquard_fabric_Diffuse.jpg")
	padding.roughness=.816
	padding.uv1_scale=Vector3.ONE*1.23
	padding.uv1_triplanar=true
	var window:=StandardMaterial3D.new()
	window.albedo_color=Color(.083,.163,.186,.129)
	window.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	window.cull_mode=BaseMaterial3D.CULL_DISABLED
	window.roughness=.121
	window.metallic=.198
	m["clear"]=window

func _station(high:bool)->void:
	var side:=-1. if high else 1.
	var tone:="forest" if high else "berry"
	g.box("basalt",Vector3(14.61,.061,12.461),U*-.002)
	g.box("kerb",Vector3(13.946,.052,8.59),U*.008)
	g.box("rubber",Vector3(9.458,.024,2.134),U*.036)
	# The two moving tracks are open at both ends. The entire return wheel is
	# behind the pickup point and high enough to keep the central aisle clear.
	var hub:=X*side*1.83+U*4.191
	g.torus("dark",2.701,.139,hub,Basis.IDENTITY,42,7)
	d.torus("piston",2.705,.051,hub-U*.117,Basis.IDENTITY,42,5)
	d.torus("orange",2.601,.072,hub-U*.139,Basis.IDENTITY,42,5)
	g.cyl("metal",.581,.597,1.391,hub-U*.211,16)
	d.cyl("orange",.582,.598,.139,hub-U*.232,19)
	d.cyl("rubber",.343,.354,.088,hub-U*.312,15)
	for i in 12:
		var a:=TAU*i/12.
		var radial:=Vector3(sin(a),0.,cos(a))
		g.box("dark",Vector3(.144,.206,2.182),hub+radial*1.546,a)
		d.cyl("piston",.041,.039,.062,hub+radial*.442-U*.273,6)
	for s:float in S:
		var lane:=s*2.7
		g.cyl_between("metal",U*4.19+Z*lane,hub+Z*lane,.038,7)
		d.box("ochre",Vector3(9.364,.014,.132),Vector3(.0,.056,s*1.072))
		for i in 40:
			var at:=Vector3((i-19.5)*.231,.059,s*.857)
			d.box("vinyl",Vector3(.061,.011,.168),at,.381*s)
			d.box("dark",Vector3(.061,.011,.168),at-Z*.102*s,.381*s)
		for i in 8:
			var p:=Vector3(-side*i*.703,4.183+i*(.081 if high else .221),lane)
			g.box("dark",Vector3(.433,.311,.694),p+U*.442)
			d.cyl("rubber",.191,.191,.316,p+U*.042,16,0.,PI*.5)
			for sign_z:float in S:
				d.cyl("piston",.131,.131,.051,p+U*.171+Z*.163*sign_z,12,0.,PI*.5)
				d.cyl("orange",.07,.069,.051,p+U*.171+Z*.184*sign_z,9,0.,PI*.5)
			var hang:=(7.023-p.y)*.5
			if i%2==0:g.box("metal",Vector3(.117,2.*hang-.436,.117),p+U*(hang+.269))
		# Exterior bents, shoes, braces and rainwater leaders.
		for x:float in [-4.45,.0,4.45]:
			var post:=Vector3(x,0.,s*4.67)
			g.cyl("granite",.331,.379,.414,post-U*.081,10)
			d.box("metal",Vector3(.431,.286,.43),post+U*.432)
			g.box("tie",Vector3(.366,5.231,.367),post+U*2.922)
			d.box("metal",Vector3(.393,.206,.394),post+U*4.14)
			g.cyl_between("tie",post+U*3.59,post+U*6.282-Z*s*1.736,.163,8)
			for q:float in S:
				d.cyl("piston",.041,.041,.035,post+Vector3(.086*q,.46-.017,.224*s),6,0.,PI*.5)
				if absf(x+q*1.25)<5.321:
					g.box("tie",Vector3(2.035,.191,.204),post+Vector3(q*.68,4.721,0.),0.,0.,q*.815)
		g.box("tie",Vector3(12.531,.332,.391),Vector3(0.,5.324,4.671*s))
		g.box("tie",Vector3(12.833,.298,.307),Vector3(0.,6.846,3.21*s))
		g.box("metal",Vector3(12.441,.233,.331),Vector3(0.,7.223,2.709*s))
		g.box("shingle",Vector3(13.619,.223,7.365),Vector3(0.,7.143,3.272*s),0.,.473*s)
		g.box("fir",Vector3(13.434,.109,7.357),Vector3(0.,6.967,3.272*s),0.,.473*s)
		g.box("tie",Vector3(13.677,.361,.19),Vector3(0.,5.451,6.512*s))
		g.cyl_between("copper",Vector3(-6.839,5.472,6.64*s),Vector3(6.839,5.472,6.64*s),.092)
		for j in 21:
			var x:=(j-10.)*.637
			d.box("frame",Vector3(.118,.266,7.41),Vector3(x,6.818,s*3.297),0.,s*.473)
			d.box("metal",Vector3(.041,.042,7.398),Vector3(x,7.262,s*3.301),0.,s*.473)
		for x:float in [-4.51,.0,4.51]:
			d.box("metal",Vector3(1.239,.125,.271),Vector3(x,4.826,s*4.237))
			d.box("lamp",Vector3(1.203,.058,.214),Vector3(x,4.742,s*4.237))
		_gable(s,high,tone)
	g.box("patina",Vector3(13.764,.231,.376),U*8.851)
	town._lamp(Vector3(1.211,3.223,side*2.873),6.094,2.653)
	town._lamp(Vector3(-3.674,3.567,-side*2.849),5.611,1.97)
	# A narrow reader outside each moving envelope faces the arriving passenger.
	town._begin(Vector3(.821,0.,side*1.079),PI*.5)
	town._body(U*.754,Vector3(.353,1.511,.283))
	d.box("dark",Vector3(.279,1.331,.241),U*.712)
	d.box("piston",Vector3(.317,.791,.272),U*.462)
	d.box(tone,Vector3(.331,.573,.279),U*1.148)
	d.box("ink",Vector3(.274,.218,.041),Vector3(.0,1.244,.143))
	town._label("下行" if high else "上行",Vector3(0.,1.24,.166),.081,"ffde92")
	d.box("forest",Vector3(.179,.041,.024),Vector3(.0,1.069,.149))
	d.box("lamp",Vector3(.24,.034,.243),U*1.449)
	town._end()
	for s:float in S:
		var p:=Vector3(-2.211,2.551,s*4.388)
		g.box("plank",Vector3(4.117,1.241,.103),p)
		d.box(tone if s==side else "trail",Vector3(3.958,1.113,.042),p-Z*s*.071)
		for q:float in S:
			d.cyl("metal",.027,.027,2.216,p+X*q*1.747+U*.556,7)
		town._label(("下山  DOWN" if high else "上山  UP") if s==side else "到达  EXIT",p-Z*s*.106,.347,"fff3db",PI if s>0. else .0)

func _gable(s:float,high:bool,tone:String)->void:
	town._begin(Vector3(s*6.051,0.,0.),s*PI*.5)
	var back:=s<0. and not high
	# The low end cable rises almost 2.1 m before clearing the western eave.
	var floor_h:=6.81 if back else 5.232
	var half:=3.184 if back else 6.114
	var rise:=8.373-floor_h
	g.prism("fir",Vector3(half*2.,rise,.259),U*floor_h)
	g.box("tie",Vector3(2.*half,.258,.414),Vector3(.0,floor_h,.0))
	for side:float in S:
		g.box("tie",Vector3(7.321,.277,.398),Vector3(side*3.241,6.878,.291),0.,0.,-side*.473)
		d.box("plank",Vector3(7.482,.192,.151),Vector3(side*3.286,7.187,.746),0.,0.,-side*.473)
		d.box("copper",Vector3(7.57,.074,.149),Vector3(side*3.286,7.291,.768),0.,0.,-side*.473)
	if not back:
		for i in 11:
			var x:=(i-5.)*1.006
			var y:=3.131-absf(x)*.506
			d.box("tie",Vector3(.128,y,.194),Vector3(x,5.331+y*.5,.139))
		g.box("frame",Vector3(7.429,1.319,.261),Vector3(0.,6.124,.336))
		g.box(tone,Vector3(7.26,1.184,.096),Vector3(0.,6.124,.514))
		for k:float in S:
			d.box("brass",Vector3(7.211,.038,.042),Vector3(0.,6.123+k*.519,.571))
		town._label("玉石梁 · 山顶站" if high else "太舞 · 观光索道",Vector3(0.,6.284,.586),.496)
		town._label("YUSHILIANG     /     2160 m" if high else "THAIWOO     /     GONDOLA  4",Vector3(0.,5.871,.586),.209,"fff5d8")
		for k:float in S:
			for j in 2:
				d.box("ochre",Vector3(.084,.713,.047),Vector3(k*(2.766+j*.382),6.099,.596),.0,.0,.584*(1.-2.*j)*k)
		d.torus("copper",.482,.083,Vector3(0.,7.366,.331),Basis(X,PI*.5),22,7)
		d.cyl("dark",.471,.481,.138,Vector3(0.,7.297,.347),25,0.,PI*.5)
		for j in 7:
			var y:=(j-3.)*.106
			d.box("plank",Vector3(2.*sqrt(.433*.433-y*y),.058,.097),Vector3(0.,7.366+y,.429),.0,.27)
	town._end()

func _office(high:bool)->void:
	var sign_z:=1. if high else -1.
	var tone:="forest" if high else "berry"
	g.box("kerb",Vector3(18.721,.088,7.222),Vector3(1.231,-.029,sign_z*9.619))
	town._begin(Vector3(4.906,0.,sign_z*8.891),PI*.5)
	g.box("granite",Vector3(5.373,.96,10.391),Vector3(.0,.409,-5.194))
	g.box("fir",Vector3(5.24,3.537,10.296),Vector3(.0,2.079,-5.229))
	town._body(Vector3(.0,1.984,-5.193),Vector3(5.284,4.021,10.385))
	town._roof(2.718,10.682,3.753,1.597,"plank")
	g.box("tie",Vector3(5.814,.29,.614),Vector3(0.,2.842,.128))
	d.box("plank",Vector3(5.899,.127,1.055),Vector3(.0,2.891,.552),0.,.279)
	for s:float in S:
		g.box("tie",Vector3(.231,3.821,.27),Vector3(2.558*s,1.932,.029))
		for j in 2:
			var x:=1.181*s
			var p:=Vector3(x,1.686,.043)
			if j==0:
				d.box("dark",Vector3(1.967,1.747,.122),p)
				d.card("shop",p+Z*.077,X,U,.918,.795,Rect2(.008,.01,.484,.478))
				d.box("pane",Vector3(1.841,1.589,.021),p+Z*.136)
				d.box("metal",Vector3(1.836,.083,.168),p+Vector3(0.,.459,.094))
				d.box("tie",Vector3(.094,1.658,.084),p+Vector3(-.432,.0,.17))
				d.box("plank",Vector3(2.167,.111,.761),p+Vector3(0.,-.713,.27))
				d.box("dark",Vector3(.41,.348,.089),p+Vector3(-.327,-.521,.272),.0,-.152)
				d.cyl("brass",.052,.071,.118,p+Vector3(.594,-.672,.319),9)
				d.blob("gold",p+Vector3(.594,-.568,.319),Vector3(.091,.043,.091),10,5)
				d.box("ivory",Vector3(.282,.327,.037),p+Vector3(.229,-.521,.372))
				town._label("问询" if s<0. else "票务",p+Vector3(.229,-.499,.396),.079,"494132")
			else:
				d.box("frame",Vector3(2.126,.116,.143),p+Vector3(.0,.806,.122))
			for k:float in S:
				var side:=Vector3(2.611*s,0.,-1.871-(k+1.)*2.917)
				if j==0:
					g.box("tie",Vector3(.275,3.818,.236),side+U*1.912)
					town._begin(side-Z*1.403,s*PI*.5)
					town._window(.0,1.924,tone,true)
					town._trough(Vector3(.0,.984,.369),1.682,.357,.223,false)
					town._end()
		town._hanging(Vector3(s*2.447,2.282,.951),.511,.93)
	d.box(tone,Vector3(4.317,.632,.136),Vector3(0.,3.369,.244))
	town._label("问询处    INFORMATION" if high else "索道售票    TICKETS",Vector3(0.,3.374,.332),.273)
	town._lamp(Vector3(0.,2.691,.94),3.68,1.961)
	town._body(Vector3(0.,.503,.263),Vector3(4.381,1.021,.621))
	town._end()

func _post(p:Vector3,angle:float,items:Array)->void:
	town._begin(p,angle)
	g.cyl("frame",.081,.124,3.424,Vector3.ZERO,10)
	town._body(U*1.726,Vector3(.26,3.535,.26))
	g.cyl("brass",.139,.138,.074,U*3.415,11)
	d.cyl("granite",.165,.266,.429,Vector3.ZERO,11)
	d.cyl("piston",.129,.14,.228,U*.372,11)
	for i in items.size():
		var item:Array=items[i]
		var data:=Vector3(.0,2.992-i*.449,.181)
		var s:float=item[2]
		g.box(item[0],Vector3(2.785,.394,.113),data)
		# Real pointed fingerboard ends, edge band and a pair of metal fasteners.
		var q:=data+X*s*1.389
		for k:float in S:
			g.tri(item[0],q+Vector3(0.,.197,.056*k),q+Vector3(.277*s,.0,.056*k),q+Vector3(.0,-.197,.056*k))
			g.quad(item[0],q+Vector3(.0,k*.197,-.056),q+Vector3(.0,k*.197,.056),q+Vector3(.277*s,.0,.056),q+Vector3(.277*s,.0,-.056))
			d.cyl("piston",.023,.022,.044,data+Vector3(-s*1.282,.108*k,.055),7,.0,PI*.5)
		town._label(item[1],data+Z*.067,.183,"fff6d6")
	town._end()

func _queue(p:Vector3,count:int,step:Vector3,colour:String)->void:
	for j in count:
		var base:=p+step*j
		d.cyl("metal",.166,.209,.052,base,12)
		d.cyl("piston",.044,.054,.877,base+U*.039,10)
		d.cyl("dark",.071,.072,.177,base+U*.849,9)
		if j>0:
			d.box(colour,Vector3(step.length(),.09,.024),base-step*.5+U*.917,atan2(-step.z,step.x))
	var a:=atan2(-step.z,step.x)
	town._body(p+step*(count-1)*.5+U*.503,Vector3(step.length()*(count-1)+.163,.979,.186),a)

func _tree_edge(high:bool)->void:
	var db:=preload("res://assets/crown/boughs.res")
	var sprigs:=RandomNumberGenerator.new()
	sprigs.seed=1383 if high else 21464
	var origin:=RIDGE if high else FOOT
	var rows:={}
	var locations:=[[10.2,-19.7],[4.1,-15.6],[-6.42,-14.4],[-10.3,-7.963],[-13.7,7.3],[-7.1,16.1],[.528,17.4],[11.6,14.5],[24.2,11.63]]
	if not high:locations=[[-14.5,-6.2],[-9.1,-10.221],[9.34,-15.68],[18.15,-15.81],[-13.2,7.63],[-8.12,12.89],[-3.2,15.59],[4.71,14.54],[11.17,16.09],[19.21,15.71]]
	for j in locations.size():
		var site:=Vector3(locations[j][0],.0,locations[j][1])
		for k in 6:
			var kind:="shrub" if k!=0 else ("round" if j%4==1 else "juniper")
			var at:=site
			var scale:=sprigs.randf_range(.687,1.214)
			if k!=0:
				scale*=.783
				at+=X.rotated(U,k*1.257)*sprigs.randf_range(1.136,2.863)
				if absf(at.z)<5.:continue
			if high and at.x>12. and at.z< -7.:continue
			if town.host.world.get("north")!=null:
				at.y=town.host.world.north.height(origin.x+at.x,origin.z+at.z)-origin.y
			var key:=kind+str(j%2)
			if not rows.has(key):rows[key]=[]
			var xf:=Basis(U,sprigs.randf()*TAU)*Basis.from_scale(Vector3.ONE*scale)
			rows[key].append(g._cur()*Transform3D(xf,at-U*.074))
			if k==0:
				town._body(at+U*1.212,Vector3(.333,2.459,.327)*scale)
				town._ao(at+U*.07,1.872,1.736)
	for key:String in rows:
		var group:Array=db.get_meta(key.left(-1))[int(key.right(1))]
		town._many(group[0],rows[key],.0,128.,"LiftPines")
		town._many(group[1],rows[key],128.,647.,"LiftWoodland")

func _trail_panel()->void:
	# Path profile and lift pictograms on a timber-framed enamel panel.
	town._begin(Vector3(9.348,0.,7.156),-PI*.741)
	town._body(U*1.224,Vector3(3.621,2.518,.511))
	for s:float in S:
		var foot:=X*1.638*s
		g.box("granite",Vector3(.447,.42,.413),foot+U*.211)
		g.box("tie",Vector3(.134,2.344,.218),foot+U*1.389)
		d.box("metal",Vector3(.172,.118,.243),foot+U*.487)
	d.box("plank",Vector3(3.628,.119,.912),Vector3(0.,2.531,.0),.0,.147)
	g.box("fir",Vector3(3.311,1.776,.118),U*1.553)
	g.box("forest",Vector3(3.112,1.632,.081),Vector3(0.,1.551,.091))
	town._label("太舞观光索道    THAIWOO  •  4",Vector3(0.,2.166,.139),.159,"ffedbc")
	for j in 12:
		var a:=(j/12.-.5)*2.919
		var c:=((j+1)/12.-.5)*2.919
		var y:=1.323+.244*a+.116*sin(a*4.21)
		var h:=1.323+.244*c+.116*sin(c*4.21)
		d.quad("patina",Vector3(a,.813,.136),Vector3(c,.813,.136),Vector3(c,h,.136),Vector3(a,y,.136))
		d.quad("leaf",Vector3(a,.814,.139),Vector3(c,.814,.139),Vector3(c,h*.343+.597,.139),Vector3(a,y*.343+.597,.139))
	d.cyl_between("ivory",Vector3(-1.133,1.146,.153),Vector3(1.163,1.886,.153),.012)
	for j in 6:
		var p:=Vector3(-1.133+.4592*j,1.146+.148*j,.159)
		if j==0 or j==5:
			d.cyl("ivory",.072,.072,.014,p-U*.007,12,.0,PI*.5)
			d.cyl("orange",.051,.051,.014,p-U*.007+Z*.011,12,.0,PI*.5)
		else:
			d.cyl("dark",.008,.008,.086,p-U*.093,5)
			d.box("orange",Vector3(.142,.127,.012),p-U*.129)
			d.box("ivory",Vector3(.11,.053,.012),p-U*.111+Z*.012)
	town._label("太舞小镇",Vector3(-1.079,1.391,.164),.117)
	town._label("玉石梁",Vector3(.787,1.926,.162),.102)
	town._label("2160 m",Vector3(1.193,1.637,.164),.106)
	town._end()

func _valley()->void:
	# Join the resort's existing pavement at local X = +20 metres.
	g.box("plaza",Vector3(13.094,.054,9.633),Vector3(13.571,-.004,.0))
	g.box("kerb",Vector3(12.462,.057,7.848),Vector3(13.856,-.009,-8.686))
	g.box("kerb",Vector3(26.622,.049,7.781),Vector3(6.747,-.011,8.554))
	for s:float in S:
		g.box("basalt",Vector3(13.017,.077,.432),Vector3(13.51,-.019,s*4.822))
		town._trough(Vector3(16.983,.314,6.341*s),4.352,1.204,.587,true)
		town._trough(Vector3(12.391,.274,5.51*s),2.444,.821,.489,true)
		for x:float in [14.257,19.58]:
			var pos:=Vector3(x,.0,6.313*s)
			town._body(pos+U*1.449,Vector3(.178,2.967,.181))
			d.cyl("piston",.045,.069,4.237,pos,9)
			d.cyl("metal",.186,.241,.528,pos,9)
			d.cyl("brass",.11,.111,.058,pos+U*4.19,9)
			g.box("forest" if s>0. else "berry",Vector3(.055,2.384,.794),pos+Vector3(0.,2.974,.463*s))
			town._label("缆\n车" if s<0. else "太\n舞",pos+Vector3(.041,2.964,.462*s),.479,"fff3dc",PI*.5)
		town._chain(Vector3(14.257,4.212,6.313*s),Vector3(19.58,4.212,6.313*s),.506)
	_trail_panel()
	_queue(Vector3(5.071,.018,4.821),4,X*1.761,"berry")
	_queue(Vector3(4.341,.031,.906),4,X*1.764,"berry")
	_post(Vector3(7.31,0.,-3.744),PI*.5,[["berry","4  观光缆车  LIFT",-1.],["trail","索道票务  TICKETS",1.],["forest","山地车  BIKE",-1.]])
	for x:float in [-5.186,-1.481,2.318,6.041]:
		_bench(Vector3(x,.023,6.853),PI)
		town._trough(Vector3(x,.283,7.776),2.871,.591,.509,true)

func _bench(p:Vector3,yaw:float)->void:
	town._begin(p,yaw)
	town._body(U*.453,Vector3(1.989,.887,.591))
	for s:float in S:
		var foot:=X*s*.736
		d.box("metal",Vector3(.106,.454,.437),foot+U*.224)
		d.box("metal",Vector3(.097,.481,.097),foot+Vector3(.0,.651,-.224),0.,-.218)
		d.box("metal",Vector3(.119,.059,.528),foot+U*.407)
	for i in 4:
		d.box("plank",Vector3(2.068,.068,.115),Vector3(.0,.471,.132*(i-1.5)))
	for i in 3:d.box("fir",Vector3(2.074,.114,.061),Vector3(.0,.592+.131*i,-.183-.029*i),0.,-.216)
	town._ao(U*.011,1.536,.739)
	town._end()

func _summit()->void:
	# The northern trail is clear of the two gondola lanes. The top landing
	# remains at ground level, so walking here works even during the return trip.
	g.box("kerb",Vector3(11.495,.086,13.559),Vector3(12.801,-.025,-.49))
	g.box("basalt",Vector3(13.32,.063,10.048),Vector3(12.927,-.013,-9.173))
	g.box("plank",Vector3(2.762,.086,8.128),Vector3(11.563,-.009,-7.622))
	g.box("plank",Vector3(8.249,.093,3.147),Vector3(14.273,-.006,-12.225))
	for i in 21:
		d.box("tie",Vector3(2.749,.011,.022),Vector3(11.561,.036,-3.991-i*.321))
		d.box("tie",Vector3(.024,.011,3.129),Vector3(10.557+i*.382,.044,-12.221))
	_post(Vector3(9.261,.0,-5.121),-PI*.5,[["trail","云台步道   TRAIL",-1.],["forest","山巅望远镜   VIEW",-1.],["berry","问询处   INFO",1.]])
	_post(Vector3(13.947,.0,-9.714),-PI*.083,[["ochre","玉石梁   2160 m",1.],["forest","观景台   DECK",1.],["berry","缆车站   LIFT",-1.]])
	# Entrance monument stands on the other side of the walking aisle.
	town._begin(Vector3(12.41,0.,-.217),-PI*.5+.134)
	town._body(U*1.046,Vector3(2.174,2.162,.771))
	g.box("granite",Vector3(2.354,1.02,.826),U*.476)
	g.box("ashlar",Vector3(2.536,.14,1.046),U*.948)
	for i in 9:
		var x:=(i-4.)*.232
		var ht:=1.768+1.023*(1.-absf(x))+.339*sin(i*1.31)
		var at:=Vector3(x,ht*.5+.957,.0)
		g.box("fir" if i%3 else "plank",Vector3(.225,ht,.243),at)
		d.box("copper",Vector3(.232,.097,.252),at+U*ht*.5)
	for i in 3:
		var x:=(i-1.)*.49
		var ht:=.263 if i!=1 else .538
		g.tri("enamel",Vector3(x-.369,2.182,.147),Vector3(x,2.182+ht,.147),Vector3(x+.369,2.182,.147))
	town._label("玉 石 梁",Vector3(0.,1.871,.156),.377,"fff0c9")
	town._label("2 1 6 0  m",Vector3(0.,1.392,.154),.259,"ffcd64")
	town._label("THAIWOO",Vector3(0.,.621,.426),.213)
	town._trough(Vector3(.0,.247,.72),2.467,.575,.427,true)
	town._end()
	for i in 2:
		town._trough(Vector3(15.613,.228,-6.154-i*8.513),4.031,.87,.424,true)
		town._trough(Vector3(8.744,.266,-8.501-i*3.892),.849,3.329,.487,true)
		_bench(Vector3(15.719,.018,-7.283-i*6.357),PI*(1.-i))
		_bench(Vector3(11.164+i*3.758,.024,4.783),PI)
		town._trough(Vector3(11.163+i*3.758,.241,5.618),3.304,.793,.423,true)
	for p:Vector3 in [Vector3(9.79,0.,-3.972),Vector3(9.789,0.,-10.973),Vector3(13.314,0.,-5.741),Vector3(17.386,0.,-10.381),Vector3(17.383,0.,-14.073)]:
		d.cyl("frame",.092,.109,.671,p,9)
		d.cyl("lamp",.081,.081,.183,p+U*.667,9)
		d.cyl("metal",.031,.13,.086,p+U*.848,10)
	town._lamp(Vector3(12.257,1.982,-9.454),6.5,1.742)

func _rail(p:Vector3,q:Vector3,collide:=true)->void:
	var n:=ceili(p.distance_to(q)/1.972)
	for i in range(n+1):
		var pt:=p.lerp(q,float(i)/n)
		g.box("tie",Vector3(.132,1.213,.132),pt+U*.531)
		d.box("metal",Vector3(.157,.105,.157),pt+U*.109)
		d.box("brass",Vector3(.144,.038,.144),pt+U*1.048)
	var delta:=q-p
	var axis:=delta.normalized()
	var lateral:=axis.cross(U).normalized()
	var normal:=lateral.cross(axis).normalized()
	var tr:=Basis(axis,normal,lateral)
	var center:=(p+q)*.5
	g.box_m("plank",Vector3(delta.length()+.21,.09,.147),center+U*1.137,tr)
	for i in 4:
		var h:=U*(.221+.206*i)
		d.cyl_between("piston",p+h,q+h,.013,6)
	if collide:
		var shape:=BoxShape3D.new()
		shape.size=Vector3(delta.length()+.144,1.187,.146)
		var col:=CollisionShape3D.new()
		col.shape=shape
		col.transform=g._cur()*Transform3D(tr,center+U*.562)
		town.solids.add_child(col)

func _stairs(start:Vector3,width:float,rise:float,run:float,steps:int)->void:
	var delta:=Vector3(run,rise,.0)
	var shape:=BoxShape3D.new()
	shape.size=Vector3(delta.length()+.017,.182,width)
	var tilt:=Basis(Z,atan2(rise,run))
	var col:=CollisionShape3D.new()
	col.shape=shape
	col.transform=g._cur()*Transform3D(tilt,start+.5*delta-tilt.y*.091)
	town.solids.add_child(col)
	for i in steps:
		var pt:=start+Vector3(run*(i+.5)/steps,rise*(i+.731)/steps,.0)
		g.box("plank",Vector3(run/steps+.022,.091,width),pt-U*.045)
		d.box("tie",Vector3(.047,rise/steps+.052,width-.021),pt-X*(run*.448/steps)-U*(.5*rise/steps+.029))
		d.box("brass",Vector3(.031,.018,width-.048),pt-X*(run*.383/steps))
	for s:float in S:
		var p:=start+Z*s*width*.493
		_rail(p,p+delta)
		g.box_m("tie",Vector3(delta.length()+.014,.231,.122),p+.5*delta-U*.173,tilt)

func _deck()->void:
	var center:=Vector3(29.424,D,-12.221)
	g.box("tie",Vector3(15.486,.306,10.744),center-U*.214)
	g.box("plank",Vector3(15.448,.092,10.72),center-U*.048)
	town._body(center-U*.204,Vector3(15.485,.408,10.734))
	_stairs(Vector3(17.974,.022,-12.221),3.498,D-.022,3.741,11)
	for i in 78:
		var p:=center+X*(i-38.5)*.197
		d.box("frame",Vector3(.009,.013,10.707),p-U*.005)
	for i in 5:
		var p:=center+X*(i-2.)*3.714
		var ht:=D+.362+.279*i
		g.box("tie",Vector3(.277,.327,10.666),p-U*.494)
		for j in 3:
			var point:=p+Z*(j-1.)*4.931
			var h:=ht+(.5 if j==0 else .0)
			g.box("frame",Vector3(.33,h,.332),point-U*(.456+.5*h))
			g.box("granite",Vector3(.748,1.714,.748),point-U*(h+.708))
			for s:float in S:
				if (j==0 and s<0.) or (j==2 and s>0.):continue
				g.box("tie",Vector3(.237,.179,1.267),point+Vector3(0.,-.872,s*.521),0.,-s*.676)
	_rail(Vector3(21.786,D,-6.982),Vector3(37.061,D,-6.982))
	_rail(Vector3(37.061,D,-6.982),Vector3(37.061,D,-17.471))
	_rail(Vector3(37.061,D,-17.471),Vector3(21.786,D,-17.471))
	_rail(Vector3(21.786,D,-17.471),Vector3(21.786,D,-13.947))
	_rail(Vector3(21.786,D,-10.497),Vector3(21.786,D,-6.982))
	for i in 2:
		_bench(Vector3(26.75+i*4.033,D,-16.678),.0)
		_bench(Vector3(26.75+i*4.033,D,-7.737),PI)
		town._trough(Vector3(23.209,D+.219,-8.792-i*6.817),.825,2.197,.433,true)
	# A brass field scope and compass rose inlaid in the deck.
	var p:=Vector3(28.527,D+.016,-12.198)
	d.torus("brass",1.618,.019,p,Basis.IDENTITY,50,5)
	d.torus("brass",1.741,.013,p,Basis.IDENTITY,50,5)
	for i in 16:
		var dir:=X.rotated(U,TAU*i/16.)
		var a:=dir.cross(U)
		var r:=1.52 if i%4==0 else (1.066 if i%2==0 else .749)
		d.tri("brass",p,p+a*.219+dir*.203,p+dir*r)
		d.tri("patina",p,p+dir*r,p-a*.219+dir*.203)
		if i%4==0:
			var label:Label3D=town._label(["E","N","W","S"][i/4],p+dir*1.938,.238,"ffdeb0",-PI*.5)
			label.rotate_object_local(X,-PI*.5)
	_scope()
	# Textile windsocks over the viewing platform, held away from the camera sightline.
	for s:float in S:
		var at:=center+Vector3(6.961,.0,4.712*s)
		g.cyl("piston",.029,.062,4.201,at,9)
		d.cyl("metal",.131,.136,.587,at,12)
		d.sphere("gold",.077,at+U*4.249,1.,8,4)
		d.cyl_between("piston",at+U*4.112,at+U*4.112+X*.646,.027)
		for j in 8:
			var q:=at+Vector3(.415+.338*j,3.979-.104*j,.159*sin(j*.99))
			var next:=at+Vector3(.415+.338*(j+1),3.979-.104*(j+1),.159*sin((j+1)*.99))
			var r:=.271-.019*j
			for k in 9:
				var v:=U.rotated(X,TAU*k/9.)
				var w:=U.rotated(X,TAU*(k+1)/9.)
				d.quad("orange" if j%2==0 else "enamel",q+v*r,q+w*r,next+w*(r-.019),next+v*(r-.019))
	town._lamp(Vector3(30.227,D+2.721,-13.782),8.836,1.82)

func _scope()->void:
	town._begin(TELESCOPE)
	town._body(U*.761,Vector3(.638,1.494,.572))
	d.cyl("metal",.273,.305,.082,Vector3.ZERO,18)
	d.cyl("patina",.082,.157,1.093,U*.072,16)
	for y:float in [.096,.287,1.061]:d.cyl("brass",.168,.171,.076,U*y,17)
	for s:float in S:
		d.box("patina",Vector3(.107,.398,.072),Vector3(0.,1.264,s*.188))
		d.cyl("brass",.091,.091,.074,Vector3(.0,1.399,.22*s),13,.0,PI*.5)
	var axis:=Vector3(1.,-.242,.027).normalized()
	var p:=U*1.428
	d.cyl_between("patina",p-axis*.288,p+axis*.531,.147,23)
	d.cyl_between("brass",p-axis*.333,p-axis*.277,.162,23)
	d.cyl_between("brass",p+axis*.511,p+axis*.584,.18,23)
	d.cyl_between("glass",p+axis*.571,p+axis*.586,.151,21)
	d.cyl_between("metal",p-axis*.468,p-axis*.297,.073,14)
	d.cyl_between("rubber",p-axis*.501,p-axis*.445,.086,14)
	d.box("metal",Vector3(.081,.28,.294),Vector3(-.132,.762,.0))
	town._label("小镇\nTHAIWOO",Vector3(-.179,.774,.0),.044,"ffddb5",-PI*.5)
	town._end()

func _chalet()->void:
	# The hillside drops some 3.5 metres across the stone undercroft.
	# The western end of the terrace meets the uphill trail at local X=-8.6.
	town._begin(Vector3(-2812.,184.954,-8929.)-O)
	g.box("granite",Vector3(13.742,5.249,9.134),Vector3(.0,-1.859,-.423))
	g.box("fir",Vector3(13.701,3.729,9.105),Vector3(.0,2.318,-.426))
	town._body(Vector3(.0,.101,-.423),Vector3(13.729,8.124,9.134))
	town._begin(Z*4.149)
	town._roof(6.893,9.132,4.117,3.926,"plank")
	d.box("forest",Vector3(6.468,.716,.239),U*4.698+Z*.246)
	town._label("阿尔卑斯小屋    ALPINE CHALET",Vector3(.0,4.724,.391),.343)
	g.box("plank",Vector3(1.863,2.997,.149),Vector3(.0,1.507,.115))
	d.box("glass",Vector3(1.591,1.909,.049),Vector3(.0,1.904,.209))
	d.box("tie",Vector3(.102,2.888,.084),Vector3(.0,1.582,.238))
	g.box("frame",Vector3(13.897,.319,2.934),Vector3(.0,3.381,1.36),.0,.096)
	g.box("plank",Vector3(13.86,.217,3.683),Vector3(.0,-.109,1.741))
	town._body(Vector3(.0,-1.217,1.793),Vector3(13.776,2.434,3.61))
	for s:float in S:
		var x:=s*6.849
		g.box("tie",Vector3(.347,4.313,.241),Vector3(s*6.785,1.971,0.))
		for j in 2:
			town._window(s*(2.217+j*2.971),1.847,"forest",true)
			town._trough(Vector3(s*(2.217+j*2.971),.779,.399),1.826,.446,.237,false)
			var post:=Vector3(s*(2.251+j*4.067),.0,2.721)
			g.box("tie",Vector3(.244,3.324,.25),post+U*1.526)
			g.box("tie",Vector3(.145,.153,1.467),post+Vector3(.0,2.779,-.427),.0,.821)
			g.box("frame",Vector3(.356,4.798,.362),post-U*2.259)
			g.box("granite",Vector3(.621,1.914,.617),post-U*4.059)
			town._hanging(post+U*2.466+X*.389*s,.614,1.177)
		_bench(Vector3(4.213*s,.0,1.351),0.)
		town._begin(Vector3(x,.0,-4.671),PI*.5*s)
		for j in 3:town._window((j-1.)*2.793,1.747,"forest",true)
		town._end()
	_rail(Vector3(-6.722,.0,3.489),Vector3(6.742,.0,3.489))
	_rail(Vector3(6.742,.0,3.489),Vector3(6.742,.0,.209))
	_stairs(Vector3(-8.65,-.115,1.762),2.717,.115,1.789,2)
	town._chain(Vector3(-6.321,3.192,2.821),Vector3(6.321,3.192,2.821),.528)
	town._lamp(Vector3(.0,3.071,1.318),6.72,1.991)
	town._end()
	g.box("rust",Vector3(1.176,4.893,1.136),Vector3(3.877,5.831,-2.721))
	g.box("granite",Vector3(1.391,.258,1.456),Vector3(3.877,8.273,-2.721))
	d.cyl("copper",.291,.277,.671,Vector3(3.877,8.422,-2.721),10)
	d.cyl("copper",.059,.413,.206,Vector3(3.877,9.14,-2.721),11)
	town._end()

static func _decal(cabin:Node3D,h,words:String,pos:Vector3,angle:float,size:float,ink:String)->void:
	var label:=Label3D.new()
	label.font=h.mats.get_font("sans_bold")
	label.font_size=96
	label.pixel_size=size/96.
	label.text=words
	label.outline_size=0
	label.double_sided=false
	label.modulate=Color(ink)
	label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.position=pos
	label.rotation.y=angle
	label.visibility_range_end=48.
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cabin.add_child(label)

static func _pad(m:Geo,p:Vector3)->void:
	# Padded upholstery with curved corners and welt stitched around the edge.
	var points:=PackedVector3Array()
	for j in 4:
		var angle:=j*PI*.5
		var center:=Vector3(signf(cos(angle+.77))*.179,0.,signf(sin(angle+.77))*.177)
		for k in 4:
			var a:=angle+PI*k/6.
			points.append(center+Vector3(cos(a),0.,sin(a))*.071)
	for j in points.size():
		var a:=points[j]
		var c:=points[(j+1)%points.size()]
		m.quad("dark",p+a-U*.038,p+c-U*.038,p+c+U*.032,p+a+U*.032)
		m.quad("vinyl",p+a+U*.032,p+c+U*.032,p+c*.915+U*.073,p+a*.915+U*.073)
		m.cyl_between("rubber",p+a*.914+U*.074,p+c*.914+U*.074,.005,5)
		m.quad("vinyl",p+a*.914+U*.073,p+c*.914+U*.073,p+c*.751+U*.081,p+a*.751+U*.081)
		m.tri("vinyl",p+a*.751+U*.081,p+c*.751+U*.081,p+U*.082)
	for s:float in S:
		for j in 12:
			var x:=.033*(j-5.5)
			m.box("patina",Vector3(.018,.002,.002),p+Vector3(x,.079,s*.206))

static func _rounded_cabin(m:Dictionary)->Mesh:
	var mesh:=Geo.new(m)
	var points:=PackedVector3Array()
	for corner in 4:
		var a:=corner*PI*.5
		var mid:=a+PI*.25
		var center:=Vector3(signf(cos(mid))*.781,.0,signf(sin(mid))*.661)
		for i in 9:
			var phi:=a+i*PI/16.
			points.append(center+Vector3(cos(phi),.0,sin(phi))*.489)
	var bands:=[
		["rubber",.026,.881],["dark",.094,.944],["orange",.158,.971],
		["orange",.294,1.],["orange",.673,1.],["enamel",.743,1.],
		["dark",.799,.997],["rubber",.832,.988],["clear",2.137,.987],
		["rubber",2.164,.997],["dark",2.231,1.],["orange",2.322,1.],
		["orange",2.419,.952],["dark",2.463,.861]]
	for j in points.size():
		var a:=points[j]
		var b:=points[(j+1)%points.size()]
		for k in range(1,bands.size()):
			var lo:Array=bands[k-1]
			var hi:Array=bands[k]
			mesh.quad(hi[0],a*lo[2]+U*lo[1],b*lo[2]+U*lo[1],b*hi[2]+U*hi[1],a*hi[2]+U*hi[1])
		mesh.tri("rubber",a*.924+U*.092,b*.924+U*.092,U*.092)
		mesh.tri("dark",a*.86+U*2.461,b*.86+U*2.461,U*2.492)
		mesh.tri("vinyl",a*.971+U*2.287,b*.971+U*2.287,U*2.397)
		if j%9 in [1,7]:
			mesh.cyl_between("rubber",a*.987+U*.763,a*.987+U*2.274,.027,7)
			mesh.cyl_between("piston",a*.948+U*.762,a*.948+U*2.277,.017,7)
	for j in 22:
		mesh.box("vinyl",Vector3(1.139,.019,.018),Vector3(0.,.103,(j-10.5)*.089))
	for s:float in S:
		var side:=s*.911
		var seat:=Vector3(side,.493,.0)
		mesh.box("dark",Vector3(.452,.371,1.539),Vector3(side,.311,.0))
		for j in 3:
			var pad:=seat+Z*(j-1)*.516
			_pad(mesh,pad)
			mesh.cyl_between("rubber",pad-X*s*.237-Z*.252,pad-X*s*.237+Z*.252,.054,10)
			mesh.box("vinyl",Vector3(.108,.389,.503),pad+Vector3(s*.209,.147,.0),.0,.0,-s*.108)
			mesh.cyl_between("dark",pad+Vector3(s*.184,.321,-.249),pad+Vector3(s*.184,.321,.249),.054,10)
		# Low hand rails leave the passenger a clear view when looking downhill.
		mesh.cyl_between("piston",Vector3(1.056*s,.856,-.831),Vector3(1.056*s,.856,.831),.022)
		for k:float in S:
			mesh.cyl_between("piston",Vector3(1.056*s,.791,k*.803),Vector3(1.056*s,.856,k*.803),.022)
			mesh.box("piston",Vector3(.039,.221,.047),Vector3(k*.107,.528,1.171*s))
			mesh.cyl_between("piston",Vector3(k*.725,.739,.929*s),Vector3(k*.725,2.221,.929*s),.019)
			for h:float in [.739,2.217]:
				mesh.cyl_between("dark",Vector3(k*.725,h,.929*s),Vector3(k*.725,h,1.14*s),.029)
				mesh.sphere("rubber",.038,Vector3(k*.725,h,.929*s),1.,8,4)
		mesh.cyl_between("dark",Vector3(.0,2.182,1.126*s),Vector3(.0,.147,1.126*s),.018)
		mesh.box("rubber",Vector3(.039,.773,.032),Vector3(.0,.516,1.154*s))
		mesh.cyl_between("piston",Vector3(s*.713,2.174,-.769),Vector3(s*.713,2.174,.769),.024)
		mesh.box("rubber",Vector3(.973,.209,.026),Vector3(.0,.481,s*1.116))
		mesh.box("vinyl",Vector3(.037,.162,.928),Vector3(s*1.237,2.196,.0))
		mesh.box("orange",Vector3(.038,.023,.913),Vector3(s*1.215,2.169,.0))
		for j in 6:
			mesh.box("dark",Vector3(.022,.02,.697),Vector3(1.269*s,.278+j*.049,.0))
		mesh.cyl_between("metal",Vector3(.0,2.421,.726*s),Vector3(.0,2.703,.0),.076,10)
		mesh.cyl_between("piston",Vector3(.0,2.418,.716*s),Vector3(.0,2.442,.78*s),.103,9)
		mesh.cyl_between("piston",Vector3(.0,2.421,.726*s),Vector3(s*.74,2.429,.092),.044,7)
		mesh.box("lamp",Vector3(.798,.031,.062),Vector3(.0,2.289,s*.646))
	mesh.cyl("dark",.079,.122,1.254,U*2.547,11)
	mesh.cyl("piston",.136,.151,.142,U*2.743,12)
	mesh.cyl("piston",.123,.13,.136,U*3.437,11)
	mesh.box("dark",Vector3(.654,.116,.156),U*3.76)
	for k:float in S:
		mesh.cyl("piston",.093,.091,.271,Vector3(k*.254,3.677,.0),11,.0,PI*.5)
		mesh.box("orange",Vector3(.176,.046,.147),Vector3(k*.227,3.883,.0))
	return mesh.to_mesh()

static func dress(t,lift:Node)->void:
	if lift==null or not (lift.get("cabins") is Array):return
	# Leave boarding logic and old static bodies intact, replacing visuals only.
	for item in lift.get_children():
		if item.has_node("DouglasFirTerminal"):
			for part in item.get_children():
				if part is Label3D or part.name=="DouglasFirTerminal":part.visible=false
	var shell:=_rounded_cabin(t.m)
	for j in lift.cabins.size():
		var cabin:=lift.cabins[j] as MeshInstance3D
		if not cabin:continue
		cabin.mesh=shell
		for s:float in S:
			var a:=PI if s<0. else .0
			_decal(cabin,t.host,"THAIWOO",Vector3(.0,.493,s*1.177),a,.183,"fff1bc")
			_decal(cabin,t.host,"04 — 0"+str(j+1),Vector3(1.286*s,.611,.0),PI*.5*s,.09,"fff0ca")
			_decal(cabin,t.host,"THAIWOO    4   |   玉石梁   2160 m",Vector3(s*1.209,2.217,.0),-s*PI*.5,.046,"ffefc8")
			_decal(cabin,t.host,"请勿倚靠车门    KEEP CLEAR",Vector3(.0,.489,s*1.099),a+PI,.056,"ffc15f")
