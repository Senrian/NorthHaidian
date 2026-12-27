extends Node
## The render-thread logger only records a fault counter. All repairs happen here.
var host
var screen:Window
var surface:Logger
var white_reads:=0
var sample_in:=-1.
var countdown:=0
var pending:=false
var size_from:=Vector2i()
var size_to:=Vector2i()
var recent:=-40000
var faults:=0
var rebuilt:=0
var limit_ms:=0

func install(world):
	host=world
	screen=host.get_window()
	process_mode=Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name()!="headless":
		surface=preload("res://scripts/present_log.gd").new()
		OS.add_logger(surface)
func _exit_tree():
	if surface:
		OS.remove_logger(surface)
		surface=null

func resume():
	if not host or host.closing:return
	host.cam.current=true
	screen.disable_3d=host.hud!=null and host.hud.opened
	if not host.testing:sample_in=.43
	white_reads=0

func measure(injected:Image=null):
	if host.running:sample_in=.3;return
	var frame:=injected if host.testing else screen.get_texture().get_image()
	var white:=not frame or frame.is_empty()
	if not white:
		frame.resize(16,9,Image.INTERPOLATE_BILINEAR)
		white=true
		for y in 9:
			for x in 16:
				var c:=frame.get_pixel(x,y)
				if minf(c.r,minf(c.g,c.b))<=.966:
					white=false
					break
			if not white:break
	white_reads=white_reads+1 if white else 0
	sample_in=.37 if white and white_reads<3 else -1.
	if white_reads>=3:pending=true
func _process(dt:float):
	if not surface or host.closing:return
	if surface.take_count()>0:pending=true
	if host.suspended or not host.ready_for_play or screen.mode==Window.MODE_MINIMIZED or screen.size.x<128 or screen.size.y<72:return
	var now:=Time.get_ticks_msec()
	if countdown>0:
		countdown-=1
		if countdown==0:
			if screen.size==size_to and screen.mode==Window.MODE_WINDOWED:screen.size=size_from
			host.adjust()
			resume()
		return
	if pending and now-recent>3450:
		if now-recent>23000:faults=0
		if faults>=3:return
		pending=false
		faults+=1
		rebuilt+=1
		recent=now
		if faults>=2 or screen.mode!=Window.MODE_WINDOWED:
			# No scene reset. The camera returns to its current seat or active ride.
			host.repair(false)
		size_from=screen.size
		size_to=size_from+Vector2i(1 if size_from.x<=screen.min_size.x else -1,0)
		screen.size=size_to
		countdown=2
		resume()
		print("[Display] repaired ",rebuilt," at ",size_from)
		return
	if sample_in>0. and not host.testing:
		sample_in-=dt
		if sample_in<=0.:measure()
