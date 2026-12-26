extends RefCounted
const Hill=preload("res://scripts/baiwang.gd")
const TOP=Vector2(-1550,-95)
const REST=[Vector2(-1335,128),Vector2(-1410,-3),Vector2(-1342,-109)]
const GATE=Vector2(-1168,90)

static func build(w:CampusWorld)->void:
	Hill.build(w)
	w.map_data.trails=[Hill.route(),Hill.side_route()]
	var g:=Geo.new(w.mats.d)
	_gate(w,g)
	_tower(w,g)
	_rests(w,g)
	_lighting(w,g)
	_hikers(w)
	g.commit(w.buildings_root,"BaiwangPavilions")
	_trees(w)
	for i in 2:
		var f:=Geo.new(w.mats.d)
		_fence(w,f,w.map_data.trails[i],i)
		f.commit(w.props_root,"TrailFurniture"+str(i))

static func _trees(w:CampusWorld)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=202612
	var patch:=FastNoiseLite.new()
	patch.seed=124
	patch.frequency=.013
	for i in 15600:
		var x:=rng.randf_range(-1797.,-1145.)
		var z:=rng.randf_range(-389.,443.)
		var p:=Vector2(x,z)
		var r:=p.distance_to(TOP)
		if r<22. or p.distance_to(GATE)<14. or (x> -1174. and absf(z-90.)<6.):continue
		if p.distance_to(REST[0])<8.3 or p.distance_to(REST[1])<8.3 or p.distance_to(REST[2])<8.3:continue
		var from_top:=p-TOP
		var view_corridor:=from_top.x>0. and absf(from_top.y-from_top.x*.26)<from_top.x*.95
		if r<24. and view_corridor:continue
		var trail:=Hill.path_distance(x,z)
		if trail<3.52:continue
		var y:=Hill.height(x,z)
		var n:=patch.get_noise_2d(x,z)
		var k:=rng.randf()
		var shade:=n+rng.randf_range(-.31,.34)
		var kind:="pine" if shade<-.14 else ("plane" if shade<.16 else ("autumn" if shade<.38 else "maple"))
		if k<.23:kind="shrub"
		elif k<.32:kind="ginkgo"
		var scale:=rng.randf_range(.82,1.61)
		if trail<5.7:scale*=.81
		if view_corridor and r<95.:scale*=.63
		if y>94. and view_corridor:
			if k>.28:
				kind=["maple","autumn","ginkgo","plane"][i%4]
				scale=clampf((110.-y)*.094,.21,.91)*rng.randf_range(.66,1.07)
			else:
				kind="shrub"
				scale=1.7
		if view_corridor and absf(from_top.y)<from_top.x*.65 and from_top.x<158.:
			if kind=="shrub":scale=minf(scale,.93)
			else:scale=minf(scale,clampf((109.-y-from_top.x*.057)/12.,.09,.86))
		w.ymy_trees.append({"kind":kind,"x":x,"z":z,"s":scale,"y":y-.24*scale})
		if trail<6. and kind!="shrub":
			w._add_cyl_collider(Vector3(x,y+1.1,z),.15*scale,3.)
	for i in 510:
		var x:=rng.randf_range(-1527.,-1458.)
		var z:=rng.randf_range(-139.,-42.)
		var y:=Hill.height(x,z)
		if Hill.path_distance(x,z)<3.62 or y<95.:continue
		var s:=clampf((110.-y)*.087,.12,.85)*rng.randf_range(.6,1.)
		if absf(z+95.)<(1550.+x)*.65:s=minf(s,clampf((109.-y-(1550.+x)*.057)/12.,.11,.86))
		w.ymy_trees.append({"x":x,"z":z,"kind":["maple","autumn","plane","ginkgo","pine"][i%5],"s":s,"y":y-s*.27})
	for i in 290:
		var a:=rng.randf_range(-1.44,4.78)
		var p:=TOP+Vector2(cos(a),sin(a))*rng.randf_range(15.91,23.6)
		if Hill.path_distance(p.x,p.y)<3.7 or (p.x> -1541. and absf(p.y+91.)<7.):continue
		var y:=Hill.height(p.x,p.y)
		w.planting.place([2,3,6][i%3],Vector3(p.x,y-.052,p.y),rng.randf_range(.39,1.47))

static func _gate(w:CampusWorld,g:Geo)->void:
	w._add_path(-1148.,-977.,86.5,93.5,"path")
	w._add_path(-1119.,-1113.,-341.,86.5,"path_light")
	w._add_path(-1119.,-1113.,93.5,236.,"path_light")
	for z in [83.,96.]:
		HdUtil.bike_row(w,g,-1142.,z,0.,7,.79)
		w.planting.pot(-1150.,z)
	for zz in [80.,100.]:
		for j in 15:
			w.ymy_trees.append({"x":-1142.+j*11.,"z":zz,"kind":"plane" if j%3 else "ginkgo","s":1.16})
	for j in 7:w._lamp(g,-1149.+j*27.,94.7,true)
	var centre:=Vector3(-1168.,.06,90.)
	g.push_tr(centre,PI*.5)
	for x in [-8.5,-4.,4.,8.5]:
		for z in [-1.33,1.33]:
			Arch.column(g,x,.0,z,5.06 if absf(x)<5. else 3.95,.295,"cinnabar",16,"cinnabar_dark")
			g.box("main_stone",Vector3(.953,.31,.953),Vector3(x,.109,z))
			g.cyl("main_stone",.41,.52,.423,Vector3(x,.242,z),14)
			w._add_cyl_collider(centre+Vector3(z,2.45,-x),.44,5.)
	Arch.roof(g,9.6,3.9,5.48,6.99,"roof_tile_dark","wood_dark",.86,.16)
	for side in [-1.,1.]:
		g.push_tr(Vector3(side*6.35,0,0))
		Arch.roof(g,4.89,3.52,3.95,5.22,"roof_tile_gray","cinnabar_dark",.56,.13)
		g.box("beam_painted",Vector3(4.46,.52,2.81),Vector3(0,3.69,0))
		for j in 11:
			g.box("wood_dark",Vector3(.083,1.04,.144),Vector3(-1.91+j*.385,.571,0))
		g.box("wood_mid",Vector3(4.1,.11,.21),Vector3(0,1.09,0))
		g.pop()
		w._add_box_collider(centre+Vector3(0,.58,-side*6.35),Vector3(.22,1.15,4.34))
		for j in 5:
			var zz:float=side*(9.8+j*1.74)
			g.box("main_stone",Vector3(1.71,1.26,.58),Vector3(zz,.61,0))
			g.box("roof_tile_gray",Vector3(1.76,.18,.77),Vector3(zz,1.32,0))
	g.box("beam_painted",Vector3(9.13,.71,3.15),Vector3(0,4.89,0))
	for j in 24:
		g.box("cinnabar_dark",Vector3(.13,.156,4.76),Vector3(-4.37+j*.38,5.119,0))
	for side in [-1.,1.]:
		g.box("cinnabar_dark",Vector3(11.33,.205,.179),Vector3(0,4.792,side*2.724))
		for i in 52:
			var x:=-5.524+.2166*i
			g.cyl_between("roof_tile_gray",Vector3(x,7.186,0.),Vector3(x,4.981,side*2.858),.077,7)
		for j in 16:
			g.box("gold_soft",Vector3(.148,.067,.14),Vector3((j-7.5)*.565,4.917,side*1.594))
	for x in [-4.,4.]:
		g.cyl("bronze",.02,.02,.68,Vector3(x,4.17,2.197),8)
		g.sphere("lantern_red",.298,Vector3(x,3.971,2.197),1.14,16,8)
		g.cyl("gold_soft",.064,.053,.29,Vector3(x,3.354,2.197),8)
		g.box("cinnabar_dark",Vector3(.86,.288,3.54),Vector3(x,5.218,0))
	for side in [-1.,1.]:
		for x in [-2.6,2.6]:g.box("wood_dark",Vector3(.126,.66,.108),Vector3(x,4.572,side*2.226))
		g.box("plaque_black",Vector3(6.47,1.146,.213),Vector3(0,4.074,side*2.226))
		for y in [3.565,4.58]:g.box("gold_soft",Vector3(6.38,.038,.043),Vector3(0,y,side*2.341))
	g.pop()
	HdUtil.text(w,"百望山森林公园",centre+Vector3(2.365,4.067,0),.667,Color("f8db91"),PI*.5,"serif_bold")
	HdUtil.text(w,"一 路 平 安",centre+Vector3(-2.365,4.067,0),.511,Color("fff0c9"),-PI*.5,"serif_bold")
	for side in [-1.,1.]:
		w.planting.pot(-1164.8,90.+side*4.52,.066,1.45)
		w.planting.pot(-1164.8,90.+side*7.54,.066,1.45)
		w.planting.scatter(-1165.,90.+side*9.12,1.,1.13,25,.059,1.32)
	_sign(w,g,Vector2(-1174.,94.2),PI*.5,"望京楼   ↑","缓坡主路   /   北脊步道")

static func _sign(w:CampusWorld,g:Geo,p:Vector2,yaw:float,txt:String,line:String)->void:
	var root:=Vector3(p.x,Hill.height(p.x,p.y),p.y)
	g.push_tr(root,yaw)
	for side in [-.78,.78]:
		g.cyl("wood_dark",.078,.096,2.41,Vector3(side,-.28,0),10)
		g.cyl("black_iron",.087,.087,.136,Vector3(side,2.,0),10)
	g.box("wood_dark",Vector3(2.05,.88,.163),Vector3(0,1.53,0))
	g.box("beam_painted",Vector3(1.93,.763,.037),Vector3(0,1.53,.082))
	g.box("wood_mid",Vector3(2.21,.09,.37),Vector3(0,2.014,0))
	g.pop()
	var basis:=Basis(Vector3.UP,yaw)
	HdUtil.text(w,txt,root+basis*Vector3(0,1.66,.107),.196,Color("f8efd7"),yaw)
	HdUtil.text(w,line,root+basis*Vector3(0,1.338,.107),.109,Color("f0d69e"),yaw)
	w._add_box_collider(root+Vector3.UP,Vector3(2.02,2.07,.19),yaw)

static func _rests(w:CampusWorld,g:Geo)->void:
	for i in REST.size():
		var p:Vector2=REST[i]
		var y:=Hill.height(p.x,p.y)
		var q:=Vector3(p.x,y,p.y)
		var south:float=1. if i<2 else -1.
		g.box("main_stone",Vector3(6.5,.25,6.5),q-Vector3.UP*.065)
		Arch.pavilion(g,p.x,p.y,y+.06,2.52,3.45,2.26,"cinnabar","roof_tile_gray","roof_tile_dark",.99,.66,false)
		for s in [-1.,1.]:
			for z in [-2.52,2.52]:
				w._add_cyl_collider(q+Vector3(s*2.52,1.77,z),.274,3.51)
			w.planting.place(4,q+Vector3(s*2.02,.062,0),1.83,-s*PI*.5,.66)
		w._add_plaque(w.props_root,["友谊亭","半山亭","回首亭"][i],q+Vector3(0,2.78,2.67*south),2.1,.61,"plaque_black",Color("f9da8f"),.398,0. if south>0. else PI)
		w._record_building(Rect2(p.x-3,p.y-3,6.,6.),Color("9c523c"),"山亭")
		if i==0:
			for j in 5:
				var px:=p.x-5.+j*2.5
				var zz:=p.y-4.61
				var h:=Hill.height(px,zz)
				g.box("main_stone",Vector3(1.39,.32,.84),Vector3(px,h+.1,zz))
				g.box("main_stone_dark",Vector3(.91,2.08,.32),Vector3(px,h+1.22,zz))
				g.box("pale_stone",Vector3(1.06,.14,.54),Vector3(px,h+2.28,zz))
				var words:String=["松风","山色","林海","秋韵","青岚"][j]
				HdUtil.text(w,words[0]+"\n"+words[1],Vector3(px,h+1.42,zz+.169),.41,Color("e3dbc2"),0.,"serif_bold")
				w._add_box_collider(Vector3(px,h+1.,zz),Vector3(1.34,2.34,.68))
	_sign(w,g,Vector2(-1208.,94.24),PI*.5,"主峰   ·   望京楼","←  缓坡主路      北脊步道  →")

static func _tower(w:CampusWorld,g:Geo)->void:
	var c:=Vector3(-1556.,110.,-102.)
	g.push_tr(c)
	g.box("main_stone",Vector3(12.07,.27,12.07),Vector3(0,-.095,0))
	g.box("paving",Vector3(11.9,.049,11.9),Vector3(0,.059,0))
	for xx in [-4.74,4.74]:
		for zz in [-4.74,4.74]:
			g.cyl("wood_dark",.023,.023,.47,Vector3(xx,2.89,zz),7)
			g.sphere("lantern_red",.305,Vector3(xx,2.59,zz),1.17,14,9)
			g.cyl("gold_soft",.093,.06,.33,Vector3(xx,2.01,zz),10)
	g.pop()
	# Open columned ground floor. Recessed lattice windows above each white balcony.
	for i in 3:
		var floor_y:=.10+4.44*i
		var span:=4.62-.691*i
		g.push_tr(c+Vector3.UP*floor_y)
		g.box("wood_mid",Vector3(span*2,.21,span*2),Vector3(0,3.56,0))
		if i>0:
			g.box("pale_stone",Vector3(span*2.+2.74,.29,span*2.+2.74),Vector3(0,-.09,0))
			g.box("cinnabar_dark",Vector3(2.*span,3.72,2.*span),Vector3(0,1.86,0))
		for j in 4:
			var basis:=Basis(Vector3.UP,PI*.5*j)
			g.push_tr(Vector3.ZERO,PI*.5*j)
			for k in 4:
				var x:=span*(k*.5-1.)
				Arch.column(g,x,.0,span,3.68,.194 if i==0 else .146,"cinnabar",12,"cinnabar_dark")
				if i==0:w._add_cyl_collider(c+basis*Vector3(x,1.77,span),.224,3.69)
				if i>0:
					var mid:=x+span*.25
					g.box("glass_warm",Vector3(.423*span,2.33,.07),Vector3(mid,1.86,span+.011))
					for col in 7:
						g.box("cinnabar",Vector3(.047,2.4,.08),Vector3(mid+span*.0602*(col-3),1.86,span+.083))
					for y in [.66,1.,1.28,2.41,2.69,3.04]:
						g.box("cinnabar",Vector3(.44*span,.055,.094),Vector3(mid,y,span+.081))
			if i>0:Arch.balustrade(g,Vector3(-span-1.21,0,span+1.21),Vector3(span+1.21,0,span+1.21),"white_stone",1.07,1.64,true)
			g.box("beam_painted",Vector3(span*2+.84,.44,.48),Vector3(0,3.44,span))
			for k in 17:
				var x:=(k-8)*(span+.31)*.125
				g.box("cinnabar",Vector3(.17,.17,.93),Vector3(x,3.69,span+.16))
				g.box("gold_soft",Vector3(.081,.081,.063),Vector3(x,3.64,span+.65))
			g.pop()
		Arch.chinese_roof(g,span,3.71,2.85 if i==2 else 1.81,"roof_tile_dark","roof_tile_gray",2.01,.81,i==2)
		g.pop()
	w._record_building(Rect2(c.x-6.,c.z-6.,12.,12.),Color("b15d43"),"望京楼")
	for side in [0.]:
		w._add_plaque(w.props_root,"望 京 楼",c+Basis(Vector3.UP,side)*Vector3(0,3.,4.99),3.14,.84,"plaque_black",Color("ffe5a3"),.535,side)
	# East-facing open overlook, looking across the plain.
	var deck:=Vector3(-1537.,110.,-91.)
	g.box("main_stone",Vector3(7.,.24,12.2),deck-Vector3.UP*.06)
	for j in 56:g.box("wood_mid",Vector3(7.,.062,.207),deck+Vector3(0,.088,(j-27.5)*.216))
	var a:=deck+Vector3(3.35,.117,-6.)
	var b:=deck+Vector3(3.35,.117,6.)
	Arch.balustrade(g,a,b,"pale_stone",1.1,1.9,true)
	w._add_box_collider(deck+Vector3(0,.02,0),Vector3(7.,.184,12.14))
	w._add_box_collider(deck+Vector3(3.37,.62,0),Vector3(.24,1.28,12.))
	for side in [-1.,1.]:
		w.planting.place(4,deck+Vector3(-2.74,.12,side*3.56),1.67,PI*.5,.699)
		Arch.balustrade(g,deck+Vector3(-3.37,.117,side*6.),deck+Vector3(3.35,.117,side*6.),"pale_stone",1.1,1.89,true)
		w._add_box_collider(deck+Vector3(0,.62,side*6.),Vector3(6.9,1.28,.23))
	_sign(w,g,Vector2(-1543.,-88.),PI,"百望山主峰","望京楼     ·     东眺北京城")

static func _fence(w:CampusWorld,g:Geo,line:PackedVector2Array,index:int)->void:
	var curve:=Curve3D.new()
	for q in line:curve.add_point(Vector3(q.x,0.,q.y))
	var n:=int(curve.get_baked_length()/2.25)
	var last:=Vector3.ZERO
	for j in range(8 if index==0 else 26,n-10):
		var centre:=curve.sample_baked(j*2.25)
		var dir:=(curve.sample_baked(j*2.25+1.)-centre).normalized()
		var edge:=Vector3(-dir.z,0.,dir.x)*(2.83 if index==0 else 2.42)
		var p:=centre+edge
		var q:=centre-edge
		if Hill.height(p.x,p.z)>Hill.height(q.x,q.z):p=q
		var position:=Vector2(p.x,p.z)
		if Hill.path_distance(p.x,p.z)<2.04 or position.distance_to(TOP)<24. or position.distance_to(Vector2(-1214,90))<12. or (j+9*index)%26>17:
			last=Vector3.ZERO
			continue
		var clear:=true
		for spot in REST:
			if position.distance_to(spot)<9.:clear=false
		if not clear:
			last=Vector3.ZERO
			continue
		p.y=Hill.height(p.x,p.z)
		g.cyl("wood_dark",.061,.085,1.41,p-Vector3.UP*.27,8)
		g.cyl("steel_gray",.072,.073,.086,p+Vector3.UP*1.065,8)
		if last!=Vector3.ZERO and last.distance_to(p)<3.7:
			for h in [.51,1.06]:
				g.cyl_between("wood_mid",last+Vector3.UP*h,p+Vector3.UP*h,.057 if h>1. else .038,7)
		last=p

static func _pool_light(w:CampusWorld,p:Vector3,reach:float,color:Color)->void:
	var l:=OmniLight3D.new()
	l.position=p
	l.light_color=color
	l.omni_range=reach
	l.omni_attenuation=1.05
	l.distance_fade_enabled=true
	l.distance_fade_begin=83.
	l.distance_fade_length=31.
	l.visible=false
	w.props_root.add_child(l)
	w.lamp_lights.append(l)

static func _lighting(w:CampusWorld,g:Geo)->void:
	var warm:=Color("ffd397")
	for p in REST:
		_pool_light(w,Vector3(p.x,Hill.height(p.x,p.y)+2.87,p.y),9.7,warm)
	for x in [-1164.,-1171.]:
		_pool_light(w,Vector3(x,3.32,90.),11.5,warm)
	for v in [Vector3(-1551.,113.,-97.),Vector3(-1556.,112.78,-106.),Vector3(-1560.,113.,-97.),Vector3(-1539.,112.66,-91.)]:
		_pool_light(w,v,12.7,warm)
	for k in 2:
		var trail:PackedVector2Array=w.map_data.trails[k]
		for i in range(8 if k==0 else 27,trail.size()-7,6):
			var p:=trail[i]
			if p.distance_to(TOP)<20.:continue
			var tangent:=(trail[i+1]-trail[i-1]).normalized()
			var normal:=tangent.orthogonal()*(2.46 if k==0 else 2.18)
			var a:=p+normal
			var b:=p-normal
			if Hill.height(a.x,a.y)<Hill.height(b.x,b.y):a=b
			if Hill.path_distance(a.x,a.y)<1.94:continue
			if minf(a.distance_to(REST[0]),minf(a.distance_to(REST[1]),a.distance_to(REST[2])))<6.45:continue
			var bottom:=Vector3(a.x,Hill.height(a.x,a.y),a.y)
			g.cyl("black_iron",.094,.113,1.07,bottom-Vector3.UP*.16,10)
			g.cyl("lamp_glass",.096,.092,.176,bottom+Vector3.UP*.91,10)
			g.cyl("black_iron",.077,.121,.077,bottom+Vector3.UP*1.086,10)
			_pool_light(w,bottom+Vector3.UP*1.19,8.8,Color("ffe0b4"))

static func _hikers(w:CampusWorld)->void:
	var guests=preload("res://scripts/pedestrians.gd").new()
	for b in 2:
		var path:=Curve2D.new()
		var lane:PackedVector2Array=w.map_data.trails[b]
		for j in range(2 if b==0 else 27,lane.size()-10):
			var tangent:=(lane[j+1]-lane[j-1]).normalized()
			path.add_point(lane[j]+tangent.orthogonal()*(.98 if b==0 else -.87))
		var total:=path.get_baked_length()
		for i in range(13 if b==0 else 9):
			var d:=fposmod(i*58.2+(i%3)*8.25+8.,total)
			var p:=path.sample_baked(d)
			guests.add(w,p,p+Vector2(0,3.),["cloth_navy","cloth_red","cloth_khaki","cloth_white"][i%4],"cloth_denim",.87+.097*(i%4),{})
			var t:Dictionary=w.walkers.back()
			t.path=path
			t.length=total
			t.dist=d
			t.base=p
			t.node.position=Vector3(p.x,Hill.height(p.x,p.y),p.y)
