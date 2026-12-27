extends "res://scripts/skyline_crystal.gd"

const THEATRE_AT := Vector3(318.5,26.,-599.)
const JADE := Color("86b2a8")
const STAGE := Color("7b4633")

func _facet(a:Vector3,b:Vector3,c:Vector3,id:int,shade:Color)->void:
	var sheet:=_sheet(FACADE)
	var n:=(c-a).cross(b-a).normalized()
	if n.length_squared()<.5:return
	var x_axis:=Vector3(n.z,0.,-n.x).normalized()
	if x_axis.length_squared()<.5:x_axis=E
	var y_axis:=n.cross(x_axis)
	for q:Vector3 in [a,b,c]:
		sheet.idx.append(sheet.v.size())
		sheet.v.append(q)
		sheet.n.append(n)
		sheet.c.append(_ink(shade,THEATRE))
		var rel:=q-THEATRE_AT
		sheet.u.append(Vector2(x_axis.dot(rel),y_axis.dot(rel)))
		sheet.s.append(Vector2(10.6+id*1.17,3.68))

func _crag(id:int,lower:Array,upper:Array,vertex:Vector3)->void:
	# Each of the eleven shells has its own footprint, high edge and ridgeline.
	# Split non-planar panels here, so triangle normals never cross a fold.
	var lo:=PackedVector3Array()
	var hi:=PackedVector3Array()
	for row:Array in lower:lo.append(THEATRE_AT+Vector3(row[0],row[1],row[2]))
	for row:Array in upper:hi.append(THEATRE_AT+Vector3(row[0],row[1],row[2]))
	var tip:=THEATRE_AT+vertex
	var stone:=JADE.darkened(.018*(id%6))
	for k in lo.size():
		var j:=(k+1)%lo.size()
		var a:=lo[k]
		var b:=hi[k]
		var c:=hi[j]
		var d:=lo[j]
		_facet(a,b,c,id,stone)
		_facet(a,c,d,id,stone)
		_facet(tip,c,b,id,stone.lightened(.06))
		_beam(b,c,.268,Color("b6cabb"),METAL,FAR)
		_beam(a,b,.18,Color("889f93"),METAL,FAR)
		_beam(a,d,.17,Color("e6f2d5"),TRIM,FAR)
		_beam(b,tip,.19,Color("b9c4bc"),METAL,FAR)
		if k==0 or k==2:
			_beam(a,c,.137,Color("bccbbf"),METAL,BLOCK)
		var span:=maxi(1,roundi(a.distance_to(d)/5.9))
		for m in range(1,span):
			# Follow the two physical halves of each folded glass panel.
			var f:=float(m)/span
			var splice:=a.lerp(c,f)
			_beam(a.lerp(d,f),splice,.113,Color("859f97"),METAL,BLOCK)
			_beam(splice,b.lerp(c,f),.113,Color("859f97"),METAL,BLOCK)
	_cap(lo,Color("776657"),METAL,FAR,false)
	_hull(lo,hi,false)

func _theatre_glass()->void:
	# Two large fly towers run along the central axis. Smaller folded
	# volumes mask the rigging, with slits of warm foyer behind them.
	_crag(0,[[-74,8,17],[-11,8,22],[-6,8,-27],[-65,8,-38]],
		[[-71,43,23],[-5,49,26],[-13,54,-24],[-57,48,-26]],Vector3(-29,56,-6))
	_crag(1,[[6,8,18],[73,8,17],[76,8,-33],[12,8,-30]],
		[[8,37,26],[79,32,16],[65,44,-36],[4,41,-21]],Vector3(31,46,1))
	_crag(2,[[-82,7,36],[-57,7,35],[-61,7,-11],[-84,7,-24]],
		[[-95,29,32],[-57,34,27],[-60,37,-17],[-83,22,-28]],Vector3(-68,38,14))
	_crag(3,[[-53,7,38],[-15,7,42],[-14,7,19],[-57,7,13]],
		[[-67,31,51],[-19,25,44],[-14,35,19],[-61,34,11]],Vector3(-38,36,30))
	_crag(4,[[12,8,43],[44,8,40],[57,8,19],[10,8,14]],
		[[8,29,50],[55,37,39],[61,28,11],[11,35,19]],Vector3(28,39,28))
	_crag(5,[[52,7,34],[83,7,28],[82,7,-19],[54,7,-13]],
		[[51,23,47],[94,16,29],[91,28,-22],[62,32,-14]],Vector3(76,33,5))
	_crag(6,[[-81,8,-9],[-53,8,-18],[-44,8,-43],[-76,8,-44]],
		[[-89,19,-8],[-45,24,-17],[-44,30,-53],[-82,26,-48]],Vector3(-62,31,-24))
	_crag(7,[[-47,8,-22],[-10,8,-16],[-11,8,-43],[-53,8,-41]],
		[[-51,35,-20],[-12,31,-16],[-7,26,-51],[-49,17,-47]],Vector3(-27,37,-32))
	_crag(8,[[12,7,-11],[63,7,-23],[72,7,-41],[13,7,-41]],
		[[8,24,-18],[66,33,-20],[74,17,-49],[16,36,-54]],Vector3(46,36,-37))
	_crag(9,[[-18,15,18],[21,15,22],[16,15,-43],[-17,15,-43]],
		[[-17,35,15],[33,26,31],[25,37,-42],[-25,28,-46]],Vector3(9,41,-9))
	_crag(10,[[-21,12,48],[21,12,47],[18,12,9],[-18,12,11]],
		[[-31,21,52],[17,18,59],[25,24,19],[-23,25,17]],Vector3(-6,27,32))

func _foyer()->void:
	var p:=THEATRE_AT
	for side:float in [-1.,1.]:
		# Glass walls lifted off the plinth, with a continuous public arcade
		# down the middle and an illuminated wood lining on the inner walls.
		var c:=p+E*side*45.8
		var floor_shape:=_bevel(c,69.4,81.6,4.18)
		var top:=_lift(floor_shape,UP*8.202)
		_shell(floor_shape,top,Color("415967"),MALL,718.+side,4.181)
		_hull(floor_shape,top)
		_cap(top,INK,METAL)
		var x:=E*side
		var inner:=p+x*10.83
		_box(inner+UP*7.89,Vector3(79.,15.78,.93),STAGE,TIMBER,x,FAR)
		_block(inner+UP*7.89,Vector3(79.,15.78,.93),x)
		for j in 16:
			var rib:=inner+S*(j-7.5)*4.79
			_box(rib-x*.493+UP*7.48,Vector3(.221,14.918,.26),Color("b07646"),TIMBER,x,STREET)
			_box(rib-x*.63+UP*6.83,Vector3(.041,13.16,.054),GOLD,TRIM,x,STREET)
		for j in 6:
			var sign_p:=inner+S*(j-2.5)*11.54-x*.852+UP*3.8
			_box(sign_p,Vector3(5.62,6.788,.511),BRASS,COPPER,x,STREET)
			_sign(sign_p-x*.279,-x,5.19,6.39,100+((j*2+(2 if side>0. else 4))%8),Color.WHITE,2,STREET)
			_block(sign_p-UP*.164,Vector3(5.671,7.46,.581),x)
			_bench(sign_p-UP*3.8-x*1.4,-x,3.12)
		for h:float in [.34,8.16,9.117,13.716]:
			_box(inner+UP*h-x*.526,Vector3(78.62,.247,.385),BRASS,COPPER,x,STREET)
			_box(inner+UP*(h-.08)-x*.732,Vector3(78.42,.076,.133),WHITE,TRIM,x,STREET)
		for z:float in [-1.,1.]:
			for i in 11:
				var col:=p+x*(11.93+i*6.537)+S*z*41.379
				_rod(col,col+UP*8.11,.244,STEEL,METAL,FAR)
				_bollard(col,.258,8.12)
				_rod(col,col+UP*.696,.306,BRASS,COPPER,BLOCK)
			var point:=p+x*27.92+S*z*41.804
			_box(point+UP*5.838,Vector3(17.78,1.966,1.53),LEAD,METAL,S,BLOCK)
			_sign(point+UP*5.867+S*z*.807,S*z,11.79,1.655,87 if side<0. else 88,WHITE,0,BLOCK)
			_box(point+UP*4.761,Vector3(20.63,.49,6.22),Color("9b896b"),METAL,S,BLOCK)
			_box(point+UP*4.763+S*z*3.128,Vector3(20.63,.088,.112),GOLD,LENS,S,BLOCK)
			for i in 7:
				var door:=point+x*(i-3.)*2.07
				_box(door+UP*2.001,Vector3(1.922,4.063,.128),Color("303f45"),METAL,S,STREET)
				_window(door+UP*2.054+S*z*.089,S*z,1.81,3.955,7)
				_rod(door+S*z*.174+UP*.902,door+S*z*.174+UP*2.017,.047,BRASS,COPPER,STREET)
			_block(point+UP*2.,Vector3(14.91,4.036,.329),S)
	# The public foyer has separate light wells and a suspended ribbed soffit.
	_box(p+UP*13.984,Vector3(22.08,.488,81.44),Color("7b542f"),TIMBER,S,BLOCK)
	for k in 16:
		var beam:=p+UP*13.536+S*(k-7.5)*5.21
		_box(beam,Vector3(21.18,.674,.516),Color("a97249"),TIMBER,S,BLOCK)
		_box(beam-UP*.369,Vector3(20.415,.091,.24),GOLD,LENS,S,BLOCK)
	for z:float in [-1.,1.]:
		var v:=S*z
		var entry:=p+v*42.28
		for sign_x:float in [-1.,1.]:
			var col:=entry+E*8.23*sign_x
			_rod(col,col+UP*12.,.387,BRASS,COPPER,BLOCK)
			_bollard(col,.399,12.)
			_rod(col+UP*.37,col+UP*2.372,.402,GOLD,WASH,STREET)
			_wayfinding(entry+E*sign_x*13.81+v*5.234,v,115,91)
		var w:=22.11 if z<0. else 27.93
		_box(entry+v*2.936+UP*9.116,Vector3(w,4.588,2.91),Color("243f42"),METAL,S,FAR)
		_sign(entry+UP*9.138+v*4.432,v,w*.806,3.785,37,WHITE,0,FAR)
		_box(entry+UP*6.584+v*3.009,Vector3(w+1.224,.481,6.041),BRASS,COPPER,S,FAR)
		_box(entry+UP*6.632+v*6.075,Vector3(w+1.218,.134,.166),WHITE,LENS,S,FAR)
		_fill(entry+UP*5.328+v*1.5,Color("ffbf82"),13.4,2.61)
	for z:float in [-21.,.0,21.]:
		_fill(p+UP*5.74+S*z,Color("ffb965"),16.2,3.37)
		for j in range(17):
			var r:=_dir(j*.56)
			var radius:=1.796+.073*j
			var end:=p+S*z+r*radius+UP*(8.314+.133*j)
			var start_point:=Vector3(end.x,p.y+13.833,end.z)
			_rod(start_point,end,.019,BRASS,COPPER,STREET)
			_rod(end-UP*.912,end,.071,GOLD,BULB,STREET)

func _theatre_plaza()->void:
	var p:=THEATRE_AT
	var podium:=_bevel(p-UP*3.13,199.,128.,7.222)
	var terrace:=_lift(podium,UP*3.13)
	_clad(podium,3.13,Color("a8a195"),STONE)
	_hull(podium,terrace,false)
	_square(p+UP*.022,188.,122.,2)
	_square(Vector3(p.x,23.025,-512.51),191.75,44.78,2)
	for side:float in [-1.,1.]:
		var edge:=p+S*side*64.
		var width:=61.86 if side>0. else 29.84
		_stair(edge-UP*3.+S*side*9.9,S*side,width,20,.495,.15,Color("928b7f"))
		for x:float in [-1.,1.]:
			var start_edge:=edge+E*x*(width*.5+.196)
			var end_edge:=edge+E*x*92.18
			var next:=p+E*x*99.5+S*side*56.7
			_rail(start_edge,end_edge,1.18,STEEL)
			_rail(end_edge,next,1.18,STEEL)
			_rail(next,p+E*x*99.5+S*side*12.21,1.18,STEEL)
			for k in range(3):
				var at:=edge+E*x*(41.39+k*19.665)-S*side*5.25
				_planter(at,S,4.3+k*.843,2,false)
				_bench(at+E*x*4.34,S*side,3.6)
			var light:=edge+E*x*(width*.5+2.15)
			_lamp(light+S*side*7.88-UP*3.,S*side)
			for k in range(3):
				var post:=edge+E*x*(width*.5+13.99+5.105*k)-UP*3.+S*side*4.332
				_rod(post,post+UP*8.113,.061,STEEL,METAL,BLOCK)
				_bollard(post,.099,8.113)
				_box(post+E*x*.971+UP*5.49,Vector3(1.93,4.793,.084),Color("77273b"),CAST,S,BLOCK)
				_sign(post+E*x*.971+UP*5.458+S*side*.055,S*side,1.91,3.255,102 if k%2 else 106,Color.WHITE,2,BLOCK)
		_stair(p+E*side*108.2-UP*3.,E*side,24.,20,.435,.15,Color("959289"))
	for x:float in [-1.,1.]:
		for k in range(4):
			var at:=p+E*x*(11.315+k*21.625)+S*97.-UP*3.
			_bench(at,S)
			_lamp(at+E*x*4.22,S)
			if k>0:_planter(at-E*x*5.11,S,7.36,4,false)
		_wayfinding(p+E*x*9.362+S*79.754-UP*3.,S,115,59)

func _opera()->void:
	_set_zone("江北嘴大剧院")
	_theatre_plaza()
	_theatre_glass()
	_foyer()
