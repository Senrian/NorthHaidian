extends Node3D
## The housing strip between the upper street and the river. Four stair cuts
## share a common plan but have distinct massing, landings and family shops.
const Batch=preload("res://scripts/quayside_batch.gd")
const Detail=preload("res://scripts/hongya_details.gd")
const Life=preload("res://scripts/quayside_life.gd")
const Lane=preload("res://scripts/quayside_lane.gd")
const P=Batch.Paint
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const PLASTER:=[Color("c6ab89"),Color("b8b9a7"),Color("b89b7d"),Color("c5bdb0"),Color("b7ab92"),Color("e4d5b3")]
const BRICK:=[Color("c7845f"),Color("cfa181"),Color("b97751"),Color("d3a985")]
const CERAMIC:=[Color("c2c9bc"),Color("bfd0c6"),Color("d9c6b4"),Color("a3b6b6"),Color("c7bdad")]
const CLAY:=[Color("3d4544"),Color("54514a"),Color("634c3c"),Color("393f41"),Color("614332"),Color("7a4a3a")]
const GREY:=Color("877f6f")
const PALE:=Color("c2b699")
const SMOKE:=Color("6a695f")
const WHITE:=Color("ddd2ba")
const GREEN:=Color("28544b")
const RUST:=Color("983e24")
var city
var district
var b:Batch
var d:Detail
var life:Life
var axis_x:float
var clock_light
var lamps:=PackedByteArray()
var house_count:=0

func start(base,world):
	name="QuaysideCourts"
	district=base
	city=world
	b=Batch.new(self)
	d=Detail.new(b)
	life=Life.new(b,d)
	set_process(false)

func finish():
	b.flush()
	if city and "light" in city and city.light:
		clock_light=city.light
		process_mode=Node.PROCESS_MODE_ALWAYS
		set_process(true)
		_process(.0)

func _process(_dt:float):
	var dark:float=clock_light.dark
	var moist:=1. if clock_light.weather==2 else (.42 if dark>.32 else .08)
	if absf(b.last-dark)>.003 or b.wet!=moist:b.set_time(dark,moist)

func plant(p:Vector3,h:float):
	# Leave the main crowns outside the descent. The upper branches can still
	# reach in over the roofs. Keep every original tree in the district.
	var dx:=p.x-axis_x
	if absf(dx)<34.7:
		var edge:=21.8+sin(p.z*3.81)*1.61+cos(p.x*1.316)*2.67
		if absf(dx)<edge:p.x=axis_x+signf(dx)*edge
		if p.z<56.1 and absf(dx)<21.:p.z=56.71+1.664*cos(dx*2.19)+.63*sin(p.z)
		h*=lerpf(.737,1.,smoothstep(13.,32.,absf(dx)))
	city.tree(p,h,5)

func home(p:Vector3,h:float,tint:Color,lit:PackedByteArray,index:int):
	lamps=lit
	var dx:=p.x-axis_x
	var lane_edge:=absf(dx)<25.
	var units:=maxi(4,floori((h-1.241)/3.086))
	var step:=(h-4.16)/float(units-1)
	var width:=13.66+float((index>>7)%44)*.095
	var depth:=10.77+float((index>>9)%44)*.118
	p.z+=float(int(index>>11)%17-8)*.424
	if lane_edge:
		var western:=dx<.0
		width=16.37 if western else 13.31
		p.x=axis_x+(-14.794 if western else 13.219)
		p.z=26.55 if western else 27.46
		depth=15.1 if western else 14.2
		units=8 if western else 7
		step=2.88 if western else 3.126
		if is_equal_approx(axis_x,-210.):index=12131 if western else 2432
	_home(p,width,depth,units,step,tint,index,lane_edge,false)

func _home(p:Vector3,w:float,depth:float,units:int,step:float,tint:Color,index:int,edge:bool,hill:bool):
	house_count+=1
	var west:=p.x<axis_x
	var base:=4.16
	if edge:
		if hill:base=4.36
		elif west:base=4.16
	var h:=base+(units-1)*step
	var upper:=p+U*base
	var roof:=p+U*h
	var style:=index%8
	var paint:=P.WHITE
	var tone:Color=PLASTER[(index>>5)%PLASTER.size()]
	tone=tone.lerp(tint,.242)
	if style==1 or style==3 or style==4:
		paint=Batch.BRICK
		tone=BRICK[(index>>5)%BRICK.size()]
	elif style==0 or style==6:
		paint=Batch.CERAMIC
		tone=CERAMIC[(index>>5)%CERAMIC.size()]
	elif style==7:
		tone=Color("be875f")
	# Two different construction dates are apparent at the store-front plinth.
	var lower:=Color("97816b") if style%2 else Color("898978")
	b.solid(p+U*base*.5,Vector3(w+.087,base,depth+.094),P.MASON,lower)
	b.solid(p+U*((h+base)*.5),Vector3(w,h-base,depth),paint,tone)
	b.box(upper,Vector3(w+.42,.236,depth+.36),P.STONE,GREY)
	b.box(roof,Vector3(w+.748,.283,depth+.786),P.STONE,SMOKE)
	b.box(roof+U*.171,Vector3(w+.607,.106,depth+.664),Batch.FLAT,Color("b6ad98"),4)
	var front:=p-Z*depth*.5
	var street:=not hill
	if street:life.street(front,w,index,edge or index%9==1)
	# Bright shopfronts give way to rough brick and small, dark basement
	# openings on the side nearest the high retaining wall.
	for k:float in [-1.,1.]:
		var side:=p+X*k*(w*.5+.059)
		for j:int in 3:
			life.opening(side+Z*(j-1)*depth*.292+U*2.31,-Z*k,1.52,1.181,j==2 and style%2==0,index+j,1)
	life.opening(p+Z*(depth*.5+.058)+U*1.417,X,1.78,2.744,false,index,1)
	if hill:
		# Small, irregular back additions are visible from the neighbouring
		# terraces and fill the deep area between the cliff and the apartments.
		var normal:=X*(-1. if west else 1.)
		var out:=p+normal*(w*.5+.748)+Z*1.417
		b.solid(out+U*(h-.83)*.5,Vector3(1.64,h-.83,4.39),P.WHITE,PALE)
		b.box(out+U*(h-.773),Vector3(2.022,.211,4.831),P.STONE,GREY)
	for dir:float in [-1.,1.]:
		var is_front:=dir<0.
		var axis:=X*dir
		var normal:=Z*dir
		var bank:=upper+normal*(depth*.5)
		var bay_count:=5 if w>15. or style in [0,2,7] else 4
		var pitch:=w/bay_count
		var extension:=index%3==0 and is_front and w>14.22 and not edge
		var slab:=1 if (index>>2)%2 else bay_count-2
		var protrusion:=1.529 if extension else .0
		var column:=(slab+.5-bay_count*.5)*pitch
		if extension:
			var tower:=bank+axis*column
			var tall:=h-base
			b.box(tower+U*(tall*.5+.513)+normal*.698,Vector3(pitch+.187,tall+1.026,1.572),Batch.BRICK if style!=3 else P.WHITE,Color("be9f83"),0)
			b.box(tower+U*(tall+1.069)+normal*.698,Vector3(pitch+.556,.243,1.996),P.STONE,GREY)
		var detail:=edge or (index%4==2 and is_front)
		for i:int in units-1:
			var pc:=bank+U*step*i
			for j:int in bay_count:
				var part:=i*bay_count+j
				var lit:=_lit(part if is_front else (part+11))
				var anchor:=pc+axis*((j+.5-bay_count*.5)*pitch)
				if j==slab:anchor+=normal*protrusion
				var flag:=index+i*37+j*13
				var balcony:=not (extension and j==slab) and (j==(bay_count-1 if style%2 else 0) or (style==2 and j==2))
				if not is_front:balcony=detail and j==bay_count-2
				var wide:=minf(pitch*.788,2.33)
				var height:=1.593 if not balcony else 2.338
				var at:=anchor+U*(1.607 if not balcony else 1.378)
				life.opening(at,axis,wide,height,lit,flag,0 if is_front and not hill else 4)
				if balcony and (is_front or edge) and (i%4!=0 or style%2==0):
					var clothes:=detail and (i+index)%3==1
					life.balcony(anchor,axis,pitch-.143,flag,clothes,(i+index)%3==0 or i==units-2)
				elif j==0 or j==bay_count-1 or edge:
					b.cuboid(at-U*.85+normal*.1,wide+.134,.13,.344,axis,P.STONE,SMOKE,1)
					if detail and flag%4==0:life.grill(at,axis,wide,1.69)
				if not balcony and j==slab and (is_front or detail) and (i+index)%2:
					life.ac(anchor+U*.389+normal*.138,axis,flag)
			if is_front and (i%3==0 or style%2):
				b.cuboid(pc+normal*.109,w+.164,.159,.386,axis,P.STONE,GREY,4)
		for k:float in [-1.,1.]:
			if k>0. and not detail:continue
			_pipe(bank+axis*(w*.5-.216)*k+normal*.129,h-base+.317,axis)
	for k:float in [-1.,1.]:
		var inside:=edge and (k>0.)==west
		var normal:=X*k
		var axis:=-Z*k
		var start:=upper+normal*(w*.5)
		var pitch:=(depth-.533)/4.
		for i:int in units-1:
			var at:=start+U*step*i
			for j:int in 4:
				var pc:=at+axis*(j-1.5)*pitch
				var order:=i*4+j
				var flag:=index+order*3+j
				var lit:=_lit(order+5)
				if not inside and j==2:continue
				if inside and west and not hill and i==3 and j>=2:continue
				if inside and not west and hill and i==8 and j in [1,2]:continue
				var balcony:=inside and j==(3 if hill else 1) and i>0
				life.opening(pc+U*(1.346 if balcony else 1.629),axis,2.224 if balcony else 1.724,2.23 if balcony else 1.556,lit,flag,4)
				if balcony:
					life.balcony(pc,axis,pitch-.123,flag,i>=2,(flag+1)%4==0 or i==units-2)
				elif inside or j==1:
					b.cuboid(pc+normal*.093+U*.834,2.092,.123,.463,axis,P.STONE,GREY,1)
					if inside and (flag+1)%4==0:life.grill(pc+U*1.653,axis,1.751,1.682)
					if inside and (flag+j)%5==0:
						life.shade(pc+U*2.493,axis,2.193,.844,Life.SHADE[flag%Life.SHADE.size()])
					if (flag+3)%3==0:
						life.ac(pc+axis*.458+U*.478,axis,flag)
			if inside or (style+1)%3==0:
				b.cuboid(at+normal*.065,depth+.204,.139,.273,axis,P.STONE,GREY,4)
		if inside:
			_pipe(start+axis*depth*.453+normal*.129,h-base+.35,axis)
			for j:int in 5:
				var pot:=roof+normal*(w*.5+.288)+axis*depth*(j*.173-.376)
				d.leaves(pot+U*.441,.937,8)
				b.trail(pot+normal*.086+U*.48,1.21+.056*((index+j*13)%29),d)
			for i:int in 2:
				var line:=start+U*(h-base-1.371-i*step*2.)+normal*1.277
				if hill and not west and absf(line.y-38.1)<2.63:line.z=50.7
				if not hill and west and absf(line.y-21.5)<2.63:line.z=29.17
				var end:=axis*minf(2.22,depth*.193)
				for s:float in [-1.,1.]:
					b.beam(line+end*s-normal*1.286,line+end*s+normal*.093,.053,.042,P.METAL,SMOKE,1)
				b.clothes(line-end,line+end,5,index+i*2)
	_roof(roof+U*.219,w,depth,index,edge,hill,west)

func lane(stair_x:float,low:Vector3,high:Vector3):
	var i:int=[-210.,-1712.,-734.,369.].find(stair_x)
	lamps.clear()
	# Several intervals end short of a full bay. The west buildings at the
	# two largest gaps occupy their own narrow lot with an alley on each side.
	if i==0 or i==2:
		var width:=11.46 if i==0 else 12.83
		var floor_point:=Vector3(stair_x-6.609-width*.5,7.,26.21)
		_home(floor_point,width,14.481,8,2.88,PALE,12131+i*7,true,false)
	var west:=Vector3(stair_x-13.24,7.,47.25)
	var east:=Vector3(stair_x+13.48,7.,46.84)
	_home(west,13.29,16.39,11 if i%2==0 else 10,3.13,PALE,31642+i,true,true)
	_home(east,13.73,15.786,10 if i%2==0 else 11,3.13,PALE,74675+i*3,true,true)
	var stairs:=Lane.new(b,d,life,district)
	stairs.build(low,high,i)

func _lit(i:int)->bool:
	return lamps[i%lamps.size()]!=0 if not lamps.is_empty() else (i*971)%21<9

func _pipe(foot:Vector3,height:float,axis:Vector3):
	var top:=foot+U*height
	b.post(foot+U*height*.5,.079,height,P.ENAMEL,Color("a89d83"),4)
	b.beam(top,top+U*.163-axis.cross(U)*.285,.155,.13,P.ENAMEL,PALE,1)
	for i:int in int(height/3.122):
		b.post(foot+U*(i*3.122+1.77),.096,.138,P.METAL,SMOKE,2)

func _roof(p:Vector3,w:float,depth:float,index:int,edge:bool,hill:bool,west:bool):
	var style:=(index>>2)%9
	var tile:Color=CLAY[(index>>6)%CLAY.size()]
	var side:=-1. if west else 1.
	# Preserve open sky above the alley. A tall block has a water tank and
	# solar collectors towards its outside edge and a washing line inside.
	var all_tile:=(style==0 or style==3) and not edge
	if edge and not west and not hill:all_tile=true
	if all_tile:
		life.tiled(p,w+1.328,depth+1.226,1.661 if index%2 else 2.186,tile,edge)
		var chimney:=p+X*w*.253+Z*depth*.217
		b.box(chimney+U*1.263,Vector3(.841,2.526,.779),Batch.BRICK,Color("c28e72"))
		b.box(chimney+U*2.566,Vector3(1.002,.13,.951),P.MASON,SMOKE,1)
		life.aerial(p-X*w*.283+Z*depth*.139,-Z,4.913)
		return
	var wall:=.576 if style%2 else .822
	for s:float in [-1.,1.]:
		var x:=p+X*(w*.5-.057)*s
		var z:=p+Z*(depth*.5-.055)*s
		b.box(x+U*wall*.5,Vector3(.188,wall,depth+.142),P.MASON,Color("928980"),4)
		b.box(z+U*wall*.5,Vector3(w-.298,wall,.185),P.WHITE,Color("a49985"),4)
		b.box(x+U*wall,Vector3(.242,.091,depth+.202),P.STONE,PALE,1)
		b.box(z+U*wall,Vector3(w-.375,.091,.239),P.STONE,PALE,1)
	var hut:=p+X*(w*.218*side)+Z*(depth*(.174 if style%2 else -.183))
	if edge:hut.z=p.z-depth*.227
	var sw:=w*(.372 if style%3 else .511)
	var sd:=depth*.427
	var h:=2.65+(index%5)*.142
	b.box(hut+U*h*.5,Vector3(sw,h,sd),Batch.BRICK if index%2 else P.WHITE,Color("cda881"))
	b.box(hut+U*h,Vector3(sw+.369,.155,sd+.436),P.STONE,GREY)
	life.opening(hut+Z*sd*.5+U*1.483,X,2.24,1.381,_lit(7),index,4)
	life.opening(hut-X*sw*.5*side+U*1.209,Z*side,1.244,2.313,true,index,1)
	if style%3==0 or edge:
		life.tiled(hut+U*(h+.134),sw+.888,sd+.974,1.098,tile,edge)
	else:
		life.cistern(hut+U*(h+.113),.752,1.886,index)
	if style in [1,2,5] or edge:
		life.aerial(hut+X*side*sw*.358-Z*sd*.419,-Z,6.342 if edge else 5.571)
	if not edge:
		var solar:=p-X*side*w*.258-Z*depth*.231
		if style in [1,2,4,7]:life.heater(solar,X,index,false)
		else:life.cistern(solar,1.218,2.388,index)
		if style==7 or style==5:
			b.pole_clothes(p-X*side*w*.169+Z*depth*.237,X,4.419,5,index)
		return
	var landing:=p-X*side*w*.274
	life.cistern(landing-Z*depth*.273,1.067 if not hill else .967,1.837,index)
	var axis:=Z*side
	var out:=axis.cross(U)
	var plants:=landing+out*(w*.15)
	if hill and west:
		life.pergola(p+X*side*w*.206+Z*depth*.247,X,5.179,3.623,index)
		life.heater(landing+Z*1.009,X,index)
		life.heater(landing+Z*3.479,X,index+1)
	else:
		life.pergola(p+X*side*w*.174+Z*depth*.211,-X,4.706,3.617,index)
		life.heater(landing+Z*.842,X,index)
		b.pole_clothes(landing+Z*depth*.237,X,4.8,6,index+3)
	b.pole_clothes(p+Z*(depth*.5-.932),X,6.111,7,index)
	for i:int in 8:
		var foot:=plants+Z*(i-3)*1.425
		b.planter(foot,.331+.079*(i%3),d,i%3==0)
		if i%2:
			d.leaves(foot+U*.957,.974,9)
			var branch:=foot+out*(w*.076+.14)+U*.881
			d.leaves(branch-out*.282,.592,7)
			b.trail(branch,1.427+.421*(i%3),d)
	for i:int in 4:
		var a:=p+X*(w*.214*(-side)) +Z*(depth*.427-i*.061)
		var end:=p+X*(w*.084*side)+Z*(depth*.427-i*.061)
		b.beam(a+U*.093,end+U*.093,.173,.123,P.WOOD,Batch.FRAME,2)
