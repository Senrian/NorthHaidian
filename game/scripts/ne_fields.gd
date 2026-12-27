extends Node3D
## A sloping dry valley. The western bank rises in cultivable benches,
## with a stone runnel and tiny crossings between the footpath and grain.
const O:=Vector3(-1032,91,-9420)
const U:=Vector3.UP
const P:=preload("res://scripts/habitat_panicles.gd")
const ROWS:=12
const APPLE:="ne_field_apple"
const SEAT:=Vector3(-4.85,.01,16.3)
const FRUIT:=Vector3(4.84,1.28,-7.6)
var hub
var yard
var m:Dictionary
var rng:=RandomNumberGenerator.new()
var surface:=PackedVector3Array()
var grove:Dictionary={}
var grain:Mesh
var straw:Mesh
var fruit:Node3D
var tick:=0.
var cold:=false
var _wet:=-1

func install(h)->void:
	hub=h
	yard=h.yard
	name="HuaiFields"
	position=O
	rng.seed=313780
	_materials()
	_fields()
	_watercourse()
	_trees()
	_shelter()
	_sundries()
	_sward()
	_harvest()
	h.action(APPLE,O+FRUIT,2.65,"在果棚取一颗山苹果",_take)
	h.action("ne_field_rest",O+SEAT,2.5,"坐在田头看风吹谷穗",_rest)
	print("[Fields] grain terraces ",ROWS," and an orchard")

func _materials()->void:
	m=yard.mats.duplicate()
	for r in [["soil","brown_mud_leaves_01","c7b582",.39],["sedge","grass_path_3","afb66d",.36],["grit","gravel_floor_02","aaa48e",.74],["spent","grass_path_3","dfbd62",.27],["yellow","grass_path_3","e6d774",.29]]:
		var ground:=StandardMaterial3D.new()
		ground.albedo_texture=load("res://assets/yard/"+r[1]+"_Diffuse.jpg")
		ground.normal_enabled=true
		ground.normal_texture=load("res://assets/yard/"+r[1]+"_nor_gl.jpg")
		ground.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		ground.normal_scale=.76
		ground.uv1_triplanar=true
		ground.uv1_scale=Vector3.ONE*r[3]
		ground.albedo_color=Color(r[2])
		ground.roughness=.86
		m[r[0]]=ground
	var cloth:StandardMaterial3D=m.worn.duplicate()
	cloth.albedo_texture=load("res://assets/farm_quatrefoil_jacquard_fabric_Diffuse.jpg")
	cloth.normal_enabled=false
	cloth.roughness_texture=null
	cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
	cloth.albedo_color=Color("ebd5ae")
	m.canvas=cloth
	var water:=ShaderMaterial.new()
	water.shader=preload("res://scripts/ne_fields_rill.gdshader")
	m.rill=water

func _ground(x:float,z:float,offset:=0.)->Vector3:
	return Vector3(x,-.04*z+offset,z)

func _rest()->String:
	hub.sit(O+Vector3(-4.85,.594,16.3),O+Vector3(-24.,1.34,-11.))
	hub.player.camera.fov=57.
	return ""

func _take()->String:
	var account=hub.market.account
	var result:String=account.collect(APPLE,2,hub.market.now())
	if account.last_ok:
		fruit.hide()
		cold=true
		hub.sound("paper",O+FRUIT)
		hub.label(APPLE,"看看果棚里的收成")
		hub.market.sync()
	return result

func _process(dt:float)->void:
	tick-=dt
	if tick>0.:return
	tick=.47
	if hub.player.position.distance_squared_to(O)>280.*280.:return
	var weather:int=hub.world.weather
	if weather!=_wet:
		_wet=weather
		m.rill.set_shader_parameter("rain",1. if weather>=2 else 0.)
		for k in ["soil","sedge","grit","spent","yellow"]:m[k].roughness=.52 if weather>=2 else .86
	var waiting:bool=hub.market.account.left(APPLE,hub.market.now())>0
	if waiting!=cold:
		cold=waiting
		fruit.visible=not cold
		hub.label(APPLE,"看看果棚里的收成" if cold else "在果棚取一颗山苹果")

func _many(parent:Node3D,mesh:Mesh,poses:Array,id:String,near:float,far:float,cast:=false)->void:
	if poses.is_empty():return
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=poses.size()
	for i in poses.size():mm.set_instance_transform(i,poses[i])
	var node:=MultiMeshInstance3D.new()
	node.multimesh=mm
	node.name=id
	node.visibility_range_begin=near
	node.visibility_range_end=far
	node.visibility_range_begin_margin=1.1 if near>0. else .0
	node.visibility_range_end_margin=1.1
	node.extra_cull_margin=.4
	node.lod_bias=.79
	if not cast:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

# Same edge function for render, collision, grain and the little stony risers.
func _edge(j:int,x:float)->float:
	return -66.+11.*j+1.86*sin(.098*x+.52*j)+1.41*cos(.06*x-.82*j)+.81*sin(.161*x+.83*j)

func _cross(j:int,x:float)->Array[Vector3]:
	var u:=_edge(j,x)
	var v:=_edge(j+1,x)
	var high:=-.04*u+.069
	var low:=-.04*v+.069
	return [Vector3(x,high,u),Vector3(x,high-.035,v-1.86),Vector3(x,high+.021,v-1.46),Vector3(x,high+.007,v-.85),Vector3(x,low,v)]

func _strip(g:Geo,a:Array[Vector3],b:Array[Vector3],soil:String)->void:
	# a is the western edge, b the eastern edge.
	for k in 4:
		var key:String=[soil,"sedge","sedge","grit"][k]
		g.quad(key,a[k],b[k],b[k+1],a[k+1])
		surface.append_array(PackedVector3Array([a[k],b[k],b[k+1],a[k],b[k+1],a[k+1]]))

func _fields()->void:
	var material:ShaderMaterial
	var habitat=hub.world.get_node_or_null("Habitat")
	if habitat:material=habitat._panicle_material(P.RICE)
	else:
		material=ShaderMaterial.new()
		material.shader=preload("res://shaders/habitat_panicles.gdshader")
	grain=P.new().build(P.RICE,material)
	# A light, drooping head mesh replaces the split panicles on distant terraces.
	straw=_far_grain()
	var g:=Geo.new(m)
	var t:=Geo.new(m)
	for row in ROWS:
		var tint:String=["spent","sedge","yellow","spent","yellow","spent","sedge","spent","yellow","spent","yellow","spent"][row]
		var start:=-72.+rng.randf_range(-1.81,1.81)
		var section:=_cross(row,start)
		var foot:=section.duplicate()
		for q in foot.size():foot[q]=_ground(start-1.68,foot[q].z,.006)
		_strip(g,foot,section,"sedge")
		for idx in 40:
			var nx:=lerpf(start,-8.44,(idx+1)*.025)
			var nxt:=_cross(row,nx)
			_strip(g,section,nxt,tint)
			if row in [3,5,7,9] and idx%2==0:
				var p:Vector3=section[3].lerp(section[4],.68)
				t.blob("grit",p,Vector3(.46,.179,.222)*rng.randf_range(.73,1.39),6,3)
			section=nxt
		var toe:=section.duplicate()
		for q in toe.size():toe[q]=_ground(-6.47,toe[q].z,.014)
		_strip(g,section,toe,"sedge")
		if row==0 or row==ROWS-1:
			# Close the outer edges over the stony runoff strip.
			for idx in 40:
				var a:=lerpf(start,-8.44,idx*.025)
				var b:=lerpf(start,-8.44,(idx+1)*.025)
				var edge:=0 if row==0 else ROWS
				var left:=_ground(a,_edge(edge,a),.069)
				var right:=_ground(b,_edge(edge,b),.069)
				if row==0:g.quad("grit",right,left,left-U*.19,right-U*.19)
				else:g.quad("grit",left,right,right-U*.19,left-U*.19)
		for tile in 4:_sow(row,tile,start)
	yard.mesh(g,self,"RaisedBeds",415.).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	yard.mesh(t,self,"StonyBanks",82.)
	var soil:=StaticBody3D.new()
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(surface)
	surface.clear()
	var hit:=CollisionShape3D.new()
	hit.shape=shape
	soil.add_child(hit)
	add_child(soil)

func _sow(j:int,tile:int,start:float)->void:
	var poses:=[]
	var low:=lerpf(start,-8.44,tile*.25)
	var high:=lerpf(start,-8.44,(tile+1)*.25)
	var height:=.9+.212*sin(j*4.28)
	for k in 14:
		var x:=lerpf(low,high,(k+.5)/14.)
		var z0:=_edge(j,x)
		var z1:=_edge(j+1,x)
		var count:=maxi(1,roundi((z1-z0-2.3)/1.03))
		for b in count:
			var z:=lerpf(z0+.15,z1-2.16,(b+.5)/count)
			var y:=-.04*z0+.056-.03*(b+.5)/count
			var h:=height*rng.randf_range(.81,1.19)+.081*sin(.26*x+.17*z)
			var basis:=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(1.18,h,1.09))
			poses.append(Transform3D(basis,Vector3(x+rng.randf_range(-.091,.091),y,z)))
	var id:=str(j)+"_"+str(tile)
	_many(self,grain,poses,"Panicles"+id,0.,28.)
	_many(self,straw,poses,"Grain"+id,28.,171.)

func _far_grain()->ArrayMesh:
	var v:=SurfaceTool.new()
	v.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/grain.gdshader")
	v.set_material(mat)
	for j in 13:
		var p:=Vector3(rng.randf_range(-.49,.49),-.04,rng.randf_range(-.49,.49))
		var a:=j*2.39
		var side:=Vector3(sin(a),0,cos(a))
		var end:=p+U*rng.randf_range(.75,1.08)+side*.089
		var dim:=Color("665021").srgb_to_linear()
		for k in 2:
			var w:=side.rotated(U,PI*.5*k)*.123
			v.set_normal(U)
			v.set_color(dim*.51)
			v.add_vertex(p-w)
			v.add_vertex(p+w)
			v.set_color(Color("e7c266").srgb_to_linear())
			v.add_vertex(end)
	return v.commit()

# Follow the actual gradient of the lane. The irrigation flume is split
# into short stone lengths so no section floats above its downstream bank.
func _watercourse()->void:
	var g:=Geo.new(m)
	var slats:=Geo.new(m)
	for j in 69:
		var z:=-68.+2.*j
		for k in 2:
			var x:=-5.48+(.354 if k==0 else -.354)
			g.box("grit",Vector3(.14,.186,2.003),_ground(x,z,.032),0.,.03998)
			slats.box("dust",Vector3(.142,.012,.026),_ground(x,z+.992,.127))
		g.quad("rill",_ground(-5.804,z-1.001,.076),_ground(-5.16,z-1.001,.076),_ground(-5.16,z+1.001,.076),_ground(-5.804,z+1.001,.076))
		if j%4==0:
			var spot:=_ground(-6.16,z,.022)
			slats.blob("grit",spot,Vector3(.215,.175,.299),7,3)
	for j in [1,4,6,9,11]:
		var z:=_edge(j,-8.4)-1.18
		for i in 7:
			var c:=_ground(-6.61,z+(i-3)*.178,.225)
			g.box("worn",Vector3(4.19,.093,.168),c,0.,.04,-.095)
			for x in [-1.61,1.63]:
				slats.cyl("char",.011,.011,.005,c+Vector3(x,.046-x*.095,0),7)
		# A gentle wooden approach from the path to each higher terrace.
		var slab:StaticBody3D=yard.body(self,_ground(-6.61,z,.216),Vector3(4.19,.095,1.234))
		slab.rotation=Vector3(.04,0.,-.095)
	# Timber stool on the near bank facing the wheat. Keep both legs clear of water.
	var p:=_ground(-4.69,16.3)
	for j in [-1.,1.]:
		for k in [-1.,1.]:
			g.cyl("elm",.056,.07,.475,p+Vector3(k*.174,-.036,j*.838),9)
		g.box("worn",Vector3(.545,.071,.09),p+Vector3(0,.382,j*.84))
	for j in 3:g.box("worn",Vector3(.153,.062,2.09),p+Vector3(.165*(j-1),.449,0))
	g.cyl_between("elm",p+Vector3(0,.18,-.893),p+Vector3(0,.18,.893),.035,7)
	yard.body(self,p+U*.24,Vector3(.49,.48,2.046))
	yard.mesh(g,self,"StoneRill",185.)
	yard.mesh(slats,self,"StoneJoints",38.)
	yard.model(self,"wooden_bucket_02",_ground(-4.77,14.55),.441,-.87,-1,50.)
	yard.model(self,"garden_gloves_01",p+Vector3(0,.482,.67),.08,-.957,-1,19.)

var apples:Array[Transform3D]=[]
var fruit_nodes:={}
func _tree(kind:String,x:float,z:float,scale_:float)->void:
	var version:=rng.randi_range(0,2)
	var k:=kind+str(version)
	var src:Resource=hub.world.west.library if hub.world.west else load("res://assets/crown/boughs.res")
	if not src.has_meta(kind):return
	if not grove.has(k):grove[k]=[src.get_meta(kind)[version],[]]
	var p:=_ground(x,z,-.077)
	var xf:=Transform3D(Basis(U,rng.randf()*TAU).scaled(Vector3(scale_,scale_*rng.randf_range(.88,1.18),scale_)),p)
	grove[k][1].append(xf)
	if kind=="round" and x>0.:
		# Use positions sampled on this exact canopy mesh. Fruit scales do
		# not follow the tree scale; this avoids melon-sized apples.
		if not fruit_nodes.has(k):
			var mesh:Mesh=grove[k][0][0]
			var locations:=PackedVector3Array()
			for idx in mesh.get_surface_count():
				if mesh is ArrayMesh and mesh.surface_get_name(idx)=="bark":continue
				var leaves:PackedVector3Array=mesh.surface_get_arrays(idx)[Mesh.ARRAY_VERTEX]
				for b in range(0,leaves.size(),maxi(1,leaves.size()/620)):
					var at:=leaves[b]
					if at.y>1.65 and at.y<5.2:locations.append(at)
			fruit_nodes[k]=locations
		var tips:PackedVector3Array=fruit_nodes[k]
		if tips.size()>0 and x<46.:
			for n in rng.randi_range(12,23):
				var q:Vector3=tips[rng.randi_range(0,tips.size()-1)]
				var c:=xf*q
				var r:=rng.randf_range(.79,1.16)
				apples.append(Transform3D(Basis(U,rng.randf()*TAU).scaled(Vector3.ONE*r),c))
	if x>0. and x<31. and absf(z)<46. and kind!="shrub":
		yard.body(self,p+U*.93,Vector3(.23,1.91,.23))

func _trees()->void:
	# Looser clusters at the heads of the fields. Keep the western sightline.
	for side in [-1.,1.]:
		for k in 33:
			var x:=float(side)*rng.randf_range(75.5,81.)
			var z:=-72.+k*4.48+rng.randf_range(-1.34,1.36)
			_tree("pine" if k%3==0 else "poplar",x,z,rng.randf_range(.9,1.52))
			if rng.randf()<.64:_tree("shrub",x+rng.randf_range(-.72,.72),z+1.5,rng.randf_range(.56,1.31))
		for k in 25:
			var x:=rng.randf_range(-76.,76.)
			if absf(x)<9.:continue
			_tree("round" if k%4 else "maple",x,float(side)*rng.randf_range(70.,74.),rng.randf_range(.73,1.23))
	# Pollination strips of flowering trees punctuate the fruit rows.
	for row in 10:
		for col in 17:
			var x:=9.46+6.73*row+.978*sin(.76*col)+rng.randf_range(-1.14,1.14)
			var z:=-61.+7.65*col+2.11*(row%2)+rng.randf_range(-1.45,1.45)
			if (x<15. and z> -16. and z<4.) or (row in [4,5] and col in [9,10,11]):continue
			if rng.randf()<.112:continue
			_tree("blossom" if (row+col)%4==1 else "round",x,z,rng.randf_range(.49,.779))
	for p in [[-5.,19.4,1.188],[-4.88,-16.7,1.16],[-4.46,54.3,.91],[9.,.92,.86],[10.3,-15.34,.89],[5.9,-41.,.74]]:
		_tree("round",p[0],p[1],p[2])
	for j in 97:
		var z:=rng.randf_range(-69.,69.)
		if z> -15. and z<5.:continue
		_tree("shrub",rng.randf_range(5.34,7.91),z,rng.randf_range(.28,.64))
	for key in grove:
		var entry:Array=grove[key]
		var close:=37. if key.begins_with("shrub") else 68.
		var far:=116. if key.begins_with("shrub") else 418.
		_many(self,entry[0][0],entry[1],"Bloom"+key,0.,close,true)
		_many(self,entry[0][1],entry[1],"Orchard"+key,close,far)
	grove.clear()
	fruit_nodes.clear()
	var a:=Geo.new(m)
	a.blob("oxblood",Vector3(0,-.089,0),Vector3(.058,.052,.056),8,4)
	a.cyl_between("elm",Vector3(.007,-.054,0),Vector3.ZERO,.004,5)
	a.tri("olive",Vector3(.0,-.04,0.),Vector3(.04,-.03,.03),Vector3(.10,-.024,.028))
	var mesh:=a.to_mesh()
	for band in 4:
		var group:=[]
		for xf:Transform3D in apples:
			if xf.origin.z>=-80+40*band and xf.origin.z< -40+40*band:group.append(xf)
		_many(self,mesh,group,"Fruit"+str(band),0.,54.)
	apples.clear()

func _awning(x:float,z:float)->Vector3:
	var sag:=.131*sin(PI*(x-4.15)/4.56)+.043*sin(PI*(z+10.21)/5.22)
	var fold:=.016*sin(z*17.1+x*.52)+.013*sin(z*5.8-x*1.92)
	return Vector3(x,3.34-(x-4.15)*.147-sag+fold,z)

func _shelter()->void:
	# Timber drying shelter. The canvas drapes between spars rather than
	# hovering over the crossbeams. The beam ends carry paired jute lashings.
	var g:=Geo.new(m)
	var small:=Geo.new(m)
	var rope:=Geo.new(m)
	for x:float in [4.32,8.52]:
		for z:float in [-10.02,-5.18]:
			var foot:=_ground(x,z)
			var rise:=_awning(x,z).y-foot.y-.117
			g.cyl("grit",.151,.195,.194,foot-U*.034,9)
			g.cyl("elm",.076,.089,rise-.094,foot+U*.136,10)
			var pos:=foot+U*(rise-.688)
			for d in [Vector3(.51 if x<6. else -.51,.51,0),Vector3(0,.54,.54 if z< -7. else -.54)]:
				g.cyl_between("elm",pos,pos+d,.052,8)
			for k in 6:rope.torus("flax",.083,.008,foot+U*(rise-.305+.014*k),Basis.IDENTITY,13,5)
			yard.body(self,foot+U*1.18,Vector3(.15,2.36,.15))
		g.cyl_between("elm",_awning(x,-10.35)-U*.122,_awning(x,-4.85)-U*.122,.064,9)
	for j in 7:
		var z:=-10.04+.809*j
		g.cyl_between("worn",_awning(4.06,z)-U*.088,_awning(8.79,z)-U*.088,.041,7)
	for j in 50:
		var z:=-10.21+5.22*j/50.
		var end:=z+5.22/50.
		for i in 10:
			var x:=4.15+i*.456
			g.quad("canvas",_awning(x,z),_awning(x+.456,z),_awning(x+.456,end),_awning(x,end))
		var a:=_awning(4.15,z)
		var b:=_awning(4.15,end)
		var key:="canvas" if j%10 not in [0,1] else "oxblood"
		g.quad(key,a,b,b+Vector3(-.06,-.317+.017*cos(end*8.),0),a+Vector3(-.06,-.317+.017*cos(z*8.),0))
	# A handwritten sign hangs below the eaves. Its face points down the lane.
	var sign_pos:=Vector3(4.14,2.63,-7.6)
	for z in [-.71,.71]:g.cyl_between("char",sign_pos+Vector3(0,.16,z),sign_pos+Vector3(.16,.616,z),.009,6)
	g.box("worn",Vector3(.072,.447,2.281),sign_pos)
	for y in [-.179,.179]:small.box("flax",Vector3(.008,.012,2.18),sign_pos+Vector3(-.036,y,0))
	var lab:Label3D=hub.world._label(self,"槐 溪 果 棚",sign_pos-Vector3.RIGHT*.042,.247,Color("fff2cf"),"serif_bold",-PI*.5)
	lab.visibility_range_end=55.
	# Workbench slats, wedges, a low-sided tray, picking baskets and a balance.
	var c:=Vector3(4.938,1.095,-7.6)
	for sign_:float in [-1.,1.]:
		for k:float in [-1.,1.]:
			var p:=c+Vector3(.286*sign_,0,1.406*k)
			var low:=-.04*p.z-.019
			g.box("worn",Vector3(.105,p.y-low,.098),Vector3(p.x,(p.y+low)*.5,p.z))
			g.box("worn",Vector3(.069,.07,3.18),c+Vector3(.286*sign_,-.107 if k<0. else -.567,0))
		for k in 2:
			g.box("worn",Vector3(.83,.084,.08),c+Vector3(0,-.09-.409*k,sign_*1.407))
	for k in 5:g.box("worn",Vector3(.159,.059,3.344),c+Vector3((k-2)*.166,0,0))
	yard.body(self,c-U*.381,Vector3(.84,.817,3.35))
	var tray:=Vector3(4.874,1.126,-7.6)
	small.box("worn",Vector3(.555,.027,.647),tray+U*.013)
	for sign_:float in [-1.,1.]:
		small.box("elm",Vector3(.017,.123,.677),tray+Vector3(.284*sign_,.059,0))
		small.box("elm",Vector3(.551,.123,.015),tray+Vector3(0,.059,.326*sign_))
	fruit=Node3D.new()
	add_child(fruit)
	fruit.name="PickingTray"
	fruit.position=tray+U*.029
	preload("res://scripts/forage_models.gd").build(hub,fruit,2)
	for k in 6:
		var a:=TAU*k/6.
		var at:=tray+Vector3(.201*cos(a),.032,.246*sin(a))
		small.blob("oxblood",at+U*.056,Vector3(.055,.053,.055),10,6)
		small.cyl("elm",.003,.004,.021,at+U*.105,6)
	yard.model(self,"wok_props/wicker_basket_01",c+Vector3(.036,.03,1.121),.358,.21,-1,33.)
	yard.model(self,"wok_props/food_pears_asian_01",c+Vector3(-.061,.03,-.839),.155,.24,-1,28.)
	yard.model(self,"wooden_lantern_01",c+Vector3(.074,.03,-1.326),.39,.654,-1,31.)
	yard.lamp(self,c+Vector3(-.231,.327,-1.25),4.38,.98)
	yard.model(self,"wooden_crate_02",_ground(6.44,-9.44),.51,.14,-1,41.)
	yard.model(self,"folding_wooden_stool",_ground(6.71,-6.87),.477,1.65,-1,45.)
	yard.model(self,"watering_can_metal_01",_ground(8.16,-6.58),.374,.93,-1,38.)
	yard.model(self,"wooden_ladder_02",_ground(8.79,-9.19),2.29,PI*.5,-1,69.)
	yard.mesh(g,self,"FruitStand",238.)
	yard.mesh(small,self,"FruitBoxes",54.)
	yard.mesh(rope,self,"Twine",28.)
	hub.zone("ne_field_awning",AABB(O+Vector3(4.12,-.22,-10.26),Vector3(4.587,3.31,5.32)))

func _sundries()->void:
	var g:=Geo.new(m)
	for row in 2:
		var last:=Vector3.ZERO
		for i in 33:
			var z:=-69.+4.31*i
			if z> -13. and z<4.:continue
			if absf(z-29.)<1. or absf(z-41.)<1.:continue
			var x:=4.69+.233*sin(z*.16) if row==0 else 72.8+.539*sin(z*.28)
			var c:=_ground(x,z)
			var high:=rng.randf_range(.93,1.16)
			g.cyl("elm",.054,.076,high,c-U*.04,8)
			var tip:=c+U*(high-.143)
			if last!=Vector3.ZERO and last.distance_to(tip)<5.75:
				for y:float in [0.,.39]:
					var a:=last-U*y
					var b:=tip-U*y
					var bend:=a.lerp(b,.5)-U*.096
					g.cyl_between("umber",a,bend,.016,5)
					g.cyl_between("umber",bend,b,.016,5)
			last=tip
	# The pole trellis and tied supports are separate from trees to leave the rows open.
	for z0:float in [9.,32.,-36.]:
		for j in 6:
			var p:=_ground(11.9+j*3.,z0)
			for k:float in [-1.,1.]:
				g.cyl_between("elm",p+Vector3(0,-.04,k*.646),p+Vector3(0,1.82,-k*.1),.032,6)
			g.cyl("flax",.064,.064,.094,p+U*1.572,8)
		g.cyl_between("elm",_ground(11.68,z0,1.64),_ground(27.12,z0,1.64),.042,6)
	yard.mesh(g,self,"OrchardFence",139.)

func _sward()->void:
	# Reuse the existing shaded plant geometry. Transform each imported mesh
	# just once, then keep the thousands of exterior sprouts instanced.
	for row in [["grass_bermuda_01",1,810,.04,.122],["detail/grass_medium_02",1,610,.166,.37],["detail/flower_gazania",3,154,.135,.31]]:
		var template:Node3D=yard.model(self,row[0],Vector3.ZERO,1.,0.,row[1],36.)
		var pieces:=template.find_children("*","MeshInstance3D",true,false)
		if pieces.is_empty():
			template.free()
			continue
		var part:MeshInstance3D=pieces[0]
		var mesh:=part.mesh
		var base:=part.transform
		var parent:=part.get_parent()
		while parent!=self:
			if parent is Node3D:base=parent.transform*base
			parent=parent.get_parent()
		template.free()
		for side in 4:
			var grass:=[]
			for i in int(row[2]/4):
				var z:=-70.+35.*side+rng.randf()*35.
				var x:=rng.randf_range(3.989,6.17)
				if i%2==0:x=rng.randf_range(-4.953,-3.83)
				if i%3==0:x=rng.randf_range(7.,32.)
				if x>0. and z> -11. and z< -4. and x<9.:continue
				var s:=rng.randf_range(row[3],row[4])
				var orientation:=Basis(U,rng.randf()*TAU).scaled(Vector3.ONE*s)
				grass.append(Transform3D(orientation,_ground(x,z,-.013))*base)
			_many(self,mesh,grass,"Banks"+str(side),0.,37.)

# Bales of hand-cut seed heads rest on a tripod of spread culms. The
# twists of binding fibre and the swept grain tips are visible from the lane.
func _harvest()->void:
	var bundle:=Geo.new(m)
	for n in 39:
		var angle:=n*2.399
		var axis:=Vector3(cos(angle),0.,sin(angle))
		var depth:=sqrt(rng.randf())
		var root:=axis*.295*depth
		var knot:=axis*.087*depth+U*.496
		var crown:=axis*.243*depth+U*rng.randf_range(.851,1.028)
		var col:String=["flax","reed","umber","flax","reed"][n%5]
		bundle.cyl_between(col,root,knot,.015,5)
		bundle.cyl_between(col,knot,crown,.011,5)
		var bow:=crown+axis*.113+U*.08
		var tip:=crown+axis*.224-U*.052
		bundle.cyl_between("flax",crown,bow,.013,5)
		bundle.cyl_between("flax",bow,tip,.019,5)
	for j in 4:bundle.torus("umber",.105,.009,Vector3(0,.467+j*.017,0),Basis.IDENTITY,12,5)
	var model:=bundle.to_mesh()
	var tied:=[]
	for row in [[-6.23,9.63,3],[-6.14,23.07,2],[-6.2,-24.13,4],[-6.16,47.21,3],[9.6,-8.27,5]]:
		for j in int(row[2]):
			var p:=_ground(row[0]+.092*sin(j*1.7),row[1]+j*.656,-.034)
			var xf:=Basis(U,2.39*j)*Basis.from_scale(Vector3.ONE*rng.randf_range(.87,1.29))
			tied.append(Transform3D(xf,p))
	_many(self,model,tied,"CutGrain",.0,60.,true)
	# Two strings of dried red peppers are threaded on the back beam.
	var pepper:=Geo.new(m)
	for j in 2:
		var top:=Vector3(5.36+.316*j,2.962-.064*j,-9.998)
		pepper.cyl_between("flax",top,top-U*1.092,.006,6)
		for k in 17:
			var phase:=2.39*k+.9*j
			var side:=Vector3(cos(phase),0,sin(phase))
			var a:=top-U*(.143+.052*k)
			var b:=a+.071*side-U*.037
			var tip:=b+.057*side-U*rng.randf_range(.107,.163)
			pepper.cyl_between("olive",a,b,.006,5)
			pepper.cyl_between("oxblood",b,b.lerp(tip,.58),.024,7)
			pepper.cyl_between("oxblood",b.lerp(tip,.58),tip,.012,6)
	yard.mesh(pepper,self,"DriedChillies",39.)
