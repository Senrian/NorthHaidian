extends RefCounted
## All balances, stock, respawn timers and work orders share one atomic file.
const ITEMS:=["松果","野菊","山苹果","邮包","林菇","热饼","茶水"]
const SHOPS:=["湖畔小铺","清华花房","河岸驿站"]
const PEOPLE:=["林姨","小周","老陈"]
const PRICE:=[[2,3,3,0,6],[3,4,2,0,4],[2,2,4,0,5]]
const GOODS:=["热饼","大竹篓","茶水","院门花架"]
const COST:=[5,36,3,88]
const HOMES:=[0,1,2,1]
const ORDER:=["垫牛皮纸","理叶子","放野菊","挂松果","扎棉绳"]
const RECIPES:=[[0,1,2,3,4],[1,3,2,0,4],[1,2,3,0,4]]
var file:=""
var data:Dictionary={}
var last_ok:=true
var last_message:=""
var _baseline:Dictionary={}
var blocked:=false

func load_slot(slot:String)->void:
 file=slot
 blocked=false
 data={"v":1,"coins":12,"earned":0,"spent":0,"inventory":[0,0,0,0,0,0,0],
  "lake_lights":0,"lake_times":{},
  "bag":false,"flowers":false,"orders":[0,0,0],"talks":[0,0,0],"collected":{},"journal":[],
  "bake":0,"parcel":-1,"boost":0,"harvest":0,"bouquets":0,"arrived":false,"work_done":0}
 if not file.is_empty() and FileAccess.file_exists(file):
  var obj=JSON.parse_string(FileAccess.get_file_as_string(file))
  if obj is Dictionary:
   if not obj.has("lake_lights"):obj.lake_lights=0
   if not obj.has("lake_times"):obj.lake_times={}
  if not _valid(obj):
   blocked=true
   last_ok=false
   last_message="账本暂时无法读取，已保留原文件"
  else:
   for k in data:
    if data[k] is int:data[k]=int(obj[k])
    else:data[k]=obj[k]
   for key in ["inventory","orders","talks"]:
    for j in data[key].size():data[key][j]=int(data[key][j])
 _baseline=data.duplicate(true)

func _uint(q:Variant,maximum:=2000000000)->bool:
 return (q is float or q is int) and is_finite(q) and q==floor(q) and q>=0 and q<=maximum

func _valid(obj:Variant)->bool:
 if not obj is Dictionary or obj.get("v")!=1:return false
 for key in data:
  if not obj.has(key):return false
  var value=obj[key]
  if data[key] is int:
   if key=="parcel" and value==-1:continue
   if not _uint(value):return false
  elif typeof(data[key])!=typeof(value):return false
 for key in ["orders","talks","inventory"]:
  if data[key].size()!=obj[key].size():return false
  for a in obj[key]:
   if not _uint(a):return false
 if obj.lake_lights>15 or (obj.lake_lights>=8 and obj.lake_lights!=15):return false
 for key in obj.lake_times:
  if key not in ["0","1","2","3","4"] or not _uint(obj.lake_times[key]) or obj.lake_times[key]<1:return false
 if obj.bake>2 or obj.parcel>1 or obj.coins!=12+obj.earned-obj.spent or obj.inventory[3]>1 or (obj.parcel<0 and obj.inventory[3]!=0):return false
 if obj.journal.size()>9 or obj.collected.size()>300:return false
 for j in obj.journal:
  if not j is String or j.length()>120:return false
 for key in obj.collected:
  if not _uint(obj.collected[key],9999999999):return false
 return true

func _deny(msg:String)->String:
 last_ok=false
 last_message=msg
 return msg

func _commit(msg:String,delta:=0,reason:="")->String:
 if delta!=0:
  data.coins+=delta
  if delta>0:data.earned+=delta
  else:data.spent-=delta
  data.journal.push_front("%s　%+d 元    余 %d 元"%[reason,delta,data.coins])
  if data.journal.size()>9:data.journal.resize(9)
 var success:=not blocked and _valid(data)
 if success and not file.is_empty():
  success=false
  var tmp:=file+".tmp"
  var out:=FileAccess.open(tmp,FileAccess.WRITE)
  if out:
   var text:=JSON.stringify(data)
   out.store_string(text)
   out.close()
   if FileAccess.get_file_as_string(tmp)==text:success=DirAccess.rename_absolute(tmp,file)==OK
 if not success:
  data=_baseline.duplicate(true)
  return _deny("账本无法保存，已撤回这次变动。请检查存储空间。")
 _baseline=data.duplicate(true)
 last_ok=true
 last_message=msg
 return msg

func count_item(k:int)->int:return data.inventory[k]
func capacity()->int:return 28 if data.bag else 12
func used()->int:
 var used_items:=0
 for i in ITEMS.size():
  if i!=3:used_items+=count_item(i)
 return used_items

func left(key:String,now:int)->int:
 return maxi(0,int(data.collected.get(key,0))-now)

func collect(key:String,k:int,now:int)->String:
 if k not in [0,1,2,3,4] or left(key,now)>0:return _deny("刚刚来过，去附近找找看")
 if k==3:
  if data.parcel<0 or count_item(3)>0:return _deny("先问问老陈有没有要送的包裹")
  data.inventory[3]=1
  return _commit("拿到邮包　·　交给%s的%s"%[SHOPS[data.parcel],PEOPLE[data.parcel]])
 if used()>=capacity():return _deny("背包满了　·　I 打开背包，找摊主卖些东西")
 data.inventory[k]+=1
 data.collected[key]=now+210
 return _commit("%s  +1　　 背包 %d / %d　　 I 查看"%[ITEMS[k],used(),capacity()])

func sell(shop:int,k:int)->String:
 if shop<0 or shop>=SHOPS.size() or k not in [0,1,2,4] or count_item(k)<1:return _deny("背包里没有这种物品")
 var value:int=PRICE[shop][k]
 data.inventory[k]-=1
 return _commit("卖出一份%s　 +%d 元"%[ITEMS[k],value],value,SHOPS[shop]+" · "+ITEMS[k])

func buy(shop:int,k:int,outlet:="")->String:
 if k<0 or k>=COST.size() or shop!=HOMES[k]:return _deny("这家没有这件货")
 if (k==1 and data.bag) or (k==3 and data.flowers):return _deny("已经买过了")
 if data.coins<COST[k]:return _deny("还差 %d 元，可以接一份活儿"%(COST[k]-data.coins))
 if k in [0,2] and used()>=capacity():return _deny("背包已满")
 var msg:="放进了背包　·　按 I 可以使用"
 match k:
  0:data.inventory[5]+=1
  1:
   data.bag=true
   msg="竹篓已换好，可以装 28 件东西"
  2:data.inventory[6]+=1
  3:
   data.flowers=true
   msg="花架已送到玉湖小院，出门往两侧看看"
 return _commit(msg,-COST[k],(SHOPS[shop] if outlet=="" else outlet)+" · "+GOODS[k])

func eat(k:int,now:int)->String:
 if k not in [5,6] or count_item(k)<1:return _deny("还没买到")
 var duration:=150 if k==5 else 75
 data.inventory[k]-=1
 data.boost=maxi(now,data.boost)+duration
 return _commit("吃饱了，跑起来更轻快了　·　增加 150 秒" if k==5 else "喝了口茶，跑得更快了　·　增加 75 秒")

func talk(shop:int)->int:
 var i:int=data.talks[shop]
 data.talks[shop]+=1
 _commit("")
 return i

func order(shop:int)->String:
 if shop==0 and data.bake==0:
  data.bake=1
  return _commit("林姨要一张现烙的饼。去院里灶房，把饼盛到盘里。")
 if shop==2 and data.parcel<0:
  data.parcel=int(data.orders[2])%2
  return _commit("到柜台旁拾起邮包，交给%s的%s。"%[SHOPS[data.parcel],PEOPLE[data.parcel]])
 return _deny("这份活儿还没办完")

func cooked()->String:
 if data.bake!=1:return ""
 data.bake=2
 return _commit("饼烙好了　·　去小院门外找林姨结工钱")

func bouquet(recipe:Array)->String:
 if recipe!=RECIPES[int(data.bouquets)%RECIPES.size()]:return _deny("次序不对，再看看单子")
 if count_item(0)<1 or count_item(1)<1:return _deny("需要 1 个松果和 1 份野菊")
 data.inventory[0]-=1
 data.inventory[1]-=1
 data.bouquets+=1
 return _pay(1,18,"花束包好了", "扎花")

func deliver(shop:int)->String:
 if data.parcel!=shop or count_item(3)<1:return _deny("还没有给这位的邮包")
 data.inventory[3]=0
 data.parcel=-1
 return _pay(2,28,"对方已经签收了", "送邮包")

func bill()->String:
 if data.bake!=2:return _deny("等热饼出锅再来吧")
 data.bake=0
 return _pay(0,22,"林姨把饼包好了","烙饼")

func _pay(shop:int,wage:int,msg:String,job:String)->String:
 data.orders[shop]+=1
 data.work_done+=1
 var bonus:=10 if int(data.work_done)%3==0 else 0
 return _commit(msg+"，工钱 %d 元"%wage+("，另得熟客奖 10 元" if bonus else ""),wage+bonus,SHOPS[shop]+" · "+job)

func tasks()->Array:
 var jobs:=[]
 if data.bake==1:jobs.append(["灶房烙饼　·　按步骤把饼盛到盘里",81])
 elif data.bake==2:jobs.append(["热饼出锅　·　回去找林姨结账",98])
 if data.parcel!=-1:
  if count_item(3)==0:jobs.append(["河岸驿站　·　拿柜台旁的邮包",100])
  else:jobs.append(["送邮包　·　找%s的%s签收"%[SHOPS[data.parcel],PEOPLE[data.parcel]],98+int(data.parcel)])
 return jobs

func lake_light(station:int, reward:int)->String:
 if station not in [1,2,3,4]:return _deny("请先巡查三处岸站")
 var bit:=1<<(station-1)
 if data.lake_lights & bit:return _deny("这盏灯已经亮了")
 if station==4 and data.lake_lights!=7:return _deny("等三处岸站都亮了，再来点主灯")
 data.lake_lights |= bit
 if station==4:return _commit("湖心灯已亮　·　巡湖工钱 +%d 元"%reward,reward,"巡湖点灯")
 return _commit(["水车转起来了","北汀钟响了","西风送来了铃声"][station-1])

func race_result(id:int, ms:int, rules:Dictionary)->String:
 var key:=str(id)
 var best:=int(data.lake_times.get(key,0))
 if best>0 and ms>=best:return _commit("抵达终点　·　距个人纪录 %.2f 秒"%((ms-best)*.001))
 data.lake_times[key]=ms
 var wage:int=rules.recordBonusYuan if best else (rules.shortRewardYuan if id in [0,2] else rules.longRewardYuan)
 var reason:="刷新纪录" if best else "首次完赛"
 return _commit("%s　+%d 元"%[reason,wage],wage,"山湖 · "+reason)
