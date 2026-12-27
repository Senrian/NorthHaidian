extends "res://scripts/skyline_street.gd"
## A compressed interpretation of 十八梯. Five continuous contour streets
## are joined by three independent walking routes. Every central flight is
## visible from the preceding landing, including the four turns in the rock.

const WEST_EDGE:=-827.
const EAST_EDGE:=-546.
const HEIGHT:=11.5
const RISE:=HEIGHT/68.
const WIDTH:=4.4
const CORNER:=3.65
const PITCH:=17.5
const FRONT:=11.7
const TREAD:=.31
const REST:=2.91
const X_ENTRY:=[[-809.,-734.,-617.],[-770.,-695.5,-579.],[-804.,-663.8,-621.],[-764.,-706.,-578.]]
const RIVER := Color("7f8582")
const SHALE := Color("707a7c")
const CHALK := Color("ddd1b9")
const GREY := Color("68685e")
const PINE := Color("794131")
const CEDAR := Color("4c2a21")
const LACQUER := Color("9c2921")
const VERDIGRIS := Color("305553")
const TILE := Color("4b5961")
const PERSIMMON := Color("fa3315")
const MOON := Color("ffbb53")
const REEDS := Color("e0af71")
const COAL := Color("272528")
const FASCIAS:=["472921","96281c","283d3d","372f22","74281e","2b4a45","263136","562b20"]
const BUSINESS:=[0,1,2,3,7,2,0,1,6,0,5,4,6,4,3,2,0,5,1,4,6,0,2,1]
const START:=Vector3(-734.,53.,470.8)
const FINISH:=Vector3(-685.67,7.,535.)
const WELL:=Vector3(-637.,30.,495.84)
var festival:=false
var _house_number:=0
var _chain:=[[],[],[]]

func construct(root:Node3D,w:Node)->void:
	_begin(root,w)
	rng.seed=19480618
	_materials[SURFACE].shader=preload("res://shaders/skyline_steps.gdshader")
	_materials[SURFACE].resource_name="十八梯 · 木石瓦"
	_materials[FACADE].shader=preload("res://shaders/skyline_lattice.gdshader")
	_materials[FACADE].resource_name="十八梯 · 木格窗"
	_materials[PAPER].resource_name="十八梯 · 旧店招"
	_tex(SURFACE,"rock","assets/surface/concrete_wall_004_Diffuse.jpg")
	_tex(SURFACE,"wood","assets/surface/life_dark_wood_Diffuse.jpg")
	_tex(SURFACE,"brick","assets/farm_dark_brick_wall_Diffuse.jpg")
	_tex(SURFACE,"red_brick","assets/surface/red_brick_03_Diffuse.jpg")
	_tex(SURFACE,"lime","assets/surface/white_plaster_02_Diffuse.jpg")
	_tex(SURFACE,"paving","assets/farm_slate_floor_03_Diffuse.jpg")
	_tex(PAPER,"sheet","art/skyline/shibati.png")
	_tex(PRINT,"sheet","art/skyline/shibati_prints.jpg")
	_tex(SHOP,"shop_wall","art/skyline/shibati_market.jpg")
	for i in 5:
		_set_zone("十八梯"+str(i))
		var y:=53.-HEIGHT*i
		var z0:=470.8+PITCH*i
		_lane(i,y,z0)
		if i==4:break
		var left:=WEST_EDGE
		for j in 3:
			var x0:float=X_ENTRY[i][j]
			var w0:=WIDTH if j==1 else 3.6
			var s:float=([1.,1.,-1.,1.][i] if j==1 else (1. if i%2==0 else -1.))
			var n:=3 if i%2==0 else 2
			var x1:=x0+s*(w0+TREAD*42+(n-1)*REST)
			var l:=minf(x0,x1)-w0*.5
			var r:=maxf(x0,x1)+w0*.5
			if i==1 and j==2:
				_row(left,-649.,y,z0,i)
				_well_yard(-649.,-625.,y,z0)
				_row(-625.,l,y,z0,i)
			else:_row(left,l,y,z0,i)
			_run(i,j,Vector3(x0,y,z0),x1,w0,s,n)
			left=r
		_row(left,EAST_EDGE,y,z0,i)
	_set_zone("十八梯巷口")
	_gate(START,N,24,true)
	_gate(FINISH,S,24,false)
	_open_square()
	_approach()
	_finish()

func _board(p:Vector3,z:Vector3,w:float,h:float,id:int,c:Color=WHITE,style:int=0,lod:int=STREET)->void:
	var rect:Rect2
	if id<36:rect=Rect2((id%4)*512,floorf(id/4.)*128,512,128)
	elif id<52:rect=Rect2((id-36)*128,1152,128,512)
	else:rect=Rect2((id-52)*512,1664,512,384)
	rect=rect.grow(-2.)
	var a:=_r(z)*w*.5
	var b:=UP*h*.5
	var u:=Vector2(rect.position.x,rect.end.y)/2048.
	var v:=Vector2(rect.end.x,rect.position.y)/2048.
	_sheet(PAPER,lod).quad(p-a-b,p-a+b,p+a+b,p+a-b,_ink(c,style),u,v,Vector2.ZERO,true)

func _tablet(p:Vector3,z:Vector3,w:float,id:int,tint:Color=CEDAR,ink:Color=GOLD,lod:int=STREET)->void:
	var h:=w*.25
	_box(p,Vector3(w+.112,h+.112,.169),BRASS,METAL,z,lod)
	_box(p+z*.067,Vector3(w+.038,h+.038,.12),tint,TIMBER,z,lod)
	_board(p+z*.142,z,w,h,id,ink,0,lod)

func _flag(p:Vector3,z:Vector3,id:int,tint:Color,scale:float=1.)->void:
	var t:=_r(z)
	var q:=p+z*.673*scale
	_box(p+z*.458*scale+UP*1.242*scale,Vector3(.11,.14,1.45)*scale,CEDAR,TIMBER,z,STREET)
	_box(q,Vector3(.174,2.1,.57)*scale,tint,TIMBER,z,BLOCK)
	for u:float in [-1.,1.]:
		_box(q+UP*u*1.06*scale,Vector3(.236,.07,.646)*scale,BRASS,METAL,z,STREET)
		_board(q+t*u*.095*scale,t*u,.54*scale,2.04*scale,id,WHITE,0,STREET)
		_rod(q+z*u*.144*scale+UP*1.084*scale,q+z*u*.144*scale+UP*1.201*scale,.018,BRASS,METAL,CLOSE)
	_box(q+z*.297*scale,Vector3(.065,2.09,.035)*scale,MOON,TRIM,z,STREET)

func _lantern(pin:Vector3,d:float=.5,drop:float=.68,tint:Color=PERSIMMON,deluxe:bool=false)->void:
	var p:=pin-UP*drop
	var h:=d*1.091
	_beam(pin,p+UP*h*.43,.022,LEAD,METAL,STREET)
	_ball(p,Vector3(d,h,d),tint,RED,BLOCK)
	for i:float in [-1.,1.]:
		_box(p+UP*h*.487*i,Vector3(.336,.242,.336)*d,Color("712418"),TIMBER,S,STREET)
		if deluxe:_rod(p+UP*h*.41*i,p+UP*h*.451*i,d*.274,REEDS,COPPER,STREET)
	_beam(p-UP*h*.52,p-UP*h*.96,d*.061,MOON,TRIM,STREET)
	if deluxe:
		_drum(p-UP*h*1.053,d*.089,d*.056,d*.313,7,LACQUER,TIMBER,.0,CLOSE)

func _swag(a:Vector3,b:Vector3,count:int,red:bool=true)->void:
	var last:=a
	for i in range(1,count+2):
		var t:=float(i)/(count+1)
		var p:=a.lerp(b,t)-UP*sin(t*PI)*minf(.96,b.distance_to(a)*.079)
		_beam(last,p,.022,LEAD,METAL,STREET)
		if i<=count:
			if red:_lantern(p,.304 if i%2 else .409,.36 if i%2 else .61)
			else:_box(p,Vector3.ONE*.092,MOON,BULB,S,STREET)
		last=p

# Horizontal streets, protected at the ends. Under the slabs the city supplies
# an unbroken lower level, and a cliff wall behind the top street.
func _lane(i:int,y:float,z0:float)->void:
	var w:=EAST_EDGE-WEST_EDGE
	var p:=Vector3((WEST_EDGE+EAST_EDGE)*.5,y,z0-2.9)
	if i<4:
		_landing(p,w,5.8,7.)
		for x:float in [WEST_EDGE+.09,EAST_EDGE-.09]:
			_guard(Vector3(x,y,z0-5.78),Vector3(x,y,z0-.02),1.13)
	else:
		_box(p-UP*.027,Vector3(w,.101,5.8),SHALE,SLATE,S,BLOCK)
	for side:float in [-1.,1.]:
		_box(p+S*side*1.968+UP*.021,Vector3(w,.014,.163),RIVER,STONE,S,BLOCK)
		_box(p+S*side*2.117+UP*.023,Vector3(w,.016,.048),BRASS,COPPER,S,STREET)
	for k in 13:
		var x:=WEST_EDGE+9.+k*21.761
		var u:=Vector3(x,y,z0-2.9)
		if i==0 and absf(x-START.x)<17.:continue
		if i==4 and absf(x-FINISH.x)<5.:continue
		if i==0 or i==4:
			var z:=S if i==4 else N
			var foot:=u+z*1.915
			if k%3==0:
				_bench(foot,-z)
				_bin(foot+E*2.02,-z)
			elif k%3==1:
				_courtyard_tree(foot,7.43+rng.randf_range(.0,2.6),5 if k%2 else 1,.78)
			else:_streetlight(foot,-z)
		elif k%2==1:
			if i==2 and absf(x-WELL.x)<13.:continue
			_swag(u+N*3.156+UP*5.,u+S*3.154+UP*5.,6,(i+k)%3!=0)

func _landing(top:Vector3,w:float,d:float,base:float)->void:
	var h:=top.y-base
	if h<.009:return
	var at:=top-UP*h*.5
	var size:=Vector3(w,h,d)
	_box(at,size,GREY,IVORY,S,FAR)
	_box(top-UP*.073,Vector3(w,.181,d),Color("99948b"),SLATE,S,BLOCK)
	_block(at,size,S,false)

func _filler(a:Vector3,b:Vector3,w:float,bottom:float)->void:
	# Build the skirting below each stair flight without projecting through
	# the sloped collision. The top of the flight comes from _stair().
	var h:=minf(a.y,b.y)-bottom
	if h<.004:return
	var dir:=Vector3(b.x-a.x,0.,b.z-a.z)
	var mid:=a.lerp(b,.5)
	mid.y=bottom+h*.5
	_box(mid,Vector3(w,h,dir.length()),SHALE,IVORY,dir.normalized(),FAR)

func _guard(a:Vector3,b:Vector3,h:float=1.043)->void:
	var v:=Vector3(b.x-a.x,0.,b.z-a.z)
	if v.length()<.04:return
	var z:=v.normalized().cross(UP)
	var count:=ceili(v.length()/1.763)
	_carved_guard(a,b,h)
	for i in count+1:
		var p:=a.lerp(b,float(i)/count)
		_box(p+UP*(h*.5-.013),Vector3(.134,h+.14,.134),CEDAR,TIMBER,S,BLOCK)
		_box(p+UP*(h+.079),Vector3(.179,.103,.179),BRASS,COPPER,S,STREET)
	for y:float in [.15,.39,.794,1.]:
		_beam(a+UP*y*h,b+UP*y*h,.107 if y==1. else .06,PINE,TIMBER,BLOCK)
	_beam(a+UP*(h-.087),b+UP*(h-.087),.036,MOON,TRIM,STREET)
	_block(a.lerp(b,.5)+UP*(h*.5-.068),Vector3(v.length()+.07,h+absf(a.y-b.y)+.32,.11),z)

func _flight(top:Vector3,dir:Vector3,w:float,steps:int,run:float,bottom:float)->Vector3:
	var end:=top+dir*run-UP*(RISE*steps)
	_filler(top,end,w,bottom)
	_stair(end,dir,w,steps,run/steps,RISE,Color("847f75"))
	for k in steps:
		var nose:=end-dir*(k*run/steps+.069)+UP*((k+1)*RISE+.002)
		_box(nose,Vector3(w-.133,.011,.041),Color("63544a"),METAL,dir,STREET)
		_box(nose-dir*.062,Vector3(w-.133,.009,.016),Color("504c43"),METAL,dir,CLOSE)
	for side:float in [-1.,1.]:
		var delta:=_r(dir)*side*(w*.5-.104)
		_guard(top+delta,end+delta)
	return end


func _run(i:int,j:int,top:Vector3,x1:float,w:float,sg:float,n:int)->void:
	var main:=j==1
	var dir:=E*sg
	var h:=top.y-HEIGHT
	var route:Array=_chain[j]
	var foot:=Vector3(x1,h,top.z+FRONT)
	route.append(top+N*2.9)
	var first:=_flight(top,S,w,13,CORNER,h)+S*(WIDTH*.5)
	_landing(first,w,WIDTH,h)
	route.append(first)
	_elbow(first-dir*(w*.5-.063),dir,i*2+j,false,main)
	_guard(first-dir*(w*.5-.084)-S*2.09,first-dir*(w*.5-.084)+S*2.09)
	_guard(first-dir*w*.5+S*2.102,first+dir*w*.5+S*2.102)
	var at:=first+dir*w*.5
	@warning_ignore("integer_division")
	var steps:int=42/n
	for k in n:
		var last:=at
		at=_flight(at,dir,WIDTH,steps,TREAD*steps,h)
		var lip:=at.lerp(last,.5)
		var ceiling:=lip+UP*4.232
		if main or (i+j+k)%2==0:
			_swag(ceiling+N*2.38,ceiling+S*2.243,4 if main else 3,true)
			var pole:=ceiling.y-h-3.109
			_box(ceiling+S*2.252-UP*(pole*.5),Vector3(.134,pole,.151),CEDAR,TIMBER,S,BLOCK)
			_box(ceiling+S*2.252,Vector3(.231,.213,.231),BRASS,COPPER,S,STREET)
		if main and k==0:_fill(lip+UP*2.58,Color("ff9943"),7.07,1.67)
		if k<n-1:
			var flat:=at+dir*REST*.5
			_landing(flat,REST,WIDTH,h)
			for side:float in [-1.,1.]:
				var offset:=S*2.098*side
				_guard(at+offset,at+offset+dir*REST)
			at+=dir*REST
	var last_turn:=at+dir*w*.5
	_landing(last_turn,w,WIDTH,h)
	route.append(last_turn)
	_elbow(last_turn+dir*(w*.5-.067),-dir,i*2+j,true,main)
	_guard(last_turn-dir*w*.5+N*2.092,last_turn+dir*w*.5+N*2.092)
	_guard(last_turn+dir*(w*.5-.104)+N*2.1,last_turn+dir*(w*.5-.104)+S*2.1)
	_flight(last_turn+S*(WIDTH*.5),S,w,13,CORNER,h)
	route.append(foot+S*2.9)
	if main:
		# Each bend gives a new sightline to the river. Narrow bronze markers
		# in the paving point to the next ascent and descent.
		if i<3:
			var goal:=Vector3(X_ENTRY[i+1][1],h,foot.z+2.9)
			_markers(foot+S*2.9,goal)
		_fill(foot+S*.4+UP*2.41,Color("ffb760"),6.66,1.55)
		_fill(top+UP*2.725,Color("ffb154"),8.8,2.06)
	_retaining_shops(top,foot,w,dir,main,i,j)
	if not main:
		_waypost(top+N*.268+E*(w*.5+.45),N,30+(i+j)%4)
		_waypost(foot+S*.268+E*(w*.5+.45),S,30+(i+j)%4)
	elif i>0:
		_waypost(top+N*.308+dir*(w*.5+.57),N,35)
	if main and i<3:_waypost(foot+S*.306-dir*(w*.5+.57),S,34)

func _markers(a:Vector3,b:Vector3)->void:
	var d:=(b-a).normalized()
	var span:=a.distance_to(b)
	var centre:=a.lerp(b,.5)+UP*.031
	var tangent:=_r(d)
	_box(centre,Vector3(.06,.014,span),BRASS,COPPER,d,STREET)
	var n:=maxi(1,floori(span/2.76))
	for i in n:
		var mid:=a.lerp(b,(i+.5)/n)+UP*.038
		for sign0:float in [-1.,1.]:
			_beam(mid-d*.12+tangent*.2*sign0,mid+d*.07,.033,MOON,TRIM,STREET)

func _waypost(p:Vector3,z:Vector3,id:int)->void:
	_box(p+UP*1.39,Vector3(.15,2.78,.166),CEDAR,TIMBER,z,STREET)
	_box(p+UP*.18,Vector3(.306,.36,.308),GREY,STONE,z,STREET)
	_block(p+UP*1.51,Vector3(.289,3.02,.327),z)
	_tablet(p+UP*2.641+z*.13,z,1.61,id,VERDIGRIS)
	_box(p+UP*2.973+z*.112,Vector3(1.849,.131,.447),LEAD,METAL,z,STREET)
	_box(p+UP*2.902+z*.32,Vector3(1.663,.033,.061),GOLD,TRIM,z,STREET)

func _retaining_shops(top:Vector3,foot:Vector3,w:float,dir:Vector3,main:bool,i:int,j:int)->void:
	var span:=absf(top.x-foot.x)
	var upper:=top+dir*(w+span)*.5
	var lower:=foot-dir*(w+span)*.5
	var col:=Color("6c6259") if (i+j)%2==0 else Color("847b69")
	var upper_h:=rng.randf_range(3.92,4.83)
	var base:=upper+S*CORNER*.5
	var mid:=base+UP*((upper_h-HEIGHT)*.5)
	var high_size:=Vector3(span,HEIGHT+upper_h,CORNER)
	_box(mid,high_size,col,IVORY,S,FAR)
	_block(mid,high_size)
	_box(base+UP*(upper_h-.183),Vector3(span,.282,CORNER+.503),CEDAR,TIMBER,S,BLOCK)
	_roof(base+UP*upper_h,span+.35,CORNER+1.413,1.26,false)
	for k in 2:
		var kx:=(k-.5)*span*.5
		var id:=(i*7+j*3+k*11+7)%24
		_shop(upper+E*kx,N,span*.5-.114,id,false)
	var wall_mid:=upper+S*CORNER
	# The reverse side appears next to the lateral stair. Stagger plaster
	# panels and hanging signs so the lit edge of each landing is visible.
	var bays:=6
	var size:=span/bays
	for k in bays:
		var up:=1.-(k+.5)/bays
		var cut:=HEIGHT-.64-(RISE*(13.+42.*(1.-up)))
		var line:=wall_mid-dir*(span*.5-size*(k+.5))
		var panel:=line-UP*(HEIGHT-cut)+UP*1.513+S*.048
		var plaque:=24 if main and k==0 else (30+(i+j)%4)
		_box(line-UP*3.7-dir*size*.5,Vector3(.128,14.8,.213),PINE,TIMBER,S,BLOCK)
		if k in [1,4]:
			_box(panel,Vector3(2.32,1.809,.063),BRASS,METAL,S,STREET)
			_board(panel+S*.041,S,2.22,1.671,53+(i+k+j)%3,Color.WHITE,1)
		elif k%2==0:
			_tablet(panel+UP*.92,S,size*.804,plaque,CEDAR,GOLD,STREET)
			_wall(panel+S*.054-UP*.192,S,size*.742,1.246,PINE,(k+i)%2,Vector2(size*.742,1.246),BLOCK)
		else:
			_plate(panel,S,size*.85,2.18,Color("b6ac8f"),CAST)
			_wall(panel+S*.054,S,size*.704,1.781,CEDAR,0,Vector2(size*.704,1.781),BLOCK)
		if k%2==1 or main:_lantern(line-dir*size*.49+UP*3.28+S*.449,.463,.89+1.718*(1.-up))
		if k in [1,3,5]:
			var win:=line+UP*2.04+S*.05
			_wall(win,S,size*.76,1.73,PINE,k%3,Vector2(size*.76,1.73),BLOCK)
		if k in [2,5]:_flag(line-dir*size*.432+UP*.623,S,36 if main and k==2 else 37+(i+k+j)%15,LACQUER,.86)
	# The lower front sits beneath the overlook. Tile awnings extend towards
	# the horizontal street but leave a clear turn down the last flight.
	var size_lo:=Vector3(span,3.12,CORNER)
	var at:=lower+N*CORNER*.5+UP*1.56
	_box(at,size_lo,col,IVORY,S,FAR)
	_block(at,size_lo)
	_box(at+UP*1.59,Vector3(span+.04,.163,CORNER+.17),TILE,METAL,S,BLOCK)
	for k in 2:
		var id:=(i*3+j*6+k*9)%24
		var shop:=lower+E*(k-.5)*span*.5
		_shop(shop,S,span*.5-.074,id,true)
	# A low roof garden between the stairs and lower street. Wooden frames
	# rise from the wall, while fern beds interrupt its long stone coping.
	var shelf:=lower-dir*(span*.5-1.7)+UP*3.27+N*1.38
	for k in 3:
		var x:=shelf+dir*k*2.272
		_box(x,Vector3(2.14,.25,.81),PINE,TIMBER,S,STREET)
		_tree(x+UP*.063,rng.randf_range(.94,1.37),8)
	var raised:=lower-dir*(span*.5-2.51)+UP*3.27+N*1.61
	_tree(raised,5.18,5 if main else 3)
	if main:
		var hanging:=lower-dir*(span*.5-1.54)+S*.179+UP*4.297
		_box(hanging-UP*1.3,Vector3(.122,3.7,.149),CEDAR,TIMBER)
		_board(hanging+S*.11,S,1.434,1.077,52,Color.WHITE,1)
		_box(hanging,Vector3(1.511,1.148,.121),LEAD,METAL)


# Raised corners, curved eaves and a ridge shorter than the eaves. UVs stay
# in metres to keep the tile pitch continuous across all four surfaces.
func _roof(p:Vector3,w:float,d:float,h:float,hip:bool=true)->void:
	var ridge:=w*.5-(minf(w*.185,d*.243) if hip else .072)
	var dye:=TILE.lightened(rng.randf_range(-.057,.087))
	var ink:=_ink(dye,LEAF)
	var mesh:=_sheet(SURFACE,FAR)
	var warp:=clampf(d*.073,.19,.693) if hip else .134
	for side:float in [-1.,1.]:
		var face:=S*side
		var row:=PackedVector3Array()
		var z_prev:=.0
		for j in 4:
			var t:=float(j)/3.
			var depth:=d*.5*(1.-t)
			var y:=h*(.39*t+.61*t*t)
			var next:=PackedVector3Array()
			var width:=lerpf(w*.5,ridge,t)
			var z_now:=sqrt((d*.5-depth)*(d*.5-depth)+y*y)
			for ratio:float in [-1.,-.79,.0,.79,1.]:
				var lift:=pow(absf(ratio),7.)*warp*(.94-.281*t)
				var pt:=p+E*ratio*width+face*depth+UP*(y+lift)
				next.push_back(pt)
			for k in 4:
				var a:=next[k]
				var b:=next[k+1]
				if j>0:
					mesh.quad(row[k],a,b,row[k+1],ink,Vector2(row[k].x,z_prev),Vector2(b.x,z_now),Vector2.ZERO)
				if j==0:
					_beam(a-UP*.096,b-UP*.096,.207,CEDAR,TIMBER,FAR)
					_tile_drain(a,b,face)
					_beam(a-UP*.109+face*.116,b-UP*.109+face*.116,.047,MOON,TRIM,BLOCK)
				if j==3 and side>0:
					_beam(a+UP*.078,b+UP*.078,.27,dye,METAL,FAR)
					_beam(a+UP*.203,b+UP*.203,.076,REEDS,SILL,BLOCK)
			if j>0:
				for k in [0,4]:
					var a:=row[k]
					var b:=next[k]
					var e:=E*(-1. if k==0 else 1.)
					_beam(a,b,.183,dye,METAL,FAR)
					_beam(a+UP*.078,b+UP*.078,.057,MOON,SILL,BLOCK)
					if hip:
						var tip:=p+e*w*.5+UP*(warp*.93)
						mesh.tri(a,b,tip,ink)
					else:
						var v0:=p+e*ridge-UP*.32
						mesh.tri(a,b,v0,_ink(CEDAR,TIMBER))
					if j==1 and hip:
						var horn:=a+e*.382+face*.34+UP*.31
						_beam(a,horn,.167,dye,METAL,FAR)
						_beam(horn,horn+UP*.172+e*.044,.101,REEDS,COPPER,BLOCK)
			row=next
			z_prev=z_now
	# Seal the lower drum at each end, even where roofs have different pitches.
	for dir:Vector3 in [E,W]:
		var at:=p+dir*(w*.5-.146)
		_box(at-UP*.055,Vector3(.148,warp*.87+.164,d-.19),PINE,TIMBER,S,BLOCK)
		_box(at+UP*warp*.234,Vector3(.207,.16,d+.083),CEDAR,TIMBER,S,BLOCK)
	# Timber soffit. It prevents sky leaks when viewed from a narrow alley.
	_box(p-UP*.212,Vector3(w-.201,.16,d-.142),PINE,TIMBER,S,FAR)

func _row(left:float,right:float,y:float,z:float,tier:int)->void:
	var span:=right-left
	if span<.2:return
	var count:=maxi(1,roundi(span/13.2))
	var start:=left
	for j in count:
		_house_number+=1
		var end:=left+(j+1)*span/count+rng.randf_range(-1.42,1.42)
		if j==count-1:end=right
		var width:=end-start
		var middle:=(start+end)*.5
		var terrace:=(_house_number+4*tier)%5==3
		if absf(middle+745.)<8. and tier==0:terrace=false
		_house(Vector3(middle,y,z),width,tier,terrace)
		start=end

func _house(top:Vector3,w:float,tier:int,open:bool)->void:
	var lower:=top+S*FRONT-UP*HEIGHT
	var number:=_house_number
	var pale:=number%4==0
	var red:=number%7 in [1,2]
	var inset:=rng.randf_range(.09,1.096)
	var tint:=Color("9f7465") if red else (CHALK if pale else Color("80796e"))
	var facing:=GILT if red else (CAST if pale else IVORY)
	var wood:=CEDAR if number%3 else PINE
	var body:=top+S*(FRONT-inset)*.5-UP*HEIGHT*.5
	var body_size:=Vector3(w,HEIGHT,FRONT-inset)
	_box(body,body_size,tint,facing,S,FAR)
	_block(body,body_size,S,false)
	var face:=lower+N*inset
	var floors:=2
	var shop_id:=(number*7+tier*3)%24
	_shop(face,S,w-.14,shop_id,false)
	var overhang:=rng.randf_range(.193,.711)
	var apron:=face+S*overhang+UP*3.71
	var size:=Vector3(w-.28,7.51,overhang+.059)
	_box(apron+UP*3.841+N*(overhang*.5-.016),size,tint,facing,S,FAR)
	for k in floors:
		var po:=apron+UP*(k*3.858)
		_storey(po,S,w-.294,3.816,wood,(number+k)%3,(k+number)%3==1)
	var beams:=maxi(3,roundi(w/3.48))
	for k in beams+1:
		var pilaster:=face+E*(k-beams*.5)*((w-.401)/beams)
		_beam(pilaster+UP*2.2,pilaster+UP*3.803+S*(overhang+.416),.17,wood,TIMBER,BLOCK)
		_box(pilaster+UP*3.711+S*.54,Vector3(.22,.214,1.21),wood,TIMBER,S,BLOCK)
	_box(apron+UP*7.683,Vector3(w+.015,.219,.603),wood,TIMBER,S,FAR)
	_box(apron+UP*7.619+S*.328,Vector3(w-.18,.052,.051),MOON,TRIM,S,BLOCK)
	if open:
		_deck(top,w,inset,number)
		return
	var recede:=rng.randf_range(.11,1.237)
	var depth:=FRONT-recede-inset+.152
	var lofts:=1 if number%4==2 else 0
	if number%13==7:lofts=2
	var h0:=rng.randf_range(4.083,4.799)
	var upper_h:=h0+3.31*lofts
	var mid:=top+S*(recede+depth*.5)+UP*(upper_h*.5-.056)
	var upstairs_size:=Vector3(w-.068,upper_h+.112,depth)
	_box(mid,upstairs_size,CHALK if not red else tint,CAST if not red else GILT,S,FAR)
	_block(mid,upstairs_size)
	var north:=top+S*recede
	var south:=north+S*depth
	_shop(north,N,w-.119,(number*7+tier*5+9)%24,false)
	_storey(south,S,w-.126,h0,wood,number%3,number%3==0)
	for k in lofts:
		var offset:=UP*(h0+3.31*k)
		_storey(north+offset,N,w-.126,3.31,wood,(number+k)%3,number%2==1)
		_storey(south+offset,S,w-.126,3.31,wood,(number+k+1)%3,true)
	var crown:=mid+UP*(upper_h*.5+.08)
	_roof(crown,w+.347,depth+2.207,rng.randf_range(1.78,2.71),number%3==0)
	if number%3!=1:
		var x:=w*(.292 if number%2 else -.26)
		_flag(face+E*x+UP*5.44+S*(overhang+.14),S,37+number%15,LACQUER if number%2 else VERDIGRIS,1.369)
	if number%4==0:
		# Chimneys break up the roof silhouettes.
		var p:=crown+E*w*.29+S*1.61
		_box(p+UP*1.77,Vector3(.526,3.627,.587),SHALE,IVORY,S,FAR)
		_box(p+UP*3.58,Vector3(.819,.19,.803),TILE,STONE,S,FAR)

func _storey(p:Vector3,z:Vector3,w:float,h:float,wood:Color,id:int,balcony:bool)->void:
	var t:=_r(z)
	var nw:=maxi(2,roundi(w/3.881))
	var pitch:=w/nw
	for y:float in [.164,h-.264]:
		_box(p+UP*y+z*.082,Vector3(w,.269,.231),wood,TIMBER,z,BLOCK)
	for k in nw+1:
		var q:=p+t*(k-nw*.5)*pitch
		_box(q+UP*h*.5+z*.125,Vector3(.184,h,.201),wood,TIMBER,z,BLOCK)
		if k==nw:break
		var pane_size:=Vector2(pitch-.593,h*.583)
		var mid:=q+t*(pitch*.5)
		var win:=mid+UP*h*.527
		_box(win+z*.054,Vector3(pane_size.x+.075,pane_size.y+.146,.197),PINE,TIMBER,z,BLOCK)
		_wall(win+z*.169,z,pane_size.x,pane_size.y,wood,id,pane_size,FAR)
		if k%2==0:
			_box(win-UP*(pane_size.y*.5+.071)+z*.211,Vector3(pane_size.x+.22,.112,.432),wood,TIMBER,z,BLOCK)
	if not balcony:return
	var deck:=p+z*.63+UP*.153
	_box(deck,Vector3(w,.194,1.318),PINE,TIMBER,z,BLOCK)
	for y:float in [.132,.815,1.01]:
		_box(deck+UP*y+z*.571,Vector3(w,.091,.112),wood,TIMBER,z,BLOCK)
	_box(deck+UP*.068+z*.677,Vector3(w-.15,.042,.036),MOON,TRIM,z,BLOCK)
	for k in 2*nw+1:
		var x:=t*(k-nw)*pitch*.5
		_box(deck+x+UP*.603+z*.569,Vector3(.106,1.154,.117),wood,TIMBER,z,STREET)
		if k%2==0:
			_beam(p+x-UP*.663,p+x+z*1.076+UP*.119,.132,wood,TIMBER,BLOCK)
	if id==2:
		for side:float in [-1.,1.]:
			_lantern(p+t*w*.347*side+UP*(h-.32)+z*.742,.492,.82,MOON)

func _deck(top:Vector3,w:float,inset:float,number:int)->void:
	var left:=top+W*(w*.5-.108)
	var right:=top+E*(w*.5-.108)
	var depth:=FRONT-inset-.144
	var at:=top+S*depth*.5
	_box(at+UP*.006,Vector3(w-.054,.039,depth),RIVER,SLATE,S,BLOCK)
	_guard(left+S*depth,right+S*depth,1.176)
	for a:Vector3 in [left,right]:_guard(a,a+S*depth,1.176)
	_bench(left+E*.942+S*3.244,E)
	_courtyard_tree(left+E*1.497+S*(depth-2.621),8.81,5 if number%2 else 4,1.036)
	var q:=right+W*1.13+S*(depth-2.14)
	_streetlight(q,W)
	_bench(right+W*1.192+S*4.139,W)
	_waypost(left+E*.458+S*.355,N,27 if number%2 else 26)


func _shop(p:Vector3,z:Vector3,w:float,id:int,low:bool)->void:
	var t:=_r(z)
	var h:=3.065 if low else 3.69
	var wood:Color=PINE if id%3==0 else CEDAR
	var color:=Color(FASCIAS[id%FASCIAS.size()])
	var fascia:=h-.546
	_block(p+UP*1.36+z*.151,Vector3(w-.032,2.694,.361),z)
	var panes:=3 if w>10.91 else 2
	var pitch:=(w-.33)/panes
	var shop_h:=h-1.17
	_box(p+UP*(h*.5)+z*.108,Vector3(w-.032,h-.029,.226),wood,TIMBER,z,FAR)
	_box(p+UP*.153+z*.234,Vector3(w-.012,.272,.573),SHALE,STONE,z,STREET)
	_box(p+UP*fascia+z*.223,Vector3(w-.171,.897,.331),color,TIMBER,z,BLOCK)
	_box(p+UP*(fascia-.489)+z*.427,Vector3(w-.193,.076,.057),GOLD,TRIM,z,BLOCK)
	for k in panes:
		var col:=p+t*((k+.5-panes*.5)*pitch)
		var mid:=col+z*.252+UP*(.229+.5*shop_h)
		if id in [6,11,13,14,16,19,20] and k!=panes/2:
			var s:=Vector2(pitch-.188,shop_h-.042)
			_wall(mid,z,s.x,s.y,wood,id%2,s,BLOCK)
		else:
			_window(mid,z,pitch-.183,shop_h-.045,BUSINESS[id],WHITE,BLOCK)
		var edge:=col-t*pitch*.5+UP*h*.5
		_box(edge+z*.313,Vector3(.179,h,.26),wood,TIMBER,z,BLOCK)
		if k==panes-1:
			_box(edge+z*.313+t*pitch,Vector3(.179,h,.26),wood,TIMBER,z,BLOCK)
		if k==panes/2:
			for side:float in [-1.,1.]:
				_box(col+z*.291+UP*1.228+t*side*.081,Vector3(.037,.503,.094),BRASS,METAL,z,STREET)
		elif k==0 and id in [0,1,5,6,7,9,12,13,15,16,18,19,21,22,23]:
			var ad:=col+z*.314+UP*1.34
			_box(ad,Vector3(1.047,.867,.114),CEDAR,TIMBER,z,STREET)
			_board(ad+z*.064,z,.993,.771,53 if BUSINESS[id] in [1,2] else (55 if BUSINESS[id]==0 else 54),Color.WHITE,1)
	_box(p+UP*(h+.041)+z*.492,Vector3(w+.081,.163,1.152),wood,TIMBER,z,BLOCK)
	_box(p+UP*(h-.059)+z*1.036,Vector3(w-.179,.059,.051),GOLD,SILL,z,BLOCK)
	var caption:=minf(w*.523,3.512 if low else 4.204)
	_tablet(p+UP*fascia+z*.441,z,caption,id,color,WHITE if id%3 else GOLD)
	for side:float in [-1.,1.]:
		var post:=p+t*(w*.5-.26)*side
		_box(post+UP*.313+z*.384,Vector3(.345,.615,.438),RIVER,STONE,z,STREET)
		_beam(post+UP*(h-.731)+z*.352,post+UP*(h-.04)+z*.973,.121,wood,TIMBER,STREET)
		var pin:=p+UP*(h-.046)+z*.924+t*side*(w*.5-1.31)
		if id%4!=1:_lantern(pin,.418 if low else .526,.54 if low else .691,MOON if id%5==4 else PERSIMMON,id%7==2)
		if id%6==1:
			var at:=pin-UP*.594
			_box(at,Vector3(.503,1.177,.442),Color("ffd891"),LENS,z,BLOCK)
			_box(at-UP*.606,Vector3(.576,.092,.504),CEDAR,TIMBER,z,STREET)
			_board(at+z*.232,z,.319,1.083,37+id%15,Color("562914"),1)
	var prop:=p+t*w*.283
	if not low and id%4==2:
		_fabric(p+UP*(h-1.159)+z*.203,z,w*.717,color)
	if not low and id%3==0:
		_flag(p+t*(w*.5-.548)+z*.296+UP*(h-.018),z,37+id%15,color,.824)
	if id in [2,5,8,14,17,18,21]:
		_counter(prop+z*.862,z,id)
	elif id in [1,4,9,20]:
		_pot(prop+z*.985,.549+rng.randf_range(.0,.31))
	elif id in [0,6,16] and not low:
		_tea_table(prop+z*1.104,z)
	if id in [3,11,20,22] and not low:
		_stand(p-t*w*.31+z*.864,z,id)

func _fabric(p:Vector3,z:Vector3,w:float,c:Color)->void:
	var t:=_r(z)
	var pole:=p+z*1.31-UP*.358
	var end1:=pole-t*w*.5
	var end2:=pole+t*w*.5
	_solid(end1,p-t*w*.5,p+t*w*.5,end2,c,CAST,BLOCK)
	_box(pole-UP*.087,Vector3(w,.188,.058),c,CAST,z,BLOCK)
	_box(pole-UP*.151+z*.029,Vector3(w,.023,.021),REEDS,SILL,z,STREET)
	for side:float in [-1.,1.]:
		_beam(p+t*side*w*.5,pole+t*side*w*.5,.046,BRASS,METAL,STREET)
		_beam(p+t*side*w*.5-UP*.553,pole+t*side*w*.5,.044,BRASS,METAL,STREET)

func _stand(p:Vector3,z:Vector3,id:int)->void:
	var t:=_r(z)
	for side:float in [-1.,1.]:
		var pos:=p+t*.393*side
		_beam(pos+z*.219,pos+UP*1.395,.067,PINE,TIMBER,STREET)
		_beam(pos-z*.294,pos+UP*1.395,.067,PINE,TIMBER,STREET)
	var q:=p+UP*.828+z*.17
	_box(q,Vector3(.891,.795,.193),CEDAR,TIMBER,z,STREET)
	_board(q+z*.107,z,.788,.597,53+id%3,Color.WHITE,1)
	_block(p+UP*.616,Vector3(.859,1.22,.492),z)

func _counter(p:Vector3,z:Vector3,id:int)->void:
	var t:=_r(z)
	_box(p+UP*.413,Vector3(2.196,.827,.752),PINE,TIMBER,z,STREET)
	_block(p+UP*.529,Vector3(2.217,1.054,.786),z)
	_box(p+UP*.829,Vector3(2.326,.078,.884),REEDS,TIMBER,z,STREET)
	for k in 3:
		var q:=p+t*(k-1)*.729+UP*.874
		var radius:=.24 if k==1 else .266
		var h:=.146 if id%2==0 else .358
		var tint:=REEDS if id%2==0 else Color("663724")
		_drum(q,radius*.82,radius,h,9,tint,TIMBER,0.,STREET)
		_drum(q+UP*h,radius+.026,radius+.026,.043,9,BRASS,METAL,.0,CLOSE)
		if id%2:
			_drum(q+UP*(h+.046),radius,.116,.154,8,tint,TIMBER,0.,STREET)
			_box(q+UP*(h+.192),Vector3(.099,.081,.097),BRASS,METAL,z,CLOSE)
		else:
			for j in 5:
				var at:=q+UP*(h+.037)+_dir(j*TAU/5.)*.124
				var fruit:Color=[PERSIMMON,MOON,Color("8da32a")][k]
				_drum(at,.095,.064,rng.randf_range(.064,.142),6,fruit,CAST,.0,CLOSE)

func _tea_table(p:Vector3,z:Vector3)->void:
	var t:=_r(z)
	_drum(p+.675*UP,.44,.44,.081,12,WOOD,TIMBER,.0,STREET)
	_drum(p,.243,.091,.685,9,CEDAR,TIMBER,.0,STREET)
	_block(p+UP*.396,Vector3(2.056,.795,.826),z)
	for side:float in [-1.,1.]:
		var a:=p+side*t*.827
		_box(a+UP*.414,Vector3(.42,.083,.417),WOOD,TIMBER,z,STREET)
		for v:float in [-1.,1.]:
			_box(a+t*v*.151+UP*.189,Vector3(.067,.394,.331),PINE,TIMBER,z,CLOSE)
		var cup:=p+t*side*.236+UP*.777
		_drum(cup,.041,.082,.092,8,WHITE,CAST,.0,CLOSE)
		_drum(cup+UP*.091,.084,.034,.039,8,PALE,CAST,.0,CLOSE)
		_drum(cup-UP*.023,.102,.102,.026,8,PALE,CAST,.0,CLOSE)
	_drum(p+UP*.772,.081,.116,.177,8,Color("8c3e27"),TIMBER,.0,CLOSE)
	_drum(p+UP*.941,.108,.066,.061,8,Color("8c3e27"),TIMBER,.0,CLOSE)
	_beam(p+UP*.862,p+UP*.996+z*.185,.054,Color("8c3e27"),TIMBER,CLOSE)

func _pot(p:Vector3,h:float)->void:
	_drum(p,.234,.327,h,9,Color("9e6142"),CAST,.0,STREET)
	_drum(p+UP*(h-.071),.349,.349,.098,9,Color("a37953"),CAST,.0,STREET)
	_tree(p+UP*h,h*1.248,8)
	_bollard(p,.283,h*1.441)

func _courtyard_tree(p:Vector3,h:float,kind:int,r:float)->void:
	_drum(p,r*.884,r,.436,10,Color("867467"),IVORY,.0,BLOCK)
	_drum(p+UP*.436,r+.069,r+.069,.124,10,CHALK,STONE,.0,BLOCK)
	_drum(p+UP*.549,r*.851,r*.851,.037,10,CEDAR,SOIL,.0,STREET)
	_bollard(p,r+.034,.61)
	_bollard(p,.227,h*.431)
	_tree(p+UP*.553,h,kind)

func _streetlight(p:Vector3,z:Vector3)->void:
	_box(p+UP*1.816,Vector3(.147,3.63,.147),CEDAR,TIMBER,z,STREET)
	_drum(p,.239,.197,.354,7,SHALE,STONE,.0,STREET)
	_bollard(p,.161,3.53)
	_box(p+UP*3.862,Vector3(.316,.796,.33),Color("ffd892"),BULB,z,BLOCK)
	_box(p+UP*4.284,Vector3(.465,.092,.465),BRASS,METAL,z,STREET)
	_drum(p+UP*4.337,.446,.077,.232,4,TILE,METAL,PI*.25,STREET)
	for side:float in [-1.,1.]:
		_box(p+UP*3.844+z*.174+_r(z)*.147*side,Vector3(.042,.817,.042),LEAD,METAL,z,STREET)


# The well, the two lane entrances and the open terrace.
func _gate(entrance:Vector3,z:Vector3,id:int,upper:bool)->void:
	var t:=_r(z)
	var p:=entrance+z*.399
	var h:=4.61 if upper else 4.39
	_threshold(p,z,h)
	var span:=7.271
	for side:float in [-1.,1.]:
		var post:=p+t*side*2.401
		_box(post+UP*.418,Vector3(.727,.835,.838),SHALE,STONE,z,BLOCK)
		_box(post+UP*.869,Vector3(.783,.143,.869),PALE,STONE,z,BLOCK)
		_box(post+UP*.145,Vector3(.887,.19,.944),GREY,STONE,z,BLOCK)
		_rod(post+UP*.926,post+UP*(h+.619),.206,LACQUER,TIMBER,BLOCK)
		_rod(post+UP*.939,post+UP*1.148,.242,BRASS,COPPER,STREET)
		_rod(post+UP*(h-.818),post+UP*(h-.676),.248,BRASS,COPPER,STREET)
		_block(post+UP*2.361,Vector3(.682,4.729,.727),z)
		var qt:=post+UP*(h-1.944)+z*.235
		_box(qt,Vector3(.401,1.704,.077),CEDAR,TIMBER,z,BLOCK)
		_board(qt+z*.046,z,.367,1.621,36,GOLD,0,BLOCK)
		for dir:float in [-1.,1.]:
			var a:=post+z*dir*.272
			var b:=post+z*dir*.942
			_beam(a+UP*(h-1.012),b+UP*(h+.482),.147,WOOD,TIMBER,BLOCK)
			_box(a+UP*(h+.314),Vector3(1.256,.221,1.395),PINE,TIMBER,z,BLOCK)
			_box(a+UP*(h+.178),Vector3(.843,.112,1.148),BRASS,COPPER,z,STREET)
			_lantern(b+UP*(h+.313),.664,1.317,PERSIMMON,true)
		var a:=post-t*side*.299+UP*(h-.993)
		var b:=p+t*side*.973+UP*(h-.46)
		_beam(a,b,.214,PINE,TIMBER,BLOCK)
		_beam(a+z*.103,b+z*.103,.082,REEDS,COPPER,STREET)
		_lantern(post+t*side*.745+UP*(h+.419),.432,.879,PERSIMMON,true)
	_box(p+UP*h,Vector3(span,1.02,.622),CEDAR,TIMBER,z,FAR)
	_box(p+UP*(h-.497),Vector3(span+.262,.163,.831),BRASS,COPPER,z,BLOCK)
	_box(p+UP*(h+.424),Vector3(span+.384,.193,1.533),PINE,TIMBER,z,BLOCK)
	_tablet(p+UP*h+z*.368,z,3.947,id,Color("32271d"),GOLD,BLOCK)
	_tablet(p+UP*h-z*.368,-z,3.52,34 if upper else 35,VERDIGRIS,WHITE,BLOCK)
	_roof(p+UP*(h+.783),span+1.532,2.439,1.397,true)
	if upper:
		# Two long tassels frame the off-axis vista towards the river.
		for side:float in [-1.,1.]:
			_swag(p+t*side*3.633+UP*5.481,p+z*4.684+t*side*10.08+UP*6.487,8)
			var mast:=p+z*4.684+t*side*10.08
			_box(mast+UP*3.242,Vector3(.139,6.633,.139),PINE,TIMBER,z,BLOCK)
			_bollard(mast,.144,6.629)

func _open_square()->void:
	_courtyard_tree(Vector3(-745.38,53.,465.936),12.36,5,1.298)
	_bench(Vector3(-748.482,53.,466.525),S)
	_bench(Vector3(-721.294,53.,466.441),S)
	_waypost(Vector3(-745.591,53.,469.921),N,26)
	_streetlight(Vector3(-726.221,53.,466.481),W)
	_courtyard_tree(Vector3(-717.864,53.,466.378),9.611,1,1.124)
	_courtyard_tree(Vector3(-693.863,7.,539.651),8.445,5,.932)
	_streetlight(Vector3(-677.293,7.,539.692),W)
	_bench(Vector3(-695.866,7.,539.917),N)
	# Road name on blue enamel over a pale masonry plinth.
	var q:=FINISH+E*3.481+S*1.459
	_box(q+UP*1.147,Vector3(.153,2.296,.124),LEAD,METAL,S,STREET)
	_box(q+UP*2.541,Vector3(1.43,1.078,.145),DARK_METAL,METAL,S,BLOCK)
	_board(q+UP*2.541+S*.081,S,1.394,1.045,52,Color.WHITE,4,BLOCK)
	_block(q+UP*1.189,Vector3(.164,2.312,.17),S)
	_fill(FINISH+S*1.976+UP*3.46,Color("ffa14d"),9.823,1.613)
	_fill(START+N*2.179+UP*3.693,Color("ffac55"),10.131,1.971)

func _well_yard(left:float,right:float,y:float,z0:float)->void:
	var w:=right-left
	var span:=FRONT-1.23
	var p:=Vector3((left+right)*.5,y-HEIGHT,z0+1.23)
	var base:=p+N*.615+UP*HEIGHT*.5
	var size:=Vector3(w,HEIGHT,1.23)
	_box(base,size,Color("625f56"),IVORY,S,FAR)
	_block(base,size)
	_box(p+S*span*.5-UP*.051,Vector3(w,.145,span),RIVER,SLATE,S,BLOCK)
	_block(p+S*span*.5-UP*.32,Vector3(w,.64,span),S,false)
	_guard(Vector3(left,y,z0+.759),Vector3(right,y,z0+.759),1.214)
	_waypost(Vector3(left+1.272,y,z0+.538),N,25)
	for i in 6:
		var a:=p+E*(i-2.5)*(w/6.)
		_box(a+UP*6.533+S*.076,Vector3(w/6.-.285,7.713,.17),CHALK,CAST,S,BLOCK)
		_box(a+E*1.958+UP*6.53+S*.18,Vector3(.174,7.922,.329),PINE,TIMBER,S,BLOCK)
		_wall(a+UP*7.16+S*.194,S,2.988,2.647,CEDAR,1,Vector2(2.988,2.647),BLOCK)
		_box(a+UP*8.87+S*.239,Vector3(3.029,.218,.646),PINE,TIMBER,S,BLOCK)
		_box(a+UP*8.725+S*.491,Vector3(2.798,.061,.066),MOON,TRIM,S,STREET)
		_lantern(a+S*.834+UP*8.833,.626,.896,PERSIMMON,true)
	_box(p+UP*10.641+S*.254,Vector3(w,.314,1.642),PINE,TIMBER,S,BLOCK)
	_box(p+UP*10.693+S*1.111,Vector3(w,.106,.103),MOON,TRIM,S,STREET)
	_tablet(p+UP*9.604+S*.342,S,5.176,28,CEDAR,GOLD,BLOCK)
	# Small porch with a stepped tiled roof, recessed screen and flanking
	# gallery. The open area under the roof remains physically traversable.
	var deck:=p+S*.339
	for i in 5:
		var q:=deck+E*(i-2)*2.576
		_box(q+UP*1.796,Vector3(2.553,3.541,.235),PINE,TIMBER,S,BLOCK)
		_wall(q+S*.133+UP*2.014,S,2.379,2.704,LACQUER,i%2,Vector2(2.379,2.704),BLOCK)
		_box(q+UP*2.052+S*.19,Vector3(.122,2.821,.122),PINE,TIMBER,S,STREET)
		if i!=2:
			for j in 2:
				var offset:=E*(j-.5)*1.113
				_scroll(q+offset+S*.483+UP*1.87,S,.917,(i*2+j if i<2 else i*2+j-2))
	_block(deck+UP*1.763,Vector3(12.81,3.523,.643),S)
	for side:float in [-1.,1.]:
		var anchor:=deck+E*side*6.574+S*2.548
		_rod(anchor,anchor+UP*4.201,.207,PINE,TIMBER,BLOCK)
		_drum(anchor,.38,.314,.473,10,GREY,STONE,.0,BLOCK)
		_bollard(anchor,.301,4.214)
		_lantern(anchor+UP*4.06-E*side*.81,.733,.717,PERSIMMON,true)
		_lantern(anchor+UP*4.06-E*side*1.665,.57,.697,PERSIMMON,true)
		_flag(anchor+UP*3.037,S,42,LACQUER,.891)
		_swag(anchor+UP*4.14,anchor+UP*4.47+S*6.52+E*side*5.37,7)
		_courtyard_tree(deck+E*side*8.972+S*4.26,11.116 if side>0 else 8.476,5 if side>0 else 4,1.137)
		_bench(deck+E*side*10.76+S*6.372,-E*side,2.635)
	var beam:=deck+S*2.572+UP*4.047
	_box(beam,Vector3(14.487,.441,.549),CEDAR,TIMBER,S,BLOCK)
	_roof(deck+UP*4.584+S*1.374,15.241,4.311,1.653,true)
	_tablet(beam+S*.411-UP*.134,S,4.911,25,VERDIGRIS,GOLD,BLOCK)
	for k in 3:
		var row:=p+E*(k-1)*5.267
		_box(row+S*5.223+UP*.028,Vector3(.117,.019,10.45),REEDS,COPPER,S,BLOCK)
		_box(p+S*(2.671+3.09*k)+UP*.024,Vector3(w-.17,.01,.122),BRASS,COPPER,S,BLOCK)
	_well(WELL)
	_fill(WELL+UP*2.918+S*1.677,Color("ffc56a"),10.44,2.314)
	_fill(deck+UP*3.172+S*1.358,Color("ff903c"),7.42,1.516)

func _well(p:Vector3)->void:
	# Two hollow octagonal rims. A wooden crank and chain support the pail.
	for k in 4:
		var q:=p+UP*(k*.241+.044)
		var outer:=1.279 if k==0 or k==3 else 1.19
		var ring:=_circle(q,outer,8,PI*.125)
		var inside:=_circle(q,.827,8,PI*.125)
		var lip:=_lift(ring,UP*.241)
		var hollow:=_lift(inside,UP*.241)
		_belt(ring,lip,RIVER if k==3 else GREY,STONE,BLOCK)
		_belt(hollow,inside,SHALE,STONE,BLOCK)
		for j in 8:
			var next:=(j+1)%8
			_solid(lip[j],hollow[j],hollow[next],lip[next],PALE if k==3 else GREY,STONE,BLOCK)
	_drum(p+UP*.223,.847,.847,.079,8,Color("348070"),COPPER,PI*.125,BLOCK)
	_bollard(p,1.222,1.059)
	for side:float in [-1.,1.]:
		var at:=p+E*1.476*side
		_box(at+UP*1.221,Vector3(.206,2.442,.248),PINE,TIMBER,S,BLOCK)
		_box(at+UP*.321,Vector3(.446,.631,.463),SHALE,STONE,S,BLOCK)
		_box(at+UP*2.428,Vector3(.312,.215,.348),BRASS,COPPER,S,STREET)
		_beam(at+S*.389+UP*.61,at+UP*1.98,.097,CEDAR,TIMBER,STREET)
		_beam(at+N*.389+UP*.61,at+UP*1.98,.097,CEDAR,TIMBER,STREET)
		_bollard(at,.251,2.46)
	var drum:=p+UP*2.202
	_rod(drum+W*1.813,drum+E*1.92,.083,LEAD,METAL,STREET)
	_rod(drum+W*.882,drum+E*.851,.189,WOOD,TIMBER,STREET)
	for i in 17:
		var q:=drum+E*(i-8)*.059
		_rod(q-W*.021,q+E*.022,.212,REEDS,TIMBER,CLOSE)
	_rod(drum+E*1.91,drum+E*1.91+S*.308-UP*.214,.036,BRASS,COPPER,STREET)
	_rod(drum+E*1.881+S*.308-UP*.214,drum+E*2.243+S*.308-UP*.214,.066,PINE,TIMBER,STREET)
	_rod(drum+S*.209,p+UP*.961+S*.209,.019,REEDS,TIMBER,STREET)
	var bucket:=p+S*.209+UP*.389
	_drum(bucket,.174,.226,.368,11,WOOD,TIMBER,.0,STREET)
	_drum(bucket+UP*.368,.208,.208,.005,11,COAL,SOIL,.0,CLOSE)
	for k in 2:
		var q:=bucket+UP*(.069+.236*k)
		_drum(q,.193+.033*k,.193+.033*k,.032,11,BRASS,COPPER,.0,STREET)
		_beam(bucket+E*(k-.5)*.431+UP*.36,bucket+UP*.614,.022,BRASS,METAL,STREET)
	_fill(p+UP*.622,Color("70d6ad"),2.456,.772)

func _at_gate(p:Vector3)->bool:
	return p.distance_squared_to(START)<23.974 or p.distance_squared_to(FINISH)<23.974

func hint(p:Vector3)->String:
	if p.distance_squared_to(WELL)<12.09:return "读一读十八梯得名的故事"
	if _at_gate(p):return "恢复日常灯光" if festival else "点亮十八梯的红灯笼"
	return ""

func interact(p:Vector3)->String:
	if p.distance_squared_to(WELL)<12.09:
		return "有人说，从前人家要下十八级石阶到井边挑水。也有人说，连着上下半城的石板路，沿途分成了十八段。两种说法都流传了下来。"
	if _at_gate(p):
		festival=not festival
		_materials[SURFACE].set_shader_parameter("festival",festival)
		return "灯笼亮了。沿着石阶和地上的金色箭头，可以走到下半城。" if festival else "巷灯恢复如常。"
	return ""

func stops()->Array:
	return [
		{"name":"十八梯 · 上半城","pos":Vector3(-735.63,53.071,461.2),"look":Vector3(-734.,55.183,470.8),"desc":"走近牌楼点亮巷灯。沿着金色箭头转弯，十八段石梯一直通向下半城。"},
		{"name":"十八梯 · 古井春风","pos":Vector3(-638.39,30.071,503.164),"look":Vector3(-637.,32.244,494.61),"desc":"到井边读一读十八梯得名的两种说法。沿街向西，到「下半城」木牌旁继续下行。"},
		{"name":"十八梯 · 下半城","pos":Vector3(-683.831,7.071,540.763),"look":Vector3(-685.811,10.411,535.149),"desc":"从临江街口拾级而上。老茶馆、木格窗和小青瓦顺着坡地一层层升高。"}
	]


# Printed woodblock views are recessed between the lintels of the well gallery
# and inset in the brickwork at stair landings. No added scene-tree nodes.
func _scroll(p:Vector3,z:Vector3,w:float,id:int,lod:int=STREET)->void:
	var rect:=Rect2(512*(id%4),1024*floorf(id/4.),512,1024).grow(-1.5)
	var a:=_r(z)*w*.5
	var b:=UP*w
	var u:=Vector2(rect.position.x,rect.end.y)/2048.
	var v:=Vector2(rect.end.x,rect.position.y)/2048.
	_sheet(PRINT,lod).quad(p-a-b,p-a+b,p+a+b,p+a-b,_ink(Color.WHITE,1),u,v,Vector2.ZERO,true)
	_box(p-z*.089,Vector3(w+.126,w*2.+.104,.161),CEDAR,TIMBER,z,lod)
	for side:float in [-1.,1.]:
		_box(p+UP*side*(w+.073),Vector3(w+.279,.114,.139),WOOD,TIMBER,z,lod)
		_box(p+UP*side*(w+.053)+z*.058,Vector3(w+.202,.042,.066),REEDS,COPPER,z,lod)

func _elbow(p:Vector3,z:Vector3,id:int,tall:bool,main:bool)->void:
	var t:=_r(z)
	# The first landing meets the top of the retaining wall. A second storey
	# only fits at the lower one.
	var h:=4.577 if tall else 2.038
	for side:float in [-1.,1.]:
		var anchor:=p+t*side*1.86
		_box(anchor+UP*(h*.5),Vector3(.167,h,.156),PINE,TIMBER,z,BLOCK)
		_box(anchor+UP*.244+z*.081,Vector3(.266,.489,.25),SHALE,STONE,z,BLOCK)
		_beam(anchor+UP*(h-.658),anchor+UP*(h-.102)+z*.402,.102,CEDAR,TIMBER,STREET)
	_box(p+UP*(h-.044),Vector3(4.153,.139,.371),CEDAR,TIMBER,z,BLOCK)
	_box(p+UP*(h-.096)+z*.241,Vector3(4.071,.061,.039),MOON,TRIM,z,BLOCK)
	if tall:
		_box(p+UP*(h+.136)+z*.416,Vector3(4.169,.21,.953),TILE,METAL,z,BLOCK)
		_wall(p+UP*3.376+z*.107,z,3.373,1.612,PINE,id%2,Vector2(3.373,1.612),BLOCK)
		_tablet(p+UP*3.372+z*.279,z,2.837,24 if main else 30+id%4,VERDIGRIS)
		for side:float in [-1.,1.]:
			_lantern(p+UP*h+z*.728+t*side*1.671,.476,.587,PERSIMMON,true)
			_scroll(p+UP*1.354+z*.108+t*side*.989,z,.843,(id+int(2.+side))%8)
		_scroll(p+UP*1.354+z*.115,z,.874,id%8)
		if main:
			_box(p+UP*6.845+z*.029,Vector3(4.14,3.559,.065),CHALK,CAST,z,BLOCK)
			_wall(p+UP*6.86+z*.146,z,3.49,2.248,CEDAR,1,Vector2(3.49,2.248),BLOCK)
			_box(p+UP*8.161+z*.184,Vector3(3.914,.309,.596),CEDAR,TIMBER,z,BLOCK)
			_box(p+UP*8.116+z*.51,Vector3(3.829,.072,.064),MOON,TRIM,z,BLOCK)
	else:
		_box(p+UP*1.066+z*.051,Vector3(3.587,1.536,.112),CHALK,CAST,z,BLOCK)
		_tablet(p+UP*1.091+z*.226,z,2.648,24 if main else 30+id%4,CEDAR)

func _tile_drain(a:Vector3,b:Vector3,z:Vector3)->void:
	# Scalloped drip ends and short rafters beneath the street-facing eaves.
	var n:=maxi(1,roundi(a.distance_to(b)/.581))
	for i in n:
		var p:=a.lerp(b,(i+.5)/n)
		var u:=p-UP*.272-z*.214
		_box(u,Vector3(.151,.115,.623),Color("713222"),TIMBER,z,STREET)
		_plate(u+z*.317,z,.123,.069,REEDS,COPPER,STREET)

func _threshold(p:Vector3,z:Vector3,h:float)->void:
	var t:=_r(z)
	for i in range(-7,8):
		var q:=p+UP*(h-.614)+t*i*.227
		_box(q,Vector3(.077,.088,.805),PINE,TIMBER,z,STREET)
		_box(q+z*.43,Vector3(.063,.062,.061),MOON,TRIM,z,STREET)
	for side:float in [-1.,1.]:
		var post:=p+t*side*2.39
		for j in 4:
			var center:=post+UP*(h-.986+j*.116)-t*side*j*.123
			var span:=.616+j*.386
			_box(center,Vector3(span,.141,.431),PINE if j%2 else LACQUER,TIMBER,z,BLOCK)
			_box(center+z*.213,Vector3(span-.129,.056,.084),REEDS,COPPER,z,STREET)
		_beam(post+UP*(h-.974)-t*side*.198,p+UP*(h-.548)+t*side*.876,.066,REEDS,COPPER,STREET)
		var edge:=p+UP*(h+.63)+z*.947*side
		_box(edge,Vector3(6.692,.159,.153),LACQUER,TIMBER,z,BLOCK)
		_tile_drain(edge+t*3.479+UP*.201,edge-t*3.479+UP*.201,z*side)
		var far_post:=post+t*side*.862
		_beam(far_post+UP*(h+.453),far_post+UP*(h-.731),.041,BRASS,COPPER,STREET)

func _carved_guard(a:Vector3,b:Vector3,h:float)->void:
	var v:=b-a
	var n:=ceili(v.length()/1.763)
	for i in n:
		var m:=a.lerp(b,(i+.5)/n)
		var d:=v*(.22/n)
		var y:=UP*h
		_beam(m-d+y*.594,m+y*.414,.033,CEDAR,TIMBER,STREET)
		_beam(m-d+y*.594,m+y*.784,.033,CEDAR,TIMBER,STREET)
		_beam(m+d+y*.594,m+y*.414,.033,CEDAR,TIMBER,STREET)
		_beam(m+d+y*.594,m+y*.784,.033,CEDAR,TIMBER,STREET)
		_box(m+y*.594,Vector3(.069,.076,.065),REEDS,COPPER,S,STREET)


# This alley lines up with the existing gap between modern blocks. Keep the
# centre unobstructed from the west pedestrian street to the upper gate.
func _approach()->void:
	_square(Vector3(START.x,53.025,381.94),165.912,11.908,4,E)
	for side:float in [-1.,1.]:
		var t:=E*side
		var facing:=-t
		var origin:=Vector3(START.x,53.,300.841)+t*5.47
		var q:=origin
		_box(q+UP*.324,Vector3(.516,.641,.497),SHALE,STONE,S,STREET)
		_box(q+UP*2.153,Vector3(.176,4.292,.171),CEDAR,TIMBER,S,BLOCK)
		_box(q+UP*4.317,Vector3(.469,.144,.477),BRASS,COPPER,S,BLOCK)
		_block(q+UP*1.871,Vector3(.469,3.742,.474),S)
		_tablet(q+UP*3.842+N*.132,N,2.769,24,VERDIGRIS,GOLD,BLOCK)
		_tablet(q+UP*3.842+S*.132,S,2.662,34,CEDAR,WHITE,BLOCK)
		var at:=q+UP*2.831+facing*.218
		_box(at,Vector3(1.397,1.044,.142),DARK_METAL,METAL,facing,BLOCK)
		_board(at+facing*.078,facing,1.365,1.023,52,Color.WHITE,4,BLOCK)
		_board(at-facing*.078,-facing,1.365,1.023,52,Color.WHITE,4,BLOCK)
		for i in 8:
			var tree:=origin+S*(7.161+i*19.574)
			var post:=tree+S*6.486
			_courtyard_tree(tree,9.44+sin(i+side*1.47)*1.479,5 if i%3 else 1,.819)
			if (i+int(side)+3)%3:
				_bench(tree+S*2.73,facing,2.326)
			else:_bin(tree+S*2.582,facing)
			if i%2==0:
				_streetlight(post,facing)
			else:
				_box(post+UP*2.653,Vector3(.183,5.261,.168),PINE,TIMBER,S,BLOCK)
				_bollard(post,.154,5.174)
				_box(post+UP*.206,Vector3(.364,.411,.364),SHALE,STONE,S,BLOCK)
				_box(post+UP*5.303,Vector3(.314,.124,.314),BRASS,METAL,S,BLOCK)
				_flag(post+UP*3.599,facing,36,VERDIGRIS if i==3 else LACQUER,1.011)
				if side<0.:_swag(post+UP*5.201,post+E*10.94+UP*5.201,9)
			if i in [0,3,6]:
				# A small open-air gallery beside the route preview.
				var art:=post+S*5.588
				_box(art+UP*1.506,Vector3(1.309,2.977,.219),PINE,TIMBER,facing,STREET)
				_scroll(art+facing*.254+UP*1.576,facing,1.129,(i+(1 if side>0. else 0))%8)
				_box(art+UP*3.056,Vector3(1.622,.197,.691),TILE,METAL,facing,STREET)
				_box(art+UP*2.938+facing*.315,Vector3(1.311,.057,.051),MOON,TRIM,facing,STREET)
				_block(art+UP*1.422,Vector3(1.351,2.857,.413),facing)
