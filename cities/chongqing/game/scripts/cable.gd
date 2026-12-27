extends Node3D
## Two counterbalanced cabins on paired carrying ropes. World units in metres.
const Craft=preload("res://scripts/craft.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const LANES:=[356.,364.]
const STOPS:=[Vector3(360.,63.8,458.5),Vector3(360.,54.3,1124.8)]
const TITLE:=["新华路","上新街"]
const BASE:=[53.,42.]
const WHITE:=Color("ece9db")
const INK:=Color("1e2c32")
const VERMILION:=Color("df211b")
const METAL:=Color("8e999c")
const GOLD:=Color("ffcb63")
const BLUE:=Color("084451")
const FROST:=Color("bbd0d6")
const DROP:=11.25
const SUSPENSION:=5.77
const DURATION:=54.8
var w
var q:=Craft.new(self)
var cars:Array[Node3D]=[]
var coaches:=[]
var teleport:=Vector3.INF
var riding:=false
var arrival:=Vector3.INF
var time:=0.
var index:=0
var seat:=0
var trip:=.0
var door:=.0
var idle:=35.
var previous:=0.
var moving:=false
var panes:=StandardMaterial3D.new()
var doors:Array=[]
var tab:=.0
func build(world):
	w=world
	panes.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	panes.albedo_color=Color(.5,.73,.82,.063)
	panes.roughness=.22
	panes.cull_mode=BaseMaterial3D.CULL_DISABLED
	panes.disable_receive_shadows=true
	for i in 2:
		_station(i)
		_ropes(i)
		_car(i)
	q.finish()
	_position()
func update_time(_hour:float,dark:float):
	q.time(dark)
	for c in coaches:c.time(dark)

func _glass(pack:RefCounted,p:Vector3,d:Vector3):
	pack.materials["pane"]=panes
	pack.box(p,d,FROST,"pane")

func _station(i:int):
	var f:=1. if i==0 else -1.
	var s:Vector3=STOPS[i]
	var h:float=s.y-BASE[i]
	var entry:=s-Z*f*7.4
	var under:=entry-Y*h
	var road:=under-Z*f*2.8
	var face:=PI if f>0. else .0
	# The open space below the platform keeps the path to the stone stair clear.
	for sign:float in [-1.,1.]:
		var outer:=s+X*sign*9.6
		for j in 4:
			var pole:=outer+Z*(4.9-5.14*j)*f
			q.box(pole+Y*(3.69-h*.5),Vector3(.86,h+7.38,.85),Color("aca694"),"wall",true)
			q.box(pole-Y*(h-.68),Vector3(1.15,1.36,1.15),Color("777469"),"stone")
			q.box(pole+X*sign*.444+Y*(3.72-h*.5),Vector3(.057,h+6.98,.47),GOLD,"strip")
			q.beam(pole-Y*3.94,pole-X*sign*2.6-Y*.61,.47,.57,WHITE,"wall")
		q.box(outer+Y*3.03-Z*f*2.93,Vector3(.13,6.08,16.48),Color("336375"),"glass",true)
		for j in 15:
			var vane:=outer+X*sign*.32+Y*3.19+Z*f*(-11.2+1.154*j)
			q.box(vane,Vector3(.39,6.34,.078),Color("ddd9ca"),"metal",false,.72)
		q.box(outer+X*sign*.35+Y*6.56-Z*f*2.97,Vector3(.61,1.1,16.79),BLUE,"paint")
		q.signboard("长 江 索 道   ·   "+TITLE[i]+" 站",outer+X*sign*.67+Y*6.57-Z*f*3.,sign*PI*.5,.62,WHITE,true,350.)
		q.box(outer+Z*f*5.4+Y*2.39-X*sign*.55,Vector3(1.65,4.86,.52),WHITE,"white",true)
		q.box(road+X*sign*4.+Y*1.4,Vector3(.093,2.8,.09),INK,"metal")
		q.box(road+X*sign*4.+Y*2.87,Vector3(.33,.3,.33),GOLD,"lamp")
		q.rail(s+X*sign*5.81+Z*f*5.36,outer+Z*f*5.36,1.83)
		q.rail(s+X*sign*1.65+Z*f*2.33,s+X*sign*1.65+Z*f*5.41,1.8)
		for j:float in [-1.,1.]:
			var shoe:=s+X*sign*4.+Z*f*4.46+X*j*.5+Y*5.87
			q.tube(shoe,shoe+Y*1.61,.19,INK)
			q.tube(shoe+X*.13,shoe-X*.13,.37,METAL)
		for j:float in [-4.,4.]:
			var chain:=s+Z*f*j+Y*6.44+X*sign*2.
			q.tube(chain-X*1.73,chain+X*1.73,.058,WHITE,"lamp")
		for j in range(8):
			var p:=s+Z*f*(-4.8+j*1.22)+X*sign*1.8
			q.box(p+Y*.041,Vector3(.272,.046,1.13),GOLD,"paint")
	q.box(s-Z*f*7.45-Y*.37,Vector3(19.5,.745,7.92),WHITE,"slate",true)
	q.box(s+Z*f*.955-Y*.37,Vector3(4.,.744,9.04),WHITE,"slate",true)
	q.rail(s+Z*f*5.42-X*1.68,s+Z*f*5.42+X*1.68,1.18)
	for u:float in [-1.,1.]:
		q.box(s+Z*f*.955-Y*.37+X*u*7.9,Vector3(3.84,.746,9.04),WHITE,"slate",true)
		q.collider(s+X*u*2.02+Y*.494+Z*f*.7,Vector3(.084,1.,9.44))
		q.collider(s+X*u*6.+Y*.494+Z*f*.7,Vector3(.084,1.,9.44))
		q.collider(s+X*u*4.+Y*.494-Z*f*3.5,Vector3(3.9,1.,.054))
		var b:=s+X*u*6.12-Z*f*11.11
		q.box(b+Y*3.12,Vector3(7.48,6.24,.28),BLUE,"paint",true)
		q.signboard("长  江  索  道",b-Z*f*.22+Y*4.32,face,.94,GOLD,true)
		q.signboard("YANGTZE  RIVER  CABLEWAY",b-Z*f*.22+Y*3.24,face,.298,WHITE)
	q.box(s-Z*f*2.98+Y*7.22,Vector3(20.92,.82,17.93),WHITE,"slate",true)
	q.box(s-Z*f*2.98+Y*7.75,Vector3(21.23,.25,18.22),INK,"metal")
	q.box(s-Z*f*2.98+Y*7.55,Vector3(21.1,.096,18.12),GOLD,"glow")
	var br:=s+Y*7.03+Z*f*6.09
	q.box(br,Vector3(20.5,1.52,.32),VERMILION,"paint")
	q.signboard("长   江   索   道",br+Z*f*.181,PI-face,1.23,WHITE,true,490.)
	q.box(entry-Z*f*1.85+Y*(1.81-h*.5),Vector3(4.76,h+3.62,3.56),BLUE,"paint",true)
	for j in 2:
		var np:=entry if j==0 else under-Z*f*3.7
		var dir:=f if j==0 else -f
		var angle:=PI if dir<0 else .0
		for edge:float in [-1.,1.]:
			q.box(np+X*edge*.51+Y*1.24,Vector3(.99,2.48,.188),METAL,"metal")
			q.box(np+X*edge*1.16+Y*1.24,Vector3(.19,2.48,.242),GOLD,"paint")
		q.box(np+Y*2.91,Vector3(4.31,.72,.354),BLUE,"paint")
		q.signboard("↓    出站    EXIT" if j==0 else "上楼乘索道    ↑",np+Z*dir*.185+Y*2.91,angle,.39,WHITE)
		q.box(np+X*1.52+Y*1.32,Vector3(.22,.41,.186),WHITE,"paint")
		q.ball(np+X*1.52+Y*1.32+Z*dir*.118,Vector3(.116,.116,.092),Color("94ffcb"),"lamp")
	for j in 11:
		q.box(s+Z*f*(4.35-.981*j)+Y*.017,Vector3(.23,.016,.784),Color("eabb57"),"paint")
	q.box(s-Z*f*3.55+Y*3.99,Vector3(4.2,.72,.15),BLUE,"paint")
	q.signboard("前往  "+TITLE[1-i]+"   ↑",s-Z*f*3.66+Y*3.98,face,.382,WHITE)
	q.tube(s-Z*f*3.56+Y*4.1,s-Z*f*3.56+Y*6.84,.062,INK)

func _sag(i:int,t:float)->Vector3:
	var v:Vector3=STOPS[0].lerp(STOPS[1],t)
	v.x=LANES[i]
	v.y+=.08-4.*DROP*t*(1.-t)
	return v
func _ropes(i:int):
	for j in 64:
		var a:=_sag(i,j/64.)+Y*SUSPENSION
		var b:=_sag(i,(j+1)/64.)+Y*SUSPENSION
		for sign in [-1.,1.]:
			q.tube(a+X*sign*.49,b+X*sign*.49,.047,INK)
		q.tube(a-Y*.56,b-Y*.56,.03,INK)
		if j%6==4:
			q.ball(a,Vector3(.32,.32,.32),Color("e04821"),"paint")
func _car(i:int):
	var cab:=Node3D.new()
	add_child(cab)
	cars.append(cab)
	var c:=Craft.new(cab,true)
	coaches.append(c)
	var pieces:=[]
	var white:=Color("f4e5c8")
	var wine:=Color("940d16")
	var black:=Color("151d22")
	var bright:=Color("fe3921")
	# The metal skirt turns each corner with a chamfer, then returns on the inside.
	for row in [[-.21,.26,INK,"metal"],[-.077,.135,wine,"paint"],[.033,.074,white,"paint"],[.178,.224,VERMILION,"paint"],[.384,.28,bright,"paint"],[.555,.063,GOLD,"paint"],[.643,.096,wine,"paint"],[.72,.064,white,"paint"],[2.06,.121,VERMILION,"paint"],[2.192,.125,bright,"paint"],[2.304,.074,INK,"metal"],[2.37,.059,white,"paint"]]:
		var p:=Y*float(row[0])
		var thick:float=row[1]
		for side:float in [-1.,1.]:
			c.box(p+Z*side*3.08,Vector3(2.86,thick,.083),row[2],row[3])
			for z:float in [-1.,1.]:
				var v:=p+X*side*1.665+Z*z*1.884
				c.box(v,Vector3(.089,thick,1.946),row[2],row[3])
				c.beam(p+X*side*1.407+Z*z*3.086,p+X*side*1.684+Z*z*2.81,.102,thick,row[2],row[3])
	c.box(-Y*.095,Vector3(3.32,.19,5.84),Color("373d3f"),"base")
	c.box(-Y*.061,Vector3(2.92,.122,6.1),Color("373d3f"))
	c.box(Y*2.295,Vector3(3.31,.134,5.79),white,"paint")
	c.box(Y*2.29,Vector3(2.9,.148,6.1),white,"paint")
	c.box(Y*2.42,Vector3(3.21,.126,5.78),Color("b19677"),"metal")
	c.box(Y*2.535,Vector3(2.74,.17,4.84),METAL,"metal")
	for j in range(-6,7):
		c.box(X*.228*j,Vector3(.011,.01,5.79),black)
	for sign:float in [-1.,1.]:
		var end:=Z*sign*3.083
		var face:=.0 if sign>0 else PI
		_glass(c,end+Y*1.37,Vector3(2.74,1.33,.014))
		c.signboard("长　江　索　道",end*1.019+Y*.349,face,.267,WHITE,true,180.)
		c.signboard("YANGTZE  RIVER   ·   0"+str(i+1),end*1.019+Y*.145,face,.092,white,false,90.)
		c.tube(end-Y*.022-Z*sign*.2,-Z*sign*2.86-X*1.3-Y*.17,.04,black)
		for side:float in [-1.,1.]:
			var v:=end+X*side*1.386
			c.box(v+Y*1.362,Vector3(.095,1.29,.108),black,"paint")
			c.beam(v-X*side*.026+Y*1.37,v+X*side*.295-Z*sign*.275+Y*1.37,.132,1.29,VERMILION,"paint")
			c.box(v-X*side*.225+Y*.369+Z*sign*.052,Vector3(.253,.166,.044),black)
			c.ball(v-X*side*.225+Y*.366+Z*sign*.085,Vector3(.144,.118,.057),Color("ffe6a5"),"lamp")
			var wall:=X*side*1.663+Z*sign*1.876
			_glass(c,wall+Y*1.37,Vector3(.019,1.233,1.846))
			c.tube(wall-X*side*.176-Z*.922+Y*1.,wall-X*side*.176+Z*.922+Y*1.,.027,METAL)
			c.box(wall-X*side*.072+Y*.38,Vector3(.039,.714,1.93),Color("dbcfb6"))
			for y in [1.92,.76]:
				c.box(wall+Y*y,Vector3(.121,.044,1.91),black,"paint")
			for z:float in [-.91,.0,.93]:
				c.box(wall+Z*sign*z+Y*1.374,Vector3(.131,1.36,.061),black,"paint")
				c.box(wall+Z*sign*z+Y*1.374,Vector3(.139,1.36,.023),METAL,"metal")
			var bank:=wall-X*side*.294
			c.box(bank+Y*.469,Vector3(.433,.089,1.568),Color("983d2d"),"paint")
			c.box(bank+Y*.267,Vector3(.368,.4,1.375),Color("ddc8ac"))
			c.box(wall-X*side*.944+Y*2.204,Vector3(.093,.052,1.69),Color("fff1ca"),"lamp")
			c.tube(wall-X*side*.376+Y*2.034-Z*.928,wall-X*side*.376+Y*2.034+Z*.928,.02,METAL)
			for j:float in [-1.,1.]:
				var top:=wall-X*side*.376+Y*2.032+Z*j*.459
				c.tube(top,top-Y*.113,.014,black)
				for l:float in [-1.,1.]:c.tube(top-Y*.113,top-Y*.216+Z*l*.071,.013,GOLD)
				c.tube(top-Y*.216+Z*.073,top-Y*.216-Z*.073,.016,GOLD)
			var sash:=Node3D.new()
			cab.add_child(sash)
			var d:=Craft.new(sash,true)
			var p:=X*side*1.598+Z*sign*.466
			d.box(p+Y*.37,Vector3(.073,.74,.944),VERMILION,"paint")
			d.box(p+Y*.63,Vector3(.09,.112,.94),white)
			d.box(p+Y*2.09,Vector3(.075,.28,.95),VERMILION,"paint")
			d.box(p+Y*1.046,Vector3(.091,.055,.908),GOLD,"paint")
			_glass(d,p+Y*1.33,Vector3(.017,1.25,.924))
			for u:float in [-1.,1.]:
				d.box(p+Y*1.11+Z*u*.432,Vector3(.081,2.197,.07),INK,"paint")
				d.tube(p-X*side*.06+Y*.813+Z*u*.32,p-X*side*.06+Y*1.314+Z*u*.32,.016,METAL)
			d.finish()
			coaches.append(d)
			pieces.append([sash,side,sign])
		var bar:=end-Z*sign*.212+Y*.815
		c.tube(bar-X*1.45,bar+X*1.45,.032,METAL)
		c.tube(bar-X*1.45-Y*.115,bar+X*1.45-Y*.115,.014,METAL)
		c.box(end-Z*sign*.082+Y*.371,Vector3(2.78,.718,.033),Color("d6c9ae"))
		c.box(end-Z*sign*.158+Y*2.092,Vector3(1.375,.222,.12),INK,"paint")
		c.signboard("重庆   ·   "+TITLE[0 if sign<0 else 1]+"站",end-Z*sign*.218+Y*2.092,PI-face,.118,Color("ffcd76"),false,36.)
		var bogie:=X*sign*.49+Y*(SUSPENSION-.255)
		c.box(bogie,Vector3(.11,.195,4.14),INK,"metal")
		c.box(bogie-Y*.19,Vector3(.14,.111,3.47),GOLD,"paint")
		for k in range(-4,5):
			var p:=bogie+Z*k*.427+Y*.12
			c.tube(p-X*.114,p+X*.114,.149,METAL)
			c.tube(p-X*.167,p+X*.167,.082,black)
		for s:float in [-1.,1.]:
			var a:=X*sign*.474+Y*2.67+Z*s*1.93
			c.beam(a,bogie+Z*s*.291,.18,.228,VERMILION,"paint")
			c.beam(a+X*sign*.093,bogie+Z*s*.291+X*sign*.093,.028,.061,white)
			c.beam(a-Z*s*1.41,bogie+Z*s*.291,.121,.092,INK,"paint")
			c.box(a,Vector3(.34,.28,.43),INK,"metal")
	c.tube(Y*5.11-X*.624,Y*5.11+X*.624,.163,METAL)
	c.finish()
	doors.append(pieces)

func _lift(i:int,up:bool)->Vector3:
	var p:Vector3=STOPS[i]-Z*(5.98 if up else 12.66)*(1. if i==0 else -1.)
	if not up:p.y=BASE[i]
	return p
func stops()->Array:
	var result:=[]
	for i in 2:
		var side:=1. if i==0 else -1.
		var pt:Vector3=STOPS[i]+Z*side*.3
		result.append({"name":"长江索道 · "+TITLE[i],"pos":pt+Y*.081,"look":pt+X*(3.96 if i else -3.96)+Z*side*5.+Y*1.49,"desc":"按 E 乘索道，前往"+TITLE[1-i]+"。途中能转头看江景，转身可见对向轿厢。"})
	result.append({"name":"索道入口 · 新华路","pos":_lift(0,false)+Y*.063-Z*1.08,"look":STOPS[0]-Z*7.35-Y*6.86,"desc":"前方是直梯，按 E 上楼。穿过候车廊，就可以乘索道过江。"})
	return result
func _near(p:Vector3)->int:
	return 0 if p.z<810. else 1
func _action(p:Vector3,i:int)->int:
	if p.distance_to(_lift(i,false))<2.8:return 1
	if p.distance_to(_lift(i,true))<2.24:return 2
	if absf(p.y-STOPS[i].y)<1.5 and absf(p.x-360.)<9.42 and absf(p.z-STOPS[i].z)<5.99:return 3
	return 0
func hint(p:Vector3)->String:
	if riding:return "提前返回上车站"
	var i:=_near(p)
	match _action(p,i):
		1:return "乘直梯上楼  ·  "+TITLE[i]+"站"
		2:return "乘直梯下楼  ·  出站"
		3:return "乘长江索道到"+TITLE[1-i]
	return ""
func interact(p:Vector3)->String:
	var i:=_near(p)
	match _action(p,i):
		1:teleport=_lift(i,true)+Z*(2.85 if i==0 else -2.85)
		2:teleport=_lift(i,false)-Z*(2.95 if i==0 else -2.95)
		3:
			if moving:
				# Advance an unattended crossing to the next scheduled boarding.
				index=1-index
				moving=false
			riding=true
			seat=(index+i)%2
			arrival=STOPS[1-i]
			_depart()
			_position()
			return "长江索道  ·  开往"+TITLE[1-i]+"    轻移鼠标环顾两岸"
	return ""
func _depart():
	time=.0
	trip=.0
	door=1.
	moving=true
	previous=.0
	if w.sounds and riding:w.sounds.cue("bell",w.cam.global_position)
func _process(dt:float):
	if not moving:
		idle-=dt
		if idle<0. and minf(w.cam.global_position.distance_to(STOPS[0]),w.cam.global_position.distance_to(STOPS[1]))>29.:_depart()
		else:return
	time+=dt
	var f:=clampf((time-1.67)/DURATION,0.,1.)
	var ramp:=.148
	var edge:=minf(f,1.-f)
	var progress:=((edge*edge)/(2.*ramp) if edge<ramp else edge-.5*ramp)/(1.-ramp)
	trip=progress if f<.5 else 1.-progress
	door=1.-smoothstep(.238,1.53,time)+smoothstep(DURATION+1.77,DURATION+3.16,time)
	if riding and previous<.01 and trip>=.01 and w.sounds:w.sounds.cue("click",w.cam.global_position)
	previous=trip
	_position()
	if time>=DURATION+3.31:
		index=1-index
		trip=.0
		idle=34.
		moving=false
		if riding and w.sounds:w.sounds.cue("bell",w.cam.global_position)
		riding=false
func _position():
	var phase:=trip if index==0 else 1.-trip
	var sway:=sin(trip*PI)
	for i in 2:
		var t:=phase if i==0 else 1.-phase
		var car:Node3D=cars[i]
		car.position=_sag(i,t)
		car.rotation=Vector3(.0042*sway*cos(time*.871+i),0.,sway*.012*sin(time*1.423+3.07*i))
		for row in doors[i]:
			row[0].position.z=.778*door*row[2] if ((row[1]>0.)==(i==0)) else .0
func ride_view()->Transform3D:
	var sign:=1. if arrival.z>800. else -1.
	var heading:=Vector3(-.118*sign,-.077,sign).normalized()
	var view:=Transform3D(Basis.looking_at(heading,Y),Vector3(.18 if seat==0 else -.18,1.604,sign*2.264))
	return cars[seat].global_transform*view
func leave()->Vector3:
	riding=false
	return STOPS[0] if arrival.z>800. else STOPS[1]
func teleport_look()->Vector3:
	var i:=_near(teleport)
	var d:=1. if i==0 else -1.
	if teleport.y<STOPS[i].y-4.:return teleport-Z*d*16.+Y*1.7
	return STOPS[i]+Z*d*7.+Y*1.37
