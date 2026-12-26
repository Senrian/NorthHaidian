extends RefCounted
## Northern street scene. Distances compressed to fit the existing north/south grid.
## The river's two banks, crossing gaps, map and cycle lanes share one profile.
const LAKE := Vector2(-978,-1980)
const SHORE := Vector2(219,137)
const LOOP := Vector2(233,151)
const DYKES := [-1090.,-901.]
const CROSSINGS := [-457.,345.]
const GREEN := Color("e8f0dc")
static var rng := RandomNumberGenerator.new()
static var banks := PackedVector3Array()
static var tufts := {}

static func build(w:CampusWorld) -> void:
	rng.seed=40258
	banks.clear()
	tufts.clear()
	w.map_data.cycleways=[]
	for pair in [["cycle_red",Vector3(1.34,.324,.218)],["cycle_sage",Vector3(.24,.831,.723)]]:
		var paint:ShaderMaterial=w.mats.d.asphalt.duplicate()
		paint.set_shader_parameter("finish",4)
		paint.set_shader_parameter("tint",pair[1])
		w.mats.d[pair[0]]=paint
	for spec in [["palace_gold","roof_tile_gray","daa258"],["cp_pink","bus_white","db3788"],["sedge","leaf_willow","98a055"],["plume","flower_white","e2cc99"],["plume_tan","flower_white","b49760"],["reed_green","leaf_willow","697330"],["reed_dry","leaf_willow","b69047"],["duck_head","cloth_green","18473e"],["duck_wing","cloth_black","45423c"],["museum_red","facade_red","862e23"],["museum_border","facade_red","51201b"],["station_mint","facade_gray","a7c7c4"]]:
		var m:StandardMaterial3D=w.mats.d[spec[1]].duplicate()
		m.albedo_color=Color(spec[2])
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		w.mats.d[spec[0]]=m
	var wood:StandardMaterial3D=w.mats.d.wood_mid.duplicate()
	wood.albedo_color=wood.albedo_color.darkened(.123)
	w.mats.d.cp_timber=wood
	w.mats.d.palace_gold.metallic=.26
	w.mats.d.palace_gold.roughness=.42
	_access(w)
	_yuhu(w)
	_museum(w)
	_river(w)
	_station(w)
	_woods(w)
	_reed_mesh(w)
	# A single two-sided concave wall follows the actual shore. Every deck has a cut-out.
	var body:=StaticBody3D.new()
	body.name="YuheShaheShore"
	var cs:=CollisionShape3D.new()
	var wall:=ConcavePolygonShape3D.new()
	wall.backface_collision=true
	wall.set_faces(banks)
	cs.shape=wall
	body.add_child(cs)
	w.colliders_root.add_child(body)
	banks.clear()
	tufts.clear()

static func _xyz(p:Vector2,y:float=0.) -> Vector3:
	return Vector3(p.x,y,p.y)

static func _tree(w:CampusWorld,p:Vector2,kind:String="willow",s:float=1.,y:float=0.) -> void:
	w.ymy_trees.append({"kind":kind,"x":p.x,"z":p.y,"y":y,"s":s*rng.randf_range(.83,1.2)})

static func _wall(a:Vector2,b:Vector2) -> void:
	var x:=_xyz(a,-.25)
	var y:=_xyz(b,-.25)
	var up:=Vector3.UP*3.12
	banks.append_array(PackedVector3Array([x,y,y+up,x,y+up,x+up]))

static func _cut_wall(a:Vector2,b:Vector2,gaps:Array) -> void:
	if a.x>b.x:
		_cut_wall(b,a,gaps)
		return
	for gap:Vector2 in gaps:
		if b.x<=gap.x or a.x>=gap.y:continue
		if a.x<gap.x:_wall(a,a.lerp(b,(gap.x-a.x)/(b.x-a.x)))
		if b.x>gap.y:_wall(a.lerp(b,(gap.y-a.x)/(b.x-a.x)),b)
		return
	_wall(a,b)

static func _post(w:CampusWorld,g:Geo,p:Vector2,yaw:float,label:String,sub:String) -> void:
	g.push_tr(_xyz(p),yaw)
	g.box("main_stone",Vector3(.42,.32,.38),Vector3(0,.17,0))
	g.box("wood_dark",Vector3(.144,2.81,.145),Vector3(0,1.59,0))
	g.box("beam_painted",Vector3(3.36,.58,.14),Vector3(0,2.57,0))
	g.box("sign_brown",Vector3(3.36,.37,.14),Vector3(0,2.08,0))
	g.box("bronze_gold",Vector3(3.42,.043,.169),Vector3(0,2.882,0))
	g.pop()
	var b:=Basis(Vector3.UP,yaw)
	HdUtil.text(w,label,_xyz(p,2.58)+b*Vector3(0,0,.076),.239,GREEN,yaw)
	HdUtil.text(w,sub,_xyz(p,2.08)+b*Vector3(0,0,.076),.164,Color("f4dfbb"),yaw)

static func _spline(a:Array,spacing:float=4.) -> PackedVector2Array:
	var result:=PackedVector2Array()
	for i in range(a.size()-1):
		var p:Vector2=a[i]
		var nxt:Vector2=a[i+1]
		var steps:=maxi(1,ceili(p.distance_to(nxt)/spacing))
		for j in steps:result.append(p.lerp(nxt,float(j)/steps))
	result.append(a[-1])
	return result

static func _ride(w:CampusWorld,g:Geo,line:PackedVector2Array,width:float=5.4,sage:bool=false) -> void:
	var y:float=.074+.00145*w.map_data.cycleways.size()
	w.map_data.cycleways.append(line)
	var closed:=line[0].distance_to(line[-1])<.02
	var last_l:=Vector3.ZERO
	var last_r:=Vector3.ZERO
	for i in line.size():
		var prev:=line[line.size()-2 if i==0 and closed else maxi(0,i-1)]
		var nxt:=line[1 if i==line.size()-1 and closed else mini(line.size()-1,i+1)]
		var t:=(nxt-prev).normalized()
		var side:=_xyz(Vector2(-t.y,t.x))
		var p:=_xyz(line[i],y)
		var left:=p-side*width*.5
		var right:=p+side*width*.5
		if i>0:
			g.quad("cycle_sage" if sage else "cycle_red",last_l,left,right,last_r)
			var mid:=(line[i-1]+line[i])*.5
			var delta:=line[i]-line[i-1]
			g.push_tr(_xyz(mid,y),-delta.angle())
			for sign_x in [-1.,1.]:
				g.box("line_white",Vector3(delta.length()+.025,.008,.073),Vector3(0,.005,sign_x*(width*.5-.21)))
			if i%2==0:g.box("line_yellow",Vector3(minf(1.66,delta.length()*.47),.008,.085),Vector3(0,.007,0))
			if i%19==4 and width>=4.:
				# White bicycle stencil and direction arrow, aligned to each lane.
				g.push_tr(Vector3(0,.02,1.16),0.)
				for x in [-.524,.524]:
					g.torus("line_white",.259,.032,Vector3(x,0,0),Basis.IDENTITY,14,4)
				for edge in [[-.52,0.,-.15,-.39],[-.52,0.,-.07,0.],[-.07,0.,.32,-.39],[-.15,-.39,.32,-.39],[.52,0.,.32,-.39],[-.17,-.52,-.07,0.],[.84,-.13,1.1,0.],[.84,.13,1.1,0.]]:
					g.cyl_between("line_white",Vector3(edge[0],0,edge[1]),Vector3(edge[2],0,edge[3]),.032,5)
				g.pop()
			g.pop()
		last_l=left
		last_r=right

static func _road(w:CampusWorld,g:Geo,ew:bool,axis:float,a:float,b:float,junctions:Array) -> void:
	if ew:w._add_path(a,b,axis-9.,axis+9.,"road")
	else:w._add_path(axis-9.,axis+9.,a,b,"road")
	var basis:=Basis(Vector3.UP,0. if ew else -PI*.5)
	var centre:=Vector3(0,0,axis) if ew else Vector3(axis,0,0)
	g.push(Transform3D(basis,centre))
	for i in range(int(a)+3,int(b)-2,6):
		var cross:=false
		for pt in junctions:
			if absf(i-pt)<13.:cross=true
		if cross:continue
		for s in [-1.,1.]:
			g.box("line_yellow",Vector3(6.,.01,.11),Vector3(i,.052,s*.16))
			g.box("line_white",Vector3(2.9,.01,.12),Vector3(i,.052,s*4.38))
			g.box("line_white",Vector3(6.,.01,.105),Vector3(i,.052,s*8.65))
			g.box("curb",Vector3(6.,.13,.22),Vector3(i,.062,s*9.13))
			g.box("paving",Vector3(6.,.06,4.43),Vector3(i,.042,s*11.43))
			if (i-int(a))%12==3:
				var p:=centre+basis*Vector3(i,0,s*9.84)
				if not (ew and absf(i+1016.)<10.):_tree(w,Vector2(p.x,p.z),"plane",1.18)
			if (i-int(a))%42==9:Arch.street_lamp(g,i,s*10.1,0.,6.8)
	for c in junctions:
		for s in [-1.,1.]:
			for j in 15:g.box("line_white",Vector3(3.2,.008,.52),Vector3(c+s*10.7,.055,(j-7)*1.1))
	g.pop()

static func _access(w:CampusWorld) -> void:
	var g:=Geo.new(w.mats.d)
	_road(w,g,true,-1797.,-1740.,442.,[-1420.,-1120.,-835.,-457.,285.])
	for end in [Vector2(-1120,-1680),Vector2(-835,-1580)]:
		_road(w,g,false,end.x,-1788.,end.y,[-1797.])
		_ride(w,g,_spline([Vector2(end.x+7.,end.y),Vector2(end.x+7.,-1797.),Vector2(end.x+7.,-1818.)]),3.19,true)
	_ride(w,g,_spline([Vector2(-1660,-1818),Vector2(-1420,-1818),Vector2(-1113,-1818),Vector2(-828,-1818),Vector2(-457,-1818),Vector2(345,-1818)]))
	for x in [-1113.,-828.]:
		var dz:=LOOP.y*sqrt(1.-pow((x-LAKE.x)/LOOP.x,2))
		_ride(w,g,_spline([Vector2(x,-1818),Vector2(x,LAKE.y+dz)]),4.4)
		_ride(w,g,_spline([Vector2(x,LAKE.y-dz),Vector2(x,_river_at(x).y+14)]),4.4)
	for x in [-457.,345.]:
		_ride(w,g,_spline([Vector2(x,-1818),Vector2(x,_river_at(x).y+14.)]))
	_ride(w,g,_spline([Vector2(-1220,-1818),Vector2(-1220,_river_at(-1220).y+14.)]),4.8,true)
	HdUtil.bus_shelter(w,-1016.,-1809.,0.,"西玉河","384路","384")
	HdRoads._road_sign_text(w,g,"玉河南路","YUHE NANLU",-1160.,-1808.,0.)
	HdRoads._road_sign_text(w,g,"永丰路","YONGFENG LU",-1131.,-1726.,PI*.5)
	for s in [-1.,1.]:
		var a:=Vector2(-1727,-1797+s*2.18)
		var b:=Vector2(429,-1797+s*2.18)
		if s<0.:
			var swap:=a
			a=b
			b=swap
		for j in 7:HdRoads._moving_car(w,a,b,(j+.18)/7.,["car_white","car_black","car_silver","car_blue"][j%4],11.5)
	HdRoads._moving_bus(w,Vector2(-366,-1803),Vector2(-1710,-1803),.39,8.2,"384 西玉河")
	_post(w,g,Vector2(-1109,-1822),0.,"↑  玉河湿地公园","← 故宫北院    沙河水库 →")
	_post(w,g,Vector2(-824,-1822),0.,"↑  玉湖 · 秋堤","南沙河滨水绿道")
	_post(w,g,Vector2(-452,-1822),0.,"↑  沙河站","沙河水库  →")
	HdUtil.bike_row(w,g,-1071.,-1813.,0.,12)
	for i in 6:
		YmyDistrict.add_walker(w,-1049.,-1812.5,-1089.,-1812.5,["cloth_white","cloth_pink","cloth_black"][i%3],"cloth_navy",1.1+i*.045)
	g.commit(w.props_root,"YuheSouthRoad")

# Wetland flora. One seeded clump is instanced in 65 m tiles, so lenses see
# dense individual heads near the bank and distant reed beds are culled together.
static func _grass(p:Vector2,h:float=1.,dry:bool=false,y:float=.02)->void:
	var key:=Vector3i(floori(p.x/65.),floori(p.y/65.),int(dry))
	if not tufts.has(key):tufts[key]=[]
	var tilt:=Basis(Vector3.UP,rng.randf_range(-PI,PI))
	var b:=tilt.scaled(Vector3(h*rng.randf_range(.9,1.3),h,h))
	tufts[key].append(Transform3D(b,_xyz(p,y)))

static func _reed_mesh(w:CampusWorld)->void:
	var variants:=[]
	for dry in [false,true]:
		var g:=Geo.new(w.mats.d)
		for j in 15:
			var a:=j*2.39996
			var out:=Vector3(cos(a),0,sin(a))
			var cross:=out.cross(Vector3.UP)
			var foot:=out*rng.randf_range(.04,.37)
			var tall:=rng.randf_range(.82,1.9)
			var lean:=out*rng.randf_range(.07,.37)
			var stem:=foot+Vector3.UP*tall+lean
			var mat:="reed_dry" if dry else ("reed_green" if j%3 else "sedge")
			var w0:=cross*.013
			g.quad(mat,foot-w0,foot+w0,stem+w0*.52,stem-w0*.52)
			for k in 3:
				var flip:=1. if k%2==0 else -1.
				var o:=foot.lerp(stem,.17+k*.18)
				var bend:=o+out*.18*flip+Vector3.UP*.29
				var tip:=bend+out*.275*flip+Vector3.UP*rng.randf_range(-.15,.31)
				g.quad(mat,o-w0,o+w0,bend+w0*2.,bend-w0*2.)
				g.tri(mat,bend-w0*2.,bend+w0*2.,tip)
			if j%4==0:continue
			var plume:="plume" if j%3 else "plume_tan"
			var end:=stem+Vector3.UP*.255+lean*.42
			for dir in [cross,out]:
				g.quad(plume,stem-dir*.012,stem+dir*.012,end+dir*.027,end-dir*.027)
				g.tri(plume,end-dir*.027,end+dir*.027,end+Vector3.UP*.102+lean*.29)
		variants.append(g.to_mesh())
	for key in tufts:
		var arr:Array=tufts[key]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=variants[key.z]
		mm.instance_count=arr.size()
		for i in arr.size():mm.set_instance_transform(i,arr[i])
		var m:=MultiMeshInstance3D.new()
		m.multimesh=mm
		m.visibility_range_end=141.
		m.visibility_range_end_margin=17.
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.props_root.add_child(m)

static func _duck(g:Geo,p:Vector2,yaw:float,drake:bool)->void:
	var neck:="duck_head" if drake else "wood_boat"
	g.push_tr(_xyz(p,.156),yaw)
	g.push(Transform3D(Basis.IDENTITY.scaled(Vector3(1.,.78,1.63)),Vector3(0,.039,0)))
	g.sphere("gray_brick" if drake else "wood_boat",.168,Vector3.ZERO,1.,10,6)
	g.pop()
	g.sphere("wood_dark",.129,Vector3(0,.062,.116),.84,10,5)
	g.sphere(neck,.091,Vector3(0,.226,.177),1.06,12,6)
	g.cyl(neck,.074,.081,.08,Vector3(0,.136,.166),8)
	g.cyl("flower_white" if drake else "wood_dark",.079,.077,.019,Vector3(0,.14,.166),9)
	g.sphere("park_yellow",.061,Vector3(0,.211,.275),.331,8,5)
	for side in [-1.,1.]:
		g.sphere("black_iron",.014,Vector3(.071*side,.237,.232),1.,8,5)
		g.push(Transform3D(Basis.IDENTITY.scaled(Vector3(.53,.68,2.32)),Vector3(side*.117,.077,-.095)))
		g.sphere("duck_wing",.081,Vector3.ZERO,1.,8,5)
		g.pop()
	g.pop()

static func _island(w:CampusWorld,g:Geo,p:Vector2,r:Vector2,salt:int)->void:
	var prev:=Vector3.ZERO
	var top:=Vector3.ZERO
	for i in 41:
		var angle:=TAU*i/40.
		var q:=Vector2(cos(angle),sin(angle))
		var width:=.969+.078*sin(5.*angle+salt)+.071*cos(3.*angle-salt)
		var edge:=_xyz(p+q*r*width,.054)
		var crest:=_xyz(p+q*r*width*.84,.64+.18*sin(4.*angle+salt))
		if i:
			g.quad("garden_hill",prev,edge,crest,top)
			g.tri("island_grass",top,crest,_xyz(p,.94))
		prev=edge
		top=crest
		if i%4==1:_grass(Vector2(edge.x,edge.z),rng.randf_range(.66,1.01),i%3==0)
	for i in int(r.x*.75):
		var a:=rng.randf_range(-PI,PI)
		var point:=p+Vector2(cos(a),sin(a))*r*rng.randf_range(.11,.75)
		_tree(w,point,["willow","ginkgo","plane","autumn","shrub","shrub"][(i+salt)%6],rng.randf_range(.74,1.22),.38)

static func _water_walk(w:CampusWorld,g:Geo,x:float,n:float,s:float,width:float,wood:bool=true)->void:
	# Continuous deck surface 12 cm above the foot plane, with clean collision
	# strips along both parapets. The first and last 4 m taper into the paths.
	var dz:=s-n
	var y:=.153 if wood else .181
	var mid:=(s+n)*.5
	g.box("wood_dark" if wood else "rail_concrete",Vector3(width,.29,dz),Vector3(x,y-.18,mid))
	var count:=ceili(dz/(.278 if wood else 3.61))
	for i in count:
		var z:=n+(i+.5)*dz/count
		g.box(("wood_mid" if i%7 else "cp_timber") if wood else "path_light",Vector3(width,.045,dz/count-.009),Vector3(x,y-.022,z))
	w._add_box_collider(Vector3(x,y-.123,mid),Vector3(width,.23,dz))
	w._add_ramp(Vector3.ZERO,x,width,n-3.2,.0,n,y)
	w._add_ramp(Vector3.ZERO,x,width,s,y,s+3.2,.0)
	for side in [-1.,1.]:
		var xx:float=x+side*(width*.5-.13)
		w._add_box_collider(Vector3(xx,.71,mid),Vector3(.18,1.24,dz))
		for i in ceili(dz/2.)+1:
			var z:=lerpf(n,s,float(i)/ceili(dz/2.))
			g.box("wood_dark" if wood else "steel_gray",Vector3(.101,1.43,.101),Vector3(xx,.634,z))
			if i%5==0:
				g.box("lamp_glass",Vector3(.122,.095,.122),Vector3(xx,1.29,z))
				g.box("wood_dark",Vector3(.138,.048,.138),Vector3(xx,1.366,z))
		for j in 5:
			g.box("wood_mid" if j==4 else "steel_gray",Vector3(.145 if j==4 else .024,.086 if j==4 else .021,dz),Vector3(xx,.378+j*.216,mid))
	w.map_data.paths.append({"rect":Rect2(x-width*.5,n,width,dz),"kind":"path"})
	w.map_data.cycleways.append(PackedVector2Array([Vector2(x,n-3.),Vector2(x,s+3.)]))

static func _covered(w:CampusWorld,g:Geo,x:float,start:float,finish:float)->void:
	# Shallow, continuous roof wave on exposed paired timber frames.
	var n:=ceili((finish-start)/4.)
	var dz:=(finish-start)/n
	var h:=func(u:float,v:float)->float:
		return 4.4+.53*cos(u*TAU*1.74+.61)+.195*cos(v*PI)+.52*pow(absf(v),4.)
	for j in n+1:
		var u:=float(j)/n
		var z:=start+dz*j
		var y:float=h.call(u,0.)
		g.box("wood_dark",Vector3(7.6,.26,.239),Vector3(x,y-.63,z))
		g.box("wood_mid",Vector3(7.34,.089,.273),Vector3(x,y-.455,z))
		for side in [-1.,1.]:
			var xx:float=x+side*3.14
			g.cyl("wood_mid",.135,.151,y-.52,Vector3(xx,.174,z),12)
			g.cyl("main_stone_dark",.192,.205,.341,Vector3(xx,.128,z),12)
			g.cyl("bronze_gold",.166,.166,.076,Vector3(xx,.46,z),12)
			g.cyl_between("wood_dark",Vector3(xx,y-1.64,z),Vector3(xx-side*1.16,y-.648,z),.111,8)
			if j%3==1:
				g.box("lamp_glass",Vector3(.131,.061,1.93),Vector3(xx-side*.58,y-.829,z))
				if side<0.:_lantern(w,Vector3(x,y-.91,z),8.45)
		if j==n:continue
		var v:=float(j+1)/n
		for k in range(-15,15):
			var x0:=k/15.
			var x1:=(k+1)/15.
			var a:=Vector3(x+4.27*x0,h.call(u,x0),z)
			var b:=Vector3(x+4.27*x1,h.call(u,x1),z)
			var c:=Vector3(x+4.27*x1,h.call(v,x1),z+dz)
			var d:=Vector3(x+4.27*x0,h.call(v,x0),z+dz)
			g.quad("roof_tile_dark",a,b,c,d)
			g.cyl_between("wood_mid",a-Vector3.UP*.164,d-Vector3.UP*.164,.124,7)
			if k%2==0:g.cyl_between("roof_tile_gray",a+Vector3.UP*.014,d+Vector3.UP*.014,.037,6)
			if j==n-1:
				g.cyl_between("wood_dark",c-Vector3.UP*.094,d-Vector3.UP*.094,.133,8)
			if k==-15 or k==14:g.cyl_between("bronze_gold",a,d,.075,7)

static func _lantern(w:CampusWorld,p:Vector3,reach:float)->void:
	var l:=OmniLight3D.new()
	l.position=p
	l.omni_range=reach
	l.omni_attenuation=1.16
	l.light_color=Color("ffd196")
	l.distance_fade_enabled=true
	l.distance_fade_begin=86.
	l.distance_fade_length=24.
	l.visible=false
	w.props_root.add_child(l)
	w.lamp_lights.append(l)


static func _yuhu(w:CampusWorld) -> void:
	var g:=Geo.new(w.mats.d)
	w.flat_geo.disc("water",LAKE,SHORE,.102,.13,198)
	w.map_data.waters.append({"c":LAKE,"r":SHORE,"island":Vector2.ZERO,"name":"玉湖"})
	var curves:=PackedVector2Array()
	var prev:=LAKE+Vector2(SHORE.x,0)
	var cut:=[Vector2(-1093.46,-1086.54),Vector2(-903.67,-898.33)]
	for i in 201:
		var t:=TAU*i/200.
		var n:=Vector2(cos(t),sin(t))
		curves.append(LAKE+LOOP*n)
		var q:=LAKE+SHORE*n
		if i:_cut_wall(prev,q,cut)
		prev=q
		if minf(absf(q.x+1090.),absf(q.x+901.))<6.45:continue
		# Broken fringe of stones, damp grass, sedges and tussocks rather than
		# a paved rim. Paths sit behind the trees, keeping sightlines open.
		for j in 8:
			var p:=q+n*rng.randf_range(-1.8,3.48)+n.orthogonal()*rng.randf_range(-3.6,3.6)
			if (sin(t*9.3)+cos(t*21.1)>.15 and j<4) or p.x< -1088. and p.y> -1876.:
				_grass(p,rng.randf_range(.48,1.24),j%4!=0)
			elif j%3==0:
				w.planting.place(6,_xyz(p,-.086),rng.randf_range(.7,2.4),-90.,rng.randf_range(.41,.89))
		if i%3!=1:
			var p:=q+n*rng.randf_range(3.6,8.2)
			if p.distance_to(Vector2(-1102,-1859))>16. and absf(p.x+901.)>7. and absf(p.x+1090.)>7.:
				_tree(w,p,"willow" if i%3 else "autumn",rng.randf_range(.81,1.45))
		if i%9==2:
			var p:=q+n*9.54
			w.planting.place(4,_xyz(p,.034),1.76,atan2(-n.x,-n.y),.79)
		if i%11==3:
			var p:=q+n*17.56
			w._lamp(g,p.x,p.y,true,4.1)
	_ride(w,g,curves,5.01)
	for x:float in DYKES:
		var dz:=LOOP.y*sqrt(1.-pow((x-LAKE.x)/LOOP.x,2.))
		var base:=LAKE.y-dz+4.1
		var end:=LAKE.y+dz-4.1
		_water_walk(w,g,x,base,end,6.72 if x< -1000. else 5.37)
		if x< -1000.:
			_covered(w,g,x,-1942.,-1868.)
			_covered(w,g,x,-2078.,-2014.)
		else:
			_covered(w,g,x,-1997.,-1965.)
		for z in range(int(base+6.),int(end-5.),6):
			for side in [-1.,1.]:
				g.cyl("rail_concrete",.283,.317,.72,Vector3(x+side*2.31,-.326,z),11)
	# Shore islands have individual contours, clear of both public crossings.
	var isles:=[]
	for spec in [[-1156,-1991,24,36],[-1138,-1929,16,11],[-1125,-2058,9,12],[-1053,-2028,21,13],[-1039,-1908,18,24],[-1009,-1972,45,31],[-974,-2070,31,16],[-958,-1884,21,12],[-937,-2012,12,22],[-842,-1945,25,33],[-830,-2016,34,22],[-869,-2062,13,15]]:
		var p:=Vector2(spec[0],spec[1])
		var r:=Vector2(spec[2],spec[3])
		_island(w,g,p,r,isles.size())
		isles.append([p,r])
	w.map_data.yuhe_islands=isles
	# Open belvedere with paired projecting roofs on the largest planted island.
	Arch.pavilion(g,-996.,-1974.,.89,4.7,4.95,2.81,"wood_mid","roof_tile_dark","roof_tile_gray",1.41,.71,false)
	for j in 20:
		var x:=rng.randf_range(-1083.,-1064.)
		var z:=rng.randf_range(-1949.,-1875.)
		_duck(g,Vector2(x,z),rng.randf_range(-.41,.79),j%3==0)
	for j in 13:
		var x:=rng.randf_range(-1112.,-1099.)
		var z:=rng.randf_range(-1905.,-1890.)
		_duck(g,Vector2(x,z),rng.randf_range(-1.3,-.6),j%2==0)
	# Entrance planting shaped by the curved path and the water edge.
	for j in 244:
		var edge_x:=rng.randf_range(-1121.,-1094.)
		var z:=LAKE.y+SHORE.y*sqrt(1.-pow((edge_x-LAKE.x)/SHORE.x,2.))
		var off:=rng.randf_range(-1.85,2.83)
		var pt:=Vector2(edge_x,z+off)
		if j%8==0 and absf(edge_x+1099.)>1.:w.planting.place(6,_xyz(pt,-.13),rng.randf_range(.73,1.99),-90.,.64)
		elif off>1.65:w.planting.place(2 if j%4 else 0,_xyz(pt,.021),rng.randf_range(.45,1.01))
		else:
			var h:=rng.randf_range(.23,.665) if edge_x> -1104. else rng.randf_range(.59,1.13)
			_grass(pt,h,j%3==0)
	for j in 120:
		var p:=Vector2(rng.randf_range(-1107.,-1096.),rng.randf_range(-1865.,-1861.))
		if p.distance_to(Vector2(-1102,-1859))<2.25:continue
		w.planting.place(0 if j%3 else 3,_xyz(p,.021),rng.randf_range(.34,.759))
	for j in 540:
		var p:=Vector2(rng.randf_range(-1132.,-1061.),rng.randf_range(-1875.,-1823.))
		if minf(absf(p.x+1113.),absf(p.x+1090.))<3.8:continue
		var radius:=((p-LAKE)/LOOP).length()
		if absf(radius-1.)<.029 or ((p-LAKE)/SHORE).length()<1.014:continue
		if p.distance_to(Vector2(-1102.,-1859.))<3.:continue
		w.planting.place(0 if j%6 else 2,_xyz(p,.018),rng.randf_range(.46,1.04))
	_tree(w,Vector2(-1110.,-1860.),"ginkgo",1.42)
	_tree(w,Vector2(-1081.,-1848.),"autumn",1.18)
	_post(w,g,Vector2(-1095.6,-1846.5),.2,"湖心廊桥   ↑","玉湖   /   COVERED BRIDGE")
	HdUtil.text(w,"玉 河 湿 地 公 园",Vector3(-1099.,1.17,-1825.68),.533,Color("f0dbc0"),0.,"serif_bold")
	g.box("main_stone_dark",Vector3(8.56,1.8,.71),Vector3(-1099.,.93,-1826.053))
	g.box("bronze_gold",Vector3(8.57,.043,.733),Vector3(-1099.,1.793,-1826.053))
	HdUtil.text(w,"Y U H E    W E T L A N D    P A R K",Vector3(-1099.,.49,-1825.68),.168,Color("f0dbc0"),0.)
	w._add_box_collider(Vector3(-1099.,.91,-1826.),Vector3(8.56,1.8,.71))
	g.commit(w.props_root,"YuhuCauseways")
	for x:float in DYKES:
		for j in 9:
			var u:=x+(.93 if j%2 else -.85)
			YmyDistrict.add_walker(w,u,-1872.,u,-2084.,["cloth_red","cloth_white","cloth_navy","cloth_khaki"][j%4],"cloth_black",.74+j*.046)

			w.walkers[-1].ground_y=.154

static func _roof_pt(x:float,z:float,sx:float,sz:float,y:float,rise:float,t:float,u:float)->Vector3:
	# Four matching, concave eaves. u goes from the broad drip edge to the ridge.
	var k:=pow(absf(t),5.)*(1.-u)*(1.-u)
	var inset:=sz*.909*u
	return Vector3(x+t*(sx-inset+k*.38),y+rise*pow(u,1.77)+k*rise*.39,z+sz-inset+k*.38)

static func _crown(g:Geo,half_w:float,half_d:float,y:float,rise:float)->void:
	var factor:=half_d*.909
	for side in 4:
		g.push_tr(Vector3.ZERO,side*PI*.5)
		var sx:=half_w if side%2==0 else half_d
		var sz:=half_d if side%2==0 else half_w
		var n:=clampi(ceili(sx*2./.53),19,153)
		# Side width and depth must contract by the same absolute hip inset.
		for j in n:
			var left:=float(j)*2./n-1.
			var right:=float(j+1)*2./n-1.
			var a:Vector3
			var b:Vector3
			for k in 6:
				var u:=float(k)/6.
				var v:=float(k+1)/6.
				a=_roof_pt(0,0,sx,half_d,y,rise,left,u)+Vector3.BACK*(sz-half_d)
				b=_roof_pt(0,0,sx,half_d,y,rise,right,u)+Vector3.BACK*(sz-half_d)
				var c:=_roof_pt(0,0,sx,half_d,y,rise,right,v)+Vector3.BACK*(sz-half_d)
				var d:=_roof_pt(0,0,sx,half_d,y,rise,left,v)+Vector3.BACK*(sz-half_d)
				g.quad("palace_gold",a,d,c,b)
				if k==0:
					g.cyl_between("bronze_gold",a,b,.128,7)
					g.cyl_between("museum_border",a-Vector3.UP*.31,b-Vector3.UP*.31,.259,7)
				if j%2==0 or j==0 or j==n-1:
					g.cyl_between("palace_gold",a+Vector3.UP*.054,d+Vector3.UP*.054,.136 if j==0 else .065,6)
				if j==0 and k==0:
					g.cyl_between("palace_gold",a,a+Vector3(-.945,.631,.945),.156,8)
			# Drip line and warm, longitudinal cove lighting on the underside.
		g.box("lamp_glass",Vector3(sx*1.62,.046,.16),Vector3(0,y-.411,sz-1.18))
		g.pop()
	g.box("palace_gold",Vector3(2.*(half_w-factor),.24,2.*(half_d-factor)),Vector3(0,y+rise-.081,0))

static func _gallery(w:CampusWorld,g:Geo,c:Vector2,sx:float,sz:float,h:float,doubled:bool)->void:
	g.push_tr(_xyz(c))
	g.box("main_stone_dark",Vector3(sx*2.+4.36,5.6,sz*2.+4.83),Vector3(0,2.8,0))
	g.box("museum_red",Vector3(2.*sx,h-5.,2.*sz),Vector3(0,(h+5.)*.5,0))
	for j in 4:
		g.push_tr(Vector3.ZERO,PI*.5*j)
		var width:=sx if j%2==0 else sz
		var depth:=sz if j%2==0 else sx
		var bays:=maxi(5,roundi(width/2.54))
		for level in [5.57,6.21,h-1.04,h-.63,h-.32]:
			g.box("bronze_gold" if level==6.21 else "museum_border",Vector3(width*2.+.91,.198,.61),Vector3(0,level,depth))
		g.box("bay_glass_bronze",Vector3(2.*width-.8,4.47,.12),Vector3(0,2.85,depth+2.42))
		g.box("main_stone",Vector3(width*2.+5.13,.495,1.37),Vector3(0,5.38,depth+2.14))
		for k in range(bays+1):
			var x:float=lerpf(-width,width,float(k)/bays)
			g.box("main_stone",Vector3(.66,4.97,.872),Vector3(x,2.56,depth+2.49))
			g.box("museum_red",Vector3(.49,h-5.35,.517),Vector3(x,(h+5.35)*.5,depth+.136))
			g.box("museum_border",Vector3(.701,.48,1.87),Vector3(x,h-.28,depth+.576))
			if k==bays:continue
			var slot:=width/bays
			var mid:=x+slot
			if k>0 and k<bays-1:
				g.box("bay_glass_bronze",Vector3(1.43*slot,h-8.31,.114),Vector3(mid,(h+5.57)*.5,depth+.05))
				for l in 7:
					var xx:=mid+slot*(l-3)*.22
					g.box("museum_border",Vector3(.105,h-8.23,.23),Vector3(xx,(h+5.57)*.5,depth+.183))
					if j==0 and l%3==1:
						g.box("bronze_gold",Vector3(.027,h-8.42,.054),Vector3(xx,(h+5.57)*.5,depth+.306))
				for hh in [7.286,8.24,h-3.17]:
					g.box("museum_border",Vector3(1.56*slot,.14,.211),Vector3(mid,hh,depth+.241))
		g.pop()
	_crown(g,sx+3.52,sz+3.54,h,4.18 if doubled else 3.39)
	if doubled:
		g.box("museum_red",Vector3(sx*1.76,6.34,sz*1.61),Vector3(0,h+3.25,0))
		for side in [-1.,1.]:
			g.box("bay_glass_bronze",Vector3(sx*1.72,2.86,.15),Vector3(0,h+4.41,side*(sz*.805+.04)))
			for j in 39:g.box("museum_border",Vector3(.203,3.1,.32),Vector3((j-19)*sx*.044,h+4.41,side*(sz*.805+.173)))
		_crown(g,sx*.923,sz*.94,h+6.37,4.17)
	g.pop()
	w._add_box_collider(Vector3(c.x,h*.5,c.y),Vector3(sx*2+4.,h,sz*2+4.6))
	w._record_building(Rect2(c.x-sx,c.y-sz,sx*2.,sz*2.),Color("784233"),"北院区")

static func _museum(w:CampusWorld)->void:
	var g:=Geo.new(w.mats.d)
	# East-west axis, gray court walls, red galleries and deep gilded eaves.
	_gallery(w,g,Vector2(-1420.,-1963.),39.,19.,19.6,true)
	_gallery(w,g,Vector2(-1516.,-1957.),42.,16.,16.1,false)
	_gallery(w,g,Vector2(-1602.,-1973.),32.,22.,17.45,false)
	_gallery(w,g,Vector2(-1325.,-1966.),35.,16.,15.3,false)
	_gallery(w,g,Vector2(-1685.,-1943.),32.,14.,12.3,false)
	for j in 3:
		var x:float=[-1369.,-1471.,-1564.][j]
		g.box("bay_glass_bronze",Vector3(33.,9.1,17.),Vector3(x,5.01,-1962.))
		g.box("main_stone_dark",Vector3(33.,.78,18.9),Vector3(x,9.84,-1962.))
		w._add_box_collider(Vector3(x,4.5,-1962.),Vector3(29.,9.,17.))
	for j in 12:
		g.box("main_stone",Vector3(67.2-.102*j,.147,7.53-.454*j),Vector3(-1420.,.069+.134*j,-1930.-j*.227))
	w._add_ramp(Vector3.ZERO,-1420.,67.,-1931.69,1.67,-1926.16,.0)
	w._add_path(-1725.,-1265.,-1937.,-1913.,"plaza_light")
	w._add_path(-1431.,-1409.,-1913.,-1820.,"path_light")
	for i in range(-1695,-1283,12):
		if absf(i+1420)<18.:continue
		_tree(w,Vector2(i,-1923.),"pine" if i%4==1 else "ginkgo",1.17)
		w._lamp(g,i-4.,-1919.,i%36==1,4.35)
	for side in [-1.,1.]:
		var x:float=-1420.+side*102.
		var a:=Vector2(x,-1870.)
		var r:=Vector2(95.,38.)
		w.flat_geo.disc("water",a,r,.092,.12,96)
		w.map_data.waters.append({"c":a,"r":r,"island":Vector2.ZERO,"name":"北院水庭"})
		w._water_wall_ellipse(a,r,96,.0)
		for i in 141:
			var t:=TAU*i/141.
			var n:=Vector2(cos(t),sin(t))
			var pt:=a+r*n
			if i%6==0 and absf(pt.x+1420.)>50.:
				_tree(w,pt+n*3.68,"willow" if i%12 else "poplar",1.15)
			for k in 3:
				if absf(pt.x+1420.)>20. and sin(t*12.)>-.44:
					_grass(pt+n*rng.randf_range(-2.,.93)+n.orthogonal()*rng.randf_range(-1.,1.),rng.randf_range(.64,1.22),i%3!=1)
		var x0:float=-1420.+side*5.74
		Arch.balustrade(g,Vector3(x0,.0,-1905.),Vector3(x0,.0,-1836.),"pale_stone",1.07,2.24,true)
		w._add_box_collider(Vector3(x0,.51,-1870.5),Vector3(.3,1.112,69.))
		for j in 20:
			var p:=Vector2(-1420.+side*(10.27+rng.randf_range(.12,7.13)),-1826.+rng.randf_range(-1.,1.33))
			w.planting.scatter(p.x,p.y,1.68,1.15,16,.088,1.18)
		for xx in [12.22,22.25,33.8]:
			_tree(w,Vector2(-1420.+side*xx,-1827.),"ginkgo" if xx>18. else "pine",1.21)
		for j in 6:
			var pos:=Vector3(-1420.+side*(1.65+j*.45),0,-1927.5)
			YmyDistrict.add_walker(w,pos.x,-1922.,pos.x,-1832.,"cloth_white" if j%2 else "cloth_black","cloth_denim",.88+.084*j)
	g.box("main_stone_dark",Vector3(6.36,1.43,.629),Vector3(-1425.91,.736,-1834.35))
	HdUtil.text(w,"故 宫 博 物 院 北 院 区",Vector3(-1425.91,.967,-1834.021),.361,Color("e7d7b0"),0.,"serif_bold")
	HdUtil.text(w,"THE PALACE MUSEUM    /    NORTH",Vector3(-1425.91,.438,-1834.021),.13,Color("d6c6a5"),0.)
	w._add_box_collider(Vector3(-1425.91,.712,-1834.35),Vector3(6.36,1.44,.626))
	for x in [-1428.8,-1427.9,-1425.6,-1424.8,-1423.2]:
		w.planting.scatter(x,-1833.6,.86,.26,26,.067,.62)
	for side in [-1.,1.]:
		for j in 4:
			var zz:float=-1830.-j*17.69
			g.box("wood_dark",Vector3(.301,2.53,.301),Vector3(-1420.+side*8.29,1.299,zz))
			g.box("lamp_glass",Vector3(.366,.788,.366),Vector3(-1420.+side*8.29,2.599,zz))
			g.box("bronze_gold",Vector3(.462,.145,.462),Vector3(-1420.+side*8.29,3.047,zz))
			_lantern(w,Vector3(-1420.+side*8.29,2.593,zz),8.6)
	g.commit(w.buildings_root,"PalaceNorthWaterCourt")


static func _river_at(x:float)->Vector2:
	var t:=x+662.
	var spread:=smoothstep(-430.,220.,x)
	var tail:=smoothstep(354.,510.,x)
	var south:=-2174.+11.8*sin(.013*t)+4.8*sin(.029*t)+2.35*sin(.051*t)+142.*spread-114.*tail
	var north:=-2259.+15.1*sin(.011*t-.6)-5.63*sin(.028*t)-113.*spread+111.*tail
	return Vector2(north,south)

static func _heron(g:Geo,p:Vector2,angle:float)->void:
	g.push_tr(_xyz(p,.112),angle)
	for s in [-1.,1.]:
		g.cyl("duck_wing",.011,.009,.492,Vector3(s*.056,0,0),6)
	g.push(Transform3D(Basis.IDENTITY.scaled(Vector3(.69,.9,1.85)),Vector3(0,.521,0)))
	g.sphere("facade_white",.164,Vector3.ZERO,1.,12,6)
	g.pop()
	for side in [-1.,1.]:
		g.push(Transform3D(Basis.IDENTITY.scaled(Vector3(.36,.76,1.81)),Vector3(side*.091,.536,-.11)))
		g.sphere("facade_gray",.141,Vector3.ZERO,1.,8,5)
		g.pop()
	var n0:=Vector3(0,.533,.16)
	var n1:=Vector3(0,.617,.244)
	var n2:=Vector3(0,.855,.162)
	var n3:=Vector3(0,.943,.251)
	g.cyl_between("flower_white",n0,n1,.074,8)
	g.cyl_between("flower_white",n1,n2,.044,8)
	g.cyl_between("flower_white",n2,n3,.032,8)
	g.sphere("flower_white",.069,n3,.88,11,6)
	g.cyl_between("reed_dry",n3,n3+Vector3(0,-.026,.231),.016,6)
	g.cyl_between("duck_wing",n3+Vector3(0,.04,.019),n3+Vector3(0,.011,-.123),.02,6)
	for side in [-1.,1.]:
		g.sphere("duck_wing",.012,Vector3(side*.054,.966,.278),1.,6,4)
	g.pop()

static func _pier(w:CampusWorld,g:Geo,front:float)->void:
	var deck:=Vector2(212.,front)
	var tail:=_river_at(deck.x).y+9.
	var length:=tail-front
	var mid:=(tail+front)*.5
	g.box("wood_dark",Vector3(12.12,.24,length),Vector3(deck.x,.073,mid))
	for j in ceili(length/.221):
		var z:=front+.11+j*.221
		g.box("wood_mid" if j%6 else "cp_timber",Vector3(12.,.069,.212),Vector3(deck.x,.223,z))
	for s in [-1.,1.]:
		var x:float=deck.x+5.89*s
		w._add_box_collider(Vector3(x,.772,mid),Vector3(.19,1.23,length))
		for z in range(int(front),int(tail),2):
			g.cyl("black_iron",.056,.061,1.49,Vector3(x,-.16,z),8)
			if z%6==0:g.box("lamp_glass",Vector3(.128,.098,.121),Vector3(x,1.28,z))
		for y in [.6,.856,1.079,1.33]:
			g.box("wood_mid" if y>1.2 else "steel_gray",Vector3(.131 if y>1.2 else .026,.089 if y>1.2 else .026,length),Vector3(x,y,mid))
	for j in 7:
		var x:=deck.x-5.89+1.96*j
		g.cyl("black_iron",.056,.061,1.49,Vector3(x,-.16,front),8)
	for y in [.56,.804,1.029,1.31]:
		g.box("wood_mid" if y>1.2 else "steel_gray",Vector3(11.87,.108 if y>1.2 else .026,.131 if y>1.2 else .026),Vector3(deck.x,y,front))
	w._add_box_collider(Vector3(deck.x,.75,front),Vector3(12.12,1.28,.228))
	w._add_box_collider(Vector3(deck.x,.115,mid),Vector3(12.13,.266,length))
	w._add_ramp(Vector3.ZERO,deck.x,12.,tail,.247,tail+3.6,0.)
	g.box("wood_mid",Vector3(12.,.087,3.62),Vector3(deck.x,.086,tail+1.81),0.,.069)
	w.map_data.paths.append({"rect":Rect2(206,front,12.,length+3.6),"kind":"path"})
	# Fixed binoculars, central pivot, objective shades and paired eyecups.
	for x in [208.45,215.36]:
		var p:=Vector3(x,.26,front+8.29)
		g.push_tr(p,-.29)
		g.cyl("steel_gray",.24,.31,.098,Vector3.ZERO,14)
		g.cyl("black_iron",.073,.109,1.24,Vector3(0,.084,0),12)
		g.cyl("bronze_gold",.094,.103,.11,Vector3(0,1.016,0),12)
		g.box("steel_gray",Vector3(.34,.144,.195),Vector3(0,1.297,0))
		for sign_x in [-1.,1.]:
			var a:=Vector3(.112*sign_x,1.426,-.199)
			g.cyl_between("steel_gray",a,a+Vector3(0,0,.397),.086,11)
			g.cyl_between("black_iron",a,a-Vector3(0,0,.112),.092,11)
			g.cyl_between("glass_cool",a-Vector3(0,0,.113),a-Vector3(0,0,.12),.079,11)
			g.cyl_between("black_iron",a+Vector3(0,0,.197),a+Vector3(0,0,.49),.05,10)
		g.pop()
		w._add_cyl_collider(p+Vector3.UP*.71,.219,1.46)
	_lantern(w,Vector3(212.,2.45,tail),9.7)
	_post(w,g,Vector2(219.7,tail),-.53,"沙河水库 · 观鸟台","保持安静  /  请勿投喂")

static func _river(w:CampusWorld)->void:
	var g:=Geo.new(w.mats.d)
	var a:=PackedVector2Array()
	var b:=PackedVector2Array()
	var north_path:=PackedVector2Array()
	var south_path:=PackedVector2Array()
	var gaps:=[Vector2(-460.8,-453.2),Vector2(341.2,348.8)]
	var gaps_s:=gaps.duplicate()
	gaps_s.append(Vector2(206.1,217.9))
	for i in 581:
		var x:float=-1810.+4.*i
		var edge:=_river_at(x)
		var q:=Vector2(x,edge.x)
		var p:=Vector2(x,edge.y)
		if i:
			w.flat_geo.quad("water",_xyz(a[-1],.099),_xyz(q,.099),_xyz(p,.099),_xyz(b[-1],.099))
			_cut_wall(a[-1],q,gaps)
			_cut_wall(b[-1],p,gaps_s)
		a.append(q)
		b.append(p)
		north_path.append(q-Vector2(0,14))
		south_path.append(p+Vector2(0,14))
		# Driftwood and wetland grasses are clustered along short stretches.
		if minf(absf(x+457.),absf(x-345.))<7.9:continue
		for side in [-1.,1.]:
			var e:=p if side>0 else q
			if side>0. and absf(x-212.)<8.7:continue
			if side>0. and minf(absf(x+1240.),minf(absf(x+1113.),absf(x+828.)))<5.6:continue
			var noise:float=.47+.34*sin(x*.135+side)+.17*cos(x*.046)
			if i%2==0 and noise>.35 and not (x> -691. and x< -610. and side>0.):
				_tree(w,e+Vector2(0,side*rng.randf_range(4.,8.5)),"willow" if i%4 else "plane",rng.randf_range(.84,1.33))
			if i%3==2:
				_tree(w,e+Vector2(0,side*rng.randf_range(20.,22.)),"ginkgo" if i%2 else "poplar",1.3)
			if i%11==6:w._lamp(g,e.x,e.y+side*18.3, i%33==6,4.72)
			if i%21==0:
				w.planting.place(4,_xyz(e+Vector2(0,side*9.64),.039),1.743,PI if side>0. else 0.,.78)
			if noise>.33:
				for j in range(1,ceili(9.*noise)+3):
					var reed:=e+Vector2(rng.randf_range(-2.4,2.4),rng.randf_range(-1.64,2.43))
					_grass(reed,rng.randf_range(.72,1.42),j%5!=0)
			elif i%5==1:
				w.planting.place(6,_xyz(e,-.17),rng.randf_range(1.67,4.11),-90.,rng.randf_range(.51,.92))
	# One wetland polygon, so the map and collisions follow the same banks.
	b.reverse()
	a.append_array(b)
	w.map_data.river_polygon=a
	_ride(w,g,south_path,6.14)
	_ride(w,g,north_path,5.28,true)
	for x:float in CROSSINGS:
		var water:=_river_at(x)
		_water_walk(w,g,x,water.x-9.72,water.y+9.75,7.84,false)
		var width:=6.2 if x<0 else 5.4
		_ride(w,g,_spline([Vector2(x,water.x-9.5),Vector2(x,-2620.)]),width)
		for j in range(int(water.x-7.),int(water.y+9.),17):
			var post:=Vector3(x,0,j)
			for s in [-1.,1.]:
				g.push_tr(post+Vector3(s*3.71,0,0))
				g.cyl("steel_gray",.059,.082,3.24,Vector3.ZERO,8)
				g.box("steel_gray",Vector3(.912,.088,.181),Vector3(-s*.389,3.24,0))
				g.box("lamp_glass",Vector3(.842,.062,.151),Vector3(-s*.389,3.166,0))
				g.pop()
			if j%2==0:_lantern(w,post+Vector3.UP*3.12,11.)
		for j in range(int(water.x-36.),-2617,-11):
			for sign_x in [-1.,1.]:
				_tree(w,Vector2(x+sign_x*5.31,j),"plane" if j%2==0 else "ginkgo",1.11)
		for i in 5:
			var px:=x+(1.76 if i%2==0 else -1.76)
			YmyDistrict.add_walker(w,px,water.x-8.,px,water.y+8.,"cloth_khaki" if i%3 else "cloth_navy","cloth_denim",1.04+.12*i)
			w.walkers[-1].ground_y=.181
	_post(w,g,Vector2(-451.,-2573.),.0,"↑  昌平 · 延庆","沙河站 →    南沙河 ↓")
	_post(w,g,Vector2(-452.,-2138.),.0,"↑  沙河站","← 玉河湿地   观鸟台 →")
	_post(w,g,Vector2(-643.,_river_at(-643.).y+18.9),-1.35,"南沙河滨水绿道","前往沙河水库  ↑")
	# Channel-facing plate girder rail with galvanized cables and wood caps.
	for i in 28:
		var x:float=-692.+i*3.
		var z:=_river_at(x).y+9.51
		var p:=Vector3(x,.0,z)
		g.cyl("black_iron",.049,.064,1.197,p,8)
		if i:
			var q:=Vector3(x-3.,0.,_river_at(x-3.).y+9.51)
			for h in [.32,.55,.78,1.122]:
				g.cyl_between("wood_mid" if h>1. else "steel_gray",p+Vector3.UP*h,q+Vector3.UP*h,.061 if h>1. else .014,7)
	_pier(w,g,-2073.)
	for k in 5:
		var origin:=Vector2(224.+rng.randf_range(-48.,59.),-2081.-k*38.)
		for i in 17:
			_duck(g,origin+Vector2(i*1.41,-absf(i-7.)*.9+rng.randf_range(-2.,1.)),.93*k+.18*(i%4),i%2==0)
	for j in 19:
		var x:=220.+j*1.07
		var z:=-2069.+2.4*cos(j*.61)
		w.planting.place(6,Vector3(x,-.345,z),rng.randf_range(1.31,2.07),-90.,.78)
		_heron(g,Vector2(x,z-.99),j*2.3)
	for i in 38:
		var x:=rng.randf_range(219.,232.)
		_grass(Vector2(x,rng.randf_range(-2061.,-2053.)),rng.randf_range(.78,1.49),true)
	for k in 12:
		_duck(g,Vector2(218.+k*.64,-2055.-.81*k),1.91,k%3==2)
	for p in [Vector2(-1653.,-2213.),Vector2(-822.,-2214.),Vector2(-531.,-2229.),Vector2(19,-2231),Vector2(89.,-2145.),Vector2(245.,-2297.),Vector2(407.,-2219.)]:
		_island(w,g,p,Vector2(25.,9.3),2)
	g.commit(w.water_root,"NanshaBanks")


static func _metro(w:CampusWorld,g:Geo)->void:
	const X:=-386.
	# Elevated Changping Line viaduct. Omit piers at roads, levees and the lake path.
	g.box_b("rail_concrete",X-3.85,X+3.85,7.02,7.56,-2618.,-1650.)
	for side in [-1.,1.]:
		g.box("rail_concrete",Vector3(.326,.786,968.),Vector3(X+side*3.68,7.954,-2134.))
		for dy in [-.724,.724]:
			g.box("steel_gray",Vector3(.132,.212,968.),Vector3(X+side*1.65+dy,7.74,-2134.))
		for j in 2:g.box("black_iron",Vector3(.037,.032,968.),Vector3(X+side*1.65,12.741+j*.482,-2134.))
	for i in 482:
		g.box("roof_modern",Vector3(6.7,.109,.184),Vector3(X,7.61,-2615.+2.*i))
	var edge:=_river_at(X)
	for z in range(-2603,-1651,25):
		if absf(z+1797.)<17. or absf(z+1818.)<8. or absf(z+2382.)<18. or absf(z+2397.5)<4.:continue
		if absf(z-(edge.x-14.))<5. or absf(z-(edge.y+14.))<5.:continue
		g.box("rail_concrete",Vector3(1.72,6.4,1.971),Vector3(X,3.14,z))
		g.box("rail_concrete",Vector3(6.82,1.12,2.42),Vector3(X,6.61,z))
		for sign_x in [-1.,1.]:
			g.cyl_between("rail_concrete",Vector3(X,4.595,z),Vector3(X+sign_x*2.36,6.5,z),.758,7)
			if absf(z+2465.)<68.:continue
			g.box("steel_gray",Vector3(.119,5.47,.148),Vector3(X+sign_x*3.64,10.775,z))
			g.box("steel_gray",Vector3(2.36,.09,.07),Vector3(X+sign_x*2.595,13.16,z))
			g.cyl_between("steel_gray",Vector3(X+sign_x*3.64,12.066,z),Vector3(X+sign_x*1.89,13.16,z),.043,6)
		w._add_box_collider(Vector3(X,3.5,z),Vector3(1.78,7.,2.02))
	# Two-tone cars with recessed doors, black intercar gangways and cab lamps.
	var train:=Node3D.new()
	train.name="ShaheChangpingLine"
	w.props_root.add_child(train)
	var car:=Geo.new(w.mats.d)
	for j in 6:
		var z:=(j-2.5)*17.64
		car.box("train_white",Vector3(2.82,2.91,17.16),Vector3(0,9.773,z))
		car.box("cp_pink",Vector3(2.86,.463,17.184),Vector3(0,9.19,z))
		car.box("glass_deep",Vector3(2.879,.952,16.969),Vector3(0,10.101,z))
		car.box("cp_pink",Vector3(2.87,.084,17.168),Vector3(0,10.779,z))
		car.box("steel_gray",Vector3(2.91,.114,17.226),Vector3(0,8.303,z))
		if j<5:car.box("black_iron",Vector3(2.45,2.51,.58),Vector3(0,9.72,z+8.8))
		for s in [-1.,1.]:
			car.box("black_iron",Vector3(2.431,.392,2.936),Vector3(0,8.054,z+s*5.884))
			car.box("facade_gray",Vector3(1.65,.231,3.246),Vector3(0,11.302,z+s*3.66))
			for door_z in [-6.18,-2.06,2.06,6.18]:
				car.box("train_white",Vector3(.069,2.277,1.58),Vector3(s*1.472,9.615,z+door_z))
				for sz in [-1.,1.]:
					car.box("glass_cool",Vector3(.064,1.079,.478),Vector3(s*1.49,10.013,z+door_z+sz*.391))
				car.box("steel_gray",Vector3(.064,2.31,.041),Vector3(s*1.49,9.6,z+door_z))
			var cab:float=s*52.713
			if j==0:
				car.box("glass_deep",Vector3(2.648,1.41,.097),Vector3(0,10.21,cab))
				for side in [-1.,1.]:
					car.box("headlight" if s<0. else "taillight",Vector3(.37,.181,.112),Vector3(side*.793,8.986,cab))
	car.commit(train,"ChangpingCars",true)
	train.position=Vector3(X+1.65,0,-2474.)
	w.vehicles.append({"node":train,"kind":"rail","a":Vector2(X,-2562),"b":Vector2(X,-1707),"t":.10292,"dir":1.,"speed":18.4,"stops":[-2465.],"y":0.})

static func _station(w:CampusWorld)->void:
	var g:=Geo.new(w.mats.d)
	const X:=-386.
	const Z:=-2465.
	_metro(w,g)
	_road(w,g,true,-2382.,-1563.,448.,[-1110.,-846.,-457.,-386.,-308.,345.])
	_road(w,g,false,-308.,-2617.,-2390.,[-2382.])
	for j in 8:
		HdRoads._moving_car(w,Vector2(-1540.,-2379.76),Vector2(427.,-2379.76),(j+.49)*.125,["car_white","car_silver","car_blue","car_black"][j%4],13.1)
		HdRoads._moving_car(w,Vector2(427.,-2384.24),Vector2(-1540.,-2384.24),(j+.3)*.125,["car_white","car_black","car_silver"][j%3],12.1)
	HdRoads._moving_bus(w,Vector2(438.,-2388.38),Vector2(-1447.,-2388.38),.363,9.2,"地铁沙河站")
	w._add_path(-430.,-321.85,-2552.,-2396.,"plaza_light")
	_ride(w,g,_spline([Vector2(-457.,-2397.5),Vector2(-322.,-2397.5),Vector2(345.,-2397.5)]),4.67,true)
	w._record_building(Rect2(-399.,-2524.,26.,118.),Color("8da4a6"),"沙河站")
	# Glazed viaduct. Warm grey cladding, folded edge beams, recessed window wall
	# with a smaller scale geometric screen below and the pink line stripe.
	for side in [-1.,1.]:
		var dx:float=X+side*11.61
		var xp:float=X+side*7.71
		g.box("rail_concrete",Vector3(8.11,1.126,118.),Vector3(xp,7.809,Z))
		g.box("steel_gray",Vector3(8.739,.328,119.44),Vector3(xp,7.167,Z))
		g.box("line_yellow",Vector3(.22,.039,116.),Vector3(X+side*4.339,8.392,Z))
		g.box("station_mint",Vector3(.228,1.01,118.81),Vector3(dx,8.394,Z))
		g.box("glass_teal",Vector3(.168,4.87,118.81),Vector3(dx,11.182,Z))
		g.box("cp_pink",Vector3(.266,.131,118.944),Vector3(dx,9.44,Z))
		g.box("facade_white",Vector3(.398,1.431,119.347),Vector3(dx,14.1,Z))
		for h in [8.915,9.67,11.528,13.315,14.558]:
			g.box("steel_gray",Vector3(.312,.088,119.),Vector3(dx,h,Z))
		for z in range(-2523,-2405,2):
			g.box("facade_gray",Vector3(.389,6.469,.091),Vector3(dx,10.94,z))
			if absi(z)%6==3:
				g.box("facade_white",Vector3(.577,6.465,.323),Vector3(dx,10.928,z))
				g.cyl_between("facade_white",Vector3(dx,12.367,z),Vector3(dx+side*2.377,14.738,z),.14,7)
				g.box("lamp_glass",Vector3(.146,.088,4.71),Vector3(xp,14.611,z))
			if absi(z)%4==3:
				for f in [-1.,1.]:
					g.cyl_between("facade_white",Vector3(dx,9.831,z),Vector3(dx,13.235,z+f*2.),.048,6)
		for j in 10:
			var z:=Z+12.*(j-4.5)
			g.cyl("rail_concrete",.579,.711,7.241,Vector3(xp,.0,z),12)
			g.box("rail_concrete",Vector3(6.986,.895,2.3),Vector3(xp,6.529,z))
			g.box("steel_gray",Vector3(8.932,.197,.439),Vector3(xp,6.08,z))
			w._add_cyl_collider(Vector3(xp,3.55,z),.709,7.1)
		g.box("roof_modern",Vector3(15.1,.282,121.672),Vector3(X+side*7.394,15.71,Z),0.,0.,-side*.124)
		g.box("facade_white",Vector3(.33,.664,121.744),Vector3(X+side*14.812,14.804,Z))
		for t in range(-2525,-2404,3):
			g.box("steel_gray",Vector3(15.1,.106,.156),Vector3(X+side*7.394,15.91,t),0.,0.,-side*.124)
		for z in [-2524.57,-2405.69]:
			g.box("glass_deep",Vector3(8.271,5.09,.214),Vector3(xp,11.125,z))
			for j in 6:g.box("facade_white",Vector3(.092,5.337,.308),Vector3(xp+(j-2.5)*1.54,11.124,z))
		g.box("facade_white",Vector3(.521,2.74,15.238),Vector3(X+side*11.895,11.616,Z+34.))
		HdUtil.text(w,"沙 河",Vector3(X+side*12.186,11.987,Z+34.),1.116,Color("24292a"),side*PI*.5)
		HdUtil.text(w,"SHAHE",Vector3(X+side*12.186,10.794,Z+34.),.451,Color("294149"),side*PI*.5)
	# Separate east entrance and a covered stair footbridge.
	for z in [-2497.5,-2452.5]:
		var xx:=-351.8
		g.box("rail_concrete",Vector3(23.9,.607,5.88),Vector3(-363.1,7.216,z))
		g.box("station_mint",Vector3(24.,.342,6.601),Vector3(-363.1,11.342,z))
		for side in [-1.,1.]:
			g.box("glass_teal",Vector3(23.1,3.72,.11),Vector3(-363.3,9.364,z+side*2.817))
			g.box("steel_gray",Vector3(23.45,.21,.311),Vector3(-363.3,8.312,z+side*2.817))
			for j in 11:
				var x:=-373.44+2.057*j
				g.box("facade_white",Vector3(.15,3.92,.204),Vector3(x,9.391,z+side*2.843))
			g.cyl("rail_concrete",.55,.621,7.026,Vector3(-361.46,.0,z+side*2.312),11)
			w._add_cyl_collider(Vector3(-361.46,3.57,z+side*2.312),.655,7.)
		g.box("bay_glass_teal",Vector3(8.424,11.376,8.274),Vector3(xx,5.79,z))
		g.box("facade_white",Vector3(9.819,.335,9.717),Vector3(xx,11.58,z))
		for s in [-1.,1.]:
			for t in [-1.,1.]:
				g.box("station_mint",Vector3(.471,11.41,.492),Vector3(xx+s*4.133,5.791,z+t*4.1))
		for j in 6:
			g.box("steel_gray",Vector3(8.914,.118,8.664),Vector3(xx,1.749+j*1.523,z))
		g.box("glass_soft",Vector3(8.24,2.812,.078),Vector3(xx,1.591,z+4.276))
		g.box("roof_modern",Vector3(9.91,.859,.31),Vector3(xx,3.123,z+10.997))
		g.box("cp_pink",Vector3(9.911,.115,.325),Vector3(xx,2.719,z+10.997))
		g.box("station_mint",Vector3(9.93,.224,3.477),Vector3(xx,3.991,z+5.057))
		# Entry fins and the permanent canopy (winter partitions removed in autumn).
		for i in 9:g.box("chrome",Vector3(.118,3.544,.115),Vector3(xx+(i-4)*1.02,1.832,z+4.368))
		for j in 2:
			var col:=xx+(2*j-1)*4.23
			g.cyl("steel_gray",.102,.11,3.43,Vector3(col,0,z+6.17),10)
			g.cyl("steel_gray",.104,.114,3.43,Vector3(col,0,z+10.239),10)
		g.box("roof_transit",Vector3(8.824,.072,4.3),Vector3(xx,3.482,z+8.758),0.,.041)
		for j in range(-4,5):
			g.box("steel_gray",Vector3(.076,.122,4.3),Vector3(xx+j*1.012,3.421,z+8.758),0.,.041)
		for n in range(4):
			g.box("lamp_glass",Vector3(1.801,.046,.08),Vector3(xx+(n-1.5)*2.063,3.312,z+8.753))
		var code:="B2" if z> -2470. else "A2"
		HdUtil.text(w,"沙河站    "+code+"      昌平线",Vector3(xx,3.19,z+11.179),.405,Color("eef1ed"),0.)
		HdUtil.text(w,"Shahe        Changping Line",Vector3(xx,2.91,z+11.179),.132,Color("e2e8df"),0.)
		for j in 5:
			g.box("steel_gray",Vector3(.23,1.155,1.74),Vector3(xx+(j-2)*1.366,.651,z+5.682))
			g.box("sig_green",Vector3(.133,.118,.048),Vector3(xx+(j-2)*1.366,1.057,z+6.574))
		w._add_box_collider(Vector3(xx,5.74,z),Vector3(8.45,11.454,8.415))
		w._record_building(Rect2(xx-4.2,z-4.2,8.4,8.4),Color("a1adad"),"出入口")
		_lantern(w,Vector3(xx,3.12,z+7.23),10.)
	# Streetside amenities and worn tactile strips. Leave the central desire line open.
	for k in 75:
		var z:=-2446.+k*.529
		g.box("tactile",Vector3(.419,.043,.521),Vector3(-351.8,.091,z))
		for stripe in range(-1,2):g.box("tactile_rib",Vector3(.044,.028,.469),Vector3(-351.8+stripe*.127,.111,z))
	for x in [-365.7,-330.2]:
		for z in [-2483.,-2466.,-2413.]:
			HdUtil.bike_row(w,g,x,z,PI*.5,13,.773)
			for s in [-1.,1.]:g.box("line_white",Vector3(.122,.024,10.63),Vector3(x+s*1.265,.081,z))
			w._add_box_collider(Vector3(x,.586,z),Vector3(2.09,1.197,10.29))
	for x in [-367.,-334.]:
		for z in [-2537.,-2517.,-2476.,-2458.,-2423.]:
			g.box("main_stone",Vector3(3.18,.554,8.9),Vector3(x,.325,z))
			g.box("garden_hill",Vector3(2.857,.084,8.597),Vector3(x,.619,z))
			w.planting.scatter(x,z,1.39,4.13,43,.663,1.227)
			_tree(w,Vector2(x,z),"ginkgo" if x< -350. else "plane",1.439)
			w._add_box_collider(Vector3(x,.452,z),Vector3(3.18,.79,8.9))
			w.planting.place(4,Vector3(x+(2.18 if x< -350. else -2.18),.069,z),1.726,PI*.5 if x< -350. else -PI*.5,.818)
	for z in [-2422.,-2452.,-2480.,-2511.]:w._lamp(g,-340.9,z,true,5.04)
	for j in 21:
		var x:=-361.+j*.493
		YmyDistrict.add_walker(w,x,-2440.,x+.186*(j%4),-2408.,["cloth_white","cloth_red","cloth_black","cloth_khaki","cloth_navy"][j%5],"cloth_denim",.951+.068*(j%8))
	for j in 12:
		var x:=-347.+j*.78
		YmyDistrict.add_walker(w,x,-2484.,x+.166*(j%4),-2410.,["cloth_black","cloth_khaki","cloth_navy","cloth_white"][j%4],"cloth_black",.944+.053*(j%7))
	HdUtil.bus_shelter(w,-354.,-2395.,PI,"地铁沙河站","专66路  ·  昌52路","沙河")
	HdRoads._road_sign_text(w,g,"百沙路","BAISHA LU",-440.36,-2393.5,0.)
	_post(w,g,Vector2(-466.,-2410.6),.02,"→ 地铁沙河站","↑ 昌平   /   ↓ 南沙河")
	g.commit(w.buildings_root,"ShaheStation")


# Residential buildings are arranged as compounds along Baisha Road.
# Recessed balconies, window bays, trim and AC units, no rooftop billboards.
static func _homes(w:CampusWorld,g:Geo,x:float,z:float,sx:float,levels:int,n:int)->void:
	var tone:String=["facade_warm","cream_stone","facade_gray","light_stone"][n%4]
	var h:=levels*3.091+.845
	var trim:="facade_red" if n%3==0 else "main_stone_dark"
	g.push_tr(Vector3(x,0,z))
	g.box(tone,Vector3(sx,h,15.68),Vector3(0,h*.5,0))
	g.box(trim,Vector3(sx+.441,.644,16.),Vector3(0,h+.265,0))
	g.box("roof_modern",Vector3(sx+.141,.097,15.912),Vector3(0,h+.633,0))
	for k in 2:g.box(tone,Vector3(6.04,2.54,5.221),Vector3((k-.5)*sx*.508,h+1.9,.0))
	var count:=roundi(sx/4.19)
	var width:=sx/count
	for side in [-1.,1.]:
		for i in count:
			var x0:=(i+.5)*width-.5*sx
			if i%4==1:
				g.box(trim,Vector3(width*.963,h-.45,1.72),Vector3(x0,h*.5,side*8.295))
				g.box("bay_glass_cool",Vector3(width*.83,h-1.89,.084),Vector3(x0,h*.5+.28,side*9.167))
				for j in range(1,levels):
					g.box(tone,Vector3(width*.941,.65,.42),Vector3(x0,j*3.091+.325,side*9.16))
					g.box("steel_gray",Vector3(width*.95,.095,.315),Vector3(x0,j*3.091+1.304,side*9.27))
			else:
				g.box("bay_glass_cool",Vector3(width*.566,h-1.03,.177),Vector3(x0,h*.5+.21,side*7.876))
				if i%4==2:
					for j in range(1,levels,2):
						g.box("facade_white",Vector3(.855,.617,.428),Vector3(x0+1.46,j*3.091+1.02,side*8.037))
						g.box("steel_gray",Vector3(.734,.48,.077),Vector3(x0+1.46,j*3.091+1.02,side*8.264))
			g.box("steel_gray",Vector3(.063,h-.978,.174),Vector3(x0,h*.5+.213,side*(9.188 if i%4==1 else 7.956)))
		for j in levels:
			g.box(tone if j else trim,Vector3(sx+.01,1.094,.232),Vector3(0,j*3.091+.678,side*7.934))
		for dx in [-1.,1.]:
			g.box("bay_glass_cool",Vector3(.17,h-.941,2.533),Vector3(dx*sx*.5,h*.5+.261,side*4.12))
			for j in levels:g.box(tone,Vector3(.23,1.13,2.732),Vector3(dx*sx*.5,j*3.091+.678,side*4.12))
		g.box("steel_gray",Vector3(4.842,.264,2.869),Vector3(0,3.529,side*8.56))
		g.box("glass_deep",Vector3(2.445,2.917,.437),Vector3(0,1.54,side*8.197))
	g.pop()
	w._add_box_collider(Vector3(x,h*.5,z),Vector3(sx,h,17.1))
	w._record_building(Rect2(x-sx*.5,z-8.1,sx,16.2),Color("827869"),"住宅")
	for side in [-1.,1.]:
		for i in 7:
			var xx:=x+(float(i)/6.-.5)*sx
			_tree(w,Vector2(xx,z+side*14.39),"plane" if i%2 else "ginkgo",1.235)

static func _woods(w:CampusWorld)->void:
	var g:=Geo.new(w.mats.d)
	# Northern housing. Leave Shahe station visible among integrated street shops,
	# block courtyards and actual street-level bike and pedestrian connections.
	for n in 4:
		var c:float=[-713.,-559.,-223.,-78.][n]
		for j in 3:
			var z:float=-2444.-j*69.
			for k in 2:
				_homes(w,g,c+(k-.5)*61.,z,46.+5.295*((n+j+k)%2),rng.randi_range(6,13),3*n+2*j+k)
			w._add_path(c-63.,c+63.,z+19.,z+23.9,"path")
		w._add_path(c-2.28,c+2.28,-2605.,-2407.,"path")
	for x in [-832.,-636.,-152.,-12.]:
		_road(w,g,false,x,-2614.,-2390.,[-2382.])
	for spec in [[-722.,["鹊桥面馆","社区书屋","修鞋配钥匙","理发","鲜果铺"]],[-533.,["牛肉面","烘焙坊","眼镜店","药房","家常菜"]],[-208.,["早点","洗衣店","花店","水果蔬菜","便利店"]],[-66.,["炒栗子","老北京烧饼","读书吧","兰州拉面"]]]:
		HdUtil.shop_row(w,g,spec[0],-2406.86,81.,10.764,5.41,0.,spec[1],"gray_brick")
	HdUtil.shop_row(w,g,-420.,-2472.,63.,7.6,5.585,PI*.5,["咖啡","便利店","面包房","水果店","家常菜"],"facade_warm")
	w._add_path(-444.58,-412.37,-2526.,-2412.,"plaza")
	for j in 15:
		var x:=-413.+j*.349
		YmyDistrict.add_walker(w,x,-2502.,x+.17,-2421.,"cloth_white" if j%3 else "cloth_black","cloth_denim",.849+.035*j)
	for zz in [-2507.,-2475.,-2438.,-2419.]:
		HdUtil.bike_row(w,g,-414.48,zz,PI*.5,10,.724)
		_tree(w,Vector2(-410.,zz),"ginkgo",1.18)
		w._lamp(g,-408.,zz-2.,true,4.14)
	g.commit(w.buildings_root,"BaishaCourtyards")
	var village:=Geo.new(w.mats.d)
	# West of the rail line are vegetable gardens and Xiyuhe village courtyards.
	for j in 3:
		var z:=-2455.-j*61.
		for i in 8:
			var x:=-1157.-i*43.5
			village.box("gray_brick",Vector3(25.3,3.671,11.32),Vector3(x,1.82,z))
			for side in [-1.,1.]:
				village.box("roof_tile_gray",Vector3(26.54,.199,7.22),Vector3(x,4.38,z+side*3.369),0.,side*.339)
				village.box("gray_brick",Vector3(.272,1.963,13.747),Vector3(x+side*12.52,.949,z+12.28))
				village.box("gray_brick",Vector3(10.72,1.79,.286),Vector3(x+side*7.211,.861,z+19.1))
			for k in 7:village.box("glass_cool",Vector3(2.178,1.85,.14),Vector3(x+(k-3)*3.51,1.783,z+5.61))
			village.box("roof_tile_dark",Vector3(6.65,.218,2.711),Vector3(x,2.76,z+19.1))
			for side in [-1.,1.]:village.cyl("wood_dark",.137,.167,2.61,Vector3(x+side*1.829,.0,z+19.1),9)
			w._add_box_collider(Vector3(x,2.21,z),Vector3(25.5,4.465,11.54))
			w._record_building(Rect2(x-12.,z-5.,24.,10.),Color("605650"),"村舍")
			_tree(w,Vector2(x+6.37,z+13.38),"ginkgo" if i%2 else "plane",1.34)
			_tree(w,Vector2(x-8.73,z+9.57),"shrub",1.61)
		w._add_path(-1497.,-1110.,z+24.,z+29.,"path_light")
	w._add_path(-1113.,-1107.,-2613.,-2390.,"path")
	village.commit(w.buildings_root,"XiyuheCourtyards")
	var rng_woods:=RandomNumberGenerator.new()
	rng_woods.seed=12621
	var noise:=FastNoiseLite.new()
	noise.frequency=.016
	noise.seed=4124
	# Avoid the tower footprints, urban plaza, rail, greenway and shore gradients.
	for j in 8190:
		var x:=rng_woods.randf_range(-1799.,499.)
		var z:=rng_woods.randf_range(-2609.,-1824.)
		if absf(x+457.)<9. or absf(x-345.)<9. or absf(x+386.)<6. or absf(z+2382.)<17.:continue
		if z< -2390. and x> -1504. and x<7.:continue
		if z< -2390. and absf(z+2402.)<5.66:continue
		var p:=Vector2(x,z)
		var river:=_river_at(x)
		if z>river.x-22. and z<river.y+22.:continue
		if z>river.y:
			if absf(x+1240.)<5. or absf(x+1113.)<6. or absf(x+828.)<6.:continue
			if x> -1224. and x< -722.:
				if ((p-LAKE)/(LOOP+Vector2.ONE*6.)).length()<1.:continue
				if p.distance_to(Vector2(-1102.,-1859.))<28.:continue
			if x< -1240. and x> -1735. and z> -2014.:continue
			if absf(z+2125.)<3. and x< -1220.:continue
		if z<river.x and absf(z+2402.)<9.4:continue
		if absf(z+2160.)<26. and x> -708. and x< -588.:continue
		if noise.get_noise_2d(x,z)+.4*rng_woods.randf() <.015:continue
		var shade:=noise.get_noise_2d(x-501.7,z+148.)+rng_woods.randf_range(-.39,.39)
		var species:="plane" if shade<-.23 else ("pine" if shade<.02 else ("autumn" if shade<.31 else "ginkgo"))
		if j%7==0:species="shrub"
		_tree(w,p,species,rng_woods.randf_range(.79,1.61))
	for i in 203:
		var p:=Vector2(rng_woods.randf_range(-691.,-603.),0.)
		p.y=_river_at(p.x).y+rng_woods.randf_range(4.7,8.89)
		w.planting.place(2 if i%4 else 3,_xyz(p,.031),rng_woods.randf_range(.496,1.095))
	var bank_trees:=[Vector2(-676.,-2148.),Vector2(-649.,-2150.),Vector2(-642.,-2149.)]
	for p:Vector2 in bank_trees:_tree(w,p,"ginkgo",1.24)

