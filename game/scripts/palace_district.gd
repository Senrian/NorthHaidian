extends Node3D
## Add only after the old streets have been restored and West's tree
## materials are available. Keep collisions live when a landmark is hidden.
const BUILDERS:=[
	preload("res://scripts/summer_palace.gd"),
	preload("res://scripts/palace_courts.gd"),
	preload("res://scripts/kunming_bridge.gd"),
	preload("res://scripts/summer_back.gd"),
	preload("res://scripts/yuanming_ruins.gd"),
	preload("res://scripts/ymy_gallery.gd"),
	preload("res://scripts/ymy_maze.gd"),
	preload("res://scripts/ymy_hanjing.gd"),
	preload("res://scripts/garden_pavilion.gd"),
	preload("res://scripts/palace_cruise.gd"),
	preload("res://scripts/royal_gardens.gd")
]
var h
var previous:=Vector3.INF

func install(hub)->void:
	h=hub
	name="Heritage"
	set_process(false)
	for builder in BUILDERS:
		var start:=Time.get_ticks_msec()
		var child:Node3D=builder.new()
		add_child(child)
		await child.install(h)
		print("[Heritage] ",child.name," ",Time.get_ticks_msec()-start," ms")
		await get_tree().process_frame
	preload("res://scripts/cycle_stands.gd").offer(h)
	_index_paths()
	set_process(true)
	_process(0.)

func _index_paths()->void:
	var data:Dictionary=h.world.map_data
	var hall=get_node("SummerPalaceAxis")
	var gallery:=PackedVector2Array()
	for x in range(-92,87,2):
		var point:Vector3=hall.to_global(hall._shore(float(x)))
		gallery.append(Vector2(point.x,point.z))
	data.gallery=gallery
	data.crossing=PackedVector2Array([Vector2(-779.,135.),Vector2(-686.,168.)])
	data.cruises=[]
	for path:Curve3D in h.cruise.routes:
		var line:=PackedVector2Array()
		var distance:=path.get_baked_length()
		var count:=ceili(distance/3.5)
		for j in count+1:
			var q:=path.sample_baked(distance*j/count)
			line.append(Vector2(q.x,q.z))
		data.cruises.append(line)

func _process(_delta:float)->void:
	var camera:=get_viewport().get_camera_3d()
	if not camera:return
	var eye:=camera.global_position
	if eye.distance_squared_to(previous)<12.*12.:return
	previous=eye
	var active:=absf(eye.x+555.)<1250. and absf(eye.z-43.)<1010.
	if active!=visible:visible=active
