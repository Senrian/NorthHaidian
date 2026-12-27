extends RefCounted
## The preview is pure data. It must never enter or move the active world.
const Routes=preload("res://scripts/routes.gd")
const Bookmark=preload("res://scripts/bookmark.gd")
const Market=preload("res://scripts/market_sites.gd")
const West=preload("res://scripts/west_sites.gd")
const City=preload("res://scripts/city_district.gd")
const Lake=preload("res://scripts/lake_sites.gd")
const Valley=preload("res://scripts/ne_sites.gd")
const Palace=preload("res://scripts/palace_sites.gd")
const COUNT=Palace.FIRST+18
const TOPICS:=[
 "gate","house","camera","house","house","water","house","bird","tree","house","house","house","gate","bike",
 "gate","wall","wall","wall","tree","house","wall","tree","water","train","house","house","gate","water","gate","water","peak",
 "house","house","bike","train","bike","bike","water","tree","peak","tree","peak",
 "boat","house","bike","train","bird","gate","train","gate","wall","peak","wall","peak","train","house","house","water","water","bike","bike",
 "gate","train","water","house","tree","gate","wall","peak","wall"]
const ROAM_TYPES:=["peak","boat","tree","water","bird","tree","bike","bike","wall","water"]
const ROOM_TYPES:=["house","food","tree","food","house","house","house","bird","bird","camera"]
const WILD_NAMES:=["林间双鹿","松下见鹿","八达岭幼鹿","树桩上的松鼠","雁群起飞","荷塘水鸟","石隙山泉","萤火与蛙鸣"]
const WILD_TEXT:=[
 "清晨，阳光透过林间的枝叶，母鹿在草丛边停步，幼鹿还在低头找吃的。静静等一会儿，等它抬头。",
 "在关沟的山坡上放慢脚步，看林鹿穿过松下的光斑。朝向树丛，等它走出阴影。",
 "从长城走到山脊林缘，斑点还没有褪去的小鹿常藏在落叶间。留意草尖的晃动。",
 "松鼠会沿着树干落到老树桩上。站在原地，等出现提示后按 E 蹲下观察。",
 "晨雾未散，雁阵低低掠过沙河水库。先看向远岸，在鸟群飞近时按下快门。",
 "近春园的荷叶间藏着一群绿头鸭。靠岸停一会儿，再找找浅滩上的白鹭。",
 "山泉顺着石缝流过林间。看向近岸按 E 蹲下，可以看见浅水里的石子，也能听到水从身旁流过。",
 "入暮后，玉湖水面映出最后一抹晚霞。留意芦苇上方忽明忽暗的微光，停下脚步听蛙声。"]
const EXTRA:={
 0:"二校门 校园 清华园", 37:"田野 湖畔 栈道", 39:"爬山 登山 百望山森林公园", 42:"愈合公园 玉河公园 玉湖 湿地", 59:"骑车 电动车 自动骑行 延庆 沙河",
 71:"乘船 划船 木船 湖心岛 坐船 码头 游船 渡口 玉河",72:"稻穗 稻田 田野 农田 稻香湖",73:"荷花 蜻蜓",74:"观鸟 鸟群 飞鸟",75:"松鼠",
 76:"骑车 自行车 绿道",77:"电动车 北上 延庆",78:"长城",79:"雁群 观鸟",80:"书斋 画画 画案 炕 睡觉 下棋 农舍 房间",81:"厨房 灶台 烹饪 做饭 风灯 借灯 提灯 夜游 小白菜 烙饼",82:"院子 种菜 建造 火塘 布置 家具 菜畦 庭院 菜园 小院",83:"茶室 喝茶 斟茶 玉湖 雨",84:"看书 写生簿 清华园",85:"钢琴 音乐 清华园",86:"清华园 黑板 课堂",87:"白鹭 绿头鸭",88:"观鸟 水鸟",89:"建造 盖房 胶卷 相机 拍照 百叶帘",90:"母鹿 小鹿 幼鹿 林间双鹿",94:"候鸟 水库 观鸟",96:"溪流 流水 小溪 林泉",97:"玉湖夜色 萤火虫 青蛙"
}
static func record(topic:String,g:String,title:String,pt:Vector2,description:String,tips:String,i:int,when:="")->Dictionary:
 return {"name":title,"pos":pt,"category":topic,"group":g,"desc":description,"tips":tips,"when":when,"photo":i,"match":title+" "+str(EXTRA.get(i,""))+" "+g}
static func region(i:int)->String:
 if i<=12:return "清华园"
 if i>=14 and i<=22:return "圆明园"
 if i>=28 and i<=30:return "颐和园"
 if i<=38:return "海淀"
 if i<=41:return "百望山"
 if i<=44:return "玉河与南沙河"
 if i<=49 or i in [59,61]:return "昌平"
 if i in [50,51,52,53,66,67,68,69]:return "长城"
 if i in [60,62]:return "关沟"
 return "延庆"
static func minute(clock:int)->String:
 return "%02d:%02d"%[clock/60,clock%60]
static func build(h)->Array:
 var results:=[]
 for i in Landmarks.count():
  var lm:Dictionary=Landmarks.LIST[i]
  var brief:="自由漫步　·　保留当前时刻与天气"
  if i in [39,40]:brief="回车沿路登山　·　Shift + 回车走北脊"
  if i==41:brief="在望京楼旁按回车上楼观景"
  if i in [50,51,52,53,68,69]:brief="靠近城墙步道按回车，可沿路游览"
  if i in [59,60]:brief="Ctrl + E 骑车　·　回车沿路骑行"
  var garden:=region(i) in ["圆明园","颐和园"]
  if i in [14,28]:brief="靠近正门会自动开启　·　步行或骑车入园"
  if i==15:brief="E 在观水法看石龛　·　沿两侧石阶上高台"
  if i==18:brief="E 点亮莲花灯引路　·　沿迷宫登亭"
  if i==29:brief="沿桥步行至南湖岛　·　E 在桥心看万寿山"
  if i==30:brief="从排云殿两侧拾级而上　·　E 望湖"
  results.append(record(TOPICS[i],"园林" if garden else "地标",lm.name,lm.pos,lm.desc,brief,i,region(i)))
 for i in 10:
  var r:Array=Routes.SCENES[i]
  results.append(record(ROAM_TYPES[i],"山水",r[1]+" · "+r[2],Vector2(r[3].x,r[3].z),r[7],r[8],70+i,minute(r[5])+"  "+Routes.CONDITIONS[r[6]]))
 for i in h.guide_ids.size():
  var room:Dictionary=h.stops[h.guide_ids[i]]
  results.append(record(ROOM_TYPES[i],"室内",room.name,Vector2(room.pos.x,room.pos.z),room.story,"靠近后按 E 互动" if i!=2 else "在院里按 B 开始布置",80+i,Routes.ROOM_NOTE[i]))
 for i in h.lens.FIELD_STOPS.size():
  var r:Array=h.lens.FIELD_STOPS[i]
  var site:=record("camera","摄影",r[1],Vector2(r[2].x,r[2].z),WILD_TEXT[i],"右键取景　·　滚轮变焦　·　左键拍照",90+i,minute(r[5])+"  晴")
  site.match+=" "+WILD_NAMES[i]
  results.append(site)
 for i in Market.NAMES.size():
  var pos:=Market.landing(i)
  var item:=record("shop","生活",Market.NAMES[i],Vector2(pos.x,pos.z),Market.DESCRIPTIONS[i],"E 对话与交易　·　I 背包与差事",98+i,Market.PERSON[i])
  item.match+=" "+Market.EXTRA[i]
  results.append(item)
 for i in West.STOPS.size():
  var r:Array=West.STOPS[i]
  var pos:=West.landing(i)
  var tip:="E 观山　·　从木梯下到步道" if i==11 else "Enter 沿路前行　·　Shift + Enter 返程"
  var item:=record(r[1],"西山",r[0],Vector2(pos.x,pos.z),r[4],tip,West.FIRST+i,("西北 · 北岭步道" if i>=9 else "西山道")+"  ·  创作山景  ·  高差 %d 米"%roundi(pos.y))
  item.match+=" "+r[5]+" 西部 徒步 山路 西山道"
  results.append(item)
 for i in City.NAMES.size():
  var pos:Vector3=City.STARTS[i]
  var item:=record("shop","商场",City.NAMES[i],Vector2(pos.x,pos.z),City.DESC[i],City.TIPS[i],City.FIRST+i,"步行街   ·   商店与展览   ·   创作街景")
  item.match+=" "+City.EXTRA[i]
  results.append(item)
 for i in Lake.PIERS.size():
  var pos:=Lake.landing(i)
  var tip:="E 登船　·　R 短线　·　Shift + R 环潭" if i==0 else "E 互动　·　两根灯桩之间可以登船"
  var item:=record("boat","山湖",Lake.NAMES[i],Vector2(pos.x,pos.z),Lake.STORY[i],tip,Lake.FIRST+i,"芦雪潭  ·  "+Lake.TASKS[i])
  item.match+=" 芦雪潭 自由划船 巡湖 点灯 木道 赛艇 码头 摇橹 寻标 "+Lake.TASKS[i]
  if i==0:item.match+=" 绕灯练习 环潭长桨"
  results.append(item)
 for i in Lake.RACES.size():
  var row:Array=Lake.RACES[i]
  var pos:=Lake.landing(i+Lake.PIERS.size())
  var item:=record("bike","山湖",row[0],Vector2(pos.x,pos.z),row[3]+" 沿路依次穿过红旗，首次完赛和刷新纪录都能拿到奖金。","W 起步计时　·　Shift 加速　·　R 退赛",Lake.FIRST+Lake.PIERS.size()+i,"西山道  ·  骑行计时")
  item.match+=" 骑行 竞速 计时 赛道 电动车 挑战 比赛"
  results.append(item)
 for i in Valley.STOPS.size():
  var r:Array=Valley.STOPS[i]
  var pos:=Valley.landing(i)
  var item:=record(r[1],Valley.group(i),r[0],Vector2(pos.x,pos.z),r[4],r[5],Valley.FIRST+i,"自由漫游    ·    游戏内高度 %d 米"%roundi(pos.y))
  item.match+=(" 槐溪谷 槐溪村 东北部 乡村 农村 山区 乡野 山村 山路 徒步 " if i<Valley.TOWNS else " ")+r[6]
  results.append(item)
 for i in Palace.STOPS.size():
  var r:Array=Palace.STOPS[i]
  var pos:=Palace.landing(i)
  var item:=record(r[1],"园林",r[0],Vector2(pos.x,pos.z),r[4],r[5],Palace.FIRST+i,r[6].get_slice(" ",0)+"  ·  园中漫步")
  item.match+=" "+r[6]
  results.append(item)
 return results
static func refresh_stop(rows:Array,m)->void:
 if rows.size()>COUNT:rows.resize(COUNT)
 var a:=Bookmark._read(m)
 if a.is_empty():return

 var desc:="上次手动记录的位置。回到这里会恢复当时的朝向、天气和时间。"
 if a.bike:desc+="记录时正在骑车，返回后可接着沿路前行。"
 rows.append(record("bookmark","足迹","我的记录点",Vector2(a.x,a.z),desc,"步行时按 Ctrl + F9 更新记录点",-1,minute(int(a.hour*60.))+"  "+Routes.CONDITIONS[int(a.weather)]))
