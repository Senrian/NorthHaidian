extends "res://scripts/skyline_book.gd"

# The first six profiles are skyline markers. The tile infill deliberately
# mixes old framed housing, brick towers, round curtain walls and office slabs.
enum {WFC, IFS, ART_DECO, VERTICAL, OVAL, LANTERN, TERRACED, SAPPHIRE, APARTMENT, LODGING, FIN, RIBBON}
const TOWER_GLASS := ["567786","496f82","a8977a","467993","4d788e","506e82","737e87","45677b","94867b","786f68","446776","51788a"]
const PROFILE := [OFFICE,LED,CLASSIC,LED,OFFICE,MATRIX,TERRACE,OFFICE,FLATS,HOTEL,OFFICE,OFFICE]
const CROWN := ["e0f6ff","7ad8ff","ffd268","74ceff","c5e2f1","ffbc63","ffdda5","b4e7ff","ffd081","ffb159","ffd19c","91d3fe"]

func _tower(p:Vector3,w:float,d:float,height:float,code:int,label:int=-1,n:Vector3=S,detail:int=0)->void:
	var seed_value:=rng.randf_range(1.,927.)
	var c:=Color(TOWER_GLASS[code]).lightened(rng.randf_range(-.11,.102))
	var rim:=Color(CROWN[code])
	var profile:int=PROFILE[code]
	var stone:=Color("a49581") if code in [ART_DECO,APARTMENT] else Color("5a6568")
	var radius:=minf(w,d)
	var cut:float=radius*[.154,.052,.121,.15,.439,.099,.243,.173,.055,.038,.137,.298][code]
	var corners:=1
	if code in [WFC,OVAL,TERRACED,RIBBON]:corners=4 if detail>0 else 3
	var head:=minf(height*.174,42.) if code==ART_DECO else minf(height*.113,16.8)
	if code in [IFS,WFC,LANTERN]:head=minf(25.8,height*.15)
	var main_h:=height-head
	var wall_hi:=p+UP*main_h
	var pitch:=rng.randf_range(3.12,3.56) if code in [APARTMENT,TERRACED] else rng.randf_range(3.75,4.28)
	var scale:=.927 if code in [VERTICAL,IFS,OVAL,FIN] else 1.
	var lo:=_bevel(p,w,d,cut,n,corners)
	var hi:=_bevel(wall_hi,w*scale,d*scale,cut*scale,n,corners)
	_shell(lo,hi,c,profile,seed_value,pitch)
	_cap(hi,stone,SLATE)
	_hull(lo,hi,false)
	var levels:=maxi(1,floori(main_h/52.))
	for i in range(1,levels+1):
		var f:=float(i)/levels
		var h:=main_h*f
		var s:=lerpf(1.,scale,f)
		var thick:=1.46 if i<levels else .72
		var belt:=_bevel(p+UP*(h-thick),w*s+.34,d*s+.34,cut*s,n,corners)
		_clad(belt,thick,stone,METAL,FAR,false)
		var trim:=_bevel(p+UP*(h-.21),w*s+.41,d*s+.41,cut*s,n,corners)
		_clad(trim,.207 if code!=APARTMENT else .137,rim,TRIM if code!=APARTMENT else WASH,FAR,false)
	# Projected structural fins and separate luminous edges catch the sunset.
	var skip:=maxi(1,corners+1)
	for k in range(0,lo.size(),skip):
		var v:=(lo[k]-p).normalized()
		var width:=.72 if detail>0 else .446
		var tint:=PALE if code in [WFC,ART_DECO,APARTMENT] else STEEL
		_beam(lo[k],hi[k],width,tint,METAL,FAR)
		if code!=APARTMENT:
			_beam(lo[k]+v*width*.574,hi[k]+v*width*.574,.191 if detail<1 else .307,rim,TRIM,FAR)
		if detail>0 and corners>1:
			_beam(lo[k+corners],hi[k+corners],.366,STEEL,METAL,FAR)
			_beam(lo[k+corners]+v*.28,hi[k+corners]+v*.28,.215,rim,TRIM,FAR)
	var x:=_r(n)
	if code in [WFC,IFS,ART_DECO,FIN,APARTMENT,LANTERN]:
		for sign_y:float in [-1.,1.]:
			var z:=n*sign_y
			var posts:=5 if detail<1 else 9
			var reach:=w-2.*cut-1.64
			for k in posts:
				var u:=(float(k)/(posts-1)-.5)*reach
				var offset:=x*u+z*d*.5
				var rib_w:=.63 if code in [APARTMENT,ART_DECO] else .194
				_beam(p+offset,wall_hi+offset*scale,rib_w,PALE if code in [ART_DECO,APARTMENT,WFC] else STEEL,METAL,FAR if detail>0 else BLOCK)
				if detail>0 and k%2==0:
					_beam(p+offset+z*rib_w*.55,wall_hi+offset*scale+z*rib_w*.55,.148,rim,TRIM,FAR)
	if code==TERRACED or (detail>0 and code==LODGING):
		var count:=ceili(main_h/pitch)
		for k in range(1,count,1 if detail>0 else 2):
			if k*pitch>main_h:break
			var row:=_bevel(p+UP*(k*pitch-.18),w+1.34,d+1.34,cut,n,2)
			_clad(row,.244,PALE,STONE,FAR if detail>0 else BLOCK,false)
	if code==APARTMENT:
		for sign_x:float in [-1.,1.]:
			var a:=p+x*w*.5*sign_x+n*d*.116
			var shaft:=_bevel(a,3.52,d*.28,.35,n)
			var b:=_lift(shaft,UP*(main_h+head*.52))
			_shell(shaft,b,Color("777774"),FLATS,seed_value+.1,pitch)
			_cap(b,stone,SLATE)
			_box(a+UP*(main_h+head*.53),Vector3(3.88,.48,d*.304),PALE,STONE,n,FAR)
	if detail>0 and code in [VERTICAL,LANTERN,FIN]:
		for side:float in [-1.,1.]:
			var width:=w-2.*cut-.28
			for i in levels*2:
				var a:=float(i)/(levels*2)
				var b:=float(i+1)/(levels*2)
				var s:=(1 if i%2 else -1)*.5
				var a0:=p+UP*main_h*a+(n*d*side*.5+x*(width*s))*lerpf(1.,scale,a)
				var b0:=p+UP*main_h*b+(n*d*side*.5-x*(width*s))*lerpf(1.,scale,b)
				_beam(a0,b0,.606,STEEL,METAL,FAR)
				_beam(a0+n*side*.414,b0+n*side*.414,.23,rim,TRIM,FAR)
	_tower_crown(wall_hi,w*scale,d*scale,head,cut*scale,corners,code,label,n,c,rim,seed_value,detail)

func _tower_crown(p:Vector3,w:float,d:float,h:float,cut:float,corners:int,code:int,label:int,n:Vector3,c:Color,rim:Color,seed_value:float,detail:int)->void:
	var x:=_r(n)
	var apex:=p+UP*h
	var steel:=Color("687274")
	var roof_scale:=.92 if code in [WFC,IFS,LANTERN] else (.22 if code==ART_DECO else .54)
	_hull(_bevel(p,w*.98,d*.98,cut,n),_bevel(apex,w*roof_scale,d*roof_scale,cut*roof_scale,n),false)
	if code==ART_DECO:
		var low:=p
		var widths:=[.9,.755,.51,.394]
		for j in widths.size():
			var span:float=widths[j]
			var step_h:float=h*[.179,.142,.158,.131][j]
			var base:=_bevel(low,w*span,d*span,cut*span,n)
			var top:=_lift(base,UP*step_h)
			_shell(base,top,c,CLASSIC,seed_value+j,3.21)
			_cap(top,PALE,STONE)
			_clad(_bevel(low+UP*step_h,w*span+.7,d*span+.7,cut*span,n),.58,rim,TRIM)
			low+=UP*step_h
		var b0:=_bevel(low,w*.43,d*.43,cut*.43,n)
		var b1:=_bevel(apex-UP*h*.106,w*.075,d*.075,cut*.075,n)
		_belt(b0,b1,Color("4b6862"),COPPER)
		for a in b0.size():_beam(b0[a],b1[a],.266,rim,TRIM,FAR)
		_rod(apex-UP*h*.14,apex+UP*.44,.226,BRASS,COPPER,FAR)
	elif code in [WFC,IFS,FIN,VERTICAL,LANTERN]:
		var z0:=_bevel(p,w*.996,d*.996,cut,n,corners)
		var z1:=_bevel(apex,w*.982,d*.982,cut,n,corners)
		if code in [FIN,VERTICAL]:
			for j in z1.size():
				var point:=z1[j]-apex
				z1[j]-=UP*h*(.47+point.dot(x)/w*.84)
		_shell(z0,z1,c.lightened(.08),OFFICE,seed_value+5.,4.06)
		_cap(z1,steel,SLATE)
		for j in z1.size():
			var k:=(j+1)%z1.size()
			var v:=(z0[j]-p).normalized()
			_beam(z1[j],z1[k],.51,rim,LENS,FAR)
			_beam(z0[j]+v*.21,z1[j]+v*.21,.476,rim,TRIM,FAR)
			var count:=floori(z0[j].distance_to(z0[k])/1.56)
			if count>0 and (detail>0 or code==LANTERN):
				for i in range(1,count):
					var f:=float(i)/count
					var a:=z0[j].lerp(z0[k],f)
					var b:=z1[j].lerp(z1[k],f)
					_beam(a,b,.202,Color("d5dae0"),METAL,FAR)
					if label<0:_beam(a+v*.179,b+v*.179,.18,rim,WASH,FAR)
		if code==WFC:
			var core:=_bevel(apex,w*.676,d*.672,cut*.721,n,3)
			_clad(core,h*.127,steel,METAL)
			_drum(apex+UP*(h*.126),d*.218,d*.218,1.16,32,Color("686a68"),SLATE)
			for side:float in [-1.,1.]:
				_box(apex+UP*.54+n*side*d*.46,Vector3(w*.485,1.11,.41),rim,LENS,n,FAR)
		if label>=0:
			for side:float in [-1.,1.]:
				var loc:=p+UP*h*.546+n*side*(d*.5+.7)
				_sign(loc,n*side,minf(w*.734,h*2.14),minf(w*.235,h*.62),label,WHITE,5,FAR)
	else:
		var cov:=.76 if code!=APARTMENT else .592
		var small:=.92 if code in [OVAL,RIBBON] else .69
		var base:=_bevel(p,w*small,d*small,cut*small,n,corners)
		var high:=_lift(base,UP*(h*cov))
		_shell(base,high,c.lightened(.07),OFFICE,seed_value+31.,3.47)
		_cap(high,steel,SLATE)
		_clad(high,.425,rim,TRIM if code!=APARTMENT else WASH)
		_box(p+UP*(h*.854),Vector3(w*.39,h*.253,d*.386),steel,METAL,n,FAR)
		for j in range(0,base.size(),corners+1):
			_beam(base[j],high[j],.264,rim,TRIM,FAR)
		if label>=0 and h>5.:
			_sign(p+UP*h*.394+n*(d*small*.5+.2),n,minf(w*.46,h*1.8),h*.421,label,WHITE,5,FAR)
		if detail>0:
			for j in 3:
				_box(apex+n*d*.256+x*(j-1)*2.76,Vector3(2.24,.764,2.56),Color("999a90"),METAL,n,BLOCK)
				_rod(apex+n*d*.256+x*(j-1)*2.76+UP*.381,apex+n*d*.256+x*(j-1)*2.76+UP*.573,.76,INK,METAL,BLOCK)
	if h>7.75:
		var mast:=p+UP*h
		if code in [VERTICAL,FIN]:mast+=x*(-w*.402)-UP*.144*h
		if code!=ART_DECO:
			_rod(mast-UP*h*.55,mast+UP*3.44,.105,STEEL,METAL,FAR)
			mast+=UP*3.46
		_ball(mast+UP*.441,Vector3.ONE*.556,Color("ff3731"),RED,FAR)


func _mall(p:Vector3,w:float,d:float,h:float,radius:float,corner:int,board:int,shop:int,brand:int)->void:
	# The leading quadrant of the podium is a real circular LED facade.
	# Extending a single sheet over the arc keeps type and dials undistorted.
	var pane:=Color("647886") if corner%2 else Color("716658")
	var skin:=Color("c5b499") if corner%2 else Color("a2b2b3")
	var stone:=Color("a99071") if corner%2 else Color("6f7c84")
	var arc:=9
	var lo:=_bevel(p-UP*.09,w,d,radius,S,arc)
	var hi:=_lift(lo,UP*(h+.09))
	_shell(lo,hi,pane,MALL,41.+corner,4.81,0.,FAR,PackedVector3Array(),29 if corner==2 else -1)
	_cap(hi,Color("6e7475"),SLATE)
	var footprint:=_bevel(p,w+.64,d+.64,radius,S,arc)
	if corner==2:
		_bookroom_hull(footprint,h+.35)
	else:
		_hull(footprint,_lift(hi,UP*.35))
	for a in range(4):
		var j:=(a+1)*(arc+1)-1
		var p1:=(lo[j]+UP*.09)
		var p2:=(lo[(j+1)%lo.size()]+UP*.09)
		if corner==2 and a==2:
			_bookroom_elevation(p1,p2,h,pane)
			continue
		var z:=(p2-p1).normalized().cross(UP)
		var target:=JFB-p
		var active:=z.dot(target)>0.
		var centre:=(p1+p2)*.5
		var width:=p1.distance_to(p2)
		var x:=_r(z)
		_shop_row(p1,p2,(shop+a*7)%32,2 if active else 1)
		for k in 5:
			var y:=5.+k*4.801
			if y>h-.44:break
			_box(centre+UP*y+z*.154,Vector3(width,.234,.48),skin,METAL,z,FAR)
			_box(centre+UP*(y+.131)+z*.378,Vector3(width,.067,.074),WHITE,TRIM,z,BLOCK)
		for k in 8:
			var pos:=p1.lerp(p2,float(k)/7.)
			_box(pos+UP*(h+4.96)*.5+z*.097,Vector3(.379,h-4.96,.472),skin,STONE,z,FAR)
		if active:
			var offset:=.236 if (centre+x).distance_to(JFB)<(centre-x).distance_to(JFB) else -.236
			var middle:=centre+UP*(h+6.)*.5+x*width*offset+z*.54
			var box_w:=minf(width*.368,(h-6.)*.953)
			var box_h:=(h-6.)*.84
			_box(middle,Vector3(box_w+.855,box_h+.855,.59),LEAD,METAL,z,FAR)
			_sign(middle+z*.325,z,box_w,box_h,100+[[4,0,0,6],[1,4,0,0],[0,5,3,0],[0,0,5,3]][corner][a],Color.WHITE,2,FAR)
			var heading:=centre+UP*(h-3.477)-x*width*offset+z*.55
			_box(heading,Vector3(width*.482,4.2,.92),stone,STONE,z,FAR)
			_sign(heading+z*.493,z,minf(width*.453,15.886),3.346,brand,WHITE,5,FAR)
		else:
			var band:=centre+UP*(h-4.39)+z*.6
			_box(band,Vector3(width*.602,4.14,.734),stone,METAL,z,BLOCK)
			_sign(band+z*.401,z,minf(width*.55,14.035),3.12,brand,GOLD,0,BLOCK)
	for row in [[4.76,.34,.22],[4.997,.112,.22],[h-.61,.456,.21],[h-.14,.181,.24],[h+.055,.493,.16]]:
		var edge:=_bevel(p+UP*row[0],w+2.*row[2],d+2.*row[2],radius+row[2],S,arc)
		_clad(edge,row[1],skin if row[1]>.2 else WHITE,METAL if row[1]>.2 else TRIM,FAR,false)
	for quarter in 4:
		var st:=quarter*(arc+1)
		for k in arc+1:
			var a:=lo[st+k]+UP*.09
			var z:=_dir((quarter+float(k)/arc)*PI*.5)
			var upper:=5.42 if quarter==corner else h
			_box(a+z*.033+UP*upper*.5,Vector3(.112,upper,.219),BRASS,METAL,z,BLOCK)
			if quarter==corner and k<arc:
				var z_next:=_dir((quarter+float(k+1)/arc)*PI*.5)
				var b:=lo[st+k+1]+UP*.09
				var u:=a+z*.532
				var v:=b+z_next*.532
				_solid(u+UP*5.18,u+UP*(h-.334),v+UP*(h-.334),v+UP*5.18,INK,METAL)
				var side_a:=u+z*.072
				var side_b:=v+z_next*.072
				_print_quad(side_a+UP*5.74,side_a+UP*(h-.863),side_b+UP*(h-.863),side_b+UP*5.74,100+board,Color.WHITE,2,FAR,float(k)/arc,float(k+1)/arc)
				for line:float in [5.312,h-.489]:
					_beam(u+UP*line,v+UP*line,.142,GOLD,TRIM,FAR)
			elif k%3==1:
				_box(a+z*.189+UP*(h+5.15)*.5,Vector3(.218,h-5.15,.33),skin,METAL,z,FAR)
	var head:=_dir((corner+.5)*PI*.5)
	var t:=_r(head)
	var arc_mid:=lo[corner*(arc+1)+4].lerp(lo[corner*(arc+1)+5],.5)
	# Cantilevered entrance and glass revolving-door frame below the screen.
	_box(arc_mid+head*.965+UP*4.21,Vector3(10.41,.38,3.99),skin,METAL,head,BLOCK)
	_box(arc_mid+head*2.99+UP*4.152,Vector3(10.43,.122,.114),GOLD,LENS,head,BLOCK)
	for side:float in [-1.,1.]:
		var col:=arc_mid+t*side*4.62+head*2.202+UP*.08
		_rod(col,col+UP*4.11,.19,BRASS,COPPER,STREET)
		_bollard(col,.211,4.15)
		for k in 5:
			var s0:=arc_mid+t*side*(k+.44)*.939+head*1.86+UP*3.998
			_rod(s0,s0+UP*.043,.112,WHITE,BULB,STREET)
	_box(arc_mid+head*.23+UP*1.898,Vector3(7.65,3.881,.613),LEAD,METAL,head,STREET)
	_window(arc_mid+head*.554+UP*1.811,head,7.43,3.602,4 if corner%2 else 7)
	_box(arc_mid+head*1.12+UP*3.627,Vector3(7.63,.715,1.33),LEAD,METAL,head,STREET)
	_sign(arc_mid+head*1.821+UP*3.625,head,4.025,.654,brand,WHITE,0,STREET)
	_block(arc_mid+head*.111+UP*1.86,Vector3(7.71,3.88,.92),head)
	_fill(arc_mid+head*3.221+UP*3.632,Color("ffc588"),8.911,2.2)

func _corner_lots()->void:
	_set_zone("解放碑")
	_square(JFB+UP*.025,238.,206.,0)
	_monument()
	# Four shopping streets leave the monument visible on each approach.
	_mall(Vector3(-62.,53.,229.),86.,68.,25.8,15.4,0,2,0,32)
	_mall(Vector3(61.,53.,229.),84.,68.,21.7,13.7,3,1,8,33)
	_mall(Vector3(-62.,53.,341.),86.,68.,23.6,14.2,1,7,16,34)
	_mall(Vector3(61.,53.,341.),84.,68.,24.9,15.6,2,0,24,35)
	_tower(Vector3(-71.,78.42,226.),51.,49.,313.58,WFC,70,S,2)
	_tower(Vector3(69.,74.22,225.),47.9,46.8,131.,ART_DECO,-1,S,2)
	_tower(Vector3(-70.,76.18,345.),43.,47.8,156.,OVAL,-1,S,2)
	_tower(Vector3(68.,77.24,344.),49.,42.8,129.,LODGING,-1,S,2)
	for s:float in [-1.,1.]:
		for other:float in [-1.,1.]:
			_lamp(JFB+Vector3(s*13.,0,other*19.),S*other,true)
			_lamp(JFB+Vector3(s*41.,0,other*16.44),S*other,true)
			_wayfinding(JFB+Vector3(s*13.45,0,other*32.8),S*other,113,50)
			for j in range(3):
				if s>0. and other>0. and j<2:continue
				var p:=JFB+Vector3(s*12.64,0,other*(47.8+16.4*j))
				_planter(p,E*s,6.3+j*.672,5 if j else 1)
				_bench(p+S*other*3.36,W*s)
				_lamp(p+S*other*8.1,W*s,true)
			for j in range(4):
				var p:=JFB+Vector3(s*(29.86+22.61*j),0,other*16.22)
				_planter(p,S*other,5.96+j*.626,3 if j%2 else 1)
				_bench(p+E*s*3.877,N*other)
				if j>0:_lamp(p+E*s*9.03,N*other,true)
			_bin(JFB+Vector3(s*13.336,0,other*63.06)+S*other*5.92,W*s)
			_bin(JFB+Vector3(s*58.16,0,other*16.48),N*other)
	# Wayfinding for pedestrians coming up from the river.
	_wayfinding(Vector3(-11.745,53,184.),N,113,61)
	_wayfinding(Vector3(110.076,53,267.),E,113,48)
	_wayfinding(Vector3(-110.11,53,303.),W,113,51)
