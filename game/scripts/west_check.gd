extends RefCounted
const Sites=preload("res://scripts/west_sites.gd")
func run(m)->void:
 DirAccess.make_dir_recursive_absolute(m._shot_dir)
 var p:PlayerController=m.player
 var w=m.world.west
 var book=m.hud.book
 p.use_test_drive=true
 m._input_ready=true
 m._focus_landmark(0,false,true)
 await m._wait_physics(16)
 var probe=preload("res://scripts/foley_ground.gd").new()
 probe.install(m.world)
 m._expect(probe.surface(Vector3(-6490.,239.,-860.),"")==probe.SOIL,"meadow track sound")
 m._expect(probe.surface(Vector3(-5910.,169.16,-1995.),"")==probe.BOARD,"boardwalk sound")
 m._expect(probe.surface(Vector3(-984.,.122,-837.),"qingchuan")==probe.PAVING,"atrium sound")
 m._expect(m.ambience.target(Vector3(-6490.,239.,-860.)).x>.25,"mountain birds")
 m._expect(m.ambience.target(Vector3(-5910.,169.16,-1995.)).z>.27,"mountain shoreline")
 m.preview_stop("west",0)
 m._expect(book.visible and book.filtered.size()==Sites.STOPS.size(),"western filter")
 book.map.region_focus(101)
 if DisplayServer.get_name()!="headless":await m._capture("west_map")
 var start:=p.position
 for j in Sites.STOPS.size():
  book._choose(101+j,false)
  m._expect(start.distance_to(p.position)<.01 and book.selected==101+j,"preview "+str(j))
 for j in Sites.STOPS.size():
  m.preview_stop("west",j)
  book.confirm()
  await m._wait_physics(21)
  print("[West] ",j," ",p.position," floor ",p.is_on_floor())
  m._expect(p.is_on_floor() and p.position.distance_to(Sites.landing(j))<.27,"western foot "+str(j))
  if OS.get_cmdline_user_args().has("--west-photos"):
   m.hud.set_clean_mode(true)
   m.life.ui.hide()
   p.camera.fov=56.
   await m._wait_frames(18)
   await m._capture("west_"+str(j))
   m.life.ui.show()
   m.hud.set_clean_mode(false)
  if j<9:
   m._expect(p.west_hike(false),"western hike "+str(j))
   await m._wait_physics(16)
   m._expect(p.guided and p.branch==2,"western walk "+str(j))
   p.guided=false
   m._expect(p.west_hike(true),"western return "+str(j))
   p.guided=false
 m.preview_stop("west",9)
 book.confirm()
 await m._wait_physics(16)
 p.set_physics_process(false)
 var track:PackedVector2Array=m.world.north.ridge
 for down in [false,true]:
  if down:
   p.set_view(Vector3(track[-1].x,m.world.north.height(track[-1].x,track[-1].y)+.04,track[-1].y),Vector3(track[-6].x,247.,track[-6].y))
   for j in 16:p._physics_process(1./60.)
  m._expect(p.west_hike(down) and p.branch==(5 if down else 4),"start ridge "+str(down))
  var steps:=0
  while p.guided and steps<33000:
   p._physics_process(1./60.)
   steps+=1
   if steps%900==0:await m.get_tree().physics_frame
  print("[West] ridge down ",down," end ",p.position," steps ",steps)
  m._expect(not p.guided and Vector2(p.position.x,p.position.z).distance_to(track[0 if down else -1])<1.3,"finish ridge "+str(down))
 if OS.get_cmdline_user_args().has("--quick"):return
 p.set_physics_process(false)
 m.gates.set_physics_process(false)
 m.hud.set_clean_mode(true)
 for reverse in [false,true]:
  var index:int=w.road.size()-12 if reverse else 10
  var xy:Vector2=w.road[index]
  var next:Vector2=w.road[index+(-8 if reverse else 8)]
  p.set_view(Vector3(xy.x,w.height(xy.x,xy.y)+.04,xy.y),Vector3(next.x,w.height(next.x,next.y)+1.7,next.y))
  await m._wait_physics(5)
  for j in 24:p._physics_process(1./60.)
  p.toggle_bike()
  m._expect(p.riding and p.begin_tour(reverse) and p.western_tour,"begin western route")
  p.test_boost=true
  var steps:=0
  var off:=0.
  var air:=0
  while p.touring and steps<85000:
   p._physics_process(1./60.)
   if not p.is_on_floor():air+=1
   steps+=1
   if steps%12==0:off=maxf(off,Vector2(p.position.x,p.position.z).distance_to(w.road[p.route_index]))
   if steps%480==0:
    w.sync(Vector2(p.position.x,p.position.z))
    await m.get_tree().physics_frame
   if steps%7200==0:print("[West] ",p.route_index," / ",w.road.size()," ",p.bike_speed)
  var done:bool=p.route_index<=6 if reverse else p.route_index>=w.road.size()-8
  print("[West] reverse=",reverse," end=",done," idx=",p.route_index," pos=",p.position," offset=",off," airborne=",air," steps=",steps)
  m._expect(done and off<3.2,"full western tour "+str(reverse))
  p.toggle_bike()
 print("[West] failures ",m.failures)
