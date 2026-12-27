extends RefCounted
## The long flights follow the original grade at both ends. Small horizontal
## platforms connect the street to upper-floor kitchens and tea windows.
const B=preload("res://scripts/quayside_batch.gd")
const Detail=preload("res://scripts/hongya_details.gd")
const Life=preload("res://scripts/quayside_life.gd")
const Market=preload("res://scripts/hongya_market.gd")
const P=B.Paint
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const STONE:=Color("938979")
const ABUT:=Color("a69b87")
const IRON:=Color("465356")
const IVORY:=Color("fae4b3")
const RUBY:=Color("962e20")
const SAFFRON:=Color("f5ad40")
const OCHRE:=Color("ac7244")
const PALE:=Color("cbbea7")
const EDGE:=Color("5c574e")
const WOOD:=Color("543322")
const LAMPS:=[Color("ee542d"),Color("f79d43"),Color("cc482a"),Color("ec9557")]
const TITLES:=["老 灶 蒸 笼","江 岸 盖 碗 茶","干 海 椒","一 碗 小 面","苕 皮 串 串","豆 花 饭","江 边 茶 摊","老 街 包 子"]
const FEEDS:=[0,1,2,3,4,5,1,0]
const PAINTS:=[Color("773125"),Color("1e5349"),Color("782412"),Color("5f3b22"),Color("893120"),Color("224b53"),Color("254e43"),Color("723d28")]
var b:B
var d:Detail
var life:Life
var market:Market
var district
var x:float

func _init(batch:B,decor:Detail,local:Life,base):
	b=batch
	d=decor
	life=local
	market=Market.new(b,d)
	district=base

func build(low:Vector3,high:Vector3,index:int):
	x=low.x
	var a:=Vector3(x,19.8,21.014)
	var left:=Vector3(x,19.8,24.416)
	var c:=Vector3(x,36.4,42.913)
	var right:=Vector3(x,36.4,46.363)
	_flight(low,a,0,index)
	_landing(a,left,-1.,index*2)
	_flight(left,c,1,index)
	_landing(c,right,1.,index*2+1)
	_flight(right,high,2,index)
	# The upper festoon hangs below the boat sightline when looking down.
	_catenary(right.lerp(high,.392),index,true)
	_catenary(low.lerp(a,.774),index,false)
	for s:float in [-1.,1.]:
		var offset:=X*s*4.617
		# Supply lines join the insulated collars below each lamp. Cross a
		# level landing only on the clear side opposite the kitchen canopy.
		if s>0.:
			_wire(left.lerp(c,.295)+offset+U*3.19,low.lerp(a,.774)+offset+U*3.19,.537,.023)
		else:
			_wire(right.lerp(high,.392)+offset+U*3.18,left.lerp(c,.631)+offset+U*3.18,.528,.023)
		var pier:=low+X*s*4.175
		b.solid(pier+U*.73,Vector3(.683,1.461,1.005),P.MASON,STONE)
		b.box(pier+U*1.459,Vector3(.872,.154,1.157),P.STONE,PALE)
		b.planter(pier+U*1.536,.335,d,true)
		b.planter(low+Vector3(4.391*s,0,-1.092),.522,d,true,true)
		var a2:=high-X*s*4.161-Z*.25
		b.solid(a2+U*.518,Vector3(.582,1.128,.591),P.MASON,STONE)
		b.box(a2+U*1.134,Vector3(.673,.112,.664),P.STONE,PALE)
		b.planter(a2+U*1.19,.313,d,true)

func _flight(a:Vector3,end:Vector3,level:int,index:int):
	var dy:=end.y-a.y
	var dz:=end.z-a.z
	var count:=ceili(dy/.154)
	var rise:=dy/count
	var run:=dz/count
	var base_tone:=Color("a49988")
	# One pitched collider carries the player while the actual steps remain
	# visible from the side and underfoot. Keep the exact original ramp offset.
	district.q.beam(a-U*.16,end-U*.16,8.25,.25,STONE,"wall",true)
	b.beam(a-U*.671,end-U*.671,8.178,.577,P.MASON,ABUT,0)
	for j:int in count:
		var step:=a.lerp(end,(j+.5)/count)-U*.075
		var tint:=base_tone.lerp(Color("827868"),b.rng.randf()*.361)
		b.box(step,Vector3(8.221,rise+.15,run+.005),B.STEP,tint,4)
	for s:float in [-1.,1.]:
		var off:=X*(s*3.973)
		var first:=a+off
		var last:=end+off
		district.q.rail(first,last,2.463,true,IRON)
		b.beam(first+U*.071,last+U*.071,.314,.282,P.STONE,ABUT,0)
		b.beam(first+U*.218,last+U*.218,.358,.074,P.STONE,STONE,4)
		b.beam(first+U*1.135,last+U*1.135,.116,.104,P.WOOD,WOOD,1)
		b.beam(first+U*1.056,last+U*1.056,.119,.031,P.LED,Color("f59b39"),4,1.42)
		var n:=ceili(a.distance_to(end)/2.463)
		for j:int in n:
			var p:=first.lerp(last,float(j)/n)
			# Cast stone rail posts are set into the coping of the outer wall.
			if j%2==0:
				b.box(p+U*.616,Vector3(.195,1.257,.211),P.MASON,STONE,1)
				b.box(p+U*1.253,Vector3(.243,.117,.247),P.STONE,PALE,1)
				b.box(p+U*1.162,Vector3(.248,.045,.239),P.METAL,B.BRASS,2)
			if (j+level+index)%3==0 or j==n-2:
				_flower_ledge(p+X*s*.307-U*.294,s,j+level+index)
			elif j%2==0:
				d.leaves(p+X*s*.365+U*.102,.748,9)
				b.trail(p+X*s*.337+U*.287,1.411,d)
		var placements:Array=[[.24,.774],[.295,.631],[.392,.762]][level]
		var from:=a.lerp(end,placements[0])+X*(s*4.617)
		var to:=a.lerp(end,placements[1])+X*(s*4.617)
		_wire(from+U*3.138,to+U*3.138,.57,.019)
		_wire(from+U*3.251,to+U*3.251,.498,.016)
		for t:float in placements:
			var p:=a.lerp(end,t)+X*(s*4.617)
			_post(p,s)
			district.lamp(p,-Z,true)
		# Short draping runs of ivory bulbs mark the descent below the rail.
		var count_lights:=ceili(a.distance_to(end)/.493)
		var cable:=first+U*.943-X*s*.061
		for j:int in count_lights:
			var t:=(j+.5)/count_lights
			var p:=first.lerp(last,t)+U*(.924-.176*absf(sin(PI*t*n)))-X*(.061*s)
			b.beam(cable,p+U*.031,.017,.013,P.METAL,IRON,2)
			cable=p+U*.031
			b.orb(p,Vector3(.053,.086,.046),P.LED,LAMPS[(j+index)%4],2)
		b.beam(cable,last+U*.936-X*s*.061,.017,.013,P.METAL,IRON,2)
	# Close the sides under each ramp with a series of recessed masonry piers.
	# The sloped apron above hides the joints; closed sides prevent under-stair
	# crawl spaces and don't project into the pedestrian lane at street level.
	var spans:=ceili(dz/.943)
	for i:int in spans:
		var p:=a.lerp(end,(i+.5)/spans)
		var h:=p.y-7.51
		if h<.045:continue
		var cut:=Vector3(7.964,h,dz/spans+.012)
		b.solid(Vector3(x,7.+h*.5,p.z),cut,P.MASON,STONE)

func _flower_ledge(p:Vector3,s:float,index:int):
	var anchor:=p+U*.915
	var a:=anchor-Z*.564
	var end:=anchor+Z*.564
	b.petals_on_rail(a,end,d,index)
	for k:float in [-.394,.394]:
		var bracket:=anchor+Z*k-U*.206
		b.beam(bracket,bracket-X*s*.321,.048,.041,P.METAL,IRON,2)
		b.beam(bracket,bracket-X*s*.314-U*.197,.041,.038,P.METAL,IRON,2)
	for j:int in 4:
		var q:=anchor+Z*(j-1.5)*.281+U*.188
		d.leaves(q,.371+sin(j*2.31)*.114,6)
	if index%2:b.trail(anchor+X*s*.18,1.321,d)

func _post(p:Vector3,s:float):
	var h:=maxf(.083,p.y-7.)
	b.box(p-U*h*.5-X*s*.123,Vector3(1.018,h,.677),P.MASON,STONE)
	b.box(p-U*.158-X*s*.153,Vector3(1.133,.299,.843),P.STONE,PALE,4)
	b.box(p+U*.365,Vector3(.367,.719,.381),P.MASON,EDGE,1)
	b.box(p+U*.713,Vector3(.416,.096,.426),P.STONE,PALE,1)
	b.post(p+U*3.18,.117,.191,P.ENAMEL,EDGE,2)
	b.beam(p+U*3.414,p+U*3.414-X*s*.594,.081,.071,P.WOOD,WOOD,1)
	d.lantern(p+U*2.922-X*s*.493,.497,false,.192,1)
	d.leaves(p+U*.117+X*s*.216,1.179,11)
	b.trail(p+X*s*.247+U*.277,1.974,d)

func _landing(a:Vector3,end:Vector3,s:float,id:int):
	var p:=(a+end)*.5
	var len:=end.z-a.z
	var n:=X*s
	var axis:=Z*s
	var offset:=n*1.222
	b.solid(p+offset-U*.224,Vector3(10.668,.448,len+.014),B.STEP,Color("a99c86"))
	var height:=a.y-7.437
	b.solid(p+offset-U*(height*.5+.437),Vector3(10.438,height,len-.022),P.MASON,ABUT)
	b.box(p+offset-U*.361,Vector3(10.849,.174,len+.171),P.STONE,EDGE,4)
	var other:=-n*3.973
	district.q.rail(a+other,end+other,1.776,true,IRON)
	b.beam(a+other+U*.097,end+other+U*.097,.283,.22,P.STONE,STONE,4)
	b.beam(a+other+U*1.137,end+other+U*1.137,.116,.104,P.WOOD,WOOD,1)
	b.petals_on_rail(a+other+U*.956-n*.21+Z*.056,end+other+U*.956-n*.21-Z*.056,d,id)
	for j:int in 4:
		var q:=a.lerp(end,(j+.5)*.25)+other-n*.286+U*.228
		d.leaves(q,1.073,9)
		b.trail(q,1.977,d)
	# A low side seat and a flower tub face each tea window.
	var seat:=p+other+n*.239
	b.body(seat+U*.249,Vector3(.498,.535,2.091))
	for k:float in [-.774,.774]:
		b.box(seat+Z*k+U*.226,Vector3(.411,.452,.148),P.STONE,STONE,1)
	for j:int in 4:
		b.box(seat+U*.467+n*(j-1.5)*.129,Vector3(.111,.091,2.197),P.WOOD,Color("af7140"),1)
	for k:float in [-1.,1.]:
		b.planter(seat+Z*k*1.369,.252,d,true,true)
	for q:Vector3 in [a+Z*.051,end-Z*.051]:
		district.q.rail(q+n*3.974,q+n*6.515,1.378,true,IRON)
		b.beam(q+n*3.974+U*1.118,q+n*6.515+U*1.118,.117,.083,P.WOOD,WOOD,1)
	_window(p+n*6.537,axis,len-.226,id)

func _window(p:Vector3,axis:Vector3,w:float,id:int):
	var n:=axis.cross(U)
	var rot:=Basis(axis,U,n)
	var yaw:=atan2(n.x,n.z)
	var color:Color=PAINTS[id]
	var kind:int=FEEDS[id]
	var title:String=TITLES[id]
	b.cuboid(p+U*1.474+n*.084,w+.097,2.952,.173,axis,P.WOOD,WOOD,4)
	life.opening(p+n*.237+U*1.429,axis,w-.167,2.317,true,id,4)
	for j:int in 2:
		var shelf:=p+U*(1.119+j*.509)+n*.424
		b.cuboid(shelf,w-.105,.063,.356,axis,P.WOOD,WOOD,1)
		for k:int in 7:
			var bottle:=shelf+axis*w*(k-3)*.122+U*.038
			var h:=.22+.031*((id+k)%3)
			var tint:=Color("977047") if j%2 else Color("60452e")
			b.post(bottle+U*h*.5,.114,h,P.ENAMEL,tint,2)
			b.post(bottle+U*(h+.017),.103,.047,P.METAL,Color("38342b"),2)
			b.cuboid(bottle+n*.109+U*h*.57,.125,.119,.019,axis,P.ENAMEL,RUBY if k%2 else PALE,2)
	b.cuboid(p+U*2.263+n*.437,w-.155,.127,.17,axis,P.WOOD,WOOD,1)
	b.cuboid(p+U*2.189+n*.478,w-.42,.072,.084,axis,P.LED,IVORY,1,1.216)
	for side:float in [-1.,1.]:
		var panel:=p+axis*side*(w*.5-.101)
		b.cuboid(panel+n*1.259+U*1.421,.103,2.844,2.3,axis,P.WOOD,B.FRAME,1)
		b.cuboid(panel+n*1.29+U*1.939,.116,.849,2.202,axis,B.SCREEN,IRON,1)
		b.cuboid(panel+n*1.876+U*1.247,.142,2.497,.156,axis,P.WOOD,WOOD,1)
		b.cuboid(panel+n*1.879+U*.129,.179,.258,.183,axis,P.MASON,STONE,1)
		if kind not in [0,1]:
			market._peppers(panel+n*1.693-axis*side*.199+U*2.438)
		else:
			d.lantern(panel+n*1.91-axis*side*.211+U*2.089,.323,true,.239,1,true)
	var awning:=p+U*3.046+n*.188
	life.shade(awning,axis,w+.254,2.326,color,id%2==0)
	var pole:=p+U*2.515+n*2.504
	b.cuboid(pole,w+.187,.126,.123,axis,P.WOOD,WOOD,1)
	d.plaque(title,pole+n*.145-U*.118,w-.191,.628,color,IVORY,true,51.,yaw,.962)
	var center:=p+n*2.087
	b.body(p+n*1.356+U*.507,Vector3(w,1.014,2.581),rot)
	b.cuboid(center+U*.442,w-.299,.877,.801,axis,P.CEDAR,B.FRAME,4)
	b.cuboid(center+U*.932,w-.165,.122,.966,axis,P.WOOD,OCHRE,4)
	b.cuboid(center+U*.257+n*.423,w-.285,.132,.107,axis,P.WOOD,WOOD,1)
	for k:int in 12:
		b.cuboid(center+U*.576+n*.42+axis*(k-5.5)*(w-.317)/12.,.054,.552,.057,axis,P.WOOD,WOOD,2)
	var table:=center+U*.995
	match kind:
		0:
			market._steamer(table-axis*.724,4)
			market._steamer(table,2)
			market._steamer(table+axis*.674,3)
			market._chopsticks(table+axis*1.083)
		1:
			for i:int in 4:
				market._tea(table+axis*(.164+i*.297)+n*.103)
			market._kettle(table-axis*.764)
			market._bowl(table-axis*.309,.331,Color("927150"))
			market._steam(table-axis*.761+U*.369,.827)
		2:
			for i:int in 3:market._spice(table+axis*(i-1)*.723,i)
		3,5:
			for i:int in 3:market._noodles(table+axis*(i-1)*.524,kind==5)
			market._chopsticks(table+axis*.949)
			market._spice(table-axis*1.044,0)
		4:
			market._hotpot(table)
			for s:float in [-1.,1.]:
				market._skewers(table+axis*s*.747)
				market._bowl(table+axis*s*1.109,.277,Color("86513d"))
	b.glow(pole-U*.482,2.67,1.672,Color("ffbc61"),.194,0,2)
	b.point(pole-U*.66+n*.242,Color("ffc97d"),5.742,4.726)
	b.contact(center+n*.516,w*1.343,1.048,.61)

func _wire(a:Vector3,end:Vector3,dip:float,width:float):
	var last:=a
	for j:int in 8:
		var t:=(j+1.)/8.
		var p:=a.lerp(end,t)-U*(4.*dip*t*(1.-t))
		b.beam(last,p,width,width,P.METAL,Color("231e17"),1)
		last=p

func _catenary(p:Vector3,index:int,top:bool):
	var count:=12 if top else 14
	var a:=p-X*4.617+U*3.653
	var end:=p+X*4.617+U*3.653
	var last:=a
	for j:int in count:
		var t:=(j+1.)/count
		var arch:=a.lerp(end,t)-U*(.871*4.*t*(1.-t))
		b.beam(last,arch,.028,.023,P.METAL,Color("211e17"),1)
		if j<count-1:
			if not (j+index)%2:
				d.lantern(arch-U*.318,.426,(j+index)%4==0,.128,1)
			else:
				b.post(arch-U*.089,.018,.178,P.METAL,IRON,1)
				b.orb(arch-U*.19,Vector3(.112,.166,.112),P.LED,IVORY,1)
				b.glow(arch-U*.19,.871,.834,Color("ffaf49"),.426,0,1)
		last=arch
