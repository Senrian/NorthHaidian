extends Node
## Landings are stable even when a distant chunk is asleep.
var h
var resort
var lift
var areas:Array=[]
var last:=Vector3.INF

func install(host)->void:
	h=host
	name="MountainDistrict"
	if not h.world.north:return
	_mount(preload("res://scripts/ne_fields.gd"),Vector2(-1032,-9420),580.)
	_mount(preload("res://scripts/ne_hamlet.gd"),Vector2(-1024,-9680),980.)
	_mount(preload("res://scripts/ne_spring.gd"),Vector2(-1064,-10080),650.)
	_mount(preload("res://scripts/ne_valley.gd"),Vector2(-1142,-10400),1190.)
	await h.main.load_stage(86,"山镇、营地与索道")
	_mount(preload("res://scripts/taiwoo.gd"),Vector2(-2400,-8912),1240.)
	resort=_mount(preload("res://scripts/haituo.gd"),Vector2(-3968,-9904),1340.)
	lift=_mount(preload("res://scripts/alpine.gd"),Vector2(-3200,-9260),1600.)
	refresh()

func _mount(resource,center:Vector2,radius:float):
	var item=resource.new()
	add_child(item)
	item.install(h)
	areas.append([item,center,radius])
	return item

func cancel()->void:
	if lift:lift.riding=false

func in_lift()->bool:
	return lift and lift.riding

func refresh()->void:
	last=h.player.camera.global_position
	var p:=Vector2(last.x,last.z)
	for entry in areas:
		var item:Node3D=entry[0]
		var active:=item.process_mode!=PROCESS_MODE_DISABLED
		var radius:float=entry[2]+(50. if active else 0.)
		var near:=p.distance_squared_to(entry[1])<radius*radius
		if near!=active:
			item.visible=near
			item.process_mode=PROCESS_MODE_INHERIT if near else PROCESS_MODE_DISABLED

func _process(_dt:float)->void:
	if last.distance_squared_to(h.player.camera.global_position)>16.*16.:refresh()
