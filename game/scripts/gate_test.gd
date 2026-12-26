extends RefCounted
## Integration check on the live street collision layer. Invoke from --gates.
const DT:=1./60.
const CLEAR:=Vector3(171.,0.,-108.)

static func _sensor(main,id:String)->Dictionary:
	var gates=main.gates
	var p:Vector3=gates.center(id)+Vector3.UP*gates.probe_height(id)
	var axis:Vector3=gates.axis(id)
	var ray:=PhysicsRayQueryParameters3D.create(p-axis*1.4,p+axis*1.4,1)
	return main.world.get_world_3d().direct_space_state.intersect_ray(ray)

static func _closed(main,id:String)->void:
	var hit:=_sensor(main,id)
	main._expect(main.gates.openness(id)<.001,id+" should have closed")
	main._expect(not hit.is_empty() and main.gates.is_ancestor_of(hit.collider),id+" blocking collider missing")

static func _walk(main,id:String,sign_:float)->void:
	var gates=main.gates
	var p:PlayerController=main.player
	var center:Vector3=gates.center(id)
	var axis:Vector3=gates.axis(id)*sign_
	var approach:=3.97 if id=="zhengjue" and sign_<0. else 8.51
	p.set_view(center-axis*approach,center+Vector3.UP*1.62)
	p.test_drive=Vector2(0.,1.)
	for n in (117 if approach<4. else 188):
		gates.advance(DT)
		p._physics_process(DT)
		if n==86:
			main._expect(gates.openness(id)>.999,id+" late opening")
			main._expect(_sensor(main,id).is_empty(),id+" overhead or floor obstruction")
		if absf((p.position-center).dot(axis))<.8:
			main._expect(gates.openness(id)>.999,id+" closed on player")
	var travel:float=(p.position-center).dot(axis)
	var desc:="forward" if sign_>0 else "reverse"
	# The vestibule of Tianwang Hall begins roughly 4.4 m from the temple gate.
	var clear_end:=3.85 if id=="zhengjue" else 4.4
	main._expect(travel>clear_end,id+" "+desc+" stuck at "+str(p.position))
	print("[Gates] ",id," ",desc," reached ",snappedf(travel,.01)," m past center")

static func _leave(main)->void:
	main.player.set_view(CLEAR,CLEAR+Vector3.FORWARD)
	main.player.test_drive=Vector2.ZERO
	for i in 185:main.gates.advance(DT)

static func run(main)->void:
	var p:PlayerController=main.player
	var gates=main.gates
	p.set_physics_process(false)
	gates.set_physics_process(false)
	p.use_test_drive=true
	p.frozen=false
	_leave(main)
	main._expect(gates.gate_ids().size()>=13,"incomplete gate installation")
	await main._wait_physics(3)
	for id:String in gates.gate_ids():
		_closed(main,id)
		_walk(main,id,1.)
		_leave(main)
		_closed(main,id)
		_walk(main,id,-1.)
		_leave(main)
		_closed(main,id)
		# Approach at 18 m/s. The moving hardware must clear before crossing.
		var axis:Vector3=gates.axis(id)
		var c:Vector3=gates.center(id)
		for step in 82:
			p.position=c-axis*(32.-step*18.*DT)
			p.velocity=axis*18.
			gates.advance(DT)
		p.position.y=c.y+.08
		for step in 42:
			gates.advance(DT)
			p.velocity=axis*18.+Vector3.DOWN*.53
			p.move_and_slide()
			if step==19:
				main._expect(gates.openness(id)>.999 and _sensor(main,id).is_empty(),id+" 18 m/s approach")
		main._expect((p.position-c).dot(axis)>3.4,id+" fast traversal stalled "+str(p.position))
		p.velocity=Vector3.ZERO
		p.position=c
		for j in 180:gates.advance(DT)
		main._expect(gates.openness(id)>.999,id+" failed occupancy hold")
		_leave(main)
		await main._wait_physics(2)
		_closed(main,id)
	print("[Gates] checks finished ",gates.gate_ids().size())
	p.test_drive=Vector2.ZERO
	p.use_test_drive=false
	gates.set_physics_process(true)
	p.set_physics_process(true)

