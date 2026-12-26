extends Node3D
const Sites=preload("res://scripts/market_sites.gd")
const Wallet=preload("res://scripts/life_account.gd")
const UI=preload("res://scripts/trading.gd")
const Stall=preload("res://scripts/neighbour_stall.gd")
const Models=preload("res://scripts/forage_models.gd")
const Residents=preload("res://scripts/neighbour_people.gd")
const PLOT:=[
 [98,-944.21,-2131.62,0],[98,-942.7,-2130.88,1],[98,-937.53,-2130.82,2],[98,-934.84,-2127.15,1],[98,-938.72,-2126.25,0],[98,-944.81,-2126.36,4],
 [99,3.64,116.39,1],[99,1.14,116.62,0],[99,2.88,121.09,1],[99,5.01,123.43,0],[99,-4.12,116.09,2],
 [100,-362.79,-2429.55,3],[100,-363.2,-2425.21,2],[100,-363.35,-2432.46,0],[100,-364.83,-2437.7,2],
 [70,-1249.87,84.38,0],[70,-1251.3,86.38,4],[70,-1253.4,85.02,1],[70,-1247.68,86.56,0],
 [75,-1423.04,66.83,4],[75,-1419.53,65.7,0],[75,-1417.61,66.2,4],
 [39,-1158.33,92.15,1],[39,-1156.54,87.27,0],[39,-1150.12,88.92,2],
 [72,-1423.08,-902.9,1],[72,-1421.08,-900.03,2],[72,-1418.51,-902.94,2],[72,-1417.7,-899.18,4],
 [76,-664.13,-2158.97,1],[76,-669.22,-2161.7,0],[76,-660.22,-2157.58,4],
 [96,-1543.4,22.75,0],[96,-1541.3,19.4,4],[96,-1538.36,23.6,1],
 [0,-3.84,102.31,0],[0,4.71,107.71,1],[0,-3.55,97.58,1],
 [40,-1403.8,5.2,4],[40,-1403.48,1.54,0],
 [45,-347.97,-2423.47,2],[45,-347.65,-2431.47,0],
 [33,-607.84,-793.56,2],[33,-612.77,-789.11,1],
 [37,-1234.25,-1388.27,0],[37,-1231.94,-1384.56,1],
 [41,-1544.14,-87.98,4],[41,-1548.5,-85.49,0]]
var h
var account:=Wallet.new()
var menu
var vendors:Array[Node3D]=[]
var harvests:Array[Node3D]=[]
var flowers:Node3D
var looking:Dictionary={}
var passer:Dictionary={}
var _old_yaw:=0.
var _timer:=0.
var _need_ground:=true
var _walk_delay:=0.
var _last_tick:=0
var _ticker:=0.
var _idle:=0.
var _citizen_cache:Array=[]
var _user_mode:=false

func prepare(hub)->void:
 h=hub
 name="Neighbours"
 h.add_child(self)
 _user_mode=not (h.main._shot_mode or h.main._selftest)
 account.load_slot("user://village_ledger.json" if _user_mode else "")
 menu=UI.new()
 menu.setup(self)
 for j in 3:
  var p:=Node3D.new()
  p.name="Market"+str(j)
  add_child(p)
  p.position=Sites.P[j]
  p.rotation.y=Sites.ANGLE[j]
  vendors.append(p)
  Stall.build(h,p,j)
  Residents.build(h,p,j)
  h.yard.body(p,Vector3(0.,.48,.71),Vector3(2.41,.96,.82))
  h.yard.body(p,Vector3(0.,.75,-.17),Vector3(.64,1.5,.69))
  h.action("shop"+str(j),p.to_global(Vector3(0.,1.24,.39)),3.13,"跟%s聊聊    /    %s"%[Wallet.PEOPLE[j],Wallet.SHOPS[j]],menu.enter.bind(j))
 var forms:={}
 for i in PLOT.size():
  var k:int=PLOT[i][3]
  var pick:Node3D
  if not forms.has(k):
   pick=Node3D.new()
   add_child(pick)
   Models.build(h,pick,k)
   forms[k]=pick
  else:
   pick=forms[k].duplicate(0)
   add_child(pick)
  pick.name="Gather"+str(i)
  pick.position=Vector3(PLOT[i][1],0.,PLOT[i][2])
  pick.rotation.y=sin(i*5.4)*PI
  pick.visible=false
  harvests.append(pick)
  var title:String=("拾起" if k!=1 and k!=4 else "采一份")+Wallet.ITEMS[k]
  h.action("pick"+str(i),pick.position+Vector3.UP*.16,2.48,title,_take.bind(i))
  h.actions["pick"+str(i)].enabled=false
 h.action("ask_local",Vector3.ZERO,2.27,"和路人打个招呼",_meet)
 h.actions.ask_local.enabled=false
 _refresh_porch()

func _refresh_porch()->void:
 if not account.data.flowers or flowers:return
 flowers=Node3D.new()
 flowers.name="DoorstepFlowers"
 h.yard.add_child(flowers)
 for sign0 in [-1.,1.]:
  var origin:=Vector3(1.084*sign0,.035,13.082)
  var g:=Geo.new(h.yard.mats)
  for t in [-1.,1.]:
   for d in [-1.,1.]:g.box("worn",Vector3(.042,.73,.042),origin+Vector3(.215*t,.365,d*.173))
  for j in 4:g.box("worn",Vector3(.582,.061,.09),origin+Vector3(.0,.734,-.151+j*.102))
  h.yard.mesh(g,flowers,"WindowBox",48.)
  h.yard.model(flowers,"detail/planter_pot_clay",origin+Vector3.UP*.76,.427,.1,0)
  for j in 7:
   var a:=j*TAU/7.
   h.yard.model(flowers,"furniture/flower_gazania",origin+Vector3(.121*cos(a),1.089,.119*sin(a)),.387+.046*sin(2.*a),a,j,35.)
  h.yard.body(flowers,origin+Vector3.UP*.52,Vector3(.52,1.02,.416))

func _physics_process(_dt:float)->void:
 if not _need_ground:
  if h and h.main._input_ready and _walk_delay<.0:
   _walk_delay=.12
   if not h.player.frozen and not h.player.flying and not h.player.riding and not h.main.atlas_open and h.zone_at(h.player.camera.global_position)=="":_update_people()
  return
 if not h or not h.main._input_ready:return
 _need_ground=false
 var space:=get_world_3d().direct_space_state
 for i in harvests.size():
  var place:=harvests[i]
  var idx:int=PLOT[i][0]
  var top:float=h.hud.book._visited_points[idx].y
  var spot:=place.position
  var ray:=PhysicsRayQueryParameters3D.create(spot+Vector3.UP*(top+1.4),spot+Vector3.UP*(top-3.5),1)
  var result:=space.intersect_ray(ray)
  var normal:=Vector3.UP
  if not result.is_empty():
   spot=result.position
   normal=result.normal
  else:spot.y=top
  if normal.y>.74:
   var side:=place.basis.x
   var front:=side.cross(normal).normalized()
   place.basis=Basis(normal.cross(front),normal,front)
  place.position=spot+Vector3.UP*.016
  h.actions["pick"+str(i)].point=spot+Vector3.UP*.19
  if "--shop-test" in OS.get_cmdline_user_args() and (result.is_empty() or absf(spot.y-top)>.45):
   print("[Forage] ",i," ground ",spot," anchor ",top," normal ",normal)
 sync()


func now()->int:
 return int(Time.get_unix_time_from_system())

func sync()->void:
 var clock:=now()
 h.player.trail_boost=1.18 if account.data.boost>clock else 1.
 _refresh_porch()
 for i in harvests.size():
  var k:int=PLOT[i][3]
  var ready:=account.left(str(i),clock)==0
  if k==3:ready=account.data.parcel>=0 and account.count_item(3)==0
  var close:bool=harvests[i].position.distance_squared_to(h.player.position)<2601.
  harvests[i].visible=ready and close
  h.actions["pick"+str(i)].enabled=ready and close
 for vendor in vendors:
  vendor.visible=vendor.position.distance_squared_to(h.player.position)<13225.

func _take(i:int)->String:
 var k:int=PLOT[i][3]
 var msg:=account.collect(str(i),k,now())
 if account.last_ok:
  h.sound("paper",harvests[i].global_position)
  sync()
 return msg

func arrive(i:int)->void:
 if i<0 or i>=3:return
 h.main._focus_landmark([42,0,45][i],false,true)
 h.player.set_view(Sites.landing(i),Sites.target(i))
 h.player.reset_physics_interpolation()
 h.hud.skip_intro()
 h.hud.arrival(Sites.NAMES[i],"看向%s按 E 对话　·　低头看附近物品　·　I 背包"%Sites.PERSON[i])
 h._next=.0
 h._last_cue=""
 sync()

func _process(dt:float)->void:
 if not h or not h.main._input_ready:return
 _timer-=dt
 if _timer<=.0:
  _timer=.35
  sync()
 if h.main._shot_mode and not "--shop-test" in OS.get_cmdline_user_args():return
 if not passer.is_empty() and h.modal!="market":release()
 if h.player.frozen or h.player.flying or h.player.riding or h.zone_at(h.player.camera.global_position)!="" or h.main.atlas_open:
  h.actions.ask_local.enabled=false
  return
 _walk_delay-=dt


func _update_people()->void:
 var a:Dictionary=h.actions.ask_local
 a.enabled=false
 looking={}
 var eye:Vector3=h.player.camera.global_position
 var f:Vector3=-h.player.camera.global_basis.z
 var best:=.7
 var here:=Vector2(eye.x,eye.z)
 for track:Dictionary in h.world.walkers:
  if here.distance_squared_to(track.base)>14. or track.get("cycling",false):continue
  var body:MeshInstance3D=track.node
  if not body.visible:continue
  var pt:=body.global_position+Vector3.UP*1.43
  var d:=pt-eye
  var r:=d.length_squared()
  if r>5.04 or r<.11:continue
  var score:=f.dot(d.normalized())-.046*r
  if score<=best:continue
  best=score
  a.point=pt
  looking=track
 if not looking.is_empty():
  var q:=PhysicsRayQueryParameters3D.create(eye,a.point,1)
  a.enabled=get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _meet()->String:
 if looking.is_empty():return ""
 passer=looking
 passer.speaking=true
 var body:MeshInstance3D=passer.node
 _old_yaw=body.rotation.y
 var step:Vector3=h.player.position-body.position
 body.rotation.y=atan2(step.x,step.z)
 var id:=int(body.get_instance_id()%6)
 menu.chat(id)
 return ""

func release()->void:
 if not passer.is_empty():
  passer.speaking=false
  passer.node.rotation.y=_old_yaw
  passer={}
 h.actions.ask_local.enabled=false

func cooking_feedback()->String:
 if account.data.bake==1:return account.cooked()
 return ""
