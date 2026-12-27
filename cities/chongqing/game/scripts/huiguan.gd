extends Node3D
const Frame=preload("res://scripts/huiguan_frame.gd")
const Site=preload("res://scripts/huiguan_site.gd")
const Opera=preload("res://scripts/huiguan_opera.gd")
const Music=preload("res://scripts/huiguan_music.gd")
const Y:=Vector3.UP
const Z:=Vector3.BACK
var b:Frame
var site:Site
var opera:Opera
var music:Music
var world
var riding:=false
var arrival:=Vector3.ZERO
var seat:=Vector3.ZERO
var near_view:=false

func build(w)->void:
	world=w
	b=Frame.new(self)
	site=Site.new(w,b)
	site.construct()
	opera=Opera.new()
	opera.name="盐船靠岸"
	opera.position=Site.STAGE
	add_child(opera)
	opera.build()
	music=Music.new()
	add_child(music)
	b.flush()

func update_time(_hour:float,dark:float)->void:
	var rain:=1. if world and "weather" in world and world.weather==2 else .0
	b.set_time(dark,rain)
	opera.mat.set_shader_parameter("night",dark)
	site.f.relief.emission_energy_multiplier=.324+dark*1.246

func stops()->Array:
	return [
		{"name":"湖广会馆 · 禹王宫","pos":Vector3(471.474,7.,539.748),"look":Vector3(476.941,11.95,529.317),"desc":"穿过黄墙下的石拱门，沿青石甬道上行，登阶看大殿。"},
		{"name":"湖广会馆 · 齐安戏楼","pos":Vector3(434.5,9.35,494.192),"look":Site.STAGE+Y*.451,"desc":"茶桌前按 E 入座，听一出江岸小戏。C 近看灯影，E 起身。"}
	]

func _seat_id(p:Vector3)->int:
	if absf(p.y-9.35)>.81 or p.z<490.702 or p.z>502.529:return -1
	var best:=1.959*1.959
	var result:=-1
	for i:int in site.seats.size():
		var ds:=site.seats[i].distance_squared_to(p)
		if ds<best:
			result=i
			best=ds
	return result

func _notice(p:Vector3)->Dictionary:
	for marker:Dictionary in site.markers:
		if p.distance_squared_to(marker.pt)<3.39:return marker
	return {}

func hint(p:Vector3)->String:
	if riding:return "起身　·　C "+("回到茶座" if near_view else "近看灯影")
	if p.x<392. or p.x>505. or p.z<466. or p.z>540. or p.y>15.:return ""
	if _seat_id(p)>=0:return "入座看灯影戏《盐船靠岸》"
	var sign:=_notice(p)
	if sign:return "读题记　·　"+sign.title
	return ""

func interact(p:Vector3)->String:
	if riding:return ""
	var id:=_seat_id(p)
	if id>=0:
		riding=true
		music.enter()
		seat=site.seats[id]
		arrival=p+Y*.045
		near_view=false
		return "《盐船靠岸》　·　C 切换远近，E 起身"
	var sign:=_notice(p)
	return sign.body if sign else ""

func ride_view()->Transform3D:
	var eye:=seat+Y*1.246
	if near_view:eye=Site.STAGE+Vector3(.039,-.851,5.589)
	var target:=Site.STAGE+Y*(.016 if near_view else .212)
	return Transform3D(Basis.looking_at((target-eye).normalized(),Y),eye)

func swap()->void:
	if riding:near_view=not near_view

func leave()->Vector3:
	riding=false
	music.exit()
	near_view=false
	return arrival
