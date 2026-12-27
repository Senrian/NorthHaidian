extends Node3D
## Historic centre, Chaotianmen and Jiangbeizui.
const District = preload("res://scripts/skyline_district.gd")
var city:=District.new()
var oldtown:=preload("res://scripts/skyline_shibati.gd").new()
var teleport:Vector3=Vector3.INF
var book_mask:int=0
const LINES:=[
	"江面刚暗下来，桥上的灯先亮了。有两条灯带，被过路的船头推开。一条向嘉陵江的上游慢慢退去，另一条跟着船，转进了长江。",
	"走到坡底，抬头看见一盏厨房灯。我扶着石栏，绕过两个拐角，才发现自己站到了那扇窗的上头。有人把一把青葱搁在窗沿上。",
	"街口有四面钟，分针走得一样快。我等的人还没来，花坛旁的小孩已经把碑上的七个字读了三遍。第四遍，身后的人接上了最后一字。",
	"车厢滑出去的时候，脚底忽然空了。从前要坐船过的江，在窗下铺开。有人指着水面，说船小得像米粒。车厢一晃，我们都抓紧了吊环。"
]

func build(w)->void:
	city.construct(self,w)
	oldtown.construct(self,w)

func update_time(hour:float,dark:float)->void:
	city.set_time(hour,dark)
	oldtown.set_time(hour,dark)

func clear(p:Vector3)->bool:
	return city.clear(p) and oldtown.clear(p)

func _at(p:Vector3,gate:Vector3)->bool:
	var v:=p-gate
	return absf(v.x)<3.65 and absf(v.y)<2.74 and v.z>-.25 and v.z<5.31

func hint(p:Vector3)->String:
	var i:int=city.book_near(p)
	if i>=0:
		var action:="重读" if (book_mask & (1<<i)) else "翻阅"
		var count:=0
		for j in 4:count+=(book_mask>>j)&1
		return "%s《%s》  ·  书签 %d/4"%[action,District.BOOK_TITLES[i],count]
	if city.near_counter(p):return "收好杯碟" if city.tray.visible else "冲一杯山城咖啡"
	if _at(p,District.LIFT_BASE):return "乘直梯上水晶连廊"
	if _at(p,District.LIFT_GARDEN):return "乘直梯回朝天门广场"
	if p.y>51. and p.y<55. and absf(p.distance_to(District.JFB)-11.)<1.5:
		return "读一段碑的来历"
	if p.distance_to(District.THEATRE_AT)<5.:return "了解剧院建筑"
	return oldtown.hint(p)

func interact(p:Vector3)->String:
	var i:int=city.book_near(p)
	if i>=0:
		book_mask|=1<<i
		return "《"+District.BOOK_TITLES[i]+"》"+LINES[i]
	if city.near_counter(p):
		city.tray.visible=not city.tray.visible
		return "咖啡出杯了。露台朝北的一角，正好看得见碑上的钟。" if city.tray.visible else "杯碟收好了。"
	if _at(p,District.LIFT_BASE):
		teleport=District.LIFT_EXIT
		return "水晶连廊到了。沿窗边走走，西边是渝中，东边是两江交汇处。"
	if _at(p,District.LIFT_GARDEN):
		teleport=District.GROUND_EXIT
		return "回到朝天门。沿中庭往东走，就到观景广场了。"
	if p.distance_to(District.JFB)<13.:
		return "1947 年，抗战胜利纪功碑落成。1950 年，刘伯承为它题写了今天看到的七个金字。"
	if p.distance_to(District.THEATRE_AT)<5.:
		return "大剧场和中剧场分列中轴两侧。退到江边，能看见十一块玻璃外壳像船帆一样层层展开。"
	return oldtown.interact(p)

func stops()->Array:
	return [
		{"name":"解放碑 · 步行街","pos":Vector3(4.82,53.071,246.1),"look":Vector3(0.,65.27,285.),"desc":"循着钟面找到碑下花坛，沿街能逛到民族路与民权路。"},
		{"name":"国泰艺术中心 · 叠梁","pos":Vector3(-8.25,53.071,156.37),"look":Vector3(46.,70.6,139.5),"desc":"东西向的红梁和南北向的黑梁交错叠放，转一个街角就能看到另一种颜色。"},
		{"name":"朝天门 · 来福士","pos":Vector3(736.6,16.071,228.12),"look":Vector3(737.2,21.84,209.3),"desc":"前方亮着箭头的是直梯，走近可去水晶连廊。穿过中庭往东是观景广场。"},
		{"name":"水晶连廊 · 空中花园","pos":Vector3(724.232,262.071,222.92),"look":Vector3(58.,125.,104.),"desc":"四座塔楼上方的玻璃长廊。回到中段，乘直梯可下到朝天门。"},
		{"name":"重庆大剧院 · 江畔","pos":Vector3(315.,23.071,-493.),"look":Vector3(317.,44.61,-588.),"desc":"沿宽石阶上行，穿过两座剧场之间的门厅。入夜后，朝江的一面会变换颜色。"},
		{"name":"江北嘴 · 国金中心","pos":Vector3(-123.8,23.071,-666.16),"look":Vector3(-124.,91.68,-805.),"desc":"从购物广场仰望五座塔楼，沿南边的街巷可回到嘉陵江岸。"},
		{"name":"半山书局 · 山城小读","pos":Vector3(19.77,53.071,341.063),"look":Vector3(26.388,54.912,340.14),"desc":"靠近长桌翻阅四篇山城故事，收集书签。右手边的楼梯通往二楼。"},
		{"name":"露台咖啡 · 望钟楼","pos":District.COFFEE_VIEW,"look":Vector3(0.,67.9,285.),"desc":"半山书局二楼。走进店内，靠近吧台可以冲杯咖啡。"}
	]+oldtown.stops()
