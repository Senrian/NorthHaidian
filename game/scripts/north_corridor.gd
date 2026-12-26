extends RefCounted
## Street furniture and verge vegetation along the sampled Shahe–Yanqing line.
## Distances below are measured along the compressed road.
const UP:=Vector3.UP
const LIMITS:=[[18,2072],[3008,3896],[5008,5592],[6232,8056],[8728,10936]]
const ARROWS:=[[5109,"居庸关","Juyongguan"],[6318,"八达岭","Badaling"],[8914,"延庆城区","Yanqing"],[9601,"世园公园","Expo Park"],[10340,"夏都公园","Xiadu Park"]]
var w:CampusWorld
var n
var g:Geo
var detail:Geo
var rg:=RandomNumberGenerator.new()
var keeper:Node3D
var stake:=0
var cable_end:=[]
var signs:=0
var rocks:=0

static func build(world:CampusWorld,north)->void:
	var line:=new()
	line.w=world
	line.n=north
	line._run()

func _run()->void:
	rg.seed=20260912
	keeper=Node3D.new()
	keeper.name="NorthernRoadscape"
	w.props_root.add_child(keeper)
	var stone:=StandardMaterial3D.new()
	stone.albedo_color=Color("9d9283")
	stone.uv1_triplanar=true
	stone.uv1_world_triplanar=true
	stone.uv1_scale=Vector3.ONE*.38
	stone.roughness=.9
	for file in ["Diffuse","nor_gl"]:
		var im:=Image.new()
		im.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://assets/old_stone_wall_02_"+file+".bin"))
		im.generate_mipmaps()
		if file=="Diffuse":stone.albedo_texture=ImageTexture.create_from_image(im)
		else:
			stone.normal_enabled=true
			stone.normal_texture=ImageTexture.create_from_image(im)
	w.mats.d["fort_verge"]=stone
	w.mats._std("zinc",Color("9fa5a6"),.46,.63)
	w.mats._std("rear",Color("727f83"),.56,.37)
	w.mats._std("warn",Color("f5c240"),.52,.12)
	w.mats._std("flash",Color("d9decf"),.41,.26)
	w.mats._std("old_pole",Color("897f6e"),.86,.04)
	w.mats._std("sign_guide",Color("215348"),.62,.03)
	for stretch in LIMITS:
		cable_end=[]
		var a:int=stretch[0]
		var b:int=stretch[1]
		for k in range(a,b,152):
			g=Geo.new(w.mats.d)
			detail=Geo.new(w.mats.d)
			for i in range(k,mini(k+152,b),4):
				var mountain:=i>=5010 and i<9120
				if i%44<4 and abs(i-360)>37 and not mountain:_lamp(i,-1 if i%88<4 else 1)
				if (i<299 or i>436) and i%40<4 and (i>8850 or (i>3000 and i<3800) or i>118 and i<860):_pole(i)
				if i%1000<4:_marker(i)
				for side:float in [-1.,1.]:
					var p:Vector3=n.location(i,side*6.6)
					var later:Vector3=n.location(i+4,side*6.6)
					var far:Vector3=n.location(i,side*23.)
					var relief:=far.y-p.y
					var guard:=mountain and ((side>0. and relief<.9) or (side<0. and relief< -1.6) or (i%276<188 and relief<.35))
					if guard:
						_fence(i,side)
					elif mountain and relief>1.25:
						_masonry(i,side,relief)
					elif mountain and i%20<4:
						_bollard(i,side)
					elif not mountain:
						_curb(i,side)
					if i%20<4 and mountain:
						var t0:Vector2=n.road[i]-n.road[i-27]
						var t1:Vector2=n.road[i+29]-n.road[i]
						var turn:=t0.angle_to(t1)
						if absf(turn)>.41 and (turn*side)>0.:_chevron(i,side)
					if i%36<24 or mountain:
						_verge(i,side,mountain,relief,guard)
					if not mountain and (abs(i-360)>32 or side>0.) and (i%8<4 and i%125>9):
						var j:int=(i+int(side*43.))/137
						var leaf:String=["poplar","plane","ginkgo","round","poplar","round"][posmod(j,6)]
						var p0:Vector3=n.location(i,side*rg.randf_range(8.95,9.51))
						if n.road_distance(p0.x,p0.z)>7.4:
							_tree(p0,leaf,rg.randf_range(.87,1.23))
					elif mountain and i%8<4 and rg.randf()<.67:
						var p0:Vector3=n.location(i,side*rg.randf_range(9.6,14.57))
						if n.road_distance(p0.x,p0.z)>8.4:
							_tree(p0,["pine","round","maple","juniper","plane"][rg.randi_range(0,4)],rg.randf_range(.53,1.14))
			var far_mesh:=g.commit(keeper,"Hardware",true)
			if far_mesh:far_mesh.visibility_range_end=620.
			var near_mesh:=detail.commit(keeper,"Detail",true)
			if near_mesh:near_mesh.visibility_range_end=159.
	for a in ARROWS:_wayfinding(a[0],a[1],a[2])
	print("[Road] posts ",stake," signs ",signs," boulders ",rocks)

func _tree(p:Vector3,kind:String,scale:float)->void:
	w.ymy_trees.append({"x":p.x,"z":p.z,"y":p.y-.09,"kind":kind,"s":scale})

func _heading(i:int)->float:
	var v:Vector2=n.road[i+3]-n.road[i-3]
	return atan2(-v.x,-v.y)

func _fence(i:int,side:float)->void:
	var p:Vector3=n.location(i,side*6.04)
	var b:Vector3=n.location(i+4,side*6.04)
	var yaw:=_heading(i)
	var out:=Vector3.LEFT.rotated(UP,yaw)*side
	var next:=Vector3.LEFT.rotated(UP,_heading(i+4))*side
	var base:=p+out*.159
	var post_top:=base+UP*.764
	g.cyl("zinc",.065,.075,.94,base-UP*.164,8)
	g.box("rear",Vector3(.191,.168,.17),post_top-UP*.114-out*.066,yaw)
	detail.cyl("black_iron",.058,.062,.013,post_top,8)
	var profile:=[Vector2(.035,.482),Vector2(-.037,.546),Vector2(-.037,.591),Vector2(.016,.634),Vector2(.016,.657),Vector2(-.037,.708),Vector2(-.037,.754),Vector2(.035,.808)]
	for j in profile.size()-1:
		var u:Vector2=profile[j]
		var v:Vector2=profile[j+1]
		var a0:=p+UP*u.y+out*u.x
		var a1:=p+UP*v.y+out*v.x
		var b1:=b+UP*v.y+next*v.x
		var b0:=b+UP*u.y+next*u.x
		if side<0.:g.quad("zinc",a0,b0,b1,a1)
		else:g.quad("zinc",a0,a1,b1,b0)
		if j%2==0:g.quad("rear",a0+out*.016,b0+out*.016,b1+out*.016,a1+out*.016)
	for yy in [.572,.733]:
		detail.cyl_between("steel_gray",p+UP*yy-out*.032,p+UP*yy-out*.067,.02,6)
	if i%12<4:
		g.box("rear",Vector3(.04,.19,.093),post_top+UP*.101,yaw)
		g.box("warn" if side<0 else "flash",Vector3(.11,.089,.056),post_top+UP*.149,yaw)
	var d:=b-p
	w._add_box_collider((p+b)*.5+UP*.438,Vector3(.21,1.01,d.length()+.035),atan2(-d.x,-d.z),asin(clampf(d.normalized().y,-1.,1.)))
	stake+=1

func _masonry(i:int,side:float,relief:float)->void:
	var d0:Vector3=n.location(i,side*7.82)
	var d1:Vector3=n.location(i+4,side*7.82)
	var dir:=d1-d0
	var yaw:=atan2(-dir.x,-dir.z)
	var len:=dir.length()+.098
	var h:=clampf(relief*.325,.46,2.89)
	var mat:="fort_verge"
	g.push_tr((d0+d1)*.5,yaw)
	g.box(mat,Vector3(.66,h+.63,len),Vector3(0,h*.5-.315,0),0.,0.,side*.094)
	g.box("curb",Vector3(.74,.128,len),Vector3(-h*.094*side,h+.027,0))
	if h>1.15:
		detail.box("black_iron",Vector3(.046,.114,.164),Vector3(side*.286,.46,-1.1))
	g.pop()
	w._add_box_collider((d0+d1)*.5+UP*.5*h,Vector3(.7,h+.21,len),yaw)

func _bollard(i:int,side:float)->void:
	var p:Vector3=n.location(i,side*6.69)
	var yaw:=_heading(i)
	g.box("pale_stone",Vector3(.178,.89,.18),p+UP*.361,yaw)
	g.box("black_iron",Vector3(.18,.213,.182),p+UP*.586,yaw)
	g.box("warn",Vector3(.083,.105,.19),p+UP*.616,yaw)
	stake+=1

func _curb(i:int,side:float)->void:
	if i%129<13:return
	var p:Vector3=n.location(i,side*6.21)
	var q:Vector3=n.location(i+4,side*6.21)
	var d:=q-p
	var yaw:=atan2(-d.x,-d.z)
	var pitch:=asin(clampf(d.normalized().y,-1.,1.))
	if i<2000 or i in range(3090,3570) or i>10580:
		g.box("curb",Vector3(.179,.19,d.length()+.018),(p+q)*.5+UP*.027,yaw,pitch)
		g.box("paving",Vector3(2.17,.255,d.length()+.024),(p+q)*.5+Vector3.LEFT.rotated(UP,yaw)*side*1.146-UP*.055,yaw,pitch)
		if i%32<4:
			var drain:=p+Vector3.RIGHT.rotated(UP,yaw)*side*.28+UP*.022
			detail.box("black_iron",Vector3(.332,.04,.46),drain,yaw,pitch)
			for j in 7:detail.box("rear",Vector3(.32,.034,.023),drain+Vector3(0,.026,j*.061-.186).rotated(UP,yaw),yaw,pitch)

func _chevron(i:int,side:float)->void:
	var p:Vector3=n.location(i,side*7.14)
	var yaw:=_heading(i)
	g.push_tr(p,yaw)
	g.cyl("zinc",.046,.063,1.91,Vector3.ZERO,9)
	g.box("flash",Vector3(.837,.746,.073),UP*1.82)
	g.box("warn",Vector3(.794,.701,.081),UP*1.82)
	for s in [-1.,1.]:
		for sign_ in [-1.,1.]:
			g.box("black_iron",Vector3(.168,.492,.022),Vector3(0.,1.82+sign_*.135,.047*s),0.,0.,side*sign_*.881)
	g.pop()
	signs+=1

func _verge(i:int,side:float,mountain:bool,relief:float,guard:bool)->void:
	var inside:=6.18 if mountain else 8.52
	var plants:=rg.randi_range(1,6)
	var spread:=rg.randf_range(inside,inside+1.79)
	for j in plants:
		var p:Vector3=n.location(i+j%4,side*(spread+rg.randf_range(-.25,1.42)))
		if n.road_distance(p.x,p.z)<5.95:continue
		var kind:int=3
		var width:=rg.randf_range(.29,.75)
		if j==2 and rg.randf()<.47:
			kind=2 if i%57<31 else 0
			width*=1.19
		w.planting.place(kind,p-UP*.022,width,-90.,rg.randf_range(.83,1.31))
	if mountain and i%28<15 and relief>-.72:
		var shrub:Vector3=n.location(i,side*rg.randf_range(8.63,10.84))
		if n.road_distance(shrub.x,shrub.z)>7.92:_tree(shrub,"shrub",rg.randf_range(.91,2.36))
		if relief>.51 and rg.randf()<.85:
			var boulder:Vector3=n.location(i,side*rg.randf_range(11.19,15.8))
			if n.road_distance(boulder.x,boulder.z)>10.:
				w.planting.place(6,boulder,rg.randf_range(3.6,8.44),-90.,rg.randf_range(.67,1.62))
				rocks+=1
	if guard and rg.randf()<.31:
		var trail:Vector3=n.location(i,-.21+side*6.21)
		if n.road_distance(trail.x,trail.z)>5.79:w.planting.place(3,trail,.43)

func _lamp(i:int,side:float)->void:
	var p:Vector3=n.location(i,side*6.98)
	var yaw:=_heading(i)
	g.push_tr(p,yaw)
	g.cyl("steel_gray",.151,.178,.61,Vector3.ZERO,10)
	g.cyl("zinc",.055,.112,8.25,Vector3.ZERO,10)
	for j in 2:
		g.cyl_between("zinc",Vector3(0,7.86+j*.38,0),Vector3(side*1.01,8.69,0),.049,8)
	g.cyl_between("zinc",Vector3(side,8.69,0),Vector3(side*2.45,8.91,0),.043,8)
	g.box("steel_gray",Vector3(1.03,.124,.397),Vector3(side*2.64,8.91,0),0.,0.,side*.127)
	g.box("lamp_glass",Vector3(.891,.046,.317),Vector3(side*2.66,8.844,0),0.,0.,side*.127)
	g.pop()

func _pole(i:int)->void:
	var p:Vector3=n.location(i,12.45)
	var yaw:=_heading(i)
	g.push_tr(p,yaw)
	g.cyl("old_pole",.115,.192,9.92,Vector3.ZERO,10)
	g.box("rear",Vector3(1.86,.085,.117),UP*9.39)
	g.box("rear",Vector3(1.51,.086,.132),UP*8.3)
	g.box("black_iron",Vector3(.17,.32,.06),Vector3(0.,4.1,.155))
	for j in 3:g.cyl("warn" if j%2 else "black_iron",.192,.195,.219,UP*(.28+j*.222),9)
	var ends:=[]
	for j in 4:
		var u:=Vector3([-0.75,0.,.75,-.62][j],9.49 if j<3 else 8.39,0.)
		g.cyl("pale_stone",.083,.064,.147,u,8)
		ends.append(p+u.rotated(UP,yaw)+UP*.148)
		if cable_end.size()>0:
			var a:Vector3=cable_end[j]
			var b:Vector3=ends[j]
			if a.distance_to(b)<66:
				for k in 10:
					var t:float=k*.1
					var u0:=a.lerp(b,t)-UP*4.03*t*(1.-t)
					t+=.1
					var u1:=a.lerp(b,t)-UP*4.03*t*(1.-t)
					detail.cyl_between("black_iron",u0,u1,.018 if j<3 else .029,4)
	cable_end=ends
	g.pop()

func _marker(i:int)->void:
	var p:Vector3=n.location(i,-6.99)
	var yaw:=_heading(i)
	g.push_tr(p,yaw)
	g.box("white_stone",Vector3(.471,1.13,.159),Vector3(0,.46,0))
	g.box("sign_red",Vector3(.474,.14,.161),Vector3(0,.945,0))
	g.pop()
	HdUtil.text(w,str(i/1000)+" km",p+Vector3(0.,.67,.085).rotated(UP,yaw),.127,Color("842d28"),yaw)
	signs+=1

func _wayfinding(i:int,zh:String,en:String)->void:
	var p:Vector3=n.location(i,-7.39)
	var yaw:=_heading(i)
	var rig:=Geo.new(w.mats.d)
	rig.push_tr(p,yaw)
	for x in [-1.15,1.15]:
		rig.cyl("zinc",.053,.085,3.09,Vector3(x,0,0),9)
		rig.cyl("curb",.186,.228,.28,Vector3(x,-.082,0),9)
	rig.box("rear",Vector3(3.78,1.29,.105),UP*2.74)
	rig.box("flash",Vector3(3.731,1.241,.027),Vector3(0,2.74,.071))
	rig.box("sign_guide",Vector3(3.642,1.162,.036),Vector3(0,2.74,.101))
	rig.pop()
	rig.commit(keeper,"Direction",true)
	HdUtil.text(w,"↑  "+zh,p+Vector3(0.,2.939,.128).rotated(UP,yaw),.485,Color("ffeecd"),yaw)
	HdUtil.text(w,en,p+Vector3(0.,2.423,.128).rotated(UP,yaw),.229,Color("ffeecd"),yaw)
	signs+=1

