extends RefCounted
const Ledger=preload("res://scripts/life_account.gd")
const GOLD:=Color("f4cd88")
const MINT:=Color("b3d4c3")
const WHITE:=Color("fcf5e7")
const REFUSAL:=Color("ffb59d")
const NEWS:=[
 ["今天掌勺的师傅没来。要会烙饼，帮我把早市这单做了吧。","去湖边的石路上找找，有时树下会掉几颗苹果。我收，老陈收得贵些。","小院有个火塘。等暮色沉下来再生火，火星子照着葡萄架，可好看了。"],
 ["野菊要留一两朵在地里，等秋天就有种子。你看，小广场边也开了几簇。","先看客人写的单子，再把棉绳缠好。做错顺序也别急，拆掉重来就是。","林姨门口缺点花。我备了一对花架，送过去正合适。"],
 ["等会儿收件人就要出门了。替我跑一趟？包裹放在摊边，我给你指路。","站前这一段人多，车得骑慢点儿。过了沙河，往北就是关沟。","我年轻时常去水库。落雨前那阵，水面看着像打磨过的银子。"]]
const GREETINGS:=["头一回来吧","又见面啦","老熟人，快来坐坐"]
const CHAT:=[
 ["背相机的游客","拍鹿得慢。到了林子里，先把相机架好。草叶一动，别忙着往前跑。","林间母鹿",90],
 ["晨练的邻居","我刚从小院那边过来。林姨今天还缺个人烙饼，有空就去帮个忙吧。","湖畔小铺",98],
 ["等车的乘客","想挣点路费？老陈那儿有件要送到玉湖的东西。他的摊在沙河站边上。","河岸驿站",100],
 ["爱花的街坊","小周扎花有手艺，连松果都能用上。带一份野菊、一个松果过去就能试试。","清华花房",99],
 ["散步的行人","我喜欢在玉湖坐船。划到那几个小岛中间，把船停下来，能听见桨上的水往下滴。","北渡泛舟",71],
 ["骑行的游客","沿着山路骑到延庆，秋天最漂亮。到关沟，别光顾着看前面，两边也有鹿。","山路骑行",77]]
var h
var n
var a
var shop:=-1
var tab:=0
var message:=""
var chain:Array=[]
var pending:=-1
var right_side:=false
var _stage:=0
var _chat_index:=0

func setup(owner_node)->void:
 n=owner_node
 a=n.account
 h=n.h

func _label(parent:Control,txt:String,size:int,color:Color,serif:=false)->Label:
 var l:Label=h.hud._lbl(txt,"serif_bold" if serif else "sans_medium",size,color)
 parent.add_child(l)
 return l

func _row()->HBoxContainer:
 var r:=HBoxContainer.new()
 r.add_theme_constant_override("separation",10)
 h.paper.add_child(r)
 return r

func _line()->void:
 var line:=ColorRect.new()
 line.color=Color("3e584b")
 line.custom_minimum_size.y=1
 h.paper.add_child(line)

func _info(msg:String,col:=MINT,fs:=18,ht:=53.)->void:
 var l:=_label(h.paper,msg,fs,col)
 l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 l.custom_minimum_size=Vector2(565,ht)
 l.add_theme_constant_override("line_spacing",3)
 l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER

func _btn(container:Container,name:String,cb:Callable,on:=false,flex:=true)->Button:
 var b:Button=h._button(name,cb,container)
 b.focus_mode=Control.FOCUS_NONE
 b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 if flex:b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 b.add_theme_font_size_override("font_size",18)
 if on:
  for item in ["font_color","font_hover_color","font_pressed_color"]:b.add_theme_color_override(item,Color("10271f"))
  for pair in [["normal",GOLD],["hover",Color("ffe3ac")],["pressed",Color("d2b886")]]:
   var style:StyleBoxFlat=h.hud._sb(pair[1],6,Color("ffffff10"),1,12.,8.)
   style.shadow_size=0
   b.add_theme_stylebox_override(pair[0],style)
 return b

func _layout(eyebrow:String,title:String,right:=true)->void:
 h._open("market")
 h.paper.custom_minimum_size.x=594.
 h.paper.add_theme_constant_override("separation",10)
 right_side=right
 h._shade.get_parent().offset_left=786. if right else .0
 h.veil.color=Color(.016,.031,.026,.20 if right else .59)
 var small:=_row()
 _label(small,eyebrow,17,GOLD)
 small.add_child(h.hud._spacer())
 _label(small,"零钱  %d 元     /     背包  %d · %d"%[a.data.coins,a.used(),a.capacity()],17,MINT)
 var head:=_row()
 _label(head,title,29,WHITE,true)
 head.add_child(h.hud._spacer())
 _btn(head,"告辞   Esc" if right else "合上   I",h.close,false,false)
 _line()

func leave()->void:
 n.release()
 h._shade.get_parent().offset_left=.0
 h.veil.color=Color(.023,.039,.035,.594)
 h.paper.add_theme_constant_override("separation",13)
 pending=-1
 shop=-1

func key(k:int)->void:
 if k in [KEY_E,KEY_I,KEY_COMMA]:
  h.close()

func _preview(i:int)->void:
 h.close()
 if i<70:h.main.preview_stop("landmark",i)
 elif i<80:h.main.preview_stop("roam",i-70)
 elif i<90:h.main.preview_stop("visit",i-80)
 elif i<98:h.main.preview_stop("wildlife",i-90)
 elif i>=h.lake.Sites.FIRST:h.main.preview_stop("lake",i-h.lake.Sites.FIRST)
 else:h.main.preview_stop("shop",i-98)

func chat(j:int)->void:
 _chat_index=j
 _stage=0
 _conversation()

func _conversation()->void:
 var t:Array=CHAT[_chat_index]
 _layout("旅 行 手 记     /     路 上 遇 见",t[0])
 if _stage==0:
  var phrase:="这么晚还在外边逛呀？" if h.main.daylight.hour>18.8 else "今儿想去哪儿逛逛？"
  if h.world.weather==3:phrase="雨里慢点走，石板上滑。"
  _info(phrase+"  靠近摊位能和街坊说说话，也能接点活儿。",WHITE,20,81.)
  var r:=_row()
  _btn(r,"附近有什么好去处？",_next_chat.bind(1),true)
  _btn(r,"想挣点零用钱",_next_chat.bind(2))
 else:
  if _stage==2:t=CHAT[[1,2,3][_chat_index%3]]
  _info(t[1],WHITE,20,90.)
  _btn(_row(),"在地图上看看   ·   "+str(t[2]),_preview.bind(t[3]),true)

func _next_chat(page:int)->void:
 _stage=page
 _conversation()

func enter(j:int)->String:
 if j<0 or j>2:return ""
 shop=j
 pending=-1
 tab=0
 var times:int=a.talk(shop)
 var prefix:String=GREETINGS[2 if a.data.orders[shop]>=3 else (1 if times else 0)]
 message=prefix+"。"+NEWS[j][times%3] if a.last_ok else a.last_message
 if a.data.parcel==j and a.count_item(3)>0:message="老陈的包裹到了？辛苦你跑这一趟，拿来让我签收吧。"
 if j==0 and a.data.bake==2:message="葱花这么香，隔着院墙我就闻到了。快来结账吧。"
 _draw()
 return ""

func _switch(index:int)->void:
 tab=index
 pending=-1
 message=""
 chain.clear()
 if index==0:message=NEWS[shop][int(a.talk(shop))%3]
 _draw()

func _draw()->void:
 if shop<0:return
 var day:="早市" if h.main.daylight.hour<10. else ("晚市" if h.main.daylight.hour>17. else "午市")
 _layout("%s    /    %s    /    合作 %d 回"%[Ledger.SHOPS[shop],day,a.data.orders[shop]],Ledger.PEOPLE[shop])
 var r:=_row()
 var tabs:=["聊聊","卖东西","买东西","找活儿"]
 for j in 4:_btn(r,tabs[j],_switch.bind(j),tab==j or (tab==4 and j==3))
 if not message.is_empty():_info(message,WHITE if a.last_ok else REFUSAL,19,78.)
 _line()
 match tab:
  0:_greeting()
  1:_sale()
  2:_store()
  3:_offer()
  4:_bouquet()
 _line()
 var bottom:=_row()
 _btn(bottom,"背包 · 账本",_open_bag)
 _btn(bottom,"地图上看看",_preview.bind(98+shop))

func _greeting()->void:
 if a.data.parcel==shop and a.count_item(3)==1:_btn(_row(),"递上邮包    +28 元",_deliver,true)
 if a.data.bake==2 and shop==0:_btn(_row(),"交付热饼    +22 元",_bill,true)
 var opts:=_row()
 _btn(opts,"还有什么新鲜事？",_switch.bind(0))
 _btn(opts,["想帮忙烙饼","想跟你学扎花","今天有邮包要送吗？"][shop],_switch.bind(3),true)
 _info(["附近有山苹果和松果。沿院外小路找找，低头按 E 拾取。","松果和野菊就在小广场边。留一份带回来，比单卖更划算。","送完一单再来，收件人在玉湖小院和清华园两地轮换。"][shop])

func _sale()->void:
 for k in [0,1,2,4]:
  var r:=_row()
  _label(r,"  %s     × %d"%[Ledger.ITEMS[k],a.count_item(k)],19,WHITE)
  r.add_child(h.hud._spacer())
  var b:=_btn(r,"卖一份   +%d 元"%Ledger.PRICE[shop][k],_sell.bind(k),a.count_item(k)>0,false)
  b.disabled=a.count_item(k)==0
 _info("热饼和茶水是路上吃的，邮包得交给收件人。",MINT,17,31.)

func _sell(k:int)->void:
 message=a.sell(shop,k)
 _sound()
 _draw()

func _store()->void:
 for k in Ledger.COST.size():
  if shop!=Ledger.HOMES[k]:continue
  var owned:bool=(k==1 and a.data.bag) or (k==3 and a.data.flowers)
  _info([ "热饼    /    放进背包，吃下后快跑提速 150 秒","大竹篓    /    永久把背包从 12 格扩到 28 格","茶水    /    喝完后快跑提速 75 秒","院门花架    /    玉湖小院门内新添一对木花架"][k],MINT,18,33.)
  var b:=_btn(_row(),"已购入" if owned else ("确认购买　·　%d 元" if pending==k else "买%s　·　%d 元")%([Ledger.COST[k]] if pending==k else [Ledger.GOODS[k],Ledger.COST[k]]),_buy.bind(k),not owned)
  b.disabled=owned

func _buy(k:int)->void:
 if pending!=k:
  pending=k
  message="再点一次确认购买。"
 else:
  message=a.buy(shop,k)
  pending=-1
  _sound()
 _draw()

func _sound()->void:
 n.sync()
 if a.last_ok:h.sound("paper",h.player.global_position+Vector3.UP)

func _offer()->void:
 if shop==0:
  if a.data.bake==0:
   _info("帮厨   ·   工钱 22 元\n推开灶房木门，点火、擀面、上铛、翻面、盛盘，再回来结账。",WHITE,19,86.)
   _btn(_row(),"接下这份活儿",_accept,true)
  elif a.data.bake==1:_btn(_row(),"地图查看   ·   柴火灶房",_preview.bind(81),true)
  else:_btn(_row(),"交付热饼   +22 元",_bill,true)
 elif shop==1:
  _info("扎花   ·   每束 18 元\n用 1 份野菊和 1 个松果，按客人的单子包一束花。",WHITE,19,75.)
  _btn(_row(),"拿单子    /    野菊 %d　松果 %d"%[a.count_item(1),a.count_item(0)],_begin_wrap,true)
  _btn(_row(),"地图查看   ·   去林间夕照采集",_preview.bind(70))
 else:
  if a.data.parcel<0:
   _info("送邮包   ·   每件 28 元\n收件人是%s的%s。接单后请先捡起摊旁的牛皮纸包。"%[Ledger.SHOPS[a.data.orders[2]%2],Ledger.PEOPLE[a.data.orders[2]%2]],WHITE,19,87.)
   _btn(_row(),"接下这份活儿",_accept,true)
  elif a.count_item(3)==0:_info("离开对话后往右下看，低头对准地上的牛皮纸包按 E。")
  else:_btn(_row(),"地图查看   ·   "+Ledger.SHOPS[a.data.parcel],_preview.bind(98+a.data.parcel),true)
 _info("每做完三份活儿，街坊会额外凑 10 元酬谢你。",GOLD,17,34.)

func _begin_wrap()->void:
 if a.count_item(1)==0 or a.count_item(0)==0:
  message="还缺材料。门口、林间、田边都可以找找。"
  _draw()
  return
 _switch(4)

func _bouquet()->void:
 var recipe:Array=Ledger.RECIPES[int(a.data.bouquets)%3]
 var steps:=PackedStringArray()
 for v in recipe:steps.append(Ledger.ORDER[v])
 _info("单子    /    按这个次序包好\n"+"  ›  ".join(steps),WHITE,18,67.)
 var r:=_row()
 for k in [2,0,4,1,3]:
  if k==4:r=_row()
  var b:=_btn(r,Ledger.ORDER[k],_wrap.bind(k),k in chain)
  b.disabled=k in chain
 _info("已完成   %d / 5　·　次序不对可以重来，不扣材料。"%chain.size(),MINT,17,30.)

func _wrap(k:int)->void:
 var recipe:Array=Ledger.RECIPES[int(a.data.bouquets)%3]
 if k!=recipe[chain.size()]:
  message="先别扎紧。我们照单子重新理一遍。"
  chain.clear()
 else:
  message=""
  chain.append(k)
  if chain.size()==5:
   message=a.bouquet(chain)
   chain.clear()
   tab=3
   _sound()
 _draw()

func _accept()->void:
 message=a.order(shop)
 _sound()
 _draw()

func _deliver()->void:
 message=a.deliver(shop)
 _sound()
 _draw()

func _bill()->void:
 message=a.bill()
 _sound()
 _draw()

func _open_bag()->void:
 h.close()
 bag()

func bag(page:=0,msg:="")->void:
 if h.modal!="" and h.modal!="market":h.close()
 if h.seated:h.stand()
 if h.decorating():h.yard.editor.stop()
 shop=-1
 tab=page
 _layout("旅 行 手 记     /     日 常","随身行囊",false)
 var r:=_row()
 for j in 5:_btn(r,["背包","差事","账本","山湖","鱼谱"][j],bag.bind(j,""),j==page)
 if not msg.is_empty():_info(msg,GOLD,18,42.)
 if page==0:
  var g:=GridContainer.new()
  h.paper.add_child(g)
  g.columns=3
  g.add_theme_constant_override("v_separation",8)
  for k in [0,1,2,4,5,6]:
   var label:=_label(g," %s    × %d"%[Ledger.ITEMS[k],a.count_item(k)],19,WHITE)
   label.custom_minimum_size.x=192.
  if a.count_item(3)>0:_info("邮包另放　·　请交给"+Ledger.PEOPLE[a.data.parcel],GOLD,18,36.)
  _line()
  var eat:=_row()
  for i in [5,6]:
   var b:=_btn(eat,"吃热饼" if i==5 else "喝茶水",_eat.bind(i),a.count_item(i)>0)
   b.disabled=a.count_item(i)<1
  var seconds:=maxi(0,int(a.data.boost)-n.now())
  _info("快跑提速还剩 %d 秒"%seconds if seconds else "到小铺买热饼，或去驿站买茶水。吃喝后快跑速度提高 18%。",MINT,17,48.)
  _info("低头看向野菊、松果、苹果和林菇，按 E 收进背包。各地摊主给的价钱不一样。",WHITE,18,58.)
 elif page==1:
  var jobs:Array=a.tasks()
  if jobs.is_empty():_info("有空的话，去摊位问问。小铺缺帮厨，花房招人扎花，驿站有邮包要送。",WHITE,19,66.)
  else:
   _info("进行中   /   点一项在地图查看",GOLD,17,31.)
   for item in jobs:_btn(_row(),item[0],_preview.bind(item[1]))
  _info("做完 %d 份活儿　·　再做 %d 份可领 10 元熟客奖"%[a.data.work_done,3-int(a.data.work_done)%3],MINT,18,40.)
  _line()
  _info("采集地   /   同一处约三分半后可以再来",GOLD,17,30.)
  for site in [["林间夕照    ·    松果、野菊和林菇",70],["稻田小径    ·    山苹果和野菊",72],["石隙山泉    ·    松果和林菇",96]]:
   _btn(_row(),site[0],_preview.bind(site[1]))
 elif page==4:
  _fish_page()
  return
 elif page==3:
  _info(h.lake.status(),GOLD,18,38.)
  var row:=_row()
  for i in h.lake.Sites.PIERS.size():
   _btn(row,h.lake.Sites.NAMES[i],_preview.bind(h.lake.Sites.FIRST+i))
  _line()
  _info("个人纪录    /    点选路线查看起点",GOLD,18,38.)
  for i in h.lake.Sites.TITLES.size():
   var best:=int(a.data.lake_times.get(str(i),0))
   var start:int=h.lake.Sites.FIRST+(0 if i<2 else i+3)
   _btn(_row(),h.lake.Sites.TITLES[i]+"　　 "+(h.lake.duration(best) if best else "尚未完赛"),_preview.bind(start))
  _info("南埠登船后，按 R 绕灯，Shift + R 环潭。骑行从起步开始计时。",MINT,16,42.)
 else:
  _info("初始 12 元　　 进账 %d 元　　 花费 %d 元"%[a.data.earned,a.data.spent],GOLD,18,35.)
  if a.data.journal.is_empty():_info("第一笔买卖之后，这里会留下记录。")
  for entry in a.data.journal:_label(h.paper,"  "+str(entry),17,WHITE)
  _info("最近九笔　·　背包、工单和零钱自动保存在本机。",MINT,17,33.)
 _line()
 _label(h.paper,"在地图上找街坊",17,GOLD)
 var nav:=_row()
 for i in 3:_btn(nav,Ledger.SHOPS[i],_preview.bind(98+i))
 if a.blocked:_info("账本无法读取。已保留原文件，本次暂时不能交易。",REFUSAL,16,48.)

func _fish_map(site:int)->void:
 h.close()
 h.main.preview_stop("valley",preload("res://scripts/ne_sites.gd").FISH+site)

func _fish_page()->void:
 var diary=h.fishing.journal
 var top:=_row()
 _label(top,"水边见闻    /    已见 %d 种    共 %d 尾"%[diary.rows.size(),diary.total()],17,GOLD)
 top.add_child(h.hud._spacer())
 _label(top,"图中标注个人最长纪录",16,MINT)
 for site in 3:
  var head:=_row()
  _label(head,h.fishing.NAMES[site],20,WHITE,true)
  head.add_child(h.hud._spacer())
  _btn(head,"查看钓位   →",_fish_map.bind(site),false,false)
  var row:=_row()
  for slot in 3:
   var id:=site*3+slot
   var seen:Array=diary.rows.get(str(id),[])
   var frame:=PanelContainer.new()
   frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
   frame.add_theme_stylebox_override("panel",h.hud._sb(Color("1a3430"),6,Color("304d42"),1,7.,7.))
   row.add_child(frame)
   var entry:=HBoxContainer.new()
   frame.add_child(entry)
   var drawing:=preload("res://scripts/fish_portrait.gd").new()
   drawing.configure(id,not seen.is_empty())
   entry.add_child(drawing)
   var title:=VBoxContainer.new()
   entry.add_child(title)
   var label:String=h.fishing.SHOALS[site][slot][0]
   _label(title,label,17,WHITE if not seen.is_empty() else MINT)
   _label(title,"%.1f 厘米"%(float(seen[1])*.1) if not seen.is_empty() else "未遇见",15,GOLD if not seen.is_empty() else Color("92afa5"))
   if not seen.is_empty():frame.tooltip_text="%s  ·  共 %d 尾  ·  最长 %.1f 厘米"%[label,seen[0],float(seen[1])*.1]
 _line()
 if not diary.synced:_info("暂时无法保存鱼谱。已保留原文件，新观察只在本次游玩中显示。",REFUSAL,16,34.)
 else:_info("到钓位按 E 坐下。空格抛竿，沉漂后再按住收线，张力高时松开。",MINT,16,34.)

func _eat(i:int)->void:
 var text:String=a.eat(i,n.now())
 _sound()
 bag(0,text)
