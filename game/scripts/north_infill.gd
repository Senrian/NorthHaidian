extends RefCounted
## Shahe campus precinct, the lower valley and farmland between the villages.
const UP:=Vector3.UP
const SCHOOL:=Vector2(-769.,-2717.)
var g:Geo
var w:CampusWorld
var n
var cp
var rng:=RandomNumberGenerator.new()

static func build(world:CampusWorld,north,streets)->void:
	var nb:=new()
	nb.w=world
	nb.n=north
	nb.cp=streets
	nb._build()

func _build()->void:
	rng.seed=82921
	var town:Array=JSON.parse_string(FileAccess.get_file_as_string("res://assets/rural.bin"))
	var groups:Dictionary={}
	for b in town:
		var key:=Vector2i(floori(float(b[0])/155.),floori(float(b[1])/155.))
		if not groups.has(key):groups[key]=[]
		groups[key].append(b)
	for key in groups:
		for b in groups[key]:
			var at:=Vector2(b[0],b[1])
			var yaw:float=b[5]
			var kind:int=int(b[6])
			var front:=Vector2(sin(yaw),cos(yaw))
			var tangent:=Vector2(front.y,-front.x)
			var store:bool=kind==3
			var sep:float=b[3]*.5
			cp._building(at,b[2],b[3],b[4],yaw,kind)
			if int(b[7])>0:
				var s:=at+front*(sep+3.1)
				var t:=tangent*float(b[2])*.48
				cp._strip(s-t,s+t,6.6,"plaza_light" if store else "paving",.061)
				if rng.randf()>.32:
					var offset:=front*2.54
					var a:=s+offset
					var p:Vector2=n.closest(a.x,a.y)
					if p.distance_to(a)>1.:cp._strip(a,p,3.42,"paving",.06)
				if store:
					if rng.randf()>.32:cp._visitor(s+front*rng.randf_range(.1,1.36),yaw+.36,.106,tangent*2.96)
					if rng.randf()<.52 and n.road_distance(s.x,s.y)>11.:cp._park(s+front*1.93,yaw+PI*.5,["car_white","car_silver","car_red","car_gray","car_white","car_blue"][rng.randi_range(0,5)])
				elif kind==1 and rng.randf()<.78:
					_court(at,yaw,b[2],b[3])
				elif kind==0:
					for j in 3:cp._tree(s+tangent*(j-1.)*6.42+front*2.77,"plane" if j==0 else "ginkgo",.842)
				elif rng.randf()<.72:cp._tree(s+t,"poplar",.92)
		cp._flush("Frontage",558.)
	_school()
	_viaduct(1239,false)
	_viaduct(10421,true)
	for i in [9416,9529,9959,10106,10333,10718]:
		_farm(i)
	print("[Roadside] buildings ",town.size()," · campus, 2 crossings and 6 farm clusters")

func _court(at:Vector2,yaw:float,width:float,depth:float)->void:
	var mat:="fort" if rng.randf()>.4 else "red_brick_dark"
	var base:Vector3=cp._p(at)
	var reach:=4.47
	var len:=width*.5
	var back:=depth*.5
	var m:Geo=cp.g
	m.push_tr(base,yaw)
	for a:float in [-1.,1.]:
		m.box(mat,Vector3(len-1.18,1.86,.272),Vector3(a*(len*.5+.59),.765,back+reach))
		m.box("roof_tile_dark",Vector3(len-1.18,.123,.425),Vector3(a*(len*.5+.59),1.722,back+reach))
		m.box(mat,Vector3(.212,1.886,reach),Vector3(a*len,.763,back+reach*.5))
		m.box("fort",Vector3(.4,2.51,.452),Vector3(a*1.24,1.18,back+reach))
		m.box("cinnabar_dark",Vector3(.208,1.853,.03),Vector3(a*1.241,1.236,back+reach+.231))
		for y in 7:m.box("bronze_gold",Vector3(.095,.053,.013),Vector3(a*1.241,.61+y*.212,back+reach+.254))
	m.box("wood_dark",Vector3(3.12,.197,.89),Vector3(0,2.436,back+reach))
	m.box("roof_tile_dark",Vector3(3.45,.125,1.1),Vector3(0,2.573,back+reach),0.,.148)
	m.pop()
	for a:float in [-1.,1.]:
		var p:=base+Vector3(a*(len*.5+.59),.74,back+reach).rotated(UP,yaw)
		if n.road_distance(p.x,p.z)<8.:continue
		w._add_box_collider(p,Vector3(len-1.19,1.94,.28),yaw)

func _school()->void:
	var y:float=n.height(SCHOOL.x,SCHOOL.y)
	var c:=Vector3(SCHOOL.x,y,SCHOOL.y)
	g=Geo.new(w.mats.d)
	w.mats._std("bh_sandstone",Color("d2baa6"),.72,.059)
	w.mats._std("bh_joint",Color("958574"),.88,.025)
	w.mats._std("bh_gold",Color("ba8b45"),.31,.67)
	var skin:="bh_sandstone"
	var seam:="bh_joint"
	cp._strip(SCHOOL+Vector2(0.,26.),SCHOOL-Vector2(0.,108.),23.1,"plaza",.051)
	cp._strip(SCHOOL+Vector2(64.,2.38),SCHOOL+Vector2(-64.,2.38),14.35,"plaza_light",.059)
	cp._strip(SCHOOL+Vector2(64.,15.12),SCHOOL+Vector2(-64.,15.12),13.17,"plaza",.05)
	w._add_box_collider(c+UP*1.02,Vector3(12.15,2.62,.99))
	g.push_tr(c)
	g.box("main_stone_dark",Vector3(12.56,.46,1.56),Vector3(0,.145,0))
	g.box("light_stone",Vector3(12.18,1.88,.93),Vector3(0,1.319,0))
	HdUtil.letters(w,"北京航空航天大学",c+Vector3(0,1.44,.534),1.059,0.,"bf9049")
	HdUtil.text(w,"B E I H A N G    U N I V E R S I T Y",c+Vector3(0,.682,.491),.187,Color("926b3b"),0.)
	for side:float in [-1.,1.]:
		for ix in 2:
			var x:=side*(16.4+ix*15.51)
			var high:=13.1-ix*4.21
			var width:=8.2-ix*1.9
			var r:=width*.5
			g.push_tr(Vector3(x,0,-.08))
			g.box(skin,Vector3(1.36,high+1.,2.27),Vector3(-r+.68,high*.5-.5,0))
			g.box(skin,Vector3(1.19,high+1.,2.27),Vector3(r-.595,high*.5-.5,0))
			g.box(skin,Vector3(width-2.53,high-5.65,2.27),Vector3(.085,2.64+high*.5,0))
			g.box(skin,Vector3(width,.405,2.27),Vector3(0,high-.2025,0))
			for j in 3:g.box(skin,Vector3(.283,1.858,2.263),Vector3(.1+(j-1)*(width-2.54)*.25,high-1.25,0))
			for j in range(0,floori(high/.909)):
				var at:=.173+j*.909
				if at>high-2.1:continue
				if at<3.9:
					g.box(seam,Vector3(1.36,.02,.012),Vector3(-r+.68,at,1.14))
					g.box(seam,Vector3(1.19,.02,.012),Vector3(r-.595,at,1.14))
				else:g.box(seam,Vector3(width,.023,.014),Vector3(0,at,1.14))
			for j in 5:
				var xx:=(float(j)-2.)*(width-2.49)*.248
				g.box(seam,Vector3(.018,high-5.69,.014),Vector3(xx,high*.5+.999,1.14))
			for sx in [r-.59,-r+.68]:w._add_box_collider(c+Vector3(x+sx,high*.5-.45,0.),Vector3(1.3,high+1.,2.26))
			if ix==0:
				var clk:=Vector3(0.,high-1.3,1.255)
				g.box("steel_gray",Vector3(1.73,1.74,.146),clk)
				g.cyl_between("steel_gray",clk,clk+Vector3.BACK*.183,.792,36)
				g.cyl_between("white_stone",clk,clk+Vector3.BACK*.213,.721,36)
				for j in 12:
					var v:=UP.rotated(Vector3.BACK,PI*j/6.)
					g.box("black_iron",Vector3(.03,.112,.025),clk+v*.598+Vector3.BACK*.227,0.,0.,PI*j/6.)
				for ang in [-1.1,2.51]:
					var a:=UP.rotated(Vector3.BACK,ang)
					g.cyl_between("black_iron",clk+Vector3.BACK*.253,clk+Vector3.BACK*.253+a*.485,.027,6)
			g.pop()
		for j in 21:
			var pos:=Vector3(side*(35.38+1.41*j),.92,0)
			g.box("steel_gray",Vector3(.073,2.53,.08),pos)
			for k in 7:g.box("black_iron",Vector3(.036,2.32,.055),pos+Vector3(side*.2*k,0,0))
			for yy in [-.54,.98]:g.box("steel_gray",Vector3(1.42,.047,.077),pos+UP*yy)
		g.box("bay_glass_cool",Vector3(5.45,3.81,4.25),Vector3(23.49*side,1.805,-.324))
		g.box(skin,Vector3(5.84,.401,4.83),Vector3(23.49*side,3.85,-.324))
		w._add_box_collider(c+Vector3(23.49*side,1.82,-.324),Vector3(5.45,4.,4.25))
		for j in 6:
			var q:=SCHOOL+Vector2(side*16.,-17.-j*13.)
			cp._tree(q,"plane" if j%2 else "ginkgo",1.08)
			cp._tree(q+Vector2(2.,0),"shrub",1.62)
		for j in 4:
			var loc:=SCHOOL+Vector2(side*(20.+j*11.),12.)
			cp._tree(loc,"round",.97)
			cp._visitor(loc+Vector2(0,-3.),side*PI*.5,.08,Vector2(side*7.,0.))
		for j in 2:
			var loc:=SCHOOL+Vector2(47.*side,-32.-j*53.)
			_faculty(loc,43.,21.,18.4,side)
	g.pop()
	_faculty(SCHOOL-Vector2(0,121.),104.,21.,23.7,1.)
	for j in 8:cp._visitor(SCHOOL+Vector2((j%2*2.-1.)*rng.randf_range(6.6,11.5),rng.randf_range(-17.,18.)),rng.randf_range(-2.,1.),.105)
	g.commit(w.buildings_root,"BeihangShahe",true)
	cp._flush("SchoolWalk",385.,false)

func _faculty(at:Vector2,width:float,depth:float,high:float,side:float)->void:
	var p:Vector3=cp._p(at)
	var span:=int(width/3.51)
	g.push_tr(p-g._cur().origin)
	g.box("red_brick_dark",Vector3(width,high+2.,depth),UP*(high*.5-1.))
	g.box("main_stone_dark",Vector3(width+.21,1.6,depth+.26),UP*.28)
	g.box("cream_stone",Vector3(width+.94,.39,depth+.73),UP*high)
	var count:=int(high/3.55)
	for level in count:
		var h:=high*(level+.54)/count
		for wing:float in [-1.,1.]:
			g.box("bay_glass_soft",Vector3(width-2.5,2.14,.183),Vector3(0,h,wing*depth*.5))
			g.box("light_stone",Vector3(width-2.37,.145,.41),Vector3(0,h-1.1,wing*depth*.5))
			g.box("bay_glass_cool",Vector3(.253,2.02,depth-4.51),Vector3(wing*width*.5,h,0))
	for j in span+1:
		var xx:=(float(j)/span-.5)*(width-2.45)
		g.box("red_brick",Vector3(.625,high,.61),Vector3(xx,high*.5,depth*.5))
		g.box("steel_gray",Vector3(.074,high,.24),Vector3(xx+1.65,high*.5,depth*.5))
	g.box("bay_glass_cool",Vector3(10.88,high,1.58),Vector3(0,high*.5,depth*.5))
	g.box("main_stone",Vector3(12.15,.397,4.01),Vector3(0,4.22,depth*.5+1.61))
	g.pop()
	w._add_box_collider(p+UP*(high*.5-1.),Vector3(width,high+2.,depth))
	cp._record(at,width,depth,0.,"教学楼")

func _viaduct(i:int,rail:bool)->void:
	var at:Vector3=n.location(i)
	var tangent:Vector2=n.road[i-5]-n.road[i+5]
	var yaw:=atan2(tangent.x,tangent.y)
	var h:=13.72 if rail else 8.26
	var d:=11.2 if rail else 22.86
	g=Geo.new(w.mats.d)
	g.push_tr(at,yaw)
	for j in range(-10,10):
		var x:float=(j+.5)*26.
		g.box("main_stone_dark",Vector3(26.2,1.26,d-2.),Vector3(x,h-.87,0.))
		g.box("curb",Vector3(26.18,.473,d),Vector3(x,h-.139,0))
		g.box("main_stone",Vector3(26.18,.653,d-1.12),Vector3(x,h-.581,0))
		for s:float in [-1.,1.]:
			var z:=s*(d*.5-.03)
			g.box("main_stone",Vector3(26.17,.926,.327),Vector3(x,h+.49,z))
			g.box("steel_gray",Vector3(26.2,.091,.11),Vector3(x,h+1.34,z))
			for k in 13:g.box("steel_gray",Vector3(.067,.69,.08),Vector3(x-12.+k*2.,h+1.068,z))
			if not rail:
				g.cyl("steel_gray",.06,.095,7.52,Vector3(x,h,z),8)
				g.box("lamp_glass",Vector3(.34,.16,1.14),Vector3(x,h+7.52,z-s*.42))
			else:
				g.box("steel_gray",Vector3(.161,6.67,.161),Vector3(x,h+3.36,z))
				g.box("rear",Vector3(.144,.121,2.54),Vector3(x,h+6.17,z-s*1.18))
				g.box("black_iron",Vector3(26.23,.038,.043),Vector3(x,h+5.81,z-s*2.38))
			var leg:=Vector3(x,h*.5-1.,s*d*.25)
			var base:=g._cur()*Vector3(x,0.,s*d*.25)
			var high:float=h-1.44+at.y-n.height(base.x,base.z)+1.4
			if high>0.:
				g.cyl("main_stone",1.069,.923,high,Vector3(x,h-1.44-high,s*d*.25),14)
				w._add_cyl_collider(base+UP*(h*.5),1.,h+2.)
			g.box("main_stone",Vector3(4.27,.831,d*.42),Vector3(x,h-1.79,s*d*.25))
	g.pop()
	g.commit(w.props_root,"Railviaduct" if rail else "BaigeBridge",true)

func _farm(i:int)->void:
	var heading:Vector2=n.road[i-5]-n.road[i+5]
	var yaw:=atan2(heading.x,heading.y)
	var ax:=Vector2(cos(yaw),-sin(yaw))
	var f:=Vector2(sin(yaw),cos(yaw))
	for s:float in [-1.,1.]:
		var center:Vector2=n.road[i]+ax*s*31.
		for j in 6:
			var at:=center+f*(j-3.)*8.
			if n.road_distance(at.x,at.y)<15.:continue
			var a:=at-ax*11.
			var b:=at+ax*11.
			if n.road_distance(a.x,a.y)<12. or n.road_distance(b.x,b.y)<12.:continue
			var reserved:=false
			for rec in w.map_data.buildings:
				if rec.rect.grow(4.).has_point(at):
					reserved=true
					break
			if reserved:continue
			_greenhouse(at,yaw)
		cp._flush("Hothouses",475.)

func _greenhouse(at:Vector2,yaw:float)->void:
	var loc:Vector3=cp._p(at)
	var q:Geo=cp.g
	q.push_tr(loc,yaw)
	for j in 9:
		var phase:=PI*(j+.5)/9.
		var p:=Vector3(0,2.81*sin(phase)+.16,cos(phase)*3.14)
		q.box("pale_stone" if j<7 else "red_brick_dark",Vector3(22.11,.092,1.132),p,0.,PI*.5-phase)
		for x in 12:q.box("steel_gray",Vector3(.041,.148,1.121),p+Vector3.RIGHT*(x*2.-11.),0.,PI*.5-phase)
	q.box("cream_stone",Vector3(22.09,1.872,5.31),UP*.62)
	q.box("steel_gray",Vector3(22.3,1.76,1.44),UP*.739)
	q.pop()
	w._add_box_collider(loc+UP,Vector3(22.,2.62,5.95),yaw)
	cp._record(at,22.,6.,yaw,"温室")

