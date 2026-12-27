extends "./skyline_check.gd"
## Standalone physical traversal of all three Shibati routes, both ways.

const Steps=preload("res://scripts/skyline_shibati.gd")

func _hike(name:String,a:Vector3,b:Vector3)->void:
	actor.position=a+Vector3.UP*.096
	actor.velocity=Vector3.ZERO
	_advance(Vector3.ZERO,16)
	var delta:=b-a
	delta.y=0.
	var heading:=delta.normalized()
	var length:=delta.length()
	for i in range(ceili(length*22.)+20):
		var left:=length-heading.dot(actor.position-a)
		if left<.035:break
		_advance(heading*minf(5.,left*59.),1)
	_advance(Vector3.ZERO,16)
	var drift:=b.distance_to(actor.position)
	_check(drift<.26 and actor.is_on_floor(),name+" reached "+str(actor.position)+" expected "+str(b))

func _run()->void:
	var sink:=TreeSink.new()
	root.add_child(sink)
	module=Node3D.new()
	root.add_child(module)
	root.add_child(ground)
	_platform(-1480.,544.,90.,465.,53.)
	_platform(-1480.,544.,465.,575.,7.)
	_player()
	for mat in ["steps","lattice"]:
		var sh:Shader=load("res://shaders/skyline_"+mat+".gdshader")
		_check(sh and sh.get_shader_uniform_list().size()>0,mat+" shader")
	var town:=Steps.new()
	var start:=Time.get_ticks_msec()
	town.construct(module,sink)
	town.set_time(10.55,0.)
	town.set_time(21.,1.)
	print("[Shibati] ",Time.get_ticks_msec()-start," ms, ",town._test_count," shapes, ",module.get_child_count()," nodes, requested ",sink.count," trees")
	_stats()
	await physics_frame
	await physics_frame
	for stop in town.stops():
		_check(town.clear(stop.pos),"occupied arrival "+stop.name)
		_hike(stop.name,stop.pos,stop.pos)
	for j in 3:
		var route:Array=town._chain[j]
		for i in route.size()-1:
			_hike("%d descending %d"%[j,i],route[i],route[i+1])
			_hike("%d ascending %d"%[j,i],route[i+1],route[i])
	for i in 5:
		var p:=Vector3(0.,53.-11.5*i,467.9+17.5*i)
		_hike("contour %d"%i,p+Vector3.LEFT*825.,p+Vector3.LEFT*548.)
	for x:float in [-738.08,-734.,-729.92]:
		_hike("approach",Vector3(x,53,285.),Vector3(x,53,461.2))
	_hike("entrance",town.stops()[0].pos,town._chain[1][0])
	_hike("well approach",town.stops()[1].pos,Steps.WELL+Vector3.BACK*2.07)
	_hike("river approach",town.stops()[2].pos,town._chain[1][-1])
	_check(not town.festival,"default lantern state")
	for pos:Vector3 in [Steps.START,Steps.FINISH,Steps.WELL+Vector3.LEFT*2.53]:
		_check(not town.hint(pos).is_empty(),"prompt at "+str(pos))
		_check(not town.interact(pos).is_empty(),"interaction at "+str(pos))
		_check(town.festival==(pos==Steps.START),"lantern state at "+str(pos))
	module.free()
	actor.free()
	ground.free()
	sink.free()
	print("[Shibati] ",failures," failures")
	quit(0 if failures==0 else 1)
