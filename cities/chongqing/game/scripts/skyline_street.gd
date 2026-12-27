extends "res://scripts/skyline_geo.gd"

const STORE_ROOMS := [0,1,2,7,0,6,7,4,4,7,3,5,5,3,0,0,4,2,3,5,7,6,0,6,7,2,7,3,5,7,4,1]
const SHOP_PALETTE := ["913329","19564c","673f27","29282d","b13523","62733a","2d4853","652631",
	"463c38","302f28","9c6428","165773","714456","1c4540","b53b26","803a22",
	"534b41","1e3444","a94c23","344a38","232636","23625b","89281c","245363",
	"752e26","534033","175b68","ae602d","5c443c","212933","353537","3e3546"]
const WOOD := Color("955734")
const DARK_METAL := Color("354042")
const JFB := Vector3(0,53,285)
const LEAD := Color("2a3138")

func _shop_row(a:Vector3,b:Vector3,first:int,quality:int=1)->void:
	var t:=(b-a).normalized()
	var z:=t.cross(UP)
	var width:=a.distance_to(b)
	if width<5.:return
	var count:=maxi(1,roundi(width/(8.3 if quality==2 else 11.7)))
	var w:=width/count
	# All shop floors are inset in a recessed blue-black surround. Exterior
	# panels stop at the neighbouring pilaster, so corners stay unobstructed.
	_box((a+b)*.5+UP*2.41+z*.055,Vector3(width,4.82,.146),LEAD,METAL,z,BLOCK)
	_box((a+b)*.5+UP*.141+z*.167,Vector3(width,.282,.18),Color("655e51"),SLATE,z,BLOCK)
	_box((a+b)*.5+UP*4.85+z*.38,Vector3(width,.18,.97),BRASS,COPPER,z,BLOCK)
	_box((a+b)*.5+UP*4.86+z*.873,Vector3(width,.064,.035),WHITE,TRIM,z,BLOCK)
	for k in count:
		var id:=(k+first)%32
		var p:=a+t*w*(k+.5)
		var tint:=Color(SHOP_PALETTE[id])
		var letters:=GOLD if id%3==0 else WHITE
		var post:=PALE if first%3 else Color("776653")
		var dt:=.46 if quality>=1 else .28
		var window_w:=w-dt
		_window(p+z*.154+UP*1.81,z,window_w,3.29,STORE_ROOMS[id])
		_box(p+UP*4.135+z*.234,Vector3(w-.046,1.28,.32),tint,CAST,z,BLOCK)
		_box(p+UP*3.49+z*.31,Vector3(w-.042,.072,.19),BRASS,METAL,z,BLOCK)
		_sign(p+UP*4.16+z*.422,z,minf(w-.7,5.21),1.04,25 if id==2 else id,letters,0,BLOCK)
		_box(p-t*w*.5+UP*2.38+z*.225,Vector3(dt,4.76,.49),post,STONE,z,STREET)
		if quality==0:continue
		# Brass-framed double entry, etching and vertical pull handles.
		var leaf_w:=minf(1.32,w*.128)
		for side:float in [-1,1]:
			var jamb:=p+z*.216+t*side*leaf_w
			_box(jamb+UP*1.55,Vector3(.052,3.1,.09),BRASS,COPPER,z,STREET)
			var pull:=p+z*.292+t*side*.105
			_rod(pull+UP*.87,pull+UP*1.56,.023,GOLD,COPPER,CLOSE)
			for h:float in [.93,1.51]:
				_rod(pull+UP*h-z*.112,pull+UP*h,.018,BRASS,COPPER,CLOSE)
		_box(p+UP*3.09+z*.243,Vector3(2.*leaf_w,.063,.068),BRASS,COPPER,z,STREET)
		_box(p+UP*1.48+z*.187,Vector3(window_w,.034,.019),Color("ddd3ba"),SILL,z,CLOSE)
		_box(p+UP*3.44+z*.291,Vector3(w-.45,.038,.051),WHITE,LENS,z,STREET)
		if quality<2:continue
		# Street-level projecting display cases with featured goods.
		for side:float in [-1,1]:
			var u:=p+t*(w*.327)*side
			var shelf_w:=w*.264
			_box(u+UP*.306+z*.284,Vector3(shelf_w,.51,.36),tint,CAST,z,STREET)
			_box(u+UP*.57+z*.31,Vector3(shelf_w,.061,.421),BRASS,COPPER,z,STREET)
			_box(u+UP*.55+z*.53,Vector3(shelf_w,.031,.019),GOLD,TRIM,z,CLOSE)
			if id in [5,6]:continue
			if id in [0,1,4,10,13,14,15,18,21,22,27,31]:
				for n in 4:
					var q:=u+t*(n-1.5)*shelf_w*.22+z*.35+UP*.613
					var height:=rng.randf_range(.17,.28)
					_rod(q,q+UP*height,.109,Color("f1d5a3") if n%2 else tint,METAL,CLOSE)
					_rod(q+UP*height,q+UP*(height+.032),.116,BRASS,COPPER,CLOSE)
					_rod(q+UP*.07,q+UP*.128,.112,GOLD,SILL,CLOSE)
			else:
				for n in 3:
					var q:=u+t*(n-1)*shelf_w*.29+z*.33+UP*.631
					var height:=rng.randf_range(.3,.51)
					_box(q+UP*height*.5,Vector3(.283,height,.221),PALE if n%2 else tint,STONE,z,CLOSE)
					_box(q+UP*height,Vector3(.3,.053,.239),BRASS,COPPER,z,CLOSE)
					_box(q+UP*height*.52+z*.118,Vector3(.152,.098,.016),GOLD,SILL,z,CLOSE)
		if id==5:_produce(p,z,w)
		if id==6:_camera_display(p,z,w)
		if id==21:
			var marker:=p+t*minf(3.19,w*.391)+UP*4.169+z*.442
			_box(marker,Vector3(.231,.729,.125),Color("82e8b9"),LENS,z,STREET)
			_box(marker+z*.006,Vector3(.729,.231,.127),Color("82e8b9"),LENS,z,STREET)
		if id%3==0 or id%7==0:
			_awning(p+UP*3.45,z,window_w,tint)
		else:
			var c:=p+UP*3.362+z*.83
			_box(c,Vector3(window_w,.082,1.38),Color("557580"),METAL,z,STREET)
			_box(c+z*.712,Vector3(window_w,.114,.06),Color("cec3a8"),METAL,z,STREET)
			for sign_x:float in [-.415,.415]:
				var u:=p+t*window_w*sign_x+UP*3.42
				_rod(u+z*1.376,u+z*.373+UP*.31,.024,STEEL,METAL,CLOSE)
		var menu:=p+t*(w*.5-.56)+z*.33+UP*1.69
		_box(menu,Vector3(.67,.84,.11),BRASS,METAL,z,STREET)
		if id in [0,1,4,14,15,22,31]:
			_sign(menu+z*.084,z,.617,.788,116+(id%2),Color.WHITE,1,STREET)
		else:
			_sign(menu+z*.084,z,.619,.788,100+(id%8),Color.WHITE,1,STREET)
		_sign(p-t*.544+z*.223+UP*1.77,z,.703,.197,81,WHITE,1,CLOSE)

func _awning(p:Vector3,z:Vector3,w:float,tint:Color)->void:
	var t:=_r(z)
	var count:=clampi(roundi(w/.51),9,21)
	var step:=w/count
	var a:=p+z*.24-t*w*.5
	var end:=a-UP*.48+z*1.233
	for k in count:
		var A:=a+t*k*step
		var B:=end+t*k*step
		var c:=tint if k%2==0 else Color("eadcc1")
		_solid(B,A,A+t*step,B+t*step,c,CAST,STREET)
		_solid(B-UP*.18,B,B+t*step,B+t*step-UP*.18,c,CAST,STREET)
	for side:float in [0.,1.]:
		var u:=end+t*w*side
		_rod(u,u-z*1.23-UP*.246,.027,BRASS,METAL,CLOSE)

func _lamp(p:Vector3,facing:Vector3=S,ornate:bool=false)->void:
	var c:=Color("343835")
	var y:=4.23 if ornate else 4.9
	var t:=_r(facing)
	_rod(p,p+UP*.186,.243,c,METAL,STREET)
	_rod(p+UP*.18,p+UP*.91,.151,c,METAL,STREET)
	_rod(p+UP*.87,p+UP*y,.077,c,METAL,STREET)
	for h:float in [.23,.884,.937,y-.73,y-.49]:
		_rod(p+UP*h,p+UP*(h+.049),.161 if h<1 else .111,BRASS,COPPER,CLOSE)
	_bollard(p,.19,y)
	if ornate:
		# Fanned arms follow the characteristic multi-headed pedestrian lamps.
		for i in 5:
			var at:=p+UP*(y-.62)
			var outward:=_dir(PI*.5*i) if i<4 else Vector3.ZERO
			var middle:=at+outward*.46+UP*.355
			var q:=at+outward*.74+UP*(.874 if i<4 else 1.43)
			_rod(at,middle,.056,c,METAL,STREET)
			_rod(middle,q,.043,c,METAL,STREET)
			_rod(q-UP*.085,q+UP*.04,.154,BRASS,COPPER,STREET)
			_ball(q+UP*.203,Vector3(.399,.47,.399),Color("ffdd9f"),BULB,STREET)
			_rod(q+UP*.38,q+UP*.433,.136,BRASS,COPPER,CLOSE)
			_ball(q+UP*.465,Vector3.ONE*.104,c,METAL,CLOSE)
	else:
		_rod(p+UP*(y-.76),p+UP*y+facing*.81,.056,c,METAL,STREET)
		_box(p+UP*y+facing*.617,Vector3(.325,.166,1.43),c,METAL,facing,STREET)
		_box(p+UP*(y-.088)+facing*.973,Vector3(.265,.066,.711),WHITE,BULB,facing,STREET)
		_box(p+UP*(y-1.65)+t*.311,Vector3(.495,1.338,.044),Color("994032"),CAST,facing,STREET)
		for side:float in [1,-1]:
			_sign(p+UP*(y-1.65)+t*.311+facing*.027*side,facing*side,.478,.97,106,Color.WHITE,1,STREET)

func _bench(p:Vector3,z:Vector3,length:float=2.44)->void:
	var t:=_r(z)
	for side:float in [-1.,1.]:
		var post:=p+t*length*.343*side
		for y:float in [-.21,.21]:
			_box(post+UP*.206+z*y,Vector3(.107,.41,.081),DARK_METAL,METAL,z,STREET)
		_box(post+UP*.402,Vector3(.124,.08,.617),DARK_METAL,METAL,z,STREET)
		_beam(post-z*.205+UP*.31,post-z*.373+UP*.946,.071,DARK_METAL,METAL,STREET)
		_rod(post+z*.198+UP*.402,post+z*.198+UP*.652,.033,DARK_METAL,METAL,CLOSE)
		_rod(post+z*.198+UP*.652,post-z*.318+UP*.652,.033,DARK_METAL,METAL,CLOSE)
	for i in 5:
		_box(p+UP*.459+z*(i-2)*.121,Vector3(length,.066,.104),WOOD,TIMBER,z,STREET)
	for i in 3:
		_box(p+UP*(.626+i*.129)-z*(.259+i*.033),Vector3(length,.113,.066),WOOD,TIMBER,z,STREET)
	_block(p+UP*.443-z*.038,Vector3(length,.893,.68),z)

func _bin(p:Vector3,z:Vector3)->void:
	var t:=_r(z)
	_box(p+UP*.51,Vector3(1.02,1.02,.49),DARK_METAL,METAL,z,STREET)
	for side:float in [-1.,1.]:
		var a:=p+t*.244*side
		_box(a+UP*.401+z*.25,Vector3(.45,.686,.045),Color("406979") if side>0 else Color("82644b"),METAL,z,CLOSE)
		_box(a+UP*.878+z*.25,Vector3(.358,.112,.024),Color("11161b"),METAL,z,STREET)
		for k in 4:
			_box(a+UP*.24+t*(k-1.5)*.075+z*.281,Vector3(.026,.235,.01),LEAD,METAL,z,CLOSE)
	_box(p+UP*1.034,Vector3(1.08,.081,.554),STEEL,METAL,z,STREET)
	_block(p+UP*.54,Vector3(1.04,1.076,.5),z)

func _wayfinding(p:Vector3,z:Vector3,id:int,heading:int)->void:
	_box(p+UP*.084,Vector3(1.47,.168,.74),STEEL,METAL,z,STREET)
	_box(p+UP*1.27,Vector3(1.283,2.36,.252),Color("183942"),METAL,z,STREET)
	_box(p+UP*2.462,Vector3(1.36,.076,.291),GOLD,LENS,z,STREET)
	for side:float in [-1.,1.]:
		_sign(p+UP*1.421+z*.143*side,z*side,1.2,1.2,id,Color.WHITE,1,STREET)
		_sign(p+UP*2.233+z*.143*side,z*side,1.135,.29,heading,WHITE,0,STREET)
		_box(p+UP*.645+z*.145*side,Vector3(1.12,.016,.01),BRASS,METAL,z,STREET)
	_block(p+UP*1.25,Vector3(1.37,2.52,.5),z)

func _planter(p:Vector3,z:Vector3,h:float,kind:int,flowers:bool=true)->void:
	var col:=Color("797168")
	var rim:=_bevel(p,3.14,2.03,.286,z)
	_clad(rim,.462,col,STONE,STREET)
	_clad(_bevel(p+UP*.441,3.22,2.11,.285,z),.107,PALE,STONE,STREET)
	_clad(_bevel(p+UP*.549,2.88,1.73,.208,z),.026,Color("413326"),SOIL,STREET,false)
	_box(p+UP*.307+z*1.024,Vector3(2.46,.039,.023),GOLD,TRIM,z,STREET)
	_tree(p+UP*.528,h,kind)
	_block(p+UP*.285,Vector3(3.17,.57,2.07),z)
	_bollard(p+UP*.42,maxf(.144,h*.021),h*.68)
	if flowers:
		var tint:=Color("e73929") if kind%2 else Color("ed9b32")
		for k in 9:
			var at:=p+_r(z)*(k-4)*.308+z*.652+UP*.565
			_bloom(at,1.1,tint)

func _rail(a:Vector3,b:Vector3,h:float=1.16,shade:Color=BRASS,base:bool=true,lod:int=STREET)->void:
	var distance:=a.distance_to(b)
	var t:=(b-a)/distance
	var z:=t.cross(UP)
	var steps:=maxi(1,ceili(distance/2.06))
	for k in steps+1:
		var post:=a.lerp(b,float(k)/steps)
		_rod(post,post+UP*h,.034,shade,METAL,lod)
		if base:_rod(post,post+UP*.111,.069,shade,METAL,lod)
	for k:float in [0.215,.46,.69,1.]:
		_rod(a+UP*h*k,b+UP*h*k,.041 if k==1. else .018,shade,METAL,lod)
	_block((a+b)*.5+UP*h*.5,Vector3(distance,h+.16,.081),z)


func _produce(p:Vector3,z:Vector3,width:float)->void:
	# Green-grocer trays slope out toward the pavement. Only the shop side of
	# the pedestrian setback is occupied, leaving the door and lane clear.
	var t:=_r(z)
	var span:=minf(2.246,width*.276)
	for side:float in [-1.,1.]:
		var mid:=p+t*width*.317*side+z*.88
		_box(mid+UP*.373,Vector3(span,.738,.729),Color("995c37"),TIMBER,z,STREET)
		_block(mid+UP*.55,Vector3(span+.043,1.115,.832),z)
		for j in 8:
			_box(mid+t*span*((j-3.5)/8.)+UP*.417+z*.372,Vector3(.039,.58,.022),BRASS,COPPER,z,CLOSE)
		for k in 3:
			var centre:=mid+t*(k-1)*span*.334
			var at:=centre+UP*.755
			var b:=Basis(t,UP,z)*Basis(E,.33)
			_inst(BOX,at,b.scaled_local(Vector3(span*.321,.183,.82)),WOOD,TIMBER,STREET)
			var c:Color=[Color("e46b20"),Color("93ae43"),Color("ba3428")][(k+int(side)+3)%3]
			for f in range(4):
				for n in range(4):
					var v:=at+b*Vector3((n-1.5)*span*.074,.165,(f-1.5)*.182)
					var actual:=c.lightened(sin(n*2.51+f*3.459)*.101)
					_ball(v,Vector3(.155,.157,.161),actual,SILL,CLOSE)
					_beam(v+UP*.058,v+UP*.09+t*.015,.014,Color("65652e"),CAST,CLOSE)
			var trim:=at+z*.403-UP*.121
			_box(trim,Vector3(span*.331,.168,.072),WOOD,TIMBER,z,STREET)
			_box(trim+z*.047,Vector3(.278,.108,.012),PALE,SILL,z,CLOSE)

func _camera_display(p:Vector3,z:Vector3,width:float)->void:
	var t:=_r(z)
	for side:float in [-1.,1.]:
		var mid:=p+t*width*.322*side+z*.488
		var shoot:=mid+UP*1.066
		_box(shoot,Vector3(.487,.328,.254),Color("262421"),METAL,z,CLOSE)
		_box(shoot+UP*.197,Vector3(.213,.097,.171),STEEL,METAL,z,CLOSE)
		_rod(shoot+z*.156,shoot+z*.381,.144,Color("181b1f"),METAL,CLOSE)
		_rod(shoot+z*.209,shoot+z*.226,.151,BRASS,COPPER,CLOSE)
		_rod(shoot+z*.38,shoot+z*.407,.117,Color("4d7390"),METAL,CLOSE)
		for s:float in [-1.,1.]:
			_rod(shoot-UP*.139,mid+UP*.613+t*s*.198,.024,BRASS,COPPER,CLOSE)
			var frame:=mid+t*s*.777+UP*1.182
			_box(frame,Vector3(.753,1.164,.087),BRASS,METAL,z,CLOSE)
			_sign(frame+z*.052,z,.688,1.04,106 if s>0. else 104,Color.WHITE,1,CLOSE)
