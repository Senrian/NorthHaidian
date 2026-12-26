extends RefCounted
const NEW:=[
 ["gallery",Vector3(363.8,1.65,224.25),Vector3(381.65,6.34,231.),56.],
 ["gallery_inside",Vector3(383.45,1.718,231.57),Vector3(395.3,4.48,231.39),65.],
 ["gallery_loft",Vector3(403.1,6.536,235.31),Vector3(390.1,3.162,230.22),59.],
 ["market",Vector3(-2060,23.69,-1023),Vector3(-2060,25.21,-1035),55.],
 ["market_walk",Vector3(-2074,23.7,-1031.3),Vector3(-2051,24.5,-1037.5),58.],
 ["market_loft",Vector3(-2057.17,27.97,-1048.11),Vector3(-2049.35,27.62,-1044.3),54.],
 ["market_east",Vector3(-2044.19,23.72,-1028.63),Vector3(-2036.40,25.03,-1039.98),60.],
 ["market_bake",Vector3(-2051.6,23.67,-1042.23),Vector3(-2051.6,23.50,-1044.95),55.],
 ["market_tea",Vector3(-2036.4,23.69,-1041.17),Vector3(-2036.4,23.44,-1044.95),48.]
]
const STREET:=[
 ["street_gate",Vector3(-330.45,1.65,-950.8),Vector3(-323,2.16,-939.8),58.],
 ["street_station",Vector3(-329.2,1.65,-918.8),Vector3(-323.6,1.97,-914.9),56.],
 ["street_north",Vector3(-986,1.67,-1223.9),Vector3(-974.2,1.98,-1230.3),59.],
 ["street_campus",Vector3(-759.6,1.71,-1015.6),Vector3(-750,2.08,-1021.5),57.],
 ["street_flowers",Vector3(-327.10,1.60,-916.86),Vector3(-324.27,1.25,-913.24),54.],
 ["clear_steps",Vector3(329.54,1.59,97.45),Vector3(333.3,3.95,111.4),52.],
 ["clear_path",Vector3(367.19,1.59,204.11),Vector3(363.3,3.76,191.41),53.]
]
const MALL:=[
 ["arcade",Vector3(0.,1.698,29.2),Vector3(0.,8.684,0.),56.],
 ["arcade_door",Vector3(-6.36,1.61,6.16),Vector3(-.0,2.31,-4.8),62.],
 ["arcade_inside",Vector3(-4.,1.663,-1.7),Vector3(.0,5.06,-14.755),64.],
 ["arcade_desk",Vector3(-.43,1.617,-2.98),Vector3(-.14,1.37,-6.1),48.],
 ["arcade_gallery",Vector3(8.15,7.87,-28.353),Vector3(1.166,8.32,-36.41),59.],
 ["arcade_balcony",Vector3(-9.68,7.831,-24.96),Vector3(1.6,5.24,-11.18),64.],
 ["arcade_shop",Vector3(-8.,1.627,-13.646),Vector3(-15.6,2.41,-10.79),56.],
 ["arcade_vendor",Vector3(-18.7,1.588,-26.32),Vector3(-22.233,1.44,-26.54),49.],
 ["arcade_pool",Vector3(18.99,1.638,18.78),Vector3(10.58,3.18,2.72),58.],
 ["arcade_street",Vector3(-31.537,1.621,20.07),Vector3(-3.14,5.23,1.89),60.]
]
const FACES:=[
 ["entrance",Vector3(329.54,1.59,97.45),Vector3(333.3,3.95,111.4),52.],
 ["friends",Vector3(370.96,1.42,224.81),Vector3(369.65,1.31,226.92),47.],
 ["plaza",Vector3(305.,1.63,211.2),Vector3(305.,1.45,221.),50.],
 ["east",Vector3(333.2,1.57,113.),Vector3(333.1,1.41,132.),49.],
 ["pavement",Vector3(-960.,1.66,-782.94),Vector3(-990.,1.51,-785.42),46.],
 ["station",Vector3(-324.21,1.65,-928.2),Vector3(-325.51,1.47,-912.38),49.],
 ["cashier",Vector3(-2051.6,23.67,-1042.43),Vector3(-2051.6,23.54,-1044.95),39.]
]
func run(m)->void:
 DirAccess.make_dir_recursive_absolute(m._shot_dir)
 var p:PlayerController=m.player
 var h=m.life
 p.use_test_drive=true
 m._input_ready=true
 m._focus_landmark(0,false,true)
 m.hud.set_clean_mode(true)
 h.ui.hide()
 p.set_physics_process(false)
 var flags:=OS.get_cmdline_user_args()
 if flags.has("--mall-walk"):
  h.ui.show()
  m.hud.set_clean_mode(false)
  p.set_physics_process(true)
  await _walk_test(m,h,p)
 if flags.has("--postcard"):
  var sites=m.world.west.Sites
  var entrance:Vector3=sites.STOPS[9][2]
  p.place_free(entrance+Vector3.UP*1.656,sites.look(9),56.)
  await m._wait_frames(18)
  await m._capture("west_9")
  p.set_physics_process(true)
  h.ui.show()
  m.hud.set_clean_mode(false)
  m.preview_stop("city",0)
  m.hud.book.map.region_focus(113)
  await m._wait_frames(8)
  await m._capture("mall_map")
  m.hud.book._close()
  m.preview_stop("west",9)
  m.hud.book.map.region_focus(110)
  await m._wait_frames(9)
  await m._capture("ridge_map")
  m.hud.book._close()
  m.preview_stop("west",0)
  m.hud.book.map.region_focus(101)
  await m._wait_frames(9)
  await m._capture("west_map")
  m.hud.book._close()
  p.set_physics_process(false)
  m.hud.set_clean_mode(true)
  h.ui.hide()
 if flags.has("--catalog"):
  var sites=m.world.west.Sites
  for j in [3,6,7,8,9]:
   var base:Vector3=sites.STOPS[j][2]
   p.place_free(base+Vector3.UP*1.67,sites.look(j),56.)
   await m._wait_frames(25)
   await m._capture("west_"+str(j))
  for r in [["hiker",Vector3(-4666.11,206.7,-1371.2),Vector3(-4679,207.38,-1369.15),47.],["meadow",Vector3(-6494.76,240.52,-860.11),Vector3(-6512.83,240.37,-857.1),47.],["guide",Vector3(-6344.,117.36,-7931.42),Vector3(-6346.91,117.24,-7928.42),55.]]:
   p.place_free(r[1],r[2],r[3])
   await m._wait_frames(16)
   await m._capture(r[0])
 if flags.has("--street"):
  for r in STREET:
   p.place_free(r[1],r[2],r[3])
   await m._wait_frames(17)
   await m._capture(r[0])
 if flags.has("--arcade"):
  var o:=Vector3(-984.,.122,-819.)
  for r in MALL:
   p.place_free(o+r[1],o+r[2],r[3])
   await m._wait_frames(17)
   await m._capture(r[0])
  m.daylight.go_preset(2)
  for j in [0,2,7,8]:
   var r=MALL[j]
   p.place_free(o+r[1],o+r[2],r[3])
   await m._wait_frames(19)
   await m._capture(r[0]+"_night")
 if flags.has("--retail"):
  for r in NEW:
   p.place_free(r[1],r[2],r[3])
   await m._wait_frames(17)
   await m._capture(r[0])
  m.daylight.go_preset(2)
  for j in [0,3,4]:
   var r=NEW[j]
   p.place_free(r[1],r[2],r[3])
   await m._wait_frames(19)
   await m._capture(r[0]+"_night")
 if flags.has("--faces"):
  m.daylight.go_preset(0)
  var residents=h.get_node("CityPeople")
  print("[Street] total ",m.world.walkers.size()," equipped ",residents.catalog.size())
  m._expect(residents.catalog.size()>1000,"tailored")
  if not h.has_node("Xingxili"):
   residents.stationary(Vector3(-2051.6,22.075,-1044.95),.0,3,true,Color("ad8767"))
  for r in FACES:
   p.place_free(r[1],r[2],r[3])
   await m._wait_frames(14)
   print("[Street] ",r[0]," close ",residents.active.size())
   await m._capture(r[0])
  m.world.weather=3
  await m._wait_frames(8)
  await m._capture("staff_rain")
  p.place_free(FACES[3][1],FACES[3][2],FACES[3][3])
  await m._wait_frames(11)
  await m._capture("east_rain")
 print("[Street] done ",m.failures)

func _march(m,p:PlayerController,foot:Vector3,to:Vector3,ticks:int,stop:=17)->Vector3:
 p.set_view(foot,to+Vector3.UP*1.67)
 p.test_drive=Vector2.ZERO
 await m._wait_physics(12)
 p.test_drive=Vector2(0.,1.)
 await m._wait_physics(ticks)
 p.test_drive=Vector2.ZERO
 await m._wait_physics(stop)
 print("[Walk] ",foot," to ",p.position," floor ",p.is_on_floor())
 return p.position

func _counter(m,h,p:PlayerController,id:String,foot:Vector3)->void:
 p.set_view(foot,h.actions[id].point)
 await m._wait_physics(17)
 print("[Walk] counter ",id," ",p.position," action ",h.choose())
 h._last_tick=-1000
 m._expect(h.choose()==id and h.interact(),"counter "+id)

func _walk_test(m,h,p:PlayerController)->void:
 var book=m.hud.book
 var city=preload("res://scripts/city_district.gd")
 var o:=Vector3(-984.,.122,-819.)
 var q=h.get_node("Qingchuan")
 var graphics:=DisplayServer.get_name()!="headless"
 for i in 3:
  m.preview_stop("city",i)
  book.map.region_focus(113)
  await m._wait_frames(5)
  m._expect(book.visible and book.filtered.size()==3 and book.selected==113+i,"mall list")
  if graphics:await m._capture("retail_map"+str(i))
  book.confirm()
  await m._wait_physics(23)
  print("[Walk] mall ",i," ",p.position," ground ",p.is_on_floor())
  m._expect(p.is_on_floor() and p.position.distance_to(city.STARTS[i])<.27 and book.visited(113+i),"mall arrival "+str(i))
  if graphics:await m._capture("retail_view"+str(i))
 var at:=await _march(m,p,Vector3(375.,.119,231.),Vector3(391.,.128,231.),122)
 m._expect(at.x>383.2 and p.is_on_floor(),"gallery entrance")
 at=await _march(m,p,Vector3(389.64,.119,225.877),Vector3(404.,4.861,225.877),174)
 m._expect(at.x>400.37 and at.y>4.79,"gallery stair")
 at=await _march(m,p,Vector3(-2075.897,22.12,-1033.2),Vector3(-2075.897,26.39,-1048.),192)
 m._expect(at.y>26.34,"market stair")
 var b=h.market.account
 m._expect(b.file=="","test ledger isolation")
 var money:int=b.data.coins
 await _counter(m,h,p,"xingxi_1",Vector3(-2051.6,22.1,-1042.23))
 m._expect(b.data.coins==money-5 and b.data.inventory[5]==1 and b.data.journal[0].find("湖畔小铺")==-1,"bread")
 at=await _march(m,p,o+Vector3(-4.,.052,6.25),o+Vector3(-4.,.05,-6.),116)
 m._expect(at.z<o.z-2.54 and p.is_on_floor() and q.open_fraction>.49,"automatic door")
 if graphics:await m._capture("inside_qc")
 at=await _march(m,p,o+Vector3(-3.67,.041,-7.44),o+Vector3(-3.67,1.,-13.),38,748)
 m._expect(at.y>o.y+6.14 and at.z<o.z-24. and p.is_on_floor(),"up escalator")
 at=await _march(m,p,o+Vector3(3.67,6.247,-26.),o+Vector3(3.67,4.,-19.),38,748)
 m._expect(at.y<o.y+.12 and at.z>o.z-9.45 and p.is_on_floor(),"down escalator")
 var desk:=o+Vector3(0.,.063,-3.477)
 await _counter(m,h,p,"qc_desk",desk)
 m._expect(q.order==1 and q.bag.visible,"start job")
 await _counter(m,h,p,"qc_shop1",o+Vector3(-19.277,.05,-26.54))
 m._expect(q.order==2 and not q.bag.visible,"collect")
 await _counter(m,h,p,"qc_desk",desk)
 m._expect(q.order==-1 and q.pack.visible and b.data.coins==money+11 and "晴川汇" in b.data.journal[0],"delivered")
 await _counter(m,h,p,"qc_shop2",o+Vector3(19.326,.05,-10.86))
 m._expect("晴瓷" in b.data.journal[0] and b.data.inventory[6]==1 and b.data.coins==money+8,"tea")
 at=await _march(m,p,o+Vector3(4.,.05,-5.39),o+Vector3(4.,.05,6.12),121)
 m._expect(at.z>o.z+3.52 and p.is_on_floor(),"exit")
 print("[Walk] ledger ",b.data.journal)
 if h.actions.has("street_0_1"):
  await _counter(m,h,p,"street_0_1",Vector3(-325.83,.145,-942.942))
  await _counter(m,h,p,"street_1_0",Vector3(-979.19,.145,-1228.24))
  await _counter(m,h,p,"street_1_4",Vector3(-932.27,.145,-1228.24))
  print("[Walk] street ",b.data.journal)
  var market=h.get_node("Xingxili")
  market._last_order=-1
  await _counter(m,h,p,"xingxi_3",Vector3(-2036.4,22.1,-1041.17))
  m._expect("小满山茶" in b.data.journal[0] and b.data.inventory[6]==3 and b.data.coins==money-8,"Xingxi tea")
