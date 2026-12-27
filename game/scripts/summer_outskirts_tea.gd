extends Node3D
## Open-sided tea pavilion and five small stopping places. All structural
## collision belongs to the covered bay or to the backs of the benches.
const Kit=preload("res://scripts/summer_eaves.gd")
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const SIDES:=[-1.,1.]
const HOME:=Vector3(-776.,.312,334.)
const REST:=Vector3(-3.61,.0,.943)
var h
var kit:=Kit.new()
var g:Geo
var d:Geo
var f:Geo

func build(host,paths)->void:
	h=host
	name="PineTea"
	kit.install(self,h)
	g=kit.g
	d=kit.d
	f=kit.f
	_house()
	_table(REST)
	_table(Vector3(4.14,.0,-.481))
	kit.batch("Teaware",126.,41.,24.)
	kit.finish()
	if h.has_method("zone"):
		h.zone("pine_tea",AABB(HOME+Vector3(-7.541,-.43,-4.55),Vector3(15.08,5.02,9.11)))
	h.action("south_tea",HOME+REST+U*.674,2.17,"在松荫茶舍歇脚",_tea)
	for i in paths.REST.size():_bench(i,paths.REST[i])
	_guide(Vector3(-596.4,.0,254.8),PI,"南堤林道","前行入林   ·   环线约 %.1f 公里"%(paths.cycle_length/1000.))
	_guide(Vector3(-599.1,.0,285.8),1.47,"松荫茶舍","沿林荫路至西侧岔口")
	_guide(Vector3(-773.16,.0,357.5),-.37,"松荫茶舍","往北穿过林间庭院")
	_guide(Vector3(-929.1,.0,440.6),PI,"百望山方向","沿绿道向西北行")
	kit.batch("GreenwaySigns",118.,68.,31.)
	kit.finish()

func _tea()->void:
	h.sit(HOME+REST+U*1.337,HOME+REST+Vector3(.313,.798,2.532))

func _house()->void:
	kit.begin(HOME)
	g.box("blocks",Vector3(16.23,.288,10.54),-U*.217)
	g.box("marble",Vector3(16.34,.085,10.6),-U*.086)
	g.box("flag",Vector3(16.193,.057,10.52),-U*.027)
	kit.box(-U*.212,Vector3(16.24,.424,10.523))
	kit.stairs(Vector3(.0,-.311,6.47),Vector3(.0,.0,5.21),4.18,2,false,-.348)
	kit.shade(Vector3.ZERO,8.05,5.239)
	for side:float in SIDES:
		kit.begin(Vector3.ZERO,.0 if side>0. else PI)
		for i in 5:
			var x:=3.61*(i-2)
			var post:=Vector3(x,.0,4.36)
			kit.post(post,3.837,.182,"rouge")
			kit.dougong(post+U*3.802,.749)
			if i==4:continue
			kit.beam(post+Vector3(1.805,3.638,0),3.61,.418,(i+3)%8)
			kit.queti(post+Vector3(.127,3.424,.0),1.,.821)
			kit.queti(post+Vector3(3.481,3.424,.0),-1.,.821)
			if side<0.:
				_panel(post+X*1.805,3.478)
			elif i==0 or i==3:_rest_rail(post+X*1.805,3.434)
		kit.end()
		kit.begin(Vector3.ZERO,side*PI*.5)
		for i in 3:
			var x:=(i-1)*2.18
			kit.post(Vector3(x,.0,7.22),3.821,.163,"rouge")
			kit.dougong(Vector3(x,3.802,7.22),.67)
		for i in 4:
			var step:=Vector3((i-1.5)*2.18,.0,7.22)
			kit.beam(step+U*3.629,2.18,.43,i+2)
			if i==0 or i==3:_panel(step,2.01)
			else:_rest_rail(step,2.01)
		kit.end()
	g.box("oak",Vector3(15.91,.15,9.77),U*4.188)
	g.box("pine",Vector3(16.18,.135,9.93),U*4.308)
	for j in range(-10,11):
		g.box("nut",Vector3(.126,.176,9.69),X*j*.78+U*4.064)
	for j in range(-5,6):d.box("oxblood",Vector3(15.471,.102,.09),U*4.048+Z*j*.82)
	kit.hip(U*4.293,8.942,5.967,2.739,"grey")
	kit.plaque(Vector3(.0,3.149,4.654),"松荫茶舍",2.649,.704)
	for side:float in SIDES:
		var hanging:=Vector3(side*2.854,2.681,4.48)
		_lantern(hanging)
		var woven:=Vector3(side*5.625,.0,-3.36)
		g.box("oak",Vector3(2.349,.916,1.138),woven+U*.458)
		kit.box(woven+U*.467,Vector3(2.366,.934,1.143))
		g.box("nut",Vector3(2.441,.093,1.242),woven+U*.927)
		for j in 5:
			d.box("nut",Vector3(.031,.826,.08),woven+X*(j-2.)*.575+U*.468+Z*.569)
			_caddy(woven+X*(j-2.)*.431+U*.978)
	kit.end()
	kit.batch("PineTeaHouse",655.,187.,69.)

func _panel(q:Vector3,w:float)->void:
	g.box("marble",Vector3(w,.849,.192),q+U*.423)
	g.box("stone",Vector3(w,.203,.258),q+U*.103)
	g.box("paper",Vector3(w,2.514,.113),q+U*2.072)
	kit.box(q+U*1.671,Vector3(w,3.342,.195))
	for side:float in SIDES:
		for y in [.825,.937,2.834,2.981,3.322]:
			d.box("nut",Vector3(w,.057,.084),q+U*y+Z*.101*side)
		for i in 5:
			var x:=w*(i*.25-.5)
			d.box("nut",Vector3(.067,2.491,.084),q+X*x+U*2.08+Z*.098*side)
			if i==4:continue
			for j in 3:
				var p:=q+U*1.912+X*(x+w*(j+1.)*.0625)+Z*.091*side
				f.box("oxblood",Vector3(.024,1.926,.041),p)
		for i in 8:
			f.box("oxblood",Vector3(w,.023,.033),q+U*(1.031+.232*i)+Z*.097*side)

func _rest_rail(q:Vector3,w:float)->void:
	g.box("oak",Vector3(w,.089,.468),q+Vector3(.0,.471,-.142))
	g.box("rouge",Vector3(w,.07,.137),q+U*.947+Z*.074)
	kit.box(q+U*.459-Z*.079,Vector3(w,.918,.46))
	for j in range(-2,3):
		d.box("bench",Vector3(.064,.574,.072),q+X*w*j*.197+U*.695+Z*.027,.0,.209)
	for x:float in SIDES:
		g.box("nut",Vector3(.123,.46,.27),q+X*w*.338*x+U*.222-Z*.143)

func _lantern(q:Vector3)->void:
	d.cyl("bronze",.011,.012,.691,q+U*.238,7)
	g.sphere("rouge",.253,q,1.142,20,12)
	for j in 18:
		var a:=TAU*j/18.
		var offset:=Vector3(sin(a),.0,cos(a))
		for i in 5:
			var m:=-1.032+i*.416
			var p:=q+offset*.252*cos(m)+U*.291*sin(m)
			var r:=q+offset*.252*cos(m+.416)+U*.291*sin(m+.416)
			f.cyl_between("inlay",p,r,.0063,4)
	for signum:float in SIDES:d.cyl("bronze",.113,.113,.049,q+U*(.264*signum-.024),13)
	for j in 14:
		var v:=Vector3(cos(j*.447),.0,sin(j*.447))
		d.cyl_between("red",q-U*.277+v*.018,q-U*.536+v*.047,.008,4)

func _caddy(q:Vector3)->void:
	d.cyl("patina",.138,.138,.249,q,17)
	d.cyl("bronze",.142,.143,.049,q+U*.247,17)
	d.cyl("inlay",.119,.118,.016,q+U*.292,17)
	for j in 2:f.cyl("inlay",.141,.141,.009,q+U*(.031+.176*j),17)

func _table(at:Vector3)->void:
	kit.begin(HOME+at)
	var center:=Z*.967
	g.box("oak",Vector3(1.437,.082,.717),center+U*.743)
	g.box("nut",Vector3(1.303,.124,.62),center+U*.648)
	kit.box(center+U*.417,Vector3(1.413,.834,.723))
	for signum:float in SIDES:
		for s:float in SIDES:
			var base:=center+signum*X*.593+s*Z*.259
			g.box("nut",Vector3(.089,.643,.098),base+U*.32)
			g.box("rouge",Vector3(.116,.071,.127),base+U*.045)
		var place:=Z*(.967+.967*signum)
		g.cyl("nut",.26,.254,.058,place+U*.414,22)
		kit.cylinder(place,.25,.467)
		for k in 4:
			var angle:=k*PI*.5+.749
			var offset:=Vector3(cos(angle),.0,sin(angle))
			g.cyl_between("nut",place+offset*.179,place+offset*.146+U*.434,.029,8)
	var tray:=center+U*.807
	d.box("nut",Vector3(.769,.048,.449),tray)
	for j in 14:
		f.box("oak",Vector3(.042,.012,.417),tray+U*.029+X*(j-6.5)*.052)
	for side:float in SIDES:
		var cup:=tray+U*.033+X*.202*side-Z*.083
		d.cyl("marble",.055,.034,.063,cup,16)
		f.cyl("gold",.056,.055,.005,cup+U*.061,16)
		f.cyl("oak",.049,.049,.004,cup+U*.064,16)
	var pot:=tray+U*.116+Z*.066
	d.sphere("oxblood",.107,pot,.817,17,11)
	d.cyl("nut",.069,.077,.018,pot+U*.071,16)
	d.sphere("inlay",.016,pot+U*.096,1.,10,7)
	d.cyl_between("oxblood",pot-X*.074,pot-X*.161+U*.071,.018,10)
	d.torus("oxblood",.059,.012,pot+X*.099,Basis(X,PI*.5),14,6)
	kit.end()

func _bench(i:int,row:Array)->void:
	var at:=Vector3(row[0].x,.014,row[0].y)
	var target:=Vector3(row[2].x,1.479,row[2].y)
	h.yard.model(self,"painted_wooden_bench",at,.947,row[1],-1,93.)
	h.yard.body(self,at+U*.314,Vector3(2.066,.713,.632),row[1])
	h.action("south_rest_"+str(i),at+U*.794,2.24,"在林间长椅歇脚",_sit.bind(at,target))

func _sit(at:Vector3,target:Vector3)->void:h.sit(at+U*1.356,target)

func _guide(at:Vector3,yaw:float,title:String,sub:String)->void:
	kit.begin(at,yaw)
	g.box("nut",Vector3(.117,2.248,.117),U*1.142)
	g.cyl("stone",.128,.166,.231,Vector3.ZERO,8)
	g.box("oak",Vector3(2.284,.694,.122),U*1.818)
	g.box("pine",Vector3(2.149,.591,.143),U*1.818)
	d.box("nut",Vector3(2.353,.061,.247),U*2.201)
	kit.text(U*1.923+Z*.078,title,.224,"f1e7c3")
	kit.text(U*1.657+Z*.079,sub,.092,"e8e0c1")
	kit.end()
