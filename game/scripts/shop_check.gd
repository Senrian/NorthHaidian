extends RefCounted
const Ledger=preload("res://scripts/life_account.gd")
const Site=preload("res://scripts/market_sites.gd")
var m
var h
var n
var a
var p
var b
var ui
var graphics:=false
func check(condition:bool,why:String)->void:
 m._expect(condition,"market "+why)
func visit(i:int)->void:
 m.preview_stop("shop",i)
 check(b.selected==98+i and b.visible,"pin "+str(i))
 b.confirm()
 await m._wait_physics(25)
 check(p.position.distance_to(Site.landing(i))<.47 and p.is_on_floor(),"foot "+str(i))
 print("[ShopCheck] ",i," ",p.position," ",h.choose()," ",p.is_on_floor())
 check(h.choose()=="shop"+str(i),"talk from landing "+str(i))
 if graphics:
  h.hud.set_clean_mode(true)
  await m._wait_frames(14)
  await m._capture("merchant"+str(i))
  h.hud.set_clean_mode(false)
 h._last_tick=-1
 h.interact()
 check(h.modal=="market" and p.frozen and ui.shop==i,"speak "+str(i))
 if h.modal!="market":ui.enter(i)
 await m._wait_frames(3)
 check(h._shade.size.y<=866. and h._shade.get_global_rect().end.x<1598.,"shop fit "+str(i))
 if graphics:await m._capture("talk"+str(i))

func pick(i:int)->void:
 var spot:Vector3=n.harvests[i].position
 var stand:=spot+Vector3(.0,.18,1.31)
 p.set_view(stand,spot+Vector3.UP*.15)
 n.sync()
 await m._wait_physics(20)
 check(h.choose()=="pick"+str(i),"can pick "+str(i)+" from "+str(p.position)+" action "+h.choose())
 if graphics and i in [6,11]:
  await m._capture("goods"+str(i))
 h._last_tick=-1
 h.interact()
 check(not h.actions["pick"+str(i)].enabled and not n.harvests[i].visible,"gone "+str(i))

func run(app)->void:
 m=app
 h=m.life
 n=h.market
 a=n.account
 p=h.player
 ui=n.menu
 b=m.hud.book
 graphics=DisplayServer.get_name()!="headless"
 DirAccess.make_dir_recursive_absolute(m._shot_dir)
 var slot:String=m._shot_dir.path_join("market-check-"+str(Time.get_ticks_usec())+".json")
 a.load_slot(slot)
 m._input_ready=true
 p.use_test_drive=true
 m._focus_landmark(0,false,true)
 await m._wait_physics(12)
 check(n.harvests.size()==48 and n.vendors.size()==3,"world count "+str(n.harvests.size()))
 await visit(1)
 ui._switch(2)
 ui._buy(1)
 ui._buy(1)
 check(not a.last_ok and a.data.coins==12 and not a.data.bag,"insufficient funds")
 h.close()
 await pick(6)
 await pick(7)
 check(a.used()==2,"collected two")
 n._take(7)
 check(a.used()==2 and not a.last_ok,"no repeat pickup")
 await visit(1)
 ui._switch(3)
 ui._begin_wrap()
 ui._wrap(4)
 check(ui.chain.is_empty() and a.used()==2,"retry for free")
 if graphics:await m._capture("work")
 for k in Ledger.RECIPES[0]:ui._wrap(k)
 check(a.used()==0 and a.data.coins==30 and a.data.work_done==1,"bouquet")
 h.close()
 await visit(2)
 ui._switch(3)
 ui._accept()
 h.close()
 await pick(11)
 check(a.count_item(3)==1 and a.data.parcel==0,"parcel")
 a.load_slot(slot)
 check(a.count_item(3)==1 and a.data.coins==30,"resume")
 a.deliver(1)
 check(a.data.coins==30 and not a.last_ok,"wrong address")
 ui.bag(1)
 if graphics:await m._capture("parcel")
 ui._preview(98)
 check(b.visible and b.selected==98 and h.modal=="","task uses map")
 b._close()
 await visit(0)
 ui._deliver()
 check(a.data.coins==58 and a.data.parcel==-1 and a.data.work_done==2,"delivery")
 ui._deliver()
 check(a.data.coins==58 and not a.last_ok,"no repeat payment")
 ui._switch(3)
 ui._accept()
 h.close()
 m.preview_stop("visit",1)
 b.confirm()
 await m._wait_physics(25)
 var kitchen=h.yard.kitchen
 check(a.data.bake==1 and kitchen.recipe==0,"order open")
 for k in 5:
  kitchen._cook()
  for frame in 300:
   if not kitchen.cooking:break
   await m._wait_frames(1)
  if graphics and k==3:await m._capture("baker")
 check(a.data.bake==2,"ready")
 await visit(0)
 ui._bill()
 check(a.data.coins==90 and a.data.work_done==3 and a.data.bake==0,"pay plus bonus")
 h.close()
 await visit(1)
 ui._switch(2)
 ui._buy(3)
 ui._buy(3)
 check(a.data.coins==2 and a.data.flowers and n.flowers!=null,"porch flowers")
 h.close()
 await pick(6+2)
 await visit(1)
 ui._switch(1)
 if graphics:await m._capture("sell")
 ui._sell(1)
 check(a.data.coins==6 and a.count_item(1)==0,"earn")
 ui._sell(1)
 check(a.data.coins==6 and not a.last_ok,"can't sell missing")
 h.close()
 await visit(2)
 ui._switch(2)
 ui._buy(2)
 ui._buy(2)
 check(a.data.coins==3 and a.count_item(6)==1,"bought tea")
 h.close()
 ui.bag()
 ui._eat(6)
 check(p.trail_boost>1. and a.count_item(6)==0,"tea boost")
 if graphics:await m._capture("bag")
 ui.bag(2)
 if graphics:await m._capture("money")
 await m._wait_frames(3)
 check(h._shade.size.y<870.,"ledger fits")
 h.close()
 a.load_slot(slot)
 check(a.data.coins==3 and a.data.earned==82 and a.data.spent==91 and a.data.flowers,"saved")
 check(a.data.coins==12+a.data.earned-a.data.spent,"balance")
 check(not p.frozen,"walk")
 for j in 12:a.collect("trial"+str(j),4,1000)
 a.collect("trial12",4,1000)
 check(a.used()==12 and not a.last_ok,"capacity")
 for j in 7:a.sell(0,4)
 a.buy(1,1)
 check(a.capacity()==28 and a.data.coins==9,"backpack")
 a.collect("trial11",4,1211)
 check(a.used()==6 and a.last_ok,"regrowth")
 a.load_slot(slot)
 check(a.capacity()==28 and a.data.coins==9,"reload after backpack")
 var corrupt:=FileAccess.open(slot,FileAccess.WRITE)
 corrupt.store_string("{}")
 corrupt.close()
 a.load_slot(slot)
 a.collect("trial",2,1200)
 check(a.blocked and not a.last_ok and a.used()==0 and FileAccess.get_file_as_string(slot)=="{}","preserve invalid file")
 print("[ShopCheck] done ",m.failures)
