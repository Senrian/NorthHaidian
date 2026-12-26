extends RefCounted
## The trail and boat physics use the same local frame. +Z points to the shore at each dock.
const FIRST := 116
const ORIGIN := Vector3(-5910.,168.42,-2085.)
const DECK := .737
const PIERS := [Vector2(-9,73), Vector2(134,0), Vector2(0,-72), Vector2(-138,0), Vector2(0,0)]
const YAW := [0., PI*.5, PI, -PI*.5, PI]
const NAMES := ["南埠船行","东湾水车","北汀茶亭","西滩风铃","湖心灯台"]
const STORY := [
	"这里有一条可以自己掌舵的木船。上船后按 R 试划短线，Shift + R 绕湖。也可以沿木道走一圈，帮守灯人巡查三座岸站。",
	"以前船家把湿缆绳搭在这儿晾。推开桨轮的木闸，等第一篓水越过轴心，东岸的灯就亮了。",
	"雨天的水声把报时钟盖住了。走进亭子敲响铜钟，再坐一会儿，看看刚才走过的长堤。",
	"西边风大。帆布棚下收着一串铜管，解下绑绳，让晚风把铃声送到对岸。",
	"从岸边划船过来，或在这里直接落脚。当水车、铜钟和风铃都恢复了，点亮湖心的大灯，领一笔巡湖工钱。"]
const TASKS := ["巡湖手记","推开水车木闸","敲响报时钟","解开风铃绑绳","点亮湖心灯"]
const RACES := [
	["杏坞短坡",0,1,"从杏花坞出发，穿过第一串弯道，一路爬到青石涧。"],
	["松林越岭",2,4,"从松风古寺经白桦坡，到听松台。注意林中的连续弯道。"],
	["西山长程",0,8,"从杏花坞骑到望北垭，途经草甸、残台和芦雪潭。长下坡前记得收油。"]]
const WATER := [
	[Vector2(-14,43),Vector2(-43,20),Vector2(-62,-12),Vector2(-30,-30),Vector2(-9,-16),Vector2(-21,14),Vector2(-9,53)],
	[Vector2(23,47),Vector2(68,34),Vector2(104,9),Vector2(87,-28),Vector2(43,-48),Vector2(0,-40),Vector2(-58,-43),Vector2(-101,-23),Vector2(-114,7),Vector2(-76,22),Vector2(-46,47),Vector2(-9,53)]]
const TITLES := ["绕灯练习","环潭长桨","杏坞短坡","松林越岭","西山长程"]
const WEST = preload("res://scripts/west_sites.gd")

static func local_point(i:int, z:float) -> Vector2:
	return PIERS[i] + Vector2(sin(YAW[i]),cos(YAW[i])) * z

static func world_point(p:Vector2, height:=0.) -> Vector3:
	return ORIGIN + Vector3(p.x,height,p.y)

static func landing(i:int) -> Vector3:
	if i >= PIERS.size(): return WEST.landing(RACES[i-PIERS.size()][1])
	return world_point(local_point(i,-3.35 if i else -3.65),DECK)

static func ring(t:float) -> Vector2:
	# Cubic tangents give every landing a straight approach across its deck.
	var i := floori(t) % 4
	var u := fposmod(t,1.)
	var docks := [Vector2(0,73),PIERS[1],PIERS[2],PIERS[3]]
	var tangents := [Vector2(211,0),Vector2(0,-111),Vector2(-211,0),Vector2(0,111)]
	var j := (i+1)%4
	return docks[i].bezier_interpolate(docks[i]+tangents[i]/3.,docks[j]-tangents[j]/3.,docks[j],u)
