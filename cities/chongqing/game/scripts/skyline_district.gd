extends "res://scripts/skyline_opera.gd"

# Neighbourhoods are authored in metres. The approach streets and city blocks
# stay fixed; seeded variation is limited to facades, roof equipment and infill.
const NAMES := [42,43,44,45,46,68,71,72,74,75,76,77,79]
const INNER := [OVAL,VERTICAL,SAPPHIRE,LODGING,TERRACED,FIN,RIBBON,LANTERN,APARTMENT,ART_DECO]
const OUTER := [APARTMENT,APARTMENT,LODGING,TERRACED,SAPPHIRE,OVAL,RIBBON,ART_DECO,APARTMENT]
const OFFICE_BELT := [SAPPHIRE,OVAL,VERTICAL,LANTERN,FIN,RIBBON,LODGING,SAPPHIRE]

func _pick(options:Array)->int:
	return options[rng.randi_range(0,options.size()-1)]

func _parcel(p:Vector3,w:float,d:float,h:float,code:int,n:Vector3,quality:int=0,label:int=-1)->void:
	var x:=_r(n)
	var old:=code in [APARTMENT,LODGING,TERRACED,ART_DECO]
	var glass:=Color("85827b") if old else Color("54707b")
	var stone:=Color("a69680") if old else Color("8d9696")
	var base_h:=clampf(h*rng.randf_range(.08,.23),8.41,22.376)
	var cut:=minf(w,d)*rng.randf_range(.046,.189)
	var shape:=_bevel(p-UP*.111,w,d,cut,n,2 if quality>0 else 1)
	var high:=_lift(shape,UP*(base_h+.111))
	_shell(shape,high,glass,MALL if not old else CLASSIC,rng.randf_range(.0,811.),4.13)
	_cap(high,Color("777979"),SLATE)
	_hull(_bevel(p,w+.57,d+.57,cut,n,2 if quality>0 else 1),high)
	for f:float in [.028,.55,1.]:
		var y:=base_h*f
		var belt:=_bevel(p+UP*y,w+.667,d+.667,cut,n,2 if quality>0 else 1)
		_clad(belt,.421 if f!=1. else .647,stone,STONE,FAR,false)
		if f>.1:
			_clad(_bevel(p+UP*(y-.094),w+.78,d+.78,cut,n,2 if quality>0 else 1),.173,GOLD if old else WHITE,TRIM,FAR,false)
	var facade:=p+n*d*.5
	var width:=w-2.*cut
	_shop_row(facade-x*width*.5,facade+x*width*.5,rng.randi_range(0,31),quality)
	if quality>0:
		var side_id:=1. if p.x<0. else -1.
		if n.z<0.:side_id*=-1.
		var side:=x*side_id
		var store:=p+side*w*.5
		var half:=d*.5-cut
		_shop_row(store-_r(side)*half,store+_r(side)*half,rng.randi_range(0,31),1)
	if quality>=2:
		var opposite:=p-n*d*.5
		_shop_row(opposite+x*width*.5,opposite-x*width*.5,rng.randi_range(0,31),1)
	if base_h>12.3:
		var ad_h:=minf(13.22,base_h-6.62)
		var ad_w:=minf(width*.441,ad_h*1.192)
		if quality>0 and width>15.:
			var at:=facade+n*.94+x*width*.238+UP*(5.6+ad_h*.5)
			_box(at,Vector3(ad_w+.55,ad_h+.55,.685),DARK_METAL,METAL,n,BLOCK)
			_sign(at+n*.358,n,ad_w,ad_h,100+rng.randi_range(0,7),Color.WHITE,2,BLOCK)
		var sign_w:=minf(width*.43,12.89)
		var sign_pos:=facade+n*.654-x*width*.26+UP*(base_h-2.55)
		_box(sign_pos,Vector3(sign_w+.74,3.48,.674),DARK_METAL,METAL,n,BLOCK)
		_sign(sign_pos+n*.374,n,sign_w,2.59,_pick(NAMES),WHITE,0,BLOCK)
	# Upper masses are set back independently. The outer blocks split into
	# separate towers, leaving glimpses of distant roofs between them.
	var twin:=w>62. and ((h<135. and old) or (quality==0 and rng.randf()<.38))
	var front_h:=maxf(20.,h-base_h)
	if twin:
		for s:float in [-1.,1.]:
			var loc:=p+UP*(base_h-.471)+x*w*.25*s+n*d*.071*s
			var profile:=code if s>0. else _pick(OUTER)
			_tower(loc,w*.367,d*rng.randf_range(.479,.657),front_h*(1. if s>0 else .796),profile,-1,n,0)
	else:
		var side_w:=w*rng.randf_range(.557,.79)
		var side_d:=d*rng.randf_range(.514,.803)
		if h>210.:
			side_w=minf(w*.776,55.)
			side_d=minf(d*.785,55.)
		var offset:=x*rng.randf_range(-.072,.072)*w+n*rng.randf_range(-.077,.077)*d
		_tower(p+offset+UP*(base_h-.174),side_w,side_d,front_h,code,label,n,1 if quality>=2 or h>226. else 0)
		if w>42. and quality>0:
			var unit:=p+x*w*.393-n*d*.218+UP*(base_h+.862)
			_box(unit,Vector3(3.17,1.77,6.16),STEEL,METAL,n,BLOCK)
			for k in 3:
				var cap:=unit+UP*.91+n*(k-1)*1.91
				_rod(cap,cap+UP*.16,.754,INK,METAL,BLOCK)
				_rod(cap+UP*.156,cap+UP*.17,.272,STEEL,METAL,BLOCK)

func _guotai()->void:
	# Interlocked red east-west and charcoal north-south beams. Their end
	# grain is expressed as a raised square seal rather than a painted grid.
	var p:=Vector3(64.,53.,139.5)
	_square(Vector3(64.2,53.025,136.),104.6,89.7,1)
	var shell:=_bevel(p,68.,54.,7.746,S,3)
	var high:=_lift(shell,UP*31.41)
	_shell(shell,high,Color("402d2a"),MALL,744.,4.21)
	_hull(shell,high)
	_cap(high,Color("492e28"),METAL)
	var red:=Color("a12b22")
	var steel:=Color("342f32")
	for level in 14:
		var y:=6.07+level*2.051
		var east:=level%2==0
		var axis:=E if east else S
		var cross_axis:=S if east else E
		var count:=20 if east else 24
		var spread:=1.-absf((level-9.)/21.)
		for j in count:
			var f:=float(j)/(count-1)
			var h:=rng.randf_range(1.167,1.795)
			var span:=(77.4 if east else 65.411)*spread
			var mid:=p+cross_axis*((f-.5)*span)+UP*y
			var start:=(37. if east else 28.)+rng.randf_range(.2,6.238)
			var end:=(37. if east else 28.)+rng.randf_range(.4,6.38)
			if not east and f>.37 and f<.61 and level<4:
				end-=6.83
			var half:=rng.randf_range(1.25,2.236)
			var tint:=(red if east else steel).lightened(rng.randf_range(-.096,.111))
			_box(mid+axis*((end-start)*.5),Vector3(half,h,start+end),tint,WASH if east else METAL,axis,FAR)
			for side:float in [-1.,1.]:
				var z:=axis*side
				var x:=_r(z)
				var cap:=mid+z*(end if side>0 else start)
				_box(cap+z*.051,Vector3(half*.812,h*.812,.118),tint.darkened(.4),METAL,z,BLOCK)
				for v:float in [-1.,1.]:
					_box(cap+z*.132+UP*h*.31*v,Vector3(half*.64,.072,.055),red if east else STEEL,SILL,z,STREET)
					_box(cap+z*.132+x*half*.308*v,Vector3(.068,h*.61,.055),red if east else STEEL,SILL,z,STREET)
				# Seal characters come from the first two glyphs of the Guotai
				# wordmark on the same signage sheet.
				var centre:=cap+z*.139
				var u0:=.036 if east else .195
				var glyph_w:=x*minf(half,h)*.246
				var glyph_h:=UP*minf(half,h)*.474
				_print_quad(centre-glyph_w-glyph_h,centre-glyph_w+glyph_h,centre+glyph_w+glyph_h,centre+glyph_w-glyph_h,76,Color("eb7653") if east else Color("c6a27d"),1,STREET,u0,u0+.13)
				if j%5==0:
					_box(cap+z*.092-UP*h*.42,Vector3(half*.906,.062,.143),GOLD if east else red,TRIM,z,BLOCK)
	for z:Vector3 in [S,N,E,W]:
		var x:=_r(z)
		var y:=p+z*(34. if absf(z.x)>.6 else 27.)
		var h:=4.981
		for i in range(9):
			var door:=y+x*(i-4.)*2.83
			_rod(door,door+UP*h,.129,BRASS,METAL,BLOCK)
			if i%3==0:
				_window(door+x*4.175+UP*1.92+z*.114,z,8.271,3.81,2 if i==3 else 7)
		_box(y+UP*4.337+z*.341,Vector3(24.71,1.274,1.271),LEAD,METAL,z,BLOCK)
		_sign(y+UP*4.372+z*1.021,z,7.73,1.02,76,WHITE,0,BLOCK)
		_box(y+UP*3.69+z*1.632,Vector3(25.481,.174,3.552),red,WASH,z,BLOCK)
		for side:float in [-1.,1.]:
			var foot:=y+x*side*11.527+z*2.878
			_rod(foot,foot+UP*3.68,.166,BRASS,COPPER,STREET)
			_bollard(foot,.181,3.68)
			var frame:=y+x*side*17.011+UP*2.31+z*.63
			_box(frame,Vector3(4.3,4.62,.673),LEAD,METAL,z,BLOCK)
			_sign(frame+z*.363,z,3.98,4.32,102 if side>0 else 106,Color.WHITE,2,BLOCK)
			_block(frame,Vector3(4.33,4.62,.692),z)
	_wayfinding(p+Vector3(-39.,0.,19.),W,113,76)
	_bench(p+Vector3(-38.,0.,-13.),W,3.813)
	_bench(p+Vector3(-38.,0.,13.),W,3.813)
	for x in [35,49,77,92]:
		_planter(Vector3(x,53.,178.),S,5.5+sin(x),4,false)

func _central_approach()->void:
	_set_zone("临江路")
	_guotai()
	_parcel(Vector3(-63.,53.,138.),78.,65.,115.,OVAL,S,2,74)
	_parcel(Vector3(-64.,53.,422.),82.,57.,191.,SAPPHIRE,N,2,41)
	_parcel(Vector3(63.,53.,423.),78.,56.,166.,RIBBON,N,2)
	_square(Vector3(0.,53.025,136.),90.,23.76,4,E)
	_square(Vector3(0.,53.025,426.),74.,23.76,4,E)
	for side:float in [-1.,1.]:
		for k in 4:
			var u:=Vector3(12.43*side,53.,101.+21.71*k)
			_planter(u,E,6.921+.631*k,3 if side>0 else 1,true)
			_bench(u+S*3.28,W*side)
			if side<0. or k!=2:_lamp(u+S*9.056,W*side,true)
		for k in 3:
			var u:=Vector3(12.43*side,53.,395.+21.421*k)
			_lamp(u,W*side)
			_planter(u+S*7.452,E,7.183,1,true)
			_bench(u+S*11.016,W*side)
	_wayfinding(Vector3(-13.266,53.,114.123),N,113,52)
	# The broad east-west paving stays continuous to the cliff stairs.
	_square(Vector3(-799.,53.025,285.),1359.8,27.9,4)
	_square(Vector3(331.5,53.025,285.),424.8,27.9,4)
	for x:float in [190.,360.]:
		_square(Vector3(x,53.025,180.51),180.942,23.9,4,E)
		_square(Vector3(x,53.025,344.59),90.984,23.9,4,E)

func _east_plateau()->void:
	_set_zone("民族路")
	for j in 4:
		var z:float=[137.,229.,340.,422.][j]
		var d:float=[69.,65.,62.,56.][j]
		var dir:=S if j<2 else N
		_parcel(Vector3(150.,53.,z),47.,d,[94.,132.,108.,164.][j],[TERRACED,OVAL,ART_DECO,APARTMENT][j],dir,1)
		_parcel(Vector3(238.,53.,z),57.,d,[121.,182.,319.,125.][j],[SAPPHIRE,FIN,VERTICAL,APARTMENT][j],dir,2,73 if j==2 else -1)
		_parcel(Vector3(313. if j<3 else 298.,53.,z),56. if j<3 else 36.,d,[86.,115.,189.,92.][j],[APARTMENT,LODGING,OVAL,ART_DECO][j],dir,1)
		_parcel(Vector3(417. if j<3 else 431.,53.,z),66. if j<3 else 49.,d,[134.,123.,151.,110.][j],[LODGING,TERRACED,FIN,SAPPHIRE][j],dir,1)
		_parcel(Vector3(497.,53.,z),56.,d,[84.,176.,113.,77.][j],[RIBBON,ART_DECO,APARTMENT,TERRACED][j],dir,1)
	for x:float in [190.,360.]:
		for side:float in [-1.,1.]:
			for j in 12:
				var z:=101.+24.1*j
				if absf(z-285.)<27.:continue
				var u:=Vector3(x+side*13.648,53.,z)
				_lamp(u,W*side)
				_planter(u+S*6.11,S,6.113+rng.randf_range(0.,2.),5 if j%2 else 0,false)
				if j%3==0:_bench(u+S*11.1,W*side)
	for x:float in [132.,163.,211.,236.,260.,298.,329.,392.,422.,449.,479.,514.]:
		for side:float in [-1.,1.]:
			var at:=Vector3(x,53.,285.+side*16.883)
			_lamp(at,N*side,true)
			_planter(at+E*4.18,S,6.234+rng.randf_range(.0,2.),5 if side>0. else 1,false)
			_bench(at+E*7.68,N*side)
	_wayfinding(Vector3(346.,53.,266.),W,113,55)
	_wayfinding(Vector3(376.,53.,307.),E,113,54)
	_wayfinding(Vector3(532.,53.,303.),W,114,56)

func _west_plateau()->void:
	var cuts:=[-1474.,-1372.,-1281.,-1198.,-1106.,-1018.,-925.,-829.,-734.,-651.,-565.,-475.,-386.,-301.,-210.,-115.]
	for i in cuts.size()-1:
		if i%3==0:_set_zone("民权路"+str(i/3))
		var x0:float=cuts[i]
		var x1:float=cuts[i+1]
		var x:=(x0+x1)*.5
		var west:=x< -450.
		for row in 4:
			var z:float=[137.,228.,342.,423.][row]
			var d:float=[70.,67.,64.,55.][row]-rng.randf_range(.0,7.9)
			var dir:=S if row==1 else (N if row==2 or row==0 else S)
			var h:=rng.randf_range(46.,140.) if west else rng.randf_range(92.,191.)
			if row==0:h*=.738
			if row==1 and i in [2,7,11,13]:h+=61.
			if row==2 and i in [1,5,9,12,14]:h+=81.
			var profile:=_pick(OUTER if west else INNER)
			if i==13 and row==1:profile=ART_DECO
			if i==12 and row==2:profile=VERTICAL
			var label:=_pick(NAMES) if h>154. else -1
			var quality:=0 if west else (2 if i>12 else 1)
			var centre:=Vector3(x+rng.randf_range(-2.,2.),53.,z+rng.randf_range(-1.7,1.7))
			var w:=x1-x0-rng.randf_range(19.3,25.3)
			_parcel(centre,w,d,h,profile,dir,quality,label)
		for side:float in [-1.,1.]:
			for offset:float in [-.28,0.,.28]:
				var base:=Vector3(x+offset*(x1-x0),53.,285.+side*16.86)
				_lamp(base,N*side,not west)
				_planter(base+E*4.926,S,rng.randf_range(6.,9.),1,false)
				if offset==0.:_bench(base+E*9.152,N*side)
		for z:float in [182.,388.]:
			var u:=Vector3(x,53.,z)
			_planter(u,S,7.147,5,false)
			_lamp(u+E*4.533,N)
			_bench(u-E*4.693,N)
	_wayfinding(Vector3(-124.,53.,302.),E,113,51)


func _jiangbei()->void:
	_set_zone("国金中心")
	# Five towers line the edges of a three-storey shopping podium, around
	# an open square reached along both short sides.
	_parcel(Vector3(-125.,23.,-806.),78.,78.,300.,IFS,S,2,69)
	_parcel(Vector3(-234.,23.,-803.),69.,67.,150.,SAPPHIRE,S,1)
	_parcel(Vector3(-14.,23.,-803.),71.,68.,150.,SAPPHIRE,S,1)
	_parcel(Vector3(-224.,23.,-696.),71.,71.,100.,OVAL,E,1)
	_parcel(Vector3(-21.,23.,-694.),72.,69.,100.,OVAL,W,1)
	_square(Vector3(-122.5,23.025,-704.),126.,109.,2)
	for side:float in [-1.,1.]:
		for j in 5:
			var a:=Vector3(-122.5+side*49.1,23.,-748.+j*20.333)
			_planter(a,S,7.+.53*j,4,false)
			_lamp(a+S*5.44,W*side)
			_bench(a+S*9.434,W*side)
		_wayfinding(Vector3(-122.+side*14.15,23.,-673.),S,115,40)
	# The river-facing line is shorter, so the upper crowns remain layered
	# in the view from the old town. The bridge and theatre axes stay open.
	var fronts:=[[-244.,64.,114.,TERRACED],[-144.,75.,142.,RIBBON],[-58.,57.,92.,OVAL],
		[46.,65.,183.,VERTICAL],[122.,59.,128.,FIN]]
	for row:Array in fronts:
		_parcel(Vector3(row[0],23.,-567.),row[1],79.,row[2],row[3],S,1)
	for x:float in [68.,127.]:
		_parcel(Vector3(x,23.,-696.),45.,74.,184. if x<100. else 155.,SAPPHIRE,S,1)
		_parcel(Vector3(x,23.,-811.),45.,73.,287. if x<100. else 251.,VERTICAL,S,1)
	for group in 3:
		_set_zone("江北城"+str(group))
		var span:Array=[[-866.,-311.],[-302.,166.],[213.,817.]][group]
		var columns:int=[6,5,6][group]
		var gap:float=(span[1]-span[0])/columns
		for j in columns:
			var x:float=span[0]+gap*(j+.5)
			for k in 4:
				if group==1 and k<3:continue
				if group==2 and j<2 and k<2:continue
				var z:float=[-564.,-688.,-807.,-930.][k]
				var h:=rng.randf_range(79.,181.)+k*20.
				var code:=_pick(OFFICE_BELT)
				if k==0:h*=.672
				if k==1 and group==0 and j==4:
					h=325.
					code=VERTICAL
				if k==2 and group==2 and j==1:
					h=267.
					code=LANTERN
				if k==3 and group==1 and j==1:
					h=398.
					code=FIN
				var w:=gap-rng.randf_range(21.,36.)
				var d:=rng.randf_range(63.,87.)
				var centre:=Vector3(x+rng.randf_range(-3.,3.),23.,z+rng.randf_range(-6.,6.))
				_parcel(centre,w,d,h,code,S,1 if k==0 else 0,75 if h>290. else -1)
			if not (group==2 and j<2):
				for z:float in [-508.,-631.]:
					for offset:float in [-.25,.25]:
						var u:=Vector3(x+gap*offset,23.,z)
						_lamp(u,S)
						_planter(u+E*5.61,S,rng.randf_range(6.72,9.56),5,false)
						_bench(u+E*9.44,S)
	for side:float in [-1.,1.]:
		for j in 16:
			var z:=-503.-j*29.18
			var u:=Vector3(190.+side*25.11,23.,z)
			_lamp(u,W*side)
			_planter(u+S*7.831,S,7.470,1,false)
			_bench(u-S*4.883,W*side)

func construct(node:Node3D,w:Node)->void:
	_begin(node,w)
	_corner_lots()
	_bookroom()
	_central_approach()
	_east_plateau()
	_west_plateau()
	_raffles()
	_opera()
	_jiangbei()
	_finish()
