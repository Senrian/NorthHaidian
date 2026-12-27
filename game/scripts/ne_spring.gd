extends Node3D
## 石泉峡. The valley's four-metre terrain grid continues below the river.
## The bridge, shale, water, voice positions and vegetation share that datum.
const O := Vector3(-1064.,110.,-10080.)
const LEVEL := -.298
const U := Vector3.UP
const Creek = preload("res://scripts/creek.gd")
const Herb = preload("res://scripts/habitat.gd")
const Falls = preload("res://scripts/west_falls.gd")
const Sheet = Falls.Surface
const SECTIONS := [
	Vector2(22.6,-2.1),Vector2(23.2,-.47),Vector2(23.77,.26),Vector2(24.18,.68),
	Vector2(24.6,1.5),Vector2(24.66,2.68),Vector2(24.6,2.96),Vector2(25.22,3.03),
	Vector2(26.5,3.09),Vector2(27.4,3.22),Vector2(27.9,3.51),Vector2(28.5,4.95),
	Vector2(28.3,5.84),Vector2(28.91,6.41),Vector2(29.05,7.23),Vector2(29.47,8.19),
	Vector2(29.41,9.91),Vector2(29.87,10.86),Vector2(29.6,12.1),Vector2(29.68,12.29),
	Vector2(30.34,12.37),Vector2(31.72,12.5),Vector2(33.77,12.94),Vector2(35.23,13.39),
	Vector2(36.63,16.6),Vector2(39.,17.5),Vector2(41.4,17.84),Vector2(44.,15.67),
	Vector2(46.5,14.2),Vector2(50.,11.26),Vector2(53.,6.42),Vector2(57.,-.91)]
const N := 161
var hub
# Reuse the west waterfall's scan library, geometry batches, mist, and
# ballistic streamline integrator. No old scenery or callbacks are installed.
var gorge := Falls.new()
var rng := RandomNumberGenerator.new()
var grain := FastNoiseLite.new()
var last_weather := -1
var eye := Vector3.INF
var tuned : Array[StandardMaterial3D] = []
var sounding := false
var foot := Vector3.INF
var phase := 0.
var rings := PackedVector4Array([Vector4.ZERO,Vector4.ZERO,Vector4.ZERO,Vector4.ZERO])
var ring_id := 0
var bells : Array[Node3D] = []
var wind := .0
var glow : Array[StandardMaterial3D] = []
var dusk := -1

func install(h)->void:
	hub=h
	name="ShiquanGorge"
	position=O
	rng.seed=772134
	grain.seed=48053
	grain.frequency=.342
	grain.fractal_octaves=4
	_bridge()
	h.action("ne_spring_listen",O+Vector3(3.52,1.,0.),4.34,"倚桥听泉",_watch)
	gorge.name="SpringRun"
	gorge.hub=h
	gorge.source=h.get_node("Creek")
	gorge.region=h.world.north
	gorge.rng.seed=55104
	add_child(gorge)
	gorge.set_process(false)
	gorge.add_child(gorge.solid)
	gorge._materials()
	gorge.pool.shader=preload("res://shaders/ne_spring_pool.gdshader")
	gorge.pool.set_shader_parameter("current_map",gorge.source.stream.get_shader_parameter("current_map"))
	gorge.pool.set_shader_parameter("slate",gorge.region.material.get_shader_parameter("rock"))
	gorge.pool.set_shader_parameter("rings",rings)
	gorge.cliff.shader=preload("res://shaders/ne_spring_shale.gdshader")
	gorge.cliff.set_shader_parameter("slate",gorge.region.material.get_shader_parameter("rock"))
	gorge.cliff.set_shader_parameter("slate_norm",gorge.source.gravel.get_shader_parameter("shingles_n"))
	gorge.cliff.set_shader_parameter("forest",gorge.source.gravel.get_shader_parameter("clover"))
	gorge.cliff.set_shader_parameter("current_map",gorge.source.stream.get_shader_parameter("current_map"))
	_ravine()
	_fall()
	_stream()
	_banks()
	_woods()
	gorge._instances()
	gorge.groups.clear()
	gorge.rocky.clear()
	gorge.wall=null
	gorge.curtains=null
	gorge.droplets=null
	_soundscape()
	_process(0.)

func _watch()->String:
	hub.sit(O+Vector3(3.68,1.56,-.2),O+Vector3(25.2,4.25,-.79))
	hub.player.camera.fov=51.
	return ""

func _terrain(x:float,z:float)->float:
	return hub.world.north.height(O.x+x,O.z+z)-O.y

func _ravine()->void:
	var s:=gorge.wall
	for i in SECTIONS.size():
		var section:Vector2=SECTIONS[i]
		for j in N:
			var z:=(j-80)*.589
			var seam:=grain.get_noise_2d(z,section.x*.81)
			var folds:=grain.get_noise_2d(z*.53,section.y*1.73)
			var face:=grain.get_noise_2d(z*3.3,section.x+section.y*2.94)
			var peak:=smoothstep(12.69,16.2,section.y)
			var side:=smoothstep(3.17,9.9,absf(z+.79))
			var slot:=maxf(side,peak)
			var toe:=smoothstep(-.28,2.,section.y)
			var bend:=1.-smoothstep(29.,47.,absf(z))
			var dx:=slot*(seam*2.88+folds*2.113+face*.82)-(side*4.7+4.63*seam*slot)*smoothstep(56.,35.,section.x)
			var dy:=toe*(slot*(seam*1.68+folds*1.83+face*.374)+side*section.y*(.23+.34*cos(z*.327)))
			var dz:=slot*(.24*face+.61*seam)
			s.add(Vector3(section.x+dx,lerpf(-1.96,section.y+dy,bend),z+dz))
		s.strip(0,i,N)
	s.smooth()
	gorge._show("TumbledLedge",s,gorge.cliff,472.,true,true)

# Each width profile follows the changing rate of fall. Work in a bed frame
# across the weir, then turn both positions and initial velocities downstream.
func _fall()->void:
	var lip:=Vector3(-1.12,12.43,-29.45)
	gorge._run(Vector3(-1.8,14.08,-36.1),lip,1.13,1.43,.262,2.46,-2.46,.09)
	gorge._chute(lip,1.28,Vector2(.63,2.63),9.36,.98,0.)
	gorge._chute(lip+Vector3(.43,-.035,-.05),.912,Vector2(.76,2.04),9.31,.855,.442)
	gorge._chute(lip+Vector3(-.97,-.01,.06),.32,Vector2(-.52,2.24),9.35,.89,.243)
	gorge._chute(lip+Vector3(1.04,-.06,.046),.39,Vector2(1.34,1.72),9.25,.798,.514)
	gorge._run(Vector3(-.43,3.33,-27.95),Vector3(-.68,3.19,-24.47),2.09,2.92,.018,1.74,1.37,.726)
	for row in [[-2.21,1.08,-.41,2.32],[-.49,.74,-.275,2.08],[1.32,.939,.63,1.86],[1.98,.316,.184,1.57]]:
		var pt:=Vector3(row[0],3.17,-24.48)
		gorge._chute(pt,row[1],Vector2(row[2],row[3]),3.61,.987,3.1+row[0]*.07)
		var q:=pt+Vector3(row[2]*.84,LEVEL-pt.y,row[3]*.84)
		gorge._spray(q,row[1],72,11)
	gorge._spray(Vector3(-.28,3.25,-25.97),1.58,155,22)
	var orient:=Basis(U,-PI*.5)
	for surface in [gorge.curtains,gorge.droplets]:
		for i in surface.points.size():
			surface.points[i]=orient*surface.points[i]
			surface.normals[i]=orient*surface.normals[i]
	gorge.curtains.smooth()
	gorge._show("TwinFalls",gorge.curtains,gorge.flow,240.,false)
	gorge._show("CoolSpray",gorge.droplets,gorge.mist,98.,false).extra_cull_margin=5.

func _stream()->void:
	var bed:=Sheet.new()
	var water:=Sheet.new()
	const WIDTH:=61
	for i in 153:
		var x:=-48.+i*.5
		for j in WIDTH:
			var z:=(j-30)*.5
			var tone:=grain.get_noise_2d(x*1.23,z*2.3)
			var height0:=_terrain(x,z)
			var edge:=maxf(smoothstep(12.,14.93,absf(z)),smoothstep(41.,48.,absf(x)))
			var delta:=.044+.066*tone+smoothstep(-.76,-.04,height0)*.06
			var y:=height0+lerpf(delta,-.15,edge)
			# Shallow fans of sand and cobbles collect inside each bend.
			y+=smoothstep(.51,.89,absf(tone))*.32
			var q:=Vector3(x,y,z)
			bed.add(q,Vector2(z/10.,y-LEVEL),Vector2(z*.52,-x*.41))
			water.add(Vector3(x,LEVEL,z),Vector2(LEVEL-y,tone),Vector2.ZERO,Color.WHITE,U)
		bed.strip(0,i,WIDTH)
		water.strip(0,i,WIDTH)
	bed.smooth()
	gorge._show("WornGravel",bed,gorge.sand,116.,false)
	gorge._show("TroutPool",water,gorge.pool,217.,false)

func _boulder(p:Vector3,w:float,rise:float,walk:=true,waterline:=LEVEL)->void:
	# The scan shader's tide plane is relative to the historic creek datum.
	gorge._rock(p,w,rise,rng.randi_range(0,5),rng.randf()*TAU,waterline+O.y-Falls.ORIGIN.y,walk)

func _banks()->void:
	for v in [[29.9,12.3,-2.69,1.68],[29.98,12.29,.77,2.03],[26.61,3.16,-3.4,2.23],
			[25.47,3.,2.21,2.03],[24.82,3.,.04,1.63],[22.23,-.59,.46,1.94],
			[23.17,-.16,-4.2,2.82],[23.42,-.41,3.53,3.79]]:
		_boulder(Vector3(v[0],v[1],v[2]),v[3],1.18,false,v[1]-.028)
	for i in 78:
		var sign0:=1. if i%2 else -1.
		var x:=rng.randf_range(-39.,23.)
		var z:=sign0*(rng.randf_range(5.32,8.18)+4.7*smoothstep(4.,17.,x))
		if absf(x)<5.35:continue
		var p:=Vector2(x,z)
		if gorge._clutter(p,.18):continue
		var width:=rng.randf_range(.78,2.96)
		if x>8. and x<21. and i%3==0:width*=1.37
		_boulder(Vector3(x,_terrain(x,z)+.04,z),width,rng.randf_range(.63,1.16))
		for j in 3:
			var q:=p+Vector2.from_angle(rng.randf()*TAU)*width*.58
			if absf(q.x)<4.38 or gorge._clutter(q,.019):continue
			_boulder(Vector3(q.x,_terrain(q.x,q.y)+.092,q.y),width*rng.randf_range(.113,.346),.79,false)
	for i in 42:
		var p:=Vector2(rng.randf_range(-35.,15.),rng.randf_range(-4.1,4.1))
		if absf(p.x)<4.4:continue
		var width:=rng.randf_range(.97,1.94)
		if p.x>0.:width*=.74
		_boulder(Vector3(p.x,-1.03,p.y),width,.91)
	for i in 93:
		var q:=Vector2(rng.randf_range(-40.,21.),rng.randf_range(-9.,9.))
		for j in 9:
			var p:=q+Vector2(rng.randfn(0.,.92),rng.randfn(0.,.614))
			if gorge._clutter(p,.047):continue
			var w:=rng.randf_range(.055,.402)
			var light:=Color(LEVEL+O.y-88.,0.,0.,rng.randf())
			gorge._place(Creek.CHIPS,Vector3(p.x,_terrain(p.x,p.y)+.09,p.y),U,w,
				rng.randf_range(.5,1.14),rng.randf()*TAU,light)
	for i in range(4,N-4):
		var root:Vector3=gorge.wall.points[N+i]
		if root.x<11. or absf(root.z)<4.22 or rng.randf()>.44:continue
		_boulder(Vector3(root.x-1.,_terrain(root.x-1.,root.z),root.z),rng.randf_range(1.42,4.61),rng.randf_range(.6,1.66))

func _woods()->void:
	gorge.first_tree=gorge.models.size()
	var library:Resource=hub.world.west.library
	var available:=library!=null
	for label0:String in ["pine","juniper","round","maple","autumn","plane"]:
		if not available or not library.has_meta(label0):
			available=false
			break
		var shapes:Array=library.get_meta(label0)
		# Only a handful of foreground specimens need the full branch mesh.
		for lod in 2:
			var model:Mesh=shapes[0][lod]
			gorge.models.append([model,null,model.get_aabb().size.y,Vector3.ZERO])
	if available:
		for j in range(7,N-7,7):
			var k:=j+rng.randi_range(-2,2)
			var pt:Vector3=gorge.wall.points[26*N+k]
			gorge._tree(gorge.first_tree+(3 if j%3 else 1),pt-U*.38,rng.randf_range(4.7,9.5),false)
		for i in 118:
			var z:=rng.randf_range(-54.,54.)
			var x:=rng.randf_range(-58.,55.)
			if absf(x)<7.1 or absf(z)<10. or (x>13. and absf(z)<44.):continue
			if x>0. and absf(z)<16.:continue
			if absf(x)<16. and absf(z)<18.:continue
			var id:int=[0,1,2,2,2,3,0,5][i%8]
			var d:=rng.randf_range(6.12,13.01)
			gorge._tree(gorge.first_tree+2*id+1,Vector3(x,_terrain(x,z),z),d,true)
		for row in [[-5.82,12.4,10.7,2],[7.49,13.2,8.7,3],[10.7,15.1,10.6,1],
				[-9.85,-9.61,11.52,0],[8.7,-11.4,12.4,2],[7.61,-16.18,7.6,4],[-14.1,9.28,8.91,3],
				[13.23,-14.6,11.81,0],[-18.41,-10.8,9.67,5],[-31.43,11.,10.79,1]]:
			var p:=Vector3(row[0],_terrain(row[0],row[1]),row[1])
			gorge._tree(gorge.first_tree+2*row[3],p,row[2])
	for i in 125:
		var j:=rng.randi_range(4,N-6)
		var k:int=[7,8,12,14,19,21,24][i%7]
		var p:Vector3=gorge.wall.points[k*N+j]
		if p.y<1. or absf(p.z)<3.36:continue
		if i%3==0:gorge._herb(Herb.BRUSH,p,rng.randf_range(1.61,3.7))
		else:gorge._herb(Herb.FERN,p,rng.randf_range(.9,2.1))
		if available and i%11==1:
			gorge._tree(gorge.first_tree+3,p-U*.23,rng.randf_range(2.62,4.87),false)
	for i in 348:
		var x:=rng.randf_range(-50.,17.)
		var z:=rng.randf_range(-43.,43.)
		if i<133:
			x=rng.randf_range(-36.,22.)
			z=(1. if i%2 else -1.)*(rng.randf_range(5.6,11.3)+4.13*smoothstep(4.,15.,x))
		if i>292:
			x=(1. if i%2 else -1.)*rng.randf_range(4.,6.27)
		var q:=Vector2(x,z)
		if absf(x)<4.38:continue
		for j in rng.randi_range(4,9):
			var p:=q+Vector2(rng.randfn(.0,1.14),rng.randfn(.0,.93))
			if gorge._clutter(p,.09) or absf(p.x)<3.89:continue
			var y:=_terrain(p.x,p.y)
			if y<LEVEL-.068:continue
			var spot:=Vector3(p.x,y+.021,p.y)
			if y<LEVEL+.24:
				gorge._herb(Creek.BENT,spot+U*.065,rng.randf_range(.46,1.31))
			elif j==0 and absf(p.x)>5.4:
				gorge._herb(Herb.BRUSH,spot,rng.randf_range(1.22,2.71))
			elif i%5==0:
				var kind:int=[Herb.GOLD,Herb.BLOSSOM,Herb.VIOLET][i%3]
				gorge._herb(kind,spot,rng.randf_range(.26,.59))
			elif j%4==1:gorge._herb(Herb.FERN,spot,rng.randf_range(.49,1.26))
			else:gorge._herb(Herb.TALL,spot,rng.randf_range(.58,1.18),rng.randf_range(.55,.91))

func _bridge()->void:
	var lib:Dictionary=hub.yard.mats.duplicate()
	for r in [["ashlar","brick","aaa596",.733],["slate","brickcap","b4ad9e",.98],
			["stone","paving","c6c1af",.526],["dark","brickcap","66685b",.742],
			["timber","worn","69432e",.842],["moss","paving","717054",.671]]:
		var mat:StandardMaterial3D=lib[r[1]].duplicate()
		mat.albedo_color=Color(r[2])
		mat.uv1_scale=Vector3.ONE*r[3]
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		lib[r[0]]=mat
		tuned.append(mat)
	var metal:=StandardMaterial3D.new()
	metal.albedo_color=Color("986835")
	metal.roughness=.47
	metal.metallic=.61
	lib["bronze"]=metal
	var paper:=StandardMaterial3D.new()
	paper.albedo_color=Color("e6be82")
	paper.emission_enabled=true
	paper.emission=Color("ffb657")
	glow.append(paper)
	lib["lantern"]=paper
	var g:=Geo.new(lib)
	var fine:=Geo.new(lib)
	# A gently weathered ashlar deck resting on three shallow spans.
	g.box("dark",Vector3(7.86,.154,24.),Vector3(0,-.104,0))
	for i in 32:
		var z:=-11.625+i*.75
		var cursor:=-3.94
		while cursor<3.939:
			var width:=rng.randf_range(1.13,2.176)
			if cursor+width>3.167:width=3.94-cursor
			var p:=Vector3(cursor+width*.5,.007+rng.randf_range(-.003,.003),z)
			g.box("stone" if i%6!=2 else "slate",Vector3(width-.007,.086,.744),p)
			cursor+=width
	hub.yard.body(self,Vector3(0,-.13,0),Vector3(7.88,.364,24.))
	for z:float in [-10.41,-3.47,3.47,10.41]:
		g.box("ashlar",Vector3(7.53,1.627,1.26),Vector3(0,-.987,z))
		for side:float in [-1.,1.]:
			var x:=side*3.82
			g.cyl("moss",.59,.714,1.43,Vector3(x,-1.743,z),12)
			g.cyl("dark",.635,.642,.087,Vector3(x,-.327,z),12)
	for side:float in [-1.,1.]:
		var x:=3.844*side
		hub.yard.body(self,Vector3(x,.469,0),Vector3(.23,1.13,23.91))
		g.box("slate",Vector3(.303,.18,24.05),Vector3(x,.118,0))
		for i in 13:
			var z:=(i-6)*1.969
			var y:=1.059 if i%3 else 1.12
			g.box("stone",Vector3(.264,y-.05,.264),Vector3(x,y*.5+.025,z))
			fine.box("dark",Vector3(.28,.038,.28),Vector3(x,y-.041,z))
			fine.box("stone",Vector3(.32,.054,.32),Vector3(x,y+.006,z))
			g.cyl("slate",.131,.088,.082,Vector3(x,y+.036,z),8)
			g.sphere("stone",.126,Vector3(x,y+.166,z),1.12,10,5)
			if i==12:continue
			var at:=Vector3(x,.53,z+.9845)
			g.box("slate",Vector3(.131,.54,1.773),at)
			g.box("stone",Vector3(.223,.124,1.816),at+U*.351)
			fine.cyl_between("stone",at+Vector3(0,.413,-.886),at+Vector3(0,.413,.886),.065,8)
			# Raised panels, round bosses and a carved band beneath the coping.
			fine.box("dark",Vector3(.147,.361,1.528),at)
			fine.box("stone",Vector3(.158,.296,1.47),at)
			for dz:float in [-.53,.0,.53]:
				fine.torus("slate",.098,.016,at+Vector3(-side*.079,0,dz),Basis(Vector3.BACK,PI*.5),12,5)
				fine.blob("slate",at+Vector3(-side*.076,0,dz),Vector3(.026,.049,.049),8,4)
		for end:float in [-1.,1.]:
			var lamp:=Vector3(x,.0,10.65*end)
			g.cyl("timber",.09,.152,2.9,lamp,12)
			g.cyl("bronze",.142,.162,.26,lamp+U*.95,12)
			g.cyl("dark",.32,.25,.11,lamp+U*2.1,8)
			g.cyl("lantern",.252,.246,.476,lamp+U*2.21,8)
			g.cyl("dark",.13,.413,.142,lamp+U*2.686,8)
			g.cyl("slate",.081,.366,.18,lamp+U*2.777,8)
			fine.sphere("bronze",.083,lamp+U*2.982,1.29,10,5)
			for j in 8:
				var p:=lamp+Vector3(cos(j*PI/4),0,sin(j*PI/4))*.237
				fine.cyl("timber",.023,.021,.477,p+U*2.21,6)
			if side<0.:_bell(lib,g,lamp)
	for sign0:float in [-1.,1.]:
		var p:=Vector3(4.86,0.,sign0*13.31)
		g.box("dark",Vector3(1.29,.256,.631),p+U*.11)
		g.box("slate",Vector3(1.014,1.863,.379),p+U*1.12)
		g.box("stone",Vector3(1.131,.119,.451),p+U*2.07)
		g.box("dark",Vector3(.694,1.501,.406),p+U*1.127)
		hub.yard.body(self,p+U*1.05,Vector3(1.21,2.12,.54))
		var sign_:Label3D=hub.world._label(self,"听\n泉\n桥",p+Vector3(0,1.128,.21*sign0),.307,Color("f2d299"),"serif_bold",0. if sign0>0. else PI)
		sign_.visibility_range_end=66.
	hub.yard.mesh(g,self,"ListeningBridge",264.)
	hub.yard.mesh(fine,self,"StoneCarvings",61.)

func _bell(lib:Dictionary,g:Geo,lamp:Vector3)->void:
	var bar:=lamp+Vector3(.0,2.012,.0)
	g.cyl_between("timber",bar-Vector3.RIGHT*.347,bar+Vector3.RIGHT*.514,.048,9)
	g.cyl_between("timber",bar-U*.427,bar+Vector3.RIGHT*.355,.037,8)
	var node:=Node3D.new()
	add_child(node)
	node.position=bar+Vector3.RIGHT*.448
	var work:=Geo.new(lib)
	work.cyl("char",.014,.014,.20,-U*.2,7)
	work.cyl("bronze",.062,.119,.136,-U*.306,12)
	work.cyl("bronze",.114,.155,.095,-U*.40,12)
	work.torus("bronze",.147,.015,-U*.392,Basis.IDENTITY,14,6)
	work.cyl("bronze",.012,.012,.156,-U*.491,7)
	work.sphere("bronze",.038,-U*.476,.87,9,6)
	for i in 12:
		var p:=Vector3(.016*cos(TAU*i/12.),-.503,.016*sin(TAU*i/12.))
		work.cyl_between("oxblood",p,p*2.61+U*.54,.007,5)
	hub.yard.mesh(work,node,"Bell",52.)
	bells.append(node)
	if lamp.z>0.:hub.action("ne_spring_bell",O+lamp+U*1.7,3.24,"轻摇桥铃",_ring)

func _ring()->String:
	phase=3.62
	hub.sound("bell",O+Vector3(-3.83,1.7,10.65))
	return ""

func _soundscape()->void:
	if gorge.source.sound.is_empty():return
	for row in [[25.4,3.12,-1.76,.72,-5.8,13.],
			[22.3,.28,1.86,1.063,-8.4,10.27],[-8.1,.11,-1.517,1.18,-14.2,5.11]]:
		var audio:=AudioStreamPlayer3D.new()
		audio.bus=&"Exterior"
		audio.stream=gorge.source.sound[0].stream
		audio.pitch_scale=row[3]
		audio.volume_db=row[4]
		audio.unit_size=row[5]
		audio.max_distance=75.
		audio.position=Vector3(row[0],row[1],row[2])
		add_child(audio)
		gorge.loops.append(audio)

func _steps(dt:float)->void:
	var p:Vector3=hub.player.global_position-O
	if absf(p.x)>44. or absf(p.z)>12. or p.y>LEVEL+.11 or hub.player.flying or hub.seated:
		foot=Vector3.INF
	elif p.distance_squared_to(foot)>.67:
		foot=p
		rings[ring_id]=Vector4(p.x,p.z,0.,1.)
		ring_id=(ring_id+1)%4
	var changed:=false
	for i in 4:
		var r:=rings[i]
		if r.w==0.:continue
		r.z+=dt
		if r.z>1.55:r.w=0.
		rings[i]=r
		changed=true
	if changed:gorge.pool.set_shader_parameter("rings",rings)

func _process(dt:float)->void:
	var cam:=get_viewport().get_camera_3d()
	var d:=cam.global_position.distance_squared_to(O) if cam else INF
	if visible!=(d<547.*547.):visible=not visible
	gorge._listen(d<97.*97.)
	if not visible:return
	if dusk!=hub.world.time_index:
		dusk=hub.world.time_index
		for mat in glow:mat.emission_energy_multiplier=2.89 if dusk>0 else .064
	if last_weather!=hub.world.weather:
		last_weather=hub.world.weather
		var wet:=1. if last_weather>=2 else 0.
		var fall:=1. if last_weather==1 else 0.
		for mat in tuned:
			mat.roughness=1.-.50*wet
			mat.metallic_specular=.27+.18*wet
		for mat:ShaderMaterial in [gorge.cliff,gorge.pool,gorge.flow]:mat.set_shader_parameter("rain",wet)
		gorge.cliff.set_shader_parameter("autumn",fall)
		for mat:ShaderMaterial in [gorge.sand,gorge.pebbles,gorge.scan]+gorge.greens:
			mat.set_shader_parameter("wet",wet)
			mat.set_shader_parameter("season",fall)
	if d>85.*85.:return
	if eye.distance_squared_to(cam.global_position)>.0144:
		eye=cam.global_position
		for mat in gorge.greens:mat.set_shader_parameter("eye",eye)
	wind+=dt
	phase=maxf(.0,phase-dt)
	for i in bells.size():
		bells[i].rotation.z=.058*sin(wind*2.257+.53*i)+.024*sin(wind*4.17)+(phase*.16*sin(phase*13.) if i==1 else .0)
	_steps(dt)
