extends Node3D
## The gates retain the original portal centres and automatic moving leaves.
## Side bays are fixed. The central route stays clear for pedestrians and e-bikes.
const Kit=preload("res://scripts/summer_eaves.gd")
const Stone=preload("res://scripts/imperial_stone.gd")
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const S:=[-1.,1.]
const PALACE:=Vector3(-604.,0.,40.)
const GARDEN:=Vector3(-224.,0.,-30.)
const HALL:=Vector3(-656.65,0.,40.)
const ISLE:=Vector3(-792.,.415,127.)
var h
var k:=Kit.new()
var g:Geo
var d:Geo
var f:Geo
var lamps:Array[OmniLight3D]=[]
var first:=-1.
var next:=.0

func install(host)->void:
	h=host
	name="EasternCourts"
	Stone.install()
	k.install(self,h)
	g=k.g
	d=k.d
	f=k.f
	_palace()
	_garden()
	_hall(false)
	_hall(true)
	k.finish()
	if h.has_method("action"):
		h.action("island_panorama",Vector3(-792,2.2,121.95),2.45,"从涵虚堂北廊望向佛香阁",_island)
		h.action("east_hall",Vector3(-651.88,2.69,40.),2.96,"在仁寿殿前停留",_audience)
	_process(.0)

func _island()->void:
	h.sit(Vector3(-792.,2.767,120.5),Vector3(-792.,22.,-1.))
	h.player.camera.fov=41.

func _audience()->void:
	h.sit(Vector3(-651.64,2.653,40.),Vector3(-659,2.814,40.))

func _process(dt:float)->void:
	next-=dt
	if next>0.:return
	next=.65
	if not h.get("main"):return
	var hour:float=h.main.daylight.hour
	var strength:=1.-smoothstep(5.14,7.09,hour)+smoothstep(16.386,18.874,hour)
	if absf(first-strength)<.015:return
	first=strength
	for lamp in lamps:
		lamp.visible=strength>.008
		lamp.light_energy=strength*.67

func _lantern(p:Vector3,size:float,light:=false)->void:
	k.repeat("FestivalLantern",Transform3D(Basis.from_scale(Vector3.ONE*size),p),_light_mesh,128.)
	if light:
		var lamp:=OmniLight3D.new()
		lamp.light_color=Color("ffb166")
		lamp.omni_range=4.58
		lamp.shadow_enabled=false
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=25.
		lamp.distance_fade_length=18.
		lamp.transform=k.g._cur()*Transform3D(Basis.IDENTITY,p-U*.62*size)
		add_child(lamp)
		lamps.append(lamp)

func _light_mesh()->Mesh:
	var part:=Geo.new(k.m)
	part.cyl_between("nut",Vector3.ZERO,-U*.284,.023,7)
	part.blob("red",-U*.66,Vector3(.392,.491,.392),20,12)
	for j in 20:
		var a:=TAU*j/20.
		var radial:=Vector3(cos(a),0.,sin(a))
		var prev:=Vector3.ZERO
		for i in 8:
			var angle:=lerpf(-1.146,1.146,i/7.)
			var p:=radial*.392*cos(angle)+U*(-.66+.489*sin(angle))
			if i:part.cyl_between("rouge",p,prev,.009,5)
			prev=p
	for i:float in [-.207,-1.114]:
		part.cyl("gold",.183,.174,.057,U*(i-.029),17)
		part.cyl("nut",.129,.143,.094,U*(i-.036),17)
	part.cyl("inlay",.038,.017,.167,-U*1.337,9)
	for j in 11:
		var dir:=Vector3(cos(TAU*j/11.),0.,sin(TAU*j/11.))
		part.cyl_between("red",dir*.023-U*1.32,dir*.071-U*(1.626+.039*sin(j)),.012,5)
	return part.to_mesh()

func _guardians(pos:Vector3,z:float,scale0:float,bronze:bool)->void:
	for side:float in S:
		var p:=pos+Z*z*side
		k.begin(p,PI*.5)
		for row in [[.044,.218,1.612,"stone"],[.238,.198,1.447,"marble"],[.59,.626,1.243,"blocks"],[.903,.134,1.514,"marble"],[1.021,.148,1.571,"stone"]]:
			g.box(row[3],Vector3(row[2],row[1],row[2]*1.072)*scale0,U*row[0]*scale0)
		for j in 4:
			k.begin(Vector3.ZERO,j*PI*.5)
			d.box("stone",Vector3(1.134,.481,.108)*scale0,Vector3(0,.585,.624)*scale0)
			for point in [-1.,1.]:
				f.box("marble",Vector3(1.068,.023,.024)*scale0,Vector3(0,.585+.2*point,.692)*scale0)
			for count in 3:
				f.box("marble",Vector3(.185,.185,.042)*scale0,Vector3((count-1)*.328,.585,.693)*scale0,0,0,PI*.25)
			k.end()
		k.shade(Vector3(0,.083,0),1.622*scale0,1.572*scale0)
		k.end()
		var base:=Transform3D(Basis(U,PI*.5+side*.108).scaled(Vector3.ONE*(1.132*scale0)),p+U*(1.089*scale0))
		Stone.one(self,base,false,Stone.palette.brass if bronze else null)

func _palace()->void:
	# Five bays on a raised stone approach. The middle portal is animated by AutoGates.
	k.begin(PALACE,PI*.5)
	g.box("blocks",Vector3(25.18,.432,6.592),U*.194)
	g.box("stone",Vector3(25.45,.154,6.23),U*.483)
	for s:float in S:
		for i in 7:
			var t:=float(i)/7.
			var rise:=.56*(1.-t)
			var run:=.585 if s>0. else .258
			var p:=Vector3(0,rise-.084,(3.+run*(i+.47))*s)
			g.box("stone",Vector3(5.22,.168,run+.02),p)
			d.box("marble",Vector3(5.246,.034,.071),p+U*.047+Z*s*(run*.5))
		for a:float in S:
			balustrade(Vector3(2.55*a,.56,2.8*s),Vector3(2.55*a,.0,7.03 if s>0. else -4.56))
	var xs:=[-11.8,-7.386,-2.547,2.547,7.386,11.8]
	for side:float in S:
		g.box("wall",Vector3(.495,5.29,4.86),Vector3(11.76*side,3.138,0))
		g.box("wall",Vector3(1.137,4.66,.61),Vector3(2.484*side,2.86,.0))
		g.box("wall",Vector3(4.478,4.75,.59),Vector3(9.275*side,2.868,.0))
		for wing:float in S:
			var x:=4.928*side+.962*wing
			g.box("rouge",Vector3(1.924,4.287,.167),Vector3(x,2.682,.0))
			for i in 9:
				for j in 5:
					f.sphere("gold",.042,Vector3(x+(j-2)*.319,1.012+i*.394,.113),1.,7,4)
			f.torus("bronze",.121,.026,Vector3(4.928*side+.27*wing,2.291,.173),Basis(X,PI*.5),20,6)
		for z:float in [-2.433,2.433]:
			g.box("red",Vector3(22.9,.341,.214),Vector3(0,5.05,z))
		var forward:=1. if side>0. else -1.
		k.begin(Vector3.ZERO,.0 if forward>0. else PI)
		for j in xs.size():
			var x:float=xs[j]
			k.post(Vector3(x,.56,2.31),5.31,.299,"red",false)
			k.dougong(Vector3(x,5.635,2.352),.857)
			if j<xs.size()-1:
				var span:float=xs[j+1]-x
				k.beam(Vector3(x+span*.5,5.416,2.37),span,.648,8+j%2,.293)
				k.queti(Vector3(x,5.07,2.362),1,.93)
				k.queti(Vector3(x+span,5.07,2.362),-1,.93)
				k.dougong(Vector3(x+.5*span,5.681,2.352),.731)
				if j==1 or j==3:_lantern(Vector3(x+span*.5,4.99,2.843),.992,side>0.)
		k.plaque(Vector3(0,5.649,2.822),"颐和园",4.01,1.345)
		k.end()
	g.box("red",Vector3(23.21,.447,5.22),Vector3(0,5.98,0))
	k.hip(Vector3(0,6.352,0),13.673,4.359,3.556,"grey")
	k.end()
	_guardians(Vector3(-599.,.0,40.),5.6,1.04,true)
	k.batch("EastPalaceGate")

func balustrade(a:Vector3,b:Vector3)->void:
	var v:=b-a
	g.box("marble",Vector3(.326,.277,v.length()),(a+b)*.5,0.,-atan2(v.y*signf(v.z),absf(v.z)))
	k.rail(a+U*.09,b+U*.09,1.581,.861)

func _garden()->void:
	k.begin(GARDEN,PI*.5)
	for side:float in S:
		g.box("wall",Vector3(2.6,5.384,4.73),Vector3(side*8.924,2.667,0))
		g.box("blocks",Vector3(2.716,.745,4.849),Vector3(side*8.924,.37,0))
		g.box("wall",Vector3(2.6,5.063,4.73),Vector3(side*3.9,2.526,0))
		g.box("blocks",Vector3(2.651,.732,4.849),Vector3(side*3.9,.363,0))
		for i in 2:
			var c:=Vector3(-6.385 if not i else 6.385,.0,.169*side)
			g.box("red",Vector3(2.47,3.68,.118),c+U*1.825)
			k.box(c+U*1.825,Vector3(2.47,3.68,.148))
			for j in 7:
				for col in 8:
					f.sphere("gold",.035,c+Vector3((col-3.5)*.265,.345+j*.482,side*.082),1.,6,4)
		k.begin(Vector3.ZERO,PI if side<0. else .0)
		var spans:=[-9.847,-4.07,4.07,9.847]
		for j in 4:
			var a:float=spans[j]
			k.post(Vector3(a,.0,2.49),5.31,.239,"red",false)
			k.dougong(Vector3(a,5.258,2.464),.779)
			if j>=3:continue
			var w:float=spans[j+1]-a
			var p:=Vector3(a+w*.5,5.037,2.48)
			k.beam(p,w,.608,1+j,.38)
			k.queti(Vector3(a,4.689,2.49),1,.991)
			k.queti(Vector3(a+w,4.689,2.49),-1,.991)
			for dx in [-.19,.19]:k.dougong(p+X*w*dx+U*.253,.718)
		k.plaque(Vector3(0.,5.294,2.927),"圆明园",4.45,1.298)
		for x:float in [-3.882,3.882]:
			_lantern(Vector3(x,4.708,3.071),1.252,side>0.)
		k.end()
	g.box("wall",Vector3(20.44,.824,4.707),U*5.536)
	for z in [-2.61,2.61]:
		g.box("jade",Vector3(20.86,.135,.593),Vector3(0,5.797,z))
	k.hip(Vector3(0,5.934,.0),11.989,4.539,2.798,"green")
	k.end()
	_guardians(Vector3(-217,0,-30),5.4,.79,false)
	k.batch("ChangchunGate")

func _hall(island:bool)->void:
	var center:=ISLE if island else HALL
	var wide:=10.1 if island else 12.47
	var depth:=4.13 if island else 5.326
	var dais:=.654 if island else .972
	var eave:=5.184 if island else 6.177
	var spans:=5 if island else 7
	var bay:=wide*2./spans
	k.begin(center,PI if island else PI*.5)
	g.box("blocks",Vector3(wide*2.+2.928,dais,depth*2.+3.648),U*dais*.5)
	g.box("stone",Vector3(wide*2.+3.02,.105,depth*2.+3.713),U*(dais-.052))
	g.box("flag",Vector3(wide*2.+2.77,.058,depth*2.+3.562),U*(dais+.015))
	k.box(U*(dais*.5),Vector3(wide*2.+3.02,dais+.072,depth*2.+3.713))
	k.stairs(Vector3(0,.0,depth+4.013),Vector3(0,dais+.036,depth+1.796),5.26,5 if island else 6,false)
	for side:float in S:
		g.box("wall",Vector3(.339,eave-.27,depth*2.-1.876),Vector3(wide*side,dais+eave*.5-.092,-.62))
		k.box(Vector3(wide*side,dais+2.274,-.62),Vector3(.428,4.55,depth*2.-1.864))
		k.begin(Vector3.ZERO,0. if side>0. else PI)
		for i in spans+1:
			var x:float=-wide+bay*i
			var p:=Vector3(x,dais,depth+.351)
			k.post(p,eave-.36,.237)
			k.dougong(p+U*(eave-.576),.761)
			if i==spans:continue
			var mid:=p+X*bay*.5
			k.beam(mid+U*(eave-1.),bay,.543,((i+3) if island else i)%8)
			k.queti(p+U*(eave-1.337),1,.855)
			k.queti(p+X*bay+U*(eave-1.337),-1,.855)
			k.dougong(mid+U*(eave-.523),.698)
			if i+1==spans/2 or i==spans/2+1:_lantern(mid+U*(eave-1.36)+Z*.412,.913,not island and side>0.)
			if i!=spans/2 or side<0.:
				k.begin(mid-Z*(1.464 if side>0. else .91))
				_lattice(bay,eave-1.151,island)
				k.end()
		k.beam(U*(dais+eave-.296)+Z*(depth+.319),2.*wide,.353,8)
		k.end()
	k.plaque(Vector3(0,dais+eave-.901,depth+.896),"涵虚堂" if island else "仁寿殿",3.47,1.017)
	for x:float in [-1.,1.]:
		for z:float in [-1.,1.]:
			k.post(Vector3(wide*.55*x,dais,.432*depth*z),eave,.273)
		_lantern(Vector3(2.31*x,dais+eave-.437,0.),.875,true)
	g.box("oxblood",Vector3(2.*wide+1.,.182,2.*depth+1.56),U*(dais+eave-.12))
	for i in spans:
		var x:float=(i-spans*.5+.5)*bay
		for j in 4:
			var z:float=(j-1.5)*depth*.429
			d.box("indigo",Vector3(bay-.116,.126,depth*.401),Vector3(x,dais+eave-.193,z))
			var rose:=Vector3(x,dais+eave-.288,z)
			d.cyl("peacock",.477,.449,.078,rose,8)
			d.torus("inlay",.421,.022,rose,Basis.IDENTITY,12,4)
	k.hip(U*(dais+eave),wide+2.572,depth+2.272,2.973 if island else 3.557,"green" if island else "grey")
	_screen(dais,depth,island)
	k.end()
	k.batch("HanxuHall" if island else "RenshouCourt")

func _lattice(w:float,height:float,island:bool)->void:
	g.box("window",Vector3(w+.012,height,.124),U*(height*.5))
	g.box("red",Vector3(w,.918,.243),U*.459)
	k.box(U*(height*.5),Vector3(w,height,.158))
	for i in 5:
		var x:=(i-2)*.25*w
		d.box("rouge",Vector3(.105,height,.164),Vector3(x,height*.5,.111))
	for y:float in [.118,.869,height-.567,height-.186]:
		d.box("red",Vector3(w,.087,.233),Vector3(0,y,.113))
	for i in 4:
		var x:=(i-1.5)*.25*w
		d.box("oxblood",Vector3(w*.203,.52,.037),Vector3(x,.482,.132))
		f.box("inlay",Vector3(w*.171,.016,.026),Vector3(x,.418,.153))
		for j in 3:
			var cx:=x+(.071*w*(j-1))
			d.box("jade" if island else "rouge",Vector3(.039,height-1.136,.056),Vector3(cx,(height+.843)*.5,.138))
		for j in 6:
			var y:=1.061+j*(height-1.37)/6.
			f.box("rouge",Vector3(.239*w,.037,.061),Vector3(x,y,.148))
			f.box("inlay",Vector3(.217,.227,.027),Vector3(x,y+.135,.147),.0,.0,PI*.25)
			f.box("nut",Vector3(.16,.17,.028),Vector3(x,y+.135,.151),.0,.0,PI*.25)

func _screen(y:float,depth:float,island:bool)->void:
	var z:=-depth*.546
	k.begin(Vector3(.0,y,z))
	for j in 5:
		var x:=(j-2)*1.014
		var v:=2.624-.137*absi(j-2)
		var p:=Vector3(x,v*.5+.181,.0)
		g.box("nut",Vector3(.988,v,.172),p)
		g.box("gold",Vector3(.921,v-.145,.094),p+Z*.091)
		g.box("pine",Vector3(.868,v-.2,.073),p+Z*.126)
		d.card("paint",p+Z*.178,X,U,.371,.631,preload("res://scripts/summer_eaves_paint.gd").region(10+j%2))
		for dx in [-.412,.412]:g.box("oak",Vector3(.105,.337,.55),Vector3(x+dx,.161,0.))
	k.box(Vector3(0,1.31,.0),Vector3(5.11,2.71,.355))
	var desk:=Vector3(0,1.049,1.31)
	g.box("oak",Vector3(3.772,.115,.881),desk)
	k.box(desk-U*.494,Vector3(3.783,1.117,.883))
	for x in [-1.64,1.64]:
		for a in [-.31,.31]:g.box("nut",Vector3(.139,1.041,.143),desk+Vector3(x,-.51,a))
	g.box("nut",Vector3(3.63,.22,.68),desk-U*.154)
	f.box("inlay",Vector3(3.607,.018,.018),desk-U*.117+Z*.354)
	if not island:
		g.cyl("bronze",.145,.194,.263,desk+U*.054,18)
		g.sphere("gold",.124,desk+U*.311,.392,14,7)
		for side:float in S:
			d.cyl("paper",.066,.064,.784,desk+Vector3(1.1*side,.117,0),13,0,0,PI*.5)
	k.end()
