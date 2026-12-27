extends "res://scripts/ink.gd"
var img:Texture2D
var fraction:=0
var caption:=""
var version:=""
func build(_world):
	img=Cards.fetch("res://art/visits/cover.bin")
	if not img:img=Cards.fetch("res://art/visits/district_02.bin")
	version=str(ProjectSettings.get_setting("application/config/version"))
func progress(n:int,s:String):
	fraction=n
	caption=s
	queue_redraw()
func _draw():
	box(0,0,1600,900,DEEP)
	print_fill(img,Rect2(0,0,1600,900))
	fade(0,0,1600,320,Color("091d27cd"),Color("091d2700"))
	fade(0,0,1060,900,Color("051a22d9"),Color("051a2200"),true)
	fade(0,417,1600,483,Color("0a1c2300"),Color("071b23f7"))
	wordmark(84,66)
	say("第二卷      /      两江灯火，山城人家",91,394,23,GOLD,1)
	say("重庆",83,548,132,PAPER,2)
	say("C H O N G Q I N G",94,606,29,Color("ffdfad"),1)
	rule(93,751,1507,751,Color("f9e7c351"),3.)
	rule(93,751,93+1414.*fraction/100.,751,GOLD,4.)
	say(caption+"     "+str(fraction)+"%",92,804,23,PAPER)
	say("都市漫记   v"+version,1080,804,20,PALE,0,424,RIGHT)
