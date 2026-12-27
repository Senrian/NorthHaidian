extends "res://scripts/skyline_landmark.gd"

# The independent reading room occupies the actual corner podium. Its west
# facade is cut out, including the collision hull, over two storeys.
const NORTH_JAMB := 330.5
const SOUTH_JAMB := 351.5
const SHOP_X := 19.
const BACK_X := 33.1
const BOOK_Y := 53.
const CAFE_Y := 58.16
const BOOK_Z := [336.32,339.41,342.50,345.59]
const BOOK_TITLES := ["两江入夜","山城石阶","碑下听钟","过江索道"]
const COUNTER := Vector3(28.17,58.16,336.6)
const COFFEE_VIEW := Vector3(13.31,58.23,331.578)
const TEAK := Color("854b2d")
const WARM_PLASTER := Color("dfc5a2")
const PINE := Color("22463f")
const WALNUT := Color("563323")
const BOOK_INK := ["15465a","265464","b65336","a77b40","486958","d3b98c","decdb2","474445","5e3742","813a2e","81423c","c5a066"]
var tray:Node3D
var _spout:GPUParticles3D

func book_near(p:Vector3)->int:
	if p.x<21.28 or p.x>24.66 or absf(p.y-BOOK_Y)>1.13:return -1
	for i in 4:
		if absf(p.z-BOOK_Z[i])<1.531:return i
	return -1

func near_counter(p:Vector3)->bool:
	return absf(p.x-COUNTER.x)<1.83 and absf(p.z-COUNTER.z)<2.43 and absf(p.y-COUNTER.y)<1.03

func _paper(p:Vector3,z:Vector3,w:float,h:float,id:int,c:Color=Color.WHITE,style:int=1,tilt:float=0.,lod:int=CLOSE)->void:
	var rect:Rect2
	if id<4:
		rect=Rect2(id*512,0,512,768)
	elif id<8:
		rect=Rect2((id%2)*1024,768+floorf((id-4)/2.)*448,1024,448)
	else:
		rect=Rect2(id%4*512,1664+floorf((id-8)/4.)*128,512,128)
	rect=rect.grow(-2.)
	var ax:=_r(z)*w*.5
	var dy:=(UP*cos(tilt)-z*sin(tilt))*h*.5
	var uv0:=Vector2(rect.position.x,rect.end.y)/2048.
	var uv1:=Vector2(rect.end.x,rect.position.y)/2048.
	_sheet(PAPER,lod).quad(p-ax-dy,p-ax+dy,p+ax+dy,p+ax-dy,_ink(c,style),uv0,uv1,Vector2.ZERO,true)

func _bookroom_hull(path:PackedVector3Array,height:float)->void:
	for north in [true,false]:
		var jamb:=NORTH_JAMB if north else SOUTH_JAMB
		var end:=PackedVector3Array()
		for v in path:
			if (v.z<jamb if north else v.z>jamb):end.append(v)
		end.append(Vector3(SHOP_X-.32,BOOK_Y,jamb))
		end.append(Vector3(103.32,BOOK_Y,jamb))
		_hull(end,_lift(end,UP*height))
	_block(Vector3((BACK_X+103.32)*.5,53.+height*.5,341.),Vector3(103.32-BACK_X,height,21.))
	_block(Vector3((SHOP_X+BACK_X)*.5,63.14+(height-10.14)*.5,341.),Vector3(BACK_X-SHOP_X,height-10.14,21.),S,false)

func _bookroom_elevation(a:Vector3,b:Vector3,h:float,pane:Color)->void:
	var u:=Vector3(SHOP_X,BOOK_Y,NORTH_JAMB)
	var v:=Vector3(SHOP_X,BOOK_Y,SOUTH_JAMB)
	for pair:Array in [[a,u],[v,b]]:
		var start:Vector3=pair[0]
		var end:Vector3=pair[1]
		var mid:Vector3=(start+end)*.5
		var width:=start.distance_to(end)
		_wall(mid+UP*h*.5,W,width,h,pane,MALL,Vector2(47.,4.81))
		_shop_row(start,end,6 if mid.z<341. else 15,1)
	var centre:=(a+b)*.5
	_wall(centre+UP*(h+10.12)*.5,W,21.,h-10.12,pane,MALL,Vector2(48.,4.81))
	var top:=Vector3(SHOP_X,BOOK_Y+10.1,341.)
	for i in 11:
		_box(top+S*(i-5)*3.634+UP*(h-10.13)*.5+W*.169,Vector3(.321,h-10.13,.391),PALE,METAL,W,BLOCK)
	for y:float in [10.184,14.601,19.43]:
		_box(centre+UP*y+W*.236,Vector3(a.distance_to(b),.271,.54),STEEL,METAL,W,BLOCK)
		_box(centre+UP*y+W*.537,Vector3(a.distance_to(b),.083,.082),GOLD,TRIM,W,BLOCK)
	# A wider street-facing cultural banner over the open terrace.
	var sign_mid:=centre+UP*16.631+W*.753
	_box(sign_mid,Vector3(19.46,3.878,.89),PINE,METAL,W,FAR)
	_paper(sign_mid+W*.493,W,13.32,3.06,8,WHITE,0,0.,FAR)

func _book_shelf(p:Vector3,z:Vector3,length:float,height:float=2.673)->void:
	var t:=_r(z)
	var bays:=maxi(1,roundi(length/1.59))
	var span:=length/bays
	var space:=(height-.32)/6.
	_box(p+UP*height*.5,Vector3(length,height,.366),WALNUT,TIMBER,z,STREET)
	_block(p+UP*height*.5+z*.175,Vector3(length,height,.72),z)
	for k in bays+1:
		_box(p+t*(k*span-length*.5)+UP*height*.5+z*.296,Vector3(.049,height,.297),TEAK,TIMBER,z,STREET)
	for j in 7:
		var y:=.194+j*space
		_box(p+UP*y+z*.311,Vector3(length,.048,.391),TEAK,TIMBER,z,STREET)
		if j==6:break
		_box(p+UP*(y+space-.039)+z*.488,Vector3(length,.012,.016),GOLD,LENS,z,STREET)
		for k in bays:
			var start:=-length*.5+k*span+.042
			var end:=start+span-.087
			var counter:=0
			while start<end-.1:
				var wide:=rng.randf_range(.046,.106)
				var h:=space*rng.randf_range(.609,.864)
				var ink:=Color(BOOK_INK[rng.randi_range(0,BOOK_INK.size()-1)])
				var depth:=rng.randf_range(.188,.251)
				var q:=p+t*(start+wide*.5)+UP*(y+.026)+z*(.186+depth*.5)
				_box(q+UP*h*.5,Vector3(wide-.005,h,depth),ink,SILL,z,CLOSE)
				if counter%3!=1:
					_box(q+UP*h*.781+z*(depth*.5+.001),Vector3(wide*.739,.016,.008),PALE,SILL,z,CLOSE)
				if counter%4==0:
					_box(q+UP*h*.468+z*(depth*.5+.005),Vector3(.011,h*.323,.006),GOLD,SILL,z,CLOSE)
				counter+=1
				start+=wide

func _pendant(top:Vector3,bottom:float)->void:
	var at:=Vector3(top.x,bottom,top.z)
	_rod(top,at+UP*.141,.0145,INK,METAL,STREET)
	_drum(at+UP*.036,.274,.133,.234,12,BRASS,COPPER,0.,STREET)
	_ball(at,Vector3(.311,.226,.311),WHITE,BULB,STREET)

func _bookstand()->void:
	var base:=Vector3(24.78,BOOK_Y,340.954)
	_box(base+UP*.448,Vector3(1.56,.895,12.22),TEAK,TIMBER,S,STREET)
	_box(base+UP*.947,Vector3(1.83,.122,12.41),WARM_PLASTER,STONE,S,STREET)
	_box(base+UP*.854,Vector3(1.698,.029,12.277),GOLD,TRIM,S,STREET)
	_block(base+UP*.784,Vector3(1.871,1.546,12.427))
	for i in 4:
		var mid:=Vector3(24.43,BOOK_Y+1.014,BOOK_Z[i])
		var col:=Color(["14374a","77422c","385349","443350"][i])
		# Freestanding jacket and reading sample, tipped towards the viewer.
		_box(mid+S*.915+UP*.396,Vector3(.092,.781,.539),col,TIMBER,S,STREET)
		_paper(mid+S*.915+UP*.397+W*.052,W,.52,.762,i)
		var at:=mid+N*.254+UP*.33
		var angle:=.481
		_inst(BOX,at,(Basis(S,UP,W)*Basis(E,-angle)).scaled_local(Vector3(1.664,.732,.056)),col,CAST,STREET)
		_paper(at+W*.035+UP*.021,W,1.584,.663,4+i,Color.WHITE,1,angle)
		for sign_z:float in [-1.,1.]:
			_rod(at+S*.528*sign_z,at+S*.528*sign_z-UP*.361,.024,BRASS,METAL,CLOSE)
		for j in 5:
			var q:=mid+E*.681+UP*(.05+j*.096)+S*.491
			var z:=_dir(rng.randf_range(-.11,.11))
			_box(q,Vector3(.547,.089,.389),col if j%2==0 else PINE,TIMBER,z,CLOSE)
			_box(q-z*.195,Vector3(.529,.068,.008),WARM_PLASTER,CAST,z,CLOSE)
		for j in 3:
			var u:=mid+UP*(-.826+j*.271)+W*.446
			_box(u,Vector3(.056,.236,2.97),WALNUT,TIMBER,S,CLOSE)
			_box(u+W*.041,Vector3(.072,.042,.249),BRASS,COPPER,S,CLOSE)
		_pendant(Vector3(24.68,57.833,BOOK_Z[i]),56.071)
	var heading:=Vector3(25.071,56.775,340.938)
	_box(heading,Vector3(.156,1.074,6.141),PINE,METAL,S,STREET)
	_paper(heading+W*.098,W,4.111,.91,9,WHITE,0)
	for s:float in [-1.,1.]:
		_rod(heading+S*s*2.112,heading+S*s*2.112+UP*1.607,.021,BRASS,COPPER,CLOSE)

func _level(x0:float,x1:float,z0:float,z1:float)->void:
	var p:=Vector3((x0+x1)*.5,CAFE_Y-.139,(z0+z1)*.5)
	var sz:=Vector3(x1-x0,.278,z1-z0)
	_box(p,sz,Color("ac8763"),TIMBER,S,BLOCK)
	_block(p,sz,S,false)

func _book_stairs()->void:
	_level(11.33,33.1,330.5,348.351)
	_level(11.33,20.71,348.351,351.5)
	_level(30.31,33.1,348.351,351.5)
	var foot:=Vector3(20.71,53.,349.866)
	var head:=Vector3(30.31,CAFE_Y,349.866)
	_stair(foot,W,2.984,30,.32,.172,Color("927250"),STREET)
	_rail(Vector3(20.67,CAFE_Y,348.391),Vector3(30.31,CAFE_Y,348.391))
	_rail(Vector3(20.655,CAFE_Y,348.391),Vector3(20.655,CAFE_Y,351.45))
	for side:float in [-1.,1.]:
		var delta:=S*1.453*side
		_rod(foot+delta+UP*1.082,head+delta+UP*1.082,.052,BRASS,COPPER,STREET)
		for k in 11:
			var at:=foot.lerp(head,k*.1)+delta
			_rod(at,at+UP*1.082,.025,BRASS,METAL,CLOSE)
	var edge:=foot-S*1.482
	_block(Vector3(25.49,55.61,348.375),Vector3(9.642,5.22,.112))
	_solid(edge,edge+UP*5.067,edge+UP*5.067+E*9.617,edge+E*9.617,TEAK,TIMBER,STREET)
	_paper(Vector3(25.4,55.57,348.329),N,4.682,.874,10,WHITE,0)
	for j in 3:
		var u:=Vector3(22.112+j*3.327,55.23+j*1.777,351.359)
		_box(u,Vector3(1.043,1.376,.112),BRASS,METAL,S,STREET)
		_sign(u+N*.071,N,.995,1.318,104+j,Color.WHITE,2,STREET)
	var sign_point:=Vector3(20.354,56.837,349.789)
	_box(sign_point,Vector3(.089,.629,2.682),PINE,METAL,S,STREET)
	_paper(sign_point+W*.054,W,2.43,.526,19,WHITE,0)


func _chair(p:Vector3,z:Vector3)->void:
	var t:=_r(z)
	for side:float in [-1.,1.]:
		var base:=p+t*side*.231
		for front:float in [-1.,1.]:
			_rod(base+z*front*.23,base+z*front*.21+UP*.482,.025,BRASS,METAL,CLOSE)
		_rod(base-z*.21+UP*.46,base-z*.29+UP*.989,.03,BRASS,COPPER,CLOSE)
	_box(p+UP*.49,Vector3(.571,.097,.551),PINE,TIMBER,z,STREET)
	_box(p-z*.273+UP*.877,Vector3(.574,.249,.067),TEAK,TIMBER,z,STREET)
	_block(p+UP*.499,Vector3(.582,1.,.614),z)

func _tea_table(p:Vector3,axis:Vector3)->void:
	_rod(p,p+UP*.065,.336,BRASS,COPPER,STREET)
	_rod(p+UP*.064,p+UP*.761,.068,LEAD,METAL,STREET)
	_drum(p+UP*.735,.65,.65,.083,16,Color("d2b38c"),TIMBER,0.,STREET)
	_drum(p+UP*.766,.659,.659,.018,16,BRASS,COPPER,0.,STREET)
	_bollard(p,.655,.837)
	for side:float in [-1.,1.]:
		_chair(p+axis*side*.966,-axis*side)
		var cup:=p+axis*side*.34+UP*.82
		_rod(cup,cup+UP*.023,.133,WARM_PLASTER,CAST,CLOSE)
		_drum(cup+UP*.019,.065,.097,.098,12,Color("f0dfbc"),CAST,0.,CLOSE)
		_rod(cup+UP*.118,cup+UP*.122,.081,WALNUT,TIMBER,CLOSE)
	var vase:=p+UP*.841
	_drum(vase,.078,.049,.223,11,PINE,METAL,0.,CLOSE)
	for i in 3:
		var bud:=vase+UP*(.318+.053*i)+_dir(2.3*i)*.124
		_rod(vase+UP*.2,bud,.008,Color("599033"),CAST,CLOSE)
		_ball(bud,Vector3(.078,.072,.083),GOLD if i%2 else Color("dc5940"),SILL,CLOSE)

func _ceramic(item:Mesh,at:Vector3,col:Color)->void:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=col
	mat.roughness=.265
	var node:=MeshInstance3D.new()
	node.mesh=item
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position=at
	tray.add_child(node)

func _coffee_cup()->void:
	tray=Node3D.new()
	tray.name="半山书局·出杯"
	tray.position=Vector3(29.305,CAFE_Y+1.113,336.604)
	host.add_child(tray)
	for item:Array in [[.162,.196,.021,.013,"e6c893"],[.087,.134,.136,.092,"f3e3c5"],[.122,.122,.007,.159,"612e1a"]]:
		var cylinder:=CylinderMesh.new()
		cylinder.bottom_radius=item[0]
		cylinder.top_radius=item[1]
		cylinder.height=item[2]
		cylinder.rings=0
		cylinder.radial_segments=20
		_ceramic(cylinder,UP*item[3],Color(item[4]))
	var loop:=TorusMesh.new()
	loop.inner_radius=.041
	loop.outer_radius=.057
	loop.rings=16
	loop.ring_segments=8
	_ceramic(loop,S*.128+UP*.093,Color("f1dfb9"))
	(tray.get_child(3) as Node3D).rotation_degrees.z=90.
	if not _is_headless:
		_spout=GPUParticles3D.new()
		_spout.amount=18
		_spout.lifetime=1.684
		_spout.position=UP*.181
		var process:=ParticleProcessMaterial.new()
		process.gravity=UP*.061
		process.direction=UP
		process.initial_velocity_min=.168
		process.initial_velocity_max=.278
		process.spread=12.
		process.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		process.emission_sphere_radius=.068
		process.scale_min=.51
		process.scale_max=1.246
		process.turbulence_enabled=true
		process.turbulence_influence_min=.013
		process.turbulence_influence_max=.049
		_spout.process_material=process
		var q:=QuadMesh.new()
		q.size=Vector2(.214,.196)
		var vapor:=ShaderMaterial.new()
		vapor.shader=preload("res://shaders/skyline_steam.gdshader")
		q.material=vapor
		_spout.draw_pass_1=q
		tray.add_child(_spout)
	tray.visible=false

func _coffee_bar()->void:
	var base:=Vector3(29.692,CAFE_Y,337.618)
	_box(base+UP*.529,Vector3(1.179,1.058,10.46),PINE,TIMBER,S,STREET)
	_box(base+UP*1.078,Vector3(1.431,.069,10.66),Color("c3a886"),STONE,S,STREET)
	_box(base+UP*1.023+W*.647,Vector3(.057,.041,10.466),GOLD,TRIM,S,STREET)
	_block(base+UP*.56,Vector3(1.441,1.126,10.66))
	for j in 58:
		_box(base+W*.612+UP*.524+S*(j-28.5)*.174,Vector3(.071,.991,.046),BRASS,COPPER,S,CLOSE)
	var machine:=base+UP*1.129+S*.581
	_box(machine+UP*.354,Vector3(.833,.698,1.257),Color("826441"),COPPER,S,STREET)
	_box(machine+UP*.646+W*.145,Vector3(.866,.218,1.31),PINE,METAL,S,STREET)
	for i in 5:
		var jet:=machine+W*.458+S*(i-2)*.226
		_rod(jet+UP*.438,jet+UP*.571,.039,STEEL,METAL,CLOSE)
		_rod(jet+UP*.657,jet+UP*.657+W*.149,.048,GOLD,LENS,CLOSE)
	for k in 4:
		var at:=base+S*(k-1.5)*2.484
		_pendant(at+UP*4.628,CAFE_Y+3.237)
		if k>=2:_chair(at+W*1.317,E)
	for k in 19:
		var q:=base+UP*1.13+S*(2.432+k%7*.314)+E*(k/7-1)*.228
		_drum(q,.074,.103,.246,10,WARM_PLASTER if k%2 else PINE,CAST,0.,CLOSE)
		_rod(q+UP*.246,q+UP*.267,.116,LEAD,METAL,CLOSE)
	var ledge:=Vector3(32.753,CAFE_Y,337.72)
	_box(ledge+UP*1.205,Vector3(.44,2.41,12.08),WALNUT,TIMBER,S,STREET)
	_block(ledge+UP*1.211,Vector3(.44,2.43,12.08))
	for k in 3:
		var q:=ledge+UP*(.435+k*.724)+W*.138
		_box(q,Vector3(.538,.086,11.837),TEAK,TIMBER,S,STREET)
		_box(q+UP*.049+W*.267,Vector3(.052,.043,11.86),GOLD,LENS,S,STREET)
		for i in 22:
			var jar:=q+S*(i-10.5)*.523+W*.184+UP*.052
			_rod(jar,jar+UP*.413,.143,Color("865533") if i%2 else PINE,METAL,CLOSE)
			_rod(jar+UP*.389,jar+UP*.421,.155,BRASS,COPPER,CLOSE)
			_rod(jar+UP*.146,jar+UP*.287,.151,WARM_PLASTER,CAST,CLOSE)
	var head:=ledge+UP*3.24
	_box(head,Vector3(.391,1.495,8.956),PINE,METAL,S,STREET)
	_paper(head+W*.216,W,5.757,1.12,14,WHITE,0)
	_coffee_cup()

func _book_front()->void:
	var eaves:=Vector3(11.368,57.453,341.)
	_box(eaves,Vector3(.375,1.39,21.345),PINE,METAL,S,BLOCK)
	_box(eaves+UP*.684,Vector3(.454,.084,21.427),GOLD,TRIM,S,BLOCK)
	_box(eaves-UP*.694,Vector3(.488,.117,21.498),BRASS,COPPER,S,BLOCK)
	_paper(eaves+W*.234,W,5.526,1.201,8,WHITE,0,0.,BLOCK)
	for side:float in [-1.,1.]:
		var z:=S*side
		var loc:=Vector3(15.133,57.46,341.)+z*10.494
		_box(loc,Vector3(7.918,1.409,.322),PINE,METAL,S,BLOCK)
		_paper(loc+z*.197,z,5.368,1.15,8,WHITE,0,0.,BLOCK)
		_paper(eaves+W*.231+z*7.22,W,4.31,.996,18 if side<0. else 19,GOLD,0,0.,STREET)
		for d:float in [4.291,10.244]:
			var pillar:=Vector3(11.58,BOOK_Y,341.)+z*d
			_rod(pillar,pillar+UP*4.977,.183,LEAD,METAL,BLOCK)
			_rod(pillar,pillar+UP*.443,.246,BRASS,COPPER,BLOCK)
			_rod(pillar+UP*3.605,pillar+UP*3.906,.219,BRASS,COPPER,BLOCK)
			_bollard(pillar,.221,4.93)
		var sign_at:=Vector3(17.961,BOOK_Y+1.446,341.)+z*3.373
		_box(sign_at,Vector3(.146,2.772,1.623),BRASS,METAL,S,STREET)
		_paper(sign_at+W*.088,W,1.496,2.469,0 if side<0. else 1,Color.WHITE,2,0.,STREET)
		_block(sign_at,Vector3(.211,2.84,1.652))
	# Glazed street wall and glazed terrace wall, with a broad open doorway.
	for y:float in [BOOK_Y,CAFE_Y]:
		var level_height:=4.755 if y<54. else 4.936
		for side:float in [-1.,1.]:
			var first:=Vector3(19.,y,341.+side*2.312)
			var last:=Vector3(19.,y,341.+side*10.484)
			var dh:=UP*level_height
			_sheet(GLASS,STREET).quad(first,first+dh,last+dh,last,Color.WHITE,Vector2.ZERO,Vector2.ONE,Vector2.ZERO)
			_block((first+last+dh)*.5,Vector3(.139,level_height,first.distance_to(last)))
			for k in 6:
				var post:=first.lerp(last,k*.2)
				_box(post+dh*.5,Vector3(.154,level_height,.088),BRASS,COPPER,S,STREET)
			_box((first+last)*.5+UP*3.126,Vector3(.136,.158,first.distance_to(last)),TEAK,TIMBER,S,STREET)
		_box(Vector3(19.,y+3.769,341.),Vector3(.406,1.18,5.16),PINE,METAL,S,STREET)
		_paper(Vector3(18.781,y+3.769,341.),W,4.233,.981,8 if y<54. else 13,WHITE,0)
	# Exterior glow, timber rafters and two ground-floor window displays.
	for k in 8:
		var u:=Vector3(15.271,57.716,332.325+k*2.471)
		_box(u,Vector3(7.477,.349,.224),TEAK,TIMBER,S,STREET)
		_rod(u-UP*.246,u-UP*.169,.206,WHITE,LENS,STREET)
	for side:float in [-1.,1.]:
		var p:=Vector3(15.961,53.,341.+side*7.098)
		_bench(p,W,3.14)
		_planter(p+W*3.18,W,2.08,8,true)
	_rail(Vector3(11.439,CAFE_Y,330.617),Vector3(11.439,CAFE_Y,351.383),1.12,BRASS)
	for z:float in [330.617,351.383]:
		_rail(Vector3(11.439,CAFE_Y,z),Vector3(19.,CAFE_Y,z),1.12,BRASS)

func _bookroom()->void:
	_set_zone("半山书局")
	var old_seed:=rng.state
	rng.seed=42004
	_book_front()
	_book_stairs()
	# Rear lining, party walls, upper soffit and recessed strip lighting.
	_box(Vector3(26.05,53.009,341.),Vector3(14.093,.029,20.98),Color("a38161"),TIMBER,S,BLOCK)
	_box(Vector3(33.056,58.062,341.),Vector3(.193,10.125,21.023),WARM_PLASTER,STONE,S,BLOCK)
	_box(Vector3(26.05,63.111,341.),Vector3(14.235,.157,21.),Color("865539"),TIMBER,S,BLOCK)
	for z:float in [NORTH_JAMB,SOUTH_JAMB]:
		_box(Vector3(26.05,58.061,z),Vector3(14.231,10.137,.137),WARM_PLASTER,STONE,S,BLOCK)
	for y:float in [57.717,62.871]:
		for i in 7:
			var u:=Vector3(25.966,y,331.678+i*3.091)
			_box(u,Vector3(13.93,.327,.283),TEAK,TIMBER,S,STREET)
			_box(u-UP*.175,Vector3(13.67,.034,.097),GOLD,TRIM,S,STREET)
	_bookstand()
	_book_shelf(Vector3(32.71,53.,339.36),W,16.498,2.944)
	_book_shelf(Vector3(26.46,53.,330.798),S,11.961,2.852)
	_book_shelf(Vector3(24.14,CAFE_Y,330.791),S,8.146,2.64)
	for i in 4:
		var q:=Vector3(32.722,56.804,BOOK_Z[i])
		_box(q,Vector3(.117,1.293,.96),BRASS,COPPER,S,STREET)
		_paper(q+W*.074,W,.84,1.216,i,Color.WHITE,2)
	_coffee_bar()
	for z:float in [335.727,341.114,346.172]:
		_tea_table(Vector3(15.05,CAFE_Y,z),S)
		_tea_table(Vector3(23.52,CAFE_Y,z),S)
		_pendant(Vector3(23.52,62.812,z),CAFE_Y+2.664)
	_fill(Vector3(23.,55.913,339.33),Color("ffce97"),11.041,3.168)
	_fill(Vector3(29.4,55.93,344.95),Color("ffd394"),8.061,2.421)
	_fill(Vector3(27.582,61.41,337.18),Color("ffd396"),10.825,3.226)
	_fill(Vector3(15.66,56.07,341.),Color("ffd397"),9.811,2.931)
	rng.state=old_seed
