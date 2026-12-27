extends RefCounted
const FIRST:=113
const NAMES:=["西北旺 · 晴川汇","中关村 · 栖光里","山前商业街 · 杏溪里"]
const STARTS:=[Vector3(-984.,.208,-789.8),Vector3(363.8,.122,224.25),Vector3(-2060.,22.15,-1023.)]
const TARGET:=[Vector3(-984.,8.684,-819.),Vector3(381.65,6.34,231.),Vector3(-2060.,24.46,-1039.)]
const DESC:=[
 "从后厂村路广场穿过自动门，天光从弧形玻璃顶落进中庭。乘左侧扶梯上楼看西山影展，或到服务台帮忙送一件店内订单。",
 "在中关村地铁高架东边，顺着铜叶装置找到二层影廊。楼下能试一试相机，看展柜上的旧书，还能到柜台等一杯咖啡。",
 "沿山前步道进杏溪里，廊下有花店、果铺和陶器。到烘焙店买一张热饼，登上连廊，再从南侧小径回到西山道。"]
const EXTRA:=["商场 购物中心 永丰 百货 广场 影展 逛街 工作 送货 扶梯","商场 购物中心 摄影 相机 咖啡 书店 广场 逛街","商场 西山 山村 商业街 花店 书局 茶铺 购物 逛街"]
const TIPS:=["E 服务台接单　·　左侧上楼　·　右侧下楼","E 试镜、翻书、泡咖啡　·　步行上二楼","E 买热饼与茶水　·　I 查看背包与账本"]

static func install(h)->void:
 var shoppers=preload("res://scripts/city_people.gd").install(h)
 # All scheduled walks are installed before their door sensors and shop meshes.
 _gallery(shoppers)
 _market(shoppers)
 _arcade(shoppers)
 if h.world.north:
  preload("res://scripts/garden_walkers.gd").install(h,shoppers)
  shoppers.add_route(PackedVector3Array([Vector3(-1025.2,96.035,-9633),Vector3(-1025.2,96.035,-9726)]),5,.65)
  shoppers.add_route(PackedVector3Array([Vector3(-1070,96.03,-9681),Vector3(-978,96.03,-9681)]),5,.64)
  for item in [[-1044.,-9692.,1.],[-1006.,-9668.,-.36],[-1017.,-9686.5,2.12]]:
   shoppers.stationary(Vector3(item[0],96.03,item[1]),item[2],2,false)
  for side in [-1.,1.]:
   shoppers.add_route(PackedVector3Array([Vector3(-2473,108.09,-8912+side*1.84),Vector3(-2323,108.09,-8912+side*1.84)]),8,.88)
  for item in [[20.,8.,1.],[-11.,-9.,-.5],[42.,-6.,3.],[-29.,6.,.8]]:
   shoppers.stationary(Vector3(-2400+item[0],108.08,-8912+item[1]),item[2],1,false)
  shoppers.add_route(PackedVector3Array([Vector3(-3876.3,115.04,-10017),Vector3(-3876.3,115.04,-9779)]),7,.76)
 await h.main.load_stage(90,"中关村 · 栖光里")
 preload("res://scripts/city_gallery.gd").install(h)
 await h.main.load_stage(92,"山前商业街 · 杏溪里")
 preload("res://scripts/city_market.gd").install(h)
 await h.main.load_stage(95,"西北旺 · 晴川汇")
 preload("res://scripts/city_arcade.gd").install(h)
 _clear_steps(h)
 await h.main.load_stage(98,"西二旗与北清路")
 preload("res://scripts/city_frontage.gd").install(h)
 _interior_walls(h)

static func _gallery(c)->void:
 c.stationary(Vector3(393.1,.061,216.9),-PI*.5,2,true,Color("4a5961"))
 c.stationary(Vector3(396.06,.061,245.31),-PI*.5,1,true,Color("6c5944"))
 c.stationary(Vector3(405.79,.061,232.81),-PI*.5,4,true,Color("725046"))
 for z in [229.5,232.5]:
  c.add_route(PackedVector3Array([Vector3(367.,.062,z),Vector3(390.,.062,z)]),4,.69)
 c.add_route(PackedVector3Array([Vector3(386.44,.061,213.9),Vector3(386.44,.061,248.4)]),6,.67)
 c.add_route(PackedVector3Array([Vector3(403.84,4.861,220.72),Vector3(403.84,4.861,241.28)]),4,.73)

static func _market(c)->void:
 var origin:=Vector3(-2060.,22.072,-1040.)
 c.stationary(origin+Vector3(8.4,.003,-4.95),0.,3,true,Color("ad8767"))
 c.stationary(origin+Vector3(23.6,.003,-4.95),0.,0,true,Color("416c59"))
 for z in [6.38,7.94]:
  c.add_route(PackedVector3Array([origin+Vector3(-47,0,z),origin+Vector3(47,0,z)]),11,.65)
 for x in [-.85,.85]:
  c.add_route(PackedVector3Array([origin+Vector3(x,0,15.8),origin+Vector3(x,0,-11.8)]),4,.47)
 c.add_route(PackedVector3Array([origin+Vector3(-7.6,0,-12.69),origin+Vector3(7.6,0,-12.69)]),2,.52)
 c.add_route(PackedVector3Array([origin+Vector3(-15.897,0,5.174),origin+Vector3(-15.897,4.312,-5.174),origin+Vector3(-15.897,4.312,-8.797),origin+Vector3(15.897,4.312,-8.797),origin+Vector3(15.897,4.312,-5.174),origin+Vector3(15.897,0,5.174)]),8,.46)

static func arrive(h,i:int)->void:
 if i<0 or i>=STARTS.size():return
 h.reset()
 h.main.daylight.detach_route()
 h.main._mouse_free=false
 h.main._update_mouse()
 h.player.set_view(STARTS[i],TARGET[i])
 h.hud.skip_intro()
 h.hud.arrival(NAMES[i],TIPS[i])
 h._next=.0
 h._last_cue=""

static func around(p:Vector3)->int:
 if absf(p.x+984.)<85. and p.z< -786. and p.z> -875.:return 0
 if absf(p.x-395.)<32. and absf(p.z-231.)<24.:return 1
 if absf(p.x+2060.)<61. and absf(p.z+1040.)<22.:return 2
 return -1

static func _arcade(c)->void:
 var origin:=Vector3(-984.,.122,-819.)
 c.stationary(origin+Vector3(-.21,.002,-6.58),0.,3,true,Color("39575b"))
 for i in 4:
  var side:float=-1. if i<2 else 1.
  c.stationary(origin+Vector3(22.24*side,.0,-10.86-15.68*(i%2)),-PI*.5*side,[4,1,2,0][i],true,Color(["4d543e","575361","826547","7b4840"][i]))
 for side:float in [-1.,1.]:
  for level:float in [.0,6.2]:
   c.add_route(PackedVector3Array([origin+Vector3(side*13.633,level,-31.33),origin+Vector3(side*13.633,level,-4.12)]),5,.639)
  c.add_route(PackedVector3Array([origin+Vector3(side*4.,.0,29.),origin+Vector3(side*4.,.0,-7.35)]),5,.748)
  c.add_route(PackedVector3Array([origin+Vector3(side*6.783,.0,-30.771),origin+Vector3(side*6.783,.0,-4.954)]),4,.776)
 c.add_route(PackedVector3Array([origin+Vector3(-17.1,6.2,-32.97),origin+Vector3(17.1,6.2,-32.97)]),6,.813)
 c.add_route(PackedVector3Array([origin+Vector3(-65.273,0,28.51),origin+Vector3(66.3,0,28.51)]),16,.83)
 c.add_route(PackedVector3Array([origin+Vector3(-65.,0,8.27),origin+Vector3(67.,0,8.27)]),15,.816)
 c.add_route(PackedVector3Array([origin+Vector3(-9.88,6.2,-3.683),origin+Vector3(9.88,6.2,-3.683)]),3,.579)

static func _clear_steps(h)->void:
 # At the two metro exits both LODs of the baked street trees must move together.
 var habitat=h.world.get_node_or_null("Habitat")
 var count:=0
 for instance in h.world.trees_root.get_children():
  if not instance is MultiMeshInstance3D or not instance.multimesh or instance.visibility_range_end not in [133.,900.]:continue
  var batch:MultiMesh=instance.multimesh
  if batch.instance_count==0:continue
  var origin:=batch.get_instance_transform(0).origin
  if absf(origin.x-350.)>122. or absf(origin.z-150.)>149.:continue
  for i in batch.instance_count:
   var pose:=batch.get_instance_transform(i)
   var p:=Vector2(pose.origin.x,pose.origin.z)
   var shift:=0.
   if Rect2(330.87,99.72,4.4,29.3).has_point(p):shift=-5.21
   elif Rect2(360.75,173.16,4.51,29.36).has_point(p):shift=5.24
   if is_zero_approx(shift):continue
   pose.origin.x+=shift
   if habitat and instance.visibility_range_end==133.:habitat.move_stem(p,p+Vector2(shift,0.))
   batch.set_instance_transform(i,pose)
   count+=1
 print("[Street] transplanted at station ",count)

static func _solid(parent:Node3D,center:Vector3,span:Vector3)->void:
 var cover:=BoxOccluder3D.new()
 cover.size=span
 var blocker:=OccluderInstance3D.new()
 blocker.name="SolidWall"
 blocker.occluder=cover
 blocker.position=center
 parent.add_child(blocker)

static func _interior_walls(h)->void:
 # Only truly opaque construction is eligible. Leave every glazed opening, gallery
 # and stairwell unobstructed, including the reverse view from a free camera.
 if DisplayServer.get_name()=="headless" or "--no-blockers" in OS.get_cmdline_user_args():return
 var qc:Node3D=h.get_node("Qingchuan")
 var gallery:Node3D=h.get_node("CityGallery")
 var market=h.get_node("Xingxili")
 _solid(qc,Vector3(.0,10.5,-36.883),Vector3(50.7,20.9,.38))
 _solid(gallery,Vector3(0,7.21,-13.333),Vector3(42.72,14.274,.285))
 for side:float in [-1.,1.]:
  _solid(gallery,Vector3(21.276*side,7.209,0),Vector3(.244,14.263,26.71))
  _solid(qc,Vector3(side*54.1,9.879,-27.),Vector3(43.5,19.48,51.6))
  _solid(qc,Vector3(side*29.02,9.5,-27.2),Vector3(7.98,18.75,52.1))
  for z in [-10.86,-26.54]:
   _solid(qc,Vector3(side*24.78,6.32,z),Vector3(.14,12.49,15.53))
 for x:float in market.X:
  _solid(market,Vector3(x,2.025,market.BACK),Vector3(10.173,3.9,.137))
  _solid(market,Vector3(x,3.995,(market.BACK+market.FRONT)*.5),Vector3(10.173,.056,11.774))
 h.get_viewport().use_occlusion_culling=true
