extends RefCounted
const Index=preload("res://scripts/scenery_index.gd")
const Routes=preload("res://scripts/routes.gd")
const Bookmark=preload("res://scripts/bookmark.gd")
func run(m)->void:
 var h=m.life
 var p=m.player
 var b=m.hud.book
 var w:Window=m.get_window()
 var graphics:=DisplayServer.get_name()!="headless"
 m._input_ready=true
 b._logfile=m._shot_dir.path_join("test_stamps.json")
 p.use_test_drive=true
 DirAccess.make_dir_recursive_absolute(m._shot_dir)
 m._focus_landmark(0,false,true)
 await m._wait_physics(18)
 var a:Vector3=p.position
 for ctrl in [false,true]:
  for k in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0,KEY_EQUAL,KEY_MINUS,KEY_Z,KEY_X,KEY_C,KEY_V,KEY_B,KEY_N,KEY_J,KEY_K,KEY_L,KEY_I,KEY_O,KEY_Q,KEY_E,KEY_R,KEY_Y,KEY_U,KEY_P,KEY_F,KEY_H,KEY_HOME,KEY_PAGEUP,KEY_PAGEDOWN,KEY_F1,KEY_F2,KEY_F3,KEY_F4,KEY_F5,KEY_F6,KEY_F7,KEY_F8]:
   if k==KEY_E and ctrl:continue
   m._handle_key(k,ctrl)
   m._expect(a.distance_to(p.position)<.01,"keyboard travel")
 m._handle_key(KEY_F10,true)
 m._expect(a.distance_to(p.position)<.01 and not m.atlas_open,"ctrl F10")
 h.guide(0)
 await m._wait_frames(5)
 if graphics:await m._capture("journal")
 h.itinerary.key(KEY_3)
 m._expect(h.modal=="guide" and not b.visible and p.position.distance_to(a)<.01,"no number travel")
 h.itinerary.select(1)
 await m._wait_frames(6)
 m._expect(b.visible and b.selected==71 and h.modal=="" and p.position.distance_to(a)<.01,"guide preview")
 if graphics:await m._capture("pier_preview")
 b._close()
 m._expect(not p.frozen and p.position.distance_to(a)<.01,"preview close")
 m._expect(Bookmark.store(m),"save stop")
 m._handle_key(KEY_M)
 await m._wait_frames(5)
 m._expect(b.visible and p.frozen and b.rows.size()==Index.COUNT+1,"map opening")
 for i in Index.COUNT:
  b._choose(i,false)
  m._expect(b.selected==i and b.picture.texture!=null and b.story.text.length()>4 and a.distance_to(p.position)<.01,"preview "+str(i))
 m._expect(b.stamps.is_empty(),"no visits from browsing")
 m._expect(b._views.size()<=b.RECENT_VIEWS,"bounded map photos")
 var initial:int=b.buttons[0].get_meta("slot")
 var same:Button=b.buttons[0]
 b._order(initial)
 b._filter(b.CATEGORIES.find("钓鱼"))
 m._expect(b.buttons.size()==3 and b.buttons[0]==same,"map row reuse")
 var first:int=b.selected
 m._expect(b.select_key(KEY_DOWN) and b.selected!=first and b.selected>=139 and b.selected<=141,"map next")
 m._expect(b.select_key(KEY_UP) and b.selected==first,"map previous")
 b.findbox.grab_focus()
 m._expect(not b.select_key(KEY_ENTER) and b.visible,"no travel during IME")
 b.findbox.release_focus()
 b._filter(0)
 for query in ["玉河","划船","看鹿","延庆","沙河","登山","做饭","夜游","照相馆","山泉","老陈","快递","花房","林姨","瀑布","西山道","古寺","逛街","晴川汇","杏溪里","栖光里"]:
  b.findbox.text=query
  b._query(query)
  m._expect(b.selected>=0 and b.filtered.size()>0,"search "+query)
 b.findbox.text="四五六无效地点"
 b._query("四五六无效地点")
 m._expect(b.go.disabled and b.selected==-1,"no matches")
 b._filter(3)
 m._expect(b.filtered.size()==8,"photography")
 b._list_pick(90)
 await m._wait_frames(8)
 if graphics:await m._capture("deer_preview")
 b._filter(0)
 b._list_pick(96)
 await m._wait_frames(5)
 if graphics:await m._capture("stream_preview")
 var view=m.hud.bigmap_view
 view.picked.emit(42)
 m._expect(b.selected==42 and b.visible and p.position.distance_to(a)<.01,"click preview")
 b.go.pressed.emit()
 await m._wait_physics(17)
 m._expect(not b.visible and not p.frozen and m.hud.active_index==42 and p.position.distance_to(Landmarks.LIST[42].view)<1.,"confirmed")
 m._expect(b.visited(42) and b.stamps.size()==1,"arrival mark")
 b._load_stamps()
 m._expect(b.visited(42),"persisted")
 for pair in [["roam",1],["visit",1],["wildlife",6],["bookmark",0]]:
  var before:Vector3=p.position
  m.preview_stop(pair[0],pair[1])
  await m._wait_frames(3)
  m._expect(b.visible and p.position.distance_to(before)<.03,"opened "+pair[0])
  if pair[0]=="bookmark":
   m._expect(b.filtered.size()==5 and b.selected==Index.COUNT and b.visited(96),"stamp panel")
   if graphics:await m._capture("footprints")
  b.confirm()
  await m._wait_physics(19)
  m._expect(not b.visible and not p.frozen and p.is_on_floor() and before.distance_to(p.position)>1.,"confirmed "+pair[0])
  if pair[0]=="roam":
   m._expect(h.choose()=="scull0","boat")
   h.ferry.board(0)
   await m._wait_frames(6)
   m.preview_stop("nearest",-1)
   var moored:float=h.ferry.distance
   await m._wait_frames(3)
   m._expect(h.ferry.distance==moored,"pause boat")
   b._close()
   m._expect(h.ferry.passage and h.seated and p.frozen,"keep boat")
   h.stand()
 m._expect(p.position.distance_to(a)<.3,"restore")
 if graphics:
  m.preview_stop("visit",0)
  b.confirm()
  await m._wait_physics(29)
  m.hud.set_clean_mode(true)
  await m._capture("house")
  m.hud.set_clean_mode(false)
  h.guide(1)
  await m._wait_frames(6)
  await m._capture("indoors")
  h.close()
  m.preview_stop("roam",3)
  b.confirm()
  await m._wait_physics(28)
  m.hud.set_clean_mode(true)
  await m._capture("bank")
 print("[MapCheck] ",b.rows.size()," sites, size ",w.size," scale ",w.scaling_3d_scale," failures ",m.failures)
