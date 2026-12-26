extends SceneTree
## Run the real boot path in a headless session. No live mouse capture.
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	if DisplayServer.get_name()!="headless":
		quit(1)
		return
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	var start:=Time.get_ticks_msec()
	while not app._input_ready:
		await process_frame
		if Time.get_ticks_msec()-start>52000:
			quit(2)
			return
	var args:=OS.get_cmdline_user_args()
	var ok:=true
	var index:=59 if args.has("--ride-start") else (53 if args.has("--greatwall") else (54 if args.has("--yanqing") else 0))
	ok=app.hud.active_index==index and app.player.camera.current and app.window_guard.compact==args.has("--safe")
	if args.has("--autumn"):ok=ok and app.world.weather==1
	if args.has("--greatwall"):ok=ok and app.world.time_index==1
	if args.has("--ride-start"):
		ok=ok and app.player.riding and app.player.touring and app.player.bike_third_person
		app.player.use_test_drive=true
		for i in 240:await physics_frame
		ok=ok and app.player.touring and app.player.route_index>24
	else:
		for i in 24:await physics_frame
		ok=ok and app.player.is_on_floor()
	print("[Launch] index=",app.hud.active_index," weather=",app.world.weather," light=",app.world.time_index," compact=",app.window_guard.compact," bike=",app.player.riding," metres=",app.player.route_index," OK=",ok)
	quit(0 if ok else 3)
