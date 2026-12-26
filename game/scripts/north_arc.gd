class_name NorthArc
extends RefCounted
## Compressed, continuous northern extension of the walking scene. North = -Z.
const KINDS := ["plane","round","ginkgo","poplar","plane","pine","willow"]
const CARS := ["car_black","car_white","car_silver","car_blue","car_gray","car_white"]
const LAKE := Vector2(-1465,-1440)
static var rng:=RandomNumberGenerator.new()

static func build(w:CampusWorld)->void:
	rng.seed=125184
	for axis in ["EW","NS"]:
		for state in ["red","green"]:
			w.mats.d[axis+state]=w.mats.d["sig_"+state].duplicate()
	var g:=Geo.new(w.mats.d)
	for a in [[-412,-1370,-660],[-835,-1580,-540],[-1120,-1680,-340],[-186,-1260,-630],[-625,-1360,-897]]:
		_road(w,g,false,a[0],a[1],a[2])
	for a in [[-770,-1700,120],[-1210,-1730,170],[-1000,-1120,130],[-588,-1120,-540],[-1500,-1120,-412]]:
		_road(w,g,true,a[0],a[1],a[2])
	for entry in [["后厂村路","HOUCHANGCUN LU",-433.,-782.],["北清路","BEIQING LU",-875.,-1223.],["后厂村路","HOUCHANGCUN LU",-861.,-782.],["北清路","BEIQING LU",-648.,-1223.],["北清路","BEIQING LU",-1139.,-1223.]]:
		HdRoads._road_sign_text(w,g,entry[0],entry[1],entry[2],entry[3],0.)
	g.commit(w.props_root,"NorthernArterials")
	_station(w)
	_tech(w)
	_lake(w)
	_greenbelt(w)

static func _tree(w:CampusWorld,x:float,z:float,kind:String="",s:float=1.)->void:
	w.ymy_trees.append({"kind":KINDS[rng.randi()%6] if kind=="" else kind,"x":x,"z":z,"s":s*rng.randf_range(.82,1.15)})

static func _road(w:CampusWorld,g:Geo,east:bool,line:float,a:float,b:float)->void:
	var yaw:=0. if east else PI/2.
	var start:=Vector3(0,0,line) if east else Vector3(line,0,0)
	var intersections:=[-1120,-835,-625,-412,-186] if east else [-1500,-1210,-1000,-770,-588]
	if east:
		if line==-1500:intersections=[-1120,-835]
		if line==-770:intersections.erase(-625)
		if line==-588:intersections=[-1120,-835]
	elif line==-186:intersections.erase(-1500)
	elif line==-625:intersections.erase(-1500)
	elif line==-412:intersections.erase(-1500)
	var start_vehicle:=w.vehicles.size()
	if east:w._add_path(a,b,line-11,line+11,"road")
	else:w._add_path(line-11,line+11,a,b,"road")
	g.push_tr(start,yaw)
	for i in range(int(a)+3,int(b)-2,6):
		var gap:=false
		for pos in intersections:
			if absf(i-pos)<16:gap=true
		if gap:continue
		var u:=float(i if east else -i)
		for side in [-1.,1.]:
			g.box("line_yellow",Vector3(6,.009,.13),Vector3(u,.055,side*.19))
			g.box("line_white",Vector3(6,.01,.14),Vector3(u,.055,side*10.4))
			for lane in [3.55,7.]:
				g.box("line_white",Vector3(3.,.012,.13),Vector3(u,.055,side*lane))
			g.box("curb",Vector3(6,.15,.27),Vector3(u,.075,side*11.1))
			g.box("paving",Vector3(6,.12,6),Vector3(u,.06,side*14.23))
			if (i-int(a))%12==3:
				var p:=start+Basis(Vector3.UP,yaw)*Vector3(u,0,side*12.28)
				_tree(w,p.x,p.z,"plane",1.1)
				g.box("main_stone_dark",Vector3(1.52,.07,1.52),Vector3(u,.12,side*12.28))
				if (i-int(a))%36==3:
					g.cyl("steel_gray",.073,.165,8.,Vector3(u+2.,0,side*11.72),8)
					g.cyl_between("steel_gray",Vector3(u+2,7.91,side*11.72),Vector3(u+2,8.33,side*9.),.065,6)
					g.box("lamp_glass",Vector3(.48,.12,1.3),Vector3(u+2,8.3,side*9.1))
	for pos in intersections:
		if pos<a or pos>b:continue
		var u:=float(pos if east else -pos)
		for side in [-1.,1.]:
			for j in 19:g.box("line_white",Vector3(3.8,.014,.46),Vector3(u+side*13.8,.061,(j-9)*1.07))
			g.box("line_white",Vector3(.3,.012,10.),Vector3(u+side*17.,.06,-side*5.3))
			g.cyl("metal_lamp",.08,.14,5.,Vector3(u+side*11.8,0,-side*11.9),8)
			g.box("black_iron",Vector3(.25,1.4,.53),Vector3(u+side*11.8,4.3,-side*11.9))
			var axis:="EW" if east else "NS"
			g.box(axis+"red",Vector3(.26,.31,.31),Vector3(u+side*11.8,4.7,-side*11.9))
			g.box(axis+"green",Vector3(.26,.31,.31),Vector3(u+side*11.8,3.9,-side*11.9))
			g.box("sig_off",Vector3(.26,.31,.31),Vector3(u+side*11.8,4.3,-side*11.9))
	g.pop()
	for side in [-1.,1.]:
		var pa:=Vector2(a,line+side*5.2) if east else Vector2(line+side*5.2,b)
		var pb:=Vector2(b,line+side*5.2) if east else Vector2(line+side*5.2,a)
		var n:=maxi(2,int((b-a)/130))
		for i in n:
			HdRoads._moving_car(w,pa if side>0 else pb,pb if side>0 else pa,(i+rng.randf_range(.1,.65))/n,CARS[rng.randi()%6],10.+side)
	if east:
		HdRoads._moving_bus(w,Vector2(a,line+8.7),Vector2(b,line+8.7),.56,8.7,"通勤班车")

	for idx in range(start_vehicle,w.vehicles.size()):
		var v:Dictionary=w.vehicles[idx]
		var u:float=v.a.x if east else v.a.y
		var dir:=signf((v.b.x if east else v.b.y)-u)
		v.axis="EW" if east else "NS"
		v.lane=str(east)+"/"+str(line)+"/"+str(dir)+"/"+str(v.speed)
		v.signals=[]
		for pos in intersections:
			if pos>=a and pos<=b and (pos-u)*dir>0.:v.signals.append((pos-u)*dir-(23. if v.speed==8.7 else 20.))

static func _station(w:CampusWorld)->void:
	var g:=Geo.new(w.mats.d)
	var x:=-386.
	w._add_path(-398,-306,-974,-866,"plaza_light")
	g.box_b("rail_concrete",x-3.7,x+3.7,7.16,7.56,-1650,-700)
	for s in [-1.,1.]:
		g.box("rail_concrete",Vector3(.35,.78,950),Vector3(x+3.61*s,7.94,-1175))
		for u in [-.74,.74]:
			g.box("steel_gray",Vector3(.13,.21,950),Vector3(x+1.65*s+u,7.74,-1175))
	for z in range(-1630,-700,24):
		if abs(z+770)<14 or abs(z+1000)<14 or abs(z+1210)<14:continue
		g.box("rail_concrete",Vector3(2,6.57,2.2),Vector3(x,3.25,z))
		g.box("rail_concrete",Vector3(6.9,.87,2.5),Vector3(x,6.79,z))
		w._add_box_collider(Vector3(x,3.5,z),Vector3(2,7,2.2))
	for z in range(-1648,-700,2):
		g.box("roof_modern",Vector3(6.5,.09,.18),Vector3(x,7.61,z))
	for s in [-1.,1.]:
		g.box("pale_stone",Vector3(7.,.45,98),Vector3(x+s*7.4,8.24,-920))
		g.box("line_yellow",Vector3(.2,.03,98),Vector3(x+s*4.4,8.49,-920))
		g.box("bay_glass_teal",Vector3(.18,4.3,98),Vector3(x+s*10.8,10.52,-920))
		for z in range(-969,-870,5):
			g.cyl("steel_gray",.185,.21,5.8,Vector3(x+s*10.85,8.,z),8)
			g.box("lamp_glass",Vector3(5,.1,.18),Vector3(x+s*7.4,12.6,z))
		for z in range(-964,-872,12):
			g.cyl("rail_concrete",.61,.71,8.2,Vector3(x+s*8.,0,z),8)
		# Pleated membrane and roof trusses, repeated on a 4.5 m bay.
		var section:=[Vector2(10.97,7.82),Vector2(13.75,12.27),Vector2(9.01,16.54),Vector2(0.,15.48)]
		for i in 44:
			var z:=-969.5+2.25*i
			var f0:=1. if i%2==0 else 0.
			for k in 3:
				var u:Vector2=section[k]
				var v:Vector2=section[k+1]
				var bottom:=Vector3(s*.38,.35,0) if k>0 else Vector3.ZERO
				var top:=Vector3(s*.38,.35,0) if k<2 else Vector3(0,.19,0)
				var a:=Vector3(x+s*u.x,u.y,z)+bottom*f0
				var b:=Vector3(x+s*v.x,v.y,z)+top*f0
				var c:=Vector3(x+s*v.x,v.y,z+2.25)+top*(1.-f0)
				var d:=Vector3(x+s*u.x,u.y,z+2.25)+bottom*(1.-f0)
				if s>0.:g.quad("ptfe",a,d,c,b)
				else:g.quad("ptfe",b,c,d,a)
				g.cyl_between("facade_gray",a,b,.039,6)
				if i==0 or i==43:g.cyl_between("steel_gray",a if i==0 else d,b if i==0 else c,.135,8)
				if k==0:g.cyl_between("steel_gray",a,d,.095,8)
		for z in [-969.5,-870.5]:
			g.box("glass_teal",Vector3(6.84,4.1,.14),Vector3(x+s*7.51,10.49,z))
			for j in 6:g.box("steel_gray",Vector3(.094,4.05,.234),Vector3(x+s*(4.43+1.25*j),10.49,z))
		var base:=Vector3(x+s*13.74,10.5,-920.)
		HdUtil.letters(w,"西二旗    Xi’erqi",base,1.34,PI*.5*s,"24343c")
		for z in range(-966,-870,9):
			g.cyl_between("steel_gray",Vector3(x+8.*s,5.55,z),Vector3(x+11.2*s,7.98,z),.17,9)
			g.box("lamp_glass",Vector3(1.82,.1,.22),Vector3(x+8.48*s,7.73,z))
		g.box("steel_gray",Vector3(.31,.31,99.),Vector3(x+s*11.,7.84,-920.))
	for z in [-963.,-884.]:
		HdUtil.tower(w,g,-378.,-361.,z-6.,z+6.,7.5,"steel_gray","glass_teal",{"face":"e","sign":"西二旗站   地铁入口","name":"车站","sign_gh":.7})
		HdUtil.bike_row(w,g,-354,z,PI*.5,12)
	HdUtil.shop_row(w,g,-323,-920,84,12,5,-PI*.5,["便利店","北京小吃","咖啡烘焙","花店","面馆","药房"])
	HdUtil.bus_shelter(w,-448,-784,0.,"后厂村路东口","西二旗   ·   软件园   ·   西北旺")
	for z in range(-953,-889,10):
		Arch.bench(g,-336,z,-PI*.5)
		_tree(w,-333,z,"ginkgo")
	for z in [-898.,-910.,-923.,-938.,-953.]:
		_tree(w,-338.,z,"plane",1.43)
	for i in 12:
		var xx:=rng.randf_range(-353,-339)
		YmyDistrict.add_walker(w,xx,-958,xx,-886,["cloth_red","cloth_black","cloth_white","cloth_navy"][i%4],"cloth_denim",rng.randf_range(.9,1.44),{"bag":true})
	for i in 5:
		var z:=-953.+i*16.5
		for xx in [-358.,-335.]:
			w._lamp(g,xx,z,true)
		if i%2==0:
			HdUtil.manhole(g,-342.,z)
			HdUtil.hydrant(g,-334.,z-3.)
		g.box("pale_stone",Vector3(5.5,.58,11.),Vector3(-367.,.34,z))
		g.box("hedge",Vector3(5.16,.84,10.7),Vector3(-367.,.86,z))
		w._add_box_collider(Vector3(-367.,.57,z),Vector3(5.5,1.2,11.))
		for j in 2:
			if i in [1,3]:_tree(w,-367.,z-3.+j*6.,"plane",.66)
			Arch.bench(g,-363.5,z-3.+j*6.,PI*.5)
	for i in 25:
		var z:=-963.+i*3.25
		if i%6!=0:
			g.cyl("black_iron",.062,.076,.76,Vector3(-356.,0.,z),10)
			g.cyl("line_white",.079,.079,.078,Vector3(-356.,.59,z),10)
		g.box("line_yellow",Vector3(.39,.015,3.21),Vector3(-351.,.083,z))
		for j in 3:
			g.box("main_stone_dark",Vector3(.025,.007,3.21),Vector3(-351.13+j*.13,.094,z))
	for z in [-894.,-952.]:
		HdUtil._box_planter(g,-354.,z,1.5,1.5)
		w.planting.place(2,Vector3(-354.,.49,z),1.26)
		HdUtil.bike_row(w,g,-356.,z,PI*.5,12)
	for z in [-963.,-884.]:
		var centre:=-355.
		if not w.mats.d.has("aqua_roof"):
			var sheet:=w.mats._std("aqua_roof",Color(.033,.63,.66,.71),.28,.08)
			sheet.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		for k in 12:
			var xx:=centre-6.6+k*1.2
			for bay in [-1.,0.,1.]:
				var zz:float=z+bay*3.14
				for side in [-1.,1.]:
					g.box("aqua_roof",Vector3(1.17,.053,1.79),Vector3(xx,4.562,zz+side*.783),0.,side*.492)
					g.box("steel_gray",Vector3(.079,.103,1.82),Vector3(xx+.59,4.482,zz+side*.783),0.,side*.492)
				if k%3==2:g.box("lamp_glass",Vector3(.076,.044,1.96),Vector3(xx,4.08,zz))
			if k in [0,4,7,11]:
				g.box("transit",Vector3(.109,.125,9.54),Vector3(xx,4.068,z))
				for n in 4:
					var zp:float=z+(n-1.5)*3.14
					g.box("transit",Vector3(.15,4.1,.15),Vector3(xx,2.08,zp))
					g.box("steel_gray",Vector3(.28,.32,.28),Vector3(xx,.215,zp))
					w._add_box_collider(Vector3(xx,2.,zp),Vector3(.19,4.,.19))
		for n in 4:g.box("steel_gray",Vector3(14.45,.102,.123),Vector3(centre,4.118,z+(n-1.5)*3.14))
		for side in [-1.,1.]:
			g.box("transit",Vector3(14.6,.28,.13),Vector3(centre,4.11,z+side*4.69))
			Arch.bench(g,-353.,z+side*5.36,0. if side>0 else PI)
		for lane in 6:
			var zz:float=z+(lane-2.5)*1.35
			for xx in [-360.5,-358.,-355.5,-353.,-350.5]:
				g.cyl("steel_gray",.033,.039,1.08,Vector3(xx,.079,zz),9)
			for y in [.38,1.15]:g.cyl_between("chrome",Vector3(-360.5,y,zz),Vector3(-350.5,y,zz),.043,8)
		var label:="A1" if z< -900 else "B"
		w._add_plaque(w.props_root,label+"   西二旗站    进站口",Vector3(-347.69,3.71,z),7.84,.86,"steel_blue",Color.WHITE,.434,PI*.5,"steel_gray")
		for lane in 3:
			var zz:float=z+(lane-1)*2.7
			g.box("steel_gray",Vector3(1.71,1.31,.52),Vector3(-361.63,.69,zz))
			g.box("sig_green",Vector3(.095,.22,.26),Vector3(-360.74,1.14,zz))
		for i in 4:
			var xx:=-347.+i*3.71
			g.box("steel_gray",Vector3(.102,2.5,.103),Vector3(xx,1.29,z+5.45))
			g.box("steel_gray",Vector3(.102,2.5,.103),Vector3(xx,1.29,z-5.45))
	for z in [-943.,-928.,-912.]:
		var pos:=Vector3(-376.2,0.,z)
		HdUtil.bike_row(w,g,pos.x,pos.z,PI*.5,17,.66)
		HdUtil.bike_row(w,g,pos.x+2.9,pos.z,PI*.5,16,.72)
		for offset in [-1.23,1.23,1.66,4.16]:
			g.box("line_white",Vector3(.104,.025,12.),Vector3(pos.x+offset,.088,z))
		w._add_box_collider(pos+Vector3(1.45,.51,0),Vector3(4.6,1.,11.))
	g.commit(w.props_root,"XierqiTransit")
	# A single continuous train run through both stations.
	for v in w.vehicles:
		if v.node.name=="MetroLine13TrainNorth":
			v.a=Vector2(-386,-1620)
			v.b=Vector2(-386,-320)
			v.t=.536
			v.stops=[-920.,-470.]

static func _tech(w:CampusWorld)->void:
	var g:=Geo.new(w.mats.d)
	w._add_path(-762,-491,-896,-790,"plaza")
	for edge in [-781.,-469.]:
		w._add_path(edge-4.,edge+4.,-971,-787,"path")
		for i in 16:
			for side in [-1.,1.]:
				_tree(w,edge+side*7.6,-967.+i*11.5,"plane",1.32)
				_tree(w,edge+side*8.1,-963.+i*11.5,"shrub",1.6)
		for i in 6:w._lamp(g,edge+3.6,-962.+i*32.,true)
	for x in [-748.,-677.,-577.,-505.]:
		for i in 2:
			var z:=-798.5-i*21.5
			g.box("light_stone",Vector3(19,.52,5),Vector3(x,.315,z))
			g.box("garden_hill",Vector3(18.6,.14,4.6),Vector3(x,.59,z))
			w._add_box_collider(Vector3(x,.34,z),Vector3(19,.65,5))
			for j in 8:
				_tree(w,x-8.+j*2.3,z,"shrub",1.5)
				if j%3==0:_tree(w,x-8.+j*2.3,z,"plane",1.32)
			w._lamp(g,x+10.,z,true)
		for j in 2:Arch.bench(g,x-5.+j*10.,-795.)
	for x in [-724.,-529.]:
		HdUtil.bike_row(w,g,x,-819,0.,11)
		for i in 7:
			_tree(w,x-12.+i*4.2,-792.,"shrub",1.6)
	for x in [-640.,-614.]:
		w._lamp(g,x,-806.,true)
		g.box("hedge",Vector3(2.6,.87,15.),Vector3(x,.47,-812.))
		for i in 6:_tree(w,x,-818.+2.3*i,"shrub",1.28)
	for i in 10:
		var x:=-631.+i*1.05
		YmyDistrict.add_walker(w,x,-884.,x,-826.,["cloth_black","cloth_white","cloth_red"][i%3],"cloth_black",1.13+.04*i,{"bag":i%2==0})
	w._add_box_collider(Vector3(-627.,.35,-800.),Vector3(15.4,1.08,4.6))
	for side in [-1.,1.]:
		var x:float=-627.+side*74.
		HdUtil.tower(w,g,x-46,x+46,-891,-827,37.,"steel_gray","glass_teal",{"name":"软件研发楼","face":"s","crown_h":2.4})
		for level in 8:
			var yy:=6.4+level*4.05
			g.box("facade_white",Vector3(94,1.1,65.57),Vector3(x,yy,-859))
			g.box("black_iron",Vector3(94.1,.136,65.64),Vector3(x,yy-.594,-859))
			g.box("chrome",Vector3(94.06,.067,65.63),Vector3(x,yy+.579,-859))
			for j in 23:
				g.box("steel_gray",Vector3(.024,1.07,.05),Vector3(x-44.+j*4.,yy,-826.2))
		for i in 36:
			g.box("black_iron",Vector3(.09,5.67,.21),Vector3(x-45.+i*2.57,2.94,-826.85))
		if side>0:
			g.box("sign_red",Vector3(11.32,3.54,.42),Vector3(x-32.,7.98,-825.94))
			HdUtil.letters(w,"Lenovo",Vector3(x-32.,8.05,-825.56),2.46,0.,"fffdf7")
		for i in 8:
			g.box("hedge",Vector3(4.8,1.,2.2),Vector3(x-39.+i*11.,.6,-811))
			_tree(w,x-39.+i*11.,-811,"ginkgo")
			Arch.bench(g,x-39.+i*11.,-809.)
		for j in 4:
			YmyDistrict.add_walker(w,x-34.,-802.-j,x+39.,-802.-j,"cloth_navy","cloth_khaki",1.21)
	g.box("bay_glass_cool",Vector3(58,7.6,15),Vector3(-627.,26.,-842))
	for yy in [22.1,29.9]:g.box("facade_white",Vector3(58,.78,16),Vector3(-627,yy,-842))
	for i in 15:
		g.box("steel_gray",Vector3(.18,7.8,15.4),Vector3(-654.+3.87*i,26.,-842))
	for i in 9:
		var x:=-654.+6.*i
		var off:=1. if i%2==0 else -1.
		g.cyl_between("steel_gray",Vector3(x,26.-3.5*off,-834.39),Vector3(x+6.,26.+3.5*off,-834.39),.105,8)
	# Entrance planting, pedestrian wayfinding and a covered bicycle stand.
	g.box("main_stone_dark",Vector3(15.4,.53,4.6),Vector3(-627.,.285,-800.))
	g.box("garden_hill",Vector3(15.,.096,4.19),Vector3(-627.,.57,-800.))
	w.planting.scatter(-627.,-800.,7.3,1.82,253,.62,1.35)
	for xx in [-635.,-619.]:
		w.planting.pot(xx,-798.,.08,1.18)
	for xx in [-630.,-626.,-622.]:
		_tree(w,xx,-800.83,"ginkgo",1.19)
		w._add_cyl_collider(Vector3(xx,1.,-800.83),.21,2.)
	for xx in [-637.,-616.]:
		w.planting.place(4,Vector3(xx,.069,-801.9),1.54,0.,.76)
	for x0 in [-647.,-607.]:
		HdUtil.bike_row(w,g,x0,-810.,0.,12)
		for sign_i in [-1.,1.]:
			g.box("steel_gray",Vector3(.106,2.69,.15),Vector3(x0+sign_i*3.86,1.38,-810.73))
		g.box("glass_teal",Vector3(9.8,.095,2.56),Vector3(x0,2.79,-810.),0.,.112)
		for i in 9:
			g.box("steel_gray",Vector3(.056,.089,2.58),Vector3(x0+(i-4)*1.17,2.738,-810.),0.,.112)
	for i in 20:
		var along:=-654.55+i*2.9
		g.box("steel_gray",Vector3(.075,.12,15.98),Vector3(along,21.685,-842.))
		for off in [-5.,5.]:
			g.box("lamp_glass",Vector3(1.76,.085,.124),Vector3(along+1.41,21.69,-842.+off))
	for pos in [Vector2(-620,-795),Vector2(-600,-805),Vector2(-599,-795),Vector2(-645,-798)]:
		_tree(w,pos.x,pos.y,"plane",1.36)
		w._add_cyl_collider(Vector3(pos.x,1.8,pos.y),.196,3.62)
	_guidepost(w,g,-615.,-799.,-.22)
	_guidepost(w,g,-496.,-536.,.15)
	_guidepost(w,g,-433.4,-482.,PI*.5)
	HdRoads._road_sign_text(w,g,"后厂村路","HOUCHANGCUN LU",-635.,-783.,0.)
	g.commit(w.buildings_root,"SoftwareCampus")
	# Vary the building mix by block. Keep footways open on both sides.
	var plots:=[
		[-1080,-862,-966,-796],[-1080,-860,-1185,-1026],[-1080,-866,-1474,-1236],
		[-800,-650,-1178,-1035],[-596,-440,-1176,-1031],[-805,-455,-1471,-1396],
		[-355,-216,-1176,-1032],[-156,65,-1176,-1034],[-157,78,-965,-796],[-336,-211,-851,-800],
		[-797,-552,-740,-608],[-1088,-874,-734,-622],[-157,72,-741,-578],
		[-797,-563,-555,-320],[-1090,-875,-555,-309],[-173,58,-539,-305],
		[-353,-216,-1460,-1250],[-141,115,-1460,-1250],[-1062,-853,-1687,-1531],
		[-799,-656,-975,-902],[-592,-444,-975,-902],[-362,-209,-737,-660],[-535,-439,-738,-670],
		[-780,-649,-1370,-1241],[-595,-440,-1370,-1241],[-358,-218,-1654,-1518]]
	var names:=["西北旺","创新中心","永丰产业园","数码园","研发中心","生命科学","北清路","科创中心"]
	for k in plots.size():
		var rec:Array=plots[k]
		var x1:float=rec[0]
		var x2:float=rec[1]
		var z1:float=rec[2]
		var z2:float=rec[3]
		var block:=Geo.new(w.mats.d)
		var home:=k in [8,10,11,12,13,14,15,17]
		var count:=maxi(1,int((x2-x1)/62.))
		var depth:=maxi(1,int((z2-z1)/57.))
		var dx:=(x2-x1)/count
		var dz:=(z2-z1)/depth
		w._add_path(x1,x2,z2-4,z2,"path_light")
		w._add_path(x1,x1+4,z1,z2-4,"path")
		for i in count:
			var xx:=x1+dx*(i+.5)
			w._add_path(xx+dx*.5-5.,xx+dx*.5,z1,z2-4.,"path")
			for j in depth:
				var zz:=z1+dz*(j+.44)
				var l:=dx*rng.randf_range(.26,.36)
				var b:=minf(dz*.31,11. if home else 24.)
				var hh:=rng.randi_range(4,12)*3.55
				# A public plaza and the accessible mall replace the southern row.
				if k==0 and j==depth-1:
					# Advance the same vegetation stream. This keeps later lakeside trees in place.
					for _index in 18:rng.randf_range(.82,1.15)
					continue
				var name_t:String=names[k%names.size()] if not home else "住宅"
				var options:={"name":name_t,"style":"strip" if home or j%2==1 else "curtain","face":"s"}
				HdUtil.tower(w,block,xx-l,xx+l,zz-b,zz+b,hh,"facade_warm" if home else "facade_white","glass_deep" if home else "glass_teal",options)
				w._add_path(xx-dx*.5+4.,xx+dx*.5-5.,zz+b+7.,zz+b+10.,"path_light")
				for q in [-1.,1.]:
					garden_edge(w,block,xx+q*(l+3.3),zz,b)
				for h in 4:
					_tree(w,xx-l+(h+.5)*l*.5,zz+b+4.3,"plane" if home else "ginkgo")
				if j==depth-1:
					Arch.bench(block,xx-6.,zz+b+6.7)
					YmyDistrict.add_walker(w,xx-l,zz+b+8.,xx+l,zz+b+8.,"cloth_white","cloth_black",1.18)
		block.commit(w.buildings_root,"NorthBlock"+str(k))
	var shops:=Geo.new(w.mats.d)
	for row in [[-993.,-780.],[-942.,-1223.],[-731.,-1014.],[-282.,-1014.]]:
		var signs:=["京味家常菜","牛肉面","鲜花","咖啡","书店","果蔬生鲜","烘焙"]
		if row[1]< -1200.:signs=["早点","图文快印","眼镜店","社区药房","茶馆","包子铺","便利店"]
		if row[1]== -1014.:signs=["超市","咖啡","理发店","文具店","饺子馆","洗衣","米粉"]
		if row[0]!=-993.:HdUtil.shop_row(w,shops,row[0],row[1]-8.,83.,9.,4.9,0.,signs)
		for i in 6:
			var z:float=row[1]-5.31+(i%4)*.54
			YmyDistrict.add_walker(w,row[0]-40.,z,row[0]+40.,z,["cloth_navy","cloth_white","cloth_red"][i%3],"cloth_black",1.03+.074*i,{"long_hair":i%3==1,"bag":i%2==1,"shoe":"shoe_dark"})
		HdUtil.bike_row(w,shops,row[0]-44.,row[1]-5.,0.,6)
		HdUtil.hydrant(shops,row[0]+42.,row[1]-6.)
	shops.commit(w.props_root,"NorthRetail")

static func garden_edge(w:CampusWorld,g:Geo,x:float,z:float,b:float)->void:
	g.box("hedge",Vector3(1.9,.61,b*1.69),Vector3(x,.335,z))
	for n in 3:
		_tree(w,x,z+(n-1)*b*.74,"poplar",1.17)
	for n in 4:
		_tree(w,x,z+(n-1.5)*b*.51,"shrub",1.12)

static func _lake(w:CampusWorld)->void:
	var g:=Geo.new(w.mats.d)
	var r:=Vector2(242,148)
	w.flat_geo.ellipse_ring("water",LAKE,r,Vector2(38,21),.107,156)
	w.flat_geo.disc("island_grass",LAKE,Vector2(38,21),.19,.24,72)
	w.map_data.waters.append({"c":LAKE,"r":r,"island":Vector2(38,21)})
	w._water_wall_ellipse(LAKE,r+Vector2.ONE*.14,148,0.)
	w._add_ellipse_path(LAKE,r+Vector2.ONE*12,r+Vector2.ONE*7,"path_light",.066)
	w._add_path(-1469,-1461,-1284,-1221,"path")
	w._add_path(-1216,-1131,-1443,-1437,"path")
	Arch.pavilion(g,LAKE.x,LAKE.y,.25,5.3,4.1,2.8)
	for i in 17:
		_tree(w,LAKE.x+rng.randf_range(-29.,29.),LAKE.y+rng.randf_range(-10.,2.),"willow")
	# Boardwalk with individual timber joints, low cable railings and viewing platforms.
	for i in 460:
		var a:=TAU*i/460.
		var c:=LAKE+Vector2(cos(a),sin(a))*(r+Vector2.ONE*3.4)
		var v:=Vector2(-sin(a)*(r.x+3.4),cos(a)*(r.y+3.4))
		var angle:=-atan2(v.y,v.x)
		var len:=v.length()*TAU/460.
		g.push_tr(Vector3(c.x,0,c.y),angle)
		for n in 7:
			g.box("wood_mid" if (n+i)%5 else "wood_dark",Vector3(len/7.-.009,.125,4.85),Vector3((n-3)*len/7.,.061,0))
		g.cyl("black_iron",.052,.064,1.06,Vector3(0,0,2.28),7)
		for y in [.36,.59,.81,1.07]:
			g.box("wood_dark" if y>1. else "steel_gray",Vector3(len+.04,.071 if y>1. else .016,.083 if y>1. else .016),Vector3(0,y,2.28))
		if i%14==0:
			Arch.bench(g,0,-2.1)
			Arch.street_lamp(g,1.9,-2.4,0.,3.35)
		g.pop()
		if i%4==0:
			var p:=LAKE+Vector2(cos(a),sin(a))*(r+Vector2.ONE*15)
			if absf(p.x-LAKE.x)>5 and absf(p.y-LAKE.y)>5:_tree(w,p.x,p.y,"willow" if i%3 else "plane",1.33)
		if i%7==0 or (i>101 and i<130):continue
		var p:=LAKE+Vector2(cos(a),sin(a))*(r-Vector2.ONE*rng.randf_range(1.,5.))
		for j in 10:
			var q:=Vector3(p.x+rng.randf_range(-1.4,1.4),.1,p.y+rng.randf_range(-1.4,1.4))
			var tip:=q+Vector3(rng.randf_range(-.26,.26),rng.randf_range(.52,1.45),.1)
			g.cyl_between("leaf_willow",q,tip,.018,4)
			if j%2==0:g.blob("wood_mid",tip,Vector3(.037,.16,.037),4,3)
	# Mossy boulders and ferns are now instanced along the waterline.
	for i in 670:
		var angle:=rng.randf_range(0.,TAU)
		var v:=Vector2(cos(angle),sin(angle))
		var p:=LAKE+v*(r+Vector2.ONE*rng.randf_range(17.,48.))
		if p.y>-1238 or absf(p.x+1465.)<6 or absf(p.y+1440.)<6:continue
		var near_house:=false
		for x in [-1565.,-1465.,-1365.]:
			if p.y<-1593 and absf(p.x-x)<6.:near_house=true
		if not near_house:_tree(w,p.x,p.y,["round","willow","plane","pine","shrub"][i%5],rng.randf_range(.88,1.68))
	for i in 60:
		var p:=LAKE+Vector2(cos(i*2.4),sin(i*2.4))*Vector2(37,20)
		
		_tree(w,p.x,p.y,"shrub",1.4)
	g.commit(w.props_root,"DaoxiangBoardwalk")
	var lodge:=Geo.new(w.mats.d)
	for j in 3:
		var x:=-1565.+j*100
		HdUtil.tower(w,lodge,x-38,x+38,-1688,-1641,15.,"cream_stone","glass_cool",{"name":"湖畔客舍","style":"strip","face":"s"})
		lodge.box("roof_tile_gray",Vector3(82,1.1,50),Vector3(x,15.73,-1664.5))
		w._add_path(x-4,x+4,-1641,-1597,"path")
	for x in [-1540.,-1390.]:
		Arch.pavilion(lodge,x,-1260.,.1,3.,3.4,2.15)
		w._add_path(x-4,x+4,-1271,-1222,"path")
	for i in 21:
		var a:=TAU*(i+.35)/21.
		var p:=LAKE+Vector2(cos(a),sin(a))*(r+Vector2.ONE*6.4)
		w._lamp(lodge,p.x,p.y,true,3.91)
	for i in 4:
		var z:=-1425.+i*6.
		var boat:=Node3D.new()
		w.props_root.add_child(boat)
		var b:=Geo.new(w.mats.d)
		b.blob("wood_dark",Vector3.ZERO,Vector3(1.22,.44,3.6),16,6)
		b.box("wood_mid",Vector3(2.,.15,5.3),Vector3(0,.36,0))
		for sx in [-.82,.82]:
			for sz in [-1.68,1.68]:b.cyl("wood_dark",.06,.066,1.95,Vector3(sx,.4,sz),7)
		b.box("roof_green",Vector3(2.38,.15,4.44),Vector3(0,2.38,0))
		b.commit(boat,"CanopyBoat")
		w.vehicles.append({"node":boat,"kind":"orbit","center":LAKE,"radii":Vector2(115+i*19,58+i*11),"ang":z,"speed":.015+i*.002})
	lodge.commit(w.buildings_root,"LakePavilions")

static func _greenbelt(w:CampusWorld)->void:
	var g:=Geo.new(w.mats.d)
	for zone in [[-1780,-1740,-1710,-390],[-1720,-1160,-878,-798],[-1710,-1165,-412,-392],[-1130,-989,-245,350],[-785,-441,-1710,-1530],[148,235,-1550,-1250],[-168,202,-276,-213]]:
		for i in 220:
			var xx:=rng.randf_range(zone[0],zone[1])
			var zz:=rng.randf_range(zone[2],zone[3])
			if xx< -978. and (absf(zz-90.)<6. or absf(xx+1116.)<4.):continue
			_tree(w,xx,zz,"pine" if i%3==0 else "round",rng.randf_range(.88,1.55))
	# Connect the peripheral forest and suburban strips.
	for area in [[-786,-439,-1729,-1540],[194,480,-1660,-328],[78,178,-736,-315],[-795,-435,-1708,-1550]]:
		for cluster in 28:
			var a:=rng.randf_range(area[0]+17,area[1]-17)
			var b:=rng.randf_range(area[2]+17,area[3]-17)
			var type:String=["poplar","round","pine","plane"][cluster%4]
			for j in 17:
				_tree(w,a+rng.randf_range(-16.,16.),b+rng.randf_range(-16.,16.),type,rng.randf_range(.7,1.75))
	for x in [-1699.,-1510.,-1322.,-1158.]:
		w._add_path(x-2.5,x+2.5,-743.,-384.,"path_light")
	preload("res://scripts/cropland.gd").sow(w,g)
	for j in 8:
		var z:=-697.+j*37.
		for i in 10:
			var x:=-1675.+i*47.
			g.box("light_stone",Vector3(30,3.4,17),Vector3(x,1.7,z))
			for s in [-1.,1.]:
				g.box("roof_tile_gray",Vector3(32,.25,10),Vector3(x,4.48,z+4.72*s),0.,s*.27)
			for h in 7:g.box("glass_cool",Vector3(2.3,1.5,.14),Vector3(x-12+h*4,1.84,z+8.51))
			w._add_box_collider(Vector3(x,1.9,z),Vector3(30,3.8,17))
			w._record_building(Rect2(x-15,z-8.5,30,17),Color(.31,.34,.36),"村舍")
		w._add_path(-1701,-1140,z+12,z+17,"path")
	w._add_path(-1420,-1415,-1200,-817,"sand")
	g.commit(w.buildings_root,"WesternVillage")


static func _guidepost(w:CampusWorld,g:Geo,x:float,z:float,yaw:float)->void:
	var origin:=Vector3(x,0.,z)
	var basis:=Basis(Vector3.UP,yaw)
	g.push_tr(origin,yaw)
	g.box("steel_gray",Vector3(.42,.12,.45),Vector3(0,.119,0))
	g.box("black_iron",Vector3(.17,4.13,.096),Vector3(0,2.2,0))
	var roads:=["←   软件园中街","软件园南街   →","↑   西二旗站"]
	for i in 3:
		var y:=3.98-i*.464
		var xoff:=.62 if i==1 else -.62
		g.box("park_yellow",Vector3(2.22,.428,.128),Vector3(xoff,y,0))
		g.box("black_iron",Vector3(2.21,.019,.139),Vector3(xoff,y-.211,0))
		HdUtil.text(w,roads[i],origin+basis*Vector3(xoff,y,.075),.201,Color("201d17"),yaw)
		HdUtil.text(w,roads[i].replace("←","→") if i==0 else roads[i].replace("→","←"),origin+basis*Vector3(xoff,y,-.075),.201,Color("201d17"),yaw+PI)
	g.box("black_iron",Vector3(1.25,1.62,.146),Vector3(0,1.843,0))
	for i in 7:
		g.box("steel_gray",Vector3(1.19,.012,.158),Vector3(0,1.109+.238*i,0))
		if i<6:HdUtil.text(w,["中关村软件园","园区导览","公共交通","餐饮服务","访客中心","自行车停放"][i],origin+basis*Vector3(0,2.423-i*.238,.08),.101,Color("f4e6c5"),yaw)
	g.pop()
	w._add_box_collider(Vector3(x,1.2,z),Vector3(1.2,2.4,.16),yaw)
