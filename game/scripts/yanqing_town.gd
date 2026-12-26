extends RefCounted
## Build after Yuhe/Shahe has installed the shared lane and reed materials.
## Yanqing basin. The river profile is shared between water, the two greenways,
## collision boundaries and all bridge approaches. All heights are local to H.
const Shore:=preload("res://scripts/yuhe_shahe.gd")
const H:=93.
const UP:=Vector3.UP
const ORIGIN:=Vector3(0,H,0)
const XIADU:=-6192.
const WEST:=-6608.
const GUI:=Vector2(-5998.,-10081.)
const YONGNING:=Vector2(-6813.,-10064.)
const IVORY:=Color("f7edd4")
static var rng:=RandomNumberGenerator.new()
static var lane_index:int=0
static var occupied:Array[Rect2]=[]

static func build(w:CampusWorld,north)->void:
	rng.seed=496100
	occupied.clear()
	lane_index=0
	if not w.map_data.has("cycleways"):w.map_data.cycleways=[]
	# Real materials on the curved roofs use the same repeated tile and metal
	# finishes as the rest of the city, with a separate soffit and coping.
	for spec in [["yq_fruit","flower_white","c6402f",.02],["yq_pear","flower_white","a2ae52",.03],["yq_honey","flower_white","f09f1a",.03],["yq_canebrass","bus_white","cf9543",.37],["yq_coral","bus_white","d95327",.09],["yq_ocean","bus_white","147e9b",.17],["yq_life","cloth_red","ee581b",.04],["yq_wake","flower_white","d1ede6",.01],["yq_ecru","bus_white","efebdc",.12],["yq_soffit","wood_mid","b27c53",.09],["yq_gold","roof_tile_gray","d69c47",.28],["yq_amber","roof_tile_gray","c78b38",.25],["yq_glaze","roof_tile_gray","306e62",.16],["yq_bronze","bus_white","795538",.41],["yq_red","facade_red","9f3428",.09],["yq_roof","bus_white","879097",.24],["yq_cherry","flower_white","d24461",.03],["yq_pink","flower_white","f4abc2",.03],["yq_lilac","flower_white","8875d1",.02]]:
		var m:StandardMaterial3D=w.mats.d[spec[1]].duplicate()
		m.albedo_color=Color(spec[2])
		m.metallic=spec[3]
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		w.mats.d[spec[0]]=m
	w.mats.d.yq_wake.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	w.mats.d.yq_wake.albedo_color=Color(.71,.84,.835,.477)
	_waterfront(w)
	_river_life(w)
	_fountain(w)
	_roads(w,north)
	_station(w)
	_expo(w)
	_glasshouse(w)
	_guirui(w)
	_expo_walks(w)
	_parks(w)
	_square(w)
	_museum(w)
	_neighborhoods(w,north)
	_town(w,north)
	Shore._reed_mesh(w)
	Shore.tufts.clear()
	occupied.clear()
	lane_index=0

static func _geo(w:CampusWorld)->Geo:
	var g:=Geo.new(w.mats.d)
	g.push_tr(ORIGIN)
	return g

static func _v(p:Vector2,y:float=0.)->Vector3:
	return Vector3(p.x,y,p.y)

static func _tree(w:CampusWorld,p:Vector2,kind:String="willow",scale:float=1.,y:float=0.)->void:
	w.ymy_trees.append({"x":p.x,"z":p.y,"kind":kind,"s":scale*rng.randf_range(.84,1.17),"y":H+y})

static func _lamp(w:CampusWorld,g:Geo,p:Vector2,lit:bool=true,high:float=4.51,y:float=.0)->void:
	g.push_tr(UP*y)
	Arch.street_lamp(g,p.x,p.y,.0,high)
	g.pop()
	if lit:Shore._lantern(w,_v(p,H+high+y-.21),high*2.74)

static func _pave(w:CampusWorld,g:Geo,p:Vector2,span:Vector2,mat:String="plaza_light",y:float=.04)->void:
	g.box(mat,Vector3(span.x,.086,span.y),_v(p,y-.043))
	var r:=Rect2(p-span*.5,span)
	w.map_data.paths.append({"rect":r,"kind":"road" if mat=="asphalt" else "plaza"})
	occupied.append(r)

static func _block(w:CampusWorld,p:Vector2,s:Vector2,h:float,name:String,tint:String="a59c8d")->void:
	var r:=Rect2(p-s*.5,s)
	w._add_box_collider(_v(p,H+h*.5),Vector3(s.x,h,s.y))
	w._record_building(r,Color(tint),name)
	occupied.append(r.grow(1.2))

static func _people(w:CampusWorld,a:Vector2,b:Vector2,n:int,span:float=2.02,y:float=.079)->void:
	var side:=(b-a).normalized().orthogonal()
	for j in n:
		var p:=a+side*rng.randf_range(-span,span)
		var q:=b+side*rng.randf_range(-span,span)
		var top:String=["cloth_white","cloth_black","cloth_khaki","cloth_pink","cloth_navy","cloth_red","cloth_white"][j%7]
		YmyDistrict.add_walker(w,p.x,p.y,q.x,q.y,top,"cloth_denim" if j%3 else "cloth_black",rng.randf_range(.84,1.46))
		w.walkers[-1].ground_y=H+y
		w.walkers[-1].node.position.y=H+y

static func _sign(w:CampusWorld,g:Geo,p:Vector2,yaw:float,words:String,small:String)->void:
	var origin:=_v(p,H)
	g.push_tr(_v(p),yaw)
	g.box("main_stone_dark",Vector3(.42,.28,.37),Vector3(0,.16,0))
	g.box("wood_dark",Vector3(.18,2.51,.14),Vector3(0,1.36,0))
	g.box("wood_mid",Vector3(3.26,.86,.16),Vector3(0,2.341,0))
	g.box("bronze_gold",Vector3(3.31,.043,.192),Vector3(0,2.793,0))
	g.pop()
	var b:=Basis(UP,yaw)
	HdUtil.text(w,words,origin+b*Vector3(0,2.492,.084),.226,IVORY,yaw)
	HdUtil.text(w,small,origin+b*Vector3(0,2.101,.084),.145,Color("dfcca0"),yaw)

static func _lane(w:CampusWorld,g:Geo,a:Array,width:float=4.8,kind:String="path_light")->void:
	var line:=Shore._spline(a,6.)
	var y:=.062+.00132*lane_index
	var side:=Vector3.ZERO
	var last:=Vector3.ZERO
	for j in line.size():
		var t:=(line[mini(j+1,line.size()-1)]-line[maxi(j-1,0)]).normalized()
		var l:=_v(Vector2(-t.y,t.x))
		var p:=_v(line[j],y)
		if j>0:
			var r:=width*.5
			g.quad(kind,last-side*r,p-l*r,p+l*r,last+side*r)
			for k:float in [-1.,1.]:
				var a0:=last+side*k*(r-.124)+UP*.006
				var b0:=p+l*k*(r-.124)+UP*.006
				g.quad("line_white",a0-side*.053,b0-l*.053,b0+l*.053,a0+side*.053)
			if kind=="cycle_red" and j%2==0:
				var m:=(p+last)*.5+UP*.006
				var f:=(p-last)*.179
				g.quad("line_yellow",m-f-side*.055,m+f-l*.055,m+f+l*.055,m-f+side*.055)
			var delta:=line[j]-line[j-1]
			occupied.append(Rect2(line[j-1],delta).abs().grow(r+.91))
		last=p
		side=l
	lane_index+=1
	w.map_data.cycleways.append(line)

# Lotus Lake west of Xiadu Bridge, East Lake alongside Guichuan Pagoda.
# The old river narrows into reed beds and meadows toward Expo Park.
static func _banks(x:float)->Vector2:
	var d:=x-XIADU
	var t:=.5+.5*tanh((d+315.)*.021)
	var centre:=-10204.+(1.-t)*(31.*sin(d*.012)+17.*sin(.027*d)) -t*9.7*cos(d*.022)
	var width:=36.+21.*exp(-pow((d+461.)/89.,2))+36.*exp(-pow((d+174.)/125.,2))+35.*exp(-pow((d-211.)/143.,2))+17.*exp(-pow(d/106.,2))
	width*=sqrt(smoothstep(-6964.,-6916.,x)*smoothstep(5625.,5666.,-x))
	var a:=centre-width+sin(d*.075)*width*.078
	var b:=centre+width+cos(d*.066)*width*.073
	return Vector2(a,b)

static func _bank_point(x:float,north:bool=false)->Vector2:
	var z:=_banks(x)
	return Vector2(x,z.x-14.5 if north else z.y+14.5)

static func _waterfront(w:CampusWorld)->void:
	var g:=_geo(w)
	var shore_top:=PackedVector2Array()
	var shore_bot:=PackedVector2Array()
	var left:=[]
	var right:=[]
	var gaps:=[Vector2(WEST-3.79,WEST+3.79),Vector2(XIADU-8.38,XIADU+8.38)]
	var south_gaps:=gaps.duplicate()
	south_gaps.append(Vector2(LOOKOUT-2.99,LOOKOUT+2.99))
	Shore.banks.clear()
	for j in 336:
		var x:=-6964.+j*4.
		var e:=_banks(x)
		var n:=Vector2(x,e.x)
		var s:=Vector2(x,e.y)
		if j:
			w.flat_geo.quad("water",_v(shore_top[-1],H+.103),_v(n,H+.103),_v(s,H+.103),_v(shore_bot[-1],H+.103))
			Shore._cut_wall(shore_top[-1],n,gaps)
			Shore._cut_wall(shore_bot[-1],s,south_gaps)
		shore_top.append(n)
		shore_bot.append(s)
		left.append(_bank_point(x,true))
		right.append(_bank_point(x))
		if absf(x-XIADU)<13. or absf(x-WEST)<8. or absf(x-LOOKOUT)<6.21:continue
		for side:float in [-1.,1.]:
			var p:=n if side<0 else s
			var outlook:=(x> -6276. and x< -6129. or x> -6067. and x< -5969.) and side>0
			if j%2==0 and not outlook:
				_tree(w,p+Vector2(0,side*rng.randf_range(4.31,9.36)),"willow" if j%6 else "ginkgo",1.17)
			if sin(x*.054)+cos(x*.016+.1*side)>.26:
				for k in 9:
					var q:=p+Vector2(rng.randf_range(-2.2,2.2),rng.randf_range(-2.,2.8))
					Shore._grass(q,rng.randf_range(.52,.97) if outlook else rng.randf_range(.71,1.43),k%4!=3,H+.018)
			elif j%3!=1:
				w.planting.place(6,_v(p,H-.138),rng.randf_range(1.77,4.44),-90.,rng.randf_range(.32,.71))
			if j%6==0 and not outlook:
				w.planting.scatter(x,p.y+side*6.12,3.26,2.69,19,H+.041,1.41)
			if j%11==0:
				_lamp(w,g,p+Vector2(0,side*18.41),j%22==0)
			if j%13==0:
				w.planting.place(4,_v(p+Vector2(0,side*10.05),H+.031),1.83,PI if side>0 else .0,.83)
			if j%22==4:
				for k in 4:
					Shore._duck(g,p+Vector2(rng.randf_range(-3.,2.),side*rng.randf_range(-9.,-6.)),1.25*side+.17*k,k%2==0)
	# One double-sided wall with cut-outs the exact width of the two bridges.
	var body:=StaticBody3D.new()
	var hit:=CollisionShape3D.new()
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(Shore.banks)
	hit.shape=shape
	body.add_child(hit)
	body.position=ORIGIN
	body.name="GuiRiverBoundary"
	w.colliders_root.add_child(body)
	Shore.banks.clear()
	shore_bot.reverse()
	shore_top.append_array(shore_bot)
	w.map_data.yanqing_water=shore_top
	_lane(w,g,left,4.76,"cycle_sage")
	_lane(w,g,right,5.63,"cycle_red")
	_bridge(w,g,XIADU,17.46)
	_bridge(w,g,WEST,8.24)
	g.commit(w.props_root,"GuiRiverGreenways")


static func _bridge(w:CampusWorld,g:Geo,x:float,width:float)->void:
	var main:=x==XIADU
	var e:=_banks(x)
	var n:=e.x-7.2
	var s:=e.y+7.2
	var mid:=(s+n)*.5
	var run:=s-n
	var deck:=.221
	g.box("rail_concrete",Vector3(width,.367,run),Vector3(x,-.021,mid))
	g.box("asphalt" if main else "path_light",Vector3(width-.24,.08,run),Vector3(x,.181,mid))
	w._add_box_collider(Vector3(x,H+deck-.17,mid),Vector3(width,.34,run))
	w._add_ramp(ORIGIN,x,width,n-3.7,.0,n,deck)
	w._add_ramp(ORIGIN,x,width,s,deck,s+3.7,.0)
	for side:float in [-1.,1.]:
		var edge:=x+side*(width*.5-.17)
		var a:=Vector3(edge,.296,n)
		var b:=Vector3(edge,.296,s)
		w._add_box_collider(ORIGIN+a.lerp(b,.5)+UP*.54,Vector3(.36,1.2,run))
		if main:
			g.box("path_light",Vector3(2.84,.114,run),Vector3(edge-side*1.39,.224,mid))
			g.box("line_white",Vector3(.135,.018,run),Vector3(edge-side*3.053,.234,mid))
			g.box("line_yellow",Vector3(.122,.018,run),Vector3(x+side*.139,.234,mid))
			_people(w,Vector2(edge-side*1.52,n+1.),Vector2(edge-side*1.52,s-1.),6,.86,.286)
		else:
			_people(w,Vector2(edge-side*1.75,n+1.),Vector2(edge-side*1.75,s-1.),4,.97,.223)
		var count:=ceili(run/1.65)
		for j in count+1:
			var f:=float(j)/count
			var p:=a.lerp(b,f)
			var h:=1.25+(1.04-.988*cos(f*TAU*3.))*1.39 if main else 1.15
			g.box("yq_ecru" if main else "wood_dark",Vector3(.206,h,.163),p+UP*(h*.5-.074))
			if main:
				for k:float in [-1.,1.]:
					g.box("lamp_glass",Vector3(.039,h*.84,.087),p+UP*(h*.5)+Vector3(k*.105,0,0))
				g.box("steel_gray",Vector3(.272,.09,.234),p+UP*(h-.045))
				if j<count:
					var q:=a.lerp(b,float(j+1)/count)
					var h2:=1.25+(1.04-.988*cos(float(j+1)/count*TAU*3.))*1.39
					g.cyl_between("yq_ecru",p+UP*h,q+UP*h2,.073,7)
					g.cyl_between("lamp_glass",p+UP*(h-.16),q+UP*(h2-.16),.039,6)
			if j%12==6:
				_lamp(w,g,Vector2(p.x-side*.247,p.z),true,6.13 if main else 3.9,deck)
			if j<count:
				for k in 4:
					var post:=a.lerp(b,f+(k+1.)/(5.*count))
					g.cyl("steel_gray" if main else "wood_mid",.029,.029,.91,post+UP*.084,6)
		for height in [.117,.832,1.064]:
			g.cyl_between("yq_ecru" if main else "wood_mid",a+UP*height,b+UP*height,.071 if height>=1. else .036,8)
		g.box("lamp_glass",Vector3(.061,.082,run),Vector3(edge+side*.17,.173,mid))
		for z in [n,s]:
			g.box("main_stone_dark",Vector3(.67,1.22,.78),Vector3(edge,.782,z))
			g.box("pale_stone",Vector3(.73,.167,.88),Vector3(edge,1.448,z))
	# The railings stop before the transverse riverside tracks to permit turns.
	w.map_data.cycleways.append(PackedVector2Array([_bank_point(x,true),_bank_point(x)]))
	w.map_data.paths.append({"rect":Rect2(x-width*.5,n,width,run),"kind":"road" if main else "path"})

# Roads with shaded pedestrian shoulders, bus stops and raised crossings.
static func _street(w:CampusWorld,g:Geo,from_x:float,to_x:float,z:float,exits:Array,main:float)->void:
	var c:=(from_x+to_x)*.5
	var span:=to_x-from_x
	_pave(w,g,Vector2(c,z),Vector2(span,17.84),"path_light",.022)
	_pave(w,g,Vector2(c,z),Vector2(span,11.84),"asphalt",.038)
	for side:float in [-1.,1.]:
		g.box("line_white",Vector3(span,.014,.108),Vector3(c,.052,z+side*4.19))
		for j in range(int(from_x),int(to_x-2.),6):
			var clear:=true
			for x:float in exits:
				if absf(x-j)<10.:clear=false
			if not clear:continue
			g.box("line_yellow",Vector3(3.1,.014,.125),Vector3(j,.052,z+side*.111))
			if j%3==0 and absf(j-main)<37.:continue
			if j%4==0:_tree(w,Vector2(j,z+side*7.99),"plane" if j%5 else "ginkgo",1.13)
			if j%30==0:_lamp(w,g,Vector2(j+3.,z+side*6.88),j%60==0,6.88)
		var a:=Vector2(from_x+6.,z+side*2.08)
		var b:=Vector2(to_x-6.,z+side*2.08)
		for j in 6:
			HdRoads._moving_car(w,a if side>0 else b,b if side>0 else a,(j+rng.randf())/6.,["car_white","car_silver","car_blue","car_black"][j%4],rng.randf_range(9.,13.5))
			w.vehicles[-1].y=H+.039
			w.vehicles[-1].node.position.y=H+.039
	for x:float in exits:
		for j in 13:g.box("line_white",Vector3(3.45,.012,.451),Vector3(x,.052,z+(j-6)*.923))

static func _roads(w:CampusWorld,north)->void:
	var g:=_geo(w)
	_street(w,g,-6933.,-5665.,-9754.,[-6892.,-6803.,-6738.,-6672.,-6551.,-6443.,-6349.,-6257.,-6098.,-6052.,-5936.,-5718.],-6052.)
	_street(w,g,-6933.,-5665.,-10362.,[WEST,-6356.,XIADU,-5981.,-5721.],XIADU)
	_lane(w,g,[Vector2(-6892,-9771),Vector2(-5718,-9771)],5.7,"cycle_red")
	for x in [-6892.,-6551.,-6349.,-6257.,-5936.,-5718.]:
		_lane(w,g,[Vector2(x,-9771.),_bank_point(x)],5.31,"cycle_sage" if x== -6551. or x== -6257. else "path_light")
	_lane(w,g,[Vector2(-6672,-9771),Vector2(-6672,-9843)],6.9)
	_lane(w,g,[Vector2(-6443,-9771),Vector2(-6443,-9827)],6.9)
	_lane(w,g,[Vector2(-6098,-9771),Vector2(-6098,-9690),Vector2(-6052,-9690)],4.81)
	_lane(w,g,[Vector2(-6098,-9690),Vector2(-6257,-9690),Vector2(-6257,-9771)],5.07)
	_lane(w,g,[Vector2(-6892,-10004),Vector2(-6257,-10004)],4.84)
	_lane(w,g,[Vector2(-6257,-10105),Vector2(-6205,-10105),north.road[-1]],5.1,"cycle_sage")
	_lane(w,g,[north.road[-1],_bank_point(XIADU)],6.24)
	_lane(w,g,[Vector2(WEST,-10004),_bank_point(WEST)],5.1)
	_lane(w,g,[Vector2(-6892,-10004),Vector2(-6862,-10026),Vector2(-6869,-10064)],4.21)
	_lane(w,g,[Vector2(-5936,-10046),Vector2(-5998,-10046),Vector2(-5998,-10065)],4.5)
	_lane(w,g,[Vector2(-5718,-9973),Vector2(-5936,-9973),Vector2(-6090,-9973)],5.03)
	for x in [WEST,-6356.,XIADU,-5981.,-5721.]:
		_lane(w,g,[_bank_point(x,true),Vector2(x,-10493)],5.96,"cycle_sage")
	_lane(w,g,[Vector2(WEST,-10493),Vector2(-5721.,-10493)],5.11)
	for x in [-6892.,-6551.,-6349.,-6257.,-5936.,-5718.]:
		for z in range(-9801,-10084,-11):
			if absf(z+10004.)<8. or absf(z+9973.)<7. or absf(z+10046.)<8.:continue
			if x== -6257. and z< -10008.:continue
			for side in [-1.,1.]:
				_tree(w,Vector2(x+side*5.38,z),["ginkgo","plane","poplar","autumn"][int(-z/11)%4],1.12)
				if z%4==0:_lamp(w,g,Vector2(x+side*3.86,z+2.),z%8==0)
	for x in range(-6888,-5718,11):
		if north.road_distance(x,-9771.)<12.:continue
		var near:=false
		for cross in [-6892.,-6803.,-6738.,-6672.,-6551.,-6443.,-6349.,-6257.,-6098.,-5936.,-5718.]:
			if absf(x-cross)<9.:near=true
		if not near:
			_tree(w,Vector2(x,-9776.),"ginkgo" if x%4 else "autumn",1.24)
			if x%3==0:_lamp(w,g,Vector2(x,-9766.),x%6==0)
	_sign(w,g,Vector2(-6058.,-9686.),1.23,"←  延庆站","夏都公园 ↑    站前广场 ←")
	_sign(w,g,Vector2(-6066.,-9766.),.36,"←  北京世园公园","↑ 夏都公园      妫水河")
	_sign(w,g,Vector2(-6545.,-9777.),.34,"国际馆  →","← 中国馆     永宁阁 ↑")
	_sign(w,g,Vector2(-6262.,-10008.),.32,"↑ 夏都公园","← 妫水河畔     妫川宝塔 →")
	_sign(w,g,Vector2(-6197.,-10118.),.49,"↑ 夏都大桥","← 莲花湖           东湖 →")
	g.commit(w.props_root,"YanqingBikeways")


# The north entrance has a continuous glass wall. The eave swings over the
# square and returns over the tracks. Its sections also set all pier heights.
static func _wave(x:float)->float:
	return 15.3+2.76*cos(x*.061)+1.24*sin(x*.102)+.023*x

static func _station(w:CampusWorld)->void:
	const X:=-6156.
	const Z:=-9637.
	var g:=_geo(w)
	_pave(w,g,Vector2(-6164,-9661),Vector2(183,65))
	_pave(w,g,Vector2(-6255,-9661),Vector2(103,61),"asphalt",.028)
	g.push_tr(Vector3(X,0,Z))
	# Glazed hall with canted end fins and two independent entrance lobbies.
	for i in range(-33,33):
		var x:=i*1.875
		var hi:=_wave(x)-.81
		var hn:=_wave(x+1.875)-.81
		g.box("bay_glass_cool" if i%5 else "glass_cool",Vector3(1.846,(hi+hn)*.5,.196),Vector3(x+.9375,(hi+hn)*.25,.0))
		g.box("steel_gray",Vector3(.096,hi+.246,.318),Vector3(x,hi*.5,-.121))
		g.box("glass_teal",Vector3(1.875,hi,.264),Vector3(x+.9375,hi*.5,40.))
		for k in range(1,int(hi/2.47)+1):
			g.box("steel_gray",Vector3(1.892,.073,.323),Vector3(x+.938,k*2.47,-.112))
		if i%4==0:
			g.box("yq_ecru",Vector3(.56,hi,.62),Vector3(x,hi*.5,-.525))
			g.cyl_between("yq_ecru",Vector3(x,hi*.57,-.527),Vector3(x,hi+.126,-5.58),.259,9)
			for side in [-1.,1.]:
				g.cyl_between("yq_ecru",Vector3(x,hi*.56,-.769),Vector3(x+side*2.541,_wave(x+side*2.541)-.72,-2.31),.188,9)
	# A finely ribbed timber ceiling follows the same curvature as the fascia.
	for i in range(-76,76):
		var x:=i*.938
		var y:=_wave(x)
		var y1:=_wave(x+.938)
		var a:=Vector3(x,y,-8.61-1.321*cos(x*.047))
		var b:=Vector3(x+.938,y1,-8.61-1.321*cos((x+.938)*.047))
		var c:=Vector3(x+.938,y1,44.)
		var d:=Vector3(x,y,44.)
		g.quad("yq_roof",a,b,c,d)
		g.quad("yq_soffit",a-UP*.751,d-UP*.751,c-UP*.751,b-UP*.751)
		g.quad("yq_ecru",a,b,b-UP*.753,a-UP*.753)
		g.quad("yq_ecru",d,d-UP*.751,c-UP*.751,c)
		g.cyl_between("yq_bronze",a-UP*.77,d-UP*.77,.064,6)
		if i%3==0:g.cyl_between("lamp_glass",a-UP*.837,Vector3(a.x,a.y-.837,-1.),.045,6)
		if i==-76 or i==75:
			var l:=a if i<0 else b
			var r:=d if i<0 else c
			g.quad("yq_ecru",l,r,r-UP*.751,l-UP*.751)
	for side:float in [-1.,1.]:
		var x:=side*61.85
		var hi:=_wave(x)-.75
		for k in 20:
			g.box("glass_teal",Vector3(.236,hi,1.946),Vector3(x,hi*.5,k*2.+1.))
			g.box("yq_ecru",Vector3(.325,hi,.109),Vector3(x,hi*.5,k*2.))
		for k in 5:g.box("steel_gray",Vector3(.236,.15,40.),Vector3(x+side*.064,k*2.37,20.))
		for k in 3:
			var z:=2.+k*18.
			g.cyl("steel_gray",.441,.372,_wave(x+side*4.)-.38,Vector3(x+side*4.,0,z),12)
	for spec in [[-42.,"出 站 口","Exit"],[.0,"进 站 口","Entrance"],[42.,"售 票 厅","Tickets"]]:
		var x:float=spec[0]
		g.box("steel_gray",Vector3(21.2,.89,4.431),Vector3(x,4.77,-2.154))
		g.box("yq_ecru",Vector3(21.44,.172,4.652),Vector3(x,5.231,-2.26))
		for i in range(-5,6):
			var dx:=x+i*1.745
			g.box("glass_teal",Vector3(1.664,3.61,.127),Vector3(dx,2.175,-.827))
			g.box("steel_gray",Vector3(.106,4.42,.18),Vector3(dx-.845,2.217,-.847))
			g.box("yq_ecru",Vector3(1.72,.288,.172),Vector3(dx,.246,-.874))
			g.box("yq_ecru",Vector3(.059,1.126,.092),Vector3(dx-.612,1.465,-.959))
			g.box("yq_red",Vector3(1.721,.127,.048),Vector3(dx,1.34,-.921))
			g.box("lamp_glass",Vector3(.961,.063,.142),Vector3(dx,4.283,-3.33))
			if i%2==0:
				g.cyl("steel_gray",.104,.12,.873,Vector3(dx,.0,-5.53),10)
				g.cyl("line_white",.109,.109,.092,Vector3(dx,.69,-5.53),10)
		HdUtil.text(w,spec[1]+"     "+spec[2],Vector3(X+x,H+4.775,Z-4.382),.486,IVORY,PI)
		Shore._lantern(w,Vector3(X+x,H+4.17,Z-3.32),11.)
	# Red station letters sit on a separate steel framework beyond the glazing.
	g.box("yq_ecru",Vector3(25.,.126,.235),Vector3(0,10.571,-2.97))
	for i in range(-5,6):
		g.cyl_between("steel_gray",Vector3(i*2.25,10.61,-2.971),Vector3(i*2.25,8.4,-.15),.074,7)
		g.cyl_between("steel_gray",Vector3(i*2.25,10.61,-2.971),Vector3(i*2.25,10.61,-.15),.072,7)
	HdUtil.text(w,"延   庆   站",Vector3(X,H+12.924,Z-3.026),3.73,Color("eb3021"),PI,"serif_bold",2,Color("853421"))
	HdUtil.text(w,"Yanqing Railway Station",Vector3(X,H+9.546,Z-3.026),.97,Color("f0623e"),PI)
	g.pop()
	_block(w,Vector2(X,Z+20.),Vector2(123.9,40.),14.4,"延庆站","899393")
	# Planted benches divide the pedestrian square from the taxi queue.
	for j in 4:
		for z:float in [-9677.,-9656.]:
			var x:=X+(j-1.5)*41.6
			if j==3 and z< -9670.:continue
			if j==2 and z> -9670.:x+=15.8
			var p:=Vector2(x,z)
			g.box("pale_stone",Vector3(7.42,.54,3.72),_v(p,.269))
			g.box("garden_hill",Vector3(7.12,.187,3.41),_v(p,.522))
			w._add_box_collider(_v(p,H+.267),Vector3(7.41,.545,3.71))
			_tree(w,p,"ginkgo" if j%2==0 else "plane",1.285,.61)
			w.planting.scatter(x,z,3.34,1.534,79,H+.611,1.13)
			for k in [-2.46,.0,2.46]:w.planting.place(4,_v(p+Vector2(k,-2.63),H+.047),2.06,PI,.76)
			_lamp(w,g,p+Vector2(4.61,0),true,5.26)
	for j in range(-6441,-6091,6):
		var z:=rng.randf_range(-9561.,-9536.)
		_tree(w,Vector2(j,z),"poplar" if j%4 else "pine",1.36)
		_tree(w,Vector2(j+2.,z+6.),"shrub",1.58)
	for j in 93:
		var x:=-6220.+j*1.49
		g.box("tactile",Vector3(1.479,.032,.462),Vector3(x,.056,-9666.28))
		for k in range(-1,2):g.box("tactile_rib",Vector3(1.39,.019,.048),Vector3(x,.076,-9666.28+k*.136))
	for i in 5:
		var x:=-6224.+i*13.18
		HdUtil.bike_row(w,g,x,-9684.,.0,14,.77)
		w._add_box_collider(Vector3(x,H+.612,-9684.),Vector3(10.67,1.17,2.02))
	for row in 2:
		for i in 13:
			var x:=-6298.+i*3.22
			var z:=-9677.+row*17.
			g.box("line_white",Vector3(.1,.026,5.44),Vector3(x-1.618,.046,z))
			if i%5==row:continue
			YmyDistrict._add_car(w,x,z,PI*row,["car_white","car_blue","car_black","car_silver"][(i+row*2)%4],.0,false)
			w.props_root.get_child(-1).position.y=H+.03
			w.colliders_root.get_child(-1).position.y+=H
	_people(w,Vector2(-6213,-9663),Vector2(-6086,-9663),17,2.43)
	for i in [-1,0,1]:
		var x:float=X+i*42.
		_people(w,Vector2(x,-9643.),Vector2(x,-9683.),7,4.21)
	g.commit(w.buildings_root,"YanqingStationNorth")
	_platform(w)
	_pickup(w)


static func _platform(w:CampusWorld)->void:
	var g:=_geo(w)
	_pave(w,g,Vector2(-6243.,-9582.4),Vector2(284.,12.6),"plaza_light",.119)
	g.box("tactile",Vector3(281.,.034,.414),Vector3(-6243.,.138,-9577.404))
	g.box("line_white",Vector3(281.,.038,.132),Vector3(-6243.,.138,-9576.848))
	for n in 2:
		var z:=-9573.31+n*7.05
		g.box("asphalt",Vector3(341.,.136,4.44),Vector3(-6262.,.0,z))
		for j in 378:g.box("rail_concrete",Vector3(.215,.105,2.31),Vector3(-6432.+j*.901,.138,z))
		for side in [-1.,1.]:g.box("steel_gray",Vector3(340.,.138,.082),Vector3(-6262.,.236,z+side*.718))
		for k in 11:
			var x:=-6428.+k*33.22
			var p:=Vector3(x,0,z+3.052)
			g.box("steel_gray",Vector3(.245,7.34,.211),p+UP*3.661)
			g.box("steel_gray",Vector3(.102,.111,3.831),p+Vector3(0,6.619,-1.744))
			g.cyl_between("steel_gray",p+UP*5.288,p+Vector3(0,6.619,-2.786),.045,7)
		g.box("black_iron",Vector3(340.,.019,.019),Vector3(-6262.,6.493,z))
		w._add_box_collider(Vector3(-6262.,H+1.51,z),Vector3(341.,3.28,4.36))
	for i in 18:
		var x:=-6381.+i*16.
		var p:=Vector3(x,.134,-9582.2)
		g.cyl("yq_ecru",.241,.222,5.22,p,12)
		for side in [-1.,1.]:
			g.cyl_between("yq_ecru",p+UP*3.11,p+Vector3(0,5.34,side*4.122),.146,9)
			g.box("yq_ecru",Vector3(16.013,.278,5.942),p+Vector3(0,5.48,side*2.936),.0,-side*.068)
			g.box("lamp_glass",Vector3(6.888,.067,.131),p+Vector3(1.32,5.241,side*2.977))
		if i%4==2:
			g.box("main_stone_dark",Vector3(4.186,.756,.098),p+Vector3(0,3.543,3.87))
			HdUtil.text(w,"延庆站    Yanqing",ORIGIN+p+Vector3(0,3.543,3.929),.289,IVORY,.0)
	# A stationary regional train. Rounded body rings merge into an elongated
	# nose at either end, with separate black window bands and recessed doors.
	g.push_tr(Vector3(-6194.8,.306,-9573.31))
	for k in 8:
		var x:=(k-3.5)*22.67
		var left:=(-11.082 if k>0 else -2.84)+x
		var right:=(11.082 if k<7 else 2.84)+x
		var len:=right-left
		var centre:=(left+right)*.5
		var a:=_train_ring(left,1.,1.)
		var b:=_train_ring(right,1.,1.)
		_join_body(g,a,b,.0)
		for side:float in [-1.,1.]:
			var z:=side*1.661
			for j in range(ceili(len/1.71)):
				g.box("train_white",Vector3(.233,.996,.033),Vector3(left+j*1.71,2.316,z))
			for end in [-1.,1.]:
				var x0:float=centre+end*(len*.5-1.26)
				g.box("rail_concrete",Vector3(1.17,2.584,.043),Vector3(x0,1.819,z+side*.024))
				g.box("train_white",Vector3(1.106,2.531,.062),Vector3(x0,1.819,z+side*.035))
				g.box("glass_deep",Vector3(.661,.883,.041),Vector3(x0,2.29,z+side*.072))
				g.cyl("black_iron",.419,.419,.263,Vector3(x0,.441,side*1.18),11,0.,PI*.5)
			g.box("yq_red",Vector3(len,.163,.038),Vector3(centre,1.587,z))
		g.box("steel_gray",Vector3(len-3.8,.69,2.247),Vector3(centre,.625,0))
		if k<7:g.box("black_iron",Vector3(.553,2.689,2.913),Vector3(right+.245,2.13,0))
		if k==0 or k==7:
			var dir:=-1. if k==0 else 1.
			var edge:=left if k==0 else right
			var prev:=a if k==0 else b
			for j in range(1,18):
				var t:=j/17.
				var size:=sqrt(maxf(0.,1.-t*t))*.94+.06
				var h:=.123+.877*(1.-smoothstep(.12,1.066,t))
				var q:=_train_ring(edge+dir*8.243*t,size,h)
				_join_body(g,prev if dir>0 else q,q if dir>0 else prev,t)
				prev=q
			for side in [-1.,1.]:
				g.sphere("lamp_glass",.144,Vector3(edge+dir*7.56,1.33,side*.636),.61,8,5)
	g.pop()
	g.commit(w.buildings_root,"YanqingPlatform")

static func _train_ring(x:float,width:float,h:float)->PackedVector3Array:
	var result:=PackedVector3Array()
	for p in [Vector2(-1.21,.445),Vector2(-1.58,.913),Vector2(-1.661,1.82),Vector2(-1.661,2.815),Vector2(-1.603,3.312),Vector2(-1.311,3.681),Vector2(-.88,3.818),Vector2(.0,3.881),Vector2(.88,3.818),Vector2(1.311,3.681),Vector2(1.603,3.312),Vector2(1.661,2.815),Vector2(1.661,1.82),Vector2(1.58,.913),Vector2(1.21,.445)]:
		result.append(Vector3(x,1.12+(p.y-1.12)*h,p.x*width))
	return result

static func _join_body(g:Geo,a:PackedVector3Array,b:PackedVector3Array,t:float)->void:
	for i in a.size():
		var j:=(i+1)%a.size()
		var glass:=(i==2 or i==11) and t<.56 or (t>.235 and t<.651 and i>2 and i<11)
		g.quad("glass_deep" if glass else "train_white",a[i],b[i],b[j],a[j])


# Semi-circular China Pavilion. The bronze brackets, curtain wall, roof ribs,
# planted terraces and collision sections all follow the same radial grid.
const CHINA:=Vector2(-6672.,-9804.)
const INTL:=Vector2(-6443.,-9890.)
static func _polar(c:Vector2,r:float,t:float,y:float=0.)->Vector3:
	return Vector3(c.x+r*sin(t),y,c.y-r*cos(t))

static func _roof(t:float,v:float)->Vector3:
	var end:=pow(absf(t)/1.289,1.41)
	var y:=6.298+13.6*(1.-end)+1.61*cos(t*5.19)+2.68*pow(1.-v,3.)+2.17*v*v
	return _polar(CHINA,59.8+v*38.6,t,y-v*.66)

static func _expo(w:CampusWorld)->void:
	var g:=_geo(w)
	_pave(w,g,Vector2(-6672.,-9833.),Vector2(124.,91.))
	_pave(w,g,Vector2(-6443.,-9861.),Vector2(143.82,141.28),"path_light",.038)
	_pave(w,g,Vector2(-6443.,-9792.),Vector2(84.,28.16),"plaza_light",.032)
	var kstep:=2.*1.289/128.
	for j in range(-64,64):
		var t:=j*kstep
		var u:=t+kstep
		for k in 10:
			var v:=k*.1
			var a:=_roof(t,v)
			var b:=_roof(u,v)
			var c:=_roof(u,v+.1)
			var d:=_roof(t,v+.1)
			# Radial standing seams and independent timber battens continue around
			# the turn. Ends of the fascia sweep up at both eaves.
			g.quad("yq_gold" if j%6 else "yq_amber",a,d,c,b)
			g.quad("yq_soffit",a-UP*.994,b-UP*.994,c-UP*.994,d-UP*.994)
			g.cyl_between("yq_gold",a+UP*.055,d+UP*.055,.094,6)
			g.cyl_between("yq_bronze",a-UP*1.114,d-UP*1.114,.136,7)
			if j%4==0:g.cyl_between("lamp_glass",a-UP*1.248,d-UP*1.248,.049,6)
			if k==0 or k==9:
				var f:=a if k==0 else c
				var l:=b if k==0 else d
				g.quad("yq_amber",f,l,l-UP*1.026,f-UP*1.026)
				g.cyl_between("yq_gold",f,l,.143,7)
				g.cyl_between("yq_bronze",f-UP*.994,l-UP*.994,.14,7)
				g.cyl_between("lamp_glass",f-UP*.781,l-UP*.781,.068,6)
			if j==-64 or j==63:
				var f:=a if j<0 else b
				var l:=d if j<0 else c
				g.quad("yq_gold",f,l,l-UP*1.026,f-UP*1.026)
		var m:=t+kstep*.5
		var hi:=minf(_roof(t,.318).y,_roof(u,.318).y)-1.
		g.push_tr(_polar(CHINA,81.6,m),-m)
		var front:=71.1*kstep
		var back:=92.16*kstep
		g.box("bay_glass_cool" if j%4 else "glass_teal",Vector3(front+.016,hi,.178),Vector3(0,hi*.5,10.5))
		g.box("glass_soft",Vector3(back+.019,hi,.181),Vector3(0,hi*.5,-10.56))
		g.box("yq_bronze",Vector3(.107,hi,.317),Vector3(-front*.5,hi*.5,10.579))
		for i in range(1,int(hi/2.47)+1):g.box("yq_bronze",Vector3(front,.083,.112),Vector3(0,i*2.47,10.626))
		g.pop()
		if j%4==0:
			w._add_box_collider(ORIGIN+_polar(CHINA,81.6,t+kstep*2.,hi*.5),Vector3(back*4.+.19,hi,21.11),-t-kstep*2.)
			var p:=_polar(CHINA,65.19,t)
			var h:=_roof(t,.14).y-1.1
			g.cyl("yq_red",.501,.587,h,p,16)
			g.cyl("main_stone_dark",.695,.756,.652,p,14)
			w._add_cyl_collider(ORIGIN+p+UP*2.4,.566,4.8)
			for side:float in [-1.,1.]:
				g.cyl_between("yq_red",p+UP*h*.564,_roof(t+side*.038,.027)-UP*1.093,.289,9)
				g.cyl_between("yq_red",p+UP*h*.721,_roof(t+side*.031,.265)-UP*1.124,.258,9)
			if j%16==0:Shore._lantern(w,p+UP*(H+5.83),12.)
		# Stepped, planted retaining walls behind the building.
		for i in 4:
			var r:=92.19+(3-i)*5.35
			var h:=hi*(i+1)*.207
			var p:=_polar(CHINA,r+5.35,t,h)
			var q:=_polar(CHINA,r+5.35,u,h)
			var a:=_polar(CHINA,r,t,h)
			var b:=_polar(CHINA,r,u,h)
			g.quad("garden_hill",p,q,b,a)
			g.quad("main_stone",p,p-UP*h,q-UP*h,q)
			g.cyl_between("yq_soffit",p,q,.116,6)
			if j%3==0:
				var at:=_polar(CHINA,r+2.5,m,h)
				_tree(w,Vector2(at.x,at.z),"shrub",1.05,h)
		if j%4==0:
			var p:=_polar(CHINA,103.,t+kstep*2.)
			w._add_box_collider(ORIGIN+p+UP,Vector3(9.43,2.02,21.41),-t-kstep*2.)
	for side:float in [-1.,1.]:
		var t:=1.289*side
		for j in 13:
			var r:=71.12+j*1.63
			var h:=_roof(t,(r-59.8)/38.6).y-.96
			g.push_tr(_polar(CHINA,r,t),-t)
			g.box("glass_cool",Vector3(.221,h,1.649),Vector3(0,h*.5,0))
			g.box("yq_bronze",Vector3(.361,h,.081),Vector3(0,h*.5,.776))
			g.pop()
		for i in 4:
			var p:=Vector2(-6672.+side*46.,-9798.-i*13.)
			_tree(w,p,"ginkgo",1.49)
			_lamp(w,g,p+Vector2(side*2.62,1.44),true)
			w.planting.place(4,_v(p+Vector2(-side*2.29,0.),H+.04),2.11,-side*PI*.5,.81)
	for i in 18:
		var q:=_polar(CHINA,81.6,-1.22+i*.145)
		w._record_building(Rect2(q.x-10.,q.z-10.,20.,20.),Color("cc9250"),"中国馆")
	# Main entrance under the roof. The red columns frame a narrow suspended band.
	g.box("yq_bronze",Vector3(13.848,1.907,.229),Vector3(-6672,7.43,-9872.))
	g.box("bronze_gold",Vector3(14.106,.093,.286),Vector3(-6672,8.44,-9872.))
	for k in range(-3,4):
		g.box("yq_bronze",Vector3(.122,8.416,.226),Vector3(-6672.+2.18*k,4.22,-9872.))
		g.box("lamp_glass",Vector3(1.274,.067,.216),Vector3(-6672.+2.18*k,6.456,-9871.95))
	HdUtil.text(w,"中 国 馆    CHINA PAVILION",Vector3(-6672,H+7.411,-9871.866),.767,IVORY,.0,"serif_bold")
	for i in 2:
		var x:float=-6672.+(i-.5)*24.
		_people(w,Vector2(x,-9803.),Vector2(x,-9849.),8,3.11)
	_people(w,Vector2(-6706,-9851),Vector2(-6638,-9851),14,3.36)
	_people(w,Vector2(-6670,-9793),Vector2(-6670,-9864),8,2.26)
	_flowerbeds(w,g)
	g.commit(w.buildings_root,"ExpoChinaPavilion")
	_international(w)

# 94 interlocking white umbrella frames, arranged on a triangular lattice.
# Heights are sampled at the shared vertices so adjacent petals meet exactly.
static func _canopy(p:Vector2)->float:
	var d:=(p-INTL-Vector2(14.,-10.))/Vector2(88.,66.)
	return 17.76-5.6*d.length_squared()

static func _petal(c:Vector2,t:float,r:float,bend:float)->Vector3:
	var p:=c+Vector2(cos(t),sin(t))*r
	return _v(p,_canopy(p)-bend)

static func _international(w:CampusWorld)->void:
	var g:=_geo(w)
	const R:=6.82
	const DX:=11.81258
	const ROWS:=[5,8,10,12,12,12,12,10,8,5]
	for j in ROWS.size():
		var n:int=ROWS[j]
		for i in n:
			var p:=INTL+Vector2((i-(n-1.)*.5+(.25 if (j%2==1)!=(n%2==1) else -.25))*DX,(j-4.5)*R*1.5)
			var h:=_canopy(p)-2.13
			g.cyl("yq_ecru",.429,.391,h,_v(p),12)
			g.cyl("rail_concrete",.525,.579,.512,_v(p),12)
			w._add_cyl_collider(_v(p,H+2.28),.435,4.62)
			for k in 6:
				var a:=(k+.5)*TAU/6.
				var b:=a+TAU/6.
				var e:=_petal(p,a,R,.0)
				var f:=_petal(p,b,R,.0)
				var c:=_petal(p,a,.483,2.23)
				var d:=_petal(p,b,.483,2.23)
				var u:=_petal(p,a,R*.59,1.321)
				var v:=_petal(p,b,R*.59,1.321)
				var m:=(u+v)*.5-UP*.398
				var q:=(e+f)*.5-UP*.277
				g.tri("yq_ecru",c,m,d)
				g.tri("yq_ecru",c,u,m)
				g.tri("yq_ecru",d,m,v)
				g.quad("yq_ecru",u,e,q,m)
				g.quad("yq_ecru",m,q,f,v)
				g.cyl_between("yq_ecru",_v(p,h-2.561),u-UP*.205,.114,7)
				g.cyl_between("steel_gray",c-UP*.167,u-UP*.204,.102,7)
				g.cyl_between("steel_gray",u-UP*.204,e-UP*.176,.134,7)
				g.cyl_between("lamp_glass",c-UP*.312,e-UP*.224,.057,6)
				g.cyl_between("yq_ecru",e-UP*.086,q-UP*.082,.163,6)
				g.cyl_between("yq_ecru",q-UP*.082,f-UP*.086,.163,6)
			if (i+j)%3==0:Shore._lantern(w,_v(p,H+h-1.8),h*1.32)
	# Recessed glass core leaves a public colonnade on all sides.
	var c:=INTL+Vector2(.0,-3.)
	var extent:=Vector2(82.,50.)
	_block(w,c,extent,11.76,"国际馆","c5ccc5")
	g.box("roof_modern",Vector3(extent.x,.436,extent.y),_v(c,11.81))
	for side in [-1.,1.]:
		for k in 2:
			var n:=41 if k==0 else 25
			var delta:=Vector2(.0,25.*side) if k==0 else Vector2(41.*side,.0)
			g.push_tr(_v(c+delta),.0 if k==0 else PI*.5)
			g.box("bay_glass_cool",Vector3(2.*n,11.61,.147),Vector3(.0,5.81,.0))
			for j in n+1:g.box("yq_ecru",Vector3(.078,11.73,.258),Vector3(-n+j*2.,5.85,.0))
			for j in 4:g.box("steel_gray",Vector3(n*2.,.092,.194),Vector3(0,2.655*j+.41,0))
			g.pop()
	g.box("main_stone_dark",Vector3(16.96,1.35,.213),_v(c+Vector2(0,25.51),5.97))
	HdUtil.text(w,"国 际 馆   INTERNATIONAL PAVILION",_v(c+Vector2(0,25.64),H+5.97),.642,IVORY,.0)
	_people(w,Vector2(-6476,-9825),Vector2(-6409,-9825),12,3.27)
	for side in [-1.,1.]:
		_people(w,Vector2(-6443.+side*12.,-9798),Vector2(-6443.+side*12.,-9832),6,2.78)
		for j in 6:
			var x:float=-6443.+side*(30.+5.26*sin(j*.62))
			var z:=-9789.-j*5.68
			_tree(w,Vector2(x,z),"plane" if j%2 else "ginkgo",1.41)
			w.planting.scatter(x,z,3.77,2.82,72,H+.04,1.34)
			if j%2==0:w.planting.place(4,Vector3(x-side*5.,H+.035,z),2.07,-side*PI*.5,.811)
	_sign(w,g,Vector2(-6437.,-9791.),-.3,"↑  国际馆","中国馆 ←      夏都公园 →")
	g.commit(w.buildings_root,"ExpoInternationalPavilion")


# Dense, hand-shaped banks of garden flowers. Small multi-mesh tiles let the
# short stems and individual petals disappear together beyond the square.
static func _floret(w:CampusWorld,petals:String,seed:int)->ArrayMesh:
	var g:=Geo.new(w.mats.d)
	var stalk:="sedge"
	for i in 3:
		var t:=i*2.399+seed*.378
		var out:=Vector3(cos(t),0,sin(t))
		var stem:=out*(.135 if i else .03)
		var top:=stem+UP*(.418+.07*cos(i*2.3+seed))+out*.043
		g.cyl_between(stalk,stem,top,.005,4)
		for k in 4:
			var p:=stem.lerp(top,.16+.154*k)
			var a:=t+k*2.47
			var l:=Vector3(cos(a),0,sin(a))
			var cr:=l.cross(UP)*.026
			var mid:=p+l*.069+UP*.084
			var q:=p+l*.181+UP*.074
			g.quad(stalk,p,mid+cr,q,mid-cr)
		for k in 7:
			var a:=k*TAU/7.
			var dir:=Vector3(cos(a),.187+sin(k*4.62)*.102,sin(a))
			var right:=dir.cross(UP)*.026
			var m:=top+dir*.057
			g.quad(petals,top,m-right,top+dir*.086,m+right)
		g.cyl("flower_gold",.023,.023,.014,top,6)
	return g.to_mesh()

static func _flowerbeds(w:CampusWorld,g:Geo)->void:
	var colors:=["yq_cherry","yq_pink","flower_gold","yq_lilac","flower_white"]
	var batches:={}
	for side:float in [-1.,1.]:
		# Two sinuous beds framing the formal avenue, split at the crosswalk.
		for bed in 2:
			var last:=Vector3.ZERO
			var last_d:=Vector3.ZERO
			var length:=48.6 if bed==0 else 49.3
			var width:=2.44 if bed==0 else 4.037
			for j in 49:
				var t:=j/48.
				var angle:=t*PI
				var x:float=-6672.+side*(7.78+bed*10.+(1.-cos(angle))*1.87+sin(angle*1.8)*1.77)
				var z:float=-9794.-length*t
				var p:=Vector3(x,.201,z)
				var d:=Vector3(width*(.73+.46*sin(angle)),0,0)
				if j:
					g.quad("garden_hill",p-d,p+d,last+last_d,last-last_d)
					for k in [-1.,1.]:
						var a:Vector3=last+last_d*k
						var b:Vector3=p+d*k
						g.quad("main_stone",a-UP*.18,a,b,b-UP*.18)
						g.cyl_between("white_stone",a,b,.078,6)
				for q in ceili(9.33*d.x):
					var r:=rng.randf_range(-.963,.963)
					var fv:=p+d*r+Vector3(.0,H,rng.randf_range(-.36,.36))
					var color:=clampi(floori((1.+r)*2.5),0,4)
					if bed:color=(color+2)%5
					var key:=Vector3i(color,floori(fv.x/25.),floori(fv.z/25.))
					if not batches.has(key):batches[key]=[]
					var size:=rng.randf_range(.787,1.16)
					var b:=Basis(UP,rng.randf_range(-PI,PI)).scaled(Vector3(1.,1.-.32*absf(r),1.)*size)
					batches[key].append(Transform3D(b,fv))
				if j%2==0:w.planting.place(2,p+UP*H,rng.randf_range(.57,1.15))
				last=p
				last_d=d
			for delta:float in [-1.,1.]:
				var p:=last+last_d*delta
				w.planting.pot(p.x,p.z-1.,H+.053,1.22)
	var meshes:=[]
	for i in colors.size():meshes.append(_floret(w,colors[i],i))
	for key in batches:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=meshes[key.x]
		mm.instance_count=batches[key].size()
		for j in mm.instance_count:mm.set_instance_transform(j,batches[key][j])
		var mi:=MultiMeshInstance3D.new()
		mi.name="ExpoFlowerBed"
		mi.multimesh=mm
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end=98.
		mi.visibility_range_end_margin=14.
		w.props_root.add_child(mi)
	# Low, warm stone plinth with individual characters, set into the parterre.
	var p:=Vector3(-6661.26,.814,-9830.36)
	g.box("main_stone_dark",Vector3(7.481,1.562,.637),p)
	g.box("bronze_gold",Vector3(7.42,.045,.683),p-UP*.598)
	w._add_box_collider(ORIGIN+p,Vector3(7.481,1.562,.637))
	HdUtil.text(w,"北 京 世 园 公 园",ORIGIN+p+Vector3(0,.219,.324),.593,Color("f2db98"),.0,"serif_bold")
	HdUtil.text(w,"BEIJING   EXPO   PARK",ORIGIN+p+Vector3(0,-.285,.324),.166,IVORY,.0)


static func _parks(w:CampusWorld)->void:
	_pagoda(w)
	_tiantian(w)
	_xiadu(w)

# Guichuan Pagoda is a nine-storey, octagonal colonnade. Each hip has a
# raised corner, a pendant bell and a separate ceramic ridge. Eight chains
# lead from the last roof to the 9 m bronze finial above it.
static func _eave(a:float,r:float,y:float,t:float,v:float,cap:bool)->Vector3:
	var radius:=lerpf(r,.066 if cap else r-3.93,v)
	var h:=y+(.325*v+.675*v*v)*(4.29 if cap else 1.56)+.668*pow(absf(t),3.1)*(1.-v)
	var x:=radius*sin(PI/8.)*t
	var z:=radius*cos(PI/8.)
	return Basis(UP,a)*Vector3(x,h,z)

static func _pagoda(w:CampusWorld)->void:
	var g:=_geo(w)
	g.push_tr(_v(GUI))
	g.disc("plaza_light",Vector2.ZERO,Vector2(23.91,23.91),.069,.11,64)
	for i in 9:
		var radius:=15.44-i*.377
		g.disc("pale_stone" if i%2 else "main_stone",Vector2.ZERO,Vector2(radius,radius),.222+i*.148,.22,32)
	w._add_cyl_collider(_v(GUI,H+.711),12.44,1.384)
	for k in 4:
		var ang:=k*PI*.5
		var p:=Basis(UP,ang)*Vector3(0,.689,13.936)
		w._add_box_collider(_v(GUI,H)+p,Vector3(5.91,.148,3.97),ang,.355)
		w._add_box_collider(_v(GUI,H)+Basis(UP,ang)*Vector3(0,3.98,5.98),Vector3(6.,6.31,1.68),ang)
	w._add_cyl_collider(_v(GUI,H+20.),6.54,40.)
	w._record_building(Rect2(GUI-Vector2(10.,10.),Vector2(20.,20.)),Color("bd8343"),"妫川宝塔")
	occupied.append(Rect2(GUI-Vector2(25.,25.),Vector2(50.,50.)))
	for i in 9:
		var base:=1.411+i*4.38
		var radius:=8.49-i*.327
		var h:=base+4.166
		var cap:=i==8
		g.cyl("pale_stone",radius+1.56,radius+1.53,.363,UP*base,8,PI/8.)
		g.cyl("yq_red",radius-1.461,radius-1.461,4.23,UP*(base+.158),8,PI/8.)
		for k in 8:
			var angle:=k*PI*.25
			var edge:=radius*cos(PI/8.)
			var wing:=radius*sin(PI/8.)
			g.push_tr(UP*base,angle)
			g.box("beam_painted",Vector3(wing*2.3,.476,.412),Vector3(0,3.97,edge))
			g.box("bronze_gold",Vector3(wing*2.3,.055,.424),Vector3(0,3.796,edge))
			var inner:=edge-1.291
			g.box("wood_dark",Vector3(wing*.982,2.691,.315),Vector3(.0,1.817,inner))
			g.box("glass_warm",Vector3(wing*.817,2.237,.139),Vector3(.0,1.93,inner+.146))
			for dx in [-.27,.0,.27]:g.box("yq_red",Vector3(.091,2.646,.136),Vector3(dx*wing,1.906,inner+.202))
			for z in [1.154,2.31,2.83]:g.box("wood_dark",Vector3(.77*wing,.093,.167),Vector3(0,z,inner+.241))
			g.cyl("yq_red",.206,.236,3.85,Vector3(wing,.263,edge),11)
			for y in [.404,3.48]:g.cyl("bronze_gold",.253,.251,.162,Vector3(wing,y,edge),10)
			for j in range(-1,2):
				g.cyl_between("beam_painted",Vector3(wing,3.243,edge),Vector3(wing+j*.533,4.027,edge+.598),.134,7)
			if i or k%2:
				var size:=wing+.48
				g.box("pale_stone",Vector3(size*2.,.444,.123),Vector3(0,.649,edge+1.16))
				g.box("white_stone",Vector3(size*2.,.091,.162),Vector3(0,1.232,edge+1.16))
				for j in range(-2,3):
					g.cyl("pale_stone",.077,.081,.977,Vector3(j*size*.496,.363,edge+1.16),7)
			g.pop()
			if i==0:
				w._add_cyl_collider(_v(GUI,H+3.282)+Basis(UP,angle)*Vector3(wing,0,edge),.235,4.41)
				if k%2==0:Shore._lantern(w,_v(GUI,H+4.961)+Basis(UP,angle)*Vector3(0,0,edge+1.03),8.5)
			for j in range(-5,5):
				var t:=j/5.
				for m in 4:
					var v:=m*.25
					var a:=_eave(angle,radius+2.39,h,t,v,cap)
					var b:=_eave(angle,radius+2.39,h,t+.2,v,cap)
					var c:=_eave(angle,radius+2.39,h,t+.2,v+.25,cap)
					var d:=_eave(angle,radius+2.39,h,t,v+.25,cap)
					g.quad("yq_gold",a,d,c,b)
					if m==0:
						g.quad("yq_amber",a,b,b-UP*.238,a-UP*.238)
						g.cyl_between("lamp_glass",a-UP*.246,b-UP*.246,.043,6)
					if j==-5:g.cyl_between("yq_amber",a,d,.136,8)
					elif j%2==0:g.cyl_between("yq_gold",a,d,.054,5)
			var p:=_eave(angle,radius+2.39,h,-1.,.0,cap)
			g.cyl("wood_dark",.024,.024,.492,p-UP*.477,6)
			g.cyl("bronze_gold",.064,.162,.214,p-UP*.661,9)
			if cap:
				var a:=UP*50.51
				var mid:=(a+p)*.5-UP*1.27
				g.cyl_between("yq_bronze",a,mid,.044,6)
				g.cyl_between("yq_bronze",mid,p,.044,6)
				for n in 7:g.sphere("bronze_gold",.089,mid.lerp(p,n/7.),1.14,7,4)
	g.cyl("bronze_gold",.147,1.025,8.839,UP*44.85,18)
	g.sphere("bronze_gold",1.078,UP*46.16,.777,16,9)
	for j in 7:g.cyl("bronze_gold",.932-j*.068,1.097-j*.068,.224,UP*(47.321+j*.521),17)
	g.sphere("bronze_gold",.544,UP*52.41,1.34,12,9)
	g.sphere("bronze_gold",.316,UP*53.217,1.59,11,8)
	g.pop()
	for side in [-1.,1.]:
		for j in range(-3,4):
			var p:=GUI+Vector2(side*26.42,j*6.31)
			_tree(w,p,"pine" if j%2 else "ginkgo",1.02)
			w.planting.scatter(p.x,p.y,2.33,2.21,61,H+.024,1.37)
		_lamp(w,g,GUI+Vector2(side*10.42,15.8),true)
		_people(w,GUI+Vector2(side*15.,17.78),GUI+Vector2(side*15.,-16.1),4,1.09)
	_sign(w,g,GUI+Vector2(-5.7,20.),.32,"妫 川 宝 塔","夏都公园 · 东湖")
	g.commit(w.buildings_root,"GuichuanPagoda")

# A gently graded, independently collidable garden hill. The path across the
# south approach continues up to Yongning Pavilion, a 27.6 m two-eave hall.
const SUMMIT:=14.3
static func _slope(r:float)->float:
	return SUMMIT*(1.-smoothstep(23.5,54.,r))
static func _tiantian(w:CampusWorld)->void:
	var hill:=_geo(w)
	const K:=88
	for j in K:
		var a:=j*TAU/K
		var b:=(j+1)*TAU/K
		var in0:=_polar(YONGNING,23.5,a,SUMMIT)
		var in1:=_polar(YONGNING,23.5,b,SUMMIT)
		hill.tri("plaza_light",_v(YONGNING,SUMMIT),in0,in1)
		for i in range(1,19):
			var r:=lerpf(23.5,54.,float(i)/18.)
			var h:=_slope(r)
			var out0:=_polar(YONGNING,r,a,h)
			var out1:=_polar(YONGNING,r,b,h)
			hill.quad("garden_hill",in0,out0,out1,in1)
			if i%4==1 and absf(sin(a))>.128:
				if j%3==0:
					_tree(w,Vector2(out0.x,out0.z),"ginkgo" if i==17 else "shrub",1.06,h-.21)
				for k in 4:
					var p:=out0.lerp(out1,rng.randf())+UP*(H-.06)
					w.planting.place(2 if k%2 else 1,p,rng.randf_range(.84,1.35))
			in0=out0
			in1=out1
	var mesh:=hill.commit(w.buildings_root,"TiantianHill")
	var body:=StaticBody3D.new()
	var hit:=CollisionShape3D.new()
	hit.shape=mesh.mesh.create_trimesh_shape()
	body.add_child(hit)
	w.colliders_root.add_child(body)
	occupied.append(Rect2(YONGNING-Vector2(56,56),Vector2(112,112)))
	var g:=_geo(w)
	var x:=YONGNING.x
	var z:=YONGNING.y
	for side:float in [-1.,1.]:
		var z0:=z+side*23.5
		for i in 18:
			var r0:=23.5+i*30.5/18.
			var r1:=r0+30.5/18.
			var h0:=_slope(r0)+.104
			var h1:=_slope(r1)+.104
			var a:=Vector3(x,h0,z+side*r0)
			var b:=Vector3(x,h1,z+side*r1)
			var dx:=Vector3.RIGHT*3.638
			if side<0.:g.quad("path_light",b-dx,b+dx,a+dx,a-dx)
			else:g.quad("path_light",a-dx,a+dx,b+dx,b-dx)
			for q in [-1.,1.]:
				g.cyl_between("main_stone",a+dx*q,b+dx*q,.163,7)
				g.cyl_between("yq_bronze",a+dx*q+UP*.977,b+dx*q+UP*.977,.073,7)
				g.cyl("main_stone",.089,.106,1.084,a+dx*q,8)
				if i%6==0:g.cyl("lamp_glass",.121,.121,.177,a+dx*q+UP*1.053,8)
		if side>0.:
			_pave(w,g,Vector2(x,z+56.74),Vector2(7.28,6.12),"path_light",.042)
			w.map_data.paths.append({"rect":Rect2(x-3.6,z0,7.2,30.6),"kind":"path"})
		else:
			_lane(w,g,[Vector2(x,z-54.),_bank_point(x)],4.76)
			w.map_data.paths.append({"rect":Rect2(x-3.6,z0-30.6,7.2,30.6),"kind":"path"})
	g.push_tr(_v(YONGNING,SUMMIT))
	for tier in 2:
		var half:=8.92 if tier==0 else 6.61
		var base:=tier*10.06
		var hi:=9.27 if tier==0 else 9.6
		g.box("yq_red",Vector3(half*1.73,hi+1.15,half*1.73),UP*(base+hi*.5+.21))
		for k in 4:
			g.push_tr(UP*base,k*PI*.5)
			g.box("beam_painted",Vector3(2.16*half,.881,.783),Vector3(0,hi-.549,half))
			g.box("bronze_gold",Vector3(2.19*half,.079,.836),Vector3(0,hi-.928,half))
			if tier:Arch.balustrade(g,Vector3(-half,1.52,half+.52),Vector3(half,1.52,half+.52),"cinnabar",1.12,2.09,false)
			for j in range(-3,4):
				var dx:=j*half/3.
				g.cyl("yq_red",.245,.349,hi,Vector3(dx,0,half),13)
				g.cyl("white_stone",.435,.463,.812,Vector3(dx,0,half),12)
				for l in [-1.,1.]:g.cyl_between("beam_painted",Vector3(dx,hi-1.739,half),Vector3(dx+l*.73,hi-.273,half+1.51),.18,7)
				if j==3:continue
				var mid:=dx+half/6.
				var extent:=half/3.-.357
				g.box("wood_dark",Vector3(extent,5.42,.164),Vector3(mid,4.211,half*.874))
				g.box("glass_bronze",Vector3(extent-.211,4.21,.179),Vector3(mid,4.53,half*.885))
				for bar in range(-2,3):
					g.box("cinnabar",Vector3(.101,4.68,.116),Vector3(mid+bar*extent*.176,4.541,half*.906))
				for y in [2.77,4.91,5.91]:g.box("cinnabar",Vector3(extent,.133,.143),Vector3(mid,y,half*.909))
			g.pop()
		Arch.chinese_roof(g,half,base+hi,6.713 if tier else 3.897,"yq_glaze","bronze_gold",2.43,1.408,tier==1)
	for a in [-1.,1.]:
		for b in [-1.,1.]:
			Arch.pavilion(g,a*13.425,b*13.425,.076,2.093,3.91,2.103,"cinnabar","yq_glaze","bronze_gold",.874,.65,false)
			Shore._lantern(w,_v(YONGNING,H+SUMMIT+3.482)+Vector3(a*13.425,0,b*13.425),12.9)
	for k in 4:
		g.push_tr(Vector3.ZERO,k*PI*.5)
		for a in [-1.,1.]:
			Arch.balustrade(g,Vector3(3.87*a,.0,18.551),Vector3(12.8*a,.0,18.551),"white_stone",1.04,1.68,true)
		g.pop()
	g.pop()
	w._add_box_collider(_v(YONGNING,H+SUMMIT+8.),Vector3(18.41,16.63,18.41))
	w._record_building(Rect2(YONGNING-Vector2(9.,9.),Vector2(18.,18.)),Color("658878"),"永宁阁")
	for side in [-1.,1.]:
		var yaw:=.0 if side>0 else PI
		var p:=Vector3(x,H+SUMMIT+7.022,z+side*9.461)
		Shore._lantern(w,p+Vector3(0,0,side*2.),12.25)
		Shore._lantern(w,Vector3(x+side*9.145,H+SUMMIT+14.42,z),13.14)
		g.box("wood_dark",Vector3(4.682,1.557,.177),p-ORIGIN)
		HdUtil.text(w,"永 宁 阁",p+Vector3(0,0,side*.097),1.041,Color("ffe495"),yaw,"serif_bold")
	_sign(w,g,Vector2(x-5.,z+55.8),.24,"天田山  ·  永宁阁","山顶观景台  ↑")
	g.commit(w.buildings_root,"YongningPavilion")


const LOOKOUT:=-6088.
static func _xiadu(w:CampusWorld)->void:
	var g:=_geo(w)
	var origin:=Vector2(-6257,-10105)
	_pave(w,g,origin+Vector2(8.,4.),Vector2(48.,31.),"plaza_light",.034)
	_lane(w,g,[origin,Vector2(-6249.,-10116.),_bank_point(-6246.)],5.31)
	var sign:=Vector2(-6241.78,-10115.841)
	var ang:=-.942
	var p:=_v(sign,1.193)
	g.push_tr(_v(sign),ang)
	g.box("main_stone_dark",Vector3(6.236,1.92,.723),Vector3(0,1.194,.0))
	g.box("pale_stone",Vector3(6.529,.234,.923),Vector3(0,.217,.0))
	g.box("bronze_gold",Vector3(.066,1.183,.144),Vector3(2.753,1.206,.324))
	g.pop()
	w._add_box_collider(p+ORIGIN,Vector3(6.31,2.22,.811),ang)
	var frame:=Basis(UP,ang)
	HdUtil.text(w,"夏 都 公 园",p+ORIGIN+frame*Vector3(0,.141,.372),.819,Color("f7dec4"),ang,"serif_bold")
	HdUtil.text(w,"X I A D U    P A R K",p+ORIGIN+frame*Vector3(0,-.49,.372),.188,IVORY,ang)
	for j in 203:
		var q:=p+frame*Vector3(rng.randf_range(-3.71,3.71),.0,rng.randf_range(-1.27,1.62))
		q.y=H+.046
		w.planting.place(2 if j%4==0 else 0,q,rng.randf_range(.412,.823))
	for d in [Vector2(-4.29,-3.31),Vector2(1.37,4.51),Vector2(3.35,-1.76)]:
		w.planting.place(6,_v(sign+d,H-.154),rng.randf_range(2.26,3.15),-.53,.84)
		_tree(w,sign+d+Vector2(1.21,-.79),"shrub",1.34)
	for a in [Vector2(-6236,-10114),Vector2(-6268,-10122),Vector2(-6279,-10113),Vector2(-6268,-10092),Vector2(-6232,-10097)]:
		_tree(w,a,"willow" if a.y< -10108. else "ginkgo",1.31)
		w.planting.scatter(a.x,a.y,3.16,2.174,78,H+.039,1.233)
		_lamp(w,g,a+Vector2(2.28,.0),true,4.13)
	Shore._lantern(w,_v(sign,H+2.66)+frame*Vector3(0,0,1.19),8.47)
	for side:float in [-1.,1.]:
		for j in 6:
			var x:float=-6257.+side*8.15
			var z:float=-10019.-j*12.46
			_tree(w,Vector2(x,z),"plane" if j%2 else "ginkgo",1.28)
			w.planting.place(4,Vector3(x-side*2.412,H+.064,z-2.36),2.01,-side*PI*.5,.798)
			if j%2==0:_lamp(w,g,Vector2(x-side*2.911,z+1.347),true)
	_people(w,Vector2(-6257,-10016),Vector2(-6257,-10098),11,1.711)
	_people(w,Vector2(-6251,-10105),Vector2(-6206,-10105),7,1.58)
	# Timber boardwalk with sheltered, unobstructed views down East Lake.
	var z1:=_banks(LOOKOUT).y+8.7
	const Z2:=-10171.
	var run:=z1-Z2
	var end:=Vector3(LOOKOUT,.163,Z2)
	g.box("wood_dark",Vector3(6.23,.279,run),end+Vector3(0,-.127,run*.5))
	for j in ceili(run/.23):
		g.box("wood_mid" if j%7 else "cp_timber",Vector3(6.211,.067,.224),end+Vector3(0,.025,j*.23+.111))
	w._add_box_collider(ORIGIN+end+Vector3(0,-.056,run*.5),Vector3(6.22,.227,run))
	w._add_ramp(ORIGIN,LOOKOUT,6.24,z1,.221,z1+3.21,.0)
	for side:float in [-1.,1.]:
		_handrail(w,g,end+Vector3(side*3.,0,run),end+Vector3(side*3.,0,0))
		_handrail(w,g,end+Vector3(side*3.,0,0),end+Vector3(side*14.,0,0))
		_handrail(w,g,end+Vector3(side*14.,0,0),end+Vector3(side*14.,0,-9.7))
		_lamp(w,g,Vector2(LOOKOUT+side*13.71,Z2-9.37),true,4.75,.222)
		_lamp(w,g,Vector2(LOOKOUT+side*3.,Z2+11.51),true,4.75,.222)
		for k in 3:
			var bench:=Vector3(LOOKOUT+side*(5.33+k*2.47),H+.223,Z2-1.17)
			w.planting.place(4,bench,1.871,PI,.794)
	Shore._lantern(w,ORIGIN+end+Vector3(4.11,2.938,-4.363),11.61)
	_handrail(w,g,end+Vector3(14.,0,-9.7),end+Vector3(-14.,0,-9.7))
	g.box("wood_dark",Vector3(28.,.263,9.7),end+Vector3(0,-.136,-4.85))
	for j in 112:g.box("wood_mid" if j%11 else "cp_timber",Vector3(.241,.067,9.7),end+Vector3(-13.875+j*.25,.025,-4.85))
	w._add_box_collider(ORIGIN+end+Vector3(0,-.06,-4.85),Vector3(28.,.234,9.7))
	w.map_data.paths.append({"rect":Rect2(LOOKOUT-14.,Z2-9.7,28.,9.7),"kind":"plaza"})
	w.map_data.paths.append({"rect":Rect2(LOOKOUT-3.,Z2,6.,run+6.),"kind":"path"})
	w.map_data.cycleways.append(PackedVector2Array([_bank_point(LOOKOUT),Vector2(LOOKOUT,Z2-4.85)]))
	_people(w,Vector2(LOOKOUT+1.36,z1-1.),Vector2(LOOKOUT+1.36,Z2-4.),5,.88,.223)
	_sign(w,g,Vector2(LOOKOUT+5.02,z1+1.),-.439,"东湖 · 观景栈道","← 夏都大桥    妫川宝塔 →")
	# Evening crowds on the promenade, leaving the direct cycling route clear.
	_people(w,Vector2(-6192,-10125),Vector2(-6251,-10126),7,1.02)
	g.commit(w.props_root,"XiaduPark")

static func _handrail(w:CampusWorld,g:Geo,a:Vector3,b:Vector3)->void:
	var count:=ceili(a.distance_to(b)/1.673)
	for j in count+1:
		var p:=a.lerp(b,float(j)/count)
		g.box("wood_dark",Vector3(.133,1.288,.133),p+UP*.616)
		if j%4==0:g.box("lamp_glass",Vector3(.155,.073,.155),p+UP*1.263)
	for h in [.287,.515,.731,.946,1.118]:
		g.cyl_between("wood_mid" if h>1. else "steel_gray",a+UP*h,b+UP*h,.076 if h>1. else .021,7)
	var size:=(b-a).abs()
	w._add_box_collider(ORIGIN+a.lerp(b,.5)+UP*.61,size+Vector3(.157,1.239,.157))

static func _town(w:CampusWorld,north)->void:
	# Seed trees in clusters, avoiding court footprints, river approaches and
	# all main roads. Small groups can then be replaced with urban plots.
	var f:=FastNoiseLite.new()
	f.frequency=.025
	f.seed=55917
	for j in 3196:
		var x:=rng.randf_range(-6955.,-5638.)
		var z:=rng.randf_range(-10579.,-9536.)
		var p:=Vector2(x,z)
		if north.road_distance(x,z)<8.13:continue
		var e:=_banks(x)
		if z>e.x-23. and z<e.y+24.:continue
		if x> -6401. and x< -6142. and z< -10017. and z> -10337.:continue
		if x> -6454. and x< -6058. and z> -9693.:continue
		if x> -6795. and x< -6344. and z> -9949. and z< -9784.:continue
		if f.get_noise_2d(x,z)<-.22:continue
		var free:=true
		for r in occupied:
			if r.has_point(p):
				free=false
				break
		if free:
			_tree(w,p,["plane","plane","shrub","autumn","ginkgo","pine","poplar"][j%7],rng.randf_range(.81,1.49))


# All activity is baked as conventional Godot animation tracks. The world
# already runs elliptical boat routes. Its orbit datum is at 10 cm, so these
# use a nested local node for the height of the Yanqing basin and wing beats.
static func _orbit(w:CampusWorld,name:String,centre:Vector2,span:Vector2,t:float,speed:float,h:float=.0)->Node3D:
	var boat:=Node3D.new()
	boat.name=name
	var angle:=Vector2(cos(t),sin(t))
	boat.position=_v(centre+angle*span,.103)
	boat.rotation.y=atan2(-sin(t)*span.x,cos(t)*span.y)
	var body:=Node3D.new()
	body.name="Model"
	body.position=UP*(H+h)
	boat.add_child(body)
	w.props_root.add_child(boat)
	w.vehicles.append({"node":boat,"kind":"orbit","center":centre,"radii":span,"ang":t,"speed":speed/maxf(span.x,span.y)})
	return body

static func _player(parent:Node3D,animation:Animation,tag:String)->void:
	var lib:=AnimationLibrary.new()
	animation.loop_mode=Animation.LOOP_LINEAR
	lib.add_animation(tag,animation)
	var player:=AnimationPlayer.new()
	player.name="AnimationPlayer"
	player.add_animation_library("",lib)
	player.autoplay=tag
	parent.add_child(player)
	player.play(tag)

static func _key(anim:Animation,node:String,t:float,pose:Transform3D)->void:
	var path:=NodePath(node)
	var rt:=anim.find_track(path,Animation.TYPE_ROTATION_3D)
	var pt:=anim.find_track(path,Animation.TYPE_POSITION_3D)
	if rt<0:
		rt=anim.add_track(Animation.TYPE_ROTATION_3D)
		pt=anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(rt,path)
		anim.track_set_path(pt,path)
	anim.rotation_track_insert_key(rt,t,pose.basis.get_rotation_quaternion())
	anim.position_track_insert_key(pt,t,pose.origin)

static func _river_life(w:CampusWorld)->void:
	# Separate routes on either side of the bridge leave the piers and the
	# fountain clear. The blade, wrist and elbow positions share a stroke clock.
	for spec in [[-6001.,-10197.,61.,42.,2.77,2.43],[-6001.,-10197.,61.,42.,-.41,2.43],[-6139.,-10207.,34.,38.,1.02,1.92],[-6375.,-10194.,59.,37.,1.33,2.22],[-6375.,-10194.,59.,37.,4.71,2.22]]:
		var body:=_orbit(w,"GuiPaddler",Vector2(spec[0],spec[1]),Vector2(spec[2],spec[3]),spec[4],spec[5])
		_kayak(w,body,spec[4])
	for spec in [[-6107.,-10203.,184.,54.,2.3,8.21,9.84],[-6508.,-10193.,139.,51.,-.32,7.69,8.91]]:
		var group:=_orbit(w,"GuiEgrets",Vector2(spec[0],spec[1]),Vector2(spec[2],spec[3]),spec[4],spec[5],spec[6])
		_flock(w,group)
	for spec in [[-6050.,-10199.,19.,10.],[-6250.,-10158.,23.,5.],[-6420.,-10194.,21.,16.],[-5869.,-10213.,17.,8.]]:
		var group:=_orbit(w,"GuiMallards",Vector2(spec[0],spec[1]),Vector2(spec[2],spec[3]),rng.randf_range(.0,TAU),.549)
		var g:=Geo.new(w.mats.d)
		g.push_tr(UP*(-.098))
		for i in 8:
			var p:=Vector2(rng.randf_range(-1.911,1.93),-i*rng.randf_range(.622,.861))
			Shore._duck(g,p,rng.randf_range(-.469,.366),i%3==0)
		var m:=g.commit(group,"Mallards",false)
		m.visibility_range_end=173.
		m.visibility_range_end_margin=15.

static func _kayak(w:CampusWorld,body:Node3D,phase:float)->void:
	var g:=Geo.new(w.mats.d)
	var color:="yq_coral" if phase>1.2 else "yq_ocean"
	var old:=PackedVector3Array()
	for j in range(-18,19):
		var t:=j/18.
		var z:=t*2.38
		var s:=.096+.904*(1.-pow(absf(t),2.091))
		var lift:=.191*pow(absf(t),3.)
		var points:=PackedVector3Array()
		for angle in 16:
			var a:=angle*TAU/16.
			points.append(Vector3(.386*cos(a)*s,.023+lift+.193*sin(a)*s,z))
		if j> -18:
			for i in 16:
				var k:=(i+1)%16
				g.quad(color if i<8 else "train_white",old[i],old[k],points[k],points[i])
		if absf(j)==18:
			for i in 16:g.tri(color,points[i],points[(i+1)%16],Vector3(0,.191,z))
		old=points
	g.disc("cloth_black",Vector2(.0,.146),Vector2(.256,.544),.231,.097,21)
	g.sphere("cloth_navy",.199,Vector3(.0,.279,.018),.621,12,7)
	for knee in [-1.,1.]:
		g.cyl_between("cloth_navy",Vector3(.108*knee,.283,.0),Vector3(.117*knee,.223,.417),.074,9)
	for side:float in [-1.,1.]:
		for k in 4:
			g.cyl_between("black_iron",Vector3(side*.261,.217,.87+k*.164),Vector3(-side*.242,.215,1.026+k*.164),.012,5)
		# Narrow irregular V-shaped wake, fading into disconnected foam.
		for j in 21:
			var a:=j/21.
			var b:=(j+1)/21.
			var x0:=side*(.362+.628*pow(a,1.371))
			var x1:=side*(.362+.628*pow(b,1.371))
			var p:=Vector3(x0,.032,.31-a*5.141)
			var q:=Vector3(x1,.033,.31-b*5.141)
			if j<13 or j%3!=0:
				var spread:=Vector3(side*.058*(1.-a)*rng.randf_range(.77,2.33),.0,.0)
				g.quad("yq_wake",p,q,q+spread,p+spread)
	var hull:=g.commit(body,"Kayak",true)
	hull.visibility_range_end=306.
	var torso:=Geo.new(w.mats.d)
	var shirt:="cloth_navy" if phase>1. else "cloth_green"
	torso.sphere(shirt,.214,Vector3(0,-.19,.0),1.436,13,8)
	torso.sphere("yq_life",.231,Vector3(0,-.119,.016),1.087,12,9)
	for y in [-.202,-.126]:
		torso.cyl("cloth_black",.233,.231,.033,Vector3(0,y,.016),12)
	torso.cyl("skin",.074,.087,.172,Vector3(0,.029,.022),10)
	torso.sphere("skin",.114,Vector3(0,.22,.037),1.24,13,8)
	torso.sphere("hair",.119,Vector3(0,.255,-.005),1.087,12,7)
	torso.sphere("hat_white",.136,Vector3(0,.315,.019),.684,13,7)
	torso.sphere("hat_white",.102,Vector3(0,.302,.148),.115,10,6)
	for side:float in [-1.,1.]:
		torso.sphere("glass_deep",.047,Vector3(side*.049,.237,.141),.68,8,5)
		torso.cyl_between("cloth_black",Vector3(side*.153,.04,-.117),Vector3(side*.153,.036,.119),.044,7)
		torso.sphere(shirt,.086,Vector3(side*.192,-.026,.0),1.07,9,5)
	var top:=torso.commit(body,"Torso")
	top.visibility_range_end=233.
	var paddle:=Geo.new(w.mats.d)
	paddle.cyl_between("black_iron",Vector3(-1.126,0,0),Vector3(1.126,0,0),.018,8)
	for side:float in [-1.,1.]:
		paddle.sphere("skin",.055,Vector3(side*.367,0,0),.991,9,6)
		paddle.push(Transform3D(Basis.IDENTITY.scaled(Vector3(3.241,.826,.154)),Vector3(side*1.16,0,0)))
		paddle.sphere("park_yellow",.087,Vector3.ZERO,1.01,9,6)
		paddle.pop()
	paddle.commit(body,"Paddle").visibility_range_end=247.
	for side in 2:
		for seg in 2:
			var part:=Geo.new(w.mats.d)
			part.cyl("skin" if seg else shirt,.044 if seg else .061,.057 if seg else .072,.304,Vector3.ZERO,8)
			part.sphere("skin" if seg else shirt,.06,Vector3.ZERO,.983,8,5)
			part.commit(body,"Arm%d%d"%[side,seg]).visibility_range_end=198.
	var anim:=Animation.new()
	anim.length=rng.randf_range(1.928,2.419)
	for j in 25:
		var t:=j/24.
		var angle:=TAU*t+phase
		var sec:=t*anim.length
		var chest:=Transform3D(Basis(UP,.318*cos(angle))*Basis(Vector3.FORWARD,.066*sin(angle)),Vector3(0,.729,.052+.026*cos(2.*angle)))
		var oar:=Transform3D(Basis(UP,.477*cos(angle))*Basis(Vector3.BACK,.692*sin(angle)),Vector3(0,.623+.036*cos(2.*angle),.355+.074*cos(angle)))
		_key(anim,"Torso",sec,chest)
		_key(anim,"Paddle",sec,oar)
		for k in 2:
			var side:=2.*k-1.
			var a:=chest*Vector3(side*.192,-.026,.0)
			var b:=oar*Vector3(side*.367,.0,.0)
			var delta:=(b-a).normalized()
			var bent:=Vector3(.896*side,-.728,-.572)
			var lateral:=(bent-delta*delta.dot(bent)).normalized()
			var m:=a.lerp(b,.5)+lateral*sqrt(maxf(.0,.304*.304-.25*a.distance_squared_to(b)))
			var xform:=Transform3D(Basis(Quaternion(UP,(m-a).normalized())),a)
			_key(anim,"Arm%d0"%k,sec,xform)
			xform=Transform3D(Basis(Quaternion(UP,(b-m).normalized())),m)
			_key(anim,"Arm%d1"%k,sec,xform)
	_player(body,anim,"PaddleStroke")

static func _flock(w:CampusWorld,group:Node3D)->void:
	var anim:=Animation.new()
	anim.length=5.79
	for i in 9:
		var g:=Geo.new(w.mats.d)
		var p:=Vector3((1. if i%2 else -1.)*i*1.158,.92*sin(1.348*i),-i*1.706)
		g.push(Transform3D(Basis.IDENTITY.scaled(Vector3(.971,1.,2.73)),p))
		g.sphere("flower_white",.122,Vector3.ZERO,.84,10,6)
		g.pop()
		g.cyl_between("flower_white",p+Vector3(0,0,.18),p+Vector3(0,.081,.36),.068,7)
		g.sphere("flower_white",.073,p+Vector3(0,.091,.387),.93,9,5)
		g.cyl_between("park_yellow",p+Vector3(0,.08,.393),p+Vector3(0,.063,.611),.021,6)
		for side in [-1.,1.]:
			g.cyl_between("black_iron",p+Vector3(.045*side,.0,-.165),p+Vector3(.072*side,-.057,-.624),.014,5)
		g.commit(group,"Egret%d"%i,false).visibility_range_end=299.
		for k in 2:
			var name:="Wing%d%d"%[i,k]
			var wing:=Geo.new(w.mats.d)
			var side:=2.*k-1.
			for j in 12:
				var t:=j/12.
				var u:=(j+1)/12.
				var a:=Vector3(side*(.08+.684*t),.123*sin(t*PI),.182-.266*t*t)
				var b:=Vector3(side*(.08+.684*u),.123*sin(u*PI),.182-.266*u*u)
				var c:=b+Vector3(side*.091,.018,-.389+u*.176)
				var d:=a+Vector3(side*.086,.018,-.391+t*.155)
				wing.quad("yq_ecru",a,b,c,d)
				wing.tri("yq_ecru",c,c.lerp(d,.5)+Vector3(side*.047,.0,-.086),d)
			wing.commit(group,name,false).visibility_range_end=299.
			for j in 49:
				var t:=j/48.
				var mix0:=.5+.5*cos(TAU*t+i*.586)
				var stroke:=sin(TAU*4.*t+i*1.341)*(.184+.576*mix0)+.111
				_key(anim,name,t*anim.length,Transform3D(Basis(Vector3.BACK,side*stroke),p))
	_player(group,anim,"EgretFlight")


# The spray is a few hundred ballistic ribbons in one local mesh. Flow travels
# down the arcs rather than scrolling across the lake or spawning particle nodes.
static func _jet_corner(st:SurfaceTool,p:Vector3,u:float,v:float,phase:float,channel:float)->void:
	st.set_normal(UP)
	st.set_uv(Vector2(u,v))
	st.set_color(Color(phase,channel,.0,1.))
	st.add_vertex(p)

static func _fountain(w:CampusWorld)->void:
	var shader:=Shader.new()
	shader.code="""
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
varying float angle;
varying float channel;
varying float pressure;
void vertex() {
	angle = COLOR.r * 6.283185;
	channel = COLOR.g;
	float front = TIME * 1.116 + angle * 2. + channel * 7.;
	pressure = 0.59 + 0.26 * cos(front) + 0.15 * sin(front * 2. + 0.38 * TIME);
	VERTEX.y *= 0.245 + 0.78 * pressure;
	VERTEX.x += VERTEX.y * 0.041 + 0.016 * sin(TIME * 8. + UV.x * 56. + angle * 8.);
}
void fragment() {
	float speed = TIME * (1.39 - 0.84 * channel);
	float noise = fract(sin(dot(floor(vec2((UV.x - speed) * 197., UV.y * 4.1 + angle * 132.)), vec2(12.989, 78.213))) * 42138.134);
	float core = 1. - smoothstep(0.22, 1., abs(UV.y));
	float mist = smoothstep(0.1, 0.92, UV.x);
	float alpha = core * mix(0.73, 0.48, mist) * mix(0.14, 1., noise);
	vec3 wash = mix(vec3(0.18,0.41,0.73), vec3(0.95,0.52,0.32), .5+.5*sin(1.2*TIME+angle*1.5+channel*2.));
	ALBEDO = vec3(.71,.86,.91);
	ROUGHNESS = 0.23;
	EMISSION = wash * (.31 + .41 * pressure);
	ALPHA = alpha;
}
"""
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	var fountain:=Vector3(-6251.,H+.124,-10194.)
	var base:=Geo.new(w.mats.d)
	base.push_tr(fountain)
	for ring in 4:
		var radius:float=[15.91,10.986,6.471,.871][ring]
		var count:int=[64,42,32,19][ring]
		var reach:float=[5.2,4.86,3.78,2.41][ring]
		var height:float=[4.721,6.26,8.43,13.851][ring]
		base.torus("steel_gray",radius,.071,Vector3.ZERO,Basis.IDENTITY,74,6)
		for k in count:
			var phase:=float(k)/count
			var angle:=TAU*phase+ring*.289
			var radial:=Vector3(cos(angle),0,sin(angle))
			var start:=radial*radius
			var along:=radial.rotated(UP,.23 if ring==0 else -.131)
			var travel:=along*reach*(-1. if ring==0 or ring==2 else 1.)
			var rise:=height*(1.+.155*cos(angle*8.)+.111*sin(angle*4.))
			base.cyl("steel_gray",.057,.082,.092,start,6)
			if k%2==0:base.cyl("lamp_glass",.086,.106,.073,start+radial*.216,6)
			var last:=start
			for i in 17:
				var a:=float(i)/17.
				var b:=float(i+1)/17.
				var q:=start+travel*b+UP*(4.*b*(1.-b)*rise)
				var dx:=along.cross(UP)
				var dy:=dx.cross((q-last).normalized())
				for normal:Vector3 in [dx,dy]:
					var w0:=normal*(.059+.163*a)*(1.+ring*.326)
					var w1:=normal*(.059+.163*b)*(1.+ring*.326)
					var c:=ring/3.
					_jet_corner(st,last-w0,a,-1.,phase,c)
					_jet_corner(st,last+w0,a,1.,phase,c)
					_jet_corner(st,q+w1,b,1.,phase,c)
					_jet_corner(st,last-w0,a,-1.,phase,c)
					_jet_corner(st,q+w1,b,1.,phase,c)
					_jet_corner(st,q-w1,b,-1.,phase,c)
				last=q
	var jets:=MeshInstance3D.new()
	jets.mesh=st.commit()
	jets.name="XiaduFountainSpray"
	jets.position=fountain
	jets.visibility_range_end=401.
	jets.visibility_range_end_margin=29.
	jets.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.props_root.add_child(jets)
	base.commit(w.props_root,"XiaduFountainRing",false)


# Guichuan Square occupies the civic block north of the bridge. The three
# linked stainless-steel figures and wall relief are modelled from the public
# description of Guichuan Qing. The bike bypass runs on both sides of the lawn.
const PLAZA:=Vector2(-6254.,-10323.)
const MUSEUM:=Vector2(-6279.,-10449.)
static func _square(w:CampusWorld)->void:
	var g:=_geo(w)
	_pave(w,g,PLAZA+Vector2(4.,1.),Vector2(161.,54.),"plaza_light",.029)
	_lane(w,g,[Vector2(-6356.,-10301.),Vector2(-6167.,-10301.),Vector2(-6153.,-10314.),Vector2(-6153.,-10335.),Vector2(-6167.,-10345.),Vector2(-6356.,-10345.)],4.3)
	_lane(w,g,[Vector2(-6309.,-10301.),Vector2(-6309.,-10345.)],4.3)
	g.push_tr(_v(PLAZA))
	# Pale stone pool with a rounded coping, shallow jets and sculpted island.
	for j in 3:
		var y:=.19*(j+1)
		var r:=11.43-j*.51
		g.disc("main_stone" if j==0 else "white_stone",Vector2.ZERO,Vector2(r,r),y,.202,67)
	g.disc("water",Vector2.ZERO,Vector2(10.01,10.01),.607,.071,72)
	g.torus("white_stone",10.21,.204,UP*.633,Basis.IDENTITY,76,8)
	g.cyl("main_stone_dark",2.09,2.779,1.63,UP*.529,42)
	g.cyl("bronze_gold",2.107,2.248,.126,UP*2.086,42)
	HdUtil.text(w,"妫",_v(PLAZA,H+1.452)+Vector3(0,0,2.502),1.089,Color("f3d39d"),.0,"serif_bold")
	w._add_cyl_collider(_v(PLAZA,H+.762),10.51,1.51)
	# Long bowed limbs are curved polished-steel bands with a paired inner rim.
	for i in 3:
		var yaw:=TAU*i/3.+.281
		g.push_tr(Vector3.ZERO,yaw)
		g.sphere("chrome",.617,Vector3(0,13.071,2.19),1.236,17,9)
		for sign_x:float in [-1.,1.]:
			var last:=Vector3.ZERO
			var last_w:=Vector3.ZERO
			for j in 33:
				var f:=j/32.
				var r:=1.498+.849*sin(f*PI*1.318)+2.*pow(f,4.)
				var spread:=pow(smoothstep(.51,1.,f),1.6)
				var x:=sign_x*(.384-.261*sin(PI*f)+4.965*spread)
				var y:=2.16+14.64*f
				var p:=Vector3(x,y,r)
				var w0:=Vector3(sign_x*(.16+.445*sin(f*PI)),.0,.021)
				if j:
					g.quad("chrome",last-last_w,last+last_w,p+w0,p-w0)
					g.quad("chrome",p-w0,p+w0,last+last_w,last-last_w)
					g.cyl_between("chrome",last+last_w,p+w0,.096,8)
					g.cyl_between("chrome",last-last_w,p-w0,.121,8)
				last=p
				last_w=w0
		g.pop()
	g.sphere("chrome",2.787,UP*16.381,1.,34,19)
	g.cyl("chrome",.219,.361,3.74,UP*10.451,12)
	# Cast relief around the face of the globe, following its curvature.
	for k in 2:
		var old:=Vector3.ZERO
		for j in range(-22,23):
			var x:=j*.108
			var y:=.374*sin(x*2.83)+.344*cos(x*1.721)+k*.229
			var z:=sqrt(maxf(.0,7.816-x*x-y*y))
			var point:=Vector3(x,16.381+y,z)
			if j> -22:g.cyl_between("bronze_gold",old,point,.053,6)
			if k==1 and j%11==0:
				g.box("bronze_gold",Vector3(.314,.342,.143),point+UP*.116)
				g.box("gold_soft",Vector3(.394,.083,.193),point+UP*.309)
			old=point
	for j in 22:
		var t:=j*TAU/22.
		var d:=Vector3(cos(t),0,sin(t))
		var p:=d*8.612+UP*.621
		var prev:=p
		g.cyl("lamp_glass",.112,.138,.091,p,8)
		for k in range(1,11):
			var t0:=k*.1
			var pt:=p-d*(t0*4.066)+UP*(8.221*(1.-t0)*t0)
			g.cyl_between("jet_water",prev,pt,.069,6)
			prev=pt
	g.pop()
	var tablet:=Vector2(-6211.,-10309.)
	g.push_tr(_v(tablet),.151)
	for j in 3:
		var h:=j*.147
		g.box("main_stone_dark" if j==2 else "pale_stone",Vector3(10.56-j*.69,.161,4.36-j*.51),Vector3(0,h+.118,.0))
	g.box("main_stone",Vector3(8.675,1.834,.78),Vector3(0,1.361,.0))
	for side in [-1.,1.]:
		g.box("main_stone_dark",Vector3(.201,1.761,.927),Vector3(side*4.331,1.349,.0))
		for j in 8:g.cyl("black_iron",.028,.028,.862,Vector3(side*4.89,.159,(j-3.5)*.528),7)
		g.box("black_iron",Vector3(.071,.064,4.158),Vector3(side*4.89,1.039,.0))
	g.pop()
	var ref:=_v(tablet,H)
	HdUtil.text(w,"妫 川 广 场",ref+Basis(UP,.151)*Vector3(0,1.615,.402),.891,Color("503e32"),.151,"serif_bold")
	HdUtil.text(w,"GUI CHUAN SQUARE",ref+Basis(UP,.151)*Vector3(0,.888,.402),.207,Color("42312a"),.151)
	w._add_box_collider(ref+UP*1.143,Vector3(10.18,2.27,4.091),.151)
	for x in [-6322.,-6286.,-6226.,-6174.]:
		for z in [-10314.,-10334.]:
			g.box("pale_stone",Vector3(17.822,.32,10.86),Vector3(x,.17,z))
			g.box("garden_hill",Vector3(17.391,.111,10.454),Vector3(x,.325,z))
			w._add_box_collider(Vector3(x,H+.195,z),Vector3(17.816,.34,10.85))
			for j in range(-1,2):
				_tree(w,Vector2(x+j*6.048,z),"ginkgo" if j else "plane",1.265,.376)
				w.planting.scatter(x+j*5.924,z,2.72,4.84,64,H+.386,1.286)
				for side in [-1.,1.]:w.planting.place(4,Vector3(x+j*5.92,H+.047,z+side*6.397),2.11,PI if side<0 else .0,.791)
			_lamp(w,g,Vector2(x+9.72,z),true)
	Shore._lantern(w,ref+UP*3.487+Vector3(.0,0,2.177),7.94)
	Shore._lantern(w,_v(PLAZA,H+7.1)+Vector3(2.1,0,4.881),14.71)
	# Shaded arcade at the west end.
	for side in [-1.,1.]:
		for j in 6:
			var z:=-10341.+j*6.76
			g.cyl("wood_dark",.141,.172,3.243,Vector3(-6341.+side*2.39,0,z),9)
			g.box("wood_mid",Vector3(5.87,.196,.183),Vector3(-6341.,3.24,z))
		g.box("wood_dark",Vector3(.291,.274,36.482),Vector3(-6341.+side*2.39,3.142,-10324.))
	for j in 62:g.box("wood_mid",Vector3(5.96,.173,.133),Vector3(-6341.,3.392,-10342.+j*.589))
	_people(w,Vector2(-6341.,-10304.3),Vector2(-6205.,-10304.3),13,1.73)
	_people(w,Vector2(-6298.,-10345.),Vector2(-6169.,-10345.),9,1.74)
	_people(w,Vector2(-6271.,-10337.),Vector2(-6271.,-10307.),6,1.49)
	_people(w,Vector2(-6238.,-10337.),Vector2(-6238.,-10307.),6,1.22)
	g.commit(w.props_root,"GuichuanSquare")

static func _museum(w:CampusWorld)->void:
	var g:=_geo(w)
	var p:=MUSEUM
	var face:=p.y+18.91
	_block(w,p,Vector2(56.,37.82),13.82,"延庆博物馆","b6ad99")
	_pave(w,g,Vector2(p.x,-10403.),Vector2(105.,59.),"plaza_light",.037)
	_lane(w,g,[Vector2(-6309.,-10345.),Vector2(-6309.,-10385.),Vector2(p.x,-10385.),Vector2(p.x,-10417.)],5.21)
	_lane(w,g,[Vector2(-6356.,-10398.),Vector2(-6332.,-10390.),Vector2(-6192.,-10390.)],4.86)
	g.push_tr(_v(p))
	g.box("cream_stone",Vector3(55.87,13.728,37.741),Vector3(0,6.857,0))
	g.box("roof_modern",Vector3(56.101,.381,38.012),Vector3(0,13.869,0))
	g.box("main_stone",Vector3(56.761,1.021,38.143),Vector3(0,.586,.0))
	for k in 3:
		var y:=k*4.33+2.136
		for j in range(-6,7):
			var x:=j*4.192
			if absf(x)>13.:
				g.box("glass_teal",Vector3(3.43,2.174,.212),Vector3(x,y+.43,18.915))
				for dx in [-1.61,.0,1.61]:g.box("steel_gray",Vector3(.09,2.308,.262),Vector3(x+dx,y+.43,18.942))
				g.box("pale_stone",Vector3(3.864,.171,.59),Vector3(x,y-.714,19.021))
			g.box("bay_glass_cool",Vector3(3.11,2.037,.18),Vector3(x,y,-18.882))
		for side in [-1.,1.]:
			g.box("light_stone",Vector3(56.432,.157,.387),Vector3(0,4.33*k+.44,side*18.964))
			for j in 6:
				g.box("glass_cool",Vector3(.191,2.011,4.67),Vector3(side*27.926,y+.267,-14.953+j*5.92))
	for j in range(-6,7):
		var x:=j*1.437
		g.box("glass_teal",Vector3(1.389,12.513,.188),Vector3(x,6.32,19.27))
		g.box("steel_gray",Vector3(.081,12.61,.28),Vector3(x-.706,6.37,19.28))
		if abs(j)<4:
			g.box("glass_cool",Vector3(1.328,3.06,.207),Vector3(x,1.63,19.468))
			g.box("yq_ecru",Vector3(.08,.944,.104),Vector3(x+.582,1.424,19.601))
			g.box("yq_red",Vector3(1.354,.087,.062),Vector3(x,1.186,19.592))
	for j in 6:g.box("yq_ecru",Vector3(18.789,.096,.292),Vector3(0,j*2.104+1.813,19.29))
	for side in [-1.,1.]:
		g.box("white_stone",Vector3(4.051,14.284,2.361),Vector3(side*11.795,7.037,19.45))
		g.box("main_stone",Vector3(.19,13.97,.283),Vector3(side*13.599,7.064,20.589))
		for j in 2:g.cyl("steel_gray",.143,.15,4.61,Vector3(side*8.872,0.,19.61+j*4.19),11)
	g.box("roof_transit",Vector3(19.52,.142,6.12),Vector3(0,4.716,22.412),.0,.036)
	g.box("yq_ecru",Vector3(19.68,.283,.18),Vector3(.0,4.656,25.459))
	for j in range(-5,6):
		var x:=j*1.831
		g.box("yq_ecru",Vector3(.105,.228,6.14),Vector3(x,4.637,22.421),.0,.036)
		g.cyl_between("steel_gray",Vector3(x,4.622,25.38),Vector3(x,7.211,19.416),.036,7)
		if j%2==1 or j%2==-1:
			var pos:=Vector3(x,3.783,24.832)
			g.cyl("bronze_gold",.026,.026,1.179,pos-UP*.354,6)
			g.sphere("yq_red",.389,pos,1.165,15,10)
			for v in [-1.,1.]:g.cyl("bronze_gold",.187,.191,.093,pos+UP*(v*.446-.05),12)
			g.cyl("yq_red",.041,.081,.377,pos-UP*.854,7)
			if abs(j)==3:Shore._lantern(w,_v(p,H)+pos,8.22)
	g.pop()
	Shore._lantern(w,Vector3(p.x-11.738,H+8.812,p.y+22.01),12.56)
	for i in 5:
		HdUtil.text(w,"延庆博物馆"[i],Vector3(p.x-11.738,H+11.651-i*1.744,p.y+20.65),1.287,Color("5b3521"),.0,"serif_bold")
	HdUtil.text(w,"YANQING  MUSEUM",Vector3(p.x,H+3.787,p.y+19.656),.549,IVORY,.0)
	for side:float in [-1.,1.]:
		for j in 4:
			var q:=Vector2(p.x+side*16.171,face+7.511+j*8.036)
			_tree(w,q,"plane" if j%2 else "ginkgo",1.177)
			_lamp(w,g,q+Vector2(-side*2.71,-1.96),j%2==1)
			w.planting.scatter(q.x,q.y,2.413,3.211,71,H+.043,1.39)
			w.planting.place(4,_v(q+Vector2(-side*3.49,.0),H+.043),2.18,-side*PI*.5,.814)
		_people(w,Vector2(p.x+side*5.2,face+6.),Vector2(p.x+side*5.2,-10391.),6,2.05)
	_sign(w,g,Vector2(-6200.,-10395.),.38,"← 延庆博物馆","↓ 妫川广场    夏都大桥")
	g.commit(w.buildings_root,"YanqingMuseum")


# The botanical pavilion's 3,156 hanging brass tubes form a porous root
# screen. They share one low-sided mesh, retaining the silhouette cheaply.
const BOT:=Vector2(-6738.,-9634.)
const DECK:=13.28
static func _glasshouse(w:CampusWorld)->void:
	var g:=_geo(w)
	var p:=BOT
	var x:=p.x
	var z:=p.y
	g.push_tr(_v(p))
	g.box("glass_teal",Vector3(75.831,12.77,57.937),UP*6.376)
	g.box("main_stone_dark",Vector3(75.972,.446,58.18),UP*.215)
	g.box("yq_bronze",Vector3(80.113,.839,62.033),UP*12.821)
	g.box("garden_hill",Vector3(80.,.147,62.),UP*(DECK-.082))
	g.box("path_light",Vector3(77.771,.121,58.771),UP*(DECK-.048))
	_block(w,p,Vector2(75.89,57.98),12.433,"植物馆","90916b")
	w._add_box_collider(_v(p,H+DECK-.456),Vector3(80.,.913,62.))
	var model:=CylinderMesh.new()
	model.top_radius=1.
	model.bottom_radius=1.
	model.radial_segments=7
	model.rings=0
	model.height=1.
	model.material=w.mats.d.yq_canebrass
	var roots:=MultiMesh.new()
	roots.transform_format=MultiMesh.TRANSFORM_3D
	roots.mesh=model
	roots.instance_count=3156
	var index:=0
	for side in 4:
		var back:=side==2
		var lateral:=side%2==1
		var half:=31. if lateral else 40.
		var edge:=40. if lateral else 31.
		var n:=345 if lateral else 444
		var basis:=Basis(UP,PI*.5*side)
		g.push_tr(Vector3.ZERO,PI*.5*side)
		for j in range(ceili((half-2.)*.5)*2):
			var offset:=-half+2.+j*2.
			g.box("steel_gray",Vector3(.071,12.62,.18),Vector3(offset,6.31,edge-1.983))
		for j in 4:g.box("steel_gray",Vector3(half*2.-4.,.1,.207),Vector3(0,j*3.097+.841,edge-1.972))
		g.box("yq_canebrass",Vector3(half*2.,.37,.31),Vector3(0,13.027,edge))
		for row in 2:
			for j in n:
				var local_x:=((j+rng.randf_range(.02,.97))/n-.5)*half*2.
				var drop:=6.28+2.519*sin(local_x*.244+side)+1.431*cos(local_x*.578)+1.065*row+rng.randf_range(-2.24,2.461)
				if back and absf(local_x)<12.:drop=minf(drop,4.43+rng.randf_range(-1.68,1.982))
				drop=clampf(drop,1.41,12.713)
				var r:=rng.randf_range(.027,.071)
				var m:=basis*Vector3(local_x,12.964-drop*.5,edge-.111-row*.484)
				if side==1 and m.z>18.41 and m.z<25.6:
					m.z=17.53-rng.randf_range(.0,1.061)
				roots.set_instance_transform(index,Transform3D(Basis.IDENTITY.scaled(Vector3(r,drop,r)),m))
				index+=1
		var cuts:=[[-half,half]] if side!=1 else [[-half,-25.7],[-18.47,half]]
		for cut in cuts:
			var length:float=cut[1]-cut[0]
			var xc:float=(cut[1]+cut[0])*.5
			var a:=Vector3(cut[0],DECK,edge-.317)
			var b:=Vector3(cut[1],DECK,edge-.317)
			var count:=ceili(length/1.69)
			for j in count+1:g.cyl("steel_gray",.038,.05,1.18,a.lerp(b,float(j)/count),7)
			for h in [.274,.594,.933,1.16]:
				g.cyl_between("steel_gray" if h<1. else "wood_mid",a+UP*h,b+UP*h,.027 if h<1. else .061,7)
			w._add_box_collider(_v(p,H)+basis*Vector3(xc,DECK+.558,edge-.317),Vector3(length,1.19,.17),PI*.5*side)
		g.pop()
	var inst:=MultiMeshInstance3D.new()
	inst.name="BotanicalRootScreen"
	inst.multimesh=roots
	inst.position=_v(p,H)
	inst.visibility_range_end=247.
	inst.visibility_range_end_margin=26.
	w.buildings_root.add_child(inst)
	# North entrance. Slender mullions carry a flat glazed visor beyond the rods.
	for k in range(-5,6):
		var dx:=k*1.776
		g.box("glass_cool",Vector3(1.721,4.163,.254),Vector3(dx,2.184,-29.386))
		g.box("yq_bronze",Vector3(.081,4.863,.31),Vector3(dx-.865,2.433,-29.416))
		g.box("bronze_gold",Vector3(.083,1.046,.168),Vector3(dx+.653,1.246,-29.557))
		g.box("lamp_glass",Vector3(1.031,.072,.118),Vector3(dx,4.121,-30.837))
	g.box("roof_transit",Vector3(20.432,.172,5.981),Vector3(.0,4.299,-31.912))
	g.box("yq_bronze",Vector3(20.515,1.012,.177),Vector3(.0,4.631,-34.866))
	HdUtil.text(w,"植 物 馆    BOTANICAL PAVILION",Vector3(x,H+4.645,z-34.968),.651,IVORY,PI)
	for side:float in [-1.,1.]:
		for j in 5:
			var pos:=p+Vector2(side*(15.+j*5.42),-35.3)
			_tree(w,pos,"plane" if j%3 else "ginkgo",1.28)
			w.planting.scatter(pos.x,pos.y,2.44,2.677,72,H+.036,1.27)
			if j%2==0:w.planting.place(4,_v(pos-Vector2(0,3.58),H+.042),1.88,PI,.794)
		Shore._lantern(w,Vector3(x+side*5.293,H+3.929,z-33.391),10.5)
	g.pop()
	_pave(w,g,p+Vector2(4.,-56.88),Vector2(103.,57.46),"plaza_light",.034)
	_lane(w,g,[Vector2(x,-9771.),Vector2(x,z-44.),Vector2(x+43.,z-44.),Vector2(x+43.,z-32.)],5.14)
	_sign(w,g,p+Vector2(33.81,-47.78),-2.71,"植物馆 · 屋顶花园","观景坡道  ←     长颈鹿雕塑")
	_people(w,p+Vector2(-27.,-40.61),p+Vector2(25.,-40.61),11,1.211)
	# Dedicated ramp to the roof garden, with continuous handrails and a landing.
	var n:=z-32.
	var s:=z+18.7
	var run:=s-n
	var mid:=(n+s)*.5
	var pitch:=-atan2(DECK,run)
	var length:=sqrt(DECK*DECK+run*run)
	var ramp:=Vector3(x+43.,DECK*.5,mid)
	g.box("path_light",Vector3(5.953,.316,length),ramp-UP*.14,.0,pitch)
	w._add_ramp(ORIGIN,x+43.,5.93,n,.0,s,DECK)
	g.box("path_light",Vector3(6.171,.418,6.86),Vector3(x+42.966,DECK-.199,s+3.35))
	w._add_box_collider(Vector3(x+42.982,H+DECK-.22,s+3.348),Vector3(6.192,.442,6.864))
	for side:float in [-1.,1.]:
		var a:=Vector3(x+43.+side*2.857,.0,n)
		var b:=Vector3(a.x,DECK,s)
		for j in range(31):
			var q:=a.lerp(b,j/30.)
			g.cyl("steel_gray",.054,.061,1.185,q,8)
			if j%6==0:g.cyl("lamp_glass",.068,.071,.114,q+UP*1.164,7)
		for y in [.322,.621,.874,1.166]:g.cyl_between("wood_mid" if y>1. else "steel_gray",a+UP*y,b+UP*y,.067 if y>1. else .027,7)
		w._add_box_collider(ORIGIN+(a+b)*.5+UP*.637,Vector3(.162,1.144,length),.0,pitch)
		for j in range(1,6):
			var q:=a.lerp(b,j/6.)
			g.cyl("main_stone",.231,.291,q.y,Vector3(q.x-side*.634,.0,q.z),12)
	_handrail(w,g,Vector3(x+45.853,DECK,s),Vector3(x+45.853,DECK,s+6.712))
	_handrail(w,g,Vector3(x+39.755,DECK,s+6.712),Vector3(x+45.853,DECK,s+6.712))
	w.map_data.paths.append({"rect":Rect2(x+40.,n,6.,run+6.7),"kind":"path"})
	occupied.append(Rect2(x+38.,n-2.,9.82,run+10.121))
	_roof_garden(w,g)
	g.commit(w.buildings_root,"BotanicalPavilion")

static func _roof_garden(w:CampusWorld,g:Geo)->void:
	var pos:=_v(BOT,DECK)
	g.push_tr(pos)
	# Barrel-vaulted skylights over the tropical greenhouse, lapped panes
	# alternating with fine transverse steel ribs.
	for k in 2:
		var cx:=-21.+k*17.23
		for j in 18:
			var a:=j*PI/18.
			var b:=(j+1)*PI/18.
			var p:=Vector3(cx+cos(a)*7.968,sin(a)*6.841+.166,-24.)
			var q:=Vector3(cx+cos(b)*7.968,sin(b)*6.841+.166,-24.)
			var delta:=Vector3(.0,.0,31.)
			g.quad("glass_teal",p,p+delta,q+delta,q)
			g.cyl_between("yq_ecru",p,q,.119,8)
			g.cyl_between("steel_gray",p,p+delta,.091,8)
			for n in 16:
				var d:=delta*(n/15.)
				g.cyl_between("yq_ecru",p+d,q+d,.069,7)
			g.tri("glass_cool",p,q,Vector3(cx,.0,-24.))
			g.tri("glass_cool",p+delta,Vector3(cx,.0,7.),q+delta)
		w._add_box_collider(ORIGIN+pos+Vector3(cx,2.22,-8.49),Vector3(16.14,4.76,31.1))
	# A native flower meadow at the southeast corner of the garden. Driftwood
	# sculptures are built from tapered bent branches around an internal spine.
	g.disc("garden_hill",Vector2(17.,9.),Vector2(14.71,8.86),.203,.216,34)
	for i in 5:
		var t:=i*TAU/5.
		var point:=pos+Vector3(17.+cos(t)*8.88,.198,9.+sin(t)*4.282)
		w.planting.scatter(point.x,point.z,4.861,3.367,132,H+point.y,1.34)
	_giraffe(g,Vector3(13.6,.19,7.21),1.,.73)
	_giraffe(g,Vector3(21.73,.19,10.91),.768,-1.04)
	_giraffe(g,Vector3(19.21,.19,5.77),.482,.268)
	for q in [Vector2(16.,.61),Vector2(25.41,9.65),Vector2(12.41,13.76)]:
		g.cyl("yq_bronze",.191,.254,.211,_v(q,.232),11)
		g.cyl("lamp_glass",.152,.162,.052,_v(q,.444),11)
		Shore._lantern(w,pos+_v(q,H+2.94),12.51)
	for d in [Vector2(13.6,7.21),Vector2(21.73,10.91),Vector2(19.21,5.77)]:
		w._add_cyl_collider(ORIGIN+pos+_v(d,1.53),1.37,3.63)
	for i in 4:
		var x:=-30.+i*7.18
		var p:=pos+Vector3(x,H+.023,16.71)
		w.planting.place(4,p,1.998,.0,.839)
		w.planting.pot(p.x+1.997,p.z,p.y,1.28)
		g.cyl("steel_gray",.039,.039,3.63,Vector3(x,.0,16.33),8)
		g.cyl("yq_ecru",.069,2.736,.799,Vector3(x,2.82,16.33),14)
		g.cyl("yq_ecru",2.742,2.742,.19,Vector3(x,2.649,16.33),14)
		Shore._lantern(w,p+UP*2.427,6.29)
	for i in range(-3,4):
		var p:=pos+Vector3(i*8.811,H+.019,24.751)
		w.planting.pot(p.x,p.z,p.y,1.34)
	g.pop()
	_people(w,BOT+Vector2(-31.,20.46),BOT+Vector2(35.,20.46),9,1.213,DECK+.035)
	_people(w,BOT+Vector2(34.47,20.16),BOT+Vector2(34.47,-19.3),5,1.37,DECK+.035)

static func _bundle(g:Geo,p:Vector3,q:Vector3,r0:float,r1:float,twist:float,count:int)->void:
	var axis:=(q-p).normalized()
	var u:=axis.cross(Vector3.FORWARD)
	if u.length()<.1:u=axis.cross(Vector3.RIGHT)
	u=u.normalized()
	var v:=axis.cross(u)
	g.cyl_between("wood_dark",p,q,minf(r0,r1)*.676,8)
	for j in count:
		var a:=j*TAU/count
		var r:=minf(r0,r1)*.324
		var prev:=p+(cos(a)*u+sin(a)*v)*r0*.736
		for k in range(1,6):
			var t:=k*.2
			var theta:=a+t*twist+.097*sin(j*4.8+t*PI)
			var offset:=(u*cos(theta)+v*sin(theta))*lerpf(r0,r1,t)*(.773+.119*sin(j*1.74+k*.951))
			var next:=p.lerp(q,t)+offset
			g.cyl_between(["wood_mid","wood_boat","wood_dark","yq_soffit"][j%4],prev,next,r,6)
			prev=next

static func _giraffe(g:Geo,pos:Vector3,scale:float,yaw:float)->void:
	g.push(Transform3D(Basis(UP,yaw).scaled(Vector3.ONE*scale),pos))
	var rump:=Vector3(0,4.41,-1.35)
	var chest:=Vector3(0,5.12,1.238)
	var head:=Vector3(.33,9.217,2.811)
	_bundle(g,rump,chest,.831,1.04,.472,18)
	_bundle(g,chest,head,.572,.322,-.723,14)
	_bundle(g,head-Vector3(.1,.01,.311),head+Vector3(.472,-.281,.992),.389,.259,1.11,11)
	for side:float in [-1.,1.]:
		for end:float in [-1.,1.]:
			var start:=(chest if end>0. else rump)+Vector3(side*.447,-.228,.0)
			var knee:=Vector3(side*.464,2.169,start.z-.158+side*.126)
			var foot:=Vector3(side*.658,.161,start.z+side*.225)
			_bundle(g,start,knee,.346 if end<0 else .296,.179,1.341,6)
			_bundle(g,knee,foot,.183,.133,.711,6)
			g.cyl("wood_dark",.139,.214,.21,Vector3(foot.x,0,foot.z),9)
		g.cyl_between("wood_boat",head+Vector3(.201*side,.197,.03),head+Vector3(.223*side,.674,-.15),.068,8)
		g.sphere("wood_dark",.097,head+Vector3(.223*side,.674,-.15),1.,8,5)
		g.cyl_between("wood_mid",head+Vector3(.204*side,.02,-.118),head+Vector3(.632*side,.441,-.34),.115,7)
		g.sphere("black_iron",.069,head+Vector3(.309*side,.002,.21),1.,7,5)
	_bundle(g,rump,Vector3(-.116,2.11,-1.961),.116,.065,.476,3)
	g.pop()


# The suburban skyline is built from repeatable bays, with separate relief for
# window sills, enclosed balconies, AC units, stair landings and rooftop flues.
# Six shared meshes are sufficient for the whole town.
static func _apartment(w:CampusWorld,variant:int)->ArrayMesh:
	var g:=Geo.new(w.mats.d)
	var levels:int=[5,6,9,7,11,5][variant]
	var h:=levels*3.158+.434
	var stone:String=["facade_warm","white_stone","facade_gray","cream_stone","facade_warm","light_stone"][variant]
	var trim:String=["gray_brick","facade_red","light_stone","main_stone_dark","facade_red","main_stone"][variant]
	g.box(stone,Vector3(46.2,h,14.592),UP*h*.5)
	g.box(trim,Vector3(46.321,1.18,14.771),UP*.597)
	g.box(trim,Vector3(46.358,.478,14.93),UP*(h+.136))
	g.box("roof_modern",Vector3(46.769,.218,15.11),UP*(h+.466))
	if levels<7:
		for side in [-1.,1.]:
			g.box("roof_tile_dark" if variant==5 else "roof_tile_gray",Vector3(47.21,.179,8.366),Vector3(.0,h+1.741,side*3.917),.0,side*.289)
		g.box("roof_tile_dark",Vector3(47.43,.266,.363),UP*(h+2.963))
		for side:float in [-1.,1.]:
			var tip:=Vector3(23.115*side,h+2.981,.0)
			var a:=Vector3(23.115*side,h+.526,7.421*side)
			var b:=Vector3(23.115*side,h+.526,-7.421*side)
			g.tri(stone,a,b,tip)
			g.tri(stone,tip,b,a)
	else:
		for i in 3:
			g.box(stone,Vector3(5.279,2.532,4.473),Vector3((i-1)*15.34,h+1.766,-3.397))
			g.box(trim,Vector3(5.613,.212,4.69),Vector3((i-1)*15.34,h+3.135,-3.397))
	for k in range(-3,4):
		g.cyl("steel_gray",.204,.212,2.418,Vector3(k*6.617,h+.667,2.771),8)
		g.cyl("roof_modern",.321,.298,.127,Vector3(k*6.617,h+3.128,2.771),8)
	for side:float in [-1.,1.]:
		for k in 12:
			var x:=(k-5.5)*3.808
			var stair:=k%4==1 and side<0
			var bay:=k%4 in [0,3] and side>0
			var dx:=3.042 if bay else (1.571 if stair else 2.511)
			var edge:=7.346 if not bay else 8.631
			if stair:
				g.box(trim,Vector3(3.597,h-.353,.378),Vector3(x,h*.5,-7.11))
				g.box("main_stone_dark",Vector3(2.14,2.711,.222),Vector3(x,1.36,-7.473))
				g.box("roof_transit",Vector3(3.231,.151,2.077),Vector3(x,2.91,-8.197))
				g.box("lamp_glass",Vector3(.784,.062,.128),Vector3(x,2.791,-8.172))
			if bay:
				g.box(stone,Vector3(3.718,h-.438,1.453),Vector3(x,h*.5,7.854))
				g.box(trim,Vector3(3.949,.397,1.681),Vector3(x,h+.193,7.886))
			if k%4==0 and not bay:
				g.cyl("steel_gray",.078,.071,h-.23,Vector3(x-1.676,.317,side*7.441),6)
			for n in range(1 if stair else 0,levels):
				var y:=n*3.158+1.971
				var mat:="bay_glass_cool" if (n+k+variant)%5 else "glass_soft"
				g.box(mat,Vector3(dx,2.166 if bay else 1.779,.112),Vector3(x,y,side*edge))
				g.box("steel_gray",Vector3(.074,2.19 if bay else 1.81,.107),Vector3(x,y,side*(edge+.066)))
				if bay:
					g.box(trim,Vector3(3.777,.878,.248),Vector3(x,y-1.557,8.641))
					g.box("steel_gray",Vector3(dx,.074,.155),Vector3(x,y+.494,8.696))
				else:
					g.box(stone,Vector3(dx+.19,.144,.262),Vector3(x,y-.949,side*(edge+.061)))
					if not stair and (2*n+k+variant)%3==0:
						g.box("yq_ecru",Vector3(.822,.488,.412),Vector3(x+1.351,y-1.034,side*(edge+.183)))
						g.cyl("steel_gray",.181,.181,.04,Vector3(x+1.269,y-1.034,side*(edge+.378)),8,.0,PI*.5)
		for j in levels:
			for k in [-1.,1.]:
				g.box("bay_glass_cool",Vector3(.131,1.671,2.233),Vector3(23.091*side,1.944+j*3.158,k*3.26))
		if variant%2:
			g.box(trim,Vector3(.216,h-.341,2.817),Vector3(23.149*side,h*.5,.0))
	return g.to_mesh()

static func _neighborhoods(w:CampusWorld,north)->void:
	var meshes:=[]
	for i in 6:meshes.append(_apartment(w,i))
	var g:=_geo(w)
	var number:=0
	# Plot groups are aligned with service roads. Leftover parcels are retained
	# as planted gaps, with the tallest blocks north of the river.
	var parcels:=[
		[[-6858.,-6798.,-6717.],[-10547.,-10454.,-10395.]],
		[[-6548.,-6482.,-6416.],[-10553.,-10446.]],
		[[-6301.,-6239.],[-10552.]],
		[[-6131.,-6051.],[-10548.,-10446.]],
		[[-5904.,-5841.,-5774.],[-10547.,-10446.,-10387.]],
		[[-5672.],[-10549.,-10442.,-10391.]],
		[[-6298.,-6209.,-6143.],[-9848.,-9921.]],
		[[-6001.,-5886.,-5824.,-5765.,-5666.],[-10028.,-9919.,-9851.]],
		[[-5982.,-5912.,-5817.,-5750.,-5678.],[-9684.,-9621.,-9566.]],
		[[-6534.,-6471.],[-9623.,-9569.]]
	]
	for parcel in parcels:
		for x:float in parcel[0]:
			for z:float in parcel[1]:
				if north.road_distance(x,z)<37. or absf(x+5998.)<38. and z< -9983. and z> -10142.:continue
				var plot:=Rect2(x-24.92,z-10.51,49.84,21.02)
				var clear:=true
				for bounds in occupied:
					if plot.intersects(bounds):
						clear=false
						break
				if not clear:continue
				var variant:=rng.randi_range(0,5)
				if z> -10200. and variant==4:variant=1
				var h:float=[16.31,19.42,28.91,22.61,35.28,16.31][variant]
				var apt:=MeshInstance3D.new()
				apt.mesh=meshes[variant]
				apt.name="YQResidence%d"%number
				apt.position=Vector3(x,H,z)
				apt.visibility_range_end=869.
				apt.visibility_range_end_margin=67.
				w.buildings_root.add_child(apt)
				_block(w,Vector2(x,z+.51),Vector2(46.41,15.842),h,"住宅","afaa9d")
				_pave(w,g,Vector2(x,z-13.39),Vector2(54.21,6.494),"path_light",.021)
				for side:float in [-1.,1.]:
					for j in 4:
						var p:=Vector2(x+(j-1.5)*12.131,z+(13.59 if side>0 else -18.357))
						if north.road_distance(p.x,p.y)>8.:
							_tree(w,p,"plane" if number%3 else "ginkgo",1.226)
							_tree(w,p+Vector2(3.159,.441),"shrub",1.209)
				if number%3==2:
					HdUtil.bike_row(w,g,x+6.,z-10.57,.0,9,.773)
					_lamp(w,g,Vector2(x+14.71,z-10.684),false)
				number+=1
	g.commit(w.props_root,"YanqingResidentialCourts")
	var markets:=[
		[-6481.,-10385.,.0,["早点","延庆火勺","鲜果蔬菜","妫川书屋","理发店","家常菜馆"]],
		[-6086.,-10385.,.0,["面点铺","烤红薯","修鞋配钥匙","花店","鲜果店","馄饨"]],
		[-5826.,-9799.,.0,["羊汤馆","家常便饭","眼镜店","便利店","理发店","酸奶屋"]],
		[-5882.,-9718.,PI,["馒头坊","生鲜超市","五金店","香油坊","药房","永宁豆腐"]],
		[-6194.,-9801.,.0,["延庆特产","饸饹面","烘焙坊","老街茶馆","干果店","牛肉面"]]
	]
	for i in markets.size():
		var row:Array=markets[i]
		_market(w,Vector2(row[0],row[1]),row[2],row[3],i)
	# Trees flank the approach to town, leaving all crosswalks and sightlines clear.
	var lamps:=_geo(w)
	for i in range(11026,11619,13):
		for side:float in [-1.,1.]:
			var q:Vector3=north.location(i,side*8.74)
			var p:=Vector2(q.x,q.z)
			if absf(q.z+9754.)<22. or absf(q.z+9771.)<16. or absf(q.z+9690.)<9. or absf(q.z+9973.)<8.:continue
			var clear:=true
			for bounds in occupied:
				if bounds.grow(1.).has_point(p):
					clear=false
					break
			if clear:
				_tree(w,p,"ginkgo" if i%4 else "plane",1.198)
				if i%3==0:_lamp(w,lamps,p+Vector2(0,2.17),true,6.)
	lamps.commit(w.props_root,"YQTreesAndLamps")

static func _market(w:CampusWorld,p:Vector2,yaw:float,names:Array,n:int)->void:
	var g:=_geo(w)
	var basis:=Basis(UP,yaw)
	var front:=_v(p,H)
	var dz:=1. if yaw==0. else -1.
	_block(w,p,Vector2(97.22,13.821),6.391,"沿街店铺","998576")
	_pave(w,g,p+Vector2(0,dz*11.71),Vector2(102.,11.87),"path_light",.024)
	g.push_tr(_v(p),yaw)
	g.box("gray_brick" if n%2 else "facade_warm",Vector3(97.11,6.001,13.481),UP*2.981)
	g.box("roof_tile_gray",Vector3(97.52,.368,14.107),UP*6.148)
	g.box("main_stone",Vector3(97.616,.171,14.243),UP*6.391)
	for k in names.size():
		var x:=(k-2.5)*16.102
		var board:String=["sign_brown","yq_red","wood_mid","cinnabar_dark","beam_painted"][(k+2*n)%5]
		g.box(board,Vector3(15.987,1.493,.231),Vector3(x,4.396,6.901))
		g.box("yq_ecru",Vector3(16.02,.104,.503),Vector3(x,5.191,6.949))
		g.box("bay_glass_teal" if k%3 else "bay_glass_bronze",Vector3(15.372,3.291,.172),Vector3(x,1.878,6.793))
		for j in range(-5,6):
			g.box("steel_gray",Vector3(.083,3.51,.193),Vector3(x+j*1.487,1.809,6.846))
			if j%3==0:g.box("lamp_glass",Vector3(2.193,.059,.134),Vector3(x+j*1.487,3.534,7.184))
		g.box("steel_gray",Vector3(15.414,.097,.186),Vector3(x,2.718,6.869))
		g.box("main_stone",Vector3(15.568,.234,.309),Vector3(x,.164,6.901))
		for side in [-1.,1.]:
			g.box("glass_teal",Vector3(1.376,2.542,.148),Vector3(x+side*.704,1.351,7.061))
			g.box("yq_ecru",Vector3(.061,.757,.093),Vector3(x+side*.166,1.174,7.161))
			g.box("yq_red",Vector3(1.4,.079,.051),Vector3(x+side*.704,1.138,7.147))
		HdUtil.text(w,names[k],front+basis*Vector3(x,4.416,7.033),.896,IVORY,yaw,"serif_bold")
		var title:String=names[k]
		# Transom vents, downspouts and heat pumps break up the parapet.
		g.cyl("steel_gray",.064,.072,6.171,Vector3(x-7.862,.08,6.936),7)
		var corner:=x+(6.111 if k%2 else -5.941)
		g.box("yq_ecru",Vector3(1.407,.822,.63),Vector3(corner,5.628,7.073))
		g.cyl("steel_gray",.291,.291,.093,Vector3(corner-.212,5.623,7.376),12,.0,PI*.5)
		for m in range(-3,4):
			g.box("yq_ecru",Vector3(.489,.027,.037),Vector3(corner-.212,5.624+m*.069,7.481))
		# Paper notices, opening plaque and paired handles on the glazed doors.
		g.box("cloth_white",Vector3(.271,.382,.029),Vector3(x+.814,1.598,7.151))
		for m in 5:g.box("steel_gray",Vector3(.168,.013,.014),Vector3(x+.824,1.52+.039*m,7.172))
		g.box("cinnabar",Vector3(.562,.226,.038),Vector3(x-.755,1.817,7.164))
		HdUtil.text(w,"营业中",front+basis*Vector3(x-.755,1.817,7.187),.118,IVORY,yaw)
		var produce:=title in ["鲜果蔬菜","鲜果店","生鲜超市","干果店"]
		var food:=title in ["早点","延庆火勺","烤红薯","馒头坊","永宁豆腐","烘焙坊"]
		if produce or food or title=="花店":
			for stripe in 22:
				var dx:=(stripe-10.5)*.653
				var shade:="cloth_white" if stripe%3==0 else ("cloth_red" if food else "cloth_green")
				g.box(shade,Vector3(.649,.065,2.431),Vector3(x+dx,3.245,8.054),.0,.287)
				g.box(shade,Vector3(.646,.286,.051),Vector3(x+dx,2.782,9.201))
			for j in 4:
				var start:=Vector3(x-5.824+j*1.334,.721,8.416)
				g.box("wood_boat",Vector3(1.311,.824,1.207),start-UP*.228)
				g.box("wood_dark",Vector3(1.257,.122,1.128),start+UP*.229)
				for end in [-1.,1.]:
					g.box("wood_mid",Vector3(1.293,.176,.071),start+Vector3(0,.306,end*.551))
					g.box("wood_mid",Vector3(.063,.177,1.152),start+Vector3(end*.621,.306,0))
				if title=="花店":
					var flower:=front+basis*start
					w.planting.pot(flower.x,flower.z,flower.y+.291,.871)
				elif food:
					g.cyl("yq_soffit",.479,.473,.083,start+UP*.289,21)
					for q in 14:
						var offset:=Vector3(cos(q*2.4),.0,sin(q*2.4))*.107*sqrt(q)
						g.sphere("yq_gold" if title!="馒头坊" else "yq_ecru",.113,start+UP*.394+offset,.513,9,6)
				else:
					for q in 41:
						var off:=Vector3(rng.randf_range(-.501,.502),.366+rng.randf_range(-.03,.109),rng.randf_range(-.442,.436))
						var scale:=rng.randf_range(.069,.11)
						g.sphere(["yq_fruit","yq_honey","yq_pear","yq_fruit"][j],scale,start+off,1.061,7,4)
			w._add_box_collider(front+basis*Vector3(x-3.859,.671,8.41),Vector3(5.483,1.26,1.236))
		elif title=="理发店":
			g.cyl("chrome",.136,.145,1.174,Vector3(x-1.977,1.302,7.238),12)
			for i in 18:
				g.cyl(["yq_red","cloth_white","yq_ocean","cloth_white"][i%4],.127,.127,.058,Vector3(x-1.977,1.369+i*.057,7.369),12)
			g.sphere("lamp_glass",.137,Vector3(x-1.977,2.439,7.369),.77,12,6)
		else:
			# Public-facing merchandise belongs to the shop it stands beside.
			var books:=title in ["妫川书屋","便利店","药房","延庆特产"]
			if books:
				g.box("wood_mid",Vector3(3.47,1.982,.103),Vector3(x+4.28,1.018,7.044))
				for shelf in 5:
					var y:=.198+shelf*.361
					g.box("wood_dark",Vector3(3.593,.054,.502),Vector3(x+4.28,y,7.261))
					for j in 21:
						var h:=rng.randf_range(.217,.311)
						var hue:String=["cloth_red","cloth_white","cloth_yellow","cloth_green","cloth_khaki","cloth_navy"][(j*7+shelf*3)%6]
						g.box(hue,Vector3(.141,h,.256),Vector3(x+2.671+j*.156,y+h*.5+.024,7.294))
			else:
				for scale in [-1.,1.]:
					g.box("wood_mid",Vector3(.451,1.162,.194),Vector3(x+2.37*scale,.608,7.441))
					g.box("wood_dark",Vector3(.412,.93,.098),Vector3(x+2.37*scale,.691,7.537))
		if k%2==0:
			Shore._lantern(w,front+basis*Vector3(x,3.32,8.32),10.74)
			var pot:=front+basis*Vector3(x+5.621,.028,8.394)
			w.planting.pot(pot.x,pot.z,pot.y,1.223)
	g.pop()
	for j in 8:
		var a:=p+Vector2((j-3.5)*12.433,15.41*dz)
		_tree(w,a,"plane" if j%3 else "ginkgo",1.12)
		if j%2==0:_lamp(w,g,a-Vector2(3.,.291),true,4.39)
		if j%4==1:HdUtil.bike_row(w,g,a.x+3.77,a.y,yaw,6,.78)
	for j in range(-36,36):
		var q:=p+Vector2(j*1.318,dz*12.834)
		g.box("tactile",Vector3(1.306,.03,.456),_v(q,.048))
	_people(w,p+Vector2(-44.,dz*11.45),p+Vector2(44.,dz*11.45),9,1.411)
	g.commit(w.buildings_root,"YanqingShops%d"%n)


# Guirui Lake sits in the garden between the China Pavilion and the wooded
# shoulder of Tiantian Hill. The low causeway is a continuous cycle circuit.
const GUIRUI:=Vector2(-6686.,-10062.)
const GUIRUI_RADIUS:=Vector2(59.,31.)
static func _guirui(w:CampusWorld)->void:
	var g:=_geo(w)
	var circuit:=[]
	var prev:=GUIRUI+Vector2(GUIRUI_RADIUS.x,0.)
	w.flat_geo.disc("water",GUIRUI,GUIRUI_RADIUS,H+.113,.123,118)
	w.map_data.waters.append({"c":GUIRUI,"r":GUIRUI_RADIUS,"island":Vector2.ZERO,"name":"妫汭湖"})
	occupied.append(Rect2(GUIRUI-GUIRUI_RADIUS-Vector2(12.,12.),GUIRUI_RADIUS*2.+Vector2(24.,24.)))
	Shore.banks.clear()
	for i in 119:
		var a:=TAU*i/118.
		var radial:=Vector2(cos(a),sin(a))
		var edge:=GUIRUI+GUIRUI_RADIUS*radial
		var trail:=edge+radial*8.65
		circuit.append(trail)
		if i:Shore._wall(prev,edge)
		prev=edge
		var open_view:=(absf(edge.y-GUIRUI.y)<14. and edge.x>GUIRUI.x) or absf(edge.x-GUIRUI.x)<17.
		if i%3==0 and not open_view:
			_tree(w,edge+radial*3.961,"willow" if i%2 else "ginkgo",1.144)
		if i%8==0:_lamp(w,g,trail+radial*3.514,i%16==0)
		if i%9==0 and i>1 and i<116:w.planting.place(4,_v(edge+radial*5.279,H+.046),1.978,atan2(-radial.x,-radial.y),.77)
		if cos(a*9.+1.8)>.01:
			for k in 7:
				var near:=edge+radial.orthogonal()*rng.randf_range(-1.77,1.771)+radial*rng.randf_range(-1.374,1.848)
				Shore._grass(near,rng.randf_range(.477,.828) if open_view else rng.randf_range(.687,1.319),k%4!=3,H+.084)
		else:
			w.planting.place(6,_v(edge,H-.067),rng.randf_range(1.424,3.961),-90.,rng.randf_range(.356,.622))
		if i%7==0:
			for j in 12:
				var p:=edge-radial*rng.randf_range(1.578,4.249)+radial.orthogonal()*rng.randf_range(-2.327,2.483)
				var sw:=rng.randf_range(.131,.343)
				var y:=rng.randf_range(.121,.236)
				g.disc("leaf_dark" if j%3 else "leaf_green",p,Vector2(sw,sw*.927),y,.019,9)
				if j%6==0:
					g.cyl("sedge",.017,.017,.338,_v(p,.119),6)
					for k in 9:
						var yaw:=k*TAU/9.
						var side:=Vector3(cos(yaw),.0,sin(yaw))
						var v:=side.cross(UP)
						var root:=_v(p,.391)
						var tip:=root+side*.112+UP*(.127+.024*sin(k*4.44))
						g.quad("yq_pink",root,root+side*.058+v*.053+UP*.063,tip,root+side*.058-v*.053+UP*.063)
					g.sphere("flower_gold",.041,_v(p,.469),.631,9,6)
	var body:=StaticBody3D.new()
	var hit:=CollisionShape3D.new()
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(Shore.banks)
	hit.shape=shape
	body.add_child(hit)
	body.position=ORIGIN
	body.name="GuiRuiLakeShore"
	w.colliders_root.add_child(body)
	Shore.banks.clear()
	_lane(w,g,circuit,4.046)
	_lane(w,g,[Vector2(GUIRUI.x,-10004.),Vector2(GUIRUI.x,GUIRUI.y+39.65)],4.131)
	_lane(w,g,[Vector2(WEST,GUIRUI.y),Vector2(GUIRUI.x+67.65,GUIRUI.y)],4.037)
	_lane(w,g,[Vector2(GUIRUI.x,GUIRUI.y-39.65),_bank_point(GUIRUI.x)],4.04)
	Shore._lantern(w,_v(GUIRUI+Vector2(68.41,1.47),H+3.64),10.98)
	_sign(w,g,Vector2(-6681.,-10009.),-.38,"妫 汭 湖","← 永宁阁    国际馆 →")
	for i in 3:
		var group:=_orbit(w,"GardenMallards",GUIRUI,Vector2(31.+i*8.,12.+i*3.5),i*2.151,.429)
		var ducks:=Geo.new(w.mats.d)
		ducks.push_tr(UP*(-.086))
		for j in 4:Shore._duck(ducks,Vector2(cos(j*3.23)*.659,-j*1.),sin(j*3.54)*.33,j%3==0)
		ducks.commit(group,"Ducks",false).visibility_range_end=178.
	g.commit(w.props_root,"GuiruiLakeGarden")

static func _expo_walks(w:CampusWorld)->void:
	var g:=_geo(w)
	# The flower walk across the back of the pavilions links the side
	# entrances and the bamboo pergola with the lakeside ramps.
	_lane(w,g,[Vector2(-6892.,-9949.),Vector2(-6803.,-9949.),Vector2(-6748.,-9954.),Vector2(-6678.,-9963.),Vector2(-6551.,-9958.),Vector2(-6451.,-9958.),Vector2(-6349.,-9958.)],4.64,"cycle_sage")
	_lane(w,g,[Vector2(-6803.,-9949.),Vector2(-6803.,-9847.),Vector2(-6803.,-9771.)],4.641)
	_lane(w,g,[Vector2(-6678.,-9963.),Vector2(-6686.,-10004.)],4.36)
	_lane(w,g,[Vector2(-6451.,-9958.),Vector2(-6451.,-10004.)],4.36)
	_lane(w,g,[Vector2(-6551.,-10075.),Vector2(-6483.,-10084.),Vector2(-6413.,-10068.),Vector2(-6349.,-10068.)],4.71)
	var arbor:=_geo(w)
	var origin:=Vector2(-6498.,-9958.)
	for j in 13:
		var x:=origin.x+(j-6)*3.711
		for side:float in [-1.,1.]:
			var p:=Vector3(x,.0,origin.y+side*3.77)
			arbor.cyl("main_stone",.297,.338,.612,p,10)
			arbor.cyl("wood_mid",.147,.174,3.516,p+UP*.533,10)
			for k in [-1.,1.]:
				arbor.cyl_between("wood_dark",p+UP*2.676,p+Vector3(k*.932,3.881,-side*.727),.109,8)
			if (j%4==0 and side>0) or (j%4==2 and side<0):
				w.planting.place(4,p+Vector3(1.66,H+.041,-side*.578),1.931,.0 if side<0 else PI,.776)
				arbor.cyl("lamp_glass",.133,.153,.521,p+Vector3(.0,2.41,-side*.251),8)
				Shore._lantern(w,p+UP*(H+2.73),8.)
			w.planting.scatter(x,p.z+side*1.673,1.734,1.724,41,H+.037,1.241)
			# Winding young shoots rise through the crossbeams.
			for stem in 2:
				var last:=p
				for k in 21:
					var a:=stem*3.11+k*.798
					var branch:=p+Vector3(.218*cos(a),.391+k*.187,.214*sin(a))
					arbor.cyl_between("leaf_dark",last,branch,.031,6)
					var tip:=branch+Vector3(.251*cos(a),.211,.252*sin(a))
					var wing:=(tip-branch).cross(UP)*.261
					arbor.quad("leaf_green",branch,branch.lerp(tip,.47)-wing,tip,branch.lerp(tip,.47)+wing)
					last=branch
		arbor.box("wood_dark",Vector3(.193,.287,8.792),Vector3(x,3.96,origin.y))
	for side:float in [-1.,1.]:
		arbor.box("wood_dark",Vector3(46.04,.296,.22),Vector3(origin.x,3.911,origin.y+side*3.771))
		for j in 9:
			var z:float=origin.y+side*(.133+j*.477)
			arbor.box("wood_mid",Vector3(45.637,.156,.147),Vector3(origin.x,4.183,z))
			for k in 13:
				if j<3 and k%3:continue
				var x:=origin.x+rng.randf_range(-22.,22.)
				w.planting.place(2,Vector3(x,H+4.127,z),rng.randf_range(.911,1.639),-90.,.81)
	for n in 5:
		var z:=-9970.89-n*5.42
		for strip in 2:
			var a:float=-6537.+strip*98.
			for i in 24:
				var x:=a+i*3.372
				var point:=Vector3(x,H+.019,z+sin(.135*x+n*.22)*1.863)
				for k in 12:
					var q:=point+Vector3(rng.randf_range(-1.714,1.722),0.,rng.randf_range(-1.266,1.274))
					w.planting.place(0 if n%2 else 1,q,rng.randf_range(.579,1.046))
				if i%6==4:_tree(w,Vector2(point.x,point.z),"shrub",.712)
	arbor.commit(w.props_root,"ExpoWisteriaWalk")
	# Narrow copses frame the pavilion silhouettes from the lake.
	for j in 473:
		var p:=Vector2(rng.randf_range(-6887.,-6358.),rng.randf_range(-10095.,-9789.))
		var in_china:=p.x> -6791. and p.x< -6557. and p.y> -9923.
		var in_intl:=p.x> -6526. and p.x< -6352. and p.y> -9956.
		if in_china or in_intl:continue
		if p.x> -6543. and p.y> -10000. and p.y< -9962.:continue
		var clear:=true
		for rect in occupied:
			if rect.grow(1.214).has_point(p):
				clear=false
				break
		if not clear:continue
		_tree(w,p,["ginkgo","pine","plane","autumn","shrub","shrub"][j%6],rng.randf_range(.911,1.473))
		if j%5==0:w.planting.scatter(p.x,p.y,3.11,2.47,32,H+.022,1.442)
	# The paths are separate from the flower mesh for independent culling.
	g.commit(w.props_root,"ExpoGardenLinks")


static func _pickup(w:CampusWorld)->void:
	var g:=_geo(w)
	var stop:=Vector2(-6081.37,-9666.25)
	var c:=Vector2(-6068.9,-9663.)
	_pave(w,g,c,Vector2(12.43,45.6),"asphalt",.037)
	_pave(w,g,Vector2(-6061.71,-9680.),Vector2(18.4,8.87),"asphalt",.033)
	_pave(w,g,Vector2(-6066.91,-9645.),Vector2(11.96,8.27),"asphalt",.033)
	# The queue is parallel to the through road, behind the pedestrians.
	for j in 5:
		var z:=-9647.3-j*7.06
		var x:=-6072.96
		var paint:String=["car_silver","car_white","car_blue","car_black","car_white"][j]
		YmyDistrict._add_car(w,x,z,.0,paint,.0,false)
		w.props_root.get_child(-1).position.y=H+.043
		w.colliders_root.get_child(-1).position.y+=H
		for side in [-1.,1.]:g.box("line_white",Vector3(.123,.017,5.671),Vector3(x+side*1.417,.063,z))
		g.box("line_white",Vector3(2.752,.018,.119),Vector3(x,.063,z+2.816))
		if j%2:
			g.box("yq_ecru",Vector3(.706,.191,.341),Vector3(x,1.496,z))
			g.box("lamp_glass",Vector3(.612,.117,.346),Vector3(x,1.498,z))
	g.push_tr(_v(stop),-PI*.5)
	g.box("roof_transit",Vector3(22.32,.154,3.64),Vector3(0,3.361,.0),.0,.052)
	g.box("main_stone_dark",Vector3(22.41,.461,.124),Vector3(0,3.294,1.83))
	g.box("main_stone_dark",Vector3(22.42,.402,.124),Vector3(0,3.433,-1.82))
	for k in range(-4,5):
		var x:=k*2.617
		g.cyl("steel_gray",.086,.092,3.371,Vector3(x,.036,-1.211),8)
		g.cyl_between("steel_gray",Vector3(x,2.43,-1.207),Vector3(x,3.229,1.121),.076,7)
		g.box("steel_gray",Vector3(.095,.163,3.54),Vector3(x,3.276,.0),.0,.052)
		g.box("lamp_glass",Vector3(1.925,.065,.089),Vector3(x,3.204,.0))
		if k%3==0:
			g.box("wood_mid",Vector3(2.193,.061,.46),Vector3(x,.496,-.493))
			for side in [-1.,1.]:g.cyl("black_iron",.055,.054,.419,Vector3(x+side*.851,.046,-.483),7)
	g.pop()
	HdUtil.text(w,"延庆站北广场      出租车候车区",_v(stop,H+3.3)+Vector3(-1.903,.0,.0),.351,IVORY,-PI*.5)
	HdUtil.text(w,"TAXI      延庆站",_v(stop,H+3.432)+Vector3(1.887,.0,.0),.318,IVORY,PI*.5)
	for j in range(-1,2):
		Shore._lantern(w,_v(stop,H+3.022)+Vector3(.0,.0,j*7.192),9.)
		_tree(w,stop+Vector2(-4.21,j*9.341),"ginkgo",1.162)
		w.planting.pot(stop.x-4.291,stop.y+j*9.341+1.442,H+.051,.963)
	_people(w,Vector2(-6084.5,-9677.),Vector2(-6084.5,-9642.),6,.641)
	g.commit(w.props_root,"YanqingStationPickup")

