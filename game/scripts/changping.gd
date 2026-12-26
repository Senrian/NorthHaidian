extends RefCounted
## 昌平西关 • 南口。街网和站址使用世界坐标，窄巷和临街房屋按游戏比例重排。
## The survey plan stores x,z in world metres. Y is always sampled from the terrain.
var world:CampusWorld
var terrain
var mats:Dictionary
var g:Geo
var rng:=RandomNumberGenerator.new()
var shops:=0
const TREE_TYPES:=["plane","ginkgo","pine","poplar","round","autumn"]
const WEST:=Vector2(-1795.6,-4438.)
const GATE:=Vector2(-3487.8,-5203.7)
const STATION:=Vector2(-3370.7,-4907.2)
const HALL:=Vector2(-1614.4,-4154.9)
const MUSEUM:=Vector2(-1865.,-4525.)
const STORE_NAMES:=["早点","果蔬鲜店","家常菜","修车铺","日用百货","粮油副食","面馆","饺子馆","鲜花","早点","烤鸭","米面粮油","小卖部","蔬果超市","涮羊肉","农家院","土特产","烧饼铺","花卉园艺","快递驿站","京味家常菜","专业理发","烙饼摊","电动车修理","彩印","社区生鲜","茶庄","药房","早餐铺","面食店","糕点坊"]

static func build(w:CampusWorld,north)->void:
	var district:=new()
	district._assemble(w,north)

func _assemble(w:CampusWorld,north)->void:
	world=w
	terrain=north
	rng.seed=1243102
	mats=w.mats.d.duplicate()
	var enamel:=StandardMaterial3D.new()
	enamel.albedo_color=Color("214c3e")
	enamel.metallic=.23
	enamel.roughness=.365
	mats["rail_green"]=enamel
	var raised:=StandardMaterial3D.new()
	raised.albedo_color=Color("d43224")
	raised.emission_enabled=true
	raised.emission=Color("bc2417")
	raised.emission_energy_multiplier=.83
	raised.roughness=.52
	mats["station_red"]=raised
	var stucco:=w.mats.d.facade_white.duplicate() as StandardMaterial3D
	stucco.albedo_color=Color("ffa58c")
	mats["soft_red"]=stucco
	# Poly Haven masonry already packaged with the game.
	_masonry("fort","brick_wall_11",2.35,Color(.92,1.056,1.18))
	_masonry("rubble","old_stone_wall_02",2.85,Color(.79,.82,.88))
	g=Geo.new(mats)
	var plan:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/changping.bin"))
	var groups:Dictionary={}
	for lane in plan.lanes:
		var key:=Vector2i(floori(lane[0]/280.),floori(lane[1]/280.))
		if not groups.has(key):groups[key]=[]
		groups[key].append(lane)
	for key in groups:
		for lane in groups[key]:
			var a:=Vector2(lane[0],lane[1])
			var b:=Vector2(lane[2],lane[3])
			var wid:float=lane[4]
			var off:=a.direction_to(b)*.24
			_strip(a-off,b+off,wid,"parking" if wid<3.9 else "asphalt",.044+.004*wid)
			if wid>=5.45 and a.distance_to(b)>7.:
				_strip(a,b,.102,"line_yellow",.091)
		_flush("SideLanes",462.,false)
	_railway(plan.rail)
	groups.clear()
	for lot in plan.homes:
		var key:=Vector2i(floori(lot[0]/164.),floori(lot[1]/164.))
		if not groups.has(key):groups[key]=[]
		groups[key].append(lot)
	for key in groups:
		for lot in groups[key]:
			_building(Vector2(lot[0],lot[1]),lot[2],lot[3],lot[4],lot[5],int(lot[6]))
		_flush("Neighbourhood",491.)
	var planted:=0
	for t in plan.trees:
		if terrain.road_distance(t[0],t[1])>55. and int(t[0]*3)%3==0:continue
		planted+=1
		_tree(Vector2(t[0],t[1]),TREE_TYPES[int(t[2])],t[3])
	_roundabout()
	_gym()
	_museum()
	_station()
	_pass()
	_streets()
	_sidewalks()
	_street_life()
	_island_flowers()
	print("[Changping] ",plan.homes.size()," lots, ",plan.lanes.size()," side-road segments, ",planted," street trees")

func _masonry(id:String,slug:String,span:float,color:Color)->void:
	var m:=StandardMaterial3D.new()
	for suffix in ["_Diffuse","_nor_gl"]:
		var im:=Image.new()
		var err:=im.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://assets/"+slug+suffix+".bin"))
		if err!=OK:continue
		im.generate_mipmaps()
		var tex:=ImageTexture.create_from_image(im)
		if suffix=="_Diffuse":m.albedo_texture=tex
		else:
			m.normal_enabled=true
			m.normal_texture=tex
			m.normal_scale=1.05
	m.albedo_color=color
	m.roughness=.93
	m.uv1_triplanar=true
	m.uv1_world_triplanar=true
	m.uv1_triplanar_sharpness=6.
	m.uv1_scale=Vector3.ONE/span
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats[id]=m

func _flush(id:String,dist:float=285.,shadow:=true)->void:
	var batch:=g.commit(world.buildings_root,"CP_"+id,shadow)
	if batch:
		batch.visibility_range_end=dist
		batch.visibility_range_end_margin=minf(dist*.12,45.)
	g.cache.clear()

func _pick(a:Array)->String:
	return a[rng.randi_range(0,a.size()-1)]

func _p(at:Vector2,dy:float=0.)->Vector3:
	return Vector3(at.x,terrain.height(at.x,at.y)+dy,at.y)

func _flat(v:Vector3)->Vector2:
	return Vector2(v.x,v.z)

func _tree(at:Vector2,kind:String,size:float)->void:
	world.ymy_trees.append({"x":at.x,"z":at.y,"y":terrain.height(at.x,at.y)-.09,"kind":kind,"s":size})

func _solid(mat:String,size:Vector3,mid:Vector3)->void:
	g.box(mat,size,mid)
	world._add_box_collider(g._cur()*mid,size,g._cur().basis.get_euler().y)

func _text(label:String,at:Vector3,size:float,tint:Color,font:String="sans_bold")->void:
	var t:=HdUtil.text(world,label,g._cur()*at,size,tint,g._cur().basis.get_euler().y,font)
	t.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.alpha_cut=Label3D.ALPHA_CUT_DISABLED
	t.visibility_range_end=clampf(205.*size,74.,270.)
	t.visibility_range_end_margin=9.

func _strip(a:Vector2,b:Vector2,width:float,mat:String,rise:float,step:float=3.3)->void:
	# All strips follow the terrain. Keep the main carriageway free of side-road paint.
	var count:=maxi(1,ceili(a.distance_to(b)/step))
	var cols:=maxi(1,ceili(width/3.25))
	var side:=a.direction_to(b).orthogonal()*width
	for row in count:
		var c:=a.lerp(b,float(row)/count)-side*.5
		var d:=a.lerp(b,float(row+1)/count)-side*.5
		for col in cols:
			var l:=side*(float(col)/cols)
			var r:=side*(float(col+1)/cols)
			var center:=(c+d+l+r)*.5
			if terrain.road_distance(center.x,center.y)<5.55:continue
			g.quad(mat,_p(c+l,rise),_p(c+r,rise),_p(d+r,rise),_p(d+l,rise))

func _record(at:Vector2,w:float,d:float,angle:float,title:String="")->void:
	var extent:=Vector2(absf(w*cos(angle))+absf(d*sin(angle)),absf(w*sin(angle))+absf(d*cos(angle)))
	world._record_building(Rect2(at-extent*.5,extent),Color("c4b3a1"),title,Color("907c6e"))

func _park(at:Vector2,angle:float,paint:String)->void:
	YmyDistrict._add_car(world,at.x,at.y,angle,paint,0.,false)
	var car:=world.props_root.get_child(-1) as Node3D
	car.position.y=terrain.height(at.x,at.y)+.085
	var f:=Vector2(sin(angle),cos(angle))
	car.rotation.x=-atan2(_p(at+f*1.5).y-_p(at-f*1.5).y,3.)
	(world.colliders_root.get_child(-1) as Node3D).position.y=car.position.y+.79
	for child in car.get_children():
		if child is GeometryInstance3D:child.visibility_range_end=172.

func _railway(lines:Array)->void:
	# Beijing–Zhangjiakou line. Sleepers and gauge are kept at human scale.
	for segment in lines:
		var a:=Vector2(segment[0],segment[1])
		var b:=Vector2(segment[2],segment[3])
		var dir:=a.direction_to(b)
		var right:=dir.orthogonal()
		var n:=maxi(1,ceili(a.distance_to(b)/4.))
		for k in n:
			var u:=a.lerp(b,float(k)/n)
			var v:=a.lerp(b,float(k+1)/n)
			var c:=(u+v)*.5
			if terrain.road_distance(c.x,c.y)<8.8:continue
			_strip(u,v,3.18,"parking",.08)
			for j in [-.718,.718]:
				var p:=_p(u+right*j,.226)
				var q:=_p(v+right*j,.226)
				var d:=q-p
				g.box("grate_iron",Vector3(.086,.121,d.length()+.015),(p+q)*.5,atan2(d.x,d.z),-asin(d.normalized().y))
			var count:=maxi(1,roundi(u.distance_to(v)/.8))
			for j in count:
				var mid:=_p(u.lerp(v,(j+.5)/count),.126)
				g.box("main_stone_dark",Vector3(2.34,.093,.205),mid,atan2(dir.x,dir.y))
	_flush("JingZhangRail",244.)

func _building(at:Vector2,w:float,d:float,h:float,yaw:float,kind:int)->void:
	if kind>=4:
		_infill(at,w,d,h,yaw,kind==4)
		return
	# Front faces +Z. Service yards and perimeter dwellings have shallow pitched roofs.
	var base:=_p(at)
	var rural:=kind==1
	var shed:=kind==2
	var shop:=kind==3
	var wall:=_pick(["facade_warm","cream_stone","pale_stone","facade_white","light_stone"])
	if rural:wall=_pick(["fort","red_brick_dark","main_stone","facade_warm","red_brick"])
	if shed:wall=_pick(["red_brick_dark","facade_warm","red_brick","main_stone"])
	var half:=w*.5
	var z:=d*.5
	var height:=maxf(3.55,h)
	var floors:=maxi(1,roundi(h/3.26))
	if shed:floors=1
	var step:=height/floors
	var baycount:=maxi(2,roundi(w/(4.9 if shed else 3.2)))
	var stride:=w/baycount
	var panel:=_pick(["bay_glass_soft","bay_glass_cool","bay_glass_soft","bay_glass_teal"])
	g.push_tr(base,yaw)
	_solid(wall,Vector3(w,height+1.18,d),Vector3(0.,height*.5-.59,0.))
	g.box("main_stone_dark",Vector3(w+.115,1.21,d+.118),Vector3(0.,-.20,0.))
	if rural or shed:
		Arch.roof(g,w,d,height,height+(.182 if rural else .107)*d,"roof_tile_dark" if rural else "roof_modern",wall,.42,.119)
		for side in [-1.,1.]:
			g.box("fort" if rural else "grate_iron",Vector3(w+.73,.125,.13),Vector3(0.,height-.105,(z+.43)*side))
		if rural and rng.randf()<.58:
			g.box("red_brick_dark",Vector3(.43,1.78,.51),Vector3(-half+.79,height+.77,.36))
			g.box("main_stone_dark",Vector3(.56,.105,.66),Vector3(-half+.79,height+1.69,.36))
	else:
		g.box("roof_modern",Vector3(w+.31,.25,d+.30),Vector3(0.,height+.113,0.))
		g.box("curb",Vector3(w+.36,.108,d+.36),Vector3(0.,height-.106,0.))
		if floors>=3:
			g.box(wall,Vector3(2.6,1.93,3.52),Vector3(half*.55,height+.86,-.82))
			g.box("roof_modern",Vector3(2.95,.164,3.94),Vector3(half*.55,height+1.87,-.82))
			for side in [-1.,1.]:
				g.box(wall,Vector3(.32,height,.54),Vector3(half*side-.04,height*.5,z-.134))
	for side in [1.,-1.]:
		g.push_tr(Vector3.ZERO,0. if side>0 else PI)
		for f in floors:
			if side>0 and f==0 and shop:continue
			var cy:=(f+.52)*step
			if shed:cy=height*.67
			if side<0 and floors>=3:
				g.box(panel,Vector3(w-1.56,1.66,.075),Vector3(0.,cy,z))
				continue
			for k in baycount:
				var x:=(k-(baycount-1)*.5)*stride
				if f==0 and side>0 and k==baycount/2:
					var door_w:=stride*.78 if shed else 1.62
					var door_h:=minf(4.15,height*.9) if shed else 2.46
					g.box("steel_gray" if shed else ("cinnabar_dark" if rural else "glass_deep"),Vector3(door_w,door_h+.36,.124),Vector3(x,door_h*.5-.18,z+.055))
					g.box("main_stone_dark" if rural else "roof_modern",Vector3(door_w+.59,.155,.96),Vector3(x,door_h+.138,z+.41))
					if rural or shed:
						g.box("black_iron",Vector3(.044,door_h,.04),Vector3(x,door_h*.5,z+.13))
						for s in [-1.,1.]:
							g.box("bronze_gold" if rural else "chrome",Vector3(.05,.26,.062),Vector3(x+s*.132,1.14,z+.163))
					continue
				var win:=stride*(.72 if shed else (.62 if rural else .65))
				var tall:=minf(step*.56,2.04)
				g.box(panel if not rural else "glass_soft",Vector3(win,tall,.076),Vector3(x,cy,z+.018))
				if f<2 and side>0:
					g.box("curb",Vector3(win+.17,.094,.289),Vector3(x,cy-tall*.5,z+.088))
					g.box("steel_gray" if not rural else "wood_dark",Vector3(.056,tall,.098),Vector3(x,cy,z+.042))
					if rural:g.box("wood_dark",Vector3(win,.054,.098),Vector3(x,cy+tall*.24,z+.042))
				if f>0 and side>0 and not rural and k%3==1:
					g.box("light_stone",Vector3(win+.45,.62,.84),Vector3(x,cy-tall*.5,z+.376))
					g.box("steel_gray",Vector3(win+.53,.065,.87),Vector3(x,cy-tall*.5+.329,z+.386))
			if side>0 and f>0 and f%2 and floors>2:
				g.box("curb",Vector3(w+.12,.14,.19),Vector3(0.,step*f,z+.04))
		g.pop()
	for side in [-1.,1.]:
		g.box("metal_lamp",Vector3(.093,height,.095),Vector3((half-.275)*side,height*.5,z+.077))
		if side==1 and floors>1:
			_aircon(half-1.148,step+.571,z)
		if shed or rural or floors<2:continue
		for f in range(floors):
			g.box(panel,Vector3(.095,1.5,1.7),Vector3(half*side,(f+.51)*step,-z*.38))
	if shop:
		var title:String=STORE_NAMES[shops%STORE_NAMES.size()]
		var backing:=_pick(["cinnabar_dark","sign_brown","wood_dark","sign_red","sign_green"])
		shops+=1
		_shopfront(w,d,backing,shops)
		g.box("glass_deep",Vector3(w-.7,2.84,.113),Vector3(0.,1.155,z+.093))
		var n:=ceili(w/1.23)
		for i in n+1:
			g.box("steel_gray",Vector3(.064,2.87,.11),Vector3((i*1./n-.5)*(w-.75),1.163,z+.165))
		g.box(backing,Vector3(w-.35,.873,.215),Vector3(0.,2.92,z+.135))
		_text(title,Vector3(0.,2.91,z+.263),.49,Color("ffdfaf"),"serif_bold" if shops%3 else "sans_bold")
		g.box("canvas_cream" if shops%2 else "cloth_red",Vector3(w-.68,.061,1.24),Vector3(0.,2.47,z+.747),0.,.159)
		g.box(backing,Vector3(w-.68,.171,.058),Vector3(0.,2.307,z+1.356))
		for side in [-1.,1.]:
			g.cyl_between("steel_gray",Vector3(side*(half-.49),1.86,z),Vector3(side*(half-.49),2.36,z+1.34),.035,6)
			if shops%2:
				g.cyl_between("wood_dark",Vector3(side*(half-.8),2.5,z+.8),Vector3(side*(half-.8),2.1,z+.8),.021)
				g.sphere("lantern_red",.192,Vector3(side*(half-.8),2.089,z+.8),1.19,10,5)
	var left:=_flat(g._cur()*Vector3(-half-.49,0.,z+(1.92 if shop else .94)))
	var right:=_flat(g._cur()*Vector3(half+.49,0.,z+(1.92 if shop else .94)))
	g.pop()
	_strip(left,right,4.18 if shop else 1.85,"paving",.083)
	_record(at,w,d,yaw)

func _radial(c:Vector2,a:float,r:float)->Vector2:
	return c+Vector2(cos(a),sin(a))*r

func _ring(c:Vector2,start:float,end:float,r:float,w:float,mat:String,dy:float)->void:
	var sections:=maxi(6,ceili((end-start)*r/1.43))
	for i in sections:
		var a:=lerpf(start,end,float(i)/sections)
		var b:=lerpf(start,end,float(i+1)/sections)
		g.quad(mat,_p(_radial(c,a,r-w*.5),dy),_p(_radial(c,a,r+w*.5),dy),_p(_radial(c,b,r+w*.5),dy),_p(_radial(c,b,r-w*.5),dy))

func _roundabout()->void:
	# Central planting since removal of the former monumental statue (May 2024).
	for item in [[23.2,7.7,"asphalt",.074],[19.21,.29,"curb",.133],[22.68,.126,"line_white",.109],[17.94,2.24,"paving",.091],[9.05,2.97,"plaza",.098],[7.43,.26,"light_stone",.157],[3.95,6.77,"island_grass",.11]]:
		var arc:=PI*.331 if item[0]>18.3 else 0.
		_ring(WEST,PI*.5+arc*1.43,PI*2.5-arc*.58,item[0],item[1],item[2],item[3])
	for i in 8:
		var a:=TAU*i/8.
		_strip(_radial(WEST,a,10.23),_radial(WEST,a,17.05),1.945,"paving",.099)
		for j in 3:
			var phi:=a+.167+j*.21
			var p:=_radial(WEST,phi,14.7)
			if terrain.road_distance(p.x,p.y)>10.:
				_tree(p,["pine","ginkgo","juniper"][j],rng.randf_range(.82,1.13))
				world.planting.scatter(p.x,p.y,.63,.63,6,_p(p).y,.96)
			var petal:=_radial(WEST,phi,11.64)
			_tree(petal,"shrub",.95)
		if i%2==0:
			var p:=_radial(WEST,a+.32,10.63)
			world.planting.place(4,_p(p,.094),1.69,-PI*.5-a-.32,.82)
		for j in 27:
			var p:=_radial(WEST,a+rng.randf_range(.079,.70),rng.randf_range(4.41,7.14))
			world.planting.place(i%2,_p(p,.118),rng.randf_range(.56,.86))
		_tree(_radial(WEST,a,3.09),"shrub",1.51)
	_tree(WEST,"pine",1.77)
	for i in 7:
		var p:=_radial(WEST,i*2.399,rng.randf_range(.43,3.12))
		world.planting.place(6,_p(p,.09),rng.randf_range(.9,2.4),-90.,.71)
	for i in 53:
		var a:=i*TAU/53.
		if PI*.337<a and a<PI*.985:continue
		_ring(WEST,a,a+.054,24.3,.148,"line_white",.107)
	# Rest spot at the southeast end of the garden.
	var b:=_p(WEST+Vector2(11.7,8.7))
	if terrain.road_distance(b.x,b.z)>10.:
		g.push_tr(b,.64)
		HdUtil.bike_row(world,g,0.,0.,0.,5,.765)
		g.pop()
	_flush("XiguanIsland",407.)
	world._add_map_ellipse(WEST,Vector2.ONE*27.,Vector2.ONE*19.34,"road")
	world._add_map_ellipse(WEST,Vector2.ONE*10.54,Vector2.ONE*7.51,"path")

func _canopy(a:float,r:float)->Vector3:
	return Vector3(cos(a)*17.6*r,10.31+(1.-r*r)*3.89,sin(a)*24.12*r)

func _gym()->void:
	# Slender stay cables and four suspension masts over the elliptical gymnasium.
	var base:=_p(HALL)
	_strip(HALL+Vector2(0.,-25.6),HALL+Vector2(0.,25.6),55.,"plaza",.075)
	g.push_tr(base)
	g.disc("main_stone_dark",Vector2.ZERO,Vector2(14.92,21.5),.77,2.84)
	g.disc("bay_glass_teal",Vector2.ZERO,Vector2(14.72,21.3),9.83,9.38)
	g.disc("steel_gray",Vector2.ZERO,Vector2(15.4,22.),10.25,.52)
	for level in [3.71,6.53]:
		g.disc("facade_gray",Vector2.ZERO,Vector2(15.04,21.65),level,.25)
	for i in 72:
		var a:=TAU*i/72.
		var b:=TAU*(i+1)/72.
		var foot:=Vector3(cos(a)*14.77,.323,sin(a)*21.34)
		g.cyl_between("steel_gray",foot,foot+Vector3.UP*9.8,.08,7)
		if i%3==0:
			g.cyl_between("light_stone",foot*Vector3(1.048,1.,1.046)-Vector3.UP,foot*Vector3(1.093,1.,1.082)+Vector3.UP*9.88,.175)
		if i%4==0:
			var p:=Vector3(cos(a)*13.01,4.14,sin(a)*19.64)
			world._add_cyl_collider(base+p,2.74,10.54)
		for j in 7:
			var r:=1.-j/7.
			var r0:=1.-(j+1)/7.
			if j==6:
				g.tri("facade_white",_canopy(a,r),_canopy(b,r),_canopy(a,0.))
			else:
				g.quad("facade_white",_canopy(a,r0),_canopy(a,r),_canopy(b,r),_canopy(b,r0))
			if i%2==0:g.cyl_between("steel_gray",_canopy(a,r),_canopy(a,r0),.037,5)
		g.quad("steel_gray",_canopy(a,1.),_canopy(a,1.)-Vector3.UP*.624,_canopy(b,1.)-Vector3.UP*.624,_canopy(b,1.))
		g.cyl_between("light_stone",_canopy(a,1.),_canopy(b,1.),.079,6)
	for side in [-1.,1.]:
		for end in [-1.,1.]:
			var origin:=Vector3(side*12.62,0.,end*15.24)
			var tip:=origin+Vector3(side*.61,19.24,end*.52)
			g.cyl_between("light_stone",origin-Vector3.UP,tip,.217,14)
			g.cyl_between("steel_gray",tip,tip+Vector3.UP*.91,.096)
			for j in range(-2,3):
				var anchor:=Vector3((8.54+j*3.01)*side,10.38,(14.41-j*3.02)*end)
				var r:=Vector2(anchor.x/17.6,anchor.z/24.12).length()
				anchor.y+=3.89*(1.-r*r)
				g.cyl_between("steel_gray",tip-Vector3.UP*.35,anchor,.033,6)
				g.cyl_between("steel_gray",anchor,anchor+anchor.direction_to(tip)*.37,.084)
	g.push_tr(Vector3(-14.52,0.,0.),-PI*.5)
	g.box("bay_glass_teal",Vector3(14.12,4.36,1.46),Vector3(0.,1.91,-.36))
	g.box("steel_gray",Vector3(15.23,.21,3.45),Vector3(0.,4.06,.87))
	g.box("light_stone",Vector3(15.37,.28,3.54),Vector3(0.,4.31,.87))
	g.box("facade_white",Vector3(12.52,1.54,.27),Vector3(0.,5.16,.23))
	_text("昌 平 体 育 馆",Vector3(0.,5.18,.394),.91,Color("bb332a"))
	for x in [-6.,-3.,0.,3.,6.]:
		g.cyl("steel_gray",.143,.143,4.64,Vector3(x,-.66,2.13),12)
	g.pop()
	g.pop()
	for j in 9:
		var p:=HALL+Vector2(-23.,j*3.05-11.96)
		_strip(p-Vector2(2.53,1.52),p+Vector2(2.53,-1.52),.095,"line_white",.125)
		if j in [0,2,3,6,7]:_park(p,PI*.5,["car_white","car_white","car_gray","car_silver","car_blue","car_black","car_white","car_red"][j])
	_record(HALL,29.6,42.61,0.,"昌平体育馆")
	_flush("Gymnasium",741.)

func _museum()->void:
	var yaw:=.62
	var base:=_p(MUSEUM)
	g.push_tr(base,yaw)
	_solid("cream_stone",Vector3(26.,12.65,19.),Vector3(0.,5.49,0.))
	g.box("bay_glass_bronze",Vector3(18.81,10.71,.61),Vector3(0.,5.62,9.51))
	g.box("main_stone",Vector3(26.73,.487,19.81),Vector3(0.,11.967,0.))
	g.box("light_stone",Vector3(26.82,.182,19.93),Vector3(0.,12.2,0.))
	for side in [-1.,1.]:
		g.box("main_stone",Vector3(3.93,12.13,1.53),Vector3(side*11.28,5.89,9.43))
		for j in 3:
			g.box("light_stone",Vector3(.28,11.52,.41),Vector3(side*(9.86+j*1.33),5.83,10.26))
		for j in 4:
			g.cyl("cinnabar_dark",.217,.217,5.13,Vector3(side*(3.18+j*2.07),-.53,11.27),16)
	g.box("main_stone_dark",Vector3(20.66,.43,3.34),Vector3(0.,4.42,10.58))
	g.box("light_stone",Vector3(20.75,.14,3.44),Vector3(0.,4.68,10.58))
	_text("北 京 明 皇 宫",Vector3(0.,8.15,9.92),1.19,Color("e8ba52"),"title")
	_text("BEIJING  WAXWORKS  PALACE  OF  MING  DYNASTY",Vector3(0.,6.47,9.92),.276,Color("ebb66a"))
	for side in [-1.,1.]:
		for i in 8:
			g.box("bronze_dark",Vector3(.121,4.16,.144),Vector3((i+.55)*1.09*side,1.98,9.84))
		for i in 4:
			var q:=_flat(g._cur()*Vector3(side*11.69,0.,12.9+i*3.2))
			_tree(q,"juniper",1.16)
	var q1:=_flat(g._cur()*Vector3(0.,0.,7.45))
	var q2:=_flat(g._cur()*Vector3(0.,0.,28.99))
	g.pop()
	_strip(q1,q2,24.78,"plaza_light",.089)
	_record(MUSEUM,26.,19.,yaw,"明皇宫")
	_flush("WaxMuseum",551.)

func _station()->void:
	# Looking south from the square, the older pink brick station is on the right.
	var yaw:=-PI+.151
	var base:=_p(STATION)
	g.push_tr(base,yaw)
	var plaza_start:=_flat(g._cur()*Vector3(0.,0.,2.62))
	var plaza_end:=_flat(g._cur()*Vector3(0.,0.,28.42))
	var back:=_flat(g._cur()*Vector3(0.,0.,-10.29))
	# Solid walls around a through hall. The green framed exit and entrance remain open.
	_solid("gate_white",Vector3(23.44,2.46,8.92),Vector3(0.,5.34,0.))
	for s in [-1.,1.]:
		_solid("gate_white",Vector3(5.46,5.14,8.62),Vector3(s*8.934,1.717,0.))
		g.box("main_stone_dark",Vector3(5.58,1.09,.32),Vector3(s*8.88,.007,4.32))
		for j in 3:
			var x:float=s*(7.21+j*1.62)
			g.box("bay_glass_teal",Vector3(1.395,2.48,.117),Vector3(x,1.857,4.351))
			g.box("sign_green",Vector3(.091,2.49,.082),Vector3(x,1.85,4.417))
			g.box("sign_green",Vector3(1.451,.08,.085),Vector3(x,2.39,4.426))
		for z in [4.34,-4.34]:
			_solid("sign_green",Vector3(.18,4.7,.28),Vector3(2.14*s,1.785,z))
			_solid("sign_green",Vector3(.18,4.7,.28),Vector3(5.49*s,1.785,z))
			g.box("glass_soft",Vector3(3.46,1.18,.109),Vector3(s*3.82,3.45,z))
			g.box("sign_green",Vector3(3.44,.141,.161),Vector3(s*3.82,2.91,z))
			g.box("sign_green",Vector3(.091,1.24,.131),Vector3(s*3.82,3.48,z))
		_solid("sign_green",Vector3(.32,5.12,.32),Vector3(s*6.09,1.84,6.71))
		g.box("rail_green",Vector3(3.186,.905,.163),Vector3(s*3.79,3.473,4.635))
		_text("进站口" if s>0 else "出站口",Vector3(s*3.817,3.628,4.777),.32,Color("fffff2"))
		_text("Entrance" if s>0 else "Exit",Vector3(s*3.817,3.258,4.777),.183,Color("fffff2"))
		for j in 3:
			var x:float=s*(2.34+1.479*j)
			for z in [5.08,6.32,7.56]:
				g.cyl("chrome",.026,.026,1.23,Vector3(x,-.118,z))
			for y in [.54,1.069]:
				g.cyl_between("chrome",Vector3(x,y,5.08),Vector3(x,y,7.56),.028)
			world._add_box_collider(g._cur()*Vector3(x,.503,6.32),Vector3(.072,1.13,2.5),yaw)
		for z in [-3.31,0.,3.31]:
			g.box("lamp_glass",Vector3(2.08,.067,.16),Vector3(s*3.76,4.081,z))
	_solid("light_stone",Vector3(4.17,4.86,1.21),Vector3(0.,1.711,3.79))
	g.box("bay_glass_cool",Vector3(3.28,1.65,.094),Vector3(0.,1.666,4.417))
	g.box("main_stone",Vector3(3.6,.09,.49),Vector3(0.,.89,4.53))
	for x in [-.91,0.,.91]:
		g.box("sign_green",Vector3(.062,1.66,.12),Vector3(x,1.667,4.428))
	_text("售 票 处",Vector3(0.,2.936,4.641),.285,Color("164331"))
	g.box("main_stone",Vector3(16.36,.23,3.61),Vector3(0.,4.207,5.667))
	g.box("light_stone",Vector3(16.44,.416,3.662),Vector3(0.,4.488,5.677))
	g.box("sign_green",Vector3(16.53,.079,.106),Vector3(0.,4.627,7.51))
	g.box("curb",Vector3(23.87,.273,9.29),Vector3(0.,6.64,0.))
	g.box("roof_modern",Vector3(24.04,.094,9.45),Vector3(0.,6.799,0.))
	_station_sign()
	for j in range(-1,2):
		var x:=j*2.14
		g.box("metal_lamp",Vector3(.046,.633,.083),Vector3(x,5.007,5.429))

	for x in [-11.43,-9.4,-7.33,-5.25,-3.17,3.17,5.25,7.33,9.4,11.43]:
		var p:=_flat(g._cur()*Vector3(x,0.,9.34))
		var mid:=_p(p,.293)
		g.sphere("main_stone",.238,g._cur().affine_inverse()*mid,.99,14,7)
		world._add_cyl_collider(mid,.226,.477)
	for pair in [Vector2(-8.5,8.5),Vector2(7.3,6.93),Vector2(-9.3,8.24),Vector2(2.9,4.27),Vector2(5.04,11.03),Vector2(14.5,8.29),Vector2(-15.6,10.71),Vector2(.22,5.65)]:
		_visitor(_flat(g._cur()*Vector3(pair.x,0.,pair.y)),yaw+PI+rng.randf_range(-.61,.61),.105)
	for idx in range(5):
		_visitor(_flat(g._cur()*Vector3(idx*6.74-14.1,0.,12.6+idx*.78)),yaw,.106,Vector2(4.51,-.68))
	var historic:=_flat(g._cur()*Vector3(18.51,0.,-.419))
	var bikes:=_flat(g._cur()*Vector3(18.7,0.,9.54))
	var cars:Array=[]
	for x in [-20.9,-17.67,-14.44,14.44,17.67,20.9]:
		cars.append(_flat(g._cur()*Vector3(x,0.,19.14)))
	for s in [-1.,1.]:
		for j in 3:
			var p:=_flat(g._cur()*Vector3(s*24.36,0.,9.26+8.08*j))
			_tree(p,"plane",rng.randf_range(.96,1.28))
			world.planting.place(4,_p(p-Vector2(s*1.02,0.),.088),1.79,yaw+s*PI*.5,.86)
	g.pop()
	_strip(plaza_start,plaza_end,51.,"plaza_light",.097,2.29)
	_strip(back,plaza_start,43.02,"plaza",.096,2.11)
	var along:=Vector2(cos(yaw),-sin(yaw))
	var forward:=Vector2(sin(yaw),cos(yaw))
	for s in [-1.,1.]:
		var bed:Vector2=STATION+along*17.6*s+forward*24.52
		_garden(bed,9.05,yaw)
	for i in cars.size():
		var c:Vector2=cars[i]
		for side in [-1.,1.]:
			var edge:Vector2=c+along*side*1.604
			_strip(edge-forward*2.63,edge+forward*2.63,.105,"line_white",.143)
		if i in [0,2,3,4]:_park(c,yaw+(PI if i%2 else 0.),["car_white","car_black","car_silver","car_blue","car_gray"][i])
	var crossbox:=plaza_start+forward*10.85
	for s in [-1.,1.]:
		_strip(crossbox-along*10.2+forward*2.1*s,crossbox+along*10.2+forward*2.1*s,.128,"line_yellow",.149)
	for j in 13:
		var dx:=j*1.-6.
		for s in [-1.,1.]:
			_strip(crossbox+along*dx-forward*2.1,crossbox+along*(dx+s*4.2)+forward*2.1,.082,"line_yellow",.148,1.1)
	for j in 7:
		var p:=bikes+along*(j-3.)*.76
		g.push_tr(_p(p,.078),yaw+rng.randf_range(-.081,.057))
		Arch.bicycle(g,0.,0.,0.,"bike_yellow" if j%2 else "steel_blue")
		g.pop()
	g.push_tr(_p(historic),yaw)
	_solid("soft_red",Vector3(10.72,5.41,6.87),Vector3(0.,1.87,0.))
	Arch.roof(g,10.72,6.87,4.534,5.783,"roof_tile_gray","soft_red",.42,.125)
	g.box("red_brick",Vector3(.581,2.24,.64),Vector3(3.81,5.61,-.592))
	g.box("curb",Vector3(.71,.176,.74),Vector3(3.81,6.79,-.592))
	g.box("main_stone_dark",Vector3(10.91,.88,7.01),Vector3(0.,-.009,0.))
	for i in range(-2,3):
		var x:=i*2.079
		var bottom:=.535 if i else -.24
		g.box("sign_green",Vector3(1.491,2.71-bottom,.108),Vector3(x,(2.71+bottom)*.5,3.46))
		g.box("glass_soft",Vector3(1.261,2.44-bottom,.084),Vector3(x,(2.56+bottom)*.5,3.506))
		g.box("sign_green",Vector3(.056,2.5-bottom,.084),Vector3(x,(2.61+bottom)*.5,3.543))
		for j in range(1,5):
			g.box("sign_green",Vector3(1.32,.044,.092),Vector3(x,bottom+(2.61-bottom)*.19*j,3.532))
		for j in 13:
			var a:=PI*(j+.5)/13.
			g.box("red_brick",Vector3(.196,.251,.207),Vector3(x+.826*cos(a),2.701+.826*sin(a),3.457),0.,0.,a-PI*.5)
			g.tri("glass_soft",Vector3(x,2.69,3.457),Vector3(x+.73*cos(a+.13),2.69+.73*sin(a+.13),3.457),Vector3(x+.73*cos(a-.13),2.69+.73*sin(a-.13),3.457))
		g.box("sign_green",Vector3(1.49,.079,.168),Vector3(x,2.675,3.476))
	g.box("sign_white",Vector3(.429,1.82,.094),Vector3(-1.042,1.997,3.512))
	for j in 4:_text("南口车站"[j],Vector3(-1.042,2.617-.412*j,3.581),.263,Color("205c42"))
	g.pop()
	_record(STATION,23.44,8.92,yaw,"南口站")
	_record(historic,10.72,6.87,yaw)
	_flush("NankouStation",469.)
	_platform(along,forward,yaw)

func _platform(along:Vector2,forward:Vector2,yaw:float)->void:
	# Platform roof and a short rake of parked passenger coaches, facing the foothills.
	var c:=STATION-forward*12.38
	_strip(c-along*39.,c+along*43.,5.67,"plaza",.119,2.1)
	_strip(c-along*39.-forward*2.24,c+along*43.-forward*2.24,.148,"line_yellow",.156)
	for i in range(-4,5):
		var at:=c+along*8.*i
		g.push_tr(_p(at),yaw)
		_solid("main_stone",Vector3(.319,4.992,.427),Vector3(0.,2.199,0.))
		for s in [-1.,1.]:
			g.cyl_between("steel_gray",Vector3(0.,3.38,0.),Vector3(0.,4.59,s*2.18),.08)
		g.box("steel_gray",Vector3(.21,.319,5.869),Vector3(0.,4.542,0.))
		g.box("roof_modern",Vector3(8.19,.226,6.02),Vector3(0.,4.768,0.))
		g.box("lamp_glass",Vector3(1.26,.074,.097),Vector3(1.8,4.551,0.))
		g.pop()
	var track:=STATION-forward*17.18
	var a:=track-along*27.7
	var b:=track+along*61.9
	_strip(a,b,3.65,"parking",.106,1.6)
	for side in [-1.,1.]:
		for j in 42:
			var p:=_p(a.lerp(b,float(j)/42.)+forward*side*.72,.227)
			var q:=_p(a.lerp(b,float(j+1)/42.)+forward*side*.72,.227)
			g.cyl_between("steel_gray",p,q,.07,6)
	for j in 108:
		g.box("main_stone_dark",Vector3(.216,.13,2.48),_p(a.lerp(b,float(j)/108.),.147),yaw)
	for i in 3:
		var at:=track+along*(-10.3+i*23.04)
		var tilt:=atan2(_p(at+along*10.).y-_p(at-along*10.).y,20.)
		g.push_tr(_p(at,.156),yaw,0.,tilt)
		_solid("rail_green",Vector3(22.47,2.939,3.049),Vector3(0.,2.485,0.))
		g.box("black_iron",Vector3(22.66,.252,3.104),Vector3(0.,1.058,0.))
		g.box("metal_lamp",Vector3(17.99,.561,2.46),Vector3(0.,.69,0.))
		for end in [-1.,1.]:
			g.box("tire",Vector3(.618,2.661,2.26),Vector3(end*11.32,2.31,0.))
			for axle in [-1.,1.]:
				g.cyl_between("grate_iron",Vector3(end*8.43+axle*1.23,.523,-1.11),Vector3(end*8.43+axle*1.23,.523,1.11),.45,16)
			for side in [-1.,1.]:
				g.box("metal_lamp",Vector3(.91,2.664,.067),Vector3(end*10.512,2.549,side*1.537))
				g.box("glass_soft",Vector3(.602,.911,.083),Vector3(end*10.512,2.999,side*1.562))
			g.box("facade_gray",Vector3(3.336,.182,1.426),Vector3(end*7.54,4.369,0.))
		for side in [-1.,1.]:
			for y in [1.59,3.71]:g.box("gold_soft",Vector3(22.32,.071,.036),Vector3(0.,y,side*1.535))
			for j in 12:
				var x:=(j-5.5)*1.637
				g.box("steel_gray",Vector3(1.38,1.176,.036),Vector3(x,2.699,side*1.537))
				g.box("glass_soft" if j%5==0 else "glass_cool",Vector3(1.273,1.063,.036),Vector3(x,2.699,side*1.562))
				g.box("black_iron",Vector3(1.331,.046,.04),Vector3(x,2.918,side*1.588))
		for k in range(-5,6):
			var phi:=k*.236
			g.box("facade_gray",Vector3(22.47,.145,.369),Vector3(0.,3.948+.369*cos(phi),1.439*sin(phi)),0.,atan2(.369*sin(phi),1.439*cos(phi)))
		g.pop()
	_flush("JingZhangPlatform",357.)

func _pass()->void:
	# Nankou south gate: repaired outer masonry, older vault, sloping rubble walls
	# and freestanding screen. The arch is open; only masonry is collidable.
	var yaw:=.356
	var base:=_p(GATE)
	var dir:=Vector2(sin(yaw),cos(yaw))
	var right:=Vector2(cos(yaw),-sin(yaw))
	_strip(GATE+dir*11.12,GATE-dir*21.44,5.42,"plaza",.121,1.62)
	_strip(GATE+dir*6.95-right*23.4,GATE+dir*6.95+right*8.11,7.85,"paving",.084,1.66)
	_strip(GATE-dir*21.1,GATE-dir*49.86,3.84,"parking",.076)
	g.push_tr(base,yaw)
	var radius:=1.71
	var spring:=2.15
	var face:=2.42
	for side in [-1.,1.]:
		_solid("fort",Vector3(3.14,5.97,face*2.),Vector3((radius+1.57)*side,2.056,0.))
		for j in 7:
			for s in [-1.,1.]:
				g.box("main_stone_dark" if j%3==0 else "fort",Vector3(.432,.32,.208),Vector3(side*1.916,spring-.165-.323*j,s*(face+.052)))
		g.box("main_stone_dark",Vector3(3.18,.37,5.12),Vector3(side*3.294,-.022,0.))
		g.box("fort",Vector3(3.18,.158,5.017),Vector3(side*3.29,.221,0.))
	for j in 28:
		var a:=PI*j/28.
		var b:=PI*(j+1)/28.
		var p:=Vector3(radius*cos(a),spring+radius*sin(a),face)
		var q:=Vector3(radius*cos(b),spring+radius*sin(b),face)
		var offset:=Vector3.BACK*face*2.
		g.quad("fort",p,q,Vector3(q.x,5.05,face),Vector3(p.x,5.05,face))
		g.quad("fort",q-offset,p-offset,Vector3(p.x,5.05,-face),Vector3(q.x,5.05,-face))
		g.quad("rubble",p,p-offset,q-offset,q)
		var t:=(a+b)*.5
		for side in [-1.,1.]:
			var key:=Vector3(1.913*cos(t),spring+1.913*sin(t),side*(face+.07))
			g.box("fort" if j%4 else "main_stone_dark",Vector3(.206,.427,.219),key,0.,0.,t-PI*.5)
			var ring:=Vector3(2.174*cos(t),spring+2.174*sin(t),side*(face+.082))
			g.box("main_stone",Vector3(.254,.064,.163),ring,0.,0.,t-PI*.5)
	for side in [-1.,1.]:
		# Existing walls wind a little rather than forming an uninterrupted straight rampart.
		for i in 4:
			var x:float=side*(6.367+i*3.012)
			var height:=4.97-i*.34+rng.randf_range(-.086,.09)
			g.push_tr(Vector3(x,0.,i*.13),side*-.037)
			_solid("rubble",Vector3(3.126,height+1.22,3.472),Vector3(0.,(height-1.22)*.5,0.))
			for s in [-1.,1.]:
				g.box("rubble",Vector3(3.096,height+.614,.755),Vector3(0.,height*.47,s*1.752),0.,-s*.153)
			g.box("fort",Vector3(3.097,.228,3.642),Vector3(0.,height+.063,0.))
			for j in 8:
				var center:=_flat(g._cur()*Vector3(rng.randf_range(-1.29,1.22),0.,rng.randf_range(2.22,2.67)))
				world.planting.place(6,_p(center),rng.randf_range(.29,.87),-90.,.68)
				world.planting.scatter(center.x,center.y,.26,.23,2,_p(center).y)
			g.pop()
		g.box("fort",Vector3(9.792,.291,.377),Vector3(0.,5.151,side*2.244))
	g.box("fort",Vector3(9.774,.194,4.803),Vector3(0.,5.053,0.))
	g.box("main_stone_dark",Vector3(9.881,.107,4.97),Vector3(0.,4.986,0.))
	g.box("light_stone",Vector3(2.066,.473,.131),Vector3(0.,4.633,face+.117))
	_text("南 口",Vector3(0.,4.63,face+.203),.297,Color("484136"),"title")
	world._add_box_collider(base+Vector3.UP*4.48,Vector3(3.56,1.249,4.8),yaw)
	g.pop()
	var screen:=GATE+dir*6.23
	g.push_tr(_p(screen),yaw)
	_solid("fort",Vector3(5.079,2.831,.54),Vector3(0.,1.107,0.))
	g.box("main_stone_dark",Vector3(5.25,.437,.793),Vector3(0.,.05,0.))
	g.box("fort",Vector3(5.241,.15,.64),Vector3(0.,.287,0.))
	for s in [-1.,1.]:
		g.box("main_stone",Vector3(4.297,1.507,.045),Vector3(0.,1.376,s*.279))
		g.box("fort",Vector3(4.127,1.367,.047),Vector3(0.,1.376,s*.304))
		g.box("fort",Vector3(.375,2.39,.725),Vector3(s*2.315,1.27,0.))
		g.box("main_stone",Vector3(5.242,.123,.166),Vector3(0.,2.39,s*.345))
	Arch.roof(g,5.251,.74,2.53,2.867,"roof_tile_dark","fort",.19,.072)
	for i in 33:
		for s in [-1.,1.]:
			g.cyl_between("roof_tile_gray",Vector3((i-16.)*.168,2.939,0.),Vector3((i-16.)*.168,2.426,s*.562),.042,7)
	g.pop()
	var marker:=GATE+dir*3.41-right*4.61
	g.push_tr(_p(marker),yaw-.24)
	_solid("main_stone",Vector3(1.11,.955,.218),Vector3(0.,.483,0.))
	g.box("main_stone_dark",Vector3(1.241,.211,.418),Vector3(0.,.043,0.))
	_text("南口城",Vector3(0.,.673,.122),.132,Color("962a22"),"title")
	g.pop()
	for side in [-1.,1.]:
		var p:Vector2=GATE+dir*9.21+right*side*9.68
		_tree(p,"plane",1.251)
		world.planting.scatter(p.x,p.y,1.24,.96,21,_p(p).y,.97)
		var q:Vector2=GATE-dir*9.17+right*side*6.64
		_tree(q,"ginkgo",1.12)
		world.planting.scatter(q.x,q.y,1.26,1.28,12,_p(q).y)
	_record(GATE,9.7,4.84,yaw,"南口城南城门")
	_flush("NankouFort",464.)
	var watch:=Vector2(-3468.3,-5344.6)
	g.push_tr(_p(watch),-.49)
	_solid("rubble",Vector3(6.25,5.291,6.25),Vector3(0.,1.983,0.))
	for i in 4:
		g.push_tr(Vector3.ZERO,i*PI*.5)
		g.box("rubble",Vector3(7.261,5.63,.916),Vector3(0.,1.989,3.151),0.,-.179)
		for j in 7:
			var h:=rng.randf_range(.061,.647)
			g.box("fort",Vector3(.957,h,.71),Vector3((j-3.)*.961,4.72+h*.5,2.925))
		g.pop()
	g.pop()
	_flush("EastWatch",425.)

func _streets()->void:
	var stops:=[
		[2295,-1.,"昌平体育馆"],[2511,-1.,"昌平西关环岛南"],[2674,-1.,"昌平西关环岛"],
		[4242,1.,"南口路口"],[4375,-1.,"南口站"],[4565,-1.,"南口村西站"],[4663,1.,"南口村北站"]]
	for sector in [Vector2i(2080,3000),Vector2i(3900,5000)]:
		var last:=Vector3.ZERO
		var prev_dir:=Vector3.ZERO
		for i in range(sector.x,sector.y,37):
			for s in [-1.,1.]:
				var skip:=false
				for stop in stops:
					if absf(i-stop[0])<5. and s==stop[1]:skip=true
				var country:=i>=4430
				if skip or (country and s>0.):continue
				var p:Vector3=terrain.location(i,s*6.565)
				var t:Vector3=terrain.location(i)-p
				t.y=0.
				t=t.normalized()
				if terrain.road_distance(p.x,p.z)<6.09:continue
				g.push_tr(p,atan2(t.x,t.z))
				var height:=7.63 if country else 9.25
				g.cyl("steel_gray",.065,.138,height+.14,Vector3(0.,-.14,0.),10)
				g.cyl("main_stone",.197,.274,.396,Vector3(0.,-.073,0.),10)
				g.cyl("metal_lamp",.145,.18,.585,Vector3(0.,.287,0.),10)
				if country:
					for j in 2:
						g.box("grate_iron",Vector3(.139,.101,1.512),Vector3(0.,height+j*.767-.868,0.))
						for sign_ in [-1.,1.]:
							g.cyl("light_stone",.067,.053,.17,Vector3(0.,height+j*.767-.811,.652*sign_),7)
					if not last.is_zero_approx() and last.distance_to(p)<52.:
						for side in [-1.,1.]:
							var a:Vector3=last+prev_dir*side*.65+Vector3.UP*height
							var b:Vector3=p+t*side*.65+Vector3.UP*height
							g.pop()
							_wire(a,b,.476)
							g.push_tr(p,atan2(t.x,t.z))
					last=p
					prev_dir=t
					height-=1.37
				var prev:=Vector3(0.,height-1.247,0.)
				for j in 6:
					var a:=(j+1)*PI/12.
					var q:=Vector3(0.,height-1.247+sin(a)*1.195,1.895*(1.-cos(a)))
					g.cyl_between("steel_gray",prev,q,.061,7)
					prev=q
				g.box("metal_lamp",Vector3(.39,.109,1.021),Vector3(0.,height-.061,2.317))
				g.box("lamp_glass",Vector3(.344,.044,.892),Vector3(0.,height-.139,2.361))
				g.pop()
				world._add_cyl_collider(p+Vector3.UP*2.52,.15,5.08)
			if (i-sector.x)%185==148:_flush("Lighting",320.)
		_flush("Lighting",320.)
		for i in range(sector.x,sector.y,5):
			if i in range(2584,2657):continue
			for s in [-1.,1.]:
				if rng.randf()<.28:continue
				var at:Vector3=terrain.location(i,s*rng.randf_range(7.19,7.68))
				for k in 6:
					var p:=_flat(at)+Vector2(rng.randf_range(-.43,.43),rng.randf_range(-.43,.43))
					world.planting.place(3 if k<4 else (0 if k==5 and i%4==0 else 2),_p(p),rng.randf_range(.24,.47) if k<4 else rng.randf_range(.53,.88))
				if i>4710 and i%4==0:world.planting.place(6,at,rng.randf_range(.69,1.561),-90.,.76)
	for stop in stops:
		_shelter(stop[0],stop[1],stop[2])
		_flush("Stop",173.)
	for interval in [Vector2i(2415,2501),Vector2i(2737,2808),Vector2i(3919,3973),Vector2i(4737,4830),Vector2i(4936,4998)]:
		for i in range(interval.x,interval.y,4):
			var side:=1. if interval.x!=2737 else -1.
			var p:Vector3=terrain.location(i,side*6.438)
			var q:Vector3=terrain.location(i+4,side*6.438)
			if terrain.road_distance(p.x,p.z)<6.21:continue
			g.cyl("steel_gray",.061,.069,.869,p-Vector3.UP*.091,7)
			var u:=q-p
			for level in [.528,.712]:
				g.box("steel_gray",Vector3(.097,.184,u.length()+.051),(p+q)*.5+Vector3.UP*level,atan2(u.x,u.z),-asin(u.normalized().y))
			g.cyl("gold_soft",.065,.069,.108,p+Vector3.UP*.781,7)
		_flush("Guardrail",182.)

func _wire(a:Vector3,b:Vector3,sag:float)->void:
	var last:=a
	for i in 7:
		var t:=(i+1)/7.
		var point:=a.lerp(b,t)-Vector3.UP*(4.*t*(1.-t)*sag)
		g.cyl_between("black_iron",last,point,.014,4)
		last=point

func _shelter(index:int,offset:float,title:String)->void:
	var p:Vector3=terrain.location(index,offset*8.49)
	var facing:Vector3=terrain.location(index)-p
	var yaw:=atan2(facing.x,facing.z)
	var start:Vector3=terrain.location(index-5,offset*8.182)
	var end:Vector3=terrain.location(index+5,offset*8.182)
	_strip(_flat(start),_flat(end),4.42,"paving",.114,1.491)
	g.push_tr(p,yaw)
	for s in [-1.,1.]:
		g.cyl("metal_lamp",.077,.084,3.388,Vector3(s*3.214,-.292,-.532),10)
		g.cyl_between("metal_lamp",Vector3(s*3.214,2.487,-.51),Vector3(s*3.214,3.062,.777),.056)
	g.box("roof_modern",Vector3(7.22,.12,2.38),Vector3(0.,3.107,.13),0.,-.053)
	g.box("sign_red",Vector3(7.29,.153,.113),Vector3(0.,3.089,1.341))
	g.box("steel_gray",Vector3(6.72,.33,.211),Vector3(0.,2.965,-.51))
	_solid("main_stone",Vector3(6.486,1.794,.118),Vector3(0.,1.68,-.539))
	g.box("cinnabar_dark",Vector3(6.412,.554,.084),Vector3(0.,2.341,-.451))
	_text(title,Vector3(0.,2.347,-.392),.276,Color("f9eddc"))
	for s in [-1.,1.]:
		g.box("wood_mid",Vector3(2.47,.088,.431),Vector3(s*1.619,.594,.015))
		for j in [-1.,1.]:
			g.box("metal_lamp",Vector3(.092,.635,.331),Vector3(s*1.619+j*.989,.285,.015))
		for j in 3:
			g.box("wood_mid",Vector3(2.47,.094,.104),Vector3(s*1.619,.857+.144*j,-.198),0.,-.115)
	_visitor(_flat(g._cur()*Vector3(2.46,0.,.97)),yaw-.28,.117)
	if index<4400:_visitor(_flat(g._cur()*Vector3(-1.159,0.,1.046)),yaw-.539,.117)
	var pad:=_flat(g._cur()*Vector3(4.03,0.,0.))
	world.planting.pot(pad.x,pad.y,_p(pad).y+.119,.768)
	g.pop()

func _infill(at:Vector2,w:float,d:float,h:float,yaw:float,rural:bool)->void:
	var mat:=_pick(["facade_warm","main_stone","fort","red_brick_dark"] if rural else ["facade_white","facade_warm","cream_stone","pale_stone"])
	var glass:=_pick(["bay_glass_cool","bay_glass_soft","bay_glass_bronze"])
	g.push_tr(_p(at),yaw)
	_solid(mat,Vector3(w,h+1.01,d),Vector3(0.,h*.5-.505,0.))
	if rural:
		Arch.roof(g,w,d,h,h+d*.176,"roof_tile_gray",mat,.415,.14)
	else:
		g.box("roof_modern",Vector3(w+.28,.189,d+.286),Vector3(0.,h+.084,0.))
	var levels:=maxi(1,roundi(h/3.28))
	for s in [-1.,1.]:
		for i in levels:
			g.box(glass,Vector3(w*.828,1.76,.102),Vector3(0.,(i+.519)*h/levels,s*d*.5))
			if levels>=2:
				g.box("steel_gray",Vector3(.094,1.62,d*.41),Vector3(s*w*.5,(i+.52)*h/levels,0.))
		for i in 3:
			g.box(mat,Vector3(.35,h,.17),Vector3((i-1.)*w*.213,h*.5,s*d*.5))
	g.box("glass_deep" if not rural else "cinnabar_dark",Vector3(1.41,2.75,.184),Vector3(w*.17,1.044,d*.5))
	g.box("main_stone_dark",Vector3(1.87,.12,.76),Vector3(w*.17,2.48,d*.5+.304))
	g.pop()
	_record(at,w,d,yaw)

func _visitor(at:Vector2,yaw:float,dy:float=.095,delta:=Vector2.ZERO)->void:
	if not YmyDistrict._crowd:return
	var top:=_pick(["cloth_navy","cloth_red","cloth_black","cloth_khaki","cloth_white","cloth_denim","cloth_green"])
	var bottom:=_pick(["cloth_denim","cloth_black","cloth_navy"])
	var a:=at
	var b:=at+delta
	if absf(_p(a).y-_p(b).y)>.083:b=at
	YmyDistrict._crowd.add(world,a,b,top,bottom,rng.randf_range(.91,1.2) if a!=b else 0.,{"long_hair":rng.randf()>.49},yaw)
	var track:Dictionary=world.walkers.back()
	track.ground_y=(_p(a).y+_p(b).y)*.5+dy
	track.node.position.y=track.ground_y

func _sidewalks()->void:
	# Align the two continuous sidewalks with the route instead of aligning each slab to the map grid.
	for segment in [Vector2i(2080,2590),Vector2i(2640,2988),Vector2i(3900,4290),Vector2i(4300,4632)]:
		for sign_ in [-1.,1.]:
			for i in range(segment.x,segment.y-2,2):
				var a:Vector3=terrain.location(i,sign_*5.594)
				var b:Vector3=terrain.location(i+2,sign_*5.594)
				var c:Vector3=terrain.location(i+2,sign_*7.317)
				var d:Vector3=terrain.location(i,sign_*7.317)
				var p:Vector3=(a+b)*.5
				if terrain.road_distance(p.x,p.z)<5.08:continue
				var v:=Vector3.UP*.052
				if sign_>0:g.quad("paving",a+v,d+v,c+v,b+v)
				else:g.quad("paving",b+v,c+v,d+v,a+v)
				var dir:=b-a
				var yaw:=atan2(dir.x,dir.z)
				var pitch:=-asin(dir.normalized().y)
				g.box("curb",Vector3(.144,.146,dir.length()+.007),p+Vector3.UP*.018,yaw,pitch)
				if i%12==0:
					var at:=_flat((c+d)*.5)
					if i%24==0 and not (i>4410 and i<4650):
						_tree(at+Vector2(.093,.171),"shrub",rng.randf_range(.52,.91))
					else:
						g.box("grate_iron",Vector3(.265,.023,.517),p.lerp((c+d)*.5,.232)+Vector3.UP*.07,yaw,pitch)
						for j in 6:g.box("black_iron",Vector3(.217,.025,.043),p.lerp((c+d)*.5,.232)+dir.normalized()*(j-2.5)*.075+Vector3.UP*.075,yaw,pitch)
			_flush("Sidewalk",287.,false)

func _street_life()->void:
	# The side of the island facing the highway stays open for cyclists.
	for i in 12:
		var a:=PI*(i+.2)/12.
		var p:=_radial(WEST,a,13.57)
		if terrain.road_distance(p.x,p.y)<7.6:continue
		var angle:=-PI*.5-a
		world.planting.scatter(p.x,p.y,.74,.79,9,_p(p).y,1.18)
		if i%3==1:
			world.planting.place(4,_p(p),1.83,angle,.85)
	for phi in [.247,1.948,2.372,3.747]:
		_visitor(_radial(WEST,phi,9.43),-.55-phi,.117,Vector2(-sin(phi),cos(phi))*2.73)
	for j in range(2167,2561,83):
		var p:Vector3=terrain.location(j,6.476)
		_visitor(_flat(p),.26,.081)
	for j in range(4003,4614,78):
		var p:Vector3=terrain.location(j,-6.817)
		_visitor(_flat(p),-.641,.081)
	for j in 5:
		var p:=HALL+Vector2(-18.93,-5.24+j*1.87)
		_visitor(p,-PI*.5,.097,Vector2(0.,3.66))
	for j in [1,2]:
		var p:Vector2=GATE+Vector2(-3.47-j*.813,6.57+j*.32)
		if j<3:_visitor(p,2.37,.092)
	for ix in [2132,2206,2350,2492,2708,2891,4124,4270,4418,4548,4621]:
		var at:Vector3=terrain.location(ix,7.92)
		var dir:Vector3=terrain.location(ix+3,7.92)-at
		for j in 3:
			var u:=_flat(at)+_flat(dir).normalized()*j*.761
			g.push_tr(_p(u),atan2(dir.x,dir.z)+PI*.52+rng.randf_range(-.119,.117))
			Arch.bicycle(g,0.,0.,0.,"bike_yellow" if j%2 else "bike_blue")
			g.pop()
		_flush("BikeStand",132.)
	# Small groves sit beyond the station yard and the gate.
	for i in 47:
		var p:=STATION+Vector2((i-23)*3.218,51.66-i*.34+rng.randf_range(1.94,7.21))
		_tree(p,"poplar" if i%5 else "autumn",rng.randf_range(.91,1.49))
	for i in 19:
		var p:=GATE+Vector2(23.2+i*.88,rng.randf_range(-12.,18.))
		_tree(p,"pine" if i%2 else "ginkgo",rng.randf_range(.74,1.33))
	for j in 17:
		var p:=GATE+Vector2(j*1.47-8.,13.04+rng.randf_range(-.51,.52))
		if terrain.road_distance(p.x,p.y)<8.06:continue
		_tree(p,"shrub",rng.randf_range(.78,1.23))
		world.planting.scatter(p.x,p.y,.6,.43,11,_p(p).y,1.13)

func _aircon(x:float,y:float,z:float)->void:
	g.box("main_stone",Vector3(1.021,.091,.494),Vector3(x,y-.294,z+.258))
	g.box("gate_white",Vector3(.905,.597,.397),Vector3(x,y,z+.23))
	g.cyl_between("grate_iron",Vector3(x-.127,y,z+.424),Vector3(x-.127,y,z+.461),.218,14)
	for i in 7:
		g.box("steel_gray",Vector3(.45,.019,.021),Vector3(x-.127,y+(i-3.)*.052,z+.469))
	g.box("sign_red",Vector3(.131,.052,.02),Vector3(x+.273,y+.17,z+.432))

func _shopfront(w:float,d:float,backing:String,number:int)->void:
	var half:=w*.5
	var z:=d*.5
	var n:=ceili(w/1.23)
	var step:=(w-.75)/n
	var center:=(number%n+2)%n
	var x0:=(center+.5-n*.5)*step
	for i in n:
		var x:=(i+.5-n*.5)*step
		if i==center:
			g.box("bay_glass_bronze",Vector3(step-.062,2.206,.056),Vector3(x,1.044,z+.207))
			g.box("steel_gray",Vector3(step+.018,.064,.119),Vector3(x,2.152,z+.218))
			for s in [-1.,1.]:
				g.box("chrome",Vector3(.031,.517,.043),Vector3(x+s*.085,1.071,z+.286))
				g.box("metal_lamp",Vector3(.026,2.12,.052),Vector3(x+s*.012,1.062,z+.219))
		else:
			g.box("bay_glass_warm" if (i+number)%4 else "bay_glass_soft",Vector3(step-.086,1.98,.061),Vector3(x,1.228,z+.181))
			g.box("steel_gray",Vector3(step+.02,.102,.194),Vector3(x,.264,z+.222))
			g.box(backing,Vector3(step-.021,.113,.059),Vector3(x,1.026,z+.209))
		if i%5==1 and i!=center:
			g.box("canvas_cream",Vector3(.53,.79,.059),Vector3(x,1.51,z+.236))
			g.box("sign_red",Vector3(.461,.166,.063),Vector3(x,1.775,z+.244))
			for j in 4:
				g.box("wood_mid",Vector3(.252 if j==2 else .341,.03,.031),Vector3(x-.021,1.285+j*.087,z+.268))
	g.box("lamp_glass",Vector3(w-.86,.037,.077),Vector3(0.,2.339,z+.291))
	var shopbase:=g._cur()
	for s in [-1.,1.]:
		var p:=_flat(shopbase*Vector3(s*(half-.698),0.,z+1.065))
		world.planting.pot(p.x,p.y,_p(p,.086).y,.83)
	if number%2==0:
		var q:=_flat(shopbase*Vector3(x0,0.,z+1.79))
		_visitor(q,shopbase.basis.get_euler().y+PI,.091)
	if number%3==0:
		for j in 2:
			var mid:=_flat(shopbase*Vector3(half-1.77-j*.91,0.,z+2.01))
			var height:=_p(mid,.069).y-shopbase.origin.y
			g.push_tr(Vector3(half-1.77-j*.91,height,z+2.01),.198-j*.27)
			Arch.bicycle(g,0.,0.,0.,"bike_blue" if j else "bike_yellow")
			g.pop()
	else:
		_aircon(-half+.97,2.969,z+.284)

func _station_sign()->void:
	# Extruded roof letters cast actual shadows against the plaster.
	for i in 3:
		var x:=(i-1.)*2.14
		var mesh:=TextMesh.new()
		mesh.font=world.mats.fonts.sans_bold
		mesh.font_size=96
		mesh.pixel_size=.0143
		mesh.depth=.118
		mesh.text="南口站"[i]
		g.append_mesh("station_red",mesh,Transform3D(Basis.IDENTITY,Vector3(x,5.782,5.564)))
		g.box("metal_lamp",Vector3(.042,.171,.074),Vector3(x,4.808,5.422))


func _island_flowers()->void:
	var radius:=15.975
	for sector in [Vector2(.17,1.412),Vector2(1.824,2.819),Vector2(3.231,4.466),Vector2(4.989,6.171)]:
		var begin:float=sector.x
		var finish:float=sector.y
		var count:=ceili(radius*(finish-begin)/.243)
		for i in count:
			var phi:=lerpf(begin,finish,(i+.5)/count)
			var p:=_radial(WEST,phi,radius+rng.randf_range(-.664,.354))
			if terrain.road_distance(p.x,p.y)<7.91:continue
			world.planting.place(0 if sin(phi*8.)>-.1 else 1,_p(p),rng.randf_range(.611,.964))
			if i%2==0:
				var q:=_radial(WEST,phi,radius-.855)
				world.planting.place(2,_p(q),rng.randf_range(.52,.78))
			if i%5==0:
				var q:=_radial(WEST,phi,radius+.58)
				var r:=_radial(WEST,phi+1.27/radius,radius+.58)
				g.box("main_stone",Vector3(1.347,.189,.161),_p((q+r)*.5,.061),-PI*.5-phi-.039)
	_flush("Flowerbeds",175.)

func _garden(at:Vector2,w:float,angle:float)->void:
	var dir:=Vector2(cos(angle),-sin(angle))
	var side:=Vector2(sin(angle),cos(angle))
	var upright:=maxi(1,roundi(w/2.6))
	for k in upright:
		var p:=at+dir*((k+.5)*w/upright-w*.5)
		var soil:=_p(p,.145)
		g.push_tr(soil,angle)
		g.box("fort",Vector3(w/upright+.021,.482,.882),Vector3.ZERO)
		g.box("street_soil",Vector3(w/upright,.065,.779),Vector3(0.,.249,0.))
		g.box("light_stone",Vector3(w/upright,.129,.114),Vector3(0.,.233,.441))
		g.pop()
		for j in 9:
			var q:=p+dir*rng.randf_range(-1.058,1.058)+side*rng.randf_range(-.214,.172)
			world.planting.place(k%2,Vector3(q.x,soil.y+.277,q.y),rng.randf_range(.438,.748))
		world._add_box_collider(soil,Vector3(w/upright,.541,.875),angle)
