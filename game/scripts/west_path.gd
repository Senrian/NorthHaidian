extends Node3D
const Sites=preload("res://scripts/west_sites.gd")
var h
var west
var y
var rng:=RandomNumberGenerator.new()
var paint:Dictionary

static func install(hub,land)->void:
 var a:=new()
 a.h=hub
 a.west=land
 a.y=hub.yard
 a.paint=hub.yard.mats.duplicate()
 a.name="RidgeWalks"
 land.add_child(a)
 a._create()

func _create()->void:
 rng.seed=51292
 var dark:StandardMaterial3D=paint.worn.duplicate()
 dark.albedo_color=Color("644333")
 paint["walnut"]=dark
 _birches()
 _pasture()
 _saddle()
 var stops:=PackedInt32Array()
 for j in 9:
  var p:Vector3=Sites.STOPS[j][2]
  stops.append(west.nearest_index(Vector2(p.x,p.z)))
 for i in range(60,west.road.size()-14,310):
  var j:=0
  while j<9 and stops[j]<i:j+=1
  if (j<9 and stops[j]-i<100) or (j>0 and i-stops[j-1]<100):continue
  var v:Vector2=west.road[i]
  var t:Vector2=(west.road[i+3]-west.road[i-3]).normalized()
  var q:=v+t.orthogonal()*4.52
  var a:String=Sites.STOPS[j][0] if j<9 else "北口"
  var b:String=Sites.STOPS[j-1][0] if j>0 else "东口"
  var to:int=stops[j] if j<9 else west.road.size()-1
  var back:int=stops[j-1] if j>0 else 0
  _sign(Vector3(q.x,west.height(q.x,q.y),q.y),atan2(-t.y,t.x),a+"  %d 米   →"%(to-i),"←   "+b+"  %d 米"%(i-back))
 _bench(Vector2(-4920.,-2195.15),.073,"垭口看山",Vector3(-4830.,28.,-2570.))
 _bench(Vector2(-6493.24,-853.31),3.06,"坐看风吹草甸",Vector3(-6546.,237.,-829.))
 if h.world.north:
  _ridge()

func _sign(at:Vector3,turn:float,line1:String,line2:String)->void:
 var spot:=Node3D.new()
 spot.position=at
 spot.rotation.y=turn
 add_child(spot)
 var g:=Geo.new(paint)
 g.cyl("plinth" if paint.has("plinth") else "paving",.152,.211,.48,Vector3(0,-.182,0),7)
 g.box("elm",Vector3(.134,2.13,.111),Vector3(0,1.02,0))
 g.box("char",Vector3(.195,.037,.181),Vector3(0,2.096,0))
 for j in 2:
  var yy:=1.838-.349*j
  g.box("walnut",Vector3(1.885,.291,.098),Vector3(0,yy,.093))
  g.box("honey",Vector3(1.825,.011,.013),Vector3(0,yy-.127,.14))
  for s in [-1,1]:g.sphere("char",.019,Vector3(s*.886,yy,.147),1.,6,3)
  var label:Label3D=h.world._label(spot,line1 if j==0 else line2,Vector3(0,yy,.147),.137,Color("ffebbc"),"sans_medium")
  label.visibility_range_end=42.
 g.commit(spot,"Milestone").visibility_range_end=119.
 y.body(spot,Vector3(0,1,0),Vector3(.143,2.1,.135))

func _bench(q:Vector2,turn:float,text:String,look:Vector3)->void:
 var v:=Vector3(q.x,west.height(q.x,q.y),q.y)
 y.model(self,"painted_wooden_bench",v,.88,turn,-1,88.)
 y.body(self,v+Vector3.UP*.30,Vector3(1.88,.60,.62),turn)
 var eye:=v+Vector3.UP*1.26
 h.action("bench"+str(int(q.x)),v+Vector3.UP*.89,2.7,text,func():h.sit(eye,look))
 for j in 8:
  var p:=q+Vector2((1 if j%2 else -1)*rng.randf_range(1.3,3.2),rng.randf_range(-1.,1.))
  y.model(self,"rock_moss_set_01",Vector3(p.x,west.height(p.x,p.y)-.035,p.y),rng.randf_range(.09,.39),rng.randf()*TAU,j,43.)

func _birches()->void:
 var variants:Array=west.library.get_meta("poplar")
 var skin:=ShaderMaterial.new()
 skin.shader=preload("res://shaders/west_birch.gdshader")
 skin.set_shader_parameter("grain",h.mats.d.bark.albedo_texture)
 var trees:=[]
 for v in variants:
  var mesh:ArrayMesh=v[0].duplicate()
  for j in mesh.get_surface_count():
   if mesh.surface_get_name(j)=="bark":mesh.surface_set_material(j,skin)
  trees.append(mesh)
 var center:int=west.nearest_index(Vector2(-4650,-1370))
 for j in range(-30,31):
  var i:=center+j*4
  var a:Vector2=west.road[i]
  var side:Vector2=(west.road[i+3]-west.road[i-3]).normalized().orthogonal()
  for direction in [-1.,1.]:
   var q:Vector2=a+direction*side*rng.randf_range(4.2,7.3)
   var p:=Vector3(q.x,west.height(q.x,q.y)-.137,q.y)
   var k:=rng.randf_range(.904,1.57)
   var tree:=MeshInstance3D.new()
   tree.mesh=trees[rng.randi_range(0,trees.size()-1)]
   tree.transform=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).rotated(Vector3.RIGHT,rng.randf_range(-.067,.072)).scaled(Vector3(k*.88,k,k*.88)),p)
   tree.visibility_range_end=106.
   add_child(tree)
   y.body(self,p+Vector3.UP*1.69,Vector3(.21,3.79,.21))

func _pasture()->void:
 var habitat=h.world.get_node("Habitat")
 var shapes:Array=habitat.forms
 var origin:=Vector2(-6490.,-860.)
 var blocks:={}
 for j in 226:
  var center:=origin+Vector2.from_angle(j*2.39996)*sqrt((j+1)/190.)*55.
  if j>=189:center=origin+Vector2(rng.randf_range(-15.,6.),rng.randf_range(4.3,19.))
  if west.trail(center)<4.:continue
  var type:int=[0,1,0,1,1,5,0,1,6][j%9]
  if j>=189:type=1 if j%4 else 5
  var count:=rng.randi_range(12,32)
  for k in count:
   var q:=center+Vector2.from_angle(k*2.39996)*sqrt((k+1.)/count)*rng.randf_range(1.33,4.8)
   if west.trail(q)<3.4:continue
   var id:=Vector3i(floori(q.x/23.),floori(q.y/23.),type)
   if not blocks.has(id):blocks[id]=[]
   var model:Array=shapes[type]
   var size:=rng.randf_range(.77,1.36)*(.45 if type in [5,6] else 1.)
   var scale:float=size/model[2]
   var b:=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale)
   var p:=Vector3(q.x,west.height(q.x,q.y)-.032,q.y)
   blocks[id].append(Transform3D(b,p-b*model[3]))
 for id:Vector3i in blocks:
  var model:Array=shapes[id.z]
  var data:Array=blocks[id]
  var mm:=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=model[0]
  mm.use_custom_data=true
  mm.instance_count=data.size()
  for i in data.size():
   mm.set_instance_transform(i,data[i])
   mm.set_instance_custom_data(i,Color(rng.randf_range(.79,1.07),rng.randf(),1.,1.))
  var mi:=MultiMeshInstance3D.new()
  mi.multimesh=mm
  mi.material_override=model[1]
  mi.visibility_range_end=56.
  mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(mi)

func _ridge()->void:
 var n=h.world.north
 var path:PackedVector2Array=n.ridge
 _trailhead(n)
 for i in [218,426,755,967,1137]:
  var dir:Vector2=(path[i+4]-path[i-4]).normalized()
  var q:=path[i]+dir.orthogonal()*2.32
  _sign(Vector3(q.x,n.height(q.x,q.y)-.033,q.y),atan2(-dir.y,dir.x),"鹰背岭  %d 米   →"%(1198-i),"←   登山口  %d 米"%i)
 _camp()
 _pine_fringe()

func _camp()->void:
 var base:=Vector3(-6270.,165.37,-7378.)
 var root:=Node3D.new()
 root.position=base
 add_child(root)
 var g:=Geo.new(paint)
 for i in 38:
  g.box("worn",Vector3(6.86,.085,.162),Vector3(0,-.0425,(i-18.5)*.166))
 for a in [-3.1,0.,3.1]:
  g.box("walnut",Vector3(.17,.21,6.22),Vector3(a,-.166,0))
  for b in [-2.86,-1.,1.,2.86]:
   g.cyl("elm",.109,.154,4.12,Vector3(a,-4.215,b),11)
 y.body(root,Vector3(0,-.093,.0),Vector3(6.86,.186,6.31))
 var camp:StandardMaterial3D=h.yard.kitchen.m.linen.duplicate()
 camp.albedo_color=Color("d6a267")
 camp.cull_mode=BaseMaterial3D.CULL_DISABLED
 paint["canvas"]=camp
 g.mats["canvas"]=camp
 for a in [-1.,1.]:
  var x:float=a*1.86+.39
  g.cyl("walnut",.045,.056,2.59,Vector3(x,0,0),12)
  for b in [-1.,1.]:
   var hook:=Vector3(x,1.76,b*2.123)
   g.cyl("walnut",.032,.045,1.8,Vector3(hook.x,0,hook.z),10)
   g.cyl_between("flax",hook,Vector3(x+a*.84,.0,b*2.939),.009)
   g.cyl_between("elm",Vector3(x,2.54,0),hook,.032)
 g.cyl_between("walnut",Vector3(-1.51,2.502,0),Vector3(2.32,2.502,0),.04)
 for j in 28:
  for i in 10:
   var pts:=[]
   for d in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
    var x:float=(j+d.x)/28.
    var z:float=(i+d.y)/5.-1.
    var rise:float=2.553-.77*absf(z)-.215*sin(x*PI)*(.6+absf(z)*.4)-.087*sin(absf(z)*PI)
    pts.append(Vector3(.39+(x-.5)*4.16,rise,z*2.17))
   g.quad("canvas",pts[0],pts[1],pts[2],pts[3])
   if i==9 or i==0:g.cyl_between("flax",pts[0] if i==0 else pts[2],pts[1] if i==0 else pts[3],.013,5)
 for j in range(1,7):
  var center:=Vector3(-3.43-j*.276,-.11*j,-.03)
  g.box("worn",Vector3(.28,.123,1.89),center)
  y.body(root,center,Vector3(.28,.123,1.89))
 g.commit(root,"CanvasShelter").visibility_range_end=210.
 y.model(root,"outdoor_table_chair_set_01",Vector3(.54,.0,.21),.97,-.19,-1,84.)
 y.body(root,Vector3(.54,.39,.21),Vector3(1.7,.78,1.32))
 y.model(root,"wooden_crate_02",Vector3(-.87,.0,1.51),.49,.36,-1,58.)
 y.model(root,"furniture/vintage_oil_lamp",Vector3(-.94,.49,1.53),.32,-.21,-1,52.)
 y.model(root,"wooden_bucket_02",Vector3(1.95,.0,-1.71),.38,.0,-1,55.)
 y.model(root,"folding_wooden_stool",Vector3(-.76,.0,-1.19),.49,-.52,-1,53.)
 h.action("west_canopy",base+Vector3(-.76,.65,-1.19),2.71,"在山腰歇脚",func():h.sit(base+Vector3(-.8,1.31,-1.17),base+Vector3(-4.5,.95,-4.5)))

func _pine_fringe()->void:
 var north=h.world.north
 for k in [12,600]:
  var center:Vector2=north.ridge[k]
  for j in 88:
   var q:=center+Vector2.from_angle(j*2.399963)*sqrt((j+3.)/91.)*38.
   if (q-Vector2(-6270.,-7378.)).length()<6. or north.road_distance(q.x,q.y)<8.4 or north.ridge_distance(q)<4.7 or q.distance_to(Vector2(-6344.,-7938.81))<11.3:continue
   var level:float=north.height(q.x,q.y)
   var v:=Vector3(q.x,level-.15,q.y)
   if j%4==0:
    y.model(self,"shrub_03",v,rng.randf_range(.64,1.4),rng.randf()*TAU,-1,46.)
   elif j%3==1:
    y.model(self,"rock_moss_set_01",v,rng.randf_range(.36,.69),rng.randf()*TAU,j,37.)
   else:
    var models:Array=west.library.get_meta("pine" if j%3 else "round")
    var tree:=MeshInstance3D.new()
    tree.mesh=models[j%models.size()][0]
    tree.transform=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(1.16,2.09)),v)
    tree.visibility_range_end=180.
    add_child(tree)
 for r in [[-6273.,-7381.69],[-6268.,-7381.34],[-6270.4,-7382.2],[-6265.4,-7377.2]]:
  var v:=Vector3(r[0],north.height(r[0],r[1]),r[1])
  y.model(self,"dead_tree_trunk_02",v,.85,rng.randf()*TAU,-1,53.)
  y.model(self,"shrub_01",v+Vector3(1.6,-.16,-.75),1.54,.6,-1,48.)
 var veranda:=Vector3(-6270.,165.37,-7378.)
 y.model(self,"wooden_bucket_02",veranda+Vector3(-1.8,.0,-2.36),.44,-.47,-1,50.)
 y.model(self,"wooden_crate_02",veranda+Vector3(2.63,.0,1.62),.69,-.04,-1,50.)
 y.model(self,"furniture/portable_cassette_player",veranda+Vector3(2.67,.69,1.64),.235,-1.41,-1,40.)
 var rail:=Geo.new(paint)
 for j in [-1,1]:
  for x in [-3.25,-1.53,.0,1.5,3.25]:
   rail.cyl("elm",.055,.079,1.05,Vector3(x,0,3.*j),9)
  for y0 in [.37,.84]:rail.cyl_between("walnut",Vector3(-3.32,y0,3.*j),Vector3(3.32,y0,3.*j),.045,8)
 rail.commit(self,"CampRail").position=veranda

func _saddle()->void:
 var g:=Geo.new(paint)
 var root:=Node3D.new()
 root.position=Vector3(-4920.,60.,-2190.)
 add_child(root)
 for j in range(-8,9):
  var x:=1.583*j
  var z:=-8.76-.63*cos(x*.276)
  g.cyl("elm",.068,.107,1.17,Vector3(x,-.11,z),9)
  g.cyl("char",.078,.081,.062,Vector3(x,1.033,z),9)
  if j> -8:
   for ht in [.425,.898]:
    var last:=Vector3(x-1.583,ht,-8.76-.63*cos((x-1.583)*.276))
    var next:=Vector3(x,ht,z)
    g.cyl_between("worn",last,next,.046,9)
    var b:Node3D=y.body(root,(last+next)*.5,Vector3(1.62,.108,.093),-atan2(next.z-last.z,next.x-last.x))
 for j in 18:
  var side:=1. if j%2 else -1.
  var p:=Vector3(rng.randf_range(6.,11.8)*side,-.065,rng.randf_range(-7.4,-5.1))
  y.model(root,"rock_moss_set_01",p,rng.randf_range(.18,.67),rng.randf()*TAU,j,52.)
  if not j%3:y.model(root,"shrub_03",p,.93,.23,-1,56.)
 var post:=Vector3(4.31,.0,-6.25)
 for j in 3:g.box("paving",Vector3(1.41-j*.194,.193,.945-j*.155),post+Vector3.UP*(.075+.193*j))
 g.box("brickcap",Vector3(.824,1.66,.504),post+Vector3.UP*1.39)
 g.box("walnut",Vector3(.65,1.497,.042),post+Vector3(0,1.402,.26))
 g.box("paving",Vector3(1.012,.16,.673),post+Vector3.UP*2.267)
 for j in 3:
  var tag:Label3D=h.world._label(root,["望","北","垭"][j],post+Vector3(0,1.883-.47*j,.286),.311,Color("ffe1a6"))
  tag.visibility_range_end=43.
 y.body(root,post+Vector3.UP*1.12,Vector3(.94,2.35,.76))
 g.commit(root,"NorthPass").visibility_range_end=152.

func _trailhead(n)->void:
 # Small timber information board at eye level, with the actual trail profile.
 var root:=Node3D.new()
 root.name="Trailhead"
 var x:=-6346.74
 var z:=-7929.681
 root.position=Vector3(x,n.height(x,z)+.107,z)
 root.rotation.y=PI-.361
 add_child(root)
 var g:=Geo.new(paint)
 var c:=Color("f6deb1")
 for side:float in [-1.,1.]:
  var p:=Vector3(side*1.31,0.,.0)
  g.box("paving",Vector3(.426,.495,.452),p+Vector3.UP*.116)
  g.box("char",Vector3(.31,.198,.34),p+Vector3.UP*.382)
  g.box("elm",Vector3(.213,2.532,.222),p+Vector3.UP*1.564)
  g.box("walnut",Vector3(.261,.173,.917),p+Vector3.UP*2.582)
  g.cyl_between("walnut",p+Vector3(0,2.17,0),p+Vector3(-.461*side,2.581,0),.064,7)
  for j in [1.14,1.4,2.316]:
   g.sphere("char",.037,p+Vector3(0,j,.113),1.,9,5)
  g.box("char",Vector3(3.396,.093,.598),Vector3(0,2.831,.268*side),.0,side*.31)
  for k in range(-9,10):
   g.box("elm",Vector3(.038,.046,.61),Vector3(k*.184,2.879,.27*side),.0,side*.31)
 g.box("walnut",Vector3(2.48,1.545,.162),Vector3(0,1.618,.0))
 g.box("char",Vector3(2.227,1.327,.054),Vector3(0,1.609,.095))
 for pair in [["北 岭 步 道",2.021,.237],["京 张 路    /    松 针 营 地    /    鹰 背 岭",1.75,.082],["此处  116 m                        266 m",1.089,.075]]:
  var sign3d:Label3D=h.world._label(root,pair[0],Vector3(0,pair[1],.14),pair[2],c,"serif_bold")
  sign3d.visibility_range_end=46.
 var previous:Vector3
 for j in 85:
  var q:Vector2=n.ridge[roundi(float(n.ridge.size()-1)*j/84.)]
  var v:=Vector3(-.947+j*.02256,1.242+clampf((n.height(q.x,q.y)-115.)*.0022,.0,.356),.14)
  if j:g.cyl_between("honey",previous,v,.009,6)
  if j%42==0:g.sphere("honey",.026,v,1.,8,4)
  previous=v
 g.commit(root,"WoodenGuide",true).visibility_range_end=144.
 y.body(root,Vector3(.0,1.185,.0),Vector3(2.782,2.49,.364))
 var trough:=Geo.new(paint)
 trough.box("walnut",Vector3(2.746,.352,.511),Vector3(0.,.147,.289))
 trough.box("elm",Vector3(2.798,.084,.579),Vector3(0.,.331,.289))
 trough.box("char",Vector3(2.627,.035,.462),Vector3(0.,.376,.289))
 for i in range(-5,6):
  var origin:=Vector3(i*.232,.362,.295+.067*cos(i*3.612))
  y.model(root,"shrub_03" if i%2 else "shrub_01",origin,.263+.063*cos(i*.813),i,-1,32.)
 trough.commit(root,"TrailPlanter",true).visibility_range_end=64.
 h.action("western_grade",root.to_global(Vector3(.0,1.817,.12)),2.85,"看北岭步道示意图",func():h.note("北岭步道 · 约 1.2 公里","从路旁的木牌出发，沿小径穿过松林。半程处留意路旁的木台和帆布篷。\n\n继续往山上走，看到风向袋就到鹰背岭了。从折返的木阶登台，台边有一架望远镜。\n\n回到路上，按回车前行，按 Shift + 回车返回。"))
