extends Node3D
const Craft=preload("res://scripts/craft.gd")
const QuayHousing=preload("res://scripts/quayside_homes.gd")
var _quay:QuayHousing
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
var q:=Craft.new(self)
var w
var rng:=RandomNumberGenerator.new()
var routes:Array=[]
var nodes:Array=[]
var ground:Node3D
var flooring:RefCounted
var terrain
var alabaster:StandardMaterial3D
var lit:Array=[]
const ASPHALT:=Color("d5dbdf")
const GRANITE:=Color("eee7d8")
const SMOKE:=Color("878b8b")
const INK:=Color("27383c")
const GOLD:=Color("ffc978")
const BLOOM:=Color("fff0bc")
const REEDS:=Color("8f997c")
const WALL:=Color("a39580")
const STAIR:=Color("e5ded4")
const ORANGE:=Color("dd3d1e")
const SKYBLUE:=Color("56c5f6")
const IRON:=Color("4d5967")
func build(world):
	w=world
	rng.seed=630522
	ground=Node3D.new()
	ground.name="Peninsula"
	add_child(ground)
	flooring=Craft.new(ground)
	_peninsula()
	_north()
	nodes.append({"name":"洪崖洞 · 嘉陵江畔","pos":Vector3(-78.,7.08,-32.16),"look":Vector3(-26.,27.,15.),"desc":"沿江边看灯火。过马路到吊脚楼前，坐电梯去四楼吃小吃，或到十一楼看夜景。"})
	_south()
	_terraces()
	_bridges()
	_pier()
	_block_ends()
	flooring.finish()
	for n in ground.get_children():
		if n is GeometryInstance3D:n.layers=2
	q.finish()
	print("[Rivers] ",q.made," skyline and quay pieces ",flooring.made," foundations")
func update_time(_hour:float,dark:float):
	if alabaster:
		alabaster.emission_energy_multiplier=1.024*dark
	var damp:=1. if w.light.weather==2 else (.42 if dark>.32 else .08)
	q.time(dark,damp)
	flooring.time(dark,damp)
func stops()->Array:return nodes

func land(xa:float,xb:float,za:float,zb:float,h:float,m:="tile",tint:=GRANITE):
	# Land does not participate in reflection. Retaining and quay walls do.
	flooring.box(Vector3((xa+xb)/2.,h-1.,(za+zb)/2.),Vector3(xb-xa,2.,zb-za),tint,m,true)
func wall(a:Vector3,b:Vector3,down:float,c:=WALL,k:="wall"):
	var d:=a.distance_to(b)
	var height:=a.y-down
	var r:=Basis.looking_at(b-a)
	q.add("box",(a+b)*.5-U*(height*.5+.05),Vector3(.58,height-.1,d+.03),c,k,r)
	q.collider((a+b)*.5-U*(height*.5+.06),Vector3(.56,height-.12,d),r)
	var n:=maxi(1,roundi(d/9.))
	q.beam(a-U*.23,b-U*.23,.81,.36,GRANITE,"stone")
	for i in n:
		var pt:=a.lerp(b,float(i)/n)
		q.add("box",pt-U*(height/2.+.21),Vector3(.87,height-.42,.37),SMOKE,"wall",r,390.)
		if height>10.:
			q.add("box",pt-U*2.2,Vector3(.94,1.1,.63),Color("796e5c"),"stone",r,390.)
func stair(a:Vector3,b:Vector3,width:float,fence:=true)->void:
	var v:=b-a
	var hz:=Vector3(v.x,0.,v.z).normalized()
	var side:=hz.cross(U)
	var steps:=maxi(1,ceili(absf(v.y)/.154))
	var len:=v.dot(hz)/steps
	var rise:=absf(v.y)/steps
	var rot:=Basis.looking_at(hz)
	for j in steps:
		var p:=a.lerp(b,(j+.5)/steps)
		q.add("box",p-U*.075,Vector3(width,rise+.15,len+.009),STAIR,"stone",rot,192.)
	var ab:=a-U*.16
	var bb:=b-U*.16
	q.beam(ab,bb,width,.25,SMOKE,"wall",true)
	if fence:
		for s:float in [-1.,1.]:
			var delta:=side*(s*width*.489)
			q.rail(a+delta,b+delta,2.98,true,IRON)
			q.tube(a+delta+U*.96,b+delta+U*.96,.024,GOLD,"strip",235.)
func road(a:Vector3,b:Vector3,width:float,axis:=true):
	var len:=a.distance_to(b)
	var heading:=(b-a).normalized()
	var side:=heading.cross(U)
	var y:=U*.018
	q.beam(a+y,b+y,width,.025,ASPHALT,"road")
	for s:float in [-1.,1.]:
		for lateral:float in [width*.456,.15]:
			var v:=side*(s*lateral)+U*.035
			q.beam(a+v,b+v,.114,.009,Color("e9bd37") if lateral<1. else Color("e1e5dd"),"base",false,290.)
		if axis:
			for j in int(len/9.5):
				var pos:=a+heading*(j*9.5)+side*(s*width*.231)+U*.038
				q.beam(pos,pos+heading*4.,.143,.008,Color("eceddf"),"base",false,300.)
func lamp(p:Vector3,side:Vector3,short:=false):
	var k:=4.1 if short else 8.4
	var top:=p+U*k
	lit.append([top if short else top+side*2.+U*.28,Color("ffd390") if short else Color("ffe4ba"),8.52 if short else 22.6,6.4 if short else 22.1])
	q.tube(p,top,.078 if short else .108,IRON,"metal",345.)
	q.tube(p,p+U*.58,.184,INK,"metal",164.)
	q.tube(p+U*.53,p+U*.612,.19,GOLD,"metal",176.)
	if short:
		q.box(top,Vector3(.47,.7,.47),BLOOM,"lamp",false,0.,290.)
		for y in [-.398,.398]:
			q.box(top+U*y,Vector3(.62,.12,.62),INK,"metal",false,0.,194.)
		for a:float in [-.245,.245]:
			for b:float in [-.245,.245]:q.tube(top+Vector3(a,-.35,b),top+Vector3(a,.35,b),.019,INK,"metal",180.)
	else:
		q.tube(top-U*.4,top+side*1.55+U*.51,.075,IRON,"metal",340.)
		q.tube(top-U*1.34,top+side*1.+U*.16,.045,IRON,"metal",233.)
		q.beam(top+side*1.4+U*.52,top+side*2.68+U*.55,.43,.188,IRON,"metal",false,330.)
		q.beam(top+side*1.47+U*.429,top+side*2.5+U*.444,.35,.067,BLOOM,"lamp",false,505.)

func bench(p:Vector3,yaw:=0.):
	var r:=Basis(U,yaw)
	for x in [-.81,.81]:
		q.box(p+r*Vector3(x,.23,0),Vector3(.125,.46,.51),IRON,"metal",false,yaw,102.)
		q.box(p+r*Vector3(x,.67,.24),Vector3(.082,.46,.068),IRON,"metal",false,yaw,102.)
	for z in 5:q.box(p+r*Vector3(0,.485,(z-2)*.13),Vector3(2.12,.066,.11),Color("ddab7a"),"wood",false,yaw,117.)
	for j in 3:q.box(p+r*Vector3(0,.6+j*.132,.228),Vector3(2.12,.118,.072),Color("cc986e"),"wood",false,yaw,117.)
	q.collider(p+U*.32,Vector3(2.07,.64,.58),r)
func treebox(p:Vector3,h:=8.,kind:=0):
	q.box(p+U*.12,Vector3(2.3,.25,2.3),GRANITE,"wall",true,0.,217.)
	q.box(p+U*.259,Vector3(2.023,.035,2.023),Color("806348"),"grass",false,0.,186.)
	w.tree(p+U*.27,h,kind)
	for j in 3:
		w.tree(p+Vector3(rng.randf_range(-.82,.82),.22,rng.randf_range(-.68,.68)),rng.randf_range(.53,.98),8)
	q.collider(p+U*1.5,Vector3(.43,3.,.43))

func _peninsula():
	land(-2080,544,63,465,53)
	land(-2080,620,-36,0,7,"stone")
	land(-2080,620,536,575,7,"stone")
	land(-2080,544,465,536,7)
	land(544,620,0,536,7)
	land(620,882,96,364,16)
	land(620,882,0,96,7)
	land(620,882,364,462,7)
	land(882,1006,96,364,7,"slate")
	land(1006,1046,156,320,7,"slate")
	road(Vector3(-2080,7,-13),Vector3(609,7,-13),12.8)
	road(Vector3(-2080,53,77.),Vector3(536,53,77.),12.)
	road(Vector3(-2080,7,552.),Vector3(610,7,552.),13.)
	road(Vector3(607,7,-18.),Vector3(607,7,553.),11.)
	for x in range(-2056,592,38):
		if abs(x-190)>25:
			lamp(Vector3(x,7,-20.5),Z)
			lamp(Vector3(x,53,69.7),Z)
		if abs(x-360)>32:lamp(Vector3(x+6,7,561),-Z)
	for x in range(-2045,583,15):
		if x<544 and abs(x-190)>23 and x not in range(-460,-340) and abs(x)>136 and abs(x+1270)>178:
			treebox(Vector3(x,53,86.94),rng.randf_range(6.,11.),posmod(x,2))
		if abs(x)>142 and (x< -1480 or x> -1100) and (x> -303 or x< -490) and abs(x-190)>24 and abs(x+213.)>70:
			treebox(Vector3(x,7,-23.),rng.randf_range(7.,11.),0 if x%4 else 5)
		if abs(x-360)>34:
			treebox(Vector3(x,7,564.),rng.randf_range(6.,10.),posmod(x,2))
	for x in range(-2060,590,57):
		if x< -1250 or x> -1180:
			if abs(x-190)>24:bench(Vector3(x,7,-29))
		bench(Vector3(x,7,570),PI)
	wall(Vector3(-2080,7,-36),Vector3(620,7,-36),-3.)
	for spans in [[-2080,-1240],[-1190,-218],[-202,620]]:
		q.rail(Vector3(spans[0],7,-35.68),Vector3(spans[1],7,-35.68),3.)
	wall(Vector3(-2080,7,575),Vector3(620,7,575),-3.)
	q.rail(Vector3(-2080,7,574.67),Vector3(620,7,574.67),3.)
	var edges:=[Vector2(620,-36),Vector2(620,0),Vector2(882,0),Vector2(882,96),Vector2(1006,96),Vector2(1006,156),Vector2(1046,156),Vector2(1046,320),Vector2(1006,320),Vector2(1006,364),Vector2(882,364),Vector2(882,462),Vector2(620,462),Vector2(620,575)]
	for j in edges.size()-1:
		if ResourceLoader.exists("res://scripts/riverbank.gd") and not "--omit-riverbank" in w.args:break
		var a:=Vector3(edges[j].x,7,edges[j].y)
		var b:=Vector3(edges[j+1].x,7,edges[j+1].y)
		wall(a,b,-2.,Color("c0af95"),"mason")
		q.rail(a,b)
	for h in [96.,364.]:
		var zsign:float=signf(200.-h)
		for row in [[620,709],[739,831],[849,882]]:
			var a:=Vector3(row[0],16,h)
			var b:=Vector3(row[1],16,h)
			wall(a,b,6.6)
			q.rail(a,b)
		for span in [[724.,30.],[840.,18.]]:
			stair(Vector3(span[0],7,h-zsign*24.),Vector3(span[0],16.08,h),span[1])
	for side in [[620.,1.],[882.,-1.]]:
		for span in [[96.,206.],[238.,364.]]:
			var a:=Vector3(side[0],16,span[0])
			var b:=Vector3(side[0],16,span[1])
			wall(a,b,6.7)
			q.rail(a,b)
		stair(Vector3(side[0]-21*side[1],7,222),Vector3(side[0],16.04,222),32.)
	for j in range(0,13):
		var x:=644.+j*19.
		if absf(x-724)>23.:
			treebox(Vector3(x,7,47.),rng.randf_range(6.,11.))
			treebox(Vector3(x,7,417.),rng.randf_range(6.,11.))
	for x in [928.,975.]:
		for z in [133,163,269,298,332]:
			treebox(Vector3(x,7,z),8.1)
			bench(Vector3(x+2.5,7,z+2.),-PI*.5)
	nodes.append({"name":"朝天门 · 两江交汇","pos":Vector3(1079.85,7.08,251.3),"look":Vector3(1545.,48.,216.),"desc":"走到码头前端，看嘉陵江与长江合流。转身可以望见来福士空中连廊。"})

func _north():
	land(-2220,1860,-1390,-460,23,"tile",Color("cee0de"))
	land(-2220,1860,-460,-380,7,"stone")
	wall(Vector3(-2220,7,-380),Vector3(1860,7,-380),-3.)
	for pair in [[-2220.,-51.],[-34.,1495.],[1600.,1860.]]:q.rail(Vector3(pair[0],7,-380.46),Vector3(pair[1],7,-380.46),3.4)
	for pair in [[-2220.,-316.],[-304.,-8.],[8.,312.],[328.,924.],[938.,1860.]]:
		var a:=Vector3(pair[0],23,-460)
		var b:=Vector3(pair[1],23,-460)
		wall(a,b,6.45,Color("b2af99"),"mason")
		if pair[0]<190 and pair[1]>190:
			q.rail(a,Vector3(174,23,-460.))
			q.rail(Vector3(206,23,-460.),b)
		else:q.rail(a,b,2.97)
	for x in [-310.,0.,320.,931.]:
		stair(Vector3(x,7,-421.),Vector3(x,23.08,-460.),12.)
		for s:float in [-1.,1.]:
			lamp(Vector3(x+s*8.6,7,-425.),-Z,true)
			lamp(Vector3(x+s*8.6,23,-464.),Z,true)
	for x in range(-2133,1800,23):
		if x>=1479 and x<=1604:continue
		if mini(absi(x),mini(absi(x-320),absi(x-190)))>21 and absi(x+310)>22 and absi(x-930)>20:
			w.tree(Vector3(x,7,-444.),rng.randf_range(8.2,16.),posmod(x,2))
			w.tree(Vector3(x+5.,7,-453.),rng.randf_range(10.,15.),5)
			w.tree(Vector3(x+11.,7,-451.),rng.randf_range(6.,12.),1)
			for j in 6:
				w.tree(Vector3(x+j*3.4,7.,-439.+rng.randf_range(-4.,.1)),rng.randf_range(1.2,2.7),8)
		if x>89 or x< -93:
			if abs(x-190)>23:treebox(Vector3(x,7,-415.),rng.randf_range(5.6,10.),4 if x%3==0 else 1)
		if x%2 and absf(x+42)>14:
			lamp(Vector3(x,7,-389.),Z,true)
			bench(Vector3(x+3.,7,-389.),PI)
	for j in range(-130,130,6):
		var p:=Vector3(j,7,-383.8)
		if absf(j+42)<10.:continue
		q.tube(p-U*.03,p+U*.08,.12,GOLD,"glow",260.)
	nodes.append({"name":"江北嘴 · 江滩观景","pos":Vector3(31.,7.07,-388.),"look":Vector3(48.,43.,3.),"desc":"隔江望向洪崖洞与千厮门大桥。沿江往西游走，在双江码头可乘观光船。"})
func _south():
	land(-2280,1910,1000,1115,7,"stone")
	land(-2280,1910,1115,1170,42,"tile")
	q.box(Vector3(132.5,23.53,1116.),Vector3(362.,33.,1.73),Color("918b7b"),"mason")
	wall(Vector3(-2280,7,1000),Vector3(1910,7,1000),-3.)
	for pair in [[-2280.,475.],[491.,1495.],[1600.,1910.]]:
		q.rail(Vector3(pair[0],7,1000.48),Vector3(pair[1],7,1000.48))
	for pair in [[-2280.,-128.],[-110.,-48.],[313.,369.],[392.,912.],[930.,1910.]]:
		var a:=Vector3(pair[0],42,1115.)
		var b:=Vector3(pair[1],42,1115.)
		wall(a,b,6.3,Color("c1b49d"),"mason")
		if a.x<539 and b.x>539:
			q.rail(a,Vector3(523,42,1115))
			q.rail(Vector3(555,42,1115),b)
		else:q.rail(a,b)
	for x in [-119.,380.5,921.]:
		q.box(Vector3(x,24.5,1115.7),Vector3(20.,34.6,1.26),Color("898175"),"mason")
		stair(Vector3(x,7,1036),Vector3(x,42.073,1115),18.)
		for s:float in [-1.,1.]:
			lamp(Vector3(x+12.*s,7,1036),Z,true)
			lamp(Vector3(x+12.*s,42,1117),-Z,true)
	for x in range(-2221,1812,17):
		if x>=1479 and x<=1604:continue
		var near:=minf(absf(float(x)-380.),minf(absf(float(x)-921.),absf(float(x)+119.)))
		if x%2==0:
			if near>25.:lamp(Vector3(x,7,1014.),-Z)
			if absf(float(x)-484.)>20.:bench(Vector3(x-1,7,1008))
		if near>26. and (x<250 or x>590):
			treebox(Vector3(x,7,1026.),rng.randf_range(8.,14.),5 if x%6==0 else 1)
			if x>=-61 and x<=313:continue
			for j in 3:
				w.tree(Vector3(x+j*4.,7,1108.+rng.randf_range(-4.,3.)),rng.randf_range(11.,20.),0)
	for a in [[-2220,-132],[-106,363],[398,909],[933,1900]]:road(Vector3(a[0],7,1054.),Vector3(a[1],7,1054.),14.6)
	nodes.append({"name":"南滨路 · 长江夜色","pos":Vector3(431.,7.08,1005.),"look":Vector3(185.,95.,415.),"desc":"隔江是渝中半岛，头顶有索道红色轿厢。走近下游的浮台可体验垂钓。"})
func _terraces():
	# The urban cliff is split at the rail stations and the Hongya terraces.
	_quay=QuayHousing.new()
	add_child(_quay)
	_quay.start(self,w)
	for out in [[-2080.,-1470.],[-1110.,-490.],[-310.,-130.],[130.,544.]]:
		var a:float=out[0]
		var b:float=out[1]
		land(a,b,0.,63.,7.,"tile")
		var stair_x:float=-210. if a==-310. else (369. if a==130. else (-734. if a==-1110. else -1712.))
		_quay.axis_x=stair_x
		var cut:float=stair_x-4.2
		for row in [[a,cut],[stair_x+4.2,b]]:
			var x1:float=row[0]
			var x2:float=row[1]
			var left:=Vector3(x1,53,63.)
			var right:=Vector3(x2,53,63.)
			wall(left,right,6.4,Color("a79d84"),"mason")
			if x1<190. and x2>190.:
				q.rail(left,Vector3(174.,53,63.),3.)
				q.rail(Vector3(206.,53,63.),right,3.)
			else:q.rail(left,right,3.)
			var x:=x1+9.
			while x<x2-8.:
				if absf(x-190.)>27.:
					var h:=rng.randf_range(17.,35.)
					mesa(Vector3(x,7,28.),h)
					for k in 9:
						var p:=Vector3(x+rng.randf_range(-7.,7.),7.,rng.randf_range(44.,60.))
						_quay.plant(p,rng.randf_range(19.,43.))
				x+=21.
		var low:=Vector3(stair_x,7.,6.)
		var high:=Vector3(stair_x,53.04,63.)
		q.box(Vector3(stair_x,29.53,63.57),Vector3(9.26,46.,1.03),Color("967d65"),"mason")
		_quay.lane(stair_x,low,high)
	_quay.finish()
	for pair in [[-2080.,-982.],[-965.,-254.],[-238.,344.],[372.,544.]]:
		var a:=Vector3(pair[0],53,465)
		var b:=Vector3(pair[1],53,465)
		wall(a,b,6.56,SMOKE,"mason")
		if a.x< -827. and b.x> -546.:
			q.rail(a,Vector3(-827.,53,465))
			q.rail(Vector3(-546.,53,465),b)
		else:q.rail(a,Vector3(523,53,465) if b.x>539 else b)
	for x in [-974.,-246.,358.]:
		q.box(Vector3(x,29.5,464.16),Vector3(28.,46.8,1.12),Color("897e68"),"mason")
		stair(Vector3(x,7.,535.),Vector3(x,53.08,465.),15.)
	for z in [[63.,272.],[298.,465.]]:
		wall(Vector3(544.,53.,z[0]),Vector3(544.,53.,z[1]),6.72)
		q.rail(Vector3(544.,53.,z[0]),Vector3(544.,53.,z[1]))
	stair(Vector3(603.,7.,285.),Vector3(544.,53.08,285.),26.)
	for x in range(-2060,541,16):
		if x>=380 and x<=517 or x>=-841 and x<=-535:continue
		if minf(absf(x+246.),minf(absf(x+974.),absf(x-358.)))<24.:continue
		for k in 4:
			var p:=Vector3(x+rng.randf_range(-5.,7.),7.,rng.randf_range(468.,490.))
			w.tree(p,rng.randf_range(24.,45.),5 if k==1 else 3)
		w.tree(Vector3(x,7,526),rng.randf_range(7.,14.),0)
		if x%3==0:lamp(Vector3(x,7,538),Z)
	nodes.append({"name":"崖线 · 临江天梯","pos":Vector3(-210,53.09,63.93),"look":Vector3(-209.,0.,-23.),"desc":"顺着老居民楼间的石梯下行，经过盖碗茶摊和冒着热气的蒸笼，再往下就是嘉陵江边的游船码头。"})
func mesa(p:Vector3,h:float):
	var tint:=Color("cdb7a1").darkened(rng.randf_range(.0,.34))
	var fr:=int(h/3.13)
	if p.z<63. and _quay:
		# Keep the same light sample and shop seed sequence as the south-bank
		# row. Added details use the housing batch's own independent stream.
		var lights:=PackedByteArray()
		for i in (fr-1)*5:lights.append(int(rng.randf()<.39))
		_quay.home(p,h,tint,lights,rng.randi())
		return
	var base:=p-Z*6.1
	q.box(p+U*h*.5,Vector3(17.,h,12.),tint,"white",true)
	q.box(p+U*(h+.12),Vector3(17.56,.29,12.59),SMOKE,"wall")
	q.box(p+Vector3(1.,h+1.3,2.),Vector3(5.3,2.6,5.2),Color("968777"),"brick")
	q.tube(p+U*h,p+U*(h+2.87),.047,IRON)
	for j in range(1,fr):
		var pt:=base+U*(j*3.13+1.3)
		for i in range(-2,3):
			var u:=pt+X*i*3.22
			var lit:=rng.randf()<.39
			q.box(u,Vector3(2.11,1.74,.23),Color("ffd494") if lit else Color("42515b"),"window" if lit else "glass")
			q.box(u-Z*.13,Vector3(.065,1.74,.09),SMOKE,"metal",false,0.,210.)
			q.box(u-Z*.13+U*.31,Vector3(2.11,.06,.09),INK,"metal",false,0.,189.)
			if i==0 or (i==2 and j%2==0):
				q.box(u-U*1.25-Z*.32,Vector3(1.,.57,.67),GRANITE,"wall",false,0.,273.)
				q.tube(u-U*1.25-Z*.65,u-U*1.25-Z*.72,.228,SMOKE,"metal",128.)
		q.box(pt-U*1.26-Z*.24,Vector3(17.1,.12,.98),SMOKE,"wall",false,0.,420.)
	q.tube(base-X*7.8+U*.3,base-X*7.8+U*(h-.2),.102,Color("958b7f"),"metal",217.)
	var palette:=[Color("0c5449"),Color("953024"),Color("634d32"),Color("235472")]
	var text:=["山 城 小 面","老 街 茶 馆","两 江 面 庄","巷 子 豆 花","百 货 便 利","江 畔 书 店","小 院 火 锅","老 灶 烤 鱼","糍 粑 冰 粉","花 椒 抄 手"]
	var n:=rng.randi()%text.size()
	q.box(base+U*3.8-Z*.51,Vector3(16.7,1.22,.72),palette[n%palette.size()],"paint")
	q.signboard(text[n],base+U*3.82-Z*.89,PI,.72,BLOOM,true,96.)
	q.box(base+U*2.97-Z*1.5,Vector3(16.8,.12,3.58),palette[(n+2)%4],"base")
	for i in range(-2,3):
		var a:=base+U*1.46+X*i*3.18
		q.box(a,Vector3(2.97,2.83,.24),Color("876a46") if i%2 else Color("465155"),"window" if i%2 else "glass",false,0.,170.)
		for s:float in [-1.,1.]:
			q.box(a+X*s*.65-Z*.154,Vector3(.08,2.83,.14),INK,"metal",false,0.,95.)
		q.box(a+U*1.34-Z*.68,Vector3(2.36,.09,.23),GOLD,"strip",false,0.,170.)

func _bridges():
	_crossing(Vector3(190,53,63.36),Vector3(190,23,-460.36),[-307.],"千厮门嘉陵江大桥",true)
	_crossing(Vector3(539.,53,464.92),Vector3(539.,42,1115.2),[637.,951.],"东水门长江大桥",false)
	nodes.append({"name":"千厮门大桥 · 江上","pos":Vector3(177.62,43.215,-109.),"look":Vector3(-36.,42.,29.),"desc":"从桥西步道看山城夜色。右手边是江北嘴，左手边是灯光层叠的吊脚楼。"})
	nodes.append({"name":"东水门大桥 · 看索道","pos":Vector3(526.,49.34,690.),"look":Vector3(360.,66.,656.),"desc":"越过长江的钢索旁是红色轿厢。向北穿过桥头上渝中，向南到南山登山口。"})
func _crossing(a:Vector3,b:Vector3,bases:Array,title:String,north:bool):
	var snowy:=Color("e8ecec")
	var cold:=Color("d1efff")
	var gold:=Color("ffc185")
	var scarlet:=Color("fa3213")
	var count:=roundi(a.distance_to(b)/13.)
	var plate:=30.
	# The upper deck carries the road and two continuous footpaths.
	q.beam(a-U*.66,b-U*.66,plate,1.34,Color("c95534"),"paint",true)
	q.beam(a-U*9.28,b-U*9.28,plate-2.6,1.36,Color("833127"),"metal")
	q.beam(a-U*8.44,b-U*8.44,14.,.42,SMOKE,"wall")
	road(a+U*.046,b+U*.046,19.8)
	for side:float in [-1.,1.]:
		var walk:=X*side*12.42
		var barrier:=X*side*10.
		q.beam(a+walk,b+walk,4.75,.158,GRANITE,"slate")
		q.beam(a+barrier+U*.2,b+barrier+U*.2,.31,.54,SMOKE,"wall",true)
		q.beam(a+barrier+U*.58,b+barrier+U*.58,.146,.153,IRON,"metal",true)
		q.beam(a+walk-U*1.7,b+walk-U*1.7,2.5,1.11,Color("943220"),"metal")
		q.beam(a+X*side*14.99-U*.31,b+X*side*14.99-U*.31,.18,.41,scarlet,"strip")
		for j in count:
			var t:=float(j)/count
			var t2:=float(j+1)/count
			var p:=a.lerp(b,t)
			var end:=a.lerp(b,t2)
			var s:=p+X*side*12.6-U*1.03
			var e:=end+X*side*12.6-U*1.03
			var m:=(s+e)*.5-U*7.84
			for pt:Vector3 in [s,e]:
				q.beam(pt,m,.974,.87,Color("d44820"),"paint")
				q.beam(pt+X*side*.508,m+X*side*.508,.117,.195,scarlet,"glow")
				q.beam(pt-X*side*.51,m-X*side*.51,.072,.16,ORANGE,"glow")
			q.beam(m-X*12.46,m+X*12.46,1.34,.75,ORANGE,"paint")
			q.box(m,Vector3(1.4,1.8,2.35),ORANGE,"metal")
			q.box(m+X*.79*side,Vector3(.18,.32,1.25),cold,"lamp")
			q.beam(s-U*8.57+X*side*1.2,e-U*8.57+X*side*1.2,.109,.17,cold,"strip")
			var outer:=X*side*14.69+U*.07
			q.rail(p+outer,end+outer,2.13,true,Color("bfc4c3"))
			q.tube(p+outer+U*.88,end+outer+U*.88,.033,BLOOM,"strip",480.)
			for i in 8:
				var c:=s.lerp(e,i/8.)+X*2.36*side
				q.box(c,Vector3(.086,.177,.346),cold,"lamp")
				q.box(c-U*7.64-X*1.23*side,Vector3(.09,.115,.27),BLOOM,"lamp")
				q.box(c+U*.985,Vector3(.22,.13,.5),INK,"metal",false,0.,91.)
			if j%2==0:lamp(p+X*side*10.22,-X*side)
			if j==3:
				q.box(p+X*side*14.63+U*1.48,Vector3(.187,.8,7.5),Color("8e3324"),"paint")
				q.signboard(title,p+X*side*14.506+U*1.48,-side*PI*.5,.45,BLOOM,true)
		q.tube(a+X*side*2.64-U*8.11,b+X*side*2.64-U*8.11,.116,SMOKE)
	for pos:float in bases:
		var center:=a.lerp(b,inverse_lerp(a.z,b.z,pos))
		var feet:=Vector3(center.x,-4.,center.z)
		var throat:=center.y-21.
		var apex:=center.y+(119. if north else 123.8)
		_pier_profile(feet,[[0.,0.,17.1,11.],[3.,0.,17.7,11.6],[throat+4.,0.,21.5,10.7]],snowy)
		for s:float in [-1.,1.]:
			var profile:Array=[[throat+3.,s*12.6,8.95,10.6],[throat+8.,s*15.9,7.1,9.8],[center.y-3.,s*19.61,4.64,8.5],[center.y+6.,s*20.42,4.66,8.3],[center.y+16.,s*20.08,4.35,8.22],[center.y+34.,s*17.74,4.13,7.97],[center.y+51.,s*14.47,4.19,7.51],[center.y+73.3,s*9.54,4.34,7.15],[center.y+89.,s*4.93,4.98,7.21],[apex+4.,s*2.67,3.21,6.68]]
			_pier_profile(feet,profile,snowy)
			for j in profile.size()-1:
				var u:Array=profile[j]
				var v:Array=profile[j+1]
				for f:float in [-1.,1.]:
					var p:=feet+Vector3(u[1],u[0],u[3]*f*1.005)
					var u2:=feet+Vector3(v[1],v[0],v[3]*f*1.005)
					q.tube(p,u2,.16,cold,"strip")
					q.tube(p+X*s*.94,u2+X*s*.94,.052,BLOOM,"strip")
				var w1:=feet+Vector3(u[1]-s*u[2],u[0],0.)
				var w2:=feet+Vector3(v[1]-s*v[2],v[0],0.)
				q.beam(w1,w2,.43,1.6,cold,"strip")
			q.tube(center+U*(apex-center.y)+X*s*3.,center+U*(apex-center.y+3.4)+X*s*3.,.1,SMOKE)
			q.ball(Vector3(center.x+s*3.,apex+3.42,center.z),Vector3(.58,.52,.58),Color("ff2315"),"lamp")
		var span_neg:=absf(pos-minf(a.z,b.z))-11.
		var span_pos:=absf(pos-maxf(a.z,b.z))-11.
		if not north:
			if pos<720.:span_pos=151.
			else:span_neg=151.
		for s:float in [-1.,1.]:
			var span:=span_neg if s<0 else span_pos
			var sections:=11 if north else 10
			for i in sections:
				var t:=float(i)/(sections-1)
				var z:=pos+s*lerpf(38.,span,t)
				var foot:=a.lerp(b,inverse_lerp(a.z,b.z,z))+U*.6
				var top:=Vector3(center.x,apex-4.-(1.-t)*27.8,pos+s*6.54)
				q.tube(top,foot,.161,Color("e25427"),"paint")
				q.tube(top-X*.138,foot-X*.138,.062,gold,"strip")
				q.tube(top+X*.138,foot+X*.138,.062,gold,"strip")
				q.tube(foot,foot.lerp(top,.022),.279,IRON)
				q.box(foot,Vector3(1.1,1.21,2.47),GRANITE,"wall",true)
				q.box(foot+U*.624,Vector3(1.2,.084,2.54),gold,"lamp")
	for t in [.07,.89] if north else [.49]:
		var pp:=a.lerp(b,t)
		_pier_profile(Vector3(pp.x,-2.,pp.z),[[0.,0.,8.1,4.6],[14.,0.,7.6,4.2],[pp.y-12.,0.,10.4,4.2],[pp.y-7.9,0.,13.4,4.2]],SMOKE)
func _pier_profile(base:Vector3,rows:Array,color:Color):
	var v:=PackedVector3Array()
	var idx:=PackedInt32Array()
	var colors:=PackedColorArray()
	var sides:=24
	for j in rows.size():
		var data:Array=rows[j]
		for i in sides:
			var t:=i*TAU/sides
			var a:=cos(t)
			var b:=sin(t)
			v.append(base+Vector3(data[1]+signf(a)*pow(absf(a),.67)*data[2],data[0],signf(b)*pow(absf(b),.67)*data[3]))
			colors.append(color)
			if j>0:
				var u:=(j-1)*sides+i
				var l:=(j-1)*sides+(i+1)%sides
				idx.append_array(PackedInt32Array([u,l,l+sides,u,l+sides,u+sides]))
	if not alabaster:
		alabaster=q.mat("wall").duplicate()
		alabaster.emission_enabled=true
		alabaster.emission=Color("a2c5ed")
		alabaster.emission_operator=BaseMaterial3D.EMISSION_OP_ADD
	q.surface(v,idx,alabaster,colors)

const DOCKS:=[Vector3(-210.,7.,-36.),Vector3(-42.5,7.,-380.),Vector3(483.,7.,1000.)]
const POSTS:=[Vector3(-210.,1.35,-63.),Vector3(-42.5,1.35,-353.),Vector3(483.,1.35,973.)]
func _pier():
	for j in DOCKS.size():
		var start:Vector3=DOCKS[j]
		var direction:=1. if j==1 else -1.
		var end:=start+Z*(direction*22.)
		end.y=1.35
		stair(start+U*.08,end+U*.065,15.95)
		var home:Vector3=POSTS[j]
		q.box(home-U*.51,Vector3(39.,1.02,10.36),Color("d7bd92"),"wood",true)
		q.box(home-U*1.07,Vector3(39.18,.22,10.38),INK,"metal")
		for i in range(-9,10):
			q.box(home+X*i*2.,Vector3(.021,.025,10.36),Color("563f2e"),"base",false,0.,88.)
		for side:float in [-1.,1.]:
			var door:=start+X*6.26*side+U*2.3
			q.box(door,Vector3(.28,4.6,.28),INK,"metal",true)
			q.box(door+U*2.43,Vector3(.58,.24,.59),BLOOM,"lamp")
			q.box(door+U*2.59,Vector3(.68,.124,.66),INK,"metal")
			for i in [8.1,18.85]:
				var p:=home+X*side*float(i)+Z*direction*4.65
				q.tube(p-U*1.92,p+U*1.31,.213,INK,"metal")
				for y in [.24,.57,.9]:q.tube(p+U*y,p+U*(y+.14),.215,Color("ffa228"),"paint")
				q.tube(p+U*1.27,p+U*1.6,.21,BLOOM,"lamp")
				q.tube(p+U*1.6,p+U*1.66,.24,INK)
			if j==2 or side>0.:
				q.rail(home+X*side*19.22-Z*4.86,home+X*side*19.22+Z*4.86)
			else:
				for sign_z:float in [-1.,1.]:
					q.rail(home-X*19.22+Z*4.86*sign_z,home-X*19.22+Z*1.816*sign_z)
			q.rail(home+X*side*8.11-Z*direction*4.95,home+X*side*19.22-Z*direction*4.95)
			if j!=2:
				var edge:=home+Z*direction*4.95
				q.rail(edge+X*6.*side,edge+X*19.22*side)
			for i in 3:
				q.box(home+X*side*(10.4+i*3.12)+Z*direction*5.16-U*.62,Vector3(1.12,1.09,.3),INK,"base")
		var caption:String=["洪崖洞    两江游船","江北嘴    夜游码头","南滨路    亲水浮台"][j]
		q.box(start+U*3.85,Vector3(12.59,1.03,.32),Color("194141"),"paint")
		for side:float in [-1.,1.]:
			q.signboard(caption,start+U*3.85+Z*.172*side,0. if side>0. else PI,.57,BLOOM,true)
		q.box(start+U*4.4,Vector3(13.13,.1,.58),GOLD,"strip")
		q.box(start+U*4.53,Vector3(13.23,.16,.69),Color("463731"),"metal")
		if j==2:
			var opening:=_angling_edge(home-Z*4.95)
			for s:float in [-1.,1.]:q.rail(home-Z*4.95+X*s*opening,home-Z*4.95+X*s*19.22,2.99)
			_angling_chair(0)
			continue
		_angling_walk(home,2-j,direction)
		var title:String=["洪崖洞码头 · 两江游","江北嘴码头 · 夜航"][j]
		var pt:=home+Z*direction*2.36
		nodes.append({"name":title,"pos":pt+U*.08,"look":pt+Z*direction*10.+X*(13.33 if j==0 else -13.33)+U*5.82,"desc":"走到浮台灯柱之间，按 E 上船。开船后可转头欣赏两岸灯火，途中按 E 提前返岸。"})
func _angling_edge(p:Vector3)->float:
	var half:=3.863
	q.box(p+U*.093,Vector3(2.*half+.04,.186,.19),Color("775037"),"wood")
	q.box(p+U*.193,Vector3(2.*half+.02,.027,.168),GOLD,"metal",false,0.,180.)
	q.collider(p+U*.172,Vector3(2.*half+.03,.344,.186))
	return half

func _angling_walk(home:Vector3,site:int,direction:float)->void:
	# The liner stays alongside the main pontoon. A timber finger leads west to
	# open water, away from both berths and the turning arc of the passing boat.
	const Fishing=preload("res://scripts/fishing.gd")
	var eye:Vector3=Fishing.EYES[site]
	var outward:=Z*direction
	var deck:=Vector3(eye.x,home.y,home.z)
	var start:=home-X*19.5
	var end:=deck+X*5.5
	var run:=start.x-end.x
	var mid:=(start+end)*.5
	var cedar:=Color("c6a57b")
	var edge:=Color("775037")
	var shadow:=Color("533722")
	var beam:=Color("384748")
	q.box(mid-U*.209,Vector3(run,.418,3.86),cedar,"wood",true)
	q.box(deck+outward*.16-U*.288,Vector3(11.,.576,9.72),cedar,"wood",true)
	q.box(deck+outward*.16-U*.868,Vector3(10.826,.61,9.547),INK,"metal")
	for j in ceili(run/.457):
		var p:=start-X*(j*.457)
		q.box(p+U*.003,Vector3(.014,.011,3.801),shadow,"base",false,0.,88.)
	for j in 24:
		var p:=deck+outward*.16+X*((j-11.5)*.455)
		q.box(p+U*.003,Vector3(.014,.011,9.646),shadow,"base",false,0.,88.)
	var spans:=ceili(run/4.86)
	var front_edge:=deck+outward*4.868
	var opening:=_angling_edge(front_edge)
	for side:float in [-1.,1.]:
		var a:=start+X*.28+Z*side*1.816
		var b:=end-X*.175+Z*side*1.816
		q.rail(a,b,2.41,true,beam)
		q.beam(a+U*1.132,b+U*1.132,.121,.074,edge,"wood")
		q.beam(a-U*.363,b-U*.363,.216,.327,INK,"metal")
		q.beam(a-U*.227,b-U*.227,.217,.052,GOLD,"strip",false,235.)
		for j:int in spans+1:
			var p:=a.lerp(b,float(j)/spans)
			q.tube(p-U*1.91,p+U*.136,.159,beam,"metal",280.)
			q.box(p+U*.59,Vector3(.158,1.18,.158),edge,"wood",false,0.,180.)
			q.box(p+U*1.209,Vector3(.191,.139,.191),BLOOM,"lamp",false,0.,270.)
			q.box(p+U*1.316,Vector3(.234,.091,.234),beam,"metal",false,0.,180.)
			if j<spans:
				var next:=a.lerp(b,float(j+1)/spans)
				q.beam(p-U*1.614,next-U*.436,.139,.133,beam,"metal",false,180.)
		var side_x:=deck+X*5.322*side
		var front:=side_x+outward*4.868
		var back:=side_x-outward*4.546
		if side>0.:
			q.rail(front,side_x+outward*1.818)
			q.rail(back,side_x-outward*1.818)
		else:q.rail(front,back)
		q.rail(front,front_edge+X*side*opening,2.44)
		q.beam(front-U*.275,back-U*.275,.421,.363,edge,"wood")
		for p:Vector3 in [front,back]:
			q.tube(p-U*1.81,p+U*1.217,.164,INK,"metal")
			q.tube(p+U*.993,p+U*1.052,.172,GOLD,"metal",180.)
			q.tube(p+U*1.201,p+U*1.399,.143,BLOOM,"lamp",270.)
			q.tube(p+U*1.404,p+U*1.457,.182,INK,"metal",180.)
	var back_edge:=deck-outward*4.546
	q.rail(back_edge-X*5.322,back_edge+X*5.322)
	for p:Vector3 in [front_edge,back_edge]:
		q.box(p-U*.326,Vector3(10.856,.472,.35),edge,"wood")
		q.box(p-U*.379,Vector3(10.86,.077,.37),GOLD,"strip",false,0.,235.)
		for j:int in 5:
			var fend:=p+X*((j-2)*2.074)+outward*(.291 if p==front_edge else -.291)
			q.tube(fend-U*1.242,fend-U*.085,.156,INK,"metal",180.)
			q.tube(fend-U*.221,fend-U*.146,.161,Color("dca556"),"paint",180.)
	_angling_signs(home,start,deck,outward,site)
	_angling_chair(site)
	_angling_bench(back_edge+outward*.581,outward)

func _angling_signs(home:Vector3,start:Vector3,deck:Vector3,outward:Vector3,site:int)->void:
	var teal:=Color("194141")
	var amber:=Color("fbc76c")
	var route:=home-X*11.816+outward*4.826
	var rear:=-outward
	var yaw:=0. if rear.z>0. else PI
	q.box(route+U*1.619,Vector3(3.781,.861,.132),teal,"paint")
	for side:float in [-1.,1.]:
		var post:=route+X*side*1.612
		q.tube(post,post+U*2.107,.049,INK,"metal",180.)
	q.box(route+U*2.091,Vector3(3.918,.074,.228),amber,"strip",false,0.,235.)
	q.signboard("垂钓栈台",route+U*1.623+rear*.085+X*.321,yaw,.477,BLOOM,true,62.)
	var arrow:=route+U*1.591+rear*.098-X*1.181
	q.beam(arrow-X*.31,arrow+X*.37,.034,.067,amber,"strip",false,88.)
	for sign_y:float in [-1.,1.]:
		q.beam(arrow-X*.371,arrow-X*.098+U*.194*sign_y,.034,.07,amber,"strip",false,88.)
	var gate:=start-X*.523
	for k:float in [-1.,1.]:
		var post:=gate+Z*1.764*k
		q.box(post+U*1.752,Vector3(.216,3.504,.224),Color("66452c"),"wood",true)
		q.box(post+U*.363,Vector3(.251,.726,.261),INK,"metal")
		q.box(post+U*2.633,Vector3(.272,.112,.282),amber,"metal",false,0.,180.)
		q.beam(post+U*2.37,post+U*3.21-Z*k*.768,.143,.128,Color("694631"),"wood")
	q.box(gate+U*3.213,Vector3(.208,.69,3.756),teal,"paint")
	q.box(gate+U*3.611,Vector3(.819,.102,4.117),INK,"metal")
	q.box(gate+U*3.517,Vector3(.648,.049,3.998),GOLD,"strip",false,0.,235.)
	q.signboard("江北嘴  ·  旧渡" if site==1 else "嘉陵江  ·  洪崖洞",gate+X*.116+U*3.195,PI*.5,.342,BLOOM,true,64.)
	q.signboard("游船码头",gate-X*.116+U*3.195,-PI*.5,.343,BLOOM,true,64.)
	var light:=deck-X*4.092-outward*.96
	q.tube(light,light+U*2.714,.074,INK,"metal",270.)
	q.tube(light+U*2.685,light+U*3.144,.176,BLOOM,"lamp",270.)
	for y:float in [2.638,3.136]:q.tube(light+U*y,light+U*(y+.08),.24,INK,"metal",180.)
	q.collider(light+U*1.351,Vector3(.156,2.702,.156))
	lit.append([light+U*2.807+X*.242,Color("ffda97"),7.46,8.868])
	var buoy:=deck-X*5.181+U*.931+outward*1.372
	q.box(buoy-X*.147,Vector3(.069,1.802,.156),INK,"metal",false,0.,130.)
	for i:int in 20:
		var a:=i*TAU/20.
		var next:=(i+1)*TAU/20.
		var p:=buoy+(Z*cos(a)+U*sin(a))*.371
		var v:=buoy+(Z*cos(next)+U*sin(next))*.371
		q.tube(p,v,.084,Color("ff672e") if i%5 else BLOOM,"paint",130.)

func _angling_bench(back:Vector3,front:Vector3)->void:
	var oak:=Color("a37b57")
	for dx:float in [-2.722,2.722]:
		var p:=back+X*dx
		for k:float in [-1.,1.]:
			var leg:=p+X*k*.906
			q.box(leg+U*.198,Vector3(.117,.396,.411),INK,"metal",false,0.,180.)
			q.beam(leg-U*.017-front*.146,leg+U*.908-front*.398,.077,.087,INK,"metal",false,180.)
		for j:int in 4:
			q.box(p+U*.413+front*(j-1.5)*.134,Vector3(2.487,.066,.12),oak,"wood",false,0.,180.)
		for j:int in 2:
			q.box(p+U*(.69+.143*j)-front*(.304+.041*j),Vector3(2.487,.129,.067),oak,"wood",false,0.,180.)
		q.collider(p+U*.38,Vector3(2.413,.76,.593))

func _angling_chair(site:int)->void:
	const Fishing=preload("res://scripts/fishing.gd")
	var fore:Vector3=Fishing.DIRECTIONS[site]
	var eye_floor:=Vector3(Fishing.EYES[site].x,Fishing.FEET[site].y,Fishing.EYES[site].z)
	var axes:=Basis.looking_at(fore,U)
	var side:=axes.x
	var yaw:=atan2(axes.z.x,axes.z.z)
	# The angler leans over the armrests to follow the line at close range.
	var seat:=eye_floor-fore*.498
	var canvas:Color=[Color("78523a"),Color("385f5b"),Color("385670")][site]
	var leather:=Color("9f582f")
	var steel:=Color("a49c8b")
	var gold:=Color("d6a451")
	var gear:=Color("214348")
	q.box(seat+U*.432,Vector3(.632,.073,.539),canvas,"paint",false,yaw,88.)
	q.box(seat+U*.392,Vector3(.649,.043,.548),INK,"metal",false,yaw,88.)
	_angling_canvas(seat,axes,canvas)
	q.collider(seat+U*.428-fore*.039,Vector3(.697,.86,.648),axes)
	for k:float in [-1.,1.]:
		var leg:=seat+side*k*.322
		for j:float in [-1.,1.]:
			var foot:=leg+fore*j*.246
			q.tube(foot,foot+U*.067,.041,INK,"metal",88.)
			q.tube(foot+U*.037,leg-fore*j*.249+U*.453,.026,steel,"metal",88.)
		q.tube(leg-side*.023+U*.246,leg+side*.023+U*.246,.046,gold,"metal",88.)
		q.tube(leg+U*.421-fore*.205,leg+U*.96-fore*.344,.027,steel,"metal",88.)
		q.tube(leg+U*.218+fore*.022,leg+U*.619+fore*.158,.021,steel,"metal",88.)
		q.box(leg+U*.641-fore*.017,Vector3(.087,.046,.459),leather,"wood",false,yaw,88.)
		for h:float in [.676,.817]:q.tube(leg+U*h-fore*.311,leg+U*(h+.047)-fore*.311,.039,gold,"metal",88.)
	# Tangled gear belongs behind the angler. Nothing extends into the cast.
	var kit:=seat+side*.987-fore*.274
	q.box(kit+U*.179,Vector3(.639,.354,.421),gear,"paint",false,yaw,88.)
	q.box(kit+U*.378,Vector3(.67,.058,.455),Color("d7c49d"),"paint",false,yaw,88.)
	q.box(kit+U*.445,Vector3(.193,.023,.047),INK,"metal",false,yaw,88.)
	q.box(kit+U*.342,Vector3(.659,.019,.443),INK,"metal",false,yaw,88.)
	for k:float in [-1.,1.]:
		q.box(kit+U*.423+side*k*.087,Vector3(.021,.046,.043),steel,"metal",false,yaw,88.)
		q.box(kit+U*.32-fore*.223+side*.22*k,Vector3(.061,.132,.034),steel,"metal",false,yaw,88.)
		q.tube(kit+U*.351-fore*.246+side*.188*k,kit+U*.351-fore*.246+side*.252*k,.012,INK,"metal",88.)
		q.box(kit+U*.177+side*k*.303,Vector3(.023,.345,.436),INK,"metal",false,yaw,88.)
		q.box(kit+U*.046+side*k*.309,Vector3(.044,.067,.435),steel,"metal",false,yaw,88.)
	var tea:=kit+U*.409-side*.188
	_angling_cup(tea,.055,.101,Color("e8dac1"),Color("814224"))
	var grip:=tea+U*.055-side*.049
	for j:int in 9:
		var a:=PI*j/9.
		var next:=PI*(j+1)/9.
		q.tube(grip-side*.037*sin(a)+U*.028*cos(a),grip-side*.037*sin(next)+U*.028*cos(next),.0055,Color("efe1c6"),"paint",88.)
	var flask:=kit+U*.416+side*.201
	q.tube(flask,flask+U*.278,.051,Color("bb552b"),"paint",88.)
	q.tube(flask+U*.277,flask+U*.321,.056,steel,"metal",88.)
	q.tube(flask+U*.141,flask+U*.161,.053,BLOOM,"paint",88.)
	q.tube(flask+U*.009,flask+U*.031,.053,steel,"metal",88.)
	q.tube(flask+U*.258,flask+U*.28,.053,INK,"metal",88.)
	q.tube(flask+U*.321,flask+U*.325,.049,Color("d4c5a9"),"paint",88.)
	q.collider(kit+U*.199,Vector3(.655,.392,.441),axes)
	var pail:=seat-side*.753-fore*.592
	_angling_cup(pail,.186,.328,Color("cec8aa"),Color("467778"))
	for k:float in [-1.,1.]:
		q.tube(pail+U*.247+side*k*.151,pail+U*.247+side*k*.192,.024,steel,"metal",88.)
	for j:int in 9:
		var a:=PI*j/9.
		var next:=PI*(j+1)/9.
		q.tube(pail+U*.247+(side*cos(a)+U*sin(a))*.191,pail+U*.247+(side*cos(next)+U*sin(next))*.191,.009,steel,"metal",88.)
	q.collider(pail+U*.147,Vector3(.316,.294,.316),axes)
	q.collider(seat-side*1.283-fore*.23+U*.523,Vector3(.733,1.043,.121),axes)

func _angling_canvas(p:Vector3,axes:Basis,tone:Color)->void:
	# Let the cloth sag between the rails. The upholstery uses the same weave
	# map as the angler's sleeve, in its own local texture coordinates.
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous:=Vector3.ZERO
	for j:int in 19:
		var v:=j/18.
		for i:int in 25:
			var u:=(i-12.)/12.
			var drape:=1.-u*u
			var fold:=cos(16.74*u+1.66*v)*.009*drape*sin(v*PI)
			var pt:=p+axes*Vector3(u*.319,.526+.431*v-.026*drape,.245+.102*v+.051*drape+fold)
			var selvedge:=i<2 or i>22 or j<2 or j>15
			var c:=tone.lerp(Color("132d30"),.475 if selvedge else drape*.19)
			if j==3:c=c.lerp(Color("bf935f"),.669)
			surface.set_color(c.srgb_to_linear())
			surface.set_uv(Vector2(u*.5+.5,v)*.641)
			surface.add_vertex(pt)
			if j>0 and i>0:
				var n:=j*25+i
				for index:int in [n-26,n-1,n,n-26,n,n-25]:surface.add_index(index)
			if j==18:
				if i>0:
					q.tube(previous,pt,.031,Color("945233"),"paint",88.)
					q.tube(previous-U*.044,pt-U*.044,.005,Color("dbc194"),"paint",88.)
				previous=pt
	surface.generate_normals()
	surface.generate_tangents()
	var fabric:=StandardMaterial3D.new()
	fabric.vertex_color_use_as_albedo=true
	fabric.roughness=.926
	fabric.normal_enabled=true
	fabric.normal_texture=preload("res://assets/farm_quatrefoil_jacquard_fabric_nor_gl.jpg")
	fabric.normal_scale=.613
	fabric.cull_mode=BaseMaterial3D.CULL_DISABLED
	var cloth:=MeshInstance3D.new()
	cloth.mesh=surface.commit()
	cloth.material_override=fabric
	cloth.layers=2
	cloth.visibility_range_end=85.
	add_child(cloth)

func _angling_cup(center:Vector3,r:float,h:float,tone:Color,water:Color)->void:
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	var faces:=PackedInt32Array()
	var rims:=[Vector2(.752,.0),Vector2(.799,.015),Vector2(.841,.068),Vector2(.957,.893),Vector2(.966,.926),Vector2(1.,.939),Vector2(1.,.985),Vector2(.977,1.),Vector2(.913,1.),Vector2(.896,.98),Vector2(.871,.734),Vector2(.873,.73),Vector2(.863,.723),Vector2(.001,.723)]
	for j:int in rims.size():
		var profile:Vector2=rims[j]
		var tint:=tone
		if j in [0,1,9,10]:tint=tone.darkened(.29)
		if j in [5,6,7,8]:tint=Color("3b5457")
		if j>=11:tint=water
		for i:int in 33:
			var a:=i*TAU/32.
			vertices.append(center+Vector3(cos(a)*profile.x*r,profile.y*h,sin(a)*profile.x*r))
			colors.append(tint)
			if i>0 and j>0:
				var k:=j*33+i
				faces.append_array(PackedInt32Array([k-34,k-33,k,k-34,k,k-1]))
	var mat:=q.mat("paint").duplicate() as StandardMaterial3D
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	var obj:=q.surface(vertices,faces,mat,colors)
	obj.visibility_range_end=85.
	obj.layers=2

func _block_ends():
	for row in [[-2080.,-1480.,90.,465.,53.],[-2200.,-887.,-1300.,-497.,23.],[847.,1790.,-1300.,-512.,23.],[-840.,800.,-1350.,-1036.,23.]]:
		w.outskirts(row)
	for row in [[-2040.,-384.,1073.,1107.,7.],[624.,876.,1073.,1107.,7.],[1070.,1810.,1073.,1107.,7.]]:
		for i in range(int(row[0]),int(row[1]),23):mesa(Vector3(i,7.,1093.),rng.randf_range(14.,30.))
