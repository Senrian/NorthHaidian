extends RefCounted
## Split-level public route at Hongya Dicui. A cross-gallery returns the
## walker to the foot of each new flight, immediately behind the one below.
const Work=preload("res://scripts/hongya_batch.gd")
const Detail=preload("res://scripts/hongya_details.gd")
const P=Work.Paint
const BASE:=7.
const H:=4.6
const GOING:=4.65
const RUN:=8.2
const L:=26.55
const R:=34.75
const WIDTH:=2.5
const Z0:=4.
const EARTH:=Color("87755d")
const GNEISS:=Color("898575")
const WET:=Color("665e51")
const SLAB:=Color("aaa292")
const RUST:=Color("795240")
const GLOW:=Color("ffc75c")
var b:Work
var d:Detail
var city
var noise:=FastNoiseLite.new()

func _init(batch:Work,detail:Detail,world)->void:
	b=batch
	d=detail
	city=world
	noise.seed=3542061
	noise.frequency=.214
	noise.fractal_octaves=4

func build()->void:
	_scree(23.,38.,5.,53.,6.84,53.34,.94,0)
	_scree(38.,56.,4.,21.12,10.93,17.,1.42,1)
	_scree(38.,56.,19.55,53.16,24.48,35.14,1.84,2)
	# Return faces close the cleft where the two tiers of rock do not align.
	_sidewall(38.,7.,20.8,10.7,17.,13.)
	_sidewall(38.,20.8,53.,24.3,34.8,26.)
	_sidewall(56.,7.,20.8,10.7,17.,14.)
	_sidewall(56.,20.8,53.,24.3,34.8,26.)
	_steps()
	_gorge()
	for side:float in [-1.,1.]:
		_endcap(side)

func _surface(x:float,y:float,y0:float,y1:float,a:float,end:float,r:float)->Vector3:
	var u:=clampf((y-y0)/(y1-y0),0.,1.)
	var stratum:=sin(y*2.16+sin(x*.31)*.85)
	var seam:=absf(noise.get_noise_2d(x*1.67,y*.48))
	var z:=lerpf(a,end,u)+r*(noise.get_noise_2d(x,y)*1.4+stratum*.25+seam*.37)
	z+=r*.09*noise.get_noise_2d(x*5.,y*5.)
	return Vector3(x,y,z)

func _scree(x0:float,x1:float,y0:float,y1:float,z0:float,z1:float,swell:float,zone:int)->void:
	var sheet:=b.sample(2,(x0+x1)*.5)
	var nx:=ceili((x1-x0)*2.1)
	var ny:=ceili((y1-y0)*2.45)
	for j:int in ny+1:
		for i:int in nx+1:
			var x:=lerpf(x0,x1,float(i)/nx)
			var y:=lerpf(y0,y1,float(j)/ny)
			if j>0 and j<ny and i>0 and i<nx:
				y+=b.rng.randf_range(-.13,.13)
				x+=b.rng.randf_range(-.126,.126)
			var p:=_surface(x,y,y0,y1,z0,z1,swell)
			var du:=_surface(x+.09,y,y0,y1,z0,z1,swell)-p
			var dv:=_surface(x,y+.09,y0,y1,z0,z1,swell)-p
			var n:=dv.cross(du).normalized()
			var moss:=smoothstep(-.12,.65,noise.get_noise_2d(x*.6+71.,y*.53))
			var tint:=GNEISS.lerp(EARTH,.49+.43*sin(y*1.93+x*.41)).lerp(Color("596047"),moss*.75)
			tint=tint.lerp(WET,.08+b.rng.randf()*.1).srgb_to_linear()
			tint.a=.32
			sheet.add(p,Vector2(x,-y),n,tint)
			if i>0 and j>0:
				var id:=sheet.points.size()-1
				sheet.cell(id-nx-2,id-nx-1,id,id-1)
	# Broken shelves of stone, vines and reeds at the natural ledges.
	var count:=int((x1-x0)*(y1-y0)*.182)
	for i:int in count:
		var x:=b.rng.randf_range(x0+.85,x1-.85)
		var y:=b.rng.randf_range(y0+1.,y1-1.08)
		var p:=_surface(x,y,y0,y1,z0,z1,swell)
		var r:=b.rng.randf_range(.41,1.53)
		if zone==0:r*=.69
		b.stone(p,Vector3(r*2.31,r*b.rng.randf_range(.53,1.26),r*1.25),EARTH.lerp(WET,b.rng.randf()))
		if i%3==0:
			d.leaves(p+Vector3(0,.37*r,-.49*r),r*.82,9)
			if i%9==0:_vine(p-Vector3.BACK*.57*r,2.6*r)

func _sidewall(x:float,y0:float,y1:float,z0:float,z1:float,length:float)->void:
	var sheet:=b.sample(2,x)
	var count:=ceili(y1-y0)
	for j:int in count+1:
		var u:=float(j)/count
		var y:=lerpf(y0,y1,u)
		var z:=lerpf(z0,z1,u)-.37
		for k:int in 2:
			var tint:=EARTH.srgb_to_linear()
			tint.a=.3
			sheet.add(Vector3(x,y,minf(62.866,z+float(k)*length)),Vector2(z+float(k)*length,y),Vector3.LEFT if x<50. else Vector3.RIGHT,tint)
		var n:=sheet.points.size()
		if j>0:sheet.cell(n-4,n-3,n-1,n-2)
	if x==38.:
		# Keep the rock wall set back from the 4F and 11F footbridges.
		b.body(Vector3(38.22,(y0+y1)*.5,41.8),Vector3(.35,y1-y0,34.))

func _vine(p:Vector3,h:float)->void:
	var prev:=p
	for j:int in 7:
		var t:=float(j+1)/7.
		var q:=p+Vector3(.19*sin(t*4.),-h*t,-.12-.71*t)
		b.beam(prev,q,.029,.032,P.WOOD,Color("61563b"),2)
		d.leaf_card(q,Vector3(.34,0.,.14),Vector3(.041,-.49,-.15),Color("c6d98d"),1)
		prev=q

func _deck(x0:float,x1:float,y:float,z0:float,z1:float,wood:bool=false)->void:
	var cx:=(x0+x1)*.5
	b.solid(Vector3(cx,y-.154,(z0+z1)*.5),Vector3(x1-x0,.308,z1-z0),P.CEDAR if wood else P.SLATE,Color("a15e36") if wood else SLAB)
	b.box(Vector3(cx,y-.287,z0-.02),Vector3(x1-x0,.209,.16),P.WOOD,RUST)
	b.led(Vector3(cx,y-.152,z0-.14),Vector3(x1-x0,.059,.074),GLOW,1.85)

func _steps()->void:
	b.solid(Vector3(32.28,6.65,5.43),Vector3(11.44,.7,3.),P.MASON,EARTH)

	for i:int in 10:
		var y:=BASE+H*i
		var z:=Z0+i*GOING
		var mid:=z+WIDTH*.5
		var front:=z+WIDTH-GOING
		var high:=y+H
		if i>0:
			_deck(23.,L,y,front,z+WIDTH,true)
			d.rail(Vector3(23.,y,front),Vector3(L,y,front))
		d.rail(Vector3(23.,y,z+WIDTH),Vector3(L,y,z+WIDTH))
		_deck(R,38.,high,z,z+GOING,true)
		_deck(L,R,high,z+WIDTH,z+GOING,true)
		d.rail(Vector3(R,high,z),Vector3(38.,high,z))
		if i<9:d.rail(Vector3(R,high,z+GOING),Vector3(38.,high,z+GOING))
		if i!=2 and i!=9:
			if i%2==0:d.leaves(Vector3(38.09,high+.31,z+1.364),1.096,13)
			d.rail(Vector3(37.95,high,z),Vector3(37.95,high,z+GOING))
		d.rail(Vector3(L,high,z+WIDTH+.04),Vector3(R,high,z+WIDTH+.04))
		# A continuous ramp under each flight keeps first-person movement smooth.
		var rot:=Basis(Vector3.BACK,atan2(H,RUN))
		var base:=Vector3((L+R)*.5,y+H*.5,mid)
		b.body(base-rot.y*.169,Vector3(sqrt(H*H+RUN*RUN),.37,WIDTH),rot)
		var count:=26
		for j:int in count:
			var t:=float(j+1)/count
			var p:=Vector3(lerpf(L,R,t)-RUN/count*.5,lerpf(y,high,t),mid)
			b.box(p-Vector3.UP*.107,Vector3(RUN/count+.009,.214,WIDTH),P.SLATE,SLAB.lerp(Color("928570"),b.rng.randf()*.41))
			b.box(p-Vector3(RUN/count*.5,.022,0),Vector3(.046,.053,WIDTH+.006),P.METAL,Work.BRASS,2)
			for k:float in [-1.,1.]:
				if j%3==0:
					b.led(p+Vector3(-RUN/count*.5-.021,-.071,k*.9),Vector3(.021,.045,.23),GLOW,1.61,1)
		for k:float in [-1.,1.]:
			var edge:=mid+k*(WIDTH*.5-.064)
			var a:=Vector3(L,y,edge)
			var q:=Vector3(R,high,edge)
			d.rail(a,q,2.06,true,true)
			b.beam(a-Vector3.UP*.19,q-Vector3.UP*.19,.188,.395,P.WOOD,Work.INK)
			b.beam(a-Vector3.UP*.197,q-Vector3.UP*.197,.199,.063,P.LED,GLOW,0,1.45)
			if k>0.:
				b.beam(a-Vector3.UP*.27,q-Vector3.UP*.27,WIDTH-.2,.154,P.CEDAR,Work.WINE)
		if i>0:
			b.body(Vector3((L+R)*.5,y+.57,z+.057),Vector3(RUN,1.26,.084))
		else:
			d.rail(Vector3(L,y,z-.09),Vector3(38.,y,z-.09),2.12,true,true,true)
			d.plaque("上行  ·  洪崖滴翠",Vector3(29.59,8.27,z-.176),4.11,.72,Detail.INK,Detail.LEMON,false)

		if i in [1,4,7]:_covered_flight(y,z)
		# Wooden cantilevers below the bridge decks.
		for x:float in [R+.29,37.65]:
			var foot:=Vector3(x,y-2.82,z+1.02)
			var p:=Vector3(x,high-.268,z+.2)
			b.beam(foot,p,.239,.25,P.WOOD,Work.WINE)
			b.beam(p+Vector3.BACK*.53,foot+Vector3.BACK*2.,.173,.218,P.WOOD,Work.DARK)
		var post_pos:=Vector3(23.42,y,z+.89)
		b.post(post_pos+Vector3.UP*1.28,.08,2.56,P.WOOD,Work.DARK)
		b.box(post_pos+Vector3(.295,2.49,0),Vector3(.771,.095,.102),P.WOOD,RUST)
		d.lantern(post_pos+Vector3(.56,1.93,0),.47,false,.328,1,true)
		d.plaque("%02d F"%[i+1],post_pos+Vector3(0,1.284,-.082),.83,.44,Detail.SEA,Detail.IVORY,false,44.)
		if i in [0,3,6,8]:

			for pole:Vector3 in [Vector3(23.6,y,z+.77),Vector3(37.65,high,z+.55)]:
				b.post(pole+Vector3.UP*2.48,.051,4.96,P.WOOD,Work.DARK,1)
			# Wires stay well above the walking surface, even at the last riser.
			d.garland(Vector3(23.6,y+4.9,z+.77),Vector3(37.65,high+4.5,z+.55),9,1.11,.48,true)
			b.point(Vector3(33.8,high+1.8,z+1.),Color("ffc277"),1.15,6.3)
	_deck(23.,L,53.,Z0+GOING*9+WIDTH,Z0+GOING*10,true)
	d.rail(Vector3(23.,53.,Z0+GOING*9+WIDTH),Vector3(L,53.,Z0+GOING*9+WIDTH))
	_deck(23.,38.,53.,Z0+GOING*10,63.)
	b.body(Vector3((L+R)*.5,6.87,7.13),Vector3(RUN,1.7,1.6))



func _covered_flight(y:float,z:float)->void:
	# Small covered flights interrupt the open stair and shelter the landings.
	var sheet:=b.sample(2,30.)
	var mid:=z+WIDTH*.5
	var incline:=H/RUN
	var A:=Vector3(L-.44,y+2.889,mid)
	var B:=Vector3(R+.44,y+H+3.369,mid)
	b.beam(A,B,3.038,.168,P.CEDAR,Work.DARK)
	b.beam(A+Vector3.UP*.77,B+Vector3.UP*.77,.179,.176,P.METAL,Work.IRON)
	b.beam(A+Vector3.UP*.877,B+Vector3.UP*.877,.083,.067,P.LED,GLOW,0,1.93)
	for side:float in [-1.,1.]:
		var prev:=Vector3.ZERO
		for j:int in 4:
			var v:=float(j)/3.
			for k:int in 13:
				var t:=float(k)/12.
				var bend:=pow(absf(2.*t-1.),4.)
				var x:=lerpf(L-.44,R+.44,t)
				var raise:=.7*v*(.42+.58*v)+.24*bend*pow(1.-v,2.)
				var p:=Vector3(x,y+3.157+(x-L)*incline+raise,mid+side*1.674*(1.-v))
				var normal:=Vector3(-incline,1.,side*(.19+.477*v)).normalized()
				sheet.add(p,Vector2(x,v*1.817),normal,Color("424747").srgb_to_linear())
				if j==0:
					if k>0:
						b.beam(prev,p,.158,.19,P.WOOD,Work.WINE)
						b.beam(prev+Vector3.UP*.068,p+Vector3.UP*.068,.221,.071,P.LED,GLOW,0,2.11)
					prev=p
				elif k>0:
					var idx:=sheet.points.size()-1
					sheet.cell(idx-14,idx-13,idx,idx-1,side>0.)
		for k:int in 3:
			var t:=.024+.478*float(k)
			var p:=Vector3(lerpf(L,R,t),y+H*t,mid+side*(WIDTH*.5-.082))
			b.post(p+Vector3.UP*1.554,.104,3.111,P.WOOD,Work.WINE)
			b.post(p+Vector3.UP*2.771,.127,.103,P.METAL,Work.BRASS,1)
			b.box(p+Vector3.UP*2.949,Vector3(.33,.197,.578),P.CARVE,Work.DARK,1)
			if side<0.:
				d.lantern(p+Vector3(0.,2.429,-.455),.453,false,.473)

func _torrent(top:Vector3,bottom:Vector3,width:float,spray:float,seed:float)->void:
	var sheet:=b.sample(3,top.x)
	var n:=maxi(9,ceili(width*6.))
	var m:=maxi(12,ceili(top.y-bottom.y)*2)
	for j:int in m+1:
		var v:=float(j)/m
		var c:=top.lerp(bottom,v)
		c.y=lerpf(top.y,bottom.y,v*(.12+.88*v))
		c.x+=.061*sin(v*18.+seed)*v
		c.z-=sin(v*PI)*.52
		for i:int in n+1:
			var u:=float(i)/n
			var x:=(u-.5)*width*(1.+spray*v*v)
			var p:=c+Vector3(x,0,0)
			var crease:=noise.get_noise_2d((u+seed)*31.,v*13.)
			p.z+=.16*crease+sin(u*17.+v*2.+seed)*.074
			p.y+=sin(u*27.+seed)*.054
			var pack:=Color(seed,clampf(width/8.,.125,1.),sqrt((top.y-bottom.y)/31.),1.)
			sheet.add(p,Vector2(u,v),Vector3(0,.51/(1.+v*4.),-1.).normalized(),pack)
			if i>0 and j>0:
				var idx:=sheet.points.size()-1
				sheet.cell(idx-n-2,idx-n-1,idx,idx-1)
	for i:int in 4:
		var p:=bottom+Vector3(b.rng.randf_range(-.54,.54)*width,.28+.195*float(i),b.rng.randf_range(-.55,.15))
		b.glow(p,width*(1.06+.15*i),2.1+.271*i,Color("cae7ec"),.69,2)
	b.post(top-Vector3.UP*.126,.31,.29,P.STONE,WET,1)

func _water(x0:float,x1:float,y:float,z0:float,z1:float,stage:int)->void:
	var c:=Vector3((x0+x1)*.5,y,(z0+z1)*.5)
	b.box(c-Vector3.UP*.075,Vector3(x1-x0,.151,z1-z0),P.WATER,Color("488984"))
	b.box(c-Vector3.UP*.494,Vector3(x1-x0,.73,z1-z0),P.STONE,WET)
	for i:int in 23:
		var x:=b.rng.randf_range(x0,x1)
		var edge:=x<x0+2.2 or x>x1-2.23
		var z:=b.rng.randf_range(z0+.5,z1) if edge else b.rng.randf_range(z1-1.3,z1+.71)
		var r:=b.rng.randf_range(.53,1.55)
		var p:=Vector3(x,y-.11,z)
		b.stone(p,Vector3(2.47*r,1.18*r,1.3*r),EARTH.lerp(WET,b.rng.randf()))
		if edge and i%2==0:d.leaves(p+Vector3.UP*.51*r,r*.83,12)
	if stage==0:
		b.body(Vector3(47.,8.35,12.3),Vector3(18.,3.,11.84))

func _gorge()->void:
	var front:=Z0+2.*GOING
	var level:=BASE+H*3.
	var stop:=front+GOING
	_deck(38.,56.,level,front,stop,true)
	d.rail(Vector3(38.,level,front),Vector3(52.78,level,front),1.94,true,true,true)
	# An east-side spur lets visitors take in both the whole upper cascade
	# and the four cliff characters without looking almost straight upwards.
	_deck(52.78,56.,level,6.44,front,true)
	d.rail(Vector3(52.78,level,6.44),Vector3(52.78,level,front),2.11,true,true,true)
	d.rail(Vector3(52.78,level,6.44),Vector3(56.,level,6.44),1.84,true,true,true)
	for x:float in [53.02,55.74]:
		d.lianting(Vector3(x,7.18,6.83),Vector3(x,7.18,13.14),13.38,1.28)
		b.stone(Vector3(x,7.17,7.09),Vector3(1.14,1.43,1.27),WET)
		b.box(Vector3(x,20.34,9.86),Vector3(.198,.29,6.94),P.WOOD,Work.WINE)
		b.beam(Vector3(x,18.041,9.3),Vector3(x,20.36,6.761),.176,.188,P.WOOD,Work.DARK)
	d.rail(Vector3(38.,level,stop),Vector3(56.,level,stop),2.14,true,true,true)
	_deck(38.,56.,53.,29.6,63.)
	d.rail(Vector3(38.,53.,29.6),Vector3(56.,53.,29.6),2.18,true,true,true)
	d.rail(Vector3(38.,53.,29.6),Vector3(38.,53.,Z0+GOING*9),2.1,true,true,true)
	d.rail(Vector3(38.,7.,5.1),Vector3(56.,7.,5.1),2.25,true,true,true)
	d.rail(Vector3(38.,7.,3.91),Vector3(38.,7.,5.1),2.2,true,false,true)
	d.rail(Vector3(56.,7.,5.1),Vector3(56.,7.,10.4),2.2,true,false,true)
	_water(38.,56.,7.21,5.13,12.98,0)
	_water(38.,56.,20.68,17.82,26.,1)
	# Water breaks around an outcrop before the second run beneath the bridge.
	_torrent(Vector3(43.25,50.93,32.85),Vector3(42.2,20.58,20.87),3.42,.33,.272)
	_torrent(Vector3(46.32,50.87,32.6),Vector3(46.67,20.52,20.24),2.41,.49,.549)
	_torrent(Vector3(41.17,50.84,33.1),Vector3(39.88,20.52,21.51),.98,.36,.895)
	_torrent(Vector3(47.48,50.77,33.3),Vector3(48.13,20.5,21.08),1.08,.29,.628)
	_torrent(Vector3(53.65,38.52,28.9),Vector3(53.41,20.64,21.49),1.18,.54,.16)
	_torrent(Vector3(46.23,20.49,13.22),Vector3(44.31,7.16,7.64),5.73,.34,.799)
	_torrent(Vector3(49.86,20.49,13.22),Vector3(49.21,7.12,7.91),1.14,.61,.9)
	_torrent(Vector3(41.59,20.51,13.14),Vector3(40.13,7.11,8.08),1.31,.49,.349)
	for stage:int in 2:
		var c:=Vector3(45.3,50.68,33.28) if stage==0 else Vector3(45.67,20.24,13.53)
		b.box(c,Vector3(10.45,.39,1.32),P.STONE,WET)
		if stage==1:b.led(c+Vector3(0,-.136,-.712),Vector3(10.29,.043,.056),Color("8ce8ec"),1.67)
	for k:int in 4:
		var y:=46.98-4.21*k
		var print_pos:=Vector3(51.039-.067*k,y,20.943+(y-20.8)*.335)
		b.stone(print_pos+Vector3.BACK*2.61,Vector3(5.41,5.94,3.88),GNEISS)
		var glyph:="洪崖滴翠"[k]
		var sign:=b.print_sign(glyph,print_pos,2.566,Color("ff4a21"),PI,690.,true,1.14)
		sign.rotation.x=.01
		b.glow(print_pos,4.1,4.1,Color("ff4211"),.12)
	for x:float in [39.4,53.86]:
		d.lianting(Vector3(x,6.96,13.7),Vector3(x,6.96,16.7),13.56,1.26)
		b.stone(Vector3(x,19.51,15.03),Vector3(2.4,2.36,3.7),EARTH)
		b.point(Vector3(x,21.24,19.16),Color("7bdaec"),1.73,7.3)
	for x:float in [40.37,45.63,50.42,54.33]:
		b.glow(Vector3(x,7.47,8.37),5.72,3.46,Color("65cbeb"),.35)
		b.glow(Vector3(x,21.53,20.47),5.33,3.62,Color("71e2f4"),.36)
	b.point(Vector3(46.12,7.86,6.94),Color("63d1ff"),2.8,8.8)
	d.plaque("洪崖滴翠",Vector3(49.56,21.34,13.09),4.26,.76,Detail.INK,Detail.LEMON,true,148.)
	var plaque_pos:=Vector3(52.44,8.18,4.93)
	d.plaque("古巴渝十二景  ·  洪崖滴翠",plaque_pos,5.84,.65,Detail.SEA,Detail.IVORY,true,84.)
	for k:int in 2:
		var x:=39.21+k*13.359
		for z:float in [13.62,17.67]:
			var p:=Vector3(x,level,z)
			b.post(p+Vector3.UP*1.48,.102,2.96,P.WOOD,Work.DARK)
			b.post(p+Vector3.UP*2.82,.128,.117,P.METAL,Detail.GILT,1)
			d.lantern(p+Vector3.UP*3.17,.517,true,0.,0,true)
		if city and city.has_method("tree"):
			city.tree(Vector3(x,53.,35.6),6.24,5)
			city.tree(Vector3(x,53.,41.24),4.41,4)
	d.garland(Vector3(39.21,24.08,13.62),Vector3(52.569,24.08,13.62),11,.34,.35,false)

func _endcap(sign_x:float)->void:
	var x0:=118. if sign_x>0. else -130.
	var x1:=x0+12.
	_scree(x0,x1,4.,53.05,8.14,35.99,1.17,3)
	_sidewall(sign_x*130.,4.,53.,8.22,35.56,57.)
	_sidewall(sign_x*118.,4.,53.,8.22,35.56,57.)
	_deck(x0,x1,53.,35.,63.)
	d.rail(Vector3(x0,53.,35.),Vector3(x1,53.,35.),2.36,true,true,true)
	d.rail(Vector3(sign_x*129.84,53.,35.),Vector3(sign_x*129.84,53.,63.),2.33,true,true,true)
	d.rail(Vector3(x0,7.,5.63),Vector3(x1,7.,5.63),2.32,true,true,true)
	b.body(Vector3(sign_x*124.,8.76,8.61),Vector3(12.,4.72,5.4))
	for k:int in 4:
		var x:=b.rng.randf_range(x0+1.3,x1-1.3)
		var z:=37.73+k*5.95
		var p:=Vector3(x,53.,z)
		b.post(p+Vector3.UP*.17,1.13,.34,P.MASON,GNEISS)
		b.body(p+Vector3.UP*.45,Vector3(1.63,.97,1.61))
		d.leaves(p+Vector3.UP*.59,1.31,13)
		if city and city.has_method("tree"):
			city.tree(p+Vector3.UP*.24,b.rng.randf_range(5.3,8.6),5 if k%2==0 else 1)
