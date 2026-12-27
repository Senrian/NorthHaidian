extends Node3D
## Hongya Cave, north-facing public arcades. All distances and positions in metres.
## The road and the upper plateau are owned by the surrounding street district.
const Work=preload("res://scripts/hongya_batch.gd")
const Roof=preload("res://scripts/hongya_roof.gd")
const Details=preload("res://scripts/hongya_details.gd")
const Falls=preload("res://scripts/hongya_falls.gd")
const Market=preload("res://scripts/hongya_market.gd")
const P=Work.Paint
const BASE:=7.
const H:=4.6
const RIVER:=Vector3.FORWARD
const TOWARDS_CITY:=Vector3.BACK
const TOP:=53.
const UP:=Vector3.UP
const LARGE:=[1,3,4,6,8]
const LOFT:=[1,3,5,6,8]
const LIFTS:=[3,8]
const SPANS:=[[-118.,-98.],[-98.,-76.],[-76.,-60.],[-60.,-36.],[-36.,-15.],[-15.,4.],[4.,23.],[56.,75.],[75.,99.],[99.,118.]]
# The ledges recede independently. A full storey in front of one terrace
# becomes a roof and an alley on the next, interrupted by the waterfall.
const LEDGES:=[
	[5.,5.,5.,6.,17.,17.,17.,29.,29.,30.,42.],
	[7.,7.,8.,8.,9.,10.,21.,21.,32.,32.,33.],
	[4.,4.,4.,14.7,15.,16.,27.,27.,27.,28.,39.],
	[8.,8.,8.,9.,9.,10.,11.,22.,22.,22.,23.],
	[3.5,3.5,4.,4.,5.,5.,5.,6.,7.,7.,18.],
	[6.,6.,6.,7.,18.,18.,19.,19.,20.,31.,31.],
	[3.,3.,3.,3.4,4.,4.,5.,5.,16.,16.,17.],
	[4.5,4.5,4.5,5.,5.,6.,17.,17.,17.,18.,29.],
	[5.,5.,5.,5.,6.,6.,7.,8.,9.,10.,11.],
	[7.,7.,8.,8.,19.,20.,20.,21.,32.,32.,43.]
]
const BRICK:=Color("b2a795")
const SLATE:=Color("b5ada0")
const TIMBER:=Color("633321")
const RAW:=Color("8a492a")
const RED:=Color("9b3121")
const DARK:=Color("45261c")
const SOOT:=Color("362324")
const GILT:=Color("d19746")
const GOLD:=Color("ffb34f")
const AMBER:=Color("ff9e31")
const LEMON:=Color("ffdf92")
const WHITE:=Color("dbc89d")
const BRONZE:=Color("7f623f")
const ELEVATOR:=Color("373e3b")
const RELIEF:=Color("584338")
const DISTRICT:=[
	"纸盐河巷","山城工坊","老街铺子","巴渝食街","旧城时光","临江茶廊",
	"山城客舍","江畔食坊","灯影长廊","嘉陵阁","城市阳台"
]
var b:Work
var trim:Details
var roof:Roof
var market:Market
var world
var teleport:Vector3=Vector3.INF
var merchants:Array[Vector3]=[]
var _lifts:Array=[]
var _text_mats:Array[StandardMaterial3D]=[]
var _night:=-1.

func build(w)->void:
	world=w
	b=Work.new(self)
	trim=Details.new(b)
	roof=Roof.new(b)
	market=Market.new(b,trim)
	b.solid(Vector3(0,BASE-.54,31.5),Vector3(260.,1.08,63.),P.SLATE,SLATE)
	b.solid(Vector3(0,29.96,62.54),Vector3(260.,45.92,.84),P.MASON,BRICK)
	for i:int in SPANS.size():
		_wing(i)
	Falls.new(b,trim,world).build()
	_crown()
	_landmarks()
	_plaza()
	merchants.assign(market.people)
	b.flush()
	print("[Hongya] ",b.total," instances, ",b.sheet_tri," surface triangles, ",b.bodies," collision shapes, ",merchants.size()," stalls")

func update_time(_hour:float,dark:float)->void:
	var rain:=.36 if dark>.3 else .07
	if world and "light" in world and world.light and world.light.weather==2:rain=1.
	b.set_time(dark,rain)
	if absf(_night-dark)<.001:return
	_night=dark
	for mat in _text_mats:
		mat.emission_energy_multiplier=.11+dark*float(mat.get_meta("glow"))

func stops()->Array:
	return [
		{"name":"洪崖洞 · 巴渝食街","pos":Vector3(-10.33,20.8,9.018),"look":Vector3(-4.41,22.427,13.83),"desc":"四楼的临江长廊串起小面、盖碗茶和九宫格。走近摊前，可以和店家打个照面。"},
		{"name":"洪崖洞 · 洪崖滴翠","pos":Vector3(54.537,20.8,7.247),"look":Vector3(45.183,31.048,26.746),"desc":"从两段飞瀑之间的木桥看山崖。沿石梯折返，可以从嘉滨路一直走到沧白路。"},
		{"name":"洪崖洞 · 城市阳台","pos":Vector3(46.18,53.,31.42),"look":Vector3(146.,43.,-124.),"desc":"身后是沧白路，脚下是洪崖洞十一楼。越过几重青瓦，嘉陵江和千厮门大桥就在眼前。"}
	]

func _query(p:Vector3)->Dictionary:
	if p.x < -119. or p.x>119. or p.y<5.7 or p.y>54.7 or p.z<2.5 or p.z>42.:return {}
	for door:Dictionary in _lifts:
		var dist:Vector3=p-door.pos
		if absf(dist.y)>1.28 or absf(dist.x)>door.width*.54 or dist.z< -2.86 or dist.z>.54:continue
		var choice:int=clampi(roundi(dist.x/(float(door.width)*.317)),-1,1)
		var level:int=door.floor
		var to:int=_destination(level,choice)
		var target:Vector3=_lift_position(door.block,to)
		target.x+=choice*door.width*.317
		target.z-=1.49
		var kind:="直达" if choice==0 or absi(to-level)>1 else ("上行" if to>level else "下行")
		return {"hint":"%s至 %dF · %s"%[kind,to+1,DISTRICT[to]],"target":target,"line":"到达 %dF · %s"%[to+1,DISTRICT[to]]}
	for act:Dictionary in market.actions:
		if p.distance_squared_to(act.pos)<3.31:return act
	return {}

func hint(p:Vector3)->String:
	return str(_query(p).get("hint",""))

func interact(p:Vector3)->String:
	var action:=_query(p)
	if action.is_empty():return ""
	if action.has("target"):
		teleport=action.target
		return action.line
	var step:int=action.step
	action.step=(step+1)%action.lines.size()
	return action.lines[step]

func _destination(floor_id:int,choice:int)->int:
	if choice==0:
		if floor_id==10:return 3
		if floor_id<3:return 3
		return 10
	if choice>0:return floor_id+1 if floor_id<10 else 0
	return floor_id-1 if floor_id>0 else 10

func _front(i:int,k:int)->float:
	var depth:float=LEDGES[i][k]
	return depth+(3.42 if k==10 else (6.27 if k in [0,3] else 4.94))

func _lift_position(i:int,k:int)->Vector3:
	var left:float=SPANS[i][0]+1.67
	var width:float=(SPANS[i][1]-SPANS[i][0]-3.34)*.25
	return Vector3(left+width*2.5,BASE+H*k,_front(i,k)-.21)

func _lift(i:int,k:int,w:float)->void:
	var p:=_lift_position(i,k)
	_lifts.append({"pos":p,"floor":k,"block":i,"width":w})
	b.box(p+Vector3(0,1.96,.06),Vector3(w-.06,3.92,.23),P.MASON,BRICK)
	for j:int in [-1,0,1]:
		var width:=w*.303
		var center:=p+Vector3(j*w*.317,0.,-.078)
		var dest:=_destination(k,j)
		var call:="直达" if j==0 or absi(dest-k)>1 else ("上行" if dest>k else "下行")
		b.box(center+UP*1.363,Vector3(width,2.726,.133),P.METAL,ELEVATOR)
		for q:float in [-1.,1.]:
			var leaf:=center+Vector3(q*width*.219,1.341,-.072)
			b.box(leaf,Vector3(width*.428,2.54,.066),P.METAL,Color("937c60"),1)
			b.box(leaf+Vector3(0,.282,-.041),Vector3(width*.309,1.3,.024),P.GLASS,Color("a8b9a3"),1,Basis.IDENTITY,.23)
			b.box(leaf-Vector3.UP*.77+Vector3.FORWARD*.043,Vector3(width*.325,.713,.026),P.CARVE,Work.WINE,1)
			b.led(center+Vector3(q*(width*.474),1.32,-.081),Vector3(.026,2.64,.028),GOLD,1.31,0)
		b.led(center+Vector3(0,2.681,-.083),Vector3(width*.93,.047,.026),GOLD,1.21,1)
		trim.plaque("%s %02d"%[call,dest+1],center+Vector3(0,2.893,-.088),width,.371,Details.INK,LEMON,false,31.)
	trim.plaque("观光电梯  %02dF"%[k+1],p+Vector3(0,3.49,-.294),w-.29,.697,Details.SEA,Details.IVORY,false,72.)
	b.led(p+Vector3(0,.063,-.143),Vector3(w-.11,.031,.109),Details.SKY,1.43,2)

func _wing(i:int)->void:
	var x0:float=SPANS[i][0]
	var x1:float=SPANS[i][1]
	var w:=x1-x0
	var mid:=(x0+x1)*.5
	var bays:=4 if w>=21.9 else 3
	var width:=(w-3.34)/bays
	for k:int in 11:
		var y:=BASE+H*k
		var z:float=LEDGES[i][k]
		var upper:float=LEDGES[i][k+1] if k<10 else 0.
		var above:=k>0
		var top:=k==10
		var terrace:=top and not i in LOFT
		var full_roof:=top or upper-z>9.5
		var front:=_front(i,k)
		var bazaar:=k==0 or k==3
		var tone:=RED if (i+k)%5==2 or i in [4,8] else TIMBER
		if above:
			_terrace(i,k,x0,x1,y,z,terrace)
		_joint(i,k,x0,x1,y,z)
		if terrace:continue
		var rear:=z+8.59 if top else 62.24
		var footprint:=rear-front
		# The shop backs stop below the next floor slab. Deep doorways retain
		# their own colliders, leaving the side alleys and the counters open.
		if not bazaar:
			var coating:=P.WHITE if i in [2,5,7] and k%3!=0 else P.MASON
			b.solid(Vector3(mid,y+2.112,(rear+front)*.5),Vector3(w-3.34,4.224,footprint),coating,WHITE if coating==P.WHITE else BRICK)
		else:
			var shelf:=front+4.783
			b.solid(Vector3(mid,y+2.112,(rear+shelf)*.5),Vector3(w-3.34,4.224,rear-shelf),P.MASON,BRICK)
		if full_roof or upper>z+.06:
			var end:=rear if top else upper
			b.box(Vector3(mid,y+4.374,(z+end)*.5),Vector3(w-.081,.267,end-z),P.CEDAR,DARK)
		b.box(Vector3(mid,y+4.084,z+.931),Vector3(w-1.18,.287,.426),P.WOOD,SOOT)
		b.box(Vector3(mid,y+3.811,z+.94),Vector3(w-1.52,.255,.302),P.CARVE,Work.WINE,1)
		b.led(Vector3(mid,y+3.637,z+.742),Vector3(w-1.41,.054,.091),GOLD,1.26,1)
		b.box(Vector3(mid,y+3.876,front-.103),Vector3(w-3.06,.45,.41),P.WOOD,SOOT)
		for j:int in bays+1:
			var x:=x0+1.67+j*width
			var post:=Vector3(x,y,z+.897)
			var outer:=j==0 or j==bays
			var lanterns:bool=(bazaar and (j%2==0 or outer)) or ((i+k)%3==0 and outer)
			trim.pillar(post,3.975,tone,true,not above or (outer and i in LARGE),lanterns)
			b.box(Vector3(x,y+3.931,(front+z)*.5),Vector3(.256,.277,front-z+.57),P.WOOD,DARK)
			b.beam(post+UP*2.814,post+Vector3(0,3.84,1.263),.149,.181,P.WOOD,RAW,1)
			b.box(Vector3(x,y+2.04,front-.171),Vector3(.219,4.08,.245),P.WOOD,TIMBER)
			if above:
				b.beam(post-UP*.118,post+Vector3(0,-1.23,1.267),.169,.19,P.WOOD,Work.WINE,1)
			if outer:
				b.led(post+Vector3(0,2.096,-.201),Vector3(.043,2.93,.048),AMBER,1.27,0)
				if bazaar:trim.fernpot(post+Vector3(.48 if j==0 else -.48,0,.64),.341,true)
		for j:int in bays:
			var p:=Vector3(x0+1.67+width*(j+.5),y,front)
			var slot:=1 if (i+k)%2==0 else 0
			var open:=bazaar and j==slot
			if bazaar and not open:
				b.solid(p+Vector3(0,2.112,2.392),Vector3(width,4.224,4.784),P.CEDAR,DARK if i%2 else TIMBER)
			if i in LIFTS and j==2:
				_lift(i,k,width)
			elif open:
				market.stall(p,width,(i+5*int(k==3))%10)
			else:
				var key:=4*i+j+k*7
				var projecting:=not bazaar and not top and (i+j+k)%4==0
				var lightwall:=not bazaar and (i in [2,5,7,9] and (j+k)%3==1)
				market.frontage(p,width,key,k,bazaar,projecting,lightwall)
			if not bazaar and ((k+i)%4==1 or top) and _oriel_slot(i,k)!=j:
				var cord:=.51 if not top else .68
				trim.lantern(Vector3(p.x,y+3.008,z+.567),.553,(i+j+k)%3==0,cord,1,k%2==0)
		if i in [6,7] and k in [3,4,5,6,7,8,9]:_cliff_gallery(i,k,y,z)
		if top:
			_rear(i,mid,w,y,rear,bays)
		elif (i==7 and k>=2) or (i in [2,4,6,8] and k in [1,3,5,7,9]):
			_return_panels(x0,x1,y,front)
		if full_roof:
			var height:=3.58 if i in LARGE else 2.98
			var cap:=Vector3(mid,y+4.17,z+3.653)
			roof.hip(cap,w-.945,10.913,height,.98 if i in LARGE else .72,Color("43484b") if i%2 else Color("55514a"))
			if top and i in [3,6,8]:
				roof.attic(cap+UP*height*.495,w*.568,4.48,2.42)
		elif k in [0,3] or (i+k)%3==1 or upper-z>.62:
			var accent:=bazaar or k==7
			var slope:=2.04 if accent else 1.43
			roof.skirt(x0+.72,x1-.72,y+3.674,z-slope,upper-z+slope+.042,.711,.536 if accent else .347,accent)
		elif k%2==0:
			# A shallower, stepped sun hood catches a second row of amber lamps.
			b.box(Vector3(mid,y+3.914,z-.184),Vector3(w-1.167,.246,.704),P.WOOD,DARK)
			b.led(Vector3(mid,y+3.921,z-.546),Vector3(w-1.088,.066,.067),AMBER,1.96)

func _terrace(i:int,k:int,x0:float,x1:float,y:float,z:float,open:bool)->void:
	var w:=x1-x0
	var mid:=(x0+x1)*.5
	b.solid(Vector3(mid,y-.186,(z+63.)*.5),Vector3(w,.372,63.-z),P.SLATE if open or k==3 else P.CEDAR,SLATE if open or k==3 else Color("a67245"))
	b.box(Vector3(mid,y-.382,z-.035),Vector3(w-.068,.27,.32),P.WOOD,SOOT)
	b.box(Vector3(mid,y-.194,z-.153),Vector3(w-.09,.189,.111),P.CARVE,Work.WINE)
	b.led(Vector3(mid,y-.108,z-.222),Vector3(w-.09,.072,.107),AMBER,2.36 if k%3==1 else 1.78)
	b.led(Vector3(mid,y-.461,z-.205),Vector3(w-.102,.044,.067),LEMON,1.66,1)
	var bays:=4 if w>=21.9 else 3
	var bay:=(w-3.34)/bays
	var slot:=_oriel_slot(i,k)
	if k==3 and i in [0,1,3,7,9]:
		var x:=x0+1.67+bay*1.5
		var ofs:=bay*.463
		trim.rail(Vector3(x0+.052,y,z+.095),Vector3(x-ofs,y,z+.095),2.24)
		trim.rail(Vector3(x+ofs,y,z+.095),Vector3(x1-.052,y,z+.095),2.24)
		_balcony(Vector3(x,y,z),ofs)
	elif slot>=0:
		var x:=x0+1.67+bay*(slot+.5)
		var ofs:=bay*.462
		trim.rail(Vector3(x0+.052,y,z+.095),Vector3(x-ofs,y,z+.095),2.24)
		trim.rail(Vector3(x+ofs,y,z+.095),Vector3(x1-.052,y,z+.095),2.24)
		_oriel(Vector3(x,y,z),ofs,i,k)
	else:
		trim.rail(Vector3(x0+.052,y,z+.095),Vector3(x1-.052,y,z+.095),2.24,true,k%3!=2,open)
	if open:
		for side:float in [-1.,1.]:
			var p:=Vector3(mid+side*w*.298,y,z+4.45)
			_planter(p,1.38,5.62 if i!=4 else 3.84,5 if i!=4 else 4)
		_bench(Vector3(mid,y,z+3.31),0.)

func _oriel_slot(i:int,k:int)->int:
	if k in [0,3,10]:return -1
	if i in LIFTS and k in [1,2,5,6,8,9]:return 2
	if i in [0,2,5,7,9] and k in [2,5,7]:return 1 if (i+k)%3!=1 else 0
	if i==4 and k in [4,6,8]:return 1
	if i==6 and k in [1,4,5]:return 1
	return -1

func _balcony(p:Vector3,r:float)->void:
	# Walk through the missing balustrade bay onto a cantilevered viewing deck.
	var reach:=1.966
	b.solid(p+Vector3(0,-.157,-reach*.5),Vector3(r*2.,.314,reach),P.CEDAR,Color("ac7440"))
	b.box(p+Vector3(0,-.316,-reach),Vector3(r*2.+.126,.284,.194),P.CARVE,DARK)
	b.led(p+Vector3(0,-.192,-reach-.112),Vector3(r*2.+.224,.085,.101),GOLD,2.25)
	trim.rail(p+Vector3(-r,0,-reach),p+Vector3(r,0,-reach),1.882)
	for side:float in [-1.,1.]:
		var q:=p+Vector3.RIGHT*r*side
		trim.rail(q+RIVER*reach,q+TOWARDS_CITY*.095,2.1)
		b.beam(q+Vector3(0,-.326,-reach),q+Vector3(0,-1.484,.622),.194,.197,P.WOOD,TIMBER)
		b.beam(q+Vector3(0,-.316,-reach),q+Vector3(0,-.316,.816),.164,.183,P.WOOD,DARK)
		b.post(q+Vector3(0,1.04,-reach),.075,2.08,P.WOOD,DARK,1)
		trim.lantern(q+Vector3(0,2.353,-reach),.508,true,0.,1)
		trim.fernpot(q+Vector3(-side*.379,0,-1.493),.289,true)

func _oriel(p:Vector3,r:float,i:int,k:int)->void:
	# Projecting enclosed timber galleries mark the two lift towers and break
	# up the long continuous balustrades. Both sides of each box have glazing.
	var reach:=1.316 if i in LIFTS else 1.683
	var tone:Color=Market.WINDOWS[(i+k)%6]
	var middle:=p+Vector3(0.,1.837,-reach)
	var edge:=p+Vector3(0.,0.,-reach)
	var depth:=reach+1.064
	b.solid(p+Vector3(0,1.792,(1.064-reach)*.5),Vector3(r*2.,3.584,depth),P.CEDAR,TIMBER)
	b.box(middle+RIVER*.08,Vector3(2.*r-.241,2.068,.154),P.GLASS,tone,0,Basis.IDENTITY,.822)
	b.box(edge+Vector3(0,.412,-.093),Vector3(r*2.-.243,.64,.141),P.CARVE,DARK)
	b.box(edge+Vector3(0,3.178,-.062),Vector3(r*2.-.176,.466,.113),P.CARVE,Work.WINE)
	b.box(edge+Vector3(0,-.12,depth*.5),Vector3(r*2.+.348,.246,depth+.463),P.WOOD,SOOT)
	b.led(edge+Vector3(0,-.086,-.257),Vector3(2.*r+.368,.092,.091),GOLD,2.676)
	b.led(edge+Vector3(0,3.419,-.199),Vector3(2.*r+.156,.074,.148),AMBER,1.97)
	for dy:float in [.787,2.926]:
		b.box(edge+Vector3(0,dy,-.204),Vector3(2.*r+.067,.125,.215),P.WOOD,DARK)
	for j:int in 5:
		var v:=edge+Vector3(r*(j*.5-1.),1.761,-.211)
		b.box(v,Vector3(.129,3.582,.192),P.WOOD,RED if j%2==0 else DARK)
		if j==0 or j==4:
			b.led(v+RIVER*.108,Vector3(.053,3.324,.055),GOLD,1.36)
	for side:float in [-1.,1.]:
		var q:=edge+Vector3.RIGHT*r*side
		b.box(q+Vector3(.066*side,1.897,depth*.5),Vector3(depth-.386,2.053,.134),P.GLASS,tone,0,Basis(UP,PI*.5),.681)
		b.beam(q-Vector3.UP*.173,q+Vector3(0,-1.341,reach+.8),.156,.162,P.WOOD,TIMBER,1)
		b.box(q+Vector3(0,3.27,.92),Vector3(.152,.122,2.677),P.WOOD,DARK)
	b.box(p+Vector3(0,1.92,1.127),Vector3(r*1.487,1.813,.141),P.GLASS,tone,1,Basis(UP,PI),.53)
	if i in LIFTS:
		trim.plaque("%02dF · %s"%[k+1,DISTRICT[k]],p+Vector3(0,2.051,1.223),r*1.357,.602,Details.SEA,LEMON,false,49.,0.)
	if k%2==1:
		roof.skirt(p.x-r-.112,p.x+r+.112,p.y+3.497,p.z-reach-.794,1.567,.517,.245,false)

func _joint(i:int,k:int,x0:float,x1:float,y:float,z:float)->void:
	var front:=_front(i,k)
	if i==0:
		if k>0:_edge(x0,y,z,35. if k==10 else 62.)
		if k<10:_close(x0+.84,y,front+1.42,1.718,false)
	elif i==7:
		if k==0:
			_edge(x0,y,10.4,62.)
		elif k==3:
			_edge(x0,y,z,6.44)
			_edge(x0,y,17.95,62.)
		elif k==10:
			_edge(x0,y,z,29.6)
		else:_edge(x0,y,z,62.)
		if k<10:_close(x0+.84,y,maxf(front+1.84,19.9 if k==3 else 0.),1.718,false)
	else:
		var other:float=LEDGES[i-1][k]
		if k>0 and absf(other-z)>.117:
			_edge(x0,y,minf(z,other),maxf(z,other))
		if k<10:
			var end:=maxf(front,_front(i-1,k))+2.36
			_close(x0,y,end,3.399,k in [0,3] or (i+k)%2==1)
			if k in [0,3]:
				var high:=maxf(z,other)+1.73
				trim.garland(Vector3(x0-1.67,y+3.85,high),Vector3(x0+1.67,y+3.85,high),4,.39,.363,true)
	if i==6:
		var stair:=Falls.Z0+Falls.GOING*k
		var opening:=stair+Falls.WIDTH-Falls.GOING
		if k>0:_edge(x1,y,z,opening)
		if k<10:
			_edge(x1,y,stair+Falls.WIDTH,62.)
			_close(x1-.84,y,maxf(front+2.,stair+4.27),1.718,false)
			if k in [0,1,3,6,8]:
				var q:=Vector3(x1-.815,y+2.87,front-1.4)
				trim.plaque("石梯",q,1.4,.56,Details.SEA,LEMON,false,64.)
				b.box(q+UP*.56,Vector3(.059,1.12,.074),P.METAL,Work.IRON,2)
	if i==9:
		if k>0:_edge(x1,y,z,35. if k==10 else 62.)
		if k<10:_close(x1-.84,y,front+1.36,1.718,false)

func _edge(x:float,y:float,a:float,end:float)->void:
	if end<=a+.054:return
	# Bulk behind the lit length of the short alley is never accessible.
	var visible:=minf(end,a+9.45)
	trim.rail(Vector3(x,y,a),Vector3(x,y,visible),2.43,true,true)
	if end>visible:
		b.solid(Vector3(x,y+.67,(visible+end)*.5),Vector3(.142,1.34,end-visible),P.MASON,BRICK)

func _close(x:float,y:float,z:float,w:float,roundel:bool)->void:
	var p:=Vector3(x,y,z)
	b.solid(p+UP*2.09,Vector3(w,4.28,.48),P.MASON,BRICK)
	b.box(p+Vector3(0,.39,-.263),Vector3(w,.77,.141),P.CEDAR,TIMBER,1)
	b.box(p+Vector3(0,3.49,-.324),Vector3(w,.157,.328),P.WOOD,DARK,1)
	if not roundel:return
	var center:=p+Vector3(0,2.086,-.304)
	var rot:=Basis(Vector3.RIGHT,PI*.5)
	b.post(center,.99,.194,P.WOOD,DARK,1,rot)
	b.post(center+Vector3.FORWARD*.122,.867,.041,P.LED,Color("da994c"),1,rot)
	for j:int in 9:
		var dx:=(j-4.)*.184
		var chord:=sqrt(.867*.867-dx*dx)*2.
		b.box(center+Vector3(dx,0,-.166),Vector3(.038,chord,.049),P.WOOD,DARK,2)
		if j%2==0:b.box(center+Vector3(0,dx,-.166),Vector3(chord,.038,.049),P.WOOD,DARK,2)
	trim.fernpot(p+Vector3(.91,0.,-.96),.41,true)

func _cliff_gallery(i:int,k:int,y:float,z:float)->void:
	var east:=i==7
	var x:=56. if east else 23.
	var side:float=-1. if east else 1.
	var rot:=Basis(UP,PI*.5)
	var start:=maxf(z+.67,18.47 if east and k==3 else z+.67)
	var limit:=35. if east else Falls.Z0+Falls.GOING*k+Falls.WIDTH-Falls.GOING-.48
	if limit<start+.71:return
	# The tall side walls enclosing the falls have their own shuttered windows,
	# rather than repeating a blank back wall the full height of the stair.
	var front:=_front(i,k)
	var glazing:=front+1.655
	for j:int in 8:
		var depth:=glazing+j*3.54
		if depth>limit+1.35 and not east:break
		var p:=Vector3(x-1.606*side,y+2.01,depth)
		var already:=j<2 and (i==7 or k%2==1)
		if not already:
			var shade:=.71 if (j+k)%5!=0 else .117
			b.box(p,Vector3(2.16,2.18,.16),P.GLASS,Color("faba6f"),1,rot,shade)
			for q:float in [-1.,1.]:
				b.box(p+Vector3(.039*side,q*1.109,0.),Vector3(.173,.124,2.411),P.WOOD,DARK,1)
				b.box(p+Vector3(.039*side,0.,q*1.126),Vector3(.142,2.25,.164),P.WOOD,DARK,1)
		b.box(p+Vector3(.043*side,-1.41,0.),Vector3(.164,.55,2.283),P.CARVE,TIMBER,2)
		b.box(p+Vector3(.069*side,0.,1.662),Vector3(.17,4.068,.231),P.WOOD,DARK,1)
	var n:=maxi(1,roundi((limit-start)/4.54))
	b.box(Vector3(x+.07*side,y+3.986,(start+limit)*.5),Vector3(.39,.254,limit-start),P.CARVE,SOOT,1)
	b.led(Vector3(x+.278*side,y+3.877,(start+limit)*.5),Vector3(.057,.046,limit-start),AMBER,1.185,1)
	for j:int in n+1:
		var p:=Vector3(x-.068*side,y,lerpf(start,limit,float(j)/n))
		b.box(p+UP*2.037,Vector3(.188,4.098,.186),P.WOOD,TIMBER,1)
		b.box(p+UP*3.711,Vector3(.578,.188,.329),P.CARVE,Work.WINE,1)
		b.beam(p+UP*2.947,p+Vector3(.01,3.907,.841),.105,.136,P.WOOD,RAW,2)
		b.beam(p+UP*2.947,p+Vector3(.01,3.907,-.841),.105,.136,P.WOOD,RAW,2)
		if (j+k)%3==1:
			b.box(p+Vector3(side*.233,3.647,0),Vector3(.791,.084,.104),P.WOOD,DARK,1)
			trim.lantern(p+Vector3(side*.461,3.042,0),.498,false,.38,1)
		if (j+k)%4==0 and j<n:
			var q:=p+Vector3(.16*side,.69,.81)
			b.box(q,Vector3(.374,.456,1.163),P.CEDAR,Work.WINE,1)
			trim.leaves(q+Vector3(side*.147,.25,.0),.879,12)

func _return_panels(x0:float,x1:float,y:float,z:float)->void:
	for sign_x:float in [-1.,1.]:
		var x:=x0+1.65 if sign_x<0. else x1-1.65
		var basis:=Basis(UP,-sign_x*PI*.5)
		for j:int in 2:
			var p:=Vector3(x,y+1.99,z+1.67+j*3.54)
			b.box(p,Vector3(2.15,2.18,.132),P.GLASS,Color("ffa653"),1,basis,.51)
			for k:float in [-1.,1.]:
				b.box(p+Vector3(.034*sign_x,1.096*k,0),Vector3(.182,.119,2.419),P.WOOD,DARK,1)
				b.box(p+Vector3(.034*sign_x,0,1.119*k),Vector3(.142,2.26,.132),P.WOOD,DARK,1)

func _rear(i:int,mid:float,w:float,y:float,z:float,n:int)->void:
	var span:=(w-3.34)/n
	for j:int in n:
		var p:=Vector3(mid+(j+.5-n*.5)*span,y,z+.031)
		var shade:Color=Market.WINDOWS[(i+j)%Market.WINDOWS.size()]
		b.box(p+UP*1.981,Vector3(span-.51,2.182,.136),P.GLASS,shade,0,Basis(UP,PI),.58)
		b.box(p+UP*.437,Vector3(span-.247,.87,.213),P.CEDAR,TIMBER,1)
		b.box(p+Vector3(0,.847,.107),Vector3(span,.116,.124),P.WOOD,DARK,1)
		if j%2==0:trim.lantern(p+Vector3(0,3.067,.736),.561,false,.786)
	for j:int in n+1:
		var p:=Vector3(mid+(j-n*.5)*span,y,z+.491)
		trim.pillar(p,4.01,TIMBER,true,false,false)
	b.box(Vector3(mid,y+3.897,z+.26),Vector3(w-1.417,.27,.395),P.CARVE,Work.WINE)
	b.led(Vector3(mid,y+3.684,z+.469),Vector3(w-1.416,.046,.118),GOLD,1.58)
	trim.plaque("观光电梯" if i in LIFTS else DISTRICT[i],Vector3(mid,y+3.387,z+.513),4.05,.767,Details.INK,LEMON,true,89.,0.)

func _planter(p:Vector3,r:float,height:float,kind:int)->void:
	b.post(p+UP*.172,r,.344,P.MASON,BRICK)
	b.post(p+UP*.347,r+.068,.117,P.SLATE,SLATE)
	b.post(p+UP*.422,r*.924,.048,P.STONE,Work.DARK)
	b.body(p+UP*.547,Vector3(r*1.81,1.14,r*1.81))
	trim.leaves(p+UP*.69,r*.956,17)
	if world and world.has_method("tree"):
		world.tree(p+UP*.414,height,kind)

func _bench(p:Vector3,yaw:float)->void:
	var rot:=Basis(UP,yaw)
	for k:int in 5:
		b.box(p+rot*Vector3(0,.491,.105*k-.21),Vector3(2.435,.073,.099),P.WOOD,RAW,1,rot)
		if k<3:b.box(p+rot*Vector3(0,.728+.111*k,.279+.028*k),Vector3(2.435,.102,.071),P.WOOD,RAW,1,rot)
	for k:float in [-1.,1.]:
		b.box(p+rot*Vector3(k*.96,.263,0.),Vector3(.136,.514,.514),P.METAL,Work.IRON,1,rot)
		b.box(p+rot*Vector3(k*.96,.687,.379),Vector3(.083,.689,.081),P.METAL,Work.IRON,1,rot)
	b.body(p+UP*.424,Vector3(2.429,.853,.646),rot)

func _glyphs(mesh:Mesh,p:Vector3,color:Color,glow:float,yaw:float=PI)->void:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=.41
	mat.metallic=.2
	mat.emission_enabled=true
	mat.emission=color
	mat.emission_energy_multiplier=.1
	mat.set_meta("glow",glow)
	_text_mats.append(mat)
	var letters:=MeshInstance3D.new()
	letters.mesh=mesh
	letters.position=p
	letters.rotation.y=yaw
	letters.material_override=mat
	letters.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(letters)

func _crown()->void:
	# Large three-dimensional roof letters on an open bronze truss.
	var p:=Vector3(-25.5,56.479,5.67)
	for j:int in 3:
		var x:=float(1-j)*4.193
		var q:=p+Vector3.RIGHT*x
		for side:float in [-1.,1.]:
			var base:=q+Vector3(side*1.367,-3.51,.26)
			b.box(base+UP*2.781,Vector3(.141,5.57,.164),P.METAL,SOOT)
			b.beam(base+UP*3.68,base+Vector3(0,1.344,2.955),.146,.113,P.METAL,SOOT)
		b.glow(q+RIVER*.36,7.1,6.8,Color("ff8529"),.17)
	_glyphs(preload("res://art/hongya_crown.res"),p+RIVER*.27,Color("ffba48"),2.16)
	for y:float in [-2.11,-.33,1.53]:
		b.box(p+Vector3(0,y,.031),Vector3(12.89,.194,.131),P.METAL,Work.IRON)
	# Deep red illuminated fascia on the four-storey market hall.
	var board:=Vector3(-5.5,23.831,4.920)
	b.box(board,Vector3(14.57,1.385,.316),P.WOOD,SOOT)
	for x:float in [-6.72,-2.59,2.59,6.72]:
		b.box(board+Vector3(x,.572,1.47),Vector3(.133,.139,2.966),P.WOOD,DARK)
	for k:float in [-1.,1.]:
		b.led(board+Vector3(0,k*.653,-.17),Vector3(14.56,.074,.092),GOLD,1.71)
		b.box(board+Vector3(k*7.181,0,-.17),Vector3(.112,1.259,.087),P.METAL,GILT)
	_glyphs(preload("res://art/hongya_plaque.res"),board+RIVER*.249,Color("ff7738"),1.86)
	var main_gate:=Vector3(-5.5,7.,3.644)
	for s:float in [-1.,1.]:
		var q:=main_gate+Vector3.RIGHT*5.258*s
		trim.pillar(q,4.421,RED,true,true,false)
		trim.drops(q+Vector3(-.52*s,3.39,-.54),2,.838,.588)
		b.beam(q+UP*3.24,q+Vector3(0,4.289,2.126),.211,.19,P.WOOD,TIMBER)
		b.box(q+Vector3(0,4.204,1.631),Vector3(.27,.227,3.638),P.WOOD,SOOT)
	b.box(main_gate+UP*4.067,Vector3(11.847,.391,.679),P.CARVE,DARK)
	roof.skirt(-11.96,.96,11.313,1.423,3.875,.93,.736,true)
	trim.plaque("纸盐河巷",main_gate+Vector3(0,3.49,-.45),5.34,1.025,Details.SEA,LEMON,true,148.)
	trim.garland(Vector3(-10.758,10.319,3.495),Vector3(-.242,10.319,3.495),9,.148,.379,false)

func _landmarks()->void:
	# Side-facing tavern blades, strings of lanterns and cliffside verandas.
	for row:Array in [
		[-113.4,19.4,3.117,"巴渝码头",Details.SEA],
		[-93.29,30.44,7.177,"山城客舍",Details.CLAY],
		[-62.46,18.813,2.165,"糍粑",Details.SEA],
		[-57.16,34.711,8.018,"临江茶楼",Details.CLAY],
		[-33.04,40.428,3.663,"巴渝饭店",Details.SEA],
		[-18.458,28.83,3.23,"老火锅",Details.CLAY],
		[6.46,35.87,2.062,"山城夜色",Details.SEA],
		[19.41,19.081,1.287,"重庆小面",Details.CLAY],
		[59.42,28.804,3.38,"洪崖茶社",Details.SEA],
		[78.4,37.463,5.832,"嘉陵阁",Details.CLAY],
		[96.13,32.27,4.556,"江上人家",Details.SEA],
		[108.16,19.31,5.373,"重庆",Details.CLAY]
	]:
		var p:=Vector3(row[0],row[1],row[2])
		var c:Color=row[4]
		var h:=5.294
		b.box(p,Vector3(1.612,h,.441),P.CARVE,c)
		trim.banner(p+RIVER*.256,str(row[3]),c,h,1.539,PI,false)
		for s:float in [-1.,1.]:
			b.led(p+Vector3(.792*s,0,-.249),Vector3(.074,h,.062),AMBER,1.72)
			b.box(p+Vector3(0,2.256*s,1.357),Vector3(.171,.17,3.128),P.METAL,Work.IRON)
		for arm:float in [-1.,1.]:
			b.led(p+Vector3(0,arm*h*.5,-.224),Vector3(1.673,.057,.054),GOLD,1.67)
	for row:Array in [[-116.23,20.,4.11],[-96.56,24.4,6.18],[-74.15,19.67,3.14],[-37.67,24.63,8.32],[-34.51,33.61,3.234],[-16.67,28.96,3.27],[5.66,25.02,2.07],[21.2,33.76,2.97],[57.75,25.01,3.27],[73.29,20.331,3.53],[97.3,29.5,4.617],[115.84,19.91,6.27]]:
		var anchor:=Vector3(row[0],row[1],row[2])
		b.box(anchor+Vector3(0,.637,.859),Vector3(.119,.133,2.471),P.WOOD,DARK)
		trim.drops(anchor,5,1.131,.792)
	for x:float in [-108.,-86.7,-67.62,-47.18,-26.23,-6.719,13.74,65.,86.88,107.39]:
		b.point(Vector3(x,9.92,6.382),Color("ffae58"),1.34,7.53)
	for x:float in [-32.6,-16.7,5.74,21.11,76.818,97.31]:
		trim.drops(Vector3(x,15.037,2.113 if x<30. else 4.113),4,1.044,.76)
	# A stone gate-pier group at either end leaves the pavement clear.
	for x:float in [-120.98,121.74]:
		var p:=Vector3(x,7.,3.968)
		var side:float=signf(x)
		for n:int in 3:
			var h:=5.23 if n==0 else 3.412-float(n-1)*.79
			var q:=p+Vector3(side*(n*1.857),0,0.)
			b.solid(q+UP*h*.5,Vector3(1.434,h,1.58),P.MASON,BRICK)
			b.box(q+UP*.315,Vector3(1.928,.63,2.03),P.SLATE,SLATE)
			b.box(q+UP*(h-.203),Vector3(1.753,.354,1.87),P.CARVE,BRONZE)
			b.led(q+UP*(h+.024),Vector3(1.76,.086,1.89),GOLD,1.79)
			roof.hip(q+UP*(h+.207),2.319,2.126,.779,.17,Color("494848"),false)
		trim.banner(p+Vector3(0,2.987,-.821),"洪崖洞",Work.INK,2.783,.923,PI,false)

func _plaza()->void:
	# Original bronze interpretation of the mountain-shaped sculpture, with
	# a skyline of stilt dwellings set between the three ascending strokes.
	var p:=Vector3(-14.38,53.,52.777)
	b.solid(p+UP*.304,Vector3(8.593,.608,3.257),P.MASON,BRICK)
	b.box(p+UP*.618,Vector3(7.944,.244,2.835),P.SLATE,SLATE)
	for j:int in 3:
		var h:float=[7.844,11.632,6.866][j]
		var axis:=p+Vector3((j-1.)*3.032,.71,0)
		b.box(axis+UP*h*.5,Vector3(1.222,h,1.39),P.METAL,BRONZE)
		for side:float in [-1.,1.]:
			b.led(axis+Vector3(.581*side,h*.5,-.718),Vector3(.065,h,.082),GOLD,1.23)
		for level:int in 4:
			var q:=axis+UP*(h-.726-level*1.541)
			b.box(q,Vector3(1.746,.789,1.594),P.CARVE,RELIEF)
			for sign_x:float in [-1.,1.]:
				b.beam(q+Vector3(sign_x*1.076,.427,0.),q+Vector3(0.,.886,0.),1.861,.146,P.METAL,BRONZE)
			for sign_z:float in [-1.,1.]:
				b.box(q+Vector3(0,0,.812*sign_z),Vector3(1.116,.413,.087),P.GLASS,GOLD,0,Basis.IDENTITY,.69)
	for j:int in 2:
		var a:=p+Vector3(j*3.032-3.032,1.334,-.137)
		var q:=a+Vector3(3.032,3.096 if j==0 else 2.044,0)
		b.beam(a,q,1.066,.577,P.METAL,BRONZE)
		for m:int in 10:
			var step:=a.lerp(q,(m+.5)*.1)
			b.box(step,Vector3(.438,.223,1.317),P.METAL,GILT,1)
	b.box(p+UP*1.583,Vector3(6.837,1.781,1.749),P.METAL,BRONZE)
	trim.plaque("记忆山城",p+Vector3(0,1.473,.942),3.83,.858,Details.INK,LEMON,true,98.,0.)
	b.body(p+UP*3.16,Vector3(7.6,5.61,2.88))
	for x:float in [-106.,-96.16,-78.43,-58.67,-39.69,-25.46,2.26,16.36,58.118,72.89,96.44,103.83,114.63]:
		var z:=b.rng.randf_range(48.87,57.241)
		_planter(Vector3(x,TOP,z),1.227,b.rng.randf_range(5.43,8.22),5 if x<20. else 1)
		_bench(Vector3(x,TOP,z+2.172),PI)
	for x:float in [-112.,-84.,-52.63,-33.28,8.67,29.67,66.77,85.46,111.17]:
		var q:=Vector3(x,53.,58.256)
		b.post(q+UP*1.891,.137,3.78,P.METAL,Work.IRON)
		b.post(q+UP*.348,.27,.692,P.SLATE,SLATE)
		b.box(q+UP*3.56,Vector3(1.81,.133,.131),P.METAL,BRONZE)
		for s:float in [-1.,1.]:
			trim.lantern(q+Vector3(.747*s,2.912,0),.546,true,.269,0,true)
		b.body(q+UP*1.114,Vector3(.444,2.238,.43))
